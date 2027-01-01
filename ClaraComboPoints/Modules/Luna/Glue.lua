local C_Timer = ClaraTimerProxy or C_Timer; local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - Luna's frames tied to Clara's own features (the module's last file; Luna turned off, none of it
-- runs and Clara's features stay on the game's frames, as they were):
--  * a double left click on Luna's target frame follows the target, as on the game's portrait (TargetMacro.lua: the
--    frame's own click, armed by the first; Shift + double clicks, the ClaraFollow macro);
--  * Shift + double left click on a member in Luna's party and raid frames follows them (TargetMacro.lua);
--  * the aggro highlight (Clara's ClassicAggroHighlight, when that module runs) on Luna's party and raid frames, in a
--    group only;
--  * Luna's raid frame showing the player alone (its "Show solo", on by default): Clara's Solo Raid Frame steps aside;
--  * the PvP timer by the PvP icon of Luna's player frame (Luna has none): "4 m 32", "32" under a minute (Clara's box
--    for the seconds; unticked, the game's own "4 m").
-- Hooked as Luna's frames come (at login, after a fight, as the group changes): never in a fight.
local _, ClaraNS = ...
if not (type(ClaraNS) == "table" and ClaraNS.LunaRuns) then return end
local ns, LUF = ClaraNS, ClaraNS.LunaPrivate

local issecret = issecretvalue or function() return false end

-- Luna's party and raid headers (not their targets': no follow, no aggro there), and each unit button of theirs
local function EachMember(fn)
  for key, header in pairs(LUF.frameIndex or {}) do
    if type(key) == "string" and (key:match("^raid%d$") or key == "party" or key == "partypet" or key == "raidpet")
      and type(header) == "table" and header.GetAttribute then
      for i = 1, 40 do
        local button = header:GetAttribute("child" .. i)
        if not button then break end
        fn(button)
      end
    end
  end
end

local function UnitOf(button)
  local ok, unit = pcall(function() return button.unit or button:GetAttribute("unit") end)
  if ok and type(unit) == "string" and not issecret(unit) then return unit end
  return nil
end

---------------------------------------------------------------------------
-- The aggro highlight
---------------------------------------------------------------------------
local function Aggro()
  if not ns.AggroHighlightPaint then return end
  EachMember(function(button)
    if button:IsVisible() then ns.AggroHighlightPaint(button, UnitOf(button)) end
  end)
end

---------------------------------------------------------------------------
-- The PvP timer on Luna's player frame
---------------------------------------------------------------------------
local timer, timerFrame
local function TimerText()
  local ms = GetPVPTimer and GetPVPTimer()
  if type(ms) ~= "number" or issecret(ms) or ms < 0 then return nil end
  if ns.PvpSeconds and ns:PvpSeconds() and ns.PvpTimerText then return ns.PvpTimerText(ms) end
  return SecondsToTimeAbbrev(math.floor(ms / 1000)) -- (the game's own "4 m")
end
local function TimerPlace()
  local frame = timerFrame
  local icon = frame and frame.PvPIndicator
  timer:ClearAllPoints()
  if type(icon) == "table" and icon.IsShown and icon:IsShown() then
    timer:SetPoint("RIGHT", icon, "LEFT", 2, 0) -- (as the game's, by its icon)
  else
    timer:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", 0, 2)
  end
end
local elapsedSince = 0
local function TimerTick(_, elapsed)
  elapsedSince = elapsedSince + (elapsed or 0)
  if elapsedSince < 0.2 then return end
  elapsedSince = 0
  local text = IsPVPTimerRunning and IsPVPTimerRunning() and TimerText()
  if not text then
    timer:Hide()
    timer.ticker:SetScript("OnUpdate", nil)
    return
  end
  TimerPlace()
  timer:SetText(text)
  timer:Show()
end
local function TimerStart()
  if not timer then return end
  elapsedSince = 1
  timer.ticker:SetScript("OnUpdate", TimerTick)
  TimerTick(nil, 0)
end
local function TimerMake()
  local frame = LUF.frameIndex and LUF.frameIndex.player
  if timer or type(frame) ~= "table" or not frame.CreateFontString then return end
  timerFrame = frame
  local parent = frame.toplevel or frame
  timer = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  timer:Hide()
  timer.ticker = CreateFrame("Frame", nil, parent)
  TimerStart()
end
ns.LunaPvpTimer = function() return timer end -- (for its test)

---------------------------------------------------------------------------
-- The solo raid frame
---------------------------------------------------------------------------
local function LunaShowsSolo()
  local raid = LUF.db and LUF.db.profile and LUF.db.profile.units and LUF.db.profile.units.raid
  return type(raid) == "table" and raid.enabled and raid.showSolo and true or false
end
local function Solo()
  if ns.SoloRaidFrameArm then ns.SoloRaidFrameArm(not LunaShowsSolo()) end
end
ns.LunaShowsSolo = LunaShowsSolo -- (for its test)

---------------------------------------------------------------------------
-- Tied as Luna's frames come
---------------------------------------------------------------------------
local function Tie()
  if not LUF.frameIndex then return end
  if InCombatLockdown() then return end
  if ns.HookTargetFollow and LUF.frameIndex.target then ns.HookTargetFollow(LUF.frameIndex.target) end
  if ns.HookRaidFollow then EachMember(ns.HookRaidFollow) end
  -- (Alt + double left click: the focus, FocusClick.lua; on Luna's focus frame: cleared)
  if ns.FocusClickFrame then
    for _, key in ipairs({ "target", "targettarget", "focustarget" }) do
      if LUF.frameIndex[key] then ns.FocusClickFrame(LUF.frameIndex[key], "focus") end
    end
    if LUF.frameIndex.focus then ns.FocusClickFrame(LUF.frameIndex.focus, "clear") end
    EachMember(function(button) ns.FocusClickFrame(button, "focus") end)
  end
  TimerMake()
  Solo()
  Aggro()
end
ns.LunaTie = Tie -- (for its test)

-- (Luna's option pages changed: the solo frame's rule read again)
if type(LUF.ReloadAll) == "function" then hooksecurefunc(LUF, "ReloadAll", function() if not InCombatLockdown() then Solo() end end) end
if type(LUF.Reload) == "function" then hooksecurefunc(LUF, "Reload", function() if not InCombatLockdown() then Solo() end end) end
if type(LUF.ReloadHeaderUnits) == "function" then
  hooksecurefunc(LUF, "ReloadHeaderUnits", function() if not InCombatLockdown() then Solo() Tie() end end)
end

local events = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "GROUP_ROSTER_UPDATE",
  "GROUP_LEFT", "UNIT_THREAT_SITUATION_UPDATE", "UNIT_THREAT_LIST_UPDATE", "PVP_TIMER_UPDATE" }) do
  events:RegisterEvent(e)
end
events:SetScript("OnEvent", function(_, event)
  if event == "UNIT_THREAT_SITUATION_UPDATE" or event == "UNIT_THREAT_LIST_UPDATE" then Aggro() return end
  if event == "PVP_TIMER_UPDATE" then TimerStart() return end
  Aggro() -- (the group changed: in a fight too)
  -- (after Luna's own handler of the same event: its frames made first, its file loaded before this one)
  if C_Timer and C_Timer.After then C_Timer.After(0, Tie) else Tie() end
  if event == "PLAYER_ENTERING_WORLD" then TimerStart() end
end)
