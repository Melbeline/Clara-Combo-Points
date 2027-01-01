local C_Timer = ClaraTimerProxy or C_Timer; -- Clara Combo Points - /cl perf [seconds]: which addon makes the game halt. First, right away, since the login: Clara's
-- average time a frame, over the last 60 frames, its worst frame and its rank among the addons; all the addons and the
-- whole game; the costliest addons (the game's own count). Then: For the time asked (20 seconds by default,
-- 5 to 120), every frame, each loaded addon's own time in that frame as the game's addon profiler measures it
-- (C_AddOnProfiler, LastTime: the milliseconds the addon's code took in the last frame), and all of them together.
-- Then in the chat: the worst frames (when, how long the addons took in all, the three that took the most), and each
-- addon's worst frame and how many of its frames went over 5 ms. Clara's modules count as Clara itself (the game
-- measures by addon); then Clara's own parts, the slowest first (each of its frames' events and updates, timed while it
-- watches: when its worst call came, to set beside the worst frames), and what Clara took outside them (its timers and
-- hooks). Nothing is kept; only what is asked for is written. Without the game's profiler: said.
-- /cl perf chargement (load, laden): the next loading screen measured instead (a zone left, a portal, an instance, a
-- /reload or a login: kept for the next one, through a reload too). From the loading screen shown to a second after it
-- goes, each addon's time in each frame summed; and at the end the game's own count for the last 60 frames (the
-- frames of the loading itself, in case the game runs none of the addons' updates while it lasts); each addon's slowest
-- frame in it, and its frames over 100 ms. Then in the chat: how long it lasted, the addons' time in all, the
-- costliest addons first. Once, then forgotten.
-- What it did is logged (kept through the reload: the events seen, the profiler's state, the start, the end, the
-- result or an error) and shown in a window to copy as it ends, or 10 seconds after the world appears if it has not;
-- /cl perf log shows the last one again.

local ADDON, ns = ...
local L = ns.L

local DEFAULT, MIN, MAX = 20, 5, 120 -- seconds
local SLOW = 5                         -- ms: a frame an addon slowed
local WORST = 5                        -- the worst frames listed
local TOP = 8                          -- the addons listed

local watching
local frame = CreateFrame("Frame")
frame:Hide()

local function Say(text) print("|cffffd200Clara|r: " .. text) end

local function Available()
  local P = C_AddOnProfiler
  local M = Enum and Enum.AddOnProfilerMetric
  if not (P and P.GetAddOnMetric and M and M.LastTime) then return false end
  if P.IsEnabled then
    local ok, on = pcall(P.IsEnabled)
    if ok and on == false then return false end
  end
  return true
end

-- The loaded addons' names
local function Loaded()
  local A, out = C_AddOns, {}
  if not (A and A.GetNumAddOns and A.GetAddOnInfo and A.IsAddOnLoaded) then return out end
  for i = 1, A.GetNumAddOns() do
    local name = A.GetAddOnInfo(i)
    if type(name) == "string" and A.IsAddOnLoaded(i) then out[#out + 1] = name end
  end
  return out
end

-- Clara's own parts, while it watches: each frame Clara made (its file and line, as the game tells) with an OnEvent
-- or an OnUpdate script, the script timed for the time watched (by event), then given back as it was. The game's
-- protected frames left alone. Its timers and hooks are not frames: what Clara took outside these, given in all.
local function ClaraFrames(fn)
  if not (EnumerateFrames and debugprofilestop) then return end
  local f = EnumerateFrames()
  while f do
    local okP, prot = pcall(f.IsProtected, f)
    local okS, src = pcall(f.GetSourceLocation, f)
    if okP and not prot and okS and type(src) == "string" and not (issecretvalue and issecretvalue(src)) then
      local where = src:match("AddOns[/\\]ClaraComboPoints[/\\](.+)$")
      if where and f ~= frame then fn(f, where) end
    end
    f = EnumerateFrames(f)
  end
end
local function Record(w, key, ms)
  local part = w.parts[key]
  if not part then part = { calls = 0, total = 0, worst = 0, slow = 0 } w.parts[key] = part end
  part.calls, part.total = part.calls + 1, part.total + ms
  if ms > part.worst then part.worst, part.at = ms, GetTime() - w.started end
  if ms > SLOW then part.slow = part.slow + 1 end
  if w.win then w.win[key] = (w.win[key] or 0) + ms end
end
local function TimeParts(w)
  w.parts, w.wrapped = {}, {}
  -- (Clara's timers and hooks too: Timing.lua)
  local T = ClaraTiming
  if type(T) == "table" then
    T.Add = function(key, ms) Record(w, key, ms) end
    T.on = true
  end
  ClaraFrames(function(f, where)
    for _, script in ipairs({ "OnEvent", "OnUpdate" }) do
      local okG, fn = pcall(f.GetScript, f, script)
      if okG and type(fn) == "function" then
        local function timed(self, a1, ...)
          local t = debugprofilestop()
          fn(self, a1, ...)
          local ms = debugprofilestop() - t
          Record(w, script == "OnEvent" and (where .. " " .. tostring(a1)) or (where .. " OnUpdate"), ms)
        end
        if pcall(f.SetScript, f, script, timed) then w.wrapped[#w.wrapped + 1] = { f, script, fn, timed } end
      end
    end
  end)
end
local function UntimeParts(w)
  local T = ClaraTiming
  if type(T) == "table" then T.on, T.Add = false, nil end
  for _, x in ipairs(w.wrapped or {}) do
    local f, script, fn, timed = x[1], x[2], x[3], x[4]
    local ok, now = pcall(f.GetScript, f, script)
    if ok and now == timed then pcall(f.SetScript, f, script, fn) end
  end
  w.wrapped = nil
end
local PARTS = 8 -- Clara's parts listed
local function ReportParts(w)
  if not w.parts then return end
  local list, timedAll = {}, 0
  for key, part in pairs(w.parts) do
    timedAll = timedAll + part.total
    if part.worst >= 1 then list[#list + 1] = { key = key, part = part } end
  end
  table.sort(list, function(a, b) return a.part.worst > b.part.worst end)
  for i = 1, math.min(PARTS, #list) do
    local x = list[i]
    Say(L.PERF_PART:format(x.key, x.part.worst, x.part.at or 0, x.part.slow, SLOW, x.part.calls, x.part.total))
  end
  local all = w.sum[ADDON] or 0
  if all > 0 then Say(L.PERF_PART_REST:format(all, timedAll, math.max(0, all - timedAll))) end
end

local function Report()
  local w = watching
  watching = nil
  frame:Hide()
  if not w then return end
  UntimeParts(w)
  Say(L.PERF_DONE:format(w.frames, w.seconds))
  table.sort(w.worst, function(a, b) return a.total > b.total end)
  if #w.worst == 0 or w.worst[1].total < 1 then Say(L.PERF_QUIET) end
  for i = 1, math.min(WORST, #w.worst) do
    local f = w.worst[i]
    local parts = {}
    for k = 1, math.min(3, #f.top) do parts[k] = ("%s %.1f ms"):format(f.top[k][1], f.top[k][2]) end
    Say(L.PERF_FRAME:format(f.at - w.started, f.total, table.concat(parts, ", ")))
  end
  local list = {}
  for name, peak in pairs(w.peak) do if peak > 0 then list[#list + 1] = name end end
  table.sort(list, function(a, b) return w.peak[a] > w.peak[b] end)
  for i = 1, math.min(TOP, #list) do
    local name = list[i]
    Say(L.PERF_ADDON:format(name, w.peak[name], w.slow[name] or 0, SLOW))
  end
  pcall(ReportParts, w)
end

frame:SetScript("OnUpdate", function()
  local w = watching
  if not w then frame:Hide() return end
  local now = GetTime()
  if now >= w.started + w.seconds then Report() return end
  local P, LAST = C_AddOnProfiler, Enum.AddOnProfilerMetric.LastTime
  local total, top = 0, nil
  for _, name in ipairs(w.names) do
    local ok, ms = pcall(P.GetAddOnMetric, name, LAST)
    if ok and type(ms) == "number" and ms > 0 then
      total = total + ms
      w.sum[name] = (w.sum[name] or 0) + ms
      if ms > (w.peak[name] or 0) then w.peak[name] = ms end
      if ms > SLOW then w.slow[name] = (w.slow[name] or 0) + 1 end
      if ms >= 1 then
        top = top or {}
        top[#top + 1] = { name, ms }
      end
    end
  end
  w.frames = w.frames + 1
  -- the worst frames kept (a few, the slowest)
  if total >= 1 then
    local worst = w.worst
    if #worst < WORST or total > worst[#worst].total then
      if top then table.sort(top, function(a, b) return a[2] > b[2] end) end
      worst[#worst + 1] = { at = now, total = total, top = top or {} }
      table.sort(worst, function(a, b) return a.total > b.total end)
      if #worst > WORST then worst[#worst] = nil end
    end
  end
end)

---------------------------------------------------------------------------
-- /cl perf chargement: the next loading screen
---------------------------------------------------------------------------
local AFTER = 1    -- second: watched after the loading screen goes (the addons' work as the world comes)
local WORLD = 3    -- seconds after the world entered: the loading taken as over if its screen's end was not seen
local LONGEST = 60 -- seconds: a measure never runs longer
local SHOWN = 10   -- the addons listed
local BIG = 100    -- ms: a frame that halts
local function Met(key, fallback)
  local E = Enum and Enum.AddOnProfilerMetric
  return E and E[key] or fallback
end
local function Metric(name, metric)
  local ok, v = pcall(C_AddOnProfiler.GetAddOnMetric, name, metric)
  return ok and type(v) == "number" and v or 0
end
local function Snapshot()
  local s, peak, over = {}, Met("PeakTime", 4), Met("CountTimeOver100Ms", 9)
  for _, name in ipairs(Loaded()) do s[name] = { peak = Metric(name, peak), over = Metric(name, over) } end
  return s
end
local function Armed() return ns.sv and ns.sv.perfLoad == true end

-- The log: kept with the settings (through the reload), the lines before they are there held a moment
local early, LOG_MAX = {}, 300
local function Log(fmt, ...)
  local ok, text = pcall(string.format, fmt, ...)
  local line = ("%s  %7.2f  %s"):format(date and date("%H:%M:%S") or "?", GetTime and GetTime() or 0, ok and text or fmt)
  local sv = ns.sv
  if not sv then early[#early + 1] = line return end
  if type(sv.perfLoadLog) ~= "table" then sv.perfLoadLog = {} end
  local log = sv.perfLoadLog
  for _, l in ipairs(early) do log[#log + 1] = l end
  early = {}
  log[#log + 1] = line
  while #log > LOG_MAX do table.remove(log, 1) end
end
local function Profiler()
  local P = C_AddOnProfiler
  local on = "?"
  if P and P.IsEnabled then local ok, v = pcall(P.IsEnabled) on = ok and tostring(v) or "error" end
  return ("profiler %s (IsEnabled %s, metrics %s)"):format(P and "there" or "missing", on,
    tostring(Enum and Enum.AddOnProfilerMetric and Enum.AddOnProfilerMetric.LastTime ~= nil))
end
local function ShowLog(result)
  local out = {}
  for _, l in ipairs(result or {}) do out[#out + 1] = l end
  if #out > 0 then out[#out + 1] = "" end
  out[#out + 1] = "log:"
  for _, l in ipairs(ns.sv and type(ns.sv.perfLoadLog) == "table" and ns.sv.perfLoadLog or early) do out[#out + 1] = "  " .. l end
  if ns.ShowCopyText then ns:ShowCopyText(L.PERF_LOAD_TITLE, nil, table.concat(out, "\n")) end
end

local loading
local loader = CreateFrame("Frame")
loader:Hide()

local function LoadReport(why)
  local l = loading
  loading = nil
  loader:Hide()
  if ns.sv then ns.sv.perfLoad, ns.sv.perfLoadBase = nil, nil end
  Log("the end (%s): %d frames seen, %s", tostring(why), l and l.frames or 0, Profiler())
  if not l then return end
  local said = {}
  local function Out(text) said[#said + 1] = text Say(text) end
  local ok, err = pcall(function()
    local recentM, peakM, overM = Met("RecentAverageTime", 1), Met("PeakTime", 4), Met("CountTimeOver100Ms", 9)
    local rows, all = {}, 0
    for _, name in ipairs(Loaded()) do
      local total = math.max(l.sum[name] or 0, Metric(name, recentM) * 60)
      local b = l.base and l.base[name]
      local peakNow, overNow = Metric(name, peakM), Metric(name, overM)
      if b and peakNow + 0.001 < (b.peak or 0) then b = nil end -- (the game started again since: counted from its start)
      local peak = l.top[name] or 0
      if not b or peakNow > (b.peak or 0) + 0.001 then peak = math.max(peak, peakNow) end -- (a new slowest frame: this loading's)
      local over = math.max(0, overNow - (b and b.over or 0))
      all = all + total
      if total >= 1 or peak >= 1 then rows[#rows + 1] = { name = name, total = total, peak = peak, over = over } end
    end
    table.sort(rows, function(a, b) return a.total > b.total end)
    if l.ms then Out(L.PERF_LOAD_DONE:format(l.ms / 1000, all)) else Out(L.PERF_LOAD_LOGIN:format(all)) end
    if #rows == 0 then Out(L.PERF_LOAD_QUIET) end
    for i = 1, math.min(SHOWN, #rows) do
      local r = rows[i]
      Out(L.PERF_LOAD_ADDON:format(i, r.name, r.total, r.peak, r.over, BIG))
    end
    -- (in the window: every addon that took any time, not only the first ten)
    for i = SHOWN + 1, #rows do
      local r = rows[i]
      said[#said + 1] = L.PERF_LOAD_ADDON:format(i, r.name, r.total, r.peak, r.over, BIG)
    end
  end)
  if not ok then
    Log("error: %s", tostring(err))
    Out("/cl perf: " .. tostring(err))
  end
  ShowLog(said)
end

loader:SetScript("OnUpdate", function()
  local l = loading
  if not l then loader:Hide() return end
  local last = Met("LastTime", 3)
  for _, name in ipairs(l.names) do
    local ms = Metric(name, last)
    if ms > 0 then
      l.sum[name] = (l.sum[name] or 0) + ms
      if ms > (l.top[name] or 0) then l.top[name] = ms end
    end
  end
  l.frames = l.frames + 1
  if l.frames == 1 then Log("first frame watched") end
  local now = GetTime()
  if l.ended and now >= l.ended + AFTER then LoadReport("a second after the screen's end")
  elseif now >= l.started + LONGEST then LoadReport("a minute gone") end
end)

local function LoadStart(base, login, why)
  if loading then return end
  loading = { base = base or Snapshot(), names = Loaded(), sum = {}, top = {}, frames = 0, started = GetTime(),
    t0 = not login and debugprofilestop and debugprofilestop() or nil }
  loader:Show()
  Log("started (%s): %d addons loaded, where they stood %s, %s", tostring(why), #loading.names,
    base and "kept from before the reload" or "taken now", Profiler())
  Say(login and L.PERF_LOAD_LOGIN_START or L.PERF_LOAD_START)
end

local loadEvents = CreateFrame("Frame")
for _, e in ipairs({ "ADDON_LOADED", "LOADING_SCREEN_ENABLED", "LOADING_SCREEN_DISABLED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_LOGOUT" }) do
  pcall(loadEvents.RegisterEvent, loadEvents, e)
end
-- (armed before a reload or a logout: this login is the loading measured, from where things stood as it began)
local function LoginStart(why)
  if loading or not Armed() then return end
  LoadStart(type(ns.sv.perfLoadBase) == "table" and ns.sv.perfLoadBase or nil, true, why)
end
loadEvents:SetScript("OnEvent", function(self, event, a1, a2)
  if event == "ADDON_LOADED" then
    if a1 ~= ADDON then return end
    self:UnregisterEvent("ADDON_LOADED")
    if Armed() then
      Log("Clara loaded: armed, %s", Profiler())
      LoginStart("Clara loaded")
    end
    return
  end
  if not (Armed() or loading) then return end
  Log("%s%s: %s", event, (a1 ~= nil or a2 ~= nil) and (" (" .. tostring(a1) .. ", " .. tostring(a2) .. ")") or "",
    loading and ("measuring, " .. loading.frames .. " frames") or "not measuring")
  if event == "LOADING_SCREEN_ENABLED" then
    if Armed() then LoadStart(nil, false, "loading screen shown") end
  elseif event == "LOADING_SCREEN_DISABLED" then
    local l = loading
    if l and not l.ended then
      l.ended = GetTime()
      if l.t0 then l.ms = debugprofilestop() - l.t0 end
    end
  elseif event == "PLAYER_LOGIN" then
    LoginStart("login")
  elseif event == "PLAYER_ENTERING_WORLD" then
    -- (no loading screen's end told, as when it went before Clara was there: the world is there, ended a moment later)
    local l = loading
    if C_Timer and C_Timer.After then
      if l then
        C_Timer.After(WORLD, function()
          if loading == l and not l.ended then l.ended = GetTime() Log("taken as over: %d s after the world entered", WORLD) end
        end)
      end
      -- (still armed 10 s after the world appears, no result: the log shown as it stands)
      C_Timer.After(10, function()
        if Armed() and not loading then
          Log("still armed 10 s after the world appeared, nothing measured")
          ShowLog({ L.PERF_LOAD_NONE })
        elseif loading and loading == l and not l.ended then
          Log("still measuring 10 s after the world appeared")
          ShowLog({ L.PERF_LOAD_NONE })
        end
      end)
    end
  elseif event == "PLAYER_LOGOUT" then
    if Armed() and Available() then
      ns.sv.perfLoadBase = Snapshot() -- (a reload or a logout: where things stood)
      Log("where things stood kept for the login after")
    end
  end
end)

-- Right away, before the watch: since the login, the game's profiler's own count (its average a frame, over the last 60
-- frames, its worst frame, its frames over 5 ms): Clara's and its rank among the addons, all of them together and the
-- whole game, and the costliest addons
local function Since()
  local P = C_AddOnProfiler
  local avg, recent, peak, over5 = Met("SessionAverageTime", 0), Met("RecentAverageTime", 1), Met("PeakTime", 4), Met("CountTimeOver5Ms", 6)
  local list, rank = {}, nil
  for _, name in ipairs(Loaded()) do
    local a = Metric(name, avg)
    if a > 0 then list[#list + 1] = { name = name, avg = a } end
  end
  table.sort(list, function(a, b) return a.avg > b.avg end)
  for i, x in ipairs(list) do if x.name == ADDON then rank = i end end
  Say(L.PERF_SINCE:format(Metric(ADDON, avg), Metric(ADDON, recent), Metric(ADDON, peak), Metric(ADDON, over5),
    rank or (#list + 1), math.max(#list, rank or (#list + 1))))
  local okAll, all = pcall(P.GetOverallMetric, avg)
  local okGame, game = pcall(P.GetApplicationMetric, avg)
  if okAll and type(all) == "number" and okGame and type(game) == "number" then Say(L.PERF_SINCE_ALL:format(all, game)) end
  local parts = {}
  for i = 1, math.min(5, #list) do parts[i] = ("%s %.2f ms"):format(list[i].name, list[i].avg) end
  if #parts > 0 then Say(L.PERF_SINCE_TOP:format(table.concat(parts, ", "))) end
end
ns.PerfSince = Since -- (for the tests)

-- /cl perf [seconds] · /cl perf chargement
function ns.PerfWatch(seconds)
  if type(seconds) == "string" then
    local word = seconds:lower()
    if word:find("^charg") or word:find("^load") or word:find("^lad") then
      if not Available() then Say(L.PERF_NONE) return end
      if not ns.sv then return end
      ns.sv.perfLoad, ns.sv.perfLoadLog = true, {}
      Log("armed (%s), %s", word, Profiler())
      Say(L.PERF_LOAD_ARMED)
      return
    end
    if word:find("^log") or word:find("^journ") then ShowLog() return end
  end
  if watching then Say(L.PERF_BUSY) return end
  if not Available() then Say(L.PERF_NONE) return end
  seconds = math.max(MIN, math.min(MAX, math.floor(tonumber(seconds) or DEFAULT)))
  pcall(Since)
  watching = { started = GetTime(), seconds = seconds, names = Loaded(), peak = {}, slow = {}, worst = {}, frames = 0, sum = {} }
  pcall(TimeParts, watching)
  Say(L.PERF_START:format(seconds))
  frame:Show()
end
ns.PerfReport, ns.PerfFrame, ns.PerfLoader = Report, frame, loader -- (for the tests)
ns.PerfWatching = function() return watching end

---------------------------------------------------------------------------
-- /cl diag: the diagnostic that runs until stopped (a small button, on / off; through reloads too). Every frame, each
-- addon's time (the game's profiler) and Clara's parts (its frames' events and updates, timed as /cl perf does); a
-- frame where the addons took DIAG_SLOW ms or more: a freeze, told in the chat at once (when, how long, the addons,
-- Clara's parts that ran then), kept. Stopped: the whole report in a window, all selected, to copy (its Copy button
-- too). /cl diag shows the button (right click on it: hidden, the diagnostic off); /cl diag on | off.
---------------------------------------------------------------------------
local DIAG_SLOW, DIAG_KEPT = 50, 200
local diag
local diagFrame = CreateFrame("Frame")
diagFrame:Hide()
local diagButton
local function Clock() return date and date("%H:%M:%S") or "?" end
local function DiagLog()
  local sv = ns.sv
  if not sv then return {} end
  if type(sv.perfDiagLog) ~= "table" then sv.perfDiagLog = {} end
  return sv.perfDiagLog
end
local function TopOf(map, n)
  local list = {}
  for k, v in pairs(map) do if v >= 0.5 then list[#list + 1] = { k, v } end end
  table.sort(list, function(a, b) return a[2] > b[2] end)
  local out = {}
  for i = 1, math.min(n, #list) do out[i] = ("%s %.1f ms"):format(list[i][1], list[i][2]) end
  return out
end
local function DiagButtonState()
  local b = diagButton
  if not b then return end
  b:SetText(diag and L.DIAG_BUTTON_ON or L.DIAG_BUTTON_OFF)
  local fs = b.GetFontString and b:GetFontString()
  if fs then if diag then fs:SetTextColor(.3, 1, .3) else fs:SetTextColor(1, .35, .3) end end
end
diagFrame:SetScript("OnUpdate", function()
  local d = diag
  if not d then diagFrame:Hide() return end
  local P, LAST = C_AddOnProfiler, Enum.AddOnProfilerMetric.LastTime
  local total, by = 0, {}
  for _, name in ipairs(d.names) do
    local ok, ms = pcall(P.GetAddOnMetric, name, LAST)
    if ok and type(ms) == "number" and ms > 0 then
      total = total + ms
      by[name] = ms
      d.sum[name] = (d.sum[name] or 0) + ms
      if ms > (d.peak[name] or 0) then d.peak[name] = ms end
    end
  end
  d.frames = d.frames + 1
  if total >= DIAG_SLOW then
    -- (Clara's parts: those that ran since the update before, and in the one before it: the frame measured)
    local parts = {}
    for k, v in pairs(d.prevWin) do parts[k] = v end
    for k, v in pairs(d.win) do parts[k] = (parts[k] or 0) + v end
    local top = TopOf(parts, 3)
    -- (the sync's work, done in turn: which of its jobs ran in that frame)
    local Sy = ns.Sync
    local slice = Sy and Sy.lastSlice
    if slice and GetTime() - (slice.at or 0) < 1 and slice.ms >= 5 then top[#top + 1] = ("(sync: %s %.0f ms)"):format(tostring(slice.label), slice.ms) end
    local line = L.DIAG_FREEZE:format(Clock(), total, table.concat(TopOf(by, 3), ", "),
      #top > 0 and table.concat(top, ", ") or L.DIAG_OUTSIDE)
    local log = DiagLog()
    log[#log + 1] = line
    while #log > DIAG_KEPT do table.remove(log, 1) end
    d.freezes = d.freezes + 1
    Say(line)
  end
  d.prevWin, d.win = d.win, {}
end)
local function DiagStart(quiet)
  if diag then return end
  if watching then Say(L.PERF_BUSY) return end
  if not Available() then Say(L.PERF_NONE) return end
  diag = { started = GetTime(), names = Loaded(), sum = {}, peak = {}, frames = 0, freezes = 0, win = {}, prevWin = {} }
  pcall(TimeParts, diag)
  if ns.sv then
    if not ns.sv.perfDiag then ns.sv.perfDiagLog = {} ; ns.sv.perfDiagFrom = Clock() end
    ns.sv.perfDiag = true
  end
  diagFrame:Show()
  DiagButtonState()
  if not quiet then Say(L.DIAG_STARTED:format(DIAG_SLOW)) end
end
local function DiagStop()
  local d = diag
  diag = nil
  diagFrame:Hide()
  if ns.sv then ns.sv.perfDiag = nil end
  DiagButtonState()
  if not d then return end
  UntimeParts(d)
  local out = {}
  out[#out + 1] = L.DIAG_REPORT_HEAD:format(ns.sv and ns.sv.perfDiagFrom or "?", Clock(), d.frames, math.floor(GetTime() - d.started + .5), DIAG_SLOW)
  local log = DiagLog()
  out[#out + 1] = ""
  out[#out + 1] = L.DIAG_REPORT_FREEZES:format(#log)
  for _, line in ipairs(log) do out[#out + 1] = "  " .. line end
  out[#out + 1] = ""
  out[#out + 1] = L.DIAG_REPORT_ADDONS
  local names = {}
  for name in pairs(d.peak) do names[#names + 1] = name end
  table.sort(names, function(a, b) return (d.sum[a] or 0) > (d.sum[b] or 0) end)
  for i = 1, math.min(12, #names) do
    local name = names[i]
    out[#out + 1] = ("  %s: %.0f ms in all, %.2f ms a frame, its worst frame %.1f ms"):format(name, d.sum[name] or 0,
      (d.sum[name] or 0) / math.max(1, d.frames), d.peak[name] or 0)
  end
  out[#out + 1] = ""
  out[#out + 1] = L.DIAG_REPORT_PARTS
  local list, timedAll = {}, 0
  for key, part in pairs(d.parts or {}) do timedAll = timedAll + part.total list[#list + 1] = { key = key, part = part } end
  table.sort(list, function(a, b) return a.part.worst > b.part.worst end)
  for i = 1, math.min(15, #list) do
    local x = list[i]
    if x.part.worst >= 1 then
      out[#out + 1] = ("  %s: worst %.1f ms, %d over %d ms, %d calls, %.0f ms in all"):format(x.key, x.part.worst, x.part.slow, SLOW, x.part.calls, x.part.total)
    end
  end
  local all = d.sum[ADDON] or 0
  out[#out + 1] = "  " .. L.PERF_PART_REST:format(all, timedAll, math.max(0, all - timedAll))
  local worst = ns.Sync and ns.Sync.jobWorst
  if type(worst) == "table" and next(worst) then
    local list2 = {}
    for label, ms in pairs(worst) do list2[#list2 + 1] = { label, ms } end
    table.sort(list2, function(a, b) return a[2] > b[2] end)
    local bits = {}
    for i = 1, math.min(8, #list2) do bits[i] = ("%s %.0f ms"):format(list2[i][1], list2[i][2]) end
    out[#out + 1] = "  sync, its longest job in one frame: " .. table.concat(bits, ", ")
  end
  local text = table.concat(out, "\n")
  Say(L.DIAG_STOPPED:format(#log))
  if ns.ShowCopyText then ns:ShowCopyText(L.DIAG_TITLE, nil, text) end
  return text
end
local function DiagToggle() if diag then DiagStop() else DiagStart() end end
local function DiagButton()
  if diagButton then return diagButton end
  local b = CreateFrame("Button", "ClaraDiagButton", UIParent, "UIPanelButtonTemplate")
  b:SetSize(112, 24)
  b:SetFrameStrata("HIGH")
  b:SetMovable(true)
  b:SetClampedToScreen(true)
  b:RegisterForDrag("LeftButton")
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local pos = ns.sv and ns.sv.perfDiagPos
  if type(pos) == "table" and pos[1] then b:SetPoint(pos[1], UIParent, pos[1], pos[2] or 0, pos[3] or 0) else b:SetPoint("TOP", UIParent, "TOP", 0, -120) end
  b:SetScript("OnDragStart", b.StartMoving)
  b:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, _, x, y = self:GetPoint(1)
    if ns.sv then ns.sv.perfDiagPos = { p, x, y } end
  end)
  b:SetScript("OnClick", function(_, button)
    if button == "RightButton" then
      if diag then DiagStop() end
      b:Hide()
      if ns.sv then ns.sv.perfDiagButton = nil end
      return
    end
    DiagToggle()
  end)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:SetText(L.DIAG_TITLE)
    GameTooltip:AddLine(L.DIAG_TIP, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  diagButton = b
  DiagButtonState()
  return b
end
function ns.DiagCommand(arg)
  arg = type(arg) == "string" and arg:lower() or ""
  if arg == "on" then DiagButton():Show() DiagStart()
  elseif arg == "off" then DiagStop()
  else
    DiagButton():Show()
    if ns.sv then ns.sv.perfDiagButton = true end
    Say(L.DIAG_SHOWN)
  end
end
ns.DiagStop, ns.DiagFrame, ns.DiagRunning = DiagStop, diagFrame, function() return diag end -- (for the tests)
-- (through a reload: the button and the diagnostic as they were, a few seconds after the world appears)
local diagLogin = CreateFrame("Frame")
diagLogin:RegisterEvent("PLAYER_ENTERING_WORLD")
diagLogin:SetScript("OnEvent", function(self)
  self:UnregisterAllEvents()
  local sv = ns.sv
  if not sv then return end
  if sv.perfDiagButton or sv.perfDiag then DiagButton():Show() end
  if sv.perfDiag and C_Timer and C_Timer.After then C_Timer.After(3, function() DiagStart(true) if diag then Say(L.DIAG_GOES_ON) end end) end
end)
