--!strict
-- Creates a simple, blocky 3D fishing rod Tool from the player's equipped rod data.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local DataService = require(script.Parent:WaitForChild("DataService"))

local RodToolService = {}
local TOOL_ATTRIBUTE = "ThrowABaitRod"

local function makePart(parent: Instance, name: string, size: Vector3, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material
	part.CanCollide = false
	part.Massless = true
	part.Anchored = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function weld(handle: BasePart, part: BasePart, offset: CFrame)
	part.CFrame = handle.CFrame * offset
	local joint = Instance.new("WeldConstraint")
	joint.Part0 = handle
	joint.Part1 = part
	joint.Parent = handle
end

local function getRodColor(rodId: string): Color3
	local rod = GameData.GetRod(rodId)
	if rod and rod.Rarity then
		local rarity = GameData.RarityConfig[rod.Rarity]
		if rarity then return rarity.Color end
	end
	return Color3.fromRGB(125, 85, 50)
end

local function createTool(player: Player, rodId: string)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then return end

	for _, container in ipairs({backpack, player.Character}) do
		if container then
			for _, child in ipairs(container:GetChildren()) do
				if child:IsA("Tool") and child:GetAttribute(TOOL_ATTRIBUTE) then
					child:Destroy()
				end
			end
		end
	end

	local rodData = GameData.GetRod(rodId)
	if not rodData then rodData = GameData.GetRod("WoodenRod") end
	if not rodData then return end

	local tool = Instance.new("Tool")
	tool.Name = rodData.Name
	tool.ToolTip = "Fishing Rod"
	tool.RequiresHandle = true
	tool.CanBeDropped = false
	tool:SetAttribute(TOOL_ATTRIBUTE, true)
	tool:SetAttribute("RodId", rodData.Id)

	local handle = makePart(tool, "Handle", Vector3.new(0.28, 0.28, 1.1), Color3.fromRGB(105, 70, 42), Enum.Material.Wood)
	handle.CFrame = CFrame.new()
	local shaft = makePart(tool, "RodShaft", Vector3.new(0.16, 0.16, 5.4), getRodColor(rodData.Id), Enum.Material.SmoothPlastic)
	weld(handle, shaft, CFrame.new(0, 0, -3.05) * CFrame.Angles(math.rad(-8), 0, 0))

	local grip = makePart(tool, "GripBand", Vector3.new(0.34, 0.34, 0.35), Color3.fromRGB(35, 35, 40), Enum.Material.SmoothPlastic)
	weld(handle, grip, CFrame.new(0, 0, 0.45))

	local tip = Instance.new("Attachment")
	tip.Name = "RodTip"
	tip.Position = Vector3.new(0, 0, -5.75)
	tip.Parent = handle

	tool.Grip = CFrame.new(0, -0.65, -0.15) * CFrame.Angles(math.rad(-12), 0, 0)
	tool.Parent = backpack

	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if humanoid then
		task.defer(function()
			if tool.Parent == backpack and humanoid.Parent then
				humanoid:EquipTool(tool)
			end
		end)
	end
end

local function refresh(player: Player)
	local data = DataService.Get(player)
	if not data then return end
	createTool(player, tostring(data.Rod or "WoodenRod"))
end

local function onCharacter(player: Player)
	task.spawn(function()
		local character = player.Character
		if not character then return end
		character:WaitForChild("Humanoid", 10)
		if DataService.WaitForData(player, 20) then
			refresh(player)
		end
	end)
end

function RodToolService.Start()
	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function()
			onCharacter(player)
		end)
		player:GetAttributeChangedSignal("EquippedRod"):Connect(function()
			refresh(player)
		end)
		if player.Character then onCharacter(player) end
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		player.CharacterAdded:Connect(function()
			onCharacter(player)
		end)
		player:GetAttributeChangedSignal("EquippedRod"):Connect(function()
			refresh(player)
		end)
		if player.Character then onCharacter(player) end
	end
end

return RodToolService
