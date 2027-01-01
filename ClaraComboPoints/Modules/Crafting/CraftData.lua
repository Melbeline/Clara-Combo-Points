local C_Timer = ClaraTimerProxy or C_Timer; local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - Reverse Engineering, its data (CraftUI.lua shows it, CraftGame.lua puts it in the
-- game's professions window, ClassicUI's window calls it). Kept for the account (ClaraCraftDB), and
-- shared with the other WoW accounts (Modules/Sync):
--   the account's characters' bags, bank and mailbox, read when each is open (each with when, the newer
--   wins), and each mail sent to one of them (counted on it until it opens its mail); the account bank;
--   each character's bank and bags slot by slot too (Modules/BankView shows them: its bank, its Bags tab);
--   the recipes seen in a professions window, any character's: what each makes, how many, from what,
--   and who knows it, so that a reagent made by another profession shows its own reagents too.
-- Also the search (a recipe found by its name or one of its reagents; "Name" in quotes: that recipe
-- alone) and the filter on what is in reach (all of a recipe's reagents, or some; the bags, or the
-- bank too).

local ADDON, ns = ...

local state = ns:QolState("reverseengineering")
-- Its own addon running: the text list is that one's; the rest is ours all the same.
if state ~= "on" and state ~= "standalone" then return end

local C = {}
ns.Craft = C
C.textAllowed = state == "on"

local issecret = issecretvalue or function() return false end
local floor, max, min = math.floor, math.max, math.min

local MAIL_KEEP = 30 * 86400    -- a mail sent, forgotten after the mail's own life
local MODES = { icons = true, text = true, off = true }

---------------------------------------------------------------------------
-- Saved data
---------------------------------------------------------------------------
local function Counts(t)
  local out = {}
  if type(t) == "table" then
    for id, n in pairs(t) do
      if type(id) == "number" and type(n) == "number" and n > 0 then out[id] = floor(n) end
    end
  end
  return out
end

-- A bank as it was seen, slot by slot (Modules/BankView shows it): { at = when, t = { slots of each tab, in order },
-- b = { [tab] = its bag's icon }, k = { [tab] = its bag ("item:...") }, m = the bank's tabs at most (its own and its
-- bag slots, bought or not), s = { [slot over all the tabs] = "item:...;count", ";q" after it a quest item, ";!" one
-- that starts a quest not taken yet } }. A character's bags the same way (its "bv"): its backpack first (tab 1), its
-- four bags (2 to 5: b, its bag's icon, k, its bag; an empty bag slot, no slot), its keyring last when it holds anything
-- (y: its tab); m: their number.
local function CleanView(v)
  if type(v) ~= "table" or type(v.t) ~= "table" or type(v.s) ~= "table" then return nil end
  local out = { at = type(v.at) == "number" and v.at or 0, t = {}, b = {}, s = {}, k = {},
    m = type(v.m) == "number" and v.m >= 1 and v.m <= 20 and floor(v.m) or nil,
    f = type(v.f) == "string" and #v.f > 0 and #v.f < 60 and v.f or nil, -- (f: the character's whole name)
    y = type(v.y) == "number" and v.y >= 2 and v.y <= 12 and floor(v.y) or nil } -- (y: a bags' keyring tab)
  for i, bag in pairs(type(v.k) == "table" and v.k or {}) do
    if type(i) == "number" and i >= 2 and i <= 20 and type(bag) == "string" and #bag < 200 and bag:find("^item:%d+") then out.k[i] = bag end
  end
  local total = 0
  for i, n in ipairs(v.t) do
    if type(n) ~= "number" or n < 0 or n > 200 or i > 12 then break end
    out.t[i] = floor(n)
    total = total + floor(n)
  end
  for i, icon in pairs(type(v.b) == "table" and v.b or {}) do
    if type(i) == "number" and (type(icon) == "number" or type(icon) == "string") then out.b[i] = icon end
  end
  for i, item in pairs(v.s) do
    if type(i) == "number" and i >= 1 and i <= total and type(item) == "string" and #item < 200 and item:find("^item:%d+") then
      out.s[i] = item
    end
  end
  return out
end

local function Clean(db)
  db = type(db) == "table" and db or {}
  local chars = {}
  for key, c in pairs(type(db.chars) == "table" and db.chars or {}) do
    if type(key) == "string" and key:find("-", 1, true) and type(c) == "table" then
      chars[key] = { bags = Counts(c.bags), bank = Counts(c.bank), mail = Counts(c.mail),
        mailAt = type(c.mailAt) == "number" and c.mailAt or nil, at = type(c.at) == "number" and c.at or 0,
        class = type(c.class) == "string" and c.class or nil, remote = c.remote == true or nil, view = CleanView(c.view),
        bv = CleanView(c.bv) }
    end
  end
  -- the mails sent to the account's characters: { to, at, items } each, by a key of its own
  local sends = {}
  for uid, s in pairs(type(db.sends) == "table" and db.sends or {}) do
    if type(uid) == "string" and type(s) == "table" and type(s.to) == "string" and type(s.at) == "number" then
      local items = Counts(s.items)
      if next(items) then sends[uid] = { to = s.to, at = s.at, items = items } end
    end
  end
  -- (before the sync: what was mailed lay on the character)
  for key, c in pairs(type(db.chars) == "table" and db.chars or {}) do
    local items = type(c) == "table" and Counts(c.sent)
    if items and next(items) and chars[key] then
      sends["old-" .. key] = { to = key, at = type(c.sentAt) == "number" and c.sentAt or 0, items = items }
    end
  end
  local recipes = {}
  for id, r in pairs(type(db.recipes) == "table" and db.recipes or {}) do
    if type(id) == "number" and type(r) == "table" and type(r.o) == "number" and type(r.r) == "table" then
      local list = {}
      for i = 1, #r.r - 1, 2 do
        if type(r.r[i]) == "number" and type(r.r[i + 1]) == "number" then
          list[#list + 1] = r.r[i]; list[#list + 1] = r.r[i + 1]
        end
      end
      local who = {}
      for k, on in pairs(type(r.w) == "table" and r.w or {}) do if type(k) == "string" and on == true then who[k] = true end end
      recipes[id] = { o = r.o, m = type(r.m) == "number" and r.m > 0 and r.m or 1, r = list, w = who,
        p = type(r.p) == "string" and r.p or nil, q = type(r.q) == "string" and r.q or nil, t = type(r.t) == "number" and r.t or 0 }
    end
  end
  -- the subcomponents folded (their reagents hidden), by the item they make
  local collapsed = {}
  for id, on in pairs(type(db.collapsed) == "table" and db.collapsed or {}) do
    if type(id) == "number" and on == true then collapsed[id] = true end
  end
  local filter = type(db.filter) == "table" and db.filter or {}
  local function Off(v) if v == false then return false end end -- (a box unticked; nil: its default, on)
  return { mode = MODES[db.mode] and db.mode or nil, chest = Off(db.chest), search = Off(db.search), nested = db.nested == true or nil,
    filter = { on = filter.on == true or nil, bank = filter.bank == true or nil, part = filter.part == true or nil },
    chars = chars, account = Counts(db.account), accountAt = type(db.accountAt) == "number" and db.accountAt or 0,
    accountView = CleanView(db.accountView),
    recipes = recipes, sends = sends, collapsed = next(collapsed) and collapsed or nil }
end
C.Clean = Clean
C.CleanView = CleanView

local db, me, mine
local realm

function C.Mode()
  local mode = db and db.mode or "icons"
  if mode == "text" and not C.textAllowed then return "icons" end
  return mode
end
function C.SetMode(mode) if MODES[mode] then db.mode = mode ~= "icons" and mode or nil end end
function C.Option(key) return db ~= nil and db[key] ~= false end
function C.SetOption(key, on) if on then db[key] = nil else db[key] = false end end
function C.Nested() return db ~= nil and db.nested == true end
function C.SetNested(on) db.nested = on and true or nil end
function C.Collapsed(id) return db ~= nil and db.collapsed ~= nil and db.collapsed[id] == true end
function C.SetCollapsed(id, on)
  if not db or type(id) ~= "number" then return end
  db.collapsed = db.collapsed or {}
  db.collapsed[id] = on and true or nil
  if not next(db.collapsed) then db.collapsed = nil end
end
function C.Filter() return db and db.filter or {} end
function C.SetFilter(key, on) db.filter[key] = on and true or nil end

---------------------------------------------------------------------------
-- Characters
---------------------------------------------------------------------------
-- A character's key: its whole name, first name and surname, and its realm ("Clara Moon-Realm": Identity.lua). Never
-- its first name alone, which the game gives apart (UnitName) and two characters can share on a realm. A name typed (the
-- mail's To field) is a character only when it is whole ("Clara Moon"); a first name alone tells no one.
local Id = ns.Id
local function KeyOf(name)
  if type(name) ~= "string" or name == "" or issecret(name) then return nil end
  local key = Id.Key(name, realm)
  if not key then return nil end
  for k in pairs(db.chars) do
    if Id.Same(k, key) then return k end
  end
  return key
end
C.KeyOf = KeyOf

-- Entries an earlier version kept by a first name alone ("Clara-Realm"; the mails sent to one, who knows a recipe): under
-- the character's key now when it can be told (the whole name kept with its bank; this character; the one character of
-- that first name Clara knows, the account's own first), else let go (made again as that character is read)
local function Rekey()
  local Gd = ns.Money
  local function Own(k)
    local rec = Gd and Gd.db and Gd.db.chars and Gd.db.chars[k]
    return rec ~= nil and rec.a == Gd.db.me
  end
  local old = {}
  for key, c in pairs(db.chars) do if not Id.IsWhole(key) then old[#old + 1] = { key, c } end end
  local to = {}
  for _, e in ipairs(old) do
    local key, c = e[1], e[2]
    local _, where = Id.Parse(key)
    local whole = (c.view and c.view.f and Id.Key(c.view.f, where)) or Id.Migrate(key, nil, Own)
    db.chars[key] = nil
    to[key] = whole or false
    if not whole then Id.Dropped("reverse engineering", key) end
    if whole then
      local there = db.chars[whole]
      if not there or (there.at or 0) < (c.at or 0) or (there.remote and not c.remote) then db.chars[whole] = c end
    end
  end
  for uid, s in pairs(db.sends) do
    local whole = to[s.to]
    if whole then s.to = whole elseif whole == false or not Id.IsWhole(s.to) then db.sends[uid] = nil end
  end
  for _, r in pairs(db.recipes) do
    local list = {}
    for k in pairs(r.w) do list[#list + 1] = k end
    for _, k in ipairs(list) do
      if not Id.IsWhole(k) then
        r.w[k] = nil
        if to[k] then r.w[to[k]] = true end
      end
    end
  end
  return #old > 0
end
C.Rekey = Rekey

-- A key as shown: the whole name, its realm after it when another
local function ShortName(key)
  local name, where = Id.Parse(key)
  if not name then return key end
  if not where or where == realm then return name end
  return key
end
C.ShortName = ShortName

-- One of the account's characters: met here (any level), or one the mail module knows as such
-- (the account's own, Main/alt or Bank alt)
function C.IsMine(name)
  local key = KeyOf(name)
  if not key then return false end
  if db.chars[key] and not db.chars[key].remote then return true end
  local mail = ns.Mail and ns.Mail.db
  if mail then
    local whole = Id.Name(key)
    if mail.own and mail.own[whole:lower()] then return true end
    if ns.Mail.HasCategory and (ns.Mail.HasCategory(whole, "mainalt") or ns.Mail.HasCategory(whole, "bankalt")) then
      return true
    end
  end
  return db.chars[key] ~= nil
end

---------------------------------------------------------------------------
-- What is where
---------------------------------------------------------------------------
local function ItemCount(id, bank)
  local get = C_Item and C_Item.GetItemCount or GetItemCount
  return get and get(id, bank or false) or 0
end

-- Bags now (the game's own count)
function C.Bags(id) return ItemCount(id) end

-- The bank: as read at the last visit (the game's own count while it is open); the account's tabs apart
function C.Bank(id) return (mine and mine.bank[id] or 0) end
function C.AccountBank(id) return db and db.account[id] or 0 end

-- In reach as the settings say: bags, and the bank if asked
function C.Have(id, withBank)
  local n = C.Bags(id)
  if withBank then n = n + C.Bank(id) + C.AccountBank(id) end
  return n
end

-- What was mailed to a character and not seen in its mailbox yet
local function Mailed(key, id)
  local c = db.chars[key]
  local seen = c and c.mailAt or 0
  local n = 0
  for _, s in pairs(db.sends) do
    if s.to == key and s.at > seen then n = n + (s.items[id] or 0) end
  end
  return n
end
C.Mailed = Mailed

-- The account's other characters having some: { { name, bags, bank, mail }, ... }, most first
function C.Others(id)
  local list = {}
  for key, c in pairs(db.chars) do
    if key ~= me then
      local bags, bank, mail = c.bags[id] or 0, c.bank[id] or 0, (c.mail[id] or 0) + Mailed(key, id)
      if bags + bank + mail > 0 then
        list[#list + 1] = { name = ShortName(key), bags = bags, bank = bank, mail = mail, class = c.class,
          remote = c.remote, total = bags + bank + mail }
      end
    end
  end
  table.sort(list, function(a, b)
    if a.total ~= b.total then return a.total > b.total end
    return a.name < b.name
  end)
  return list
end

-- A slot's item: its link, its ID, its count, as the container tells them; an item whose data the client has not loaded
-- yet (the container may answer nothing for it, as Syndicator found): from its place itself, its data asked for. The
-- slot is never taken for empty for that.
local function SlotItem(bag, slot)
  local api = C_Container
  local ok, info = pcall(api.GetContainerItemInfo, bag, slot)
  info = ok and type(info) == "table" and info or nil
  local link, id, count = info and info.hyperlink, info and info.itemID, info and info.stackCount
  local item = C_Item
  if not (id or link) and item and item.DoesItemExist and item.GetItemID then
    local loc = { bagID = bag, slotIndex = slot }
    local okE, exists = pcall(item.DoesItemExist, loc)
    if okE and exists == true then
      local okI, itemID = pcall(item.GetItemID, loc)
      id = okI and itemID or nil
      if item.GetStackCount then
        local okC, n = pcall(item.GetStackCount, loc)
        count = okC and n or nil
      end
      if id and item.RequestLoadItemDataByID then pcall(item.RequestLoadItemDataByID, id) end
    end
  end
  if link ~= nil and (issecret(link) or type(link) ~= "string") then link = nil end
  if id ~= nil and (issecret(id) or type(id) ~= "number") then id = nil end
  if count ~= nil and (issecret(count) or type(count) ~= "number") then count = nil end
  return link, id, count
end

local function Scan(bags)
  local counts = {}
  local api = C_Container
  if not (api and api.GetContainerNumSlots and api.GetContainerItemInfo) then return counts end
  for _, bag in ipairs(bags) do
    for slot = 1, api.GetContainerNumSlots(bag) or 0 do
      local _, id, n = SlotItem(bag, slot)
      if id then counts[id] = (counts[id] or 0) + (n or 1) end
    end
  end
  return counts
end

local B = Enum and Enum.BagIndex or {}
local BAGS, BANK, ACCOUNT = { 0, 1, 2, 3, 4 }, {}, {}
if B.ReagentBag then BAGS[#BAGS + 1] = B.ReagentBag end
if B.Keyring then BAGS[#BAGS + 1] = B.Keyring end
for i = 1, 9 do
  if B["CharacterBankTab_" .. i] then BANK[#BANK + 1] = B["CharacterBankTab_" .. i] end
  if B["AccountBankTab_" .. i] then ACCOUNT[#ACCOUNT + 1] = B["AccountBankTab_" .. i] end
end
-- (WoW Forever's own numbers where its list is missing: the character bank's tabs 6 to 14, never -1, its keyring)
if #BANK == 0 then for i = 6, 14 do BANK[#BANK + 1] = i end end

-- The character bank's tabs, as the game's own bank window takes them (C_Bank.FetchPurchasedBankTabData: the tabs
-- bought, in order, each its container); where the game does not tell, WoW Forever's fixed list above
local function BankTabs()
  local api, kinds = C_Bank, Enum and Enum.BankType
  if api and api.FetchPurchasedBankTabData and kinds and kinds.Character then
    local ok, tabs = pcall(api.FetchPurchasedBankTabData, kinds.Character)
    if ok and type(tabs) == "table" and not issecret(tabs) then
      local list = {}
      for _, tab in ipairs(tabs) do
        local id = type(tab) == "table" and tab.ID
        if type(id) == "number" and not issecret(id) then list[#list + 1] = id end
      end
      if #list > 0 then return list end
    end
  end
  return BANK
end
C.BankTabs = BankTabs

local bankOpen = false
local lastRead -- (the bank's last reading this session, for /cl souris: when, its slots, what told the bank was open)
C.putBack = 0  -- (this character's entry found taken away and put back, this session)

-- This character's entry, as it is read or written: the one in the data. Taken away by anything (an older sync let go
-- of a first-name record of another account's, this very character's key): put back as it was; replaced: the new one.
local function Bound()
  if not (me and db and mine) then return false end
  local now = db.chars[me]
  if now ~= mine then
    if type(now) == "table" then
      mine = now
      mine.remote = nil
    else
      db.chars[me] = mine
      C.putBack = C.putBack + 1
    end
  end
  return true
end

-- The bank open: the game's bank event (BANKFRAME_OPENED), the newer interaction event naming a banker (the game's bank
-- window answers three: a banker, a character banker, an account banker), or the game's bank window shown (whichever
-- this client gives)
local PIT = Enum and Enum.PlayerInteractionType or {}
local BANKERS = { [PIT.Banker or 8] = true, [PIT.CharacterBanker or 67] = true, [PIT.AccountBanker or 68] = true }
local openedBy
local function BankOpen()
  if bankOpen then return true end
  local frame = _G.BankFrame
  if frame and frame.IsShown and frame:IsShown() then openedBy = openedBy or "its window"; return true end
  return false
end

-- This character's entry changed (C.Touched: the sync sends it on)
local function Touch(kind, key)
  if C.Touched then C.Touched(kind, key) end
end

local function Same(a, b)
  for id, n in pairs(a) do if b[id] ~= n then return false end end
  for id in pairs(b) do if not a[id] then return false end end
  return true
end

-- A slot's quest mark, as the game's bank shows it: ";q" a quest item (its gold border), ";!" one that starts a quest
-- not taken yet (its "!"); "" else
local function QuestMark(bag, slot)
  local api = C_Container
  if not (api and api.GetContainerItemQuestInfo) then return "" end
  local ok, q = pcall(api.GetContainerItemQuestInfo, bag, slot)
  if not ok or type(q) ~= "table" then return "" end
  local id, active, isQuest = q.questID, q.isActive, q.isQuestItem
  if issecret(id) or issecret(active) or issecret(isQuest) then return "" end
  if id and not active then return ";!" end
  if id or isQuest then return ";q" end
  return ""
end

-- A bank slot by slot, as its window shows it: its tabs in order, each slot's item ("item:...;count"), each tab's bag
local function ViewOf(list, tabIndex)
  local api = C_Container
  if not (api and api.GetContainerNumSlots and api.GetContainerItemInfo) then return nil end
  local view, at = { t = {}, b = {}, s = {}, k = {} }, 0
  for i, bag in ipairs(list) do
    local n = tonumber(api.GetContainerNumSlots(bag)) or 0
    view.t[i] = n
    for slot = 1, n do
      local link, id, count = SlotItem(bag, slot)
      local item = link and link:match("|H(item:[%-%d:]+)|h")
      item = item and item:gsub(":+$", "") or (id and ("item:" .. id))
      if item then view.s[at + slot] = item .. ";" .. tostring(count or 1) .. QuestMark(bag, slot) end
    end
    at = at + n
    -- (its bag: the bank's bag slots, the first tab the bank's own; its icon, the bag itself for its tooltip)
    if tabIndex and i > 1 and ItemLocation and C_Item and C_Item.GetItemIcon and C_Item.DoesItemExist then
      local okL, loc = pcall(ItemLocation.CreateFromBagAndSlot, ItemLocation, tabIndex, i)
      if okL and loc and pcall(C_Item.DoesItemExist, loc) and C_Item.DoesItemExist(loc) then
        local okI, icon = pcall(C_Item.GetItemIcon, loc)
        if okI and icon and not issecret(icon) then view.b[i] = icon end
        local okK, link = pcall(C_Item.GetItemLink, loc)
        local item = okK and type(link) == "string" and not issecret(link) and link:match("|H(item:[%-%d:]+)|h")
        if not item and C_Item.GetItemID then
          local okD, id = pcall(C_Item.GetItemID, loc)
          item = okD and type(id) == "number" and not issecret(id) and ("item:" .. id) or nil
        end
        if item then view.k[i] = item:gsub(":+$", "") end
      end
    end
  end
  -- (the bank's tabs at most: its bag slots shown, bought or not)
  local kinds = Enum and Enum.BankType
  if tabIndex and C_Bank and C_Bank.FetchMaxNumBankTabs and kinds and kinds.Character then
    local ok, most = pcall(C_Bank.FetchMaxNumBankTabs, kinds.Character)
    if ok and type(most) == "number" and not issecret(most) and most >= 1 and most <= 20 then view.m = most end
  end
  return view
end
C.ViewOf = ViewOf -- (for the tests)

-- What the bank reading knows, for /cl souris: this character, the banks seen, the bank's tabs as the game tells them
function C.BankReport()
  local seen, names = 0, {}
  for key, c in pairs(db and db.chars or {}) do
    if type(c) == "table" and c.view then
      seen = seen + 1
      local n = 0
      for _, x in ipairs(c.view.t or {}) do n = n + x end
      if #names < 6 then names[#names + 1] = ("%s (%d slots)"):format(key, n) end
    end
  end
  local tabs = {}
  if BankOpen() and C_Container and C_Container.GetContainerNumSlots then
    for _, bag in ipairs(BankTabs()) do
      local ok, n = pcall(C_Container.GetContainerNumSlots, bag)
      tabs[#tabs + 1] = bag .. ":" .. tostring(ok and n or "?")
    end
  end
  local last = lastRead and ("last read %s ago (%d slots in %d tabs, open by %s)"):format(
    SecondsToTime and SecondsToTime(math.max(1, time() - lastRead.at)) or math.max(1, time() - lastRead.at) .. " s", lastRead.slots,
    lastRead.tabs, lastRead.by) or "not read this session"
  local bagsKept = 0
  for _, c in pairs(db and db.chars or {}) do if type(c) == "table" and c.bv then bagsKept = bagsKept + 1 end end
  return ("bank: this character %s%s, banks seen %d%s%s, bags kept %d, the account bank %s, the bank %s, %s%s"):format(tostring(me or "not known yet"),
    me and db and db.chars[me] and db.chars[me].view and " (its bank kept)" or (me and " (its bank not kept)" or ""),
    seen, #names > 0 and " (" or "", table.concat(names, ", ") .. (#names > 0 and ")" or ""), bagsKept,
    db and db.accountView and "seen" or "never seen",
    BankOpen() and ("open, its tabs " .. (#tabs > 0 and table.concat(tabs, " ") or "none")) or "closed", last,
    C.putBack > 0 and (", its entry put back " .. C.putBack .. " time(s)") or "")
end

local function SameView(a, b)
  if not (a and b) or #a.t ~= #b.t then return false end
  for i, n in ipairs(a.t) do if b.t[i] ~= n then return false end end
  for i, v in pairs(a.s) do if b.s[i] ~= v then return false end end
  for i in pairs(b.s) do if not a.s[i] then return false end end
  for i, v in pairs(a.b) do if b.b[i] ~= v then return false end end
  for i, v in pairs(a.k or {}) do if (b.k or {})[i] ~= v then return false end end
  for i in pairs(b.k or {}) do if not (a.k or {})[i] then return false end end
  return a.f == b.f and a.m == b.m and a.y == b.y
end

-- This character's whole name ("First Surname"), kept with its bank as seen
local function WholeName()
  local ok, name = pcall(ns.FullName, ns, "player")
  if ok and type(name) == "string" and name ~= "" and #name < 60 then return name end
  return nil
end

-- This character's bags slot by slot, as the bank's view (Modules/BankView's Bags tab): its backpack, its four bags
-- (each bag's icon and item from its equipment slot), its keyring after them while it holds anything
local KEYRING = B.Keyring or KEYRING_CONTAINER or -1
local function BagsView()
  local api = C_Container
  local view = ViewOf({ 0, 1, 2, 3, 4 })
  if not view then return nil end
  for i = 2, 5 do
    local okI, inv = pcall(api.ContainerIDToInventoryID, i - 1)
    if okI and type(inv) == "number" and not issecret(inv) then
      local okT, icon = pcall(GetInventoryItemTexture, "player", inv)
      if okT and icon and not issecret(icon) then view.b[i] = icon end
      local okL, link = pcall(GetInventoryItemLink, "player", inv)
      local item = okL and type(link) == "string" and not issecret(link) and link:match("|H(item:[%-%d:]+)|h")
      if item then view.k[i] = item:gsub(":+$", "") end
    end
  end
  local keys = ViewOf({ KEYRING })
  if keys and next(keys.s) and (keys.t[1] or 0) > 0 then
    local at = 0
    for _, n in ipairs(view.t) do at = at + n end
    local i = #view.t + 1
    view.t[i], view.y = keys.t[1], i
    for slot, entry in pairs(keys.s) do view.s[at + slot] = entry end
  end
  view.m = #view.t
  view.f = WholeName()
  return view
end
C.BagsView = BagsView -- (for the tests)

-- This character's bags, as they are now (the Bags tab shows the character played's so)
function C.LiveBags()
  if not me then return nil end
  local view = BagsView()
  if view then view.at, view.live = time(), true end
  return view
end

-- Its bags read again (each bag changed, the world entered): their counts and their slots; what changed sent on
function C.ScanBags()
  if not Bound() then return end
  local bags = Scan(BAGS)
  local bv = BagsView()
  if Same(bags, mine.bags) and mine.at > 0 and (not bv or SameView(bv, mine.bv)) then return end
  mine.bags, mine.at = bags, time()
  if bv then bv.at = mine.at; mine.bv = bv end
  Touch("h", me)
  if C.BankSeen then C.BankSeen() end -- (the bank window open on its Bags tab: shown again)
end

-- The account bank viewable here: not locked, as the game tells (as Syndicator reads it)
local function AccountViewable()
  local api, kinds = C_Bank, Enum and Enum.BankType
  if not (api and kinds and kinds.Account) then return true end
  if api.FetchBankLockedReason then
    local ok, why = pcall(api.FetchBankLockedReason, kinds.Account)
    if ok and why ~= nil then return false end
  end
  if api.CanViewBank then
    local ok, can = pcall(api.CanViewBank, kinds.Account)
    if ok and can == false then return false end
  end
  return true
end

-- The account bank, where the game has one; locked, or no slot at all: what was kept stays
local function BankAccount()
  if #ACCOUNT == 0 or not AccountViewable() then return end
  local aview = ViewOf(ACCOUNT, B.Accountbanktab)
  local slots = 0
  for _, n in ipairs(aview and aview.t or {}) do slots = slots + n end
  if aview and slots == 0 then return end
  local account = Scan(ACCOUNT)
  local any = next(account) or next(db.account)
  if (any and not Same(account, db.account)) or (aview and any and not SameView(aview, db.accountView)) then
    db.account, db.accountAt = account, time()
    if aview then aview.at = db.accountAt; db.accountView = aview end
    Touch("a", "a")
  end
end

-- This character's bank viewable where the bank is open (an account banker shows the account bank alone)
local function CharBankViewable()
  local api = C_Bank
  if not (api and api.CanViewBank and Enum and Enum.BankType and Enum.BankType.Character) then return true end
  local ok, can = pcall(api.CanViewBank, Enum.BankType.Character)
  if not ok or can ~= false then return true end
  -- (the game's own bank window showing this character's bank: viewable, whatever the game answered first)
  local frame = _G.BankFrame
  if frame and frame.IsShown and frame:IsShown() and frame.GetActiveBankType then
    local okT, kind = pcall(frame.GetActiveBankType, frame)
    if okT and kind == Enum.BankType.Character then return true end
  end
  return false
end

-- Why this character's bank is not read now (nil when it is): what the bank window says in place of "never seen"
local function Slots(list)
  local n, parts = 0, {}
  for _, bag in ipairs(list) do
    local ok, k = pcall(C_Container.GetContainerNumSlots, bag)
    k = ok and tonumber(k) or 0
    n = n + k
    parts[#parts + 1] = bag .. ":" .. k
  end
  return n, table.concat(parts, " ")
end
function C.BankWhy()
  if not BankOpen() then return "closed" end
  if not me then return "me" end
  if not CharBankViewable() then return "locked" end
  if not (C_Container and C_Container.GetContainerNumSlots) then return "empty", "" end
  local n, parts = Slots(BankTabs())
  if n == 0 then return "empty", parts end
  return nil
end

function C.ScanBank()
  if not (Bound() and BankOpen()) then return end
  if not CharBankViewable() then
    BankAccount()
    if C.BankSeen then C.BankSeen() end
    return
  end
  local tabs = BankTabs()
  local bank = Scan(tabs)
  local view = ViewOf(tabs, B.Characterbanktab)
  local slots = 0
  for _, n in ipairs(view and view.t or {}) do slots = slots + n end
  if view and slots == 0 then return end -- (no slot at all: the bank no longer told, as it closes; what was kept stays)
  if view then view.f = WholeName() end
  if not Same(bank, mine.bank) or (view and not SameView(view, mine.view)) then
    mine.bank, mine.at = bank, time()
    if view then view.at = mine.at; mine.view = view end
    Touch("h", me)
  end
  lastRead = { at = time(), slots = slots, tabs = view and #view.t or 0, by = openedBy or "?" }
  BankAccount()
  if C.BankSeen then C.BankSeen() end
end

-- This character's bank as it is now, while it is open: the viewer shows it so (as Baganator shows the bank it stands
-- at), whatever was kept of it
function C.LiveView()
  if not (me and BankOpen() and CharBankViewable()) then return nil end
  local view = ViewOf(BankTabs(), B.Characterbanktab)
  local slots = 0
  for _, n in ipairs(view and view.t or {}) do slots = slots + n end
  if not view or slots == 0 then return nil end
  view.f, view.at, view.live = WholeName(), time(), true
  return view
end

-- The mailbox as it is: what was mailed to this character is in it now
function C.ScanMail()
  if not (Bound() and GetInboxNumItems and GetInboxItem) then return end
  local counts = {}
  for i = 1, GetInboxNumItems() or 0 do
    for j = 1, ATTACHMENTS_MAX_RECEIVE or 16 do
      local _, id, _, n = GetInboxItem(i, j)
      if id and n and not issecret(id) then counts[id] = (counts[id] or 0) + n end
    end
  end
  mine.mail, mine.mailAt, mine.at = counts, time(), time()
  Touch("h", me)
end

-- A mail going to one of the account's characters: its attachments counted on that one
local pending
local function OnSend(name)
  pending = nil
  if not (db and C.IsMine(name) and GetSendMailItem) then return end
  local items = {}
  for i = 1, ATTACHMENTS_MAX_SEND or 12 do
    local _, id, _, n = GetSendMailItem(i)
    if id and n and not issecret(id) then items[id] = (items[id] or 0) + n end
  end
  if next(items) then pending = { key = KeyOf(name), items = items } end
end

local sendCount = 0
local function Sent()
  if not pending then return end
  local key, items = pending.key, pending.items
  pending = nil
  if not db.chars[key] then
    db.chars[key] = { bags = {}, bank = {}, mail = {}, at = 0, remote = true }
  end
  sendCount = sendCount + 1
  local uid = ("%s-%d-%d"):format(me or "?", time(), sendCount)
  db.sends[uid] = { to = key, at = time(), items = items }
  Touch("s", uid)
end
C.OnSend, C.Sent = OnSend, Sent -- (for the tests)

---------------------------------------------------------------------------
-- Recipes
---------------------------------------------------------------------------
local live = {}      -- recipe ID -> { o, m, r, q, name } read from the game this session
local byItem         -- item made -> recipe ID

local function Schematic(id)
  local api = C_TradeSkillUI
  if not (api and api.GetRecipeSchematic) then return end
  local ok, s = pcall(api.GetRecipeSchematic, id, false)
  if ok and type(s) == "table" then return s end
end

local BASIC = Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Basic

-- A recipe as the game gives it (its basic reagents, the first item of each), kept for the session
function C.Read(id)
  if live[id] ~= nil then return live[id] or nil end
  local s = Schematic(id)
  if not s or not s.outputItemID then live[id] = false return nil end
  local list = {}
  for _, slot in ipairs(s.reagentSlotSchematics or {}) do
    local first = slot.reagents and slot.reagents[1]
    if (BASIC == nil or slot.reagentType == nil or slot.reagentType == BASIC) and first and first.itemID
      and (slot.quantityRequired or 0) > 0 then
      list[#list + 1] = first.itemID
      list[#list + 1] = slot.quantityRequired
    end
  end
  local needs = {}
  local api = C_TradeSkillUI
  local reqs = api.GetRecipeRequirements and api.GetRecipeRequirements(id)
  for _, req in ipairs(reqs or {}) do if type(req.name) == "string" then needs[#needs + 1] = req.name end end
  local r = { o = s.outputItemID, m = max(1, s.quantityMin or 1), r = list, q = #needs > 0 and table.concat(needs, ", ") or nil,
    name = s.name }
  live[id] = r
  return r
end

-- Kept for the account, with who knows it
local function Keep(id, profession)
  local r = C.Read(id)
  if not r then return end
  local old = db.recipes[id]
  if old and me and old.w[me] and old.p then return end -- (known already, by this character)
  local who = old and old.w or {}
  if me then who[me] = true end
  db.recipes[id] = { o = r.o, m = r.m, r = r.r, q = r.q, p = profession or (old and old.p), w = who, t = time() }
  byItem = nil
  Touch("p", id)
end
function C.RecipesChanged() byItem = nil end

-- A recipe, read now or kept from before
-- (a recipe neither the game nor Reverse Engineering knows: the saved professions' reagents, seen in another player's
-- window, Modules/SavedProfs)
function C.Recipe(id)
  local r = C.Read(id) or db.recipes[id]
  local external = ns.SavedProfs and ns.SavedProfs.ExternalRecipe
  if (not r or #r.r == 0) and external then return external(id) or r end
  return r
end

-- The recipe making an item (one this character knows first)
function C.RecipeFor(itemID)
  if not byItem then
    byItem = {}
    for id, r in pairs(db.recipes) do
      if not byItem[r.o] or (me and r.w[me]) then byItem[r.o] = id end
    end
    for id, r in pairs(live) do if r then byItem[r.o] = byItem[r.o] or id end end
  end
  return byItem[itemID]
end

-- Who else knows it, and in which profession
function C.KnownBy(id)
  local r = db.recipes[id]
  if not r then return nil end
  local names = {}
  for key in pairs(r.w) do names[#names + 1] = ShortName(key) end
  table.sort(names)
  return names, r.p, me and r.w[me]
end

-- Reagents as { { id, count }, ... }
function C.Reagents(id)
  local r = C.Recipe(id)
  local out = {}
  if not r then return out end
  for i = 1, #r.r - 1, 2 do out[#out + 1] = { r.r[i], r.r[i + 1] } end
  return out
end

-- How many can be made from the bags (its own recipe's reagents)
function C.Craftable(id, withBank)
  local r = C.Recipe(id)
  if not r or #r.r == 0 then return 0 end
  local crafts
  for i = 1, #r.r - 1, 2 do
    local n = floor(C.Have(r.r[i], withBank) / r.r[i + 1])
    crafts = crafts and min(crafts, n) or n
  end
  return (crafts or 0) * r.m
end

-- The open window's recipes kept, a few a frame (its list is long)
local queue, queued = {}, {}
local function Drain()
  for _ = 1, 12 do
    local job = table.remove(queue)
    if not job then return end
    Keep(job[1], job[2])
  end
  C_Timer.After(0, Drain)
end
function C.LearnWindow()
  local api = C_TradeSkillUI
  if not (api and api.GetFilteredRecipeIDs and api.GetRecipeInfo) then return end
  if api.IsTradeSkillLinked and api.IsTradeSkillLinked() then return end
  if api.IsNPCCrafting and api.IsNPCCrafting() then return end
  local prof = api.GetBaseProfessionInfo and api.GetBaseProfessionInfo()
  local profession = prof and prof.professionName
  local ids = (api.GetAllRecipeIDs and api.GetAllRecipeIDs()) or api.GetFilteredRecipeIDs() or {}
  local start = #queue == 0
  for _, id in ipairs(ids) do
    local info = not queued[id] and api.GetRecipeInfo(id)
    if info and info.learned then
      queued[id] = true
      queue[#queue + 1] = { id, profession }
    end
  end
  if start and #queue > 0 then C_Timer.After(0, Drain) end
end

---------------------------------------------------------------------------
-- The search: a recipe's name, or one of its reagents' (accents and case aside); "Name" in quotes:
-- the recipe of that very name (or making that very item), alone
---------------------------------------------------------------------------
local hay = {}       -- recipe ID -> { name, item, all } (search keys); kept once every name was there

-- An item's name. One the game does not have yet is asked for once (its answer, GET_ITEM_INFO_RECEIVED or
-- ITEM_DATA_LOAD_RESULT, says when it came, or that it never will), then left alone: asked again each time the
-- recipes are searched, the game's answers made the professions list again and again, its rows never clickable
-- (the list made anew between the press and the release). A request with no answer is tried once more a minute on.
local asked = {}     -- item ID -> when it was asked for (an answer pending)
local missing = {}   -- item ID -> true: the game said it has no such item
C.itemRequests = {}  -- (when items were asked for, for the mouse report)
local RETRY = 60
local function ItemName(id)
  if missing[id] then return nil end
  local at = asked[id]
  if at and GetTime() - at < RETRY then return nil end -- (asked: its answer awaited, not asked again)
  local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
  if name then
    asked[id] = nil
    return name
  end
  if at then missing[id] = true return nil end -- (asked twice, never came)
  asked[id] = GetTime()
  local list = C.itemRequests
  list[#list + 1] = GetTime()
  if #list > 50 then table.remove(list, 1) end
  if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
  return nil
end
C.ItemName = ItemName
-- The game's answer: the name there now, or none to wait for
function C.ItemAnswered(id, ok)
  if type(id) ~= "number" or not asked[id] then return end
  asked[id] = nil
  if ok == false then missing[id] = true end
end
function C.ItemMissing(id) return missing[id] == true end

local function Hay(id, name)
  local h = hay[id]
  if h then return h end
  local key = ns.SearchKey
  local r = C.Recipe(id)
  local whole = true
  local parts = { key(ns, name or (r and r.name) or "") }
  local item = r and ItemName(r.o)
  if r and not item and not missing[r.o] then whole = false end
  if item then parts[#parts + 1] = key(ns, item) end
  for _, reagent in ipairs(C.Reagents(id)) do
    local n = ItemName(reagent[1])
    if n then parts[#parts + 1] = key(ns, n) elseif not missing[reagent[1]] then whole = false end
  end
  h = { name = parts[1], item = item and key(ns, item) or parts[1], all = table.concat(parts, "\n") }
  if whole then hay[id] = h end
  return h
end

local QUOTES = { { '^"(.*)"$' }, { "^\194\171%s*(.-)%s*\194\187$" }, { "^\226\128\156(.*)\226\128\157$" } }

-- The text's parts: its search key, and whether it is in quotes
function C.Query(text)
  text = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if text == "" then return nil end
  for _, q in ipairs(QUOTES) do
    local inner = text:match(q[1])
    if inner then return ns:SearchKey(inner), true end
  end
  return ns:SearchKey(text), false
end

function C.Match(id, name, text)
  if not C.Option("search") then
    return text == nil or text == "" or (type(name) == "string" and name:lower():find(tostring(text):lower(), 1, true) ~= nil)
  end
  local key, exact = C.Query(text)
  if not key then return true end
  if key == "" then return not exact end
  local h = Hay(id, name)
  if exact then return h.name == key or h.item == key end
  return h.all:find(key, 1, true) ~= nil
end

---------------------------------------------------------------------------
-- The filter: a recipe whose reagents are in reach (all of them, or some)
---------------------------------------------------------------------------
function C.FilterOn() return db ~= nil and db.filter.on == true end

function C.Shown(id)
  local f = db and db.filter
  if not (f and f.on) then return true end
  local list = C.Reagents(id)
  if #list == 0 then return true end
  for _, reagent in ipairs(list) do
    local have = C.Have(reagent[1], f.bank)
    if f.part then
      if have > 0 then return true end
    elseif have < reagent[2] then
      return false
    end
  end
  return not f.part
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local soon = {}
local function Soon(key, fn, delay)
  if soon[key] then return end
  soon[key] = true
  C_Timer.After(delay or 0.3, function() soon[key] = nil; fn() end)
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, arg, arg2)
  if not me and db and C.Identify then C.Identify() end
  if event == "PLAYER_ENTERING_WORLD" then
    if me then C.ScanBags() end
  elseif event == "BAG_UPDATE_DELAYED" then
    Soon("bags", function()
      C.ScanBags()
      if BankOpen() then C.ScanBank() end
      if C.Changed then C.Changed() end
    end)
  elseif event == "BANKFRAME_OPENED" or (event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" and BANKERS[arg]) then
    if not bankOpen then openedBy = event == "BANKFRAME_OPENED" and "the bank event" or "a banker" end
    bankOpen = true
    C.ScanBank()
    if C.Changed then C.Changed() end
  elseif event == "BANKFRAME_CLOSED" or (event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" and BANKERS[arg]) then
    if bankOpen then C.ScanBank() end
    bankOpen, openedBy = false, nil
    -- (the bank closed: what changed in it sent to the player's other characters online at once, not in half a minute)
    if C.SendNow then C.SendNow("h") end
    if C.BankSeen then C.BankSeen() end -- (the viewer: from the bank as it is to the bank as it was kept)
  elseif event == "PLAYERBANKSLOTS_CHANGED" or event == "BANK_TABS_CHANGED" then
    Soon("bank", C.ScanBank)
  elseif event == "MAIL_SHOW" then
    events:RegisterEvent("MAIL_INBOX_UPDATE")
    events:RegisterEvent("MAIL_SEND_SUCCESS")
    events:RegisterEvent("MAIL_FAILED")
    events:RegisterEvent("MAIL_CLOSED")
  elseif event == "MAIL_CLOSED" then
    for _, e in ipairs({ "MAIL_INBOX_UPDATE", "MAIL_SEND_SUCCESS", "MAIL_FAILED", "MAIL_CLOSED" }) do events:UnregisterEvent(e) end
    pending = nil
  elseif event == "MAIL_INBOX_UPDATE" then
    Soon("mail", C.ScanMail)
  elseif event == "MAIL_SEND_SUCCESS" then
    Sent()
  elseif event == "MAIL_FAILED" then
    pending = nil
  elseif event == "TRADE_SKILL_LIST_UPDATE" or event == "TRADE_SKILL_SHOW" then
    Soon("learn", C.LearnWindow, 1)
  elseif event == "GET_ITEM_INFO_RECEIVED" or event == "ITEM_DATA_LOAD_RESULT" then
    C.ItemAnswered(arg, arg2)
  end
end)

-- This character: its key and its entry. (Its whole name, at the login, may not be told yet: asked again as the world
-- is entered and as a bank or the bags are read; till then nothing of this character's is kept, and the bank window had
-- no name for it: "?'s Bank". WoW Forever names no realm now: "First Surname-", Identity.lua; refused for that, the
-- bank of none was ever kept.)
local function Identify()
  if me then return true end
  local r = Id.Realm()
  local key = Id.Me() -- (its whole name: "First Surname-Realm", "First Surname-" on WoW Forever)
  if not key then return false end
  realm = r
  me = key
  mine = db.chars[me]
  if not mine then
    mine = { bags = {}, bank = {}, mail = {}, at = 0 }
    db.chars[me] = mine
  end
  mine.remote = nil
  mine.class = select(2, UnitClass("player"))
  C.me = me
  return true
end
C.Identify = Identify

local function Start()
  ClaraCraftDB = Clean(ClaraCraftDB)
  db = ClaraCraftDB
  C.db = db
  realm = Id.Realm()
  Rekey()
  Identify()
  for uid, s in pairs(db.sends) do
    if time() - s.at > MAIL_KEEP then db.sends[uid] = nil end
  end
  C.ScanBags()
  for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED", "MAIL_SHOW",
    "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE", "BANK_TABS_CHANGED",
    "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "GET_ITEM_INFO_RECEIVED", "ITEM_DATA_LOAD_RESULT" }) do
    pcall(events.RegisterEvent, events, e)
  end
end

local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN")
login:SetScript("OnEvent", function(self)
  self:UnregisterEvent("PLAYER_LOGIN")
  Start()
end)
if SendMail then hooksecurefunc("SendMail", OnSend) end
