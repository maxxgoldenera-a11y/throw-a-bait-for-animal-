--!strict
-- Durable server-authoritative Limited Exclusive purchases and gift delivery.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local PurchaseConfig = require(Shared:WaitForChild("LimitedPurchaseConfig"))
local DataService = require(script.Parent:WaitForChild("DataService"))

local Service = {}
local intentStore = DataStoreService:GetDataStore("LimitedPurchaseIntents_v1")
local inboxStore = DataStoreService:GetDataStore("LimitedGiftInbox_v1")
local requestBusy: {[Player]: boolean} = {}
local deliveryBusy: {[Player]: boolean} = {}

local function notify(player: Player, message: string)
	Remotes.Get("Notify"):FireClient(player, {Message = message})
end

local function intentKey(userId: number): string
	return "buyer_" .. tostring(userId)
end

local function inboxKey(userId: number): string
	return "recipient_" .. tostring(userId)
end

local function findProductByAnimal(animalId: string)
	return PurchaseConfig.GetByAnimalId(animalId)
end

local function validRecipient(userId: number): Player?
	for _, candidate in ipairs(Players:GetPlayers()) do
		if candidate.UserId == userId then return candidate end
	end
	return nil
end

local function sendRecipients(player: Player)
	local recipients = {}
	for _, candidate in ipairs(Players:GetPlayers()) do
		if candidate ~= player then
			table.insert(recipients, {
				UserId = candidate.UserId,
				Name = candidate.Name,
				DisplayName = candidate.DisplayName,
			})
		end
	end
	Remotes.Get("LimitedPurchaseStatus"):FireClient(player, {
		Type = "Recipients",
		Recipients = recipients,
	})
end

local function deliverInbox(player: Player)
	if deliveryBusy[player] then return end
	deliveryBusy[player] = true
	local data = DataService.WaitForData(player, 25)
	if not data then deliveryBusy[player] = nil; return end

	local ok, inbox = pcall(function()
		return inboxStore:GetAsync(inboxKey(player.UserId))
	end)
	if not ok or type(inbox) ~= "table" then
		deliveryBusy[player] = nil
		return
	end

	for _, gift in ipairs(inbox) do
		if type(gift) == "table" and type(gift.PurchaseId) == "string" and type(gift.AnimalId) == "string" then
			local current = DataService.Get(player)
			if not current then break end
			if current.DeliveredLimitedPurchases[gift.PurchaseId] then
				-- Profile already contains this receipt; safe to clean the inbox copy.
			elseif #current.Inventory >= Config.Inventory.MaxBackpackCapacity then
				notify(player, "Hadiah Limited Exclusive menunggu: Backpack penuh. Kosongkan slot untuk menerimanya.")
				break
			else
				local animal = GameData.GetAnimal(gift.AnimalId)
				if animal then
					local changed = DataService.Update(player, function(profile)
						if not profile.DeliveredLimitedPurchases[gift.PurchaseId]
							and #profile.Inventory < Config.Inventory.MaxBackpackCapacity then
							table.insert(profile.Inventory, {
								AnimalId = gift.AnimalId,
								Mutation = "Normal",
								Size = "Normal",
								ValuePerSecond = animal.ValuePerSecond,
								CaughtAt = os.time(),
								Source = "LimitedPurchase",
							})
							profile.Index[gift.AnimalId] = true
							profile.DeliveredLimitedPurchases[gift.PurchaseId] = true
						end
					end)
					if not changed or not DataService.Save(player) then
						-- Keep the durable inbox entry; it will be retried on next join.
						break
					end
					Remotes.Get("InventoryUpdate"):FireClient(player, DataService.Get(player).Inventory)
					Remotes.Get("IndexUpdate"):FireClient(player, DataService.Get(player).Index)
					notify(player, "Hadiah Limited Exclusive berhasil diterima!")
				else
					-- Never discard an inbox item if its animal definition is unavailable.
					break
				end
			end

			local removed = pcall(function()
				inboxStore:UpdateAsync(inboxKey(player.UserId), function(old)
					if type(old) ~= "table" then return {} end
					local nextInbox = {}
					for _, item in ipairs(old) do
						if type(item) ~= "table" or item.PurchaseId ~= gift.PurchaseId then
							table.insert(nextInbox, item)
						end
					end
					return nextInbox
				end)
			end)
			if not removed then break end
		end
	end
	deliveryBusy[player] = nil
end

local function processReceipt(receiptInfo)
	local product = PurchaseConfig.GetByProductId(receiptInfo.ProductId)
	if not product then
		-- Unknown or not-yet-enabled products must never be acknowledged as granted.
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local buyerId = receiptInfo.PlayerId
	local intentOk, intent = pcall(function()
		return intentStore:GetAsync(intentKey(buyerId))
	end)
	if not intentOk or type(intent) ~= "table"
		or intent.ProductId ~= receiptInfo.ProductId
		or intent.AnimalId ~= product.AnimalId
		or type(intent.RecipientUserId) ~= "number" then
		warn("[LimitedPurchase] Missing or mismatched purchase intent for receipt", receiptInfo.PurchaseId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local receiptIntentOk, receiptIntent = pcall(function()
		return intentStore:UpdateAsync(intentKey(buyerId), function(old)
			if type(old) ~= "table" or old.ProductId ~= receiptInfo.ProductId
				or old.RecipientUserId ~= intent.RecipientUserId then
				return old
			end
			if old.ReceiptPurchaseId and old.ReceiptPurchaseId ~= tostring(receiptInfo.PurchaseId) then
				return old
			end
			old.ReceiptPurchaseId = tostring(receiptInfo.PurchaseId)
			return old
		end)
	end)
	if not receiptIntentOk or type(receiptIntent) ~= "table"
		or receiptIntent.ReceiptPurchaseId ~= tostring(receiptInfo.PurchaseId) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local recipientId = intent.RecipientUserId
	local gift = {
		PurchaseId = tostring(receiptInfo.PurchaseId),
		AnimalId = product.AnimalId,
		BuyerUserId = buyerId,
		RecipientUserId = recipientId,
		CreatedAt = os.time(),
	}
	local saved, err = pcall(function()
		inboxStore:UpdateAsync(inboxKey(recipientId), function(old)
			local nextInbox = if type(old) == "table" then old else {}
			for _, existing in ipairs(nextInbox) do
				if type(existing) == "table" and existing.PurchaseId == gift.PurchaseId then
					return nextInbox
				end
			end
			table.insert(nextInbox, gift)
			return nextInbox
		end)
	end)
	if not saved then
		warn("[LimitedPurchase] Could not persist gift inbox:", err)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local recipient = validRecipient(recipientId)
	if recipient then task.spawn(deliverInbox, recipient) end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function Service.Start()
	MarketplaceService.ProcessReceipt = processReceipt

	Remotes.Get("RequestGiftRecipients").OnServerEvent:Connect(function(player)
		sendRecipients(player)
	end)

	Remotes.Get("RequestLimitedPurchase").OnServerEvent:Connect(function(player, animalId, recipientUserId)
		if requestBusy[player] then return end
		if type(animalId) ~= "string" then return end
		local product = findProductByAnimal(animalId)
		if not product or not product.Enabled or product.ProductId <= 0 then
			Remotes.Get("LimitedPurchaseStatus"):FireClient(player, {
				Type = "Error",
				Message = "Produk ini belum tersedia untuk dibeli.",
			})
			return
		end

		local recipientId = if recipientUserId == nil then player.UserId else tonumber(recipientUserId)
		if not recipientId or recipientId % 1 ~= 0 then return end
		if recipientId ~= player.UserId and not validRecipient(recipientId) then
			Remotes.Get("LimitedPurchaseStatus"):FireClient(player, {
				Type = "Error",
				Message = "Penerima harus sedang online di server yang sama.",
			})
			return
		end

		requestBusy[player] = true
		local key = intentKey(player.UserId)
		local stored, result = pcall(function()
			return intentStore:UpdateAsync(key, function(old)
				-- A completed receipt can be replaced by the buyer's next transaction.
				if type(old) == "table" and old.ReceiptPurchaseId == nil then return old end
				return {
					ProductId = product.ProductId,
					AnimalId = product.AnimalId,
					RecipientUserId = recipientId,
					CreatedAt = os.time(),
				}
			end)
		end)
		if not stored or type(result) ~= "table"
			or result.ProductId ~= product.ProductId
			or result.AnimalId ~= product.AnimalId
			or result.RecipientUserId ~= recipientId then
			requestBusy[player] = nil
			notify(player, "Masih ada transaksi Limited Shop yang belum selesai. Coba lagi setelah statusnya jelas.")
			return
		end

		local promptOk, promptErr = pcall(function()
			MarketplaceService:PromptProductPurchase(player, product.ProductId)
		end)
		if not promptOk then
			warn("[LimitedPurchase] Prompt failed:", promptErr)
			notify(player, "Prompt pembelian gagal dibuka. Silakan coba lagi.")
		end
		requestBusy[player] = nil
	end)

	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, wasPurchased)
		if wasPurchased then return end
		-- A cancelled prompt may release its unreceipted intent; completed receipts remain durable.
		pcall(function()
			intentStore:UpdateAsync(intentKey(userId), function(old)
				if type(old) == "table" and old.ProductId == productId and old.ReceiptPurchaseId == nil then
					return nil
				end
				return old
			end)
		end)
	end)

	Players.PlayerAdded:Connect(function(player)
		task.spawn(deliverInbox, player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		requestBusy[player] = nil
		deliveryBusy[player] = nil
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(deliverInbox, player)
	end
end

return Service
