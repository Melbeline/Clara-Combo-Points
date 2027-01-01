local _, ns = ...

-- Who a character is, for every part of Clara: its WHOLE NAME, first name and surname together ("Lia Moon"), with its
-- realm, and its GUID ("Player-..."). WoW Forever's names are unique only with their surname: two characters can share
-- a first name on a realm (Lia Moon, Lia Love), or a surname, and the game names a sender by its first name alone
-- ("Lia-Realm"). So nothing in Clara tells a character by its first name or its surname alone: a character is its key,
-- "First Surname-Realm", and its GUID, the GUID deciding where both are known (a character deleted and made again under
-- the same name is another one; one renamed is still the same). A name the game gives without its surname is made
-- whole by the character's GUID (seen on a unit, in the group, in the friends list, from the game's own record of a
-- GUID), else it stays unknown: never matched by its first name. Elsewhere than WoW Forever (no surnames), a name is
-- whole alone.
local Id = {}
ns.Id = Id

local function Readable(v) return type(v) == "string" and not issecretvalue(v) and v ~= "" end
local function Trim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end

-- WoW Forever's names have surnames (its regional unique names)
-- (these are asked thousands of times a second by the sync and the friends list, for every character known: each
-- answer kept while what it comes from stays the same; recomputed each time, they cost tens of milliseconds)
local surnamesKept
function Id.Surnames()
  local k = surnamesKept
  if k and k.b == GetBuildInfo and k.r == RegionalUniqueNamesEnabled then return k.v end
  local v = Id.SurnamesNow()
  surnamesKept = { b = GetBuildInfo, r = RegionalUniqueNamesEnabled, v = v }
  return v
end
function Id.SurnamesNow()
  local toc = GetBuildInfo and select(4, GetBuildInfo()) or 0
  if type(toc) == "number" and toc >= 16000 and toc < 20000 then return true end
  if RegionalUniqueNamesEnabled then
    local ok, on = pcall(RegionalUniqueNamesEnabled)
    if ok and on == true then return true end
  end
  return false
end

-- The game's separator between first name and surname (a space)
function Id.Sep()
  local consts = Constants and Constants.CharacterNameSeparatorConsts
  local sep = consts and consts.CHARACTERNAME_SURNAME_SEPARATOR
  if Readable(sep) then return sep end
  return " "
end

-- This character's realm, as the game names it in a sender ("Name-Realm": no spaces)
function Id.Realm()
  if GetNormalizedRealmName then
    local ok, r = pcall(GetNormalizedRealmName)
    if ok and Readable(r) then return r end
  end
  if GetRealmName then
    local ok, r = pcall(GetRealmName)
    if ok and Readable(r) then return (r:gsub("%s", "")) end
  end
  return ""
end

-- WoW Forever names no realm now (GetRealmName() and GetNormalizedRealmName() empty, the whole session long): its
-- names are the region's, first name and surname. A character's key is then "First Surname-", whatever realm a name
-- or a GUID still comes with; its world is its ruleset (Id.Ruleset, below).
function Id.Realmless() return Id.Realm() == "" end

-- A name as the game or a person writes it ("Lia Moon-Realm", "Lia Moon", "Lia-Realm", a link's colours around it):
-- its name part, spaces made one, and its realm without spaces (nil when not given)
local parsed, parsedSep, parsedN = {}, nil, 0
function Id.Parse(text)
  if not Readable(text) then return nil end
  local sep = Id.Sep()
  if sep ~= parsedSep or parsedN > 20000 then parsed, parsedSep, parsedN = {}, sep, 0 end
  local kept = parsed[text]
  if kept then return kept[1], kept[2] end
  local name, realm = Id.ParseNow(text)
  parsed[text] = { name, realm }
  parsedN = parsedN + 1
  return name, realm
end
function Id.ParseNow(text)
  text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
  local name, realm = text:match("^([^%-]*)%-(.*)$")
  if not name then name = text end
  name = Trim(name):gsub("%s+", Id.Sep())
  if name == "" then return nil end
  realm = realm and realm:gsub("%s", "") or nil -- (as the game writes it in a sender: "Living Flame" is "LivingFlame")
  if realm == "" then realm = nil end
  return name, realm
end

-- Is this a whole name, first name and surname ("Lia Moon")? Anywhere without surnames, any name is.
local wholeKept, wholeSep, wholeSur, wholeN = {}, nil, nil, 0
function Id.IsWhole(text)
  if not Readable(text) then return false end
  local sep, sur = Id.Sep(), Id.Surnames()
  if sep ~= wholeSep or sur ~= wholeSur or wholeN > 20000 then wholeKept, wholeSep, wholeSur, wholeN = {}, sep, sur, 0 end
  local v = wholeKept[text]
  if v == nil then v = Id.IsWholeNow(text); wholeKept[text] = v; wholeN = wholeN + 1 end
  return v
end
function Id.IsWholeNow(text)
  local name = Id.Parse(text)
  if not name then return false end
  if not Id.Surnames() then return true end
  local sep = Id.Sep():gsub("%p", "%%%0")
  return name:find("^[^" .. sep .. "]+" .. sep .. "[^" .. sep .. "]") ~= nil
end

-- A whole name from its parts (the game's name, surname), or the name when it already holds its surname; nil when the
-- surname is missing where names have one
function Id.Whole(name, surname)
  local n = Id.Parse(name)
  if not n then return nil end
  if Readable(surname) and Id.Surnames() and not n:find(Id.Sep(), 1, true) then n = n .. Id.Sep() .. Trim(surname) end
  if not Id.IsWhole(n) then return nil end
  return n
end

-- A character's key, "First Surname-Realm", from a whole name (its realm given in it, else realm, else this one's); nil
-- when the name is not whole (a first name alone tells no one)
function Id.Key(text, realm)
  local name, given = Id.Parse(text)
  if not name or not Id.IsWhole(name) then return nil end
  -- (WoW Forever: no realm, "First Surname-"; an earlier key's realm let go)
  if Id.Realmless() and Id.Surnames() then return name .. "-" end
  realm = given or (Readable(realm) and (realm:gsub("%s", ""))) or Id.Realm()
  if realm == "" then return nil end -- (elsewhere: the realm not told yet, at the login: no key till it is)
  return name .. "-" .. realm
end

-- A key's whole name ("Lia Moon") and its realm (this one's when it names none; "" on WoW Forever, which has none)
function Id.Name(key)
  local name = Id.Parse(key)
  return name
end
function Id.RealmOf(key)
  if Id.Realmless() then return "" end
  local _, realm = Id.Parse(key)
  return realm or Id.Realm()
end

-- Two keys (or whole names) of one character: the same whole name and realm, whatever the case (on WoW Forever: the
-- same whole name, the region's)
function Id.Same(a, b)
  if not (Readable(a) and Readable(b)) then return false end
  local an, ar = Id.Parse(a)
  local bn, br = Id.Parse(b)
  if not (an and bn) or an:lower() ~= bn:lower() then return false end
  if Id.Realmless() then return true end
  return (ar or Id.Realm()):lower() == (br or Id.Realm()):lower()
end

-- A key in lower case (for tables keyed whatever the case)
function Id.Lower(key) return Readable(key) and key:lower() or nil end

-- A GUID that names a player character
function Id.IsGUID(guid) return Readable(guid) and #guid <= 40 and guid:find("^Player%-") ~= nil end

---------------------------------------------------------------------------
-- GUIDs: which character each one is, as seen (kept between sessions: ns.sv.ids[GUID] = { k = key, t = when })
---------------------------------------------------------------------------
local byGUID, byKey = {}, {}
local KEEP = 4000

local function Store()
  local sv = ns.sv
  if type(sv) ~= "table" then return nil end
  if type(sv.ids) ~= "table" then sv.ids = {} end
  return sv.ids
end

-- The gold tracker's characters (its own and the sync's, each with its GUID): learned once it is read
local goldRead
local function LearnGold()
  local Gd = ns.Money
  local chars = Gd and Gd.db and Gd.db.chars
  if type(chars) ~= "table" or goldRead == chars then return end
  goldRead = chars -- (before: Learn reads it again)
  for _, rec in pairs(chars) do
    if type(rec) == "table" and Readable(rec.n) and Readable(rec.s) and Id.IsGUID(rec.g) and not byGUID[rec.g] then
      local key = Id.Key(rec.n .. Id.Sep() .. rec.s, rec.r)
      if key then Id.Learn(key, rec.g) end
    end
  end
end

local loaded = false
local function Load()
  if not loaded then
    local store = Store()
    if store then
      loaded = true
      for guid, rec in pairs(store) do
        if Id.IsGUID(guid) and type(rec) == "table" and Readable(rec.k) and Id.IsWhole(rec.k) then
          if not byGUID[guid] then byGUID[guid] = rec.k end
          local low = rec.k:lower()
          local was = byKey[low]
          if not was or ((store[was] and store[was].t) or 0) < (rec.t or 0) then byKey[low] = guid end
        else
          store[guid] = nil
        end
      end
    end
  end
  LearnGold()
end

-- What the GUID of a character is, and the character of a GUID: the newest wins (renamed: its GUID under the new
-- name; deleted and made again under its name: the new GUID)
function Id.Learn(key, guid)
  if not (Readable(key) and Id.IsGUID(guid)) then return end
  key = Id.Key(key)
  if not key then return end
  Load()
  local was = byGUID[guid]
  if was and was ~= key then byKey[was:lower()] = nil end
  byGUID[guid] = key
  byKey[key:lower()] = guid
  local store = Store()
  if store then
    local rec = store[guid]
    if rec and rec.k == key and (time() - (rec.t or 0)) < 3600 then return end
    store[guid] = { k = key, t = time() }
    local n = 0
    for _ in pairs(store) do n = n + 1 end
    if n > KEEP then -- (the oldest let go)
      local list = {}
      for g, r in pairs(store) do list[#list + 1] = { g, r.t or 0 } end
      table.sort(list, function(a, b) return a[2] < b[2] end)
      for i = 1, n - KEEP + 200 do
        local g = list[i][1]
        if byGUID[g] and byKey[byGUID[g]:lower()] == g then byKey[byGUID[g]:lower()] = nil end
        byGUID[g] = nil
        store[g] = nil
      end
    end
  end
end

-- The GUID known for a character's key, or nil
function Id.GUIDOf(key)
  key = Id.Key(key)
  if not key then return nil end
  Load()
  return byKey[key:lower()]
end

---------------------------------------------------------------------------
-- Rulesets: WoW Forever's worlds, PvE, PvP, RP and RP-PvP. A character of one is never met in another: the friends
-- list is of this character's world only. This character's is told by the game (its game rules; the realm's name
-- where one is given). Another's is known from its own Clara (as it logged in: ns.sv.rulesets.c, and its record in
-- the gold tracker, ru), or from its GUID's realm number ("Player-6949-..."), once one of the player's characters of
-- that number told its world (ns.sv.rulesets.s); else not known (nil), and never guessed.
---------------------------------------------------------------------------
-- A realm's name as WoW Forever gave one before ("CAMWOW EU5 Realm 6 PvP"): its ruleset, the last word of it
function Id.RulesetOfRealm(realm)
  if not Readable(realm) then return nil end
  local r = realm:gsub("[%s%-_]", ""):lower()
  if r:find("rppvp$") or r:find("pvprp$") then return "RPPvP" end
  if r:find("pvp$") then return "PvP" end
  if r:find("rp$") then return "RP" end
  if r:find("pve$") then return "PvE" end
  return nil
end

local RULES = { hardcore = "HardcoreRuleset", rp = "RPRuleset", pvp = "PvPRuleset" }
function Id.Ruleset()
  local rules = Enum and Enum.GameRule
  local on, told = {}, false
  if type(rules) == "table" and C_GameRules and C_GameRules.IsGameRuleActive then
    for what, name in pairs(RULES) do
      if rules[name] ~= nil then
        local ok, active = pcall(C_GameRules.IsGameRuleActive, rules[name])
        if ok and not issecretvalue(active) then on[what], told = active == true, true end
      end
    end
  end
  if told then
    if on.hardcore then return "Hardcore" end
    return (on.rp and on.pvp) and "RPPvP" or on.rp and "RP" or on.pvp and "PvP" or "PvE"
  end
  local okR, realm = false, nil
  if GetRealmName then okR, realm = pcall(GetRealmName) end
  return okR and Id.RulesetOfRealm(realm) or nil
end

local function Rules()
  local sv = ns.sv
  if type(sv) ~= "table" then return nil end
  if type(sv.rulesets) ~= "table" then sv.rulesets = {} end
  local r = sv.rulesets
  if type(r.c) ~= "table" then r.c = {} end -- lower-case whole name -> ruleset
  if type(r.s) ~= "table" then r.s = {} end -- a GUID's realm number -> ruleset (false: two told, not known)
  return r
end
function Id.ServerOf(guid) return Id.IsGUID(guid) and guid:match("^Player%-(%d+)%-") or nil end

-- One of the player's characters told its world (as it logged in, or its own Clara's record): kept, its GUID's realm
-- number with it. sure: told by the character itself (else from an earlier version's realm names: a number two
-- worlds were told for is no one's).
function Id.LearnRuleset(key, guid, ruleset, sure)
  local r = Rules()
  if not (r and Readable(ruleset)) then return end
  local name = Id.Parse(key)
  if name and Id.IsWhole(name) and (sure or not r.c[name:lower()]) then r.c[name:lower()] = ruleset end
  local server = Id.ServerOf(guid)
  if not server then return end
  if sure or r.s[server] == nil then r.s[server] = ruleset
  elseif r.s[server] ~= ruleset then r.s[server] = false end
end

-- What earlier versions kept with a realm's name (before WoW Forever named none): the sync's own characters
-- ("Lia Moon-CAMWOWEU5Realm7PvE"), the gold tracker's records (r); with the GUIDs known for those names (the gold
-- tracker's, the mail's), their realm numbers. Once a session.
local legacyRead = false
local function LearnLegacy()
  if legacyRead then return end
  local r = Rules()
  if not r then return end
  local Gd = ns.Money
  legacyRead = not (Gd and not (Gd.db and Gd.db.chars)) -- (the gold tracker not read yet: read again later)
  local told = {} -- lower-case whole name -> ruleset
  local function Tell(name, ruleset)
    if not (name and ruleset and Id.IsWhole(name)) then return end
    local low = name:lower()
    if told[low] == nil then told[low] = ruleset elseif told[low] ~= ruleset then told[low] = false end
  end
  local sync = _G.ClaraSyncDB
  if type(sync) == "table" then
    for _, set in ipairs({ sync.ownChars, sync.mine, sync.trusted }) do
      if type(set) == "table" then
        for key in pairs(set) do
          if Readable(key) then
            local name, realm = key:match("^([^%-]+)%-(.+)$")
            Tell(name, Id.RulesetOfRealm(realm))
          end
        end
      end
    end
  end
  local guids = {} -- lower-case whole name -> GUID
  local chars = Gd and Gd.db and Gd.db.chars
  if type(chars) == "table" then
    for _, rec in pairs(chars) do
      if type(rec) == "table" and Readable(rec.n) and Readable(rec.s) then
        local name = rec.n .. Id.Sep() .. rec.s
        Tell(name, Id.RulesetOfRealm(rec.r))
        if Id.IsGUID(rec.g) then guids[name:lower()] = rec.g end
      end
    end
  end
  local mail = _G.ClaraMailDB
  if type(mail) == "table" and type(mail.guids) == "table" then
    for guid, low in pairs(mail.guids) do
      if Id.IsGUID(guid) and Readable(low) and not guids[low] then guids[low] = guid end
    end
  end
  for low, ruleset in pairs(told) do
    if ruleset then Id.LearnRuleset(low, guids[low] or Id.GUIDOf(low), ruleset, false) end
  end
end
Id.LearnLegacyRulesets = function() legacyRead = false; LearnLegacy() end

-- A character's world (its key or whole name, its GUID when known): "PvE", "PvP", "RP", "RPPvP", or nil when not known
function Id.RulesetOf(key, guid)
  local name = Readable(key) and Id.Parse(key) or nil
  local myKey, myGUID = Id.Me()
  if (name and myKey and Id.Same(name, myKey)) or (guid and guid == myGUID) then return Id.Ruleset() end
  local r = Rules()
  if not r then return nil end
  LearnLegacy()
  if name and r.c[name:lower()] then return r.c[name:lower()] end
  local Gd = ns.Money
  local chars = Gd and Gd.db and Gd.db.chars
  if name and type(chars) == "table" then
    for _, rec in pairs(chars) do
      if type(rec) == "table" and Readable(rec.ru) and Readable(rec.n) and Readable(rec.s)
        and (rec.n .. Id.Sep() .. rec.s):lower() == name:lower() then
        return rec.ru
      end
    end
  end
  guid = Id.IsGUID(guid) and guid or (name and Id.GUIDOf(name)) or nil
  local server = Id.ServerOf(guid)
  if server and r.s[server] then return r.s[server] end
  return nil
end

-- Is this character of this one's world? (nil: not known)
function Id.HereRuleset(key, guid)
  local here, there = Id.Ruleset(), Id.RulesetOf(key, guid)
  if not (here and there) then return nil end
  return here == there
end

---------------------------------------------------------------------------
-- Units: a player unit's key, GUID and whole name
---------------------------------------------------------------------------
local function Names(fn, unit)
  if type(fn) ~= "function" then return nil end
  local ok, name, second = pcall(fn, unit)
  if not ok or not Readable(name) then return nil end
  return name, (not issecretvalue(second)) and second or nil
end

local function UnitGUIDOf(unit)
  if not UnitGUID then return nil end
  local ok, guid = pcall(UnitGUID, unit)
  if ok and Id.IsGUID(guid) then return guid end
end

-- The realm of the character a GUID names, when it is another than this one's
local function RealmOfGUID(guid)
  if not (guid and GetPlayerInfoByGUID) then return nil end
  local ok, _, _, _, _, _, _, realm = pcall(GetPlayerInfoByGUID, guid)
  if ok and Readable(realm) then return (realm:gsub("%s", "")) end
end

function Id.OfUnit(unit)
  if not (Readable(unit) and UnitIsPlayer) then return nil end
  local okP, isPlayer = pcall(UnitIsPlayer, unit)
  if not okP or isPlayer ~= true then return nil end
  local name, surname = Names(UnitNameUnmodified, unit)
  if not name then name, surname = Names(UnitName, unit) end
  if not name then return nil end
  local whole = Id.Whole(name, Id.Surnames() and surname or nil)
  if not whole then return nil end
  local guid = UnitGUIDOf(unit)
  local key = Id.Key(whole, RealmOfGUID(guid))
  if key and guid then Id.Learn(key, guid) end
  return key, guid, whole
end

-- This character: its key, GUID and whole name
local mine
function Id.Me()
  if mine then return mine[1], mine[2], mine[3] end
  local name, surname = Names(UnitNameUnmodified, "player")
  if not name then name, surname = Names(UnitName, "player") end
  local whole = name and Id.Whole(name, Id.Surnames() and surname or nil)
  if not whole then return nil end
  local key, guid = Id.Key(whole, Id.Realm()), UnitGUIDOf("player")
  if key and guid then
    Id.Learn(key, guid)
    mine = { key, guid, whole }
  end
  return key, guid, whole
end

-- Is this key or GUID this character?
function Id.IsMe(keyOrGUID)
  local key, guid = Id.Me()
  if not Readable(keyOrGUID) then return false end
  if Id.IsGUID(keyOrGUID) then -- (by the game's GUID for this character, its whole name known or not)
    guid = guid or UnitGUIDOf("player")
    return guid ~= nil and keyOrGUID == guid
  end
  return key ~= nil and Id.Same(key, keyOrGUID)
end

-- The group's unit tokens (raid1.., or party1..), this character's "player" first
function Id.GroupUnits()
  local list = { "player" }
  if IsInRaid and IsInRaid() then
    for i = 1, (GetNumGroupMembers and GetNumGroupMembers() or 0) do list[#list + 1] = "raid" .. i end
  else
    for i = 1, (GetNumSubgroupMembers and GetNumSubgroupMembers() or 0) do list[#list + 1] = "party" .. i end
  end
  return list
end

-- The group's unit for a character (by its key or GUID), or nil
function Id.GroupUnit(keyOrGUID)
  if not Readable(keyOrGUID) then return nil end
  local byG = Id.IsGUID(keyOrGUID)
  for _, unit in ipairs(Id.GroupUnits()) do
    local key, guid = Id.OfUnit(unit)
    if (byG and guid == keyOrGUID) or (not byG and key and Id.Same(key, keyOrGUID)) then return unit, key, guid end
  end
end

---------------------------------------------------------------------------
-- GUIDs and senders: the character behind them
---------------------------------------------------------------------------
local SIGHT = { "target", "mouseover", "focus", "targettarget" }

-- The character of a GUID: as seen (the units in sight, the group, the ones kept), else the game's own record when it
-- gives the whole name; nil when not known
function Id.OfGUID(guid)
  if not Id.IsGUID(guid) then return nil end
  Load()
  if byGUID[guid] then return byGUID[guid] end
  for _, unit in ipairs(SIGHT) do
    if UnitGUIDOf(unit) == guid then
      local key = Id.OfUnit(unit)
      if key then return key end
    end
  end
  local _, key = Id.GroupUnit(guid)
  if key then return key end
  if GetPlayerInfoByGUID then
    local ok, _, _, _, _, _, name, realm = pcall(GetPlayerInfoByGUID, guid)
    if ok and Readable(name) and Id.IsWhole(name) then
      key = Id.Key(name, Readable(realm) and realm:gsub("%s", "") or nil)
      if key then Id.Learn(key, guid) return key end
    end
  end
end

-- The character a chat line comes from: its sender ("Lia-Realm", "Lia Moon-Realm") and its GUID (the chat events'
-- twelfth value). By its GUID first; by the sender's name only when that name is whole; nil when not known.
function Id.OfSender(sender, guid)
  local key = Id.IsGUID(guid) and Id.OfGUID(guid) or nil
  if key then return key, guid end
  if Readable(sender) and Id.IsWhole(sender) then
    key = Id.Key(sender)
    if key and Id.IsGUID(guid) then Id.Learn(key, guid) end
    return key, Id.IsGUID(guid) and guid or Id.GUIDOf(key)
  end
end

-- Does the name the game gives a sender (its first name alone on WoW Forever, or its whole name) fit this whole name?
-- Only to turn away a message whose whole name is not its sender's: never to tell who a sender is.
function Id.Agrees(sender, whole)
  local s = Id.Parse(sender)
  local w = Id.Parse(whole)
  if not (s and w) then return false end
  s, w = s:lower(), w:lower()
  return s == w or w:sub(1, #s + #Id.Sep()) == s .. Id.Sep()
end

---------------------------------------------------------------------------
-- Clara's messages between characters: each says who sends it, by its whole name (w) and GUID (g)
---------------------------------------------------------------------------
local GROUP = { PARTY = true, RAID = true, INSTANCE_CHAT = true }

function Id.Stamp(msg)
  if type(msg) ~= "table" then return msg end
  local _, guid, whole = Id.Me()
  msg.w = msg.w or whole
  msg.g = msg.g or guid
  return msg
end

-- The character a Clara message comes from (CHAT_MSG_ADDON's sender and channel, the message's w and g): its key and
-- GUID; nil when the message does not say it by a whole name (an older Clara's), says another than its sender, or (on
-- the group's channels) names no member of the group, or one of another GUID
function Id.FromMessage(sender, w, g, channel)
  if not (Readable(w) and Id.IsWhole(w) and Readable(sender)) then return nil end
  if not Id.Agrees(sender, w) then return nil end
  local _, realm = Id.Parse(sender)
  local key = Id.Key(w, realm)
  if not key then return nil end
  g = Id.IsGUID(g) and g or nil
  if GROUP[channel] then
    local unit, _, guid = Id.GroupUnit(key)
    if not unit then return nil end
    if g and guid and g ~= guid then return nil end
    g = guid or g
  end
  if g then Id.Learn(key, g) end
  return key, g or Id.GUIDOf(key)
end

-- The same for a short word (a text addon message): "word~First Surname~GUID", and back: the word, its sender's key and
-- GUID (nil for a word that does not say them: an older Clara's, or one saying another's)
function Id.Tag(text)
  local _, guid, whole = Id.Me()
  if not whole then return nil end
  return tostring(text) .. "~" .. whole .. "~" .. (guid or "")
end
function Id.Untag(sender, text, channel)
  if not Readable(text) then return nil end
  local body, w, g = text:match("^(.-)~([^~]+)~([^~]*)$")
  if not body then return nil end
  local key, guid = Id.FromMessage(sender, w, g, channel)
  if not key then return nil end
  return body, key, guid
end

---------------------------------------------------------------------------
-- Keys kept by earlier versions by a first name alone ("Lia-Realm"): the character's key now, only when it can be told
-- (its GUID; else the one character of that first name and realm Clara knows, preferring the ones prefer(key) says);
-- nil when it cannot (the entry then let go: it is made again by the character itself)
---------------------------------------------------------------------------
function Id.Migrate(plain, guid, prefer)
  if Id.IsGUID(guid) then
    local key = Id.OfGUID(guid)
    if key then return key end
  end
  local first, realm = Id.Parse(plain)
  if not first then return nil end
  if Id.IsWhole(first) then return Id.Key(first, realm) end
  realm = (realm or Id.Realm()):lower()
  local found, preferred = {}, {}
  local function Add(key)
    local name, r = Id.Parse(key)
    if not (name and Id.IsWhole(name)) then return end
    if not Id.Realmless() and (r or Id.Realm()):lower() ~= realm then return end
    if name:lower():sub(1, #first + #Id.Sep()) ~= (first .. Id.Sep()):lower() then return end
    key = Id.Key(name, r)
    if found[key:lower()] then return end
    found[key:lower()] = key
    if prefer and prefer(key) then preferred[#preferred + 1] = key end
  end
  local me = Id.Me()
  if me then Add(me) end
  Load()
  for _, key in pairs(byGUID) do Add(key) end
  local Gd = ns.Money
  if Gd and Gd.db and type(Gd.db.chars) == "table" then
    for _, rec in pairs(Gd.db.chars) do
      if type(rec) == "table" and Readable(rec.n) and Readable(rec.s) then Add(rec.n .. Id.Sep() .. rec.s .. "-" .. (rec.r or "")) end
    end
  end
  if #preferred == 1 then return preferred[1] end
  local only, n = nil, 0
  for _, key in pairs(found) do only, n = key, n + 1 end
  if n == 1 then return only end
  return nil
end

---------------------------------------------------------------------------
-- A table kept per character (this character's entry): by its GUID. An earlier version's entry, under its whole name
-- (with or without its realm), or under a first name alone when that can be told to be this one (Id.Migrate), moved
-- there once. nil while its GUID is not known.
---------------------------------------------------------------------------
function Id.MyKey(tbl)
  local key, guid, whole = Id.Me()
  if not guid then return nil end
  if type(tbl) ~= "table" or tbl[guid] ~= nil then return guid end
  for _, old in ipairs({ key, whole }) do
    if old and tbl[old] ~= nil then
      tbl[guid], tbl[old] = tbl[old], nil
      return guid
    end
  end
  local olds = {}
  for k in pairs(tbl) do
    if Readable(k) and not Id.IsGUID(k) and not Id.IsWhole(k) and Id.Migrate(k) == key then olds[#olds + 1] = k end
  end
  if #olds == 1 then tbl[guid], tbl[olds[1]] = tbl[olds[1]], nil end
  return guid
end

---------------------------------------------------------------------------
-- Clara's own AceDB databases (XToLevel, DynamicCam, WeaponSwingTimer): the older AceDB (Libs/AceDB-3.0) keys a
-- character "Name - Realm" by the game's UnitName, "Lola - " on WoW Forever (its first name alone, its realm name
-- empty): two characters of one first name would share their settings and their character data. Called right after
-- AceDB:New, before the module reads it: this character's parts kept under its whole name instead, "Lola Rose", as the
-- newer AceDB (Libs/AceDB-3.0-39, loaded with DynamicCam or XToLevel) keys it on WoW Forever; what the first name's
-- held (its profile named so, its character data) copied there once, left as it was for the other one.
---------------------------------------------------------------------------
local function DeepCopy(t)
  if type(t) ~= "table" then return t end
  local out = {}
  for k, v in pairs(t) do out[k] = DeepCopy(v) end
  return out
end

function Id.AceKey()
  local _, _, whole = Id.Me()
  if not whole then return nil end
  -- WoW Forever (its regional unique names): the whole name alone, "Lola Rose", as the newer AceDB keys a character
  -- there (Libs/AceDB-3.0-39); the older one's "Lola - " (its realm name empty) moved to it (Id.AceRekey)
  if Id.Surnames() then return whole end
  local realm = GetRealmName and GetRealmName()
  if not Readable(realm) then return nil end
  return whole .. " - " .. realm
end

function Id.AceRekey(db)
  if type(db) ~= "table" or type(db.keys) ~= "table" or type(db.sv) ~= "table" then return end
  local new, old = Id.AceKey(), db.keys.char
  if not new or old == new then return end
  local sv = db.sv
  db.claraFirstNameKey = old
  -- its character data
  if type(sv.char) == "table" and sv.char[new] == nil and type(sv.char[old]) == "table" then sv.char[new] = DeepCopy(sv.char[old]) end
  rawset(db, "char", nil)
  db.keys.char = new
  -- its profile: the one chosen for this whole name; the first time, the first name's (one named after the first name:
  -- its copy, named after the whole name)
  if type(sv.profileKeys) ~= "table" or not db.SetProfile or not db.GetCurrentProfile then return end
  local before = sv.profileKeys[old]
  local chosen, copyFrom = sv.profileKeys[new], nil
  if type(chosen) ~= "string" then
    chosen = db:GetCurrentProfile()
    if chosen == old then
      chosen = new
      if not (type(sv.profiles) == "table" and sv.profiles[new] ~= nil) then copyFrom = old end
    end
  end
  if chosen ~= db:GetCurrentProfile() then db:SetProfile(chosen) end
  if copyFrom and type(sv.profiles) == "table" and sv.profiles[copyFrom] ~= nil and db.CopyProfile then
    pcall(db.CopyProfile, db, copyFrom, true)
  end
  sv.profileKeys[new] = chosen
  sv.profileKeys[old] = before -- (AceDB wrote it under the first name: given back to it as it was)
  -- a profile picked later: kept for the whole name
  if db.RegisterCallback then
    local owner = {}
    db.RegisterCallback(owner, "OnProfileChanged", function(_, d, name)
      if type(name) ~= "string" then return end
      sv.profileKeys[new] = name
      sv.profileKeys[old] = before
    end)
  end
end

---------------------------------------------------------------------------
-- /cl souris: where identity stands (this character, the GUIDs known, the names of earlier versions let go)
---------------------------------------------------------------------------
Id.dropped = {} -- [what] = { names }: entries kept by a first name alone that could not be told, let go this session
function Id.Dropped(what, name)
  Id.dropped[what] = Id.dropped[what] or {}
  table.insert(Id.dropped[what], tostring(name))
end
function Id.Report()
  Load()
  local key, guid = Id.Me()
  local n = 0
  for _ in pairs(byGUID) do n = n + 1 end
  local gone = {}
  for what, list in pairs(Id.dropped) do gone[#gone + 1] = ("%s %d (%s)"):format(what, #list, table.concat(list, ", ")) end
  table.sort(gone)
  local AF = ns.AltFriends
  local held = AF and AF.Held and AF.Held() or {}
  return ("identity: this character %s, its GUID %s, realm %s, world %s, %d characters known by GUID, let go (a first name alone): %s; friends held (their world not known yet): %s"):format(
    tostring(key or "not known yet"), guid and "known" or "not known", Id.Realmless() and "none (WoW Forever names none)" or Id.Realm(),
    tostring(Id.Ruleset() or "not told"), n, #gone > 0 and table.concat(gone, "; ") or "none",
    #held > 0 and (#held .. " (" .. table.concat(held, ", ") .. ")") or "none")
end

-- The gold tracker's characters, its own and the sync's: their GUIDs learned
local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("GROUP_ROSTER_UPDATE")
events:RegisterEvent("PLAYER_TARGET_CHANGED")
events:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
events:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LOGIN" then
    Load()
    local key, guid = Id.Me()
    -- (this character's world, as the game tells it: kept for the player's other characters to know)
    if key then Id.LearnRuleset(key, guid, Id.Ruleset(), true) end
  elseif event == "GROUP_ROSTER_UPDATE" then
    for _, unit in ipairs(Id.GroupUnits()) do Id.OfUnit(unit) end
  elseif event == "PLAYER_TARGET_CHANGED" then
    Id.OfUnit("target")
  else
    Id.OfUnit("mouseover")
  end
end)
