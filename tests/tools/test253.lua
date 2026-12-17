-- The rage bar of the player's portrait (PortraitRage.lua): the rage about to be spent (a queued Heroic Strike, a
-- spell being cast) marked over the end of its fill, as on Clara's own bar: a texture over the bar cut to a segment that
-- hangs off the fill's right end, its width the cost over the rage maximum; nothing while the bar is not on rage, the
-- box unticked, or nothing queued. The box shown for warriors and druids only.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, classicui = false, tullarange = false, names = false,
  tooltipanchor = false, mail = false, reverseengineering = false } }
S.class = "WARRIOR"; S.locale = "enUS"; S.powerType = 1; S.rageMax = 100
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
if not ns.PortraitRageRefresh then out("(no portrait rage in this version)"); out(""); out("0 failure(s)"); return end
local bar = PlayerFrame.PlayerFrameContent.PlayerFrameContentMain.ManaBarArea.ManaBar
function PlayerFrame_GetManaBar() return bar end
bar:SetSize(124, 10)
if not bar:GetStatusBarTexture() then bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar") end -- (the game sets its atlas as the frame loads)
bar:SetMinMaxValues(0, 100); bar:SetValue(60)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD", true, false)
for _ = 1, 5 do M.Frame(0.2) end

local function Mark()
  -- the texture Clara made over the bar: the one masked by a segment hung off the fill
  for _, r in ipairs({ bar:GetRegions() }) do
    if r._masks then
      for _, m in ipairs(r._masks) do
        local p = m._points and m._points[1]
        if p and p[1] == "TOPRIGHT" and p[2] == bar:GetStatusBarTexture() then return r, m end
      end
    end
  end
end

out("== nothing queued: no mark")
check(Mark() == nil or not Mark():IsShown(), "no mark shown")

out("== Heroic Strike queued (15 rage): the end of the fill marked, 15% of the bar")
S.queued = 78
M.Fire("CURRENT_SPELL_CAST_CHANGED")
M.Frame(0.05)
local fill, seg = Mark()
check(fill ~= nil and fill:IsShown(), "the mark shown")
check(seg and math.abs(seg:GetWidth() - 124 * 0.15) < 0.01, "its width 15% of 124: " .. tostring(seg and seg:GetWidth()))
local layer, sub = fill:GetDrawLayer()
local bl, bs = bar:GetStatusBarTexture():GetDrawLayer()
check(layer == (bl or "ARTWORK") and sub == math.min((bs or 0) + 1, 7), "drawn just over the fill: " .. tostring(layer) .. " " .. tostring(sub))
local r, g, b, a = unpack(fill._color or {})
check(fill._color ~= nil, "in the colour of Clara's own cost mark")
check(ns:PortraitRageReport():find("marked now 15 rage", 1, true), "/cl souris: " .. ns:PortraitRageReport())

out("== Cleave queued (20 rage) with a rage maximum of 50: 40% of the bar")
S.queued = 845; S.rageMax = 50
M.Fire("UNIT_MAXPOWER", "player", "RAGE")
M.Frame(0.05)
check(math.abs(seg:GetWidth() - 124 * 0.4) < 0.01, "its width 40% of 124: " .. seg:GetWidth())
S.rageMax = 100

out("== the attack swung (nothing queued): the mark gone")
S.queued = nil
M.Fire("CURRENT_SPELL_CAST_CHANGED")
M.Frame(0.05)
check(not fill:IsShown(), "no mark")

out("== the box unticked: nothing drawn, even queued")
ns:SetPortraitRage(false)
S.queued = 78
M.Fire("CURRENT_SPELL_CAST_CHANGED")
M.Frame(0.2)
check(not fill:IsShown(), "no mark with the box unticked")
check(ClaraComboPointsDB.portraitRage == false or (ns.sv and ns.sv.portraitRage == false), "kept unticked")
ns:SetPortraitRage(true)
M.Frame(0.05)
check(fill:IsShown(), "ticked again: the mark back")

out("== the bar not on rage (a druid out of Bear Form): nothing drawn")
S.powerType = 0
M.Fire("UNIT_DISPLAYPOWER", "player")
M.Frame(0.05)
check(not fill:IsShown(), "no mark on mana")
out("== the power type secret in a fight: the last one known kept")
S.powerType = 1
M.Fire("UNIT_DISPLAYPOWER", "player")
M.Frame(0.05)
check(fill:IsShown(), "back on rage: marked")
S.secretPowerType = true
M.Frame(0.2)
check(fill:IsShown(), "still marked while the power type reads secret")
S.secretPowerType = nil

out("== a cast in progress with a rage cost (Maul queued + a 15 rage cast): both counted")
S.queued = 6807; S.casting = 78
M.Fire("UNIT_SPELLCAST_START", "player")
M.Frame(0.05)
check(math.abs(seg:GetWidth() - 124 * 0.30) < 0.01, "30 rage marked: " .. seg:GetWidth())
S.casting = nil; S.queued = nil
M.Fire("UNIT_SPELLCAST_STOP", "player")
M.Frame(0.05)
check(not fill:IsShown(), "cast over and nothing queued: no mark")

out("== in a fight (the game's frame protected): marked and taken off, nothing refused")
S.inCombat = true; M.Fire("PLAYER_REGEN_DISABLED")
for k in pairs(M.blocked) do M.blocked[k] = nil end
S.queued = 78
M.Fire("CURRENT_SPELL_CAST_CHANGED"); M.Frame(0.05)
check(fill:IsShown() and math.abs(seg:GetWidth() - 124 * 0.15) < 0.01, "marked in the fight")
S.queued = nil
M.Fire("CURRENT_SPELL_CAST_CHANGED"); M.Frame(0.05)
check(not fill:IsShown(), "taken off in the fight")
check(#M.blocked == 0, "nothing refused: " .. table.concat(M.blocked, ", "))
S.inCombat = false; M.Fire("PLAYER_REGEN_ENABLED")

out("== ClassicUI's bar standing over the game's: the mark on it, none on the game's")
local own = CreateFrame("StatusBar", nil, UIParent)
own:SetSize(119, 12); own:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar"); own:SetMinMaxValues(0, 100); own:SetValue(40)
local before = ns.ClassicUIPowerBar
ns.ClassicUIPowerBar = function(frame) if frame == PlayerFrame then return own end end
S.queued = 78
M.Fire("CURRENT_SPELL_CAST_CHANGED"); M.Frame(0.05)
local ownFill
for _, r in ipairs({ own:GetRegions() }) do if r._masks then ownFill = r end end
check(ownFill and ownFill:IsShown(), "ClassicUI's bar marked")
check(not fill:IsShown(), "the game's (faded under it) not")
check(ns:PortraitRageReport():find("ClassicUI's", 1, true), "/cl souris names it: " .. ns:PortraitRageReport())
own:Hide(); M.Frame(0.2)
check(fill:IsShown() and not ownFill:IsShown(), "ClassicUI's bar hidden (its frames off): back on the game's")
ns.ClassicUIPowerBar = before
S.queued = nil

out("== the option box: warriors and druids only")
local page = ns.SettingsPageChecks or nil
check(ns.L and ns.L.SP_PORTRAIT_RAGE and ns.L.SP_PORTRAIT_RAGE:find("rage", 1, true), "its text: " .. tostring(ns.L and ns.L.SP_PORTRAIT_RAGE))

out("")
out(fails .. " failure(s)")
