local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - Alt over the character window's ammo slot: the arrows and bullets in the bags, in a list drawn as
-- the game's own for the other slots (the game leaves the ammo slot out of it), one button per kind of ammo with its
-- count in the bags; a click (Alt held, as on the game's list) puts that ammo in the slot. The ammo the slot holds is
-- left out, as the game leaves out what a slot holds; with a bow or a crossbow, only arrows, with a gun, only bullets.
-- Opens under the slot, as the weapons' lists do (Flyout.lua); goes away as Alt is released, as the game's does.
-- The ammo is put in the slot as a drag onto it does (the stack picked up, then dropped on the slot): never from a
-- right click (with a merchant open, a right click sells). With the game's own window and with ClassicUI Forever's,
-- which keeps the game's slots. Its state in /cl souris (the "Alt over the ammo slot" line).

local ADDON, ns = ...

local AMMO = INVSLOT_AMMO or 0
local RANGED = INVSLOT_RANGED or 18
local PROJECTILE = (Enum and Enum.ItemClass and Enum.ItemClass.Projectile) or 6
local WEAPON = (Enum and Enum.ItemClass and Enum.ItemClass.Weapon) or 2
local ARROW, BULLET = 2, 3                        -- (the projectiles' subclasses)
local FOR_ARROWS = { [2] = true, [18] = true }    -- bows, crossbows
local FOR_BULLETS = { [3] = true }                -- guns
local PER_ROW = EQUIPMENTFLYOUT_ITEMS_PER_ROW or 5
local MAX = EQUIPMENTFLYOUT_ITEMS_PER_PAGE or 20
local ITEM_W, ITEM_H = EFITEM_WIDTH or 37, EFITEM_HEIGHT or 37
local XOFF, YOFF = EFITEM_XOFFSET or 4, EFITEM_YOFFSET or -5
local BORDER = EQUIPMENTFLYOUT_BORDERWIDTH or 3
local HEIGHT = EQUIPMENTFLYOUT_HEIGHT or 43
local GAP = 2 -- (between the slot and the list's border, as Flyout.lua's)
local BG = "Interface\\PaperDollInfoFrame\\UI-GearManager-Flyout"
local HIGHLIGHT = "Interface\\PaperDollInfoFrame\\UI-GearManager-ItemButton-Highlight"

local issecret = issecretvalue or function() return false end

local slot, flyout
local buttons, shown = {}, {}
local last = "nothing yet"

local function Alt() return IsModifiedClick and IsModifiedClick("SHOWITEMFLYOUT") end

local function Plain(v) return v ~= nil and not issecret(v) end

-- Which ammo the ranged weapon takes: ARROW, BULLET, or nil (no bow, crossbow or gun: any)
local function Fits()
  local id = GetInventoryItemID and GetInventoryItemID("player", RANGED)
  if not Plain(id) then return nil end
  local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(id)
  if classID ~= WEAPON then return nil end
  if FOR_ARROWS[subclassID] then return ARROW end
  if FOR_BULLETS[subclassID] then return BULLET end
  return nil
end

-- The ammo in the bags, one entry per kind (its first stack, its count in all the bags), in the bags' order
local function Items()
  local list, seen = {}, {}
  local fits = Fits()
  local held = GetInventoryItemID and GetInventoryItemID("player", AMMO)
  if not Plain(held) then held = nil end
  local lastBag = NUM_BAG_SLOTS or 4
  for bag = 0, lastBag do
    for s = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
      local info = C_Container.GetContainerItemInfo(bag, s)
      local id = info and info.itemID
      if Plain(id) and id ~= held then
        local _, _, _, _, icon, classID, subclassID = C_Item.GetItemInfoInstant(id)
        if classID == PROJECTILE and (subclassID == ARROW or subclassID == BULLET) and (not fits or subclassID == fits) then
          local e = seen[id]
          if not e then
            e = { id = id, bag = bag, slot = s, icon = info.iconFileID or icon, quality = info.quality,
              bound = info.isBound, count = 0 }
            seen[id] = e
            list[#list + 1] = e
          elseif e.locked and not info.isLocked then
            e.bag, e.slot = bag, s -- (a stack not being moved, to pick up)
          end
          e.locked = e.locked == nil and info.isLocked or (e.locked and info.isLocked)
          local n = info.stackCount
          if Plain(n) then e.count = e.count + n end
        end
      end
    end
  end
  return list
end

-- The list's background: the game's own pieces, as its EquipmentFlyout_UpdateItems lays them for n buttons
local function Background(frame, n)
  local bgs = frame.bgs
  local used = 0
  local function Piece(coords, w, h, prev, below)
    used = used + 1
    local t = bgs[used]
    if not t then
      t = frame:CreateTexture(nil, "BACKGROUND")
      t:SetTexture(BG)
      bgs[used] = t
    end
    t:ClearAllPoints()
    t:SetTexCoord(unpack(coords))
    t:SetSize(w, h)
    if not prev then
      t:SetPoint("TOPLEFT", frame, "TOPLEFT", -5, 4)
    elseif below then
      t:SetPoint("TOPLEFT", prev, "BOTTOMLEFT")
    else
      t:SetPoint("TOPLEFT", prev, "TOPRIGHT")
    end
    t:Show()
    return t
  end
  local rowH = EQUIPMENTFLYOUT_ONEROW_HEIGHT or 54
  if n == 1 then
    local a = Piece(EQUIPMENTFLYOUT_ONESLOT_LEFT_COORDS or { 0, 0.09765625, 0.5546875, 0.77734375 },
      EQUIPMENTFLYOUT_ONESLOT_LEFTWIDTH or 25, rowH)
    Piece(EQUIPMENTFLYOUT_ONESLOT_RIGHT_COORDS or { 0.41796875, 0.51171875, 0.5546875, 0.77734375 },
      EQUIPMENTFLYOUT_ONESLOT_RIGHTWIDTH or 24, rowH, a)
  elseif n <= PER_ROW then
    local prev = Piece(EQUIPMENTFLYOUT_ONEROW_LEFT_COORDS or { 0, 0.16796875, 0.5546875, 0.77734375 },
      EQUIPMENTFLYOUT_ONEROW_LEFT_WIDTH or 43, rowH)
    for _ = 2, n - 1 do
      prev = Piece(EQUIPMENTFLYOUT_ONEROW_CENTER_COORDS or { 0.16796875, 0.328125, 0.5546875, 0.77734375 },
        EQUIPMENTFLYOUT_ONEROW_CENTER_WIDTH or 41, rowH, prev)
    end
    Piece(EQUIPMENTFLYOUT_ONEROW_RIGHT_COORDS or { 0.328125, 0.51171875, 0.5546875, 0.77734375 },
      EQUIPMENTFLYOUT_ONEROW_RIGHT_WIDTH or 47, rowH, prev)
  else
    local rows = math.ceil(n / PER_ROW)
    local width = EQUIPMENTFLYOUT_MULTIROW_WIDTH or 214
    local prev = Piece(EQUIPMENTFLYOUT_MULTIROW_TOP_COORDS or { 0, 0.8359375, 0, 0.19140625 },
      width, EQUIPMENTFLYOUT_MULTIROW_TOP_HEIGHT or 49)
    for _ = 2, rows - 1 do
      prev = Piece(EQUIPMENTFLYOUT_MULTIROW_MIDDLE_COORDS or { 0, 0.8359375, 0.19140625, 0.35546875 },
        width, EQUIPMENTFLYOUT_MULTIROW_MIDDLE_HEIGHT or 42, prev, true)
    end
    Piece(EQUIPMENTFLYOUT_MULTIROW_BOTTOM_COORDS or { 0, 0.8359375, 0.35546875, 0.546875 },
      width, EQUIPMENTFLYOUT_MULTIROW_BOTTOM_HEIGHT or 49, prev, true)
  end
  for i = used + 1, #bgs do bgs[i]:Hide() end
end

local Refresh

-- A kind of ammo put in the slot, as a drag onto the slot does: its stack picked up, then dropped on the slot
local function Equip(e)
  if GetCursorInfo() then
    last = "the cursor held something: left as it was"
    return
  end
  local info = C_Container.GetContainerItemInfo(e.bag, e.slot)
  if not (info and info.itemID == e.id) or info.isLocked then
    last = "its stack moved: the list read again"
    Refresh()
    return
  end
  C_Container.PickupContainerItem(e.bag, e.slot)
  PickupInventoryItem(AMMO)
  if CursorHasItem and CursorHasItem() then
    ClearCursor() -- (not taken by the slot: back where it was)
    last = ("item %d not taken by the slot (put back)"):format(e.id)
  else
    last = ("item %d put in the slot"):format(e.id)
  end
end

local function Tooltip(b)
  local e = b.entry
  if not e then return end
  GameTooltip:SetOwner(b, "ANCHOR_NONE")
  if EquipmentFlyoutButton_UpdateTooltipAnchors then
    EquipmentFlyoutButton_UpdateTooltipAnchors(b, GameTooltip)
  else
    GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
  end
  GameTooltip:SetBagItem(e.bag, e.slot)
  GameTooltip:Show()
end

local function Button(i)
  local b = buttons[i]
  if b then return b end
  local frame = flyout.buttonFrame
  b = CreateFrame("ItemButton", "ClaraAmmoFlyoutButton" .. i, frame, "EquipmentFlyoutButtonTemplate")
  if (i - 1) % PER_ROW == 0 then
    b:SetPoint("TOPLEFT", frame, "TOPLEFT", BORDER, -BORDER - (ITEM_H - YOFF) * ((i - 1) / PER_ROW))
  else
    b:SetPoint("TOPLEFT", buttons[i - 1], "TOPRIGHT", XOFF, 0)
  end
  b:SetScript("OnEnter", Tooltip)
  b:SetScript("OnLeave", function() GameTooltip:Hide() ResetCursor() end)
  b:SetScript("OnClick", function(self) if self.entry then Equip(self.entry) end end)
  b.UpdateTooltip = Tooltip
  buttons[i] = b
  return b
end

local function Build()
  local parent = PaperDollFrame or slot:GetParent()
  flyout = CreateFrame("Frame", "ClaraAmmoFlyout", parent)
  flyout:SetFrameStrata("HIGH")
  flyout:Hide()
  local hl = flyout:CreateTexture(nil, "OVERLAY")
  hl:SetTexture(HIGHLIGHT)
  hl:SetTexCoord(0, 0.78125, 0, 0.78125)
  flyout.Highlight = hl
  local frame = CreateFrame("Frame", "ClaraAmmoFlyoutButtons", flyout)
  frame:SetFrameStrata("HIGH")
  frame:EnableMouse(true)
  frame:SetClampedToScreen(true)
  frame.bgs = {}
  flyout.buttonFrame = frame
  -- (Alt released: gone, as the game's)
  flyout:SetScript("OnUpdate", function(self) if not Alt() then self:Hide() end end)
  flyout:SetScript("OnEvent", function(_, event, unit)
    if event == "BAG_UPDATE" or (event == "UNIT_INVENTORY_CHANGED" and unit == "player") then Refresh() end
  end)
  flyout:SetScript("OnShow", function(self)
    self:RegisterEvent("BAG_UPDATE")
    self:RegisterEvent("UNIT_INVENTORY_CHANGED")
  end)
  flyout:SetScript("OnHide", function(self)
    self:UnregisterEvent("BAG_UPDATE")
    self:UnregisterEvent("UNIT_INVENTORY_CHANGED")
    wipe(shown)
  end)
end

-- The list laid out again from the bags (shown, or hidden when there is no other ammo)
Refresh = function()
  if not flyout then return end
  local list = Items()
  wipe(shown)
  local n = math.min(#list, MAX)
  if n == 0 then
    flyout:Hide()
    return
  end
  local level = UnitLevel("player") or 0
  for i = 1, n do
    local e, b = list[i], Button(i)
    shown[i] = e
    b.entry = e
    SetItemButtonTexture(b, e.icon)
    SetItemButtonCount(b, e.count)
    if SetItemButtonQuality then SetItemButtonQuality(b, e.quality, e.id, false, e.bound) end
    local minLevel = select(5, C_Item.GetItemInfo(e.id))
    if Plain(minLevel) and minLevel > level then
      SetItemButtonTextureVertexColor(b, 0.9, 0, 0) -- (not usable yet: red, as the game's unusable items)
    else
      SetItemButtonTextureVertexColor(b, 1, 1, 1)
    end
    SetItemButtonNormalTextureVertexColor(b, 1, 1, 1)
    if b.UpgradeIcon then b.UpgradeIcon:Hide() end
    if b.cooldown then b.cooldown:Hide() end
    b:Show()
    if b:IsMouseOver() then Tooltip(b) end
  end
  for i = n + 1, #buttons do
    buttons[i].entry = nil
    buttons[i]:Hide()
  end
  -- (as the game's: around the slot its highlight, its size from the slot's, under it the buttons)
  local r = (slot:GetWidth() or ITEM_W) / ITEM_W
  flyout:ClearAllPoints()
  flyout:SetSize(HEIGHT * r, HEIGHT * r)
  flyout:SetPoint("TOPLEFT", slot, "TOPLEFT", -BORDER * r, BORDER * r)
  flyout.Highlight:ClearAllPoints()
  flyout.Highlight:SetSize(50 * r, 50 * r)
  flyout.Highlight:SetPoint("LEFT", flyout, "LEFT", -4 * r, 0)
  local frame = flyout.buttonFrame
  local across = math.min(n, PER_ROW)
  frame:ClearAllPoints()
  frame:SetPoint("TOPLEFT", slot, "BOTTOMLEFT", -BORDER, -GAP)
  frame:SetWidth(across * ITEM_W + (across - 1) * XOFF + BORDER)
  frame:SetHeight(HEIGHT + math.floor((n - 1) / PER_ROW) * (ITEM_H - YOFF))
  Background(frame, n)
  flyout:SetFrameLevel(math.max(0, (slot:GetFrameLevel() or 1) - 1))
  if not flyout:IsShown() then
    -- (the game's list, opened on another slot as Alt was held on the way: put away, as the game does)
    if EquipmentFlyoutFrame and EquipmentFlyoutFrame:IsShown() then EquipmentFlyoutFrame:Hide() end
    flyout:Show()
  end
end

-- Alt over the slot: the list; Alt released: gone
local function Update()
  if not slot then return end
  if Alt() and slot:IsVisible() and slot:IsMouseOver() then
    if not flyout then Build() end
    Refresh()
  elseif flyout and flyout:IsShown() and not Alt() then
    flyout:Hide()
  end
end

local function Setup()
  slot = _G.CharacterAmmoSlot
  if not (slot and slot.HookScript and C_Container and C_Container.GetContainerItemInfo and PickupInventoryItem) then
    slot = nil
    return
  end
  slot:HookScript("OnEnter", Update)
  slot:HookScript("OnHide", function() if flyout then flyout:Hide() end end)
  -- (the game's list opened on another slot: this one put away)
  if EquipmentFlyout_Show then
    hooksecurefunc("EquipmentFlyout_Show", function(button)
      if flyout and button ~= slot and flyout:IsShown() then flyout:Hide() end
    end)
  end
  local watch = CreateFrame("Frame")
  watch:RegisterEvent("MODIFIER_STATE_CHANGED")
  watch:SetScript("OnEvent", Update)
end

local setup = CreateFrame("Frame")
setup:RegisterEvent("PLAYER_LOGIN")
setup:SetScript("OnEvent", function(self)
  self:UnregisterEvent("PLAYER_LOGIN")
  Setup()
end)

ns.AmmoFlyoutUpdate = Update -- (for the tests)

function ns:AmmoFlyoutReport()
  local kinds = 0
  for _ in ipairs(shown) do kinds = kinds + 1 end
  return ("Alt over the ammo slot: slot %s, list %s (%d kind(s)), last: %s"):format(
    slot and (slot:IsVisible() and "shown" or "hidden") or "none",
    flyout and flyout:IsShown() and "shown" or "hidden", kinds, last)
end
