-- A skill as the experience bar (SkillBar.lua) and the reputation it takes the place of: a reputation followed, a skill
-- ticked: that reputation no longer followed (its box unticked in the reputations' pane, after the game's refresh too),
-- the skill on the bar; the reputation holding the place taken off: the skill kept, another holding it; that
-- reputation's box ticked again, or another's: that one shown, the skill let go; the skill unticked: none followed.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
local function near(a, b) return type(a) == "number" and math.abs(a - b) < 0.6 end
GetBuildInfo = function() return "1.60.1", "71427", "Dec 14 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false,
  leatrix = false, nodesight = false, wst = false, dynamiccam = false, dialogkey = false, xtolevel = false, minimapdrawer = false,
  classicui = false, tullarange = false, tooltipanchor = false, luna = false } }

-- The game's skills (C_SkillInfo): Feral Combat 70/75, Swords 12/75, a header
local skills = {
  { skillID = 0, name = "Weapon Skills", isHeader = true, rank = 0, maxRank = 0, modifier = 0 },
  { skillID = 3014, name = "Feral Combat", isHeader = false, rank = 70, maxRank = 75, modifier = 0, parentSkillLineID = 0 },
  { skillID = 43, name = "Swords", isHeader = false, rank = 12, maxRank = 75, modifier = 0, parentSkillLineID = 0 },
}
local selected = 2 -- (Feral Combat; the user's Axes)
C_SkillInfo = {
  GetNumSkillLines = function() return #skills end,
  GetSkillLineInfo = function(i) return skills[i] end,
  GetSkillLineInfoByID = function(id) for _, s in ipairs(skills) do if s.skillID == id and not s.isHeader then return s end end end,
  GetSelectedSkill = function() return selected end,
  SetSelectedSkill = function(i) selected = i end,
}
-- The game's reputations (C_Reputation): none shown at first
local factions = {
  { factionID = 0, name = "Alliance", isHeader = true },
  { factionID = 69, name = "Darnassus", isHeader = false },
  { factionID = 72, name = "Stormwind", isHeader = false },
}
local watched
local setCalls = {}
C_Reputation = C_Reputation or {}
C_Reputation.GetNumFactions = function() return #factions end
C_Reputation.GetFactionDataByIndex = function(i) return factions[i] end
C_Reputation.GetWatchedFactionData = function()
  for _, f in ipairs(factions) do if f.factionID == watched then return { factionID = f.factionID, name = f.name, reaction = 5 } end end
end
C_Reputation.SetWatchedFactionByID = function(id) setCalls[#setCalls + 1] = "id " .. id; watched = id end
C_Reputation.SetWatchedFactionByIndex = function(i)
  setCalls[#setCalls + 1] = "index " .. i
  if i == 0 then watched = nil else watched = factions[i] and factions[i].factionID end
end

-- The game's two bar places, each with its reputation bar (StatusTrackingBarTemplate's parts)
StatusTrackingBarInfo = { BarsEnum = { None = -1, Reputation = 1, Experience = 4 } }
local function RepBar(container)
  local bar = CreateFrame("Frame", nil, container)
  bar.StatusBar = CreateFrame("StatusBar", nil, bar)
  bar.StatusBar:SetSize(800, 10)
  bar.StatusBar:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
  bar.StatusBar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
  bar.StatusBar:GetStatusBarTexture():SetAtlas("UI-HUD-ExperienceBar-Fill-Reputation-Faction-Green")
  bar.StatusBar:SetMinMaxValues(0, 3000)
  bar.StatusBar:SetValue(1500)
  bar.OverlayFrame = CreateFrame("Frame", nil, bar)
  bar.OverlayFrame.Text = bar.OverlayFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  function bar:SetBarText(t) self.OverlayFrame.Text:SetText(t) end
  function bar:GetMaxLevel() return 8 end
  function bar:Update()
    local data = C_Reputation.GetWatchedFactionData()
    if not data then return end
    self.name, self.value, self.max = data.name .. " %d / %d", 1500, 3000
    self:SetBarText(self.name:format(self.value, self.max))
  end
  function bar:UpdateCurrentText() self:SetBarText(self.name:format(self.value, self.max)) end
  container.bars = { [1] = bar }
  return bar
end
MainStatusTrackingBarContainer = MainStatusTrackingBarContainer or CreateFrame("Frame", "MainStatusTrackingBarContainer", UIParent)
SecondaryStatusTrackingBarContainer = SecondaryStatusTrackingBarContainer or CreateFrame("Frame", "SecondaryStatusTrackingBarContainer", UIParent)
local main, second = RepBar(MainStatusTrackingBarContainer), RepBar(SecondaryStatusTrackingBarContainer)
local function Text(bar) return bar.OverlayFrame.Text._text or "" end
local function Fill(bar) return bar.StatusBar:GetStatusBarTexture() end

-- The game's reputations' pane (Camelot ReputationFrame.lua): its side pane's Refresh ticks the box of the reputation
-- picked when it is the one shown; its box's OnClick shows it, or none
local selFaction = 2
C_Reputation.GetSelectedFaction = function() return selFaction end
ReputationFrame = CreateFrame("Frame", "ReputationFrame", UIParent)
local rdetail = CreateFrame("Frame", nil, ReputationFrame)
ReputationFrame.ReputationDetailFrame = rdetail
local repBox = CreateFrame("CheckButton", nil, rdetail)
rdetail.WatchFactionCheckbox = repBox
function rdetail:Refresh()
  local f = factions[selFaction]
  self.WatchFactionCheckbox:SetChecked(f ~= nil and f.factionID == watched)
end
repBox:SetScript("OnClick", function(self)
  C_Reputation.SetWatchedFactionByIndex(self:GetChecked() and C_Reputation.GetSelectedFaction() or 0)
end)
local function ClickRepBox() repBox:Click(); M.Fire("UPDATE_FACTION"); rdetail:Refresh() end
S.class = "DRUID"; S.locale = "enUS"
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD", true, false)
M.Settle()
if not ns.SetSkillBar then out("(no skill bar in this version)"); out(""); out("0 failure(s)"); return end
local box = _G.ClaraSkillBarCheckbox

out("== Darnassus followed (its box ticked in the reputations' pane)")
selFaction = 2
ClickRepBox()
check(watched == 69 and repBox:GetChecked(), "Darnassus shown, its box ticked")

out("== a skill ticked: Darnassus no longer followed, its box unticked; the skill on the bar")
box:SetChecked(true); box:GetScript("OnClick")(box)
M.Fire("UPDATE_FACTION")
check(ns:SkillBarID() == 3014, "the skill shown")
check(not repBox:GetChecked(), "Darnassus' box unticked at once")
rdetail:Refresh()
check(not repBox:GetChecked(), "and after the game's own refresh")
main:Update()
check(Text(main) == "Feral Combat 70 / 75", "the bar: the skill's: " .. Text(main))

out("== the reputation holding the place taken off: the skill kept, another one holds the place")
watched = nil; M.Fire("UPDATE_FACTION")
check(ns:SkillBarID() == 3014 and watched == 69, "kept, a reputation holds the place again: " .. tostring(watched))
main:Update()
check(Text(main) == "Feral Combat 70 / 75", "the bar still the skill's: " .. Text(main))

out("== the game's fill changed while the skill shows (its own new texture): every one Clara made clear shown again after")
local oldFill = Fill(main)
check(oldFill:GetAlpha() == 0, "the game's fill clear under the skill")
local newFill = main.StatusBar:CreateTexture()
local rawGet = main.StatusBar.GetStatusBarTexture
main.StatusBar.GetStatusBarTexture = function() return newFill end
main:Update()
check(newFill:GetAlpha() == 0, "its new fill clear too")
main.StatusBar.GetStatusBarTexture = rawGet
out("== Darnassus' box ticked again: Darnassus shown, the skill let go")
rdetail:Refresh()
ClickRepBox()
check(ns:SkillBarID() == nil and not box:GetChecked(), "the skill unticked")
check(watched == 69 and repBox:GetChecked(), "Darnassus shown, its box ticked")
main:Update()
check(Text(main) == "Darnassus 1500 / 3000" and Fill(main):GetAlpha() == 1, "the bar: Darnassus': " .. Text(main))
check(oldFill:GetAlpha() == 1 and newFill:GetAlpha() == 1, "the green fill shown again, whichever the game shows: " .. oldFill:GetAlpha() .. " " .. newFill:GetAlpha())

out("== the skill ticked again, then another reputation picked: that one shown, the skill let go")
box:SetChecked(true); box:GetScript("OnClick")(box)
M.Fire("UPDATE_FACTION")
check(ns:SkillBarID() == 3014, "the skill shown")
selFaction = 3; rdetail:Refresh()
check(not repBox:GetChecked(), "Stormwind's box unticked")
ClickRepBox()
check(ns:SkillBarID() == nil and watched == 72, "Stormwind shown, the skill unticked")

out("== the skill unticked by its own box: no reputation followed any more")
box:SetChecked(true); box:GetScript("OnClick")(box)
M.Fire("UPDATE_FACTION")
box:SetChecked(false); box:GetScript("OnClick")(box)
M.Fire("UPDATE_FACTION")
check(ns:SkillBarID() == nil and watched == nil, "none shown: " .. tostring(watched))
out("== another skill picked in the list (the game's own event, its pane redrawn): the box as that skill is")
selected = 2
box:SetChecked(true); box:GetScript("OnClick")(box)
check(ns:SkillBarID() == 3014 and box:GetChecked(), "Feral Combat ticked")
selected = 3
EventRegistry:TriggerEvent("SkillsFrame.NewSkillLineSelected")
check(not box:GetChecked(), "Swords picked: its box unticked (Feral Combat still on the bar)")
check(ns:SkillBarID() == 3014, "the bar's skill unchanged")
selected = 2
EventRegistry:TriggerEvent("SkillsFrame.NewSkillLineSelected")
check(box:GetChecked(), "Feral Combat picked again: ticked")
box:SetChecked(false); box:GetScript("OnClick")(box)
for _, e in ipairs(M.luaErrors or {}) do out("  error: " .. tostring(e):sub(1, 200)) end
check(#(M.luaErrors or {}) == 0, "no error")
out("")
out(fails .. " failure(s)")
