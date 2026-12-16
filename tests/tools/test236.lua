-- The inspect window's foot tabs (InspectTabs.lua): Character, PvP, Talents (and Guild while the player has one) at the
-- window's foot on the game's own step, the side tabs hidden; Talents opens the game's talents window on the inspected
-- player as the game's menu does it (asked again, opened once the answer is in), greyed and refused in a fight.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "71427", "Dec 14 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, classicui = false, tullarange = false, names = false, tooltipanchor = false } }

local ns = {}
S.class = "WARRIOR"; S.locale = "enUS"; S.level = 60; S.group = "party"
S.units = { party1 = { name = "Elle Woods", guid = "Player-1-0000E11", player = true },
  party2 = { name = "Lia Moon", guid = "Player-1-0000A22", player = true } }

-- the game's functions the tabs ask
local dead, canInspect = false, true
local asked, opened, errors = {}, {}, {}
function UnitIsDeadOrGhost(u) return u == "player" and dead end
function CanInspect(u) return canInspect and S.units[u] ~= nil end
function NotifyInspect(u) asked[#asked + 1] = u end
PlayerSpellsUtil = { OpenToClassTalentsTab = function(u) opened[#opened + 1] = u end }
UIErrorsFrame = UIErrorsFrame or CreateFrame("Frame", "UIErrorsFrame", UIParent)
function UIErrorsFrame:AddMessage(m) errors[#errors + 1] = m end
TALENTS = "Talents"

M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")

-- WoW Forever's inspect window, loaded on demand (Blizzard_InspectUI/Camelot): its three foot tabs hidden, laid out as
-- its XML does; its side tabs; its UpdateTabs (the Guild side tab while the player has a guild)
local guilds = {}
local f = CreateFrame("Frame", "InspectFrame", UIParent)
f:SetSize(338, 424); f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
f:Hide()
local t1 = CreateFrame("Button", "InspectFrameTab1", f, "PanelTabButtonTemplate"); t1:SetText("Character")
t1:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 11, 2)
local t2 = CreateFrame("Button", "InspectFrameTab2", f, "PanelTabButtonTemplate"); t2:SetText("PvP")
t2:SetPoint("LEFT", t1, "RIGHT", -16, 0)
local t3 = CreateFrame("Button", "InspectFrameTab3", f, "PanelTabButtonTemplate"); t3:SetText("Guild")
t3:SetPoint("LEFT", t2, "RIGHT", -16, 0)
t1:Hide(); t2:Hide(); t3:Hide()
f.ModeTabs = CreateFrame("Frame", "InspectUITabs", f)
f.ModeTabs:SetPoint("TOPLEFT", f, "TOPRIGHT", 0, -36)
f.ModeTabs.CharacterTab = CreateFrame("Frame", nil, f.ModeTabs)
f.ModeTabs.PvPTab = CreateFrame("Frame", nil, f.ModeTabs)
f.ModeTabs.GuildTab = CreateFrame("Frame", nil, f.ModeTabs)
function f:UpdateTabs()
  if not self.unit then return end
  self.ModeTabs.GuildTab:SetShown(guilds[self.unit] == true)
end
f:RegisterEvent("INSPECT_READY")
f:SetScript("OnEvent", function(self, event, guid)
  if event == "INSPECT_READY" and self.unit and UnitGUID(self.unit) == guid then
    ShowUIPanel(self)
    self:UpdateTabs()
  end
end)
local function Inspect(unit) HideUIPanel(f); f.unit = unit; M.Fire("INSPECT_READY", UnitGUID(unit)) end
f:HookScript("OnHide", function(self) self.unit = nil end)
local function Talents() return _G.ClaraInspectTalentsTab end
local function Point(r, i)
  local p, rel, rp, x, y = r:GetPoint(i or 1)
  return ("%s %s %s %s %s"):format(tostring(p), rel and (rel:GetName() or "?") or "nil", tostring(rp), tostring(x), tostring(y))
end

out("== before Blizzard_InspectUI is loaded")
check(Talents() == nil, "no Talents tab yet")

out("== loaded, a player inspected")
M.Fire("ADDON_LOADED", "Blizzard_InspectUI")
local tab = Talents()
check(tab ~= nil and tab:GetParent() == f, "the Talents tab made, in the window")
check(tab and tab:GetText() == "Talents", "named as the game names its talents (TALENTS)")
Inspect("party1")
check(f:IsShown(), "the window shown")
check(t1:IsShown() and t2:IsShown(), "Character and PvP shown at the foot")
check(tab and tab:IsShown() and tab:IsEnabled(), "Talents shown, clickable")
check(not t3:IsShown(), "no guild: no Guild tab")
check(not f.ModeTabs:IsShown(), "the side tabs hidden")
check(Point(t1) == "TOPLEFT InspectFrame BOTTOMLEFT 11 2", "Character where the game puts it (" .. Point(t1) .. ")")
check(t2:GetPoint(2) == nil and Point(t2) == "TOPLEFT InspectFrameTab1 TOPRIGHT 3 0", "PvP after it, on the game's step (" .. Point(t2) .. ")")
check(tab:GetPoint(2) == nil and Point(tab) == "TOPLEFT InspectFrameTab2 TOPRIGHT 3 0", "Talents after PvP (" .. Point(tab) .. ")")
check(t3:GetPoint(2) == nil and Point(t3) == "TOPLEFT ClaraInspectTalentsTab TOPRIGHT 3 0", "Guild after Talents (" .. Point(t3) .. ")")

out("== a player in a guild")
guilds.party2 = true
Inspect("party2")
check(t3:IsShown(), "the Guild tab shown")
check(not f.ModeTabs:IsShown(), "the side tabs still hidden")
Inspect("party1")
check(not t3:IsShown(), "another player without a guild: hidden again")

out("== Talents clicked")
tab:Click()
check(#asked == 1 and asked[1] == "party1", "the player asked for again, as the game's menu does")
check(#opened == 0, "not opened before the answer")
M.Fire("INSPECT_READY", "Player-1-0000A22")
check(#opened == 0, "another player's answer: not opened")
M.Fire("INSPECT_READY", "Player-1-0000E11")
check(#opened == 1 and opened[1] == "party1", "the answer in: the game's talents window opened on the inspected player")
M.Fire("INSPECT_READY", "Player-1-0000E11")
check(#opened == 1, "a later answer: not opened again")

out("== the window closed before the answer")
Inspect("party1")
tab:Click()
HideUIPanel(f)
M.Fire("INSPECT_READY", "Player-1-0000E11")
check(#opened == 1, "not opened")

out("== dead")
Inspect("party1")
dead = true
M.Fire("PLAYER_DEAD")
check(not tab:IsEnabled(), "greyed while dead (as the game's menu)")
local before = #asked
tab:Click()
check(#asked == before, "a click on it: nothing")
dead = false
M.Fire("PLAYER_ALIVE")
check(tab:IsEnabled(), "alive again: clickable")

out("== a fight")
M.Fire("PLAYER_REGEN_DISABLED"); S.inCombat = true
check(not tab:IsEnabled(), "greyed as the fight starts")
tab:GetScript("OnClick")(tab, "LeftButton")
check(errors[#errors] ~= nil and #asked == before, "its click refused, with the game's message (" .. tostring(errors[#errors]) .. ")")
S.inCombat = false; M.Fire("PLAYER_REGEN_ENABLED")
check(tab:IsEnabled(), "the fight over: clickable")
tab:Click()
M.Fire("PLAYER_REGEN_DISABLED"); S.inCombat = true
M.Fire("INSPECT_READY", "Player-1-0000E11")
check(#opened == 1, "the answer in a fight: not opened (the game's window is protected then)")
S.inCombat = false; M.Fire("PLAYER_REGEN_ENABLED")

out("== someone who can't be inspected")
canInspect = false
Inspect("party1")
f:Show(); f.unit = "party1"; f:UpdateTabs()
check(not tab:IsEnabled(), "greyed")
canInspect = true

out("== with ClassicUI's windows laying the tabs (InspectTabsEra)")
ns.InspectTabsEra = true
t2:ClearAllPoints(); t2:SetPoint("LEFT", t1, "RIGHT", -16, 0)
f.ModeTabs:Show()
Inspect("party1")
check(Point(t2) == "LEFT InspectFrameTab1 RIGHT -16 0" and f.ModeTabs:IsShown(), "left to them: nothing moved or hidden")
check(ns.InspectTalentsTab() == tab, "the same Talents tab given to their row")
ns.InspectTabsEra = nil

out("== the report")
local line = ns:InspectTabsReport()
check(line:find("inspect tabs: talents tab", 1, true) and line:find("last: ", 1, true), "its line (" .. line .. ")")

for _, e in ipairs(M.luaErrors or {}) do out("  error: " .. tostring(e):sub(1, 200)) end
check(#(M.luaErrors or {}) == 0, "no error")
check(#(M.blockedAll or {}) == 0, "nothing refused")

-- (the edition with ClassicUI: its windows lay the foot tabs on Era's row, Clara's Talents between PvP and Guild)
local hasClassicUI = false
for _, m in ipairs(ns.QOL_MODULES or {}) do if m.key == "classicui" then hasClassicUI = true end end
if hasClassicUI then
  out("== With ClassicUI's windows: the game's own inspect window (its frames), Talents on their row")
  for _, n in ipairs({ "InspectFrame", "InspectFrameTab1", "InspectFrameTab2", "InspectFrameTab3", "InspectUITabs", "ClaraInspectTalentsTab" }) do rawset(_G, n, nil) end
  M.luaErrors = {}; M.blocked = {}; M.blockedAll = {}
  S.inCombat = false
  ns = M.NewSession(ADDON_DIR, true, function(saved)
    local q = {}
    for k, v in pairs(ClaraComboPointsDB.qol) do q[k] = v end
    q.classicui = nil
    saved.ClaraComboPointsDB = { qol = q }
  end)
  local n = 0 while M.timers and #M.timers > 0 and n < 200 do M.RunTimer() n = n + 1 end
  check(ns:QolRuns("classicui"), "ClassicUI runs")
  M.Fire("ADDON_LOADED", "Blizzard_InspectUI")
  n = 0 while M.timers and #M.timers > 0 and n < 200 do M.RunTimer() n = n + 1 end
  local win, talents = _G.InspectFrame, _G.ClaraInspectTalentsTab
  check(win and talents and talents:GetParent() == win, "the Talents tab made in the game's window")
  check(ns.InspectTabsEra == true, "the tabs left to ClassicUI's row")
  local function Rel(r) local _, rel = r:GetPoint(1) return rel and rel:GetName() end
  check(talents and Rel(talents) == "InspectFrameTab2", "Talents after PvP (" .. tostring(talents and Point(talents)) .. ")")
  check(Rel(_G.InspectFrameTab3) == "ClaraInspectTalentsTab", "Guild after Talents (" .. Point(_G.InspectFrameTab3) .. ")")
  win.unit = "party1"
  ShowUIPanel(win)
  n = 0 while M.timers and #M.timers > 0 and n < 200 do M.RunTimer() n = n + 1 end
  check(talents:IsShown(), "Talents shown")
  for _, e in ipairs(M.luaErrors) do out("  error: " .. tostring(e):sub(1, 200)) end
  check(#M.luaErrors == 0, "no error")
  check(#M.blockedAll == 0, "nothing refused (" .. tostring(M.blockedAll[1]) .. ")")
end
out("")
out(fails .. " failure(s)")
