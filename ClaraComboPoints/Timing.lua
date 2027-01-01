-- Clara Combo Points - Clara's own timers and hooks, timed while /cl perf or /cl diag watches. Each file of Clara's
-- takes C_Timer and hooksecurefunc from here (a local at its top, ClaraTimerProxy / ClaraHookProxy): the game's own,
-- untouched, for every other addon and for the game. Nothing timed while nothing watches (a plain pass, no cost but a
-- call); while it watches, each of Clara's timers set then and each of its hooks timed, by the file and line that set it.
local real, realHook = C_Timer, hooksecurefunc
local T = { on = false }
ClaraTiming = T

local function Where(level)
  local s = debugstack and debugstack(level, 1, 0) or ""
  local file, line = s:match("AddOns[/\\]ClaraComboPoints[/\\]([^:\"%]]+)[\"%]]*:(%d+)")
  return file and (file .. ":" .. line) or "?"
end
local function Timed(key, fn)
  if type(fn) ~= "function" then return fn end
  return function(...)
    if not (T.on and T.Add and debugprofilestop) then return fn(...) end
    local t0 = debugprofilestop()
    fn(...)
    T.Add(key, debugprofilestop() - t0)
  end
end
T.Where = Where

if type(real) == "table" then
  ClaraTimerProxy = setmetatable({
    After = function(delay, fn) return real.After(delay, T.on and Timed(Where(3) .. " timer", fn) or fn) end,
    NewTimer = function(delay, fn, ...) return real.NewTimer(delay, T.on and Timed(Where(3) .. " timer", fn) or fn, ...) end,
    -- (a ticker lasts: always ready to be timed, its place read once)
    NewTicker = function(delay, fn, ...) return real.NewTicker(delay, Timed(Where(3) .. " ticker", fn), ...) end,
  }, { __index = real })
end
if type(realHook) == "function" then
  ClaraHookProxy = function(a, b, c)
    if type(a) == "table" or (c ~= nil and type(a) ~= "string") then
      return realHook(a, b, Timed(Where(3) .. " hook " .. tostring(b), c))
    end
    return realHook(a, Timed(Where(3) .. " hook " .. tostring(a), b))
  end
end
