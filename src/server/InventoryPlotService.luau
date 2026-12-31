--!strict
-- Server-authoritative backpack, plot pickup/selling, and plot upgrades.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local DataService = require(script.Parent:WaitForChild("DataService"))

local Service = {}
local busy: {[Player]: boolean} = {}

local function notify(player: Player, message: string)
	Remotes.Get("Notify"):FireClient(player, {Message = message})
end

local function validIndex(value: any, list: {any}): number?
	local index = tonumber(value)
	if not index or index % 1 ~= 0 or index < 1 or index > #list then return nil end
	return index
end

local function valueOf(entry: any): number
	if type(entry) ~= "table" then return 0 end
	local value = tonumber(entry.ValuePerSecond)
	if value then return math.max(0, math.floor(value * 60)) end
	local animal = GameData.GetAnimal(tostring(entry.AnimalId or ""))
	return if animal then math.max(0, math.floor(animal.ValuePerSecond * 60)) else 0
end

local function publish(player: Player, data: {[string]: any})
	Remotes.Get("InventoryUpdate"):FireClient(player, data.Inventory)
	Remotes.Get("CollectionUpdate"):FireClient(player, data.Collection)
	local plot = workspace:FindFirstChild("PlayerPlots")
	local owned = plot and plot:FindFirstChild("Plot_" .. player.UserId)
	local used = if owned and owned:FindFirstChild("AnimalSlots") then #owned.AnimalSlots:GetChildren() else #data.Collection
	Remotes.Get("PlotUpdate"):FireClient(player, {Used = used, Capacity = data.PlotSlots})
end

local function removePlotDisplay(player: Player, index: number)
	local root = workspace:FindFirstChild("PlayerPlots")
	local plot = root and root:FindFirstChild("Plot_" .. player.UserId)
	if not plot then return end
	local slots = plot:FindFirstChild("AnimalSlots")
	local displays = plot:FindFirstChild("AnimalDisplays")
	if not slots or not displays then return end
	local slot = slots:FindFirstChild("Animal_" .. index)
	if slot then slot:Destroy() end
	local display = displays:FindFirstChild("Display_Animal_" .. index)
	if display then display:Destroy() end
	local children = slots:GetChildren()
	table.sort(children, function(a, b)
		return (tonumber(string.match(a.Name, "%d+")) or 0) < (tonumber(string.match(b.Name, "%d+")) or 0)
	end)
	for newIndex, child in ipairs(children) do
		local oldName = child.Name
		local model = displays:FindFirstChild("Display_" .. oldName)
		child.Name = "Animal_" .. newIndex
		if model then model.Name = "Display_" .. child.Name end
	end
end

local function sendInventory(player: Player)
	local data = DataService.Get(player)
	if data then publish(player, data) end
end

function Service.Start()
	-- Collection UI requests a fresh server-authoritative snapshot when opened.
	Remotes.Get("RequestCollectionData").OnServerEvent:Connect(function(player)
		local data = DataService.Get(player)
		if not data then return end
		Remotes.Get("CollectionUpdate"):FireClient(player, data.Collection)
		Remotes.Get("IndexUpdate"):FireClient(player, data.Index)
	end)

	Remotes.Get("RequestPickupAnimal").OnServerEvent:Connect(function(player, rawIndex)
		local data = DataService.Get(player)
		if not data or busy[player] then return end
		local index = validIndex(rawIndex, data.Collection)
		if not index then notify(player, "Pilihan hewan tidak valid."); return end
		if #data.Inventory >= Config.Inventory.MaxBackpackCapacity then notify(player, "Backpack penuh."); return end
		busy[player] = true
		local entry = data.Collection[index]
		local ok = DataService.Update(player, function(current)
			table.remove(current.Collection, index)
			table.insert(current.Inventory, entry)
		end)
		if ok then
			removePlotDisplay(player, index)
			sendInventory(player)
			notify(player, "Hewan dipindahkan ke backpack.")
		end
		busy[player] = nil
	end)

	Remotes.Get("RequestSellAnimal").OnServerEvent:Connect(function(player, source, rawIndex)
		local data = DataService.Get(player)
		if not data or busy[player] then return end
		local list = if source == "Plot" then data.Collection elseif source == "Backpack" then data.Inventory else nil
		if not list then return end
		local index = validIndex(rawIndex, list)
		if not index then notify(player, "Pilihan hewan tidak valid."); return end
		local entry = list[index]
		local payout = valueOf(entry)
		if payout <= 0 then notify(player, "Hewan ini tidak memiliki nilai jual."); return end
		busy[player] = true
		local ok = DataService.Update(player, function(current)
			local target = if source == "Plot" then current.Collection else current.Inventory
			table.remove(target, index)
			current.Cash = math.min(Config.Economy.MaxCash, current.Cash + payout)
		end)
		if ok then
			if source == "Plot" then removePlotDisplay(player, index) end
			sendInventory(player)
			notify(player, "Hewan terjual: +" .. tostring(payout) .. " Cash.")
		end
		busy[player] = nil
	end)

	Remotes.Get("RequestSellAll").OnServerEvent:Connect(function(player, source)
		local data = DataService.Get(player)
		if not data or busy[player] then return end
		local list = if source == "Plot" then data.Collection elseif source == "Backpack" then data.Inventory elseif source == "All" then nil else nil
		if source ~= "All" and not list then return end
		local total = 0
		local function sum(entries)
			for _, entry in ipairs(entries) do total += valueOf(entry) end
		end
		if source == "All" then sum(data.Inventory); sum(data.Collection) else sum(list) end
		if total <= 0 then notify(player, "Tidak ada hewan yang bisa dijual."); return end
		busy[player] = true
		local oldPlotCount = #data.Collection
		local ok = DataService.Update(player, function(current)
			if source == "All" or source == "Backpack" then table.clear(current.Inventory) end
			if source == "All" or source == "Plot" then table.clear(current.Collection) end
			current.Cash = math.min(Config.Economy.MaxCash, current.Cash + total)
		end)
		if ok then
			if source == "All" or source == "Plot" then
				local root = workspace:FindFirstChild("PlayerPlots")
				local plot = root and root:FindFirstChild("Plot_" .. player.UserId)
				local slots = plot and plot:FindFirstChild("AnimalSlots")
				local displays = plot and plot:FindFirstChild("AnimalDisplays")
				if slots then slots:ClearAllChildren() end
				if displays then displays:ClearAllChildren() end
			end
			sendInventory(player)
			notify(player, "Semua hewan terpilih terjual: +" .. tostring(total) .. " Cash.")
		end
		busy[player] = nil
	end)

	Remotes.Get("RequestUpgradePlot").OnServerEvent:Connect(function(player)
		local data = DataService.Get(player)
		if not data or busy[player] then return end
		local nextUpgrade
		for _, upgrade in ipairs(GameData.PlotUpgrades) do
			if upgrade.Slots > data.PlotSlots then nextUpgrade = upgrade; break end
		end
		if not nextUpgrade then notify(player, "Plot sudah mencapai kapasitas maksimum."); return end
		if data.Cash < nextUpgrade.Price then notify(player, "Cash tidak cukup untuk upgrade Plot."); return end
		busy[player] = true
		local ok = DataService.Update(player, function(current)
			current.Cash -= nextUpgrade.Price
			current.PlotSlots = nextUpgrade.Slots
		end)
		if ok then
			sendInventory(player)
			notify(player, "Plot berhasil di-upgrade menjadi " .. tostring(nextUpgrade.Slots) .. " slot.")
		end
		busy[player] = nil
	end)

	Players.PlayerAdded:Connect(function(player)
		task.spawn(function()
			if DataService.WaitForData(player, 25) then sendInventory(player) end
		end)
	end)
	Players.PlayerRemoving:Connect(function(player) busy[player] = nil end)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(function()
			if DataService.WaitForData(player, 25) then sendInventory(player) end
		end)
	end
end

return Service
