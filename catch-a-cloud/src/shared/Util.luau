-- Gemeinsame Hilfsfunktionen für Server und Client

local Config = require(script.Parent:WaitForChild("Config"))

local Util = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx" }

function Util.format(n)
	n = tonumber(n) or 0
	if n < 0 then
		return "-" .. Util.format(-n)
	end
	if n < 1000 then
		if n < 10 and n ~= math.floor(n) then
			return string.format("%.1f", math.floor(n * 10) / 10)
		end
		return tostring(math.floor(n))
	end
	local i = 1
	while n >= 1000 and i < #SUFFIXES do
		n /= 1000
		i += 1
	end
	if n >= 100 then
		return string.format("%d%s", math.floor(n), SUFFIXES[i])
	elseif n >= 10 then
		return string.format("%.1f%s", math.floor(n * 10) / 10, SUFFIXES[i])
	end
	return string.format("%.2f%s", math.floor(n * 100) / 100, SUFFIXES[i])
end

function Util.formatTime(seconds)
	seconds = math.max(0, math.floor(seconds or 0))
	local h = seconds // 3600
	local m = (seconds % 3600) // 60
	local s = seconds % 60
	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, s)
	end
	return string.format("%d:%02d", m, s)
end

function Util.levelMult(level)
	return 1 + Config.Merge.BonusPerLevel * ((level or 1) - 1)
end

function Util.cloudIncome(entry)
	local def = Config.CloudById[entry.id]
	if not def then
		return 0
	end
	local mut = entry.mut and Config.Mutations[entry.mut]
	return def.income * (mut and mut.mult or 1) * Util.levelMult(entry.lvl)
end

function Util.cloudName(entry)
	local def = Config.CloudById[entry.id]
	local name = def and def.name or "???"
	local level = entry.lvl or 1
	if level > 1 then
		name ..= " " .. string.rep("★", level - 1)
	end
	return name
end

function Util.mutationLabel(entry)
	local mut = entry.mut and Config.Mutations[entry.mut]
	if not mut then
		return nil
	end
	return mut.emoji .. " " .. mut.name .. " ×" .. mut.mult
end

function Util.rarityOf(entry)
	local def = Config.CloudById[entry.id]
	return def and Config.RarityIndex[def.rarity] or Config.Rarities[1]
end

function Util.sameKind(a, b)
	return a.id == b.id and a.mut == b.mut and (a.lvl or 1) == (b.lvl or 1)
end

return Util
