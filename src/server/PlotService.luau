--!strict
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local GameData = require(Shared:WaitForChild("GameData"))
local MutationConfig = require(Shared:WaitForChild("MutationConfig"))
local AnimalModelFactory = require(Shared:WaitForChild("AnimalModelFactory"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local PlotService = {}
local plots: {[Player]: Model} = {}

local function getRoot(): Folder
	local root = Workspace:FindFirstChild("PlayerPlots") :: Folder?
	if not root then
		root = Instance.new("Folder")
		root.Name = "PlayerPlots"
		root.Parent = Workspace
	end
	return root
end

local function getAnimalColor(animalId: string, mutation: string): Color3
	local animal = GameData.GetAnimal(animalId)
	local rarity = if animal then GameData.RarityConfig[animal.Rarity] else nil
	local baseColor = if rarity then rarity.Color else Color3.fromRGB(100, 190, 220)
	local mutationData = MutationConfig.Mutations[mutation]
	return if mutationData and mutation ~= "Normal" then mutationData.Color else baseColor
end

local function displayAnimal(plot: Model, slot: StringValue, slotIndex: number)
	local displays = plot:FindFirstChild("AnimalDisplays")
	if not displays or not displays:IsA("Folder") then return end
	local animalId = slot.Value
	local animal = GameData.GetAnimal(animalId)
	if not animal then return end

	local mutation = tostring(slot:GetAttribute("Mutation") or "Normal")
	local size = tostring(slot:GetAttribute("Size") or "Normal")
	local base = plot:FindFirstChild("Base")
	if not base or not base:IsA("BasePart") then return end

	local columns = 4
	local row = math.floor((slotIndex - 1) / columns)
	local column = (slotIndex - 1) % columns
	local spacingX, spacingZ = 8, 8
	local position = base.Position + Vector3.new(
		(column - 1.5) * spacingX,
		base.Size.Y / 2 + 2.1,
		(row - 1) * spacingZ + 2
	)
	local sizeData = MutationConfig.Sizes[size] or MutationConfig.Sizes.Normal
	local scale = sizeData.ModelScale
	local model = AnimalModelFactory.Create(displays, animalId, getAnimalColor(animalId, mutation), position, scale)
	model.Name = "Display_" .. slot.Name
	model:SetAttribute("AnimalId", animalId)
	model:SetAttribute("Mutation", mutation)
	model:SetAttribute("Size", size)
	model:SetAttribute("ValuePerSecond", tonumber(slot:GetAttribute("ValuePerSecond")) or animal.ValuePerSecond)

	local outline = Instance.new("Highlight")
	outline.Name = "AnimalOutline"
	outline.FillTransparency = 1
	outline.OutlineColor = Color3.fromRGB(20, 20, 20)
	outline.OutlineTransparency = 0.15
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Parent = model

	local primary = model.PrimaryPart
	if primary then
		local info = Instance.new("BillboardGui")
		info.Name = "AnimalInfo"
		info.Size = UDim2.fromOffset(150, 38)
		info.StudsOffset = Vector3.new(0, 2.2, 0)
		info.AlwaysOnTop = false
		info.MaxDistance = 90
		info.Parent = primary

		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundColor3 = Color3.fromRGB(25, 28, 32)
		label.BackgroundTransparency = 0.15
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextStrokeTransparency = 0.45
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		local tags = {}
		if mutation ~= "Normal" then table.insert(tags, mutation) end
		if size ~= "Normal" then table.insert(tags, size) end
		label.Text = animal.Name .. (if #tags > 0 then " [" .. table.concat(tags, " + ") .. "]" else "")
		label.Parent = info
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 7)
		corner.Parent = label
	end

	-- Gentle synchronized bob keeps the display lively without physics or collisions.
	local bobInfo = TweenInfo.new(1.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			TweenService:Create(part, bobInfo, {CFrame = part.CFrame + Vector3.new(0, 0.35, 0)}):Play()
		end
	end
end

local function createPlot(player: Player, index: number): Model
	local model = Instance.new("Model")
	model.Name = "Plot_" .. player.UserId
	model:SetAttribute("OwnerUserId", player.UserId)
	model.Parent = getRoot()

	local x = ((index - 1) % 6) * 55
	local z = math.floor((index - 1) / 6) * 55 + 160
	local base = Instance.new("Part")
	base.Name = "Base"
	base.Size = Vector3.new(42, 2, 42)
	base.Position = Vector3.new(x, 0, z)
	base.Anchored = true
	base.Material = Enum.Material.SmoothPlastic
	base.Color = Color3.fromRGB(105, 170, 90)
	base.Parent = model

	local slots = Instance.new("Folder")
	slots.Name = "AnimalSlots"
	slots.Parent = model
	local displays = Instance.new("Folder")
	displays.Name = "AnimalDisplays"
	displays.Parent = model

	local sign = Instance.new("Part")
	sign.Name = "CapacitySign"
	sign.Size = Vector3.new(10, 5, 1)
	sign.Position = base.Position + Vector3.new(0, 4, -19)
	sign.Anchored = true
	sign.Parent = model
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(180, 50)
	gui.AlwaysOnTop = true
	gui.Parent = sign
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = player.DisplayName .. "'s Plot"
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Parent = gui
	return model
end

local function addSlotRecord(plot: Model, animalId: string, mutation: string, size: string, valuePerSecond: number)
	local slots = plot:FindFirstChild("AnimalSlots") :: Folder
	local slot = Instance.new("StringValue")
	local index = #slots:GetChildren() + 1
	slot.Name = "Animal_" .. tostring(index)
	slot.Value = animalId
	slot:SetAttribute("Mutation", mutation)
	slot:SetAttribute("Size", size)
	slot:SetAttribute("ValuePerSecond", valuePerSecond)
	slot.Parent = slots
	displayAnimal(plot, slot, index)
end

local function allocate(player: Player)
	if plots[player] then return end
	local index = 1
	for _, child in ipairs(getRoot():GetChildren()) do
		if child:IsA("Model") then index += 1 end
	end
	local plot = createPlot(player, index)
	plots[player] = plot

	local data = DataService.Get(player)
	if data and type(data.Collection) == "table" then
		for _, entry in ipairs(data.Collection) do
			if #plot.AnimalSlots:GetChildren() >= data.PlotSlots then break end
			local animalId = if type(entry) == "string" then entry
				elseif type(entry) == "table" then entry.AnimalId
				else nil
			if type(animalId) == "string" then
				local mutation = if type(entry) == "table" then tostring(entry.Mutation or "Normal") else "Normal"
				local size = if type(entry) == "table" then tostring(entry.Size or "Normal") else "Normal"
				local value = if type(entry) == "table" then tonumber(entry.ValuePerSecond) or 0
					else (GameData.GetAnimal(animalId) and GameData.GetAnimal(animalId).ValuePerSecond or 0)
				addSlotRecord(plot, animalId, mutation, size, value)
			end
		end
	end

	player:SetAttribute("PlotAssigned", true)
	Remotes.Get("PlotUpdate"):FireClient(player, {
		Used = #plot.AnimalSlots:GetChildren(),
		Capacity = data and data.PlotSlots or Config.Player.StartingPlotSlots,
	})
end

function PlotService.GetPlot(player: Player): Model?
	return plots[player]
end

function PlotService.GetFreeSlots(player: Player): number
	local data = DataService.Get(player)
	local plot = plots[player]
	if not data or not plot then return 0 end
	local used = #plot.AnimalSlots:GetChildren()
	return math.max(0, data.PlotSlots - used)
end

function PlotService.AddAnimal(player: Player, animalId: string, mutation: string?, size: string?, valuePerSecond: number?): boolean
	local data = DataService.Get(player)
	local plot = plots[player]
	if not data or not plot or PlotService.GetFreeSlots(player) <= 0 then return false end
	local animal = GameData.GetAnimal(animalId)
	if not animal then return false end

	local safeMutation = if MutationConfig.Mutations[mutation or "Normal"] then (mutation or "Normal") else "Normal"
	local safeSize = if MutationConfig.Sizes[size or "Normal"] then (size or "Normal") else "Normal"
	local safeValue = valuePerSecond or animal.ValuePerSecond
	local added = DataService.Update(player, function(current)
		table.insert(current.Collection, {
			AnimalId = animalId,
			Mutation = safeMutation,
			Size = safeSize,
			ValuePerSecond = safeValue,
		})
	end)
	if not added then return false end

	addSlotRecord(plot, animalId, safeMutation, safeSize, safeValue)
	Remotes.Get("PlotUpdate"):FireClient(player, {
		Used = #plot.AnimalSlots:GetChildren(),
		Capacity = data.PlotSlots,
	})
	return true
end

local function startPassiveIncome(player: Player)
	task.spawn(function()
		while player.Parent do
			task.wait(1)
			local data = DataService.Get(player)
			if not data then break end
			local incomePerSecond = 0
			if type(data.Collection) == "table" then
				for _, entry in ipairs(data.Collection) do
					local value = if type(entry) == "table" then tonumber(entry.ValuePerSecond) or 0
						else (GameData.GetAnimal(tostring(entry)) and GameData.GetAnimal(tostring(entry)).ValuePerSecond or 0)
					incomePerSecond += math.max(0, value)
				end
			end
			if incomePerSecond > 0 then
				-- Animal CPS is determined by base CPS and stored Mutation/Size multipliers only.
				-- Aura bonuses must never modify passive animal income.
				local earned = math.floor(incomePerSecond)
				DataService.Update(player, function(currentData)
					currentData.Cash += earned
					currentData.TotalMoneyEarned = (currentData.TotalMoneyEarned or 0) + earned
				end)
			end
		end
	end)
end

local function onPlayerAdded(player: Player)
	task.spawn(function()
		if DataService.WaitForData(player, 20) then
			allocate(player)
			startPassiveIncome(player)
		end
	end)
end

function PlotService.Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player)
		local plot = plots[player]
		if plot then plot:Destroy() end
		plots[player] = nil
	end)
	for _, player in ipairs(Players:GetPlayers()) do onPlayerAdded(player) end
end

return PlotService
