-- XToLevel (built in): its /xtl clear commands (kills, quests, pet battles, battlegrounds, dungeons) empty the records they
-- name, no error (they called functions of other names, which do not exist); in the editions that have it
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
local realLevel = UnitLevel -- (a character still levelling: at the top level XToLevel stands down, as in the game)
function UnitLevel(u) if u == "player" then return 30 end return realLevel(u) end
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
M.Fire("PLAYER_ENTERING_WORLD", true, false)
M.Settle()
local X = rawget(_G, "XToLevel")
if not (X and X.Player and SlashCmdList.XTOLEVEL) then out("(no XToLevel in this edition)"); out(""); out("0 failure(s)"); return 0 end
local data = X.db and X.db.char and X.db.char.data
check(type(data) == "table", "its records there")
data.killList = { { mob = "Wolf", xp = 50 } }
data.questList = { 300 }
data.bgList = { 1000 }
local function Errors() local n = 0 for _ in pairs(M.luaErrors or {}) do n = n + 1 end return n end
for _, c in ipairs({ "clear kills", "clear quests", "clear battles", "clear bg", "clear dungeons" }) do
  local before = Errors()
  local ok, err = pcall(M.Hardware, SlashCmdList.XTOLEVEL, c)
  M.Settle()
  check(ok and Errors() == before, "/xtl " .. c .. ": no error" .. (ok and "" or (" (" .. tostring(err):sub(1, 120) .. ")")))
end
check(#data.killList == 0 and #data.questList == 0 and #data.bgList == 0, "the kills, quests and battlegrounds emptied")
out(string.format("\n%d failure(s)", fails))
return fails
