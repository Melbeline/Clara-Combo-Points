local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - poisons for rogues.
--   * In the professions window, on a Poisons recipe: two buttons with the poison's icon at the foot of the recipe, the
--     main hand's and the off hand's; dragged to an action bar, each becomes a macro of the character's ("/use" the
--     poison, "/use 16" or "/use 17") that puts that poison on that hand. Out of combat (the game makes no macro in one).
--     A Poisons recipe: the item it makes is a poison (every rank, Forever's own by its name), or its profession is
--     Poisons (C_TradeSkillUI.GetProfessionInfoByRecipeID: the skill line 40).
--   * The auto-confirm box for poisons (EnchantConfirm.lua): ticked by default.
-- (The bags keep the game's own clicks: a right click readies the poison, a left click picks it up.)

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

local function Macro(item, slot) return ("/use item:%d\n/use %d"):format(item, slot) end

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

-- The poison item of a macro Clara made for a hand (its index) and the hand (16, 17), else nil: on the cursor, it
-- goes on the HUD's rows as that poison for that hand (Tracker.lua, LearnedSpells.lua: "item:ID:16" or "item:ID:17")
function ns.PoisonMacroItem(index)
  if type(index) ~= "number" or issecret(index) or not GetMacroInfo then return nil end
  local ok, _, _, body = pcall(GetMacroInfo, index)
  if not ok or type(body) ~= "string" or issecret(body) then return nil end
  local item, again, slot = body:match("^#showtooltip item:(%d+)\n/use item:(%d+)\n/use (%d+)%s*$")
  if not item or item ~= again or (slot ~= "16" and slot ~= "17") then return nil end
  return tonumber(item), tonumber(slot)
end

local handButtons = {}
local function RecipeItem(form)
  local info = form and form.GetRecipeInfo and form:GetRecipeInfo()
  local recipe = info and info.recipeID
  if not recipe then return nil end
  -- (the item it makes: its output's, else its schematic's)
  local item
  if C_TradeSkillUI.GetRecipeOutputItemData then
    local ok, out = pcall(C_TradeSkillUI.GetRecipeOutputItemData, recipe)
    item = ok and type(out) == "table" and out.itemID or nil
  end
  if not item and C_TradeSkillUI.GetRecipeSchematic then
    local ok, sch = pcall(C_TradeSkillUI.GetRecipeSchematic, recipe, false)
    item = ok and type(sch) == "table" and sch.outputItemID or nil
  end
  if type(item) ~= "number" or issecret(item) then return nil end
  if ns.IsPoisonItem(item) then return item end
  -- (its profession Poisons: the game's own answer for the recipe)
  if C_TradeSkillUI.GetProfessionInfoByRecipeID then
    local ok, info = pcall(C_TradeSkillUI.GetProfessionInfoByRecipeID, recipe)
    if ok and type(info) == "table" and (info.parentProfessionID == POISONS_LINE or info.professionID == POISONS_LINE) then
      return item
    end
  end
  return nil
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

-- What the poisons' buttons saw last, for /cl souris
function ns:PoisonsReport()
  local b = handButtons[MAIN]
  local form = ProfessionsFrame and ProfessionsFrame.CraftingPage and ProfessionsFrame.CraftingPage.SchematicForm
  local info = form and form.GetRecipeInfo and form:GetRecipeInfo()
  return ("poisons: a rogue %s, the recipe %s, its poison %s, the buttons %s"):format(tostring(IsRogue()),
    tostring(info and info.recipeID), tostring(b and b.item), b and (b:IsShown() and "shown" or "hidden") or "not made")
end
