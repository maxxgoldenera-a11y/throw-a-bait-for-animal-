--!strict
-- Limited Exclusive Shop UI with server-validated direct purchase and same-server gifting.
-- Purchase controls stay disabled until real product IDs and approved Robux prices are configured.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("Shared")
local remotesFolder = ReplicatedStorage:WaitForChild("GameRemotes")
local GameData = require(shared:WaitForChild("GameData"))
local PurchaseConfig = require(shared:WaitForChild("LimitedPurchaseConfig"))

local requestPurchase = remotesFolder:WaitForChild("RequestLimitedPurchase") :: RemoteEvent
local requestRecipients = remotesFolder:WaitForChild("RequestGiftRecipients") :: RemoteEvent
local purchaseStatus = remotesFolder:WaitForChild("LimitedPurchaseStatus") :: RemoteEvent
local notifyRemote = remotesFolder:WaitForChild("Notify") :: RemoteEvent

local gui = Instance.new("ScreenGui")
gui.Name = "LimitedEggUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 24
gui.Parent = player:WaitForChild("PlayerGui")

local openButton = Instance.new("TextButton")
openButton.Name = "LimitedShopButton"
openButton.Position = UDim2.new(0, 16, 0.46, 0)
openButton.Size = UDim2.fromOffset(138, 46)
openButton.BackgroundColor3 = Color3.fromRGB(255, 174, 35)
openButton.BorderSizePixel = 0
openButton.Font = Enum.Font.GothamBlack
openButton.Text = "LIMITED SHOP"
openButton.TextColor3 = Color3.fromRGB(40, 25, 20)
openButton.TextSize = 14
openButton.Parent = gui
Instance.new("UICorner", openButton).CornerRadius = UDim.new(0, 12)

local panel = Instance.new("Frame")
panel.Name = "LimitedShopPanel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.new(0.92, 0, 0.82, 0)
panel.BackgroundColor3 = Color3.fromRGB(24, 27, 35)
panel.BorderSizePixel = 0
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 16)
local sizeLimit = Instance.new("UISizeConstraint")
sizeLimit.MaxSize = Vector2.new(680, 650)
sizeLimit.MinSize = Vector2.new(290, 380)
sizeLimit.Parent = panel

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 58)
header.BackgroundColor3 = Color3.fromRGB(255, 174, 30)
header.BorderSizePixel = 0
header.Parent = panel
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 16)
local headerGradient = Instance.new("UIGradient")
headerGradient.Color = ColorSequence.new(Color3.fromRGB(255, 205, 60), Color3.fromRGB(255, 135, 20))
headerGradient.Parent = header

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(16, 5)
title.Size = UDim2.new(1, -170, 1, -10)
title.Font = Enum.Font.GothamBlack
title.Text = "LIMITED SHOP"
title.TextColor3 = Color3.fromRGB(40, 24, 15)
title.TextSize = 23
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = header

local giftButton = Instance.new("TextButton")
giftButton.Position = UDim2.new(1, -126, 0, 9)
giftButton.Size = UDim2.fromOffset(78, 40)
giftButton.BackgroundColor3 = Color3.fromRGB(30, 135, 235)
giftButton.BorderSizePixel = 0
giftButton.Font = Enum.Font.GothamBlack
giftButton.Text = "🎁 GIFT!"
giftButton.TextColor3 = Color3.new(1, 1, 1)
giftButton.TextSize = 13
giftButton.Parent = header
Instance.new("UICorner", giftButton).CornerRadius = UDim.new(0, 9)

local close = Instance.new("TextButton")
close.Position = UDim2.new(1, -42, 0, 9)
close.Size = UDim2.fromOffset(34, 40)
close.BackgroundColor3 = Color3.fromRGB(225, 55, 60)
close.BorderSizePixel = 0
close.Font = Enum.Font.GothamBlack
close.Text = "X"
close.TextColor3 = Color3.new(1, 1, 1)
close.TextSize = 16
close.Parent = header
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 9)

local description = Instance.new("TextLabel")
description.BackgroundTransparency = 1
description.Position = UDim2.fromOffset(14, 65)
description.Size = UDim2.new(1, -28, 0, 34)
description.Font = Enum.Font.Gotham
description.Text = "LIMITED EXCLUSIVE • Higher CPS animals belong to higher price tiers"
description.TextColor3 = Color3.fromRGB(225, 220, 230)
description.TextSize = 11
description.TextWrapped = true
description.Parent = panel

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(12, 105)
list.Size = UDim2.new(1, -24, 1, -150)
list.BackgroundColor3 = Color3.fromRGB(15, 18, 25)
list.BorderSizePixel = 0
list.ScrollBarThickness = 5
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.fromOffset(0, 0)
list.Parent = panel
Instance.new("UICorner", list).CornerRadius = UDim.new(0, 10)
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 9)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list
local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 9)
padding.PaddingBottom = UDim.new(0, 9)
padding.PaddingLeft = UDim.new(0, 9)
padding.PaddingRight = UDim.new(0, 9)
padding.Parent = list

local status = Instance.new("TextLabel")
status.BackgroundTransparency = 1
status.Position = UDim2.new(0, 14, 1, -37)
status.Size = UDim2.new(1, -28, 0, 26)
status.Font = Enum.Font.GothamBold
status.Text = "Robux purchases are being configured."
status.TextColor3 = Color3.fromRGB(255, 220, 150)
status.TextSize = 11
status.TextWrapped = true
status.Parent = panel

local recipientPanel = Instance.new("Frame")
recipientPanel.Name = "RecipientSelector"
recipientPanel.AnchorPoint = Vector2.new(0.5, 0.5)
recipientPanel.Position = UDim2.fromScale(0.5, 0.5)
recipientPanel.Size = UDim2.new(0.86, 0, 0.62, 0)
recipientPanel.BackgroundColor3 = Color3.fromRGB(35, 39, 52)
recipientPanel.BorderSizePixel = 0
recipientPanel.Visible = false
recipientPanel.ZIndex = 5
recipientPanel.Parent = panel
Instance.new("UICorner", recipientPanel).CornerRadius = UDim.new(0, 13)
local recipientLimit = Instance.new("UISizeConstraint")
recipientLimit.MaxSize = Vector2.new(420, 390)
recipientLimit.MinSize = Vector2.new(245, 220)
recipientLimit.Parent = recipientPanel

local recipientTitle = Instance.new("TextLabel")
recipientTitle.BackgroundTransparency = 1
recipientTitle.Position = UDim2.fromOffset(12, 8)
recipientTitle.Size = UDim2.new(1, -55, 0, 30)
recipientTitle.Font = Enum.Font.GothamBlack
recipientTitle.Text = "CHOOSE RECIPIENT"
recipientTitle.TextColor3 = Color3.new(1, 1, 1)
recipientTitle.TextSize = 15
recipientTitle.TextXAlignment = Enum.TextXAlignment.Left
recipientTitle.ZIndex = 6
recipientTitle.Parent = recipientPanel

local recipientClose = Instance.new("TextButton")
recipientClose.Position = UDim2.new(1, -39, 0, 7)
recipientClose.Size = UDim2.fromOffset(30, 30)
recipientClose.BackgroundColor3 = Color3.fromRGB(205, 60, 65)
recipientClose.BorderSizePixel = 0
recipientClose.Font = Enum.Font.GothamBlack
recipientClose.Text = "X"
recipientClose.TextColor3 = Color3.new(1, 1, 1)
recipientClose.TextSize = 13
recipientClose.ZIndex = 6
recipientClose.Parent = recipientPanel
Instance.new("UICorner", recipientClose).CornerRadius = UDim.new(0, 7)

local recipientList = Instance.new("ScrollingFrame")
recipientList.Position = UDim2.fromOffset(10, 45)
recipientList.Size = UDim2.new(1, -20, 1, -55)
recipientList.BackgroundColor3 = Color3.fromRGB(21, 24, 33)
recipientList.BorderSizePixel = 0
recipientList.ScrollBarThickness = 4
recipientList.ZIndex = 6
recipientList.AutomaticCanvasSize = Enum.AutomaticSize.Y
recipientList.CanvasSize = UDim2.fromOffset(0, 0)
recipientList.ZIndex = 6
recipientList.Parent = recipientPanel
Instance.new("UICorner", recipientList).CornerRadius = UDim.new(0, 8)
local recipientLayout = Instance.new("UIListLayout")
recipientLayout.Padding = UDim.new(0, 6)
recipientLayout.SortOrder = Enum.SortOrder.LayoutOrder
recipientLayout.Parent = recipientList
local recipientPadding = Instance.new("UIPadding")
recipientPadding.PaddingTop = UDim.new(0, 7)
recipientPadding.PaddingBottom = UDim.new(0, 7)
recipientPadding.PaddingLeft = UDim.new(0, 7)
recipientPadding.PaddingRight = UDim.new(0, 7)
recipientPadding.Parent = recipientList

local animals = {}
for _, animal in ipairs(GameData.Animals) do
	if animal.Biome == "LimitedEgg" and animal.Rarity == "Exclusive" then
		table.insert(animals, animal)
	end
end
table.sort(animals, function(a, b)
	return (a.ShopTier or 99) < (b.ShopTier or 99)
end)

local selectedGiftAnimalId: string? = nil
local function setStatus(message: string)
	status.Text = message
end

local function showRecipients(recipients)
	for _, child in ipairs(recipientList:GetChildren()) do
		if child:IsA("TextButton") or child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	if #recipients == 0 then
		local empty = Instance.new("TextLabel")
		empty.Size = UDim2.new(1, -4, 0, 44)
		empty.BackgroundTransparency = 1
		empty.Font = Enum.Font.Gotham
		empty.Text = "No other players are online in this server."
		empty.TextColor3 = Color3.fromRGB(220, 220, 230)
		empty.TextSize = 12
		empty.TextWrapped = true
		empty.ZIndex = 7
		empty.Parent = recipientList
	else
		for _, recipient in ipairs(recipients) do
			local choice = Instance.new("TextButton")
			choice.Size = UDim2.new(1, -4, 0, 42)
			choice.BackgroundColor3 = Color3.fromRGB(54, 75, 112)
			choice.BorderSizePixel = 0
			choice.Font = Enum.Font.GothamBold
			choice.Text = recipient.DisplayName .. "  @" .. recipient.Name
			choice.TextColor3 = Color3.new(1, 1, 1)
			choice.TextSize = 12
			choice.TextTruncate = Enum.TextTruncate.AtEnd
			choice.ZIndex = 7
			choice.Parent = recipientList
			Instance.new("UICorner", choice).CornerRadius = UDim.new(0, 8)
			choice.Activated:Connect(function()
				if selectedGiftAnimalId then
					requestPurchase:FireServer(selectedGiftAnimalId, recipient.UserId)
					setStatus("Gift purchase prompt requested for " .. recipient.DisplayName .. ".")
				end
				recipientPanel.Visible = false
			end)
		end
	end
	recipientPanel.Visible = true
end

for _, animal in ipairs(animals) do
	local product = PurchaseConfig.GetByAnimalId(animal.Id)
	local enabled = product ~= nil and product.Enabled == true and product.ProductId > 0
	local card = Instance.new("Frame")
	card.Name = animal.Id
	card.LayoutOrder = animal.ShopTier or 99
	card.Size = UDim2.new(1, -4, 0, 104)
	card.BackgroundColor3 = Color3.fromRGB(48, 43, 65)
	card.BorderSizePixel = 0
	card.Parent = list
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 11)

	local accent = Instance.new("Frame")
	accent.Size = UDim2.fromOffset(7, 104)
	accent.BackgroundColor3 = Color3.fromRGB(255 - (animal.ShopTier or 1) * 18, 185, 70 + (animal.ShopTier or 1) * 22)
	accent.BorderSizePixel = 0
	accent.Parent = card
	Instance.new("UICorner", accent).CornerRadius = UDim.new(0, 8)

	local tier = Instance.new("TextLabel")
	tier.BackgroundTransparency = 1
	tier.Position = UDim2.fromOffset(17, 8)
	tier.Size = UDim2.fromOffset(65, 18)
	tier.Font = Enum.Font.GothamBlack
	tier.Text = "TIER " .. tostring(animal.ShopTier or "?")
	tier.TextColor3 = Color3.fromRGB(255, 205, 90)
	tier.TextSize = 11
	tier.TextXAlignment = Enum.TextXAlignment.Left
	tier.Parent = card

	local name = Instance.new("TextLabel")
	name.BackgroundTransparency = 1
	name.Position = UDim2.fromOffset(17, 28)
	name.Size = UDim2.new(1, -125, 0, 25)
	name.Font = Enum.Font.GothamBlack
	name.Text = animal.Name
	name.TextColor3 = Color3.fromRGB(255, 255, 255)
	name.TextSize = 16
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.TextTruncate = Enum.TextTruncate.AtEnd
	name.Parent = card

	local cps = Instance.new("TextLabel")
	cps.BackgroundTransparency = 1
	cps.Position = UDim2.fromOffset(17, 58)
	cps.Size = UDim2.new(1, -125, 0, 20)
	cps.Font = Enum.Font.GothamBold
	cps.Text = tostring(animal.ValuePerSecond) .. " CPS  •  EXCLUSIVE"
	cps.TextColor3 = Color3.fromRGB(190, 220, 255)
	cps.TextSize = 12
	cps.TextXAlignment = Enum.TextXAlignment.Left
	cps.Parent = card

	local buy = Instance.new("TextButton")
	buy.AnchorPoint = Vector2.new(1, 0)
	buy.Position = UDim2.new(1, -8, 0, 10)
	buy.Size = UDim2.fromOffset(94, 36)
	buy.BackgroundColor3 = if enabled then Color3.fromRGB(75, 195, 85) else Color3.fromRGB(105, 108, 120)
	buy.BorderSizePixel = 0
	buy.Font = Enum.Font.GothamBlack
	buy.Text = if enabled then (tostring(product.PriceRobux) .. " R$") else "COMING SOON"
	buy.TextColor3 = Color3.new(1, 1, 1)
	buy.TextSize = 11
	buy.Active = enabled
	buy.AutoButtonColor = enabled
	buy.Parent = card
	Instance.new("UICorner", buy).CornerRadius = UDim.new(0, 8)
	buy.Activated:Connect(function()
		if enabled then
			requestPurchase:FireServer(animal.Id, nil)
			setStatus("Opening secure Robux purchase prompt...")
		end
	end)

	local gift = Instance.new("TextButton")
	gift.AnchorPoint = Vector2.new(1, 0)
	gift.Position = UDim2.new(1, -8, 0, 56)
	gift.Size = UDim2.fromOffset(94, 36)
	gift.BackgroundColor3 = if enabled then Color3.fromRGB(35, 135, 225) else Color3.fromRGB(75, 83, 101)
	gift.BorderSizePixel = 0
	gift.Font = Enum.Font.GothamBlack
	gift.Text = "🎁 GIFT!"
	gift.TextColor3 = Color3.new(1, 1, 1)
	gift.TextSize = 11
	gift.Active = enabled
	gift.AutoButtonColor = enabled
	gift.Parent = card
	Instance.new("UICorner", gift).CornerRadius = UDim.new(0, 8)
	gift.Activated:Connect(function()
		if not enabled then return end
		selectedGiftAnimalId = animal.Id
		setStatus("Loading players currently online in this server...")
		requestRecipients:FireServer()
	end)
end

openButton.Activated:Connect(function()
	panel.Visible = not panel.Visible
end)
close.Activated:Connect(function()
	panel.Visible = false
	recipientPanel.Visible = false
end)
recipientClose.Activated:Connect(function()
	recipientPanel.Visible = false
end)
giftButton.Activated:Connect(function()
	setStatus("Choose an animal card's GIFT! button to select an online recipient.")
end)

purchaseStatus.OnClientEvent:Connect(function(payload)
	if type(payload) ~= "table" then return end
	if payload.Type == "Recipients" and type(payload.Recipients) == "table" then
		showRecipients(payload.Recipients)
	elseif payload.Type == "Error" and type(payload.Message) == "string" then
		recipientPanel.Visible = false
		setStatus(payload.Message)
	end
end)

notifyRemote.OnClientEvent:Connect(function(payload)
	if type(payload) == "table" and type(payload.Message) == "string" and panel.Visible then
		setStatus(payload.Message)
	end
end)
