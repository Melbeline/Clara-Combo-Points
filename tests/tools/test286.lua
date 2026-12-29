-- An item shift-clicked from the chat into Auctionator's Shopping tab (AuctionatorLinks.lua): the chat's item links
-- asked of the game as they come; one clicked before its name came (Auctionator then searched the whole link, its
-- brackets with it): once the name comes, searched again with the name in quotes, the wrong recent search taken out;
-- its name there already, or linked into a chat line, or the tab closed: left to Auctionator.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

ClaraComboPointsDB = { qol = { xtolevel = false } }
local filters = {}
ChatFrameUtil = ChatFrameUtil or {}
ChatFrameUtil.AddMessageEventFilter = function(event, fn) filters[event] = filters[event] or {}; table.insert(filters[event], fn) end
-- the game's item data: names known once loaded
local loaded, waiting, requests = {}, {}, {}
C_Item.RequestLoadItemDataByID = function(id) requests[#requests + 1] = id end
C_Item.GetItemInfo = function(link)
  local id = tonumber(tostring(link):match("item:(%d+)"))
  return id and loaded[id] or nil
end
Item = { CreateFromItemLink = function(_, link)
  local id = tonumber(link:match("item:(%d+)"))
  return { ContinueOnItemLoad = function(_, fn)
    if loaded[id] then fn() else waiting[id] = waiting[id] or {}; table.insert(waiting[id], fn) end
  end }
end }
local function Load(id, name) loaded[id] = name; for _, fn in ipairs(waiting[id] or {}) do fn() end waiting[id] = nil end
-- Auctionator: its Shopping tab, its own shift-click (the whole link when the name is not there), its recent searches
AUCTIONATOR_RECENT_SEARCHES = {}
local searches, terms = {}, {}
AuctionatorShoppingFrame = CreateFrame("Frame", "AuctionatorShoppingFrame", UIParent)
AuctionatorShoppingFrame.DoSearch = function(_, list) searches[#searches + 1] = list[1] end
AuctionatorShoppingFrame.SearchOptions = { SetSearchTerm = function(_, t) terms[#terms + 1] = t end }
Auctionator = { Shopping = { Recents = {
  Save = function(t)
    for i, v in ipairs(AUCTIONATOR_RECENT_SEARCHES) do if v == t then table.remove(AUCTIONATOR_RECENT_SEARCHES, i) break end end
    table.insert(AUCTIONATOR_RECENT_SEARCHES, 1, t)
  end,
  DeleteEntry = function(t)
    for i, v in ipairs(AUCTIONATOR_RECENT_SEARCHES) do if v == t then table.remove(AUCTIONATOR_RECENT_SEARCHES, i) return end end
  end } } }
ChatFrameUtil.InsertLink = function(text)
  local name = C_Item.GetItemInfo(text) or text
  local term = '"' .. name .. '"'
  AuctionatorShoppingFrame:DoSearch({ term }, {})
  AuctionatorShoppingFrame.SearchOptions:SetSearchTerm(term)
  Auctionator.Shopping.Recents.Save(term)
end

local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
if not ns.AuctionatorLinked then out("(not in this version)"); out(""); out("0 failure(s)"); return end
local function Timers() local n = 0 while M.timers and #M.timers > 0 and n < 30 do M.RunTimer(); n = n + 1 end end
Timers()
local SILK = "|cffffffff|Hitem:4305::::::::60:::::|h[Bolt of Silk Cloth]|h|r"
local MANA = "|cffffffff|Hitem:3827::::::::60:::::|h[Mana Potion]|h|r"

out("== the chat's item links: asked of the game as they come")
-- (every module's filters on that event, as the game runs them)
local function f(_, event, msg, who)
  local hide = false
  for _, fn in ipairs(filters[event] or {}) do hide = fn(nil, event, msg, who) or hide end
  return hide
end
check(filters.CHAT_MSG_PARTY_LEADER ~= nil and filters.CHAT_MSG_CHANNEL ~= nil, "filters on the party's lines (and the others')")
local hide = f(nil, "CHAT_MSG_PARTY_LEADER", "look: " .. SILK .. " and " .. MANA, "Emilia Fox")
check(not hide, "the line left as it is")
local function Asked(id) for _, v in ipairs(requests) do if v == id then return true end end end
local n0 = #requests
check(Asked(4305) and Asked(3827), "both items asked for")
f(nil, "CHAT_MSG_PARTY_LEADER", SILK, "Emilia Fox")
check(#requests == n0, "the same item: asked once")

out("== clicked before its name came: searched again with the name, once it comes")
AuctionatorShoppingFrame:Show()
ChatFrameUtil.InsertLink(SILK)
check(searches[1] == '"' .. SILK .. '"', "(Auctionator: the whole link)")
Load(4305, "Bolt of Silk Cloth"); Timers()
check(searches[2] == '"Bolt of Silk Cloth"' and terms[2] == '"Bolt of Silk Cloth"', "searched again: \"Bolt of Silk Cloth\"")
check(AUCTIONATOR_RECENT_SEARCHES[1] == '"Bolt of Silk Cloth"' and #AUCTIONATOR_RECENT_SEARCHES == 1, "the recent searches: the right one, the wrong one taken out")
check(ns:AuctionatorLinksReport():find("searched again", 1, true), ns:AuctionatorLinksReport())

out("== its name there already: left to Auctionator")
local n = #searches
ChatFrameUtil.InsertLink(SILK); Timers()
check(#searches == n + 1 and searches[#searches] == '"Bolt of Silk Cloth"', "one search, Auctionator's")

out("== linked into a chat line (a typing bar named): no search")
local bar = CreateFrame("EditBox", "ChatFrame1EditBox", UIParent)
M.focus = bar; bar._focus = true
n = #searches
ns.AuctionatorLinked(MANA); Load(3827, "Mana Potion"); Timers()
check(#searches == n, "nothing searched by Clara")
M.focus = nil; bar._focus = nil

out("== the tab closed: nothing")
loaded[3827] = nil
AuctionatorShoppingFrame:Hide()
n = #searches
ns.AuctionatorLinked(MANA); Load(3827, "Mana Potion"); Timers()
check(#searches == n, "nothing searched")
out("")
out(fails .. " failure(s)")
