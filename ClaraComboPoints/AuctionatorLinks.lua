local C_Timer = ClaraTimerProxy or C_Timer; local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - an item shift-clicked from the chat into Auctionator's Shopping tab: its name alone, in quotes.
-- Auctionator asks the game for the item's name at once; an item the game has not loaded yet gives none, and Auctionator
-- then searches the whole link ("[Bolt of Silk Cloth]" with its brackets: nothing found). Clara changes nothing of
-- Auctionator's: (1) the items linked in the chat are asked of the game as they come, so their names are there by the
-- time they are clicked; (2) one clicked before its name came: once it comes, the search Auctionator made is made
-- again with the name (Auctionator's own calls, as its shift-click does), the wrong one taken out of its recent searches.

local ADDON, ns = ...

local issecret = issecretvalue or function() return false end
local RequestLoad = C_Item and C_Item.RequestLoadItemDataByID
local GetInfo = C_Item and C_Item.GetItemInfo
local what = "nothing yet"

-- (1) the chat's item links asked of the game
local asked = {} -- item ID -> true (asked once a session)
local function Prefetch(_, _, msg)
  if not RequestLoad or type(msg) ~= "string" or issecret(msg) then return false end
  local ok = pcall(function()
    if not msg:find("|Hitem:", 1, true) then return end
    for id in msg:gmatch("|Hitem:(%d+)") do
      id = tonumber(id)
      if id and not asked[id] then
        asked[id] = true
        RequestLoad(id)
      end
    end
  end)
  return false
end
local EVENTS = { "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID",
  "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", "CHAT_MSG_WHISPER",
  "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_BN_WHISPER", "CHAT_MSG_BN_WHISPER_INFORM", "CHAT_MSG_CHANNEL",
  "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER", "CHAT_MSG_COMMUNITIES_CHANNEL", "CHAT_MSG_LOOT" }
local AddFilter = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
if AddFilter then
  for _, event in ipairs(EVENTS) do AddFilter(event, Prefetch) end
end

-- (2) a link clicked before its name came
local function Shopping()
  local f = rawget(_G, "AuctionatorShoppingFrame")
  return f and f.IsVisible and f:IsVisible() and f.DoSearch and f.SearchOptions and f.SearchOptions.SetSearchTerm and f or nil
end

local function Name(link)
  if not GetInfo then return nil end
  local ok, name = pcall(GetInfo, link)
  return ok and type(name) == "string" and name ~= "" and name or nil
end

local function Again(link)
  local f = Shopping()
  local name = Name(link)
  if not (f and name) then what = "the name came, the Shopping tab closed meanwhile" return end
  local term = '"' .. name .. '"'
  local ok = pcall(function()
    f:DoSearch({ term }, {})
    f.SearchOptions:SetSearchTerm(term)
    local recents = rawget(_G, "Auctionator") and Auctionator.Shopping and Auctionator.Shopping.Recents
    if recents and recents.DeleteEntry and recents.Save then
      recents.DeleteEntry('"' .. link .. '"')
      recents.Save(term)
    end
  end)
  what = (ok and "searched again: " or "error searching again: ") .. term
end

local function Linked(text)
  if type(text) ~= "string" or issecret(text) or not text:find("item:", 1, true) then return end
  if not Shopping() then return end
  local focus = GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus()
  if focus and focus.GetName and focus:GetName() then return end -- (being linked in a chat line: not a search)
  if Name(text) then return end -- (its name there: Auctionator's own search is right)
  local item = Item and Item.CreateFromItemLink and Item:CreateFromItemLink(text)
  if not (item and item.ContinueOnItemLoad) then return end
  what = "waiting for the name of " .. (text:match("%[(.-)%]") or "?")
  item:ContinueOnItemLoad(function()
    if C_Timer and C_Timer.After then C_Timer.After(0, function() Again(text) end) else Again(text) end
  end)
end
if ChatFrameUtil and ChatFrameUtil.InsertLink then
  hooksecurefunc(ChatFrameUtil, "InsertLink", Linked)
elseif type(ChatEdit_InsertLink) == "function" then
  hooksecurefunc("ChatEdit_InsertLink", Linked)
end

ns.AuctionatorLinked = Linked -- (for its test)
function ns:AuctionatorLinksReport() return "Auctionator shift-click: " .. what end
