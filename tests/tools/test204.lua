-- The sync's whispers to one of the player's characters just logged out on another account (Modules/Sync): its
-- goodbye went to the channel, which did not reach this one, so it stayed "heard lately" for minutes and every change
-- was whispered to it, each part a "No player named" line in the chat, again and again. The server's first answer:
-- its parts still waiting dropped, the line hidden, not whispered again until heard from (or a while). A goodbye
-- whispered too at logout; a group's roster changes: a hello at most once a minute.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ERR_CHAT_PLAYER_NOT_FOUND_S = "No player named '%s' is currently playing."
ERR_FRIEND_OFFLINE_S = "%s has gone offline."
local chains, filters = {}, {}
ChatFrameUtil = ChatFrameUtil or {}
ChatFrameUtil.AddMessageEventFilter = function(event, fn)
  chains[event] = chains[event] or {}
  table.insert(chains[event], fn)
  filters[event] = function(frame, ev, ...)
    for _, f in ipairs(chains[event]) do if f(frame, ev, ...) then return true end end
    return false
  end
end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, classicui = false, tullarange = false, names = false, tooltipanchor = false } }
GetNormalizedRealmName = function() return "Forever" end
M.now = 5000
ClaraMoneyDB = { me = "acc1", accounts = { acc1 = { n = "ICKSTU", at = 1 }, acc2 = { n = "WANJ", at = 1 } },
  chars = {
    ["Elle Woods-Forever"] = { n = "Elle", s = "Woods", r = "Forever", c = "MAGE", l = 20, m = 5, a = "acc2", at = 300 },
    ["Frank Bold-Forever"] = { n = "Frank", s = "Bold", r = "Forever", c = "MAGE", l = 20, m = 5, a = "acc2", at = 300 },
  } }
ClaraSyncDB = { key = "keykeykeykeykeyk", gen = 1, own = { acc2 = true } }
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
M.Fire("PLAYER_ENTERING_WORLD", true, false)
for _ = 1, 60 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end
local Sy = ns.Sync
if not (Sy and Sy.Peers and Sy.Gone) then out("(no sync relay in this version)"); out(""); out("0 failure(s)"); return end
if ns.AltFriends.StartProbes then ns.AltFriends.StartProbes() end
-- (the friends list's word on them: online, the server's answer not come yet)
local online = { ["Elle Woods"] = true, ["Frank Bold"] = true }
ns.AltFriends.Online = function(name) return online[name] == true end
local function To(name, tag)
  local n = 0
  for _, m in ipairs(M.addonSent) do
    if m[1] == "ClaraSync" and m[3] == "WHISPER" and m[4] == name and (not tag or m[2]:find(tag, 1, true)) then n = n + 1 end
  end
  return n
end
local function Drain() for _ = 1, 400 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end end
local line = 100
local function NotFound(name) -- the server's answer: each chat window's filter, then the event
  line = line + 1
  local text = ERR_CHAT_PLAYER_NOT_FOUND_S:format(name)
  local hidden = filters.CHAT_MSG_SYSTEM(DEFAULT_CHAT_FRAME, "CHAT_MSG_SYSTEM", text, "", "", "", "", "", 0, 0, "", 0, line) == true
  M.Fire("CHAT_MSG_SYSTEM", text, "", "", "", "", "", 0, 0, "", 0, line)
  return hidden
end
local function Shown(pat) local n = 0 for _, l in ipairs(M.chat) do if l:find(pat, 1, true) then n = n + 1 end end return n end

-- (a character's key: its whole name and realm; before, its first name and realm, its whole name kept beside)
local EK = Sy.WhisperTo and "Elle Woods-Forever" or "Elle-Forever"
local FK = Sy.WhisperTo and "Frank Bold-Forever" or "Frank-Forever"
out("== Elle heard by whisper (the channel does not reach her), Frank too")
if Sy.whole then Sy.whole[EK] = "Elle Woods"; Sy.whole[FK] = "Frank Bold" end
Sy.heardOn[EK] = "WHISPER"; Sy.seen[EK] = GetTime()
Sy.heardOn[FK] = "WHISPER"; Sy.seen[FK] = GetTime()
local peers = table.concat(Sy.Peers(), ",")
check(peers:find("Elle Woods", 1, true) and peers:find("Frank Bold", 1, true), "both whispered the changes: " .. peers)

out("== Elle logs out (her goodbye on the channel only); a big change goes out in many parts")
M.now = M.now + 5
M.addonSent, M.chat = {}, {}
Sy.Send({ t = "P", pad = string.rep("x", 2500) })
local answered, hiddenAll = false, true
for _ = 1, 400 do
  if not (M.timers and #M.timers > 0) then break end
  M.RunTimer()
  if not answered and To("Elle Woods") >= 1 then
    answered = true
    M.now = M.now + 0.3
    hiddenAll = NotFound("Elle Woods") and hiddenAll
  end
end
local toElle, toFrank = To("Elle Woods"), To("Frank Bold")
check(answered, "a part whispered to Elle")
check(toFrank >= 10, "Frank (online) got every part: " .. toFrank)
check(toElle <= 2, "Elle: her parts dropped at the server's first answer (" .. toElle .. " whispered, not " .. toFrank .. ")")
check(hiddenAll, "the server's \"No player named 'Elle Woods'\" hidden")
for _ = 1, 10 do M.now = M.now + 1; Drain() end
check(Shown("No player named") == 0, "never shown later either (" .. Shown("No player named") .. ")")
check(not table.concat(Sy.Peers(), ","):find("Elle", 1, true), "Elle no longer whispered (her goodbye never came): " .. table.concat(Sy.Peers(), ","))
check(Sy.seen[EK] == nil, "Elle no longer counted online by the sync")

out("== the next changes: Frank alone")
M.addonSent = {}
M.now = M.now + 20
Sy.Send({ t = "P" })
Drain()
check(To("Elle Woods") == 0 and To("Frank Bold") == 1, "Elle " .. To("Elle Woods") .. ", Frank " .. To("Frank Bold"))

out("== the server answering at once (the game's TargetOffline): the same")
local real = C_ChatInfo.SendAddonMessage
C_ChatInfo.SendAddonMessage = function(prefix, text, chatType, target)
  real(prefix, text, chatType, target)
  if chatType == "WHISPER" and target == "Frank Bold" then return 12 end
  return 0
end
M.addonSent = {}
Sy.Send({ t = "P", pad = string.rep("y", 1500) })
Drain()
C_ChatInfo.SendAddonMessage = real
check(To("Frank Bold") == 1, "Frank: one part, the rest dropped (" .. To("Frank Bold") .. ")")
check(#Sy.Peers() == 0, "nobody whispered now")

out("== Elle heard from again: whispered again")
M.now = M.now + 5
Sy.seen[EK] = GetTime(); Sy.heardOn[EK] = "WHISPER"
check(table.concat(Sy.Peers(), ","):find("Elle Woods", 1, true) ~= nil, "Elle back: " .. table.concat(Sy.Peers(), ","))
out("== Frank not heard, but the friends list finds him online after a while: whispered again")
Sy.seen[FK] = nil
M.now = M.now + Sy.GONE_FOR + 1
check(table.concat(Sy.Peers(), ","):find("Frank Bold", 1, true) ~= nil, "Frank back: " .. table.concat(Sy.Peers(), ","))

out("== a group's roster changes: one hello a minute at most")
S.group = "party"
M.addonSent = {}
M.Fire("GROUP_ROSTER_UPDATE"); Drain()
local first = To("Frank Bold")
M.now = M.now + 10
M.Fire("GROUP_ROSTER_UPDATE"); Drain()
M.now = M.now + 10
M.Fire("GROUP_ROSTER_UPDATE"); Drain()
check(first >= 1 and To("Frank Bold") == first, "one hello whispered to Frank (" .. first .. " then " .. To("Frank Bold") .. ")")
M.now = M.now + 61
M.Fire("GROUP_ROSTER_UPDATE"); Drain()
check(To("Frank Bold") > first, "another a minute later")
S.group = nil

out("== logout: the goodbye whispered too")
M.addonSent = {}
M.Fire("PLAYER_LOGOUT")
check(To("Frank Bold", "Qb01/1:") == 1 and To("Elle Woods", "Qb01/1:") == 1, "goodbye whispered to Frank and Elle")

out("")
out(fails .. " failure(s)")
