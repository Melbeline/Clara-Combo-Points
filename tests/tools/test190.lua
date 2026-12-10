-- Free for All at the group's forming, between Clara players (Modules/LootFFA): one look as the group forms (the
-- player alone before), once every member is known and the group has stayed as it is for a few seconds: only the
-- player's own characters and Clara players, and the player leads with Group Loot: Free for All. Then the loot method
-- is the player's for the rest of that group (the user: "l'addon doit respecter mon choix de butin, il change
-- uniquement le butin vers le FFA au premier groupage et me laisser décider après"; "l'addon repasse en FFA alors que
-- j'ai remis le butin de groupe, il y a tease starfall dans le groupe"): a player without Clara joining later changes
-- nothing, Group Loot set by hand is never turned back to Free for All, kept through a reload; only once out of any
-- group does a new group get its look. A group that forms with a player without Clara: left as the game set it, for
-- the rest of that group. A method the leader chose, not the leader, a change made before Clara looked: left as they
-- are. An invitation sent (the game makes the group, the player alone in it): nothing yet. Each Clara says "here" to
-- the group as it joins, and answers another's once. The unit menu's loot method line is the game's own again (a
-- left-click on it set Free for All, even when the player clicked it to pick another method).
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
check(method == 3 and Pending() == 0 and not F.decided, "ten seconds on: still Group Loot, no look kept going, nothing decided")

out("== the group forms with a player without Clara (Bob): never Free for All, for the rest of that group")
members = { "Bob" }
M.Fire("GROUP_ROSTER_UPDATE")
local everFFA = false
for _ = 1, 10 do clock = clock + 0.5; Run(); if method == 0 then everFFA = true end end
check(not everFFA and method == 3, "Bob joined: asked first; no answer: Group Loot, never Free for All on the way")
check(F.decided and Pending() == 0, "this group looked at: no look kept going")
members = { "Kim" }
M.Fire("GROUP_ROSTER_UPDATE"); Wait(8)
check(method == 3, "Bob gone, Kim (an own character) in: still Group Loot (the look was at the forming)")

out("== out of any group, then a group of the player's own character and a Clara player: Free for All, once")
S.group = nil; members = {}
M.Fire("GROUP_ROSTER_UPDATE")
check(not F.decided and ClaraComboPointsDB.lootDecided == nil, "ungrouped: the next group gets its look")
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
check(method == 0 and F.decided, "Kim (an own character) and Ana (Clara), the group as it is for a few seconds: Free for All")
local spoke = false
for _, m in ipairs(M.addonSent) do if m[1] == "ClaraLoot" and m[2]:match("^S") then spoke = true end end
check(not spoke, "no word sent about it (nothing left for the others' Clara to judge)")
local key = UnitGUID("player")
check(type(ClaraComboPointsDB.lootDecided) == "table" and ClaraComboPointsDB.lootDecided[key] == true, "kept for this character through a reload or relog")

out("== then the loot method is the player's: a player without Clara joins, Free for All kept")
members = { "Kim", "Ana", "Bob" }
M.Fire("GROUP_ROSTER_UPDATE")
local everGroup = false
for _ = 1, 20 do clock = clock + 0.5; Run(); if method ~= 0 then everGroup = true end end
check(not everGroup and method == 0, "Bob (no Clara) joined, ten seconds on: Free for All as it was (the player decides)")

out("== the player sets Group Loot by hand, Bob in the group (the user's Tease Starfall): never Free for All again")
Change(3)
everFFA = false
for _ = 1, 20 do clock = clock + 0.5; Run(); if method == 0 then everFFA = true end end
check(not everFFA and method == 3, "Group Loot kept, ten seconds on")
members = { "Kim", "Ana" }
M.Fire("GROUP_ROSTER_UPDATE")
for _ = 1, 20 do clock = clock + 0.5; Run(); if method == 0 then everFFA = true end end
check(not everFFA and method == 3, "Bob gone, only Kim and Ana left: still Group Loot")
PEOPLE.Zed = { "Zed", "Moss", "Player-1-00000ZED" }
members = { "Kim", "Ana", "Zed" }
M.Fire("GROUP_ROSTER_UPDATE"); Hear("Zed-Forever", "H")
for _ = 1, 20 do clock = clock + 0.5; Run(); if method == 0 then everFFA = true end end
check(not everFFA and method == 3, "a Clara player came: still Group Loot")
leader = false; M.Fire("PARTY_LEADER_CHANGED"); Wait(2)
leader = true; M.Fire("PARTY_LEADER_CHANGED"); Wait(6)
check(method == 3, "the lead given and taken back: still Group Loot")
Change(2) -- (the player: Master Looter)
Wait(6)
check(method == 2, "Master Looter by hand: kept")
Change(0); Wait(6)
check(method == 0, "Free for All by hand: kept")
Change(3); Wait(6)
check(method == 3, "Group Loot by hand again: kept")
check(ns:LootFFAReport():find("this group looked at true", 1, true) ~= nil, "/cl souris says it: " .. ns:LootFFAReport())

out("== out of any group, then a new group: its look again")
S.group = nil; members = {}; method = 3
M.Fire("GROUP_ROSTER_UPDATE")
check(not F.decided and ClaraComboPointsDB.lootDecided == nil, "ungrouped: forgotten")
S.group = "party"; members = { "Kim", "Ana" }
M.Fire("GROUP_ROSTER_UPDATE"); Run()
Change(4); Change(3) -- (the game setting the new group up, its first seconds: not a choice)
Hear("Ana-Forever", "H"); Wait(4)
check(method == 0 and F.decided, "Kim and Ana (the game's own changes as it sets it up): Free for All")

out("== an earlier Clara's word for a change by hand (lootManual): read as this group looked at")
S.group = nil; members = {}
M.Fire("GROUP_ROSTER_UPDATE")
method = 3
ClaraComboPointsDB.lootManual = { [key] = true }
S.group = "party"; members = { "Kim", "Ana" }
M.Fire("GROUP_ROSTER_UPDATE"); Hear("Ana-Forever", "H"); Wait(6)
check(method == 3 and F.decided, "Group Loot kept")
S.group = nil; members = {}
M.Fire("GROUP_ROSTER_UPDATE")
check(ClaraComboPointsDB.lootManual == nil and ClaraComboPointsDB.lootDecided == nil, "ungrouped: both forgotten")

out("== a method the leader chose at the forming: left as it is")
method = 2
S.group = "party"; members = { "Kim", "Ana" }
M.Fire("GROUP_ROSTER_UPDATE"); Hear("Ana-Forever", "H"); Wait(6)
check(method == 2 and F.decided, "Master Looter kept")
S.group = nil; members = {}
M.Fire("GROUP_ROSTER_UPDATE")

out("== not the leader at the forming: nothing, for the rest of that group")
method, leader = 3, false
S.group = "party"; members = { "Kim", "Ana" }
M.Fire("GROUP_ROSTER_UPDATE"); Hear("Ana-Forever", "H"); Wait(6)
check(method == 3 and F.decided, "Group Loot left to the leader")
leader = true; M.Fire("PARTY_LEADER_CHANGED"); Wait(6)
check(method == 3, "the lead given to the player later: still nothing")
S.group = nil; members = {}
M.Fire("GROUP_ROSTER_UPDATE")

out("== the loot method changed before Clara looked: left as it is")
method = 3
S.group = "party"; members = {}
M.Fire("GROUP_ROSTER_UPDATE"); Wait(6)
members = { "Kim", "Ana" }
M.Fire("GROUP_ROSTER_UPDATE"); Hear("Ana-Forever", "H")
for _ = 1, 4 do clock = clock + 0.5; Run() end
members = { "Kim", "Ana", "Zed" } -- (Zed joins: asked first, the group settling again)
M.Fire("GROUP_ROSTER_UPDATE")
for _ = 1, 7 do clock = clock + 0.5; Run() end
check(method == 3 and not F.decided, "Zed's answer awaited: Clara still waiting")
Change(1) -- (the player: Round Robin, before Clara looked)
Wait(3)
Hear("Zed-Forever", "H"); Wait(6)
check(method == 1 and F.decided, "Round Robin kept")
check(ns:LootFFAReport():find("changed before Clara looked", 1, true) ~= nil, "/cl souris says why")
S.group = nil; members = {}
M.Fire("GROUP_ROSTER_UPDATE")

out("== a reload in the same group: still the player's")
method = 3
S.group = "party"; members = { "Kim", "Ana" }
M.Fire("GROUP_ROSTER_UPDATE"); Hear("Ana-Forever", "H"); Wait(4)
check(method == 0 and F.decided, "a new group: Free for All")
Change(3); Wait(3) -- (the player: Group Loot)
local ns2 = {}
M.LoadAddon(ADDON_DIR, ns2)
M.Fire("ADDON_LOADED", "ClaraComboPoints")
local F2 = ns2.LootFFA
M.Fire("PLAYER_ENTERING_WORLD", false, true); Run()
check(F2 and F2.decided, "the new load reads it: this group looked at")
Wait(8)
check(method == 3, "Group Loot kept after the reload")

out("== the unit menu's loot method line: the game's own")
check(ns.IsLootMethodLine == nil, "no Free for All on a left-click on it any more")

out("")
out(fails .. " failure(s)")
