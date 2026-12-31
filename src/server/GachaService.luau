--!strict
-- Server-authoritative Limited Egg purchase and reward flow.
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

local function isAllowedAmount(amount: any): boolean
	if type(amount) ~= "number" or amount % 1 ~= 0 then return false end
	for _, allowed in ipairs(GameData.Shop.LimitedEgg.OpenAmounts) do
		if amount == allowed then return true end
	end
	return false
end

local function handleRequest(player: Player, rawAmount: any)
	if busy[player] then return end
	if not isAllowedAmount(rawAmount) then
		notify(player, "Jumlah Limited Egg tidak valid.")
		return
	end

	local data = DataService.Get(player)
	if not data then
		notify(player, "Data pemain belum siap.")
		return
	end

	local eggConfig = GameData.Shop.LimitedEgg
	local pool = getRewardPool()
	local weights = eggConfig.Odds
	if #pool ~= #weights or #pool == 0 then
		warn("[GachaService] Limited Egg reward pool and odds do not match.")
		notify(player, "Limited Egg sedang tidak tersedia.")
		return
	end

	local totalWeight = 0
	for _, weight in ipairs(weights) do
		if type(weight) ~= "number" or weight < 0 then
			notify(player, "Konfigurasi peluang Limited Egg tidak valid.")
			return
		end
		totalWeight += weight
	end
	if totalWeight ~= 100 then
		warn("[GachaService] Limited Egg odds must total 100; got", totalWeight)
		notify(player, "Konfigurasi peluang Limited Egg tidak valid.")
		return
	end

	local amount = rawAmount :: number
	local totalPrice = eggConfig.Price * amount
	if data.Cash < totalPrice then
		notify(player, "Cash tidak cukup untuk membuka Limited Egg.")
		return
	end
	if #data.Inventory + amount > Config.Inventory.MaxBackpackCapacity then
		notify(player, "Backpack tidak memiliki ruang yang cukup.")
		return
	end

	busy[player] = true
	local rewards = {}
	local success = DataService.Update(player, function(current)
		assert(current.Cash >= totalPrice, "Insufficient Cash")
		assert(#current.Inventory + amount <= Config.Inventory.MaxBackpackCapacity, "Backpack full")
		current.Cash -= totalPrice
		for _ = 1, amount do
			local animal = rollReward(pool, weights)
			local entry = {
				AnimalId = animal.Id,
				Mutation = "Normal",
				Size = "Normal",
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
	end)

	if success then
		local updated = DataService.Get(player)
		if updated then
			Remotes.Get("InventoryUpdate"):FireClient(player, updated.Inventory)
			Remotes.Get("IndexUpdate"):FireClient(player, updated.Index)
		end
		Remotes.Get("GachaResult"):FireClient(player, {
			Success = true,
			Amount = amount,
			Rewards = rewards,
			CashSpent = totalPrice,
		})
	else
		notify(player, "Transaksi Limited Egg gagal. Tidak ada hadiah yang diberikan.")
	end
	busy[player] = nil
end

function Service.Start()
	Remotes.Get("RequestGacha").OnServerEvent:Connect(handleRequest)
	Players.PlayerRemoving:Connect(function(player)
		busy[player] = nil
	end)
end

return Service
