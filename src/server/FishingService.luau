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
local AuraService = require(script.Parent:WaitForChild("AuraService"))

local FishingService = {}
local lastCast: {[Player]: number} = {}
local chargeStarted: {[Player]: number} = {}
local rng = Random.new()
local sendCollectionData: (player: Player) -> ()

local function getEquippedBonuses(data: {[string]: any})
	local rod = GameData.GetRod(data.Rod) or GameData.GetRod(Config.Player.StartingRod)
	local bait = GameData.GetBait(data.Bait) or GameData.GetBait(Config.Player.StartingBait)
	local aura = GameData.GetAura(data.Aura) or GameData.GetAura(Config.Aura.DefaultAura)

	local luckBonus = (rod and rod.LuckBonus or 0)
		+ (bait and bait.LuckBonus or 0)
		+ (aura and aura.Luck or 0)

	return rod, bait, aura, luckBonus
end

local function chooseAnimal(biomeId: string, luck: number)
	local candidates = GameData.GetAnimalsForBiome(biomeId)
	local selected = nil
	local selectedOrder = 0

	for _, animal in ipairs(candidates) do
		local success = RarityConfig.RollOdds(animal.Odds, luck, rng)
		local order = GameData.GetRarityOrder(animal.Rarity)
		if success and order > selectedOrder then
			selected = animal
			selectedOrder = order
		end
	end

	if selected then return selected end

	-- A cast always attracts an animal: if no rarity roll succeeds, award
	-- the most common available animal in that biome.
	local fallback = candidates[1]
	for _, animal in ipairs(candidates) do
		if GameData.GetRarityOrder(animal.Rarity) < GameData.GetRarityOrder(fallback.Rarity) then
			fallback = animal
		end
	end
	return fallback
end

local function sendFailure(player: Player, reason: string)
	Remotes.Get("CastResult"):FireClient(player, {
		Success = false,
		Message = reason,
	})
end

local function handleCast(player: Player, action: any)
	local now = os.clock()
	if action == "Start" then
		if chargeStarted[player] then return end
		if now - (lastCast[player] or 0) < Config.Fishing.CastCooldown then
			sendFailure(player, "Tunggu sebentar sebelum melempar lagi.")
			return
		end
		if not DataService.Get(player) then
			sendFailure(player, "Data pemain belum siap.")
			return
		end
		chargeStarted[player] = now
		return
	end

	if action ~= "Release" then
		sendFailure(player, "Perintah lempar tidak valid.")
		return
	end

	local startedAt = chargeStarted[player]
	chargeStarted[player] = nil
	if not startedAt then
		sendFailure(player, "Mulai isi power sebelum melempar.")
		return
	end
	if now - (lastCast[player] or 0) < Config.Fishing.CastCooldown then
		sendFailure(player, "Tunggu sebentar sebelum melempar lagi.")
		return
	end
	lastCast[player] = now

	local data = DataService.Get(player)
	if not data then
		sendFailure(player, "Data pemain belum siap.")
		return
	end

	local _, _, equippedAura = getEquippedBonuses(data)
	local reelMultiplier = 1 + (equippedAura and equippedAura.ReelSpeed or 0)
	local charge = math.clamp(((now - startedAt) * reelMultiplier) / Config.Throw.MaxChargeSeconds, 0, 1)
	local chargeMultiplier = GameData.Throw.MinChargeMultiplier
		+ (GameData.Throw.MaxChargeMultiplier - GameData.Throw.MinChargeMultiplier) * charge

	local rod, bait, aura, equipmentLuck = getEquippedBonuses(data)
	local throwPower = math.clamp(
		(tonumber(data.ThrowPower) or Config.Player.StartingThrowPower) + (rod and rod.PowerBonus or 0),
		Config.Throw.MinPower,
		Config.Throw.MaxPower
	)

	local distance = math.clamp(
		throwPower * GameData.Throw.BaseDistancePerPower * chargeMultiplier,
		GameData.Throw.MinDistance,
		math.min(GameData.Throw.MaxDistance, Config.Throw.MaxDistance)
	)

	local biome = GameData.GetBiomeFromDistance(distance)
	local distanceLuck = GameData.GetLuckFromDistance(distance)
	local luck = math.max(1, distanceLuck * (biome.LuckMultiplier or 1) * (1 + equipmentLuck))
	local animal = chooseAnimal(biome.Id, luck)

	if not animal then
		sendFailure(player, "Belum ada hewan untuk area ini.")
		return
	end

	local variant = RarityConfig.RollVariant(luck, rng)
	local valueMultiplier = RarityConfig.GetValueMultiplier(variant)
	local valuePerSecond = math.floor(animal.ValuePerSecond * valueMultiplier)
	local placedOnPlot = PlotService.AddAnimal(player, animal.Id, variant, valuePerSecond)

	local storedInBackpack = false
	if not placedOnPlot then
		local inventory = data.Inventory
		if type(inventory) ~= "table" then
			inventory = {}
		end

		if #inventory >= Config.Inventory.MaxBackpackCapacity then
			sendFailure(player, "Plot dan backpack penuh. Jual atau kosongkan ruang dahulu.")
			return
		end

		storedInBackpack = DataService.Update(player, function(current)
			table.insert(current.Inventory, {
				AnimalId = animal.Id,
				Variant = variant,
				ValuePerSecond = valuePerSecond,
				CaughtAt = os.time(),
			})
		end)
		if not storedInBackpack then
			sendFailure(player, "Gagal menyimpan hasil tangkapan.")
			return
		end
	end

	AuraService.TryCatchDrop(player, luck)

	DataService.Update(player, function(current)
		current.TotalCatches += 1
		if variant ~= "Normal" then
			current.TotalLuckyCatches += 1
		end
		current.Index[animal.Id] = true
	end)
	sendCollectionData(player)

	Remotes.Get("CastResult"):FireClient(player, {
		Success = true,
		Distance = math.floor(distance),
		Biome = biome.Name,
		Luck = math.floor(luck * 100) / 100,
	})

	Remotes.Get("CatchReveal"):FireClient(player, {
		AnimalId = animal.Id,
		Name = animal.Name,
		Rarity = animal.Rarity,
		Odds = animal.Odds,
		Variant = variant,
		ValuePerSecond = valuePerSecond,
		Storage = if placedOnPlot then "Plot" else "Backpack",
		BackpackStored = storedInBackpack,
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
