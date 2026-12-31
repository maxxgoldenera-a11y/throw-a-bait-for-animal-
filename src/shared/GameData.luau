--!strict
-- Throw A Bait For Animal
-- Central shared game configuration. Server systems must validate all client requests.

local GameData = {}

GameData.Settings = {
	StartingCash = 500,
	StartingThrowPower = 100,
	StartingFishingPower = 100,
	StartingPlotSlots = 12,
	MaxPlotSlots = 50,
	MaxBackpackCapacity = 100,
	MaxCatchDistance = 10000,
}

GameData.RarityConfig = {
	Common = { Order = 1, MinOdds = 1, MaxOdds = 3, Color = Color3.fromRGB(190, 190, 190) },
	Uncommon = { Order = 2, MinOdds = 4, MaxOdds = 8, Color = Color3.fromRGB(85, 210, 110) },
	Rare = { Order = 3, MinOdds = 10, MaxOdds = 20, Color = Color3.fromRGB(70, 145, 255) },
	Epic = { Order = 4, MinOdds = 25, MaxOdds = 50, Color = Color3.fromRGB(180, 90, 255) },
	Legendary = { Order = 5, MinOdds = 51, MaxOdds = 150, Color = Color3.fromRGB(255, 190, 55) },
	Mythic = { Order = 6, MinOdds = 250, MaxOdds = 999, Color = Color3.fromRGB(255, 75, 105) },
	Secret = { Order = 7, MinOdds = 1000, MaxOdds = 9999, Color = Color3.fromRGB(35, 235, 225) },
	Apex = { Order = 8, MinOdds = 10000, MaxOdds = math.huge, Color = Color3.fromRGB(255, 125, 45) },
	Exclusive = { Order = 9, MinOdds = math.huge, MaxOdds = math.huge, Color = Color3.fromRGB(255, 105, 225) },
}

GameData.Variants = {
	Normal = { ValueMultiplier = 1, Color = Color3.fromRGB(255, 255, 255) },
	GOLD = { ValueMultiplier = 5, Color = Color3.fromRGB(255, 205, 45) },
	EMERALD = { ValueMultiplier = 15, Color = Color3.fromRGB(40, 235, 130) },
	BIG = { ValueMultiplier = 10, Color = Color3.fromRGB(255, 145, 65), SizeMultiplier = 1.75 },
}

GameData.Throw = {
	MinDistance = 50,
	MaxDistance = 10000,
	BaseDistancePerPower = 2,
	MinChargeMultiplier = 0.5,
	MaxChargeMultiplier = 1,
	MaxChargeSeconds = 3,
	Cooldown = 2,
	PowerBar = { Min = 0, Max = 100 },
	DistanceLuckTiers = {
		{ Distance = 0, Luck = 1 },
		{ Distance = 250, Luck = 2 },
		{ Distance = 500, Luck = 3 },
		{ Distance = 1000, Luck = 5 },
		{ Distance = 2000, Luck = 10 },
		{ Distance = 3500, Luck = 20 },
		{ Distance = 5000, Luck = 35 },
		{ Distance = 7500, Luck = 50 },
		{ Distance = 10000, Luck = 100 },
	},
}

GameData.Biomes = {
	{
		Id = "ShallowPier",
		Name = "Shallow Pier",
		DisplayName = "Dermaga Hutan",
		RequiredDistance = 0,
		MinLuck = 1,
		MaxLuck = 5,
		LuckMultiplier = 1,
		WaterColor = Color3.fromRGB(75, 195, 245),
		Theme = "Jungle",
		ActiveInMVP = true,
	},
	{
		Id = "FrostyLagoon",
		Name = "Frosty Lagoon",
		DisplayName = "Danau Es",
		RequiredDistance = 500,
		MinLuck = 6,
		MaxLuck = 20,
		LuckMultiplier = 2,
		WaterColor = Color3.fromRGB(35, 100, 190),
		Theme = "Snow",
		ActiveInMVP = true,
	},
	{
		Id = "AncientAbyss",
		Name = "Ancient Abyss",
		DisplayName = "Laut Purba",
		RequiredDistance = 2000,
		MinLuck = 21,
		MaxLuck = 50,
		LuckMultiplier = 5,
		WaterColor = Color3.fromRGB(90, 65, 185),
		Theme = "Prehistoric",
		ActiveInMVP = true,
	},
}

GameData.Rods = {
	{ Id = "WoodenRod", Name = "Wooden Rod", Tier = 1, Rarity = "Common", Price = 0, PowerBonus = 0, LuckBonus = 0, ReelSpeed = 1, Odds = 1 },
	{ Id = "BambooRod", Name = "Bamboo Rod", Tier = 2, Rarity = "Common", Price = 250, PowerBonus = 10, LuckBonus = 0, ReelSpeed = 1.03, Odds = 2 },
	{ Id = "FiberglassRod", Name = "Fiberglass Rod", Tier = 3, Rarity = "Uncommon", Price = 1500, PowerBonus = 25, LuckBonus = 0.05, ReelSpeed = 1.06, Odds = 5 },
	{ Id = "CoralRod", Name = "Coral Rod", Tier = 4, Rarity = "Uncommon", Price = 8500, PowerBonus = 50, LuckBonus = 0.1, ReelSpeed = 1.1, Odds = 8 },
	{ Id = "GlacierRod", Name = "Glacier Rod", Tier = 5, Rarity = "Rare", Price = 45000, PowerBonus = 100, LuckBonus = 0.15, ReelSpeed = 1.14, Odds = 15 },
	{ Id = "GildedRod", Name = "Gilded Rod", Tier = 6, Rarity = "Rare", Price = 250000, PowerBonus = 175, LuckBonus = 0.2, ReelSpeed = 1.18, Odds = 20 },
	{ Id = "MagmaRod", Name = "Magma Rod", Tier = 7, Rarity = "Epic", Price = 1500000, PowerBonus = 300, LuckBonus = 0.3, ReelSpeed = 1.22, Odds = 35 },
	{ Id = "ThunderstrikeRod", Name = "Thunderstrike Rod", Tier = 8, Rarity = "Epic", Price = 10000000, PowerBonus = 500, LuckBonus = 0.4, ReelSpeed = 1.27, Odds = 50 },
	{ Id = "EmeraldAbyssRod", Name = "Emerald Abyss Rod", Tier = 9, Rarity = "Legendary", Price = 75000000, PowerBonus = 850, LuckBonus = 0.55, ReelSpeed = 1.32, Odds = 75 },
	{ Id = "PhantomRod", Name = "Phantom Rod", Tier = 10, Rarity = "Legendary", Price = 600000000, PowerBonus = 1400, LuckBonus = 0.75, ReelSpeed = 1.38, Odds = 125 },
	{ Id = "SolarEclipseRod", Name = "Solar Eclipse Rod", Tier = 11, Rarity = "Mythic", Price = 5000000000, PowerBonus = 2500, LuckBonus = 1, ReelSpeed = 1.45, Odds = 250 },
	{ Id = "CelestialAuraRod", Name = "Celestial Aura Rod", Tier = 12, Rarity = "Secret", Price = 50000000000, PowerBonus = 5000, LuckBonus = 1.5, ReelSpeed = 1.55, Odds = 1000 },
	{ Id = "RadiantStarRod", Name = "Radiant Star Rod", Tier = 13, Rarity = "Mythic", Price = 250000000000, PowerBonus = 6500, LuckBonus = 1.8, ReelSpeed = 1.62, Odds = 1500 },
	{ Id = "AstralCoreRod", Name = "Astral Core Rod", Tier = 14, Rarity = "Mythic", Price = 750000000000, PowerBonus = 8000, LuckBonus = 2.1, ReelSpeed = 1.70, Odds = 2000 },
	{ Id = "EternalFlameRod", Name = "Eternal Flame Rod", Tier = 15, Rarity = "Secret", Price = 1500000000000, PowerBonus = 10000, LuckBonus = 2.5, ReelSpeed = 1.78, Odds = 2500 },
	{ Id = "PhantomDimensionRod", Name = "Phantom Dimension Rod", Tier = 16, Rarity = "Secret", Price = 3000000000000, PowerBonus = 13000, LuckBonus = 3.0, ReelSpeed = 1.87, Odds = 3000 },
	{ Id = "CelestialOceanRod", Name = "Celestial Ocean Rod", Tier = 17, Rarity = "Secret", Price = 4500000000000, PowerBonus = 16000, LuckBonus = 3.5, ReelSpeed = 1.96, Odds = 3500 },
	{ Id = "CosmicRiftRod", Name = "Cosmic Rift Rod", Tier = 18, Rarity = "Secret", Price = 6000000000000, PowerBonus = 20000, LuckBonus = 4.0, ReelSpeed = 2.06, Odds = 4000 },
	{ Id = "EternalVoidRod", Name = "Eternal Void Rod", Tier = 19, Rarity = "Apex", Price = 7500000000000, PowerBonus = 24000, LuckBonus = 4.5, ReelSpeed = 2.16, Odds = 5000 },
	{ Id = "InfinityRod", Name = "Infinity Rod", Tier = 20, Rarity = "Apex", Price = 8500000000000, PowerBonus = 28000, LuckBonus = 5.0, ReelSpeed = 2.28, Odds = 7500 },
}

GameData.Baits = {
	{ Id = "BreadCrumb", Name = "Bread Crumb", Tier = 1, Rarity = "Common", Price = 0, LuckBonus = 0, CatchBonus = 0, Odds = 1 },
{ Id = "AppleBits", Name = "Apple Bits", Tier = 1, Rarity = "Common", Price = 40, LuckBonus = 0.01, CatchBonus = 0, Odds = 2 },
	{ Id = "TinyMaggot", Name = "Tiny Maggot", Tier = 1, Rarity = "Common", Price = 60, LuckBonus = 0.01, CatchBonus = 0, Odds = 2 },
		{ Id = "GardenWorm", Name = "Garden Worm", Tier = 1, Rarity = "Common", Price = 25, LuckBonus = 0.01, CatchBonus = 0, Odds = 2 },
	{ Id = "BerryBait", Name = "Berry Bait", Tier = 2, Rarity = "Common", Price = 75, LuckBonus = 0.02, CatchBonus = 0, Odds = 3 },
{ Id = "MintLeaf", Name = "Mint Leaf", Tier = 2, Rarity = "Common", Price = 150, LuckBonus = 0.03, CatchBonus = 0, Odds = 3 },
	{ Id = "HoneyDrop", Name = "Honey Drop", Tier = 2, Rarity = "Common", Price = 175, LuckBonus = 0.03, CatchBonus = 0, Odds = 3 },
		{ Id = "RiverFly", Name = "River Fly", Tier = 2, Rarity = "Common", Price = 125, LuckBonus = 0.03, CatchBonus = 0, Odds = 3 },
	{ Id = "SweetCorn", Name = "Sweet Corn", Tier = 3, Rarity = "Common", Price = 200, LuckBonus = 0.04, CatchBonus = 0.01, Odds = 4 },
{ Id = "PondBeetle", Name = "Pond Beetle", Tier = 3, Rarity = "Common", Price = 250, LuckBonus = 0.05, CatchBonus = 0.01, Odds = 4 },
	{ Id = "DaisyGrub", Name = "Daisy Grub", Tier = 3, Rarity = "Common", Price = 275, LuckBonus = 0.05, CatchBonus = 0.01, Odds = 4 },
		{ Id = "MeadowGrub", Name = "Meadow Grub", Tier = 3, Rarity = "Common", Price = 300, LuckBonus = 0.05, CatchBonus = 0.01, Odds = 4 },
	{ Id = "CricketBait", Name = "Cricket Bait", Tier = 4, Rarity = "Uncommon", Price = 500, LuckBonus = 0.07, CatchBonus = 0.01, Odds = 5 },
{ Id = "BlueDragonfly", Name = "Blue Dragonfly", Tier = 4, Rarity = "Uncommon", Price = 650, LuckBonus = 0.08, CatchBonus = 0.01, Odds = 5 },
	{ Id = "RiverNymph", Name = "River Nymph", Tier = 4, Rarity = "Uncommon", Price = 850, LuckBonus = 0.09, CatchBonus = 0.02, Odds = 6 },
		{ Id = "GlowSquid", Name = "Glow Squid", Tier = 4, Rarity = "Uncommon", Price = 750, LuckBonus = 0.08, CatchBonus = 0.02, Odds = 6 },
	{ Id = "FireflyGrub", Name = "Firefly Grub", Tier = 5, Rarity = "Uncommon", Price = 1200, LuckBonus = 0.1, CatchBonus = 0.02, Odds = 6 },
{ Id = "StarryGrub", Name = "Starry Grub", Tier = 5, Rarity = "Uncommon", Price = 1500, LuckBonus = 0.11, CatchBonus = 0.02, Odds = 7 },
	{ Id = "BlueGlowWorm", Name = "Blue Glow Worm", Tier = 5, Rarity = "Uncommon", Price = 2000, LuckBonus = 0.13, CatchBonus = 0.02, Odds = 8 },
		{ Id = "SilverMinnow", Name = "Silver Minnow", Tier = 5, Rarity = "Uncommon", Price = 1800, LuckBonus = 0.12, CatchBonus = 0.02, Odds = 7 },
	{ Id = "MoonMoth", Name = "Moon Moth", Tier = 6, Rarity = "Uncommon", Price = 2500, LuckBonus = 0.14, CatchBonus = 0.03, Odds = 8 },
	{ Id = "LuminousLarva", Name = "Luminous Larva", Tier = 6, Rarity = "Uncommon", Price = 3500, LuckBonus = 0.16, CatchBonus = 0.03, Odds = 8 },
	{ Id = "FrostBerry", Name = "Frost Berry", Tier = 7, Rarity = "Rare", Price = 5000, LuckBonus = 0.2, CatchBonus = 0.04, Odds = 10 },
	{ Id = "CoralPearl", Name = "Coral Pearl", Tier = 7, Rarity = "Rare", Price = 7500, LuckBonus = 0.22, CatchBonus = 0.04, Odds = 12 },
	{ Id = "IceMite", Name = "Ice Mite", Tier = 8, Rarity = "Rare", Price = 10000, LuckBonus = 0.25, CatchBonus = 0.05, Odds = 15 },
	{ Id = "ArcticShrimp", Name = "Arctic Shrimp", Tier = 8, Rarity = "Rare", Price = 15000, LuckBonus = 0.28, CatchBonus = 0.05, Odds = 18 },
	{ Id = "PrismScale", Name = "Prism Scale", Tier = 9, Rarity = "Rare", Price = 22000, LuckBonus = 0.32, CatchBonus = 0.06, Odds = 20 },
	{ Id = "GlacierGrub", Name = "Glacier Grub", Tier = 9, Rarity = "Rare", Price = 30000, LuckBonus = 0.35, CatchBonus = 0.06, Odds = 20 },
	{ Id = "MagmaPepper", Name = "Magma Pepper", Tier = 10, Rarity = "Epic", Price = 45000, LuckBonus = 0.4, CatchBonus = 0.08, Odds = 25 },
	{ Id = "ThunderBug", Name = "Thunder Bug", Tier = 10, Rarity = "Epic", Price = 65000, LuckBonus = 0.45, CatchBonus = 0.08, Odds = 30 },
	{ Id = "VolcanicGrub", Name = "Volcanic Grub", Tier = 11, Rarity = "Epic", Price = 90000, LuckBonus = 0.5, CatchBonus = 0.1, Odds = 35 },
	{ Id = "StormFly", Name = "Storm Fly", Tier = 11, Rarity = "Epic", Price = 130000, LuckBonus = 0.55, CatchBonus = 0.1, Odds = 40 },
	{ Id = "LavaPearl", Name = "Lava Pearl", Tier = 12, Rarity = "Epic", Price = 180000, LuckBonus = 0.6, CatchBonus = 0.12, Odds = 45 },
	{ Id = "ElectricLeech", Name = "Electric Leech", Tier = 12, Rarity = "Epic", Price = 250000, LuckBonus = 0.65, CatchBonus = 0.12, Odds = 50 },
	{ Id = "GoldenStarfish", Name = "Golden Starfish", Tier = 13, Rarity = "Legendary", Price = 350000, LuckBonus = 0.75, CatchBonus = 0.15, Odds = 51 },
	{ Id = "EmeraldLotus", Name = "Emerald Lotus", Tier = 13, Rarity = "Legendary", Price = 500000, LuckBonus = 0.8, CatchBonus = 0.16, Odds = 60 },
	{ Id = "SunkenCrown", Name = "Sunken Crown", Tier = 14, Rarity = "Legendary", Price = 750000, LuckBonus = 0.9, CatchBonus = 0.17, Odds = 75 },
	{ Id = "RoyalJelly", Name = "Royal Jelly", Tier = 14, Rarity = "Legendary", Price = 1000000, LuckBonus = 1, CatchBonus = 0.18, Odds = 90 },
	{ Id = "AbyssCrystal", Name = "Abyss Crystal", Tier = 15, Rarity = "Legendary", Price = 1500000, LuckBonus = 1.1, CatchBonus = 0.2, Odds = 110 },
	{ Id = "AncientScale", Name = "Ancient Scale", Tier = 15, Rarity = "Legendary", Price = 2200000, LuckBonus = 1.2, CatchBonus = 0.22, Odds = 150 },
	{ Id = "SolarCore", Name = "Solar Core", Tier = 16, Rarity = "Mythic", Price = 3500000, LuckBonus = 1.4, CatchBonus = 0.25, Odds = 250 },
	{ Id = "VoidPearl", Name = "Void Pearl", Tier = 16, Rarity = "Mythic", Price = 5000000, LuckBonus = 1.6, CatchBonus = 0.28, Odds = 300 },
	{ Id = "CosmicLure", Name = "Cosmic Lure", Tier = 17, Rarity = "Secret", Price = 10000000, LuckBonus = 2, CatchBonus = 0.35, Odds = 1000 },
	{ Id = "StarfallBait", Name = "Starfall Bait", Tier = 17, Rarity = "Secret", Price = 15000000, LuckBonus = 2.2, CatchBonus = 0.38, Odds = 1500 },
	{ Id = "PhantomMinnow", Name = "Phantom Minnow", Tier = 18, Rarity = "Secret", Price = 25000000, LuckBonus = 2.5, CatchBonus = 0.4, Odds = 2000 },
	{ Id = "EclipseWorm", Name = "Eclipse Worm", Tier = 18, Rarity = "Secret", Price = 40000000, LuckBonus = 3, CatchBonus = 0.45, Odds = 2500 },
	{ Id = "CelestialPearl", Name = "Celestial Pearl", Tier = 19, Rarity = "Secret", Price = 65000000, LuckBonus = 3.5, CatchBonus = 0.5, Odds = 3000 },
{ Id = "CometLure", Name = "Comet Lure", Tier = 20, Rarity = "Secret", Price = 125000000, LuckBonus = 4.5, CatchBonus = 0.65, Odds = 6000 },
	{ Id = "EternalStarBait", Name = "Eternal Star Bait", Tier = 20, Rarity = "Secret", Price = 150000000, LuckBonus = 5, CatchBonus = 0.7, Odds = 7500 },
		{ Id = "InfinityBait", Name = "Infinity Bait", Tier = 20, Rarity = "Secret", Price = 100000000, LuckBonus = 4, CatchBonus = 0.6, Odds = 5000 },
}

GameData.Animals = {
	{ Id = "BlockyCarp", Name = "Blocky Carp", Biome = "ShallowPier", Rarity = "Common", Odds = 2, ValuePerSecond = 1 },
	{ Id = "MiniCrab", Name = "Mini Crab", Biome = "ShallowPier", Rarity = "Common", Odds = 3, ValuePerSecond = 2 },
	{ Id = "GreenFrog", Name = "Green Frog", Biome = "ShallowPier", Rarity = "Uncommon", Odds = 6, ValuePerSecond = 4 },
	{ Id = "RiverOtter", Name = "River Otter", Biome = "ShallowPier", Rarity = "Rare", Odds = 12, ValuePerSecond = 8 },
	{ Id = "GoldenTurtle", Name = "Golden Turtle", Biome = "ShallowPier", Rarity = "Rare", Odds = 18, ValuePerSecond = 12 },
	{ Id = "SpottedAxolotl", Name = "Spotted Axolotl", Biome = "ShallowPier", Rarity = "Epic", Odds = 30, ValuePerSecond = 20 },
	{ Id = "JungleCroc", Name = "Jungle Croc", Biome = "ShallowPier", Rarity = "Epic", Odds = 45, ValuePerSecond = 35 },
	{ Id = "EmeraldKoi", Name = "Emerald Koi", Biome = "ShallowPier", Rarity = "Legendary", Odds = 120, ValuePerSecond = 75 },

	{ Id = "SnowPenguin", Name = "Snow Penguin", Biome = "FrostyLagoon", Rarity = "Common", Odds = 4, ValuePerSecond = 15 },
	{ Id = "IceSeal", Name = "Ice Seal", Biome = "FrostyLagoon", Rarity = "Common", Odds = 6, ValuePerSecond = 20 },
	{ Id = "ArcticFox", Name = "Arctic Fox", Biome = "FrostyLagoon", Rarity = "Uncommon", Odds = 8, ValuePerSecond = 30 },
	{ Id = "FrostCod", Name = "Frost Cod", Biome = "FrostyLagoon", Rarity = "Rare", Odds = 15, ValuePerSecond = 50 },
	{ Id = "PolarBearCub", Name = "Polar Bear Cub", Biome = "FrostyLagoon", Rarity = "Rare", Odds = 20, ValuePerSecond = 75 },
	{ Id = "CrystalNarwhal", Name = "Crystal Narwhal", Biome = "FrostyLagoon", Rarity = "Epic", Odds = 35, ValuePerSecond = 120 },
	{ Id = "GlacierWalrus", Name = "Glacier Walrus", Biome = "FrostyLagoon", Rarity = "Legendary", Odds = 140, ValuePerSecond = 250 },

	{ Id = "AmmoniteShell", Name = "Ammonite Shell", Biome = "AncientAbyss", Rarity = "Common", Odds = 5, ValuePerSecond = 100 },
	{ Id = "CaveTrilobite", Name = "Cave Trilobite", Biome = "AncientAbyss", Rarity = "Common", Odds = 7, ValuePerSecond = 140 },
	{ Id = "Coelacanth", Name = "Coelacanth", Biome = "AncientAbyss", Rarity = "Uncommon", Odds = 10, ValuePerSecond = 200 },
	{ Id = "BoneEel", Name = "Bone Eel", Biome = "AncientAbyss", Rarity = "Rare", Odds = 18, ValuePerSecond = 300 },
	{ Id = "MiniPlesiosaur", Name = "Mini Plesiosaur", Biome = "AncientAbyss", Rarity = "Rare", Odds = 22, ValuePerSecond = 450 },
	{ Id = "ObsidianShark", Name = "Obsidian Shark", Biome = "AncientAbyss", Rarity = "Epic", Odds = 40, ValuePerSecond = 700 },
	{ Id = "AbyssalKraken", Name = "Abyssal Kraken", Biome = "AncientAbyss", Rarity = "Legendary", Odds = 150, ValuePerSecond = 1200 },
	{ Id = "VerdantBehemoth", Name = "Verdant Behemoth", Biome = "ShallowPier", Rarity = "Apex", Odds = 2500, ValuePerSecond = 150 },
	{ Id = "GlacialMonarch", Name = "Glacial Monarch", Biome = "FrostyLagoon", Rarity = "Apex", Odds = 5000, ValuePerSecond = 500 },
	{ Id = "PrimordialLeviathan", Name = "Primordial Leviathan", Biome = "AncientAbyss", Rarity = "Apex", Odds = 10000, ValuePerSecond = 2000 },

	-- Limited Egg exclusives. The dedicated biome key keeps these out of normal fishing pools.
	{ Id = "MoonlitKitsune", Name = "Moonlit Kitsune", Biome = "LimitedEgg", Rarity = "Exclusive", ShopTier = 1, Odds = 0, ValuePerSecond = 2500 },
	{ Id = "CrystalGriffin", Name = "Crystal Griffin", Biome = "LimitedEgg", Rarity = "Exclusive", ShopTier = 2, Odds = 0, ValuePerSecond = 5000 },
	{ Id = "CelestialPhoenix", Name = "Celestial Phoenix", Biome = "LimitedEgg", Rarity = "Exclusive", ShopTier = 3, Odds = 0, ValuePerSecond = 10000 },
	{ Id = "AstralLeviathan", Name = "Astral Leviathan", Biome = "LimitedEgg", Rarity = "Exclusive", ShopTier = 4, Odds = 0, ValuePerSecond = 25000 },
	{ Id = "EternalDragon", Name = "Eternal Dragon", Biome = "LimitedEgg", Rarity = "Exclusive", ShopTier = 5, Odds = 0, ValuePerSecond = 60000 },
	{ Id = "VoidSeraph", Name = "Void Seraph", Biome = "LimitedEgg", Rarity = "Exclusive", ShopTier = 6, Odds = 0, ValuePerSecond = 150000 },
}

GameData.TrainingBars = {
	{ Id = "RustyPullUpBar", Name = "Rusty Pull-Up Bar", Tier = 1, Price = 0, XPBonus = 0, PowerBonus = 0 },
	{ Id = "SteelTrainingBar", Name = "Steel Training Bar", Tier = 2, Price = 2500, XPBonus = 0.1, PowerBonus = 50 },
	{ Id = "CoralPowerBar", Name = "Coral Power Bar", Tier = 3, Price = 15000, XPBonus = 0.2, PowerBonus = 125 },
	{ Id = "GlacierIceBar", Name = "Glacier Ice Bar", Tier = 4, Price = 90000, XPBonus = 0.3, PowerBonus = 250 },
	{ Id = "InfernoFlameBar", Name = "Inferno Flame Bar", Tier = 5, Price = 500000, XPBonus = 0.45, PowerBonus = 500 },
	{ Id = "BlueFlameBar", Name = "Blue Flame Bar", Tier = 6, Price = 3000000, XPBonus = 0.6, PowerBonus = 900 },
	{ Id = "ThunderAuraBar", Name = "Thunder Aura Bar", Tier = 7, Price = 20000000, XPBonus = 0.8, PowerBonus = 1500 },
	{ Id = "CelestialVoidBar", Name = "Celestial Void Bar", Tier = 8, Price = 150000000, XPBonus = 1, PowerBonus = 2500 },
	{ Id = "RadiantStarBar", Name = "Radiant Star Bar", Tier = 9, Price = 500000000, XPBonus = 1.2, PowerBonus = 2900 },
	{ Id = "AstralCoreBar", Name = "Astral Core Bar", Tier = 10, Price = 2500000000, XPBonus = 1.4, PowerBonus = 3400 },
	{ Id = "EternalFlameBar", Name = "Eternal Flame Bar", Tier = 11, Price = 12500000000, XPBonus = 1.6, PowerBonus = 3900 },
	{ Id = "InfinityVoidBar", Name = "Infinity Void Bar", Tier = 12, Price = 62500000000, XPBonus = 2.0, PowerBonus = 4900 },
}

GameData.Training = {
	BaseEXPPerRep = 10,
	EXPRequired = 100,
	PowerPerLevel = 100,
	MaxLevel = 100,
	RepCooldown = 0.8,
	DoubleTapDuration = 5,
	DoubleTapCooldown = 30,
	DoubleTapMultiplier = 2,
}

GameData.Auras = {
	{ Id = "GentleBreeze", Name = "Gentle Breeze", Rarity = "Common", Color = Color3.fromRGB(190, 235, 255), Luck = 0.02, ReelSpeed = 0.02, XPBonus = 0.02, CashBonus = 0.02, Particle = "Wind", Price = 0 },
	{ Id = "WaterDroplet", Name = "Water Droplet", Rarity = "Common", Color = Color3.fromRGB(80, 190, 255), Luck = 0.03, ReelSpeed = 0.03, XPBonus = 0.02, CashBonus = 0.02, Particle = "Water", Price = 2500 },
	{ Id = "GreenSprout", Name = "Green Sprout", Rarity = "Uncommon", Color = Color3.fromRGB(80, 220, 115), Luck = 0.05, ReelSpeed = 0.03, XPBonus = 0.08, CashBonus = 0.04, Particle = "Leaves", Price = 8000 },
	{ Id = "SoftSparkle", Name = "Soft Sparkle", Rarity = "Uncommon", Color = Color3.fromRGB(255, 235, 150), Luck = 0.06, ReelSpeed = 0.05, XPBonus = 0.05, CashBonus = 0.06, Particle = "Sparkles", Price = 12000 },
	{ Id = "FrostMist", Name = "Frost Mist", Rarity = "Rare", Color = Color3.fromRGB(125, 220, 255), Luck = 0.1, ReelSpeed = 0.08, XPBonus = 0.08, CashBonus = 0.08, Particle = "Snow", Price = 30000 },
	{ Id = "GoldenGlow", Name = "Golden Glow", Rarity = "Rare", Color = Color3.fromRGB(255, 200, 65), Luck = 0.12, ReelSpeed = 0.06, XPBonus = 0.1, CashBonus = 0.12, Particle = "Glow", Price = 45000 },
	{ Id = "InfernoFlame", Name = "Inferno Flame", Rarity = "Epic", Color = Color3.fromRGB(255, 90, 35), Luck = 0.18, ReelSpeed = 0.12, XPBonus = 0.12, CashBonus = 0.15, Particle = "Fire", Price = 100000 },
	{ Id = "VoltStorm", Name = "Volt Storm", Rarity = "Epic", Color = Color3.fromRGB(90, 150, 255), Luck = 0.2, ReelSpeed = 0.18, XPBonus = 0.12, CashBonus = 0.12, Particle = "Electric", Price = 140000 },
	{ Id = "EmeraldAbyss", Name = "Emerald Abyss", Rarity = "Legendary", Color = Color3.fromRGB(25, 230, 135), Luck = 0.3, ReelSpeed = 0.18, XPBonus = 0.2, CashBonus = 0.2, Particle = "Emerald", Price = 400000 },
	{ Id = "PhantomVoid", Name = "Phantom Void", Rarity = "Legendary", Color = Color3.fromRGB(145, 80, 230), Luck = 0.35, ReelSpeed = 0.22, XPBonus = 0.18, CashBonus = 0.22, Particle = "Void", Price = 550000 },
	{ Id = "SolarEclipse", Name = "Solar Eclipse", Rarity = "Mythic", Color = Color3.fromRGB(255, 115, 45), Luck = 0.5, ReelSpeed = 0.3, XPBonus = 0.3, CashBonus = 0.3, Particle = "Solar", Price = 2500000 },
	{ Id = "CelestialAura", Name = "Celestial Aura", Rarity = "Secret", Color = Color3.fromRGB(100, 245, 240), Luck = 0.75, ReelSpeed = 0.4, XPBonus = 0.4, CashBonus = 0.5, Particle = "Celestial", Price = 10000000 },
}

GameData.PlotUpgrades = {
	{ Slots = 12, Price = 0 },
	{ Slots = 14, Price = 2500 },
	{ Slots = 16, Price = 10000 },
	{ Slots = 20, Price = 50000 },
	{ Slots = 25, Price = 250000 },
	{ Slots = 30, Price = 1000000 },
	{ Slots = 40, Price = 10000000 },
	{ Slots = 50, Price = 100000000 },
}

GameData.Shop = {
	LimitedEgg = {
		Id = "LimitedEgg",
		Price = 1000,
		Odds = { 40, 27, 18, 10, 4, 1 },
		OpenAmounts = { 1, 3, 10 },
	},
	SuperLuckyCast = { Id = "SuperLuckyCast", Price = 500, LuckMultiplier = 100, Duration = 1 },
	CashPacks = {
		{ Id = "CashSmall", Name = "$1K Cash", Amount = 1000, Price = 50 },
		{ Id = "CashMedium", Name = "$10K Cash", Amount = 10000, Price = 250 },
		{ Id = "CashLarge", Name = "$100K Cash", Amount = 100000, Price = 1000 },
	},
	ThrowPowerPacks = {
		{ Id = "PowerSmall", Amount = 100, Price = 100 },
		{ Id = "PowerMedium", Amount = 1000, Price = 750 },
		{ Id = "PowerLarge", Amount = 10000, Price = 5000 },
	},
	TradeTokenPacks = {
		{ Id = "TokenSmall", Amount = 10, Price = 100 },
		{ Id = "TokenMedium", Amount = 100, Price = 750 },
		{ Id = "TokenLarge", Amount = 1000, Price = 5000 },
	},
}

GameData.Events = {
	DailyRewards = {
		{ Day = 1, Cash = 500 },
		{ Day = 2, Cash = 1000 },
		{ Day = 3, Cash = 2500 },
		{ Day = 4, Cash = 5000 },
		{ Day = 5, Cash = 10000 },
		{ Day = 6, Cash = 25000 },
		{ Day = 7, Cash = 100000, TopReward = true },
	},
}

local function findById(list, id)
	for _, item in ipairs(list) do
		if item.Id == id then
			return item
		end
	end
	return nil
end

function GameData.GetRod(id)
	return findById(GameData.Rods, id)
end

function GameData.GetBait(id)
	return findById(GameData.Baits, id)
end

function GameData.GetAnimal(id)
	return findById(GameData.Animals, id)
end

function GameData.GetAura(id)
	return findById(GameData.Auras, id)
end

function GameData.GetBiome(id)
	for _, biome in ipairs(GameData.Biomes) do
		if biome.Id == id then
			return biome
		end
	end
	return nil
end

function GameData.GetTrainingBar(id)
	return findById(GameData.TrainingBars, id)
end

function GameData.GetLuckFromDistance(distance)
	local luck = 1
	for _, tier in ipairs(GameData.Throw.DistanceLuckTiers) do
		if distance >= tier.Distance then
			luck = tier.Luck
		else
			break
		end
	end
	return luck
end

function GameData.GetBiomeFromDistance(distance)
	local selected = GameData.Biomes[1]
	for _, biome in ipairs(GameData.Biomes) do
		if distance >= biome.RequiredDistance then
			selected = biome
		else
			break
		end
	end
	return selected
end

function GameData.GetAnimalsForBiome(biomeId)
	local result = {}
	for _, animal in ipairs(GameData.Animals) do
		if animal.Biome == biomeId then
			table.insert(result, animal)
		end
	end
	return result
end

function GameData.GetRarityOrder(rarity)
	local config = GameData.RarityConfig[rarity]
	return if config then config.Order else 0
end

function GameData.GetVariant(variantId)
	return GameData.Variants[variantId]
end

return GameData
