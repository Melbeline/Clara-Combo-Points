-- GameFixes.lua: the game's Interact Key tutorial bubble ("Press ... to Interact with nearby NPCs and objects, 0/2",
-- Blizzard_Tutorials) never shown: its count of interactions (softTargetInteractionTutorialTotalInteractions) set to 2
-- and its "no key assigned" one (interactKeyWarningTutorial) to 1 at each login, by default (after the fight if a
-- reload in one); a box on Clara's page under the spells' one turns it off (the game's own then)
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

-- the game's options: the tutorial not done, as a new character has it
M.cvarDefaults.softTargetInteractionTutorialTotalInteractions = "0"
M.cvarDefaults.interactKeyWarningTutorial = "0"
M.cvarDefaults.AutoPushSpellToActionBar = "1"
local ns = {}
S.class = "HUNTER"; S.locale = "enUS"
ClaraComboPointsDB = { noInteractTip = "junk" }
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
check(ns.sv.noInteractTip == nil, "broken saved value: back to the default (on)")
check(C_CVar.GetCVar("softTargetInteractionTutorialTotalInteractions") == "2", "at login: the tutorial's two interactions counted")
check(C_CVar.GetCVar("interactKeyWarningTutorial") == "1", "at login: its 'no key assigned' bubble counted as seen")

out("== the box on Clara's Interface > General page, right under the spells' one")
local box = M.ClaraBox("SP_NO_INTERACT_TIP")
check(box and box.category.name == ns.L.TP_INTERFACE_GENERAL, "a box in Esc > Options > AddOns > Clara > Interface > General")
if box then
  local text = box.Text:GetText()
  check(box:GetChecked() and text:find("Interact", 1, true), "ticked by default: " .. tostring(text))
  local rows = M.PageRows(ns.L.TP_INTERFACE_GENERAL)
  local spells = M.ClaraBox("SP_NO_SPELL_PUSH")
  local a, b
  for i, r in ipairs(rows) do if r == spells.init then a = i elseif r == box.init then b = i end end
  check(a and b == a + 1, "right under the spells' box")
  box:Click()
  check(ns.sv.noInteractTip == false, "unticked: saved")
  C_CVar.SetCVar("softTargetInteractionTutorialTotalInteractions", "0")
  box:Click()
  check(ns.sv.noInteractTip == nil and C_CVar.GetCVar("softTargetInteractionTutorialTotalInteractions") == "2",
    "ticked again: counted as done at once")
  box:Click()
end

out("== unticked: left as it is at the next login")
C_CVar.SetCVar("softTargetInteractionTutorialTotalInteractions", "1")
local ns2 = {}
M.LoadAddon(ADDON_DIR, ns2)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
check(C_CVar.GetCVar("softTargetInteractionTutorialTotalInteractions") == "1" and ns2.sv.noInteractTip == false,
  "the next login: the game's own count")

out("== ticked in a fight: counted once the fight is over (a reload in one takes the same path)")
C_CVar.SetCVar("softTargetInteractionTutorialTotalInteractions", "0")
S.inCombat = true
ns2:SetNoInteractTip(true)
check(ns2.sv.noInteractTip == nil and C_CVar.GetCVar("softTargetInteractionTutorialTotalInteractions") == "0",
  "in the fight: saved, not set yet")
S.inCombat = false
M.Fire("PLAYER_REGEN_ENABLED")
check(C_CVar.GetCVar("softTargetInteractionTutorialTotalInteractions") == "2", "the fight over: counted as done")
check(C_CVar.GetCVar("AutoPushSpellToActionBar") == "0", "(the spells' box still does its own)")
check(ns2.L.SP_NO_INTERACT_TIP ~= nil, "its words")
out("")
out(fails .. " failure(s)")
