-- Clara's options (the Improvements tab) and the game's options together:
-- 1. the tab's background is the game's options panel's (its colour, PANEL_BACKGROUND_COLOR, and its opacity), not the
--    class tabs' dark rock; an Opacity slider at the header's right changes it (kept, sv.window.qolBack: nil while it is
--    the game's own), its label's tooltip says it is the background's opacity; the class tabs: the rock, no slider.
-- 2. both windows open at once, each brought forward by a click (toplevel, one strata); a page the game's options show
--    (a canvas: one frame, one place) shown there, a word and a button here, given back here once they leave it or shut;
--    Clara Combo Points' page in the game's options while Clara's window is open in its own: a word and a button that
--    brings the window forward; the window closed: the page takes it again.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.showKids = true
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
local L = ns.L

ns:ShowOptions()
local p = ClaraComboPointsOptions
p.qolTab:Click()
local view = p.qolView
check(view and view:IsVisible(), "the Improvements tab shows")

out("== 1. the background: the game's options panel's")
local gr, gg, gb, ga = PANEL_BACKGROUND_COLOR:GetRGBA()
local back = p.qolBack
check(back and back:IsShown(), "its background shown")
check(back._color and back._color[1] == gr and back._color[2] == gg and back._color[3] == gb, "in the game's panel colour")
check(back._color and math.abs(back._color[4] - ga) < 1e-6, "at the game's panel opacity (" .. tostring(back._color and back._color[4]) .. ")")
check(not p.Bg:IsShown() and not (p.TopTileStreaks and p.TopTileStreaks:IsShown()), "no dark rock behind it")
check(p:GetAlpha() == 1, "the window itself not faded (the background alone is see-through)")
local s = p.qolOpacity
check(s and s:IsVisible() and p.qolOpacityLabel:IsVisible() and p.qolOpacityLabel:GetText() == L.QOL_BACK_OPACITY,
  "the Opacity slider and its label in the header")
check(s.box:GetText() == tostring(math.floor(ga * 100 + .5)) and s.unit:GetText() == "%", "it shows the game's opacity, in %")
local sl, sr = s:GetLeft(), (s.unit:GetRight() or s:GetRight())
check(sr <= p:GetRight() + .5, "the slider inside the window (" .. math.floor(sr) .. " <= " .. math.floor(p:GetRight()) .. ")")
local _, rel = p.qolOpacityLabel:GetPoint(1)
check(sl and sl > p:GetLeft(), "after the header's other groups")

out("== its tooltip")
p.qolOpacityTip:GetScript("OnEnter")(p.qolOpacityTip)
local tip = {}
for _, l in ipairs(GameTooltip._lines or {}) do tip[#tip + 1] = type(l) == "table" and (l.text or l[1]) or tostring(l) end
local all = table.concat(tip, " | ")
check(GameTooltip:IsShown() and all:find(L.QOL_BACK_OPACITY, 1, true) and all:find(L.QOL_BACK_OPACITY_TIP, 1, true),
  "on the word Opacity: it is the background's opacity (" .. all .. ")")
p.qolOpacityTip:GetScript("OnLeave")(p.qolOpacityTip)
check(not GameTooltip:IsShown(), "gone when the mouse leaves")

out("== the slider moved")
s:SetValue(40)
check(math.abs(back._color[4] - .4) < 1e-6, "the background at 40 %")
check(ns.sv.window.qolBack == .4, "kept (" .. tostring(ns.sv.window.qolBack) .. ")")
check(p:GetAlpha() == 1, "the window's own opacity untouched")
s:SetValue(100)
check(back._color[4] == 1, "100 %: opaque")
s:SetValue(math.floor(ga * 100 + .5))
check(ns.sv.window.qolBack == nil, "back at the game's: kept as the game's (nil)")
s:SetValue(25)
p:Hide(); ns:ShowOptions()
check(view:IsVisible() and math.abs(back._color[4] - .25) < 1e-6 and s.box:GetText() == "25", "opened again: 25 % kept")

out("== the class tabs: the rock, no slider")
local core
for i, e in ipairs(view.shownRows) do if e.category == ns.coreCategory then core = i end end
view.buttons[core]:Click()
check(not view:IsVisible() and not back:IsShown() and p.Bg:IsShown(), "the class tab's own background")
check(not s:IsVisible() and not p.qolOpacityLabel:IsVisible(), "no background slider")
check(p.opacity:IsShown(), "the window's own opacity slider at the bottom again")
p.qolTab:Click()
check(back:IsShown() and s:IsVisible(), "the Improvements tab again: its background and slider")

out("== a bad saved value")
ns.sv.window.qolBack = "x"
check(ns:QolBackAlpha() == ga, "a value not a number: the game's")

out("== 2. both open: each brought forward by a click")
ns.sv.window.qolBack = nil
SettingsPanel:Show()
check(p:IsShown() and view:IsVisible() and SettingsPanel:IsShown(), "both open")
check(p:IsToplevel() and SettingsPanel:IsToplevel() and p:GetFrameStrata() == SettingsPanel:GetFrameStrata(),
  "both toplevel, in one strata: a click brings the one clicked forward")

out("== a page the game's options take")
local tr
for _, e in ipairs(view.shownRows) do if e.category.name == "tullaRange" then tr = e end end
for i, e in ipairs(view.shownRows) do if e == tr then view.buttons[i]:Click() end end
local trFrame = tr.category.frame
check(view:Current() == tr.category and trFrame:IsVisible() and trFrame:GetParent() ~= SettingsPanel.Container.SettingsCanvas,
  "tullaRange's page shown here")
SettingsPanel:SelectCategory(tr.category)
check(trFrame:GetParent() == SettingsPanel.Container.SettingsCanvas and trFrame:IsShown(), "the game's options show it")
local noteText
for _, r in ipairs({ view:GetRegions() }) do end
local function ViewNote()
  -- (the note and its button: the view's container's)
  for _, kid in ipairs({ view:GetChildren() }) do
    for _, r in ipairs({ kid:GetRegions() }) do
      if r.GetText and r:IsShown() and r:GetText() and r:GetText():find(L.QOL_PAGE_SHOWN_IN_GAME:match("^[^%%]*"), 1, true) then return r end
    end
  end
end
local nt = ViewNote()
check(nt ~= nil and nt:GetText():find("tullaRange", 1, true), "here: the page is in the game's options (" .. tostring(nt and nt:GetText()) .. ")")
local function ViewButton(text)
  for _, kid in ipairs({ view:GetChildren() }) do
    for _, b in ipairs({ kid:GetChildren() }) do
      if b.GetText and b:IsShown() and b:GetText() == text then return b end
    end
  end
end
local fwd = ViewButton(L.QOL_GAME_FORWARD)
check(fwd ~= nil, "a button to bring the game's options forward")
local r0 = SettingsPanel._raised or 0
if fwd then fwd:Click() end
check((SettingsPanel._raised or 0) > r0 and p:IsShown(), "the game's options brought forward, Clara's window kept")

out("== given back when the game's options show another page")
SettingsPanel:SelectCategory(M.gameFirstCategory)
check(trFrame:IsVisible() and trFrame:GetParent() ~= SettingsPanel.Container.SettingsCanvas and trFrame:GetParent() ~= nil,
  "the page here again")
check(ViewNote() == nil, "no word any more")

out("== taken again, given back when they shut")
SettingsPanel:SelectCategory(tr.category)
check(ViewNote() ~= nil, "in the game's options again: the word")
SettingsPanel:Hide()
check(trFrame:IsVisible() and ViewNote() == nil, "the game's options shut: the page here again")

out("== the game's options opened again (their page reset): the page kept here")
SettingsPanel:Show()
check(trFrame:IsVisible() and trFrame:GetParent() ~= nil and ViewNote() == nil, "still here (the game's options on their first page)")

out("== another page in each: no word")
local cq
for _, e in ipairs(view.shownRows) do if e.category ~= tr.category and e.category ~= ns.coreCategory and e.category.frame then cq = e break end end
SettingsPanel:SelectCategory(cq.category)
check(trFrame:IsVisible() and ViewNote() == nil, "two pages, one in each window")
SettingsPanel:Hide()

out("== Clara Combo Points' page while Clara's window is open in its own")
check(p:IsShown() and ns.optionsHost == nil, "Clara's window open in its own")
M.ShowSettingsPage(ns.coreCategory)
local page = ns.corePage
check(ns.optionsHost == nil and p:IsShown() and p:GetParent() ~= page, "the window not taken from its own")
check(page.note and page.note:IsShown() and page.note:GetText() == L.CORE_IN_WINDOW, "the page says where the window is")
check(page.raise and page.raise:IsShown() and page.raise:GetText() == L.CORE_RAISE, "and a button to bring it forward")
local pr = p._raised or 0
page.raise:Click()
check((p._raised or 0) > pr and SettingsPanel:IsShown(), "the window brought forward, the game's options kept")
p:Hide()
M.Settle()
check(ns.optionsHost == page and p:IsShown() and p:GetParent() == page, "the window closed: the page takes it")
check(not page.note:IsShown() and not page.raise:IsShown(), "no word any more")
check(not p.Bg:IsShown() and not p.qolBack:IsShown(), "in the page: no background of its own")

out("== from the page: in its own window, the game's options kept open")
p.detach:Click()
check(ns.optionsHost == nil and p:IsShown() and SettingsPanel:IsShown(), "both open")
check(page.note:IsShown(), "the page says where it went")
M.Settle()
check(ns.optionsHost == nil and p:IsShown(), "not taken back while it shows")
SettingsPanel:Hide()
check(p:IsShown(), "the game's options shut: Clara's window kept")
p:Hide()

out("== the Improvements tab from the page: in its own window, the game's options kept")
M.ShowSettingsPage(ns.coreCategory)
check(ns.optionsHost == page, "in the page")
p.qolTab:Click()
check(ns.optionsHost == nil and p:IsShown() and view:IsVisible() and SettingsPanel:IsShown(), "both open")
p:Hide(); SettingsPanel:Hide()

out(fails == 0 and "ALL PASS" or ("FAILURES: " .. fails))
