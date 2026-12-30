--!strict
-- Server-authoritative fishing/catch flow.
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

-- Select one animal proportionally to its adjusted 1-in-N odds.
-- Every animal remains eligible, and table order does not create a rarity/tie bias.
local function chooseAnimal(biomeId: string, luck: number)
	local candidates = GameData.GetAnimalsForBiome(biomeId)
	if #candidates == 0 then return nil end

	local totalWeight = 0
	for _, animal in ipairs(candidates) do
		local adjustedOdds = RarityConfig.GetAdjustedOdds(animal.Odds, luck)
		totalWeight += 1 / adjustedOdds
	end
	if totalWeight <= 0 then return nil end

	local roll = rng:NextNumber(0, totalWeight)
	local cumulativeWeight = 0
	local fallback = candidates[#candidates]

	for _, animal in ipairs(candidates) do
		local adjustedOdds = RarityConfig.GetAdjustedOdds(animal.Odds, luck)
		cumulativeWeight += 1 / adjustedOdds
		if roll < cumulativeWeight then
			return animal
		end
	end

	-- Protect against floating-point edge cases at the upper end of the roll.
	return fallback
end

local function sendFailure(player: Player, reason: string)
	Remotes.Get("CastResult"):FireClient(player, {Success = false, Message = reason})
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
	local throwPower = math.clamp(
		(tonumber(data.ThrowPower) or Config.Player.StartingThrowPower) + (rod and rod.PowerBonus or 0),
		Config.Throw.MinPower, Config.Throw.MaxPower
	)
	local distance = math.clamp(
		throwPower * GameData.Throw.BaseDistancePerPower * chargeMultiplier,
		GameData.Throw.MinDistance, math.min(GameData.Throw.MaxDistance, Config.Throw.MaxDistance)
	)
	local biome = GameData.GetBiomeFromDistance(distance)
	local distanceLuck = GameData.GetLuckFromDistance(distance)
	local baitCatchBonus = bait and bait.CatchBonus or 0
	local luck = math.max(1, distanceLuck * (biome.LuckMultiplier or 1) * (1 + equipmentLuck) * (1 + baitCatchBonus))
	local animal = chooseAnimal(biome.Id, luck)
	if not animal then sendFailure(player, "Belum ada hewan untuk area ini."); return end

	local variant = RarityConfig.RollVariant(luck, rng)
	local valueMultiplier = RarityConfig.GetValueMultiplier(variant)
	local valuePerSecond = math.floor(animal.ValuePerSecond * valueMultiplier)
	local placedOnPlot = PlotService.AddAnimal(player, animal.Id, variant, valuePerSecond)
	local storedInBackpack = false
	if not placedOnPlot then
		local inventory = data.Inventory
		if type(inventory) ~= "table" then inventory = {} end
		if #inventory >= Config.Inventory.MaxBackpackCapacity then
			sendFailure(player, "Plot dan backpack penuh. Jual atau kosongkan ruang dahulu."); return
		end
		storedInBackpack = DataService.Update(player, function(current)
			table.insert(current.Inventory, {AnimalId = animal.Id, Variant = variant, ValuePerSecond = valuePerSecond, CaughtAt = os.time()})
		end)
		if not storedInBackpack then sendFailure(player, "Gagal menyimpan hasil tangkapan."); return end
	end
	DataService.Update(player, function(current)
		current.TotalCatches += 1
		if variant ~= "Normal" then current.TotalLuckyCatches += 1 end
		current.Index[animal.Id] = true
	end)
	sendCollectionData(player)
	Remotes.Get("CastResult"):FireClient(player, {
		Success = true, Distance = math.floor(distance), Biome = biome.Name, Luck = math.floor(luck * 100) / 100,
	})
	Remotes.Get("CatchReveal"):FireClient(player, {
		AnimalId = animal.Id, Name = animal.Name, Rarity = animal.Rarity, Odds = animal.Odds,
		Variant = variant, ValuePerSecond = valuePerSecond,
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
	Remotes.Get("RequestCollectionData").OnServerEvent:Connect(sendCollectionData)
	Players.PlayerRemoving:Connect(function(player)
		lastCast[player] = nil
		chargeStarted[player] = nil
	end)
end

return FishingService
