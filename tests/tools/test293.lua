-- Leatrix Plus's Restore chat messages (Clara's), a window with the game's history buffer: put back in two steps
-- (Modules/LeatrixPlus/Leatrix_Plus.lua). At once, the previous session's newest 2000 lines and the notice, before this
-- session's; the older ones made a little each frame, then put over them in one go, in their order, the lines come
-- meanwhile kept after; a logout before the end: ended first, nothing lost; never more than the window holds.
local out = function(s) io.write(tostring(s), "\n") end
do local f = io.open(ADDON_DIR .. "/Modules/LeatrixPlus/Leatrix_Plus.lua", "rb")
  if not f then out("  ok   not in this version (Leatrix Plus: not in Light)"); out("0 failure(s)"); return 0 end
  f:close() end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
local f = assert(io.open(ADDON_DIR .. "/Modules/LeatrixPlus/Leatrix_Plus.lua", "rb"))
local src = f:read("*a"); f:close()
local a = src:find("-- Increase chat history (Clara Combo Points", 1, true)
local b = src:find("--	More chat font sizes", 1, true)
check(a and b and a < b, "its code found")
local block = src:sub(src:sub(1, a):match(".*()\n") + 1, b - 1):gsub("\n[\t ]*%-+\n[\t ]*$", "\n")

-- (a window as the game's: its lines in a buffer, the oldest first here; index 1 the newest, as the game's)
local replaced, pushes = 0, 0
local function Window(maxLines)
  local buf = { el = {}, max = maxLines or 128 }
  function buf:GetMaxNumElements() return self.max end
  function buf:GetNumElements() return #self.el end
  function buf:GetEntryAtIndex(i) return self.el[#self.el - i + 1] end
  function buf:ReverseEnumerateIndexedEntries()
    local k = 0
    return function() k = k + 1; if self.el[k] then return k, self.el[k] end end
  end
  function buf:ReplaceElements(list) replaced = replaced + 1; self.el = {}; for i, e in ipairs(list) do self.el[i] = e end end
  function buf:PushFront(e) pushes = pushes + 1; self.el[#self.el + 1] = e; while #self.el > self.max do table.remove(self.el, 1) end end
  local w = { historyBuffer = buf }
  function w:PackageEntry(m, r, g, bb) return { message = m, r = r, g = g, b = bb } end
  function w:MarkDisplayDirty() self.dirty = true end
  function w:AddMessage(t, r, g, bb) self.historyBuffer:PushFront(self:PackageEntry(t, r, g, bb)) end
  function w:GetNumMessages() return #self.historyBuffer.el end
  function w:GetMessageInfo(i) local m = self.historyBuffer.el[i]; if m then return m.message, m.r, m.g, m.b end end
  function w:SetMaxLines(n) self.historyBuffer.max = n; self.historyBuffer.el = {} end
  function w:GetMaxLines() return self.historyBuffer.max end
  function w:Clear() self.historyBuffer.el = {} end
  return w
end
local timers = {}
local function Run(LC, saved, setup)
  local env = setmetatable({}, { __index = _G })
  env._G = env
  local handlers = {}
  env.LeaPlusLC, env.LeaLockList, env.LeaPlusDB, env.ClaraNS = LC, {}, {}, {}
  env.L = setmetatable({}, { __index = function(_, k) return k end })
  env.canaccessvalue = function() return true end
  env.RGBToColorCode = function(r, g, bb) return ("|cff%02x%02x%02x"):format(math.floor(r * 255 + .5), math.floor(g * 255 + .5), math.floor(bb * 255 + .5)) end
  env.GetServerTime = function() return 1000 end
  env.FCF_IsChatWindowIndexActive = function(i) return i <= 2 end
  env.ChatFrame1, env.ChatFrame2, env.NUM_CHAT_WINDOWS = Window(), Window(500), 2
  env.ScrollingMessageFrameMixin = { AddMessage = env.ChatFrame1.AddMessage }
  env.CreateFrame = function() return { RegisterEvent = function() end, SetScript = function(_, _, fn) handlers[#handlers + 1] = fn end } end
  env.hooksecurefunc = function() end
  env.FCF_OpenTemporaryWindow = function() end
  env.C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
  env.ClaraChatHistoryDB = saved
  local function Panel() return { h = { Hide = function() end }, b = { SetScript = function() end }, r = { SetScript = function() end } } end
  env.LeaPlusLC.CreatePanel = function() return Panel() end
  env.LeaPlusLC.MakeTx = function() end
  env.LeaPlusLC.MakeSL = function() end
  env.LeaPlusCB = { MaxChatHstoryBtn = { SetScript = function() end } }
  if setup then setup(env) end
  local fn = assert(loadstring("return function() " .. block .. " end", "@chat"))()
  setfenv(fn, env)
  fn()
  return env, handlers
end
local function RunTimers() local n = 0 while #timers > 0 do local t = table.remove(timers, 1); t(); n = n + 1 end return n end
local function Texts(w) local t = {} for _, e in ipairs(w.historyBuffer.el) do t[#t + 1] = e.message end return t end

out("== 10 000 lines of the session before: the newest 2000 and the notice at once, before this session's")
local old = {}
for i = 1, 10000 do old[i] = "|cff40c7ebold " .. i end
old[5000] = "|cffffffff[1] Someone: |Kq12|k" -- (a line the game protects: left out)
local env, hs = Run({ MaxChatHstory = "On", MaxChatHstoryLines = 50000, RestoreChatMessages = "On" }, { time = 900, [1] = old },
  function(e) e.ChatFrame1:SetMaxLines(50000); e.ChatFrame1:AddMessage("Welcome to World of Warcraft!", 1, 1, 0) end)
local w = env.ChatFrame1
local t = Texts(w)
check(#t == 2002 and t[1] == "old 8001" and t[2000] == "old 10000", ("the newest 2000 first (%d lines, from %s)"):format(#t, tostring(t[1])))
check(t[2001]:find("Restored 9999 messages from previous session", 1, true) ~= nil, "the notice counts them all: " .. tostring(t[2001]))
check(t[2002] == "Welcome to World of Warcraft!", "this session's line after")
check(math.abs(w.historyBuffer.el[1].r - 0x40 / 255) < 0.01, "in their color")
check(pushes <= 2 and w.dirty, "put in the buffer at once, not line by line (" .. pushes .. " line(s) added one by one)")
check(env.ClaraNS.ChatRestoring == nil and #env.ClaraNS.ChatStaged == 1, "the older part waiting, the restoring mark off")
check(#timers == 1, "the rest left for the frames after")

out("== a line comes before the rest: kept after, in its place; then the rest put over, in their order")
w:AddMessage("Said meanwhile", 1, 1, 1)
local frames = RunTimers()
t = Texts(w)
check(frames >= 5 and frames <= 7, "made a little each frame (" .. frames .. " frames)")
check(#t == 10002 and t[1] == "old 1" and t[4999] == "old 4999" and t[5000] == "old 5001" and t[9999] == "old 10000",
  ("the older ones before, in their order, the protected one left out (%d lines, %s)"):format(#t, tostring(t[5000])))
check(t[10000]:find("Restored 9999", 1, true) and t[10001] == "Welcome to World of Warcraft!" and t[10002] == "Said meanwhile",
  "the notice, then this session's lines, in their order")
local st = env.ClaraNS.ChatHistoryStats
check(st.restored == 9999 and st.leftOut == 1, ("counted for /cl chat: %d put back, %d left out"):format(st.restored, st.leftOut))
check(env.ClaraNS.ChatRestoring == nil and env.ClaraNS.ChatStaged[1].done, "done, the restoring mark off")

out("== a logout before the rest is put back: ended first, all kept for the next session")
timers = {}
env, hs = Run({ MaxChatHstory = "On", MaxChatHstoryLines = 50000, RestoreChatMessages = "On" }, { time = 900, [1] = old },
  function(e) e.ChatFrame1:SetMaxLines(50000) end)
check(#timers == 1, "the rest waiting")
timers[1](); timers = {} -- (one frame only, then the logout)
hs[#hs]()
local db = env.ClaraChatHistoryDB
check(type(db) == "table" and type(db[1]) == "table" and #db[1] == 9999 and db[1][1] == "|cff40c7ebold 1" and db[1][9999] == "|cff40c7ebold 10000",
  "every line kept at the logout (" .. tostring(db and db[1] and #db[1]) .. ")")

out("== never more than the window holds: one line under its size (the game's bug of a full buffer rebuilt)")
timers = {}
env = Run({ MaxChatHstory = "On", MaxChatHstoryLines = 3000, RestoreChatMessages = "On" }, { time = 900, [1] = old },
  function(e) e.ChatFrame1:SetMaxLines(3000); e.ChatFrame1:AddMessage("Now", 1, 1, 1) end)
RunTimers()
t = Texts(env.ChatFrame1)
check(#t == 2999 and t[#t] == "Now" and t[#t - 1]:find("Restored", 1, true) and t[#t - 2] == "old 10000",
  ("the newest kept, one under its size (%d)"):format(#t))
check(t[#t - 1]:find("Restored 2997 messages", 1, true) ~= nil, "the notice counts those put back, not all those kept: " .. tostring(t[#t - 1]))
check(#env.ClaraNS.ChatStaged == 1 and #env.ClaraNS.ChatStaged[1].made <= 3000, "the older ones beyond its size never made (" .. #env.ClaraNS.ChatStaged[1].made .. " made)")

out("== fewer lines than 2000: all at once, nothing left for later")
timers = {}
env = Run({ MaxChatHstory = "On", RestoreChatMessages = "On" }, { time = 900, [1] = { "|cffffffffa", "|cffffffffb" } })
t = Texts(env.ChatFrame1)
check(#t == 3 and t[1] == "a" and t[2] == "b" and #timers == 0 and #env.ClaraNS.ChatStaged == 0, "a, b, the notice; nothing waiting")

out("")
out(fails .. " failure(s)")
return fails
