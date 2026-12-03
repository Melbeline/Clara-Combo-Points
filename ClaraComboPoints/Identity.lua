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
function Id.Surnames()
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

-- A name as the game or a person writes it ("Lia Moon-Realm", "Lia Moon", "Lia-Realm", a link's colours around it):
-- its name part, spaces made one, and its realm without spaces (nil when not given)
function Id.Parse(text)
  if not Readable(text) then return nil end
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
function Id.IsWhole(text)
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
  realm = given or (Readable(realm) and (realm:gsub("%s", ""))) or Id.Realm()
  if realm == "" then return nil end -- (the realm not told yet, at the login: no key till it is)
  return name .. "-" .. realm
end

-- A key's whole name ("Lia Moon") and its realm
function Id.Name(key)
  local name = Id.Parse(key)
  return name
end
function Id.RealmOf(key)
  local _, realm = Id.Parse(key)
  return realm
end

-- Two keys (or whole names) of one character: the same whole name and realm, whatever the case
function Id.Same(a, b)
  if not (Readable(a) and Readable(b)) then return false end
  local an, ar = Id.Parse(a)
  local bn, br = Id.Parse(b)
  if not (an and bn) or an:lower() ~= bn:lower() then return false end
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
    if (r or Id.Realm()):lower() ~= realm then return end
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
-- Clara's own AceDB databases (XToLevel, DynamicCam, WeaponSwingTimer): AceDB keys a character "Name - Realm" by the
-- game's UnitName, its first name alone on WoW Forever (or its whole name, as the game's name settings show it): two
-- characters of one first name would share their settings and their character data. Called right after AceDB:New,
-- before the module reads it: this character's parts kept under "First Surname - Realm" instead; what the first
-- name's held (its profile named so, its character data) copied there once, left as it was for the other one.
---------------------------------------------------------------------------
local function DeepCopy(t)
  if type(t) ~= "table" then return t end
  local out = {}
  for k, v in pairs(t) do out[k] = DeepCopy(v) end
  return out
end

function Id.AceKey()
  local _, _, whole = Id.Me()
  local realm = GetRealmName and GetRealmName()
  if not (whole and Readable(realm)) then return nil end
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
  return ("identity: this character %s, its GUID %s, %d characters known by GUID, let go (a first name alone): %s"):format(
    tostring(key or "not known yet"), guid and "known" or "not known", n, #gone > 0 and table.concat(gone, "; ") or "none")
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
    Id.Me()
  elseif event == "GROUP_ROSTER_UPDATE" then
    for _, unit in ipairs(Id.GroupUnits()) do Id.OfUnit(unit) end
  elseif event == "PLAYER_TARGET_CHANGED" then
    Id.OfUnit("target")
  else
    Id.OfUnit("mouseover")
  end
end)
