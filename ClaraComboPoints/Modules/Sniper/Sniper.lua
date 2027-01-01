local C_Timer = ClaraTimerProxy or C_Timer; local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - a sniper for the auction house: a tab beside Auctionator's (Buy, Sell, Cancel...), in its
-- tab strip at the bottom of the auction house, laid out as Auctionator's Shopping tab is. At its top, a search box (an
-- item's name; shift-click an item to put it there) with Auctionator's own Search Options (its dialog: exact name, item
-- class, level, item level, price, crafted level, rarity): what the sniper looks for; empty, the whole auction house. On
-- the left, the recent searches and the favourites (a click: that search). Started (its button above the results), it
-- looks again and again (the game's own browse, every item's lowest price, page after page; a pause between two
-- passes) and lists at once the items whose lowest price is a given share under their usual price, the best first; a
-- search naming an item lists everything it finds, the deals first (and, with a highest price in its options, each new
-- one under it heard). Their usual price: the median (or the mean) of their days' lowest prices over 24 hours, 3, 7,
-- 15 or 30 days, 3, 6 or 12 months, or all time (History.lua), switched with one click; the share with a slider (0 to
-- 100 %) or typed in its box. A row clicked opens the item in the game's own buy view (each purchase: one click, as
-- the game wants). A full AH scan (its button, top right): the whole auction house at once, every item's price kept
-- and judged (once every 15 minutes). Needs Auctionator (its tab strip, its search terms and Search Options dialog; its
-- records feed the prices): none of its code is here, its tab strip is given a tab through what it offers other addons
-- (Auctionator.Tabs.Register). A price range (lowest and highest, in gold, silver and copper; empty: no limit): only
-- the items whose lowest price lies in it are listed.
local ADDON, ns = ...
local L = ns.L

local DEFAULTS = { window = 7, mode = "median", pct = 40, sound = true, minPrice = 0, maxPrice = 0, -- (prices in copper; 0: no limit)
  view = "recents" }
local PAUSE = 10        -- seconds between two passes
local ROWS, ROW_H = 12, 22
local LIST_ROWS, LIST_H = 15, 20
local RECENTS_MAX = 30  -- (as Auctionator keeps its own)
local WINDOW_KEYS = { [1] = "SNIPER_W_1", [3] = "SNIPER_W_3", [7] = "SNIPER_W_7", [15] = "SNIPER_W_15",
  [30] = "SNIPER_W_30", [91] = "SNIPER_W_91", [182] = "SNIPER_W_182", [365] = "SNIPER_W_365", [0] = "SNIPER_W_0" }

local function Get(key)
  local saved = ns.sv and ns.sv.sniper
  local v = saved and saved[key]
  if v == nil then return DEFAULTS[key] end
  return v
end
local function Set(key, v)
  if not ns.sv then return end
  local saved = ns.sv.sniper or {}
  if v == DEFAULTS[key] then saved[key] = nil else saved[key] = v end
  ns.sv.sniper = next(saved) and saved or nil
end
ns.SniperGet, ns.SniperSet = Get, Set

if not ns:QolRuns("sniper") then return end
local H = ns.PriceHistory

local Sn = { deals = {}, seen = {}, passes = 0, running = false, term = "" }
ns.Sniper = Sn

---------------------------------------------------------------------------
-- The auction house, through Auctionator's own calls when it has them (they wait for the game's throttle)
---------------------------------------------------------------------------
local function AH() local a = _G.Auctionator; return a and a.AH end
local WHOLE = { searchString = "", sorts = {}, filters = {}, itemClassFilters = {} }
local function SendBrowse(query)
  local ah = AH()
  if ah and ah.SendBrowseQuery then ah.SendBrowseQuery(query) else C_AuctionHouse.SendBrowseQuery(query) end
end
local function More()
  local ah = AH()
  if ah and ah.RequestMoreBrowseResults then ah.RequestMoreBrowseResults() else C_AuctionHouse.RequestMoreBrowseResults() end
end
local function Full()
  local ah = AH()
  if ah and ah.HasFullBrowseResults then return ah.HasFullBrowseResults() end
  return C_AuctionHouse.HasFullBrowseResults()
end

-- An item's Auctionator keys (the gear ones by item level first), as it reads its own records
local function Keys(result)
  local a = _G.Auctionator
  if a and a.Utilities and a.Utilities.DBKeyFromBrowseResult then
    local ok, keys = pcall(a.Utilities.DBKeyFromBrowseResult, result)
    if ok and type(keys) == "table" then return keys end
  end
  local k = result.itemKey or {}
  if (k.battlePetSpeciesID or 0) ~= 0 then return { "p:" .. k.battlePetSpeciesID } end
  return { tostring(k.itemID) }
end
local function Id(result)
  local k = result.itemKey or {}
  return (k.itemID or 0) .. ":" .. (k.itemLevel or 0) .. ":" .. (k.itemSuffix or 0) .. ":" .. (k.battlePetSpeciesID or 0)
end

-- An item's name (nil while the game has not sent it yet)
local function KeyName(k)
  if C_AuctionHouse.GetItemKeyInfo then
    local ok, info = pcall(C_AuctionHouse.GetItemKeyInfo, k)
    if ok and type(info) == "table" and type(info.itemName) == "string" then return info.itemName end
  end
  if C_Item and C_Item.GetItemInfo and k.itemID then
    local ok, name = pcall(C_Item.GetItemInfo, k.itemID)
    if ok and type(name) == "string" then return name end
  end
  return nil
end

---------------------------------------------------------------------------
-- The search: Auctionator's own search terms ("name;item class;item level min;max;level min;max;crafted level
-- min;max;price min;max;rarity;tier;expansion;quantity", the name in quotes for an exact one), read and written with its
-- own functions; empty: the whole auction house
---------------------------------------------------------------------------
local function Parse(term)
  local a = _G.Auctionator
  if a and a.Search and a.Search.SplitAdvancedSearch then
    local ok, p = pcall(a.Search.SplitAdvancedSearch, term)
    if ok and type(p) == "table" then return p end
  end
  local text = term:match("^([^;]*)") or ""
  return { searchString = (text:gsub('^"(.*)"$', "%1")), isExact = text:match('^".*"$') ~= nil, categoryKey = "" }
end
Sn.Parse = Parse

-- Anything asked by it? (a name, or one of its options)
local function Asks(p)
  if not p then return false end
  if (p.searchString or "") ~= "" or (p.categoryKey or "") ~= "" then return true end
  for _, k in ipairs({ "minLevel", "maxLevel", "minItemLevel", "maxItemLevel", "minCraftedLevel", "maxCraftedLevel",
    "minPrice", "maxPrice", "quality" }) do
    if p[k] ~= nil then return true end
  end
  return false
end

-- The search, as the search box shows it: its name (in quotes for an exact one)
local function Shown(term)
  local p = Parse(term or "")
  local s = p.searchString or ""
  if p.isExact and s ~= "" then return '"' .. s .. '"' end
  return s
end
Sn.Shown = Shown

-- The search, as Auctionator shows it in its lists ("name [lvl 10-20, price <= 1g]")
local function Pretty(term)
  local a = _G.Auctionator
  if a and a.Search and a.Search.PrettifySearchString then
    local ok, s = pcall(a.Search.PrettifySearchString, term)
    if ok and type(s) == "string" and s ~= "" then return s end
  end
  return Shown(term)
end
Sn.Pretty = Pretty

-- A search's tooltip, as Auctionator's lists have it (each option, faded when not set)
local function TermTooltip(owner, term)
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  local a = _G.Auctionator
  local shown = false
  if a and a.Shopping and a.Shopping.Tab and a.Shopping.Tab.ComposeSearchTermTooltip then
    shown = pcall(a.Shopping.Tab.ComposeSearchTermTooltip, term)
  end
  if not shown then GameTooltip:SetText(Pretty(term), 1, 1, 1) end
  GameTooltip:AddLine(L.SNIPER_LIST_TIP, 0.6, 0.8, 1, true)
  GameTooltip:Show()
end

-- The browse the passes send for it (as Auctionator's own Shopping search sends it)
local QUALITY_FILTERS = { [0] = "PoorQuality", [1] = "CommonQuality", [2] = "UncommonQuality", [3] = "RareQuality",
  [4] = "EpicQuality", [5] = "LegendaryQuality", [6] = "ArtifactQuality" }
local function Query()
  local p = Sn.parsed
  if not p then return WHOLE end
  local a = _G.Auctionator
  local classes = {}
  if (p.categoryKey or "") ~= "" and a and a.Search and a.Search.GetItemClassCategories then
    local ok, c = pcall(a.Search.GetItemClassCategories, p.categoryKey)
    if ok and type(c) == "table" then classes = c end
  end
  local filters = {}
  local name = p.quality and QUALITY_FILTERS[p.quality]
  local enum = Enum and Enum.AuctionHouseFilter
  if name and enum and enum[name] then filters[1] = enum[name] end
  local sorts = (p.searchString or "") ~= "" and a and a.Constants and a.Constants.ShoppingSorts or {}
  return { searchString = p.searchString or "", minLevel = p.minLevel, maxLevel = p.maxLevel, filters = filters,
    itemClassFilters = classes, sorts = sorts }
end
Sn.Query = Query

-- What the game's browse does not check, checked as Auctionator checks it: the item level (gear only), the price,
-- the exact name, the crafted level (gems, enchantments and consumables)
local function Match(result)
  local p = Sn.parsed
  if not p then return true end
  local k = result.itemKey or {}
  local ilvl = tonumber(k.itemLevel)
  if ilvl and ilvl ~= 0 then
    if p.minItemLevel and ilvl < p.minItemLevel then return false end
    if p.maxItemLevel and ilvl > p.maxItemLevel then return false end
  end
  local price = result.minPrice or 0
  if p.minPrice and price < p.minPrice then return false end
  if p.maxPrice and price > p.maxPrice then return false end
  if p.isExact and (p.searchString or "") ~= "" then
    local name = KeyName(k)
    if not name or name:lower() ~= p.searchString:lower() then return false end
  end
  if p.minCraftedLevel or p.maxCraftedLevel then
    local class = C_Item and C_Item.GetItemInfo and select(13, pcall(C_Item.GetItemInfo, k.itemID)) -- (its class: the 12th, after pcall's own)
    local E = Enum and Enum.ItemClass
    if not (E and class and (class == E.Gem or class == E.ItemEnhancement or class == E.Consumable)) then return false end
    local level = C_AuctionHouse.GetExtraBrowseInfo and tonumber(C_AuctionHouse.GetExtraBrowseInfo(k))
    if not level then return false end
    if p.minCraftedLevel and level < p.minCraftedLevel then return false end
    if p.maxCraftedLevel and level > p.maxCraftedLevel then return false end
  end
  return true
end
Sn.Match = Match

-- Does it name an item? (then everything it finds is listed, not only the deals)
function Sn.Named() return Sn.parsed ~= nil and (Sn.parsed.searchString or "") ~= "" end

-- How many prices a usual price needs to be trusted: two in the last 24 hours, else three days
local function Needed(window) return window == 1 and 2 or 3 end
Sn.Needed = Needed

-- A result's deal: how far under its usual price (%), that price, how many prices it rests on
function Sn.Judge(result)
  local realm = H.Realm()
  if not (realm and result and result.minPrice and result.minPrice > 0) then return nil end
  local window, mode = Get("window"), Get("mode")
  for _, key in ipairs(Keys(result)) do
    local ref, n = H.Reference(realm .. "/" .. key, window, mode)
    if ref and ref > 0 and n >= Needed(window) then
      return (ref - result.minPrice) / ref * 100, ref, n
    end
  end
  return nil
end

local function Sound()
  if Get("sound") and PlaySound and SOUNDKIT then PlaySound(SOUNDKIT.AUCTION_WINDOW_OPEN or SOUNDKIT.MAP_PING or 0) end
end

-- Its lowest price in the range asked (0: no limit on that side)?
function Sn.InRange(price)
  local lo, hi = Get("minPrice") or 0, Get("maxPrice") or 0
  if lo > 0 and price < lo then return false end
  if hi > 0 and price > hi then return false end
  return true
end

-- One result looked at: listed (a deal, or anything a search naming an item finds) or dropped; a new one heard (a new
-- deal; with a highest price in the search's options, anything new under it)
local function Look(result, quiet)
  if not result or (result.totalQuantity or 0) <= 0 then return false end
  local id = Id(result)
  Sn.seen[id] = result
  if (result.minPrice and not Sn.InRange(result.minPrice)) or not Match(result) then
    Sn.deals[id] = nil
    return false
  end
  local off, ref, n = Sn.Judge(result)
  local deal = off ~= nil and off >= Get("pct")
  local named = Sn.Named()
  if deal or named then
    local old = Sn.deals[id]
    local new = not old or old.price ~= result.minPrice or (deal and not old.deal)
    Sn.deals[id] = { result = result, price = result.minPrice, ref = ref, off = off, n = n, deal = deal,
      qty = result.totalQuantity, at = old and not new and old.at or time() }
    local wanted = deal or (named and Sn.parsed.maxPrice ~= nil)
    return new and wanted and not quiet
  end
  Sn.deals[id] = nil
  return false
end

-- Every item seen again, as the window, the median/mean or the share changed (no search: at once)
function Sn.Rejudge()
  for _, result in pairs(Sn.seen) do Look(result, true) end
  if Sn.Refresh then Sn.Refresh() end
end

-- The deals first (the furthest under first), then the rest a search finds (the furthest under, then the cheapest)
function Sn.Sorted()
  local list = {}
  for _, d in pairs(Sn.deals) do list[#list + 1] = d end
  table.sort(list, function(a, b)
    if a.deal ~= b.deal then return a.deal end
    local ao, bo = a.off or -math.huge, b.off or -math.huge
    if math.abs(ao - bo) > 0.001 then return ao > bo end
    return a.price < b.price
  end)
  return list
end

function Sn.CountDeals()
  local n = 0
  for _, d in pairs(Sn.deals) do if d.deal then n = n + 1 end end
  return n
end

---------------------------------------------------------------------------
-- The passes
---------------------------------------------------------------------------
local function Take(results)
  local heard = false
  local mark = Sn.passSeen
  for _, r in ipairs(results or {}) do
    if Look(r) then heard = true end
    if mark and r then mark[Id(r)] = true end
  end
  if heard then Sound() end
  if Sn.Refresh then Sn.Refresh() end
end

local function Visible() return Sn.frame ~= nil and Sn.frame:IsVisible() end

local function Pass()
  if not ((Sn.running or Sn.once) and Visible()) or Sn.waiting then return end
  Sn.waiting = true
  Sn.pageCount = 0
  Sn.passSeen = {}
  SendBrowse(Query())
  if Sn.Refresh then Sn.Refresh() end
end
Sn.Pass = Pass

-- The next pass after the pause (one waiting at a time: a search run or a start meanwhile lets it go)
local function Next()
  Sn.gen = (Sn.gen or 0) + 1
  local gen = Sn.gen
  C_Timer.After(PAUSE, function() if Sn.gen == gen then Pass() end end)
end

-- What a whole pass did not find any more (sold, or gone): out of the list
local function Prune()
  local mark = Sn.passSeen
  Sn.passSeen = nil
  if not mark or (Sn.parsed == nil and next(mark) == nil) then return end -- (the whole auction house, nothing back: kept)
  for id in pairs(Sn.seen) do
    if not mark[id] then Sn.seen[id], Sn.deals[id] = nil, nil end
  end
end

local function Step()
  if not Full() then
    Sn.pageCount = (Sn.pageCount or 0) + 1
    More()
    return
  end
  Sn.waiting, Sn.once = false, false
  Prune()
  Sn.passes = Sn.passes + 1
  Sn.lastPass = time()
  if Sn.Refresh then Sn.Refresh() end
  if Sn.running then Next() end
end

function Sn.Start()
  Sn.running = true
  Sn.gen = (Sn.gen or 0) + 1
  Pass()
  if Sn.Refresh then Sn.Refresh() end
end
function Sn.Stop()
  Sn.running = false
  if Sn.Refresh then Sn.Refresh() end
end

-- Another search: its own list (the last one's let go), its passes from now on
function Sn.SetTerm(term)
  term = type(term) == "string" and term or ""
  local p = term ~= "" and Parse(term) or nil
  if not Asks(p) then term, p = "", nil end
  if term == Sn.term then return false end
  Sn.term, Sn.parsed = term, p
  wipe(Sn.deals)
  wipe(Sn.seen)
  Sn.passes = 0
  return true
end

-- The recent searches (the last first, 30 kept) and the favourites, kept for the whole account
local function Recents()
  if not ns.sv then return {} end
  if type(ns.sv.sniperRecents) ~= "table" then ns.sv.sniperRecents = {} end
  return ns.sv.sniperRecents
end
local function Favourites()
  if not ns.sv then return {} end
  if type(ns.sv.sniperFavourites) ~= "table" then ns.sv.sniperFavourites = {} end
  return ns.sv.sniperFavourites
end
Sn.Recents, Sn.Favourites = Recents, Favourites
local function Drop(list, term)
  for i = #list, 1, -1 do if list[i] == term then table.remove(list, i) end end
end
function Sn.Remember(term)
  if not term or term == "" then return end
  local list = Recents()
  Drop(list, term)
  table.insert(list, 1, term)
  while #list > RECENTS_MAX do table.remove(list) end
  if Sn.RefreshLists then Sn.RefreshLists() end
end
function Sn.Forget(term)
  Drop(Recents(), term)
  if Sn.RefreshLists then Sn.RefreshLists() end
end
function Sn.IsFavourite(term)
  for _, t in ipairs(Favourites()) do if t == term then return true end end
  return false
end
function Sn.AddFavourite(term)
  if not term or term == "" or Sn.IsFavourite(term) then return end
  local list = Favourites()
  list[#list + 1] = term
  if Sn.RefreshLists then Sn.RefreshLists() end
end
function Sn.RemoveFavourite(term)
  Drop(Favourites(), term)
  if Sn.RefreshLists then Sn.RefreshLists() end
end

-- A search run: its list, a pass now (and on, when the sniper is started); kept among the recent ones when typed
function Sn.Search(term, remember)
  Sn.SetTerm(term)
  if Sn.frame then Sn.frame.offset = 0 end -- (its results from their top)
  if remember then Sn.Remember(Sn.term) end
  Sn.waiting = false -- (a browse under way gives way to this one, and the pass waiting after the pause)
  Sn.gen = (Sn.gen or 0) + 1
  Sn.once = not Sn.running
  Pass()
  if Sn.Refresh then Sn.Refresh() end
end

-- An item's name or crafted level come from the game a moment later: a search needing them (exact, crafted level)
-- judged again then (once, a moment after the last one)
local function InfoCame()
  local p = Sn.parsed
  if not (p and (p.isExact or p.minCraftedLevel or p.maxCraftedLevel)) or Sn.rejudgeSoon then return end
  Sn.rejudgeSoon = true
  C_Timer.After(0.3, function() Sn.rejudgeSoon = nil; Sn.Rejudge() end)
end

local events = CreateFrame("Frame")
for _, e in ipairs({ "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", "AUCTION_HOUSE_BROWSE_RESULTS_ADDED", "AUCTION_HOUSE_CLOSED",
  "ITEM_KEY_ITEM_INFO_RECEIVED", "EXTRA_BROWSE_INFO_RECEIVED", "GET_ITEM_INFO_RECEIVED" }) do
  pcall(events.RegisterEvent, events, e)
end
events:SetScript("OnEvent", function(_, event, added)
  if event == "AUCTION_HOUSE_CLOSED" then
    Sn.running, Sn.waiting, Sn.once = false, false, false
    return
  end
  if event == "ITEM_KEY_ITEM_INFO_RECEIVED" or event == "EXTRA_BROWSE_INFO_RECEIVED" or event == "GET_ITEM_INFO_RECEIVED" then
    return InfoCame()
  end
  if not Sn.waiting then return end -- (another search: not ours)
  if event == "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" then
    Take(C_AuctionHouse.GetBrowseResults())
  else
    Take(added)
  end
  Step()
end)

---------------------------------------------------------------------------
-- The full AH scan: the whole auction house at once (the game's ReplicateItems, as Auctionator's own full scan does;
-- the game allows it once every 15 minutes). Each item's lowest price (a unit's, buyouts only; battle pets left out: one
-- cage item for all of them) goes into the prices' history (today), among the prices shared with the other accounts
-- and into Auctionator's records (as its own scans' prices do), and each item is judged as the passes judge it (with a
-- search in the box: its items judged again with the new prices). Read a few hundred auctions a frame: the game is
-- never held.
---------------------------------------------------------------------------
local FULL_EVERY = 15 * 60 -- (the game's own limit)
local FULL_WAIT = 90       -- seconds without the list: none came (the limit not over yet)
local FULL_BATCH = 500     -- auctions read, or items kept, a frame
local PET_CAGE = 82800

-- Seconds before the game allows a full scan again (the last one asked, for the whole account)
function Sn.FullLeft()
  local at = ns.sv and tonumber(ns.sv.sniperFullAt)
  if not at then return 0 end
  return math.max(0, FULL_EVERY - (time() - at))
end

local fullEvents = CreateFrame("Frame")
local function FullEnd(note)
  fullEvents:UnregisterAllEvents()
  Sn.full = nil
  if note and DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(note, 1, 0.82, 0) end
  if Sn.Refresh then Sn.Refresh() end
end

local function Later(job, fn) C_Timer.After(0, function() if Sn.full == job then fn(job) end end) end

-- Its items kept, a batch a frame: their price in the history, each judged
local function FullKeep(job)
  local realm = H.Realm()
  local last = math.min(#job.items, job.kept + FULL_BATCH)
  local whole = Sn.parsed == nil
  for i = job.kept + 1, last do
    local itemID = job.items[i]
    local price = job.low[itemID]
    if realm then H.Add(realm .. "/" .. itemID, price) end
    -- (and as Auctionator's own scans are: kept among the prices shared with the other accounts, and in Auctionator's
    -- records, its tooltips' price; Prices.lua)
    local Pr = ns.Prices
    if Pr and Pr.Record then
      Pr.Record(tostring(itemID), price, job.qty[itemID], realm)
      if Pr.WriteAuctionator and Pr.Day then
        Pr.WriteAuctionator(tostring(itemID), { m = price, d = Pr.Day(), a = job.qty[itemID] }, true)
      end
    end
    if whole then
      local result = { itemKey = { itemID = itemID, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0 },
        minPrice = price, totalQuantity = job.qty[itemID] }
      if Look(result) then job.heard = true end
    end
  end
  job.kept = last
  if job.kept < #job.items then
    if Sn.Refresh then Sn.Refresh() end
    return Later(job, FullKeep)
  end
  if not whole then Sn.Rejudge() end -- (the search's own items, with the new prices)
  if job.heard then Sound() end
  FullEnd(L.SNIPER_FULL_DONE:format(job.total, #job.items, Sn.CountDeals()))
end

-- Its auctions read, a batch a frame: each item's lowest unit price, and how many
local function FullRead(job)
  local AHAPI = C_AuctionHouse
  local total = tonumber(AHAPI.GetNumReplicateItems()) or 0
  job.total = total
  local last = math.min(total - 1, job.next + FULL_BATCH - 1)
  for i = job.next, last do
    local ok, _name, _texture, count, _quality, _usable, _level, _levelType, _minBid, _minIncrement, buyout,
      _bid, _highBidder, _bidder, _owner, _ownerFull, _status, itemID = pcall(AHAPI.GetReplicateItemInfo, i)
    if ok and type(itemID) == "number" and itemID ~= PET_CAGE and type(count) == "number" and count > 0
      and type(buyout) == "number" and buyout > 0 then
      local unit = math.floor(buyout / count)
      local low = job.low[itemID]
      if not low then job.items[#job.items + 1] = itemID end
      job.low[itemID] = low and math.min(low, unit) or unit
      job.qty[itemID] = (job.qty[itemID] or 0) + count
    end
  end
  job.next = last + 1
  if Sn.Refresh then Sn.Refresh() end
  if job.next < total then return Later(job, FullRead) end
  job.reading = false
  Later(job, FullKeep)
end

fullEvents:SetScript("OnEvent", function(_, event)
  local job = Sn.full
  if not job then return end
  if event == "AUCTION_HOUSE_CLOSED" then FullEnd() return end
  if job.started then return end -- (the list came: read once)
  job.started, job.reading = true, true
  FullRead(job)
end)

function Sn.FullScan()
  local AHAPI = C_AuctionHouse
  if Sn.full or not (AHAPI and AHAPI.ReplicateItems and AHAPI.GetNumReplicateItems and AHAPI.GetReplicateItemInfo) then return end
  if Sn.FullLeft() > 0 then return end
  local job = { next = 0, total = 0, kept = 0, items = {}, low = {}, qty = {} }
  Sn.full = job
  if ns.sv then ns.sv.sniperFullAt = time() end
  fullEvents:RegisterEvent("REPLICATE_ITEM_LIST_UPDATE")
  fullEvents:RegisterEvent("AUCTION_HOUSE_CLOSED")
  AHAPI.ReplicateItems()
  C_Timer.After(FULL_WAIT, function()
    if Sn.full == job and not job.started then FullEnd(L.SNIPER_FULL_REFUSED) end
  end)
  if Sn.Refresh then Sn.Refresh() end
end

---------------------------------------------------------------------------
-- The tab, as Auctionator's Shopping tab is laid out: the search at the top (the full AH scan at its right), the
-- usual price, the share and the price range under it; on the left, the recent searches and the favourites; on the
-- right, Start sniping and where it stands, then the results
---------------------------------------------------------------------------
local LEFT_X, LEFT_W = 8, 210
local ROW_Y = { -75, -102, -129 } -- (the middles of the rows under the search: the window, the share, the prices)
local RIGHT_X = LEFT_X + LEFT_W + 14

-- Auctionator's own words where it has them (its Shopping tab's), else Clara's
local function Word(auctionator, clara)
  local v = _G["AUCTIONATOR_L_" .. auctionator]
  if type(v) == "string" and v ~= "" then return v end
  return L[clara]
end

local function Money(c)
  if GetMoneyString then return GetMoneyString(c, true) end
  return tostring(c)
end

local function ItemText(result)
  local k = result.itemKey or {}
  local name, quality, icon
  if C_AuctionHouse.GetItemKeyInfo then
    local info = C_AuctionHouse.GetItemKeyInfo(k)
    if type(info) == "table" then name, quality, icon = info.itemName, info.quality, info.iconFileID end
  end
  if not name and C_Item and C_Item.GetItemInfo then
    local n, _, q, _, _, _, _, _, _, tex = C_Item.GetItemInfo(k.itemID)
    name, quality, icon = n, q, tex
  end
  name = name or ("item:" .. tostring(k.itemID))
  local color = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
  if color and color.hex then name = color.hex .. name .. "|r" end
  return name, icon
end

local COLUMNS = { -- key, x (from the row's left), width, justify (the scroll bar on their right, in the dark frame)
  { "name", 26, 170, "LEFT" }, { "price", 200, 100, "RIGHT" }, { "ref", 304, 100, "RIGHT" },
  { "off", 408, 50, "RIGHT" }, { "qty", 462, 32, "RIGHT" }, { "n", 498, 34, "RIGHT" },
}

local function Tip(self)
  if not self.tip then return end
  GameTooltip:SetOwner(self, "ANCHOR_TOP")
  if self.tipTitle then GameTooltip:SetText(self.tipTitle, 1, 1, 1); GameTooltip:AddLine(self.tip, nil, nil, nil, true)
  else GameTooltip:SetText(self.tip, 1, 1, 1, 1, true) end
  GameTooltip:Show()
end

-- The dark frame Auctionator's Shopping tab puts its results and lists in (its AuctionatorInsetTemplate: the auction
-- house's own background and inset border), else the game's inset, else a plain dark one; under what is put on it
local function Inset(f)
  local ok, inset = pcall(CreateFrame, "Frame", nil, f, "AuctionatorInsetTemplate")
  if not (ok and inset) then ok, inset = pcall(CreateFrame, "Frame", nil, f, "InsetFrameTemplate") end
  if not (ok and inset) then
    inset = CreateFrame("Frame", nil, f, BackdropTemplateMixin and "BackdropTemplate" or nil)
    if inset.SetBackdrop then
      inset:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
      inset:SetBackdropColor(0, 0, 0, 0.6)
      inset:SetBackdropBorderColor(0.5, 0.5, 0.5, 0.8)
    end
  end
  inset:SetFrameLevel(f:GetFrameLevel())
  return inset
end

-- A button as wide as its text
local function Fit(b, min, pad)
  local fs = b.GetFontString and b:GetFontString()
  local w = fs and fs.GetStringWidth and fs:GetStringWidth() or 0
  b:SetWidth(math.max(min or 0, math.floor(w + (pad or 26))))
end

-- A scroll bar of the game's own look (its arrows, its knob, as its lists have) beside rows: Set(offset, most) shows
-- where they stand (most 0: nothing more to see, no knob, its arrows off); its knob dragged, an arrow clicked, the wheel
-- over it: onScroll(offset)
local STEP = 3 -- (rows an arrow or a turn of the wheel moves)
local function Scroller(parent, onScroll)
  local bar = CreateFrame("Slider", nil, parent)
  bar:SetWidth(16)
  bar:SetOrientation("VERTICAL")
  bar:SetThumbTexture("Interface\\Buttons\\UI-ScrollBar-Knob")
  local knob = bar:GetThumbTexture()
  if knob then knob:SetSize(18, 24); knob:SetTexCoord(0.20, 0.80, 0.125, 0.875) end
  local track = bar:CreateTexture(nil, "BACKGROUND")
  track:SetAllPoints()
  track:SetColorTexture(0, 0, 0, 0.35)
  bar:SetMinMaxValues(0, 0)
  bar:SetValueStep(1)
  if bar.SetObeyStepOnDrag then bar:SetObeyStepOnDrag(true) end
  bar:SetValue(0)
  local function Move(by) bar:SetValue(math.floor(bar:GetValue() + 0.5) + by) end
  local function Arrow(dir, by)
    local b = CreateFrame("Button", nil, bar)
    b:SetSize(18, 16)
    local file = "Interface\\Buttons\\UI-ScrollBar-Scroll" .. dir .. "Button-"
    b:SetNormalTexture(file .. "Up")
    b:SetPushedTexture(file .. "Down")
    b:SetDisabledTexture(file .. "Disabled")
    b:SetHighlightTexture(file .. "Highlight", "ADD")
    for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture" }) do
      local t = b[get] and b[get](b)
      if type(t) == "table" and t.SetTexCoord then t:SetTexCoord(0.20, 0.80, 0.25, 0.75) end
    end
    b:SetScript("OnClick", function()
      Move(by)
      if SOUNDKIT and PlaySound then PlaySound(SOUNDKIT.U_CHAT_SCROLL_BUTTON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) end
    end)
    return b
  end
  local up, down = Arrow("Up", -STEP), Arrow("Down", STEP)
  up:SetPoint("BOTTOM", bar, "TOP", 0, 0)
  down:SetPoint("TOP", bar, "BOTTOM", 0, 0)
  bar.Up, bar.Down = up, down
  bar:SetScript("OnValueChanged", function(self, v)
    if self.silent then return end
    onScroll(math.floor(v + 0.5))
  end)
  bar:EnableMouseWheel(true)
  bar:SetScript("OnMouseWheel", function(_, delta) Move(-delta * STEP) end)
  function bar:Set(offset, most)
    most, offset = math.max(0, most or 0), math.max(0, offset or 0)
    self.silent = true
    self:SetMinMaxValues(0, most)
    self:SetValue(math.min(offset, most))
    self.silent = nil
    local thumb = self:GetThumbTexture()
    if thumb then if most > 0 then thumb:Show() else thumb:Hide() end end
    if offset > 0 then up:Enable() else up:Disable() end
    if offset < most then down:Enable() else down:Disable() end
  end
  bar:Set(0, 0)
  return bar
end

local function BuildSearch(f)
  -- the search box (an item's name; shift-click an item: its name, as an exact search), its clear button
  -- (clear of the auction house's portrait, at the top left: where Auctionator's Shopping tab puts its own)
  local label = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  label:SetPoint("TOPLEFT", f, "TOPLEFT", 80, -38)
  label:SetText(Word("SEARCH_TERM_COLON", "SNIPER_SEARCH_TERM"))
  f.SearchLabel = label
  local box = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
  box:SetSize(180, 20)
  box:SetPoint("LEFT", label, "RIGHT", 10, 0)
  box:SetAutoFocus(false)
  box:SetMaxLetters(100)
  f.SearchBox = box
  local clear = CreateFrame("Button", nil, f)
  clear:SetSize(16, 16)
  clear:SetPoint("LEFT", box, "RIGHT", 3, 0)
  clear:SetNormalTexture("Interface\\FriendsFrame\\ClearBroadcastIcon")
  clear:SetHighlightTexture("Interface\\FriendsFrame\\ClearBroadcastIcon", "ADD")
  clear.tip = L.SNIPER_CLEAR
  clear:SetScript("OnEnter", Tip)
  clear:SetScript("OnLeave", GameTooltip_Hide)
  clear:SetScript("OnClick", function() box:SetText(""); f.boxTerm = nil; box:ClearFocus() end)
  f.Clear = clear

  -- what the box stands for: the search put there (its options kept), or what was typed
  function f.CurrentTerm()
    local text = box:GetText() or ""
    if f.boxTerm and text == Shown(f.boxTerm) then return f.boxTerm end
    return text
  end
  function f.ShowTerm(term)
    f.boxTerm = term ~= "" and term or nil
    box.prev = nil
    box:SetText(Shown(term))
    if box.SetCursorPosition then box:SetCursorPosition(0) end
  end

  local search = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  search:SetSize(80, 22)
  search:SetPoint("LEFT", clear, "RIGHT", 5, 0)
  search:SetText(Word("SEARCH", "SNIPER_SEARCH"))
  Fit(search, 70)
  search.tip = L.SNIPER_SEARCH_TIP
  search:SetScript("OnEnter", Tip)
  search:SetScript("OnLeave", GameTooltip_Hide)
  search:SetScript("OnClick", function() box:ClearFocus(); Sn.Search(f.CurrentTerm(), true) end)
  f.Search = search
  box:SetScript("OnEnterPressed", function(self) self:ClearFocus(); Sn.Search(f.CurrentTerm(), true) end)
  box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  -- (completed from the recent searches and the favourites, as Auctionator's own box is)
  box:SetScript("OnTextChanged", function(self, typed)
    if not typed or (self.IsInIMECompositionMode and self:IsInIMECompositionMode()) then return end
    local now = (self:GetText() or ""):lower()
    local grew = now ~= "" and not (self.prev and #self.prev >= #now)
    self.prev = now
    if not grew then return end
    for _, list in ipairs({ Recents(), Favourites() }) do
      for _, term in ipairs(list) do
        local shown = Shown(term)
        if shown:lower():sub(1, #now) == now and #shown > #now then
          self:SetText(shown)
          f.boxTerm = term
          if self.SetCursorPosition then self:SetCursorPosition(#now) end
          if self.HighlightText then self:HighlightText(#now, #shown) end
          return
        end
      end
    end
  end)

  -- Auctionator's own Search Options (its dialog, as its Shopping tab opens it)
  local more = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  more:SetSize(110, 22)
  more:SetPoint("LEFT", search, "RIGHT", 5, 0)
  more:SetText(Word("SEARCH_OPTIONS", "SNIPER_OPTIONS"))
  Fit(more, 70)
  if more.SetMotionScriptsWhileDisabled then more:SetMotionScriptsWhileDisabled(true) end
  more.tip = L.SNIPER_OPTIONS_TIP
  more:SetScript("OnEnter", Tip)
  more:SetScript("OnLeave", GameTooltip_Hide)
  more:SetScript("OnClick", function()
    local d = Sn.OptionsDialog()
    if not d then return end
    d:Init(Word("LIST_EXTENDED_SEARCH_HEADER", "SNIPER_OPTIONS_TITLE"), Word("SEARCH", "SNIPER_SEARCH"))
    d:SetOnFinishedClicked(function(term)
      f.ShowTerm(term)
      Sn.Search(term, true)
    end)
    d:Show()
    d:SetItemString(f.CurrentTerm())
  end)
  f.More = more
  if not _G.AuctionatorShoppingItemMixin then more:Disable() end

  -- the star: this search among the favourites (or out of them)
  local star = CreateFrame("Button", nil, f)
  star:SetSize(22, 22)
  star:SetPoint("LEFT", more, "RIGHT", 6, 0)
  star.icon = star:CreateTexture(nil, "ARTWORK")
  star.icon:SetAllPoints()
  star:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
  star:SetScript("OnClick", function()
    local term = f.CurrentTerm()
    if term == "" then return end
    if Sn.IsFavourite(term) then Sn.RemoveFavourite(term) else Sn.AddFavourite(term) end
    Sn.RefreshStar()
  end)
  star:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(Sn.IsFavourite(f.CurrentTerm()) and L.SNIPER_FAV_REMOVE or L.SNIPER_FAV_ADD, 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  star:SetScript("OnLeave", GameTooltip_Hide)
  f.Star = star
  box:HookScript("OnTextChanged", function() Sn.RefreshStar() end)
  return { search, more }
end

-- Auctionator's Search Options dialog (made once, from its own template; none: the button stays off)
function Sn.OptionsDialog()
  local f = Sn.frame
  if not f then return nil end
  if f.options == nil then
    local ok, d = pcall(CreateFrame, "Frame", "ClaraSniperSearchOptionsFrame", f, "AuctionatorShoppingItemTemplate")
    if ok and d and d.Init and d.SetItemString and d.SetOnFinishedClicked then
      d:ClearAllPoints()
      d:SetPoint("CENTER", f, "CENTER")
      f.options = d
    else
      f.options = false
      f.More:Disable()
    end
  end
  return f.options or nil
end

function Sn.RefreshStar()
  local f = Sn.frame
  if not (f and f.Star) then return end
  local term = f.CurrentTerm()
  local on = term ~= "" and Sn.IsFavourite(term)
  if f.Star.icon.SetAtlas then f.Star.icon:SetAtlas(on and "auctionhouse-icon-favorite" or "auctionhouse-icon-favorite-off") end
  f.Star:SetAlpha(term == "" and 0.4 or 1)
  f.Star.on = on
end

-- The recent searches and the favourites, on the left: two tabs, a list under them
local function BuildLists(f)
  local tabs = {}
  local function Tab(key, view, prev)
    local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    b:SetSize(100, 22)
    -- (the small font: both side by side within the lists' width, clear of Start sniping on their right)
    b:SetNormalFontObject("GameFontNormalSmall")
    b:SetHighlightFontObject("GameFontHighlightSmall")
    b:SetDisabledFontObject("GameFontDisableSmall")
    b:SetText(key)
    Fit(b, 70, 18)
    if prev then b:SetPoint("LEFT", prev, "RIGHT", 2, 0) else b:SetPoint("TOPLEFT", f, "TOPLEFT", LEFT_X, -148) end
    b.view = view
    b:SetScript("OnClick", function() Set("view", view); f.listOffset = 0; Sn.RefreshLists() end)
    tabs[#tabs + 1] = b
    return b
  end
  local recents = Tab(Word("RECENT_SEARCHES", "SNIPER_RECENTS"), "recents")
  Tab(L.SNIPER_FAVOURITES, "favourites", recents)
  f.ListTabs = tabs

  local inset = Inset(f)
  inset:SetPoint("TOPLEFT", f, "TOPLEFT", LEFT_X, -172)
  inset:SetSize(LEFT_W, LIST_ROWS * LIST_H + 8)
  f.ListInset = inset
  f.listOffset = 0

  local function Option(row, x, tip, onClick)
    local o = CreateFrame("Button", nil, row)
    o:SetSize(18, 18)
    o:SetPoint("RIGHT", row, "RIGHT", x, 0)
    o.icon = o:CreateTexture(nil, "ARTWORK")
    o.icon:SetAllPoints()
    o.tip = tip
    o:SetScript("OnEnter", function(self) self.icon:SetAlpha(0.5); Tip(self) end)
    o:SetScript("OnLeave", function(self) self.icon:SetAlpha(1); GameTooltip:Hide() end)
    o:SetScript("OnClick", function(self) onClick(self:GetParent().term) end)
    return o
  end
  f.listRows = {}
  for i = 1, LIST_ROWS do
    local row = CreateFrame("Button", nil, inset)
    row:SetSize(LEFT_W - 30, LIST_H)
    row:SetPoint("TOPLEFT", inset, "TOPLEFT", 4, -4 - (i - 1) * LIST_H)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.selected = row:CreateTexture(nil, "BACKGROUND")
    row.selected:SetAllPoints()
    row.selected:SetColorTexture(0.3, 0.6, 1, 0.25)
    row.selected:Hide()
    row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.text:SetPoint("LEFT", row, "LEFT", 6, 0)
    row.text:SetPoint("RIGHT", row, "RIGHT", -44, 0)
    row.text:SetJustifyH("LEFT")
    row.text:SetWordWrap(false)
    -- (its options at its right: delete; on a recent one, the star too)
    row.delete = Option(row, -2, Word("DELETE", "SNIPER_DELETE"), function(term)
      if Get("view") == "favourites" then Sn.RemoveFavourite(term) else Sn.Forget(term) end
      Sn.RefreshStar()
    end)
    row.delete.icon:SetTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
    row.star = Option(row, -22, L.SNIPER_FAV_ADD, function(term)
      if Sn.IsFavourite(term) then Sn.RemoveFavourite(term) else Sn.AddFavourite(term) end
      Sn.RefreshStar()
    end)
    row:SetScript("OnClick", function(self)
      if not self.term then return end
      f.ShowTerm(self.term)
      Sn.Search(self.term, false)
    end)
    row:SetScript("OnEnter", function(self) if self.term then TermTooltip(self, self.term) end end)
    row:SetScript("OnLeave", GameTooltip_Hide)
    row:Hide()
    f.listRows[i] = row
  end
  f.listEmpty = inset:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  f.listEmpty:SetPoint("TOPLEFT", inset, "TOPLEFT", 10, -12)
  f.listEmpty:SetPoint("TOPRIGHT", inset, "TOPRIGHT", -10, -12)
  f.listEmpty:SetJustifyH("LEFT")
  f.listEmpty:SetWordWrap(true)
  inset:EnableMouseWheel(true)
  inset:SetScript("OnMouseWheel", function(_, delta)
    local count = #(Get("view") == "favourites" and Favourites() or Recents())
    f.listOffset = math.max(0, math.min(math.max(0, count - LIST_ROWS), f.listOffset - delta * STEP))
    Sn.RefreshLists()
  end)
  -- (its scroll bar, on the rows' right in the dark frame)
  local bar = Scroller(f, function(v) f.listOffset = v; Sn.RefreshLists() end)
  bar:SetPoint("TOPRIGHT", inset, "TOPRIGHT", -5, -20)
  bar:SetPoint("BOTTOMRIGHT", inset, "BOTTOMRIGHT", -5, 20)
  bar:SetFrameLevel(inset:GetFrameLevel() + 3)
  f.ListBar = bar
  return tabs
end

function Sn.RefreshLists()
  local f = Sn.frame
  if not (f and f.listRows) then return end
  local view = Get("view")
  local favourites = view == "favourites"
  for _, b in ipairs(f.ListTabs) do
    if b.view == view then b:LockHighlight() else b:UnlockHighlight() end
    if b.SetButtonState then b:SetButtonState(b.view == view and "PUSHED" or "NORMAL", b.view == view) end
  end
  local list = favourites and Favourites() or Recents()
  f.listOffset = math.max(0, math.min(f.listOffset or 0, math.max(0, #list - LIST_ROWS)))
  for i, row in ipairs(f.listRows) do
    local term = list[f.listOffset + i]
    row.term = term
    if term then
      row.text:SetText(Pretty(term))
      if term == Sn.term then row.selected:Show() else row.selected:Hide() end
      row.delete.tip = favourites and L.SNIPER_FAV_REMOVE or Word("DELETE", "SNIPER_DELETE")
      if favourites then
        row.star:Hide()
      else
        local on = Sn.IsFavourite(term)
        if row.star.icon.SetAtlas then row.star.icon:SetAtlas(on and "auctionhouse-icon-favorite" or "auctionhouse-icon-favorite-off") end
        row.star.tip = on and L.SNIPER_FAV_REMOVE or L.SNIPER_FAV_ADD
        row.star:Show()
      end
      row:Show()
    else
      row:Hide()
    end
  end
  f.listEmpty:SetText(#list == 0 and (favourites and L.SNIPER_FAVOURITES_EMPTY or L.SNIPER_RECENTS_EMPTY) or "")
  if f.ListBar then f.ListBar:Set(f.listOffset, #list - LIST_ROWS) end
end

local function Build(f)
  Sn.frame = f
  f.offset = 0

  local searchButtons = BuildSearch(f)

  -- the full AH scan, at the right of the price row (its text: where it stands, or the minutes before the game allows it
  -- again; growing to the left)
  local full = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  full:SetSize(170, 22)
  full:SetPoint("RIGHT", f, "TOPRIGHT", -12, ROW_Y[3])
  full:SetScript("OnClick", function() Sn.FullScan() end)
  if full.SetMotionScriptsWhileDisabled then full:SetMotionScriptsWhileDisabled(true) end -- (its tooltip while it waits)
  full.tipTitle, full.tip = L.SNIPER_FULL, L.SNIPER_FULL_TIP
  full:SetScript("OnEnter", Tip)
  full:SetScript("OnLeave", GameTooltip_Hide)
  f.Full = full
  -- (the minutes before the next full scan, kept up while the tab is shown)
  C_Timer.NewTicker(5, function() if Visible() and (Sn.full or Sn.FullLeft() > 0) then Sn.Refresh() end end)

  -- the window: nine buttons, one click
  local label = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  label:SetPoint("LEFT", f, "TOPLEFT", 14, ROW_Y[1])
  label:SetText(L.SNIPER_WINDOW)
  f.windows = {}
  local prev
  for _, w in ipairs(H.WINDOWS) do
    local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    b:SetSize(48, 20)
    b:SetText(L[WINDOW_KEYS[w]])
    if prev then b:SetPoint("LEFT", prev, "RIGHT", 2, 0) else b:SetPoint("LEFT", label, "RIGHT", 8, 0) end
    b:SetScript("OnClick", function()
      Set("window", w)
      Sn.Rejudge()
    end)
    b.window = w
    f.windows[#f.windows + 1] = b
    prev = b
  end
  -- median or mean, one click
  local mode = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  mode:SetSize(90, 20)
  mode:SetPoint("LEFT", prev, "RIGHT", 10, 0)
  mode:SetScript("OnClick", function()
    Set("mode", Get("mode") == "mean" and "median" or "mean")
    Sn.Rejudge()
  end)
  mode.tip = L.SNIPER_MODE_TIP
  mode:SetScript("OnEnter", Tip)
  mode:SetScript("OnLeave", GameTooltip_Hide)
  f.Mode = mode

  -- the share: a slider and its box
  local share = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  share:SetPoint("LEFT", f, "TOPLEFT", 14, ROW_Y[2])
  share:SetText(L.SNIPER_SHARE)
  local slider = CreateFrame("Slider", nil, f, "UISliderTemplate")
  slider:SetSize(220, 17)
  slider:SetPoint("LEFT", share, "RIGHT", 10, 0)
  slider:SetOrientation("HORIZONTAL")
  slider:SetMinMaxValues(0, 100)
  slider:SetValueStep(1)
  if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
  local box = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
  box:SetSize(36, 20)
  box:SetPoint("LEFT", slider, "RIGHT", 12, 0)
  box:SetAutoFocus(false)
  box:SetNumeric(true)
  box:SetMaxLetters(3)
  box:SetJustifyH("CENTER")
  local unit = f:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  unit:SetPoint("LEFT", box, "RIGHT", 4, 0)
  unit:SetText(L.SNIPER_SHARE_UNIT)
  local function Apply(v, from)
    v = math.max(0, math.min(100, math.floor((tonumber(v) or Get("pct")) + 0.5)))
    if Get("pct") ~= v then Set("pct", v) end
    if from ~= "slider" then slider.silent = true; slider:SetValue(v); slider.silent = nil end
    if from ~= "box" or not box:HasFocus() then box:SetText(tostring(v)) end
    Sn.Rejudge()
  end
  slider:SetScript("OnValueChanged", function(self, v) if not self.silent then Apply(v, "slider") end end)
  box:SetScript("OnEnterPressed", function(self) Apply(self:GetText(), "box"); self:ClearFocus() end)
  box:SetScript("OnEditFocusLost", function(self) Apply(self:GetText(), "box") end)
  box:SetScript("OnEscapePressed", function(self) self:SetText(tostring(Get("pct"))); self:ClearFocus() end)
  f.Slider, f.Box = slider, box
  f.Apply = Apply

  local sound = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
  sound:SetSize(22, 22)
  sound:SetPoint("LEFT", unit, "RIGHT", 18, 0)
  local soundText = sound.Text or sound.text
  if soundText then soundText:SetText(L.SNIPER_SOUND); soundText:SetFontObject("GameFontHighlight") end
  sound:SetScript("OnClick", function(self) Set("sound", self:GetChecked() and true or false) end)
  f.Sound = sound

  -- the price range: its lowest and its highest, each in gold, silver and copper (empty: no limit)
  local COINS = { { 10000, 5, 38, "Interface\\MoneyFrame\\UI-GoldIcon" }, { 100, 2, 24, "Interface\\MoneyFrame\\UI-SilverIcon" },
    { 1, 2, 24, "Interface\\MoneyFrame\\UI-CopperIcon" } }
  local function PriceTip(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(L.SNIPER_PRICE_TIP, 1, 1, 1, 1, true)
    GameTooltip:Show()
  end
  local function Range(place, text, key)
    local label = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    place(label)
    label:SetText(text)
    local boxes, prev = {}, label
    for i, coin in ipairs(COINS) do
      local b = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
      b:SetSize(coin[3], 20)
      b:SetPoint("LEFT", prev, "RIGHT", i == 1 and 10 or 6, 0)
      b:SetAutoFocus(false)
      b:SetNumeric(true)
      b:SetMaxLetters(coin[2])
      b:SetJustifyH("RIGHT")
      local icon = f:CreateTexture(nil, "ARTWORK")
      icon:SetSize(12, 12)
      icon:SetTexture(coin[4])
      icon:SetPoint("LEFT", b, "RIGHT", 2, 0)
      boxes[i], prev = b, icon
    end
    local function Show()
      local v = Get(key) or 0
      boxes[1]:SetText(v > 0 and tostring(math.floor(v / 10000)) or "")
      boxes[2]:SetText(v > 0 and tostring(math.floor(v / 100) % 100) or "")
      boxes[3]:SetText(v > 0 and tostring(v % 100) or "")
    end
    local function Apply()
      local g = tonumber(boxes[1]:GetText()) or 0
      local sv = math.min(99, tonumber(boxes[2]:GetText()) or 0)
      local c = math.min(99, tonumber(boxes[3]:GetText()) or 0)
      local v = g * 10000 + sv * 100 + c
      if Get(key) ~= v then Set(key, v) end
      Show()
      Sn.Rejudge()
    end
    for i, b in ipairs(boxes) do
      b:SetScript("OnEnterPressed", function(self) Apply(); self:ClearFocus() end)
      b:SetScript("OnEditFocusLost", function() Apply() end)
      b:SetScript("OnEscapePressed", function(self) Show(); self:ClearFocus() end)
      b:SetScript("OnTabPressed", function() boxes[i % #boxes + 1]:SetFocus() end)
      b:SetScript("OnEnter", PriceTip)
      b:SetScript("OnLeave", GameTooltip_Hide)
    end
    Show()
    return prev, boxes, Show
  end
  -- (on a row of its own, under the share)
  local minEnd, minBoxes, minShow = Range(function(label) label:SetPoint("LEFT", f, "TOPLEFT", 14, ROW_Y[3]) end,
    L.SNIPER_PRICE_MIN, "minPrice")
  local _, maxBoxes, maxShow = Range(function(label) label:SetPoint("LEFT", minEnd, "RIGHT", 16, 0) end,
    L.SNIPER_PRICE_MAX, "maxPrice")
  f.MinPrice, f.MaxPrice = minBoxes, maxBoxes
  f.ShowPrices = function() minShow(); maxShow() end

  -- the recent searches and the favourites, on the left
  local tabs = BuildLists(f)

  -- Start / Stop, and where it stands, above the results
  local go = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  go:SetSize(150, 24)
  go:SetPoint("TOPLEFT", f, "TOPLEFT", RIGHT_X, -148)
  go:SetScript("OnClick", function() if Sn.running then Sn.Stop() else Sn.Start() end end)
  f.Go = go
  local status = f:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  status:SetPoint("LEFT", go, "RIGHT", 10, 0)
  status:SetPoint("RIGHT", f, "RIGHT", -12, 0)
  status:SetJustifyH("LEFT")
  status:SetWordWrap(true) -- (beside Start: two lines at most, never over the results under it)
  if status.SetMaxLines then status:SetMaxLines(2) end
  f.Status = status

  -- the results, in the same dark frame, from under their column titles down to the lists' bottom
  local top = -180
  local results = Inset(f)
  results:SetPoint("TOPLEFT", f, "TOPLEFT", RIGHT_X - 8, top - 14)
  results:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", -4, -172 - (LIST_ROWS * LIST_H + 8))
  f.ResultsInset = results
  for _, c in ipairs(COLUMNS) do
    local t = f:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    t:SetPoint("TOPLEFT", f, "TOPLEFT", RIGHT_X + c[2], top)
    t:SetWidth(c[3])
    t:SetJustifyH(c[4])
    t:SetText(L["SNIPER_COL_" .. c[1]:upper()])
  end
  f.rows = {}
  for i = 1, ROWS do
    local row = CreateFrame("Button", nil, f)
    row:SetSize(COLUMNS[#COLUMNS][2] + COLUMNS[#COLUMNS][3] + 4, ROW_H)
    row:SetPoint("TOPLEFT", f, "TOPLEFT", RIGHT_X - 4, top - 16 - (i - 1) * ROW_H)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(18, 18)
    row.icon:SetPoint("LEFT", row, "LEFT", 4, 0)
    row.cells = {}
    for _, c in ipairs(COLUMNS) do
      local t = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
      t:SetPoint("LEFT", row, "LEFT", c[2] + 4, 0)
      t:SetWidth(c[3])
      t:SetJustifyH(c[4])
      t:SetWordWrap(false)
      row.cells[c[1]] = t
    end
    row:SetScript("OnClick", function(self)
      if self.deal and AuctionHouseFrame and AuctionHouseFrame.SelectBrowseResult then
        AuctionHouseFrame:SelectBrowseResult(self.deal.result) -- (the game's buy view: one click per purchase)
      end
    end)
    row:SetScript("OnEnter", function(self)
      if not self.deal then return end
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      local k = self.deal.result.itemKey or {}
      if GameTooltip.SetItemKey then GameTooltip:SetItemKey(k.itemID, k.itemLevel or 0, k.itemSuffix or 0)
      elseif k.itemID then GameTooltip:SetItemByID(k.itemID) end
      GameTooltip:AddLine(L.SNIPER_ROW_TIP, 0.6, 0.8, 1, true)
      GameTooltip:Show()
    end)
    row:SetScript("OnLeave", GameTooltip_Hide)
    row:Hide()
    f.rows[i] = row
  end
  -- (the hint, when nothing is listed: over the results, on as many lines as it needs, centered)
  local over = CreateFrame("Frame", nil, f) -- (over the dark frame)
  over:SetAllPoints()
  over:SetFrameLevel(f:GetFrameLevel() + 3)
  f.empty = over:CreateFontString(nil, "ARTWORK", "GameFontDisable")
  f.empty:SetPoint("TOPLEFT", f, "TOPLEFT", RIGHT_X + 30, top - 50)
  f.empty:SetPoint("TOPRIGHT", f, "TOPRIGHT", -30, top - 50)
  f.empty:SetJustifyH("CENTER")
  f.empty:SetJustifyV("TOP")
  f.empty:SetWordWrap(true)
  if f.empty.SetNonSpaceWrap then f.empty:SetNonSpaceWrap(true) end
  local wheel = CreateFrame("Frame", nil, f)
  wheel:SetPoint("TOPLEFT", f, "TOPLEFT", RIGHT_X - 4, top)
  wheel:SetSize(COLUMNS[#COLUMNS][2] + COLUMNS[#COLUMNS][3] + 4, 16 + ROWS * ROW_H)
  wheel:EnableMouseWheel(true)
  wheel:SetScript("OnMouseWheel", function(_, delta)
    local count = #Sn.Sorted()
    f.offset = math.max(0, math.min(math.max(0, count - ROWS), f.offset - delta * STEP))
    Sn.Refresh()
  end)
  f.Wheel = wheel
  -- (its scroll bar, on the rows' right in the dark frame)
  local bar = Scroller(f, function(v) f.offset = v; Sn.Refresh() end)
  bar:SetPoint("TOPRIGHT", results, "TOPRIGHT", -5, -20)
  bar:SetPoint("BOTTOMRIGHT", results, "BOTTOMRIGHT", -5, 20)
  bar:SetFrameLevel(results:GetFrameLevel() + 3)
  f.ResultsBar = bar
  f:HookScript("OnShow", function() Sn.Refresh(); Sn.RefreshLists(); if Sn.running and not Sn.waiting then Pass() end end)

  for _, b in ipairs({ go, full, mode, unpack(f.windows) }) do ns:DressButton(b) end
  for _, b in ipairs(searchButtons) do ns:DressButton(b) end
  for _, b in ipairs(tabs) do ns:DressButton(b) end
  ns:DressCheck(sound)
  Sn.RefreshLists()
  Sn.RefreshStar()
  if Sn.Refresh then Sn.Refresh() end
end

function Sn.Refresh()
  local f = Sn.frame
  if not f then return end
  f.Go:SetText(Sn.running and L.SNIPER_STOP or L.SNIPER_START)
  local job, left = Sn.full, Sn.FullLeft()
  if job then
    local share = job.reading ~= false and (job.total > 0 and job.next / job.total * 90 or 0)
      or (90 + (#job.items > 0 and job.kept / #job.items * 10 or 10))
    f.Full:SetText(L.SNIPER_FULL_RUNNING:format(math.floor(share)))
    f.Full:Disable()
  elseif left > 0 then
    f.Full:SetText(L.SNIPER_FULL_WAIT:format(math.ceil(left / 60)))
    f.Full:Disable()
  else
    f.Full:SetText(L.SNIPER_FULL)
    f.Full:Enable()
  end
  Fit(f.Full, 170) -- (its words whole, growing to the left)
  local seen = 0
  for _ in pairs(Sn.seen) do seen = seen + 1 end
  local state = (Sn.running or Sn.once) and (Sn.waiting and L.SNIPER_SCANNING or L.SNIPER_WAITING) or L.SNIPER_STOPPED
  local target = Sn.term ~= "" and L.SNIPER_TARGET:format(Pretty(Sn.term)) or L.SNIPER_TARGET_ALL
  f.Status:SetText(target .. "\n" .. L.SNIPER_STATUS:format(state, seen, Sn.CountDeals(), Sn.passes))
  local window = Get("window")
  for _, b in ipairs(f.windows) do
    if b.window == window then b:LockHighlight() else b:UnlockHighlight() end
    if b.SetButtonState then b:SetButtonState(b.window == window and "PUSHED" or "NORMAL", b.window == window) end
  end
  f.Mode:SetText(Get("mode") == "mean" and L.SNIPER_MEAN or L.SNIPER_MEDIAN)
  local pct = Get("pct")
  if f.Slider:GetValue() ~= pct then f.Slider.silent = true; f.Slider:SetValue(pct); f.Slider.silent = nil end
  if not f.Box:HasFocus() then f.Box:SetText(tostring(pct)) end
  f.Sound:SetChecked(Get("sound") and true or false)
  local list = Sn.Sorted()
  f.offset = math.max(0, math.min(f.offset, math.max(0, #list - ROWS)))
  if f.ResultsBar then f.ResultsBar:Set(f.offset, #list - ROWS) end
  for i, row in ipairs(f.rows) do
    local d = list[f.offset + i]
    row.deal = d
    if d then
      local name, icon = ItemText(d.result)
      row.icon:SetTexture(icon or 134400)
      row.cells.name:SetText(name)
      row.cells.price:SetText(Money(d.price))
      row.cells.ref:SetText(d.ref and Money(d.ref) or "|cff808080-|r")
      if d.deal then
        row.cells.off:SetText(("|cff40ff40-%d %%|r"):format(math.floor(d.off + 0.5)))
      elseif d.off then
        local v = math.floor(d.off + 0.5)
        row.cells.off:SetText(("|cff9d9d9d%s%d %%|r"):format(v > 0 and "-" or "+", math.abs(v)))
      else
        row.cells.off:SetText("|cff808080-|r")
      end
      row.cells.qty:SetText(tostring(d.qty or ""))
      row.cells.n:SetText(d.n and L.SNIPER_DAYS:format(d.n) or "")
      row:Show()
    else
      row:Hide()
    end
  end
  local hint = ""
  if #list == 0 then
    if Sn.Named() then hint = L.SNIPER_NONE_FOUND
    elseif Sn.running then hint = L.SNIPER_NONE_YET
    else hint = L.SNIPER_HINT end
  end
  f.empty:SetText(hint)
  if Sn.RefreshLists then Sn.RefreshLists() end
end

-- (the XML template's OnLoad, Sniper.xml)
function ClaraSniper_OnLoad(self) Build(self) end

-- An item shift-clicked while the tab is shown (not into a chat line): its name in the search box, sniped (an exact
-- search), as Auctionator's own Shopping tab takes it
local function Linked(text)
  if not (Visible() and type(text) == "string") then return end
  local focus = GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus()
  if focus and focus.GetName and focus:GetName() then return end -- (being linked in a chat line)
  local name
  if text:find("battlepet:", 1, true) then
    name = text:match("%[(.+)%]")
  elseif text:find("item:", 1, true) and C_Item and C_Item.GetItemInfo then
    local ok, n = pcall(C_Item.GetItemInfo, text)
    name = ok and n or nil
  end
  name = name or text:match("%[(.+)%]")
  if not name or name == "" then return end
  C_Timer.After(0, function() if StackSplitFrame and StackSplitFrame.Hide then StackSplitFrame:Hide() end end)
  local term = '"' .. name .. '"'
  Sn.frame.ShowTerm(term)
  Sn.Search(term, true)
end
Sn.Linked = Linked
if ChatFrameUtil and ChatFrameUtil.InsertLink then
  hooksecurefunc(ChatFrameUtil, "InsertLink", Linked)
elseif type(ChatEdit_InsertLink) == "function" then
  hooksecurefunc("ChatEdit_InsertLink", Linked)
end

-- The tab in Auctionator's strip (between its Cancel and its own options tab), as it lets other addons add theirs
local a = _G.Auctionator
if a and a.Tabs and a.Tabs.Register then
  a.Tabs.Register({
    name = "ClaraSniper",
    textLabel = L.SNIPER_TAB,
    tabTemplate = "ClaraSniperTabFrameTemplate",
    tabHeader = L.SNIPER_HEADER,
    tabFrameName = "ClaraSniperFrame",
    tabOrder = 3.5, -- (between Cancel and its own options: the last but one)
  })
  Sn.registered = true
end
