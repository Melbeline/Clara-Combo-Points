-- Item comparison (ItemCompare.lua): the game's alwaysCompareItems switched in one click on the module's card; off by
-- default (0: Shift to compare), the box's choice put back at each login.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
M.cvars.alwaysCompareItems = "1" -- (set by hand before)
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
for _ = 1, 100 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end
check(M.cvars.alwaysCompareItems == "0", "by default: 0 at the login (" .. tostring(M.cvars.alwaysCompareItems) .. ")")
local sw = ns.qolSwitches and ns.qolSwitches.itemcompare
check(type(sw) == "table" and sw[1] and sw[1].label == "ICMP_SW_ALWAYS", "its box on the module's card")
check(sw and sw[1].get() == false, "unticked")
sw[1].set(true)
check(M.cvars.alwaysCompareItems == "1" and sw[1].get() == true, "ticked: 1 at once")
M.cvars.alwaysCompareItems = "0" -- (changed elsewhere)
ns.ItemCompareApply()
check(M.cvars.alwaysCompareItems == "1", "put back as the box says")
sw[1].set(false)
check(M.cvars.alwaysCompareItems == "0", "unticked: 0")
check(ns.L.QOL_NAV_ITEMCOMPARE == "Item comparison" and ns.L.ICMP_SW_ALWAYS == "Always compare items", "its texts")
out("")
out(fails .. " failure(s)")
return fails
