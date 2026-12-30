--!strict
-- DataService: server-authoritative player data with retrying DataStore operations.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))

local DataService = {}
local store = DataStoreService:GetDataStore(Config.DataStore.Name)
local sessions: {[Player]: {[string]: any}} = {}
local saving: {[Player]: boolean} = {}

local DEFAULT_DATA = {
    SchemaVersion = 1,
    Cash = Config.Player.StartingCash,
    ThrowPower = Config.Player.StartingThrowPower,
    FishingPower = Config.Player.StartingFishingPower,
    Rod = Config.Player.StartingRod,
    Bait = Config.Player.StartingBait,
    Aura = Config.Player.StartingAura,
    PlotSlots = Config.Player.StartingPlotSlots,
    TrainingLevel = 1,
    TrainingBar = "RustyPullUpBar",
    OwnedRods = { [Config.Player.StartingRod] = true },
    OwnedBaits = { [Config.Player.StartingBait] = true },
    OwnedAuras = { [Config.Player.StartingAura] = true },
    Inventory = {},
    Collection = {},
    LastDailyClaim = 0,
}

local function deepCopy(value: any): any
    if type(value) ~= "table" then return value end
    local copy = {}
    for key, child in pairs(value) do copy[key] = deepCopy(child) end
    return copy
end

local function reconcile(data: any): {[string]: any}
    local result = deepCopy(DEFAULT_DATA)
    if type(data) == "table" then
        for key, value in pairs(data) do
            if result[key] ~= nil and type(result[key]) == type(value) then
                result[key] = value
            end
        end
    end
    return result
end

local function updateLeaderstats(player: Player, data: {[string]: any})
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

local function publishAttributes(player: Player, data: {[string]: any})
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

function DataService.Get(player: Player): {[string]: any}?
    return sessions[player]
end

function DataService.WaitForData(player: Player, timeout: number?): {[string]: any}?
    local deadline = os.clock() + (timeout or 15)
    while player.Parent and not sessions[player] and os.clock() < deadline do
        task.wait(0.1)
    end
    return sessions[player]
end

function DataService.Update(player: Player, callback: ( {[string]: any} ) -> ())
    local data = sessions[player]
    if not data then return false end
    callback(data)
    updateLeaderstats(player, data)
    publishAttributes(player, data)
    return true
end

function DataService.Save(player: Player): boolean
    local data = sessions[player]
    if not data or saving[player] then return false end
    saving[player] = true
    local key = "player_" .. player.UserId
    local payload = deepCopy(data)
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
        warn("[DataService] Save attempt failed for", player.UserId, err)
        task.wait(Config.DataStore.RetryDelay * attempt)
    end
    saving[player] = nil
    return success
end

local function loadPlayer(player: Player)
    player:SetAttribute("DataLoaded", false)
    local key = "player_" .. player.UserId
    local loaded: any = nil
    for attempt = 1, Config.DataStore.RetryCount do
        local ok, result = pcall(function() return store:GetAsync(key) end)
        if ok then
            loaded = result
            break
        end
        warn("[DataService] Load attempt failed for", player.UserId, result)
        task.wait(Config.DataStore.RetryDelay * attempt)
    end
    if player.Parent ~= Players then return end
    if loaded == nil then
        -- A failed load must not overwrite existing saved progress with defaults.
        -- Keep the player out of gameplay until a later successful load.
        if loaded == nil then
            local data = reconcile(nil)
            sessions[player] = data
            publishAttributes(player, data)
            updateLeaderstats(player, data)
            player:SetAttribute("DataLoadWarning", true)
        end
    else
        local data = reconcile(loaded)
        sessions[player] = data
        publishAttributes(player, data)
        updateLeaderstats(player, data)
    end
end

function DataService.Start()
    Players.PlayerAdded:Connect(loadPlayer)
    Players.PlayerRemoving:Connect(function(player)
        DataService.Save(player)
        sessions[player] = nil
        saving[player] = nil
    end)
    for _, player in ipairs(Players:GetPlayers()) do
        task.spawn(loadPlayer, player)
    end
    task.spawn(function()
        while true do
            task.wait(Config.DataStore.AutoSaveInterval)
            for _, player in ipairs(Players:GetPlayers()) do
                task.spawn(DataService.Save, player)
            end
        end
    end)
    game:BindToClose(function()
        local pending = 0
        for _, player in ipairs(Players:GetPlayers()) do
            pending += 1
            task.spawn(function()
                DataService.Save(player)
                pending -= 1
            end)
        end
        local deadline = os.clock() + 25
        while pending > 0 and os.clock() < deadline do task.wait(0.1) end
    end)
end

return DataService
