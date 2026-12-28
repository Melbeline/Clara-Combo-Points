-- The world map moved and resized (WorldMapMove.lua): dragged by its title bar (Clara's own drag, the pointer's
-- distance), resized by its bottom right grip (SetScale, 50% to 150%, the top left corner kept), kept, placed again
-- after the game places it (SynchronizeDisplayState); the full-screen map left to the game; a right click on the grip:
-- back to the game's place and size; the game's window manager never touched (UIPanelWindows, panel attributes); in a
-- fight it still works (the map frame not protected); Leatrix Maps' own move (its default) and scale left to it.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

-- the game's world map: its windowed size, placed by the game at TOPLEFT 16,-116; maximized: full screen
local panelTouched, touchedBy = false, nil
UIPanelWindows = setmetatable({}, { __newindex = function(t, k, v)
  if k == "WorldMapFrame" then panelTouched = true touchedBy = "UIPanelWindows.WorldMapFrame" end
  rawset(t, k, v)
end })
function SetUIPanelAttribute(f, a)
  if f == _G.WorldMapFrame then panelTouched = true touchedBy = touchedBy or ("its attribute " .. tostring(a)) end
end
local map = CreateFrame("Frame", "WorldMapFrame", UIParent)
map:SetSize(702, 534)
map.BorderFrame = CreateFrame("Frame", nil, map)
map.BorderFrame:SetAllPoints(map)
map.isMaximized = false
function map:IsMaximized() return self.isMaximized end
function map:SynchronizeDisplayState()
  self:ClearAllPoints()
  if self.isMaximized then self:SetPoint("CENTER", UIParent, "CENTER", 0, 0) else self:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116) end
end
function map:OnFrameSizeChanged() end
map:SynchronizeDisplayState()
local loadedLM, lmDB = false, nil
local isLoaded = C_AddOns.IsAddOnLoaded
C_AddOns.IsAddOnLoaded = function(x) if x == "Leatrix_Maps" then return loadedLM, loadedLM end return isLoaded(x) end

S.class = "MAGE"; S.locale = "enUS"
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
panelTouched = false -- (from here on: Clara's map code only)
local handle, grip = _G.ClaraWorldMapMoveHandle, _G.ClaraWorldMapSizeGrip
check(ns:MapMove() and handle and grip and handle:IsShown() and grip:IsShown(), "on by default: the title bar's drag area and the grip")
-- (its top left corner in screen units, as the pointer's)
local function TopLeft() local e = map:GetEffectiveScale() return math.floor(map:GetLeft() * e + .5), math.floor(map:GetTop() * e + .5) end
local function Drag(f, dx, dy)
  M.cursorX, M.cursorY = 300, 600
  M.mouseDown = true
  f:GetScript("OnMouseDown")(f, "LeftButton")
  M.cursorX, M.cursorY = 300 + dx, 600 + dy
  M.Frame(0.016)
  M.mouseDown = false
  f:GetScript("OnMouseUp")(f, "LeftButton")
end

out("== dragged by its title bar")
local x0, y0 = TopLeft()
Drag(handle, 200, -50)
local x1, y1 = TopLeft()
check(x1 == x0 + 200 and y1 == y0 - 50, ("moved with the pointer (%d,%d -> %d,%d)"):format(x0, y0, x1, y1))
check(ns.sv.mapX ~= nil and ns.sv.mapY ~= nil, "its place kept")
map:SynchronizeDisplayState()
check(select(1, TopLeft()) == x1 and select(2, TopLeft()) == y1, "the game places it again: put back where it was left")

out("== resized by the grip")
Drag(grip, 351, 0) -- (the pointer from 300 to 651: from 300 - left to further)
check(map:GetScale() > 1 and ns.sv.mapScale == map:GetScale(), "bigger, kept (" .. tostring(map:GetScale()) .. ")")
local x2, y2 = TopLeft()
check(math.abs(x2 - x1) <= 2 and math.abs(y2 - y1) <= 2, "its top left corner kept on the screen")
Drag(grip, -2000, 0)
check(map:GetScale() == 0.5, "never under 50% (" .. tostring(map:GetScale()) .. ")")
Drag(grip, 5000, 0)
check(map:GetScale() == 1.5, "never over 150%")

out("== the full-screen map: left to the game")
map.isMaximized = true
map:SynchronizeDisplayState()
check(map:GetScale() == 1, "full screen: the game's size")
local p = map:GetPoint(1)
check(p == "CENTER", "and the game's place")
map.isMaximized = false
map:SynchronizeDisplayState()
check(map:GetScale() == 1.5, "windowed again: Clara's size")

out("== in a fight: still works (the map frame not protected)")
S.inCombat = true
map:Hide(); map:Show(); map:SynchronizeDisplayState()
check(map:GetScale() == 1.5, "placed and sized in a fight too")
S.inCombat = false

out("== a right click on the grip: back to the game's place and size")
grip:GetScript("OnClick")(grip, "RightButton")
check(map:GetScale() == 1 and ns.sv.mapX == nil and ns.sv.mapScale == nil, "the game's size, nothing kept")
check(select(1, map:GetPoint(1)) == "TOPLEFT" and select(4, map:GetPoint(1)) == 16, "the game's place")
check(not panelTouched, "the game's window manager never touched (" .. tostring(touchedBy) .. ")")

out("== Leatrix Maps: its move (on by default) left to it, its scale off: Clara sizes")
loadedLM = true; LeaMapsDB = {}
ns.MapMoveLookAround()
check(not handle:IsShown() and grip:IsShown(), "Clara's drag area hidden, its grip shown")
check(ns:MapMoveReport():find("moved by Leatrix Maps, sized by Clara", 1, true) ~= nil, "the report: " .. ns:MapMoveReport())
LeaMapsDB = { UnlockMap = "Off", ScaleWorldMap = "On" }
ns.MapMoveLookAround()
check(handle:IsShown() and not grip:IsShown(), "its scale on, its move off: the other way round")
loadedLM = false; LeaMapsDB = nil
ns.MapMoveLookAround()

out("== the box off")
ns:SetMapMove(false)
check(not handle:IsShown() and not grip:IsShown() and map:GetScale() == 1, "nothing of Clara's on the map")
ns:SetMapMove(true)
check(handle:IsShown() and grip:IsShown(), "on again")
check(#(M.blocked or {}) == 0, "nothing blocked")
out("")
out(fails .. " failure(s)")
