--!strict
-- Mobile-friendly backpack and plot management interface.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(shared:WaitForChild("GameData"))
local remotes = ReplicatedStorage:WaitForChild("GameRemotes")
local pickup = remotes:WaitForChild("RequestPickupAnimal") :: RemoteEvent
local sell = remotes:WaitForChild("RequestSellAnimal") :: RemoteEvent
local sellAll = remotes:WaitForChild("RequestSellAll") :: RemoteEvent
local upgrade = remotes:WaitForChild("RequestUpgradePlot") :: RemoteEvent
local inventoryUpdate = remotes:WaitForChild("InventoryUpdate") :: RemoteEvent
local collectionUpdate = remotes:WaitForChild("CollectionUpdate") :: RemoteEvent
local plotUpdate = remotes:WaitForChild("PlotUpdate") :: RemoteEvent

local inventory: {any} = {}
local collection: {any} = {}
local used, capacity = 0, 12
local tab = "Backpack"

local gui = Instance.new("ScreenGui")
gui.Name = "InventoryPlotUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 19
gui.Parent = player:WaitForChild("PlayerGui")

local open = Instance.new("TextButton")
open.Name = "InventoryButton"
open.Position = UDim2.new(0, 16, 0.34, 48)
open.Size = UDim2.fromOffset(112, 42)
open.BackgroundColor3 = Color3.fromRGB(75, 125, 95)
open.BorderSizePixel = 0
open.Font = Enum.Font.GothamBlack
open.Text = "INVENTORY"
open.TextColor3 = Color3.new(1, 1, 1)
open.TextSize = 12
open.Parent = gui
Instance.new("UICorner", open).CornerRadius = UDim.new(0, 9)

local panel = Instance.new("Frame")
panel.Name = "InventoryPanel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.new(0.92, 0, 0.78, 0)
panel.BackgroundColor3 = Color3.fromRGB(25, 29, 39)
panel.BorderSizePixel = 0
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 14)
local constraint = Instance.new("UISizeConstraint")
constraint.MinSize = Vector2.new(285, 320)
constraint.MaxSize = Vector2.new(600, 620)
constraint.Parent = panel

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(14, 8)
title.Size = UDim2.new(1, -60, 0, 30)
title.Font = Enum.Font.GothamBlack
title.Text = "INVENTORY & PLOT"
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

local summary = Instance.new("TextLabel")
summary.BackgroundTransparency = 1
summary.Position = UDim2.fromOffset(14, 39)
summary.Size = UDim2.new(1, -28, 0, 22)
summary.Font = Enum.Font.GothamBold
summary.TextColor3 = Color3.fromRGB(190, 210, 195)
summary.TextSize = 12
summary.TextXAlignment = Enum.TextXAlignment.Left
summary.Parent = panel

local function button(parent: Instance, label: string, x: number, width: number)
	local b = Instance.new("TextButton")
	b.Position = UDim2.new(x, 0, 0, 0)
	b.Size = UDim2.new(width, -4, 1, 0)
	b.BackgroundColor3 = Color3.fromRGB(55, 65, 82)
	b.BorderSizePixel = 0
	b.Font = Enum.Font.GothamBlack
	b.Text = label
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextSize = 11
	b.Parent = parent
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
	return b
end

local tabs = Instance.new("Frame")
tabs.BackgroundTransparency = 1
tabs.Position = UDim2.fromOffset(12, 65)
tabs.Size = UDim2.new(1, -24, 0, 34)
tabs.Parent = panel
local backpackTab = button(tabs, "BACKPACK", 0, 0.5)
local plotTab = button(tabs, "PLOT", 0.5, 0.5)

local actions = Instance.new("Frame")
actions.BackgroundTransparency = 1
actions.Position = UDim2.fromOffset(12, 105)
actions.Size = UDim2.new(1, -24, 0, 34)
actions.Parent = panel
local sellAllButton = button(actions, "SELL ALL", 0, 0.48)
sellAllButton.BackgroundColor3 = Color3.fromRGB(155, 85, 55)
local upgradeButton = button(actions, "UPGRADE PLOT", 0.5, 0.5)
upgradeButton.BackgroundColor3 = Color3.fromRGB(65, 125, 85)

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(12, 145)
list.Size = UDim2.new(1, -24, 1, -157)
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

local function animalName(entry: any): string
	local animal = if type(entry) == "table" then GameData.GetAnimal(tostring(entry.AnimalId or "")) else GameData.GetAnimal(tostring(entry))
	local name = if animal then animal.Name else "Unknown animal"
	local variant = if type(entry) == "table" then tostring(entry.Variant or "Normal") else "Normal"
	return name .. (if variant ~= "Normal" then " [" .. variant .. "]" else "")
end

local function render()
	summary.Text = string.format("PLOT %d/%d  •  BACKPACK %d/%d", used, capacity, #inventory, GameData.Settings.MaxBackpackCapacity)
	backpackTab.BackgroundColor3 = if tab == "Backpack" then Color3.fromRGB(55, 135, 85) else Color3.fromRGB(55, 65, 82)
	plotTab.BackgroundColor3 = if tab == "Plot" then Color3.fromRGB(55, 135, 85) else Color3.fromRGB(55, 65, 82)
	for _, child in ipairs(list:GetChildren()) do if child:IsA("Frame") then child:Destroy() end end
	local entries = if tab == "Backpack" then inventory else collection
	sellAllButton.Text = if tab == "Backpack" then "SELL BACKPACK" else "SELL PLOT"
	upgradeButton.Visible = tab == "Plot"
	for index, entry in ipairs(entries) do
		local card = Instance.new("Frame")
		card.LayoutOrder = index
		card.Size = UDim2.new(1, -2, 0, 54)
		card.BackgroundColor3 = Color3.fromRGB(38, 44, 57)
		card.BorderSizePixel = 0
		card.Parent = list
		Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromOffset(9, 5)
		label.Size = UDim2.new(1, -112, 1, -10)
		label.Font = Enum.Font.GothamBold
		label.Text = animalName(entry)
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextSize = 12
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextTruncate = Enum.TextTruncate.AtEnd
		label.Parent = card
		local action = Instance.new("TextButton")
		action.AnchorPoint = Vector2.new(1, 0.5)
		action.Position = UDim2.new(1, -7, 0.5, 0)
		action.Size = UDim2.fromOffset(94, 34)
		action.BackgroundColor3 = Color3.fromRGB(155, 85, 55)
		action.BorderSizePixel = 0
		action.Font = Enum.Font.GothamBlack
		action.Text = if tab == "Plot" then "PICKUP / SELL" else "SELL"
		action.TextColor3 = Color3.new(1, 1, 1)
		action.TextSize = 10
		action.Parent = card
		Instance.new("UICorner", action).CornerRadius = UDim.new(0, 7)
		action.Activated:Connect(function()
			if tab == "Plot" then
				-- The player can choose to pickup or sell from the Plot via the prompt.
				pickup:FireServer(index)
			else
				sell:FireServer("Backpack", index)
			end
		end)
	end
	if #entries == 0 then
		local empty = Instance.new("TextLabel")
		empty.BackgroundTransparency = 1
		empty.Size = UDim2.new(1, -10, 0, 54)
		empty.Font = Enum.Font.GothamBold
		empty.Text = "Belum ada hewan di bagian ini."
		empty.TextColor3 = Color3.fromRGB(190, 200, 215)
		empty.TextSize = 12
		empty.Parent = list
	end
end

backpackTab.Activated:Connect(function() tab = "Backpack"; render() end)
plotTab.Activated:Connect(function() tab = "Plot"; render() end)
sellAllButton.Activated:Connect(function() sellAll:FireServer(tab) end)
upgradeButton.Activated:Connect(function() upgrade:FireServer() end)
open.Activated:Connect(function() panel.Visible = not panel.Visible end)
close.Activated:Connect(function() panel.Visible = false end)
inventoryUpdate.OnClientEvent:Connect(function(data) if type(data) == "table" then inventory = data; render() end end)
collectionUpdate.OnClientEvent:Connect(function(data) if type(data) == "table" then collection = data; render() end end)
plotUpdate.OnClientEvent:Connect(function(data)
	if type(data) == "table" then
		used = tonumber(data.Used) or used
		capacity = tonumber(data.Capacity) or capacity
		render()
	end
end)
