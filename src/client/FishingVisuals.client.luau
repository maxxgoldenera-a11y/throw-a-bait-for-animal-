--!strict
-- Local 3D cast, bait, and catch-attraction effects.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("GameRemotes")
local castResult = remotes:WaitForChild("CastResult") :: RemoteEvent
local catchReveal = remotes:WaitForChild("CatchReveal") :: RemoteEvent

local activeBait: Part? = nil
local activeBeam: Beam? = nil
local activeAnimal: Model? = nil

local function makePart(parent: Instance, name: string, size: Vector3, color: Color3, cframe: CFrame, shape: Enum.PartType?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.CFrame = cframe
	part.Shape = shape or Enum.PartType.Block
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CastShadow = false
	part.Parent = parent
	return part
end

local function clearCast()
	if activeBeam then activeBeam:Destroy() activeBeam = nil end
	if activeBait then activeBait:Destroy() activeBait = nil end
	if activeAnimal then activeAnimal:Destroy() activeAnimal = nil end
end

local function getRodTip(): Attachment?
	local character = player.Character
	if not character then return nil end
	for _, child in ipairs(character:GetChildren()) do
		if child:IsA("Tool") and child:GetAttribute("ThrowABaitRod") then
			local handle = child:FindFirstChild("Handle")
			if handle then
				local tip = handle:FindFirstChild("RodTip")
				if tip and tip:IsA("Attachment") then return tip end
			end
		end
	end
	return nil
end

local function playThrowAnimation()
	local character = player.Character
	if not character then return end
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not torso then return end

	local shoulder = torso:FindFirstChild("RightShoulder") or torso:FindFirstChild("Right Shoulder")
	if not shoulder or not shoulder:IsA("Motor6D") then return end

	local original = shoulder.Transform
	local windup = original * CFrame.Angles(math.rad(-48), 0, math.rad(18))
	local followThrough = original * CFrame.Angles(math.rad(22), 0, math.rad(-10))
	local raise = TweenService:Create(shoulder, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Transform = windup,
	})
	local release = TweenService:Create(shoulder, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Transform = followThrough,
	})
	local reset = TweenService:Create(shoulder, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
		Transform = original,
	})

	raise:Play()
	raise.Completed:Once(function()
		if not shoulder.Parent then return end
		release:Play()
		release.Completed:Once(function()
			if shoulder.Parent then reset:Play() end
		end)
	end)
end

local function showCast(distance: number)
	clearCast()
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if not root or not root:IsA("BasePart") then return end

	local visualDistance = math.clamp(distance * 0.12, 18, 70)
	local targetPosition = root.Position + root.CFrame.LookVector * visualDistance + Vector3.new(0, -2, 0)
	local bait = makePart(workspace, "LocalFishingBait", Vector3.new(0.8, 0.8, 0.8), Color3.fromRGB(255, 190, 65), CFrame.new(targetPosition), Enum.PartType.Ball)
	local glow = Instance.new("PointLight")
	glow.Color = bait.Color
	glow.Range = 8
	glow.Brightness = 1.5
	glow.Parent = bait
	activeBait = bait

	local tip = getRodTip()
	if tip then
		local endAttachment = Instance.new("Attachment")
		endAttachment.Name = "BaitLineEnd"
		endAttachment.Parent = bait
		local beam = Instance.new("Beam")
		beam.Name = "FishingLine"
		beam.Attachment0 = tip
		beam.Attachment1 = endAttachment
		beam.Width0 = 0.045
		beam.Width1 = 0.025
		beam.FaceCamera = true
		beam.Color = ColorSequence.new(Color3.fromRGB(245, 245, 230))
		beam.Parent = bait
		activeBeam = beam
	end
end

local function showAttractedAnimal(result: {[string]: any})
	local bait = activeBait
	if not bait or not bait.Parent then return end

	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if not root or not root:IsA("BasePart") then return end

	local rarityColors = {
		Common = Color3.fromRGB(190, 190, 190),
		Uncommon = Color3.fromRGB(85, 210, 110),
		Rare = Color3.fromRGB(70, 145, 255),
		Epic = Color3.fromRGB(180, 90, 255),
		Legendary = Color3.fromRGB(255, 190, 55),
		Mythic = Color3.fromRGB(255, 75, 105),
		Secret = Color3.fromRGB(35, 235, 225),
	}
	local color = rarityColors[tostring(result.Rarity)] or Color3.fromRGB(100, 190, 220)
	local start = bait.Position - Vector3.new(0, 3, 0)
	local model = Instance.new("Model")
	model.Name = "LocalCatchPreview"
	model.Parent = workspace

	local body = makePart(model, "Body", Vector3.new(2.5, 1.5, 3), color, CFrame.new(start))
	local head = makePart(model, "Head", Vector3.new(1.5, 1.35, 1.35), color:Lerp(Color3.new(1, 1, 1), 0.15), CFrame.new(start + Vector3.new(0, 0.85, -1.55)))
	makePart(model, "EyeLeft", Vector3.new(0.18, 0.18, 0.12), Color3.new(0.05, 0.05, 0.05), head.CFrame * CFrame.new(-0.38, 0.12, -0.68))
	makePart(model, "EyeRight", Vector3.new(0.18, 0.18, 0.12), Color3.new(0.05, 0.05, 0.05), head.CFrame * CFrame.new(0.38, 0.12, -0.68))
	local tail = makePart(model, "Tail", Vector3.new(0.55, 0.55, 1.1), color, CFrame.new(start + Vector3.new(0, 0.1, 1.75)))
	model.PrimaryPart = body
	activeAnimal = model

	local target = root.Position + root.CFrame.LookVector * 3 + Vector3.new(0, 1, 0)
	local offset = target - body.Position
	local duration = 1.15
	for _, part in ipairs(model:GetChildren()) do
		if part:IsA("BasePart") then
			local destination = part.CFrame + offset
			TweenService:Create(part, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				CFrame = destination,
				Transparency = 0.1,
			}):Play()
		end
	end

	task.delay(duration + 0.2, function()
		if model.Parent then model:Destroy() end
		if bait.Parent then bait:Destroy() end
		if activeBeam then activeBeam:Destroy() activeBeam = nil end
		activeAnimal = nil
		activeBait = nil
	end)
	Debris:AddItem(model, 4)
end

castResult.OnClientEvent:Connect(function(result)
	if type(result) ~= "table" then return end
	if result.Success then
		playThrowAnimation()
		showCast(tonumber(result.Distance) or 50)
	else
		clearCast()
	end
end)

catchReveal.OnClientEvent:Connect(function(result)
	if type(result) == "table" then
		showAttractedAnimal(result)
	end
end)

player.CharacterAdded:Connect(clearCast)
