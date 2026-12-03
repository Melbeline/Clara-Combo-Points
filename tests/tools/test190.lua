-- Free for All between Clara players (Modules/LootFFA): the group's leader, a group of only the player's own
-- characters and players who have Clara: Free for All; a player without Clara joins (its few seconds to answer gone):
-- Group Loot again. Each Clara says "here" to the group as it joins, and answers another's once. A loot method the
-- leader chose (Master Looter) is never changed; not the leader: nothing done.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, classicui = false, tullarange = false, names = false,
  tooltipanchor = false, groupquests = false, friendsxp = false } }
GetNormalizedRealmName = function() return "Forever" end
local clock = 1000
GetTime = function() return clock end
local members, leader = {}, true
function GetNumGroupMembers() return #members + 1 end
function UnitIsGroupLeader(u) return u == "player" and leader end
-- the group's members by their whole names and GUIDs (WoW Forever: first name and surname)
local PEOPLE = { Kim = { "Kim", "Rose", "Player-1-00000K1M" }, Ana = { "Ana", "Belle", "Player-1-00000A7A" },
  Bob = { "Bob", "Stone", "Player-1-00000B0B" } }
local realExists, realName, realGUID, realIsPlayer = UnitExists, UnitName, UnitGUID, UnitIsPlayer
local function Member(u) local i = tonumber((u or ""):match("^party(%d)$")) return i, i and PEOPLE[members[i] or ""] end
function UnitExists(u) local i, p = Member(u) if i then return p ~= nil end return realExists(u) end
function UnitName(u) local i, p = Member(u) if i then return p and p[1] end return realName(u) end
function UnitNameUnmodified(u)
  local i, p = Member(u)
  if i then if p then return p[1], p[2] end return nil end
  if u == "player" then return "Lola", "Elle" end
  return realName(u)
end
function UnitGUID(u) local i, p = Member(u) if i then return p and p[3] end return realGUID(u) end
function UnitIsPlayer(u) local i, p = Member(u) if i then return p ~= nil end return realIsPlayer and realIsPlayer(u) end
function GetNumSubgroupMembers() return #members end
function GetUnitName(u) return UnitName(u) end
function IsInGroup(category) if category == 2 then return false end return S.group == "party" or S.group == "raid" end
local method = 3
Enum = Enum or {}
Enum.LootMethod = { Freeforall = 0, Roundrobin = 1, Masterlooter = 2, Group = 3, Needbeforegreed = 4, Personal = 5 }
C_PartyInfo = C_PartyInfo or {}
C_PartyInfo.GetLootMethod = function() return method end
C_PartyInfo.SetLootMethod = function(m) method = m end
-- this account's gold tracker: Lola's alt Kim
ClaraMoneyDB = { me = "acc1", accounts = { acc1 = { n = "ICKSTU", at = 1 } }, chars = {
  ["Kim Rose-Forever"] = { n = "Kim", s = "Rose", r = "Forever", c = "MAGE", l = 20, m = 1, a = "acc1", at = 1, g = "Player-1-00000K1M" } } }

local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
local F = ns.LootFFA
if not F then out("(no Free for All module in this version)"); out(""); out("0 failure(s)"); return end
local function Run() for _ = 1, 20 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end end
-- (a Clara's word says who sends it: its whole name and GUID; the game names the sender by its first name alone)
local function Hear(from, text)
  local p = PEOPLE[from:match("^([^%-]+)")]
  M.Fire("CHAT_MSG_ADDON", "ClaraLoot", (text or "H") .. "~" .. p[1] .. " " .. p[2] .. "~" .. p[3], "PARTY", from)
end

out("== a group of the player's own character and a Clara player: Free for All")
S.group = "party"
members = { "Kim", "Ana" }
M.addonSent = {}
M.Fire("GROUP_ROSTER_UPDATE")
Run()
local said = false
for _, m in ipairs(M.addonSent) do if m[1] == "ClaraLoot" and m[2]:match("^H~Lola Elle~") and m[3] == "PARTY" then said = true end end
check(said, "this Clara says it is here, to the group")
check(method == 3, "Ana not heard yet: Group Loot kept")
M.addonSent = {}
Hear("Ana-Forever", "H")
Run()
check(M.addonSent[1] and M.addonSent[1][2]:match("^C~Lola Elle~") ~= nil, "Ana's \"here\" answered once (saying who answers)")
check(method == 0, "Kim (an own character) and Ana (Clara): Free for All")

out("== a player without Clara joins: its few seconds, then Group Loot")
members = { "Kim", "Ana", "Bob" }
M.Fire("GROUP_ROSTER_UPDATE")
Run()
check(method == 0, "Bob just joined: his answer awaited")
M.Fire("CHAT_MSG_ADDON", "ClaraLoot", "H", "PARTY", "Bob-Forever") -- (a word saying no whole name: an older Clara's)
M.Fire("CHAT_MSG_ADDON", "ClaraLoot", "H~Bob Stone~Player-1-00000B0B", "PARTY", "Ana-Forever") -- (Ana saying she is Bob)
clock = clock + 5
F.Apply()
Run()
check(method == 3, "no answer from Bob (a word without his whole name, or another's saying it is his: no one's): Group Loot")

out("== he leaves: Free for All again")
members = { "Kim", "Ana" }
M.Fire("GROUP_ROSTER_UPDATE")
Run()
check(method == 0, "Free for All")

out("== a method the leader chose: never changed")
method = 2
members = { "Kim", "Ana", "Bob" }
M.Fire("GROUP_ROSTER_UPDATE"); clock = clock + 5; F.Apply(); Run()
check(method == 2, "Master Looter kept with Bob")
members = { "Kim", "Ana" }
M.Fire("GROUP_ROSTER_UPDATE"); Run()
check(method == 2, "Master Looter kept without him")

out("== not the leader: nothing")
method, leader = 3, false
M.Fire("GROUP_ROSTER_UPDATE"); Run()
check(method == 3, "Group Loot left as it is")
check(ns:LootFFAReport():find("Ana Belle", 1, true) ~= nil, "/cl souris: " .. ns:LootFFAReport())

out("")
out(fails .. " failure(s)")
