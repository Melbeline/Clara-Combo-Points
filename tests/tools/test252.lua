-- Saved professions (Modules/SavedProfs): a profession opened from a player's link (the game's window, linked) waits
-- for the Save button, right of the rank bar; saved, it is brought up to date by itself when opened again; the
-- player's own window is saved by itself. Its tab under the window's own: the page over the window, its title and
-- portrait, the other tabs unchecked; the game refreshing its tabs over the same window leaves it open, a tab clicked
-- closes it. The professions' icons (greyed: nobody), one profession: the Crafter name menu (the player's characters
-- first, Reverse Engineering's too), the rank bar, the recipes by category with a search and a star (none of the
-- player's characters knows it), a recipe's detail (its reagents, how many in the bags). Shift over an item: who
-- makes it. The cross deletes, asked first. The sync: a kind of its own, deletions carried.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

function UnitNameUnmodified(u) if u == "player" then return "Lola", "Moon" end end
local now = 1800000000
GetServerTime = function() return now end
time = function() return now end

-- the game's professions window (its tabs, its pages, its title and portrait)
local calls = {}
ProfessionsFrame = CreateFrame("Frame", "ProfessionsFrame", UIParent, "PortraitFrameTemplate")
local F = ProfessionsFrame
F:SetSize(750, 594); F:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 50, -100)
if not F.TitleContainer then
  F.TitleContainer = CreateFrame("Frame", nil, F)
  F.TitleContainer.TitleText = F.TitleContainer:CreateFontString(nil, "ARTWORK", "GameFontNormal")
end
if F.NineSlice and not F.NineSlice.TopEdge then F.NineSlice.TopEdge = F.NineSlice:CreateTexture(nil, "BORDER") end
F.portraitAsset = nil
function F:SetPortraitToAsset(a) self.portraitAsset = a end
function F:SetTitleFormatted(fmt, ...) self.TitleContainer.TitleText:SetText(fmt:format(...)) end
local function Tab(id, shown)
  local t = CreateFrame("Frame", nil, F)
  t:SetSize(43, 55)
  t.checked = false
  t.Icon = t:CreateTexture(nil, "ARTWORK"); t.Icon:SetAllPoints()
  t.SelectedTexture = t:CreateTexture(nil, "OVERLAY"); t.SelectedTexture:SetAllPoints(); t.SelectedTexture:Hide()
  function t:SetChecked(on) self.checked = on and true or false; self.SelectedTexture:SetShown(self.checked) end
  t:SetShown(shown)
  return t
end
F.ProfessionsOverviewTab = Tab(1, true)
F.ProfessionsOverviewTab:SetPoint("TOPLEFT", F, "TOPRIGHT", 0, -60)
F.rightProfessionTabs = { Tab(2, true), Tab(3, true), Tab(4, false) }
F.rightProfessionTabs[1]:SetPoint("TOPLEFT", F.ProfessionsOverviewTab, "BOTTOMLEFT", 0, -2)
F.rightProfessionTabs[2]:SetPoint("TOPLEFT", F.rightProfessionTabs[1], "BOTTOMLEFT", 0, -2)
F.rightProfessionTabs[3]:SetPoint("TOPLEFT", F.rightProfessionTabs[2], "BOTTOMLEFT", 0, -2)
F.CraftingPage = CreateFrame("Frame", nil, F)
F.CraftingPage:SetAllPoints(F)
F.CraftingPage.RankBar = CreateFrame("Frame", nil, F.CraftingPage)
F.CraftingPage.RankBar:SetSize(450, 25); F.CraftingPage.RankBar:SetPoint("TOPLEFT", F, "TOPLEFT", 110, -40)
F.CraftingPage.RankBar.Border = F.CraftingPage.RankBar:CreateTexture(nil, "OVERLAY")
F.CraftingPage.RankBar.Border:SetAllPoints()
F.CraftingPage.RankBar:SetFrameStrata("HIGH")
F.BookPage = CreateFrame("Frame", nil, F)
F.BookPage:SetAllPoints(F); F.BookPage:Hide()
F.BookPage.ProfessionsContentFrame = CreateFrame("Frame", nil, F.BookPage)
for i, key in ipairs({ "PrimaryProfession1", "PrimaryProfession2", "SecondaryProfession1", "SecondaryProfession2", "SecondaryProfession3" }) do
  local card = CreateFrame("Frame", nil, F.BookPage.ProfessionsContentFrame)
  card:SetSize(200, 50); card:SetPoint("TOPLEFT", F.BookPage, "TOPLEFT", 20, -60 * i)
  card.StatusBar = CreateFrame("Frame", nil, card)
  card.StatusBar:SetSize(150, 18); card.StatusBar:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT")
  card.StatusBar.Border = card.StatusBar:CreateTexture(nil, "OVERLAY")
  card.StatusBar.Border:SetAllPoints()
  F.BookPage.ProfessionsContentFrame[key] = card
end
function F:RightTabSelected(frame)
  calls[#calls + 1] = "RightTabSelected"
  self.ProfessionsOverviewTab:SetChecked(frame == self.ProfessionsOverviewTab)
  for _, t in ipairs(self.rightProfessionTabs) do t:SetChecked(t == frame) end
end
function F:RefreshRightTabs() calls[#calls + 1] = "RefreshRightTabs" end
function F:Refresh() self:SetPortraitToAsset("tailoring.blp"); self:SetTitleFormatted("%s", "Tailoring") end
function F:SelectBookPage() self.BookPage:Show(); self:RightTabSelected(self.ProfessionsOverviewTab) end

-- the window's data: Yuna's Tailoring, from her link
local win = { linked = true, name = "Yuna", line = 197, rank = 239, max = 300, recipes = {
  { id = 3914, learned = true, cat = 1, item = 4245, name = "Brown Linen Pants" },
  { id = 3915, learned = true, cat = 2, item = 4246, name = "Heavy Woolen Gloves" },
  { id = 3916, learned = false, cat = 2, item = 4247, name = "Never Learned Cloak" },
} }
local cats = { [1] = { name = "Pants" }, [2] = { name = "Gloves" } }
Professions = { GetEffectiveSkillLineID = function() return win.line end }
C_TradeSkillUI = C_TradeSkillUI or {}
local T = C_TradeSkillUI
T.IsTradeSkillLinked = function() return win.linked, win.linked and win.name or nil end
T.IsTradeSkillGuild = function() return false end
T.IsNPCCrafting = function() return false end
T.GetChildProfessionInfo = function() return { professionID = 2540, parentProfessionID = win.line, professionName = "Classic Tailoring",
  parentProfessionName = "Tailoring", skillLevel = win.rank, maxSkillLevel = win.max } end
T.GetBaseProfessionInfo = T.GetChildProfessionInfo
T.GetAllRecipeIDs = nil -- (WoW Forever has none: its window reads GetFilteredRecipeIDs)
T.GetFilteredRecipeIDs = function() local ids = {} for i, r in ipairs(win.recipes) do ids[i] = r.id end return ids end
local function Find(id) for _, r in ipairs(win.recipes) do if r.id == id then return r end end end
local names = { [3914] = "Brown Linen Pants", [3915] = "Heavy Woolen Gloves", [3916] = "Never Learned Cloak" }
T.GetRecipeInfo = function(id) local r = Find(id) return { recipeID = id, name = names[id], icon = 1000 + id, learned = r and r.learned or false,
  categoryID = r and r.cat } end
T.GetCategoryInfo = function(id) return cats[id] end
T.GetRecipeOutputItemData = function(id) local r = Find(id) return r and { itemID = r.item } or nil end
T.GetRecipeSchematic = function(id) return { outputItemID = (Find(id) or {}).item, quantityMin = 1,
  reagentSlotSchematics = { { quantityRequired = 3, reagents = { { itemID = 2996 } } }, { quantityRequired = 1, reagents = { { itemID = 2320 } } } } } end
T.GetTradeSkillTexture = function() return 136249 end
C_Item = C_Item or {}
local bags = { [2996] = 5, [2320] = 0 }
C_Item.GetItemCount = function(id) return bags[id] or 0 end
C_Item.GetItemNameByID = function(id) return ({ [2996] = "Bolt of Linen Cloth", [2320] = "Coarse Thread" })[id] end

C_AddOns = C_AddOns or {}
local isLoaded = C_AddOns.IsAddOnLoaded
C_AddOns.IsAddOnLoaded = function(name) if name == "Blizzard_Professions" then return true, true end return isLoaded and isLoaded(name) end

local ns = {}
S.class = "MAGE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
local function Timers() for _ = 1, 2000 do if M.timers and #M.timers > 0 then M.RunTimer() else break end end end
local SP, L = ns.SavedProfs, ns.L
check(SP ~= nil and ns:QolRuns("savedprofs"), "the module runs (on by default)")
if not SP then out(fails .. " failure(s)") return fails end

out("== the tab")
check(SP.tab ~= nil and SP.tab:GetParent() == F, "its tab made on the professions window")
local p, rel, rp = SP.tab:GetPoint(1)
check(rel == F.rightProfessionTabs[2] and p == "TOPLEFT" and rp == "BOTTOMLEFT", "under the last tab shown")
check(SP.tab.Icon and tostring(SP.tab.Icon:GetTexture()):find("INV_Misc_Profession_Book_Enchanting") ~= nil, "the enchanting book's icon")

out("== a player's link")
F:Show()
M.Fire("TRADE_SKILL_SHOW"); Timers()
check(SP.pending and SP.pending.n == "Yuna" and SP.pending.l == 197, "Yuna's profession waiting to be saved")
check(next(SP.db.rec) == nil, "not saved by itself")
local save = SP.saveButton
check(save and save:IsShown() and save:GetText() == L.SPROF_SAVE and save:IsEnabled(), "the Save button shown")
local sp, srel = save:GetPoint(1)
check(sp == "LEFT" and srel == F.CraftingPage.RankBar, "right of the rank bar")
save:Click()
local key = SP.Key("Yuna", 197)
local rec = SP.db.rec[key]
check(rec and rec.r == 239 and rec.x == 300 and rec.p == "Tailoring" and not rec.o, "saved: her rank, the profession")
local list = SP.Recipes(rec)
check(list[3914] and list[3915] and not list[3916], "the recipes she knows (not the others)")
check(rec and rec.c[list[3914].cat] == "Pants" and rec.c[list[3915].cat] == "Gloves" and list[3914].item == 4245, "their categories and items")
check(save:GetText() == L.SPROF_SAVED and not save:IsEnabled(), "the button: Saved")
check(SP.db.cache[3914] and SP.db.cache[3914].r[1][1] == 2996, "the reagents kept aside")

out("== opened again later")
now = now + 100
win.rank = 240
M.Fire("TRADE_SKILL_LIST_UPDATE"); Timers()
check(SP.db.rec[key].r == 240 and SP.db.rec[key].at == now, "brought up to date by itself")
local at = SP.db.rec[key].at
now = now + 100
M.Fire("TRADE_SKILL_LIST_UPDATE"); Timers()
check(SP.db.rec[key].at == at, "nothing changed: not saved again")

out("== the player's own window")
win.linked = false
win.recipes = { { id = 3914, learned = true, cat = 1, item = 4245 } }
M.Fire("TRADE_SKILL_SHOW"); Timers()
local mine = SP.db.rec[SP.Key("Lola Moon", 197)]
check(mine and mine.o == true and SP.Recipes(mine)[3914], "saved by itself, as one of the player's characters")
check(not save:IsShown(), "no Save button on one's own")
-- Reverse Engineering's (sans and avec): another character's Tailoring
if ns.Craft and ns.Craft.db then
  ns.Craft.db.chars["Gus Gray-"] = { bags = {}, bank = {}, mail = {}, at = 1 }
  ns.Craft.db.recipes[3917] = { o = 4248, p = "Tailoring", w = { ["Gus Gray-"] = true }, r = { 2996, 2 }, t = now }
  -- (Bolt of Linen Cloth, a reagent of the gloves, made by Gus: Reverse Engineering shows it under the sheet)
  ns.Craft.db.recipes[2963] = { o = 2996, m = 1, p = "Tailoring", w = { ["Gus Gray-"] = true }, r = { 2589, 2 }, t = now }
  if ns.Craft.RecipesChanged then ns.Craft.RecipesChanged() end
  SP.Changed()
end

out("== the page")
calls = {}
SP.tab._onMouseUp(SP.tab, "LeftButton", true)
local ui, state = SP.ui, SP.state
check(ui.page:IsShown() and ui.page:GetFrameLevel() > F.CraftingPage:GetFrameLevel(), "over the window's pages")
check(F.TitleContainer.TitleText:GetText() == L.QOL_NAV_SAVEDPROFS and tostring(F.portraitAsset):find("Book_Enchanting"), "its title and portrait")
check(not F.CraftingPage.RankBar:IsShown(), "the game's rank bar (HIGH strata, over the page) hidden while the page shows")
check(SP.tab:GetChecked() and not F.ProfessionsOverviewTab.checked and not F.rightProfessionTabs[1].checked, "its tab checked, the others not")
F:Refresh()
check(F.TitleContainer.TitleText:GetText() == L.QOL_NAV_SAVEDPROFS, "the game's title set again: the page's put back")
F:RightTabSelected(F.rightProfessionTabs[1])
check(ui.page:IsShown() and SP.tab:GetChecked(), "the game refreshing its tabs over the same window: the page stays")
M.CursorOn(F.rightProfessionTabs[1])
F:RightTabSelected(F.rightProfessionTabs[1])
check(not ui.page:IsShown() and not SP.tab:GetChecked(), "another tab clicked: the page steps aside")
check(F.CraftingPage.RankBar:IsShown(), "the rank bar shown again")
M.CursorOn(UIParent)
SP.ShowPage()
local cards = ui.cards
local tail, alch
for _, c in ipairs(cards) do if c.line == 197 then tail = c elseif c.line == 171 then alch = c end end
local expected = (ns.Craft and ns.Craft.db) and 3 or 2
check(tail and tail.n == expected and tail.count:GetText() == L.SPROF_COUNT:format(expected), "Tailoring: its crafters counted (" .. expected .. ")")
check(alch and alch.n == 0 and alch.icon._desat, "Alchemy: nobody, greyed")

out("== one profession")
tail:Click()
check(state.line == 197 and ui.profView:IsShown() and not ui.overview:IsShown(), "its view")
check(ui.dropdown and ui.dropdown:GetText() == L.SPROF_CRAFTER, "Crafter name, nobody picked yet")
local desc = ui.dropdown:GetMenuDescription()
local labels = {}
for _, item in ipairs(desc.items) do labels[#labels + 1] = item.kind .. ":" .. tostring(item.text) end
local flat = table.concat(labels, "|")
check(flat:find("^title:" .. L.SPROF_MINE) ~= nil and flat:find("title:" .. L.SPROF_OTHERS, 1, true) ~= nil, "the player's characters, then the others")
check(flat:find("radio:Lola Moon", 1, true) < flat:find("radio:Yuna", 1, true), "own first")
if ns.Craft and ns.Craft.db then check(flat:find("radio:Gus Gray", 1, true) ~= nil, "Reverse Engineering's character listed") end
SP.Choose(key)
check(ui.dropdown:GetText():find("Yuna") ~= nil, "Yuna picked")
local rankText = (ui.rank.Rank and ui.rank.Rank.Text or ui.rank.text):GetText()
check(ui.rank:IsShown() and rankText == "Tailoring 240/300", "her rank bar: " .. tostring(rankText))
local rows = SP.Rows(SP.Selected())
local heads, recs = {}, {}
for _, r in ipairs(rows) do if r.head then heads[#heads + 1] = r.name else recs[#recs + 1] = r end end
check(#heads == 2 and heads[1] == "Pants" and heads[2] == "Gloves", "by the game's categories")
local gloves
for _, r in ipairs(recs) do if r.id == 3915 then gloves = r end end
check(gloves and gloves.new and not recs[1].new, "a star on the one none of the player's characters knows")
M.Type(ui.search, "woolen")
rows = SP.Rows(SP.Selected())
check(#rows == 2 and rows[2].id == 3915, "the search: a part of a word")
M.Type(ui.search, "")
state.collapsed.Pants = true
rows = SP.Rows(SP.Selected())
check(#rows == 3, "a category folded")
state.collapsed.Pants = nil
-- a recipe clicked
SP.Refresh()
local shown
for _, row in ipairs(ui.rows) do if row:IsShown() and row.data and row.data.id == 3915 then shown = row end end
check(shown ~= nil, "its row shown")
if shown then shown:Click() end
local d = ui.detail
check(state.recipe == 3915 and d.OutputText:GetText() == "Heavy Woolen Gloves" and d.OutputIcon:IsShown(), "its sheet: its icon, its name")
local slots = {}
for _, sl in ipairs(d.slots or {}) do if sl:IsShown() then slots[#slots + 1] = sl.Name:GetText() end end
local text = table.concat(slots, " | ")
check(#slots == 2 and text:find("5/3", 1, true) and text:find("Bolt of Linen Cloth", 1, true) and text:find("0/1", 1, true), "its reagent slots, how many in the bags: " .. text)
check(d.ReagentsLabel:GetText() == L.SPROF_REAGENTS, "Reagents:")
check(d.RequiredText:GetText():find(L.SPROF_KNOWN_BY_NONE, 1, true) ~= nil, "none of the player's characters knows it")
check(d.details[1].label:GetText() == L.SPROF_KNOWN and d.details[2].value:GetText() == "Yuna", "its details: known by, the crafter")
out("== the sheet as the game's: its reagent slots, nothing cut")
local s1, s2 = d.slots[1], d.slots[2]
local _, _, _, x2 = s2:GetPoint(1)
check(s1:GetWidth() == 160 and s1.Name:GetWidth() == 108 and x2 == 165, "slots 160 wide, side by side 165 apart, names 108 wide: " .. tostring(x2))
check(d.c:GetHeight() >= (ui.sheetNeed or 0), "the sheet's content as tall as all it holds (scrolled when taller)")
if ns.Craft and ns.Craft.NewPanel then
  check(d.re and d.re.frame:IsShown(), "Reverse Engineering's panel under the sheet (a reagent one of the player's makes)")
end
out("== the crafter's menu at the top, at the left of the rank bar")
local p, rel = ui.dropdown:GetPoint(1)
local _, _, _, rx = ui.rank:GetPoint(1)
check(p == "TOPLEFT" and rel == ui.profView and rx == 272, "the menu at the top left, the rank bar at its right: " .. tostring(rx))
check(ui.rank:GetWidth() <= 453, "the rank bar no wider than the game's")
for _, row in ipairs(ui.heads or {}) do
  local title = (row.ButtonText and row.ButtonText:GetText()) or row:GetText()
  if row:IsShown() then check(title and not title:find("%(%d+%)"), "a category's title without a count: " .. tostring(title)) break end
end
out("== the menu not made again while it is open (a click on a name kept)")
local made = 0
local rawGen, rawOpen = ui.dropdown.GenerateMenu, ui.dropdown.IsMenuOpen
ui.dropdown.GenerateMenu = function(self) made = made + 1 return rawGen(self) end
ui.dropdown.IsMenuOpen = function() return true end
SP.Refresh()
check(made == 0, "open: not made again")
ui.dropdown.IsMenuOpen = function() return false end
SP.Refresh()
check(made == 1, "closed: made again for its text")
ui.dropdown.GenerateMenu, ui.dropdown.IsMenuOpen = rawGen, rawOpen
out("== a reagent's name not loaded yet: asked for, drawn again as it comes")
local rawName = C_Item.GetItemNameByID
local loaded = false
C_Item.GetItemNameByID = function(id) if id == 2996 and not loaded then return nil end return rawName(id) end
SP.Refresh()
local first = d.slots[1].Name:GetText()
check(first:find("#2996", 1, true) ~= nil and SP.waitItem[2996], "first: its number, its data asked for: " .. first)
loaded = true
M.Fire("ITEM_DATA_LOAD_RESULT", 2996, true)
while M.timers and #M.timers > 0 do M.RunTimer() end
check(d.slots[1].Name:GetText():find("Bolt of Linen Cloth", 1, true) ~= nil and not SP.waitItem[2996], "then its name, by itself: " .. d.slots[1].Name:GetText())
C_Item.GetItemNameByID = rawName
out("== a recipe's data the client never gives: asked once, the page not drawn again and again")
local asked = 0
local rawReq, rawDesc = C_Spell.RequestLoadSpellData, C_Spell.GetSpellDescription
C_Spell.RequestLoadSpellData = function(id) if id == state.recipe then asked = asked + 1 end end
C_Spell.GetSpellDescription = function() return nil end -- (the selected recipe's description: never given)
for _ = 1, 5 do
  M.Fire("SPELL_DATA_LOAD_RESULT", state.recipe, false)
  while M.timers and #M.timers > 0 do M.RunTimer() end
end
check(asked <= 1, "asked for once only: " .. asked)
local before = SP.redraws
M.Fire("SPELL_DATA_LOAD_RESULT", state.recipe, false)
while M.timers and #M.timers > 0 do M.RunTimer() end
check(SP.redraws == before, "its failure again: the page not drawn again (" .. tostring(before) .. " -> " .. tostring(SP.redraws) .. ")")
C_Spell.RequestLoadSpellData, C_Spell.GetSpellDescription = rawReq, rawDesc
out("== a row under the mouse kept shown while the page is drawn again (its click not lost)")
local kept
for _, row in ipairs(ui.rows) do if row:IsShown() and row.data and not row.data.head then kept = row break end end
local hidden = 0
local rawHide = kept.Hide
kept.Hide = function(self, ...) hidden = hidden + 1 return rawHide(self, ...) end
SP.Refresh()
check(hidden == 0 and kept:IsShown(), "not hidden: " .. hidden)
kept.Hide = rawHide
out("== the filter: only the recipes none of the player's characters knows")
state.onlyNew = true
rows = SP.Rows(SP.Selected())
check(#rows == 2 and rows[2].id == 3915, "the one none knows alone")
state.onlyNew = nil

out("== Shift over an item")
local lines = {}
local tip = { AddLine = function(_, t) lines[#lines + 1] = t end }
IsShiftKeyDown = function() return true end
SP.AddMakers(tip, { id = 4245 })
check(lines[1] and lines[1]:find("Yuna", 1, true) and lines[1]:find("Lola Moon", 1, true), "who makes it")
lines = {}
IsShiftKeyDown = function() return false end
SP.AddMakers(tip, { id = 4245 })
check(#lines == 0, "Shift not held: nothing")

out("== deleted")
local rawPopup = StaticPopup_Show
local asked
StaticPopup_Show = function(which, text, _, data) asked = { which = which, text = text, data = data } end
ui.delete:Click()
check(asked and asked.which == "CLARA_SAVEDPROFS_DELETE" and asked.text:find("Yuna", 1, true), "asked first")
StaticPopupDialogs.CLARA_SAVEDPROFS_DELETE.OnAccept(nil, asked.data)
StaticPopup_Show = rawPopup
check(SP.db.rec[key] == nil and SP.db.gone[key] == now, "gone, the deletion kept")
check(state.key == nil and ui.dropdown:GetText() == L.SPROF_CRAFTER, "nobody picked again")

if ns.Sync and ns.Sync.Digests then
  out("== the sync")
  local dg = ns.Sync.Digests()
  check(type(dg.x) == "table", "a kind of its own in the sync")
  local k2 = SP.Key("Ann Bee", 333)
  local base = { mail = ns.Mail and ns.Mail.db, craft = ns.Craft and ns.Craft.db, money = ns.Money and ns.Money.db,
    prices = ns.Prices and ns.Prices.db, friends = { list = {}, gone = {} }, chat = ns.SavedChat and ns.SavedChat.db }
  base.profs = { rec = { [k2] = { n = "Ann Bee", l = 333, p = "Enchanting", r = 150, x = 225, at = now + 5, c = { "Bracers" }, s = "7418:1:" } }, gone = {}, cache = {} }
  ns.Sync.MergeFrom(base)
  check(SP.db.rec[k2] and SP.db.rec[k2].r == 150, "one saved on another account: here")
  base.profs = { rec = {}, gone = { [k2] = now + 50 }, cache = {} }
  ns.Sync.MergeFrom(base)
  check(SP.db.rec[k2] == nil and SP.db.gone[k2] == now + 50, "deleted there: deleted here")
end
out("")
out(fails .. " failure(s)")
return fails
