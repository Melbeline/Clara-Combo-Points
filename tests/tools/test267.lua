-- Poisons (Poisons.lua, rogues only): the bags left to the game's own clicks; in the professions window, on a Poisons
-- recipe (its item a poison, or its profession Poisons as Forever tells it), two buttons
-- with its icon that make a macro of the character's for each hand when dragged (none in a fight); the auto-confirm for
-- poisons ticked by default, on its own, bottom left of the recipe; the hand buttons held: Clara's rows open, the poison
-- dropped there; the window's profession tabs dragged: the profession's spell, the saved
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
C_Item.GetItemSpell = function(id) if id == 3776 then return "Crippling Poison II", 3409 end end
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
-- (Forever has no GetTradeSkillLineForRecipe: a recipe known by the item it makes, or GetProfessionInfoByRecipeID)
C_TradeSkillUI.GetTradeSkillLineForRecipe = nil
C_TradeSkillUI.GetRecipeOutputItemData = function(id) return { itemID = id == 3420 and 3776 or id == 5555 and 5530 or 2589 } end
C_TradeSkillUI.GetProfessionInfoByRecipeID = function(id) return { professionID = (id == 3420 or id == 5555) and 40 or 197 } end
-- macros
local macros, picks = {}, {}
function GetMacroIndexByName(name) for i, m in ipairs(macros) do if m.name == name then return i end end return 0 end
function CreateMacro(name, icon, body, perChar) macros[#macros + 1] = { name = name, icon = icon, body = body, char = perChar } return #macros end
function EditMacro(i, name, icon, body) macros[i] = { name = name, icon = icon, body = body, char = true } end
function GetMacroInfo(i) local m = macros[i] if m then return m.name, m.icon, m.body end end
-- a macro on the cursor (M.cursorMacro), as the game's GetCursorInfo gives it
local baseCursor, baseClear = GetCursorInfo, ClearCursor
function GetCursorInfo() if M.cursorMacro then return "macro", M.cursorMacro end return baseCursor() end
function ClearCursor() local had = M.cursorMacro ~= nil; M.cursorMacro = nil; baseClear(); if had then M.Fire("CURSOR_CHANGED") end end
function PickupMacro(i) picks[#picks + 1] = i; M.cursorMacro = i; M.Fire("CURSOR_CHANGED") end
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
if not ns.PoisonMacro then out("(not in this version)"); out(""); out("0 failure(s)"); return end

out("== which items are poisons")
check(ns.IsPoisonItem(3776) and ns.IsPoisonItem(99001), "the game's (every rank) and Forever's own")
check(not ns.IsPoisonItem(3825) and not ns.IsPoisonItem(2589), "an elixir against poison, cloth: not")

out("== the bags: the game's own clicks, nothing of Clara's over them")
check(ns.PoisonOverlays == nil and ns.PoisonsLay == nil, "no button over the bags")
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
out("== held: Clara's rows open (edit mode), dropped on one: the poison there (left click main hand, right click off hand)")
check(ns.db.iconsLocked ~= false and ns:EditingIcons(), "the rows open for it, locked")
ns:LayoutIcons()
local rowsOf = {}
for _, f in ipairs(M.frames) do if f.hit and f.side then rowsOf[f.side .. f.k] = f end end
local row = rowsOf.below1
check(row and row:IsShown() and row.hit:IsShown(), "Bas 1 shown, its drop area")
ns.db.rows.below[1] = {}
row.hit._scripts.OnReceiveDrag(row.hit)
check(ns.db.rows.below[1][1] == "item:3776:16", "dropped: the main hand's poison on Bas 1 (" .. tostring(ns.db.rows.below[1][1]) .. ")")
check(M.cursorMacro == nil, "the cursor emptied")
oh:GetScript("OnDragStart")(oh)
check(ns:EditingIcons(), "the off hand's held: the rows open")
ns:LayoutIcons()
row.hit._scripts.OnReceiveDrag(row.hit)
local r = ns.db.rows.below[1]
check(#r == 2 and (r[1] == "item:3776:17" or r[2] == "item:3776:17"), "the off hand's too, next to it, not refused as the same")
local again = ns:AddIcon("below", 1, "item:3776:16")
check(not again, "the main hand's twice: refused")
ns:LayoutIcons()
local s1, s2 = row.slots[1], row.slots[2]
if s1.hand == 17 then s1, s2 = s2, s1 end
check(s1.item == 3776 and s1.hand == 16 and s2.hand == 17, "each icon its hand")
check(s1.handText:GetText() == "MH" and s2.handText:GetText() == "OH", "MH, OH on them (" .. tostring(s1.handText:GetText()) .. ")")
check(ns:SpellName("item:3776:17") == "Crippling Poison II", "its name the poison's")
out("== clicked on Clara's rows: the poison straight on its hand (a plain consumable for the game, as in Forever)")
ns:AddIcon("below", 1, "item:3776")
ns:SetIconsLocked(true)
ns.chatDrop = nil
M.Frame(0.1)
ns:LayoutIcons(); ns:UpdateVisibility()
ns:SyncClickers()
local byEntry = {}
for _, b in ipairs(ns:ClickButtons()) do if b:IsShown() and b.spell then byEntry[b.spell] = b end end
local bm, bo, bp = byEntry["item:3776:16"], byEntry["item:3776:17"], byEntry["item:3776"]
check(bm and bm:GetAttribute("type1") == "macro" and bm:GetAttribute("macrotext") == "/use item:3776\n/use 16"
  and bm:GetAttribute("macrotext2") == "/use item:3776\n/use 16", "the main hand's icon: either click on the main hand")
check(bo and bo:GetAttribute("macrotext") == "/use item:3776\n/use 17" and bo:GetAttribute("macrotext2") == "/use item:3776\n/use 17",
  "the off hand's: on the off hand")
check(bp and bp:GetAttribute("macrotext") == "/use item:3776\n/use 16" and bp:GetAttribute("macrotext2") == "/use item:3776\n/use 17",
  "the poison from the bags: left main hand, right off hand")
macros[9] = { name = "Mine", icon = 1, body = "/use item:3776" }
check(ns.PoisonMacroItem(9) == nil, "a macro of the player's own: not a poison's")
macros[9] = nil
ns.db.rows.below[1] = {}
ns:LayoutIcons()
oh:GetScript("OnDragStart")(oh)
check(macros[2] and macros[2].name == "Crippling II OH" and macros[2].body:find("/use 17", 1, true), "the off hand's")
mh:GetScript("OnDragStart")(mh)
check(#macros == 2 and picks[#picks] == 1, "dragged again: the same macro")
local n = #picks
S.inCombat = true
oh:GetScript("OnDragStart")(oh)
check(#picks == n and said[#said] and said[#said]:find("combat", 1, true), "in a fight: none, said")
S.inCombat = false
recipe = 3914
ns.PoisonsUpdateHands()
check(not mh:IsShown() and not oh:IsShown(), "another profession's recipe: away")
out("== a Poisons recipe whose item is not known as a poison: its profession tells")
names[5530] = "Blinding Powder"; classes[5530] = { 7, 0 }
recipe = 5555
ns.PoisonsUpdateHands()
check(mh:IsShown() and mh.item == 5530, "shown: the Poisons profession's")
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
  local pt, rel, rpt = box:GetPoint(1)
  check(pt == "BOTTOMLEFT" and rel == form and rpt == "BOTTOMLEFT", "bottom left of the recipe, on the Track Recipe row")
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

out("== another class: no buttons")
S.class = "MAGE"
ns.PoisonsUpdateHands()
check(not mh:IsShown(), "a mage: none")
check(ns:PoisonsReport():find("poisons:", 1, true), "its /cl souris line")
for _, e in ipairs(M.luaErrors or {}) do out("  error: " .. tostring(e):sub(1, 200)) end
check(#(M.luaErrors or {}) == 0, "no error")
check(#(M.blockedAll or {}) == 0, "nothing refused (" .. tostring(M.blockedAll and M.blockedAll[1]) .. ")")
out("")
out(fails .. " failure(s)")
