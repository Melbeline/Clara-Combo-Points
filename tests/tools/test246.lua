-- GameFixes.lua: the player's own name, first name alone or first name and surname (the game's surname box, the
-- UnitSurnameOwn setting, one for the whole account) kept for each character, as the Character Models: the choice made
-- on a character (the game's box) remembered for it by its GUID and set again at its login, live; a character never
-- seen: the account's as it is then, kept for it; after the fight when logged in during one; a box on Clara's page
-- (ticked by default; unticked: the account's, nothing set nor kept), hidden when the game has no such setting; the
-- saved data checked; the line of /cl souris.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

local me = "Player-A"
local realGUID = UnitGUID
UnitGUID = function(u) if u == "player" then return me end return realGUID(u) end
local sets = 0
local realSet = C_CVar.SetCVar
C_CVar.SetCVar = function(n, v) if n == "UnitSurnameOwn" then sets = sets + 1 end return realSet(n, v) end
SetCVar = C_CVar.SetCVar
local function Login(guid)
  me = guid
  sets = 0
  local ns = {}
  M.LoadAddon(ADDON_DIR, ns)
  M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
  return ns
end
-- the player ticking or unticking the game's box (the game sets the setting; CVAR_UPDATE follows)
local function Choose(on) realSet("UnitSurnameOwn", on and "1" or "0") end
local function Shown() return C_CVar.GetCVarBool("UnitSurnameOwn") end

S.class = "ROGUE"; S.locale = "enUS"
GetBuildInfo = function() return "1.60.1", "71427", "Dec 14 2026", 16001 end
out("== nothing kept yet for any character (a first login with this version): the account's, nothing set")
ClaraComboPointsDB = {}
M.cvars.UnitSurnameOwn = "1"
local ns0 = Login("Player-Z")
check(C_CVar.GetCVarBool("UnitSurnameOwn") == true and sets == 0 and ns0.sv.surnameChars["Player-Z"] == true,
  "first name and surname left as they were, kept for it (" .. ns0:SurnameReport() .. ")")

ClaraComboPointsDB = { surnameChars = { ["Player-X"] = "junk", [12] = true, ["Player-Y"] = false } }

out("== a character never seen: the account's kept for it")
M.cvars.UnitSurnameOwn = "1"
local ns = Login("Player-A")
check(ns.sv.surnameChars["Player-X"] == nil and ns.sv.surnameChars[12] == nil and ns.sv.surnameChars["Player-Y"] == false,
  "the saved data checked: the broken entries dropped, the good one kept")
check(Shown() == true and sets == 0, "nothing set at the login: the account's (first name and surname)")
check(ns.sv.surnameChars["Player-A"] == true, "kept for this character")
check(ns:SurnameReport():find("first name and surname", 1, true) and ns:SurnameReport():find("first seen", 1, true),
  "/cl souris: " .. ns:SurnameReport())

out("== the player unticks the game's box on it: first name alone")
Choose(false)
check(ns.sv.surnameChars["Player-A"] == false, "kept for this character (first name alone)")

out("== another character: the account's as it is then, its own choice after")
ns = Login("Player-B")
check(Shown() == false and sets == 0 and ns.sv.surnameChars["Player-B"] == false, "never seen: first name alone, the account's")
Choose(true)
check(ns.sv.surnameChars["Player-B"] == true and ns.sv.surnameChars["Player-A"] == false,
  "it shows its surname: its own changed, the other character's not")

out("== each character's own at its login, without a reload")
ns = Login("Player-A")
check(Shown() == false and sets == 1, "A back: first name alone, as it chose")
check(ns:SurnameReport():find("first name alone", 1, true) and ns:SurnameReport():find("set", 1, true), "/cl souris: " .. ns:SurnameReport())
ns = Login("Player-B")
check(Shown() == true and sets == 1, "B back: first name and surname, as it chose")
ns = Login("Player-B")
check(sets == 0 and ns:SurnameReport():find("already", 1, true), "already its own: nothing set")

out("== logged in during a fight: set at its end")
realSet("UnitSurnameOwn", "1")
S.inCombat = true
ns = Login("Player-A")
check(Shown() == true and sets == 0 and ns:SurnameReport():find("fight", 1, true), "in the fight: waiting (" .. ns:SurnameReport() .. ")")
S.inCombat = false
M.Fire("PLAYER_REGEN_ENABLED")
check(Shown() == false and sets == 1, "the fight over: first name alone")

out("== the logout keeps the account's for the character")
M.cvars.UnitSurnameOwn = "1" -- (changed with no event, as a change the watch would not see)
M.Fire("PLAYER_LOGOUT")
check(ns.sv.surnameChars["Player-A"] == true, "the account's at the logout kept for it")

out("== the box on Clara's page")
ns = Login("Player-A")
M.ShowSettingsPage(ns.settingsCategory)
local page = ns.settingsCategory and ns.settingsCategory.frame
check(page and page.surnamePerChar, "a box in Esc > Options > AddOns > Clara")
if page and page.surnamePerChar then
  local box = page.surnamePerChar
  local text = (box.Text or box.text):GetText()
  check(box:IsShown() and box:GetChecked() and text:find("surname", 1, true), "shown, ticked by default: " .. tostring(text))
  local _, _, _, _, y1 = page.modelsPerChar:GetPoint(1)
  local _, _, _, _, y2 = box:GetPoint(1)
  check(y2 < y1, "under the Character Models' box")
  box:Click()
  check(ns.sv.surnamePerChar == false, "unticked: saved")
end

out("== unticked: the account's, nothing set nor kept")
realSet("UnitSurnameOwn", "0")
ns = Login("Player-B")
check(Shown() == false and sets == 0, "the login: the account's left as it is")
Choose(true)
Choose(false)
check(ns.sv.surnameChars["Player-B"] == true, "the choices then: not kept (the earlier one stays)")
check(ns:SurnameReport():find("unticked", 1, true), "/cl souris: " .. ns:SurnameReport())
ns:SetSurnamePerChar(true)
check(ns.sv.surnamePerChar == nil and ns.sv.surnameChars["Player-B"] == false, "ticked again: the account's now kept for it")

out("== the game without such a setting")
M.cvars.UnitSurnameOwn = nil
local saved = M.cvarDefaults.UnitSurnameOwn
M.cvarDefaults.UnitSurnameOwn = nil
ns = Login("Player-A")
check(sets == 0, "nothing set")
M.ShowSettingsPage(ns.settingsCategory)
page = ns.settingsCategory and ns.settingsCategory.frame
check(page and page.surnamePerChar and not page.surnamePerChar:IsShown(), "the box hidden")
check(ns:SurnameReport():find("not offered", 1, true), "/cl souris: " .. ns:SurnameReport())
M.cvarDefaults.UnitSurnameOwn = saved
for _, e in ipairs(M.luaErrors) do out("    " .. tostring(e):sub(1, 300)) end
check(#M.luaErrors == 0, "no Lua error")
out("")
out(fails .. " failure(s)")
return fails
