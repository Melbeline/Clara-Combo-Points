local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - a reagent Shift-clicked in the professions window while the auction house is open searches in
-- both: the auction house (the game's search, or Auctionator's) and the professions window's own recipe search.
-- The game fills that recipe search only when nothing else took the link (Blizzard_Professions.lua,
-- Professions.HandleItemReagentLink, then TriggerReagentClickedEvent): with the auction house open, its search took
-- it, and the recipe list stayed as it was. The professions window alone: the game's own search, as before. The
-- chat's edit box (or the macros', or the communities') open: the link goes there, as the game does it, and nothing
-- else. Clara's own reagent rows (the sub-components under a recipe) do the same as the game's reagents.

local ADDON, ns = ...

local R = { hooked = false, last = "nothing yet" } -- (for /cl souris)
ns.ReagentSearchState = R

local function Visible(f)
  return f and f.IsVisible and f:IsVisible() or false
end

-- The auction house open: the game's (modern or old) or Auctionator's own window
local function AuctionShown()
  return Visible(AuctionHouseFrame) or Visible(AuctionFrame) or Visible(AuctionatorShoppingFrame) or false
end

-- A text box the game gives the link to first (ChatFrameUtil.InsertLink): the macros', the communities' chat, the chat
local function Typing()
  if MacroFrameText and MacroFrameText.HasFocus and MacroFrameText:HasFocus() then return true end
  local community = CommunitiesFrame and CommunitiesFrame.ChatEditBox
  if community and community.HasFocus and community:HasFocus() then return true end
  local get = ChatFrameUtil and ChatFrameUtil.GetActiveWindow
  return (get and get()) ~= nil
end

local function NameOf(link)
  if type(link) ~= "string" or not link:find("item:", 1, true) then return nil end
  local name = C_Item and C_Item.GetItemInfo and C_Item.GetItemInfo(link)
  if type(name) ~= "string" or name == "" then name = link:match("|h%[(.-)%]|h") end
  return name
end

-- The professions window's recipe search filled with the reagent's name. handled: the game (or an addon) already
-- took the link; then only while the auction house is open, the search that took it being the auction house's.
function ns.ReagentSearch(link, handled)
  if not (IsModifiedClick and IsModifiedClick("CHATLINK")) then return end
  local page = Visible(ProfessionsFrame) and ProfessionsFrame.CraftingPage
  local box = page and page.RecipeList and page.RecipeList.SearchBox
  if not (box and Visible(page)) then return end
  if handled and not AuctionShown() then return end
  if Typing() then R.last = "the link went to a text box"; return end
  local name = NameOf(link)
  if not name then return end
  if box:GetText() ~= name then box:SetText(name) end
  R.last = name .. (handled and " (the auction house open)" or "")
  return true
end

local function Setup()
  if R.hooked or not (Professions and type(Professions.HandleItemReagentLink) == "function") then return end
  R.hooked = true
  hooksecurefunc(Professions, "HandleItemReagentLink", function(link)
    if AuctionShown() then ns.ReagentSearch(link, true) end
  end)
end
if EventUtil and EventUtil.ContinueOnAddOnLoaded then
  EventUtil.ContinueOnAddOnLoaded("Blizzard_ProfessionsTemplates", Setup)
end

function ns:ReagentSearchReport()
  return ("reagent search: hooked %s, the auction house open %s, last: %s"):format(tostring(R.hooked),
    tostring(AuctionShown()), R.last)
end
