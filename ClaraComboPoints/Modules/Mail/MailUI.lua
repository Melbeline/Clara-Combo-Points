-- Clara Combo Points - the mail module's window (MailData.lua holds its data): a button at the Send Mail
-- window's bottom right (above Cancel, right of Send Money / C.O.D.) opens, above it (beside it when there is no
-- room above), the
-- characters mail was sent to, three to a row, newest first (top left, then left to right); the
-- mouse wheel shows older ones. A click puts the name in To; a right-click puts the character in
-- categories (several at once). Sort by: the newest first, or a category's characters first, in a
-- framed block. Add/remove categories: add one, delete one, reset them, or reset everything. Export /
-- Import (title bar): the whole of it as a line of text, for another account. Under Sort by, a button for each
-- category (and All): one click shows that category's characters alone. Sort by "By category": each category in a
-- framed block of its own, its name above it, the others last. A search box under them: only the names holding
-- what is typed (case and accents ignored). A name dragged to another place: the player's own order (My order),
-- the list showing where it goes as it moves; the name mailed last stays first (top left) all the same. The game's own window
-- look; ClassicUI's when it runs (its ClaraMailSkin: Modules/ClassicUI/Windows/ClaraMail.lua).

local ADDON, ns = ...
local L = ns.L
local M = ns.Mail
if not M then return end

local COLS, ROWS = 3, 5
local TITLE_H, SORT_ROW_H, CHIP_H, SEARCH_H = 24, 26, 22, 24 -- the title bar; the Sort by row; a line of category
-- buttons; the search box
local chipLines = 1 -- lines of category buttons (they wrap)
-- The height above the names: the title bar, Sort by, the category buttons, the search box
local function Top() return TITLE_H + SORT_ROW_H + chipLines * CHIP_H + SEARCH_H end
local ROW_H, NAME_H = 28, 22    -- a row of names; a name's button
local GAP, PAD = 6, 12          -- between names; the window's margins
local ARROWS_W = 20             -- the scroll bar, right of the names
local THUMB_MIN = 23            -- the scroll bar's thumb at its shortest (the game's minThumbExtent)
local BLOCK_PAD = 3             -- the sorted category's frame, around its names

local panel, toggle, sortButton, manage, exportButton, importButton, emptyText, upButton, downButton
local track, thumb -- the scroll bar's track and thumb, between its arrows
local cells, rows = {}, {}
local first = 0 -- rows scrolled past
local textBox
local query = "" -- the search box's text, as a search key (ns:SearchKey: case and accents ignored)
local searchBox
local filter -- the category shown alone (its button), or nil: all
local chips, titles = {}, {} -- the category buttons; the categories' names over their blocks (By category)
local drag -- a name being dragged: { entry, key, order, base, target = { key, after } or nil } (below)

local function Skin(kind, frame)
  local classic = ns.ClassicUIPrivate -- (ClassicUI built in, running)
  if classic and classic.ClaraMailSkin then
    classic.ClaraMailSkin(kind, frame)
  elseif kind == "window" then
    ns:DressWindow(frame, { portrait = false }) -- (Look.lua: Classic's dialog edge in the Light version)
  end
end

local function ClickSound()
  if SOUNDKIT and PlaySound then PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) end
end

---------------------------------------------------------------------------
-- The game's menus, opened on a button of ours; a click on that button while its menu is open
-- closes it (as Options.lua's)
---------------------------------------------------------------------------
local function MenuOpen(owner)
  local menu = owner.menu
  return menu ~= nil and menu:IsShown() and (not menu.GetOwnerRegion or menu:GetOwnerRegion() == owner)
end
local function OwnerHandlesPress(self, _, event)
  return event == "GLOBAL_MOUSE_DOWN" and MenuOpen(self)
end
local function ToggleMenu(owner, generator)
  if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
  if MenuOpen(owner) then
    owner.menu:Close()
    owner.menu = nil
    return
  end
  owner.HandlesGlobalMouseEvent = OwnerHandlesPress
  owner.menu = MenuUtil.CreateContextMenu(owner, generator)
end

---------------------------------------------------------------------------
-- The list
---------------------------------------------------------------------------
local Refresh, Anchor, Thumb

local function SortName(id)
  if id == "last" then return L.MAIL_SORT_LAST end
  if id == "bycat" then return L.MAIL_SORT_BYCAT end
  return M.CategoryName(id) or L.MAIL_SORT_LAST
end

-- The names in their cells: the sorted category's first, its last row filled with empty cells,
-- then the others. Returns the cells and how many rows the category's take.
local function Matches(r)
  if query == "" then return true end
  local key = r and r.name and (ns.SearchKey and ns:SearchKey(r.name) or r.name:lower())
  return key ~= nil and key:find(query, 1, true) ~= nil
end

local function Shown(r) return Matches(r) and (not filter or r.cats[filter] == true) end

-- The list's lines: { names = { up to COLS entries }, block = framed, top = its frame's first line, bottom = its
-- last } or { title = a category's name } (By category). Sorted by a category: its characters first, framed; By
-- category: each category's in a block of its own, its name above it, then the others; the category button: that
-- category's alone; the search: the names holding the text. without: that name left out (a name dragged: the
-- places the mouse points at, below).
local function Sort() return M.db.sort end

local function Layout(without)
  local lines = {}
  local match, show = Matches, Shown
  local function Matches(r) return r ~= without and match(r) end
  local function Shown(r) return r ~= without and show(r) end
  local function AddNames(list, block)
    local n = #list
    for i = 1, n, COLS do
      local line = { names = {}, block = block, top = block and i == 1, bottom = block and i + COLS > n }
      for c = 1, COLS do line.names[c] = list[i + c - 1] end
      lines[#lines + 1] = line
    end
  end
  if Sort() == "bycat" then
    local all, placed = M.Sorted("bycat"), {}
    for _, c in ipairs(M.Categories()) do
      if not filter or filter == c.id then
        local list = {}
        for _, r in ipairs(all) do
          if r.cats[c.id] and Matches(r) then list[#list + 1] = r; placed[r] = true end
        end
        if #list > 0 then
          lines[#lines + 1] = { title = c.name }
          AddNames(list, true)
        end
      end
    end
    if not filter then
      local list = {}
      for _, r in ipairs(all) do if not placed[r] and Matches(r) then list[#list + 1] = r end end
      if #list > 0 then
        if #lines > 0 then lines[#lines + 1] = { title = L.MAIL_NO_CATEGORY } end
        AddNames(list, false)
      end
    end
    return lines
  end
  local all, total = M.Sorted(Sort())
  local block, rest = {}, {}
  for i, r in ipairs(all) do
    if Shown(r) then
      if i <= total then block[#block + 1] = r else rest[#rest + 1] = r end
    end
  end
  AddNames(block, true)
  AddNames(rest, false)
  return lines
end

local function Scroll(delta)
  first = first - delta
  Refresh()
end

-- A name chosen: in To (MailUI2: the items given to that character attached).
local function Choose(r)
  if not (SendMailNameEditBox and r) then return end
  SendMailNameEditBox:SetText(r.name)
  SendMailNameEditBox:ClearFocus()
  if M.Chosen then M.Chosen(r.name) end
end

local function NameTooltip(self)
  local r = self.entry
  if not (r and GameTooltip) then return end
  GameTooltip:SetOwner(self, "ANCHOR_TOP")
  local note = M.Note and M.Note(r.name) -- (its note: after the name, on its line, "Name - note")
  GameTooltip:SetText(note and (r.name .. " - " .. note) or r.name, 1, 1, 1)
  local names = M.CategoryNames(r.name)
  if #names > 0 then
    GameTooltip:AddLine(table.concat(names, ", "), 1, .82, 0, true)
  else
    GameTooltip:AddLine(L.MAIL_NO_CATEGORY, .6, .6, .65, true)
  end
  local items = 0 -- (the items that go to it: MailItems.lua)
  if M.ItemGoesTo then
    for _, a in pairs(M.db.items) do if M.ItemGoesTo(a, r.name) then items = items + 1 end end
  end
  if items > 0 then GameTooltip:AddLine(L.MAIL_NAME_ITEMS:format(items), .4, .78, 1, true) end
  GameTooltip:AddLine(L.MAIL_NAME_TIP, .4, 1, .4, true)
  if not M.db.fixed then GameTooltip:AddLine(L.MAIL_NAME_DRAG_TIP, .4, 1, .4, true) end
  GameTooltip:Show()
end

-- A note on a name: a small bubble beside it, the note written in it, the green tick (or Enter) keeps it, Escape
-- leaves it as it was; an empty note: taken away.
local noteBox
local function NoteBubble(cell, name)
  if not noteBox then
    local f = CreateFrame("Frame", "ClaraMailNote", UIParent, "BackdropTemplate")
    f:SetSize(230, 34)
    f:SetFrameStrata("DIALOG")
    f:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      tile = true, tileSize = 16, edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    f:SetBackdropColor(0, 0, 0, .92)
    f:EnableMouse(true)
    local box = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
    box:SetPoint("LEFT", 12, 0)
    box:SetSize(178, 20)
    box:SetAutoFocus(false)
    box:SetMaxLetters(M.NOTE_MAX or 120)
    f.box = box
    local ok = CreateFrame("Button", nil, f)
    ok:SetSize(22, 22)
    ok:SetPoint("LEFT", box, "RIGHT", 6, 0)
    ok:SetNormalAtlas("common-icon-checkmark")
    ok:SetHighlightAtlas("common-icon-checkmark")
    ok:GetHighlightTexture():SetAlpha(.4)
    f.ok = ok
    local function Keep()
      if f.name then M.SetNote(f.name, box:GetText()) end
      box:ClearFocus()
      f:Hide()
      if Refresh then Refresh() end
    end
    f.Keep = Keep
    ok:SetScript("OnClick", Keep)
    ok:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(L.MAIL_NOTE_KEEP, 1, 1, 1)
      GameTooltip:Show()
    end)
    ok:SetScript("OnLeave", function() GameTooltip:Hide() end)
    box:SetScript("OnEnterPressed", Keep)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus(); f:Hide() end)
    if SendMailFrame then SendMailFrame:HookScript("OnHide", function() f:Hide() end) end
    noteBox = f
  end
  local f = noteBox
  f.name = name
  f:ClearAllPoints()
  f:SetPoint("TOPLEFT", cell, "BOTTOMLEFT", 0, -2)
  f.box:SetText(M.Note(name) or "")
  f:Show()
  f.box:SetFocus()
  f.box:HighlightText()
end
ns.MailNoteBubble = function() return noteBox end -- (for its test)

-- Right-click: its categories (boxes), none, its note, or out of the list.
local function NameMenu(self)
  local r = self.entry
  if not r then return end
  local name = r.name
  ToggleMenu(self, function(_, root)
    root:CreateTitle(name)
    for _, c in ipairs(M.Categories()) do
      root:CreateCheckbox(c.name, function() return M.HasCategory(name, c.id) end, function()
        M.SetCategory(name, c.id, not M.HasCategory(name, c.id))
        Refresh()
      end)
    end
    root:CreateDivider()
    root:CreateButton(M.Note(name) and L.MAIL_NOTE_EDIT or L.MAIL_NOTE_ADD, function() NoteBubble(self, name) end)
    root:CreateButton(L.MAIL_RESET_CATEGORY, function()
      M.ClearCategories(name)
      Refresh()
    end)
    root:CreateButton(L.MAIL_REMOVE_NAME, function()
      M.Remove(name)
      Refresh()
    end)
  end)
end

local function Cell(parent, i)
  local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetHeight(NAME_H)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:SetNormalFontObject(GameFontNormalSmall)
  b:SetHighlightFontObject(GameFontHighlightSmall)
  local fs = b:GetFontString()
  if fs then fs:SetWordWrap(false) end
  b:RegisterForDrag("LeftButton")
  b:SetScript("OnDragStart", function(self) if M.DragStart then M.DragStart(self) end end)
  b:SetScript("OnDragStop", function() if M.DragStop then M.DragStop() end end)
  b:SetScript("OnClick", function(self, button)
    if drag or (M.dropped and GetTime() - M.dropped < 0.2) then return end -- (the release of a drag)
    ClickSound()
    if GameTooltip then GameTooltip:Hide() end
    if M.Dropped and M.Dropped(self.entry) then return end -- (an item held: given to that character)
    if button == "RightButton" then NameMenu(self) else Choose(self.entry) end
  end)
  b:SetScript("OnEnter", NameTooltip)
  b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  b:EnableMouseWheel(true)
  b:SetScript("OnMouseWheel", function(_, delta) Scroll(delta) end)
  b:SetScript("OnReceiveDrag", function(self) if M.Dropped then M.Dropped(self.entry) end end)
  Skin("button", b)
  cells[i] = b
  return b
end

-- A row's frame (the sorted category's): a light fill, a grey border; its top on the block's first
-- row, its bottom on its last.
local function Row(parent, r)
  local f = CreateFrame("Frame", nil, parent)
  f:SetFrameLevel(parent:GetFrameLevel())
  local fill = f:CreateTexture(nil, "BACKGROUND")
  fill:SetAllPoints()
  fill:SetColorTexture(.55, .55, .6, .14)
  local lines = {}
  for k, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
    local t = f:CreateTexture(nil, "BORDER")
    t:SetColorTexture(.62, .62, .66, .85)
    if side == "TOP" or side == "BOTTOM" then
      t:SetPoint(side .. "LEFT")
      t:SetPoint(side .. "RIGHT")
      t:SetHeight(1)
    else
      t:SetPoint("TOP" .. side)
      t:SetPoint("BOTTOM" .. side)
      t:SetWidth(1)
    end
    lines[side] = t
  end
  f.lines = lines
  f:Hide()
  rows[r] = f
  return f
end

-- The widest name listed, as a cell's label shows it (+ the button's margins): no name is cut.
local measure
local function NeedCell()
  if not measure then
    measure = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    measure:Hide()
  end
  local widest = 0
  local list = M.Sorted()
  for _, entry in ipairs(list) do
    measure:SetText(entry.name)
    widest = math.max(widest, measure:GetStringWidth() or 0)
  end
  return math.ceil(widest) + 16
end
-- The window's width for those cells (at least the mail window's)
local function NeedWidth()
  return 2 * PAD + ARROWS_W + COLS * NeedCell() + (COLS - 1) * GAP
end

-- The category buttons: All, then each category, on as many lines as the window's width needs (their names whole)
local function LayChips()
  local list = { { id = nil, name = L.MAIL_FILTER_ALL } }
  local known = false
  for _, c in ipairs(M.Categories()) do
    list[#list + 1] = c
    if c.id == filter then known = true end
  end
  if filter and not known then filter = nil end -- (its category deleted)
  local width = panel:GetWidth() - 2 * PAD - ARROWS_W
  local x, line = 0, 1
  for i, c in ipairs(list) do
    local b = chips[i]
    if not b then
      b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
      b:SetHeight(CHIP_H - 2)
      b:SetNormalFontObject(GameFontNormalSmall)
      b:SetHighlightFontObject(GameFontHighlightSmall)
      b:SetScript("OnClick", function(self)
        ClickSound()
        filter = (filter ~= self.id) and self.id or nil -- (its own button again: all)
        first = 0
        Refresh()
      end)
      b:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(self.id and L.MAIL_FILTER_TIP or L.MAIL_FILTER_ALL_TIP, 1, 1, 1, 1, true)
        GameTooltip:Show()
      end)
      b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      Skin("button", b)
      chips[i] = b
    end
    b.id = c.id
    b:SetText(c.name)
    local fs = b:GetFontString()
    local w = math.ceil((fs and fs:GetStringWidth() or 40) + 16)
    if x > 0 and x + w > width then x, line = 0, line + 1 end
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD + x, -(TITLE_H + SORT_ROW_H + (line - 1) * CHIP_H))
    b:SetWidth(w)
    b:Show()
    x = x + w + 4
  end
  for i = #list + 1, #chips do chips[i]:Hide() end
  -- after them: Notes, the banks' contents (MailBank.lua) opened or shut
  if M.ToggleBank then
    local b = chips.notes
    if not b then
      b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
      b:SetHeight(CHIP_H - 2)
      b:SetNormalFontObject(GameFontNormalSmall)
      b:SetHighlightFontObject(GameFontHighlightSmall)
      b:SetText(L.MAIL_NOTES)
      b:SetScript("OnClick", function() ClickSound(); M.ToggleBank() end)
      b:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L.MAIL_BANK_TITLE)
        GameTooltip:AddLine(L.MAIL_NOTES_TIP, 1, 1, 1, true)
        GameTooltip:Show()
      end)
      b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
      Skin("button", b)
      chips.notes = b
    end
    local fs = b:GetFontString()
    local w = math.ceil((fs and fs:GetStringWidth() or 40) + 16)
    if x > 0 and x + w > width then x, line = 0, line + 1 end
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD + x, -(TITLE_H + SORT_ROW_H + (line - 1) * CHIP_H))
    b:SetWidth(w)
    b:Show()
    if M.BankShown and M.BankShown() then b:LockHighlight() else b:UnlockHighlight() end
  end
  chipLines = line
  chips.count = #list
end

-- The buttons' look: the category shown alone, pressed
local function ChipStates()
  for i = 1, chips.count or 0 do
    local b = chips[i]
    local on = b.id == filter
    if on then b:LockHighlight() else b:UnlockHighlight() end
    local fs = b:GetFontString()
    if fs then
      if on then fs:SetTextColor(1, 1, 1) else fs:SetTextColor(1, .82, 0) end
    end
  end
end

local function Height() return Top() + 10 + ROWS * ROW_H + 8 end

-- The cells' places: the window's width shared out (it follows the mail window's, wider when a name needs it).
local function Place()
  LayChips()
  panel:SetHeight(Height())
  local w = panel:GetWidth()
  -- the title: in the middle of the title bar, or of the room left of Export when Export would cover it
  local tt = panel.TitleContainer and panel.TitleContainer.TitleText
  if tt and exportButton and exportButton:GetLeft() and panel:GetLeft() then
    local exportAt = exportButton:GetLeft() - panel:GetLeft()
    local half = math.ceil((tt:GetStringWidth() or 0) / 2) + 4
    tt:ClearAllPoints()
    if w / 2 + half <= exportAt then
      tt:SetPoint("CENTER", panel.TitleContainer, "CENTER", 0, 0)
    else
      tt:SetPoint("CENTER", panel, "TOPLEFT", math.floor((PAD + exportAt) / 2), -(TITLE_H / 2) + 1)
    end
  end
  local inner = w - 2 * PAD - ARROWS_W
  local cellW = math.max(math.floor((inner - (COLS - 1) * GAP) / COLS), NeedCell())
  panel.cellW = cellW
  local top = -(Top() + 10)
  for r = 1, ROWS do
    local y = top - (r - 1) * ROW_H
    local row = rows[r]
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD - BLOCK_PAD, y + BLOCK_PAD)
    row:SetSize(COLS * cellW + (COLS - 1) * GAP + 2 * BLOCK_PAD, NAME_H + 2 * BLOCK_PAD)
    titles[r]:ClearAllPoints()
    titles[r]:SetPoint("BOTTOMLEFT", panel, "TOPLEFT", PAD + 2, y - NAME_H + 2)
    for c = 1, COLS do
      local b = cells[(r - 1) * COLS + c]
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD + (c - 1) * (cellW + GAP), y)
      b:SetWidth(cellW)
      local fs = b:GetFontString()
      if fs then fs:SetWidth(cellW - 10) end
    end
  end
  -- under the category buttons: the search box, then the names, the arrows, the empty list's words
  searchBox:ClearAllPoints()
  searchBox:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD + 6, -(TITLE_H + SORT_ROW_H + chipLines * CHIP_H + 2))
  searchBox:SetPoint("RIGHT", panel, "RIGHT", -PAD - ARROWS_W, 0)
  panel.wheel:ClearAllPoints()
  panel.wheel:SetPoint("TOPLEFT", PAD, -(Top() + 6))
  panel.wheel:SetPoint("BOTTOMRIGHT", -PAD, 6)
  upButton:ClearAllPoints()
  upButton:SetPoint("TOPRIGHT", -PAD + 2, -(Top() + 10))
  emptyText:ClearAllPoints()
  emptyText:SetPoint("TOPLEFT", PAD, -(Top() + 14))
  emptyText:SetPoint("RIGHT", -PAD - ARROWS_W, 0)
  -- the Sort by row: the list takes what the label and the button leave
  local label = panel.sortLabel
  local room = w - 2 * PAD - (label:GetStringWidth() or 40) - 6 - 8 - manage:GetWidth()
  sortButton:SetWidth(math.max(80, math.min(170, room)))
end

function Refresh()
  if not (panel and panel:IsShown()) then return end
  -- the categories changed (one added, renamed, deleted): their buttons laid out again
  local sig = {}
  for _, c in ipairs(M.Categories()) do sig[#sig + 1] = c.id .. "=" .. c.name end
  sig = table.concat(sig, "|")
  if sig ~= panel.chipSig then panel.chipSig = sig; Place() end
  ChipStates()
  local lines = Layout()
  first = math.max(0, math.min(first, #lines - ROWS))
  local names = 0
  for r = 1, ROWS do
    local line = lines[first + r]
    local row = rows[r]
    local boxed = line and line.block or false
    row:SetShown(boxed)
    if boxed then
      row.lines.TOP:SetShown(line.top)
      row.lines.BOTTOM:SetShown(line.bottom)
    end
    titles[r]:SetText(line and line.title or "")
    titles[r]:SetShown(line ~= nil and line.title ~= nil)
    for c = 1, COLS do
      local b = cells[(r - 1) * COLS + c]
      local entry = line and line.names and line.names[c]
      b.entry = entry or nil
      if entry then
        b:SetText(entry.name)
        b:Show()
        -- the name dragged: where it would go, faint and lit
        local moving = drag ~= nil and entry == drag.entry
        b:SetAlpha(moving and 0.45 or 1)
        if moving then b:LockHighlight() else b:UnlockHighlight() end
        names = names + 1
      else
        b:Hide()
      end
    end
  end
  upButton:SetEnabled(first > 0)
  downButton:SetEnabled(first + ROWS < #lines)
  upButton.Look()
  downButton.Look()
  Thumb(#lines)
  emptyText:SetShown(#lines == 0)
  emptyText:SetText((query ~= "" or filter) and L.MAIL_SEARCH_NONE or L.MAIL_EMPTY)
  sortButton.text:SetText(SortName(Sort()))
end
M.Changed = function()
  if panel and panel:IsShown() then
    Anchor()
    Place()
  end
  Refresh()
end

---------------------------------------------------------------------------
-- Sort by, Add/remove categories, Export / Import
---------------------------------------------------------------------------
local function SortMenu(self)
  ToggleMenu(self, function(_, root)
    root:CreateRadio(L.MAIL_SORT_LAST, function() return M.db.sort == "last" end, function()
      M.db.sort = "last"
      first = 0
      Refresh()
    end)
    root:CreateRadio(L.MAIL_SORT_BYCAT, function() return M.db.sort == "bycat" end, function()
      M.db.sort = "bycat"
      first = 0
      Refresh()
    end)
    for _, c in ipairs(M.Categories()) do
      root:CreateRadio(c.name, function() return M.db.sort == c.id end, function()
        M.db.sort = c.id
        first = 0
        Refresh()
      end)
    end
  end)
end

local function AskAdd()
  ns:AskText(L.MAIL_ADD_ASK, "", L.MAIL_ADD, function(text)
    local id, why = M.AddCategory(text)
    if not id then
      ns:ShowError(why == "exists" and L.MAIL_ADD_EXISTS or L.MAIL_ADD_EMPTY)
      return
    end
    Refresh()
  end)
end

local function AskDelete(c)
  local n = #M.Members(c.id)
  ns:Ask(L.MAIL_DELETE_ASK:format(c.name, n), false, { L.MAIL_DELETE, function()
    M.DeleteCategory(c.id)
    Refresh()
  end }, { L.CANCEL })
end

local function ManageMenu(self)
  ToggleMenu(self, function(_, root)
    root:CreateButton(L.MAIL_ADD_CATEGORY, AskAdd)
    root:CreateDivider()
    root:CreateTitle(L.MAIL_DELETE_TITLE)
    for _, c in ipairs(M.Categories()) do
      root:CreateButton("|TInterface\\Buttons\\UI-GroupLoot-Pass-Up:14:14|t " .. c.name, function() AskDelete(c) end)
    end
    root:CreateDivider()
    root:CreateCheckbox(L.MAIL_DRAG, function() return not M.db.fixed end, function()
      M.db.fixed = (not M.db.fixed) or nil
    end)
    root:CreateDivider()
    root:CreateButton(L.MAIL_RESET_CATEGORIES, function()
      ns:Ask(L.MAIL_RESET_CATEGORIES_ASK, true, { L.MAIL_RESET, function()
        M.ResetCategories()
        Refresh()
      end }, { L.CANCEL })
    end)
    root:CreateButton(L.MAIL_RESET_ALL, function()
      ns:Ask(L.MAIL_RESET_ALL_ASK, true, { L.MAIL_RESET, function()
        M.ResetAll()
        first = 0
        Refresh()
      end }, { L.CANCEL })
    end)
  end)
end

local function TextBox()
  if not textBox and ns.TextDialog then
    textBox = ns.TextDialog(UIParent)
    textBox:SetFrameStrata("FULLSCREEN_DIALOG") -- (dressed as Clara's other windows: Look.lua)
  end
  return textBox
end

local function Export()
  local box = TextBox()
  if box then box:Open(L.MAIL_EXPORT_TITLE, L.MAIL_EXPORT_HINT, M.Export(), L.SELECT_ALL, function() box:SelectAll() end) end
end

local function Import()
  local box = TextBox()
  if not box then return end
  box:Open(L.MAIL_IMPORT_TITLE, L.MAIL_IMPORT_HINT, nil, L.PROFILE_IMPORT, function(text)
    local data, why = M.ReadExport(text)
    if not data then
      box:ShowStatus(false, why)
      return
    end
    ns:Ask(L.MAIL_IMPORT_ASK, true, { L.PROFILE_IMPORT, function()
      M.Import(data)
      box:Hide()
      first = 0
      Refresh()
    end }, { L.CANCEL })
  end)
end

---------------------------------------------------------------------------
-- The window, and its button by To
---------------------------------------------------------------------------
local function SmallButton(parent, label, w, onClick, tip)
  local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(w, 18)
  b:SetNormalFontObject(GameFontNormalSmall)
  b:SetHighlightFontObject(GameFontHighlightSmall)
  b:SetText(label)
  b:SetScript("OnClick", function(self) ClickSound(); onClick(self) end)
  if tip then
    b:SetScript("OnEnter", function(self)
      if not GameTooltip then return end
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:SetText(label)
      GameTooltip:AddLine(tip, 1, 1, 1, true)
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  end
  Skin("button", b)
  return b
end

-- The scroll bar right of the names, in the game's own look (MinimalScrollBar, Blizzard_SharedXML: the letter's, in
-- the mail window): its arrows, its track, and a thumb as long as the share of the list shown (the whole track when
-- the list fits), dragged to scroll; a click on the track above or below the thumb scrolls a page.
local function ArrowButton(parent, dir, onClick)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(17, 11)
  local atlas = "minimal-scrollbar-arrow-" .. (dir == "Up" and "top" or "bottom")
  local tex = b:CreateTexture(nil, "ARTWORK")
  b.Texture = tex
  local function Look()
    local on = b:IsEnabled()
    local name = atlas
    if on and b.down then name = atlas .. "-down" elseif on and b.over then name = atlas .. "-over" end
    tex:SetAtlas(name, true)
    tex:SetDesaturated(not on)
    tex:ClearAllPoints()
    tex:SetPoint("CENTER", (on and b.down) and 1 or 0, (on and b.down) and -1 or 0)
  end
  b.Look = Look
  b:SetScript("OnEnter", function() b.over = true; Look() end)
  b:SetScript("OnLeave", function() b.over, b.down = false, false; Look() end)
  b:SetScript("OnMouseDown", function() b.down = true; Look() end)
  b:SetScript("OnMouseUp", function() b.down = false; Look() end)
  b:SetScript("OnClick", function()
    if SOUNDKIT and PlaySound then PlaySound(SOUNDKIT.SCROLLBAR_STEP or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) end
    onClick()
  end)
  Look()
  return b
end

-- Three pieces stacked (a top, a middle that stretches, a bottom), as the game's track and thumb
local function Pieces(frame, layer)
  local top = frame:CreateTexture(nil, layer)
  top:SetPoint("TOPLEFT")
  local bottom = frame:CreateTexture(nil, layer)
  bottom:SetPoint("BOTTOMLEFT")
  local middle = frame:CreateTexture(nil, layer)
  middle:SetPoint("TOPLEFT", top, "BOTTOMLEFT")
  middle:SetPoint("BOTTOMRIGHT", bottom, "TOPRIGHT")
  return top, middle, bottom
end

local function ThumbLook()
  local state = (thumb.down and "-down") or (thumb.over and "-over") or ""
  thumb.Begin:SetAtlas("minimal-scrollbar-small-thumb-top" .. state, true)
  thumb.Middle:SetAtlas("minimal-scrollbar-small-thumb-middle" .. state, true)
  thumb.End:SetAtlas("minimal-scrollbar-small-thumb-bottom" .. state, true)
  -- (the middle cut to the thumb's length rather than stretched, as the game does it)
  local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("minimal-scrollbar-small-thumb-middle" .. state)
  local h = thumb.Middle:GetHeight()
  if type(info) == "table" and (info.height or 0) > 0 and h and h > 0 then
    thumb.Middle:SetTexCoord(0, 1, 0, math.min(h / info.height, 1))
  end
end

-- The thumb's length and place for the list's lines (first: the rows scrolled past)
function Thumb(total)
  local h = track:GetHeight() or 0
  local most = math.max(0, total - ROWS)
  local size = h
  if most > 0 then size = math.min(h, math.max(THUMB_MIN, math.floor(h * ROWS / total + 0.5))) end
  thumb.most, thumb.size = most, size
  thumb:SetHeight(math.max(size, 1))
  thumb:ClearAllPoints()
  thumb:SetPoint("TOP", track, "TOP", 0, -(most > 0 and (h - size) * first / most or 0))
  ThumbLook()
end

local function CursorY(frame)
  local _, y = GetCursorPosition()
  return (y or 0) / (frame:GetEffectiveScale() or 1)
end

local function StopDrag()
  if not thumb then return end
  thumb.grab = nil
  thumb.down = false
  thumb:SetScript("OnUpdate", nil)
  ThumbLook()
end

-- Dragged: the list follows the thumb, row by row
local function Dragging()
  local grab = thumb.grab
  if not grab then return end
  local room = (track:GetHeight() or 0) - (thumb.size or 0)
  if room <= 0 or (thumb.most or 0) <= 0 then return end
  local want = math.floor(grab.first + (grab.y - CursorY(track)) / room * thumb.most + 0.5)
  want = math.max(0, math.min(want, thumb.most))
  if want ~= first then
    first = want
    Refresh()
  end
end

local function ScrollBar(parent)
  track = CreateFrame("Frame", nil, parent)
  track:SetWidth(8)
  track:EnableMouse(true)
  track:EnableMouseWheel(true)
  local top, middle, bottom = Pieces(track, "ARTWORK")
  top:SetAtlas("minimal-scrollbar-track-top", true)
  middle:SetAtlas("!minimal-scrollbar-track-middle", true)
  bottom:SetAtlas("minimal-scrollbar-track-bottom", true)
  track:SetScript("OnMouseWheel", function(_, delta) Scroll(delta) end)
  -- a click above or below the thumb: a page up or down
  track:SetScript("OnMouseDown", function(self, button)
    if button and button ~= "LeftButton" then return end
    local y = CursorY(self)
    local thumbTop, thumbBottom = thumb:GetTop(), thumb:GetBottom()
    if thumbTop and y > thumbTop then Scroll(ROWS) elseif thumbBottom and y < thumbBottom then Scroll(-ROWS) end
  end)
  thumb = CreateFrame("Button", nil, track)
  thumb:SetWidth(8)
  if thumb.SetHitRectInsets then thumb:SetHitRectInsets(-4, -4, -4, -4) end
  thumb.Begin, thumb.Middle, thumb.End = Pieces(thumb, "ARTWORK")
  thumb:SetScript("OnEnter", function() thumb.over = true; ThumbLook() end)
  thumb:SetScript("OnLeave", function() thumb.over = false; if not thumb.grab then ThumbLook() end end)
  thumb:SetScript("OnMouseDown", function(self, button)
    if (button and button ~= "LeftButton") or (self.most or 0) <= 0 then return end
    self.grab = { y = CursorY(track), first = first }
    self.down = true
    ThumbLook()
    if SOUNDKIT and PlaySound and SOUNDKIT.U_CHAT_SCROLL_BUTTON then PlaySound(SOUNDKIT.U_CHAT_SCROLL_BUTTON) end
    self:SetScript("OnUpdate", Dragging)
  end)
  thumb:SetScript("OnMouseUp", StopDrag)
  thumb:SetScript("OnHide", StopDrag)
  thumb:SetScript("OnSizeChanged", ThumbLook)
  ThumbLook()
end


-- Above the mail window, as wide as it; beside it when the screen has no room above.
function Anchor()
  local mail = MailFrame
  panel:ClearAllPoints()
  local top, screenTop = mail:GetTop(), UIParent:GetTop()
  local room = 0
  if top and screenTop then
    room = screenTop * UIParent:GetEffectiveScale() / panel:GetEffectiveScale() - top
  end
  local need = NeedWidth()
  if room >= Height() + 4 then
    panel:SetPoint("BOTTOMLEFT", mail, "TOPLEFT", 0, 2)
    if need > (mail:GetWidth() or 0) then
      panel:SetWidth(need) -- (a long name: wider than the mail window)
    else
      panel:SetPoint("BOTTOMRIGHT", mail, "TOPRIGHT", 0, 2)
    end
  else
    panel:SetPoint("TOPLEFT", mail, "TOPRIGHT", 4, 0)
    panel:SetWidth(math.max(338, mail:GetWidth() or 338, need))
  end
  panel:SetHeight(Height())
  if M.BankAnchor then M.BankAnchor() end -- (the banks' contents kept clear of it)
end

local function Build()
  panel = CreateFrame("Frame", "ClaraMailRecipients", SendMailFrame, "DefaultPanelTemplate")
  panel:EnableMouse(true)
  panel:SetFrameStrata("HIGH")
  panel:Hide()
  if panel.Bg then panel.Bg:SetVertexColor(.32, .32, .34) end
  local title = L.MAIL_TITLE
  if panel.SetTitle then panel:SetTitle(title) elseif panel.TitleContainer then panel.TitleContainer.TitleText:SetText(title) end
  local titleText = panel.TitleContainer and panel.TitleContainer.TitleText
  if titleText then -- (in the middle of the title bar, as the mail window's own)
    titleText:ClearAllPoints()
    titleText:SetPoint("CENTER", panel.TitleContainer, "CENTER", 0, 0)
    titleText:SetJustifyH("CENTER")
  end
  local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", 1, 0)
  close:SetScript("OnClick", function()
    ClickSound()
    M.db.open = nil
    panel:Hide()
  end)
  panel.close = close
  -- Export / Import, in the title bar left of the close button
  importButton = SmallButton(panel, L.MAIL_IMPORT, 56, Import, L.MAIL_IMPORT_TIP)
  importButton:SetPoint("RIGHT", close, "LEFT", -2, 0)
  exportButton = SmallButton(panel, L.MAIL_EXPORT, 56, Export, L.MAIL_EXPORT_TIP)
  exportButton:SetPoint("RIGHT", importButton, "LEFT", -2, 0)

  -- Sort by: the list, then Add/remove categories
  local label = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  label:SetText(L.MAIL_SORT_BY)
  label:SetPoint("TOPLEFT", PAD, -(TITLE_H + 9))
  panel.sortLabel = label
  sortButton = CreateFrame("Button", nil, panel)
  sortButton:SetSize(130, 20)
  sortButton:SetPoint("LEFT", label, "RIGHT", 6, 0)
  local bg = sortButton:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(0, 0, 0, .5)
  local hl = sortButton:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(1, 1, 1, .1)
  local arrow = sortButton:CreateTexture(nil, "ARTWORK")
  arrow:SetSize(18, 18)
  arrow:SetPoint("RIGHT", 1, 0)
  arrow:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
  sortButton.text = sortButton:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  sortButton.text:SetPoint("LEFT", 5, 0)
  sortButton.text:SetPoint("RIGHT", arrow, "LEFT", 0, 0)
  sortButton.text:SetJustifyH("LEFT")
  sortButton.text:SetWordWrap(false)
  sortButton:SetScript("OnClick", function(self) ClickSound(); SortMenu(self) end)
  Skin("dropdown", sortButton)
  manage = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  manage:SetNormalFontObject(GameFontNormalSmall)
  manage:SetHighlightFontObject(GameFontHighlightSmall)
  manage:SetText(L.MAIL_MANAGE)
  local fs = manage:GetFontString()
  manage:SetSize(math.max(110, math.ceil((fs and fs:GetStringWidth() or 100) + 24)), 20)
  manage:SetPoint("LEFT", sortButton, "RIGHT", 8, 0)
  manage:SetScript("OnClick", function(self) ClickSound(); ManageMenu(self) end)
  Skin("button", manage)

  -- the search box: the game's own (magnifier, its grey "Search", the clear cross)
  searchBox = CreateFrame("EditBox", "ClaraMailRecipientsSearch", panel, "SearchBoxTemplate")
  searchBox:SetHeight(20) -- (placed under the category buttons: Place)
  searchBox:SetAutoFocus(false)
  searchBox:SetMaxLetters(32)
  searchBox:HookScript("OnTextChanged", function(self)
    local text = self:GetText() or ""
    query = ns.SearchKey and ns:SearchKey(text) or text:lower()
    first = 0
    Refresh()
  end)
  searchBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  panel.search = searchBox

  -- the names, their rows' frames, the scroll arrows
  for r = 1, ROWS do
    Row(panel, r)
    -- a category's name, over its block (By category)
    titles[r] = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    titles[r]:SetJustifyH("LEFT")
    titles[r]:Hide()
  end
  for i = 1, ROWS * COLS do Cell(panel, i) end
  local wheel = CreateFrame("Frame", nil, panel)
  panel.wheel = wheel -- (placed under the category buttons and the search box: Place)
  wheel:SetFrameLevel(panel:GetFrameLevel())
  wheel:EnableMouseWheel(true)
  wheel:SetScript("OnMouseWheel", function(_, delta) Scroll(delta) end)
  upButton = ArrowButton(panel, "Up", function() Scroll(1) end)
  -- (placed with the names: Place)
  downButton = ArrowButton(panel, "Down", function() Scroll(-1) end)
  downButton:SetPoint("BOTTOMRIGHT", -PAD + 2, 10)
  ScrollBar(panel)
  track:SetPoint("TOP", upButton, "BOTTOM", 0, -4)
  track:SetPoint("BOTTOM", downButton, "TOP", 0, 4)
  panel.scrollBar = { up = upButton, down = downButton, track = track, thumb = thumb }
  emptyText = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  -- (placed with the names: Place)
  emptyText:SetJustifyH("LEFT")
  emptyText:SetWordWrap(true)
  emptyText:SetText(L.MAIL_EMPTY)

  panel:SetScript("OnShow", function()
    Anchor()
    Place()
    Refresh()
  end)
  panel:SetScript("OnHide", function()
    if M.DragCancel then M.DragCancel() end
    if sortButton.menu and sortButton.menu.Close then sortButton.menu:Close() end
    if manage.menu and manage.menu.Close then manage.menu:Close() end
  end)
  Skin("window", panel)
  Skin("close", close)

  -- the button by To: opens or shuts it
  toggle = CreateFrame("Button", "ClaraMailRecipientsButton", SendMailFrame)
  toggle:SetSize(24, 24)
  -- the window's bottom right: above Cancel, right of Send Money / C.O.D.
  if SendMailCancelButton then
    toggle:SetPoint("BOTTOMRIGHT", SendMailCancelButton, "TOPRIGHT", -2, 6)
  else
    toggle:SetPoint("LEFT", SendMailNameEditBox, "RIGHT", 8, 0)
  end
  local icon = toggle:CreateTexture(nil, "ARTWORK")
  icon:SetTexture("Interface\\Icons\\INV_Letter_15")
  icon:SetTexCoord(.06, .94, .06, .94)
  icon:SetAllPoints()
  toggle.icon = icon
  toggle:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
  -- pressed: the icon a pixel down and right, as the game's square buttons
  toggle:SetScript("OnMouseDown", function()
    icon:ClearAllPoints()
    icon:SetPoint("TOPLEFT", 1, -1)
    icon:SetPoint("BOTTOMRIGHT", 1, -1)
  end)
  toggle:SetScript("OnMouseUp", function()
    icon:ClearAllPoints()
    icon:SetAllPoints()
  end)
  toggle:SetScript("OnClick", function()
    ClickSound()
    if panel:IsShown() then
      M.db.open = nil
      panel:Hide()
    else
      M.db.open = true
      panel:Show()
    end
  end)
  toggle:SetScript("OnEnter", function(self)
    if not GameTooltip then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(L.MAIL_TITLE)
    GameTooltip:AddLine(L.MAIL_BUTTON_TIP, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  toggle:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  Skin("toggle", toggle)
  M.panel, M.toggle = panel, toggle -- (for the tests)
end

---------------------------------------------------------------------------
-- A name dragged to another place (on by default: Add/remove categories, its box): a copy of its button follows the
-- mouse, and the list shows where it would go as it moves (the name there, faint and lit, the others moved aside).
-- Dropped on the names, it stays there: the player's arrangement (Last sent becomes My order; By category and a
-- category first keep their blocks, the names in them in that order). Dropped away from the names, or where it was:
-- nothing changed. Held above or below the names, the list scrolls.
---------------------------------------------------------------------------
local SCROLL_EVERY = 0.3 -- seconds between rows, scrolled while held above or below the names
local ghost

local function MakeGhost()
  ghost = CreateFrame("Button", "ClaraMailDragGhost", UIParent, "UIPanelButtonTemplate")
  ghost:SetFrameStrata("TOOLTIP")
  ghost:EnableMouse(false)
  ghost:SetNormalFontObject(GameFontHighlightSmall)
  ghost:SetAlpha(0.9)
  Skin("button", ghost)
  ghost:Hide()
end

-- Where the mouse is over the names: their row and column; "up" or "down" above or below them (the list scrolls);
-- nil away from them
local function Pointed()
  local left, top = panel:GetLeft(), panel:GetTop()
  if not (left and top) then return nil end
  local x, y = GetCursorPosition()
  local scale = panel:GetEffectiveScale()
  local dx, dy = x / scale - left, top - y / scale
  if dx < 0 or dx > panel:GetWidth() then return nil end
  local y0 = Top() + 10 -- (the names' top)
  if dy < y0 - ROW_H or dy > panel:GetHeight() + ROW_H then return nil end
  local c = math.max(1, math.min(COLS, math.floor((dx - PAD) / ((panel.cellW or 100) + GAP)) + 1))
  local r = math.floor((dy - y0) / ROW_H) + 1
  if r < 1 then return 1, c, "up" end
  if r > ROWS then return ROWS, c, "down" end
  return r, c
end

-- The place pointed at, in the list without the name dragged: before the name there; after the last one of the row
-- (its empty end); before the first one under a category's name; after the last one, past the end
local function Target(r, c)
  local lines, i = drag.base, first + r
  local line = lines[i]
  if not line then
    for k = #lines, 1, -1 do
      local names = lines[k].names
      if names then for n = COLS, 1, -1 do if names[n] then return { key = M.KeyOf(names[n]), after = true } end end end
    end
    return { key = false }
  end
  if line.title then
    for k = i + 1, #lines do
      local names = lines[k].names
      if names and names[1] then return { key = M.KeyOf(names[1]) } end
    end
    return nil
  end
  if line.names[c] then return { key = M.KeyOf(line.names[c]) } end
  for n = c - 1, 1, -1 do
    if line.names[n] then return { key = M.KeyOf(line.names[n]), after = true } end
  end
  return nil
end

local function SameTarget(a, b)
  if a == nil or b == nil then return a == b end
  return a.key == b.key and a.after == b.after
end

local function Preview(target)
  if SameTarget(target, drag.target) then return end
  drag.target = target
  M.preview = target and M.Moved(drag.order, drag.key, target.key or nil, target.after) or drag.order
  Refresh()
end

local function Follow(self, elapsed)
  if not drag then self:Hide(); self:SetScript("OnUpdate", nil) return end
  if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then M.DragStop() return end -- (let go anywhere)
  local scale = UIParent:GetEffectiveScale()
  local x, y = GetCursorPosition()
  self:ClearAllPoints()
  self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale)
  local r, c, edge = Pointed()
  if edge then
    drag.wait = (drag.wait or 0) + (elapsed or 0)
    if drag.wait >= SCROLL_EVERY then
      drag.wait = 0
      first = math.max(0, first + (edge == "up" and -1 or 1))
      Refresh()
    end
  else
    drag.wait = 0
  end
  Preview(r and Target(r, c) or nil)
end
M.DragFollow = Follow -- (for the tests)

function M.DragStart(cell)
  if drag or M.db.fixed or not (panel and cell and cell.entry) then return end
  if GetCursorInfo and GetCursorInfo() then return end -- (an item held: given to a name, MailItems.lua)
  local key = M.KeyOf(cell.entry)
  if not key then return end
  if GameTooltip then GameTooltip:Hide() end
  drag = { entry = cell.entry, key = key }
  -- the arrangement the drag starts from: the list as seen
  drag.order = M.Arrangement()
  M.preview = drag.order
  drag.base = Layout(cell.entry)
  if not ghost then MakeGhost() end
  ghost:SetSize(cell:GetWidth(), cell:GetHeight())
  ghost:SetText(cell.entry.name)
  ghost:Show()
  ghost:SetScript("OnUpdate", Follow)
  Refresh()
end

local function Same(a, b)
  if #a ~= #b then return false end
  for i = 1, #a do if a[i] ~= b[i] then return false end end
  return true
end

local function Done()
  drag, M.preview = nil, nil
  if ghost then ghost:Hide(); ghost:SetScript("OnUpdate", nil) end
end

function M.DragStop()
  if not drag then return end
  local order, from = M.preview, drag.order
  local moved = drag.target ~= nil and order ~= nil and not Same(order, from)
  Done()
  M.dropped = GetTime()
  if moved then
    M.Arrange(order)
    ClickSound()
  end
  Refresh()
end

function M.DragCancel()
  if not drag then return end
  Done()
  Refresh()
end

-- The mailbox opened: the window as it was left (open or shut).
function M.OnShow()
  if not (SendMailFrame and SendMailNameEditBox and MailFrame) then return end
  if not panel then Build() end
  first = 0
  if searchBox and searchBox:GetText() ~= "" then searchBox:SetText("") end -- (each visit to the mailbox: all the names)
  query, filter = "", nil
  panel:SetShown(M.db.open == true)
  if panel:IsShown() then
    Anchor()
    Place()
    Refresh()
  end
end

function M.OnClose()
  if textBox then textBox:Hide() end
end

-- For the banks' contents (MailBank.lua): this window's look and helpers
M.UI = { Skin = Skin, ClickSound = ClickSound, ToggleMenu = ToggleMenu, TextBox = TextBox,
  Panel = function() return panel end, Notes = function() return chips.notes end, Refresh = function() if panel and panel:IsShown() then Refresh() end end }
