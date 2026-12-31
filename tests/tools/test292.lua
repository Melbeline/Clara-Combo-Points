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
  chars = { ["Inès Vale-Forever"] = { n = "Inès", s = "Vale", r = "Forever", c = "MAGE", l = 20, m = 5, a = "acc1", at = 300 } } }
local grouped, connected = false, true
IsInGroup = function() return grouped end
IsInRaid = function() return false end
GetNumGroupMembers = function() return grouped and 2 or 0 end
local oldExists, oldPlayer, oldNames, oldName = UnitExists, UnitIsPlayer, UnitNameUnmodified, UnitName
UnitExists = function(u) if u == "party1" then return grouped end return oldExists and oldExists(u) end
UnitIsPlayer = function(u) if u == "party1" then return true end return oldPlayer and oldPlayer(u) end
UnitNameUnmodified = function(u) if u == "party1" then return "Inès", "Vale" end if oldNames then return oldNames(u) end return oldName(u) end
UnitIsConnected = function(u) if u == "party1" then return connected end return true end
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
check(report:find("in the group: Inès Vale, connected true; shown online true; this account's true", 1, true) ~= nil, "/cl souris says each word")
out("== in the group, disconnected: offline")
connected = false
M.Fire("UNIT_CONNECTION", "party1", false)
check(W.Online("Inès Vale") == false, "offline")
out("== out of the group again: as before")
grouped, connected = false, true
M.Fire("GROUP_ROSTER_UPDATE")
check(W.InGroup("Inès Vale") == nil and W.Online("Inès Vale") == false, "as before")
out("")
out(fails .. " failure(s)")
