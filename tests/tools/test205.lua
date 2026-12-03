-- A /who of a character of Clara's list (AltFriends.lua: Shift+click on its name in the friends window or the chat,
-- or typed) settles it at once, without waiting for Clara's next question: "0 players total" says it offline (said
-- as the game says it: "... has gone offline"); its own line in the answer, or in the Who window's list, says it
-- online. Only a /who of one whole name (first name and surname, in quotes or not, after n- or not): a first name
-- alone, a filter, a name not in the list, an answer come too late: nothing taken from it.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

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
-- the game's /who: sent, its Who list
local whoList, whoSent = {}, {}
C_FriendList = C_FriendList or {}
C_FriendList.SendWho = function(text) whoSent[#whoSent + 1] = text end
C_FriendList.GetNumWhoResults = function() return #whoList, #whoList end
C_FriendList.GetWhoInfo = function(i) return whoList[i] end

M.now = 1000
local ns = {}
S.class = "PRIEST"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints")
local A = ns.AltFriends
A.Add("Lola Elle"); A.Add("Elle Woods")
M.Fire("PLAYER_LOGIN")
M.Tick()
M.Fire("PLAYER_ENTERING_WORLD", true, false)
local function Timers() local n = 0 while M.timers and #M.timers > 0 and n < 50 do M.RunTimer() n = n + 1 end end
local function Tick(seconds) for _ = 1, seconds do M.now = M.now + 1; M.Tick() end end
Timers()
Tick(25)
local function Chat(pat)
  Timers()
  for _, line in ipairs(M.chat) do if line:find(pat, 1, true) then return true end end
  return false
end
local lineID = 7000
local function System(text) lineID = lineID + 1; M.Fire("CHAT_MSG_SYSTEM", text, "", "", "", "", "", 0, 0, "", 0, lineID) end
local function Hello(whole) M.Fire("CHAT_MSG_ADDON", "ClaraFriends", "?~" .. whole .. "~", "WHISPER", whole:match("^(%S+)") .. "-Forever") end

-- (both online: their Clara said hello)
Hello("Lola Elle"); Hello("Elle Woods")
Tick(30) -- (the first moments after login over)
check(A.Online("Lola Elle") and A.Online("Elle Woods"), "both online (their Clara's hello)")

out("== Lola Elle gone without a word, a /who of her (Shift+click on her name): 0 players total")
M.chat = {}
C_FriendList.SendWho('n-"Lola Elle"')
System("0 players total")
check(not A.Online("Lola Elle"), "offline at once")
check(Chat("Lola Elle has gone offline."), "said as the game says it: Lola Elle has gone offline.")
check(A.Online("Elle Woods"), "Elle Woods: still online")

out("== the /who's other forms: in quotes, without, the realm after it")
Hello("Lola Elle"); Tick(5)
check(A.Online("Lola Elle"), "(back online: her hello)")
C_FriendList.SendWho("Lola Elle-Forever")
System("0 players total")
check(not A.Online("Lola Elle"), "Lola Elle-Forever, no quotes: offline")
Hello("Lola Elle"); Tick(5)
C_FriendList.SendWho('"lola elle"')
System("0 players total")
check(not A.Online("Lola Elle"), "\"lola elle\" (any case): offline")

out("== nothing taken from another /who")
M.chat = {}
C_FriendList.SendWho('"Elle"')
System("0 players total")
check(A.Online("Elle Woods"), "a first name alone (Elle): Elle Woods still online")
C_FriendList.SendWho('z-"Elwynn Forest" n-"Elle Woods"')
System("0 players total")
check(A.Online("Elle Woods"), "a /who with a filter: still online")
C_FriendList.SendWho('n-"Bob Stone"')
System("0 players total")
check(A.Online("Elle Woods"), "a name not in the list: nothing")
C_FriendList.SendWho('n-"Elle Woods"')
Tick(20)
System("0 players total")
check(A.Online("Elle Woods"), "an answer come 20 s later: not taken for it")
C_FriendList.SendWho('n-"Elle Woods"')
System("3 players total")
check(A.Online("Elle Woods"), "some found: still online")
check(not Chat("has gone offline"), "nothing said")

out("== found: online at once")
C_FriendList.SendWho('n-"Lola Elle"')
System("|Hplayer:Lola Elle|h[Lola Elle]|h: Level 30 Human Priest - Elwynn Forest")
check(A.Online("Lola Elle"), "her line in the answer: online")
C_FriendList.SendWho('n-"Lola Elle"')
System("0 players total")
check(not A.Online("Lola Elle"), "(gone again: offline)")

out("== the answer in the Who window")
C_FriendList.SendWho('n-"Elle Woods"')
whoList = {}
M.Fire("WHO_LIST_UPDATE")
check(not A.Online("Elle Woods"), "none in the Who list: offline")
C_FriendList.SendWho('n-"Elle Woods"')
whoList = { { fullName = "Elle Woodsy", level = 12 }, { fullName = "Elle Woods", level = 30 } }
M.Fire("WHO_LIST_UPDATE")
check(A.Online("Elle Woods"), "found in the list by her whole name: online")
C_FriendList.SendWho('n-"Lola Elle"')
whoList = { { fullName = "Lola Ellen", level = 12 } }
M.Fire("WHO_LIST_UPDATE")
check(not A.Online("Lola Elle"), "another name holding hers (Lola Ellen): not her")

out("")
out(fails .. " failure(s)")
