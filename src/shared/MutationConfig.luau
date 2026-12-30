--!strict
-- Authoritative Mutation and Size parameters.
-- Mutation and Size are rolled independently by the server.
-- Luck affects Mutation only; Weather bonuses are additive to the matching
-- Mutation chance and must never be folded into LuckMultiplier.

local MutationConfig = {}

MutationConfig.Mutations = {
	Normal = { BaseOdds = 1, CPSMultiplier = 1, Color = Color3.fromRGB(255, 255, 255) },
	Gold = { BaseOdds = 250, CPSMultiplier = 2, Color = Color3.fromRGB(255, 205, 45) },
	Diamond = { BaseOdds = 750, CPSMultiplier = 3, Color = Color3.fromRGB(105, 220, 255) },
	Emerald = { BaseOdds = 1500, CPSMultiplier = 5, Color = Color3.fromRGB(40, 235, 130) },
	Rainbow = { BaseOdds = 5000, CPSMultiplier = 10, Color = Color3.fromRGB(220, 110, 255) },
	Void = { BaseOdds = 15000, CPSMultiplier = 20, Color = Color3.fromRGB(105, 70, 160) },
}

MutationConfig.MutationOrder = { "Void", "Rainbow", "Emerald", "Diamond", "Gold" }

MutationConfig.Sizes = {
	Normal = { BaseOdds = 1, ModelScale = 1, CPSMultiplier = 1 },
	Tiny = { BaseOdds = 20, ModelScale = 0.65, CPSMultiplier = 0.5 },
	Big = { BaseOdds = 100, ModelScale = 1.5, CPSMultiplier = 2 },
	Giant = { BaseOdds = 500, ModelScale = 2.5, CPSMultiplier = 5 },
	Titanic = { BaseOdds = 2500, ModelScale = 4, CPSMultiplier = 10 },
}

MutationConfig.SizeOrder = { "Titanic", "Giant", "Big", "Tiny" }

-- Reserved for matching Weather Event bonuses. These are intentionally
-- separate from Luck and remain unset until event bonus values are approved.
MutationConfig.WeatherMutationChanceBonus = {
	Gold = 0,
	Diamond = 0,
	Emerald = 0,
	Rainbow = 0,
	Void = 0,
}

return MutationConfig
