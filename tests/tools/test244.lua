-- A reagent Shift-clicked in the professions window (ReagentSearch.lua), on a copy of the game's code
-- (Blizzard_Professions.lua: HandleItemReagentLink, HandleFixedReagentLink, TriggerReagentClickedEvent; the crafting
-- page's OnReagentClicked; ChatFrameUtil.InsertLink's order: the chat, then the auction house): the professions window
-- alone searches its recipes (the game's, as before); the auction house open too (the game's in its Buy tab, or
-- Auctionator taking the link): both search; the chat's edit box open: the link in the chat, nothing else; a click
-- without Shift: nothing; Clara's own reagent rows do the same; the line in /cl souris.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "71427", "Dec 14 2026", 16001 end
ClaraComboPointsDB = { qol = { nodesight = false, classicui = false, doesitdie = false, whatstraining = false,
  enhancedraidframes = false, names = false, lfgforever = false, buyemall = false, leatrix = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, mail = false, tullarange = false, tooltipanchor = false,
  money = false, prices = false, sniper = false, whocooldown = false, idtip = false, soloraidframe = false,
  enemycasts = false, fishing = false, unitscan = false, reverseengineering = false, xptext = false, luna = false } }

local NAMES = { [2589] = "Linen Cloth", [2318] = "Light Leather" }
local function Link(id) return "|cffffffff|Hitem:" .. id .. "::::::::60:::::|h[" .. NAMES[id] .. "]|h|r" end
C_Item = C_Item or {}
C_Item.GetItemInfo = function(x)
  local id = type(x) == "number" and x or tonumber(tostring(x):match("item:(%d+)"))
  return NAMES[id]
end
function IsModifiedClick(what) return (what == nil or what == "CHATLINK") and M.shift == true end

-- the chat's edit box (the active window while typing)
local chatText, active = "", nil
local chatBox = CreateFrame("EditBox", "ChatFrame1EditBox", UIParent)
function chatBox:Insert(t) chatText = chatText .. t end
ChatFrameUtil = ChatFrameUtil or {}
ChatFrameUtil.GetActiveWindow = function() return active end

-- the auction house (the game's: SetSearchText takes it in its Buy tab only)
AuctionHouseFrame = CreateFrame("Frame", "AuctionHouseFrame", UIParent); AuctionHouseFrame:Hide()
AuctionHouseFrame.buyTab = true
local ahSearch = nil
function AuctionHouseFrame:SetSearchText(t) if self.buyTab then ahSearch = t; return true end return false end
-- Auctionator: its own search when its tab is shown, the link taken (InsertLink answering true)
local auctionator, auctionatorSearch = false, nil

-- ChatFrameUtil.InsertLink, in the game's order (ChatFrameUtilOverrides.lua)
function ChatFrameUtil.InsertLink(text)
  if not text then return false end
  if ProfessionsFrame and ProfessionsFrame.CraftingPage.RecipeList.SearchBox:HasFocus() then
    ProfessionsFrame.CraftingPage.RecipeList.SearchBox:SetText(C_Item.GetItemInfo(text)); return true
  end
  if active then active:Insert(text); return true end
  if AuctionHouseFrame:IsVisible() then
    if auctionator then auctionatorSearch = C_Item.GetItemInfo(text); return true end
    if AuctionHouseFrame:SetSearchText(C_Item.GetItemInfo(text)) then return true end
  end
  return false
end
function HandleModifiedItemClick(link)
  if not link then return false end
  if IsModifiedClick("CHATLINK") and ChatFrameUtil.InsertLink(link) then return true end
  return false
end

-- the professions window: its crafting page, its recipe search (and the event the game sends when nothing took it)
ProfessionsFrame = CreateFrame("Frame", "ProfessionsFrame", UIParent); ProfessionsFrame:Hide()
local page = CreateFrame("Frame", nil, ProfessionsFrame); ProfessionsFrame.CraftingPage = page
page.RecipeList = CreateFrame("Frame", nil, page)
page.RecipeList.SearchBox = CreateFrame("EditBox", nil, page.RecipeList)
local box = page.RecipeList.SearchBox
local gameEvents = 0
Professions = {}
function Professions.HandleItemReagentLink(link)
  if not HandleModifiedItemClick(link) then return false, link end
  return true, link
end
function Professions.TriggerReagentClickedEvent(link)
  if not link then return end
  gameEvents = gameEvents + 1
  box:SetText(C_Item.GetItemInfo(link)) -- (the crafting page's OnReagentClicked: the reagent's name)
end
function Professions.HandleFixedReagentLink(id)
  local link = Link(id)
  local handled = Professions.HandleItemReagentLink(link)
  if not handled then Professions.TriggerReagentClickedEvent(link) end
end
local function Reset() box:SetText(""); ahSearch, auctionatorSearch, chatText = nil, nil, ""; gameEvents = 0 end

local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
M.Fire("ADDON_LOADED", "Blizzard_ProfessionsTemplates")
check(ns.ReagentSearchState and ns.ReagentSearchState.hooked, "the game's reagent link hooked once its professions code loads")

out("== the professions window alone: its own search, as before")
ProfessionsFrame:Show(); M.shift = true; Reset()
Professions.HandleFixedReagentLink(2589)
check(box:GetText() == "Linen Cloth" and gameEvents == 1, "Shift-click Linen Cloth: the recipe search (the game's) " .. tostring(box:GetText()))

out("== the auction house open (the game's Buy tab): both search")
AuctionHouseFrame:Show(); Reset()
Professions.HandleFixedReagentLink(2318)
check(ahSearch == "Light Leather", "the auction house searches Light Leather")
check(gameEvents == 0, "the game itself left the recipe search alone (the link taken)")
check(box:GetText() == "Light Leather", "and the recipe search too: " .. tostring(box:GetText()))

out("== Auctionator's tab: both search")
auctionator = true; Reset()
Professions.HandleFixedReagentLink(2589)
check(auctionatorSearch == "Linen Cloth" and ahSearch == nil, "Auctionator searches Linen Cloth")
check(box:GetText() == "Linen Cloth", "and the recipe search too")

out("== the auction house in another tab (the game's Sell tab, no Auctionator): the game's own recipe search")
auctionator = false; AuctionHouseFrame.buyTab = false; Reset()
Professions.HandleFixedReagentLink(2318)
check(gameEvents == 1 and box:GetText() == "Light Leather", "the recipe search, once by the game")
AuctionHouseFrame.buyTab = true

out("== the chat's edit box open: the link in the chat, nothing else")
active = chatBox; Reset()
Professions.HandleFixedReagentLink(2589)
check(chatText:find("Linen Cloth", 1, true) ~= nil, "the link in the chat")
check(ahSearch == nil and box:GetText() == "", "no search in the auction house nor the recipes")
active = nil

out("== the link handled without Shift (the auction house open): Clara adds nothing")
M.shift = false; AuctionHouseFrame:Show(); Reset()
Professions.HandleItemReagentLink(Link(2589))
check(box:GetText() == "" and ahSearch == nil, "nothing searched")
M.shift = true

out("== the professions window closed (the auction house open): the recipe search untouched")
ProfessionsFrame:Hide(); Reset()
Professions.HandleItemReagentLink(Link(2318))
check(ahSearch == "Light Leather" and box:GetText() == "", "the auction house only")
ProfessionsFrame:Show()

out("== Clara's own reagent rows: as the game's")
check(type(ns.ReagentSearch) == "function", "ns.ReagentSearch there")
Reset()
local handled = HandleModifiedItemClick(Link(2589)); ns.ReagentSearch(Link(2589), handled)
check(ahSearch == "Linen Cloth" and box:GetText() == "Linen Cloth", "the auction house open: both")
AuctionHouseFrame:Hide(); Reset()
handled = HandleModifiedItemClick(Link(2318)); ns.ReagentSearch(Link(2318), handled)
check(box:GetText() == "Light Leather", "the professions window alone: the recipe search")

local line = ns:ReagentSearchReport()
check(line:find("reagent search: hooked true", 1, true) ~= nil, "in /cl souris: " .. line)
out(fails == 0 and "ALL OK" or (fails .. " FAILED"))
