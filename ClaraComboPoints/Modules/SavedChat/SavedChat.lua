local C_Timer = ClaraTimerProxy or C_Timer; -- Clara Combo Points - saved messages. A right click on a player's name in a chat line opens the game's menu: Keep
-- message (under Copy Chat Message) keeps that line for good, with who wrote it, when, where (guild, a whisper, /4...)
-- and the character it was kept on. Its page (Esc > Options > AddOns > Clara > Interface, or Clara's Improvements tab;
-- also the General chat tab's right-click menu): the authors on the left with their counts (All on top; a cross
-- deletes an author's messages, asked first), their messages on the right, newest first (a click: the text selected,
-- to copy with Ctrl+C; its links clickable; a cross deletes it), a search (a word or a part of one, capitals and accents
-- ignored; Exact match: whole words only, accents still ignored: lea finds léa and leä, not Léandre) and Copy all
-- shown. No limit: kept until deleted.
-- The player's own WoW accounts (ICKSTU, WANJ, the ones the Windows script links) share them, deletions too (the sync,
-- in game and by the script); any other account keeps its own. Battle.net messages are never kept (their names are
-- protected by the game: unreadable once out of the chat line), nor a line without a player (a system message).

local ADDON, ns = ...
local L = ns.L

local issecret = issecretvalue or function() return false end

---------------------------------------------------------------------------
-- The data (ClaraSavedChatDB, this WoW account's): msgs[id] = { a = author, x = text (the game's links kept), t = when
-- written, k = chat type (GUILD, WHISPER, CHANNEL...), c = the channel's name, on = the character it was kept on,
-- at = when kept }; gone[id] = when deleted (so that a deletion goes to the other accounts too)
---------------------------------------------------------------------------
local SC = {}
ns.SavedChat = SC

local function Str(v) return type(v) == "string" and not issecret(v) and v ~= "" and v or nil end

function SC.Clean(db)
  db = type(db) == "table" and db or {}
  local out = { msgs = {}, gone = {} }
  for id, m in pairs(type(db.msgs) == "table" and db.msgs or {}) do
    if type(id) == "string" and type(m) == "table" and Str(m.a) and Str(m.x) then
      out.msgs[id] = { a = m.a, x = m.x, t = tonumber(m.t) or 0, k = Str(m.k), c = Str(m.c), on = Str(m.on),
        at = tonumber(m.at) or 0 }
    end
  end
  for id, at in pairs(type(db.gone) == "table" and db.gone or {}) do
    if type(id) == "string" and type(at) == "number" then out.gone[id] = at end
  end
  -- (one or the other, the newer)
  for id, at in pairs(out.gone) do
    local m = out.msgs[id]
    if m then
      if m.at > at then out.gone[id] = nil else out.msgs[id] = nil end
    end
  end
  return out
end

ClaraSavedChatDB = SC.Clean(ClaraSavedChatDB)
SC.db = ClaraSavedChatDB

-- A message's id: when written, and its author and text (kept twice from two windows: one)
local function Hash(s)
  local h = 5381
  for i = 1, #s do h = (h * 33 + s:byte(i)) % 4294967296 end
  return h
end
function SC.Id(author, text, t) return ("%x-%08x"):format(math.floor(tonumber(t) or 0), Hash(author .. "\n" .. text)) end

local listeners = {}
function SC.OnChange(fn) listeners[#listeners + 1] = fn end
local function Changed()
  for _, fn in ipairs(listeners) do pcall(fn) end
end
SC.Changed = Changed

-- (the sync, when it runs: a change here sent to the player's other accounts)
local function Touched(id) if SC.Touched then pcall(SC.Touched, "m", id) end end

local function Me()
  local first, last = nil, nil
  if UnitNameUnmodified then first, last = UnitNameUnmodified("player") end
  if not first and UnitName then first = UnitName("player") end
  first, last = Str(first), Str(last)
  if not first then return nil end
  return last and (first .. " " .. last) or first
end

-- Kept: { a, x, t, k, c }. Returns its id and whether it is new (false: kept already)
function SC.Keep(m)
  if type(m) ~= "table" or not (Str(m.a) and Str(m.x)) then return nil end
  if m.k and m.k:find("^BN_") then return nil end -- (Battle.net: never)
  local db = SC.db
  local t = tonumber(m.t) or time()
  local id = SC.Id(m.a, m.x, t)
  if db.msgs[id] then return id, false end
  db.msgs[id] = { a = m.a, x = m.x, t = t, k = Str(m.k), c = Str(m.c), on = Me(),
    at = math.max(time(), (db.gone[id] or 0) + 1) }
  db.gone[id] = nil
  Touched(id)
  Changed()
  return id, true
end

function SC.Delete(id, quiet)
  local db = SC.db
  local m = db.msgs[id]
  if not m then return false end
  db.msgs[id] = nil
  db.gone[id] = math.max(time(), (m.at or 0) + 1)
  Touched(id)
  if not quiet then Changed() end
  return true
end

function SC.DeleteAuthor(author)
  local n = 0
  for id, m in pairs(SC.db.msgs) do
    if m.a == author and SC.Delete(id, true) then n = n + 1 end
  end
  if n > 0 then Changed() end
  return n
end

-- From another of the player's accounts (the sync): kept if newer (Sync.lua compares the times)
function SC.Put(id, rec, at)
  local db = SC.db
  if type(id) ~= "string" or type(at) ~= "number" then return end
  if type(rec) == "table" and Str(rec.a) and Str(rec.x) then
    db.msgs[id] = { a = rec.a, x = rec.x, t = tonumber(rec.t) or 0, k = Str(rec.k), c = Str(rec.c), on = Str(rec.on), at = at }
    db.gone[id] = nil
  else
    db.msgs[id] = nil
    db.gone[id] = at
  end
  Changed()
end

function SC.Count()
  local n = 0
  for _ in pairs(SC.db.msgs) do n = n + 1 end
  return n
end

if not ns:QolRuns("savedchat") then return end

---------------------------------------------------------------------------
-- The chat lines as they come: their channel and time, by the line's number (what the name's menu is given)
---------------------------------------------------------------------------
local meta, order, KEEP_LINES = {}, {}, 2000
local EVENTS = { "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_EMOTE", "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM",
  "CHAT_MSG_CHANNEL", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID",
  "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING", "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER",
  "CHAT_MSG_COMMUNITIES_CHANNEL" }

local function Note(_, event, message, author, _, _, _, _, _, index, channel, _, lineID)
  if lineID == nil or issecret(lineID) or meta[lineID] then return false end
  meta[lineID] = { k = event:sub(10), c = Str(channel), i = not issecret(index) and tonumber(index) or nil,
    a = Str(author), t = time() }
  order[#order + 1] = lineID
  if #order > KEEP_LINES then
    meta[table.remove(order, 1)] = nil
  end
  return false
end
SC.Note = Note -- (for the tests)

local AddFilter = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
if AddFilter then
  for _, event in ipairs(EVENTS) do AddFilter(event, Note) end
end

-- A name as kept: its realm left out when the game gives none ("Lia Moon-")
local function Author(name) return (name:gsub("%-$", "")) end

-- The line of a name's menu kept: its text as the game holds it, its author, channel and time
function SC.KeepLine(lineID, contextData)
  if lineID == nil or issecret(lineID) or not (C_ChatInfo and C_ChatInfo.GetChatLineText) then return nil end
  local chatType = contextData and Str(contextData.chatType)
  if chatType and chatType:find("^BN_") then return nil end
  local ok, text = pcall(C_ChatInfo.GetChatLineText, lineID)
  if not ok or not Str(text) then return nil end
  local seen = meta[lineID] or {}
  local author = seen.a or (contextData and Str(contextData.name))
  if not author and C_ChatInfo.GetChatLineSenderName then
    local okName, name = pcall(C_ChatInfo.GetChatLineSenderName, lineID)
    if okName then author = Str(name) end
  end
  if not author then return nil end
  local channel = seen.c
  if seen.k == "CHANNEL" and seen.i and channel then channel = seen.i .. ". " .. channel end
  return SC.Keep({ a = Author(author), x = text, t = seen.t or time(), k = seen.k or chatType, c = channel })
end

---------------------------------------------------------------------------
-- Keep message, in the menu of a name in the chat (under Copy Chat Message: ChatCopy.lua adds that one first). Not in
-- combat: the menu's buttons made for an addon's entries are refused their frame level then.
---------------------------------------------------------------------------
local function AddKeepLine(_, root, contextData)
  if InCombatLockdown() then return end
  local lineID = contextData and contextData.lineID
  if not lineID or issecret(lineID) or not (root and root.CreateButton) then return end
  root:CreateButton(L.SAVEDCHAT_KEEP, function()
    local id, new = SC.KeepLine(lineID, contextData)
    if not id then ns.Print(L.SAVEDCHAT_NOT_KEPT)
    elseif new then ns.Print(L.SAVEDCHAT_KEPT:format(SC.db.msgs[id].a))
    else ns.Print(L.SAVEDCHAT_ALREADY) end
  end)
end
if Menu and Menu.ModifyMenu and MenuUtil and MenuUtil.CreateButton then
  Menu.ModifyMenu("MENU_UNIT_FRIEND", AddKeepLine)
end

---------------------------------------------------------------------------
-- The page
---------------------------------------------------------------------------
local PAD, TOP, AUTH_W, ROW_A, ROW_M, BAR_W = 14, 104, 180, 20, 50, 12
local page = CreateFrame("Frame")
page.name = L.QOL_NAV_SAVEDCHAT
page:Hide()
SC.page = page
local built, ui = false, {}
local state = { author = nil, query = "", exact = false, firstA = 0, firstM = 0 }
SC.state, SC.ui = state, ui -- (for the tests)

-- The text as it reads (the copy box's: colors, links and icons as their text)
local function Readable(text) return ns.CopyReadable and ns.CopyReadable(text) or text end

local function Channel(m)
  if m.k == "CHANNEL" or m.k == "COMMUNITIES_CHANNEL" then return m.c or L.SAVEDCHAT_CH_CHANNEL end
  return L["SAVEDCHAT_CH_" .. (m.k or "")] or _G["CHAT_MSG_" .. (m.k or "")] or m.k or "?"
end

-- The authors, with their counts, by name (capitals and accents ignored)
local function Authors()
  local counts, list = {}, {}
  for _, m in pairs(SC.db.msgs) do counts[m.a] = (counts[m.a] or 0) + 1 end
  for a, n in pairs(counts) do list[#list + 1] = { a = a, n = n, key = ns:SearchKey(a) } end
  table.sort(list, function(x, y) if x.key ~= y.key then return x.key < y.key end return x.a < y.a end)
  return list
end

-- What the search keeps: a word or a part of one in the text or the author (capitals and accents ignored); exact,
-- whole words only
local function Matches(m, q, exact)
  if q == "" then return true end
  local hay = ns:SearchKey(Readable(m.x) .. " " .. m.a)
  if exact then return (" " .. hay .. " "):find(" " .. q .. " ", 1, true) ~= nil end
  return hay:find(q, 1, true) ~= nil
end
SC.Matches = function(m, query, exact) return Matches(m, ns:SearchKey(query or ""), exact) end -- (for the tests)

-- The messages shown: the author picked (all: none), the search; newest first
function SC.Shown()
  local q = ns:SearchKey(state.query or "")
  local out = {}
  for id, m in pairs(SC.db.msgs) do
    if (not state.author or m.a == state.author) and Matches(m, q, state.exact) then
      out[#out + 1] = { id = id, m = m }
    end
  end
  table.sort(out, function(x, y)
    if x.m.t ~= y.m.t then return x.m.t > y.m.t end
    return x.id > y.id
  end)
  return out
end

local function Line(m)
  return ("[%s] [%s] %s: %s"):format(date(L.SAVEDCHAT_DATE, m.t), Channel(m), m.a, Readable(m.x))
end
SC.Line = Line

-- A scroll bar in the game's look (the mail list's): its track, a thumb as long as the share shown (the whole track
-- when all fits), dragged to scroll; a click above or below it scrolls a page; set(first, total, shown)
local function Pieces(frame, layer, atlas)
  local top = frame:CreateTexture(nil, layer)
  top:SetAtlas(atlas .. "-top", true)
  top:SetPoint("TOPLEFT")
  local bottom = frame:CreateTexture(nil, layer)
  bottom:SetAtlas(atlas .. "-bottom", true)
  bottom:SetPoint("BOTTOMLEFT")
  local middle = frame:CreateTexture(nil, layer)
  middle:SetAtlas(atlas .. "-middle")
  middle:SetPoint("TOPLEFT", top, "BOTTOMLEFT")
  middle:SetPoint("BOTTOMRIGHT", bottom, "TOPRIGHT")
end

local function ScrollBar(parent, onScroll)
  local bar = CreateFrame("Frame", nil, parent)
  bar:SetWidth(BAR_W)
  Pieces(bar, "BACKGROUND", "minimal-scrollbar-track")
  local thumb = CreateFrame("Button", nil, bar)
  thumb:SetWidth(8)
  Pieces(thumb, "ARTWORK", "minimal-scrollbar-small-thumb")
  bar.first, bar.total, bar.shown = 0, 0, 1
  local function Most() return math.max(0, bar.total - bar.shown) end
  function bar:Set(first, total, shown)
    self.first, self.total, self.shown = first, total, math.max(1, shown)
    local h = self:GetHeight() or 0
    local most = Most()
    local size = h
    if most > 0 and h > 0 then size = math.min(h, math.max(16, math.floor(h * self.shown / total + 0.5))) end
    thumb.size = size
    thumb:SetHeight(math.max(size, 1))
    thumb:ClearAllPoints()
    thumb:SetPoint("TOP", self, "TOP", 0, -(most > 0 and (h - size) * first / most or 0))
    self:SetShown(most > 0)
  end
  local function CursorY()
    local _, y = GetCursorPosition()
    return (y or 0) / (bar:GetEffectiveScale() or 1)
  end
  thumb:SetScript("OnMouseDown", function()
    thumb.grab = { y = CursorY(), first = bar.first }
    thumb:SetScript("OnUpdate", function()
      if not IsMouseButtonDown("LeftButton") then thumb.grab = nil thumb:SetScript("OnUpdate", nil) return end
      local room = (bar:GetHeight() or 0) - (thumb.size or 0)
      if room <= 0 then return end
      local first = thumb.grab.first + math.floor((thumb.grab.y - CursorY()) * Most() / room + 0.5)
      onScroll(math.max(0, math.min(Most(), first)))
    end)
  end)
  thumb:SetScript("OnMouseUp", function() thumb.grab = nil thumb:SetScript("OnUpdate", nil) end)
  bar:EnableMouse(true)
  bar:SetScript("OnMouseDown", function()
    local top = thumb:GetTop()
    local y = CursorY()
    if top and y > top then onScroll(math.max(0, bar.first - bar.shown))
    else onScroll(math.min(Most(), bar.first + bar.shown)) end
  end)
  return bar
end

local Refresh

local function Rows(holder, rowH)
  local h = holder:GetHeight() or 0
  return math.max(1, math.floor(h / rowH))
end

local function AuthorRow(i)
  local row = CreateFrame("Button", nil, ui.authors)
  row:SetHeight(ROW_A)
  row:SetPoint("TOPLEFT", ui.authors, "TOPLEFT", 0, -(i - 1) * ROW_A)
  row:SetPoint("RIGHT", ui.authors, "RIGHT", 0, 0)
  row.hl = row:CreateTexture(nil, "BACKGROUND")
  row.hl:SetAllPoints()
  row.hl:SetColorTexture(1, 0.82, 0, 0.18)
  row.hl:Hide()
  row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
  row.count = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  row.count:SetPoint("RIGHT", row, "RIGHT", -22, 0)
  row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  row.name:SetPoint("LEFT", row, "LEFT", 6, 0)
  row.name:SetPoint("RIGHT", row.count, "LEFT", -4, 0)
  row.name:SetJustifyH("LEFT")
  if row.name.SetWordWrap then row.name:SetWordWrap(false) end
  row.del = CreateFrame("Button", nil, row, "UIPanelCloseButtonNoScripts")
  row.del:SetSize(18, 18)
  row.del:SetFrameLevel(row:GetFrameLevel() + 2) -- (the template's own level is 510: above the window's menus)
  row.del:SetPoint("RIGHT", row, "RIGHT", 0, 0)
  row.del:SetScript("OnClick", function()
    local a = row.author
    if not a then return end
    local n = 0
    for _, m in pairs(SC.db.msgs) do if m.a == a then n = n + 1 end end
    StaticPopup_Show("CLARA_SAVEDCHAT_DELETE_AUTHOR", L.SAVEDCHAT_DELETE_AUTHOR_ASK:format(n, a), nil, { a = a })
  end)
  row.del:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(L.SAVEDCHAT_DELETE_AUTHOR:format(row.author or ""), 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  row.del:SetScript("OnLeave", function() GameTooltip:Hide() end)
  row:SetScript("OnClick", function()
    state.author = row.author -- (All: nil)
    state.firstM = 0
    Refresh()
  end)
  row:EnableMouseWheel(true)
  row:SetScript("OnMouseWheel", function(_, delta) ui.authors:GetScript("OnMouseWheel")(ui.authors, delta) end)
  return row
end

local function MessageRow(i)
  local row = CreateFrame("Button", nil, ui.msgs)
  row:SetHeight(ROW_M)
  row:SetPoint("TOPLEFT", ui.msgs, "TOPLEFT", 0, -(i - 1) * ROW_M)
  row:SetPoint("RIGHT", ui.msgs, "RIGHT", 0, 0)
  row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
  row.line = row:CreateTexture(nil, "BACKGROUND")
  row.line:SetPoint("BOTTOMLEFT", 4, 0)
  row.line:SetPoint("BOTTOMRIGHT", -4, 0)
  row.line:SetHeight(1)
  row.line:SetColorTexture(1, 1, 1, 0.08)
  row.head = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  row.head:SetPoint("TOPLEFT", row, "TOPLEFT", 6, -4)
  row.head:SetPoint("RIGHT", row, "RIGHT", -24, 0)
  row.head:SetJustifyH("LEFT")
  if row.head.SetWordWrap then row.head:SetWordWrap(false) end
  row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  row.text:SetPoint("TOPLEFT", row.head, "BOTTOMLEFT", 0, -3)
  row.text:SetPoint("RIGHT", row, "RIGHT", -24, 0)
  row.text:SetJustifyH("LEFT")
  row.text:SetJustifyV("TOP")
  if row.text.SetWordWrap then row.text:SetWordWrap(true) end
  if row.text.SetMaxLines then row.text:SetMaxLines(2) end
  row.del = CreateFrame("Button", nil, row, "UIPanelCloseButtonNoScripts")
  row.del:SetSize(18, 18)
  row.del:SetFrameLevel(row:GetFrameLevel() + 2)
  row.del:SetPoint("TOPRIGHT", row, "TOPRIGHT", 0, -2)
  row.del:SetScript("OnClick", function() if row.id then SC.Delete(row.id) end end)
  row.del:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(L.SAVEDCHAT_DELETE, 1, 1, 1)
    GameTooltip:Show()
  end)
  row.del:SetScript("OnLeave", function() GameTooltip:Hide() end)
  -- its links: as the chat's (a click opens what it links; the mouse on one, its tooltip)
  if row.SetHyperlinksEnabled then
    row:SetHyperlinksEnabled(true)
    row:SetScript("OnHyperlinkClick", function(_, link, text, button)
      row.onLink = true
      if SetItemRef then SetItemRef(link, text, button) end
    end)
    row:SetScript("OnHyperlinkEnter", function(self, link)
      GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
      if not pcall(GameTooltip.SetHyperlink, GameTooltip, link) then GameTooltip:Hide() return end
      GameTooltip:Show()
    end)
    row:SetScript("OnHyperlinkLeave", function() GameTooltip:Hide() end)
  end
  -- a click: the message selected in the copy box (not when the click was on a link: told by the time the click ends,
  -- whichever of the two the game calls first)
  row:SetScript("OnMouseDown", function() row.onLink = nil end)
  row:SetScript("OnClick", function()
    C_Timer.After(0, function()
      if row.onLink or not row.m then return end
      if ns.ShowCopyBox then ns.ShowCopyBox(Readable(row.m.x)) end
    end)
  end)
  row:SetScript("OnEnter", function(self)
    if not self.m then return end
    GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
    GameTooltip:SetText(self.m.a, 1, 0.82, 0)
    GameTooltip:AddLine(Readable(self.m.x), 1, 1, 1, true)
    GameTooltip:AddLine(L.SAVEDCHAT_ROW_TIP, 0.6, 0.6, 0.6, true)
    GameTooltip:Show()
  end)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)
  row:EnableMouseWheel(true)
  row:SetScript("OnMouseWheel", function(_, delta) ui.msgs:GetScript("OnMouseWheel")(ui.msgs, delta) end)
  return row
end

function Refresh()
  if not built then return end
  -- the author picked gone (deleted, here or on another account): all
  local authors = Authors()
  if state.author then
    local still = false
    for _, x in ipairs(authors) do if x.a == state.author then still = true break end end
    if not still then state.author = nil end
  end
  -- the authors, All first
  local listA = { { a = nil, n = SC.Count() } }
  for _, x in ipairs(authors) do listA[#listA + 1] = x end
  local nA = Rows(ui.authors, ROW_A)
  state.firstA = math.max(0, math.min(state.firstA, #listA - nA))
  for i = 1, math.max(nA, #ui.aRows) do
    local row = ui.aRows[i]
    if i <= nA then
      row = row or AuthorRow(i)
      ui.aRows[i] = row
      local x = listA[state.firstA + i]
      if x then
        row.author = x.a
        row.name:SetText(x.a or L.SAVEDCHAT_ALL)
        row.count:SetText(x.n)
        row.hl:SetShown(state.author == x.a)
        row.del:SetShown(x.a ~= nil)
        row:Show()
      else
        row.author = nil
        row:Hide()
      end
    elseif row then
      row:Hide()
    end
  end
  ui.aBar:Set(state.firstA, #listA, nA)
  -- the messages
  local shown = SC.Shown()
  ui.shown = shown
  local nM = Rows(ui.msgs, ROW_M)
  state.firstM = math.max(0, math.min(state.firstM, #shown - nM))
  for i = 1, math.max(nM, #ui.mRows) do
    local row = ui.mRows[i]
    if i <= nM then
      row = row or MessageRow(i)
      ui.mRows[i] = row
      local x = shown[state.firstM + i]
      if x then
        local m = x.m
        row.id, row.m = x.id, m
        local head = ("%s  |cff9d9d9d%s · %s|r"):format(m.a, date(L.SAVEDCHAT_DATE, m.t), Channel(m))
        if m.on then head = head .. " |cff9d9d9d· " .. L.SAVEDCHAT_KEPT_ON:format(m.on) .. "|r" end
        row.head:SetText(head)
        row.text:SetText(m.x)
        row:Show()
      else
        row.id, row.m = nil, nil
        row:Hide()
      end
    elseif row then
      row:Hide()
    end
  end
  ui.mBar:Set(state.firstM, #shown, nM)
  -- the count, and what an empty list means
  local total = SC.Count()
  ui.count:SetText(#shown == 1 and L.SAVEDCHAT_COUNT_ONE or L.SAVEDCHAT_COUNT:format(#shown))
  if total == 0 then ui.empty:SetText(L.SAVEDCHAT_EMPTY) ui.empty:Show()
  elseif #shown == 0 then ui.empty:SetText(L.SAVEDCHAT_NONE_FOUND) ui.empty:Show()
  else ui.empty:Hide() end
  ui.copyAll:SetEnabled(#shown > 0)
end
SC.Refresh = function() Refresh() end

StaticPopupDialogs.CLARA_SAVEDCHAT_DELETE_AUTHOR = {
  text = "%s", button1 = YES or "Yes", button2 = NO or "No",
  OnAccept = function(_, data) if type(data) == "table" and data.a then SC.DeleteAuthor(data.a) end end,
  timeout = 0, whileDead = true, hideOnEscape = true, showAlert = true,
}

local function Build()
  built = true
  ui.aRows, ui.mRows = {}, {}
  local title = page:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", PAD, -PAD)
  title:SetText(L.QOL_NAV_SAVEDCHAT)
  local about = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  about:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
  about:SetPoint("RIGHT", page, "RIGHT", -PAD, 0)
  about:SetJustifyH("LEFT")
  about:SetText(L.SAVEDCHAT_ABOUT)
  -- the search: a word or a part of one; Exact match: whole words
  local search = CreateFrame("EditBox", nil, page, "InputBoxTemplate")
  search:SetSize(220, 20)
  search:SetAutoFocus(false)
  search:SetPoint("TOPLEFT", page, "TOPLEFT", PAD + 6, -(TOP - 30))
  search.hint = search:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  search.hint:SetPoint("LEFT", search, "LEFT", 2, 0)
  search.hint:SetText(L.SAVEDCHAT_SEARCH)
  search:SetScript("OnTextChanged", function(self)
    local text = self:GetText() or ""
    self.hint:SetShown(text == "")
    if text ~= state.query then
      state.query = text
      state.firstM = 0
      Refresh()
    end
  end)
  search:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
  search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  ui.search = search
  local exact = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
  exact:SetSize(24, 24)
  exact:SetPoint("LEFT", search, "RIGHT", 10, 0)
  exact.label = exact:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  exact.label:SetPoint("LEFT", exact, "RIGHT", 2, 0)
  exact.label:SetText(L.SAVEDCHAT_EXACT)
  exact:SetScript("OnClick", function(self)
    state.exact = self:GetChecked() and true or false
    state.firstM = 0
    Refresh()
  end)
  exact:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(L.SAVEDCHAT_EXACT, 1, 1, 1)
    GameTooltip:AddLine(L.SAVEDCHAT_EXACT_TIP, nil, nil, nil, true)
    GameTooltip:Show()
  end)
  exact:SetScript("OnLeave", function() GameTooltip:Hide() end)
  ui.exact = exact
  ui.count = page:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
  ui.count:SetPoint("RIGHT", page, "TOPRIGHT", -PAD, -(TOP - 30))
  -- the two lists, in boxes
  local function Holder(left, right)
    local back = CreateFrame("Frame", nil, page, "TooltipBackdropTemplate")
    back:SetPoint("TOPLEFT", page, "TOPLEFT", left, -TOP)
    if right then back:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", right, 42)
    else back:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", left, 42) back:SetWidth(AUTH_W) end
    if back.SetBackdropColor then back:SetBackdropColor(0, 0, 0, 0.35) end
    local list = CreateFrame("Frame", nil, back)
    list:SetPoint("TOPLEFT", back, "TOPLEFT", 4, -4)
    list:SetPoint("BOTTOMRIGHT", back, "BOTTOMRIGHT", -(BAR_W + 6), 4)
    list:EnableMouseWheel(true)
    return back, list
  end
  local backA
  backA, ui.authors = Holder(PAD)
  local backM
  backM, ui.msgs = Holder(PAD + AUTH_W + 8, -PAD)
  ui.aBar = ScrollBar(backA, function(first) state.firstA = first Refresh() end)
  ui.aBar:SetPoint("TOPRIGHT", backA, "TOPRIGHT", -4, -6)
  ui.aBar:SetPoint("BOTTOMRIGHT", backA, "BOTTOMRIGHT", -4, 6)
  ui.mBar = ScrollBar(backM, function(first) state.firstM = first Refresh() end)
  ui.mBar:SetPoint("TOPRIGHT", backM, "TOPRIGHT", -4, -6)
  ui.mBar:SetPoint("BOTTOMRIGHT", backM, "BOTTOMRIGHT", -4, 6)
  ui.authors:SetScript("OnMouseWheel", function(_, delta)
    state.firstA = math.max(0, state.firstA - delta * 3)
    Refresh()
  end)
  ui.msgs:SetScript("OnMouseWheel", function(_, delta)
    state.firstM = math.max(0, state.firstM - delta * 2)
    Refresh()
  end)
  ui.empty = backM:CreateFontString(nil, "ARTWORK", "GameFontDisable")
  ui.empty:SetPoint("LEFT", backM, "LEFT", 16, 0)
  ui.empty:SetPoint("RIGHT", backM, "RIGHT", -16, 0)
  ui.empty:SetJustifyH("CENTER")
  -- Copy all shown: the messages listed, one a line, selected in the copy box
  ui.copyAll = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
  ui.copyAll:SetSize(200, 22)
  ui.copyAll:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -PAD, 12)
  ui.copyAll:SetText(L.SAVEDCHAT_COPY_ALL)
  ui.copyAll:SetScript("OnClick", function()
    local lines = {}
    for _, x in ipairs(ui.shown or {}) do lines[#lines + 1] = Line(x.m) end
    if #lines > 0 and ns.ShowCopyLines then ns.ShowCopyLines(lines) end
  end)
  page:SetScript("OnSizeChanged", function() Refresh() end)
end

page:SetScript("OnShow", function()
  if not built then Build() end
  Refresh()
end)
SC.OnChange(function() if page:IsVisible() then Refresh() end end)

if Settings and Settings.RegisterCanvasLayoutCategory then
  local ok, category = pcall(function()
    if ns:QolCategory("savedchat") and Settings.RegisterCanvasLayoutSubcategory then
      return Settings.RegisterCanvasLayoutSubcategory(ns:QolCategory("savedchat"), page, L.QOL_NAV_SAVEDCHAT)
    end
    local c = Settings.RegisterCanvasLayoutCategory(page, L.QOL_NAV_SAVEDCHAT)
    Settings.RegisterAddOnCategory(c)
    return c
  end)
  if ok and category then SC.category = category end
end

-- Opened: in Clara's window, on its Improvements tab (the game's options: in combat, they refuse to open)
function SC.Open()
  if ns.ShowQolPage and SC.category then ns:ShowQolPage(SC.category) return end
  if SC.category and ns.OpenSettingsTo then ns:OpenSettingsTo(SC.category) end
end
ns:SetQolOpener("savedchat", SC.Open)

---------------------------------------------------------------------------
-- Its line in the General tab's right-click menu (the chat's first window). Not in combat (see Keep message).
---------------------------------------------------------------------------
if Menu and Menu.ModifyMenu and MenuUtil and MenuUtil.CreateButton then
  Menu.ModifyMenu("MENU_FCF_TAB", function(tab, root)
    if InCombatLockdown() or not (root and root.CreateButton) then return end
    local frame = tab and tab.GetID and _G["ChatFrame" .. tostring(tab:GetID())]
    if frame ~= DEFAULT_CHAT_FRAME and frame ~= rawget(_G, "ChatFrame1") then return end
    if root.CreateDivider then root:CreateDivider() end
    root:CreateButton(L.QOL_NAV_SAVEDCHAT, SC.Open)
  end)
end
