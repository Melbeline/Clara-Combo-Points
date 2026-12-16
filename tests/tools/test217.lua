-- Shift + left click on the micro menu's Talents button switches to the other specialization (SpecSwap.lua): the first
-- while the second is active, the second while the first is, without the talent window; only once dual spec is unlocked
-- (the game's GetNumSpecGroups), never in a fight (the game's message instead); every other click stays the game's
-- (Shift let go, the right button, Ctrl or Alt held too); the box in the options turns it off
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "71427", "Dec 14 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, classicui = false, tullarange = false, names = false, tooltipanchor = false } }

local ns = {}
S.class = "ROGUE"; S.locale = "enUS"; S.level = 60
S.specGroups = 2; S.activeSpecGroup = 2 -- (dual spec unlocked, the second one active: the user's screen)
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")

-- the micro menu's Talents button, where the game puts it; its own click counted
local tb = TalentMicroButton
tb:SetSize(32, 40); tb:ClearAllPoints(); tb:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -300, 2); tb:Show()
tb.tooltipText = "Talents (N)"
local gameClicks = 0
tb:SetScript("OnClick", function() gameClicks = gameClicks + 1 end)
local elsewhere = CreateFrame("Frame", nil, UIParent); elsewhere:SetSize(40, 40); elsewhere:SetPoint("CENTER")
local errors = {}
UIErrorsFrame.AddMessage = function(_, text) errors[#errors + 1] = text end
ERR_NOT_IN_COMBAT = "You can't do that while in combat"
-- (the game's names of the two specializations, its talent window's tabs; "" for a client without them)
DUAL_SPEC_PRIMARY, DUAL_SPEC_SECONDARY = "", ""

local over = ClaraSpecSwapButton
local function Mods(shift, ctrl, alt)
  M.shift, M.ctrl, M.alt = shift or false, ctrl or false, alt or false
  M.Fire("MODIFIER_STATE_CHANGED", "LSHIFT", shift and 1 or 0)
end
local function Lies()
  if not over:IsShown() then return false end
  M.ResetLayout()
  local l1, b1, w1, h1 = M.AbsRect(over)
  local l2, b2, w2, h2 = M.AbsRect(tb)
  return math.abs(l1 - l2) < .5 and math.abs(b1 - b2) < .5 and math.abs(w1 - w2) < .5 and math.abs(h1 - h2) < .5
end
local function Switches() return table.concat(M.specSwitches or {}, ",") end

out("== Shift held, the mouse elsewhere: nothing")
M.CursorOn(elsewhere)
Mods(true)
check(not over:IsShown(), "no button over Talents while the mouse is not on it")

out("== the mouse comes onto Talents with Shift held")
M.CursorOn(tb)
M.Frame(0.06)
check(Lies(), "laid exactly over the Talents button")
check(M.PassesThrough(over, "RightButton") and M.PassesThrough(over, "MiddleButton") and not M.PassesThrough(over, "LeftButton"),
  "the right and the middle click go through to the game's button; the left one is its own")
over._scripts.OnEnter(over)
local lines = GameTooltip._lines or {}
check(GameTooltip:IsOwned(over) and lines[1] == "Talents (N)" and lines[2] == "Shift + left click: activate Specialization 1",
  "its tooltip: the game's title, then what the click does (" .. table.concat(lines, " | ") .. ")")

out("== Shift + left click, the second specialization active: the first one")
M.specSwitches = {}
M.Press(over, "LeftButton")
check(Switches() == "1", "the game's switch to specialization 1 (" .. Switches() .. ")")
check(gameClicks == 0, "the game's own click not run: no talent window")
over._scripts.OnMouseUp(over, "LeftButton")
check(tb:GetButtonState() == "NORMAL", "the game's button back to its state after the press")

out("== the first active: the second one")
S.activeSpecGroup = 1
M.Fire("ACTIVE_TALENT_GROUP_CHANGED", 1, 2)
lines = GameTooltip._lines or {}
check(lines[2] == "Shift + left click: activate Specialization 2", "the tooltip names the other one now (" .. tostring(lines[2]) .. ")")
M.specSwitches = {}
M.Press(over, "LeftButton")
check(Switches() == "2", "the game's switch to specialization 2 (" .. Switches() .. ")")

out("== the game's names for the two, when it has them")
DUAL_SPEC_PRIMARY, DUAL_SPEC_SECONDARY = "Primary", "Secondary"
over._scripts.OnEnter(over)
lines = GameTooltip._lines or {}
check(lines[2] == "Shift + left click: activate Secondary", "the talent window's tab name (" .. tostring(lines[2]) .. ")")
DUAL_SPEC_PRIMARY, DUAL_SPEC_SECONDARY = "", ""

out("== every other click stays the game's")
Mods(false)
check(not over:IsShown(), "Shift let go: put away at once (the game's click: its talent window)")
Mods(true, true)
check(not over:IsShown(), "Ctrl + Shift: the game's")
Mods(true, false, true)
check(not over:IsShown(), "Alt + Shift: the game's")
Mods(true)
check(over:IsShown(), "Shift alone again: back")
M.CursorOn(elsewhere)
M.Frame(0.06)
check(not over:IsShown(), "the mouse leaves Talents, Shift still held: put away")
M.CursorOn(tb)
M.Frame(0.06)
check(over:IsShown(), "back onto it: there again")
Mods(false)
M.Frame(0.06)
check(not over:IsShown(), "Shift let go: gone, and the watch stops")

out("== dual spec not unlocked yet")
S.specGroups = 1
Mods(true)
check(not over:IsShown(), "one specialization only: Shift + click stays the game's (its talent window)")
Mods(false)
S.specGroups = 2

out("== in a fight")
M.Fire("PLAYER_REGEN_DISABLED"); S.inCombat = true
Mods(true)
check(over:IsShown(), "still over Talents (a plain button: nothing protected moved)")
M.specSwitches = {}; errors = {}
M.Press(over, "LeftButton")
check(Switches() == "" and errors[1] == ERR_NOT_IN_COMBAT,
  "no switch, the game's message instead (" .. tostring(errors[1]) .. ")")
check(gameClicks == 0, "and no talent window")
Mods(false)
S.inCombat = false; M.Fire("PLAYER_REGEN_ENABLED")

out("== the game's quick keybind mode")
KeybindFrames_InQuickKeybindMode = function() return true end
Mods(true)
check(not over:IsShown(), "binding keys: the game's button only")
Mods(false)
KeybindFrames_InQuickKeybindMode = nil

out("== the combined button of other layouts")
tb:Hide()
local pb = PlayerSpellsMicroButton
pb:SetSize(32, 40); pb:ClearAllPoints(); pb:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -300, 2); pb:Show()
M.CursorOn(pb)
Mods(true)
check(over:IsShown(), "over PlayerSpellsMicroButton when that one is the Talents button shown")
Mods(false)
pb:Hide(); tb:Show()

out("== its box in the options")
check(ns:SpecSwapClick() == true, "on by default")
ns:SetSpecSwapClick(false)
M.CursorOn(tb)
Mods(true)
check(not over:IsShown(), "off: Shift + click is the game's again")
check(ClaraComboPointsDB.specSwap == false or (ns.sv and ns.sv.specSwap == false), "kept in the saved settings")
Mods(false)
ns:SetSpecSwapClick(true)
Mods(true)
check(over:IsShown(), "on again: back")
Mods(false)

out("== the mouse report (/cl souris)")
local line = ns:SpecSwapReport()
check(type(line) == "string" and line:find("spec groups 2", 1, true) and line:find("TalentMicroButton", 1, true),
  "a line for it: " .. tostring(line))

out(fails .. " failure(s)")
