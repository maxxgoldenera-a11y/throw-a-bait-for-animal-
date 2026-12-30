--!strict
local Utility = {}

function Utility.FindById<T>(list: {T}, id: string): T?
	for _, item in ipairs(list) do
		if (item :: any).Id == id then
			return item
		end
	end
	return nil
end

function Utility.Clamp(value: number, minimum: number, maximum: number): number
	return math.max(minimum, math.min(maximum, value))
end

function Utility.SafeNumber(value: any, fallback: number?): number
	local defaultValue = fallback or 0
	local numberValue = tonumber(value)
	if not numberValue or numberValue ~= numberValue then
		return defaultValue
	end
	if numberValue == math.huge or numberValue == -math.huge then
		return defaultValue
	end
	return numberValue
end

function Utility.FormatNumber(value: number): string
	local numberValue = math.max(0, value)
	if numberValue >= 1e12 then
		return string.format("%.2fT", numberValue / 1e12)
	elseif numberValue >= 1e9 then
		return string.format("%.2fB", numberValue / 1e9)
	elseif numberValue >= 1e6 then
		return string.format("%.2fM", numberValue / 1e6)
	elseif numberValue >= 1e3 then
		return string.format("%.2fK", numberValue / 1e3)
	end
	return tostring(math.floor(numberValue))
end

function Utility.FormatDuration(seconds: number): string
	local total = math.max(0, math.floor(seconds))
	local hours = math.floor(total / 3600)
	local minutes = math.floor((total % 3600) / 60)
	local remainingSeconds = total % 60

	if hours > 0 then
		return string.format("%02d:%02d:%02d", hours, minutes, remainingSeconds)
	end
	return string.format("%02d:%02d", minutes, remainingSeconds)
end

function Utility.DeepCopy<T>(value: T): T
	if type(value) ~= "table" then
		return value
	end

	local result = {}
	for key, child in pairs(value :: any) do
		(result :: any)[Utility.DeepCopy(key)] = Utility.DeepCopy(child)
	end
	return result :: any
end

function Utility.GetPlayerKey(userId: number): string
	return "Player_" .. tostring(userId)
end

function Utility.GetRandomElement<T>(list: {T}, randomObject: Random?): T?
	if #list == 0 then
		return nil
	end
	local rng = randomObject or Random.new()
	return list[rng:NextInteger(1, #list)]
end

function Utility.ShallowCopy<T>(source: {[string]: T}): {[string]: T}
	local result: {[string]: T} = {}
	for key, value in pairs(source) do
		result[key] = value
	end
	return result
end

return Utility
