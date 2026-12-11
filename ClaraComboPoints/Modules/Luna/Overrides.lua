local _, ClaraNS = ...
if not (type(ClaraNS) == "table" and ClaraNS.LunaRuns) then return end
local LUF = ClaraNS.LunaPrivate

local oUF = LUF.oUF

LUF.overrides = {}

local Spells = {
	friendly = {
		["PRIEST"] = 2050, -- Lesser Heal
		["DRUID"] = 5185, -- Healing Touch
		["PALADIN"] = 635, -- Holy Light
		["SHAMAN"] = 331, -- Healing Wave
		["WARLOCK"] = 5697, -- Unending Breath
		["MAGE"] = 1459, -- Arcane Intellect
	},
	hostile = {
		["DRUID"] = 5176,  -- Wrath
		["HUNTER"] = 1978, -- Serpent Sting
		["MAGE"] = 116, -- Frostbolt
		["PALADIN"] = 879, -- Exorcism
		["PRIEST"] = 585, -- Smite
		["ROGUE"] = 2094, -- Blind
		["SHAMAN"] = 403, -- Lightning Bolt
		["WARLOCK"] = 686, -- Shadow Bolt
		["WARRIOR"] = 100, -- Taunt
	},
}

local _, playerClass = UnitClass("player")
local friendlySpell = Spells.friendly[playerClass]
local hostileSpell = Spells.hostile[playerClass]

-- Clara: WoW Forever keeps C_Spell.IsSpellInRange (true, false or nil when it can't tell), and
-- CheckInteractDistance only out of combat. UnitInRange answers with a hidden value that can only
-- be drawn, so it is the last resort and is drawn as is.
local function SpellRange(spell, unit)
	if not spell or not (C_Spell and C_Spell.IsSpellInRange) then return nil end
	local ok, inRange = pcall(C_Spell.IsSpellInRange, spell, unit)
	if ok and inRange ~= nil and not issecretvalue(inRange) then
		return inRange
	end
	return nil
end

local function spellCheck(unit)
	if UnitCanAssist("player", unit) then
		return SpellRange(friendlySpell, unit)
	end
	local inRange = SpellRange(hostileSpell, unit)
	if inRange == nil and playerClass == "WARRIOR" then
		inRange = SpellRange(355, unit)
	end
	return inRange
end

local function Interact(unit, index)
	if InCombatLockdown() then return nil end
	local ok, near = pcall(CheckInteractDistance, unit, index)
	if ok and not issecretvalue(near) then return near end
	return nil
end

-- The distance Luna sorts a unit into (10, 30, 40 or 100 yards, 1000 when out of sight), or nil
-- when the game will not tell
local function measureDistance(unit)
	if Interact(unit, 3) then
		return 10
	elseif Interact(unit, 4) then
		return 30
	end
	local inRange = spellCheck(unit)
	if inRange then
		return 40
	elseif inRange == false then
		return UnitIsVisible(unit) and 100 or 1000
	end
	if not UnitIsVisible(unit) then
		return 1000
	end
	return nil
end
-- (the [range] text reads it too)
LUF.MeasureDistance = measureDistance

LUF.overrides["Range"] = {}
LUF.overrides["Range"].Update = function(self, event)
	if self.pauseRange then return end
	
	local element = self.Range
	local unit = self.unit

	--[[ Callback: BetterRange:PreUpdate()
	Called before the element has been updated.

	* self - the BetterRange element
	--]]
	if(element.PreUpdate) then
		element:PreUpdate()
	end

	local range
	local connected = UnitIsConnected(unit)
	if(connected) then
		range = measureDistance(unit)
		element.__owner.currRange = range
		if range then
			if(range > element.range) then
				self:SetAlpha(element.outsideAlpha)
			else
				self:SetAlpha(element.insideAlpha)
			end
		elseif UnitPlayerOrPetInParty(unit) or UnitPlayerOrPetInRaid(unit) then
			-- Clara: about 40 yards, hidden from addons but drawn by the game
			self:SetAlphaFromBoolean(UnitInRange(unit), element.insideAlpha, element.outsideAlpha)
		else
			self:SetAlpha(element.insideAlpha)
		end
	else
		self:SetAlpha(element.insideAlpha)
	end

	--[[ Callback: BetterRange:PostUpdate(object, inRange, checkedRange, isConnected)
	Called after the element has been updated.

	* self         - the BetterRange element
	* object       - the parent object
	* inRange      - indicates if the unit was within 40 yards of the player (boolean)
	* checkedRange - indicates if the range check was actually performed (boolean)
	* isConnected  - indicates if the unit is online (boolean)
	--]]
	if(element.PostUpdate) then
		return element:PostUpdate(self, range, connected)
	end
end

LUF.overrides["LeaderIcon"] = {}
LUF.overrides["LeaderIcon"].Update = function(self, event)
	local element = self.LeaderIndicator
	local unit = self.unit

	--[[ Callback: LeaderIndicator:PreUpdate()
	Called before the element has been updated.

	* self - the LeaderIndicator element
	--]]
	if(element.PreUpdate) then
		element:PreUpdate()
	end

	local isLeader = UnitLeadsAnyGroup(unit)
	if IsInInstance() then
		isLeader = UnitIsGroupLeader(unit)
	end

	local isAssistant = UnitInRaid(unit) and UnitIsGroupAssistant(unit) and not UnitIsGroupLeader(unit)

	if(isLeader) then
		element:Show()
		if(element:IsObjectType("Texture")) then
			element:SetTexture([[Interface\GroupFrame\UI-Group-LeaderIcon]])
		end
	elseif(isAssistant) then
		element:Show()
		if(element:IsObjectType("Texture")) then
			element:SetTexture([[Interface\GroupFrame\UI-Group-AssistantIcon]])
		end
	else
		element:Hide()
	end

	--[[ Callback: LeaderIndicator:PostUpdate(isLeader, isAssistant)
	Called after the element has been updated.

	* self     - the LeaderIndicator element
	* isLeader - indicates whether the element is shown (boolean)
	* isAssistant - indicates whether the element is shown (boolean)
	--]]
	if(element.PostUpdate) then
		return element:PostUpdate(isLeader, isAssistant)
	end
end

LUF.overrides["Health"] = {}
LUF.overrides["Health"].UpdateColor = function(self, event, unit)
	if(not unit or self.unit ~= unit) then return end
	local element = self.Health

	-- Clara: a class hidden by the game comes back as a hidden value; the smooth colour comes from
	-- the game's own curve and can be hidden too. Both are drawn as they are, never computed with.
	local r, g, b, t, color
	if(element.colorDisconnected and not UnitIsConnected(unit)) then
		t = self.colors.disconnected
	elseif(element.colorTapping and not UnitPlayerControlled(unit) and UnitIsTapDenied(unit)) then
		t = self.colors.tapped
	elseif(element.colorHappiness and unit == "pet" and C_PetInfo and C_PetInfo.GetPetHappiness and C_PetInfo.GetPetHappiness()) then
		t = self.colors.happiness[(C_PetInfo.GetPetHappiness())]
	elseif(element.colorClass and UnitIsPlayer(unit)) or
		(element.colorClassNPC and not UnitIsPlayer(unit)) or
		((element.colorClassPet or element.colorPetByUnitClass) and UnitPlayerControlled(unit) and not UnitIsPlayer(unit)) then
		local classUnit = unit
		if element.colorPetByUnitClass then classUnit = unit == 'pet' and 'player' or gsub(unit, 'pet', '') end
		local _, class = UnitClass(classUnit)
		if issecretvalue(class) then
			color = C_ClassColor.GetClassColor(class)
		else
			t = class and self.colors.class[class]
		end
	elseif(UnitReaction(unit, 'player') and (element.colorReaction == "both" or element.colorReaction == "player" and UnitIsPlayer(unit) or element.colorReaction == "npc" and not UnitIsPlayer(unit))) then
		t = self.colors.reaction[UnitReaction(unit, 'player')]
	elseif(element.colorSmooth and element.values and self.colors.health.GetCurve and self.colors.health:GetCurve()) then
		color = element.values:EvaluateCurrentHealthPercent(self.colors.health:GetCurve())
	elseif(element.colorHealth) then
		t = self.colors.health
	end

	if(t) then
		r, g, b = t[1], t[2], t[3]
	end

	local bg = element.bg
	if color then
		if element.colorInvert and UnitIsConnected(unit) then
			element:SetStatusBarColor(0, 0, 0, 1)
		else
			element:SetStatusBarColor(color:GetRGB())
		end
		if(bg) then
			bg:SetVertexColor(color:GetRGB())
		end
	elseif(b) then
		if element.colorInvert and UnitIsConnected(unit) then
			element:SetStatusBarColor(0, 0, 0, 1)
		else
			element:SetStatusBarColor(r, g, b)
		end
		if(bg) then
			local mu = bg.multiplier or 1
			bg:SetVertexColor(r * mu, g * mu, b * mu)
		end
	end

	if(element.PostUpdateColor) then
		element:PostUpdateColor(unit, r, g, b)
	end
end

LUF.overrides["CastBar"] = {}
LUF.overrides["CastBar"].PostCastStart = function(self, unit)
	-- Clara: the cast details can be hidden from addons; the bar itself knows what it shows
	if not self.channeling then
		local castColor = LUF.db.profile.colors.cast
		self:SetStatusBarColor(castColor.r, castColor.g, castColor.b)
	else
		local chanColor = LUF.db.profile.colors.channel
		self:SetStatusBarColor(chanColor.r, chanColor.g, chanColor.b)
	end
end

LUF.overrides["Totems"] = {}
LUF.overrides["Totems"].Update = function(self)
	local Totems = self.Totems
	local x, y = (self:GetWidth() - 3) / 4 , self:GetHeight()
	for i=1, 4 do
		Totems[i]:SetSize(x, y)
		Totems[i]:ClearAllPoints()
		Totems[i]:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", ((i - 1) * (x + 1)), 0)
	end
end

LUF.overrides["Totems"].PostUpdate = function(self, slot, haveTotem, name, start, duration, icon)
	local mod = self[1]:GetParent()
	mod:Show()
	for i=1,4 do
		if select(3,GetTotemInfo(i)) ~= 0 then
			break
		end
		if i == 4 and mod.autoHide then
			mod:Hide()
		end
	end
	LUF.PlaceModules(mod:GetParent())
end

LUF.overrides["AdditionalPower"] = {}
LUF.overrides["AdditionalPower"].PostUpdateVisibility = function(self, visible, isEnabled)
	LUF.PlaceModules(self:GetParent())
end

LUF.overrides["ComboPoints"] = {}
LUF.overrides["ComboPoints"].Update = function(self)
	local ComboPoints = self.ComboPoints
	local x, y = (self:GetWidth() - 4) / 5 , self:GetHeight()
	for i=1, 5 do
		ComboPoints[i]:SetSize(x, y)
		ComboPoints[i]:ClearAllPoints()
		if self.growth == "RIGHT" then
			ComboPoints[i]:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", ((i - 1) * (x + 1)), 0)
		else
			ComboPoints[i]:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", -((i - 1) * (x + 1)), 0)
		end
	end
end

LUF.overrides["ComboPoints"].PostUpdate = function(self, cur, max, hasMaxChanged, powerType)
	local mod = self[1]:GetParent()
	local cp = GetComboPoints("player", "target")
	mod.isDisabled = not self.isEnabled
	if issecretvalue(cp) then cp = self.lastShown end
	if (not cp or cp ==0) and mod.autoHide or mod.isDisabled then
		mod:Hide()
	else
		mod:Show()
	end
	LUF.PlaceModules(mod:GetParent())
end

LUF.overrides["Reckoning"] = {}
LUF.overrides["Reckoning"].Update = function(self)
	local Reckoning = self.Reckoning
	local x, y = (self:GetWidth() - 3) / 4 , self:GetHeight()
	for i=1, 4 do
		Reckoning[i]:SetSize(x, y)
		Reckoning[i]:ClearAllPoints()
		if self.growth == "RIGHT" then
			Reckoning[i]:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", ((i - 1) * (x + 1)), 0)
		else
			Reckoning[i]:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", -((i - 1) * (x + 1)), 0)
		end
	end
end

LUF.overrides["Reckoning"].PostUpdate = function(self, currentStacks)
	local mod = self[1]:GetParent()
	if (not currentStacks or currentStacks ==0) and mod.autoHide then
		mod:Hide()
	else
		mod:Show()
	end
	LUF.PlaceModules(mod:GetParent())
end

LUF.overrides["XPBar"] = {}
LUF.overrides["XPBar"].PostUpdate = function(self, minXP, maxXP, currentXP, minRep, maxRep, currentRep)
	local mod = self.xpBar:GetParent()
	if self.xpBar:IsShown() or self.repBar and self.repBar:IsShown() then
		mod:Show()
	else
		mod:Hide()
	end
	LUF.PlaceModules(mod:GetParent())
	mod:GetScript("OnSizeChanged")(mod)
end

-- Clara: a target's GUID can be hidden from addons, and a hidden target frame sees no event, so
-- the target sound follows the game's own target change event, on a frame of its own
local currentTarget = UnitExists("target")
LUF.overrides["Target"] = {}
LUF.overrides["Target"].PostUpdate = function() end
local targetSound = CreateFrame("Frame")
targetSound:RegisterEvent("PLAYER_TARGET_CHANGED")
targetSound:SetScript("OnEvent", function()
	local exists = UnitExists("target")
	if LUF.db and LUF.db.profile.units.target.enabled and LUF.db.profile.units.target.sound then
		if exists then
			if ( UnitIsEnemy("target", "player") ) then
				PlaySound(SOUNDKIT.IG_CREATURE_AGGRO_SELECT)
			elseif ( UnitIsFriend("player", "target") ) then
				PlaySound(SOUNDKIT.IG_CHARACTER_NPC_SELECT)
			else
				PlaySound(SOUNDKIT.IG_CREATURE_NEUTRAL_SELECT)
			end
		elseif currentTarget then
			PlaySound(SOUNDKIT.INTERFACE_SOUND_LOST_TARGET_UNIT)
		end
	end
	currentTarget = exists
end)
