-- Profession cooldowns: the timers coloring when it is ready again, on Clara's page (under the cooldowns' list, while
-- the option is ticked). At first: Timer 1 12 hours orange, Timer 2 6 hours yellow, Timer 3 1 hour light yellow. Each:
-- its color's swatch (the game's color picker, Cancel puts it back), a slider 0-96 hours and a box with the same number
-- (either changes the other), Hours or Minutes (what both count in: the slider 0-5760 minutes), a red cross deleting it
-- after a yes; "Add timer" (10 at most). Saved at once (sv.profCdTimers); the tooltip's color follows.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "71427", "Dec 14 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false,
  leatrix = false, nodesight = false, wst = false, dynamiccam = false, dialogkey = false, xtolevel = false, minimapdrawer = false,
  classicui = false, tullarange = false, tooltipanchor = false, fishing = false } }
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
local P = ns.ProfCD
if not (P and P.Timers) then out("(no profession cooldowns in this version)"); out(""); out("0 failure(s)"); return end
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD", true, false)

out("== at first: the three timers")
local t = P.Timers()
check(#t == 3 and t[1].s == 12 * 3600 and t[1].c == "ff8040" and t[2].s == 6 * 3600 and t[2].c == "ffff00" and t[3].s == 3600
  and t[3].c == "f2e6b3", "12 h orange, 6 h yellow, 1 h light yellow")
check(ns.sv.profCdTimers == nil, "nothing saved yet")
check(P.AtColor(13 * 3600) == "ff9d9d9d" and P.AtColor(12 * 3600) == "ffff8040" and P.AtColor(7 * 3600) == "ffff8040"
  and P.AtColor(6 * 3600) == "ffffff00" and P.AtColor(3601) == "ffffff00" and P.AtColor(3600) == "fff2e6b3"
  and P.AtColor(60) == "fff2e6b3", "the colors by the time left")

out("== Clara's page")
SettingsPanel:SetSize(640, 560)
-- (its own page: Economy and professions > Profession cooldowns; its widgets kept on Clara's page's table)
M.ShowSettingsPage(ns.themePages["economy.profcd"].category)
local page = ns.settingsCategory.frame
local groups = page.profCooldownTimers
local function ShownGroups() local n = 0 for _, g in ipairs(groups or {}) do if g.name:IsShown() then n = n + 1 end end return n end
check(groups and ShownGroups() == 3, "three timers shown (" .. ShownGroups() .. ")")
local g1, g2, g3 = groups[1], groups[2], groups[3]
check(g1.name:GetText() == "Timer 1" and g3.name:GetText() == "Timer 3", "named Timer 1, Timer 3")
check(g1.edit:GetText() == "12" and g2.edit:GetText() == "6" and g3.edit:GetText() == "1", "the boxes: 12, 6, 1")
local lo, hi = g1.slider:GetMinMaxValues()
check(lo == 0 and hi == 96 and g1.slider:GetValue() == 12, "the slider: 0 to 96 hours, at 12")
check(g1.hours._locked and not g1.minutes._locked, "Hours chosen")
M.ResetLayout()
local _, b1 = M.AbsRect(g1.swatch)
local _, b2 = M.AbsRect(g2.swatch)
local sl = M.AbsRect(g1.slider); local el = M.AbsRect(g1.edit); local hl = M.AbsRect(g1.hours); local ml = M.AbsRect(g1.minutes)
check(b2 < b1 and sl < el and el < hl and hl < ml, "one under the other; swatch, slider, box, Hours, Minutes in a row")

out("== the slider moves: the box follows, saved, the tooltip's color too")
g1.slider:SetValue(20)
check(g1.edit:GetText() == "20" and ns.sv.profCdTimers and ns.sv.profCdTimers[1].s == 20 * 3600, "20 hours, saved")
check(P.AtColor(19 * 3600) == "ffff8040", "19 hours left: orange now")
out("== a number typed in the box: the slider follows")
g2.edit:SetText("8")
g2.edit:GetScript("OnEnterPressed")(g2.edit)
check(g2.slider:GetValue() == 8 and P.Timers()[2].s == 8 * 3600, "8 hours")
g2.edit:SetText("200")
g2.edit:GetScript("OnEnterPressed")(g2.edit)
check(g2.edit:GetText() == "96" and g2.slider:GetValue() == 96, "200: 96 at most")
g2.edit:SetText("1,5")
g2.edit:GetScript("OnEnterPressed")(g2.edit)
check(P.Timers()[2].s == 5400 and g2.edit:GetText() == "1.5", "1,5: an hour and a half (" .. g2.edit:GetText() .. ")")
g2.edit:SetText("abc")
g2.edit:GetScript("OnEnterPressed")(g2.edit)
check(P.Timers()[2].s == 5400 and g2.edit:GetText() == "1.5", "not a number: as it was")
out("== Minutes: the box and the slider count in minutes")
g2.minutes:Click()
lo, hi = g2.slider:GetMinMaxValues()
check(g2.edit:GetText() == "90" and hi == 5760 and g2.slider:GetValue() == 90 and g2.minutes._locked and not g2.hours._locked,
  "90 minutes, the slider to 5760")
g2.slider:SetValue(45)
check(P.Timers()[2].s == 45 * 60 and P.Timers()[2].u == "m" and g2.edit:GetText() == "45", "45 minutes")
g2.hours:Click()
check(g2.edit:GetText() == "0.75", "back in hours: 0.75")

out("== its color: the game's color picker")
g3.swatch:Click()
M.PickColor(0, 1, 0)
check(P.Timers()[3].c == "00ff00", "picked green: saved")
M.PickerCancel()
check(P.Timers()[3].c == "f2e6b3", "Cancel: its color back")
g3.swatch:Click()
M.PickColor(0, 0, 1)
M.PickerOkay()
check(P.Timers()[3].c == "0000ff" and P.AtColor(50 * 60) == "ff0000ff", "picked blue, Okay: the tooltip's color (50 minutes left)")
check(P.AtColor(60) == "ffffff00", "a minute left: Timer 2's (45 minutes) yellow, the shortest")

out("== Add timer")
page.profCooldownAddTimer:Click()
check(#P.Timers() == 4 and ShownGroups() == 4 and groups[4].name:GetText() == "Timer 4", "Timer 4 added")
for _ = 5, 10 do page.profCooldownAddTimer:Click() end
check(#P.Timers() == 10 and not page.profCooldownAddTimer:IsShown(), "10 at most: the button gone")

out("== the red cross: asked first")
groups[2].delete:Click()
check(M.popup and M.popup.text == "Delete timer 2?", "asked: " .. tostring(M.popup and M.popup.text))
M.PopupClick(2)
check(#P.Timers() == 10, "No: kept")
groups[2].delete:Click()
M.PopupClick(1)
local left = P.Timers()
check(#left == 9 and left[1].s == 20 * 3600 and left[2].c == "0000ff" and ShownGroups() == 9 and page.profCooldownAddTimer:IsShown(),
  "Yes: Timer 2 gone, the others moved up, Add timer back")
check(groups[2].name:GetText() == "Timer 2" and groups[2].edit:GetText() == "1", "the next one is Timer 2 now")
for _ = 1, 9 do groups[1].delete:Click(); M.PopupClick(1) end
check(#P.Timers() == 0 and ShownGroups() == 0 and type(ns.sv.profCdTimers) == "table", "all deleted: none (kept so)")
check(P.AtColor(60) == "ff9d9d9d", "always grey")
check(ns:ProfCooldownsReport():find("timers none", 1, true), "/cl souris says so")

out("== the option unticked: the timers hidden")
local main = page.profCooldowns
main:SetChecked(false); main:GetScript("OnClick")(main)
check(not page.profCooldownAddTimer:IsVisible(), "hidden")
main:SetChecked(true); main:GetScript("OnClick")(main)
check(page.profCooldownAddTimer:IsVisible(), "back")
out("")
out(fails .. " failure(s)")
return fails
