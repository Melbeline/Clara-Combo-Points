-- Luna's bar extensions for oUF, from LunaUnitFrames 4330 (WTFPL), rewritten for WoW Forever:
-- Empty, XPRepBar, ComboPoints, Reckoning, PowerPrediction, BetterHealthPrediction, RegenTicker and
-- RegenTickerAlt. WoW Forever hides some unit values from addons (they come back as hidden values
-- that a bar or a text can show but no code can compute with) and has no combat log for addons,
-- so these elements draw hidden values as they are and skip what they cannot know.
local _, ClaraNS = ...
if not (type(ClaraNS) == "table" and ClaraNS.LunaRuns) then return end
local LUF = ClaraNS.LunaPrivate
local oUF = LUF.oUF

local issecretvalue = issecretvalue or function() return false end
local function Known(v) return not issecretvalue(v) and v ~= nil end

local _, playerClass = UnitClass("player")

---------------------------------------------------------------------------------------------------
-- Empty: a bar under the others, coloured by reaction or class
---------------------------------------------------------------------------------------------------
do
	local function Update(self, event, unit)
		if(not unit or self.unit ~= unit) then return end
		local element = self.Empty

		if(element.PreUpdate) then
			element:PreUpdate(unit)
		end

		local r, g, b, t, color
		if element.colorReaction and (element.colorReaction == "both" or element.colorReaction == "npc" and not UnitIsPlayer(unit) or element.colorReaction == "player" and UnitIsPlayer(unit) or element.colorReaction == "NPC/hostile player" and (not UnitIsPlayer(unit) or not UnitIsFriend(unit, "player"))) then
			local reaction = UnitReaction(unit, 'player')
			t = Known(reaction) and self.colors.reaction[reaction]
		elseif element.colorClass and UnitIsPlayer(unit) then
			local _, class = UnitClass(unit)
			if issecretvalue(class) then
				color = C_ClassColor.GetClassColor(class)
			else
				t = class and self.colors.class[class]
			end
		end

		if(t) then
			r, g, b = t[1], t[2], t[3]
		end

		if color then
			local cr, cg, cb = color:GetRGB()
			element:SetStatusBarColor(cr, cg, cb, element.alpha or 1)
			element:SetValue(1)
		elseif(b) then
			element:SetStatusBarColor(r, g, b, element.alpha or 1)
			element:SetValue(1)
		else
			element:SetValue(0)
		end

		if(element.PostUpdate) then
			element:PostUpdate(unit)
		end
	end

	local function Path(self, event, ...)
		(self.Empty.Override or Update) (self, event, ...)
	end

	local function ForceUpdate(element)
		Path(element.__owner, 'ForceUpdate', element.__owner.unit)
	end

	local function Enable(self)
		local element = self.Empty
		if(element) then
			element.__owner = self
			element.ForceUpdate = ForceUpdate

			self:RegisterEvent('UNIT_FACTION', Path)

			if(element:IsObjectType('StatusBar') and not element:GetStatusBarTexture()) then
				element:SetStatusBarTexture([[Interface\TargetingFrame\UI-StatusBar]])
			end

			element:SetMinMaxValues(0,1)
			element:Show()

			return true
		end
	end

	local function Disable(self)
		local element = self.Empty
		if(element) then
			element:Hide()
			self:UnregisterEvent('UNIT_FACTION', Path)
		end
	end

	oUF:AddElement('Empty', Path, Enable, Disable)
end

---------------------------------------------------------------------------------------------------
-- XPRepBar: the player's experience and watched reputation. WoW Forever gives addons no pet
-- experience, so the pet's bar stays hidden.
---------------------------------------------------------------------------------------------------
do
	local function formatNumber(number)
		return BreakUpLargeNumbers and BreakUpLargeNumbers(number) or tostring(number)
	end

	local function OnEnter(self)
		if( self.tooltip ) then
			GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
			GameTooltip:SetText(self.tooltip)
		end
	end

	local function OnLeave()
		GameTooltip:Hide()
	end

	local function WatchedFaction()
		local data = C_Reputation and C_Reputation.GetWatchedFactionData and C_Reputation.GetWatchedFactionData()
		if not data or not data.name or data.name == "" then return end
		local minRep, maxRep = data.currentReactionThreshold or 0, data.nextReactionThreshold or 0
		return data.name, data.reaction or 0, minRep, maxRep, data.currentStanding or 0
	end

	local function Update(self)
		local unit = self.unit
		local element = self.XPRepBar
		if not unit then return end

		if(element.PreUpdate) then
			element:PreUpdate(unit)
		end

		local isPlayer = unit == "player"
		local currentXP, maxXP = 0, 0
		if isPlayer then
			currentXP, maxXP = UnitXP("player") or 0, UnitXPMax("player") or 0
		end
		local minXP = 0

		local name, reaction, minRep, maxRep, currentRep = WatchedFaction()
		if name then
			currentRep = math.abs(minRep - currentRep)
			maxRep = math.abs(minRep - maxRep)
		end

		if(element.xpBar) then
			local level = UnitLevel(unit)
			local maxLevel = GetMaxLevelForPlayerExpansion and GetMaxLevelForPlayerExpansion() or MAX_PLAYER_LEVEL
			if not isPlayer or maxXP <= 0 or (maxLevel and level >= maxLevel) or (IsXPUserDisabled and IsXPUserDisabled()) then
				element.xpBar:Hide()
			else
				element.xpBar:SetMinMaxValues(minXP, maxXP)
				element.xpBar:SetValue(currentXP)
				element.xpBar:Show()
				element.xpBar:EnableMouse(element.tooltip and true or false)
				local rested = GetXPExhaustion()
				if( rested ) then
					element.xpBar.rested:SetMinMaxValues(minXP, maxXP)
					element.xpBar.rested:SetValue(math.min(currentXP + rested, maxXP))
					element.xpBar.rested:Show()
					element.xpBar.tooltip = string.format(LEVEL.." %s - %s: %s/%s (%.2f%% "..DONE.."), %s "..TUTORIAL_TITLE26..".", level, level + 1, formatNumber(currentXP), formatNumber(maxXP), (maxXP > 0 and currentXP / maxXP or 0) * 100, formatNumber(rested))
				else
					element.xpBar.rested:Hide()
					element.xpBar.tooltip = string.format(LEVEL.." %s - %s: %s/%s (%.2f%% "..DONE..")", level, level + 1, formatNumber(currentXP), formatNumber(maxXP), (maxXP > 0 and currentXP / maxXP or 0) * 100)
				end
			end
		end

		if(element.repBar) then
			if name and reaction ~= 0 then
				local color = self.colors.reaction[reaction] or self.colors.reaction[4]
				element.repBar:SetMinMaxValues(0, maxRep)
				element.repBar:SetValue(currentRep)
				element.repBar.tooltip = string.format("%s (%s): %s/%s (%.2f%% "..DONE..")", name, GetText("FACTION_STANDING_LABEL" .. reaction, UnitSex("player")) or "", formatNumber(currentRep), formatNumber(maxRep), (maxRep > 0 and currentRep / maxRep or 0) * 100)
				element.repBar:SetStatusBarColor(color[1], color[2], color[3])
				if element.repBar.bg then
					element.repBar.bg:SetVertexColor(color[1], color[2], color[3])
				end
				element.repBar:Show()
				element.repBar:EnableMouse(element.tooltip and true or false)
			else
				element.repBar:Hide()
			end
		end

		if(element.PostUpdate) then
			return element:PostUpdate(unit, minXP, maxXP, currentXP, minRep, maxRep, currentRep)
		end
	end

	local function Path(self, ...)
		return (self.XPRepBar.Override or Update) (self, ...)
	end

	local function ForceUpdate(element)
		return Path(element.__owner, 'ForceUpdate', element.__owner.unit)
	end

	local function Enable(self)
		local element = self.XPRepBar
		if(element) then
			element.__owner = self
			element.ForceUpdate = ForceUpdate

			self:RegisterEvent("ENABLE_XP_GAIN", Path, true)
			self:RegisterEvent("DISABLE_XP_GAIN", Path, true)
			if( self.unit == "player" ) then
				self:RegisterEvent("PLAYER_XP_UPDATE", Path, true)
				self:RegisterEvent("UPDATE_EXHAUSTION", Path, true)
				self:RegisterEvent("UPDATE_FACTION", Path, true)
			else
				self:RegisterEvent("UNIT_LEVEL", Path)
			end
			self:RegisterEvent("PLAYER_LEVEL_UP", Path, true)

			if(element.xpBar) then
				if(element.xpBar:IsObjectType("StatusBar") and not element.xpBar:GetStatusBarTexture()) then
					element.xpBar:SetStatusBarTexture([[Interface\TargetingFrame\UI-StatusBar]])
				end
				element.xpBar:SetScript("OnEnter", OnEnter)
				element.xpBar:SetScript("OnLeave", OnLeave)
				if not element.xpBar.rested or not element.xpBar.rested:IsObjectType("StatusBar") then
					element.xpBar.rested = CreateFrame("StatusBar", nil, element.xpBar)
					element.xpBar.rested:SetFrameLevel(math.max(element.xpBar:GetFrameLevel() - 1, 0))
					element.xpBar.rested:SetAllPoints(element.xpBar)
					element.xpBar.rested:SetStatusBarTexture(element.xpBar:GetStatusBarTexture():GetTexture() or [[Interface\TargetingFrame\UI-StatusBar]])
				end
			end

			if(element.repBar) then
				if(element.repBar:IsObjectType("StatusBar") and not element.repBar:GetStatusBarTexture()) then
					element.repBar:SetStatusBarTexture([[Interface\TargetingFrame\UI-StatusBar]])
				end
				element.repBar:SetScript("OnEnter", OnEnter)
				element.repBar:SetScript("OnLeave", OnLeave)
			end

			return true
		end
	end

	local function Disable(self)
		local element = self.XPRepBar
		if(element) then
			if(element.xpBar) then element.xpBar:Hide() end
			if(element.repBar) then element.repBar:Hide() end
			self:UnregisterEvent("ENABLE_XP_GAIN", Path)
			self:UnregisterEvent("DISABLE_XP_GAIN", Path)
			self:UnregisterEvent("PLAYER_XP_UPDATE", Path)
			self:UnregisterEvent("UPDATE_EXHAUSTION", Path)
			self:UnregisterEvent("UPDATE_FACTION", Path)
			self:UnregisterEvent("UNIT_LEVEL", Path)
			self:UnregisterEvent("PLAYER_LEVEL_UP", Path)
		end
	end

	oUF:AddElement('XPRepBar', Path, Enable, Disable)
end

---------------------------------------------------------------------------------------------------
-- ComboPoints: the player's combo points on the target (rogues, and druids in Cat Form)
---------------------------------------------------------------------------------------------------
do
	local SPELL_POWER_ENERGY = Enum.PowerType.Energy or 3
	local ClassPowerID, ClassPowerType, RequirePower, RequireSpell
	local ComboPointsEnable, ComboPointsDisable

	if(playerClass == "ROGUE" or playerClass == "DRUID") then
		ClassPowerID = Enum.PowerType.ComboPoints or 4
		ClassPowerType = "COMBO_POINTS"
		if(playerClass == "DRUID") then
			RequirePower = SPELL_POWER_ENERGY
			RequireSpell = 768 -- Cat Form
		end
	end

	local function UpdateColor(element, powerType)
		local color = element.__owner.colors.power[powerType]
		if not color then return end
		local r, g, b = color[1], color[2], color[3]
		for i = 1, #element do
			local bar = element[i]
			bar:SetStatusBarColor(r, g, b)
			local bg = bar.bg
			if(bg) then
				local mu = bg.multiplier or 1
				bg:SetVertexColor(r * mu, g * mu, b * mu)
			end
		end
	end

	local function Update(self, event)
		local element = self.ComboPoints

		if(element.PreUpdate) then
			element:PreUpdate()
		end

		local cur = element.lastShown or 0
		if(event ~= "ComboPointsDisable") then
			local points = GetComboPoints("player", "target")
			-- Clara: combo points can come back hidden; the last known count stays shown then
			if Known(points) then
				cur = points
				element.lastShown = points
			end
			for i = 1, 5 do
				if(i > cur) then
					element[i]:Hide()
					element[i]:SetValue(0)
				else
					element[i]:Show()
					element[i]:SetValue(1)
				end
			end
		end

		if(element.PostUpdate) then
			return element:PostUpdate(cur)
		end
	end

	local function Path(self, ...)
		return (self.ComboPoints.Override or Update) (self, ...)
	end

	local function Visibility(self, event, unit)
		local element = self.ComboPoints
		local shouldEnable
		if(ClassPowerID) then
			if(not RequirePower or RequirePower == UnitPowerType("player")) then
				if(not RequireSpell or IsPlayerSpell(RequireSpell)) then
					self:UnregisterEvent("SPELLS_CHANGED", Visibility)
					shouldEnable = true
				else
					self:RegisterEvent("SPELLS_CHANGED", Visibility, true)
				end
			end
		end

		local isEnabled = element.isEnabled
		if(shouldEnable) then
			(element.UpdateColor or UpdateColor) (element, ClassPowerType)
		end

		if(shouldEnable and not isEnabled) then
			ComboPointsEnable(self)
		elseif(not shouldEnable and (isEnabled or isEnabled == nil)) then
			ComboPointsDisable(self)
		elseif(shouldEnable and isEnabled) then
			Path(self, event, "player", ClassPowerType)
		end
	end

	local function VisibilityPath(self, ...)
		return (self.ComboPoints.OverrideVisibility or Visibility) (self, ...)
	end

	local function ForceUpdate(element)
		return VisibilityPath(element.__owner, "ForceUpdate", element.__owner.unit)
	end

	function ComboPointsEnable(self)
		self:RegisterEvent("UNIT_POWER_FREQUENT", Path, true)
		self:RegisterEvent("UNIT_MAXPOWER", Path, true)
		if self.unit == "player" then
			self:RegisterEvent("PLAYER_TARGET_CHANGED", Path, true)
		end
		self.ComboPoints.isEnabled = true
		Path(self, "ComboPointsEnable", "player", ClassPowerType)
	end

	function ComboPointsDisable(self)
		self:UnregisterEvent("UNIT_POWER_FREQUENT", Path)
		self:UnregisterEvent("UNIT_MAXPOWER", Path)
		self:UnregisterEvent("PLAYER_TARGET_CHANGED", Path)
		local element = self.ComboPoints
		for i = 1, #element do
			element[i]:Hide()
		end
		self.ComboPoints.isEnabled = false
		Path(self, "ComboPointsDisable", "player", ClassPowerType)
	end

	local function Enable(self)
		local element = self.ComboPoints
		if element then
			element.__owner = self
			element.__max = #element
			element.ForceUpdate = ForceUpdate

			if(RequirePower) then
				self:RegisterEvent("UNIT_DISPLAYPOWER", VisibilityPath, true)
			end

			element.ComboPointsEnable = ComboPointsEnable
			element.ComboPointsDisable = ComboPointsDisable

			for i = 1, #element do
				local bar = element[i]
				if(bar:IsObjectType("StatusBar")) then
					if(not bar:GetStatusBarTexture()) then
						bar:SetStatusBarTexture([[Interface\TargetingFrame\UI-StatusBar]])
					end
					bar:SetMinMaxValues(0, 1)
				end
			end

			return true
		end
	end

	local function Disable(self)
		if(self.ComboPoints) then
			ComboPointsDisable(self)
			self:UnregisterEvent("UNIT_DISPLAYPOWER", VisibilityPath)
			self:UnregisterEvent("SPELLS_CHANGED", Visibility)
		end
	end

	oUF:AddElement("ComboPoints", VisibilityPath, Enable, Disable)
end

---------------------------------------------------------------------------------------------------
-- Reckoning: the paladin's Reckoning stacks (buff 20178)
---------------------------------------------------------------------------------------------------
do
	local RECKONING = 20178

	local function Stacks()
		local aura = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID and C_UnitAuras.GetPlayerAuraBySpellID(RECKONING)
		if aura and Known(aura.applications) then
			return math.max(aura.applications, 1)
		end
		return aura and nil or 0
	end

	local function Update(self)
		local element = self.Reckoning

		if(element.PreUpdate) then
			element:PreUpdate()
		end

		local currStacks = Stacks()
		if currStacks == nil then
			-- Clara: the aura is there but hidden from addons; the last count stays shown
			currStacks = element.lastShown or 0
		end
		element.lastShown = currStacks

		for i = 1, #element do
			local bar = element[i]
			if i <= currStacks then
				if(bar:IsObjectType("StatusBar")) then bar:SetValue(1) end
				bar:Show()
			else
				if(bar:IsObjectType("StatusBar")) then bar:SetValue(0) end
				bar:Hide()
			end
		end

		if(element.PostUpdate) then
			return element:PostUpdate(currStacks)
		end
	end

	local function Path(self, ...)
		return (self.Reckoning.Override or Update) (self, ...)
	end

	local function ForceUpdate(element)
		return Path(element.__owner, "ForceUpdate", element.__owner.unit)
	end

	local function Enable(self)
		local element = self.Reckoning
		if element and playerClass == "PALADIN" then
			element.__owner = self
			element.__max = #element
			element.ForceUpdate = ForceUpdate

			self:RegisterEvent("UNIT_AURA", Path)

			for i = 1, #element do
				local bar = element[i]
				if(bar:IsObjectType("StatusBar")) then
					if(not bar:GetStatusBarTexture()) then
						bar:SetStatusBarTexture([[Interface\TargetingFrame\UI-StatusBar]])
					end
					bar:SetMinMaxValues(0, 1)
				end
			end

			return true
		end
	end

	local function Disable(self)
		if(self.Reckoning) then
			self:UnregisterEvent("UNIT_AURA", Path)
		end
	end

	oUF:AddElement("Reckoning", Path, Enable, Disable)
end

---------------------------------------------------------------------------------------------------
-- PowerPrediction: the cost of the spell being cast, on top of the player's power bar
---------------------------------------------------------------------------------------------------
do
	local function Update(self, event, unit)
		if unit and unit ~= "player" then return end
		local element = self.PowerPrediction
		local bar = element.mainBar
		if not bar then return end

		local powerType = UnitPowerType("player")
		local cost = 0
		if event == "UNIT_SPELLCAST_START" then
			local _, _, _, startTime, endTime, _, _, _, spellID = UnitCastingInfo("player")
			if Known(spellID) and Known(startTime) and startTime ~= endTime then
				local costTable = C_Spell.GetSpellPowerCost(spellID)
				if costTable then
					local checkRequiredAura = #costTable > 1
					for _, costInfo in next, costTable do
						if (not checkRequiredAura or costInfo.hasRequiredAura) and costInfo.type == powerType then
							cost = costInfo.cost or 0
							break
						end
					end
				end
			end
			element.cost = cost
		elseif event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_SUCCEEDED"
			or event == "UNIT_SPELLCAST_INTERRUPTED" then
			element.cost = 0
		end

		bar:SetMinMaxValues(0, UnitPowerMax("player", powerType))
		bar:SetValue(element.cost or 0)
		bar:Show()
	end

	local function Path(self, ...)
		return (self.PowerPrediction.Override or Update) (self, ...)
	end

	local function ForceUpdate(element)
		return Path(element.__owner, "ForceUpdate", "player")
	end

	local events = { "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER" }

	local function Enable(self, unit)
		local element = self.PowerPrediction
		if element and element.mainBar and unit == "player" then
			element.__owner = self
			element.ForceUpdate = ForceUpdate
			element.cost = 0
			for _, event in ipairs(events) do
				self:RegisterEvent(event, Path)
			end
			return true
		end
	end

	local function Disable(self)
		local element = self.PowerPrediction
		if element then
			if element.mainBar then element.mainBar:Hide() end
			for _, event in ipairs(events) do
				self:UnregisterEvent(event, Path)
			end
		end
	end

	oUF:AddElement("PowerPrediction", Path, Enable, Disable)
end

---------------------------------------------------------------------------------------------------
-- BetterHealthPrediction: incoming heals, from the game's own heal prediction. The game splits
-- them between the player's heals and everybody else's; the "before mine" split and heals over
-- time that LibHealComm gave are not known in WoW Forever, so those two bars stay empty.
---------------------------------------------------------------------------------------------------
do
	local function Update(self, event, unit)
		if(self.unit ~= unit) then return end
		local element = self.BetterHealthPrediction

		if(element.PreUpdate) then
			element:PreUpdate(unit)
		end

		local values = element.values
		values:SetIncomingHealOverflowPercent(element.maxOverflow or 1.05)
		UnitGetDetailedHealPrediction(unit, "player", values)
		local max = values:GetMaximumHealth()
		local _, myHeal, otherHeal = values:GetIncomingHeals()

		if(element.otherBeforeBar) then
			element.otherBeforeBar:SetMinMaxValues(0, max)
			element.otherBeforeBar:SetValue(0)
			element.otherBeforeBar:Show()
		end
		if(element.myBar) then
			element.myBar:SetMinMaxValues(0, max)
			element.myBar:SetValue(myHeal)
			element.myBar:Show()
		end
		if(element.otherAfterBar) then
			element.otherAfterBar:SetMinMaxValues(0, max)
			element.otherAfterBar:SetValue(otherHeal)
			element.otherAfterBar:Show()
		end
		if(element.hotBar) then
			element.hotBar:SetMinMaxValues(0, max)
			element.hotBar:SetValue(0)
			element.hotBar:Show()
		end

		if(element.PostUpdate) then
			return element:PostUpdate(unit, myHeal, otherHeal)
		end
	end

	local function Path(self, ...)
		return (self.BetterHealthPrediction.Override or Update) (self, ...)
	end

	local function ForceUpdate(element)
		return Path(element.__owner, "ForceUpdate", element.__owner.unit)
	end

	local function Enable(self)
		local element = self.BetterHealthPrediction
		if(element) then
			element.__owner = self
			element.ForceUpdate = ForceUpdate
			if not element.values then
				element.values = CreateUnitHealPredictionCalculator()
			end
			if(not element.maxOverflow) then
				element.maxOverflow = 1.05
			end

			self:RegisterEvent("UNIT_HEALTH", Path)
			self:RegisterEvent("UNIT_MAXHEALTH", Path)
			self:RegisterEvent("UNIT_HEAL_PREDICTION", Path)

			for _, key in ipairs({ "otherBeforeBar", "myBar", "otherAfterBar", "hotBar" }) do
				local bar = element[key]
				if bar and bar:IsObjectType("StatusBar") and not bar:GetStatusBarTexture() then
					bar:SetStatusBarTexture([[Interface\TargetingFrame\UI-StatusBar]])
				end
			end

			return true
		end
	end

	local function Disable(self)
		local element = self.BetterHealthPrediction
		if(element) then
			for _, key in ipairs({ "otherBeforeBar", "myBar", "otherAfterBar", "hotBar" }) do
				if element[key] then element[key]:Hide() end
			end
			self:UnregisterEvent("UNIT_HEALTH", Path)
			self:UnregisterEvent("UNIT_MAXHEALTH", Path)
			self:UnregisterEvent("UNIT_HEAL_PREDICTION", Path)
		end
	end

	oUF:AddElement("BetterHealthPrediction", Path, Enable, Disable)
end

---------------------------------------------------------------------------------------------------
-- RegenTicker and RegenTickerAlt: the 2 second energy and mana tick, and the five second rule
-- after a spell that costs mana. WoW Forever has no combat log for addons, so the mana given by
-- spells (Life Tap, Innervate...) is not told apart from a regular tick; a gain right after a
-- spell is ignored as Luna did for Life Tap.
---------------------------------------------------------------------------------------------------
do
	local MANA = Enum.PowerType.Mana or 0
	local ENERGY = Enum.PowerType.Energy or 3
	local RAGE = Enum.PowerType.Rage or 1
	local TickDelay = 2.025 -- average tick, slightly over 2 seconds
	local Mp5Delay = 5

	local Mp5IgnoredSpells = {
		[27222] = true, [11689] = true, [11688] = true, [11687] = true, [1456] = true,
		[1455] = true, [1454] = true, [18182] = true, [18183] = true, -- Life Tap
	}

	local stealthIDs = {
		[1784] = true, [1785] = true, [1786] = true, [1787] = true, -- Stealth
		[5215] = true, [6783] = true, [9913] = true, -- Prowl
	}

	local backdrop = {
		bgFile = [[Interface\Tooltips\UI-Tooltip-Background]],
		tile = true,
		tileSize = 16,
		insets = {left = -1.5, right = -1.5, top = -1.5, bottom = -1.5},
	}

	-- shared state: both tickers follow the same player
	local state = {
		lastTick = GetTime(),
		lastValue = {},
		mp5Ends = nil,
		doSplit = nil,
		inCombat = nil,
		hasTarget = nil,
		isStealthed = nil,
	}

	local function PowerOf(powerType)
		local value = UnitPower("player", powerType)
		if Known(value) then return value end
		return nil
	end

	local function Full(powerType)
		local cur, max = UnitPower("player", powerType), UnitPowerMax("player", powerType)
		if not Known(cur) or not Known(max) then return false end
		return cur == max
	end

	local function CheckHidden(element, powerType)
		if (element.hideFive and element.hideTicks) then return true end
		return element.autoHide and not state.inCombat and not (state.isStealthed and state.hasTarget) and Full(powerType)
	end

	local function Stealthed()
		for id in pairs(stealthIDs) do
			local aura = C_UnitAuras.GetPlayerAuraBySpellID(id)
			if aura then return true end
		end
		return nil
	end

	local function Make(elementName, widgetName, isAlt)
		local function TrackedPower()
			if isAlt then return MANA end
			return UnitPowerType("player")
		end

		local function OnUpdate(self, elapsed)
			local element = self[widgetName]
			element.sinceLastUpdate = (element.sinceLastUpdate or 0) + (tonumber(elapsed) or 0)
			if element.sinceLastUpdate <= 0.01 then return end

			local powerType = TrackedPower()
			if (not isAlt and powerType == RAGE) or CheckHidden(element, powerType) then
				element.Spark:Hide()
				element.splitTimer.Spark:Hide()
				return
			end

			local Now = GetTime()

			if state.doSplit then
				if not element.hideTicks and not element.hideFive then
					element.splitTimer.Spark:ClearAllPoints()
					if element.vertical then
						element.splitTimer.Spark:SetPoint("RIGHT", element.splitTimer:GetStatusBarTexture(), "TOPRIGHT")
					else
						element.splitTimer.Spark:SetPoint("BOTTOM", element.splitTimer:GetStatusBarTexture(), "BOTTOMRIGHT")
					end
				end
				state.doSplit = nil
			end

			if state.mp5Ends and state.mp5Ends < Now or powerType ~= MANA then
				if state.mp5Ends and state.mp5Ends < Now then state.mp5Ends = nil end
				element.splitTimer.Spark:ClearAllPoints()
				if element.vertical then
					element.splitTimer.Spark:SetPoint("RIGHT", element:GetStatusBarTexture(), "TOPRIGHT")
				else
					element.splitTimer.Spark:SetPoint("BOTTOM", element:GetStatusBarTexture(), "BOTTOMRIGHT")
				end
			end

			state.lastTick = Now - ((Now - state.lastTick) % TickDelay)

			local mp5 = state.mp5Ends and powerType == MANA
			if element.hideTicks and not mp5 then
				element.Spark:Hide()
				element.splitTimer.Spark:Hide()
				return
			end

			element.Spark:Show()
			element.splitTimer.Spark:Show()

			if mp5 then
				element.splitTimer:SetMinMaxValues(0, Mp5Delay)
				element.splitTimer:SetValue(state.mp5Ends - Now)
				if element.hideTicks then
					element:SetMinMaxValues(0, Mp5Delay)
					element:SetValue(state.mp5Ends - Now)
					return
				end
			end

			element:SetMinMaxValues(0, TickDelay)
			element:SetValue(Now - state.lastTick)
			element.sinceLastUpdate = 0
		end

		local function Update(self)
			local element = self[widgetName]
			if(element:IsObjectType("StatusBar")) then
				element:SetOrientation(element.vertical and "VERTICAL" or "HORIZONTAL")
				element.Spark:ClearAllPoints()
				element.splitTimer.Spark:ClearAllPoints()
				if element.vertical then
					element.Spark:SetPoint("LEFT", element:GetStatusBarTexture(), "TOPLEFT")
					element.splitTimer.Spark:SetPoint("RIGHT", element:GetStatusBarTexture(), "TOPRIGHT")
				else
					element.Spark:SetPoint("TOP", element:GetStatusBarTexture(), "TOPRIGHT")
					element.splitTimer.Spark:SetPoint("BOTTOM", element:GetStatusBarTexture(), "BOTTOMRIGHT")
				end
				element.splitTimer:SetOrientation(element.vertical and "VERTICAL" or "HORIZONTAL")
			end
		end

		local function OnPower(self, event, unit, token)
			local powerType = TrackedPower()
			if not isAlt and powerType ~= MANA and powerType ~= ENERGY then return end
			local value = PowerOf(powerType)
			if not value then return end
			local last = state.lastValue[powerType]
			if last and value > last and not state.ignoreGain then
				state.lastTick = GetTime()
			end
			state.ignoreGain = nil
			state.lastValue[powerType] = value
		end

		local function OnCast(self, event, unit, castGUID, spellID)
			if not Known(spellID) then return end
			if Mp5IgnoredSpells[spellID] then
				-- the mana Life Tap gives is not a regen tick
				state.ignoreGain = true
				return
			end
			if UnitPowerType("player") ~= MANA and not isAlt then return end
			local costTable = C_Spell.GetSpellPowerCost(spellID)
			local costsMana = false
			for _, costInfo in next, costTable or {} do
				if costInfo.cost and costInfo.cost > 0 and costInfo.type == MANA then
					costsMana = true
				end
			end
			if not costsMana then return end
			state.doSplit = true
			state.mp5Ends = GetTime() + Mp5Delay
		end

		local function OnSizeChanged(bar)
			local x, y
			if bar.vertical then
				x, y = bar:GetWidth()/2, 1
			else
				x, y = 1, bar:GetHeight()/2
			end
			bar.Spark:SetSize(x, y)
			bar.splitTimer.Spark:SetSize(x, y)
		end

		local function CombatOn() state.inCombat = true end
		local function CombatOff() state.inCombat = nil end
		local function TargetChanged()
			state.hasTarget = UnitExists("target") and UnitCanAttack("player", "target")
		end
		local function AuraChanged(self, event, unit)
			if unit and unit ~= "player" then return end
			state.isStealthed = Stealthed()
		end

		local function NewSpark(parent)
			local spark = CreateFrame("Frame", nil, parent, "BackdropTemplate")
			spark:SetBackdrop(backdrop)
			spark:SetBackdropColor(0,0,0)
			spark.texture = spark:CreateTexture(nil, "OVERLAY")
			spark.texture:SetAllPoints(spark)
			spark.texture:SetTexture([[Interface\Buttons\WHITE8X8]])
			return spark
		end

		local function Path(self, ...)
			return (self[widgetName].Override or Update) (self, ...)
		end

		local function Enable(self, unit)
			if playerClass == "WARRIOR" then return end
			local element = self[widgetName]
			local Power = isAlt and self.AdditionalPower or self.Power
			if unit == "player" and element and Power then
				element.__owner = self
				if element:IsObjectType("StatusBar") then
					element:SetStatusBarTexture([[Interface\Buttons\WHITE8X8]])
					element:GetStatusBarTexture():SetAlpha(0)
					element:SetMinMaxValues(0, 2)
					element:ClearAllPoints()
					element:SetAllPoints(Power)
					if not element.Spark then
						element.Spark = NewSpark(element)
					end
					if not element.splitTimer or not element.splitTimer:IsObjectType("StatusBar") then
						element.splitTimer = CreateFrame("StatusBar", nil, Power)
						element.splitTimer:SetStatusBarTexture([[Interface\Buttons\WHITE8X8]])
						element.splitTimer:GetStatusBarTexture():SetAlpha(0)
						element.splitTimer:SetMinMaxValues(0, 2)
						element.splitTimer:ClearAllPoints()
						element.splitTimer:SetAllPoints(Power)
						element.splitTimer.Spark = NewSpark(element.splitTimer)
					end
					element:SetScript("OnSizeChanged", OnSizeChanged)
				end

				self:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED", OnCast)
				self:RegisterEvent("UNIT_POWER_UPDATE", OnPower)
				self:RegisterEvent("PLAYER_REGEN_ENABLED", CombatOff, true)
				self:RegisterEvent("PLAYER_REGEN_DISABLED", CombatOn, true)
				self:RegisterEvent("PLAYER_TARGET_CHANGED", TargetChanged, true)
				self:RegisterEvent("UNIT_AURA", AuraChanged)

				state.inCombat = UnitAffectingCombat("player")
				TargetChanged()
				AuraChanged(self, "UNIT_AURA", "player")
				element:SetScript("OnUpdate", function(_, elapsed)
					return (element.OnUpdate or OnUpdate) (self, elapsed)
				end)
				return true
			end
		end

		local function Disable(self)
			if playerClass == "WARRIOR" then return end
			local element = self[widgetName]
			if element then
				self:UnregisterEvent("UNIT_SPELLCAST_SUCCEEDED", OnCast)
				self:UnregisterEvent("UNIT_POWER_UPDATE", OnPower)
				self:UnregisterEvent("PLAYER_REGEN_ENABLED", CombatOff)
				self:UnregisterEvent("PLAYER_REGEN_DISABLED", CombatOn)
				self:UnregisterEvent("PLAYER_TARGET_CHANGED", TargetChanged)
				self:UnregisterEvent("UNIT_AURA", AuraChanged)
				if element.Spark then element.Spark:Hide() end
				if element.splitTimer and element.splitTimer.Spark then element.splitTimer.Spark:Hide() end
				element:SetScript("OnUpdate", nil)
				element:SetScript("OnSizeChanged", nil)
			end
		end

		oUF:AddElement(elementName, Path, Enable, Disable)
	end

	Make("RegenTicker", "RegenTicker", false)
	Make("RegenTickerAlt", "AdditionalRegenTicker", true)
end
