-- The player's portrait menu in French: the game's entries as they are (none moved), then Clara's section and its
-- Reload UI in French ("Recharger l'interface")
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
local ns = {}
S.class = "WARRIOR"; S.locale = "frFR"; S.powerType = 1
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
M.OpenUnitMenu("SELF")
local order = table.concat(M.UnitMenuTexts(), " | ")
check(order:find("Other Options | Edit Mode | Voice Chat | Leave Party | <divider> | Clara Combo Points | Recharger l'interface", 1, true) ~= nil, "after the game's entries (none moved): Clara's section, Reload UI in French (" .. order .. ")")
M.CloseUnitMenu()
out(("\n%d failure(s)"):format(fails))
return fails
