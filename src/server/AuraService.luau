--!strict
-- Server-authoritative Aura ownership, shop purchases and equipped effects.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local AuraService = {}

local function applyEffect(player: Player)
	local data = DataService.Get(player)
	local character = player.Character
	if not data or not character then return end
	local old = character:FindFirstChild("EquippedAuraEffect")
	if old then old:Destroy() end
	local oldAttachment = character:FindFirstChild("AuraAttachment", true)
	if oldAttachment then oldAttachment:Destroy() end
	local aura = GameData.GetAura(data.Aura)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not aura or not root or not root:IsA("BasePart") then return end

	local folder = Instance.new("Folder")
	folder.Name = "EquippedAuraEffect"
	folder.Parent = character
	local attachment = Instance.new("Attachment")
	attachment.Name = "AuraAttachment"
	attachment.Position = Vector3.new(0, -0.4, 0)
	attachment.Parent = root
	local highlight = Instance.new("Highlight")
	highlight.Adornee = character
	highlight.FillColor = aura.Color
	highlight.FillTransparency = 0.9
	highlight.OutlineColor = aura.Color
	highlight.OutlineTransparency = 0.15
	highlight.Parent = folder
	local light = Instance.new("PointLight")
	light.Color = aura.Color
	light.Brightness = 0.6
	light.Range = 9
	light.Parent = attachment
	local particles = Instance.new("ParticleEmitter")
	particles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	particles.Color = ColorSequence.new(aura.Color)
	particles.LightEmission = 0.8
	particles.Rate = 8
	particles.Lifetime = NumberRange.new(0.8, 1.4)
	particles.Speed = NumberRange.new(0.5, 1.5)
	particles.SpreadAngle = Vector2.new(180, 180)
	particles.Size = NumberSequence.new(0.2, 0)
	particles.Parent = attachment

	player:SetAttribute("AuraLuckBonus", aura.Luck)
	player:SetAttribute("AuraReelSpeed", aura.ReelSpeed)
	player:SetAttribute("AuraXPBonus", aura.XPBonus)
	player:SetAttribute("AuraCashBonus", aura.CashBonus)
end

local function sendUpdate(player: Player, message: string?)
	local data = DataService.Get(player)
	if not data then return end
	Remotes.Get("AuraUpdate"):FireClient(player, {
		Equipped = data.Aura, Owned = data.OwnedAuras, Cash = data.Cash, Message = message,
	})
end

local function buyAura(player: Player, auraId: any)
	if type(auraId) ~= "string" then return end
	local data = DataService.Get(player)
	local aura = GameData.GetAura(auraId)
	if not data or not aura then
		sendUpdate(player, "Aura tidak ditemukan.")
		return
	end
	if type(data.OwnedAuras) ~= "table" then
		sendUpdate(player, "Data kepemilikan Aura tidak valid.")
		return
	end
	if data.OwnedAuras[auraId] == true then
		sendUpdate(player, "Aura ini sudah kamu miliki.")
		return
	end

	local price = math.max(0, math.floor(tonumber(aura.Price) or 0))
	local purchased = false
	local ok = DataService.Update(player, function(current)
		if type(current.OwnedAuras) ~= "table" then return end
		if current.Cash < price or current.OwnedAuras[auraId] == true then return end
		current.Cash -= price
		current.OwnedAuras[auraId] = true
		purchased = true
	end)

	if not ok then
		sendUpdate(player, "Pembelian gagal. Coba lagi.")
		return
	end
	if not purchased then
		local latest = DataService.Get(player)
		if latest and latest.OwnedAuras[auraId] == true then
			sendUpdate(player, "Aura ini sudah kamu miliki.")
		else
			sendUpdate(player, "Cash tidak cukup. Harga: $" .. tostring(price))
		end
		return
	end
	sendUpdate(player, aura.Name .. " berhasil dibeli!")
end

local function equipAura(player: Player, auraId: any)
	if type(auraId) ~= "string" then return end
	local data = DataService.Get(player)
	if not data then return end
	local aura = GameData.GetAura(auraId)
	if not aura then
		sendUpdate(player, "Aura tidak ditemukan.")
		return
	end
	if type(data.OwnedAuras) ~= "table" or data.OwnedAuras[auraId] ~= true then
		sendUpdate(player, "Kamu belum memiliki aura ini.")
		return
	end
	if not DataService.Update(player, function(current) current.Aura = auraId end) then
		sendUpdate(player, "Gagal mengganti aura.")
		return
	end
	applyEffect(player)
	sendUpdate(player, aura.Name .. " berhasil dipasang!")
end

local function setupPlayer(player: Player)
	player.CharacterAdded:Connect(function()
		task.wait(0.5)
		applyEffect(player)
	end)
	task.spawn(function()
		if DataService.WaitForData(player, 20) then
			if player.Character then applyEffect(player) end
			sendUpdate(player)
		end
	end)
end

function AuraService.Start()
	Remotes.Get("RequestEquipAura").OnServerEvent:Connect(equipAura)
	Remotes.Get("RequestBuyAura").OnServerEvent:Connect(buyAura)
	Remotes.Get("RequestAuraData").OnServerEvent:Connect(function(player) sendUpdate(player) end)
	Players.PlayerAdded:Connect(setupPlayer)
	for _, player in ipairs(Players:GetPlayers()) do setupPlayer(player) end
end

return AuraService
