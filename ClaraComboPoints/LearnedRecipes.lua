-- Clara Combo Points - a recipe just learned opened from its chat line: "You have learned how to create a new item:
-- Seasoned Wolf Kabob." The recipe's name in it becomes a link of Clara's (in the line's own color, as it was); a double
-- left click on it opens that recipe in its profession's window (the game's C_TradeSkillUI.OpenRecipe, as the game's
-- recipe tracker does), any profession. One click alone does nothing. Always on.
-- The recipe is known by the game's NEW_RECIPE_LEARNED (its number, whatever the line's language), else by its name.

local ADDON, ns = ...

local issecret = issecretvalue or function() return false end
local PREFIX = "addon:" .. ADDON .. ":recipe:"
local DOUBLE = 0.5 -- (seconds between the two clicks of a double click)

local byName = {}  -- a recipe learned this session, by its name (folded): its number
local lastClick    -- { link, when }

local function Fold(s)
  if ns.SearchKey then return ns:SearchKey(tostring(s or "")) end
  return tostring(s or ""):lower()
end

-- The game's line in the client's language, as a pattern (its name caught)
local pattern
do
  local text = type(ERR_LEARN_RECIPE_S) == "string" and ERR_LEARN_RECIPE_S or "You have learned how to create a new item: %s."
  local escaped = text:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
  pattern = "^" .. escaped:gsub("%%%%s", "(.+)") .. "$"
end

-- A recipe's names as the line may give them: its spell's, its recipe's, the item it makes
local function Remember(id)
  if type(id) ~= "number" or issecret(id) then return end
  local names = {}
  if C_Spell and C_Spell.GetSpellName then names[#names + 1] = C_Spell.GetSpellName(id) end
  local api = C_TradeSkillUI
  if api and api.GetRecipeInfo then
    local ok, info = pcall(api.GetRecipeInfo, id)
    if ok and type(info) == "table" then names[#names + 1] = info.name end
  end
  if api and api.GetRecipeOutputItemData and C_Item and C_Item.GetItemNameByID then
    local ok, out = pcall(api.GetRecipeOutputItemData, id)
    local item = ok and type(out) == "table" and out.itemID
    if item then names[#names + 1] = C_Item.GetItemNameByID(item) end
  end
  for _, name in ipairs(names) do
    if type(name) == "string" and not issecret(name) and name ~= "" then byName[Fold(name)] = id end
  end
end
ns.LearnedRecipeRemember = Remember -- (for the tests)

-- The recipe of a name: one learned this session, else the player's spell of that name
local function Find(name)
  local id = byName[Fold(name)]
  if id then return id end
  if C_Spell and C_Spell.GetSpellInfo then
    local ok, info = pcall(C_Spell.GetSpellInfo, name)
    if ok and type(info) == "table" and type(info.spellID) == "number" then return info.spellID end
  end
end

-- The line: the recipe's name made a link of Clara's (its number when known now, else its name, found at the click)
local function Filter(_, _, message, ...)
  if type(message) ~= "string" or issecret(message) then return false end
  local what = message:match(pattern)
  if not what or what:find("|H", 1, true) then return false end -- (a line of another kind, or a link already)
  local name = what:gsub("%.$", "")
  local id = Find(name)
  local key = id and tostring(id) or ("n:" .. name:gsub(":", " "))
  local start, stop = message:find(name, 1, true)
  if not start then return false end
  local linked = message:sub(1, start - 1) .. "|H" .. PREFIX .. key .. "|h" .. name .. "|h" .. message:sub(stop + 1)
  return false, linked, ...
end
ns.LearnedRecipeFilter = Filter -- (for the tests)

-- The professions window open on the recipe's profession, the recipe in its list: picked there and the list scrolled to
-- it (as the window's own rows pick one; the game's OpenRecipe left the open window as it was)
local function PickInOpenWindow(id)
  local frame = ProfessionsFrame
  local page = frame and frame.IsShown and frame:IsShown() and frame.CraftingPage
  local list = page and page.IsShown and page:IsShown() and page.RecipeList
  local api = C_TradeSkillUI
  if not (list and type(list.SelectRecipe) == "function" and api and api.GetRecipeInfo) then return false end
  local okInfo, info = pcall(api.GetRecipeInfo, id)
  if not (okInfo and type(info) == "table") then return false end
  local ok, data = pcall(list.SelectRecipe, list, info, true)
  if not (ok and data) then return false end -- (not in its list: another profession, or filtered out)
  if list.ScrollBox and list.ScrollBox.ScrollToElementData then
    pcall(list.ScrollBox.ScrollToElementData, list.ScrollBox, data, ScrollBoxConstants and ScrollBoxConstants.AlignCenter or nil)
  end
  return true
end

-- Opened in its profession's window: picked in the open window when it is there, else the game's own way
local function Open(id)
  local api = C_TradeSkillUI
  if not (api and type(id) == "number") then return false end
  if PickInOpenWindow(id) then return true end
  if api.OpenRecipe then return pcall(api.OpenRecipe, id) end
  return false
end

local function Clicked(link, button)
  if type(link) ~= "string" or link:sub(1, #PREFIX) ~= PREFIX then return end
  if button and button ~= "LeftButton" then return end
  local now = GetTime and GetTime() or 0
  if lastClick and lastClick.link == link and now - lastClick.at <= DOUBLE then
    lastClick = nil
    local key = link:sub(#PREFIX + 1)
    local id = tonumber(key) or Find(key:match("^n:(.+)$") or "")
    Open(id)
  else
    lastClick = { link = link, at = now }
  end
end
ns.LearnedRecipeClicked = Clicked -- (for the tests)

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event, arg)
  if event == "PLAYER_LOGIN" then
    pcall(self.RegisterEvent, self, "NEW_RECIPE_LEARNED")
    local AddFilter = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
    if AddFilter then AddFilter("CHAT_MSG_SYSTEM", Filter) end
    if EventRegistry and EventRegistry.RegisterCallback then
      EventRegistry:RegisterCallback("SetItemRef", function(_, link, _, button) Clicked(link, button) end, "ClaraLearnedRecipes")
    end
  elseif event == "NEW_RECIPE_LEARNED" then
    Remember(arg)
  end
end)
