local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - the minimap's tracking, as ClassicUI Forever has it (Clara with ClassicUI): the active tracking
-- spell's icon (Find Herbs, Find Minerals, Track Beasts...) on the minimap's tracking button, round, over its glass (on
-- by default); and, a box away (off by default), that spell's buff out of the buff bar, the buffs after it moved up
-- one slot each so that no gap is left. Only the buttons' places change (the game's own data and clicks untouched): the
-- game's next fill of the bar puts them back, and they are moved again. A right click on the tracking button still
-- turns the tracking off (GameFixes.lua). With ClassicUI built in (it does both its own way): left to it.
local ADDON, ns = ...

function ns:TrackingGlass() return not self.sv or self.sv.trackingGlass ~= false end
function ns:TrackingBuffHidden() return self.sv and self.sv.trackingBuffHidden == true or false end

local issecret = issecretvalue or function() return false end
local function Plain(v) return v ~= nil and not issecret(v) end

local function Runs() return not (ns.QolRuns and ns:QolRuns("classicui")) end

-- The tracking spell on: its index and info (C_Minimap)
local function Active()
  if ns.ActiveTrackingSpell then return ns.ActiveTrackingSpell() end
end

---------------------------------------------------------------------------
-- Its icon on the tracking button
---------------------------------------------------------------------------
local glass
local function Glass()
  local tracking = MinimapCluster and MinimapCluster.Tracking
  local button = tracking and tracking.Button
  if not button then return nil end
  if not glass then
    glass = button:CreateTexture(nil, "OVERLAY", nil, 7)
    glass:SetSize(20, 20)
    glass:SetPoint("CENTER", button, "CENTER", 0, 0)
    if glass.SetMask then pcall(glass.SetMask, glass, "Interface\\CharacterFrame\\TempPortraitAlphaMask") end
    glass:Hide()
  end
  return glass
end

local function UpdateGlass()
  local tex = Glass()
  if not tex then return end
  local _, info = Active()
  local icon = info and Plain(info.texture) and info.texture or nil
  if Runs() and ns:TrackingGlass() and icon then
    tex:SetTexture(icon)
    tex:Show()
  else
    tex:Hide()
  end
end
ns.TrackingGlassUpdate = UpdateGlass -- (for the tests)
ns.TrackingGlassTexture = function() return glass end -- (for the tests)

---------------------------------------------------------------------------
-- Its buff out of the buff bar
---------------------------------------------------------------------------
local moved = {} -- [button] = its place as the game set it, while it is moved up
local hidden     -- the tracking spell's buff button, hidden

local function Restore()
  for button, p in pairs(moved) do
    button:ClearAllPoints()
    button:SetPoint(p[1], p[2], p[3], p[4], p[5])
  end
  wipe(moved)
  if hidden and hidden.hasValidInfo then hidden:Show() end
  hidden = nil
end

local function TrackingAura(info)
  local spell = info and Plain(info.spellID) and info.spellID or nil
  local get = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
  if not (spell and get) then return nil, spell end
  local ok, aura = pcall(get, spell)
  local id = ok and type(aura) == "table" and Plain(aura.auraInstanceID) and aura.auraInstanceID or nil
  return id, spell
end

local function IsTracking(button, auraID, spell, icon)
  local info = button.buttonInfo
  if type(info) ~= "table" then return false end
  if auraID and Plain(info.auraInstanceID) then return info.auraInstanceID == auraID end
  if spell and Plain(info.spellId) and info.spellId == spell then return true end
  return icon ~= nil and Plain(info.texture) and info.texture == icon and Plain(info.duration) and info.duration == 0
end

local function Shift(relaid)
  local bar = BuffFrame
  local frames = bar and bar.auraFrames
  if type(frames) ~= "table" or not frames[1] then return end
  if relaid then wipe(moved); hidden = nil end -- (the game laid the bar out again: its places are its own now)
  if InCombatLockdown() and frames[1].IsProtected and frames[1]:IsProtected() then return end
  Restore()
  if not (Runs() and ns:TrackingBuffHidden()) then return end
  local _, info = Active()
  if not info then return end
  local auraID, spell = TrackingAura(info)
  local icon = Plain(info.texture) and info.texture or nil
  local t, n
  for i, b in ipairs(frames) do
    if not (b.hasValidInfo and b:IsShown()) or b.isExample then break end
    n = i
    if not t and b.auraType ~= "Debuff" and IsTracking(b, auraID, spell, icon) then t = i end
  end
  if not (t and n) then return end
  -- every place read before anything moves; one unreadable ends the shift there
  local homes = {}
  for k = t, n do
    local ok, p, rel, rp, x, y = pcall(frames[k].GetPoint, frames[k], 1)
    if not ok or not (Plain(p) and Plain(rel) and Plain(x) and Plain(y)) or p == nil then n = k - 1 break end
    homes[k] = { p, rel, rp, x, y }
  end
  if n < t then return end
  for k = t + 1, n do
    local b, h = frames[k], homes[k - 1]
    moved[b] = homes[k]
    b:ClearAllPoints()
    b:SetPoint(h[1], h[2], h[3], h[4], h[5])
  end
  hidden = frames[t]
  hidden:Hide()
end
ns.TrackingBuffShift = Shift -- (for the tests)

---------------------------------------------------------------------------
-- The boxes, the hooks, the events
---------------------------------------------------------------------------
function ns:SetTrackingGlass(on)
  if not self.sv then return end
  if on then self.sv.trackingGlass = nil else self.sv.trackingGlass = false end
  UpdateGlass()
end
function ns:SetTrackingBuffHidden(on)
  if not self.sv then return end
  self.sv.trackingBuffHidden = on and true or nil
  Shift()
end

local hooked = false
local function Hook()
  if hooked or not BuffFrame then return end
  hooked = true
  if BuffFrame.UpdateAuraButtons then hooksecurefunc(BuffFrame, "UpdateAuraButtons", function() Shift() end) end
  local container = BuffFrame.AuraContainer
  if container and container.UpdateGridLayout then hooksecurefunc(container, "UpdateGridLayout", function() Shift(true) end) end
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LOGIN" then Hook() end
  UpdateGlass()
  if event ~= "PLAYER_LOGIN" then Shift() end
end)
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "MINIMAP_UPDATE_TRACKING", "SPELLS_CHANGED" }) do
  pcall(events.RegisterEvent, events, e)
end
