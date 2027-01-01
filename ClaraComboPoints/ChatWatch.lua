local C_Timer = ClaraTimerProxy or C_Timer; local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - the chat watched for an old line coming back. The user saw, twice, a line hours or days old
-- (its time "[23:16:52]", a player not online for days) appear among the newest lines, right after "Left Channel"
-- lines, the previous session's lines put back long before. Each chat window's lines (the game's history buffer) are
-- looked at after each change the game makes to them (a line added, the lines replaced or changed: post-hooks only,
-- the game's code untouched): the newest line carrying a time more than 10 minutes away from the clock, while Clara
-- is not putting the previous session back, is an incident. Written then: the time, the window, the line, how it came
-- (the buffer's function), the code that called it (the call stack: which addon), whether the restore had run, and the
-- last 40 changes to the chat and the channels (joined, left, changed). Kept for the account (the last 5), told once
-- each session by an orange line in the chat; /cl chat shows them in its report, to copy.
local ADDON, ns = ...
local L = ns.L

local issecret = issecretvalue or function() return false end
local MAX_OPS, MAX_INCIDENTS, AWAY = 40, 5, 600

local ops = {}     -- the last changes, newest last
local seen = {}    -- [buffer] = the newest entry already looked at
local warned = false

local function Op(text)
  ops[#ops + 1] = (date and date("%H:%M:%S") or "?") .. "  " .. text
  if #ops > MAX_OPS then table.remove(ops, 1) end
end
ns.ChatWatchOp = Op -- (for the tests)

-- A line's time at its start ("[23:16:52] ...", colors and links aside): seconds in the day, or nil
local function LineSeconds(text)
  if type(text) ~= "string" or issecret(text) then return nil end
  local plain = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h", ""):gsub("|h", "")
  local h, m, s = plain:match("^%s*%[(%d%d?):(%d%d):(%d%d)%]")
  if not h then return nil end
  return tonumber(h) * 3600 + tonumber(m) * 60 + tonumber(s)
end
ns.ChatLineSeconds = LineSeconds -- (for the tests)

local function NowSeconds()
  local t = date and date("*t")
  if type(t) ~= "table" then return nil end
  return t.hour * 3600 + t.min * 60 + t.sec
end

-- More than 10 minutes away from the clock, either way (a day's turn counted)
local function Old(text)
  local at, now = LineSeconds(text), NowSeconds()
  if not (at and now) then return false end
  local d = math.abs(now - at)
  d = math.min(d, 86400 - d)
  return d > AWAY
end
ns.ChatLineOld = Old -- (for the tests)

local function Store()
  local sv = ns.sv
  if not sv then return nil end
  if type(sv.chatWatch) ~= "table" then sv.chatWatch = {} end
  return sv.chatWatch
end

local function Incident(name, how, text)
  local store = Store()
  if not store then return end
  local stack = debugstack and debugstack(3, 12, 0) or "?"
  local hs = ns.ChatHistoryStats
  local rec = {
    at = (date and date("%Y-%m-%d %H:%M:%S") or "?"),
    window = name, how = how, line = text,
    restoring = ns.ChatRestoring and true or false,
    restored = type(hs) == "table" and hs.restored or nil,
    stack = stack, ops = {},
  }
  for i, o in ipairs(ops) do rec.ops[i] = o end
  store.incidents = store.incidents or {}
  table.insert(store.incidents, 1, rec)
  while #store.incidents > MAX_INCIDENTS do table.remove(store.incidents) end
  if not warned and DEFAULT_CHAT_FRAME and L.CHAT_WATCH_FOUND then
    warned = true
    C_Timer.After(0, function() DEFAULT_CHAT_FRAME:AddMessage(L.CHAT_WATCH_FOUND, 1, 0.5, 0) end)
  end
end

-- After each change: the newest line, if new to us, looked at
local function Check(name, buffer, how)
  if ns.ChatRestoring then return end
  local ok, entry = pcall(buffer.GetEntryAtIndex, buffer, 1)
  if not ok or type(entry) ~= "table" or entry == seen[buffer] then return end
  seen[buffer] = entry
  local text = entry.message
  if type(text) ~= "string" or issecret(text) then return end
  Op(("%s %s: %s"):format(name, how, text:sub(1, 90)))
  if Old(text) then Incident(name, how, text) end
end

-- The game's own bug, the cause found by the watch below (a /reload, the window full: the oldest line, of the session
-- before, shown as the newest). A window holds as many lines as its buffer allows (50 000 with Leatrix Plus's larger
-- history), and Clara puts the session before back, so the buffer is full. When the game rebuilds a full buffer
-- (CircularBuffer:ReplaceElements, after RemoveMessagesByPredicate: Clara's quiet login, a channel left...), its head
-- is set to its size instead of 0, and the next line goes past the end while index 1 reads the oldest one. As soon as
-- a rebuild leaves a buffer full, the window is given one more line of room by the game's own SetMaxLines, which
-- rebuilds it with a head that is right (the window's lines all kept, in their order).
local repaired = 0
local function Repair(frame, buffer)
  local okN, n = pcall(buffer.GetNumElements, buffer)
  local okM, max = pcall(buffer.GetMaxNumElements, buffer)
  if not (okN and okM) or type(n) ~= "number" or type(max) ~= "number" or issecret(n) or issecret(max) then return end
  if n < max or type(frame.SetMaxLines) ~= "function" then return end
  repaired = repaired + 1
  pcall(frame.SetMaxLines, frame, n + 1)
end
ns.ChatWatchRepaired = function() return repaired end -- (for the tests and the report)

local hooked = {}
local function Watch(frame, name)
  local buffer = type(frame) == "table" and rawget(frame, "historyBuffer")
  if type(buffer) ~= "table" or hooked[buffer] or type(buffer.GetEntryAtIndex) ~= "function" then return end
  hooked[buffer] = true
  local ok, first = pcall(buffer.GetEntryAtIndex, buffer, 1)
  if ok then seen[buffer] = first end
  -- (first: the buffer set right before anything reads its newest line)
  if type(buffer.ReplaceElements) == "function" then
    hooksecurefunc(buffer, "ReplaceElements", function() Repair(frame, buffer) end)
  end
  for _, method in ipairs({ "PushFront", "PushBack", "ReplaceElements", "TransformIf", "SetMaxNumElements" }) do
    if type(buffer[method]) == "function" then
      hooksecurefunc(buffer, method, function() Check(name, buffer, method) end)
    end
  end
end
ns.ChatWatchHook = Watch -- (for the tests)

local function WatchAll()
  for i = 1, NUM_CHAT_WINDOWS or 10 do
    local f = _G["ChatFrame" .. i]
    if f and f ~= _G.ChatFrame2 then Watch(f, "ChatFrame" .. i) end
  end
  for _, n in ipairs(CHAT_FRAMES or {}) do
    local f = _G[n]
    if f and f ~= _G.ChatFrame2 then Watch(f, n) end
  end
end

WatchAll() -- (at once: the windows exist, the session before put back later)

local events = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "CHANNEL_UI_UPDATE", "CHAT_MSG_CHANNEL_NOTICE" }) do
  pcall(events.RegisterEvent, events, e)
end
events:SetScript("OnEvent", function(_, event, a, _, _, d)
  if event == "PLAYER_ENTERING_WORLD" then
    -- (the previous session put back at login, before: watched from here on; no timer of its own at login)
    Op("entering the world")
    WatchAll()
  elseif event == "CHAT_MSG_CHANNEL_NOTICE" then
    Op(("channel notice: %s %s"):format(issecret(a) and "(secret)" or tostring(a), issecret(d) and "(secret)" or tostring(d)))
  elseif event == "CHANNEL_UI_UPDATE" then
    Op("channels changed")
  end
end)
if FCF_OpenTemporaryWindow then hooksecurefunc("FCF_OpenTemporaryWindow", WatchAll) end

-- For /cl chat: the incidents kept
function ns:ChatWatchReport()
  local store = Store()
  local list = store and store.incidents
  local out = {}
  out[#out + 1] = ("the game's full-window bug set right this session: %d time(s)"):format(repaired)
  if not list or #list == 0 then
    out[#out + 1] = "old lines come back: none seen (watched since the last login)"
    return out
  end
  out[#out + 1] = ("old lines come back: %d seen (the newest first)"):format(#list)
  for i, rec in ipairs(list) do
    out[#out + 1] = ("#%d %s  %s via %s  (restoring %s, put back this session %s)"):format(i, tostring(rec.at),
      tostring(rec.window), tostring(rec.how), tostring(rec.restoring), tostring(rec.restored))
    out[#out + 1] = "    line: " .. tostring(rec.line)
    out[#out + 1] = "    called from:"
    for l in tostring(rec.stack):gmatch("[^\n]+") do out[#out + 1] = "      " .. l end
    out[#out + 1] = "    the chat before it:"
    for _, o in ipairs(rec.ops or {}) do out[#out + 1] = "      " .. o end
  end
  return out
end

function ns:ChatWatchClear()
  local store = Store()
  if store then store.incidents = nil end
end
