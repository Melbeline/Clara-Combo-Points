-- A recipe just learned opened from its chat line (LearnedRecipes.lua): "You have learned how to create a new item:
-- Seasoned Wolf Kabob." its name made a link of Clara's (the line's own color kept); a double left click on it opens
-- the recipe in its profession's window (C_TradeSkillUI.OpenRecipe), any profession; one click alone, or a right
-- click, nothing; the recipe known by NEW_RECIPE_LEARNED, else by its name; other lines left alone.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
GetBuildInfo = function() return "1.60.1", "71427", "Dec 14 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false,
  leatrix = false, nodesight = false, wst = false, dynamiccam = false, dialogkey = false, xtolevel = false, minimapdrawer = false,
  classicui = false, tullarange = false, tooltipanchor = false, luna = false } }
ERR_LEARN_RECIPE_S = "You have learned how to create a new item: %s."
local spells = { [6413] = "Seasoned Wolf Kabob", [6414] = "Gooey Spider Cake", [7426] = "Enchant Chest - Minor Absorption" }
C_Spell = C_Spell or {}
C_Spell.GetSpellName = function(id) return spells[id] end
C_Spell.GetSpellInfo = function(name)
  for id, n in pairs(spells) do if n == name then return { spellID = id, name = n } end end
end
local opened = {}
C_TradeSkillUI = C_TradeSkillUI or {}
C_TradeSkillUI.OpenRecipe = function(id) opened[#opened + 1] = id end
local filters = {}
ChatFrameUtil = ChatFrameUtil or {}
local rawAdd = ChatFrameUtil.AddMessageEventFilter
ChatFrameUtil.AddMessageEventFilter = function(event, fn) filters[#filters + 1] = { event = event, fn = fn } if rawAdd then rawAdd(event, fn) end end
S.class = "HUNTER"; S.locale = "enUS"
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD", true, false)
M.Settle()
if not ns.LearnedRecipeFilter then out("(not in this version)"); out(""); out("0 failure(s)"); return end
local filter
for _, f in ipairs(filters) do if f.event == "CHAT_MSG_SYSTEM" and f.fn == ns.LearnedRecipeFilter then filter = f.fn end end
check(filter ~= nil, "its filter on the system lines")
local function Line(msg) local hide, changed = filter(nil, "CHAT_MSG_SYSTEM", msg, "", "") return hide, changed end
local now = 100
GetTime = function() return now end

out("== learned (the game's event first): the name a link to its number, the line as it was otherwise")
M.Fire("NEW_RECIPE_LEARNED", 6413)
local hide, line = Line("You have learned how to create a new item: Seasoned Wolf Kabob.")
check(hide == false and line == "You have learned how to create a new item: |Haddon:ClaraComboPoints:recipe:6413|hSeasoned Wolf Kabob|h.", "the link: " .. tostring(line))
local link = line:match("|H(.-)|h")
out("== one click: nothing; a second soon after: its recipe opened")
ns.LearnedRecipeClicked(link, "LeftButton")
check(#opened == 0, "one click: nothing")
now = now + 0.3
ns.LearnedRecipeClicked(link, "LeftButton")
check(opened[1] == 6413, "a double click: the recipe opened (" .. tostring(opened[1]) .. ")")
now = now + 5
ns.LearnedRecipeClicked(link, "LeftButton")
now = now + 2
ns.LearnedRecipeClicked(link, "LeftButton")
check(#opened == 1, "two clicks far apart: nothing")
ns.LearnedRecipeClicked(link, "RightButton"); now = now + 0.1; ns.LearnedRecipeClicked(link, "RightButton")
check(#opened == 1, "right clicks: nothing")
out("== no event before the line: known by its name at the click")
hide, line = Line("You have learned how to create a new item: Gooey Spider Cake.")
check(line and line:find("|Haddon:ClaraComboPoints:recipe:6414|h", 1, true), "found by its name: " .. tostring(line))
spells[9999] = nil
hide, line = Line("You have learned how to create a new item: Mystery Stew.")
local l2 = line and line:match("|H(.-)|h")
check(l2 == "addon:ClaraComboPoints:recipe:n:Mystery Stew", "not known yet: its name in the link: " .. tostring(l2))
spells[8888] = "Mystery Stew"
now = now + 10
ns.LearnedRecipeClicked(l2, "LeftButton"); now = now + 0.2; ns.LearnedRecipeClicked(l2, "LeftButton")
check(opened[2] == 8888, "found at the click: " .. tostring(opened[2]))
out("== other lines left alone")
hide, line = Line("You have learned a new ability: |cff71d5ff|Hspell:1784|h[Stealth]|h|r.")
check(hide == false and line == nil, "a spell learned: untouched")
hide, line = Line("You have learned how to create a new item: |cff71d5ff|Hspell:7426|h[Enchant Chest - Minor Absorption]|h|r.")
check(line == nil, "a link already: untouched")
out("== the professions window already open on its profession: the recipe picked there, the list scrolled to it")
C_TradeSkillUI.GetRecipeInfo = function(id) if id == 6413 or id == 8888 then return { recipeID = id, name = "R" .. id } end end
ProfessionsFrame = CreateFrame("Frame", "ProfessionsFrame", UIParent)
local page = CreateFrame("Frame", nil, ProfessionsFrame)
ProfessionsFrame.CraftingPage = page
local list = CreateFrame("Frame", nil, page)
page.RecipeList = list
local picked, scrolled = {}, {}
function list:SelectRecipe(info, scroll) if info.recipeID == 6413 then picked[#picked + 1] = { info.recipeID, scroll } return { recipeID = info.recipeID } end end
list.ScrollBox = { ScrollToElementData = function(_, data) scrolled[#scrolled + 1] = data.recipeID end }
ProfessionsFrame:Show(); page:Show()
local before = #opened
now = now + 10
ns.LearnedRecipeClicked(link, "LeftButton"); now = now + 0.3; ns.LearnedRecipeClicked(link, "LeftButton")
check(picked[1] and picked[1][1] == 6413 and picked[1][2] == true and scrolled[1] == 6413, "picked in the open window, scrolled to")
check(#opened == before, "the game's OpenRecipe not needed")
out("== open, the recipe not in its list (another profession, filtered out): the game's way")
now = now + 10
ns.LearnedRecipeClicked("addon:ClaraComboPoints:recipe:8888", "LeftButton"); now = now + 0.3
ns.LearnedRecipeClicked("addon:ClaraComboPoints:recipe:8888", "LeftButton")
check(opened[#opened] == 8888 and #opened == before + 1, "OpenRecipe asked")
ProfessionsFrame:Hide()
for _, e in ipairs(M.luaErrors or {}) do out("  error: " .. tostring(e):sub(1, 200)) end
check(#(M.luaErrors or {}) == 0, "no error")
out("")
out(fails .. " failure(s)")
