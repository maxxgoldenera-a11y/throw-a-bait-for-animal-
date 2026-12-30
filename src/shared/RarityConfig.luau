--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameData"))

local RarityConfig = {}

-- Raw Luck has diminishing returns and approaches (but never exceeds) 10x.
-- This preserves progression without allowing endgame gear to guarantee Apex catches.
local MAX_EFFECTIVE_LUCK = 10
local VARIANT_BASE_ODDS = {
	EMERALD = 1500,
	GOLD = 250,
	BIG = 500,
}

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

-- Effective Luck reduces denominators, but the soft cap prevents guaranteed rare catches.
function RarityConfig.GetAdjustedOdds(baseOdds: number, luckMultiplier: number): number
	local safeOdds = math.max(1, math.floor(baseOdds))
	local effectiveLuck = RarityConfig.GetEffectiveLuck(luckMultiplier)
	return math.max(1, math.floor(safeOdds / effectiveLuck))
end

function RarityConfig.RollOdds(baseOdds: number, luckMultiplier: number, randomObject: Random?): boolean
	local odds = RarityConfig.GetAdjustedOdds(baseOdds, luckMultiplier)
	local rng = randomObject or Random.new()
	return rng:NextInteger(1, odds) == 1
end

-- Each Variant has its own probability, checked in value-priority order.
-- The checks are mutually exclusive, so their probability ranges cannot overlap.
function RarityConfig.RollVariant(luckMultiplier: number, randomObject: Random?): string
	local rng = randomObject or Random.new()
	local effectiveLuck = RarityConfig.GetEffectiveLuck(luckMultiplier)

	if rng:NextNumber() < math.min(1, effectiveLuck / VARIANT_BASE_ODDS.EMERALD) then
		return "EMERALD"
	end
	if rng:NextNumber() < math.min(1, effectiveLuck / VARIANT_BASE_ODDS.GOLD) then
		return "GOLD"
	end
	if rng:NextNumber() < math.min(1, effectiveLuck / VARIANT_BASE_ODDS.BIG) then
		return "BIG"
	end
	return "Normal"
end

function RarityConfig.GetValueMultiplier(variant: string): number
	local data = GameData.Variants[variant]
	return if data then data.ValueMultiplier else 1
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
