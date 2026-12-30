--!strict
-- Lightweight touch/mouse fishing controls. The server decides distance and catch.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("GameRemotes")
local requestCast = remotes:WaitForChild("RequestCast") :: RemoteEvent
local castResult = remotes:WaitForChild("CastResult") :: RemoteEvent
local catchReveal = remotes:WaitForChild("CatchReveal") :: RemoteEvent

local screen = Instance.new("ScreenGui")
screen.Name = "FishingHUD"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = false
screen.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Name = "FishingPanel"
panel.AnchorPoint = Vector2.new(0.5, 1)
panel.Position = UDim2.new(0.5, 0, 1, -28)
panel.Size = UDim2.fromOffset(270, 142)
panel.BackgroundColor3 = Color3.fromRGB(28, 31, 39)
panel.BorderSizePixel = 0
panel.Parent = screen

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 14)
panelCorner.Parent = panel

local panelStroke = Instance.new("UIStroke")
panelStroke.Color = Color3.fromRGB(10, 10, 13)
panelStroke.Thickness = 3
panelStroke.Parent = panel

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(12, 7)
title.Size = UDim2.new(1, -24, 0, 25)
title.Font = Enum.Font.GothamBlack
title.Text = "FISHING POWER"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextSize = 17
title.Parent = panel

local track = Instance.new("Frame")
track.Position = UDim2.fromOffset(16, 42)
track.Size = UDim2.fromOffset(28, 82)
track.BackgroundColor3 = Color3.fromRGB(55, 58, 67)
track.BorderSizePixel = 0
track.ClipsDescendants = true
track.Parent = panel

local trackCorner = Instance.new("UICorner")
trackCorner.CornerRadius = UDim.new(0, 7)
trackCorner.Parent = track

local fill = Instance.new("Frame")
fill.AnchorPoint = Vector2.new(0, 1)
fill.Position = UDim2.new(0, 0, 1, 0)
fill.Size = UDim2.new(1, 0, 0, 0)
fill.BackgroundColor3 = Color3.fromRGB(105, 235, 105)
fill.BorderSizePixel = 0
fill.Parent = track

local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(0, 7)
fillCorner.Parent = fill

local powerText = Instance.new("TextLabel")
powerText.BackgroundTransparency = 1
powerText.Position = UDim2.fromOffset(54, 42)
powerText.Size = UDim2.fromOffset(200, 25)
powerText.Font = Enum.Font.GothamBold
powerText.Text = "Tahan untuk mengisi"
powerText.TextColor3 = Color3.fromRGB(220, 225, 235)
powerText.TextSize = 13
powerText.TextXAlignment = Enum.TextXAlignment.Left
powerText.Parent = panel

local castButton = Instance.new("TextButton")
castButton.Position = UDim2.fromOffset(54, 72)
castButton.Size = UDim2.fromOffset(200, 52)
castButton.BackgroundColor3 = Color3.fromRGB(115, 205, 80)
castButton.BorderSizePixel = 0
castButton.Font = Enum.Font.GothamBlack
castButton.Text = "TAP TO CAST"
castButton.TextColor3 = Color3.fromRGB(20, 28, 18)
castButton.TextSize = 18
castButton.AutoButtonColor = true
castButton.Parent = panel

local buttonCorner = Instance.new("UICorner")
buttonCorner.CornerRadius = UDim.new(0, 10)
buttonCorner.Parent = castButton

local charging = false
local chargeStarted = 0
local chargeDuration = 3
local waitingForServer = false

local function beginCharge()
	if charging or waitingForServer then return end
	charging = true
	chargeStarted = os.clock()
	requestCast:FireServer("Start")
	powerText.Text = "Sedang mengisi..."
	castButton.Text = "LEPAS UNTUK MELEMPAR"
end

local function releaseCharge()
	if not charging then return end
	charging = false
	fill.Size = UDim2.new(1, 0, 0, 0)
	powerText.Text = "Melempar..."
	castButton.Text = "CASTING..."
	castButton.Active = false
	castButton.AutoButtonColor = false
	waitingForServer = true
	requestCast:FireServer("Release")
end

castButton.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		beginCharge()
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		releaseCharge()
	end
end)

RunService.RenderStepped:Connect(function()
	if not charging then return end
	local alpha = math.clamp((os.clock() - chargeStarted) / chargeDuration, 0, 1)
	fill.Size = UDim2.new(1, 0, alpha, 0)
	powerText.Text = "Power: " .. tostring(math.floor(alpha * 100)) .. "%"
end)

castResult.OnClientEvent:Connect(function(result)
	waitingForServer = false
	castButton.Active = true
	castButton.AutoButtonColor = true
	castButton.Text = "TAP TO CAST"

	if type(result) ~= "table" then return end
	if result.Success then
		powerText.Text = string.format("%s | %d studs | %.2fx Luck", result.Biome, result.Distance, result.Luck)
	else
		powerText.Text = tostring(result.Message or "Lemparan gagal.")
	end
end)

catchReveal.OnClientEvent:Connect(function(result)
	if type(result) ~= "table" then return end
	local tags = {}
	if result.Mutation and result.Mutation ~= "Normal" then table.insert(tags, tostring(result.Mutation)) end
	if result.Size and result.Size ~= "Normal" then table.insert(tags, tostring(result.Size)) end
	local modifiers = if #tags > 0 then " [" .. table.concat(tags, " + ") .. "]" else ""
	powerText.Text = string.format(
		"%s%s • %s • $%s/s",
		tostring(result.Name),
		modifiers,
		tostring(result.Rarity),
		tostring(result.ValuePerSecond)
	)
end)
