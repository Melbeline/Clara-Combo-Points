-- Free for All between Clara players (Modules/LootFFA): the group's leader, a group of only the player's own
-- characters and players who have Clara: Free for All, only once each member is known and the group has stayed as it
-- is for a few seconds. An invitation sent (the game makes the group, the player alone in it): nothing (the user's
-- screen: "You have invited Hope Lazarus", "Looting set to Free for All", then "Hope Lazarus joins the party" and Group
-- Loot again). A player not known yet joins while Free for All is on: it stays on while they are asked (no run to the
-- loot for a Clara player); no answer in their few seconds: Group Loot. Each Clara says "here" to the group as it joins, and answers another's once. A loot method the leader
-- chose (Master Looter) is never changed; not the leader: nothing done. A loot method changed by hand after that (the
-- user: "si je décide de changer manuellement les règles de butin après que l'addon ait auto pass en ffa, cela doit
-- respecter mon changement"): Clara changes it no more in this group, whoever comes or goes, kept through a reload;
-- only once out of any group, a new group is Clara's again. Another Clara's change (its word heard): not by hand.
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
function GetNumGroupMembers() if S.group == nil then return 0 end return #members + 1 end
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
C_PartyInfo = C_PartyInfo or {}
C_PartyInfo.GetLootMethod = function() return method end
-- (the game tells the group each change: PARTY_LOOT_METHOD_CHANGED)
local function Change(m) method = m; M.Fire("PARTY_LOOT_METHOD_CHANGED") end
C_PartyInfo.SetLootMethod = function(m) Change(m) end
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
-- (seconds pass: the timers due run)
local function Wait(sec) for _ = 1, sec do clock = clock + 1; Run() end end
local function Pending() return M.timers and #M.timers or 0 end
-- (a Clara's word says who sends it: its whole name and GUID; the game names the sender by its first name alone)
local function Hear(from, text)
  local p = PEOPLE[from:match("^([^%-]+)")]
  M.Fire("CHAT_MSG_ADDON", "ClaraLoot", (text or "H") .. "~" .. p[1] .. " " .. p[2] .. "~" .. p[3], "PARTY", from)
end

out("== an invitation sent: the game makes the group, the player alone in it: nothing changed, nothing waited on")
S.group = "party"
members = {}
M.addonSent = {}
M.Fire("GROUP_ROSTER_UPDATE")
Run()
check(method == 3, "the player alone in the group (the invitation not accepted yet): Group Loot kept")
Wait(10)
check(method == 3 and Pending() == 0, "ten seconds on: still Group Loot, no look kept going")

out("== the invited player joins, Clara not heard from them (the screen: Hope Lazarus): never Free for All")
members = { "Bob" }
M.Fire("GROUP_ROSTER_UPDATE")
local everFFA = false
for _ = 1, 10 do clock = clock + 0.5; Run(); if method == 0 then everFFA = true end end
check(not everFFA and method == 3, "Bob joined: asked first; no answer: Group Loot, never Free for All on the way")
check(Pending() == 0, "his few seconds gone: no look kept going")

out("== a group of the player's own character and a Clara player: Free for All, once known and settled")
S.group = nil; members = {}
M.Fire("GROUP_ROSTER_UPDATE")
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
check(method == 3, "Kim (an own character) and Ana (Clara) known, the group just made: not yet")
Wait(3)
check(method == 0, "Kim (an own character) and Ana (Clara), the group as it is for a few seconds: Free for All")

out("== a player not known yet joins while Free for All is on: kept while he is asked; without Clara, Group Loot")
members = { "Kim", "Ana", "Bob" }
M.Fire("GROUP_ROSTER_UPDATE")
Run()
check(method == 0, "Bob just joined, his answer awaited: Free for All kept meanwhile")
clock = clock + 2; Run()
check(method == 0, "two seconds on, still asked: Free for All kept")
M.Fire("CHAT_MSG_ADDON", "ClaraLoot", "H", "PARTY", "Bob-Forever") -- (a word saying no whole name: an older Clara's)
M.Fire("CHAT_MSG_ADDON", "ClaraLoot", "H~Bob Stone~Player-1-00000B0B", "PARTY", "Ana-Forever") -- (Ana saying she is Bob)
clock = clock + 5
F.Apply()
Run()
check(method == 3, "no answer from Bob (a word without his whole name, or another's saying it is his: no one's): Group Loot")

out("== he leaves: Free for All again, once the group has settled")
members = { "Kim", "Ana" }
M.Fire("GROUP_ROSTER_UPDATE")
Run()
check(method == 3, "he just left: not yet")
Wait(3)
check(method == 0, "Free for All")

out("== a Clara player joins while Free for All is on: never Group Loot on the way")
PEOPLE.Zed = { "Zed", "Moss", "Player-1-00000ZED" }
members = { "Kim", "Ana", "Zed" }
M.Fire("GROUP_ROSTER_UPDATE")
local everGroup = false
for _ = 1, 3 do clock = clock + 0.5; Run(); if method ~= 0 then everGroup = true end end
Hear("Zed-Forever", "H")
for _ = 1, 10 do clock = clock + 0.5; Run(); if method ~= 0 then everGroup = true end end
check(not everGroup and method == 0, "Zed asked, then heard (Clara): Free for All all along")
check(not ns:LootFFAReport():find("Zed Moss has no Clara", 1, true), "nothing said against Zed")
members = { "Kim", "Ana" }
M.Fire("GROUP_ROSTER_UPDATE"); Wait(3)
check(method == 0, "Zed left: Free for All kept")

out("== the player's own character joins: known at once, Free for All kept")
members = { "Kim" }
M.Fire("GROUP_ROSTER_UPDATE"); Wait(3)
check(method == 0, "Ana left")
members = {}
M.Fire("GROUP_ROSTER_UPDATE"); Wait(3)
check(method == 0, "the player alone again (still a group): left as it is")
members = { "Kim" }
M.Fire("GROUP_ROSTER_UPDATE"); Run()
check(method == 0, "Kim back (an own character, known at once): Free for All kept")

out("== a method the leader chose: never changed")
method = 2
members = { "Kim", "Ana", "Bob" }
M.Fire("GROUP_ROSTER_UPDATE"); Wait(5)
check(method == 2, "Master Looter kept with Bob")
members = { "Kim", "Ana" }
M.Fire("GROUP_ROSTER_UPDATE"); Wait(5)
check(method == 2, "Master Looter kept without him")

out("== not the leader: nothing")
method, leader = 3, false
M.Fire("GROUP_ROSTER_UPDATE"); Wait(5)
check(method == 3, "Group Loot left as it is")
Hear("Ana-Forever", "C"); Run() -- (Ana, back in the group, heard again)
check(method == 3, "a Clara heard, not the leader: still nothing")
check(ns:LootFFAReport():find("Ana Belle", 1, true) ~= nil and ns:LootFFAReport():find("Bob Stone has no Clara", 1, true) ~= nil,
  "/cl souris: who was heard, what was done and why: " .. ns:LootFFAReport())

out("== Free for All set by Clara, then changed by hand: left as the player chose until a new group")
S.group = nil; members = {}; leader = true; method = 3
M.Fire("GROUP_ROSTER_UPDATE")
check(not F.manual, "out of any group: nothing changed by hand")
S.group = "party"; members = { "Kim", "Ana" }
M.Fire("GROUP_ROSTER_UPDATE"); Run()
Change(4); Change(3) -- (the game setting the new group up: not by hand)
Hear("Ana-Forever", "H"); Wait(4)
check(method == 0 and F.set and not F.manual, "a new group, Kim and Ana (the game's own changes as it sets it up): Free for All by Clara")
local told = false
for _, m in ipairs(M.addonSent) do if m[1] == "ClaraLoot" and m[2]:match("^S0~Lola Elle~") then told = true end end
check(told, "Clara told the group it set it (an unseen word)")
Wait(3)
check(not F.manual, "Clara's own change: not by hand")
Change(3) -- (the player: Group Loot, through the game's menu)
Wait(3)
check(F.manual and method == 3, "changed by hand to Group Loot: kept")
Wait(10)
check(method == 3, "ten seconds on: still Group Loot")
members = { "Kim", "Ana", "Zed" }
M.Fire("GROUP_ROSTER_UPDATE"); Hear("Zed-Forever", "H"); Wait(6)
members = { "Kim", "Ana" }
M.Fire("GROUP_ROSTER_UPDATE"); Wait(6)
check(method == 3, "a Clara player came and left: still Group Loot")
local key = UnitGUID("player")
check(type(ClaraComboPointsDB.lootManual) == "table" and ClaraComboPointsDB.lootManual[key] == true, "kept for this character through a reload or relog")
Change(0) -- (the player again: Free for All)
members = { "Kim", "Ana", "Bob" }
M.Fire("GROUP_ROSTER_UPDATE"); Wait(8)
check(method == 0, "Free for All by hand, Bob without Clara joins: Free for All kept (the player's choice)")
check(ns:LootFFAReport():find("changed by hand true", 1, true) ~= nil, "/cl souris says it")

out("== out of any group, then a new group: Clara's again")
S.group = nil; members = {}; method = 3
M.Fire("GROUP_ROSTER_UPDATE")
check(not F.manual and ClaraComboPointsDB.lootManual == nil, "ungrouped: the change by hand forgotten")
S.group = "party"; members = { "Kim", "Ana" }
M.Fire("GROUP_ROSTER_UPDATE"); Run()
Hear("Ana-Forever", "H"); Wait(4)
check(method == 0 and not F.manual, "the new group: Free for All by Clara again")

out("== another Clara (the leader) changes it: not by hand")
leader = false
Hear("Ana-Forever", "S3"); Change(3); Wait(3)
check(not F.manual, "her word first, then the change: hers")
Change(0); Hear("Ana-Forever", "S0"); Wait(3)
check(not F.manual, "the change first, her word a moment after: hers")
Change(3); Wait(3)
check(F.manual, "a change no Clara spoke of: by hand")
leader = true
members = { "Kim", "Ana" }
M.Fire("GROUP_ROSTER_UPDATE"); Wait(6)
check(method == 3, "the lead back: the change by hand kept")
S.group = nil; members = {}
M.Fire("GROUP_ROSTER_UPDATE")

out("")
out(fails .. " failure(s)")
