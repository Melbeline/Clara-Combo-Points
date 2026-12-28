-- The target's target's power bar (GameFixes.lua): after the game's own update, the target frame's art for the same
-- power (WoW Forever draws the small frame's own grey), else the plain bar in the power's color; other frames untouched.
-- The Resting aura's looping 60 s count not shown.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, classicui = false, tullarange = false, names = false,
  tooltipanchor = false, mail = false, reverseengineering = false } }
PowerBarColor = { MANA = { r = 0, g = 0, b = 1, atlasElementName = "Mana" }, RAGE = { r = 1, g = 0, b = 0, atlasElementName = "Rage" } }
local token = "MANA"
function UnitPowerType() return 0, token end
local atlases = { ["UI-HUD-UnitFrame-Target-PortraitOn-Bar-Mana"] = true }
C_Texture = C_Texture or {}
C_Texture.GetAtlasInfo = function(n) return atlases[n] and {} or nil end
function UnitFrameManaBar_UpdateType(bar) bar.tex = "UI-HUD-UnitFrame-" .. bar.unitFrame.frameType .. "-PortraitOn-Bar-Mana"; bar.color = { 1, 1, 1 } end
local ns = {}
S.class = "PRIEST"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
local function Bar(kind)
  local b = { unit = "targettarget", unitFrame = { frameType = kind, portrait = true } }
  function b:SetStatusBarTexture(t) self.tex = t end
  function b:SetStatusBarColor(r, g, bb) self.color = { r, g, bb } end
  return b
end
local tot = Bar("TargetofTarget")
UnitFrameManaBar_UpdateType(tot)
check(tot.tex == "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Mana" and tot.color[1] == 1, "the target's mana art on it: " .. tostring(tot.tex))
token = "RAGE"
UnitFrameManaBar_UpdateType(tot)
check(tot.tex == "Interface\\TargetingFrame\\UI-StatusBar" and tot.color[1] == 1 and tot.color[2] == 0, "no such art: the plain bar in rage's red")
local target = Bar("Target")
token = "MANA"
UnitFrameManaBar_UpdateType(target)
check(target.tex == "UI-HUD-UnitFrame-Target-PortraitOn-Bar-Mana", "the target frame itself: as the game made it")
out("== the Resting aura: no count under it (a state, not a time)")
C_UnitAuras = C_UnitAuras or {}
C_UnitAuras.GetAuraDataByAuraInstanceID = function(_, id) return ({ [7] = { spellId = 1331671 }, [8] = { spellId = 429959 } })[id] end
local function Button(id)
  local b = { buttonInfo = { auraInstanceID = id }, Duration = { shown = true } }
  function b.Duration:Hide() self.shown = false end
  return b
end
local resting, rested = Button(7), Button(8)
ns.AuraNoCount(resting); ns.AuraNoCount(rested)
check(resting.Duration.shown == false and rested.Duration.shown == true, "Resting's count hidden; Well-Rested's hours kept")
out("== an aura instance number come back for another aura: that aura's count kept (read again each time)")
local auras = { [7] = { spellId = 1331671 } }
C_UnitAuras.GetAuraDataByAuraInstanceID = function(_, id) return auras[id] end
local b = Button(7)
ns.AuraNoCount(b)
check(b.Duration.shown == false, "Resting under number 7: hidden")
auras[7] = { spellId = 16864 } -- (Omen of Clarity, the same number later)
b.Duration.shown = true -- (the game shows its count again, as it does each tick)
ns.AuraNoCount(b)
check(b.Duration.shown == true, "another aura under the same number: its count left shown")

out("")
out(fails .. " failure(s)")
