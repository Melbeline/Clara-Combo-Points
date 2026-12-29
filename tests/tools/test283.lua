-- The profession cooldowns' settings shared between the owner's accounts (ProfCooldowns.lua, Sync.lua kind "k"): a timer
-- made, a cooldown unticked: given to the others (ClaraSyncDB for the files, live); another of the owner's accounts'
-- newer settings: taken. Anyone else's account: the account's own settings only, nothing given or taken.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

S.class = "MAGE"; S.locale = "enUS"
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
for _ = 1, 50 do if M.timers and #M.timers > 0 then M.RunTimer() end end
local Sy, P = ns.Sync, ns.ProfCD
if not (Sy and Sy.db) then out("(no sync in this edition: the settings are the account's)"); out(""); out("0 failure(s)"); return end
local owner = true
ns.OwnersAccount = function() return owner end
local touched = {}
Sy.Touched = function(kind, key) touched[#touched + 1] = kind .. ":" .. key end

out("== the owner's account: a timer made, given to the others")
P.SetTimers({ { s = 3 * 3600, c = "ff0000", u = "h" } })
local pc = Sy.db.pcd
check(pc and pc.timers and pc.timers[1].s == 3 * 3600 and pc.timers[1].c == "ff0000", "kept in ClaraSyncDB (the files)")
check(touched[#touched] == "k:pcd", "sent live")
P.SetShown("s17187", false)
check(Sy.db.pcd.hidden and Sy.db.pcd.hidden.s17187 == true, "a cooldown unticked: given too")
out("== another of the owner's accounts' newer settings: taken")
Sy.Apply("k", "pcd", { timers = { { s = 7200, c = "00ff00", u = "m" } }, hidden = { s11479 = true } }, Sy.db.pcd.t + 10)
check(ns.sv.profCdTimers and ns.sv.profCdTimers[1].s == 7200 and ns.sv.profCdTimers[1].c == "00ff00", "its timers taken")
check(ns.sv.profCooldownsHidden and ns.sv.profCooldownsHidden.s11479 and not ns.sv.profCooldownsHidden.s17187, "its unticked cooldowns taken")
Sy.Apply("k", "pcd", { timers = {} }, Sy.db.pcd.t - 5)
check(#ns.sv.profCdTimers == 1, "an older one: left aside")
out("== someone else's account: the account's own, nothing given or taken")
owner = false
local before = Sy.db.pcd.t
touched = {}
P.SetTimers({ { s = 600, c = "0000ff", u = "m" } })
check(Sy.db.pcd.t == before and #touched == 0, "nothing given")
local mine = ns.sv.profCdTimers[1].c
Sy.Apply("k", "pcd", { timers = { { s = 60, c = "abcdef", u = "m" } } }, before + 100)
check(ns.sv.profCdTimers[1].c == mine, "nothing taken")
out("")
out(fails .. " failure(s)")
