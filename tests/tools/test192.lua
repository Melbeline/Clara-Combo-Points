-- The main action bar's page arrows and number on its right, as in Classic 1.15.9 (PageArrows.lua): moved there by
-- default once the world is shown (and after Edit Mode lays the bar out), out of combat only; the box unticked: back
-- to the game's own place, on its left.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, classicui = false, tullarange = false, names = false, tooltipanchor = false } }
MainActionBar = CreateFrame("Frame", "MainActionBar", UIParent)
MainActionBar:SetSize(500, 50)
MainActionBar.ActionBarPageNumber = CreateFrame("Frame", nil, MainActionBar)
MainActionBar.ActionBarPageNumber:SetPoint("BOTTOMRIGHT", MainActionBar, "BOTTOMLEFT", -4, 9) -- (the game's)
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
if not ns.PageArrowsPlace then out("(no page arrows in this version)"); out(""); out("0 failure(s)"); return end
local function Run() for _ = 1, 80 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end end
local page = MainActionBar.ActionBarPageNumber
local function Where() local p, rel, rp, x, y = page:GetPoint(1) return ("%s %s %s %s %s"):format(p, rel == MainActionBar and "bar" or tostring(rel), rp, x, y) end

out("== by default: on the bar's right")
M.Fire("PLAYER_ENTERING_WORLD", true, false)
Run()
check(Where() == "BOTTOMLEFT bar BOTTOMRIGHT -5 9", "after the 12th button: " .. Where())
check(ns:PageArrowsRight(), "its box ticked by default")

out("== unticked: the game's own place")
ns:SetPageArrowsRight(false)
check(Where() == "BOTTOMRIGHT bar BOTTOMLEFT -4 9" and ClaraComboPointsDB.pageArrowsRight == false, "on the bar's left again: " .. Where())

out("== in a fight: once it is over")
S.inCombat = true
ns:SetPageArrowsRight(true)
check(Where() == "BOTTOMRIGHT bar BOTTOMLEFT -4 9", "not moved in the fight")
S.inCombat = false
M.Fire("PLAYER_REGEN_ENABLED")
check(Where() == "BOTTOMLEFT bar BOTTOMRIGHT -5 9" and ClaraComboPointsDB.pageArrowsRight == nil, "the fight over: on the right")

out("== Edit Mode lays the bar out again: put back on the right")
page:ClearAllPoints(); page:SetPoint("BOTTOMRIGHT", MainActionBar, "BOTTOMLEFT", -4, 9)
M.Fire("EDIT_MODE_LAYOUTS_UPDATED")
Run()
check(Where() == "BOTTOMLEFT bar BOTTOMRIGHT -5 9", "on the right")

out("")
out(fails .. " failure(s)")
