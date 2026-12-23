-- GameFixes.lua: the raid frames' container sized again after the interface was hidden (Alt-Z),
-- and the taskbar icon not flashing (a box in the game's options)
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

-- the game's raid container: a layout sizes it 3000 x 3000, then (the next frame) to its frames
-- shown; none shown (the interface hidden): nonsense, as GetBounds gives then
local CV = { EnableBlinkApplicationIcon = "1" }
C_CVar = { GetCVar = function(n) return CV[n] end, SetCVar = function(n, v) CV[n] = tostring(v) end }
local c = CompactRaidFrameContainer -- (the game's: its own functions there, ApplyToFrames... that other modules call)
local refreshes, stuck, notDrawn = 0, false, 0
function c:RefreshSize()
  refreshes = refreshes + 1
  -- (GetBounds: only the frames drawn, IsVisible; notDrawn: passes before they are)
  if self:IsVisible() and notDrawn <= 0 then self:SetSize(300, 200) else self:SetSize(-100000, -100000) end
  notDrawn = notDrawn - 1
end
function c:LayoutFrames()
  self:SetSize(3000, 3000)
  if not stuck then C_Timer.After(0, function() self:RefreshSize() end) end
end
-- (GetBounds: its frames drawn, 300 x 200; none drawn: the game's nonsense, right below left)
local drawnW, drawnH = 300, 200
function c:GetBounds()
  if not self:IsVisible() or notDrawn > 0 then return 100000, 0, 100000, 0 end
  return 0, drawnW, 0, drawnH
end
c:SetSize(300, 200)
c:Show()

local ns = {}
S.class = "DRUID"; S.locale = "enUS"; S.powerType = 3; S.energy = 100
ClaraComboPointsDB = { noBlink = "junk" }
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
check(ns.sv.noBlink == nil, "broken saved value: back to the default (on)")
check(CV.EnableBlinkApplicationIcon == "0", "at login: the taskbar icon does not flash")

local function Size() local w, h = c:GetSize() return w .. "x" .. h end
local function Run() while M.timers and #M.timers > 0 do M.RunTimer() end end
M.timers = {}

-- interface shown: the game's own pass sizes it; nothing more
refreshes = 0
c:LayoutFrames(); Run()
check(Size() == "300x200" and refreshes == 1, "interface shown: the game sizes it, once (" .. Size() .. ", " .. refreshes .. ")")

-- Alt-Z: a raid update while hidden leaves it wrong; shown again, sized from its frames
UIParent:Hide()
refreshes = 0
c:LayoutFrames(); Run()
check(Size() ~= "300x200" and refreshes == 1, "interface hidden: the game's pass gets it wrong (" .. Size() .. ")")
UIParent:Show(); Run()
check(Size() == "300x200" and refreshes == 2, "interface shown again: sized from its frames (" .. Size() .. ")")

-- Alt-Z with DynamicCam: the container hidden with the interface, shown again by it a moment after the interface
UIParent:Hide(); c:Hide()
c:LayoutFrames(); Run()
UIParent:Show(); Run()
check(Size() ~= "300x200", "interface back, the container still hidden: wrong yet (" .. Size() .. ")")
c:Show(); Run()
check(Size() == "300x200", "the container shown again: sized from its frames (" .. Size() .. ")")

-- its frames drawn a little after the interface is back: measured again a moment later
UIParent:Hide()
c:LayoutFrames(); Run()
notDrawn = 2
UIParent:Show(); Run()
check(Size() == "300x200", "its frames not drawn at once: sized once they are (" .. Size() .. ")")
notDrawn = 0

-- the game's pass not coming (its own flag stuck): sized after each layout anyway
stuck = true
c:LayoutFrames(); Run()
check(Size() == "300x200", "no pass of the game's: sized all the same (" .. Size() .. ")")

-- in combat: once out of it
S.inCombat = true
c:LayoutFrames(); Run()
check(Size() == "3000x3000", "in combat: left until it ends")
S.inCombat = false
M.Fire("PLAYER_REGEN_ENABLED"); Run()
check(Size() == "300x200", "out of combat: sized")

-- a pass made while its frames were partly drawn: taller than the screen yet under the old 2500 limit (the frames
-- pushed to the screen's top); and a size not its frames' drawn: both sized again
UIParent:SetSize(1920, 1080)
stuck = true
c:SetSize(300, 1500)
UIParent:Hide(); UIParent:Show(); Run()
check(Size() == "300x200", "1500 high (taller than the screen): sized from its frames (" .. Size() .. ")")
c:SetSize(300, 900)
check(ns.RaidFramesWrongSize() == true, "900 high, its frames drawn 200: wrong")
UIParent:Hide(); UIParent:Show(); Run()
check(Size() == "300x200", "then sized from its frames (" .. Size() .. ")")
check(ns.RaidFramesWrongSize() == false, "the right size: left alone")
local line = ns:RaidFramesReport()
check(line and line:find("container 300x200", 1, true) and line:find("frames drawn 300x200", 1, true) and line:find("right", 1, true), "the mouse report's line: " .. tostring(line))
-- Edit Mode open: left to it
EditModeManagerFrame = EditModeManagerFrame or {}
local wasActive = EditModeManagerFrame.IsEditModeActive
EditModeManagerFrame.IsEditModeActive = function() return true end
c:SetSize(3000, 3000)
UIParent:Hide(); UIParent:Show(); Run()
check(Size() == "3000x3000", "Edit Mode open: left to it")
EditModeManagerFrame.IsEditModeActive = wasActive or function() return false end
UIParent:Hide(); UIParent:Show(); Run()
check(Size() == "300x200", "Edit Mode closed: sized again")
stuck = false

-- not in a group (hidden container): left alone
c:Hide()
c:SetSize(3000, 3000)
refreshes = 0
UIParent:Hide(); UIParent:Show(); Run()
check(refreshes == 0, "container hidden: not touched")
c:Show()
stuck = false

-- the box in the game's options
local box = M.ClaraBox("SP_NO_BLINK")
check(box and box.category.name == ns.L.QOL_THEME_SYSTEM, "a box in Esc > Options > AddOns > Clara > System")
if box then
  local text = box.Text:GetText()
  check(box:GetChecked() and text:find("EnableBlinkApplicationIcon", 1, true), "ticked by default: " .. tostring(text))
  local rows = M.PageRows(ns.L.QOL_THEME_SYSTEM)
  check(rows[1] and rows[1].kind == "header" and rows[2] == box.init, "the System page's first box")
  box:Click()
  check(ns.sv.noBlink == false and CV.EnableBlinkApplicationIcon == "1", "unticked: the icon flashes again")
  box:Click()
  check(ns.sv.noBlink == nil and CV.EnableBlinkApplicationIcon == "0", "ticked again: not flashing")
end
out("")
out(fails .. " failure(s)")
