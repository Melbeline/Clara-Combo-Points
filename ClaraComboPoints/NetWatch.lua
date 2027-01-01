local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - what goes out to the chat server, counted: every addon message (Clara's modules and every other
-- addon's, by their prefix) and every chat line sent, by channel, with its size; the server's "No player named ...
-- is currently playing" answers too. When the game says "You have been disconnected from the Chat Server", what was
-- sent in the minute before is kept (the last five times, in the saved file). /cl net: the report, module by module:
-- messages a minute over the last 5 minutes, since the login, and the bytes; then the disconnections. Read only: it
-- sends nothing and changes nothing (the game's functions are only watched, after they ran).
local ADDON, ns = ...

local issecret = issecretvalue or function() return false end
local function Plain(v) return v ~= nil and not issecret(v) end

local N = { byKey = {}, recent = {}, startedAt = nil, notFound = 0 }
ns.NetWatch = N

-- Clara's prefixes: their module, as the report names it
local MODULES = {
  ClaraFriends = "Clara: online check of the friends list's characters (hidden whispers)",
  ClaraSync = "Clara: sync between your accounts",
  ClaraQuests = "Clara: group quest progress",
  ClaraFriendsXP = "Clara: FriendsXP",
  ClaraLoot = "Clara: Free for All between Clara players",
}
N.MODULES = MODULES

local KEEP = 300 -- seconds of the recent ones kept (the rate a minute)

local function Now() return GetTime() end

local function Count(kind, prefix, channel, size)
  if not Plain(prefix) or not Plain(channel) then return end
  prefix, channel = tostring(prefix), tostring(channel)
  local key = kind .. "|" .. prefix .. "|" .. channel
  local rec = N.byKey[key]
  if not rec then
    rec = { kind = kind, prefix = prefix, channel = channel, count = 0, bytes = 0 }
    N.byKey[key] = rec
  end
  size = Plain(size) and tonumber(size) or 0
  rec.count, rec.bytes = rec.count + 1, rec.bytes + size
  local now = Now()
  local recent = N.recent
  recent[#recent + 1] = { at = now, key = key, size = size }
  -- (the oldest let go: more than 5 minutes, or more than 3000 kept)
  local drop = 0
  while recent[drop + 1] and (now - recent[drop + 1].at > KEEP or #recent - drop > 3000) do drop = drop + 1 end
  if drop > 0 then
    local keep = {}
    for i = drop + 1, #recent do keep[#keep + 1] = recent[i] end
    N.recent = keep
  end
end
N.Count = Count

-- Another addon's message name (one Clara does not know): the folder of the addon that sends it, read once, at its
-- first send, from the game's call stack (its first frame out of Clara's watch and out of the shared message libraries;
-- through those alone: the library's folder, said so). /cl souris and /cl net name it, so that an addon that sends a
-- lot can be told and kept or not.
N.origin = {} -- message name -> "Folder" (or "Folder (via ChatThrottleLib)")
local LIBS = { "ChatThrottleLib", "AceComm", "LibDeflate", "LibSerialize", "CallbackHandler", "LibStub" }
local function Folder(line)
  local path = line:match("[Ii]nterface[/\\][Aa]dd[Oo]ns[/\\]([^:%]%[]+)")
  if not path then return nil end
  path = path:gsub("\\", "/")
  local top, rest = path:match("^([^/]+)/?(.*)$")
  return top, rest or ""
end
function N.Origin(prefix, stack)
  if not Plain(prefix) or MODULES[prefix] or N.origin[prefix] ~= nil then return N.origin[prefix] end
  if stack == nil then
    if type(debugstack) ~= "function" then N.origin[prefix] = false return false end
    local ok, s = pcall(debugstack, 2, 20, 0)
    stack = ok and type(s) == "string" and not issecret(s) and s or ""
  end
  local via
  for line in stack:gmatch("[^\n]+") do
    local top, rest = Folder(line)
    if top and not (top == ADDON and rest:find("^NetWatch")) then
      local lib
      for _, name in ipairs(LIBS) do if rest:find(name, 1, true) or top:find(name, 1, true) then lib = name break end end
      if not lib then
        -- (one of Clara's own modules: named by its folder in Clara)
        local module = top == ADDON and rest:match("^Modules/([^/]+)/") or nil
        N.origin[prefix] = module and (top .. "/" .. module) or top
        return N.origin[prefix]
      end
      via = via or (top .. " (via " .. lib .. ")")
    end
  end
  N.origin[prefix] = via or false
  return N.origin[prefix]
end

local function Size(...)
  local n = 0
  for i = 1, select("#", ...) do
    local v = select(i, ...)
    if Plain(v) and type(v) == "string" then n = n + #v end
  end
  return n
end

-- The game's functions watched, after they ran (nothing of theirs changed)
local function Watch()
  local C = C_ChatInfo
  if C and C.SendAddonMessage then
    hooksecurefunc(C, "SendAddonMessage", function(prefix, text, channel)
      Count("addon", prefix, channel, Size(prefix, text))
      if Plain(prefix) and N.origin[prefix] == nil and not MODULES[prefix] then N.Origin(prefix) end
    end)
  end
  if C and C.SendAddonMessageLogged then
    hooksecurefunc(C, "SendAddonMessageLogged", function(prefix, text, channel)
      Count("addon", prefix, channel, Size(prefix, text))
      if Plain(prefix) and N.origin[prefix] == nil and not MODULES[prefix] then N.Origin(prefix) end
    end)
  end
  if C and C.SendChatMessage then
    hooksecurefunc(C, "SendChatMessage", function(text, channel) Count("chat", "chat", channel or "SAY", Size(text)) end)
  elseif type(SendChatMessage) == "function" then
    hooksecurefunc("SendChatMessage", function(text, channel) Count("chat", "chat", channel or "SAY", Size(text)) end)
  end
end

-- The sum of the recent ones, by key, since `from` seconds ago
local function Recent(from)
  local now, sums = Now(), {}
  for _, r in ipairs(N.recent) do
    if now - r.at <= from then
      local s = sums[r.key] or { count = 0, bytes = 0 }
      sums[r.key] = s
      s.count, s.bytes = s.count + 1, s.bytes + r.size
    end
  end
  return sums
end
N.Recent = Recent

local function Store()
  local sv = ns.sv
  if type(sv) ~= "table" then return nil end
  if type(sv.netDrops) ~= "table" then sv.netDrops = {} end
  return sv.netDrops
end

local function Name(rec)
  if rec.kind == "chat" then return "chat lines (" .. rec.channel .. ")" end
  local from = not MODULES[rec.prefix] and N.origin[rec.prefix]
  return (MODULES[rec.prefix] or rec.prefix) .. " [" .. rec.channel .. "]" .. (from and (" (addon: " .. from .. ")") or "")
end

-- A disconnection: what went out in the minute before, kept
local function Dropped()
  local drops = Store()
  if not drops then return end
  local sums, list = Recent(60), {}
  for key, s in pairs(sums) do
    local rec = N.byKey[key]
    list[#list + 1] = { name = rec and Name(rec) or key, count = s.count, bytes = s.bytes }
  end
  table.sort(list, function(a, b) return a.count > b.count end)
  drops[#drops + 1] = { at = time(), sent = list }
  while #drops > 5 do table.remove(drops, 1) end
end
N.Dropped = Dropped

-- The report: by module, the busiest first
function N.Lines()
  local lines = {}
  local since = N.startedAt and math.max(1, Now() - N.startedAt) or 1
  local window = math.min(KEEP, since)
  local recent = Recent(window)
  local list = {}
  for key, rec in pairs(N.byKey) do list[#list + 1] = { key = key, rec = rec } end
  table.sort(list, function(a, b) return a.rec.count > b.rec.count end)
  local total, totalRecent = 0, 0
  for _, x in ipairs(list) do
    local r = recent[x.key]
    local perMin = r and r.count / (window / 60) or 0
    total, totalRecent = total + x.rec.count, totalRecent + (r and r.count or 0)
    lines[#lines + 1] = ("%s: %.1f a minute now, %d since the login (%d bytes)"):format(Name(x.rec), perMin, x.rec.count, x.rec.bytes)
  end
  table.insert(lines, 1, ("sent since the login (%d min): %d messages, %.1f a minute over the last %d min; the server's \"no player named\" answers: %d")
    :format(math.floor(since / 60), total, totalRecent / (window / 60), math.max(1, math.floor(window / 60)), N.notFound))
  for _, d in ipairs(Store() or {}) do
    local parts = {}
    for i = 1, math.min(4, #d.sent) do parts[#parts + 1] = ("%s x%d"):format(d.sent[i].name, d.sent[i].count) end
    lines[#lines + 1] = ("disconnected from the chat server %s; the minute before: %s"):format(date and date("%d/%m %H:%M", d.at) or "?",
      #parts > 0 and table.concat(parts, ", ") or "nothing sent")
  end
  return lines
end

function ns:NetWatchReport()
  local lines = N.Lines()
  return "chat server: " .. table.concat(lines, " | ")
end

-- The server's "No player named '%s' is currently playing": counted (each one an answer to a whisper to someone offline)
local notFoundPattern
local function NotFound(text)
  if not (Plain(text) and type(text) == "string" and type(ERR_CHAT_PLAYER_NOT_FOUND_S) == "string") then return false end
  if not notFoundPattern then
    notFoundPattern = "^" .. ERR_CHAT_PLAYER_NOT_FOUND_S:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%%%s", ".+") .. "$"
  end
  return text:find(notFoundPattern) ~= nil
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, text)
  if event == "PLAYER_LOGIN" then
    N.startedAt = Now()
  elseif event == "CHAT_MSG_SYSTEM" then
    if NotFound(text) then N.notFound = N.notFound + 1 end
  elseif event == "CHAT_SERVER_DISCONNECTED" then
    Dropped()
  end
end)
for _, e in ipairs({ "PLAYER_LOGIN", "CHAT_MSG_SYSTEM", "CHAT_SERVER_DISCONNECTED" }) do pcall(events.RegisterEvent, events, e) end
Watch() -- (at once: the other modules' messages counted from their first one)
