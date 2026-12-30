--!strict
-- Server-authoritative Limited Egg reward granting.
-- Purchases are fulfilled only by DeveloperProductService after Roblox confirms a receipt.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local DataService = require(script.Parent:WaitForChild("DataService"))

local Service = {}
local busy: {[Player]: boolean} = {}
local rng = Random.new()

local function notify(player: Player, message: string)
	Remotes.Get("Notify"):FireClient(player, {Message = message})
end

local function getRewardPool()
	local pool = {}
	for _, animal in ipairs(GameData.Animals) do
		if animal.Biome == "LimitedEgg" and animal.Rarity == "Exclusive" then
			table.insert(pool, animal)
		end
	end
	return pool
end

local function rollReward(pool: {any}, weights: {number})
	local roll = rng:NextInteger(1, 100)
	local cumulative = 0
	for index, animal in ipairs(pool) do
		cumulative += weights[index]
		if roll <= cumulative then return animal end
	end
	return pool[#pool]
end

function Service.GrantLimitedEggs(player: Player, amount: number, purchaseId: string): boolean
	if busy[player] then return false end
	if amount ~= 1 and amount ~= 3 and amount ~= 10 then return false end
	if type(purchaseId) ~= "string" or purchaseId == "" then return false end

	local data = DataService.Get(player)
	if not data then return false end
	if type(data.ProcessedReceipts) == "table" and data.ProcessedReceipts[purchaseId] == true then
		return true
	end

	local pool = getRewardPool()
	local weights = GameData.Shop.LimitedEgg.Odds
	if #pool ~= 6 or #weights ~= 6 then
		warn("[GachaService] Limited Egg requires exactly six Exclusive rewards and six weights.")
		return false
	end

	local totalWeight = 0
	for _, weight in ipairs(weights) do
		if type(weight) ~= "number" or weight < 0 then return false end
		totalWeight += weight
	end
	if totalWeight ~= 100 then
		warn("[GachaService] Limited Egg odds must total 100; got", totalWeight)
		return false
	end

	if #data.Inventory + amount > Config.Inventory.MaxBackpackCapacity then
		notify(player, "Pembelian diterima, tetapi Backpack penuh. Kosongkan ruang agar Egg dapat diberikan.")
		return false
	end

	busy[player] = true
	local rewards = {}
	local success = DataService.Update(player, function(current)
		if current.ProcessedReceipts[purchaseId] == true then return end
		assert(#current.Inventory + amount <= Config.Inventory.MaxBackpackCapacity, "Backpack full")
		for _ = 1, amount do
			local animal = rollReward(pool, weights)
			local entry = {
				AnimalId = animal.Id,
				Variant = "Normal",
				ValuePerSecond = animal.ValuePerSecond,
				CaughtAt = os.time(),
				Source = "LimitedEgg",
			}
			table.insert(current.Inventory, entry)
			current.Index[animal.Id] = true
			table.insert(rewards, {
				AnimalId = animal.Id,
				Name = animal.Name,
				Rarity = animal.Rarity,
				ValuePerSecond = animal.ValuePerSecond,
			})
		end
		current.ProcessedReceipts[purchaseId] = true
	end)

	if success then
		local updated = DataService.Get(player)
		if updated then
			Remotes.Get("InventoryUpdate"):FireClient(player, updated.Inventory)
			Remotes.Get("IndexUpdate"):FireClient(player, updated.Index)
		end
		if #rewards > 0 then
			Remotes.Get("GachaResult"):FireClient(player, {
				Success = true,
				Amount = amount,
				Rewards = rewards,
				Payment = "Robux",
			})
		end
	else
		notify(player, "Limited Egg belum dapat diberikan. Roblox akan mencoba memproses pembelian kembali.")
	end

	busy[player] = nil
	return success
end

return Service
