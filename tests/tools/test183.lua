-- Two characters of one first name on a realm (WoW Forever: Lia Moon, Lia Love): the gold tracker keyed them by the
-- first name alone ("Lia-Forever"), so the second to log in took the first's record, profession cooldowns too (the
-- Professions tooltip showed Lia Love, level 5, with Lia Moon's Mooncloth). Now each keyed by its whole name; the old
-- record moved under its own whole name; Lia Moon's login reads her cooldowns and takes the copies out of Lia Love's
-- (the same ready time); Lia Love's own login keeps only what she can have. The sync still knows the first names.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false,
  leatrix = false, nodesight = false, wst = false, dynamiccam = false, dialogkey = false, xtolevel = false, minimapdrawer = false,
  classicui = false, tullarange = false, tooltipanchor = false } }
local now = 1800000000
time = function() return now end
M.now = 1000
GetNormalizedRealmName = function() return "Forever" end
local READY = now + 2 * 86400 + 600 -- (Lia Moon's Mooncloth: ready in two days)
-- this account (ICKSTU): Lia Love (WoW1, level 5) logged in after Lia Moon and took her record, her Mooncloth in it
ClaraMoneyDB = { me = "acc1", accounts = { acc1 = { n = "ICKSTU", at = 1 }, acc3 = { n = "WoW1", at = 1 } },
  chars = {
    ["Lia-Forever"] = { n = "Lia", s = "Love", r = "Forever", c = "MAGE", l = 5, m = 3, a = "acc3", at = 500,
      t = { s18560 = { e = READY } } },
    ["Bob-Forever"] = { n = "Bob", r = "Forever", c = "WARRIOR", l = 20, m = 5, a = "acc1", at = 100 },
  },
  order = { acc3 = { "Lia-Forever" } } }

local names = { [18560] = "Mooncloth" }
local spellCd = { [18560] = { M.now - (4 * 86400 - (READY - now)), 4 * 86400 } } -- (her cooldown, as the game tells it)
C_Spell.GetSpellName = function(id) return names[id] end
C_Spell.GetSpellCooldown = function(id) local c = spellCd[id] or { 0, 0 } return { startTime = c[1], duration = c[2] } end
S.knownSpells = { [18560] = true }
C_Item.GetItemCount = function() return 0 end
ProfessionMicroButton = { HookScript = function() end, EvaluateTooltipVisibility = function() end }

local ns = {}
S.class = "PRIEST"; S.locale = "enUS"; S.name = "Lia"
local oldName = UnitName
function UnitName(u) if u == "player" then return "Lia" end return oldName(u) end
UnitNameUnmodified = function(u) if u == "player" then return "Lia", "Moon" end return UnitName(u) end
function UnitClass(u) return "Priest", "PRIEST" end
UnitLevel = function() return 41 end
M.LoadAddon(ADDON_DIR, ns)
local G = ns.Money
if not (ns.ProfCD and G) then out("(no profession cooldowns or gold tracker in this version)"); out(""); out("0 failure(s)"); return end
local touched = {}
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
G.Touched = function(kind, key) touched[#touched + 1] = kind .. ":" .. key end
M.Fire("PLAYER_ENTERING_WORLD", true, false)
for _ = 1, 60 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end

out("== the old record: under its own whole name")
local love = G.db.chars["Lia Love-Forever"]
check(G.db.chars["Lia-Forever"] == nil and love and love.a == "acc3" and love.l == 5, "Lia Love's record: \"Lia Love-Forever\"")
check(G.db.order.acc3 and G.db.order.acc3[1] == "Lia Love-Forever", "its place in its account's order kept")

out("== Lia Moon logs in: her own record, her cooldown read from the game")
local moon = G.db.chars["Lia Moon-Forever"]
check(moon and moon.a == "acc1" and moon.c == "PRIEST" and moon.l == 41, "\"Lia Moon-Forever\": this account's, level 41")
check(moon and moon.t and moon.t.s18560 and math.abs(moon.t.s18560.e - READY) <= 1, "her Mooncloth: hers")
check(love.t == nil or love.t.s18560 == nil, "the copy out of Lia Love's record (the same ready time)")
check(love.at > 500, "Lia Love's record newer: sent so to the other accounts")
check(G.KeyFor("Lia", "Moon", "Forever") == "Lia Moon-Forever" and G.KeyFor("Bob", nil, "Forever") == "Bob-Forever",
  "the key: the whole name and the realm (the first name alone without a surname)")

out("== a first name alone, as the game names a sender")
check(G.ByPlain("Bob-Forever") == G.db.chars["Bob-Forever"], "Bob: his record")
check(G.ByPlain("Lia-Forever") == nil, "Lia: two of them, none told")
check(G.ByPlain("Lia-Forever", true) == moon, "Lia, this account's: Lia Moon")
if ns.AltFriends and ns.AltFriends.MoneyRec then
  check(ns.AltFriends.MoneyRec(G.db.chars, "Lia Moon") == moon and ns.AltFriends.MoneyRec(G.db.chars, "Lia Love") == love,
    "the friends list: each by her whole name")
  check(ns.AltFriends.MoneyRec(G.db.chars, "Bob") == G.db.chars["Bob-Forever"], "a first name alone: the one so named")
end
if ns.Sync and ns.Sync.Trusted then
  check(ns.Sync.Trusted("Lia-Forever"), "the sync: a sender \"Lia\" is one of the player's (Lia Moon, this account's)")
end

out("== a record kept by the first name alone, before surnames: moved at the character's login")
ClaraMoneyDB = { me = "acc1", accounts = { acc1 = { n = "ICKSTU", at = 1 } },
  chars = { ["Lia-Forever"] = { n = "Lia", r = "Forever", c = "PRIEST", l = 40, m = 7, a = "acc1", at = 50,
    t = { s18560 = { e = READY } } } } }
G.db = G.Clean(ClaraMoneyDB)
touched = {}
G.Record()
local whole = G.db.chars["Lia Moon-Forever"]
check(G.db.chars["Lia-Forever"] == nil and G.db.gone["Lia-Forever"] ~= nil, "the old key: gone (for the other accounts)")
check(whole and whole.s == "Moon" and whole.l == 41 and whole.t and whole.t.s18560, "under her whole name, her cooldowns kept")

out("== another account's character of that first name (no surname kept): left alone")
G.db = G.Clean({ me = "acc1", accounts = {}, chars = { ["Lia-Forever"] = { n = "Lia", r = "Forever", c = "MAGE", l = 5, m = 1,
  a = "acc3", at = 50 } } })
G.Record()
check(G.db.chars["Lia-Forever"] and G.db.chars["Lia-Forever"].a == "acc3" and G.db.chars["Lia Moon-Forever"],
  "the other's kept, this one's made apart")

out("")
out(fails .. " failure(s)")
