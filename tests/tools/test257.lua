-- A skill as the experience bar (SkillBar.lua): the game's Skills pane, "Show as Experience Bar" at its side pane's foot
-- under the skill picked; ticked, the skill's progress (the Skills pane's values, its cap) drawn on the game's
-- reputation bar (its place, the game's layout): its fill hidden under the skill's, its text the skill's after each of
-- its updates; no reputation shown: the first of the list shown for that place, and none again when unticked; a
-- reputation picked to be shown: the skill unticked; kept for each character; ClassicUI's flat fill: that texture in
-- blue; nothing of the game's refused.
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
local selected = 2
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

S.class = "DRUID"; S.locale = "enUS"
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD", true, false)
M.Settle()
if not ns.SetSkillBar then out("(no skill bar in this version)"); out(""); out("0 failure(s)"); return end
local me = UnitGUID("player")

out("== the box at the skill pane's foot, the skill picked: unticked")
local box = _G.ClaraSkillBarCheckbox
local detail = SkillsFrame and SkillsFrame.SkillDetailFrame
check(box ~= nil and detail ~= nil, "made in the game's skill pane")
box:Sync()
check(box:IsShown() and not box:GetChecked(), "shown, unticked")
check(box:GetParent() == detail.Footer, "on its foot (as the reputations' boxes)")
check(box.Label._text == (SHOW_FACTION_ON_MAINSCREEN or "Show as Experience Bar"), "the game's words: " .. tostring(box.Label._text))
check(ns.sv.skillBars == nil, "nothing kept")

out("== ticked: no reputation shown, the first one shown for its place; the skill drawn on the reputation bar")
box:SetChecked(true); box:GetScript("OnClick")(box)
check(watched == 69 and setCalls[1] == "id 69", "Darnassus shown for the place (" .. table.concat(setCalls, ", ") .. ")")
local rec = ns.sv.skillBars and ns.sv.skillBars[me]
check(rec and rec.id == 3014 and rec.f == 69 and rec.w == 69, "kept for this character")
M.Fire("UPDATE_FACTION")
main:Update(); second:Update()
check(ns:SkillBarID() == 3014, "still ticked after the game's event")
check(Text(main) == "Feral Combat 70 / 75", "its text: " .. Text(main))
check(Text(second) == "Feral Combat 70 / 75", "in both places")
check(Fill(main):GetAlpha() == 0, "the game's fill hidden")
local fills = {}
for _, r in ipairs({ main.StatusBar:GetRegions() }) do if r ~= Fill(main) and r.GetAtlas and r:GetAtlas() == "UI-HUD-ExperienceBar-Fill-Reputation-Faction-Blue" then fills[#fills + 1] = r end end
local fill = fills[1]
check(fill and fill:IsShown() and near(fill:GetWidth(), 800 * 70 / 75), "the skill's fill, 70/75 of the bar: " .. tostring(fill and fill:GetWidth()))
check(box:GetChecked(), "the box ticked")
main:UpdateCurrentText()
check(Text(main) == "Feral Combat 70 / 75", "after the game's text update (its hover)")

out("== the skill up, its cap up: the bar follows, as the Skills pane")
skills[2].rank, skills[2].maxRank = 76, 80
M.Fire("SKILL_LINES_CHANGED")
check(Text(main) == "Feral Combat 76 / 80" and near(fill:GetWidth(), 800 * 76 / 80), "76 / 80: " .. Text(main) .. ", " .. tostring(fill:GetWidth()))
skills[2].modifier = 5
M.Fire("SKILL_LINES_CHANGED")
check(Text(main) == "Feral Combat 76 |cff19ff19(+5)|r / 80", "a bonus in green: " .. Text(main))
skills[2].modifier = 0

out("== another skill picked: the box unticked for it; ticked: that one shown")
selected = 3; box:Sync()
check(not box:GetChecked(), "Swords: unticked")
box:SetChecked(true); box:GetScript("OnClick")(box)
check(ns:SkillBarID() == 43 and Text(main) == "Swords 12 / 75", "Swords shown: " .. Text(main))
check(#setCalls == 1, "the reputation left as it is")

out("== unticked: the reputation Clara showed taken off, the game's bar as it was")
box:SetChecked(false); box:GetScript("OnClick")(box)
check(watched == nil and setCalls[2] == "index 0", "none shown again (" .. table.concat(setCalls, ", ") .. ")")
check(ns.sv.skillBars == nil, "nothing kept")
check(Fill(main):GetAlpha() == 1 and not fill:IsShown(), "the game's fill back")

out("== a reputation shown already (the player's): kept; another one picked to be shown: the skill unticked")
watched = 72; setCalls = {}
main:Update()
check(Text(main) == "Stormwind 1500 / 3000", "the game's text: " .. Text(main))
selected = 2; box:Sync()
box:SetChecked(true); box:GetScript("OnClick")(box)
rec = ns.sv.skillBars and ns.sv.skillBars[me]
check(#setCalls == 0 and rec and rec.w == 72 and rec.f == nil, "Stormwind kept for the place")
check(Text(main) == "Feral Combat 76 / 80", "the skill on it")
C_Reputation.SetWatchedFactionByID(69); M.Fire("UPDATE_FACTION")
check(ns:SkillBarID() == nil and not box:GetChecked(), "Darnassus picked: the skill unticked")
main:Update()
check(Text(main) == "Darnassus 1500 / 3000" and Fill(main):GetAlpha() == 1, "the reputation's bar again: " .. Text(main))

out("== another character: its own")
box:SetChecked(true); box:GetScript("OnClick")(box)
check(ns:SkillBarID() == 3014, "ticked here")
local realGUID = UnitGUID
UnitGUID = function(u) if u == "player" then return "Player-1-00000OTHER" end return realGUID(u) end
check(ns:SkillBarID() == nil, "not on another character")
UnitGUID = realGUID

out("== ClassicUI's flat fill (a plain texture, no atlas): that texture, in blue")
Fill(main):SetAtlas(nil)
main:Update()
check(fill:GetTexture() == "Interface\\TargetingFrame\\UI-StatusBar", "its texture: " .. tostring(fill:GetTexture()))
local r, g, b = fill:GetVertexColor()
check(near(r, 0) and math.abs(g - 0.6) < 0.01 and near(b, 1), "in blue: " .. tostring(r) .. "," .. tostring(g) .. "," .. tostring(b))

out("== ClassicUI's skill pane (its grey foot): the box on it, at its left")
local foot = CreateFrame("Frame", nil, detail)
foot:SetSize(300, 26); foot:SetPoint("BOTTOMLEFT", detail, "BOTTOMLEFT", 0, 0); foot:Show()
detail.fcuiFoot = foot
box:Sync()
local p1, rel = box:GetPoint(1)
check(box:GetParent() == foot and rel == foot and p1 == "LEFT", "on its foot: " .. tostring(p1))
foot:Hide(); box:Sync()
check(box:GetParent() == detail.Footer, "its foot hidden: on the game's foot again")
detail.fcuiFoot = nil

out("== in a fight: drawn, nothing refused")
S.inCombat = true; M.Fire("PLAYER_REGEN_DISABLED")
skills[2].rank = 77; M.Fire("SKILL_LINES_CHANGED")
check(Text(main):find("77", 1, true) ~= nil, "77 in a fight: " .. Text(main))
S.inCombat = false

out("== the report, the words")
local line = ns:SkillBarReport()
check(line:find("skill as the experience bar: 3014 Feral Combat 77 / 80", 1, true) ~= nil, line)
check(type(ns.L.SKILLBAR_TIP) == "string" and #ns.L.SKILLBAR_TIP > 20, "its tooltip text")
for _, e in ipairs(M.luaErrors or {}) do out("  error: " .. tostring(e):sub(1, 200)) end
check(#(M.luaErrors or {}) == 0, "no error")
check(#(M.blockedAll or {}) == 0, "nothing refused (" .. tostring(M.blockedAll and M.blockedAll[1]) .. ")")
out("")
out(fails .. " failure(s)")
