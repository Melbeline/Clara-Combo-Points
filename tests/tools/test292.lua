-- The friends list's characters in the player's group (AltFriends.lua): one there and connected is online, the game's
-- own word, whatever else Clara thought (the gold tracker taking it for one of this account's characters, its account
-- taken for busy, the server's silence); there but disconnected: offline; out of the group: as before. Accented names
-- (Inès) found by their whole name. /cl souris says what each word says.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { xtolevel = false, leatrix = false, dynamiccam = false } }
GetNormalizedRealmName = function() return "Forever" end
-- the gold tracker taking Inès Vale, wrongly, for one of this account's characters
ClaraMoneyDB = { me = "acc1", accounts = { acc1 = { n = "ICKSTU", at = 1 } },
  chars = { ["Inès Vale-Forever"] = { n = "Inès", s = "Vale", r = "Forever", c = "MAGE", l = 20, m = 5, a = "acc1", at = 300, g = "Player-1-0000OLD1" } } }
local grouped, connected = false, true
IsInGroup = function() return grouped end
IsInRaid = function() return false end
GetNumGroupMembers = function() return grouped and 2 or 0 end
local oldExists, oldPlayer, oldNames, oldName = UnitExists, UnitIsPlayer, UnitNameUnmodified, UnitName
UnitExists = function(u) if u == "party1" then return grouped end return oldExists and oldExists(u) end
UnitIsPlayer = function(u) if u == "party1" then return true end return oldPlayer and oldPlayer(u) end
UnitNameUnmodified = function(u) if u == "party1" then return "Inès", "Vale" end if oldNames then return oldNames(u) end return oldName(u) end
UnitIsConnected = function(u) if u == "party1" then return connected end return true end
local oldGUID = UnitGUID
UnitGUID = function(u) if u == "party1" or u == "target" then return "Player-1-0000NEW2" end return oldGUID and oldGUID(u) end
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
for _ = 1, 30 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end
local W = ns.AltFriends
if not (W and W.InGroup) then out("(not in this version)"); out(""); out("0 failure(s)"); return end
W.Add("Inès Vale")
check(W.OnThisAccount("Inès Vale"), "(the gold tracker wrongly takes her for one of this account's characters)")
check(W.Online("Inès Vale") == false, "out of the group: offline, as Clara thought")
out("== in the group and connected: online, whatever else says")
grouped = true
M.Fire("GROUP_ROSTER_UPDATE")
check(W.InGroup("Inès Vale") == true, "found in the group by her whole name, accents and all")
check(W.Online("Inès Vale") == true and W.Known("Inès Vale") and W.Heard("Inès Vale"), "online")
local report = table.concat(W.BnetReport(), "\n")
check(report:find("in the group: Inès Vale, connected true; shown online true; this account's false", 1, true) ~= nil, "/cl souris says each word")
out("== in the group, disconnected: offline")
connected = false
M.Fire("UNIT_CONNECTION", "party1", false)
check(W.Online("Inès Vale") == false, "offline")
out("== seen in the world while this account plays: not one of this account's (the old one deleted, a new one made elsewhere)")
check(not W.OnThisAccount("Inès Vale"), "no longer taken for one of this account's")
check(ns.Money.db.chars["Inès Vale-Forever"] == nil and ns.Money.db.gone["Inès Vale-Forever"] ~= nil, "the old one's gold record let go (another GUID)")
check(not (ns.sv.accountChars or {})["inès vale"], "nor among this account's characters")
check(table.concat(W.BnetReport(), "\n"):find("seen in the world (the old one let go): Inès Vale", 1, true) ~= nil, "/cl souris says so")
out("== out of the group again: asked like any other, never ruled out")
grouped, connected = false, true
M.Fire("GROUP_ROSTER_UPDATE")
check(W.InGroup("Inès Vale") == nil and not W.Elsewhere("Inès Vale"), "not in the group; not ruled out any more")
W.SetVerdict("inès vale", true, true)
check(W.Online("Inès Vale") == true, "the server's answer heard: online")
out("== the same from a sighting alone (aimed at), out of the group")
ns.Money.db.chars["Zoé Pin-Forever"] = { n = "Zoé", s = "Pin", r = "Forever", c = "MAGE", l = 20, m = 5, a = "acc1", at = 300 }
W.Add("Zoé Pin")
M.Frame(0.1) -- (a frame later: the accounts' index made again)
check(W.OnThisAccount("Zoé Pin"), "(taken for one of this account's)")
local oldNames2 = UnitNameUnmodified
UnitNameUnmodified = function(u) if u == "target" then return "Zoé", "Pin" end return oldNames2(u) end
local oldPlayer2 = UnitIsPlayer
UnitIsPlayer = function(u) if u == "target" then return true end return oldPlayer2(u) end
M.Fire("PLAYER_TARGET_CHANGED")
check(not W.OnThisAccount("Zoé Pin") and ns.Money.db.chars["Zoé Pin-Forever"] == nil, "aimed at in the world: let go")
out("== this account's own characters never let go by a sighting of the one played")
check(not W.Forsake(UnitName("player")), "the character played: never")
out("")
out(fails .. " failure(s)")
