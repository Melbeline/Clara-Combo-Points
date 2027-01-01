local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - idTip 12.1.4 (by silverwind), built in (QoL.lua): the ids of what a tooltip
-- shows, on a line of their own (SpellID, ItemID, NpcID, QuestID, CurrencyID, EnchantID, IconID...),
-- each kind on or off. Its page in Esc > Options > AddOns > Clara Combo Points, its theme's page (its own: a box
-- per kind, in its four groups), its main boxes on its theme's page, /idtip. Saved in
-- ClaraIdTipDB, for the account. idTip's standalone addon is turned off for the character while this
-- one runs; its settings are carried over from the session it ran in, if this one has none yet.
-- idTip's code, as it is: on retail one post call of the tooltip data covers every kind; on the
-- classic clients (and WoW Forever when its tooltips have no ProcessInfo) the tooltip's scripts and
-- setters are hooked instead.

local ADDON, ns = ...
local L = ns.L

local kinds = {
  spell = "SpellID",
  item = "ItemID",
  unit = "NpcID",
  quest = "QuestID",
  talent = "TalentID",
  achievement = "AchievementID",
  criteria = "CriteriaID",
  ability = "AbilityID",
  artifactpower = "ArtifactPowerID",
  currency = "CurrencyID",
  enchant = "EnchantID",
  bonus = "BonusID",
  gem = "GemID",
  mount = "MountID",
  macro = "MacroID",
  set = "SetID",
  visual = "VisualID",
  source = "SourceID",
  species = "SpeciesID",
  icon = "IconID",
  areapoi = "AreaPoiID",
  vignette = "VignetteID",
  expansion = "ExpansionID",
  object = "ObjectID",
  traitnode = "TraitNodeID",
  traitentry = "TraitEntryID",
  traitdef = "TraitDefinitionID",
}

local defaultDisabledKinds = {bonus = true, traitnode = true, traitentry = true, traitdef = true}

-- options order, every kind in exactly one section
local kindSections = {
  {name = "IDT_SEC_ITEMS", "item", "currency", "enchant", "gem", "bonus", "set", "expansion"},
  {name = "IDT_SEC_SPELLS", "spell", "ability", "macro", "talent", "artifactpower",
    "traitnode", "traitentry", "traitdef"},
  {name = "IDT_SEC_WORLD", "unit", "object", "quest", "achievement", "criteria", "areapoi", "vignette"},
  {name = "IDT_SEC_COLLECTIONS", "mount", "species", "visual", "source", "icon"},
}

local function configKey(key)
  return key .. "Enabled"
end

-- The settings (idTip's idTipConfig): on/off, a box per kind, the version of their defaults
local db
local function Load(config)
  if type(config) ~= "table" then config = {} end
  if type(config.enabled) ~= "boolean" then config.enabled = true end
  -- 1, not 2, so a config written before the field existed still migrates
  if type(config.version) ~= "number" then config.version = 1 end
  for key in pairs(kinds) do
    if type(config[configKey(key)]) ~= "boolean" then
      config[configKey(key)] = not defaultDisabledKinds[key]
    end
  end
  if config.version == 1 then -- v1 to v2 - disable bonus kind
    config[configKey("bonus")] = false
    config.version = 2
  end
  return config
end

-- The standalone runs this session (the built-in one from the next reload): its settings taken, if
-- the built-in one has none yet
if ns:QolState("idtip") == "standalone" then
  local f = CreateFrame("Frame")
  f:RegisterEvent("PLAYER_LOGOUT")
  f:SetScript("OnEvent", function()
    if type(idTipConfig) ~= "table" or type(ClaraIdTipDB) == "table" then return end
    local copy = {}
    for k, v in pairs(idTipConfig) do
      if type(v) == "boolean" or type(v) == "number" then copy[k] = v end
    end
    ClaraIdTipDB = Load(copy)
  end)
end

-- Its options: its page, else the standalone idTip's while that one runs (found by name)
ns:SetQolOpener("idtip", function() ns:OpenSettingsTo(ns.idTipCategory or "idTip") end)

if not ns:QolRuns("idtip") then return end

ClaraIdTipDB = Load(ClaraIdTipDB) -- (saved variables load first: ## LoadSavedVariablesFirst)
db = ClaraIdTipDB

-- gated, so a namespace Blizzard drops costs one kind, not the addon. Callers check.
local GetSpellTexture = C_Spell and C_Spell.GetSpellTexture
local GetItemIconByID = C_Item and C_Item.GetItemIconByID
local GetItemInfo = C_Item and C_Item.GetItemInfo
local GetItemGem = C_Item and C_Item.GetItemGem
local GetItemSpell = C_Item and C_Item.GetItemSpell
local GetItemLinkByGUID = C_Item and C_Item.GetItemLinkByGUID -- retail only

local white = WHITE_FONT_COLOR or {r = 1, g = 1, b = 1}

-- Enum.TooltipDataType, identical on every client. Types with no useful id are absent.
-- https://warcraft.wiki.gg/wiki/Struct_TooltipData
local kindsByID = {
  [0]  = "item", -- Item
  [1]  = "spell", -- Spell
  [2]  = "unit", -- Unit
  [3]  = "unit", -- Corpse
  [4]  = "object", -- Object
  [5]  = "currency", -- Currency
  [7]  = "spell", -- UnitAura
  [8]  = "spell", -- AzeriteEssence
  [9]  = "species", -- CompanionPet, whose id is a species id
  [10] = "mount", -- Mount
  [11] = "spell", -- PetAction
  [12] = "achievement", -- Achievement
  [13] = "spell", -- EnhancedConduit
  [14] = "set", -- EquipmentSet
  [17] = "spell", -- RecipeRankInfo
  [18] = "spell", -- Totem
  [19] = "item", -- Toy
  [23] = "quest", -- Quest
  [24] = "quest", -- QuestPartyProgress
  [25] = "macro", -- Macro
}

local function addUnique(list, value)
  if not value then return end
  for _, existing in ipairs(list) do
    if existing == value then return end
  end
  list[#list + 1] = value
end

local function hook(target, method, callback)
  if callback and target and target[method] then
    hooksecurefunc(target, method, callback)
  end
end

local function hookScript(target, script, callback)
  if callback and target and target.HasScript and target:HasScript(script) then
    target:HookScript(script, callback)
  end
end

local function inPetBattle() return C_PetBattles and C_PetBattles.IsInBattle and C_PetBattles.IsInBattle() end

local function getTooltipName(tooltip)
  return tooltip:GetName()
end

-- absent before the secret-value API existed, bound once rather than per call.
-- Only a table can be a secret table, and this runs once per line scanned.
local isSecret = issecretvalue and issecrettable and function(value)
  return issecretvalue(value) or (type(value) == "table" and issecrettable(value))
end or function() return false end

-- positional API returns vary by version, so drop non-ids here, not at each site
local function isStringOrNumber(value)
  return type(value) == "string" or type(value) == "number"
end

local function isValidId(id)
  if type(id) == "table" then return #id > 0 end
  return isStringOrNumber(id) and id ~= ""
end

local function cellText(name, side, index)
  local frame = _G[name .. "Text" .. side .. index]
  local text = frame and frame:GetText()
  -- a secret cell is unreadable rather than fatal
  if isSecret(text) then return nil end
  return text, frame
end

-- Joins later ids onto the line this kind already has. The left cell must match
-- exactly, so no plural or foreign label counts as ours. Returns whether one existed.
local function extendLine(tooltip, name, label, id)
  local plural = label .. "s"
  for index = tooltip:NumLines(), 1, -1 do
    local text, left = cellText(name, "Left", index)
    if text == label or text == plural then
      local joined, right = cellText(name, "Right", index)
      if not right then return true end

      local values = {} -- a foreign left-only line leaves its right cell unwritten
      for value in string.gmatch(joined or "", "[^,]+") do values[#values + 1] = value end

      local count = #values
      if type(id) == "table" then
        for _, value in ipairs(id) do addUnique(values, tostring(value)) end
      else
        addUnique(values, tostring(id)) -- wrapping a scalar would allocate per merge
      end
      if #values > count then
        left:SetText(#values > 1 and plural or label)
        right:SetText(table.concat(values, ","))
        tooltip:Show()
      end
      return true
    end
  end
  return false
end

local function isEnabled(kind)
  return db.enabled and db[configKey(kind)]
end

-- one policy for every writer, so the pet battle one cannot drift from this
local function shouldAdd(id, kind)
  return not isSecret(id) and isValidId(id) and isEnabled(kind)
end

local function addLine(tooltip, id, kind)
  if not shouldAdd(id, kind) then return end

  -- abort when the tooltip has no name, or when :GetName throws
  local ok, name = pcall(getTooltipName, tooltip)
  if not ok or not name then return end

  local multiple = type(id) == "table"
  local label = kinds[kind]

  -- the rendered lines are the only per-tooltip state that cannot go stale
  if extendLine(tooltip, name, label, id) then return end

  local left = label .. (multiple and "s" or "")
  local right = multiple and table.concat(id, ",") or id
  tooltip:AddDoubleLine(left, right, nil, nil, nil, white.r, white.g, white.b)
  tooltip:Show()
end

-- id can be a table of ids, like a transmog's several sources
local function add(tooltip, id, kind)
  if type(id) == "table" and #id == 1 then id = id[1] end
  addLine(tooltip, id, kind)
  if not isStringOrNumber(id) then return end

  if kind == "spell" then
    local iconId = GetSpellTexture and GetSpellTexture(id)
    if iconId then add(tooltip, iconId, "icon") end
  elseif kind == "item" then
    local iconId = GetItemIconByID and GetItemIconByID(id)
    if iconId then add(tooltip, iconId, "icon") end

    local spellId = GetItemSpell and select(2, GetItemSpell(id))
    if spellId then add(tooltip, spellId, "spell") end
  end
end

-- only the creature form carries an npc id (its sixth part: Creature-0-server-map-copy-npc-spawn), a Player or
-- BattlePet guid holds something else. The other parts are not read: the game hides the server, realm and spawn
-- in them (WoW 12.1.7, WoW Forever 1.60.1 hotfix), the npc id stays
local function npcIdFromGUID(guid)
  if type(guid) ~= "string" or (issecretvalue and issecretvalue(guid)) then return nil end
  local kind, _, _, _, _, id, spawn = strsplit("-", guid)
  if not spawn or not kind:find("^%a+$") or kind == "Player" or kind == "BattlePet" then return nil end
  return tonumber(id)
end

-- during a battle the unit is the pet, whose npc id belongs on no tooltip
local function addNpc(tooltip, guid, fallbackId)
  if inPetBattle() then return end
  add(tooltip, npcIdFromGUID(guid or "") or fallbackId, "unit")
end

local function addItemInfo(tooltip, link)
  local itemString = link and string.match(link, "item:([%-?%d:]+)")
  if not itemString then return false end

  local itemSplit = {}
  -- never matches empty, so negative and blank fields keep position on Lua 5.1
  for value in string.gmatch(itemString .. ":", "([^:]*):") do
    itemSplit[#itemSplit + 1] = value
  end

  local itemId = string.match(link, "item:(%d*)")
  if not itemId or itemId == "" or itemId == "0" then return false end
  add(tooltip, itemId, "item")

  local enchantId = tonumber(itemSplit[2])
  if enchantId and enchantId ~= 0 then add(tooltip, itemSplit[2], "enchant") end

  -- both kinds are checked here as well as in addLine, so a disabled one costs
  -- neither a table per tooltip nor four gem queries
  if isEnabled("bonus") then
    local bonuses = {}
    -- a crafted link can claim more bonus ids than it carries, and the count is the bound
    for index = 1, math.min(tonumber(itemSplit[13]) or 0, #itemSplit - 13) do
      bonuses[#bonuses + 1] = itemSplit[13 + index]
    end
    add(tooltip, bonuses, "bonus")
  end

  if GetItemGem and isEnabled("gem") then
    local gems = {}
    for socket = 1, 4 do
      local gemLink = select(2, GetItemGem(link, socket))
      addUnique(gems, gemLink and string.match(gemLink, "item:(%d+):"))
    end
    add(tooltip, gems, "gem")
  end

  if GetItemInfo then
    local expansionId, setId = select(15, GetItemInfo(itemId))
    if expansionId and expansionId ~= 254 then -- always 254 on classic, therefor uninteresting
      add(tooltip, expansionId, "expansion")
    end
    if setId then add(tooltip, setId, "set") end
  end

  return true
end

-- Tooltip data
--
-- On retail every GameTooltip:SetX is generated by TooltipDataHandlerMixin and routes
-- through ProcessInfo, which fires this post call, so one hook covers every kind.
-- Only retail mixes that in, see the classic section below.

-- absent on classic era, where TooltipDataHandler.lua is ExcludeLoadGameType vanilla
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall then
  TooltipDataProcessor.AddTooltipPostCall(TooltipDataProcessor.AllTypes, function(tooltip, data)
    if not data or not data.type then return end
    if isSecret(data.type) or isSecret(data.guid) then return end -- indexing with a secret errors
    local kind = kindsByID[tonumber(data.type)]
    if not kind then return end

    if kind == "unit" then
      addNpc(tooltip, data.guid, data.id)
    elseif kind == "item" then
      -- the link carries ids data.id lacks, and the guid resolves the actual
      -- item instance, so it wins, as in TooltipUtil.GetDisplayedItem
      local link = (data.guid and GetItemLinkByGUID and GetItemLinkByGUID(data.guid)) or data.hyperlink
      if not link and tooltip.GetItem then link = select(2, tooltip:GetItem()) end
      if not addItemInfo(tooltip, link) then add(tooltip, data.id, kind) end
    else
      add(tooltip, data.id, kind)
    end
  end)
end

-- Buffs and debuffs, on every client
--
-- An aura is its own tooltip type, so no OnTooltipSet script covers it on the classic clients, and the
-- player buff bar uses the instance-ID setters. (Clara: on every client, not the classic ones only: WoW
-- Forever's tooltips have ProcessInfo, but its aura tooltip data carries no spell id, so the post call
-- above shows none. Where it does, this one joins the same line: one SpellID, no second one.)
if C_UnitAuras then
  local byInstance = C_UnitAuras.GetAuraDataByAuraInstanceID
  for method, getAura in pairs({SetUnitAura = C_UnitAuras.GetAuraDataByIndex,
    SetUnitBuff = C_UnitAuras.GetBuffDataByIndex, SetUnitDebuff = C_UnitAuras.GetDebuffDataByIndex,
    SetUnitAuraByAuraInstanceID = byInstance, SetUnitBuffByAuraInstanceID = byInstance,
    SetUnitDebuffByAuraInstanceID = byInstance}) do
    if getAura then
      hook(GameTooltip, method, function(tooltip, unit, key, filter)
        if isSecret(unit) or isSecret(key) then return end
        -- (a unit the game keeps from addons, or its auras restricted: none)
        local ok, aura = pcall(getAura, unit, key, filter)
        if not ok or type(aura) ~= "table" or isSecret(aura) then return end
        add(tooltip, aura.spellId, "spell")
      end)
    end
  end
end

-- Classic and anniversary
--
-- Both ship TooltipDataHandler.lua but mix TooltipDataHandlerMixin into no tooltip,
-- so the post call above never fires here. Only that mixin defines ProcessInfo, so
-- its absence is the test. Registering these on retail too would parse every link twice.

if GameTooltip and not GameTooltip.ProcessInfo then

hookScript(GameTooltip, "OnTooltipSetItem", function(tooltip)
  addItemInfo(tooltip, select(2, tooltip:GetItem()))
end)

hookScript(GameTooltip, "OnTooltipSetSpell", function(tooltip)
  add(tooltip, select(2, tooltip:GetSpell()), "spell")
end)

hookScript(GameTooltip, "OnTooltipSetUnit", function(tooltip)
  local unit = select(2, tooltip:GetUnit())
  if unit and UnitGUID then addNpc(tooltip, UnitGUID(unit)) end
end)

local function onSetHyperlink(tooltip, link)
  local kind, id = string.match(link, "^(%a+):(%d+)")
  if kind == "enchant" or kind == "trade" then kind = "spell" end
  if kind and kinds[kind] then add(tooltip, id, kind) end
end
hook(GameTooltip, "SetHyperlink", onSetHyperlink)
hook(ItemRefTooltip, "SetHyperlink", onSetHyperlink)

if GetActionInfo then
  hook(GameTooltip, "SetAction", function(tooltip, slot)
    local kind, id = GetActionInfo(slot)
    if kinds[kind] then add(tooltip, id, kind) end -- the other action types carry no id we label
  end)
end

if C_CurrencyInfo and C_CurrencyInfo.GetCurrencyListLink then
  hook(GameTooltip, "SetCurrencyToken", function(tooltip, index)
    local link = C_CurrencyInfo.GetCurrencyListLink(index)
    add(tooltip, link and tonumber(link:match("currency:(%d+)")), "currency")
  end)
end

-- SetCurrencyToken only covers the token frame, and no script fires for a currency
hook(GameTooltip, "SetCurrencyByID", function(tooltip, id)
  add(tooltip, id, "currency")
end)

end

-- the recipe tooltip carries Item data, so the spell is only available here
hook(GameTooltip, "SetRecipeResultItem", function(tooltip, id)
  add(tooltip, id, "spell")
end)

-- no TooltipDataType covers artifact power, so the setter is the only source
hook(GameTooltip, "SetArtifactPowerByID", function(tooltip, id)
  add(tooltip, id, "artifactpower")
end)

-- Ids that tooltip data does not carry

-- SetTalent is the classic path. Retail only reaches SetPvpTalent, its class
-- talents being traits, covered by the TalentDisplayMixin hook below.
local function onSetTalent(tooltip, id)
  add(tooltip, id, "talent")
end
hook(GameTooltip, "SetTalent", onSetTalent)
hook(GameTooltip, "SetPvpTalent", onSetTalent)

if C_PetJournal and C_PetJournal.GetPetInfoByPetID then
  local function addPetInfo(speciesId)
    if not speciesId then return end
    add(GameTooltip, speciesId, "species")
    if C_PetJournal.GetPetInfoBySpeciesID then
      add(GameTooltip, select(4, C_PetJournal.GetPetInfoBySpeciesID(speciesId)), "unit")
    end
  end

  hook(GameTooltip, "SetCompanionPet", function(_tooltip, petId)
    addPetInfo(C_PetJournal.GetPetInfoByPetID(petId))
  end)
end

if TalentDisplayMixin then
  hook(TalentDisplayMixin, "SetTooltipInternal", function(button)
    if not button then return end
    add(GameTooltip, button.entryID, "traitentry")
    add(GameTooltip, button.definitionID, "traitdef")
    local nodeInfo = button.GetNodeInfo and button:GetNodeInfo()
    add(GameTooltip, nodeInfo and nodeInfo.ID, "traitnode")
  end)
end

hook(_G, "TaskPOI_OnEnter", function(button)
  if button and button.questID then add(GameTooltip, button.questID, "quest") end
end)

if C_QuestLog and C_QuestLog.GetQuestIDForLogIndex then -- retail only
  hook(_G, "QuestMapLogTitleButton_OnEnter", function(button)
    add(GameTooltip, C_QuestLog.GetQuestIDForLogIndex(button.questLogIndex), "quest")
  end)
end

-- A pin with nothing to show gets no tooltip, and hooksecurefunc cannot see that
-- early return, so ownership is the only signal. It also picks the frame, since
-- classic vignettes fill WorldMapTooltip.
local function pinTooltip(pin)
  if not pin then return end
  for _, tooltip in ipairs({GameTooltip, WorldMapTooltip}) do -- ipairs stops at the nil
    if tooltip:IsShown() and tooltip:IsOwned(pin) then return tooltip end
  end
end

hook(AreaPOIPinMixin, "TryShowTooltip", function(pin)
  local tooltip = pinTooltip(pin)
  if tooltip then
    add(tooltip, pin.areaPoiID or pin.poiInfo and pin.poiInfo.areaPoiID, "areapoi") -- retail nests it, classic puts it on the pin
  end
end)

hook(VignettePinMixin, "OnMouseEnter", function(pin)
  local tooltip = pinTooltip(pin)
  if tooltip and pin.vignetteInfo then add(tooltip, pin.vignetteInfo.vignetteID, "vignette") end
end)

-- in Blizzard_FrameXMLUtil, which always loads, and the dressing room and transmog
-- NPC reach it without Blizzard_Collections
hook(CollectionWardrobeUtil, "SetAppearanceTooltip", function(_tooltip, appearanceData)
  local sources = appearanceData and appearanceData.sources
  if not sources then return end

  local visualIDs, sourceIDs, itemIDs = {}, {}, {}
  for _, source in ipairs(sources) do
    addUnique(visualIDs, source.visualID)
    addUnique(sourceIDs, source.sourceID)
    addUnique(itemIDs, source.itemID)
  end

  add(GameTooltip, visualIDs, "visual")
  add(GameTooltip, sourceIDs, "source")
  add(GameTooltip, itemIDs, "item")
end)

-- these two own the tooltip rather than appending, so with nothing to add they
-- must not touch it, or they leave an empty box
local function achievementOnEnter(button)
  if not isEnabled("achievement") then return end
  GameTooltip:SetOwner(button, "ANCHOR_NONE")
  GameTooltip:SetPoint("TOPLEFT", button, "TOPRIGHT", 0, 0)
  add(GameTooltip, button.id, "achievement")
  GameTooltip:Show()
end

-- Blizzard pools frames per criteria kind, so a pool index equals the criteria
-- index only while an achievement mixes no kinds
local function criteriaIndex(achievementId, kind, poolIndex)
  if not GetAchievementNumCriteria or not GetAchievementCriteriaInfo then return end
  for index = 1, GetAchievementNumCriteria(achievementId) do
    local _, criteriaType, _, _, _, _, flags, assetId = GetAchievementCriteriaInfo(achievementId, index)
    local frameKind = criteriaType == CRITERIA_TYPE_ACHIEVEMENT and assetId and "metas"
      or bit.band(flags or 0, EVALUATION_TREE_FLAG_PROGRESS_BAR or 0) ~= 0 and "progressBars"
      or "criterias"
    if frameKind == kind then
      poolIndex = poolIndex - 1
      if poolIndex == 0 then return index end
    end
  end
end

local function criteriaOnEnter(frame)
  if not isEnabled("achievement") and not isEnabled("criteria") then return end
  local button = frame:GetParent()
  while button and not button.id do button = button:GetParent() end
  if not button then return end
  local index = criteriaIndex(button.id, frame.idTipKind, frame.idTipIndex)
  if not index then return end -- released pool frames keep an index the achievement no longer has
  local criteriaId = select(10, GetAchievementCriteriaInfo(button.id, index))
  if not criteriaId then return end
  if not GameTooltip:IsVisible() then GameTooltip:SetOwner(button:GetParent(), "ANCHOR_NONE") end
  GameTooltip:SetPoint("TOPLEFT", button, "TOPRIGHT", 0, 0)
  add(GameTooltip, button.id, "achievement")
  add(GameTooltip, criteriaId, "criteria")
  GameTooltip:Show()
end

local function hookCriteria(frame, kind, index)
  if not frame then return end
  -- retail 11.2.0 moved the tooltip to the criterion's Name font string, which
  -- takes the mouse from the row. Classic has no such key.
  for _, target in ipairs({frame, frame.Name}) do
    -- stamped with the addon prefix, since these are Blizzard's frames
    target.idTipIndex = index -- pooled frames get reused with a different index
    target.idTipKind = kind
    if not target.idTipHooked then
      -- classic criteria rows ship mouse-disabled, so OnEnter could never fire.
      -- Motion only, leaving clicks to fall through to the achievement button.
      if target.SetMouseMotionEnabled then target:SetMouseMotionEnabled(true) end
      hookScript(target, "OnEnter", criteriaOnEnter)
      hookScript(target, "OnLeave", GameTooltip_Hide)
      target.idTipHooked = true
    end
  end
end

if C_PetBattles then
  -- PetBattlePrimaryAbilityTooltip is a bare Frame with no lines or cells, so
  -- addLine cannot reach it and this appends to a font string instead
  local function addPetBattleAbility(id)
    if not shouldAdd(id, "ability") then return end
    local description = PetBattlePrimaryAbilityTooltip and PetBattlePrimaryAbilityTooltip.Description
    if not description then return end
    description:SetText((description:GetText() or "") .. "\r\r" .. kinds.ability .. "|cffffffff " .. id .. "|r")
  end

  -- retail dropped the LE_ constant in favour of the enum
  local ally = Enum and Enum.BattlePetOwner and Enum.BattlePetOwner.Ally or LE_BATTLE_PET_ALLY

  if C_PetBattles.GetAbilityInfo and C_PetBattles.GetActivePet then
    hook(_G, "PetBattleAbilityButton_OnEnter", function(button)
      if button:GetEffectiveAlpha() > 0 then
        addPetBattleAbility(C_PetBattles.GetAbilityInfo(ally, C_PetBattles.GetActivePet(ally), button:GetID()))
      end
    end)
  end

  if C_PetBattles.GetAuraInfo then
    hook(_G, "PetBattleAura_OnEnter", function(frame)
      local parent = frame:GetParent()
      addPetBattleAbility(C_PetBattles.GetAuraInfo(parent.petOwner, parent.petIndex, frame.auraIndex))
    end)
  end
end

---------------------------------------------------------------------------
-- Its page in the game's options, under its theme's page of Clara Combo Points (idTip's own: on/off, then a box per
-- kind in its four groups), its main boxes on its theme's page, /idtip
---------------------------------------------------------------------------
local function Get(key) return db[key] == true end
local function Set(key, on) db[key] = on and true or false end

local function RegisterSettings()
  if not (ns:QolCategory("idtip") and Settings and Settings.RegisterVerticalLayoutSubcategory
    and Settings.RegisterProxySetting and Settings.CreateCheckbox) then return end
  local ok, category = pcall(function()
    local category, layout = Settings.RegisterVerticalLayoutSubcategory(ns:QolCategory("idtip"), "idTip")
    local boolean = Settings.VarType and Settings.VarType.Boolean or "boolean"
    local function addCheckbox(key, label, default)
      local setting = Settings.RegisterProxySetting(category, "ClaraIdTip_" .. key, boolean, label, default,
        function() return Get(key) end, function(v) Set(key, v); ns:RefreshQol() end)
      Settings.CreateCheckbox(category, setting)
    end
    local function addHeader(name)
      if layout and layout.AddInitializer and CreateSettingsListSectionHeaderInitializer then
        layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(name))
      end
    end
    addCheckbox("enabled", L.IDT_ENABLED, true)
    for _, section in ipairs(kindSections) do
      addHeader(L[section.name])
      for _, kind in ipairs(section) do
        addCheckbox(configKey(kind), kinds[kind], not defaultDisabledKinds[kind])
      end
    end
    return category
  end)
  if ok and category then ns.idTipCategory = category end
end
RegisterSettings()

ns:SetQolSwitches("idtip", {
  { label = "IDT_SW_ON", get = function() return Get("enabled") end, set = function(on) Set("enabled", on) end },
  { label = "IDT_SW_SPELL", get = function() return Get("spellEnabled") end, set = function(on) Set("spellEnabled", on) end },
  { label = "IDT_SW_ITEM", get = function() return Get("itemEnabled") end, set = function(on) Set("itemEnabled", on) end },
  { label = "IDT_SW_UNIT", get = function() return Get("unitEnabled") end, set = function(on) Set("unitEnabled", on) end },
  { label = "IDT_SW_QUEST", get = function() return Get("questEnabled") end, set = function(on) Set("questEnabled", on) end },
})

SLASH_CLARAIDTIP1 = "/idtip"
SlashCmdList.CLARAIDTIP = function() ns:OpenSettingsTo(ns.idTipCategory) end

-- The achievements and the garrison's windows, as they load (or now, if they already have)

local function onAchievementUI()
  if AchievementTemplateMixin then
    -- retail
    hook(AchievementTemplateMixin, "OnEnter", achievementOnEnter)
    hook(AchievementTemplateMixin, "OnLeave", GameTooltip_Hide)

    -- miniAchievements are earlier links in a chain, not criteria, and carry no id
    local objectives = AchievementTemplateMixin.GetObjectiveFrame and AchievementTemplateMixin:GetObjectiveFrame()
    for method, kind in pairs({GetCriteria = "criterias", GetMeta = "metas", GetProgressBar = "progressBars"}) do
      hook(objectives, method, function(self, index)
        if self and self[kind] then hookCriteria(self[kind][index], kind, index) end
      end)
    end
  elseif AchievementFrameAchievementsContainer and AchievementFrameAchievementsContainer.buttons then
    -- classic and anniversary
    for _, button in ipairs(AchievementFrameAchievementsContainer.buttons) do
      hookScript(button, "OnEnter", achievementOnEnter)
      hookScript(button, "OnLeave", GameTooltip_Hide)
    end

    hook(_G, "AchievementButton_GetCriteria", function(index)
      hookCriteria(_G["AchievementFrameCriteria" .. index], "criterias", index)
    end)
  end
end

local function onGarrisonUI()
  -- ability id
  hook(_G, "AddAutoCombatSpellToTooltip", function (tooltip, info)
    if info and info.autoCombatSpellID then
      add(tooltip, info.autoCombatSpellID, "ability")
    end
  end)
end

local onLoad = { Blizzard_AchievementUI = onAchievementUI, Blizzard_GarrisonUI = onGarrisonUI }
local IsLoaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
local waiting
for name, fn in pairs(onLoad) do
  if EventUtil and EventUtil.ContinueOnAddOnLoaded then
    EventUtil.ContinueOnAddOnLoaded(name, fn) -- (the game's own frame waits)
  elseif IsLoaded and IsLoaded(name) then
    fn()
  else
    waiting = waiting or {}
    waiting[name] = fn
  end
end
if waiting then
  local events = CreateFrame("Frame")
  events:RegisterEvent("ADDON_LOADED")
  events:SetScript("OnEvent", function(self, _, name)
    local fn = waiting[name]
    if not fn then return end
    waiting[name] = nil
    fn()
    if next(waiting) == nil then self:UnregisterEvent("ADDON_LOADED") end
  end)
end
