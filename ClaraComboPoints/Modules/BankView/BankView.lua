-- Clara Combo Points - the bank seen from anywhere: the micro menu's Shop button (Clara's) opens a window drawn as WoW
-- Forever's own bank (Blizzard_UIPanels_Game: Camelot/BankFrame.xml and .lua on Mainline/BankFrameTemplates), the
-- bank of one of the player's characters as it was when that character last stood at it, read-only:
--   * its frame: the portrait frame, 480 wide, 460 high and 47 more for each row past the sixth; its tiled background,
--     its inset border and edge shadows, its divider, "Bag Slots:" and its bag slots under it (the bank's tabs past its
--     first, a lock on each one not bought); no bag cost, no Purchase button, no money;
--   * its slots: the bank's own, then each bag's in the order of its bag slots, 8 to a row, 88 to a page (a page tab
--     on the right for each, as the game's), each slot drawn as the game's (an empty slot's frame, a full one's, the
--     item's quality, its count, its quest mark); hovering a bag slot lights that bag's slots (the game's blue);
--   * a menu at its top left picks the character (the player's characters seen at a bank: the list grows as each one
--     opens its bank); the character played by default, or the last one picked (a box on Clara's page);
--   * its search box lights the items whose name holds the text, as the game's (the others darkened);
--   * a character whose bank was never seen: an empty bank, every texture drawn; "seen ... ago" under the slots.
-- The banks come from Reverse Engineering's data (Modules/Crafting: read each time a bank is open, sent at once to the
-- player's other characters online when it closes, shared between the player's own WoW accounts by the sync, never a
-- friend's). A right click on the button: Clara's options (the Escape menu's Clara button too). In every item's
-- tooltip: how many each of the player's characters has, in its bags, bank and mail, and the account bank. A box on
-- Clara's page (on by default).

local ADDON, ns = ...
local L = ns.L
local C = ns.Craft
if not C then return end -- (Reverse Engineering's data off: no bank kept)

local issecret = issecretvalue or function() return false end
local function Call(obj, method, ...) if obj and obj[method] then return obj[method](obj, ...) end end
local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min

-- WoW Forever's bank, as its own window is laid
local WIDTH, BASE_HEIGHT, ROW_HEIGHT, BASE_ROWS = 480, 460, 47, 6
local PER_PAGE, COLUMNS = 88, 8           -- (its maximumTotalSlotsPerPage, its columns)
local SLOT, GAP_X, GAP_Y = 37, 13, 10     -- (an item button, the room between two: uniform spacing)
local FIRST_X, FIRST_Y = 47, -63          -- (its first slot)
local BAG_X, BAG_Y, BAG_STEP = 200, 115, 50 -- (its first bag slot, from its bottom left; the next ones; at 0.75)
local MAX_TABS = 9          -- the bank's tabs at most where its view does not tell (its own and 8 bag slots)
local BASE_SLOTS = 48       -- the bank's own slots where no bank seen tells (a bank never seen: drawn empty)
local TIP_MAX = 8           -- characters listed in an item's tooltip, at most
local MENU_ROWS = 15        -- the character list's rows shown at once (more: it scrolls)
local MENU_ROW_HEIGHT = 20  -- (a row of the game's menus)
local QUEST_BANG = TEXTURE_ITEM_QUEST_BANG or "Interface\\ContainerFrame\\UI-Icon-QuestBang"
local QUEST_BORDER = TEXTURE_ITEM_QUEST_BORDER or "Interface\\ContainerFrame\\UI-Icon-QuestBorder"
-- (its page tabs' icons: the character bank's pages, the account bank's)
local CHAR_ICONS = { "Interface/ICONS/INV_SideTab_Bank_c60", "Interface/ICONS/ACHIEVEMENT_GUILDPERK_MOBILEBANKING",
  "Interface/ICONS/TRADE_ARCHAEOLOGY_CHESTOFTINYGLASSANIMALS", "Interface/ICONS/Ability_Racial_PackHobgoblin" }
local ACCOUNT_ICON = "Interface/ICONS/UI_Warbands"

function ns:BankView() return not (self.sv and self.sv.bankView == false) end
local Claim = function() end
function ns:SetBankView(on)
  if not self.sv then return end
  if on then self.sv.bankView = nil else self.sv.bankView = false end
  Claim()
end
-- Opened on the last character picked (else on the character played): a box on Clara's page, off by default
function ns:BankViewLast() return self.sv ~= nil and self.sv.bankViewLast == true end
function ns:SetBankViewLast(on)
  if not self.sv then return end
  self.sv.bankViewLast = on and true or nil
end

---------------------------------------------------------------------------
-- The characters and their banks
---------------------------------------------------------------------------
local function Me()
  if not C.me and C.Identify and C.db then C.Identify() end
  return C.me
end

-- A character's whole name ("First Surname"): its key's (Reverse Engineering keys each by it: "First Surname-Realm")
local function NameOf(key)
  if type(key) ~= "string" then return "?" end
  return ns.Id.Name(key) or key
end
-- This character's whole name, before Reverse Engineering knows it
local function MyName()
  local _, _, whole = ns.Id.Me()
  return whole or "?"
end

local function ClassHex(class)
  local color = class and ((C_ClassColor and C_ClassColor.GetClassColor and C_ClassColor.GetClassColor(class))
    or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]))
  if not color then return "ffffffff" end
  if color.GenerateHexColor then return color:GenerateHexColor() end
  return ("ff%02x%02x%02x"):format(floor((color.r or 1) * 255), floor((color.g or 1) * 255), floor((color.b or 1) * 255))
end

-- The player's characters whose bank was seen (the list grows as each one logs in and opens its bank): this one
-- first, then by name. (The others the data knows, mailed to and never logged in here, are not listed.)
local function Characters()
  local list, here = {}, false
  for key, c in pairs(C.db and C.db.chars or {}) do
    if type(c) == "table" and c.view then list[#list + 1] = key; here = here or key == Me() end
  end
  -- (this character at its open bank, kept or not yet)
  if not here and Me() and C.LiveView and C.LiveView() then list[#list + 1] = Me() end
  table.sort(list, function(a, b)
    if (a == Me()) ~= (b == Me()) then return a == Me() end
    return NameOf(a) < NameOf(b)
  end)
  return list
end
ns.BankViewCharacters, ns.BankViewNameOf = Characters, NameOf -- (for the tests)

local function Total(view)
  local n = 0
  for _, s in ipairs(view and view.t or {}) do n = n + s end
  return n
end

local function Pages(view) return max(1, ceil(Total(view) / PER_PAGE)) end

-- A slot's item: its item string, its count, its ID, its quest mark ("q", "!" or "")
local function Parse(entry)
  if type(entry) ~= "string" then return nil end
  local item, count, mark = entry:match("^(item:[%-%d:]+);(%d+);?([q!]?)$")
  item = item or entry
  local id = tonumber(item:match("^item:(%d+)"))
  return item, tonumber(count) or 1, id, mark or ""
end

local function Ago(at)
  if type(at) ~= "number" or at <= 0 then return nil end
  local s = max(0, time() - at)
  if s < 3600 then return L.BV_MINUTES:format(max(1, floor(s / 60))) end
  if s < 86400 then return L.BV_HOURS:format(floor(s / 3600)) end
  return L.BV_DAYS:format(floor(s / 86400))
end

---------------------------------------------------------------------------
-- The window, drawn as the game's bank
---------------------------------------------------------------------------
local frame, search, dropdown, seenText, bagText
local buttons, bagButtons, pageTabs = {}, {}, {}
local state = { who = nil, bank = "char", page = 1, glow = nil }

-- The character shown: the one picked, else this one, else the first whose bank was seen
local function Who() return state.who or Me() or Characters()[1] end

-- A character's bank: this one's, while its bank is open, as it is now; else as it was last seen
local function CharView(who)
  if who and who == Me() and C.LiveView then
    local live = C.LiveView()
    if live then return live end
  end
  local c = C.db.chars[who or ""]
  return c and c.view
end

local function CurrentView()
  if state.bank == "account" then return C.db.accountView end
  return CharView(Who())
end

-- A bank never seen: the bank's own slots, all empty, its bag slots all locked (the newest bank seen tells how many
-- slots a bank has of its own; none seen: WoW Forever's 48)
local function EmptyView()
  local slots, at = nil, -1
  for _, c in pairs(C.db and C.db.chars or {}) do
    local v = type(c) == "table" and c.view
    local n = v and v.t and v.t[1]
    if type(n) == "number" and n > 0 and (v.at or 0) > at then slots, at = n, v.at or 0 end
  end
  return { t = { slots or BASE_SLOTS }, b = {}, k = {}, s = {}, empty = true }
end

local function Matches(id, text)
  if text == "" then return true end
  local name = id and C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
  if type(name) ~= "string" or issecret(name) then return false end
  return ns:SearchKey(name):find(text, 1, true) ~= nil
end

local function Quality(id)
  local q = id and C_Item and C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(id) or nil
  if issecret(q) then return nil end
  return q
end

-- A slot as the game draws it (CamelotBankPanelItemButtonMixin:Refresh): its item's icon, count, quality and quest
-- mark; an empty slot's frame or a full one's; lit by the search or darkened; lit blue while its bag slot is hovered
local function SetSlot(b, entry, text, tab)
  local item, count, id, mark = Parse(entry)
  b.link, b.tab = item, tab
  local icon = id and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id) or nil
  if SetItemButtonTexture then SetItemButtonTexture(b, icon) elseif b.icon then b.icon:SetTexture(icon) end
  if SetItemButtonCount then SetItemButtonCount(b, item and count or 0) end
  if SetItemButtonQuality then pcall(SetItemButtonQuality, b, item and Quality(id) or nil, id) end
  local normal = b.GetNormalTexture and b:GetNormalTexture()
  if normal and normal.SetAtlas then normal:SetAtlas(item and "bank-frame-bag-slotframe" or "bank-frame-item-slotframe", false) end
  if b.IconQuestTexture then
    if mark == "!" then b.IconQuestTexture:SetTexture(QUEST_BANG) elseif mark == "q" then b.IconQuestTexture:SetTexture(QUEST_BORDER) end
    b.IconQuestTexture:SetShown(item ~= nil and mark ~= "")
  end
  local lit = not item or Matches(id, text)
  b.lit = lit
  if b.SetMatchesSearch then pcall(b.SetMatchesSearch, b, lit) else b:SetAlpha(lit and 1 or 0.35) end
  if b.BagIndicator then b.BagIndicator:SetShown(state.glow ~= nil and state.glow == tab) end
end

-- The slots of one of the bank's tabs lit blue (a bag slot hovered: ToggleButtonGlowForItemsOfBankBag), or none
local function Glow(tab)
  state.glow = tab
  for _, b in ipairs(buttons) do
    if b.BagIndicator then b.BagIndicator:SetShown(tab ~= nil and b:IsShown() and b.tab == tab) end
  end
end
ns.BankViewGlow = Glow -- (for the tests)

local Refresh

-- The page tabs on the right: this character's bank's pages, then the account bank's (the game's: one for each page,
-- one even for a bank of a single page)
local function PageTab(i)
  local tab = pageTabs[i]
  if tab then return tab end
  local ok, made = pcall(CreateFrame, "Frame", nil, frame, "LargeSideTabButtonTemplate")
  tab = ok and made or CreateFrame("Frame", nil, frame)
  if not ok then tab:SetSize(43, 55) end
  if not tab.Icon then
    tab.Icon = tab:CreateTexture(nil, "ARTWORK")
    tab.Icon:SetPoint("CENTER")
    tab.Icon:SetSize(28, 28)
  end
  tab:EnableMouse(true)
  tab:SetScript("OnMouseUp", function(self)
    state.bank, state.page = self.bank, self.page
    if PlaySound and SOUNDKIT then PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB) end
    Refresh()
  end)
  tab:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    local text = self.bank == "account" and (ACCOUNT_BANK_PAGE_NUMBER or (L.BV_ACCOUNT .. " %d")) or (PAGE_NUMBER or "Page %d")
    GameTooltip:SetText(text:format(self.page), 1, 1, 1)
    GameTooltip:Show()
  end)
  tab:SetScript("OnLeave", function() GameTooltip:Hide() end)
  pageTabs[i] = tab
  return tab
end

local function LayTabs(view)
  local n, last = 0, nil
  local function Add(bank, pages)
    for page = 1, pages do
      n = n + 1
      local tab = PageTab(n)
      tab.bank, tab.page = bank, page
      tab.Icon:SetTexture(bank == "account" and ACCOUNT_ICON or CHAR_ICONS[min(page, #CHAR_ICONS)])
      tab:ClearAllPoints()
      if last then tab:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, -2) else tab:SetPoint("TOPLEFT", frame, "TOPRIGHT", 0, -60) end
      local on = state.bank == bank and state.page == page
      if tab.SetChecked then pcall(tab.SetChecked, tab, on) end
      if tab.SelectedTexture then tab.SelectedTexture:SetShown(on) end
      tab:Show()
      last = tab
    end
  end
  Add("char", Pages(state.bank == "char" and view or (CharView(Who()) or EmptyView())))
  if C.db.accountView then Add("account", Pages(C.db.accountView)) end
  for i = n + 1, #pageTabs do pageTabs[i]:Hide() end
end

-- The bag slots under the slots (the game's RefreshBagButtons): one for each of the bank's tabs past its first, its
-- bag's icon and quality; a lock on each one not bought
local function LayBags(view)
  local most = view and view.m or MAX_TABS
  for j, b in ipairs(bagButtons) do
    local tab = j + 1
    if tab <= most then
      local bought = view ~= nil and view.t[tab] ~= nil
      local bag = bought and view.k and view.k[tab] or nil
      local id = bag and tonumber(bag:match("^item:(%d+)"))
      b.tab, b.bought, b.bag = tab, bought, bag
      local icon = bought and view.b and view.b[tab] or nil
      if SetItemButtonTexture then SetItemButtonTexture(b, icon) elseif b.icon then b.icon:SetTexture(icon) end
      if SetItemButtonQuality then pcall(SetItemButtonQuality, b, icon and Quality(id) or nil, id) end
      b.DisabledOverlay:SetShown(not bought)
      b:Show()
    else
      b.tab, b.bought, b.bag = nil, false, nil
      b:Hide()
    end
  end
end

Refresh = function()
  if not (frame and frame:IsShown()) then return end
  local seen = CurrentView()
  local view = seen or EmptyView()
  local total = Total(view)
  local pages = Pages(view)
  if state.page > pages then state.page = pages end
  local from = (state.page - 1) * PER_PAGE
  local shownSlots = max(0, min(PER_PAGE, total - from))
  local rows = ceil(shownSlots / COLUMNS)
  frame:SetHeight(BASE_HEIGHT + max(0, rows - BASE_ROWS) * ROW_HEIGHT)
  local text = search and ns:SearchKey(search:GetText() or "") or ""
  -- (each slot's tab: the bank's own first, then each bag's in turn)
  local tabOf, at = {}, 0
  for tab, n in ipairs(view.t) do
    for slot = at + 1, at + n do tabOf[slot] = tab end
    at = at + n
  end
  local account = state.bank == "account"
  for i = 1, PER_PAGE do
    local b = buttons[i]
    if i <= shownSlots then
      -- (the account bank's slots: its own background, as the game's)
      if b.account ~= account and b.Background then
        b.account = account
        b.Background:ClearAllPoints()
        if account then
          b.Background:SetPoint("TOPLEFT", -6, 5)
          b.Background:SetPoint("BOTTOMRIGHT", 6, -7)
          Call(b.Background, "SetAtlas", "warband-bank-slot", false)
        else
          b.Background:SetAllPoints()
          Call(b.Background, "SetAtlas", "bags-item-bankslot64", false)
        end
      end
      b:Show()
      SetSlot(b, view.s[from + i], text, tabOf[from + i])
    else
      b.link, b.tab = nil, nil
      b:Hide()
    end
  end
  LayBags(not account and view or nil)
  for _, b in ipairs(bagButtons) do if account then b:Hide() end end
  bagText:SetShown(not account)
  local name = account and L.BV_ACCOUNT or L.BV_TITLE:format(Who() and NameOf(Who()) or MyName())
  if frame.SetTitle then frame:SetTitle(name) end
  local ago = Ago(seen and seen.at)
  local page = pages > 1 and ("  ·  " .. L.BV_PAGE:format(state.page, pages)) or ""
  if not seen then
    -- (this character at its open bank, nothing read: why, in place of "never seen")
    local why, tabs
    if not account and Who() == Me() and C.BankWhy then why, tabs = C.BankWhy() end
    local key = why and ({ me = "BV_WHY_ME", locked = "BV_WHY_LOCKED", empty = "BV_WHY_EMPTY" })[why]
    if key and L[key] then
      seenText:SetText(L[key]:format(tabs ~= "" and tabs or "-"))
    else
      seenText:SetText(L.BV_NEVER)
    end
  elseif seen.live then
    seenText:SetText(L.BV_LIVE .. page)
  else
    seenText:SetText(L.BV_SEEN:format(ago or "?") .. page)
  end
  if dropdown and dropdown.SetText then
    local who = Who()
    local c = C.db.chars[who or ""]
    dropdown:SetText(("|c%s%s|r"):format(ClassHex(c and c.class), who and NameOf(who) or MyName()))
  end
  LayTabs(view)
end
ns.BankViewRefresh = function() if Refresh then Refresh() end end

local function ItemButton(parent)
  local ok, b = pcall(CreateFrame, "ItemButton", nil, parent)
  if not ok or not b then
    -- (no ItemButton widget: a button with its icon of its own)
    b = CreateFrame("Button", nil, parent)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
  end
  b:SetSize(SLOT, SLOT)
  return b
end

-- An item's tooltip and its link (Shift-click: in the chat; Ctrl-click: tried on)
local function ItemTip(self, link)
  if not link then return end
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  pcall(GameTooltip.SetHyperlink, GameTooltip, link)
  GameTooltip:Show()
end
local function ItemClick(link)
  if not link then return end
  local _, full = C_Item and C_Item.GetItemInfo and C_Item.GetItemInfo(link)
  if HandleModifiedItemClick then HandleModifiedItemClick(full or link) end
end

-- One slot, as the game's (CamelotBankItemButtonTemplate): its background, its frame, its quest mark, its blue light
local function SlotButton(i)
  local b = ItemButton(frame)
  local col, row = (i - 1) % COLUMNS, floor((i - 1) / COLUMNS)
  b:SetPoint("TOPLEFT", frame, "TOPLEFT", FIRST_X + col * (SLOT + GAP_X), FIRST_Y - row * (SLOT + GAP_Y))
  b.Background = b:CreateTexture(nil, "BACKGROUND")
  Call(b.Background, "SetAtlas", "bags-item-bankslot64", false)
  b.Background:SetAllPoints()
  if b.SetNormalAtlas then b:SetNormalAtlas("bank-frame-item-slotframe") end
  b.IconQuestTexture = b:CreateTexture(nil, "OVERLAY")
  b.IconQuestTexture:SetSize(37, 38)
  b.IconQuestTexture:SetPoint("TOP")
  b.IconQuestTexture:Hide()
  b.BagIndicator = b:CreateTexture(nil, "OVERLAY")
  b.BagIndicator:SetTexture("Interface\\Store\\store-item-highlight")
  b.BagIndicator:SetPoint("CENTER")
  b.BagIndicator:Hide()
  Call(b, "RegisterForClicks", "LeftButtonUp", "RightButtonUp")
  b:SetScript("OnEnter", function(self) ItemTip(self, self.link) end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  b:SetScript("OnClick", function(self) ItemClick(self.link) end)
  return b
end

-- One bag slot, as the game's (BankItemButtonBagTemplate, at 0.75): its frame, its background, its lock; hovered: its
-- bag's tooltip (or the game's words for a bag slot empty or not bought) and its bag's slots lit blue
local function BagButton(j)
  local b = ItemButton(frame)
  Call(b, "SetScale", 0.75)
  if b.SetNormalAtlas then b:SetNormalAtlas("bank-frame-bag-slotframe") end
  b.Background = b:CreateTexture(nil, "BACKGROUND")
  Call(b.Background, "SetAtlas", "bank-frame-bag-slot-bg")
  b.Background:SetAllPoints()
  b.DisabledOverlay = b:CreateTexture(nil, "ARTWORK", nil, 1)
  Call(b.DisabledOverlay, "SetAtlas", "bankslot-icon-lock")
  b.DisabledOverlay:SetAllPoints()
  b.DisabledOverlay:Hide()
  if j == 1 then
    b:SetPoint("LEFT", frame, "BOTTOMLEFT", BAG_X, BAG_Y)
  else
    b:SetPoint("TOPLEFT", bagButtons[j - 1], "TOPLEFT", BAG_STEP, 0)
  end
  Call(b, "RegisterForClicks", "LeftButtonUp", "RightButtonUp")
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    local shown = false
    if self.bought and self.bag then shown = pcall(GameTooltip.SetHyperlink, GameTooltip, self.bag) end
    if not shown then
      GameTooltip:SetText(self.bought and (BANK_BAG or L.BV_BAG) or (BANK_BAG_PURCHASE or L.BV_BAG_BUY))
    end
    GameTooltip:Show()
    Glow(self.tab)
  end)
  b:SetScript("OnLeave", function()
    GameTooltip:Hide()
    Glow(nil)
  end)
  b:SetScript("OnClick", function(self) ItemClick(self.bag) end)
  return b
end

-- The character menu: every character whose bank was seen, the one shown always in it (a menu without it blanked the
-- name shown)
local function Menu(root)
  -- (a long list scrolls, MENU_ROWS at a time)
  if root.SetScrollMode then root:SetScrollMode(MENU_ROWS * MENU_ROW_HEIGHT) end
  local list, who = Characters(), Who()
  local listed = false
  for _, key in ipairs(list) do listed = listed or key == who end
  if who and not listed then table.insert(list, 1, who) end
  for _, key in ipairs(list) do
    local c = C.db.chars[key]
    local label = ("|c%s%s|r"):format(ClassHex(c and c.class), NameOf(key))
    root:CreateRadio(label, function() return Who() == key end, function()
      state.who, state.bank, state.page = key, "char", 1
      if ns.sv then ns.sv.bankViewWho = key end -- (the last one picked: shown first next time, the box on)
      Refresh()
    end, key)
  end
end
ns.BankViewMenu = Menu -- (for the tests)

local function Build()
  frame = CreateFrame("Frame", "ClaraBankFrame", UIParent, "PortraitFrameTemplate")
  frame:SetSize(WIDTH, BASE_HEIGHT)
  frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
  Call(frame, "SetToplevel", true)
  frame:SetFrameStrata("MEDIUM")
  frame:EnableMouse(true)
  frame:SetMovable(true)
  Call(frame, "SetClampedToScreen", true)
  Call(frame, "RegisterForDrag", "LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
  frame:Hide()
  if UISpecialFrames then table.insert(UISpecialFrames, "ClaraBankFrame") end
  if frame.SetPortraitToAsset then pcall(frame.SetPortraitToAsset, frame, "Interface/ICONS/INV_SideTab_Bank_c60") end
  -- (the game's bank: its tiled background, its inset border, its edge shadows, its divider)
  local bg = frame:CreateTexture(nil, "BACKGROUND")
  Call(bg, "SetAtlas", "bank-frame-background")
  if bg.SetHorizTile then bg:SetHorizTile(true); bg:SetVertTile(true) end
  bg:SetPoint("TOPLEFT", 0, -20)
  bg:SetPoint("BOTTOMRIGHT", 0, 30)
  local inset = CreateFrame("Frame", nil, frame)
  inset:SetPoint("TOPLEFT", 0, -20)
  inset:SetPoint("BOTTOMRIGHT", 0, 30)
  if NineSliceUtil and NineSliceUtil.ApplyLayoutByName then pcall(NineSliceUtil.ApplyLayoutByName, inset, "InsetFrameTemplate") end
  local okS, shadows = pcall(CreateFrame, "Frame", nil, frame, "BankPanelEdgeShadowTemplate")
  if okS and shadows then
    shadows:ClearAllPoints()
    shadows:SetPoint("TOPLEFT")
    shadows:SetPoint("BOTTOMRIGHT", inset, "BOTTOMRIGHT")
  end
  local divider = frame:CreateTexture(nil, "ARTWORK")
  Call(divider, "SetAtlas", "bank-divider", true)
  Call(divider, "SetScale", 0.48)
  divider:SetPoint("BOTTOM", 0, 220)

  for i = 1, PER_PAGE do buttons[i] = SlotButton(i) end

  bagText = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  bagText:SetSize(120, 40)
  bagText:SetPoint("BOTTOMLEFT", 15, 67)
  bagText:SetJustifyH("RIGHT")
  Call(bagText, "SetJustifyV", "MIDDLE")
  bagText:SetText(BAGSLOTTEXT_COLON or L.BV_BAGS)
  for j = 1, MAX_TABS - 1 do bagButtons[j] = BagButton(j) end

  search = CreateFrame("EditBox", nil, frame, "SearchBoxTemplate")
  search:SetSize(110, 20)
  search:SetPoint("TOPRIGHT", -12, -36)
  Call(search, "SetAutoFocus", false)
  search:HookScript("OnTextChanged", function() Refresh() end)

  local okD, dd = pcall(CreateFrame, "DropdownButton", nil, frame, "WowStyle1DropdownTemplate")
  if okD and dd then
    dropdown = dd
    dropdown:SetWidth(180)
    dropdown:SetPoint("TOPLEFT", 60, -31)
    dropdown:SetupMenu(function(_, root) Menu(root) end)
  end

  seenText = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  seenText:SetPoint("BOTTOM", 0, 10)
  frame:SetScript("OnShow", function()
    if PlaySound and SOUNDKIT then PlaySound(SOUNDKIT.IG_BACKPACK_OPEN) end
    Refresh()
  end)
  frame:SetScript("OnHide", function()
    Glow(nil)
    if PlaySound and SOUNDKIT then PlaySound(SOUNDKIT.IG_BACKPACK_CLOSE) end
  end)
  ns.BankViewFrame, ns.BankViewButtons, ns.BankViewSearch = frame, buttons, search -- (for the tests)
  ns.BankViewTabs, ns.BankViewBags, ns.BankViewSeen, ns.BankViewDropdown = pageTabs, bagButtons, seenText, dropdown
end

-- Opened: the character played, or the last one picked (the box on and that character's bank seen); a character
-- given: that one's bank
function ns.BankViewToggle(who)
  if not frame then Build() end
  if who then
    state.who, state.bank, state.page = who, "char", 1
  elseif not frame:IsShown() then
    local last = ns:BankViewLast() and ns.sv and ns.sv.bankViewWho or nil
    local listed = false
    for _, key in ipairs(last and Characters() or {}) do listed = listed or key == last end
    state.who, state.bank, state.page = listed and last or nil, "char", 1
  end
  if frame:IsShown() and not who then frame:Hide() else frame:Show(); Refresh() end
end

-- (the bank just seen, or another character's bank come by the sync, the window open: shown again)
C.BankSeen = function() if frame and frame:IsShown() then Refresh() end end

---------------------------------------------------------------------------
-- The micro menu's Shop button (Clara's, ShopButton.lua): a click opens this window, a right click Clara's options
---------------------------------------------------------------------------
Claim = function()
  if ns:BankView() then
    ns.ShopMicroUse = {
      title = L.BV_BUTTON,
      click = function(mouse)
        if mouse == "RightButton" then
          if ns.ToggleOptions then ns:ToggleOptions() end
        else
          ns.BankViewToggle()
        end
      end,
      tip = function(tip) tip:AddLine(L.BV_BUTTON_TIP, 0.6, 0.6, 0.6, true) end,
    }
  else
    ns.ShopMicroUse = nil
    if frame then frame:Hide() end
  end
  if ns.ShopDress then ns.ShopDress() end
end

---------------------------------------------------------------------------
-- In an item's tooltip: how many each of the player's characters has, and the account bank
---------------------------------------------------------------------------
function ns.BankViewCounts(id)
  local rows, total = {}, 0
  for key, c in pairs(C.db and C.db.chars or {}) do
    if type(c) == "table" then
      local bags, bank, mail = (c.bags or {})[id] or 0, (c.bank or {})[id] or 0, (c.mail or {})[id] or 0
      if bags + bank + mail > 0 then
        local parts = {}
        if bank > 0 then parts[#parts + 1] = L.BV_TIP_BANK:format(bank) end
        if bags > 0 then parts[#parts + 1] = L.BV_TIP_BAGS:format(bags) end
        if mail > 0 then parts[#parts + 1] = L.BV_TIP_MAIL:format(mail) end
        rows[#rows + 1] = { key = key, name = NameOf(key), class = c.class, n = bags + bank + mail, text = table.concat(parts, ", ") }
        total = total + bags + bank + mail
      end
    end
  end
  table.sort(rows, function(a, b)
    if a.n ~= b.n then return a.n > b.n end
    return a.name < b.name
  end)
  local account = (C.db and C.db.account or {})[id] or 0
  return rows, total + account, account
end

local function AddCounts(tip, data)
  if not ns:BankView() or not (tip == GameTooltip or tip == ItemRefTooltip) then return end
  if type(data) ~= "table" or issecret(data.id) or type(data.id) ~= "number" then return end
  local rows, total, account = ns.BankViewCounts(data.id)
  if #rows == 0 and account == 0 then return end
  tip:AddLine(" ")
  for i, r in ipairs(rows) do
    if i > TIP_MAX then
      tip:AddLine(L.BV_TIP_MORE:format(#rows - TIP_MAX), 0.6, 0.6, 0.6)
      break
    end
    tip:AddDoubleLine(("|c%s%s|r"):format(ClassHex(r.class), r.name), r.text, 1, 1, 1, 0.8, 0.8, 0.8)
  end
  if account > 0 then tip:AddDoubleLine(L.BV_ACCOUNT, L.BV_TIP_BANK:format(account), 0.4, 0.78, 1, 0.8, 0.8, 0.8) end
  if #rows + (account > 0 and 1 or 0) > 1 then tip:AddDoubleLine(L.BV_TIP_TOTAL, tostring(total), 1, 0.82, 0, 1, 0.82, 0) end
end
ns.BankViewAddCounts = AddCounts -- (for the tests)
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
  TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tip, data) pcall(AddCounts, tip, data) end)
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function() Claim() end)
Claim()
