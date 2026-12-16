-- The chat searched (ChatSearch.lua): a search box in a chat tab's menu, under its first line; what is typed looked
-- for in every line the window holds (colors, links and icons read as the text they show; capitals and accents
-- ignored), the window scrolled to the newest match (in its middle); up: the match before (older), down: the one
-- after (newer), round again; Enter: the match before; "2/3"; nothing found said; emptied: the window at its bottom;
-- the search kept for the window while the game runs; the menu's frame given back clean. Beside the tabs (its
-- setting, on by default): after the last tab, for the tab selected, faint (20 %) until used, whole while the mouse is
-- on it, it is typed in or a search is on, faint again at once when left alone (its page: after a time, 0 s to 2 min by
-- its slider, any by its box, or never); bigger arrows with a tooltip's border
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
GetBuildInfo = function() return "1.60.1", "70959", "Nov 17 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false,
  leatrix = false, nodesight = false, wst = false, dynamiccam = false, dialogkey = false, xtolevel = false, minimapdrawer = false,
  mail = false, classicui = false, tullarange = false, names = false, tooltipanchor = false, idtip = false, soloraidframe = false,
  enemycasts = false, reverseengineering = false } }
-- (timers the test runs: the game's C_Timer.NewTimer)
local pending = {}
C_Timer.NewTimer = function(d, fn) local t = { fn = fn }; function t:Cancel() self.cancelled = true end; pending[#pending + 1] = t; return t end
local function Wait() local list = pending; pending = {}; for _, t in ipairs(list) do if not t.cancelled then t.fn() end end end

-- A chat window as the game's (ScrollingMessageFrame: 1 the oldest line; scrolled by messages from its bottom)
local window = { lines = {}, offset = 0 }
function window:AddMessage(t) table.insert(self.lines, t) end
function window:GetNumMessages() return #self.lines end
function window:GetMessageInfo(i) return self.lines[i] end
function window:SetScrollOffset(o) self.offset = o end
function window:GetNumVisibleLines() return 10 end
function window:ScrollToBottom() self.offset = 0 end
for i = 1, 100 do window:AddMessage("|cffffffff[1. General]|r |Hplayer:Lola Moon|h[Lola Moon]|h: chatting " .. i) end
window.lines[20] = "|cffffff00Your skill in Leatherworking has increased to 226.|r"
window.lines[50] = "|cff00ff00You create: |cff1eff00|Hitem:15095::::::::60:::::|h[Nightscape Pants]|h|r.|r"
window.lines[90] = "|cff00ff00You create: |cff1eff00|Hitem:15095::::::::60:::::|h[Nightscape Pants]|h|r.|r"
window.lines[95] = "|cffff80ffÉlodie whispers: les NIGHTSCAPE pants c'est cher|r"
window.lines[60] = "|TInterface\\Icons\\inv_misc_note_01:12|t |cffc79c6eÉclair Chazal|r: l'éclair"
BackdropTemplateMixin = BackdropTemplateMixin or {} -- (the game's: its frames take a backdrop)
FCF_GetChatFrameByID = function(id) if id == 1 then return window end end
-- (the dock of tabs above the chat, as the game's: its windows, each with its tab; the one selected)
local mouseOn = {}
function window:GetName() return "TestChat" end
function window:IsMouseOver() return mouseOn.window == true end
local other = { lines = { "|cffffffffhello merci beaucoup" }, offset = 0 }
for k, v in pairs(window) do if type(v) == "function" then other[k] = v end end
function other:GetName() return "TestOther" end
GENERAL_CHAT_DOCK = CreateFrame("Frame", "GeneralDockManager", UIParent)
GENERAL_CHAT_DOCK:SetSize(430, 24)
GENERAL_CHAT_DOCK.DOCKED_CHAT_FRAMES = { window, other }
function GENERAL_CHAT_DOCK:IsMouseOver() return mouseOn.dock == true end
local tab1 = CreateFrame("Button", "TestChatTab", GENERAL_CHAT_DOCK); tab1:SetSize(70, 24); tab1:SetPoint("BOTTOMLEFT", GENERAL_CHAT_DOCK, "BOTTOMLEFT", 0, 0); tab1:Show()
local tab2 = CreateFrame("Button", "TestOtherTab", GENERAL_CHAT_DOCK); tab2:SetSize(90, 24); tab2:SetPoint("LEFT", tab1, "RIGHT", 1, 0); tab2:Show()
GENERAL_CHAT_DOCK.selected = window
function FCFDock_GetSelectedWindow(dock) return dock.selected end
function FCFDock_SelectWindow(dock, frame) dock.selected = frame; FCFDock_UpdateTabs(dock) end
function FCFDock_UpdateTabs(dock) end
local tab = { GetID = function() return 1 end }

local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")

ns.sv.chatSearchDock = false -- (first in the tab's menu: its setting unticked)
out("== in the tab's menu, under its first line")
local root = setmetatable({}, { __index = function() end })
local mods = M.menuModifiers.MENU_FCF_TAB
check(mods and #mods >= 1, "its menu changed (MENU_FCF_TAB)")
local elements = {}
root = { Insert = function(_, d, index) table.insert(elements, index or (#elements + 1), d); return d end }
table.insert(elements, { text = "Edit Mode" }); table.insert(elements, { text = "Make Noninteractive" })
for _, fn in ipairs(mods or {}) do fn(tab, root, {}) end
local element = elements[2]
check(element and element.kind == "frame" and elements[1].text == "Edit Mode" and elements[3].text == "Make Noninteractive", "the box under Edit Mode")
local holder = CreateFrame("Frame", nil, UIParent)
for _, init in ipairs(element.initializers) do init(holder, element, {}) end
local ui = holder.claraChatSearch
check(ui and ui.box and ui.up and ui.down and ui.count and holder:GetWidth() > 150, "its box, its arrows, its count")

local function Type(text) ui.box:SetText(text); ui.box:GetScript("OnTextChanged")(ui.box, true); Wait() end
out("== typed: the newest match in the window's middle")
Type("nightscape")
check(window.offset == 100 - 95 - 5, ("\"nightscape\": the newest line holding it, any capitals (offset %d)"):format(window.offset))
check(ui.count:GetText() == "1/3", "1/3 (" .. tostring(ui.count:GetText()) .. ")")
ui.up:Click()
check(window.offset == 100 - 90 - 5 and ui.count:GetText() == "2/3", "up: the match before (a link read as its text)")
ui.up:Click()
check(window.offset == 0 or window.offset == math.max(0, 100 - 50 - 5), "up again: the oldest")
check(window.offset == 45 and ui.count:GetText() == "3/3", "3/3, line 50")
ui.up:Click()
check(ui.count:GetText() == "1/3" and window.offset == 0, "up at the oldest: round again to the newest")
ui.down:Click()
check(ui.count:GetText() == "3/3" and window.offset == 45, "down at the newest: round again to the oldest")
ui.box:GetScript("OnEnterPressed")(ui.box)
check(ui.count:GetText() == "1/3", "Enter: the match before (round again)")

out("== accents, icons, nothing found, emptied")
Type("eclair")
check(window.offset == 100 - 60 - 5 and ui.count:GetText() == "1/1", "\"eclair\" finds \"Éclair\" and \"l'éclair\" (one line), its icon left out")
Type("increased to 226")
check(window.offset == 100 - 20 - 5, "several words: the line holding them")
Type("zzz nothing")
check((ui.count:GetText() or ""):find("Not found", 1, true) ~= nil, "nothing: said so (" .. tostring(ui.count:GetText()) .. ")")
Type("")
check(window.offset == 0 and ui.count:GetText() == "", "emptied: the window at its bottom")
Type("zzz nothing")
check(ui.box.clearButton, "the box's clear cross there (the game's search box)")
ui.box.clearButton:Click()
check(ui.box:GetText() == "" and ui.count:GetText() == "", "emptied by its cross: \"Not found\" gone at once (" .. tostring(ui.count:GetText()) .. ")")
Type("eclair")
check(ui.count:GetText() == "1/1", "found again")
ui.box.clearButton:Click()
Wait()
check(ui.count:GetText() == "" and window.offset == 0 and ns.ChatSearch.Search(window).query == "",
  "emptied by its cross: its count gone, the window at its bottom, the search over (" .. tostring(ui.count:GetText()) .. ")")

out("== new lines meanwhile; the menu opened again; let go clean")
Type("nightscape")
window:AddMessage("|cff00ff00You create: |cff1eff00|Hitem:15095|h[Nightscape Pants]|h|r.|r")
check(ns.ChatSearch.Search(window).matches[1] == 95, "shown: line 95")
ui.up:Click()
check(ui.count:GetText() == "3/4" and window.offset == 101 - 90 - 5, "a new match counted (4), the place kept: up goes on to line 90 (" .. tostring(ui.count:GetText()) .. ")")
for _, reset in ipairs(element.resetters) do reset(holder) end
check(not ui:IsShown() and ui.frame == nil, "the menu let go: its frame's box hidden (used for other menus)")
local elements2 = { { text = "Edit Mode" } }
local root2 = { Insert = function(_, d, index) table.insert(elements2, index or (#elements2 + 1), d); return d end }
for _, fn in ipairs(mods) do fn(tab, root2, {}) end
for _, init in ipairs(elements2[2].initializers) do init(holder, elements2[2], {}) end
check(ui:IsShown() and ui.box:GetText() == "nightscape" and ui.count:GetText() == "3/4", "opened again: its search as it was")
check(ns.ChatSearch.Find(window, "")[1] == nil, "nothing typed: nothing looked for")
local before = #M.tickers
check(before >= 1, "its lines read ahead as the menu opens (a part each frame)")
M.Tick()
check(#M.tickers == before - 1, "101 lines: read in one frame, then its ticker stopped")

out("== beside the tabs (its setting, on by default)")
ns:SetChatSearchDock(true)
check(ns.sv.chatSearchDock == nil and ns:ChatSearchDock(), "on by default, nothing kept")
local bar = ns.ChatSearch.Bar()
check(bar and bar:IsShown() and bar._parent == GENERAL_CHAT_DOCK, "its bar on the tabs' dock")
local p, rel, rp, x = bar:GetPoint(1)
check(p == "LEFT" and rel == tab2 and rp == "RIGHT" and x == 1, "after the last tab, as the game puts a tab after another")
local back = bar.back and bar.back[1]
check(back and back._layer == "BACKGROUND" and tostring(back._file or ""):find("ChatFrameTab%-BGLeft") and bar:GetHeight() == 32,
  "drawn as a chat tab: the game's tab images, its height (" .. tostring(back and back._file) .. ")")
check(bar.active and not bar.active[2]:IsShown(), "not the selected tab's look while unused")
local lit = bar.light ~= nil
for _, r in ipairs({ bar:GetRegions() }) do if r._layer == "HIGHLIGHT" then lit = true end end
check(not lit, "no yellow light over the whole tab under the mouse")
check(bar.ui.box.Left == nil or not bar.ui.box.Left:IsShown(), "the box without its own frame (the tab's around it)")
check(bar:GetWidth() == 280, "a wide tab (280)")
local dp, drel, drp, dx = bar.ui.down:GetPoint(1)
local up1, uprel, uprp = bar.ui.up:GetPoint(1)
check(dp == "RIGHT" and drel == bar.ui and drp == "RIGHT" and dx < 0 and up1 == "RIGHT" and uprel == bar.ui.down and uprp == "LEFT",
  "its arrows inside the tab, at its right end (down last, up before it)")
local cp, crel = bar.ui.count:GetPoint(1)
check(cp == "RIGHT" and crel == bar.ui.up, "its count left of the arrows")
local bl, blrel = bar.ui.box:GetPoint(1)
local br, brrel = bar.ui.box:GetPoint(2)
check(bl == "LEFT" and blrel == bar.ui and br == "RIGHT" and brrel == bar.ui.count, "the box from the tab's left to its count")
bar:Click()
check(bar.ui.box:HasFocus(), "a click on the tab: the search")
bar.ui.box:GetScript("OnEditFocusGained")(bar.ui.box) -- (the game says so as the box takes the keys; the mock does not)
check(bar.ring and bar.ring:IsShown() and not bar.active[2]:IsShown(), "typing in it: the gold border around the tab (not the selected tab's look)")
local r1, rrel1, rrp1, rx1, ry1 = bar.ring:GetPoint(1)
local r2, rrel2, rrp2, rx2, ry2 = bar.ring:GetPoint(2)
check(r1 == "TOPLEFT" and rrel1 == bar and rx1 == 0 and ry1 == -2 and r2 == "BOTTOMRIGHT" and rrel2 == bar and rx2 == 2 and ry2 == -2,
  "the border the tab's whole width and height (2 lower), never over the tab on its left")
-- (inside it, 3 thick: the line 20 high and the arrows 18, 3 lower than the tab's middle: 2 to 3 pixels clear below, 4 to 5 above)
local inner = { bottom = -2 + 3, top = 32 - 2 - 3 }
local mid = 16 - 3
check(mid - 10 > inner.bottom and mid + 10 < inner.top and mid - 9 > inner.bottom and mid + 9 < inner.top,
  "the line and the arrows inside the border, clear of it")
local _, _, _, _, dy = bar.ui.down:GetPoint(1)
local _, _, _, _, by = bar.ui.box:GetPoint(1)
check(dy == -3 and by == -3 and bar.ui.box:GetHeight() == 20, "the line and the arrows at that height")
check(bar.ui:GetFrameLevel() > bar.ring:GetFrameLevel(), "the line and the arrows above the border's dark inside")
local gold = bar.ui.box.Middle
check(gold and gold:IsShown() and gold._vc and gold._vc[1] == 1 and gold._vc[3] == 0, "typing in it: the box's frame around its text, in gold")
bar.ui.box:ClearFocus()
bar.ui.box:GetScript("OnEditFocusLost")(bar.ui.box)
check(not bar.ring:IsShown() and not bar.active[2]:IsShown(), "left: the border gone, an unselected tab's look")
check(not bar.ui.box.Middle:IsShown(), "left: the box's frame gone again")
bar.usedAt = nil; bar:SetAlpha(0.2)
check(bar.ui.frame == window and bar.ui.box:GetText() == "nightscape", "the tab selected's search")
check(math.abs(bar:GetAlpha() - 0.2) < 0.01, "faint while unused (20 %)")
check(bar.ui.up:GetWidth() == 18 and bar.ui.up._backdrop and bar.ui.up._backdrop.edgeFile:find("Tooltip", 1, true), "its arrows: 18 in the tab, a tooltip's border")
local function Frames(n, dt) for _ = 1, n do M.now = M.now + dt; bar:GetScript("OnUpdate")(bar, dt) end end
M.now = M.now or 0
bar.IsMouseOver = function() return mouseOn.bar == true end
Frames(5, 0.1)
check(math.abs(bar:GetAlpha() - 1) < 0.01, "a search on in its tab: whole, the mouse away")
Frames(300, 0.1)
check(math.abs(bar:GetAlpha() - 1) < 0.01, "a search on: never faint (30 s)")
bar.ui.box:SetText(""); bar.ui.box:GetScript("OnTextChanged")(bar.ui.box, true); Wait()
Frames(3, 0.1)
check(math.abs(bar:GetAlpha() - 0.2) < 0.01, "the search emptied, left alone: faint at once (default)")
mouseOn.bar = true; Frames(5, 0.1)
check(math.abs(bar:GetAlpha() - 1) < 0.01, "the mouse on it: whole")
Frames(100, 0.1)
check(math.abs(bar:GetAlpha() - 1) < 0.01, "the mouse kept on it 10 s: still whole")
mouseOn.bar = nil; mouseOn.window = true; Frames(3, 0.1)
check(math.abs(bar:GetAlpha() - 0.2) < 0.01, "the mouse gone: faint at once, the mouse on the chat window or not (" .. bar:GetAlpha() .. ")")
ns:SetChatSearchFadeAfter(1)
mouseOn.bar = true; Frames(5, 0.1); mouseOn.bar = nil
Frames(8, 0.1)
check(math.abs(bar:GetAlpha() - 1) < 0.01, "set to 1 s: 0.8 s after the mouse left, still whole")
Frames(5, 0.1)
check(math.abs(bar:GetAlpha() - 0.2) < 0.01, "a second after: faint")
mouseOn.window = nil
bar.ui.box:SetFocus(); bar.ui.box:GetScript("OnEditFocusGained")(bar.ui.box); Frames(30, 0.1)
check(math.abs(bar:GetAlpha() - 1) < 0.01, "typed in, the mouse away: whole")
bar.ui.box:ClearFocus(); bar.ui.box:GetScript("OnEditFocusLost")(bar.ui.box); Frames(13, 0.1)
check(math.abs(bar:GetAlpha() - 0.2) < 0.01, "left: faint a second later")
ns:SetChatSearchFadeAfter(3 * 3600)
mouseOn.bar = true; Frames(2, 0.1); mouseOn.bar = nil
Frames(600, 1)
check(math.abs(bar:GetAlpha() - 1) < 0.01, "set to 3 hours: still whole 10 minutes later")
ns:SetChatSearchFadeAfter(0)
ns:SetChatSearchNeverFaint(true)
Frames(3, 0.1)
check(math.abs(bar:GetAlpha() - 1) < 0.01, "never faint: whole")
ns:SetChatSearchNeverFaint(false)
Frames(3, 0.1)
check(math.abs(bar:GetAlpha() - 0.2) < 0.01, "never faint unticked: faint again")
check(ns.sv.chatSearch == nil or (ns.sv.chatSearch.fade == nil and ns.sv.chatSearch.never == nil), "the defaults: nothing kept")
mouseOn.window = true; Frames(5, 0.1)
check(math.abs(bar:GetAlpha() - 0.2) < 0.01, "faint: the chat window alone does not wake it")
mouseOn.window = nil
FCFDock_SelectWindow(GENERAL_CHAT_DOCK, other)
check(bar.ui.frame == other and bar.ui.box:GetText() == "", "another tab: its own search")
Frames(1, 0.1)
check(not bar.ui.up:IsShown() and not bar.ui.down:IsShown(), "minimized, no search on in that tab: its arrows hidden")
bar.ui.box:SetFocus(); bar.ui.box:GetScript("OnEditFocusGained")(bar.ui.box)
check(bar.ui.up:IsShown() and bar.ui.down:IsShown(), "clicked: its arrows shown")
bar.ui.box:ClearFocus(); bar.ui.box:GetScript("OnEditFocusLost")(bar.ui.box)
check(not bar.ui.up:IsShown(), "left with nothing searched: hidden again")
bar.ui.box:SetText("merci"); bar.ui.box:GetScript("OnTextChanged")(bar.ui.box, true); Wait()
check(bar.ui.count:GetText() == "1/1", "searched in that tab")
Frames(1, 0.1)
check(bar.ui.up:IsShown() and bar.ui.down:IsShown(), "a search on: its arrows shown, even unfocused")
-- (a new window docked: the search tab still the last)
local third = { lines = {}, offset = 0 }
for k, v in pairs(window) do if type(v) == "function" then third[k] = v end end
function third:GetName() return "TestThird" end
local tab3 = CreateFrame("Button", "TestThirdTab", GENERAL_CHAT_DOCK); tab3:SetSize(80, 24); tab3:SetPoint("LEFT", tab2, "RIGHT", 1, 0); tab3:Show()
table.insert(GENERAL_CHAT_DOCK.DOCKED_CHAT_FRAMES, third)
FCFDock_UpdateTabs(GENERAL_CHAT_DOCK)
local _, rel3 = bar:GetPoint(1)
check(rel3 == tab3, "a new window's tab: the search tab pushed after it, the last")
local elems = { { text = "Edit Mode" } }
local root3 = { Insert = function(_, d, index) table.insert(elems, index or (#elems + 1), d); return d end }
for _, fn in ipairs(mods) do fn(tab, root3, {}) end
check(#elems == 1, "beside the tabs: not in the tab's menu as well")
ns:SetChatSearchDock(false)
check(not bar:IsShown() and ns.sv.chatSearchDock == false, "unticked: the bar gone (back in the menu)")
out("== its page: how long before faint, never faint")
local D, T = ns.ChatSearchDuration, ns.ChatSearchDurationText
check(D("30") == 30 and D("45s") == 45 and D("2min") == 120 and D("1h30") == 5400 and D("3h") == 10800 and D("3 heures") == 10800
  and D("1:30") == 90 and D("1:30:00") == 5400 and D("2,5h") == 9000 and D("1 h 30 min") == 5400 and D("2 Std.") == 7200
  and D("0") == 0 and D("abc") == nil and D("") == nil, "times as typed: 30, 45s, 2min, 1h30, 3h, 3 heures, 1:30, 1:30:00, 2,5h, 2 Std.")
check(T(0) == "0 s" and T(90) == "1 min 30 s" and T(10800) == "3 h" and T(5400) == "1 h 30 min", "shown: 0 s, 1 min 30 s, 3 h, 1 h 30 min")
local page, parts = ns.ChatSearchPage, ns.ChatSearchParts
page:Show(); page:GetScript("OnShow")(page)
local slider, box = parts.fadeSlider, parts.fadeBox
check(slider and box and parts.never, "a slider, a box and a never-faint box")
local lo, hi = slider:GetMinMaxValues()
check(lo == 0 and hi == 120, "the slider: 0 to 2 minutes")
check(box:GetText() == "0 s" and slider:GetValue() == 0, "by default: 0 s (at once): " .. box:GetText())
slider:SetValue(45); slider:GetScript("OnValueChanged")(slider, 45)
check(ns:ChatSearchFadeAfter() == 45 and box:GetText() == "45 s", "the slider at 45: 45 s")
box:SetText("3h"); box:GetScript("OnEnterPressed")(box)
check(ns:ChatSearchFadeAfter() == 10800 and box:GetText() == "3 h" and slider:GetValue() == 120, "3h typed: 3 hours, the slider at its end")
box:SetText("nonsense"); box:GetScript("OnEnterPressed")(box)
check(ns:ChatSearchFadeAfter() == 10800 and box:GetText() == "3 h", "something else typed: left as it was")
parts.never:SetChecked(true); parts.never:GetScript("OnClick")(parts.never)
check(ns:ChatSearchNeverFaint() and slider:GetAlpha() < 1, "never faint ticked: the time greyed")
parts.never:SetChecked(false); parts.never:GetScript("OnClick")(parts.never)
check(not ns:ChatSearchNeverFaint() and slider:GetAlpha() == 1, "unticked: the time back")
ns:SetChatSearchFadeAfter(0)
out(string.format("\n%d failure(s)", fails))
return fails
