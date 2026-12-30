--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameData"))

local RarityConfig = {}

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

-- Luck improves odds by reducing the denominator. It does not guarantee a rare result.
function RarityConfig.GetAdjustedOdds(baseOdds: number, luckMultiplier: number): number
	local safeOdds = math.max(1, math.floor(baseOdds))
	local safeLuck = math.max(1, luckMultiplier)
	return math.max(1, math.floor(safeOdds / safeLuck))
end

function RarityConfig.RollOdds(baseOdds: number, luckMultiplier: number, randomObject: Random?): boolean
	local odds = RarityConfig.GetAdjustedOdds(baseOdds, luckMultiplier)
	local rng = randomObject or Random.new()
	return rng:NextInteger(1, odds) == 1
end

function RarityConfig.RollVariant(luckMultiplier: number, randomObject: Random?): string
	local rng = randomObject or Random.new()
	local luck = math.max(1, luckMultiplier)
	local goldChance = math.max(2, math.floor(250 / luck))
	local emeraldChance = math.max(5, math.floor(1500 / luck))
	local bigChance = math.max(3, math.floor(500 / luck))

	local roll = rng:NextInteger(1, 10000)
	if roll <= math.min(1000, math.floor(10000 / emeraldChance)) then
		return "EMERALD"
	elseif roll <= math.min(2500, math.floor(10000 / goldChance)) then
		return "GOLD"
	elseif roll <= math.min(4000, math.floor(10000 / bigChance)) then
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
