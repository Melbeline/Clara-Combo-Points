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
-- (the book, top left, as the game's PortraitFrameBaseTemplate: a 1 x 1 container, its image 62 x 62)
map.BorderFrame.PortraitContainer = CreateFrame("Frame", nil, map.BorderFrame)
map.BorderFrame.PortraitContainer:SetSize(1, 1)
map.BorderFrame.PortraitContainer:SetPoint("TOPLEFT", map.BorderFrame, "TOPLEFT", 0, 0)
map.BorderFrame.PortraitContainer.portrait = map.BorderFrame.PortraitContainer:CreateTexture(nil, "OVERLAY")
map.BorderFrame.PortraitContainer.portrait:SetSize(62, 62)
map.BorderFrame.PortraitContainer.portrait:SetPoint("TOPLEFT", map.BorderFrame.PortraitContainer, "TOPLEFT", -5, 7)
function map.BorderFrame:GetPortrait() return self.PortraitContainer.portrait end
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

out("== shared with the player's other accounts (the sync: its own accounts only)")
for _ = 1, 50 do if M.timers and #M.timers > 0 then M.RunTimer() end end
local S = ns.Sync
local book = _G.ClaraWorldMapBook
if S and S.db then
  check(book ~= nil and math.floor(book:GetWidth() + .5) == 62 and math.floor(book:GetHeight() + .5) == 62,
    "the book's button over its image, 62 x 62 (" .. tostring(book and book:GetWidth()) .. ")")
  Drag(handle, 120, -30)
  Drag(grip, 351, 0)
  local x, y, sc = ns.sv.mapX, ns.sv.mapY, ns.sv.mapScale
  local touched = {}
  local oldTouched = S.Touched
  S.Touched = function(kind, key) touched[#touched + 1] = kind .. ":" .. key end
  book:GetScript("OnDoubleClick")(book, "LeftButton")
  local m = S.db.layout and S.db.layout.map
  check(m and m.x == x and m.y == y and m.s == sc and type(m.t) == "number", "a double click: its place and size kept for the others (ClaraSyncDB, the files)")
  check(touched[1] == "w:map", "and sent live to the characters online (" .. tostring(touched[1]) .. ")")
  check(ns:MapMoveReport():find("given (a double click on the book)", 1, true) ~= nil, "the report says it")
  out("== another account's, newer: taken")
  S.Apply("w", "map", { x = 400, y = 700, s = 0.8 }, m.t + 10)
  check(ns.sv.mapX == 400 and ns.sv.mapY == 700 and ns.sv.mapScale == 0.8, "its place and size taken")
  check(math.abs(map:GetScale() - 0.8) < 0.001, "the map open: put so at once")
  S.Apply("w", "map", { x = 1, y = 1, s = 1.2 }, m.t + 5)
  check(ns.sv.mapX == 400, "an older one: left aside")
  out("== the reference's box: every change given at once; another account taking it over")
  ns.sv.mapRef = true
  touched = {}
  Drag(handle, 10, 10)
  check(#touched == 1 and S.db.layout.map.ref == true, "moved, the reference: given at once")
  S.Apply("w", "map", { x = 50, y = 600, s = 1, ref = true }, S.db.layout.map.t + 10)
  check(ns.sv.mapRef == nil and ns.sv.mapX == 50, "another account the reference now: this one's box unticked")
  S.Touched = oldTouched
  check(S.db.layout.map.x == 50, "kept in ClaraSyncDB for the files")
else
  check(book == nil, "no sync in this edition: no book button")
end

out("== the box off")
ns:SetMapMove(false)
check(not handle:IsShown() and not grip:IsShown() and map:GetScale() == 1, "nothing of Clara's on the map")
ns:SetMapMove(true)
check(handle:IsShown() and grip:IsShown(), "on again")
check(#(M.blocked or {}) == 0, "nothing blocked")
out("")
out(fails .. " failure(s)")
