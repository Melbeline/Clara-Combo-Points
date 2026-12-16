-- XToLevel (built in): a middle-button double click on its time to level (the window's clock box, or its LDB timer)
-- counts the session's XP per hour again from now: no XP yet, 0 an hour (not the last session's rate), the time from
-- the double click; the first XP after it, the rate from then on. One click alone, or two too far apart: nothing. Its
-- tooltip tells it. In the editions that have it.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
local realLevel = UnitLevel
function UnitLevel(u) if u == "player" then return 30 end return realLevel(u) end
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
M.Fire("PLAYER_ENTERING_WORLD", true, false)
M.Settle()
local X = rawget(_G, "XToLevel")
if not (X and X.Player and X.Player.TimerMiddleClick) then out("(no XToLevel in this edition)"); out(""); out("0 failure(s)"); return 0 end
X.db.profile.timer.enabled = true
X.db.profile.timer.mode = 1
local t = X.db.char.data.timer
local said = {}
M.now = M.now or 1000
local print0 = print
print = function(s) said[#said + 1] = tostring(s) end

out("== a session going: 5000 XP in an hour")
t.start, t.total, t.xpPerSec = GetTime() - 3600, 5000, 1.2
local mode, _, played, perHour, total = X.Player:GetTimerData()
check(mode == 1 and perHour == 5000 and total == 5000, "5000 XP an hour (" .. tostring(perHour) .. ")")
local box = _G.ClaraXToLevel_AverageFrame_Blocky_PlayerFrameCounterTimer
local up = box and box:GetScript("OnMouseUp")
check(up ~= nil, "the clock box takes the mouse")

out("== one middle click: nothing")
up(box, "MiddleButton")
check(t.total == 5000 and #said == 0, "as it was")
out("== two, 1 second apart: nothing")
M.now = M.now + 1
up(box, "MiddleButton")
check(t.total == 5000 and #said == 0, "as it was")
out("== a double click (0.2 s): counted again from now")
M.now = M.now + 0.2
up(box, "MiddleButton")
check(t.total == 0 and t.fresh == true and math.abs(t.start - GetTime()) < 0.01, "no XP, started now")
check(said[1] and said[1]:find(ns.L.XTL_RESET_DONE, 1, true), "it says so: " .. tostring(said[1]))
M.now = M.now + 600
mode, _, played, perHour, total = X.Player:GetTimerData()
local _, _, _, _, _, warning = X.Player:GetTimerData()
check(mode == 1 and perHour == 0 and total == 0 and warning == 0 and math.abs(played - 600) < 1,
  "10 minutes on, no XP: 0 an hour, no warning (" .. tostring(perHour) .. ", " .. tostring(warning) .. ")")
X.Player:UpdateTimer()
check(t.fresh == true, "still counted from the double click")
out("== XP gained: the rate from the double click")
t.total = 1000
X.Player:UpdateTimer()
mode, _, played, perHour, total = X.Player:GetTimerData()
check(t.fresh == nil and mode == 1 and perHour == 6000 and total == 1000, "1000 XP in 10 minutes: 6000 an hour (" .. tostring(perHour) .. ")")
out("== a right click: its options, no reset")
local opened
local Open = X.Config.Open
X.Config.Open = function(_, what) opened = what end
X.db.profile.general.allowSettingsClick = true
up(box, "RightButton")
up(box, "RightButton")
X.Config.Open = Open
check(opened == "Timer" and t.total == 1000, "its Timer options; nothing reset")
out("== its LDB timer: the same double click")
local ldb = X.LDB and X.LDB.timerObject
if ldb and ldb.OnClick then
  M.now = M.now + 5
  ldb:OnClick("MiddleButton"); M.now = M.now + 0.1; ldb:OnClick("MiddleButton")
  check(t.total == 0 and t.fresh == true, "counted again")
else
  out("  (no LDB timer)")
end
out("== the tooltip tells it")
local footer
local Show = X.Tooltip.Show
X.Tooltip.Show = function(_, _, _, _, _, f) footer = f end
X.db.profile.averageDisplay.tooltip = true
X.AverageFrameAPI.Blocky.isMoving = nil
X.AverageFrameAPI.Blocky:ShowTooltip("timer")
X.Tooltip.Show = Show
check(footer and footer:find(ns.L.XTL_RESET_HINT, 1, true), "its footer: " .. tostring(footer))
print = print0
out(string.format("\n%d failure(s)", fails))
return fails
