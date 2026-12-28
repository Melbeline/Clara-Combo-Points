-- Clara Combo Points - the world map moved and resized (its windowed size; the full-screen map is left to the game).
-- Dragged by its title bar; resized by the grip at its bottom right corner (its scale, 50% to 150%); a right click on
-- the grip puts it back (the game's place and size). Kept for the account.
-- As Leatrix Maps does it, so that the map still opens and closes in a fight: the game's window manager is never
-- touched (no UIPanelWindows, no panel attribute: the map stays the game's panel); the map is placed again right after
-- the game places it (WorldMapFrame:SynchronizeDisplayState, OnFrameSizeChanged: post-hooks), moved by Clara's own drag
-- (the pointer's distance since the press: the game's StartMoving can make it jump) and sized by SetScale. Nothing done
-- while the game protects the map frame in a fight (another addon can make it protected).
-- Another addon that moves or sizes the map: Clara steps aside for what it does. Leatrix Maps: its "Unlock map frame"
-- (on unless turned off) moves it, its "Scale the map" sizes it. Mapster, Mapsterpiece, MixMap, Magnify: both left to
-- them. The map made movable by another addon before Clara looks: its move left to it. A box on Clara's page (on by
-- default); /cl souris says who moves and sizes it.
local ADDON, ns = ...
local L = ns.L

local issecret = issecretvalue or function() return false end
local MIN_SCALE, MAX_SCALE = 0.5, 1.5
local KEEP = 100 -- (screen units of the map kept on the screen when it is dragged away)

function ns:MapMove() return not (self.sv and self.sv.mapMove == false) end

local moveBy, scaleBy -- (another addon moving or sizing the map: its name; nil: Clara does it)
local hooked, handle, grip

local function Map() return _G.WorldMapFrame end
local function Plain(...)
  for i = 1, select("#", ...) do local v = select(i, ...) if v == nil or issecret(v) then return false end end
  return true
end
local function CanChange()
  local m = Map()
  return m and (not InCombatLockdown() or not m:IsProtected())
end
local function Windowed()
  local m = Map()
  return m and not (m.IsMaximized and m:IsMaximized())
end
local function Moves() return ns:MapMove() and not moveBy end
local function Sizes() return ns:MapMove() and not scaleBy end

local function Loaded(name)
  local f = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
  if not f then return false end
  local ok, yes = pcall(f, name)
  return ok and yes and true or false
end

-- Who else moves or sizes the map (looked at as the player logs in: the other addons' settings loaded by then)
local function LookAround()
  moveBy, scaleBy = nil, nil
  for _, name in ipairs({ "Mapster", "Mapsterpiece", "MixMap", "Magnify-WoWClassic", "Magnify" }) do
    if Loaded(name) then moveBy, scaleBy = name, name return end
  end
  if Loaded("Leatrix_Maps") then
    local db = type(_G.LeaMapsDB) == "table" and _G.LeaMapsDB or {}
    if db.UnlockMap ~= "Off" then moveBy = "Leatrix Maps" end
    if db.ScaleWorldMap == "On" then scaleBy = "Leatrix Maps" end
  end
  local m = Map()
  if not moveBy and m and m.IsMovable and m:IsMovable() then moveBy = "another addon (the map made movable)" end
end

-- The map's top left corner, in screen units (its scale aside)
local function Corner()
  local m = Map()
  local left, top, eff = m:GetLeft(), m:GetTop(), m:GetEffectiveScale()
  if not Plain(left, top, eff) or eff <= 0 then return nil end
  return left * eff, top * eff
end

-- The map put with its top left corner at (sx, sy) in screen units
local function PutAt(sx, sy)
  local m = Map()
  local eff, uiTop, uiEff = m:GetEffectiveScale(), UIParent:GetTop(), UIParent:GetEffectiveScale()
  if not Plain(eff, uiTop, uiEff) or eff <= 0 then return end
  local w, h = m:GetWidth(), m:GetHeight()
  local sw, sh = UIParent:GetWidth() * uiEff, uiTop * uiEff
  if Plain(w, h, sw, sh) then
    -- (kept on the screen: at least KEEP units of it)
    w, h = w * eff, h * eff
    sx = math.max(KEEP - w, math.min(sw - KEEP, sx))
    sy = math.max(KEEP, math.min(sh + h - KEEP, sy))
  end
  m:ClearAllPoints()
  m:SetPoint("TOPLEFT", UIParent, "TOPLEFT", sx / eff, (sy - sh) / eff)
end

-- After the game places the map: Clara's size and place (the windowed map only)
local function Apply()
  local m = Map()
  if not m or not CanChange() then return end
  local sv = ns.sv or {}
  if not Windowed() then
    if Sizes() and sv.mapScale and Plain(m:GetScale()) and m:GetScale() ~= 1 then m:SetScale(1) end
    return
  end
  if Sizes() and type(sv.mapScale) == "number" then
    local s = math.max(MIN_SCALE, math.min(MAX_SCALE, sv.mapScale))
    if Plain(m:GetScale()) and math.abs(m:GetScale() - s) > 0.001 then m:SetScale(s) end
  end
  if Moves() and type(sv.mapX) == "number" and type(sv.mapY) == "number" then PutAt(sv.mapX, sv.mapY) end
  if handle then handle:SetShown(Moves()) end
  if grip then grip:SetShown(Sizes()) end
end
ns.MapMoveApply = Apply -- (for the tests)
ns.MapMoveLookAround = function() LookAround() Apply() end -- (for the tests)

local function Save()
  local x, y = Corner()
  if x and ns.sv then ns.sv.mapX, ns.sv.mapY = x, y end
end

-- The drag: by the pointer's distance since the press (screen units)
local mover = CreateFrame("Frame")
mover:Hide()
local mode, startX, startY, startCX, startCY, startScale
local function Cursor()
  local x, y = GetCursorPosition()
  if not Plain(x, y) then return nil end
  return x, y
end
local function Stop()
  if not mode then return end
  mode = nil
  mover:Hide()
  local m = Map()
  if m.SetUserPlaced then pcall(m.SetUserPlaced, m, false) end
  if Windowed() then
    Save()
    if Sizes() and ns.sv and Plain(m:GetScale()) then ns.sv.mapScale = m:GetScale() end
  end
end
mover:SetScript("OnUpdate", function()
  if not IsMouseButtonDown("LeftButton") or not CanChange() then Stop() return end
  local cx, cy = Cursor()
  if not cx then return end
  if mode == "move" then
    PutAt(startX + cx - startCX, startY + cy - startCY)
  elseif mode == "size" then
    -- (the corner follows the pointer: the scale grows as the pointer goes away from the top left corner)
    local d0, d = startCX - startX, cx - startX
    if d0 < 20 then return end
    local s = math.max(MIN_SCALE, math.min(MAX_SCALE, startScale * d / d0))
    Map():SetScale(s)
    PutAt(startX, startY) -- (the top left corner kept where it was)
  end
end)
local function Start(what)
  if mode or not CanChange() or not Windowed() then return end
  local x, y = Corner()
  local cx, cy = Cursor()
  if not (x and cx) then return end
  startX, startY, startCX, startCY = x, y, cx, cy
  local s = Map():GetScale()
  startScale = Plain(s) and s or 1
  mode = what
  mover:Show()
end
ns.MapMoveStart, ns.MapMoveStop = Start, Stop -- (for the tests)

local function Reset()
  if not CanChange() or not ns.sv then return end
  ns.sv.mapX, ns.sv.mapY, ns.sv.mapScale = nil, nil, nil
  local m = Map()
  if Sizes() then m:SetScale(1) end
  -- (the game places it again: its own size toggled back the way it is)
  if m.SynchronizeDisplayState then m:SynchronizeDisplayState() end
end
ns.MapMoveReset = Reset

local function Setup()
  local m = Map()
  if hooked or not m or not m.SynchronizeDisplayState then return end
  hooked = true
  hooksecurefunc(m, "SynchronizeDisplayState", Apply)
  if m.OnFrameSizeChanged then hooksecurefunc(m, "OnFrameSizeChanged", Apply) end
  m:HookScript("OnShow", Apply)
  local border = m.BorderFrame or m
  -- The title bar: a drag area over it (its buttons at the right left free)
  handle = CreateFrame("Frame", "ClaraWorldMapMoveHandle", border)
  handle:SetPoint("TOPLEFT", border, "TOPLEFT", 60, 0)
  handle:SetPoint("BOTTOMRIGHT", border, "TOPRIGHT", -70, -22)
  handle:SetFrameLevel(border:GetFrameLevel() + 20)
  handle:EnableMouse(true)
  handle:SetScript("OnMouseDown", function(_, button) if button == "LeftButton" then Start("move") end end)
  handle:SetScript("OnMouseUp", Stop)
  -- The grip: the bottom right corner
  grip = CreateFrame("Button", "ClaraWorldMapSizeGrip", border)
  grip:SetSize(16, 16)
  grip:SetPoint("BOTTOMRIGHT", border, "BOTTOMRIGHT", -2, 2)
  grip:SetFrameLevel(border:GetFrameLevel() + 20)
  grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
  grip:RegisterForClicks("RightButtonUp")
  grip:SetScript("OnMouseDown", function(_, button) if button == "LeftButton" then Start("size") end end)
  grip:SetScript("OnMouseUp", function(_, button) if button == "LeftButton" then Stop() end end)
  grip:SetScript("OnClick", function(_, button) if button == "RightButton" then Reset() end end)
  grip:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(L.MAP_GRIP_TIP or "Drag: resize the map. Right click: back to the game's place and size.", 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  grip:SetScript("OnLeave", function() GameTooltip:Hide() end)
  Apply()
end

function ns:SetMapMove(on)
  if not self.sv then return end
  if on then self.sv.mapMove = nil else self.sv.mapMove = false end
  if handle then handle:SetShown(Moves()) end
  if grip then grip:SetShown(Sizes()) end
  if not on and CanChange() and Map() then
    if not scaleBy then Map():SetScale(1) end
    if Map().SynchronizeDisplayState then Map():SynchronizeDisplayState() end
  else
    Apply()
  end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function()
  LookAround()
  Setup()
end)

function ns:MapMoveReport()
  local sv = self.sv or {}
  return ("world map: box %s, moved by %s, sized by %s, place %s, scale %s"):format(tostring(self:MapMove()),
    moveBy or "Clara", scaleBy or "Clara", sv.mapX and ("%d,%d"):format(sv.mapX, sv.mapY) or "the game's",
    sv.mapScale and ("%.0f%%"):format(sv.mapScale * 100) or "100%")
end
