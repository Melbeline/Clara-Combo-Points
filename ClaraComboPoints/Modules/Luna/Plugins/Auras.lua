local C_Timer = ClaraTimerProxy or C_Timer; -- Luna's aura icons for oUF (SimpleAuras), from LunaUnitFrames 4330 (WTFPL), rewritten for WoW
-- Forever. The layout is Luna's own; the aura data comes from the game's aura instance API,
-- which can hide an aura's details from addons in combat: the icon, its count and its timer are
-- then drawn as hidden values, and what can't be known (the debuff type, stealable) is skipped.
local _, ClaraNS = ...
if not (type(ClaraNS) == "table" and ClaraNS.LunaRuns) then return end
local LUF = ClaraNS.LunaPrivate
local oUF = LUF.oUF

local issecretvalue = issecretvalue or function() return false end
local function Known(v) return not issecretvalue(v) and v ~= nil end

-- weapon enchants (the player's frames only), refreshed a second after the inventory changes
local weaponWatchTimer
local weapon = { [16] = {}, [17] = {} }

local weaponEnchantData = {
	[25] = 1800,   -- Shadow Oil (30 min)
	[263] = 600, [264] = 600, [265] = 600, [266] = 600, -- Fishing lures (10 min)
	[124] = 10, [285] = 10, [543] = 10, [1683] = 10, [2637] = 10, -- Flametongue Totem (10 sec)
	[1783] = 10, [563] = 10, [564] = 10, [2638] = 10, [2639] = 10, -- Windfury Totem (10 sec)
	[1003] = 300,  -- Venomhide Poison (5 min)
	[3093] = 300,  -- Scourgebane (5 min)
	[3102] = 1800, -- Bloodboil Poison (30 min)
}

local PREVIEW = { HELPFUL = 28059, HARMFUL = 28084, TEMP = 13852 }

local function OwnerUnit(button)
	return button:GetParent():GetParent().__owner.unit
end

local function UpdateTooltip(self)
	if GameTooltip:IsForbidden() then return end
	if self.filter == "TEMP" then
		GameTooltip:SetInventoryItem("player", self.slot)
	elseif self.auraInstanceID then
		local unit = OwnerUnit(self)
		if self.isDebuff then
			GameTooltip:SetUnitDebuffByAuraInstanceID(unit, self.auraInstanceID, self.filter)
		else
			GameTooltip:SetUnitBuffByAuraInstanceID(unit, self.auraInstanceID, self.filter)
		end
	elseif self.previewSpell then
		GameTooltip:SetSpellByID(self.previewSpell)
	end
end

local function onEnter(self)
	if GameTooltip:IsForbidden() or not self:IsVisible() then return end
	GameTooltip:SetOwner(self, self:GetParent():GetParent().tooltipAnchor)
	self:UpdateTooltip()
end

local function onLeave()
	if GameTooltip:IsForbidden() then return end
	GameTooltip:Hide()
end

-- Right click cancels one of the player's own buffs or weapon enchants, out of combat only
local function cancelAura(self, button)
	if button ~= "RightButton" or InCombatLockdown() then return end
	local unit = OwnerUnit(self)
	if unit ~= "player" then return end
	if self.filter == "TEMP" then
		if C_PaperDollInfo and C_PaperDollInfo.CancelTemporaryEnchantment then
			C_PaperDollInfo.CancelTemporaryEnchantment(self.slot)
		end
	elseif not self.isDebuff and self.auraInstanceID then
		C_UnitAuras.CancelAuraByInstanceID(unit, self.auraInstanceID)
	end
end

local function createAuraIcon(element, index)
	local button = CreateFrame("Button", nil, element)
	button:RegisterForClicks("RightButtonUp")

	local cd = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
	cd:SetDrawEdge(false)
	cd:SetDrawSwipe(true)
	cd:SetReverse(true)
	cd:SetSwipeColor(0, 0, 0, 0.8)
	cd:SetAllPoints()

	local icon = button:CreateTexture(nil, 'BORDER')
	icon:SetAllPoints()

	local countFrame = CreateFrame('Frame', nil, button)
	countFrame:SetAllPoints(button)
	countFrame:SetFrameLevel(cd:GetFrameLevel() + 1)

	local count = countFrame:CreateFontString(nil, 'OVERLAY', 'NumberFontNormal')
	local fontName = count:GetFont()
	count:SetFont(fontName or STANDARD_TEXT_FONT, 10, "OUTLINE")
	count:SetPoint('BOTTOMRIGHT', countFrame, 'BOTTOMRIGHT', -1, 0)

	local overlay = button:CreateTexture(nil, 'OVERLAY')
	overlay:SetAllPoints()
	button.overlay = overlay

	button.UpdateTooltip = UpdateTooltip
	button:SetScript('OnEnter', onEnter)
	button:SetScript('OnLeave', onLeave)
	button:SetScript("OnClick", cancelAura)

	button.icon = icon
	button.count = count
	button.cd = cd

	if(element:GetParent().PostCreateIcon) then element:GetParent():PostCreateIcon(button) end

	return button
end

local function SizeFor(element, isDebuff, isPlayer)
	local preventBuffGrowth = (element.buffAnchor == "INFRAME" or element.buffAnchor == "INFRAMECENTER")
	local preventDebuffGrowth = (element.debuffAnchor == "INFRAME" or element.debuffAnchor == "INFRAMECENTER")
	if isDebuff then
		if not preventDebuffGrowth and (element.largeDebuffSize or 0) ~= 0 and isPlayer then
			return (element.debuffSize or 16) + element.largeDebuffSize
		end
		return element.debuffSize or 16
	end
	if not preventBuffGrowth and (element.largeBuffSize or 0) ~= 0 and isPlayer then
		return (element.buffSize or 16) + element.largeBuffSize
	end
	return element.buffSize or 16
end

local function SetOverlay(element, button, dispelName, isStealable)
	if not button.overlay then return end
	local color
	if element.showType and Known(dispelName) and dispelName ~= "" then
		local c = oUF.colors.dispel and oUF.colors.dispel[dispelName]
		if c then color = { c:GetRGB() } end
	end
	color = color or {1, 1, 1}
	if Known(isStealable) and isStealable and element.showSteal then
		button.overlay:SetVertexColor(1, 1, 1)
		button.overlay:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Stealable")
		button.overlay:SetTexCoord(0.1,0.95,0.1,0.95)
		button.overlay:SetBlendMode("ADD")
	else
		button.overlay:SetVertexColor(color[1], color[2], color[3])
		button.overlay:SetBlendMode("BLEND")
		if element.overlay then
			button.overlay:SetTexture(element.overlay)
			button.overlay:SetTexCoord(0,1,0,1)
		else
			button.overlay:SetTexture([[Interface\Buttons\UI-Debuff-Overlays]])
			button.overlay:SetTexCoord(0.306875, 0.5703125, 0, 0.515625)
		end
	end
end

local function ButtonAt(element, isDebuff, position)
	local auras = isDebuff and element.debuffFrame or element.buffFrame
	local button = auras[position]
	if(not button) then
		auras.createdIcons = auras.createdIcons + 1
		button = (element.CreateIcon or createAuraIcon) (auras, position)
		auras[auras.createdIcons] = button
	end
	return button
end

local function ShowButton(element, unit, button, isDebuff, isPlayer)
	local size = SizeFor(element, isDebuff, isPlayer)
	button:SetSize(size, size)
	button:Show()
	if(element.PostUpdateIcon) then
		element:PostUpdateIcon(unit, button)
	end
end

-- one aura, from its instance ID
local function updateAura(element, unit, auraInstanceID, position, filter, isDebuff, isPlayer)
	local button = ButtonAt(element, isDebuff, position)
	local aura = C_UnitAuras.GetAuraDataByAuraInstanceID(unit, auraInstanceID)

	button.auraInstanceID = auraInstanceID
	button.previewSpell = nil
	button.slot = nil
	button.filter = filter
	button.isDebuff = isDebuff
	button.isPlayer = isPlayer

	if button.cd then
		local showTimer = element.timer == "all" or element.timer == "self" and isPlayer
		local duration = showTimer and C_UnitAuras.GetAuraDuration(unit, auraInstanceID)
		if duration then
			button.cd:SetHideCountdownNumbers(element.disableBCC)
			button.cd.noCooldownCount = element.disableOCC
			button.cd:SetCooldownFromDurationObject(duration, true)
			button.cd:Show()
		else
			button.cd:Clear()
			button.cd:Hide()
		end
	end

	SetOverlay(element, button, aura and aura.dispelName, aura and aura.isStealable)
	if(button.icon) then button.icon:SetTexture(aura and aura.icon) end
	if(button.count) then button.count:SetText(C_UnitAuras.GetAuraApplicationDisplayCount(unit, auraInstanceID, 2)) end

	ShowButton(element, unit, button, isDebuff, isPlayer)
end

-- a dummy aura for the options' preview
local function updatePreview(element, unit, index, position, filter, isDebuff)
	local button = ButtonAt(element, isDebuff, position)
	local spellID = PREVIEW[filter] or PREVIEW.HELPFUL
	local isPlayer = math.random(0, 1) > 0
	button.auraInstanceID = nil
	button.previewSpell = spellID
	button.slot = filter == "TEMP" and index or nil
	button.filter = filter
	button.isDebuff = isDebuff
	button.isPlayer = isPlayer
	if button.cd then button.cd:Hide() end
	SetOverlay(element, button, "Magic", false)
	if(button.icon) then button.icon:SetTexture(C_Spell.GetSpellTexture(spellID)) end
	if(button.count) then button.count:SetText(index > 1 and index or "") end
	ShowButton(element, unit, button, isDebuff, isPlayer)
end

-- a weapon enchant (slot 16 or 17)
local function updateWeapon(element, slot, position)
	local button = ButtonAt(element, false, position)
	local data = weapon[slot]
	button.auraInstanceID = nil
	button.previewSpell = nil
	button.slot = slot
	button.filter = "TEMP"
	button.isDebuff = false
	button.isPlayer = true
	if button.cd then
		if data.ends and data.duration and data.duration > 0 and (element.timer == "all" or element.timer == "self") then
			button.cd:SetHideCountdownNumbers(element.disableBCC)
			button.cd.noCooldownCount = element.disableOCC
			button.cd:SetCooldown(data.ends - data.duration, data.duration)
			button.cd:Show()
		else
			button.cd:Hide()
		end
	end
	SetOverlay(element, button, nil, false)
	if(button.icon) then button.icon:SetTexture(GetInventoryItemTexture("player", slot)) end
	if(button.count) then button.count:SetText((data.charges or 0) > 1 and data.charges or "") end
	ShowButton(element, "player", button, false, true)
end

local function IsOwn(unit, auraInstanceID, filter)
	return not C_UnitAuras.IsAuraFilteredOutByInstanceID(unit, auraInstanceID, filter .. "|PLAYER")
end

local function UpdateAuras(self, event, unit)
	if(self.unit ~= unit) then return end
	local element = self.SimpleAuras
	if not element then return end

	if(element.PreUpdate) then element:PreUpdate(unit) end

	local buffs = element.buffFrame
	local currentSlot = 1
	local filter = "HELPFUL"..(element.buffFilter == 3 and (UnitCanAssist("player", unit) or not UnitIsVisible(unit)) and "|RAID" or "")
	if element.buffs then
		if element.forceShow then
			for i = 1, (element.maxBuffs or 32) do
				updatePreview(element, unit, i, currentSlot, "HELPFUL", false)
				currentSlot = currentSlot + 1
			end
		else
			local ids = C_UnitAuras.GetUnitAuraInstanceIDs(unit, filter) or {}
			for _, id in ipairs(ids) do
				if currentSlot > (element.maxBuffs or 32) then break end
				local own = IsOwn(unit, id, filter)
				if element.buffFilter ~= 2 or own then
					updateAura(element, unit, id, currentSlot, filter, false, own)
					currentSlot = currentSlot + 1
				end
			end
		end
	end

	if element.weapons and unit == "player" then
		for _, slot in ipairs({ 16, 17 }) do
			if weapon[slot].ends then
				updateWeapon(element, slot, currentSlot)
				currentSlot = currentSlot + 1
			elseif element.forceShow then
				updatePreview(element, unit, slot, currentSlot, "TEMP", false)
				currentSlot = currentSlot + 1
			end
		end
	end

	while buffs[currentSlot] do
		buffs[currentSlot]:Hide()
		currentSlot = currentSlot + 1
	end

	local debuffs = element.debuffFrame
	currentSlot = 1
	filter = "HARMFUL"..(element.debuffFilter == 3 and "|RAID" or "")
	if element.debuffs then
		if element.forceShow then
			for i = 1, (element.maxDebuffs or 40) do
				updatePreview(element, unit, i, currentSlot, "HARMFUL", true)
				currentSlot = currentSlot + 1
			end
		else
			local ids = C_UnitAuras.GetUnitAuraInstanceIDs(unit, filter) or {}
			for _, id in ipairs(ids) do
				if currentSlot > (element.maxDebuffs or 40) then break end
				local own = IsOwn(unit, id, filter)
				if element.debuffFilter ~= 2 or own then
					updateAura(element, unit, id, currentSlot, filter, true, own)
					currentSlot = currentSlot + 1
				end
			end
		end
	end

	while debuffs[currentSlot] do
		debuffs[currentSlot]:Hide()
		currentSlot = currentSlot + 1
	end

	if(element.PostUpdate) then element:PostUpdate(unit) end
end

local function Update(self, event, unit)
	if self.unit ~= unit then return end
	
	if self.SimpleAuras.forceShow and event == "OnUpdate" then return end
	
	UpdateAuras(self, event, unit)
	
	local element = self.SimpleAuras
	local frameWidth = self:GetWidth() - 2
	local frameHeight, rowHeight = 1, 0
	local button, firstButton, lastButton, rowLenght, buttonSize
	local buffOffset, debuffOffset = 0, 0
	
	if element.wrapBuffSide == "LEFT" then
		if element.wrapBuff > 1 then
			buffOffset = -((element.wrapBuff - 1) * frameWidth)
		else
			buffOffset = frameWidth * (1 - element.wrapBuff)
		end
	end
	if element.wrapDebuffSide == "LEFT" then
		if element.wrapDebuff > 1 then
			debuffOffset = -((element.wrapDebuff - 1) * frameWidth)
		else
			debuffOffset = frameWidth * (1 - element.wrapDebuff)
		end
	end
	
	local buffs = element.buffFrame
	
	buffs:ClearAllPoints()
	if element.buffs or element.weapons then
		if element.buffAnchor == "BOTTOM" then
			buffs:SetPoint("TOP", element, "BOTTOM", 1 + buffOffset, -1)
			for i=1, buffs.createdIcons do
				button = buffs[i]
				button:EnableMouse(true)
				buttonSize = button:GetWidth()
				if not button:IsVisible() then break end
				button:ClearAllPoints()
				if i == 1 then
					button:SetPoint("TOPLEFT", buffs, "TOPLEFT")
					rowLenght = buttonSize
					rowHeight = buttonSize
					firstButton = button
				elseif (rowLenght + buttonSize + element.spacing) > (frameWidth * element.wrapBuff) then
					rowLenght = buttonSize
					button:SetPoint("TOPLEFT", firstButton, "TOPLEFT", 0, (-(element.spacing)-rowHeight))
					firstButton = button
					frameHeight = frameHeight + element.spacing + rowHeight
					rowHeight = buttonSize
				else
					button:SetPoint("TOPLEFT", lastButton, "TOPRIGHT", element.spacing, 0)
					rowLenght = rowLenght + buttonSize + element.spacing
					rowHeight = math.max(rowHeight, buttonSize)
				end
				lastButton = button
			end
			frameHeight = frameHeight + rowHeight
		elseif element.buffAnchor == "TOP" then
			buffs:SetPoint("BOTTOM", element, "TOP", 1 + buffOffset, 1)
			for i=1, buffs.createdIcons do
				button = buffs[i]
				button:EnableMouse(true)
				if not button:IsVisible() then break end
				buttonSize = button:GetWidth()
				button:ClearAllPoints()
				if i == 1 then
					button:SetPoint("BOTTOMLEFT", buffs, "BOTTOMLEFT")
					rowLenght = buttonSize
					rowHeight = buttonSize
					firstButton = button
				elseif (rowLenght + buttonSize + element.spacing) > (frameWidth * element.wrapBuff) then
					rowLenght = buttonSize
					button:SetPoint("BOTTOMLEFT", firstButton, "BOTTOMLEFT", 0, (element.spacing+rowHeight))
					firstButton = button
					frameHeight = frameHeight + element.spacing + rowHeight
					rowHeight = buttonSize
				else
					button:SetPoint("BOTTOMLEFT", lastButton, "BOTTOMRIGHT", element.spacing, 0)
					rowLenght = rowLenght + buttonSize + element.spacing
					rowHeight = math.max(rowHeight, buttonSize)
				end
				lastButton = button
			end
			frameHeight = frameHeight + rowHeight
		elseif element.buffAnchor == "LEFT" then
			buffs:SetPoint("BOTTOMRIGHT", element, "LEFT", -1, 0.5)
			for i=1, buffs.createdIcons do
				button = buffs[i]
				button:EnableMouse(true)
				if not button:IsVisible() then break end
				buttonSize = button:GetWidth()
				button:ClearAllPoints()
				if i == 1 then
					button:SetPoint("BOTTOMRIGHT", buffs, "BOTTOMRIGHT")
					rowLenght = buttonSize
					rowHeight = buttonSize
					firstButton = button
				elseif (rowLenght + buttonSize + element.spacing) > (frameWidth * element.wrapBuff) then
					rowLenght = buttonSize
					button:SetPoint("BOTTOMRIGHT", firstButton, "BOTTOMRIGHT", 0, (element.spacing+rowHeight))
					firstButton = button
					frameHeight = frameHeight + element.spacing + rowHeight
					rowHeight = buttonSize
				else
					button:SetPoint("BOTTOMRIGHT", lastButton, "BOTTOMLEFT", -(element.spacing), 0)
					rowLenght = rowLenght + buttonSize + element.spacing
					rowHeight = math.max(rowHeight, buttonSize)
				end
				lastButton = button
			end
			frameHeight = frameHeight + rowHeight
		elseif element.buffAnchor == "RIGHT" then
			buffs:SetPoint("BOTTOMLEFT", element, "RIGHT", 1, 0.5)
			for i=1, buffs.createdIcons do
				button = buffs[i]
				button:EnableMouse(true)
				if not button:IsVisible() then break end
				buttonSize = button:GetWidth()
				button:ClearAllPoints()
				if i == 1 then
					button:SetPoint("BOTTOMLEFT", buffs, "BOTTOMLEFT")
					rowLenght = buttonSize
					rowHeight = buttonSize
					firstButton = button
				elseif (rowLenght + buttonSize + element.spacing) > (frameWidth * element.wrapBuff) then
					rowLenght = buttonSize
					button:SetPoint("BOTTOMLEFT", firstButton, "BOTTOMLEFT", 0, (element.spacing+rowHeight))
					firstButton = button
					frameHeight = frameHeight + element.spacing + rowHeight
					rowHeight = buttonSize
				else
					button:SetPoint("BOTTOMLEFT", lastButton, "BOTTOMRIGHT", element.spacing, 0)
					rowLenght = rowLenght + buttonSize + element.spacing
					rowHeight = math.max(rowHeight, buttonSize)
				end
				lastButton = button
			end
			frameHeight = frameHeight + rowHeight
		elseif element.buffAnchor == "INFRAME" then
			frameHeight = self:GetHeight() / 2
			for i=1, buffs.createdIcons do
				button = buffs[i]
				button:EnableMouse(false)
				if not button:IsVisible() then break end
				button:ClearAllPoints()
				if i == 1 then
					button:SetPoint("TOPLEFT", element, "TOPLEFT", 1, -1 + (element.buffOffset or 0))
					rowLenght = element.buffSize + element.spacing
					firstButton = button
				elseif (rowLenght + element.buffSize) <= frameWidth then
					rowLenght = rowLenght + element.buffSize + element.spacing
					button:SetPoint("LEFT", firstButton, "RIGHT", element.spacing, 0)
					firstButton = button
				else
					button:Hide()
				end
			end
		else
			frameHeight = self:GetHeight() / 2
			for i=1, buffs.createdIcons do
				button = buffs[i]
				button:EnableMouse(false)
				if not button:IsVisible() then break end
				button:ClearAllPoints()
				if i == 1 then
					button:SetPoint("BOTTOMLEFT", element, "LEFT", 1, (element.buffOffset or 0))
					rowLenght = element.buffSize + element.spacing
					firstButton = button
				elseif (rowLenght + element.buffSize) <= frameWidth then
					rowLenght = rowLenght + element.buffSize + element.spacing
					button:SetPoint("BOTTOMLEFT", firstButton, "BOTTOMRIGHT", element.spacing, 0)
					firstButton = button
				else
					button:Hide()
				end
			end
		end
	end
	buffs:SetSize(frameWidth, frameHeight)
	
	local debuffs = element.debuffFrame
	local anchorFrame = (element.buffs or element.weapons) and element.buffAnchor == element.debuffAnchor and buffs or element
	local offset = element.buffAnchor ~= element.debuffAnchor and 1 or 0
	frameHeight = 1
	rowHeight = 0
	
	debuffs:ClearAllPoints()
	if element.debuffs then
		if element.debuffAnchor == "BOTTOM" then
			debuffs:SetPoint("TOP", anchorFrame, "BOTTOM", offset + debuffOffset , -1)
			for i=1, debuffs.createdIcons do
				button = debuffs[i]
				button:EnableMouse(true)
				if not button:IsVisible() then break end
				buttonSize = button:GetWidth()
				button:ClearAllPoints()
				if i == 1 then
					button:SetPoint("TOPLEFT", debuffs, "TOPLEFT")
					rowLenght = buttonSize
					rowHeight = buttonSize
					firstButton = button
				elseif (rowLenght + buttonSize + element.spacing) > (frameWidth * element.wrapDebuff) then
					rowLenght = buttonSize
					button:SetPoint("TOPLEFT", firstButton, "TOPLEFT", 0, (-(element.spacing)-rowHeight))
					firstButton = button
					frameHeight = frameHeight + element.spacing + rowHeight
					rowHeight = buttonSize
				else
					button:SetPoint("TOPLEFT", lastButton, "TOPRIGHT", element.spacing, 0)
					rowLenght = rowLenght + buttonSize + element.spacing
					rowHeight = math.max(rowHeight, buttonSize)
				end
				lastButton = button
			end
			frameHeight = frameHeight + rowHeight
		elseif element.debuffAnchor == "TOP" then
			debuffs:SetPoint("BOTTOM", anchorFrame, "TOP", offset + debuffOffset , 1)
			for i=1, debuffs.createdIcons do
				button = debuffs[i]
				button:EnableMouse(true)
				if not button:IsVisible() then break end
				buttonSize = button:GetWidth()
				button:ClearAllPoints()
				if i == 1 then
					button:SetPoint("BOTTOMLEFT", debuffs, "BOTTOMLEFT")
					rowLenght = buttonSize
					rowHeight = buttonSize
					firstButton = button
				elseif (rowLenght + buttonSize + element.spacing) > (frameWidth * element.wrapDebuff) then
					rowLenght = buttonSize
					button:SetPoint("BOTTOMLEFT", firstButton, "BOTTOMLEFT", 0, (element.spacing+rowHeight))
					firstButton = button
					frameHeight = frameHeight + element.spacing + rowHeight
					rowHeight = buttonSize
				else
					button:SetPoint("BOTTOMLEFT", lastButton, "BOTTOMRIGHT", element.spacing, 0)
					rowLenght = rowLenght + buttonSize + element.spacing
					rowHeight = math.max(rowHeight, buttonSize)
				end
				lastButton = button
			end
			frameHeight = frameHeight + rowHeight
		elseif element.debuffAnchor == "LEFT" then
			debuffs:SetPoint("TOPRIGHT", element, "LEFT", -1, -0.5)
			for i=1, debuffs.createdIcons do
				button = debuffs[i]
				button:EnableMouse(true)
				if not button:IsVisible() then break end
				buttonSize = button:GetWidth()
				button:ClearAllPoints()
				if i == 1 then
					button:SetPoint("TOPRIGHT", debuffs, "TOPRIGHT")
					rowLenght = buttonSize
					rowHeight = buttonSize
					firstButton = button
				elseif (rowLenght + buttonSize + element.spacing) > (frameWidth * element.wrapDebuff) then
					rowLenght = buttonSize
					button:SetPoint("TOPRIGHT", firstButton, "TOPRIGHT", 0, (-(element.spacing)-rowHeight))
					firstButton = button
					frameHeight = frameHeight + element.spacing + rowHeight
					rowHeight = buttonSize
				else
					button:SetPoint("TOPRIGHT", lastButton, "TOPLEFT", -(element.spacing), 0)
					rowLenght = rowLenght + buttonSize + element.spacing
					rowHeight = math.max(rowHeight, buttonSize)
				end
				lastButton = button
			end
			frameHeight = frameHeight + rowHeight
		elseif element.debuffAnchor == "RIGHT" then
			debuffs:SetPoint("TOPLEFT", element, "RIGHT", 1, -0.5)
			for i=1, debuffs.createdIcons do
				button = debuffs[i]
				button:EnableMouse(true)
				if not button:IsVisible() then break end
				buttonSize = button:GetWidth()
				button:ClearAllPoints()
				if i == 1 then
					button:SetPoint("TOPLEFT", debuffs, "TOPLEFT")
					rowLenght = buttonSize
					rowHeight = buttonSize
					firstButton = button
				elseif (rowLenght + buttonSize + element.spacing) > (frameWidth * element.wrapDebuff) then
					rowLenght = buttonSize
					button:SetPoint("TOPLEFT", firstButton, "TOPLEFT", 0, (-(element.spacing)-rowHeight))
					firstButton = button
					frameHeight = frameHeight + element.spacing + rowHeight
					rowHeight = buttonSize
				else
					button:SetPoint("TOPLEFT", lastButton, "TOPRIGHT", element.spacing, 0)
					rowLenght = rowLenght + buttonSize + element.spacing
					rowHeight = math.max(rowHeight, buttonSize)
				end
				lastButton = button
			end
			frameHeight = frameHeight + rowHeight
		elseif element.debuffAnchor == "INFRAME" then
			for i=1, debuffs.createdIcons do
				button = debuffs[i]
				button:EnableMouse(false)
				if not button:IsVisible() then break end
				button:ClearAllPoints()
				if i == 1 then
					button:SetPoint("BOTTOMLEFT", element, "BOTTOMLEFT", 1, 1 + (element.debuffOffset or 0))
					rowLenght = element.debuffSize + element.spacing
					firstButton = button
				elseif (rowLenght + element.debuffSize) <= frameWidth then
					rowLenght = rowLenght + element.debuffSize + element.spacing
					button:SetPoint("LEFT", firstButton, "RIGHT", element.spacing, 0)
					firstButton = button
				else
					button:Hide()
				end
			end
		else
			for i=1, debuffs.createdIcons do
				button = debuffs[i]
				button:EnableMouse(false)
				if not button:IsVisible() then break end
				button:ClearAllPoints()
				if i == 1 then
					button:SetPoint("TOPLEFT", element, "LEFT", 1, (element.debuffOffset or 0))
					rowLenght = element.debuffSize + element.spacing
					firstButton = button
				elseif (rowLenght + element.debuffSize) <= frameWidth then
					rowLenght = rowLenght + element.debuffSize + element.spacing
					button:SetPoint("TOPLEFT", firstButton, "TOPRIGHT", element.spacing, 0)
					firstButton = button
				else
					button:Hide()
				end
			end
		end
	end
	debuffs:SetSize(frameWidth, frameHeight)
end


local function ForceUpdate(element)
	return Update(element.__owner, 'ForceUpdate', element.__owner.unit)
end

local playerFrames = {}

local function ReadWeapons()
	weaponWatchTimer = nil
	for slot, weaponSlot in pairs({ [16] = Enum.WeaponSlot and Enum.WeaponSlot.MainHand or 0, [17] = Enum.WeaponSlot and Enum.WeaponSlot.OffHand or 1 }) do
		local data = weapon[slot]
		local info
		local list = C_Item and C_Item.GetWeaponEnchantInfo and C_Item.GetWeaponEnchantInfo(weaponSlot)
		for _, enchant in ipairs(list or {}) do
			if enchant.hasEnchant then info = enchant break end
		end
		if info and Known(info.timeLeft) then
			data.ends = GetTime() + (info.timeLeft / 1000)
			data.duration = weaponEnchantData[info.enchantID] or 3600
			data.charges = Known(info.charges) and info.charges or 0
		else
			data.ends, data.duration, data.charges = nil, nil, nil
		end
	end
end

local function UpdateWeaponEnchants()
	ReadWeapons()
	for _, frame in pairs(playerFrames) do
		Update(frame, "UNIT_AURA", "player")
	end
end

local function SetWeaponUpdateTimer(self, event, unit)
	if unit ~= "player" then return end
	if not weaponWatchTimer then
		weaponWatchTimer = true
		C_Timer.After(1, UpdateWeaponEnchants)
	end
end

local function OnSizeChanged(self)
	local frame = self:GetParent()
	Update(frame, "OnSizeChanged", frame.unit)
end

local function Enable(self)
	if self.SimpleAuras then
		local element = self.SimpleAuras
		element.__owner = self
		element.ForceUpdate = ForceUpdate

		if(not pcall(self.GetCenter, self)) then
			element.tooltipAnchor = "ANCHOR_CURSOR"
		else
			element.tooltipAnchor = element.tooltipAnchor or 'ANCHOR_BOTTOMRIGHT'
		end

		self:RegisterEvent("UNIT_AURA", Update)

		if self.unit == "player" and not self.__eventless then
			playerFrames[self] = self
			self:RegisterEvent("UNIT_INVENTORY_CHANGED", SetWeaponUpdateTimer)
			ReadWeapons()
		end

		element.buffFrame = element.buffFrame or CreateFrame("Frame", nil, element)
		element.buffFrame.createdIcons = element.buffFrame.createdIcons or 0
		element.debuffFrame = element.debuffFrame or CreateFrame("Frame", nil, element)
		element.debuffFrame.createdIcons = element.debuffFrame.createdIcons or 0

		element:Show()
		element:SetScript("OnSizeChanged", OnSizeChanged)

		return true
	end
end

local function Disable(self)
	if(self.SimpleAuras) then
		self:UnregisterEvent("UNIT_AURA", Update)
		self:UnregisterEvent("UNIT_INVENTORY_CHANGED", SetWeaponUpdateTimer)
		playerFrames[self] = nil
		self.SimpleAuras:Hide()
	end
end

oUF:AddElement("SimpleAuras", Update, Enable, Disable)
