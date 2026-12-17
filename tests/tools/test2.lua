-- Corrupt saved values repaired at login, the options open, LibSharedMedia's fonts merged without duplicates
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local ns = {}
S.class = "WARRIOR"
-- fake LibSharedMedia with one extra font and one duplicate name
-- (a LibStub newer than the addon's own, so that it stays: the libraries register in it)
local lsm = { List = function() return { "Arial Narrow", "Expressway" } end,
              Fetch = function(_, _, n) return "Interface\\AddOns\\SharedMedia\\" .. n .. ".ttf" end }
LibStub = setmetatable({ minor = 99, libs = { ["LibSharedMedia-3.0"] = lsm }, minors = {} }, {
  __call = function(self, name, silent) return self.libs[name] end })
function LibStub:NewLibrary(major, minor)
  local old = self.libs[major]
  if old and (self.minors[major] or 0) >= minor then return nil end
  self.libs[major] = old or {}
  self.minors[major] = minor
  return self.libs[major], old and self.minors[major]
end
function LibStub:GetLibrary(major, silent) return self.libs[major], self.minors[major] end -- (its minor too, as the real one)
M.LoadAddon(ADDON_DIR, ns)
-- (an edition shipping LibSharedMedia itself, as EnhancedRaidFrames's in the one with ClassicUI: that copy upgrades
-- the fake in place, as LibStub does in the game, so the extra font is registered with it the way SharedMedia would)
local media = LibStub("LibSharedMedia-3.0")
if media.Register then media:Register("font", "Expressway", "Interface\\AddOns\\SharedMedia\\Expressway.ttf") end
ClaraComboPointsDB = { scale = "bad", colors = { cp1 = { r = "x" } }, outline = "WHAT", fontSize = 500 }
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
-- (every class of World of Warcraft: Forever has its HUD tab: a Warrior here; a class without one is not of the game)
check(ns.enabled and ns.sv.profiles.WARRIOR ~= nil, "a Warrior: its own profile, the HUD on")
M.Fire("PLAYER_ENTERING_WORLD", true, false)
check(ns.db.scale == 1 and ns.db.colors.cp1.r == 1 and ns.db.outline == "OUTLINE" and ns.db.fontSize == 17, "corrupt saved values repaired")
SlashCmdList.CLARACOMBOPOINTS("")
check(ClaraComboPointsOptions:IsShown(), "the options open")
local names = {}
for _, f in ipairs(ns:GetFonts()) do names[f.name] = (names[f.name] or 0) + 1 end
check(names["Expressway"] == 1 and names["Arial Narrow"] == 1, "LibSharedMedia fonts merged without duplicates")
out(string.format("\n%d failure(s)", fails))
return fails
