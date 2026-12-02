-- Leatrix Plus's unknown flight times (Clara): kept without any window, each route once (its times averaged), exported
-- to copy grouped by faction and map; "Help contribute flight times" off: none kept. The Farholde Keep - Lakeshire -
-- Stormwind flight in the Alliance's data. The report window closed by a cross.
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
local f = io.open(ADDON_DIR .. "/Modules/LeatrixPlus/Leatrix_Plus.lua", "rb")
if not f then out("(no Leatrix Plus in this version)"); out(""); out("0 failure(s)"); return end
local src = f:read("*a"); f:close()
local a = src:find("\t\t\t-- The flights the database doesn't know", 1, true)
local b = src:find("\t\t\tlocal RememberFlight\n", 1, true)
check(a and b and a < b, "its code found")
local env = setmetatable({ LeaPlusLC = { FlightBarContribute = "On" }, ClaraNS = { sv = {} } }, { __index = _G })
local fn = assert(loadstring("return function() " .. src:sub(a, b - 1) .. " return LogFlight end", "@log"))()
setfenv(fn, env)
local Log = fn()
local route = "0.68:0.68:0.56:0.70:0.43:0.67"
Log("Alliance", 1415, route, '["' .. route .. '"] = 244, -- Farholde Keep, Lakeshire, Stormwind', 244)
Log("Alliance", 1415, route, '["' .. route .. '"] = 246, -- Farholde Keep, Lakeshire, Stormwind', 246)
Log("Alliance", 1415, "0.1:0.2:0.3:0.4", '["0.1:0.2:0.3:0.4"] = 99, -- A, B', 99, 80)
local log = env.ClaraNS.sv.flightLog
local n = 0 for _ in pairs(log) do n = n + 1 end
check(n == 2, "each route once (" .. n .. ")")
local text = env.ClaraNS.FlightLogText()
check(text:find('["' .. route .. '"] = 245, -- Farholde Keep, Lakeshire, Stormwind', 1, true) ~= nil, "its times averaged, ready to paste: " .. text)
check(text:find("Alliance, map 1415:", 1, true) and text:find("(saved 80)", 1, true), "grouped by faction and map; a known flight's other time said")
env.LeaPlusLC.FlightBarContribute = "Off"
Log("Alliance", 1415, "9:9", '["9:9"] = 5, -- X', 5)
check(log["Alliance:1415:9:9"] == nil, "the box unticked: nothing kept")
local w1 = src:find('"ClaraLeaPlusShowFlightTimesScrollFrameTemplate"', 1, true)
local w2 = w1 and src:find("-- Create editbox", w1, true)
local win = w1 and w2 and src:sub(w1, w2) or ""
check(win ~= "" and not win:find('SetText(L["Right-click to close"])', 1, true) and win:find('"UIPanelCloseButton"', 1, true) ~= nil, "the report window: a cross, no right-click message")
check(not src:find('editFrame:Show() end', 1, true), "never shown by itself any more")
local fa = io.open(ADDON_DIR .. "/Modules/LeatrixPlus/Leatrix_Plus_Flight_Alliance.lua", "rb")
local data = fa:read("*a"); fa:close()
check(data:find('["0.68:0.68:0.56:0.70:0.43:0.67"] = 244', 1, true) ~= nil, "Farholde Keep - Lakeshire - Stormwind in the data")
out("")
out(fails .. " failure(s)")
