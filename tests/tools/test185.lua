-- An account removed from the gold tracker (not one of the player's: MAYAMAS, sharing the computer): a cross on its
-- column (another account's only), a confirmation; its characters forgotten everywhere, no longer one of the player's
-- accounts for the sync (its characters not trusted), nothing of it taken (its file brought by the Windows script, its
-- records from the other accounts, its messages), its column gone. Removed on another of the player's accounts: removed
-- here too. /cl sync restore brings it back.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, classicui = false, tullarange = false, names = false,
  tooltipanchor = false } }
local now = 5000
GetServerTime = function() return now end
time = function() return now end
-- this account (ICKSTU); WANJ and MAYAMAS brought by the script (both on this computer)
ClaraMoneyDB = { me = "acc1", accounts = { acc1 = { n = "ICKSTU", at = 1 }, acc2 = { n = "WANJ", at = 1 }, may1 = { n = "MAYAMAS", at = 1 } },
  chars = { ["Lola Moon-Forever"] = { n = "Lola", s = "Moon", r = "Forever", c = "ROGUE", l = 30, m = 100, a = "acc1", at = 100 },
    ["Maya Star-Forever"] = { n = "Maya", s = "Star", r = "Forever", c = "MAGE", l = 40, m = 999, a = "may1", at = 100 } } }
ClaraMailDB = { recipients = {}, own = { lola = true, maya = true, ["maya star"] = true } }
ClaraCraftDB = { chars = { ["Maya-Forever"] = { bags = { [106] = 7 }, bank = {}, mail = {}, at = 200, class = "MAGE", remote = true } } }
ClaraSyncDB = { key = "keykeykeykeykeyk", gen = 1, own = { acc2 = true, may1 = true }, ownChars = { ["Maya-Forever"] = true } }
ClaraSyncIncoming = {
  ["WANJ"] = { ClaraMoneyDB = { me = "acc2", accounts = {}, chars = { ["Frank-Forever"] = { n = "Frank", r = "Forever", c = "MAGE", l = 20, m = 5, a = "acc2", at = 300 } } },
    ClaraSyncDB = { key = "keykeykeykeykeyk", gen = 1, own = { acc1 = true, may1 = true } } },
  ["MAYAMAS"] = { ClaraMoneyDB = { me = "may1", accounts = {}, chars = { ["Maya Star-Forever"] = { n = "Maya", s = "Star", r = "Forever", c = "MAGE", l = 40, m = 999, a = "may1", at = 100 } } },
    ClaraSyncDB = { key = "keykeykeykeykeyk", gen = 1, own = { may1 = true } } },
}
local incomingAgain = ClaraSyncIncoming

local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
UnitNameUnmodified = function(u) if u == "player" then return "Lola", "Moon" end return UnitName(u) end
M.LoadAddon(ADDON_DIR, ns)
if not (ns.Sync and ns.Money and ns.Money.Drop) then out("(no sync or gold tracker in this version)"); out(""); out("0 failure(s)"); return end
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
for _ = 1, 20 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end
local Sync, G = ns.Sync, ns.Money

out("== before: MAYAMAS one of this computer's accounts")
check(Sync.OwnAccount("may1") and Sync.Trusted("Maya-Forever"), "its characters trusted")

out("== the gold window: a cross on another account's column")
G.Toggle(true)
-- (each column's box: its title button, its cross)
local function Cross(name)
  local boxes = {}
  for _, f in ipairs(M.frames) do
    if f._normalTex and tostring(f._normalTex):find("Pass%-Up") and f._parent then boxes[f._parent] = f end
  end
  for _, f in ipairs(M.frames) do
    if f.text and f.text.GetText and boxes[f._parent] and tostring(f.text:GetText()):find(name, 1, true) then return boxes[f._parent] end
  end
end
local mine, theirs = Cross("ICKSTU"), Cross("MAYAMAS")
check(mine and not mine:IsShown(), "this account's: none")
check(theirs and theirs:IsShown(), "MAYAMAS's: a cross")
theirs:GetScript("OnClick")(theirs)
check(M.popup and M.popup.which == "CLARA_MONEY_DROP" and tostring(M.popup.text):find("MAYAMAS", 1, true), "a confirmation, its name in it")
M.PopupClick(1)

out("== removed")
check(G.Dropped("may1") and ClaraMoneyDB.accounts.may1.x == 1, "marked removed (its name kept)")
check(G.db.chars["Maya Star-Forever"] == nil and G.db.gone["Maya Star-Forever"], "its characters forgotten (gone: on every account)")
local listed = false
for _, id in ipairs(G.Accounts()) do if id == "may1" then listed = true end end
check(not listed, "its column gone")
check(not Sync.OwnAccount("may1") and not Sync.Trusted("Maya-Forever") and not Sync.Trusted("Maya Star-Forever"),
  "no longer one of the player's accounts: its characters not trusted")
check(ClaraCraftDB.chars["Maya-Forever"] == nil, "its stock out of Reverse Engineering")
check(ClaraMailDB.own.maya == nil and ClaraMailDB.own["maya star"] == nil and ClaraMailDB.own.lola, "out of the mail module's own list")
check(G.Dropped("acc1") == false, "this account: never removed")
G.Drop("acc1")
check(not G.Dropped("acc1"), "(asked to: nothing done)")

out("== nothing of it taken any more")
Sync.Apply("g", "Maya Star-Forever", { n = "Maya", s = "Star", r = "Forever", c = "MAGE", l = 41, m = 5, a = "may1" }, now + 100)
check(G.db.chars["Maya Star-Forever"] == nil, "its record from another account's sync: left out")
ClaraSyncIncoming = incomingAgain
Sync.TakeIncoming()
check(G.db.chars["Maya Star-Forever"] == nil and not Sync.OwnAccount("may1") and not Sync.Trusted("Maya-Forever"),
  "its file brought by the script (and WANJ's list naming it): nothing taken, not one of the player's")
check(G.db.chars["Frank-Forever"] and Sync.OwnAccount("acc2"), "WANJ's: taken as before")

out("== removed on another of the player's accounts: removed here too")
G.db.accounts.zed1 = { n = "ZED", at = 1 }
G.db.chars["Zed-Forever"] = { n = "Zed", r = "Forever", c = "MAGE", l = 1, m = 1, a = "zed1", at = 1 }
Sync.Apply("n", "zed1", { n = "ZED", x = 1 }, now + 10)
check(G.Dropped("zed1") and G.db.chars["Zed-Forever"] == nil, "ZED removed, its character forgotten")
Sync.Apply("n", "acc1", { n = "ICKSTU", x = 1 }, now + 20)
check(not G.Dropped("acc1"), "this account removed elsewhere: never here")

out("== /cl sync restore")
SlashCmdList.CLARACOMBOPOINTS("sync restore")
check(not G.Dropped("may1") and not G.Dropped("zed1"), "the removed accounts back")

out("")
out(fails .. " failure(s)")
