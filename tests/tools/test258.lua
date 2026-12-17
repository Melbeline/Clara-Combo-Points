-- On the game's own action bars, a spell that needs a form, a stance or stealth takes it first (ActionForms.lua): a
-- secure header of Clara's holds each slot's condition (read out of combat from the spell's tooltip, as the HUD's icons
-- do: Clicks.lua), and its snippet, run by the game's state driver at each change of form, stealth or page (in combat
-- too), gives each game button the "macro" type with the cast of what is missing, or its "action" type back.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

local ENRAGE, MOONFIRE, POUNCE, MAUL = 5229, 8921, 9005, 6807
M.SPELLS[ENRAGE] = M.SPELLS[ENRAGE] or { "Enrage", 132126, 0 }
M.SPELLS[MOONFIRE] = M.SPELLS[MOONFIRE] or { "Moonfire", 136096, 25 }
S.class = "DRUID"; S.locale = "enUS"; S.powerType = 0
S.forms = { 5487, 768 }; S.form = 0
S.knownSpells = { [ENRAGE] = true, [MOONFIRE] = true, [POUNCE] = true, [MAUL] = true, [5487] = true, [768] = true, [5215] = true }
S.tooltips = { [ENRAGE] = { "Enrage", "Requires Bear Form, Dire Bear Form" }, [MAUL] = { "Maul", "Requires Bear Form, Dire Bear Form" },
  [POUNCE] = { "Pounce", "Requires Cat Form" }, [MOONFIRE] = { "Moonfire", "Burns the enemy." } }
-- the caster page (1), the Bear Form page (9: slots 97-108), the Cat Form page (7: 73-84); the first bar under it (page 6)
S.actions = { [1] = { "spell", ENRAGE }, [2] = { "spell", MOONFIRE }, [3] = { "spell", POUNCE }, [61] = { "spell", ENRAGE },
  [97] = { "spell", MAUL }, [75] = { "spell", POUNCE } }
S.actionPage = 1
-- the game's buttons, as its ActionBar_OnLoad makes them (each in a container on its bar; the main bar's page from the
-- game, the other bars' from their "actionpage")
local function Buttons()
  for i = 1, 12 do
    if not rawget(_G, "ActionButton" .. i) then
      local c = CreateFrame("Frame", "MainActionBarButtonContainer" .. i, MainActionBar or UIParent)
      local b = CreateFrame("CheckButton", "ActionButton" .. i, c, "SecureActionButtonTemplate")
      b:SetID(i); b:SetAttribute("type", "action"); b:SetAttribute("useparent-actionpage", true)
    end
  end
  local bar = CreateFrame("Frame", "ClaraTestBottomLeft", UIParent)
  bar:SetAttribute("actionpage", 6)
  for i = 1, 12 do
    if not rawget(_G, "MultiBarBottomLeftButton" .. i) then
      local c = CreateFrame("Frame", nil, bar)
      local b = CreateFrame("CheckButton", "MultiBarBottomLeftButton" .. i, c, "SecureActionButtonTemplate")
      b:SetID(i); b:SetAttribute("type", "action"); b:SetAttribute("useparent-actionpage", true)
    end
  end
end
Buttons()
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
M.now = 100
M.Frame(0.3); M.Settle()

local H = _G.ClaraActionFormsHeader
check(H ~= nil and H._protected == true, "a secure header of Clara's")
local drivers = H and M.stateDriverList[H] or {}
check(drivers.form and drivers.form:find("[form:1]1", 1, true) and drivers.stealth == "[stealth]1;0" and drivers.page
  and drivers.page:find("[bonusbar:3]b3", 1, true), "the game's state drivers: form, stealth, page")
check(M.stateDriverList[ActionButton1] == nil, "none on the game's buttons")
check(H and H:GetAttribute("c1") == "[form:1] action; /cast Bear Form", "slot 1, Enrage: Bear Form first (" .. tostring(H and H:GetAttribute("c1")) .. ")")
check(H and H:GetAttribute("c2") == nil, "slot 2, Moonfire: nothing")
check(H and H:GetAttribute("c3") == "[form:2,stealth] action; [form:2] /cast Prowl; /cast Cat Form", "slot 3, Pounce: Cat Form, then Prowl (" .. tostring(H and H:GetAttribute("c3")) .. ")")
check(H and H:GetAttribute("c61") ~= nil and H:GetAttribute("c97") ~= nil, "the other pages' slots too")

-- the snippet as the game runs it (secure, in its restricted environment), with the game's macro conditions
local stealthed = false
local function Parse(rule)
  for part in (rule .. ";"):gmatch("([^;]*);") do
    local conds, value = part:match("^%s*(%b[])%s*(.-)%s*$")
    if not conds then return (part:gsub("^%s+", ""):gsub("%s+$", "")) end
    local ok = true
    for c in conds:sub(2, -2):gmatch("[^,]+") do
      local key, arg = c:match("^(%a+):?(.*)$")
      if key == "form" then
        local any = false
        for n in arg:gmatch("%d+") do if tonumber(n) == S.form then any = true end end
        ok = ok and any
      elseif key == "stealth" then ok = ok and stealthed
      else error("condition not followed here: " .. c) end
    end
    if ok then return value end
  end
end
M.SnippetGlobals.SecureCmdOptionParse = Parse
local function Run(state)
  M.RunSnippet(H, H, H:GetAttribute("_onstate-" .. state))
end
local function Btn(b) return tostring(b:GetAttribute("type")) .. " " .. tostring(b:GetAttribute("macrotext")) end

out("== caster form")
Run("form")
check(ActionButton1:GetAttribute("type") == "macro" and ActionButton1:GetAttribute("macrotext") == "/cast Bear Form",
  "Enrage's button: a press casts Bear Form (" .. Btn(ActionButton1) .. ")")
check(ActionButton2:GetAttribute("type") == "action" and ActionButton2:GetAttribute("macrotext") == nil, "Moonfire's: the game's own (" .. Btn(ActionButton2) .. ")")
check(ActionButton3:GetAttribute("macrotext") == "/cast Cat Form", "Pounce's: Cat Form first (" .. Btn(ActionButton3) .. ")")
check(MultiBarBottomLeftButton1:GetAttribute("macrotext") == "/cast Bear Form", "a bar of its own page (slot 61) too (" .. Btn(MultiBarBottomLeftButton1) .. ")")

out("== Bear Form (the main bar on its page 9): the game's buttons as they were")
S.form = 1; S.actionPage = 9
Run("page")
check(ActionButton1:GetAttribute("type") == "action" and ActionButton1:GetAttribute("macrotext") == nil and ActionButton1:GetAttribute("clara-form") == nil,
  "slot 97, Maul in Bear Form: one press, the game's action (" .. Btn(ActionButton1) .. ")")
check(MultiBarBottomLeftButton1:GetAttribute("type") == "action", "Enrage under it, in Bear Form: the game's action")
check(ActionButton3:GetAttribute("type") == "action", "nothing on slot 99: the game's action")

out("== Cat Form, then Prowl: a press each")
S.form = 2; S.actionPage = 7
Run("form")
check(ActionButton3:GetAttribute("macrotext") == "/cast Prowl", "Pounce (slot 75) in Cat Form: Prowl first (" .. Btn(ActionButton3) .. ")")
check(MultiBarBottomLeftButton1:GetAttribute("macrotext") == "/cast Bear Form", "Enrage in Cat Form: Bear Form first")
stealthed = true
Run("stealth")
check(ActionButton3:GetAttribute("type") == "action", "prowling: Pounce at one press")

out("== in a fight: the snippet still runs (the game's secure code), the slots read again after it")
S.inCombat = true; M.Fire("PLAYER_REGEN_DISABLED")
stealthed = false; S.form = 0; S.actionPage = 1
Run("form")
check(ActionButton1:GetAttribute("macrotext") == "/cast Bear Form", "caster form in a fight: Bear Form first again")
S.actions[2] = { "spell", MAUL }
M.Fire("ACTIONBAR_SLOT_CHANGED", 2); M.Settle()
check(H:GetAttribute("c2") == nil and ns:ActionFormsReport():find("waiting for the end of the fight", 1, true), "a slot changed in a fight: read after it")
S.inCombat = false; M.Fire("PLAYER_REGEN_ENABLED"); M.Settle()
check(H:GetAttribute("c2") == "[form:1] action; /cast Bear Form", "after the fight: Maul's slot read")
Run("refresh")
check(ActionButton2:GetAttribute("macrotext") == "/cast Bear Form", "and its button set")

out("== another addon's button left alone")
ActionButton1:SetAttribute("type", "spell"); ActionButton1:SetAttribute("clara-form", nil); ActionButton1:SetAttribute("macrotext", nil)
Run("refresh")
check(ActionButton1:GetAttribute("type") == "spell" and ActionButton1:GetAttribute("macrotext") == nil, "a button not of the game's action type: untouched")
ActionButton1:SetAttribute("type", "action")
Run("refresh")

out("== the box off: every button as the game made it")
check(ns.L and ns.L.SP_FORM_FIRST_BARS and ns.L.SP_FORM_FIRST_BARS:find("stance", 1, true), "its text")
check(ns:FormFirstBars() == true and ns.sv.formFirstBars == nil, "on by default")
ns:SetFormFirstBars(false)
Run("refresh")
local any = false
for _, b in ipairs({ ActionButton1, ActionButton2, ActionButton3, MultiBarBottomLeftButton1 }) do
  if b:GetAttribute("type") ~= "action" or b:GetAttribute("macrotext") or b:GetAttribute("clara-form") then any = true end
end
check(not any and ns.sv.formFirstBars == false and H:GetAttribute("c1") == nil, "off: none changed, no condition kept (" .. Btn(ActionButton1) .. ", " .. tostring(ActionButton1:GetAttribute("clara-form")) .. ", " .. tostring(H:GetAttribute("c1")) .. ", " .. tostring(H:GetAttribute("on")) .. ")")
ns:SetFormFirstBars(true)
Run("refresh")
check(ActionButton1:GetAttribute("macrotext") == "/cast Bear Form", "on again")
check(ns:ActionFormsReport():find("form first on the game's bars: on", 1, true), "/cl souris: " .. ns:ActionFormsReport())

out("== a warrior: the stance first")
M.NewSession(ADDON_DIR, true, function()
  S.class = "WARRIOR"; S.powerType = 1
  M.SPELLS[6572] = M.SPELLS[6572] or { "Revenge", 132353, 5 }
  M.SPELLS[5308] = M.SPELLS[5308] or { "Execute", 135358, 15 }
  M.SPELLS[2458] = M.SPELLS[2458] or { "Berserker Stance", 132275, 0 }
  S.forms = { 2457, 71, 2458 }; S.form = 1
  S.knownSpells = { [6572] = true, [5308] = true, [2457] = true, [71] = true, [2458] = true }
  S.tooltips = { [6572] = { "Revenge", "Requires Defensive Stance" }, [5308] = { "Execute", "Requires Battle Stance, Berserker Stance" } }
  S.actions = { [1] = { "spell", 6572 }, [2] = { "spell", 5308 } }
  S.actionPage = 1
  Buttons()
end)
M.Frame(0.3); M.Settle()
H = _G.ClaraActionFormsHeader
check(H:GetAttribute("c1") == "[form:2] action; /cast Defensive Stance", "Revenge: Defensive Stance (" .. tostring(H:GetAttribute("c1")) .. ")")
check(H:GetAttribute("c2") == "[form:1/3] action; /cast Battle Stance", "Execute: Battle or Berserker Stance, Battle first (" .. tostring(H:GetAttribute("c2")) .. ")")
M.SnippetGlobals.SecureCmdOptionParse = Parse
Run("form")
check(ActionButton1:GetAttribute("macrotext") == "/cast Defensive Stance" and ActionButton2:GetAttribute("type") == "action",
  "in Battle Stance: Revenge takes Defensive Stance, Execute one press")

out("== a rogue: Stealth first")
M.NewSession(ADDON_DIR, true, function()
  S.class = "ROGUE"; S.powerType = 3
  M.SPELLS[8676] = M.SPELLS[8676] or { "Ambush", 132282, 60 }
  S.forms = { 1784 }; S.form = 0
  S.knownSpells = { [8676] = true, [1784] = true }
  S.tooltips = { [8676] = { "Ambush", "Requires Daggers" } }
  S.actions = { [1] = { "spell", 8676 } }
  S.actionPage = 1
  Buttons()
end)
M.Frame(0.3); M.Settle()
H = _G.ClaraActionFormsHeader
check(H:GetAttribute("c1") == "[stealth] action; /cast Stealth", "Ambush: Stealth (" .. tostring(H:GetAttribute("c1")) .. ")")
stealthed = false
M.SnippetGlobals.SecureCmdOptionParse = Parse
Run("stealth")
check(ActionButton1:GetAttribute("macrotext") == "/cast Stealth", "out of stealth: a press casts Stealth")
stealthed = true; Run("stealth")
check(ActionButton1:GetAttribute("type") == "action", "stealthed: Ambush at one press")

check(#(M.blockedAll or {}) == 0, "nothing refused (" .. tostring(M.blockedAll and M.blockedAll[1]) .. ")")
check(#(M.luaErrors or {}) == 0, "no Lua error (" .. tostring(M.luaErrors and M.luaErrors[1]) .. ")")
out("")
out(fails .. " failure(s)")
