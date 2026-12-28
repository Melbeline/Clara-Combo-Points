-- Clara Combo Points - Clara's own settings on the themes' pages (QoL.lua, ns:ThemePage): each where its subject is,
-- with the game's controls (a check box, its short name, the whole text in its tooltip), before Leatrix Plus's
-- settings of the same subject (Modules/LeatrixPlus/SettingsPages.lua). Its root page (Clara, SettingsPage.lua) keeps
-- only the addon's own: its window, its locks, its reset, the portrait's menu, how it works. The profession cooldowns
-- (their list and their timers) are a page of their own (Economy and professions > Profession cooldowns).
-- Each box calls its feature's own functions (found when the box is read or ticked: a module loaded after this file
-- too); a box of a feature this edition does not have stays hidden.

local ADDON, ns = ...
local L = ns.L

if not ns.ThemePage then return end

local function Class() local _, class = UnitClass("player"); return class end
local function Has(name) return function() return type(ns[name]) == "function" end end

-- A box: its text's key, its feature's getter and setter (by name, in ns), shown (a function, or nil: always)
local function Box(page, key, getter, setter, shown, default)
  local has = Has(getter)
  local function Shown()
    if not has() then return false end
    if shown then return shown() end
    return true
  end
  return ns:ThemeBox(page, {
    key = key, var = key, default = default,
    get = function() local fn = ns[getter]; return fn and fn(ns) end,
    set = function(_, on) local fn = ns[setter]; if fn then fn(ns, on) end end,
    shown = Shown,
  })
end
local function Header(page, key, shown) return ns:ThemeHeader(page, L[key] or key, shown) end

-- Combat: the portrait and the unit frames, the action bars, targeting and following
local function Rage() local c = Class(); return c == "WARRIOR" or c == "DRUID" end
local function Forms()
  local c = Class()
  return c == "WARRIOR" or c == "DRUID" or c == "ROGUE" or ((GetNumShapeshiftForms and GetNumShapeshiftForms()) or 0) > 0
end
Header("combat.frames", "TPH_PORTRAIT")
Box("combat.frames", "SP_PORTRAIT_RAGE", "PortraitRage", "SetPortraitRage", Rage)
Box("combat.frames", "SP_PVP_SECONDS", "PvpSeconds", "SetPvpSeconds")
Box("combat.frames", "SP_THREAT_BOX", "ThreatBox", "SetThreatBox")
Header("combat.frames", "TPH_BARS")
Box("combat.frames", "SP_FORM_FIRST_BARS", "FormFirstBars", "SetFormFirstBars", Forms)
Header("combat.frames", "TPH_TARGET")
Box("combat.frames", "SP_TARGET_MACRO", "TargetMacro", "SetTargetMacro")
Box("combat.frames", "SP_TARGET_MACRO_SAY", "TargetMacroSay", "SetTargetMacroSay", nil, false)
Box("combat.frames", "SP_FOLLOW_CLICK", "FollowClick", "SetFollowClick")
Box("combat.frames", "SP_RAID_FOLLOW", "RaidFollow", "SetRaidFollow")
Box("combat.frames", "SP_WORLD_FOLLOW", "WorldFollow", "SetWorldFollow")
Box("combat.frames", "SP_FOCUS_CLICK", "FocusClick", "SetFocusClick")

-- Chat: the chat window (then Leatrix Plus's), the Who list (then Leatrix Plus's social settings)
Header("chat.window", "TPH_CHAT")
Box("chat.window", "SP_QUIET_LOGIN", "QuietLogin", "SetQuietLogin")
Box("chat.window", "SP_MUTE_CONDUCT", "MuteConduct", "SetMuteConduct")
Box("chat.window", "SP_CHAT_FOCUS", "ChatKeepsFocus", "SetChatKeepsFocus")
Box("chat.window", "SP_COMMUNITY_CHAT", "CommunityChat", "SetCommunityChat")
Header("chat.social", "TPH_WHO")
Box("chat.social", "SP_WHO_NAMES", "WhoNames", "SetWhoNames")
Box("chat.social", "SP_WHO_HEADER", "WhoHeader", "SetWhoHeader")

-- Interface: the game's helps, the windows, the character, the map and the minimap
local function NoClassicUI() return not ns:QolRuns("classicui") end
Header("interface.general", "TPH_GENERAL")
Box("interface.general", "SP_NO_SPELL_PUSH", "NoSpellPush", "SetNoSpellPush")
Box("interface.general", "SP_NO_INTERACT_TIP", "NoInteractTip", "SetNoInteractTip")
Box("interface.general", "SP_INTERACT_ICONS", "InteractIcons", "SetInteractIcons")
Box("interface.general", "SP_KEEP_WINDOWS", "KeepWindows", "SetKeepWindows")
Box("interface.general", "SP_SPEC_SWAP", "SpecSwapClick", "SetSpecSwapClick")
Box("interface.general", "SP_LEGACY_TREE", "LegacyTree", "SetLegacyTree")
Box("interface.general", "SP_HIDE_BLUE_DOTS", "HideBlueDots", "SetHideBlueDots", nil, "current")
Box("interface.general", "SP_SIT_KEY", "SitKey", "SetSitKey")
Box("interface.general", "SP_PAGE_ARROWS", "PageArrowsRight", "SetPageArrowsRight", NoClassicUI)
Header("interface.general", "TPH_CHARACTER", function() return ns.ModelsOffered and ns.ModelsOffered() or ns.SurnameOffered and ns.SurnameOffered() end)
Box("interface.general", "SP_MODELS_PER_CHAR", "ModelsPerChar", "SetModelsPerChar", function() return ns.ModelsOffered and ns.ModelsOffered() end)
Box("interface.general", "SP_SURNAME_PER_CHAR", "SurnamePerChar", "SetSurnamePerChar", function() return ns.SurnameOffered and ns.SurnameOffered() end)
Header("interface.general", "TPH_MAP")
Box("interface.general", "SP_MAP_GROUP_TOP", "MapGroupOnTop", "SetMapGroupOnTop")
Box("interface.general", "SP_MAP_MOVE", "MapMove", "SetMapMove")
Box("interface.general", "SP_PET_XP_BAR", "PetXPBar", "SetPetXPBar")
Box("interface.general", "SP_BIOME_ICON", "BiomeIcon", "SetBiomeIcon")
Box("interface.general", "SP_BIOME_MAP", "BiomeMapText", "SetBiomeMapText")
Box("interface.general", "SP_BIOME_ANNOUNCE", "BiomeAnnounce", "SetBiomeAnnounce", nil, false)
Box("interface.general", "SP_TRACKING_GLASS", "TrackingGlass", "SetTrackingGlass", NoClassicUI)
Box("interface.general", "SP_TRACKING_BUFF", "TrackingBuffHidden", "SetTrackingBuffHidden", NoClassicUI, false)

-- Quests and progress: the quests (then Leatrix Plus's automations)
Header("quests.auto", "TPH_QUESTS")
Box("quests.auto", "SP_QUEST_SHARE_BUBBLE", "QuestShareBubble", "SetQuestShareBubble", nil, false)
Box("quests.auto", "QUEST_PLATES", "QuestPlates", "SetQuestPlates") -- (Leatrix Plus's copies of these two: not shown)
Box("quests.auto", "LFG_ZONE", "GroupFinderZone", "SetGroupFinderZone")

-- Economy and professions: the items and the mail, the bank, fishing (then Leatrix Plus's vendors)
local function Mage() return Class() == "MAGE" end
local function Fishing() return ns:QolRuns("fishing") end
Header("economy.items", "TPH_ITEMS")
Box("economy.items", "SP_DISENCHANT", "DisenchantClick", "SetDisenchantClick")
Box("economy.items", "SP_COMPREHEND", "ComprehendClick", "SetComprehendClick", Mage)
Box("economy.items", "SP_MAIL_SUBJECT", "MailSubject", "SetMailSubject", nil, "current")
-- (the gold tracker's window: a page of its own, Gold Tracker)
Box("economy.gold", "SP_MONEY_TOTAL_BOTTOM", "MoneyTotalBottom", "SetMoneyTotalBottom", nil, false)
Header("economy.items", "TPH_BANK", function() return ns.SetBankView ~= nil end)
Box("economy.items", "SP_BANK_VIEW", "BankView", "SetBankView")
Box("economy.items", "SP_BANK_VIEW_LAST", "BankViewLast", "SetBankViewLast", nil, false)
Box("economy.items", "SP_BANK_VIEW_ACCOUNTS", "BankViewAccounts", "SetBankViewAccounts", nil, "current")
Header("economy.items", "TPH_FISHING", Fishing)
Box("economy.items", "SP_FISHING_MODE", "FishingMode", "SetFishingMode", Fishing, false)
ns:ThemeSlider("economy.items", {
  key = "SP_FISHING_BOOST", min = 1, max = ns.FISHING_BOOST_MAX or 10, step = 1,
  get = function() return ns.FishingBoost and ns:FishingBoost() or 1 end,
  set = function(_, v) if ns.SetFishingBoost then ns:SetFishingBoost(v) end end,
  format = function(v) return "×" .. math.floor(v + .5) end,
  shown = function() return Fishing() and ns.FishingBoost ~= nil end,
})

-- System: the game's window, the screenshots (then Leatrix Plus's graphics, sound and game options)
Header("system", "TPH_SYSTEM")
Box("system", "SP_NO_BLINK", "NoBlink", "SetNoBlink")
Box("system", "SP_LEVEL_SHOTS", "LevelShots", "SetLevelShots")
Box("system", "SP_BOSS_SHOTS", "BossShots", "SetBossShots")
