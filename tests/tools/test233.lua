-- The inspect window kept open while it still shows the same player (GameFixes.lua): the game's own closes it at
-- every GROUP_ROSTER_UPDATE when the player was inspected from a party or raid frame, and at every
-- PLAYER_TARGET_CHANGED when from the target. Clara takes those two events and closes it only when that unit is now
-- someone else (or no one, or can't be told).
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "71427", "Dec 14 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, classicui = false, tullarange = false, names = false, tooltipanchor = false } }

local ns = {}
S.class = "WARRIOR"; S.locale = "enUS"; S.level = 60; S.group = "party"
S.units = { party1 = { name = "Elle Woods", guid = "Player-1-0000E11", player = true },
  party2 = { name = "Lia Moon", guid = "Player-1-0000A22", player = true } }
S.target = { name = "Elle Woods", guid = "Player-1-0000E11" }
local oldGUID = UnitGUID
function UnitGUID(u) if u == "target" then return S.target and S.target.guid end return oldGUID(u) end
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")

-- WoW Forever's inspect window, loaded on demand (Blizzard_InspectUI/Camelot: its events and its rule)
local closes = 0
local f = CreateFrame("Frame", "InspectFrame", UIParent)
f:Hide()
for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "GROUP_ROSTER_UPDATE", "UNIT_NAME_UPDATE", "INSPECT_READY" }) do f:RegisterEvent(e) end
f:SetScript("OnEvent", function(self, event, ...)
  if event == "INSPECT_READY" then
    local guid = ...
    if self.unit and UnitGUID(self.unit) == guid then ShowUIPanel(self) end
  end
  if not self:IsShown() then return end
  if event == "PLAYER_TARGET_CHANGED" and self.unit == "target" or event == "GROUP_ROSTER_UPDATE" and self.unit ~= "target" then
    closes = closes + 1
    HideUIPanel(self)
  end
end)
local function Inspect(unit) HideUIPanel(f); f.unit = unit; M.Fire("INSPECT_READY", UnitGUID(unit)) end

out("== before Blizzard_InspectUI is seen: the game's rule")
Inspect("party1")
check(f:IsShown(), "inspected from the party frame: shown")
M.Fire("GROUP_ROSTER_UPDATE")
check(not f:IsShown() and closes == 1, "the game alone: closed at a change of the group")

out("== Clara's rule")
M.Fire("ADDON_LOADED", "Blizzard_InspectUI")
closes = 0
Inspect("party1")
check(f:IsShown(), "inspected from the party frame: shown")
M.Fire("GROUP_ROSTER_UPDATE")
M.Fire("GROUP_ROSTER_UPDATE")
check(f:IsShown() and closes == 0, "changes of the group, the same player in party1: still shown, the game's own close not run")
M.Fire("PLAYER_TARGET_CHANGED")
check(f:IsShown(), "the target changed: a member's window stays")
S.units.party1 = S.units.party2
M.Fire("GROUP_ROSTER_UPDATE")
check(not f:IsShown(), "another player now in party1: closed")
S.units.party1 = { name = "Elle Woods", guid = "Player-1-0000E11", player = true }

Inspect("party1")
S.units.party1 = nil
M.Fire("GROUP_ROSTER_UPDATE")
check(not f:IsShown(), "the member gone from the group: closed")
S.units.party1 = { name = "Elle Woods", guid = "Player-1-0000E11", player = true }

out("== from the target")
Inspect("target")
check(f:IsShown(), "inspected from the target: shown")
M.Fire("GROUP_ROSTER_UPDATE")
check(f:IsShown(), "a change of the group: the target's window stays")
M.Fire("PLAYER_TARGET_CHANGED")
check(f:IsShown(), "PLAYER_TARGET_CHANGED, still the same target: stays")
S.target = { name = "Lia Moon", guid = "Player-1-0000A22" }
M.Fire("PLAYER_TARGET_CHANGED")
check(not f:IsShown(), "another target: closed")

out("== a hidden identity: closed, as the game")
S.target = { name = "Elle Woods", guid = "Player-1-0000E11" }
Inspect("target")
local secretGUID = UnitGUID
UnitGUID = function(u) return M.Secret(secretGUID(u)) end
M.Fire("PLAYER_TARGET_CHANGED")
check(not f:IsShown(), "the target's GUID hidden: can't be told, closed")
UnitGUID = secretGUID

out(fails .. " failure(s)")
