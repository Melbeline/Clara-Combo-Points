-- The world map's place and size from another of the player's accounts through the files (the Windows script brings
-- that account's ClaraSyncDB into ClaraSyncIncoming, its "layout"): taken at login when newer; kept in this account's
-- ClaraSyncDB for the next files. An account that is not the player's (the files only come from the player's own
-- folders, the friend's account left out by the script): nothing to test here beyond the merge.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

local now = time()
ClaraSyncIncoming = { ["WANJ"] = {
  ClaraMoneyDB = { me = "wanjwanj", chars = { ["Bob-"] = { n = "Bob", r = "Forever", c = "WARRIOR", l = 60, m = 5, a = "wanjwanj", at = 100 } } },
  ClaraSyncDB = { key = "0000aaaa0000aaaa", layout = { map = { x = 320, y = 640, s = 0.9, t = now - 50, ref = true } } },
} }
ClaraComboPointsDB = { mapX = 10, mapY = 700, mapScale = 1.2, mapRef = true }
local ns = {}
S.class = "MAGE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
for _ = 1, 50 do if M.timers and #M.timers > 0 then M.RunTimer() end end
if not ns.Sync then out("(no sync in this edition)"); out(""); out("0 failure(s)"); return end
check(ns.sv.mapX == 320 and ns.sv.mapY == 640 and ns.sv.mapScale == 0.9, "the other account's place and size taken at login")
check(ns.sv.mapRef == nil, "it was the reference: this account's box unticked")
local m = ClaraSyncDB.layout and ClaraSyncDB.layout.map
check(m and m.x == 320 and m.t == now - 50 and m.ref == true, "kept in this account's ClaraSyncDB (for its own files)")
out("")
out(fails .. " failure(s)")
