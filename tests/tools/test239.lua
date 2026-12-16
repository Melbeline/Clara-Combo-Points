-- The game's windows (WindowPlaces.lua): the world map open, a window the panel manager puts beside it (the macros')
-- at the left when it fits there; the stopwatch under the map while the map is shown, back to its own strata after;
-- a loading screen: the player's own windows, the profession and the inspection opened again (not the bags, the
-- spellbook, the collections...), not at a login or a reload, after the fight when in one, never with the box unticked
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
GetBuildInfo = function() return "1.60.1", "71427", "Dec 14 2026", 16001 end
ClaraComboPointsDB = { qol = { nodesight = false, classicui = false, doesitdie = false, whatstraining = false,
  enhancedraidframes = false, names = false, lfgforever = false, buyemall = false, leatrix = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, mail = false, tullarange = false, tooltipanchor = false,
  money = false, prices = false, sniper = false, whocooldown = false, idtip = false, soloraidframe = false,
  enemycasts = false, fishing = false, unitscan = false, reverseengineering = false, xptext = false, luna = false } }

-- The game's panel manager: "left" at 16, "center" after it (+32); the map counted at the left but drawn in the middle
local SW = M.ScreenSize()
local slots = {}
function GetUIPanel(key) return slots[key] end
local function Layout()
  local x = 16
  for _, key in ipairs({ "left", "center" }) do
    local p = slots[key]
    if p then
      if key == "center" then x = x + 32 end
      p:ClearAllPoints()
      if p == WorldMapFrame then p:SetPoint("TOP", UIParent, "TOP", 0, -60) else p:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, -116) end
      x = x + p:GetWidth()
    end
  end
end
function UpdateUIPanelPositions() Layout() end
function ShowUIPanel(f)
  if slots.left ~= f and slots.center ~= f then
    if not slots.left then slots.left = f else slots.center = f end
  end
  f:Show(); Layout()
end
function HideUIPanel(f)
  for k, v in pairs(slots) do if v == f then slots[k] = nil end end
  if not slots.left and slots.center then slots.left, slots.center = slots.center, nil end
  f:Hide(); Layout()
end
local function Panel(name, w, h)
  local f = CreateFrame("Frame", name, UIParent); f:SetSize(w, h); f:Hide(); return f
end
WorldMapFrame = Panel("WorldMapFrame", 1000, 700); WorldMapFrame:SetFrameStrata("MEDIUM")
MacroFrame = Panel("MacroFrame", 338, 424)
CommunitiesFrame = Panel("CommunitiesFrame", 814, 426)
CharacterFrame = Panel("CharacterFrame", 338, 424)
PlayerSpellsFrame = Panel("PlayerSpellsFrame", 800, 600)
CollectionsJournal = Panel("CollectionsJournal", 700, 600)
ProfessionsFrame = Panel("ProfessionsFrame", 900, 600)
InspectFrame = Panel("InspectFrame", 338, 424)
-- the profession and inspection APIs
local tradeOpened, inspected, linked = {}, {}, false
C_TradeSkillUI = C_TradeSkillUI or {}
C_TradeSkillUI.GetBaseProfessionInfo = function() return { professionID = 333, professionName = "Enchanting" } end
C_TradeSkillUI.OpenTradeSkill = function(id) tradeOpened[#tradeOpened + 1] = id; ProfessionsFrame:Show(); return true end
C_TradeSkillUI.IsTradeSkillLinked = function() return linked end
C_TradeSkillUI.IsTradeSkillGuild = function() return false end
C_TradeSkillUI.IsNPCCrafting = function() return false end
local guids = { target = "Player-1-0000AAAA" }
local oldGUID = UnitGUID
UnitGUID = function(u) if guids[u] ~= nil then return guids[u] end return oldGUID and oldGUID(u) end
CanInspect = function(u) return guids[u] ~= nil end
InspectUnit = function(u) inspected[#inspected + 1] = u; InspectFrame.unit = u; ShowUIPanel(InspectFrame) end

S.class = "ROGUE"; S.locale = "enUS"
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD", true, false)
local function Run() while M.timers and #M.timers > 0 do M.RunTimer() end end
Run()
local function X(f) local _, _, _, x = f:GetPoint(1); return x end
local function Near(a, b) return a and b and math.abs(a - b) < 0.6 end

out("== the map open, then the macros (/m): at the left, where they open alone")
ShowUIPanel(WorldMapFrame)
ShowUIPanel(MacroFrame)
local mapLeft = WorldMapFrame:GetLeft()
check(mapLeft and mapLeft > 16 + 338, "the map in the middle (its left " .. tostring(mapLeft) .. ")")
check(Near(X(MacroFrame), 16), "the macros at the left (16): " .. tostring(X(MacroFrame)))
check(MacroFrame:GetRight() <= mapLeft + 0.6, "not over the map")
local _, _, _, _, y = MacroFrame:GetPoint(1)
check(Near(y, -116), "its height the manager's (-116): " .. tostring(y))
out("== the manager laying out again (a window shown or hidden): kept at the left")
UpdateUIPanelPositions()
check(Near(X(MacroFrame), 16), "still at the left after a layout")
HideUIPanel(MacroFrame)
out("== a window too wide for the room left of the map: left where the manager puts it")
ShowUIPanel(CommunitiesFrame)
check(Near(X(CommunitiesFrame), 16 + 1000 + 32), "the communities' window where the manager put it: " .. tostring(X(CommunitiesFrame)))
HideUIPanel(CommunitiesFrame)
out("== no map: the manager's place")
HideUIPanel(WorldMapFrame)
ShowUIPanel(CharacterFrame); ShowUIPanel(MacroFrame)
check(Near(X(MacroFrame), 16 + 338 + 32), "beside the character's window, as the game puts it: " .. tostring(X(MacroFrame)))
HideUIPanel(MacroFrame); HideUIPanel(CharacterFrame)

out("== the stopwatch (loaded later: Blizzard_TimeManager): under the map while the map is shown")
StopwatchFrame = CreateFrame("Frame", "StopwatchFrame", UIParent); StopwatchFrame:SetFrameStrata("DIALOG")
M.Fire("ADDON_LOADED", "Blizzard_TimeManager")
check(StopwatchFrame:GetFrameStrata() == "DIALOG", "no map: its own strata (DIALOG)")
ShowUIPanel(WorldMapFrame)
check(StopwatchFrame:GetFrameStrata() == "LOW", "the map shown (MEDIUM): the stopwatch LOW, under it: " .. StopwatchFrame:GetFrameStrata())
HideUIPanel(WorldMapFrame)
check(StopwatchFrame:GetFrameStrata() == "DIALOG", "the map closed: back to DIALOG")
StopwatchFrame:Hide(); ShowUIPanel(WorldMapFrame); StopwatchFrame:Show()
check(StopwatchFrame:GetFrameStrata() == "LOW", "shown while the map is open: under it at once")
HideUIPanel(WorldMapFrame)

-- The game at a loading screen: everything closed (CloseAllWindows), then PLAYER_ENTERING_WORLD
local function CloseAll()
  for _, f in ipairs({ WorldMapFrame, MacroFrame, CommunitiesFrame, CharacterFrame, PlayerSpellsFrame, CollectionsJournal,
    ProfessionsFrame, InspectFrame }) do HideUIPanel(f) end
end
local function Loading(login, reload)
  M.Fire("PLAYER_LEAVING_WORLD")
  CloseAll()
  M.Fire("PLAYER_ENTERING_WORLD", login or false, reload or false)
  Run()
end
local function OpenSet()
  ShowUIPanel(CharacterFrame); ShowUIPanel(MacroFrame); PlayerSpellsFrame:Show(); CollectionsJournal:Show()
  ProfessionsFrame:Show(); InspectUnit("target")
end

out("== a loading screen: the windows open again")
OpenSet()
tradeOpened, inspected = {}, {}
Loading()
check(CharacterFrame:IsShown() and MacroFrame:IsShown(), "the character's window and the macros open again")
check(not PlayerSpellsFrame:IsShown() and not CollectionsJournal:IsShown(), "not the spellbook nor the collections (their buttons protected)")
check(tradeOpened[1] == 333, "the profession opened again (Enchanting, 333): " .. tostring(tradeOpened[1]))
check(inspected[1] == "target", "the inspection opened again on the same player")
check(Near(X(CharacterFrame), 16), "the character's window at the left, as before")
local line = ns:WindowPlacesReport()
check(line:find("opened again") ~= nil, "/cl souris: " .. line)

out("== the inspected player gone (another one targeted): not inspected again")
CloseAll(); OpenSet()
tradeOpened, inspected = {}, {}
M.Fire("PLAYER_LEAVING_WORLD"); CloseAll()
guids.target = "Player-1-0000BBBB"
M.Fire("PLAYER_ENTERING_WORLD", false, false); Run()
check(#inspected == 0, "no inspection of someone else")
check(CharacterFrame:IsShown(), "the rest open again")
guids.target = "Player-1-0000AAAA"

out("== a linked profession (another's): not opened again")
CloseAll(); OpenSet(); linked = true
tradeOpened = {}
Loading()
check(#tradeOpened == 0, "a link's profession not opened")
linked = false

out("== a login and a reload: nothing opened")
CloseAll(); OpenSet(); tradeOpened = {}
Loading(true, false)
check(not CharacterFrame:IsShown() and #tradeOpened == 0, "a login: nothing")
OpenSet(); tradeOpened = {}
Loading(false, true)
check(not CharacterFrame:IsShown() and #tradeOpened == 0, "a reload: nothing")

out("== in a fight as the zone comes: opened at the fight's end")
CloseAll(); OpenSet(); tradeOpened = {}
M.Fire("PLAYER_LEAVING_WORLD"); CloseAll()
S.inCombat = true
M.Fire("PLAYER_ENTERING_WORLD", false, false); Run()
check(not CharacterFrame:IsShown(), "nothing in the fight")
S.inCombat = false
M.Fire("PLAYER_REGEN_ENABLED"); Run()
check(CharacterFrame:IsShown() and tradeOpened[1] == 333, "the fight over: opened again")

out("== the box unticked: nothing")
CloseAll(); OpenSet(); tradeOpened = {}
ns:SetKeepWindows(false)
Loading()
check(not CharacterFrame:IsShown() and #tradeOpened == 0, "unticked: the game's closing kept")
ns:SetKeepWindows(true)

out("== nothing open: nothing opened")
CloseAll(); tradeOpened = {}
Loading()
check(not CharacterFrame:IsShown() and not MacroFrame:IsShown() and #tradeOpened == 0, "nothing")

-- Clara's own quest log (the sans version): open again too
if ns.QuestLogPrivate then
  out("== Clara's quest log: open again")
  ns.QuestLogPrivate.Show()
  M.Fire("PLAYER_LEAVING_WORLD"); _G.ClaraQuestLogFrame:Hide(); CloseAll()
  M.Fire("PLAYER_ENTERING_WORLD", false, false); Run()
  check(_G.ClaraQuestLogFrame:IsShown(), "the quest log open again")
end

out(fails .. " failure(s)")
