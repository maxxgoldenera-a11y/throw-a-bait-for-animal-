--!strict
-- Server-authoritative purchase and equip flow for rods and bait.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local GameData = require(Shared:WaitForChild("GameData"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local DataService = require(script.Parent:WaitForChild("DataService"))

local RodBaitService = {}
local lastRequest: {[Player]: number} = {}

local function send(player: Player, message: string?)
	local data = DataService.Get(player)
	if not data then return end
	Remotes.Get("RodBaitUpdate"):FireClient(player, {
		OwnedRods = data.OwnedRods,
		OwnedBaits = data.OwnedBaits,
		Rod = data.Rod,
		Bait = data.Bait,
		Cash = data.Cash,
		Message = message or "",
	})
end

local function allowed(player: Player): boolean
	local now = os.clock()
	if now - (lastRequest[player] or 0) < 0.15 then return false end
	lastRequest[player] = now
	return true
end

local function purchase(player: Player, kind: string, id: any)
	if not allowed(player) then return end
	if type(id) ~= "string" or #id > 64 then return end
	local data = DataService.Get(player)
	if not data then return end

	local item = if kind == "Rod" then GameData.GetRod(id) else GameData.GetBait(id)
	local owned = if kind == "Rod" then data.OwnedRods else data.OwnedBaits
	if not item or type(owned) ~= "table" then
		send(player, "Item tidak ditemukan.")
		return
	end
	if owned[id] == true then
		send(player, "Item sudah dimiliki.")
		return
	end
	local price = math.max(0, math.floor(tonumber(item.Price) or 0))
	if (tonumber(data.Cash) or 0) < price then
		send(player, "Cash tidak cukup.")
		return
	end

	local purchased = false
	local ok = DataService.Update(player, function(current)
		local currentOwned = if kind == "Rod" then current.OwnedRods else current.OwnedBaits
		if type(currentOwned) ~= "table" or currentOwned[id] == true or (tonumber(current.Cash) or 0) < price then return end
		current.Cash -= price
		currentOwned[id] = true
		purchased = true
	end)
	if ok and purchased then
		send(player, "Pembelian berhasil.")
	else
		send(player, "Pembelian gagal. Periksa saldo atau status kepemilikan item.")
	end
end

local function equip(player: Player, kind: string, id: any)
	if not allowed(player) then return end
	if type(id) ~= "string" or #id > 64 then return end
	local data = DataService.Get(player)
	if not data then return end

	local item = if kind == "Rod" then GameData.GetRod(id) else GameData.GetBait(id)
	local owned = if kind == "Rod" then data.OwnedRods else data.OwnedBaits
	if not item or type(owned) ~= "table" or owned[id] ~= true then
		send(player, "Kamu belum memiliki item ini.")
		return
	end

	local ok = DataService.Update(player, function(current)
		if kind == "Rod" then current.Rod = id else current.Bait = id end
	end)
	if ok then send(player, item.Name .. " berhasil digunakan.") end
end

function RodBaitService.Start()
	Remotes.Get("RequestBuyRod").OnServerEvent:Connect(function(player, id) purchase(player, "Rod", id) end)
	Remotes.Get("RequestBuyBait").OnServerEvent:Connect(function(player, id) purchase(player, "Bait", id) end)
	Remotes.Get("RequestEquipRod").OnServerEvent:Connect(function(player, id) equip(player, "Rod", id) end)
	Remotes.Get("RequestEquipBait").OnServerEvent:Connect(function(player, id) equip(player, "Bait", id) end)
	Remotes.Get("RequestRodBaitData").OnServerEvent:Connect(function(player) send(player) end)
	Players.PlayerRemoving:Connect(function(player) lastRequest[player] = nil end)
	Players.PlayerAdded:Connect(function(player)
		task.spawn(function()
			if DataService.WaitForData(player, 25) then send(player) end
		end)
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(function()
			if DataService.WaitForData(player, 25) then send(player) end
		end)
	end
end

return RodBaitService
