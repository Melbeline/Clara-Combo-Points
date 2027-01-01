local C_Timer = ClaraTimerProxy or C_Timer; local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - the bank seen from anywhere: the micro menu's Shop button (Clara's) opens a window drawn as WoW
-- Forever's own bank (Blizzard_UIPanels_Game: Camelot/BankFrame.xml and .lua on Mainline/BankFrameTemplates), the
-- bank of one of the player's characters as it was when that character last stood at it, read-only:
--   * its frame: the portrait frame, 480 wide, 460 high and 47 more for each row past the sixth; its tiled background,
--     its inset border and edge shadows, its divider, "Bag Slots:" and its bag slots under it (the bank's tabs past its
--     first, a lock on each one not bought); no bag cost, no Purchase button, no money;
--   * its slots: the bank's own, then each bag's in the order of its bag slots, 8 to a row, 88 to a page (a page tab
--     on the right for each, as the game's), each slot drawn as the game's (an empty slot's frame, a full one's, the
--     item's quality, its count, its quest mark); hovering a bag slot lights that bag's slots (the game's blue);
--   * a menu at its top left picks the character (the character played, and the player's characters seen at a bank:
--     the list grows as each one opens its bank), each with its level; the character played by default, or the last one
--     picked (a box on Clara's page); beside it, on the owner's accounts (a box on Clara's page for the others), a menu
--     of the WoW accounts (ICKSTU, WANJ, WoW1: the gold tracker's) that keeps only one account's characters in the list,
--     or All; a gear by the close button: how the list is sorted (by level, the highest or the lowest first, by role as
--     in the mail's list, by name, by the last visit to the bank, by account), and the character played at the top;
--   * its search box lights the items whose name holds the text, as the game's (the others darkened), and in the two
--     menus the characters whose bank holds one, and their accounts (lit green);
--   * its place: as Clara's quest log, beside the game's windows (one open: at the right of the rightmost, its top with
--     theirs; none: back at its own place; moved by hand beside one: left there while it stays open), the quest log at
--     its right in turn; with ClassicUI, one of its row's windows, as its quest log;
--   * a character whose bank was never seen: an empty bank, every texture drawn; "seen ... ago" under the slots;
--   * a Bags tab under the bank's page tabs (the game's backpack icon): the character's bags drawn the same way, its
--     backpack, its four bags and its keyring (when it holds anything) in turn, their slots under "Bag Slots:" (each
--     bag's icon, an empty bag slot empty; hovered: its slots lit blue); the character played's as they are now, the
--     others' as they were when each last logged out; the search and the menus' green light count the bags too.
-- The banks and bags come from Reverse Engineering's data (Modules/Crafting: read each time a bank is open, sent at once to the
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
local TAB_ROOM = 48        -- the page tabs' room past its right edge (43 wide) and a little gap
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
-- (the Bags tab's icon: the game's classic backpack, the player's pick; its backpack's and its keyring's: the game's bag
-- bar, MainMenuBarBagButtons.xml)
local TAB_ICON = "Interface/Icons/INV_Misc_Bag_08"
local BAGS_ICON = "Interface/Icons/ui-hud-actionbar-bag"
local KEYRING_ICON = "Interface/ICONS/ui-hud-actionbar-keyring"
local BAGS_TABS = 5 -- (a character's bags never seen: its backpack and four bag slots, empty)
local BACKPACK_SLOTS = 16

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
-- The accounts' menu: on by default on the owner's accounts (ns.OwnersAccount), off on the others; a box on Clara's
-- page. (The gold tracker tells each character's account: shown only while it runs.)
function ns:BankViewAccounts()
  local v = self.sv and self.sv.bankViewAccounts
  if v ~= nil then return v == true end
  return ns.OwnersAccount ~= nil and ns.OwnersAccount() == true
end
function ns:SetBankViewAccounts(on)
  if not self.sv then return end
  self.sv.bankViewAccounts = on and true or false
  if ns.BankViewRefresh then ns.BankViewRefresh() end
end
-- How the character list is sorted (the gear's menu): "leveldown" (the default), "levelup", "role", "name", "seen",
-- "account"; the character played at the top or not
local SORTS = { "leveldown", "levelup", "role", "name", "seen", "account" }
local function Sort()
  local v = ns.sv and ns.sv.bankViewSort
  for _, k in ipairs(SORTS) do if v == k then return v end end
  return "leveldown"
end
local function MeFirst() return ns.sv ~= nil and ns.sv.bankViewMeFirst == true end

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

-- A character's record in the gold tracker (its level, its account), by its key or else its whole name; nil while the
-- gold tracker does not run or does not know it
local function MoneyRec(key)
  local G = ns.Money
  local chars = G and G.db and G.db.chars
  if type(chars) ~= "table" or type(key) ~= "string" then return nil end
  if type(chars[key]) == "table" then return chars[key] end
  local name = NameOf(key):lower()
  for _, rec in pairs(chars) do
    if type(rec) == "table" and type(rec.n) == "string" and G.FullName and G.FullName(rec):lower() == name then return rec end
  end
end
-- Its level (the character played's as it is now), or nil
local function LevelOf(key)
  if key ~= nil and key == Me() and UnitLevel then
    local ok, level = pcall(UnitLevel, "player")
    if ok and type(level) == "number" and not issecret(level) and level > 0 then return level end
  end
  local rec = MoneyRec(key)
  return rec and type(rec.l) == "number" and rec.l > 0 and rec.l or nil
end
-- Its WoW account's id (the gold tracker's), or nil
local function AccountOf(key)
  local G = ns.Money
  if not (G and G.db) then return nil end
  if key ~= nil and key == Me() then return G.Canon and G.Canon(G.db.me) or G.db.me end
  local rec = MoneyRec(key)
  local a = rec and rec.a
  return a and (G.Canon and G.Canon(a) or a) or nil
end
local function AccountName(id)
  local G = ns.Money
  return id and G and G.AccountName and G.AccountName(id) or nil
end
-- The accounts' menu shown: its box on, and the gold tracker running
local function AccountsShown() return ns:BankViewAccounts() and ns.Money ~= nil and ns.Money.db ~= nil end

-- Its role, as in the mail's list (Modules/Mail: its categories in their order, the friends' and customers' left out:
-- not the player's characters), as a rank (the lowest first); none: after them
local NOT_ROLES = { friend = true, customer = true }
local function RoleRank(key)
  local M = ns.Mail
  if not (M and M.Categories and M.HasCategory) then return math.huge end
  local name = NameOf(key)
  local rank = 0
  for _, c in ipairs(M.Categories()) do
    if not NOT_ROLES[c.id] then
      rank = rank + 1
      local ok, has = pcall(M.HasCategory, name, c.id)
      if ok and has then return rank end
    end
  end
  return math.huge
end

local state -- (the window's: below)

-- The characters listed: the character played, and the player's characters whose bank or bags were seen (the list grows
-- as each one logs in); only one account's when its menu picked one; sorted as the gear's menu says.
-- (The others the data knows, mailed to and never logged in here, are not listed.)
-- WoW Forever's worlds, as Identity.lua names them, and as shown
local WORLDS = { { "PvE", "PvE" }, { "PvP", "PvP" }, { "RPPvP", "RP-PvP" }, { "RP", "RP" }, { "Hardcore", "Hardcore" } }

local function Characters(all)
  local list, here = {}, false
  for key, c in pairs(C.db and C.db.chars or {}) do
    if type(c) == "table" and (c.view or c.bv) then list[#list + 1] = key; here = here or key == Me() end
  end
  -- (this character, its bank kept or not: a bank never seen is shown empty, and the character played stays in the list
  -- whichever one is shown)
  if not here and Me() then list[#list + 1] = Me() end
  local account = not all and state and state.account
  if account and AccountsShown() then
    local kept = {}
    for _, key in ipairs(list) do if AccountOf(key) == account then kept[#kept + 1] = key end end
    list = kept
  end
  -- the worlds ticked (a right click on the chest, top left): every one ticked, every character; else only the
  -- characters of the worlds ticked (one whose world is not known yet: left out), the character played kept whichever
  local hidden = not all and ns.sv and type(ns.sv.bankViewHide) == "table" and next(ns.sv.bankViewHide) and ns.sv.bankViewHide
  if hidden and ns.Id and ns.Id.RulesetOf then
    local kept = {}
    for _, key in ipairs(list) do
      local world = ns.Id.RulesetOf(key)
      if key == Me() or (world and not hidden[world]) then kept[#kept + 1] = key end
    end
    list = kept
  end
  local sort, me = Sort(), Me()
  local cache = {}
  local function Get(key, what, fn)
    cache[key] = cache[key] or {}
    local v = cache[key][what]
    if v == nil then v = fn(key); cache[key][what] = v == nil and false or v end
    return v or nil
  end
  local function Level(key) return Get(key, "level", LevelOf) or 0 end
  local function Name(key) return Get(key, "name", function(k) return NameOf(k):lower() end) end
  local function Seen(key)
    return Get(key, "seen", function(k)
      if k == me and C.LiveView and C.LiveView() then return math.huge end
      local c = C.db.chars[k]
      return c and c.view and c.view.at or 0
    end)
  end
  local accountRank = {}
  if sort == "account" and ns.Money and ns.Money.Accounts then
    for i, id in ipairs(ns.Money.Accounts()) do accountRank[id] = i end
  end
  table.sort(list, function(a, b)
    if MeFirst() and (a == me) ~= (b == me) then return a == me end
    if sort == "levelup" then
      local la, lb = Level(a), Level(b)
      if la ~= lb then
        if la == 0 or lb == 0 then return lb == 0 end -- (a level not known: last)
        return la < lb
      end
    elseif sort == "role" then
      local ra, rb = Get(a, "role", RoleRank), Get(b, "role", RoleRank)
      if ra ~= rb then return ra < rb end
      local la, lb = Level(a), Level(b)
      if la ~= lb then return la > lb end
    elseif sort == "name" then
      -- (by name alone: below)
    elseif sort == "seen" then
      local sa, sb = Seen(a), Seen(b)
      if sa ~= sb then return sa > sb end
    elseif sort == "account" then
      local ra = accountRank[Get(a, "account", AccountOf) or ""] or math.huge
      local rb = accountRank[Get(b, "account", AccountOf) or ""] or math.huge
      if ra ~= rb then return ra < rb end
      local la, lb = Level(a), Level(b)
      if la ~= lb then return la > lb end
    else -- leveldown
      local la, lb = Level(a), Level(b)
      if la ~= lb then return la > lb end
    end
    if Name(a) ~= Name(b) then return Name(a) < Name(b) end
    return a < b
  end)
  return list
end
ns.BankViewCharacters, ns.BankViewNameOf, ns.BankViewLevelOf = Characters, NameOf, LevelOf -- (for the tests)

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
local frame, search, dropdown, accountDropdown, gear, seenText, bagText
local buttons, bagButtons, pageTabs = {}, {}, {}
state = { who = nil, bank = "char", page = 1, glow = nil, account = nil }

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

-- A character's bags: this one's as they are now; else as they were last seen
local function CharBags(who)
  if who and who == Me() and C.LiveBags then
    local live = C.LiveBags()
    if live then return live end
  end
  local c = C.db.chars[who or ""]
  return c and c.bv
end

local function CurrentView()
  if state.bank == "account" then return C.db.accountView end
  if state.bank == "bags" then return CharBags(Who()) end
  return CharView(Who())
end

-- Bags never seen: a backpack of 16 slots, empty, its four bag slots empty
local function EmptyBags()
  local t = { BACKPACK_SLOTS }
  for i = 2, BAGS_TABS do t[i] = 0 end
  return { t = t, b = {}, k = {}, s = {}, m = BAGS_TABS, empty = true }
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

-- The search's text (the game's way: folded, accents and case aside); "" with no search
local function SearchText() return search and ns:SearchKey(search:GetText() or "") or "" end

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

local Refresh, SlotButton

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
    if self.bank == "bags" then
      GameTooltip:SetText(self.pages > 1 and (L.BV_INVENTORY .. " · " .. (PAGE_NUMBER or "Page %d"):format(self.page)) or L.BV_INVENTORY, 1, 1, 1)
    else
      local text = self.bank == "account" and (ACCOUNT_BANK_PAGE_NUMBER or (L.BV_ACCOUNT .. " %d")) or (PAGE_NUMBER or "Page %d")
      GameTooltip:SetText(text:format(self.page), 1, 1, 1)
    end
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
      tab.bank, tab.page, tab.pages = bank, page, pages
      tab.Icon:SetTexture(bank == "account" and ACCOUNT_ICON or bank == "bags" and TAB_ICON or CHAR_ICONS[min(page, #CHAR_ICONS)])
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
  Add("bags", 1) -- (all the bags on one page)
  if C.db.accountView then Add("account", Pages(C.db.accountView)) end
  for i = n + 1, #pageTabs do pageTabs[i]:Hide() end
end

-- The bag slots under the slots (the game's RefreshBagButtons): one for each of the bank's tabs past its first, its
-- bag's icon and quality; a lock on each one not bought
local function LayBags(view, bags)
  local most = view and view.m or MAX_TABS
  for j, b in ipairs(bagButtons) do
    local tab = j + 1
    if bags then
      -- (the bags: the backpack first, each bag, the keyring; an empty bag slot drawn empty, no lock)
      b.bags = true
      if j <= most then
        local bag = view.k and view.k[j] or nil
        local id = bag and tonumber(bag:match("^item:(%d+)"))
        local icon = j == 1 and BAGS_ICON or (j == view.y and KEYRING_ICON) or (view.b and view.b[j]) or nil
        b.tab, b.bought, b.bag, b.kind = j, true, bag, j == 1 and "backpack" or (j == view.y and "keyring" or "bag")
        if SetItemButtonTexture then SetItemButtonTexture(b, icon) elseif b.icon then b.icon:SetTexture(icon) end
        if SetItemButtonQuality then pcall(SetItemButtonQuality, b, bag and Quality(id) or nil, id) end
        b.DisabledOverlay:Hide()
        b:Show()
      else
        b.tab, b.bought, b.bag, b.kind = nil, false, nil, nil
        b:Hide()
      end
    elseif tab <= most then
      b.bags, b.kind = nil, nil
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
      b.bags, b.kind = nil, nil
      b.tab, b.bought, b.bag = nil, false, nil
      b:Hide()
    end
  end
end

Refresh = function()
  if not (frame and frame:IsShown()) then return end
  local seen = CurrentView()
  local view = seen or (state.bank == "bags" and EmptyBags() or EmptyView())
  local total = Total(view)
  -- (the bags: all on one page, no higher than a page of the bank (11 rows): wider, a column more as needed)
  local bagsTab = state.bank == "bags"
  local columns, perPage = COLUMNS, PER_PAGE
  if bagsTab then
    columns = max(COLUMNS, ceil(total / (PER_PAGE / COLUMNS)))
    perPage = max(total, 1)
  end
  local pages = bagsTab and 1 or Pages(view)
  if state.page > pages then state.page = pages end
  local from = (state.page - 1) * perPage
  local shownSlots = max(0, min(perPage, total - from))
  local rows = ceil(shownSlots / columns)
  frame:SetHeight(BASE_HEIGHT + max(0, rows - BASE_ROWS) * ROW_HEIGHT)
  local width = WIDTH + (columns - COLUMNS) * (SLOT + GAP_X)
  if frame:GetWidth() ~= width then
    frame:SetWidth(width)
    -- (with ClassicUI, one of its row's windows: its room in the row as wide)
    local cui = frame.claraRowCui
    if cui and cui.SetSlotWidth then pcall(cui.SetSlotWidth, frame, width + TAB_ROOM) end
  end
  local text = SearchText()
  -- (each slot's tab: the bank's own first, then each bag's in turn)
  local tabOf, at = {}, 0
  for tab, n in ipairs(view.t) do
    for slot = at + 1, at + n do tabOf[slot] = tab end
    at = at + n
  end
  local account = state.bank == "account"
  for i = 1, max(perPage, #buttons) do
    local b = buttons[i]
    if not b and i <= shownSlots then b = SlotButton(i); buttons[i] = b end
    if b and i <= shownSlots then
      local col, row = (i - 1) % columns, floor((i - 1) / columns)
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", frame, "TOPLEFT", FIRST_X + col * (SLOT + GAP_X), FIRST_Y - row * (SLOT + GAP_Y))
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
    elseif b then
      b.link, b.tab = nil, nil
      b:Hide()
    end
  end
  local bags = bagsTab
  LayBags(not account and view or nil, bags)
  for _, b in ipairs(bagButtons) do if account then b:Hide() end end
  bagText:SetShown(not account)
  local name = account and L.BV_ACCOUNT
    or L[bags and "BV_BAGS_TITLE" or "BV_TITLE"]:format(Who() and NameOf(Who()) or MyName())
  if frame.SetTitle then frame:SetTitle(name) end
  local ago = Ago(seen and seen.at)
  local page = pages > 1 and ("  ·  " .. L.BV_PAGE:format(state.page, pages)) or ""
  if bags then
    seenText:SetText(not seen and L.BV_BAGS_NEVER or seen.live and (L.BV_BAGS_LIVE .. page) or (L.BV_SEEN:format(ago or "?") .. page))
  elseif not seen then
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
  -- (the accounts' menu: beside the characters', on the owner's accounts)
  if accountDropdown then
    local shown = AccountsShown()
    if not shown then state.account = nil end
    accountDropdown:SetShown(shown)
    if dropdown then dropdown:SetWidth(shown and 165 or 180) end
    if shown and accountDropdown.SetText then
      accountDropdown:SetText(state.account and (AccountName(state.account) or "?") or L.BV_ALL_ACCOUNTS)
    end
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
SlotButton = function(i)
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
      if self.bags then
        local backpack = type(BACKPACK_TOOLTIP) == "string" and BACKPACK_TOOLTIP or L.BV_BACKPACK
        local keyring = type(KEYRING) == "string" and KEYRING or L.BV_KEYRING
        GameTooltip:SetText(self.kind == "backpack" and backpack or self.kind == "keyring" and keyring or L.BV_NO_BAG)
      else
        GameTooltip:SetText(self.bought and (BANK_BAG or L.BV_BAG) or (BANK_BAG_PURCHASE or L.BV_BAG_BUY))
      end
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

-- A bank (or bags) holding an item the search names (any of its slots); never with no search; a character's: its bank
-- or its bags
local function ViewHolds(view, text)
  if text == "" or type(view) ~= "table" or type(view.s) ~= "table" then return false end
  for _, entry in pairs(view.s) do
    local item, _, id = Parse(entry)
    if item and Matches(id, text) then return true end
  end
  return false
end
local function BankHolds(key, text) return ViewHolds(CharView(key), text) or ViewHolds(CharBags(key), text) end
ns.BankViewHolds = BankHolds -- (for the tests)

-- A menu row lit green while its bank (or one of its account's) holds what the search names: the game's own row
-- highlight (MenuVariants.CreateHighlight, the gradient shown under the mouse) in green, kept shown
local LIT_R, LIT_G, LIT_B = 0.15, 1, 0.2
local function LightRow(radio)
  if type(radio) ~= "table" or not radio.AddInitializer then return end
  radio:AddInitializer(function(button)
    if not button.AttachTexture then return end
    local lit = button:AttachTexture()
    lit:SetAllPoints()
    if lit.SetBlendMode then lit:SetBlendMode("ADD") end
    lit:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    lit:SetDrawLayer("BACKGROUND")
    lit:SetVertexColor(LIT_R, LIT_G, LIT_B)
    lit:SetAlpha(1)
    lit:Show()
    button.claraBankLit = lit -- (for the tests)
  end)
end

-- A character's level at the right of its row: the character shown's in gold, the highest level's in white, the others'
-- in green (the game's menus: a font string attached, as the chat menu's shortcuts)
local function LevelText(key)
  local level = LevelOf(key)
  if not level then return nil end
  local top = (GetMaxLevelForPlayerExpansion and GetMaxLevelForPlayerExpansion()) or (GetMaxPlayerLevel and GetMaxPlayerLevel()) or 60
  local color = key == Who() and "ffffd100" or (level >= top and "ffebebeb" or "ff9cc46a")
  return ("|c%s%s|r"):format(color, L.BV_LEVEL:format(level))
end
ns.BankViewLevelText = LevelText -- (for the tests)

-- The character menu: the characters listed (Characters), the one shown always in it (a menu without it blanked the
-- name shown), each with its level at the right
local function Menu(root)
  -- (a long list scrolls, MENU_ROWS at a time)
  if root.SetScrollMode then root:SetScrollMode(MENU_ROWS * MENU_ROW_HEIGHT) end
  local list, who = Characters(), Who()
  local listed = false
  for _, key in ipairs(list) do listed = listed or key == who end
  if who and not listed then table.insert(list, 1, who) end
  local text = SearchText()
  for _, key in ipairs(list) do
    local c = C.db.chars[key]
    local label = ("|c%s%s|r"):format(ClassHex(c and c.class), NameOf(key))
    local radio = root:CreateRadio(label, function() return Who() == key end, function()
      state.who, state.bank, state.page = key, state.bank == "bags" and "bags" or "char", 1
      if ns.sv then ns.sv.bankViewWho = key end -- (the last one picked: shown first next time, the box on)
      Refresh()
    end, key)
    local level = LevelText(key)
    if level and type(radio) == "table" and radio.AddInitializer then
      radio:AddInitializer(function(button)
        if not button.AttachFontString then return end
        local text = button:AttachFontString()
        text:SetPoint("RIGHT")
        text:SetJustifyH("RIGHT")
        if text.SetTextToFit then text:SetTextToFit(level) else text:SetText(level) end
        -- (the row wide enough for both: the name, a gap, the level)
        if button.fontString and button.fontString.GetUnboundedStringWidth and text.GetUnboundedStringWidth then
          local width = button.fontString:GetUnboundedStringWidth() + text:GetUnboundedStringWidth() + 46
          if button.GetWidth and button:GetWidth() < width and button.SetWidth then button:SetWidth(width) end
        end
      end)
    end
    if BankHolds(key, text) then LightRow(radio) end
  end
end
ns.BankViewMenu = Menu -- (for the tests)

-- The accounts' menu: All, then each account with a character in the list (by its name: ICKSTU, WANJ, WoW1...).
-- An account picked: its characters alone in the character menu; the character shown not one of them: its first one.
local function AccountMenu(root)
  local function Pick(id)
    state.account = id
    local list = Characters()
    local listed = false
    for _, key in ipairs(list) do listed = listed or key == Who() end
    if id and not listed and list[1] then state.who, state.bank, state.page = list[1], state.bank == "bags" and "bags" or "char", 1 end
    Refresh()
  end
  root:CreateRadio(L.BV_ALL_ACCOUNTS, function() return state.account == nil end, function() Pick(nil) end, "all")
  local seen, ids = {}, {}
  for _, key in ipairs(Characters(true)) do
    local id = AccountOf(key)
    if id and not seen[id] then seen[id] = true; ids[#ids + 1] = id end
  end
  local order = {}
  if ns.Money and ns.Money.Accounts then for i, id in ipairs(ns.Money.Accounts()) do order[id] = i end end
  table.sort(ids, function(a, b)
    local ra, rb = order[a] or math.huge, order[b] or math.huge
    if ra ~= rb then return ra < rb end
    return tostring(a) < tostring(b)
  end)
  -- (an account lit when one of its characters' banks holds what the search names)
  local text, holds = SearchText(), {}
  if text ~= "" then
    for _, key in ipairs(Characters(true)) do
      local id = AccountOf(key)
      if id and not holds[id] and BankHolds(key, text) then holds[id] = true end
    end
  end
  for _, id in ipairs(ids) do
    local radio = root:CreateRadio(AccountName(id) or "?", function() return state.account == id end, function() Pick(id) end, id)
    if holds[id] then LightRow(radio) end
  end
end
ns.BankViewAccountMenu = AccountMenu -- (for the tests)

-- The gear's menu: how the list is sorted, and the character played at the top
local function GearMenu(root)
  if root.CreateTitle then root:CreateTitle(L.BV_SORT_TITLE) end
  for _, k in ipairs(SORTS) do
    local shown = (k ~= "role" or ns.Mail ~= nil) and (k ~= "account" or AccountsShown())
    if shown then
      root:CreateRadio(L["BV_SORT_" .. k:upper()], function() return Sort() == k end, function()
        if ns.sv then ns.sv.bankViewSort = k ~= "leveldown" and k or nil end
        Refresh()
      end, k)
    end
  end
  if root.CreateDivider then root:CreateDivider() end
  if root.CreateCheckbox then
    root:CreateCheckbox(L.BV_SORT_ME_FIRST, MeFirst, function()
      if ns.sv then ns.sv.bankViewMeFirst = not MeFirst() or nil end
      Refresh()
    end, "mefirst")
  end
end
ns.BankViewGearMenu = GearMenu -- (for the tests)

---------------------------------------------------------------------------
-- Its place, as Clara's quest log (QuestLogWindow.lua): a window of the game open (the mail, the character's, the
-- communities', the macros'...), it stands at the right of the rightmost one, its top with theirs, the game's own gap
-- between them; none open any more, back at its own place. The world map left out (the bank over it). Moved by hand
-- while beside one: left where it is put while that window stays open (that place kept as its own). Clara's quest log
-- stands at its right in turn. With ClassicUI (its quest log one of the windows of its row): one of that row's windows
-- too, laid out by ClassicUI with the game's, as its quest log.
---------------------------------------------------------------------------
local HOME_X, HOME_Y = 16, -116
local BESIDE_GAP = 32 -- (the game's panel manager's own gap, PANEl_SPACING_X)
local PANEL_AREAS = { "left", "doublewide", "center", "right" }
local beside, leftBeside, inRow = nil, nil, false
local besideHooked = setmetatable({}, { __mode = "k" })
local function ScreenOf(f) return f:GetEffectiveScale() / UIParent:GetEffectiveScale() end
-- The rightmost of the game's windows open now: it, its right edge and its top in the screen's units
local function RightmostPanel()
  if type(GetUIPanel) ~= "function" then return nil end
  local best
  for _, key in ipairs(PANEL_AREAS) do
    local ok, p = pcall(GetUIPanel, key)
    if ok and type(p) == "table" and p ~= frame and p ~= WorldMapFrame and p.IsShown and p:IsShown() then
      local right, top = p:GetRight(), p:GetTop()
      if right and top then
        local sc = ScreenOf(p)
        right, top = right * sc, top * sc
        if not best or right > best.right then best = { panel = p, right = right, top = top } end
      end
    end
  end
  return best
end
local function PlaceHome()
  local pos = ns.sv and ns.sv.bankViewPos
  local x, y = HOME_X, HOME_Y
  if type(pos) == "table" and type(pos[1]) == "number" and type(pos[2]) == "number" then x, y = pos[1], pos[2] end
  local scale = frame:GetScale()
  frame:ClearAllPoints()
  frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x / scale, y / scale)
end
-- Clara's quest log placed again after it (at its right, the bank being the rightmost window)
local function QuestLogAfter()
  local Q = ns.QuestLogPrivate
  local QL = Q and Q.QL
  if QL and QL.PlaceBeside then pcall(QL.PlaceBeside) end
end
local Place
local function PlaceSoon() if C_Timer and C_Timer.After then C_Timer.After(0, function() if Place then Place() end end) end end
Place = function()
  if not (frame and frame:IsShown()) or frame.moving or inRow then return end
  local b = RightmostPanel()
  if b and leftBeside == b.panel then QuestLogAfter() return end -- (moved by hand beside this one: left there)
  leftBeside = nil
  if b then
    beside = b.panel
    if not besideHooked[b.panel] and b.panel.HookScript then
      besideHooked[b.panel] = true
      b.panel:HookScript("OnHide", PlaceSoon) -- (closed by any path, the panel manager's or a plain Hide)
    end
    local scale = frame:GetScale()
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", (b.right + BESIDE_GAP) / scale, (b.top - UIParent:GetHeight()) / scale)
  else
    beside = nil
    PlaceHome()
  end
  QuestLogAfter()
end
ns.BankViewPlace = function() if Place then Place() end end -- (for the tests)
ns.BankViewBeside = function() return beside end
-- (a window of the game opened or closed through its panel manager: placed at once, the manager done)
for _, name in ipairs({ "ShowUIPanel", "HideUIPanel", "UpdateUIPanelPositions" }) do
  if type(_G[name]) == "function" then
    hooksecurefunc(name, function() if frame and frame:IsShown() then Place() end end)
  end
end
-- Dropped by hand: that place kept as its own (in the screen's units); beside a window, left there while it stays open
local function Dropped()
  frame.moving = nil
  local left, top = frame:GetLeft(), frame:GetTop()
  if inRow or not (left and top) then return end
  Call(frame, "SetUserPlaced", false) -- (Clara keeps its place, not the game's layout file)
  local sc = ScreenOf(frame)
  if ns.sv then ns.sv.bankViewPos = { math.floor(left * sc + 0.5), math.floor(top * sc - UIParent:GetHeight() + 0.5) } end
  if beside then leftBeside = beside end
  PlaceHome()
  QuestLogAfter()
end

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
  frame:SetScript("OnDragStart", function(self) self.moving = true self:StartMoving() end)
  frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() Dropped() end)
  frame:Hide()
  -- (with ClassicUI: one of its row's windows, Era's bank's panel number: beside its quest log, closing none)
  local cui = ns.QolRuns and ns:QolRuns("classicui") and ns.ClassicUIPrivate
  if cui and cui.RegisterClassicWindow then
    inRow = true
    pcall(cui.RegisterClassicWindow, frame, 6)
    frame.claraRowCui = cui
    -- (its room in the row: its width and its page tabs past its right edge, as ClassicUI's side-tab windows)
    if cui.SetSlotWidth then pcall(cui.SetSlotWidth, frame, WIDTH + TAB_ROOM) end
  end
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

  -- the chest (the portrait): a right click shows one world's characters only; dragged, it moves the window
  local portrait = (frame.GetPortrait and frame:GetPortrait()) or (frame.PortraitContainer and frame.PortraitContainer.portrait)
  if portrait then
    local chest = CreateFrame("Button", "ClaraBankWorldButton", frame)
    chest:SetAllPoints(portrait)
    chest:SetFrameLevel(frame:GetFrameLevel() + 530) -- (over the title bar's frames)
    chest:RegisterForClicks("RightButtonUp")
    Call(chest, "RegisterForDrag", "LeftButton")
    chest:SetScript("OnDragStart", function() frame.moving = true frame:StartMoving() end)
    chest:SetScript("OnDragStop", function() frame:StopMovingOrSizing() Dropped() end)
    chest:SetScript("OnClick", function(self, button)
      if button ~= "RightButton" or not (MenuUtil and MenuUtil.CreateContextMenu) then return end
      if GameTooltip then GameTooltip:Hide() end
      MenuUtil.CreateContextMenu(self, function(_, root)
        root:CreateTitle(L.BV_WORLD_TITLE)
        local function Hidden() return ns.sv and type(ns.sv.bankViewHide) == "table" and ns.sv.bankViewHide or {} end
        local function Changed()
          if ns.sv and ns.sv.bankViewHide and not next(ns.sv.bankViewHide) then ns.sv.bankViewHide = nil end
          -- (the character shown not of a world ticked: the first one listed)
          local list, listed = Characters(), false
          for _, key in ipairs(list) do listed = listed or key == Who() end
          if not listed and list[1] then state.who, state.page = list[1], 1 end
          Refresh()
        end
        for _, w in ipairs(WORLDS) do
          root:CreateCheckbox(w[2], function() return not Hidden()[w[1]] end, function()
            if not ns.sv then return end
            ns.sv.bankViewHide = ns.sv.bankViewHide or {}
            ns.sv.bankViewHide[w[1]] = not ns.sv.bankViewHide[w[1]] or nil
            Changed()
          end)
        end
        root:CreateDivider()
        root:CreateButton(L.BV_WORLD_ALL, function() if ns.sv then ns.sv.bankViewHide = nil end Changed() end)
      end)
    end)
    chest:SetScript("OnEnter", function(self)
      if not GameTooltip then return end
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      local hidden = ns.sv and type(ns.sv.bankViewHide) == "table" and ns.sv.bankViewHide or {}
      local ticked = {}
      for _, w in ipairs(WORLDS) do if not hidden[w[1]] then ticked[#ticked + 1] = w[2] end end
      local shown = #ticked == #WORLDS and L.BV_WORLD_ALL or (#ticked == 0 and "-" or table.concat(ticked, ", "))
      GameTooltip:SetText(L.BV_WORLD_TITLE .. ": " .. shown, 1, 1, 1)
      GameTooltip:AddLine(L.BV_WORLD_TIP, 0.4, 1, 0.4, true)
      GameTooltip:Show()
    end)
    chest:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    frame.worldButton = chest
  end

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
    local okA, ad = pcall(CreateFrame, "DropdownButton", nil, frame, "WowStyle1DropdownTemplate")
    if okA and ad then
      accountDropdown = ad
      accountDropdown:SetWidth(92)
      accountDropdown:SetPoint("LEFT", dropdown, "RIGHT", 6, 0)
      accountDropdown:SetupMenu(function(_, root) AccountMenu(root) end)
      accountDropdown:Hide()
    end
  end
  -- (the gear by the close button: its menu hangs from it, its top right corner on the gear's bottom right)
  local okG, g = pcall(CreateFrame, "DropdownButton", nil, frame, "UIPanelIconDropdownButtonTemplate")
  if okG and g then
    gear = g
    local close = frame.CloseButton or (frame.GetName and _G[(frame:GetName() or "") .. "CloseButton"])
    if close then gear:SetPoint("RIGHT", close, "LEFT", -2, 0) else gear:SetPoint("TOPRIGHT", -30, -5) end
    if gear.SetMenuAnchor and AnchorUtil and AnchorUtil.CreateAnchor then
      gear:SetMenuAnchor(AnchorUtil.CreateAnchor("TOPRIGHT", gear, "BOTTOMRIGHT", 0, -2))
    end
    gear:SetupMenu(function(_, root) GearMenu(root) end)
    gear:HookScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(L.BV_SORT_TITLE, 1, 1, 1)
      GameTooltip:Show()
    end)
    gear:HookScript("OnLeave", function() GameTooltip:Hide() end)
  end

  seenText = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  seenText:SetPoint("BOTTOM", 0, 10)
  frame:HookScript("OnShow", function()
    if PlaySound and SOUNDKIT then PlaySound(SOUNDKIT.IG_BACKPACK_OPEN) end
    leftBeside = nil
    Place()
    Refresh()
  end)
  frame:HookScript("OnHide", function()
    Glow(nil)
    if PlaySound and SOUNDKIT then PlaySound(SOUNDKIT.IG_BACKPACK_CLOSE) end
    if not inRow and C_Timer and C_Timer.After then C_Timer.After(0, QuestLogAfter) end -- (the quest log back home)
  end)
  ns.BankViewFrame, ns.BankViewButtons, ns.BankViewSearch = frame, buttons, search -- (for the tests)
  ns.BankViewTabs, ns.BankViewBags, ns.BankViewSeen, ns.BankViewDropdown = pageTabs, bagButtons, seenText, dropdown
  ns.BankViewAccountDropdown, ns.BankViewGear = accountDropdown, gear
end

-- Opened: the character played, or the last one picked (the box on and that character's bank seen); a character
-- given: that one's bank
function ns.BankViewToggle(who)
  if not frame then Build() end
  if who then
    state.who, state.bank, state.page = who, "char", 1
  elseif not frame:IsShown() then
    state.account = nil -- (opened: every account's characters, All)
    local last = ns:BankViewLast() and ns.sv and ns.sv.bankViewWho or nil
    local listed = false
    for _, key in ipairs(last and Characters() or {}) do listed = listed or key == last end
    state.who, state.bank, state.page = listed and last or nil, "char", 1
  end
  if frame:IsShown() and not who then frame:Hide() else frame:Show(); Refresh() end
end

-- (the bank or the bags just seen, or another character's come by the sync, the window open: shown again)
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
