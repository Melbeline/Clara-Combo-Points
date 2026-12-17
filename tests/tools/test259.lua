-- A druid's energy bar out of Cat Form (Visibility page, Display: "Show the energy bar out of Cat Form"): shown by
-- default; off, hidden in caster form (and the other forms without energy), its room kept (the bars and icons stay
-- where they are in every form); shown in Cat Form, rage in Bear Form, and while unlocked or the options open.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
S.class = "DRUID"; S.powerType = 0; S.locale = "enUS"
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
local hud, energyBar = ns.hud, ns.powerBar
local function shapeshift(pt) S.powerType = pt; M.Fire("UPDATE_SHAPESHIFT_FORM"); M.Fire("UNIT_DISPLAYPOWER", "player") end
local function y(f) local p = f._points and f._points[1] return p and p[5] end

check(ns.db.druidEnergyOutOfCat == true, "on by default (the bar in every form, as before)")
ns:SetDruidCatOnly(false)
check(hud:IsShown() and energyBar:IsShown(), "'Cat and Bear Form only' off, caster form: the energy bar shown")
local manaY = y(ns.manaBar)

out("== off")
ns:SetDruidEnergyOutOfCat(false)
check(ns.db.druidEnergyOutOfCat == false, "kept in the profile")
check(hud:IsShown() and not energyBar:IsShown() and ns.manaBar:IsShown(), "caster form: no energy bar, the mana bar still")
check(y(ns.manaBar) == manaY, "its room kept: the mana bar where it was (" .. tostring(manaY) .. ", " .. tostring(y(ns.manaBar)) .. ")")
check(ns.comboRow:IsShown(), "the combo points still (only the energy bar asked)")
shapeshift(3) -- Cat Form
check(energyBar:IsShown(), "Cat Form: the energy bar")
S.rage = 40
shapeshift(1) -- Bear Form
check(energyBar:IsShown() and M.reveal(energyBar._value) == 40, "Bear Form: the bar shows rage")
shapeshift(0)
check(not energyBar:IsShown(), "back in caster form: hidden again")
ns:SetLocked(false)
check(energyBar:IsShown(), "unlocked: shown, to be moved")
ns:SetLocked(true)
check(not energyBar:IsShown(), "locked again: hidden")

out("== the option on the Visibility page")
SlashCmdList.CLARACOMBOPOINTS("")
check(energyBar:IsShown(), "the options open: shown, to be coloured")
local box
for _, r in ipairs(M.regions) do
  if r._kind == "FontString" and r._text == "Show the energy bar out of Cat Form" then box = r._parent end
end
check(box ~= nil and box:GetChecked() == false, "its box, unticked")
check(box and box:IsEnabled() ~= false, "'Cat and Bear Form only' off: the box can be ticked")
box:Click()
check(ns.db.druidEnergyOutOfCat == true, "ticked: on")
ns:SetDruidCatOnly(true)
check(box:IsEnabled() == false, "'Cat and Bear Form only' on: the box greyed (nothing shows out of the two forms)")
ClaraComboPointsOptions:Hide()
check(not energyBar:IsShown() and ns.manaBar:IsShown(), "caster form, 'Cat and Bear Form only': the mana bar alone, as before")

check(#(M.luaErrors or {}) == 0, "no Lua error (" .. tostring(M.luaErrors and M.luaErrors[1]) .. ")")
out("")
out(fails .. " failure(s)")
