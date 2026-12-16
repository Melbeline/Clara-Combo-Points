-- The Windows script (Synchro/ClaraSync.ps1) gives an account that is not the player's (a friend's, played on this
-- computer, its folder "987654321#1": WoW1 for the launcher too) the auction house prices alone, and gives the player's
-- accounts that friend's prices alone. Taken at login: the prices kept, and nothing of that folder makes it one of the
-- player's (no account id, no name in the gold window, no key); the player's own folder (WANJ) still is.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

if not io.open(ADDON_DIR .. "/Modules/Prices/Prices.lua", "rb") then -- (the Light version: not built in)
  out("  ok   the Light version: no prices nor gold tracker"); out("0 failure(s)"); return
end

GetBuildInfo = function() return "1.60.1", "71427", "Dec 14 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false,
  leatrix = false, nodesight = false, wst = false, dynamiccam = false, dialogkey = false, xtolevel = false, minimapdrawer = false,
  classicui = false, tullarange = false, names = false, tooltipanchor = false, idtip = false, soloraidframe = false,
  enemycasts = false, lofplus = false } }
local now = 1800000000
time = function(t) if t then return 1577836800 end return now end
GetServerTime = function() return now end
local DAY = math.floor((now - 1577836800) / 86400)
function UnitNameUnmodified(u) if u == "player" then return "Lola", "Moon" end end
ClaraMoneyDB = { me = "acc1", accounts = { acc1 = { n = "ICKSTU", at = 1 } },
  chars = { ["Lola Moon-"] = { n = "Lola", s = "Moon", r = "", c = "ROGUE", l = 30, m = 100, a = "acc1", at = 100 } } }
ClaraSyncIncoming = {
  ["987654321#1"] = { ClaraPricesDB = { items = { ["Forever/4306"] = { m = 900, d = DAY - 1, a = 3, t = now - 86400 } } } },
  ["WANJ"] = {
    ClaraMoneyDB = { me = "acc2", accounts = {}, chars = { ["Frank Bold-"] = { n = "Frank", s = "Bold", r = "", c = "MAGE", l = 20, m = 5, a = "acc2", at = 300 } } },
    ClaraSyncDB = { key = "zzzzzzzzzzzzzzzz", mine = { ["Gus Gray-"] = true } },
  },
}

local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
for _ = 1, 20 do if ClaraSyncDB and ClaraSyncDB.gen then break end M.RunTimer() end
M.Fire("PLAYER_ENTERING_WORLD")
for _ = 1, 30 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end
local Pr, Sync, Gd = ns.Prices, ns.Sync, ns.Money

out("== the friend's folder: its prices alone")
check(Pr and Pr.db.items["Forever/4306"] and Pr.db.items["Forever/4306"].m == 900, "its price kept")
local owns = {}
for id in pairs(ClaraSyncDB.own or {}) do owns[#owns + 1] = id end
table.sort(owns)
check(#owns == 1 and owns[1] == "acc2", "the player's accounts: WANJ alone added (" .. table.concat(owns, ", ") .. ")")
local names = {}
for id, a in pairs(Gd.db.accounts) do names[#names + 1] = id .. "=" .. tostring(a.n) end
table.sort(names)
check(#names == 2 and Gd.db.accounts.acc1 and Gd.db.accounts.acc2 and Gd.db.accounts.acc2.n == "WANJ",
  "the gold window: ICKSTU and WANJ, no WoW1 (" .. table.concat(names, ", ") .. ")")
check(Sync.Trusted("Frank Bold-") and Sync.Trusted("Lola Moon-"), "the player's characters trusted")

out("")
out(fails .. " failure(s)")
