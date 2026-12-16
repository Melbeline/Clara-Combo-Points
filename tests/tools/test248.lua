-- /cl chat (GameFixes.lua, ns:ChatReport): for the chat's own troubles, read only: each window's lines (held, made,
-- shown), its text fading (the game's: a line untouched for 2 minutes fades out, the newest kept: a window "cut at the
-- top"), the channels joined by number (what /1, /2 write in), and the chat of the session before put back (Leatrix
-- Plus's Restore chat messages): the lines put back, those left out because the game protects them (a community
-- chat's, a Battle.net name: "Unknown" once put back in another session).
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

S.channels = { "General - Elwynn Forest", "Trade - City" }
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
for _ = 1, 3 do if M.timers and #M.timers > 0 then M.RunTimer() end end

local ok, text = pcall(ns.ChatReport, ns)
check(ok and type(text) == "string", "the report made: " .. tostring(ok and "yes" or text))
text = ok and text or ""
check(text:find("channels joined: 1 General - Elwynn Forest, 2 Trade - City", 1, true) ~= nil, "the channels by number")
check(text:find("    lines: held ", 1, true) ~= nil and text:find("fading ", 1, true) ~= nil, "each window's lines and fading")
local leatrix = io.open(ADDON_DIR .. "/Modules/LeatrixPlus/Leatrix_Plus.lua", "rb")
if leatrix then leatrix:close() end
out((text:match("chat history: [^\n]*") or "?")); out((text:match("ChatFrame1:[^\n]*\n[^\n]*\n[^\n]*\n[^\n]*\n[^\n]*\n([^\n]*)") or "?"))
check(text:find("chat history: ", 1, true) ~= nil, "the chat history line (" .. (leatrix and "Leatrix in" or "no Leatrix") .. ")")
S.channels = {}
ok, text = pcall(ns.ChatReport, ns)
check(ok and text:find("channels joined: none", 1, true) ~= nil, "no channel: said so")
check(not ok or not text:find("ERROR", 1, true), "no error in it")
out("")
out(fails .. " failure(s)")
return fails
