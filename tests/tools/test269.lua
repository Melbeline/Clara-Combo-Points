-- The game's bars refused a call in a fight (ADDON_ACTION_BLOCKED on MainActionBar:SetPointBase()...: the action bars,
-- those above and the XP bar vanish until the fight ends): noted in /cl souris with the bars' values an addon's code
-- wrote (issecurevariable: the addon that tainted it), and one line in the chat a session saying what to do. Another
-- refused call (not the bars'): noted only.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
GetBuildInfo = function() return "1.60.1", "71427", "Dec 14 2026", 16001 end
-- the game's bars: one value written by an addon's code (MainActionBar.isTainted), the rest the game's
MainActionBar = MainActionBar or CreateFrame("Frame", "MainActionBar", UIParent)
MainActionBar.isTainted = true
function issecurevariable(t, k)
  if t == MainActionBar and k == "isTainted" then return false, "SomeAddon" end
  if t == MainActionBar then return true, nil end
  return true, nil
end
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD", true, false)
M.Settle()
if not ns.TaintedBarValues then out("(not in this version)"); out(""); out("0 failure(s)"); return end

local function Said(pat) local n = 0 for _, l in ipairs(M.chat or {}) do if l:find(pat, 1, true) then n = n + 1 end end return n end
local function Report() return table.concat(ns:FightWindowsReport(), "\n") end

out("== the bars' values an addon wrote")
local t = ns.TaintedBarValues()
check(#t == 1 and t[1] == "MainActionBar.isTainted (SomeAddon)", "found, with who wrote it: " .. tostring(t[1]))

out("== another call refused: noted only")
M.chat = {}
M.Fire("ADDON_ACTION_BLOCKED", "OtherAddon", "CastSpellByName()")
check(Report():find("blocked: OtherAddon CastSpellByName()", 1, true) and Said("Clara: the game blocked") == 0, "in the report, nothing said")

out("== the bars' layout refused in a fight: noted with the tainted values, said once")
S.inCombat = true
M.Fire("ADDON_ACTION_BLOCKED", "ClaraComboPoints", "MainActionBar:SetPointBase()")
local r = Report()
check(r:find("blocked: ClaraComboPoints MainActionBar:SetPointBase()", 1, true), "the call in /cl souris")
check(r:find("MainActionBar.isTainted (SomeAddon)", 1, true), "with the bars' values an addon wrote")
check(Said("the game blocked MainActionBar:SetPointBase() (blamed on ClaraComboPoints)") == 1 and Said("/cl souris") == 1,
  "a line in the chat: what to do")
M.Fire("ADDON_ACTION_BLOCKED", "ClaraComboPoints", "MultiBarBottomLeft:SetPoint()")
check(Said("Clara: the game blocked") == 1, "once a session")
S.inCombat = false
for _, e in ipairs(M.luaErrors or {}) do out("  error: " .. tostring(e):sub(1, 200)) end
check(#(M.luaErrors or {}) == 0, "no error")
out("")
out(fails .. " failure(s)")
