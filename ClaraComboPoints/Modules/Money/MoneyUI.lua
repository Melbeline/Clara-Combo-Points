-- Clara - the gold window (Money.lua's data). A right click on the money at the bottom of the backpack opens
-- it (the game's bags and ClassicUI's alike: ClassicUI keeps the game's money frame); its left click stays the
-- game's. One column per WoW account (ICKSTU, WANJ, WoW1...: by name), its characters the highest level first,
-- each with its gold; the account's total under it, every account's at the top.
--   Reorder: drag a character up or down, the others making way as it moves; the order is kept for that
--   account (By level puts the levels back).
--   Each account's box hides its column, leaving a thin strip: a click on the strip shows it again.
--   Right-click an account's name to rename it; a character, to forget it (one deleted or no longer played).
--   The slider along the top: the least gold a character needs to be listed, from none (all) to the most a character
--   has (that one alone); the character played filtered as the others unless "Show own character" is ticked;
--   Reorder shows them all. The search box at its right: a
--   part of a name (every character with it), and/or an amount of gold (the slider's least, set so). The sliders and
--   the boxes' texts are kept (presets) until a box's cross clears its row. The window keeps
--   its size meanwhile (every character's rows, MAX_ROWS at most): a scroll bar at its right (and the wheel) scrolls
--   the columns together. Under it, the same for the levels: a slider from 1 to 60 (the least level listed) and its
--   search box (a level, and/or a name's part). The totals stay every character's (the whole one under the title, or
--   at the bottom right: a box on Clara's Gold Tracker page).
local ADDON, ns = ...
local G = ns.Money
if not G then return end
local L = ns.L

local COL_W, STRIP_W, ROW_H, HEAD_H, MAX_ROWS = 250, 18, 18, 22, 24 -- (wide enough for first name and surname)
local PAD, GAP, FOOT_H = 14, 8, 52
local TOP_H = 108 -- (the columns' top: under the title, the whole total and the two sliders; 92 with the total at the bottom)
local ROW_GAP = 30 -- (from the gold slider's row to the level one's: room for the value under each)
local MAX_LEVEL = 60
local SEARCH_W, BAR_W, BUTTON_W = 140, 12, 120
local frame
local cols = {}
local reorder = false
local drag -- { col, key, index, order }
local visible = MAX_ROWS -- each column's rows shown: every character's (the window's height), MAX_ROWS at most
local scroll = 0          -- the rows scrolled past, in every column
local nameQuery = ""      -- the search box's name part (this session)
local levelName = ""      -- the level search box's name part (this session)

-- The whole total at the bottom right, beside the buttons (a box on Clara's Economy page), rather than under the title
function ns:MoneyTotalBottom() return G.db ~= nil and G.db.totalBottom == true end
function ns:SetMoneyTotalBottom(on)
  if not G.db then return end
  G.db.totalBottom = on and true or nil
  if G.Refresh then G.Refresh() end -- (shown: laid out again)
end

-- The character played listed whatever the filters (the box "Show own character", unticked by default)
local function ShowMe() return G.db ~= nil and G.db.showMe == true end

local function MinLevel()
  local v = G.db and tonumber(G.db.minLevel) or 1
  return v > 1 and v or 1
end

local function MinGold()
  local v = G.db and tonumber(G.db.minGold) or 0
  return v > 0 and v or 0
end
local function Fold(text)
  text = tostring(text or "")
  return ns.SearchKey and ns:SearchKey(text) or text:lower()
end
-- The most gold a character of the accounts listed has (the slider's end)
local function MostGold()
  local most = 0
  for _, id in ipairs(G.Accounts()) do
    for _, key in ipairs(G.List(id)) do
      local m = tonumber(G.db.chars[key] and G.db.chars[key].m) or 0
      if m > most then most = m end
    end
  end
  return most
end
-- the characters of an account listed: all while reordering, else those with that much gold (and the one played) and
-- that part of a name
local function Listed(id, me)
  local keys, min, lowest = G.List(id), MinGold(), MinLevel()
  if reorder or (min <= 0 and nameQuery == "" and lowest <= 1 and levelName == "") then return keys end
  local out = {}
  for _, key in ipairs(keys) do
    local rec = G.db.chars[key]
    local mine = ShowMe() and key == me
    local rich = min <= 0 or mine or (rec and (tonumber(rec.m) or 0) >= min)
    local named = nameQuery == "" or (rec and Fold(G.FullName(rec)):find(nameQuery, 1, true) ~= nil)
    local high = lowest <= 1 or mine or (rec and (tonumber(rec.l) or 0) >= lowest)
    local named2 = levelName == "" or (rec and Fold(G.FullName(rec)):find(levelName, 1, true) ~= nil)
    if rich and named and high and named2 then out[#out + 1] = key end
  end
  return out
end

local function Coins(copper)
  copper = copper or 0
  if C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString then return C_CurrencyInfo.GetCoinTextureString(copper) end
  if GetMoneyString then return GetMoneyString(copper, true) end
  return tostring(math.floor(copper / 10000)) .. "g"
end

local function ClassColor(class)
  local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
  if c then return c.r, c.g, c.b end
  return 1, 0.82, 0
end

local function AccountLabel(id, i)
  return G.AccountName(id) or L.MONEY_ACCOUNT_DEFAULT:format(i)
end

---------------------------------------------------------------------------
-- Dialogs: renaming an account, forgetting a character
---------------------------------------------------------------------------
StaticPopupDialogs.CLARA_MONEY_RENAME = {
  text = "%s", button1 = ACCEPT or "OK", button2 = CANCEL or "Cancel", hasEditBox = true, maxLetters = 24,
  OnShow = function(self, data) local box = self.editBox or self.EditBox; if box then box:SetText(data.name or ""); box:HighlightText() end end,
  OnAccept = function(self, data) local box = self.editBox or self.EditBox; if box then G.Rename(data.id, box:GetText()) end end,
  EditBoxOnEnterPressed = function(self, data)
    G.Rename(data.id, self:GetText())
    self:GetParent():Hide()
  end,
  timeout = 0, whileDead = true, hideOnEscape = true,
}
StaticPopupDialogs.CLARA_MONEY_DROP = {
  text = "%s", button1 = YES or "Yes", button2 = NO or "No",
  OnAccept = function(_, data) G.Drop(data.id) end,
  timeout = 0, whileDead = true, hideOnEscape = true, showAlert = true,
}
StaticPopupDialogs.CLARA_MONEY_FORGET = {
  text = "%s", button1 = YES or "Yes", button2 = NO or "No",
  OnAccept = function(_, data) G.Forget(data.key) end,
  timeout = 0, whileDead = true, hideOnEscape = true,
}

-- How long ago, in the largest unit: "5 min", "3 h", "2 d"
local function Ago(at)
  local d = math.max(0, time() - at)
  if d < 3600 then return L.MONEY_AGO_MIN:format(math.max(1, math.floor(d / 60))) end
  if d < 86400 then return L.MONEY_AGO_H:format(math.floor(d / 3600)) end
  return L.MONEY_AGO_D:format(math.floor(d / 86400))
end

---------------------------------------------------------------------------
-- A column
---------------------------------------------------------------------------
local Refresh

local function RowTooltip(row)
  local rec = row.key and G.db.chars[row.key]
  if not rec then return end
  GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
  GameTooltip:SetText(G.FullName(rec) .. (rec.r ~= "" and (" - " .. rec.r) or ""), ClassColor(rec.c))
  GameTooltip:AddLine((LEVEL or "Level") .. " " .. rec.l, 1, 1, 1)
  GameTooltip:AddLine(Coins(rec.m), 1, 1, 1)
  if rec.at and rec.at > 1 then GameTooltip:AddLine(L.MONEY_SEEN:format(date("%d/%m/%Y %H:%M", rec.at)), 0.6, 0.6, 0.6) end
  if reorder then GameTooltip:AddLine(L.MONEY_DRAG_TIP, 0.5, 0.8, 1, true)
  elseif row.key ~= G.Me() then GameTooltip:AddLine(L.MONEY_FORGET_TIP, 0.6, 0.6, 0.6, true) end
  GameTooltip:Show()
end

-- The search box's text: its amounts (a number, "12", "12.5", "12g", "12o") the least gold, the rest a name's part
local function TakeSearch(text, restoring)
  local gold, words = nil, {}
  G.db.goldSearch = (text and text ~= "") and text or nil -- (a preset: kept until its cross)
  for token in tostring(text or ""):gmatch("%S+") do
    local n = token:lower():match("^(%d+[%.,]?%d*)[gpo]?$")
    if n then gold = tonumber((n:gsub(",", "."))) else words[#words + 1] = token end
  end
  nameQuery = Fold(table.concat(words, " "))
  if gold and not restoring then G.db.minGold = gold > 0 and math.floor(gold * 10000 + 0.5) or nil end
  scroll = 0
  Refresh()
end
G.Search = TakeSearch -- (the tests)

-- The level search box's text: a number the least level (1 to 60), the rest a name's part
local function TakeLevelSearch(text, restoring)
  local level, words = nil, {}
  G.db.levelSearch = (text and text ~= "") and text or nil
  for token in tostring(text or ""):gmatch("%S+") do
    local n = token:match("^(%d+)$")
    if n then level = tonumber(n) else words[#words + 1] = token end
  end
  levelName = Fold(table.concat(words, " "))
  if level and not restoring then
    level = math.max(1, math.min(MAX_LEVEL, level))
    G.db.minLevel = level > 1 and level or nil
  end
  scroll = 0
  Refresh()
end
G.LevelSearch = TakeLevelSearch -- (the tests)

-- Scrolled to a row (every column together), the bar following
local function SetScroll(n, fromBar)
  scroll = math.max(0, math.floor((n or 0) + 0.5))
  if fromBar then frame.fromBar = true end
  Refresh()
  frame.fromBar = nil
end
G.Scroll = function(n) SetScroll(n) end -- (the tests)
G.Scrolled = function() return scroll, visible end

local function StartDrag(col, row)
  local order = {}
  for i, key in ipairs(col.keys) do order[i] = key end
  drag = { col = col, key = row.key, order = order, row = row }
  row:SetFrameLevel(col.body:GetFrameLevel() + 10)
  row:SetAlpha(0.85)
end

local function DragIndex(col)
  local _, y = GetCursorPosition()
  y = y / col.body:GetEffectiveScale()
  local top = col.body:GetTop() or y
  local index = math.floor((top - y) / ROW_H) + 1
  return math.max(1, math.min(#drag.order, index))
end

-- the rows where they go while dragging: the dragged one under the cursor, the others making way
local function PlaceDrag()
  local col = drag.col
  local order = {}
  for _, key in ipairs(drag.order) do if key ~= drag.key then order[#order + 1] = key end end
  local index = DragIndex(col)
  table.insert(order, index, drag.key)
  drag.preview = order
  local byKey = {}
  for _, row in ipairs(col.rows) do if row.key then byKey[row.key] = row end end
  for i, key in ipairs(order) do
    local row = byKey[key]
    if row and row ~= drag.row then
      row:ClearAllPoints()
      row:SetPoint("TOPLEFT", col.body, "TOPLEFT", 0, -(i - 1 - col.offset) * ROW_H)
      row:SetShown(i > col.offset and i <= col.offset + visible)
    end
  end
  local _, y = GetCursorPosition()
  y = y / col.body:GetEffectiveScale()
  local dy = math.max(-(#order - 1) * ROW_H, math.min(0, y - (col.body:GetTop() or y) + ROW_H / 2))
  drag.row:ClearAllPoints()
  drag.row:SetPoint("TOPLEFT", col.body, "TOPLEFT", 0, dy)
end

local function EndDrag()
  if not drag then return end
  local col, order = drag.col, drag.preview
  drag.row:SetAlpha(1)
  drag.row:SetFrameLevel(col.body:GetFrameLevel() + 1)
  drag = nil
  if order then G.db.order[col.id] = order end
  Refresh()
end

local function NewRow(col, i)
  local row = CreateFrame("Button", nil, col.body)
  row:SetSize(COL_W, ROW_H)
  row:RegisterForClicks("RightButtonUp")
  row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  row.name:SetPoint("LEFT", 4, 0)
  row.name:SetJustifyH("LEFT")
  row.money = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  row.money:SetPoint("RIGHT", -4, 0)
  row.money:SetJustifyH("RIGHT")
  row.name:SetPoint("RIGHT", row.money, "LEFT", -4, 0)
  row.mark = row:CreateTexture(nil, "BACKGROUND")
  row.mark:SetAllPoints()
  row.mark:SetColorTexture(1, 0.82, 0, 0.12)
  local hl = row:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(1, 1, 1, 0.08)
  row:SetScript("OnEnter", RowTooltip)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)
  row:SetScript("OnMouseDown", function(self, button)
    if button == "LeftButton" and reorder and self.key then StartDrag(col, self) end
  end)
  row:SetScript("OnMouseUp", function(_, button) if button == "LeftButton" then EndDrag() end end)
  row:SetScript("OnClick", function(self)
    if reorder or not self.key or self.key == G.Me() then return end
    local rec = G.db.chars[self.key]
    if rec then StaticPopup_Show("CLARA_MONEY_FORGET", L.MONEY_FORGET_ASK:format(rec.n), nil, { key = self.key }) end
  end)
  col.rows[i] = row
  return row
end

local function Col(id)
  local col = cols[id]
  if col then return col end
  col = { id = id, rows = {}, offset = 0 }
  cols[id] = col
  local box = CreateFrame("Frame", nil, frame)
  col.box = box
  -- its head: the box (shown or hidden) and the account's name
  col.check = CreateFrame("CheckButton", nil, box, "UICheckButtonTemplate")
  col.check:SetSize(20, 20)
  col.check:SetPoint("TOPLEFT", 0, 0)
  col.check:SetScript("OnClick", function(self)
    G.db.collapsed[id] = not self:GetChecked() or nil
    Refresh()
  end)
  col.check:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(L.MONEY_HIDE_TIP, 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  col.check:SetScript("OnLeave", function() GameTooltip:Hide() end)
  ns:DressCheck(col.check)
  -- another account's: a cross to remove it (not one of the player's: one sharing this computer)
  col.drop = CreateFrame("Button", nil, box)
  col.drop:SetSize(14, 14)
  col.drop:SetPoint("TOPRIGHT", box, "TOPRIGHT", -2, -3)
  col.drop:SetNormalTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
  col.drop:SetHighlightTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Highlight", "ADD")
  col.drop:SetPushedTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Down")
  col.drop:SetScript("OnClick", function()
    StaticPopup_Show("CLARA_MONEY_DROP", L.MONEY_DROP_ASK:format(G.AccountName(id) or id), nil, { id = id })
  end)
  col.drop:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(L.MONEY_DROP_TIP, 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  col.drop:SetScript("OnLeave", function() GameTooltip:Hide() end)
  col.title = CreateFrame("Button", nil, box)
  col.title:SetPoint("LEFT", col.check, "RIGHT", 2, 0)
  col.title:SetSize(COL_W - 24 - 16, HEAD_H)
  col.title:RegisterForClicks("RightButtonUp")
  col.title.text = col.title:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  col.title.text:SetPoint("LEFT")
  col.title:SetScript("OnClick", function()
    StaticPopup_Show("CLARA_MONEY_RENAME", L.MONEY_RENAME_ASK, nil, { id = id, name = G.AccountName(id) })
  end)
  col.title:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(L.MONEY_RENAME_TIP, 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  col.title:SetScript("OnLeave", function() GameTooltip:Hide() end)
  -- its characters, under it; the wheel scrolls a long list
  col.body = CreateFrame("Frame", nil, box)
  col.body:SetPoint("TOPLEFT", 0, -HEAD_H - 2)
  col.body:SetWidth(COL_W)
  col.body:EnableMouseWheel(true)
  col.body:SetScript("OnMouseWheel", function(_, delta) SetScroll(scroll - delta) end)
  col.total = box:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  col.total:SetPoint("TOPRIGHT", col.body, "BOTTOMRIGHT", -4, -4)
  -- another account's: when its characters were last heard of (the sync's age, at a glance)
  col.age = box:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  col.age:SetPoint("TOPLEFT", col.body, "BOTTOMLEFT", 4, -4)
  col.age:SetPoint("RIGHT", col.total, "LEFT", -4, 0)
  col.age:SetJustifyH("LEFT")
  col.age:SetWordWrap(false)
  -- hidden: a thin strip, a click shows the column again
  col.strip = CreateFrame("Button", nil, frame)
  col.strip:SetWidth(STRIP_W)
  local bg = col.strip:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(1, 0.82, 0, 0.18)
  local hl = col.strip:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(1, 1, 1, 0.15)
  col.strip.arrow = col.strip:CreateTexture(nil, "ARTWORK")
  col.strip.arrow:SetSize(14, 14)
  col.strip.arrow:SetPoint("TOP", 0, -4)
  col.strip.arrow:SetTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up")
  col.strip:SetScript("OnClick", function()
    G.db.collapsed[id] = nil
    Refresh()
  end)
  col.strip:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(L.MONEY_SHOW_TIP:format(self.label or ""), 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  col.strip:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return col
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------
local function Build()
  frame = CreateFrame("Frame", "ClaraMoneyFrame", UIParent, "BackdropTemplate")
  frame:SetFrameStrata("HIGH")
  frame:SetToplevel(true)
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  frame:SetMovable(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local point, _, rel, x, y = self:GetPoint(1)
    G.db.pos = { point, rel, x, y }
  end)
  frame:Hide()
  tinsert(UISpecialFrames, "ClaraMoneyFrame")
  -- (its title in the metal edge's title bar, above the edge)
  local top = CreateFrame("Frame", nil, frame)
  top:SetAllPoints()
  top:SetFrameLevel(frame:GetFrameLevel() + 20)
  frame.title = top:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  frame.title:SetPoint("TOP", 0, -5)
  frame.title:SetText(L.MONEY_TITLE)
  frame.total = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight") -- (placed in Refresh: under the title or bottom right)
  frame:EnableMouseWheel(true)
  frame:SetScript("OnMouseWheel", function(_, delta) SetScroll(scroll - delta) end)
  local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", 1, 0) -- (the game's place on its metal edge)
  -- the search box at the top right: a name's part and/or an amount of gold
  local search = CreateFrame("EditBox", nil, frame, "SearchBoxTemplate")
  search:SetSize(SEARCH_W, 20)
  search:SetAutoFocus(false)
  if search.Instructions then search.Instructions:SetText(L.MONEY_SEARCH_HINT) end -- (its text while empty)
  search:HookScript("OnTextChanged", function(self) TakeSearch(self:GetText(), self.restoring) end)
  -- (its cross: the preset undone, its text and the gold slider's least)
  if search.clearButton then search.clearButton:HookScript("OnClick", function() G.db.minGold = nil; G.db.goldSearch = nil; Refresh() end) end
  frame.search = search
  -- the least gold listed: a slider along the top, from none to the most a character has; its value under its start
  local slider = CreateFrame("Slider", nil, frame, "UISliderTemplate")
  slider:SetHeight(17)
  slider:SetOrientation("HORIZONTAL")
  slider:SetMinMaxValues(0, 1)
  slider:SetValueStep(1)
  slider.text = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  slider.text:SetPoint("TOPLEFT", slider, "BOTTOMLEFT", 0, -1)
  slider:SetScript("OnValueChanged", function(self, v)
    if self.silent then return end
    v = math.floor(v + 0.5)
    G.db.minGold = v > 0 and v or nil
    scroll = 0
    Refresh()
    if GameTooltip:IsOwned(self) then GameTooltip:SetText(self.text:GetText(), 1, 1, 1) end
  end)
  slider:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(L.MONEY_MIN_TIP, 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  slider:SetScript("OnLeave", function() GameTooltip:Hide() end)
  frame.minSlider = slider
  -- the least level listed: the same under it (1 to 60), its search box at its right
  local levelSearch = CreateFrame("EditBox", nil, frame, "SearchBoxTemplate")
  levelSearch:SetSize(SEARCH_W, 20)
  levelSearch:SetAutoFocus(false)
  if levelSearch.Instructions then levelSearch.Instructions:SetText(L.MONEY_LEVEL_SEARCH_HINT) end
  levelSearch:HookScript("OnTextChanged", function(self) TakeLevelSearch(self:GetText(), self.restoring) end)
  if levelSearch.clearButton then
    levelSearch.clearButton:HookScript("OnClick", function() G.db.minLevel = nil; G.db.levelSearch = nil; Refresh() end)
  end
  frame.levelSearch = levelSearch
  local levelSlider = CreateFrame("Slider", nil, frame, "UISliderTemplate")
  levelSlider:SetHeight(17)
  levelSlider:SetOrientation("HORIZONTAL")
  levelSlider:SetMinMaxValues(1, MAX_LEVEL)
  levelSlider:SetValueStep(1)
  if levelSlider.SetObeyStepOnDrag then levelSlider:SetObeyStepOnDrag(true) end
  levelSlider.text = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  levelSlider.text:SetPoint("TOPLEFT", levelSlider, "BOTTOMLEFT", 0, -1)
  levelSlider:SetScript("OnValueChanged", function(self, v)
    if self.silent then return end
    v = math.max(1, math.min(MAX_LEVEL, math.floor(v + 0.5)))
    G.db.minLevel = v > 1 and v or nil
    scroll = 0
    Refresh()
    if GameTooltip:IsOwned(self) then GameTooltip:SetText(self.text:GetText(), 1, 1, 1) end
  end)
  levelSlider:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(L.MONEY_LEVEL_TIP, 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  levelSlider:SetScript("OnLeave", function() GameTooltip:Hide() end)
  frame.levelSlider = levelSlider
  -- A cross between each slider and its box: that row's settings put back (its slider at its start, its box emptied)
  local function ResetCross(box, clear)
    local b = CreateFrame("Button", nil, frame)
    -- (the same picture as an account's cross in its title: the game's "pass" button)
    b:SetSize(14, 14)
    b:SetNormalTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
    b:SetHighlightTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Highlight", "ADD")
    b:SetPushedTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Down")
    b:SetScript("OnClick", function()
      clear()
      box.restoring = true
      box:SetText("")
      box.restoring = nil
      if box.Instructions then box.Instructions:SetShown(true) end
      Refresh()
    end)
    b:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:SetText(L.MONEY_RESET_ROW, 1, 1, 1)
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
  end
  frame.goldReset = ResetCross(search, function() G.db.minGold = nil; G.db.goldSearch = nil; nameQuery = "" end)
  frame.levelReset = ResetCross(levelSearch, function() G.db.minLevel = nil; G.db.levelSearch = nil; levelName = "" end)
  -- the last searches put back (presets: kept through reloads; the sliders as they were left)
  for box, saved in pairs({ [search] = G.db.goldSearch, [levelSearch] = G.db.levelSearch }) do
    if type(saved) == "string" and saved ~= "" then
      box.restoring = true
      box:SetText(saved)
      box.restoring = nil
      if box ~= search then TakeLevelSearch(saved, true) else TakeSearch(saved, true) end
    end
  end
  -- one scroll bar for the columns, at their right (the game's, as the group finder's list has)
  local okBar, bar = pcall(CreateFrame, "EventFrame", nil, frame, "MinimalScrollBar")
  if okBar and bar then
    bar:SetWidth(BAR_W)
    if bar.SetHideIfUnscrollable then pcall(bar.SetHideIfUnscrollable, bar, false) end
    if bar.RegisterCallback then
      pcall(bar.RegisterCallback, bar, "OnScroll", function(_, percent)
        if frame.barSilent or type(percent) ~= "number" then return end
        SetScroll(percent * (frame.barRange or 0), true)
      end, frame)
    end
    frame.bar = bar
  end
  frame.reorder = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
  frame.reorder:SetSize(120, 22)
  frame.reorder:SetPoint("BOTTOMLEFT", PAD, 14)
  frame.reorder:SetScript("OnClick", function()
    reorder = not reorder
    Refresh()
  end)
  frame.reorder:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(L.MONEY_REORDER_TIP, 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  frame.reorder:SetScript("OnLeave", function() GameTooltip:Hide() end)
  frame.byLevel = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
  frame.byLevel:SetSize(120, 22)
  frame.byLevel:SetPoint("LEFT", frame.reorder, "RIGHT", 6, 0)
  frame.byLevel:SetText(L.MONEY_BY_LEVEL)
  frame.byLevel:SetScript("OnClick", function()
    G.db.order = {}
    Refresh()
  end)
  -- Update (with the sync): the player's characters online on their other accounts asked for everything newer at
  -- once, both ways, without the usual delays (Sync.lua's Update); the ones that answered said in the chat
  local buttons = { frame.reorder, frame.byLevel }
  local sync = ns.Sync
  if sync and sync.Update then
    frame.update = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    frame.update:SetSize(120, 22)
    frame.update:SetPoint("LEFT", frame.byLevel, "RIGHT", 6, 0)
    frame.update:SetText(L.MONEY_UPDATE)
    frame.update:SetScript("OnClick", function(self)
      if not (sync.On and sync.On()) then ns.Print(L.MONEY_UPDATE_OFF) return end
      self:Disable()
      self:SetText(L.MONEY_UPDATE_WAIT)
      local started = sync.Update(function(names, asked)
        self:Enable()
        self:SetText(L.MONEY_UPDATE)
        if #names > 0 then ns.Print(L.MONEY_UPDATE_DONE:format(table.concat(names, ", ")))
        else
          ns.Print(L.MONEY_UPDATE_NONE)
          -- (who was asked, and how: what to look at when one of them online did not answer)
          if type(asked) == "table" and L.MONEY_UPDATE_ASKED then
            local whispered = #(asked.names or {}) > 0 and table.concat(asked.names, ", ") or L.MONEY_UPDATE_NOONE
            ns.Print(L.MONEY_UPDATE_ASKED:format(whispered, asked.channel and L.SYNC_CHANNEL_YES or L.SYNC_CHANNEL_NO))
          end
        end
        Refresh()
      end)
      if not started then self:Enable(); self:SetText(L.MONEY_UPDATE) end
    end)
    frame.update:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:SetText(L.MONEY_UPDATE_TIP, 1, 1, 1, 1, true)
      GameTooltip:Show()
    end)
    frame.update:SetScript("OnLeave", function() GameTooltip:Hide() end)
    buttons[#buttons + 1] = frame.update
  end
  -- "Show own character": the character played listed whatever the filters (unticked: filtered as the others)
  local me = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
  me:SetSize(22, 22)
  me:SetPoint("LEFT", frame.update or frame.byLevel, "RIGHT", 10, 0)
  me.label = me:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  me.label:SetPoint("LEFT", me, "RIGHT", 2, 0)
  me.label:SetText(L.MONEY_SHOW_ME)
  me:SetHitRectInsets(0, -((me.label:GetStringWidth() or 100) + 4), 0, 0)
  me:SetScript("OnClick", function(self)
    G.db.showMe = self:GetChecked() and true or nil
    Refresh()
  end)
  me:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(L.MONEY_SHOW_ME_TIP, 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  me:SetScript("OnLeave", function() GameTooltip:Hide() end)
  if ns.DressCheck then ns:DressCheck(me) end
  frame.showMe = me
  frame:SetScript("OnUpdate", function() if drag then PlaceDrag() end end)
  frame:SetScript("OnHide", function() if drag then EndDrag() end reorder = false end)
  ns:DressDialog(frame, { fill = true, close = close, buttons = buttons, layout = "ButtonFrameTemplateNoPortrait" })
end

function Refresh()
  if not (frame and frame:IsShown()) then return end
  local ids = G.Accounts()
  local me = G.Me()
  local x, most = PAD, 0
  -- the whole total under the title (the slider's row under it), or at the bottom right beside the buttons
  local bottom = ns:MoneyTotalBottom()
  TOP_H = bottom and 92 or 108
  local rowY = bottom and -28 or -44
  frame.total:ClearAllPoints()
  if bottom then
    frame.total:SetPoint("BOTTOMRIGHT", -PAD - 2, 18)
    frame.total:SetJustifyH("RIGHT")
  else
    frame.total:SetPoint("TOP", 0, -24)
    frame.total:SetJustifyH("CENTER")
  end
  frame.search:ClearAllPoints()
  frame.search:SetPoint("TOPRIGHT", -PAD - 2, rowY)
  frame.minSlider:ClearAllPoints()
  frame.minSlider:SetPoint("TOPLEFT", PAD, rowY - 1)
  frame.goldReset:ClearAllPoints()
  frame.goldReset:SetPoint("RIGHT", frame.search, "LEFT", -8, 0)
  frame.minSlider:SetPoint("RIGHT", frame.goldReset, "LEFT", -6, 0)
  frame.levelSearch:ClearAllPoints()
  frame.levelSearch:SetPoint("TOPRIGHT", -PAD - 2, rowY - ROW_GAP)
  frame.levelSlider:ClearAllPoints()
  frame.levelSlider:SetPoint("TOPLEFT", PAD, rowY - ROW_GAP - 1)
  frame.levelReset:ClearAllPoints()
  frame.levelReset:SetPoint("RIGHT", frame.levelSearch, "LEFT", -8, 0)
  frame.levelSlider:SetPoint("RIGHT", frame.levelReset, "LEFT", -6, 0)
  for _, col in pairs(cols) do col.box:Hide(); col.strip:Hide() end
  -- (the window's height: every character's rows in the longest column shown, the slider and the search aside)
  visible = 1
  for _, id in ipairs(ids) do
    if not G.db.collapsed[id] then visible = math.max(visible, math.min(MAX_ROWS, #G.List(id))) end
  end
  for _, id in ipairs(ids) do
    if not G.db.collapsed[id] then most = math.max(most, #Listed(id, me)) end
  end
  local range = math.max(0, most - visible)
  scroll = math.max(0, math.min(scroll, range))
  for i, id in ipairs(ids) do
    local col = Col(id)
    local label = AccountLabel(id, i)
    if G.db.collapsed[id] then
      col.strip.label = label
      col.strip:ClearAllPoints()
      col.strip:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -TOP_H)
      col.strip:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", x, FOOT_H - 6)
      col.strip:Show()
      x = x + STRIP_W + GAP
    else
      col.box:ClearAllPoints()
      col.box:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -TOP_H)
      col.box:SetSize(COL_W, 10)
      col.box:Show()
      col.check:SetChecked(true)
      col.drop:SetShown(id ~= G.db.me)
      col.title.text:SetText(label)
      col.keys = Listed(id, me)
      col.offset = math.max(0, math.min(scroll, #col.keys - visible))
      col.body:SetHeight(visible * ROW_H)
      for r, key in ipairs(col.keys) do
        local row = col.rows[r] or NewRow(col, r)
        local rec = G.db.chars[key]
        row.key = key
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", col.body, "TOPLEFT", 0, -(r - 1 - col.offset) * ROW_H)
        row:SetShown(r > col.offset and r <= col.offset + visible)
        row.name:SetText(("|cff9d9d9d%d|r %s"):format(rec.l, G.FullName(rec)))
        row.name:SetTextColor(ClassColor(rec.c))
        row.money:SetText(Coins(rec.m))
        row.mark:SetShown(key == me)
      end
      for r = #col.keys + 1, #col.rows do col.rows[r].key = nil; col.rows[r]:Hide() end
      col.total:SetText(Coins(G.Total(id)))
      local updated = id ~= G.db.me and G.Updated(id)
      col.age:SetText(updated and L.MONEY_AGE:format(Ago(updated)) or "")
      x = x + COL_W + GAP
    end
  end
  -- (a filter hiding characters: the gold of those still shown beside the whole total, following the sliders and boxes)
  local shown, hidden = 0, false
  for _, id in ipairs(ids) do
    local keys = Listed(id, me)
    if #keys < #G.List(id) then hidden = true end
    for _, key in ipairs(keys) do shown = shown + (tonumber(G.db.chars[key] and G.db.chars[key].m) or 0) end
  end
  frame.shownGold = hidden and shown or nil -- (for the tests)
  if hidden then
    frame.total:SetText(L.MONEY_TOTAL_SHOWN:format(Coins(G.Total()), Coins(shown)))
  else
    frame.total:SetText(L.MONEY_TOTAL:format(Coins(G.Total())))
  end
  local slider, top = frame.minSlider, MostGold()
  slider.silent = true
  slider:SetMinMaxValues(0, math.max(1, top))
  slider:SetValue(math.min(MinGold(), math.max(1, top)))
  slider.silent = nil
  slider.text:SetText(MinGold() > 0 and L.MONEY_MIN:format(Coins(MinGold())) or L.MONEY_MIN_ALL)
  local levelSlider = frame.levelSlider
  levelSlider.silent = true
  levelSlider:SetValue(MinLevel())
  levelSlider.silent = nil
  levelSlider.text:SetText(MinLevel() > 1 and L.MONEY_LEVEL_MIN:format(MinLevel()) or L.MONEY_LEVEL_ALL)
  -- the scroll bar at the columns' right, as tall as their rows
  local bar = frame.bar
  if bar then
    bar:ClearAllPoints()
    bar:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -TOP_H - HEAD_H - 2)
    bar:SetHeight(visible * ROW_H)
    frame.barRange = range
    if bar.Init and not frame.fromBar then
      frame.barSilent = true
      pcall(bar.Init, bar, (most > 0 and math.min(1, visible / most)) or 1, range > 0 and 1 / range or 1)
      if bar.SetScrollPercentage then pcall(bar.SetScrollPercentage, bar, range > 0 and scroll / range or 0, true) end
      frame.barSilent = nil
    end
    x = x + BAR_W + GAP
  end
  frame.reorder:SetText(reorder and L.MONEY_REORDER_DONE or L.MONEY_REORDER)
  frame.showMe:SetChecked(ShowMe())
  local buttons = frame.update and 3 or 2
  local least = 2 * PAD + buttons * BUTTON_W + (buttons - 1) * 6 + 10 + 26 + (frame.showMe.label:GetStringWidth() or 110)
    + (bottom and 16 + (frame.total:GetStringWidth() or 150) or 0)
  frame:SetSize(math.max(x - GAP + PAD, least, 2 * PAD + SEARCH_W + 160), TOP_H + HEAD_H + 2 + visible * ROW_H + 22 + FOOT_H)
end
G.Refresh = Refresh
G.Changed = function() if frame and frame:IsShown() and not drag then Refresh() end end

local function Place()
  frame:ClearAllPoints()
  local pos = G.db.pos
  if pos and pos[1] then
    frame:SetPoint(pos[1], UIParent, pos[2] or pos[1], pos[3] or 0, pos[4] or 0)
    return
  end
  local bag = (ContainerFrameCombinedBags and ContainerFrameCombinedBags:IsShown() and ContainerFrameCombinedBags)
    or (ContainerFrame1 and ContainerFrame1:IsShown() and ContainerFrame1)
  if bag then frame:SetPoint("BOTTOMRIGHT", bag, "BOTTOMLEFT", -8, 0) else frame:SetPoint("CENTER") end
end

function G.Toggle(show)
  if not G.db then return end
  if not frame then Build() end
  if frame:IsShown() and not show then frame:Hide() return end
  Place()
  frame:Show()
  Refresh()
end

---------------------------------------------------------------------------
-- The bags' money: its right click
---------------------------------------------------------------------------
local function Hint(self)
  if not GameTooltip:IsOwned(self) then
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(L.MONEY_TITLE)
  end
  GameTooltip:AddLine(L.MONEY_HINT, 0.5, 0.8, 1, true)
  GameTooltip:Show()
end

local function HookMoney(money)
  if not money or money.claraMoney then return end
  money.claraMoney = true
  for _, part in ipairs({ money, money.GoldButton, money.SilverButton, money.CopperButton }) do
    if part and part.HookScript then
      part:HookScript("OnMouseUp", function(_, button) if button == "RightButton" then G.Toggle() end end)
      if part ~= money then
        part:HookScript("OnEnter", Hint)
        part:HookScript("OnLeave", function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
      end
    end
  end
end
G.HookMoney = HookMoney

function G.Started()
  HookMoney(ContainerFrame1 and ContainerFrame1.MoneyFrame or ContainerFrame1MoneyFrame)
  HookMoney(ContainerFrameCombinedBags and ContainerFrameCombinedBags.MoneyFrame)
end
