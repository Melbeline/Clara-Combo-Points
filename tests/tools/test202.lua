-- Who a character is (Identity.lua): its whole name, first name and surname together, with its realm, and its GUID;
-- never its first name alone. Two characters of one first name (Lia Moon, Lia Love) told apart by their GUIDs; a
-- sender named by its first name alone made whole by its GUID, else unknown; Clara's messages taken only by a whole
-- name that fits the sender (and, on the group's channels, a member of that GUID); a renamed character kept by its
-- GUID; keys of earlier versions by a first name alone moved only when they can be told.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false,
  leatrix = false, nodesight = false, wst = false, dynamiccam = false, dialogkey = false, xtolevel = false, minimapdrawer = false,
  classicui = false, tullarange = false, tooltipanchor = false, names = false } }
local now = 1800000000
time = function() return now end
GetNormalizedRealmName = function() return "Forever" end
Constants = Constants or {}
Constants.CharacterNameSeparatorConsts = { CHARACTERNAME_SURNAME_SEPARATOR = " ", CHARACTERNAME_REALMNAME_SEPARATOR = "-" }
local oldName = UnitName
function UnitName(u) if u == "player" then return "Elle" end return oldName(u) end
function UnitNameUnmodified(u)
  if u == "player" then return "Elle", "Woods" end
  local x = S.units and S.units[u]
  if x then return x.name, x.surname end
end
-- the game's record of a GUID: Lia Love's whole name (Player-3); another's first name alone (Player-9)
GetPlayerInfoByGUID = function(guid)
  if guid == "Player-3" then return "Mage", "MAGE", "Human", "Human", 3, "Lia Love", "" end
  if guid == "Player-9" then return "Mage", "MAGE", "Human", "Human", 3, "Lia", "" end
end
ClaraMoneyDB = { me = "acc1", accounts = { acc1 = { n = "ICKSTU", at = 1 } },
  chars = { ["Gus Gray-Forever"] = { n = "Gus", s = "Gray", r = "Forever", c = "MAGE", l = 20, m = 5, a = "acc1", g = "Player-5", at = 300 } } }
S.class = "ROGUE"; S.locale = "enUS"
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
local Id = ns.Id

out("== names")
check(Id.Surnames(), "WoW Forever: names have surnames")
check(not Id.IsWhole("Lia"), "a first name alone is not whole")
check(Id.IsWhole("Lia Moon") and Id.IsWhole("Lia Moon-Forever"), "first name and surname are")
check(Id.Key("Lia") == nil and Id.Key("Lia-Forever") == nil, "no key for a first name alone")
check(Id.Key("Lia Moon") == "Lia Moon-Forever", "the key of a whole name: its realm added")
check(Id.Key("Lia  Moon-Other") == "Lia Moon-Other", "its realm kept, spaces made one")
check(Id.Same("lia moon-forever", "Lia Moon"), "the same character whatever the case")
check(not Id.Same("Lia Moon", "Lia Love"), "two characters of one first name: two")
check(not Id.Same("Lia Moon", "Mia Moon"), "two characters of one surname: two")
check(Id.Whole("Lia", "Moon") == "Lia Moon" and Id.Whole("Lia") == nil, "whole from its parts, nil without the surname")

out("== this character")
local key, guid, whole = Id.Me()
check(key == "Elle Woods-Forever" and guid == "Player-1" and whole == "Elle Woods", "this character: " .. tostring(key) .. " " .. tostring(guid))
check(Id.IsMe("Elle Woods") and Id.IsMe("Player-1") and not Id.IsMe("Elle-Forever"), "is me: by its whole name or its GUID, never its first name")

out("== units and GUIDs")
S.units = { party1 = { name = "Lia", surname = "Moon", guid = "Player-2", player = true } }
GetNumSubgroupMembers = function() return 1 end
IsInGroup = function() return true end
check(Id.OfUnit("party1") == "Lia Moon-Forever", "a unit: its whole name (UnitNameUnmodified)")
check(Id.OfGUID("Player-2") == "Lia Moon-Forever", "its GUID learned")
check(Id.OfSender("Lia-Forever", "Player-2") == "Lia Moon-Forever", "a sender by its first name: made whole by its GUID")
check(Id.OfSender("Lia-Forever", "Player-3") == "Lia Love-Forever", "the other Lia (another GUID): the game's record of it")
check(Id.OfSender("Lia-Forever", nil) == nil, "a first name alone, no GUID: unknown")
check(Id.OfSender("Lia-Forever", "Player-9") == nil, "a GUID whose record gives the first name alone: unknown")
check(Id.OfSender("Lia Moon-Forever", nil) == "Lia Moon-Forever", "a sender by its whole name")
check(Id.GUIDOf("Lia Moon") == "Player-2" and Id.GUIDOf("Lia Love") == "Player-3", "each one's GUID")
check(Id.OfGUID("Player-5") == "Gus Gray-Forever", "the gold tracker's characters: their GUIDs known")
check(type(ClaraComboPointsDB.ids) == "table" and ClaraComboPointsDB.ids["Player-2"] and ClaraComboPointsDB.ids["Player-2"].k == "Lia Moon-Forever",
  "GUIDs kept between sessions")

out("== Clara's messages")
check(Id.Agrees("Lia-Forever", "Lia Moon") and Id.Agrees("Lia Moon-Forever", "Lia Moon"), "the sender's name fits the whole name")
check(not Id.Agrees("Liam-Forever", "Lia Moon") and not Id.Agrees("Bob", "Lia Moon"), "another's does not")
check(Id.FromMessage("Lia-Forever", "Lia Moon", "Player-2", "PARTY") == "Lia Moon-Forever", "a member's message: by its whole name")
check(Id.FromMessage("Lia-Forever", "Lia Moon", "Player-7", "PARTY") == nil, "a member's whole name with another GUID: turned away")
check(Id.FromMessage("Lia-Forever", "Lia Love", "Player-3", "PARTY") == nil, "a whole name of no member, on the group's channel: turned away")
check(Id.FromMessage("Lia-Forever", nil, nil, "PARTY") == nil, "no whole name (an older Clara): turned away")
check(Id.FromMessage("Lia-Forever", "Lia", nil, "WHISPER") == nil, "a first name alone: turned away")
check(Id.FromMessage("Bob-Forever", "Lia Moon", nil, "WHISPER") == nil, "a whole name not its sender's: turned away")
local k2, g2 = Id.FromMessage("Lia-Forever", "Lia Love", "Player-3", "WHISPER")
check(k2 == "Lia Love-Forever" and g2 == "Player-3", "a whisper: its whole name and GUID")
local stamped = Id.Stamp({ x = 1 })
check(stamped.w == "Elle Woods" and stamped.g == "Player-1", "this character's messages say its whole name and GUID")

out("== renamed, made again")
Id.Learn("Lia Sun-Forever", "Player-2")
check(Id.OfGUID("Player-2") == "Lia Sun-Forever" and Id.GUIDOf("Lia Moon") == nil, "renamed: its GUID under the new name")
Id.Learn("Lia Love-Forever", "Player-8")
check(Id.GUIDOf("Lia Love") == "Player-8", "made again under its name: the new GUID")

out("== keys of earlier versions")
check(Id.Migrate("Elle-Forever") == "Elle Woods-Forever", "this character's first-name key: its whole name")
check(Id.Migrate("Gus-Forever") == "Gus Gray-Forever", "the one Gus known: his")
check(Id.Migrate("Lia-Forever") == nil, "two Lias known: none (it cannot be told)")
check(Id.Migrate("Lia-Forever", nil, function(k) return k == "Lia Sun-Forever" end) == "Lia Sun-Forever", "the preferred one of them")
check(Id.Migrate("Lia-Forever", "Player-8") == "Lia Love-Forever", "by its GUID")
check(Id.Migrate("Zed-Forever") == nil, "no one known: none")

out("== WoW Forever names no realm (GetRealmName() \"\" the whole session)")
do
  local realm = GetNormalizedRealmName
  GetNormalizedRealmName = function() return "" end
  local oldRealmName = GetRealmName
  GetRealmName = function() return "" end
  check(Id.Realmless(), "no realm")
  check(Id.Key("Lia Moon") == "Lia Moon-", "a whole name's key: \"Lia Moon-\"")
  check(Id.Key("Lia Moon-Forever") == "Lia Moon-", "an older key with its realm: the same character, \"Lia Moon-\"")
  check(Id.Key("Lia") == nil and Id.Key("Lia-") == nil, "a first name alone: still no one's")
  check(Id.Same("Lia Moon-", "lia moon-CAMWOWEU5Realm7PvE"), "the same character with or without an older realm")
  GetNormalizedRealmName, GetRealmName = realm, oldRealmName
end
check(Id.IsMe(UnitGUID("player")) and not Id.IsMe("Player-1-00000BAD"), "this character by the game's GUID for it; another GUID: not")

out("== elsewhere (no surnames)")
GetBuildInfo = function() return "1.15.8", "60000", "Oct 1 2025", 11508 end
check(not Id.Surnames() and Id.IsWhole("Lia") and Id.Key("Lia") == "Lia-Forever", "a name alone is whole")

out("")
out(fails .. " failure(s)")
