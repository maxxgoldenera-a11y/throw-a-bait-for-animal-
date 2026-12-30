--!strict
-- Mobile-friendly Training UI: hold Train to perform reps; server validates progression.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local GameData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameData"))
local remotes = ReplicatedStorage:WaitForChild("GameRemotes")
local requestTraining = remotes:WaitForChild("RequestTraining") :: RemoteEvent
local stopTraining = remotes:WaitForChild("StopTraining") :: RemoteEvent
local upgradeBar = remotes:WaitForChild("RequestUpgradeTrainingBar") :: RemoteEvent
local update = remotes:WaitForChild("TrainingUpdate") :: RemoteEvent

local state = {
    Level = 1, XP = 0, XPToNext = GameData.Training.EXPRequired,
    ThrowPower = 100, NextCost = 100, TrainingBar = "RustyPullUpBar",
    XPBonus = 0, PowerBonus = 0, Cash = 0, Active = false,
}
local ownedBars: {[string]: boolean} = {RustyPullUpBar = true}
local holding = false
local holdToken = 0

local gui = Instance.new("ScreenGui")
gui.Name = "TrainingUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 17
gui.Parent = player:WaitForChild("PlayerGui")

local open = Instance.new("TextButton")
open.Name = "TrainingButton"
open.Position = UDim2.new(0, 16, 0.34, 96)
open.Size = UDim2.fromOffset(112, 42)
open.BackgroundColor3 = Color3.fromRGB(190, 115, 55)
open.BorderSizePixel = 0
open.Font = Enum.Font.GothamBlack
open.Text = "TRAINING"
open.TextColor3 = Color3.new(1, 1, 1)
open.TextSize = 14
open.Parent = gui
Instance.new("UICorner", open).CornerRadius = UDim.new(0, 9)

local panel = Instance.new("Frame")
panel.Name = "TrainingPanel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.new(0.92, 0, 0.72, 0)
panel.BackgroundColor3 = Color3.fromRGB(25, 29, 39)
panel.BorderSizePixel = 0
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 14)
local constraint = Instance.new("UISizeConstraint")
constraint.MinSize = Vector2.new(285, 330)
constraint.MaxSize = Vector2.new(520, 520)
constraint.Parent = panel

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(14, 8)
title.Size = UDim2.new(1, -58, 0, 30)
title.Font = Enum.Font.GothamBlack
title.Text = "TRAINING CENTER"
title.TextColor3 = Color3.new(1, 1, 1)
title.TextSize = 18
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local close = Instance.new("TextButton")
close.Position = UDim2.new(1, -42, 0, 8)
close.Size = UDim2.fromOffset(30, 30)
close.BackgroundColor3 = Color3.fromRGB(170, 65, 65)
close.BorderSizePixel = 0
close.Font = Enum.Font.GothamBlack
close.Text = "X"
close.TextColor3 = Color3.new(1, 1, 1)
close.TextSize = 13
close.Parent = panel
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 7)

local stats = Instance.new("TextLabel")
stats.BackgroundTransparency = 1
stats.Position = UDim2.fromOffset(14, 42)
stats.Size = UDim2.new(1, -28, 0, 58)
stats.Font = Enum.Font.GothamBold
stats.TextColor3 = Color3.fromRGB(215, 225, 235)
stats.TextSize = 12
stats.TextXAlignment = Enum.TextXAlignment.Left
stats.TextYAlignment = Enum.TextYAlignment.Top
stats.Parent = panel

local barTitle = Instance.new("TextLabel")
barTitle.BackgroundTransparency = 1
barTitle.Position = UDim2.fromOffset(14, 104)
barTitle.Size = UDim2.new(1, -28, 0, 22)
barTitle.Font = Enum.Font.GothamBlack
barTitle.Text = "TRAINING BARS"
barTitle.TextColor3 = Color3.fromRGB(180, 220, 190)
barTitle.TextSize = 13
barTitle.TextXAlignment = Enum.TextXAlignment.Left
barTitle.Parent = panel

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(12, 130)
list.Size = UDim2.new(1, -24, 1, -226)
list.BackgroundColor3 = Color3.fromRGB(18, 21, 29)
list.BorderSizePixel = 0
list.ScrollBarThickness = 5
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.fromOffset(0, 0)
list.Parent = panel
Instance.new("UICorner", list).CornerRadius = UDim.new(0, 8)
local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 6)
padding.PaddingBottom = UDim.new(0, 6)
padding.PaddingLeft = UDim.new(0, 6)
padding.PaddingRight = UDim.new(0, 6)
padding.Parent = list
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 5)
layout.Parent = list

local train = Instance.new("TextButton")
train.Position = UDim2.new(0, 12, 1, -86)
train.Size = UDim2.new(0.58, -8, 0, 38)
train.BackgroundColor3 = Color3.fromRGB(65, 155, 95)
train.BorderSizePixel = 0
train.Font = Enum.Font.GothamBlack
train.Text = "HOLD TO TRAIN"
train.TextColor3 = Color3.new(1, 1, 1)
train.TextSize = 13
train.Parent = panel
Instance.new("UICorner", train).CornerRadius = UDim.new(0, 8)

local doubleTap = Instance.new("TextButton")
doubleTap.Position = UDim2.new(0.58, 4, 1, -86)
doubleTap.Size = UDim2.new(0.42, -16, 0, 38)
doubleTap.BackgroundColor3 = Color3.fromRGB(75, 115, 185)
doubleTap.BorderSizePixel = 0
doubleTap.Font = Enum.Font.GothamBlack
doubleTap.Text = "2X REP"
doubleTap.TextColor3 = Color3.new(1, 1, 1)
doubleTap.TextSize = 12
doubleTap.Parent = panel
Instance.new("UICorner", doubleTap).CornerRadius = UDim.new(0, 8)

local status = Instance.new("TextLabel")
status.BackgroundTransparency = 1
status.Position = UDim2.new(0, 12, 1, -43)
status.Size = UDim2.new(1, -24, 0, 30)
status.Font = Enum.Font.Gotham
status.Text = "Tahan tombol Training untuk melakukan repetisi."
status.TextColor3 = Color3.fromRGB(185, 195, 210)
status.TextSize = 10
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = panel

local function renderBars()
    for _, child in ipairs(list:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end
    for index, bar in ipairs(GameData.TrainingBars) do
        local owned = ownedBars[bar.Id] == true
        local equipped = state.TrainingBar == bar.Id
        local card = Instance.new("Frame")
        card.LayoutOrder = index
        card.Size = UDim2.new(1, -2, 0, 58)
        card.BackgroundColor3 = Color3.fromRGB(38, 44, 57)
        card.BorderSizePixel = 0
        card.Parent = list
        Instance.new("UICorner", card).CornerRadius = UDim.new(0, 7)

        local name = Instance.new("TextLabel")
        name.BackgroundTransparency = 1
        name.Position = UDim2.fromOffset(8, 5)
        name.Size = UDim2.new(1, -105, 0, 20)
        name.Font = Enum.Font.GothamBold
        name.Text = bar.Name .. (if equipped then " • ACTIVE" else "")
        name.TextColor3 = Color3.new(1, 1, 1)
        name.TextSize = 11
        name.TextXAlignment = Enum.TextXAlignment.Left
        name.Parent = card

        local detail = Instance.new("TextLabel")
        detail.BackgroundTransparency = 1
        detail.Position = UDim2.fromOffset(8, 27)
        detail.Size = UDim2.new(1, -105, 0, 22)
        detail.Font = Enum.Font.Gotham
        detail.Text = string.format("XP +%d%% • Power +%d", math.floor(bar.XPBonus * 100), bar.PowerBonus)
        detail.TextColor3 = Color3.fromRGB(185, 200, 215)
        detail.TextSize = 10
        detail.TextXAlignment = Enum.TextXAlignment.Left
        detail.Parent = card

        local action = Instance.new("TextButton")
        action.AnchorPoint = Vector2.new(1, 0.5)
        action.Position = UDim2.new(1, -6, 0.5, 0)
        action.Size = UDim2.fromOffset(88, 32)
        action.BackgroundColor3 = if equipped then Color3.fromRGB(65, 135, 85) else Color3.fromRGB(65, 105, 155)
        action.BorderSizePixel = 0
        action.Font = Enum.Font.GothamBlack
        action.Text = if equipped then "ACTIVE" elseif owned then "EQUIP" else "$" .. tostring(bar.Price)
        action.TextColor3 = Color3.new(1, 1, 1)
        action.TextSize = 10
        action.Parent = card
        Instance.new("UICorner", action).CornerRadius = UDim.new(0, 6)
        action.Active = not equipped and (owned or state.Cash >= bar.Price)
        if action.Active then
            action.Activated:Connect(function()
                upgradeBar:FireServer(bar.Id)
            end)
        end
    end
end

local function render()
    stats.Text = string.format(
        "Level %d  •  Throw Power %d\nXP %d / %d  •  Next cost $%d\nXP Bonus +%d%%  •  Bar Power +%d",
        state.Level, state.ThrowPower, state.XP, state.XPToNext, state.NextCost,
        math.floor(state.XPBonus * 100), state.PowerBonus
    )
    train.Text = if state.Active then "TRAINING..." else "HOLD TO TRAIN"
    renderBars()
end

local function beginTraining()
    if holding then return end
    holding = true
    holdToken += 1
    local token = holdToken
    requestTraining:FireServer("Start")
    task.spawn(function()
        while holding and token == holdToken and panel.Visible do
            requestTraining:FireServer("Rep")
            task.wait(0.82)
        end
    end)
end

local function endTraining()
    if not holding then return end
    holding = false
    holdToken += 1
    stopTraining:FireServer()
end

train.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        beginTraining()
    end
end)
train.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        endTraining()
    end
end)
UserInputService.WindowFocusReleased:Connect(endTraining)
doubleTap.Activated:Connect(function()
    requestTraining:FireServer("DoubleTap")
end)
open.Activated:Connect(function()
    panel.Visible = not panel.Visible
    if panel.Visible then requestTraining:FireServer("Start"); requestTraining:FireServer("Stop") end
end)
close.Activated:Connect(function()
    endTraining()
    panel.Visible = false
end)
update.OnClientEvent:Connect(function(data)
    if type(data) ~= "table" then return end
    for key in pairs(state) do
        if data[key] ~= nil then state[key] = data[key] end
    end
    if type(data.OwnedBars) == "table" then ownedBars = data.OwnedBars end
    render()
end)

render()
