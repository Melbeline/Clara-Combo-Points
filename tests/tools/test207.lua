-- The typing bar's "black square" (ChatFocus.lua): Clara writes nothing into the bar; it only looks at each line sent,
-- as WoW Forever's own chat bar hands it to addons (EventRegistry "ChatFrame.OnEditBoxPreSendText", the bar itself,
-- Blizzard_ChatFrameBase/Shared/ChatFrameEditBox.lua), and names what the bar would show as a blank that can't be
-- taken away: a no-break space, a wide space, a broken character; something unseen after the cursor; the Windows
-- input method still composing. Once a session for each, a line in the chat; /cl chat shows the last three lines.
-- Nothing changed in the text sent.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

-- WoW Forever's EventRegistry (CallbackRegistry: func(owner, ...))
local callbacks = {}
EventRegistry = {
  RegisterCallback = function(self, event, func, owner) callbacks[event] = callbacks[event] or {}; table.insert(callbacks[event], { func, owner }) end,
  TriggerEvent = function(self, event, ...) for _, c in ipairs(callbacks[event] or {}) do c[1](c[2], ...) end end,
}

M.now = 1000
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints")
M.Fire("PLAYER_LOGIN")
M.Tick()

check(callbacks["ChatFrame.OnEditBoxPreSendText"] and #callbacks["ChatFrame.OnEditBoxPreSendText"] == 1,
  "listening to the bar's send (ChatFrame.OnEditBoxPreSendText)")

-- the bar, as the game's: its text, its cursor, the input method
local function Bar(text, cursor, ime)
  local b = { text = text, set = 0 }
  function b:GetText() return self.text end
  function b:SetText(t) self.set = self.set + 1; self.text = t end
  function b:Insert() self.set = self.set + 1 end
  function b:GetCursorPosition() return cursor or #self.text end
  function b:IsInIMECompositionMode() return ime == true end
  function b:GetName() return "ChatFrame1EditBox" end
  function b:GetFont() return "Fonts\\FRIZQT__.TTF", 14, "" end
  return b
end
local function Send(b) EventRegistry:TriggerEvent("ChatFrame.OnEditBoxPreSendText", b) end
local function Said(pat) for _, l in ipairs(M.chat) do if l:find(pat, 1, true) then return true end end return false end
local function Report() local t = ns:ChatBarReport() return table.concat(t, "\n") end

out("== the characters the bar shows as a blank")
local odd = ns.ChatBarOdd("hi\194\160you")
check(#odd == 1 and odd[1][1] == 0xA0 and odd[1][2] == 3, "a no-break space (U+00A0) at byte 3")
odd = ns.ChatBarOdd("a\227\128\128b\226\128\175c")
check(#odd == 2 and odd[1][1] == 0x3000 and odd[2][1] == 0x202F, "a wide space (U+3000) and a narrow no-break space (U+202F)")
odd = ns.ChatBarOdd("caf\195")
check(#odd == 1 and odd[1][1] == -1 and odd[1][2] == 4, "a broken character (a lone first byte) at the end")
check(#ns.ChatBarOdd("Écoute, ça va ? à demain") == 0, "French accents: nothing odd")
check(#ns.ChatBarOdd("|cffff0000rouge|r |Hitem:6948|h[Hearthstone]|h") == 0, "colours and links: nothing odd")

out("== unseen after the cursor")
check(ns.ChatBarUnseenAfter("hello", 5) == nil, "cursor at the end: nothing")
check(ns.ChatBarUnseenAfter("hello world", 5) == nil, "a word after the cursor (seen): nothing")
check(ns.ChatBarUnseenAfter("hello|r", 5) == "|r", "a lone colour end after the cursor: unseen")
check(ns.ChatBarUnseenAfter("hi \194\160", 2) == " \194\160", "a space and a no-break space after it: unseen")
check(ns.ChatBarUnseenAfter("hi", nil) == nil, "no cursor known: nothing")

out("== a line sent with a no-break space: said once, the line untouched")
M.chat = {}
local b = Bar("salut\194\160toi")
Send(b)
check(Said("no-break space") and Said("U+00A0"), "said in the chat: the no-break space (U+00A0)")
check(b.set == 0 and b.text == "salut\194\160toi", "the text sent untouched")
M.chat = {}
Send(Bar("encore\194\160un"))
check(not Said("no-break space"), "a second time in the session: not said again")
local r = Report()
check(r:find("blank characters: a no-break space (U+00A0) at 6", 1, true) ~= nil, "/cl chat: where it was (byte 6)")
check(r:find("around the first: salut<C2><A0>toi", 1, true) ~= nil or r:find("encore<C2><A0>un", 1, true) ~= nil,
  "/cl chat: the text around it, the odd bytes shown")

out("== something unseen after the cursor, the input method composing")
M.chat = {}
Send(Bar("bonjour|r", 7))
check(Said("after the cursor") or Said("|r") or Said("||r"), "said: something unseen after the cursor")
M.chat = {}
Send(Bar("bonjour", 7, true))
check(Said("Windows was still composing"), "said: the input method was still composing")

out("== an ordinary line: nothing said, kept in /cl chat")
M.chat = {}
Send(Bar("Écoute, ça va ?"))
check(#M.chat == 0, "nothing said")
r = Report()
check(r:find("line sent 1 (", 1, true) ~= nil and r:find("15 bytes", 1, true) == nil and r:find("bytes", 1, true) ~= nil,
  "/cl chat: the last line sent listed")
local n = 0 for _ in r:gmatch("line sent %d") do n = n + 1 end
check(n == 3, "only the last three lines kept: " .. n)
check(r:find("chat bar keeps the keyboard (Clara)", 1, true) ~= nil, "/cl chat: whether Clara keeps the keyboard in the bar")

out("== nothing broken by an odd bar")
local okA = pcall(Send, {})
local okB = pcall(Send, nil)
local okC = pcall(Send, Bar(""))
check(okA and okB and okC, "a bar without text, none, an empty line: no error")

out("== /cl chat holds the typing bar part")
local okR, lines = pcall(ns.ChatReport, ns)
local whole = okR and type(lines) == "table" and table.concat(lines, "\n") or (okR and tostring(lines) or "")
check(okR, "/cl chat's report runs: " .. tostring(okR and "" or lines))
check(whole == "" or whole:find("line sent", 1, true) ~= nil or whole:find("lines sent", 1, true) ~= nil,
  "the lines sent shown in it")

out("")
out(fails .. " failure(s)")
