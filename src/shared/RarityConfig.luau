--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local MutationConfig = require(Shared:WaitForChild("MutationConfig"))

local RarityConfig = {}
local MAX_EFFECTIVE_LUCK = 10

function RarityConfig.GetColor(rarity: string): Color3
	local config = GameData.RarityConfig[rarity]
	return if config then config.Color else Color3.new(1, 1, 1)
end

function RarityConfig.GetOrder(rarity: string): number
	return GameData.GetRarityOrder(rarity)
end

function RarityConfig.GetOddsText(odds: number): string
	return "1 in " .. tostring(math.max(1, math.floor(odds)))
end

function RarityConfig.GetEffectiveLuck(luckMultiplier: number): number
	local rawLuck = math.max(1, luckMultiplier)
	local effectiveLuck = 1 + ((MAX_EFFECTIVE_LUCK - 1) * (rawLuck - 1)) / (rawLuck + 99)
	return math.min(MAX_EFFECTIVE_LUCK, effectiveLuck)
end

function RarityConfig.GetAdjustedOdds(baseOdds: number, luckMultiplier: number): number
	local safeOdds = math.max(1, math.floor(baseOdds))
	return math.max(1, math.floor(safeOdds / RarityConfig.GetEffectiveLuck(luckMultiplier)))
end

function RarityConfig.RollOdds(baseOdds: number, luckMultiplier: number, randomObject: Random?): boolean
	local odds = RarityConfig.GetAdjustedOdds(baseOdds, luckMultiplier)
	local rng = randomObject or Random.new()
	return rng:NextInteger(1, odds) == 1
end

-- Weather bonus is an additive probability applied only to its matching Mutation.
-- It is deliberately independent from LuckMultiplier.
function RarityConfig.RollMutation(luckMultiplier: number, activeWeatherMutation: string?, randomObject: Random?): string
	local rng = randomObject or Random.new()
	local effectiveLuck = RarityConfig.GetEffectiveLuck(luckMultiplier)
	for _, mutationName in ipairs(MutationConfig.MutationOrder) do
		local config = MutationConfig.Mutations[mutationName]
		local weatherBonus = 0
		if activeWeatherMutation == mutationName then
			weatherBonus = math.max(0, tonumber(MutationConfig.WeatherMutationChanceBonus[mutationName]) or 0)
		end
		local chance = math.clamp((effectiveLuck / config.BaseOdds) + weatherBonus, 0, 1)
		if rng:NextNumber() < chance then
			return mutationName
		end
	end
	return "Normal"
end

-- Size is rolled independently from Mutation and is never affected by Luck or Weather.
function RarityConfig.RollSize(randomObject: Random?): string
	local rng = randomObject or Random.new()
	for _, sizeName in ipairs(MutationConfig.SizeOrder) do
		local config = MutationConfig.Sizes[sizeName]
		if rng:NextNumber() < (1 / config.BaseOdds) then
			return sizeName
		end
	end
	return "Normal"
end

function RarityConfig.GetMutationCPSMultiplier(mutation: string): number
	local data = MutationConfig.Mutations[mutation]
	return if data then data.CPSMultiplier else 1
end

function RarityConfig.GetSizeCPSMultiplier(size: string): number
	local data = MutationConfig.Sizes[size]
	return if data then data.CPSMultiplier else 1
end

function RarityConfig.GetRarityFromOdds(odds: number): string
	local selected = "Common"
	for rarityName, data in pairs(GameData.RarityConfig) do
		if odds >= data.MinOdds and data.Order > GameData.GetRarityOrder(selected) then
			selected = rarityName
		end
	end
	return selected
end

return RarityConfig
