-- Clara Combo Points - poisons put on in one click (rogues only).
--   * In the bags (the game's bag windows, each bag or all of them in one): a left click on a poison puts it on the main
--     hand, a right click on the off hand, any poison and any rank (the game's own way: "/use" the poison, then "/use 16"
--     or "/use 17", from a secure button laid over the bag's slot). Out of combat: the game allows no secure button to
--     be laid, moved or taken away in a fight; they are taken away as a fight starts (the bags then as the game's) and
--     laid again once it is over. Dragged, the poison moves as usual; Shift and the other modified clicks: the game's.
--   * In the professions window, on a Poisons recipe: two buttons with the poison's icon at the foot of the recipe, the
--     main hand's and the off hand's; dragged to an action bar, each becomes a macro of the character's ("/use" the
--     poison, "/use 16" or "/use 17") that puts that poison on that hand. Out of combat (the game makes no macro in one).
--   * The auto-confirm box for poisons (EnchantConfirm.lua): ticked by default.

local ADDON, ns = ...
local L = ns.L

local issecret = issecretvalue or function() return false end
local MAIN, OFF = 16, 17
local POISONS_LINE = 40 -- (the Poisons skill line)

-- The poisons the game gives (every rank): their item IDs
local KNOWN = {
  [6947] = true, [6949] = true, [6950] = true, [8926] = true, [8927] = true, [8928] = true, -- Instant Poison I-VI
  [2892] = true, [2893] = true, [8984] = true, [8985] = true, [20844] = true,               -- Deadly Poison I-V
  [3775] = true, [3776] = true,                                                            -- Crippling Poison I-II
  [5237] = true, [6951] = true, [9186] = true,                                             -- Mind-numbing Poison I-III
  [10918] = true, [10920] = true, [10921] = true, [10922] = true,                          -- Wound Poison I-IV
}

local function IsRogue()
  local _, class = UnitClass("player")
  return class == "ROGUE"
end

-- A poison's name (any language: the word of the player's, "Poison", "Gift"...)
function ns.IsPoisonName(name)
  if type(name) ~= "string" or issecret(name) then return false end
  local word = L.POISON_WORD or "poison"
  local low = name:lower()
  return low:find(word:lower(), 1, true) ~= nil or low:find("poison", 1, true) ~= nil
end

-- A poison item: one of the game's, or a consumable named so that is no potion, elixir nor flask (Forever's own)
function ns.IsPoisonItem(id)
  if type(id) ~= "number" or issecret(id) then return false end
  if KNOWN[id] then return true end
  local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
  if not ns.IsPoisonName(name) then return false end
  local _, _, _, _, _, classID, subClassID = C_Item.GetItemInfoInstant(id)
  return classID == 0 and subClassID ~= 1 and subClassID ~= 2 and subClassID ~= 3
end

---------------------------------------------------------------------------
-- The bags: a secure button over each poison's slot
---------------------------------------------------------------------------
local overlays = {}   -- each bag slot button: its button
local queued          -- (laid again once the fight is over)

local function Macro(item, slot) return ("/use item:%d\n/use %d"):format(item, slot) end

local function Overlay(button)
  local o = overlays[button]
  if o then return o end
  o = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
  o:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  o:RegisterForDrag("LeftButton")
  -- (a plain click: the macro; a modified one: none, the game's own way below)
  o:SetAttribute("type1", "macro")
  o:SetAttribute("type2", "macro")
  o:SetScript("PostClick", function(self, mouse)
    if not IsModifiedClick() then return end
    local link = C_Container.GetContainerItemLink(self.bag, self.slot)
    if link and HandleModifiedItemClick then HandleModifiedItemClick(link) end
  end)
  o:SetScript("OnDragStart", function(self) C_Container.PickupContainerItem(self.bag, self.slot) end)
  o:SetScript("OnReceiveDrag", function(self) C_Container.PickupContainerItem(self.bag, self.slot) end)
  o:SetScript("OnEnter", function(self)
    local b = self.button
    if b and b:GetScript("OnEnter") then pcall(b:GetScript("OnEnter"), b) end
    if GameTooltip:IsOwned(b) or GameTooltip:IsShown() then
      GameTooltip:AddLine(L.POISON_BAG_TIP, 0.25, 1, 0.25, true)
      GameTooltip:Show()
    end
  end)
  o:SetScript("OnLeave", function(self)
    local b = self.button
    if b and b:GetScript("OnLeave") then pcall(b:GetScript("OnLeave"), b) end
    GameTooltip:Hide()
  end)
  o.button = button
  overlays[button] = o
  -- (the slot hidden, its bag closed: its button too)
  button:HookScript("OnHide", function() if not InCombatLockdown() then o:Hide() end end)
  return o
end

local function BagButtons()
  local list = {}
  local frames = {}
  for i = 1, NUM_CONTAINER_FRAMES or 13 do frames[#frames + 1] = _G["ContainerFrame" .. i] end
  frames[#frames + 1] = _G.ContainerFrameCombinedBags
  for _, f in ipairs(frames) do
    if type(f) == "table" and f.IsShown and f:IsShown() and f.EnumerateValidItems then
      for _, b in f:EnumerateValidItems() do list[#list + 1] = b end
    end
  end
  return list
end

local function Lay()
  if not IsRogue() then return end
  if InCombatLockdown() then queued = true return end
  queued = nil
  local used = {}
  for _, b in ipairs(BagButtons()) do
    local bag, slot = b.GetBagID and b:GetBagID(), b:GetID()
    local info = bag and C_Container.GetContainerItemInfo(bag, slot)
    local id = info and info.itemID
    if b:IsVisible() and id and not issecret(id) and ns.IsPoisonItem(id) then
      local o = Overlay(b)
      o.bag, o.slot, o.item = bag, slot, id
      o:SetAttribute("macrotext1", Macro(id, MAIN))
      o:SetAttribute("macrotext2", Macro(id, OFF))
      o:ClearAllPoints()
      o:SetAllPoints(b)
      o:SetFrameStrata(b:GetFrameStrata())
      o:SetFrameLevel(b:GetFrameLevel() + 5)
      o:Show()
      used[o] = true
    end
  end
  for _, o in pairs(overlays) do if not used[o] then o:Hide() end end
end
ns.PoisonsLay = Lay
ns.PoisonOverlays = overlays -- (for the tests)

-- (a fight starts: taken away while the game still allows it, the bags the game's own during the fight; let go of
-- their slots too, so that no secure button holds a bag window still in the fight)
local function Lift()
  for _, o in pairs(overlays) do
    o:Hide()
    o:ClearAllPoints()
  end
end

---------------------------------------------------------------------------
-- The professions window: two buttons on a Poisons recipe, each dragged to a bar a macro of the character's
---------------------------------------------------------------------------
local function Say(text)
  if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffff7f00Clara|r " .. text) end
end

-- The macro of a poison for a hand: made (or brought up to date) and taken on the cursor
local function MacroName(item, slot)
  local name = C_Item.GetItemNameByID(item) or ("#" .. item)
  local word = L.POISON_WORD or "Poison"
  name = name:gsub("%s*" .. word:gsub("%p", "%%%0") .. "%s*", " "):gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
  local hand = slot == MAIN and L.POISON_MH_SHORT or L.POISON_OH_SHORT
  return name:sub(1, 15 - #hand) .. " " .. hand
end
ns.PoisonMacroName = MacroName

function ns.PoisonMacro(item, slot)
  if InCombatLockdown() then Say(L.POISON_COMBAT) return false end
  if not (CreateMacro and PickupMacro and GetMacroIndexByName) then return false end
  local name = MacroName(item, slot)
  local icon = C_Item.GetItemIconByID(item) or 134400
  local body = "#showtooltip item:" .. item .. "\n" .. Macro(item, slot)
  local index = GetMacroIndexByName(name)
  if index and index > 0 then
    if EditMacro then EditMacro(index, name, icon, body) end
  else
    local ok, made = pcall(CreateMacro, name, icon, body, true)
    if not ok or not made or made == 0 then Say(L.POISON_MACRO_FULL) return false end
    index = made
  end
  PickupMacro(index)
  return true
end

local handButtons = {}
local function RecipeItem(form)
  local info = form and form.GetRecipeInfo and form:GetRecipeInfo()
  local recipe = info and info.recipeID
  if not recipe then return nil end
  local line
  if C_TradeSkillUI.GetTradeSkillLineForRecipe then
    local ok, l = pcall(C_TradeSkillUI.GetTradeSkillLineForRecipe, recipe)
    line = ok and l or nil
  end
  if not line then
    local base = C_TradeSkillUI.GetBaseProfessionInfo and C_TradeSkillUI.GetBaseProfessionInfo()
    line = base and (base.parentProfessionID or base.professionID)
  end
  if line ~= POISONS_LINE then return nil end
  local out = C_TradeSkillUI.GetRecipeOutputItemData and C_TradeSkillUI.GetRecipeOutputItemData(recipe)
  return out and out.itemID
end

local function HandButton(form, slot)
  local b = CreateFrame("Button", nil, form)
  b:SetSize(36, 36)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetAllPoints()
  b.border = b:CreateTexture(nil, "OVERLAY")
  b.border:SetAtlas("Professions-Slot-Frame")
  b.border:SetPoint("TOPLEFT", -2, 2)
  b.border:SetPoint("BOTTOMRIGHT", 2, -2)
  b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
  b.label = b:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
  b.label:SetPoint("LEFT", b, "RIGHT", 8, 0)
  b.label:SetWidth(110)
  b.label:SetJustifyH("LEFT")
  b.label:SetText(slot == MAIN and L.POISON_MH or L.POISON_OH)
  b.slot = slot
  b:RegisterForDrag("LeftButton")
  b:SetScript("OnDragStart", function(self) if self.item then ns.PoisonMacro(self.item, self.slot) end end)
  b:SetScript("OnClick", function(self) if self.item then ns.PoisonMacro(self.item, self.slot) end end)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(self.slot == MAIN and L.POISON_MH or L.POISON_OH, 1, 1, 1)
    GameTooltip:AddLine(L.POISON_DRAG_TIP, nil, nil, nil, true)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  b:Hide()
  return b
end

local function UpdateHands()
  local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
  local form = page and page.SchematicForm
  if type(form) ~= "table" or type(form.IsVisible) ~= "function" then return end
  if not handButtons[MAIN] then
    handButtons[MAIN] = HandButton(form, MAIN)
    handButtons[OFF] = HandButton(form, OFF)
    handButtons[MAIN]:SetPoint("BOTTOMLEFT", form, "BOTTOMLEFT", 30, 40)
    handButtons[OFF]:SetPoint("LEFT", handButtons[MAIN], "RIGHT", 140, 0)
  end
  local item = IsRogue() and form:IsVisible() and RecipeItem(form) or nil
  for _, b in pairs(handButtons) do
    b.item = item
    if item then b.icon:SetTexture(C_Item.GetItemIconByID(item)) end
    b:SetShown(item ~= nil)
  end
end
ns.PoisonsUpdateHands = UpdateHands
ns.PoisonHandButtons = handButtons -- (for the tests)

local function SetupProfessions()
  local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
  local form = page and page.SchematicForm
  if type(form) ~= "table" or type(form.HookScript) ~= "function" or form.claraPoisons then return end
  form.claraPoisons = true
  if type(form.Init) == "function" then hooksecurefunc(form, "Init", UpdateHands) end
  form:HookScript("OnShow", UpdateHands)
  UpdateHands()
end
if EventUtil and EventUtil.ContinueOnAddOnLoaded then
  EventUtil.ContinueOnAddOnLoaded("Blizzard_Professions", SetupProfessions)
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event)
  if event == "PLAYER_LOGIN" then
    if not IsRogue() then return end
    for _, e in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do self:RegisterEvent(e) end
    local frames = {}
    for i = 1, NUM_CONTAINER_FRAMES or 13 do frames[#frames + 1] = _G["ContainerFrame" .. i] end
    frames[#frames + 1] = _G.ContainerFrameCombinedBags
    for _, f in ipairs(frames) do
      if type(f) == "table" and type(f.HookScript) == "function" then
        for _, method in ipairs({ "UpdateItems", "UpdateItemLayout" }) do
          if type(f[method]) == "function" then hooksecurefunc(f, method, Lay) end
        end
        f:HookScript("OnShow", Lay)
        -- (a bag closed: the buttons over its slots away with it)
        f:HookScript("OnHide", function()
          if InCombatLockdown() then return end
          for b, o in pairs(overlays) do if not b:IsVisible() then o:Hide() end end
        end)
      end
    end
    Lay()
  elseif event == "PLAYER_REGEN_DISABLED" then
    Lift()
    queued = true
  elseif event == "PLAYER_REGEN_ENABLED" then
    if queued then Lay() end
  else
    Lay()
  end
end)
