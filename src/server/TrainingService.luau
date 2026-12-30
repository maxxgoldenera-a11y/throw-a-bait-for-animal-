--!strict
-- Server-authoritative training progression, training-bar ownership and bonuses.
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
local lastStart: {[Player]: number} = {}
local lastDoubleTap: {[Player]: number} = {}

local function getEquippedBonuses(data: {[string]: any})
    local bar = GameData.GetTrainingBar(data.TrainingBar) or GameData.GetTrainingBar("RustyPullUpBar")
    local aura = GameData.GetAura(data.Aura) or GameData.GetAura(Config.Aura.DefaultAura)
    return bar, aura
end

local function getNextCost(level: number): number
    return math.floor(100 * (level ^ 1.35))
end

local function sendUpdate(player: Player)
    local data = DataService.Get(player)
    if not data then return end
    local bar, aura = getEquippedBonuses(data)
    local xpBonus = (bar and bar.XPBonus or 0) + (aura and aura.XPBonus or 0)
    Remotes.Get("TrainingUpdate"):FireClient(player, {
        Level = data.TrainingLevel,
        XP = data.TrainingXP or 0,
        XPToNext = GameData.Training.EXPRequired,
        ThrowPower = data.ThrowPower,
        NextCost = getNextCost(data.TrainingLevel),
        TrainingBar = data.TrainingBar,
        XPBonus = xpBonus,
        PowerBonus = bar and bar.PowerBonus or 0,
        Active = active[player] == true,
        Cash = data.Cash,
        OwnedBars = data.OwnedTrainingBars or {RustyPullUpBar = true},
    })
end

local function stop(player: Player)
    active[player] = nil
    sendUpdate(player)
end

local function awardTrainingXP(player: Player, baseXP: number)
    local data = DataService.Get(player)
    if not data or data.TrainingLevel >= Config.Training.MaxLevel then return end
    local bar, aura = getEquippedBonuses(data)
    local xpMultiplier = 1 + (bar and bar.XPBonus or 0) + (aura and aura.XPBonus or 0)
    local awardedXP = math.max(1, math.floor(baseXP * xpMultiplier))
    DataService.Update(player, function(current)
        if current.TrainingLevel >= Config.Training.MaxLevel then
            current.TrainingXP = 0
            return
        end

        current.TrainingXP = (tonumber(current.TrainingXP) or 0) + awardedXP
        while current.TrainingXP >= GameData.Training.EXPRequired
            and current.TrainingLevel < Config.Training.MaxLevel do
            current.TrainingXP -= GameData.Training.EXPRequired
            current.TrainingLevel += 1
            current.ThrowPower = math.min(
                Config.Throw.MaxPower,
                current.ThrowPower + GameData.Training.PowerPerLevel + (bar and bar.PowerBonus or 0)
            )
        end

        if current.TrainingLevel >= Config.Training.MaxLevel then
            current.TrainingXP = 0
        end
    end)
end

local function trainRep(player: Player, multiplier: number?)
    if not active[player] then return end
    local now = os.clock()
    if now - (lastRep[player] or 0) < Config.Training.RepCooldown then return end
    lastRep[player] = now
    awardTrainingXP(player, GameData.Training.BaseEXPPerRep * (multiplier or 1))
    sendUpdate(player)
end

local function onTrainingRequest(player: Player, action: any)
    if action == "Start" then
        if not DataService.Get(player) then return end
        local now = os.clock()
        if now - (lastStart[player] or 0) < Config.Training.StartCooldown then return end
        lastStart[player] = now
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
        if not active[player] then return end
        lastDoubleTap[player] = now
        trainRep(player, GameData.Training.DoubleTapMultiplier)
    end
end

local function onUpgradeBar(player: Player, barId: any)
    if type(barId) ~= "string" then return end
    local data = DataService.Get(player)
    local bar = GameData.GetTrainingBar(barId)
    if not data or not bar then return end

    local price = math.max(0, math.floor(tonumber(bar.Price) or 0))
    local owned = type(data.OwnedTrainingBars) == "table" and data.OwnedTrainingBars[barId] == true
    if not owned and data.Cash < price then
        sendUpdate(player)
        return
    end

    local success = DataService.Update(player, function(current)
        if type(current.OwnedTrainingBars) ~= "table" then
            current.OwnedTrainingBars = {RustyPullUpBar = true}
        end
        if current.OwnedTrainingBars[barId] ~= true then
            if current.Cash < price then return end
            current.Cash -= price
            current.OwnedTrainingBars[barId] = true
        end
        current.TrainingBar = barId
    end)
    if success then sendUpdate(player) end
end

function TrainingService.Start()
    Remotes.Get("RequestTraining").OnServerEvent:Connect(onTrainingRequest)
    Remotes.Get("StopTraining").OnServerEvent:Connect(function(player)
        stop(player)
    end)
    Remotes.Get("RequestUpgradeTrainingBar").OnServerEvent:Connect(onUpgradeBar)
    Players.PlayerRemoving:Connect(function(player)
        active[player] = nil
        lastRep[player] = nil
        lastStart[player] = nil
        lastDoubleTap[player] = nil
    end)
end

return TrainingService
