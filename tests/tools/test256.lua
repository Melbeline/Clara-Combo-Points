-- The bank window (Modules/BankView) with ClassicUI (the edition with it): one of its row's windows, as its quest log,
-- Era's bank's panel number (6): opening it closes none of the row's windows, and none closes it; laid out by
-- ClassicUI with them, side by side (no overlap); hand placement and the quest log's own rule left to ClassicUI.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
GetBuildInfo = function() return "1.60.1", "71427", "Dec 14 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false,
  leatrix = false, nodesight = false, wst = false, dynamiccam = false, dialogkey = false, xtolevel = false, minimapdrawer = false,
  tullarange = false, tooltipanchor = false, luna = false } }
GetNormalizedRealmName = function() return "Forever" end
local oldName = UnitName
function UnitName(u) if u == "player" then return "Clara" end return oldName(u) end
function UnitNameUnmodified(u) if u == "player" then return "Clara", "Moon" end end
ClaraCraftDB = { chars = {} }
StoreMicroButton = CreateFrame("Button", "StoreMicroButton", UIParent)
S.class = "MAGE"; S.locale = "enUS"
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD", true, false)
M.Settle()
local hasClassicUI = false
for _, m in ipairs(ns.QOL_MODULES or {}) do if m.key == "classicui" then hasClassicUI = true end end
if not (ns.BankViewToggle and hasClassicUI) then out("(not the edition with ClassicUI and the bank view)"); out(""); out("0 failure(s)"); return end
local function Drain() local n = 0 while M.timers and #M.timers > 0 and n < 300 do M.RunTimer() n = n + 1 end end
Drain()
check(ns:QolRuns("classicui"), "ClassicUI runs")
local cui = ns.ClassicUIPrivate
out("== the bank opened: one of ClassicUI's row's windows, Era's bank's number")
ns.BankViewToggle(); Drain()
local bank = ClaraBankFrame
check(bank and bank:IsShown(), "the bank shown")
check(bank and bank.fcuiPushable == 6, "its number 6 (" .. tostring(bank and bank.fcuiPushable) .. ")")
out("== ClassicUI's quest log opened: the bank stays, the two side by side")
cui.ShowQuestLog(); Drain()
local log = cui.QL and cui.QL.Frame and cui.QL.Frame()
check(log and log:IsShown(), "the quest log shown")
check(bank:IsShown(), "the bank still shown")
local bl, br, ll, lr = bank:GetLeft(), bank:GetRight(), log and log:GetLeft(), log and log:GetRight()
out("  (bank " .. tostring(bl) .. "-" .. tostring(br) .. ", log " .. tostring(ll) .. "-" .. tostring(lr) .. ")")
check(bl and br and ll and lr and (br <= ll + 1 or lr <= bl + 1), "no overlap")
out("== the quest log closed, opened again: the bank still there")
cui.HideQuestLog(); Drain()
check(bank:IsShown(), "the bank shown")
cui.ShowQuestLog(); Drain()
check(bank:IsShown() and log:IsShown(), "both shown")
out("== the bank closed: the quest log stays")
bank:Hide(); Drain()
check(log:IsShown(), "the quest log shown")
for _, e in ipairs(M.luaErrors or {}) do out("  error: " .. tostring(e):sub(1, 200)) end
check(#(M.luaErrors or {}) == 0, "no error")
check(#(M.blockedAll or {}) == 0, "nothing refused (" .. tostring(M.blockedAll and M.blockedAll[1]) .. ")")
out("")
out(fails .. " failure(s)")
