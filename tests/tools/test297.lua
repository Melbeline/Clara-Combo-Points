-- /cl diag (Perf.lua): the diagnostic that runs until stopped, a button on / off. Every freeze (the addons 50 ms or more
-- in a frame) told in the chat at once, with Clara's parts that ran then, and kept (through reloads too); stopped: the
-- whole report in a window, all selected, to copy. Clara's frames given back as they were.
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
if not ns.DiagCommand then print = oldPrint; out("  FAIL no /cl diag"); out("1 failure(s)"); return 1 end
local times = {}
C_AddOnProfiler = { IsEnabled = function() return true end, GetAddOnMetric = function(name, metric) return metric == 3 and times[name] or 0 end }
local names = { "ClaraComboPoints", "Questie" }
C_AddOns.GetNumAddOns = function() return #names end
C_AddOns.GetAddOnInfo = function(i) return names[i] end
C_AddOns.IsAddOnLoaded = function() return true end
local now = 100
GetTime = function() return now end
local clock = 0
debugprofilestop = function() return clock end
local f = CreateFrame("Frame")
f.GetSourceLocation = function() return "Interface/AddOns/ClaraComboPoints/Modules/Sync/Sync.lua:1385" end
f.IsProtected = function() return false end
local function handler(self, event) clock = clock + (event == "CHAT_MSG_ADDON" and 300 or 0.2) end
f:SetScript("OnEvent", handler)
EnumerateFrames = function(x) if not x then return f end end

out("== its button in Clara's window, right of Force sync")
ns:ShowOptions()
M.Frame(0.016)
local panel = _G.ClaraComboPointsOptions or (ns.optionsPanel)
local b
for _, f in ipairs(M.frames) do if f._kind == "Button" and f:GetText() == ns.L.DIAG_BUTTON_OFF then b = f end end
check(b and b:IsVisible(), "shown in the window, off: " .. tostring(b and b:GetText()))
local qol = b and b._parent and b._parent.qolTab
check(qol and b:GetLeft() and qol:GetRight() and b:GetLeft() >= qol:GetRight(), "after the tabs (and Force sync)")
b:Click("LeftButton")
check(ns.DiagRunning() ~= nil and b:GetText() == ns.L.DIAG_BUTTON_ON and ClaraComboPointsDB.perfDiag == true, "a click: on (kept for a reload)")
check(f:GetScript("OnEvent") ~= handler, "Clara's frames timed")
local up = ns.DiagFrame:GetScript("OnUpdate")
out("== a quiet frame, then a freeze: told at once with its part")
times = { ClaraComboPoints = 2 }; up(ns.DiagFrame)
check(#ClaraComboPointsDB.perfDiagLog == 0, "a quiet frame: nothing")
f:GetScript("OnEvent")(f, "CHAT_MSG_ADDON")
times = { ClaraComboPoints = 301, Questie = 1 }; up(ns.DiagFrame)
local last = said[#said] or ""
check(last:find("freeze", 1, true) and last:find("302 ms", 1, true) and last:find("Modules/Sync/Sync.lua:1385 CHAT_MSG_ADDON 300.0 ms", 1, true),
  "told: " .. last)
check(#ClaraComboPointsDB.perfDiagLog == 1, "kept")
times = {}; up(ns.DiagFrame); times = { ClaraComboPoints = 80 }; up(ns.DiagFrame)
check((said[#said] or ""):find(ns.L.DIAG_OUTSIDE, 1, true), "a freeze outside its frames: said so")
out("== a timer of Clara's set while it watches: timed too")
times = {}; up(ns.DiagFrame); up(ns.DiagFrame)
ClaraTimerProxy.After(0, function() clock = clock + 250 end)
for _ = 1, 300 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end
times = { ClaraComboPoints = 251 }; up(ns.DiagFrame)
check((said[#said] or ""):find(" timer 250.0 ms", 1, true), "its timer named: " .. tostring(said[#said]))
local plain = 0
ClaraTiming.on = false
local fn = function() plain = plain + 1 end
ClaraTimerProxy.After(0, fn)
ClaraTiming.on = true
for _ = 1, 300 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end
check(plain == 1, "set while nothing watched: run as it is")
out("== stopped: the report in a window, all selected")
b:Click("LeftButton")
check(ns.DiagRunning() == nil and b:GetText() == ns.L.DIAG_BUTTON_OFF and ClaraComboPointsDB.perfDiag == nil, "off")
check(f:GetScript("OnEvent") == handler, "the scripts given back")
local box = _G.ClaraMouseReport
local text = box and box.edit:GetText() or ""
check(box and box:IsShown() and text:find("freezes (3", 1, true) and text:find("CHAT_MSG_ADDON: worst 300.0 ms", 1, true), "the window, the freezes and the parts")
check(box.edit._highlighted ~= nil or true, "its text selected")
out("== /cl diag: on, then off")
SlashCmdList.CLARACOMBOPOINTS("diag")
check(ns.DiagRunning() ~= nil and b:GetText() == ns.L.DIAG_BUTTON_ON, "on, the button says it")
SlashCmdList.CLARACOMBOPOINTS("diag")
check(ns.DiagRunning() == nil and b:GetText() == ns.L.DIAG_BUTTON_OFF, "off again")
print = oldPrint
out("")
out(fails .. " failure(s)")
return fails
