-- /cl perf (Perf.lua), Clara's own parts: while it watches, each frame Clara made with an OnEvent or OnUpdate script
-- timed (by event), then given back as it was; in the chat after the addons: Clara's slowest parts (their worst call,
-- when, their calls), and Clara's time outside them (its timers and hooks). The game's protected frames left alone,
-- other addons' frames too.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
local said = {}
local oldPrint = print
print = function(...) local t = {} for i = 1, select("#", ...) do t[i] = tostring((select(i, ...))) end said[#said + 1] = table.concat(t, " ") end
local ns = {}
S.class = "PRIEST"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
if not ns.PerfWatching then print = oldPrint; out("(no parts in this version)"); out(""); out("0 failure(s)"); return 0 end
local times = {}
C_AddOnProfiler = { IsEnabled = function() return true end, GetAddOnMetric = function(name, metric) return metric == 3 and times[name] or 0 end }
local names = { "ClaraComboPoints", "Questie" }
C_AddOns.GetNumAddOns = function() return #names end
C_AddOns.GetAddOnInfo = function(i) return names[i] end
C_AddOns.IsAddOnLoaded = function(i) return true end
local now = 100
GetTime = function() return now end
local clock = 0
debugprofilestop = function() return clock end
-- (frames: two of Clara's, one protected of Clara's, one of another addon)
local function Made(src, protected)
  local f = CreateFrame("Frame")
  f.GetSourceLocation = function() return src end
  f.IsProtected = function() return protected end
  return f
end
local friends = Made("Interface/AddOns/ClaraComboPoints/AltFriends.lua:2850")
local slowSeen
local function friendsEvent(self, event) clock = clock + (event == "CHAT_MSG_SYSTEM" and 240 or 0.5); slowSeen = event end
friends:SetScript("OnEvent", friendsEvent)
local ticker = Made("Interface/AddOns/ClaraComboPoints/UnitScan.lua:40")
local tickerUpdate = function() clock = clock + 2 end
ticker:SetScript("OnUpdate", tickerUpdate)
local secure = Made("Interface/AddOns/ClaraComboPoints/TargetMacro.lua:10", true)
local secureEvent = function() end
secure:SetScript("OnEvent", secureEvent)
local other = Made("Interface/AddOns/Questie/Questie.lua:5")
local otherEvent = function() clock = clock + 50 end
other:SetScript("OnEvent", otherEvent)
local list = { friends, ticker, secure, other }
EnumerateFrames = function(f)
  if not f then return list[1] end
  for i, x in ipairs(list) do if x == f then return list[i + 1] end end
end

SlashCmdList.CLARACOMBOPOINTS("perf 10")
check(friends:GetScript("OnEvent") ~= friendsEvent and ticker:GetScript("OnUpdate") ~= tickerUpdate, "Clara's frames timed")
check(secure:GetScript("OnEvent") == secureEvent and other:GetScript("OnEvent") == otherEvent, "a protected frame and another addon's left alone")
local up = ns.PerfFrame:GetScript("OnUpdate")
now = 103
friends:GetScript("OnEvent")(friends, "GROUP_ROSTER_UPDATE")
friends:GetScript("OnEvent")(friends, "CHAT_MSG_SYSTEM", "x")
check(slowSeen == "CHAT_MSG_SYSTEM", "the script still run, with its arguments")
ticker:GetScript("OnUpdate")(ticker, 0.1)
times = { ClaraComboPoints = 250 }; up(ns.PerfFrame)
now = 104; times = { ClaraComboPoints = 30 }; up(ns.PerfFrame) -- (30 ms outside its frames: a timer, a hook)
now = 111; times = {}; up(ns.PerfFrame)
local all = table.concat(said, "\n")
check(all:find("Clara, AltFriends.lua:2850 CHAT_MSG_SYSTEM: its worst call 240.0 ms (at 3.0 s), 1 over 5 ms, 1 calls, 240 ms in all", 1, true) ~= nil,
  "the slowest part first, its event, when")
local a1, a2 = all:find("AltFriends.lua:2850 CHAT_MSG_SYSTEM", 1, true), all:find("UnitScan.lua:40 OnUpdate: its worst call 2.0 ms", 1, true)
check(a1 and a2 and a1 < a2, "then the next")
check(all:find("GROUP_ROSTER_UPDATE", 1, true) == nil, "a part under 1 ms not listed")
check(all:find("Clara in all: 280 ms; in these parts: 242 ms; in its timers and hooks (not by part): 38 ms", 1, true) ~= nil,
  "Clara's time outside its frames: " .. tostring(all:match("Clara in all[^\n]*")))
check(friends:GetScript("OnEvent") == friendsEvent and ticker:GetScript("OnUpdate") == tickerUpdate, "done: the scripts given back as they were")
check(ns.PerfWatching() == nil, "stopped")
print = oldPrint
out("")
out(fails .. " failure(s)")
return fails
