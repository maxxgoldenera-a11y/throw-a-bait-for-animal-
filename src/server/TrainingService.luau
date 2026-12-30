--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local GameData = require(Shared:WaitForChild("GameData"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local TrainingService = {}
local active: {[Player]: boolean} = {}
local lastRep: {[Player]: number} = {}
local lastDoubleTap: {[Player]: number} = {}

local function getNextCost(level: number): number
    return math.floor(100 * (level ^ 1.35))
end

local function sendUpdate(player: Player)
    local data = DataService.Get(player)
    if not data then return end
    Remotes.GetEvent("TrainingUpdate"):FireClient(player, {
        Level = data.TrainingLevel,
        ThrowPower = data.ThrowPower,
        NextCost = getNextCost(data.TrainingLevel),
        Active = active[player] == true,
    })
end

local function stop(player: Player)
    active[player] = nil
    sendUpdate(player)
end

local function trainRep(player: Player)
    local data = DataService.Get(player)
    if not data or not active[player] then return end
    local now = os.clock()
    if now - (lastRep[player] or 0) < Config.Training.RepCooldown then return end
    lastRep[player] = now
    DataService.Update(player, function(current)
        current.TrainingLevel = math.min(Config.Training.MaxLevel, current.TrainingLevel + 1)
        current.ThrowPower = math.min(Config.Throw.MaxPower, current.ThrowPower + 10)
    end)
    sendUpdate(player)
end

local function onTrainingRequest(player: Player, action: any)
    if action == "Start" then
        if not DataService.Get(player) then return end
        active[player] = true
        lastRep[player] = 0
        sendUpdate(player)
    elseif action == "Rep" then
        trainRep(player)
    elseif action == "Stop" then
        stop(player)
    elseif action == "DoubleTap" then
        local now = os.clock()
        if now - (lastDoubleTap[player] or 0) < Config.Training.DoubleTapCooldown then return end
        lastDoubleTap[player] = now
        if active[player] then
            DataService.Update(player, function(data)
                data.ThrowPower = math.min(Config.Throw.MaxPower, data.ThrowPower + 20)
            end)
            sendUpdate(player)
        end
    end
end

local function onUpgradeBar(player: Player, barId: any)
    if type(barId) ~= "string" then return end
    local data = DataService.Get(player)
    if not data then return end
    local bar = GameData.GetTrainingBar(barId)
    if not bar then return end
    local cost = tonumber(bar.Price) or tonumber(bar.Cost) or math.huge
    if data.Cash < cost then return end
    DataService.Update(player, function(current)
        current.Cash -= cost
        current.TrainingBar = barId
    end)
    sendUpdate(player)
end

function TrainingService.Start()
    Remotes.GetEvent("RequestTraining").OnServerEvent:Connect(onTrainingRequest)
    Remotes.GetEvent("StopTraining").OnServerEvent:Connect(function(player)
        stop(player)
    end)
    Remotes.GetEvent("RequestUpgradeTrainingBar").OnServerEvent:Connect(onUpgradeBar)
    Players.PlayerRemoving:Connect(function(player)
        active[player] = nil
        lastRep[player] = nil
        lastDoubleTap[player] = nil
    end)
end

return TrainingService
