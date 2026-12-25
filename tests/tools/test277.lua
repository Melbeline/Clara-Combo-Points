-- The chat watched for an old line coming back (ChatWatch.lua): the newest line of a window carrying a time more than
-- 10 minutes away from the clock, outside the restore of the previous session: kept (when, how, the code that called
-- it, the chat before it), an orange line once, the incident in /cl chat's report.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

S.class = "ROGUE"; S.locale = "enUS"
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
while M.timers and #M.timers > 0 do M.RunTimer() end

-- a window and its history buffer, as the game's (CircularBuffer: index 1 the newest)
local buffer = { list = {} }
function buffer:PushFront(e) table.insert(self.list, 1, e) end
function buffer:ReplaceElements(elements) self.list = {} for i = #elements, 1, -1 do self.list[#self.list + 1] = elements[i] end end
function buffer:GetEntryAtIndex(i) return self.list[i] end
local frame = CreateFrame("Frame", "ClaraWatchTestChat", UIParent)
frame.historyBuffer = buffer
ns.ChatWatchHook(frame, "ChatFrameTest")

local now = date("%H:%M:%S")
local t = date("*t")
local function Stamp(sec)
  sec = (sec + 86400) % 86400
  return ("[%02d:%02d:%02d]"):format(math.floor(sec / 3600), math.floor(sec % 3600 / 60), sec % 60)
end
local nowSec = t.hour * 3600 + t.min * 60 + t.sec
check(ns.ChatLineSeconds("|cff00ff00[23:16:52] [Loot]: x|r") == 83812, "a line's time read, its color aside")
check(not ns.ChatLineOld(Stamp(nowSec - 30) .. " hello") and ns.ChatLineOld(Stamp(nowSec - 4 * 3600) .. " old"), "30 s: new; 4 hours: old")
check(not ns.ChatLineOld("Changed Channel: [3. General]"), "a line with no time: never old")

out("== new lines: nothing")
buffer:PushFront({ message = Stamp(nowSec - 5) .. " [Guild] Salut" })
buffer:PushFront({ message = "Left Channel: [4. Trade - French 43]" })
check(not (ns.sv.chatWatch and ns.sv.chatWatch.incidents), "no incident")

out("== an old line among the newest: kept")
M.stack = "[Interface/AddOns/SomeAddon/Thing.lua]:42: in function <...>"
buffer:PushFront({ message = "|cff00aa00" .. Stamp(nowSec - 5 * 3600) .. " [Loot]: Xxjeanne Darkxx has selected Greed|r" })
M.stack = nil
local list = ns.sv.chatWatch and ns.sv.chatWatch.incidents
check(list and #list == 1 and list[1].how == "PushFront" and list[1].window == "ChatFrameTest", "the incident: the window, how it came")
check(list and list[1].stack:find("SomeAddon/Thing.lua", 1, true) ~= nil, "the code that called it")
check(list and list[1].ops[#list[1].ops]:find("Xxjeanne", 1, true) and list[1].ops[#list[1].ops - 1]:find("Left Channel", 1, true), "the chat before it")
while M.timers and #M.timers > 0 do M.RunTimer() end
local said = 0
for _, l in ipairs(M.chat or {}) do if tostring(l):find("old line just came back", 1, true) then said = said + 1 end end
check(said == 1, "told once by an orange line (" .. said .. ")")

out("== the lines replaced with an old one first: kept too")
buffer:ReplaceElements({ { message = Stamp(nowSec - 10) .. " a" }, { message = Stamp(nowSec - 8 * 3600) .. " older again" } })
check(#ns.sv.chatWatch.incidents == 2 and ns.sv.chatWatch.incidents[1].how == "ReplaceElements", "via ReplaceElements, the newest first")

out("== while the previous session is put back: not an incident")
ns.ChatRestoring = true
buffer:PushFront({ message = Stamp(nowSec - 6 * 3600) .. " restored" })
ns.ChatRestoring = nil
check(#ns.sv.chatWatch.incidents == 2, "the restore's lines left alone")

out("== /cl chat: the incidents in its report")
local text = ns:ChatReport()
check(text:find("old lines come back: 2 seen", 1, true) and text:find("SomeAddon/Thing.lua", 1, true) and text:find("Xxjeanne", 1, true), "in the report")
out("")
out(fails .. " failure(s)")
