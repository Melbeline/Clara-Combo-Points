-- GameFixes.lua: Character Models (Escape > Options > System > Preset: Standard or High Definition) kept for each
-- character, the game keeping one choice for the whole account. The choice made on a character (the game's options,
-- the barber shop) remembered for it by its GUID and set again at its login; a character never seen: High Definition
-- for the Skyborne (High Order and Windshaper), Standard for every other race. A box on Clara's page (ticked by
-- default; unticked: the account's, nothing set), hidden when the game offers no choice; the saved data checked; the
-- line of /cl souris.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

-- the characters: which one is logged in, and its race
local me, race = "Player-A", "Human"
local realGUID, realRace = UnitGUID, UnitRace
UnitGUID = function(u) if u == "player" then return me end return realGUID(u) end
UnitRace = function(u) if u == "player" then return race, race end return realRace(u) end
local function Login(guid, r)
  me, race = guid, r
  M.sdSets = {}
  local ns = {}
  M.LoadAddon(ADDON_DIR, ns)
  M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
  return ns
end
-- the player choosing in the game's options (the game's own call, Clara's hook after it)
local function Choose(sd) C_GameRules.SetSDHDToggleValue(sd, Enum.SdToggleUsageLocationUI.OptionsMenu) end

S.class = "ROGUE"; S.locale = "enUS"
out("== nothing kept yet for any character (a first login with this version): its race's, not High by mistake")
S.sd = false
ClaraComboPointsDB = {}
local ns0 = Login("Player-Z", "Human")
check(S.sd == true and ns0.sv.modelsChars["Player-Z"] == true, "a Human: Standard Definition, kept for it")

S.sd = false -- (the account in High Definition)
ClaraComboPointsDB = { modelsChars = { ["Player-X"] = "junk", [12] = true, ["Player-Y"] = false } }

out("== a Human never seen: Standard Definition")
local ns = Login("Player-A", "Human")
check(ns.sv.modelsChars["Player-X"] == nil and ns.sv.modelsChars[12] == nil and ns.sv.modelsChars["Player-Y"] == false,
  "the saved data checked: the broken entries dropped, the good one kept")
check(S.sd == true and #M.sdSets == 1 and M.sdSets[1][2] == Enum.SdToggleUsageLocationUI.OptionsMenu,
  "set to Standard Definition at the login, as the game's options set it")
check(ns.sv.modelsChars["Player-A"] == true, "kept for this character")
check(ns:ModelsReport():find("Standard Definition", 1, true) and ns:ModelsReport():find("its race's", 1, true),
  "/cl souris: " .. ns:ModelsReport())

out("== the player picks High Definition on it")
Choose(false)
check(S.sd == false and ns.sv.modelsChars["Player-A"] == false, "the game's choice kept for this character (High)")

out("== a Skyborne never seen: High Definition")
S.sd = true -- (the account as another computer left it)
ns = Login("Player-B", "Skyborne")
check(S.sd == false and ns.sv.modelsChars["Player-B"] == false, "set to High Definition, kept for it")
Choose(true)
check(ns.sv.modelsChars["Player-B"] == true and ns.sv.modelsChars["Player-A"] == false,
  "it picks Standard: its own changed, the other character's not")

out("== each character's own at its login, live")
ns = Login("Player-A", "Human")
check(S.sd == false and #M.sdSets == 1, "the Human back: High Definition, as it chose (no reload)")
ns = Login("Player-B", "Skyborne")
check(S.sd == true and #M.sdSets == 1, "the Skyborne back: Standard Definition, as it chose")
ns = Login("Player-B", "Skyborne")
check(#M.sdSets == 0, "already its own: nothing set")
check(ns:ModelsReport():find("already", 1, true), "/cl souris: " .. ns:ModelsReport())

out("== a High Order or a Windshaper: the game names both Skyborne")
check(ns.RaceModels() == false, "Skyborne: High Definition")
race = "Human"; check(ns.RaceModels() == true, "Human: Standard Definition")
race = "Scourge"; check(ns.RaceModels() == true, "Undead: Standard Definition")
race = "HighOrder"; check(ns.RaceModels() == false, "a race word High Order: High Definition all the same")
race = "Windshaper"; check(ns.RaceModels() == false, "Windshaper: High Definition all the same")
race = "Skyborne"

out("== the box on Clara's Interface > General page, under Per character")
local box = M.ClaraBox("SP_MODELS_PER_CHAR")
check(box and box.category.name == ns.L.TP_INTERFACE_GENERAL, "a box in Esc > Options > AddOns > Clara > Interface > General")
if box then
  local text = box.Text:GetText()
  check(box:IsShown() and box:GetChecked() and text:find("Skyborne", 1, true), "shown, ticked by default: " .. tostring(text))
  local rows = M.PageRows(ns.L.TP_INTERFACE_GENERAL)
  local at, header
  for i, r in ipairs(rows) do if r == box.init then at = i end end
  for i = (at or 1) - 1, 1, -1 do if rows[i].kind == "header" then header = rows[i].name; break end end
  check(header == ns.L.TPH_CHARACTER, "under its heading: " .. tostring(header))
  box:Click()
  check(ns.sv.modelsPerChar == false, "unticked: saved")
end

out("== unticked: the account's, nothing set nor kept")
S.sd = false
ns = Login("Player-B", "Skyborne")
check(S.sd == false and #M.sdSets == 0, "the login: the account's left as it is")
Choose(true)
check(ns.sv.modelsChars["Player-B"] == true, "a choice then: not kept (the earlier one stays)")
Choose(false)
check(ns.sv.modelsChars["Player-B"] == true, "nor this one")
check(ns:ModelsReport():find("unticked", 1, true), "/cl souris: " .. ns:ModelsReport())
ns:SetModelsPerChar(true)
check(ns.sv.modelsPerChar == nil and ns.sv.modelsChars["Player-B"] == false, "ticked again: the account's now kept for it")

out("== the game offering no choice")
S.sdOffered = false
S.sd = true
ns = Login("Player-A", "Human")
check(S.sd == true and #M.sdSets == 0, "nothing set")
box = M.ClaraBox("SP_MODELS_PER_CHAR")
check(box and not box:IsShown(), "the box hidden")
check(ns:ModelsReport():find("not offered", 1, true), "/cl souris: " .. ns:ModelsReport())
check(#M.luaErrors == 0, "no Lua error")
out("")
out(fails .. " failure(s)")
