--!strict
-- Central Roblox Developer Product receipt processor.
-- Add future Developer Products to productRoutes rather than creating another ProcessReceipt callback.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local GachaService = require(script.Parent:WaitForChild("GachaService"))

local Service = {}
local started = false

local function buildProductRoutes(): {[number]: number}
	local ids = GameData.Shop.LimitedEgg.DeveloperProductIds
	local routes: {[number]: number} = {}
	local definitions = {
		{ProductId = ids.Open1, Amount = 1},
		{ProductId = ids.Open3, Amount = 3},
		{ProductId = ids.Open10, Amount = 10},
	}
	for _, definition in ipairs(definitions) do
		local productId = definition.ProductId
		if type(productId) == "number" and productId > 0 then
			if routes[productId] then
				warn("[DeveloperProductService] Duplicate Developer Product ID:", productId)
			else
				routes[productId] = definition.Amount
			end
		end
	end
	return routes
end

local function processReceipt(receiptInfo)
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local data = DataService.WaitForData(player, 20)
	if not data then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local purchaseId = tostring(receiptInfo.PurchaseId)
	if type(data.ProcessedReceipts) == "table" and data.ProcessedReceipts[purchaseId] == true then
		if DataService.Save(player) then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local amount = buildProductRoutes()[receiptInfo.ProductId]
	if not amount then
		warn("[DeveloperProductService] Unrecognized Developer Product ID:", receiptInfo.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local granted = GachaService.GrantLimitedEggs(player, amount, purchaseId)
	if not granted then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	if not DataService.Save(player) then
		warn("[DeveloperProductService] Receipt save failed; Roblox will retry:", purchaseId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function Service.Start()
	if started then return end
	started = true
	MarketplaceService.ProcessReceipt = processReceipt
end

return Service
