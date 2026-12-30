--!strict
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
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
    local folder = Instance.new("Folder")
    folder.Name = "AnimalSlots"
    folder.Parent = model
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
                local slot = Instance.new("StringValue")
                slot.Name = "Animal_" .. tostring(#plot.AnimalSlots:GetChildren() + 1)
                slot.Value = animalId
                if type(entry) == "table" then
                    slot:SetAttribute("Variant", tostring(entry.Variant or "Normal"))
                    slot:SetAttribute("ValuePerSecond", tonumber(entry.ValuePerSecond) or 0)
                end
                slot.Parent = plot.AnimalSlots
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

function PlotService.AddAnimal(player: Player, animalId: string, variant: string?, valuePerSecond: number?): boolean
    local data = DataService.Get(player)
    local plot = plots[player]
    if not data or not plot or PlotService.GetFreeSlots(player) <= 0 then return false end
    local added = DataService.Update(player, function(current)
        table.insert(current.Collection, { AnimalId = animalId, Variant = variant or "Normal", ValuePerSecond = valuePerSecond or 0 })
    end)
    if not added then return false end

    local slot = Instance.new("StringValue")
    slot.Name = "Animal_" .. tostring(#plot.AnimalSlots:GetChildren() + 1)
    slot.Value = animalId
    slot:SetAttribute("Variant", variant or "Normal")
    slot:SetAttribute("ValuePerSecond", valuePerSecond or 0)
    slot.Parent = plot.AnimalSlots

    Remotes.Get("PlotUpdate"):FireClient(player, {
        Used = #plot.AnimalSlots:GetChildren(),
        Capacity = data.PlotSlots,
    })
    return true
end

local function onPlayerAdded(player: Player)
    task.spawn(function()
        if DataService.WaitForData(player, 20) then allocate(player) end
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
