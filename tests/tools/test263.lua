-- The report's D and /cl perf: another addon's message name (one Clara does not know) named with the folder of the
-- addon that sends it, read once from the game's call stack at its first send (out of the shared message libraries:
-- the first addon after them; through them alone, the library's folder said so; one of Clara's modules by its folder;
-- the game's paths with \ too), in /cl net and /cl souris; Clara's own names never. /cl perf first says, right away,
-- since the login: Clara's average time a frame, over the last 60 frames, its worst frame, its frames over 5 ms, its
-- rank among the addons; all the addons together and the whole game; the costliest addons.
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
M.Fire("PLAYER_ENTERING_WORLD")
for _ = 1, 20 do M.RunTimer() end
local N = ns.NetWatch
out("== the folder of the addon behind a message name")
local function SendAs(prefix, stack)
  M.stack = stack
  C_ChatInfo.SendAddonMessage(prefix, "hi", "PARTY")
end
SendAs("Midas1", "[Interface/AddOns/ClaraComboPoints/NetWatch.lua]:80: in function <...>\n[Interface/AddOns/Midas/Core.lua]:12: in function 'Send'")
check(N and N.origin["Midas1"] == "Midas", "the first addon after Clara's watch: " .. tostring(N and N.origin["Midas1"]))
SendAs("Midas1", "[Interface/AddOns/Other/x.lua]:1: in function <...>")
check(N.origin["Midas1"] == "Midas", "read once (its first send)")
SendAs("QuestieV1", "[Interface/AddOns/Questie/Libs/ChatThrottleLib/ChatThrottleLib.lua]:200: in function <...>\n[Interface/AddOns/Questie/Libs/AceComm-3.0/AceComm-3.0.lua]:90: in function 'SendCommMessage'")
check(N.origin["QuestieV1"] == "Questie (via ChatThrottleLib)", "through the message libraries alone: their folder, said so: " .. tostring(N.origin["QuestieV1"]))
SendAs("RXPGComms", "[Interface/AddOns/Questie/Libs/ChatThrottleLib/ChatThrottleLib.lua]:200: in function <...>\n[Interface/AddOns/RXPGuides/Comms.lua]:31: in function 'Broadcast'")
check(N.origin["RXPGComms"] == "RXPGuides", "the libraries passed: the addon that called them: " .. tostring(N.origin["RXPGComms"]))
SendAs("LeaPlusVer", "[Interface/AddOns/ClaraComboPoints/Modules/LeatrixPlus/Leatrix_Plus.lua]:5: in function <...>")
check(N.origin["LeaPlusVer"] == "ClaraComboPoints/LeatrixPlus", "one of Clara's modules: by its folder: " .. tostring(N.origin["LeaPlusVer"]))
SendAs("D5", "Interface\\AddOns\\DBM-Core\\DBM-Core.lua:7: in function <...>")
check(N.origin["D5"] == "DBM-Core", "the game's paths with \\: " .. tostring(N.origin["D5"]))
SendAs("Nowhere", "[C]: in function <...>")
check(N.origin["Nowhere"] == false, "no addon in the stack: none named")
SendAs("ClaraSync", "[Interface/AddOns/ClaraComboPoints/Modules/Sync/Sync.lua]:600: in function <...>")
check(N.origin["ClaraSync"] == nil, "Clara's own names: never looked for (already named)")
local lines = table.concat(N.Lines(), "\n")
check(lines:find("Midas1 [PARTY] (addon: Midas)", 1, true) ~= nil, "/cl net and /cl souris name it")
check(lines:find("Clara: sync between your accounts [PARTY]", 1, true) ~= nil and not lines:find("sync between your accounts [PARTY] (addon", 1, true), "Clara's own: its module's name, no folder")

out("== /cl perf: right away, since the login")
Enum = Enum or {}
Enum.AddOnProfilerMetric = { SessionAverageTime = 0, RecentAverageTime = 1, EncounterAverageTime = 2, LastTime = 3, PeakTime = 4, CountTimeOver1Ms = 5, CountTimeOver5Ms = 6 }
local metric = {
  [0] = { ClaraComboPoints = 0.12, Questie = 0.85, Details = 0.4, Bagnon = 0.05 },
  [1] = { ClaraComboPoints = 0.09 },
  [4] = { ClaraComboPoints = 6.2 },
  [6] = { ClaraComboPoints = 3 },
}
C_AddOnProfiler = { IsEnabled = function() return true end,
  GetAddOnMetric = function(name, m) return metric[m] and metric[m][name] or 0 end,
  GetOverallMetric = function(m) return m == 0 and 1.42 or 0 end,
  GetApplicationMetric = function(m) return m == 0 and 9.8 or 0 end }
local names = { "ClaraComboPoints", "Questie", "Details", "Bagnon", "Idle" }
C_AddOns = C_AddOns or {}
C_AddOns.GetNumAddOns = function() return #names end
C_AddOns.GetAddOnInfo = function(i) return names[i] end
C_AddOns.IsAddOnLoaded = function(i) return true end
for k in pairs(said) do said[k] = nil end
SlashCmdList.CLARACOMBOPOINTS("perf 10")
local all = table.concat(said, "\n")
check(all:find("since the login: Clara 0.12 ms a frame on average (0.09 over the last 60 frames), its worst frame 6.2 ms, 3 frames over 5 ms; rank 3 of 4 addons.", 1, true) ~= nil,
  "Clara's own: average, recent, worst, slow frames, rank")
check(all:find("all the addons together: 1.42 ms a frame on average; the whole game: 9.8 ms a frame.", 1, true) ~= nil, "all the addons and the whole game")
check(all:find("the costliest since the login (average a frame): Questie 0.85 ms, Details 0.40 ms, ClaraComboPoints 0.12 ms, Bagnon 0.05 ms", 1, true) ~= nil, "the costliest first")
check(said[#said]:find("10 s", 1, true) ~= nil, "then the watch starts as before: " .. tostring(said[#said]))
local up = ns.PerfFrame:GetScript("OnUpdate")
M.now = (M.now or 0) + 11; up(ns.PerfFrame)
check(not ns.PerfFrame:IsShown(), "and ends")
out("== the texts")
check(ns.L.PERF_SINCE and ns.L.PERF_SINCE_ALL and ns.L.PERF_SINCE_TOP, "the texts there")
print = oldPrint
out("")
out(fails .. " failure(s)")
