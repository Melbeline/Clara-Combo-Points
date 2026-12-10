-- Clara Combo Points - Shift + left click on the micro menu's Talents button switches to the other specialization (dual
-- spec): the second one while the first is active, the first one while the second is. The talent window is not opened:
-- the game's own switch starts at once (C_SpecializationInfo.SetActiveSpecGroup, what its Activate button does, with
-- its cast). Only once the game says dual spec is unlocked (GetNumSpecGroups, no level written here: the game's level,
-- whatever it becomes); never in a fight (the game's own message instead). Every other click (no modifier, the right
-- button, Ctrl or Alt held too) stays the game's. How: an unseen plain button (no secure template, nothing protected
-- done), laid over the Talents button only while Shift alone is held with the mouse on it; the game's button, its
-- click and ClassicUI's pad over it are never touched. A box in Esc > Options > AddOns > Clara turns it off.

local ADDON, ns = ...

-- the micro menu's Talents button: the one this client shows, and the combined one of other layouts
local BUTTONS = { "TalentMicroButton", "PlayerSpellsMicroButton" }
local issecret = issecretvalue or function() return false end

function ns:SpecSwapClick() return not (self.sv and self.sv.specSwap == false) end

-- A number the game gives (nil when it gives none, or a secret)
local function Number(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, v = pcall(fn, ...)
  if ok and type(v) == "number" and not issecret(v) then return v end
  return nil
end

local function Unlocked() return (Number(GetNumSpecGroups) or 1) > 1 end
local function Active()
  local api = C_SpecializationInfo
  return Number(api and api.GetActiveSpecGroup) or Number(GetActiveTalentGroup) or 1
end
local function Other() return Active() == 1 and 2 or 1 end
ns.SpecSwapOther = Other -- (for the tests)

-- The specialization's name as the talent window's tab writes it
local function SpecName(group)
  local name = group == 1 and DUAL_SPEC_PRIMARY or DUAL_SPEC_SECONDARY
  if type(name) == "string" and not issecret(name) and name ~= "" then return name end
  local L = ns.L or {}
  return L["SPEC_SWAP_" .. group] or ("Specialization " .. group)
end

local function Swap()
  if not Unlocked() then return end
  if InCombatLockdown() then
    if UIErrorsFrame and type(ERR_NOT_IN_COMBAT) == "string" then UIErrorsFrame:AddMessage(ERR_NOT_IN_COMBAT, 1, .1, .1) end
    return
  end
  local api = C_SpecializationInfo
  local set = api and api.SetActiveSpecGroup or SetActiveTalentGroup
  if type(set) == "function" then set(Other()) end
end

-- (a button's state can come back secret: never tested, counted as no)
local function Yes(f, method)
  if not (f and type(f[method]) == "function") then return false end
  local ok, v = pcall(f[method], f)
  return ok and not issecret(v) and v == true
end
local function Seen(b)
  if not b.GetEffectiveAlpha then return true end
  local ok, a = pcall(b.GetEffectiveAlpha, b)
  return not ok or issecret(a) or type(a) ~= "number" or a > 0.05 -- (a button faded out in its seat: not there)
end

local over = CreateFrame("Button", "ClaraSpecSwapButton", UIParent)
over:SetFrameStrata("HIGH") -- (above the micro menu and ClassicUI's pad over it)
over:RegisterForClicks("LeftButtonUp")
over:Hide()
local target  -- the Talents button it lies on
local through -- (the other clicks let through to the game's button: set once, out of a fight)

local function PassThrough()
  if through or InCombatLockdown() then return end
  through = pcall(over.SetPassThroughButtons, over, "RightButton", "MiddleButton", "Button4", "Button5")
end

-- The Talents button under the mouse, Shift alone held: the one to lie on
local function Wanted()
  if not ns:SpecSwapClick() or not IsShiftKeyDown() or IsControlKeyDown() or IsAltKeyDown() then return nil end
  if KeybindFrames_InQuickKeybindMode and KeybindFrames_InQuickKeybindMode() then return nil end
  if not Unlocked() then return nil end
  for _, name in ipairs(BUTTONS) do
    local b = _G[name]
    if type(b) == "table" and Yes(b, "IsVisible") and Yes(b, "IsMouseOver") and Seen(b) then return b end
  end
  return nil
end

local function Place()
  local b = Wanted()
  if not b then
    if over:IsShown() then over:Hide() end
    return
  end
  if b ~= target or not over:IsShown() then
    if target and target ~= b and target.UnlockHighlight then target:UnlockHighlight() end
    target = b
    PassThrough()
    over:ClearAllPoints()
    over:SetAllPoints(b)
    over:Show()
  end
end
ns.SpecSwapPlace = Place -- (for the tests)

local function Tip(self)
  if not (GameTooltip and target) then return end
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  local title = target.tooltipText
  if type(title) ~= "string" or issecret(title) then title = TALENTS or "Talents" end
  GameTooltip:SetText(title, 1, 1, 1)
  local L = ns.L or {}
  local line = (L.SPEC_SWAP_TIP or "Shift + left click: activate %s"):format(SpecName(Other()))
  if InCombatLockdown() then GameTooltip:AddLine(line, .5, .5, .5) else GameTooltip:AddLine(line, .1, 1, .1) end
  GameTooltip:Show()
end

over:SetScript("OnEnter", function(self)
  if target and target.LockHighlight then target:LockHighlight() end
  Tip(self)
end)
over:SetScript("OnLeave", function(self)
  if target and target.UnlockHighlight then target:UnlockHighlight() end
  if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end)
-- the press shown on the game's button, as its own click shows it, then its state back
local pressed
over:SetScript("OnMouseDown", function(_, mouse)
  if mouse ~= "LeftButton" or not (target and target.GetButtonState) then return end
  pressed = target:GetButtonState()
  target:SetButtonState("PUSHED")
end)
over:SetScript("OnMouseUp", function()
  if pressed and target and target.SetButtonState then target:SetButtonState(pressed) end
  pressed = nil
end)
over:SetScript("OnHide", function(self)
  if pressed and target and target.SetButtonState then target:SetButtonState(pressed) end
  pressed = nil
  if target and target.UnlockHighlight then target:UnlockHighlight() end
  if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end)
over:SetScript("OnClick", function(self, mouse)
  if mouse ~= "LeftButton" then return end
  Swap()
  if self:IsMouseOver() then Tip(self) end
end)

-- Shift pressed: looked at now, then while it is held (the mouse can come onto the button after); let go: put away
local watch = CreateFrame("Frame")
local elapsed = 0
local function Watch(self, dt)
  elapsed = elapsed + dt
  if elapsed < 0.05 then return end
  elapsed = 0
  Place()
  if not IsShiftKeyDown() then self:SetScript("OnUpdate", nil) end
end
watch:RegisterEvent("MODIFIER_STATE_CHANGED")
watch:RegisterEvent("PLAYER_REGEN_ENABLED")
watch:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")
watch:SetScript("OnEvent", function(self, event)
  if event == "PLAYER_REGEN_ENABLED" then PassThrough() end
  if event == "ACTIVE_TALENT_GROUP_CHANGED" then
    if over:IsShown() and over:IsMouseOver() then Tip(over) end
    return
  end
  if not ns:SpecSwapClick() then return end
  Place()
  if IsShiftKeyDown() then
    elapsed = 0
    self:SetScript("OnUpdate", Watch)
  end
end)
PassThrough()

function ns:SetSpecSwapClick(on)
  if not self.sv then return end
  if on then self.sv.specSwap = nil else self.sv.specSwap = false end
  if not on and over:IsShown() then over:Hide() end
end

-- For the mouse report (/cl souris): where Shift + left click on the Talents button stands
function ns:SpecSwapReport()
  local shown = {}
  for _, name in ipairs(BUTTONS) do
    local b = _G[name]
    if type(b) == "table" and Yes(b, "IsVisible") then shown[#shown + 1] = name end
  end
  return ("Shift + left click on Talents: box %s, spec groups %s, active %s, buttons shown %s, over it %s"):format(
    tostring(ns:SpecSwapClick()), tostring(Number(GetNumSpecGroups)), tostring(Active()),
    #shown > 0 and table.concat(shown, ",") or "none", over:IsShown() and "shown" or "hidden")
end
