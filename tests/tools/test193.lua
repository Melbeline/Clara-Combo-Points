-- The minimap's tracking, as ClassicUI has it (TrackingSpell.lua): the active tracking spell's icon on the tracking
-- button (on by default); its buff out of the buff bar (off by default), the buffs after it moved up one slot each,
-- put back when the box is unticked or the spell stops.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, classicui = false, tullarange = false, names = false, tooltipanchor = false } }
MinimapCluster = CreateFrame("Frame", "MinimapCluster", UIParent)
MinimapCluster.Tracking = CreateFrame("Frame", nil, MinimapCluster)
MinimapCluster.Tracking.Button = CreateFrame("Button", nil, MinimapCluster.Tracking)
local tracking = { { name = "Find Herbs", type = "spell", active = false, texture = 133939, spellID = 2383 },
  { name = "Flight Master", type = "townsfolk", active = true, texture = 1 } }
C_Minimap = C_Minimap or {}
C_Minimap.GetNumTrackingTypes = function() return #tracking end
C_Minimap.GetTrackingInfo = function(i) return tracking[i] end
C_Minimap.SetTracking = function(i, on) tracking[i].active = on end
C_UnitAuras = C_UnitAuras or {}
C_UnitAuras.GetPlayerAuraBySpellID = function(id) if id == 2383 and tracking[1].active then return { auraInstanceID = 77 } end end
-- the buff bar: four buffs in their slots, the second the tracking spell's
BuffFrame = CreateFrame("Frame", "BuffFrame", UIParent)
BuffFrame.AuraContainer = CreateFrame("Frame", nil, BuffFrame)
BuffFrame.auraFrames = {}
local AURAS = { { id = 10, spell = 1243 }, { id = 77, spell = 2383 }, { id = 11, spell = 1459 }, { id = 12, spell = 21562 } }
for i = 1, 4 do
  local b = CreateFrame("Button", nil, BuffFrame.AuraContainer)
  b:SetPoint("TOPRIGHT", BuffFrame.AuraContainer, "TOPRIGHT", -(i - 1) * 32, 0)
  BuffFrame.auraFrames[i] = b
end
function BuffFrame:UpdateAuraButtons()
  for i, b in ipairs(self.auraFrames) do
    local a = AURAS[i]
    b.hasValidInfo = a ~= nil
    b.buttonInfo = a and { auraInstanceID = a.id, spellId = a.spell } or nil
    b:SetShown(a ~= nil)
  end
end
function BuffFrame.AuraContainer:UpdateGridLayout() end
local ns = {}
S.class = "DRUID"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
if not ns.TrackingGlassUpdate then out("(no tracking spell in this version)"); out(""); out("0 failure(s)"); return end
local function X(b) local _, _, _, x = b:GetPoint(1) return x end

out("== the spell's icon on the tracking button")
M.Fire("MINIMAP_UPDATE_TRACKING")
local function GlassShown()
  local t = ns.TrackingGlassTexture()
  return t ~= nil and t:IsShown() and t:GetTexture() == 133939
end
check(not GlassShown(), "no spell tracking on: nothing")
tracking[1].active = true
M.Fire("MINIMAP_UPDATE_TRACKING")
check(GlassShown(), "Find Herbs on: its icon on the button")
ns:SetTrackingGlass(false)
check(not GlassShown() and ClaraComboPointsDB.trackingGlass == false, "the box unticked: gone")
ns:SetTrackingGlass(true)

out("== its buff out of the bar (its box ticked)")
BuffFrame:UpdateAuraButtons()
local f = BuffFrame.auraFrames
check(f[2]:IsShown() and X(f[3]) == -64, "by default: left in the bar")
ns:SetTrackingBuffHidden(true)
check(not f[2]:IsShown() and X(f[3]) == -32 and X(f[4]) == -64 and X(f[1]) == 0, "hidden, the next ones one slot up: no gap")
BuffFrame:UpdateAuraButtons()
check(not f[2]:IsShown() and X(f[3]) == -32 and X(f[4]) == -64, "after the game's next fill: the same")
ns:SetTrackingBuffHidden(false)
check(f[2]:IsShown() and X(f[3]) == -64 and X(f[4]) == -96, "the box unticked: back in place")
ns:SetTrackingBuffHidden(true)
tracking[1].active = false
M.Fire("MINIMAP_UPDATE_TRACKING")
check(f[2]:IsShown() and X(f[3]) == -64, "the tracking stopped: back in place")

out("")
out(fails .. " failure(s)")
