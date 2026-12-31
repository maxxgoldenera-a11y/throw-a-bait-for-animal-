--!strict
-- Compact mobile-friendly Rod & Bait shop and equipment UI.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local GameData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameData"))
local remotes = ReplicatedStorage:WaitForChild("GameRemotes")
local requestData = remotes:WaitForChild("RequestRodBaitData") :: RemoteEvent
local buyRod = remotes:WaitForChild("RequestBuyRod") :: RemoteEvent
local equipRod = remotes:WaitForChild("RequestEquipRod") :: RemoteEvent
local buyBait = remotes:WaitForChild("RequestBuyBait") :: RemoteEvent
local equipBait = remotes:WaitForChild("RequestEquipBait") :: RemoteEvent
local update = remotes:WaitForChild("RodBaitUpdate") :: RemoteEvent

local ownedRods: {[string]: boolean} = {}
local ownedBaits: {[string]: boolean} = {}
local equippedRod = ""
local equippedBait = ""
local cash = 0
local category = "Rod"

local gui = Instance.new("ScreenGui")
gui.Name = "RodBaitShopUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 18
gui.Parent = player:WaitForChild("PlayerGui")

local open = Instance.new("TextButton")
open.Name = "RodBaitButton"
open.Position = UDim2.new(0, 16, 0.34, 0)
open.Size = UDim2.fromOffset(112, 42)
open.BackgroundColor3 = Color3.fromRGB(40, 125, 175)
open.BorderSizePixel = 0
open.Font = Enum.Font.GothamBlack
open.Text = "ROD & BAIT"
open.TextColor3 = Color3.new(1, 1, 1)
open.TextSize = 13
open.Parent = gui
Instance.new("UICorner", open).CornerRadius = UDim.new(0, 9)

local panel = Instance.new("Frame")
panel.Name = "ShopPanel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.new(0.92, 0, 0.78, 0)
panel.BackgroundColor3 = Color3.fromRGB(25, 29, 39)
panel.BorderSizePixel = 0
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 14)
local sizeLimit = Instance.new("UISizeConstraint")
sizeLimit.MinSize = Vector2.new(285, 320)
sizeLimit.MaxSize = Vector2.new(580, 620)
sizeLimit.Parent = panel

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(14, 8)
title.Size = UDim2.new(1, -60, 0, 30)
title.Font = Enum.Font.GothamBlack
title.Text = "ROD & BAIT SHOP"
title.TextColor3 = Color3.new(1, 1, 1)
title.TextSize = 18
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local close = Instance.new("TextButton")
close.Position = UDim2.new(1, -42, 0, 8)
close.Size = UDim2.fromOffset(32, 30)
close.BackgroundColor3 = Color3.fromRGB(180, 65, 65)
close.BorderSizePixel = 0
close.Font = Enum.Font.GothamBlack
close.Text = "X"
close.TextColor3 = Color3.new(1, 1, 1)
close.TextSize = 14
close.Parent = panel
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 7)

local cashLabel = Instance.new("TextLabel")
cashLabel.BackgroundTransparency = 1
cashLabel.Position = UDim2.fromOffset(14, 39)
cashLabel.Size = UDim2.new(1, -28, 0, 22)
cashLabel.Font = Enum.Font.GothamBold
cashLabel.TextColor3 = Color3.fromRGB(190, 220, 190)
cashLabel.TextSize = 12
cashLabel.TextXAlignment = Enum.TextXAlignment.Left
cashLabel.Parent = panel

local tabs = Instance.new("Frame")
tabs.BackgroundTransparency = 1
tabs.Position = UDim2.fromOffset(12, 65)
tabs.Size = UDim2.new(1, -24, 0, 38)
tabs.Parent = panel

local function makeTab(label: string, x: number)
	local button = Instance.new("TextButton")
	button.Position = UDim2.new(x, 0, 0, 0)
	button.Size = UDim2.new(0.5, -4, 1, 0)
	button.BackgroundColor3 = Color3.fromRGB(55, 65, 82)
	button.BorderSizePixel = 0
	button.Font = Enum.Font.GothamBlack
	button.Text = label
	button.TextColor3 = Color3.new(1, 1, 1)
	button.TextSize = 13
	button.Parent = tabs
	Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)
	return button
end
local rodTab = makeTab("RODS", 0)
local baitTab = makeTab("BAITS", 0.5)

local status = Instance.new("TextLabel")
status.BackgroundTransparency = 1
status.Position = UDim2.fromOffset(14, 106)
status.Size = UDim2.new(1, -28, 0, 24)
status.Font = Enum.Font.Gotham
status.Text = "Pilih item untuk membeli atau equip."
status.TextColor3 = Color3.fromRGB(190, 200, 215)
status.TextSize = 11
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = panel

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(12, 132)
list.Size = UDim2.new(1, -24, 1, -144)
list.BackgroundColor3 = Color3.fromRGB(18, 21, 29)
list.BorderSizePixel = 0
list.ScrollBarThickness = 5
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.fromOffset(0, 0)
list.Parent = panel
Instance.new("UICorner", list).CornerRadius = UDim.new(0, 9)
local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 7)
padding.PaddingBottom = UDim.new(0, 7)
padding.PaddingLeft = UDim.new(0, 7)
padding.PaddingRight = UDim.new(0, 7)
padding.Parent = list
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local function render()
	cashLabel.Text = "Cash: $" .. tostring(cash)
	rodTab.BackgroundColor3 = if category == "Rod" then Color3.fromRGB(55, 145, 95) else Color3.fromRGB(55, 65, 82)
	baitTab.BackgroundColor3 = if category == "Bait" then Color3.fromRGB(55, 145, 95) else Color3.fromRGB(55, 65, 82)
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	local items = if category == "Rod" then GameData.Rods else GameData.Baits
	local owned = if category == "Rod" then ownedRods else ownedBaits
	local equipped = if category == "Rod" then equippedRod else equippedBait
	for index, item in ipairs(items) do
		local isOwned = owned[item.Id] == true
		local isEquipped = equipped == item.Id
		local card = Instance.new("Frame")
		card.LayoutOrder = index
		card.Size = UDim2.new(1, -2, 0, 72)
		card.BackgroundColor3 = Color3.fromRGB(38, 44, 57)
		card.BorderSizePixel = 0
		card.Parent = list
		Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)
		local name = Instance.new("TextLabel")
		name.BackgroundTransparency = 1
		name.Position = UDim2.fromOffset(9, 5)
		name.Size = UDim2.new(1, -112, 0, 22)
		name.Font = Enum.Font.GothamBold
		name.Text = item.Name .. (if isEquipped then " • ACTIVE" else "")
		name.TextColor3 = Color3.new(1, 1, 1)
		name.TextSize = 12
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Parent = card
		local detail = Instance.new("TextLabel")
		detail.BackgroundTransparency = 1
		detail.Position = UDim2.fromOffset(9, 29)
		detail.Size = UDim2.new(1, -112, 0, 35)
		detail.Font = Enum.Font.Gotham
		detail.TextColor3 = Color3.fromRGB(190, 200, 215)
		detail.TextSize = 10
		detail.TextXAlignment = Enum.TextXAlignment.Left
		detail.TextYAlignment = Enum.TextYAlignment.Top
		if category == "Rod" then
			detail.Text = string.format("%s • Power +%d • Luck +%d%% • Reel x%.2f • Odds %s", item.Rarity, item.PowerBonus, math.floor(item.LuckBonus * 100), item.ReelSpeed, tostring(item.Odds))
		else
			detail.Text = string.format("%s • Luck +%d%% • Catch +%d%% • Odds %s", item.Rarity, math.floor(item.LuckBonus * 100), math.floor(item.CatchBonus * 100), tostring(item.Odds))
		end
		detail.Parent = card
		local action = Instance.new("TextButton")
		action.AnchorPoint = Vector2.new(1, 0.5)
		action.Position = UDim2.new(1, -7, 0.5, 0)
		action.Size = UDim2.fromOffset(92, 34)
		action.BackgroundColor3 = if isEquipped then Color3.fromRGB(65, 135, 85) else Color3.fromRGB(65, 105, 155)
		action.BorderSizePixel = 0
		action.Font = Enum.Font.GothamBlack
		action.Text = if isEquipped then "ACTIVE" elseif isOwned then "EQUIP" else "$" .. tostring(item.Price)
		action.TextColor3 = Color3.new(1, 1, 1)
		action.TextSize = 11
		action.Parent = card
		Instance.new("UICorner", action).CornerRadius = UDim.new(0, 7)
		action.Active = not isEquipped and (isOwned or cash >= item.Price)
		action.AutoButtonColor = action.Active
		if action.Active then
			action.Activated:Connect(function()
				if category == "Rod" then
					if isOwned then equipRod:FireServer(item.Id) else buyRod:FireServer(item.Id) end
				else
					if isOwned then equipBait:FireServer(item.Id) else buyBait:FireServer(item.Id) end
				end
			end)
		end
	end
end

rodTab.Activated:Connect(function() category = "Rod"; render() end)
baitTab.Activated:Connect(function() category = "Bait"; render() end)
open.Activated:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then requestData:FireServer() end
end)
close.Activated:Connect(function() panel.Visible = false end)
update.OnClientEvent:Connect(function(data)
	if type(data) ~= "table" then return end
	if type(data.OwnedRods) == "table" then ownedRods = data.OwnedRods end
	if type(data.OwnedBaits) == "table" then ownedBaits = data.OwnedBaits end
	if type(data.Rod) == "string" then equippedRod = data.Rod end
	if type(data.Bait) == "string" then equippedBait = data.Bait end
	if type(data.Cash) == "number" then cash = data.Cash end
	if type(data.Message) == "string" and data.Message ~= "" then status.Text = data.Message end
	render()
end)
