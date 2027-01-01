local C_Timer = ClaraTimerProxy or C_Timer; local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - WoW Forever's blue dots.
--   The Legacy Challenges window's categories: a dot on each category holding a challenge earned and not viewed yet,
--   and on its parents (a folded category shows its children's), as the Legacy button's dot says one is waiting. The
--   game works its categories out once, as it loads (Blizzard_LegacyChallengeTracker), when the parents of a category
--   are not always known yet: a category, or its parent, then shows no dot though the button shows one. Clara works
--   them out again each time a category is drawn, from the game's own list of challenges not viewed
--   (LegacyChallengesUnviewed: only read), and shows the dot the game left out (nothing of the game's called).
--   Once Blizzard has fixed it (a newer build than the one the fault was seen on, and the game's own dots right in 3
--   sessions in a row), a window says so, on every account, and Clara's mending stops.
--   The blue dots hidden everywhere (the menu bar's buttons, the game menu's Edit Mode button, the Legacy window's
--   categories): a box on Clara's pages, ticked by default on the player's own accounts only (the ones the Windows
--   script brings the others' data to; never a friend's account played on this computer), unticked elsewhere.

local ADDON, ns = ...
local L = ns.L

local TOP_LEVEL = -1 -- (GetCategoryInfo's parent of a top level category)
local FIXED_SESSIONS = 3

local function Build() local _, build = GetBuildInfo() return tostring(build or "?") end

---------------------------------------------------------------------------
-- The option: the blue dots hidden
---------------------------------------------------------------------------
-- (nil: the default, ticked on the player's own accounts; true or false: the player's choice)
function ns:HideBlueDots()
  local v = self.sv and self.sv.hideBlueDots
  if v ~= nil then return v == true end
  local S = self.Sync
  return S and S.ThisAccountOwn and S.ThisAccountOwn() or false
end

local overlays = setmetatable({}, { __mode = "k" }) -- the menu bar's dots hooked -> shown by the game
local legacyButtons = setmetatable({}, { __mode = "k" })
local Dot -- (below)

function ns:SetHideBlueDots(on)
  if not self.sv then return end
  self.sv.hideBlueDots = on and true or false
  for overlay, wanted in pairs(overlays) do
    if on then overlay:Hide() elseif wanted then overlay:Show() end
  end
  for button in pairs(legacyButtons) do Dot(button) end
end

-- The menu bar's buttons: each one's dot (its NotificationOverlay), hidden while the box is ticked; what the game
-- wants kept, to show it again once unticked
local MICRO = { "CharacterMicroButton", "ProfessionMicroButton", "PlayerSpellsMicroButton", "SpellbookMicroButton",
  "TalentMicroButton", "AchievementMicroButton", "QuestLogMicroButton", "GuildMicroButton", "LFDMicroButton",
  "CollectionsMicroButton", "EJMicroButton", "StoreMicroButton", "MainMenuMicroButton", "HelpMicroButton",
  "HousingMicroButton", "LegacyMicroButton" }
local function HookMicro()
  for _, name in ipairs(MICRO) do
    local button = _G[name]
    local overlay = type(button) == "table" and button.NotificationOverlay
    if overlay and overlays[overlay] == nil and type(button.SetHasNotification) == "function" then
      overlays[overlay] = overlay:IsShown() and true or false
      hooksecurefunc(button, "SetHasNotification", function(_, has)
        overlays[overlay] = has and true or false
        if has and ns:HideBlueDots() then overlay:Hide() end
      end)
      if ns:HideBlueDots() then overlay:Hide() end
    end
  end
  -- the game menu's dot on Edit Mode (shown as the menu opens)
  local menuDot = GameMenuFrame and GameMenuFrame.EditModeNotification
  if menuDot and not menuDot.claraDots and menuDot.HookScript then
    menuDot.claraDots = true
    menuDot:HookScript("OnShow", function(self) if ns:HideBlueDots() then self:Hide() end end)
  end
end

---------------------------------------------------------------------------
-- The Legacy window's categories
---------------------------------------------------------------------------
local function Unviewed()
  local t = rawget(_G, "LegacyChallengesUnviewed")
  return type(t) == "table" and t or nil
end

-- Each category holding a challenge not viewed, and its parents. gameWay: only the category kept with the challenge
-- (as the game does; else also the one the game gives it now)
local function Categories(gameWay)
  local set = {}
  local t = Unviewed()
  if not t then return set end
  for achievement, kept in pairs(t) do
    local ids = { kept }
    if not gameWay and GetAchievementCategory then
      local ok, now = pcall(GetAchievementCategory, achievement)
      if ok and type(now) == "number" and now ~= kept then ids[2] = now end
    end
    for _, id in ipairs(ids) do
      local guard = 0
      while type(id) == "number" and id ~= TOP_LEVEL and not set[id] and guard < 20 do
        set[id] = true
        guard = guard + 1
        local ok, _, parent = pcall(GetCategoryInfo, id)
        id = ok and parent or nil
      end
    end
  end
  return set
end
ns.LegacyDotCategories = Categories -- (the tests)

-- Blizzard's fix found: its build, said once
local function Fixed() return ns.sv and ns.sv.legacyDots and ns.sv.legacyDots.fixed ~= nil end

Dot = function(button)
  local icon = button and button.NotificationIcon
  if not icon then return end
  legacyButtons[button] = true
  if ns:HideBlueDots() then icon:Hide() return end
  if Fixed() then return end
  local node = button.node
  local data = node and node.GetData and node:GetData()
  local info = data and data.categoryInfo
  if not (info and info.id) then return end
  if Categories()[info.id] then icon:Show() end
end
ns.LegacyDot = function(button) Dot(button) end -- (the tests)

local function HookLegacy()
  local mixin = rawget(_G, "LegacyChallengeCategoryMixin")
  if type(mixin) ~= "table" or mixin.claraDots or type(mixin.RefreshNotificationIcon) ~= "function" then return end
  mixin.claraDots = true
  -- (the category buttons are made from this mixin after it loads: each one takes the hooked function)
  hooksecurefunc(mixin, "RefreshNotificationIcon", function(button) Dot(button) end)
end

---------------------------------------------------------------------------
-- Blizzard's fix: each session, the game's own categories set against the same reckoning (the category kept with
-- each challenge, its parents). One missing: the fault is there on this build. None missing, the list not empty, on a
-- build newer than the fault's: one session more; three in a row, it is fixed (said once; Clara's mending stops).
---------------------------------------------------------------------------
local function Store()
  ns.sv.legacyDots = type(ns.sv.legacyDots) == "table" and ns.sv.legacyDots or {}
  return ns.sv.legacyDots
end

function ns:LegacyDotsCheck()
  if not self.sv or Fixed() then return end
  local util = rawget(_G, "LegacyChallengeViewedUtil")
  if type(util) ~= "table" or type(util.CategoryHasUnviewedChallenges) ~= "function" then return end
  local want = Categories(true)
  if next(want) == nil then return end
  local missing = 0
  for id in pairs(want) do
    local ok, has = pcall(util.CategoryHasUnviewedChallenges, id)
    if not (ok and has) then missing = missing + 1 end
  end
  local s, build = Store(), Build()
  s.lastCheck = { build = build, missing = missing }
  if missing > 0 then
    s.broken = s.broken or build -- (the build the fault was first seen on)
    s.brokenNow = build
    s.good = nil
    return
  end
  if not s.broken or s.brokenNow == build then return end -- (never seen broken, or broken on this very build)
  s.good = (s.good and s.good.build == build) and { build = build, n = s.good.n + 1 } or { build = build, n = 1 }
  if s.good.n >= FIXED_SESSIONS then
    s.fixed = build
    -- (said on every account, the dots hidden or not)
    local text = L.LEGACY_DOTS_FIXED
    if not (ns.Ask and ns:Ask(text, false, { OKAY or "OK" })) and DEFAULT_CHAT_FRAME then
      DEFAULT_CHAT_FRAME:AddMessage(text, 1, 0.82, 0)
    end
  end
end

function ns:LegacyDotsReport()
  local s = self.sv and self.sv.legacyDots or {}
  local last = s.lastCheck
  local n = 0
  for _ in pairs(Unviewed() or {}) do n = n + 1 end
  return ("blue dots: hidden %s (own account %s); Legacy challenges not viewed %d; the game's categories %s; fault seen on %s; fixed %s"):format(
    tostring(self:HideBlueDots()), tostring(self.Sync and self.Sync.ThisAccountOwn and self.Sync.ThisAccountOwn() or false), n,
    last and (last.missing > 0 and (last.missing .. " missing (build " .. last.build .. ")") or ("right (build " .. last.build .. ")")) or "not checked",
    tostring(s.broken or "-"), tostring(s.fixed or "no"))
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function()
  HookMicro()
  if EventUtil and EventUtil.ContinueOnAddOnLoaded then
    EventUtil.ContinueOnAddOnLoaded("Blizzard_LegacySystem", HookLegacy)
    EventUtil.ContinueOnAddOnLoaded("Blizzard_MicroMenu", HookMicro)
  end
  -- (the session's check, the game's data in place)
  C_Timer.After(10, function() ns:LegacyDotsCheck() end)
end)
