local hooksecurefunc = ClaraHookProxy or hooksecurefunc; local addonName, ns = ...

---------------------------------------------------------------------------
-- A skill as the experience bar (the game's Skills pane, its side pane): "Show as Experience Bar" under the skill
-- picked, as the reputations' pane has it. Ticked, that skill's progress takes the reputation bar's place by the
-- experience bar: its bar and its text ("Feral Combat 70 / 75", a bonus in green), the very values of the Skills pane
-- (the game's C_SkillInfo: its rank and its cap, the one the pane shows), kept as they change.
--
-- The game's own place for it: the reputation bar's, laid out by the game with the experience bar and the action bars
-- above them (none of the game's code called, nothing of its written: its bar's fill hidden under Clara's, drawn on
-- its own bar, its text written by a hook after the game's). The reputation shown then only holds that place: it is
-- no longer followed (its "Show as Experience Bar" box unticked in the reputations' pane); none shown, Clara shows one
-- (the first of the list) for that place, and again if it is taken off while the skill shows. The skill unticked: no
-- reputation shown any more. A reputation picked to be shown (its own box in the reputations' pane, the one holding
-- the place too): the skill is unticked, that reputation shown, as only one can be shown at once.
-- Kept for each character (its GUID). With ClassicUI: its own bar art kept over the skill's fill.
---------------------------------------------------------------------------

local SKILL_ATLAS = "UI-HUD-ExperienceBar-Fill-Reputation-Faction-Blue" -- (the game's blue bar)
local FLAT_BLUE = { 0, 0.6, 1 } -- (a plain texture's: ClassicUI's flat fill, its blue)
local GREEN = "|cff19ff19"

local hooked = setmetatable({}, { __mode = "k" }) -- the game's reputation bars hooked
local fills = setmetatable({}, { __mode = "k" })  -- each one's skill fill (Clara's own texture on its bar)
local hid = setmetatable({}, { __mode = "k" })    -- the ones drawn over now (nothing written in the game's tables)
local zeroed = setmetatable({}, { __mode = "k" }) -- the game's fills Clara made clear (each one, the game may change it)
local box -- the box in the Skills pane
local last = "nothing yet"

local function Me() return UnitGUID and UnitGUID("player") end
local function Store(make)
  local sv = ns.sv
  if not sv then return nil end
  if make and type(sv.skillBars) ~= "table" then sv.skillBars = {} end
  return type(sv.skillBars) == "table" and sv.skillBars or nil
end
-- This character's: { id = the skill, w = the reputation shown when it was ticked, f = the one Clara showed }
local function Record()
  local me, all = Me(), Store()
  local rec = type(me) == "string" and all and all[me]
  return type(rec) == "table" and type(rec.id) == "number" and rec or nil
end

local function Skill(id)
  if not (C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID and type(id) == "number") then return nil end
  local ok, info = pcall(C_SkillInfo.GetSkillLineInfoByID, id)
  if ok and type(info) == "table" and type(info.rank) == "number" and type(info.maxRank) == "number"
    and not info.isHeader then return info end
end
ns.SkillBarSkill = Skill

-- The text of the Skills pane's bar (its InitializeBarForStandardSkill), the skill's name before it
local function SkillText(info)
  local mod = type(info.modifier) == "number" and info.modifier or 0
  local name = info.name or ""
  if mod ~= 0 then return name .. " " .. info.rank .. " " .. GREEN .. "(+" .. mod .. ")|r / " .. info.maxRank end
  return name .. " " .. info.rank .. " / " .. info.maxRank
end
ns.SkillBarText = SkillText

local function WatchedID()
  if not (C_Reputation and C_Reputation.GetWatchedFactionData) then return nil end
  local ok, data = pcall(C_Reputation.GetWatchedFactionData)
  local id = ok and type(data) == "table" and data.factionID
  if type(id) == "number" and id > 0 and data.name ~= "" then return id end
end

-- The game's reputation bars (one in each of its two bar places)
local function RepBars()
  local list = {}
  local enum = StatusTrackingBarInfo and StatusTrackingBarInfo.BarsEnum
  local index = enum and enum.Reputation
  if not index then return list end
  for _, container in ipairs({ MainStatusTrackingBarContainer, SecondaryStatusTrackingBarContainer }) do
    local bar = type(container) == "table" and type(container.bars) == "table" and container.bars[index]
    if type(bar) == "table" and type(bar.StatusBar) == "table" then list[#list + 1] = bar end
  end
  return list
end

local function GameFill(bar)
  local ok, tex = pcall(bar.StatusBar.GetStatusBarTexture, bar.StatusBar)
  return ok and tex or nil
end

-- The game's text again (its UpdateCurrentText's, read from its bar: nothing of its called that writes)
local function GameText(bar)
  local text = bar.OverlayFrame and bar.OverlayFrame.Text
  if not (text and text.SetText) or type(bar.name) ~= "string" then return end
  local okMax, maxLevel = pcall(function() return bar.GetMaxLevel and bar:GetMaxLevel() end)
  local level = bar.StatusBar and bar.StatusBar.level
  if okMax and maxLevel and type(level) == "number" and level >= maxLevel then
    text:SetText(bar.name)
  elseif type(bar.value) == "number" and type(bar.max) == "number" then
    pcall(function() text:SetText(bar.name:format(bar.value, bar.max)) end)
  end
end

-- One bar drawn: the skill's fill over the game's (hidden), its text; or the game's again
local function Draw(bar)
  local rec = Record()
  local info = rec and Skill(rec.id)
  local fill = fills[bar]
  local gameFill = GameFill(bar)
  if not info then
    if fill then fill:Hide() end
    -- (every fill of the game's Clara made clear shown again, the bar's own now too: the game may have changed it while
    -- the skill showed, a reputation's green bar left clear else)
    for tex in pairs(zeroed) do if tex.SetAlpha then tex:SetAlpha(1) end end
    wipe(zeroed)
    if hid[bar] then
      hid[bar] = nil
      if gameFill and gameFill.SetAlpha then gameFill:SetAlpha(1) end
      GameText(bar)
    end
    return false
  end
  local status = bar.StatusBar
  if not fill then
    fill = status:CreateTexture(nil, "BORDER", nil, 7)
    fill:SetPoint("TOPLEFT", status, "TOPLEFT", 0, 0)
    fill:SetPoint("BOTTOMLEFT", status, "BOTTOMLEFT", 0, 0)
    fills[bar] = fill
  end
  -- its look: the game's blue bar; on a plain texture (ClassicUI's flat fill), that texture in blue
  local atlas = gameFill and gameFill.GetAtlas and gameFill:GetAtlas()
  if (not atlas or atlas == "") and gameFill and gameFill.GetTexture and gameFill:GetTexture() then
    fill:SetTexture(gameFill:GetTexture())
    fill:SetVertexColor(FLAT_BLUE[1], FLAT_BLUE[2], FLAT_BLUE[3])
  else
    fill:SetAtlas(SKILL_ATLAS)
    fill:SetVertexColor(1, 1, 1)
  end
  local width = status:GetWidth() or 0
  local share = info.maxRank > 0 and math.max(0, math.min(1, info.rank / info.maxRank)) or 0
  if width > 0 and share > 0 then
    fill:SetWidth(width * share)
    fill:Show()
  else
    fill:Hide()
  end
  if gameFill and gameFill.SetAlpha then gameFill:SetAlpha(0); zeroed[gameFill] = true end
  hid[bar] = true
  local text = bar.OverlayFrame and bar.OverlayFrame.Text
  if text and text.SetText then text:SetText(SkillText(info)) end
  return true
end

local function DrawAll()
  local drawn = false
  for _, bar in ipairs(RepBars()) do
    if not hooked[bar] then
      hooked[bar] = true
      -- after the game's own: its text and its fill written again (each of its updates)
      for _, method in ipairs({ "Update", "UpdateCurrentText", "UpdateAll" }) do
        if type(bar[method]) == "function" then hooksecurefunc(bar, method, Draw) end
      end
      -- (its width changed: the fill's share again)
      if bar.StatusBar.HookScript then bar.StatusBar:HookScript("OnSizeChanged", function() Draw(bar) end) end
    end
    drawn = Draw(bar) or drawn
  end
  return drawn
end
ns.SkillBarRefresh = DrawAll

-- A reputation for the bar's place, none shown: the first one of the list (its headers left out)
local function FirstFaction()
  if not (C_Reputation and C_Reputation.GetNumFactions and C_Reputation.GetFactionDataByIndex) then return nil end
  local okN, n = pcall(C_Reputation.GetNumFactions)
  if not okN or type(n) ~= "number" then return nil end
  for i = 1, n do
    local ok, data = pcall(C_Reputation.GetFactionDataByIndex, i)
    if ok and type(data) == "table" and not data.isHeader and type(data.factionID) == "number" and data.factionID > 0 then
      return data.factionID
    end
  end
end

local function Watch(id)
  if not C_Reputation then return false end
  if id and id > 0 and C_Reputation.SetWatchedFactionByID then
    return pcall(C_Reputation.SetWatchedFactionByID, id)
  elseif (not id or id == 0) and C_Reputation.SetWatchedFactionByIndex then
    return pcall(C_Reputation.SetWatchedFactionByIndex, 0)
  end
  return false
end

-- Tick a skill (its ID), or none
function ns:SetSkillBar(id)
  local me = Me()
  local all = type(me) == "string" and Store(true)
  if not all then return end
  local rec = Record()
  if id then
    if not Skill(id) then return end
    if rec then
      rec.id = id
    else
      local shown = WatchedID()
      rec = { id = id, w = shown }
      if not shown then
        local first = FirstFaction()
        if first and Watch(first) then rec.f, rec.w = first, first end
      end
      all[me] = rec
    end
    last = "shown: skill " .. id .. (rec.f and (" (reputation " .. rec.f .. " shown for its place)") or "")
  else
    -- (the reputation holding the place was no longer followed: none shown now)
    if rec and rec.w and WatchedID() == rec.w then Watch(0) end
    all[me] = nil
    if not next(all) then ns.sv.skillBars = nil end
    last = "unticked"
  end
  DrawAll()
  if box and box.Sync then box:Sync() end
  if ns.SkillBarSyncRepBox then ns.SkillBarSyncRepBox() end -- (the reputations' pane open: its box as it is now)
end
function ns:SkillBarID() local rec = Record() return rec and rec.id or nil end

-- The skill let go, the reputation shown kept (a reputation picked to be shown in its place)
local function Release(why)
  local all = Store()
  if all then all[Me()] = nil; if not next(all) then ns.sv.skillBars = nil end end
  last = why
  if box then box:Sync() end
end

-- The reputations' pane: the reputation holding the skill's place shown as not followed (its box unticked); its box
-- ticked again: that reputation picked, the skill let go
local function Holder()
  local rec = Record()
  return rec and rec.w and WatchedID() == rec.w and rec.w or nil
end
local function SelectedFaction()
  if not (C_Reputation and C_Reputation.GetSelectedFaction and C_Reputation.GetFactionDataByIndex) then return nil end
  local ok, index = pcall(C_Reputation.GetSelectedFaction)
  if not ok or type(index) ~= "number" or index <= 0 then return nil end
  local okD, data = pcall(C_Reputation.GetFactionDataByIndex, index)
  return okD and type(data) == "table" and data.factionID or nil
end
local function RepBox()
  local detail = ReputationFrame and ReputationFrame.ReputationDetailFrame
  return detail, detail and detail.WatchFactionCheckbox
end
local function SyncRepBox()
  local _, check = RepBox()
  local holder = Holder()
  if check and holder and SelectedFaction() == holder and check.GetChecked and check:GetChecked() then check:SetChecked(false) end
end
ns.SkillBarSyncRepBox = SyncRepBox
local function HookRepPane()
  local detail, check = RepBox()
  if not (detail and check) or check.claraSkillHooked then return end
  check.claraSkillHooked = true
  if type(detail.Refresh) == "function" then hooksecurefunc(detail, "Refresh", SyncRepBox) end
  check:HookScript("OnClick", function(self)
    -- (after the game's own: ticked on the reputation holding the place, that one is shown now, the skill let go)
    local holder = Holder()
    if holder and self:GetChecked() and SelectedFaction() == holder then
      Release("unticked: the reputation holding its place picked to be shown (" .. tostring(holder) .. ")")
      DrawAll()
    end
  end)
end
ns.SkillBarHookRepPane = HookRepPane

-- The skill picked in the Skills pane (the game's)
local function Picked()
  if not (C_SkillInfo and C_SkillInfo.GetSelectedSkill and C_SkillInfo.GetSkillLineInfo) then return nil end
  local ok, index = pcall(C_SkillInfo.GetSelectedSkill)
  if not ok or type(index) ~= "number" or index <= 0 then return nil end
  local okInfo, info = pcall(C_SkillInfo.GetSkillLineInfo, index)
  if okInfo and type(info) == "table" and not info.isHeader and type(info.skillID) == "number" then return info end
end

-- The box: at the foot of the game's skill pane (as the reputations' boxes), on ClassicUI's grey foot when it has one
local function MakeBox(detail)
  if box or type(detail) ~= "table" then return end
  box = CreateFrame("CheckButton", "ClaraSkillBarCheckbox", detail)
  box:SetSize(26, 26)
  box:SetNormalAtlas("checkbox-minimal", true)
  box:SetPushedAtlas("checkbox-minimal", true)
  box:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
  pcall(function() box:GetCheckedTexture():SetAtlas("checkmark-minimal", true) end) -- (the reputations' boxes')
  box.Label = box:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  box.Label:SetPoint("LEFT", box, "RIGHT", 2, 0)
  box.Label:SetJustifyH("LEFT")
  box.Label:SetText(SHOW_FACTION_ON_MAINSCREEN or "Show as Experience Bar")
  box:SetHitRectInsets(0, -(box.Label:GetStringWidth() or 150), 0, 0)
  function box:Sync()
    local info = Picked()
    local foot = detail.fcuiFoot
    self:ClearAllPoints()
    if foot and foot.IsShown and foot:IsShown() then
      self:SetParent(foot)
      self:SetPoint("LEFT", foot, "LEFT", 2, 0)
      self:SetFrameLevel(foot:GetFrameLevel() + 2)
    else
      local host = detail.Footer or detail
      self:SetParent(host)
      self:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", -4, 0)
    end
    self:SetShown(info ~= nil)
    self:SetChecked(info ~= nil and info.skillID == ns:SkillBarID())
  end
  box:SetScript("OnClick", function(self)
    local info = Picked()
    if self:GetChecked() and info then ns:SetSkillBar(info.skillID) else ns:SetSkillBar(nil) end
    if PlaySound and SOUNDKIT then
      PlaySound(self:GetChecked() and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
    end
  end)
  box:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(ns.L.SKILLBAR_TIP, 1, 0.82, 0, true)
    GameTooltip:Show()
  end)
  box:SetScript("OnLeave", function() GameTooltip:Hide() end)
  if type(detail.Refresh) == "function" then hooksecurefunc(detail, "Refresh", function() box:Sync() end) end
  detail:HookScript("OnShow", function() box:Sync() end)
  -- another skill picked in the list: the game redraws its pane through its own event, its Refresh kept before the
  -- hook above (the box would stay as it was for the skill before): the box synced on that event too
  if EventRegistry and EventRegistry.RegisterCallback then
    EventRegistry:RegisterCallback("SkillsFrame.NewSkillLineSelected", function() box:Sync() end, box)
  end
  box:Sync()
end
ns.SkillBarBox = function() return box end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event)
  if event == "PLAYER_LOGIN" then
    self:RegisterEvent("PLAYER_ENTERING_WORLD")
    self:RegisterEvent("SKILL_LINES_CHANGED")
    self:RegisterEvent("UPDATE_FACTION")
    self:RegisterEvent("PLAYER_LEVEL_UP")
    local skills = SkillsFrame
    if type(skills) == "table" then MakeBox(skills.SkillDetailFrame) end
    HookRepPane()
    if SkillsFrame and SkillsFrame.HookScript then
      SkillsFrame:HookScript("OnShow", function() if box then box:Sync() end end)
    end
  end
  local rec = Record()
  if rec and event == "UPDATE_FACTION" then
    -- another reputation picked to be shown, or the one shown taken off: the skill unticked (one shown at once)
    local now = WatchedID()
    if rec.w and now and now ~= rec.w then
      -- (another reputation picked to be shown: it takes the place, the skill let go)
      Release("unticked: another reputation picked to be shown (" .. tostring(rec.w) .. " -> " .. tostring(now) .. ")")
    elseif not now then
      -- (the reputation holding the place taken off: another one holds it, the skill kept)
      local first = FirstFaction()
      if first and Watch(first) then
        rec.w, rec.f = first, first
        last = "kept: the reputation holding its place taken off, " .. first .. " holds it now"
      end
    elseif not rec.w then
      rec.w = now
    end
    SyncRepBox()
  elseif rec and event == "PLAYER_ENTERING_WORLD" and not Skill(rec.id) then
    last = "kept, the skill not known now (" .. tostring(rec.id) .. ")"
  end
  DrawAll()
  if box and event == "SKILL_LINES_CHANGED" then box:Sync() end
end)

function ns:SkillBarReport()
  local rec = Record()
  local info = rec and Skill(rec.id)
  local bars, drawnOver = 0, 0
  for _, bar in ipairs(RepBars()) do
    bars = bars + 1
    if hid[bar] then drawnOver = drawnOver + 1 end
  end
  return ("skill as the experience bar: %s, the reputation shown %s, the game's reputation bars %d (drawn over %d), box %s, last: %s")
    :format(rec and (tostring(rec.id) .. (info and (" " .. SkillText(info)) or " (not known now)")) or "none",
      tostring(WatchedID()) .. (rec and rec.f and " (shown by Clara)" or ""), bars, drawnOver,
      box and (box:IsShown() and "shown" or "hidden") or "not made", last)
end
