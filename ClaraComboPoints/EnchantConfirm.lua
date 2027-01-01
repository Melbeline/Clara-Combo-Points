local C_Timer = ClaraTimerProxy or C_Timer; local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - an enchant put on in one click: a box beside the professions window's Enchant button (shown
-- for an enchant), unticked by default, the account's. Ticked, the game's "Do you want to replace X with Y?" is
-- answered Yes for the player as it opens: the enchant the player chose put on over the one there, by the game's own
-- call (the one its Yes button makes), its window taken away. For an enchant put on an item from the professions
-- window, from the bags, or in the trade window (each one the player's own Enchant). Answered, the enchant is cast
-- within a moment (the game's cast starts, ends or fails): when nothing is cast, the game took no notice of Clara's
-- answer (an armor kit from the bags left on the item it was used on, the question gone): the game's window is shown
-- again for the player to answer, and for the rest of the session that question is left to the player. Its state in
-- /cl souris (the "enchant replace" line).
-- A poison (rogues, Poisons.lua): the same box on a Poisons recipe, a setting of its own, ticked by default: a poison put
-- on a weapon over the poison or the enhancement on it is answered Yes too (the game's "replace" question for it).

local ADDON, ns = ...
local L = ns.L

-- The game's window for each, and its Yes
local YES = {
  REPLACE_TRADESKILL_ENCHANT = "ReplaceTradeskillEnchant",
  REPLACE_ENCHANT = "ReplaceEnchant",
  TRADE_REPLACE_ENCHANT = "ReplaceTradeEnchant",
}

function ns:EnchantConfirm() return self.sv and self.sv.enchantConfirm == true or false end
function ns:SetEnchantConfirm(on)
  if not self.sv then return end
  self.sv.enchantConfirm = on and true or nil
  if ns.EnchantConfirmUpdate then ns.EnchantConfirmUpdate() end
end
function ns:PoisonConfirm() return not (self.sv and self.sv.poisonConfirm == false) end
function ns:SetPoisonConfirm(on)
  if not self.sv then return end
  if on then self.sv.poisonConfirm = nil else self.sv.poisonConfirm = false end
  if ns.EnchantConfirmUpdate then ns.EnchantConfirmUpdate() end
end
-- The question about a poison put on: the poisons' box; any other: the enchants'
local function Wanted(which, replacement)
  if which == "REPLACE_ENCHANT" and ns.IsPoisonName and ns.IsPoisonName(replacement) then return ns:PoisonConfirm() end
  return ns:EnchantConfirm()
end

local WAIT = 1.5 -- (seconds for the enchant's cast to show once answered)
local CAST = { "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_CHANNEL_START" }
local left = {}       -- which -> true: Clara's answer not taken this session, the question left to the player
local watching        -- the question answered, its cast awaited: { which, existing, replacement }
local last = "nothing yet"

local function Hide(which)
  if StaticPopup_Hide then StaticPopup_Hide(which) end
end

local watcher = CreateFrame("Frame")
local function Taken()
  watching = nil
  watcher:UnregisterAllEvents()
end
-- Nothing cast: the game's window again, the player answers (and does from now on)
local function NotTaken(why)
  local w = watching
  if not w then return end
  Taken()
  w.again = true
  left[w.which] = true
  last = why .. ": the game's question shown again"
  if StaticPopup_Show then StaticPopup_Show(w.which, w.existing, w.replacement) end
end
watcher:SetScript("OnEvent", function(_, event, a1)
  if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
    if a1 == ADDON then NotTaken("Clara's answer refused by the game") end
    return
  end
  if watching then
    last = "answered Yes for you (" .. watching.which .. "), the enchant cast"
    Taken()
  end
end)

local function Answer(which, existing, replacement)
  local name = YES[which]
  if not (name and Wanted(which, replacement)) then return end
  if left[which] then
    last = "left to you: Clara's answer was not taken earlier this session"
    return
  end
  local fn = (C_Item and C_Item[name]) or _G[name]
  if type(fn) ~= "function" then return end
  local w = { which = which, existing = existing, replacement = replacement }
  watching = w
  for _, e in ipairs(CAST) do pcall(watcher.RegisterUnitEvent, watcher, e, "player") end
  pcall(watcher.RegisterEvent, watcher, "ADDON_ACTION_BLOCKED")
  pcall(watcher.RegisterEvent, watcher, "ADDON_ACTION_FORBIDDEN")
  if not pcall(fn) then -- (the game's window left: the player answers)
    Taken()
    last = "the game refused Clara's answer: left to you"
    return
  end
  if watching ~= w then return end -- (refused at once: shown again)
  Hide(which)
  -- (the game's window opened after this, the same moment: taken away too)
  if C_Timer and C_Timer.After then
    C_Timer.After(0, function() if not w.again then Hide(which) end end)
    C_Timer.After(WAIT, function() if watching == w then NotTaken("nothing cast after Clara's answer") end end)
  end
end
ns.EnchantConfirmAnswer = Answer -- (for its test)

local events = CreateFrame("Frame")
for which in pairs(YES) do pcall(events.RegisterEvent, events, which) end
events:SetScript("OnEvent", function(_, event, existing, replacement) Answer(event, existing, replacement) end)

function ns:EnchantConfirmReport()
  local off = {}
  for which in pairs(left) do off[#off + 1] = which end
  table.sort(off)
  return ("enchant replace: auto-confirm box %s (poisons: %s), left to you this session: %s, last: %s"):format(
    ns:EnchantConfirm() and "ticked" or "unticked", ns:PoisonConfirm() and "ticked" or "unticked",
    #off > 0 and table.concat(off, ", ") or "none", last)
end

---------------------------------------------------------------------------
-- The box, left of the Enchant button (left of Enchant All when the game shows it), its name left of it
---------------------------------------------------------------------------
local box

local function IsEnchant(page)
  local form = page.SchematicForm
  local ok, yes = pcall(function()
    local t = form and form.GetTransaction and form:GetTransaction()
    return t and Enum and Enum.TradeskillRecipeType and t:IsRecipeType(Enum.TradeskillRecipeType.Enchant)
  end)
  if ok and yes ~= nil then return yes and true or false end
  local text = page.CreateButton and page.CreateButton:GetText()
  return CREATE_PROFESSION_ENCHANT ~= nil and text == CREATE_PROFESSION_ENCHANT
end

-- A Poisons recipe (rogues): the box is the poisons' then
local function IsPoison(page)
  if not (ns.PoisonHandButtons and ns.PoisonHandButtons[16]) then return false end
  return ns.PoisonHandButtons[16].item ~= nil
end

local function Update()
  local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
  if not (box and page) then return end
  if ns.PoisonsUpdateHands then pcall(ns.PoisonsUpdateHands) end
  local all = page.CreateAllButton
  local left = (all and all:IsShown()) and all or page.CreateButton
  box.poison = IsPoison(page)
  box:ClearAllPoints()
  local form = page.SchematicForm
  if box.poison and form then
    -- a Poisons recipe: bottom left of the recipe, on the Track Recipe row (its name, then the box)
    local text = box.Text or box.text
    local w = text and text:GetStringWidth() or 60
    box:SetPoint("BOTTOMLEFT", form, "BOTTOMLEFT", 20 + w + 2, 8)
    box:SetFrameLevel(form:GetFrameLevel() + 20) -- (above the recipe's background, drawn over it otherwise)
  else
    box:SetPoint("RIGHT", left, "LEFT", -4, 0)
  end
  box:SetChecked(box.poison and ns:PoisonConfirm() or (not box.poison and ns:EnchantConfirm()))
  box:SetShown(page.CreateButton:IsShown() and (box.poison or IsEnchant(page)))
end
ns.EnchantConfirmUpdate = Update

local function Setup()
  local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
  if box or not (page and page.CreateButton) then return end
  box = CreateFrame("CheckButton", "ClaraEnchantConfirmBox", page, "UICheckButtonTemplate")
  box:SetSize(24, 24)
  local text = box.Text or box.text
  if text then
    text:ClearAllPoints()
    text:SetPoint("RIGHT", box, "LEFT", 0, 1)
    text:SetFontObject("GameFontNormalSmall")
    text:SetText(L.ENCHANT_CONFIRM)
  end
  box:SetHitRectInsets(text and -((text:GetStringWidth() or 60) + 2) or 0, 0, 0, 0)
  box:SetScript("OnClick", function(self)
    if PlaySound and SOUNDKIT then PlaySound(self:GetChecked() and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF) end
    if self.poison then ns:SetPoisonConfirm(self:GetChecked() and true or false)
    else ns:SetEnchantConfirm(self:GetChecked() and true or false) end
  end)
  box:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(L.ENCHANT_CONFIRM, 1, 1, 1)
    GameTooltip:AddLine(self.poison and L.POISON_CONFIRM_TIP or L.ENCHANT_CONFIRM_TIP, nil, nil, nil, true)
    GameTooltip:Show()
  end)
  box:SetScript("OnLeave", function() GameTooltip:Hide() end)
  box:Hide()
  if type(page.ValidateControls) == "function" then hooksecurefunc(page, "ValidateControls", Update) end
  page:HookScript("OnShow", Update)
  Update()
end
ns.EnchantConfirmSetup = Setup -- (for its test)
if EventUtil and EventUtil.ContinueOnAddOnLoaded then
  EventUtil.ContinueOnAddOnLoaded("Blizzard_Professions", Setup)
end
