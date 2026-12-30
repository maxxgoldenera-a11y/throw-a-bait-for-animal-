--!strict
-- Starts shared networking and server systems in dependency order.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Remotes = require(Shared:WaitForChild("Remotes"))
Remotes.Initialize()

local ServerFolder = script.Parent
local DataService = require(ServerFolder:WaitForChild("DataService"))
local MapBuilder = require(ServerFolder:WaitForChild("MapBuilder"))
local PlotService = require(ServerFolder:WaitForChild("PlotService"))
local TrainingService = require(ServerFolder:WaitForChild("TrainingService"))
local FishingService = require(ServerFolder:WaitForChild("FishingService"))
local RodToolService = require(ServerFolder:WaitForChild("RodToolService"))
local RodBaitService = require(ServerFolder:WaitForChild("RodBaitService"))
local AuraService = require(ServerFolder:WaitForChild("AuraService"))
local GachaService = require(ServerFolder:WaitForChild("GachaService"))
local DeveloperProductService = require(ServerFolder:WaitForChild("DeveloperProductService"))
local InventoryPlotService = require(ServerFolder:WaitForChild("InventoryPlotService"))

MapBuilder.Build()
DataService.Start()
PlotService.Start()
TrainingService.Start()
FishingService.Start()
RodToolService.Start()
RodBaitService.Start()
AuraService.Start()
DeveloperProductService.Start()
InventoryPlotService.Start()

print("[Throw A Bait For Animal] MVP server systems initialized.")
