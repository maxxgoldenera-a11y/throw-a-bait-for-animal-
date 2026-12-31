--!strict
-- Collection and animal index interface. Data is always supplied by the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(shared:WaitForChild("GameData"))
local remotes = ReplicatedStorage:WaitForChild("GameRemotes")
local requestData = remotes:WaitForChild("RequestCollectionData") :: RemoteEvent
local collectionUpdate = remotes:WaitForChild("CollectionUpdate") :: RemoteEvent
local indexUpdate = remotes:WaitForChild("IndexUpdate") :: RemoteEvent

local indexData: {[string]: any} = {}
local collectionData: {any} = {}
local activeTab = "Index"

local gui = Instance.new("ScreenGui")
gui.Name = "AnimalCollectionUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.Parent = player:WaitForChild("PlayerGui")

local openButton = Instance.new("TextButton")
openButton.Name = "CollectionButton"
openButton.Position = UDim2.new(0, 16, 0.34, 0)
openButton.Size = UDim2.fromOffset(112, 42)
openButton.BackgroundColor3 = Color3.fromRGB(45, 130, 220)
openButton.BorderSizePixel = 0
openButton.Font = Enum.Font.GothamBlack
openButton.Text = "INDEX"
openButton.TextColor3 = Color3.new(1, 1, 1)
openButton.TextSize = 16
openButton.Parent = gui
Instance.new("UICorner", openButton).CornerRadius = UDim.new(0, 10)
local buttonStroke = Instance.new("UIStroke")
buttonStroke.Color = Color3.fromRGB(10, 10, 15)
buttonStroke.Thickness = 3
buttonStroke.Parent = openButton

local panel = Instance.new("Frame")
panel.Name = "CollectionPanel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.new(0.92, 0, 0.78, 0)
panel.BackgroundColor3 = Color3.fromRGB(27, 31, 42)
panel.BorderSizePixel = 0
panel.Visible = false
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 16)
local panelStroke = Instance.new("UIStroke")
panelStroke.Color = Color3.fromRGB(8, 9, 13)
panelStroke.Thickness = 4
panelStroke.Parent = panel
local sizeLimit = Instance.new("UISizeConstraint")
sizeLimit.MaxSize = Vector2.new(620, 620)
sizeLimit.MinSize = Vector2.new(280, 300)
sizeLimit.Parent = panel

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(16, 10)
title.Size = UDim2.new(1, -72, 0, 32)
title.Font = Enum.Font.GothamBlack
title.Text = "ANIMAL COLLECTION"
title.TextColor3 = Color3.new(1, 1, 1)
title.TextSize = 20
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local close = Instance.new("TextButton")
close.Position = UDim2.new(1, -44, 0, 8)
close.Size = UDim2.fromOffset(34, 34)
close.BackgroundColor3 = Color3.fromRGB(205, 65, 65)
close.BorderSizePixel = 0
close.Font = Enum.Font.GothamBlack
close.Text = "X"
close.TextColor3 = Color3.new(1, 1, 1)
close.TextSize = 16
close.Parent = panel
Instance.new("UICorner", close).CornerRadius = UDim.new(0, 8)

local summary = Instance.new("TextLabel")
summary.BackgroundTransparency = 1
summary.Position = UDim2.fromOffset(16, 43)
summary.Size = UDim2.new(1, -32, 0, 22)
summary.Font = Enum.Font.GothamBold
summary.TextColor3 = Color3.fromRGB(190, 200, 215)
summary.TextSize = 13
summary.TextXAlignment = Enum.TextXAlignment.Left
summary.Parent = panel

local tabBar = Instance.new("Frame")
tabBar.BackgroundTransparency = 1
tabBar.Position = UDim2.fromOffset(14, 70)
tabBar.Size = UDim2.new(1, -28, 0, 38)
tabBar.Parent = panel

local function makeTab(text: string, x: number)
	local button = Instance.new("TextButton")
	button.Position = UDim2.fromOffset(x, 0)
	button.Size = UDim2.fromOffset(112, 34)
	button.BackgroundColor3 = Color3.fromRGB(65, 75, 95)
	button.BorderSizePixel = 0
	button.Font = Enum.Font.GothamBlack
	button.Text = text
	button.TextColor3 = Color3.new(1, 1, 1)
	button.TextSize = 13
	button.Parent = tabBar
	Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)
	return button
end

local indexTab = makeTab("INDEX", 0)
local ownedTab = makeTab("MY CATCHES", 120)

local list = Instance.new("ScrollingFrame")
list.Name = "AnimalList"
list.Position = UDim2.fromOffset(14, 114)
list.Size = UDim2.new(1, -28, 1, -128)
list.BackgroundColor3 = Color3.fromRGB(19, 22, 31)
list.BorderSizePixel = 0
list.ScrollBarThickness = 6
list.CanvasSize = UDim2.fromOffset(0, 0)
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Parent = panel
Instance.new("UICorner", list).CornerRadius = UDim.new(0, 10)

local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 10)
padding.PaddingBottom = UDim.new(0, 10)
padding.PaddingLeft = UDim.new(0, 10)
padding.PaddingRight = UDim.new(0, 10)
padding.Parent = list

local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.new(0.5, -7, 0, 82)
grid.CellPadding = UDim2.fromOffset(8, 8)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = list

local function rarityColor(rarity: string): Color3
	local config = GameData.RarityConfig[rarity]
	return if config then config.Color else Color3.fromRGB(180, 180, 180)
end

local function ownedCounts(): {[string]: number}
	local counts: {[string]: number} = {}
	for _, entry in ipairs(collectionData) do
		if type(entry) == "table" then
			local id = entry.AnimalId
			if type(id) == "string" then counts[id] = (counts[id] or 0) + 1 end
		elseif type(entry) == "string" then
			counts[entry] = (counts[entry] or 0) + 1
		end
	end
	return counts
end

local function ownedTraits(animalId: string): string
	local mutations: {[string]: number} = {}
	local sizes: {[string]: number} = {}
	for _, entry in ipairs(collectionData) do
		if type(entry) == "table" and entry.AnimalId == animalId then
			local mutation = if type(entry.Mutation) == "string" then entry.Mutation else "Normal"
			local size = if type(entry.Size) == "string" then entry.Size else "Normal"
			mutations[mutation] = (mutations[mutation] or 0) + 1
			sizes[size] = (sizes[size] or 0) + 1
		end
	end

	local mutationParts = {}
	for _, name in ipairs({"Void", "Rainbow", "Emerald", "Diamond", "Gold", "Normal"}) do
		local count = mutations[name]
		if count then table.insert(mutationParts, name .. " x" .. tostring(count)) end
	end
	local sizeParts = {}
	for _, name in ipairs({"Titanic", "Giant", "Big", "Tiny", "Normal"}) do
		local count = sizes[name]
		if count then table.insert(sizeParts, name .. " x" .. tostring(count)) end
	end
	if #mutationParts == 0 and #sizeParts == 0 then return "Mutation/Size: —" end
	return "M: " .. table.concat(mutationParts, ", ") .. "  |  S: " .. table.concat(sizeParts, ", ")
end

local function clearCards()
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
end

local function render()
	clearCards()
	local counts = ownedCounts()
	local discovered = 0
	for _, animal in ipairs(GameData.Animals) do
		if indexData[animal.Id] == true then discovered += 1 end
	end

	if activeTab == "Index" then
		summary.Text = string.format("DISCOVERED  %d / %d SPECIES", discovered, #GameData.Animals)
		indexTab.BackgroundColor3 = Color3.fromRGB(45, 130, 220)
		ownedTab.BackgroundColor3 = Color3.fromRGB(65, 75, 95)
	else
		local total = 0
		for _, count in pairs(counts) do total += count end
		summary.Text = string.format("YOUR COLLECTION  •  %d ANIMALS", total)
		indexTab.BackgroundColor3 = Color3.fromRGB(65, 75, 95)
		ownedTab.BackgroundColor3 = Color3.fromRGB(235, 125, 55)
	end

	local order = 0
	for _, animal in ipairs(GameData.Animals) do
		local count = counts[animal.Id] or 0
		local isDiscovered = indexData[animal.Id] == true
		if activeTab == "Index" or count > 0 then
			order += 1
			local card = Instance.new("Frame")
			card.LayoutOrder = order
			card.BackgroundColor3 = Color3.fromRGB(39, 44, 58)
			card.BorderSizePixel = 0
			card.Parent = list
			Instance.new("UICorner", card).CornerRadius = UDim.new(0, 9)
			local stroke = Instance.new("UIStroke")
			stroke.Color = if isDiscovered then rarityColor(animal.Rarity) else Color3.fromRGB(70, 75, 88)
			stroke.Thickness = 2
			stroke.Parent = card

			local nameLabel = Instance.new("TextLabel")
			nameLabel.BackgroundTransparency = 1
			nameLabel.Position = UDim2.fromOffset(9, 7)
			nameLabel.Size = UDim2.new(1, -18, 0, 24)
			nameLabel.Font = Enum.Font.GothamBlack
			nameLabel.Text = if isDiscovered then animal.Name else "???"
			nameLabel.TextColor3 = if isDiscovered then Color3.new(1, 1, 1) else Color3.fromRGB(135, 140, 150)
			nameLabel.TextSize = 14
			nameLabel.TextXAlignment = Enum.TextXAlignment.Left
			nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
			nameLabel.Parent = card

			local detail = Instance.new("TextLabel")
			detail.BackgroundTransparency = 1
			detail.Position = UDim2.fromOffset(9, 34)
			detail.Size = UDim2.new(1, -18, 0, 19)
			detail.Font = Enum.Font.GothamBold
			detail.Text = if activeTab == "My Catches"
				then string.format("%s  •  OWNED: %d", animal.Rarity:upper(), count)
				else string.format("%s  •  %s", if isDiscovered then animal.Rarity:upper() else "UNDISCOVERED", animal.Biome)
			detail.TextColor3 = if isDiscovered then rarityColor(animal.Rarity) else Color3.fromRGB(130, 135, 145)
			detail.TextSize = 10
			detail.TextXAlignment = Enum.TextXAlignment.Left
			detail.TextTruncate = Enum.TextTruncate.AtEnd
			detail.Parent = card

			if activeTab == "My Catches" then
				local traits = Instance.new("TextLabel")
				traits.BackgroundTransparency = 1
				traits.Position = UDim2.fromOffset(9, 54)
				traits.Size = UDim2.new(1, -18, 0, 20)
				traits.Font = Enum.Font.Gotham
				traits.Text = ownedTraits(animal.Id)
				traits.TextColor3 = Color3.fromRGB(205, 210, 220)
				traits.TextSize = 9
				traits.TextXAlignment = Enum.TextXAlignment.Left
				traits.TextTruncate = Enum.TextTruncate.AtEnd
				traits.Parent = card
			end
		end
	end

	if order == 0 then
		local empty = Instance.new("TextLabel")
		empty.BackgroundTransparency = 1
		empty.Size = UDim2.new(1, -20, 0, 60)
		empty.Font = Enum.Font.GothamBold
		empty.Text = "Belum ada hewan. Mulai memancing untuk mengisi koleksi!"
		empty.TextColor3 = Color3.fromRGB(190, 200, 215)
		empty.TextSize = 13
		empty.TextWrapped = true
		empty.Parent = list
	end
end

local function setTab(tab: string)
	activeTab = tab
	render()
end

openButton.Activated:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then requestData:FireServer() end
end)
close.Activated:Connect(function() panel.Visible = false end)
indexTab.Activated:Connect(function() setTab("Index") end)
ownedTab.Activated:Connect(function() setTab("My Catches") end)

collectionUpdate.OnClientEvent:Connect(function(data)
	if type(data) == "table" then collectionData = data end
	if panel.Visible then render() end
end)
indexUpdate.OnClientEvent:Connect(function(data)
	if type(data) == "table" then indexData = data end
	if panel.Visible then render() end
end)

requestData:FireServer()
