-- The global tables the WoW Forever client's UI code makes as it starts, as its code writes them (tables), the
-- texts it sets its capital globals to (texts: BNET_CLIENT_WOW = "WoW"), and the colors of its database its code
-- reads (dbcolors: each a Color, NAME_CODE its markup; their values are not in its files): made by
-- make_forever_tables.py (forever_tree/Interface/AddOns). The mock builds a table from its source when it is read.
return {
tables = {
["ACTION_HIGHLIGHT_MARKS"] = [==[{ }]==],
["ALT_POWER_BAR_PAIR_DISPLAY_INFO"] = [==[{
	DRUID = {
		[Enum.PowerType.LunarPower] = { powerType = Enum.PowerType.Mana, powerName = "MANA" },
	},
	PRIEST = {
		[Enum.PowerType.Insanity] = { powerType = Enum.PowerType.Mana, powerName = "MANA" },
	},
	SHAMAN = {
		[Enum.PowerType.Maelstrom] = { powerType = Enum.PowerType.Mana, powerName = "MANA" },
	},
	TRAVELER = {
		[Enum.PowerType.Mana] = { powerType = Enum.PowerType.Energy, powerName = "ENERGY" },
	},
}]==],
["ALT_POWER_BAR_PLAYER_SIZES"] = [==[{	--Everything else is scaled off of this
	[ALT_POWER_TYPE_HORIZONTAL]		= {x = 256, y = 64},
	[ALT_POWER_TYPE_VERTICAL]		= {x = 64, y = 128},
	[ALT_POWER_TYPE_CIRCULAR]		= {x = 128, y = 128},
	[ALT_POWER_TYPE_PILL]			= {x = 32, y = 64},	--This is the size of a single pill.
	[ALT_POWER_TYPE_COUNTER]		= {x = 32, y = 32},
	doubleCircular					= {x = 256, y = 256}, --Override for task 55676
}]==],
["ANIMAL_FORMS"] = [==[{
	[DRUID_CAT_FORM] = {actorTag = "druid-cat-form"};
	[DRUID_TREE_FORM] = {actorTag = "animal-form"};
	[DRUID_TRAVEL_FORM] = {actorTag = "druid-travel-form"};
	[DRUID_ACQUATIC_FORM] = {actorTag = "druid-acquatic-form"};
	[DRUID_BEAR_FORM] = {actorTag = "druid-bear-form"};
	[SHAMAN_GHOST_WOLF_FORM] = {actorTag = "animal-form"};
	[DRUID_FLIGHT_FORM] = {actorTag = "druid-flight-form"};
	[DRUID_MOONKIN_FORM_1] = {actorTag = "druid-moonkin-form"};
	[DRUID_MOONKIN_FORM_2] = {actorTag = "druid-moonkin-form"};
}]==],
["AUCTION_HOUSE_ITEM_QUALITY_ICON_BORDER_ATLASES"] = [==[{
	[Enum.ItemQuality.Poor] = "auctionhouse-itemicon-border-gray",
	[Enum.ItemQuality.Common] = "auctionhouse-itemicon-border-white",
	[Enum.ItemQuality.Uncommon] = "auctionhouse-itemicon-border-green",
	[Enum.ItemQuality.Rare] = "auctionhouse-itemicon-border-blue",
	[Enum.ItemQuality.Epic] = "auctionhouse-itemicon-border-purple",
	[Enum.ItemQuality.Legendary] = "auctionhouse-itemicon-border-orange",
	[Enum.ItemQuality.Artifact] = "auctionhouse-itemicon-border-artifact",
	[Enum.ItemQuality.Heirloom] = "auctionhouse-itemicon-border-account",
	[Enum.ItemQuality.WoWToken] = "auctionhouse-itemicon-border-account"
}]==],
["AUTOCOMPLETE_COLOR_KEYS"] = [==[{
	[Enum.AutoCompletePriority.Other]  		= {key=NORMAL_FONT_COLOR_CODE, text="" },
	[Enum.AutoCompletePriority.Interacted] 	= {key="WHISPER", text=AUTOCOMPLETE_LABEL_INTERACTED },
	[Enum.AutoCompletePriority.InGroup] 	= {key="PARTY", text=AUTOCOMPLETE_LABEL_GROUP },
	[Enum.AutoCompletePriority.Guild]		= {key="GUILD", text=AUTOCOMPLETE_LABEL_GUILD },
	[Enum.AutoCompletePriority.Friend] 		= {key="BN_WHISPER", text=AUTOCOMPLETE_LABEL_FRIEND },
	[Enum.AutoCompletePriority.AccountCharacter] = {key=NORMAL_FONT_COLOR_CODE, text="" },
	[Enum.AutoCompletePriority.AccountCharacterSameRealm] = {key=NORMAL_FONT_COLOR_CODE, text=""},
}]==],
["AUTOCOMPLETE_LIST"] = [==[{}]==],
["AUTOCOMPLETE_LIST_TEMPLATES"] = [==[{
	ALL = {
		include = AUTOCOMPLETE_FLAG_ALL,
		exclude = AUTOCOMPLETE_FLAG_NONE,
	},
	ALL_OTHERS = {
		include = AUTOCOMPLETE_FLAG_ALL,
		exclude = Enum.AutoCompleteEntryFlag.AccountCharacter,
	},
	ALL_OTHER_CHARS = {
		include = AUTOCOMPLETE_FLAG_ALL,
		exclude = bit.bor(Enum.AutoCompleteEntryFlag.AccountCharacter, Enum.AutoCompleteEntryFlag.Bnet),
	},
	ALL_CHARS = {
		include = AUTOCOMPLETE_FLAG_ALL,
		exclude = Enum.AutoCompleteEntryFlag.Bnet,
	},
	FRIENDLY_CHARS = {
		include = bit.bor(Enum.AutoCompleteEntryFlag.InGuild, Enum.AutoCompleteEntryFlag.Friend, Enum.AutoCompleteEntryFlag.AccountCharacter),
		exclude = AUTOCOMPLETE_FLAG_NONE,
	},
	ONLINE = {
		include = Enum.AutoCompleteEntryFlag.Online,
		exclude = AUTOCOMPLETE_FLAG_NONE,
	},
	ONLINE_NOT_BNET = {
		include = Enum.AutoCompleteEntryFlag.Online,
		exclude = Enum.AutoCompleteEntryFlag.Bnet,
	},
	ONLINE_NOT_IN_GROUP = {
		include = Enum.AutoCompleteEntryFlag.Online,
		exclude = bit.bor(Enum.AutoCompleteEntryFlag.InGroup, Enum.AutoCompleteEntryFlag.Bnet),
	},
	ONLINE_NOT_IN_GUILD = {
		include = Enum.AutoCompleteEntryFlag.Online,
		exclude = bit.bor(Enum.AutoCompleteEntryFlag.InGuild, Enum.AutoCompleteEntryFlag.Bnet),
	},
	NOT_FRIEND = {
		include = AUTOCOMPLETE_FLAG_ALL,
		exclude = bit.bor(Enum.AutoCompleteEntryFlag.Friend, Enum.AutoCompleteEntryFlag.Bnet, Enum.AutoCompleteEntryFlag.AccountCharacter);
	},
	IN_GROUP = {
		include = Enum.AutoCompleteEntryFlag.InGroup,
		exclude = Enum.AutoCompleteEntryFlag.Bnet,
	},
	IN_GUILD = {
		include = Enum.AutoCompleteEntryFlag.InGuild,
		exclude = Enum.AutoCompleteEntryFlag.Bnet,
	},
	FRIEND = {
		include = Enum.AutoCompleteEntryFlag.Friend,
		exclude = Enum.AutoCompleteEntryFlag.Bnet,
	},
	FRIEND_NOT_GUILD = {
		include = Enum.AutoCompleteEntryFlag.Friend,
		exclude = bit.bor(Enum.AutoCompleteEntryFlag.InGuild, Enum.AutoCompleteEntryFlag.Bnet),
	},
	FRIEND_AND_GUILD = {
		include = bit.bor(Enum.AutoCompleteEntryFlag.Friend, Enum.AutoCompleteEntryFlag.InGuild),
		exclude = Enum.AutoCompleteEntryFlag.Bnet,
	},
	KNOWN = {
		include = bit.bor(Enum.AutoCompleteEntryFlag.InGroup, Enum.AutoCompleteEntryFlag.InGuild,
						Enum.AutoCompleteEntryFlag.Friend, Enum.AutoCompleteEntryFlag.InteractedWith),
		exclude = Enum.AutoCompleteEntryFlag.Bnet
	},
	KNOWN_NOT_GUILD = {
		include = bit.bor(Enum.AutoCompleteEntryFlag.InGroup, Enum.AutoCompleteEntryFlag.Friend, Enum.AutoCompleteEntryFlag.InteractedWith),
		exclude = bit.bor(Enum.AutoCompleteEntryFlag.Bnet, Enum.AutoCompleteEntryFlag.InGuild),
	},
	BNET_NOT_IN_PARTY = {
		include = Enum.AutoCompleteEntryFlag.Bnet,
		exclude = Enum.AutoCompleteEntryFlag.InGroup,
	},
	ALL_BNET = {
		include = Enum.AutoCompleteEntryFlag.Bnet,
		exclude = AUTOCOMPLETE_FLAG_NONE,
	},
}]==],
["AccessibilityOverrides"] = [==[{}]==],
["AccessibilitySettingsPreviewMixin"] = [==[{ }]==],
["AccumulatorMixin"] = [==[{}]==],
["AchievementDisplayMixin"] = [==[{}]==],
["AchievementDisplayOverviewBulletMixin"] = [==[{}]==],
["AchievementMicroButtonMixin"] = [==[{}]==],
["AchievementUtil"] = [==[{}]==],
["ActionBarActionButtonMixin"] = [==[{}]==],
["ActionBarActionEventsFrameMixin"] = [==[{}]==],
["ActionBarButtonAssistedCombatRotationFrameMixin"] = [==[{ }]==],
["ActionBarButtonEventsFrameMixin"] = [==[{}]==],
["ActionBarButtonMixin"] = [==[{}]==],
["ActionBarButtonRangeCheckFrameMixin"] = [==[{}]==],
["ActionBarButtonUpdateFrameMixin"] = [==[{}]==],
["ActionBarButtonUsableWatcherFrameMixin"] = [==[{}]==],
["ActionBarMixin"] = [==[{}]==],
["ActionBarOverlayGlowAnimInMixin"] = [==[{}]==],
["ActionBarsOverrides"] = [==[{}]==],
["ActionButtonCastingAnimFrameMixin"] = [==[{ }]==],
["ActionButtonCastingAnimationFillMixin"] = [==[{ }]==],
["ActionButtonCastingFinishAnimMixin"] = [==[{ }]==],
["ActionButtonCooldownFlashAnimMixin"] = [==[{ }]==],
["ActionButtonCooldownFlashMixin"] = [==[{ }]==],
["ActionButtonInterruptAnimInMixin"] = [==[{}]==],
["ActionButtonInterruptFrameMixin"] = [==[{ }]==],
["ActionButtonSpellAlertManager"] = [==[{
	activeAlerts = { };		-- tracks which buttons have alerts
	SpellAlertType = EnumUtil.MakeEnum(
		"Default",
		"AssistedCombatRotation"
	);
}]==],
["ActionButtonSpellAlertMixin"] = [==[{}]==],
["ActionButtonTargetReticleFrameMixin"] = [==[{ }]==],
["ActionButtonTextOverlayContainerMixin"] = [==[{}]==],
["ActionButtonUtil"] = [==[{}]==],
["ActionStatusMixin"] = [==[{}]==],
["ActivitiesCategoryData"] = [==[{ "Dungeon", "Raid" }]==],
["AddFriendCloseButtonMixin"] = [==[{}]==],
["AddFriendEntryFrameInfoButtonMixin"] = [==[{}]==],
["AddFriendFrameMixin"] = [==[{}]==],
["AddFriendIconHolderMixin"] = [==[{}]==],
["AddOnUtil"] = [==[{}]==],
["AddonCategoryCollapseExpandMixin"] = [==[{}]==],
["AddonDialogMixin"] = [==[{ }]==],
["AddonListMixin"] = [==[{ }]==],
["AddonListNodeMixin"] = [==[{ }]==],
["AdventureGuideUtil"] = [==[{}]==],
["AdventuresLevelPortraitMixin"] = [==[{}]==],
["AlertContainerMixin"] = [==[{}]==],
["AlertFrameMixin"] = [==[{}]==],
["AlphaHighlightButtonMixin"] = [==[{}]==],
["AlternatePowerBarBaseMixin"] = [==[{}]==],
["AlternatePowerBarMixin"] = [==[{}]==],
["AnchorMixin"] = [==[{}]==],
["AnchorUtil"] = [==[{}]==],
["AnimTransitionMixin"] = [==[{}]==],
["AnimTransitionMixinTransitionType"] = [==[{
	SlideLeft = 1,
	SlideRight = 2,
	SlideTop = 3,
	SlideBottom = 4,
}]==],
["AnimateWhileShownMixin"] = [==[{ }]==],
["AnimatedHealthLossMixin"] = [==[{}]==],
["AnimatedNumericFontStringMixin"] = [==[{}]==],
["AnimatedShineMixin"] = [==[{}]==],
["AnimatedStatusBarMixin"] = [==[{}]==],
["ArachnophobiaMixin"] = [==[{}]==],
["ArcheologyDigsiteProgressBarAnimOutAndTriggerToastMixin"] = [==[{}]==],
["ArcheologyDigsiteProgressBarAnimOutMixin"] = [==[{}]==],
["ArcheologyDigsiteProgressBarFlashAnimInMixin"] = [==[{}]==],
["ArcheologyDigsiteProgressBarMixin"] = [==[{}]==],
["ArcheologyDigsiteProgressFillBarMixin"] = [==[{}]==],
["AreaPoiUtil"] = [==[{}]==],
["ArenaEnemyFramesContainerMixin"] = [==[{}]==],
["ArenaEnemyMatchFrameMixin"] = [==[{}]==],
["ArenaEnemyMatchFramesContainerMixin"] = [==[{}]==],
["ArenaEnemyPetFrameMixin"] = [==[{}]==],
["ArenaEnemyPrepFrameMixin"] = [==[{}]==],
["ArenaEnemyPrepFramesContainerMixin"] = [==[{}]==],
["ArenaUtil"] = [==[{}]==],
["ArtifactBarMixin"] = [==[{}]==],
["ArtifactLevelUpToastMixin"] = [==[{}]==],
["ArtifactTickMixin"] = [==[{ }]==],
["AssistedCombatManager"] = [==[{
	rotationSpells = { };
}]==],
["AsyncCallbackAPIType"] = [==[{
	ASYNC_QUEST = 1,
	ASYNC_ITEM = 2,
	ASYNC_SPELL = 3,
}]==],
["AsyncCallbackSystemMixin"] = [==[{}]==],
["AsyncRequests"] = [==[{}]==],
["AudioOverrides"] = [==[{}]==],
["AuraButtonBorderStyle"] = [==[{
	Atlas = Enum.CustomAuraButtonDispelTypeTextureStyle.BorderWithIcon,
	Color = Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset,
}]==],
["AuraButtonMixin"] = [==[{ }]==],
["AuraContainerInbound"] = [==[{}]==],
["AuraContainerMixin"] = [==[{}]==],
["AuraContainerWarningFaderMixin"] = [==[{}]==],
["AuraFrameEventListenerMixin"] = [==[{}]==],
["AuraFrameMixin"] = [==[{}]==],
["AuraUtil"] = [==[{}]==],
["AutoCastOverlayMixin"] = [==[{}]==],
["AutoCommitTraitFrameMixin"] = [==[{ }]==],
["AutoCommitTraitUtil"] = [==[{ }]==],
["AutoQuestPopupFlashFrameMixin"] = [==[{ }]==],
["AutoQuestPopupTrackerMixin"] = [==[{ }]==],
["AutoScalingFontStringMixin"] = [==[{ }]==],
["AzeriteBarMixin"] = [==[{}]==],
["AzeriteEmpoweredItemDataSource"] = [==[{}]==],
["AzeriteEmpoweredItemDataSourceMixin"] = [==[{}]==],
["AzeriteEssenceUtil"] = [==[{}]==],
["AzeriteIslandsToastAccumulatorMixin"] = [==[{}]==],
["AzeriteIslandsToastMixin"] = [==[{ }]==],
["AzeriteItemLevelUpToastMixin"] = [==[{}]==],
["AzeritePaperDollItemOverlayMixin"] = [==[{}]==],
["AzeriteUtil"] = [==[{}]==],
["BACKDROP_ACHIEVEMENTS_0_64"] = [==[{
	edgeFile = "Interface\\AchievementFrame\\UI-Achievement-WoodBorder",
	edgeSize = 64,
	tileEdge = true,
}]==],
["BACKDROP_ARENA_32_32"] = [==[{
	bgFile = "Interface\\CharacterFrame\\UI-Party-Background",
	edgeFile = "Interface\\ArenaEnemyFrame\\UI-Arena-Border",
	tile = true,
	tileEdge = true,
	tileSize = 32,
	edgeSize = 32,
	insets = { left = 32, right = 32, top = 32, bottom = 32 },
}]==],
["BACKDROP_CALLOUT_GLOW_0_16"] = [==[{
	edgeFile = "Interface\\TutorialFrame\\UI-TutorialFrame-CalloutGlow",
	edgeSize = 16,
	tileEdge = true,
}]==],
["BACKDROP_CALLOUT_GLOW_0_20"] = [==[{
	edgeFile = "Interface\\TutorialFrame\\UI-TutorialFrame-CalloutGlow",
	edgeSize = 20,
	tileEdge = true,
}]==],
["BACKDROP_CHARACTER_CREATE_TOOLTIP_32_32"] = [==[{
	bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
	edgeFile = "Interface\\Glues\\Common\\TextPanel-Border",
	tile = true,
	tileEdge = true,
	tileSize = 32,
	edgeSize = 32,
	insets = { left = 8, right = 4, top = 4, bottom = 8 },
}]==],
["BACKDROP_DARK_DIALOG_32_32"] = [==[{
	bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
	edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
	tile = true,
	tileEdge = true,
	tileSize = 32,
	edgeSize = 32,
	insets = { left = 11, right = 12, top = 12, bottom = 11 },
}]==],
["BACKDROP_DIALOG_32_32"] = [==[{
	bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
	edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
	tile = true,
	tileEdge = true,
	tileSize = 32,
	edgeSize = 32,
	insets = { left = 11, right = 12, top = 12, bottom = 11 },
}]==],
["BACKDROP_DIALOG_EDGE_32"] = [==[{
	edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
	tileEdge = true,
	edgeSize = 32,
}]==],
["BACKDROP_GOLD_DIALOG_32_32"] = [==[{
	bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
	edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
	tile = true,
	tileEdge = true,
	tileSize = 32,
	edgeSize = 32,
	insets = { left = 11, right = 12, top = 12, bottom = 11 },
}]==],
["BACKDROP_MISTS_CHARACTER_CREATE_TOOLTIP_32_32"] = [==[{
	bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
	tile = true,
	tileSize = 32,
	insets = { left = 10, right = 10, top = 10, bottom = 6 },
}]==],
["BACKDROP_PARTY_32_32"] = [==[{
	bgFile = "Interface\\CharacterFrame\\UI-Party-Background",
	edgeFile = "Interface\\CharacterFrame\\UI-Party-Border",
	tile = true,
	tileEdge = true,
	tileSize = 32,
	edgeSize = 32,
	insets = { left = 32, right = 32, top = 32, bottom = 32 },
}]==],
["BACKDROP_SLIDER_8_8"] = [==[{
	bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
	edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
	tile = true,
	tileEdge = true,
	tileSize = 8,
	edgeSize = 8,
	insets = { left = 3, right = 3, top = 6, bottom = 6 },
}]==],
["BACKDROP_TEXT_PANEL_0_16"] = [==[{
	edgeFile = "Interface\\Glues\\Common\\TextPanel-Border",
	tileEdge = true,
	edgeSize = 16,
}]==],
["BACKDROP_TOAST_12_12"] = [==[{
	bgFile = "Interface\\FriendsFrame\\UI-Toast-Background",
	edgeFile = "Interface\\FriendsFrame\\UI-Toast-Border",
	tile = true,
	tileEdge = true,
	tileSize = 12,
	edgeSize = 12,
	insets = { left = 5, right = 5, top = 5, bottom = 5 },
}]==],
["BACKDROP_TUTORIAL_16_16"] = [==[{
	bgFile = "Interface\\TutorialFrame\\TutorialFrameBackground",
	edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	tile = true,
	tileEdge = true,
	tileSize = 16,
	edgeSize = 16,
	insets = { left = 3, right = 5, top = 3, bottom = 5 },
}]==],
["BACKDROP_WATERMARK_DIALOG_0_16"] = [==[{
	edgeFile = "Interface\\DialogFrame\\UI-DialogBox-TestWatermark-Border",
	tileEdge = true,
	edgeSize = 16,
}]==],
["BACKDROP_WRATH_CHARACTER_CREATE_TOOLTIP_32_32"] = [==[{
	bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
	tile = true,
	tileSize = 32,
	insets = { left = 10, right = 0, top = 10, bottom = 6 },
}]==],
["BAG_FILTER_LABELS"] = [==[{
	[Enum.BagSlotFlags.ClassEquipment] = BAG_FILTER_EQUIPMENT,
	[Enum.BagSlotFlags.ClassConsumables] = BAG_FILTER_CONSUMABLES,
	[Enum.BagSlotFlags.ClassProfessionGoods] = BAG_FILTER_PROFESSION_GOODS,
	[Enum.BagSlotFlags.ClassJunk] = BAG_FILTER_JUNK,
	[Enum.BagSlotFlags.ClassQuestItems] = BAG_FILTER_QUEST_ITEMS,
	[Enum.BagSlotFlags.ClassReagents] = BAG_FILTER_REAGENTS,
}]==],
["BAG_ITEM_QUALITY_COLORS"] = [==[{
	[Enum.ItemQuality.Common] = COMMON_GRAY_COLOR,
	[Enum.ItemQuality.Uncommon] = UNCOMMON_GREEN_COLOR,
	[Enum.ItemQuality.Rare] = RARE_BLUE_COLOR,
	[Enum.ItemQuality.Epic] = EPIC_PURPLE_COLOR,
	[Enum.ItemQuality.Legendary] = LEGENDARY_ORANGE_COLOR,
	[Enum.ItemQuality.Artifact] = ARTIFACT_GOLD_COLOR,
	[Enum.ItemQuality.Heirloom] = HEIRLOOM_BLUE_COLOR,
	[Enum.ItemQuality.WoWToken] = HEIRLOOM_BLUE_COLOR
}]==],
["BASE_ENEMY_DODGE_CHANCE"] = [==[{
	[0] = 5.0;
	[1] = 5.5;
	[2] = 6.0;
	[3] = 6.5;
}]==],
["BASE_ENEMY_PARRY_CHANCE"] = [==[{
	[0] = -1.5;
	[1] = 0.0;
	[2] = 1.5;
	[3] = 3.0;
}]==],
["BASE_MISS_CHANCE_PHYSICAL"] = [==[{
	[0] = -4.5;
	[1] = -3.0;
	[2] = -1.5;
	[3] = 0.0;
}]==],
["BASE_MISS_CHANCE_SPELL"] = [==[{
	[0] = -9.0;
	[1] = -6.0;
	[2] = -3.0;
	[3] = 0.0;
}]==],
["BATTLEFIELD_TIMER_THRESHOLDS"] = [==[{600, 300, 60, 15}]==],
["BLACK_LISTED_MESSAGE_TYPES"] = [==[{
	[LE_GAME_ERR_SPELL_FAILED_ANOTHER_IN_PROGRESS] = true,
}]==],
["BNToastMixin"] = [==[{}]==],
["BNetTimeAlertMixin"] = [==[{}]==],
["BackdropTemplateMixin"] = [==[{ }]==],
["BackpackCurrencyCheckboxMixin"] = [==[{}]==],
["BackpackTokenFrameMixin"] = [==[{}]==],
["BackpackTokenMixin"] = [==[{}]==],
["BagBarExpandToggleMixin"] = [==[{}]==],
["BagSlotItemFlyInMixin"] = [==[{}]==],
["BagTutorialHelpTipKeys"] = [==[{
	OpenBagsInfo = "OpenBagsInfo",
	ItemInfo = "ItemInfo"
}]==],
["BagTutorialQueue"] = [==[{}]==],
["BagsBarMixin"] = [==[{}]==],
["BankBagCostMoneyDisplayMixin"] = [==[{}]==],
["BankFrameMixin"] = [==[{}]==],
["BankFramePurchaseButtonMixin"] = [==[{}]==],
["BankItemButtonBagMixin"] = [==[{}]==],
["BankPanelCheckboxMixin"] = [==[{}]==],
["BankPanelItemButtonMixin"] = [==[{}]==],
["BankPanelSystemMixin"] = [==[{}]==],
["BankPanelTabCostMoneyDisplayMixin"] = [==[{}]==],
["BankPanelTabSettingsExpansionFilterDropdownMixin"] = [==[{}]==],
["BankTabDepositSettingsMenuMixin"] = [==[{}]==],
["BarDividerMixin"] = [==[{}]==],
["BaseActionButtonInfoMixin"] = [==[{}]==],
["BaseAuraFrameMixin"] = [==[{}]==],
["BaseBagSlotButtonMixin"] = [==[{}]==],
["BaseButtonTrayMixin"] = [==[{}]==],
["BaseContainerFrameMixin"] = [==[{}]==],
["BaseExpandableDialogMixin"] = [==[{}]==],
["BaseLayoutMixin"] = [==[{}]==],
["BaseNineSliceDialogMixin"] = [==[{}]==],
["BaseScrollBoxEvents"] = [==[CopyValuesAsKeys({
	"OnAllowScrollChanged",
	"OnSizeChanged",
	"OnScroll",
	"OnLayout",
})]==],
["BaseTextTimerMixin"] = [==[{}]==],
["BattleNetFriendPartyInviteRestrictionPriority"] = [==[{
	[BattleNetFriendPartyInviteRestrictionType.NoGameAccounts] = 0,
	[BattleNetFriendPartyInviteRestrictionType.Client] = 1,
	[BattleNetFriendPartyInviteRestrictionType.Leader] = 2,
	[BattleNetFriendPartyInviteRestrictionType.Faction] = 3,
	[BattleNetFriendPartyInviteRestrictionType.Realm] = 4,
	[BattleNetFriendPartyInviteRestrictionType.MissingRealmInfo] = 5,
	[BattleNetFriendPartyInviteRestrictionType.DifferentWowProject] = 6,
	[BattleNetFriendPartyInviteRestrictionType.WowProjectMainline] = 7,
	[BattleNetFriendPartyInviteRestrictionType.WowProjectClassic] = 8,
	[BattleNetFriendPartyInviteRestrictionType.Mobile] = 9,
	[BattleNetFriendPartyInviteRestrictionType.DifferentRegion] = 10,
	[BattleNetFriendPartyInviteRestrictionType.QuestSession] = 11,
	[BattleNetFriendPartyInviteRestrictionType.IncompatibleGameMode] = 12,
	-- If we can invite even one of their game accounts, that beats every reason the others can't be invited
	[BattleNetFriendPartyInviteRestrictionType.None] = 13,
}]==],
["BattleNetInviteFrameMixin"] = [==[{}]==],
["BattlegroundChatFiltersMixin"] = [==[{}]==],
["BenchmarkUtil"] = [==[{}]==],
["BindingUtil"] = [==[{}]==],
["BonusObjectiveTrackerProgressBarMixin"] = [==[{ }]==],
["BossTargetFrameContainerMixin"] = [==[{ }]==],
["BossTargetFrameMixin"] = [==[{}]==],
["BountyFrameMixin"] = [==[{}]==],
["BuffFramePrivateAuraAnchorMixin"] = [==[{}]==],
["BuilderSpender"] = [==[{}]==],
["BurstFlipbookAnimMixin"] = [==[{}]==],
["ButtonControllerMixin"] = [==[{}]==],
["ButtonStateBehaviorMixin"] = [==[{}]==],
["ButtonTrayUtil"] = [==[{}]==],
["ButtonWithDisableMixin"] = [==[{}]==],
["CALENDAR_FULLDATE_MONTH_NAMES"] = [==[{
	FULLDATE_MONTH_JANUARY,
	FULLDATE_MONTH_FEBRUARY,
	FULLDATE_MONTH_MARCH,
	FULLDATE_MONTH_APRIL,
	FULLDATE_MONTH_MAY,
	FULLDATE_MONTH_JUNE,
	FULLDATE_MONTH_JULY,
	FULLDATE_MONTH_AUGUST,
	FULLDATE_MONTH_SEPTEMBER,
	FULLDATE_MONTH_OCTOBER,
	FULLDATE_MONTH_NOVEMBER,
	FULLDATE_MONTH_DECEMBER,
}]==],
["CALENDAR_INVITESTATUS_INFO"] = [==[{
	["UNKNOWN"] = {
		name		= UNKNOWN,
		color		= NORMAL_FONT_COLOR,
	},
	[Enum.CalendarStatus.Confirmed] = {
		name		= CALENDAR_STATUS_CONFIRMED,
		color		= GREEN_FONT_COLOR,
	},
	[Enum.CalendarStatus.Available] = {
		name		= CALENDAR_STATUS_ACCEPTED,
		color		= GREEN_FONT_COLOR,
	},
	[Enum.CalendarStatus.Declined] = {
		name		= CALENDAR_STATUS_DECLINED,
		color		= RED_FONT_COLOR,
	},
	[Enum.CalendarStatus.Out] = {
		name		= CALENDAR_STATUS_OUT,
		color		= RED_FONT_COLOR,
	},
	[Enum.CalendarStatus.Standby] = {
		name		= CALENDAR_STATUS_STANDBY,
		color		= ORANGE_FONT_COLOR,
	},
	[Enum.CalendarStatus.Invited] = {
		name		= CALENDAR_STATUS_INVITED,
		color		= NORMAL_FONT_COLOR,
	},
	[Enum.CalendarStatus.Signedup] = {
		name		= CALENDAR_STATUS_SIGNEDUP,
		color		= GREEN_FONT_COLOR,
	},
	[Enum.CalendarStatus.NotSignedup] = {
		name		= CALENDAR_STATUS_NOT_SIGNEDUP,
		color		= GRAY_FONT_COLOR,
	},
	[Enum.CalendarStatus.Tentative] = {
		name		= CALENDAR_STATUS_TENTATIVE,
		color		= ORANGE_FONT_COLOR,
	},
}]==],
["CALENDAR_WEEKDAY_NAMES"] = [==[{
	WEEKDAY_SUNDAY,
	WEEKDAY_MONDAY,
	WEEKDAY_TUESDAY,
	WEEKDAY_WEDNESDAY,
	WEEKDAY_THURSDAY,
	WEEKDAY_FRIDAY,
	WEEKDAY_SATURDAY,
}]==],
["CHALLENGE_MEDAL_TEXTURES"] = [==[{
	[CHALLENGE_MEDAL_BRONZE] = "Interface\\Challenges\\challenges-bronze",
	[CHALLENGE_MEDAL_SILVER] = "Interface\\Challenges\\challenges-silver",
	[CHALLENGE_MEDAL_GOLD]   = "Interface\\Challenges\\challenges-gold",
	[CHALLENGE_MEDAL_PLAT]   = "Interface\\Challenges\\challenges-plat",
}]==],
["CHALLENGE_MEDAL_TEXTURES_SMALL"] = [==[{
	[CHALLENGE_MEDAL_BRONZE] = "Interface\\Challenges\\challenges-bronze-sm",
	[CHALLENGE_MEDAL_SILVER] = "Interface\\Challenges\\challenges-silver-sm",
	[CHALLENGE_MEDAL_GOLD]   = "Interface\\Challenges\\challenges-gold-sm",
	[CHALLENGE_MEDAL_PLAT]   = "Interface\\Challenges\\challenges-plat-sm",
}]==],
["CHARACTERFRAME_SUBFRAMES"] = [==[{ "PaperDollFrame", "ReputationFrame", "TokenFrame", "PVPRankFrame", "SkillsFrame", "StatisticsFrame" }]==],
["CHARACTER_FRAME_TAB"] = [==[{
	Character = 1,
	Reputation = 2,
	Skills = 3,
	PVP = 4,
	Currency = 5,
	Statistics = 6,
}]==],
["CHAT_CATEGORY_LIST"] = [==[{
	PARTY = { "PARTY_LEADER", "PARTY_GUIDE", "MONSTER_PARTY" },
	RAID = { "RAID_LEADER", "RAID_WARNING" },
	GUILD = { "GUILD_ACHIEVEMENT", "GUILD_ITEM_LOOTED" },
	WHISPER = { "WHISPER_INFORM", "AFK", "DND" },
	CHANNEL = { "CHANNEL_JOIN", "CHANNEL_LEAVE", "CHANNEL_NOTICE", "CHANNEL_USER", "CHANNEL_NOTICE_USER" },
	INSTANCE_CHAT = { "INSTANCE_CHAT_LEADER" },
	BN_WHISPER = { "BN_WHISPER_INFORM" },
}]==],
["CHAT_CONFIG_ADDITIONAL_COLORS"] = [==[{
	[1] = {
		text = DISCORD_PLAYER_NAME,
		type = "DISCORD_PLAYER_NAME",
	}
}]==],
["CHAT_CONFIG_CATEGORIES"] = [==[{
	[1] = "ChatConfigChatSettings",
	[2] = "ChatConfigCombatSettings",
	[3] = "ChatConfigChannelSettings",
	[4] = "ChatConfigOtherSettings",
	[5] = "ChatConfigTextToSpeechSettings",
	[6] = "ChatConfigTextToSpeechMessageSettingsScroll",
	[7] = "ChatConfigTextToSpeechChannelSettings",
}]==],
["CHAT_CONFIG_CHANNEL_LIST"] = [==[{}]==],
["CHAT_CONFIG_CHAT_CREATURE_LEFT"] = [==[{
	[1] = {
		text = SAY;
		type = "MONSTER_SAY",
		checked = function () return IsListeningForMessageType("MONSTER_SAY"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "MONSTER_SAY"); end;
	},
	[2] = {
		text = EMOTE;
		type = "MONSTER_EMOTE",
		checked = function () return IsListeningForMessageType("MONSTER_EMOTE"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "MONSTER_EMOTE"); end;
	},
	[3] = {
		text = YELL;
		type = "MONSTER_YELL",
		checked = function () return IsListeningForMessageType("MONSTER_YELL"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "MONSTER_YELL"); end;
	},
	[4] = {
		text = WHISPER;
		type = "MONSTER_WHISPER",
		checked = function () return IsListeningForMessageType("MONSTER_WHISPER"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "MONSTER_WHISPER"); end;
	},
	[5] = {
		type = "MONSTER_BOSS_EMOTE",
		checked = function () return IsListeningForMessageType("MONSTER_BOSS_EMOTE"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "MONSTER_BOSS_EMOTE"); end;
	},
	[6] = {
		type = "MONSTER_BOSS_WHISPER",
		checked = function () return IsListeningForMessageType("MONSTER_BOSS_WHISPER"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "MONSTER_BOSS_WHISPER"); end;
	}
}]==],
["CHAT_CONFIG_CHAT_LEFT"] = [==[{
	[1] = {
		type = "SAY",
		checked = function () return IsListeningForMessageType("SAY"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "SAY"); end;
		disabled = ShouldDisplayDisabled;
	},
	[2] = {
		type = "EMOTE",
		checked = function () return IsListeningForMessageType("EMOTE"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "EMOTE"); end;
		disabled = ShouldDisplayDisabled;
	},
	[3] = {
		type = "YELL",
		checked = function () return IsListeningForMessageType("YELL"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "YELL"); end;
		disabled = ShouldDisplayDisabled;
	},
	[4] = {
		text = GUILD_CHAT,
		type = "GUILD",
		checked = function () return IsListeningForMessageType("GUILD"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "GUILD"); end;
		disabled = ShouldDisplayDisabled;
	},
	[5] = {
		text = OFFICER_CHAT,
		type = "OFFICER",
		checked = function () return IsListeningForMessageType("OFFICER"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "OFFICER"); end;
		disabled = ShouldDisplayDisabled;
	},
	[6] = {
		text = GUILD_DISCORD_CHAT,
		type = "GUILD_DISCORD",
		checked = function () return IsListeningForMessageType("GUILD_DISCORD"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "GUILD_DISCORD"); end;
		disabled = ShouldDisplayDisabled;
	},
	[7] = {
		type = "GUILD_ACHIEVEMENT",
		checked = function () return IsListeningForMessageType("GUILD_ACHIEVEMENT"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "GUILD_ACHIEVEMENT"); end;
	},
	[8] = {
		type = "ACHIEVEMENT",
		checked = function () return IsListeningForMessageType("ACHIEVEMENT"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "ACHIEVEMENT"); end;
	},
	[9] = {
		type = "WHISPER",
		checked = function () return IsListeningForMessageType("WHISPER"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "WHISPER"); end;
		disabled = ShouldDisplayDisabled;
	},
	[10] = {
		type = "BN_WHISPER",
		noClassColor = 1,
		checked = function () return IsListeningForMessageType("BN_WHISPER"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "BN_WHISPER"); end;
		disabled = ShouldDisplayDisabled;
	},
	[11] = {
		type = "PARTY",
		checked = function () return IsListeningForMessageType("PARTY"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "PARTY"); end;
		disabled = ShouldDisplayDisabled;
	},
	[12] = {
		type = "PARTY_LEADER",
		checked = function () return IsListeningForMessageType("PARTY_LEADER"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "PARTY_LEADER"); end;
		disabled = ShouldDisplayDisabled;
	},
	[13] = {
		type = "RAID",
		checked = function () return IsListeningForMessageType("RAID"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "RAID"); end;
		disabled = ShouldDisplayDisabled;
	},
	[14] = {
		type = "RAID_LEADER",
		checked = function () return IsListeningForMessageType("RAID_LEADER"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "RAID_LEADER"); end;
		disabled = ShouldDisplayDisabled;
	},
	[15] = {
		type = "RAID_WARNING",
		checked = function () return IsListeningForMessageType("RAID_WARNING"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "RAID_WARNING"); end;
		disabled = ShouldDisplayDisabled;
	},
	[16] = {
		type = "INSTANCE_CHAT",
		checked = function () return IsListeningForMessageType("INSTANCE_CHAT"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "INSTANCE_CHAT"); end;
		disabled = ShouldDisplayDisabled;
	},
	[17] = {
		type = "INSTANCE_CHAT_LEADER",
		checked = function () return IsListeningForMessageType("INSTANCE_CHAT_LEADER"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "INSTANCE_CHAT_LEADER"); end;
		disabled = ShouldDisplayDisabled;
	},
}]==],
["CHAT_CONFIG_OTHER_COMBAT"] = [==[{
	[1] = {
		type = "COMBAT_XP_GAIN",
		checked = function () return IsListeningForMessageType("COMBAT_XP_GAIN"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "COMBAT_XP_GAIN"); end;
	},
	[2] = {
 		type = "COMBAT_HONOR_GAIN",
 		checked = function () return IsListeningForMessageType("COMBAT_HONOR_GAIN"); end;
 		func = function (self, checked) ToggleChatMessageGroup(checked, "COMBAT_HONOR_GAIN"); end;
 	},
	[3] = {
 		type = "COMBAT_FACTION_CHANGE",
 		checked = function () return IsListeningForMessageType("COMBAT_FACTION_CHANGE"); end;
 		func = function (self, checked) ToggleChatMessageGroup(checked, "COMBAT_FACTION_CHANGE"); end;
 	},
	[4] = {
 		text = SKILLUPS,
 		type = "SKILL",
 		checked = function () return IsListeningForMessageType("SKILL"); end;
 		func = function (self, checked) ToggleChatMessageGroup(checked, "SKILL"); end;
 	},
	[5] = {
 		text = ITEM_LOOT,
 		type = "LOOT",
 		checked = function () return IsListeningForMessageType("LOOT"); end;
 		func = function (self, checked) ToggleChatMessageGroup(checked, "LOOT"); end;
 	},
	[6] = {
 		text = CURRENCY,
 		type = "CURRENCY",
 		checked = function () return IsListeningForMessageType("CURRENCY"); end;
 		func = function (self, checked) ToggleChatMessageGroup(checked, "CURRENCY"); end;
 	},
	[7] = {
 		text = MONEY_LOOT,
 		type = "MONEY",
 		checked = function () return IsListeningForMessageType("MONEY"); end;
 		func = function (self, checked) ToggleChatMessageGroup(checked, "MONEY"); end;
 	},
	[8] = {
 		type = "TRADESKILLS",
 		checked = function () return IsListeningForMessageType("TRADESKILLS"); end;
 		func = function (self, checked) ToggleChatMessageGroup(checked, "TRADESKILLS"); end;
 	},
	[9] = {
 		type = "OPENING",
 		checked = function () return IsListeningForMessageType("OPENING"); end;
 		func = function (self, checked) ToggleChatMessageGroup(checked, "OPENING"); end;
 	},
	[10] = {
 		type = "PET_INFO",
 		checked = function () return IsListeningForMessageType("PET_INFO"); end;
 		func = function (self, checked) ToggleChatMessageGroup(checked, "PET_INFO"); end;
 	},
	[11] = {
 		type = "COMBAT_MISC_INFO",
		checked = function () return IsListeningForMessageType("COMBAT_MISC_INFO"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "COMBAT_MISC_INFO"); end;
	},
}]==],
["CHAT_CONFIG_OTHER_PVP"] = [==[{
	[1] = {
		type = "BG_SYSTEM_HORDE",
		checked = function () return IsListeningForMessageType("BG_HORDE"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "BG_HORDE"); end;
	},
	[2] = {
		type = "BG_SYSTEM_ALLIANCE",
		checked = function () return IsListeningForMessageType("BG_ALLIANCE"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "BG_ALLIANCE"); end;
	},
	[3] = {
		type = "BG_SYSTEM_NEUTRAL",
		checked = function () return IsListeningForMessageType("BG_NEUTRAL"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "BG_NEUTRAL"); end;
	},
}]==],
["CHAT_CONFIG_OTHER_SYSTEM"] = [==[{
	[1] = {
		text = SYSTEM_MESSAGES,
		type = "SYSTEM",
		checked = function () return IsListeningForMessageType("SYSTEM"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "SYSTEM"); end;
	},
	[2] = {
		type = "ERRORS",
		checked = function () return IsListeningForMessageType("ERRORS"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "ERRORS"); end;
	},
	[3] = {
		type = "IGNORED",
		checked = function () return IsListeningForMessageType("IGNORED"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "IGNORED"); end;
	},
	[4] = {
		type = "CHANNEL",
		checked = function () return IsListeningForMessageType("CHANNEL"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "CHANNEL"); end;
	},
	[5] = {
		type = "TARGETICONS",
		checked = function () return IsListeningForMessageType("TARGETICONS"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "TARGETICONS"); end;
	},
	[6] = {
		type = "BN_INLINE_TOAST_ALERT",
		checked = function () return IsListeningForMessageType("BN_INLINE_TOAST_ALERT"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "BN_INLINE_TOAST_ALERT"); end;
	},
	[7] = {
		type = "PET_BATTLE_COMBAT_LOG",
		checked = function() return IsListeningForMessageType("PET_BATTLE_COMBAT_LOG"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "PET_BATTLE_COMBAT_LOG"); end;
	},
	[8] = {
		type = "PET_BATTLE_INFO",
		checked = function() return IsListeningForMessageType("PET_BATTLE_INFO"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "PET_BATTLE_INFO"); end;
	},
	[9] = {
		type = "PING",
		checked = function () return IsListeningForMessageType("PING"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "PING"); end;
		disabled = ShouldDisplayDisabled;
	},
	[10] = {
		type = "COLLECTED_APPEARANCE",
		checked = function () return IsListeningForMessageType("COLLECTED_APPEARANCE"); end;
		func = function (self, checked) ToggleChatMessageGroup(checked, "COLLECTED_APPEARANCE"); end;
	},
}]==],
["CHAT_CONFIG_TEXT_TO_SPEECH_CHANNEL_LIST"] = [==[{}]==],
["CHAT_FONT_HEIGHTS"] = [==[{
	12,
	14,
	16,
	18,
	20,
	24,
	27,
}]==],
["CHAT_FRAMES"] = [==[{}]==],
["CHAT_FRAME_TEXTURES"] = [==[{
	"Background",
	"TopLeftTexture",
	"BottomLeftTexture",
	"TopRightTexture",
	"BottomRightTexture",
	"LeftTexture",
	"RightTexture",
	"BottomTexture",
	"TopTexture",
	--"ResizeButton",

	"ButtonFrameBackground",
	"ButtonFrameTopLeftTexture",
	"ButtonFrameBottomLeftTexture",
	"ButtonFrameTopRightTexture",
	"ButtonFrameBottomRightTexture",
	"ButtonFrameLeftTexture",
	"ButtonFrameRightTexture",
	"ButtonFrameBottomTexture",
	"ButtonFrameTopTexture",
}]==],
["CHAT_INVERTED_CATEGORY_LIST"] = [==[{}]==],
["CLASS_ICON_TCOORDS"] = [==[{
	["WARRIOR"]		= {0, 0.25, 0, 0.25},
	["MAGE"]		= {0.25, 0.49609375, 0, 0.25},
	["ROGUE"]		= {0.49609375, 0.7421875, 0, 0.25},
	["DRUID"]		= {0.7421875, 0.98828125, 0, 0.25},
	["HUNTER"]		= {0, 0.25, 0.25, 0.5},
	["SHAMAN"]	 	= {0.25, 0.49609375, 0.25, 0.5},
	["PRIEST"]		= {0.49609375, 0.7421875, 0.25, 0.5},
	["WARLOCK"]		= {0.7421875, 0.98828125, 0.25, 0.5},
	["PALADIN"]		= {0, 0.25, 0.5, 0.75},
	["DEATHKNIGHT"]	= {0.25, .5, 0.5, .75},
	["MONK"]		= {0.5, 0.73828125, 0.5, .75},
	["DEMONHUNTER"]	= {0.7421875, 0.98828125, 0.5, 0.75},
	["EVOKER"] 		= {0, 0.25, 0.75, 1},
	["TRAVELER"]	= {0, 0.25, 0, 0.25},
}]==],
["CLASS_SORT_ORDER"] = [==[{
	"WARRIOR",
	"PALADIN",
	"PRIEST",
	"SHAMAN",
	"DRUID",
	"ROGUE",
	"MAGE",
	"WARLOCK",
	"HUNTER",
}]==],
["COINFRAME_BINDING_CACHE"] = [==[{}]==],
["COMBATCONFIG_COLORPICKER_FUNCTIONS"] = [==[{
	chatUnitColorSwatch = function()
			SetChatUnitColor(CHAT_CONFIG_CURRENT_COLOR_SWATCH.type, ColorPickerFrame:GetColorRGB());
			_G[CHAT_CONFIG_CURRENT_COLOR_SWATCH:GetName().."NormalTexture"]:SetVertexColor(ColorPickerFrame:GetColorRGB());
			CombatConfig_Colorize_Update();
		end;
	chatUnitColorCancel = function()
			SetChatUnitColor(CHAT_CONFIG_CURRENT_COLOR_SWATCH.type, ColorPickerFrame:GetPreviousValues());
			_G[CHAT_CONFIG_CURRENT_COLOR_SWATCH:GetName().."NormalTexture"]:SetVertexColor(ColorPickerFrame:GetPreviousValues());
			CombatConfig_Colorize_Update();
		end;
	spellColorSwatch = function()
			SetTableColor(CHATCONFIG_SELECTED_FILTER.colors.defaults.spell, ColorPickerFrame:GetColorRGB());
			_G[CHAT_CONFIG_CURRENT_COLOR_SWATCH:GetName().."NormalTexture"]:SetVertexColor(ColorPickerFrame:GetColorRGB());
			CombatConfig_Colorize_Update();
		end;
	spellColorCancel = function()
			SetTableColor(CHATCONFIG_SELECTED_FILTER.colors.defaults.spell, ColorPickerFrame:GetPreviousValues());
			_G[CHAT_CONFIG_CURRENT_COLOR_SWATCH:GetName().."NormalTexture"]:SetVertexColor(ColorPickerFrame:GetPreviousValues());
			CombatConfig_Colorize_Update();
		end;
	damageColorSwatch = function()
			SetTableColor(CHATCONFIG_SELECTED_FILTER.colors.defaults.damage, ColorPickerFrame:GetColorRGB());
			_G[CHAT_CONFIG_CURRENT_COLOR_SWATCH:GetName().."NormalTexture"]:SetVertexColor(ColorPickerFrame:GetColorRGB());
			CombatConfig_Colorize_Update();
		end;
	damageColorCancel = function()
			SetTableColor(CHATCONFIG_SELECTED_FILTER.colors.defaults.damage, ColorPickerFrame:GetPreviousValues());
			_G[CHAT_CONFIG_CURRENT_COLOR_SWATCH:GetName().."NormalTexture"]:SetVertexColor(ColorPickerFrame:GetPreviousValues());
			CombatConfig_Colorize_Update();
		end;
	messageTypeColorSwatch = function()
			local messageTypes = ColorPickerFrame:GetExtraInfo();
			if ( messageTypes ) then
				for index, value in pairs(messageTypes) do
					ChangeChatColor(FCF_StripChatMsg(value), ColorPickerFrame:GetColorRGB());
				end
			else
				ChangeChatColor(CHAT_CONFIG_CURRENT_COLOR_SWATCH.type, ColorPickerFrame:GetColorRGB());
			end
			_G[CHAT_CONFIG_CURRENT_COLOR_SWATCH:GetName()].Color:SetVertexColor(ColorPickerFrame:GetColorRGB());
			CombatConfig_Colorize_Update();
		end;
	messageTypeColorCancel = function()
			local messageTypes = ColorPickerFrame:GetExtraInfo();
			if ( messageTypes ) then
				for index, value in pairs(messageTypes) do
					ChangeChatColor(FCF_StripChatMsg(value), ColorPickerFrame:GetPreviousValues());
				end
			else
				ChangeChatColor(CHAT_CONFIG_CURRENT_COLOR_SWATCH.type, ColorPickerFrame:GetPreviousValues());
			end
			_G[CHAT_CONFIG_CURRENT_COLOR_SWATCH:GetName()].Color:SetVertexColor(ColorPickerFrame:GetPreviousValues());
			CombatConfig_Colorize_Update();
		end;
	additionalColorSwatch = function()
			ChangeChatColor(CHAT_CONFIG_CURRENT_COLOR_SWATCH.type, ColorPickerFrame:GetColorRGB());
			_G[CHAT_CONFIG_CURRENT_COLOR_SWATCH:GetName().."NormalTexture"]:SetVertexColor(ColorPickerFrame:GetColorRGB());
			CombatConfig_Colorize_Update();
		end;
	additionalColorCancel = function()
			SetChatUnitColor(CHAT_CONFIG_CURRENT_COLOR_SWATCH.type, ColorPickerFrame:GetPreviousValues());
			_G[CHAT_CONFIG_CURRENT_COLOR_SWATCH:GetName().."NormalTexture"]:SetVertexColor(ColorPickerFrame:GetPreviousValues());
			CombatConfig_Colorize_Update();
		end;
}]==],
["COMBAT_CONFIG_MESSAGESOURCES_BY"] = [==[{
	[1] = {
		text = function () return ( UsesGUID("SOURCE") and COMBATLOG_FILTER_STRING_CUSTOM_UNIT or COMBATLOG_FILTER_STRING_ME); end;
		checked = function () return UsesGUID("SOURCE") or IsMessageDoneBy(COMBATLOG_FILTER_MINE); end;
		disabled = function () return UsesGUID("SOURCE"); end;
		func = function (self, checked) ToggleMessageSource(checked, COMBATLOG_FILTER_MINE); end;
		tooltip = FILTER_BY_ME_COMBATLOG_TOOLTIP;	--Don't need to change tooltip because if it is the dummy box, it is disabled which means no tooltip
	},
	[2] = {
		text = COMBATLOG_FILTER_STRING_MY_PET,
		checked = function () return IsMessageDoneBy(COMBATLOG_FILTER_MY_PET); end;
		hidden = function () return UsesGUID("SOURCE"); end;
		func = function (self, checked) ToggleMessageSource(checked, COMBATLOG_FILTER_MY_PET); end;
		tooltip = FILTER_BY_PET_COMBATLOG_TOOLTIP;
	},
	[3] = {
		text = COMBATLOG_FILTER_STRING_FRIENDLY_UNITS,
		checked = function () return IsMessageDoneBy(COMBATLOG_FILTER_FRIENDLY_UNITS); end;
		hidden = function () return UsesGUID("SOURCE"); end;
		func = function (self, checked) ToggleMessageSource(checked, COMBATLOG_FILTER_FRIENDLY_UNITS); end;
		tooltip = FILTER_BY_FRIENDS_COMBATLOG_TOOLTIP;
	},
	[4] = {
		text = COMBATLOG_FILTER_STRING_HOSTILE_PLAYERS,
		checked = function () return IsMessageDoneBy(COMBATLOG_FILTER_HOSTILE_PLAYERS); end;
		hidden = function () return UsesGUID("SOURCE"); end;
		func = function (self, checked) ToggleMessageSource(checked, COMBATLOG_FILTER_HOSTILE_PLAYERS); end;
		tooltip = FILTER_BY_HOSTILE_PLAYERS_COMBATLOG_TOOLTIP;
	},
	[5] = {
		text = COMBATLOG_FILTER_STRING_HOSTILE_UNITS,
		checked = function () return IsMessageDoneBy(COMBATLOG_FILTER_HOSTILE_UNITS); end;
		hidden = function () return UsesGUID("SOURCE"); end;
		func = function (self, checked) ToggleMessageSource(checked, COMBATLOG_FILTER_HOSTILE_UNITS); end;
		tooltip = FILTER_BY_ENEMIES_COMBATLOG_TOOLTIP;
	},
	[6] = {
		text = COMBATLOG_FILTER_STRING_NEUTRAL_UNITS,
		checked = function () return IsMessageDoneBy(COMBATLOG_FILTER_NEUTRAL_UNITS); end;
		hidden = function () return UsesGUID("SOURCE"); end;
		func = function (self, checked) ToggleMessageSource(checked, COMBATLOG_FILTER_NEUTRAL_UNITS); end;
		tooltip = FILTER_BY_NEUTRAL_COMBATLOG_TOOLTIP;
	},
	[7] = {
		text = COMBATLOG_FILTER_STRING_UNKNOWN_UNITS,
		checked = function () return IsMessageDoneBy(COMBATLOG_FILTER_UNKNOWN_UNITS); end;
		hidden = function () return UsesGUID("SOURCE"); end;
		func = function (self, checked) ToggleMessageSource(checked, COMBATLOG_FILTER_UNKNOWN_UNITS); end;
		tooltip = FILTER_BY_UNKNOWN_COMBATLOG_TOOLTIP;
	},
}]==],
["COMBAT_CONFIG_MESSAGESOURCES_TO"] = [==[{
	[1] = {
		text = function () return ( UsesGUID("DEST") and COMBATLOG_FILTER_STRING_CUSTOM_UNIT or COMBATLOG_FILTER_STRING_ME); end;
		checked = function () return UsesGUID("DEST") or IsMessageDoneTo(COMBATLOG_FILTER_MINE); end;
		disabled = function () return UsesGUID("DEST"); end;
		func = function (self, checked) ToggleMessageDest(checked, COMBATLOG_FILTER_MINE); end;
		tooltip = FILTER_TO_ME_COMBATLOG_TOOLTIP; --Don't need to change tooltip because if it is the dummy box, it is disabled which means no tooltip
	},
	[2] = {
		text = COMBATLOG_FILTER_STRING_MY_PET,
		checked = function () return IsMessageDoneTo(COMBATLOG_FILTER_MY_PET); end;
		hidden = function () return UsesGUID("DEST"); end;
		func = function (self, checked) ToggleMessageDest(checked, COMBATLOG_FILTER_MY_PET); end;
		tooltip = FILTER_TO_PET_COMBATLOG_TOOLTIP;
	},
	[3] = {
		text = COMBATLOG_FILTER_STRING_FRIENDLY_UNITS,
		checked = function () return IsMessageDoneTo(COMBATLOG_FILTER_FRIENDLY_UNITS); end;
		hidden = function () return UsesGUID("DEST"); end;
		func = function (self, checked) ToggleMessageDest(checked, COMBATLOG_FILTER_FRIENDLY_UNITS); end;
		tooltip = FILTER_TO_FRIENDS_COMBATLOG_TOOLTIP;
	},
	[4] = {
		text = COMBATLOG_FILTER_STRING_HOSTILE_PLAYERS,
		checked = function () return IsMessageDoneTo(COMBATLOG_FILTER_HOSTILE_PLAYERS); end;
		hidden = function () return UsesGUID("DEST"); end;
		func = function (self, checked) ToggleMessageDest(checked, COMBATLOG_FILTER_HOSTILE_PLAYERS); end;
		tooltip = FILTER_TO_HOSTILE_PLAYERS_COMBATLOG_TOOLTIP;
	},
	[5] = {
		text = COMBATLOG_FILTER_STRING_HOSTILE_UNITS,
		checked = function () return IsMessageDoneTo(COMBATLOG_FILTER_HOSTILE_UNITS); end;
		hidden = function () return UsesGUID("DEST"); end;
		func = function (self, checked) ToggleMessageDest(checked, COMBATLOG_FILTER_HOSTILE_UNITS); end;
		tooltip = FILTER_TO_HOSTILE_COMBATLOG_TOOLTIP;
	},
	[6] = {
		text = COMBATLOG_FILTER_STRING_NEUTRAL_UNITS,
		checked = function () return IsMessageDoneTo(COMBATLOG_FILTER_NEUTRAL_UNITS); end;
		hidden = function () return UsesGUID("DEST"); end;
		func = function (self, checked) ToggleMessageDest(checked, COMBATLOG_FILTER_NEUTRAL_UNITS); end;
		tooltip = FILTER_TO_NEUTRAL_COMBATLOG_TOOLTIP;
	},
	[7] = {
		text = COMBATLOG_FILTER_STRING_UNKNOWN_UNITS,
		checked = function () return IsMessageDoneTo(COMBATLOG_FILTER_UNKNOWN_UNITS); end;
		hidden = function () return UsesGUID("DEST"); end;
		func = function (self, checked) ToggleMessageDest(checked, COMBATLOG_FILTER_UNKNOWN_UNITS); end;
		tooltip = FILTER_TO_UNKNOWN_COMBATLOG_TOOLTIP;
	},
}]==],
["COMBAT_CONFIG_MESSAGETYPES_LEFT"] = [==[{
	[1] = {
		text = MELEE,
		checked = function () return HasMessageTypeGroup(COMBAT_CONFIG_MESSAGETYPES_LEFT, 1) end;
		func = function (self, checked) ToggleMessageTypeGroup(checked, CombatConfigMessageTypesLeft, 1) end;
		tooltip = MELEE_COMBATLOG_TOOLTIP,
		subTypes = {
			[1] = {
				text = DAMAGE,
				type = "SWING_DAMAGE",
				checked = function () return HasMessageType("SWING_DAMAGE"); end;
				func = function (self, checked) ToggleMessageType(checked, "SWING_DAMAGE") end;
				tooltip = SWING_DAMAGE_COMBATLOG_TOOLTIP;
			},
			[2] = {
				text = MISSES,
				type = "SWING_MISSED",
				checked = function () return HasMessageType("SWING_MISSED"); end;
				func = function (self, checked) ToggleMessageType(checked, "SWING_MISSED"); end;
				tooltip = SWING_MISSED_COMBATLOG_TOOLTIP;
			},
		}
	},
	[2] = {
		text = RANGED,
		checked = function () return HasMessageTypeGroup(COMBAT_CONFIG_MESSAGETYPES_LEFT, 2) end;
		func = function (self, checked) ToggleMessageTypeGroup(checked, CombatConfigMessageTypesLeft, 2) end;
		tooltip = RANGED_COMBATLOG_TOOLTIP,
		subTypes = {
			[1] = {
				text = DAMAGE,
				type = "RANGE_DAMAGE",
				checked = function () return HasMessageType("RANGE_DAMAGE"); end;
				func = function (self, checked) ToggleMessageType(checked, "RANGE_DAMAGE"); end;
				tooltip = RANGE_DAMAGE_COMBATLOG_TOOLTIP;
			},
			[2] = {
				text = MISSES,
				type = "RANGE_MISSED",
				checked = function () return HasMessageType("RANGE_MISSED"); end;
				func = function (self, checked) ToggleMessageType(checked, "RANGE_MISSED"); end;
				tooltip = RANGE_MISSED_COMBATLOG_TOOLTIP;
			},
		}
	},
	[3] = {
		text = AURAS,
		checked = function () return HasMessageTypeGroup(COMBAT_CONFIG_MESSAGETYPES_LEFT, 3) end;
		func = function (self, checked) ToggleMessageTypeGroup(checked, CombatConfigMessageTypesLeft, 3) end;
		tooltip = AURAS_COMBATLOG_TOOLTIP,
		subTypes = {
			[1] = {
				text = BENEFICIAL,
				type = {"SPELL_AURA_APPLIED", "SPELL_AURA_APPLIED_DOSE", "SPELL_AURA_REMOVED", "SPELL_AURA_APPLIED_REMOVED_DOSE", "SPELL_AURA_REFRESH"};
				checked = function () return not CHATCONFIG_SELECTED_FILTER.settings.hideBuffs end;
				func = function (self, checked)
					if ( checked ) then
						CHATCONFIG_SELECTED_FILTER.settings.hideBuffs = false;
						ToggleMessageType(checked, "SPELL_AURA_APPLIED", "SPELL_AURA_APPLIED_DOSE", "SPELL_AURA_REMOVED", "SPELL_AURA_APPLIED_REMOVED_DOSE", "SPELL_AURA_REFRESH");
					else
						CHATCONFIG_SELECTED_FILTER.settings.hideBuffs = true;
						-- Only stop listening for the messages if hideDebuffs is also true
						if ( CHATCONFIG_SELECTED_FILTER.settings.hideDebuffs ) then
							ToggleMessageType(checked, "SPELL_AURA_APPLIED", "SPELL_AURA_APPLIED_DOSE", "SPELL_AURA_REMOVED", "SPELL_AURA_APPLIED_REMOVED_DOSE", "SPELL_AURA_REFRESH");
						end
					end
				end;
				tooltip = BENEFICIAL_AURA_COMBATLOG_TOOLTIP;
			},
			[2] = {
				text = HOSTILE,
				type = {"SPELL_AURA_APPLIED", "SPELL_AURA_APPLIED_DOSE", "SPELL_AURA_REMOVED", "SPELL_AURA_APPLIED_REMOVED_DOSE"};
				checked = function () return not CHATCONFIG_SELECTED_FILTER.settings.hideDebuffs end;
				func = function (self, checked)
					if ( checked ) then
						CHATCONFIG_SELECTED_FILTER.settings.hideDebuffs = false;
						ToggleMessageType(checked, "SPELL_AURA_APPLIED", "SPELL_AURA_APPLIED_DOSE", "SPELL_AURA_REMOVED", "SPELL_AURA_APPLIED_REMOVED_DOSE");
					else
						CHATCONFIG_SELECTED_FILTER.settings.hideDebuffs = true;
						-- Only stop listening for the messages if hideDebuffs is also true
						if ( CHATCONFIG_SELECTED_FILTER.settings.hideBuffs ) then
							ToggleMessageType(checked, "SPELL_AURA_APPLIED", "SPELL_AURA_APPLIED_DOSE", "SPELL_AURA_REMOVED", "SPELL_AURA_APPLIED_REMOVED_DOSE");
						end
					end
				end;
				tooltip = HARMFUL_AURA_COMBATLOG_TOOLTIP;
			},
			[3] = {
				text = DISPELS,
				type = {"SPELL_STOLEN", "SPELL_DISPEL_FAILED", "SPELL_DISPEL"};
				checked = function () return HasMessageType("SPELL_STOLEN", "SPELL_DISPEL_FAILED", "SPELL_DISPEL"); end;
				func = function (self, checked) ToggleMessageType(checked, "SPELL_STOLEN", "SPELL_DISPEL_FAILED", "SPELL_DISPEL"); end;
				tooltip = DISPEL_AURA_COMBATLOG_TOOLTIP;
			},
			[4] = {
				text = ENCHANTS,
				type = {"ENCHANT_APPLIED", "ENCHANT_REMOVED"};
				checked = function () return HasMessageType("ENCHANT_APPLIED", "ENCHANT_REMOVED"); end;
				func = function (self, checked) ToggleMessageType(checked, "ENCHANT_APPLIED", "ENCHANT_REMOVED"); end;
				tooltip = ENCHANT_AURA_COMBATLOG_TOOLTIP;
			},
		}
	},
	[4] = {
		text = PERIODIC,
		checked = function () return HasMessageTypeGroup(COMBAT_CONFIG_MESSAGETYPES_LEFT, 4) end;
		func = function (self, checked) ToggleMessageTypeGroup(checked, CombatConfigMessageTypesLeft, 4) end;
		tooltip = SPELL_PERIODIC_COMBATLOG_TOOLTIP,
		subTypes = {
			[1] = {
				text = DAMAGE,
				type = "SPELL_PERIODIC_DAMAGE",
				checked = function () return HasMessageType("SPELL_PERIODIC_DAMAGE"); end;
				func = function (self, checked) ToggleMessageType(checked, "SPELL_PERIODIC_DAMAGE"); end;
				tooltip = SPELL_PERIODIC_DAMAGE_COMBATLOG_TOOLTIP,
			},
			[2] = {
				text = MISSES,
				type = "SPELL_PERIODIC_MISSED",
				checked = function () return HasMessageType("SPELL_PERIODIC_MISSED"); end;
				func = function (self, checked) ToggleMessageType(checked, "SPELL_PERIODIC_MISSED"); end;
				tooltip = SPELL_PERIODIC_MISSED_COMBATLOG_TOOLTIP,
			},
			[3] = {
				text = HEALS,
				type = "SPELL_PERIODIC_HEAL",
				checked = function () return HasMessageType("SPELL_PERIODIC_HEAL"); end;
				func = function (self, checked) ToggleMessageType(checked, "SPELL_PERIODIC_HEAL"); end;
				tooltip = SPELL_PERIODIC_HEAL_COMBATLOG_TOOLTIP,
			},
			[4] = {
				text = OTHER,
				type = {"SPELL_PERIODIC_DRAIN","SPELL_PERIODIC_LEECH"};
				checked = function () return HasMessageType("SPELL_PERIODIC_DRAIN", "SPELL_PERIODIC_LEECH"); end;
				func = function (self, checked) ToggleMessageType(checked, "SPELL_PERIODIC_DRAIN", "SPELL_PERIODIC_LEECH"); end;
				tooltip = SPELL_PERIODIC_OTHER_COMBATLOG_TOOLTIP,
			},
		}
	},

}]==],
["COMBAT_CONFIG_MESSAGETYPES_MISC"] = [==[{
	[1] = {
		text = KILLS,
		checked = function () return HasMessageType("PARTY_KILL"); end;
		func = function (self, checked) ToggleMessageType(checked, "PARTY_KILL"); end;
		tooltip = KILLS_COMBATLOG_TOOLTIP,
	},
	[2] = {
		text = DAMAGE_SHIELD,
		checked = function () return HasMessageType("DAMAGE_SHIELD", "DAMAGE_SHIELD_MISSED"); end;
		func = function (self, checked) ToggleMessageType(checked, "DAMAGE_SHIELD", "DAMAGE_SHIELD_MISSED"); end;
		tooltip = DAMAGE_SHIELD_COMBATLOG_TOOLTIP,
	},
	[3] = {
		text = DEATHS,
		type = {"UNIT_DIED", "UNIT_DESTROYED", "UNIT_DISSIPATES"};
		checked = function () return HasMessageType("UNIT_DIED", "UNIT_DESTROYED", "UNIT_DISSIPATES"); end;
		func = function (self, checked) ToggleMessageType(checked, "UNIT_DIED", "UNIT_DESTROYED", "UNIT_DISSIPATES"); end;
		tooltip = DEATHS_COMBATLOG_TOOLTIP,
	},
	[4] = {
		text = ENVIRONMENTAL_DAMAGE,
		checked = function () return HasMessageType("ENVIRONMENTAL_DAMAGE"); end;
		func = function (self, checked) ToggleMessageType(checked, "ENVIRONMENTAL_DAMAGE"); end;
		tooltip = ENVIRONMENTAL_DAMAGE_COMBATLOG_TOOLTIP,
	},
}]==],
["COMBAT_CONFIG_MESSAGETYPES_RIGHT"] = [==[{
	[1] = {
		text = SPELLS,
		checked = function () return HasMessageTypeGroup(COMBAT_CONFIG_MESSAGETYPES_RIGHT, 1) end;
		func = function (self, checked) ToggleMessageTypeGroup(checked, CombatConfigMessageTypesRight, 1) end;
		tooltip = SPELLS_COMBATLOG_TOOLTIP,
		subTypes = {
			[1] = {
				text = DAMAGE,
				type = "SPELL_DAMAGE",
				checked = function () return HasMessageType("SPELL_DAMAGE"); end;
				func = function (self, checked) ToggleMessageType(checked, "SPELL_DAMAGE"); end;
				tooltip = SPELL_DAMAGE_COMBATLOG_TOOLTIP,
			},
			[2] = {
				text = MISSES,
				type = "SPELL_MISSED",
				checked = function () return HasMessageType("SPELL_MISSED"); end;
				func = function (self, checked) ToggleMessageType(checked, "SPELL_MISSED"); end;
				tooltip = SPELL_MISSED_COMBATLOG_TOOLTIP,
			},
			[3] = {
				text = HEALS,
				type = "SPELL_HEAL",
				checked = function () return HasMessageType("SPELL_HEAL"); end;
				func = function (self, checked) ToggleMessageType(checked, "SPELL_HEAL"); end;
				tooltip = SPELL_HEAL_COMBATLOG_TOOLTIP,
			},
			[4] = {
				text = POWER_GAINS,
				type = "SPELL_ENERGIZE",
				checked = function () return HasMessageType("SPELL_ENERGIZE"); end;
				func = function (self, checked) ToggleMessageType(checked, "SPELL_ENERGIZE", "SPELL_PERIODIC_ENERGIZE"); end;
				tooltip = POWER_GAINS_COMBATLOG_TOOLTIP,
			},
			[5] = {
				text = DRAINS,
				type = {"SPELL_DRAIN", "SPELL_LEECH"};
				checked = function () return HasMessageType("SPELL_ENERGIZE"); end;
				func = function (self, checked) ToggleMessageType(checked, "SPELL_ENERGIZE"); end;
				tooltip = SPELL_DRAIN_COMBATLOG_TOOLTIP,
			},
			[6] = {
				text = INTERRUPTS,
				type = {"SPELL_INTERRUPT"};
				checked = function () return HasMessageType("SPELL_INTERRUPT"); end;
				func = function (self, checked) ToggleMessageType(checked, "SPELL_INTERRUPT"); end;
				tooltip = SPELL_INTERRUPT_COMBATLOG_TOOLTIP,
			},
			[7] = {
				text = SPECIAL,
				type = {"SPELL_INSTAKILL"};
				checked = function () return HasMessageType("SPELL_INSTAKILL"); end;
				func = function (self, checked) ToggleMessageType(checked, "SPELL_INSTAKILL"); end;
				tooltip = SPELL_INSTAKILL_COMBATLOG_TOOLTIP,
			},
			[8] = {
				text = EXTRA_ATTACKS,
				type = {"SPELL_EXTRA_ATTACKS"};
				checked = function () return HasMessageType("SPELL_EXTRA_ATTACKS"); end;
				func = function (self, checked) ToggleMessageType(checked, "SPELL_EXTRA_ATTACKS"); end;
				tooltip = SPELL_EXTRA_ATTACKS_COMBATLOG_TOOLTIP,
			},
			[9] = {
				text = SUMMONS,
				type = {"SPELL_SUMMON"};
				checked = function () return HasMessageType("SPELL_SUMMON"); end;
				func = function (self, checked) ToggleMessageType(checked, "SPELL_SUMMON"); end;
				tooltip = SPELL_SUMMON_COMBATLOG_TOOLTIP,
			},
			[10] = {
				text = RESURRECT,
				type = {"SPELL_RESURRECT"};
				checked = function () return HasMessageType("SPELL_RESURRECT"); end;
				func = function (self, checked) ToggleMessageType(checked, "SPELL_RESURRECT"); end;
				tooltip = SPELL_RESURRECT_COMBATLOG_TOOLTIP,
			},
			[11] = {
				text = BUILDING_DAMAGE,
				type = {"SPELL_BUILDING_DAMAGE"};
				checked = function () return HasMessageType("SPELL_BUILDING_DAMAGE"); end;
				func = function (self, checked) ToggleMessageType(checked, "SPELL_BUILDING_DAMAGE"); end;
				tooltip = BUILDING_DAMAGE_COMBATLOG_TOOLTIP,
			},
			[12] = {
				text = BUILDING_HEAL,
				type = {"SPELL_BUILDING_HEAL"};
				checked = function () return HasMessageType("SPELL_BUILDING_HEAL"); end;
				func = function (self, checked) ToggleMessageType(checked, "SPELL_BUILDING_HEAL"); end;
				tooltip = BUILDING_HEAL_COMBATLOG_TOOLTIP,
			},
			[13] = {
				text = EMPOWERS,
				type = {"SPELL_EMPOWER_START", "SPELL_EMPOWER_END", "SPELL_EMPOWER_INTERRUPT"};
				checked = function () return HasMessageType("SPELL_EMPOWER_START"); end;
				func = function (self, checked) ToggleMessageType(checked, "SPELL_EMPOWER_START", "SPELL_EMPOWER_END", "SPELL_EMPOWER_INTERRUPT"); end;
				tooltip = EMPOWERS_COMBATLOG_TOOLTIP,
			},
		}
	},
	[2] = {
		text = SPELL_CASTING,
		checked = function () return HasMessageTypeGroup(COMBAT_CONFIG_MESSAGETYPES_RIGHT, 2) end;
		func = function (self, checked) ToggleMessageTypeGroup(checked, CombatConfigMessageTypesRight, 2) end;
		tooltip = SPELL_CASTING_COMBATLOG_TOOLTIP,
		subTypes = {
			[1] = {
				text = START,
				type = "SPELL_CAST_START",
				checked = function () return HasMessageType("SPELL_CAST_START"); end;
				func = function (self, checked) ToggleMessageType(checked, "SPELL_CAST_START"); end;
				tooltip = SPELL_CAST_START_COMBATLOG_TOOLTIP,
			},
			[2] = {
				text = SUCCESS,
				type = "SPELL_CAST_SUCCESS",
				checked = function () return HasMessageType("SPELL_CAST_SUCCESS"); end;
				func = function (self, checked) ToggleMessageType(checked, "SPELL_CAST_SUCCESS"); end;
				tooltip = SPELL_CAST_SUCCESS_COMBATLOG_TOOLTIP,
			},
			[3] = {
				text = FAILURES,
				type = "SPELL_CAST_FAILED",
				checked = function () return HasMessageType("SPELL_CAST_FAILED"); end;
				func = function (self, checked) ToggleMessageType(checked, "SPELL_CAST_FAILED"); end;
				tooltip = SPELL_CAST_FAILED_COMBATLOG_TOOLTIP,
			},
		}
	},
}]==],
["COMBAT_CONFIG_TABS"] = [==[{
	[1] = { text = MESSAGE_SOURCES, frame = "CombatConfigMessageSources" },
	[2] = { text = MESSAGE_TYPES, frame = "CombatConfigMessageTypes" },
	[3] = { text = COLORS, frame = "CombatConfigColors" },
	[4] = { text = FORMATTING, frame = "CombatConfigFormatting" },
	[5] = { text = SETTINGS, frame = "CombatConfigSettings" },
}]==],
["COMBAT_CONFIG_UNIT_COLORS"] = [==[{
	[1] = {
		text = COMBATLOG_FILTER_STRING_ME,
		type = "COMBATLOG_FILTER_MINE",
	},
	[2] = {
		text = COMBATLOG_FILTER_STRING_MY_PET,
		type = "COMBATLOG_FILTER_MY_PET",
	},
	[3] = {
		text = COMBATLOG_FILTER_STRING_FRIENDLY_UNITS,
		type = "COMBATLOG_FILTER_FRIENDLY_UNITS",
	},
	[4] = {
		text = COMBATLOG_FILTER_STRING_HOSTILE_UNITS,
		type = "COMBATLOG_FILTER_HOSTILE_UNITS",
	},
	[5] = {
		text = COMBATLOG_FILTER_STRING_HOSTILE_PLAYERS,
		type = "COMBATLOG_FILTER_HOSTILE_PLAYERS",
	},
	[6] = {
		text = COMBATLOG_FILTER_STRING_NEUTRAL_UNITS,
		type = "COMBATLOG_FILTER_NEUTRAL_UNITS",
	},
	[7] = {
		text = COMBATLOG_FILTER_STRING_UNKNOWN_UNITS,
		type = "COMBATLOG_FILTER_UNKNOWN_UNITS",
	},
}]==],
["COMMUNITIES_FRAME_DISPLAY_MODES"] = [==[{
	CHAT = {
		"CommunitiesList",
		"MemberList",
		"StreamDropdown",
		"Chat",
		"ChatEditBox",
		"InviteButton",
		"VoiceChatHeadset",
		"CommunitiesCalendarButton",
		"CommunitiesControlFrame",
	},

	ROSTER = {
		"CommunitiesList",
		"MemberList",
		"CommunitiesControlFrame",
		"GuildMemberListDropdown",
		"CommunityMemberListDropdown",
	},

	COMMUNITY_APPLICANT_LIST = {
		"CommunitiesList",
		"ApplicantList",
		"CommunitiesControlFrame",
		"CommunityMemberListDropdown",
	},

	GUILD_APPLICANT_LIST = {
		"CommunitiesList",
		"ApplicantList",
		"CommunitiesControlFrame",
		"GuildMemberListDropdown",
	},

	INVITATION = {
		"CommunitiesList",
		"InvitationFrame",
		"ClubFinderInvitationFrame",
	},

	TICKET = {
		"CommunitiesList",
		"TicketFrame",
	},

	GUILD_FINDER = {
		"CommunitiesList",
		"GuildFinderFrame",
	},

	COMMUNITY_FINDER = {
		"CommunitiesList",
		"CommunityFinderFrame"
	},

	GUILD_BENEFITS = {
		"CommunitiesList",
		"GuildBenefitsFrame",
	},

	GUILD_INFO = {
		"CommunitiesList",
		"GuildDetailsFrame",
		"GuildLogButton",
		"CommunitiesControlFrame",
	},

	GUILD_PREFERRED_PLAY_SETTINGS = {
		"CommunitiesList",
		"GuildPreferredPlaySettingsFrame",
		"CommunitiesControlFrame",
	},

	MINIMIZED = {
		"CommunitiesListDropdown",
		"Chat",
		"ChatEditBox",
		"StreamDropdown",
		"VoiceChatHeadset",
	},
}]==],
["COMMUNITY_MEMBER_ROLE_NAMES"] = [==[{
	[Enum.ClubRoleIdentifier.Owner] = COMMUNITY_MEMBER_ROLE_NAME_OWNER,
	[Enum.ClubRoleIdentifier.Leader] = COMMUNITY_MEMBER_ROLE_NAME_LEADER,
	[Enum.ClubRoleIdentifier.Moderator] = COMMUNITY_MEMBER_ROLE_NAME_MODERATOR,
	[Enum.ClubRoleIdentifier.Member] = COMMUNITY_MEMBER_ROLE_NAME_MEMBER,
}]==],
["CONQUEST_BRACKET_INDEXES"] = [==[{ 7, 9, 1, 2, 4 }]==],
["CONQUEST_BRACKET_NAMES"] = [==[{
	[1] = CONQUEST_BRACKET_NAME_2V2,
	[2] = CONQUEST_BRACKET_NAME_3V3,
	-- [3] = 5v5 (Deprecated)
	[4] = CONQUEST_BRACKET_NAME_RBG,
	-- [5] = Arena Skirmish (Not rated)
	-- [6] = Brawl Solo Shuffle (Not rated)
	[7] = CONQUEST_BRACKET_NAME_SOLO_SHUFFLE,
	-- [8] = Brawl Battleground Blitz (Not rated)
	[9] = CONQUEST_BRACKET_NAME_BATTLEGROUND_BLITZ,
}]==],
["CONQUEST_SIZES"] = [==[{ 1, 1, 2, 3, 10 }]==],
["CONQUEST_SIZE_STRINGS"] = [==[{ RATED_SOLO_SHUFFLE_SIZE, RATED_BG_BLITZ_SIZE, ARENA_2V2, ARENA_3V3, BATTLEGROUND_10V10 }]==],
["CONQUEST_TYPE_STRINGS"] = [==[{ ARENA, BATTLEGROUNDS, ARENA, ARENA, BATTLEGROUNDS }]==],
["COVENANT_COLORS"] = [==[{ 
	[1] = KYRIAN_BLUE_COLOR,
	[2] = VENTHYR_RED_COLOR,
	[3] = NIGHT_FAE_BLUE_COLOR,
	[4] = NECROLORD_GREEN_COLOR,

	Kyrian = KYRIAN_BLUE_COLOR,
	Venthyr = VENTHYR_RED_COLOR,
	NightFae = NIGHT_FAE_BLUE_COLOR,
	Necrolord = NECROLORD_GREEN_COLOR,
}]==],
["CRFM_TooltipMixin"] = [==[{}]==],
["CRFManagerFilterGroupButtonMixin"] = [==[{}]==],
["CRFManagerFilterRoleButtonMixin"] = [==[{}]==],
["CRFManagerMarkerTabMixin"] = [==[{}]==],
["CRFManagerRaidIconButtonMixin"] = [==[{}]==],
["CRFManagerRoleMarkerCheckMixin"] = [==[{}]==],
["CRFRaidMarkersMixin"] = [==[{}]==],
["CUSTOM_GAMEPLAY_SETTINGS_ORDER"] = [==[{
	[CONTROLS_LABEL] = 7,
	[INTERFACE_LABEL] = 8,
	[ACTIONBARS_LABEL] = 9,
	[COMBAT_LABEL] = 10,
	[SOCIAL_LABEL] = 11,
	[GAMEPAD_LABEL] = 12,
	[PING_SYSTEM_LABEL] = 13,
	[SETTINGS_KEYBINDINGS_LABEL] = 14,
	[ADVANCED_OPTIONS_LABEL] = 15,
	[NAMEPLATE_OPTIONS_LABEL] = 16
}]==],
["CUSTOM_GOSSIP_FRAME_EVENTS"] = [==[{
	"GOSSIP_SHOW",
	"GOSSIP_CLOSED",
}]==],
["CVarAccessorMixin"] = [==[{}]==],
["CalendarUtil"] = [==[{}]==],
["CallbackHandleContainerMixin"] = [==[{}]==],
["CallbackRegistrantMixin"] = [==[{}]==],
["CallbackRegistryMixin"] = [==[{}]==],
["CamelotBankPanelItemButtonMixin"] = [==[{}]==],
["CameraBaseMixin"] = [==[{}]==],
["CameraRegistry"] = [==[{ cameraTypeToFactoryFunction = {}, }]==],
["CampaignHeaderCollapsibleMixin"] = [==[{}]==],
["CampaignHeaderDisplayMixin"] = [==[{}]==],
["CampaignHeaderTooltipableMixin"] = [==[{}]==],
["CampaignLoreButtonMixin"] = [==[{}]==],
["CampaignNextObjectiveMixin"] = [==[{}]==],
["CampaignOverviewMixin"] = [==[{}]==],
["CampaignOverviewScrollFrameMixin"] = [==[{}]==],
["CampaignTooltipMixin"] = [==[{}]==],
["CampaignUtil"] = [==[{}]==],
["CastingBarMixin"] = [==[{}]==],
["CastingBarType"] = [==[{
	ApplyingCrafting = "applyingcrafting",
	ApplyingTalents = "applyingtalents",
	Standard = "standard",
	Empowered = "empowered",
	Channel = "channel",
	Uninterruptable = "uninterruptable",
	Interrupted = "interrupted",
}]==],
["CastingBarTypeInfo"] = [==[{
	[CastingBarType.ApplyingCrafting] = {
		filling = "ui-castingbar-filling-applyingcrafting",
		full = "ui-castingbar-full-applyingcrafting",
		glow = "ui-castingbar-full-glow-applyingcrafting",
		sparkFx = "CraftingGlow",
		finishAnim = "CraftingFinish",
		classicFillColor = CASTBAR_CLASSIC_YELLOW,
		classicFullColor = CASTBAR_CLASSIC_GREEN,
	},
	[CastingBarType.ApplyingTalents] = {
		filling = "ui-castingbar-filling-standard",
		full = "ui-castingbar-full-standard",
		glow = "ui-castingbar-full-glow-standard",
		sparkFx = "StandardGlow",
		classicFillColor = CASTBAR_CLASSIC_YELLOW,
		classicFullColor = CASTBAR_CLASSIC_GREEN,
	},
	[CastingBarType.Standard] = {
		filling = "ui-castingbar-filling-standard",
		full = "ui-castingbar-full-standard",
		glow = "ui-castingbar-full-glow-standard",
		sparkFx = "StandardGlow",
		finishAnim = "StandardFinish",
		classicFillColor = CASTBAR_CLASSIC_YELLOW,
		classicFullColor = CASTBAR_CLASSIC_GREEN,
	},
	[CastingBarType.Empowered] = {
		filling = "",
		full = "",
		glow = "",
		classicFillColor = CASTBAR_CLASSIC_YELLOW,
		classicFullColor = CASTBAR_CLASSIC_GREEN,
	},
	[CastingBarType.Channel] = {
		filling = "ui-castingbar-filling-channel",
		full = "ui-castingbar-full-channel",
		glow = "ui-castingbar-full-glow-channel",
		sparkFx = "ChannelShadow",
		finishAnim = "ChannelFinish",
		classicFillColor = CASTBAR_CLASSIC_GREEN,
		classicFullColor = CASTBAR_CLASSIC_GREEN,
	},
	[CastingBarType.Uninterruptable] = {
		filling = "ui-castingbar-uninterruptable",
		full = "ui-castingbar-uninterruptable",
		glow = "ui-castingbar-full-glow-standard",
		classicFillColor = CASTBAR_CLASSIC_GRAY,
		classicFullColor = CASTBAR_CLASSIC_GREEN,
	},
	[CastingBarType.Interrupted] = {
		filling = "ui-castingbar-interrupted",
		full = "ui-castingbar-interrupted",
		glow = "ui-castingbar-full-glow-standard",
		classicFillColor = CASTBAR_CLASSIC_RED,
		classicFullColor = CASTBAR_CLASSIC_RED,
	},
}]==],
["CatalogShopConstants"] = [==[{
	ScrollViewType =
	{
		List = 1,
		Grid = 2,
	},

	ScrollViewElementType =
	{
		Header = 1,
		Product = 2,
	},

	DefaultWoWAtlas = "tokens-wow-generic-large";

	MysteryTypes =
	{
		Pet = "mystery-pet",
		Mount = "mystery-mount",
	},

	Default =
	{
		PreviewBackgroundTexture = "shop-bg-map-blue",
	},

	CardTemplate =
	{
		Header = "CatalogShopSectionHeaderTemplate",
		HeaderPersonalized = "CatalogShopSectionHeaderOptOutLinkTemplate",
		Wide = "WideCatalogShopProductCardTemplate",
		WideCardToken = "WideWoWTokenCatalogShopCardTemplate",
		WideCardSubscription = "WideSubscriptionCatalogShopCardTemplate",
		WideCardGameTime = "WideGameTimeCatalogShopCardTemplate",

		Small = "SmallCatalogShopProductCardTemplate",
		SmallServices = "SmallCatalogShopServicesCardTemplate",
		SmallSubscription = "SmallCatalogShopSubscriptionCardTemplate",
		SmallGameTime = "SmallCatalogShopGameTimeCardTemplate",
		SmallTender = "SmallCatalogShopTenderCardTemplate",
		SmallToys = "SmallCatalogShopToysCardTemplate",
		SmallAccess = "SmallCatalogShopAccessCardTemplate",
		SmallDecor = "SmallCatalogShopDecorCardTemplate",
		SmallRoom = "SmallCatalogShopRoomCardTemplate",
		SmallExteriorType = "SmallCatalogShopExteriorTypeCardTemplate",

		Details = "DetailsCatalogShopProductCardTemplate",
		DetailsServices = "DetailsCatalogShopServicesCardTemplate",
		DetailsSubscription = "DetailsCatalogShopSubscriptionCardTemplate",
		DetailsGameTime = "DetailsCatalogShopGameTimeCardTemplate",
		DetailsTender = "DetailsCatalogShopTenderCardTemplate",
		DetailsToys = "DetailsCatalogShopToysCardTemplate",
		DetailsAccess = "DetailsCatalogShopAccessCardTemplate",
		DetailsDecor = "DetailsCatalogShopDecorCardTemplate",
		DetailsRoom = "DetailsCatalogShopRoomCardTemplate",
		DetailsExteriorType = "DetailsCatalogShopExteriorTypeCardTemplate"
	},

	ModelSceneContext =
	{
		SmallCard = 1,
		WideCard = 2,
		PreviewScene = 3,
	},

	ScreenPadding =
	{
		Horizontal = 100,
		Vertical = 100,
	},

	DefaultActorTag =
	{
		Pet = "pet",
		Mount = "mount",
		Toy = "actor",
		Celebrate = "fanfare",
		Transmog = "transmog",
		Decor = "decor",
	},

	ProductType =
	{
		Pet = "Pet",
		Mount = "Mount",
		Toy = "Toy",
		Transmog = "Transmog",
		Services = "Services",
		Token = "WoW Token",
		Bundle = "Bundle",
		Subscription = "Subscription",
		TradersTenders = "Tender",
		Decor = "Decor",
		Access = "Access",
		GameTime = "Game Time",
		Room = "House Room",
		HousingExteriorType = "House Exterior Type",
	},

	-- These names match up with names in CatalogShop_C::GetOtherFlavorGameData
	GameTypes =
	{
		Classic = "classic",
		Modern = "modern",
	},

	GameTypeGlobalStringTag =
	{
		Classic = CATALOG_SHOP_WOW_FLAVOR_CLASSIC,
		Modern = CATALOG_SHOP_WOW_FLAVOR_MODERN,
	},

	ShopGlobalStringTag =
	{
		MissingLicenseCaptionText = CATALOG_SHOP_MISSING_LICENSE_ITEM,
	},

	DefaultCameraTag = 
	{
		Primary = "primary",
	},

	DefaultAnimID =
	{
		MountSelfIdle = 618,
		MountSpecialAnimKit = 1371,
		PetDefault = 23877,
	},

	Celebrate =
	{
		CreatureID = 27823,
		SpellVisualID = 259750,
	},

	NoResults =
	{
		BackgroundTexture = "shop-bg-map-blue",
	},

	LicenseTermTypes =
	{
		NotApplicable = 0,
		Days = 1,
		Years = 2,
		Fixed = 3,
		Hours = 4,
		Minutes = 5,
		Weeks = 6,
		Months = 7,
	},

	CategoryLinks =
	{
		Pets = "pets",
		Mounts = "mounts",
		Transmogs = "transmogs",
		Subscriptions = "subscriptions",
		GameTime = "gametimeoffers",
		GameUpgrades = "game upgrades",
		Services = "services",
		Featured = "featured",
		Housing = "housing",
	}
}]==],
["CatalogShopDefaultProductCardMixin"] = [==[{}]==],
["CatalogShopUtil"] = [==[{
	INTERVAL_UPDATE_SECONDS_TIME = 15.0,
}]==],
["CatmullRomSplineMixin"] = [==[{}]==],
["ChannelButtonBaseMixin"] = [==[{}]==],
["ChannelFrameButtonMixin"] = [==[{}]==],
["ChannelListMixin"] = [==[{}]==],
["ChannelRosterButtonMixin"] = [==[{}]==],
["ChannelRosterMixin"] = [==[{}]==],
["CharacterFrameMixin"] = [==[{}]==],
["CharacterFrameRightPaneToggleButtonMixin"] = [==[{}]==],
["CharacterFrameSidePaneMixin"] = [==[{}]==],
["CharacterMicroButtonMixin"] = [==[{}]==],
["CharacterReagentBagMixin"] = [==[{}]==],
["CharacterStatFrameCategoryMixin"] = [==[{}]==],
["CharacterStatFrameCategoryScrollBoxElementMixin"] = [==[{}]==],
["CharacterStatFrameMixin"] = [==[{}]==],
["CharacterStatsPaneScrollBoxBaseMixin"] = [==[{}]==],
["CharacterStatsPaneScrollBoxMixin"] = [==[{}]==],
["ChatAdditionalColors"] = [==[{}]==],
["ChatAlertFrameMixin"] = [==[{}]==],
["ChatConfigFrameTabManagerMixin"] = [==[{}]==],
["ChatConfigUtil"] = [==[{}]==],
["ChatConfigWideCheckboxManagerMixin"] = [==[{}]==],
["ChatConfigWideCheckboxMixin"] = [==[{}]==],
["ChatConfigWideCheckboxState"] = [==[{
	Normal = 1,
	GrayedOut = 2,
}]==],
["ChatFrameConstants"] = [==[{
	-- Interval at which the scroll-to-bottom button in the chat frame will
	-- flash while the user has scrolled back through messages.
	ScrollToBottomFlashInterval = 0.5;

	-- Seconds between incoming whisper messages that the 'tell' sound cue
	-- will be played.
	WhisperSoundAlertCooldown = 300;

	-- Number of recently whispered players that will be remembered for
	-- tab completion.
	MaxRememberedWhisperTargets = 10;

	-- Character length at which to truncate community names for display.
	TruncatedCommunityNameLength = 12;
	TruncatedCommunityNameWithoutChannelLength = 24;
}]==],
["ChatFrameEditBoxBaseMixin"] = [==[{}]==],
["ChatFrameMenuButtonMixin"] = [==[{}]==],
["ChatFrameMixin"] = [==[{}]==],
["ChatFrameUtil"] = [==[{}]==],
["ChatTypeGroup"] = [==[{}]==],
["ChatTypeGroupInverted"] = [==[{}]==],
["ChatTypeInfo"] = [==[{}]==],
["ChatWindowTabMixin"] = [==[{}]==],
["CircularBufferMixin"] = [==[{}]==],
["CircularGiantItemButtonMixin"] = [==[{}]==],
["ClassMenu"] = [==[{}]==],
["ClassNameplateBar"] = [==[{}]==],
["ClassNameplateManaBar"] = [==[{}]==],
["ClassPowerBar"] = [==[{}]==],
["ClassResourceBarMixin"] = [==[{}]==],
["ClassTalentHelper"] = [==[{}]==],
["ClassTalentSearchMixin"] = [==[{}]==],
["ClearButtonMixin"] = [==[{}]==],
["ClickToDragMixin"] = [==[{}]==],
["ClientSceneVisManagerMixin"] = [==[{}]==],
["ClubFinderApplicantCancelButtonMixin"] = [==[{ }]==],
["ClubFinderApplicantEntryMixin"] = [==[{ }]==],
["ClubFinderApplicantInviteButtonMixin"] = [==[{ }]==],
["ClubFinderApplicantListMixin"] = [==[{ }]==],
["ClubFinderCardMixin"] = [==[{ }]==],
["ClubFinderCheckboxMixin"] = [==[{ }]==],
["ClubFinderCommunitiesCardsBaseMixin"] = [==[{ }]==],
["ClubFinderDropdownMixin"] = [==[{}]==],
["ClubFinderFilterDropdownMixin"] = [==[{}]==],
["ClubFinderGuildAndCommunityMixin"] = [==[{ }]==],
["ClubFinderGuildCardsBaseMixin"] = [==[{ }]==],
["ClubFinderInvitationsFrameMixin"] = [==[{ }]==],
["ClubFinderOptionsMixin"] = [==[{ }]==],
["ClubFinderRequestToJoinMixin"] = [==[{}]==],
["ClubFinderRoleCheckboxMixin"] = [==[{ }]==],
["ClubFinderRoleMixin"] = [==[{ }]==],
["ClubFinderSearchButtonMixin"] = [==[{ }]==],
["ClubFinderSearchEditBoxMixin"] = [==[{ }]==],
["ClubFinderTabMixin"] = [==[{ }]==],
["ClubFocusDropdownMixin"] = [==[{}]==],
["ClubLookingForDropdownMixin"] = [==[{ }]==],
["ClubTicketUtil"] = [==[{}]==],
["ClubsFinderJoinClubWarningMixin"] = [==[{ }]==],
["ClubsRecruitmentDialogMixin"] = [==[{}]==],
["CollapseAndExpandButtonMixin"] = [==[{ }]==],
["CollapseButtonMixin"] = [==[{ }]==],
["CollectionMicroButtonMixin"] = [==[{}]==],
["CollectionWardrobeUtil"] = [==[{}]==],
["CollectionsUtil"] = [==[{ }]==],
["ColorManager"] = [==[{}]==],
["ColorMixin"] = [==[{}]==],
["ColorPickerFrameMixin"] = [==[{}]==],
["ColorPickerHexBoxMixin"] = [==[{}]==],
["ColorSwatchMixin"] = [==[{}]==],
["ColorblindOverrides"] = [==[{}]==],
["ColoredProgressBarMixin"] = [==[{}]==],
["ColumnDisplayMixin"] = [==[{}]==],
["CombatAudioAlertConstants"] = [==[{
	CVars =
	{
		ENABLED_CVAR = {name = "CAAEnabled", refreshEvents = true},
		VOICE_CVAR = {name = "CAAVoice", playSample = true, categoryType = Enum.CombatAudioAlertCategory.General},
		SPEED_CVAR = {name = "CAASpeed", playSample = true, categoryType = Enum.CombatAudioAlertCategory.General},
		VOLUME_CVAR = {name = "CAAVolume", playSample = true, categoryType = Enum.CombatAudioAlertCategory.General},

		SAY_COMBAT_START_CVAR = {name = "CAASayCombatStart", refreshEvents = true},
		SAY_COMBAT_END_CVAR = {name = "CAASayCombatEnd", refreshEvents = true},

		PLAYER_HEALTH_PCT_CVAR = {name = "CAAPlayerHealthPercent", refreshEvents = true},
		PLAYER_HEALTH_FMT_CVAR = {name = "CAAPlayerHealthFormat"},
		PLAYER_HEALTH_THROTTLE_CVAR = {name = "CAAPlayerHealthThrottle", refreshThrottles = true},
		PLAYER_HEALTH_VOICE_CVAR = {name = "CAAPlayerHealthVoice", playSample = true, categoryType = Enum.CombatAudioAlertCategory.PlayerHealth},
		PLAYER_HEALTH_VOLUME_CVAR = {name = "CAAPlayerHealthVolume", playSample = true, categoryType = Enum.CombatAudioAlertCategory.PlayerHealth},

		PULSE_PLAYER_HEALTH_PCT_CVAR = {name = "CAAPulsePlayerHealthPercent", refreshEvents = true},
		PULSE_PLAYER_HEALTH_VOLUME_CVAR = {name = "CAAPulsePlayerHealthVolume", refreshPulseVolume = true},

		SAY_TARGET_NAME_CVAR = {name = "CAASayTargetName", refreshEvents = true},
		SAY_IF_TARGETED_CVAR = {name = "CAASayIfTargeted", refreshEvents = true},
		TARGET_DEATH_BEHAVIOR_CVAR = {name = "CAATargetDeathBehavior"},
		TARGET_HEALTH_PCT_CVAR = {name = "CAATargetHealthPercent", refreshEvents = true},
		TARGET_HEALTH_FMT_CVAR = {name = "CAATargetHealthFormat"},
		TARGET_HEALTH_THROTTLE_CVAR = {name = "CAATargetHealthThrottle", refreshThrottles = true},
		TARGET_HEALTH_VOICE_CVAR = {name = "CAATargetHealthVoice", playSample = true, categoryType = Enum.CombatAudioAlertCategory.TargetHealth},
		TARGET_HEALTH_VOLUME_CVAR = {name = "CAATargetHealthVolume", playSample = true, categoryType = Enum.CombatAudioAlertCategory.TargetHealth},

		PARTY_HEALTH_PCT_CVAR = {name = "CAAPartyHealthPercent", refreshEvents = true},
		PARTY_HEALTH_FREQ_CVAR = {name = "CAAPartyHealthFrequency"},
		PARTY_HEALTH_VOICE_CVAR = {name = "CAAPartyHealthVoice", playSample = true, categoryType = Enum.CombatAudioAlertCategory.PartyHealth},
		PARTY_HEALTH_VOLUME_CVAR = {name = "CAAPartyHealthVolume", playSample = true, categoryType = Enum.CombatAudioAlertCategory.PartyHealth},

		PLAYER_RESOURCE_1_PCT_CVAR = {name = "CAAResource1Percents", refreshEvents = true},
		PLAYER_RESOURCE_1_FMT_CVAR = {name = "CAAResource1Formats"},
		PLAYER_RESOURCE_1_THROTTLE_CVAR = {name = "CAAResource1Throttle", refreshThrottles = true},
		PLAYER_RESOURCE_1_VOICE_CVAR = {name = "CAAResource1Voice", playSample = true, categoryType = Enum.CombatAudioAlertCategory.PlayerResource1},
		PLAYER_RESOURCE_1_VOLUME_CVAR = {name = "CAAResource1Volume", playSample = true, categoryType = Enum.CombatAudioAlertCategory.PlayerResource1},

		PLAYER_RESOURCE_2_PCT_CVAR = {name = "CAAResource2Percents", refreshEvents = true},
		PLAYER_RESOURCE_2_FMT_CVAR = {name = "CAAResource2Formats"},
		PLAYER_RESOURCE_2_THROTTLE_CVAR = {name = "CAAResource2Throttle", refreshThrottles = true},
		PLAYER_RESOURCE_2_VOICE_CVAR = {name = "CAAResource2Voice", playSample = true, categoryType = Enum.CombatAudioAlertCategory.PlayerResource2},
		PLAYER_RESOURCE_2_VOLUME_CVAR = {name = "CAAResource2Volume", playSample = true, categoryType = Enum.CombatAudioAlertCategory.PlayerResource2},

		SAY_PLAYER_CAST_CVAR = {name = "CAAPlayerCastMode", refreshEvents = true},
		SAY_PLAYER_CAST_FMT_CVAR = {name = "CAAPlayerCastFormat"},
		SAY_PLAYER_CAST_MIN_TIME_CVAR = {name = "CAAPlayerCastMinTime"},
		SAY_PLAYER_CAST_THROTTLE_CVAR = {name = "CAAPlayerCastThrottle", refreshThrottles = true},
		SAY_PLAYER_CAST_VOICE_CVAR = {name = "CAAPlayerCastVoice", playSample = true, categoryType = Enum.CombatAudioAlertCategory.PlayerCast},
		SAY_PLAYER_CAST_VOLUME_CVAR = {name = "CAAPlayerCastVolume", playSample = true, categoryType = Enum.CombatAudioAlertCategory.PlayerCast},

		SAY_TARGET_CAST_CVAR = {name = "CAATargetCastMode", refreshEvents = true},
		SAY_TARGET_CAST_FMT_CVAR = {name = "CAATargetCastFormat"},
		SAY_TARGET_CAST_MIN_TIME_CVAR = {name = "CAATargetCastMinTime"},
		SAY_TARGET_CAST_THROTTLE_CVAR = {name = "CAATargetCastThrottle", refreshThrottles = true},
		SAY_TARGET_CAST_VOICE_CVAR = {name = "CAATargetCastVoice", playSample = true, categoryType = Enum.CombatAudioAlertCategory.TargetCast},
		SAY_TARGET_CAST_VOLUME_CVAR = {name = "CAATargetCastVolume", playSample = true, categoryType = Enum.CombatAudioAlertCategory.TargetCast},

		SAY_INTERRUPT_CAST_CVAR = {name = "CAAInterruptCast", refreshEvents = true},
		SAY_INTERRUPT_CAST_SUCCESS_CVAR = {name = "CAAInterruptCastSuccess", refreshEvents = true},

		SAY_YOUR_DEBUFFS_CVAR = {name = "CAASayYourDebuffs", refreshEvents = true},
		SAY_YOUR_DEBUFFS_FORMAT_CVAR = {name = "CAASayYourDebuffsFormat"},
		SAY_YOUR_DEBUFFS_MIN_DURATION_CVAR = {name = "CAASayYourDebuffsMinDuration"},
		SAY_YOUR_DEBUFFS_VOICE_CVAR = {name = "CAASayYourDebuffsVoice", playSample = true, categoryType = Enum.CombatAudioAlertCategory.PlayerDebuffs},
		SAY_YOUR_DEBUFFS_VOLUME_CVAR = {name = "CAASayYourDebuffsVolume", playSample = true, categoryType = Enum.CombatAudioAlertCategory.PlayerDebuffs},
		DEBUFF_SELF_ALERT_CVAR = {name = "CAADebuffSelfAlert", refreshEvents = true},
	},

	PARTY_HEALTH_UPDATE_MIN_SECONDS = 1;
	PARTY_HEALTH_UPDATE_MAX_SECONDS = 5;

	-- Tier used to preview the pulse volume when nothing is currently pulsing.
	HEALTH_PULSE_SAMPLE_PERCENT = 50;
	HEALTH_PULSE_SAMPLE_SECONDS = 3;

	-- Slider drags write their cvar on every step, so wait for the drag to settle before previewing it.
	SAMPLE_SETTLE_SECONDS = 0.2;

	ALLOW_OVERLAP_NO = false;
	ALLOW_OVERLAP_YES = true;

	COOLDOWN_VIEWER_SOUND_OFFSET = 100;
}]==],
["CombatAudioAlertManagerMixin"] = [==[{}]==],
["CombatAudioAlertPulseSoundData"] = [==[{
	[90] = 359338,
	[80] = 359340,
	[70] = 359342,
	[60] = 359347,
	[50] = 359348,
	[40] = 359349,
	[30] = 359352,
	[20] = 359353,
	[10] = 359355,
}]==],
["CombatAudioAlertUtil"] = [==[{}]==],
["CombatFeedbackText"] = [==[{ }]==],
["CombatOverrides"] = [==[{}]==],
["ComboFrameMixin"] = [==[{}]==],
["CommandLineUtil"] = [==[{}]==],
["CommunitiesAddToChatMixin"] = [==[{}]==],
["CommunitiesAvatarButtonMixin"] = [==[{}]==],
["CommunitiesAvatarPickerDialogMixin"] = [==[{}]==],
["CommunitiesCalendarButtonMixin"] = [==[{}]==],
["CommunitiesChatMixin"] = [==[{}]==],
["CommunitiesControlFrameMixin"] = [==[{}]==],
["CommunitiesEditStreamDialogMixin"] = [==[{}]==],
["CommunitiesFrameMemberListDropdownMixin"] = [==[{}]==],
["CommunitiesFrameTabMixin"] = [==[{}]==],
["CommunitiesGuildFactionBarMixin"] = [==[{}]==],
["CommunitiesGuildMemberDetailMixin"] = [==[{}]==],
["CommunitiesGuildNewsButtonMixin"] = [==[{}]==],
["CommunitiesGuildPerksButtonMixin"] = [==[{}]==],
["CommunitiesGuildPreferredPlaySettingsFrameMixin"] = [==[{}]==],
["CommunitiesGuildRewardsButtonMixin"] = [==[{}]==],
["CommunitiesGuildRewardsFrameMixin"] = [==[{ }]==],
["CommunitiesHyperlink"] = [==[{}]==],
["CommunitiesInvitationFrameMixin"] = [==[{}]==],
["CommunitiesLanguageDropdownMixin"] = [==[{}]==],
["CommunitiesListDropdownMixin"] = [==[{}]==],
["CommunitiesListEntryMixin"] = [==[{}]==],
["CommunitiesListMixin"] = [==[{}]==],
["CommunitiesMemberListEntryMixin"] = [==[{}]==],
["CommunitiesMemberListFactionButtonMixin"] = [==[{ }]==],
["CommunitiesMemberListMixin"] = [==[{}]==],
["CommunitiesNotificationSettingsDialogMixin"] = [==[{}]==],
["CommunitiesNotificationSettingsStreamEntryMixin"] = [==[{}]==],
["CommunitiesSettingsCrossFactionToggleMixin"] = [==[{ }]==],
["CommunitiesSettingsDialogMixin"] = [==[{}]==],
["CommunitiesStreamDropdownMixin"] = [==[{}]==],
["CommunitiesTicketEntryMixin"] = [==[{}]==],
["CommunitiesTicketFrameMixin"] = [==[{}]==],
["CommunitiesTicketManagerDialogMixin"] = [==[{}]==],
["CommunitiesTicketManagerScrollFrameMixin"] = [==[{}]==],
["CommunitiesUtil"] = [==[{}]==],
["CompactAuraTooltipMixin"] = [==[{}]==],
["CompactPartyFrameMixin"] = [==[{}]==],
["CompactRaidFrameContainerMixin"] = [==[{}]==],
["CompactRaidGroupTypeEnum"] = [==[{
	Raid = Enum.EditModeUnitFrameSystemIndices.Raid,
	Party = Enum.EditModeUnitFrameSystemIndices.Party,
	Arena = Enum.EditModeUnitFrameSystemIndices.Arena,
}]==],
["CompactUnitFrameCenterStatusIconMixin"] = [==[{}]==],
["CompactUnitFrameContainerMixin"] = [==[{}]==],
["CompactUnitFrameReadyCheckMixin"] = [==[{}]==],
["CompactUnitFrameUtil"] = [==[{}]==],
["CompanionConfigListButtonMixin"] = [==[{}]==],
["CompanionConfigShowAbilitiesButtonMixin"] = [==[{}]==],
["CompanionConfigSlotOptionsListMixin"] = [==[{}]==],
["CompanionConfigSlotTemplateMixin"] = [==[{}]==],
["CompanionExperienceRingFrameMixin"] = [==[{}]==],
["CompanionInfoFrameMixin"] = [==[{}]==],
["CompanionLevelFrameMixin"] = [==[{}]==],
["CompanionPortraitFrameMixin"] = [==[{}]==],
["CompositorMixin"] = [==[{}]==],
["ConfirmBNJoinGroupRequestDialogMixin"] = [==[{}]==],
["ConfirmInviteToGroupDialogMixin"] = [==[{}]==],
["ConfirmInviteToGroupReceivedDialogMixin"] = [==[{}]==],
["ConfirmInviteTravelPassConfirmationDialogMixin"] = [==[{}]==],
["ConfirmJoinGroupRequestDialogMixin"] = [==[{}]==],
["ConfirmRequestToJoinGroupDialogMixin"] = [==[{}]==],
["ConsolidatedBuffsMixin"] = [==[{}]==],
["ConsolidatedBuffsTooltipAurasMixin"] = [==[{}]==],
["ConsolidatedBuffsTooltipMixin"] = [==[{}]==],
["ContactsMenuMixin"] = [==[{}]==],
["ContainedAlertFrameMixin"] = [==[{}]==],
["ContainedAlertSubSystemMixin"] = [==[{}]==],
["ContainerFrameCurrencyBorderMixin"] = [==[{}]==],
["ContainerFrameItemButtonMixin"] = [==[{}]==],
["ContainerFramePortraitButtonMixin"] = [==[{}]==],
["ContainerFrameSettingsManager"] = [==[{}]==],
["ContentFrameMixin"] = [==[{}]==],
["ContentTrackingCheckmarkMixin"] = [==[{}]==],
["ContentTrackingElementMixin"] = [==[{}]==],
["ContentTrackingUtil"] = [==[{}]==],
["ContinuableContainer"] = [==[{}]==],
["ControlsOverrides"] = [==[{}]==],
["CooldownViewerBaseDialogMixin"] = [==[{}]==],
["CooldownViewerBaseReorderTargetMixin"] = [==[{}]==],
["CooldownViewerConstants"] = [==[{
	ITEM_USABLE_COLOR = CreateColor(1.0, 1.0, 1.0, 1.0);
	ITEM_NOT_ENOUGH_MANA_COLOR = CreateColor(0.5, 0.5, 1.0, 1.0);
	ITEM_NOT_USABLE_COLOR = CreateColor(0.4, 0.4, 0.4, 1.0);
	ITEM_NOT_IN_RANGE_COLOR = CreateColor(0.64, 0.15, 0.15, 1.0);

	ITEM_AURA_COLOR = CreateColor(1, 0.95, 0.57, 0.7);
	ITEM_COOLDOWN_COLOR = CreateColor(0, 0, 0, 0.7);
}]==],
["CooldownViewerDataStoreSerializationMixin"] = [==[{}]==],
["CooldownViewerDraggedItemBaseMixin"] = [==[{}]==],
["CooldownViewerEditAlertBaseMixin"] = [==[{}]==],
["CooldownViewerImportLayoutDialogMixin"] = [==[{}]==],
["CooldownViewerItemDataMixin"] = [==[{}]==],
["CooldownViewerItemDebuffBorderMixin"] = [==[{}]==],
["CooldownViewerLayoutManagerMixin"] = [==[{}]==],
["CooldownViewerMixin"] = [==[{}]==],
["CooldownViewerSettingsContentMixin"] = [==[{}]==],
["CooldownViewerSettingsDataProviderMixin"] = [==[{}]==],
["CooldownViewerSettingsMixin"] = [==[{}]==],
["CooldownViewerSettingsReorderMarkerMixin"] = [==[{}]==],
["CooldownViewerSettingsSearchBoxMixin"] = [==[{}]==],
["CooldownViewerSettingsTabMixin"] = [==[{}]==],
["CooldownViewerSoundData"] = [==[{
	[Enum.CooldownViewerSoundCategory.Animals] = {
		{ soundEnum = Enum.CooldownViewerSound.AnimalsCat, soundKitID = 316401, text = CDMSND_ANIMALS_CAT }, -- Cat
		{ soundEnum = Enum.CooldownViewerSound.AnimalsChicken, soundKitID = 316406, text = CDMSND_ANIMALS_CHICKEN }, -- Chicken
		{ soundEnum = Enum.CooldownViewerSound.AnimalsCow, soundKitID = 316407, text = CDMSND_ANIMALS_COW }, -- Cow
		{ soundEnum = Enum.CooldownViewerSound.AnimalsGnoll, soundKitID = 316409, text = CDMSND_ANIMALS_GNOLL }, -- Gnoll
		{ soundEnum = Enum.CooldownViewerSound.AnimalsGoat, soundKitID = 316715, text = CDMSND_ANIMALS_GOAT }, -- Goat
		{ soundEnum = Enum.CooldownViewerSound.AnimalsLion, soundKitID = 316411, text = CDMSND_ANIMALS_LION }, -- Lion
		{ soundEnum = Enum.CooldownViewerSound.AnimalsPanther, soundKitID = 316412, text = CDMSND_ANIMALS_PANTHER }, -- Panther
		{ soundEnum = Enum.CooldownViewerSound.AnimalsRattlesnake, soundKitID = 316413, text = CDMSND_ANIMALS_RATTLESNAKE }, -- Rattlesnake
		{ soundEnum = Enum.CooldownViewerSound.AnimalsSheep, soundKitID = 316414, text = CDMSND_ANIMALS_SHEEP }, -- Sheep
		{ soundEnum = Enum.CooldownViewerSound.AnimalsWolf, soundKitID = 316415, text = CDMSND_ANIMALS_WOLF }, -- Wolf
	},

	[Enum.CooldownViewerSoundCategory.Devices] = {
		{ soundEnum = Enum.CooldownViewerSound.DevicesBoatHorn, soundKitID = 316442, text = CDMSND_DEVICES_BOAT_HORN }, -- Boat Horn
		{ soundEnum = Enum.CooldownViewerSound.DevicesAirHorn, soundKitID = 316436, text = CDMSND_DEVICES_AIR_HORN }, -- Air Horn
		{ soundEnum = Enum.CooldownViewerSound.DevicesBikeHorn, soundKitID = 316713, text = CDMSND_DEVICES_BIKE_HORN }, -- Bike Horn
		{ soundEnum = Enum.CooldownViewerSound.DevicesCashRegister, soundKitID = 316446, text = CDMSND_DEVICES_CASH_REGISTER }, -- Cash Register
		{ soundEnum = Enum.CooldownViewerSound.DevicesJackpotBell, soundKitID = 316717, text = CDMSND_DEVICES_JACKPOT_BELL }, -- Jackpot Bell
		{ soundEnum = Enum.CooldownViewerSound.DevicesJackpotCoins, soundKitID = 316718, text = CDMSND_DEVICES_JACKPOT_COINS }, -- Jackpot Coins
		{ soundEnum = Enum.CooldownViewerSound.DevicesJackpotFail, soundKitID = 316719, text = CDMSND_DEVICES_JACKPOT_FAIL }, -- Jackpot Fail
		{ soundEnum = Enum.CooldownViewerSound.DevicesRotaryPhoneDial, soundKitID = 316433, text = CDMSND_DEVICES_ROTARY_PHONE_DIAL }, -- Rotary Phone Dial
		{ soundEnum = Enum.CooldownViewerSound.DevicesRotaryPhoneRing, soundKitID = 316492, text = CDMSND_DEVICES_ROTARY_PHONE_RING }, -- Rotary Phone Ring
		{ soundEnum = Enum.CooldownViewerSound.DevicesStovePipe, soundKitID = 316425, text = CDMSND_DEVICES_STOVE_PIPE }, -- Stove Pipe
		{ soundEnum = Enum.CooldownViewerSound.DevicesTrashcanLid, soundKitID = 316430, text = CDMSND_DEVICES_TRASHCAN_LID }, -- Trashcan Lid
	},

	[Enum.CooldownViewerSoundCategory.Impacts] = {
		{ soundEnum = Enum.CooldownViewerSound.ImpactsAnvilStrike, soundKitID = 316528, text = CDMSND_IMPACTS_ANVIL_STRIKE }, -- Anvil Strike
		{ soundEnum = Enum.CooldownViewerSound.ImpactsBubbleSmash, soundKitID = 316419, text = CDMSND_IMPACTS_BUBBLE_SMASH }, -- Bubble Smash
		{ soundEnum = Enum.CooldownViewerSound.ImpactsLowThud, soundKitID = 316531, text = CDMSND_IMPACTS_LOW_THUD }, -- Low Thud
		{ soundEnum = Enum.CooldownViewerSound.ImpactsMetalClanks, soundKitID = 316532, text = CDMSND_IMPACTS_METAL_CLANKS }, -- Metal Clanks
		{ soundEnum = Enum.CooldownViewerSound.ImpactsMetalRattle, soundKitID = 316486, text = CDMSND_IMPACTS_METAL_RATTLE }, -- Metal Rattle
		{ soundEnum = Enum.CooldownViewerSound.ImpactsMetalScrape, soundKitID = 316484, text = CDMSND_IMPACTS_METAL_SCRAPE }, -- Metal Scrape
		{ soundEnum = Enum.CooldownViewerSound.ImpactsMetalWarble, soundKitID = 316536, text = CDMSND_IMPACTS_METAL_WARBLE }, -- Metal Warble
		{ soundEnum = Enum.CooldownViewerSound.ImpactsPopClick, soundKitID = 316434, text = CDMSND_IMPACTS_POP_CLICK }, -- Pop Click
		{ soundEnum = Enum.CooldownViewerSound.ImpactsStrangeClang, soundKitID = 316453, text = CDMSND_IMPACTS_STRANGE_CLANG }, -- Strange Clang
		{ soundEnum = Enum.CooldownViewerSound.ImpactsSwordScrape, soundKitID = 316535, text = CDMSND_IMPACTS_SWORD_SCRAPE }, -- Sword Scrape
	},

	[Enum.CooldownViewerSoundCategory.Instruments] = {
		{ soundEnum = Enum.CooldownViewerSound.InstrumentsBellRing, soundKitID = 316493, text = CDMSND_INSTRUMENTS_BELL_RING }, -- Bell Ring
		{ soundEnum = Enum.CooldownViewerSound.InstrumentsBellTrill, soundKitID = 316712, text = CDMSND_INSTRUMENTS_BELL_TRILL }, -- Bell Trill
		{ soundEnum = Enum.CooldownViewerSound.InstrumentsBrass, soundKitID = 316722, text = CDMSND_INSTRUMENTS_BRASS }, -- Brass
		{ soundEnum = Enum.CooldownViewerSound.InstrumentsChimeAscending, soundKitID = 316447, text = CDMSND_INSTRUMENTS_CHIME_ASCENDING }, -- Chime Ascending
		{ soundEnum = Enum.CooldownViewerSound.InstrumentsGuitarChug, soundKitID = 316477, text = CDMSND_INSTRUMENTS_GUITAR_CHUG }, -- Guitar Chug
		{ soundEnum = Enum.CooldownViewerSound.InstrumentsGuitarPinch, soundKitID = 316482, text = CDMSND_INSTRUMENTS_GUITAR_PINCH }, -- Guitar Pinch
		{ soundEnum = Enum.CooldownViewerSound.InstrumentsPitchPipeDistressed, soundKitID = 316509, text = CDMSND_INSTRUMENTS_PITCH_PIPE_DISTRESSED }, -- Pitch Pipe Distressed
		{ soundEnum = Enum.CooldownViewerSound.InstrumentsPitchPipeNote, soundKitID = 316501, text = CDMSND_INSTRUMENTS_PITCH_PIPE_NOTE }, -- Pitch Pipe Note
		{ soundEnum = Enum.CooldownViewerSound.InstrumentsSynthBig, soundKitID = 316540, text = CDMSND_INSTRUMENTS_SYNTH_BIG }, -- Synth Big
		{ soundEnum = Enum.CooldownViewerSound.InstrumentsSynthBuzz, soundKitID = 316476, text = CDMSND_INSTRUMENTS_SYNTH_BUZZ }, -- Synth Buzz
		{ soundEnum = Enum.CooldownViewerSound.InstrumentsSynthHigh, soundKitID = 316460, text = CDMSND_INSTRUMENTS_SYNTH_HIGH }, -- Synth High
		{ soundEnum = Enum.CooldownViewerSound.InstrumentsWarhorn, soundKitID = 316723, text = CDMSND_INSTRUMENTS_WARHORN }, -- Warhorn
	},

	[Enum.CooldownViewerSoundCategory.Short] = {
		{ soundEnum = Enum.CooldownViewerSound.ShortBellStrike, soundKitID = 353392, text = CDMSND_SHORT_BELL_STRIKE }, -- Bell Strike
		{ soundEnum = Enum.CooldownViewerSound.ShortBellTree, soundKitID = 353387, text = CDMSND_SHORT_BELL_TREE }, -- Bell Tree
		{ soundEnum = Enum.CooldownViewerSound.ShortBigPot, soundKitID = 353388, text = CDMSND_SHORT_BIG_POT }, -- Big Pot
		{ soundEnum = Enum.CooldownViewerSound.ShortBlades, soundKitID = 353389, text = CDMSND_SHORT_BLADES }, -- Blades
		{ soundEnum = Enum.CooldownViewerSound.ShortCoffeeMug, soundKitID = 353424, text = CDMSND_SHORT_COFFEE_MUG }, -- Coffee Mug
		{ soundEnum = Enum.CooldownViewerSound.ShortCowBell, soundKitID = 353393, text = CDMSND_SHORT_COW_BELL }, -- Cow Bell
		{ soundEnum = Enum.CooldownViewerSound.ShortFingerSnap, soundKitID = 353395, text = CDMSND_SHORT_FINGER_SNAP }, -- Finger Snap
		{ soundEnum = Enum.CooldownViewerSound.ShortGuitar, soundKitID = 353404, text = CDMSND_SHORT_GUITAR }, -- Guiter
		{ soundEnum = Enum.CooldownViewerSound.ShortKalimba, soundKitID = 353405, text = CDMSND_SHORT_KALIMBA }, -- Kalimba
		{ soundEnum = Enum.CooldownViewerSound.ShortMetalBladeDrop, soundKitID = 353406, text = CDMSND_SHORT_METAL_BLADE_DROP }, -- Metal Blade Drop
		{ soundEnum = Enum.CooldownViewerSound.ShortMetalBladeOnRod, soundKitID = 353407, text = CDMSND_SHORT_METAL_BLADE_ON_ROD }, -- Metal Blade On Rod
		{ soundEnum = Enum.CooldownViewerSound.ShortMetalImpact, soundKitID = 353408, text = CDMSND_SHORT_METAL_IMPACT }, -- Metal Impact
		{ soundEnum = Enum.CooldownViewerSound.ShortMiniWoodXylophone, soundKitID = 353410, text = CDMSND_SHORT_MINI_WOOD_XYLOPHONE }, -- Mini Wood Xylophone
		{ soundEnum = Enum.CooldownViewerSound.ShortPaperCup, soundKitID = 353425, text = CDMSND_SHORT_PAPER_CUP }, -- Paper Cup
		{ soundEnum = Enum.CooldownViewerSound.ShortSheetMetal, soundKitID = 353417, text = CDMSND_SHORT_SHEET_METAL }, -- Sheet Metal
		{ soundEnum = Enum.CooldownViewerSound.ShortStovePipe, soundKitID = 353419, text = CDMSND_SHORT_STOVE_PIPE }, -- Stove Pipe
		{ soundEnum = Enum.CooldownViewerSound.ShortStovePipeBlade, soundKitID = 353420, text = CDMSND_SHORT_STOVE_PIPE_BLADE }, -- Stove Pipe Blade
		{ soundEnum = Enum.CooldownViewerSound.ShortSwordShing, soundKitID = 353421, text = CDMSND_SHORT_SWORD_SHING }, -- Sword Shing
		{ soundEnum = Enum.CooldownViewerSound.ShortSynthBleep, soundKitID = 353402, text = CDMSND_SHORT_SYNTH_BLEEP }, -- Synth Bleep
		{ soundEnum = Enum.CooldownViewerSound.ShortSynthBlurp, soundKitID = 353400, text = CDMSND_SHORT_SYNTH_BLURP }, -- Synth Blurp
		{ soundEnum = Enum.CooldownViewerSound.ShortSynthError, soundKitID = 353397, text = CDMSND_SHORT_SYNTH_ERROR }, -- Synth Error
		{ soundEnum = Enum.CooldownViewerSound.ShortSynthHigh, soundKitID = 353399, text = CDMSND_SHORT_SYNTH_HIGH }, -- Synth High
		{ soundEnum = Enum.CooldownViewerSound.ShortTriangle, soundKitID = 353423, text = CDMSND_SHORT_TRIANGLE }, -- Triangle
		{ soundEnum = Enum.CooldownViewerSound.ShortWaterDrop, soundKitID = 353426, text = CDMSND_SHORT_WATER_DROP }, -- Water Drop
		{ soundEnum = Enum.CooldownViewerSound.ShortWineBottle, soundKitID = 353427, text = CDMSND_SHORT_WINE_BOTTLE }, -- Wine Bottle
		{ soundEnum = Enum.CooldownViewerSound.ShortWoodXylophone, soundKitID = 353428, text = CDMSND_SHORT_WOOD_XYLOPHONE }, -- Wood Xylophone
	},

	[Enum.CooldownViewerSoundCategory.War2] = {
		{ soundEnum = Enum.CooldownViewerSound.War2AbstractWhoosh, soundKitID = 316731, text = CDMSND_WAR2_ABSTRACT_WHOOSH }, -- Abstract Whoosh
		{ soundEnum = Enum.CooldownViewerSound.War2Choir, soundKitID = 316733, text = CDMSND_WAR2_CHOIR }, -- Choir
		{ soundEnum = Enum.CooldownViewerSound.War2Construction, soundKitID = 316735, text = CDMSND_WAR2_CONSTRUCTION }, -- Construction
		{ soundEnum = Enum.CooldownViewerSound.War2MagicChimes, soundKitID = 316736, text = CDMSND_WAR2_MAGIC_CHIMES }, -- Magic Chimes
		{ soundEnum = Enum.CooldownViewerSound.War2PigSqueal, soundKitID = 316745, text = CDMSND_WAR2_PIG_SQUEAL }, -- Pig Squeal
		{ soundEnum = Enum.CooldownViewerSound.War2Saws, soundKitID = 316738, text = CDMSND_WAR2_SAWS }, -- Saws
		{ soundEnum = Enum.CooldownViewerSound.War2Seal, soundKitID = 316746, text = CDMSND_WAR2_SEAL }, -- Seal
		{ soundEnum = Enum.CooldownViewerSound.War2Slow, soundKitID = 316748, text = CDMSND_WAR2_SLOW }, -- Slow
		{ soundEnum = Enum.CooldownViewerSound.War2Smith, soundKitID = 316749, text = CDMSND_WAR2_SMITH }, -- Smith
		{ soundEnum = Enum.CooldownViewerSound.War2SynthStinger, soundKitID = 316739, text = CDMSND_WAR2_SYNTH_STINGER }, -- Synth Stinger
		{ soundEnum = Enum.CooldownViewerSound.War2TrumpetRally, soundKitID = 316740, text = CDMSND_WAR2_TRUMPET_RALLY }, -- Trumpet Rally
		{ soundEnum = Enum.CooldownViewerSound.War2ZippyMagic, soundKitID = 316737, text = CDMSND_WAR2_ZIPPY_MAGIC }, -- Zippy Magic
	},

	[Enum.CooldownViewerSoundCategory.War3] = {
		{ soundEnum = Enum.CooldownViewerSound.War3Bell, soundKitID = 316773, text = CDMSND_WAR3_BELL }, -- Bell
		{ soundEnum = Enum.CooldownViewerSound.War3CrunchyBell, soundKitID = 316774, text = CDMSND_WAR3_CRUNCHY_BELL }, -- Crunchy Bell
		{ soundEnum = Enum.CooldownViewerSound.War3DrumSplash, soundKitID = 316768, text = CDMSND_WAR3_DRUM_SPLASH }, -- Drum Splash
		{ soundEnum = Enum.CooldownViewerSound.War3Error, soundKitID = 316775, text = CDMSND_WAR3_ERROR }, -- Error
		{ soundEnum = Enum.CooldownViewerSound.War3Fanfare, soundKitID = 316769, text = CDMSND_WAR3_FANFARE }, -- Fanfare
		{ soundEnum = Enum.CooldownViewerSound.War3GateOpen, soundKitID = 316776, text = CDMSND_WAR3_GATE_OPEN }, -- Gate Open
		{ soundEnum = Enum.CooldownViewerSound.War3Gold, soundKitID = 316770, text = CDMSND_WAR3_GOLD }, -- Gold
		{ soundEnum = Enum.CooldownViewerSound.War3MagicShimmer, soundKitID = 316778, text = CDMSND_WAR3_MAGIC_SHIMMER }, -- Magic Shimmer
		{ soundEnum = Enum.CooldownViewerSound.War3Ringout, soundKitID = 316771, text = CDMSND_WAR3_RINGOUT }, -- Ringout
		{ soundEnum = Enum.CooldownViewerSound.War3Rooster, soundKitID = 316765, text = CDMSND_WAR3_ROOSTER }, -- Rooster
		{ soundEnum = Enum.CooldownViewerSound.War3ShimmerBell, soundKitID = 316779, text = CDMSND_WAR3_SHIMMER_BELL }, -- Shimmer Bell
		{ soundEnum = Enum.CooldownViewerSound.War3WolfHowl, soundKitID = 316766, text = CDMSND_WAR3_WOLF_HOWL }, -- Wolf Howl
	},
}]==],
["CooldownViewerUtil"] = [==[{}]==],
["CovenantCallingMixin"] = [==[{}]==],
["CovenantCallingsHeaderMixin"] = [==[{}]==],
["CovenantCelebrationBannerMixin"] = [==[{}]==],
["CovenantChoiceToastMixin"] = [==[{}]==],
["CovenantChoiceToasts"] = [==[{}]==],
["CovenantRenownToastMixin"] = [==[{}]==],
["CreateChannelPopupMixin"] = [==[{}]==],
["CurrencyContainerUtil"] = [==[{}]==],
["CurrencyDisplayGroupMixin"] = [==[{}]==],
["CurrencyHorizontalLayoutFrameMixin"] = [==[{}]==],
["CurrencyLayoutFrameIconMixin"] = [==[{}]==],
["CurrencyTemplateMixin"] = [==[{}]==],
["CurrencyTransferLogEntryMixin"] = [==[{}]==],
["CurrencyTransferLogMixin"] = [==[{}]==],
["CurrencyTransferLogToggleButtonMixin"] = [==[{}]==],
["CurrencyTransferSystemMixin"] = [==[{}]==],
["CurveConstants"] = [==[{}]==],
["CustomBindingButtonMixin"] = [==[{}]==],
["CustomBindingHandler"] = [==[{}]==],
["CustomBindingHandlerMixin"] = [==[{}]==],
["CustomBindingManager"] = [==[{}]==],
["CustomGossipFrameBaseGridMixin"] = [==[{ }]==],
["CustomGossipFrameBaseMixin"] = [==[{}]==],
["CustomGossipManagerMixin"] = [==[{}]==],
["CustomGossipOptionButtonBaseMixin"] = [==[{}]==],
["DEFAULT_CHATFRAME_COLOR"] = [==[{r = 0, g = 0, b = 0}]==],
["DEFAULT_PET_BATTLE_ABILITY_INFO"] = [==[{}]==],
["DEFAULT_TAB_SELECTED_COLOR_TABLE"] = [==[{ r = 1, g = 0.5, b = 0.25 }]==],
["DISPLAYED_COMMUNITIES_INVITATIONS"] = [==[{}]==],
["DOCKED_CHAT_FRAMES"] = [==[{}]==],
["DOCK_COPY"] = [==[{}]==],
["DRESS_UP_FRAME_QUALITY_COLORS"] = [==[{
	[Enum.ItemQuality.Poor] = "gray",
	[Enum.ItemQuality.Common] = "white",
	[Enum.ItemQuality.Uncommon] = "green",
	[Enum.ItemQuality.Rare] = "blue",
	[Enum.ItemQuality.Epic] = "purple",
	[Enum.ItemQuality.Legendary] = "orange",
	[Enum.ItemQuality.Artifact] = "artifact",
	[Enum.ItemQuality.Heirloom] = "account"
}]==],
["DamageMeterEntryMixin"] = [==[{}]==],
["DamageMeterMixin"] = [==[{}]==],
["DamageMeterSessionWindowMixin"] = [==[{}]==],
["DamageMeterSourceEntryMixin"] = [==[{}]==],
["DamageMeterSourceWindowMixin"] = [==[{}]==],
["DamageMeterSpellEntryMixin"] = [==[{}]==],
["DeadlyDebuffFrameMixin"] = [==[{}]==],
["DebuffFrameMixin"] = [==[{ }]==],
["DebugBarManager"] = [==[{ }]==],
["DecorFlipbookAnimMixin"] = [==[{}]==],
["DefaultAnimOutMixin"] = [==[{}]==],
["DefaultCompactMiniFrameOptions"] = [==[{
	displaySelectionHighlight = true,
	displayAggroHighlight = true,
	displayName = true,
	fadeOutOfRange = true,
	--displayStatusText = true,
	displayHealPrediction = true,
	--displayDispelDebuffs = true,
	hideReadyCheckIcon = true,
}]==],
["DefaultCompactMiniFrameSetUpOptions"] = [==[{
	displayBorder = true,
}]==],
["DefaultCompactNamePlateEnemyFrameOptions"] = [==[{
	displaySelectionHighlight = true,
	highlightOnMouseover = false,
	highlightNameOnMouseover = false,
	highlightOverHealthBar = false,
	displayAggroHighlight = false,
	playLoseAggroHighlight = true,
	displayName = true,
	fadeOutOfRange = false,
	displayHealPrediction = true,
	colorNameBySelection = true,
	colorHealthBySelection = true,
	considerSelectionInCombatAsHostile = true,
	brightenFriendlyPlayerHealth = true,
	smoothHealthUpdates = false,
	displayNameWhenSelected = true,
	displayNameByPlayerNameRules = true,
	greyOutWhenTapDenied = true,
	showClassificationIndicator = true,
	showPvPClassificationIndicator = true,
	showLevel = false,

	selectedBorderColor = CreateColor(1, 1, 1, .9),
	softTargetBorderColor = CreateColor(1, 1, 1, .4),
	tankBorderColor = CreateColor(1, 1, 0, .6),
	defaultBorderColor = CreateColor(0, 0, 0, 1),
}]==],
["DefaultCompactNamePlateFrameSetUpOptions"] = [==[{
	healthBarHeight = 4,
	healthBarAlpha = 0.75,
	castBarHeight = 8,
	castBarFontHeight = 10,

	castBarShieldWidth = 10,
	castBarShieldHeight = 12,

	castIconWidth = 10,
	castIconHeight = 10,
}]==],
["DefaultCompactNamePlateFriendlyFrameOptions"] = [==[{
	useClassColors = true,
	displaySelectionHighlight = true,
	highlightOnMouseover = false,
	highlightNameOnMouseover = false,
	highlightOverHealthBar = false,
	displayAggroHighlight = false,
	displayName = true,
	fadeOutOfRange = false,
	--displayStatusText = true,
	displayHealPrediction = true,
	--displayDispelDebuffs = true,
	colorNameBySelection = true,
	colorNameWithExtendedColors = true,
	colorHealthWithExtendedColors = true,
	colorHealthBySelection = true,
	considerSelectionInCombatAsHostile = true,
	brightenFriendlyPlayerHealth = true,
	smoothHealthUpdates = false,
	displayNameWhenSelected = true,
	displayNameByPlayerNameRules = true,
	showPvPClassificationIndicator = true,
	showLevel = false,

	selectedBorderColor = CreateColor(1, 1, 1, .35),
	softTargetBorderColor = CreateColor(.9, 1, .9, .25),
	tankBorderColor = CreateColor(1, 1, 0, .6),
	defaultBorderColor = CreateColor(0, 0, 0, .8),
}]==],
["DefaultCompactNamePlatePlayerFrameOptions"] = [==[{
	displaySelectionHighlight = false,
	displayAggroHighlight = false,
	displayName = false,
	fadeOutOfRange = false,
	displayHealPrediction = true,
	colorNameBySelection = true,
	smoothHealthUpdates = false,
	displayNameWhenSelected = false,
	hideCastbar = true,
	healthBarColorOverride = CreateColor(0, 1, 0),

	defaultBorderColor = CreateColor(0, 0, 0, 1),
}]==],
["DefaultCompactNamePlatePlayerFrameSetUpOptions"] = [==[{
	healthBarHeight = 4,
	healthBarAlpha = 1,
	castBarHeight = 8,
	castBarFontHeight = 10,

	castBarShieldWidth = 10,
	castBarShieldHeight = 12,

	castIconWidth = 10,
	castIconHeight = 10,
}]==],
["DefaultCompactUnitFrameOptions"] = [==[{
	useClassColors = true,
	healthBarColor = COMPACT_UNIT_FRAME_FRIENDLY_HEALTH_COLOR,
	healthBarColorBG = COMPACT_UNIT_FRAME_FRIENDLY_HEALTH_COLOR_BG,
	displaySelectionHighlight = true,
	displayAggroHighlight = true,
	displayName = true,
	fadeOutOfRange = true,
	displayStatusText = true,
	displayHealPrediction = true,
	displayRoleIcon = true,
	displayRaidRoleIcon = true,
	displayVehicleRoleIcon = true,
	displayDispelDebuffs = true,
	displayBuffs = true,
	displayDebuffs = true,
	displayOnlyDispellableDebuffs = false,
	displayLargerRoleSpecificDebuffs = true,
	raidFramesDispelIndicatorType = Enum.RaidDispelDisplayType.DisplayAll,
	raidFramesCenterBigDefensive = true,
	displayNonBossDebuffs = true,
	healthText = "none",
	displayIncomingResurrect = true,
	displayIncomingSummon = true,
	displayInOtherGroup = true,
	displayInOtherPhase = true,
	dispelIndicatorOverlayType = Enum.RaidDispelOverlayType.UseDebuffColor,
	dispelIndicatorOverlayAnimation = false,
	dispelIndicatorAnimatedBorder = false,

	--If class colors are enabled also show the class colors for npcs in your raid frames or
	--raid-frame-style party frames.
	allowClassColorsForNPCs = true,
}]==],
["DefaultCompactUnitFrameSetupOptions"] = [==[{
	displayPowerBar = true,
	displayOnlyHealerPowerBars = false,
}]==],
["DefaultScaleFrameMixin"] = [==[{}]==],
["DelvesCompanionAbilityListFrameMixin"] = [==[{}]==],
["DelvesCompanionAbilityListPagingControlsMixin"] = [==[{}]==],
["DelvesCompanionConfigurationFrameMixin"] = [==[{}]==],
["DelvesCompanionRoleDropdownMixin"] = [==[{}]==],
["DeveloperConsoleAutoCompleteMixin"] = [==[{}]==],
["DeveloperConsoleMixin"] = [==[{}]==],
["DialogHeaderMixin"] = [==[{}]==],
["DifficultyUtil"] = [==[{}]==],
["DirtiableMixin"] = [==[{}]==],
["DirtyPhaseMixin"] = [==[{}]==],
["DisabledTooltipButtonMixin"] = [==[{}]==],
["DoublyLinkedListMixin"] = [==[{nodeCount = 0}]==],
["DragIntersectionArea"] = [==[{
	Below = 1,
	Above = 2,
	Inside = 3,
}]==],
["DragonridingUtil"] = [==[{}]==],
["DressUpCustomSetDetailsPanelMixin"] = [==[{ }]==],
["DressUpCustomSetDetailsSlotMixin"] = [==[{ }]==],
["DressUpCustomSetMixin"] = [==[{ }]==],
["DressUpFrameSetSelectionLabelMixin"] = [==[{}]==],
["DressUpFrameTransmogSetButtonMixin"] = [==[{}]==],
["DressUpFrameTransmogSetMixin"] = [==[{}]==],
["DressUpModelFrameBaseMixin"] = [==[{ }]==],
["DressUpModelFrameCancelButtonMixin"] = [==[{}]==],
["DressUpModelFrameCloseButtonMixin"] = [==[{}]==],
["DressUpModelFrameLinkButtonMixin"] = [==[{}]==],
["DressUpModelFrameMaximizeMinimizeMixin"] = [==[{}]==],
["DressUpModelFrameResetButtonMixin"] = [==[{}]==],
["DropDownExpandArrowMixin"] = [==[{}]==],
["DropDownMenuButtonMixin"] = [==[{}]==],
["DropDownToggleButtonMixin"] = [==[{}]==],
["DropdownButtonProxyMixin"] = [==[{}]==],
["DropdownLoadSystemMixin"] = [==[{}]==],
["DropdownTextMixin"] = [==[{}]==],
["DropdownWithSteppersMixin"] = [==[{}]==],
["DruidComboPointBarMixin"] = [==[{}]==],
["DruidComboPointMixin"] = [==[{}]==],
["DurabilityFrameMixin"] = [==[{}]==],
["EDIT_MODE_CLASSIC_SYSTEM_MAP"] = [==[{
	[Enum.EditModeSystem.ActionBar] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.ActionBar];

	[Enum.EditModeSystem.CastBar] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.CastBar];

	[Enum.EditModeSystem.UnitFrame] = {
		[Enum.EditModeUnitFrameSystemIndices.Player] = {
			settings = {
				[Enum.EditModeUnitFrameSetting.CastBarUnderneath] = 0,
				[Enum.EditModeUnitFrameSetting.FrameSize] = 0,
			},
			anchorInfo = {
				point = "TOPLEFT",
				relativeTo = "UIParent",
				relativePoint = "TOPLEFT",
				offsetX = 4,
				offsetY = -4,
			},
		},

		[Enum.EditModeUnitFrameSystemIndices.Target] = {
			settings = {
				[Enum.EditModeUnitFrameSetting.BuffsOnTop] = 0,
				[Enum.EditModeUnitFrameSetting.FrameSize] = 0,
			},
			anchorInfo = {
				point = "TOPLEFT",
				relativeTo = "UIParent",
				relativePoint = "TOPLEFT",
				offsetX = 250,
				offsetY = -4,
			},
		},

		[Enum.EditModeUnitFrameSystemIndices.Focus] = {
			settings = {
				[Enum.EditModeUnitFrameSetting.BuffsOnTop] = 0,
				[Enum.EditModeUnitFrameSetting.UseLargerFrame] = 0,
				[Enum.EditModeUnitFrameSetting.FrameSize] = 0,
			},
			anchorInfo = {
				point = "TOPLEFT",
				relativeTo = "UIParent",
				relativePoint = "TOPLEFT",
				offsetX = 500,
				offsetY = -240,
			},
		},

		[Enum.EditModeUnitFrameSystemIndices.Party] = {
			settings = {
				[Enum.EditModeUnitFrameSetting.UseRaidStylePartyFrames] = 0,
				[Enum.EditModeUnitFrameSetting.ShowPartyFrameBackground] = 0,
				[Enum.EditModeUnitFrameSetting.UseHorizontalGroups] = 0,
				[Enum.EditModeUnitFrameSetting.DisplayBorder] = 0,
				[Enum.EditModeUnitFrameSetting.FrameHeight] = 8,
				[Enum.EditModeUnitFrameSetting.FrameWidth] = 26,
				[Enum.EditModeUnitFrameSetting.FrameSize] = 0,
				[Enum.EditModeUnitFrameSetting.SortPlayersBy] = Enum.SortPlayersBy.Group,
				[Enum.EditModeUnitFrameSetting.AuraOrganizationType] = Enum.RaidAuraOrganizationType.Legacy,
				[Enum.EditModeUnitFrameSetting.Opacity] = 100,
				[Enum.EditModeUnitFrameSetting.DebuffIconSize] = 5,
				[Enum.EditModeUnitFrameSetting.BigDefensiveIconSize] = 5,
				[Enum.EditModeUnitFrameSetting.BuffIconSize] = 5,
			},
			anchorInfo = {
				point = "TOPLEFT",
				relativeTo = "CompactRaidFrameManager",
				relativePoint = "TOPRIGHT",
				offsetX = 0,
				offsetY = -7,
			},
		},

		[Enum.EditModeUnitFrameSystemIndices.Raid] = {
			settings = {
				[Enum.EditModeUnitFrameSetting.ViewRaidSize] = Enum.ViewRaidSize.Ten,
				[Enum.EditModeUnitFrameSetting.DisplayBorder] = 0,
				[Enum.EditModeUnitFrameSetting.RaidGroupDisplayType] = Enum.RaidGroupDisplayType.SeparateGroupsVertical,
				[Enum.EditModeUnitFrameSetting.SortPlayersBy] = Enum.SortPlayersBy.Role,
				[Enum.EditModeUnitFrameSetting.FrameHeight] = 8,
				[Enum.EditModeUnitFrameSetting.FrameWidth] = 26,
				[Enum.EditModeUnitFrameSetting.FrameSize] = 0,
				[Enum.EditModeUnitFrameSetting.RowSize] = 5,
				[Enum.EditModeUnitFrameSetting.AuraOrganizationType] = Enum.RaidAuraOrganizationType.Legacy,
				[Enum.EditModeUnitFrameSetting.Opacity] = 100,
				[Enum.EditModeUnitFrameSetting.DebuffIconSize] = 5,
				[Enum.EditModeUnitFrameSetting.BigDefensiveIconSize] = 5,
				[Enum.EditModeUnitFrameSetting.BuffIconSize] = 5,
			},
			anchorInfo = {
				point = "TOPLEFT",
				relativeTo = "CompactRaidFrameManager",
				relativePoint = "TOPRIGHT",
				offsetX = 0,
				offsetY = -5,
			},
		},

		[Enum.EditModeUnitFrameSystemIndices.Boss] = {
			settings = {
				[Enum.EditModeUnitFrameSetting.UseLargerFrame] = 0,
				[Enum.EditModeUnitFrameSetting.CastBarOnSide] = 1,
				-- [Enum.EditModeUnitFrameSetting.ShowCastTime] = 0,
				[Enum.EditModeUnitFrameSetting.FrameSize] = 0,
			},
			anchorInfo = {
				point = "RIGHT",
				relativeTo = "UIParent",
				relativePoint = "RIGHT",
				offsetX = 0,
				offsetY = 0,
			},
		},

		[Enum.EditModeUnitFrameSystemIndices.Arena] = {
			settings = {
				[Enum.EditModeUnitFrameSetting.ViewArenaSize] = Enum.ViewArenaSize.Three,
				[Enum.EditModeUnitFrameSetting.FrameHeight] = 8,
				[Enum.EditModeUnitFrameSetting.FrameWidth] = 26,
				[Enum.EditModeUnitFrameSetting.DisplayBorder] = 0,
				[Enum.EditModeUnitFrameSetting.AuraOrganizationType] = Enum.RaidAuraOrganizationType.Legacy,
				[Enum.EditModeUnitFrameSetting.Opacity] = 100,
				[Enum.EditModeUnitFrameSetting.DebuffIconSize] = 5,
				[Enum.EditModeUnitFrameSetting.BigDefensiveIconSize] = 5,
				[Enum.EditModeUnitFrameSetting.BuffIconSize] = 5,
			},
			anchorInfo = {
				point = "RIGHT",
				relativeTo = "UIParent",
				relativePoint = "RIGHT",
				offsetX = 0,
				offsetY = 0,
			},
		},

		[Enum.EditModeUnitFrameSystemIndices.Pet] = {
			settings = {
				[Enum.EditModeUnitFrameSetting.FrameSize] = 0,
			},
			anchorInfo = {
				point = "CENTER",
				relativeTo = "UIParent",
				relativePoint = "CENTER",
				offsetX = 0,
				offsetY = 0,
			},
		},
	},

	[Enum.EditModeSystem.Minimap] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.Minimap];

	[Enum.EditModeSystem.EncounterBar] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.EncounterBar];

	[Enum.EditModeSystem.ExtraAbilities] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.ExtraAbilities];

	[Enum.EditModeSystem.AuraFrame] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.AuraFrame];

	[Enum.EditModeSystem.TalkingHeadFrame] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.TalkingHeadFrame];

	[Enum.EditModeSystem.ChatFrame] = {
		settings = {
			[Enum.EditModeChatFrameSetting.WidthHundreds] = 4,
			[Enum.EditModeChatFrameSetting.WidthTensAndOnes] = 30,
			[Enum.EditModeChatFrameSetting.HeightHundreds] = 1,
			[Enum.EditModeChatFrameSetting.HeightTensAndOnes] = 20,
		},
		anchorInfo = {
			point = "BOTTOMLEFT",
			relativeTo = "UIParent",
			relativePoint = "BOTTOMLEFT",
			offsetX = 35,
			offsetY = CHAT_FRAME_ANCHOR_OFFSET_Y,
		},
	},

	[Enum.EditModeSystem.VehicleLeaveButton] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.VehicleLeaveButton];

	[Enum.EditModeSystem.LootFrame] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.LootFrame];

	[Enum.EditModeSystem.HudTooltip] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.HudTooltip];

	[Enum.EditModeSystem.ObjectiveTracker] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.ObjectiveTracker];

	[Enum.EditModeSystem.MicroMenu] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.MicroMenu];

	[Enum.EditModeSystem.Bags] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.Bags];

	[Enum.EditModeSystem.StatusTrackingBar] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.StatusTrackingBar];

	[Enum.EditModeSystem.MainActionBarEndCap] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.MainActionBarEndCap];

	[Enum.EditModeSystem.DurabilityFrame] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.DurabilityFrame];

	[Enum.EditModeSystem.TimerBars] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.TimerBars];

	[Enum.EditModeSystem.SwingTimer] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.SwingTimer];

	[Enum.EditModeSystem.VehicleSeatIndicator] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.VehicleSeatIndicator];

	[Enum.EditModeSystem.ArchaeologyBar] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.ArchaeologyBar];

	[Enum.EditModeSystem.TotemActionBar] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.TotemActionBar];

	[Enum.EditModeSystem.CooldownViewer] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.CooldownViewer];

	[Enum.EditModeSystem.PersonalResourceDisplay] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.PersonalResourceDisplay];

	[Enum.EditModeSystem.EncounterEvents] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.EncounterEvents];

	[Enum.EditModeSystem.DamageMeter] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.DamageMeter];

	[Enum.EditModeSystem.RaidWarning] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.RaidWarning];

	[Enum.EditModeSystem.GroupFinder] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.GroupFinder];

	[Enum.EditModeSystem.LossOfControl] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.LossOfControl];
}]==],
["EDIT_MODE_GAMEPAD_SYSTEM_MAP"] = [==[{
	[Enum.EditModeSystem.ActionBar] = {
		[Enum.EditModeActionBarSystemIndices.StanceBar] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.ActionBar][Enum.EditModeActionBarSystemIndices.StanceBar],

		[Enum.EditModeActionBarSystemIndices.PetActionBar] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.ActionBar][Enum.EditModeActionBarSystemIndices.PetActionBar],

		[Enum.EditModeActionBarSystemIndices.PossessActionBar] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.ActionBar][Enum.EditModeActionBarSystemIndices.PossessActionBar],
	},

	[Enum.EditModeSystem.GamepadMainActionBar] = {
		settings = {
			[Enum.EditModeGamepadMainActionBarSetting.Compact] = 0,
			[Enum.EditModeGamepadMainActionBarSetting.ShowEmptyBars] = 1,
			[Enum.EditModeGamepadMainActionBarSetting.ShowButtonPrompts] = 0,
			[Enum.EditModeGamepadMainActionBarSetting.ShowHighlight] = 1,
			[Enum.EditModeGamepadMainActionBarSetting.ShouldExpand] = 1,
		},
		anchorInfo = {
			point = "BOTTOM",
			relativeTo = "UIParent",
			relativePoint="BOTTOM",
			offsetX = 0,
			offsetY = 110,
		},
	},

	[Enum.EditModeSystem.CastBar] = {
		settings = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.CastBar].settings,
		anchorInfo = {
			point = "BOTTOM",
			relativeTo = "GamepadMainActionBarFrame",
			relativePoint = "TOP",
			offsetX = 0,
			offsetY = 20,
		},
	},

	[Enum.EditModeSystem.UnitFrame] = {
		[Enum.EditModeUnitFrameSystemIndices.Player] = {
			settings = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.UnitFrame][Enum.EditModeUnitFrameSystemIndices.Player].settings,
			anchorInfo = {
				point = "BOTTOMRIGHT",
				relativeTo = "UIParent",
				relativePoint = "BOTTOM",
				offsetX = -185,
				offsetY = 295,
			},
		},

		[Enum.EditModeUnitFrameSystemIndices.Target] = {
			settings = CopySettings(EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.UnitFrame][Enum.EditModeUnitFrameSystemIndices.Target].settings,
			{
				[Enum.EditModeUnitFrameSetting.BuffsOnTop] = 1,
			}),
			anchorInfo = {
				point = "BOTTOMLEFT",
				relativeTo = "UIParent",
				relativePoint = "BOTTOM",
				offsetX = 185,
				offsetY = 295,
			},
		},

		[Enum.EditModeUnitFrameSystemIndices.Focus] = {
			settings = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.UnitFrame][Enum.EditModeUnitFrameSystemIndices.Focus].settings,
			anchorInfo = {
				point = "BOTTOMLEFT",
				relativeTo = "UIParent",
				relativePoint = "BOTTOM",
				offsetX = 386,
				offsetY = 316,
			},
		},

		[Enum.EditModeUnitFrameSystemIndices.Party] = {
			settings = CopySettings(EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.UnitFrame][Enum.EditModeUnitFrameSystemIndices.Party].settings,
			{
				[Enum.EditModeUnitFrameSetting.FrameHeight] = 0,
				[Enum.EditModeUnitFrameSetting.FrameWidth] = 0,
			}),
			anchorInfo = {
				point = "TOPLEFT",
				relativeTo = "CompactRaidFrameManager",
				relativePoint = "TOPRIGHT",
				offsetX = 30,
				offsetY = -170,
			},
		},

		[Enum.EditModeUnitFrameSystemIndices.Raid] = {
			settings = CopySettings(EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.UnitFrame][Enum.EditModeUnitFrameSystemIndices.Raid].settings,
			{
				[Enum.EditModeUnitFrameSetting.FrameHeight] = 0,
				[Enum.EditModeUnitFrameSetting.FrameWidth] = 0,
			}),
			anchorInfo = {
				point = "TOPLEFT",
				relativeTo = "CompactRaidFrameManager",
				relativePoint = "TOPRIGHT",
				offsetX = 30,
				offsetY = -150,
			},
		},

		[Enum.EditModeUnitFrameSystemIndices.Boss] = {
			settings = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.UnitFrame][Enum.EditModeUnitFrameSystemIndices.Boss].settings,
			anchorInfo = {
				point = "RIGHT",
				relativeTo = "UIParent",
				relativePoint = "RIGHT",
				offsetX = 0,
				offsetY = 0,
			},
		},

		[Enum.EditModeUnitFrameSystemIndices.Arena] = {
			settings = CopySettings(EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.UnitFrame][Enum.EditModeUnitFrameSystemIndices.Arena].settings,
			{
				[Enum.EditModeUnitFrameSetting.FrameHeight] = 0,
				[Enum.EditModeUnitFrameSetting.FrameWidth] = 0,
			}),
			anchorInfo = {
				point = "RIGHT",
				relativeTo = "UIParent",
				relativePoint = "RIGHT",
				offsetX = 0,
				offsetY = 0,
			},
		},

		[Enum.EditModeUnitFrameSystemIndices.Pet] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.UnitFrame][Enum.EditModeUnitFrameSystemIndices.Pet],
	},

	[Enum.EditModeSystem.Minimap] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.Minimap],

	[Enum.EditModeSystem.EncounterBar] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.EncounterBar],

	[Enum.EditModeSystem.ExtraAbilities] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.ExtraAbilities],

	[Enum.EditModeSystem.AuraFrame] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.AuraFrame],

	[Enum.EditModeSystem.TalkingHeadFrame] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.TalkingHeadFrame],

	[Enum.EditModeSystem.ChatFrame] = {
		settings = CopySettings(EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.ChatFrame].settings,
		{
			[Enum.EditModeChatFrameSetting.HeightTensAndOnes] = 20,
		}),
		anchorInfo = {
			point = "BOTTOMLEFT",
			relativeTo = "UIParent",
			relativePoint = "BOTTOMLEFT",
			offsetX = 55,
			offsetY = 90,
		},
	},

	[Enum.EditModeSystem.VehicleLeaveButton] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.VehicleLeaveButton],

	[Enum.EditModeSystem.LootFrame] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.LootFrame],

	[Enum.EditModeSystem.HudTooltip] = {
		settings = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.HudTooltip].settings,
		anchorInfo = {
			point = "BOTTOMRIGHT",
			relativeTo = "UIParent",
			relativePoint = "BOTTOMRIGHT",
			offsetX = -9,
			offsetY = 9,
		},
	},

	[Enum.EditModeSystem.ObjectiveTracker] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.ObjectiveTracker],

	[Enum.EditModeSystem.MicroMenu] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.MicroMenu],

	[Enum.EditModeSystem.Bags] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.Bags],

	[Enum.EditModeSystem.StatusTrackingBar] = {
		[Enum.EditModeStatusTrackingBarSystemIndices.StatusTrackingBar1] = {
			settings = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.StatusTrackingBar][Enum.EditModeStatusTrackingBarSystemIndices.StatusTrackingBar1].settings,
			anchorInfo = {
				point = "BOTTOM",
				relativeTo = "StatusTrackingBarManager",
				relativePoint = "BOTTOM",
				offsetX = 0,
				offsetY = 0,
			},
		},
		[Enum.EditModeStatusTrackingBarSystemIndices.StatusTrackingBar2] = {
			settings = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.StatusTrackingBar][Enum.EditModeStatusTrackingBarSystemIndices.StatusTrackingBar2].settings,
			anchorInfo = {
				point = "BOTTOM",
				relativeTo = "StatusTrackingBarManager",
				relativePoint = "BOTTOM",
				offsetX = 0,
				offsetY = 17,
			},
		},
	},

	[Enum.EditModeSystem.MainActionBarEndCap] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.MainActionBarEndCap],

	[Enum.EditModeSystem.DurabilityFrame] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.DurabilityFrame],

	[Enum.EditModeSystem.TimerBars] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.TimerBars],

	[Enum.EditModeSystem.SwingTimer] = {
		[Enum.EditModeSwingTimerSystemIndices.MainHand] = {
			settings = CopySettings(EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.SwingTimer][Enum.EditModeSwingTimerSystemIndices.MainHand].settings,
			{
				[Enum.EditModeSwingTimerSetting.Width] = 120,
				[Enum.EditModeSwingTimerSetting.Height] = 6,
			}),
			-- Swing timers are stacked by the bottom managed frame container; these anchors only take effect once a bar is moved out of it.
			anchorInfo = {
				point = "BOTTOM",
				relativeTo = "UIParent",
				relativePoint = "BOTTOM",
				offsetX = 0,
				offsetY = 450,
			},
		},
		[Enum.EditModeSwingTimerSystemIndices.OffHand] = {
			settings = CopySettings(EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.SwingTimer][Enum.EditModeSwingTimerSystemIndices.OffHand].settings,
			{
				[Enum.EditModeSwingTimerSetting.Width] = 120,
				[Enum.EditModeSwingTimerSetting.Height] = 6,
			}),
			-- Swing timers are stacked by the bottom managed frame container; these anchors only take effect once a bar is moved out of it.
			anchorInfo = {
				point = "BOTTOM",
				relativeTo = "UIParent",
				relativePoint = "BOTTOM",
				offsetX = 0,
				offsetY = 425,
			},
		},
		[Enum.EditModeSwingTimerSystemIndices.Ranged] = {
			settings = CopySettings(EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.SwingTimer][Enum.EditModeSwingTimerSystemIndices.Ranged].settings,
			{
				[Enum.EditModeSwingTimerSetting.Width] = 120,
				[Enum.EditModeSwingTimerSetting.Height] = 6,
			}),
			-- Swing timers are stacked by the bottom managed frame container; these anchors only take effect once a bar is moved out of it.
			anchorInfo = {
				point = "BOTTOM",
				relativeTo = "UIParent",
				relativePoint = "BOTTOM",
				offsetX = 0,
				offsetY = 400,
			},
		},
	},

	[Enum.EditModeSystem.VehicleSeatIndicator] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.VehicleSeatIndicator],

	[Enum.EditModeSystem.ArchaeologyBar] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.ArchaeologyBar],

	[Enum.EditModeSystem.TotemActionBar] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.TotemActionBar],

	[Enum.EditModeSystem.CooldownViewer] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.CooldownViewer],

	[Enum.EditModeSystem.PersonalResourceDisplay] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.PersonalResourceDisplay],

	[Enum.EditModeSystem.EncounterEvents] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.EncounterEvents],

	[Enum.EditModeSystem.DamageMeter] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.DamageMeter],

	[Enum.EditModeSystem.RaidWarning] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.RaidWarning],

	[Enum.EditModeSystem.GroupFinder] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.GroupFinder],

	[Enum.EditModeSystem.LossOfControl] = EDIT_MODE_MODERN_SYSTEM_MAP[Enum.EditModeSystem.LossOfControl],
}]==],
["EDIT_MODE_MODERN_SYSTEM_MAP"] = [==[{
	[Enum.EditModeSystem.ActionBar] = {
		[Enum.EditModeActionBarSystemIndices.MainBar] = {
			settings = {
				[Enum.EditModeActionBarSetting.Orientation] = Enum.ActionBarOrientation.Horizontal,
				[Enum.EditModeActionBarSetting.NumRows] = 1,
				[Enum.EditModeActionBarSetting.NumIcons] = 12,
				[Enum.EditModeActionBarSetting.IconSize] = 5,
				[Enum.EditModeActionBarSetting.IconPadding] = 2,
				[Enum.EditModeActionBarSetting.HideBarArt] = 0,
				[Enum.EditModeActionBarSetting.HideBarScrolling] = 0,
				[Enum.EditModeActionBarSetting.AlwaysShowButtons] = 1,
			},
			anchorInfo = {
				point = MAIN_ACTION_BAR_POINT,
				relativeTo = MAIN_ACTION_BAR_RELATIVE_TO,
				relativePoint = MAIN_ACTION_BAR_RELATIVE_POINT,
				offsetX = MAIN_ACTION_BAR_OFFSET_X,
				offsetY = MAIN_ACTION_BAR_OFFSET_Y,
				bottomBarOffsetX = 0,
			},
		},

		[Enum.EditModeActionBarSystemIndices.Bar2] = {
			settings = {
				[Enum.EditModeActionBarSetting.Orientation] = Enum.ActionBarOrientation.Horizontal,
				[Enum.EditModeActionBarSetting.NumRows] = 1,
				[Enum.EditModeActionBarSetting.NumIcons] = 12,
				[Enum.EditModeActionBarSetting.IconSize] = 5,
				[Enum.EditModeActionBarSetting.IconPadding] = 2,
				[Enum.EditModeActionBarSetting.VisibleSetting] = Enum.ActionBarVisibleSetting.Always,
				[Enum.EditModeActionBarSetting.AlwaysShowButtons] = 1,
			},
			anchorInfo = {
				point = ACTION_BAR_2_ANCHOR_POINT,
				relativeTo = ACTION_BAR_2_RELATIVE_TO,
				relativePoint = ACTION_BAR_2_RELATIVE_POINT,
				offsetX = ACTION_BAR_2_OFFSET_X,
				offsetY = ACTION_BAR_2_OFFSET_Y,
				bottomBarOffsetX = ACTION_BAR_2_BOTTOM_BAR_OFFSET_X,
			},
		},

		[Enum.EditModeActionBarSystemIndices.Bar3] = {
			settings = {
				[Enum.EditModeActionBarSetting.Orientation] = Enum.ActionBarOrientation.Horizontal,
				[Enum.EditModeActionBarSetting.NumRows] = 1,
				[Enum.EditModeActionBarSetting.NumIcons] = 12,
				[Enum.EditModeActionBarSetting.IconSize] = 5,
				[Enum.EditModeActionBarSetting.IconPadding] = 2,
				[Enum.EditModeActionBarSetting.VisibleSetting] = Enum.ActionBarVisibleSetting.Always,
				[Enum.EditModeActionBarSetting.AlwaysShowButtons] = 1,
			},
			anchorInfo = {
				point = ACTION_BAR_3_ANCHOR_POINT,
				relativeTo = ACTION_BAR_3_RELATIVE_TO,
				relativePoint = ACTION_BAR_3_RELATIVE_POINT,
				offsetX = ACTION_BAR_3_OFFSET_X,
				offsetY = ACTION_BAR_3_OFFSET_Y,
				bottomBarOffsetX = ACTION_BAR_3_BOTTOM_BAR_OFFSET_X,
				bottomBarExcludeFromStackIncrement = ACTION_BAR_3_BOTTOM_BAR_EXCLUDE_FROM_STACK_INCREMENT,
			},
		},

		[Enum.EditModeActionBarSystemIndices.RightBar1] = {
			settings = {
				[Enum.EditModeActionBarSetting.Orientation] = Enum.ActionBarOrientation.Vertical,
				[Enum.EditModeActionBarSetting.NumRows] = 1,
				[Enum.EditModeActionBarSetting.NumIcons] = 12,
				[Enum.EditModeActionBarSetting.IconSize] = 5,
				[Enum.EditModeActionBarSetting.IconPadding] = 2,
				[Enum.EditModeActionBarSetting.VisibleSetting] = Enum.ActionBarVisibleSetting.Always,
				[Enum.EditModeActionBarSetting.AlwaysShowButtons] = 1,
			},
			anchorInfo = {
				point = "RIGHT",
				relativeTo = "UIParent",
				relativePoint = "RIGHT",
				offsetX = RIGHT_ACTION_BAR_DEFAULT_OFFSET_X,
				offsetY = RIGHT_ACTION_BAR_DEFAULT_OFFSET_Y,
			},
		},

		[Enum.EditModeActionBarSystemIndices.RightBar2] = {
			settings = {
				[Enum.EditModeActionBarSetting.Orientation] = Enum.ActionBarOrientation.Vertical,
				[Enum.EditModeActionBarSetting.NumRows] = 1,
				[Enum.EditModeActionBarSetting.NumIcons] = 12,
				[Enum.EditModeActionBarSetting.IconSize] = 5,
				[Enum.EditModeActionBarSetting.IconPadding] = 2,
				[Enum.EditModeActionBarSetting.VisibleSetting] = Enum.ActionBarVisibleSetting.Always,
				[Enum.EditModeActionBarSetting.AlwaysShowButtons] = 1,
			},
			anchorInfo = {
				point = "RIGHT",
				relativeTo = "UIParent",
				relativePoint = "RIGHT",
				offsetX = RIGHT_ACTION_BAR_DEFAULT_OFFSET_X,
				offsetY = RIGHT_ACTION_BAR_DEFAULT_OFFSET_Y,
			},
		},

		[Enum.EditModeActionBarSystemIndices.ExtraBar1] = {
			settings = {
				[Enum.EditModeActionBarSetting.Orientation] = Enum.ActionBarOrientation.Horizontal,
				[Enum.EditModeActionBarSetting.NumRows] = 1,
				[Enum.EditModeActionBarSetting.NumIcons] = 12,
				[Enum.EditModeActionBarSetting.IconSize] = 5,
				[Enum.EditModeActionBarSetting.IconPadding] = 2,
				[Enum.EditModeActionBarSetting.VisibleSetting] = Enum.ActionBarVisibleSetting.Always,
				[Enum.EditModeActionBarSetting.AlwaysShowButtons] = 1,
			},
			anchorInfo = {
				point = "TOP",
				relativeTo = "UIParent",
				relativePoint = "CENTER",
				offsetX = 0,
				offsetY = 0,
			},
		},

		[Enum.EditModeActionBarSystemIndices.ExtraBar2] = {
			settings = {
				[Enum.EditModeActionBarSetting.Orientation] = Enum.ActionBarOrientation.Horizontal,
				[Enum.EditModeActionBarSetting.NumRows] = 1,
				[Enum.EditModeActionBarSetting.NumIcons] = 12,
				[Enum.EditModeActionBarSetting.IconSize] = 5,
				[Enum.EditModeActionBarSetting.IconPadding] = 2,
				[Enum.EditModeActionBarSetting.VisibleSetting] = Enum.ActionBarVisibleSetting.Always,
				[Enum.EditModeActionBarSetting.AlwaysShowButtons] = 1,
			},
			anchorInfo = {
				point = "TOP",
				relativeTo = "UIParent",
				relativePoint = "CENTER",
				offsetX = 0,
				offsetY = -50,
			},
		},

		[Enum.EditModeActionBarSystemIndices.ExtraBar3] = {
			settings = {
				[Enum.EditModeActionBarSetting.Orientation] = Enum.ActionBarOrientation.Horizontal,
				[Enum.EditModeActionBarSetting.NumRows] = 1,
				[Enum.EditModeActionBarSetting.NumIcons] = 12,
				[Enum.EditModeActionBarSetting.IconSize] = 5,
				[Enum.EditModeActionBarSetting.IconPadding] = 2,
				[Enum.EditModeActionBarSetting.VisibleSetting] = Enum.ActionBarVisibleSetting.Always,
				[Enum.EditModeActionBarSetting.AlwaysShowButtons] = 1,
			},
			anchorInfo = {
				point = "TOP",
				relativeTo = "UIParent",
				relativePoint = "CENTER",
				offsetX = 0,
				offsetY = -100,
			},
		},

		[Enum.EditModeActionBarSystemIndices.StanceBar] = {
			settings = {
				[Enum.EditModeActionBarSetting.Orientation] = Enum.ActionBarOrientation.Horizontal,
				[Enum.EditModeActionBarSetting.NumRows] = 1,
				[Enum.EditModeActionBarSetting.IconSize] = 5,
				[Enum.EditModeActionBarSetting.IconPadding] = 2,
			},
			anchorInfo = {
				point = "BOTTOM",
				relativeTo = "UIParent",
				relativePoint = "BOTTOM",
				offsetX = 0,
				offsetY = MAIN_ACTION_BAR_OFFSET_Y,
				bottomBarOffsetX = BOTTOM_ACTION_BAR_DEFAULT_OFFSET_X,
			},
		},

		[Enum.EditModeActionBarSystemIndices.PetActionBar] = {
			settings = {
				[Enum.EditModeActionBarSetting.Orientation] = Enum.ActionBarOrientation.Horizontal,
				[Enum.EditModeActionBarSetting.NumRows] = 1,
				[Enum.EditModeActionBarSetting.IconSize] = 5,
				[Enum.EditModeActionBarSetting.IconPadding] = 2,
				[Enum.EditModeActionBarSetting.AlwaysShowButtons] = 0,
			},
			anchorInfo = {
				point = "BOTTOM",
				relativeTo = "UIParent",
				relativePoint = "BOTTOM",
				offsetX = 0,
				offsetY = MAIN_ACTION_BAR_OFFSET_Y,
				bottomBarOffsetX = BOTTOM_ACTION_BAR_DEFAULT_OFFSET_X,
			},
		},

		[Enum.EditModeActionBarSystemIndices.PossessActionBar] = {
			settings = {
				[Enum.EditModeActionBarSetting.Orientation] = Enum.ActionBarOrientation.Horizontal,
				[Enum.EditModeActionBarSetting.NumRows] = 1,
				[Enum.EditModeActionBarSetting.IconSize] = 5,
				[Enum.EditModeActionBarSetting.IconPadding] = 2,
			},
			anchorInfo = {
				point = "BOTTOM",
				relativeTo = "UIParent",
				relativePoint = "BOTTOM",
				offsetX = 0,
				offsetY = MAIN_ACTION_BAR_OFFSET_Y,
				bottomBarOffsetX = BOTTOM_ACTION_BAR_DEFAULT_OFFSET_X,
			},
		},
	},

	-- Note: The anchorInfo here doesn't actually get applied because cast bar is a bottom managed frame
	-- We still need to include it though, and if the player moves the cast bar it is updated and used
	[Enum.EditModeSystem.CastBar] = {
		settings = {
			[Enum.EditModeCastBarSetting.BarSize] = 0,
			[Enum.EditModeCastBarSetting.LockToPlayerFrame] = 0,
			[Enum.EditModeCastBarSetting.ShowCastTime] = 0,
		},
		anchorInfo = {
			point = "CENTER",
			relativeTo = "UIParent",
			relativePoint = "CENTER",
			offsetX = 0,
			offsetY = 0,
		},
	},

	[Enum.EditModeSystem.UnitFrame] = {
		[Enum.EditModeUnitFrameSystemIndices.Player] = {
			settings = {
				[Enum.EditModeUnitFrameSetting.CastBarUnderneath] = 0,
				[Enum.EditModeUnitFrameSetting.FrameSize] = 0,
			},
			anchorInfo = {
				point = "BOTTOMRIGHT",
				relativeTo = "UIParent",
				relativePoint = "BOTTOM",
				offsetX = -300,
				offsetY = 250,
			},
		},

		[Enum.EditModeUnitFrameSystemIndices.Target] = {
			settings = {
				[Enum.EditModeUnitFrameSetting.BuffsOnTop] = 0,
				[Enum.EditModeUnitFrameSetting.FrameSize] = 0,
			},
			anchorInfo = {
				point = "BOTTOMLEFT",
				relativeTo = "UIParent",
				relativePoint = "BOTTOM",
				offsetX = 300,
				offsetY = 250,
			},
		},

		[Enum.EditModeUnitFrameSystemIndices.Focus] = {
			settings = {
				[Enum.EditModeUnitFrameSetting.BuffsOnTop] = 0,
				[Enum.EditModeUnitFrameSetting.UseLargerFrame] = 0,
				[Enum.EditModeUnitFrameSetting.FrameSize] = 0,
			},
			anchorInfo = {
				point = "BOTTOMLEFT",
				relativeTo = "UIParent",
				relativePoint = "BOTTOM",
				offsetX = 520,
				offsetY = 265,
			},
		},

		[Enum.EditModeUnitFrameSystemIndices.Party] = {
			settings = {
				[Enum.EditModeUnitFrameSetting.UseRaidStylePartyFrames] = 0,
				[Enum.EditModeUnitFrameSetting.ShowPartyFrameBackground] = 0,
				[Enum.EditModeUnitFrameSetting.UseHorizontalGroups] = 0,
				[Enum.EditModeUnitFrameSetting.DisplayBorder] = 0,
				[Enum.EditModeUnitFrameSetting.FrameHeight] = 8,
				[Enum.EditModeUnitFrameSetting.FrameWidth] = 26,
				[Enum.EditModeUnitFrameSetting.FrameSize] = 0,
				[Enum.EditModeUnitFrameSetting.SortPlayersBy] = Enum.SortPlayersBy.Group,
				[Enum.EditModeUnitFrameSetting.AuraOrganizationType] = Enum.RaidAuraOrganizationType.Legacy,
				[Enum.EditModeUnitFrameSetting.Opacity] = 100,
				[Enum.EditModeUnitFrameSetting.DebuffIconSize] = 5,
				[Enum.EditModeUnitFrameSetting.BigDefensiveIconSize] = 5,
				[Enum.EditModeUnitFrameSetting.BuffIconSize] = 5,
			},
			anchorInfo = {
				point = "TOPLEFT",
				relativeTo = "CompactRaidFrameManager",
				relativePoint = "TOPRIGHT",
				offsetX = 0,
				offsetY = -7,
			},
		},

		[Enum.EditModeUnitFrameSystemIndices.Raid] = {
			settings = {
				[Enum.EditModeUnitFrameSetting.ViewRaidSize] = Enum.ViewRaidSize.Ten,
				[Enum.EditModeUnitFrameSetting.DisplayBorder] = 0,
				[Enum.EditModeUnitFrameSetting.RaidGroupDisplayType] = Enum.RaidGroupDisplayType.SeparateGroupsVertical,
				[Enum.EditModeUnitFrameSetting.SortPlayersBy] = Enum.SortPlayersBy.Role,
				[Enum.EditModeUnitFrameSetting.FrameHeight] = 8,
				[Enum.EditModeUnitFrameSetting.FrameWidth] = 26,
				[Enum.EditModeUnitFrameSetting.FrameSize] = 0,
				[Enum.EditModeUnitFrameSetting.RowSize] = 5,
				[Enum.EditModeUnitFrameSetting.AuraOrganizationType] = Enum.RaidAuraOrganizationType.Legacy,
				[Enum.EditModeUnitFrameSetting.Opacity] = 100,
				[Enum.EditModeUnitFrameSetting.DebuffIconSize] = 5,
				[Enum.EditModeUnitFrameSetting.BigDefensiveIconSize] = 5,
				[Enum.EditModeUnitFrameSetting.BuffIconSize] = 5,
			},
			anchorInfo = {
				point = "TOPLEFT",
				relativeTo = "CompactRaidFrameManager",
				relativePoint = "TOPRIGHT",
				offsetX = 0,
				offsetY = -5,
			},
		},

		[Enum.EditModeUnitFrameSystemIndices.Boss] = {
			settings = {
				[Enum.EditModeUnitFrameSetting.UseLargerFrame] = 0,
				[Enum.EditModeUnitFrameSetting.CastBarOnSide] = 1,
				-- [Enum.EditModeUnitFrameSetting.ShowCastTime] = 0,
				[Enum.EditModeUnitFrameSetting.FrameSize] = 0,
			},
			anchorInfo = {
				point = "RIGHT",
				relativeTo = "UIParent",
				relativePoint = "RIGHT",
				offsetX = 0,
				offsetY = 0,
			},
		},

		[Enum.EditModeUnitFrameSystemIndices.Arena] = {
			settings = {
				[Enum.EditModeUnitFrameSetting.ViewArenaSize] = Enum.ViewArenaSize.Three,
				[Enum.EditModeUnitFrameSetting.FrameHeight] = 8,
				[Enum.EditModeUnitFrameSetting.FrameWidth] = 26,
				[Enum.EditModeUnitFrameSetting.DisplayBorder] = 0,
				[Enum.EditModeUnitFrameSetting.AuraOrganizationType] = Enum.RaidAuraOrganizationType.Legacy,
				[Enum.EditModeUnitFrameSetting.Opacity] = 100,
				[Enum.EditModeUnitFrameSetting.DebuffIconSize] = 5,
				[Enum.EditModeUnitFrameSetting.BigDefensiveIconSize] = 5,
				[Enum.EditModeUnitFrameSetting.BuffIconSize] = 5,
			},
			anchorInfo = {
				point = "RIGHT",
				relativeTo = "UIParent",
				relativePoint = "RIGHT",
				offsetX = 0,
				offsetY = 0,
			},
		},

		[Enum.EditModeUnitFrameSystemIndices.Pet] = {
			settings = {
				[Enum.EditModeUnitFrameSetting.FrameSize] = 0,
			},
			anchorInfo = {
				point = "CENTER",
				relativeTo = "UIParent",
				relativePoint = "CENTER",
				offsetX = 0,
				offsetY = 0,
			},
		},
	},

	[Enum.EditModeSystem.Minimap] = {
		settings = {
			[Enum.EditModeMinimapSetting.HeaderUnderneath] = 0,
			[Enum.EditModeMinimapSetting.RotateMinimap] = 0,
			[Enum.EditModeMinimapSetting.Size] = 5,
			[Enum.EditModeMinimapSetting.IconScale] = 5,
		},
		anchorInfo = {
			point = "TOPRIGHT",
			relativeTo = "UIParent",
			relativePoint = "TOPRIGHT",
			offsetX = 0,
			offsetY = 0,
		},
	},

	[Enum.EditModeSystem.EncounterBar] = {
		settings = {
		},
		anchorInfo = {
			point = "BOTTOM",
			relativeTo = "UIParent",
			relativePoint = "BOTTOM",
			offsetX = 0,
			offsetY = MAIN_ACTION_BAR_OFFSET_Y,
		},
	},

	[Enum.EditModeSystem.ExtraAbilities] = {
		settings = {
		},
		anchorInfo = {
			point = "BOTTOM",
			relativeTo = "UIParent",
			relativePoint = "BOTTOM",
			offsetX = 0,
			offsetY = MAIN_ACTION_BAR_OFFSET_Y,
		},
	},

	[Enum.EditModeSystem.AuraFrame] = {
		[Enum.EditModeAuraFrameSystemIndices.BuffFrame] = {
			settings = {
				[Enum.EditModeAuraFrameSetting.Orientation] = Enum.AuraFrameOrientation.Horizontal,
				[Enum.EditModeAuraFrameSetting.IconWrap] = Enum.AuraFrameIconWrap.Down,
				[Enum.EditModeAuraFrameSetting.IconDirection] = Enum.AuraFrameIconDirection.Left,
				[Enum.EditModeAuraFrameSetting.IconLimitBuffFrame] = 11,
				[Enum.EditModeAuraFrameSetting.IconSize] = 5,
				[Enum.EditModeAuraFrameSetting.IconPadding] = 5,
			},
			anchorInfo = {
				point = "TOPRIGHT",
				relativeTo = "UIParent",
				relativePoint = "TOPRIGHT",
				offsetX = -255,
				offsetY = -10,
			},
		},
		[Enum.EditModeAuraFrameSystemIndices.DebuffFrame] = {
			settings = {
				[Enum.EditModeAuraFrameSetting.Orientation] = Enum.AuraFrameOrientation.Horizontal,
				[Enum.EditModeAuraFrameSetting.IconWrap] = Enum.AuraFrameIconWrap.Down,
				[Enum.EditModeAuraFrameSetting.IconDirection] = Enum.AuraFrameIconDirection.Left,
				[Enum.EditModeAuraFrameSetting.IconLimitDebuffFrame] = 8,
				[Enum.EditModeAuraFrameSetting.IconSize] = 5,
				[Enum.EditModeAuraFrameSetting.IconPadding] = 5,
				[Enum.EditModeAuraFrameSetting.ShowDispelType] = 1,
			},
			anchorInfo = {
				point = "TOPRIGHT",
				relativeTo = "UIParent",
				relativePoint = "TOPRIGHT",
				offsetX = -270,
				offsetY = -155,
			},
		},
		[Enum.EditModeAuraFrameSystemIndices.ExternalDefensivesFrame] = {
			settings = {
				[Enum.EditModeAuraFrameSetting.Orientation] = Enum.AuraFrameOrientation.Horizontal,
				[Enum.EditModeAuraFrameSetting.IconWrap] = Enum.AuraFrameIconWrap.Down,
				[Enum.EditModeAuraFrameSetting.IconDirection] = Enum.AuraFrameIconDirection.Right,
				[Enum.EditModeAuraFrameSetting.IconLimitBuffFrame] = 11,
				[Enum.EditModeAuraFrameSetting.IconSize] = 5,
				[Enum.EditModeAuraFrameSetting.IconPadding] = 5,
				[Enum.EditModeAuraFrameSetting.VisibleSetting] = Enum.AuraFrameVisibleSetting.Always,
				[Enum.EditModeAuraFrameSetting.Opacity] = 100,
			},
			anchorInfo = {
				point = "TOP",
				relativeTo = "UIParent",
				relativePoint = "TOP",
				offsetX = 0,
				offsetY = -25,
			},
		},
	},

	[Enum.EditModeSystem.TalkingHeadFrame] = {
		settings = {
		},
		anchorInfo = {
			point = "BOTTOM",
			relativeTo = "UIParent",
			relativePoint = "BOTTOM",
			offsetX = 0,
			offsetY = MAIN_ACTION_BAR_OFFSET_Y,
		},
	},

	[Enum.EditModeSystem.ChatFrame] = {
		settings = {
			[Enum.EditModeChatFrameSetting.WidthHundreds] = 4,
			[Enum.EditModeChatFrameSetting.WidthTensAndOnes] = 30,
			[Enum.EditModeChatFrameSetting.HeightHundreds] = 1,
			[Enum.EditModeChatFrameSetting.HeightTensAndOnes] = 70,
		},
		anchorInfo = {
			point = "BOTTOMLEFT",
			relativeTo = "UIParent",
			relativePoint = "BOTTOMLEFT",
			offsetX = 35,
			offsetY = CHAT_FRAME_ANCHOR_OFFSET_Y,
		},
	},

	[Enum.EditModeSystem.VehicleLeaveButton] = {
		settings = {
		},
		anchorInfo = {
			point = "BOTTOM",
			relativeTo = "UIParent",
			relativePoint = "BOTTOM",
			offsetX = 0,
			offsetY = MAIN_ACTION_BAR_OFFSET_Y,
			bottomBarOffsetX = BOTTOM_ACTION_BAR_DEFAULT_OFFSET_X,
		},
	},

	[Enum.EditModeSystem.LootFrame] = {
		settings = {
		},
		anchorInfo = {
			point = "TOPLEFT",
			relativeTo = "UIParent",
			relativePoint = "TOPLEFT",
			offsetX = 16,
			offsetY = -116,
		},
	},

	[Enum.EditModeSystem.HudTooltip] = {
		settings = {
		},
		anchorInfo = {
			point = "BOTTOMRIGHT",
			relativeTo = "UIParent",
			relativePoint = "BOTTOMRIGHT",
			offsetX = -9,
			offsetY = 85,
		},
	},

	[Enum.EditModeSystem.ObjectiveTracker] = {
		settings = {
			[Enum.EditModeObjectiveTrackerSetting.Height] = 40,
			[Enum.EditModeObjectiveTrackerSetting.Opacity] = 0,
			[Enum.EditModeObjectiveTrackerSetting.TextSize] = 0,
		},
		anchorInfo = {
			point = "TOPRIGHT",
			relativeTo = "UIParent",
			relativePoint = "TOPRIGHT",
			offsetX = -110,
			offsetY = -275,
		},
	},

	[Enum.EditModeSystem.MicroMenu] = {
		settings = {
			[Enum.EditModeMicroMenuSetting.Orientation] = Enum.MicroMenuOrientation.Horizontal,
			[Enum.EditModeMicroMenuSetting.Order] = Enum.MicroMenuOrder.Default,
			[Enum.EditModeMicroMenuSetting.Size] = 6,
		},
		anchorInfo = {
			point = MICRO_MENU_ANCHOR_POINT,
			relativeTo = MICRO_MENU_ANCHOR_RELATIVE_TO,
			relativePoint = MICRO_MENU_ANCHOR_RELATIVE_POINT,
			offsetX = MICRO_MENU_ANCHOR_OFFSET_X,
			offsetY = MICRO_MENU_ANCHOR_OFFSET_Y,
		},
	},

	[Enum.EditModeSystem.Bags] = {
		settings = {
			[Enum.EditModeBagsSetting.Orientation] = Enum.BagsOrientation.Horizontal,
			[Enum.EditModeBagsSetting.Direction] = Enum.BagsDirection.Left,
			[Enum.EditModeBagsSetting.Size] = 5,
		},
		anchorInfo = {
			point = BAGS_ANCHOR_POINT,
			relativeTo = BAGS_ANCHOR_RELATIVE_TO,
			relativePoint = BAGS_ANCHOR_RELATIVE_POINT,
			offsetX = BAGS_ANCHOR_OFFSET_X,
			offsetY = BAGS_ANCHOR_OFFSET_Y,
		},
	},

	[Enum.EditModeSystem.StatusTrackingBar] = {
		[Enum.EditModeStatusTrackingBarSystemIndices.StatusTrackingBar1] = {
			settings = {
				[Enum.EditModeStatusTrackingBarSetting.Size] = 10,
			},
			anchorInfo = {
				point = STATUS_BAR_1_ANCHOR_POINT,
				relativeTo = STATUS_BAR_1_ANCHOR_RELATIVE_TO,
				relativePoint = STATUS_BAR_1_ANCHOR_RELATIVE_POINT,
				offsetX = STATUS_BAR_1_ANCHOR_OFFSET_X,
				offsetY = STATUS_BAR_1_ANCHOR_OFFSET_Y,
			},
		},
		[Enum.EditModeStatusTrackingBarSystemIndices.StatusTrackingBar2] = {
			settings = {
				[Enum.EditModeStatusTrackingBarSetting.Size] = 10,
			},
			anchorInfo = {
				point = STATUS_BAR_2_ANCHOR_POINT,
				relativeTo = STATUS_BAR_2_ANCHOR_RELATIVE_TO,
				relativePoint = STATUS_BAR_2_ANCHOR_RELATIVE_POINT,
				offsetX = STATUS_BAR_2_ANCHOR_OFFSET_X,
				offsetY = STATUS_BAR_2_ANCHOR_OFFSET_Y,
				bottomBarExcludeFromStackIncrement = STATUS_BAR_2_BOTTOM_BAR_EXCLUDE_FROM_STACK_INCREMENT,
			},
		},
	},

	[Enum.EditModeSystem.MainActionBarEndCap] = {
		[Enum.EditModeMainActionBarEndCapSystemIndices.EndCapLeft] = {
			settings = {
				[Enum.EditModeMainActionBarEndCapSetting.Hidden] = 0,
			},
			anchorInfo = {
				point = "RIGHT",
				relativeTo = "MainActionBar",
				relativePoint = "LEFT",
				offsetX = 30,
				offsetY = 5,
			},
		},
		[Enum.EditModeMainActionBarEndCapSystemIndices.EndCapRight] = {
			settings = {
				[Enum.EditModeMainActionBarEndCapSetting.Hidden] = 0,
			},
			anchorInfo = {
				point = "LEFT",
				relativeTo = "BagsBar",
				relativePoint = "RIGHT",
				offsetX = -30,
				offsetY = 5,
			},
		},
	},

	[Enum.EditModeSystem.DurabilityFrame] = {
		settings = {
			[Enum.EditModeDurabilityFrameSetting.Size] = 5,
		},
		anchorInfo = {
			point = "RIGHT",
			relativeTo = "UIParent",
			relativePoint = "RIGHT",
			offsetX = 0,
			offsetY = 0,
		},
	},

	[Enum.EditModeSystem.TimerBars] = {
		settings = {
			[Enum.EditModeTimerBarsSetting.Size] = 0,
		},
		anchorInfo = {
			point = "TOP",
			relativeTo = "UIParent",
			relativePoint = "TOP",
			offsetX = 0,
			offsetY = -100,
		},
	},

	[Enum.EditModeSystem.SwingTimer] = {
		[Enum.EditModeSwingTimerSystemIndices.MainHand] = {
			settings = {
				[Enum.EditModeSwingTimerSetting.Scale] = 5,
				[Enum.EditModeSwingTimerSetting.Opacity] = 50,
				[Enum.EditModeSwingTimerSetting.Visibility] = Enum.EditModeSwingTimerVisibility.Always,
				[Enum.EditModeSwingTimerSetting.Width] = 213,
				[Enum.EditModeSwingTimerSetting.Height] = 15,
				[Enum.EditModeSwingTimerSetting.ShowBarTitle] = 1,
				[Enum.EditModeSwingTimerSetting.ShowTime] = 1,
			},
			-- Swing timers are stacked by the bottom managed frame container; these anchors only take effect once a bar is moved out of it.
			anchorInfo = {
				point = "BOTTOM",
				relativeTo = "UIParent",
				relativePoint = "BOTTOM",
				offsetX = 0,
				offsetY = 450,
			},
		},
		[Enum.EditModeSwingTimerSystemIndices.OffHand] = {
			settings = {
				[Enum.EditModeSwingTimerSetting.Scale] = 5,
				[Enum.EditModeSwingTimerSetting.Opacity] = 50,
				[Enum.EditModeSwingTimerSetting.Visibility] = Enum.EditModeSwingTimerVisibility.Always,
				[Enum.EditModeSwingTimerSetting.Width] = 213,
				[Enum.EditModeSwingTimerSetting.Height] = 15,
				[Enum.EditModeSwingTimerSetting.ShowBarTitle] = 1,
				[Enum.EditModeSwingTimerSetting.ShowTime] = 1,
			},
			-- Swing timers are stacked by the bottom managed frame container; these anchors only take effect once a bar is moved out of it.
			anchorInfo = {
				point = "BOTTOM",
				relativeTo = "UIParent",
				relativePoint = "BOTTOM",
				offsetX = 0,
				offsetY = 425,
			},
		},
		[Enum.EditModeSwingTimerSystemIndices.Ranged] = {
			settings = {
				[Enum.EditModeSwingTimerSetting.Scale] = 5,
				[Enum.EditModeSwingTimerSetting.Opacity] = 50,
				[Enum.EditModeSwingTimerSetting.Visibility] = Enum.EditModeSwingTimerVisibility.Always,
				[Enum.EditModeSwingTimerSetting.Width] = 213,
				[Enum.EditModeSwingTimerSetting.Height] = 15,
				[Enum.EditModeSwingTimerSetting.ShowBarTitle] = 1,
				[Enum.EditModeSwingTimerSetting.ShowTime] = 1,
			},
			-- Swing timers are stacked by the bottom managed frame container; these anchors only take effect once a bar is moved out of it.
			anchorInfo = {
				point = "BOTTOM",
				relativeTo = "UIParent",
				relativePoint = "BOTTOM",
				offsetX = 0,
				offsetY = 400,
			},
		},
	},

	[Enum.EditModeSystem.VehicleSeatIndicator] = {
		settings = {
			[Enum.EditModeVehicleSeatIndicatorSetting.Size] = 10,
		},
		anchorInfo = {
			point = "RIGHT",
			relativeTo = "UIParent",
			relativePoint = "RIGHT",
			offsetX = 0,
			offsetY = 0,
		},
	},

	[Enum.EditModeSystem.ArchaeologyBar] = {
		settings = {
			[Enum.EditModeArchaeologyBarSetting.Size] = 0,
		},
		anchorInfo = {
			point = "BOTTOM",
			relativeTo = "UIParent",
			relativePoint = "BOTTOM",
			offsetX = 0,
			offsetY = 0,
		},
	},

	[Enum.EditModeSystem.TotemActionBar] = {
		settings = {
		},
		anchorInfo = {
			point = "RIGHT",
			relativeTo = "UIParent",
			relativePoint = "BOTTOM",
			offsetX = -28,
			offsetY = 128,
			bottomBarOffsetX = BOTTOM_ACTION_BAR_DEFAULT_OFFSET_X,
		},
	},

	[Enum.EditModeSystem.CooldownViewer] = {
		[Enum.EditModeCooldownViewerSystemIndices.Essential] = {
			settings = {
				[Enum.EditModeCooldownViewerSetting.Orientation] = Enum.CooldownViewerOrientation.Horizontal,
				[Enum.EditModeCooldownViewerSetting.IconLimit] = 12,
				[Enum.EditModeCooldownViewerSetting.IconDirection] = Enum.CooldownViewerIconDirection.Right,
				[Enum.EditModeCooldownViewerSetting.IconSize] = 5,
				[Enum.EditModeCooldownViewerSetting.IconPadding] = 2,
				[Enum.EditModeCooldownViewerSetting.Opacity] = 100,
				[Enum.EditModeCooldownViewerSetting.VisibleSetting] = Enum.CooldownViewerVisibleSetting.Always,
				-- [Enum.EditModeCooldownViewerSetting.BarContent] = Enum.CooldownViewerBarContent.IconAndName,
				[Enum.EditModeCooldownViewerSetting.HideWhenInactive] = 1,
				[Enum.EditModeCooldownViewerSetting.ShowTimer] = 1,
				[Enum.EditModeCooldownViewerSetting.ShowTooltips] = 1,
				-- [Enum.EditModeCooldownViewerSetting.BarWidthScale] = 100,
			},
			anchorInfo = {
				point = "BOTTOM",
				relativeTo = "UIParent",
				relativePoint = "BOTTOM",
				offsetX = 0,
				offsetY = 310,
			},
		},
		[Enum.EditModeCooldownViewerSystemIndices.Utility] = {
			settings = {
				[Enum.EditModeCooldownViewerSetting.Orientation] = Enum.CooldownViewerOrientation.Horizontal,
				[Enum.EditModeCooldownViewerSetting.IconLimit] = 7,
				[Enum.EditModeCooldownViewerSetting.IconDirection] = Enum.CooldownViewerIconDirection.Right,
				[Enum.EditModeCooldownViewerSetting.IconSize] = 5,
				[Enum.EditModeCooldownViewerSetting.IconPadding] = 2,
				[Enum.EditModeCooldownViewerSetting.Opacity] = 100,
				[Enum.EditModeCooldownViewerSetting.VisibleSetting] = Enum.CooldownViewerVisibleSetting.Always,
				-- [Enum.EditModeCooldownViewerSetting.BarContent] = Enum.CooldownViewerBarContent.IconAndName,
				[Enum.EditModeCooldownViewerSetting.HideWhenInactive] = 1,
				[Enum.EditModeCooldownViewerSetting.ShowTimer] = 1,
				[Enum.EditModeCooldownViewerSetting.ShowTooltips] = 1,
				-- [Enum.EditModeCooldownViewerSetting.BarWidthScale] = 100,
			},
			anchorInfo = {
				point = "BOTTOM",
				relativeTo = "UIParent",
				relativePoint = "BOTTOM",
				offsetX = 0,
				offsetY = 240,
			},
		},
		[Enum.EditModeCooldownViewerSystemIndices.BuffIcon] = {
			settings = {
				[Enum.EditModeCooldownViewerSetting.Orientation] = Enum.CooldownViewerOrientation.Horizontal,
				[Enum.EditModeCooldownViewerSetting.IconLimit] = 1,
				[Enum.EditModeCooldownViewerSetting.IconDirection] = Enum.CooldownViewerIconDirection.Right,
				[Enum.EditModeCooldownViewerSetting.IconSize] = 5,
				[Enum.EditModeCooldownViewerSetting.IconPadding] = 5,
				[Enum.EditModeCooldownViewerSetting.Opacity] = 100,
				[Enum.EditModeCooldownViewerSetting.VisibleSetting] = Enum.CooldownViewerVisibleSetting.Always,
				-- [Enum.EditModeCooldownViewerSetting.BarContent] = Enum.CooldownViewerBarContent.IconAndName,
				[Enum.EditModeCooldownViewerSetting.HideWhenInactive] = 1,
				[Enum.EditModeCooldownViewerSetting.ShowTimer] = 1,
				[Enum.EditModeCooldownViewerSetting.ShowTooltips] = 1,
				-- [Enum.EditModeCooldownViewerSetting.BarWidthScale] = 100,
			},
			anchorInfo = {
				point = "BOTTOM",
				relativeTo = "UIParent",
				relativePoint = "BOTTOM",
				offsetX = 0,
				offsetY = 370,
			},
		},
		[Enum.EditModeCooldownViewerSystemIndices.BuffBar] = {
			settings = {
				[Enum.EditModeCooldownViewerSetting.Orientation] = Enum.CooldownViewerOrientation.Vertical,
				[Enum.EditModeCooldownViewerSetting.IconLimit] = 1,
				[Enum.EditModeCooldownViewerSetting.IconDirection] = Enum.CooldownViewerIconDirection.Left,
				[Enum.EditModeCooldownViewerSetting.IconSize] = 5,
				[Enum.EditModeCooldownViewerSetting.IconPadding] = 5,
				[Enum.EditModeCooldownViewerSetting.Opacity] = 100,
				[Enum.EditModeCooldownViewerSetting.VisibleSetting] = Enum.CooldownViewerVisibleSetting.Always,
				[Enum.EditModeCooldownViewerSetting.BarContent] = Enum.CooldownViewerBarContent.IconAndName,
				[Enum.EditModeCooldownViewerSetting.HideWhenInactive] = 1,
				[Enum.EditModeCooldownViewerSetting.ShowTimer] = 1,
				[Enum.EditModeCooldownViewerSetting.ShowTooltips] = 1,
				[Enum.EditModeCooldownViewerSetting.BarWidthScale] = 100,
			},
			anchorInfo = {
				point = "BOTTOM",
				relativeTo = "UIParent",
				relativePoint = "BOTTOM",
				offsetX = 420,
				offsetY = 430,
			},
		},
	},

	[Enum.EditModeSystem.PersonalResourceDisplay] = {
		settings = {
			[Enum.EditModePersonalResourceDisplaySetting.HideHealth] = 0,
			[Enum.EditModePersonalResourceDisplaySetting.HidePower] = 0,
			[Enum.EditModePersonalResourceDisplaySetting.HideClassInfo] = 0,
			[Enum.EditModePersonalResourceDisplaySetting.HideClassInfoOnPlayerFrame] = 0,
			[Enum.EditModePersonalResourceDisplaySetting.VisibleSetting] = Enum.PersonalResourceDisplayVisibleSetting.Always,
			[Enum.EditModePersonalResourceDisplaySetting.HealthBarHeight] = 5,
			[Enum.EditModePersonalResourceDisplaySetting.PowerBarHeight] = 5,
			[Enum.EditModePersonalResourceDisplaySetting.Padding] = 0,
			[Enum.EditModePersonalResourceDisplaySetting.Opacity] = 100,
			[Enum.EditModePersonalResourceDisplaySetting.Size] = 3,
			[Enum.EditModePersonalResourceDisplaySetting.ShowClassColor] = 0,
			[Enum.EditModePersonalResourceDisplaySetting.BarWidth] = 5,
			[Enum.EditModePersonalResourceDisplaySetting.ShowBarText] = 0,
			[Enum.EditModePersonalResourceDisplaySetting.HideAltPower] = 0,
		},
		anchorInfo = {
			point = "BOTTOM",
			relativeTo = "UIParent",
			relativePoint = "BOTTOM",
			offsetX = -410,
			offsetY = 380,
		},
	},

	[Enum.EditModeSystem.EncounterEvents] = {
		[Enum.EditModeEncounterEventsSystemIndices.Timeline] = {
			settings = {
				[Enum.EditModeEncounterEventsSetting.ViewType] = Enum.EncounterEventsViewType.Timeline,
				[Enum.EditModeEncounterEventsSetting.Orientation] = Enum.EncounterEventsOrientation.Vertical,
				[Enum.EditModeEncounterEventsSetting.IconDirection] = Enum.EncounterEventsIconDirection.Right,
				[Enum.EditModeEncounterEventsSetting.IconSize] = 5,
				[Enum.EditModeEncounterEventsSetting.OverallSize] = 5,
				[Enum.EditModeEncounterEventsSetting.Transparency] = 50,
				[Enum.EditModeEncounterEventsSetting.BackgroundTransparency] = 0,
				[Enum.EditModeEncounterEventsSetting.Visibility] = Enum.EncounterEventsVisibility.InEncounter,
				[Enum.EditModeEncounterEventsSetting.ShowSpellName] = 0,
				[Enum.EditModeEncounterEventsSetting.TooltipAnchor] = Enum.EncounterEventsTooltipAnchor.Cursor,
				[Enum.EditModeEncounterEventsSetting.ShowTimer] = 1,
				[Enum.EditModeEncounterEventsSetting.FlipHorizontally] = 0,
				[Enum.EditModeEncounterEventsSetting.BarWidth] = 50,
				[Enum.EditModeEncounterEventsSetting.Padding] = 2,
			},
			anchorInfo = {
				point = "BOTTOMRIGHT",
				relativeTo = "UIParent",
				relativePoint = "BOTTOM",
				offsetX = -457,
				offsetY = 336,
			},
		},
		[Enum.EditModeEncounterEventsSystemIndices.CriticalWarnings] = {
			settings = {
				[Enum.EditModeEncounterEventsSetting.IconSize] = 5,
				[Enum.EditModeEncounterEventsSetting.OverallSize] = 5,
				[Enum.EditModeEncounterEventsSetting.Transparency] = 50,
				[Enum.EditModeEncounterEventsSetting.Visibility] = Enum.EncounterEventsVisibility.Always,
				[Enum.EditModeEncounterEventsSetting.TooltipAnchor] = Enum.EncounterEventsTooltipAnchor.Cursor,
			},
			anchorInfo = {
				point = "TOP",
				relativeTo = "UIParent",
				relativePoint = "TOP",
				offsetX = 0,
				offsetY = -40,
			},
		},
		[Enum.EditModeEncounterEventsSystemIndices.MediumWarnings] = {
			settings = {
				[Enum.EditModeEncounterEventsSetting.IconSize] = 5,
				[Enum.EditModeEncounterEventsSetting.OverallSize] = 5,
				[Enum.EditModeEncounterEventsSetting.Transparency] = 50,
				[Enum.EditModeEncounterEventsSetting.Visibility] = Enum.EncounterEventsVisibility.Always,
				[Enum.EditModeEncounterEventsSetting.TooltipAnchor] = Enum.EncounterEventsTooltipAnchor.Cursor,
			},
			anchorInfo = {
				point = "TOP",
				relativeTo = "UIParent",
				relativePoint = "TOP",
				offsetX = 0,
				offsetY = -90,
			},

		},
		[Enum.EditModeEncounterEventsSystemIndices.NormalWarnings] = {
			settings = {
				[Enum.EditModeEncounterEventsSetting.IconSize] = 5,
				[Enum.EditModeEncounterEventsSetting.OverallSize] = 5,
				[Enum.EditModeEncounterEventsSetting.Transparency] = 50,
				[Enum.EditModeEncounterEventsSetting.Visibility] = Enum.EncounterEventsVisibility.Always,
				[Enum.EditModeEncounterEventsSetting.TooltipAnchor] = Enum.EncounterEventsTooltipAnchor.Cursor,
			},
			anchorInfo = {
				point = "TOP",
				relativeTo = "UIParent",
				relativePoint = "TOP",
				offsetX = 0,
				offsetY = -130,
			},
		},
	},

	[Enum.EditModeSystem.DamageMeter] = {
		settings = {
			[Enum.EditModeDamageMeterSetting.Visibility] = Enum.DamageMeterVisibility.Always,
			[Enum.EditModeDamageMeterSetting.Style] = Enum.DamageMeterStyle.Default,
			[Enum.EditModeDamageMeterSetting.Numbers] = Enum.DamageMeterNumbers.Compact,
			[Enum.EditModeDamageMeterSetting.FrameWidth] = 200,
			[Enum.EditModeDamageMeterSetting.FrameHeight] = 20,
			[Enum.EditModeDamageMeterSetting.BarHeight] = 1,
			[Enum.EditModeDamageMeterSetting.Padding] = 2,
			[Enum.EditModeDamageMeterSetting.Transparency] = 50,
			[Enum.EditModeDamageMeterSetting.ShowSpecIcon] = 1,
			[Enum.EditModeDamageMeterSetting.ShowClassColor] = 1,
			[Enum.EditModeDamageMeterSetting.TextSize] = 5,
			[Enum.EditModeDamageMeterSetting.BackgroundTransparency] = 50,
		},
		anchorInfo = {
			point = "TOPLEFT",
			relativeTo = "UIParent",
			relativePoint = "TOPLEFT",
			offsetX = 0,
			offsetY = 0,
		},
	},

	[Enum.EditModeSystem.RaidWarning] = {
		settings = {
		},
		anchorInfo = {
			point = "TOP",
			relativeTo = "UIParent",
			relativePoint = "TOP",
			offsetX = 0,
			offsetY = -182,
		},
	},

	[Enum.EditModeSystem.GroupFinder] = {
		settings = {
			[Enum.EditModeGroupFinderSetting.Size] = 10,
		},
		anchorInfo = {
			-- Modified in QueueStatusButtonMixin:UpdateDefaultAnchor.
			point = GROUP_FINDER_ANCHOR_POINT,
			relativeTo = GROUP_FINDER_RELATIVE_TO,
			relativePoint = GROUP_FINDER_RELATIVE_POINT,
			offsetX = GROUP_FINDER_OFFSET_X,
			offsetY = GROUP_FINDER_OFFSET_Y,
		},
	},

	[Enum.EditModeSystem.LossOfControl] = {
		settings = {
			[Enum.EditModeLossOfControlSetting.Size] = 5,
		},
		anchorInfo = {
			point = "CENTER",
			relativeTo = "UIParent",
			relativePoint = "CENTER",
			offsetX = 0,
			offsetY = 0,
		},
	},
}]==],
["EJMicroButtonMixin"] = [==[{}]==],
["EQUIPMENTFLYOUT_MULTIROW_BOTTOM_COORDS"] = [==[{ 0, 0.8359375, 0.35546875, 0.546875 }]==],
["EQUIPMENTFLYOUT_MULTIROW_MIDDLE_COORDS"] = [==[{ 0, 0.8359375, 0.19140625, 0.35546875 }]==],
["EQUIPMENTFLYOUT_MULTIROW_TOP_COORDS"] = [==[{ 0, 0.8359375, 0, 0.19140625 }]==],
["EQUIPMENTFLYOUT_ONEROW_CENTER_COORDS"] = [==[{ 0.16796875, 0.328125, 0.5546875, 0.77734375 }]==],
["EQUIPMENTFLYOUT_ONEROW_LEFT_COORDS"] = [==[{ 0, 0.16796875, 0.5546875, 0.77734375 }]==],
["EQUIPMENTFLYOUT_ONEROW_RIGHT_COORDS"] = [==[{ 0.328125, 0.51171875, 0.5546875, 0.77734375 }]==],
["EQUIPMENTFLYOUT_ONESLOT_LEFT_COORDS"] = [==[{ 0, 0.09765625, 0.5546875, 0.77734375 }]==],
["EQUIPMENTFLYOUT_ONESLOT_RIGHT_COORDS"] = [==[{ 0.41796875, 0.51171875, 0.5546875, 0.77734375 }]==],
["EQUIPMENTMANAGER_BAGSLOTS"] = [==[{}]==],
["EQUIPMENTMANAGER_INVENTORYSLOTS"] = [==[{}]==],
["EasingUtil"] = [==[{}]==],
["EditModeAccountSettingsMixin"] = [==[{}]==],
["EditModeActionBarMixin"] = [==[{}]==],
["EditModeActionBarSystemMixin"] = [==[{}]==],
["EditModeArchaeologyBarSystemMixin"] = [==[{}]==],
["EditModeArenaUnitFrameSystemMixin"] = [==[{}]==],
["EditModeAuraFrameSystemMixin"] = [==[{}]==],
["EditModeBagsSystemMixin"] = [==[{}]==],
["EditModeBaseDialogMixin"] = [==[{}]==],
["EditModeBossUnitFrameSystemMixin"] = [==[{}]==],
["EditModeCastBarSystemMixin"] = [==[{}]==],
["EditModeChatFrameResizeButtonMixin"] = [==[{}]==],
["EditModeChatFrameSystemMixin"] = [==[{}]==],
["EditModeCheckButtonMixin"] = [==[{}]==],
["EditModeDurabilityFrameSystemMixin"] = [==[{}]==],
["EditModeEncounterBarSystemMixin"] = [==[{}]==],
["EditModeExtraAbilitiesSystemMixin"] = [==[{}]==],
["EditModeGamepadMainActionBarSystemMixin"] = [==[{}]==],
["EditModeGridLineMixin"] = [==[{}]==],
["EditModeGridMixin"] = [==[{}]==],
["EditModeGridSpacingSliderMixin"] = [==[{}]==],
["EditModeGroupFinderSystemMixin"] = [==[{}]==],
["EditModeImportLayoutDialogMixin"] = [==[{}]==],
["EditModeImportLayoutLinkDialogMixin"] = [==[{}]==],
["EditModeLayoutDialogMixin"] = [==[{}]==],
["EditModeLayoutManagerUtil"] = [==[{}]==],
["EditModeLootFrameSystemMixin"] = [==[{}]==],
["EditModeLossOfControlSystemMixin"] = [==[{}]==],
["EditModeMagnetismManager"] = [==[{}]==],
["EditModeMainActionBarEndCapSystemMixin"] = [==[{}]==],
["EditModeManagerFrameMixin"] = [==[{}]==],
["EditModeManagerOptionsCategory"] = [==[{
	Frames = 1,
	Combat = 2,
	Misc = 3
}]==],
["EditModeManagerSettingCheckButtonMixin"] = [==[{}]==],
["EditModeManagerTutorialMixin"] = [==[{}]==],
["EditModeMicroMenuSystemMixin"] = [==[{}]==],
["EditModeMinimapSystemMixin"] = [==[{}]==],
["EditModeObjectiveTrackerSystemMixin"] = [==[{}]==],
["EditModePersonalResourceDisplaySystemMixin"] = [==[{}]==],
["EditModePetFrameSystemMixin"] = [==[{}]==],
["EditModePlayerFrameSystemMixin"] = [==[{}]==],
["EditModePresetLayoutManager"] = [==[{}]==],
["EditModeRaidWarningSystemMixin"] = [==[{}]==],
["EditModeSettingCheckboxMixin"] = [==[{}]==],
["EditModeSettingDisplayInfoManager"] = [==[{}]==],
["EditModeSettingDropdownMixin"] = [==[{}]==],
["EditModeStatusTrackingBar1SystemMixin"] = [==[{}]==],
["EditModeStatusTrackingBarContainerMixin"] = [==[{}]==],
["EditModeStatusTrackingBarSystemMixin"] = [==[{}]==],
["EditModeSwingTimerSystemMixin"] = [==[{}]==],
["EditModeSystemMixin"] = [==[{}]==],
["EditModeSystemSelectionBaseMixin"] = [==[{}]==],
["EditModeSystemSettingsDialogMixin"] = [==[{}]==],
["EditModeSystemUtil"] = [==[{ }]==],
["EditModeTalkingHeadFrameSystemMixin"] = [==[{}]==],
["EditModeTimerBarsSystemMixin"] = [==[{}]==],
["EditModeTotemActionBarSystemMixin"] = [==[{}]==],
["EditModeUnitFrameSystemMixin"] = [==[{}]==],
["EditModeUnsavedChangesCheckerMixin"] = [==[{}]==],
["EditModeUnsavedChangesDialogMixin"] = [==[{}]==],
["EditModeUtil"] = [==[{ }]==],
["EditModeVehicleLeaveButtonSystemMixin"] = [==[{}]==],
["EditModeVehicleSeatIndicatorSystemMixin"] = [==[{}]==],
["EffectFactoryMixin"] = [==[{}]==],
["EmbeddedPurchaseButtonMixin"] = [==[{}]==],
["EmoteList"] = [==[{
	"WAVE",
	"BOW",
	"DANCE",
	"APPLAUD",
	"BEG",
	"CHICKEN",
	"CRY",
	"EAT",
	"FLEX",
	"KISS",
	"LAUGH",
	"POINT",
	"ROAR",
	"RUDE",
	"SALUTE",
	"SHY",
	"TALK",
	"STAND",
	"SIT",
	"SLEEP",
	"KNEEL",
	"LEAN",
}]==],
["EnchantingItemButtonAnimMixin"] = [==[{}]==],
["EncounterBarMixin"] = [==[{}]==],
["EncounterJournalLinkButtonMixin"] = [==[{}]==],
["EnumUtil"] = [==[{}]==],
["EquipmentFlyoutMixin"] = [==[{}]==],
["Event"] = [==[{}]==],
["EventSchedulerAnimationManager"] = [==[{ anims = { }; }]==],
["EventSchedulerBaseEntryMixin"] = [==[{ }]==],
["EventSchedulerBaseLabelMixin"] = [==[{ }]==],
["EventSchedulerMixin"] = [==[{ }]==],
["EventSchedulerReminderManager"] = [==[{ }]==],
["EventToastAnimationsMixin"] = [==[{ }]==],
["EventToastChallengeModeToastMixin"] = [==[{ }]==],
["EventToastFlightpointDiscoveredMixin"] = [==[{ }]==],
["EventToastHideButtonMixin"] = [==[{ }]==],
["EventToastHouseUpgradeAvailableMixin"] = [==[{}]==],
["EventToastManagerMixin"] = [==[{ }]==],
["EventToastManagerNormalMixin"] = [==[{ }]==],
["EventToastScenarioBaseToastMixin"] = [==[{ }]==],
["EventToastScenarioExpandToastMixin"] = [==[{ }]==],
["EventToastScenarioToastMixin"] = [==[{ }]==],
["EventToastScoreboardMixin"] = [==[{}]==],
["EventToastWeeklyContentsMixin"] = [==[{}]==],
["EventToastWeeklyRewardToastMixin"] = [==[{}]==],
["EventToastWithIconBaseMixin"] = [==[{ }]==],
["EventToastWithIconLargeTextMixin"] = [==[{ }]==],
["EventToastWithIconNormalMixin"] = [==[{ }]==],
["EventToastWithIconWithRarityMixin"] = [==[{ }]==],
["EventUtil"] = [==[{}]==],
["ExhaustionTickMixin"] = [==[{}]==],
["ExpBarMixin"] = [==[{}]==],
["ExpandBarMixin"] = [==[{}]==],
["ExpansionLandingPageMinimapButtonMixin"] = [==[{ }]==],
["ExpansionLandingPageMode"] = [==[{
	Garrison = 1,
	ExpansionOverlay = 2,
}]==],
["ExportDataStreamMixin"] = [==[{}]==],
["ExportUtil"] = [==[{}]==],
["ExternalEventURLMinimapButtonStyle"] = [==[{
	borderAtlas = "UI-HUD-Minimap-Frame-Cycle",
	borderWidth = 42,
	borderHeight = 42,
	spellEffectWidth = 151,
	spellEffectHeight = 151,
}]==],
["ExtraAbilityContainerMixin"] = [==[{}]==],
["ExtraActionButtonMixin"] = [==[{}]==],
["FACTION_BAR_COLORS"] = [==[{
	FACTION_RED_COLOR,
	FACTION_RED_COLOR,
	FACTION_ORANGE_COLOR,
	FACTION_YELLOW_COLOR,
	FACTION_GREEN_COLOR,
	FACTION_GREEN_COLOR,
	FACTION_GREEN_COLOR,
	FACTION_GREEN_COLOR,
}]==],
["FACTION_LABELS"] = [==[{
	[0] = FACTION_HORDE,
	[1] = FACTION_ALLIANCE,
}]==],
["FACTION_LABELS_FROM_STRING"] = [==[{
	["Horde"] = FACTION_HORDE,
	["Alliance"] = FACTION_ALLIANCE,
}]==],
["FACTION_LOGO_TEXTURES"] = [==[{
	[0]	= "Interface\\Icons\\Inv_Misc_Tournaments_banner_Orc",
	[1]	= "Interface\\Icons\\Achievement_PVP_A_A",
}]==],
["FADEFRAMES"] = [==[{}]==],
["FLASHFRAMES"] = [==[{}]==],
["FOLLOWER_QUALITY_COLORS"] = [==[{ }]==],
["FRIENDSFRAME_PLUNDERSTORM_SUBFRAMES"] = [==[{ "FriendsListFrame" }]==],
["FRIENDSFRAME_SOCIALUI_ALLOWED_SUBFRAMES"] = [==[{ "FriendsListFrame" }]==],
["FRIENDSFRAME_SUBFRAMES"] = [==[{ "FriendsListFrame", "QuickJoinFrame", "RecentAlliesFrame", "RecruitAFriendFrame", "RaidFrame" }]==],
["FilledFlipbookAnimMixin"] = [==[{}]==],
["FlagsMixin"] = [==[{}]==],
["FlagsUtil"] = [==[{}]==],
["FlagsUtilConstants"] = [==[{
	CombineShouldSet = true;
}]==],
["FloatingChatFrameClickAnywhereButtonMixin"] = [==[{}]==],
["FloatingChatFrameDockMixin"] = [==[{}]==],
["FlyoutPopupButtonMixin"] = [==[{}]==],
["FlyoutPopupMixin"] = [==[{}]==],
["FocusFrameMixin"] = [==[{}]==],
["FocusFramesInterfaceMixin"] = [==[{}]==],
["FogOfWarFrameMixin"] = [==[{}]==],
["FontableFrameMixin"] = [==[{}]==],
["FormattingUtil"] = [==[{}]==],
["FrameGlowMixin"] = [==[{}]==],
["FrameUtil"] = [==[{}]==],
["FrameUtilQuadrantEnum"] = [==[{
	BottomLeft = 1;
	BottomRight = 2;
	TopLeft = 3;
	TopRight = 4;
}]==],
["FrameWatcher"] = [==[{}]==],
["FramerateFrameMixin"] = [==[{}]==],
["FriendRequestsListRealIDWarningMixin"] = [==[{}]==],
["FriendRequestsListSocialCardDeclineButtonMixin"] = [==[{}]==],
["FriendRequestsListSocialCardMixin"] = [==[{}]==],
["FriendsBroadcastFrameMixin"] = [==[{}]==],
["FriendsFrameAddFriendButtonMixin"] = [==[{}]==],
["FriendsFrameInviteTemplateMixin"] = [==[{}]==],
["FriendsFrameTabMixin"] = [==[{}]==],
["FriendsFriendsButtonMixin"] = [==[{}]==],
["FriendsFriendsWaitFrameMixin"] = [==[{}]==],
["FriendsIgnoreListMixin"] = [==[{}]==],
["FriendsListButtonMixin"] = [==[{}]==],
["FriendsListSocialCardFavoriteDisplayMixin"] = [==[{}]==],
["FriendsListSocialCardMixin"] = [==[{}]==],
["FriendsListSocialCardPartyButtonMixin"] = [==[{}]==],
["FriendsListSocialCardRAFSummonButtonMixin"] = [==[{}]==],
["FriendsListSocialCardStateDisplayMixin"] = [==[{}]==],
["FriendsListUtil"] = [==[{}]==],
["FriendsTabHeaderMixin"] = [==[{}]==],
["FullResourcePulse"] = [==[{}]==],
["FunctionUtil"] = [==[{}]==],
["GAMEPAD_BUTTON_ANY_DOWN"] = [==[{"AnyDown"}]==],
["GAMEPAD_BUTTON_ANY_DOWN_OR_UP"] = [==[{"AnyDown", "AnyUp"}]==],
["GAMEPAD_BUTTON_ANY_UP"] = [==[{"AnyUp"}]==],
["GAME_TOOLTIP_BACKDROP_STYLE_AZERITE_ITEM"] = [==[{
	layoutType = "TooltipAzeriteLayout",

	overlayAtlasTop = "AzeriteTooltip-Topper",
	overlayAtlasTopScale = .75,
	overlayAtlasTopYOffset = 1,
	overlayAtlasBottom = "AzeriteTooltip-Bottom",
	overlayAtlasBottomYOffset = 2,

	padding = { left = 6, right = 6, top = 6, bottom = 6 },
}]==],
["GAME_TOOLTIP_BACKDROP_STYLE_CLASS_TALENT"] = [==[{
	layoutType = "TooltipDefaultDarkLayout",
}]==],
["GAME_TOOLTIP_BACKDROP_STYLE_CORRUPTED_ITEM"] = [==[{
	layoutType = "TooltipCorruptedLayout",

	overlayAtlasTop = "Nzoth-tooltip-topper",
	overlayAtlasTopScale = .75,
	overlayAtlasTopYOffset = -2,

	padding = { left = 6, right = 6, top = 6, bottom = 6 },
}]==],
["GAME_TOOLTIP_BACKDROP_STYLE_DEFAULT_DARK"] = [==[{
	layoutType = "TooltipDefaultDarkLayout",
}]==],
["GAME_TOOLTIP_BACKDROP_STYLE_RUNEFORGE_LEGENDARY"] = [==[{
	layoutType = "TooltipMawLayout",

	overlayAtlasTop = "Maw-tooltip-topper",
	overlayAtlasTopScale = .75,
	overlayAtlasTopYOffset = -2,

	padding = { left = 6, right = 6, top = 6, bottom = 6 },
}]==],
["GAME_TOOLTIP_TEXTUREKIT_BACKDROP_STYLES"] = [==[{
	["jailerstower"] = GAME_TOOLTIP_BACKDROP_STYLE_RUNEFORGE_LEGENDARY;
}]==],
["GARRISON_FOLLOWER_QUALITY_TEXTURE_SUFFIXES"] = [==[{
	[Enum.ItemQuality.Uncommon] = "Uncommon",
	[Enum.ItemQuality.Epic] = "Epic",
	[Enum.ItemQuality.Rare] = "Rare"
}]==],
["GARRISON_SHIPYARD_FOLLOWER_QUALITY_ATLASES"] = [==[{
	[Enum.ItemQuality.Uncommon] = "ShipMission_BoatRarity-Uncommon",
	[Enum.ItemQuality.Rare] = "ShipMission_BoatRarity-Rare",
	[Enum.ItemQuality.Epic] = "ShipMission_BoatRarity-Epic"
}]==],
["GROUP_LANGUAGE_INDEPENDENT_STRINGS"] = [==[{
	"g1",
	"g2",
	"g3",
	"g4",
	"g5",
	"g6",
	"g7",
	"g8",
}]==],
["GROUP_TAG_LIST"] = [==[{
	[strlower(GROUP1_CHAT_TAG1)] 	= 1,
	[strlower(GROUP1_CHAT_TAG2)] 	= 1,
	[strlower(GROUP2_CHAT_TAG1)] 	= 2,
	[strlower(GROUP2_CHAT_TAG2)] 	= 2,
	[strlower(GROUP3_CHAT_TAG1)] 	= 3,
	[strlower(GROUP3_CHAT_TAG2)] 	= 3,
	[strlower(GROUP4_CHAT_TAG1)] 	= 4,
	[strlower(GROUP4_CHAT_TAG2)] 	= 4,
	[strlower(GROUP5_CHAT_TAG1)] 	= 5,
	[strlower(GROUP5_CHAT_TAG2)] 	= 5,
	[strlower(GROUP6_CHAT_TAG1)] 	= 6,
	[strlower(GROUP6_CHAT_TAG2)] 	= 6,
	[strlower(GROUP7_CHAT_TAG1)] 	= 7,
	[strlower(GROUP7_CHAT_TAG2)] 	= 7,
	[strlower(GROUP8_CHAT_TAG1)] 	= 8,
	[strlower(GROUP8_CHAT_TAG2)] 	= 8,

	--Language independent:
	["g1"]				= 1;
	["g2"]				= 2;
	["g3"]				= 3;
	["g4"]				= 4;
	["g5"]				= 5;
	["g6"]				= 6;
	["g7"]				= 7;
	["g8"]				= 8;
}]==],
["GUILD_CHALLENGE_ORDER"] = [==[{ 1, 4, 2, 3 }]==],
["GUILD_EVENT_TEXTURES"] = [==[{
	[Enum.CalendarEventType.PvP]		= "Interface\\Calendar\\UI-Calendar-Event-PVP",
	[Enum.CalendarEventType.Meeting]	= "Interface\\Calendar\\MeetingIcon",
	[Enum.CalendarEventType.Other]		= "Interface\\Calendar\\UI-Calendar-Event-Other",
}]==],
["GainFlareAnimationMixin"] = [==[{}]==],
["GameDialogBaseMixin"] = [==[{}]==],
["GameDialogCoverFrameMixin"] = [==[{}]==],
["GameDialogDefsUtil"] = [==[{}]==],
["GameEvent"] = [==[{}]==],
["GameMenuEscPriority"] = [==[{
	-- Static popups
	Dialog = 1,

	-- Context menus, spell flyouts, popup lists
	Menu = 2,

	--[[
	Consumes ESC for active spell interactions before normal
	UI teardown begins. These occur prior to addons because
	the casting may be in support of the addon, such as
	casting a spell to create a profession item.
	]]--
	
	Casting = 4,

	--[[
	Framework-owned overlays or top-level mode handlers that
	must run before normal panel teardown, such as
	OpacityFrame, HelpFrame, and HouseEditor.
	]]--
	FrameworkPre = 5,

	--[[
	For foundational UI such as edit mode that would
	be expected to be closed before an addon behind it.
	]]--
	Framework = 6,

	-- Use only when a framework handler must run immediately after another framework handler.
	FrameworkPost = 7,

	--[[
	For addons whose handler order is generally unimportant.
	Do not rely on ordering within this bucket.
	Note, this should be replaced in the future with an approach
	that attempts to close these UIs in an order related to their
	display level.
	]]--
	AddOn = 8,

	--[[
	For generic post-addon cleanup that should occur after all
	addon handlers have had a chance to run.
	]]--
	AddOnPost = 9,

	--[[
	Reserved for ordered follow-up after AddOnPost cleanup,
	such as CloseAllWindows and LootFrame.
	]]--
	AddOnPost2 = 10,

	-- Final gameplay fallback after no UI handler claimed ESC.
	World = 11,
}]==],
["GameMenuFrameMixin"] = [==[{}]==],
["GameRulesUtil"] = [==[{}]==],
["GameTooltipUnitHealthBarMixin"] = [==[{ }]==],
["GameTooltipUnitHealthBarSecureMixin"] = [==[{}]==],
["GameTutorials"] = [==[{}]==],
["GamepadActionBarBindingUtil"] = [==[{}]==],
["GamepadActionBarButtonFlyoutMixin"] = [==[{}]==],
["GamepadActionBarButtonMixin"] = [==[{}]==],
["GamepadActionBarEditFrameInfoFrameTitleBoxMixin"] = [==[{}]==],
["GamepadActionBarEditFrameMixin"] = [==[{}]==],
["GamepadActionBarMixin"] = [==[{}]==],
["GamepadActionBarPageTrackerSlotMixin"] = [==[{}]==],
["GamepadActionBarStyleUtil"] = [==[{}]==],
["GamepadBagBarMixin"] = [==[{}]==],
["GamepadBagSlotMixin"] = [==[{}]==],
["GamepadBaseDialogMixin"] = [==[{}]==],
["GamepadButtonIconWithTextMixin"] = [==[{}]==],
["GamepadClassActionButtonMixin"] = [==[{}]==],
["GamepadFlyoutPopupButtonMixin"] = [==[{}]==],
["GamepadFrameControlsManagerMixin"] = [==[{}]==],
["GamepadGroupLootRollFrameMixin"] = [==[{}]==],
["GamepadHudInfoMixin"] = [==[{}]==],
["GamepadIconIntroTrackerMixin"] = [==[{}]==],
["GamepadInputSequenceMixin"] = [==[{}]==],
["GamepadItemPickupCursorMixin"] = [==[{}]==],
["GamepadMainActionBarFrameMixin"] = [==[{}]==],
["GamepadMode"] = [==[{}]==],
["GamepadPageIndicatorMixin"] = [==[{}]==],
["GamepadPersistentInputLegendEntryMixin"] = [==[{}]==],
["GamepadPersistentInputLegendMixin"] = [==[{}]==],
["GamepadPetActionFlyoutButtonMixin"] = [==[{}]==],
["GamepadPetActionFlyoutMixin"] = [==[{}]==],
["GamepadPetSpellFlyoutMixin"] = [==[{}]==],
["GamepadPopupHandler"] = [==[{}]==],
["GamepadPressAndHoldButtonMixin"] = [==[{}]==],
["GamepadRadialContextMenuMixin"] = [==[{}]==],
["GamepadRadialMixin"] = [==[{}]==],
["GamepadRadialSegmentMixin"] = [==[{}]==],
["GamepadReticleMixin"] = [==[{}]==],
["GamepadReticleSwingTimerMixin"] = [==[{}]==],
["GamepadScrollBarHintMixin"] = [==[{}]==],
["GamepadSharedUtility"] = [==[{}]==],
["GamepadTabIndicatorButtonMixin"] = [==[{}]==],
["GamepadTabIndicatorsMixin"] = [==[{}]==],
["GamepadTargetingState"] = [==[{
	NONE = 0,
	HOSTILE = 1,
	FRIENDLY = 2,
	BOTH = 3,
}]==],
["GarrAutoCombatUtil"] = [==[{}]==],
["GarrisonFollowerOptions"] = [==[{ }]==],
["GarrisonFollowerPortraitMixin"] = [==[{ }]==],
["GearEnchantAnimationMixin"] = [==[{}]==],
["GearManagerPopupFrameMixin"] = [==[{}]==],
["GearSetButtonMixin"] = [==[{}]==],
["GhostFrameMixin"] = [==[{}]==],
["GlobalRaidWarningFrameMixin"] = [==[{}]==],
["GlowEmitterMixin"] = [==[{}]==],
["GossipFrameSharedMixin"] = [==[{}]==],
["GossipGreetingTextMixin"] = [==[{ }]==],
["GossipOptionButtonMixin"] = [==[{ }]==],
["GossipSharedTitleButtonMixin"] = [==[{}]==],
["GradualAnimatedStatusBarMixin"] = [==[{}]==],
["GraphicsOverrides"] = [==[{}]==],
["GridButtonTrayMixin"] = [==[{}]==],
["GridLayoutFrameMixin"] = [==[{}]==],
["GridLayoutManagerMixin"] = [==[{}]==],
["GridLayoutMixin"] = [==[{}]==],
["GridLayoutRegionEntryMixin"] = [==[{}]==],
["GridLayoutSectionGroupMixin"] = [==[{}]==],
["GridLayoutSectionMixin"] = [==[{}]==],
["GridLayoutUtil"] = [==[{}]==],
["GridLayoutUtilCrossSectionStrategy"] = [==[{}]==],
["GridLayoutUtilPrimaryPaddingStrategy"] = [==[{}]==],
["GridLayoutUtilSecondaryPaddingStrategy"] = [==[{}]==],
["GridLayoutUtilSectionStrategy"] = [==[{}]==],
["GridSelectorFrameMixin"] = [==[{}]==],
["GroupBuffFilterMixin"] = [==[{}]==],
["GroupBuffFilterSectionMixin"] = [==[{}]==],
["GroupBuffMixin"] = [==[{}]==],
["GuildAchievementPointDisplayMixin"] = [==[{}]==],
["GuildInstanceDifficultyMixin"] = [==[{ }]==],
["GuildMicroButtonMixin"] = [==[{}]==],
["GuildRenameFrameMixin"] = [==[{}]==],
["GuildRenameManagedFlowMixin"] = [==[{}]==],
["GuildRenamedAlertMixin"] = [==[{}]==],
["HUNTER_PET_BONUS"] = [==[{}]==],
["HearthsteelVFXBaseMixin"] = [==[{}]==],
["HelpFrameMixin"] = [==[{}]==],
["HelpMicroButtonMixin"] = [==[{}]==],
["HelpPlate"] = [==[{}]==],
["HelpPlateBoxMixin"] = [==[{}]==],
["HelpPlateButtonMixin"] = [==[{}]==],
["HelpPlateTileMixin"] = [==[{}]==],
["HelpPlateTooltipMixin"] = [==[{}]==],
["HelpTip"] = [==[{ }]==],
["HelpTipTemplateMixin"] = [==[{ }]==],
["HonorBarMixin"] = [==[{}]==],
["HorizontalButtonTrayMixin"] = [==[{}]==],
["HorizontalLayoutMixin"] = [==[{}]==],
["HouseFavorBarMixin"] = [==[{}]==],
["HousingMicroButtonMixin"] = [==[{}]==],
["ICON_LIST"] = [==[{
	"|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:",
	"|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_2:",
	"|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_3:",
	"|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_4:",
	"|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_5:",
	"|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_6:",
	"|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_7:",
	"|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_8:",
}]==],
["ICON_TAG_LIST"] = [==[{
	[strlower(ICON_TAG_RAID_TARGET_STAR1)] = 1,
	[strlower(ICON_TAG_RAID_TARGET_STAR2)] = 1,
	[strlower(ICON_TAG_RAID_TARGET_STAR3)] = 1,
	[strlower(ICON_TAG_RAID_TARGET_CIRCLE1)] = 2,
	[strlower(ICON_TAG_RAID_TARGET_CIRCLE2)] = 2,
	[strlower(ICON_TAG_RAID_TARGET_CIRCLE3)] = 2,
	[strlower(ICON_TAG_RAID_TARGET_DIAMOND1)] = 3,
	[strlower(ICON_TAG_RAID_TARGET_DIAMOND2)] = 3,
	[strlower(ICON_TAG_RAID_TARGET_DIAMOND3)] = 3,
	[strlower(ICON_TAG_RAID_TARGET_TRIANGLE1)] = 4,
	[strlower(ICON_TAG_RAID_TARGET_TRIANGLE2)] = 4,
	[strlower(ICON_TAG_RAID_TARGET_TRIANGLE3)] = 4,
	[strlower(ICON_TAG_RAID_TARGET_MOON1)] = 5,
	[strlower(ICON_TAG_RAID_TARGET_MOON2)] = 5,
	[strlower(ICON_TAG_RAID_TARGET_MOON3)] = 5,
	[strlower(ICON_TAG_RAID_TARGET_SQUARE1)] = 6,
	[strlower(ICON_TAG_RAID_TARGET_SQUARE2)] = 6,
	[strlower(ICON_TAG_RAID_TARGET_SQUARE3)] = 6,
	[strlower(ICON_TAG_RAID_TARGET_CROSS1)] = 7,
	[strlower(ICON_TAG_RAID_TARGET_CROSS2)] = 7,
	[strlower(ICON_TAG_RAID_TARGET_CROSS3)] = 7,
	[strlower(ICON_TAG_RAID_TARGET_SKULL1)] = 8,
	[strlower(ICON_TAG_RAID_TARGET_SKULL2)] = 8,
	[strlower(ICON_TAG_RAID_TARGET_SKULL3)] = 8,
	[strlower(RAID_TARGET_1)] = 1,
	[strlower(RAID_TARGET_2)] = 2,
	[strlower(RAID_TARGET_3)] = 3,
	[strlower(RAID_TARGET_4)] = 4,
	[strlower(RAID_TARGET_5)] = 5,
	[strlower(RAID_TARGET_6)] = 6,
	[strlower(RAID_TARGET_7)] = 7,
	[strlower(RAID_TARGET_8)] = 8,
}]==],
["INVENTORY_ALERT_COLORS"] = [==[{}]==],
["INVENTORY_ALERT_STATUS_SLOTS"] = [==[{}]==],
["INVSLOTS_EQUIPABLE_IN_COMBAT"] = [==[{
[INVSLOT_MAINHAND] = true,
[INVSLOT_OFFHAND] = true,
[INVSLOT_RANGED] = true,
}]==],
["ITEMSUBCLASSTYPES"] = [==[{
	["DAGGER"] = { classID = 2, subClassID = 15},
}]==],
["ITEM_QUALITY_COLORS"] = [==[{ }]==],
["ITEM_QUALITY_OVERRIDES"] = [==[{
	[Enum.ItemQuality.Poor] = Enum.ColorOverride.ItemQualityPoor,
	[Enum.ItemQuality.Common] = Enum.ColorOverride.ItemQualityCommon,
	[Enum.ItemQuality.Uncommon] = Enum.ColorOverride.ItemQualityUncommon,
	[Enum.ItemQuality.Rare] = Enum.ColorOverride.ItemQualityRare,
	[Enum.ItemQuality.Epic] = Enum.ColorOverride.ItemQualityEpic,
	[Enum.ItemQuality.Legendary] = Enum.ColorOverride.ItemQualityLegendary,
	[Enum.ItemQuality.Artifact] = Enum.ColorOverride.ItemQualityArtifact,
	[Enum.ItemQuality.Heirloom] = Enum.ColorOverride.ItemQualityAccount
}]==],
["ITEM_SEARCHBAR_LIST"] = [==[{
	"BagItemSearchBox",
	"GuildItemSearchBox",
	"BankItemSearchBox",
}]==],
["ITEM_TEXT_FONTS"] = [==[{
	["ParchmentLarge"] = {
		["P"]  = QuestFont,
		["H1"] = Fancy48Font,
		["H2"] = Game20Font,
		["H3"] = Fancy32Font
	},
	["default"] = {
		["P"]  = QuestFont,
		["H1"] = QuestFont,
		["H2"] = QuestFont,
		["H3"] = QuestFont
	}
}]==],
["IconDataProviderExtraType"] = [==[{
	None = 1,
	Spellbook = 2,
	Equipment = 3,
	Transmog = 4
}]==],
["IconDataProviderMixin"] = [==[{}]==],
["IconIntroFlyinAnimMixin"] = [==[{}]==],
["IconIntroTrackerMixin"] = [==[{}]==],
["IconSelectorEditBoxMixin"] = [==[{}]==],
["IconSelectorPopupFrameTemplateMixin"] = [==[{}]==],
["IgnoreListButtonMixin"] = [==[{}]==],
["ImportDataStreamMixin"] = [==[{}]==],
["InactiveCurrencyCheckboxMixin"] = [==[{}]==],
["InboxMixin"] = [==[{}]==],
["InboxNextPageMixin"] = [==[{}]==],
["InboxPrevPageMixin"] = [==[{}]==],
["InputDeviceIconVariant"] = [==[{
	Standard = 1,
	NoShadow = 2,
}]==],
["InputIconTextureMixin"] = [==[{
	mappedButtonKey = GAMEPAD_FACE_BOTTOM,
	isHoldAction = false,
	useDropShadow = true,
}]==],
["InputIconTextureSetUtility"] = [==[{}]==],
["InputPromptLegends"] = [==[{ PromptTemplates = SupportedPromptTemplates, InputPromptLegendMixin = {} }]==],
["InputPromptMixin"] = [==[{}]==],
["InputUtil"] = [==[{}]==],
["InstanceAbandonMixin"] = [==[{ }]==],
["InstanceDifficultyMixin"] = [==[{ }]==],
["InterfaceOverrides"] = [==[{}]==],
["InterpolatorMixin"] = [==[{}]==],
["InterpolatorUtil"] = [==[{}]==],
["InvisibleMouseOverFrameMixin"] = [==[{}]==],
["Item"] = [==[{}]==],
["ItemAlertFrameMixin"] = [==[{}]==],
["ItemButtonConstants"] = [==[{
	ContextMatch =
	{
		Standard = 1,
		RuneForging = 2,
	},
}]==],
["ItemButtonMixin"] = [==[{}]==],
["ItemButtonUtil"] = [==[{}]==],
["ItemLocation"] = [==[{}]==],
["ItemLocationMixin"] = [==[{}]==],
["ItemMixin"] = [==[{}]==],
["ItemQualityColorOverrideMixin"] = [==[{
	OverrideData =
	{
		{
			qualityBase = Enum.ItemQuality.Poor,
			qualityOverride = Enum.ColorOverride.ItemQualityPoor
		},
		{
			qualityBase = Enum.ItemQuality.Common,
			qualityOverride = Enum.ColorOverride.ItemQualityCommon
		},
		{
			qualityBase = Enum.ItemQuality.Uncommon,
			qualityOverride = Enum.ColorOverride.ItemQualityUncommon
		},
		{
			qualityBase = Enum.ItemQuality.Rare,
			qualityOverride = Enum.ColorOverride.ItemQualityRare
		},
		{
			qualityBase = Enum.ItemQuality.Epic,
			qualityOverride = Enum.ColorOverride.ItemQualityEpic
		},
		{
			qualityBase = Enum.ItemQuality.Legendary,
			qualityOverride = Enum.ColorOverride.ItemQualityLegendary
		},
		{
			qualityBase = Enum.ItemQuality.Artifact,
			qualityOverride = Enum.ColorOverride.ItemQualityArtifact
		},
		{
			qualityBase = Enum.ItemQuality.Heirloom,
			qualityOverride = Enum.ColorOverride.ItemQualityAccount
		}
	};
}]==],
["ItemRefTooltipMixin"] = [==[{}]==],
["ItemTextFrameMixin"] = [==[{}]==],
["ItemTransmogInfoMixin"] = [==[{}]==],
["ItemUtil"] = [==[{}]==],
["JoinQueueButtonMixin"] = [==[{}]==],
["KeyBindingFrameBindingTemplateMixin"] = [==[{}]==],
["KeyCommand"] = [==[{
	RUN_ON_UP = true,
	RUN_ON_DOWN = false,
}]==],
["KeyRingMixin"] = [==[{}]==],
["KeybindingsOverrides"] = [==[{}]==],
["LFDMicroButtonMixin"] = [==[{}]==],
["LFGEyeTemplateMixin"] = [==[{}]==],
["LFG_CATEGORY_NAMES"] = [==[{
	[LE_LFG_CATEGORY_LFD] = LOOKING_FOR_DUNGEON,
	[LE_LFG_CATEGORY_RF] = RAID_FINDER,
	[LE_LFG_CATEGORY_SCENARIO] = SCENARIOS,
	[LE_LFG_CATEGORY_LFR] = LOOKING_FOR_RAID,
	[LE_LFG_CATEGORY_FLEXRAID] = FLEX_RAID,
	[LE_LFG_CATEGORY_WORLDPVP] = WORLD_PVP,
	[LE_LFG_CATEGORY_BATTLEFIELD] = LFG_CATEGORY_BATTLEFIELD,
	[LE_LFG_CATEGORY_LAIR] = LAIR,
}]==],
["LOOTUPGRADEFRAME_QUALITY_TEXTURES"] = [==[{
	[Enum.ItemQuality.Uncommon]	= {
		border = "loottoast-itemborder-green",
		arrow = "loottoast-arrow-green"
	},
	[Enum.ItemQuality.Rare]	= {
		border = "loottoast-itemborder-blue",
		arrow = "loottoast-arrow-blue"
	},
	[Enum.ItemQuality.Epic]	= {
		border = "loottoast-itemborder-purple",
		arrow = "loottoast-arrow-purple"
	},
	[Enum.ItemQuality.Legendary] = {
		border = "loottoast-itemborder-orange",
		arrow = "loottoast-arrow-orange"
	}
}]==],
["LOOTWONALERTFRAME_VALUES"] = [==[{
	WonRoll = { bgOffsetX=0, bgOffsetY=0, labelOffsetX=7, labelOffsetY=5, labelText=YOU_WON_LABEL, glowAtlas="loottoast-glow"},
	Default = { bgOffsetX=0, bgOffsetY=0, labelOffsetX=7, labelOffsetY=5, labelText=YOU_RECEIVED_LABEL, glowAtlas="loottoast-glow"},
	Upgraded = { bgOffsetX=0, bgOffsetY=0, labelOffsetX=7, labelOffsetY=5, labelText=ITEM_UPGRADED_LABEL, bgAtlas="LootToast-MoreAwesome", glowAtlas="loottoast-glow", soundKit=SOUNDKIT.UI_WARFORGED_ITEM_LOOT_TOAST},
	LessAwesome = { bgOffsetX=0, bgOffsetY=0, labelOffsetX=7, labelOffsetY=5, labelText=YOU_RECEIVED_LABEL, bgAtlas="LootToast-LessAwesome", soundKit=SOUNDKIT.UI_RAID_LOOT_TOAST_LESSER_ITEM_WON},
	GarrisonCache = { bgOffsetX=-4, bgOffsetY=0, labelOffsetX=7, labelOffsetY=1, labelText=GARRISON_CACHE, glowAtlas="CacheToast-Glow", bgAtlas="CacheToast", noIconBorder=true, iconUnderBG=true},
	Horde = { bgOffsetX=-1, bgOffsetY=-1, labelOffsetX=7, labelOffsetY=3, labelText=YOU_EARNED_LABEL, pvpAtlas="loottoast-bg-horde", glowAtlas="loottoast-glow"},
	Alliance = { bgOffsetX=-1, bgOffsetY=-1, labelOffsetX=7, labelOffsetY=3, labelText=YOU_EARNED_LABEL, pvpAtlas="loottoast-bg-alliance", glowAtlas="loottoast-glow"},
	RatedHorde = { bgOffsetX=0, bgOffsetY=0, labelOffsetX=7, labelOffsetY=3, labelText=YOU_EARNED_LABEL, pvpAtlas="pvprated-loottoast-bg-horde", glowAtlas="loottoast-glow"},
	RatedAlliance = { bgOffsetX=0, bgOffsetY=0, labelOffsetX=7, labelOffsetY=3, labelText=YOU_EARNED_LABEL, pvpAtlas="pvprated-loottoast-bg-alliance", glowAtlas="loottoast-glow"},
	Azerite = { bgOffsetX=0, bgOffsetY=0, labelOffsetX=7, labelOffsetY=3, labelText=AZERITE_EMPOWERED_ITEM_LOOT_LABEL, bgAtlas="LootToast-Azerite", glowAtlas="loottoast-glow", soundKit=SOUNDKIT.UI_AZERITE_EMPOWERED_ITEM_LOOT_TOAST},
	Conduit = { bgOffsetX=0, bgOffsetY=0, labelOffsetX=7, labelOffsetY=3, labelText=CONDUIT_ITEM_LOOT_LABEL, bgAtlas="loottoast-oribos", noIconBorder=true, glowAtlas="loottoast-glow"},
	Corrupted = { bgOffsetX=0, bgOffsetY=0, labelOffsetX=7, labelOffsetY=3, labelText=CORRUPTED_ITEM_LOOT_LABEL, bgAtlas="LootToast-Nzoth", glowAtlas="loottoast-glow", soundKit=SOUNDKIT.UI_CORRUPTED_ITEM_LOOT_TOAST},
	TradingPostCurrency = { bgOffsetX=-4, bgOffsetY=0, labelOffsetX=7, labelOffsetY=1, labelText=TRADERS_CACHE, glowAtlas="CacheToast-Glow", bgAtlas="CacheToast", noIconBorder=true, iconUnderBG=true, soundKit=SOUNDKIT.TRADING_POST_UI_COLLECTING_COINS},
}]==],
["LOOT_BORDER_BY_QUALITY"] = [==[{
	[Enum.ItemQuality.Common] = "loottoast-itemborder-white",
	[Enum.ItemQuality.Uncommon] = "loottoast-itemborder-green",
	[Enum.ItemQuality.Rare] = "loottoast-itemborder-blue",
	[Enum.ItemQuality.Epic] = "loottoast-itemborder-purple",
	[Enum.ItemQuality.Legendary] = "loottoast-itemborder-orange",
	[Enum.ItemQuality.Heirloom] = "loottoast-itemborder-heirloom",
	[Enum.ItemQuality.Artifact] = "loottoast-itemborder-artifact"
}]==],
["LOOT_JOURNAL_ITEM_SETS_QUALITY_ICON_BORDER_ATLASES"] = [==[{
	[Enum.ItemQuality.Uncommon] = "loottab-set-itemborder-green",
	[Enum.ItemQuality.Rare] = "loottab-set-itemborder-blue",
	[Enum.ItemQuality.Epic] = "loottab-set-itemborder-purple"
}]==],
["LandingPageMajorFactionList"] = [==[{}]==],
["LanguagesOverrides"] = [==[{}]==],
["LargeMoneyInputBoxMixin"] = [==[{}]==],
["LargeMoneyInputFrameMixin"] = [==[{}]==],
["LeaveInstanceGroupButtonMixin"] = [==[{}]==],
["LeavePartyButtonMixin"] = [==[{}]==],
["LeaveQueueButtonMixin"] = [==[{}]==],
["LegacyChallengeViewedUtil"] = [==[{}]==],
["LegacyMicroButtonMixin"] = [==[{}]==],
["LevelRangeFrameMixin"] = [==[{}]==],
["LevelUpMaxAnimationMixin"] = [==[{}]==],
["LevelUpRolloverAnimationMixin"] = [==[{}]==],
["LineMixin"] = [==[{}]==],
["LinkTypes"] = [==[{
	AADCOpenConfig = "aadcopenconfig",
	Action = "action",
	AddOn = "addon",
	AdventureGuide = "journal",
	APIDocumentation = "api",
	AzeriteEssence = "azessence",
	BattlegroundUI = "battleground",
	BattlePet = "battlepet",
	BattlePetAbility = "battlePetAbil",
	BNPlayer = "BNplayer",
	BNPlayerCommunity = "BNplayerCommunity",
	CalendarEvent = "calendarEvent",
	CensoredMessage = "censoredmessage",
	CensoredMessageRewrite = "censoredmessagerewrite",
	CensoredMessageConfirmSend = "censoredmessageconfirmsend",
	Channel = "channel",
	ClubFinder = "clubFinder",
	ClubTicket = "clubTicket",
	Community = "community",
	DeathRecap = "death",
	DelveCompanionConfig = "delvecompanionconfig",
	DungeonScore = "dungeonScore",
	-- EditModeLayout = "layout",
	EventPOI = "eventpoi",
	GarrisonFollower = "garrfollower",
	GarrisonFollowerAbility = "garrfollowerability",
	GarrisonMission = "garrmission",
	GMChat = "GMChat",
	GroupFinderUI = "lfd",
	HousingDecor = "housingdecor",
	InitiativeTask = "initiativetask",
	Item = "item",
	LevelUpToast = "levelup",
	LFGListing = "lfglisting",
	LootHistory = "lootHistory",
	MountEquipment = "mountequipment",
	PerksActivity = "perksactivity",
	Player = "player",
	PlayerCommunity = "playerCommunity",
	PlayerGM = "playerGM",
	PvPRating = "pvpRating",
	PvPTalentsUI = "honortalent",
	PvPUI = "pvpbgs",
	RaidTargetIcon = "icon",
	ReportCensoredMessage = "reportcensoredmessage",
	SpecializationsUI = "specpane",
	Spell = "spell",
	StoreCategory = "storecategory",
	TalentBuild = "talentbuild",
	TalentsUI = "talentpane",
	TransmogAppearance = "transmogappearance",
	TransmogIllusion = "transmogillusion",
	TransmogCustomSet = "customset",
	TransmogSet = "transmogset",
	Unit = "unit",
	URLIndex = "urlIndex",
	WarbandScene = "warbandScene",
	WorldMapWaypoint = "worldmap",
	WorldQuest = "worldquest",
	Talent = "talent",
	DiscordUser = "discorduser",
	DiscordUserCommunity = "discorduserCommunity",
	HousingBlueprint = "housingblueprint",
}]==],
["LinkUtil"] = [==[{}]==],
["ListHeaderMixin"] = [==[{}]==],
["ListHeaderVisualMixin"] = [==[{}]==],
["LoadingSpinnerMixin"] = [==[{}]==],
["LocaleUtil"] = [==[{}]==],
["LoopingSoundEffectMixin"] = [==[{}]==],
["LootFrameBaseElementMixin"] = [==[{}]==],
["LootFrameElementSlideOutRightAnimMixin"] = [==[{}]==],
["LootFrameMixin"] = [==[{}]==],
["LootHistoryElementAnimationMixin"] = [==[{}]==],
["LootHistoryElementMixin"] = [==[{}]==],
["LootHistoryFrameMixin"] = [==[{}]==],
["LootHistoryRollTooltipLineMixin"] = [==[{}]==],
["LootItemExtendedMixin"] = [==[{}]==],
["LossOfControlMixin"] = [==[{}]==],
["LowHealthFrameMixin"] = [==[{}]==],
["MATERIAL_TEXT_COLOR_TABLE"] = [==[{
	["Default"] = DEFAULT_MATERIAL_TEXT_COLOR,
	["Stone"] = STONE_MATERIAL_TEXT_COLOR,
	["Parchment"] = PARCHMENT_MATERIAL_TEXT_COLOR,
	["Marble"] = MARBLE_MATERIAL_TEXT_COLOR,
	["Silver"] = SILVER_MATERIAL_TEXT_COLOR,
	["Bronze"] = BRONZE_MATERIAL_TEXT_COLOR,
	["ParchmentLarge"] = PARCHMENTLARGE_MATERIAL_TEXT_COLOR,
}]==],
["MATERIAL_TITLETEXT_COLOR_TABLE"] = [==[{
	["Default"] = DEFAULT_MATERIAL_TITLETEXT_COLOR,
	["Stone"] = STONE_MATERIAL_TITLETEXT_COLOR,
	["Parchment"] = PARCHMENT_MATERIAL_TITLETEXT_COLOR,
	["Marble"] = MARBLE_MATERIAL_TITLETEXT_COLOR,
	["Silver"] = SILVER_MATERIAL_TITLETEXT_COLOR,
	["Bronze"] = BRONZE_MATERIAL_TITLETEXT_COLOR,
	["ParchmentLarge"] = PARCHMENTLARGE_MATERIAL_TITLETEXT_COLOR,
}]==],
["MODELFRAME_UI_CAMERA_POSITION"] = [==[{ x = 4, y = 0, z = 0, }]==],
["MODELFRAME_UI_CAMERA_TARGET"] = [==[{ x = 0, y = 0, z = 0, }]==],
["MODEL_SCENE_ACTOR_DIMENSIONS_FOR_NORMALIZATION"] = [==[{ width = .9984, depth = 1.121, height = 2.118 }]==],
["MONEY_DENOMINATION_SYMBOLS_BY_DISPLAY_TYPE"] = [==[{
	[MoneyDenominationDisplayType.Copper] = COPPER_AMOUNT_SYMBOL,
	[MoneyDenominationDisplayType.Silver] = SILVER_AMOUNT_SYMBOL,
	[MoneyDenominationDisplayType.Gold] = GOLD_AMOUNT_SYMBOL,
	[MoneyDenominationDisplayType.AuctionHouseCopper] = COPPER_AMOUNT_SYMBOL,
	[MoneyDenominationDisplayType.AuctionHouseSilver] = SILVER_AMOUNT_SYMBOL,
	[MoneyDenominationDisplayType.AuctionHouseGold] = GOLD_AMOUNT_SYMBOL,
}]==],
["MacMicrophoneAccessWarningMixin"] = [==[{}]==],
["MagnetismPreviewLineMixin"] = [==[{}]==],
["MailMixin"] = [==[{}]==],
["MainActionBarDownButtonMixin"] = [==[{}]==],
["MainActionBarMixin"] = [==[{}]==],
["MainActionBarSwappableButtonMixin"] = [==[{}]==],
["MainActionBarUpButtonMixin"] = [==[{}]==],
["MainHelpPlateButtonMixin"] = [==[{}]==],
["MainMenuBarBagManager"] = [==[{}]==],
["MainMenuBarEndCapMixin"] = [==[{}]==],
["MainMenuBarVehicleLeaveButtonMixin"] = [==[{}]==],
["MainMenuFrameMixin"] = [==[{}]==],
["MainMenuMicroButtonMixin"] = [==[{}]==],
["MajorFactionButtonLockedStateMixin"] = [==[{}]==],
["MajorFactionButtonMixin"] = [==[{}]==],
["MajorFactionButtonUnlockedStateMixin"] = [==[{}]==],
["MajorFactionCelebrationBannerMixin"] = [==[{}]==],
["MajorFactionListMixin"] = [==[{}]==],
["MajorFactionRenownProgressBarMixin"] = [==[{}]==],
["MajorFactionRenownRewardMixin"] = [==[{}]==],
["MajorFactionUnlockToastMixin"] = [==[{}]==],
["MajorFactionWatchFactionButtonMixin"] = [==[{}]==],
["MajorFactionsRenownToastMixin"] = [==[{}]==],
["ManaAlternatePowerMixin"] = [==[{}]==],
["ManagedFrameContainerMixin"] = [==[{}]==],
["ManagedFrameMixin"] = [==[{ }]==],
["ManagedLayoutFrameMixin"] = [==[{}]==],
["MapCanvasSecureUtil"] = [==[{}]==],
["MapLegendButtonMixin"] = [==[{ }]==],
["MapLegendData"] = [==[{
	{CategoryTitle = MAP_LEGEND_CATEGORY_QUESTS,      CategoryData = QuestsCategoryData},
	{CategoryTitle = MAP_LEGEND_CATEGORY_ACTIVITIES,  CategoryData = ActivitiesCategoryData},
	{CategoryTitle = MAP_LEGEND_CATEGORY_MOVEMENT,    CategoryData = MovementCategoryData},
}]==],
["MapLegendMixin"] = [==[{ }]==],
["MapLegendPinDefinitions"] = [==[{
	CampaignQuest =		{Atlas = "Quest-Campaign-Available", fixedWidth = 24, fixedHeight = 24, Name = MAP_LEGEND_CAMPAIGN,   Tooltip = MAP_LEGEND_CAMPAIGN_TOOLTIP,    TemplateNames = {"QuestPinTemplate","QuestOfferPinTemplate"},  MetaData = {questClassification = Enum.QuestClassification.Campaign }},
	ImportantQuest =	{Atlas = "UI-QuestPoiImportant-QuestBang", fixedWidth = 28, fixedHeight = 32,  Name = MAP_LEGEND_IMPORTANT,  Tooltip = MAP_LEGEND_IMPORTANT_TOOLTIP,   TemplateNames = {"QuestPinTemplate","QuestOfferPinTemplate"},  MetaData = {questClassification = Enum.QuestClassification.Important}},
	LegendaryQuest =	{Atlas = "UI-QuestPoiLegendary-QuestBang",  Name = MAP_LEGEND_LEGENDARY,  Tooltip = MAP_LEGEND_LEGENDARY_TOOLTIP,   TemplateNames = {"QuestPinTemplate","QuestOfferPinTemplate"}, MetaData = {questClassification = Enum.QuestClassification.Legendary}},
	MetaQuest =			{Atlas = "UI-QuestPoiWrapper-QuestBang",    Name = MAP_LEGEND_META,       Tooltip = MAP_LEGEND_META_TOOLTIP,        TemplateNames = {"QuestPinTemplate","QuestOfferPinTemplate"}, MetaData = {questClassification = Enum.QuestClassification.Meta}},
	RepeatableQuest =	{Atlas = "UI-QuestPoiRecurring-QuestBang",    Name = MAP_LEGEND_REPEATABLE, Tooltip = MAP_LEGEND_REPEATABLE_TOOLTIP,        TemplateNames = {"QuestPinTemplate","QuestOfferPinTemplate"}, MetaData = {questClassification = Enum.QuestClassification.Recurring}},
	LocalStoryQuest =	{Atlas = "QuestNormal", fixedWidth = 28, fixedHeight = 28, Name = MAP_LEGEND_LOCALSTORY, Tooltip = MAP_LEGEND_LOCALSTORY_TOOLTIP,  TemplateNames = {"QuestPinTemplate","QuestOfferPinTemplate"}, MetaData = {questClassification = Enum.QuestClassification.Normal}},
	InProgressQuest =	{Atlas = "Quest-In-Progress-Icon-yellow",   Name = MAP_LEGEND_INPROGRESS, Tooltip = MAP_LEGEND_INPROGRESS_TOOLTIP,  TemplateNames = {"QuestPinTemplate"},                         MetaData = {Style = POIButtonUtil.Style.QuestInProgress},     BackgroundAtlas = "UI-QuestPoi-QuestNumber"},
	TurnInQuest =		{Atlas = "UI-QuestPoi-QuestBangTurnIn",     Name = MAP_LEGEND_TURNIN,     Tooltip = MAP_LEGEND_TURNIN_TOOLTIP,      TemplateNames = {"QuestPinTemplate"},                         MetaData = {Style = POIButtonUtil.Style.QuestComplete},       BackgroundAtlas = "UI-QuestPoi-QuestNumber"},
	WorldQuest =		{Atlas = "worldquest-icon",               Name = MAP_LEGEND_WORLDQUEST,     Tooltip = MAP_LEGEND_WORLDQUEST_TOOLTIP,      TemplateNames = {"WorldQuestPinTemplate", "WorldMap_WorldQuestPinTemplate"},  BackgroundAtlas = "UI-QuestPoi-QuestNumber"},
	WorldBoss =			{Atlas = "vignettekillboss",              Name = MAP_LEGEND_WORLDBOSS,      Tooltip = MAP_LEGEND_WORLDBOSS_TOOLTIP,       TemplateNames = {"WorldQuestPinTemplate", "WorldMap_WorldQuestPinTemplate"},  MetaData = {worldQuestType = Enum.QuestTagType.WorldBoss}},
	BonusObjective =	{Atlas = "Bonus-Objective-Star",           Name = MAP_LEGEND_BONUSOBJECTIVE, Tooltip = MAP_LEGEND_BONUSOBJECTIVE_TOOLTIP,  TemplateNames = {"BonusObjectivePinTemplate"}, BackgroundAtlas = "UI-QuestPoi-QuestNumber"},
	LegendEvent =		{Atlas = "minimap-genericevent-hornicon", fixedWidth = 32, fixedHeight = 32, Name = MAP_LEGEND_EVENT,          Tooltip = MAP_LEGEND_EVENT_TOOLTIP,           TemplateNames = {"AreaPOIEventPinTemplate"}, MetaData = {AtlasPrefix="UI-EventPoi"}},
	RareCreature =		{Atlas = "VignetteKill",                  Name = MAP_LEGEND_RARE,           Tooltip = MAP_LEGEND_RARE_TOOLTIP,            TemplateNames = {"VignettePinPOIButtonTemplate"}, MetaData = {Atlas="VignetteKill"}},
	RareEliteCreature = {Atlas = "VignetteKillElite",             Name = MAP_LEGEND_RAREELITE,      Tooltip = MAP_LEGEND_RAREELITE_TOOLTIP,       TemplateNames = {"VignettePinPOIButtonTemplate"}, MetaData = {Atlas="VignetteKillElite"}},
	Dungeon =			{Atlas = "Dungeon",                  Name = MAP_LEGEND_DUNGEON,   Tooltip = MAP_LEGEND_DUNGEON_TOOLTIP,   TemplateNames = {"DungeonEntrancePinTemplate"}, MetaData = {isRaid = false}},
	Raid =				{Atlas = "Raid",                     Name = MAP_LEGEND_RAID,      Tooltip = MAP_LEGEND_RAID_TOOLTIP,      TemplateNames = {"DungeonEntrancePinTemplate"}, MetaData = {isRaid = true}},
	Hub =				{Atlas = "poi-hub",                  Name = MAP_LEGEND_HUB,       Tooltip = MAP_LEGEND_HUB_TOOLTIP,       TemplateNames = {"QuestHubPinTemplate"}},
	DigSite =			{Atlas = "ArchBlob",                 Name = MAP_LEGEND_DIGSITE,   Tooltip = MAP_LEGEND_DIGSITE_TOOLTIP,   TemplateNames = {"DigSitePinTemplate"}},
	PetBattle =			{Atlas = "WildBattlePetCapturable", fixedWidth = 24, fixedHeight = 24, Name = MAP_LEGEND_PETBATTLE, Tooltip = MAP_LEGEND_PETBATTLE_TOOLTIP, TemplateNames = {"PetTamerPinTemplate"}},
	Delve =				{Atlas = "delves-regular",		   Name = MAP_LEGEND_DELVE,		Tooltip = MAP_LEGEND_DELVE_TOOLTIP,		TemplateNames = {"DelveEntrancePinTemplate", "AreaPOIPinTemplate"}, MetaData = {AtlasPrefix="delves-"}},
	Teleport =			{Atlas = "TaxiNode_Continent_Neutral",  Name = MAP_LEGEND_TELEPORT,     Tooltip = MAP_LEGEND_TELEPORT_TOOLTIP,    TemplateNames = {"AreaPOIPinTemplate"}, MetaData = {AtlasPrefix = "TaxiNode_Continent"}},
	Cave =				{Atlas = "CaveUnderground-Up",          Name = MAP_LEGEND_CAVE,         Tooltip = MAP_LEGEND_CAVE_TOOLTIP,        TemplateNames = {"MapLinkPinTemplate"}},
	FlightMaster =		{Atlas = "FlightPath",                  fixedWidth = 24, fixedHeight = 24, Name = MAP_LEGEND_FLIGHTPOINT,  Tooltip = MAP_LEGEND_FLIGHTPOINT_TOOLTIP, TemplateNames = {"FlightPointPinTemplate"}},
}]==],
["MapUtil"] = [==[{}]==],
["MatchmakingQueueFrameMixin"] = [==[{ }]==],
["MathUtil"] = [==[{
	Epsilon = .000001,
}]==],
["MawBuffMixin"] = [==[{}]==],
["MawBuffsContainerMixin"] = [==[{}]==],
["MawBuffsListMixin"] = [==[{}]==],
["MaximizeMinimizeButtonFrameMixin"] = [==[{}]==],
["Menu"] = [==[{}]==],
["MenuCloseReason"] = [==[{
	Unspecified = 1,
	CloseAll = 2,
}]==],
["MenuConstants"] = [==[{
	VerticalLinearDirection = 1,
	VerticalGridDirection = 2,
	HorizontalGridDirection = 3,
	AutoCalculateColumns = nil,
	ElementPollFrequencySeconds = .2,
	PrintSecure = false;
}]==],
["MenuInputContext"] = [==[{
	None = 1,
	MouseButton = 2,
	MouseWheel = 3,
}]==],
["MenuResponse"] = [==[{
	Open = 1, -- Menu remains open and unchanged
	Refresh = 2, -- All frames in the menu are reinitialized
	Close = 3, -- Parent menus remain open but this menu closes
	CloseAll = 4, -- All menus close
}]==],
["MenuStyleMixin"] = [==[{}]==],
["MenuTemplates"] = [==[{}]==],
["MenuUtil"] = [==[{}]==],
["MenuVariants"] = [==[{}]==],
["MessageFrameScrollButtonConstants"] = [==[{
	-- Number of seconds after initially clicking the scroll down/up buttons
	-- before the message frame will scrolled by one message.
	InitialScrollDelay = 0;

	-- Number of seconds that must elapse while holding the scroll down/up
	-- buttons pressed before the message frame will be scrolled by one
	-- message.
	HeldScrollDelay = 0.05;
}]==],
["MessageFrameScrollButtonMixin"] = [==[{}]==],
["MicroButtonFrameMixin"] = [==[{}]==],
["MicroMenuContainerMixin"] = [==[{}]==],
["MicroMenuMixin"] = [==[{}]==],
["MicroMenuUtil"] = [==[{}]==],
["MiniMapCraftingOrderFrameMixin"] = [==[{}]==],
["MiniMapMailFrameMixin"] = [==[{ }]==],
["MinimalSliderMixin"] = [==[{}]==],
["MinimalTabMixin"] = [==[{}]==],
["MinimapClusterMixin"] = [==[{ }]==],
["MinimapConstants"] = [==[{}]==],
["MinimapMailAnimMixin"] = [==[{}]==],
["MinimapMixin"] = [==[{ }]==],
["MinimapPlayerCoordsMixin"] = [==[{}]==],
["MinimapUtil"] = [==[{}]==],
["MinimapZoomInButtonMixin"] = [==[{ }]==],
["MinimapZoomOutButtonMixin"] = [==[{ }]==],
["MirrorTimerAtlas"] = [==[{
	EXHAUSTION = "ui-castingbar-filling-standard",
	BREATH = "ui-castingbar-filling-applyingcrafting",
	DEATH = "ui-castingbar-filling-standard",
	FEIGNDEATH = "ui-castingbar-filling-channel",
}]==],
["MirrorTimerContainerMixin"] = [==[{}]==],
["MirrorTimerMixin"] = [==[{}]==],
["MixinUtil"] = [==[{}]==],
["ModelControlButtonMixin"] = [==[{}]==],
["ModelControlFrameMixin"] = [==[{}]==],
["ModelFrameMixin"] = [==[{}]==],
["ModelPanningFrameMixin"] = [==[{}]==],
["ModelSceneActorMixin"] = [==[{}]==],
["ModelSceneControlButtonMixin"] = [==[{}]==],
["ModelSceneControlFrameMixin"] = [==[{}]==],
["ModelSceneMixin"] = [==[{}]==],
["ModelSceneUtil"] = [==[{}]==],
["ModifyOrbitCameraButtonMixin"] = [==[{}]==],
["MoneyDenominationDisplayMixin"] = [==[{}]==],
["MoneyDenominationDisplayType"] = [==[{
	Copper = { TextureType.Atlas, "coin-copper" },
	Silver = { TextureType.Atlas, "coin-silver" },
	Gold = { TextureType.Atlas, "coin-gold" },
	AuctionHouseCopper = { TextureType.Atlas, "coin-copper" },
	AuctionHouseSilver = { TextureType.Atlas, "coin-silver" },
	AuctionHouseGold = { TextureType.Atlas, "coin-gold" },
}]==],
["MoneyDisplayFrameMixin"] = [==[{}]==],
["MoneyFormatterConfigMixin"] = [==[{}]==],
["MoneyFormatterDisplayMode"] = [==[{
	Texture = 1, -- Prefer coin texture atlases for denominations. If the colorblindMode CVar is 1, Abbreviated style is used instead.
	Abbreviated = 2, -- Prefer abbreviated symbols for denominations ('1g').
	Full = 3, -- Prefer full names for denominations ('1 Gold').
}]==],
["MoneyFormatterPresets"] = [==[{}]==],
["MoneyFormatterUtil"] = [==[{}]==],
["MoneyFormatterZeroDisplayMode"] = [==[{
	Collapse = 1, -- Avoid rendering zero values for any denominations (10001 -> '1g 1c', 0 -> '').
	ShowLower = 2, -- Show zero values for denominations below the first denomination with a non-zero value (100 -> '1s 0c').
	ShowAll = 3, -- Show zero values for all denominations (0 -> '0g 0s 0c').
}]==],
["MoneyFrameEditBoxMixin"] = [==[{}]==],
["MoneyInputFrameMixin"] = [==[{}]==],
["MoneyStringConstants"] = [==[{
	SeparateThousands = true,
	DontSeparateThousands = false,
	CheckGoldThreshold = true,
	DontCheckGoldThreshold = false,
	ShowZeroAsGold = true,
	ShowZeroAsLowerDenomination = false,
}]==],
["MotionSicknessMixin"] = [==[{
	landscapeDarkeningMinSpeed = 14,			-- speed at which to start min alpha from 0
	landscapeDarkeningMinAlpha = 0,				-- alpha at min speed
	landscapeDarkeningMaxSpeed = 100,			-- speed at which to hit max alpha
	landscapeDarkeningMaxAlpha = 0.8,			-- alpha at max speed
	landscapeDarkeningUseFixedScale = true,		-- whether to ignore uiScale
	landscapeDarkeningArtScale = 0.75,			-- how to resize the asset
	landscapeDarkeningUseOval = false,			-- whether to use oval asset instead of circle one
	landscapeDarkeningVerticalOffset = 60;		-- vertical offset from center

	focalCircleUseFixedScale = true,			-- whether to ignore uiScale
	focalCircleArtScale = 0.85,					-- how to resize the asset
	focalCircleVerticalOffset = 60,				-- vertical offset from center
	
	landscapeDarkeningCircleAtlas = "motion-sickness-darkening-circle-black",
	landscapeDarkeningOvalAtlas = "motion-sickness-darkening-oval-black",
	focalCircleAtlas = "motion-sickness-reticle",
}]==],
["MovementCategoryData"] = [==[{ "FlightMaster"}]==],
["MovieFrameMixin"] = [==[{}]==],
["NEW_ITEM_ATLAS_BY_QUALITY"] = [==[{
	[Enum.ItemQuality.Poor] = "bags-glow-white",
	[Enum.ItemQuality.Common] = "bags-glow-white",
	[Enum.ItemQuality.Uncommon] = "bags-glow-green",
	[Enum.ItemQuality.Rare] = "bags-glow-blue",
	[Enum.ItemQuality.Epic] = "bags-glow-purple",
	[Enum.ItemQuality.Legendary] = "bags-glow-orange",
	[Enum.ItemQuality.Artifact] = "bags-glow-artifact",
	[Enum.ItemQuality.Heirloom] = "bags-glow-heirloom"
}]==],
["NPCFriendshipStatusBarMixin"] = [==[{ }]==],
["NamePlateAuraItemMixin"] = [==[{}]==],
["NamePlateBaseMixin"] = [==[{}]==],
["NamePlateBorderTemplateMixin"] = [==[{}]==],
["NamePlateComponentMixin"] = [==[{}]==],
["NamePlateConstants"] = [==[{
	INFO_DISPLAY_CVAR = "nameplateInfoDisplay";
	CAST_BAR_DISPLAY_CVAR = "nameplateCastBarDisplay";
	THREAT_DISPLAY_CVAR = "nameplateThreatDisplay";
	ENEMY_NPC_AURA_DISPLAY_CVAR = "nameplateEnemyNpcAuraDisplay";
	ENEMY_PLAYER_AURA_DISPLAY_CVAR = "nameplateEnemyPlayerAuraDisplay";
	FRIENDLY_PLAYER_AURA_DISPLAY_CVAR = "nameplateFriendlyPlayerAuraDisplay";
	SHOW_DEBUFFS_ON_FRIENDLY_CVAR = "nameplateShowDebuffsOnFriendly";
	DEBUFF_PADDING_CVAR = "nameplateDebuffPadding";
	AURA_SCALE_CVAR = "nameplateAuraScale";
	SIZE_CVAR = "nameplateSize";
	STYLE_CVAR = "nameplateStyle";
	SIMPLIFIED_TYPES_CVAR = "nameplateSimplifiedTypes";
	SOFT_TARGET_NAMEPLATE_SIZE_CVAR = "SoftTargetNameplateSize";
	SOFT_TARGET_ICON_ENEMY_CVAR = "SoftTargetIconEnemy";
	SOFT_TARGET_ICON_FRIEND_CVAR = "SoftTargetIconFriend";
	SOFT_TARGET_ICON_INTERACT_CVAR = "SoftTargetIconInteract";
	SHOW_FRIENDLY_NPCS_CVAR = "nameplateShowFriendlyNpcs";
	SHOW_ONLY_NAME_FOR_FRIENDLY_PLAYER_UNITS_CVAR = "nameplateShowOnlyNameForFriendlyPlayerUnits";
	USE_CLASS_COLOR_FOR_FRIENDLY_PLAYER_UNIT_NAMES_CVAR = "nameplateUseClassColorForFriendlyPlayerUnitNames";
	SHOW_ALL_PERSONAL_AURAS_CVAR = "nameplateShowAllPersonalAuras";
	SHOW_FRIENDLY_REALM_NAME_CVAR = "nameplateShowFriendlyRealmName";
	FORCE_SHOW_UNIT_NAME_CVAR = "nameplateForceShowUnitName";

	PREVIEW_UNIT_TOKEN = "preview";
	SELECTED_BORDER_ATLAS = "UI-HUD-CoolDownManager-Selected-yellow";
	SELECTED_BORDER_OFFSETS = { topLeftX = -3, topLeftY = 2, bottomRightX = 0, bottomRightY = 2 };

	TARGET_BORDER_COLOR = CreateColor(1, 1, 1);
	FOCUS_TARGET_BORDER_COLOR = CreateColor(1.0, 0.49, 0.039);

	AURA_ITEM_HEIGHT = 25;
	CAST_BAR_FONT_HEIGHT = 10;
	CAST_BAR_ICON_HEIGHT = 10;
	CAST_BAR_TO_HEALTH_BAR_SPACING = 2;
	HEALTH_BAR_FONT_HEIGHT = 14;
	HEALTH_BAR_TO_NAME_ABOVE_SPACING = 2;
	HORIZONTAL_INSET = 12; -- This is gap between the side edge of the NamePlate frame and the actual content (e.g., Cast Bar).
	LARGE_CAST_BAR_HEIGHT = 16;
	LARGE_HEALTH_BAR_HEIGHT = 20;
	LARGE_LEVEL_INDICATOR_HEIGHT = 23;
	LEVEL_ICON_HEIGHT = 15;
	LEVEL_ICON_WIDTH = 15;
	LEVEL_INDICATOR_WIDTH = 28;
	LEVEL_FONT_HEIGHT = 10;
	NAME_PLATE_WIDTH = 190;
	SMALL_CAST_BAR_HEIGHT = 6;
	SMALL_HEALTH_BAR_HEIGHT = 13;
	SMALL_LEVEL_INDICATOR_HEIGHT = 16;

	CLASSIC_BORDER_HEIGHT = 16;
	CLASSIC_BORDER_WIDTH = 128;
	CLASSIC_CAST_BAR_HEIGHT = 10;
	CLASSIC_CAST_BAR_ICON_HEIGHT = 14;
	CLASSIC_CAST_BAR_TO_HEALTH_BAR_SPACING = 4;
	CLASSIC_HEALTH_BAR_FONT_HEIGHT = 10;
	CLASSIC_HEALTH_BAR_HEIGHT = 10;
	CLASSIC_HEALTH_BAR_TO_NAME_ABOVE_SPACING = 4;
	CLASSIC_NAME_PLATE_WIDTH = 152;

	NAME_PLATE_SCALES =
	{
		[Enum.NamePlateSize.Small] = { horizontal = 0.75, vertical = 0.8, classification = 0.8, aura = 0.75, aggroHighlight = 1.0},
		[Enum.NamePlateSize.Medium] = { horizontal = 1.0, vertical = 1.0, classification = 1.0, aura = 1.0, aggroHighlight = 1.0},
		[Enum.NamePlateSize.Large] = { horizontal = 1.25, vertical = 1.25, classification = 1.25, aura = 1.25, aggroHighlight = 1.25 },
		[Enum.NamePlateSize.ExtraLarge] = { horizontal = 1.4, vertical = 1.4, classification = 1.4, aura = 1.4, aggroHighlight = 1.4 },
		[Enum.NamePlateSize.Huge] = { horizontal = 1.6, vertical = 1.6, classification = 1.6, aura = 1.6, aggroHighlight = 1.6 },
	};

	NAME_PLATE_SCALES_CLASSIC_STYLE = 	{
		-- The Classic NamePlate Style has a fixed border asset, so vertical and horizontal scales must be the same.
		[Enum.NamePlateSize.Small] = { horizontal = 0.8, vertical = 0.8, classification = 0.8, aura = 0.8, aggroHighlight = 1.0},
		[Enum.NamePlateSize.Medium] = { horizontal = 1.0, vertical = 1.0, classification = 1.0, aura = 1.0, aggroHighlight = 1.0},
		[Enum.NamePlateSize.Large] = { horizontal = 1.25, vertical = 1.25, classification = 1.25, aura = 1.25, aggroHighlight = 1.25 },
		[Enum.NamePlateSize.ExtraLarge] = { horizontal = 1.4, vertical = 1.4, classification = 1.4, aura = 1.4, aggroHighlight = 1.4 },
		[Enum.NamePlateSize.Huge] = { horizontal = 1.6, vertical = 1.6, classification = 1.6, aura = 1.6, aggroHighlight = 1.6 },
	};

	NAME_ANCHOR_STYLES =
	{
		["InsideHealthBar"] = 1,
		["AboveHealthBar"] = 2,
		["CenteredAboveHealthBar"] = 3, -- Used by the Classic Style.
	};
}]==],
["NamePlateDriverMixin"] = [==[{}]==],
["NamePlateEnemyFrameOptions"] = [==[{
	colorHealthBySelection = true,
	colorHealthWithExtendedColors = true,
	colorNameBySelection = true,
	colorNameWithExtendedColors = true,
	considerSelectionInCombatAsHostile = true,
	defaultBorderColor = CreateColor(0, 0, 0, 1),
	displayAggroHighlight = false,
	displayHealPrediction = true,
	displayName = true,
	displayNameByPlayerNameRules = true,
	displayNameWhenSelected = true,
	displaySelectionHighlight = false,
	displaySelectionHighlightOnMouseover = true,
	fadeOutOfRange = false,
	greyOutWhenTapDenied = true,
	nameMouseoverColor = nil, -- nil = no highlight.
	selectedBorderColor = CreateColor(1, 1, 1, .9),
	showClassificationIndicator = true,
	showLevel = false,
	showPvPClassificationIndicator = true,
	smoothHealthUpdates = false,
	softTargetBorderColor = CreateColor(1, 1, 1, .4),
	tankBorderColor = CreateColor(1, 1, 0, .6),
	updateNameUsesGetUnitName = true,
	useClassColors = true,
	usePlayerForAggroHighlightThreat = true,
}]==],
["NamePlateFriendlyFrameOptions"] = [==[{
	colorHealthBySelection = true,
	colorHealthWithExtendedColors = true,
	colorNameBySelection = true,
	colorNameWithExtendedColors = true,
	considerSelectionInCombatAsHostile = true,
	defaultBorderColor = CreateColor(0, 0, 0, .8),
	displayAggroHighlight = false,
	displayHealPrediction = true,
	displayName = true,
	displayNameByPlayerNameRules = true,
	displayNameWhenSelected = true,
	displaySelectionHighlight = false,
	displaySelectionHighlightOnMouseover = true,
	fadeOutOfRange = false,
	greyOutWhenTapDenied = false,
	nameMouseoverColor = nil, -- nil = no highlight.
	selectedBorderColor = CreateColor(1, 1, 1, .35),
	showClassificationIndicator = false,
	showLevel = false,
	showPvPClassificationIndicator = true,
	smoothHealthUpdates = false,
	softTargetBorderColor = CreateColor(.9, 1, .9, .25),
	tankBorderColor = CreateColor(1, 1, 0, .6),
	updateNameUsesGetUnitName = true,
	useClassColors = true,
	usePlayerForAggroHighlightThreat = false,
}]==],
["NamePlatePreviewMixin"] = [==[{ }]==],
["NamePlateScriptBaseMixin"] = [==[{}]==],
["NamePlateSetupOptions"] = [==[{
	castBarBorderHeight = 16,
	castBarBorderWidth = 128,
	castBarFontHeight = 12,
	castBarHeight = 16,
	castBarShieldHeight = 12,
	castBarShieldWidth = 10,
	castBarToHealthBarSpacing = 2,
	castIconHeight = 12,
	castIconWidth = 12,
	classificationScale = 1.0,
	healthBarBorderHeight = 16,
	healthBarBorderWidth = 128,
	healthBarFontHeight = 16,
	healthBarHeight = 20,
	healthBarToNameAboveSpacing = 2,
	healthTextInsideBarWhenNameAboveHealthBar = false,
	hideIconWhenNotInterruptible = true,
	horizontalScale = 1.0,
	insetWidth = 12,
	nameJustificationWhenAboveHealthBar = "LEFT",
	levelFontHeight = 10,
	levelIconHeight = 15,
	levelIconWidth = 15,
	showLevel = false,
	spellNameInsideCastBar = false,
	unitNameAnchorStyle = NamePlateConstants.NAME_ANCHOR_STYLES.InsideHealthBar,
	useOutlinedFontWhenAboveHealthBar = false,
	useClassicCastBar = false,
	useClassicHealthBar = false,
	verticalScale = 1.0,
}]==],
["NamePlateUnitFrameMixin"] = [==[{}]==],
["NamePlatesTutorialMixin"] = [==[{}]==],
["NameUtil"] = [==[{}]==],
["NameplateLevelFrameMixin"] = [==[{}]==],
["NameplatesOverrides"] = [==[{}]==],
["NarratableTooltipMixin"] = [==[{}]==],
["NarrationEditBoxMixin"] = [==[{}]==],
["NarrationForwardDescriptionToParentMixin"] = [==[{}]==],
["NarrationForwardNameToParentMixin"] = [==[{}]==],
["NarrationForwardToParentMixin"] = [==[{}]==],
["NarrationHTMLMixin"] = [==[{}]==],
["NarrationManagerMixin"] = [==[{}]==],
["NarrationSearchBoxMixin"] = [==[{}]==],
["NarrationSkipTooltipsMixin"] = [==[{}]==],
["NarrationSliderMixin"] = [==[{}]==],
["NarrationSourceMouseMixin"] = [==[{}]==],
["NarrationStaticDescriptionMixin"] = [==[{}]==],
["NarrationStaticNameMixin"] = [==[{}]==],
["NarrationUtil"] = [==[{}]==],
["NewDefinitionsCheckerMixin"] = [==[{}]==],
["NewFeatureLabelMixin"] = [==[{}]==],
["NewSettings"] = [==[{}]==],
["NewSettingsPredicates"] = [==[{}]==],
["NewSettingsSeen"] = [==[{}]==],
["NineSliceCheckButtonMixin"] = [==[{}]==],
["NineSliceLayouts"] = [==[{
	SimplePanelTemplate =
	{
		mirrorLayout = true,
		TopLeftCorner =	{ atlas = "UI-Frame-SimpleMetal-CornerTopLeft", x = -5, y = 0, },
		TopRightCorner = { atlas = "UI-Frame-SimpleMetal-CornerTopLeft", x = 2, y = 0, },
		BottomLeftCorner = { atlas = "UI-Frame-SimpleMetal-CornerTopLeft", x = -5, y = -3, },
		BottomRightCorner =	{ atlas = "UI-Frame-SimpleMetal-CornerTopLeft", x = 2, y = -3, },
		TopEdge = { atlas = "_UI-Frame-SimpleMetal-EdgeTop", },
		BottomEdge = { atlas = "_UI-Frame-SimpleMetal-EdgeTop", },
		LeftEdge = { atlas = "!UI-Frame-SimpleMetal-EdgeLeft", },
		RightEdge = { atlas = "!UI-Frame-SimpleMetal-EdgeLeft", },
	},

	PortraitFrameTemplate =
	{
		disableSharpening = true,
		TopLeftCorner =	{ layer = "OVERLAY", atlas = "UI-Frame-PortraitMetal-CornerTopLeft", x = -13, y = 16, },
		TopRightCorner =	{ layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerTopRight", x = 4, y = 16, },
		BottomLeftCorner =	{ layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerBottomLeft", x = -13, y = -3, },
		BottomRightCorner =	{ layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerBottomRight", x = 4, y = -3, },
		TopEdge = { layer="OVERLAY", atlas = "_UI-Frame-Metal-EdgeTop", x = 0, y = 0, x1 = 0, y1 = 0, },
		BottomEdge = { layer = "OVERLAY", atlas = "_UI-Frame-Metal-EdgeBottom", x = 0, y = 0, x1 = 0, y1 = 0, },
		LeftEdge = { layer = "OVERLAY", atlas = "!UI-Frame-Metal-EdgeLeft", x = 0, y = 0, x1 = 0, y1 = 0 },
		RightEdge = { layer = "OVERLAY", atlas = "!UI-Frame-Metal-EdgeRight", x = 0, y = 0, x1 = 0, y1 = 0, },
	},

	PortraitFrameTemplateMinimizable =
	{
		disableSharpening = true,
		TopLeftCorner =	{ layer = "OVERLAY", atlas = "UI-Frame-PortraitMetal-CornerTopLeft", x = -13, y = 16, },
		TopRightCorner =	{ layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerTopRightDouble", x = 4, y = 16, },
		BottomLeftCorner =	{ layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerBottomLeft", x = -13, y = -3, },
		BottomRightCorner =	{ layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerBottomRight", x = 4, y = -3, },
		TopEdge = { layer="OVERLAY", atlas = "_UI-Frame-Metal-EdgeTop", x = 0, y = 0, x1 = 0, y1 = 0, },
		BottomEdge = { layer = "OVERLAY", atlas = "_UI-Frame-Metal-EdgeBottom", x = 0, y = 0, x1 = 0, y1 = 0, },
		LeftEdge = { layer = "OVERLAY", atlas = "!UI-Frame-Metal-EdgeLeft", x = 0, y = 0, x1 = 0, y1 = 0 },
		RightEdge = { layer = "OVERLAY", atlas = "!UI-Frame-Metal-EdgeRight", x = 0, y = 0, x1 = 0, y1 = 0, },
	},

	ButtonFrameTemplateNoPortrait =
	{
		disableSharpening = true,
		TopLeftCorner =	{ layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerTopLeft", x = -8, y = 16, },
		TopRightCorner =	{ layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerTopRight", x = 4, y = 16, },
		BottomLeftCorner =	{ layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerBottomLeft", x = -8, y = -3, },
		BottomRightCorner =	{ layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerBottomRight", x = 4, y = -3, },
		TopEdge = { layer = "OVERLAY", atlas = "_UI-Frame-Metal-EdgeTop", },
		BottomEdge = { layer = "OVERLAY", atlas = "_UI-Frame-Metal-EdgeBottom", },
		LeftEdge = { layer = "OVERLAY", atlas = "!UI-Frame-Metal-EdgeLeft", },
		RightEdge = { layer = "OVERLAY", atlas = "!UI-Frame-Metal-EdgeRight", },
	},

	ButtonFrameTemplateNoPortraitMinimizable =
	{
		TopLeftCorner =	{ layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerTopLeft", x = -12, y = 16, },
		TopRightCorner =	{ layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerTopRightDouble", x = 4, y = 16, },
		BottomLeftCorner =	{ layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerBottomLeft", x = -12, y = -3, },
		BottomRightCorner =	{ layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerBottomRight", x = 4, y = -3, },
		TopEdge = { layer = "OVERLAY", atlas = "_UI-Frame-Metal-EdgeTop", },
		BottomEdge = { layer = "OVERLAY", atlas = "_UI-Frame-Metal-EdgeBottom", },
		LeftEdge = { layer = "OVERLAY", atlas = "!UI-Frame-Metal-EdgeLeft", },
		RightEdge = { layer = "OVERLAY", atlas = "!UI-Frame-Metal-EdgeRight", },
	},

	ButtonFrameTemplateNoPortraitLessPadding =
	{
		disableSharpening = true,
		TopLeftCorner =	{ layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerTopLeft", x = -8, y = 16, },
		TopRightCorner =	{ layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerTopRight", x = 0, y = 16, },
		BottomLeftCorner =	{ layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerBottomLeft", x = -8, y = 0, },
		BottomRightCorner =	{ layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerBottomRight", x = 0, y = 0, },
		TopEdge = { layer = "OVERLAY", atlas = "_UI-Frame-Metal-EdgeTop", },
		BottomEdge = { layer = "OVERLAY", atlas = "_UI-Frame-Metal-EdgeBottom", },
		LeftEdge = { layer = "OVERLAY", atlas = "!UI-Frame-Metal-EdgeLeft", },
		RightEdge = { layer = "OVERLAY", atlas = "!UI-Frame-Metal-EdgeRight", },
	},

	InsetFrameTemplate =
	{
		TopLeftCorner = { layer = "BORDER", subLevel = -5, atlas = "UI-Frame-InnerTopLeft", },
		TopRightCorner = { layer = "BORDER", subLevel = -5, atlas = "UI-Frame-InnerTopRight", },
		BottomLeftCorner = { layer = "BORDER", subLevel = -5, atlas = "UI-Frame-InnerBotLeftCorner", x = 0, y = -1, },
		BottomRightCorner = { layer = "BORDER", subLevel = -5, atlas = "UI-Frame-InnerBotRight", x = 0, y = -1, },
		TopEdge = { layer = "BORDER", subLevel = -5, atlas = "_UI-Frame-InnerTopTile", },
		BottomEdge = { layer = "BORDER", subLevel = -5, atlas = "_UI-Frame-InnerBotTile", },
		LeftEdge = { layer = "BORDER", subLevel = -5, atlas = "!UI-Frame-InnerLeftTile", },
		RightEdge = { layer = "BORDER", subLevel = -5, atlas = "!UI-Frame-InnerRightTile", },
	},

	BFAMissionHorde =
	{
		mirrorLayout = true,
		TopLeftCorner =	{ atlas = "HordeFrame-Corner-TopLeft", x = -6, y = 6, },
		TopRightCorner =	{ atlas = "HordeFrame-Corner-TopLeft", x = 6, y = 6, },
		BottomLeftCorner =	{ atlas = "HordeFrame-Corner-TopLeft", x = -6, y = -6, },
		BottomRightCorner =	{ atlas = "HordeFrame-Corner-TopLeft", x = 6, y = -6, },
		TopEdge = { atlas = "_HordeFrameTile-Top", },
		BottomEdge = { atlas = "_HordeFrameTile-Top", },
		LeftEdge = { atlas = "!HordeFrameTile-Left", },
		RightEdge = { atlas = "!HordeFrameTile-Left", },
	},

	BFAMissionAlliance =
	{
		mirrorLayout = true,
		TopLeftCorner =	{ atlas = "AllianceFrameCorner-TopLeft", x = -6, y = 6, },
		TopRightCorner =	{ atlas = "AllianceFrameCorner-TopLeft", x = 6, y = 6, },
		BottomLeftCorner =	{ atlas = "AllianceFrameCorner-TopLeft", x = -6, y = -6, },
		BottomRightCorner =	{ atlas = "AllianceFrameCorner-TopLeft", x = 6, y = -6, },
		TopEdge = { atlas = "_AllianceFrameTile-Top", },
		BottomEdge = { atlas = "_AllianceFrameTile-Top", },
		LeftEdge = { atlas = "!AllianceFrameTile-Left", },
		RightEdge = { atlas = "!AllianceFrameTile-Left", },
	},

	CovenantMissionFrame =
	{
		mirrorLayout = true,
		TopLeftCorner =	{ atlas = "Oribos-NineSlice-CornerTopLeft", x = -6, y = 6, },
		TopRightCorner =	{ atlas = "Oribos-NineSlice-CornerTopLeft", x = 6, y = 6, },
		BottomLeftCorner =	{ atlas = "Oribos-NineSlice-CornerTopLeft", x = -6, y = -6, },
		BottomRightCorner =	{ atlas = "Oribos-NineSlice-CornerTopLeft", x = 6, y = -6, },
		TopEdge = { atlas = "_Oribos-NineSlice-EdgeTop", },
		BottomEdge = { atlas = "_Oribos-NineSlice-EdgeTop", },
		LeftEdge = { atlas = "!Oribos-NineSlice-EdgeLeft", },
		RightEdge = { atlas = "!Oribos-NineSlice-EdgeLeft", },
	},

	DragonflightMissionFrame =
	{
		mirrorLayout = false,
		TopLeftCorner =		{ atlas = "Dragonflight-NineSlice-CornerTopLeft", x = -6, y = 6, },
		TopRightCorner =	{ atlas = "Dragonflight-NineSlice-CornerTopRight", x = 6, y = 6, },
		BottomLeftCorner =	{ atlas = "Dragonflight-NineSlice-CornerBottomLeft", x = -6, y = -6, },
		BottomRightCorner =	{ atlas = "Dragonflight-NineSlice-CornerBottomRight", x = 6, y = -6, },
		TopEdge = { atlas = "_dragonflight-nineslice-edgetop", },
		BottomEdge = { atlas = "_dragonflight-nineslice-edgebottom", },
		LeftEdge = { atlas = "!Dragonflight-NineSlice-EdgeLeft", },
		RightEdge = { atlas = "!Dragonflight-NineSlice-EdgeRight", },
	},

	GenericMetal =
	{
		TopLeftCorner =	{ atlas = "UI-Frame-GenericMetal-Corner", x = -6, y = 6, mirrorLayout = true, },
		TopRightCorner =	{ atlas = "UI-Frame-GenericMetal-Corner", x = 6, y = 6, mirrorLayout = true, },
		BottomLeftCorner =	{ atlas = "UI-Frame-GenericMetal-Corner", x = -6, y = -6, mirrorLayout = true, },
		BottomRightCorner =	{ atlas = "UI-Frame-GenericMetal-Corner", x = 6, y = -6, mirrorLayout = true, },
		TopEdge = { atlas = "_UI-Frame-GenericMetal-EdgeTop", },
		BottomEdge = { atlas = "_UI-Frame-GenericMetal-EdgeBottom", },
		LeftEdge = { atlas = "!UI-Frame-GenericMetal-EdgeLeft", },
		RightEdge = { atlas = "!UI-Frame-GenericMetal-EdgeRight", },
	},

	Dialog =
	{
		TopLeftCorner =	{ atlas = "UI-Frame-DiamondMetal-CornerTopLeft", },
		TopRightCorner =	{ atlas = "UI-Frame-DiamondMetal-CornerTopRight", },
		BottomLeftCorner =	{ atlas = "UI-Frame-DiamondMetal-CornerBottomLeft", },
		BottomRightCorner =	{ atlas = "UI-Frame-DiamondMetal-CornerBottomRight", },
		TopEdge = { atlas = "_UI-Frame-DiamondMetal-EdgeTop", },
		BottomEdge = { atlas = "_UI-Frame-DiamondMetal-EdgeBottom", },
		LeftEdge = { atlas = "!UI-Frame-DiamondMetal-EdgeLeft", },
		RightEdge = { atlas = "!UI-Frame-DiamondMetal-EdgeRight", },
	},

	WoodenNeutralFrameTemplate =
	{
		mirrorLayout = true,
		TopLeftCorner =	{ atlas = "Neutral-NineSlice-Corner", x = -6, y = 6, },
		TopRightCorner =	{ atlas = "Neutral-NineSlice-Corner", x = 6, y = 6, },
		BottomLeftCorner =	{ atlas = "Neutral-NineSlice-Corner", x = -6, y = -6, },
		BottomRightCorner =	{ atlas = "Neutral-NineSlice-Corner", x = 6, y = -6, },
		TopEdge = { atlas = "_Neutral-NineSlice-EdgeTop", },
		BottomEdge = { atlas = "_Neutral-NineSlice-EdgeBottom", mirrorLayout = false, },
		LeftEdge = { atlas = "!Neutral-NineSlice-EdgeLeft", },
		RightEdge = { atlas = "!Neutral-NineSlice-EdgeRight", mirrorLayout = false, },
	},

	Runeforge =
	{
		TopLeftCorner =	{ atlas = "UI-Frame-DiamondMetal-CornerTopLeft", },
		TopRightCorner =	{ atlas = "UI-Frame-DiamondMetal-CornerTopRight", },
		BottomLeftCorner =	{ atlas = "UI-Frame-DiamondMetal-CornerBottomLeft", },
		BottomRightCorner =	{ atlas = "UI-Frame-DiamondMetal-CornerBottomRight", },
		TopEdge = { atlas = "_UI-Frame-DiamondMetal-EdgeTop", },
		BottomEdge = { atlas = "_UI-Frame-DiamondMetal-EdgeBottom", },
		LeftEdge = { atlas = "!UI-Frame-DiamondMetal-EdgeLeft", },
		RightEdge = { atlas = "!UI-Frame-DiamondMetal-EdgeRight", },
	},

	AdventuresMissionComplete =
	{
		TopLeftCorner =	{ atlas = "AdventuresFrame-Corner-Small-TopLeft", mirrorLayout = true, },
		TopRightCorner =	{ atlas = "AdventuresFrame-Corner-Small-TopLeft", mirrorLayout = true, },
		BottomLeftCorner =	{ atlas = "AdventuresFrame-Corner-Small-TopLeft", mirrorLayout = true, },
		BottomRightCorner =	{ atlas = "AdventuresFrame-Corner-Small-TopLeft", mirrorLayout = true, },
		TopEdge = { layer = "BACKGROUND", atlas = "_AdventuresFrame-Small-Top", x = -10, y = 3, x1 = 10, y1 = 3, },
		BottomEdge = { layer = "BACKGROUND", atlas = "_AdventuresFrame-Small-Top", x = -10, y = -3, x1 = 10, y1 = -3, mirrorLayout = true, },
		LeftEdge = { layer = "BACKGROUND", atlas = "!AdventuresFrame-Right", x = -3, y = 10, x1 = -3, y1 = -10,},
		RightEdge = { layer = "BACKGROUND", atlas = "!AdventuresFrame-Left", x = 3, y = 10, x1 = 3, y1 = -10,},
	},

	CharacterCreateDropdown =
	{
		TopLeftCorner =	{ atlas = "CharacterCreateDropdown-NineSlice-CornerTopLeft", x=-30, y=20 },
		TopRightCorner =	{ atlas = "CharacterCreateDropdown-NineSlice-CornerTopRight", x=30, y=20 },
		BottomLeftCorner =	{ atlas = "CharacterCreateDropdown-NineSlice-CornerBottomLeft", x=-30, y=-20 },
		BottomRightCorner =	{ atlas = "CharacterCreateDropdown-NineSlice-CornerBottomRight", x=30, y=-20 },
		TopEdge = { atlas = "_CharacterCreateDropdown-NineSlice-EdgeTop", },
		BottomEdge = { atlas = "_CharacterCreateDropdown-NineSlice-EdgeBottom", },
		LeftEdge = { atlas = "!CharacterCreateDropdown-NineSlice-EdgeLeft", },
		RightEdge = { atlas = "!CharacterCreateDropdown-NineSlice-EdgeRight", },
		Center = { atlas = "CharacterCreateDropdown-NineSlice-Center", },
	},

	ChatBubble =
	{
		TopLeftCorner =	{ atlas = "ChatBubble-NineSlice-CornerTopLeft", },
		TopRightCorner =	{ atlas = "ChatBubble-NineSlice-CornerTopRight", },
		BottomLeftCorner =	{ atlas = "ChatBubble-NineSlice-CornerBottomLeft", },
		BottomRightCorner =	{ atlas = "ChatBubble-NineSlice-CornerBottomRight", },
		TopEdge = { atlas = "_ChatBubble-NineSlice-EdgeTop", },
		BottomEdge = { atlas = "_ChatBubble-NineSlice-EdgeBottom", },
		LeftEdge = { atlas = "!ChatBubble-NineSlice-EdgeLeft", },
		RightEdge = { atlas = "!ChatBubble-NineSlice-EdgeRight", },
		Center = { atlas = "ChatBubble-NineSlice-Center", },
	},

	SelectionFrameTemplate =
	{
		TopLeftCorner =	{ atlas = "macropopup-topleft", },
		TopRightCorner =	{ atlas = "macropopup-topright", },
		BottomLeftCorner =	{ atlas = "macropopup-bottomleft", },
		BottomRightCorner =	{ atlas = "macropopup-bottomright", },
		TopEdge = { atlas = "_macropopup-top", },
		BottomEdge = { atlas = "_macropopup-bottom", },
		LeftEdge = { atlas = "!macropopup-left", },
		RightEdge = { atlas = "!macropopup-right", },
	},

	GMChatRequest =
	{
		["TopRightCorner"] = { atlas = "GMChat-NineSlice-CornerTopRight" },
		["TopLeftCorner"] = { atlas = "GMChat-NineSlice-CornerTopLeft" },
		["BottomLeftCorner"] = { atlas = "GMChat-NineSlice-CornerBottomLeft" },
		["BottomRightCorner"] = { atlas = "GMChat-NineSlice-CornerBottomRight" },
		["TopEdge"] = { atlas = "_GMChat-NineSlice-EdgeTop" },
		["BottomEdge"] = { atlas = "_GMChat-NineSlice-EdgeBottom" },
		["LeftEdge"] = { atlas = "!GMChat-NineSlice-EdgeLeft" },
		["RightEdge"] = { atlas = "!GMChat-NineSlice-EdgeRight" },
		["Center"] = { layer = "BACKGROUND", atlas = "Tooltip-NineSlice-Center", x = -4, y = 4, x1 = 4, y1 = -4 },
	};

	TooltipDefaultLayout =
	{
		["TopRightCorner"] = { atlas = "Tooltip-NineSlice-CornerTopRight" },
		["TopLeftCorner"] = { atlas = "Tooltip-NineSlice-CornerTopLeft" },
		["BottomLeftCorner"] = { atlas = "Tooltip-NineSlice-CornerBottomLeft" },
		["BottomRightCorner"] = { atlas = "Tooltip-NineSlice-CornerBottomRight" },
		["TopEdge"] = { atlas = "_Tooltip-NineSlice-EdgeTop" },
		["BottomEdge"] = { atlas = "_Tooltip-NineSlice-EdgeBottom" },
		["LeftEdge"] = { atlas = "!Tooltip-NineSlice-EdgeLeft" },
		["RightEdge"] = { atlas = "!Tooltip-NineSlice-EdgeRight" },
		["Center"] = { layer = "BACKGROUND", atlas = "Tooltip-NineSlice-Center", x = -4, y = 4, x1 = 4, y1 = -4 },
	};

	TooltipDefaultDarkLayout =
	{
		["TopRightCorner"] = { atlas = "Tooltip-NineSlice-CornerTopRight" },
		["TopLeftCorner"] = { atlas = "Tooltip-NineSlice-CornerTopLeft" },
		["BottomLeftCorner"] = { atlas = "Tooltip-NineSlice-CornerBottomLeft" },
		["BottomRightCorner"] = { atlas = "Tooltip-NineSlice-CornerBottomRight" },
		["TopEdge"] = { atlas = "_Tooltip-NineSlice-EdgeTop" },
		["BottomEdge"] = { atlas = "_Tooltip-NineSlice-EdgeBottom" },
		["LeftEdge"] = { atlas = "!Tooltip-NineSlice-EdgeLeft" },
		["RightEdge"] = { atlas = "!Tooltip-NineSlice-EdgeRight" },
		["Center"] = { layer = "BACKGROUND", atlas = "Tooltip-Azerite-NineSlice-Center", x = -4, y = 4, x1 = 4, y1 = -4 },
	};

	TooltipAzeriteLayout =
	{
		["TopRightCorner"] = { atlas = "Tooltip-Azerite-NineSlice-CornerTopRight" },
		["TopLeftCorner"] = { atlas = "Tooltip-Azerite-NineSlice-CornerTopLeft" },
		["BottomLeftCorner"] = { atlas = "Tooltip-Azerite-NineSlice-CornerBottomLeft" },
		["BottomRightCorner"] = { atlas = "Tooltip-Azerite-NineSlice-CornerBottomRight" },
		["TopEdge"] = { atlas = "_Tooltip-Azerite-NineSlice-EdgeTop" },
		["BottomEdge"] = { atlas = "_Tooltip-Azerite-NineSlice-EdgeBottom" },
		["LeftEdge"] = { atlas = "!Tooltip-Azerite-NineSlice-EdgeLeft" },
		["RightEdge"] = { atlas = "!Tooltip-Azerite-NineSlice-EdgeRight" },
		["Center"] = { layer = "BACKGROUND", atlas = "Tooltip-Azerite-NineSlice-Center", x = -18, y = 18, x1 = 18, y1 = -18, },
	};

	TooltipCorruptedLayout =
	{
		["TopRightCorner"] = { atlas = "Tooltip-Corrupted-NineSlice-CornerTopRight" },
		["TopLeftCorner"] = { atlas = "Tooltip-Corrupted-NineSlice-CornerTopLeft" },
		["BottomLeftCorner"] = { atlas = "Tooltip-Corrupted-NineSlice-CornerBottomLeft" },
		["BottomRightCorner"] = { atlas = "Tooltip-Corrupted-NineSlice-CornerBottomRight" },
		["TopEdge"] = { atlas = "_Tooltip-Corrupted-NineSlice-EdgeTop" },
		["BottomEdge"] = { atlas = "_Tooltip-Corrupted-NineSlice-EdgeBottom" },
		["LeftEdge"] = { atlas = "!Tooltip-Corrupted-NineSlice-EdgeLeft" },
		["RightEdge"] = { atlas = "!Tooltip-Corrupted-NineSlice-EdgeRight" },
		["Center"] = { layer = "BACKGROUND", atlas = "Tooltip-Corrupted-NineSlice-Center", x = -18, y = 18, x1 = 18, y1 = -18, },
	};

	TooltipMawLayout =
	{
		["TopRightCorner"] = { atlas = "Tooltip-Maw-NineSlice-CornerTopRight" },
		["TopLeftCorner"] = { atlas = "Tooltip-Maw-NineSlice-CornerTopLeft" },
		["BottomLeftCorner"] = { atlas = "Tooltip-Maw-NineSlice-CornerBottomLeft" },
		["BottomRightCorner"] = { atlas = "Tooltip-Maw-NineSlice-CornerBottomRight" },
		["TopEdge"] = { atlas = "_Tooltip-Maw-NineSlice-EdgeTop" },
		["BottomEdge"] = { atlas = "_Tooltip-Maw-NineSlice-EdgeBottom" },
		["LeftEdge"] = { atlas = "!Tooltip-Maw-NineSlice-EdgeLeft" },
		["RightEdge"] = { atlas = "!Tooltip-Maw-NineSlice-EdgeRight" },
		["Center"] = { layer = "BACKGROUND", atlas = "Tooltip-Maw-NineSlice-Center", x = -24, y = 24, x1 = 24, y1 = -24, },
	};

	TooltipGluesLayout =
	{
		["TopRightCorner"] = { atlas = "Tooltip-Glues-NineSlice-CornerTopRight" },
		["TopLeftCorner"] = { atlas = "Tooltip-Glues-NineSlice-CornerTopLeft" },
		["BottomLeftCorner"] = { atlas = "Tooltip-Glues-NineSlice-CornerBottomLeft" },
		["BottomRightCorner"] = { atlas = "Tooltip-Glues-NineSlice-CornerBottomRight" },
		["TopEdge"] = { atlas = "_Tooltip-Glues-NineSlice-EdgeTop" },
		["BottomEdge"] = { atlas = "_Tooltip-Glues-NineSlice-EdgeBottom" },
		["LeftEdge"] = { atlas = "!Tooltip-Glues-NineSlice-EdgeLeft" },
		["RightEdge"] = { atlas = "!Tooltip-Glues-NineSlice-EdgeRight" },
		["Center"] = { layer = "BACKGROUND", atlas = "Tooltip-Glues-NineSlice-Center", x = -8, y = 10, x1 = 8, y1 = -7, },
	};

	DarkmoonBasicSmallContainerLayout =
	{
		["TopRightCorner"] = { atlas = "DarkmoonBasicSmallContainer-NineSlice-CornerTopRight" },
		["TopLeftCorner"] = { atlas = "DarkmoonBasicSmallContainer-NineSlice-CornerTopLeft" },
		["BottomLeftCorner"] = { atlas = "DarkmoonBasicSmallContainer-NineSlice-CornerBottomLeft" },
		["BottomRightCorner"] = { atlas = "DarkmoonBasicSmallContainer-NineSlice-CornerBottomRight" },
		["TopEdge"] = { atlas = "_DarkmoonBasicSmallContainer-NineSlice-EdgeTop" },
		["BottomEdge"] = { atlas = "_DarkmoonBasicSmallContainer-NineSlice-EdgeBottom" },
		["LeftEdge"] = { atlas = "!DarkmoonBasicSmallContainer-NineSlice-EdgeLeft" },
		["RightEdge"] = { atlas = "!DarkmoonBasicSmallContainer-NineSlice-EdgeRight" },
		["Center"] = { layer = "BACKGROUND", atlas = "DarkmoonBasicSmallContainer-NineSlice-Center", x = -56, y = 59, x1 = 56, y1 = -59, },
	};

	TooltipMixedLayout =
	{
		["TopRightCorner"] = { atlas = "Tooltip-Glues-NineSlice-CornerTopRight" },
		["TopLeftCorner"] = { atlas = "Tooltip-Glues-NineSlice-CornerTopLeft" },
		["BottomLeftCorner"] = { atlas = "Tooltip-Glues-NineSlice-CornerBottomLeft" },
		["BottomRightCorner"] = { atlas = "Tooltip-Glues-NineSlice-CornerBottomRight" },
		["TopEdge"] = { atlas = "_Tooltip-Glues-NineSlice-EdgeTop" },
		["BottomEdge"] = { atlas = "_Tooltip-Glues-NineSlice-EdgeBottom" },
		["LeftEdge"] = { atlas = "!Tooltip-Glues-NineSlice-EdgeLeft" },
		["RightEdge"] = { atlas = "!Tooltip-Glues-NineSlice-EdgeRight" },
		["Center"] = { layer = "BACKGROUND", atlas = "Tooltip-NineSlice-Center", x = -8, y = 10, x1 = 8, y1 = -7, },
	};

	HeldBagLayout =
	{
		disableSharpening = true,
		TopLeftCorner =	{ layer = "OVERLAY", atlas = "ui-frame-portraitmetal-cornertopleftsmall", x = -13, y = 16, },
		TopRightCorner =	{ layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerTopRight", x = 4, y = 16, },
		BottomLeftCorner =	{ layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerBottomLeft", x = -13, y = -3, },
		BottomRightCorner =	{ layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerBottomRight", x = 4, y = -3, },
		TopEdge = { layer="OVERLAY", atlas = "_UI-Frame-Metal-EdgeTop", x = 0, y = 0, x1 = 0, y1 = 0, },
		BottomEdge = { layer = "OVERLAY", atlas = "_UI-Frame-Metal-EdgeBottom", x = 0, y = 0, x1 = 0, y1 = 0, },
		LeftEdge = { layer = "OVERLAY", atlas = "!UI-Frame-Metal-EdgeLeft", x = 0, y = 0, x1 = 0, y1 = 0 },
		RightEdge = { layer = "OVERLAY", atlas = "!UI-Frame-Metal-EdgeRight", x = 0, y = 0, x1 = 0, y1 = 0, },
	};

	IdenticalCornersLayoutNoCenter =
	{
		["TopRightCorner"] = { atlas = "%s-NineSlice-Corner", mirrorLayout = true, },
		["TopLeftCorner"] = { atlas = "%s-NineSlice-Corner", mirrorLayout = true,},
		["BottomLeftCorner"] = { atlas = "%s-NineSlice-Corner", mirrorLayout = true, },
		["BottomRightCorner"] = { atlas = "%s-NineSlice-Corner",  mirrorLayout = true,},
		["TopEdge"] = { atlas = "_%s-NineSlice-EdgeTop" },
		["BottomEdge"] = { atlas = "_%s-NineSlice-EdgeBottom" },
		["LeftEdge"] = { atlas = "!%s-NineSlice-EdgeLeft" },
		["RightEdge"] = { atlas = "!%s-NineSlice-EdgeRight" },
	};

	IdenticalCornersLayout =
	{
		["TopRightCorner"] = { atlas = "%s-NineSlice-Corner", mirrorLayout = true, },
		["TopLeftCorner"] = { atlas = "%s-NineSlice-Corner", mirrorLayout = true,},
		["BottomLeftCorner"] = { atlas = "%s-NineSlice-Corner", mirrorLayout = true, },
		["BottomRightCorner"] = { atlas = "%s-NineSlice-Corner",  mirrorLayout = true,},
		["TopEdge"] = { atlas = "_%s-NineSlice-EdgeTop" },
		["BottomEdge"] = { atlas = "_%s-NineSlice-EdgeBottom" },
		["LeftEdge"] = { atlas = "!%s-NineSlice-EdgeLeft" },
		["RightEdge"] = { atlas = "!%s-NineSlice-EdgeRight" },
		["Center"] = { atlas = "%s-NineSlice-Center" },
	};

	UniqueCornersLayout =
	{
		["TopRightCorner"] = { atlas = "%s-NineSlice-CornerTopRight" },
		["TopLeftCorner"] = { atlas = "%s-NineSlice-CornerTopLeft" },
		["BottomLeftCorner"] = { atlas = "%s-NineSlice-CornerBottomLeft" },
		["BottomRightCorner"] = { atlas = "%s-NineSlice-CornerBottomRight" },
		["TopEdge"] = { atlas = "_%s-NineSlice-EdgeTop" },
		["BottomEdge"] = { atlas = "_%s-NineSlice-EdgeBottom" },
		["LeftEdge"] = { atlas = "!%s-NineSlice-EdgeLeft" },
		["RightEdge"] = { atlas = "!%s-NineSlice-EdgeRight" },
		["Center"] = { atlas = "%s-NineSlice-Center" },
	};

	PerksProgramProductsPanelTemplate =
	{
		TopLeftCorner =	{ atlas = "Perks-List-NineSlice-CornerTopLeft", x=-31, y=31},
		TopRightCorner = { atlas = "Perks-List-NineSlice-CornerTopLeft", mirrorLayout = true, x=31, y=31 },
		BottomLeftCorner = { atlas = "Perks-List-NineSlice-CornerTopLeft", mirrorLayout = true, x=-31, y=-31 },
		BottomRightCorner =	{ atlas = "Perks-List-NineSlice-CornerTopLeft", mirrorLayout = true, x=31, y=-31 },
		TopEdge = { atlas = "_Perks-List-NineSlice-EdgeTop" },
		BottomEdge = { atlas = "_Perks-List-NineSlice-EdgeTop", mirrorLayout = true},
		LeftEdge = { atlas = "!Perks-List-NineSlice-EdgeLeft" },
		RightEdge = { atlas = "!Perks-List-NineSlice-EdgeLeft", mirrorLayout = true},
		Center = { atlas = "Perks-List-NineSlice-Center" },
	},

	PerksProgramHoldPanelTemplate =
	{
		TopLeftCorner =	{ atlas = "Perks-Hold-NineSlice-CornerTopLeft" },
		TopRightCorner = { atlas = "Perks-Hold-NineSlice-CornerTopLeft", mirrorLayout = true },
		BottomLeftCorner = { atlas = "Perks-Hold-NineSlice-CornerBottomLeft" },
		BottomRightCorner =	{ atlas = "Perks-Hold-NineSlice-CornerBottomRight"},
		TopEdge = { atlas = "_Perks-Hold-NineSlice-EdgeTop", },
		BottomEdge = { atlas = "_Perks-Hold-NineSlice-EdgeTop", mirrorLayout = true,},
		LeftEdge = { atlas = "!Perks-Hold-NineSlice-EdgeLeft", },
		RightEdge = { atlas = "!Perks-Hold-NineSlice-EdgeLeft", mirrorLayout = true,},
		Center = { atlas = "Perks-Hold-NineSlice-Center", },
	},

	BankTabSettingsMenuLayout =
	{
		TopLeftCorner =	{ atlas = "macropopup-topleft2", },
		TopRightCorner =	{ atlas = "macropopup-topright2", },
		BottomLeftCorner =	{ atlas = "macropopup-bottomleft", },
		BottomRightCorner =	{ atlas = "macropopup-bottomright", },
		TopEdge = { atlas = "_macropopup-top2", },
		BottomEdge = { atlas = "_macropopup-bottom", },
		LeftEdge = { atlas = "!macropopup-left2", },
		RightEdge = { atlas = "!macropopup-right2", },
	},

	ThreeSliceVerticalLayout =
	{
		threeSliceVertical = true,
		["TopEdge"] = { atlas = "%s-ThreeSlice-EdgeTop" },
		["BottomEdge"] = { atlas = "%s-ThreeSlice-EdgeBottom" },
		["Center"] = { atlas = "!%s-ThreeSlice-Center" },
	};

	ThreeSliceHorizontalLayout =
	{
		threeSliceHorizontal = true,
		["LeftEdge"] = { atlas = "%s-ThreeSlice-EdgeLeft" },
		["RightEdge"] = { atlas = "%s-ThreeSlice-EdgeRight" },
		["Center"] = { atlas = "_%s-ThreeSlice-Center" },
	};
}]==],
["NineSliceUtil"] = [==[{}]==],
["NotificationUtil"] = [==[{}]==],
["NumericInputBoxMixin"] = [==[{}]==],
["NumericInputSpinnerMixin"] = [==[{}]==],
["OBJECTIVE_TRACKER_COLOR"] = [==[{
	["Normal"] = { r = 0.8, g = 0.8, b = 0.8 },
	["NormalHighlight"] = { r = HIGHLIGHT_FONT_COLOR.r, g = HIGHLIGHT_FONT_COLOR.g, b = HIGHLIGHT_FONT_COLOR.b },
	["Failed"] = { r = DIM_RED_FONT_COLOR.r, g = DIM_RED_FONT_COLOR.g, b = DIM_RED_FONT_COLOR.b },
	["FailedHighlight"] = { r = RED_FONT_COLOR.r, g = RED_FONT_COLOR.g, b = RED_FONT_COLOR.b },
	["Header"] = { r = OBJECTIVE_TRACKER_BLOCK_HEADER_COLOR.r, g = OBJECTIVE_TRACKER_BLOCK_HEADER_COLOR.g, b = OBJECTIVE_TRACKER_BLOCK_HEADER_COLOR.b },
	["HeaderHighlight"] = { r = NORMAL_FONT_COLOR.r, g = NORMAL_FONT_COLOR.g, b = NORMAL_FONT_COLOR.b },
	["Complete"] = { r = 0.6, g = 0.6, b = 0.6 },
	["TimeLeft"] = { r = DIM_RED_FONT_COLOR.r, g = DIM_RED_FONT_COLOR.g, b = DIM_RED_FONT_COLOR.b },
	["TimeLeftHighlight"] = { r = RED_FONT_COLOR.r, g = RED_FONT_COLOR.g, b = RED_FONT_COLOR.b },
}]==],
["ON_BAR_HIGHLIGHT_MARKS"] = [==[{ }]==],
["OPEN_DROPDOWNMENUS"] = [==[{}]==],
["ObjectiveTrackerBlockHeaderMixin"] = [==[{ }]==],
["ObjectiveTrackerContainerHeaderMixin"] = [==[{}]==],
["ObjectiveTrackerFrameMixin"] = [==[{ }]==],
["ObjectiveTrackerLineMixin"] = [==[{}]==],
["ObjectiveTrackerManager"] = [==[{
	containers = { },
	moduleToContainerMap = { },
	backgroundAlpha = 0,
	canAddModules = true,
}]==],
["ObjectiveTrackerModuleHeaderMixin"] = [==[{}]==],
["ObjectiveTrackerProgressBarMixin"] = [==[{ }]==],
["ObjectiveTrackerRewardsToastMixin"] = [==[{}]==],
["ObjectiveTrackerSlidingMixin"] = [==[{ }]==],
["ObjectiveTrackerTimerBarMixin"] = [==[{ }]==],
["ObjectiveTrackerTopBannerMixin"] = [==[{ }]==],
["ObjectiveTrackerUIWidgetContainerMixin"] = [==[{}]==],
["OpenAllMailMixin"] = [==[{}]==],
["OpenMailDeleteMixin"] = [==[{}]==],
["OpenMailMixin"] = [==[{}]==],
["OpenMailReplyMixin"] = [==[{}]==],
["OpenMailReportSpamMixin"] = [==[{}]==],
["OverlayPlayerCastingBarMixin"] = [==[{}]==],
["OverrideActionBarButtonMixin"] = [==[{}]==],
["OverrideActionBarMixin"] = [==[{}]==],
["OverrideLayoutFrameOnUpdateMixin"] = [==[{}]==],
["PAPERDOLL_SIDEBARS"] = [==[{PAPERDOLL_SIDEBARTAB_STATS, PAPERDOLL_SIDEBARTAB_EQUIPMENTMANAGER, PAPERDOLL_SIDEBARTAB_TITLES, PAPERDOLL_SIDEBARTAB_PET}]==],
["PAPERDOLL_SIDEBARTAB_EQUIPMENTMANAGER"] = [==[{
		name=PAPERDOLL_EQUIPMENTMANAGER;
		icon = "Interface\\PaperDollInfoFrame\\PaperDollSidebarTabs";
		texCoords = {0.01562500, 0.53125000, 0.46875000, 0.60546875};
		disabledTooltip = function()
			local _, failureReason = C_LFGInfo.CanPlayerUseLFD();
			return failureReason;
		end;
		IsActive = function()
			return C_EquipmentSet.GetNumEquipmentSets() > 0 or C_LFGInfo.CanPlayerUseLFD();
		end;
	}]==],
["PAPERDOLL_SIDEBARTAB_PET"] = [==[{
		name = PET;
		atlas = "paw-icon";
		disabledTooltip = ERR_NO_PET;
		IsActive = function() return HasPetUI(); end;
		texCoords = { 0.109375, 0.890625, 0.09375, 0.90625 };
		OnEvent = function(self, event, ...)
			if (event == "UNIT_PORTRAIT_UPDATE") then
				local unit = ...;
				if (unit == "pet") then
					SetPortraitTexture(self.Icon, "pet");
				end
			else
				SetPortraitTexture(self.Icon, "pet");
			end
		end;
		OnLoad = function(self)
			self:RegisterEvent("UNIT_PORTRAIT_UPDATE");
			self:RegisterEvent("PORTRAITS_UPDATED");
			self:RegisterEvent("PLAYER_ENTERING_WORLD");
			self:RegisterEvent("UNIT_PET");

			local tcoords = PAPERDOLL_SIDEBARS[self:GetID()].texCoords;
			self.Icon:SetTexCoord(tcoords[1], tcoords[2], tcoords[3], tcoords[4]);
			self.Icon:SetSize(29, 31);
		end
	}]==],
["PAPERDOLL_SIDEBARTAB_STATS"] = [==[{
		name=PAPERDOLL_SIDEBAR_STATS;
		icon = nil;  -- Uses the character portrait
		texCoords = {0.109375, 0.890625, 0.09375, 0.90625};
		disabledTooltip = nil;
		IsActive = function() return true; end;
	}]==],
["PAPERDOLL_SIDEBARTAB_TITLES"] = [==[{
		name=PAPERDOLL_SIDEBAR_TITLES;
		icon = "Interface\\PaperDollInfoFrame\\PaperDollSidebarTabs";
		texCoords = {0.01562500, 0.53125000, 0.32421875, 0.46093750};
		disabledTooltip = NO_TITLES_TOOLTIP;
		IsActive = function()
			-- You always have the "No Title" title so you need to have more than one to have an option.
			return #GetKnownTitles() > 1;
		end;
	}]==],
["PAPERDOLL_STATCATEGORIES"] = [==[{
	{
		categoryName = STAT_CATEGORY_GENERAL,
		unit = "player",
		stats = {
			{ stat = "HEALTH" },
			{ stat = "POWER" },
			{ stat = "MOVESPEED" },
		},
	},
	{
		categoryName = STAT_CATEGORY_PRIMARY_ATTRIBUTES,
		unit = "player",
		stats = { -- must match UNITSTAT order
			{ stat = "STRENGTH" },
			{ stat = "AGILITY" },
			{ stat = "STAMINA" },
			{ stat = "INTELLECT" },
			{ stat = "SPIRIT" },
		},
	},
	{
		categoryName = STAT_CATEGORY_WEAPONS,
		unit = "player",
		stats = {
			{ stat = "MAINHAND_DAMAGE" },
			{ stat = "OFFHAND_DAMAGE", hideAt = 0 },
			{ stat = "RANGED_DAMAGE", hideAt = 0 },
			{ stat = "ATTACK_AP", hideAt = 0 },
			{ stat = "RANGED_ATTACK_AP", hideAt = 0 },
		},
	},
	{
		categoryName = STAT_CATEGORY_MODIFIERS,
		unit = "player",
		stats = {
			{ stat = "HITCHANCE", hideAt = 0 },
			{ stat = "CRITCHANCE", hideAt = 0 },
			{ stat = "HASTE", hideAt = 0 },
			{ stat = "EXPERTISE", hideAt = 0 },
			{ stat = "ARMORPEN", hideAt = 0 },
			{ stat = "SPELLPOWER", hideAt = 0},
			{ stat = "SPELLHEALING", hideAt = 0 },
			{ stat = "SPELLPENETRATION", hideAt = 0 },
		},
	},
	{
		categoryName = STAT_CATEGORY_DEFENSE,
		unit = "player",
		stats = {
			{ stat = "DEFENSE" },
			{ stat = "DODGE", hideAt = 0  },
			{ stat = "BLOCK", hideAt = 0 , showFunc = C_PaperDollInfo.OffhandHasShield  },
			{ stat = "PARRY", hideAt = 0  },
			{ stat = "ARMOR" },
		},
	},
	{
		categoryName = STAT_CATEGORY_GENERAL,
		unit = "pet",
		stats = {
			{ stat = "HEALTH" },
			{ stat = "POWER", showFunc = IsPlayerWarlock },
			{ stat = "MANAREGEN", hideAt = 0, showFunc = IsPlayerWarlock },
			{ stat = "MOVESPEED" },
		},
	},
	{
		categoryName = STAT_CATEGORY_COMBAT,
		unit = "pet",
		stats = {
			{ stat = "ARMOR" },
			{ stat = "MAINHAND_DAMAGE" },
			{ stat = "ATTACK_AP", hideAt = 0 },
			{ stat = "SPELLPOWER", hideAt = 0},
			{ stat = "HITCHANCE", hideAt = 0 },
			{ stat = "CRITCHANCE", hideAt = 0 },
			{ stat = "HASTE", hideAt = 0 },
			{ stat = "EXPERTISE", hideAt = 0 },
			{ stat = "DODGE", hideAt = 0 },
		},
	},
}]==],
["PAPERDOLL_STATINFO"] = [==[{

	-- General
	["HEALTH"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetHealth(statFrame, unit); end
	},
	["POWER"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetPower(statFrame, unit); end
	},
	["ALTERNATEMANA"] = {
		-- Only appears for Druids when in shapeshift form
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetAlternateMana(statFrame, unit); end
	},
	["ITEMLEVEL"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetItemLevel(statFrame, unit); end
	},
	["MOVESPEED"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetMovementSpeed(statFrame, unit); end
	},

	-- Base stats
	["STRENGTH"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetStat(statFrame, unit, LE_UNIT_STAT_STRENGTH); end
	},
	["AGILITY"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetStat(statFrame, unit, LE_UNIT_STAT_AGILITY); end
	},
	["INTELLECT"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetStat(statFrame, unit, LE_UNIT_STAT_INTELLECT); end
	},
	["STAMINA"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetStat(statFrame, unit, LE_UNIT_STAT_STAMINA); end
	},
	["SPIRIT"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetStat(statFrame, unit, LE_UNIT_STAT_SPIRIT); end
	},


	-- Enhancements
	["CRITCHANCE"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetCritChance(statFrame, unit); end
	},
	["HASTE"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetHaste(statFrame, unit); end
	},
	["MASTERY"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetMastery(statFrame, unit); end
	},
	["VERSATILITY"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetVersatility(statFrame, unit); end
	},
	["LIFESTEAL"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetLifesteal(statFrame, unit); end
	},
	["AVOIDANCE"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetAvoidance(statFrame, unit); end
	},
	["SPEED"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetSpeed(statFrame, unit); end
	},
	["ARMORPEN"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetArmorPenetration(statFrame, unit); end
	},

	-- Attack
	["ATTACK_DAMAGE"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetDamage(statFrame, unit); end
	},
	["ATTACK_AP"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetAttackPower(statFrame, unit); end
	},
	["RANGED_ATTACK_AP"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetRangedAttackPower(statFrame, unit); end
	},
	["ATTACK_ATTACKSPEED"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetAttackSpeed(statFrame, unit); end
	},
	["ENERGY_REGEN"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetEnergyRegen(statFrame, unit); end
	},
	["RUNE_REGEN"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetRuneRegen(statFrame, unit); end
	},
	["FOCUS_REGEN"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetFocusRegen(statFrame, unit); end
	},
	["MAINHAND_DAMAGE"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetMainhandDamage(statFrame, unit); end
	},
	["OFFHAND_DAMAGE"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetOffhandDamage(statFrame, unit); end
	},
	["RANGED_DAMAGE"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetRangedDamage(statFrame, unit); end
	},
	["EXPERTISE"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetExpertise(statFrame, unit, true); end
	},
	["HITCHANCE"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetHitChance(statFrame, unit); end
	},
	["HITCHANCE_MELEE"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetMeleeHitChance(statFrame, unit); end
	},
	["HITCHANCE_RANGED"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetRangedHitChance(statFrame, unit); end
	},
	["HITCHANCE_SPELL"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetSpellHitChance(statFrame, unit); end
	},


	-- Spell
	["SPELLPOWER"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetSpellPower(statFrame, unit); end
	},
	["SPELLHEALING"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetSpellHealing(statFrame, unit); end
	},
	["MANAREGEN"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetManaRegen(statFrame, unit); end
	},
	["SPELLPENETRATION"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetSpellPenetration(statFrame, unit); end
	},

	-- Defense
	["DEFENSE"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetDefense(statFrame, unit); end
	},
	["ARMOR"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetArmor(statFrame, unit); end
	},
	["DODGE"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetDodge(statFrame, unit); end
	},
	["PARRY"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetParry(statFrame, unit); end
	},
	["BLOCK"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetBlock(statFrame, unit); end
	},
	["STAGGER"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetStagger(statFrame, unit); end
	},

	-- Resistances
	["HOLY_RESIST"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetResistance(statFrame, unit, Enum.Damageclass.Holy); end
	},
	["FIRE_RESIST"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetResistance(statFrame, unit, Enum.Damageclass.Fire); end
	},
	["NATURE_RESIST"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetResistance(statFrame, unit, Enum.Damageclass.Nature); end
	},
	["FROST_RESIST"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetResistance(statFrame, unit, Enum.Damageclass.Frost); end
	},
	["SHADOW_RESIST"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetResistance(statFrame, unit, Enum.Damageclass.Shadow); end
	},
	["ARCANE_RESIST"] = {
		updateFunc = function(statFrame, unit) return PaperDollFrame_SetResistance(statFrame, unit, Enum.Damageclass.Arcane); end
	},

	-- Weapon Skills
	["WEAPON_SKILL"] = {
		updateFunc = function(statFrame, unit, id) return PaperDollFrame_SetWeaponSkill(statFrame, unit, id); end
	},
}]==],
["PET_ACTION_HIGHLIGHT_MARKS"] = [==[{}]==],
["PET_BATTLE_PET_TYPE_PASSIVES"] = [==[{
	238,	--Humanoid - Recovery
	245,	--Dragon - Execute
	239,	--Flying - Swiftness
	242,	--Undead - Damned
	236,	--Critter - Elusive
	243,	--Magical - Spellshield
	241,	--Elemental - Weather Immune
	237,	--Beast - Enrage
	240,	--Aquatic - Purity
	244,	--Mechanical - Failsafe
}]==],
["PET_BATTLE_WEATHER_TEXTURES"] = [==[{
	[590] = "Interface\\PetBattles\\Weather-ArcaneStorm",
	[205] = "Interface\\PetBattles\\Weather-Blizzard",
	[171] = "Interface\\PetBattles\\Weather-BurntEarth",
	[257] = "Interface\\PetBattles\\Weather-Darkness",
	[203] = "Interface\\PetBattles\\Weather-StaticField",
	[596] = "Interface\\PetBattles\\Weather-Moonlight",
	[718] = "Interface\\PetBattles\\Weather-Mud",
	[229] = "Interface\\PetBattles\\Weather-Rain",
	[454] = "Interface\\PetBattles\\Weather-Sandstorm",
	[403] = "Interface\\PetBattles\\Weather-Sunlight",
	--[63] = "Interface\\PetBattles\\Weather-Windy",

	[235] = "Interface\\PetBattles\\Weather-Rain",
	[2350] = "Interface\\PetBattles\\Weather-ToxicFumes",
}]==],
["PET_TYPE_SUFFIX"] = [==[{
[1] = "Humanoid",
[2] = "Dragon",
[3] = "Flying",
[4] = "Undead",
[5] = "Critter",
[6] = "Magical",
[7] = "Elemental",
[8] = "Beast",
[9] = "Water",
[10] = "Mechanical",
}]==],
["PLAYER_CHOICE_ATLAS_POSTFIXES"] = [==[{
	[Enum.ItemQuality.Common] = {
		circleBorder = "-border",
		portraitBackgroundGlow1 = "-portrait-qualitygeneric-01",
		portraitBackgroundGlow2 = "-portrait-qualitygeneric-02",
		portraitBackgroundTorghast = "",
		portraitBackgroundCypher = "-Common"
	},
	[Enum.ItemQuality.Uncommon] = {
		circleBorder = "-QualityUncommon-border",
		portraitBackgroundGlow1 = "-portrait-qualityuncommon-01",
		portraitBackgroundGlow2 = "-portrait-qualityuncommon-02",
		portraitBackgroundTorghast = "-QualityUncommon",
		portraitBackgroundCypher = "-Uncommon"
	},
	[Enum.ItemQuality.Rare] = {
		circleBorder = "-QualityRare-border",
		portraitBackgroundGlow1 = "-portrait-qualityrare-01",
		portraitBackgroundGlow2 = "-portrait-qualityrare-02",
		portraitBackgroundTorghast = "-QualityRare",
		portraitBackgroundCypher = "-Rare"
	},
	[Enum.ItemQuality.Epic] = {
		circleBorder = "-QualityEpic-border",
		portraitBackgroundGlow1 = "-portrait-qualityepic-01",
		portraitBackgroundGlow2 = "-portrait-qualityepic-02",
		portraitBackgroundTorghast = "-QualityEpic",
		portraitBackgroundCypher = "-Epic"
	}
}]==],
["PLAYER_FACTION_BRIGHT_COLORS"] = [==[{ 
	[0] = PVP_SCOREBOARD_HORDE_CELL_COLOR, 
	[1] = PVP_SCOREBOARD_ALLIANCE_CELL_COLOR,
}]==],
["PLAYER_FACTION_COLORS"] = [==[{ 
	[0] = PLAYER_FACTION_COLOR_HORDE, 
	[1] = PLAYER_FACTION_COLOR_ALLIANCE,
}]==],
["PLAYER_FACTION_COLORS_HEX"] = [==[{ 
	[0] = PLAYER_FACTION_COLOR_HORDE:GenerateHexColor(), 
	[1] = PLAYER_FACTION_COLOR_ALLIANCE:GenerateHexColor(), 
}]==],
["PLAYER_FACTION_GROUP"] = [==[{ [0] = "Horde", [1] = "Alliance", Horde = 0, Alliance = 1 }]==],
["POIButtonDisplayLayerMixin"] = [==[{}]==],
["POIButtonHighlightManager"] = [==[{}]==],
["POIButtonMixin"] = [==[{}]==],
["POIButtonOwnerMixin"] = [==[{}]==],
["POIButtonUtil"] = [==[{}]==],
["PROFESSIONS_ITEM_QUALITY_ICON_BORDER_ATLASES"] = [==[{
	[Enum.ItemQuality.Common] = "Professions-Slot-Frame",
	[Enum.ItemQuality.Uncommon] = "Professions-Slot-Frame-Green",
	[Enum.ItemQuality.Rare] = "Professions-Slot-Frame-Blue",
	[Enum.ItemQuality.Epic] = "Professions-Slot-Frame-Epic",
	[Enum.ItemQuality.Legendary] = "Professions-Slot-Frame-Legendary"
}]==],
["PVPConquestRewardMixin"] = [==[{ }]==],
["PVPHonorRewardCodeMixin"] = [==[{}]==],
["PVPHonorRewardInfoMixin"] = [==[{}]==],
["PVPHonorRewardMixin"] = [==[{}]==],
["PVPMatchResultsMixin"] = [==[{}]==],
["PVPMatchScoreboardMixin"] = [==[{}]==],
["PVPMatchStyle"] = [==[{}]==],
["PVPMatchUtil"] = [==[{
	RowColors = {
		PVP_SCOREBOARD_HORDE_ROW_COLOR,
		PVP_SCOREBOARD_HORDE_ALT_ROW_COLOR,
		PVP_SCOREBOARD_ALLIANCE_ROW_COLOR,
		PVP_SCOREBOARD_ALLIANCE_ALT_ROW_COLOR,
	},
	CellColors = {
		PVP_SCOREBOARD_HORDE_CELL_COLOR,
		PVP_SCOREBOARD_HORDE_ALT_CELL_COLOR,
		PVP_SCOREBOARD_ALLIANCE_CELL_COLOR,
		PVP_SCOREBOARD_ALLIANCE_ALT_CELL_COLOR,
	},
}]==],
["PVPRankFrameMixin"] = [==[{}]==],
["PVPRatedTierMixin"] = [==[{}]==],
["PVPReadyDialogEnterButtonMixin"] = [==[{}]==],
["PVPReadyDialogLeaveButtonMixin"] = [==[{}]==],
["PVPReadyDialogMixin"] = [==[{}]==],
["PVPReadyPopupMixin"] = [==[{ }]==],
["PVPUtil"] = [==[{}]==],
["PagedListControlButtonMixin"] = [==[{}]==],
["PagedListControlMixin"] = [==[{}]==],
["PagingControlsMixin"] = [==[{}]==],
["PanelDragBarMixin"] = [==[{}]==],
["PanelResizeButtonMixin"] = [==[{}]==],
["PanelTabButtonMixin"] = [==[{}]==],
["PanelTopTabButtonMixin"] = [==[{}]==],
["PaperDollEquipmentManagerPaneMixin"] = [==[{}]==],
["PaperDollFrameMixin"] = [==[{}]==],
["PaperDollItemSlotButtonBaseMixin"] = [==[{}]==],
["PaperDollSidebarTabMixin"] = [==[{}]==],
["PartyAuraFrameMixin"] = [==[{}]==],
["PartyFrameMixin"] = [==[{}]==],
["PartyMemberAuraMixin"] = [==[{}]==],
["PartyMemberBackgroundMixin"] = [==[{}]==],
["PartyMemberBuffTooltipMixin"] = [==[{}]==],
["PartyUtil"] = [==[{}]==],
["PersonalResourceDisplayMixin"] = [==[{}]==],
["PetActionBarMixin"] = [==[{}]==],
["PetActionButtonMixin"] = [==[{}]==],
["PetExpBarMixin"] = [==[{}]==],
["PetHappinessIndicatorMixin"] = [==[{}]==],
["PetHealthBarMixin"] = [==[{}]==],
["PetManaBarMixin"] = [==[{}]==],
["PetStablePurchaseButtonMixin"] = [==[{}]==],
["PetStableSlotMixin"] = [==[{}]==],
["PingSystemMixin"] = [==[{
    TutorialCutoffVersion = {
        Major = 10;
        Minor = 2;
        Revision = 5;
    };
}]==],
["PingSystemTutorialMixin"] = [==[{}]==],
["PingUtil"] = [==[{}]==],
["PingableTypeMixin"] = [==[{}]==],
["PixelUtil"] = [==[{}]==],
["PlayerBottomManagedFrameContainerMixin"] = [==[{}]==],
["PlayerCastingBarFrameMixin"] = [==[{}]==],
["PlayerCastingBarMixin"] = [==[{}]==],
["PlayerFrameMixin"] = [==[{}]==],
["PlayerInteractionFrameManagerMixin"] = [==[{ }]==],
["PlayerLocation"] = [==[{}]==],
["PlayerLocationMixin"] = [==[{}]==],
["PlayerMovementFrameFader"] = [==[{}]==],
["PlayerPowerBarAltMixin"] = [==[{}]==],
["PlayerSpellsUtil"] = [==[{}]==],
["PlayerUtil"] = [==[{}]==],
["PlunderstormQueuePopupMixin"] = [==[{}]==],
["PointsOffsetAnimationMixin"] = [==[{}]==],
["PortraitFrameFlatBaseMixin"] = [==[{}]==],
["PossessActionBarMixin"] = [==[{}]==],
["PossessButtonMixin"] = [==[{}]==],
["PowerBarColor"] = [==[{}]==],
["PowerDependencyLineMixin"] = [==[{}]==],
["PredictedSettingBaseMixin"] = [==[{}]==],
["PrivateAuraAnchorSettingsContainerMixin"] = [==[{}]==],
["PrivateRaidBossEmoteFrameAnchorMixin"] = [==[{}]==],
["ProfessionMicroButtonMixin"] = [==[{}]==],
["ProfessionsUtil"] = [==[{}]==],
["PromptedBindingFooterMixin"] = [==[{}]==],
["PromptedBindingMixin"] = [==[{}]==],
["PropertyBindingMixin"] = [==[{}]==],
["PropertyButtonMixin"] = [==[{}]==],
["PropertyFontStringMixin"] = [==[{}]==],
["PropertySliderMixin"] = [==[{}]==],
["ProxyConvertableMixin"] = [==[{}]==],
["ProxyUtil"] = [==[{}]==],
["PvpRoleButtonWithCountMixin"] = [==[{ }]==],
["PvpRolelessButtonMixin"] = [==[{ }]==],
["PvpTalentSlotMixin"] = [==[{}]==],
["QUEST_TAG_ATLAS"] = [==[{
	["COMPLETED"] = "questlog-questtypeicon-quest",
	["COMPLETED_LEGENDARY"] = "questlog-questtypeicon-legendaryturnin",
	["DAILY"] = "questlog-questtypeicon-daily",
	["WEEKLY"] = "questlog-questtypeicon-weekly",
	["FAILED"] = "questlog-questtypeicon-questfailed",
	["STORY"] = "questlog-questtypeicon-story",
	["ALLIANCE"] = "questlog-questtypeicon-alliance",
	["HORDE"] = "questlog-questtypeicon-horde",
	["EXPIRING_SOON"] = "questlog-questtypeicon-clockorange",
	["EXPIRING"] = "questlog-questtypeicon-clockyellow",
	[Enum.QuestTag.Dungeon] = "questlog-questtypeicon-dungeon",
	[Enum.QuestTag.Scenario] = "questlog-questtypeicon-scenario",
	[Enum.QuestTag.Group] = "questlog-questtypeicon-group",
	[Enum.QuestTag.PvP] = "questlog-questtypeicon-pvp",
	[Enum.QuestTag.Heroic] = "questlog-questtypeicon-heroic",
	-- same texture for all raids
	[Enum.QuestTag.Raid] = "questlog-questtypeicon-raid",
	[Enum.QuestTag.Raid10] = "questlog-questtypeicon-raid",
	[Enum.QuestTag.Raid25] = "questlog-questtypeicon-raid",
	[Enum.QuestTag.Delve] = "questlog-questtypeicon-delves",
}]==],
["QUEST_TAG_DUNGEON_TYPES"] = [==[{
	[Enum.QuestTag.Raid] = true,
	[Enum.QuestTag.Dungeon] = true,
	[Enum.QuestTag.Raid10] = true,
	[Enum.QuestTag.Raid25] = true,
}]==],
["QUEST_TEMPLATE_DETAIL"] = [==[{ questLog = nil, chooseItems = nil, contentWidth = 275,
	canHaveSealMaterial = true, sealXOffset = 160, sealYOffset = -6,
	elements = {
		QuestInfo_ShowTitle, 10, -10,
		QuestInfo_ShowDescriptionText, 0, -5,
		QuestInfo_ShowSeal, 0, 0,
		QuestInfo_ShowObjectivesHeader, 0, -15,
		QuestInfo_ShowObjectivesText, 0, -5,
		QuestInfo_ShowSpecialObjectives, 0, -10,
		QuestInfo_ShowGroupSize, 0, -10,
		QuestInfo_ShowRewards, 0, -15,
		QuestInfo_ShowSpacer, 0, -20,
	}
}]==],
["QUEST_TEMPLATE_LOG"] = [==[{ questLog = true, chooseItems = nil, contentWidth = 285,
	canHaveSealMaterial = true, sealXOffset = 160, sealYOffset = -6,
	elements = {
		QuestInfo_ShowTitle, 5, -5,
		QuestInfo_ShowObjectivesText, 0, -5,
		QuestInfo_ShowTimer, 0, -10,
		QuestInfo_ShowObjectives, 0, -10,
		QuestInfo_ShowSpecialObjectives, 0, -10,
		QuestInfo_ShowRequiredMoney, 0, 0,
		QuestInfo_ShowGroupSize, 0, -10,
		QuestInfo_ShowDescriptionHeader, 0, -20,
		QuestInfo_ShowDescriptionText, 0, -5,
		QuestInfo_ShowSeal, 0, 0,
		QuestInfo_ShowRewards, 0, -10,
		QuestInfo_ShowSpacer, 0, -10
	}
}]==],
["QUEST_TEMPLATE_MAP_DETAILS"] = [==[{ questLog = true, chooseItems = nil, contentWidth = 289,
	canHaveSealMaterial = true, sealXOffset = 156, sealYOffset = -6,
	elements = {
		QuestInfo_ShowTitle, 5, -10,
		QuestInfo_ShowObjectivesText, 0, -5,
		QuestInfo_ShowTimer, 0, -10,
		QuestInfo_ShowObjectives, 0, -10,
		QuestInfo_ShowSpecialObjectives, 0, -10,
		QuestInfo_ShowRequiredMoney, 0, 0,
		QuestInfo_ShowGroupSize, 0, -10,
		QuestInfo_ShowDescriptionHeader, 0, -20,
		QuestInfo_ShowDescriptionText, 0, -5,
		QuestInfo_ShowSeal, 0, 0,
		QuestInfo_ShowSpacer, 0, 0,
	}
}]==],
["QUEST_TEMPLATE_MAP_REWARDS"] = [==[{ questLog = true, chooseItems = nil, contentWidth = 289, horizontalRewardSeparation = 8,
	elements = {
		QuestInfo_ShowRewards, 12, -52,
	}
}]==],
["QUEST_TEMPLATE_REWARD"] = [==[{ questLog = nil, chooseItems = true, contentWidth = 285,
	canHaveSealMaterial = true, sealXOffset = 160, sealYOffset = -6,
	elements = {
		QuestInfo_ShowTitle, 10, -10,
		QuestInfo_ShowRewardText, 0, -5,
		QuestInfo_ShowRewards, 0, -10,
		QuestInfo_ShowSpacer, 0, -10
	}
}]==],
["QuestAccountCompletedNoticeMixin"] = [==[{}]==],
["QuestDifficultyColors"] = [==[{
	["impossible"]		= { r = 1.00, g = 0.10, b = 0.10, font = "QuestDifficulty_Impossible" };
	["verydifficult"]	= { r = 1.00, g = 0.50, b = 0.25, font = "QuestDifficulty_VeryDifficult" };
	["difficult"]		= { r = 1.00, g = 0.82, b = 0.00, font = "QuestDifficulty_Difficult" };
	["standard"]		= { r = 0.25, g = 0.75, b = 0.25, font = "QuestDifficulty_Standard" };
	["trivial"]			= { r = 0.50, g = 0.50, b = 0.50, font = "QuestDifficulty_Trivial" };
	["header"]			= { r = 0.70, g = 0.70, b = 0.70, font = "QuestDifficulty_Header" };
	["disabled"]		= { r = 0.498, g = 0.498, b = 0.498, font = "QuestDifficulty_Impossible" };
}]==],
["QuestDifficultyHighlightColors"] = [==[{
	["impossible"]		= { r = 1.00, g = 0.40, b = 0.40, font = "QuestDifficulty_Impossible" };
	["verydifficult"]	= { r = 1.00, g = 0.75, b = 0.44, font = "QuestDifficulty_VeryDifficult" };
	["difficult"]		= { r = 1.00, g = 1.00, b = 0.10, font = "QuestDifficulty_Difficult" };
	["standard"]		= { r = 0.43, g = 0.93, b = 0.43, font = "QuestDifficulty_Standard" };
	["trivial"]			= { r = 0.70, g = 0.70, b = 0.70,  font = "QuestDifficulty_Trivial" };
	["header"]			= { r = 1.00, g = 1.00, b = 1.00, font = "QuestDifficulty_Header" };
	["disabled"]		= { r = 0.60, g = 0.60, b = 0.60, font = "QuestDifficulty_Impossible" };
}]==],
["QuestFrameModelSceneMixin"] = [==[{}]==],
["QuestInfoReputationRewardButtonMixin"] = [==[{ }]==],
["QuestInfoRewardItemMixin"] = [==[{}]==],
["QuestInfoRewardSpellCodeMixin"] = [==[{}]==],
["QuestLogHeaderCodeMixin"] = [==[{}]==],
["QuestLogMicroButtonMixin"] = [==[{}]==],
["QuestLogMixin"] = [==[{ }]==],
["QuestLogObjectiveMixin"] = [==[{}]==],
["QuestLogOwnerMixin"] = [==[{ }]==],
["QuestLogPopupDetailMixin"] = [==[{}]==],
["QuestLogQuestDetailsMixin"] = [==[{ }]==],
["QuestLogScrollFrameMixin"] = [==[{ }]==],
["QuestLogSearchBoxMixin"] = [==[{ }]==],
["QuestLogSettingsButtonMixin"] = [==[{ }]==],
["QuestLogTitleMixin"] = [==[{}]==],
["QuestMapFrameOverrides"] = [==[{}]==],
["QuestObjectiveFindGroupButtonMixin"] = [==[{ }]==],
["QuestObjectiveItemButtonMixin"] = [==[{ }]==],
["QuestObjectiveItemGlowAnimMixin"] = [==[{}]==],
["QuestSessionCheckConvertToRaidDialogMixin"] = [==[{}]==],
["QuestSessionCheckLeavePartyDialogMixin"] = [==[{}]==],
["QuestSessionCheckStartDialogMixin"] = [==[{}]==],
["QuestSessionCheckStopDialogMixin"] = [==[{}]==],
["QuestSessionDialogBodyMixin"] = [==[{}]==],
["QuestSessionDialogButtonMixin"] = [==[{}]==],
["QuestSessionDialogMinimizeButtonMixin"] = [==[{}]==],
["QuestSessionDialogMixin"] = [==[{}]==],
["QuestSessionDialogTitleMixin"] = [==[{}]==],
["QuestSessionManagementMixin"] = [==[{}]==],
["QuestSessionManagerMixin"] = [==[{}]==],
["QuestSessionMemberMixin"] = [==[{}]==],
["QuestSessionStartDialogMixin"] = [==[{}]==],
["QuestTextContrast"] = [==[{}]==],
["QuestTimerButtonMixin"] = [==[{}]==],
["QuestTimerMixin"] = [==[{}]==],
["QuestUtil"] = [==[{}]==],
["QuestUtilsOverrides"] = [==[{}]==],
["QuestsCategoryData"] = [==[{ "RepeatableQuest", "LocalStoryQuest", "InProgressQuest", "TurnInQuest" }]==],
["QueueReadyButtonMixin"] = [==[{ }]==],
["QueueStatusButtonMixin"] = [==[{}]==],
["QueueStatusFrameMixin"] = [==[{}]==],
["QueueTypeSelectionButtonMixin"] = [==[{}]==],
["QueueTypeSettingsFrameMixin"] = [==[{ }]==],
["QuickJoinButtonMixin"] = [==[{}]==],
["QuickJoinEntriesMixin"] = [==[{}]==],
["QuickJoinEntryMixin"] = [==[{}]==],
["QuickJoinRoleSelectionMixin"] = [==[{}]==],
["QuickJoinToastGroupMixin"] = [==[{}]==],
["QuickJoinToastMixin"] = [==[{}]==],
["QuickJoinToastThrottleMixin"] = [==[{}]==],
["QuickKeybindButtonTemplateMixin"] = [==[{}]==],
["QuickKeybindFrameMixin"] = [==[{}]==],
["RAFUtil"] = [==[{}]==],
["RAID_CLASS_COLORS"] = [==[{}]==],
["RAID_TOGGLE_MAP"] = [==[{
	[DifficultyUtil.ID.PrimaryRaidNormal] = { DifficultyUtil.ID.Raid10Normal, DifficultyUtil.ID.Raid25Normal },
	[DifficultyUtil.ID.PrimaryRaidHeroic] = { DifficultyUtil.ID.Raid10Heroic, DifficultyUtil.ID.Raid25Heroic },
	[DifficultyUtil.ID.PrimaryRaidMythic] = {},
}]==],
["RadialWheelButtonCooldownDoneAnimMixin"] = [==[{}]==],
["RadialWheelButtonMixin"] = [==[{}]==],
["RadialWheelCooldownMixin"] = [==[{}]==],
["RadialWheelCooldownOutroAnimMixin"] = [==[{}]==],
["RadialWheelFrameMixin"] = [==[{
    MinimumWedgeDistanceSquared = 500;
    MinimumWedgeDistanceSquaredSmall = 150;
}]==],
["RaidFrameManagerRestrictPingsButtonMixin"] = [==[{}]==],
["RaidFramePreviewMixin"] = [==[{ }]==],
["RaidFrameSocialAllAssistMixin"] = [==[{}]==],
["RaidFrameSocialClassTypeMixin"] = [==[{}]==],
["RaidFrameSocialGroupMixin"] = [==[{}]==],
["RaidFrameSocialPlayerMixin"] = [==[{}]==],
["RaidFrameSocialPlayerRoleIconMixin"] = [==[{}]==],
["RaidFrameToggleButtonMixin"] = [==[{}]==],
["RaidInfoCounts"] = [==[{
	aliveRoleTANK 			= 0,
	totalRoleTANK			= 0,
	aliveRoleHEALER		= 0,
	totalRoleHEALER		= 0,
	aliveRoleDAMAGER	= 0,
	totalRoleDAMAGER		= 0,
	aliveRoleNONE			= 0,
	totalRoleNONE			= 0,
	totalCount					= 0,
	totalAlive					= 0,
}]==],
["RaidTargetingFreeSelectionMixin"] = [==[{}]==],
["RaidTargetingManagerMixin"] = [==[{}]==],
["RaidWarningFrameMixin"] = [==[{}]==],
["RaidWarningUtil"] = [==[{}]==],
["RankProgressBarDisplayMixin"] = [==[{ }]==],
["ReadyCheckListenerFrameMixin"] = [==[{}]==],
["RecentAlliesCardStateDisplayMixin"] = [==[{}]==],
["RecentAlliesEntryMixin"] = [==[{}]==],
["RecentAlliesEntryPartyButtonMixin"] = [==[{}]==],
["RecentAlliesEntryPinDisplayMixin"] = [==[{}]==],
["RecentAlliesListMixin"] = [==[{}]==],
["RecentAlliesSocialCardFriendRequestSentDisplayMixin"] = [==[{}]==],
["RecentAlliesSocialCardMixin"] = [==[{}]==],
["RecentAlliesSocialCardPartyButtonMixin"] = [==[{}]==],
["RecentAlliesSocialCardPinDisplayMixin"] = [==[{}]==],
["RecentAlliesUtil"] = [==[{}]==],
["RecruitAFriendClaimLegacyRewardsButtonMixin"] = [==[{}]==],
["RecruitAFriendClaimOrViewRewardButtonMixin"] = [==[{}]==],
["RecruitAFriendGenerateOrCopyLinkButtonMixin"] = [==[{}]==],
["RecruitAFriendRecruitmentButtonMixin"] = [==[{}]==],
["RecruitAFriendRecruitmentFrameMixin"] = [==[{}]==],
["RecruitAFriendRewardButtonMixin"] = [==[{}]==],
["RecruitAFriendRewardMixin"] = [==[{}]==],
["RecruitAFriendSystemMixin"] = [==[{}]==],
["RecruitActivityButtonMixin"] = [==[{}]==],
["RecruitActivityButtonModelMixin"] = [==[{}]==],
["RecruitListButtonMixin"] = [==[{}]==],
["RectangleMixin"] = [==[{}]==],
["RegionLayoutManager"] = [==[{}]==],
["RegionUtil"] = [==[{}]==],
["RenownLevelMixin"] = [==[{ }]==],
["RenownRewardUtil"] = [==[{}]==],
["ReportButtonMixin"] = [==[{ }]==],
["ReportInfo"] = [==[{ }]==],
["ReportInfoMixin"] = [==[{ }]==],
["ReportingFrameMinorCategoryButtonMixin"] = [==[{ }]==],
["ReputationBarBonusIconMixin"] = [==[{}]==],
["ReputationBarMixin"] = [==[{}]==],
["ReputationBarParagonIconMixin"] = [==[{}]==],
["ReputationDetailAtWarCheckboxMixin"] = [==[{}]==],
["ReputationDetailInactiveCheckboxMixin"] = [==[{}]==],
["ReputationDetailViewRenownButtonMixin"] = [==[{}]==],
["ReputationDetailWatchFactionCheckboxMixin"] = [==[{}]==],
["ReputationEntryAccountWideIconMixin"] = [==[{}]==],
["ReputationFrameMixin"] = [==[{}]==],
["ReputationHeaderMixin"] = [==[{}]==],
["ReputationStatusBarMixin"] = [==[{}]==],
["ReputationSubHeaderToggleCollapseButtonMixin"] = [==[{}]==],
["ReputationUtil"] = [==[{}]==],
["RequestPreferredPlaySettings"] = [==[{}]==],
["ResizeCheckButtonMixin"] = [==[{}]==],
["ResurrectableIndicatorMixin"] = [==[{}]==],
["RewardBadgeMixin"] = [==[{}]==],
["RewardClaimingMixin"] = [==[{}]==],
["RewardTrackArtButtonMixin"] = [==[{ }]==],
["RewardTrackButtonMixin"] = [==[{ }]==],
["RewardTrackFrameMixin"] = [==[{
	totalWidth = 570,
	elementWidth = 55,
	elementSpacing = -2,
	fullAlphaRadius = 94,	-- distance from Center where full alpha is applied to text

	scrollSpeeds = {
		{ timeAfter = 0.6, speed = 2 },
		{ timeAfter = 1, speed = 3 },
		{ timeAfter = 1, speed = 4 },
	},
}]==],
["RewardTrackJumpButtonMixin"] = [==[{ }]==],
["RewardTrackSkipLevelUpButtonMixin"] = [==[{ }]==],
["RightSideTabMixin"] = [==[{}]==],
["RingedFrameWithTooltipMixin"] = [==[{}]==],
["RogueComboPointBarMixin"] = [==[{}]==],
["RogueComboPointMixin"] = [==[{}]==],
["RogueComboPointTransitions"] = [==[{}]==],
["RoleCountMixin"] = [==[{}]==],
["RoleSelectionMixin"] = [==[{}]==],
["RoleSelectionRoleMixin"] = [==[{}]==],
["RotateControlFrameMixin"] = [==[{}]==],
["RuneforgeCovenantSigilMixin"] = [==[{}]==],
["RuneforgeEffectOwnerMixin"] = [==[{}]==],
["RuneforgePowerBaseMixin"] = [==[{}]==],
["RuneforgeUtil"] = [==[{}]==],
["SCHOOL_STRINGS"] = [==[{
	STRING_SCHOOL_PHYSICAL,
	STRING_SCHOOL_HOLY,
	STRING_SCHOOL_FIRE,
	STRING_SCHOOL_NATURE,
	STRING_SCHOOL_FROST,
	STRING_SCHOOL_SHADOW,
	STRING_SCHOOL_ARCANE
}]==],
["SELF_CAST_SETTING_VALUES"] = [==[{
	NONE = 1,
	AUTO = 2,
	KEY_PRESS = 3,
	AUTO_AND_KEY_PRESS = 4,
}]==],
["SEND_MAIL_TAB_LIST"] = [==[{}]==],
["SHAMAN_TOTEM_PRIORITIES"] = [==[{
	EARTH_TOTEM_SLOT,
	FIRE_TOTEM_SLOT,
	WATER_TOTEM_SLOT,
	AIR_TOTEM_SLOT,
}]==],
["SLASH_COMMAND"] = [==[{
	TARGET = "TARGET",
	INSPECT = "INSPECT",
	STOPATTACK = "STOPATTACK",
	CAST = "CAST",
	USE = "USE",
	STOPCASTING = "STOPCASTING",
	STOPSPELLTARGET = "STOPSPELLTARGET",
	CANCELAURA = "CANCELAURA",
	CANCELFORM = "CANCELFORM",
	EQUIP = "EQUIP",
	EQUIP_TO_SLOT = "EQUIP_TO_SLOT",
	CHANGEACTIONBAR = "CHANGEACTIONBAR",
	SWAPACTIONBAR = "SWAPACTIONBAR",
	TARGET_EXACT = "TARGET_EXACT",
	TARGET_NEAREST_ENEMY = "TARGET_NEAREST_ENEMY",
	TARGET_NEAREST_ENEMY_PLAYER = "TARGET_NEAREST_ENEMY_PLAYER",
	TARGET_NEAREST_FRIEND = "TARGET_NEAREST_FRIEND",
	TARGET_NEAREST_FRIEND_PLAYER = "TARGET_NEAREST_FRIEND_PLAYER",
	TARGET_NEAREST_PARTY = "TARGET_NEAREST_PARTY",
	TARGET_NEAREST_RAID = "TARGET_NEAREST_RAID",
	CLEARTARGET = "CLEARTARGET",
	TARGET_LAST_TARGET = "TARGET_LAST_TARGET",
	TARGET_LAST_ENEMY = "TARGET_LAST_ENEMY",
	TARGET_LAST_FRIEND = "TARGET_LAST_FRIEND",
	ASSIST = "ASSIST",
	FOCUS = "FOCUS",
	CLEARFOCUS = "CLEARFOCUS",
	MAINTANKON = "MAINTANKON",
	MAINTANKOFF = "MAINTANKOFF",
	MAINASSISTON = "MAINASSISTON",
	MAINASSISTOFF = "MAINASSISTOFF",
	DUEL = "DUEL",
	MAKGORA = "MAKGORA",
	DUEL_CANCEL = "DUEL_CANCEL",
	PET_ATTACK = "PET_ATTACK",
	PET_FOLLOW = "PET_FOLLOW",
	PET_MOVE_TO = "PET_MOVE_TO",
	PET_STAY = "PET_STAY",
	PET_PASSIVE = "PET_PASSIVE",
	PET_DEFENSIVE = "PET_DEFENSIVE",
	PET_DEFENSIVEASSIST = "PET_DEFENSIVEASSIST",
	PET_AGGRESSIVE = "PET_AGGRESSIVE",
	STOPMACRO = "STOPMACRO",
	CANCELQUEUEDSPELL = "CANCELQUEUEDSPELL",
	CLICK = "CLICK",
	PET_DISMISS = "PET_DISMISS",
	LOGOUT = "LOGOUT",
	QUIT = "QUIT",
	GUILD_UNINVITE = "GUILD_UNINVITE",
	GUILD_PROMOTE = "GUILD_PROMOTE",
	GUILD_DEMOTE = "GUILD_DEMOTE",
	GUILD_LEADER = "GUILD_LEADER",
	GUILD_LEAVE = "GUILD_LEAVE",
	GUILD_DISBAND = "GUILD_DISBAND",
	EQUIP_SET = "EQUIP_SET",
	WORLD_MARKER = "WORLD_MARKER",
	CLEAR_WORLD_MARKER = "CLEAR_WORLD_MARKER",
	STARTATTACK = "STARTATTACK",
	CONSOLE = "CONSOLE",
	CHATLOG = "CHATLOG",
	COMBATLOG = "COMBATLOG",
	UNINVITE = "UNINVITE",
	PROMOTE = "PROMOTE",
	REPLY = "REPLY",
	HELP = "HELP",
	MACROHELP = "MACROHELP",
	TIME = "TIME",
	PLAYED = "PLAYED",
	FOLLOW = "FOLLOW",
	TRADE = "TRADE",
	JOIN = "JOIN",
	LEAVE = "LEAVE",
	LIST_CHANNEL = "LIST_CHANNEL",
	CHAT_HELP = "CHAT_HELP",
	CHAT_PASSWORD = "CHAT_PASSWORD",
	CHAT_OWNER = "CHAT_OWNER",
	CHAT_MODERATOR = "CHAT_MODERATOR",
	CHAT_UNMODERATOR = "CHAT_UNMODERATOR",
	CHAT_CINVITE = "CHAT_CINVITE",
	CHAT_KICK = "CHAT_KICK",
	CHAT_BAN = "CHAT_BAN",
	CHAT_UNBAN = "CHAT_UNBAN",
	CHAT_ANNOUNCE = "CHAT_ANNOUNCE",
	GUILD_INVITE = "GUILD_INVITE",
	GUILD_MOTD = "GUILD_MOTD",
	GUILD_INFO = "GUILD_INFO",
	CHAT_DND = "CHAT_DND",
	WHO = "WHO",
	CHANNEL = "CHANNEL",
	FRIENDS = "FRIENDS",
	REMOVEFRIEND = "REMOVEFRIEND",
	IGNORE = "IGNORE",
	UNIGNORE = "UNIGNORE",
	SCRIPT = "SCRIPT",
	RANDOM = "RANDOM",
	MACRO = "MACRO",
	PVP = "PVP",
	READYCHECK = "READYCHECK",
	BENCHMARK = "BENCHMARK",
	DISMOUNT = "DISMOUNT",
	RESETCHAT = "RESETCHAT",
	ENABLE_ADDONS = "ENABLE_ADDONS",
	DISABLE_ADDONS = "DISABLE_ADDONS",
	STOPWATCH = "STOPWATCH",
	ACHIEVEMENTUI = "ACHIEVEMENTUI",
	UI_ERRORS_OFF = "UI_ERRORS_OFF",
	UI_ERRORS_ON = "UI_ERRORS_ON",
	EVENTTRACE = "EVENTTRACE",
	TABLEINSPECT = "TABLEINSPECT",
	DUMP = "DUMP",
	RELOAD = "RELOAD",
	WARGAME = "WARGAME",
	TARGET_MARKER = "TARGET_MARKER",
	OPEN_LOOT_HISTORY = "OPEN_LOOT_HISTORY",
	RAIDFINDER = "RAIDFINDER",
	API = "API",
	COMMENTATOR_OVERRIDE = "COMMENTATOR_OVERRIDE",
	COMMENTATOR_NAMETEAM = "COMMENTATOR_NAMETEAM",
	COMMENTATOR_ASSIGNPLAYER = "COMMENTATOR_ASSIGNPLAYER",
	RESET_COMMENTATOR_SETTINGS = "RESET_COMMENTATOR_SETTINGS",
	VOICECHAT = "VOICECHAT",
	TEXTTOSPEECH = "TEXTTOSPEECH",
	COMBATAUDIOALERTS = "CAA",
	COUNTDOWN = "COUNTDOWN",
	PET_ASSIST = "PET_ASSIST",
	PET_AUTOCASTON = "PET_AUTOCASTON",
	PET_AUTOCASTOFF = "PET_AUTOCASTOFF",
	PET_AUTOCASTTOGGLE = "PET_AUTOCASTTOGGLE",
	SUMMON_BATTLE_PET = "SUMMON_BATTLE_PET",
	RANDOMPET = "RANDOMPET",
	RANDOMFAVORITEPET = "RANDOMFAVORITEPET",
	DISMISSBATTLEPET = "DISMISSBATTLEPET",
	USE_TOY = "USE_TOY",
	PING = "PING",
	PING_SPELL = "PING_SPELL",
	PING_ITEM = "PING_ITEM",
	ABANDON = "ABANDON",
	INVITE = "INVITE",
	REQUEST_INVITE = "REQUEST_INVITE",
	CHAT_AFK = "CHAT_AFK",
	RAID_INFO = "RAID_INFO",
	DUNGEONS = "DUNGEONS",
	LEAVEVEHICLE = "LEAVEVEHICLE",
	CALENDAR = "CALENDAR",
	SET_TITLE = "SET_TITLE",
	FRAMESTACK = "FRAMESTACK",
	SOLOSHUFFLE_WARGAME = "SOLOSHUFFLE_WARGAME",
	SOLORBG_WARGAME = "SOLORBG_WARGAME",
	SPECTATOR_WARGAME = "SPECTATOR_WARGAME",
	SPECTATOR_SOLOSHUFFLE_WARGAME = "SPECTATOR_SOLOSHUFFLE_WARGAME",
	SPECTATOR_SOLORBG_WARGAME = "SPECTATOR_SOLORBG_WARGAME",
	GUILDFINDER = "GUILDFINDER",
	TRANSMOG_CUSTOM_SET = "TRANSMOG_CUSTOM_SET",
	TRANSMOG_OUTFIT = "TRANSMOG_OUTFIT",
	COMMUNITY = "COMMUNITY",
	RAF = "RAF",
	EDITMODE = "EDITMODE",
	COOLDOWN_MANAGER = "COOLDOWNMANAGER",
	CLICK_CASTING = "CLICKCASTING",
	MAPPIN = "MAPPIN",
}]==],
["SLASH_COMMAND_CATEGORY"] = [==[{
	-- SLASH_COMMAND_CATEGORY.ALL should only be used by itself since other includes
	-- would be redundant.
	ALL = 1,
	TARGETING = 2,
	FOCUS_TARGETING = 3,
	PLAYER_INTERACTION = 4,
	CHAT_COMMAND = 5, -- Generic commands like /dnd, /logout, /reload etc.
	CHAT_CHANNEL = 6,
	COMBAT = 7,
	PET_COMMAND = 8,
	EQUIPMENT = 9,
	ACTION_BAR = 10,
	ROLES = 11,
	GUILD = 13,
	WORLD_MARKER = 14,
	DEBUG_COMMAND = 15,
	LOGGING = 16,
	GROUP_COMMAND = 17,
	MACRO = 18,
	SOCIAL = 19,
	PVP = 20,
	ADDON = 21,
	ACHIEVEMENT = 22,
	TARGET_MARKER = 23,
	LOOT_HISTORY = 24,
	RAID_FINDER = 25,
	COMMENTATOR = 26,
	VOICE_CHAT = 27,
	PET_BATTLE = 28,
	TOY = 29,
	PING = 30,
	RAID = 31,
	DUNGEON = 32,
	VEHICLE = 33,
	CALENDAR = 34,
	TITLE = 35,
	TRANSMOG = 36,
	COMMUNITY = 37,
	EDIT_MODE = 38,
	MAP = 39,
}]==],
["SMART_NAV_INPUT_DIRECTION"] = [==[{
	UP = { x = 0, y = 1, dirKey = "up" },
	DOWN = { x = 0, y = -1, dirKey = "down" },
	LEFT = { x = -1, y = 0, dirKey = "left" },
	RIGHT = { x = 1, y = 0, dirKey = "right" }
}]==],
["SOUNDKIT"] = [==[{
	LOOT_WINDOW_COIN_SOUND = 120,
	INTERFACE_SOUND_LOST_TARGET_UNIT = 684,
	GS_TITLE_OPTIONS = 778,
	GS_TITLE_CREDITS = 790,
	GS_TITLE_OPTION_OK = 798,
	GS_TITLE_OPTION_EXIT = 799,
	GS_LOGIN = 800,
	GS_LOGIN_NEW_ACCOUNT = 801,
	GS_LOGIN_CHANGE_REALM_OK = 805,
	GS_LOGIN_CHANGE_REALM_CANCEL = 807,
	GS_CHARACTER_SELECTION_ENTER_WORLD = 809,
	GS_CHARACTER_SELECTION_DEL_CHARACTER = 810,
	GS_CHARACTER_SELECTION_ACCT_OPTIONS = 811,
	GS_CHARACTER_SELECTION_EXIT = 812,
	GS_CHARACTER_SELECTION_CREATE_NEW = 813,
	GS_CHARACTER_CREATION_CLASS = 814,
	GS_CHARACTER_CREATION_LOOK = 817,
	GS_CHARACTER_CREATION_CREATE_CHAR = 818,
	GS_CHARACTER_CREATION_CANCEL = 819,
	IG_MINIMAP_OPEN = 821,
	IG_MINIMAP_CLOSE = 822,
	IG_MINIMAP_ZOOM_IN = 823,
	IG_MINIMAP_ZOOM_OUT = 824,
	IG_CHAT_EMOTE_BUTTON = 825,
	IG_CHAT_SCROLL_UP = 826,
	IG_CHAT_SCROLL_DOWN = 827,
	IG_CHAT_BOTTOM = 828,
	IG_SPELLBOOK_OPEN = 829,
	IG_SPELLBOOK_CLOSE = 830,
	IG_ABILITY_OPEN = 834,
	IG_ABILITY_CLOSE = 835,
	IG_ABILITY_PAGE_TURN = 836,
	IG_ABILITY_ICON_DROP = 838,
	IG_CHARACTER_INFO_OPEN = 839,
	IG_CHARACTER_INFO_CLOSE = 840,
	IG_CHARACTER_INFO_TAB = 841,
	IG_QUEST_LOG_OPEN = 844,
	IG_QUEST_LOG_CLOSE = 845,
	IG_QUEST_LOG_ABANDON_QUEST = 846,
	IG_MAINMENU_OPEN = 850,
	IG_MAINMENU_CLOSE = 851,
	IG_MAINMENU_OPTION = 852,
	IG_MAINMENU_LOGOUT = 853,
	IG_MAINMENU_QUIT = 854,
	IG_MAINMENU_CONTINUE = 855,
	IG_MAINMENU_OPTION_CHECKBOX_ON = 856,
	IG_MAINMENU_OPTION_CHECKBOX_OFF = 857,
	IG_MAINMENU_OPTION_FAER_TAB = 858,
	IG_INVENTORY_ROTATE_CHARACTER = 861,
	IG_BACKPACK_OPEN = 862,
	IG_BACKPACK_CLOSE = 863,
	IG_BACKPACK_COIN_SELECT = 864,
	IG_BACKPACK_COIN_OK = 865,
	IG_BACKPACK_COIN_CANCEL = 866,
	IG_CHARACTER_NPC_SELECT = 867,
	IG_CREATURE_NEUTRAL_SELECT = 871,
	IG_CREATURE_AGGRO_SELECT = 873,
	IG_QUEST_LIST_OPEN = 875,
	IG_QUEST_LIST_CLOSE = 876,
	IG_QUEST_LIST_SELECT = 877,
	IG_QUEST_LIST_COMPLETE = 878,
	IG_QUEST_CANCEL = 879,
	IG_PLAYER_INVITE = 880,
	MONEY_FRAME_OPEN = 891,
	MONEY_FRAME_CLOSE = 892,
	U_CHAT_SCROLL_BUTTON = 1115,
	PUT_DOWN_SMALL_CHAIN = 1212,
	LOOT_WINDOW_OPEN_EMPTY = 1264,
	TELL_MESSAGE = 3081,
	IG_WRITE_QUEST = 3093,
	MAP_PING = 3175,
	FISHING_REEL_IN = 3407,
	IG_PVP_UPDATE = 4574,
	AUCTION_WINDOW_OPEN = 5274,
	AUCTION_WINDOW_CLOSE = 5275,
	TUTORIAL_POPUP = 7355,
	ITEM_REPAIR = 7994,
	PVP_ENTER_QUEUE = 8458,
	PVP_THROUGH_QUEUE = 8459,
	KEY_RING_OPEN = 8938,
	KEY_RING_CLOSE = 8939,
	RAID_WARNING = 8959,
	READY_CHECK = 8960,
	JEWEL_CRAFTING_FINALIZE = 10590,
	MENU_CREDITS01 = 10763,
	MENU_CREDITS02 = 10804,
	GUILD_VAULT_OPEN = 12188,
	GUILD_VAULT_CLOSE = 12189,
	RAID_BOSS_EMOTE_WARNING = 12197,
	GUILD_BANK_OPEN_BAG = 12206,
	GS_LICH_KING = 12765,
	ALARM_CLOCK_WARNING_2 = 12867,
	ALARM_CLOCK_WARNING_3 = 12889,
	MENU_CREDITS03 = 13822,
	ACHIEVEMENT_MENU_OPEN = 13832,
	ACHIEVEMENT_MENU_CLOSE = 13833,
	BARBERSHOP_DEFAULT_ACCEPT = 13873,
	BARBERSHOP_DEFAULT_OPEN = 14148,
	GM_CHAT_WARNING = 15273,
	LFG_REWARDS = 17316,
	LFG_ROLE_CHECK = 17317,
	LFG_DENIED = 17341,
	UI_BNET_TOAST = 18019,
	ALARM_CLOCK_WARNING_1 = 18871,
	UI_POWER_AURA_GENERIC = 23287,
	UI_REFORGING_REFORGE = 23291,
	UI_AUTO_QUEST_COMPLETE = 23404,
	GS_CATACLYSM = 23640,
	MENU_CREDITS04 = 23812,
	UI_BATTLEGROUND_COUNTDOWN_TIMER = 25477,
	UI_BATTLEGROUND_COUNTDOWN_FINISHED = 25478,
	UI_TRANSMOGRIFY_UNDO = 25715,
	UI_ETHEREAL_WINDOW_OPEN = 25716,
	UI_ETHEREAL_WINDOW_CLOSE = 25717,
	UI_TRANSMOGRIFY_REDO = 25738,
	MUS_50_HEART_OF_PANDARIA_MAINTITLE = 28509,
	UI_PET_BATTLES_TRAP_READY = 28814,
	UI_EPICLOOT_TOAST = 31578,
	UI_BONUS_LOOT_ROLL_START = 31579,
	UI_BONUS_LOOT_ROLL_LOOP = 31580,
	UI_BONUS_LOOT_ROLL_END = 31581,
	UI_PET_BATTLE_START = 31584,
	UI_SCENARIO_ENDING = 31754,
	UI_SCENARIO_STAGE_END = 31757,
	MENU_CREDITS05 = 32015,
	UI_PET_BATTLE_CAMERA_MOVE_IN = 32047,
	UI_PET_BATTLE_CAMERA_MOVE_OUT = 32052,
	UI_CHALLENGES_NEW_RECORD = 33338,
	MENU_CREDITS06 = 34020,
	UI_LOSS_OF_CONTROL_START = 34468,
	UI_PET_BATTLES_PVP_THROUGH_QUEUE = 36609,
	UI_EXPERIENCE_PRESET_SELECT_CLICK = 366430,
	UI_EXPERIENCE_PRESET_OPTION_CLICK = 366431,
	UI_RAID_BOSS_WHISPER_WARNING = 37666,
	UI_DIG_SITE_COMPLETION_TOAST = 38326,
	UI_IG_STORE_PAGE_NAV_BUTTON = 39511,
	UI_IG_STORE_WINDOW_OPEN_BUTTON = 39512,
	UI_IG_STORE_WINDOW_CLOSE_BUTTON = 39513,
	UI_IG_STORE_CANCEL_BUTTON = 39514,
	UI_IG_STORE_BUY_BUTTON = 39515,
	UI_IG_STORE_CONFIRM_PURCHASE_BUTTON = 39516,
	UI_IG_STORE_PURCHASE_DELIVERED_TOAST_01 = 39517,
	MUS_60_MAIN_TITLE = 40169,
	UI_GARRISON_MISSION_COMPLETE_ENCOUNTER_FAIL = 43501,
	UI_GARRISON_MISSION_COMPLETE_MISSION_SUCCESS = 43502,
	UI_GARRISON_MISSION_COMPLETE_MISSION_FAIL_STINGER = 43503,
	UI_GARRISON_MISSION_THREAT_COUNTERED = 43505,
	UI_GARRISON_MISSION_100_PERCENT_CHANCE_REACHED_NOT_USED = 43507,
	UI_QUEST_ROLLING_FORWARD_01 = 43936,
	UI_BAG_SORTING_01 = 43937,
	UI_TOYBOX_TABS = 43938,
	UI_GARRISON_TOAST_INVASION_ALERT = 44292,
	UI_GARRISON_TOAST_MISSION_COMPLETE = 44294,
	UI_GARRISON_TOAST_BUILDING_COMPLETE = 44295,
	UI_GARRISON_TOAST_FOLLOWER_GAINED = 44296,
	UI_GARRISON_NAV_TABS = 44297,
	UI_GARRISON_GARRISON_REPORT_OPEN = 44298,
	UI_GARRISON_GARRISON_REPORT_CLOSE = 44299,
	UI_GARRISON_ARCHITECT_TABLE_OPEN = 44300,
	UI_GARRISON_ARCHITECT_TABLE_CLOSE = 44301,
	UI_GARRISON_ARCHITECT_TABLE_UPGRADE = 44302,
	UI_GARRISON_ARCHITECT_TABLE_UPGRADE_CANCEL = 44304,
	UI_GARRISON_ARCHITECT_TABLE_UPGRADE_START = 44305,
	UI_GARRISON_ARCHITECT_TABLE_PLOT_SELECT = 44306,
	UI_GARRISON_ARCHITECT_TABLE_BUILDING_SELECT = 44307,
	UI_GARRISON_ARCHITECT_TABLE_BUILDING_PLACEMENT = 44308,
	UI_GARRISON_COMMAND_TABLE_OPEN = 44311,
	UI_GARRISON_COMMAND_TABLE_CLOSE = 44312,
	UI_GARRISON_COMMAND_TABLE_MISSION_CLOSE = 44313,
	UI_GARRISON_COMMAND_TABLE_NAV_NEXT = 44314,
	UI_GARRISON_COMMAND_TABLE_SELECT_MISSION = 44315,
	UI_GARRISON_COMMAND_TABLE_SELECT_FOLLOWER = 44316,
	UI_GARRISON_COMMAND_TABLE_FOLLOWER_ABILITY_OPEN = 44317,
	UI_GARRISON_COMMAND_TABLE_FOLLOWER_ABILITY_CLOSE = 44318,
	UI_GARRISON_COMMAND_TABLE_ASSIGN_FOLLOWER = 44319,
	UI_GARRISON_COMMAND_TABLE_UNASSIGN_FOLLOWER = 44320,
	UI_GARRISON_COMMAND_TABLE_SLOT_CHAMPION = 72546,
	UI_GARRISON_COMMAND_TABLE_SLOT_TROOP = 72547,
	UI_GARRISON_COMMAND_TABLE_REDUCED_SUCCESS_CHANCE = 44321,
	UI_GARRISON_COMMAND_TABLE_100_SUCCESS = 44322,
	UI_GARRISON_COMMAND_TABLE_MISSION_START = 44323,
	UI_GARRISON_COMMAND_TABLE_VIEW_MISSION_REPORT = 44324,
	UI_GARRISON_COMMAND_TABLE_MISSION_SUCCESS_STINGER = 44330,
	UI_GARRISON_COMMAND_TABLE_CHEST_UNLOCK = 44331,
	UI_GARRISON_COMMAND_TABLE_CHEST_UNLOCK_GOLD_SUCCESS = 44332,
	UI_GARRISON_MONUMENTS_OPEN = 44344,
	UI_BONUS_EVENT_SYSTEM_VIGNETTES = 45142,
	UI_GARRISON_COMMAND_TABLE_FOLLOWER_LEVEL_UP = 46893,
	UI_GARRISON_ARCHITECT_TABLE_BUILDING_PLACEMENT_ERROR = 47355,
	UI_GARRISON_MONUMENTS_CLOSE = 47373,
	MUS_1_0_MAINTITLE_ORIGINAL = 47598,
	UI_GROUP_FINDER_RECEIVE_APPLICATION = 47615,
	UI_GARRISON_MISSION_ENCOUNTER_ANIMATION_GENERIC = 47704,
	UI_GARRISON_START_WORK_ORDER = 47972,
	UI_GARRISON_SHIPMENTS_WINDOW_OPEN = 48191,
	UI_GARRISON_SHIPMENTS_WINDOW_CLOSE = 48192,
	UI_GARRISON_MONUMENTS_NAV = 48942,
	UI_RAID_BOSS_DEFEATED = 50111,
	UI_PERSONAL_LOOT_BANNER = 50893,
	UI_GARRISON_FOLLOWER_LEARN_TRAIT = 51324,
	UI_GARRISON_SHIPYARD_PLACE_CARRIER = 51385,
	UI_GARRISON_SHIPYARD_PLACE_GALLEON = 51387,
	UI_GARRISON_SHIPYARD_PLACE_DREADNOUGHT = 51388,
	UI_GARRISON_SHIPYARD_PLACE_SUBMARINE = 51389,
	UI_GARRISON_SHIPYARD_PLACE_LANDING_CRAFT = 51390,
	UI_GARRISON_SHIPYARD_START_MISSION = 51401,
	UI_RAID_LOOT_TOAST_LESSER_ITEM_WON = 51402,
	UI_WARFORGED_ITEM_LOOT_TOAST = 51561,
	UI_GARRISON_COMMAND_TABLE_INCREASED_SUCCESS_CHANCE = 51570,
	UI_GARRISON_SHIPYARD_DECOMISSION_SHIP = 51871,
	UI_70_ARTIFACT_FORGE_TRAIT_FIRST_TRAIT = 54126,
	UI_70_ARTIFACT_FORGE_RELIC_PLACE = 54128,
	UI_70_ARTIFACT_FORGE_APPEARANCE_COLOR_SELECT = 54130,
	UI_70_ARTIFACT_FORGE_APPEARANCE_LOCKED = 54131,
	UI_70_ARTIFACT_FORGE_APPEARANCE_APPEARANCE_CHANGE = 54132,
	UI_70_ARTIFACT_FORGE_TOAST_TRAIT_AVAILABLE = 54133,
	UI_70_ARTIFACT_FORGE_APPEARANCE_APPEARANCE_UNLOCK = 54139,
	UI_70_ARTIFACT_FORGE_TRAIT_GOLD_TRAIT = 54125,
	UI_72_ARTIFACT_FORGE_FINAL_TRAIT_UNLOCKED = 83682,
	UI_70_ARTIFACT_FORGE_TRAIT_FINALRANK = 54127,
	UI_70_ARTIFACT_FORGE_TRAIT_RANKUP = 54129,
	MUS_70_MAIN_TITLE = 56353,
	MENU_CREDITS07 = 56354,
	UI_TRANSMOG_ITEM_CLICK = 62538,
	UI_TRANSMOG_PAGE_TURN = 62539,
	UI_TRANSMOG_GEAR_SLOT_CLICK = 62540,
	UI_TRANSMOG_REVERTING_GEAR_SLOT = 62541,
	UI_TRANSMOG_APPLY = 62542,
	UI_TRANSMOG_CLOSE_WINDOW = 62543,
	UI_TRANSMOG_OPEN_WINDOW = 62544,
	UI_TRANSMOG_APPLY_V2 = 329324,
	UI_TRANSMOG_CATEGORIES_CLICK = 329328,
	UI_LEGENDARY_LOOT_TOAST = 63971,
	UI_STORE_UNWRAP = 64329,
	UI_MISSION_200_PERCENT = 72548,
	UI_MISSION_MAP_ZOOM = 72549,
	UI_70_BOOST_THANKSFORPLAYING_SMALLER = 72978,
	UI_70_BOOST_THANKSFORPLAYING = 72977,
	UI_WORLDQUEST_START = 73275,
	UI_WORLDQUEST_MAP_SELECT = 73276,
	UI_WORLDQUEST_COMPLETE = 73277,
	UI_ORDERHALL_TALENT_SELECT = 73279,
	UI_ORDERHALL_TITAN_MAJOR_TALENT_SELECT = 146819,
	UI_ORDERHALL_TITAN_MINOR_TALENT_SELECT = 146821,
	UI_ORDERHALL_CYPHER_RESEARCH_COMPLETE = 193459,
	UI_ORDERHALL_DRAGONSCALE_EXPEDITION_RESEARCH_COMPLETE = 210036,
	UI_ORDERHALL_TALENT_READY_TOAST = 73280,
	UI_ORDERHALL_TALENT_READY_CHECK = 73281,
	UI_ORDERHALL_TALENT_NUKE_FROM_ORBIT = 73282,
	UI_ORDERHALL_TALENT_WINDOW_OPEN = 73914,
	UI_ORDERHALL_TALENT_WINDOW_CLOSE = 73915,
	UI_PROFESSIONS_WINDOW_OPEN = 73917,
	UI_PROFESSIONS_WINDOW_CLOSE = 73918,
	UI_PROFESSIONS_NEW_RECIPE_LEARNED_TOAST = 73919,
	UI_70_CHALLENGE_MODE_SOCKET_PAGE_OPEN = 74421,
	UI_70_CHALLENGE_MODE_SOCKET_PAGE_CLOSE = 74423,
	UI_70_CHALLENGE_MODE_SOCKET_PAGE_SOCKET = 74431,
	UI_70_CHALLENGE_MODE_SOCKET_PAGE_ACTIVATE_BUTTON = 74432,
	UI_70_CHALLENGE_MODE_KEYSTONE_UPGRADE = 74437,
	UI_70_CHALLENGE_MODE_NEW_RECORD = 74438,
	UI_70_CHALLENGE_MODE_SOCKET_PAGE_REMOVE_KEYSTONE = 74525,
	UI_70_CHALLENGE_MODE_COMPLETE_NO_UPGRADE = 74526,
	UI_MISSION_SUCCESS_CHEERS = 74702,
	UI_PVP_HONOR_PRESTIGE_OPEN_WINDOW = 76995,
	UI_PVP_HONOR_PRESTIGE_WINDOW_CLOSE = 77002,
	UI_PVP_HONOR_PRESTIGE_RANK_UP = 77003,
	UI_71_SOCIAL_QUEUEING_TOAST = 79739,
	UI_72_ARTIFACT_FORGE_ACTIVATE_FINAL_TIER = 83681,
	UI_72_BUILDINGS_CONTRIBUTE_POWER_MENU_CLICK = 84240,
	UI_72_BUILDING_CONTRIBUTION_TABLE_OPEN = 84368,
	UI_72_BUILDINGS_CONTRIBUTION_TABLE_CLOSE = 84369,
	UI_72_BUILDINGS_CONTRIBUTE_RESOURCES = 84378,
	UI_72_ARTIFACT_FORGE_FINAL_TRAIT_REFUND_START = 83684,
	UI_72_ARTIFACT_FORGE_FINAL_TRAIT_REFUND_LOOP = 83685,
	UI_73_ARTIFACT_RELICS_TRAIT_SELECT_AND_REVEAL = 89685,
	UI_73_ARTIFACT_RELICS_TRAIT_SELECT_ONLY = 89686,
	UI_73_ARTIFACT_RELICS_TRAIT_REVEAL_ONLY = 90080,
	PUT_DOWN_GEMS = 1204,
	PICK_UP_GEMS = 1221,
	UI_73_ARTIFACT_OVERLOADED_HIGHEST = 97301,
	UI_73_ARTIFACT_OVERLOADED_HIGH = 97471,
	UI_73_ARTIFACT_OVERLOADED_MEDIUM = 97470,
	UI_73_ARTIFACT_OVERLOADED_LOW = 97469,
	UI_73_ARTIFACT_OVERLOADED_ORB_HIGHEST = 97559,
	UI_73_ARTIFACT_OVERLOADED_ORB_HIGH = 97558,
	UI_73_ARTIFACT_OVERLOADED_ORB_MEDIUM = 97557,
	UI_73_ARTIFACT_OVERLOADED_ORB_LOW = 97556,
	UI_73_ARTIFACT_OVERLOADED_ORB_IMPACT_MEDIUM = 97597,
	UI_73_ARTIFACT_OVERLOADED_ORB_IMPACT_LOW = 97598,
	UI_VOICECHAT_DEAFENOFF = 110990,
	UI_VOICECHAT_DEAFENON = 110989,
	UI_VOICECHAT_MUTEOFF = 110988,
	UI_VOICECHAT_MUTEON = 110987,
	UI_VOICECHAT_MUTEOTHEROFF = 111080,
	UI_VOICECHAT_MUTEOTHERON = 111081,
	UI_VOICECHAT_MEMBERLEAVECHANNEL = 110986,
	UI_VOICECHAT_MEMBERJOINCHANNEL = 110985,
	UI_VOICECHAT_STOPTALK = 110984,
	UI_VOICECHAT_TALKSTART = 110983,
	UI_VOICECHAT_LEAVECHANNEL = 110982,
	UI_VOICECHAT_JOINCHANNEL = 110981,
	UI_VOICECHAT_TTSACTIVITY = 182875,
	UI_VOICECHAT_TTSMESSAGE = 182876,
	MUS_80_MAIN_TITLE = 113559,
	MENU_CREDITS08 = 113560,
	UI_AZERITE_EMPOWERED_ITEM_LOOT_TOAST = 118238,
	MENU_CREDITS09 = 170713,
	MUS_90_MAIN_TITLE = 170711,
	MENU_CREDITS10 = 213965,
	MENU_CREDITS11 = 320048,
	MENU_CREDITS12 = 320049,

	MUS_100_MAIN_TITLE = 213963,
	MUS_110_MAIN_TITLE = 262929,
	MUS_120_MAIN_TITLE = 325421,

	UI_80_AZERITEARMOR_SELECTBUFF = 114993,
	UI_80_AZERITEARMOR_BUFFAVAILABLE = 116657,
	UI_80_AZERITEARMOR_ROTATION_LOOP = 114994,
	UI_80_AZERITEARMOR_ROTATIONENDS = 114995,
	UI_80_AZERITEARMOR_ROTATIONENDS_FINALTRAIT = 116233,
	UI_80_AZERITEARMOR_ROTATIONENDCLICKS = 115314,
	UI_80_AZERITEARMOR_ROTATIONSTARTCLICKS = 115358,
	UI_80_AZERITEARMOR_FIRSTTIMEFLOURISH = 118264,

	UI_80_AZERITEARMOR_REFORGE_ETHEREALWINDOW_OPEN = 114990,
	UI_80_AZERITEARMOR_REFORGE_ETHEREALWINDOW_CLOSE = 114991,
	UI_80_AZERITEARMOR_REFORGE = 114992,
	UI_80_ISLANDS_AZERITECOLLECTION_START = 115003,
	UI_80_ISLANDS_AZERITECOLLECTION_LOOP = 115004,
	UI_80_ISLANDS_AZERITECOLLECTION_STOP = 115005,
	UI_80_SCRAPPING_WINDOW_CLOSE = 115487,
	UI_80_SCRAPPING_WINDOW_OPEN = 115488,
	UI_WARMODE_ACTIVATE = 118563,
	UI_WARMODE_DECTIVATE = 118564,

	UI_80_ISLANDS_TABLE_OPEN = 118610,
	UI_80_ISLANDS_TABLE_CLOSE = 118611,
	UI_80_ISLANDS_TABLE_SELECT_DIFFICULTY = 118612,
	UI_80_ISLANDS_TABLE_FIND_GROUP = 118613,
	UI_80_ISLANDS_TABLE_FIND_GROUP_PVP = 118668,
	UI_80_ISLANDS_TUTORIAL_CLOSE = 119726,

	UI_GARRISON_MISSION_COMPLETE_ENCOUNTER_CHANCE = 0, -- missing SoundKit entry!

	UI_MOUNT_SLOTEQUIPMENT = 138563,
	UI_MOUNT_SLOTEQUIPMENT_APPROVAL = 138462,

	UI_82_HEARTOFAZEROTH_LEARNESSENCE_ANIM = 131813,
	UI_82_HEARTOFAZEROTH_LEARNESSENCE_ANIM_RANK4 = 137377,
	UI_82_HEARTOFAZEROTH_WINDOW_OPEN = 131805,
	UI_82_HEARTOFAZEROTH_WINDOW_CLOSE = 131806,
	UI_82_HEARTOFAZEROTH_WINDOW_LOOP = 131796,
	UI_82_HEARTOFAZEROTH_SELECTESSENCE = 131808,
	UI_82_HEARTOFAZEROTH_SLOTESSENCE = 131809,
	UI_82_HEARTOFAZEROTH_SLOTFIRSTESSENCE = 137388,
	UI_82_HEARTOFAZEROTH_SLOTMAJORESSENCE_RANK4 = 138246,
	UI_82_HEARTOFAZEROTH_NODESREVEAL = 137389,
	UI_82_HEARTOFAZEROTH_UNLOCKESSENCESLOT = 137378,
	UI_82_HEARTOFAZEROTH_UNLOCKSTAMINANODE = 137379,

	QUEST_SESSION_READY_CHECK = 139828,
	QUEST_SESSION_ACTIVATE = 139829,
	QUEST_SESSION_DECLINE = 139830,
	QUEST_SESSION_DEACTIVATE = 139831,
	QUEST_SESSION_RESYNC = 139832,
	QUEST_SESSION_NEW_MEMBER = 139833,
	QUEST_SESSION_INDIVIDUAL_ACCEPT = 141664,

	SOULBINDS_COMMIT_CONDUITS = 169047,
	SOULBINDS_CONDUIT_ADD_PENDING = 169045,
	SOULBINDS_CONDUIT_LEARNED = 169049,
	SOULBINDS_NODE_LEARNED = 169045,
	SOULBINDS_SOULBIND_SELECTED = 169040,
	SOULBINDS_ACTIVATE_SOULBIND = 169044,
	SOULBINDS_RESET_CONDUITS = 169048,
	SOULBINDS_OPEN_UI = 169007,
	SOULBINDS_CLOSE_UI = 169043,
	SOULBINDS_CONDUIT_CURSOR_BEGIN = 171290;
	SOULBINDS_CONDUIT_CURSOR_END = 171291;
	SOULBINDS_CONDUIT_PATH = 171367;

	RAF_RECRUIT_REWARD_CLAIM = 140570,

	NZOTH_EYE_SQUISH = 146824,

	UI_CORRUPTED_ITEM_LOOT_TOAST = 147833,

	UI_CONTAINER_ITEM_OPEN = 143054,

	UI_COUNTDOWN_BAR_STATE_STARTS = 158958,
	UI_COUNTDOWN_BAR_STATE_FINISHED = 158959,
	UI_COUNTDOWN_MEDIUM_NUMBER_FINISHED = 158960,
	UI_COUNTDOWN_TIMER = 158565,
	UI_COUNTDOWN_FINISHED = 158566,

	UI_ADVENTURES_AURA_APPLY = 165942,
	UI_ADVENTURES_AURA_REMOVE = 165943,
	UI_ADVENTURES_DEATH_FRIENDLY = 165950,
	UI_ADVENTURES_DEATH_ENEMY = 165951,
	UI_ADVENTURES_DAMAGE_SWEETENER_MEDIUM = 165960,
	UI_ADVENTURES_DAMAGE_SWEETENER_LARGE = 165961,
	UI_ADVENTURES_ADVENTURER_SELECTED = 165964,
	UI_ADVENTURES_ADVENTURER_SLOTTED = 165965,
	UI_ADVENTURES_ADVENTURER_UNSLOTTED = 165966,
	UI_ADVENTURES_FAST_FORWARD_ACTIVATED = 165967,
	UI_ADVENTURES_FAST_FORWARD_DEACTIVATED = 165968,
	UI_ADVENTURES_ADVENTURE_SUCCESS_NIGHTFAE = 165969,
	UI_ADVENTURES_ADVENTURE_SUCCESS_KYRIAN = 165970,
	UI_ADVENTURES_ADVENTURE_SUCCESS_NECROLORD = 165972,
	UI_ADVENTURES_ADVENTURE_SUCCESS_VENTHYR = 165973,
	UI_ADVENTURES_ADVENTURE_SUCCESS_COMPLETE = 165974,
	UI_ADVENTURES_ADVENTURE_FAILURE_PARTIAL = 165975,
	UI_ADVENTURES_ADVENTURE_FAILURE_COMPLETE = 165976,
	UI_ADVENTURES_DEFENSIVE_SWEETENER = 166780,
	UI_ADVENTURES_FINAL_DEATH = 166781,
	UI_ADVENTURES_ADVENTURER_LEVEL_UP = 167127,
	UI_ADVENTURES_HEAL_FOLLOWER = 169288,

	UI_RUNECARVING_OPEN_MAIN_WINDOW = 166314,
	UI_RUNECARVING_MAIN_WINDOW_OPEN_LOOP = 166306,
	UI_RUNECARVING_SELECT_ITEM = 166311,
	UI_RUNECARVING_ITEM_SELECTED_LOOP = 166316,
	UI_RUNECARVING_OPEN_SELECTION_SUB_WINDOW = 166313,
	UI_RUNECARVING_SELECT_LEGENDARY_POWER = 166310,
	UI_RUNECARVING_POWER_SELECTED_LOOP = 166312,
	UI_RUNECARVING_SELECT_UPPER_RUNE = 166308,
	UI_RUNECARVING_UPPER_RUNE_SELECTED_LOOP = 166307,
	UI_RUNECARVING_SELECT_LOWER_RUNE = 166309,
	UI_RUNECARVING_LOWER_RUNE_SELECTED_LOOP = 166315,
	UI_RUNECARVING_CREATE_START = 166317,
	UI_RUNECARVING_CREATE_COMPLETE = 166318,
	UI_RUNECARVING_UPGRADE_START = 166339,
	UI_RUNECARVING_UPGRADE_COMPLETE = 166342,
	UI_RUNECARVING_CLOSE_MAIN_WINDOW = 168065,

	UI_CHROMIE_TIME_SELECT_EXPANSION = 167517,
	UI_PLAYER_CHOICE_JAILERS_TOWER_HIDE_POWERS = 168444,
	UI_PLAYER_CHOICE_JAILERS_TOWER_SHOW_POWERS = 168445,
	UI_PLAYER_CHOICE_JAILERS_TOWER_FADEOUT_POWERS_NOT_PICKED = 168458,
	UI_PLAYER_CHOICE_CYPHER_HIDE_POWERS = 193673,
	UI_PLAYER_CHOICE_CYPHER_SHOW_POWERS = 193672,
	UI_PLAYER_CHOICE_CYPHER_POWER = 193471,
	UI_MAW_BUFFS_ANIMA_POWERS_BUTTON = 168443,
	UI_PLAYER_CHOICE_JAILERS_TOWER_REROLL_POWERS = 183166,
	UI_PLAYER_CHOICE_GENERIC_HIDE_POWERS = 216034,
	UI_PLAYER_CHOICE_GENERIC_SHOW_POWERS = 216035,
	UI_PLAYER_CHOICE_GENERIC_POWER = 216027,

	UI_TORGHAST_WAYFINDER_OPEN_UI = 168446,
	UI_TORGHAST_WAYFINDER_SELECT_DIFFICULTY = 170723,
	UI_TORGHAST_WAYFINDER_OPEN_PORTAL = 168449,
	UI_TORGHAST_WAYFINDER_CLOSE_UI = 168453,
	UI_TORGHAST_WAYFINDER_PAGING_CLICK = 168457,

	UI_WEEKLY_REWARD_OPEN_WINDOW = 169062,
	UI_WEEKLY_REWARD_CLOSE_WINDOW = 169262,
	UI_WEEKLY_REWARD_CLICK_REWARD = 169263,
	UI_WEEKLY_REWARD_SELECT_REWARD = 169264,
	UI_WEEKLY_REWARD_CONFIRMED_REWARD = 169265,

	UI_MAP_WAYPOINT_BUTTON_CLICK_ON = 170266,
	UI_MAP_WAYPOINT_BUTTON_CLICK_OFF = 171360,
	UI_MAP_WAYPOINT_CLICK_TO_PLACE = 170269,
	UI_MAP_WAYPOINT_SUPER_TRACK_ON = 170270,
	UI_MAP_WAYPOINT_SUPER_TRACK_OFF = 171361,
	UI_MAP_WAYPOINT_CHAT_SHARE = 170271,
	UI_MAP_WAYPOINT_CONTROL_CLICK = 170272,
	UI_MAP_WAYPOINT_REMOVE = 170273,

	UI_JOURNEYS_EXPAND_HEADER = 170565,
	UI_JOURNEYS_COLLAPSE_HEADER = 170566,
	UI_JOURNEYS_OPEN_LORE_BOOK = 170567,
	UI_JOURNEYS_CLOSE_LORE_BOOK = 170568,

	REPORT_SCREENSHOT_CAMERA = 230810,

	-- Rename this to UI_9_0_CRAFTING_CLICK_CRAFTING_REAGENT_SLOT?
	UI_9_0_CRAFTING_CLICK_OPTIONAL_REAGENT_SLOT = 170559,
	UI_9_0_CRAFTING_CLICK_MAT_TO_SLOT = 170562,
	UI_9_0_CRAFTING_RIGHT_CLICK_REMOVE_REAGENT = 170563,
	UI_9_0_CRAFTING_CLOSE_REAGENT_WINDOW = 170564,

	UI_COVENANT_CHOICE_CLOSE = 170824,
	UI_COVENANT_CHOICE_MOUSE_OVER_COVENANT = 170825,
	UI_COVENANT_CHOICE_CLICK_BACK_BUTTON = 170827,
	UI_COVENANT_CHOICE_CONFIRM_COVENANT = 170830,

	UI_COVENANT_CHOICE_CELEBRATION_ANIMATION_MALDRAXXUS = 170833,
	UI_COVENANT_CHOICE_CELEBRATION_ANIMATION_REVENDRETH = 171876,
	UI_COVENANT_CHOICE_CELEBRATION_ANIMATION_BASTION = 171877,
	UI_COVENANT_CHOICE_CELEBRATION_ANIMATION_ARDENWEALD = 171878,

    UI_COVENANT_CALLINGS_CLICK_ON_QUEST = 170581,
    UI_GARRISON_9_0_OPEN_LANDING_PAGE = 170570,
    UI_GARRISON_9_0_CLOSE_LANDING_PAGE = 172434,
	UI_GARRISON_COMMAND_TABLE_SELECT_FOLLOWER_9_0 = 171313,

	UI_9_0_COVENANT_ABILITY_ABILITY_BUTTON_APPEARS = 171199,
	UI_9_0_COVENANT_ABILITY_ABILITY_BUTTON_PLACED_MALDRAXXUS = 171202,
	UI_9_0_COVENANT_ABILITY_ABILITY_BUTTON_PLACED_BASTION = 171200,
	UI_9_0_COVENANT_ABILITY_ABILITY_BUTTON_PLACED_REVENDRETH = 171201,
	UI_9_0_COVENANT_ABILITY_ABILITY_BUTTON_PLACED_ARDENWEALD = 171203,

	UI_COVENANT_SANCTUM_OPEN_WINDOW = 170882,
	UI_COVENANT_SANCTUM_CLOSE_WINDOW = 170883,
	UI_COVENANT_SANCTUM_UNLOCK_UPGRADE = 170886,
	UI_COVENANT_SANCTUM_TAB_CLICK = 170887,
	UI_COVENANT_SANCTUM_RENOWN_MAX_KYRIAN = 170888,
	UI_COVENANT_SANCTUM_RENOWN_MAX_VENTHYR = 172361,
	UI_COVENANT_SANCTUM_RENOWN_MAX_NIGHTFAE = 172362,
	UI_COVENANT_SANCTUM_RENOWN_MAX_NECROLORD = 172363,

	UI_COVENANT_RENOWN_OPEN_WINDOW = 175320,
	UI_COVENANT_RENOWN_CLOSE_WINDOW = 175321,
	UI_COVENANT_RENOWN_SLIDE_STOP = 175323,
	UI_COVENANT_RENOWN_SLIDE_LOOP = 175328,
	UI_COVENANT_RENOWN_SLIDE_START = 175322,

	UI_COVENANT_ANIMA_DIVERSION_OPEN = 170871,
	UI_COVENANT_ANIMA_DIVERSION_CLOSE = 170872,
	UI_COVENANT_ANIMA_DIVERSION_CLICK_CHANNEL_BUTTON = 170874,
	UI_9_0_ANIMA_DIVERSION_ARDENWEALD_CONFIRM_CHANNEL = 170875,
	UI_9_0_ANIMA_DIVERSION_BASTION_CONFIRM_CHANNEL = 173655,
	UI_9_0_ANIMA_DIVERSION_MALDRAXXUS_CONFIRM_CHANNEL = 173656,
	UI_9_0_ANIMA_DIVERSION_REVENDRETH_CONFIRM_CHANNEL = 173657,
	UI_COVENANT_ANIMA_DIVERSION_CLICK_REINFORCE_BUTTON = 170878,
	UI_COVENANT_ANIMA_DIVERSION_CONFIRM_REINFORCE = 170879,
	UI_9_0_ANIMA_DIVERSION_GENERAL_EXIT = 173619,

	UI_90_BLACKSMITHING_TREECLICK = 173751,
	UI_90_BLACKSMITHING_TREEITEMCLICK = 173752,

	UI_ITEM_UPGRADE_UI_ITEM_UPGRADED = 187624,
	UI_ITEM_UPGRADE_UI_ITEM_UPGRADED_RARE = 187607,
	UI_ITEM_UPGRADE_UI_ITEM_UPGRADED_EPIC = 187610,

	UI_COSMETIC_ITEM_TOAST_SHOW = 187694,

	BEHAVIORAL_NOTIFICATION_WARNING = 188250,
	BEHAVIORAL_NOTIFICATION_TY = 188252,

	UI_EXPANSION_LANDING_PAGE_OPEN = 44298,
	UI_EXPANSION_LANDING_PAGE_CLOSE = 44299,

	UI_MAJOR_FACTION_RENOWN_OPEN_WINDOW = 175320,
	UI_MAJOR_FACTION_RENOWN_CLOSE_WINDOW = 175321,
	UI_MAJOR_FACTION_RENOWN_SLIDE_STOP = 213210,
	UI_MAJOR_FACTION_RENOWN_SLIDE_LOOP = 175328,
	UI_MAJOR_FACTION_RENOWN_SLIDE_START = 175322,

    UI_PROFESSION_SPEC_PATH_SELECT = 206505,
	UI_PROFESSION_SPEC_PATH_SPEND = 206506,
	UI_PROFESSION_SPEC_PERK_EARNED = 206507,
	UI_PROFESSION_SPEC_PATH_FINISHED = 206508,
	UI_PROFESSION_SPEC_APPLY_CHANGES = 206509,
	UI_PROFESSION_SPEC_UNDO_CHANGES = 206510,
	UI_PROFESSION_SPEC_DIAL_LOCKIN = 207714,
	UI_PROFESSION_SPEC_PIP_LOCKIN = 209664,
	UI_PROFESSION_SPEC_PIP_MAX_RANK_LOCKIN = 209665,

	UI_PROFESSION_FILTER_MENU_OPEN_CLOSE = 206496,
	UI_PROFESSION_TRACK_RECIPE_CHECKBOX = 206497,
	UI_PROFESSION_QUALITY_DIALOG_EXIT = 206499,
	UI_PROFESSION_QUALITY_DIALOG_CONFIRM = 206500,
	UI_PROFESSION_CRAFTING_RESULT_EXIT = 206501,
	UI_PROFESSION_CRAFTING_RESULT_RECRAFT = 206502,
	UI_PROFESSION_HIDE_UNOWNED_REAGENTS_CHECKBOX = 206503,
	UI_PROFESSION_USE_BEST_REAGENTS_CHECKBOX = 206504,
	UI_PROFESSION_CRAFTING_RESULT_START = 206511,
	UI_PROFESSION_CRAFTING_RESULT_QUALITY1 = 206512,
	UI_PROFESSION_CRAFTING_RESULT_QUALITY2 = 206513,
	UI_PROFESSION_CRAFTING_RESULT_QUALITY3 = 206514,
	UI_PROFESSION_CRAFTING_RESULT_QUALITY4 = 208722,
	UI_PROFESSION_CRAFTING_RESULT_QUALITY5 = 208726,
	UI_PROFESSION_CRAFTING_RESULT_CRIT = 208810,
	UI_PROFESSION_CRAFTING_EXPECTED_QUALITY1 = 206515,
	UI_PROFESSION_CRAFTING_EXPECTED_QUALITY2 = 206516,
	UI_PROFESSION_CRAFTING_EXPECTED_QUALITY3 = 206517,
	UI_PROFESSION_CRAFTING_EXPECTED_QUALITY4 = 208731,
	UI_PROFESSION_CRAFTING_EXPECTED_QUALITY5 = 208732,
	UI_PROFESSION_CRAFTING_PREVIOUS_QUALITY = 206518,

	UI_CLASS_TALENT_OPEN_WINDOW = 207757,
	UI_CLASS_TALENT_CLOSE_WINDOW = 207758,
	UI_CLASS_TALENT_TAB = 207760,
	UI_CLASS_TALENT_SPEC_ACTIVATE = 207761,
	UI_CLASS_TALENT_NODE_SPEND = 207765,
	UI_CLASS_TALENT_NODE_SPEND_MAJOR = 207763,
	UI_CLASS_TALENT_NODE_REFUND = 207762,
	UI_CLASS_TALENT_APPLY_CHANGES = 207767,
	UI_CLASS_TALENT_APPLY_COMPLETE = 212391,
	UI_CLASS_TALENT_LEARN_TALENT = 217825,

	UI_HERO_TALENTS_UNLOCKED = 283863,
	UI_HERO_TALENT_SPEC_ACTIVATE = 258817,

	UI_SOFT_TARGET_INTERACT_AVAILABLE = 206593;
	UI_SOFT_TARGET_INTERACT_NOT_AVAILABLE = 206823;

	UI_DRAGONRIDING_FULL_NODE = 201528,

	BARBERSHOP_DRAGONRIDING_OPEN = 217025,
	BARBERSHOP_DRAGONRIDING_ACCEPT = 217027,

	-- Content Tracking KITS
	CONTENT_TRACKING_START_TRACKING = 231910,
	CONTENT_TRACKING_STOP_TRACKING = 231911,
	CONTENT_TRACKING_OBJECTIVE_TRACKING_START = 231912,
	CONTENT_TRACKING_OBJECTIVE_TRACKING_END = 231914,
	CONTENT_TRACKING_ITEM_ACQUIRED_TOAST = 231913,

	-- Trading Post Sound KITS
	TRADING_POST_UI_COLLECTING_COINS = 218228,
	TRADING_POST_UI_ITEM_LOCKING = 218229,
	TRADING_POST_UI_ITEM_UNLOCKING = 218517,
	TRADING_POST_UI_ITEM_HOVER = 218934,
	TRADING_POST_UI_ITEM_SELECT = 218230,
	TRADING_POST_UI_PURCHASE_CELEBRATION = 218231,
	TRADING_POST_UI_ITEM_REFUND = 218936,
	TRADING_POST_UI_CURRENCY_TICKER = 218232,
	TRADING_POST_UI_COMPLETING_ACTIVITIES = 218233,
	TRADING_POST_UI_ACTIVITY_PROGRESSION = 218234,
	TRADING_POST_UI_ACTIVITY_PROGRESSION_STOP = 218994,
	TRADING_POST_UI_COMPLETED_ACTIVITY = 218518,
	TRADING_POST_UI_COMPLETED_ACTIVITY_TOAST = 219929,
	TRADING_POST_UI_COMPLETED_PROGRESS = 218235,
	TRADING_POST_UI_HIDE_ARMOR = 218236,
	TRADING_POST_UI_SHOW_ARMOR = 218237,
	TRADING_POST_UI_REWARD_TIER_COMPLETE = 218238,
	TRADING_POST_UI_MENU_OPEN = 218932,
	TRADING_POST_UI_MENU_CLOSE = 218933,

	SCROLLBAR_STEP = 229883,

	UI_NEED_ROLL_POSITIVE = 229319,
	UI_NEED_ROLL_NEGATIVE = 229321,
	UI_NEED_ROLL_NEUTRAL = 229322,
	UI_NEED_ROLL_ONE_HUNDRED = 230489,

	PLUNDERSTORM_COUNTDOWN1 = 241179,
	PLUNDERSTORM_COUNTDOWN2 = 241181,
	PLUNDERSTORM_COUNTDOWN3 = 241183,
	PLUNDERSTORM_COUNTDOWN4 = 241184,
	PLUNDERSTORM_COUNTDOWN_MUSIC = 243380,

	PLUNDERSTORM_QUEUE_SCREEN_MUSIC = 243378,

	UNRAVELING_SANDS_ITEM_ADDED = 247355,
	UNRAVELING_SANDS_ITEM_REMOVED = 247356,

	-- Gear Enchanting sound KITS
	ENCHANTMENT_SELECTED = 254761,
	ENCHANTMENT_ENCHANT_ANIMATION_START = 254764,

	-- Glue Screen KITS
	GLUESCREEN_INTRO = 9902,
	AMB_GLUESCREEN_HUMAN = 9903,
	AMB_GLUESCREEN_ORC = 9905,
	AMB_GLUESCREEN_TAUREN = 9906,
	AMB_GLUESCREEN_DWARF = 9907,
	AMB_GLUESCREEN_NIGHTELF = 9908,
	AMB_GLUESCREEN_UNDEAD = 9909,
	AMB_GLUESCREEN_BLOODELF = 9910,
	AMB_GLUESCREEN_DRAENEI = 9911,
	AMB_GLUESCREEN_WORGEN = 20169,
	AMB_GLUESCREEN_GOBLIN = 20170,
	AMB_GLUESCREEN_TROLL = 21136,
	AMB_GLUESCREEN_GNOME = 21137,
	AMB_GLUESCREEN_PANDAREN = 25848,
	AMB_50_GLUESCREEN_ALLIANCE = 32412,
	AMB_50_GLUESCREEN_HORDE = 32413,
	AMB_50_GLUESCREEN_PANDAREN_NEUTRAL = 32414,
	AMB_GLUESCREEN_DEATHKNIGHT = 37056,
	AMB_GLUESCREEN_WARLORDS_OF_DRAENOR = 47544,
	AMB_GLUESCREEN_DEMONHUNTER = 56352,
	AMB_GLUESCREEN_LEGION = 71535,
	AMB_GLUESCREEN_VOIDELF = 97324,
	AMB_GLUESCREEN_LIGHTFORGEDDRAENEI = 97325,
	AMB_GLUESCREEN_NIGHTBORNE = 97326,
	AMB_GLUESCREEN_HIGHMOUNTAINTAUREN = 97327,
	AMB_GLUESCREEN_BATTLE_FOR_AZEROTH = 113894,
	AMB_GLUESCREEN_MAGHARORC = 113556,
	AMB_GLUESCREEN_DARKIRONDWARF = 113557,
	AMB_GLUESCREEN_AR_ZANDALARITROLL = 127629,
	AMB_GLUESCREEN_AR_KULTIRAN = 127630,
	AMB_GLUESCREEN_AR_MECHAGNOME = 147616,
	AMB_GLUESCREEN_AR_VULPERA = 147617,
	AMB_GLUESCREEN_SHADOWLANDS = 170714,
	AMB_GLUESCREEN_DRAGONFLIGHT = 213962,
	AMB_GLUESCREEN_DRACTHYR = 217344,
	AMB_GLUESCREEN_WARBANDS_SCENE = 249945,
	AMB_GLUESCREEN_EARTHENDWARF = 257395,
	AMB_GLUESCREEN_WAR_WITHIN = 257886,
	AMB_GLUESCREEN_MIDNIGHT = 315289,
	AMB_GLUESCREEN_HARRONIR = 324303,
	AMB_GLUESCREEN_SKYBORNE = 356655,
	WOWLABS_AREA_SELECT_HOVER = 273125,
	WOWLABS_AREA_AUTO_SELECT = 273124,
	WOWLABS_AREA_CONFIRM_SELECTION = 273123,
	ACCOUNT_STORE_OPEN = 272317,
	ACCOUNT_STORE_CATEGORY_SELECT = 274968,
	ACCOUNT_STORE_PAGE_NAVIGATION = 272319,
	ACCOUNT_STORE_ITEM_HOVER = 272321,
	ACCOUNT_STORE_ITEM_SELECT = 272315,
	ACCOUNT_STORE_ITEM_PURCHASE = 272316,
	ACCOUNT_STORE_ITEM_REFUND = 274965,
	ACCOUNT_STORE_CLOSE = 272318,

	UI_EVENT_SCHEDULER_EVENT_ACTIVE = 278770,
	UI_EVENT_SCHEDULER_CHIME = 278769,

	UI_INSTANCE_ABANDON_VOTE = 297918,
	UI_CURSOR_PICKUP_OBJECT = 688,
	UI_CURSOR_DROP_OBJECT = 689,

	-- Catalog Shop sounds
	CATALOG_SHOP_OPEN_LOADING_SCREEN = 303820,
	CATALOG_SHOP_LOADING_SCREEN_LOOP = 303821,
	CATALOG_SHOP_OPEN_SHOP_AFTER_LOAD = 303822,
	CATALOG_SHOP_CLOSE_SHOP = 303823,
	CATALOG_SHOP_SELECT_NAV_MENU = 303824,
	CATALOG_SHOP_SELECT_SHOP_ITEM =	303825,
	CATALOG_SHOP_SELECT_GENERIC_UI_BUTTON = 303826,
	CATALOG_SHOP_GLOW_PULSE_ANIM_SOUND = 303827,
	CATALOG_SHOP_PURCHASE_SINGLE_ITEM =	303828,
	CATALOG_SHOP_PURCHASE_BUNDLE_ITEM = 303829,
	CATALOG_SHOP_PURCHASE_BUNDLE_LOOP = 303830,
	CATALOG_SHOP_PURCHASE_HEARTHSTEEL = 303831,
	CATALOG_SHOP_SELECT_HOUSING_CATEGORY = 303832,
	CATALOG_SHOP_SELECT_HOUSING_BACK_BUTTON = 303833,
	CATALOG_SHOP_UI_PURCHASE_CELEBRATION = 304902,
	CATALOG_SHOP_UI_PURCHASE_BUNDLE_FANFARE_START = 339650,
	CATALOG_SHOP_UI_PURCHASE_BUNDLE_FANFARE_OFFSET = 339657,
	CATALOG_SHOP_GOLD_SHIMMER_START = 306261,
	CATALOG_SHOP_GOLD_SHIMMER_LOOP = 303827,
	CATALOG_SHOP_GOLD_SHIMMER_END = 306262,
	CATALOG_SHOP_REFUND_COMPLETE = 340725,
	CATALOG_SHOP_REFUND_PROCESSING_LOOP = 340724,

	--Housing sounds
	HOUSING_PLACE_ITEM_LARGE = 286120,
	HOUSING_PLACE_ITEM_MEDIUM = 286121,
	HOUSING_PLACE_ITEM_SMALL = 286122,
	HOUSING_PLACE_ITEM_CANCEL = 315697,
	HOUSING_ROOM_ADDED = 286151,
	HOUSING_ROOM_MOVED = 288701,
	HOUSING_ROOM_RETURNED = 288702,
	HOUSING_ENTER_DECORATE_MODE = 286162,
	HOUSING_EXIT_DECORATE_MODE = 286163,
	HOUSING_PRIMARY_MENU_BUTTON = 286136,
	HOUSING_ENTER_LAYOUT_MODE = 286134,
	HOUSING_EXIT_LAYOUT_MODE = 286135,
	HOUSING_SELECT_ITEM_LARGE = 286123,
	HOUSING_SELECT_ITEM_MEDIUM = 286124,
	HOUSING_SELECT_ITEM_SMALL = 286125,
	HOUSING_INVALID_PLACEMENT = 286118,
	HOUSING_ERASE_OBJECT = 286141,

	HOUSING_CATALOG_CATEGORY_HOVER = 286129,
	HOUSING_CATALOG_CATEGORY_SELECT = 286130,
	HOUSING_CATALOG_CATEGORY_DESELECT = 286131,
	HOUSING_CATALOG_SUBCATEGORY_HOVER = 286132,
	HOUSING_CATALOG_SUBCATEGORY_SELECT = 286133,
	HOUSING_CATALOG_ENTRY_SELECT = 320424,
	HOUSING_CATALOG_COLLAPSE = 286127,
	HOUSING_CATALOG_EXPAND = 286126,

	HOUSING_DRAG_ITEM_OVER_GRID = 286117,
	HOUSING_ROTATE_ITEM = 286128,
	HOUSING_EXPERTMODE_AXIS_HOVER = 286146,
	HOUSING_EXPERTMODE_AXIS_SELECT_KEYDOWN = 286147,
	HOUSING_EXPERTMODE_AXIS_SELECT_KEYUP = 286148,
	HOUSING_EXPERTMODE_WHILE_HOLDING_AXIS = 287701,
	HOUSING_FLOOR_ADDED = 286149,
	HOUSING_VIEW_FLOOR_UP = 286155,
	HOUSING_VIEW_FLOOR_DOWN = 286154,
	HOUSING_ROOM_MOVE_SNAP = 286152,
	HOUSING_ITEM_HOVER = 286119,
	HOUSING_ADD_ROOM_HOVER = 286150,
	HOUSING_SELECT_ROOM = 286153,
	HOUSING_HOVER_PLACED_DECOR = 318028,

	HOUSING_PRIMARY_MENU_BUTTON_SHORTCUT = 304883,

	HOUSING_PRIMARY_SUB_MENU_BUTTON_TOGGLE_SHORTCUT = 304884,
	HOUSING_PRIMARY_SUB_MENU_BUTTON_TOGGLE = 304888,

	HOUSING_MARKET_ENTER_CATALOG = 325650,
	HOUSING_MARKET_CATALOG_BUNDLE_HOVER = 325655,
	HOUSING_MARKET_SELECT_BUNDLE = 325752,
	HOUSING_MARKET_SELECT_ITEM_SMALL = 325659,
	HOUSING_MARKET_SELECT_ITEM_MEDIUM = 325660,
	HOUSING_MARKET_SELECT_ITEM_LARGE = 325661,
	HOUSING_MARKET_PLACE_ITEM_SMALL = 325658,
	HOUSING_MARKET_PLACE_ITEM_MEDIUM = 325662,
	HOUSING_MARKET_PLACE_ITEM_LARGE = 325666,
	HOUSING_MARKET_MAXIMIZE_CART = 325675,
	HOUSING_MARKET_MINIMIZE_CART = 325671,
	HOUSING_MARKET_ADD_SINGLE_ITEM_TO_CART = 325683,
	HOUSING_MARKET_ADD_BUNDLE_TO_CART = 325686,
	HOUSING_MARKET_REMOVE_SINGLE_ITEM_FROM_CART = 325708,
	HOUSING_MARKET_REMOVE_ALL_ITEMS_BUTTON = 325712,
	HOUSING_MARKET_REMOVE_ALL_ITEMS_ACTION = 325710,
	HOUSING_MARKET_HIDE_ITEM = 325716,
	HOUSING_MARKET_SHOW_ITEM = 325715,
	HOUSING_MARKET_PURCHASE_BUTTON = 325719,
	HOUSING_MARKET_PURCHASE_CELEBRATION = 325723,
	HOUSING_MARKET_PURCHASE_HEARTHSTEEL = 303831,
	HOUSING_MARKET_TOPUP_FLOW_PANEL_OPEN = 334503,
	HOUSING_MARKET_TOPUP_HOVER_OPTION = 334668,
	HOUSING_MARKET_TOPUP_SELECT_OPTION = 325712,
	HOUSING_MARKET_PURCHASE_CONFIRMATION_DIALOG_BUTTON = 315369,

	HOUSING_EXPERTMODE_SUB_MENU_BUTTON_TOGGLE_SHORTCUT = 304887,
	HOUSING_EXPERTMODE_SUB_MENU_BUTTON_TOGGLE = 286137,

	HOUSING_EXPERTMODE_ITEM_SELECT = 305109,
	HOUSING_EXPERTMODE_HOUSE_SELECT = 316550,

	HOUSING_DECOR_EDIT_OPTION_TOGGLE_GRID = 286137,
	HOUSING_DECOR_EDIT_OPTION_REMOVE_ITEM = 286141;

	HOUSING_EXPERTMODE_RESET_CHANGES = 286138,

	HOUSING_CUSTOMIZE_SELECT = 305113,
	HOUSING_CUSTOMIZE_APPLY_ROOM_CHANGE = 305115,
	HOUSING_CUSTOMIZE_OPEN_COLOR_PALETTE = 305116,
	HOUSING_CUSTOMIZE_DYE_HOVER = 286144,
	HOUSING_CUSTOMIZE_DYE_SELECT = 286145,
	HOUSING_CUSTOMIZE_DYE_APPLY_CHANGED = 286142,
	HOUSING_CUSTOMIZE_DYE_APPLY_NO_CHANGE = 305118,
	HOUSING_CUSTOMIZE_DYE_CANCEL = 305119,
	HOUSING_CUSTOMIZE_SHOW_ONLY_OWNED_CLICK = 315694,

	HOUSING_MINOR_TOP_ACTION_BAR_INTERACT = 305110,

	HOUSING_SELECT_ROOM_FROM_MENU = 305123,
	HOUSING_CANCEL_ROOM_SELECTION = 305142,
	HOUSING_ROOM_ROTATE = 305120,
	HOUSING_ROOM_DELETE = 311837,
	HOUSING_LAYOUT_ZOOM_IN = 305137,
	HOUSING_LAYOUT_ZOOM_OUT = 305138,
	HOUSING_LAYOUT_SELECT_ADD_ROOM_NODE = 314203,
	HOUSING_LAYOUT_SELECT_ADD_ROOM_NODE_LOOP = 314204,

	HOUSING_ENTER_EXTERIOR_EDIT_MODE = 316461,
	HOUSING_EXIT_EXTERIOR_EDIT_MODE = 316462,

	HOUSING_SELECT_HOUSE_SMALL = 316516,
	HOUSING_SELECT_HOUSE_MEDIUM = 316519,
	HOUSING_SELECT_HOUSE_LARGE = 316520,

	HOUSING_PLACE_HOUSE_SMALL = 316522,
	HOUSING_PLACE_HOUSE_MEDIUM = 316523,
	HOUSING_PLACE_HOUSE_LARGE = 316524,
	HOUSING_PLACE_HOUSE_CANCEL = 316526,

	HOUSING_EXTERIOR_CUSTOMIZATION_DROPDOWN_CLICK = 316551,
	HOUSING_EXTERIOR_CUSTOMIZATION_DROPDOWN_SELECT_OPTION = 316553,
	HOUSING_EXTERIOR_CUSTOMIZATION_DROPDOWN_SELECT_OPTION_DOOR = 316556,
	HOUSING_EXTERIOR_CUSTOMIZATION_DROPDOWN_SELECT_OPTION_WINDOW = 316557,
	HOUSING_EXTERIOR_CUSTOMIZATION_DROPDOWN_SELECT_OPTION_ROOF_WINDOW = 316558,
	HOUSING_EXTERIOR_CUSTOMIZATION_DROPDOWN_SELECT_OPTION_CHIMNEY = 316559,
	HOUSING_EXTERIOR_CUSTOMIZATION_DROPDOWN_SELECT_OPTION_TOWER = 316560,
	HOUSING_EXTERIOR_CUSTOMIZATION_DROPDOWN_SELECT_OPTION_NONE = 316562,

	HOUSING_EXTERIOR_CUSTOMIZATION_NODE_SELECT = 316354,
	HOUSING_EXTERIOR_CUSTOMIZATION_NODE_SELECT_LOOP = 316354,

	HOUSING_DASHBOARD_OPEN = 305155,
	HOUSING_DASHBOARD_CLOSE = 305156,
	HOUSING_DASHBOARD_BUTTON_CLICK = 305157,
	HOUSING_DASHBOARD_HOUSEFINDER_CLICK = 315291,

	HOUSING_HOUSE_FINDER_NEIGHBORHOOD_HOVER = 305158,
	HOUSING_HOUSE_FINDER_NEIGHBORHOOD_SELECT = 305159,
	HOUSING_HOUSE_FINDER_PLOT_HOVER = 305158,
	HOUSING_HOUSE_FINDER_PLOT_SELECT = 305159,
	HOUSING_HOUSE_FINDER_VISIT_HOUSE_BUTTON = 305162,
	HOUSING_HOUSE_FINDER_BACK_WHILE_PLOT_SELECTED = 305164,
	HOUSING_HOUSE_FINDER_CLOSE = 305165,
	HOUSING_HOUSE_FINDER_CLEAR_BN_SEARCH = 305166,
	HOUSING_HOUSE_FINDER_REFRESH = 305167,
	HOUSING_HOUSE_FINDER_OPEN = 305157,
	HOUSING_HOUSE_FINDER_SELECT_PLOT = 305161,

	HOUSING_CORNERSTONE_FOR_SALE_OPEN = 310330,
	HOUSING_CORNERSTONE_FOR_SALE_CLOSE = 310331,
	HOUSING_CORNERSTONE_FOR_SALE_BUY = 310332,
	HOUSING_CORNERSTONE_FOR_SALE_BUY_CONFIRM = 310335,
	HOUSING_CORNERSTONE_FOR_SALE_BUY_CANCEL = 310336,
	HOUSING_CORNERSTONE_MOVE = 310362,
	HOUSING_CORNERSTONE_MOVE_CANCEL = 310336,
	HOUSING_CORNERSTONE_OWNED_OPEN = 310348,
	HOUSING_CORNERSTONE_OWNED_CLOSE = 310349,
	HOUSING_CORNERSTONE_OWNED_CUSTOMER_SUPPORT = 310352,
	HOUSING_CORNERSTONE_BUTTONS = 315369,

	HOUSING_BUY_BANNER = 286113,

	HOUSING_ITEM_ACQUIRED = 317872,

	HOUSING_SETTINGS_SAVE_BUTTON = 314197,
	HOUSING_SETTINGS_TOGGLE_CHECKBOX = 314198,
	HOUSING_SETTINGS_RELINQUISH_BUTTON = 314199,
	HOUSING_SETTINGS_RELINQUISH_BUTTON_CANCEL = 314200,
	HOUSING_SETTINGS_RELINQUISH_BUTTON_CONFIRMATION = 314201,
	HOUSING_SETTINGS_OPEN_MENU = 315374,
	HOUSING_SETTINGS_CLOSE_MENU = 315376,

	HOUSING_CREATE_NEIGHBORHOOD_GUILD_OPEN = 315324,
	HOUSING_CREATE_NEIGHBORHOOD_GUILD_CLOSE = 315384,
	HOUSING_CREATE_NEIGHBORHOOD_GUILD_BUTTON = 315325,
	HOUSING_CREATE_NEIGHBORHOOD_CHARTER_OPEN = 315355,
	HOUSING_CREATE_NEIGHBORHOOD_CHARTER_CLOSE = 315382,
	HOUSING_CREATE_NEIGHBORHOOD_CHARTER_CANCEL = 315357,
	HOUSING_CREATE_NEIGHBORHOOD_CHARTER_PURCHASE = 315362,
	HOUSING_CREATE_NEIGHBORHOOD_CHARTER_BUTTONS = 315369,

	HOUSING_CHARTER_OPEN = 315443,
	HOUSING_CHARTER_CLOSE = 315444,
	HOUSING_CHARTER_BUTTON = 315291,
	HOUSING_CHARTER_REQUEST_SIGN = 315452,
	HOUSING_CHARTER_REQUEST_DECLINE = 315454,
	HOUSING_CHARTER_REQUEST_OPEN = 315374,
	HOUSING_CHARTER_REQUEST_CLOSED = 315376,

	HOUSING_BULLETIN_BOARD_OPEN = 315313,
	HOUSING_BULLETIN_BOARD_CLOSE = 315316,
	HOUSING_BULLETIN_BOARD_BUTTONS = 315369,
	HOUSING_BULLETIN_BOARD_INVITE_RESIDENTS_BUTTONS = 315369,

	HOUSING_ENDEAVORS_ACTIVITY_COMPLETE = 325764,
	HOUSING_ENDEAVORS_REWARD_BAR_LOOP = 325761,
	HOUSING_ENDEAVORS_REWARD_BAR_STOP = 325759,
	HOUSING_ENDEAVORS_REWARD_BAR_COMPLETE = 325763,
	HOUSING_ENDEAVORS_REWARD_TIER_COMPLETE = 325758,
	HOUSING_ENDEAVORS_TASK_COMPLETE_TOAST = 333048,
	HOUSING_ENDEAVORS_SET_ACTIVE_ENDEAVOR = 333638,

	HOUSING_HOUSE_UPGRADES_TOGGLE_EXPERIENCE = 315301,
	HOUSING_HOUSE_UPGRADES_EXPERIENCE_GAIN_START = 315302,
	HOUSING_HOUSE_UPGRADES_EXPERIENCE_GAIN_LOOP = 315304,
	HOUSING_HOUSE_UPGRADES_EXPERIENCE_GAIN_STOP = 315305,
	HOUSING_HOUSE_UPGRADES_EXPERIENCE_FILLED = 321240,
	HOUSING_HOUSE_UPGRADES_UPGRADE_READY_TOAST = 315306,
	HOUSING_HOUSE_UPGRADES_TELEPORT_HOME = 315308,
	HOUSING_HOUSE_UPGRADES_SCROLL_START = 315299,
	HOUSING_HOUSE_UPGRADES_SCROLL_LOOP = 319193,
	HOUSING_HOUSE_UPGRADES_SCROLL_STOP = 319189,
	HOUSING_HOUSE_UPGRADES_SCROLL_CENTER_CHANGED = 319188,

	HOUSING_PLACED_DECOR_LIST_OPEN = 320137,
	HOUSING_PLACED_DECOR_LIST_CLOSE = 320138,

	HOUSING_SOCIAL_MENU_OPEN = 315374,
	HOUSING_SOCIAL_MENU_CLOSE = 315376,
	HOUSING_SOCIAL_MENU_MINIMIZE_MAXIMIZE = 333528,
	HOUSING_SOCIAL_MENU_VISIT_HOUSE = 315308,

	PHOTO_SHARING_PREVIEW_OPEN = 338530,
	PHOTO_SHARING_PREVIEW_CLOSE = 338531,

	-- Hardcore sounds
	HARDCORE_DUEL = 235207,

	TIERED_ENTRANCE_CHALLENGE_SELECT = 350185,
	TIERED_ENTRANCE_CHALLENGE_DESELECT = 350186,

	COOLDOWN_LAYOUT_MANAGER_PLACEMENT_ERROR = 356661,

	HOUSING_CUSTOMIZE_PET_HOVER = 359888,
	HOUSING_CUSTOMIZE_PET_SELECT = 359884,
	HOUSING_CUSTOMIZE_PET_APPLY = 359916,
	HOUSING_CUSTOMIZE_CANCEL = 305119,

	HOUSING_BLUEPRINTS_BUTTONS = 315369,
	HOUSING_BLUEPRINTS_IMPORT_OPEN = 315374,
	HOUSING_BLUEPRINTS_IMPORT_CLOSE = 315376,
	HOUSING_BLUEPRINTS_IMPORT_LOOP = 359661,
	HOUSING_BLUEPRINTS_IMPORT_SUCCESS = 359667,
	HOUSING_BLUEPRINTS_EXPORT_OPEN = 315374,
	HOUSING_BLUEPRINTS_EXPORT_CLOSE = 315369,
	HOUSING_BLUEPRINTS_EXPORT_LOOP = 359661,
	HOUSING_BLUEPRINTS_EXPORT_SUCCESS = 359671,
	HOUSING_BLUEPRINTS_RENAME_CLOSE = 315369,
	HOUSING_BLUEPRINTS_CONTENTLIST_CLOSE = 315369,

	-- Gamepad Sounds
	GAMEPAD_RADIAL_MENU_OPEN = 370991,
	GAMEPAD_RADIAL_MENU_HIGHLIGHT = 370996,
	GAMEPAD_RADIAL_MENU_TAB_OVER = 370999,
	GAMEPAD_RADIAL_MENU_EMOTES_OPEN = 371000,
	GAMEPAD_RADIAL_MENU_CLOSE = 371001,
	GAMEPAD_RADIAL_MENU_FOCUS = 371210,
}]==],
["SPELL_DISPLAY_BORDER_COLOR_ATLASES"] = [==[{
	[Enum.ItemQuality.Common] = "wowlabs-in-world-item-common",
	[Enum.ItemQuality.Uncommon] = "wowlabs-in-world-item-uncommon",
	[Enum.ItemQuality.Rare] = "wowlabs-in-world-item-rare",
	[Enum.ItemQuality.Epic] = "wowlabs-in-world-item-epic",
	[Enum.ItemQuality.Legendary] = "wowlabs-in-world-item-legendary"
}]==],
["SQUARE_BUTTON_TEXCOORDS"] = [==[{
	["UP"] = { 0.45312500, 0.64062500, 0.01562500, 0.20312500 };
	["DOWN"] = { 0.45312500, 0.64062500, 0.20312500, 0.01562500 };
	["LEFT"] = { 0.23437500, 0.42187500, 0.01562500, 0.20312500 };
	["RIGHT"] = { 0.42187500, 0.23437500, 0.01562500, 0.20312500 };
	["DELETE"] = { 0.01562500, 0.20312500, 0.01562500, 0.20312500 };
}]==],
["STANDARD_TOTEM_PRIORITIES"] = [==[{1, 2, 3, 4}]==],
["STATIC_CONSTANTS"] = [==[{}]==],
["STATUS_TEXT_DISPLAY_MODE"] = [==[{
	NUMERIC = "NUMERIC",
	PERCENT = "PERCENT",
	BOTH = "BOTH",
	NONE = "NONE",
}]==],
["SavedSetsUtil"] = [==[{}]==],
["ScaleControlFrameMixin"] = [==[{}]==],
["ScaleToFitFrameMixin"] = [==[{}]==],
["ScaleToFitLayoutFrameMixin"] = [==[{}]==],
["ScenarioChallengeModeAffixMixin"] = [==[{}]==],
["ScenarioObjectiveTrackerChallengeModeMixin"] = [==[{ }]==],
["ScenarioObjectiveTrackerFindGroupButtonMixin"] = [==[{ }]==],
["ScenarioObjectiveTrackerProvingGroundsMixin"] = [==[{ }]==],
["ScenarioObjectiveTrackerStageMixin"] = [==[{ }]==],
["ScenarioRewardsFrameMixin"] = [==[{ }]==],
["ScenarioSpellButtonMixin"] = [==[{ }]==],
["ScenarioTimerMixin"] = [==[{ }]==],
["ScenarioTrackerProgressBarMixin"] = [==[{ }]==],
["ScreenshotModeFrameMixin"] = [==[{}]==],
["ScriptAnimatedEffectControllerMixin"] = [==[{}]==],
["ScriptAnimatedModelSceneActorMixin"] = [==[{}]==],
["ScriptAnimatedModelSceneMixin"] = [==[{}]==],
["ScriptAnimationUtil"] = [==[{}]==],
["ScriptBenchmarkGarbageCollectorControlMixin"] = [==[{}]==],
["ScriptBenchmarkMixin"] = [==[{}]==],
["ScriptErrorsFrameMixin"] = [==[{}]==],
["ScriptErrorsFrameSecureMixin"] = [==[{}]==],
["ScriptErrorsMixin"] = [==[{}]==],
["ScriptedAnimationEffectsDebug"] = [==[{}]==],
["ScriptedAnimationEffectsUtil"] = [==[{}]==],
["ScrollBoxConstants"] = [==[{
	UpdateQueued = false,
	UpdateImmediately = true,
	NoScrollInterpolation = true,
	RetainScrollPosition = true,
	DiscardScrollPosition = false,
	AlignBegin = 0,
	AlignCenter = .5,
	AlignEnd = 1,
	AlignNearest = -1,
	ScrollBegin = MathUtil.Epsilon,
	ScrollEnd = (1 - MathUtil.Epsilon),
	StopIteration = true,
	ContinueIteration = false,
	FillExtent = 0,
}]==],
["ScrollBoxDragBehavior"] = [==[{}]==],
["ScrollBoxFactoryInitializerMixin"] = [==[{}]==],
["ScrollBoxLinearBaseViewMixin"] = [==[{}]==],
["ScrollBoxListStrideMixin"] = [==[{}]==],
["ScrollBoxSelectorMixin"] = [==[{}]==],
["ScrollBoxTextContainerMixin"] = [==[{}]==],
["ScrollBoxViewUtil"] = [==[{}]==],
["ScrollDirectionMixin"] = [==[{}]==],
["ScrollDirectionUtil"] = [==[{}]==],
["ScrollUtil"] = [==[{}]==],
["ScrollableTabsContainerMixin"] = [==[{ }]==],
["ScrollingFlatPanelMixin"] = [==[{}]==],
["ScrollingFontMixin"] = [==[{}]==],
["ScrollingMessageFrameSecureMixin"] = [==[{}]==],
["SearchBoxListElementMixin"] = [==[{}]==],
["SearchBoxListMixin"] = [==[{}]==],
["SecondsFormatter"] = [==[{}]==],
["SecondsFormatterConstants"] = [==[{
	ZeroApproximationThreshold = 0,
	ConvertToLower = true,
	DontConvertToLower = false,
	RoundUpLastUnit = true,
	DontRoundUpLastUnit = false,
	RoundUpIntervals = true,
	DontRoundUpIntervals = false,
}]==],
["SecondsFormatterMixin"] = [==[{}]==],
["SecureTypes"] = [==[{}]==],
["SelectableButtonMixin"] = [==[{}]==],
["SelectedIconButtonMixin"] = [==[{}]==],
["SelectorButtonMixin"] = [==[{}]==],
["SelectorMixin"] = [==[{}]==],
["SendMailButtonMixin"] = [==[{}]==],
["SendMailCODButtonMixin"] = [==[{}]==],
["SendMailMixin"] = [==[{}]==],
["SendMailScrollChildMixin"] = [==[{}]==],
["SendMailScrollFrameGamepadFocusAreaMixin"] = [==[{}]==],
["SequencerMixin"] = [==[{}]==],
["SettingMixin"] = [==[{}]==],
["Settings"] = [==[{
	CannotDefault = nil,
}]==],
["SettingsAdvancedQualityControlsMixin"] = [==[{}]==],
["SettingsButtonNarrationContextMixin"] = [==[{}]==],
["SettingsCategoryListHeaderMixin"] = [==[{}]==],
["SettingsCategoryMixin"] = [==[{}]==],
["SettingsCheckboxNarrationContextMixin"] = [==[{}]==],
["SettingsDropdownNarrationContextMixin"] = [==[{}]==],
["SettingsElementHierarchyMixin"] = [==[{}]==],
["SettingsExpandableSectionMixin"] = [==[{}]==],
["SettingsInbound"] = [==[{}]==],
["SettingsKeybindingPrefaceMixin"] = [==[{}]==],
["SettingsLanguageDropdownMixin"] = [==[{}]==],
["SettingsLayoutMixin"] = [==[{}]==],
["SettingsListSearchCategoryMixin"] = [==[{}]==],
["SettingsNewTagMixin"] = [==[{ }]==],
["SettingsPanelMixin"] = [==[{}]==],
["SettingsRegistrar"] = [==[{}]==],
["SettingsSearchableElementMixin"] = [==[{}]==],
["SettingsSliderNarrationContextMixin"] = [==[{}]==],
["SettingsSliderOptionsMixin"] = [==[{}]==],
["ShardTransferImminentMinimizeMixin"] = [==[{}]==],
["ShardTransferImminentMixin"] = [==[{}]==],
["SharedCollectionUtil"] = [==[{}]==],
["SharedEditBoxMixin"] = [==[{}]==],
["SharedReportFrameMixin"] = [==[{ }]==],
["ShrinkUntilTruncateFontStringMixin"] = [==[{}]==],
["SidePanelTabButtonMixin"] = [==[{ }]==],
["SimpleTooltipConstants"] = [==[{
	NoOverrideColor = nil;

	WrapText = true;
	DoNotWrapText = false;
}]==],
["SimpleTooltipRegionMixin"] = [==[{}]==],
["SkillLineSpecsUnlockedAlertFrameMixin"] = [==[{}]==],
["SkillsFrameMixin"] = [==[{}]==],
["SkillsHeaderMixin"] = [==[{}]==],
["SkillsSubHeaderToggleCollapseButtonMixin"] = [==[{}]==],
["SlashCommandUtil"] = [==[{}]==],
["SliderControlFrameMixin"] = [==[{}]==],
["SmallActionButtonMixin"] = [==[{}]==],
["SmallCatalogShopHousingCurrencyCardMixin"] = [==[{}]==],
["SmallCatalogShopProductCardMixin"] = [==[{}]==],
["SmallMoneyFrameMixin"] = [==[{}]==],
["SmoothStatusBarMixin"] = [==[{}]==],
["SocialCardPresenceHolderMixin"] = [==[{}]==],
["SocialOverrides"] = [==[{}]==],
["SocialRaidInfoMixin"] = [==[{}]==],
["SocialToastCloseButtonMixin"] = [==[{}]==],
["SocialToastMixin"] = [==[{}]==],
["SocialUIActionButtonMixin"] = [==[{}]==],
["SocialUIBattleNetBroadcastEditBoxMixin"] = [==[{}]==],
["SocialUIBattleNetBroadcastFrameMixin"] = [==[{}]==],
["SocialUIBattleNetControlsContainerMixin"] = [==[{}]==],
["SocialUIBattleNetUnavailableNoticeFrameMixin"] = [==[{}]==],
["SocialUIContactsFrameMixin"] = [==[{}]==],
["SocialUIControl"] = [==[{}]==],
["SocialUIIgnoreListEntryMixin"] = [==[{}]==],
["SocialUIIgnoreListHeaderMixin"] = [==[{}]==],
["SocialUIOnlineStatusDropdownMixin"] = [==[{}]==],
["SocialUIPersonalBattleTagDisplayMixin"] = [==[{}]==],
["SocialUIRaidInfoContentFrameMixin"] = [==[{}]==],
["SocialUIRaidInfoFrameMixin"] = [==[{}]==],
["SocialUIScrollableElementExtentPreviewerMixin"] = [==[{}]==],
["SocialUIScrollableHeaderMixin"] = [==[{}]==],
["SocialUISearchBoxMixin"] = [==[{}]==],
["SocialUISearchFilterDropdownMixin"] = [==[{}]==],
["SocialUISystemMixin"] = [==[{}]==],
["SocialUIUtil"] = [==[{}]==],
["SoftCursorBoundsMixin"] = [==[{}]==],
["SoftCursorMixin"] = [==[{}]==],
["SortUtil"] = [==[{}]==],
["SpaceToFitDirectionalLayoutMixin"] = [==[{}]==],
["SparseGridMixin"] = [==[{}]==],
["SpeechToTextMixin"] = [==[{}]==],
["Spell"] = [==[{}]==],
["SpellActivationOverlayFadeInAnimMixin"] = [==[{}]==],
["SpellActivationOverlayFadeOutAnimMixin"] = [==[{}]==],
["SpellActivationOverlayMixin"] = [==[{}]==],
["SpellActivationOverlayTextureMixin"] = [==[{}]==],
["SpellDiminishStatusTrayItemMixin"] = [==[{}]==],
["SpellDiminishStatusTrayMixin"] = [==[{}]==],
["SpellFlyoutMixin"] = [==[{}]==],
["SpellFlyoutPopupButtonMixin"] = [==[{}]==],
["SpellMixin"] = [==[{}]==],
["SpinnerMixin"] = [==[{}]==],
["SpinnerWithShadowMixin"] = [==[{}]==],
["SplashFeatureFrameMixin"] = [==[{ }]==],
["SplashFrameMixin"] = [==[{ }]==],
["SplashRightFeatureFrameMixin"] = [==[{ }]==],
["SquareExpandButtonMixin"] = [==[{}]==],
["StableExpBarMixin"] = [==[{}]==],
["StableFrameMixin"] = [==[{}]==],
["StableUtils"] = [==[{}]==],
["StackSplitMixin"] = [==[{ }]==],
["StanceBarMixin"] = [==[{}]==],
["StanceButtonMixin"] = [==[{}]==],
["StartQuestButtonMixin"] = [==[{ }]==],
["StaticModelInfo"] = [==[{}]==],
["StaticPopupDialogNarrationMixin"] = [==[{}]==],
["StaticPopupDialogs"] = [==[{}]==],
["StaticPopupElementMixin"] = [==[{}]==],
["StaticPopupItemFrameMixin"] = [==[{}]==],
["StatisticsEntryMixin"] = [==[{}]==],
["StatisticsFrameMixin"] = [==[{}]==],
["StatisticsHeaderMixin"] = [==[{}]==],
["StatisticsSubHeaderToggleCollapseButtonMixin"] = [==[{}]==],
["StatusBarOverlaySegmentMixin"] = [==[{}]==],
["StatusTrackingBarContainerAnimationMixin"] = [==[{}]==],
["StatusTrackingBarContainerMixin"] = [==[{}]==],
["StatusTrackingBarInfo"] = [==[{ }]==],
["StatusTrackingBarMixin"] = [==[{ }]==],
["StatusTrackingManagerMixin"] = [==[{ }]==],
["StatusTrayManager"] = [==[{}]==],
["StoreInterfaceUtil"] = [==[{}]==],
["StoreMicroButtonMixin"] = [==[{}]==],
["StoryHeaderMixin"] = [==[{}]==],
["StringUtil"] = [==[{}]==],
["SubtitlesFrameMixin"] = [==[{}]==],
["SubtitlesPreviewMixin"] = [==[{}]==],
["SummonButtonMixin"] = [==[{}]==],
["SuperTrackedFrameMixin"] = [==[{}]==],
["SwingTimerManagerMixin"] = [==[{}]==],
["SwingTimerMixin"] = [==[{}]==],
["SyncedAnimGroupMixin"] = [==[{}]==],
["TALENT_ACTIVATION_SPELLS"] = [==[{
	63645,
	63644,
}]==],
["TALENT_SORT_ORDER"] = [==[{
	"spec1",
	"spec2",
}]==],
["TEXT_TO_SPEECH_CHAT_TYPES"] = [==[{
	"MONSTER_SAY",
	"MONSTER_YELL",
	"MONSTER_WHISPER",
	"MONSTER_EMOTE",
	"RAID_BOSS_EMOTE",
	"RAID_BOSS_WHISPER",
	"SYSTEM",
	"EMOTE",
	"WHISPER",
	"SAY",
	"YELL",
	"PARTY_LEADER",
	"PARTY",
	"OFFICER",
	"GUILD",
	"GUILD_ACHIEVEMENT",
	"ACHIEVEMENT",
	"RAID_LEADER",
	"RAID",
	"RAID_WARNING",
	"INSTANCE_CHAT_LEADER",
	"INSTANCE_CHAT",
	"BN_WHISPER",
	"LOOT",
	"CURRENCY",
	"MONEY",
	"PING",
	"ENCOUNTER_EVENT",
}]==],
["TIMER_NUMBERS_SETS"] = [==[{}]==],
["TOOLTIP_QUEST_REWARDS_PRIORITIZE_CURRENCY_OVER_ITEM"] = [==[{
	headerText = QUEST_REWARDS,
	headerColor = NORMAL_FONT_COLOR,
	prefixBlankLineCount = 1,
	postHeaderBlankLineCount = 0,
	wrapHeaderText = true,
	prioritizeCurrencyOverItem = true,
	atLeastShowAzerite = true,
	fullItemDescription = true,
}]==],
["TOOLTIP_QUEST_REWARDS_STYLE_CALLING_REWARD"] = [==[{
	prefixBlankLineCount = 0,
	postHeaderBlankLineCount = 1,
	atLeastShowAzerite = true,
	fullItemDescription = true,
}]==],
["TOOLTIP_QUEST_REWARDS_STYLE_CONTRIBUTION"] = [==[{
	headerText = CONTRIBUTION_REWARD_TOOLTIP_TEXT,
	headerColor = NORMAL_FONT_COLOR,
	prefixBlankLineCount = 0,
	postHeaderBlankLineCount = 1,
	wrapHeaderText = false,
	fullItemDescription = true,
}]==],
["TOOLTIP_QUEST_REWARDS_STYLE_DEFAULT"] = [==[{
	headerText = QUEST_REWARDS,
	headerColor = NORMAL_FONT_COLOR,
	prefixBlankLineCount = 1,
	postHeaderBlankLineCount = 0,
	wrapHeaderText = true,
	fullItemDescription = true,
}]==],
["TOOLTIP_QUEST_REWARDS_STYLE_EMISSARY_REWARD"] = [==[{
	headerText = QUEST_REWARDS,
	headerColor = NORMAL_FONT_COLOR,
	prefixBlankLineCount = 1,
	postHeaderBlankLineCount = 0,
	wrapHeaderText = true,
	atLeastShowAzerite = true,
	fullItemDescription = true,
}]==],
["TOOLTIP_QUEST_REWARDS_STYLE_INITIATIVE_TASK"] = [==[{
	headerText = HOUSING_DASHBOARD_ADDITIONAL_REWARDS_LABEL,
	headerColor = NORMAL_FONT_COLOR,
	prefixBlankLineCount = 0,
	postHeaderBlankLineCount = 0,
	wrapHeaderText = false,
	fullItemDescription = true,
	clampFavorToCycleCap = true,
}]==],
["TOOLTIP_QUEST_REWARDS_STYLE_ISLANDS_QUEUE"] = [==[{
	headerText = ISLAND_QUEUE_REWARD_FOR_WINNING,
	headerColor = NORMAL_FONT_COLOR,
	prefixBlankLineCount = 0,
	postHeaderBlankLineCount = 1,
	wrapHeaderText = false,
	fullItemDescription = true,
}]==],
["TOOLTIP_QUEST_REWARDS_STYLE_NONE"] = [==[{
	prefixBlankLineCount = 0,
	postHeaderBlankLineCount = 0,
}]==],
["TOOLTIP_QUEST_REWARDS_STYLE_NO_HEADER"] = [==[{
	prefixBlankLineCount = 0,
	postHeaderBlankLineCount = 0,
	fullItemDescription = true,
}]==],
["TOOLTIP_QUEST_REWARDS_STYLE_PVP_BOUNTY"] = [==[{
	headerText = PVP_BOUNTY_REWARD_TITLE,
	headerColor = NORMAL_FONT_COLOR,
	prefixBlankLineCount = 0,
	postHeaderBlankLineCount = 0,
	wrapHeaderText = false,
	fullItemDescription = true,
}]==],
["TOOLTIP_QUEST_REWARDS_STYLE_QUEST_CHOICE"] = [==[{
	-- Doesn't include a header to allow individual player choice responses to set their own
	prefixBlankLineCount = 1,
	postHeaderBlankLineCount = 0,
	fullItemDescription = true,
}]==],
["TOOLTIP_QUEST_REWARDS_STYLE_WORLD_QUEST"] = [==[{
	headerText = QUEST_REWARDS,
	headerColor = NORMAL_FONT_COLOR,
	prefixBlankLineCount = 1,
	postHeaderBlankLineCount = 0,
	wrapHeaderText = true,
	fullItemDescription = true,
	showCollectionText = true,
	showFirstTimeRepRewardNotice = true,
}]==],
["TOTEM_MULTI_CAST_RECALL_SPELLS"] = [==[{
	36936,
}]==],
["TOTEM_MULTI_CAST_SUMMON_SPELLS"] = [==[{
	66842,
	66843,
	66844,
}]==],
["TTSSettingsSliderMixin"] = [==[{}]==],
["TabGroupMixin"] = [==[{}]==],
["TabSystemButtonArtMixin"] = [==[{}]==],
["TabSystemButtonMixin"] = [==[{}]==],
["TabSystemMixin"] = [==[{}]==],
["TabSystemOwnerMixin"] = [==[{}]==],
["TabSystemTrackerMixin"] = [==[{}]==],
["TableBuilderColumnMixin"] = [==[{}]==],
["TableBuilderElementMixin"] = [==[{}]==],
["TableBuilderMixin"] = [==[{}]==],
["TableUtil"] = [==[{}]==],
["TaggableObjectMixin"] = [==[{}]==],
["TalentArmorSetMixin"] = [==[{}]==],
["TalentButtonAnimUtil"] = [==[{}]==],
["TalentButtonArtMixin"] = [==[{}]==],
["TalentButtonBaseMixin"] = [==[{}]==],
["TalentButtonCapstoneTooltipMixin"] = [==[{}]==],
["TalentButtonSearchIconMixin"] = [==[{}]==],
["TalentButtonSelectExpandedDisplayMixin"] = [==[{}]==],
["TalentButtonSplitIconMixin"] = [==[{}]==],
["TalentButtonUtil"] = [==[{}]==],
["TalentCardMixin"] = [==[{}]==],
["TalentDescriptionCardMixin"] = [==[{}]==],
["TalentDisplayAnimationMixin"] = [==[{}]==],
["TalentDisplayAnimationStateControllerMixin"] = [==[{}]==],
["TalentEdgeArrowMixin"] = [==[{}]==],
["TalentEdgeBaseMixin"] = [==[{}]==],
["TalentEdgeStraightMixin"] = [==[{}]==],
["TalentFrameBaseButtonsParentMixin"] = [==[{}]==],
["TalentFrameCurrencyDisplayMixin"] = [==[{}]==],
["TalentFrameDisplayOnlyMixin"] = [==[{}]==],
["TalentFrameFixedPositionsMixin"] = [==[{}]==],
["TalentFrameGateMixin"] = [==[{}]==],
["TalentFrameGridMixin"] = [==[{}]==],
["TalentFrameHeaderMixin"] = [==[{}]==],
["TalentFrameListMixin"] = [==[{}]==],
["TalentFrameStarGridMixin"] = [==[{}]==],
["TalentFrameTreeSelectorHorizontalMixin"] = [==[{}]==],
["TalentFrameTreeSelectorMixin"] = [==[{}]==],
["TalentFrameUtil"] = [==[{}]==],
["TalentNameCardMixin"] = [==[{}]==],
["TalentRankDisplayMixin"] = [==[{ }]==],
["TalentRedButtonMixin"] = [==[{}]==],
["TalentSelectionChoiceFrameMixin"] = [==[{}]==],
["TalentSelectionChoiceMixin"] = [==[{}]==],
["TalentSubTreeHeaderMixin"] = [==[{}]==],
["TalentTreeSelectableButtonMixin"] = [==[{}]==],
["TalentUtil"] = [==[{}]==],
["TalkingHeadFrameMixin"] = [==[{}]==],
["TalkingHeadFrameModelMixin"] = [==[{}]==],
["TargetBoundComboPointBarMixin"] = [==[{}]==],
["TargetFrameAuraButtonSharedMixin"] = [==[{}]==],
["TargetFrameAuraContainerDefaults"] = [==[{
	SmallAuraSize = 17,
	LargeAuraSize = 21,

	FlowLayoutElementSpacing = 3,
	FlowLayoutLineSize = 122,
	FlowLayoutLineSpacing = 3,
	FlowLayoutPaddingBottom = 0,
	FlowLayoutPaddingLeft = 0,
	FlowLayoutPaddingRight = 0,
	FlowLayoutPaddingTop = 0,

	ConstrainedFlowLayoutLineSize = 101,
	NumConstrainedFlowLayoutLines = 0,

	ShowAuraCount = true,

	MaxBuffs = MAX_TARGET_BUFFS,
	MaxDebuffs = MAX_TARGET_DEBUFFS,

	BuffFilterString = AuraUtil.CreateFilterString(AuraUtil.AuraFilters.Helpful),
	DebuffFilterString = AuraUtil.CreateFilterString(AuraUtil.AuraFilters.Harmful, AuraUtil.AuraFilters.IncludeNameplateOnly),
}]==],
["TargetFrameBuffButtonSharedMixin"] = [==[{}]==],
["TargetFrameDebuffButtonSharedMixin"] = [==[{}]==],
["TargetFrameInstanceMixin"] = [==[{}]==],
["TargetFrameMixin"] = [==[{}]==],
["TargetFrameStatusBarMixin"] = [==[{}]==],
["TargetOfTargetMixin"] = [==[{}]==],
["TargetsVisibleWhilePlayingAnimGroupMixin"] = [==[{}]==],
["TaxiButtonTypes"] = [==[{ }]==],
["TempMaxHealthLossDividerMixin"] = [==[{}]==],
["TempMaxHealthLossMixin"] = [==[{}]==],
["TemplateInfoCacheMixin"] = [==[{}]==],
["TemplatedListElementMixin"] = [==[{}]==],
["TemplatedListMixin"] = [==[{}]==],
["TextEmoteSpeechList"] = [==[{
	"HELPME",
	"INCOMING",
	"CHARGE",
	"FLEE",
	"ATTACKMYTARGET",
	"OOM",
	"FOLLOW",
	"WAIT",
	"HEALME",
	"CHEER",
	"OPENFIRE",
	"RASP",
	"HELLO",
	"BYE",
	"NOD",
	"NO",
	"THANK",
	"WELCOME",
	"CONGRATULATE",
	"FLIRT",
	"JOKE",
	"TRAIN",
}]==],
["TextSizeManagerBase"] = [==[{}]==],
["TextStatusBarMixin"] = [==[{}]==],
["TextStatusBarSparkMixin"] = [==[{}]==],
["TextToSpeechButtonMixin"] = [==[{}]==],
["TextToSpeechCharacterSpecificButtonMixin"] = [==[{}]==],
["TextureKitConstants"] = [==[{
	SetVisibility = true;
	DoNotSetVisibility = false;

	UseAtlasSize = true;
	IgnoreAtlasSize = false;

	AddressModeClamp = 1,
	AddressModeWrap = 2,
	AddressModeAllowAssetToDetermine = 3,
}]==],
["TextureLoadingGroupMixin"] = [==[{}]==],
["TextureUtil"] = [==[{}]==],
["TieredEntranceTraitSpellMixin"] = [==[{ }]==],
["TieredEntranceTraitsContainerMixin"] = [==[{}]==],
["TieredEntranceTraitsListMixin"] = [==[{}]==],
["TimedCallbackMixin"] = [==[{}]==],
["TimerUtil"] = [==[{}]==],
["TimerunningUtil"] = [==[{}]==],
["TitleUtil"] = [==[{}]==],
["TitledPanelMixin"] = [==[{}]==],
["TokenEntryAccountWideIconMixin"] = [==[{}]==],
["TokenEntryMixin"] = [==[{}]==],
["TokenFrameMixin"] = [==[{}]==],
["TokenHeaderMixin"] = [==[{}]==],
["TokenSubHeaderMixin"] = [==[{}]==],
["TokenSubHeaderToggleCollapseButtonMixin"] = [==[{}]==],
["ToolWindowOwnerMixin"] = [==[{}]==],
["TooltipBackdropTemplateMixin"] = [==[{}]==],
["TooltipComparisonManager"] = [==[{ }]==],
["TooltipConstants"] = [==[{
	WrapText = true,
}]==],
["TooltipDataHandlerMixin"] = [==[{ }]==],
["TooltipDataProcessor"] = [==[{
	AllTypes = "ALL";
}]==],
["TooltipDataRules"] = [==[{ }]==],
["TooltipUtil"] = [==[{}]==],
["TopBannerMgr"] = [==[{}]==],
["TopBannerQueue"] = [==[{}]==],
["TopLevelParentScaleFrameMixin"] = [==[{}]==],
["TorghastGemsAnimationMixin"] = [==[{}]==],
["TotemActionBarMixin"] = [==[{ }]==],
["TotemButtonMixin"] = [==[{ }]==],
["TotemFrameMixin"] = [==[{ }]==],
["TradeFrameTradeButtonMixin"] = [==[{}]==],
["TradeItemAlertTemplateMixin"] = [==[{}]==],
["TraitUtil"] = [==[{}]==],
["TraitsCommitControlsContainerMixin"] = [==[{}]==],
["TreeDataProviderConstants"] = [==[{
	Collapsed = true,
	Uncollapsed = false,
	SetChildCollapse = true,
	RetainChildCollapse = false,
	SkipInvalidation = true,
	DoInvalidation = false,
	ExcludeCollapsed = true,
	IncludeCollapsed = false,
}]==],
["TruncatedTooltipFontStringMixin"] = [==[{}]==],
["TruncatedTooltipFontStringWrapperMixin"] = [==[{}]==],
["TutorialDragButton"] = [==[{}]==],
["TutorialHelper"] = [==[{}]==],
["TutorialMainFrameMixin"] = [==[{}]==],
["TutorialManager"] = [==[{}]==],
["TutorialPointerFrame"] = [==[{}]==],
["TutorialQuestBangGlow"] = [==[{}]==],
["TutorialQuestManagerMixin"] = [==[{}]==],
["TutorialQueue"] = [==[{}]==],
["TutorialRangeManager"] = [==[{}]==],
["TutorialStateMachineMixin"] = [==[{}]==],
["UIButtonFitToTextBehaviorMixin"] = [==[{}]==],
["UIButtonMixin"] = [==[{}]==],
["UIChildWindows"] = [==[{
	"OpenMailFrame",
	"GuildControlPopupFrame",
	"GuildMemberDetailFrame",
	"GuildInfoFrame",
	"TokenFramePopup",
	"GuildBankPopupFrame",
	"GearManagerDialog",
}]==],
["UIDropDownCustomMenuEntryMixin"] = [==[{}]==],
["UIErrorsMixin"] = [==[{}]==],
["UIExpandingButtonMixin"] = [==[{}]==],
["UIFrameManagerMixin"] = [==[{}]==],
["UIFrameManager_ManagedFrameMixin"] = [==[{}]==],
["UIMenuButtonStretchMixin"] = [==[{}]==],
["UIMenus"] = [==[{
	"DropDownList1",
	"DropDownList2",
}]==],
["UIModeManagerMixin"] = [==[{}]==],
["UIModeUtil"] = [==[{}]==],
["UIPanelButtonNoTooltipResizeToFitMixin"] = [==[{}]==],
["UIPanelCloseButtonDefaultAnchorsMixin"] = [==[{}]==],
["UIPanelCloseButtonNarrationMixin"] = [==[{}]==],
["UIPanelIconDropdownButtonMixin"] = [==[{ }]==],
["UIPanelSpellButtonFrameMixin"] = [==[{}]==],
["UIPanelWindows"] = [==[{}]==],
["UIResettableDropdownButtonMixin"] = [==[{}]==],
["UISpecialFrames"] = [==[{
	"ItemRefTooltip",
	"ColorPickerFrame",
	"FloatingPetBattleAbilityTooltip",
	"FloatingGarrisonFollowerTooltip",
	"FloatingGarrisonShipyardFollowerTooltip"
}]==],
["UIThemeContainerMixin"] = [==[{}]==],
["UIWidgetBaseButtonTemplateMixin"] = [==[{}]==],
["UIWidgetBaseEnabledFrameMixin"] = [==[{}]==],
["UIWidgetBaseScenarioHeaderTemplateMixin"] = [==[{}]==],
["UIWidgetBaseStatusBarPartitionTemplateMixin"] = [==[{}]==],
["UIWidgetBelowMinimapContainerMixin"] = [==[{}]==],
["UIWidgetCenterDisplayFrameButtonMixin"] = [==[{ }]==],
["UIWidgetCenterDisplayFrameExtraButtonMixin"] = [==[{ }]==],
["UIWidgetCenterScreenContainerMixin"] = [==[{}]==],
["UIWidgetContainerMixin"] = [==[{}]==],
["UIWidgetHorizontalWidgetContainerMixin"] = [==[{}]==],
["UIWidgetManagerMixin"] = [==[{}]==],
["UIWidgetPowerBarContainerMixin"] = [==[{}]==],
["UIWidgetTemplateBulletTextListLineMixin"] = [==[{}]==],
["UIWidgetTemplateScenarioHeaderDelvesTierFrameMixin"] = [==[{}]==],
["UIWidgetTemplateSpellDisplaySpellMixin"] = [==[{}]==],
["UIWidgetTemplateTextColumnRowColumnMixin"] = [==[{}]==],
["UIWidgetTemplateTooltipFrameMixin"] = [==[{}]==],
["UIWidgetTopCenterContainerMixin"] = [==[{}]==],
["UiMapPoint"] = [==[{}]==],
["UnitPopupAttachableFrameMixin"] = [==[{}]==],
["UnitPopupButtonBaseMixin"] = [==[{ }]==],
["UnitPopupManager"] = [==[{ }]==],
["UnitPopupMenus"] = [==[{ }]==],
["UnitPopupSharedUtil"] = [==[{ }]==],
["UnitPopupSliderMixin"] = [==[{}]==],
["UnitPopupToggleDeafenMixin"] = [==[{}]==],
["UnitPopupToggleMuteMixin"] = [==[{}]==],
["UnitPopupToggleUserMuteMixin"] = [==[{}]==],
["UnitPopupTopLevelMenuMixin"] = [==[{ }]==],
["UnitPopupVoiceMemberInfoMixin"] = [==[{}]==],
["UnitPopupVoiceMicrophoneVolumeSliderMixin"] = [==[{}]==],
["UnitPopupVoiceSpeakerVolumeSliderMixin"] = [==[{}]==],
["UnitPopupVoiceToggleButtonMixin"] = [==[{}]==],
["UnitPopupVoiceUserVolumeSliderMixin"] = [==[{}]==],
["UnitPositionFrameMixin"] = [==[{}]==],
["UnitPositionFrameUpdateSecureMixin"] = [==[{}]==],
["UserScaledElementMixin"] = [==[{}]==],
["UserScaledFrameByHeightMixin"] = [==[{}]==],
["VERTICAL_FLYOUTS"] = [==[{ [16] = true, [17] = true, [18] = true }]==],
["VIEWABLE_ACTION_BAR_PAGES"] = [==[{1, 1, 1, 1, 1, 1}]==],
["Vector2DMixin"] = [==[{}]==],
["Vector3DMixin"] = [==[{}]==],
["Vector4DMixin"] = [==[{}]==],
["VehicleSeatIndicatorButtonMixin"] = [==[{}]==],
["VehicleSeatIndicatorMixin"] = [==[{}]==],
["VerticalLayoutMixin"] = [==[{}]==],
["VisibleWhilePlayingAnimGroupMixin"] = [==[{}]==],
["VisualAlertFlashBaseMixin"] = [==[{}]==],
["VisualAlertMarchingAntsBaseMixin"] = [==[{}]==],
["VisualAlertMixin"] = [==[{}]==],
["VisualAlertTargetMixin"] = [==[{}]==],
["VisualAlertsManagerMixin"] = [==[{}]==],
["VoiceActivityManagerMixin"] = [==[{}]==],
["VoiceActivityNotificationBaseMixin"] = [==[{}]==],
["VoiceActivityVolumeMixin"] = [==[{}]==],
["VoiceChatActivateChannelPromptButtonMixin"] = [==[{}]==],
["VoiceChatActivateChannelPromptMixin"] = [==[{}]==],
["VoiceChatChannelActivatedNotificationMixin"] = [==[{}]==],
["VoiceChatDotsMixin"] = [==[{}]==],
["VoiceChatHeadsetButtonMixin"] = [==[{}]==],
["VoiceChatHeadsetMixin"] = [==[{}]==],
["VoiceChatTranscriptionButtonMixin"] = [==[{}]==],
["VoiceChatTranscriptionMixin"] = [==[{}]==],
["VoiceToggleButtonMixin"] = [==[{}]==],
["Voice_PartyChannelTypeToChatInfoType"] = [==[{
	[Enum.ChatChannelType.PrivateParty] = "PARTY",
	[Enum.ChatChannelType.PublicParty] = "INSTANCE_CHAT",
}]==],
["Voice_RaidChannelTypeToChatInfoType"] = [==[{
	[Enum.ChatChannelType.PrivateParty] = "RAID",
	[Enum.ChatChannelType.PublicParty] = "INSTANCE_CHAT",
}]==],
["WARDROBE_SETS_ITEM_QUALITY_ICON_BORDER_ATLASES"] = [==[{
	[Enum.ItemQuality.Uncommon] = "loottab-set-itemborder-green",
	[Enum.ItemQuality.Rare] = "loottab-set-itemborder-blue",
	[Enum.ItemQuality.Epic] = "loottab-set-itemborder-purple"
}]==],
["WARLOCK_PET_BONUS"] = [==[{}]==],
["WORLD_QUEST_ICONS_BY_PROFESSION"] = [==[{
	[C_TradeSkillUI.GetProfessionSkillLineID(Enum.Profession.FirstAid)] = "worldquest-icon-firstaid",
	[C_TradeSkillUI.GetProfessionSkillLineID(Enum.Profession.Blacksmithing)] = "worldquest-icon-blacksmithing",
	[C_TradeSkillUI.GetProfessionSkillLineID(Enum.Profession.Leatherworking)] = "worldquest-icon-leatherworking",
	[C_TradeSkillUI.GetProfessionSkillLineID(Enum.Profession.Alchemy)] = "worldquest-icon-alchemy",
	[C_TradeSkillUI.GetProfessionSkillLineID(Enum.Profession.Herbalism)] = "worldquest-icon-herbalism",
	[C_TradeSkillUI.GetProfessionSkillLineID(Enum.Profession.Mining)] = "worldquest-icon-mining",
	[C_TradeSkillUI.GetProfessionSkillLineID(Enum.Profession.Engineering)] = "worldquest-icon-engineering",
	[C_TradeSkillUI.GetProfessionSkillLineID(Enum.Profession.Enchanting)] = "worldquest-icon-enchanting",
	[C_TradeSkillUI.GetProfessionSkillLineID(Enum.Profession.Jewelcrafting)] = "worldquest-icon-jewelcrafting",
	[C_TradeSkillUI.GetProfessionSkillLineID(Enum.Profession.Inscription)] = "worldquest-icon-inscription",
	[C_TradeSkillUI.GetProfessionSkillLineID(Enum.Profession.Archaeology)] = "worldquest-icon-archaeology",
	[C_TradeSkillUI.GetProfessionSkillLineID(Enum.Profession.Fishing)] = "worldquest-icon-fishing",
	[C_TradeSkillUI.GetProfessionSkillLineID(Enum.Profession.Cooking)] = "worldquest-icon-cooking",
	[C_TradeSkillUI.GetProfessionSkillLineID(Enum.Profession.Tailoring)] = "worldquest-icon-tailoring",
	[C_TradeSkillUI.GetProfessionSkillLineID(Enum.Profession.Skinning)] = "worldquest-icon-skinning",
}]==],
["WORLD_QUEST_QUALITY_COLORS"] = [==[{ }]==],
["WORLD_QUEST_TYPE_ATLAS"] = [==[{
	[Enum.QuestTagType.Dungeon] = "questlog-questtypeicon-dungeon",
	[Enum.QuestTagType.Raid] = "questlog-questtypeicon-raid",
}]==],
["WORLD_QUEST_TYPE_DUNGEON_TYPES"] = [==[{
	[Enum.QuestTagType.Dungeon] = true,
	[Enum.QuestTagType.Raid] = true,
}]==],
["WORLD_RAID_MARKER_ORDER"] = [==[{}]==],
["WarbandSceneEntryMixin"] = [==[{}]==],
["WardrobeCustomSetCheckAppearancesMixin"] = [==[{ }]==],
["WardrobeCustomSetDropdownMixin"] = [==[{ }]==],
["WardrobeCustomSetEditFrameMixin"] = [==[{ }]==],
["WardrobeCustomSetManager"] = [==[{ }]==],
["WeeklyRewardMixin"] = [==[{}]==],
["WeeklyRewardsUtil"] = [==[{
	HeroicLevel = -1,
	MythicLevel = 0,
}]==],
["WideCatalogShopProductCardMixin"] = [==[{}]==],
["WidgetCenterDisplayFrameMixin"] = [==[{ }]==],
["WidgetUtil"] = [==[{}]==],
["WorldMapActionButtonMixin"] = [==[{}]==],
["WorldMapConstants"] = [==[{}]==],
["WorldMapCoordsPanelMixin"] = [==[{ }]==],
["WorldMapFloorNavigationFrameMixin"] = [==[{ }]==],
["WorldMapMixin"] = [==[{}]==],
["WorldMapNavBarButtonMixin"] = [==[{ }]==],
["WorldMapNavBarMixin"] = [==[{ }]==],
["WorldMapPOIQuantizerMixin"] = [==[{}]==],
["WorldMapSidePanelToggleMixin"] = [==[{ }]==],
["WorldMapThreatEyeMixin"] = [==[{ }]==],
["WorldMapThreatFrameMixin"] = [==[{}]==],
["WorldMapTrackingOptionsFilterCounterMixin"] = [==[{}]==],
["WorldMapTrackingPinButtonMixin"] = [==[{ }]==],
["WorldMapTutorialMixin"] = [==[{ }]==],
["WorldMapZoneTimerMixin"] = [==[{}]==],
["WowDropdownFilterBehaviorMixin"] = [==[{}]==],
["WowTrimScrollBarMixin"] = [==[{}]==],
["WrappedModelSceneMixin"] = [==[{}]==],
["ZoneAbilityFrameMixin"] = [==[{}]==],
["ZoneAbilityFrameUpdater"] = [==[{}]==],
},
texts = {
["ACTION_BAR_2_ANCHOR_POINT"] = "BOTTOM",
["ACTION_BAR_2_RELATIVE_POINT"] = "BOTTOM",
["ACTION_BAR_2_RELATIVE_TO"] = "UIParent",
["ACTION_BAR_3_ANCHOR_POINT"] = "BOTTOM",
["ACTION_BAR_3_RELATIVE_POINT"] = "BOTTOM",
["ACTION_BAR_3_RELATIVE_TO"] = "UIParent",
["ATTRIBUTE_NOOP"] = "",
["AUTOCOMPLETE_SIMPLE_FORMAT_REGEX"] = "%1$s",
["AUTOCOMPLETE_SIMPLE_REGEX"] = "(.+)",
["BAGS_ANCHOR_POINT"] = "BOTTOMLEFT",
["BAGS_ANCHOR_RELATIVE_POINT"] = "BOTTOMRIGHT",
["BAGS_ANCHOR_RELATIVE_TO"] = "MicroMenuContainer",
["BNET_CLIENT_APP"] = "App",
["BNET_CLIENT_CLNT"] = "CLNT",
["BNET_CLIENT_HEROES"] = "Hero",
["BNET_CLIENT_WOW"] = "WoW",
["CHAT_CONFIG_COMBAT_TAB_NAME"] = "CombatConfigTab",
["COLOR_FORMAT_ARGB"] = "AARRGGBB",
["COLOR_FORMAT_RGB"] = "RRGGBB",
["COLOR_FORMAT_RGBA"] = "RRGGBBAA",
["COMMUNITIES_GUILD_REWARDS_ACHIEVEMENT_ICON"] = " |TInterface\\AchievementFrame\\UI-Achievement-Guild:18:16:0:1:512:512:324:344:67:85|t ",
["COOLDOWN_VIEWER_CLASS_AND_SPEC_FORMAT"] = "%s - %s",
["DEFAULT_AURA_DURATION_FONT"] = "GameFontNormalSmall",
["DEFAULT_FULLSCREEN_STRATA"] = "FULLSCREEN_DIALOG",
["EMOTE100_TOKEN"] = "TIRED",
["EMOTE101_TOKEN"] = "VICTORY",
["EMOTE102_TOKEN"] = "WAVE",
["EMOTE103_TOKEN"] = "WELCOME",
["EMOTE104_TOKEN"] = "WHINE",
["EMOTE105_TOKEN"] = "WHISTLE",
["EMOTE106_TOKEN"] = "WORK",
["EMOTE107_TOKEN"] = "YAWN",
["EMOTE108_TOKEN"] = "BOGGLE",
["EMOTE109_TOKEN"] = "CALM",
["EMOTE10_TOKEN"] = "BLEED",
["EMOTE110_TOKEN"] = "COLD",
["EMOTE111_TOKEN"] = "COMFORT",
["EMOTE112_TOKEN"] = "CUDDLE",
["EMOTE113_TOKEN"] = "DUCK",
["EMOTE114_TOKEN"] = "INSULT",
["EMOTE115_TOKEN"] = "INTRODUCE",
["EMOTE116_TOKEN"] = "JK",
["EMOTE117_TOKEN"] = "LICK",
["EMOTE118_TOKEN"] = "LISTEN",
["EMOTE119_TOKEN"] = "LOST",
["EMOTE11_TOKEN"] = "BLINK",
["EMOTE120_TOKEN"] = "MOCK",
["EMOTE121_TOKEN"] = "PONDER",
["EMOTE122_TOKEN"] = "POUNCE",
["EMOTE123_TOKEN"] = "PRAISE",
["EMOTE124_TOKEN"] = "PURR",
["EMOTE125_TOKEN"] = "PUZZLE",
["EMOTE126_TOKEN"] = "RAISE",
["EMOTE127_TOKEN"] = "READY",
["EMOTE128_TOKEN"] = "SHIMMY",
["EMOTE129_TOKEN"] = "SHIVER",
["EMOTE12_TOKEN"] = "BLUSH",
["EMOTE130_TOKEN"] = "SHOO",
["EMOTE131_TOKEN"] = "SLAP",
["EMOTE132_TOKEN"] = "SMIRK",
["EMOTE133_TOKEN"] = "SNIFF",
["EMOTE134_TOKEN"] = "SNUB",
["EMOTE135_TOKEN"] = "SOOTHE",
["EMOTE137_TOKEN"] = "TAUNT",
["EMOTE138_TOKEN"] = "TEASE",
["EMOTE139_TOKEN"] = "THIRSTY",
["EMOTE13_TOKEN"] = "BONK",
["EMOTE140_TOKEN"] = "VETO",
["EMOTE141_TOKEN"] = "SNICKER",
["EMOTE142_TOKEN"] = "TICKLE",
["EMOTE143_TOKEN"] = "STAND",
["EMOTE144_TOKEN"] = "VIOLIN",
["EMOTE145_TOKEN"] = "SMILE",
["EMOTE146_TOKEN"] = "RASP",
["EMOTE147_TOKEN"] = "GROWL",
["EMOTE148_TOKEN"] = "BARK",
["EMOTE149_TOKEN"] = "PITY",
["EMOTE14_TOKEN"] = "BORED",
["EMOTE150_TOKEN"] = "SCARED",
["EMOTE151_TOKEN"] = "FLOP",
["EMOTE152_TOKEN"] = "LOVE",
["EMOTE153_TOKEN"] = "MOO",
["EMOTE154_TOKEN"] = "COMMEND",
["EMOTE155_TOKEN"] = "TRAIN",
["EMOTE156_TOKEN"] = "HELPME",
["EMOTE157_TOKEN"] = "INCOMING",
["EMOTE158_TOKEN"] = "OPENFIRE",
["EMOTE159_TOKEN"] = "CHARGE",
["EMOTE15_TOKEN"] = "BOUNCE",
["EMOTE160_TOKEN"] = "FLEE",
["EMOTE161_TOKEN"] = "ATTACKMYTARGET",
["EMOTE162_TOKEN"] = "OOM",
["EMOTE163_TOKEN"] = "FOLLOW",
["EMOTE164_TOKEN"] = "WAIT",
["EMOTE165_TOKEN"] = "FLIRT",
["EMOTE166_TOKEN"] = "HEALME",
["EMOTE167_TOKEN"] = "JOKE",
["EMOTE168_TOKEN"] = "WINK",
["EMOTE169_TOKEN"] = "PAT",
["EMOTE16_TOKEN"] = "BRB",
["EMOTE170_TOKEN"] = "GOLFCLAP",
["EMOTE171_TOKEN"] = "MOUNTSPECIAL",
["EMOTE17_TOKEN"] = "BOW",
["EMOTE18_TOKEN"] = "BURP",
["EMOTE19_TOKEN"] = "BYE",
["EMOTE1_TOKEN"] = "AGREE",
["EMOTE20_TOKEN"] = "CACKLE",
["EMOTE21_TOKEN"] = "CHEER",
["EMOTE22_TOKEN"] = "CHICKEN",
["EMOTE23_TOKEN"] = "CHUCKLE",
["EMOTE24_TOKEN"] = "CLAP",
["EMOTE25_TOKEN"] = "CONFUSED",
["EMOTE26_TOKEN"] = "CONGRATULATE",
["EMOTE27_TOKEN"] = "UNUSED",
["EMOTE28_TOKEN"] = "COUGH",
["EMOTE29_TOKEN"] = "COWER",
["EMOTE2_TOKEN"] = "AMAZE",
["EMOTE304_TOKEN"] = "INCOMING",
["EMOTE306_TOKEN"] = "FLEE",
["EMOTE30_TOKEN"] = "CRACK",
["EMOTE31_TOKEN"] = "CRINGE",
["EMOTE32_TOKEN"] = "CRY",
["EMOTE33_TOKEN"] = "CURIOUS",
["EMOTE34_TOKEN"] = "CURTSEY",
["EMOTE35_TOKEN"] = "DANCE",
["EMOTE368_TOKEN"] = "BLAME",
["EMOTE369_TOKEN"] = "BLANK",
["EMOTE36_TOKEN"] = "DRINK",
["EMOTE370_TOKEN"] = "BRANDISH",
["EMOTE371_TOKEN"] = "BREATH",
["EMOTE372_TOKEN"] = "DISAGREE",
["EMOTE373_TOKEN"] = "DOUBT",
["EMOTE374_TOKEN"] = "EMBARRASS",
["EMOTE375_TOKEN"] = "ENCOURAGE",
["EMOTE376_TOKEN"] = "ENEMY",
["EMOTE377_TOKEN"] = "EYEBROW",
["EMOTE37_TOKEN"] = "DROOL",
["EMOTE380_TOKEN"] = "HIGHFIVE",
["EMOTE381_TOKEN"] = "ABSENT",
["EMOTE382_TOKEN"] = "ARM",
["EMOTE383_TOKEN"] = "AWE",
["EMOTE384_TOKEN"] = "BACKPACK",
["EMOTE385_TOKEN"] = "BADFEELING",
["EMOTE386_TOKEN"] = "CHALLENGE",
["EMOTE387_TOKEN"] = "CHUG",
["EMOTE389_TOKEN"] = "DING",
["EMOTE38_TOKEN"] = "EAT",
["EMOTE390_TOKEN"] = "FACEPALM",
["EMOTE391_TOKEN"] = "FAINT",
["EMOTE392_TOKEN"] = "GO",
["EMOTE393_TOKEN"] = "GOING",
["EMOTE394_TOKEN"] = "GLOWER",
["EMOTE395_TOKEN"] = "HEADACHE",
["EMOTE396_TOKEN"] = "HICCUP",
["EMOTE398_TOKEN"] = "HISS",
["EMOTE399_TOKEN"] = "HOLDHAND",
["EMOTE39_TOKEN"] = "EYE",
["EMOTE3_TOKEN"] = "ANGRY",
["EMOTE401_TOKEN"] = "HURRY",
["EMOTE402_TOKEN"] = "IDEA",
["EMOTE403_TOKEN"] = "JEALOUS",
["EMOTE404_TOKEN"] = "LUCK",
["EMOTE405_TOKEN"] = "MAP",
["EMOTE406_TOKEN"] = "MERCY",
["EMOTE407_TOKEN"] = "MUTTER",
["EMOTE408_TOKEN"] = "NERVOUS",
["EMOTE409_TOKEN"] = "OFFER",
["EMOTE40_TOKEN"] = "FART",
["EMOTE410_TOKEN"] = "PET",
["EMOTE411_TOKEN"] = "PINCH",
["EMOTE413_TOKEN"] = "PROUD",
["EMOTE414_TOKEN"] = "PROMISE",
["EMOTE415_TOKEN"] = "PULSE",
["EMOTE416_TOKEN"] = "PUNCH",
["EMOTE417_TOKEN"] = "POUT",
["EMOTE418_TOKEN"] = "REGRET",
["EMOTE41_TOKEN"] = "FIDGET",
["EMOTE420_TOKEN"] = "REVENGE",
["EMOTE421_TOKEN"] = "ROLLEYES",
["EMOTE422_TOKEN"] = "RUFFLE",
["EMOTE423_TOKEN"] = "SAD",
["EMOTE424_TOKEN"] = "SCOFF",
["EMOTE425_TOKEN"] = "SCOLD",
["EMOTE426_TOKEN"] = "SCOWL",
["EMOTE427_TOKEN"] = "SEARCH",
["EMOTE428_TOKEN"] = "SHAKEFIST",
["EMOTE429_TOKEN"] = "SHIFTY",
["EMOTE42_TOKEN"] = "FLEX",
["EMOTE430_TOKEN"] = "SHUDDER",
["EMOTE431_TOKEN"] = "SIGNAL",
["EMOTE432_TOKEN"] = "SILENCE",
["EMOTE433_TOKEN"] = "SING",
["EMOTE434_TOKEN"] = "SMACK",
["EMOTE435_TOKEN"] = "SNEAK",
["EMOTE436_TOKEN"] = "SNEEZE",
["EMOTE437_TOKEN"] = "SNORT",
["EMOTE438_TOKEN"] = "SQUEAL",
["EMOTE43_TOKEN"] = "FROWN",
["EMOTE440_TOKEN"] = "SUSPICIOUS",
["EMOTE441_TOKEN"] = "THINK",
["EMOTE442_TOKEN"] = "TRUCE",
["EMOTE443_TOKEN"] = "TWIDDLE",
["EMOTE444_TOKEN"] = "WARN",
["EMOTE445_TOKEN"] = "SNAP",
["EMOTE446_TOKEN"] = "CHARM",
["EMOTE447_TOKEN"] = "COVEREARS",
["EMOTE448_TOKEN"] = "CROSSARMS",
["EMOTE449_TOKEN"] = "LOOK",
["EMOTE44_TOKEN"] = "GASP",
["EMOTE450_TOKEN"] = "OBJECT",
["EMOTE451_TOKEN"] = "SWEAT",
["EMOTE452_TOKEN"] = "YW",
["EMOTE453_TOKEN"] = "READ",
["EMOTE454_TOKEN"] = "FORTHEALLIANCE",
["EMOTE455_TOKEN"] = "FORTHEHORDE",
["EMOTE45_TOKEN"] = "GAZE",
["EMOTE46_TOKEN"] = "GIGGLE",
["EMOTE47_TOKEN"] = "GLARE",
["EMOTE48_TOKEN"] = "GLOAT",
["EMOTE49_TOKEN"] = "GREET",
["EMOTE4_TOKEN"] = "APOLOGIZE",
["EMOTE50_TOKEN"] = "GRIN",
["EMOTE517_TOKEN"] = "WHOA",
["EMOTE518_TOKEN"] = "OOPS",
["EMOTE51_TOKEN"] = "GROAN",
["EMOTE521_TOKEN"] = "MEOW",
["EMOTE522_TOKEN"] = "BOOP",
["EMOTE52_TOKEN"] = "GROVEL",
["EMOTE53_TOKEN"] = "GUFFAW",
["EMOTE54_TOKEN"] = "HAIL",
["EMOTE55_TOKEN"] = "HAPPY",
["EMOTE56_TOKEN"] = "HELLO",
["EMOTE57_TOKEN"] = "HUG",
["EMOTE58_TOKEN"] = "HUNGRY",
["EMOTE59_TOKEN"] = "KISS",
["EMOTE5_TOKEN"] = "APPLAUD",
["EMOTE60_TOKEN"] = "KNEEL",
["EMOTE61_TOKEN"] = "LAUGH",
["EMOTE623_TOKEN"] = "WINCE",
["EMOTE624_TOKEN"] = "HUZZAH",
["EMOTE625_TOKEN"] = "IMPRESSED",
["EMOTE626_TOKEN"] = "MAGNIFICENT",
["EMOTE627_TOKEN"] = "QUACK",
["EMOTE628_TOKEN"] = "LEAN",
["EMOTE62_TOKEN"] = "LAYDOWN",
["EMOTE63_TOKEN"] = "MASSAGE",
["EMOTE65_TOKEN"] = "MOON",
["EMOTE66_TOKEN"] = "MOURN",
["EMOTE67_TOKEN"] = "NO",
["EMOTE68_TOKEN"] = "NOD",
["EMOTE69_TOKEN"] = "NOSEPICK",
["EMOTE6_TOKEN"] = "BASHFUL",
["EMOTE70_TOKEN"] = "PANIC",
["EMOTE71_TOKEN"] = "PEER",
["EMOTE72_TOKEN"] = "PLEAD",
["EMOTE73_TOKEN"] = "POINT",
["EMOTE74_TOKEN"] = "POKE",
["EMOTE75_TOKEN"] = "PRAY",
["EMOTE76_TOKEN"] = "ROAR",
["EMOTE77_TOKEN"] = "ROFL",
["EMOTE78_TOKEN"] = "RUDE",
["EMOTE79_TOKEN"] = "SALUTE",
["EMOTE7_TOKEN"] = "BECKON",
["EMOTE80_TOKEN"] = "SCRATCH",
["EMOTE81_TOKEN"] = "SEXY",
["EMOTE83_TOKEN"] = "SHOUT",
["EMOTE84_TOKEN"] = "SHRUG",
["EMOTE85_TOKEN"] = "SHY",
["EMOTE86_TOKEN"] = "SIGH",
["EMOTE87_TOKEN"] = "SIT",
["EMOTE88_TOKEN"] = "SLEEP",
["EMOTE89_TOKEN"] = "SNARL",
["EMOTE8_TOKEN"] = "BEG",
["EMOTE90_TOKEN"] = "SPIT",
["EMOTE91_TOKEN"] = "STARE",
["EMOTE92_TOKEN"] = "SURPRISED",
["EMOTE93_TOKEN"] = "SURRENDER",
["EMOTE94_TOKEN"] = "TALK",
["EMOTE95_TOKEN"] = "TALKEX",
["EMOTE96_TOKEN"] = "TALKQ",
["EMOTE97_TOKEN"] = "TAP",
["EMOTE98_TOKEN"] = "THANK",
["EMOTE99_TOKEN"] = "THREATEN",
["EMOTE9_TOKEN"] = "BITE",
["END_OF_PET_BATTLE_CAPTURE"] = "petbattlecapture",
["END_OF_PET_BATTLE_PET_LEVEL_UP"] = "petbattlepetlevel",
["END_OF_PET_BATTLE_RESULT"] = "petbattleresult",
["FONT_COLOR_CODE_CLOSE"] = "|r",
["FRIENDS_TEXTURE_AFK"] = "Interface\\FriendsFrame\\StatusIcon-Away",
["FRIENDS_TEXTURE_BROADCAST"] = "Interface\\FriendsFrame\\BroadcastIcon",
["FRIENDS_TEXTURE_DND"] = "Interface\\FriendsFrame\\StatusIcon-DnD",
["FRIENDS_TEXTURE_OFFLINE"] = "Interface\\FriendsFrame\\StatusIcon-Offline",
["FRIENDS_TEXTURE_ONLINE"] = "Interface\\FriendsFrame\\StatusIcon-Online",
["GAMEPAD_DPAD"] = "DIRPAD",
["GAMEPAD_DPAD_BOTTOM"] = "PADDDOWN",
["GAMEPAD_DPAD_HORIZONTAL"] = "DIRPADHORIZONTAL",
["GAMEPAD_DPAD_LEFT"] = "PADDLEFT",
["GAMEPAD_DPAD_RIGHT"] = "PADDRIGHT",
["GAMEPAD_DPAD_TOP"] = "PADDUP",
["GAMEPAD_DPAD_VERTICAL"] = "DIRPADVERTICAL",
["GAMEPAD_FACE_BOTTOM"] = "PAD1",
["GAMEPAD_FACE_LEFT"] = "PAD3",
["GAMEPAD_FACE_RIGHT"] = "PAD2",
["GAMEPAD_FACE_TOP"] = "PAD4",
["GAMEPAD_MENU_CENTER"] = "CENTERBUTTON",
["GAMEPAD_MENU_LEFT"] = "PADBACK",
["GAMEPAD_MENU_RIGHT"] = "PADFORWARD",
["GAMEPAD_MOD_LEFT"] = "SHIFT",
["GAMEPAD_MOD_LEFT_AND_RIGHT"] = "CTRL-SHIFT",
["GAMEPAD_MOD_RIGHT"] = "CTRL",
["GAMEPAD_PROMPT_DIVIDER_PLUS"] = "PLUS",
["GAMEPAD_PROMPT_DIVIDER_SLASH"] = "SLASH",
["GAMEPAD_SHOULDER_LEFT"] = "PADLSHOULDER",
["GAMEPAD_SHOULDER_RIGHT"] = "PADRSHOULDER",
["GAMEPAD_STICK_LEFT"] = "PADLSTICKAXIS",
["GAMEPAD_STICK_LEFT_PRESS"] = "PADLSTICK",
["GAMEPAD_STICK_RIGHT"] = "PADRSTICKAXIS",
["GAMEPAD_STICK_RIGHT_HORIZONTAL"] = "<right-stick-horizontal>",
["GAMEPAD_STICK_RIGHT_PRESS"] = "PADRSTICK",
["GAMEPAD_STICK_RIGHT_VERTICAL"] = "<right-stick-vertical>",
["GAMEPAD_TRIGGER_LEFT"] = "PADLTRIGGER",
["GAMEPAD_TRIGGER_RIGHT"] = "PADRTRIGGER",
["GROUP_FINDER_ANCHOR_POINT"] = "CENTER",
["GROUP_FINDER_RELATIVE_POINT"] = "CENTER",
["GROUP_FINDER_RELATIVE_TO"] = "Minimap",
["HTML_END"] = "</p></body></html>",
["HTML_START"] = "<html><body><p>",
["HTML_START_CENTERED"] = "<html><body><p align=\"center\">",
["LIST_DELIMITER"] = ", ",
["MAIN_ACTION_BAR_POINT"] = "BOTTOMRIGHT",
["MAIN_ACTION_BAR_RELATIVE_POINT"] = "BOTTOMLEFT",
["MAIN_ACTION_BAR_RELATIVE_TO"] = "MicroMenuContainer",
["MICRO_MENU_ANCHOR_POINT"] = "BOTTOM",
["MICRO_MENU_ANCHOR_RELATIVE_POINT"] = "BOTTOM",
["MICRO_MENU_ANCHOR_RELATIVE_TO"] = "UIParent",
["PET_AGGRESSIVE_TEXTURE"] = "Interface\\Icons\\Ability_Racial_BloodRage",
["PET_ASSIST_TEXTURE"] = "Interface\\Icons\\Ability_Hunter_Pet_Assist",
["PET_ATTACK_TEXTURE"] = "Interface\\Icons\\Ability_GhoulFrenzy",
["PET_DEFENSIVEASSIST_TEXTURE"] = "Interface\\Icons\\Ability_Defend",
["PET_DEFENSIVE_TEXTURE"] = "Interface\\Icons\\Ability_Defend",
["PET_DISMISS_TEXTURE"] = "Interface\\Icons\\Spell_Shadow_Teleport",
["PET_FOLLOW_TEXTURE"] = "Interface\\Icons\\Ability_Tracking",
["PET_MOVE_TO_TEXTURE"] = "Interface\\Icons\\Ability_Hunter_Pet_Goto",
["PET_PASSIVE_TEXTURE"] = "Interface\\Icons\\Ability_Seal",
["PET_WAIT_TEXTURE"] = "Interface\\Icons\\Spell_Nature_TimeStop",
["PLAYER_REPORT_TYPE_ABUSE"] = "abuse",
["PLAYER_REPORT_TYPE_BAD_BATTLEPET_NAME"] = "badbattlepetname",
["PLAYER_REPORT_TYPE_BAD_GUILD_NAME"] = "badguildname",
["PLAYER_REPORT_TYPE_BAD_PET_NAME"] = "badpetname",
["PLAYER_REPORT_TYPE_BAD_PLAYER_NAME"] = "badplayername",
["PLAYER_REPORT_TYPE_CHEATING"] = "cheater",
["PLAYER_REPORT_TYPE_LANGUAGE"] = "language",
["PLAYER_REPORT_TYPE_SPAM"] = "spam",
["QUESTION_MARK_ICON"] = "INTERFACE\\ICONS\\INV_MISC_QUESTIONMARK.BLP",
["RANGE_INDICATOR"] = "●",
["READY_CHECK_AFK_TEXTURE"] = "UI-LFG-DeclineMark",
["READY_CHECK_AFK_TEXTURE_RAID"] = "UI-LFG-DeclineMark-Raid",
["READY_CHECK_NOT_READY_TEXTURE"] = "UI-LFG-DeclineMark",
["READY_CHECK_NOT_READY_TEXTURE_RAID"] = "UI-LFG-DeclineMark-Raid",
["READY_CHECK_READY_TEXTURE"] = "UI-LFG-ReadyMark",
["READY_CHECK_READY_TEXTURE_RAID"] = "UI-LFG-ReadyMark-Raid",
["READY_CHECK_WAITING_TEXTURE"] = "UI-LFG-PendingMark",
["READY_CHECK_WAITING_TEXTURE_RAID"] = "UI-LFG-PendingMark-Raid",
["SCROLL_FRAME_SCROLL_BAR_TEMPLATE"] = "MinimalScrollBar",
["STATUS_BAR_1_ANCHOR_POINT"] = "BOTTOM",
["STATUS_BAR_1_ANCHOR_RELATIVE_POINT"] = "BOTTOM",
["STATUS_BAR_1_ANCHOR_RELATIVE_TO"] = "UIParent",
["STATUS_BAR_2_ANCHOR_POINT"] = "BOTTOM",
["STATUS_BAR_2_ANCHOR_RELATIVE_POINT"] = "BOTTOM",
["STATUS_BAR_2_ANCHOR_RELATIVE_TO"] = "UIParent",
["TEXTURE_ITEM_QUEST_BANG"] = "Interface\\ContainerFrame\\UI-Icon-QuestBang",
["TEXTURE_ITEM_QUEST_BORDER"] = "Interface\\ContainerFrame\\UI-Icon-QuestBorder",
["TIMER_MINUTES_DISPLAY"] = "%d:%02d",
["UI_LOCALE"] = "enUS",
["WARDROBE_CYCLE_KEY"] = "TAB",
["WARDROBE_DOWN_VISUAL_KEY"] = "DOWN",
["WARDROBE_NEXT_VISUAL_KEY"] = "RIGHT",
["WARDROBE_PREV_VISUAL_KEY"] = "LEFT",
["WARDROBE_TOOLTIP_CYCLE_ARROW_ICON"] = "|TInterface\\Transmogrify\\transmog-tooltip-arrow:12:11:-1:-1|t",
["WARDROBE_TOOLTIP_CYCLE_SPACER_ICON"] = "|TInterface\\Common\\spacer:12:11:-1:-1|t",
["WARDROBE_UP_VISUAL_KEY"] = "UP",
},
dbcolors = [[
ACTIONBAR_HOTKEY_FONT_COLOR
ADVENTURES_BUFF_BLUE
ADVENTURES_COMBAT_LOG_YELLOW
ADVENTURES_HEALING_GREEN
BATTLENET_FONT_COLOR
BATTLE_TAG_FONT_COLOR
BATTLE_TAG_SUFFIX_FONT_COLOR
BLACK_FONT_COLOR
BLUE_FONT_COLOR
CASTBAR_CLASSIC_GRAY
CASTBAR_CLASSIC_GREEN
CASTBAR_CLASSIC_RED
CASTBAR_CLASSIC_YELLOW
COMPACT_UNIT_FRAME_FRIENDLY_HEALTH_COLOR
COMPACT_UNIT_FRAME_FRIENDLY_HEALTH_COLOR_BG
DARKGRAY_COLOR
DARKYELLOW_FONT_COLOR
DEBUFF_TYPE_BLEED_COLOR
DEBUFF_TYPE_CURSE_COLOR
DEBUFF_TYPE_DISEASE_COLOR
DEBUFF_TYPE_MAGIC_COLOR
DEBUFF_TYPE_NONE_COLOR
DEBUFF_TYPE_POISON_COLOR
DEFAULT_CHAT_CHANNEL_COLOR
DELVES_SCENARIO_NAME_COLOR
DESATURATED_EQUIPMENT_LABEL_COLOR
DIM_RED_FONT_COLOR
DISABLED_FONT_COLOR
EMPTY_BAG_SLOT_EFFECT_COLOR
ENCOUNTER_JOURNAL_SCROLL_BAR_BACKGROUND_COLOR
ENCOUNTER_TIMELINE_TIMER_COLOR
EPIC_PURPLE_COLOR
ERROR_COLOR
EVENT_SCHEDULER_LOCATION_COLOR
EVENT_SCHEDULER_NAME_COLOR
GAMEPAD_TAB_INDICATOR_BUTTON_INPUT_ICON_DISABLED_COLOR
GRAY_FONT_COLOR
GREEN_FONT_COLOR
HEAL_PREDICTION_COLOR
HEIRLOOM_BLUE_COLOR
HIGHLIGHT_FONT_COLOR
HIGHLIGHT_LIGHT_BLUE
HOUSING_STORAGE_HEADER_COLOR
INVALID_EQUIPMENT_COLOR
IN_PROGRESS_FONT_COLOR
ITEM_EPIC_COLOR
LFGBROWSE_ACTIVITY_MATCH_FONT_COLOR
LFGBROWSE_ACTIVITY_NOMATCH_FONT_COLOR
LFGBROWSE_DELISTED_FONT_COLOR
LFGBROWSE_SELF_FONT_COLOR
LIGHTBLUE_FONT_COLOR
LIGHTGRAY_FONT_COLOR
LIGHTYELLOW_FONT_COLOR
LINK_FONT_COLOR
LOCKED_EQUIPMENT_LABEL_COLOR
LOCKED_FONT_COLOR
LORE_TEXT_BODY_COLOR
MISSION_BONUS_FONT_COLOR
NAMEPLATE_BORDER_FOCUS_TARGET_COLOR
NAMEPLATE_BORDER_TARGET_COLOR
NEW_FEATURE_SHADOW_COLOR
NORMAL_FONT_COLOR
OBJECTIVE_TRACKER_BLOCK_HEADER_COLOR
ORANGE_FONT_COLOR
PAPER_FRAME_COLLAPSED_COLOR
PAPER_FRAME_EXPANDED_COLOR
PASSIVE_SPELL_FONT_COLOR
PLAYER_FACTION_COLOR_ALLIANCE
PLAYER_FACTION_COLOR_HORDE
PLAYER_NAMEPLATE_ALTERNATE_HEALTH_COLOR
POWERBAR_PREDICTION_COLOR_ENERGY
POWERBAR_PREDICTION_COLOR_FOCUS
POWERBAR_PREDICTION_COLOR_FURY
POWERBAR_PREDICTION_COLOR_INSANITY
POWERBAR_PREDICTION_COLOR_LUNAR_POWER
POWERBAR_PREDICTION_COLOR_MAELSTROM
POWERBAR_PREDICTION_COLOR_MANA
POWERBAR_PREDICTION_COLOR_PAIN
POWERBAR_PREDICTION_COLOR_RAGE
POWERBAR_PREDICTION_COLOR_RUNIC_POWER
QUEST_OBJECTIVE_COMPLETED_FONT_COLOR
QUEST_OBJECTIVE_COMPLETED_FONT_COLOR_DARK_BACKGROUND
QUEST_OBJECTIVE_DISABLED_FONT_COLOR
RED_FONT_COLOR
RPE_FONT_COLOR
SCENARIO_STAGE_COLOR
SPELLBOOK_UNLEARNED_TINT_COLOR
STONE_MATERIAL_TEXT_COLOR
STRIPE_COLOR
SUBTEXT_COLOR
TITLE_COLOR
TOOLTIP_DEFAULT_BACKGROUND_COLOR
TOOLTIP_DEFAULT_COLOR
TRADESKILL_EXPERIENCE_COLOR
UNIT_LEVEL_NON_ATTACKABLE
VERY_LIGHT_GRAY_COLOR
WARBOARD_OPTION_TEXT_COLOR
WARNING_FONT_COLOR
WHITE_FONT_COLOR
WIDGET_CONTAINER_DEBUG_TEXTURE_COLOR
WIDGET_DEBUG_TEXTURE_COLOR
YELLOW_FONT_COLOR
]],
}
