local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - The inspect window's tabs at its foot again: Character, PvP and Talents, as the window had them
-- before WoW Forever moved them to the side (Character, PvP, Guild there), and Guild after them while the player is in a
-- guild. The game's own foot tabs (Blizzard_InspectUI/Camelot: InspectFrameTab1 to 3, still in the window, hidden) are
-- shown and laid out on the game's own step between foot tabs (PanelTemplates_AnchorTabs), in the game's own look; the
-- side tabs are hidden. Its state in /cl souris (the "inspect tabs" line).
-- No Talents tab any more: it opened the game's talents window from Clara's code, whose opening shows the empty slots
-- of the action bars (MultiActionBar_ShowAllGrids); done by an addon, the game marks the bars touched by it
-- (showAllButtons) and, in a later fight, refuses to lay them out (MainStatusTrackingBarContainer:SetPointBase blocked:
-- the bars vanished until a /reload). The game lets no addon open that window cleanly: the game's own menu does it
-- (right click on the player > Inspect Talents).

local ADDON, ns = ...

local STEP = 3 -- (the game's own step between foot tabs: PanelTemplates_AnchorTabs)
local issecret = issecretvalue or function() return false end

local tab, laidOut, pending
local last = "nothing yet"
local events = CreateFrame("Frame")

local function Window() return _G.InspectFrame end

local function InspectedUnit()
  local f = Window()
  local unit = f and rawget(f, "unit")
  if type(unit) == "string" and not issecret(unit) then return unit end
  return nil
end

local function GUIDOf(unit)
  if not unit then return nil end
  local ok, guid = pcall(UnitGUID, unit)
  if ok and type(guid) == "string" and not issecret(guid) then return guid end
  return nil
end

-- As the game's menu tells it (UnitPopupInspectTalentsButtonMixin:IsEnabled), and not in a fight (fighting: the fight
-- starting, PLAYER_REGEN_DISABLED being sent just before the lockdown starts)
local function CanOpen(unit, fighting)
  if not unit or fighting or InCombatLockdown() then return false end
  local ok, can = pcall(function()
    if UnitIsDeadOrGhost("player") then return false end
    return CanInspect(unit) and true or false
  end)
  return ok and can == true
end

local function Refresh(fighting)
  local f = Window()
  if not (tab and f and f:IsShown()) then return end -- (no tab made any more: nothing)
  if CanOpen(InspectedUnit(), fighting) then
    PanelTemplates_DeselectTab(tab)
  else
    PanelTemplates_SetDisabledTabState(tab)
  end
end

-- The foot tabs shown and laid out; the side tabs hidden. Left to ClassicUI's windows where they lay them (on Era's row).
local function Layout()
  local f = Window()
  if not f or ns.InspectTabsEra then return end
  local character, pvp, guild = _G.InspectFrameTab1, _G.InspectFrameTab2, _G.InspectFrameTab3
  if not (character and pvp) then return end
  if not laidOut then
    laidOut = true
    pvp:ClearAllPoints()
    pvp:SetPoint("TOPLEFT", character, "TOPRIGHT", STEP, 0)
    if guild then
      guild:ClearAllPoints()
      guild:SetPoint("TOPLEFT", pvp, "TOPRIGHT", STEP, 0)
    end
  end
  if not character:IsShown() then character:Show() end
  if not pvp:IsShown() then pvp:Show() end
  local side = f.ModeTabs
  -- (the game shows its Guild side tab while the player is in a guild: InspectFrameMixin:UpdateTabs)
  local guilded = side and side.GuildTab and side.GuildTab:IsShown() and true or false
  if guild and guild:IsShown() ~= guilded then guild:SetShown(guilded) end
  if side and side:IsShown() then side:Hide() end
end

local function Forget()
  pending = nil
  events:UnregisterEvent("INSPECT_READY")
end

local function OnClick()
  if SOUNDKIT and SOUNDKIT.IG_CHARACTER_INFO_TAB then PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB) end
  if InCombatLockdown() then
    if UIErrorsFrame then UIErrorsFrame:AddMessage(ERR_NOT_IN_COMBAT or "You can't do that while in combat", 1, 0.1, 0.1) end
    last = "refused: in a fight"
    return
  end
  local unit = InspectedUnit()
  local guid = GUIDOf(unit)
  if not (guid and CanOpen(unit)) then
    last = "the player can't be inspected now"
    Refresh()
    return
  end
  -- (as the game's menu: asked again, the window opened once the answer is in)
  pending = { unit = unit, guid = guid }
  events:RegisterEvent("INSPECT_READY")
  NotifyInspect(unit)
  last = "the talents asked for"
end

local function Answer(guid)
  local wanted = pending
  if not (wanted and type(guid) == "string" and not issecret(guid) and guid == wanted.guid) then return end
  Forget()
  if InCombatLockdown() then
    last = "the answer came in a fight: not opened"
    return
  end
  if not (PlayerSpellsUtil and PlayerSpellsUtil.OpenToClassTalentsTab) then
    last = "the game's talents window not found"
    return
  end
  PlayerSpellsUtil.OpenToClassTalentsTab(wanted.unit)
  last = "the talents window opened"
end

local setUp
local function Setup()
  local f = Window()
  if setUp or type(f) ~= "table" or not f.HookScript then return nil end
  setUp = true
  f:HookScript("OnShow", function() Layout(); Refresh() end)
  f:HookScript("OnHide", Forget)
  if type(f.UpdateTabs) == "function" then
    hooksecurefunc(f, "UpdateTabs", function() Layout(); Refresh() end)
  end
  for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST" }) do
    events:RegisterEvent(e)
  end
  if f:IsShown() then Layout(); Refresh() end
  return nil
end

events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, event, arg)
  if event == "ADDON_LOADED" then
    if arg == "Blizzard_InspectUI" then Setup() end
  elseif event == "INSPECT_READY" then
    Answer(arg)
  else
    Refresh(event == "PLAYER_REGEN_DISABLED")
  end
end)
Setup() -- (already loaded: a /reload)

-- (for ClassicUI's windows: no Talents tab any more, its row of foot tabs without it)
function ns.InspectTalentsTab() Setup() return nil end

function ns:InspectTabsReport()
  local f = Window()
  local guild = _G.InspectFrameTab3
  return ("inspect tabs: talents tab %s, laid out by %s, window %s, guild tab %s, waiting for an answer %s, last: %s"):format(
    "none (the game's menu: Inspect Talents)",
    ns.InspectTabsEra and "ClassicUI's windows" or "Clara",
    f and (f:IsShown() and "shown" or "closed") or "not loaded",
    guild and (guild:IsShown() and "shown" or "hidden") or "none",
    tostring(pending ~= nil), last)
end
