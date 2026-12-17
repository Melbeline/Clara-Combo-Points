-- GameFixes.lua: a spell just learned not put on the action bars by the game (nor its icon flying to them):
-- AutoPushSpellToActionBar 0 at each login, by default; a box on Clara's page under the taskbar icon's turns it back
-- on (once: the player's own after), and off again
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

-- the game's options: the spells pushed to the bars, as a new account has it
M.cvarDefaults.AutoPushSpellToActionBar = "1"
M.cvarDefaults.EnableBlinkApplicationIcon = "1"
local ns = {}
S.class = "MAGE"; S.locale = "enUS"
ClaraComboPointsDB = { noSpellPush = "junk" }
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
check(ns.sv.noSpellPush == nil, "broken saved value: back to the default (on)")
check(C_CVar.GetCVar("AutoPushSpellToActionBar") == "0", "at login: the spells learned not put on the bars")

out("== the box on Clara's Interface > General page")
local box = M.ClaraBox("SP_NO_SPELL_PUSH")
check(box and box.category.name == ns.L.TP_INTERFACE_GENERAL and box:IsShown(), "a box in Esc > Options > AddOns > Clara > Interface > General")
if box then
  local text = box.Text:GetText()
  check(box:GetChecked() and text:find("AutoPushSpellToActionBar", 1, true), "ticked by default: " .. tostring(text))
  check(box.name == ns.L.SP_NO_SPELL_PUSH_NAME, "its short name, the whole text in its tooltip: " .. tostring(box.name))
  box:Click()
  check(ns.sv.noSpellPush == false and C_CVar.GetCVar("AutoPushSpellToActionBar") == "1", "unticked: the spells put on the bars again")
  box:Click()
  check(ns.sv.noSpellPush == nil and C_CVar.GetCVar("AutoPushSpellToActionBar") == "0", "ticked again: not put on the bars")
  box:Click()
end

out("== unticked: the player's own afterwards, never set again at login")
C_CVar.SetCVar("AutoPushSpellToActionBar", "1")
-- (the next login: Clara loaded again, its saved values kept)
local ns2 = {}
M.LoadAddon(ADDON_DIR, ns2)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
check(C_CVar.GetCVar("AutoPushSpellToActionBar") == "1" and ns2.sv.noSpellPush == false, "the next login: left on")
ns = ns2
ns:SetNoSpellPush(true)
check(C_CVar.GetCVar("AutoPushSpellToActionBar") == "0", "ticked: off at once")
check(ns.L.SP_NO_SPELL_PUSH ~= nil, "its words")
out("")
out(fails .. " failure(s)")
