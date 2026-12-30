--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local GameData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameData"))
local remotes = ReplicatedStorage:WaitForChild("GameRemotes")
local requestEquip = remotes:WaitForChild("RequestEquipAura") :: RemoteEvent
local requestBuy = remotes:WaitForChild("RequestBuyAura") :: RemoteEvent
local requestData = remotes:WaitForChild("RequestAuraData") :: RemoteEvent
local auraUpdate = remotes:WaitForChild("AuraUpdate") :: RemoteEvent
local owned: {[string]: boolean} = {}
local equipped = ""
local cash = 0

local gui = Instance.new("ScreenGui")
gui.Name = "AuraMenuUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 19
gui.Parent = player:WaitForChild("PlayerGui")

local open = Instance.new("TextButton")
open.Name = "AuraButton"
open.Position = UDim2.new(0, 16, 0.34, 48)
open.Size = UDim2.fromOffset(112, 42)
open.BackgroundColor3 = Color3.fromRGB(145, 80, 210)
open.BorderSizePixel = 0
open.Font = Enum.Font.GothamBlack
open.Text = "AURAS"
open.TextColor3 = Color3.new(1, 1, 1)
open.TextSize = 16
open.Parent = gui
Instance.new("UICorner", open).CornerRadius = UDim.new(0, 10)
local openStroke = Instance.new("UIStroke")
openStroke.Color = Color3.fromRGB(10, 10, 15)
openStroke.Thickness = 3
openStroke.Parent = open

local panel = Instance.new("Frame")
panel.Name = "AuraPanel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.new(0.9, 0, 0.75, 0)
panel.BackgroundColor3 = Color3.fromRGB(27, 31, 42)
panel.BorderSizePixel = 0
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 15)
local panelStroke = Instance.new("UIStroke")
panelStroke.Color = Color3.fromRGB(8, 9, 13)
panelStroke.Thickness = 4
panelStroke.Parent = panel
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(560, 570)
limit.MinSize = Vector2.new(280, 300)
limit.Parent = panel

local heading = Instance.new("TextLabel")
heading.BackgroundTransparency = 1
heading.Position = UDim2.fromOffset(14, 8)
heading.Size = UDim2.new(1, -60, 0, 32)
heading.Font = Enum.Font.GothamBlack
heading.Text = "AURA COLLECTION & SHOP"
heading.TextColor3 = Color3.new(1, 1, 1)
heading.TextSize = 17
heading.TextXAlignment = Enum.TextXAlignment.Left
heading.Parent = panel

local close = Instance.new("TextButton")
close.Position = UDim2.new(1, -42, 0, 8)
close.Size = UDim2.fromOffset(32, 32)
close.BackgroundColor3 = Color3.fromRGB(200, 65, 65)
close.BorderSizePixel = 0
close.Font = Enum.Font.GothamBlack
close.Text = "X"
close.TextColor3 = Color3.new(1, 1, 1)
close.TextSize = 15
close.Parent = panel
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 8)

local status = Instance.new("TextLabel")
status.BackgroundTransparency = 1
status.Position = UDim2.fromOffset(14, 42)
status.Size = UDim2.new(1, -28, 0, 28)
status.Font = Enum.Font.GothamBold
status.Text = "Aura hanya bisa diperoleh melalui pembelian di Aura Shop."
status.TextColor3 = Color3.fromRGB(195, 205, 220)
status.TextSize = 11
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = panel

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(12, 76)
list.Size = UDim2.new(1, -24, 1, -88)
list.BackgroundColor3 = Color3.fromRGB(19, 22, 31)
list.BorderSizePixel = 0
list.ScrollBarThickness = 5
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.fromOffset(0, 0)
list.Parent = panel
Instance.new("UICorner", list).CornerRadius = UDim.new(0, 9)
local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 8)
padding.PaddingBottom = UDim.new(0, 8)
padding.PaddingLeft = UDim.new(0, 8)
padding.PaddingRight = UDim.new(0, 8)
padding.Parent = list
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 7)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local function render()
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	for index, aura in ipairs(GameData.Auras) do
		local isOwned = owned[aura.Id] == true
		local isEquipped = equipped == aura.Id
		local card = Instance.new("Frame")
		card.LayoutOrder = index
		card.Size = UDim2.new(1, -4, 0, 94)
		card.BackgroundColor3 = Color3.fromRGB(39, 44, 58)
		card.BorderSizePixel = 0
		card.Parent = list
		Instance.new("UICorner", card).CornerRadius = UDim.new(0, 9)
		local stroke = Instance.new("UIStroke")
		stroke.Color = aura.Color
		stroke.Thickness = 2
		stroke.Transparency = if isOwned then 0.1 else 0.65
		stroke.Parent = card

		local name = Instance.new("TextLabel")
		name.BackgroundTransparency = 1
		name.Position = UDim2.fromOffset(10, 6)
		name.Size = UDim2.new(1, -118, 0, 23)
		name.Font = Enum.Font.GothamBlack
		name.Text = aura.Name .. (if isEquipped then "  •  EQUIPPED" else "")
		name.TextColor3 = if isOwned then aura.Color else Color3.fromRGB(150, 155, 165)
		name.TextSize = 14
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Parent = card

		local stats = Instance.new("TextLabel")
		stats.BackgroundTransparency = 1
		stats.Position = UDim2.fromOffset(10, 33)
		stats.Size = UDim2.new(1, -118, 0, 48)
		stats.Font = Enum.Font.Gotham
		stats.Text = string.format("%s  •  Luck +%d%%\nReel +%d%%  •  XP +%d%%  •  Cash +%d%%",
			aura.Rarity, math.floor(aura.Luck * 100), math.floor(aura.ReelSpeed * 100),
			math.floor(aura.XPBonus * 100), math.floor(aura.CashBonus * 100))
		stats.TextColor3 = Color3.fromRGB(205, 210, 220)
		stats.TextSize = 10
		stats.TextXAlignment = Enum.TextXAlignment.Left
		stats.TextYAlignment = Enum.TextYAlignment.Center
		stats.Parent = card

		local button = Instance.new("TextButton")
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Position = UDim2.new(1, -8, 0.5, 0)
		button.Size = UDim2.fromOffset(94, 34)
		button.BackgroundColor3 = if isEquipped then Color3.fromRGB(70, 150, 95) elseif isOwned then Color3.fromRGB(70, 100, 160) else Color3.fromRGB(175, 125, 55)
		button.BorderSizePixel = 0
		button.Font = Enum.Font.GothamBlack
		button.Text = if isEquipped then "ACTIVE" elseif isOwned then "EQUIP" else "$" .. tostring(aura.Price or 0)
		button.TextColor3 = Color3.new(1, 1, 1)
		button.TextSize = 11
		button.Parent = card
		Instance.new("UICorner", button).CornerRadius = UDim.new(0, 7)
		button.Active = not isEquipped and (isOwned or cash >= (aura.Price or 0))
		button.AutoButtonColor = button.Active
		if button.Active then
			button.Activated:Connect(function()
				if isOwned then requestEquip:FireServer(aura.Id) else requestBuy:FireServer(aura.Id) end
			end)
		end
	end
end

open.Activated:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then requestData:FireServer() end
end)
close.Activated:Connect(function() panel.Visible = false end)
auraUpdate.OnClientEvent:Connect(function(data)
	if type(data) ~= "table" then return end
	if type(data.Owned) == "table" then owned = data.Owned end
	if type(data.Equipped) == "string" then equipped = data.Equipped end
	if type(data.Cash) == "number" then cash = data.Cash end
	if type(data.Message) == "string" then status.Text = data.Message
	else status.Text = "Cash: $" .. tostring(cash) .. " • Aura hanya tersedia melalui Aura Shop." end
	render()
end)
