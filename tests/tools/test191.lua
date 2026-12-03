-- What the game tells of a player, from every source, the newest kept (PlayerInfo.lua): /who's line in the chat (a
-- shift-click on a name: "[Tease Starfall]: Level 46 Night Elf Priest <Taunt> - Darnassus"), the /who window, a
-- Battle.net friend in game, the character friends, the guild, the units seen. The chat's recent lines of that player
-- get the new level at once ("To [45] [Tease Starfall]" becomes [46]); the friends list's classic characters take the
-- newest level, zone and guild. A player by its GUID and whole name ("First Surname-Realm"): never by a first name
-- alone (a source giving only that, without a GUID, tells nothing kept).
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, classicui = false, tullarange = false, names = false,
  tooltipanchor = false, mail = false, reverseengineering = false } }
WHO_LIST_FORMAT = "|Hplayer:%s|h[%s]|h: Level %d %s %s - %s"
WHO_LIST_GUILD_FORMAT = "|Hplayer:%s|h[%s]|h: Level %d %s %s <%s> - %s"
LOCALIZED_CLASS_NAMES_MALE = { PRIEST = "Priest", HUNTER = "Hunter", WARRIOR = "Warrior", DRUID = "Druid" }
LOCALIZED_CLASS_NAMES_FEMALE = { PRIEST = "Priest", HUNTER = "Hunter", WARRIOR = "Warrior", DRUID = "Druid" }
local now = 1800000000
time = function() return now end
local bn = {}
BNGetNumFriends = function() return #bn end
C_BattleNet = C_BattleNet or {}
C_BattleNet.GetFriendAccountInfo = function(i) return bn[i] end
BNET_CLIENT_WOW = "WoW"
Constants = Constants or {}
Constants.CharacterNameSeparatorConsts = { CHARACTERNAME_SURNAME_SEPARATOR = " " }
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
local P = ns.PlayerInfo
if not P then out("(no player info in this version)"); out(""); out("0 failure(s)"); return end

out("== /who's line in the chat (a shift-click on the name)")
local LINE = "|Hplayer:Tease-Forever|h[Tease Starfall]|h: Level 46 Night Elf Priest <Taunt> - Darnassus"
local link, facts = P.ParseWho(LINE)
check(link == "Tease-Forever" and facts.level == 46 and facts.class == "PRIEST" and facts.race == "Night Elf"
  and facts.guild == "Taunt" and facts.zone == "Darnassus", "read: level 46, Night Elf, Priest, <Taunt>, Darnassus")
local _, f2 = P.ParseWho("|Hplayer:Bob-Forever|h[Bob]|h: Level 12 Dwarf Warrior - Dun Morogh")
check(f2 and f2.level == 12 and f2.class == "WARRIOR" and f2.race == "Dwarf" and f2.noGuild and f2.zone == "Dun Morogh", "without a guild")
check(P.ParseWho("|Hplayer:Bob-Forever|h[Bob]|h has come online.") == nil, "another line with a player: not /who's")

out("== the chat: a line printed with the level known then, rewritten when /who tells the new one")
P.Put("Tease", { level = 45 }, "unit")
check(P.Get("Tease") == nil and P.count == 0, "a first name alone, no GUID: nothing kept")
P.Put("Tease Starfall-Forever", { level = 45 }, "unit", "Player-1-0009")
check(P.Get("Tease-Forever", "Player-1-0009") and P.Get("Tease Starfall").level == 45, "by her whole name and GUID")
local entry
local win = { GetFont = function() return "font", 14 end, dirty = 0 }
function win:MarkDisplayDirty() self.dirty = self.dirty + 1 end
win.historyBuffer = { GetEntryAtIndex = function(_, i) return i == 1 and entry or nil end }
local args = { "!", "Tease-Forever", "", "", "", "", 0, 0, "", 0, 12, "Player-1-0009" }
local RAW = "[21:07:05] To |Hplayer:Tease-Forever:12:WHISPER:TEASE-FOREVER|h[Tease Starfall]|h: !"
entry = { message = RAW, extraData = { 1, 2, 3, "CHAT_MSG_WHISPER_INFORM", args } }
ns.ChatLookAfter(win, RAW, 1, 1, 1, 1, 2, 3, "CHAT_MSG_WHISPER_INFORM", args)
check(entry.message:find("[45]", 1, true) ~= nil, "printed with [45] (known then)")
M.Fire("CHAT_MSG_SYSTEM", LINE)
check(entry.message:find("[46]", 1, true) ~= nil and not entry.message:find("[45]", 1, true) and win.dirty >= 2,
  "/who's answer: the same line now [46]")
check(P.Get("Tease Starfall").guild == "Taunt" and P.Get(nil, "Player-1-0009").zone == "Darnassus", "its guild and zone kept, one record")
check(P.Get("tease") == nil, "never by her first name alone")

out("== the friends list's classic characters")
local AF = ns.AltFriends
AF.Add("Tease Starfall")
local list = ClaraComboPointsDB.altFriends or {}
AF.Online = function() return true end
local f = AF.Facts("Tease Starfall")
check(f.level == 46 and f.zone == "Darnassus" and f.guild == "Taunt" and f.class == "PRIEST", "level 46, Darnassus, <Taunt>")
out("== a Battle.net friend playing it: its level and zone at once")
now = now + 60
bn[1] = { gameAccountInfo = { isOnline = true, clientProgram = "WoW", characterName = "Tease Starfall", characterLevel = 47, playerGuid = "Player-1-0009",
  areaName = "Stranglethorn Vale", className = "Priest", raceName = "Night Elf" } }
M.Fire("BN_FRIEND_INFO_CHANGED", 1)
f = AF.Facts("Tease Starfall")
check(f.level == 47 and f.zone == "Stranglethorn Vale", "level 47, Stranglethorn Vale")
check(entry.message:find("[47]", 1, true) ~= nil, "the chat's line too: [47]")

out("== the guild roster, the character friends")
GetNumGuildMembers = function() return 2 end
GetGuildRosterInfo = function(i)
  if i == 1 then return "Ana Rose-Forever", "Member", 1, 33, "Druid", "Ashenvale", "", "", true, 0, "DRUID", 0, 0, false, false, 0, "Player-1-0021" end
  if i == 2 then return "Bea-Forever", "Member", 1, 20, "Druid", "Ashenvale", "", "", true, 0, "DRUID" end
end
GetGuildInfo = function() return "Les Fleurs" end
M.Fire("GUILD_ROSTER_UPDATE")
for _ = 1, 80 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end
local ana = P.Get("Ana Rose")
check(P.Get(nil, "Player-1-0021") == ana and P.Get("Bea") == nil, "the guild member by her GUID; one by her first name alone, no GUID: nothing")
check(ana and ana.level == 33 and ana.class == "DRUID" and ana.zone == "Ashenvale" and ana.guild == "Les Fleurs", "a guild member: 33, Druid, Ashenvale")
C_FriendList = C_FriendList or {}
C_FriendList.GetNumFriends = function() return 1 end
GetPlayerInfoByGUID = function(guid) if guid == "Player-1-0031" then return "Hunter", "HUNTER", "Human", "Human", 2, "Kim Lee", "" end end
C_FriendList.GetFriendInfoByIndex = function(i) if i == 1 then return { connected = true, name = "Kim", level = 20, className = "Hunter", area = "Duskwood", guid = "Player-1-0031" } end end
M.Fire("FRIENDLIST_UPDATE")
local kim = P.Get("Kim Lee")
check(kim and kim.level == 20 and kim.class == "HUNTER" and kim.zone == "Duskwood", "a character friend online: 20, Hunter, Duskwood")
check(ns:PlayerInfoReport():find("Tease Starfall-Forever 47 bnet", 1, true) ~= nil, "/cl souris: " .. ns:PlayerInfoReport())

out("")
out(fails .. " failure(s)")
