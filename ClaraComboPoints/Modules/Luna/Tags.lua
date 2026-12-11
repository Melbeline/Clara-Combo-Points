-- Luna's texts ("tags"): Luna's own tag engine and tag list (oUF_TagsWithHeal), on WoW Forever's rules.
-- The game hides a unit's health from addons (and its power, name, class... in some places): a hidden value can
-- be shown in a text but never counted with, compared or cut. So every text here builds its numbers with the
-- game's own functions (UnitHealthPercent, UnitHealthMissing, AbbreviateNumbers, string.format, WrapString...),
-- reads dead, ghost and offline from their own tests, and leaves out what only arithmetic on health could say.
-- Gone with LibHealComm and LibTargeted: the before/after/HoT heal split and the "who targets it" counts.
local _, ClaraNS = ...
if not (type(ClaraNS) == "table" and ClaraNS.LunaRuns) then return end
local LUF = ClaraNS.LunaPrivate
local oUF = LUF.oUF
local Private = oUF.Private

local _PATTERN = '%[..-%]+'

local WrapString = C_StringUtil.WrapString
local TruncateWhenZero = C_StringUtil.TruncateWhenZero

-- a game text, or its English words when the game has none
local function G(name, fallback)
	local v = _G[name]
	if type(v) == "string" then return v end
	return fallback
end

-- a number, hidden by the game or not, as a whole number's text
local function N(v)
	if issecretvalue(v) then return string.format("%d", v) end
	if type(v) == "number" then return string.format("%d", v) end
	return v
end

-- the first letter of a word (a letter with an accent is more than one byte)
local function firstLetter(text)
	return text:match("^[%z\1-\127\194-\244][\128-\191]*") or ""
end

local function abbreviateName(text)
	return firstLetter(text) .. ". "
end

-- the first n letters of a name
local function utf8sub(text, n)
	local out, count = {}, 0
	for ch in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
		count = count + 1
		if count > n then break end
		out[count] = ch
	end
	return table.concat(out)
end

local percentCurve = CurveConstants and CurveConstants.ScaleTo100

local _ENV = {
	Hex = function(r, g, b)
		if(type(r) == 'table') then
			if(r.r) then
				r, g, b = r.r, r.g, r.b
			else
				r, g, b = unpack(r)
			end
		end
		if not r or type(r) == 'string' or issecretvalue(r) then
			return '|cffFFFFFF'
		end
		return format('|cff%02x%02x%02x', r * 255, g * 255, b * 255)
	end,
	G = G,
	N = N,
	utf8sub = utf8sub,
	WrapString = WrapString,
	TruncateWhenZero = TruncateWhenZero,
	afkStatus = {},
	feignDeath = (C_Spell.GetSpellName and C_Spell.GetSpellName(5384)) or "Feign Death",
	-- the game's percent of a unit's health, 0 to 100
	HealthPercent = function(unit)
		return string.format("%d", UnitHealthPercent(unit, true, percentCurve))
	end,
	PowerPercent = function(unit, powerType)
		return string.format("%d", UnitPowerPercent(unit, powerType, true, percentCurve))
	end,
	-- the missing health or power as "-1234", nothing when full
	MissingHealth = function(unit)
		return WrapString(TruncateWhenZero(UnitHealthMissing(unit)), "-")
	end,
	MissingPower = function(unit, powerType)
		return WrapString(TruncateWhenZero(UnitPowerMissing(unit, powerType)), "-")
	end,
	-- the heals on their way, all healers' or one's, as a number's text, nothing when none
	IncomingHeals = function(unit, healer)
		local heal = UnitGetIncomingHeals(unit, healer)
		if issecretvalue(heal) or heal then
			return TruncateWhenZero(heal)
		end
		return ""
	end,
	-- a unit whose real numbers the old game hid (an NPC that is not in the group): its health as a percent
	UnitHasHealthData = function(unit)
		local function yes(v) return not issecretvalue(v) and v end
		return not yes(UnitPlayerControlled(unit)) or unit == "player" or unit == "pet"
			or yes(UnitPlayerOrPetInParty(unit)) or yes(UnitPlayerOrPetInRaid(unit)) or false
	end,
	-- dead, feigning, ghost or offline: its word, else nil
	StatusWord = function(unit)
		if UnitIsGhost(unit) then
			return G("GHOST", "Ghost")
		elseif not UnitIsConnected(unit) then
			return G("FRIENDS_LIST_OFFLINE", "Offline")
		elseif UnitIsFeignDeath(unit) == true then
			return (C_Spell.GetSpellName and C_Spell.GetSpellName(5384)) or "Feign Death"
		elseif UnitIsDead(unit) then
			return G("DEAD", "Dead")
		end
	end,
	DruidForms = {
		[24858] = true, -- moonkin
		[1066] = true, -- aquatic
		[783] = true, -- travel
		[768] = true, -- cat
		[5487] = true, -- bear
		[9634] = true, -- dire bear
	},
	SpellName = function(id)
		return C_Spell.GetSpellName and C_Spell.GetSpellName(id)
	end,
	formatTime = function(seconds)
		if seconds >= 3600 then
			return string.format("%dh", seconds / 3600)
		elseif seconds >= 60 then
			return string.format("%dm", seconds / 60)
		end
		return string.format("%ds", seconds)
	end,
	abbrevCache = setmetatable({}, {
		__index = function(tbl, val)
			local short = string.gsub(val, "([^%s]+) ", abbreviateName)
			rawset(tbl, val, short)
			return short
	end}),
	RARE = G("ITEM_QUALITY3_DESC", "Rare"),
	GHOST = G("GHOST", "Ghost"),
	LUF = LUF,
}
local _PROXY = setmetatable(_ENV, {__index = _G})

-- Luna's tags. Same names and texts as Luna's own; where the game hides a number, the game's own functions make
-- the text. The ones the game leaves no way to make are gone: the heals before/after one's own and over time,
-- the counts of who targets a unit, the PvP rank number, the civilian mark and the pet's experience.
local tagStrings = {
	["afk"] = [[function(unit)
		local afk = UnitIsAFK(unit)
		if not issecretvalue(afk) and afk then return AFK end
	end]],
	["nameafk"] = [[function(unit)
		local afk = UnitIsAFK(unit)
		if not issecretvalue(afk) and afk then return AFK end
		return UnitName(unit)
	end]],
	["afktime"] = [[function(unit)
		if( not UnitIsConnected(unit) ) then return end
		local afk, dnd = UnitIsAFK(unit), UnitIsDND(unit)
		if issecretvalue(afk) or issecretvalue(dnd) then return end
		local status = afk and AFK..":%s" or dnd and DND..":%s"
		if( status ) then
			afkStatus[unit] = afkStatus[unit] or GetTime()
			return string.format(status, formatTime(GetTime() - afkStatus[unit]))
		end
		afkStatus[unit] = nil
	end]],
	["grpnum"] = [[function(unit)
		return strmatch(unit, "(%d+)") or 0
	end]],
	["happiness"] = [[function(unit)
		if unit ~= "pet" or select(2,UnitClass("player")) ~= "HUNTER" then
			return
		end
		local happiness = C_PetInfo.GetPetHappiness()
		if happiness == 1 then
			return PET_HAPPINESS1
		elseif happiness == 2 then
			return PET_HAPPINESS2
		elseif happiness == 3 then
			return PET_HAPPINESS3
		end
	end]],
	["combat"] = [[function(unit)
		if UnitAffectingCombat(unit) then
			return "("..COMBAT..")"
		end
	end]],
	["combatcolor"] = [[function(unit)
		if UnitAffectingCombat(unit) then
			return Hex(1,0,0)
		end
	end]],
	["range"] = [[function(unit)
		if unit == "player" then
			return "0"
		end
		local dist = LUF.MeasureDistance and LUF.MeasureDistance(unit)
		if dist == 10 then
			return "0-10"
		elseif dist == 30 then
			return "10-30"
		elseif dist == 40 then
			return "30-40"
		elseif dist then
			return "~"
		end
	end]],
	["race"] = [[function(unit)
		return UnitRace(unit)
	end]],
	["rank"] = [[function(unit)
		local pvpname = UnitPVPName(unit)
		local name = UnitName(unit)
		if issecretvalue(pvpname) or issecretvalue(name) then return end
		if name and pvpname and name ~= pvpname then
			local rank = string.gsub(pvpname, " ?" .. name:gsub("%p", "%%%0") .. " ?", "")
			if rank ~= "" then return rank end
		end
	end]],
	["creature"] = [[function(unit)
		return UnitCreatureFamily(unit)
	end]],
	["faction"] = [[function(unit)
		local _,faction = UnitFactionGroup(unit)
		return faction
	end]],
	["sex"] = [[function(unit)
		local sex = UnitSex(unit)
		if issecretvalue(sex) or sex == 1 then
			return
		elseif sex == 2 then
			return MALE
		else
			return FEMALE
		end
	end]],
	["nocolor"] = [[function(unit) return "|r" end]],
	["druidform"] = [[function(unit)
		local _,class = UnitClass(unit)
		if issecretvalue(class) or class ~= "DRUID" then return end
		if unit == "player" then
			for id in next, DruidForms do
				if C_UnitAuras.GetPlayerAuraBySpellID(id) then
					return SpellName(id)
				end
			end
		end
		local powerType = UnitPowerType(unit)
		if issecretvalue(powerType) then return end
		if powerType == 1 then
			return SpellName(5487)
		elseif powerType == 3 then
			return SpellName(768)
		end
	end]],
	["guild"] = [[function(unit) return GetGuildInfo(unit) or "" end]],
	["guildrank"] = [[function(unit)
		return select(2,GetGuildInfo(unit)) or ""
	end]],
	["incheal"] = [[function(unit) return IncomingHeals(unit) end]],
	["directheal"] = [[function(unit) return IncomingHeals(unit) end]],
	["incownheal"] = [[function(unit) return IncomingHeals(unit, "player") end]],
	["buffcount"] = [[function(unit)
		local ids = C_UnitAuras.GetUnitAuraInstanceIDs(unit, "HELPFUL")
		return ids and #ids or 0
	end]],
	["pvp"] = [[function(unit)
		local pvp = UnitIsPVP(unit)
		if not issecretvalue(pvp) and pvp then return PVP end
		return ""
	end]],
	["smarthealth"] = [[function(unit)
		local status = StatusWord(unit)
		if status then return status end
		if not UnitHasHealthData(unit) then
			return HealthPercent(unit).."%"
		end
		return string.format("%s/%s", N(UnitHealth(unit)), N(UnitHealthMax(unit)))
	end]],
	["smarthealthp"] = [[function(unit)
		local status = StatusWord(unit)
		if status then return status end
		if not UnitHasHealthData(unit) then
			return HealthPercent(unit).."%"
		end
		return string.format("%s/%s %s%%", N(UnitHealth(unit)), N(UnitHealthMax(unit)), HealthPercent(unit))
	end]],
	["ssmarthealth"] = [[function(unit)
		local status = StatusWord(unit)
		if status then return status end
		if not UnitHasHealthData(unit) then
			return HealthPercent(unit).."%"
		end
		return string.format("%s/%s", AbbreviateNumbers(UnitHealth(unit)), AbbreviateNumbers(UnitHealthMax(unit)))
	end]],
	["ssmarthealthp"] = [[function(unit)
		local status = StatusWord(unit)
		if status then return status end
		if not UnitHasHealthData(unit) then
			return HealthPercent(unit).."%"
		end
		return string.format("%s/%s %s%%", AbbreviateNumbers(UnitHealth(unit)), AbbreviateNumbers(UnitHealthMax(unit)), HealthPercent(unit))
	end]],
	-- (the health, then the heals on their way in green)
	["healhp"] = [[function(unit)
		return string.format("%s%s", N(UnitHealth(unit)), WrapString(IncomingHeals(unit), "|cff00ff00+", "|r"))
	end]],
	["hp"] = [[function(unit)
		return N(UnitHealth(unit))
	end]],
	["shp"] = [[function(unit)
		return AbbreviateNumbers(UnitHealth(unit))
	end]],
	["sshp"] = [[function(unit)
		local status = StatusWord(unit)
		if status then return status end
		return AbbreviateNumbers(UnitHealth(unit))
	end]],
	["maxhp"] = [[function(unit)
		return N(UnitHealthMax(unit))
	end]],
	["smaxhp"] = [[function(unit)
		return AbbreviateNumbers(UnitHealthMax(unit))
	end]],
	["missinghp"] = [[function(unit)
		return MissingHealth(unit)
	end]],
	-- (the missing health, then the heals on their way in green)
	["healmishp"] = [[function(unit)
		return string.format("%s%s", MissingHealth(unit), WrapString(IncomingHeals(unit), " |cff00ff00+", "|r"))
	end]],
	["perhp"] = [[function(unit)
		return HealthPercent(unit)
	end]],
	["perstatus"] = [[function(unit)
		local status = StatusWord(unit)
		if status then return status end
		return HealthPercent(unit).."%"
	end]],
	["pp"] = [[function(unit) return N(UnitPower(unit)) end]],
	["spp"] = [[function(unit)
		return AbbreviateNumbers(UnitPower(unit))
	end]],
	["maxpp"] = [[function(unit) return N(UnitPowerMax(unit)) end]],
	["smaxpp"] = [[function(unit)
		return AbbreviateNumbers(UnitPowerMax(unit))
	end]],
	["missingpp"] = [[function(unit)
		return MissingPower(unit)
	end]],
	["perpp"] = [[function(unit)
		return PowerPercent(unit)
	end]],
	["druid:pp"] = [[function(unit)
		if unit == "player" then
			return N(UnitPower(unit, Enum.PowerType.Mana))
		end
	end]],
	["druid:maxpp"] = [[function(unit)
		if unit == "player" then
			return N(UnitPowerMax(unit, Enum.PowerType.Mana))
		end
	end]],
	["druid:missingpp"] = [[function(unit)
		if unit == "player" then
			return MissingPower(unit, Enum.PowerType.Mana)
		end
	end]],
	["druid:perpp"] = [[function(unit)
		if unit == "player" then
			return PowerPercent(unit, Enum.PowerType.Mana)
		end
	end]],
	["level"] = [[function(unit)
		local level = UnitLevel(unit)
		if issecretvalue(level) then return N(level) end
		if level <= 0 then
			return "??"
		else
			return level
		end
	end]],
	["smartlevel"] = [[function(unit)
		local level = UnitLevel(unit)
		if issecretvalue(level) then return N(level) end
		if level <= 0 then
			if UnitClassification(unit) == "worldboss" then
				return "??"
			else
				return (UnitLevel("player")+10).."+"
			end
		else
			return level
		end
	end]],
	["levelcolor"] = [[function(unit)
		local level = UnitLevel(unit)
		if issecretvalue(level) then return end
		if level <= 0 then
			level = 99
		end
		return Hex(GetQuestDifficultyColor(level))
	end]],
	["name"] = [[function(unit) return UnitName(unit) or "" end]],
	["shortname"] = [[function(unit, realunit, var)
		local length = tonumber(var) or 3
		local name = UnitName(unit)
		if issecretvalue(name) then return name end
		return name and utf8sub(name, math.max(math.min(length, 12), 1)) or ""
	end]],
	["ignore"] = [[function(unit)
		if not UnitIsPlayer(unit) then
			return
		end
		local name = UnitName(unit)
		if issecretvalue(name) or not name then return end
		for i=1, C_FriendList.GetNumIgnores() do
			if name == C_FriendList.GetIgnoreName(i) then
				return IGNORED
			end
		end
	end]],
	["abbrev:name"] = [[function(unit)
		local name = UnitName(unit)
		if issecretvalue(name) then return name end
		if not name then
			return
		end
		return string.len(name) > 10 and abbrevCache[name] or name
	end]],
	["server"] = [[function(unit)
		local _,server = UnitName(unit)
		if issecretvalue(server) then return server end
		if server and server ~= "" then return server end
		return GetRealmName()
	end]],
	["status"] = [[function(unit)
		return StatusWord(unit)
	end]],
	["cpoints"] = [[function(unit)
		return N(GetComboPoints("player", "target"))
	end]],
	["rare"] = [[function(unit)
		local classif = UnitClassification(unit)
		if classif == "rare" or classif == "rareelite" then
			return RARE
		end
	end]],
	["elite"] = [[function(unit)
		local classif = UnitClassification(unit)
		if classif == "elite" or classif == "rareelite" then
			return ELITE
		end
	end]],
	["classification"] = [[function(unit)
		local classif = UnitClassification(unit)
		if classif == "rare" then
			return RARE
		elseif classif == "elite" then
			return ELITE
		elseif classif == "rareelite" then
			return RARE.." "..ELITE
		elseif classif == "worldboss" then
			return BOSS
		end
	end]],
	["shortclassification"] = [[function(unit)
		local classif = UnitClassification(unit)
		if classif == "rare" then
			return "R"
		elseif classif == "elite" then
			return "E"
		elseif classif == "rareelite" then
			return "RE"
		elseif classif == "worldboss" then
			return "BOSS"
		end
	end]],
	["group"] = [[function(unit)
		if IsInRaid() then
			local index = tonumber(strmatch(unit, "^raid(%d+)$"))
			if index then
				return select(3, GetRaidRosterInfo(index))
			end
			for i=1, GetNumGroupMembers() do
				local same = UnitIsUnit(unit, "raid"..i)
				if not issecretvalue(same) and same then
					return select(3, GetRaidRosterInfo(i))
				end
			end
		elseif IsInGroup() and (unit == "player" or strmatch(unit, "^party%d$")) then
			return 1
		end
	end]],
	["threat"] = [[function(unit)
		local status, scaledPercentage
		if UnitCanAssist("player", unit) then
			status, scaledPercentage = select(2, UnitDetailedThreatSituation(unit, "target"))
		else
			status, scaledPercentage = select(2, UnitDetailedThreatSituation("player", unit))
		end
		if issecretvalue(status) or issecretvalue(scaledPercentage) then
			return
		end
		if status and scaledPercentage then
			return ceil(scaledPercentage).."%"
		end
	end]],
	["aggrocolor"] = [[function(unit)
		local threat = UnitThreatSituation(unit)
		if not issecretvalue(threat) and (threat or 0) > 1 then
			return Hex(1,0,0)
		end
	end]],
	["classcolor"] = [[function(unit)
		if not UnitIsPlayer(unit) then
			return Hex(1,1,1)
		end
		local _,class = UnitClass(unit)
		if issecretvalue(class) then
			local color = C_ClassColor.GetClassColor(class)
			return color and WrapString(C_ColorUtil.GenerateTextColorCode(color), "|c") or Hex(1,1,1)
		elseif class and _COLORS.class[class] then
			return Hex(_COLORS.class[class])
		else
			return Hex(1,1,1)
		end
	end]],
	["class"] = [[function(unit) return UnitClass(unit) or "" end]],
	["smartclass"] = [[function(unit)
		if UnitIsPlayer(unit) then
			return UnitClass(unit) or ""
		else
			return UnitCreatureType(unit) or ""
		end
	end]],
	["reactcolor"] = [[function(unit)
		local reaction = UnitReaction("player",unit)
		if issecretvalue(reaction) or not reaction then
			return
		elseif reaction == 4 then
			return Hex(LUF.db.profile.colors["neutral"])
		elseif reaction < 4 then
			return Hex(LUF.db.profile.colors["hostile"])
		else
			return Hex(LUF.db.profile.colors["friendly"])
		end
	end]],
	["pvpcolor"] = [[function(unit)
		if UnitIsPlayer(unit) then
			local pvp = UnitIsPVP(unit)
			if not issecretvalue(pvp) and pvp then
				if UnitIsEnemy("player",unit) then
					return Hex(1,0,0)
				else
					return Hex(0,1,0)
				end
			end
		end
		return Hex(1,1,1)
	end]],
	-- (dead, ghost or offline, else the missing health and the heals on their way in green)
	["smart:healmishp"] = [[function(unit)
		local status = StatusWord(unit)
		if status then return status end
		return string.format("%s%s", MissingHealth(unit), WrapString(IncomingHeals(unit), " |cff00ff00+", "|r"))
	end]],
	["smartrace"] = [[function(unit)
		if UnitIsPlayer(unit) then
			return UnitRace(unit) or ""
		else
			return UnitCreatureType(unit) or ""
		end
	end]],
	["loyalty"] = [[function(unit)
		if unit ~= "pet" then return end
		return C_PetInfo.GetPetLoyalty()
	end]],
	-- (dead, ghost or offline; an enemy's health; else the missing health and the heals on their way in green)
	["healerhealth"] = [[function(unit)
		local status = StatusWord(unit)
		if status then return status end
		if UnitIsEnemy("player", unit) then
			return string.format("%s/%s", N(UnitHealth(unit)), N(UnitHealthMax(unit)))
		end
		return string.format("%s%s", MissingHealth(unit), WrapString(IncomingHeals(unit), " |cff00ff00+", "|r"))
	end]],
	-- (the same after the name: the game does not let a text tell a full health from a missing one)
	["namehealerhealth"] = [[function(unit)
		local status = StatusWord(unit)
		if status then return status end
		if UnitIsEnemy("player", unit) then
			return string.format("%s/%s", N(UnitHealth(unit)), N(UnitHealthMax(unit)))
		end
		return string.format("%s%s%s", UnitName(unit) or "", WrapString(MissingHealth(unit), " "), WrapString(IncomingHeals(unit), " |cff00ff00+", "|r"))
	end]],
	-- (the health colour of the health bar's own red-yellow-green gradient)
	["healthcolor"] = [[function(unit)
		local colors = LUF.db.profile.colors
		local curve = LUF.HealthTextCurve
		if not curve then
			curve = C_CurveUtil.CreateColorCurve()
			curve:AddPoint(0, CreateColor(colors.red.r, colors.red.g, colors.red.b))
			curve:AddPoint(0.5, CreateColor(colors.yellow.r, colors.yellow.g, colors.yellow.b))
			curve:AddPoint(1, CreateColor(colors.green.r, colors.green.g, colors.green.b))
			LUF.HealthTextCurve = curve
		end
		return WrapString(C_ColorUtil.GenerateTextColorCode(UnitHealthPercent(unit, true, curve)), "|c")
	end]],
	["color"] = [[function(unit, realunit, color)
		if color and strlen(color) == 6 then
			return ("|cff"..strlower(color))
		else
			return "#invalidTag#"
		end
	end]],
	["br"] = [[function(unit) return "\n" end]],
	["castname"] = [[function(unit)
		local name = UnitCastingInfo(unit)
		if issecretvalue(name) or name then return name end
		return UnitChannelInfo(unit)
	end]],
	["casttime"] = [[function(unit)
		local name, _, _, startTime, endTime = UnitCastingInfo(unit)
		local channel
		if not issecretvalue(name) and not name then
			name, _, _, startTime, endTime = UnitChannelInfo(unit)
			channel = true
		end
		if issecretvalue(name) or issecretvalue(endTime) or not name or not endTime then
			return
		end
		local retTime = (endTime / 1000) - GetTime()
		return string.format("%.1f", math.max(retTime, 0))
	end]],
	["xp"] = [[function(unit)
		if unit ~= "player" then return end
		local rested = GetXPExhaustion()
		return UnitXP("player").."/"..UnitXPMax("player")..(rested and (" (+"..rested..")") or "")
	end]],
	["percxp"] = [[function(unit)
		if unit ~= "player" then return end
		local max = UnitXPMax("player")
		if not max or max == 0 then return end
		return math.floor(UnitXP("player")/max*10000)/100 .. "%"
	end]],
	["rep"] = [[function(unit)
		local data = C_Reputation.GetWatchedFactionData()
		if data and data.name and data.name ~= "" then
			local min, max = data.currentReactionThreshold or 0, data.nextReactionThreshold or 0
			return (data.currentStanding - min).."/"..(max - min).." "..data.name
		end
	end]],
}

local tags = setmetatable(
	{},
	{
		__index = function(self, key)
			local tagString = tagStrings[key]
			if(tagString) then
				self[key] = tagString
				tagStrings[key] = nil
			end
			return rawget(self, key)
		end,
		__newindex = function(self, key, val)
			if(type(val) == 'string') then
				local func, err = loadstring('return ' .. val)
				if(func) then
					val = func()
				else
					error(err, 3)
				end
			end
			assert(type(val) == 'function', 'Tag function must be a function or a string that evaluates to a function.')
			if(getfenv(val) == _G) then
				pcall(setfenv, val, _PROXY)
			end
			rawset(self, key, val)
		end,
	}
)

_ENV._TAGS = tags

local vars = setmetatable({}, {
	__newindex = function(self, key, val)
		if(type(val) == 'string') then
			local func = loadstring('return ' .. val)
			if(func) then
				val = func() or val
			end
		end
		rawset(self, key, val)
	end,
})

_ENV._VARS = vars

local tagEvents = {
	["afk"]                 = "PLAYER_FLAGS_CHANGED",
	["nameafk"]             = "PLAYER_FLAGS_CHANGED UNIT_NAME_UPDATE",
	["happiness"]           = "UNIT_HAPPINESS UNIT_PET",
	["combat"]              = "UNIT_COMBAT UNIT_FLAGS PLAYER_REGEN_DISABLED PLAYER_REGEN_ENABLED",
	["combatcolor"]         = "UNIT_COMBAT UNIT_FLAGS PLAYER_REGEN_DISABLED PLAYER_REGEN_ENABLED",
	["race"]                = "UNIT_NAME_UPDATE",
	["rank"]                = "UNIT_NAME_UPDATE PLAYER_PVP_RANK_CHANGED",
	["creature"]            = "UNIT_CLASSIFICATION_CHANGED",
	["faction"]             = "UNIT_FACTION",
	["sex"]                 = "UNIT_NAME_UPDATE",
	["nocolor"]             = "PLAYER_LOGIN", -- (nothing to follow: no timer either)
	["druidform"]           = "UNIT_AURA UNIT_DISPLAYPOWER",
	["guild"]               = "UNIT_NAME_UPDATE",
	["guildrank"]           = "UNIT_NAME_UPDATE",
	["incheal"]             = "UNIT_HEAL_PREDICTION",
	["directheal"]          = "UNIT_HEAL_PREDICTION",
	["incownheal"]          = "UNIT_HEAL_PREDICTION",
	["buffcount"]           = "UNIT_AURA",
	["pvp"]                 = "PLAYER_FLAGS_CHANGED UNIT_FACTION",
	["smarthealth"]         = "UNIT_HEALTH UNIT_MAXHEALTH UNIT_CONNECTION",
	["smarthealthp"]        = "UNIT_HEALTH UNIT_MAXHEALTH UNIT_CONNECTION",
	["ssmarthealth"]        = "UNIT_HEALTH UNIT_MAXHEALTH UNIT_CONNECTION",
	["ssmarthealthp"]       = "UNIT_HEALTH UNIT_MAXHEALTH UNIT_CONNECTION",
	["healhp"]              = "UNIT_HEALTH UNIT_HEAL_PREDICTION",
	["hp"]                  = "UNIT_HEALTH",
	["shp"]                 = "UNIT_HEALTH",
	["sshp"]                = "UNIT_HEALTH UNIT_CONNECTION",
	["maxhp"]               = "UNIT_MAXHEALTH",
	["smaxhp"]              = "UNIT_MAXHEALTH",
	["missinghp"]           = "UNIT_HEALTH UNIT_MAXHEALTH",
	["healmishp"]           = "UNIT_HEALTH UNIT_MAXHEALTH UNIT_HEAL_PREDICTION",
	["perhp"]               = "UNIT_HEALTH UNIT_MAXHEALTH",
	["perstatus"]           = "UNIT_HEALTH UNIT_MAXHEALTH UNIT_CONNECTION",
	["pp"]                  = "UNIT_POWER_FREQUENT UNIT_DISPLAYPOWER",
	["spp"]                 = "UNIT_POWER_FREQUENT UNIT_DISPLAYPOWER",
	["maxpp"]               = "UNIT_MAXPOWER UNIT_DISPLAYPOWER",
	["smaxpp"]              = "UNIT_MAXPOWER UNIT_DISPLAYPOWER",
	["missingpp"]           = "UNIT_POWER_FREQUENT UNIT_MAXPOWER UNIT_DISPLAYPOWER",
	["perpp"]               = "UNIT_POWER_FREQUENT UNIT_MAXPOWER UNIT_DISPLAYPOWER",
	["druid:pp"]            = "UNIT_POWER_FREQUENT UNIT_DISPLAYPOWER",
	["druid:maxpp"]         = "UNIT_POWER_FREQUENT UNIT_MAXPOWER UNIT_DISPLAYPOWER",
	["druid:missingpp"]     = "UNIT_POWER_FREQUENT UNIT_MAXPOWER UNIT_DISPLAYPOWER",
	["druid:perpp"]         = "UNIT_POWER_FREQUENT UNIT_MAXPOWER UNIT_DISPLAYPOWER",
	["level"]               = "UNIT_LEVEL UNIT_FACTION PLAYER_LEVEL_UP",
	["smartlevel"]          = "UNIT_LEVEL UNIT_FACTION PLAYER_LEVEL_UP UNIT_CLASSIFICATION_CHANGED",
	["levelcolor"]          = "UNIT_LEVEL UNIT_FACTION PLAYER_LEVEL_UP",
	["name"]                = "UNIT_NAME_UPDATE",
	["shortname"]           = "UNIT_NAME_UPDATE",
	["ignore"]              = "IGNORELIST_UPDATE",
	["abbrev:name"]         = "UNIT_NAME_UPDATE",
	["server"]              = "UNIT_NAME_UPDATE",
	["status"]              = "UNIT_HEALTH UNIT_CONNECTION UNIT_FLAGS",
	["cpoints"]             = "UNIT_POWER_FREQUENT PLAYER_TARGET_CHANGED",
	["rare"]                = "UNIT_CLASSIFICATION_CHANGED",
	["elite"]               = "UNIT_CLASSIFICATION_CHANGED",
	["classification"]      = "UNIT_CLASSIFICATION_CHANGED",
	["shortclassification"] = "UNIT_CLASSIFICATION_CHANGED",
	["group"]               = "GROUP_ROSTER_UPDATE",
	["grpnum"]              = "GROUP_ROSTER_UPDATE",
	["threat"]              = "UNIT_THREAT_SITUATION_UPDATE UNIT_THREAT_LIST_UPDATE",
	["aggrocolor"]          = "UNIT_THREAT_SITUATION_UPDATE UNIT_THREAT_LIST_UPDATE",
	["classcolor"]          = "UNIT_NAME_UPDATE",
	["class"]               = "UNIT_NAME_UPDATE",
	["smartclass"]          = "UNIT_NAME_UPDATE UNIT_CLASSIFICATION_CHANGED",
	["reactcolor"]          = "UNIT_FACTION",
	["pvpcolor"]            = "PLAYER_FLAGS_CHANGED UNIT_FACTION",
	["smart:healmishp"]     = "UNIT_HEALTH UNIT_MAXHEALTH UNIT_CONNECTION UNIT_HEAL_PREDICTION",
	["smartrace"]           = "UNIT_NAME_UPDATE",
	["loyalty"]             = "UNIT_PET UNIT_PET_TRAINING_POINTS",
	["healerhealth"]        = "UNIT_CONNECTION UNIT_HEALTH UNIT_MAXHEALTH UNIT_HEAL_PREDICTION UNIT_FLAGS",
	["namehealerhealth"]    = "UNIT_CONNECTION UNIT_NAME_UPDATE UNIT_HEALTH UNIT_MAXHEALTH UNIT_HEAL_PREDICTION UNIT_FLAGS",
	["healthcolor"]         = "UNIT_HEALTH UNIT_MAXHEALTH",
	["color"]               = "PLAYER_LOGIN", -- (nothing to follow)
	["br"]                  = "PLAYER_LOGIN", -- (nothing to follow)
	["castname"]            = "UNIT_SPELLCAST_START UNIT_SPELLCAST_CHANNEL_START UNIT_SPELLCAST_STOP UNIT_SPELLCAST_CHANNEL_STOP",
	["xp"]                  = "PLAYER_XP_UPDATE UPDATE_EXHAUSTION",
	["percxp"]              = "PLAYER_XP_UPDATE",
	["rep"]                 = "UPDATE_FACTION",
}

local unitlessEvents = {
	GROUP_ROSTER_UPDATE = true,
	PARTY_LEADER_CHANGED = true,
	PLAYER_LEVEL_UP = true,
	PLAYER_TARGET_CHANGED = true,
	PLAYER_UPDATE_RESTING = true,
	PLAYER_LOGIN = true,
	UPDATE_FACTION = true,
	IGNORELIST_UPDATE = true,
	PLAYER_REGEN_DISABLED = true,
	PLAYER_REGEN_ENABLED = true,
	PLAYER_XP_UPDATE = true,
	UPDATE_EXHAUSTION = true,
	PLAYER_PVP_RANK_CHANGED = true,
}

local events = {}
local function TagEventHandler(self, event, unit)
	local strings = events[event]
	if(strings) then
		for _, fs in next, strings do
			if(fs:IsVisible() and (unitlessEvents[event] or fs.parent.unit == unit or (fs.extraUnits and fs.extraUnits[unit]))) then
				fs:UpdateTag()
			end
		end
	end
end

local eventFrame = CreateFrame('Frame')
eventFrame:SetScript('OnEvent', TagEventHandler)

local onUpdates = {}
local eventlessUnits = {}

local function createOnUpdate(timer)
	if(not onUpdates[timer]) then
		local total = timer
		local frame = CreateFrame('Frame')
		local strings = eventlessUnits[timer]

		frame:SetScript('OnUpdate', function(self, elapsed)
			if(total >= timer) then
				for _, fs in next, strings do
					if(fs:IsVisible() and UnitExists(fs.parent.unit)) then
						fs:UpdateTag()
					end
				end

				total = 0
			end

			total = total + elapsed
		end)

		onUpdates[timer] = frame
	end
end

local function Update(self)
	if(self.__tags) then
		for fs in next, self.__tags do
			fs:UpdateTag()
		end
	end
end

local onEnter = function(self) for fs in next, self.__mousetags do fs:SetAlpha(1) end end
local onLeave = function(self) for fs in next, self.__mousetags do fs:SetAlpha(0) end end

-- (the tags with no event to follow: read again every so often)
local onUpdateDelay = {
	["afktime"] = 0.5,
	["range"] = 0.5,
	["casttime"] = 0.1,
}

local escapeSequences = {
	["||c"] = "|c",
	["||r"] = "|r",
	["||T"] = "|T",
	["||t"] = "|t",
}

local tagPool = {}
local funcPool = {}
local tmp = {}

local function getTagName(tag)
	local tagStart = tag:match('>+()') or 2
	local tagEnd = (tag:match('.-()<') or -1) - 1

	return tag:sub(tagStart, tagEnd), tagStart, tagEnd
end

-- a tag's text with its own words before and after it; nothing at all when the tag has nothing to say (a text
-- the game hides goes through the game's own WrapString, as joining it by hand is not allowed)
local function join(str, prefix, suffix)
	if issecretvalue(str) then
		return WrapString(str, prefix, suffix)
	end
	if str == nil or str == "" or str == false then return nil end
	return (prefix or "") .. str .. (suffix or "")
end

local function getTagFunc(tagstr)
	local func = tagPool[tagstr]
	if(not func) then
		local format, numTags = tagstr:gsub('%%', '%%%%'):gsub(_PATTERN, '%%s')
		local args = {}

		for bracket in tagstr:gmatch(_PATTERN) do
			local tagFunc = funcPool[bracket] or tags[bracket:sub(2, -2)]
			if(not tagFunc) then
				local tagName, tagStart, tagEnd = getTagName(bracket)

				local tag = tags[tagName]
				local var
				if not tag then
					tagName, var = strmatch(tagName, "^(%a*):(.*)$")
					tag = tagName and tags[tagName]
				end
				if(tag) then
					tagStart = tagStart - 2
					tagEnd = tagEnd + 2
					local prefix = tagStart ~= 0 and bracket:sub(2, tagStart) or nil
					local suffix = tagEnd ~= 0 and bracket:sub(tagEnd, -2) or nil
					tagFunc = function(unit, realUnit)
						return join(tag(unit, realUnit, var), prefix, suffix)
					end
					funcPool[bracket] = tagFunc
				end
			end

			if(tagFunc) then
				tinsert(args, tagFunc)
			else
				numTags = -1
				func = function(self)
					return self:SetText(bracket)
				end
			end
		end

		if numTags ~= -1 then
			func = function(self)
				local parent = self.parent
				local unit = parent.unit
				local customArgs = parent.__customargs
				local realUnit = self.overrideUnit and parent.realUnit

				_ENV._COLORS = parent.colors
				_ENV._FRAME = parent
				for i, fnc in next, args do
					local v = fnc(unit, realUnit, customArgs[self])
					if not issecretvalue(v) and v == nil then v = '' end
					tmp[i] = v
				end

				return self:SetFormattedText(format, unpack(tmp, 1, numTags))
			end
		end

		if numTags ~= -1 then
			tagPool[tagstr] = func
		end
	end

	return func
end

local function registerEvent(fontstr, event)
	if(not events[event]) then events[event] = {} end

	eventFrame:RegisterEvent(event)
	tinsert(events[event], fontstr)
end

local function registerEvents(fontstr, tagstr)
	for tag in tagstr:gmatch(_PATTERN) do
		tag = getTagName(tag)
		local tagevents = tagEvents[tag] or tagEvents[strmatch(tag, "^(%a*):") or ""]
		if(tagevents) then
			for event in tagevents:gmatch('%S+') do
				registerEvent(fontstr, event)
			end
		end
	end
end

local function unregisterEvents(fontstr)
	for event, data in next, events do
		for i = #data, 1, -1 do
			if(data[i] == fontstr) then
				tremove(data, i)
			end
		end
		if #data == 0 then
			eventFrame:UnregisterEvent(event)
		end
	end
end

local taggedFS = {}

--[[ Tags: frame:Tag(fs, tagstr, ...)
Used to register a tag on a unit frame.

* self   - the unit frame on which to register the tag
* fs     - the font string to display the tag (FontString)
* tagstr - the tag string (string)
* ...    - additional optional unitID(s) the tag should update for
--]]
local function Tag(self, fs, tagstr, ...)
	if(not fs or not tagstr) then return end

	if(not self.__tags) then
		self.__tags = {}
		self.__mousetags = {}
		self.__customargs = {}
		Private.insertObjectElementUpdateFunc(self, Update)
	elseif(self.__tags[fs]) then
		self:Untag(fs)
	end

	for escapeSequence, replacement in next, escapeSequences do
		while tagstr:find(escapeSequence) do
			tagstr = tagstr:gsub(escapeSequence, replacement)
		end
	end

	local customArgs = tagstr:match('{(.-)}%]')
	if customArgs then
		self.__customargs[fs] = customArgs
		tagstr = tagstr:gsub('{.-}%]', ']')
	else
		self.__customargs[fs] = nil
	end

	if tagstr:find('%[mouseover%]') then
		self.__mousetags[fs] = true
		fs:SetAlpha(0)
		if not self.__HookFunc then
			self:HookScript('OnEnter', onEnter)
			self:HookScript('OnLeave', onLeave)
			self.__HookFunc = true;
		end
		tagstr = tagstr:gsub('%[mouseover%]', '')
	else
		for fontString in next, self.__mousetags do
			if fontString == fs then
				self.__mousetags[fontString] = nil
				fs:SetAlpha(1)
			end
		end
	end

	local containsOnUpdate
	for tag in tagstr:gmatch(_PATTERN) do
		tag = getTagName(tag)
		if onUpdateDelay[tag] then
			containsOnUpdate = math.min(containsOnUpdate or 1, onUpdateDelay[tag])
		end
	end

	fs.parent = self
	fs.UpdateTag = getTagFunc(tagstr)

	if fs.frequentUpdates or containsOnUpdate then
		local timer
		if(type(fs.frequentUpdates) == 'number') then
			timer = fs.frequentUpdates
		elseif containsOnUpdate then
			timer = containsOnUpdate
		else
			timer = .5
		end

		if(not eventlessUnits[timer]) then eventlessUnits[timer] = {} end
		tinsert(eventlessUnits[timer], fs)

		createOnUpdate(timer)
	end
	-- (a frame that follows no event, as the target's target, is read again by its own timer)
	if not self:IsEventless() then
		registerEvents(fs, tagstr)

		if(...) then
			if(not fs.extraUnits) then
				fs.extraUnits = {}
			end

			for index = 1, select('#', ...) do
				fs.extraUnits[select(index, ...)] = true
			end
		end
	end

	taggedFS[fs] = tagstr
	self.__tags[fs] = true
end

--[[ Tags: frame:Untag(fs)
Used to unregister a tag from a unit frame.

* self - the unit frame from which to unregister the tag
* fs   - the font string holding the tag (FontString)
--]]
local function Untag(self, fs)
	if(not fs or not self.__tags) then return end

	unregisterEvents(fs)
	for _, timers in next, eventlessUnits do
		for i = #timers, 1, -1 do
			if(fs == timers[i]) then
				tremove(timers, i)
			end
		end
	end

	fs.UpdateTag = nil

	taggedFS[fs] = nil
	self.__tags[fs] = nil
end

oUF.TagsWithHeal = {
	Methods = tags,
	Events = tagEvents,
	SharedEvents = unitlessEvents,
	OnUpdateThrottle = onUpdateDelay,
	Vars = vars,
}

oUF:RegisterMetaFunction('Tag', Tag)
oUF:RegisterMetaFunction('Untag', Untag)
oUF:RegisterMetaFunction('UpdateTags', Update)
