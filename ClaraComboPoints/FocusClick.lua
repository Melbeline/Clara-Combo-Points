local C_Timer = ClaraTimerProxy or C_Timer; local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - the focus by Alt + double left click. On a member's raid or party frame, the target frame, the
-- target of target's, or a player or creature in the world: Alt + double left click sets it as the focus; on the focus
-- frame (and its target of target), Alt + double left click clears the focus (/clearfocus).
-- The game refuses FocusUnit to an addon, not to a frame's own click: the frames are given, out of a fight, an Alt +
-- left click of their own ("alt-type1" focus, the game's secure action; on the focus frame a macro "/clearfocus"),
-- kept as they are in a fight (where the game lets no frame change, they still work then). So a single Alt + left
-- click already does it, the double click's second one doing it again. A frame where another addon put its own Alt +
-- left click (Clique...) is left to it.
-- In the world (no frame under the mouse): the first Alt + left click targets the unit (the game's own click); for
-- half a second, Alt + left click then runs the game's own Focus Target binding (FOCUSTARGET: FocusUnit("target")),
-- the override cleared after. Out of a fight only there (the game lets no binding change in one).
-- A box on Clara's page (on by default).
local ADDON, ns = ...

local issecret = issecretvalue or function() return false end
local DOUBLE = 0.5

function ns:FocusClick() return not (self.sv and self.sv.focusClick == false) end

local ours = setmetatable({}, { __mode = "k" }) -- [frame] = "focus" or "clear", what Clara put there
local pending = false -- (a change asked for in a fight: done as it ends)

local function Fighting() return InCombatLockdown and InCombatLockdown() or false end

local function Put(frame, what)
  if type(frame) ~= "table" or not (frame.SetAttribute and frame.GetAttribute) then return end
  if Fighting() then pending = true return end
  local on = ns:FocusClick()
  local now = frame:GetAttribute("alt-type1")
  if on then
    if now ~= nil and not ours[frame] then return end -- (another addon's Alt + left click: left to it)
    if what == "clear" then
      frame:SetAttribute("alt-type1", "macro")
      frame:SetAttribute("alt-macrotext1", "/clearfocus")
    else
      frame:SetAttribute("alt-type1", "focus")
      frame:SetAttribute("alt-macrotext1", nil)
    end
    ours[frame] = what
  elseif ours[frame] then
    frame:SetAttribute("alt-type1", nil)
    frame:SetAttribute("alt-macrotext1", nil)
    ours[frame] = nil
  end
end

-- The frames: the target's, its target's, the focus's (to clear) and its target's, the game's party and raid frames
local function Frames(fn)
  fn(_G.TargetFrame, "focus")
  fn(_G.TargetFrameToT, "focus")
  fn(_G.FocusFrame, "clear")
  fn(_G.FocusFrameToT, "focus")
  for i = 1, 5 do fn(_G["CompactPartyFrameMember" .. i], "focus") end
  for i = 1, 40 do fn(_G["CompactRaidFrame" .. i], "focus") end
  for g = 1, 8 do for i = 1, 5 do fn(_G["CompactRaidGroup" .. g .. "Member" .. i], "focus") end end
  local party = _G.PartyFrame
  if type(party) == "table" then for i = 1, 4 do fn(party["MemberFrame" .. i], "focus") end end
end
local function PutAll()
  if Fighting() then pending = true return end
  pending = false
  Frames(Put)
end
ns.FocusClickUpdate = PutAll -- (for the tests)

function ns:SetFocusClick(on)
  if not self.sv then return end
  if on then self.sv.focusClick = nil else self.sv.focusClick = false end
  PutAll()
end

-- Another addon's frames (Luna's: Glue.lua), its own unit buttons: the same ("clear" for its focus frame)
function ns.FocusClickFrame(frame, what) Put(frame, what or "focus") end

if type(CompactUnitFrame_SetUnit) == "function" and hooksecurefunc then
  hooksecurefunc("CompactUnitFrame_SetUnit", function(frame)
    local ok, name = pcall(function() return frame:GetName() end)
    if ok and type(name) == "string" and not issecret(name) and name:match("^Compact") and not name:match("^CompactArena") then
      Put(frame, "focus")
    end
  end)
end

---------------------------------------------------------------------------
-- In the world
---------------------------------------------------------------------------
local WORLD_KEY = "ALT-BUTTON1"
local CLICK_TIME, CLICK_MOVE = 0.4, 6
local owner = CreateFrame("Frame")
local armed, gen, what = false, 0, "nothing yet"
local downAt, downX, downY, downWorld = nil, 0, 0, false

local function OverWorld()
  local focus
  local foci = GetMouseFoci and GetMouseFoci()
  if type(foci) == "table" then focus = foci[1] elseif GetMouseFocus then focus = GetMouseFocus() end
  return focus == nil or focus == WorldFrame
end

local function Hovered()
  local ok, guid = pcall(function()
    if not UnitExists("mouseover") or UnitIsUnit("mouseover", "player") then return nil end
    return UnitGUID("mouseover")
  end)
  if ok and type(guid) == "string" and not issecret(guid) then return guid end
end

local function Disarm()
  if not armed or Fighting() then return end
  armed = false
  ClearOverrideBindings(owner)
end

local function Arm(guid)
  if not ns:FocusClick() then return end
  if Fighting() then what = "in a fight: no binding can be changed" return end
  local ok, target = pcall(UnitGUID, "target")
  if not ok or issecret(target) or target ~= guid then what = "not targeted by the click (a camera drag?)" return end
  if not (SetOverrideBinding and ClearOverrideBindings) then return end
  armed = true
  gen = gen + 1
  local g = gen
  SetOverrideBinding(owner, true, WORLD_KEY, "FOCUSTARGET")
  what = "armed: the next Alt + left click sets the target as the focus"
  if C_Timer and C_Timer.After then C_Timer.After(DOUBLE, function() if g == gen then Disarm() end end) end
end
ns.FocusWorldArmed = function() return armed end -- (for the tests)

local function WorldUp()
  local alt = IsAltKeyDown and IsAltKeyDown() and true or false
  local other = (IsControlKeyDown and IsControlKeyDown()) or (IsShiftKeyDown and IsShiftKeyDown())
  if armed then
    what = (alt and not other and downWorld) and "focus set (the game's Focus Target binding)" or "another click: given back"
    gen = gen + 1
    if C_Timer and C_Timer.After then C_Timer.After(0, Disarm) else Disarm() end
    return
  end
  if not ns:FocusClick() or not alt or other or Fighting() then return end
  if not (downWorld and OverWorld() and downAt) or GetTime() - downAt > CLICK_TIME then return end
  local x, y = GetCursorPosition()
  if math.abs((x or 0) - downX) > CLICK_MOVE or math.abs((y or 0) - downY) > CLICK_MOVE then return end
  local guid = Hovered()
  if not guid then return end
  what = "one Alt + left click on a unit, waiting for the second"
  if C_Timer and C_Timer.After then C_Timer.After(0, function() Arm(guid) end) else Arm(guid) end
end
ns.FocusWorldUp = WorldUp -- (for the tests)

local events = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "GROUP_ROSTER_UPDATE", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
  "GLOBAL_MOUSE_DOWN", "GLOBAL_MOUSE_UP" }) do pcall(events.RegisterEvent, events, e) end
events:SetScript("OnEvent", function(_, event, button)
  if event == "GLOBAL_MOUSE_DOWN" then
    if button == "LeftButton" then
      downAt, downWorld = GetTime(), OverWorld()
      downX, downY = GetCursorPosition()
    end
    return
  elseif event == "GLOBAL_MOUSE_UP" then
    if button == "LeftButton" then WorldUp() end
    return
  elseif event == "PLAYER_REGEN_DISABLED" then
    if armed then armed = false; ClearOverrideBindings(owner) end -- (the last moment the game lets it)
    return
  end
  if event == "PLAYER_REGEN_ENABLED" and not pending then return end
  PutAll()
end)

-- For the mouse report (/cl souris)
function ns:FocusClickReport()
  local n = 0
  for _ in pairs(ours) do n = n + 1 end
  return ("focus click: on %s, frames %d%s, world: %s"):format(tostring(ns:FocusClick()), n,
    pending and " (more after the fight)" or "", what)
end
