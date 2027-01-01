-- Another account's file with many auction house prices (Modules/Sync, Modules/Prices), taken at login: merged a few
-- thousand at a time, one frame each (all at once, the game stopped Clara's login: "script ran too long", BugSack)
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
if not io.open(ADDON_DIR .. "/Modules/Prices/Prices.lua", "rb") then -- (the Light version: not built in)
  out("  ok   the Light version: not in it"); out("0 failure(s)"); return
end

ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false,
  leatrix = false, nodesight = false, wst = false, dynamiccam = false, dialogkey = false, xtolevel = false, minimapdrawer = false,
  mail = false, classicui = false, tullarange = false, names = false, tooltipanchor = false, idtip = false, soloraidframe = false,
  enemycasts = false, reverseengineering = false, money = false, lofplus = false } }
local now = 1800000000
time = function(t) if t then return 1577836800 end return now end
local DAY = math.floor((now - 1577836800) / 86400)
local N = 5000
local items = {}
for i = 1, N do items["Forever/" .. (10000 + i)] = { m = i, d = DAY, t = now - 60 } end
items["Forever/9999"] = { m = 1, d = DAY - 40, t = now - 40 * 86400 } -- (older than 30 days: dropped)
ClaraSyncIncoming = { ["WANJ"] = { ClaraPricesDB = { items = items },
  ClaraSyncDB = { key = "0000aaaa0000aaaa", mine = { ["Frank Bold-"] = true } } } }

local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
local Pr, Sync = ns.Prices, ns.Sync
for _ = 1, 300 do if ClaraSyncDB then break end M.RunTimer() end -- (the sync starts a frame after login)
local function Count()
  local n = 0
  for key in pairs(Pr.db.items) do if key:find("^Forever/1%d%d%d%d$") then n = n + 1 end end
  return n
end
local step = Sync and Sync.PRICES_STEP
out("== the file taken at login")
check(Pr and Sync and step and step < N, "a step smaller than the file (" .. tostring(step) .. ")")
check(Count() > 0 and Count() <= step, "the login itself: one step taken (" .. Count() .. " merged), the rest left for the next frames")
local frames = 0
for _ = 1, 100 do
  if Count() == N or not (M.timers and #M.timers > 0) then break end
  M.RunTimer(); frames = frames + 1
end
check(Count() == N and frames >= 2, "the next frames: all of them (" .. frames .. " more)")
check(Pr.db.items["Forever/10001"].m == 1 and Pr.db.items["Forever/" .. (10000 + N)].m == N, "each its price")
check(Pr.db.items["Forever/9999"] == nil, "older than 30 days: dropped")

out("== a newer price here: kept")
Pr.db.items["Forever/10002"] = { m = 777, d = DAY, t = now }
ClaraSyncIncoming = { ["WANJ"] = { ClaraPricesDB = { items = { ["Forever/10002"] = { m = 2, d = DAY, t = now - 60 } } },
  ClaraSyncDB = { key = "0000aaaa0000aaaa", mine = { ["Frank Bold-"] = true } } } }
Sync.TakeIncoming()
for _ = 1, 10 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end
check(Pr.db.items["Forever/10002"].m == 777, "the file's older one left")

out(fails .. " failure(s)")
