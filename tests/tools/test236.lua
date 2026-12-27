-- The inspect window's foot tabs (InspectTabs.lua): Character, PvP (and Guild while the player has one) at the window's
-- foot on the game's own step, the side tabs hidden. No Talents tab any more: opening the game's talents window from
-- Clara's code marked the action bars touched by an addon (showAllButtons), and the game refused to lay them out in a
-- later fight (the bars vanished). The game's talents window is never opened by Clara.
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
check(Talents() == nil, "no Talents tab made")
Inspect("party1")
check(f:IsShown(), "the window shown")
check(t1:IsShown() and t2:IsShown(), "Character and PvP shown at the foot")
check(not t3:IsShown(), "no guild: no Guild tab")
check(not f.ModeTabs:IsShown(), "the side tabs hidden")
check(Point(t1) == "TOPLEFT InspectFrame BOTTOMLEFT 11 2", "Character where the game puts it (" .. Point(t1) .. ")")
check(t2:GetPoint(2) == nil and Point(t2) == "TOPLEFT InspectFrameTab1 TOPRIGHT 3 0", "PvP after it, on the game's step (" .. Point(t2) .. ")")
check(t3:GetPoint(2) == nil and Point(t3) == "TOPLEFT InspectFrameTab2 TOPRIGHT 3 0", "Guild after PvP (" .. Point(t3) .. ")")

out("== a player in a guild")
guilds.party2 = true
Inspect("party2")
check(t3:IsShown(), "the Guild tab shown")
check(not f.ModeTabs:IsShown(), "the side tabs still hidden")
Inspect("party1")
check(not t3:IsShown(), "another player without a guild: hidden again")

out("== the game's talents window never opened by Clara (the bars' taint)")
M.Fire("INSPECT_READY", "Player-1-0000E11")
check(#opened == 0 and #asked == 0, "nothing asked, nothing opened")

out("== with ClassicUI's windows laying the tabs (InspectTabsEra)")
ns.InspectTabsEra = true
t2:ClearAllPoints(); t2:SetPoint("LEFT", t1, "RIGHT", -16, 0)
f.ModeTabs:Show()
Inspect("party1")
check(Point(t2) == "LEFT InspectFrameTab1 RIGHT -16 0" and f.ModeTabs:IsShown(), "left to them: nothing moved or hidden")
check(ns.InspectTalentsTab() == nil, "no Talents tab given to their row")
ns.InspectTabsEra = nil

out("== the report")
local line = ns:InspectTabsReport()
check(line:find("talents tab none", 1, true) and line:find("last: ", 1, true), "its line (" .. line .. ")")

for _, e in ipairs(M.luaErrors or {}) do out("  error: " .. tostring(e):sub(1, 200)) end
check(#(M.luaErrors or {}) == 0, "no error")
check(#(M.blockedAll or {}) == 0, "nothing refused")

-- (the edition with ClassicUI: its windows lay the foot tabs on Era's row, no Talents tab of Clara's)
local hasClassicUI = false
for _, m in ipairs(ns.QOL_MODULES or {}) do if m.key == "classicui" then hasClassicUI = true end end
if hasClassicUI then
  out("== With ClassicUI's windows: the game's own inspect window (its frames), no Talents tab")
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
  local win = _G.InspectFrame
  check(win and _G.ClaraInspectTalentsTab == nil, "no Talents tab in the game's window")
  check(ns.InspectTabsEra == true, "the tabs left to ClassicUI's row")
  local function Rel(r) local _, rel = r:GetPoint(1) return rel and rel:GetName() end
  check(Rel(_G.InspectFrameTab3) == "InspectFrameTab2", "Guild after PvP (" .. Point(_G.InspectFrameTab3) .. ")")
  win.unit = "party1"
  ShowUIPanel(win)
  n = 0 while M.timers and #M.timers > 0 and n < 200 do M.RunTimer() n = n + 1 end
  for _, e in ipairs(M.luaErrors) do out("  error: " .. tostring(e):sub(1, 200)) end
  check(#M.luaErrors == 0, "no error")
  check(#M.blockedAll == 0, "nothing refused (" .. tostring(M.blockedAll[1]) .. ")")
end
out("")
out(fails .. " failure(s)")
