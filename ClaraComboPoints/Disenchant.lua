local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - Alt + left click on an item in the bags disenchants it, for an enchanter:
-- one click, one Disenchant, on that item. The game's own secure button does it (its spell, and
-- the item it aims at: target-bag, target-slot), laid over the item while Alt is held and it can
-- be disenchanted (a weapon or armour, uncommon to epic). Over the game's bags and ClassicUI's
-- alike: their tooltip names the item (GameTooltip:SetBagItem). In the bags only: the character
-- window's slots opened with Alt (the game's equipment flyout) show a bag item's tooltip the same
-- way, and are left alone (no gear disenchanted from there). Not in a fight (the game moves no
-- such button then). A box in the game's options (Esc > Options > AddOns > Clara Combo Points)
-- turns it off.
-- Disenchant mode: a line in the portrait's menu (at its very end, under Easy Fishing's Fishing part when it is
-- there; enchanters only): while it is ticked, a plain left click on such an item disenchants it, no Alt needed.
-- For this session only (off again at each login: no gear disenchanted by surprise later).

local ADDON, ns = ...

local DISENCHANT = 13262
local issecret = issecretvalue or function() return false end

function ns:DisenchantClick() return not (self.sv and self.sv.disenchantClick == false) end

local modeOn = false -- (the disenchant mode: this session only)
function ns:DisenchantMode() return modeOn end

local button = CreateFrame("Button", "ClaraDisenchantButton", UIParent, "SecureActionButtonTemplate")
button:SetFrameStrata("TOOLTIP")
button:RegisterForClicks("LeftButtonUp") -- (the release only: one click, one cast)
-- (its spell and settings: after a /reload in a fight the game refuses a secure button's settings until the fight
-- ends; set then, the button unused in a fight anyway)
local function SetUp()
  button:SetAttribute("useOnKeyDown", false) -- (on the release whatever the game's "cast on key down": it hears no press)
  for _, prefix in ipairs({ "", "alt-" }) do
    button:SetAttribute(prefix .. "type1", "spell")
    button:SetAttribute(prefix .. "spell1", DISENCHANT)
  end
  button:Hide()
end
if InCombatLockdown() then
  local wait = CreateFrame("Frame")
  wait:RegisterEvent("PLAYER_REGEN_ENABLED")
  wait:SetScript("OnEvent", function(w)
    w:UnregisterAllEvents()
    SetUp()
  end)
else
  SetUp()
end
local mark = button:CreateTexture(nil, "OVERLAY")
mark:SetAllPoints()
mark:SetColorTexture(0.64, 0.21, 0.93, 0.25) -- (the enchanting purple, light: the item still shows)

local last = {} -- the bag item whose tooltip showed last: its button, bag, slot
-- Alt pressed or let go heard only while a bag item's tooltip was shown last; the fight's start
-- only while the button shows (put away before it)
local events = CreateFrame("Frame")

local function Hide()
  if InCombatLockdown() or not button:IsShown() then return end
  button:Hide()
  button:ClearAllPoints()
  events:UnregisterEvent("PLAYER_REGEN_DISABLED")
end
ns.HideDisenchant = Hide

function ns:SetDisenchantClick(on)
  if not self.sv then return end
  if on then self.sv.disenchantClick = nil else self.sv.disenchantClick = false end
  if not on then Hide() end
end

-- Known: any of the game's own answers (a profession's spell is not a class spell: one of them may not count it)
local function Known()
  local function Yes2(fn, ...)
    if type(fn) ~= "function" then return false end
    local ok, v = pcall(fn, ...)
    return ok and not issecret(v) and v == true
  end
  return Yes2(IsPlayerSpell, DISENCHANT) or Yes2(IsSpellKnown, DISENCHANT)
    or Yes2(IsSpellKnownOrOverridesKnown, DISENCHANT)
    or Yes2(C_SpellBook and C_SpellBook.IsSpellKnown, DISENCHANT)
    or Yes2(C_SpellBook and C_SpellBook.IsSpellInSpellBook, DISENCHANT)
end

-- A weapon or armour, uncommon to epic
local function Disenchantable(bag, slot)
  if not (C_Container and C_Container.GetContainerItemInfo and C_Item and C_Item.GetItemInfoInstant) then return false end
  local info = C_Container.GetContainerItemInfo(bag, slot)
  if type(info) ~= "table" or issecret(info.itemID) or issecret(info.quality) or not info.itemID then return false end
  local quality = info.quality
  if not quality or quality < 2 or quality > 4 then return false end
  local classID = select(6, C_Item.GetItemInfoInstant(info.itemID))
  return classID == 2 or classID == 4 -- (weapon, armour)
end

-- (a protected button's state can come back secret: never tested, counted as no)
local function Yes(f, method)
  if not (f and type(f[method]) == "function") then return false end
  local ok, v = pcall(f[method], f)
  return ok and not issecret(v) and v == true
end

local function Show()
  if InCombatLockdown() then return end
  if not (modeOn or (ns:DisenchantClick() and IsAltKeyDown())) then return end
  local owner = last.owner
  if not (Yes(owner, "IsVisible") and Yes(owner, "IsMouseOver")) then return end
  if not (Known() and Disenchantable(last.bag, last.slot)) then return end
  button:SetAttribute("target-bag", last.bag)
  button:SetAttribute("target-slot", last.slot)
  button:ClearAllPoints()
  button:SetAllPoints(owner)
  button:Show()
  events:RegisterEvent("PLAYER_REGEN_DISABLED")
end

-- The item's tooltip, from over it
button:SetScript("OnEnter", function(self)
  if not last.bag then return end
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:SetBagItem(last.bag, last.slot)
  GameTooltip:Show()
end)
button:SetScript("OnLeave", function()
  GameTooltip:Hide()
  Hide()
end)
button:HookScript("PostClick", Hide)

-- Not a bag: the character window (its slots, the equipment flyout Alt opens on them), or an item outside the bags
local MAX_BAG = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
local function NotBags(owner, bag)
  if type(bag) ~= "number" or bag < 0 or bag > MAX_BAG then return true end
  local f, depth = owner, 0
  while f and depth < 15 do
    if f == EquipmentFlyoutFrame or f == CharacterFrame or f == PaperDollFrame then return true end
    local name = f.GetName and f:GetName()
    if type(name) == "string" and (name:find("^EquipmentFlyout") or name:find("^Character%a*Slot")) then return true end
    f = f.GetParent and f:GetParent() or nil
    depth = depth + 1
  end
  return false
end
ns.DisenchantNotBags = NotBags -- (for the tests)

if GameTooltip and GameTooltip.SetBagItem then
  hooksecurefunc(GameTooltip, "SetBagItem", function(tooltip, bag, slot)
    local owner = tooltip.GetOwner and tooltip:GetOwner()
    if not owner or owner == button then return end
    if NotBags(owner, bag) then
      last.owner, last.bag, last.slot = nil, nil, nil
      Hide()
      return
    end
    last.owner, last.bag, last.slot = owner, bag, slot
    if (ns:DisenchantClick() or modeOn) and Known() then events:RegisterEvent("MODIFIER_STATE_CHANGED") end
    Show()
  end)
end

events:SetScript("OnEvent", function(self, event, key, down)
  if event == "PLAYER_REGEN_DISABLED" then
    Hide() -- (before the fight's lock)
  elseif key == "LALT" or key == "RALT" then
    local owner = last.owner
    if not button:IsShown() and not (Yes(owner, "IsVisible") and Yes(owner, "IsMouseOver")) then
      self:UnregisterEvent("MODIFIER_STATE_CHANGED") -- (off the bags: until the next item's tooltip)
      return
    end
    if down == 1 then Show() elseif not modeOn then Hide() end
  end
end)

function ns:SetDisenchantMode(on)
  modeOn = on and true or false
  if modeOn then Show() else Hide() end
end

-- Its line in the portrait's menu: added once the addons are loaded, so after theirs (Easy Fishing's Fishing part)
local function MenuLine(owner, root)
  if not (root and root.CreateCheckbox) then return end
  if not (modeOn or Known()) then return end
  local L = ns.L or {}
  local line = root:CreateCheckbox(L.MENU_DISENCHANT_MODE or "Disenchant mode", function() return modeOn end,
    function() ns:SetDisenchantMode(not modeOn) end)
  if line and line.SetTooltip then
    line:SetTooltip(function(tooltip)
      GameTooltip_SetTitle(tooltip, L.MENU_DISENCHANT_MODE or "Disenchant mode")
      GameTooltip_AddNormalLine(tooltip, L.DISENCHANT_MODE_TIP or "")
    end)
  end
end
ns.DisenchantMenuLine = MenuLine -- (for the tests)
local menuWait = CreateFrame("Frame")
menuWait:RegisterEvent("PLAYER_ENTERING_WORLD")
menuWait:SetScript("OnEvent", function(self)
  self:UnregisterAllEvents()
  if Menu and Menu.ModifyMenu then Menu.ModifyMenu("MENU_UNIT_SELF", MenuLine) end
end)

-- For the mouse report (/cl souris): where Alt + click stands
function ns:DisenchantReport()
  local owner = last.owner
  local name = owner and owner.GetName and owner:GetName() or (owner and "?" or "none")
  return ("Alt-click disenchant: box %s, Disenchant known %s, last bag item %s (%s, %s), disenchantable %s, Alt %s, its button %s, disenchant mode %s"):format(
    tostring(ns:DisenchantClick()), tostring(Known()), tostring(name), tostring(last.bag), tostring(last.slot),
    tostring(last.bag and Disenchantable(last.bag, last.slot) or false), tostring(IsAltKeyDown and IsAltKeyDown() or false),
    button:IsShown() and "shown" or "hidden", tostring(modeOn))
end
