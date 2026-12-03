-- The sniper laid out as Auctionator's Shopping tab (Modules/Sniper): a search box at the top (an item's name; its clear
-- button; Search; Auctionator's own Search Options dialog; a star for the favourites), the recent searches and the
-- favourites on the left (two tabs; a click: that search; delete; the star), Start sniping and its status above the
-- results, the full AH scan's new name and tooltip. A search naming an item: its own browse (as Auctionator sends it),
-- everything it finds listed, the deals first; the options the game's browse does not check (exact name, item level,
-- price) checked as Auctionator checks them; a highest price: each new one under it heard. Empty: the whole auction
-- house, the deals only, as before. Completed from the recent searches; an item shift-clicked: sniped.
-- Auctionator stood in for (its search terms, as its own functions read and write them; its dialog's template).
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
if not io.open(ADDON_DIR .. "/Modules/Sniper/Sniper.lua", "rb") then -- (the Light version: not built in)
  out("  ok   the Light version: not in it"); out("0 failure(s)"); return
end

GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false,
  leatrix = false, nodesight = false, wst = false, dynamiccam = false, dialogkey = false, xtolevel = false, minimapdrawer = false,
  mail = false, classicui = false, tullarange = false, names = false, tooltipanchor = false, idtip = false, soloraidframe = false,
  enemycasts = false, reverseengineering = false, money = false, lofplus = false, prices = false } }
local ZERO = 1577836800
local now = ZERO + 2000 * 86400 + 43200 -- (day 2000, noon)
time = function(t) if t then return ZERO end return now end

-- Auctionator, as its public side is (its search terms read and written as its own Search/Advanced.lua does)
local registered
Auctionator = { State = { CurrentRealm = "Forever" }, Constants = { SCAN_DAY_0 = ZERO, ShoppingSorts = { { sortOrder = 1 } } },
  DatabaseMixin = {}, Tabs = { Register = function(details) registered = details end }, AH = {}, Utilities = {}, Search = {},
  Shopping = { Tab = {} } }
function Auctionator.DatabaseMixin:SetPrice(dbKey, price) self.db[dbKey] = self.db[dbKey] or { l = {}, h = {}, a = {}, m = 0 }; self.db[dbKey].m = price end
function Auctionator.Utilities.DBKeyFromBrowseResult(r) return { tostring(r.itemKey.itemID) } end
function Auctionator.Search.SplitAdvancedSearch(term)
  local f = {}
  for v in (term .. ";"):gmatch("([^;]*);") do f[#f + 1] = v end
  local q = f[1] or ""
  local function N(i) local v = tonumber(f[i]); if v == 0 then return nil end return v end
  local function P(i) local v = (tonumber(f[i]) or 0) * 10000; if v == 0 then return nil end return v end
  return { searchString = (q:gsub('^"(.*)"$', "%1")), isExact = q:match('^".*"$') ~= nil, categoryKey = f[2] or "",
    minItemLevel = N(3), maxItemLevel = N(4), minLevel = N(5), maxLevel = N(6), minCraftedLevel = N(7), maxCraftedLevel = N(8),
    minPrice = P(9), maxPrice = P(10), quality = N(11), tier = N(12), expansion = N(13), quantity = N(14) }
end
function Auctionator.Search.PrettifySearchString(term)
  local p = Auctionator.Search.SplitAdvancedSearch(term)
  local s = p.isExact and ('"' .. p.searchString .. '"') or p.searchString
  if p.maxPrice then s = s .. " [price <= " .. p.maxPrice .. "]" end
  return s
end
local tooltipTerm
function Auctionator.Shopping.Tab.ComposeSearchTermTooltip(term) tooltipTerm = term; GameTooltip:SetText(term) end
function Auctionator.Search.GetItemClassCategories(key) if key == "Weapon" then return { { classID = 2 } } end return {} end
-- (its records: 10 days of Linen Cloth at 100, of Wool Cloth at 1400, of a sword at 5000)
local records = { ["2589"] = { l = {}, h = {}, a = {}, m = 100 }, ["2592"] = { l = {}, h = {}, a = {}, m = 1400 },
  ["2488"] = { l = {}, h = {}, a = {}, m = 5000 } }
for d = 1991, 2000 do records["2589"].h[tostring(d)] = 100; records["2592"].h[tostring(d)] = 1400; records["2488"].h[tostring(d)] = 5000 end
Auctionator.Database = { db = records, SetPrice = Auctionator.DatabaseMixin.SetPrice }
-- its Search Options dialog (its template: what the tab uses of it)
AuctionatorShoppingItemMixin = {}
local dialog
M.TEMPLATES.AuctionatorShoppingItemTemplate = function(f)
  dialog = f
  function f:Init(title, finished) self.title, self.finished = title, finished end
  function f:SetOnFinishedClicked(fn) self.onFinished = fn end
  function f:SetItemString(term) self.itemString = term end
end
-- its dark inset (the auction house's background and inset border), counted
local insets = 0
M.TEMPLATES.AuctionatorInsetTemplate = function(f) insets = insets + 1; f.auctionatorInset = true end
AUCTIONATOR_L_SEARCH_OPTIONS = "Search Options"
AUCTIONATOR_L_RECENT_SEARCHES = "Recent Searches"

-- the auction house: one page a browse, the query kept
local names = { [2589] = "Linen Cloth", [2592] = "Wool Cloth", [2593] = "Bolt of Wool Cloth", [2488] = "Gladius", [4306] = "Silk Cloth" }
local results, sent, lastQuery = {}, 0, nil
function Auctionator.AH.SendBrowseQuery(q) sent = sent + 1; lastQuery = q end
function Auctionator.AH.RequestMoreBrowseResults() end
function Auctionator.AH.HasFullBrowseResults() return true end
C_AuctionHouse = C_AuctionHouse or {}
C_AuctionHouse.GetBrowseResults = function() return results end
C_AuctionHouse.GetItemKeyInfo = function(k) return { itemName = names[k.itemID] or ("Item " .. k.itemID), quality = 1, iconFileID = 1 } end
C_Item = C_Item or {}
C_Item.GetItemInfo = function(x) if type(x) == "string" and x:find("item:2589", 1, true) then return "Linen Cloth" end return names[x] end
Enum = Enum or {}
Enum.AuctionHouseFilter = { PoorQuality = 10, CommonQuality = 11, UncommonQuality = 12, RareQuality = 13, EpicQuality = 14 }
AuctionHouseFrame = CreateFrame("Frame", "AuctionHouseFrame", UIParent)
function AuctionHouseFrame:SelectBrowseResult() end
local played = 0
PlaySound = function() played = played + 1 end
SOUNDKIT = SOUNDKIT or {}; SOUNDKIT.AUCTION_WINDOW_OPEN = SOUNDKIT.AUCTION_WINDOW_OPEN or 1
local function R(id, price, qty, ilvl) return { itemKey = { itemID = id, itemLevel = ilvl or 0, itemSuffix = 0, battlePetSpeciesID = 0 },
  minPrice = price, totalQuantity = qty or 1 } end

local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
M.Fire("AUCTION_HOUSE_SHOW")
local function Run() for _ = 1, 200 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end end
local Sn = ns.Sniper
local f = CreateFrame("Frame", "ClaraSniperFrame", AuctionHouseFrame)
f:SetSize(792, 511)
f:SetPoint("TOPLEFT", AuctionHouseFrame, "TOPLEFT", 4, 0)
ClaraSniper_OnLoad(f)
f:Show()
local function Rows()
  local t = {}
  for _, row in ipairs(f.rows) do if row:IsShown() then t[#t + 1] = row end end
  return t
end
local function Pass(list) results = list; M.Fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") end

out("== laid out as Auctionator's Shopping tab")
check(f.SearchBox and f.Search and f.More and f.Star and f.Clear, "a search box, its clear button, Search, Search Options, the star")
check(f.More:GetText() == "Search Options" and f.More:IsEnabled(), "Search Options, in Auctionator's own words")
check(#f.ListTabs == 2 and f.ListTabs[1]:GetText() == "Recent Searches" and f.ListTabs[2]:GetText() == "Favourites", "on the left: the recent searches and the favourites")
M.ResetLayout()
local _, sy = f.SearchBox:GetCenter()
local _, gy = f.Go:GetCenter()
local _, ry = f.rows[1]:GetCenter()
local ix = f.ListInset:GetRight()
local gx = f.Go:GetLeft()
check(sy > gy and gy > ry, "the search at the top; Start sniping above the results")
check(gx > ix and f.rows[1]:GetLeft() > ix, "Start sniping and the results on the right of the lists")
check(f.Status:GetText():find("the whole auction house", 1, true) ~= nil, "its status beside it: " .. f.Status:GetText():gsub("\n", " | "))
check(f.Full:GetText() == "Full AH scan", "the full scan's new name: " .. f.Full:GetText())
f.Full._scripts.OnEnter(f.Full)
local tip = table.concat(GameTooltip._lines, "\n")
check(tip:find("whole auction house", 1, true) and tip:find("every item's price", 1, true), "its tooltip: the whole auction house, every item's price")
f.Full._scripts.OnLeave(f.Full)
check(f.listEmpty:GetText():find("No recent search", 1, true) ~= nil, "no recent search yet: said so")
local ri, li, r1, rn = f.ResultsInset, f.ListInset, f.rows[1], f.rows[#f.rows]
check(ri and ri.auctionatorInset and li.auctionatorInset and insets == 2, "the results and the lists in Auctionator's dark frame")
check(ri:GetLeft() < r1:GetLeft() and ri:GetTop() >= r1:GetTop() and ri:GetBottom() <= rn:GetBottom()
  and ri:GetRight() >= r1:GetRight() and ri:GetLeft() > li:GetRight(), "the results' frame: under every row, right of the lists")
check(math.abs(ri:GetBottom() - li:GetBottom()) < 1, "its bottom level with the lists'")
check(ri:GetFrameLevel() < r1:GetFrameLevel() and f.empty:GetParent():GetFrameLevel() > ri:GetFrameLevel(), "the rows and the hint drawn over it")

out("== clear of the portrait, each row inside the window, a scroll bar beside each list")
local fl, fr = f:GetLeft(), f:GetRight()
check(f.SearchLabel:GetLeft() - fl >= 76, "the search's label clear of the auction house's portrait (where Auctionator puts its own): "
  .. (f.SearchLabel:GetLeft() - fl))
check(f.Star:GetRight() <= fr - 12, "the search's row inside the window")
local _, fy = f.Full:GetCenter()
local _, py = f.MaxPrice[3]:GetCenter()
check(math.abs(fy - py) < 1 and f.Full:GetLeft() > f.MaxPrice[3]:GetRight() + 10 and f.Full:GetRight() <= fr - 11,
  "the full scan at the right of the price row")
local _, wy = f.windows[1]:GetCenter()
local _, sly = f.Slider:GetCenter()
check(wy > sly and sly > py and py > select(2, f.Go:GetCenter()), "the rows in order: the window, the share, the prices, then Start")
check(f.Mode:GetRight() <= fr - 12 and f.Sound:GetRight() <= fr - 12, "the window's and the share's rows inside it")
local rb, lb = f.ResultsBar, f.ListBar
check(rb and rb:GetLeft() > r1:GetRight() and rb.Up:GetRight() <= ri:GetRight() and rb.Up:GetTop() <= ri:GetTop()
  and rb.Down:GetBottom() >= ri:GetBottom(), "the results' scroll bar: on the rows' right, in the dark frame")
check(lb and lb:GetLeft() > f.listRows[1]:GetRight() and lb.Up:GetRight() <= li:GetRight() and lb.Down:GetBottom() >= li:GetBottom(),
  "the lists' too")
check(not rb.Up:IsEnabled() and not rb.Down:IsEnabled() and not rb:GetThumbTexture():IsShown(), "nothing more to see: its arrows off, no knob")

out("== a search naming an item")
f.SearchBox:SetText("Linen Cloth")
f.SearchBox._scripts.OnEnterPressed(f.SearchBox)
check(Sn.term == "Linen Cloth" and sent == 1 and lastQuery.searchString == "Linen Cloth", "Enter: a browse for it")
check(lastQuery.sorts == Auctionator.Constants.ShoppingSorts, "sent as Auctionator's Shopping sends it")
check(Sn.Recents()[1] == "Linen Cloth", "among the recent searches")
Pass({ R(2589, 95, 20), R(4306, 50, 3) })
local rows = Rows()
check(#rows == 2 and not Sn.waiting and Sn.passes == 1, "once, all it found listed (not only the deals): " .. #rows)
check(rows[1].deal.result.itemKey.itemID == 2589 and rows[1].cells.off:GetText():find("-5 %", 1, true) and not rows[1].deal.deal,
  "Linen Cloth 5 % under (no deal, grey): " .. rows[1].cells.off:GetText())
check(rows[2].cells.ref:GetText():find("-", 1, true) ~= nil, "no usual price known: a dash")
check(played == 0, "no deal: no sound")
check(f.Status:GetText():find("Sniping: Linen Cloth", 1, true) ~= nil, "the status: what it snipes")
Run()
check(sent == 1, "not started: one search, no other pass")
check(f.listRows[1]:IsShown() and f.listRows[1].term == "Linen Cloth" and f.listRows[1].selected:IsShown(), "the recent search listed, the one shown")

out("== Auctionator's Search Options")
f.More._scripts.OnClick(f.More)
check(dialog and dialog:IsShown() and dialog.title == "Extended Search Options" and dialog.itemString == "Linen Cloth", "its dialog, made from its own template, with the search")
local term = '"Wool Cloth";;;;;;;;;0.1;;#;;'
dialog.onFinished(term)
check(Sn.term == term and f.SearchBox:GetText() == '"Wool Cloth"' and f.CurrentTerm() == term, "the box shows its name, the options kept")
check(sent == 2 and lastQuery.searchString == "Wool Cloth" and Sn.passes == 0 and next(Sn.deals) == nil, "searched at once, the last search's list let go")
Pass({ R(2592, 700, 5), R(2593, 300, 2) })
rows = Rows()
check(#rows == 1 and rows[1].deal.result.itemKey.itemID == 2592 and rows[1].deal.deal, "exact: Wool Cloth alone (not the Bolt), a deal (50 % under)")
check(played == 1, "a new deal: heard")
Sn.Search(term, false)
Pass({ R(2592, 1200, 5) })
check(#Rows() == 0 and f.empty:GetText():find("Nothing found", 1, true), "over its highest price (10 silver): gone; said so")
Sn.Search(term, false)
Pass({ R(2592, 990, 5) })
rows = Rows()
check(#rows == 1 and not rows[1].deal.deal and played == 2, "under its highest price, no deal: listed and heard (the price asked for)")

out("== the options the browse carries; item level checked here")
Sn.Search("sword;Weapon;20;;;;;;;;3;#;;", false)
check(lastQuery.itemClassFilters[1] and lastQuery.itemClassFilters[1].classID == 2 and lastQuery.filters[1] == 13, "item class and rarity: in the browse")
Pass({ R(2488, 2000, 1, 15), R(2488, 2000, 1, 25) })
rows = Rows()
check(#rows == 1 and rows[1].deal.result.itemKey.itemLevel == 25 and rows[1].deal.deal, "item level 20 at least: the 25 alone (a deal)")

out("== the favourites")
f.ShowTerm("Linen Cloth")
check(f.Star.on == false, "Linen Cloth: not a favourite")
f.Star._scripts.OnClick(f.Star)
check(Sn.IsFavourite("Linen Cloth") and f.Star.on and f.Star.icon._atlas == "auctionhouse-icon-favorite", "the star: a favourite (the star lit)")
f.ListTabs[2]._scripts.OnClick(f.ListTabs[2])
check(ns.SniperGet("view") == "favourites" and f.listRows[1].term == "Linen Cloth" and not f.listRows[1].star:IsShown(), "its tab: Linen Cloth")
f.listRows[1]._scripts.OnEnter(f.listRows[1])
check(tooltipTerm == "Linen Cloth", "its tooltip: Auctionator's (each option)")
f.listRows[1]._scripts.OnLeave(f.listRows[1])
local before = sent
f.listRows[1]._scripts.OnClick(f.listRows[1])
check(Sn.term == "Linen Cloth" and sent == before + 1 and f.SearchBox:GetText() == "Linen Cloth", "a click: that search, at once")
f.listRows[1].delete._scripts.OnClick(f.listRows[1].delete)
check(not Sn.IsFavourite("Linen Cloth") and not f.listRows[1]:IsShown() and f.listEmpty:GetText():find("No favourite", 1, true), "deleted")
f.ListTabs[1]._scripts.OnClick(f.ListTabs[1])
local recentRow
for _, row in ipairs(f.listRows) do if row.term == term then recentRow = row end end
check(recentRow and recentRow.star:IsShown(), "the recent searches: the star on each")
recentRow.star._scripts.OnClick(recentRow.star)
check(Sn.IsFavourite(term), "its star: among the favourites")
recentRow.delete._scripts.OnClick(recentRow.delete)
local still = false
for _, t in ipairs(Sn.Recents()) do if t == term then still = true end end
check(not still and Sn.IsFavourite(term), "deleted from the recent ones (still a favourite)")
for i = 1, 40 do Sn.Remember("item " .. i) end
Sn.Remember("item 5")
check(#Sn.Recents() == 30 and Sn.Recents()[1] == "item 5" and Sn.Recents()[2] == "item 40", "30 kept, the last first, none twice")

out("== completed from the recent searches")
Sn.Remember("Linen Cloth")
f.SearchBox:SetText("")
f.SearchBox.prev = nil
M.Type(f.SearchBox, "lin")
check(f.SearchBox:GetText() == "Linen Cloth" and f.SearchBox._cursor == 3 and f.SearchBox._highlighted, "\"lin\": Linen Cloth, the rest highlighted")

out("== cleared: the whole auction house, the deals only")
f.Clear._scripts.OnClick(f.Clear)
check(f.SearchBox:GetText() == "" and f.CurrentTerm() == "", "the box empty")
f.Search._scripts.OnClick(f.Search)
check(Sn.term == "" and lastQuery.searchString == "" and #lastQuery.itemClassFilters == 0, "the whole auction house")
Pass({ R(2589, 95, 20), R(2592, 700, 5) })
rows = Rows()
check(#rows == 1 and rows[1].deal.result.itemKey.itemID == 2592, "the deals only, as before")
check(f.Status:GetText():find("the whole auction house", 1, true) ~= nil, "the status says so")

out("== started on a search: its passes")
f.ShowTerm("Linen Cloth")
f.Search._scripts.OnClick(f.Search)
Pass({ R(2589, 95, 20) })
f.Go._scripts.OnClick(f.Go)
local n = sent
check(Sn.running and lastQuery.searchString == "Linen Cloth", "Start sniping: Linen Cloth's browse")
Pass({ R(2589, 50, 20) })
check(played >= 3 and Rows()[1].deal.deal, "Linen Cloth at half its price: a deal, heard")
Run()
check(sent > n and lastQuery.searchString == "Linen Cloth", "after the pause: Linen Cloth again")
f.Go._scripts.OnClick(f.Go)
Pass({})
Run()

out("== gone from the auction house: out of the list; one pass waiting at a time")
Sn.Search("Linen Cloth", false)
Pass({ R(2589, 95, 20), R(4306, 50, 3) })
check(#Rows() == 2, "two found")
Sn.Search("Linen Cloth", false)
Pass({ R(2589, 95, 20) })
check(#Rows() == 1 and Sn.seen["4306:0:0:0"] == nil, "the next pass without one: it is gone from the list")
f.Go._scripts.OnClick(f.Go)
Pass({ R(2589, 95, 20) })
local pending = #(M.timers or {})
Sn.Search("Linen Cloth", false) -- (searched during the pause)
Pass({ R(2589, 95, 20) })
local before2 = sent
M.RunTimer()
Pass({ R(2589, 95, 20) })
M.RunTimer()
check(sent == before2 + 1, "a search during the pause: still one pass after it, not two (" .. (sent - before2) .. ", " .. pending .. " waiting before)")
f.Go._scripts.OnClick(f.Go)
Pass({})
Run()

out("== an exact search: the item's name come later")
local hidden = true
local keyInfo, itemInfo = C_AuctionHouse.GetItemKeyInfo, C_Item.GetItemInfo
C_AuctionHouse.GetItemKeyInfo = function(k) if hidden and k.itemID == 4306 then return nil end return keyInfo(k) end
C_Item.GetItemInfo = function(x) if hidden and x == 4306 then return nil end return itemInfo(x) end
Sn.Search('"Silk Cloth"', false)
Pass({ R(4306, 50, 3) })
check(#Rows() == 0, "its name not known yet: not listed")
hidden = false
M.Fire("ITEM_KEY_ITEM_INFO_RECEIVED", 4306)
Run()
check(#Rows() == 1 and Rows()[1].deal.result.itemKey.itemID == 4306, "its name come: listed")
C_AuctionHouse.GetItemKeyInfo, C_Item.GetItemInfo = keyInfo, itemInfo

out("== an item shift-clicked")
local count = sent
Sn.Linked("|cffffffff|Hitem:2589::::::::|h[Linen Cloth]|h|r")
check(Sn.term == '"Linen Cloth"' and f.SearchBox:GetText() == '"Linen Cloth"' and sent == count + 1, "its name, an exact search, sniped")
local chat = CreateFrame("EditBox", "ChatFrame1EditBox", UIParent)
chat:SetFocus()
Sn.Linked("|cffffffff|Hitem:2592::::::::|h[Wool Cloth]|h|r")
check(Sn.term == '"Linen Cloth"', "being typed into a chat line: left alone")
chat:ClearFocus()
f:Hide()
Sn.Linked("|cffffffff|Hitem:2592::::::::|h[Wool Cloth]|h|r")
check(Sn.term == '"Linen Cloth"', "the tab hidden: left alone")

f:Show()
out("== many listed: scrolled by the bar, its arrows, the wheel")
for id = 5001, 5030 do names[id] = "Linen Cloth " .. id end
local many = {}
for id = 5001, 5030 do many[#many + 1] = R(id, 100 + id % 7, 1) end
Sn.Search("Linen Cloth", false)
Pass(many)
local list, rb = Sn.Sorted(), f.ResultsBar
local lo, hi = rb:GetMinMaxValues()
check(#list == 30 and lo == 0 and hi == 30 - #f.rows and rb:GetThumbTexture():IsShown(), "30 listed, 12 shown: the bar goes to 18, its knob shown")
check(not rb.Up:IsEnabled() and rb.Down:IsEnabled(), "at the top: up off, down on")
rb.Down._scripts.OnClick(rb.Down)
check(f.offset == 3 and f.rows[1].deal == list[4], "down: 3 rows on")
rb:SetValue(10)
check(f.offset == 10 and f.rows[1].deal == list[11] and rb.Up:IsEnabled(), "its knob dragged: there")
f.Wheel._scripts.OnMouseWheel(f.Wheel, -1)
check(f.offset == 13 and rb:GetValue() == 13, "the wheel over the results: the bar follows")
rb._scripts.OnMouseWheel(rb, -1)
check(f.offset == 16, "the wheel over the bar")
rb:SetValue(99)
check(f.offset == 18 and f.rows[#f.rows].deal == list[30] and not rb.Down:IsEnabled(), "to the end: the last shown, down off")
rb.Up._scripts.OnClick(rb.Up)
check(f.offset == 15, "up: 3 rows back")
Sn.Search("Linen Cloth", false)
check(f.offset == 0, "a new search: its results from the top")
Sn.Search("Wool Cloth", false)
Pass({ R(2592, 50, 1) })
check(#Sn.Sorted() == 1 and f.offset == 0 and not rb.Up:IsEnabled() and not rb.Down:IsEnabled(), "another search, one found: back at the top, the arrows off ("
  .. #Sn.Sorted() .. " listed, offset " .. f.offset .. ")")
out("== the recent searches: the same")
for i = 1, 20 do Sn.Remember("Term " .. i) end
local lb = f.ListBar
Sn.RefreshLists()
local _, lhi = lb:GetMinMaxValues()
local recents = Sn.Recents()
check(lhi == #recents - #f.listRows and lb.Down:IsEnabled(), "more than the list shows: its bar goes to " .. lhi)
lb.Down._scripts.OnClick(lb.Down)
check(f.listOffset == 3 and f.listRows[1].term == recents[4], "down: 3 on")
lb:SetValue(lhi)
check(f.listRows[#f.listRows].term == recents[#recents] and not lb.Down:IsEnabled(), "to the end: the oldest shown")

out("")
out(fails .. " failure(s)")
