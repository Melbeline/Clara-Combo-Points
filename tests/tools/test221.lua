-- Following a friendly player from their character in the world (TargetMacro.lua). The world's left click is a game
-- binding (CAMERAORSELECTORMOVE: it targets what it clicks). A first Shift + left click on a friendly player (a click,
-- not a camera drag; the game targets them, looked at on the next frame) makes, for half a second, Shift + left click
-- the game's Follow Target binding (an override binding SHIFT-BUTTON1 -> FOLLOWTARGET); then the override cleared.
-- Never FollowUnit. Not a creature, an enemy, the player, a click on the interface; not a drag or a long press; not
-- when the click did not target them; a plain or Ctrl + Shift click: nothing; the box off: nothing; in a fight:
-- nothing, cleared as one starts. The report says it.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

local followUnitCalls = 0
function FollowUnit() followUnitCalls = followUnitCalls + 1 end
local shift, ctrl = false, false
function IsShiftKeyDown() return shift end
function IsControlKeyDown() return ctrl end
function IsAltKeyDown() return false end
local focus = nil -- (the frame under the mouse: none, the world)
function GetMouseFoci() return { focus } end
local meOver = false -- (the player's own character under the mouse)
local oldIsUnit = UnitIsUnit
function UnitIsUnit(a, b) if meOver and a == "mouseover" and b == "player" then return true end return oldIsUnit(a, b) end

S.units = S.units or {}
local lia = { name = "Lia", guid = "Player-2", player = true, friend = true }
S.units.mouseover = lia

local ns = {}
S.class = "HUNTER"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
if not ns.WorldFollowArmed then out("(no follow from the world in this version)"); out(""); out("0 failure(s)"); return end

local now = 100
GetTime = function() return now end
M.timers = {}
local function Timers() local n = #(M.timers or {}) for _ = 1, n do M.RunTimer() end end
local function Bound()
  for _, own in pairs(M.overrideBindings) do if own["SHIFT-BUTTON1"] then return own["SHIFT-BUTTON1"] end end
end
-- (Clara's next timer: this mock runs them in the order they were queued, another module's may come first)
local function UntilArmed()
  local queued = #(M.timers or {})
  while queued > 0 and not ns.WorldFollowArmed() do M.RunTimer(); queued = queued - 1 end
end
-- A left click on the world: pressed, released (held for `hold` seconds, the cursor moved by `move`); the game
-- targets the player under the mouse (`targets`: as a click does, not a drag)
local function Click(hold, move, targets)
  M.cursorX, M.cursorY = 500, 300
  M.Fire("GLOBAL_MOUSE_DOWN", "LeftButton")
  now = now + (hold or 0.1)
  M.cursorX = 500 + (move or 0)
  if targets and S.units.mouseover then S.target = { guid = S.units.mouseover.guid } end
  M.Fire("GLOBAL_MOUSE_UP", "LeftButton")
end
local function Report() return ns:TargetMacroReport() end

out("== Shift + a first left click on a friendly player: Shift + left click is Follow Target for half a second")
shift = true
Click(0.1, 0, true)
check(Bound() == nil, "not at once (this click's own targeting first)")
UntilArmed()
check(Bound() == "FOLLOWTARGET" and ns.WorldFollowArmed(), "then: SHIFT-BUTTON1 -> FOLLOWTARGET")
now = now + 0.2
Click(0.1, 0, false) -- (the second: the game's Follow Target ran)
check(Report():find("world follow: on true", 1, true) and Report():find("followed (the game's Follow Target binding)", 1, true), "the report: followed")
Timers()
check(Bound() == nil and not ns.WorldFollowArmed(), "then the world's click as it was (the override cleared)")
check(followUnitCalls == 0, "FollowUnit never called by Clara (the game refuses it to an addon)")
now = now + 2

out("== a single click, nothing after: cleared half a second later")
Click(0.1, 0, true); UntilArmed()
check(Bound() == "FOLLOWTARGET", "armed")
Timers()
check(Bound() == nil, "cleared")
now = now + 2

out("== armed, then a plain click: given back")
Click(0.1, 0, true); UntilArmed()
shift = false
now = now + 0.2; Click(0.1, 0, false); Timers()
shift = true
check(Bound() == nil and Report():find("another click: given back", 1, true), "cleared")
now = now + 2

out("== a camera drag (the cursor moved, or held long), a click that did not target them: nothing")
S.target = nil
Click(0.1, 30, false); Timers()
check(Bound() == nil, "the cursor moved: a drag")
Click(0.8, 0, false); Timers()
check(Bound() == nil, "held long: a drag")
S.target = { guid = "Creature-9" }
M.cursorX, M.cursorY = 500, 300
M.Fire("GLOBAL_MOUSE_DOWN", "LeftButton"); now = now + 0.1; M.Fire("GLOBAL_MOUSE_UP", "LeftButton"); Timers()
check(Bound() == nil and Report():find("not targeted by the click", 1, true), "not targeted: nothing")
now = now + 2

out("== not a friendly player: a creature, an enemy, the player, no one; a click on the interface: nothing")
S.units.mouseover = { name = "Boar", guid = "Creature-3", player = false, friend = false }
Click(0.1, 0, true); Timers()
check(Bound() == nil, "a creature")
S.units.mouseover = { name = "Grunt", guid = "Player-7", player = true, friend = false, attackable = true }
Click(0.1, 0, true); Timers()
check(Bound() == nil, "an enemy player")
S.units.mouseover = lia
meOver = true
Click(0.1, 0, true); Timers()
meOver = false
check(Bound() == nil, "the player's own character")
S.units.mouseover = nil
Click(0.1, 0, false); Timers()
check(Bound() == nil, "no one under the mouse")
S.units.mouseover = lia
focus = CreateFrame("Button", "SomeAddonButton", UIParent)
Click(0.1, 0, true); Timers()
focus = nil
check(Bound() == nil, "a click on the interface")
now = now + 2

out("== a plain click, a Ctrl + Shift one, the box off: nothing")
shift = false
Click(0.1, 0, true); Timers()
shift, ctrl = true, true
Click(0.1, 0, true); Timers()
ctrl = false
check(Bound() == nil, "plain, Ctrl + Shift: nothing")
ns:SetWorldFollow(false)
Click(0.1, 0, true); Timers()
check(Bound() == nil and not ns:WorldFollow(), "the box off: nothing")
ns:SetWorldFollow(true)
now = now + 2

out("== in a fight: nothing; armed then a fight: cleared as it starts")
S.inCombat = true
Click(0.1, 0, true); Timers()
check(Bound() == nil, "in a fight: nothing")
S.inCombat = false
now = now + 2
Click(0.1, 0, true); UntilArmed()
check(Bound() == "FOLLOWTARGET", "armed")
M.Fire("PLAYER_REGEN_DISABLED")
check(Bound() == nil and not ns.WorldFollowArmed(), "the fight starting: cleared")
S.inCombat = true; Timers(); S.inCombat = false
M.Fire("PLAYER_REGEN_ENABLED")
shift = false

out("== the report")
check(Report():find("world follow: on true, armed false", 1, true) ~= nil, Report())
out("")
out(fails .. " failure(s)")
