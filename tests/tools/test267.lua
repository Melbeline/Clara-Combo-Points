-- Poisons put on in one click (Poisons.lua, rogues only): in the bags, a secure button over each poison (left click: the
-- main hand, right click: the off hand, "/use" it then "/use 16" or "/use 17"), none on other items, none for another
-- class, taken away as a fight starts and laid again after; in the professions window, on a Poisons recipe, two buttons
-- with its icon that make a macro of the character's for each hand when dragged (none in a fight); the auto-confirm for
-- poisons ticked by default, on its own; the window's profession tabs dragged: the profession's spell, the saved
-- professions' tab a macro.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
GetBuildInfo = function() return "1.60.1", "71427", "Dec 14 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false,
  leatrix = false, nodesight = false, wst = false, dynamiccam = false, dialogkey = false, xtolevel = false, minimapdrawer = false,
  classicui = false, tullarange = false, tooltipanchor = false, luna = false } }
local names = { [3776] = "Crippling Poison II", [99001] = "Numbing Poison", [3825] = "Elixir of Poison Resistance", [2589] = "Linen Cloth" }
local classes = { [99001] = { 0, 8 }, [3825] = { 0, 2 }, [2589] = { 7, 5 } }
C_Item = C_Item or {}
C_Item.GetItemNameByID = function(id) return names[id] end
C_Item.GetItemIconByID = function(id) return 1000 + id end
C_Item.GetItemInfoInstant = function(id) local c = classes[id] or { 0, 0 } return id, nil, nil, nil, nil, c[1], c[2] end
-- the bags: a bag window with four slots (a poison, a poison of Forever's own, an elixir, cloth)
local bagItems = { [1] = 3776, [2] = 99001, [3] = 3825, [4] = 2589 }
C_Container = C_Container or {}
C_Container.GetContainerItemInfo = function(bag, slot) if bag == 0 and bagItems[slot] then return { itemID = bagItems[slot] } end end
C_Container.GetContainerItemLink = function(bag, slot) return "|Hitem:" .. tostring(bagItems[slot]) .. "|h[x]|h" end
local picked = {}
C_Container.PickupContainerItem = function(bag, slot) picked[#picked + 1] = bag .. ":" .. slot end
NUM_CONTAINER_FRAMES = 1
ContainerFrame1 = CreateFrame("Frame", "ContainerFrame1", UIParent)
local slots = {}
for i = 1, 4 do
  local b = CreateFrame("Button", nil, ContainerFrame1)
  b:SetSize(37, 37); b:SetPoint("TOPLEFT", ContainerFrame1, "TOPLEFT", i * 40, -40)
  b:SetID(i)
  function b:GetBagID() return 0 end
  slots[i] = b
end
function ContainerFrame1:EnumerateValidItems() local i = 0 return function() i = i + 1 if slots[i] then return i, slots[i] end end end
function ContainerFrame1:UpdateItems() end
-- the professions window: a Poisons recipe (Crippling Poison II)
ProfessionsFrame = CreateFrame("Frame", "ProfessionsFrame", UIParent)
local page = CreateFrame("Frame", nil, ProfessionsFrame)
ProfessionsFrame.CraftingPage = page
page.CreateButton = CreateFrame("Button", nil, page)
page.CreateAllButton = CreateFrame("Button", nil, page); page.CreateAllButton:Hide()
local form = CreateFrame("Frame", nil, page)
form:SetSize(360, 480); form:SetPoint("CENTER")
page.SchematicForm = form
local recipe = 3420
function form:GetRecipeInfo() return { recipeID = recipe } end
function form:Init() end
function form:GetTransaction() return { IsRecipeType = function() return false end } end
function page:ValidateControls() end
C_TradeSkillUI = C_TradeSkillUI or {}
C_TradeSkillUI.GetTradeSkillLineForRecipe = function(id) return id == 3420 and 40 or 197 end
C_TradeSkillUI.GetRecipeOutputItemData = function(id) return { itemID = id == 3420 and 3776 or 2589 } end
-- macros
local macros, picks = {}, {}
function GetMacroIndexByName(name) for i, m in ipairs(macros) do if m.name == name then return i end end return 0 end
function CreateMacro(name, icon, body, perChar) macros[#macros + 1] = { name = name, icon = icon, body = body, char = perChar } return #macros end
function EditMacro(i, name, icon, body) macros[i] = { name = name, icon = icon, body = body, char = true } end
function PickupMacro(i) picks[#picks + 1] = i end
local said = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, t) said[#said + 1] = t end }
local replaced = {}
C_Item.ReplaceEnchant = function() replaced[#replaced + 1] = true end
function StaticPopup_Hide() end
function StaticPopup_Show() end

S.class = "ROGUE"; S.locale = "enUS"
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD", true, false)
M.Settle()
if not ns.PoisonsLay then out("(not in this version)"); out(""); out("0 failure(s)"); return end

out("== which items are poisons")
check(ns.IsPoisonItem(3776) and ns.IsPoisonItem(99001), "the game's (every rank) and Forever's own")
check(not ns.IsPoisonItem(3825) and not ns.IsPoisonItem(2589), "an elixir against poison, cloth: not")

out("== the bags: a secure button over each poison")
ContainerFrame1:Show()
ns.PoisonsLay()
local o1, o2, o3 = ns.PoisonOverlays[slots[1]], ns.PoisonOverlays[slots[2]], ns.PoisonOverlays[slots[3]]
check(o1 and o1:IsShown() and o1._secure, "over Crippling Poison II, secure")
check(o1 and o1:GetAttribute("type1") == "macro" and o1:GetAttribute("macrotext1") == "/use item:3776\n/use 16", "left click: on the main hand")
check(o1 and o1:GetAttribute("macrotext2") == "/use item:3776\n/use 17", "right click: on the off hand")
check(o2 and o2:IsShown() and o2:GetAttribute("macrotext1") == "/use item:99001\n/use 16", "Forever's own poison too")
check(not (o3 and o3:IsShown()) and not ns.PoisonOverlays[slots[4]], "none over the elixir and the cloth")
local l1, t1 = o1:GetLeft(), o1:GetTop()
check(l1 == slots[1]:GetLeft() and t1 == slots[1]:GetTop(), "laid over its slot")
o1:GetScript("OnDragStart")(o1)
check(picked[1] == "0:1", "dragged: the poison itself picked up")
out("== a fight: taken away as it starts, laid again after")
M.Fire("PLAYER_REGEN_DISABLED")
check(not o1:IsShown() and not o2:IsShown(), "taken away as the fight starts")
S.inCombat = true
bagItems[3] = 3776
M.Fire("BAG_UPDATE_DELAYED")
check(not (ns.PoisonOverlays[slots[3]] and ns.PoisonOverlays[slots[3]]:IsShown()), "in the fight: nothing laid")
S.inCombat = false
M.Fire("PLAYER_REGEN_ENABLED")
check(o1:IsShown() and ns.PoisonOverlays[slots[3]] and ns.PoisonOverlays[slots[3]]:IsShown(), "after it: laid again, the new one too")
out("== the bag closed: away")
ContainerFrame1:Hide()
check(not o1:IsShown(), "away with it")
ContainerFrame1:Show(); ns.PoisonsLay()

out("== the professions window: a Poisons recipe's two buttons")
M.Fire("ADDON_LOADED", "Blizzard_Professions")
if ns.EnchantConfirmSetup then ns.EnchantConfirmSetup() end
page:Show(); form:Show()
ns.PoisonsUpdateHands()
local mh, oh = ns.PoisonHandButtons[16], ns.PoisonHandButtons[17]
check(mh and mh:IsShown() and oh:IsShown() and mh.icon:GetTexture() == 4776, "shown, the poison's icon")
mh:GetScript("OnDragStart")(mh)
local m = macros[1]
check(m and m.name == "Crippling II MH" and m.char == true and m.icon == 4776, "dragged: a macro of the character's: " .. tostring(m and m.name))
check(m and m.body == "#showtooltip item:3776\n/use item:3776\n/use 16", "it puts the poison on the main hand")
check(picks[1] == 1, "on the cursor, to drop on a bar")
oh:GetScript("OnDragStart")(oh)
check(macros[2] and macros[2].name == "Crippling II OH" and macros[2].body:find("/use 17", 1, true), "the off hand's")
mh:GetScript("OnDragStart")(mh)
check(#macros == 2 and picks[3] == 1, "dragged again: the same macro")
S.inCombat = true
oh:GetScript("OnDragStart")(oh)
check(#picks == 3 and said[#said] and said[#said]:find("combat", 1, true), "in a fight: none, said")
S.inCombat = false
recipe = 3914
ns.PoisonsUpdateHands()
check(not mh:IsShown() and not oh:IsShown(), "another profession's recipe: away")
recipe = 3420
ns.PoisonsUpdateHands()

out("== auto-confirm for poisons: ticked by default, on its own")
check(ns:PoisonConfirm() and not ns:EnchantConfirm(), "poisons ticked, enchants not")
ns.EnchantConfirmAnswer("REPLACE_ENCHANT", "Sharpened (+3 Damage)", "Crippling Poison II")
check(#replaced == 1, "a poison over a sharpening stone: answered Yes")
ns.EnchantConfirmAnswer("REPLACE_ENCHANT", "Crippling Poison II", "Enchant Weapon - Fiery")
check(#replaced == 1, "an enchant: left (its own box unticked)")
local box = _G.ClaraEnchantConfirmBox
if box then
  page:ValidateControls()
  check(box:IsShown() and box.poison and box:GetChecked(), "the box on the Poisons recipe, ticked")
  box:SetChecked(false); box:GetScript("OnClick")(box)
  check(not ns:PoisonConfirm() and not ns:EnchantConfirm(), "unticked: the poisons' setting only")
end
ns.EnchantConfirmAnswer("REPLACE_ENCHANT", "Sharpened (+3 Damage)", "Crippling Poison II")
check(#replaced == 1, "unticked: left to the player")
ns:SetPoisonConfirm(true)

out("== the window's profession tabs dragged to a bar")
local SP = ns.SavedProfs
if SP and SP.DragTabs then
  local pickedBook = {}
  C_SpellBook = C_SpellBook or {}
  C_SpellBook.PickupSpellBookItem = function(i, bank) pickedBook[#pickedBook + 1] = i end
  Enum.SpellBookSpellBank = Enum.SpellBookSpellBank or { Player = 0 }
  local tab = CreateFrame("CheckButton", nil, ProfessionsFrame)
  tab.spellOffsetIndex = 11
  ProfessionsFrame.rightProfessionTabs = { tab }
  SP.DragTabs(ProfessionsFrame)
  tab:GetScript("OnDragStart")(tab)
  check(pickedBook[1] == 12, "a profession's tab: its spell picked up (" .. tostring(pickedBook[1]) .. ")")
  check(SP.TabMacro(), "the saved professions' tab: a macro")
  local last = macros[#macros]
  check(last.body == "/run ClaraComboPoints_SavedProfessions()" and last.name == ns.L.SPROF_MACRO, "it opens them: " .. tostring(last.body))
  check(type(ClaraComboPoints_SavedProfessions) == "function", "its function")
end

out("== another class: nothing in the bags")
for _, o in pairs(ns.PoisonOverlays) do o:Hide() end
S.class = "MAGE"
ns.PoisonsLay()
local any = false
for _, o in pairs(ns.PoisonOverlays) do any = any or o:IsShown() end
check(not any, "a mage: none")
for _, e in ipairs(M.luaErrors or {}) do out("  error: " .. tostring(e):sub(1, 200)) end
check(#(M.luaErrors or {}) == 0, "no error")
check(#(M.blockedAll or {}) == 0, "nothing refused (" .. tostring(M.blockedAll and M.blockedAll[1]) .. ")")
out("")
out(fails .. " failure(s)")
