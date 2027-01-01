local C_Timer = ClaraTimerProxy or C_Timer; local hooksecurefunc = ClaraHookProxy or hooksecurefunc; local ADDON, ns = ...

-- Three things about the game's windows:
--  * the world map open, a window the game's panel manager puts beside the map (the macros', opened with /m) put at
--    the left, where it opens alone, when it fits there left of the map (the map drawn in the middle of the screen:
--    the manager counts it as at the left, and the window landed over the map);
--  * the stopwatch under the world map (the game's stopwatch is a dialog, over the map), back over the rest once the
--    map is closed;
--  * a loading screen no longer closes the windows that were open (the game closes them all as the new zone comes):
--    the player's own windows (the character's, the social and guild windows, the map, the macros, the dungeon
--    journal, achievements, calendar...), the profession open and the inspection, opened again as the loading screen
--    ends. Never a window of an NPC (mail, merchant, bank, trainer: that talk is over), and never a window whose
--    buttons the game protects: the bags, the spellbook and talents, the collections (toys), group finder and PvP,
--    the raid window. Opened by an addon, the game would refuse an item, a spell or a toy used from them in a fight
--    (their buttons set up by the addon's call), so these stay closed as the game leaves them.

local function Screen(f) return f:GetEffectiveScale() / UIParent:GetEffectiveScale() end
local function Locked(f)
  if not (InCombatLockdown and InCombatLockdown()) then return false end
  local ok, protected = pcall(f.IsProtected, f)
  return ok and protected
end

---------------------------------------------------------------------------
-- A window beside the map: at the left when it fits there
---------------------------------------------------------------------------
local LEFT_OFFSET, SPACING = 16, 32 -- (the panel manager's own: UIPanelLayoutFrame)
local fitting
local function FitLeftOfMap()
  if fitting or type(GetUIPanel) ~= "function" then return end
  if ns.QolRuns and ns:QolRuns("classicui") then return end -- (ClassicUI lays its row of windows out itself)
  local map = WorldMapFrame
  if not (map and map:IsShown()) then return end
  local mapLeft = map:GetLeft()
  if not mapLeft then return end
  mapLeft = mapLeft * Screen(map)
  fitting = true
  local x = LEFT_OFFSET
  for _, key in ipairs({ "center", "right" }) do
    local ok, p = pcall(GetUIPanel, key)
    if ok and type(p) == "table" and p ~= map and p.IsShown and p:IsShown() and not Locked(p) then
      local left, top, width = p:GetLeft(), p:GetTop(), p:GetWidth()
      if left and top and width then
        local s = Screen(p)
        left, top, width = left * s, top * s, width * s
        -- (over the map, and room for it left of the map)
        if left + width > mapLeft and x + width <= mapLeft + 1 then
          local scale = p:GetScale()
          p:ClearAllPoints()
          p:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x / scale, (top - UIParent:GetHeight()) / scale)
          x = x + width + SPACING
        end
      end
    end
  end
  fitting = nil
end
ns.FitLeftOfMap = FitLeftOfMap -- (for the tests)
for _, name in ipairs({ "ShowUIPanel", "HideUIPanel", "UpdateUIPanelPositions" }) do
  if type(_G[name]) == "function" then hooksecurefunc(name, function() pcall(FitLeftOfMap) end) end
end
-- (the manager's own layouts, not through those: a window resized, the UI scale)
if type(FramePositionDelegate) == "table" and type(FramePositionDelegate.UpdateUIPanelPositions) == "function" then
  hooksecurefunc(FramePositionDelegate, "UpdateUIPanelPositions", function() pcall(FitLeftOfMap) end)
end

---------------------------------------------------------------------------
-- The stopwatch under the map
---------------------------------------------------------------------------
local STRATA = { "BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN", "FULLSCREEN_DIALOG", "TOOLTIP" }
local function Below(strata)
  for i, s in ipairs(STRATA) do if s == strata then return STRATA[math.max(1, i - 1)] end end
  return "LOW"
end
local function StopwatchStrata()
  local watch = _G.StopwatchFrame
  if not (watch and watch.SetFrameStrata) then return end
  watch.claraStrata = watch.claraStrata or watch:GetFrameStrata() -- (its own: DIALOG)
  local map = WorldMapFrame
  local want = (map and map:IsShown()) and Below(map:GetFrameStrata()) or watch.claraStrata
  if watch:GetFrameStrata() ~= want then watch:SetFrameStrata(want) end
end
ns.StopwatchStrata = StopwatchStrata
local mapHooked, watchHooked
local function HookStrata()
  if not mapHooked and WorldMapFrame and WorldMapFrame.HookScript then
    mapHooked = true
    WorldMapFrame:HookScript("OnShow", function() pcall(StopwatchStrata) end) -- (after the game's own: its strata set)
    WorldMapFrame:HookScript("OnHide", function() pcall(StopwatchStrata) end)
  end
  if not watchHooked and _G.StopwatchFrame and _G.StopwatchFrame.HookScript then
    watchHooked = true
    _G.StopwatchFrame:HookScript("OnShow", function() pcall(StopwatchStrata) end)
    pcall(StopwatchStrata)
  end
end

---------------------------------------------------------------------------
-- The windows kept through a loading screen
---------------------------------------------------------------------------
function ns:KeepWindows() return not self.sv or self.sv.keepWindows ~= false end
function ns:SetKeepWindows(on) if on then self.sv.keepWindows = nil else self.sv.keepWindows = false end end

-- The player's own windows (never an NPC's)
local PANELS = {}
for _, name in ipairs({ "CharacterFrame", "FriendsFrame", "CommunitiesFrame", "GuildFrame", "EncounterJournal",
  "AchievementFrame", "MacroFrame", "WorldMapFrame", "CalendarFrame", "TimeManagerFrame", "DressUpFrame",
  "ChannelFrame", "QuestLogFrame" }) do
  PANELS[name] = true
end
local AREAS = { "left", "doublewide", "center", "right", "fullscreen" }
local PROFESSION_FRAMES = { "ProfessionsFrame", "TradeSkillFrame" }

-- Others to keep: { open = function() -> anything to keep or nil, reopen = function(kept) } (Clara's quest log)
ns.keptWindows = ns.keptWindows or {}

local kept, keptAt, last = nil, nil, "nothing yet"
local function Shown(name) local f = _G[name]; return type(f) == "table" and f.IsShown and f:IsShown() and f or nil end

local function Snapshot()
  if not ns:KeepWindows() then kept = nil; return end
  local k = { panels = {}, others = {} }
  local seen = {}
  for _, key in ipairs(AREAS) do -- (in the manager's order: left first)
    local ok, p = pcall(GetUIPanel, key)
    local name = ok and type(p) == "table" and p.GetName and p:GetName()
    if name and PANELS[name] and p:IsShown() and not seen[name] then seen[name] = true; k.panels[#k.panels + 1] = name end
  end
  for name in pairs(PANELS) do
    if not seen[name] and Shown(name) then seen[name] = true; k.panels[#k.panels + 1] = name end
  end
  -- the profession open (its own, not a link, a guild's or an NPC's)
  local api = C_TradeSkillUI
  for _, name in ipairs(PROFESSION_FRAMES) do
    if Shown(name) and api and api.GetBaseProfessionInfo then
      local linked = (api.IsTradeSkillLinked and api.IsTradeSkillLinked()) or (api.IsTradeSkillGuild and api.IsTradeSkillGuild())
        or (api.IsNPCCrafting and api.IsNPCCrafting())
      local ok, info = pcall(api.GetBaseProfessionInfo)
      if not linked and ok and type(info) == "table" and type(info.professionID) == "number" and info.professionID > 0 then
        k.profession = info.professionID
      end
      break
    end
  end
  -- the inspection: whom
  local inspect = Shown("InspectFrame")
  if inspect and type(inspect.unit) == "string" and UnitGUID then
    local guid = UnitGUID(inspect.unit)
    if guid and not (issecretvalue and issecretvalue(guid)) then k.inspect = { unit = inspect.unit, guid = guid } end
  end
  for i, w in ipairs(ns.keptWindows) do
    local ok, v = pcall(w.open)
    if ok and v then k.others[i] = v end
  end
  local any = #k.panels > 0 or k.profession or k.inspect or next(k.others)
  kept, keptAt = any and k or nil, GetTime()
end

local reopenAfterFight
local function Reopen()
  local k = kept
  kept = nil
  if not k then return end
  if InCombatLockdown and InCombatLockdown() then kept = k; reopenAfterFight = true; return end
  local opened = {}
  for _, name in ipairs(k.panels) do
    local f = _G[name]
    if type(f) == "table" and not f:IsShown() then
      local ok = pcall(ShowUIPanel, f)
      if ok and f:IsShown() then opened[#opened + 1] = name end
    end
  end
  if k.profession and C_TradeSkillUI and C_TradeSkillUI.OpenTradeSkill then
    local ok, done = pcall(C_TradeSkillUI.OpenTradeSkill, k.profession)
    if ok and done ~= false then opened[#opened + 1] = "profession " .. k.profession end
  end
  if k.inspect and InspectUnit and UnitGUID then
    local unit = k.inspect.unit
    local ok, same = pcall(function() return UnitGUID(unit) == k.inspect.guid and CanInspect(unit) end)
    if ok and same then pcall(InspectUnit, unit); opened[#opened + 1] = "inspect" end
  end
  for i, v in pairs(k.others) do
    local w = ns.keptWindows[i]
    if w and pcall(w.reopen, v) then opened[#opened + 1] = w.name or ("other " .. i) end
  end
  last = #opened > 0 and ("opened again: " .. table.concat(opened, ", ")) or "nothing to open again"
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, ...)
  if event == "PLAYER_LEAVING_WORLD" then
    pcall(Snapshot)
  elseif event == "PLAYER_ENTERING_WORLD" then
    HookStrata()
    local login, reload = ...
    if login or reload then kept = nil; return end
    -- (after the game's own handler has closed them all: the next frame)
    if kept and keptAt and GetTime() - keptAt < 600 then
      C_Timer.After(0, function() pcall(Reopen) end)
    else
      kept = nil
    end
  elseif event == "PLAYER_REGEN_ENABLED" then
    if reopenAfterFight then reopenAfterFight = nil; pcall(Reopen) end
  elseif event == "ADDON_LOADED" then
    local name = ...
    if name == "Blizzard_TimeManager" or name == "Blizzard_WorldMap" then HookStrata() end
  end
end)
for _, e in ipairs({ "PLAYER_LEAVING_WORLD", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "ADDON_LOADED" }) do
  pcall(events.RegisterEvent, events, e)
end
HookStrata()

-- /cl souris
function ns:WindowPlacesReport()
  local watch = _G.StopwatchFrame
  return ("windows: kept through loading screens %s, last: %s; stopwatch strata %s"):format(
    tostring(ns:KeepWindows()), last, watch and watch:GetFrameStrata() or "not loaded")
end
