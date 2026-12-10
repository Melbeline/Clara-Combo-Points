-- Following a member from the game's raid and party frames (TargetMacro.lua). Shift + double left click on a member's
-- frame follows them; on another member, the follow goes to them. The game refuses FollowUnit to an addon: a first
-- Shift + left click on a member's frame makes, from the next frame and for half a second, that frame's next Shift +
-- left click run "/follow <its unit>" (its shift-type1 a macro); then the frame as it was (another addon's Shift + left
-- click given back). Never FollowUnit. Not the player's own frame, not a pet's, no name plate, no arena frame; a plain
-- or Ctrl + Shift double click: nothing; the box off: nothing; in a fight: the frame left alone, undone as one starts,
-- a frame given its unit in a fight hooked as it ends. The report says it.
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
-- (the game's own: gives a frame its unit; Clara hooks it)
local setUnits = 0
-- (the game's own code sets its attribute even in a fight: in this mock only the field, then)
function CompactUnitFrame_SetUnit(frame, unit)
  setUnits = setUnits + 1; frame.unit = unit
  if not S.inCombat then frame:SetAttribute("unit", unit) end
end

S.group = "party"
S.units = S.units or {}
S.units.party1 = { name = "Lia", player = true, friend = true }
S.units.party2 = { name = "Third", player = true, friend = true }
S.units.partypet1 = { name = "Bruiser", player = false, friend = true }

local ns = {}
S.class = "HUNTER"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
if not ns.RaidFollowArmed then out("(no follow from the raid frames in this version)"); out(""); out("0 failure(s)"); return end

-- The game's frames: their attributes as SecureUnitButton_OnLoad leaves them
local function Member(name, unit)
  local f = CreateFrame("Button", name, UIParent, "SecureActionButtonTemplate")
  f:SetAttribute("*type1", "target"); f:SetAttribute("*type2", "togglemenu"); f:SetAttribute("unit", unit)
  f.unit = unit
  return f
end
local me = Member("CompactPartyFrameMember1", "player")
local lia = Member("CompactPartyFrameMember2", "party1")
local third = Member("CompactPartyFrameMember3", "party2")
-- (the party frames when not raid-style: PartyFrame.MemberFrame1-4, no name of their own)
PartyFrame = CreateFrame("Frame", nil, UIParent)
local classic = CreateFrame("Button", nil, PartyFrame, "SecureActionButtonTemplate")
classic:SetAttribute("*type1", "target"); classic:SetAttribute("unit", "party1"); classic.unit = "party1"
PartyFrame.MemberFrame1 = classic
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")

local now = 100
GetTime = function() return now end
M.timers = {}
M.casts = {}
local function Timers() local n = #(M.timers or {}) for _ = 1, n do M.RunTimer() end end
-- (Clara's next timer: this mock runs them in the order they were queued, another module's may come first)
local function UntilArmed(f)
  local queued = #(M.timers or {})
  while queued > 0 and ns.RaidFollowArmed() ~= f do M.RunTimer(); queued = queued - 1 end
end
-- A left click on a frame, as the game: the release (its OnMouseUp, Clara's hook), then the frame's own click
local function Press(f)
  M.Hardware(function()
    local up = f:GetScript("OnMouseUp")
    if up then up(f, "LeftButton") end
    f:Click("LeftButton")
  end)
end
local function Last() return M.casts[#M.casts] end
local function Follows() local n = 0 for _, c in ipairs(M.casts) do if tostring(c):find("^macro:/follow") then n = n + 1 end end return n end

check(lia:GetScript("OnMouseUp") ~= nil and me:GetScript("OnMouseUp") ~= nil, "the party frames hooked at login")

out("== Shift + a first left click on Lia's frame: its next Shift + left click follows her, from the next frame")
shift = true
Press(lia)
check(lia:GetAttribute("shift-type1") == nil, "not at once (this release's own click first)")
UntilArmed(lia)
check(lia:GetAttribute("shift-type1") == "macro" and lia:GetAttribute("shift-macrotext1") == "/follow party1", "then: shift-type1 macro, /follow party1")
check(lia:GetAttribute("*type1") == "target" and lia:GetAttribute("*type2") == "togglemenu", "its other clicks as they were")
check(Follows() == 0, "the first click followed no one")
now = now + 0.2
Press(lia)
check(Last() == "macro:/follow party1", "the second: the frame's own click ran /follow party1 (" .. tostring(Last()) .. ")")
check(followUnitCalls == 0, "FollowUnit never called by Clara (the game refuses it to an addon)")
check(ns:TargetMacroReport():find("raid follow: on true", 1, true) and ns:TargetMacroReport():find("followed (the frame's own click: /follow party1)", 1, true), "the report: followed")
Timers() -- (half a second later)
check(lia:GetAttribute("shift-type1") == nil and lia:GetAttribute("shift-macrotext1") == nil and not ns.RaidFollowArmed(), "then the frame as it was")
now = now + 2

out("== on a third member: the follow goes to them")
Press(third); UntilArmed(third); now = now + 0.2; Press(third); Timers(); now = now + 2
check(Last() == "macro:/follow party2" and Follows() == 2, "/follow party2")

out("== a click on one member, then on another: the second is a first click (no follow of the first)")
Press(lia); UntilArmed(lia); now = now + 0.2
Press(third)
check(Follows() == 2, "no follow from the first member's arming on the other frame")
UntilArmed(third)
check(lia:GetAttribute("shift-type1") == nil and third:GetAttribute("shift-type1") == "macro", "Lia's frame given back, the third's armed")
now = now + 0.2; Press(third); Timers(); now = now + 2
check(Follows() == 3 and Last() == "macro:/follow party2", "then the third followed")

out("== another addon's Shift + left click on the frame: given back")
lia:SetAttribute("shift-type1", "spell"); lia:SetAttribute("shift-spell1", "Flash Heal")
Press(lia)
check(Last() == "Flash Heal", "the first click: the other addon's (its spell)")
UntilArmed(lia); now = now + 0.2; Press(lia); Timers(); now = now + 2
check(Last() == "macro:/follow party1", "the second: followed")
check(lia:GetAttribute("shift-type1") == "spell" and lia:GetAttribute("shift-spell1") == "Flash Heal" and lia:GetAttribute("shift-macrotext1") == nil, "then its Shift + left click back")
lia:SetAttribute("shift-type1", nil); lia:SetAttribute("shift-spell1", nil)

out("== the party frames when not raid-style (PartyFrame.MemberFrame1): the same")
check(classic:GetScript("OnMouseUp") ~= nil, "hooked at login")
Press(classic); UntilArmed(classic); now = now + 0.2; Press(classic); Timers(); now = now + 2
check(Last() == "macro:/follow party1" and classic:GetAttribute("shift-type1") == nil, "followed, then the frame as it was")

out("== the player's own frame, a pet's: nothing")
local n = Follows()
Press(me); Timers(); now = now + 0.2; Press(me); Timers(); now = now + 2
check(Follows() == n and me:GetAttribute("shift-type1") == nil, "the player's own frame: left alone")
local pet = CreateFrame("Button", "CompactPartyFramePet1", UIParent, "SecureActionButtonTemplate")
pet:SetAttribute("*type1", "target")
CompactUnitFrame_SetUnit(pet, "partypet1")
check(pet:GetScript("OnMouseUp") ~= nil, "a pet's frame hooked as the game gives it its unit")
Press(pet); Timers(); now = now + 0.2; Press(pet); Timers(); now = now + 2
check(Follows() == n and pet:GetAttribute("shift-type1") == nil, "a pet: left alone")
local plate = CreateFrame("Button", "NamePlate1UnitFrame", UIParent)
CompactUnitFrame_SetUnit(plate, "nameplate1")
local arena = CreateFrame("Button", "CompactArenaFrameMember1", UIParent, "SecureActionButtonTemplate")
CompactUnitFrame_SetUnit(arena, "arena1")
check(plate:GetScript("OnMouseUp") == nil and arena:GetScript("OnMouseUp") == nil, "no name plate, no arena frame hooked")

out("== a plain double click, a Ctrl + Shift one: nothing")
shift = false
Press(lia); Timers(); now = now + 0.2; Press(lia); Timers(); now = now + 2
shift, ctrl = true, true
Press(lia); Timers(); now = now + 0.2; Press(lia); Timers(); now = now + 2
ctrl = false
check(Follows() == n and lia:GetAttribute("shift-type1") == nil, "left alone")

out("== too slow (more than half a second): no follow")
Press(lia); UntilArmed(lia); Timers() -- (the half second gone: given back)
now = now + 0.8; Press(lia)
check(Follows() == n, "the second click alone: nothing")
Timers(); now = now + 2

out("== the box off: nothing")
ns:SetRaidFollow(false)
Press(lia); Timers()
check(lia:GetAttribute("shift-type1") == nil and not ns:RaidFollow(), "off: the frame left alone")
ns:SetRaidFollow(true)
now = now + 2

out("== in a fight: the frame left alone; armed then a fight: undone as it starts")
local late = CreateFrame("Button", "CompactRaidGroup1Member1", UIParent, "SecureActionButtonTemplate")
late:SetAttribute("*type1", "target")
S.inCombat = true
local ok, err = pcall(function() Press(lia); Timers() end)
check(ok and lia:GetAttribute("shift-type1") == nil, "in a fight: not armed " .. tostring(err))
CompactUnitFrame_SetUnit(late, "party2")
check(late:GetScript("OnMouseUp") == nil, "a frame given its unit in a fight: not hooked then")
S.inCombat = false
M.Fire("PLAYER_REGEN_ENABLED")
check(late:GetScript("OnMouseUp") ~= nil, "hooked as the fight ends")
now = now + 2
Press(lia); UntilArmed(lia)
check(lia:GetAttribute("shift-type1") == "macro", "armed")
M.Fire("PLAYER_REGEN_DISABLED")
check(lia:GetAttribute("shift-type1") == nil and not ns.RaidFollowArmed(), "the fight starting: as it was")
S.inCombat = true; Timers(); S.inCombat = false
M.Fire("PLAYER_REGEN_ENABLED")
shift = false

out("== the report")
local r = ns:TargetMacroReport()
check(r:find("raid follow: on true, frames hooked", 1, true) ~= nil, r)
out("")
out(fails .. " failure(s)")
