--!strict
-- Server-authoritative player data with safe defaults, reconciliation and retrying DataStore operations.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))

local DataService = {}
local store = DataStoreService:GetDataStore(Config.DataStore.Name)

type PlayerData = {[string]: any}
local sessions: {[Player]: PlayerData} = {}
local saving: {[Player]: boolean} = {}
local dirty: {[Player]: boolean} = {}
local revisions: {[Player]: number} = {}
local started = false

local function deepCopy(value: any): any
	if type(value) ~= "table" then return value end
	local copy = {}
	for key, child in pairs(value) do
		copy[deepCopy(key)] = deepCopy(child)
	end
	return copy
end

local function makeDefaultData(): PlayerData
	return {
		SchemaVersion = 1,
		Cash = Config.Player.StartingCash,
		ThrowPower = Config.Player.StartingThrowPower,
		FishingPower = Config.Player.StartingFishingPower,
		TradeTokens = 0,
		Rod = Config.Player.StartingRod,
		Bait = Config.Player.StartingBait,
		Aura = Config.Player.StartingAura,
		PlotSlots = Config.Player.StartingPlotSlots,
		TrainingLevel = 1,
		TrainingXP = 0,
		TrainingBar = "RustyPullUpBar",
		OwnedTrainingBars = {RustyPullUpBar = true},
		OwnedRods = {[Config.Player.StartingRod] = true},
		OwnedBaits = {[Config.Player.StartingBait] = true},
		OwnedAuras = {[Config.Player.StartingAura] = true},
		Inventory = {},
		Collection = {},
		Index = {},
		OwnedSkins = {Default = true},
		Skin = "Default",
		TotalCatches = 0,
		TotalMoneyEarned = 0,
		TotalLuckyCatches = 0,
		LastDailyClaim = 0,
		ProcessedReceipts = {},
	}
end

local function reconcile(raw: any): PlayerData
	local result = makeDefaultData()
	if type(raw) ~= "table" then return result end

	for key, defaultValue in pairs(result) do
		local savedValue = raw[key]
		if savedValue ~= nil and type(savedValue) == type(defaultValue) then
			result[key] = deepCopy(savedValue)
		end
	end

	result.Cash = math.clamp(tonumber(result.Cash) or Config.Player.StartingCash, 0, Config.Economy.MaxCash)
	result.TradeTokens = math.clamp(tonumber(result.TradeTokens) or 0, 0, Config.Economy.MaxTradeTokens)
	result.ThrowPower = math.clamp(tonumber(result.ThrowPower) or Config.Player.StartingThrowPower, 1, Config.Throw.MaxPower)
	result.FishingPower = math.max(1, tonumber(result.FishingPower) or Config.Player.StartingFishingPower)
	result.PlotSlots = math.clamp(tonumber(result.PlotSlots) or Config.Player.StartingPlotSlots, 1, Config.Inventory.MaxPlotSlots)
	result.TrainingLevel = math.clamp(tonumber(result.TrainingLevel) or 1, 1, Config.Training.MaxLevel)
	result.TrainingXP = math.max(0, math.floor(tonumber(result.TrainingXP) or 0))
	result.SchemaVersion = 1

	if type(result.OwnedRods) ~= "table" then result.OwnedRods = makeDefaultData().OwnedRods end
	if type(result.OwnedBaits) ~= "table" then result.OwnedBaits = makeDefaultData().OwnedBaits end
	if type(result.OwnedAuras) ~= "table" then result.OwnedAuras = makeDefaultData().OwnedAuras end
	if type(result.OwnedTrainingBars) ~= "table" then result.OwnedTrainingBars = makeDefaultData().OwnedTrainingBars end
	if type(result.Inventory) ~= "table" then result.Inventory = {} end
	if type(result.Collection) ~= "table" then result.Collection = {} end
	if type(result.Index) ~= "table" then result.Index = {} end
	if type(result.ProcessedReceipts) ~= "table" then result.ProcessedReceipts = {} end

	return result
end

local function updateLeaderstats(player: Player, data: PlayerData)
	local folder = player:FindFirstChild("leaderstats") :: Folder?
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "leaderstats"
		folder.Parent = player
	end

	local cash = folder:FindFirstChild("Cash") :: NumberValue?
	if not cash then
		cash = Instance.new("NumberValue")
		cash.Name = "Cash"
		cash.Parent = folder
	end
	cash.Value = data.Cash
end

local function publishAttributes(player: Player, data: PlayerData)
	player:SetAttribute("DataLoaded", true)
	player:SetAttribute("Cash", data.Cash)
	player:SetAttribute("ThrowPower", data.ThrowPower)
	player:SetAttribute("FishingPower", data.FishingPower)
	player:SetAttribute("EquippedRod", data.Rod)
	player:SetAttribute("EquippedBait", data.Bait)
	player:SetAttribute("EquippedAura", data.Aura)
	player:SetAttribute("PlotSlots", data.PlotSlots)
	player:SetAttribute("TrainingLevel", data.TrainingLevel)
end

function DataService.Get(player: Player): PlayerData?
	return sessions[player]
end

function DataService.WaitForData(player: Player, timeout: number?): PlayerData?
	local deadline = os.clock() + (timeout or 15)
	while player.Parent and not sessions[player] and os.clock() < deadline do
		task.wait(0.1)
	end
	return sessions[player]
end

function DataService.Update(player: Player, callback: (PlayerData) -> ())
	local data = sessions[player]
	if not data then return false end

	local ok, err = pcall(callback, data)
	if not ok then
		warn("[DataService] Update failed for", player.UserId, err)
		return false
	end

	dirty[player] = true
	revisions[player] = (revisions[player] or 0) + 1
	updateLeaderstats(player, data)
	publishAttributes(player, data)
	return true
end

function DataService.Save(player: Player): boolean
	local waitDeadline = os.clock() + 25
	while saving[player] and os.clock() < waitDeadline do
		task.wait(0.1)
	end

	local data = sessions[player]
	if not data then return false end
	if saving[player] then return false end
	if not dirty[player] then return true end

	saving[player] = true
	local payload = deepCopy(data)
	local savedRevision = revisions[player] or 0
	local key = "player_" .. player.UserId
	local success = false

	for attempt = 1, Config.DataStore.RetryCount do
		local ok, err = pcall(function()
			store:UpdateAsync(key, function()
				return payload
			end)
		end)
		if ok then
			success = true
			break
		end
		warn("[DataService] Save attempt", attempt, "failed for", player.UserId, err)
		if attempt < Config.DataStore.RetryCount then
			task.wait(Config.DataStore.RetryDelay * attempt)
		end
	end

	if success and sessions[player] == data and (revisions[player] or 0) == savedRevision then
		dirty[player] = false
	end
	saving[player] = nil
	return success
end

local function loadPlayer(player: Player)
	player:SetAttribute("DataLoaded", false)
	local key = "player_" .. player.UserId
	local loaded: any = nil
	local requestSucceeded = false

	for attempt = 1, Config.DataStore.RetryCount do
		local ok, result = pcall(function()
			return store:GetAsync(key)
		end)
		if ok then
			loaded = result
			requestSucceeded = true
			break
		end
		warn("[DataService] Load attempt", attempt, "failed for", player.UserId, result)
		if attempt < Config.DataStore.RetryCount then
			task.wait(Config.DataStore.RetryDelay * attempt)
		end
	end

	if player.Parent ~= Players then return end

	if not requestSucceeded then
		-- Never start a blank session after a failed read: it could overwrite saved progress.
		player:Kick("Data gagal dimuat. Silakan masuk kembali beberapa saat lagi.")
		return
	end

	sessions[player] = reconcile(loaded)
	-- A successful GetAsync returning nil means this is a new player, not a load failure.
	dirty[player] = loaded == nil
	revisions[player] = 0
	publishAttributes(player, sessions[player])
	updateLeaderstats(player, sessions[player])
end

local function removePlayer(player: Player)
	DataService.Save(player)
	local deadline = os.clock() + 25
	while saving[player] and os.clock() < deadline do
		task.wait(0.1)
	end
	if dirty[player] and sessions[player] then
		DataService.Save(player)
	end
	sessions[player] = nil
	dirty[player] = nil
	saving[player] = nil
	revisions[player] = nil
end

function DataService.Start()
	if started then return end
	started = true

	Players.PlayerAdded:Connect(loadPlayer)
	Players.PlayerRemoving:Connect(removePlayer)

	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(loadPlayer, player)
	end

	task.spawn(function()
		while started do
			task.wait(Config.DataStore.AutoSaveInterval)
			for _, player in ipairs(Players:GetPlayers()) do
				if dirty[player] then
					task.spawn(DataService.Save, player)
				end
			end
		end
	end)

	game:BindToClose(function()
		started = false
		local pending = 0
		for _, player in ipairs(Players:GetPlayers()) do
			pending += 1
			task.spawn(function()
				DataService.Save(player)
				pending -= 1
			end)
		end
		local deadline = os.clock() + 25
		while pending > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return DataService
