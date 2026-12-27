-- The focus by Alt + double left click (FocusClick.lua): the target frame, its target's, the party and raid frames get
-- an Alt + left click of their own (alt-type1 "focus", the game's secure action: FocusUnit by the frame's own click),
-- the focus frame a "/clearfocus" macro; kept in a fight; another addon's Alt + left click left alone; the box off:
-- given back. In the world: a first Alt + left click on a unit (it targets it) makes Alt + left click the game's Focus
-- Target binding for half a second (ALT-BUTTON1 -> FOCUSTARGET), then cleared; not in a fight.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

local alt = false
function IsAltKeyDown() return alt end
function IsShiftKeyDown() return false end
function IsControlKeyDown() return false end
local focusUnder = nil
function GetMouseFoci() return { focusUnder } end
local focusCalls = 0
function FocusUnit() focusCalls = focusCalls + 1 end
-- the game's frames
TargetFrame = CreateFrame("Button", "TargetFrame", UIParent, "SecureUnitButtonTemplate")
TargetFrameToT = CreateFrame("Button", "TargetFrameToT", TargetFrame, "SecureUnitButtonTemplate")
FocusFrame = CreateFrame("Button", "FocusFrame", UIParent, "SecureUnitButtonTemplate")
local raid1 = CreateFrame("Button", "CompactRaidFrame1", UIParent, "SecureUnitButtonTemplate")
local raid2 = CreateFrame("Button", "CompactRaidFrame2", UIParent, "SecureUnitButtonTemplate")
raid2:SetAttribute("alt-type1", "spell") -- (another addon's: Clique)
S.units = S.units or {}
S.units.mouseover = { name = "Boar", guid = "Creature-3", player = false, friend = false }

local ns = {}
S.class = "PRIEST"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")

out("== the frames: Alt + left click their own")
check(ns:FocusClick() == true, "on by default")
check(TargetFrame:GetAttribute("alt-type1") == "focus" and TargetFrameToT:GetAttribute("alt-type1") == "focus", "the target and its target: focus")
check(raid1:GetAttribute("alt-type1") == "focus", "a raid frame: focus")
check(FocusFrame:GetAttribute("alt-type1") == "macro" and FocusFrame:GetAttribute("alt-macrotext1") == "/clearfocus", "the focus frame: /clearfocus")
check(raid2:GetAttribute("alt-type1") == "spell", "another addon's Alt + left click: left alone")
check(focusCalls == 0, "FocusUnit never called by Clara (refused to an addon)")
out("== a fight: nothing changed then, the frames still work")
S.inCombat = true; M.Fire("PLAYER_REGEN_DISABLED")
ns:SetFocusClick(false)
check(TargetFrame:GetAttribute("alt-type1") == "focus", "the box off in a fight: changed only after it")
S.inCombat = false; M.Fire("PLAYER_REGEN_ENABLED")
check(TargetFrame:GetAttribute("alt-type1") == nil and FocusFrame:GetAttribute("alt-macrotext1") == nil, "after the fight: given back")
check(raid2:GetAttribute("alt-type1") == "spell", "another addon's still its own")
ns:SetFocusClick(true)
check(TargetFrame:GetAttribute("alt-type1") == "focus", "on again")

out("== in the world: Alt + double left click on a unit")
local now = 100
GetTime = function() return now end
M.timers = {}
local function Bound() for _, own in pairs(M.overrideBindings or {}) do if own["ALT-BUTTON1"] then return own["ALT-BUTTON1"] end end end
local function Click(targets)
  M.cursorX, M.cursorY = 500, 300
  M.Fire("GLOBAL_MOUSE_DOWN", "LeftButton")
  now = now + 0.1
  if targets and S.units.mouseover then S.target = { guid = S.units.mouseover.guid } end
  M.Fire("GLOBAL_MOUSE_UP", "LeftButton")
end
local function UntilArmed() local n = #(M.timers or {}) while n > 0 and not ns.FocusWorldArmed() do M.RunTimer(); n = n - 1 end end
alt = true
Click(true)
check(Bound() == nil, "not at once (the click's own targeting first)")
UntilArmed()
check(Bound() == "FOCUSTARGET", "then: ALT-BUTTON1 -> FOCUSTARGET")
Click(false)
while M.timers and #M.timers > 0 do M.RunTimer() end
check(Bound() == nil and not ns.FocusWorldArmed(), "then the world's click as it was")
check(ns:FocusClickReport():find("focus set", 1, true) ~= nil, "the report says it: " .. ns:FocusClickReport())
out("== in a fight, in the world: nothing")
S.inCombat = true
Click(true); UntilArmed()
check(Bound() == nil, "no binding changed in a fight")
S.inCombat = false
alt = false
check(#(M.blocked or {}) == 0, "nothing blocked")
out("")
out(fails .. " failure(s)")
