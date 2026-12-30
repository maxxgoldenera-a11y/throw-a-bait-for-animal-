--!strict
-- Mobile-friendly Limited Egg interface. The server owns all prices and reward rolls.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(shared:WaitForChild("GameData"))
local remotes = ReplicatedStorage:WaitForChild("GameRemotes")
local gachaResult = remotes:WaitForChild("GachaResult") :: RemoteEvent

local gui = Instance.new("ScreenGui")
gui.Name = "LimitedEggUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 24
gui.Parent = player:WaitForChild("PlayerGui")

local openButton = Instance.new("TextButton")
openButton.Name = "LimitedEggButton"
openButton.Position = UDim2.new(0, 16, 0.46, 0)
openButton.Size = UDim2.fromOffset(132, 44)
openButton.BackgroundColor3 = Color3.fromRGB(175, 65, 165)
openButton.BorderSizePixel = 0
openButton.Font = Enum.Font.GothamBlack
openButton.Text = "LIMITED EGG"
openButton.TextColor3 = Color3.new(1, 1, 1)
openButton.TextSize = 14
openButton.Parent = gui
Instance.new("UICorner", openButton).CornerRadius = UDim.new(0, 10)

local panel = Instance.new("Frame")
panel.Name = "LimitedEggPanel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.new(0.92, 0, 0.78, 0)
panel.BackgroundColor3 = Color3.fromRGB(27, 25, 38)
panel.BorderSizePixel = 0
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 16)
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(520, 560)
limit.MinSize = Vector2.new(280, 360)
limit.Parent = panel

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(16, 10)
title.Size = UDim2.new(1, -64, 0, 30)
title.Font = Enum.Font.GothamBlack
title.Text = "LIMITED EGG"
title.TextColor3 = Color3.fromRGB(255, 170, 240)
title.TextSize = 21
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local close = Instance.new("TextButton")
close.Position = UDim2.new(1, -44, 0, 8)
close.Size = UDim2.fromOffset(34, 34)
close.BackgroundColor3 = Color3.fromRGB(190, 65, 75)
close.BorderSizePixel = 0
close.Font = Enum.Font.GothamBlack
close.Text = "X"
close.TextColor3 = Color3.new(1, 1, 1)
close.TextSize = 15
close.Parent = panel
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 8)

local description = Instance.new("TextLabel")
description.BackgroundTransparency = 1
description.Position = UDim2.fromOffset(16, 42)
description.Size = UDim2.new(1, -32, 0, 38)
description.Font = Enum.Font.Gotham
description.Text = "Exclusive animals • Rewards go directly to your Backpack"
description.TextColor3 = Color3.fromRGB(205, 195, 215)
description.TextSize = 12
description.TextWrapped = true
description.TextXAlignment = Enum.TextXAlignment.Left
description.Parent = panel

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(14, 84)
list.Size = UDim2.new(1, -28, 1, -178)
list.BackgroundColor3 = Color3.fromRGB(19, 18, 28)
list.BorderSizePixel = 0
list.ScrollBarThickness = 5
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.fromOffset(0, 0)
list.Parent = panel
Instance.new("UICorner", list).CornerRadius = UDim.new(0, 10)
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list
local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 8)
padding.PaddingBottom = UDim.new(0, 8)
padding.PaddingLeft = UDim.new(0, 8)
padding.PaddingRight = UDim.new(0, 8)
padding.Parent = list

local rewards = {}
for _, animal in ipairs(GameData.Animals) do
	if animal.Biome == "LimitedEgg" and animal.Rarity == "Exclusive" then
		table.insert(rewards, animal)
	end
end
for index, animal in ipairs(rewards) do
	local row = Instance.new("Frame")
	row.LayoutOrder = index
	row.Size = UDim2.new(1, -4, 0, 48)
	row.BackgroundColor3 = Color3.fromRGB(42, 35, 52)
	row.BorderSizePixel = 0
	row.Parent = list
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)
	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.Position = UDim2.fromOffset(10, 4)
	name.Size = UDim2.new(0.72, -10, 0, 20)
	name.Font = Enum.Font.GothamBold
	name.Text = animal.Name
	name.TextColor3 = Color3.fromRGB(255, 220, 250)
	name.TextSize = 13
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Parent = row
	local chance = Instance.new("TextLabel")
	chance.BackgroundTransparency = 1
	chance.Position = UDim2.new(0.72, 0, 0, 4)
	chance.Size = UDim2.new(0.28, -8, 0, 20)
	chance.Font = Enum.Font.GothamBlack
	chance.Text = tostring(GameData.Shop.LimitedEgg.Odds[index] or 0) .. "%"
	chance.TextColor3 = Color3.fromRGB(255, 145, 225)
	chance.TextSize = 13
	chance.TextXAlignment = Enum.TextXAlignment.Right
	chance.Parent = row
	local value = Instance.new("TextLabel")
	value.BackgroundTransparency = 1
	value.Position = UDim2.fromOffset(10, 25)
	value.Size = UDim2.new(1, -20, 0, 16)
	value.Font = Enum.Font.Gotham
	value.Text = "Exclusive  •  " .. tostring(animal.ValuePerSecond) .. " Cash/s"
	value.TextColor3 = Color3.fromRGB(185, 175, 195)
	value.TextSize = 10
	value.TextXAlignment = Enum.TextXAlignment.Left
	value.Parent = row
end

local status = Instance.new("TextLabel")
status.BackgroundTransparency = 1
status.Position = UDim2.new(0, 14, 1, -88)
status.Size = UDim2.new(1, -28, 0, 24)
status.Font = Enum.Font.GothamBold
status.Text = "Pilih jumlah egg yang ingin dibuka."
status.TextColor3 = Color3.fromRGB(220, 215, 230)
status.TextSize = 12
status.TextWrapped = true
status.Parent = panel

local buttons = {}
local busy = false
local function setBusy(value: boolean)
	busy = value
	for _, button in ipairs(buttons) do
		button.Active = not value
		button.AutoButtonColor = not value
		button.BackgroundTransparency = if value then 0.45 else 0
	end
end

for index, amount in ipairs(GameData.Shop.LimitedEgg.OpenAmounts) do
	local button = Instance.new("TextButton")
	button.Position = UDim2.new((index - 1) / 3, 14, 1, -54)
	button.Size = UDim2.new(1 / 3, -12, 0, 40)
	button.BackgroundColor3 = Color3.fromRGB(155, 65, 150)
	button.BorderSizePixel = 0
	button.Font = Enum.Font.GothamBlack
	local productKey = if amount == 1 then "Open1" elseif amount == 3 then "Open3" else "Open10"
	local productId = GameData.Shop.LimitedEgg.DeveloperProductIds[productKey]
	button.Text = if type(productId) == "number" and productId > 0 then string.format("BUY %d  •  ROBUX", amount) else string.format("OPEN %d  •  SET ID", amount)
	button.Active = type(productId) == "number" and productId > 0
	button.AutoButtonColor = button.Active
	button.BackgroundTransparency = if button.Active then 0 else 0.45
	button.TextColor3 = Color3.new(1, 1, 1)
	button.TextSize = 11
	button.Parent = panel
	Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)
	table.insert(buttons, button)
	button.Activated:Connect(function()
		if busy then return end
		local selectedKey = if amount == 1 then "Open1" elseif amount == 3 then "Open3" else "Open10"
		local selectedProductId = GameData.Shop.LimitedEgg.DeveloperProductIds[selectedKey]
		if type(selectedProductId) ~= "number" or selectedProductId <= 0 then
			status.Text = "Developer Product ID untuk paket ini belum diatur."
			return
		end
		setBusy(true)
		status.Text = "Menunggu konfirmasi pembelian Roblox..."
		local ok = pcall(function()
			MarketplaceService:PromptProductPurchase(player, selectedProductId)
		end)
		if not ok then
			setBusy(false)
			status.Text = "Prompt pembelian tidak dapat dibuka."
		end
	end)
end

openButton.Activated:Connect(function() panel.Visible = not panel.Visible end)
close.Activated:Connect(function() panel.Visible = false end)

MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, isPurchased)
	if userId ~= player.UserId then return end
	if not isPurchased then
		setBusy(false)
		status.Text = "Pembelian dibatalkan."
	else
		status.Text = "Pembelian dikonfirmasi. Menunggu hadiah masuk..."
	end
end)

gachaResult.OnClientEvent:Connect(function(result)
	setBusy(false)
	if type(result) ~= "table" or result.Success ~= true or type(result.Rewards) ~= "table" then
		status.Text = "Limited Egg gagal dibuka."
		return
	end
	local names = {}
	for _, reward in ipairs(result.Rewards) do
		if type(reward) == "table" and type(reward.Name) == "string" then
			table.insert(names, reward.Name)
		end
	end
	status.Text = "Berhasil mendapatkan: " .. table.concat(names, ", ")
end)

local notify = remotes:WaitForChild("Notify") :: RemoteEvent
notify.OnClientEvent:Connect(function(payload)
	if panel.Visible and type(payload) == "table" and type(payload.Message) == "string" then
		if string.find(string.lower(payload.Message), "limited egg") or string.find(string.lower(payload.Message), "backpack") then
			setBusy(false)
			status.Text = payload.Message
		end
	end
end)
