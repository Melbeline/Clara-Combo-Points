-- Clara Combo Points - the banks' contents: beside the Recipients window, a small sheet of what each bank character
-- holds, so the player knows whom to mail what without the notes' tooltips. One part a WoW account, its name over it
-- (ICKSTU, WANJ, WoW1...), then its lines: the character on the left, what it holds on the right. A click on a name:
-- in To. A right click on a name: rename it or take the line out; on what it holds: edit it or clear it. Under each
-- part, Add a line. Opened by Notes, by the Recipients window's category buttons.
-- Only the player's own accounts (ns.OwnersAccount: ICKSTU, WANJ and the WoW accounts the Windows script links to
-- them) show every account's part; anywhere else, only this account's own lines (empty at first), with Add a line.
-- The lines are kept in ClaraMailDB.bank (one list an account), sent between the player's own accounts by the sync,
-- never to anyone else's.

local ADDON, ns = ...
local L = ns.L
local M = ns.Mail
if not M then return end

local LINE_H = 22   -- a line of the sheet
local LINES = 16    -- lines shown at once (the wheel and the arrows scroll the rest)
local PAD, TITLE_H = 12, 24
local NAME_W = 0.42 -- the names' column, of the sheet's width

local win, lines, editor, upButton, downButton
local first = 0     -- lines scrolled past
local menuOwner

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

-- The sheet's lines: { head = name } then { id, i, row } for each, then { add = id }, for each part
local function Sheet()
  local out = {}
  for _, part in ipairs(Parts()) do
    out[#out + 1] = { head = part.name, id = part.id }
    for i, row in ipairs(M.BankRows(part.id)) do out[#out + 1] = { id = part.id, i = i, row = row } end
    out[#out + 1] = { add = part.id }
  end
  return out
end

local Refresh

-- The editing box, over a cell: Enter keeps it (then onDone), Escape leaves it as it was
local function Edit(cell, text, max, onKeep)
  if not editor then
    editor = CreateFrame("EditBox", "ClaraMailBankEdit", win, "InputBoxTemplate")
    editor:SetAutoFocus(false)
    editor:SetFrameLevel(win:GetFrameLevel() + 20)
    editor:SetScript("OnEscapePressed", function(self) self.keep = nil; self:ClearFocus(); self:Hide() end)
    editor:SetScript("OnEnterPressed", function(self)
      local keep = self.keep
      self.keep = nil
      self:ClearFocus()
      self:Hide()
      if keep then keep(self:GetText() or "") end
    end)
    editor:SetScript("OnEditFocusLost", function(self) if self:IsShown() then self.keep = nil; self:Hide() end end)
  end
  editor:ClearAllPoints()
  editor:SetPoint("TOPLEFT", cell, "TOPLEFT", 6, -1)
  editor:SetPoint("BOTTOMRIGHT", cell, "BOTTOMRIGHT", -2, 1)
  editor:SetMaxLetters(max)
  editor.keep = onKeep
  editor:SetText(text or "")
  editor:Show()
  editor:SetFocus()
  editor:HighlightText()
end
M.BankEditor = function() return editor end -- (for its test)

local function Menu(owner, build)
  if UI().ToggleMenu then UI().ToggleMenu(owner, build) end
end

-- A line's name: a click puts it in To; a right click, its menu
local function NameClicked(self, button)
  local e = self.entry
  if not (e and e.row) then return end
  Click()
  if button ~= "RightButton" then
    if SendMailNameEditBox and e.row.n ~= "" then
      SendMailNameEditBox:SetText(e.row.n)
      SendMailNameEditBox:ClearFocus()
      if M.Chosen then M.Chosen(e.row.n) end
    end
    return
  end
  Menu(self, function(_, root)
    root:CreateTitle(e.row.n ~= "" and e.row.n or L.MAIL_BANK_NO_NAME)
    root:CreateButton(L.MAIL_BANK_RENAME, function()
      Edit(self, e.row.n, M.BANK_NAME_MAX or 32, function(text) M.BankSetName(e.id, e.i, text); Refresh() end)
    end)
    root:CreateButton(L.MAIL_BANK_REMOVE, function() M.BankRemove(e.id, e.i); Refresh() end)
  end)
end

local function NoteClicked(self, button)
  local e = self.entry
  if not (e and e.row) then return end
  Click()
  if button ~= "RightButton" then return end
  Menu(self, function(_, root)
    root:CreateTitle(e.row.n ~= "" and e.row.n or L.MAIL_BANK_NO_NAME)
    root:CreateButton(L.MAIL_BANK_EDIT_NOTE, function()
      Edit(self, e.row.t, M.NOTE_MAX or 120, function(text) M.BankSetNote(e.id, e.i, text); Refresh() end)
    end)
    root:CreateButton(L.MAIL_BANK_CLEAR_NOTE, function() M.BankSetNote(e.id, e.i, ""); Refresh() end)
  end)
end

-- Add a line: its name typed, then what it holds
local function AddClicked(self)
  local id = self.entry and self.entry.add
  if not id then return end
  Click()
  local at = M.BankAdd(id, "", "")
  if not at then return end
  Refresh()
  -- (the new line: the last of its part; scrolled to it)
  local sheet = Sheet()
  for n, e in ipairs(sheet) do
    if e.id == id and e.i == at then
      if n > first + LINES then first = n - LINES end
      break
    end
  end
  Refresh()
  for _, line in ipairs(lines) do
    local e = line.entry
    if e and e.id == id and e.i == at then
      Edit(line.name, "", M.BANK_NAME_MAX or 32, function(name)
        M.BankSetName(id, at, name)
        Refresh()
        Edit(line.note, "", M.NOTE_MAX or 120, function(note) M.BankSetNote(id, at, note); Refresh() end)
      end)
      return
    end
  end
end

-- A cell of the sheet: a dark box, its text, a thin border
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

local function Line(i)
  local l = {}
  l.name = Cell(win, "GameFontNormal")
  l.note = Cell(win, "GameFontHighlight")
  l.name:SetScript("OnClick", NameClicked)
  l.note:SetScript("OnClick", NoteClicked)
  -- (the whole note on the mouse, when it is too long for its cell)
  l.note:SetScript("OnEnter", function(self)
    local e = self.entry
    if not (e and e.row and e.row.t ~= "" and GameTooltip) then return end
    if self.text:IsTruncated() then
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:SetText(e.row.t, 1, 1, 1, 1, true)
      GameTooltip:Show()
    end
  end)
  l.note:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  l.head = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  l.head:SetJustifyH("CENTER")
  l.headLine = win:CreateTexture(nil, "ARTWORK")
  l.headLine:SetHeight(1)
  l.headLine:SetColorTexture(1, .82, 0, .35)
  l.add = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
  l.add:SetHeight(LINE_H - 2)
  l.add:SetNormalFontObject(GameFontNormalSmall)
  l.add:SetHighlightFontObject(GameFontHighlightSmall)
  l.add:SetText(L.MAIL_BANK_ADD)
  local fs = l.add:GetFontString()
  l.add:SetWidth(math.max(120, math.ceil((fs and fs:GetStringWidth() or 100) + 24)))
  l.add:SetScript("OnClick", AddClicked)
  if UI().Skin then UI().Skin("button", l.add) end
  lines[i] = l
  return l
end

function Refresh()
  if not win then return end
  local sheet = Sheet()
  local most = math.max(0, #sheet - LINES)
  if first > most then first = most end
  if first < 0 then first = 0 end
  local w = win:GetWidth() - 2 * PAD - 22
  local nameW = math.floor(w * NAME_W)
  for n = 1, LINES do
    local l = lines[n] or Line(n)
    local e = sheet[first + n]
    local y = -(TITLE_H + 10 + (n - 1) * LINE_H)
    for _, f in ipairs({ l.name, l.note, l.head, l.headLine, l.add }) do f:Hide() end
    l.entry = e
    l.name.entry, l.note.entry, l.add.entry = e, e, e
    if e and e.head then
      l.head:ClearAllPoints()
      l.head:SetPoint("TOPLEFT", win, "TOPLEFT", PAD, y - 2)
      l.head:SetPoint("TOPRIGHT", win, "TOPLEFT", PAD + w, y - 2)
      l.head:SetText(e.head)
      l.head:Show()
      l.headLine:ClearAllPoints()
      l.headLine:SetPoint("TOPLEFT", win, "TOPLEFT", PAD, y - LINE_H + 1)
      l.headLine:SetPoint("TOPRIGHT", win, "TOPLEFT", PAD + w, y - LINE_H + 1)
      l.headLine:Show()
    elseif e and e.row then
      l.name:ClearAllPoints()
      l.name:SetPoint("TOPLEFT", win, "TOPLEFT", PAD, y)
      l.name:SetSize(nameW - 2, LINE_H - 1)
      l.name.text:SetText(e.row.n ~= "" and e.row.n or ("|cff808080" .. L.MAIL_BANK_NO_NAME .. "|r"))
      l.name:Show()
      l.note:ClearAllPoints()
      l.note:SetPoint("TOPLEFT", win, "TOPLEFT", PAD + nameW, y)
      l.note:SetSize(w - nameW, LINE_H - 1)
      l.note.text:SetText(e.row.t)
      l.note:Show()
    elseif e and e.add then
      l.add:ClearAllPoints()
      l.add:SetPoint("TOPLEFT", win, "TOPLEFT", PAD, y - 1)
      l.add:Show()
    end
  end
  upButton:SetEnabled(first > 0)
  downButton:SetEnabled(first < most)
  local notes = M.UI and M.UI.Notes and M.UI.Notes() -- (the Notes button: pressed while this is shown)
  if notes then if win:IsShown() then notes:LockHighlight() else notes:UnlockHighlight() end end
end
M.BankRefresh = function() Refresh() end
-- (for its test: the lines shown, as text; their cells)
M.BankCells = function() return lines or {} end
M.BankLines = function()
  local out = {}
  for _, l in ipairs(lines or {}) do
    local e = l.entry
    if e and e.head then out[#out + 1] = "[" .. e.head .. "]"
    elseif e and e.row then out[#out + 1] = e.row.n .. ": " .. e.row.t
    elseif e and e.add then out[#out + 1] = "+" end
  end
  return out
end

local function Scroll(delta)
  first = first - delta * 2
  Refresh()
end

-- Its place: under the Recipients window when that one is beside the mail window, else beside the mail window
local function Anchor()
  local panel = UI().Panel and UI().Panel()
  win:ClearAllPoints()
  if panel and panel:IsShown() and MailFrame and panel:GetLeft() and MailFrame:GetRight()
    and panel:GetLeft() >= MailFrame:GetRight() - 1 then
    win:SetPoint("TOPLEFT", panel, "BOTTOMLEFT", 0, -2)
    win:SetWidth(math.max(360, panel:GetWidth() or 360))
  elseif MailFrame then
    win:SetPoint("TOPLEFT", MailFrame, "TOPRIGHT", 4, 0)
    win:SetWidth(math.max(360, panel and panel:GetWidth() or 360))
  end
  win:SetHeight(TITLE_H + 10 + LINES * LINE_H + 12)
end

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
      local parts, sections = Parts(), {}
      for _, part in ipairs(parts) do sections[part.name:lower()] = part.id end
      local n = M.BankImport(text, parts[1] and parts[1].id, sections)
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
  lines = {}
  upButton = Arrow("Up", function() Scroll(1) end)
  upButton:SetPoint("TOPRIGHT", win, "TOPRIGHT", -PAD + 4, -(TITLE_H + 10))
  downButton = Arrow("Down", function() Scroll(-1) end)
  downButton:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -PAD + 4, 10)
  win:EnableMouseWheel(true)
  win:SetScript("OnMouseWheel", function(_, delta) Scroll(delta) end)
  win:SetScript("OnHide", function() if editor then editor:Hide() end end)
  if UI().Skin then UI().Skin("window", win); UI().Skin("close", close) end
  win.Refresh = Refresh
end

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
