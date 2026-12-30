--!strict
-- Builds distinct low-poly/blocky previews for the MVP animal roster.
local AnimalModelFactory = {}

local function addPart(model: Model, name: string, size: Vector3, color: Color3, cf: CFrame, shape: Enum.PartType?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.CFrame = cf
	part.Shape = shape or Enum.PartType.Block
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = model
	return part
end

function AnimalModelFactory.Create(parent: Instance, animalId: string, color: Color3, position: Vector3, sizeMultiplier: number?): Model
	local scale = math.clamp(sizeMultiplier or 1, 0.65, 4)
	local model = Instance.new("Model")
	model.Name = animalId .. "_Preview"
	model.Parent = parent
	local origin = CFrame.new(position)
	local function piece(name: string, size: Vector3, offset: Vector3, shape: Enum.PartType?)
		return addPart(model, name, size * scale, color, origin * CFrame.new(offset * scale), shape)
	end
	local function accent(name: string, size: Vector3, offset: Vector3, accentColor: Color3, shape: Enum.PartType?)
		return addPart(model, name, size * scale, accentColor, origin * CFrame.new(offset * scale), shape)
	end
	local dark = color:Lerp(Color3.new(0.04, 0.06, 0.09), 0.48)
	local light = color:Lerp(Color3.new(1, 1, 1), 0.38)
	local black = Color3.fromRGB(20, 23, 28)
	local body: BasePart

	local fishIds = {
		BlockyCarp=true, FrostCod=true, Coelacanth=true, ObsidianShark=true,
		EmeraldKoi=true, SilverMinnow=true
	}
	if fishIds[animalId] then
		body = piece("FishBody", Vector3.new(2.8, 1.55, 3.5), Vector3.zero, Enum.PartType.Ball)
		piece("TailFin", Vector3.new(0.3, 1.5, 1.35), Vector3.new(0, 0, 2.05))
		piece("TopFin", Vector3.new(0.45, 0.8, 1.1), Vector3.new(0, 1.05, 0.15))
		piece("SideFinL", Vector3.new(0.25, 0.85, 1), Vector3.new(-1.2, -0.25, 0))
		piece("SideFinR", Vector3.new(0.25, 0.85, 1), Vector3.new(1.2, -0.25, 0))
		accent("EyeL", Vector3.new(0.22, 0.22, 0.16), Vector3.new(-0.78, 0.25, -1.48), black, Enum.PartType.Ball)
		accent("EyeR", Vector3.new(0.22, 0.22, 0.16), Vector3.new(0.78, 0.25, -1.48), black, Enum.PartType.Ball)
		if animalId == "EmeraldKoi" then
			for i = -1, 1 do accent("KoiMark" .. i, Vector3.new(0.22, 0.14, 0.5), Vector3.new(i * 0.55, 0.72, 0.1), light) end
		elseif animalId == "ObsidianShark" then
			piece("DorsalFin", Vector3.new(0.25, 1.2, 0.8), Vector3.new(0, 1.35, 0.1))
			accent("Teeth", Vector3.new(0.8, 0.15, 0.12), Vector3.new(0, -0.35, -1.65), Color3.fromRGB(245,245,235))
		end
	elseif animalId == "MiniCrab" then
		body = piece("Shell", Vector3.new(2.1, 1.15, 2), Vector3.new(0, 0.2, 0), Enum.PartType.Ball)
		for i = -1, 1, 2 do
			piece("Leg" .. i, Vector3.new(0.25, 0.25, 1.2), Vector3.new(i * 1.15, -0.45, 0))
			piece("Claw" .. i, Vector3.new(0.55, 0.55, 0.65), Vector3.new(i * 1.45, 0.35, -0.9), Enum.PartType.Ball)
			accent("Eye" .. i, Vector3.new(0.2, 0.55, 0.2), Vector3.new(i * 0.48, 0.8, -0.6), black)
		end
	elseif animalId == "GreenFrog" then
		body = piece("FrogBody", Vector3.new(2, 1.5, 2), Vector3.new(0, 0, 0.1), Enum.PartType.Ball)
		piece("FrogHead", Vector3.new(1.8, 1.1, 1.4), Vector3.new(0, 0.55, -0.8), Enum.PartType.Ball)
		for i = -1, 1, 2 do
			piece("EyeBulge" .. i, Vector3.new(0.55, 0.55, 0.55), Vector3.new(i * 0.58, 1.05, -1.05), Enum.PartType.Ball)
			accent("Eye" .. i, Vector3.new(0.2, 0.2, 0.16), Vector3.new(i * 0.58, 1.08, -1.32), black, Enum.PartType.Ball)
			piece("HindLeg" .. i, Vector3.new(0.55, 0.45, 1), Vector3.new(i * 1.05, -0.55, 0.8))
		end
	elseif animalId == "GoldenTurtle" then
		body = piece("TurtleBody", Vector3.new(2.6, 0.65, 3), Vector3.new(0, -0.25, 0))
		piece("TurtleShell", Vector3.new(2.4, 1.3, 2.5), Vector3.new(0, 0.45, 0), Enum.PartType.Ball)
		piece("TurtleHead", Vector3.new(0.9, 0.8, 1), Vector3.new(0, 0.1, -1.8), Enum.PartType.Ball)
		for i = -1, 1, 2 do
			piece("Flipper" .. i, Vector3.new(0.6, 0.3, 1), Vector3.new(i * 1.35, -0.35, -0.7))
			piece("RearFlipper" .. i, Vector3.new(0.55, 0.3, 0.8), Vector3.new(i * 1.15, -0.35, 1))
		end
	elseif animalId == "SpottedAxolotl" then
		body = piece("AxolotlBody", Vector3.new(1.8, 1.1, 3.1), Vector3.zero, Enum.PartType.Ball)
		piece("AxolotlHead", Vector3.new(1.8, 1.1, 1.5), Vector3.new(0, 0.15, -1.2), Enum.PartType.Ball)
		for i = -1, 1, 2 do
			piece("GillStem" .. i, Vector3.new(0.18, 0.8, 0.18), Vector3.new(i * 0.9, 0.55, -1.2))
			accent("GillTip" .. i, Vector3.new(0.28, 0.28, 0.28), Vector3.new(i * 1.08, 0.9, -1.2), Color3.fromRGB(255, 130, 165), Enum.PartType.Ball)
		end
		piece("AxolotlTail", Vector3.new(0.25, 0.8, 1.4), Vector3.new(0, 0.15, 2))
	elseif animalId == "JungleCroc" or animalId == "BoneEel" then
		body = piece("LongBody", Vector3.new(1.5, 1.15, 4.5), Vector3.zero, Enum.PartType.Block)
		piece("LongSnout", Vector3.new(1.2, 0.65, 1.7), Vector3.new(0, -0.05, -2.5))
		piece("Tail", Vector3.new(0.7, 0.7, 2), Vector3.new(0, 0.1, 3))
		for i = -1, 1, 2 do accent("Eye" .. i, Vector3.new(0.2, 0.2, 0.2), Vector3.new(i * 0.48, 0.55, -1.75), black, Enum.PartType.Ball) end
		if animalId == "JungleCroc" then
			for i = 1, 4 do piece("BackScute" .. i, Vector3.new(0.35, 0.35, 0.45), Vector3.new(0, 0.65, (i - 2.5) * 0.75)) end
		else
			for i = 1, 5 do accent("BoneRib" .. i, Vector3.new(0.1, 0.8, 0.5), Vector3.new(0, 0, (i - 3) * 0.65), Color3.fromRGB(235, 225, 195)) end
		end
	elseif animalId == "SnowPenguin" then
		body = piece("PenguinBody", Vector3.new(1.9, 2.6, 1.5), Vector3.zero, Enum.PartType.Ball)
		accent("Belly", Vector3.new(1.3, 1.8, 0.35), Vector3.new(0, -0.25, -0.72), Color3.fromRGB(245, 245, 235), Enum.PartType.Ball)
		piece("Beak", Vector3.new(0.55, 0.3, 0.6), Vector3.new(0, 0.45, -0.95))
		for i = -1, 1, 2 do
			piece("Flipper" .. i, Vector3.new(0.3, 1.35, 0.75), Vector3.new(i * 1.05, -0.1, 0))
			piece("Foot" .. i, Vector3.new(0.7, 0.2, 0.65), Vector3.new(i * 0.48, -1.3, -0.25), Enum.PartType.Block)
		end
	elseif animalId == "IceSeal" or animalId == "PolarBearCub" or animalId == "GlacierWalrus" or animalId == "RiverOtter" or animalId == "ArcticFox" then
		body = piece("MammalBody", Vector3.new(2.1, 1.45, 3.2), Vector3.zero, Enum.PartType.Ball)
		piece("MammalHead", Vector3.new(1.45, 1.35, 1.5), Vector3.new(0, 0.45, -1.45), Enum.PartType.Ball)
		for i = -1, 1, 2 do
			piece("Leg" .. i, Vector3.new(0.45, 0.75, 0.5), Vector3.new(i * 0.7, -0.85, 0.8))
			accent("Eye" .. i, Vector3.new(0.18, 0.18, 0.14), Vector3.new(i * 0.42, 0.65, -2.05), black, Enum.PartType.Ball)
		end
		if animalId == "ArcticFox" then
			piece("EarL", Vector3.new(0.35, 0.8, 0.35), Vector3.new(-0.48, 1.15, -1.55))
			piece("EarR", Vector3.new(0.35, 0.8, 0.35), Vector3.new(0.48, 1.15, -1.55))
			piece("BushyTail", Vector3.new(0.9, 0.9, 1.7), Vector3.new(0, 0.35, 2.15), Enum.PartType.Ball)
		elseif animalId == "GlacierWalrus" then
			accent("TuskL", Vector3.new(0.2, 1.2, 0.2), Vector3.new(-0.35, -0.25, -2.1), Color3.fromRGB(245, 235, 205))
			accent("TuskR", Vector3.new(0.2, 1.2, 0.2), Vector3.new(0.35, -0.25, -2.1), Color3.fromRGB(245, 235, 205))
		end
	elseif animalId == "CrystalNarwhal" then
		body = piece("NarwhalBody", Vector3.new(1.8, 1.5, 3.7), Vector3.zero, Enum.PartType.Ball)
		piece("Horn", Vector3.new(0.25, 0.25, 2.1), Vector3.new(0, 0.15, -2.6))
		piece("TailFluke", Vector3.new(2, 0.25, 0.7), Vector3.new(0, 0.1, 2))
		for i = -1, 1, 2 do accent("Eye" .. i, Vector3.new(0.18, 0.18, 0.14), Vector3.new(i * 0.65, 0.35, -1.45), black, Enum.PartType.Ball) end
	elseif animalId == "AmmoniteShell" then
		body = piece("Shell", Vector3.new(2.3, 2.1, 1.1), Vector3.zero, Enum.PartType.Ball)
		for i = 1, 3 do accent("ShellRidge" .. i, Vector3.new(2.35 - i * 0.35, 0.12, 1.2), Vector3.new(0, 0.7 - i * 0.4, -0.05), light) end
		piece("Tentacles", Vector3.new(1.7, 0.45, 0.9), Vector3.new(0, -0.85, -0.9))
	elseif animalId == "CaveTrilobite" then
		body = piece("TrilobiteBody", Vector3.new(1.7, 0.6, 2.7), Vector3.zero)
		piece("HeadPlate", Vector3.new(1.9, 0.55, 0.85), Vector3.new(0, 0.05, -1.05))
		for i = 1, 4 do
			piece("ArmorSegment" .. i, Vector3.new(1.9, 0.5, 0.35), Vector3.new(0, 0.08, (i - 1) * 0.48))
			for side = -1, 1, 2 do piece("Leg" .. i .. "_" .. side, Vector3.new(0.18, 0.18, 0.8), Vector3.new(side * 1.0, -0.3, (i - 2.5) * 0.48)) end
		end
	elseif animalId == "MiniPlesiosaur" then
		body = piece("PlesioBody", Vector3.new(2, 1.25, 2.8), Vector3.new(0, 0, 0.35), Enum.PartType.Ball)
		piece("LongNeck", Vector3.new(0.65, 0.65, 2.2), Vector3.new(0, 0.45, -1.9), Enum.PartType.Cylinder)
		piece("PlesioHead", Vector3.new(0.9, 0.75, 1.1), Vector3.new(0, 0.5, -2.85), Enum.PartType.Ball)
		for i = -1, 1, 2 do piece("Flipper" .. i, Vector3.new(0.45, 0.25, 1.2), Vector3.new(i * 1.1, -0.4, -0.3)) end
		piece("RearFlipper", Vector3.new(0.4, 0.25, 1), Vector3.new(0, -0.35, 1.5))
	elseif animalId == "AbyssalKraken" then
		body = piece("KrakenHead", Vector3.new(2, 1.7, 2), Vector3.new(0, 0.7, 0), Enum.PartType.Ball)
		for i = 1, 8 do
			local angle = (math.pi * 2 * i) / 8
			local x = math.cos(angle) * 1.35
			local z = math.sin(angle) * 1.35
			local tentacle = piece("Tentacle" .. i, Vector3.new(0.28, 0.28, 2.1), Vector3.new(x, -0.8, z))
			tentacle.CFrame = CFrame.new(position + Vector3.new(x, -0.8, z)) * CFrame.Angles(0, angle, math.rad(15))
			for suction = 1, 3 do
				accent("Suction" .. i .. "_" .. suction, Vector3.new(0.18, 0.18, 0.18), Vector3.new(x, -0.62, z + (suction - 2) * 0.48), light, Enum.PartType.Ball)
			end
		end
		for i = -1, 1, 2 do accent("Eye" .. i, Vector3.new(0.3, 0.3, 0.2), Vector3.new(i * 0.5, 0.9, -0.8), Color3.fromRGB(255, 235, 120), Enum.PartType.Ball) end
	else
		-- Distinct fallback silhouette for any later animal not yet assigned a dedicated archetype.
		body = piece("CreatureBody", Vector3.new(2.2, 1.5, 2.8), Vector3.zero, Enum.PartType.Ball)
		piece("CreatureHead", Vector3.new(1.25, 1.2, 1.25), Vector3.new(0, 0.35, -1.3), Enum.PartType.Ball)
		piece("CreatureTail", Vector3.new(0.35, 0.8, 1.2), Vector3.new(0, 0, 1.8))
		for i = -1, 1, 2 do accent("Eye" .. i, Vector3.new(0.18, 0.18, 0.15), Vector3.new(i * 0.38, 0.55, -1.85), black, Enum.PartType.Ball) end
	end

	model.PrimaryPart = body
	return model
end

return AnimalModelFactory
