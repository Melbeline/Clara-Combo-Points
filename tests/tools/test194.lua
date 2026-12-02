-- What goes out to the chat server, and the friends list's questions made fewer (NetWatch.lua, AltFriends.lua): every
-- addon message counted by its prefix (Clara's modules named) and channel, with its size; "disconnected from the Chat
-- Server": what went out the minute before kept; /cl net says it all. The friends list's online questions: one every
-- 2 s, each character every 45 s, 4 at once at login; a character a Battle.net friend plays: online, never asked; a
-- character found online only after the first minutes (never heard of before): no "has come online" (it was already).
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

ERR_CHAT_PLAYER_NOT_FOUND_S = "No player named '%s' is currently playing."
ERR_FRIEND_ONLINE_SS = "|Hplayer:%s|h[%s]|h has come online."
ERR_FRIEND_OFFLINE_S = "%s has gone offline."
local filters = {}
ChatFrameUtil = ChatFrameUtil or {}
local chains = {}
ChatFrameUtil.AddMessageEventFilter = function(event, fn) -- (as the game: every filter of the event, in order)
  chains[event] = chains[event] or {}
  table.insert(chains[event], fn)
  filters[event] = function(frame, ev, ...)
    local n, args = select("#", ...), { ... }
    for _, f in ipairs(chains[event]) do
      local r = { f(frame, ev, unpack(args, 1, n)) }
      if r[1] then return true end
      if r[2] ~= nil then n = math.max(n, #r - 1); args = { select(2, unpack(r, 1, n + 1)) } end
    end
    return false, unpack(args, 1, n)
  end
end
FriendsFrame = CreateFrame("Frame", "FriendsFrame", UIParent)
FriendsFrame:Hide()

M.now = 1000
local ns = {}
S.class = "PRIEST"; S.locale = "enUS"
local bn = {}
BNGetNumFriends = function() return #bn end
C_BattleNet = C_BattleNet or {}
C_BattleNet.GetFriendAccountInfo = function(i) return bn[i] end
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints")
local A = ns.AltFriends
local N = ns.NetWatch
if not (N and A) then out("(no chat server watch in this version)"); out(""); out("0 failure(s)"); return end
local function Ours() local t = {} for _, m in ipairs(M.addonSent) do if m[1] == "ClaraFriends" then t[#t + 1] = m end end return t end
local function Chat(pat)
  local guard = 0 while M.timers and #M.timers > 0 and guard < 50 do M.RunTimer() guard = guard + 1 end
  for _, line in ipairs(M.chat) do if line:find(pat, 1, true) then return true end end
  return false
end

out("== a login with many characters in the list: 4 asked at once, then one every 2 s")
local names = { "Ana One", "Bea Two", "Cid Three", "Dan Four", "Eve Five", "Fay Six", "Gus Seven" }
for _, n in ipairs(names) do A.Add(n) end
bn[1] = { gameAccountInfo = { isOnline = true, clientProgram = "WoW", characterName = "Gus Seven" } }
M.addonSent, M.chat = {}, {}
M.Fire("PLAYER_LOGIN")
M.Fire("PLAYER_ENTERING_WORLD", true, false)
local guard = 0 while M.timers and #M.timers > 0 and guard < 50 do M.RunTimer() guard = guard + 1 end
check(#Ours() == 4, "4 asked at once: " .. #Ours())
M.now = M.now + 1; M.Tick()
check(#Ours() == 4, "none a second later")
M.now = M.now + 3; M.Tick()
check(#Ours() == 5, "one 2 s later (the first moments after the world shows waited)")
M.now = M.now + 1; M.Tick()
check(#Ours() == 5, "not one a second")
M.now = M.now + 1; M.Tick()
check(#Ours() == 6, "the next 2 s later")
local gus = false
for _, m in ipairs(Ours()) do if m[4] == "Gus Seven" then gus = true end end
check(not gus and A.Online("Gus Seven"), "Gus, played by a Battle.net friend: online, never asked")

out("== counted: by module, by channel, with their size")
local lines = N.Lines()
local found
for _, l in ipairs(lines) do if l:find("online check of the friends list", 1, true) and l:find("[WHISPER]", 1, true) then found = l end end
check(found and found:find(#Ours() .. " since the login", 1, true), "the friends list's questions: " .. tostring(found))
C_ChatInfo.SendAddonMessage("SomeAddon", "hello world", "GUILD")
local other
for _, l in ipairs(N.Lines()) do if l:find("SomeAddon [GUILD]", 1, true) then other = l end end
check(other and other:find("(20 bytes)", 1, true), "another addon's too, by its prefix: " .. tostring(other))

out("== disconnected from the chat server: what went out the minute before, kept")
M.Fire("CHAT_SERVER_DISCONNECTED")
local drops = ClaraComboPointsDB.netDrops
check(drops and #drops == 1 and drops[1].sent[1] and drops[1].sent[1].count >= 6, "kept in the saved file")
local said = {}
local oldPrint = print
print = function(t) said[#said + 1] = t end
SlashCmdList.CLARACOMBOPOINTS("net")
print = oldPrint
local disc = false
for _, t in ipairs(said) do if t:find("disconnected from the chat server", 1, true) then disc = true end end
check(#said >= 3 and disc, "/cl net: the report, the disconnection in it")

out("== found online only after the first minutes: no \"has come online\"")
M.chat = {}
M.now = M.now + 130 -- (past the first two minutes: the ones never answered shown offline)
for _ = 1, 30 do M.now = M.now + 1; M.Tick() end
check(not Chat("has come online"), "the late answers (silence: online) not announced")

out("")
out(fails .. " failure(s)")
