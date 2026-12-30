--!strict
-- Builds a lightweight, repeatable MVP map. Existing authored maps are left untouched.
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

local MapBuilder = {}
local ROOT_NAME = "ThrowABaitWorld"

local function part(parent: Instance, name: string, size: Vector3, position: Vector3, color: Color3, material: Enum.Material): Part
    local item = Instance.new("Part")
    item.Name = name
    item.Size = size
    item.Position = position
    item.Anchored = true
    item.TopSurface = Enum.SurfaceType.Studs
    item.BottomSurface = Enum.SurfaceType.Smooth
    item.Color = color
    item.Material = material
    item.Parent = parent
    return item
end

local function buildBiome(parent: Instance, name: string, center: Vector3, waterColor: Color3, accent: Color3)
    local model = Instance.new("Model")
    model.Name = name
    model.Parent = parent
    part(model, "Ground", Vector3.new(180, 4, 180), center + Vector3.new(0, -3, 0), Color3.fromRGB(88, 150, 76), Enum.Material.SmoothPlastic)
    local water = part(model, "FishingWater", Vector3.new(130, 1, 130), center + Vector3.new(0, 0, 0), waterColor, Enum.Material.Glass)
    water.Transparency = 0.22
    water.CanCollide = false
    part(model, "BiomeMarker", Vector3.new(20, 2, 4), center + Vector3.new(0, 4, -78), accent, Enum.Material.Neon)
    model:SetAttribute("BiomeName", name)
end

local function buildBooth(parent: Instance, name: string, position: Vector3, color: Color3)
    local model = Instance.new("Model")
    model.Name = name
    model.Parent = parent
    part(model, "Counter", Vector3.new(18, 5, 8), position, color, Enum.Material.SmoothPlastic)
    part(model, "Roof", Vector3.new(20, 2, 10), position + Vector3.new(0, 5, 0), Color3.fromRGB(245, 245, 245), Enum.Material.SmoothPlastic)
    local sign = part(model, "Sign", Vector3.new(12, 3, 1), position + Vector3.new(0, 8, -4), Color3.fromRGB(25, 25, 25), Enum.Material.SmoothPlastic)
    sign.CanCollide = false
    local gui = Instance.new("BillboardGui")
    gui.Size = UDim2.fromOffset(220, 55)
    gui.StudsOffset = Vector3.new(0, 2, 0)
    gui.AlwaysOnTop = true
    gui.Parent = sign
    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Text = name
    label.TextColor3 = Color3.new(1, 1, 1)
    label.TextScaled = true
    label.Font = Enum.Font.GothamBlack
    label.Parent = gui
end

function MapBuilder.Build()
    if Workspace:FindFirstChild(ROOT_NAME) then return Workspace[ROOT_NAME] end
    local root = Instance.new("Folder")
    root.Name = ROOT_NAME
    root.Parent = Workspace

    Lighting.ClockTime = 14
    Lighting.Brightness = 2
    Lighting.Ambient = Color3.fromRGB(145, 145, 155)
    Lighting.OutdoorAmbient = Color3.fromRGB(170, 170, 170)

    part(root, "LobbyBase", Vector3.new(220, 4, 220), Vector3.new(0, -3, 0), Color3.fromRGB(105, 170, 90), Enum.Material.SmoothPlastic)
    buildBooth(root, "SELL", Vector3.new(-35, 1, -30), Color3.fromRGB(220, 55, 55))
    buildBooth(root, "ROD & BAIT SHOP", Vector3.new(35, 1, -30), Color3.fromRGB(45, 110, 220))
    part(root, "TradePlazaPortal", Vector3.new(12, 18, 3), Vector3.new(0, 7, 65), Color3.fromRGB(145, 70, 230), Enum.Material.Neon)

    buildBiome(root, "ShallowPier", Vector3.new(300, 0, 0), Color3.fromRGB(80, 190, 235), Color3.fromRGB(70, 220, 130))
    buildBiome(root, "FrostyLagoon", Vector3.new(600, 0, 0), Color3.fromRGB(45, 105, 190), Color3.fromRGB(180, 225, 255))
    buildBiome(root, "AncientAbyss", Vector3.new(900, 0, 0), Color3.fromRGB(75, 65, 155), Color3.fromRGB(170, 90, 255))
    return root
end

return MapBuilder
