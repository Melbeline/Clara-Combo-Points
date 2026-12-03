-- Harness for the DialogKey and XToLevel modules of Clara Combo Points (lupa, Lua 5.1), on a
-- permissive mock of the game API (taken from the DynamicCam one). ADDON = the ClaraComboPoints folder.
local ADDON = ...
local function readfile(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function chunk(path, name) return assert(loadstring(readfile(path), "@" .. name)) end

---------------------------------------------------------------------------
-- A permissive mock of the game API
---------------------------------------------------------------------------
local mockmeta
local function Mock(name)
  return setmetatable({ __name = name or "mock", __scripts = {} }, mockmeta)
end
local NUM = { GetWidth = 100, GetHeight = 20, GetStringWidth = 50, GetEffectiveScale = 1, GetRight = 500,
  GetLeft = 0, GetTop = 500, GetBottom = 0, GetScale = 1, GetFrameLevel = 1, GetNumPoints = 1,
  GetValue = 0, GetMaxLetters = 10, GetVerticalScroll = 0, GetAlpha = 1, GetNumLines = 0, GetID = 1 }
mockmeta = {
  __index = function(t, k)
    if NUM[k] then return function() return NUM[k] end end
    if k == "GetText" or k == "GetName" then return function(self) return rawget(self, "__text") or "" end end
    if k == "SetText" then return function(self, s) rawset(self, "__text", s) end end
    if k == "GetFont" then return function() return "Fonts\\FRIZQT__.TTF", 12, "" end end
    if k == "GetSize" then return function() return 100, 20 end end
    if k == "GetPoint" then return function() return "TOPLEFT", nil, "TOPLEFT", 0, 0 end end
    if k == "GetObjectType" then return function(self) return rawget(self, "__type") or "Frame" end end
    if k == "IsShown" or k == "IsVisible" or k == "IsMouseOver" or k == "GetChecked" or k == "HasFocus" then return function() return false end end
    if k == "IsEnabled" then return function() return true end end
    if k == "GetChildren" or k == "GetRegions" then return function() end end
    if k == "SetScript" then return function(self, ev, fn) self.__scripts[ev] = fn end end
    if k == "GetScript" then return function(self, ev) return self.__scripts[ev] end end
    if k == "HookScript" then return function(self, ev, fn) local o = self.__scripts[ev]; self.__scripts[ev] = function(...) if o then o(...) end return fn(...) end end end
    if k == "GetTexture" then return function() return 0 end end
    if k == "GetAttribute" then return function() return nil end end
    if k == "GetParent" then return function(self) return rawget(self, "__parent") or Mock("parent") end end
    if k == "CreateFontString" or k == "CreateTexture" or k == "CreateAnimationGroup" or k == "CreateAnimation" or k == "CreateMaskTexture" or k == "CreateLine" then
      return function(self) local m = Mock(k); rawset(m, "__parent", self); return m end
    end
    if type(k) == "string" and k:match("^[%l_]") then return nil end -- fields an addon sets itself
    local m = Mock(k); rawset(t, k, m); return m -- any other widget method or child: a callable mock
  end,
  __call = function() return Mock("call") end,
  __concat = function(a, b) return tostring(type(a) == "table" and (rawget(a, "__text") or "") or a) .. tostring(type(b) == "table" and (rawget(b, "__text") or "") or b) end,
}

local frames = {}
local env = {}
local NILS = {}
for _, k in ipairs({ "LibStub", "ElvUI", "LeaMapsDB", "ZGV", "ZGV_Notification_Entry_Template_Mixin", "TomTom",
  "TitanPlayerSettings", "TRP3_MainTooltip", "TRP3_CharacterTooltip", "TSMDestroyBtn", "LibDBIcon10_WoWtility",
  "LibDBIconTooltip", "LeaPlusDB", "LeaPlusGlobalMiniBtnClickFunc", "RemoveCommentToEnableDebug", "mutedebug",
  "arg", "x", "y", "height", "CheesePrevLevelTime", "StoreFrame", "PixelUtil", "ClaraLeaPlusDB", "GetMinimapShape",
  "ClaraWSTDB", "WSTProfileDB", "ClaraComboPointsDB", "character_hunter_settings", "character_player_settings",
  "character_target_settings", "character_core_settings", "character_castbar_settings", "character_range_settings",
  "chat_msg", "off_width", "main_width", "spell_name", "WST_IsSecret", "getglobal", "NodeSightDB", "ClaraNodeSightDB", "ClaraNodeSight_ToggleSymbols", "NodeSight_ToggleSymbols", "DynamicCam", "DynamicCamDB", "ClaraDynamicCamDB", "ClaraComboPointsDB", "LibStub", "SLASH_DCNEW1", "returnString", "ludius_UiHideModule", "ludius_FADEFRAMES", "ludius_bars_hooked", "GW2_UI", "Bartender4", "Immersion", "cosFix", "ImmersionFrame", "BT4StatusBarTrackingManager", "ElvUI", "DialogKeyNS", "DialogKeyAPI", "DialogKeyNumyDB", "ClaraDialogKeyDB", "XToLevel", "XToLevelDB", "ClaraXToLevelDB", "console", "rafMessageDisplayed", "sConfig", "sData", "ClaraXToLevel_AverageFrame_Classic", "ClaraXToLevel_AverageFrame_Blocky_PlayerFrame", "ChatThrottleLib", "LibVersionCheck", "C_SettingsUtil", "C_StringUtil", "StripHyperlinks", "GetFrameMetatable", "LibDataBroker", "C_PlayerChoice", "PlayerChoiceFrame", "PlayerSpellsFrame" }) do NILS[k] = true end
local G = setmetatable(env, { __index = function(t, k)
  if NILS[k] then return nil end
  if type(k) == "string" and #k == 17 and k:match("^F%w+$") then return nil end -- LeaPlusLC:CreateRandomName()
  -- unknown globals: Blizzard frames, constants and functions are mocks
  local m = Mock("G:" .. tostring(k)); rawset(t, k, m); return m
end })
local function CreateFrame(ftype, name, parent, template)
  local f = Mock("frame")
  rawset(f, "__type", ftype); rawset(f, "__parent", parent)
  frames[#frames + 1] = f
  -- (a name already taken keeps its value: XToLevel names its frame as its own table, and runs)
  if type(name) == "string" and rawget(env, name) == nil then rawset(env, name, f) end
  return f
end
for k, v in pairs({
  _G = env, print = print, pairs = pairs, ipairs = ipairs, type = type, tostring = tostring, tonumber = tonumber,
  select = select, unpack = unpack, next = next, pcall = pcall, error = error, assert = assert,
  setmetatable = setmetatable, getmetatable = getmetatable, rawget = rawget, rawset = rawset,
  string = string, table = table, math = math, os = os, coroutine = coroutine,
  strsplit = function(sep, s, n) local out = {}; for p in (s .. sep):gmatch("(.-)" .. sep:gsub("%p", "%%%0")) do out[#out + 1] = p end; return unpack(out) end,
  strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end,
  strmatch = string.match, strfind = string.find, strlower = string.lower, strupper = string.upper, strlen = string.len,
  gsub = string.gsub, format = string.format, floor = math.floor, ceil = math.ceil, max = math.max, min = math.min,
  random = math.random, tinsert = table.insert, tremove = table.remove, wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
  tContains = function(t, v) for _, x in pairs(t) do if x == v then return true end end end,
  date = os.date, time = os.time, debugprofilestop = function() return 0 end, collectgarbage = function() return 0 end,
  hooksecurefunc = function() end, securecallfunction = function(f, ...) return f(...) end,
  issecretvalue = function() return false end, canaccessvalue = function() return true end, canaccesstable = function() return true end,
  issecurevariable = function() return true end,
  CreateFrame = CreateFrame, GetLocale = function() return "enUS" end,
  GetBuildInfo = function() return "1.60.1", "1", "Oct 1 2026", 16001 end,
  UnitGUID = function() return "Player-1-00000001" end, UnitName = function() return "Melbeline" end,
  UnitClass = function() return "Rogue", "ROGUE", 4 end, UnitFactionGroup = function() return "Alliance", "Alliance" end,
  UnitLevel = function() return 10 end, UnitRace = function() return "Human", "Human" end,
  InCombatLockdown = function() return false end, UnitAffectingCombat = function() return false end,
  GetScreenWidth = function() return 1920 end, GetScreenHeight = function() return 1080 end,
  GetPhysicalScreenSize = function() return 1920, 1080 end, GetTime = function() return 0 end, GetServerTime = function() return 0 end,
  GetCVar = function() return "0" end, GetCVarBool = function() return false end, SetCVar = function() end,
  GetRealmName = function() return "Realm" end, GetNormalizedRealmName = function() return "Realm" end,
  GetCurrentRegion = function() return 3 end, IsInGuild = function() return false end, IsInGroup = function() return false end,
  IsInRaid = function() return false end, GetNumGroupMembers = function() return 0 end, IsResting = function() return false end,
  GetBindingText = function(k) return k end, GetAddOnMemoryUsage = function() return 0 end, UpdateAddOnMemoryUsage = function() end,
  RAID_CLASS_COLORS = setmetatable({}, { __index = function() return { r = 1, g = 1, b = 1, colorStr = "ffffffff" } end }),
  UISpecialFrames = {}, StaticPopupDialogs = setmetatable({}, { __index = function(t, k) local d = {}; rawset(t, k, d); return d end }),
  SlashCmdList = {}, WOW_PROJECT_ID = 18, WOW_PROJECT_CAMELOT = 18, WOW_PROJECT_MAINLINE = 1, WOW_PROJECT_CLASSIC = 2, -- WoW Forever: Camelot (18)
  LE_PARTY_CATEGORY_HOME = 1, LE_PARTY_CATEGORY_INSTANCE = 2,
  ChatTypeInfo = setmetatable({}, { __index = function(t, k) local d = {}; rawset(t, k, d); return d end }),
  CHAT_FONT_HEIGHTS = { 12, 14, 16 },
  C_Timer = { After = function() end, NewTicker = function() return Mock("ticker") end, NewTimer = function() return Mock("timer") end },
  C_CVar = { GetCVar = function() return "png" end, SetCVar = function() end },
  C_AddOns = { IsAddOnLoaded = function() return false end, GetNumAddOns = function() return 0 end,
    DoesAddOnExist = function() return false end, GetAddOnEnableState = function() return 0 end,
    IsAddOnLoadable = function() return false, "MISSING" end, GetAddOnMetadata = function() return nil end,
    EnableAddOn = function(n) error("EnableAddOn(" .. tostring(n) .. ") called") end },
  Enum = setmetatable({ AddOnEnableState = { None = 0, Some = 1, All = 2 } }, { __index = function(t, k)
    local e = setmetatable({}, { __index = function() return 0 end }); rawset(t, k, e); return e end }),
  EventUtil = { ContinueOnAddOnLoaded = function() end, RegisterOnceFrameEventAndCallback = function() end },
  MenuUtil = { CreateRadioMenu = function() end, CreateContextMenu = function() end },
  Menu = { ModifyMenu = function() end },
  TooltipDataProcessor = { AddTooltipPostCall = function() end },
  EventRegistry = { RegisterCallback = function() end },
  DropdownButtonMixin = { Event = { OnMenuClose = "OnMenuClose" } },
  ScrollUtil = Mock("ScrollUtil"), PixelUtil = nil,
}) do rawset(env, k, v) end

-- Settings API: records what is registered
local registered = {}
rawset(env, "Settings", {
  RegisterCanvasLayoutCategory = function(frame, name) local c = { name = name, ID = name, frame = frame, GetID = function(self) return self.name end }; registered[#registered + 1] = "category " .. name; return c end,
  RegisterCanvasLayoutSubcategory = function(parent, frame, name) local c = { name = name, ID = name, parent = parent, GetID = function(self) return self.name end }; registered[#registered + 1] = "subcategory " .. name .. " of " .. parent.name; return c end,
  RegisterAddOnCategory = function(c) registered[#registered + 1] = "addon category " .. c.name end,
  OpenToCategory = function(id) registered[#registered + 1] = "open " .. tostring(id) end,
  RegisterVerticalLayoutCategory = function(name) local c = { name = name, GetID = function(self) return self.name end }; registered[#registered + 1] = "vertical " .. name; return c, Mock("layout") end,
  RegisterVerticalLayoutSubcategory = function(parent, name) local c = { name = name, parent = parent, GetID = function(self) return self.name end }; registered[#registered + 1] = "vertical " .. name .. " of " .. parent.name; return c, Mock("layout") end,
  RegisterAddOnSetting = function(cat, variable, key, tbl, kind, name, default)
    local s = Mock("setting"); rawset(s, "tbl", tbl); rawset(s, "key", key); return s end,
  CreateCheckbox = function() end, CreateSlider = function() end, CreateDropdown = function() end, CreateColorSwatch = function() end,
  CreateSliderOptions = function() return Mock("options") end, CreateControlTextContainer = function() return Mock("container") end,
})
local compartment = {}
rawset(env, "AddonCompartmentFrame", { RegisterAddon = function(self, data) compartment[#compartment + 1] = data end, registeredAddons = {} })


rawset(env, "setfenv", setfenv); rawset(env, "getfenv", getfenv)
rawset(env, "CopyTable", function(t)
  local function copy(x) if type(x) ~= "table" then return x end local c = {} for k, v in pairs(x) do c[k] = copy(v) end return c end
  return copy(t) end)
rawset(env, "SlashCmdList", {})
rawset(env, "StaticPopupDialogs", {})



-- the CVars: what is set, and the game's defaults
local cvars, defaults = {}, { test_cameraOverShoulder = "0", cameraDistanceMaxZoomFactor = "1.9", test_cameraDynamicPitch = "0" }
rawset(env, "GetCVar", function(k) return cvars[k] or defaults[k] or "0" end)
rawset(env, "SetCVar", function(k, v) cvars[k] = tostring(v) end)
rawset(env, "GetCVarDefault", function(k) return defaults[k] or "0" end)
rawset(env, "GetCVarBool", function(k) return (cvars[k] or "0") == "1" end)
rawset(env, "C_CVar", { GetCVar = env.GetCVar, SetCVar = env.SetCVar, GetCVarDefault = env.GetCVarDefault, GetCVarBool = env.GetCVarBool })

-- game tables DynamicCam reads at load
local alert = Mock("AlertFrame"); rawset(alert, "alertFrameSubSystems", {})
rawset(env, "AlertFrame", alert)
for k, v in pairs({ GetFramerate = 60, GetCameraZoom = 15, GetNumAvailableQuests = 0, GetNumActiveQuests = 0 }) do
  rawset(env, k, function() return v end)
end
for _, k in ipairs({ "IsMounted", "IsFlying", "IsResting", "IsInInstance", "UnitOnTaxi", "IsEncounterInProgress", "IsIndoors",
  "IsSwimming", "IsStealthed", "UnitIsDeadOrGhost", "IsFalling", "UnitHasVehicleUI", "UnitInVehicle", "IsInRaid", "IsInGroup" }) do
  rawset(env, k, function() return false end)
end
rawset(env, "xpcall", function(f, h, ...) local n, a = select("#", ...), { ... } return xpcall(function() return f(unpack(a, 1, n)) end, h) end); rawset(env, "loadstring", loadstring); rawset(env, "strsub", string.sub); rawset(env, "strrep", string.rep)
rawset(env, "strjoin", function(sep, ...) return table.concat({ ... }, sep) end); rawset(env, "abs", math.abs); rawset(env, "mod", math.fmod)
rawset(env, "bit", { band = function(a, b) return 0 end, bor = function(a, b) return a end })
-- the game's options: categories found by ID; the mount journal: empty
local cats = {}
local reg = env.Settings.RegisterCanvasLayoutCategory
env.Settings.RegisterCanvasLayoutCategory = function(frame, name) local c = reg(frame, name); cats[c:GetID()] = c; return c end
env.Settings.GetCategory = function(id) return cats[id] end
local regSub = env.Settings.RegisterCanvasLayoutSubcategory
env.Settings.RegisterCanvasLayoutSubcategory = function(parent, frame, name) local c = regSub(parent, frame, name); cats[c:GetID()] = c; return c end
local function Zero() return setmetatable({}, { __index = function() return function() return 0 end end }) end
rawset(env, "C_MountJournal", Zero()); rawset(env, "C_PetJournal", Zero())
local errors = {}
rawset(env, "geterrorhandler", function() return function(e) errors[#errors + 1] = tostring(e); print("ERROR: " .. tostring(e)); return e end end)
-- a file listed by an XML file (Script and Include, in order, relative to it)
local function run(path, name, ns)
  local fn = chunk(path, name)
  setfenv(fn, env)
  fn("ClaraComboPoints", ns)
end
local function xml(path, ns)
  local dir = path:match("^(.*)/[^/]*$")
  for tag, file in (readfile(path):gsub("<!%-%-.-%-%->", "")):gmatch('<(%a+)%s+file="([^"]+)"') do
    local p = dir .. "/" .. file:gsub("\\", "/")
    if tag == "Script" then run(p, file, ns) elseif tag == "Include" then xml(p, ns) end
  end
end

-- numbers XToLevel reads
for k, v in pairs({ GetMaxPlayerLevel = 60, UnitXP = 1200, UnitXPMax = 4000, GetXPExhaustion = 0, GetExpansionLevel = 0,
  GetNumQuestLogEntries = 0, GetAccountExpansionLevel = 0, GetTimePreference = 0, GetGuildLevel = 0, GetNumSavedInstances = 0,
  UnitHealthMax = 100, GetNumQuestChoices = 0, GetQuestLogRewardXP = 0 }) do
  rawset(env, k, function() return v end)
end
rawset(env, "RunNextFrame", function(f) f() end)
rawset(env, "UnitNameUnmodified", function() return "Melbeline" end)
rawset(env, "strlenutf8", function(t) return #t end)
rawset(env, "GetCurrentRegionName", function() return "EU" end)
rawset(env, "RegionalUniqueNamesEnabled", function() return false end)
table.wipe = env.wipe
rawset(env, "strtrim", function(s) return (tostring(s):gsub("^%s+", ""):gsub("%s+$", "")) end)
rawset(env, "CreateCounter", function() local n = 0 return function() n = n + 1 return n end end)
rawset(env, "nop", function() end)
rawset(env, "GetFrameMetatable", function() return { __index = {} } end)
rawset(env, "RequestTimePlayed", function() end)

-- one session: Clara's libraries and QoL.lua, then both modules' files as Clara's TOC lists them.
-- opts.standalone: the standalone DialogKey and XToLevel loaded before Clara (stand-ins, with
-- their saved settings); opts.clara: ClaraComboPointsDB; opts.saved: Clara's copies' settings.
local addonCalls = {}
local function Session(opts)
  first = #frames + 1
  for _, k in ipairs({ "ClaraDialogKeyDB", "DialogKeyNumyDB", "DialogKeyNS", "DialogKeyAPI", "ClaraXToLevelDB", "XToLevelDB",
    "XToLevel", "LibStub", "ClaraXToLevel_AverageFrame_Classic", "ClaraXToLevel_AverageFrame_Blocky_PlayerFrame" }) do rawset(env, k, nil) end
  rawset(env, "ClaraComboPointsDB", opts.clara)
  for k, v in pairs(opts.saved or {}) do rawset(env, k, v) end
  local standalone = {}
  if opts.standalone then
    rawset(env, "DialogKeyNumyDB", opts.standalone.dialogkey)
    rawset(env, "XToLevelDB", opts.standalone.xtolevel)
    standalone.dk = { standalone = true }
    standalone.xtl = { standalone = true, db = { keys = { char = "Melbeline - Realm" } } }
    rawset(env, "DialogKeyNS", standalone.dk); rawset(env, "XToLevel", standalone.xtl)
  end
  for i = #addonCalls, 1, -1 do addonCalls[i] = nil end
  local loaded = function(n) return opts.standalone ~= nil and (n == "DialogKey_Numy" or n == "XToLevel") end
  rawset(env, "C_AddOns", setmetatable({ IsAddOnLoaded = loaded,
    DisableAddOn = function(n, who) addonCalls[#addonCalls + 1] = "disable " .. n .. " " .. tostring(who) end,
    EnableAddOn = function(n, who) addonCalls[#addonCalls + 1] = "enable " .. n .. " " .. tostring(who) end,
    SaveAddOns = function() addonCalls[#addonCalls + 1] = "save" end },
    { __index = function() return function() return false end end }))
  if opts.notForever then rawset(env, "GetBuildInfo", function() return "12.0.1", "1", "", 120001 end)
  else rawset(env, "GetBuildInfo", function() return "1.60.1", "1", "Oct 1 2026", 16001 end) end
  for i = #registered, 1, -1 do registered[i] = nil end
  local ns = { L = setmetatable({}, { __index = function(_, k) return k end }) }
  ns.settingsCategory = { name = "Clara", GetID = function() return "Clara" end } -- (SettingsPage.lua runs first)
  for _, lib in ipairs({ "LibStub/LibStub.lua", "CallbackHandler-1.0/CallbackHandler-1.0.lua", "AceDB-3.0/AceDB-3.0.lua" }) do
    run(ADDON .. "/Libs/" .. lib, lib, ns)
  end
  run(ADDON .. "/QoL.lua", "QoL.lua", ns)
  for line in readfile(ADDON .. "/ClaraComboPoints.toc"):gmatch("[^\r\n]+") do
    local file = line:match("^(Libs\\AceShared%.lua)$") or line:match("^(Libs\\AceDB%-3%.0%-39\\AceDB%-3%.0%.lua)$") or line:match("^(Libs\\Ace[^\\]+\\[^\\]+%.xml)$") or line:match("^(Modules\\DialogKey\\.+)$") or line:match("^(Modules\\XToLevel\\.+)$")
    if file then
      local path = ADDON .. "/" .. file:gsub("\\", "/")
      if file:match("%.xml$") then xml(path, ns) else run(path, file, ns) end
    end
  end
  ns.sv = rawget(env, "ClaraComboPointsDB") or {} -- (Core.lua, at ADDON_LOADED)
  rawset(env, "ClaraComboPointsDB", ns.sv)
  return ns, standalone
end
local function fire(event, ...)
  for i = first, #frames do local f = frames[i]
    local h = f.__scripts and f.__scripts.OnEvent
    if h then h(f, event, ...) end
  end
end
local function has(list, text) for _, r in ipairs(list) do if r == text then return true end end return false end

-- 1. Built in, fresh install: both run, saved in Clara's own tables
local ns = Session({})
assert(ns.DialogKeyRuns and ns:QolState("dialogkey") == "on", "DialogKey runs")
assert(ns.XToLevelRuns and ns:QolState("xtolevel") == "on", "XToLevel runs")
assert(ns.Core == nil and ns.API == nil and ns.GetLocale == nil and ns.configPanelName == nil, "Clara's table left alone")
fire("ADDON_LOADED", "ClaraComboPoints")
local dk = rawget(env, "DialogKeyNS")
assert(type(dk) == "table" and dk.Core and dk.Core.db == rawget(env, "ClaraDialogKeyDB"), "DialogKey initialized, saved in ClaraDialogKeyDB")
assert(rawget(env, "DialogKeyNumyDB") == nil, "the standalone's table not used")
assert(dk.Core.db.keys and dk.Core.db.keys[1] == "SPACE", "its settings, with their defaults")
assert(env.SlashCmdList.DIALOGKEY, "/dialogkey")
assert(env.LibStub("LibVersionCheck-1.0", true) == nil, "no version check")
fire("PLAYER_LOGIN")
local x = rawget(env, "XToLevel")
assert(type(x) == "table" and x.db and type(rawget(env, "ClaraXToLevelDB")) == "table", "XToLevel started at login, saved in ClaraXToLevelDB")
assert(rawget(env, "XToLevelDB") == nil, "the standalone's table not used")
assert(rawget(env, "ClaraXToLevel_AverageFrame_Classic") and rawget(env, "ClaraXToLevel_AverageFrame_Blocky_PlayerFrame"), "its windows made")
assert(env.SlashCmdList.XTOLEVEL, "/xtl")
local shown = x.db.profile.averageDisplay
assert(shown.mode == 1 and shown.scale == 1 and shown.orientation == "h", "by default: Blocky, 100%, in a row")
assert(shown.backdrop and shown.header and shown.verbose and shown.colorText, "Classic: frame, header, verbose, colored")
assert(x.db.profile.general.allowDrag and x.db.profile.general.allowSettingsClick and shown.tooltip
  and not shown.combineTooltip and not shown.progressAsBars, "behavior: not locked, config on right-click, tooltip")
assert(shown.playerKills and shown.playerQuests and not shown.playerDungeons and not shown.playerBGs
  and not shown.playerBGOs and shown.playerProgress and shown.playerTimer, "kills, quests, progress, timer; no dungeons, battles, objectives")
assert(has(registered, "subcategory DialogKey of QOL_THEME_QUESTS"), "DialogKey's page under Quests and progress")
assert(has(registered, "subcategory XToLevel of QOL_THEME_QUESTS"), "XToLevel's page under Quests and progress")
print("settings: " .. table.concat(registered, "; "))
assert(#addonCalls == 0, "no addon turned off or on: " .. table.concat(addonCalls, ", "))
ns:OpenQol("dialogkey"); ns:OpenQol("xtolevel")
assert(#errors == 0, "no error: " .. table.concat(errors, " | "))
print("built in: both run, saved in ClaraDialogKeyDB and ClaraXToLevelDB, their pages under their theme")

-- 2. The standalones enabled: they run this session, Clara takes over from the next reload
local me = "Melbeline - Realm"
local standaloneDK = { keys = { "F" }, showGlow = false }
local standaloneXTL = { profileKeys = { [me] = "Default", ["Other - Realm"] = "Default" }, profiles = { Default = { general = { x = 1 } } },
  char = { [me] = { data = { marker = 7 } }, ["Other - Realm"] = { data = { marker = 9 } } } }
local standalone
ns, standalone = Session({ standalone = { dialogkey = standaloneDK, xtolevel = standaloneXTL } })
assert(not ns.DialogKeyRuns and not ns.XToLevelRuns, "Clara's copies dormant this session")
assert(ns:QolState("dialogkey") == "standalone" and ns:QolTakesOver("dialogkey") and ns:QolTakesOver("xtolevel"), "they take over")
assert(rawget(env, "DialogKeyNS") == standalone.dk and rawget(env, "XToLevel") == standalone.xtl, "the standalones' globals untouched")
assert(rawget(env, "ClaraXToLevel_AverageFrame_Classic") == nil, "no window of Clara's XToLevel")
assert(ns:QolStatusText(ns.QOL_MODULES[6]) == "QOL_TAKEOVER", "its status: takes over from the next reload")
fire("ADDON_LOADED", "ClaraComboPoints"); fire("PLAYER_LOGIN")
assert(has(addonCalls, "disable DialogKey_Numy Melbeline") and has(addonCalls, "disable XToLevel Melbeline") and has(addonCalls, "save"),
  "login: both turned off for this character (" .. table.concat(addonCalls, ", ") .. ")")
assert(ns.sv.qolTookOver.dialogkey["Melbeline-Realm"] and ns.sv.qolTookOver.xtolevel["Melbeline-Realm"], "kept, to be turned back on")
fire("PLAYER_LOGOUT")
local cdk = rawget(env, "ClaraDialogKeyDB")
assert(type(cdk) == "table" and cdk.keys[1] == "F" and cdk.showGlow == false and cdk ~= standaloneDK, "DialogKey's settings carried over")
local cx = rawget(env, "ClaraXToLevelDB")
assert(cx.char[me].data.marker == 7 and cx.char["Other - Realm"] == nil and cx.profileKeys[me] == "Default"
  and cx.profiles.Default.general.x == 1, "XToLevel: this character's data and the profiles carried over")
-- turned off in Clara meanwhile: the standalones back on; on again: off again
for i = #addonCalls, 1, -1 do addonCalls[i] = nil end
ns:SetQolEnabled("dialogkey", false)
assert(has(addonCalls, "enable DialogKey_Numy Melbeline") and not (ns.sv.qolTookOver and ns.sv.qolTookOver.dialogkey), "module off: DialogKey back on")
assert(ns:QolStatusText(ns.QOL_MODULES[6]) == "QOL_STANDALONE", "its status: the standalone runs")
ns:SetQolEnabled("dialogkey", true)
assert(has(addonCalls, "disable DialogKey_Numy Melbeline") and ns.sv.qolTookOver.dialogkey["Melbeline-Realm"], "on again: off again")
assert(#errors == 0, "no error: " .. table.concat(errors, " | "))
print("standalones enabled: they run this session, turned off for this character, settings carried over; back on with the module off")

-- 3. The next session: the standalones off, Clara's copies run with the settings carried over
local tookOver = ns.sv.qolTookOver
ns = Session({ clara = { qolTookOver = tookOver }, saved = { ClaraDialogKeyDB = cdk, ClaraXToLevelDB = cx } })
assert(ns.DialogKeyRuns and ns.XToLevelRuns, "the next session: Clara's copies run")
fire("ADDON_LOADED", "ClaraComboPoints"); fire("PLAYER_LOGIN")
dk = rawget(env, "DialogKeyNS")
assert(dk.Core.db.keys[1] == "F" and dk.Core.db.showGlow == false, "with DialogKey's settings")
x = rawget(env, "XToLevel")
assert(x.db.char.data.marker == 7, "with this character's XToLevel data")
assert(#addonCalls == 0, "nothing turned off or on")
ns:SetQolEnabled("xtolevel", false)
assert(has(addonCalls, "enable XToLevel Melbeline"), "turned off in Clara: the standalone XToLevel back on (from the next reload)")
assert(#errors == 0, "no error: " .. table.concat(errors, " | "))
print("next session: Clara's copies run, with the settings carried over")

-- 4. Turned off in Clara, the standalones enabled: they run, nothing taken over
ns = Session({ clara = { qol = { dialogkey = false, xtolevel = false } }, standalone = { dialogkey = {}, xtolevel = {} } })
assert(not ns:QolTakesOver("dialogkey") and ns:QolState("dialogkey") == "standalone", "off: the standalone runs")
fire("ADDON_LOADED", "ClaraComboPoints"); fire("PLAYER_LOGIN"); fire("PLAYER_LOGOUT")
assert(#addonCalls == 0 and rawget(env, "ClaraDialogKeyDB") == nil, "nothing turned off, nothing copied")
ns = Session({ clara = { qol = { dialogkey = false, xtolevel = false } } })
assert(not ns.DialogKeyRuns and rawget(env, "DialogKeyNS") == nil and rawget(env, "XToLevel") == nil, "off, no standalone: nothing loaded")
print("off: nothing taken over, nothing loaded")

-- 5. Not WoW Forever
ns = Session({ notForever = true, standalone = { dialogkey = {}, xtolevel = {} } })
assert(ns:QolState("dialogkey") == "unavailable" and not ns:QolTakesOver("dialogkey"), "unavailable")
fire("PLAYER_LOGIN")
assert(#addonCalls == 0, "nothing turned off")
assert(#errors == 0, "no error: " .. table.concat(errors, " | "))
print("not Forever: unavailable, nothing turned off")
print("ALL OK")
