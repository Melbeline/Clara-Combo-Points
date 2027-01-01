local C_Timer = ClaraTimerProxy or C_Timer; -- Luna's indicator extensions for oUF, from LunaUnitFrames 4330 (WTFPL), rewritten for WoW
-- Forever: ClassIndicator, StatusIndicator, EliteIndicator, StatusPortrait, CombatText,
-- SimpleFader, Highlight, BorderHighlight and RaidStatusIndicators.
-- WoW Forever can hide a unit's details from addons (its class, threat, auras, health...): a hidden
-- value is drawn as it is when the game allows it, and otherwise the indicator is left as it was.
-- The game gives addons no combat log, so the crowd control icons Luna's portrait showed (from
-- LibAuraTypes and LibSpellLocks) and the "legacy threat" square (LibVexation) are gone.
local _, ClaraNS = ...
if not (type(ClaraNS) == "table" and ClaraNS.LunaRuns) then return end
local LUF = ClaraNS.LunaPrivate
local oUF = LUF.oUF

local issecretvalue = issecretvalue or function() return false end
local function Known(v) return not issecretvalue(v) and v ~= nil end

local _, playerClass = UnitClass("player")

local function ClassOf(unit)
	local _, class = UnitClass(unit)
	if Known(class) then return class end
	return nil
end

---------------------------------------------------------------------------------------------------
-- ClassIndicator: the class icon of a player
---------------------------------------------------------------------------------------------------
do
	local function Update(self)
		local element = self.ClassIndicator
		local unit = self.unit
		if not unit then return end

		if(element.PreUpdate) then element:PreUpdate() end

		local className = ClassOf(unit)
		local coords = className and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[className]
		if UnitIsPlayer(unit) and coords then
			element:SetTexture("Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes")
			element:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
			element:Show()
		else
			element:Hide()
		end

		if(element.PostUpdate) then
			return element:PostUpdate(className)
		end
	end

	local function Path(self, ...)
		return (self.ClassIndicator.Override or Update) (self, ...)
	end

	local function ForceUpdate(element)
		return Path(element.__owner, "ForceUpdate")
	end

	local function Enable(self)
		local element = self.ClassIndicator
		if(element) then
			element.__owner = self
			element.ForceUpdate = ForceUpdate
			return true
		end
	end

	local function Disable(self)
		if(self.ClassIndicator) then self.ClassIndicator:Hide() end
	end

	oUF:AddElement("ClassIndicator", Path, Enable, Disable)
end

---------------------------------------------------------------------------------------------------
-- StatusIndicator: in combat, or resting (player)
---------------------------------------------------------------------------------------------------
do
	local function Update(self)
		local element = self.StatusIndicator
		local unit = self.unit
		if not unit then return end

		if(element.PreUpdate) then element:PreUpdate() end

		local inCombat = UnitAffectingCombat(unit)
		local isResting = IsResting()
		if(inCombat) then
			element:Show()
			if(element:IsObjectType("Texture")) then element:SetTexCoord(.5, 1, 0, .49) end
		elseif(isResting and unit == "player") then
			element:Show()
			if(element:IsObjectType("Texture")) then element:SetTexCoord(0, 0.5, 0, 0.421875) end
		else
			element:Hide()
		end

		if(element.PostUpdate) then
			return element:PostUpdate(inCombat, isResting)
		end
	end

	local function Path(self, ...)
		return (self.StatusIndicator.Override or Update) (self, ...)
	end

	local function ForceUpdate(element)
		return Path(element.__owner, "ForceUpdate")
	end

	local function Enable(self)
		local element = self.StatusIndicator
		if(element) then
			element.__owner = self
			element.ForceUpdate = ForceUpdate
			self:RegisterEvent('UNIT_FLAGS', Path)
			self:RegisterEvent('PLAYER_REGEN_DISABLED', Path, true)
			self:RegisterEvent('PLAYER_REGEN_ENABLED', Path, true)
			self:RegisterEvent("PLAYER_UPDATE_RESTING", Path, true)
			if(element:IsObjectType("Texture") and not element:GetTexture()) then
				element:SetTexture([[Interface\CharacterFrame\UI-StateIcon]])
			end
			return true
		end
	end

	local function Disable(self)
		local element = self.StatusIndicator
		if(element) then
			element:Hide()
			self:UnregisterEvent('UNIT_FLAGS', Path)
			self:UnregisterEvent('PLAYER_REGEN_DISABLED', Path)
			self:UnregisterEvent('PLAYER_REGEN_ENABLED', Path)
			self:UnregisterEvent("PLAYER_UPDATE_RESTING", Path)
		end
	end

	oUF:AddElement("StatusIndicator", Path, Enable, Disable)
end

---------------------------------------------------------------------------------------------------
-- EliteIndicator: the dragon around elite, rare and boss portraits
---------------------------------------------------------------------------------------------------
do
	local SILVER_DRAGON = LUF.MEDIA .. "textures\\UI-DialogBox-Silver-Dragon"

	local function Update(self)
		local element = self.EliteIndicator
		local unit = self.unit
		if not unit then return end

		if(element.PreUpdate) then element:PreUpdate() end

		local classif
		if unit == "player" and oUF.LUF_fakePlayerClassification then
			classif = oUF.LUF_fakePlayerClassification
		elseif unit == "pet" and oUF.LUF_fakePetClassification then
			classif = oUF.LUF_fakePetClassification
		else
			classif = UnitClassification(unit)
			if not Known(classif) then classif = nil end
		end

		local suffix = element.side and strupper(element.side) or "RIGHT"
		if( classif == "rare" ) then
			if(element:IsObjectType("Texture")) then
				element:SetTexture(SILVER_DRAGON)
				if suffix == "RIGHT" then element:SetTexCoord(1, 0, 0, 1) else element:SetTexCoord(0, 1, 0, 1) end
			end
			element:Show()
		elseif( classif == "elite" or classif == "worldboss" or classif == "rareelite" ) then
			if(element:IsObjectType("Texture")) then
				element:SetTexture(131078)
				if suffix == "RIGHT" then element:SetTexCoord(1, 0, 0, 1) else element:SetTexCoord(0, 1, 0, 1) end
			end
			element:Show()
		else
			element:Hide()
		end

		local height = self:GetHeight()
		local mod = (suffix == "LEFT") and 1 or -1
		height = (0.0004166667*height*height) + (1.725*height)
		element:SetHeight(height)
		element:SetWidth(height)
		element:ClearAllPoints()
		element:SetPoint("CENTER", self, suffix, mod*(self:GetHeight()*0.375), 0)

		if(element.PostUpdate) then
			return element:PostUpdate(classif)
		end
	end

	local function Path(self, ...)
		return (self.EliteIndicator.Override or Update) (self, ...)
	end

	local function ForceUpdate(element)
		return Path(element.__owner, "ForceUpdate")
	end

	local function Enable(self)
		local element = self.EliteIndicator
		if(element) then
			element.__owner = self
			element.ForceUpdate = ForceUpdate
			self:RegisterEvent("UNIT_CLASSIFICATION_CHANGED", Path)
			return true
		end
	end

	local function Disable(self)
		local element = self.EliteIndicator
		if(element) then
			element:Hide()
			self:UnregisterEvent("UNIT_CLASSIFICATION_CHANGED", Path)
		end
	end

	oUF:AddElement("EliteIndicator", Path, Enable, Disable)
end

---------------------------------------------------------------------------------------------------
-- StatusPortrait: a 3D model, a 2D picture or the class icon, with a question mark for a unit that
-- is offline or out of sight
---------------------------------------------------------------------------------------------------
do
	local function cutTexture(texture)
		local height = texture:GetHeight()
		local width = texture:GetWidth()
		local cutoff
		if height < width then
			cutoff = ((width - height) / 2) / width * 0.9
			texture:SetTexCoord(0.1, 0.9, 0.1 + cutoff, 0.9 - cutoff)
		elseif height > width then
			cutoff = ((height - width) / 2) / height * 0.9
			texture:SetTexCoord(0.1 + cutoff, 0.9 - cutoff, 0.1, 0.9)
		else
			texture:SetTexCoord(0.10, 0.90, 0.10, 0.90)
		end
	end

	local function Update(self, event, unit)
		if(not unit or self.unit ~= unit) then return end
		local element = self.StatusPortrait
		if event == "UNIT_AURA" then return end

		if(element.PreUpdate) then element:PreUpdate(unit) end

		local isAvailable = UnitIsConnected(unit) and UnitIsVisible(unit)
		local guid = UnitGUID(unit)
		if not Known(guid) then guid = nil end
		element.stateChanged = event == "UNIT_PORTRAIT_UPDATE" or event == "UNIT_MODEL_CHANGED" or event == "OnShow" or event == "RefreshUnit" or event == "ForceUpdate"
			or element.guid ~= guid or guid == nil or element.state ~= isAvailable
		if element.stateChanged then
			element.state = isAvailable
			element.guid = guid
			local isPlayer = UnitIsPlayer(unit)
			if element.type == "3D" or element.type == "class" and not isPlayer then
				if not isAvailable then
					element.model:SetCamDistanceScale(0.5)
					element.model:SetPortraitZoom(0)
					element.model:SetModelScale(2)
					element.model:SetPosition(0, 0, -0.08)
					element.model:ClearModel()
					element.model:SetModel([[Interface\Buttons\TalkToMeQuestionMark.m2]])
				else
					element.model:SetCamDistanceScale(1)
					element.model:SetPortraitZoom(1)
					element.model:SetPosition(0, 0, 0)
					element.model:ClearModel()
					element.model:SetUnit(unit)
				end
				element.texture:Hide()
				element.model:Show()
			elseif element.type == "class" or element.type == "2dclass" and isPlayer then
				local class = ClassOf(unit) or "WARRIOR"
				local coords = CLASS_ICON_TCOORDS[class] or CLASS_ICON_TCOORDS.WARRIOR
				element.texture:SetTexture("Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes")
				element.texture:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
				element.texture:Show()
				element.model:Hide()
			elseif not element.customTexture then
				cutTexture(element.texture)
				SetPortraitTexture(element.texture, unit)
				element.texture:Show()
				element.model:Hide()
			end
		end

		if(element.PostUpdate) then
			return element:PostUpdate(unit, event)
		end
	end

	local function Path(self, ...)
		return (self.StatusPortrait.Override or Update) (self, ...)
	end

	local function ForceUpdate(element)
		return Path(element.__owner, 'ForceUpdate', element.__owner.unit)
	end

	local function Enable(self, unit)
		local element = self.StatusPortrait
		if(element) then
			element.__owner = self
			element.ForceUpdate = ForceUpdate
			self:RegisterEvent("UNIT_MODEL_CHANGED", Path)
			self:RegisterEvent("UNIT_PORTRAIT_UPDATE", Path)
			self:RegisterEvent("PORTRAITS_UPDATED", Path, true)
			self:RegisterEvent("UNIT_CONNECTION", Path)
			if(unit == 'party') then
				self:RegisterEvent('PARTY_MEMBER_ENABLE', Path)
			end
			element.model:Show()
			return true
		end
	end

	local function Disable(self)
		local element = self.StatusPortrait
		if(element) then
			element.model:Hide()
			self:UnregisterEvent('UNIT_MODEL_CHANGED', Path)
			self:UnregisterEvent('UNIT_PORTRAIT_UPDATE', Path)
			self:UnregisterEvent('PORTRAITS_UPDATED', Path)
			self:UnregisterEvent('PARTY_MEMBER_ENABLE', Path)
			self:UnregisterEvent('UNIT_CONNECTION', Path)
		end
	end

	oUF:AddElement('StatusPortrait', Path, Enable, Disable)
end

---------------------------------------------------------------------------------------------------
-- CombatText: the damage and heals a unit takes, on its portrait. The amounts can be hidden from
-- addons: they are written as the game gives them, never compared or computed with.
---------------------------------------------------------------------------------------------------
do
	local FADE_IN, HOLD, FADE_OUT = 0.2, 0.7, 0.3

	local function Feedback(element, event, flags, amount, schoolMask)
		local feedbackText = element.feedbackText
		local fontHeight = element.feedbackFontHeight or 10
		local text, r, g, b = "", 1, 1, 1
		local texts = CombatFeedbackText or {}

		if event == "IMMUNE" then
			fontHeight = fontHeight * 0.5
			text = texts[event] or IMMUNE
		elseif event == "WOUND" then
			if flags == "ABSORB" then
				fontHeight = fontHeight * 0.75
				text = texts.ABSORB or ABSORB
			elseif flags == "BLOCK" then
				fontHeight = fontHeight * 0.75
				text = texts.BLOCK or BLOCK
			elseif flags == "RESIST" then
				fontHeight = fontHeight * 0.75
				text = texts.RESIST or RESIST
			elseif flags ~= "MISS" then
				if flags == "CRITICAL" or flags == "CRUSHING" then
					fontHeight = fontHeight * 1.5
				elseif flags == "GLANCING" then
					fontHeight = fontHeight * 0.75
				end
				if Known(schoolMask) and Enum.Damageclass and schoolMask ~= Enum.Damageclass.MaskPhysical then
					r, g, b = 1, 1, 0
				end
				text = BreakUpLargeNumbers(amount)
			else
				text = texts.MISS or MISS
			end
		elseif event == "BLOCK" then
			fontHeight = fontHeight * 0.75
			text = texts[event] or BLOCK
		elseif event == "HEAL" then
			text = BreakUpLargeNumbers(amount)
			r, g, b = 0, 1, 0
			if flags == "CRITICAL" then fontHeight = fontHeight * 1.5 end
		elseif event == "ENERGIZE" then
			text = BreakUpLargeNumbers(amount)
			r, g, b = 0.41, 0.8, 0.94
			if flags == "CRITICAL" then fontHeight = fontHeight * 1.5 end
		else
			text = texts[event] or ""
		end

		element.feedbackStartTime = GetTime()
		feedbackText:SetFont(element.font or STANDARD_TEXT_FONT, fontHeight, "OUTLINE")
		feedbackText:SetText(text)
		feedbackText:SetTextColor(r, g, b)
		feedbackText:SetAlpha(0)
		feedbackText:Show()
	end

	local function OnUpdate(element)
		local feedbackText = element.feedbackText
		if not feedbackText:IsVisible() then return end
		local elapsedTime = GetTime() - (element.feedbackStartTime or 0)
		if elapsedTime < FADE_IN then
			feedbackText:SetAlpha(elapsedTime / FADE_IN)
		elseif elapsedTime < FADE_IN + HOLD then
			feedbackText:SetAlpha(1)
		elseif elapsedTime < FADE_IN + HOLD + FADE_OUT then
			feedbackText:SetAlpha(1 - ((elapsedTime - HOLD - FADE_IN) / FADE_OUT))
		else
			feedbackText:Hide()
		end
	end

	local function Update(self)
		local element = self.CombatText
		if(element.PreUpdate) then element:PreUpdate() end
		element.feedbackText:SetFont(element.font or STANDARD_TEXT_FONT, element.feedbackFontHeight or 10, "OUTLINE")
		if(element.PostUpdate) then return element:PostUpdate(self) end
	end

	local function EventHandler(self, event, unit, eventType, flags, amount, schoolMask)
		if unit ~= self.unit then return end
		Feedback(self.CombatText, eventType, flags, amount, schoolMask)
	end

	local function Path(self, ...)
		return (self.CombatText.Override or Update) (self, ...)
	end

	local function Enable(self)
		local element = self.CombatText
		if(element) then
			element.__owner = self
			if not element.feedbackText or not element.feedbackText:IsObjectType("FontString") then
				element.feedbackText = element:CreateFontString(nil, "ARTWORK")
				element.feedbackText:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
				element.feedbackText:SetShadowColor(0, 0, 0, 1.0)
				element.feedbackText:SetShadowOffset(0.80, -0.80)
				element.feedbackText:SetPoint("CENTER", element, "CENTER")
				element.feedbackText:Hide()
			end
			self:RegisterEvent("UNIT_COMBAT", EventHandler)
			element:SetScript("OnUpdate", OnUpdate)
			element.feedbackStartTime = 0
			element:Show()
			return true
		end
	end

	local function Disable(self)
		local element = self.CombatText
		if(element) then
			element:SetScript("OnUpdate", nil)
			element:Hide()
			self:UnregisterEvent("UNIT_COMBAT", EventHandler)
		end
	end

	oUF:AddElement('CombatText', Path, Enable, Disable)
end

---------------------------------------------------------------------------------------------------
-- SimpleFader: frames fade out of combat when nothing is going on
---------------------------------------------------------------------------------------------------
do
	local PowerTypesFull = {[Enum.PowerType.Mana] = true, [Enum.PowerType.Energy] = true, [Enum.PowerType.Focus] = true}

	local function faderOnUpdate(self, elapsed)
		local element = self:GetParent().SimpleFader
		element.timeElapsed = element.timeElapsed + elapsed
		if( element.timeElapsed >= element.fadeTime ) then
			element.__owner:SetAlpha(element.alphaEnd)
			element.onUpdate:Hide()
			if( element.fadeIn ) then
				element.__owner.pauseRange = nil
			end
			return
		end
		if( element.fadeIn ) then
			self:GetParent():SetAlpha((element.timeElapsed / element.fadeTime) * (element.alphaEnd - element.alphaStart) + element.alphaStart)
		else
			self:GetParent():SetAlpha(((element.fadeTime - element.timeElapsed) / element.fadeTime) * (element.alphaStart - element.alphaEnd) + element.alphaEnd)
		end
	end

	local function startFading(self, fadeIn, alpha, fastFade)
		local element = self.SimpleFader
		if( element.fadeIn == fadeIn ) then return end
		if( not fadeIn ) then
			self.pauseRange = true
		end
		element.fadeTime = fastFade and 0.15 or fadeIn and 0.25 or 0.75
		element.fadeIn = fadeIn
		element.timeElapsed = 0
		element.alphaEnd = alpha
		element.alphaStart = self:GetAlpha()
		if issecretvalue(element.alphaStart) then element.alphaStart = 1 end
		element.onUpdate:Show()
	end

	-- a value that is hidden from addons counts as "not full", so the frame stays shown
	local function NotFull(cur, max)
		if not Known(cur) or not Known(max) then return true end
		return cur ~= max
	end

	local function Busy(unit)
		local casting, channeling = UnitCastingInfo("player"), UnitChannelInfo("player")
		if issecretvalue(casting) or issecretvalue(channeling) or casting or channeling then return true end
		if PowerTypesFull[UnitPowerType(unit)] and NotFull(UnitPower(unit), UnitPowerMax(unit)) then return true end
		return NotFull(UnitHealth(unit), UnitHealthMax(unit))
	end

	local function Update(self, event)
		local element = self.SimpleFader
		local unit = self.unit
		if not unit then return end
		if( InCombatLockdown() or event == "PLAYER_REGEN_DISABLED" ) or Busy(unit) or
		( unit == "player" and self:GetParent() == UIParent and UnitExists("target") ) then
			startFading(self, true, element.combatAlpha, element.fastFade)
		else
			startFading(self, nil, element.inactiveAlpha, element.fastFade)
		end
	end

	local function ForceUpdate(element)
		return Update(element.__owner, "ForceUpdate", element.__owner.unit)
	end

	local function updateEvents(self, event)
		if event == "PLAYER_REGEN_ENABLED" then
			self:RegisterEvent("PLAYER_TARGET_CHANGED", Update, true)
			self:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START", Update, true)
			self:RegisterEvent("UNIT_SPELLCAST_CHANNEL_STOP", Update, true)
			self:RegisterEvent("UNIT_SPELLCAST_START", Update, true)
			self:RegisterEvent("UNIT_SPELLCAST_STOP", Update, true)
			self:RegisterEvent("UNIT_HEALTH", Update)
			self:RegisterEvent("UNIT_MAXHEALTH", Update)
			self:RegisterEvent("UNIT_POWER_FREQUENT", Update)
			self:RegisterEvent("UNIT_MAXPOWER", Update)
		else
			self:UnregisterEvent("PLAYER_TARGET_CHANGED", Update)
			self:UnregisterEvent("UNIT_SPELLCAST_CHANNEL_START", Update)
			self:UnregisterEvent("UNIT_SPELLCAST_CHANNEL_STOP", Update)
			self:UnregisterEvent("UNIT_SPELLCAST_START", Update)
			self:UnregisterEvent("UNIT_SPELLCAST_STOP", Update)
			self:UnregisterEvent("UNIT_HEALTH", Update)
			self:UnregisterEvent("UNIT_MAXHEALTH", Update)
			self:UnregisterEvent("UNIT_POWER_FREQUENT", Update)
			self:UnregisterEvent("UNIT_MAXPOWER", Update)
		end
		if event then Update(self, event) end
	end

	local function Enable(self)
		if self.SimpleFader then
			local element = self.SimpleFader
			element.__owner = self
			element.ForceUpdate = ForceUpdate
			element.onUpdate = element.onUpdate or CreateFrame("Frame", nil, self)
			element.onUpdate:SetScript("OnUpdate", faderOnUpdate)
			element.onUpdate:Hide()
			element.fadeIn = true
			element.combatAlpha = element.combatAlpha or 1
			element.inactiveAlpha = element.inactiveAlpha or 0.35
			self:RegisterEvent("PLAYER_REGEN_ENABLED", updateEvents, true)
			self:RegisterEvent("PLAYER_REGEN_DISABLED", updateEvents, true)
			updateEvents(self, not InCombatLockdown() and "PLAYER_REGEN_ENABLED" or "PLAYER_REGEN_DISABLED")
			return true
		end
	end

	local function Disable(self)
		if self.SimpleFader then
			self:UnregisterEvent("PLAYER_REGEN_ENABLED", updateEvents)
			self:UnregisterEvent("PLAYER_REGEN_DISABLED", updateEvents)
			updateEvents(self)
			self:SetAlpha(1)
			self.SimpleFader.onUpdate:Hide()
			self.SimpleFader.fadeIn = nil
			self.pauseRange = nil
		end
	end

	oUF:AddElement('SimpleFader', nil, Enable, Disable)
end

---------------------------------------------------------------------------------------------------
-- What a unit's highlight shows: a debuff, its aggro, being the target, or the mouse over it.
-- Shared by Highlight (a glow) and BorderHighlight (a border).
---------------------------------------------------------------------------------------------------
local Highlights = {}
do
	local GENERIC_DEBUFF = { 0.8, 0, 0 }

	-- the first debuff the player can remove ("own"), or any debuff with a type ("all")
	local function DebuffColor(unit, showOwn, showAll)
		if not (showOwn or showAll) or not UnitCanAssist("player", unit) then return nil end
		local ids = C_UnitAuras.GetUnitAuraInstanceIDs(unit, "HARMFUL|RAID", 1)
		local id = ids and ids[1]
		if not id and showAll then
			for _, other in ipairs(C_UnitAuras.GetUnitAuraInstanceIDs(unit, "HARMFUL") or {}) do
				local aura = C_UnitAuras.GetAuraDataByAuraInstanceID(unit, other)
				local dispelName = aura and aura.dispelName
				if Known(dispelName) and dispelName ~= "" then
					local color = oUF.colors.dispel[dispelName]
					if color then return { color:GetRGB() } end
				end
			end
		end
		if not id then return nil end
		local aura = C_UnitAuras.GetAuraDataByAuraInstanceID(unit, id)
		local dispelName = aura and aura.dispelName
		local color = Known(dispelName) and oUF.colors.dispel[dispelName]
		if color then return { color:GetRGB() } end
		return GENERIC_DEBUFF
	end

	local function IsMouseOver(frame)
		local foci = GetMouseFoci and GetMouseFoci()
		if foci then
			for _, focus in ipairs(foci) do
				if focus == frame then return true end
			end
		end
		return false
	end

	function Highlights.Reason(self, element, unit)
		local isTarget = UnitIsUnit("target", unit)
		if not Known(isTarget) then isTarget = false end
		local threat = UnitThreatSituation(unit)
		local hasAggro = Known(threat) and threat > 1

		local debuffColor = element.debuff and element.debuff ~= 1 and DebuffColor(unit, element.debuff == 2, element.debuff == 3)
		if debuffColor then
			return debuffColor, "debuff"
		elseif element.aggro and hasAggro then
			return oUF.colors.threat[4], "aggro"
		elseif element.target and isTarget then
			return element.targetColor, "target"
		elseif element.mouseover and IsMouseOver(self) then
			return element.mouseoverColor, "mouseover"
		end
	end

	-- the mouse moving over or off a unit frame updates its highlight right away
	function Highlights.HookMouse(self, path)
		if self.__claraHighlightHooked then return end
		self.__claraHighlightHooked = true
		self:HookScript("OnEnter", function(frame) path(frame, "OnEnter", frame.unit) end)
		self:HookScript("OnLeave", function(frame)
			C_Timer.After(0, function() path(frame, "OnLeave", frame.unit) end)
		end)
	end
end

do
	local function Update(self)
		local element = self.Highlight
		local unit = self.unit
		if not unit or not UnitExists(unit) or not self:IsElementEnabled("Highlight") then
			if element and not (unit and UnitExists(unit)) then element:Hide() end
			return
		end
		if(element.PreUpdate) then element:PreUpdate() end
		local color, reason = Highlights.Reason(self, element, unit)
		if not color then
			element:Hide()
		else
			element:Show()
			element:SetVertexColor(color[1], color[2], color[3])
		end
		if(element.PostUpdate) then return element:PostUpdate(reason) end
	end

	local function Path(self, ...)
		return (self.Highlight.Override or Update) (self, ...)
	end

	local function ForceUpdate(element)
		return Path(element.__owner, "ForceUpdate", element.__owner.unit)
	end

	local function Enable(self)
		local element = self.Highlight
		if(element) then
			element.__owner = self
			element.ForceUpdate = ForceUpdate
			self:RegisterEvent("UPDATE_MOUSEOVER_UNIT", Path, true)
			self:RegisterEvent("UNIT_AURA", Path)
			self:RegisterEvent("UNIT_THREAT_SITUATION_UPDATE", Path)
			self:RegisterEvent("PLAYER_TARGET_CHANGED", Path, true)
			Highlights.HookMouse(self, Path)
			if(element:IsObjectType("Texture") and not element:GetTexture()) then
				element:SetTexture([[Interface\FriendsFrame\UI-FriendsFrame-HighlightBar-Blue]])
				element:SetBlendMode("ADD")
			end
			element:Hide()
			return true
		end
	end

	local function Disable(self)
		local element = self.Highlight
		if(element) then
			element:Hide()
			self:UnregisterEvent("UPDATE_MOUSEOVER_UNIT", Path)
			self:UnregisterEvent("UNIT_AURA", Path)
			self:UnregisterEvent("UNIT_THREAT_SITUATION_UPDATE", Path)
			self:UnregisterEvent("PLAYER_TARGET_CHANGED", Path)
		end
	end

	oUF:AddElement("Highlight", Path, Enable, Disable)
end

do
	local function OnSizeChanged(center)
		if not center then return end
		local x, y = center:GetWidth(), center:GetHeight()
		if x == 0 or y == 0 then return end
		local size = center.size or 1
		center.top:SetSize(x, size)
		center.bottom:SetSize(x, size)
		center.left:SetSize(size, y + (size * 2))
		center.right:SetSize(size, y + (size * 2))
	end

	local function Update(self)
		local element = self.BorderHighlight
		local unit = self.unit
		if not element.center then return end
		if not unit or not UnitExists(unit) or not self:IsElementEnabled("BorderHighlight") then
			if not (unit and UnitExists(unit)) then element.center:Hide() end
			return
		end
		if element.center.size ~= element.size then
			element.center.size = element.size
			OnSizeChanged(element.center)
		end
		if(element.PreUpdate) then element:PreUpdate() end
		local color, reason = Highlights.Reason(self, element, unit)
		if not color then
			element.center:Hide()
		else
			element.center:Show()
			for _, side in ipairs({ "top", "bottom", "left", "right" }) do
				element.center[side]:SetVertexColor(color[1], color[2], color[3])
			end
		end
		if(element.PostUpdate) then return element:PostUpdate(reason) end
	end

	local function Path(self, ...)
		return (self.BorderHighlight.Override or Update) (self, ...)
	end

	local function ForceUpdate(element)
		return Path(element.__owner, "ForceUpdate", element.__owner.unit)
	end

	local function Enable(self)
		local element = self.BorderHighlight
		if(element) then
			element.__owner = self
			element.ForceUpdate = ForceUpdate
			self:RegisterEvent("UPDATE_MOUSEOVER_UNIT", Path, true)
			self:RegisterEvent("UNIT_AURA", Path)
			self:RegisterEvent("UNIT_THREAT_SITUATION_UPDATE", Path)
			self:RegisterEvent("PLAYER_TARGET_CHANGED", Path, true)
			Highlights.HookMouse(self, Path)
			if not element.center then
				local center = CreateFrame("Frame", nil, self)
				center:SetScript("OnSizeChanged", OnSizeChanged)
				center:SetAllPoints(self)
				for _, side in ipairs({ "top", "bottom", "left", "right" }) do
					center[side] = center:CreateTexture(nil, "BACKGROUND")
					center[side]:SetTexture([[Interface\Buttons\WHITE8X8]])
				end
				center.top:SetPoint("BOTTOMLEFT", center, "TOPLEFT")
				center.bottom:SetPoint("TOPLEFT", center, "BOTTOMLEFT")
				center.left:SetPoint("BOTTOMRIGHT", center.bottom, "BOTTOMLEFT")
				center.right:SetPoint("BOTTOMLEFT", center.bottom, "BOTTOMRIGHT")
				element.center = center
			end
			element.size = element.size or 1
			element.center:Hide()
			return true
		end
	end

	local function Disable(self)
		local element = self.BorderHighlight
		if(element) then
			if element.center then element.center:Hide() end
			self:UnregisterEvent("UPDATE_MOUSEOVER_UNIT", Path)
			self:UnregisterEvent("UNIT_AURA", Path)
			self:UnregisterEvent("UNIT_THREAT_SITUATION_UPDATE", Path)
			self:UnregisterEvent("PLAYER_TARGET_CHANGED", Path)
		end
	end

	oUF:AddElement("BorderHighlight", Path, Enable, Disable)
end

---------------------------------------------------------------------------------------------------
-- RaidStatusIndicators: Luna's coloured squares (aggro, an aura, a missing buff, own aura, a
-- debuff the player can remove). An aura the game hides from addons can't be matched by its name
-- or spell; a hidden one is never reported as missing.
---------------------------------------------------------------------------------------------------
do
	local WHITE = [[Interface\Buttons\WHITE8X8]]
	local DARK = { 0, 0, 0 }

	local function DispelColor(dispelName)
		local color = Known(dispelName) and dispelName ~= "" and oUF.colors.dispel[dispelName]
		if color then return { color:GetRGB() } end
		return nil
	end

	local function SpellIDOf(spell)
		local id = tonumber(spell)
		if id then return id end
		local info = C_Spell.GetSpellInfo(spell)
		return info and info.spellID
	end

	-- the first aura on the unit matching one of the spells (IDs, or parts of names), as
	-- its instance ID, filter and data
	local function FindAura(unit, spells, playerOnly)
		for _, filter in ipairs({ "HELPFUL", "HARMFUL" }) do
			for _, id in ipairs(C_UnitAuras.GetUnitAuraInstanceIDs(unit, filter) or {}) do
				local aura = C_UnitAuras.GetAuraDataByAuraInstanceID(unit, id)
				if aura and (not playerOnly or not C_UnitAuras.IsAuraFilteredOutByInstanceID(unit, id, filter .. "|PLAYER")) then
					local spellId, name = aura.spellId, aura.name
					for _, spell in ipairs(spells) do
						local wanted = tonumber(spell)
						if wanted then
							if Known(spellId) and spellId == wanted then return id, filter, aura end
						elseif type(spell) == "string" and spell ~= "" and Known(name) then
							if strmatch(strlower(name), strlower(spell)) then return id, filter, aura end
						end
					end
				end
			end
		end
	end

	-- the spell of the first group with none of its buffs on the unit, or nil
	local function MissingBuff(unit, groups)
		local class = ClassOf(unit)
		local manaUser = not (class == "ROGUE" or class == "WARRIOR")
		local present, hidden = {}, false
		for _, id in ipairs(C_UnitAuras.GetUnitAuraInstanceIDs(unit, "HELPFUL") or {}) do
			local aura = C_UnitAuras.GetAuraDataByAuraInstanceID(unit, id)
			local spellId = aura and aura.spellId
			if Known(spellId) then present[spellId] = true else hidden = true end
		end
		if hidden then return nil end
		for _, group in ipairs(groups) do
			local found, missingSpell
			for _, spell in ipairs(group) do
				if strfind(spell, "%[mana%]") then
					spell = spell:gsub("%[mana%]", "")
					if not manaUser then found = true end
				end
				if not found and spell ~= "" then
					missingSpell = spell
					local spellID = SpellIDOf(spell)
					if not spellID or present[spellID] then
						found = true
					end
				end
			end
			if not found and missingSpell then
				return missingSpell
			end
		end
	end

	local function ShowTimer(indicator, unit, auraInstanceID)
		if indicator.timer and auraInstanceID then
			local duration = C_UnitAuras.GetAuraDuration(unit, auraInstanceID)
			if duration then
				indicator.cd:SetCooldownFromDurationObject(duration, true)
				indicator.cd:Show()
				return
			end
		end
		indicator.cd:Hide()
	end

	local function ShowCount(indicator, unit, auraInstanceID)
		if indicator.count and auraInstanceID then
			indicator.count:SetText(C_UnitAuras.GetAuraApplicationDisplayCount(unit, auraInstanceID, 2))
			indicator.count:Show()
		elseif indicator.count then
			indicator.count:Hide()
		end
	end

	local function Paint(indicator, icon, color)
		if indicator.showTexture and icon then
			indicator.texture:SetTexture(icon)
			indicator.texture:SetVertexColor(1, 1, 1)
		else
			indicator.texture:SetTexture(WHITE)
			color = color or DARK
			indicator.texture:SetVertexColor(color[1], color[2], color[3])
		end
	end

	local function Update(self, event, unit)
		if(self.unit ~= unit) then return end
		local element = self.RaidStatusIndicators

		if(element.PreUpdate) then element:PreUpdate(unit) end

		local threat = UnitThreatSituation(UnitExists(unit) and unit or "player")
		local hasAggro = Known(threat) and threat or nil

		local dispelID
		if UnitCanAssist("player", unit) then
			local ids = C_UnitAuras.GetUnitAuraInstanceIDs(unit, "HARMFUL|RAID", 1)
			dispelID = ids and ids[1]
		end
		local dispelAura = dispelID and C_UnitAuras.GetAuraDataByAuraInstanceID(unit, dispelID)

		for _, indicator in pairs(element) do
			if type(indicator) == "table" and indicator.texture and indicator.type then
				if indicator.type == "aggro" then
					if hasAggro and hasAggro > 0 then
						indicator:Show()
						indicator.cd:Hide()
						indicator.count:Hide()
						Paint(indicator, nil, hasAggro == 1 and oUF.colors.reaction[4] or oUF.colors.reaction[1])
					else
						indicator:Hide()
					end
				elseif (indicator.type == "aura" or indicator.type == "ownaura") and indicator.nameID then
					local id, _, aura = FindAura(unit, indicator.nameID, indicator.type == "ownaura")
					if id then
						indicator:Show()
						Paint(indicator, aura and aura.icon, DispelColor(aura and aura.dispelName))
						ShowTimer(indicator, unit, id)
						ShowCount(indicator, unit, id)
					else
						indicator:Hide()
					end
				elseif indicator.type == "dispel" then
					if dispelID then
						indicator:Show()
						Paint(indicator, dispelAura and dispelAura.icon, DispelColor(dispelAura and dispelAura.dispelName) or { 0.8, 0, 0 })
						ShowTimer(indicator, unit, dispelID)
						indicator.count:Hide()
					else
						indicator:Hide()
					end
				elseif indicator.type == "missing" and indicator.nameID then
					local missing = MissingBuff(unit, indicator.nameID)
					if missing then
						indicator:Show()
						indicator.cd:Hide()
						indicator.count:Hide()
						Paint(indicator, C_Spell.GetSpellTexture(SpellIDOf(missing) or missing), nil)
					else
						indicator:Hide()
					end
				else
					-- "legacythreat" needed LibVexation and the combat log
					indicator:Hide()
				end
			end
		end

		if(element.PostUpdate) then
			return element:PostUpdate(unit, hasAggro, dispelID)
		end
	end

	local function Path(self, ...)
		return (self.RaidStatusIndicators.Override or Update) (self, ...)
	end

	local function ForceUpdate(element)
		return Path(element.__owner, "ForceUpdate", element.__owner.unit)
	end

	local function Enable(self)
		local element = self.RaidStatusIndicators
		if(element) then
			element.__owner = self
			element.ForceUpdate = ForceUpdate
			for _, indicator in pairs(element) do
				if type(indicator) == "table" and indicator.texture then
					if not indicator.cd then
						indicator.cd = CreateFrame("Cooldown", nil, indicator, "CooldownFrameTemplate")
						indicator.cd:SetDrawEdge(false)
						indicator.cd:SetDrawSwipe(true)
						indicator.cd:SetReverse(true)
						indicator.cd:SetSwipeColor(0, 0, 0, 0.8)
						indicator.cd:SetAllPoints(indicator)
					end
					if not indicator.count then
						local countFrame = CreateFrame('Frame', nil, indicator)
						countFrame:SetAllPoints(indicator)
						countFrame:SetFrameLevel(indicator.cd:GetFrameLevel() + 1)
						indicator.count = countFrame:CreateFontString(nil, 'OVERLAY', 'NumberFontNormal')
						local fontName = indicator.count:GetFont()
						indicator.count:SetFont(fontName or STANDARD_TEXT_FONT, 10, "OUTLINE")
						indicator.count:SetPoint('BOTTOMRIGHT', countFrame, 'BOTTOMRIGHT', -1, 0)
					end
				end
			end
			self:RegisterEvent("UNIT_AURA", Path)
			self:RegisterEvent("UNIT_THREAT_SITUATION_UPDATE", Path)
			return true
		end
	end

	local function Disable(self)
		local element = self.RaidStatusIndicators
		if(element) then
			for _, indicator in pairs(element) do
				if type(indicator) == "table" and indicator.texture then indicator:Hide() end
			end
			self:UnregisterEvent("UNIT_AURA", Path)
			self:UnregisterEvent("UNIT_THREAT_SITUATION_UPDATE", Path)
		end
	end

	oUF:AddElement('RaidStatusIndicators', Path, Enable, Disable)
end
