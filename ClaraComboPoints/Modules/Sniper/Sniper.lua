-- Clara Combo Points - a sniper for the auction house: a tab beside Auctionator's (Buy, Sell, Cancel...), in its
-- tab strip at the bottom of the auction house. Started, it looks over the whole auction house again and again
-- (the game's own browse, every item's lowest price, page after page; a pause between two passes) and lists at
-- once the items whose lowest price is a given share under their usual price, the best first. Their usual price:
-- the median (or the mean) of their days' lowest prices over 24 hours, 3, 7, 15 or 30 days, 3, 6 or 12 months, or
-- all time (History.lua), switched with one click; the share with a slider (0 to 100 %) or typed in its box. A row
-- clicked opens the item in the game's own buy view (each purchase: one click, as the game wants). A full scan (its
-- button, top right): the whole auction house at once, every item's price kept and judged (once every 15 minutes). Needs
-- Auctionator (its tab strip; its records feed the prices): none of its code is here, its tab strip is given a
-- tab through what it offers other addons (Auctionator.Tabs.Register). A price range (lowest and highest, in gold,
-- silver and copper; empty: no limit): only the items whose lowest price lies in it are listed.
local ADDON, ns = ...
local L = ns.L

local DEFAULTS = { window = 7, mode = "median", pct = 40, sound = true, minPrice = 0, maxPrice = 0 } -- (prices in copper; 0: no limit)
local PAUSE = 10        -- seconds between two passes
local ROWS, ROW_H = 12, 22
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

local Sn = { deals = {}, seen = {}, passes = 0, running = false }
ns.Sniper = Sn

---------------------------------------------------------------------------
-- The auction house, through Auctionator's own calls when it has them (they wait for the game's throttle)
---------------------------------------------------------------------------
local function AH() local a = _G.Auctionator; return a and a.AH end
local QUERY = { searchString = "", sorts = {}, filters = {}, itemClassFilters = {} }
local function SendBrowse()
  local ah = AH()
  if ah and ah.SendBrowseQuery then ah.SendBrowseQuery(QUERY) else C_AuctionHouse.SendBrowseQuery(QUERY) end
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

-- One result looked at: a deal kept (or dropped when it is no more one); a new deal heard
local function Look(result, quiet)
  if not result or (result.totalQuantity or 0) <= 0 then return false end
  local id = Id(result)
  Sn.seen[id] = result
  if result.minPrice and not Sn.InRange(result.minPrice) then
    Sn.deals[id] = nil
    return false
  end
  local off, ref, n = Sn.Judge(result)
  if off and off >= Get("pct") then
    local old = Sn.deals[id]
    local new = not old or old.price ~= result.minPrice
    Sn.deals[id] = { result = result, price = result.minPrice, ref = ref, off = off, n = n,
      qty = result.totalQuantity, at = old and not new and old.at or time() }
    return new and not quiet
  end
  Sn.deals[id] = nil
  return false
end

-- Every item seen again, as the window, the median/mean or the share changed (no search: at once)
function Sn.Rejudge()
  for id, result in pairs(Sn.seen) do Look(result, true) end
  if Sn.Refresh then Sn.Refresh() end
end

function Sn.Sorted()
  local list = {}
  for _, d in pairs(Sn.deals) do list[#list + 1] = d end
  table.sort(list, function(a, b)
    if math.abs(a.off - b.off) > 0.001 then return a.off > b.off end
    return a.price < b.price
  end)
  return list
end

---------------------------------------------------------------------------
-- The passes
---------------------------------------------------------------------------
local function Take(results)
  local heard = false
  for _, r in ipairs(results or {}) do if Look(r) then heard = true end end
  if heard then Sound() end
  if Sn.Refresh then Sn.Refresh() end
end

local function Visible() return Sn.frame ~= nil and Sn.frame:IsVisible() end

local function Pass()
  if not (Sn.running and Visible()) or Sn.waiting then return end
  Sn.waiting = true
  Sn.pageCount = 0
  SendBrowse()
  if Sn.Refresh then Sn.Refresh() end
end
Sn.Pass = Pass

local function Step()
  if not Full() then
    Sn.pageCount = (Sn.pageCount or 0) + 1
    More()
    return
  end
  Sn.waiting = false
  Sn.passes = Sn.passes + 1
  Sn.lastPass = time()
  if Sn.Refresh then Sn.Refresh() end
  if Sn.running then C_Timer.After(PAUSE, Pass) end
end

function Sn.Start()
  Sn.running = true
  Pass()
  if Sn.Refresh then Sn.Refresh() end
end
function Sn.Stop()
  Sn.running = false
  if Sn.Refresh then Sn.Refresh() end
end

local events = CreateFrame("Frame")
for _, e in ipairs({ "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", "AUCTION_HOUSE_BROWSE_RESULTS_ADDED", "AUCTION_HOUSE_CLOSED" }) do
  events:RegisterEvent(e)
end
events:SetScript("OnEvent", function(_, event, added)
  if event == "AUCTION_HOUSE_CLOSED" then
    Sn.running, Sn.waiting = false, false
    return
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
-- The full scan: the whole auction house at once (the game's ReplicateItems, as Auctionator's own full scan does; the
-- game allows it once every 15 minutes). Each item's lowest price (a unit's, buyouts only; battle pets left out: one
-- cage item for all of them) goes into the prices' history (today), among the prices shared with the other accounts
-- and into Auctionator's records (as its own scans' prices do), and each item is judged as the passes judge it.
-- Read a few hundred auctions a frame: the game is never held.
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
    local result = { itemKey = { itemID = itemID, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0 },
      minPrice = price, totalQuantity = job.qty[itemID] }
    if Look(result) then job.heard = true end
  end
  job.kept = last
  if job.kept < #job.items then
    if Sn.Refresh then Sn.Refresh() end
    return Later(job, FullKeep)
  end
  if job.heard then Sound() end
  local deals = 0
  for _ in pairs(Sn.deals) do deals = deals + 1 end
  FullEnd(L.SNIPER_FULL_DONE:format(job.total, #job.items, deals))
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
-- The tab
---------------------------------------------------------------------------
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

local COLUMNS = { -- key, x, width, justify
  { "name", 30, 300, "LEFT" }, { "price", 336, 120, "RIGHT" }, { "ref", 462, 120, "RIGHT" },
  { "off", 588, 64, "RIGHT" }, { "qty", 658, 46, "RIGHT" }, { "n", 710, 54, "RIGHT" },
}

local function Build(f)
  Sn.frame = f
  f.offset = 0

  -- Start / Stop, and where it stands
  local go = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  go:SetSize(150, 24)
  go:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -34)
  go:SetScript("OnClick", function() if Sn.running then Sn.Stop() else Sn.Start() end end)
  f.Go = go
  -- the full scan, at the top right (its text: where it stands, or the minutes before the game allows it again)
  local full = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  full:SetSize(160, 24)
  full:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -34)
  full:SetScript("OnClick", function() Sn.FullScan() end)
  if full.SetMotionScriptsWhileDisabled then full:SetMotionScriptsWhileDisabled(true) end -- (its tooltip while it waits)
  full:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(L.SNIPER_FULL, 1, 1, 1)
    GameTooltip:AddLine(L.SNIPER_FULL_TIP, nil, nil, nil, true)
    GameTooltip:Show()
  end)
  full:SetScript("OnLeave", GameTooltip_Hide)
  f.Full = full
  local status = f:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  status:SetPoint("LEFT", go, "RIGHT", 10, 0)
  status:SetPoint("RIGHT", full, "LEFT", -10, 0)
  status:SetJustifyH("LEFT")
  status:SetWordWrap(true) -- (between Start and the full scan: two lines at most, never over the buttons under it)
  if status.SetMaxLines then status:SetMaxLines(2) end
  f.Status = status
  -- (the minutes before the next full scan, kept up while the tab is shown)
  C_Timer.NewTicker(5, function() if Visible() and (Sn.full or Sn.FullLeft() > 0) then Sn.Refresh() end end)

  -- the window: nine buttons, one click
  local label = f:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
  label:SetPoint("TOPLEFT", go, "BOTTOMLEFT", 0, -12)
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
  mode:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(L.SNIPER_MODE_TIP, 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  mode:SetScript("OnLeave", GameTooltip_Hide)
  f.Mode = mode

  -- the share: a slider and its box
  local share = f:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
  share:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -18)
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
  local unit = f:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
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
  if soundText then soundText:SetText(L.SNIPER_SOUND); soundText:SetFontObject("GameFontHighlightSmall") end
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
  local function Money(place, text, key)
    local label = f:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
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
  local minEnd, minBoxes, minShow = Money(function(label) label:SetPoint("TOPLEFT", share, "BOTTOMLEFT", 0, -16) end,
    L.SNIPER_PRICE_MIN, "minPrice")
  local _, maxBoxes, maxShow = Money(function(label) label:SetPoint("LEFT", minEnd, "RIGHT", 16, 0) end,
    L.SNIPER_PRICE_MAX, "maxPrice")
  f.MinPrice, f.MaxPrice = minBoxes, maxBoxes
  f.ShowPrices = function() minShow(); maxShow() end

  -- the deals
  local top = -150
  local head = {}
  for _, c in ipairs(COLUMNS) do
    local t = f:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    t:SetPoint("TOPLEFT", f, "TOPLEFT", c[2], top)
    t:SetWidth(c[3])
    t:SetJustifyH(c[4])
    t:SetText(L["SNIPER_COL_" .. c[1]:upper()])
    head[#head + 1] = t
  end
  f.rows = {}
  for i = 1, ROWS do
    local row = CreateFrame("Button", nil, f)
    row:SetSize(760, ROW_H)
    row:SetPoint("TOPLEFT", f, "TOPLEFT", 6, top - 16 - (i - 1) * ROW_H)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(18, 18)
    row.icon:SetPoint("LEFT", row, "LEFT", 4, 0)
    row.cells = {}
    for _, c in ipairs(COLUMNS) do
      local t = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
      t:SetPoint("LEFT", row, "LEFT", c[2] - 6, 0)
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
  -- (the hint, when nothing is listed: inside the frame, on as many lines as it needs, centered)
  f.empty = f:CreateFontString(nil, "ARTWORK", "GameFontDisable")
  f.empty:SetPoint("TOPLEFT", f, "TOPLEFT", 60, top - 60)
  f.empty:SetPoint("TOPRIGHT", f, "TOPRIGHT", -60, top - 60)
  f.empty:SetJustifyH("CENTER")
  f.empty:SetJustifyV("TOP")
  f.empty:SetWordWrap(true)
  if f.empty.SetNonSpaceWrap then f.empty:SetNonSpaceWrap(true) end
  f:EnableMouseWheel(true)
  f:SetScript("OnMouseWheel", function(self, delta)
    local count = #Sn.Sorted()
    self.offset = math.max(0, math.min(math.max(0, count - ROWS), self.offset - delta * 3))
    Sn.Refresh()
  end)
  f:HookScript("OnShow", function() Sn.Refresh(); if Sn.running and not Sn.waiting then Pass() end end)

  for _, b in ipairs({ go, full, mode, unpack(f.windows) }) do ns:DressButton(b) end
  ns:DressCheck(sound)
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
  local count = 0
  for _ in pairs(Sn.deals) do count = count + 1 end
  local seen = 0
  for _ in pairs(Sn.seen) do seen = seen + 1 end
  local state = Sn.running and (Sn.waiting and L.SNIPER_SCANNING or L.SNIPER_WAITING) or L.SNIPER_STOPPED
  f.Status:SetText(L.SNIPER_STATUS:format(state, seen, count, Sn.passes))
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
  for i, row in ipairs(f.rows) do
    local d = list[f.offset + i]
    row.deal = d
    if d then
      local name, icon = ItemText(d.result)
      row.icon:SetTexture(icon or 134400)
      row.cells.name:SetText(name)
      row.cells.price:SetText(Money(d.price))
      row.cells.ref:SetText(Money(d.ref))
      row.cells.off:SetText(("|cff40ff40-%d %%|r"):format(math.floor(d.off + 0.5)))
      row.cells.qty:SetText(tostring(d.qty or ""))
      row.cells.n:SetText(L.SNIPER_DAYS:format(d.n))
      row:Show()
    else
      row:Hide()
    end
  end
  f.empty:SetText(#list == 0 and (Sn.running and L.SNIPER_NONE_YET or L.SNIPER_HINT) or "")
end

-- (the XML template's OnLoad, Sniper.xml)
function ClaraSniper_OnLoad(self) Build(self) end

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
