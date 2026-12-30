--!strict
-- Server-authoritative Aura ownership, shop purchases, drops and equipped effects.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameData = require(Shared:WaitForChild("GameData"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local AuraService = {}
local rng = Random.new()
local DROP_CHANCE = 0.04
local RARITY_WEIGHTS = {
	Common = 50, Uncommon = 28, Rare = 14, Epic = 6,
	Legendary = 1.5, Mythic = 0.4, Secret = 0.1,
}
local RARITY_ORDER = {"Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret"}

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

local function awardAura(player: Player, auraId: string, source: string): boolean
	local data = DataService.Get(player)
	local aura = GameData.GetAura(auraId)
	if not data or not aura or data.OwnedAuras[auraId] == true then return false end
	local ok = DataService.Update(player, function(current)
		current.OwnedAuras[auraId] = true
	end)
	if ok then sendUpdate(player, aura.Name .. " berhasil didapatkan melalui " .. source .. "!") end
	return ok
end

local function buyAura(player: Player, auraId: any)
	if type(auraId) ~= "string" then return end
	local data = DataService.Get(player)
	local aura = GameData.GetAura(auraId)
	if not data or not aura then sendUpdate(player, "Aura tidak ditemukan.") return end
	if data.OwnedAuras[auraId] == true then sendUpdate(player, "Aura ini sudah kamu miliki.") return end
	local price = math.max(0, math.floor(tonumber(aura.Price) or 0))
	if data.Cash < price then
		sendUpdate(player, "Cash tidak cukup. Harga: $" .. tostring(price))
		return
	end
	local ok = DataService.Update(player, function(current)
		if current.Cash < price or current.OwnedAuras[auraId] == true then return end
		current.Cash -= price
		current.OwnedAuras[auraId] = true
	end)
	if not ok then sendUpdate(player, "Pembelian gagal. Coba lagi.") return end
	local updated = DataService.Get(player)
	if updated and updated.OwnedAuras[auraId] == true then
		sendUpdate(player, aura.Name .. " berhasil dibeli!")
	end
end

function AuraService.TryCatchDrop(player: Player, luck: number)
	local data = DataService.Get(player)
	if not data then return end
	local available = {}
	for _, aura in ipairs(GameData.Auras) do
		if data.OwnedAuras[aura.Id] ~= true then table.insert(available, aura) end
	end
	if #available == 0 then return end

	local adjustedChance = math.min(0.12, DROP_CHANCE + math.log(1 + math.max(1, luck)) * 0.005)
	if rng:NextNumber() > adjustedChance then return end

	local luckFactor = math.clamp(1 + math.log(1 + math.max(1, luck)) * 0.25, 1, 2.5)
	local totalWeight = 0
	local weighted = {}
	for _, aura in ipairs(available) do
		local order = table.find(RARITY_ORDER, aura.Rarity) or 1
		local weight = (RARITY_WEIGHTS[aura.Rarity] or 0.01) * (luckFactor ^ (order - 1))
		totalWeight += weight
		table.insert(weighted, {Aura = aura, Weight = weight})
	end
	local roll = rng:NextNumber(0, totalWeight)
	for _, entry in ipairs(weighted) do
		roll -= entry.Weight
		if roll <= 0 then
			awardAura(player, entry.Aura.Id, "hasil tangkapan")
			return
		end
	end
end

local function equipAura(player: Player, auraId: any)
	if type(auraId) ~= "string" then return end
	local data = DataService.Get(player)
	if not data then return end
	local aura = GameData.GetAura(auraId)
	if not aura then sendUpdate(player, "Aura tidak ditemukan.") return end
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
