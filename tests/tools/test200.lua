-- One character, one record (Modules/Money, Modules/Sync): each record keeps the character's GUID; two records of one
-- GUID are one character (renamed, or kept under another name), the newest kept, the other gone everywhere (its place in
-- the order kept). Two account ids holding one character are one WoW account (its Clara installed on another computer
-- made an id of its own): the smaller id kept by every side, the other said to be the same (shared), its characters,
-- its name, its order moved; this account's own id too when it is the larger. Never two accounts of this computer (two
-- folders: a character moved between them), nor an account removed. A record by the first name alone that an id of
-- another computer kept: this character's, cleaned as it logs in; never one of this computer's other accounts' (a twin).
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, classicui = false, tullarange = false, names = false, tooltipanchor = false } }
GetNormalizedRealmName = function() return "Forever" end
Constants = Constants or {}
Constants.CharacterNameSeparatorConsts = { CHARACTERNAME_SURNAME_SEPARATOR = " ", CHARACTERNAME_REALMNAME_SEPARATOR = "-" }
function UnitNameUnmodified(u) if u == "player" then return "Lola", "Moon" end end
local oldGUID = UnitGUID
function UnitGUID(u) if u == "player" then return "Player-5-0A1B2C3D" end return oldGUID(u) end
local money = 1000
function GetMoney() return money end
local now = 5000
time = function() return now end
ClaraMoneyDB = { me = "mmm1", accounts = { mmm1 = { n = "ICKSTU", at = 1 }, nnn2 = { n = "WANJ", at = 1 } },
  chars = {
    -- (this character, by its first name alone, kept by another computer's Clara: an id of its own)
    ["Lola-Forever"] = { n = "Lola", r = "Forever", c = "ROGUE", l = 10, m = 5, a = "zzz9", at = 300 },
    ["Frank Bold-Forever"] = { n = "Frank", s = "Bold", r = "Forever", c = "MAGE", l = 20, m = 5, a = "nnn2", g = "Player-5-00000F01", at = 300 },
  }, order = { zzz9 = { "Lola-Forever" } } }
ClaraSyncDB = { key = "keykeykeykeykeyk", gen = 1, own = { nnn2 = true } }
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
local function Drain() for _ = 1, 300 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end end
Drain()
local G, Sy = ns.Money, ns.Sync
if not (G and G.Dedupe) then out("(no GUID in this version)"); out(""); out("0 failure(s)"); return end
M.Fire("PLAYER_ENTERING_WORLD", true, false)
Drain()
local db = G.db

out("== this character, as it logs in")
local me = db.chars["Lola Moon-Forever"]
check(me and me.g == "Player-5-0A1B2C3D", "its GUID kept")
check(db.chars["Lola-Forever"] == nil, "its record by the first name alone, from another computer's id: gone")

out("== renamed: one record")
now = now + 100
db.chars["Lola Star-Forever"] = { n = "Lola", s = "Star", r = "Forever", c = "ROGUE", l = 12, m = 9, a = "mmm1", g = "Player-5-0A1B2C3D", at = now }
db.order.mmm1 = { "Frank Bold-Forever", "Lola Moon-Forever" }
G.Dedupe()
check(db.chars["Lola Star-Forever"] and db.chars["Lola Moon-Forever"] == nil, "the newest kept (Lola Star), the other gone")
check(db.gone["Lola Moon-Forever"] and db.gone["Lola Moon-Forever"] >= now, "gone everywhere (a removal newer than it)")
check(db.order.mmm1[2] == "Lola Star-Forever", "its place in the order kept")
db.chars["Lola Star-Forever"] = nil
M.Fire("PLAYER_MONEY"); Drain()
check(db.chars["Lola Moon-Forever"] and db.chars["Lola Moon-Forever"].m == 1000, "(back under its name as it plays)")

if not Sy then out("(no sync in this version: the rest is the sync's)"); out(""); out(fails .. " failure(s)"); return end

out("== the same account from another computer (an id of its own)")
now = now + 100
-- this character's record, as the other computer's Clara wrote it (its id for this account: zzz9)
check(Sy.Apply("g", "Lola Moon-Forever", { n = "Lola", s = "Moon", r = "Forever", c = "ROGUE", l = 30, m = 77, a = "zzz9", g = "Player-5-0A1B2C3D" }, now), "taken (newer)")
check(db.accounts.zzz9 and db.accounts.zzz9.l == "mmm1", "zzz9 said to be the same as mmm1 (the smaller)")
check(db.chars["Lola Moon-Forever"].a == "mmm1", "the record under mmm1")
local ids = table.concat(G.Accounts(), ",")
check(not ids:find("zzz9", 1, true), "one column for it: " .. ids)
-- another character only played there
Sy.Apply("g", "Mia Rose-Forever", { n = "Mia", s = "Rose", r = "Forever", c = "PRIEST", l = 5, m = 3, a = "zzz9", g = "Player-5-0000AAAA" }, now)
check(db.chars["Mia Rose-Forever"] and db.chars["Mia Rose-Forever"].a == "mmm1", "Mia, played only there: in ICKSTU's column")
check(Sy.OwnAccount("zzz9"), "zzz9: one of the player's")

out("== the other computer's id the smaller: this account takes it")
now = now + 100
Sy.Apply("g", "Lola Moon-Forever", { n = "Lola", s = "Moon", r = "Forever", c = "ROGUE", l = 30, m = 78, a = "aaa0", g = "Player-5-0A1B2C3D" }, now)
check(db.me == "aaa0" and db.accounts.mmm1 and db.accounts.mmm1.l == "aaa0", "this account's id now aaa0, mmm1 the same as it")
check(db.accounts.aaa0 and db.accounts.aaa0.n == "ICKSTU", "its name kept (ICKSTU)")
check(db.chars["Mia Rose-Forever"].a == "aaa0" and db.chars["Lola Moon-Forever"].a == "aaa0", "its characters under aaa0")
check(db.order.aaa0 ~= nil and db.order.mmm1 == nil, "its order too")
M.Fire("PLAYER_MONEY"); Drain()
check(db.chars["Lola Moon-Forever"].a == "aaa0", "written under aaa0 from now on")
ids = table.concat(G.Accounts(), ",")
check(ids == "aaa0,nnn2", "two columns: " .. ids)

out("== two accounts of this computer: never one")
now = now + 100
Sy.Apply("g", "Frank Bold-Forever", { n = "Frank", s = "Bold", r = "Forever", c = "MAGE", l = 21, m = 6, a = "aaa0", g = "Player-5-00000F01" }, now)
check(not (db.accounts.nnn2 and db.accounts.nnn2.l), "WANJ never made one with ICKSTU (a character moved between them)")

out("== said by another account: the same here")
now = now + 100
db.chars["Ned Old-Forever"] = { n = "Ned", s = "Old", r = "Forever", c = "MAGE", l = 2, m = 1, a = "qqq7", at = 10 }
Sy.Apply("n", "qqq7", { n = "WANJ", l = "nnn2" }, now)
check(db.chars["Ned Old-Forever"].a == "nnn2", "an id said to be the same as WANJ's elsewhere: its characters in WANJ's column")
check(Sy.Digests().n ~= nil, "shared with the player's other accounts")

out("")
out(fails .. " failure(s)")
