--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}

local REMOTE_NAMES = {
	-- General / HUD
	"Notify",
	"UpdateHUD",
	"RequestOpenMenu",

	-- Fishing
	"RequestCast",
	"RequestSetPowerSettings",
	"PowerSettingsUpdate",
	"CastResult",
	"FishingUpdate",
	"CatchReveal",
	"RequestCancelCast",

	-- Training
	"RequestTraining",
	"StopTraining",
	"TrainingUpdate",
	"RequestUpgradeTrainingBar",

	-- Rods and bait
	"RequestBuyRod",
	"RequestEquipRod",
	"RequestBuyBait",
	"RequestEquipBait",
	"RequestRodBaitData",
	"RodBaitUpdate",

	-- Aura
	"RequestEquipAura",
	"RequestBuyAura",
	"RequestAuraData",
	"AuraUpdate",

	-- Inventory / plot
	"RequestPickupAnimal",
	"RequestSellAnimal",
	"RequestSellAll",
	"RequestUpgradePlot",
	"RequestEquipSkin",
	"RequestBuySkin",
	"InventoryUpdate",
	"PlotUpdate",

	-- Collection / index
	"CollectionUpdate",
	"IndexUpdate",
	"RequestCollectionData",

	-- Shop / gacha
	"RequestBuyShopItem",
	"RequestGacha",
	"GachaResult",
	"RequestLimitedPurchase",
	"RequestGiftRecipients",
	"LimitedPurchasePrompt",
	"LimitedPurchaseStatus",

	-- Events
	"RequestDailyReward",
}

local function getFolder(): Folder
	local folder = ReplicatedStorage:FindFirstChild("GameRemotes")
	if folder and folder:IsA("Folder") then
		return folder
	end
	local newFolder = Instance.new("Folder")
	newFolder.Name = "GameRemotes"
	newFolder.Parent = ReplicatedStorage
	return newFolder
end

function Remotes.Initialize(): Folder
	local folder = getFolder()
	for _, remoteName in ipairs(REMOTE_NAMES) do
		local existing = folder:FindFirstChild(remoteName)
		if existing and not existing:IsA("RemoteEvent") then
			existing:Destroy()
			existing = nil
		end
		if not existing then
			local remote = Instance.new("RemoteEvent")
			remote.Name = remoteName
			remote.Parent = folder
		end
	end
	return folder
end

function Remotes.Get(name: string): RemoteEvent
	local folder = ReplicatedStorage:WaitForChild("GameRemotes")
	local remote = folder:WaitForChild(name)
	assert(remote:IsA("RemoteEvent"), name .. " is not a RemoteEvent")
	return remote
end

function Remotes.GetAll(): {[string]: RemoteEvent}
	local result: {[string]: RemoteEvent} = {}
	for _, remoteName in ipairs(REMOTE_NAMES) do result[remoteName] = Remotes.Get(remoteName) end
	return result
end

function Remotes.GetNames(): {string}
	return table.clone(REMOTE_NAMES)
end

return Remotes
