local C_Timer = ClaraTimerProxy or C_Timer; local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - the pet's experience bar once the player's is gone. At the level cap (the game hides the
-- player's experience bar) with a pet that still earns experience (a hunter's below its own cap), the same bar as the
-- player's (the game's experience bar look: its fill, its background, its size and place, its text shown as the game's
-- "xpBarText" option says) shows the pet's experience instead, its text the pet's only ("Pet XP: 20/52450 (0%)").
-- Clara's own bar, made of the player's experience bar's own pictures (UI-HUD-ExperienceBar-Background, -Fill-Experience:
-- StatusTrackingBarTemplate's, ExpBar.lua's) and its text's font (TextStatusBarText); the game's bars and their manager
-- never touched (laid over where the player's was). (Made first from the game's unused pet bar template: it did not
-- show in the game.) Where the game's bars are: the bottom one when it shows
-- nothing, else the one above when it shows nothing, else just above them. A box on Clara's page (on by default).
local ADDON, ns = ...
local L = ns.L

local issecret = issecretvalue or function() return false end
local function Number(v) return type(v) == "number" and not issecret(v) end

function ns:PetXPBar() return not (self.sv and self.sv.petXPBar == false) end

local bar, why = nil, "nothing yet"

local function PlayerBarGone()
  if GameRulesUtil and GameRulesUtil.CanShowExperienceBar then
    local ok, can = pcall(GameRulesUtil.CanShowExperienceBar)
    if ok and not issecret(can) then return not can end
  end
  local cap = GetMaxPlayerLevel and GetMaxPlayerLevel() or MAX_PLAYER_LEVEL
  local level = UnitLevel("player")
  return Number(level) and Number(cap) and level >= cap
end

local function PetXP()
  if not GetPetExperience or not UnitExists("pet") then return nil end
  local ok, cur, max = pcall(GetPetExperience)
  if not ok or not (Number(cur) and Number(max)) or max <= 0 then return nil end
  return cur, max
end

local function Free(container)
  if type(container) ~= "table" then return false end
  local i = rawget(container, "shownBarIndex")
  local none = StatusTrackingBarInfo and StatusTrackingBarInfo.BarsEnum and StatusTrackingBarInfo.BarsEnum.None or -1
  return i == nil or i == none
end

local function Place()
  local main, second = _G.MainStatusTrackingBarContainer, _G.SecondaryStatusTrackingBarContainer
  if type(main) ~= "table" then return false end
  local where, above = main, false
  if not Free(main) then
    if type(second) == "table" and Free(second) and second:GetRect() then where = second else above = true end
  end
  local adjust = STATUS_BAR_SIZE_ADJUSTMENT or 3
  local w, h = where:GetWidth(), where:GetHeight()
  if not (Number(w) and Number(h)) or w <= adjust then return false end
  bar:ClearAllPoints()
  if above then
    bar:SetPoint("BOTTOMLEFT", main, "TOPLEFT", 1, adjust - 1)
  else
    bar:SetPoint("BOTTOMLEFT", where, "BOTTOMLEFT", 1, adjust - 1)
  end
  bar:SetSize(w - adjust, h - adjust)
  if bar.StatusBar then bar.StatusBar:SetSize(w - adjust, h - adjust) end
  return true
end

-- Its text: shown as the game shows the player's (its "xpBarText" option, or the mouse over it)
local hovered = false
local function TextShown() return hovered or (GetCVarBool and GetCVarBool("xpBarText")) or false end

local function Fill()
  local cur, max = PetXP()
  if not cur then return end
  bar.StatusBar:SetMinMaxValues(0, max)
  bar.StatusBar:SetValue(cur)
  local p = math.floor(cur / max * 100 + 0.5)
  if p >= 100 and cur < max then p = 99 end
  bar.Text:SetText(L.PET_XP_BAR:format(cur, max, p))
  bar.Text:SetShown(TextShown())
end

local function Make()
  if bar then return bar end
  bar = CreateFrame("Frame", "ClaraPetExpBar", UIParent)
  bar:SetFrameStrata("MEDIUM")
  bar:EnableMouse(true)
  local bg = bar:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  if not pcall(bg.SetAtlas, bg, "UI-HUD-ExperienceBar-Background") then bg:SetColorTexture(0, 0, 0, 0.5) end
  bar.Background = bg
  local sb = CreateFrame("StatusBar", nil, bar)
  sb:SetAllPoints()
  sb:SetStatusBarTexture("Interface\TargetingFrame\UI-StatusBar")
  local fill = sb:GetStatusBarTexture()
  if not (fill and pcall(fill.SetAtlas, fill, "UI-HUD-ExperienceBar-Fill-Experience")) then sb:SetStatusBarColor(0.58, 0, 0.55) end
  bar.StatusBar = sb
  local text = sb:CreateFontString(nil, "OVERLAY", "TextStatusBarText")
  text:SetPoint("CENTER", bar, "CENTER", 0, 1)
  bar.Text = text
  bar:SetScript("OnEnter", function() hovered = true Fill() end)
  bar:SetScript("OnLeave", function() hovered = false Fill() end)
  bar:Hide()
  return bar
end

local function Update()
  if not ns:PetXPBar() then if bar then bar:Hide() end why = "the box unticked" return end
  if not PlayerBarGone() then if bar then bar:Hide() end why = "the player's own bar shown" return end
  if not PetXP() then if bar then bar:Hide() end why = "no pet earning experience" return end
  if not Make() then return end
  if not Place() then bar:Hide() why = "the game's bars not placed yet" return end
  bar:Show()
  Fill()
  local _, rel = bar:GetPoint(1)
  why = ("shown: the pet's experience over %s, %dx%d"):format(rel and rel.GetName and rel:GetName() or "?",
    bar:GetWidth() + .5, bar:GetHeight() + .5)
end
ns.PetXPBarUpdate = Update -- (for the tests)
ns.PetXPBarFrame = function() return bar end

function ns:SetPetXPBar(on)
  if not self.sv then return end
  if on then self.sv.petXPBar = nil else self.sv.petXPBar = false end
  Update()
end

local events = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_LEVEL_UP", "UNIT_PET", "UNIT_PET_EXPERIENCE",
  "PET_BAR_UPDATE", "UPDATE_FACTION", "CVAR_UPDATE" }) do pcall(events.RegisterEvent, events, e) end
events:SetScript("OnEvent", function(_, event, unit)
  if event == "UNIT_PET" and unit ~= "player" then return end
  if event == "PLAYER_LOGIN" and StatusTrackingBarManager and StatusTrackingBarManager.UpdateBarsShown then
    hooksecurefunc(StatusTrackingBarManager, "UpdateBarsShown", function() C_Timer.After(0, Update) end)
  end
  -- (the level up: the game hides its bar a moment later)
  if event == "PLAYER_LEVEL_UP" then C_Timer.After(1, Update) end
  Update()
end)

function ns:PetXPBarReport()
  local cur, max = PetXP()
  return ("pet experience bar: box %s, the player's bar gone %s, the pet's %s, %s"):format(tostring(self:PetXPBar()),
    tostring(PlayerBarGone()), cur and ("%d/%d"):format(cur, max) or "none", why)
end
