-- The pet's experience bar once the player's is gone (PetXPBar.lua): at the level cap with a pet that still earns
-- experience, the game's own pet bar (PetExpStatusBarTemplate: the player's bar's template) in the player's bar's
-- place, its old frame hidden, its text the pet's; the bottom slot when free, else the one above, else above them;
-- hidden while the player's own bar shows, without a pet earning experience, the box off.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

-- the game's two bar slots
StatusTrackingBarInfo = { BarsEnum = { None = -1, Reputation = 1, Experience = 4 } }
STATUS_BAR_SIZE_ADJUSTMENT = 3
local main = CreateFrame("Frame", "MainStatusTrackingBarContainer", UIParent)
main:SetSize(1192, 17); main:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 80)
local second = CreateFrame("Frame", "SecondaryStatusTrackingBarContainer", UIParent)
second:SetSize(1192, 17); second:SetPoint("BOTTOM", main, "TOP", 0, 0)
main.shownBarIndex, second.shownBarIndex = 4, -1
main.bars, second.bars = {}, {} -- (their bars: DynamicCam reads them)
StatusTrackingBarManager = CreateFrame("Frame", "StatusTrackingBarManager", UIParent)
function StatusTrackingBarManager:UpdateBarsShown() end
-- the game's pet bar template (Camelot/PetExpBar.xml): the status bar, its text, its old frame
local made = 0
local plainCreate = CreateFrame
CreateFrame = function(kind, name, parent, template, ...)
  local f = plainCreate(kind, name, parent, template ~= "PetExpStatusBarTemplate" and template or nil, ...)
  if template == "PetExpStatusBarTemplate" then
    made = made + 1
    f.StatusBar = plainCreate("StatusBar", nil, f)
    f.overlay = plainCreate("Frame", nil, f)
    function f:SetBarText(t) self.text = t end
    function f:Update() self:UpdateCurrentText() end
    function f:UpdateCurrentText() self.text = "XP: ?" end
    f:Hide()
  end
  return f
end
-- the player at 60 or not; the pet's experience
local canShow, petCur, petMax = true, 20, 52450
GameRulesUtil = { CanShowExperienceBar = function() return canShow end }
S.units = S.units or {}
S.units.pet = { name = "Bruiser", guid = "Pet-1" }
function GetPetExperience() return petCur, petMax end

S.class = "HUNTER"; S.locale = "enUS"
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
local function Bar() return ns.PetXPBarFrame() end

out("== level 59: the player's own bar, nothing of Clara's")
check(Bar() == nil or not Bar():IsShown(), "no pet bar")

out("== level 60, the pet 59: the pet's experience in the player's bar's place")
canShow = false; main.shownBarIndex = -1
ns.PetXPBarUpdate()
local b = Bar()
check(b and b:IsShown(), "shown")
check(b and not b.overlay:IsShown(), "its old character-window frame hidden (the player's bar's look)")
check(b and b.text == "Pet XP: 20/52450 (0%)", "the pet's text only: " .. tostring(b and b.text))
local p, rel = b:GetPoint(1)
check(rel == main and math.abs(b:GetWidth() - (main:GetWidth() - 3)) < 0.5, "the bottom slot, its size (" .. tostring(b:GetWidth()) .. " for " .. tostring(main:GetWidth()) .. ")")
out("== the bottom slot taken (a reputation, a skill): the one above")
main.shownBarIndex = 1
ns.PetXPBarUpdate()
p, rel = b:GetPoint(1)
check(rel == second, "the slot above")
second.shownBarIndex = 1
ns.PetXPBarUpdate()
local p2, rel2, rp2 = b:GetPoint(1)
check(rel2 == main and rp2 == "TOPLEFT", "both taken: just above them")
second.shownBarIndex = -1; main.shownBarIndex = -1
out("== no pet earning experience, the box off, the player's bar back")
petMax = 0
ns.PetXPBarUpdate()
check(not b:IsShown(), "the pet at its cap: hidden")
petMax = 52450
ns:SetPetXPBar(false)
check(not b:IsShown(), "the box off: hidden")
ns:SetPetXPBar(true)
check(b:IsShown(), "on again")
canShow = true
ns.PetXPBarUpdate()
check(not b:IsShown(), "the player's own bar shown: hidden")
check(made == 1, "one bar made")
check(ns:PetXPBarReport():find("pet experience bar:", 1, true) ~= nil, "its line in /cl souris")
check(#(M.blocked or {}) == 0, "nothing blocked")
out("")
out(fails .. " failure(s)")
