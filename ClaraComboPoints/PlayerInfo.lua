-- Clara Combo Points - what is known of a player: level, class, race, zone and guild, from every source the game
-- gives, the newest kept: the units seen (target, mouse, group, raid), /who (its window, and its line in the chat when a
-- shift-click on a name asks it), the character friends, the Battle.net friends in game, the guild roster, a Clara's
-- own word (AltFriends.lua). Each change is told to those listening: the chat's recent lines of that player
-- (ChatLook) and the friends list (AltFriends). Kept for the session, by the player's first name (the game's names
-- in the chat, the units and /who), its whole name ("First Surname") with it when known.
local ADDON, ns = ...

local issecret = issecretvalue or function() return false end
local function Plain(v) return v ~= nil and not issecret(v) end
local function Text(v) return Plain(v) and type(v) == "string" and v ~= "" and v or nil end

local P = { byKey = {}, listeners = {}, count = 0, log = {} }
ns.PlayerInfo = P

-- A player's key: its first name, the realm off, lower-case ("Tease Starfall", "Tease-Forever": "tease")
local function Key(name)
  name = Text(name)
  if not name then return nil end
  name = name:gsub("%-.*$", ""):gsub("^%s+", "")
  local first = name:match("^(%S+)")
  return first and first:lower() or nil
end
P.Key = Key

-- A class's file name ("PRIEST") from its name as the game shows it ("Priest", "Prêtresse")
local classFile
local function ClassFile(name)
  name = Text(name)
  if not name then return nil end
  if RAID_CLASS_COLORS and RAID_CLASS_COLORS[name] then return name end
  if not classFile then
    classFile = {}
    for _, list in ipairs({ LOCALIZED_CLASS_NAMES_MALE or {}, LOCALIZED_CLASS_NAMES_FEMALE or {} }) do
      for file, shown in pairs(list) do classFile[shown:lower()] = file end
    end
  end
  return classFile[name:lower()]
end
P.ClassFile = ClassFile

function P.Get(name)
  local key = Key(name)
  return key and P.byKey[key] or nil
end

function P.Listen(fn) P.listeners[#P.listeners + 1] = fn end

-- What a source tells: { level, class, race, zone, guild, whole }; nothing replaced by nothing
local function Put(name, facts, source)
  local key = Key(name)
  if not (key and type(facts) == "table") then return end
  local rec = P.byKey[key]
  if not rec then
    rec = {}
    P.byKey[key] = rec
    P.count = P.count + 1
  end
  local now, changed = time(), {}
  local level = Plain(facts.level) and tonumber(facts.level) or nil
  if level and level >= 1 and level <= 255 and level % 1 == 0 then
    if rec.level ~= level then changed.level = true end
    rec.level, rec.levelAt = level, now
  end
  for _, field in ipairs({ "class", "race", "zone", "guild", "whole" }) do
    local v = Text(facts[field])
    if field == "class" then v = ClassFile(v) end
    if v then
      if rec[field] ~= v then changed[field] = true end
      rec[field], rec[field .. "At"] = v, now
    end
  end
  if facts.noGuild then -- (/who and the guild roster tell one without a guild)
    if rec.guild then changed.guild = true end
    rec.guild, rec.guildAt = nil, now
  end
  rec.at, rec.source = now, source
  if next(changed) then
    if changed.level then
      P.log[#P.log + 1] = ("%s %s %s"):format(key, tostring(rec.level), tostring(source))
      if #P.log > 30 then table.remove(P.log, 1) end
    end
    for _, fn in ipairs(P.listeners) do pcall(fn, key, rec, changed) end
  end
  return rec
end
P.Put = Put

---------------------------------------------------------------------------
-- The units seen
---------------------------------------------------------------------------
local function FromUnit(unit)
  local ok, player = pcall(function() return UnitExists(unit) and UnitIsPlayer(unit) end)
  if not ok or not Plain(player) or not player then return end
  local okN, name, surname = pcall(function()
    if UnitNameUnmodified then return UnitNameUnmodified(unit) end
    return UnitName(unit)
  end)
  if not okN or not Text(name) then return end
  local facts = {}
  local okL, level = pcall(UnitLevel, unit)
  if okL then facts.level = level end
  local okC, _, class = pcall(UnitClass, unit)
  if okC then facts.class = class end
  local okR, race = pcall(UnitRace, unit)
  if okR then facts.race = race end
  if GetGuildInfo then
    local okG, guild = pcall(GetGuildInfo, unit)
    if okG and Text(guild) then facts.guild = guild end
  end
  if Text(surname) then facts.whole = name .. " " .. surname end
  Put(name, facts, "unit")
end
P.FromUnit = FromUnit

---------------------------------------------------------------------------
-- /who: its window, and its line in the chat ("[Tease Starfall]: Level 46 Night Elf Priest <Taunt> - Darnassus")
---------------------------------------------------------------------------
local function FromWhoList()
  local F = C_FriendList
  if not (F and F.GetNumWhoResults and F.GetWhoInfo) then return end
  local ok, n = pcall(F.GetNumWhoResults)
  if not ok or not Plain(n) then return end
  for i = 1, math.min(tonumber(n) or 0, 50) do
    local okI, info = pcall(F.GetWhoInfo, i)
    if okI and type(info) == "table" then
      Put(info.fullName, { level = info.level, class = info.filename or info.classStr, race = info.raceStr, zone = info.area,
        guild = Text(info.fullGuildName), noGuild = not Text(info.fullGuildName) }, "who")
    end
  end
end

-- The word before the level in the game's /who line ("Level", "Niveau"), from its own format
local function LevelWord()
  local fmt = Text(WHO_LIST_FORMAT) or Text(WHO_LIST_GUILD_FORMAT)
  if not fmt then return nil end
  local word = fmt:match("%]|h:?%s*(.-)%s*%%d")
  return Text(word)
end

local function ParseWho(text)
  text = Text(text)
  if not text or text:sub(1, 9) ~= "|Hplayer:" then return nil end
  local link, shown, word, level, rest = text:match("^|Hplayer:([^|]+)|h%[(.-)%]|h:?%s*(.-)%s*(%d+)%s+(.+)$")
  if not link then return nil end
  local expected = LevelWord()
  if expected and word ~= expected then return nil end
  if not expected and word == "" then return nil end
  local facts = { level = tonumber(level), whole = shown:find(" ", 1, true) and shown or nil }
  local zone = rest:match("^.* %- (.-)%s*$")
  if zone then
    facts.zone = zone
    rest = rest:match("^(.*) %- ") or rest
  end
  local guild = rest:match("<(.-)>")
  if guild then
    facts.guild = guild
    rest = rest:gsub("%s*<.->%s*", "")
  else
    facts.noGuild = true
  end
  rest = rest:gsub("^%s+", ""):gsub("%s+$", "")
  -- the class: the longest class name the race and class end with
  local best
  for _, list in ipairs({ LOCALIZED_CLASS_NAMES_MALE or {}, LOCALIZED_CLASS_NAMES_FEMALE or {} }) do
    for file, name in pairs(list) do
      if #rest >= #name and rest:sub(-#name):lower() == name:lower() and (not best or #name > #best.name) then
        best = { file = file, name = name }
      end
    end
  end
  if best then
    facts.class = best.file
    facts.race = Text((rest:sub(1, #rest - #best.name):gsub("%s+$", "")))
  end
  return link, facts
end
P.ParseWho = ParseWho

---------------------------------------------------------------------------
-- Friends: the character friends, the Battle.net friends in game, the guild
---------------------------------------------------------------------------
local function FromFriends()
  local F = C_FriendList
  if not (F and F.GetNumFriends and F.GetFriendInfoByIndex) then return end
  local ok, n = pcall(F.GetNumFriends)
  if not ok or not Plain(n) then return end
  for i = 1, math.min(tonumber(n) or 0, 100) do
    local okI, info = pcall(F.GetFriendInfoByIndex, i)
    if okI and type(info) == "table" and Plain(info.connected) and info.connected then
      Put(info.name, { level = info.level, class = info.className, zone = info.area }, "friend")
    end
  end
end

local function FromBNetGame(game)
  if type(game) ~= "table" or not (Plain(game.isOnline) and game.isOnline) then return end
  local client = Text(game.clientProgram)
  if client and BNET_CLIENT_WOW and client ~= BNET_CLIENT_WOW then return end
  local name = Text(game.characterName)
  if not name then return end
  Put(name, { level = game.characterLevel, class = game.className, race = game.raceName, zone = game.areaName,
    whole = name:find(" ", 1, true) and name or nil }, "bnet")
end

local function FromBNet(index)
  if not (C_BattleNet and C_BattleNet.GetFriendAccountInfo and BNGetNumFriends) then return end
  local first, last = 1, 0
  local ok, total = pcall(BNGetNumFriends)
  if ok and Plain(total) then last = math.min(tonumber(total) or 0, 200) end
  if Plain(index) and type(index) == "number" then first, last = index, index end
  for i = first, last do
    local okI, info = pcall(C_BattleNet.GetFriendAccountInfo, i)
    if okI and type(info) == "table" then FromBNetGame(info.gameAccountInfo) end
  end
end

local function FromGuild()
  if not (GetNumGuildMembers and GetGuildRosterInfo) then return end
  local okG, guild = pcall(GetGuildInfo, "player")
  guild = okG and Text(guild) or nil
  local ok, n = pcall(GetNumGuildMembers)
  if not ok or not Plain(n) then return end
  for i = 1, math.min(tonumber(n) or 0, 1000) do
    local okI, name, _, _, level, _, zone, _, _, online, _, class = pcall(GetGuildRosterInfo, i)
    if okI and Text(name) then
      Put(name, { level = level, class = class, zone = (Plain(online) and online) and zone or nil, guild = guild }, "guild")
    end
  end
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local events = CreateFrame("Frame")
local function GroupUnits()
  local raid = IsInRaid and IsInRaid()
  local n = GetNumGroupMembers and GetNumGroupMembers() or 0
  for i = 1, raid and n or math.max(0, n - 1) do FromUnit((raid and "raid" or "party") .. i) end
end
local guildSoon = false
events:SetScript("OnEvent", function(_, event, a1, ...)
  if event == "PLAYER_TARGET_CHANGED" then FromUnit("target")
  elseif event == "UPDATE_MOUSEOVER_UNIT" then FromUnit("mouseover")
  elseif event == "GROUP_ROSTER_UPDATE" then GroupUnits()
  elseif event == "UNIT_LEVEL" then
    if Plain(a1) and type(a1) == "string" and a1 ~= "player" then FromUnit(a1) end
  elseif event == "WHO_LIST_UPDATE" then FromWhoList()
  elseif event == "CHAT_MSG_SYSTEM" then
    local link, facts = ParseWho(a1)
    if link then Put(link, facts, "who") end
  elseif event == "FRIENDLIST_UPDATE" then FromFriends(); FromBNet()
  elseif event == "BN_FRIEND_INFO_CHANGED" then FromBNet(a1)
  elseif event == "BN_FRIEND_ACCOUNT_ONLINE" then FromBNet()
  elseif event == "GUILD_ROSTER_UPDATE" then
    if guildSoon then return end -- (the roster comes in bursts: read once a moment after)
    guildSoon = true
    C_Timer.After(1, function() guildSoon = false; FromGuild() end)
  elseif event == "PLAYER_ENTERING_WORLD" then
    C_Timer.After(2, function() FromFriends(); FromBNet(); GroupUnits() end)
  end
end)
for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT", "GROUP_ROSTER_UPDATE", "UNIT_LEVEL", "WHO_LIST_UPDATE",
  "CHAT_MSG_SYSTEM", "FRIENDLIST_UPDATE", "BN_FRIEND_INFO_CHANGED", "BN_FRIEND_ACCOUNT_ONLINE", "GUILD_ROSTER_UPDATE",
  "PLAYER_ENTERING_WORLD" }) do
  pcall(events.RegisterEvent, events, e)
end

-- For /cl souris
function ns:PlayerInfoReport()
  local last = {}
  for i = math.max(1, #P.log - 5), #P.log do last[#last + 1] = P.log[i] end
  return ("players known: %d; the last levels learned: %s"):format(P.count, #last > 0 and table.concat(last, ", ") or "none")
end
