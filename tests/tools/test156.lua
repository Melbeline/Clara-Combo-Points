-- The Improvements tab's search (SettingsView.lua, issue 3): the box on the tabs' row finds the words typed (each one,
-- capitals and accents aside) in Clara's pages of the game's options: the lines and buttons a page shows, a list's
-- settings' names, the pages' names, a page built only when first shown too. The results: under a title, each page found
-- (its place in the list) and its lines under it; a line clicked: its page shown, the line brought in view and lit a
-- moment. Nothing found: said. The box emptied: the page chosen back. The class tabs (Clara Combo Points): not searched.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.showKids = true
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
-- a page of Clara's built the first time it is shown (its words made in its OnShow)
local lazy = CreateFrame("Frame")
lazy:SetScript("OnShow", function(self)
  if self.built then return end
  self.built = true
  local t = self:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  t:SetText("Quibbleworth lantern")
  t:SetPoint("TOPLEFT", self, "TOPLEFT", 10, -40)
end)
local lazyCat = Settings.RegisterCanvasLayoutSubcategory(ns.qolThemes.combat, lazy, "Zz Lazy page")
-- an addon of another author: never searched
local other = CreateFrame("Frame")
local ot = other:CreateFontString(nil, "ARTWORK", "GameFontNormal")
ot:SetText("Quibbleworth outsider")
local otherCat = Settings.RegisterCanvasLayoutCategory(other, "Auctionator")
Settings.RegisterAddOnCategory(otherCat)

ns:ShowOptions()
local p = ClaraComboPointsOptions
p.qolTab:Click()
local view = p.qolView
check(view and view:IsVisible() and view.search, "the Improvements tab: its search box")
local L = ns.L

-- the result lines shown, top to bottom
local function Lines()
  local t = {}
  for _, b in ipairs(view.lines) do
    if b:IsShown() and b.hit then
      local _, _, _, x, y = b:GetPoint(1)
      t[#t + 1] = { text = b.Text:GetText(), hit = b.hit, x = x, y = y, b = b }
    end
  end
  table.sort(t, function(a, b) return a.y > b.y end)
  return t
end
local function Find(lines, text, page)
  for _, l in ipairs(lines) do
    if l.text == text and (page == nil or (l.hit.page == true) == page) then return l end
  end
end
local function Run() for _ = 1, 5 do if #(M.timers or {}) == 0 then break end; M.Settle(1) end end
-- the timers one by one until a condition holds
local function RunUntil(cond) for _ = 1, 200 do if cond() or #(M.timers or {}) == 0 then break end; M.RunTimer() end return cond() end

out("== a word of a page's line")
local before = view:Current()
M.Type(view.search, "desaturate")
local l = Lines()
check(view.searching and #l > 0, "results shown (" .. #l .. " lines)")
local pageLine = Find(l, "Clara > Combat > tullaRange", true)
check(pageLine and pageLine.x == 6, "the page found, by its place in the list (gold line)")
local hitLine
for _, x in ipairs(l) do
  if not x.hit.page and x.hit.category == (pageLine and pageLine.hit.category) then hitLine = x break end
end
check(hitLine and hitLine.x == 24 and hitLine.y < pageLine.y, "its line under it, indented (" .. tostring(hitLine and hitLine.text) .. ")")
check(hitLine and hitLine.text:lower():find("desaturate"), "the line holds the word")

out("== a line clicked: its page, the line lit")
hitLine.b:Click()
check(not view.searching, "the results gone")
check(view:Current() == pageLine.hit.category, "its page shown")
check(ns.sv.window.qolPage and ns.sv.window.qolPage:find("tullaRange"), "its page kept as the one chosen")
local frame = pageLine.hit.category and SettingsPanel:GetLayout(pageLine.hit.category)
frame = frame and frame:GetFrame()
check(frame and frame:IsVisible() and frame:GetParent() == view.container, "the page's own frame in the view")
check(RunUntil(function() return view.glow:IsShown() end) and view.lit == hitLine.hit, "the line lit")
local gp = { view.glow:GetPoint(1) }
check(gp[2] == hitLine.hit.region, "the light around the line")

out("== capitals and accents aside, every word needed")
M.Type(view.search, "DÉSATURATE")
check(Find(Lines(), "Clara > Combat > tullaRange", true) ~= nil, "capitals and accents aside: found")
M.Type(view.search, "desaturate zzzzqq")
check(#Lines() == 0, "every word needed: none")
local noneShown = false
for _, r in ipairs({ view.container:GetChildren() }) do
  if r.GetScrollChild and r:GetScrollChild() then
    for _, fs in ipairs({ r:GetScrollChild():GetRegions() }) do
      if fs.GetText and fs:GetText() == L.QOL_SEARCH_NONE and fs:IsShown() then noneShown = true end
    end
  end
end
check(noneShown, "nothing found: said")

out("== a list's setting, a page's name")
M.Type(view.search, "spellid")
l = Lines()
local idPage = Find(l, "Clara > Interface > idTip", true)
check(idPage and Find(l, "SpellID", false), "a list's setting found (idTip > SpellID)")
Find(l, "SpellID", false).b:Click()
check(view:Current() == idPage.hit.category and view.VList() and view.VList():IsVisible(), "its page: the list of settings")
M.Type(view.search, "weaponswing melee")
check(Find(Lines(), "Clara > Combat > WeaponSwingTimer > Melee Settings", true) ~= nil, "a page by its name")

out("== a page built when first shown")
M.Type(view.search, "quibbleworth")
l = Lines()
check(Find(l, "Clara > Combat > Zz Lazy page", true) and Find(l, "Quibbleworth lantern", false), "its words found")
check(Find(l, "Quibbleworth outsider") == nil, "another addon's page: not searched")

out("== the class tabs not searched")
local core = false
for _, e in ipairs(view.Index()) do if e.category == ns.coreCategory then core = true end end
check(ns.coreCategory and not core, "Clara Combo Points (the class tabs): not in the search")

out("== emptied: the page chosen back")
local chosen = view:Current()
M.Type(view.search, "")
check(not view.searching, "the results gone")
check(view:Current() == chosen, "the page chosen shown")

out("== the light fades")
M.Type(view.search, "desaturate")
l = Lines()
for _, x in ipairs(l) do if not x.hit.page then x.b:Click() break end end
check(RunUntil(function() return view.glow:IsShown() end), "lit")
Run()
check(not view.glow:IsShown(), "faded")

out("== the language changed: the index again")
view.dirty = nil
ns.lang = ns.lang == "fr" and "en" or "fr"
local n1 = #view.Index()
check(n1 > 0, "built again in the other language (" .. n1 .. " entries)")

out("")
out(fails .. " failure(s)")
