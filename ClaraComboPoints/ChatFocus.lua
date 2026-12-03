-- Clara Combo Points - the chat's typing bar as in WoW Classic 1.15.9: opened (Enter), it keeps the keyboard until
-- the message is sent (Enter) or dropped (Escape); a left click anywhere else (the world, a window, a button) no
-- longer takes it away. The game lets go of the keyboard at each left click outside the box that has it
-- (EventImplementation.lua, ClearCurrentKeyboardFocus), unless that box has a "sticky" focus; a chat typing bar asks
-- the frames registered with ChatFrameUtil.RegisterForStickyFocus (the game's own way: its dressing room is one).
-- This one is registered while the setting is on, and keeps it whenever a chat typing bar has the keyboard. A click
-- in another typing box still moves the keyboard there (the game does that itself). On by default; its box on
-- Clara's page. Off: unregistered, the game's own way back at once.

local ADDON, ns = ...

function ns:ChatKeepsFocus() return not self.sv or self.sv.chatKeepsFocus ~= false end

local keeper = {}
-- (asked only while a chat typing bar has the keyboard; true for any of them: never a half answer that would let the
-- game drop the keyboard from code it then counts as ours)
function keeper:HasStickyFocus()
  local focus = GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus()
  return focus ~= nil and type(focus) == "table" and focus.chatFrame ~= nil
end
ns.ChatFocusKeeper = keeper

local registered = false
local function Apply()
  local util = ChatFrameUtil
  if not (util and util.RegisterForStickyFocus and util.UnregisterForStickyFocus) then return end
  local want = ns:ChatKeepsFocus()
  if want and not registered then
    util.RegisterForStickyFocus(keeper)
    registered = true
  elseif not want and registered then
    util.UnregisterForStickyFocus(keeper)
    registered = false
  end
end
ns.ApplyChatFocus = Apply

function ns:SetChatKeepsFocus(on)
  if not self.sv then return end
  if on then self.sv.chatKeepsFocus = nil else self.sv.chatKeepsFocus = false end
  Apply()
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self)
  self:UnregisterEvent("PLAYER_LOGIN")
  Apply()
end)

-- What the chat's typing bar held as each line went out (the game's own signal, just before it reads the text): read
-- only, never a change to the bar. A blank in the bar that the Backspace key does not take is one of three things: a
-- character the chat's font draws as an empty space (a no-break space, a full-width space...), something unseen after
-- the cursor (the cursor drawn past it, never going behind it), or a character Windows is still composing at the cursor
-- (an accent key, the emoji panel, text suggestions, another keyboard language). The line sent says which: once a
-- session for each, a line in the chat names it; /cl chat shows the last three lines sent (their length, the cursor,
-- the odd characters and where; the text itself only around what was found).
local secret = issecretvalue or function() return false end
local sent, told = {}, {}

local function Raw(s) return (s:gsub("|", "||"):gsub("[^\32-\126]", function(c) return ("<%02X>"):format(c:byte()) end)) end

local NAMED = { [0xA0] = "CHATBAR_NBSP", [0x202F] = "CHATBAR_NNBSP", [0x3000] = "CHATBAR_WIDE" }
local function Odd(cp)
  return cp < 32 or cp == 0x7F or cp == 0xA0 or cp == 0xAD or (cp >= 0x2000 and cp <= 0x200F)
    or (cp >= 0x2028 and cp <= 0x202F) or (cp >= 0x205F and cp <= 0x206F) or cp == 0x3000 or cp == 0xFEFF or cp == 0xFFFD
end

-- The characters of a line the bar shows as nothing or a blank: { code, byte position }; a broken character as -1
function ns.ChatBarOdd(s)
  local found, i, n = {}, 1, #s
  while i <= n do
    local b = s:byte(i)
    local len = b < 0x80 and 1 or (b >= 0xC2 and b <= 0xDF) and 2 or (b >= 0xE0 and b <= 0xEF) and 3
      or (b >= 0xF0 and b <= 0xF4) and 4 or nil
    local cp = len and (len == 1 and b or b % (len == 2 and 0x20 or len == 3 and 0x10 or 0x08))
    for k = 1, (len or 1) - 1 do
      local c = s:byte(i + k)
      if not c or c < 0x80 or c > 0xBF then cp = nil break end
      cp = cp * 64 + (c - 0x80)
    end
    if not cp then found[#found + 1] = { -1, i }; i = i + 1
    else
      if Odd(cp) then found[#found + 1] = { cp, i } end
      i = i + len
    end
  end
  return found
end

-- What follows the cursor when nothing of it shows (codes, a picture, a link without a name...), or nil
function ns.ChatBarUnseenAfter(text, cursor)
  if type(cursor) ~= "number" or cursor >= #text then return nil end
  local tail = text:sub(cursor + 1)
  local seen = tail:gsub("||", "x"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", "")
    :gsub("|K.-|k", ""):gsub("|H.-|h", ""):gsub("|h", "")
  seen = seen:gsub("[%s\194\160]", ""):gsub("\226\128[\128-\143\168-\175]", ""):gsub("\227\128\128", ""):gsub("\239\187\191", "")
  if seen ~= "" then return nil end
  return tail
end

local function Name(cp)
  if cp == -1 then return "a broken character" end
  local key, L = NAMED[cp], ns.L
  local code = ("U+%04X"):format(cp)
  return key and L and L[key] and (L[key] .. " (" .. code .. ")") or code
end

local function Tell(kind, text)
  if told[kind] then return end
  told[kind] = true
  if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99Clara|r: " .. text) end
end

local function Font(box)
  local ok, file, size, flags = pcall(box.GetFont, box)
  if not ok or secret(file) then return "?" end
  return ("%s %s %s"):format(tostring(file):match("[^\\/]+$") or tostring(file), tostring(size and math.floor(size + .5)),
    tostring(flags ~= "" and flags or "-"))
end

local function OnSend(_, box)
  if type(box) ~= "table" or type(box.GetText) ~= "function" then return end
  local ok, text = pcall(box.GetText, box)
  if not ok or type(text) ~= "string" or secret(text) or text == "" then return end
  local okC, cursor = pcall(box.GetCursorPosition, box)
  if not okC or type(cursor) ~= "number" or secret(cursor) then cursor = nil end
  local okI, ime = false, nil
  if box.IsInIMECompositionMode then okI, ime = pcall(box.IsInIMECompositionMode, box) end
  ime = okI and ime == true and not secret(ime)
  local odd = ns.ChatBarOdd(text)
  local after = ns.ChatBarUnseenAfter(text, cursor)
  local snap = { at = date and date("%H:%M:%S") or "", bar = box.GetName and box:GetName() or "?", len = #text,
    cursor = cursor, ime = ime, font = Font(box), chatFont = ChatFontNormal and Font(ChatFontNormal) or "?" }
  if #odd > 0 then
    local names = {}
    for k, o in ipairs(odd) do
      if k > 4 then names[#names + 1] = "..." break end
      names[#names + 1] = ("%s at %d"):format(Name(o[1]), o[2])
    end
    snap.odd = table.concat(names, ", ")
    local o = odd[1]
    snap.around = Raw(text:sub(math.max(1, o[2] - 12), o[2] + 12))
    local L = ns.L
    if L and L.CHATBAR_ODD then Tell("odd", L.CHATBAR_ODD:format(Name(o[1]))) end
  end
  if after then
    snap.after = Raw(after)
    local L = ns.L
    if L and L.CHATBAR_HIDDEN then Tell("after", L.CHATBAR_HIDDEN:format(Raw(after):sub(1, 40))) end
  end
  if ime then
    local L = ns.L
    if L and L.CHATBAR_IME then Tell("ime", L.CHATBAR_IME) end
  end
  table.insert(sent, 1, snap)
  sent[4] = nil
end

-- For /cl chat: the bar that has the keyboard as it stands, then the last lines sent
function ns:ChatBarReport()
  local out = {}
  local focus = GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus()
  local box = type(focus) == "table" and focus.chatFrame and focus or nil
  box = box or (ChatFrameUtil and ChatFrameUtil.GetActiveWindow and ChatFrameUtil.GetActiveWindow()) or ChatFrame1EditBox
  if type(box) == "table" and box.GetText then
    local okI, l, r = pcall(box.GetTextInsets, box)
    local okIme, ime = false, nil
    if box.IsInIMECompositionMode then okIme, ime = pcall(box.IsInIMECompositionMode, box) end
    out[#out + 1] = ("typing bar %s: shown %s, keyboard %s, IME composing %s, font %s (the chat's %s), text from %s to %s"):format(
      box.GetName and tostring(box:GetName()) or "?", tostring(box:IsShown()), tostring(focus == box),
      okIme and not secret(ime) and tostring(ime) or "?", Font(box), ChatFontNormal and Font(ChatFontNormal) or "?",
      okI and not secret(l) and tostring(l) or "?", okI and not secret(r) and tostring(r) or "?")
  end
  local cand = _G.IMECandidatesFrame
  if type(cand) == "table" and cand.IsShown then
    out[#out + 1] = "Windows input method's list (IMECandidatesFrame): " .. (cand:IsShown() and "shown" or "hidden")
  end
  out[#out + 1] = ("chat bar keeps the keyboard (Clara): %s"):format(tostring(ns:ChatKeepsFocus()))
  if #sent == 0 then out[#out + 1] = "lines sent: none yet" end
  for i, s in ipairs(sent) do
    out[#out + 1] = ("line sent %d (%s, %s): %d bytes, cursor %s, IME composing %s, font %s%s"):format(i, s.at, s.bar, s.len,
      tostring(s.cursor), tostring(s.ime), s.font, s.font ~= s.chatFont and (" (the chat's " .. s.chatFont .. ")") or "")
    if s.odd then out[#out + 1] = "    blank characters: " .. s.odd .. "  ·  around the first: " .. s.around end
    if s.after then out[#out + 1] = "    unseen after the cursor: " .. s.after end
  end
  return out
end

if EventRegistry and EventRegistry.RegisterCallback then
  pcall(EventRegistry.RegisterCallback, EventRegistry, "ChatFrame.OnEditBoxPreSendText", function(owner, box)
    pcall(OnSend, owner, box)
  end, keeper)
end
