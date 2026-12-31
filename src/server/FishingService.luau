--!strict
-- Server-authoritative fishing, Mutation/Size rolls, and Power Control.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local GameData = require(Shared:WaitForChild("GameData"))
local RarityConfig = require(Shared:WaitForChild("RarityConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local PlotService = require(script.Parent:WaitForChild("PlotService"))

local FishingService = {}
local lastCast: {[Player]: number} = {}
local chargeStarted: {[Player]: number} = {}
local rng = Random.new()
local sendCollectionData: (player: Player) -> ()

local function getEquippedBonuses(data: {[string]: any})
	local rod = GameData.GetRod(data.Rod) or GameData.GetRod(Config.Player.StartingRod)
	local bait = GameData.GetBait(data.Bait) or GameData.GetBait(Config.Player.StartingBait)
	local aura = GameData.GetAura(data.Aura) or GameData.GetAura(Config.Aura.DefaultAura)
	local luckBonus = (rod and rod.LuckBonus or 0) + (bait and bait.LuckBonus or 0) + (aura and aura.Luck or 0)
	return rod, bait, aura, luckBonus
end

local function chooseAnimal(biomeId: string, luck: number)
	local candidates = GameData.GetAnimalsForBiome(biomeId)
	if #candidates == 0 then return nil end
	local totalWeight = 0
	for _, animal in ipairs(candidates) do
		totalWeight += 1 / RarityConfig.GetAdjustedOdds(animal.Odds, luck)
	end
	if totalWeight <= 0 then return nil end
	local roll = rng:NextNumber(0, totalWeight)
	local cumulativeWeight = 0
	for _, animal in ipairs(candidates) do
		cumulativeWeight += 1 / RarityConfig.GetAdjustedOdds(animal.Odds, luck)
		if roll < cumulativeWeight then return animal end
	end
	return candidates[#candidates]
end

local function sendFailure(player: Player, reason: string)
	Remotes.Get("CastResult"):FireClient(player, {Success = false, Message = reason})
end

local function sendPowerSettings(player: Player, data: {[string]: any})
	Remotes.Get("PowerSettingsUpdate"):FireClient(player, {
		Mode = data.PowerMode or "Max",
		Percent = math.clamp(math.floor(tonumber(data.CustomPowerPercent) or 100), 1, 100),
	})
end

local function setPowerSettings(player: Player, mode: any, percent: any)
	local data = DataService.Get(player)
	if not data then return end
	local safeMode = if mode == "Custom" then "Custom" else if mode == "Max" then "Max" else nil
	local safePercent = tonumber(percent)
	if not safeMode or not safePercent or safePercent % 1 ~= 0 then
		sendPowerSettings(player, data)
		return
	end
	safePercent = math.clamp(safePercent, 1, 100)
	DataService.Update(player, function(current)
		current.PowerMode = safeMode
		current.CustomPowerPercent = safePercent
	end)
	local updated = DataService.Get(player)
	if updated then sendPowerSettings(player, updated) end
end

local function handleCast(player: Player, action: any)
	local now = os.clock()
	if action == "Start" then
		if chargeStarted[player] then return end
		if now - (lastCast[player] or 0) < Config.Fishing.CastCooldown then
			sendFailure(player, "Tunggu sebentar sebelum melempar lagi."); return
		end
		if not DataService.Get(player) then sendFailure(player, "Data pemain belum siap."); return end
		chargeStarted[player] = now
		return
	end
	if action ~= "Release" then sendFailure(player, "Perintah lempar tidak valid."); return end
	local startedAt = chargeStarted[player]
	chargeStarted[player] = nil
	if not startedAt then sendFailure(player, "Mulai isi power sebelum melempar."); return end
	if now - (lastCast[player] or 0) < Config.Fishing.CastCooldown then
		sendFailure(player, "Tunggu sebentar sebelum melempar lagi."); return
	end
	lastCast[player] = now
	local data = DataService.Get(player)
	if not data then sendFailure(player, "Data pemain belum siap."); return end

	local rod, bait, aura, equipmentLuck = getEquippedBonuses(data)
	local reelMultiplier = (rod and rod.ReelSpeed or 1) * (1 + (aura and aura.ReelSpeed or 0))
	local charge = math.clamp(((now - startedAt) * reelMultiplier) / Config.Throw.MaxChargeSeconds, 0, 1)
	local chargeMultiplier = GameData.Throw.MinChargeMultiplier
		+ (GameData.Throw.MaxChargeMultiplier - GameData.Throw.MinChargeMultiplier) * charge

	local maximumPower = math.clamp(
		(tonumber(data.ThrowPower) or Config.Player.StartingThrowPower) + (rod and rod.PowerBonus or 0),
		Config.Throw.MinPower, Config.Throw.MaxPower
	)
	local mode = if data.PowerMode == "Custom" then "Custom" else "Max"
	local percent = math.clamp(math.floor(tonumber(data.CustomPowerPercent) or 100), 1, 100)
	local selectedPower = if mode == "Custom" then math.max(Config.Throw.MinPower, math.floor(maximumPower * percent / 100)) else maximumPower
	local throwPower = math.clamp(selectedPower * chargeMultiplier, Config.Throw.MinPower, maximumPower)
	local distance = math.clamp(
		throwPower * GameData.Throw.BaseDistancePerPower,
		GameData.Throw.MinDistance, math.min(GameData.Throw.MaxDistance, Config.Throw.MaxDistance)
	)
	local biome = GameData.GetBiomeFromDistance(distance)
	local distanceLuck = GameData.GetLuckFromDistance(distance)
	local baitCatchBonus = bait and bait.CatchBonus or 0
	local baseLuck = distanceLuck * (biome.LuckMultiplier or 1) * (1 + equipmentLuck) * (1 + baitCatchBonus)
	local rodOddsBonus = math.log10(math.max(1, rod and rod.Odds or 1))
	local baitOddsBonus = math.log10(math.max(1, bait and bait.Odds or 1))
	local oddsBonus = rodOddsBonus + baitOddsBonus
	local luck = math.max(1, baseLuck + oddsBonus)
	local animal = chooseAnimal(biome.Id, luck)
	if not animal then sendFailure(player, "Belum ada hewan untuk area ini."); return end

	-- Weather mutation bonus is supplied by WeatherService when that system is integrated.
	local mutation = RarityConfig.RollMutation(luck, nil, rng)
	local size = RarityConfig.RollSize(rng)
	local mutationMultiplier = RarityConfig.GetMutationCPSMultiplier(mutation)
	local sizeMultiplier = RarityConfig.GetSizeCPSMultiplier(size)
	local valuePerSecond = math.floor(animal.ValuePerSecond * mutationMultiplier * sizeMultiplier)
	local placedOnPlot = PlotService.AddAnimal(player, animal.Id, mutation, size, valuePerSecond)
	local storedInBackpack = false
	if not placedOnPlot then
		local inventory = data.Inventory
		if type(inventory) ~= "table" then inventory = {} end
		if #inventory >= Config.Inventory.MaxBackpackCapacity then
			sendFailure(player, "Plot dan backpack penuh. Jual atau kosongkan ruang dahulu."); return
		end
		storedInBackpack = DataService.Update(player, function(current)
			table.insert(current.Inventory, {
				AnimalId = animal.Id, Mutation = mutation, Size = size,
				ValuePerSecond = valuePerSecond, CaughtAt = os.time(),
			})
		end)
		if not storedInBackpack then sendFailure(player, "Gagal menyimpan hasil tangkapan."); return end
	end
	DataService.Update(player, function(current)
		current.TotalCatches += 1
		if mutation ~= "Normal" or size ~= "Normal" then current.TotalLuckyCatches += 1 end
		current.Index[animal.Id] = true
	end)
	sendCollectionData(player)
	Remotes.Get("CastResult"):FireClient(player, {
		Success = true, Distance = math.floor(distance), Biome = biome.Name,
		Luck = math.floor(luck * 100) / 100, PowerUsed = math.floor(throwPower),
		PowerMaximum = math.floor(maximumPower), PowerMode = mode, PowerPercent = percent,
	})
	Remotes.Get("CatchReveal"):FireClient(player, {
		AnimalId = animal.Id, Name = animal.Name, Rarity = animal.Rarity, Odds = animal.Odds,
		Mutation = mutation, Size = size, ValuePerSecond = valuePerSecond,
		Storage = if placedOnPlot then "Plot" else "Backpack", BackpackStored = storedInBackpack,
	})
end

sendCollectionData = function(player: Player)
	local data = DataService.Get(player)
	if not data then return end
	Remotes.Get("CollectionUpdate"):FireClient(player, data.Collection)
	Remotes.Get("IndexUpdate"):FireClient(player, data.Index)
end

function FishingService.Start()
	Remotes.Get("RequestCast").OnServerEvent:Connect(handleCast)
	Remotes.Get("RequestSetPowerSettings").OnServerEvent:Connect(setPowerSettings)
	Remotes.Get("RequestCollectionData").OnServerEvent:Connect(sendCollectionData)
	Players.PlayerAdded:Connect(function(player)
		task.spawn(function()
			local data = DataService.WaitForData(player, 25)
			if data then sendPowerSettings(player, data) end
		end)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastCast[player] = nil
		chargeStarted[player] = nil
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(function()
			local data = DataService.WaitForData(player, 25)
			if data then sendPowerSettings(player, data) end
		end)
	end
end

return FishingService
