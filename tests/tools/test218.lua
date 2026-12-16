-- ClassicAggroHighlight built in (Modules/AggroHighlight): in a group, after each of the game's updates of a raid-style
-- frame's aggro highlight, Clara's highlight in the threat color (yellow, orange, red) over the frame's artwork, the
-- game's own hidden; alone (Solo Raid Frame's frame), none; the main tanks' targets and enemies' frames (nameplates)
-- left alone; a secret threat reading leaves the game's highlight as the game set it; the module off: nothing
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "71427", "Dec 14 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, classicui = false, tullarange = false, names = false, tooltipanchor = false } }

-- the game's own update (CompactUnitFrame_UpdateAggroHighlight, WoW Forever's): its highlight shown only in a party,
-- for the frame's unit's threat; counted
local THREAT = {}
function UnitThreatSituation(unit) return THREAT[unit] end
local gameUpdates = 0
function CompactUnitFrame_UpdateAggroHighlight(frame)
  gameUpdates = gameUpdates + 1
  local status = UnitInParty("player") and THREAT[frame.displayedUnit] or nil
  if issecretvalue(status) then frame.aggroHighlight:Show() return end
  frame.aggroHighlight:SetShown(status ~= nil and status > 0)
end
function UnitInParty(u) return IsInGroup() end
-- the game's threat colors (GetThreatStatusColor: gray, yellow, orange, red)
local GAME_COLORS = { [0] = { .69, .69, .69 }, { 1, 1, .47 }, { 1, .6, 0 }, { 1, 0, 0 } }
function GetThreatStatusColor(status) local c = GAME_COLORS[status] return c[1], c[2], c[3] end

local function UnitFrame(name, unit, enemy)
  local f = CreateFrame("Button", name, UIParent)
  f:SetSize(72, 36)
  f.aggroHighlight = f:CreateTexture(name and (name .. "AggroHighlight") or nil, "ARTWORK")
  f.aggroHighlight:SetAtlas("RaidFrame-AgroFrame")
  f.aggroHighlight:Hide()
  f.displayedUnit, f.unit = unit, unit
  f.optionTable = enemy and { usePlayerForAggroHighlightThreat = true } or { displayAggroHighlight = true }
  f:Show()
  return f
end

local ns = {}
S.class = "WARRIOR"; S.locale = "enUS"; S.level = 60
S.units = { party1 = { name = "Elle Woods", guid = "Player-1-0000E11" }, party1target = { name = "Kobold", guid = "Creature-0-1-2-3-4-5" } }
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")

check(ns:QolRuns("aggrohighlight"), "the module runs by default")
local me = UnitFrame("CompactPartyFrameMember1", "player")
local member = UnitFrame("CompactPartyFrameMember2", "party1")

out("== alone (Solo Raid Frame's frame): none")
S.group = nil
THREAT.player = 3
CompactUnitFrame_UpdateAggroHighlight(me)
local mine = ns.AggroHighlightOverlay(me)
check(not (mine and mine:IsShown()) and not me.aggroHighlight:IsShown(), "alone, aggro on you: no highlight, Clara's nor the game's")

out("== in a group")
S.group = "party"
CompactUnitFrame_UpdateAggroHighlight(me)
mine = ns.AggroHighlightOverlay(me)
check(mine and mine:IsShown(), "you have aggro: Clara's highlight")
check(not me.aggroHighlight:IsShown(), "the game's own hidden (not drawn twice)")
check(mine and mine._layer == "ARTWORK" and mine._sublayer == 7, "over the frame's other artwork (ARTWORK 7, as ClassicAggroHighlight)")
check(mine and mine._atlas == "RaidFrame-AgroFrame", "the game's own art (its atlas)")
local vc = mine and mine._vc or {}
check(vc[1] == 1 and vc[2] == 0 and vc[3] == 0, "red: aggro")
local points = mine and mine._points or {}
check(#points == 2 and points[1][2] == me and points[1][1] == "TOPLEFT" and points[2][1] == "BOTTOMRIGHT", "the whole frame")

THREAT.party1 = 1
CompactUnitFrame_UpdateAggroHighlight(member)
local theirs = ns.AggroHighlightOverlay(member)
vc = theirs and theirs._vc or {}
check(theirs and theirs:IsShown() and vc[1] == 1 and vc[2] == 1 and math.abs(vc[3] - 0.47) < 1e-6, "a member about to take aggro: yellow")
THREAT.party1 = 2
CompactUnitFrame_UpdateAggroHighlight(member)
vc = theirs._vc or {}
check(theirs:IsShown() and vc[1] == 1 and math.abs(vc[2] - 0.6) < 1e-6 and vc[3] == 0, "has it, not first: orange")
THREAT.party1 = 0
CompactUnitFrame_UpdateAggroHighlight(member)
check(not theirs:IsShown() and not member.aggroHighlight:IsShown(), "no threat: none")

local saved = GetThreatStatusColor
GetThreatStatusColor = function() return M.Secret(1), M.Secret(1), M.Secret(.47) end
THREAT.party1 = 2
CompactUnitFrame_UpdateAggroHighlight(member)
vc = theirs._vc or {}
check(theirs:IsShown() and vc[1] == 1 and math.abs(vc[2] - 0.6) < 1e-6 and vc[3] == 0, "the game's color kept secret: ClassicAggroHighlight's own (orange)")
GetThreatStatusColor = saved
THREAT.party1 = 0
CompactUnitFrame_UpdateAggroHighlight(member)

out("== left alone")
member.displayedUnit = "party1target"
THREAT.party1target = 3
CompactUnitFrame_UpdateAggroHighlight(member)
check(not theirs:IsShown(), "a main tank's target: none (as ClassicAggroHighlight)")
member.displayedUnit = "party1"

local plate = UnitFrame("NamePlate1UnitFrame", "party1", true)
THREAT.party1 = 3
CompactUnitFrame_UpdateAggroHighlight(plate)
check(ns.AggroHighlightOverlay(plate) == nil and plate.aggroHighlight:IsShown(), "an enemy's frame (the player's threat on it): the game's own, untouched")
local other = UnitFrame("SomeAddonFrame", "party1")
CompactUnitFrame_UpdateAggroHighlight(other)
check(ns.AggroHighlightOverlay(other) == nil and other.aggroHighlight:IsShown(), "a frame not of the game's raid frames: untouched")

THREAT.party1 = M.Secret(3)
CompactUnitFrame_UpdateAggroHighlight(member)
check(not theirs:IsShown() and member.aggroHighlight:IsShown(), "threat kept secret: the game's own highlight stays, Clara's hidden")

out("== the group gone")
THREAT.party1 = 3
CompactUnitFrame_UpdateAggroHighlight(member)
check(theirs:IsShown(), "(a member with aggro)")
S.group = nil
M.Fire("GROUP_ROSTER_UPDATE")
check(not theirs:IsShown() and not mine:IsShown(), "alone again: every highlight gone at once")

local report = ns:AggroHighlightReport()
check(report:find("2 frame(s), 0 highlighted", 1, true) and report:find("alone", 1, true), "the report (/cl souris): " .. report)
check(ns.QOL_MODULES and (function() for _, m in ipairs(ns.QOL_MODULES) do if m.key == "aggrohighlight" then return m.standalone == "ClassicAggroHighlight" end end end)(),
  "a module of the list, taking over the ClassicAggroHighlight addon")

out("== the module off (the next reload)")
ClaraComboPointsDB.qol.aggrohighlight = false
local ns2 = {}
M.LoadAddon(ADDON_DIR, ns2)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
S.group = "party"
local fresh = UnitFrame("CompactPartyFrameMember3", "party1")
CompactUnitFrame_UpdateAggroHighlight(fresh)
check(ns2.AggroHighlightOverlay == nil and fresh.aggroHighlight:IsShown(), "off: the game's own highlight only")

out(string.format("\n%d failure(s)", fails))
return fails
