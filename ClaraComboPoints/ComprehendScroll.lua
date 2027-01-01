local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - a right click on a scroll to comprehend, in the bags, casts Comprehend Scroll on it: mages only
-- (no other class has the spell), one click, one cast, on that scroll. The game's own secure button does it (its spell,
-- and the item it aims at: target-bag, target-slot), laid over the scroll while its tooltip shows and no modifier is
-- held. Every other click goes through it to the bag's own button: a left click picks the scroll up (or drags it), a
-- middle click opens Clara's mail menu for it, as on any item. Over the game's bags and ClassicUI's alike (their tooltip
-- names the item: GameTooltip:SetBagItem); the bags only. Not while the mail, a trade or a vendor is open (a right
-- click there puts the scroll in the letter, the trade or sells it). Not in a fight (the game moves no such button then). A box in
-- the game's options (Esc > Options > AddOns > Clara Combo Points), shown to mages, turns it off.

local ADDON, ns = ...

local COMPREHEND = 1296017
local issecret = issecretvalue or function() return false end
-- the scrolls to comprehend (their names garbled words, until comprehended): the ones seen on WoW Forever; another,
-- "Scroll: " and capitals, counts too
local SCROLLS = {
  [211780] = true, [211784] = true, [211785] = true, [211786] = true, [211787] = true, [211853] = true, [211854] = true,
  [211855] = true, [213543] = true, [213544] = true, [213545] = true, [213546] = true, [213547] = true, [281015] = true,
  [281016] = true, [281017] = true, [281018] = true,
}
ns.COMPREHEND_SCROLLS = SCROLLS -- (for the tests)

function ns:ComprehendClick() return not (self.sv and self.sv.comprehendClick == false) end

local button = CreateFrame("Button", "ClaraComprehendButton", UIParent, "SecureActionButtonTemplate")
button:SetFrameStrata("TOOLTIP")
button:RegisterForClicks("RightButtonUp") -- (the release only: one click, one cast)
-- (its spell and settings: after a /reload in a fight the game refuses a secure button's settings until the fight
-- ends; set then, the button unused in a fight anyway)
local function SetUp()
  button:SetAttribute("useOnKeyDown", false) -- (on the release whatever the game's "cast on key down": it hears no press)
  button:SetAttribute("type2", "spell")
  button:SetAttribute("spell2", COMPREHEND)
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
mark:SetColorTexture(0.41, 0.8, 0.94, 0.18) -- (the mage's blue, light: the scroll still shows)

local last = {} -- the bag item whose tooltip showed last: its button, bag, slot
-- (for Clara's mail menu, a middle click: the bag item under the mouse, as a bag button tells it)
function button:GetBagID() return last.bag end
local events = CreateFrame("Frame")

local function Hide()
  if InCombatLockdown() or not button:IsShown() then return end
  button:Hide()
  button:ClearAllPoints()
  events:UnregisterEvent("PLAYER_REGEN_DISABLED")
end
ns.HideComprehend = Hide

function ns:SetComprehendClick(on)
  if not self.sv then return end
  if on then self.sv.comprehendClick = nil else self.sv.comprehendClick = false end
  if not on then Hide() end
end

local function Mage()
  local _, class = UnitClass("player")
  return class == "MAGE"
end

-- Known: any of the game's own answers
local function Known()
  local function Yes2(fn, ...)
    if type(fn) ~= "function" then return false end
    local ok, v = pcall(fn, ...)
    return ok and not issecret(v) and v == true
  end
  return Yes2(IsPlayerSpell, COMPREHEND) or Yes2(IsSpellKnown, COMPREHEND)
    or Yes2(IsSpellKnownOrOverridesKnown, COMPREHEND)
    or Yes2(C_SpellBook and C_SpellBook.IsSpellKnown, COMPREHEND)
    or Yes2(C_SpellBook and C_SpellBook.IsSpellInSpellBook, COMPREHEND)
end

-- A scroll to comprehend
local function Scroll(bag, slot)
  if not (C_Container and C_Container.GetContainerItemInfo) then return false end
  local info = C_Container.GetContainerItemInfo(bag, slot)
  if type(info) ~= "table" or issecret(info.itemID) or not info.itemID then return false end
  if SCROLLS[info.itemID] then return true end
  local link = info.hyperlink
  local name = type(link) == "string" and not issecret(link) and link:match("|h%[(.-)%]|h")
  return type(name) == "string" and name:match("^Scroll: %u[%u ]*$") ~= nil
end
ns.ComprehendScroll = Scroll -- (for the tests)

-- (a protected button's state can come back secret: never tested, counted as no)
local function Yes(f, method)
  if not (f and type(f[method]) == "function") then return false end
  local ok, v = pcall(f[method], f)
  return ok and not issecret(v) and v == true
end

-- A window where a right click on a bag item has its own use: the mail (put in the letter), a trade, a vendor (sold):
-- the game's right click left alone while one is open
local function ItemWindowOpen()
  for _, f in ipairs({ _G.MailFrame, _G.SendMailFrame, _G.TradeFrame, _G.MerchantFrame }) do
    if f and Yes(f, "IsVisible") then return true end
  end
  return false
end
ns.ComprehendItemWindowOpen = ItemWindowOpen -- (for the tests)

local through -- (the clicks it lets through to the bag's button, set once: never in a fight)
local function Show()
  if InCombatLockdown() then return end
  local owner = last.owner
  -- (anything else under the mouse: the button put away, from over the item before)
  if not ns:ComprehendClick() or IsModifierKeyDown() or ItemWindowOpen() or not (Yes(owner, "IsVisible") and Yes(owner, "IsMouseOver"))
    or not (Mage() and Known() and Scroll(last.bag, last.slot)) then
    return Hide()
  end
  if not through then
    through = pcall(button.SetPassThroughButtons, button, "LeftButton", "MiddleButton", "Button4", "Button5")
    if not through then return Hide() end
  end
  button:SetAttribute("target-bag", last.bag)
  button:SetAttribute("target-slot", last.slot)
  button:SetID(last.slot)
  button:ClearAllPoints()
  button:SetAllPoints(owner)
  button:Show()
  events:RegisterEvent("PLAYER_REGEN_DISABLED")
end

-- The item's tooltip, from over it, and what a right click does
button:SetScript("OnEnter", function(self)
  if not last.bag then return end
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:SetBagItem(last.bag, last.slot)
  local spell = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(COMPREHEND)
  if type(spell) ~= "string" or issecret(spell) then spell = "Comprehend Scroll" end
  local tip = ns.L and ns.L.COMPREHEND_TIP
  if tip then GameTooltip:AddLine(tip:format(spell), 0.41, 0.8, 0.94) end
  GameTooltip:Show()
end)
button:SetScript("OnLeave", function()
  GameTooltip:Hide()
  Hide()
end)
button:HookScript("PostClick", Hide)

-- Not a bag: the character window (its slots, the equipment flyout), or an item outside the bags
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
    if ns:ComprehendClick() and Mage() then events:RegisterEvent("MODIFIER_STATE_CHANGED") end
    Show()
  end)
end

events:SetScript("OnEvent", function(self, event)
  if event == "PLAYER_REGEN_DISABLED" then
    Hide() -- (before the fight's lock)
    return
  end
  -- a modifier pressed: the bag's own button (Shift + right click and the like); all let go: the scroll's again
  local owner = last.owner
  if not button:IsShown() and not (Yes(owner, "IsVisible") and Yes(owner, "IsMouseOver")) then
    self:UnregisterEvent("MODIFIER_STATE_CHANGED") -- (off the bags: until the next item's tooltip)
    return
  end
  if IsModifierKeyDown() then Hide() else Show() end
end)

-- For the mouse report (/cl souris): where the right click on a scroll stands
function ns:ComprehendReport()
  local owner = last.owner
  local name = owner and owner.GetName and owner:GetName() or (owner and "?" or "none")
  return ("Right-click Comprehend Scroll: box %s, mage %s, known %s, last bag item %s (%s, %s), a scroll %s, its button %s"):format(
    tostring(ns:ComprehendClick()), tostring(Mage()), tostring(Known()), tostring(name), tostring(last.bag), tostring(last.slot),
    tostring(last.bag and Scroll(last.bag, last.slot) or false), button:IsShown() and "shown" or "hidden")
end
