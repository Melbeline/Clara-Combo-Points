-- ClassicFriendsList (standalone): characters by their whole name, first name and surname, and their GUID, never a
-- first name alone (as Clara's Identity.lua). Its words say who sends them ("?~Mia Sun~Player-..."), as Clara's: a
-- word saying no whole name (an older version's), or one not its sender's, is no one's; a first name alone is not
-- added; one heard in the chat by its GUID; another GUID under a known name: another character. A /who of a character
-- of the list (Shift+click on its name) settles it at once: "0 players total" says it offline ("... has gone
-- offline"), its line or the Who list says it online; never a first name alone, a filter, a late answer.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
-- (WoW Forever tells this character's world, PvE here: the list is that world's, ClassicFriendsListDB.friendsBy.PvE.list)
local function Here() local d = ClassicFriendsListDB; local b = type(d) == "table" and type(d.friendsBy) == "table" and d.friendsBy.PvE; return type(b) == "table" and b.list or {} end
local function SetHere(t) ClassicFriendsListDB.friendsBy = ClassicFriendsListDB.friendsBy or {}; ClassicFriendsListDB.friendsBy.PvE = { list = t } end

RegionalUniqueNamesEnabled = function() return true end -- (names with surnames, as on WoW Forever)
local realName = UnitName
function UnitNameUnmodified(u) if u == "player" then return "Mia", "Sun" end return realName(u) end
ERR_CHAT_PLAYER_NOT_FOUND_S = "No player named '%s' is currently playing."
ERR_FRIEND_ONLINE_SS = "|Hplayer:%s|h[%s]|h has come online."
ERR_FRIEND_OFFLINE_S = "%s has gone offline."
WHO_NUM_RESULTS = "%d |4player:players; total"
ChatFrameUtil = ChatFrameUtil or {}
ChatFrameUtil.AddMessageEventFilter = function() end
FriendsFrame = CreateFrame("Frame", "FriendsFrame", UIParent)
FriendsFrame:Hide()
GetNetStats = function() return 0, 0, 50, 50 end
local whoList = {}
C_FriendList = C_FriendList or {}
C_FriendList.SendWho = function() end
C_FriendList.GetNumWhoResults = function() return #whoList, #whoList end
C_FriendList.GetWhoInfo = function(i) return whoList[i] end
local infoByGUID = {}
function GetPlayerInfoByGUID(g) local x = infoByGUID[g] if x then return "Mage", "MAGE", "Human", "Human", 3, x end end

M.now = 1000
local ns = {}
S.class = "PRIEST"; S.locale = "enUS"
C_AddOns = C_AddOns or {}
C_AddOns.IsAddOnLoaded = function() return false end
M.LoadAddonAs(ADDON_DIR, "ClassicFriendsList.toc", "ClassicFriendsList", ns)
M.Fire("ADDON_LOADED", "ClassicFriendsList")
local A = ns.CFL
-- (an earlier version's records by a first name alone)
ClassicFriendsListDB.chars = { ["mia"] = { level = 3, class = "PRIEST" }, ["kim rose"] = { level = 20, class = "MAGE" } }
ClassicFriendsListDB.sexes = { ["lola"] = 3, ["kim rose"] = 3 }
A.Add("Lola Elle"); A.Add("Elle Woods")
M.chat = {}
check(A.Add("Elle") == false and Here()["elle"] == nil, "a first name alone: not added")
local said = false
for _, l in ipairs(M.chat) do if l:find("first name and surname", 1, true) then said = true end end
check(said, "said why: its first name and surname asked")
M.addonSent = {}
M.Fire("PLAYER_LOGIN")
check(ClassicFriendsListDB.chars["mia"] == nil and ClassicFriendsListDB.chars["kim rose"] ~= nil, "the first-name record of this account's characters let go, the whole kept")
check(ClassicFriendsListDB.sexes["lola"] == nil and ClassicFriendsListDB.sexes["kim rose"] == 3, "the same for the sexes seen")
check(ClassicFriendsListDB.chars["mia sun"] and ClassicFriendsListDB.chars["mia sun"].guid == "Player-1", "this character kept by its whole name, with its GUID")
M.Tick()
M.Fire("PLAYER_ENTERING_WORLD", true, false)
local function Timers() local n = 0 while M.timers and #M.timers > 0 and n < 50 do M.RunTimer() n = n + 1 end end
local function Tick(seconds) for _ = 1, seconds do M.now = M.now + 1; M.Tick() end end
Timers()
local tagged = 0
for _, m in ipairs(M.addonSent) do
  if m[1] == "ClaraFriends" then
    if m[2]:match("^.-~Mia Sun~Player%-1$") then tagged = tagged + 1 else tagged = -100 end
  end
end
check(tagged > 0, "its words say who sends them: \"?~Mia Sun~Player-1\"")
Tick(25)
local function Chat(pat)
  Timers()
  for _, line in ipairs(M.chat) do if line:find(pat, 1, true) then return true end end
  return false
end
local lineID = 7000
local function System(text) lineID = lineID + 1; M.Fire("CHAT_MSG_SYSTEM", text, "", "", "", "", "", 0, 0, "", 0, lineID) end
local LOLA, ELLE = "Player-1-0000101A", "Player-1-0000E11E"
-- (both offline: the server's not-found answering each question)
local NF = function(name) return ERR_CHAT_PLAYER_NOT_FOUND_S:format(name) end
for _ = 1, 30 do for _, name in ipairs({ "Lola Elle", "Elle Woods" }) do System(NF(name)) end Tick(1) end
check(not A.Online("Lola Elle") and not A.Online("Elle Woods"), "(both offline)")

out("== words: by the whole name they say, fitting their sender")
M.Fire("CHAT_MSG_ADDON", "ClaraFriends", "?", "WHISPER", "Lola-Forever")
check(not A.Online("Lola Elle"), "a word saying no whole name (an older version's): no one's")
M.Fire("CHAT_MSG_ADDON", "ClaraFriends", "?~Lola Elle~" .. LOLA, "WHISPER", "Bob-Forever")
check(not A.Online("Lola Elle"), "one saying another's whole name than its sender's: no one's")
M.Fire("CHAT_MSG_ADDON", "ClaraFriends", "?~Lola Elle~" .. LOLA, "WHISPER", "Lola-Forever")
check(A.Online("Lola Elle"), "Lola Elle's own (Lola-Forever, saying Lola Elle): online")
local back
for _, m in ipairs(M.addonSent) do if m[1] == "ClaraFriends" and m[4] then back = m[4] end end
check(back == "Lola Elle-Forever", "answered by her whole name: " .. tostring(back))
M.Fire("CHAT_MSG_ADDON", "ClaraFriends", "!~Lola Elle~Player-1-00000BAD", "WHISPER", "Lola-Forever")
check(A.Online("Lola Elle"), "a goodbye under her name from another GUID (another character): not hers")
M.Fire("CHAT_MSG_ADDON", "ClaraFriends", "!~Lola Elle~" .. LOLA, "WHISPER", "Lola-Forever")
check(not A.Online("Lola Elle"), "her own goodbye: offline")

out("== heard in the chat: by its GUID, never a first name alone")
M.Fire("CHAT_MSG_SAY", "hello", "Elle-Forever", "", "", "", "", 0, 0, "", 0, 1, "Player-1-00000E2E")
check(not A.Online("Elle Woods"), "Elle (a first name alone, a GUID not known): not Elle Woods")
infoByGUID[ELLE] = "Elle Woods"
M.Fire("CHAT_MSG_SAY", "hello", "Elle-Forever", "", "", "", "", 0, 0, "", 0, 1, ELLE)
check(A.Online("Elle Woods"), "the game's record of her GUID giving her whole name: Elle Woods online")
M.Fire("CHAT_MSG_SAY", "hello", "Lola-Forever", "", "", "", "", 0, 0, "", 0, 1, LOLA)
check(A.Online("Lola Elle"), "Lola Elle's GUID (heard from her before): online")

out("== a /who of her: 0 players total, offline at once")
M.chat = {}
C_FriendList.SendWho('n-"Lola Elle"')
System("0 players total")
check(not A.Online("Lola Elle"), "offline at once")
check(Chat("Lola Elle has gone offline."), "said as the game says it")
C_FriendList.SendWho('"Elle"')
System("0 players total")
check(A.Online("Elle Woods"), "a first name alone: nothing taken")
C_FriendList.SendWho('n-"Elle Woods"')
Tick(20)
System("0 players total")
check(A.Online("Elle Woods"), "an answer come 20 s later: not taken for it")
C_FriendList.SendWho('n-"Lola Elle"')
System("|Hplayer:Lola Elle|h[Lola Elle]|h: Level 30 Human Priest - Elwynn Forest")
check(A.Online("Lola Elle"), "her line in the answer: online")
C_FriendList.SendWho('n-"Elle Woods"')
whoList = {}
M.Fire("WHO_LIST_UPDATE")
check(not A.Online("Elle Woods"), "none in the Who list: offline")
C_FriendList.SendWho('n-"Elle Woods"')
whoList = { { fullName = "Elle Woods", level = 30 } }
M.Fire("WHO_LIST_UPDATE")
check(A.Online("Elle Woods"), "found in it by her whole name: online")

out("")
out(fails .. " failure(s)")
