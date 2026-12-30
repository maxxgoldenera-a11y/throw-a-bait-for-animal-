--!strict
local Config = {}

Config.Debug = false

Config.DataStore = {
	Name = "ThrowABait_PlayerData_V1",
	AutoSaveInterval = 120,
	RetryCount = 3,
	RetryDelay = 2,
}

Config.Player = {
	StartingCash = 500,
	StartingThrowPower = 100,
	StartingFishingPower = 100,
	StartingPlotSlots = 12,
	StartingRod = "WoodenRod",
	StartingBait = "BreadCrumb",
	StartingAura = "GentleBreeze",
}

Config.Network = {
	MaxRequestsPerSecond = 8,
	DefaultCooldown = 0.15,
}

Config.Throw = {
	MinPower = 1,
	MaxPower = 1000000,
	Cooldown = 2,
	MaxDistance = 10000,
	MaxChargeSeconds = 3,
}

Config.Fishing = {
	CastCooldown = 2,
	RevealDuration = 3,
	AttractionDuration = 2.5,
}

Config.Training = {
	MaxLevel = 100,
	RepCooldown = 0.8,
	StartCooldown = 0.25,
	DoubleTapDuration = 5,
	DoubleTapCooldown = 30,
}

Config.Inventory = {
	MaxBackpackCapacity = 100,
	MaxPlotSlots = 50,
}

Config.Economy = {
	MaxCash = 9000000000000000,
	MaxTradeTokens = 9000000000000000,
}

Config.Event = {
	VaultInterval = 1800,
	VaultDuration = 300,
	DailyQuestDays = 7,
}

Config.Aura = {
	DefaultAura = "GentleBreeze",
}

return Config
