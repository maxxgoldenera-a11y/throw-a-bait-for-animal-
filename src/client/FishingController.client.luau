--!strict
-- Mobile-friendly fishing HUD with persistent Max/Custom Power settings.
-- The server remains authoritative for the actual Throw Power and cast result.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("GameRemotes")
local requestCast = remotes:WaitForChild("RequestCast") :: RemoteEvent
local castResult = remotes:WaitForChild("CastResult") :: RemoteEvent
local catchReveal = remotes:WaitForChild("CatchReveal") :: RemoteEvent
local requestPowerSettings = remotes:WaitForChild("RequestSetPowerSettings") :: RemoteEvent
local powerSettingsUpdate = remotes:WaitForChild("PowerSettingsUpdate") :: RemoteEvent

local screen = Instance.new("ScreenGui")
screen.Name = "FishingHUD"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = false
screen.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Name = "FishingPanel"
panel.AnchorPoint = Vector2.new(0.5, 1)
panel.Position = UDim2.new(0.5, 0, 1, -18)
panel.Size = UDim2.fromOffset(300, 232)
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

local function makeLabel(name: string, text: string, position: UDim2, size: UDim2, textSize: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Position = position
	label.Size = size
	label.Font = Enum.Font.GothamBold
	label.Text = text
	label.TextColor3 = Color3.fromRGB(235, 238, 245)
	label.TextSize = textSize
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = panel
	return label
end

local function makeButton(name: string, text: string, position: UDim2, size: UDim2): TextButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Position = position
	button.Size = size
	button.BackgroundColor3 = Color3.fromRGB(55, 59, 70)
	button.BorderSizePixel = 0
	button.Font = Enum.Font.GothamBold
	button.Text = text
	button.TextColor3 = Color3.new(1, 1, 1)
	button.TextSize = 13
	button.AutoButtonColor = true
	button.Parent = panel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = button
	return button
end

local title = makeLabel("Title", "FISHING POWER", UDim2.fromOffset(14, 8), UDim2.new(1, -28, 0, 24), 17)
title.Font = Enum.Font.GothamBlack
title.TextXAlignment = Enum.TextXAlignment.Center

local maxButton = makeButton("MaxPowerButton", "MAX POWER", UDim2.fromOffset(14, 39), UDim2.fromOffset(130, 31))
local customButton = makeButton("CustomPowerButton", "CUSTOM POWER", UDim2.fromOffset(156, 39), UDim2.fromOffset(130, 31))

local sliderLabel = makeLabel("SliderLabel", "Custom Power: 100%", UDim2.fromOffset(16, 78), UDim2.new(1, -32, 0, 20), 13)
local sliderTrack = Instance.new("Frame")
sliderTrack.Name = "CustomPowerSlider"
sliderTrack.Position = UDim2.fromOffset(17, 105)
sliderTrack.Size = UDim2.new(1, -34, 0, 14)
sliderTrack.BackgroundColor3 = Color3.fromRGB(62, 66, 77)
sliderTrack.BorderSizePixel = 0
sliderTrack.Parent = panel
local sliderCorner = Instance.new("UICorner")
sliderCorner.CornerRadius = UDim.new(1, 0)
sliderCorner.Parent = sliderTrack

local sliderFill = Instance.new("Frame")
sliderFill.Name = "Fill"
sliderFill.Size = UDim2.new(1, 0, 1, 0)
sliderFill.BackgroundColor3 = Color3.fromRGB(115, 205, 80)
sliderFill.BorderSizePixel = 0
sliderFill.Parent = sliderTrack
local sliderFillCorner = Instance.new("UICorner")
sliderFillCorner.CornerRadius = UDim.new(1, 0)
sliderFillCorner.Parent = sliderFill

local sliderKnob = Instance.new("Frame")
sliderKnob.Name = "Knob"
sliderKnob.AnchorPoint = Vector2.new(0.5, 0.5)
sliderKnob.Position = UDim2.new(1, 0, 0.5, 0)
sliderKnob.Size = UDim2.fromOffset(20, 20)
sliderKnob.BackgroundColor3 = Color3.fromRGB(245, 245, 245)
sliderKnob.BorderSizePixel = 0
sliderKnob.Parent = sliderTrack
local knobCorner = Instance.new("UICorner")
knobCorner.CornerRadius = UDim.new(1, 0)
knobCorner.Parent = sliderKnob

local chargeLabel = makeLabel("ChargeLabel", "Tahan untuk mengisi", UDim2.fromOffset(16, 132), UDim2.new(1, -32, 0, 19), 12)
local chargeTrack = Instance.new("Frame")
chargeTrack.Name = "ChargeTrack"
chargeTrack.Position = UDim2.fromOffset(16, 155)
chargeTrack.Size = UDim2.new(1, -32, 0, 12)
chargeTrack.BackgroundColor3 = Color3.fromRGB(55, 58, 67)
chargeTrack.BorderSizePixel = 0
chargeTrack.ClipsDescendants = true
chargeTrack.Parent = panel
local chargeCorner = Instance.new("UICorner")
chargeCorner.CornerRadius = UDim.new(1, 0)
chargeCorner.Parent = chargeTrack

local chargeFill = Instance.new("Frame")
chargeFill.Name = "ChargeFill"
chargeFill.Size = UDim2.new(0, 0, 1, 0)
chargeFill.BackgroundColor3 = Color3.fromRGB(105, 235, 105)
chargeFill.BorderSizePixel = 0
chargeFill.Parent = chargeTrack
local chargeFillCorner = Instance.new("UICorner")
chargeFillCorner.CornerRadius = UDim.new(1, 0)
chargeFillCorner.Parent = chargeFill

local castButton = makeButton("CastButton", "TAP TO CAST", UDim2.fromOffset(16, 180), UDim2.new(1, -32, 0, 40))
castButton.BackgroundColor3 = Color3.fromRGB(115, 205, 80)
castButton.TextColor3 = Color3.fromRGB(20, 28, 18)
castButton.TextSize = 16
castButton.Font = Enum.Font.GothamBlack

local mode = "Max"
local customPercent = 100
local draggingSlider = false
local charging = false
local chargeStarted = 0
local chargeDuration = 3
local waitingForServer = false

local function refreshPowerUI()
	local customEnabled = mode == "Custom"
	maxButton.BackgroundColor3 = if customEnabled then Color3.fromRGB(55, 59, 70) else Color3.fromRGB(85, 155, 65)
	customButton.BackgroundColor3 = if customEnabled then Color3.fromRGB(85, 155, 65) else Color3.fromRGB(55, 59, 70)
	sliderTrack.BackgroundTransparency = if customEnabled then 0 else 0.45
	sliderFill.BackgroundTransparency = if customEnabled then 0 else 0.45
	sliderKnob.BackgroundTransparency = if customEnabled then 0 else 0.35
	sliderLabel.Text = "Custom Power: " .. tostring(customPercent) .. "%"
	local alpha = customPercent / 100
	sliderFill.Size = UDim2.new(alpha, 0, 1, 0)
	sliderKnob.Position = UDim2.new(alpha, 0, 0.5, 0)
end

local function sendPowerSettings()
	requestPowerSettings:FireServer(mode, customPercent)
	refreshPowerUI()
end

local function setSliderFromX(x: number)
	local width = sliderTrack.AbsoluteSize.X
	if width <= 0 then return end
	local alpha = math.clamp((x - sliderTrack.AbsolutePosition.X) / width, 0, 1)
	customPercent = math.clamp(math.floor(alpha * 100 + 0.5), 1, 100)
	refreshPowerUI()
end

maxButton.Activated:Connect(function()
	mode = "Max"
	sendPowerSettings()
end)

customButton.Activated:Connect(function()
	mode = "Custom"
	sendPowerSettings()
end)

sliderTrack.InputBegan:Connect(function(input)
	if mode ~= "Custom" then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		draggingSlider = true
		setSliderFromX(input.Position.X)
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if not draggingSlider then return end
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		setSliderFromX(input.Position.X)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if draggingSlider and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
		draggingSlider = false
		sendPowerSettings()
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		if charging then
			charging = false
			chargeFill.Size = UDim2.new(0, 0, 1, 0)
			chargeLabel.Text = "Melempar..."
			castButton.Text = "CASTING..."
			castButton.Active = false
			castButton.AutoButtonColor = false
			waitingForServer = true
			requestCast:FireServer("Release")
		end
	end
end)

local function beginCharge()
	if charging or waitingForServer or draggingSlider then return end
	charging = true
	chargeStarted = os.clock()
	requestCast:FireServer("Start")
	chargeLabel.Text = "Sedang mengisi..."
	castButton.Text = "LEPAS UNTUK MELEMPAR"
end

castButton.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		beginCharge()
	end
end)

RunService.RenderStepped:Connect(function()
	if not charging then return end
	local alpha = math.clamp((os.clock() - chargeStarted) / chargeDuration, 0, 1)
	chargeFill.Size = UDim2.new(alpha, 0, 1, 0)
	chargeLabel.Text = "Charge: " .. tostring(math.floor(alpha * 100)) .. "%"
end)

powerSettingsUpdate.OnClientEvent:Connect(function(settings)
	if type(settings) ~= "table" then return end
	mode = if settings.Mode == "Custom" then "Custom" else "Max"
	customPercent = math.clamp(math.floor(tonumber(settings.Percent) or 100), 1, 100)
	refreshPowerUI()
end)

-- Request the saved server settings after listeners are connected.
-- Invalid/nil settings cause the server to resend current data without modifying it.
requestPowerSettings:FireServer(nil, nil)

castResult.OnClientEvent:Connect(function(result)
	waitingForServer = false
	castButton.Active = true
	castButton.AutoButtonColor = true
	castButton.Text = "TAP TO CAST"
	if type(result) ~= "table" then return end
	if result.Success then
		chargeLabel.Text = string.format("%s | %d studs | %.2fx Luck", result.Biome, result.Distance, result.Luck)
	else
		chargeLabel.Text = tostring(result.Message or "Lemparan gagal.")
	end
end)

catchReveal.OnClientEvent:Connect(function(result)
	if type(result) ~= "table" then return end
	local tags = {}
	if result.Mutation and result.Mutation ~= "Normal" then table.insert(tags, tostring(result.Mutation)) end
	if result.Size and result.Size ~= "Normal" then table.insert(tags, tostring(result.Size)) end
	local modifiers = if #tags > 0 then " [" .. table.concat(tags, " + ") .. "]" else ""
	chargeLabel.Text = string.format(
		"%s%s • %s • $%s/s",
		tostring(result.Name),
		modifiers,
		tostring(result.Rarity),
		tostring(result.ValuePerSecond)
	)
end)

refreshPowerUI()
