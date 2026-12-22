-- The Improvements tab (SettingsView.lua, issue 3): Clara's pages of the game's options shown in Clara's window, as the
-- game's Options > AddOns panel: its size and place under Clara's header, its Game and AddOns tabs and its search box
-- on one row, the list of Clara's pages on the left (no other addon's; Clara's standalone addons that run instead of a
-- module), the page chosen on the right (the game's own frame, or its list of settings), Close in the corner. Clara
-- Combo Points in the list: the class tabs. The pages stay in the game's options.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.showKids = true -- (as in the game: a frame shown, its shown children get their OnShow)
-- an addon of another author with an options page, and a standalone copy of Clara's (ClassicQuestLog: no module
-- of Clara runs it in its place)
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
local other = CreateFrame("Frame")
local otherCat = Settings.RegisterCanvasLayoutCategory(other, "Auctionator")
Settings.RegisterAddOnCategory(otherCat)
local cql = CreateFrame("Frame")
local cqlText = cql:CreateFontString(nil, "ARTWORK", "GameFontNormal")
cqlText:SetText("Double pane quest log")
local cqlCat = Settings.RegisterCanvasLayoutCategory(cql, "ClassicQuestLog")
Settings.RegisterAddOnCategory(cqlCat)
M.loadedAddons = M.loadedAddons or {}
local realLoaded = C_AddOns.IsAddOnLoaded
C_AddOns.IsAddOnLoaded = function(name)
  if name == "ClassicQuestLog" then return true end
  return realLoaded(name)
end

ns:ShowOptions()
local p = ClaraComboPointsOptions
local w0, h0 = p:GetWidth(), p:GetHeight()
check(p and p.qolTab, "the window and its Improvements tab")
p.qolTab:Click()
local view = p.qolView
check(view and view:IsVisible(), "the Improvements tab shows its view")

out("== the game's panel's size and place, Clara's header above it")
check(math.floor(p:GetWidth() + .5) == 920 + 90 and math.floor(p:GetHeight() + .5) == 724 + 61, "the window: the game's panel's width and 90 more (a wider list), 61 more for Clara's header ("
  .. p:GetWidth() .. " x " .. p:GetHeight() .. ")")
local s = p:GetScale()
local _, screenH = M.ScreenSize()
local bottom = p:GetBottom() * s
local panelTop = (p:GetTop() - 61) * s
check(math.abs((bottom + panelTop) / 2 - screenH / 2) < 1 or p:GetTop() * s <= screenH + 1,
  "the panel's part in the middle of the screen (or the header kept on it)")
check(p:GetTop() * s <= screenH + .5, "the header on the screen")
check(not p.grip:IsShown() and not p.opacity:IsShown(), "no size grip, no opacity slider on this tab")
local gt, at = view.gameTab, view.addonsTab
local _, _, _, gx, gy = gt:GetPoint(1)
check(gx == 32 and gy == -27, "its Game tab where the game's is")
check(at.isSelected == true and not gt.isSelected, "AddOns selected")
local tabTop = gt:GetTop()
local classTabBottom = p.qolTab:GetBottom()
check(tabTop and classTabBottom and tabTop <= classTabBottom, "the game's tabs under Clara's class tabs")
local sb = view.search
check(sb:GetWidth() == 350 and math.abs(sb:GetRight() - (view:GetRight() - 22 + 4)) < .5, "the search box: 350 wide, at the right")
local sbMid, tabMid = (sb:GetTop() + sb:GetBottom()) / 2, (gt:GetTop() + gt:GetBottom()) / 2
check(math.abs(sbMid - tabMid) < 2, "the search box on the tabs' row (" .. sbMid - tabMid .. ")")
check(view.close:IsVisible() and view.close:GetWidth() == 96, "Close in the corner")
local cl, ct = view.container:GetLeft() - view:GetLeft(), view:GetTop() - view.container:GetTop()
check(math.abs(cl - (233 + 90)) < .5 and math.abs(ct - 76) < .5, "the page right of the wider list (323, 76): " .. cl .. ", " .. ct)
-- the inner frame (the game's image, in three slices): end to end, 90 wider, its line at the wider list's edge, as the
-- game's stands at its list's (the image's line 199 from its left; the game's list 199 wide from 18, the image from 17)
local inner = view.inner or {}
local il = inner[1] and inner[1]:GetLeft() - view:GetLeft()
local joined = #inner == 3 and math.abs(inner[2]:GetLeft() - inner[1]:GetRight()) < .5 and math.abs(inner[3]:GetLeft() - inner[2]:GetRight()) < .5
local iw = joined and inner[3]:GetRight() - inner[1]:GetLeft()
check(joined and math.abs(il - 17) < .5 and math.abs(iw - (886 + 90)) < .5, "the inner frame: 3 slices end to end, 976 wide from 17 (" .. tostring(il) .. ", " .. tostring(iw) .. ")")
local lineX = joined and (inner[3]:GetLeft() - view:GetLeft()) + (199 - 150)
check(lineX and math.abs(lineX - (17 + 199 + 90)) < .5, "its line at the list's edge, 90 further right than the game's (" .. tostring(lineX) .. ")")
check(joined and math.abs((view:GetRight() - inner[3]:GetRight()) - 17) < .5, "its right edge 17 from the window's, as the game's")
check(math.floor(view.container:GetWidth() + .5) == 665 and math.floor(view.container:GetHeight() + .5) == 601,
  "the page as large as the game's (665 x 601)")

out("== the list: Clara's pages, no other addon's")
local function Labels()
  local t = {}
  for _, e in ipairs(view.shownRows) do t[#t + 1] = { name = e.category.name, depth = e.depth, c = e.category } end
  return t
end
local labels = Labels()
check(labels[1] and labels[1].c == ns.settingsCategory, "Clara first")
local names = {}
for _, e in ipairs(labels) do names[e.name] = e end
check(names["Clara Combo Points"] and names["Clara Combo Points"].depth == 1, "Clara Combo Points under Clara")
check(names["Combat"] and names["Interface"] and names["Combat"].depth == 1, "the themes under Clara")
check(names["tullaRange"] and names["tullaRange"].depth == 2, "a module's page under its theme (opened)")
check(not names["Auctionator"], "another addon's page: not listed")
check(names["ClassicQuestLog"] and names["ClassicQuestLog"].depth == 0, "Clara's standalone ClassicQuestLog: listed, after Clara")
local order = {}
for i, e in ipairs(labels) do if e.depth == 1 then order[#order + 1] = e.name end end
check(order[1] == "Clara Combo Points" and order[2] == "Combat", "Clara's order: Clara Combo Points, Combat... (" .. table.concat(order, ", ") .. ")")
-- the rows' look: the game's
local b1 = view.buttons[1]
check(b1:GetWidth() == 175 + 90 and b1:GetHeight() == 20, "a row: 265 by 20 (the game's 175, 90 more)")
local _, _, _, x2, y2 = view.buttons[2]:GetPoint(1)
check(x2 == 10 and y2 == -22, "the next one 22 lower, 10 further right one level down")
check(b1.Toggle:IsShown() and b1.Label:GetText() == "Clara", "Clara: its name without its space, a toggle")

out("== the page chosen")
check(view:Current() == ns.settingsCategory, "Clara's page first")
local root = ns.settingsCategory.frame
check(root:GetParent() == view.container and root:IsVisible(), "its frame shown in the window's page")
local tr
for _, e in ipairs(view.shownRows) do if e.category.name == "tullaRange" then tr = e end end
for i, e in ipairs(view.shownRows) do if e == tr then view.buttons[i]:Click() end end
check(view:Current() == tr.category and tr.category.frame:IsVisible(), "a click on tullaRange: its page")
check(root:GetParent() ~= view.container and not root:IsShown(), "the page before it put away")
check(ns.sv.window.qolPage and ns.sv.window.qolPage:find("tullaRange"), "kept as the page shown last")
-- a page made of a list (Enemy Casts)
local ec
for _, e in ipairs(view.shownRows) do if e.category.name == (ns.L.QOL_NAV_ENEMYCASTS or "Enemy Casts") then ec = e end end
check(ec ~= nil, "Enemy Casts listed")
if ec then
  view:Select(ec.category)
  local lst = view.VList()
  check(lst and lst:IsVisible() and lst.Header.Title:GetText() == ec.category.name, "a page of settings: the game's list, its title")
  check(not lst.Header.DefaultsButton:IsShown(), "no Defaults button")
end

out("== folding")
local combat
for i, e in ipairs(view.shownRows) do if e.category.name == "Combat" then combat = i end end
local n0 = #view.shownRows
view.buttons[combat].Toggle:Click()
check(#view.shownRows < n0, "Combat closed: its pages out of the list")
check(ns.sv.window.qolFold and next(ns.sv.window.qolFold) ~= nil, "kept")
view.buttons[combat].Toggle:Click()
check(#view.shownRows == n0, "opened again")

out("== Clara Combo Points: the class tabs")
local core
for i, e in ipairs(view.shownRows) do if e.category == ns.coreCategory then core = i end end
view.buttons[core]:Click()
check(not p.qolActive and not view:IsVisible(), "the class tab shown")
check(p:GetWidth() == w0 and p:GetHeight() == h0, "the window at its own size again (" .. p:GetWidth() .. " x " .. p:GetHeight() .. ")")
p.qolTab:Click()
check(view:IsVisible() and view:Current() and view:Current().name == (ec and ec.category.name or "tullaRange"), "back on the tab: the page shown last")

out("== a module's Options button: its page here")
if ns.CanOpenQol and ns:CanOpenQol("tullarange") ~= nil then end
M.openedCategory = nil
ns:OpenQol("tullarange")
check(view:Current() == tr.category and M.openedCategory == nil, "tullaRange's page here, not in the game's options")
ns:OpenSettingsTo("ClassicQuestLog")
check(view:Current() == cqlCat, "a standalone copy's page too")
ns:OpenSettingsTo(otherCat)
check(view:Current() == cqlCat and M.openedCategory == otherCat:GetID(), "another addon's: the game's options")

out("== the game's options opened: both open, a click brings one forward")
SettingsPanel:Show()
check(p:IsShown() and view:IsVisible(), "Clara's window kept open")
check(p:IsToplevel() and SettingsPanel:IsToplevel() and p:GetFrameStrata() == SettingsPanel:GetFrameStrata(),
  "both brought forward by a click (toplevel, in one strata)")
SettingsPanel:Hide()
ns:ShowOptions()
check(p:IsShown() and view:IsVisible(), "opened again on its Improvements tab")
SettingsPanel:Show()
p:Hide()
local r0 = p._raised or 0
ns:ShowOptions()
check(SettingsPanel:IsShown() and p:IsShown() and (p._raised or 0) > r0, "opened over the game's options: both open, Clara's in front")
SettingsPanel:Hide()

out("== Game: the game's options; Close")
view.gameTab:Click()
check(p:IsShown() and (M.openedCategory ~= nil or M.openedPanel), "the game's options asked, Clara's window kept open")
ns:ShowOptions()
view.close:Click()
check(not p:IsShown(), "Close shuts the window")

out("== a drag on this tab: not kept")
ns:ShowOptions()
local left0 = ns.sv.window.left
p:GetScript("OnDragStart")(p)
p:GetScript("OnDragStop")(p)
check(ns.sv.window.left == left0, "the window's own place kept as it was")
p:Hide()

out("== in the game's options (Clara Combo Points' page): the Improvements tab opens Clara's window")
M.ShowSettingsPage(ns.coreCategory)
check(ns.optionsHost ~= nil and p:IsShown(), "the window in the game's page")
p.qolTab:Click()
check(ns.optionsHost == nil and p:IsShown() and view:IsVisible(), "in its own window, on the Improvements tab")
check(math.abs(p:GetWidth() - (920 + 90)) < .5, "at the game's panel's size, the list 90 wider: " .. p:GetWidth())
p:Hide()

out(fails == 0 and "ALL PASS" or ("FAILURES: " .. fails))
