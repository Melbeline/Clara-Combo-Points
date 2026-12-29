-- The gold window (Modules/Money/MoneyUI.lua): a slider along the top, the least gold a character needs to be listed
-- (All by default, up to the most a character has: that one alone); the character played listed only with "Show own
-- character" ticked (unticked by default); Reorder shows
-- them all; the totals stay every character's (the whole one at the bottom right). The search box at its right: a
-- name's part and/or an amount of gold (the slider follows). The window keeps its size meanwhile; a scroll bar (and
-- the wheel) scrolls the columns together when there are more characters than rows. The whole total under the title, or
-- at the bottom right (a box on the Gold Tracker page).
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false,
  wst = false, dynamiccam = false, dialogkey = false, xtolevel = false, minimapdrawer = false, mail = false, classicui = false, tullarange = false,
  names = false, tooltipanchor = false, idtip = false, soloraidframe = false, enemycasts = false, reverseengineering = false } }
local money, level = 1234567, 42
function GetMoney() return money end
function UnitLevel(u) return u == "player" and level or 60 end
-- the backpack and its money (the game's coin buttons)
ContainerFrame1 = CreateFrame("Frame", "ContainerFrame1", UIParent)
ContainerFrame1.MoneyFrame = CreateFrame("Frame", "ContainerFrame1MoneyFrame", ContainerFrame1)
for _, k in ipairs({ "GoldButton", "SilverButton", "CopperButton" }) do ContainerFrame1.MoneyFrame[k] = CreateFrame("Button", nil, ContainerFrame1.MoneyFrame) end
-- the other accounts, as the Windows script brings them (their folder names)
ClaraSyncIncoming = {
  ["WANJ"] = { ClaraMoneyDB = { me = "wanjwanj", accounts = { iickstu1 = { n = "ICKSTU", at = 1 } }, chars = {
    ["Bob-"] = { n = "Bob", r = "Forever", c = "WARRIOR", l = 60, m = 5000000, a = "wanjwanj", at = 100 },
    ["Zed-"] = { n = "Zed", r = "Forever", c = "DRUID", l = 12, m = 300, a = "wanjwanj", at = 100 },
    ["Amy-"] = { n = "Amy", r = "Forever", c = "ROGUE", l = 30, m = 10000, a = "wanjwanj", at = 100 } } } },
  ["101896528#1"] = { ClaraMoneyDB = { me = "wow1wow1", chars = {
    ["Kim-"] = { n = "Kim", r = "Forever", c = "ROGUE", l = 25, m = 777, a = "wow1wow1", at = 100 } } } },
}
-- (this character, Lola Rose; its record of an earlier version, by its first name alone)
UnitNameUnmodified = function(u) if u == "player" then return "Lola", "Rose" end return UnitName(u) end
ClaraMoneyDB = { me = "iickstu1", chars = { ["Lola-"] = { n = "Lola", r = "Forever", c = "ROGUE", l = 40, m = 1, a = "iickstu1", at = 50 } } }

local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
M.Fire("PLAYER_ENTERING_WORLD", true, false)
for _ = 1, 50 do if M.timers and #M.timers > 0 then M.RunTimer() end end -- (every timer of the login: their order is not fixed)
local G = ns.Money
local function Shown()
  local t = {}
  for _, fr in ipairs(M.frames) do
    if fr._kind == "Button" and fr.key and G.db.chars[fr.key] and fr:IsShown() then t[#t + 1] = fr.key end
  end
  table.sort(t)
  return table.concat(t, ",")
end
local gold = ContainerFrame1.MoneyFrame.GoldButton
gold:GetScript("OnMouseUp")(gold, "RightButton")
local f = ClaraMoneyFrame
local slider = f and f.minSlider
out("== the slider: All by default")
check(slider and slider:IsShown() and slider.text:GetText() == "All", "at the top left, All")
-- (the dressing made at its first show: its watcher's OnShow, as the game runs it for a shown child)
for _, fr in ipairs(M.frames) do if fr._parent == f and fr._scripts and fr._scripts.OnShow and not fr.GetText then fr._scripts.OnShow(fr) end end
check(f.claraEdge and f.claraEdge.layoutType == "ButtonFrameTemplateNoPortrait", "the game's metal edge (the quest log's): " .. tostring(f.claraEdge and f.claraEdge.layoutType))
local p, rel, rp = slider:GetPoint(1)
check(p == "TOPLEFT" and rel == f and rp == "TOPLEFT", "along the top from the left")
local search = f.search
check(search and search:IsShown(), "the search box")
check(search.Instructions and search.Instructions:GetText() == "Filter by gold/char" and f.levelSearch.Instructions:GetText() == "Filter by level/char",
  "their texts while empty: Filter by gold/char, Filter by level/char")
check(slider:GetRight() and search:GetLeft() and math.abs(f.goldReset:GetLeft() - 6 - slider:GetRight()) < 1
  and math.abs(search:GetLeft() - 8 - f.goldReset:GetRight()) < 1, "the slider up to its cross, the cross by the search box")
local tp, trel, trp = f.total:GetPoint(1)
check(tp == "TOP" and trel == f and not ns:MoneyTotalBottom(), "the whole total under the title, by default")
check(slider:GetTop() and f.total:GetBottom() and slider:GetTop() < f.total:GetBottom(), "the slider under it")
out("== its box (Economy and professions > Gold Tracker): the total at the bottom right")
local box = M.ClaraBox and M.ClaraBox("SP_MONEY_TOTAL_BOTTOM")
check(box and box.category and box.category.name == ns.L.TP_ECONOMY_GOLD, "its box on the Gold Tracker page: " .. tostring(box and box.category and box.category.name))
local hTop = f:GetHeight()
ns:SetMoneyTotalBottom(true)
tp, trel = f.total:GetPoint(1)
check(tp == "BOTTOMRIGHT" and trel == f and G.db.totalBottom == true, "ticked: the total at the bottom right, kept")
check(math.abs(f:GetHeight() - (hTop - 16)) < .5, "the window 16 lower (the slider's row up): " .. hTop .. " -> " .. f:GetHeight())
ns:SetMoneyTotalBottom(false)
tp = f.total:GetPoint(1)
check(tp == "TOP" and G.db.totalBottom == nil, "unticked: under the title again")
out("== \"Show own character\": unticked by default (the character played filtered as the others); ticked for what follows")
check(f.showMe and not f.showMe:GetChecked() and f.showMe.label:GetText() == "Show own character", "the box, unticked by default")
f.levelSlider:SetValue(60)
check(not Shown():find("Lola Rose-", 1, true), "level 60, unticked: the character played (42) hidden too (" .. Shown() .. ")")
f.showMe:SetChecked(true); f.showMe:GetScript("OnClick")(f.showMe)
check(G.db.showMe == true and Shown():find("Lola Rose-", 1, true), "ticked: the character played listed, kept")
f.levelSlider:SetValue(1)
local w0, h0 = f:GetWidth(), f:GetHeight()
local all = Shown()
local lo, hi = slider:GetMinMaxValues()
if ns.Sync then
  check(all == "Amy-,Bob-,Kim-,Lola Rose-,Zed-", "every character listed (" .. all .. ")")
  check(lo == 0 and hi == 5000000, "the slider from none to the richest's gold (" .. tostring(hi) .. ")")
  out("== 1 gold: the characters with less hidden, the one played kept; the window as large")
  money = 500 -- (the character played: 5 silver)
  M.Fire("PLAYER_MONEY"); for _ = 1, 10 do if M.timers and #M.timers > 0 then M.RunTimer() end end
  slider:SetValue(10000)
  check(G.db.minGold == 10000 and slider.text:GetText():find("Min.", 1, true), "1 gold, kept, said under it: " .. tostring(slider.text:GetText()))
  check(Shown() == "Amy-,Bob-,Lola Rose-", "Zed (3 c) and Kim (7 s) hidden, Lola Rose (played) kept (" .. Shown() .. ")")
  check(f:GetWidth() == w0 and f:GetHeight() == h0, "the window's size unchanged")
  check(G.Total("wanjwanj") == 5010300, "the totals: every character's still")
  check(f.shownGold == 5010500 and f.total:GetText():find("Shown:", 1, true) ~= nil,
    "the whole total, then the shown characters' gold (" .. tostring(f.shownGold) .. "): " .. tostring(f.total:GetText()))
  slider:SetValue(hi)
  check(Shown() == "Bob-,Lola Rose-", "the slider at its end: the richest alone (and the one played)")
  out("== Reorder: all shown")
  local reorderButton
  for _, fr in ipairs(M.frames) do if fr._kind == "Button" and fr.GetText and fr:GetText() == "Reorder" then reorderButton = fr end end
  reorderButton:Click()
  check(Shown() == "Amy-,Bob-,Kim-,Lola Rose-,Zed-", "reordering: every character (" .. Shown() .. ")")
  reorderButton:Click()
  slider:SetValue(0)
  check(G.db.minGold == nil and Shown() == all and slider.text:GetText() == "All", "back to none: every character")
  check(f.shownGold == nil and not f.total:GetText():find("Shown:", 1, true), "nothing hidden: the whole total alone (" .. tostring(f.total:GetText()) .. ")")
  out("== the search: a name's part, an amount, both")
  G.Search("ze")
  check(Shown() == "Zed-", "\"ze\": Zed alone (" .. Shown() .. ")")
  G.Search("1")
  check(G.db.minGold == 10000 and slider:GetValue() == 10000 and Shown() == "Amy-,Bob-,Lola Rose-", "\"1\": 1 gold, the slider following (" .. Shown() .. ")")
  G.Search("am 0.5g")
  check(G.db.minGold == 5000 and Shown() == "Amy-", "\"am 0.5g\": Amy, 50 silver (" .. Shown() .. ")")
  G.Search("")
  slider:SetValue(0)
  check(Shown() == all, "emptied: every character")
  out("== presets: the boxes' texts kept, their crosses the only undoing (text and slider)")
  f.search:SetText("lia 5"); f.search:GetScript("OnTextChanged")(f.search, true)
  check(G.db.goldSearch == "lia 5" and G.db.minGold == 50000, "typed: kept (\"lia 5\", 5 gold)")
  G.Search("lia 9", true)
  check(G.db.minGold == 50000, "put back at the next opening: the slider as it was left")
  f.search.clearButton:Click()
  check(G.db.goldSearch == nil and G.db.minGold == nil and f.search:GetText() == "", "its cross: text and least gold undone")
  f.levelSearch:SetText("30"); f.levelSearch:GetScript("OnTextChanged")(f.levelSearch, true)
  check(G.db.levelSearch == "30" and G.db.minLevel == 30, "the level box: kept")
  f.levelSearch.clearButton:Click()
  check(G.db.levelSearch == nil and G.db.minLevel == nil, "its cross: undone")
  check(f.search:GetScript("OnEnter") == nil and f.levelSearch:GetScript("OnEnter") == nil, "no tooltip on the boxes")
  out("== a cross between each slider and its box: that row put back")
  check(f.goldReset and f.levelReset and f.goldReset:IsShown(), "the two crosses")
  check(f.goldReset._normalTex == "Interface\\Buttons\\UI-GroupLoot-Pass-Up", "the same picture as an account's cross")
  local _, rel = f.minSlider:GetPoint(2)
  local _, rel2 = f.goldReset:GetPoint(1)
  check(rel == f.goldReset and rel2 == f.search, "the gold slider, its cross, its box, from left to right")
  f.search:SetText("lia 5"); f.search:GetScript("OnTextChanged")(f.search, true)
  f.levelSearch:SetText("30"); f.levelSearch:GetScript("OnTextChanged")(f.levelSearch, true)
  f.goldReset:Click()
  check(G.db.goldSearch == nil and G.db.minGold == nil and f.search:GetText() == "" and Shown() ~= "", "the gold row put back")
  check(G.db.minLevel == 30, "the level row left as it is")
  f.levelReset:Click()
  check(G.db.levelSearch == nil and G.db.minLevel == nil and f.levelSearch:GetText() == "", "the level row put back")
  out("== the levels: a second slider (1 to 60) under the gold one, its search box")
  local ls, lsearch = f.levelSlider, f.levelSearch
  local llo, lhi = ls:GetMinMaxValues()
  check(ls and lsearch and llo == 1 and lhi == 60 and ls.text:GetText() == "All levels", "under the gold slider: 1 to 60, All levels")
  check(ls:GetTop() < slider:GetBottom() and math.abs(f.levelReset:GetLeft() - 6 - ls:GetRight()) < 1
  and math.abs(lsearch:GetLeft() - 8 - f.levelReset:GetRight()) < 1, "under it, up to its cross and its search box")
  local hL = f:GetHeight()
  ls:SetValue(30)
  check(G.db.minLevel == 30 and ls.text:GetText() == "Level 30+", "30: kept, said under it")
  check(Shown() == "Amy-,Bob-,Lola Rose-", "Zed (12) and Kim (25) hidden (" .. Shown() .. ")")
  check(math.abs(f:GetHeight() - hL) < .5, "the window as large")
  G.LevelSearch("50")
  check(G.db.minLevel == 50 and ls:GetValue() == 50 and Shown() == "Bob-,Lola Rose-", "\"50\": the slider following, Bob (and the one played)")
  G.LevelSearch("bo 1")
  check(G.db.minLevel == nil and Shown() == "Bob-", "\"bo 1\": every level, Bob by his name (" .. Shown() .. ")")
  G.LevelSearch("")
  slider:SetValue(10000); ls:SetValue(40)
  check(Shown() == "Bob-,Lola Rose-", "1 gold and level 40 at once (" .. Shown() .. ")")
  slider:SetValue(0); ls:SetValue(1)
  check(G.db.minLevel == nil and Shown() == all, "back: every character")
  out("== more characters than rows: the window as large, scrolled (the bar, the wheel)")
  for i = 1, 30 do G.db.chars["Alt" .. i .. "-"] = { n = "Alt" .. i, r = "Forever", c = "MAGE", l = 1, m = i, a = "wanjwanj", at = 100 } end
  G.Refresh()
  local scrolled, rows = G.Scrolled()
  check(rows == 24, "24 rows shown (" .. tostring(rows) .. ")")
  local h1 = f:GetHeight()
  check(f.bar ~= nil, "a scroll bar at the columns' right")
  local function FirstWanj()
    local best, top
    for _, fr in ipairs(M.frames) do
      if fr._kind == "Button" and fr.key and G.db.chars[fr.key] and G.db.chars[fr.key].a == "wanjwanj" and fr:IsShown() then
        local t = fr:GetTop()
        if t and (not top or t > top) then top, best = t, fr.key end
      end
    end
    return best
  end
  local first = FirstWanj()
  G.Scroll(3)
  check(select(1, G.Scrolled()) == 3 and FirstWanj() ~= first, "scrolled 3 rows: another first row (" .. tostring(FirstWanj()) .. ")")
  f:GetScript("OnMouseWheel")(f, 1)
  check(select(1, G.Scrolled()) == 2, "the wheel: a row back")
  G.Scroll(100)
  check(select(1, G.Scrolled()) == 33 - 24, "no further than the last row: 9 (" .. tostring(select(1, G.Scrolled())) .. ")")
  slider:SetValue(10000)
  check(f:GetHeight() == h1, "the slider moved: the window as large")
  slider:SetValue(0)
  for i = 1, 30 do G.db.chars["Alt" .. i .. "-"] = nil end
  G.Refresh()
else
  out("== the Light version: the character played always listed")
  slider:SetValue(hi)
  check(Shown() == "Lola Rose-", "the slider at its end: the character played listed")
  slider:SetValue(0)
  f.levelSlider:SetValue(60)
  check(G.db.minLevel == 60 and Shown() == "Lola Rose-", "levels: 60, the character played still listed")
  f.levelSlider:SetValue(1)
end
for _, e in ipairs(M.luaErrors or {}) do out("  error: " .. tostring(e):sub(1, 200)) end
check(#(M.luaErrors or {}) == 0, "no error")
out("== the window's settings kept through a login (the saved data cleaned then)")
local kept = G.Clean({ me = "iickstu1", minGold = 50000, minLevel = 30, goldSearch = "lia 5", levelSearch = "40", showMe = true, totalBottom = true })
check(kept.minGold == 50000 and kept.minLevel == 30 and kept.goldSearch == "lia 5" and kept.levelSearch == "40"
  and kept.showMe == true and kept.totalBottom == true, "the sliders, the searches, the boxes: kept")
out("")
out(fails .. " failure(s)")
