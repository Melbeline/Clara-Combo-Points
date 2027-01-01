local C_Timer = ClaraTimerProxy or C_Timer; -- Clara Combo Points - the banks' contents: beside the Recipients window, a small sheet of what each bank character
-- holds, so the player knows whom to mail what without the notes' tooltips. One part a WoW account, its name over it
-- (ICKSTU, WANJ, WoW1...), then its lines: the character on the left, what it holds on the right. A click on a name:
-- in To. A right click on a name: rename it or take the line out; on what it holds: edit it or clear it. Under each
-- part, Add a note. Opened by Notes, by the Recipients window's category buttons. The parts in columns, side by side
-- or one under the other as the player drags their names (an account's name dragged: its whole part moves); the
-- window fits them, and its corner (bottom right) resizes it: the columns' width, and how high it goes (the rest
-- scrolled). Kept for the account (ClaraMailDB.bankLayout).
-- Only the player's own accounts (ns.OwnersAccount: ICKSTU, WANJ and the WoW accounts the Windows script links to
-- them) show every account's part; anywhere else, only this account's own lines (empty at first), with Add a note.
-- The lines are kept in ClaraMailDB.bank (one list an account), sent between the player's own accounts by the sync,
-- never to anyone else's.

local ADDON, ns = ...
local L = ns.L
local M = ns.Mail
if not M then return end

local LINE_H = 22         -- a line of a part
local HEAD_H, ADD_H = 28, 26 -- an account's name over its part; its Add a note
local PART_GAP = 12       -- between two parts, one under the other
local COL_GAP = 14        -- between two columns
local PAD, TITLE_H = 12, 24
local ARROWS_W = 20       -- the scroll arrows, right of the columns
local NAME_W = 0.42       -- the names' column, of a part's width
local COL_W, COL_MIN, COL_MAX = 340, 240, 640 -- a column's width: at first, at least, at most
local VIEW_MAX, VIEW_MIN = 560, 150 -- how high the parts' view goes at first (taller: scrolled), at least

local win, editor, scroll, child, upButton, downButton, grip
local parts = {}  -- an account's part: its frames, by its id
local drag        -- an account's name being dragged: { id, target }
local sizing      -- the corner being dragged: { x, y, w, h }

local function UI() return M.UI or {} end
local function Click() if UI().ClickSound then UI().ClickSound() end end

-- The parts shown: { id, name } for each account, in the gold window's order
local function Parts()
  local G, S = ns.Money, ns.Sync
  local me = G and G.db and G.db.me or "this"
  local function Named(id) return (G and G.AccountName and G.AccountName(id)) or L.MAIL_BANK_THIS end
  if not (ns.OwnersAccount and ns.OwnersAccount() and G and G.Accounts) then
    return { { id = me, name = Named(me) } }
  end
  local list = {}
  for _, id in ipairs(G.Accounts()) do
    if id == me or (S and S.OwnAccount and S.OwnAccount(id)) then list[#list + 1] = { id = id, name = Named(id) } end
  end
  if #list == 0 then list[1] = { id = me, name = Named(me) } end
  return list
end
M.BankParts = Parts -- (for its test)

local Refresh, AddClicked, Anchor

-- The editing box, over a cell: what is typed kept by Enter (onKeep(text, "enter")) or by a click elsewhere
-- (onKeep(text, "away")); Escape leaves it as it was (onCancel)
local SUGGEST_MAX = 6 -- names suggested at once
local suggest -- the names suggested under the box, while a name is typed

local function Done(how)
  local keep, cancel = editor.keep, editor.cancel
  editor.keep, editor.cancel = nil, nil
  editor.lastKeep = keep -- (a suggested name picked just after: given to it, the click having taken the keyboard)
  if suggest then suggest:Hide() end
  local text = editor:GetText() or ""
  editor:ClearFocus()
  editor:Hide()
  if how == "escape" then
    if cancel then cancel() end
  elseif keep then
    keep(text, how)
  end
end
-- The Recipients list's names holding a word that starts with what is typed (2 letters at least), the closest first
local function Matches(typed)
  local key = ns.SearchKey and ns:SearchKey(typed) or typed:lower()
  key = key:gsub("^%s+", "")
  if #key < 2 or not M.Sorted then return {} end
  local starts, words = {}, {}
  for _, r in ipairs(M.Sorted("last") or {}) do
    local name = r.name
    local k = ns.SearchKey and ns:SearchKey(name) or name:lower()
    if k ~= key then
      if k:sub(1, #key) == key then starts[#starts + 1] = name
      elseif (" " .. k):find(" " .. key, 1, true) then words[#words + 1] = name end
    end
  end
  for _, name in ipairs(words) do starts[#starts + 1] = name end
  while #starts > SUGGEST_MAX do table.remove(starts) end
  return starts
end
M.BankMatches = Matches -- (for its test)

local function Pick(name)
  if editor:IsShown() and editor.keep then
    editor:SetText(name)
    Done("enter")
  elseif editor.lastKeep then -- (the box closed by the click: the name it kept replaced by the one picked)
    local keep = editor.lastKeep
    editor.lastKeep = nil
    keep(name, "enter")
  end
end

local function Suggest()
  if not (editor.suggest and editor:IsShown()) then if suggest then suggest:Hide() end return end
  local list = Matches(editor:GetText() or "")
  if #list == 0 then if suggest then suggest:Hide() end return end
  if not suggest then
    suggest = CreateFrame("Frame", "ClaraMailBankSuggest", win, "BackdropTemplate")
    suggest:SetFrameStrata("DIALOG")
    if suggest.SetBackdrop then
      suggest:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
      suggest:SetBackdropColor(0, 0, 0, .95)
    end
    suggest.rows = {}
    for i = 1, SUGGEST_MAX do
      local b = CreateFrame("Button", nil, suggest)
      b:SetHeight(18)
      b:SetPoint("TOPLEFT", 5, -4 - (i - 1) * 18)
      b:SetPoint("TOPRIGHT", -5, -4 - (i - 1) * 18)
      b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
      b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
      b.text:SetPoint("LEFT", 4, 0)
      b.text:SetJustifyH("LEFT")
      b:SetScript("OnMouseDown", function(self) Click(); Pick(self.name) end)
      suggest.rows[i] = b
    end
  end
  suggest:ClearAllPoints()
  suggest:SetPoint("TOPLEFT", editor, "BOTTOMLEFT", -6, -1)
  suggest:SetWidth(math.max(160, editor:GetWidth() + 10))
  for i, b in ipairs(suggest.rows) do
    b.name = list[i]
    b.text:SetText(list[i] or "")
    b:SetShown(list[i] ~= nil)
  end
  suggest:SetHeight(8 + #list * 18)
  suggest:Show()
end
M.BankSuggest = function() return suggest end -- (for its test)

local function Edit(cell, text, max, onKeep, onCancel, names)
  if not editor then
    editor = CreateFrame("EditBox", "ClaraMailBankEdit", win, "InputBoxTemplate")
    editor:SetAutoFocus(false)
    editor:SetFrameLevel(win:GetFrameLevel() + 20)
    editor:SetScript("OnEscapePressed", function() Done("escape") end)
    editor:SetScript("OnEnterPressed", function() Done("enter") end)
    editor:SetScript("OnEditFocusLost", function(self) if self:IsShown() and self.keep then Done("away") end end)
    editor:SetScript("OnTextChanged", function(_, userInput) if userInput then Suggest() end end)
  end
  if editor:IsShown() and editor.keep then Done("away") end -- (another cell being edited: what it has kept first)
  editor:ClearAllPoints()
  editor:SetPoint("TOPLEFT", cell, "TOPLEFT", 6, -1)
  editor:SetPoint("BOTTOMRIGHT", cell, "BOTTOMRIGHT", -2, 1)
  editor:SetMaxLetters(max)
  editor.keep, editor.cancel = onKeep, onCancel
  editor.suggest, editor.lastKeep = names and true or nil, nil
  if suggest then suggest:Hide() end
  editor:SetText(text or "")
  editor:Show()
  editor:SetFocus()
  editor:HighlightText()
  -- (all of it selected, to copy, delete or type over: again once the click that opened it is over, the box taking no
  -- mouse until then, so that click's release does not put the cursor in it and lose the selection)
  editor:EnableMouse(false)
  if C_Timer and C_Timer.After then
    C_Timer.After(0, function() if editor:IsShown() and editor:HasFocus() then editor:HighlightText() end end)
    C_Timer.After(0.3, function() editor:EnableMouse(true) end)
  else
    editor:EnableMouse(true)
  end
end
M.BankEditor = function() return editor end -- (for its test)

local function Menu(owner, build)
  if UI().ToggleMenu then UI().ToggleMenu(owner, build) end
end

local function EditName(cell, e)
  Edit(cell, e.row.n, M.BANK_NAME_MAX or 32, function(text) M.BankSetName(e.id, e.i, text); Refresh() end, nil, true)
end
local function EditNote(cell, e)
  Edit(cell, e.row.t, M.NOTE_MAX or 120, function(text) M.BankSetNote(e.id, e.i, text); Refresh() end)
end

-- A line's name in To (a click on its name or on what it holds)
local function PutInTo(e)
  if SendMailNameEditBox and e.row.n ~= "" then
    SendMailNameEditBox:SetText(e.row.n)
    SendMailNameEditBox:ClearFocus()
    if M.Chosen then M.Chosen(e.row.n) end
  end
end

-- A line's name: a click puts it in To; a double click edits it; a right click, its menu
local function NameClicked(self, button)
  local e = self.entry
  if not (e and e.row) then return end
  Click()
  if button ~= "RightButton" then PutInTo(e) return end
  Menu(self, function(_, root)
    root:CreateTitle(e.row.n ~= "" and e.row.n or L.MAIL_BANK_NO_NAME)
    root:CreateButton(L.MAIL_BANK_RENAME, function() EditName(self, e) end)
    root:CreateButton(L.MAIL_BANK_REMOVE, function() M.BankRemove(e.id, e.i); Refresh() end)
  end)
end

local function NoteClicked(self, button)
  local e = self.entry
  if not (e and e.row) then return end
  Click()
  if button ~= "RightButton" then PutInTo(e) return end -- (what it holds: sent to that character too)
  Menu(self, function(_, root)
    root:CreateTitle(e.row.n ~= "" and e.row.n or L.MAIL_BANK_NO_NAME)
    root:CreateButton(L.MAIL_BANK_EDIT_NOTE, function() EditNote(self, e) end)
    root:CreateButton(L.MAIL_BANK_CLEAR_NOTE, function() M.BankSetNote(e.id, e.i, ""); Refresh() end)
  end)
end

-- A double click on a cell: edited there
local function CellDoubleClicked(self)
  local e = self.entry
  if not (e and e.row) then return end
  if self.isNote then EditNote(self, e) else EditName(self, e) end
end

-- Add a note: a new line, its name typed, then (Enter) what it holds; left empty (Escape, or nothing typed): taken out

---------------------------------------------------------------------------
-- The parts in their columns
---------------------------------------------------------------------------
local function Layout()
  M.db.bankLayout = M.db.bankLayout or {}
  return M.db.bankLayout
end

-- The columns: each a list of parts ({ id, name }), as the player arranged them; an account not placed yet: at the end
-- of the last column; one gone: left out. (While a name is dragged: as they would be once it is put down there.)
local function RealColumns()
  local list, byId = Parts(), {}
  for _, part in ipairs(list) do byId[part.id] = part end
  local cols, placed = {}, {}
  for _, ids in ipairs(Layout().cols or {}) do
    local col = {}
    for _, id in ipairs(ids) do
      if byId[id] and not placed[id] then placed[id] = true; col[#col + 1] = byId[id] end
    end
    if #col > 0 then cols[#cols + 1] = col end
  end
  for _, part in ipairs(list) do
    if not placed[part.id] then
      if #cols == 0 then cols[1] = {} end
      table.insert(cols[#cols], part)
    end
  end
  return cols
end
local function Columns()
  if drag and drag.preview then return drag.preview end
  return RealColumns()
end
M.BankColumns = Columns -- (for its test)

local function SaveColumns(cols)
  local out = {}
  for _, col in ipairs(cols) do
    local ids = {}
    for _, part in ipairs(col) do ids[#ids + 1] = part.id end
    if #ids > 0 then out[#out + 1] = ids end
  end
  Layout().cols = out
end

local function ColW() return math.max(COL_MIN, math.min(COL_MAX, tonumber(Layout().w) or COL_W)) end
local function PartH(id) return HEAD_H + #M.BankRows(id) * LINE_H + ADD_H end

-- A cell of a part: a dark box, its text, a thin line under it
local function Cell(parent, font)
  local b = CreateFrame("Button", nil, parent)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local bg = b:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(0, 0, 0, .45)
  b.bg = bg
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(1, 1, 1, .08)
  local edge = b:CreateTexture(nil, "BORDER")
  edge:SetPoint("BOTTOMLEFT")
  edge:SetPoint("BOTTOMRIGHT")
  edge:SetHeight(1)
  edge:SetColorTexture(.45, .38, .25, .6)
  b.text = b:CreateFontString(nil, "OVERLAY", font)
  b.text:SetPoint("LEFT", 7, 0)
  b.text:SetPoint("RIGHT", -5, 0)
  b.text:SetJustifyH("LEFT")
  b.text:SetWordWrap(false)
  return b
end

local StartDrag, StopDrag

local function Row(part, n)
  local row = part.rows[n]
  if row then return row end
  row = { name = Cell(part.frame, "GameFontNormal"), note = Cell(part.frame, "GameFontHighlight") }
  row.name:SetScript("OnClick", NameClicked)
  row.note:SetScript("OnClick", NoteClicked)
  row.note.isNote = true
  row.name:SetScript("OnDoubleClick", CellDoubleClicked)
  row.note:SetScript("OnDoubleClick", CellDoubleClicked)
  -- (the whole of what it holds on the mouse, when it is too long for its cell)
  row.note:SetScript("OnEnter", function(self)
    local e = self.entry
    if not (e and e.row and e.row.t ~= "" and GameTooltip) then return end
    if self.text:IsTruncated() then
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:SetText(e.row.t, 1, 1, 1, 1, true)
      GameTooltip:Show()
    end
  end)
  row.note:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  part.rows[n] = row
  return row
end

-- An account's part: its name (dragged to move the part), its lines, its Add a note
local function Part(id)
  local part = parts[id]
  if part then return part end
  part = { id = id, rows = {} }
  local f = CreateFrame("Frame", nil, child)
  part.frame = f
  local head = CreateFrame("Button", nil, f)
  head:SetHeight(HEAD_H)
  head:SetPoint("TOPLEFT")
  head:SetPoint("TOPRIGHT")
  head:RegisterForDrag("LeftButton")
  head.text = head:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  head.text:SetPoint("CENTER", 0, 1)
  local line = head:CreateTexture(nil, "ARTWORK")
  line:SetHeight(1)
  line:SetPoint("BOTTOMLEFT", 0, 2)
  line:SetPoint("BOTTOMRIGHT", 0, 2)
  line:SetColorTexture(1, .82, 0, .35)
  local hl = head:CreateTexture(nil, "HIGHLIGHT")
  hl:SetPoint("TOPLEFT", 0, -2)
  hl:SetPoint("BOTTOMRIGHT", 0, 3)
  hl:SetColorTexture(1, .82, 0, .08)
  head:SetScript("OnDragStart", function() StartDrag(id) end)
  head:SetScript("OnDragStop", function() StopDrag() end)
  head:SetScript("OnEnter", function(self)
    if drag or not GameTooltip then return end
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(self.text:GetText() or "")
    GameTooltip:AddLine(L.MAIL_BANK_MOVE_TIP, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  head:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  part.head = head
  -- while its name is dragged: a gold frame round it, where it would go
  part.glow = {}
  for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT", nil, 2 }, { "BOTTOMLEFT", "BOTTOMRIGHT", nil, 2 },
    { "TOPLEFT", "BOTTOMLEFT", 2, nil }, { "TOPRIGHT", "BOTTOMRIGHT", 2, nil } }) do
    local edge = f:CreateTexture(nil, "OVERLAY")
    edge:SetColorTexture(1, .82, 0, .9)
    edge:SetPoint(side[1], f, side[1], 0, 0)
    edge:SetPoint(side[2], f, side[2], 0, 0)
    if side[3] then edge:SetWidth(side[3]) else edge:SetHeight(side[4]) end
    edge:Hide()
    part.glow[#part.glow + 1] = edge
  end
  local add = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  add:SetHeight(ADD_H - 4)
  add:SetNormalFontObject(GameFontNormalSmall)
  add:SetHighlightFontObject(GameFontHighlightSmall)
  add:SetText(L.MAIL_BANK_ADD)
  local fs = add:GetFontString()
  add:SetWidth(math.max(120, math.ceil((fs and fs:GetStringWidth() or 100) + 24)))
  add:SetScript("OnClick", AddClicked)
  add.entry = { add = id }
  if UI().Skin then UI().Skin("button", add) end
  part.add = add
  parts[id] = part
  return part
end

-- The parts laid out in their columns, the window fitted to them
function Refresh()
  if not win then return end
  local cols, colW = Columns(), ColW()
  local nameW = math.floor(colW * NAME_W)
  local shown, tallest = {}, 0
  for c, col in ipairs(cols) do
    local y = 0
    for _, info in ipairs(col) do
      local part = Part(info.id)
      shown[info.id] = true
      part.name, part.col = info.name, c
      local f = part.frame
      f:ClearAllPoints()
      f:SetPoint("TOPLEFT", child, "TOPLEFT", (c - 1) * (colW + COL_GAP), -y)
      f:SetSize(colW, PartH(info.id))
      local dragged = drag and drag.id == info.id
      f:SetAlpha(dragged and .8 or 1)
      for _, edge in ipairs(part.glow) do edge:SetShown(dragged and true or false) end
      f:Show()
      part.head.text:SetText(info.name)
      local rows = M.BankRows(info.id)
      for i, data in ipairs(rows) do
        local row = Row(part, i)
        local e = { id = info.id, i = i, row = data }
        row.entry, row.name.entry, row.note.entry = e, e, e
        row.name:ClearAllPoints()
        row.name:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -(HEAD_H + (i - 1) * LINE_H))
        row.name:SetSize(nameW - 2, LINE_H - 1)
        row.name.text:SetText(data.n ~= "" and data.n or ("|cff808080" .. L.MAIL_BANK_NO_NAME .. "|r"))
        row.note:ClearAllPoints()
        row.note:SetPoint("TOPLEFT", f, "TOPLEFT", nameW, -(HEAD_H + (i - 1) * LINE_H))
        row.note:SetSize(colW - nameW, LINE_H - 1)
        row.note.text:SetText(data.t)
        row.name:Show()
        row.note:Show()
      end
      for i = #rows + 1, #part.rows do part.rows[i].name:Hide(); part.rows[i].note:Hide(); part.rows[i].entry = nil end
      part.add:ClearAllPoints()
      part.add:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -(HEAD_H + #rows * LINE_H + 2))
      y = y + PartH(info.id) + PART_GAP
    end
    tallest = math.max(tallest, y - PART_GAP)
  end
  for id, part in pairs(parts) do if not shown[id] then part.frame:Hide() end end
  -- the window: as wide as its columns, as high as the tallest (at most the height set by its corner: scrolled)
  local n = math.max(1, #cols)
  local innerW = n * colW + (n - 1) * COL_GAP
  child:SetSize(innerW, math.max(1, tallest))
  local viewMax = math.max(VIEW_MIN, tonumber(Layout().h) or VIEW_MAX)
  local viewH = math.max(VIEW_MIN, math.min(tallest, viewMax))
  win:SetSize(PAD + innerW + 6 + ARROWS_W + PAD - 6, TITLE_H + 10 + viewH + 14)
  scroll:SetSize(innerW, viewH)
  local most = math.max(0, tallest - viewH)
  local at = math.min(scroll.offset or 0, most)
  scroll.offset, scroll.most = at, most
  scroll:SetVerticalScroll(at)
  upButton:SetShown(most > 0)
  downButton:SetShown(most > 0)
  upButton:SetEnabled(at > 0)
  downButton:SetEnabled(at < most)
  Anchor() -- (its height known: under the Recipients window, or beside it when there is no room)
  local notes = M.UI and M.UI.Notes and M.UI.Notes() -- (the Notes button: pressed while this is shown)
  if notes then if win:IsShown() then notes:LockHighlight() else notes:UnlockHighlight() end end
end
M.BankRefresh = function() Refresh() end

local function Scroll(delta)
  scroll.offset = math.max(0, math.min(scroll.most or 0, (scroll.offset or 0) - delta * LINE_H * 2))
  Refresh()
end

-- A line of a part brought into view (below what shows: scrolled down to it)
local function Show(part, i)
  local top = 0
  local _, _, _, _, y = part.frame:GetPoint(1)
  top = -(y or 0) + HEAD_H + (i - 1) * LINE_H
  local viewH = scroll:GetHeight() or 0
  if top + LINE_H > (scroll.offset or 0) + viewH then scroll.offset = top + LINE_H + ADD_H - viewH end
  if top < (scroll.offset or 0) then scroll.offset = top end
  Refresh()
end

-- Add a note: a new line, its name typed, then (Enter) what it holds; left empty (Escape, or nothing typed): taken out
function AddClicked(self)
  local id = self.entry and self.entry.add
  if not id then return end
  Click()
  local at = M.BankAdd(id, "", "")
  if not at then return end
  Refresh()
  local part = parts[id]
  if not part then return end
  Show(part, at)
  local row = part.rows[at]
  local function Empty()
    local data = M.BankRows(id)[at]
    if data and data.n == "" and data.t == "" then M.BankRemove(id, at) end
    Refresh()
  end
  Edit(row.name, "", M.BANK_NAME_MAX or 32, function(name, how)
    M.BankSetName(id, at, name)
    Refresh()
    if how == "enter" then
      Edit(row.note, "", M.NOTE_MAX or 120, function(note) M.BankSetNote(id, at, note); Empty() end, Empty)
    else
      Empty()
    end
  end, Empty, true)
end

---------------------------------------------------------------------------
-- An account's name dragged: the window shown as it would be (the part framed in gold where it would go), put there
---------------------------------------------------------------------------
local function Cursor()
  local x, y = GetCursorPosition()
  local s = child:GetEffectiveScale()
  return x / s, y / s
end

-- Where it would go: { col = n, at = n } (in column n, before its n-th part) or { new = n } (a new column, n-th)
local function Target()
  local x, y = Cursor()
  local left, top = child:GetLeft(), child:GetTop()
  if not (left and top) then return nil end
  local cols, colW = drag and drag.base or RealColumns(), ColW() -- (the places as they were when the drag began)
  local cx = x - left
  local c = math.floor(cx / (colW + COL_GAP)) + 1
  if cx < 0 then return { new = 1 } end
  if c > #cols then return { new = #cols + 1 } end
  local within = cx - (c - 1) * (colW + COL_GAP)
  if within < colW * .2 then return { new = c } end -- (its left edge: a new column there)
  if within > colW * .8 then return { new = c + 1 } end -- (its right edge: a new column after it)
  local cy, yAt = top - y, 0
  for n, part in ipairs(cols[c]) do
    local h = PartH(part.id)
    if cy < yAt + h / 2 then return { col = c, at = n } end
    yAt = yAt + h + PART_GAP
  end
  return { col = c, at = #cols[c] + 1 }
end

local function Copy(cols)
  local out = {}
  for c, col in ipairs(cols) do
    out[c] = {}
    for n, part in ipairs(col) do out[c][n] = part end
  end
  return out
end

-- The columns once that part is put there: taken out of its own (a column left empty: gone, the places after it one
-- less), then put in its place
local function Arrange(cols, id, target)
  cols = Copy(cols)
  if not target then return cols end
  local moved, from
  for c, col in ipairs(cols) do
    for n = #col, 1, -1 do if col[n].id == id then moved, from = table.remove(col, n), c end end
  end
  if not moved then return cols end
  target = { col = target.col, at = target.at, new = target.new }
  if #cols[from] == 0 then
    table.remove(cols, from)
    if target.col and target.col > from then target.col = target.col - 1
    elseif target.col == from then target.col, target.new = nil, from end
    if target.new and target.new > from then target.new = target.new - 1 end
  end
  if target.new then
    table.insert(cols, math.max(1, math.min(target.new, #cols + 1)), { moved })
  else
    local col = cols[target.col]
    if not col then table.insert(cols, { moved }) else table.insert(col, math.min(target.at, #col + 1), moved) end
  end
  return cols
end

local function Same(a, b)
  return a and b and a.col == b.col and a.at == b.at and a.new == b.new
end

function StartDrag(id)
  if editor and editor:IsShown() then editor:Hide() end
  if GameTooltip then GameTooltip:Hide() end
  drag = { id = id, base = RealColumns() }
  Refresh()
  -- the window shown as it would be, the part where it would go, as the mouse moves
  win:SetScript("OnUpdate", function()
    local target = Target()
    if target and not Same(target, drag.target) then
      drag.target = target
      drag.preview = Arrange(drag.base, id, target)
      Refresh()
    end
  end)
end

local function Move(id, target) SaveColumns(Arrange(RealColumns(), id, target)) end
M.BankMove = function(id, target) Move(id, target); Refresh() end -- (for its test)

function StopDrag()
  if not drag then return end
  win:SetScript("OnUpdate", nil)
  local d = drag
  local target = d.target or Target()
  drag = nil
  Move(d.id, target)
  Refresh()
end

---------------------------------------------------------------------------
-- The corner: the columns' width and the view's height
---------------------------------------------------------------------------
local function StartSize()
  local x, y = GetCursorPosition()
  local s = win:GetEffectiveScale()
  sizing = { x = x / s, y = y / s, w = ColW(), h = scroll:GetHeight() or VIEW_MAX, n = math.max(1, #Columns()) }
  win:SetScript("OnUpdate", function()
    local cx, cy = GetCursorPosition()
    cx, cy = cx / s, cy / s
    local lay = Layout()
    lay.w = math.floor(math.max(COL_MIN, math.min(COL_MAX, sizing.w + (cx - sizing.x) / sizing.n)) + .5)
    lay.h = math.floor(math.max(VIEW_MIN, sizing.h + (sizing.y - cy)) + .5)
    Refresh()
  end)
end
local function StopSize()
  if not sizing then return end
  sizing = nil
  win:SetScript("OnUpdate", nil)
  Refresh()
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------
-- Its place, never over the Recipients window: under it when that one is beside the mail window (beside it, when
-- there is no room under it), else beside the mail window (the Recipients window being above it). Looked at again each
-- time either window changes.
function Anchor()
  if not win then return end
  local panel = UI().Panel and UI().Panel()
  win:ClearAllPoints()
  local beside = false
  if panel and panel:IsShown() and MailFrame then
    local _, rel, relPoint = panel:GetPoint(1)
    beside = rel == MailFrame and relPoint == "TOPRIGHT"
  end
  if beside then
    local bottom = panel:GetBottom()
    if bottom and bottom - (win:GetHeight() or 0) - 2 < 0 then
      win:SetPoint("TOPLEFT", panel, "TOPRIGHT", 4, 0)
    else
      win:SetPoint("TOPLEFT", panel, "BOTTOMLEFT", 0, -2)
    end
  elseif MailFrame then
    win:SetPoint("TOPLEFT", MailFrame, "TOPRIGHT", 4, 0)
  end
end
M.BankAnchor = function() if win and win:IsShown() then Anchor() end end

local function Arrow(dir, onClick)
  local b = CreateFrame("Button", nil, win)
  b:SetSize(18, 16)
  b:SetNormalTexture("Interface\\Buttons\\UI-ScrollBar-Scroll" .. dir .. "Button-Up")
  b:SetPushedTexture("Interface\\Buttons\\UI-ScrollBar-Scroll" .. dir .. "Button-Down")
  b:SetDisabledTexture("Interface\\Buttons\\UI-ScrollBar-Scroll" .. dir .. "Button-Disabled")
  b:SetHighlightTexture("Interface\\Buttons\\UI-ScrollBar-Scroll" .. dir .. "Button-Highlight", "ADD")
  b:SetScript("OnClick", function() Click(); onClick() end)
  return b
end

local function Build()
  win = CreateFrame("Frame", "ClaraMailBank", SendMailFrame or UIParent, "DefaultPanelTemplate")
  win:EnableMouse(true)
  win:SetFrameStrata("HIGH")
  win:Hide()
  if win.Bg then win.Bg:SetVertexColor(.32, .32, .34) end
  if win.SetTitle then win:SetTitle(L.MAIL_BANK_TITLE) elseif win.TitleContainer then win.TitleContainer.TitleText:SetText(L.MAIL_BANK_TITLE) end
  local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", 1, 0)
  close:SetScript("OnClick", function() Click(); M.ToggleBank(false) end)
  win.close = close
  -- Import, left of the close button: lines pasted ("Name = what it holds"; an account's name alone, or "[NAME]", starts
  -- its part)
  local import = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
  import:SetSize(64, 18)
  import:SetNormalFontObject(GameFontNormalSmall)
  import:SetHighlightFontObject(GameFontHighlightSmall)
  import:SetText(L.MAIL_IMPORT)
  import:SetPoint("RIGHT", close, "LEFT", -2, 0)
  import:SetScript("OnClick", function()
    Click()
    local box = UI().TextBox and UI().TextBox()
    if not box then return end
    box:Open(L.MAIL_BANK_IMPORT_TITLE, L.MAIL_BANK_IMPORT_HINT, nil, L.PROFILE_IMPORT, function(text)
      local list, sections = Parts(), {}
      for _, part in ipairs(list) do sections[part.name:lower()] = part.id end
      local n = M.BankImport(text, list[1] and list[1].id, sections)
      box:Hide()
      if ns.Print then ns.Print(L.MAIL_BANK_IMPORTED:format(n)) end
      Refresh()
    end)
  end)
  import:SetScript("OnEnter", function(self)
    if not GameTooltip then return end
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(L.MAIL_IMPORT)
    GameTooltip:AddLine(L.MAIL_BANK_IMPORT_TIP, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  import:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  if UI().Skin then UI().Skin("button", import) end
  win.import = import
  -- the parts, in a view that scrolls
  scroll = CreateFrame("ScrollFrame", nil, win)
  scroll:SetPoint("TOPLEFT", win, "TOPLEFT", PAD, -(TITLE_H + 10))
  child = CreateFrame("Frame", nil, scroll)
  child:SetSize(COL_W, 1)
  scroll:SetScrollChild(child)
  scroll.offset = 0
  scroll:EnableMouseWheel(true)
  scroll:SetScript("OnMouseWheel", function(_, delta) Scroll(delta) end)
  win:EnableMouseWheel(true)
  win:SetScript("OnMouseWheel", function(_, delta) Scroll(delta) end)
  upButton = Arrow("Up", function() Scroll(1) end)
  upButton:SetPoint("TOPRIGHT", win, "TOPRIGHT", -PAD + 4, -(TITLE_H + 10))
  downButton = Arrow("Down", function() Scroll(-1) end)
  downButton:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -PAD + 4, 22)
  -- the corner: drag to resize; a right click: the size it had at first
  grip = CreateFrame("Button", "ClaraMailBankGrip", win)
  grip:SetSize(16, 16)
  grip:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -4, 4)
  grip:SetFrameLevel(win:GetFrameLevel() + 10)
  grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
  grip:RegisterForClicks("RightButtonUp")
  grip:SetScript("OnMouseDown", function(_, button) if button == "LeftButton" then StartSize() end end)
  grip:SetScript("OnMouseUp", function(_, button) if button == "LeftButton" then StopSize() end end)
  grip:SetScript("OnClick", function(_, button)
    if button ~= "RightButton" then return end
    local lay = Layout()
    lay.w, lay.h = nil, nil
    Refresh()
  end)
  grip:SetScript("OnEnter", function(self)
    if not GameTooltip then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(L.MAIL_BANK_GRIP_TIP, 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  grip:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  win.grip = grip
  win:SetScript("OnHide", function()
    if editor then editor:Hide() end
    if drag then drag = nil end
    sizing = nil
    win:SetScript("OnUpdate", nil)
  end)
  if UI().Skin then UI().Skin("window", win); UI().Skin("close", close) end
  win.Refresh = Refresh
end

-- (for its test: the parts shown, column by column, as text; their cells)
M.BankLines = function()
  local out = {}
  if not win then return out end
  for _, col in ipairs(Columns()) do
    for _, info in ipairs(col) do
      out[#out + 1] = "[" .. info.name .. "]"
      for _, data in ipairs(M.BankRows(info.id)) do out[#out + 1] = data.n .. ": " .. data.t end
      out[#out + 1] = "+"
    end
  end
  return out
end
local hidden = { IsShown = function() return false end }
M.BankCells = function()
  local out = {}
  for _, col in ipairs(win and Columns() or {}) do
    for _, info in ipairs(col) do
      local part = parts[info.id]
      if part then
        for i = 1, #M.BankRows(info.id) do
          local row = part.rows[i]
          if row then out[#out + 1] = { name = row.name, note = row.note, add = hidden, entry = row.entry } end
        end
        out[#out + 1] = { name = hidden, note = hidden, add = part.add }
      end
    end
  end
  return out
end
M.BankPart = function(id) return parts[id] end -- (for its test)

function M.BankShown() return win ~= nil and win:IsShown() end

-- Notes: shown or shut (on: shown; false: shut; nil: the other)
function M.ToggleBank(on)
  if not win then Build() end
  if on == nil then on = not win:IsShown() end
  M.db.bankOpen = on and true or nil
  if on then
    Anchor()
    win:Show()
    Refresh()
  else
    win:Hide()
    local notes = M.UI and M.UI.Notes and M.UI.Notes()
    if notes then notes:UnlockHighlight() end
  end
end

-- The mailbox opened: as it was left (with the Recipients window)
local onShow = M.OnShow
function M.OnShow(...)
  if onShow then onShow(...) end
  local panel = UI().Panel and UI().Panel()
  if M.db and M.db.bankOpen and panel and panel:IsShown() then M.ToggleBank(true) end
end
