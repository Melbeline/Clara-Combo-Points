-- Minimal WoW API mock for running Clara Combo Points outside the game.
-- Unknown widget methods raise errors so typos are caught.

local M = { frames = {}, regions = {}, eventFrames = {}, log = {} }
_G.MOCK = M

-- secret values ---------------------------------------------------------------
local secretMT = {}
local function boom() error("operation on secret value", 2) end
for _, k in ipairs({ "__add", "__sub", "__mul", "__div", "__mod", "__pow", "__unm", "__concat", "__len", "__eq", "__lt", "__le", "__index", "__newindex", "__call" }) do
  secretMT[k] = boom
end
secretMT.__tostring = function() return "<secret>" end
function M.Secret(v) return setmetatable({ __v = v }, secretMT) end
local function reveal(v) if getmetatable(v) == secretMT then return rawget(v, "__v") end return v end
M.reveal = reveal
function issecretvalue(v) return getmetatable(v) == secretMT end
-- (the game's other secret-value functions, as an addon's code sees them, tainted: a secret is not its to read, any
-- other value is; a table is secret only when a test makes one so, MOCK.SecretTable)
function M.SecretTable(t) rawset(t, "__secretTable", true) return t end
function issecrettable(t) return type(t) == "table" and not issecretvalue(t) and rawget(t, "__secretTable") == true end
function canaccessvalue(v) return not issecretvalue(v) end
function canaccesstable(t) return not issecretvalue(t) and not issecrettable(t) end
function canaccesssecrets() return false end
function hasanysecretvalues(...)
  for i = 1, select("#", ...) do if issecretvalue((select(i, ...))) then return true end end
  return false
end
function secretwrap(...)
  local n, t = select("#", ...), { ... }
  for i = 1, n do t[i] = M.Secret(t[i]) end
  return unpack(t, 1, n)
end
function scrubsecretvalues(...)
  local n, t = select("#", ...), { ... }
  for i = 1, n do if issecretvalue(t[i]) then t[i] = nil end end
  return unpack(t, 1, n)
end

-- game state ----------------------------------------------------------------
M.state = {
  class = "ROGUE", energy = 100, energyMax = 100,
  target = nil, -- { cp = n, dead = false, hostile = true, feign = false }
  secret = false, playerCP = 0, inCombat = false,
  physH = 1359, uiScale = 0.71, locale = "frFR",
}
local S = M.state

Enum = { PowerType = { Mana = 0, Rage = 1, Energy = 3, ComboPoints = 4 }, CombatLogMessageOrder = { Newest = 0, Oldest = 1 }, AddOnRestrictionState = { Inactive = 0, Activating = 1, Active = 2 } }
-- WoW Forever's own numbers (Blizzard_APIDocumentationGenerated, BagIndexConstants, BankConstants): -1 is the keyring,
-- the character bank's tabs 6 to 14, the account bank's 15 to 23; never another version's
Enum.BagIndex = { Accountbanktab = -3, Characterbanktab = -2, Keyring = -1, Backpack = 0, Bag_1 = 1, Bag_2 = 2, Bag_3 = 3,
  Bag_4 = 4, ReagentBag = 5 }
for i = 1, 9 do Enum.BagIndex["CharacterBankTab_" .. i] = 5 + i; Enum.BagIndex["AccountBankTab_" .. i] = 14 + i end
Enum.BankType = { Character = 0, Guild = 1, Account = 2 }
-- WoW Forever's project (Blizzard_ProjectConstants: Camelot\ProjectConstants.lua, loaded for game type camelot):
-- never Retail's 1, never Classic's 2
WOW_PROJECT_MAINLINE, WOW_PROJECT_CLASSIC, WOW_PROJECT_CAMELOT = 1, 2, 18
WOW_PROJECT_ID = WOW_PROJECT_CAMELOT
-- WoW Forever's bank (C_Bank): viewable, not locked; the tabs bought as a test sets them (MOCK.bankTabs[kind] = { 6, 7 }),
-- none told otherwise
C_Bank = { CanViewBank = function() return true end, FetchBankLockedReason = function() return nil end,
  FetchPurchasedBankTabData = function(kind)
    local list = {}
    for _, id in ipairs(M.bankTabs and M.bankTabs[kind] or {}) do list[#list + 1] = { ID = id, bankType = kind } end
    return list
  end }
-- The game's aura buttons (and everything in them) are closed to addons while auras are
-- secret: a call counts in M.restrictedWhileSecret (the game would refuse it).
local function Guard(obj)
  if M.gameCall or not (C_Secrets and C_Secrets.ShouldAurasBeSecret()) then return end
  local f = obj
  while f do
    if rawget(f, "_restricted") then
      M.restrictedWhileSecret = (M.restrictedWhileSecret or 0) + 1
      return
    end
    f = rawget(f, "_parent")
  end
end
M.Guard = Guard
function UnitClass() return "Rogue", S.class end
function UnitFactionGroup(u) return S.faction or "Alliance", S.faction or "Alliance" end
-- WoW Forever as it is (build 1.60.1.71427 of 14 December 2026; the player's own files of 3 December), the only version Clara is
-- for: its build (toc 16001), no realm's name the whole session, names with a surname (unique in the region), its
-- game rules telling its world (S.world: "PvE" by default, "PvP", "RP", "RPPvP", "Hardcore")
function GetBuildInfo() return "1.60.1", "71427", "Dec 14 2026", 16001 end
function GetRealmName() return "" end
function GetNormalizedRealmName() return "" end
function RegionalUniqueNamesEnabled() return true end
function GetCurrentRegionName() return "EU" end
Constants = Constants or {}
Constants.CharacterNameSeparatorConsts = Constants.CharacterNameSeparatorConsts
  or { CHARACTERNAME_SURNAME_SEPARATOR = " ", CHARACTERNAME_REALMNAME_SEPARATOR = "-" }
Enum.GameRule = { HardcoreRuleset = 901, RPRuleset = 902, PvPRuleset = 903 }
C_GameRules = { IsGameRuleActive = function(rule)
  local w = S.world or "PvE"
  if rule == 901 then return w == "Hardcore" end
  if rule == 902 then return w == "RP" or w == "RPPvP" end
  if rule == 903 then return w == "PvP" or w == "RPPvP" end
  return false
end, GetActiveGameMode = function() return 0 end,
  -- Character Models (Options > System > Preset): one choice for the whole account, changed live (S.sd: true Standard
  -- Definition; S.sdOffered false: the game offers no choice); M.sdSets: each change, { value, where }
  IsSDHDToggleEnabled = function() return S.sdOffered ~= false end,
  AccountHasSDEnabled = function() return S.sd ~= false end,
  SetSDHDToggleValue = function(sd, where)
    if type(sd) ~= "boolean" or type(where) ~= "number" then error("SetSDHDToggleValue: bad arguments", 2) end
    S.sd = sd
    M.sdSets = M.sdSets or {}
    M.sdSets[#M.sdSets + 1] = { sd, where }
  end }
Enum.SdToggleUsageLocationUI = { BeforeLogin = 0, CharacterCreation = 1, BarberShop = 2, OptionsMenu = 3 }
function UnitRace(u) return "Human", "Human" end
function GetCurrentRegion() return 3 end
-- Hardware events: a click, a key, a menu entry or a dialog's button the player uses (M.Press, M.Key, M.MenuPick,
-- M.PopupClick, a Click() from the test's own code, M.Hardware). WoW Forever does some things only within one: a reload
-- of the interface asked from a timer or an event is blocked (ADDON_ACTION_BLOCKED, as BugSack showed it from
-- AltSetup.lua): nothing done, M.blocked records it. An event or a timer run meanwhile is no hardware event.
M.hw = 0
function M.Hardware(fn, ...)
  local was, n, args = M.hw, select("#", ...), { ... }
  M.hw = was + 1
  local r = { xpcall(function() return fn(unpack(args, 1, n)) end, debug.traceback) }
  M.hw = was
  if not r[1] then error(r[2], 0) end
  return unpack(r, 2, table.maxn(r))
end
-- (an event, a timer, a frame's update: the player's press is over. An error left through: M.Hardware above it, if
-- any, puts its count back)
local function Restore(was, ...) M.hw = was; return ... end
function M.NoHardware(fn, ...)
  local was = M.hw
  M.hw = 0
  return Restore(was, fn(...))
end
local function Reload(name)
  if M.hw <= 0 then M.Block(name .. " (no click or key: a reload needs one)") return end
  M.reloaded = (M.reloaded or 0) + 1
end
function ReloadUI() Reload("ReloadUI") end
C_UI = C_UI or {}
function C_UI.Reload() Reload("C_UI.Reload") end -- (the same reload, as the game's /reload asks it)
-- spells the character knows (S.knownSpells[id] = true), shapeshift form index (S.form)
function IsPlayerSpell(id) return (S.knownSpells or {})[id] == true end
function GetShapeshiftForm() return S.form or 0 end
function UnitName(u) if u == "target" and S.target then return S.target.name or "Target" end if u == "player" then return "Lola" end end
function UnitIsUnit(a, b) return a == b end
-- secure state drivers: M.stateDrivers[frame] = { state, value }
M.stateDrivers = {}
M.stateDriverList = setmetatable({}, { __mode = "k" })
function RegisterStateDriver(frame, state, value)
  M.stateDrivers[frame] = { state, value }
  -- (every driver of a frame, by its state: M.stateDriverList[frame][state])
  M.stateDriverList[frame] = M.stateDriverList[frame] or {}
  M.stateDriverList[frame][state] = value
end
function UnregisterStateDriver(frame, state)
  M.stateDrivers[frame] = nil
  if M.stateDriverList[frame] then M.stateDriverList[frame][state] = nil end
end
-- the action slots: S.actions[slot] = { kind, id } ("spell", 9881); the main bar's page: S.actionPage (1 by default)
function GetActionInfo(slot) local a = (S.actions or {})[slot] if a then return a[1], a[2], a[3] end end
C_ActionBar = C_ActionBar or {}
C_ActionBar.GetActionBarPage = function() return S.actionPage or 1 end
GetActionBarPage = C_ActionBar.GetActionBarPage
function SecureHandlerSetFrameRef(frame, name, ref) frame:SetAttribute("frameref-" .. name, ref) end
-- chat: M.sent holds what was sent ({ text, chatType })
M.sent = {}
C_ChatInfo = C_ChatInfo or {}
C_ChatInfo.SendChatMessage = function(text, chatType) table.insert(M.sent, { text, chatType }) end
ERR_LEARN_ABILITY_S = "You have learned a new ability: %s."
ERR_LEARN_SPELL_S = "You have learned a new spell: %s."
ERR_LEARN_PASSIVE_S = "You have learned a new passive effect: %s."
-- the Lua functions WoW's engine adds that its API documentation leaves out (every client has them):
--  * the error handler: by default it keeps the error (M.luaErrors), as the game shows it without stopping;
--  * securecall/securecallfunction: call a function, an error going to the error handler (the caller goes on);
--    secureexecuterange: each key and value of a table, so; issecurevariable: an addon's variable is not secure.
--  * xpcall passes its extra arguments to the function (Lua 5.1's drops them: AceAddon's safecall needs them).
local rawXpcall = xpcall
function xpcall(fn, handler, ...)
  local n = select("#", ...)
  if n == 0 then return rawXpcall(fn, handler) end
  local args = { ... }
  return rawXpcall(function() return fn(unpack(args, 1, n)) end, handler)
end
M.luaErrors = {}
M.luaErrorStacks = {} -- (each error's first stack, its addon's lines: where it came from)
local errorHandler = function(msg)
  local m = tostring(msg)
  table.insert(M.luaErrors, m)
  if M.luaErrorStacks[m] == nil then
    local where = {}
    for line in debug.traceback("", 2):gmatch("[^\n]+") do
      if #where < 4 and not line:find("<python>", 1, true) and not line:find("[C]", 1, true) and line:find("%.lua:%d") then
        where[#where + 1] = line:gsub("^%s+", "")
      end
    end
    M.luaErrorStacks[m] = table.concat(where, " < ")
  end
  return msg
end
function geterrorhandler() return errorHandler end
function seterrorhandler(fn) assert(type(fn) == "function", "Usage: seterrorhandler(errfunc)"); errorHandler = fn end
local function secureCall(fn, ...)
  if type(fn) == "string" then fn = _G[fn] end
  local r = { xpcall(fn, function(e) return errorHandler(e) end, ...) }
  if r[1] then return unpack(r, 2, table.maxn(r)) end
end
securecall, securecallfunction = secureCall, secureCall
function secureexecuterange(t, fn, ...) for k, v in pairs(t) do secureCall(fn, k, v, ...) end end
function issecurevariable(t, k)
  if k == nil then return false, "*** ForceTaint_Strong ***" end
  return false, "*** ForceTaint_Strong ***"
end
function issecure() return false end
-- (the table, string and math extras its Lua has: table.create/count (table.wipe with wipe), the UTF-8 string helpers, fastrandom, PI)
function table.create(narr, nrec) return {} end
function table.count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
function strlenutf8(s) local _, n = tostring(s):gsub("[^\128-\191]", "") return n end
function strcmputf8i(a, b) a, b = tostring(a):lower(), tostring(b):lower() if a == b then return 0 end return a < b and -1 or 1 end
fastrandom = math.random
PI = math.pi
function debuglocals() return "" end
-- (assertsafe: a failed check goes to the error handler, the caller goes on)
function assertsafe(cond, msg, ...) if not cond then errorHandler(msg and string.format(tostring(msg), ...) or "assertion failed!") end return cond end
function forceinsecure() end
function scrub(...)
  local out = { n = select("#", ...), ... }
  for i = 1, out.n do local ty = type(out[i]); if ty ~= "string" and ty ~= "number" and ty ~= "boolean" then out[i] = nil end end
  return unpack(out, 1, out.n)
end
function strsplittable(sep, s, n) return { strsplit(sep, s, n) } end
function debugprofilestart() end
-- secure function hooks. (A hook an addon made before a /reload (the addon loaded again: M.LoadAddon) is gone, as the
-- game's Lua starts afresh; a test's own, made before any load, stays.)
local function liveHook(gen) return gen == 0 or gen == (M.addonLoads or 0) end
M.LiveHook = liveHook
function M.Stale(f) return f._gen ~= nil and not liveHook(f._gen) end
function hooksecurefunc(a, b, c)
  local t, name, fn = _G, a, b
  if type(a) == "table" then t, name, fn = a, b, c end
  local old = t[name]
  if type(old) ~= "function" then return end
  local gen = M.addonLoads or 0
  t[name] = function(...) local r = { old(...) }; if liveHook(gen) then fn(...) end; return unpack(r) end
end
function UnitExists(u) if u == "target" then return S.target ~= nil end return u == "player" end
function UnitIsDead(u) return u == "target" and S.target and S.target.dead or false end
function UnitIsFeignDeath(u) return u == "target" and S.target and S.target.feign or false end
function UnitCanAttack(a, b) return b == "target" and S.target and S.target.hostile or false end
local function wrap(v) if S.secret then return M.Secret(v) end return v end
function UnitPower(u, p)
  if p == 3 then return wrap(math.floor(S.energy)) end
  if p == 1 then return wrap(math.floor(S.rage or 0)) end
  if p == 4 then return wrap(S.playerCP) end
  if p == 0 then return wrap(S.mana or 0) end
  return 0
end
function UnitHealth(u) return wrap(u == "player" and (S.health or 1000) or 0) end
function UnitHealthMax(u) return wrap(u == "player" and (S.healthMax or 1000) or 0) end
function UnitPowerType(u) local pt = S.powerType or 3; if S.secretPowerType then return M.Secret(pt) end return pt end
function UnitPowerMax(u, p) if p == 3 then return wrap(S.energyMax) end if p == 1 then return wrap(S.rageMax or 100) end if p == 0 then return wrap(S.manaMax or 0) end return 5 end
function UnitAffectingCombat(u) return S.inCombat end
function IsShiftKeyDown() return M.shift end
-- cursor in screen pixels (UIParent effective scale applied by the caller, like the client)
function GetCursorPosition() return M.cursorX or 0, M.cursorY or 0 end
function IsMouseButtonDown(b) return M.mouseDown == true end
-- M.cursorSpell: spell ID picked up in the spellbook
-- M.cursorItem: item ID picked up in the bags
function GetCursorInfo()
  if M.cursorSpell then return "spell", 12, "spell", M.cursorSpell end
  if M.cursorItem then return "item", M.cursorItem, "|Hitem:" .. M.cursorItem .. "|h[x]|h" end
end
function ClearCursor()
  local had = M.cursorSpell ~= nil or M.cursorItem ~= nil
  M.cursorSpell, M.cursorItem = nil, nil
  if had and M.eventFrames then M.Fire("CURSOR_CHANGED") end
end
C_Texture = { GetAtlasInfo = function(atlas)
  return { file = "ATLAS:" .. atlas, leftTexCoord = 0, rightTexCoord = 1, topTexCoord = 0, bottomTexCoord = 1, width = 46, height = 45 }
end }
-- is the cursor over a shown region (its rect, as the game's IsMouseOver)?
function M.MouseOver(r)
  if not r:IsVisible() then return false end
  M.ResetLayout()
  local l, b, w, h = M.AbsRect(r)
  local x, y = M.cursorX or 0, M.cursorY or 0
  return x >= l and x <= l + w and y >= b and y <= b + h
end
-- an options group box: the tooltip-border backdrop, or the character sheet's bronze border art
function M.IsGroupBox(f)
  if f._backdrop and f._backdrop.edgeFile and f._backdrop.edgeFile:find("Tooltip") then return true end
  return f.border ~= nil and f.border._atlas == "common-insideframe"
end
-- puts the cursor on the centre of a region
function M.CursorOn(r, dx)
  M.ResetLayout()
  local l, b, w, h = M.AbsRect(r)
  M.cursorX, M.cursorY = l + w / 2 + (dx or 0), b + h / 2
end

-- spells: id -> { name, icon, rage cost }; names are per client language in the real game
M.SPELLS = {
  [78] = { "Heroic Strike", 132282, 15 }, [11567] = { "Heroic Strike", 132282, 15 }, [845] = { "Cleave", 132338, 20 },
  [6807] = { "Maul", 132136, 15 }, [9881] = { "Maul", 132136, 15 }, [22842] = { "Frenzied Regeneration", 132091, 0 },
  [1464] = { "Slam", 132340, 15 }, [7386] = { "Sunder Armor", 132363, 15 }, [11597] = { "Sunder Armor", 132363, 15 },
  [1160] = { "Demoralizing Shout", 132366, 10 }, [1715] = { "Hamstring", 132316, 10 }, [6673] = { "Battle Shout", 132333, 10 },
  [2687] = { "Bloodrage", 132277, 0 }, [6774] = { "Slice and Dice", 132306, 0 }, [1943] = { "Rupture", 132302, 0 },
  [139] = { "Renew", 135953, 0 }, [425270] = { "Renew", 135953, 0 }, [6074] = { "Renew", 135953, 0 }, [6075] = { "Renew", 135953, 0 },
  [774] = { "Rejuvenation", 136081, 0 }, [1058] = { "Rejuvenation", 136081, 0 },
  [1243] = { "Power Word: Fortitude", 135987, 0 }, [1244] = { "Power Word: Fortitude", 135987, 0 },
  [6788] = { "Weakened Soul", 136066, 0 }, [8921] = { "Moonfire", 136096, 0 }, [8924] = { "Moonfire", 136096, 0 },
  [16870] = { "Clearcasting", 136170, 0 },
  [768] = { "Cat Form", 132115, 0 }, [5487] = { "Bear Form", 132276, 0 }, [9634] = { "Dire Bear Form", 132276, 0 },
  [1238122] = { "Feral Charge", 132183, 5 }, [1082] = { "Claw", 132140, 0 }, [2457] = { "Battle Stance", 132349, 0 },
  [71] = { "Defensive Stance", 132341, 0 }, [100] = { "Charge", 132337, 0 },
  [8017] = { "Rockbiter Weapon", 136086, 0 }, [16314] = { "Rockbiter Weapon", 136086, 0 },
  [8232] = { "Windfury Weapon", 136018, 0 }, [8233] = { "Windfury Weapon", 136018, 0 }, [8024] = { "Flametongue Weapon", 135814, 0 },
  [8679] = { "Instant Poison", 132273, 0 }, [17538] = { "Elixir of the Mongoose", 134812, 0 }, [17534] = { "Healing Potion", 134833, 0 },
  [25122] = { "Brilliant Wizard Oil", 134727, 0 }, [99002] = { "Forever Venom", 132290, 0 },
  [403] = { "Lightning Bolt", 136048, 0 }, [331] = { "Healing Wave", 136052, 0 }, [8042] = { "Earth Shock", 136026, 0 },
  -- the General tab and the races
  [6603] = { "Attack", 133478, 0 }, [5019] = { "Shoot", 132317, 0 }, [75] = { "Auto Shot", 135493, 0 },
  [2383] = { "Find Herbs", 133939, 0 }, [2580] = { "Find Minerals", 136025, 0 },
  [1259799] = { "Elune's Light", 136057, 0 }, [20580] = { "Shadowmeld", 132089, 0 },
  [1259718] = { "Will to Survive", 136129, 0 }, [20600] = { "Perception", 136090, 0 },
  [1259823] = { "Eureka!", 4226119, 0 }, [20589] = { "Escape Artist", 132309, 0 },
  [20594] = { "Stoneform", 136225, 0 }, [3481] = { "Find Treasure", 135727, 0 },
  [1259705] = { "Read Leyline", 236219, 0 }, [1259416] = { "Walk on Air", 132845, 0 },
  [20577] = { "Cannibalize", 132278, 0 }, [7744] = { "Will of the Forsaken", 136187, 0 },
  [20549] = { "War Stomp", 132368, 0 }, [20572] = { "Blood Fury", 135726, 0 }, [1299026] = { "Shatter Curse", 136082, 0 },
  [20554] = { "Berserking", 135727, 0 }, [1260270] = { "Rapid Regeneration", 1850550, 0 }, [1259686] = { "Skysight", 1029587, 0 },
  [1038] = { "Salvation", 135967, 0 }, [25895] = { "Mass Salvation", 135910, 0 },
  [1784] = { "Stealth", 132320, 0 }, [5215] = { "Prowl", 132089, 0 }, [6770] = { "Sap", 132310, 0 },
  [9005] = { "Pounce", 132142, 0 },
}
-- specialisations: S.spec (index), S.specNames = { name, ... } (the character's class)
C_SpecializationInfo = C_SpecializationInfo or {}
C_SpecializationInfo.GetSpecialization = function() return S.spec end
C_SpecializationInfo.GetSpecializationInfo = function(n) return 100 + n, (S.specNames or {})[n] end
-- dual spec: S.specGroups (1 until unlocked), S.activeSpecGroup; a switch asked is kept in M.specSwitches (the game
-- casts it, then ACTIVE_TALENT_GROUP_CHANGED: a test does that part)
function GetNumSpecGroups() return S.specGroups or 1 end
C_SpecializationInfo.GetActiveSpecGroup = function() return S.activeSpecGroup or 1 end
C_SpecializationInfo.SetActiveSpecGroup = function(group)
  if type(group) ~= "number" then error("Usage: C_SpecializationInfo.SetActiveSpecGroup(groupIndex)", 2) end
  M.specSwitches = M.specSwitches or {}
  table.insert(M.specSwitches, group)
end
function GetSpecializationInfoForClassID(classID, n) return 200 + n, (S.classSpecNames or {})[classID .. ":" .. n] end
-- the group finder's search languages (not in the documentation: the game's own LFGList.lua:2426 calls it): S.lfgLanguages
C_LFGList = C_LFGList or {}
C_LFGList.GetAvailableLanguageSearchFilter = function() return S.lfgLanguages or { "deDE", "enUS", "esES", "frFR", "itIT", "ptBR", "ruRU" } end
-- (and the languages searched: the player's own, kept by the client; LFGList.lua:2427, 2701)
C_LFGList.GetDefaultLanguageSearchFilter = function()
  local on = {}
  for code, v in pairs(S.lfgSearchLanguages or { [GetLocale()] = true }) do on[code] = v end
  return on
end
C_LFGList.SaveLanguageSearchFilter = function(enabled) S.lfgSearchLanguages = CopyTable(enabled or {}) end
-- (three more the game's own code calls and its documentation leaves out, Blizzard_LFGVanilla_Browse.lua:493/1069,
-- Listing.lua:764: the categories and activities offered, a listing's members by role; the state's, else one category,
-- the dungeons, of two activities, and an empty listing)
C_LFGList.GetAvailableCategories = function(filter) return CopyTable(S.lfgCategories or { 2 }) end
C_LFGList.GetAvailableActivities = function(categoryID, groupID, filter)
  local all = S.lfgActivities or { [2] = { 796, 797 } }
  return CopyTable(categoryID and all[categoryID] or {})
end
C_LFGList.GetSearchResultMemberCounts = function(resultID)
  local c = S.lfgMemberCounts and S.lfgMemberCounts[resultID]
  return c and CopyTable(c) or { TANK = 0, HEALER = 0, DAMAGER = 0, NOROLE = 0, TANK_REMAINING = 1, HEALER_REMAINING = 1, DAMAGER_REMAINING = 3 }
end
-- the stance bar: S.forms = { spell ID, ... } (a druid's forms, a warrior's stances)
function GetNumShapeshiftForms() return #(S.forms or {}) end
function GetShapeshiftFormInfo(i)
  local id = (S.forms or {})[i]
  if id then return M.SPELLS[id] and M.SPELLS[id][2], S.form == i, true, id end
end
-- spell tooltips: S.tooltips[id] = { "line", ... } (else the spell's name alone)
C_TooltipInfo = C_TooltipInfo or {}
C_TooltipInfo.GetSpellByID = function(id)
  local lines = {}
  for _, text in ipairs((S.tooltips or {})[id] or { M.SPELLS[id] and M.SPELLS[id][1] or "?" }) do
    lines[#lines + 1] = { leftText = text }
  end
  M.tooltipReads = (M.tooltipReads or 0) + 1
  return { lines = lines }
end
M.HARMFUL = { ["Sunder Armor"] = true, ["Hamstring"] = true, ["Demoralizing Shout"] = true, ["Rupture"] = true, ["Moonfire"] = true }
M.HELPFUL = { ["Battle Shout"] = true, ["Bloodrage"] = true, ["Slice and Dice"] = true, ["Renew"] = true, ["Rejuvenation"] = true,
  ["Power Word: Fortitude"] = true }
M.KNOWN = { ["Heroic Strike"] = 11567, ["Sunder Armor"] = 11597, ["Maul"] = 9881, ["Cleave"] = 845, ["Slam"] = 1464,
  ["Bloodrage"] = 2687, ["Hamstring"] = 1715, ["Battle Shout"] = 6673, ["Demoralizing Shout"] = 1160 }
local function spellRow(spell)
  if type(spell) == "number" then return M.SPELLS[spell], spell end
  local id = M.KNOWN[spell]
  if id then return M.SPELLS[id], id end
end
C_Spell = {
  -- picked up: on the cursor (M.cursorSpell), if the character knows it and it is not passive
  PickupSpell = function(id)
    if (S.knownSpells or {})[id] and not (S.passiveSpells or {})[id] then M.cursorSpell = id; M.Fire("CURSOR_CHANGED") end
  end,
  GetSpellName = function(spell) local r = spellRow(spell); return r and r[1] end,
  GetSpellSubtext = function(spell) return (S.subtexts or {})[spell] end,
  GetSpellTexture = function(spell) local r = spellRow(spell); return r and r[2] end,
  GetSpellInfo = function(spell) local r, id = spellRow(spell); if r then return { name = r[1], spellID = id, iconID = r[2] } end end,
  -- S.cooldowns[name] = { start, duration, gcd }; S.charges[name] = { current, max }
  GetSpellCooldown = function(spell)
    local r, id = spellRow(spell); if not r then return nil end
    local cd = (S.cooldowns or {})[r[1]]
    if not cd then return { startTime = 0, duration = 0, isEnabled = true, isActive = false, modRate = 1 } end
    local info = { startTime = cd[1], duration = cd[2], isEnabled = true, isActive = cd[2] > 0, modRate = 1, isOnGCD = cd[3] or false }
    if S.secretCooldowns then info.startTime = M.Secret(cd[1]); info.duration = M.Secret(cd[2]) end
    return info
  end,
  GetSpellCooldownDuration = function(spell, ignoreGCD)
    local r = spellRow(spell); if not r then return nil end
    local cd = (S.cooldowns or {})[r[1]]
    if not cd or (cd[3] and ignoreGCD) then return { _start = 0, _duration = 0 } end
    return { _start = cd[1], _duration = cd[2] }
  end,
  GetSpellCharges = function(spell)
    local r = spellRow(spell); if not r then return nil end
    local c = (S.charges or {})[r[1]]
    if not c then return nil end
    return { currentCharges = S.secretCooldowns and M.Secret(c[1]) or c[1], maxCharges = c[2], isActive = c[1] < c[2], cooldownStartTime = 0, cooldownDuration = 0, chargeModRate = 1 }
  end,
  IsSpellHarmful = function(spell) local r = spellRow(spell); return r ~= nil and M.HARMFUL[r[1]] == true end,
  IsSpellHelpful = function(spell) local r = spellRow(spell); return r ~= nil and M.HELPFUL[r[1]] == true end,
  IsCurrentSpell = function(spell)
    if type(spell) == "string" then local r, id = spellRow(spell); return id ~= nil and S.queued == id end
    return S.queued == spell
  end,
  GetSpellPowerCost = function(spell)
    local r, id = spellRow(spell); if not r then return nil end
    local mana = (S.manaCosts or {})[id]
    if mana then return { { type = 0, name = "MANA", cost = mana, minCost = mana } } end
    if r[3] == 0 then return {} end
    return { { type = 1, name = "RAGE", cost = r[3], minCost = r[3] } }
  end,
}
function UnitCastingInfo(u)
  local c = u == "player" and S.casting
  if not c then return nil end
  return M.SPELLS[c][1], M.SPELLS[c][1], M.SPELLS[c][2], 0, 1500, false, "cast", false, c
end
-- auras: S.auras[unit] = { { name =, icon =, applications =, duration =, expirationTime =, harmful =, id =, spellId = } }
-- (id: aura instance ID, else its index; S.secretAuras: hidden from addons, as in combat)
local function auraCopy(a, i)
  local copy = {}
  for k, v in pairs(a) do copy[k] = v end
  copy.auraInstanceID = a.id or i
  if S.secretFields then copy.applications = M.Secret(a.applications); copy.expirationTime = M.Secret(a.expirationTime) end
  return copy
end
-- (filter PLAYER: only the auras the player cast, a.source == "player"; others' have a.source "other")
local function auraFits(a, filter)
  filter = filter or ""
  if filter:find("PLAYER") and (a.source or "player") ~= "player" then return false end
  return (filter:find("HARMFUL") ~= nil) == (a.harmful == true)
end
local function auraByID(unit, id)
  for i, a in ipairs((S.auras or {})[unit] or {}) do if (a.id or i) == id then return a end end
end
C_UnitAuras = {
  GetAuraDataBySpellName = function(unit, name, filter)
    M.auraLookups = (M.auraLookups or 0) + 1
    if S.secretAuras then return nil end
    if unit == "target" and not S.target then return nil end
    for i, a in ipairs((S.auras or {})[unit] or {}) do
      if a.name == name and auraFits(a, filter) then return auraCopy(a, i) end
    end
  end,
  GetAuraDataByIndex = function(unit, index, filter)
    if S.secretAuras then return nil end
    local n = 0
    for i, a in ipairs((S.auras or {})[unit] or {}) do
      if auraFits(a, filter) then n = n + 1; if n == index then return auraCopy(a, i) end end
    end
  end,
  GetUnitAuraInstanceIDs = function(unit, filter)
    if unit == "target" and not S.target then return nil end
    local ids = {}
    for i, a in ipairs((S.auras or {})[unit] or {}) do if auraFits(a, filter) then ids[#ids + 1] = a.id or i end end
    return ids
  end,
  GetAuraDuration = function(unit, id)
    local a = auraByID(unit, id)
    if a and a.duration then return { _start = a.expirationTime - a.duration, _duration = a.duration } end
  end,
  GetAuraApplicationDisplayCount = function(unit, id, minCount) return M.Secret("x") end,
}
function UnitGUID(u)
  if u == "player" then return "Player-1" end
  if u == "target" and S.target then return S.target.guid or "Creature-1" end
end
-- the game's menus: M.menu holds the last one opened; M.MenuPick(text) clicks an entry
-- Each Create* gives the entry's description, as the game's (Blizzard_Menu's MenuElementDescriptionProxyMixin): its
-- entries (a submenu) in .items, the client's methods as its code writes them (SetEnabled, IsEnabled, SetData,
-- SetResponder, SetTooltip...); the client's others it has do nothing but count their calls (M.mixinCalls
-- ["MenuElementDescription:Name"]); a name the client's descriptions do not have is not there.
local MenuElement = {}
local MENU_ELEMENT_API = {}
for n in ([[SetRadio IsRadio SetCheckbox IsCheckbox SetIsSelected IsSelected SetCanSelect CanSelect SetSelectionIgnored
  IsSelectionIgnored SetSoundKit GetSoundKit SetShouldRespondIfSubmenu ShouldRespondIfSubmenu SetShouldPlaySoundOnSubmenuClick
  ShouldPlaySoundOnSubmenuClick SetOnEnter HookOnEnter GetOnEnter HandleOnEnter SetOnLeave HookOnLeave GetOnLeave HandleOnLeave
  SetEnabled IsEnabled ShouldPollEnabled SetData GetData SetResponder HasResponder HookResponder SetResponse GetDefaultResponse
  Pick SetElementFactory SetFinalizeGridLayout DeactivateSubmenu CanOpenSubmenu ForceOpenSubmenu HasElements AddInitializer
  SetFinalInitializer AddResetter SetMinimumWidth GetMinimumWidth SetMaximumWidth SetGridMode SetScrollMode GetTooltipFrame
  GetTag SetTag EnumerateElementDescriptions SetTooltip SetTitleAndTextTooltip QueueTitle QueueDivider QueueSpacer
  ClearQueuedDescriptions AddQueuedDescription]]):gmatch("%S+") do MENU_ELEMENT_API[n] = true end
MenuElement.__index = function(self, k)
  local m = rawget(MenuElement, k)
  if m ~= nil then return m end
  if MENU_ELEMENT_API[k] then
    return function()
      local id = "MenuElementDescription:" .. k
      M.mixinCalls = M.mixinCalls or {}
      M.mixinCalls[id] = (M.mixinCalls[id] or 0) + 1
    end
  end
end
local function menuInsert(self, item)
  item.items = item.items or {}
  item.initializers = item.initializers or {}
  table.insert(self.items, setmetatable(item, MenuElement))
  return item
end
function MenuElement:CreateTitle(text, color) return menuInsert(self, { kind = "title", text = text, color = color }) end
function MenuElement:CreateDivider() return menuInsert(self, { kind = "divider" }) end
function MenuElement:CreateSpacer(extent) return menuInsert(self, { kind = "spacer", extent = extent }) end
function MenuElement:CreateTemplate(template) return menuInsert(self, { kind = "template", template = template }) end
function MenuElement:CreateRadio(text, isSelected, setSelected, data)
  return menuInsert(self, { kind = "radio", text = text, isSelected = isSelected, setSelected = setSelected, data = data })
end
function MenuElement:CreateCheckbox(text, isSelected, setSelected, data)
  return menuInsert(self, { kind = "checkbox", text = text, isSelected = isSelected, setSelected = setSelected, data = data })
end
function MenuElement:CreateButton(text, callback, data) -- (its submenu: its entries in .items)
  return menuInsert(self, { kind = "button", text = text, callback = callback, data = data })
end
-- (the game's other styles of the same entries: a radio in gold text with no dot, a highlighted button)
function MenuElement:CreateHighlightRadio(text, isSelected, setSelected, data)
  return menuInsert(self, { kind = "radio", text = text, isSelected = isSelected, setSelected = setSelected, data = data })
end
function MenuElement:CreateHighlightButton(text, callback, data) return self:CreateButton(text, callback, data) end
function MenuElement:CreateRedHighlightButton(text, callback, data) return self:CreateButton(text, callback, data) end
function MenuElement:AddInitializer(fn) table.insert(self.initializers, fn) end
function MenuElement:SetEnabled(isEnabled) self.isEnabled = isEnabled end
function MenuElement:IsEnabled()
  if self.isEnabled == nil then return true end
  if type(self.isEnabled) == "boolean" then return self.isEnabled end
  return self.isEnabled(self)
end
function MenuElement:SetData(data) self.data = data end
function MenuElement:GetData() return self.data end
function MenuElement:SetResponder(callback) self.responder = callback end
function MenuElement:HasResponder() return self.responder ~= nil end
function MenuElement:SetResponse(response) self.defaultResponse = response end
function MenuElement:SetIsSelected(isSelected) self.isSelected = isSelected end
function MenuElement:IsSelected() if self.isSelected == nil then return false end return self.isSelected(self:GetData()) end
function MenuElement:SetSelectionIgnored() self.isSelectionIgnored = true end
function MenuElement:IsSelectionIgnored() return self.isSelectionIgnored == true end
function MenuElement:SetOnEnter(fn) self.onEnter = fn end
function MenuElement:GetOnEnter() return self.onEnter end
function MenuElement:SetOnLeave(fn) self.onLeave = fn end
function MenuElement:GetOnLeave() return self.onLeave end
function MenuElement:HasElements() return #self.items > 0 end
function MenuElement:EnumerateElementDescriptions() return ipairs(self.items) end
function MenuElement:SetTag(tag, contextData) self.tag, self.contextData = tag, contextData end
function MenuElement:GetTag() return self.tag, self.contextData end
-- (MenuUtil's utilities on a description: a tooltip on entering it, its title its text unless an initializer is given)
function MenuElement:SetTooltip(initializer) self.tooltip = initializer or true end
function MenuElement:SetTitleAndTextTooltip(title, text) self.tooltip = { title, text } end
function MenuElement:SetScrollMode(extent) assert(type(extent) == "number"); self.scrollExtent = extent end
local MenuRoot
function MenuRoot(menu)
  -- (the root description: the menu's entries in menu.items; its scroll extent the menu's)
  local root = setmetatable({ items = menu.items, initializers = {} }, MenuElement)
  function root:SetScrollMode(h) assert(type(h) == "number"); menu.scrollExtent = h end
  return root
end
-- a context menu: open until a pick, a press outside it (M.Press) or another menu
local MenuObject = {}
MenuObject.__index = MenuObject
function MenuObject:IsShown() return self._shown == true end
function MenuObject:Close()
  if not self._shown then return end
  self._shown = false
  if M.menu == self then M.menu = nil end
  local dd = self._dropdown
  if dd then
    dd:GenerateMenu()
    for _, cb in ipairs((dd._callbacks or {}).OnMenuClose or {}) do cb.fn(cb.owner, dd) end
  end
end
function MenuObject:GetOwnerRegion() return self.owner end
MenuUtil = { CreateContextMenu = function(owner, generator)
  if M.menu then M.menu:Close() end
  M.menu = setmetatable({ owner = owner, items = {}, _shown = true }, MenuObject)
  M.menusOpened = (M.menusOpened or 0) + 1
  generator(owner, MenuRoot(M.menu))
  return M.menu
end }
-- A mouse press: open menus close unless the frame pressed handles it (as the game's
-- GLOBAL_MOUSE_DOWN), then the click.
function M.Press(frame, button) return M.Hardware(M.PressRaw, frame, button) end
function M.PressRaw(frame, button)
  button = button or "LeftButton"
  local handles = frame.HandlesGlobalMouseEvent and frame:HandlesGlobalMouseEvent(button, "GLOBAL_MOUSE_DOWN")
  if not handles and M.menu then M.menu:Close() end
  local down = frame._scripts and frame._scripts.OnMouseDown -- a click: the press first
  if down then down(frame, button) end
  if frame.Click then frame:Click(button) end
end
function M.MenuItem(text)
  for _, item in ipairs(M.menu and M.menu.items or {}) do if item.text == text then return item end end
end
-- an entry of a submenu (parent: the entry that opens it)
function M.MenuSubPick(parent, text) return M.Hardware(M.MenuSubPickRaw, parent, text) end
function M.MenuSubPickRaw(parent, text)
  local p = assert(M.MenuItem(parent), "no menu entry " .. tostring(parent))
  for _, item in ipairs(p.items or {}) do
    if item.text == text then
      if item.IsEnabled and not item:IsEnabled() then return end
      -- (no responder: the game's Pick changes nothing and the menu stays, Menu.lua:916)
      local respond = (item.kind == "radio" or item.kind == "checkbox") and item.setSelected or (item.kind ~= "radio" and item.kind ~= "checkbox" and item.callback)
      if not respond then return end
      respond(item.data)
      if M.menu then M.menu:Close() end
      return
    end
  end
  error("no submenu entry " .. tostring(text))
end
function M.MenuPick(text) return M.Hardware(M.MenuPickRaw, text) end
function M.MenuPickRaw(text)
  local item = assert(M.MenuItem(text), "no menu entry " .. tostring(text))
  if item.IsEnabled and not item:IsEnabled() then return end -- (a disabled entry: the game's does nothing on a click)
  if item.kind == "radio" or item.kind == "checkbox" then
    if not item.setSelected then return end -- (no responder: the game's Pick changes nothing, Menu.lua:916)
    item.setSelected(item.data)
  elseif item.callback then item.callback(item.data)
  else return end -- (a title, or an entry that only opens its submenu: the game's does nothing on a click, the menu stays)
  if M.menu then M.menu:Close() end
end
function GetComboPoints(u, t)
  if t ~= "target" then error("bad unit") end
  if not S.target or not S.target.hostile then return wrap(0) end
  return wrap(S.target.cp)
end
-- (the lockdown: in a fight, but not yet while PLAYER_REGEN_DISABLED is sent, the game sending it just before the
-- lockdown starts: its handlers may still do what a fight forbids; UnitAffectingCombat is true already)
function M.Locked() return S.inCombat == true and not M.regenDisabling end
function InCombatLockdown() return M.Locked() end
function GetLocale() return S.locale end
function PlaySound() end
-- the game's sound functions its API documentation leaves out (every client since 8.2 has them), with what a test reads
M.mutedSounds, M.soundFiles, M.stoppedSounds = {}, {}, {}
function MuteSoundFile(id) M.mutedSounds[id] = true end
function UnmuteSoundFile(id) M.mutedSounds[id] = nil end
function PlaySoundFile(file, channel)
  M.soundFiles[#M.soundFiles + 1] = file
  return true, #M.soundFiles
end
function StopSound(handle, fadeout) M.stoppedSounds[#M.stoppedSounds + 1] = handle end
SOUNDKIT = { IG_MAINMENU_OPTION_CHECKBOX_ON = 1 }
function GetTime() return M.now or 0 end
function IsLoggedIn() return M.loggedIn ~= false end
-- (the game's text colors: below, with ColorMixin)
-- strsplit (the game's): the pieces of a string between a separator
function strsplit(sep, text, limit)
  local out, pos = {}, 1
  while true do
    if limit and #out == limit - 1 then out[#out + 1] = text:sub(pos) break end
    local s, e = text:find(sep, pos, true)
    if not s then out[#out + 1] = text:sub(pos) break end
    out[#out + 1] = text:sub(pos, s - 1)
    pos = e + 1
  end
  return unpack(out)
end
-- the items worn (S.inventory[slot] = item ID)
function GetInventoryItemID(unit, slot) return unit == "player" and (S.inventory or {})[slot] or nil end
-- items to be worn (S.equipSlots[id] = the slot it goes in: a fishing pole 16), and whether worn
local function ItemID(item) return tonumber(tostring(item or ""):match("(%d+)")) end
C_Item = C_Item or {}
C_Item.IsEquippableItem = function(item) local id = ItemID(item); return id ~= nil and (S.equipSlots or {})[id] ~= nil end
C_Item.IsEquippedItem = function(item)
  local id = ItemID(item)
  for _, worn in pairs(S.inventory or {}) do if worn == id then return true end end
  return false
end
function GetInventoryItemLink(unit, slot)
  local id = GetInventoryItemID(unit, slot)
  return id and ("|cffffffff|Hitem:" .. id .. "|h[item " .. id .. "]|h|r") or nil
end
-- the clock in seconds (the game's time()): the mock's own, from a fixed date
function time() return 1700000000 + math.floor(M.now or 0) end
-- (one of an addon's load before a /reload does nothing: the game's is gone; a function queued again is the same one in
-- M.timers, as a test finds it there)
local timerWraps = setmetatable({}, { __mode = "k" })
C_Timer = { After = function(d, fn)
  M.timers = M.timers or {}
  M.lastDelay = d -- (the delay asked, for a test to read: the timers run in order, whatever their delay)
  local gen = M.addonLoads or 0
  if gen ~= 0 then
    local own = fn
    local byGen = timerWraps[own] or {}
    timerWraps[own] = byGen
    byGen[gen] = byGen[gen] or function(...) if gen == (M.addonLoads or 0) then return own(...) end end
    fn = byGen[gen]
  end
  table.insert(M.timers, fn)
end }
-- tickers: M.tickers holds those running; M.Tick() runs each once
M.tickers = {}
C_Timer.NewTicker = function(d, fn)
  local h = { fn = fn, gen = M.addonLoads or 0 }
  function h:Cancel() for i, x in ipairs(M.tickers) do if x == self then table.remove(M.tickers, i) break end end end
  table.insert(M.tickers, h)
  return h
end
function M.Tick() for _, h in ipairs({ unpack(M.tickers) }) do if M.LiveHook(h.gen) then h.fn(h) end end end
-- items: M.ITEMS[id] = { name, icon, class, subclass, spell name, spell ID }; S.bags[id] = count;
-- S.itemCooldowns[id] = { start, duration }; S.uncachedItems[id]: data not loaded yet
M.ITEMS = {
  [13446] = { "Major Healing Potion", 134833, 0, 1, "Healing Potion", 17534 },
  [13452] = { "Elixir of the Mongoose", 134812, 0, 2, "Elixir of the Mongoose", 17538 },
  [6947] = { "Instant Poison", 132273, 0, 0, "Instant Poison", 8679 },
  [20749] = { "Brilliant Wizard Oil", 134727, 0, 6, "Brilliant Wizard Oil", 25122 },
  [12404] = { "Dense Sharpening Stone", 135252, 7, 0, "Sharpen Blade V", 16138 },
  [99001] = { "Forever Venom", 132290, 0, 0, "Forever Venom", 99002 },
}
local function itemRow(i)
  local id = type(i) == "number" and i or tonumber(tostring(i):match("item:(%d+)"))
  return id and M.ITEMS[id], id
end
C_Item = C_Item or {}
C_Item.GetItemNameByID = function(i) local r, id = itemRow(i); if r and not (S.uncachedItems or {})[id] then return r[1] end end
C_Item.GetItemIconByID = function(i) local r = itemRow(i); return r and r[2] end
C_Item.GetItemInfoInstant = function(i) local r, id = itemRow(i); if r then return id, "Consumable", "x", "", r[2], r[3], r[4] end end
C_Item.GetItemSpell = function(i) local r = itemRow(i); if r and r[5] then return r[5], r[6] end end
C_Item.GetItemCount = function(i) local _, id = itemRow(i); return (S.bags or {})[id] or 0 end
C_Item.GetItemCooldown = function(i)
  local _, id = itemRow(i); local c = (S.itemCooldowns or {})[id]
  if c then return c[1], c[2], true end
  return 0, 0, true
end
C_Item.RequestLoadItemDataByID = function(i) M.itemRequests = (M.itemRequests or 0) + 1 end
-- weapon enchantments: S.weaponEnchants[0 main hand / 1 off hand] = { { enchantID =, timeLeft = ms, charges =, enchantIconID =, enchantType = } }
C_Item = C_Item or {}
C_Item.GetWeaponEnchantInfo = function(slot)
  local list = {}
  for i, e in ipairs((S.weaponEnchants or {})[slot] or {}) do
    list[i] = { hasEnchant = true, enchantType = e.enchantType or 3, timeLeft = e.timeLeft or 0, charges = e.charges or 0,
      enchantID = e.enchantID, enchantIconID = e.enchantIconID or 0 }
  end
  return list
end
function M.RunTimer(i) local fn = table.remove(M.timers, i or 1); if fn then M.NoHardware(fn) end end
-- every timer waiting, and those they start, until only loops are left (a function that queued itself again: UnitScan's,
-- ClassicUI's scheduler...); the mock's timers ignore their delays, so a test that runs "the next 50" can stop before an
-- addon's own when other addons' loops are queued ahead of it
function M.Settle(rounds)
  for _ = 1, rounds or 30 do
    local n = #(M.timers or {})
    if n == 0 then return end
    local before = {}
    for i = 1, n do before[M.timers[i]] = true end
    for _ = 1, n do M.RunTimer() end
    local fresh = false
    for _, fn in ipairs(M.timers) do if not before[fn] then fresh = true break end end
    if not fresh then return end
  end
end
UISpecialFrames = {}
tinsert = table.insert
-- the game's global names for the Lua library (its trigonometry in degrees, as the client's)
floor, ceil, abs, max, min, sqrt, exp, log, log10 = math.floor, math.ceil, math.abs, math.max, math.min, math.sqrt, math.exp, math.log, math.log10
mod, fmod, frexp, ldexp, deg, rad, random = math.fmod, math.fmod, math.frexp, math.ldexp, math.deg, math.rad, math.random
function sin(d) return math.sin(math.rad(d)) end
function cos(d) return math.cos(math.rad(d)) end
function tan(d) return math.tan(math.rad(d)) end
function asin(v) return math.deg(math.asin(v)) end
function acos(v) return math.deg(math.acos(v)) end
function atan(v) return math.deg(math.atan(v)) end
function atan2(y, x) return math.deg(math.atan2(y, x)) end
format, gsub, gmatch, strbyte, strchar, strfind = string.format, string.gsub, string.gmatch, string.byte, string.char, string.find
strlen, strlower, strupper, strmatch, strrep, strrev, strsub = string.len, string.lower, string.upper, string.match, string.rep, string.reverse, string.sub
tremove, sort, getn, unpack = table.remove, table.sort, table.getn, unpack
date, difftime = date or os.date, difftime or os.difftime -- (time: the mock's clock, above)
function strjoin(sep, ...) return table.concat({ ... }, sep) end
function strconcat(...) return table.concat({ ... }) end
string.join, string.split, string.trim = strjoin, function(...) return strsplit(...) end, function(s) return strtrim(s) end
function tostringall(...)
  local t = { n = select("#", ...), ... }
  for i = 1, t.n do t[i] = tostring(t[i]) end
  return unpack(t, 1, t.n)
end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
table.wipe = wipe
SlashCmdList = {}
M.out = print
function print(...) local t = {} for i = 1, select("#", ...) do t[#t + 1] = tostring(select(i, ...)) end table.insert(M.log, table.concat(t, " ")) end

local KNOWN_EVENTS = {}
for _, e in ipairs({ "ACHIEVEMENT_EARNED", "ACTIONBAR_HIDEGRID", "ACTIONBAR_PAGE_CHANGED", "ACTIONBAR_SHOWGRID", "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_UPDATE_COOLDOWN", "ACTIONBAR_UPDATE_STATE", "ACTIVE_COMBAT_CONFIG_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN", "ADDON_LOADED", "ADDON_RESTRICTION_STATE_CHANGED", "ARCHAEOLOGY_FIND_COMPLETE", "ARTIFACT_DIGSITE_COMPLETE", "ARTIFACT_XP_UPDATE", "AUCTION_HOUSE_BROWSE_RESULTS_ADDED", "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", "AUCTION_HOUSE_CLOSED", "AUCTION_HOUSE_SHOW", "AURA_DATA_PROVIDER_SWITCH", "AZERITE_ITEM_EXPERIENCE_CHANGED", "BAG_CONTAINER_UPDATE", "BAG_NEW_ITEMS_UPDATED", "BAG_UPDATE", "BAG_UPDATE_COOLDOWN", "BAG_UPDATE_DELAYED", "BANKFRAME_CLOSED", "BANKFRAME_OPENED", "BATTLE_PET_CURSOR_CLEAR", "BN_FRIEND_INVITE_ADDED", "BN_FRIEND_INVITE_LIST_INITIALIZED", "BN_FRIEND_INVITE_REMOVED", "BOSS_KILL", "CANCEL_SUMMON", "CHANNEL_UI_UPDATE", "CHARACTER_POINTS_CHANGED", "CHAT_MSG_ADDON", "CHAT_MSG_BG_SYSTEM_NEUTRAL", "CHAT_MSG_BN_WHISPER", "CHAT_MSG_BN_WHISPER_INFORM", "CHAT_MSG_CHANNEL", "CHAT_MSG_CHANNEL_NOTICE", "CHAT_MSG_CHANNEL_NOTICE_USER", "CHAT_MSG_COMBAT_XP_GAIN", "CHAT_MSG_COMMUNITIES_CHANNEL", "CHAT_MSG_EMOTE", "CHAT_MSG_GUILD", "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER", "CHAT_MSG_MONSTER_EMOTE", "CHAT_MSG_OFFICER", "CHAT_MSG_OPENING", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING", "CHAT_MSG_SAY", "CHAT_MSG_SYSTEM", "CHAT_MSG_TRADESKILLS", "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_YELL", "CINEMATIC_START", "CINEMATIC_STOP", "CLOSE_TABARD_FRAME", "COMBAT_LOG_EVENT_UNFILTERED", "COMBAT_RATING_UPDATE", "COMBO_TARGET_CHANGED", "COMPANION_UPDATE", "CONFIRM_DISENCHANT_ROLL", "CONFIRM_LOOT_ROLL", "CONFIRM_SUMMON", "CONFIRM_XP_LOSS", "CRITERIA_UPDATE", "CURRENCY_DISPLAY_UPDATE", "CURRENT_SPELL_CAST_CHANGED", "CURSOR_CHANGED", "CVAR_UPDATE", "DELETE_ITEM_CONFIRM", "DIEL_CYCLE_CHANGED", "DISABLE_XP_GAIN", "DISPLAY_EVENT_TOASTS", "DISPLAY_SIZE_CHANGED", "DUEL_REQUESTED", "EDIT_MODE_LAYOUTS_UPDATED", "ENABLE_XP_GAIN", "ENCOUNTER_END", "ENCOUNTER_LOOT_RECEIVED", "ENCOUNTER_START", "GAME_PAD_ACTIVE_CHANGED", "GAME_PAD_CONFIGS_CHANGED", "GAME_PAD_CONNECTED", "GAME_PAD_DISCONNECTED", "GET_ITEM_INFO_RECEIVED", "GLOBAL_MOUSE_DOWN", "GLOBAL_MOUSE_UP", "GOSSIP_CLOSED", "GOSSIP_SHOW", "GROUP_INVITE_CONFIRMATION", "GROUP_LEFT", "GROUP_ROSTER_UPDATE", "GUILD_MOTD", "GUILD_REGISTRAR_CLOSED", "GUILD_REGISTRAR_SHOW", "GUILD_ROSTER_UPDATE", "HEIRLOOMS_UPDATED", "HONOR_LEVEL_UPDATE", "HONOR_XP_UPDATE", "INPUT_DEVICE_INTERFACE_TRANSITION", "INSPECT_READY", "INSTANCE_ENCOUNTER_ENGAGE_UNIT", "INVENTORY_SEARCH_UPDATE", "ITEM_DATA_LOAD_RESULT", "ITEM_LOCKED", "ITEM_LOCK_CHANGED", "ITEM_TEXT_READY", "LEARNED_SPELL_IN_SKILL_LINE", "LFG_LIST_AVAILABILITY_UPDATE", "LFG_LIST_SEARCH_FAILED", "LFG_LIST_SEARCH_RESULTS_RECEIVED", "LFG_LIST_SEARCH_RESULT_UPDATED", "LFG_PROPOSAL_FAILED", "LFG_PROPOSAL_SHOW", "LFG_PROPOSAL_SUCCEEDED", "LOADING_SCREEN_DISABLED", "LOADING_SCREEN_ENABLED", "LOOT_BIND_CONFIRM", "LOOT_CLOSED", "LOOT_OPENED", "LOOT_READY", "LOOT_SLOT_CHANGED", "LOOT_SLOT_CLEARED", "MAIL_CLOSED", "MAIL_FAILED", "MAIL_INBOX_UPDATE", "MAIL_LOCK_SEND_ITEMS", "MAIL_SEND_SUCCESS", "MAIL_SHOW", "MAJOR_FACTION_RENOWN_LEVEL_CHANGED", "MAJOR_FACTION_UNLOCKED", "MERCHANT_CLOSED", "MERCHANT_CONFIRM_TRADE_TIMER_REMOVAL", "MERCHANT_SHOW", "MINIMAP_UPDATE_TRACKING", "MINIMAP_UPDATE_ZOOM", "MIRROR_TIMER_START", "MIRROR_TIMER_STOP", "MODIFIER_STATE_CHANGED", "MOUNT_JOURNAL_SEARCH_UPDATED", "MOUNT_JOURNAL_USABILITY_CHANGED", "NAME_PLATE_CREATED", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "NEW_HOUSING_ITEM_ACQUIRED", "NEW_MOUNT_ADDED", "NEW_PET_ADDED", "NEW_TOY_ADDED", "NEW_WARBAND_SCENE_ADDED", "OPEN_TABARD_FRAME", "PARTY_INVITE_REQUEST", "PARTY_KILL", "PARTY_LEADER_CHANGED", "PARTY_MEMBER_DISABLE", "PARTY_MEMBER_ENABLE", "PET_BAR_UPDATE", "PET_BAR_UPDATE_USABLE", "PET_BATTLE_CLOSE", "PET_BATTLE_LEVEL_CHANGED", "PET_BATTLE_OPENING_START", "PET_BATTLE_OVER", "PET_DISMISS_START", "PET_JOURNAL_LIST_UPDATE", "PET_JOURNAL_PETS_HEALED", "PET_JOURNAL_PET_DELETED", "PET_STABLE_CLOSED", "PET_STABLE_SHOW", "PET_STATS_UPDATE", "PET_UI_UPDATE", "PING_SYSTEM_ERROR", "PLAYERBANKSLOTS_CHANGED", "PLAYER_ALIVE", "PLAYER_AVG_ITEM_LEVEL_UPDATE", "PLAYER_CONTROL_GAINED", "PLAYER_CONTROL_LOST", "PLAYER_DEAD", "PLAYER_ENTERING_BATTLEGROUND", "PLAYER_ENTERING_WORLD", "PLAYER_ENTER_COMBAT", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_FARSIGHT_FOCUS_CHANGED", "PLAYER_FLAGS_CHANGED", "PLAYER_FOCUS_CHANGED", "PLAYER_GAINS_VEHICLE_DATA", "PLAYER_GUILD_UPDATE", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE", "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_IN_COMBAT_CHANGED", "PLAYER_LEAVE_COMBAT", "PLAYER_LEVEL_CHANGED", "PLAYER_LEVEL_UP", "PLAYER_LOGIN", "PLAYER_LOGOUT", "PLAYER_LOSES_VEHICLE_DATA", "PLAYER_MAX_LEVEL_UPDATE", "PLAYER_MONEY", "PLAYER_MOUNT_DISPLAY_CHANGED", "PLAYER_PVP_RANK_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ROLES_ASSIGNED", "PLAYER_SOFT_ENEMY_CHANGED", "PLAYER_SOFT_FRIEND_CHANGED", "PLAYER_SPECIALIZATION_CHANGED", "PLAYER_STARTED_MOVING", "PLAYER_SWING", "PLAYER_TALENT_UPDATE", "PLAYER_TARGET_CHANGED", "PLAYER_UNGHOST", "PLAYER_UPDATE_RESTING", "PLAYER_XP_UPDATE", "PLAY_MOVIE", "PORTRAITS_UPDATED", "PVP_TIMER_UPDATE", "QUEST_ACCEPTED", "QUEST_ACCEPT_CONFIRM", "QUEST_AUTOCOMPLETE", "QUEST_COMPLETE", "QUEST_DATA_LOAD_RESULT", "QUEST_DETAIL", "QUEST_FINISHED", "QUEST_GREETING", "QUEST_LOG_UPDATE", "QUEST_PROGRESS", "QUEST_REMOVED", "QUEST_WATCH_LIST_CHANGED", "RAID_TARGET_UPDATE", "RECENT_ALLIES_CACHE_UPDATE", "RECENT_ALLIES_DATA_READY", "RECENT_ALLY_DATA_UPDATED", "REPORT_PLAYER_RESULT", "RESURRECT_REQUEST", "SHIPMENT_CRAFTER_CLOSED", "SHIPMENT_CRAFTER_OPENED", "SKILL_LINES_CHANGED", "SOCIAL_QUEUE_UPDATE", "SOCIAL_UI_SYSTEM_STATUS_UPDATED", "SOUNDKIT_FINISHED", "SPELLS_CHANGED", "SPELL_DATA_LOAD_RESULT", "SPELL_POWER_CHANGED", "SPELL_UPDATE_CHARGES", "SPELL_UPDATE_COOLDOWN", "SPELL_UPDATE_ICON", "SPELL_UPDATE_USABLE", "START_AUTOREPEAT_SPELL", "STOP_AUTOREPEAT_SPELL", "SUPER_TRACKING_CHANGED", "TAXIMAP_CLOSED", "TAXIMAP_OPENED", "TIME_PLAYED_MSG", "TOOLTIP_DATA_UPDATE", "TOYS_UPDATED", "TRACKED_HOUSE_CHANGED", "TRACKED_RECIPE_UPDATE", "TRADE_SHOW", "TRADE_SKILL_CLOSE", "TRADE_SKILL_DATA_SOURCE_CHANGED", "TRADE_SKILL_DETAILS_UPDATE", "TRADE_SKILL_ITEM_CRAFTED_RESULT", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_SHOW", "TRAINER_CLOSED", "TRAINER_DESCRIPTION_UPDATE", "TRAINER_SERVICE_INFO_NAME_UPDATE", "TRAINER_SHOW", "TRAINER_UPDATE", "TRAIT_CONFIG_UPDATED", "TRAIT_NODE_CHANGED", "TRAIT_TREE_CURRENCY_INFO_UPDATED", "TRANSMOGRIFY_CLOSE", "TRANSMOGRIFY_OPEN", "TRANSMOG_COLLECTION_SOURCE_ADDED", "TRANSMOG_COLLECTION_SOURCE_REMOVED", "TRANSMOG_COLLECTION_UPDATED", "UI_ERROR_MESSAGE", "UI_SCALE_CHANGED", "UNIT_ATTACK", "UNIT_ATTACK_POWER", "UNIT_ATTACK_SPEED", "UNIT_AURA", "UNIT_CLASSIFICATION_CHANGED", "UNIT_COMBAT", "UNIT_CONNECTION", "UNIT_DAMAGE", "UNIT_DIED", "UNIT_DISPLAYPOWER", "UNIT_ENTERED_VEHICLE", "UNIT_EXITED_VEHICLE", "UNIT_EXITING_VEHICLE", "UNIT_FACTION", "UNIT_FLAGS", "UNIT_HAPPINESS", "UNIT_HEALTH", "UNIT_INVENTORY_CHANGED", "UNIT_LEVEL", "UNIT_MAXHEALTH", "UNIT_MAXPOWER", "UNIT_NAME_UPDATE", "UNIT_PET", "UNIT_PET_EXPERIENCE", "UNIT_PET_TRAINING_POINTS", "UNIT_PORTRAIT_UPDATE", "UNIT_POWER_FREQUENT", "UNIT_POWER_UPDATE", "UNIT_QUEST_LOG_CHANGED", "UNIT_RANGEDDAMAGE", "UNIT_RANGED_ATTACK_POWER", "UNIT_RESISTANCES", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_CHANNEL_UPDATE", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_FAILED_QUIET", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE", "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELL_HASTE", "UNIT_STATS", "UNIT_TARGET", "UNIT_TARGETABLE_CHANGED", "UNIT_THREAT_LIST_UPDATE", "UNIT_THREAT_SITUATION_UPDATE", "UPDATE_ACTIVE_BATTLEFIELD", "UPDATE_BINDINGS", "UPDATE_BONUS_ACTIONBAR", "UPDATE_CHAT_COLOR", "UPDATE_CHAT_WINDOWS", "UPDATE_EXHAUSTION", "UPDATE_EXTRA_ACTIONBAR", "UPDATE_FACTION", "UPDATE_FLOATING_CHAT_WINDOWS", "UPDATE_INVENTORY_ALERTS", "UPDATE_INVENTORY_DURABILITY", "UPDATE_MOUSEOVER_UNIT", "UPDATE_MULTI_CAST_ACTIONBAR", "UPDATE_OVERRIDE_ACTIONBAR", "UPDATE_PENDING_MAIL", "UPDATE_POSSESS_BAR", "UPDATE_SHAPESHIFT_COOLDOWN", "UPDATE_SHAPESHIFT_FORM", "UPDATE_SHAPESHIFT_FORMS", "UPDATE_SHAPESHIFT_USABLE", "UPDATE_TRADESKILL_CAST_STOPPED", "UPDATE_UI_WIDGET", "UPDATE_VEHICLE_ACTIONBAR", "VOICE_CHAT_CHANNEL_ACTIVATED", "VOICE_CHAT_CHANNEL_DEACTIVATED", "VOICE_CHAT_OUTPUT_DEVICES_UPDATED", "WARBAND_SCENE_FAVORITES_UPDATED", "WEAPON_ENCHANT_CHANGED", "WEAPON_SLOT_CHANGED", "WHO_LIST_UPDATE", "WORLD_CURSOR_TOOLTIP_UPDATE", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA" }) do KNOWN_EVENTS[e] = true end -- (every event of the game the addon names: Blizzard_APIDocumentationGenerated)
for _, e in ipairs({ "ADDON_LOADED", "CVAR_UPDATE", "EDIT_MODE_LAYOUTS_UPDATED", "GLOBAL_MOUSE_UP", "MAIL_SHOW", "MAIL_CLOSED", "PLAYER_FOCUS_CHANGED", "UNIT_COMBAT", "UNIT_THREAT_LIST_UPDATE", "UNIT_THREAT_SITUATION_UPDATE", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN", "MAIL_SEND_SUCCESS", "MAIL_FAILED", "PLAYER_LEVEL_UP", "MERCHANT_CLOSED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_DISABLED",
  "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED", "UNIT_POWER_FREQUENT", "UNIT_POWER_UPDATE", "UNIT_MAXPOWER", "UNIT_HEALTH",
  "UNIT_FLAGS", "UNIT_DIED", "GLOBAL_MOUSE_DOWN", "COMBAT_LOG_MESSAGE", "UNIT_DISPLAYPOWER", "UPDATE_SHAPESHIFT_FORM", "PLAYER_LOGOUT",
  "PLAYER_REGEN_ENABLED", "UNIT_AURA", "CURRENT_SPELL_CAST_CHANGED", "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP",
  "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_DELAYED",
  "SPELL_UPDATE_COOLDOWN", "SPELL_UPDATE_CHARGES", "ADDON_RESTRICTION_STATE_CHANGED", "GROUP_ROSTER_UPDATE",
  "ZONE_CHANGED_NEW_AREA", "CURSOR_CHANGED", "CHAT_MSG_SYSTEM", "LEARNED_SPELL_IN_SKILL_LINE", "SPELLS_CHANGED",
  "CHAT_MSG_EMOTE", "PLAYER_SPECIALIZATION_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_TALENT_UPDATE",
  "CHARACTER_POINTS_CHANGED", "TRAIT_CONFIG_UPDATED", "UPDATE_SHAPESHIFT_FORMS", "UNIT_INVENTORY_CHANGED",
  "WEAPON_ENCHANT_CHANGED", "PLAYER_SWING", "BAG_UPDATE_DELAYED", "BAG_UPDATE_COOLDOWN", "GET_ITEM_INFO_RECEIVED",
  "MODIFIER_STATE_CHANGED", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP", "UPDATE_BINDINGS",
  "UPDATE_MOUSEOVER_UNIT", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "QUEST_LOG_UPDATE",
  "PLAYER_EQUIPMENT_CHANGED", "UNIT_TARGET", "CHAT_MSG_CHANNEL", "CHAT_MSG_ADDON", "CHAT_MSG_CHANNEL_NOTICE",
  "CHAT_MSG_CHANNEL_NOTICE_USER", "ENCOUNTER_START", "ENCOUNTER_END", "INSTANCE_ENCOUNTER_ENGAGE_UNIT",
  "PLAYER_STARTED_MOVING", "MAIL_INBOX_UPDATE", "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED",
  "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_CLOSE", "RAID_TARGET_UPDATE", "UNIT_SPELLCAST_SENT", "CRAFT_UPDATE", "GAME_PAD_ACTIVE_CHANGED", "GAME_PAD_CONFIGS_CHANGED", "GAME_PAD_CONNECTED", "GAME_PAD_DISCONNECTED", "ITEM_DATA_LOAD_RESULT", "PET_DISMISS_START", "PLAYER_PVP_RANK_CHANGED", "SKILL_LINES_CHANGED", "SPELL_DATA_LOAD_RESULT", "TRAINER_SHOW", "TRAINER_UPDATE", "UPDATE_FACTION", "PLAYER_MONEY", "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", "AUCTION_HOUSE_BROWSE_RESULTS_ADDED", "GROUP_JOINED", "REPLICATE_ITEM_LIST_UPDATE", "CLUB_STREAMS_LOADED", "CLUB_ADDED", "INITIAL_CLUBS_LOADED", "CLUB_MESSAGE_ADDED", "REPLACE_ENCHANT", "TRADE_REPLACE_ENCHANT", "REPLACE_TRADESKILL_ENCHANT", "FRIENDLIST_UPDATE", "BN_FRIEND_INFO_CHANGED", "BN_FRIEND_ACCOUNT_ONLINE", "CHAT_SERVER_DISCONNECTED", "CHAT_SERVER_RECONNECTED", "ITEM_KEY_ITEM_INFO_RECEIVED", "EXTRA_BROWSE_INFO_RECEIVED", "BANK_TABS_CHANGED" }) do KNOWN_EVENTS[e] = true end

-- widgets -------------------------------------------------------------------
local Base = {}
local classes = {}
M.classes = classes
local function class(name, parent)
  local c = setmetatable({}, { __index = parent })
  c.__name = name
  classes[name] = c
  return c
end
local function instMT(c)
  return {
    __index = function(t, k)
      local v = c[k]
      if v == nil then
        return nil -- like the client: a missing method is nil (calling it still errors)
      end
      return v
    end,
  }
end

local Region = class("Region", Base)
M.REGION_POINTS = { TOPLEFT = true, TOP = true, TOPRIGHT = true, LEFT = true, CENTER = true, RIGHT = true,
  BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true }
function Region:SetPoint(point, rel, relPoint, x, y)
  Guard(self)
  -- (the game's: a point it does not know, or none, is an error; a relative point it does not know, too)
  if type(point) ~= "string" or not M.REGION_POINTS[point:upper()] then
    error("Usage: " .. tostring(self:GetName() or "<unnamed>") .. ":SetPoint(point [, relativeTo [, relativePoint]] [, offsetX, offsetY]): bad point " .. tostring(point), 2)
  end
  point = point:upper()
  if type(rel) == "number" then rel, relPoint, x, y = nil, nil, rel, relPoint
  elseif type(relPoint) == "number" then relPoint, x, y = nil, relPoint, x end -- (point, relativeTo, x, y: the game's too)
  if type(rel) == "string" then rel = _G[rel] end
  self._points = self._points or {}
  -- replace same point
  for i = #self._points, 1, -1 do if self._points[i][1] == point then table.remove(self._points, i) end end
  if relPoint ~= nil and (type(relPoint) ~= "string" or not M.REGION_POINTS[relPoint:upper()]) then
    error("Usage: " .. tostring(self:GetName() or "<unnamed>") .. ":SetPoint(): bad relative point " .. tostring(relPoint), 2)
  end
  table.insert(self._points, { point, rel or self._parent, relPoint and relPoint:upper() or point, x or 0, y or 0 })
end
function Region:ClearAllPoints() Guard(self); self._points = {} end
-- (its parentKey: the one its XML gives it or SetParentKey's; a frame made in Lua and only stored in a field of its
-- parent's has none: nil, as in the client, though the documentation says a string)
function Region:GetParentKey() return rawget(self, "_parentKey") end
function Region:SetParentKey(key)
  rawset(self, "_parentKey", key)
  local p = rawget(self, "_parent")
  if p and type(key) == "string" and key ~= "" then p[key] = self end
end
function Region:GetPoint(i)
  local p = self._points and self._points[i or 1]
  if p then return p[1], p[2], p[3], p[4], p[5] end
end
-- (the number of its anchors, as the game's)
function Region:GetNumPoints() return self._points and #self._points or 0 end
function Region:SetAllPoints(rel)
  rel = rel or self._parent
  self._points = { { "TOPLEFT", rel, "TOPLEFT", 0, 0 }, { "BOTTOMRIGHT", rel, "BOTTOMRIGHT", 0, 0 } }
end
function Region:SetSize(w, h) self._w, self._h = w, h end
function Region:SetWidth(w) self._w = w end
function Region:SetHeight(h) self._h = h end
function Region:GetWidth() return M.Rect(self) and select(3, M.Rect(self)) or (self._w or 0) end
function Region:GetHeight() local r = { M.Rect(self) } return r[4] or (self._h or 0) end
function Region:GetSize() return self:GetWidth(), self:GetHeight() end
function Region:Show() self._shown = true end
-- (as the game: OnHide only as a shown frame hides, not again for one already hidden)
function Region:Hide()
  local was = self._shown ~= false
  self._shown = false
  if was and self._scripts and self._scripts.OnHide then self._scripts.OnHide(self) end
end
function Region:SetShown(v) if v then self:Show() else self:Hide() end end
function Region:IsShown() return self._shown ~= false end
function Region:SetAlpha(a) self._alpha = a end
function Region:GetAlpha() return self._alpha or 1 end
-- (its own alpha times its parents', as the game's: a frame faded with its parent is faded)
function Region:GetEffectiveAlpha()
  local a, f, n = self:GetAlpha() or 1, self._parent, 0
  while f and n < 100 do a = a * ((f.GetAlpha and f:GetAlpha()) or 1); f = f._parent; n = n + 1 end
  return a
end
function Region:GetParent() return self._parent end
function Region:SetParent(p) self._parent = p; M.parentMoves = (M.parentMoves or 0) + 1; if self._kind ~= "Texture" and self._kind ~= "FontString" then self._level = ((p and p._level) or 1) + 1 end end
function Region:IsVisible() return self:IsShown() and (not self._parent or self._parent:IsVisible()) end
function Region:IsMouseOver() return M.MouseOver(self) end
function Region:GetLeft() local l = M.Rect(self) return l end
function Region:GetRect() return M.Rect(self) end
function Region:GetRight() local l, b, w = M.Rect(self) return l and l + w end
function Region:GetBottom() local _, b = M.Rect(self) return b end
function Region:GetTop() local _, b, _, h = M.Rect(self) return b and b + h end
function Region:GetEffectiveScale() if self._kind == "Texture" or self._kind == "FontString" then return self._parent:GetEffectiveScale() end return 1 end

local Texture = class("Texture", Region)
function Texture:SetColorTexture(r, g, b, a) self._color = { r, g, b, a or 1 }; self._file = nil; self._vc = nil end
function Texture:SetTexture(f) self._file = f; self._color = nil; self._vc = nil; return true end
function Texture:SetHorizTile(on) self._htile = on end
function Texture:SetVertTile(on) self._vtile = on end
function Texture:SetTexCoord(...) Guard(self); self._tc = { ... } end
function Texture:SetBlendMode(m) self._blend = m end
function Texture:SetDrawLayer(layer, sub) self._layer = layer; self._sublayer = sub end
function Texture:GetDrawLayer() return self._layer, self._sublayer or 0 end
function Texture:SetGradient(orientation, a, b) self._gradient = { orientation, a, b } end
function Texture:SetAtlas(a) self._atlas = a end
function Texture:GetAtlas() return self._atlas end -- (the game's: the atlas set, or nil)
-- colors as the game makes them (Blizzard_SharedXMLBase/Color.lua: ColorMixin, CreateColor; C_ColorUtil's text codes)
ColorMixin = {}
function CreateColor(r, g, b, a) local c = setmetatable({}, { __index = ColorMixin }); c:OnLoad(r, g, b, a); return c end
function ColorMixin:OnLoad(r, g, b, a) self:SetRGBA(r, g, b, a) end
function ColorMixin:IsRGBEqualTo(o) return self.r == o.r and self.g == o.g and self.b == o.b end
function ColorMixin:IsEqualTo(o) return self:IsRGBEqualTo(o) and self.a == o.a end
function ColorMixin:GetRGB() return self.r, self.g, self.b end
function ColorMixin:GetRGBAsBytes() return Round(self.r * 255), Round(self.g * 255), Round(self.b * 255) end
function ColorMixin:GetRGBA() return self.r, self.g, self.b, self.a end
function ColorMixin:GetRGBAAsBytes() return Round(self.r * 255), Round(self.g * 255), Round(self.b * 255), Round((self.a or 1) * 255) end
function ColorMixin:SetRGBA(r, g, b, a) self.r = r; self.g = g; self.b = b; self.a = a or 1 end
function ColorMixin:SetRGB(r, g, b) self:SetRGBA(r, g, b, nil) end
function ColorMixin:GenerateHexColor() return C_ColorUtil.GenerateTextColorCode(self) end
function ColorMixin:GenerateHexColorNoAlpha() return ("%.2X%.2X%.2X"):format(self:GetRGBAsBytes()) end
function ColorMixin:GenerateHexColorMarkup() return "|c" .. self:GenerateHexColor() end
function ColorMixin:WrapTextInColorCode(text) return C_ColorUtil.WrapTextInColor(text, self) end
-- (Color.lua: the game's named colors from its database at run time, C_UIColor.GetColors; the flat panels' background,
-- FlatPanelBackgroundTemplate, the options panel's: its value not in the game's code, this one for the tests only)
PANEL_BACKGROUND_COLOR = CreateColor(.06, .07, .08, .85)
C_ColorUtil = C_ColorUtil or {}
local function byte01(v) v = math.floor((v or 1) * 255 + .5); return v < 0 and 0 or v > 255 and 255 or v end
function C_ColorUtil.GenerateTextColorCode(c) return ("%02x%02x%02x%02x"):format(byte01(c.a), byte01(c.r), byte01(c.g), byte01(c.b)) end
function C_ColorUtil.WrapTextInColorCode(text, hex) return "|c" .. hex .. tostring(text) .. "|r" end
function C_ColorUtil.WrapTextInColor(text, c) return C_ColorUtil.WrapTextInColorCode(text, C_ColorUtil.GenerateTextColorCode(c)) end
function WrapTextInColorCode(text, hex) return C_ColorUtil.WrapTextInColorCode(text, hex) end
function WrapTextInColor(text, c) return C_ColorUtil.WrapTextInColor(text, c) end
-- the client's global colors (its color database, not its UI code: NORMAL_FONT_COLOR, WHITE_FONT_COLOR...), colors
-- as CreateColor makes them; the others its code names (*_COLOR), white (below, in _G's lookup)
for name, rgb in pairs({ NORMAL_FONT_COLOR = { 1, .82, 0 }, HIGHLIGHT_FONT_COLOR = { 1, 1, 1 }, WHITE_FONT_COLOR = { 1, 1, 1 },
  RED_FONT_COLOR = { 1, .125, .125 }, GREEN_FONT_COLOR = { .125, 1, .125 }, GRAY_FONT_COLOR = { .5, .5, .5 },
  DISABLED_FONT_COLOR = { .498, .498, .498 }, YELLOW_FONT_COLOR = { 1, 1, 0 }, ORANGE_FONT_COLOR = { 1, .5, .25 },
  LIGHTGRAY_FONT_COLOR = { .6, .6, .6 }, BLACK_FONT_COLOR = { 0, 0, 0 }, DIM_RED_FONT_COLOR = { .8, .1, .1 },
  TOOLTIP_DEFAULT_COLOR = { 1, 1, 1 }, TOOLTIP_DEFAULT_BACKGROUND_COLOR = { .09, .09, .19 },
  BATTLENET_FONT_COLOR = { .51, .773, 1 }, FRIENDS_BNET_NAME_COLOR = { .51, .773, 1 },
  FRIENDS_WOW_NAME_COLOR = { .996, .882, .361 }, FRIENDS_GRAY_COLOR = { .486, .518, .541 },
  PASSIVE_SPELL_FONT_COLOR = { .77, .64, 0 } }) do
  _G[name] = CreateColor(rgb[1], rgb[2], rgb[3])
end
-- the classes' colors (the client's: C_ClassColor.GetClassColor), and RAID_CLASS_COLORS made of them as the game's
-- ClassColors.lua makes it (each with its colorStr)
local CLASS_RGB = {} -- (the client's, as bytes: its colorStr "ff" .. these)
for class, hex in pairs({ HUNTER = "aad372", WARLOCK = "8788ee", PRIEST = "ffffff", PALADIN = "f48cba", MAGE = "3fc7eb",
  ROGUE = "fff468", DRUID = "ff7c0a", SHAMAN = "0070dd", WARRIOR = "c69b6d", DEATHKNIGHT = "c41e3a", MONK = "00ff98",
  DEMONHUNTER = "a330c9", EVOKER = "33937f" }) do
  CLASS_RGB[class] = { tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255 }
end
C_ClassColor = C_ClassColor or {}
function C_ClassColor.GetClassColor(class) local c = CLASS_RGB[class]; return c and CreateColor(c[1], c[2], c[3]) or nil end
RAID_CLASS_COLORS = {}
for _, class in ipairs({ "HUNTER", "WARLOCK", "PRIEST", "PALADIN", "MAGE", "ROGUE", "DRUID", "SHAMAN", "WARRIOR",
  "DEATHKNIGHT", "MONK", "DEMONHUNTER", "EVOKER", "ADVENTURER", "TRAVELER" }) do
  RAID_CLASS_COLORS[class] = C_ClassColor.GetClassColor(class)
end
for _, c in pairs(RAID_CLASS_COLORS) do c.colorStr = c:GenerateHexColor() end
function Texture:SetVertexColor(r, g, b, a) self._vc = { r, g, b, a or 1 } end
function Texture:GetVertexColor() local c = self._vc if c then return c[1], c[2], c[3], c[4] end return 1, 1, 1, 1 end
function Texture:SetDesaturated(v) self._desat = v and true or false end
function Texture:GetTexture() return self._file end
function Texture:AddMaskTexture(m) assert(m._mask, "not a mask"); self._masks = self._masks or {}; table.insert(self._masks, m) end

local FontString = class("FontString", Region)
function FontString:SetFont(path, size, flags)
  Guard(self)
  if type(path) ~= "string" or type(size) ~= "number" then error("bad SetFont args") end
  if M.badFonts and M.badFonts[path] then return false end
  self._font = { path, size, flags }; return true
end
function FontString:GetFont() if self._font then return unpack(self._font) end end
-- font objects (the Font widget): the game's own (every one of the WoW Forever client, forever_fonts.lua) and the ones
-- an addon makes (CreateFont); a FontString or EditBox takes one with SetFontObject
local MadeFont = {}
MadeFont.__index = MadeFont
function MadeFont:SetFont(path, size, flags)
  if type(path) ~= "string" or type(size) ~= "number" then error("bad SetFont args") end
  if M.badFonts and M.badFonts[path] then return false end
  self._font = { path, size, flags }; return true
end
function MadeFont:GetFont() if self._font then return unpack(self._font) end end
function MadeFont:GetName() return self._name end
function MadeFont:GetObjectType() return "Font" end
function MadeFont:IsObjectType(t) return t == "Font" or t == "FontInstance" end
function MadeFont:SetFontObject(o)
  if type(o) == "string" then o = _G[o] end
  assert(type(o) == "table" and getmetatable(o) == MadeFont, "Font:SetFontObject(): not a font")
  self._font = o._font and { unpack(o._font) }; self._parentFont = o
end
function MadeFont:GetFontObject() return self._parentFont end
function MadeFont:CopyFontObject(o)
  if type(o) == "string" then o = _G[o] end
  assert(type(o) == "table" and getmetatable(o) == MadeFont, "Font:CopyFontObject(): not a font")
  self._font = o._font and { unpack(o._font) }
  self._tc, self._shadowOffset, self._shadowColor, self._jh, self._jv = o._tc, o._shadowOffset, o._shadowColor, o._jh, o._jv
end
function MadeFont:SetTextColor(r, g, b, a) self._tc = { r, g, b, a or 1 } end
function MadeFont:GetTextColor() local c = self._tc or { 1, 1, 1, 1 } return c[1], c[2], c[3], c[4] end
function MadeFont:SetShadowOffset(x, y) self._shadowOffset = { x, y } end
function MadeFont:GetShadowOffset() local o = self._shadowOffset or { 0, 0 } return o[1], o[2] end
function MadeFont:SetShadowColor(r, g, b, a) self._shadowColor = { r, g, b, a or 1 } end
function MadeFont:GetShadowColor() local c = self._shadowColor or { 0, 0, 0, 1 } return c[1], c[2], c[3], c[4] end
function MadeFont:SetJustifyH(j) self._jh = j end
function MadeFont:GetJustifyH() return self._jh or "CENTER" end
function MadeFont:SetJustifyV(j) self._jv = j end
function MadeFont:GetJustifyV() return self._jv or "MIDDLE" end
function MadeFont:SetSpacing(n) self._spacing = n end
function MadeFont:GetSpacing() return self._spacing or 0 end
function MadeFont:SetAlpha(a) self._alpha = a end
function MadeFont:GetAlpha() return self._alpha or 1 end
function CreateFont(name)
  assert(type(name) == "string" and _G[name] == nil, "CreateFont needs a new global name")
  local f = setmetatable({ _name = name }, MadeFont)
  _G[name] = f
  M.madeFonts = M.madeFonts or {}
  M.madeFonts[name] = f
  return f
end
local FONT_OBJECTS = { GameFontNormalLarge = 16, GameFontNormal = 12, GameFontHighlight = 12, GameFontNormalSmall = 10,
  GameFontHighlightSmall = 10, GameFontDisableSmall = 10, ChatFontNormal = 14, GameFontNormalOutline = 12, GameFontHighlightOutline = 12,
  GameFontHighlightHuge = 20, NumberFontNormal = 14 }
M.gameFonts = {}
do
  local list = dofile(TOOLS_DIR .. "/forever_fonts.lua")
  for name in pairs(FONT_OBJECTS) do assert(list[name], "not a WoW Forever font: " .. name) end
  for name, def in pairs(list) do
    M.gameFonts[name] = def
    _G[name] = setmetatable({ _name = name, _game = true, _font = { "Fonts\\ARIALN.TTF", FONT_OBJECTS[name] or 10, "OUTLINE" } }, MadeFont)
  end
end
-- a font object named by the game or an addon (a name or the object), or nil
local function fontObject(o)
  if type(o) == "string" then o = rawget(_G, o) end
  if type(o) == "table" and getmetatable(o) == MadeFont then return o end
end
M.FontObject = fontObject
function FontString:SetFontObject(o)
  if o == nil then self._font, self._fontObject = nil, nil; return end
  local f = fontObject(o)
  if not f then
    if type(o) == "table" and o._fontTemplate then f = o else error("FontString:SetFontObject(): no font named " .. tostring(o)) end
  end
  if f._game then
    self._font = { "OBJ:" .. f._name, FONT_OBJECTS[f._name] or 10, "" }
  else
    self._font = { f._font and f._font[1] or "OBJ:" .. f._name, f._font and f._font[2] or 10, "" }
  end
  self._fontObject = f._name
end
function FontString:SetText(t)
  if not self._font then error("FontString:SetText(): Font not set") end
  if t ~= nil and type(t) ~= "string" and type(t) ~= "number" and not issecretvalue(t) then error("bad SetText arg " .. type(t)) end
  self._text = t
end
function FontString:GetText() return self._text end
function FontString:SetTextColor(r, g, b, a) self._tc = { r, g, b, a or 1 } end
function FontString:GetTextColor() local c = self._tc or { 1, 1, 1, 1 } return c[1], c[2], c[3], c[4] end
function FontString:GetFontObject() return self._fontObject and _G[self._fontObject] or nil end
function FontString:SetJustifyH(j) self._jh = j end
function FontString:SetWordWrap() end
function FontString:SetJustifyV(j) self._jv = j end
function FontString:SetSpacing(n) self._spacing = n end
-- what the game draws of a text: colour codes and inline textures take no room
local function plainText(t)
  return (tostring(t or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "  "))
end
M.PlainText = plainText
local function textWidth(fs, t)
  local size = fs._font and fs._font[2] or 10
  if MEASURE then return MEASURE(fs._font and fs._font[1] or "OBJ", size, t) end
  return #t * size * 0.5
end
-- wrapped text: lines of the set width, word by word as the game wraps them (at most its
-- maximum number of lines)
function FontString:GetStringHeight()
  local size = self._font and self._font[2] or 10
  local w = self._w
  local lines = 0
  for para in (plainText(reveal(self._text)) .. "\n"):gmatch("(.-)\n") do
    if w and w > 0 then
      local n, cur = 1, ""
      for word in para:gmatch("%S+") do
        local try = cur == "" and word or cur .. " " .. word
        if cur ~= "" and textWidth(self, try) > w then n = n + 1; cur = word else cur = try end
      end
      lines = lines + n
    else
      lines = lines + 1
    end
  end
  if self._maxLines and self._maxLines > 0 then lines = math.min(lines, self._maxLines) end
  return lines * (size + (self._spacing or 0))
end
function FontString:SetMaxLines(n) self._maxLines = n end
function FontString:SetFormattedText(fmt, ...) -- (a secret among its values: a secret text, as the game makes it)
  local args, secret = { ... }, false
  for i = 1, select("#", ...) do if issecretvalue(args[i]) then secret = true; args[i] = reveal(args[i]) end end
  local text = string.format(fmt, unpack(args, 1, select("#", ...)))
  self:SetText(secret and M.Secret(text) or text)
end
function FontString:GetStringWidth()
  return textWidth(self, plainText(reveal(self._text)))
end
FontString.GetUnboundedStringWidth = FontString.GetStringWidth
function FontString:IsTruncated() return false end
function FontString:SetShadowColor(r, g, b, a) self._shadow = { r, g, b, a } end
function FontString:SetShadowOffset(x, y) self._shadowOffset = { x, y } end
function Texture:SetRotation(r) self._rotation = r end

local Frame = class("Frame", Region)
function Frame:SetScript(name, fn)
  self._scripts = self._scripts or {}; self._scripts[name] = fn
  -- (as the game: a shown child's OnShow runs too as its parent shows)
  local p = rawget(self, "_parent")
  if name == "OnShow" and fn and p and not (p._showKids and p._showKids[self]) then
    p._showKids = p._showKids or {}; p._showKids[self] = true
  end
end
function Frame:IsProtected() return self._protected == true, false end
function Frame:GetScript(name) return self._scripts and self._scripts[name] end
function Frame:HookScript(name, fn)
  local old = self:GetScript(name)
  local gen = M.addonLoads or 0
  local hook = gen == 0 and fn or function(...) if M.LiveHook(gen) then return fn(...) end end
  self:SetScript(name, old and function(...) old(...); hook(...) end or hook)
end
local function KidsShow(self)
  for kid in pairs(self._showKids or {}) do
    if kid._parent == self and kid:IsShown() then
      if kid._scripts and kid._scripts.OnShow then kid._scripts.OnShow(kid) end
      KidsShow(kid)
    end
  end
end
function Frame:Show()
  local was = self:IsShown(); self._shown = true
  if not was and self._scripts and self._scripts.OnShow then self._scripts.OnShow(self) end
  if not was and M.showKids then KidsShow(self) end
end
-- (a region's name: a global, as the game makes it, never over a global something else already holds)
local function regionName(r, name)
  if type(name) ~= "string" then return end
  rawset(r, "_name", name)
  local old = rawget(_G, name)
  if old == nil or (type(old) == "table" and old._kind ~= nil) then _G[name] = r end
end
-- (the load a region belongs to, as a frame's (CreateFrame): a texture an addon's load before a /reload put on one of the
-- game's frames is gone with it)
local function loadGen() return (M.gameBuild or 0) > 0 and 0 or (M.addonLoads or 0) end
function Frame:CreateTexture(name, layer, inherits, sublevel)
  local t = setmetatable({ _parent = self, _layer = layer or "ARTWORK", _sublayer = sublevel, _kind = "Texture", _gen = loadGen() }, instMT(Texture))
  regionName(t, name)
  table.insert(M.regions, t); return t
end
-- a line between two points of frames (the game's Line, a texture drawn from its start point to its end point)
local Line = class("Line", Texture)
function Line:SetStartPoint(point, rel, x, y) self._start = { point, rel, x or 0, y or 0 } end
function Line:SetEndPoint(point, rel, x, y) self._end = { point, rel, x or 0, y or 0 } end
function Line:GetStartPoint() local p = self._start if p then return p[1], p[2], p[3], p[4] end end
function Line:GetEndPoint() local p = self._end if p then return p[1], p[2], p[3], p[4] end end
function Line:SetThickness(v) self._thickness = v end
function Line:GetThickness() return self._thickness or 1 end
function Line:ClearAllPoints() self._start = nil; self._end = nil end
function Frame:CreateLine(name, layer)
  local t = setmetatable({ _parent = self, _layer = layer or "ARTWORK", _kind = "Texture", _line = true, _gen = loadGen() }, instMT(Line))
  regionName(t, name)
  table.insert(M.regions, t); return t
end
function Frame:CreateFontString(name, layer, template)
  local fs = setmetatable({ _parent = self, _layer = layer or "ARTWORK", _kind = "FontString", _gen = loadGen() }, instMT(FontString))
  regionName(fs, name)
  if template and M.xmlFontTemplates and M.xmlFontTemplates[template] then M.XmlFontApply(fs, M.xmlFontTemplates[template])
  elseif template and M.gameFontTemplates and M.gameFontTemplates[template] then fs:SetFontObject(M.gameFontTemplates[template])
  elseif template then fs:SetFontObject(template) end
  table.insert(M.regions, fs); return fs
end
function Frame:SetClampedToScreen(v) self._clamped = v end
-- a frame's children and regions, in the order they were made (as the game gives them); those of an addon's load before
-- a /reload are gone, as in the game (M.Stale). (One index by parent, made again when a frame or region is made, one
-- changes parent or the addon is loaded again: a walk over a window's children asks it many times.)
local tree = {}
local function treeIndex()
  local key = #M.frames .. ":" .. #M.regions .. ":" .. (M.parentMoves or 0) .. ":" .. (M.addonLoads or 0)
  if tree.key == key and tree.frames == M.frames and tree.regions == M.regions then return tree end
  local kids, regs = {}, {}
  for _, f in ipairs(M.frames) do
    local p = f._parent
    if p and not M.Stale(f) then kids[p] = kids[p] or {}; table.insert(kids[p], f) end
  end
  for _, r in ipairs(M.regions) do
    local p = r._parent
    if p and not M.Stale(r) then regs[p] = regs[p] or {}; table.insert(regs[p], r) end
  end
  tree = { key = key, frames = M.frames, regions = M.regions, kids = kids, regs = regs }
  return tree
end
function Frame:GetChildren()
  local list = treeIndex().kids[self]
  if list then return unpack(list) end
end
function Frame:GetNumChildren() return select("#", self:GetChildren()) end
function Frame:GetRegions()
  local list = treeIndex().regs[self]
  if list then return unpack(list) end
end
function Frame:GetNumRegions() return select("#", self:GetRegions()) end
function Frame:SetClampRectInsets(l, r, t, b) self._clampInsets = { l, r, t, b } end
function Frame:CreateMaskTexture(name, layer)
  local t = setmetatable({ _parent = self, _layer = layer or "ARTWORK", _kind = "Texture", _mask = true, _gen = loadGen() }, instMT(Texture))
  table.insert(M.regions, t); return t
end
function Frame:SetClipsChildren(v) self._clips = v end
function Frame:GetName() return self._name end
function Region:GetName() return rawget(self, "_name") end
function Frame:SetMovable(v) self._movable = v end
function Frame:GetFrameStrata()
  local f = self
  while f do if f._strata then return f._strata end f = f._parent end
  return "MEDIUM"
end
function Frame:EnableMouse(v) self._mouse = v end
function Frame:EnableMouseWheel(v) self._wheel = v end
function Frame:RegisterForDrag() end
function Frame:SetDontSavePosition() end
function Frame:SetFrameLevel(l) self._level = l end
function Frame:GetFrameLevel() return self._level or 1 end
function Frame:SetFrameStrata(s) self._strata = s end
function Frame:SetToplevel(on) self._toplevel = on and true or nil end
function Frame:IsToplevel() return self._toplevel == true end
function Frame:EnableKeyboard(on) self._keyboard = on end
function Frame:SetPropagateKeyboardInput(on)
  if M.Locked() then error("SetPropagateKeyboardInput in combat") end
  self._propagate = on
end
-- a key pressed while a frame takes the keyboard: OnKeyDown, then OnChar for a character
function M.Key(frame, key, char) return M.Hardware(M.KeyRaw, frame, key, char) end
function M.KeyRaw(frame, key, char)
  if frame._scripts.OnKeyDown then frame._scripts.OnKeyDown(frame, key) end
  if char and frame._scripts.OnChar then frame._scripts.OnChar(frame, char) end
end
function Frame:Raise() self._raised = (self._raised or 0) + 1 end
function Frame:SetHitRectInsets(l, r, t, b) self._hit = { l, r, t, b } end
function Frame:SetID(id) self._id = id end
function Frame:GetID() return self._id or 0 end
function Frame:SetScale(s) assert(type(s) == "number" and s > 0, "bad scale"); self._scale = s end
function Frame:GetScale() return self._scale or 1 end
function Frame:GetEffectiveScale() local p = self._parent; return (self._scale or 1) * (p and p:GetEffectiveScale() or 1) end
function Frame:GetCenter()
  local l, b, w, h = M.Rect(self)
  if not l then return nil end
  return l + w / 2, b + h / 2
end
function Frame:StartMoving() assert(self._movable, "not movable"); self._moving = true end
function Frame:StopMovingOrSizing() self._moving = false end
function Frame:RegisterEvent(e)
  if not KNOWN_EVENTS[e] then error("Attempt to register unknown event \"" .. e .. "\"") end
  self._events = self._events or {}; self._events[e] = true
  -- (its place in the order the events reach the frames: the order they first registered one, every run the same)
  if not M.eventFrames[self] then M.eventSeq = (M.eventSeq or 0) + 1; M.eventFrames[self] = M.eventSeq end
end
function Frame:RegisterUnitEvent(e, u, u2) self:RegisterEvent(e); self._unitFilter = self._unitFilter or {}; self._unitFilter[e] = { u, u2 } end
function Frame:UnregisterEvent(e) if self._events then self._events[e] = nil end end
function Frame:UnregisterAllEvents() self._events = {}; self._unitFilter = nil end
function Frame:IsVisible()
  local f = self
  while f do if not f:IsShown() then return false end f = f._parent end
  return true
end

-- (the modern client's: strata and level kept as they are, whatever the parent does)
function Frame:SetFixedFrameStrata(v) self._fixedStrata = v and true or false end
function Frame:SetFixedFrameLevel(v) self._fixedLevel = v and true or false end
function Frame:HasFixedFrameStrata() return self._fixedStrata == true end
function Frame:HasFixedFrameLevel() return self._fixedLevel == true end
local Button = class("Button", Frame)
-- (a Click() from the test's own code is the player's click: a hardware event; one from an addon's code is not)
local function FromTest(level)
  local info = debug.getinfo(level + 1, "S")
  local src = info and info.source or ""
  return not src:find("%.lua$")
end
function Button:Click(button)
  if self._disabled then return end
  if M.hw <= 0 and FromTest(2) then return M.Hardware(self.Click, self, button) end
  if self._kind == "CheckButton" then self._checked = not self._checked end
  local scripts = self._scripts
  if scripts and scripts.PreClick then scripts.PreClick(self, button or "LeftButton") end
  if scripts and scripts.OnClick then scripts.OnClick(self, button or "LeftButton") end
  if scripts and scripts.PostClick then scripts.PostClick(self, button or "LeftButton") end
end
function Button:RegisterForClicks(...) self._clicks = { ... } end
-- (a state texture given as a texture of the button's is that state's texture, as the game: its getter gives it)
local function isTex(t) return type(t) == "table" and t._kind == "Texture" end
function Button:SetDisabledTexture(t) self._disabledTexture = t; if isTex(t) then self._dtex = t end end
function Button:Disable() self._disabled = true end
function Button:Enable() self._disabled = false end
function Button:IsEnabled() return not self._disabled end
function Button:SetText(t)
  if not self._textFS then self._textFS = self:CreateFontString(nil, "OVERLAY", self._normalFont or "GameFontNormal"); self._textFS:SetPoint("CENTER") end
  self._textFS:SetText(t)
end
function Button:GetText() return self._textFS and self._textFS._text end
function Button:GetFontString() return self._textFS end
function Button:SetFontString(fs) self._textFS = fs end
function Button:SetNormalFontObject(o)
  if type(o) == "table" then o = o._name end
  self._normalFont = o
  if self._textFS then self._textFS:SetFontObject(o) end
end
function Button:SetHighlightFontObject() end
function Button:SetDisabledFontObject(o) self._disabledFont = o end
function Button:SetEnabled(v) self._disabled = not v end
function Button:SetNormalTexture(t) self._normalTex = t; if isTex(t) then self._ntex = t end end
function Button:SetPushedTexture(t) self._pushedTex = t; if isTex(t) then self._ptex = t end end
function Button:GetNormalTexture()
  if not self._ntex then self._ntex = self:CreateTexture(nil, "ARTWORK"); self._ntex:SetAllPoints() end
  return self._ntex
end
local function StateTexture(self, key, layer)
  if not self[key] then self[key] = self:CreateTexture(nil, layer); self[key]:SetAllPoints() end
  return self[key]
end
function Button:GetPushedTexture() return StateTexture(self, "_ptex", "ARTWORK") end
function Button:GetDisabledTexture() return StateTexture(self, "_dtex", "ARTWORK") end
function Button:GetHighlightTexture() return StateTexture(self, "_htex", "HIGHLIGHT") end
function Button:SetHighlightTexture(t) self._highlightTex = t; if isTex(t) then self._htex = t end end
function Button:SetButtonState(state, locked) self._state = state end
function Button:GetButtonState() if self._disabled then return "DISABLED" end return self._state or "NORMAL" end
function Button:LockHighlight() self._locked = true end
function Button:UnlockHighlight() self._locked = false end
-- (the game's SetNormalAtlas and kin: the state's texture given that atlas)
function Button:SetNormalAtlas(a) local t = self:GetNormalTexture(); t:SetAtlas(a); self._normalTex = t end
function Button:SetPushedAtlas(a) local t = StateTexture(self, "_ptex", "ARTWORK"); t:SetAtlas(a); self._pushedTex = t end
function Button:SetHighlightAtlas(a) local t = StateTexture(self, "_htex", "HIGHLIGHT"); t:SetAtlas(a); self._highlightTex = t end
function Button:SetDisabledAtlas(a) local t = StateTexture(self, "_dtex", "ARTWORK"); t:SetAtlas(a); self._disabledTexture = t end
local CheckButton = class("CheckButton", Button)
function CheckButton:SetChecked(v) self._checked = v and true or false end
function CheckButton:GetChecked() return self._checked or false end
function CheckButton:SetCheckedTexture(t) self._checkedTex = t; if isTex(t) then self._ctex = t end end
function CheckButton:SetDisabledCheckedTexture(t) self._disabledCheckedTex = t; if isTex(t) then self._dctex = t end end
function CheckButton:GetDisabledCheckedTexture() return StateTexture(self, "_dctex", "OVERLAY") end
function CheckButton:GetCheckedTexture() return StateTexture(self, "_ctex", "OVERLAY") end

-- The game's DropdownButton (Blizzard_Menu's DropdownButtonMixin): SetupMenu(generator) builds its menu description
-- and shows the selection (the selected radios' and checkboxes' texts, or its default text); a press opens and closes
-- its menu (M.menu, picked with M.MenuPick as a context menu); OnMenuOpen / OnMenuClose callbacks
local DropdownButton = class("DropdownButton", Button)
DropdownButtonMixin = { Event = { OnMenuOpen = "OnMenuOpen", OnMenuClose = "OnMenuClose", OnUpdate = "OnUpdate" } }
local function ddSelections(items, out)
  for _, item in ipairs(items) do
    if (item.kind == "radio" or item.kind == "checkbox") and item.isSelected and item.isSelected(item.data) then out[#out + 1] = item end
    if item.items then ddSelections(item.items, out) end
  end
  return out
end
function DropdownButton:SetupMenu(generator) self._generator = generator; self:GenerateMenu() end
function DropdownButton:GenerateMenu()
  if not self._generator then return end
  local desc = { items = {} }
  self._generator(self, MenuRoot(desc))
  self._desc = desc
  self:UpdateSelection()
end
function DropdownButton:UpdateSelection()
  local text = self._overrideText
  if not text then
    local sel = ddSelections(self._desc and self._desc.items or {}, {})
    if self._selectionText then text = self._selectionText(sel)
    elseif #sel > 0 then
      local parts = {}
      for i, item in ipairs(sel) do parts[i] = self._translator and self._translator(item) or item.text end
      text = table.concat(parts, ", ")
    else text = self._defaultText end
  end
  self._shownText = text
  if self.Text then self.Text:SetText(text or "") end
end
function DropdownButton:Update() self:UpdateSelection() end
function DropdownButton:Signal() self:GenerateMenu() end
function DropdownButton:SetDefaultText(t) self._defaultText = t; self:UpdateSelection() end
function DropdownButton:GetDefaultText() return self._defaultText end
function DropdownButton:OverrideText(t) self._overrideText = t; self:UpdateSelection() end
function DropdownButton:SetSelectionTranslator(fn) self._translator = fn; self:UpdateSelection() end
function DropdownButton:SetSelectionText(fn) self._selectionText = fn; self:UpdateSelection() end
function DropdownButton:GetText() return self._shownText end
function DropdownButton:GetMenuDescription() return self._desc end
function DropdownButton:IsMenuOpen() return M.menu ~= nil and M.menu.owner == self and M.menu:IsShown() end
function DropdownButton:OpenMenu()
  if not self._generator or not self:IsEnabled() then return end
  if M.menu then M.menu:Close() end
  M.menu = MenuUtil.CreateContextMenu(self, self._generator)
  M.menu._dropdown = self
  for _, cb in ipairs((self._callbacks or {}).OnMenuOpen or {}) do cb.fn(cb.owner, self) end
end
function DropdownButton:CloseMenu() if self:IsMenuOpen() then M.menu:Close() end end
-- (DropdownButton.lua's CollectSelectionData: the radio before the first one selected that can be picked, the one
-- after it, and the entries selected; Increment and Decrement pick them, Pick an entry as a click does)
local function ddFlat(items, out)
  for _, item in ipairs(items or {}) do out[#out + 1] = item; if item.items then ddFlat(item.items, out) end end
  return out
end
local function ddCanSelect(item) return not (item.IsEnabled and not item:IsEnabled()) and item.isEnabled ~= false end
function DropdownButton:CollectSelectionData()
  if not self._desc then return nil, nil, {} end
  local firstSelected, nextRadio, previous, selections = nil, nil, {}, {}
  for _, item in ipairs(ddFlat(self._desc.items, {})) do
    local selected = (item.kind == "radio" or item.kind == "checkbox") and item.isSelected and item.isSelected(item.data) and true or false
    if selected then selections[#selections + 1] = item end
    local isRadio = item.kind == "radio"
    if nextRadio == nil and firstSelected ~= nil and not selected and isRadio and ddCanSelect(item) then nextRadio = item end
    if isRadio and selected and firstSelected == nil then firstSelected = item end
    if isRadio and not firstSelected then previous[#previous + 1] = item end
  end
  local previousRadio
  for i = #previous, 1, -1 do if ddCanSelect(previous[i]) then previousRadio = previous[i] break end end
  return previousRadio, nextRadio, selections
end
function DropdownButton:GetSelectionData() local _, _, sel = self:CollectSelectionData() return sel and sel[1] or nil end
function DropdownButton:Pick(item)
  if not item then return false end
  if item.kind == "radio" or item.kind == "checkbox" then
    if not item.setSelected then return false end
    item.setSelected(item.data)
  elseif item.callback then item.callback(item.data) else return false end
  self:UpdateSelection()
  return true
end
function DropdownButton:Increment() local _, nextRadio = self:CollectSelectionData() self:Pick(nextRadio) end
function DropdownButton:Decrement() local previousRadio = self:CollectSelectionData() self:Pick(previousRadio) end
function DropdownButton:Rotate(forward) if forward then self:Increment() else self:Decrement() end end
-- (where its menu opens: the anchor kept, this mock's menu having no place; SignalUpdate, as Signal, makes it again)
function DropdownButton:SetMenuAnchor(anchor) self._menuAnchor = anchor end
function DropdownButton:SignalUpdate() self:GenerateMenu() end
function DropdownButton:HasElements() local d = self._desc return d ~= nil and d.items ~= nil and #d.items > 0 end
function DropdownButton:EnableRegenerateOnResponse() self._regenerate = true end
function DropdownButton:SetMenuOpen(open) if open then self:OpenMenu() else self:CloseMenu() end end
function DropdownButton:RegisterCallback(event, fn, owner)
  self._callbacks = self._callbacks or {}
  self._callbacks[event] = self._callbacks[event] or {}
  table.insert(self._callbacks[event], { fn = fn, owner = owner })
end
function DropdownButton:UnregisterCallback(event, owner)
  local list = self._callbacks and self._callbacks[event] or {}
  for i = #list, 1, -1 do if list[i].owner == owner then table.remove(list, i) end end
end
function DropdownButton:HandlesGlobalMouseEvent(button, event) return event == "GLOBAL_MOUSE_DOWN" and button == "LeftButton" end
function DropdownButton:Click(button)
  if self:IsMenuOpen() then self:CloseMenu() else self:OpenMenu() end
  local fn = self._scripts and self._scripts.OnClick
  if fn then fn(self, button or "LeftButton", false) end
end

local StatusBar = class("StatusBar", Frame)
function StatusBar:SetStatusBarTexture(f)
  self._bartex = f
  if not self._fill then
    self._fill = setmetatable({ _parent = self, _layer = "ARTWORK", _kind = "Texture", _fillOf = self }, instMT(Texture))
  end
  -- (a file or a file ID: the fill's texture, as the game's; an atlas name sets its atlas)
  if type(f) == "number" or (type(f) == "string" and (f:find("\\", 1, true) or f:find("/", 1, true))) then
    self._fill._file = f; self._fill._atlas = nil
  elseif type(f) == "string" and f ~= "" then
    self._fill._atlas = f
  end
end
function StatusBar:GetStatusBarTexture() return self._fill end
function StatusBar:SetMinMaxValues(a, b) self._min, self._max = a, b end
function StatusBar:GetMinMaxValues() return self._min, self._max end
function StatusBar:SetValue(v, interp)
  if v == nil then error("SetValue(nil)") end
  if type(v) ~= "number" and not issecretvalue(v) then error("bad SetValue") end
  self._value = v
end
function StatusBar:GetValue() return self._value end
function StatusBar:SetStatusBarColor(r, g, b, a) self._barcolor = { r, g, b, a or 1 } end

local Slider = class("Slider", Frame)
function Slider:SetOrientation() end
function Slider:SetMinMaxValues(a, b) self._min, self._max = a, b end
function Slider:GetMinMaxValues() return self._min or 0, self._max or 0 end
function Slider:SetValueStep(s) self._step = s end
function Slider:SetObeyStepOnDrag() end
function Slider:SetThumbTexture(f)
  if type(f) == "table" and f._kind == "Texture" then self._thumb = f return end
  self._thumb = self._thumb or self:CreateTexture(nil, "OVERLAY")
  self._thumb:SetTexture(f)
end
function Slider:GetThumbTexture() return self._thumb end
function Slider:SetValue(v)
  v = math.max(self._min or 0, math.min(self._max or 0, v)) -- (a new slider: 0 to 0, as the game)
  local old = self._value; self._value = v
  if old ~= v and self._scripts and self._scripts.OnValueChanged then self._scripts.OnValueChanged(self, v, false) end
end
function Slider:GetValue() return self._value or self._min end

local EditBox = class("EditBox", Frame)
function EditBox:SetAutoFocus() end
function EditBox:SetNumeric() end
function EditBox:SetMaxLetters(n) self._maxLetters = n end
function EditBox:GetMaxLetters() return self._maxLetters or 0 end
function EditBox:SetFontObject(o) self._fontObject = o end
function EditBox:GetFontObject() return self._fontObject end
function EditBox:SetJustifyH() end
function EditBox:SetTextInsets() end
function EditBox:SetText(t) self._text = tostring(t) end
function EditBox:SetMultiLine(v) self._multi = v end
function EditBox:HighlightText() self._highlighted = true end
function EditBox:SetCursorPosition(p) self._cursor = p end
-- typing (or pasting) into the box: OnTextChanged with userInput
function M.Type(e, text)
  e._text = text
  if e._scripts and e._scripts.OnTextChanged then e._scripts.OnTextChanged(e, true) end
end
function EditBox:GetText() return self._text or "" end
function EditBox:ClearFocus()
  local had = self._focus
  self._focus = false
  if had and self._scripts and self._scripts.OnEditFocusLost then self._scripts.OnEditFocusLost(self) end
end
function EditBox:HasFocus() return self._focus or false end
function EditBox:SetFocus() self._focus = true; M.focus = self end
function GetCurrentKeyBoardFocus() if M.focus and M.focus._focus then return M.focus end end

local ScrollFrame = class("ScrollFrame", Frame)
function ScrollFrame:SetScrollChild(c) self._child = c; c._scrollParent = self; c._points = { { "TOPLEFT", self, "TOPLEFT", 0, 0 } } end
function ScrollFrame:GetScrollChild() return self._child end
function ScrollFrame:SetVerticalScroll(v) self._vs = v end -- (what is anchored to the child moves: absRect)
function ScrollFrame:GetVerticalScroll() return self._vs or 0 end
function ScrollFrame:GetVerticalScrollRange()
  if not self._child then return 0 end
  M.ResetLayout()
  return math.max(0, self._child:GetHeight() - self:GetHeight())
end
function ScrollFrame:UpdateScrollChildRect() end

local ColorSelect = class("ColorSelect", Frame)
local AuraContainer = class("AuraContainer", Frame)
-- the game's other built-in frame types (their methods: its API documentation's, filled below)
local Model = class("Model", Frame)
local PlayerModel = class("PlayerModel", Model)
local DressUpModel = class("DressUpModel", PlayerModel)
local TabardModel = class("TabardModel", PlayerModel)
local CinematicModel = class("CinematicModel", PlayerModel)
local ModelScene = class("ModelScene", Frame)
local MessageFrame = class("MessageFrame", Frame)
local SimpleHTML = class("SimpleHTML", Frame)
local MovieFrame = class("MovieFrame", Frame)
local Browser = class("Browser", Frame)
local OffScreenFrame = class("OffScreenFrame", Frame)
-- The game's ScrollingMessageFrame (a type its UI makes of a frame and ScrollingMessageFrameMixin, Blizzard_SharedXML):
-- its messages as the mixin keeps them ({ message, r, g, b, extraData, timestamp }), at most 120 at first;
-- GetMessageInfo(1) the oldest; ForEachMessage from the newest, as its history buffer goes.
local SMF = class("ScrollingMessageFrame", Frame)
local function smfList(self)
  local l = rawget(self, "_smf")
  if not l then l = {}; rawset(self, "_smf", l) end
  return l
end
local function smfPack(message, r, g, b, ...)
  local n = select("#", ...)
  local extra
  if n > 0 then extra = { ... }; extra.n = n end
  return { message = message, r = r, g = g, b = b, extraData = extra, timestamp = GetTime() }
end
local function smfUnpack(e)
  if e.extraData then return e.message, e.r, e.g, e.b, unpack(e.extraData, 1, e.extraData.n) end
  return e.message, e.r, e.g, e.b
end
function SMF:AddMessage(message, r, g, b, ...)
  local l = smfList(self)
  l[#l + 1] = smfPack(message, r, g, b, ...)
  while #l > (rawget(self, "_maxLines") or 120) do table.remove(l, 1) end
end
function SMF:BackFillMessage(message, r, g, b, ...)
  local l = smfList(self)
  if #l < (rawget(self, "_maxLines") or 120) then table.insert(l, 1, smfPack(message, r, g, b, ...)) end
end
function SMF:GetNumMessages() return #smfList(self) end
function SMF:GetMessageInfo(i) local e = smfList(self)[i]; if e then return smfUnpack(e) end end
function SMF:ForEachMessage(op)
  local l = smfList(self)
  for i = #l, 1, -1 do if op(l[i]) then break end end
end
function SMF:RemoveMessagesByPredicate(pred)
  local l, keep = smfList(self), {}
  for _, e in ipairs(l) do if not pred(smfUnpack(e)) then keep[#keep + 1] = e end end
  rawset(self, "_smf", keep)
end
function SMF:TransformMessages(pred, transform)
  local l = smfList(self)
  for i, e in ipairs(l) do
    if pred(smfUnpack(e)) then local t = smfPack(transform(smfUnpack(e))); t.timestamp = e.timestamp; l[i] = t end
  end
end
function SMF:AdjustMessageColors(fn)
  for _, e in ipairs(smfList(self)) do
    local change, r, g, b = fn(smfUnpack(e))
    if change and (type(r) == "number" or type(g) == "number" or type(b) == "number") then e.r, e.g, e.b = r, g, b end
  end
end
function SMF:Clear() rawset(self, "_smf", {}); self._scrollOffset = 0 end
function SMF:SetMaxLines(n)
  self._maxLines = n
  local l = smfList(self)
  while #l > n do table.remove(l, 1) end
end
function SMF:GetMaxLines() return rawget(self, "_maxLines") or 120 end
function SMF:SetScrollOffset(n) self._scrollOffset = math.max(0, math.min(n, math.max(0, #smfList(self) - 1))) end
function SMF:GetScrollOffset() return rawget(self, "_scrollOffset") or 0 end
function SMF:GetMaxScrollRange() return math.max(0, #smfList(self) - 1) end
function SMF:ScrollByAmount(n) self:SetScrollOffset(self:GetScrollOffset() + n) end
function SMF:ScrollUp() self:ScrollByAmount(1) end
function SMF:ScrollDown() self:ScrollByAmount(-1) end
function SMF:PageUp() self:ScrollByAmount(10) end
function SMF:PageDown() self:ScrollByAmount(-10) end
function SMF:ScrollToTop() self:SetScrollOffset(self:GetMaxScrollRange()) end
function SMF:ScrollToBottom() self:SetScrollOffset(0) end
function SMF:AtTop() return self:GetScrollOffset() >= self:GetMaxScrollRange() end
function SMF:AtBottom() return self:GetScrollOffset() == 0 end
function SMF:SetScrollAllowed(v) self._scrollAllowed = v end
function SMF:IsScrollAllowed() return rawget(self, "_scrollAllowed") ~= false end
function SMF:SetFading(v) self._fading = v end
function SMF:GetFading() return rawget(self, "_fading") ~= false end
function SMF:SetTimeVisible(v) self._timeVisible = v end
function SMF:GetTimeVisible() return rawget(self, "_timeVisible") or 10 end
function SMF:SetFadeDuration(v) self._fadeDuration = v end
function SMF:GetFadeDuration() return rawget(self, "_fadeDuration") or 3 end
function SMF:SetInsertMode(v) self._insertMode = v end
function SMF:GetInsertMode() return rawget(self, "_insertMode") or SCROLLING_MESSAGE_FRAME_INSERT_MODE_BOTTOM end
function SMF:SetTextCopyable(v) self._copyable = v end
function SMF:IsTextCopyable() return rawget(self, "_copyable") == true end
function SMF:IsSelectingText() return false end
function SMF:ResetAllFadeTimes() end
function SMF:GetNumVisibleLines() return math.min(#smfList(self), 20) end
function SMF:GetPagingScrollAmount() return 10 end
for _, k in ipairs({ "OnScrollChangedCallback", "OnTextCopiedCallback", "OnLineRightClickedCallback" }) do
  SMF["Set" .. k] = function(self, fn) self["_" .. k] = fn end
  SMF["Get" .. k] = function(self) return rawget(self, "_" .. k) end
end
-- (its font, as the game's FontableFrameMixin keeps it: a font object, else a font of its own)
function SMF:SetFontObject(o)
  if type(o) == "string" then o = _G[o] end
  self._fontObj = o
end
function SMF:GetFontObject() return rawget(self, "_fontObj") end
function SMF:HasFontObject() return rawget(self, "_fontObj") ~= nil end
function SMF:SetFont(path, size, flags)
  if type(path) ~= "string" or type(size) ~= "number" then error("bad SetFont args") end
  self._font = { path, size, flags or "" }
  return true
end
function SMF:GetFont()
  local f = rawget(self, "_font")
  if f then return unpack(f) end
  local o = rawget(self, "_fontObj")
  if o then return o:GetFont() end
end
for _, k in ipairs({ "TextColor", "ShadowColor", "ShadowOffset", "Spacing", "JustifyH", "JustifyV", "IndentedWordWrap" }) do
  SMF["Set" .. k] = function(self, ...) self["_" .. k] = { ... } end
  SMF["Get" .. k] = function(self) local v = rawget(self, "_" .. k); if v then return unpack(v) end end
end
function SMF:AddOnDisplayRefreshedCallback(fn) end
function SMF:CallOnDisplayRefreshed() end
function SMF:ForEachVisibleLineText(fn) end
function SMF:ForEachMessageInfoText(fn) end
function SMF:RefreshLayout() end
function SMF:RefreshIfNecessary() end
function SMF:RefreshDisplay() end
function SMF:MarkLayoutDirty() end
function SMF:MarkDisplayDirty() end

-- The game's tooltips (a frame type of their own: GameTooltip, any made from GameTooltipTemplate): their lines kept in
-- _lines; what they are set to told to TooltipDataProcessor's post calls, as the game's tooltip data does
local Tooltip = class("GameTooltip", Frame)
M.tooltipPostCalls = {}
local function PostCalls(tip, kind, data)
  local P = TooltipDataProcessor
  if not (P and P._mock) then return end
  data = data or {}
  data.type = kind
  for _, c in ipairs(M.tooltipPostCalls) do
    if c[1] == kind or c[1] == P.AllTypes then c[2](tip, data) end
  end
end
M.TooltipPostCalls = PostCalls
function Tooltip:SetOwner(o, anchor) self._owner = o; self._anchor = anchor; self._lines = {}; self._unit = nil end
function Tooltip:GetOwner() return self._owner end
function Tooltip:IsOwned(o) return self._owner == o end
function Tooltip:SetAnchorType(a) self._anchor = a end
function Tooltip:GetAnchorType() return self._anchor or "ANCHOR_NONE" end
-- (its lines' texts, as the game's: <name>TextLeft<n> and <name>TextRight<n>, made as lines are added)
function M.TipText(tip, side, i)
  local name = tip:GetName()
  if not name then return nil end
  local key = name .. side .. i
  local fs = _G[key]
  if not fs then fs = tip:CreateFontString(key, "ARTWORK", "GameTooltipText"); _G[key] = fs end
  return fs
end
function M.TipLine(tip, i, l, r, lr, lg, lb, rr, rg, rb)
  local left, right = M.TipText(tip, "TextLeft", i), M.TipText(tip, "TextRight", i)
  if left then left:SetText(l); left:SetTextColor(lr or 1, lg or 0.82, lb or 0); left:Show() end
  if right then
    right:SetText(r); right:SetTextColor(rr or 1, rg or 0.82, rb or 0)
    if r ~= nil then right:Show() else right:Hide() end
  end
end
function Tooltip:SetText(t, r, g, b) self._lines = { t }; M.TipLine(self, 1, t, nil, r, g, b) end
-- (the line's text after the lines the tooltip has: NumLines, which a test may give)
function Tooltip:AddLine(t, r, g, b)
  local i = self:NumLines() + 1
  self._lines = self._lines or {}; table.insert(self._lines, t)
  M.TipLine(self, i, t, nil, r, g, b)
end
function Tooltip:AddDoubleLine(l, r, lr, lg, lb, rr, rg, rb)
  local i = self:NumLines() + 1
  self._lines = self._lines or {}; table.insert(self._lines, tostring(l) .. "\t" .. tostring(r))
  M.TipLine(self, i, l, r, lr, lg, lb, rr, rg, rb)
end
function Tooltip:ClearLines()
  local name = self:GetName()
  for i = 1, #(self._lines or {}) do
    for _, side in ipairs({ "TextLeft", "TextRight" }) do
      local fs = name and _G[name .. side .. i]
      if fs then fs:SetText(nil); fs:Hide() end
    end
  end
  self._lines = {}
end
function Tooltip:NumLines() return #(self._lines or {}) end
function Tooltip:AddTexture() end
function Tooltip:SetMinimumWidth() end
function Tooltip:SetPadding() end
function Tooltip:SetSpellByID(id) self._lines = { "spell:" .. id }; PostCalls(self, Enum.TooltipDataType.Spell, { id = id }) end
function Tooltip:SetItemByID(id) self._lines = { "item:" .. id }; PostCalls(self, Enum.TooltipDataType.Item, { id = id }) end
function Tooltip:SetHyperlink(link)
  self._lines = { tostring(link) }
  local kind, id = tostring(link):match("(%a+):(%d+)")
  if kind == "item" then PostCalls(self, Enum.TooltipDataType.Item, { id = tonumber(id) })
  elseif kind == "spell" then PostCalls(self, Enum.TooltipDataType.Spell, { id = tonumber(id) }) end
end
function Tooltip:SetUnit(u)
  self._unit = u
  self._lines = { (UnitName(u)) }
  PostCalls(self, Enum.TooltipDataType.Unit, { guid = UnitGUID and UnitGUID(u) or nil })
end
function Tooltip:GetUnit() if self._unit then return UnitName(self._unit), self._unit end end
function Tooltip:GetItem() end
function Tooltip:GetSpell() end
function Tooltip:FadeOut() self:Hide() end
function Tooltip:Hide() Region.Hide(self); self._owner = nil; self._unit = nil end

local Cooldown = class("Cooldown", Frame)
function Cooldown:SetCooldown(start, duration, modRate)
  if issecretvalue(start) or issecretvalue(duration) then error("SetCooldown: secret argument from tainted code") end
  if duration > 0 then self._cd = { start, duration } else self._cd = nil end
end
function Cooldown:SetCooldownFromDurationObject(d, clearIfZero)
  if d._duration > 0 then self._cd = { d._start, d._duration } elseif clearIfZero ~= false then self._cd = nil end
end
function Cooldown:Clear() self._cd = nil end
function Cooldown:SetHideCountdownNumbers(v) Guard(self); self._hideNumbers = v end
function Cooldown:SetCountdownAbbrevThreshold(s) self._abbrev = s end
function Cooldown:SetDrawBling(v) self._bling = v end
function Cooldown:SetDrawEdge(v) self._edge = v end
function Cooldown:SetDrawSwipe(v) self._swipe = v end
function Cooldown:SetSwipeColor(...) self._swipeColor = { ... } end
function Cooldown:SetReverse(v) Guard(self); self._reverse = v end
function Cooldown:GetCountdownFontString()
  if not self._countdown then self._countdown = self:CreateFontString(nil, "OVERLAY"); self._countdown:SetPoint("CENTER") end
  return self._countdown
end

-- Animations as the game runs them: a region's or frame's groups (CreateAnimationGroup), their animations, Play, Stop,
-- Pause, Finish and their scripts (OnPlay, OnStop, OnFinished...); M.FinishAnimations() ends every one playing (a group
-- that loops keeps playing), its alpha kept at the end when the group asks (SetToFinalAlpha)
local AnimGroup, Anim = { __name = "AnimationGroup" }, { __name = "Animation" }
AnimGroup.__index, Anim.__index = AnimGroup, Anim
M.AnimGroup, M.Anim = AnimGroup, Anim
local function animRun(o, n, ...) local fn = o._scripts and o._scripts[n]; if fn then return fn(o, ...) end end
local function animScripts(c, names)
  function c:SetScript(n, fn) assert(names[n], c.__name .. ":SetScript(): no script " .. tostring(n)); self._scripts = self._scripts or {}; self._scripts[n] = fn end
  function c:GetScript(n) return self._scripts and self._scripts[n] end
  function c:HasScript(n) return names[n] == true end
  function c:HookScript(n, fn)
    local old = self:GetScript(n)
    self:SetScript(n, old and function(...) old(...); return fn(...) end or fn)
  end
  function c:GetName() return self._name end
  function c:GetObjectType() return c.__name end
  function c:IsObjectType(t) return t == c.__name end
end
animScripts(AnimGroup, { OnPlay = true, OnPause = true, OnStop = true, OnFinished = true, OnLoop = true, OnUpdate = true })
animScripts(Anim, { OnPlay = true, OnPause = true, OnStop = true, OnFinished = true, OnUpdate = true })
function Region:CreateAnimationGroup(name, template)
  local g = setmetatable({ _parent = self, _name = name, _anims = {} }, AnimGroup)
  self._animGroups = self._animGroups or {}
  table.insert(self._animGroups, g)
  M.animGroups = M.animGroups or {}
  table.insert(M.animGroups, g)
  return g
end
function Region:GetAnimationGroups() return unpack(self._animGroups or {}) end
function Region:StopAnimating() for _, g in ipairs(self._animGroups or {}) do g:Stop() end end
function AnimGroup:GetParent() return self._parent end
function AnimGroup:CreateAnimation(kind, name, template)
  local a = setmetatable({ _group = self, _type = kind or "Animation", _name = name }, Anim)
  table.insert(self._anims, a)
  return a
end
function AnimGroup:GetAnimations() return unpack(self._anims) end
function AnimGroup:Play(reverse, offset)
  self._playing, self._paused, self._done, self._reverse = true, false, false, reverse and true or false
  for _, a in ipairs(self._anims) do a._playing = true; animRun(a, "OnPlay") end
  animRun(self, "OnPlay")
end
function AnimGroup:Restart(reverse, offset) self:Stop(); self:Play(reverse, offset) end
function AnimGroup:Stop()
  if not (self._playing or self._paused) then return end
  self._playing, self._paused = false, false
  for _, a in ipairs(self._anims) do if a._playing then a._playing = false; animRun(a, "OnStop", false) end end
  animRun(self, "OnStop", false)
end
function AnimGroup:Pause() if self._playing then self._playing, self._paused = false, true; animRun(self, "OnPause") end end
function AnimGroup:Finish()
  if not (self._playing or self._paused) then return end
  self._playing, self._paused, self._done = false, false, true
  for _, a in ipairs(self._anims) do
    a._playing = false
    if a._type == "Alpha" and self._finalAlpha and a._toAlpha then local t = a:GetTarget(); if t and t.SetAlpha then t:SetAlpha(a._toAlpha) end end
    animRun(a, "OnFinished", false)
  end
  animRun(self, "OnFinished", false)
end
function AnimGroup:IsPlaying() return self._playing == true end
function AnimGroup:IsPaused() return self._paused == true end
function AnimGroup:IsDone() return self._done == true end
function AnimGroup:IsReverse() return self._reverse == true end
function AnimGroup:SetLooping(l) self._looping = l end
function AnimGroup:GetLooping() return self._looping or "NONE" end
function AnimGroup:SetToFinalAlpha(v) self._finalAlpha = v and true or false end
function AnimGroup:IsSetToFinalAlpha() return self._finalAlpha == true end
function AnimGroup:GetDuration()
  local d = 0
  for _, a in ipairs(self._anims) do d = math.max(d, (a._startDelay or 0) + (a._duration or 0) + (a._endDelay or 0)) end
  return d
end
function Anim:GetParent() return self._group end
function Anim:GetRegionParent() return self._group._parent end
function Anim:SetTarget(t) self._target = t end
function Anim:GetTarget() return self._target or self._group._parent end
function Anim:SetChildKey(k) self._target = self._group._parent[k] end
function Anim:SetTargetKey(k) self._target = self._group._parent[k] end
function Anim:SetTargetName(n) self._target = _G[n] end
function Anim:SetTargetParent() self._target = self._group._parent end
function Anim:IsPlaying() return self._playing == true end
function Anim:SetDuration(d) self._duration = d end
function Anim:GetDuration() return self._duration or 0 end
function Anim:SetStartDelay(d) self._startDelay = d end
function Anim:GetStartDelay() return self._startDelay or 0 end
function Anim:SetEndDelay(d) self._endDelay = d end
function Anim:GetEndDelay() return self._endDelay or 0 end
function Anim:SetOrder(o) self._order = o end
function Anim:GetOrder() return self._order or 1 end
-- a Path animation's control points (SimpleAnimPathAPI, SimpleControlPointAPI): only on a "Path" animation
local ControlPoint = { __name = "ControlPoint" }; ControlPoint.__index = ControlPoint
function ControlPoint:SetOffset(x, y) self._x, self._y = x, y end
function ControlPoint:GetOffset() return self._x or 0, self._y or 0 end
function ControlPoint:SetOrder(o) self._order = o end
function ControlPoint:GetOrder() return self._order or 0 end
function ControlPoint:SetParent(a, order) self._anim = a; if order then self._order = order end end
function ControlPoint:GetParent() return self._anim end
function ControlPoint:GetObjectType() return "ControlPoint" end
function ControlPoint:IsObjectType(t) return t == "ControlPoint" end
function ControlPoint:GetName() return self._name end
local function pathOnly(a, what) if a._type ~= "Path" then error("attempt to call method '" .. what .. "' (a nil value)", 3) end end
function Anim:CreateControlPoint(name, template, order)
  pathOnly(self, "CreateControlPoint")
  self._cps = self._cps or {}
  local cp = setmetatable({ _anim = self, _name = name, _order = order or (#self._cps + 1) }, ControlPoint)
  table.insert(self._cps, cp)
  return cp
end
function Anim:GetControlPoints() pathOnly(self, "GetControlPoints"); return unpack(self._cps or {}) end
function Anim:GetMaxControlPointOrder()
  pathOnly(self, "GetMaxControlPointOrder")
  local m = 0
  for _, cp in ipairs(self._cps or {}) do m = math.max(m, cp._order or 0) end
  return m
end
function Anim:SetCurveType(c) pathOnly(self, "SetCurveType"); self._curve = c end
function Anim:GetCurveType() pathOnly(self, "GetCurveType"); return self._curve or "NONE" end
function Anim:SetSmoothing(s) self._smoothing = s end
function Anim:GetSmoothing() return self._smoothing or "NONE" end
function Anim:SetFromAlpha(a) self._fromAlpha = a end
function Anim:GetFromAlpha() return self._fromAlpha or 0 end
function Anim:SetToAlpha(a) self._toAlpha = a end
function Anim:GetToAlpha() return self._toAlpha or 0 end
function M.FinishAnimations()
  for _, g in ipairs(M.animGroups or {}) do
    if g._playing and g._looping ~= "REPEAT" and g._looping ~= "BOUNCE" then g:Finish() end
  end
end

-- The rest of each widget's methods, from WoW Forever's own API documentation (fullenv/apidoc.lua, the client's
-- Blizzard_APIDocumentationGenerated): a method the game has and this mock does not write out returns values of the
-- types the game returns (0, "", false, nil where it may be nil); a Set... keeps its values for its Get.../Is..., an
-- Enable... for its Is...Enabled. A method the game does not have stays nil (calling it errors, as in the game). The
-- documented events, the C_ namespaces and global functions, Enum and Constants are filled the same way (below).
local DOC = dofile(TOOLS_DIR .. "/../fullenv/doctypes.lua")(TOOLS_DIR .. "/../fullenv")
M.DOC = DOC
M.docCalls = {}
local function docMethod(name, rets)
  local setKey = name:match("^Set(.+)$")
  local enableKey = name:match("^Enable(.+)$")
  local getKey = name:match("^Get(.+)$") or name:match("^Is(.+)$") or name:match("^Can(.+)$") or name:match("^Has(.+)$")
  return function(self, ...)
    M.docCalls[name] = (M.docCalls[name] or 0) + 1
    if setKey then
      rawset(self, "_doc", rawget(self, "_doc") or {})
      self._doc[setKey] = { n = select("#", ...), ... }
    elseif enableKey then
      rawset(self, "_doc", rawget(self, "_doc") or {})
      self._doc[enableKey .. "Enabled"] = { n = 1, (...) ~= false }
    end
    local kept = getKey and rawget(self, "_doc") and self._doc[getKey]
    if kept then return unpack(kept, 1, kept.n) end
    return DOC.Returns(rets)
  end
end
local function docFill(target, apis)
  for _, api in ipairs(apis) do
    local list = DOC.scriptObjects[api]
    assert(list, "no such API in the documentation: " .. api)
    for fname, rets in pairs(list) do
      if target[fname] == nil then rawset(target, fname, docMethod(fname, rets)) end
    end
  end
end
M.DocFill = docFill
-- what a widget is, as the game names it: its type (an intrinsic type, DropdownButton, as the type it is made of), and
-- each type it is made of (a Button is a Frame, a Region, an Object...)
local INTRINSIC_BASE = { DropdownButton = "Button" }
local function widgetClass(self)
  local kind = rawget(self, "_kind")
  if kind == "Texture" and rawget(self, "_mask") then return classes.Texture, "MaskTexture" end
  if kind == "Texture" and rawget(self, "_line") then return classes.Line, "Line" end
  local c = classes[kind] or Frame
  return c, INTRINSIC_BASE[c.__name] or c.__name
end
function Region:GetObjectType() local _, name = widgetClass(self) return name end
function Region:IsObjectType(t)
  if type(t) ~= "string" then return false end
  t = t:lower()
  local c, name = widgetClass(self)
  if t == name:lower() or t == "object" or t == "framescriptobject" or t == "scriptobject" then return true end
  if t == "scriptregion" or t == "region" then return true end
  while c and c ~= Base do
    if c.__name:lower() == t and c.__name ~= "Region" then return true end
    local mt = getmetatable(c)
    c = mt and mt.__index
  end
  return false
end
local COMMON = { "SimpleFrameScriptObjectAPI", "SimpleObjectAPI", "SimpleAnimatableObjectAPI", "SimpleScriptRegionAPI",
  "SimpleScriptRegionResizingAPI" }
docFill(Region, COMMON)
docFill(Texture, { "SimpleRegionAPI", "SimpleTextureBaseAPI", "SimpleTextureAPI", "SimpleMaskTextureAPI" })
docFill(classes.Line, { "SimpleLineAPI" })
docFill(FontString, { "SimpleRegionAPI", "SimpleFontStringAPI" })
docFill(Frame, { "SimpleFrameAPI" })
docFill(Button, { "SimpleButtonAPI" })
docFill(CheckButton, { "SimpleCheckboxAPI" })
-- Frame:HasScript(name): whether the widget's type has that script (OnClick a Button's, OnTextChanged an EditBox's...),
-- as the game says it, whether one is set or not
local SCRIPTS_OF = {
  Frame = { "OnLoad", "OnShow", "OnHide", "OnEvent", "OnUpdate", "OnSizeChanged", "OnEnter", "OnLeave", "OnMouseDown",
    "OnMouseUp", "OnMouseWheel", "OnDragStart", "OnDragStop", "OnReceiveDrag", "OnAttributeChanged", "OnKeyDown", "OnKeyUp",
    "OnChar", "OnHyperlinkClick", "OnHyperlinkEnter", "OnHyperlinkLeave", "OnEnable", "OnDisable", "OnGamePadButtonDown",
    "OnGamePadButtonUp", "OnGamePadStick" },
  Button = { "OnClick", "PreClick", "PostClick", "OnDoubleClick" },
  EditBox = { "OnTextChanged", "OnTextSet", "OnEnterPressed", "OnEscapePressed", "OnSpacePressed", "OnTabPressed",
    "OnEditFocusGained", "OnEditFocusLost", "OnCursorChanged", "OnInputLanguageChanged", "OnArrowPressed", "OnCharComposition" },
  Slider = { "OnValueChanged", "OnMinMaxChanged" },
  StatusBar = { "OnValueChanged", "OnMinMaxChanged" },
  ScrollFrame = { "OnScrollRangeChanged", "OnVerticalScroll", "OnHorizontalScroll" },
  ScrollingMessageFrame = { "OnMessageScrollChanged" },
  GameTooltip = { "OnTooltipSetDefaultAnchor", "OnTooltipCleared", "OnTooltipAddMoney", "OnTooltipSetFramesDirty" },
  Cooldown = { "OnCooldownDone" },
  ColorSelect = { "OnColorSelect" },
  Model = { "OnModelLoaded", "OnAnimFinished", "OnAnimStarted" },
}
for kind, names in pairs(SCRIPTS_OF) do
  local set = {}
  for _, n in ipairs(names) do set[n] = true end
  SCRIPTS_OF[kind] = set
end
function Frame:HasScript(name)
  if type(name) ~= "string" then return false end
  local c = widgetClass(self)
  while c and c ~= Base do
    local set = SCRIPTS_OF[c.__name]
    if set and set[name] then return true end
    local mt = getmetatable(c)
    c = mt and mt.__index
  end
  return false
end
-- Frame:IsMouseEnabled(): as the game: a Button takes the mouse from the start; a frame once a mouse script is set
-- (OnEnter, OnLeave, OnMouseDown, OnMouseUp: the game turns its mouse on then); EnableMouse says so otherwise
local MOUSE_SCRIPTS = { "OnEnter", "OnLeave", "OnMouseDown", "OnMouseUp", "OnClick" }
function Frame:IsMouseEnabled()
  local m = rawget(self, "_mouse")
  if m ~= nil then return m and true or false end
  if self:IsObjectType("Button") then return true end
  local sc = rawget(self, "_scripts")
  if sc then for _, n in ipairs(MOUSE_SCRIPTS) do if sc[n] then return true end end end
  return false
end
docFill(StatusBar, { "SimpleStatusBarAPI" })
docFill(Slider, { "SimpleSliderAPI" })
docFill(EditBox, { "SimpleEditBoxAPI" })
docFill(ScrollFrame, { "SimpleScrollFrameAPI" })
docFill(ColorSelect, { "SimpleColorSelectAPI" })
docFill(Tooltip, { "FrameAPITooltip" })
docFill(Cooldown, { "FrameAPICooldown" })
docFill(Model, { "SimpleModelAPI" })
docFill(PlayerModel, { "FrameAPICharacterModelBase" })
docFill(DressUpModel, { "FrameAPIDressUpModel" })
docFill(TabardModel, { "FrameAPITabardModelBase", "FrameAPITabardModel" })
docFill(CinematicModel, { "FrameAPICinematicModel" })
docFill(ModelScene, { "FrameAPIModelSceneFrame" })
docFill(MessageFrame, { "SimpleMessageFrameAPI" })
docFill(SimpleHTML, { "SimpleHTMLAPI" })
docFill(MovieFrame, { "SimpleMovieAPI" })
docFill(Browser, { "SimpleBrowserAPI" })
docFill(OffScreenFrame, { "SimpleOffScreenFrameAPI" })
docFill(MadeFont, { "SimpleFrameScriptObjectAPI", "SimpleFontAPI" })
docFill(AnimGroup, { "SimpleFrameScriptObjectAPI", "SimpleObjectAPI", "SimpleAnimGroupAPI" })
docFill(Anim, { "SimpleFrameScriptObjectAPI", "SimpleObjectAPI", "SimpleAnimAPI", "SimpleAnimAlphaAPI", "SimpleAnimScaleAPI",
  "SimpleAnimTranslationAPI", "SimpleAnimRotationAPI", "SimpleAnimPathAPI", "SimpleAnimFlipBookAPI",
  "SimpleAnimTextureCoordTranslationAPI", "SimpleAnimVertexColorAPI" })
for e in pairs(DOC.events) do KNOWN_EVENTS[e] = true end

-- the game's BackdropTemplateMixin (a frame of the BackdropTemplate takes a backdrop: its info, colours)
BackdropTemplateMixin = {}
function BackdropTemplateMixin:SetBackdrop(info) self._backdrop = info; self._bdColor = nil; self._bdBorder = nil end
function BackdropTemplateMixin:GetBackdrop() return self._backdrop end
function BackdropTemplateMixin:ClearBackdrop() self._backdrop = nil; self._bdColor = nil; self._bdBorder = nil end
function BackdropTemplateMixin:ApplyBackdrop() end
function BackdropTemplateMixin:OnBackdropLoaded() if self.backdropInfo then self:SetBackdrop(self.backdropInfo) end end
function BackdropTemplateMixin:OnBackdropSizeChanged() end
-- (a colour set before a backdrop: ignored, as the game's mixin does it: "the old API just failed silently")
function BackdropTemplateMixin:SetBackdropColor(...) if self._backdrop then self._bdColor = { ... } end end
function BackdropTemplateMixin:GetBackdropColor() if self._backdrop and self._bdColor then return unpack(self._bdColor) end end
function BackdropTemplateMixin:SetBackdropBorderColor(...) if self._backdrop then self._bdBorder = { ... } end end
function BackdropTemplateMixin:GetBackdropBorderColor() if self._backdrop and self._bdBorder then return unpack(self._bdBorder) end end
function BackdropTemplateMixin:HasBackdropInfo(info) return self._backdrop == info end
function M.Backdrop(f) for k, v in pairs(BackdropTemplateMixin) do f[k] = v end; return f end
function CreateFrame(kind, name, parent, template)
  local c = classes[kind]
  if not c and type(kind) == "string" then -- (the game's frame types: any case, "FRAME" as "Frame")
    for k, v in pairs(classes) do if type(k) == "string" and k:lower() == kind:lower() then c, kind = v, k break end end
  end
  if not c and type(kind) == "string" and M.intrinsics and M.intrinsics[kind] and classes[M.intrinsics[kind]] then
    -- (one of the client's own frame types, ItemButton: the built-in type it is made of, made from it as from a template)
    template = template and (kind .. ", " .. template) or kind
    kind = M.intrinsics[kind]
    c = classes[kind]
  end
  if not c then error("unknown frame type " .. tostring(kind)) end
  -- its templates ("A, B"): each one this mock writes out (its own, an addon's XML), then what the game's give it that
  -- it still lacks (M.ApplyGameTemplates: their keyed children and their mixins); a template the game lacks too is an error
  local parts, backdrop, xml = {}, false, false
  for t in (template or ""):gmatch("[^,%s]+") do
    if t == "BackdropTemplate" then backdrop = true
    elseif not M.TEMPLATES[t] and not (M.gameTemplates and M.gameTemplates[t]) then error("unknown template: " .. t) end
    parts[#parts + 1] = t
  end
  local f = setmetatable({ _parent = parent, _kind = kind, _name = name }, instMT(c))
  -- (the load it belongs to: a frame of an addon's load before a /reload is gone, M.Stale: no events, no updates;
  -- the game's own frames, and a test's made before any load, are of none)
  f._gen = (M.gameBuild or 0) > 0 and 0 or (M.addonLoads or 0)
  if parent then f._level = (parent._level or 1) + 1 end
  if template then
    f._template = template
    for _, t in ipairs(parts) do
      if M.TEMPLATES[t] then M.TEMPLATES[t](f) end
      if M.xmlTemplates and M.xmlTemplates[t] then xml = true end
    end
  end
  if backdrop then M.Backdrop(f) end
  if template and M.ApplyGameTemplates then M.ApplyGameTemplates(f, parts) end
  if xml then M.xmlOnLoad(f) end
  if parent then f._level = (parent._level or 1) + 1 end
  -- secure templates make the frame protected, and its parents with it (as the game)
  if template and template:find("^Secure") then
    f._secure = true
    local p = parent
    while p do p._protected = true; p = p._parent end
  end
  table.insert(M.frames, f)
  -- (its name, a global: as the game, never over a global something else already holds, an addon's table or one of the
  -- game's strings; a frame of that name before it gives way)
  if name then
    local old = rawget(_G, name)
    if old == nil or (type(old) == "table" and old._kind ~= nil) then _G[name] = f end
  end
  return f
end

-- Blizzard templates used by the Classic theme (structure only)
M.TEMPLATES = {}

-- The game's aura containers (Blizzard_AuraContainer): an addon gives each aura slot a filter
-- and spell IDs; the game itself shows the matching aura in the slot's button, in and out of
-- combat. Spell IDs match only buffs on assistable units and debuffs on enemies. Setting them
-- up while auras are secret is counted in M.secureCallsWhileSecret (it must not happen).
C_Secrets = { ShouldAurasBeSecret = function() return S.inCombat == true or S.secretAuras == true end }
-- (the game's secret restrictions: none unless a test sets S.secretRestrictions; two unit tokens may be compared then, as
-- the client answers outside them; the other C_Secrets functions are filled from its documentation)
function C_Secrets.HasSecretRestrictions() return S.secretRestrictions == true end
function C_Secrets.CanCompareUnitTokens() return S.secretRestrictions ~= true end
function C_Secrets.ShouldUnitComparisonBeSecret() return S.secretRestrictions == true end
M.containers = {}
local function SecureCall(c, what)
  if C_Secrets.ShouldAurasBeSecret() then M.secureCallsWhileSecret = (M.secureCallsWhileSecret or 0) + 1; M.lastSecureCall = what end
end
M.TEMPLATES.CustomAuraContainerTemplate = function(c)
  assert(c._kind == "AuraContainer", "CustomAuraContainerTemplate needs an AuraContainer")
  c._slots = {}
  c._unit = "none"
  table.insert(M.containers, c)
  function c:SetUnit(u) assert(type(u) == "string"); self._unit = u end
  function c:SetEditModePreviewEnabled(v) self._editPreview = v end
  function c:UpdateAllAuras() self._updates = (self._updates or 0) + 1 end
  function c:AddAuraSlot(key, filter, options)
    SecureCall(self, "AddAuraSlot")
    assert(not self._slots[key], "aura slot already exists")
    local b = CreateFrame("Button", nil, self)
    b._auraButton = true
    function b:SetIcon(t) assert(t._parent == self or (t._parent and t._parent._parent == self), "icon not a child"); self._icon = t end
    function b:SetDurationCooldown(cd) assert(cd._parent == self, "cooldown not a child"); self._cd = cd end
    function b:SetApplicationCount(fs) self._count = fs end
    function b:SetHideTooltipInCombat() end
    -- (the rest of the game's CustomAuraButtonInboundMixin: each Set/Add keeps its element, Get gives it back, Clear and
    -- Remove drop it, as Blizzard_CustomAuraButton.lua)
    local parts = { "ApplicationBar", "ApplicationCount", "DispelTypeText", "DurationCooldown", "DurationText",
                    "DurationBar", "Icon", "SpellName", "CasterName" }
    for _, part in ipairs(parts) do
      local key = "_el" .. part
      if not rawget(b, "Set" .. part) then b["Set" .. part] = function(self, el, opts) self[key] = el end end
      b["Get" .. part] = b["Get" .. part] or function(self) return self[key] end
      b["Clear" .. part] = function(self) self[key] = nil end
    end
    -- (the mock's own update reads _icon, _cd and _count: clearing them drops those too)
    function b:GetIcon() return self._icon end
    function b:ClearIcon() self._icon = nil end
    function b:GetDurationCooldown() return self._cd end
    function b:ClearDurationCooldown() self._cd = nil end
    function b:GetApplicationCount() return self._count end
    function b:ClearApplicationCount() self._count = nil end
    local lists = { DispelTypeTexture = "DispelTypeTextures", PandemicRegion = "PandemicRegions",
                    PandemicEnterAnimation = "PandemicEnterAnimations", PandemicActiveAnimation = "PandemicActiveAnimations",
                    PandemicLeaveAnimation = "PandemicLeaveAnimations", AuraAssignedAnimation = "AuraAssignedAnimations",
                    AuraShownAnimation = "AuraShownAnimations" }
    for one, many in pairs(lists) do
      local key = "_els" .. one
      b["Add" .. one] = function(self, el)
        self[key] = self[key] or {}
        for _, e in ipairs(self[key]) do assert(e ~= el, "display element already added") end
        table.insert(self[key], el)
      end
      b["Remove" .. one] = function(self, el)
        for i, e in ipairs(self[key] or {}) do if e == el then table.remove(self[key], i) return end end
      end
      b["Clear" .. many] = function(self) self[key] = nil end
    end
    function b:GetDispelTypeTextureCount() return #(self._elsDispelTypeTexture or {}) end
    function b:GetDispelTypeTexture(i) return (self._elsDispelTypeTexture or {})[i] end
    b:Hide()
    -- (its candidate filters as given: spell IDs, dispel types...)
    local slot = { key = key, filter = filter, ids = (options.candidateFilters or {}).includeSpellIDs,
                   filters = options.candidateFilters, enabled = true, button = b }
    self._slots[key] = slot
    if options.initializeFrame then options.initializeFrame(b) end
    b._restricted = true
    return b
  end
  function c:SetAuraSlotCandidateFilters(key, filters)
    SecureCall(self, "SetAuraSlotCandidateFilters")
    self._slots[key].ids = filters.includeSpellIDs
    self._slots[key].filters = filters
  end
  function c:SetAuraSlotEnabled(key, on)
    SecureCall(self, "SetAuraSlotEnabled")
    self._slots[key].enabled = on
  end
end
-- what the game shows in each aura slot (run every frame)
function M.UpdateContainers()
  M.gameCall = true
  for _, c in ipairs(M.containers) do
    for _, slot in pairs(c._slots) do
      local b, found = slot.button
      if c:IsVisible() and slot.enabled and slot.ids then
        local unit = c._unit
        local harmful = slot.filter:find("HARMFUL") ~= nil
        local hostile = unit == "target" and S.target and S.target.hostile
        local exists = unit == "player" or (unit == "target" and S.target ~= nil)
        local permitted = exists and ((harmful and hostile) or (not harmful and not hostile))
        if permitted then
          for _, a in ipairs((S.auras or {})[unit] or {}) do
            if (a.harmful == true) == harmful and a.spellId and slot.ids[a.spellId]
              and not (slot.filter:find("PLAYER") and (a.source or "player") ~= "player") then found = a break end
          end
        end
      end
      if found then
        b:Show()
        if b._icon then b._icon:SetTexture(found.icon) end
        if b._cd then
          if found.duration and found.duration > 0 then b._cd:SetCooldown(found.expirationTime - found.duration, found.duration) else b._cd:Clear() end
        end
        if b._count then b._count:SetText((found.applications or 0) > 1 and found.applications or "") end
      else
        b:Hide()
      end
    end
  end
  M.gameCall = false
end
local function tex(f, layer) return f:CreateTexture(nil, layer or "BACKGROUND") end
M.TEMPLATES.PortraitFrameTemplate = function(f)
  f.Bg = tex(f)
  f.NineSlice = CreateFrame("Frame", nil, f); f.NineSlice:SetAllPoints()
  f.PortraitContainer = CreateFrame("Frame", nil, f); f.PortraitContainer:SetSize(1, 1); f.PortraitContainer:SetPoint("TOPLEFT")
  f.PortraitContainer.portrait = f.PortraitContainer:CreateTexture(nil, "OVERLAY")
  f.PortraitContainer.portrait:SetSize(62, 62); f.PortraitContainer.portrait:SetPoint("TOPLEFT", -5, 7)
  f.TitleContainer = CreateFrame("Frame", nil, f); f.TitleContainer:SetHeight(20)
  f.TitleContainer:SetPoint("TOPLEFT", 58, -1); f.TitleContainer:SetPoint("TOPRIGHT", -24, -1)
  f.TitleContainer.TitleText = f.TitleContainer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  f.TitleContainer.TitleText:SetPoint("TOP", 0, -5); f.TitleContainer.TitleText:SetPoint("LEFT"); f.TitleContainer.TitleText:SetPoint("RIGHT")
  f.CloseButton = CreateFrame("Button", nil, f, "UIPanelCloseButton"); f.CloseButton:SetPoint("TOPRIGHT", 1, 0)
  -- (PortraitFrame.lua: TitledPanelMixin, its title in its TitleContainer's TitleText)
  f.GetTitleText = function(self) return self.TitleContainer.TitleText end
  f.SetTitle = function(self, t) self:GetTitleText():SetText(t) end
end
M.TEMPLATES.DefaultPanelTemplate = function(f)
  f.Bg = tex(f)
  f.NineSlice = CreateFrame("Frame", nil, f); f.NineSlice:SetAllPoints()
  f.TitleContainer = CreateFrame("Frame", nil, f); f.TitleContainer:SetHeight(20)
  f.TitleContainer:SetPoint("TOPLEFT", 30, -1); f.TitleContainer:SetPoint("TOPRIGHT", -24, -1)
  f.TitleContainer.TitleText = f.TitleContainer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  f.TitleContainer.TitleText:SetPoint("TOP", 0, -5); f.TitleContainer.TitleText:SetPoint("LEFT"); f.TitleContainer.TitleText:SetPoint("RIGHT")
  f.SetTitle = function(self, t) self.TitleContainer.TitleText:SetText(t) end
end
-- (SecureScrollTemplates.xml: its scroll bar $parentScrollBar, with $parentScrollUpButton and $parentScrollDownButton)
M.TEMPLATES.UIPanelScrollFrameTemplate = function(f)
  local name = f:GetName()
  f.ScrollBar = CreateFrame("Slider", name and (name .. "ScrollBar"), f)
  local barName = f.ScrollBar:GetName()
  f.ScrollBar.ScrollUpButton = CreateFrame("Button", barName and (barName .. "ScrollUpButton"), f.ScrollBar)
  f.ScrollBar.ScrollDownButton = CreateFrame("Button", barName and (barName .. "ScrollDownButton"), f.ScrollBar)
  f.ScrollBar:SetPoint("TOPLEFT", f, "TOPRIGHT", 6, -16); f.ScrollBar:SetPoint("BOTTOMLEFT", f, "BOTTOMRIGHT", 6, 16)
  f.ScrollBar:SetWidth(16); f.ScrollBar:SetMinMaxValues(0, 0)
end
-- the game's faux scroll frames (Blizzard_SharedXML/SecureScrollTemplates.lua, as it writes them): the offset a
-- list reads (0 before any scroll), its scroll bar shown only when the items outnumber the rows
function FauxScrollFrame_GetChildFrames(frame)
	local frameName = frame:GetName();
	if frameName then
		return _G[ frameName.."ScrollBar" ], _G[ frameName.."ScrollChildFrame" ], _G[ frameName.."ScrollBarScrollUpButton" ], _G[ frameName.."ScrollBarScrollDownButton" ];
	else
		return frame.ScrollBar, frame.ScrollChildFrame, frame.ScrollBar.ScrollUpButton, frame.ScrollBar.ScrollDownButton;
	end
end

function FauxScrollFrame_Update(frame, numItems, numToDisplay, buttonHeight, button, smallWidth, bigWidth, highlightFrame, smallHighlightWidth, bigHighlightWidth, alwaysShowScrollBar)
	local scrollBar, scrollChildFrame, scrollUpButton, scrollDownButton = FauxScrollFrame_GetChildFrames(frame);
	-- If more than one screen full of items then show the scrollbar
	local showScrollBar;
	if ( numItems > numToDisplay or alwaysShowScrollBar ) then
		frame:Show();
		showScrollBar = 1;
	else
		scrollBar:SetValue(0);
		frame:Hide();
	end
	if ( frame:IsShown() ) then
		local scrollFrameHeight = 0;
		local scrollChildHeight = 0;

		if ( numItems > 0 ) then
			scrollFrameHeight = (numItems - numToDisplay) * buttonHeight;
			scrollChildHeight = numItems * buttonHeight;
			if ( scrollFrameHeight < 0 ) then
				scrollFrameHeight = 0;
			end
			scrollChildFrame:Show();
		else
			scrollChildFrame:Hide();
		end
		local maxRange = (numItems - numToDisplay) * buttonHeight;
		if (maxRange < 0) then
			maxRange = 0;
		end
		scrollBar:SetMinMaxValues(0, maxRange);
		scrollBar:SetValueStep(buttonHeight);
		scrollBar:SetStepsPerPage(numToDisplay-1);
		scrollChildFrame:SetHeight(scrollChildHeight);

		-- Arrow button handling
		if ( scrollBar:GetValue() == 0 ) then
			scrollUpButton:Disable();
		else
			scrollUpButton:Enable();
		end
		if ((scrollBar:GetValue() - scrollFrameHeight) == 0) then
			scrollDownButton:Disable();
		else
			scrollDownButton:Enable();
		end

		-- Shrink because scrollbar is shown
		if ( highlightFrame ) then
			highlightFrame:SetWidth(smallHighlightWidth);
		end
		if ( button ) then
			for i=1, numToDisplay do
				_G[button..i]:SetWidth(smallWidth);
			end
		end
	else
		-- Widen because scrollbar is hidden
		if ( highlightFrame ) then
			highlightFrame:SetWidth(bigHighlightWidth);
		end
		if ( button ) then
			for i=1, numToDisplay do
				_G[button..i]:SetWidth(bigWidth);
			end
		end
	end
	return showScrollBar;
end

function FauxScrollFrame_OnVerticalScroll(self, value, itemHeight, updateFunction)
	local scrollbar = FauxScrollFrame_GetChildFrames(self);
	scrollbar:SetValue(value);
	self.offset = math.floor((value / itemHeight) + 0.5);
	if ( updateFunction ) then
		updateFunction(self);
	end
end

function FauxScrollFrame_GetOffset(frame)
	return frame.offset or 0;
end

function FauxScrollFrame_SetOffset(frame, offset)
	frame.offset = offset;
end

M.TEMPLATES.UIPanelCloseButton = function(b)
  b:SetSize(24, 24)
  b:SetScript("OnClick", function(self) self:GetParent():Hide() end)
end
M.TEMPLATES.TooltipBackdropTemplate = function(f) end -- (a tooltip's border and back)
-- the game's nine-slice borders (NineSliceUtil lays a layout's pieces) and its dialog title plate
local NINE = { "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner", "TopEdge", "BottomEdge", "LeftEdge", "RightEdge" }
NineSliceUtil = { ApplyLayoutByName = function(f, layout)
  f.layoutType = layout
  for _, key in ipairs(NINE) do f[key] = f[key] or tex(f, "BORDER") end
end }
M.TEMPLATES.NineSlicePanelTemplate = function(f) if f.layoutType then NineSliceUtil.ApplyLayoutByName(f, f.layoutType) end end
M.TEMPLATES.DialogHeaderTemplate = function(f)
  f:SetSize(200, 39)
  f.LeftBG, f.RightBG, f.CenterBG = tex(f), tex(f), tex(f)
  f.Text = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  f.Setup = function(self, text) self.Text:SetText(text) end
end
M.TEMPLATES.InsetFrameTemplate = function(f)
  f.Bg = tex(f, "BACKGROUND"); f.NineSlice = CreateFrame("Frame", nil, f); f.NineSlice:SetAllPoints()
end
M.TEMPLATES.UIPanelButtonTemplate = function(b)
  b.Left, b.Middle, b.Right = tex(b), tex(b), tex(b)
  b:SetNormalFontObject("GameFontNormal")
end
M.TEMPLATES.UICheckButtonTemplate = function(b)
  b:SetSize(32, 32)
  b.Text = b:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall"); b.Text:SetPoint("LEFT", b, "RIGHT", -2, 0)
  b.text = b.Text
end
M.TEMPLATES.UISliderTemplate = function(s)
  s:SetHitRectInsets(0, 0, -10, -10) -- as in Blizzard's XML
  s.NineSlice = CreateFrame("Frame", nil, s); s.NineSlice:SetAllPoints()
  s:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal"); s:GetThumbTexture():SetSize(32, 32)
end
M.TEMPLATES.UISliderTemplateWithLabels = function(s)
  M.TEMPLATES.UISliderTemplate(s)
  s.Text = s:CreateFontString(nil, "ARTWORK", "GameFontHighlight"); s.Text:SetPoint("BOTTOM", s, "TOP")
  s.Low = s:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall"); s.Low:SetText("LOW")
  s.High = s:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall"); s.High:SetText("HIGH")
end
M.TEMPLATES.SearchBoxTemplate = function(e) -- (the game's search box: its magnifier, grey "Search", clear cross)
  e.Left, e.Middle, e.Right = tex(e), tex(e), tex(e)
  e.searchIcon = tex(e)
  -- (its clear cross: SearchBoxTemplateClearButton_OnClick -> SearchBoxTemplate_ClearText: SetText(""), which
  -- fires OnTextChanged with userInput false, then ClearFocus)
  e.clearButton = CreateFrame("Button", nil, e)
  e.clearButton:SetScript("OnClick", function(self)
    local box = self:GetParent()
    box:SetText("")
    local on = box:GetScript("OnTextChanged")
    if on then on(box, false) end
    box:ClearFocus()
  end)
end
M.TEMPLATES.InputBoxTemplate = function(e)
  e.Left, e.Middle, e.Right = tex(e), tex(e), tex(e)
end
M.TEMPLATES.InputBoxInstructionsTemplate = function(e) -- (the game's input box with its grey hint while empty)
  e.Left, e.Middle, e.Right = tex(e), tex(e), tex(e)
  e.Instructions = e:CreateFontString(nil, "ARTWORK", "GameFontDisable")
end
M.TEMPLATES.CooldownFrameTemplate = function(c) c:SetAllPoints(c._parent) end
-- the game's secure action button: a click casts what its attributes say (M.casts)
M.TEMPLATES.SecureHandlerStateTemplate = function(f) f._protected = true end -- (its _onstate-<name> snippets: test61)
M.TEMPLATES.SecureActionButtonTemplate = function(b)
  b._secure = true
  b:SetScript("OnClick", function(self, button)
    if InCombatLockdown() and not self._placedForCombat then end
    -- (SecureButton_GetModifiedAttribute: the attribute of the modifiers held and the mouse button's number, then "*"
    -- for either, then the plain one: "type1" is not an Alt + click's, "alt-type1" is)
    local n = ({ LeftButton = "1", RightButton = "2", MiddleButton = "3", Button4 = "4", Button5 = "5" })[button or "LeftButton"] or "1"
    local prefix = (IsAltKeyDown and IsAltKeyDown() and "alt-" or "") .. (IsControlKeyDown and IsControlKeyDown() and "ctrl-" or "")
      .. (IsShiftKeyDown and IsShiftKeyDown() and "shift-" or "")
    local function Attr(key)
      for _, k in ipairs({ prefix .. key .. n, "*" .. key .. n, prefix .. key .. "*", "*" .. key .. "*", key }) do
        local v = self:GetAttribute(k)
        if v ~= nil then return v end
      end
    end
    local kind = Attr("type")
    M.casts = M.casts or {}
    if kind == "spell" then table.insert(M.casts, Attr("spell")) end
    if kind == "macro" then
      local text = Attr("macrotext")
      if M.inMacro then -- (a macro of the player's /clicking this button: the game forbids a macro run within one)
        M.Forbid("RunMacroText() from " .. tostring(self._name or "a button") .. " (a macro run within a macro: a /click on it)")
        return
      end
      table.insert(M.casts, "macro:" .. tostring(text))
      M.RunMacroLines(text)
    end
    if kind == "item" then -- (SECURE_ACTIONS.item: worn if it is to be and is not yet, else used)
      local item = Attr("item")
      if C_Item.IsEquippableItem(item) and not C_Item.IsEquippedItem(item) then
        table.insert(M.casts, "equip:" .. tostring(item))
        local id = tonumber(tostring(item):match("(%d+)"))
        local slot = id and (S.equipSlots or {})[id]
        if slot then S.inventory = S.inventory or {}; S.inventory[slot] = id end
      else
        table.insert(M.casts, "use:" .. tostring(item))
        local id = tonumber(tostring(item):match("(%d+)"))
        if id and (S.targetingItems or {})[id] then M.itemTargeting = true end
      end
    end
    if kind == "click" then -- (its clickbutton clicked, the same mouse button)
      local target = Attr("clickbutton")
      if type(target) == "table" and target.Click then target:Click(button) end
    end
    -- (then, a spell waiting for an item to be picked: the one at target-slot, or target-bag + target-slot)
    if SpellCanTargetItem() then
      local bag, slot = Attr("target-bag"), Attr("target-slot")
      if slot then
        table.insert(M.casts, bag and ("bag " .. bag .. " slot " .. slot) or ("slot " .. slot))
        M.itemTargeting = nil
      end
    end
  end)
end
-- a spell waiting for an item to be picked (a weapon oil used: S.targetingItems[id]), till one is
function SpellCanTargetItem() return M.itemTargeting == true end
function SpellIsTargeting() return M.itemTargeting == true end
-- a macro's lines the mock runs: its /click ones ("/click [nomod] Name Button"), the rest only recorded
function M.RunMacroLines(text)
  local was = M.inMacro
  M.inMacro = true
  local ok, err = pcall(function()
    for line in tostring(text or ""):gmatch("[^\n]+") do
      local cond, rest = line:match("^/click%s+%[([^%]]*)%]%s*(.*)$")
      if not cond then rest = line:match("^/click%s+(.*)$") end
      if rest then
        local mod = (IsShiftKeyDown and IsShiftKeyDown()) or (IsControlKeyDown and IsControlKeyDown()) or (IsAltKeyDown and IsAltKeyDown())
        local skip = (cond == "nomod" and mod) or (cond == "mod" and not mod)
        local name, btn = rest:match("^(%S+)%s*(%S*)")
        local b = not skip and name and _G[name]
        if type(b) == "table" and b.Click then b:Click(btn ~= "" and btn or "LeftButton") end
      end
    end
  end)
  M.inMacro = was
  if not ok then error(err, 0) end
end
-- a macro of the player's own (its /click lines), run by a key of theirs
function M.UserMacro(text) return M.Hardware(M.RunMacroLines, text) end
M.TEMPLATES.PanelTabButtonTemplate = function(t)
  t:SetSize(10, 32)
  for _, k in ipairs({ "Left", "Middle", "Right", "LeftActive", "MiddleActive", "RightActive" }) do t[k] = tex(t); t[k]:SetWidth(k:find("Middle") and 1 or 20) end
  t.Text = t:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); t.Text:SetPoint("CENTER")
  t._textFS = t.Text
  local parent = t:GetParent(); parent.Tabs = parent.Tabs or {}; table.insert(parent.Tabs, t)
  t:SetScript("OnShow", function(self) PanelTemplates_TabResize(self, 0) end)
end
M.TEMPLATES.PanelTopTabButtonTemplate = function(t)
  t:SetSize(10, 32)
  for _, k in ipairs({ "Left", "Middle", "Right", "LeftActive", "MiddleActive", "RightActive" }) do t[k] = tex(t); t[k]:SetWidth(k:find("Middle") and 1 or 20) end
  t.Text = t:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); t.Text:SetPoint("CENTER")
  t._textFS = t.Text
  t.isTopTab = true
  local parent = t:GetParent(); parent.Tabs = parent.Tabs or {}; table.insert(parent.Tabs, t)
  t:SetScript("OnShow", function(self) PanelTemplates_TabResize(self, 0) end)
end
-- The game's other templates (WoW Forever's FrameXML, structure only: the children its code and addons reach, by key and,
-- for a named frame, by "$parent" name)
local function kid(f, suffix) local n = f:GetName(); return n and (n .. suffix) or nil end
local function namedFS(f, suffix, layer, font)
  local n = kid(f, suffix)
  local fs = f:CreateFontString(n, layer or "ARTWORK", font)
  if n then _G[n] = fs end
  return fs
end
local function namedTex(f, suffix, layer)
  local n = kid(f, suffix)
  local t = f:CreateTexture(n, layer or "ARTWORK")
  if n then _G[n] = t end
  return t
end
M.TEMPLATES.DialogBorderOpaqueTemplate = function(f) f:SetAllPoints(f:GetParent()); f.Bg = tex(f) end
M.TEMPLATES.FlatPanelBackgroundTemplate = function(f) f:SetAllPoints(f:GetParent()); f.Bg = tex(f) end
M.TEMPLATES.UIDropDownMenuTemplate = function(f)
  f:SetSize(40, 32)
  f.Left, f.Middle, f.Right = namedTex(f, "Left"), namedTex(f, "Middle"), namedTex(f, "Right")
  f.Text = namedFS(f, "Text", "ARTWORK", "GameFontHighlightSmall")
  f.Icon = namedTex(f, "Icon", "OVERLAY")
  f.Button = CreateFrame("Button", kid(f, "Button"), f); f.Button:SetSize(24, 24); f.Button:SetPoint("TOPRIGHT", f.Right, "TOPRIGHT", -16, -18)
end
M.TEMPLATES.OptionsSliderTemplate = function(s)
  s:SetSize(144, 17); s:SetHitRectInsets(0, 0, -10, -10)
  s.Text = namedFS(s, "Text", "ARTWORK", "GameFontHighlight"); s.Text:SetPoint("BOTTOM", s, "TOP")
  s.Low = namedFS(s, "Low", "ARTWORK", "GameFontHighlightSmall"); s.Low:SetPoint("TOPLEFT", s, "BOTTOMLEFT", -4, 3)
  s.High = namedFS(s, "High", "ARTWORK", "GameFontHighlightSmall"); s.High:SetPoint("TOPRIGHT", s, "BOTTOMRIGHT", 4, 3)
  s:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
end
M.TEMPLATES.MinimalSliderTemplate = function(s)
  s:SetHeight(20)
  s.Left, s.Middle, s.Right = tex(s, "BACKGROUND"), tex(s, "BACKGROUND"), tex(s, "BACKGROUND")
  s:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal"); s.Thumb = s:GetThumbTexture()
end
M.TEMPLATES.ChatConfigCheckButtonTemplate = function(b)
  b:SetSize(24, 24); b:SetHitRectInsets(0, -100, 0, 0)
  b.Text = namedFS(b, "Text", "ARTWORK", "GameFontHighlightSmall"); b.Text:SetPoint("LEFT", b, "RIGHT", 0, 1)
end
M.TEMPLATES.UIRadioButtonTemplate = function(b)
  b:SetSize(16, 16)
  b.text = namedFS(b, "Text", "ARTWORK", "GameFontNormalSmall"); b.text:SetPoint("LEFT", b, "RIGHT", 5, 0)
end
M.TEMPLATES.UIMenuButtonStretchTemplate = function(b)
  b:SetSize(40, 22)
  b.Text = namedFS(b, "Text", "ARTWORK", "GameFontHighlightSmall"); b.Text:SetPoint("CENTER")
  if b.SetFontString then b:SetFontString(b.Text) end
end
-- the game's dropdown looks (WowStyle1: a box with its text and an arrow; WowStyle2: its smaller version; the filter one)
local function dropdownLook(w, h) return function(b)
  b:SetSize(w, h)
  b.Background = b:CreateTexture(nil, "BACKGROUND"); b.Background:SetAllPoints(b)
  b.Arrow = b:CreateTexture(nil, "ARTWORK"); b.Arrow:SetSize(16, 16); b.Arrow:SetPoint("RIGHT", b, "RIGHT", -6, 0)
  b.Text = b:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  b.Text:SetPoint("LEFT", b, "LEFT", 9, 0); b.Text:SetPoint("RIGHT", b.Arrow, "LEFT", -4, 0); b.Text:SetJustifyH("LEFT")
end end
M.TEMPLATES.WowStyle1DropdownTemplate = dropdownLook(150, 26)
M.TEMPLATES.WowStyle2DropdownTemplate = dropdownLook(120, 22)
M.TEMPLATES.WowStyle1FilterDropdownTemplate = dropdownLook(93, 22)
M.TEMPLATES.ScrollFrameTemplate = function(f)
  f.ScrollBar = CreateFrame("Frame", kid(f, "ScrollBar"), f); f.ScrollBar:SetWidth(8)
  f.ScrollBar:SetPoint("TOPLEFT", f, "TOPRIGHT", 8, 0); f.ScrollBar:SetPoint("BOTTOMLEFT", f, "BOTTOMRIGHT", 8, 0)
  -- (ScrollFrame_OnLoad: ScrollUtil.InitScrollFrameWithScrollBar gives it its pan extent, a wheel step)
  f.panExtent = 30
  f.SetPanExtent = function(self, v) self.panExtent = v end
  f.GetPanExtent = function(self) return self.panExtent end
end
M.TEMPLATES.InputScrollFrameTemplate = function(f)
  M.TEMPLATES.ScrollFrameTemplate(f)
  f.EditBox = CreateFrame("EditBox", kid(f, "EditBox"), f); f.EditBox:SetMultiLine(true); f.EditBox:SetAutoFocus(false)
  f:SetScrollChild(f.EditBox)
  f.CharCount = f:CreateFontString(nil, "OVERLAY", "GameFontDisableLarge"); f.CharCount:SetPoint("BOTTOMRIGHT", -6, 0)
end
M.TEMPLATES.InputBoxScriptTemplate = function(e)
  e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  e:SetScript("OnEditFocusLost", function(self) self:HighlightText(0, 0) end)
end
M.TEMPLATES.AutoCompleteEditBoxTemplate = function(e) end
-- (the game's insecure action button: the same OnClick as the secure one, SecureActionButton_OnClick, but not protected)
M.TEMPLATES.InsecureActionButtonTemplate = function(b) M.TEMPLATES.SecureActionButtonTemplate(b); b._secure = nil end
-- (SecureTemplates.xml: its OnClick SecureUnitButton_OnClick, the same attributes' action as a secure action button's)
M.TEMPLATES.SecureUnitButtonTemplate = function(b) M.TEMPLATES.SecureActionButtonTemplate(b) end
M.TEMPLATES.PortraitFrameTemplateNoCloseButton = function(f)
  M.TEMPLATES.PortraitFrameTemplate(f)
  f.CloseButton:Hide(); f.CloseButton = nil
end
M.TEMPLATES.LargeSideTabButtonTemplate = function(b)
  b:SetSize(44, 44)
  b.Icon = b:CreateTexture(nil, "ARTWORK"); b.Icon:SetSize(30, 30); b.Icon:SetPoint("CENTER")
  b.SelectedTexture = b:CreateTexture(nil, "OVERLAY"); b.SelectedTexture:SetAllPoints(); b.SelectedTexture:Hide()
  function b:SetChecked(on) self._checked = on and true or false; self.SelectedTexture:SetShown(self._checked) end
  function b:GetChecked() return self._checked == true end
  function b:SetCustomOnMouseUpHandler(fn) self._onMouseUp = fn end
  function b:SetFillToInterior() end
end
M.TEMPLATES.MinimalTabTemplate = function(b)
  b:SetHeight(37)
  b.Left, b.Middle, b.Right = tex(b, "BACKGROUND"), tex(b, "BACKGROUND"), tex(b, "BACKGROUND")
  b.Text = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); b.Text:SetPoint("CENTER")
  function b:SetTabSelected(on) self.isSelected = on end
end
-- (TabSystemTemplates.xml: its buttons from a pool of its tabTemplate, TabSystemMixin, scroll_mock.lua)
M.TEMPLATES.TabSystemTemplate = function(f)
  f.tabTemplate = f.tabTemplate or "TabSystemButtonTemplate"
  Mixin(f, TabSystemMixin)
  f:OnLoad()
end
M.TEMPLATES.PanelDragBarTemplate = function(f) function f:Init(target) self.target = target end end
M.TEMPLATES.PanelResizeButtonTemplate = function(b)
  b:SetSize(16, 16)
  function b:Init(target, minW, minH, maxW, maxH) self.target, self.minWidth, self.minHeight, self.maxWidth, self.maxHeight = target, minW, minH, maxW, maxH end
  function b:SetMinWidth(w) self.minWidth = w end
  function b:SetMinHeight(h) self.minHeight = h end
  function b:SetOnResizeStoppedCallback(fn) self.stopped = fn end
  function b:SetOnResizeCallback(fn) self.resizing = fn end
end
M.TEMPLATES.LoadingSpinnerTemplate = function(f)
  f:SetSize(48, 48)
  f.Ring, f.Sparks = f:CreateTexture(nil, "BACKGROUND"), f:CreateTexture(nil, "ARTWORK")
  f.Anim = { Play = function(a) a._playing = true end, Stop = function(a) a._playing = false end, IsPlaying = function(a) return a._playing == true end }
end
M.TEMPLATES.LevelRangeFrameTemplate = function(f)
  f:SetSize(128, 24)
  f.MinLevel = CreateFrame("EditBox", nil, f, "InputBoxTemplate"); f.MinLevel:SetSize(28, 20); f.MinLevel:SetNumeric(true)
  f.MaxLevel = CreateFrame("EditBox", nil, f, "InputBoxTemplate"); f.MaxLevel:SetSize(28, 20); f.MaxLevel:SetNumeric(true)
  f.Separator = f:CreateFontString(nil, "ARTWORK", "GameFontHighlight"); f.Separator:SetText("-")
  function f:GetLevelRange() return tonumber(self.MinLevel:GetText()) or 0, tonumber(self.MaxLevel:GetText()) or 0 end
  function f:SetLevelRange(lo, hi) self.MinLevel:SetText(lo and lo > 0 and tostring(lo) or ""); self.MaxLevel:SetText(hi and hi > 0 and tostring(hi) or "") end
  function f:SetLevelRangeChangedCallback(fn) self.changed = fn end
  function f:Reset() self:SetLevelRange(0, 0) end
end
-- as the game: text + 20, at least the two side textures (about 70 wide on the screenshots);
-- or exactly absoluteSize wide (not under the side textures)
function PanelTemplates_TabResize(tab, padding, absoluteSize)
  if absoluteSize then tab:SetWidth(math.max(40, absoluteSize)) return end
  tab:SetWidth(math.max(70, tab.Text:GetStringWidth() + 20 + (padding or 0)))
end
function PanelTemplates_SelectTab(tab) tab._selected = true; tab:Disable() end
function PanelTemplates_DeselectTab(tab) tab._selected = false; tab:Enable() end
function PanelTemplates_SetDisabledTabState(tab) tab._selected = false; tab:Disable() end

-- the game's dialog boxes (12.x GameDialog): M.popup is the one shown; M.PopupClick(i) clicks
-- button i, M.PopupEscape() presses Escape
StaticPopupDialogs = {}
function StaticPopup_Show(which, a1, a2, data)
  local info = assert(StaticPopupDialogs[which], "unknown dialog " .. tostring(which))
  assert(not (info.OnAccept and info.OnButton1), "OnAccept and OnButton1")
  assert(not (info.OnCancel and info.OnButton2), "OnCancel and OnButton2")
  local buttons = {}
  for i = 1, 4 do if info["button" .. i] then buttons[i] = info["button" .. i] end end
  M.popup = { which = which, info = info, data = data, text = info.text:format(a1, a2), buttons = buttons }
  return M.popup
end
function M.PopupClick(i) return M.Hardware(M.PopupClickRaw, i) end
function M.PopupClickRaw(i)
  local pop = assert(M.popup, "no dialog shown")
  assert(pop.buttons[i], "no button " .. i)
  M.popup = nil
  local info = pop.info
  local fn = info.selectCallbackByIndex and info["OnButton" .. i] or (i == 1 and info.OnAccept) or (i == 2 and info.OnCancel) or (i == 3 and info.OnAlt)
  if fn then fn(pop, pop.data, "clicked") end
end
function M.PopupEscape()
  local pop = assert(M.popup, "no dialog shown")
  assert(pop.info.hideOnEscape, "Escape does not close it")
  M.popup = nil
  if pop.info.OnEscape then pop.info.OnEscape(pop, pop.data, "clicked")
  elseif pop.info.OnCancel and not pop.info.noCancelOnEscape then pop.info.OnCancel(pop, pop.data, "clicked") end
end

-- the game's options panel (Esc > Options): addon pages registered as canvases
M.settingsCategories = {}
-- (the game's categories, SettingsCategoryMixin: their name, their parent, their subcategories in the order they were
-- registered; its panel keeps each one's layout, SettingsPanel:GetLayout: a canvas's frame, a vertical one's rows)
M.settingsLayouts = setmetatable({}, { __mode = "k" })
M.settingsTop = {} -- (the categories of its list's first level, RegisterAddOnCategory)
function M.CategoryLike(c, parent)
  c.subcategories = c.subcategories or {}
  c.parent = parent or c.parent
  function c:GetID() return self.ID end
  function c:GetName() return self.name end
  function c:SetName(name) self.name = name end
  function c:GetParentCategory() return self.parent end
  function c:HasParentCategory() return self.parent ~= nil end
  function c:GetSubcategories() return self.subcategories end
  function c:HasSubcategories() return #self.subcategories > 0 end
  function c:IsExpanded() return self.expanded end
  function c:SetExpanded(on) self.expanded = on end
  function c:GetCategorySet() return Settings.CategorySet and Settings.CategorySet.AddOns or 2 end
  if parent then
    M.CategoryLike(parent)
    table.insert(parent.subcategories, c)
  end
  return c
end
function M.CanvasLayout(frame)
  local anchors = {}
  return { GetFrame = function() return frame end, GetLayoutType = function() return 2 end,
    IsVerticalLayout = function() return false end, GetAnchorPoints = function() return anchors end,
    AddAnchorPoint = function(_, p, x, y) table.insert(anchors, { p = p, x = x, y = y }) end }
end
Settings = {
  RegisterCanvasLayoutCategory = function(frame, name)
    assert(type(name) == "string" and frame, "canvas needs a frame and a name")
    local category = M.CategoryLike({ frame = frame, name = name, ID = #M.settingsCategories + 100 })
    local layout = M.CanvasLayout(frame)
    M.settingsLayouts[category] = layout
    return category, layout
  end,
  RegisterAddOnCategory = function(category)
    table.insert(M.settingsCategories, category)
    table.insert(M.settingsTop, category)
  end,
  RegisterCanvasLayoutSubcategory = function(parent, frame, name)
    assert(parent and frame and type(name) == "string", "subcategory needs a parent, a frame and a name")
    local category = M.CategoryLike({ frame = frame, name = name, ID = #M.settingsCategories + 100 }, parent)
    table.insert(M.settingsCategories, category)
    local layout = M.CanvasLayout(frame)
    M.settingsLayouts[category] = layout
    return category, layout
  end,
  -- (C_SettingsUtil.OpenSettingsPanel: the panel's own OpenToCategory, SETTINGS_PANEL_OPEN; this mock does not show it)
  OpenToCategory = function(id, scrollTo)
    if SettingsPanel and SettingsPanel.OpenToCategory then return SettingsPanel:OpenToCategory(id, scrollTo) end
    M.openedCategory = id
  end,
}
function M.ShowSettingsPage(category)
  local f = category.frame
  SettingsPanel:Show()
  if SettingsPanel._current ~= category then SettingsPanel:ClearCurrentCategoryCanvas() end -- (the page shown before off)
  f:SetParent(SettingsPanel); f:SetAllPoints(SettingsPanel); f:Show()
  SettingsPanel._current = category -- (the page it shows now)
  if f.OnRefresh then f:OnRefresh() end
end

-- the game's tooltips: GameTooltip (hidden until set), its data's post calls (TooltipDataProcessor, the types the game
-- numbers so)
M.TEMPLATES.GameTooltipTemplate = function(f) f._lines = {}; f._shown = false end
GameTooltip = CreateFrame("GameTooltip", "GameTooltip", nil, "GameTooltipTemplate") -- (its parent, UIParent, below)
Enum.TooltipDataType = { Item = 0, Spell = 1, Unit = 2, Corpse = 3, Object = 4, Currency = 5, UnitAura = 7, Macro = 25 }
M.linePreCalls, M.linePostCalls = {}, {}
TooltipDataProcessor = { _mock = true, AllTypes = "ALL",
  AddTooltipPostCall = function(kind, fn) table.insert(M.tooltipPostCalls, { kind, fn }) end,
  AddTooltipPreCall = function() end,
  AddLinePreCall = function(kind, fn) table.insert(M.linePreCalls, { kind, fn }) end,
  AddLinePostCall = function(kind, fn) table.insert(M.linePostCalls, { kind, fn }) end }
Enum.TooltipDataLineType = Enum.TooltipDataLineType or { None = 0, Blank = 1, UnitName = 2, SellPrice = 11,
  ItemEnchantmentPermanent = 15, ItemBinding = 20, EquipSlot = 21, ItemName = 22, ItemSpellTriggerOnUse = 44,
  ItemSpellTriggerOnEquip = 45, ItemSpellTriggerOnProc = 46 }
-- a tooltip built from its data as the game's TooltipDataHandlerMixin:InternalProcessInfo does: its lines one by one
-- (each line's pre calls may take it; else written, its index kept, its post calls), then the data's post calls
function M.ShowTooltipData(tip, data)
  tip:ClearLines()
  tip.processingInfo = { tooltipData = data }
  local P = TooltipDataProcessor
  for _, line in ipairs(data.lines or {}) do
    local consumed = false
    for _, c in ipairs(M.linePreCalls) do
      if (c[1] == P.AllTypes or c[1] == line.type) and c[2](tip, line) then consumed = true; break end
    end
    if not consumed then
      local lc = line.leftColor or NORMAL_FONT_COLOR
      local lr, lg, lb = lc:GetRGB()
      if line.rightText then
        local rc = line.rightColor or NORMAL_FONT_COLOR
        local rr, rg, rb = rc:GetRGB()
        tip:AddDoubleLine(line.leftText, line.rightText, lr, lg, lb, rr, rg, rb)
      elseif line.leftText then
        tip:AddLine(line.leftText, lr, lg, lb, line.wrapText)
      end
      line.lineIndex = tip:NumLines()
      for _, c in ipairs(M.linePostCalls) do
        if c[1] == P.AllTypes or c[1] == line.type then c[2](tip, line) end
      end
    end
  end
  PostCalls(tip, data.type, data)
  tip:Show()
end
function GameTooltip_Hide() GameTooltip:Hide() end
function StaticPopup_Hide(which) if M.popup and M.popup.which == which then M.popup = nil end end
function GetMoneyString(copper)
  local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
  return (g > 0 and g .. "g " or "") .. ((g > 0 or s > 0) and s .. "s " or "") .. c .. "c"
end
GREEN_FONT_COLOR_CODE = "|cff20ff20"
OKAY, CANCEL, YES, NO = "Okay", "Cancel", "Yes", "No"
NUM_BAG_SLOTS = 4
-- the client's bit library (its Lua has it; this Lua does not): on 32-bit integers, each result one of 0 to 2^32-1
do
  local W32 = 4294967296
  local function u32(x) x = math.floor(x) % W32; return x end
  local function op(a, b, f) -- (bit by bit, f(abit, bbit) the result's)
    a, b = u32(a), u32(b)
    local r, p = 0, 1
    for _ = 1, 32 do
      if f(a % 2, b % 2) then r = r + p end
      a, b, p = math.floor(a / 2), math.floor(b / 2), p * 2
    end
    return r
  end
  local function fold(f) return function(a, ...)
    local r = u32(a)
    for i = 1, select("#", ...) do r = op(r, select(i, ...), f) end
    return r
  end end
  bit = bit or {
    band = fold(function(x, y) return x == 1 and y == 1 end),
    bor = fold(function(x, y) return x == 1 or y == 1 end),
    bxor = fold(function(x, y) return x ~= y end),
    bnot = function(a) return W32 - 1 - u32(a) end,
    lshift = function(a, n) return u32(u32(a) * 2 ^ (n % 32)) end,
    rshift = function(a, n) return math.floor(u32(a) / 2 ^ (n % 32)) end,
    arshift = function(a, n)
      a = u32(a); local r = math.floor(a / 2 ^ (n % 32))
      if a >= 2 ^ 31 then r = r + (W32 - W32 / 2 ^ (n % 32)) end
      return u32(r)
    end,
    mod = math.fmod,
  }
end
-- the game's options: vertical subcategories and settings it keeps (BuyEmAll's page)
Settings.VarType = { Boolean = "boolean", Number = "number", String = "string" }
function M.VerticalLayout(category)
  local layout = { AddInitializer = function(_, init) table.insert(category.rows, init) end,
    GetLayoutType = function() return 1 end, IsVerticalLayout = function() return true end,
    GetInitializers = function() return category.rows end }
  M.settingsLayouts[category] = layout
  return layout
end
function Settings.RegisterVerticalLayoutSubcategory(parent, name)
  local category = M.CategoryLike({ name = name, ID = #M.settingsCategories + 200, settings = {}, rows = {} }, parent)
  M.subcategories = M.subcategories or {}
  M.subcategories[name] = category
  M.subcategoryList = M.subcategoryList or {}
  table.insert(M.subcategoryList, category)
  return category, M.VerticalLayout(category)
end
-- a row shown only while its shown predicates say so (SettingsSearchableElementMixin: AddShownPredicate, ShouldShow;
-- the list shows only the rows whose ShouldShow is true)
function M.Shownable(init)
  init.shownPredicates = init.shownPredicates or {}
  function init:AddShownPredicate(fn) table.insert(self.shownPredicates, fn) end
  function init:ShouldShow()
    for _, fn in ipairs(self.shownPredicates) do if not fn() then return false end end
    return true
  end
  function init:SetParentInitializer(parent, modify)
    self.parentInit = parent
    if modify then table.insert(self.predicates or {}, modify) end
  end
  return init
end
-- the rows the game's helpers make (an initializer: its setting, its kind, whether it is on)
local function Initializer(category, setting, kind, extra)
  local init = { setting = setting, kind = kind, predicates = {} }
  for k, v in pairs(extra or {}) do init[k] = v end
  function init:AddModifyPredicate(fn) table.insert(self.predicates, fn) end
  function init:IsOn() for _, fn in ipairs(self.predicates) do if not fn() then return false end end return true end
  M.Shownable(init)
  if setting then setting.init = init end
  if category and category.rows then table.insert(category.rows, init) end
  return init
end
function Settings.CreateSliderOptions(min, max, step)
  return { min = min, max = max, step = step, SetLabelFormatter = function(self, where, fn) self.formatter = fn end }
end
function Settings.CreateSlider(category, setting, options, tooltip)
  setting.slider, setting.tooltip = options, tooltip
  return Initializer(category, setting, "slider", { options = options })
end
function Settings.CreateControlTextContainer()
  local data = {}
  return { Add = function(_, value, label) table.insert(data, { value = value, label = label }) end, GetData = function() return data end }
end
function Settings.CreateDropdown(category, setting, options, tooltip)
  setting.dropdown, setting.tooltip = options, tooltip
  return Initializer(category, setting, "dropdown")
end
function CreateSettingsButtonInitializer(name, buttonText, onClick, tooltip, search)
  return M.Shownable({ kind = "button", name = name, buttonText = buttonText, click = onClick, tooltip = tooltip })
end
function CreateSettingsListSectionHeaderInitializer(text) return M.Shownable({ kind = "header", name = text }) end
-- an add-on setting (Blizzard_Setting.lua): its value in the add-on's saved table (its default written there when it
-- holds none), a change calls the variable's callbacks as (owner, setting, value)
M.settingCallbacks = {}
local function settingChanged(setting, value)
  for _, cb in ipairs(M.settingCallbacks[setting.variable] or {}) do cb.fn(cb.owner, setting, value) end
end
local function newSetting(category, variable, name, default, get, set, varType)
  local setting = { variable = variable, name = name, default = default, varType = varType }
  function setting:GetVariable() return self.variable end
  function setting:GetName() return self.name end
  function setting:GetDefaultValue() return self.default end
  function setting:GetVariableType() return self.varType end
  function setting:GetValue() return get() end
  function setting:SetValue(v) set(v); settingChanged(self, v) end
  function setting:SetValueToDefault() self:SetValue(self.default) end
  function setting:IsModified() return get() ~= self.default end
  function setting:SetValueChangedCallback(fn, owner) Settings.SetOnValueChangedCallback(self.variable, fn, owner) end
  function setting:NotifyUpdate() settingChanged(self, get()) end
  if category and category.settings then category.settings[#category.settings + 1] = setting end
  M.settingsByVariable = M.settingsByVariable or {}
  M.settingsByVariable[variable] = setting
  return setting
end
-- a proxy setting (Blizzard_Setting.lua's ProxySettingMixin): the same, its value read and written by the add-on's
-- own functions; NotifyUpdate tells its controls the value again (the game's SettingMixin:NotifyUpdate)
function Settings.RegisterProxySetting(category, variable, kind, name, default, get, set)
  return newSetting(category, variable, name, default, get, set, kind)
end
function Settings.RegisterAddOnSetting(category, variable, key, tbl, varType, name, default)
  assert(type(variable) == "string" and key ~= nil and type(tbl) == "table", "RegisterAddOnSetting(category, variable, key, table, type, name, default)")
  if tbl[key] == nil then tbl[key] = default end
  return newSetting(category, variable, name, default, function() return tbl[key] end, function(v) tbl[key] = v end, varType)
end
function Settings.SetOnValueChangedCallback(variable, fn, owner)
  M.settingCallbacks[variable] = M.settingCallbacks[variable] or {}
  table.insert(M.settingCallbacks[variable], { fn = fn, owner = owner })
end
function Settings.GetSetting(variable) return M.settingsByVariable and M.settingsByVariable[variable] end
function Settings.GetValue(variable) local s = Settings.GetSetting(variable); return s and s:GetValue() end
function Settings.SetValue(variable, v) local s = Settings.GetSetting(variable); if s then s:SetValue(v) end end
function Settings.RegisterVerticalLayoutCategory(name)
  local category = M.CategoryLike({ name = name, ID = #M.settingsCategories + 300, settings = {}, rows = {} })
  M.subcategoryList = M.subcategoryList or {}
  table.insert(M.subcategoryList, category) -- (found by Settings.GetCategory)
  return category, M.VerticalLayout(category)
end
function Settings.GetCategory(id)
  for _, c in ipairs(M.settingsCategories) do if c.ID == id or c.name == id then return c end end
  for _, c in ipairs(M.subcategoryList or {}) do if c.ID == id or c.name == id then return c end end
end
-- A box of Clara's on its theme's page (QoL.lua: ns:ThemeBox, its setting "Clara_" .. its key), as a check box:
-- GetChecked, Click (the game's list ticking it: its setting set), its text (the tooltip: the whole text; else its
-- name), IsShown (its shown predicates), its page (category), its row (init), its name; nil: no such box
function M.ClaraBox(key)
  local list = M.subcategoryList or {}
  for i = #list, 1, -1 do -- (the last loaded Clara's: a test logging in again loads it again)
    local c = list[i]
    for _, setting in ipairs(c.settings or {}) do
      if setting.variable == "Clara_" .. key then
        local init = setting.init
        local box = { setting = setting, init = init, category = c, name = setting.name }
        function box:GetChecked() return setting:GetValue() and true or false end
        function box:Click() setting:SetValue(not setting:GetValue()) end
        function box:SetValue(v) setting:SetValue(v) end
        function box:IsShown() return not (init and init.ShouldShow) or init:ShouldShow() end
        box.IsVisible = box.IsShown
        function box:IsEnabled() return not (init and init.IsOn) or init:IsOn() end
        box.Text = { GetText = function() return setting.tooltip or setting.name end }
        return box
      end
    end
  end
end
-- The rows of a vertical page in the order the list shows them (shown ones only), by its name
function M.PageRows(name)
  local all = M.subcategoryList or {}
  for i = #all, 1, -1 do
    local c = all[i]
    if c.name == name and c.rows then
      local list = {}
      for _, init in ipairs(c.rows) do if not init.ShouldShow or init:ShouldShow() then list[#list + 1] = init end end
      return list, c
    end
  end
end
Settings.KEYBINDINGS_CATEGORY_ID = 18
Settings.CategorySet = { Game = 1, AddOns = 2 }
Settings.Default = { True = true, False = false }
function Settings.CreateCheckbox(category, setting, tooltip)
  setting.checkbox, setting.tooltip = true, tooltip
  return Initializer(category, setting, "checkbox")
end

-- screen ----------------------------------------------------------------------
UIParent = CreateFrame("Frame", "UIParent")
GameTooltip._parent, GameTooltip._level = UIParent, 2
UIParent._scale = S.uiScale
function M.ScreenSize() -- in UIParent units
  local h = 768 / (S.uiScale or .71) -- (a test that wiped the state: the default screen)
  return h * 2560 / (S.physH or 1359), h
end
UIParent.GetCenter = function() local w, h = M.ScreenSize(); return w / 2, h / 2 end

-- Layout: rect in the region's own frame units -> convert through effective scales.
-- We compute absolute rects (in "effective-scale-1" units) then convert.
local function effScale(r)
  if r._kind == "Texture" or r._kind == "FontString" then return r._parent:GetEffectiveScale() end
  return r:GetEffectiveScale()
end

local absCache
local function absRect(r) -- returns left, bottom, width, height in absolute units (eff scale 1)
  if r == UIParent then
    local w, h = M.ScreenSize(); local s = UIParent:GetEffectiveScale()
    return 0, 0, w * s, h * s
  end
  if absCache[r] then return unpack(absCache[r]) end
  absCache[r] = { 0, 0, 0, 0 } -- cycle guard
  if r._fillOf then
    local bar = r._fillOf
    local bl, bb, bw, bh = absRect(bar)
    local v = reveal(bar._value) or 0
    local frac = math.max(0, math.min(1, (v - bar._min) / (bar._max - bar._min)))
    absCache[r] = { bl, bb, bw * frac, bh }
    return bl, bb, bw * frac, bh
  end
  local s = effScale(r)
  local pts = r._points or {}
  local L, R, T, B, CX, CY
  for _, p in ipairs(pts) do
    local point, rel, relPoint, x, y = p[1], p[2], p[3], p[4], p[5]
    rel = rel or UIParent
    local rl, rb, rw, rh = absRect(rel)
    local px, py
    if relPoint:find("LEFT") then px = rl elseif relPoint:find("RIGHT") then px = rl + rw else px = rl + rw / 2 end
    if relPoint:find("TOP") then py = rb + rh elseif relPoint:find("BOTTOM") then py = rb else py = rb + rh / 2 end
    if rel._kind == "Frame" or rel._kind ~= "Texture" then
      if rel._scrollParent then py = py + (rel._scrollParent._vs or 0) * s end
    end
    px, py = px + x * s, py + y * s
    if point:find("LEFT") then L = px elseif point:find("RIGHT") then R = px else CX = px end
    if point:find("TOP") then T = py elseif point:find("BOTTOM") then B = py else CY = py end
  end
  local w = r._w and r._w * s
  local h = r._h and r._h * s
  if r._kind == "FontString" and not w then
    w = r:GetStringWidth() * s; h = (r._font and r._font[2] or 10) * s
    if L and R then w = R - L end
  elseif r._kind == "FontString" and not h then -- a set width: as tall as its wrapped text
    h = r:GetStringHeight() * s
  end
  w = w or 0; h = h or 0
  local left = L or (R and R - w) or (CX and CX - w / 2) or 0
  if L and R then w = R - L end
  local bottom = B or (T and T - h) or (CY and CY - h / 2) or 0
  if T and B then h = T - B end
  absCache[r] = { left, bottom, w, h }
  return left, bottom, w, h
end

function M.Rect(r) -- in the region's own units
  absCache = {}
  local l, b, w, h = absRect(r)
  local s = effScale(r)
  return l / s, b / s, w / s, h / s
end
function M.AbsRect(r) absCache = absCache or {}; return absRect(r) end
function M.ResetLayout() absCache = {} end

-- The game's addon list (C_AddOns, as WoW Forever has it): the addons a test loads (their TOC's fields read), and any a
-- test adds, M.AddOn(name, { title, loaded, enabled, meta = { Field = value } }); one not in it is "MISSING", as in the
-- game. (A test that wants other answers sets its own functions over these.)
M.addonList, M.addonByName = {}, {}
function M.AddOn(name, info)
  info = info or {}
  local a = M.addonByName[name:lower()]
  if not a then
    a = { name = name, meta = {}, enabled = true }
    M.addonList[#M.addonList + 1] = a
    M.addonByName[name:lower()] = a
  end
  for k, v in pairs(info) do if k == "meta" then for f, x in pairs(v) do a.meta[f] = x end else a[k] = v end end
  return a
end
local function readToc(a, text)
  for line in text:gmatch("[^\r\n]+") do
    local f, v = line:match("^##%s*([^:]+):%s*(.-)%s*$")
    if f then a.meta[f] = v end
  end
  a.title = a.title or a.meta.Title
  a.notes = a.notes or a.meta.Notes
end
local function addon(x)
  if type(x) == "number" then return M.addonList[x] end
  if type(x) == "string" then return M.addonByName[x:lower()] end
end
Enum.AddOnEnableState = Enum.AddOnEnableState or { None = 0, Some = 1, All = 2 }
C_AddOns = {
  GetNumAddOns = function() return #M.addonList end,
  GetAddOnInfo = function(x)
    local a = addon(x)
    if not a then return type(x) == "string" and x or nil, nil, nil, false, "MISSING", "INSECURE", false end
    local loadable = a.enabled ~= false
    return a.name, a.title or a.name, a.notes, loadable, (not loadable) and "DISABLED" or nil, "INSECURE", false
  end,
  GetAddOnMetadata = function(x, field) local a = addon(x); return a and a.meta[field] or nil end,
  IsAddOnLoaded = function(x)
    local a = addon(x)
    if not a then return false, false end
    return a.loaded == true or a.loading == true, a.loaded == true
  end,
  DoesAddOnExist = function(x) return addon(x) ~= nil end,
  GetAddOnEnableState = function(x) local a = addon(x); return (a and a.enabled ~= false) and 2 or 0 end,
  IsAddOnLoadable = function(x) local a = addon(x); return a ~= nil and a.enabled ~= false, a and (a.enabled == false and "DISABLED" or nil) or "MISSING" end,
  EnableAddOn = function(x) local a = addon(x); if a then a.enabled = true end end,
  DisableAddOn = function(x) local a = addon(x); if a then a.enabled = false end end,
  SaveAddOns = function() end,
  LoadAddOn = function(x)
    local a = addon(x)
    if not a then return false, "MISSING" end
    if a.enabled == false then return false, "DISABLED" end
    if not a.loaded then a.loaded = true; M.Fire("ADDON_LOADED", a.name) end
    return true
  end,
  GetAddOnLocalTable = function(x) local a = addon(x); return a and a.ns or nil end,
}

-- driving -----------------------------------------------------------------------
-- EventUtil (Blizzard_SharedXML): a callback once an addon is loaded, the game's own frame waiting
M.addonWaits = {}
EventUtil = EventUtil or {}
function EventUtil.ContinueOnAddOnLoaded(name, fn)
  local any, loaded = C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(name)
  if loaded or (loaded == nil and any) then return fn() end
  M.addonWaits[name] = M.addonWaits[name] or {}
  table.insert(M.addonWaits[name], fn)
end
-- (once logged in: at once; else at PLAYER_LOGIN) and once an event fires (RegisterOnceFrameEventAndCallback)
M.eventWaits = {}
function EventUtil.ContinueOnPlayerLogin(fn)
  if IsLoggedIn() then return fn() end
  M.eventWaits.PLAYER_LOGIN = M.eventWaits.PLAYER_LOGIN or {}
  table.insert(M.eventWaits.PLAYER_LOGIN, fn)
end
function EventUtil.RegisterOnceFrameEventAndCallback(event, fn)
  M.eventWaits[event] = M.eventWaits[event] or {}
  table.insert(M.eventWaits[event], fn)
end
function M.Fire(...) return M.NoHardware(M.FireRaw, ...) end
-- (the game sends PLAYER_LOGIN once per load of the interface: a second one in the same load is no game's; a new
-- session is M.NewSession)
M.oddEvents = {}
function M.FireRaw(event, ...)
  -- (the game lifts the fight's lockdown before it sends PLAYER_REGEN_ENABLED: its handlers may call protected
  -- functions, as they do to catch up on what the fight held back)
  if event == "PLAYER_REGEN_ENABLED" then M.state.inCombat = false end
  if event == "PLAYER_LOGIN" then
    local load = M.addonLoads or 0
    if M.loginOf == load and load > 0 then
      table.insert(M.oddEvents, "PLAYER_LOGIN twice in one load of the interface (the game: once; a new session: M.NewSession)")
    end
    M.loginOf = load
  end
  if M.eventWaits[event] then
    local waits = M.eventWaits[event]
    M.eventWaits[event] = nil
    for _, fn in ipairs(waits) do fn(...) end
  end
  if event == "ADDON_LOADED" and M.addonWaits[(...)] then
    local waits = M.addonWaits[(...)]
    M.addonWaits[(...)] = nil
    for _, fn in ipairs(waits) do fn() end
  end
  -- (a copy: handlers register and unregister events meanwhile, as the game allows; in the order the frames first
  -- registered an event, never the table's own order, which changes from run to run)
  local order = M.eventFrames
  local list = {}
  local lifted = event == "PLAYER_REGEN_DISABLED" and not M.regenDisabling
  if lifted then M.regenDisabling = true end
  for f in pairs(order) do list[#list + 1] = f end
  table.sort(list, function(x, y)
    local a, b = tonumber(order[x]) or 0, tonumber(order[y]) or 0
    if a ~= b then return a < b end
    return tostring(x) < tostring(y)
  end)
  for _, f in ipairs(list) do
    if f._events and f._events[event] and not M.Stale(f) then
      local u = f._unitFilter and f._unitFilter[event]
      -- (a frame without an OnEvent script lets its events go by, as the game)
      if (not u or u[1] == (...) or u[2] == (...)) and f._scripts and f._scripts.OnEvent then
        if lifted then
          local ok, err = xpcall(f._scripts.OnEvent, debug.traceback, f, event, ...)
          if not ok then M.regenDisabling = nil; error(err, 0) end
        else
          f._scripts.OnEvent(f, event, ...)
        end
      end
    end
  end
  if lifted then M.regenDisabling = nil end
end
function M.Frame(dt) return M.NoHardware(M.FrameRaw, dt) end
function M.FrameRaw(dt)
  M.now = (M.now or 0) + dt
  for _, f in ipairs(M.frames) do
    if f._scripts and f._scripts.OnUpdate and f:IsVisible() and not M.Stale(f) then f._scripts.OnUpdate(f, dt) end
  end
  M.UpdateContainers()
end

SettingsPanel = CreateFrame("Frame", "SettingsPanel", UIParent)
SettingsPanel:SetSize(665, 601); SettingsPanel:SetPoint("CENTER")
SettingsPanel:Hide()
function SettingsPanel:Close(skip) self._closedWithSkip = skip; self:Hide() end
-- (SettingsPanelMixin: a category's layout, the categories of its list's first level, one by its name or id; the page
-- it was asked to open, SETTINGS_PANEL_OPEN; the list of a vertical page repaired after a change)
function SettingsPanel:GetLayout(category) return category and M.settingsLayouts[category] end
function SettingsPanel:GetAllCategories() return M.settingsTop end
function SettingsPanel:GetCategory(id) return Settings.GetCategory(id) end
function SettingsPanel:OpenToCategory(id, scrollTo)
  M.openedCategory, M.openedScrollTo = id, scrollTo
  return Settings.GetCategory(id) ~= nil
end
function SettingsPanel:RepairDisplay() end
function SettingsPanel:GetCurrentLayout() return nil end
-- (Blizzard_SettingsPanel.xml/.lua: toplevel, HIGH; a page chosen: the canvas of the one shown before taken off
-- (ClearCurrentCategoryCanvas: no parent, hidden), the new one's frame put in its canvas (DisplayLayout); shown: on its
-- Game tab's first page again, forced (OnShow: SelectFirstCategory))
SettingsPanel:SetFrameStrata("HIGH"); SettingsPanel:SetToplevel(true)
M.gameFirstCategory = M.CategoryLike({ name = "Controls", ID = 1 })
function M.gameFirstCategory:GetCategorySet() return Settings.CategorySet and Settings.CategorySet.Game or 1 end
M.settingsLayouts[M.gameFirstCategory] = { GetLayoutType = function() return 1 end, IsVerticalLayout = function() return true end,
  GetInitializers = function() return {} end }
function SettingsPanel:GetCurrentCategory() return self._current end
function SettingsPanel:ClearCurrentCategoryCanvas()
  local layout = self._current and self:GetLayout(self._current)
  if layout and layout:GetLayoutType() == 2 then
    local f = layout:GetFrame()
    f:SetParent(nil); f:ClearAllPoints(); f:Hide()
  end
end
function SettingsPanel:DisplayLayout(layout)
  if not layout then return end
  if layout:GetLayoutType() == 2 then
    local f, canvas = layout:GetFrame(), self.Container.SettingsCanvas
    f:SetParent(canvas); f:ClearAllPoints(); f:SetAllPoints(canvas); f:Show()
    if f.OnRefresh then pcall(f.OnRefresh, f) end
  end
end
function SettingsPanel:SelectCategory(category, force)
  if force or self._current ~= category then
    self:ClearCurrentCategoryCanvas()
    self._current = category
    self:DisplayLayout(self:GetLayout(category))
  end
end
SettingsPanel:SetScript("OnShow", function(self) self:SelectCategory(M.gameFirstCategory, true) end)
C_SettingsUtil = C_SettingsUtil or {}
function C_SettingsUtil.OpenSettingsPanel(id, scrollTo)
  if id ~= nil then return SettingsPanel:OpenToCategory(id, scrollTo) end
  M.openedPanel = true
end
-- (its parts as the game builds them: the list of a page's settings, its header's title, its scroll box)
SettingsPanel.Container = CreateFrame("Frame", nil, SettingsPanel)
SettingsPanel.Container.SettingsCanvas = CreateFrame("Frame", nil, SettingsPanel.Container)
SettingsPanel.Container.SettingsList = CreateFrame("Frame", nil, SettingsPanel.Container)
SettingsPanel.Container.SettingsList.Header = CreateFrame("Frame", nil, SettingsPanel.Container.SettingsList)
SettingsPanel.Container.SettingsList.Header.Title = SettingsPanel.Container.SettingsList.Header:CreateFontString(nil, "ARTWORK", "GameFontHighlightHuge")
SettingsPanel.Container.SettingsList.ScrollBox = CreateFrame("Frame", nil, SettingsPanel.Container.SettingsList)
SettingsPanel.Container.SettingsList.ScrollBox.ScrollTarget = CreateFrame("Frame", nil, SettingsPanel.Container.SettingsList.ScrollBox)
function SettingsPanel.Container.SettingsList.ScrollBox:Update() end

-- ColorPickerFrame mock (12.x behaviour)
ColorPickerFrame = CreateFrame("Frame", "ColorPickerFrame", UIParent)
ColorPickerFrame:Hide()
local cp = { r = 1, g = 1, b = 1, a = 1 }
function ColorPickerFrame:SetupColorPickerAndShow(info)
  self.swatchFunc, self.opacityFunc, self.cancelFunc = info.swatchFunc, info.opacityFunc, info.cancelFunc
  self.opacity = info.opacity
  cp.r, cp.g, cp.b = info.r, info.g, info.b
  if self.swatchFunc then self.swatchFunc() end -- OnColorSelect during setup (alpha still stale)
  if self.opacityFunc then self.opacityFunc() end
  self:Show(); cp.a = self.opacity
end
function ColorPickerFrame:GetColorRGB() return cp.r, cp.g, cp.b end
function ColorPickerFrame:GetColorAlpha() return cp.a end
function M.PickColor(r, g, b, a) cp.r, cp.g, cp.b, cp.a = r, g, b, a; ColorPickerFrame.swatchFunc(); if ColorPickerFrame.opacityFunc then ColorPickerFrame.opacityFunc() end end
function M.PickerOkay() ColorPickerFrame.swatchFunc(); if ColorPickerFrame.opacityFunc then ColorPickerFrame.opacityFunc() end; ColorPickerFrame:Hide() end
function M.PickerCancel() ColorPickerFrame.cancelFunc(); ColorPickerFrame:Hide() end
function M.SetStaleAlpha(a) cp.a = a end

-- The minimap as WoW Forever builds it (Blizzard_Minimap, and Camelot's day and night circle, DielFrame): the cluster at
-- the top right, its border and zone text, the tracking button, the mail and crafting order indicators, the minimap in
-- its container with its backdrop and compass, the zoom buttons
MinimapCluster = CreateFrame("Frame", "MinimapCluster", UIParent)
MinimapCluster:SetSize(230, 250); MinimapCluster:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", 0, 0)
function MinimapCluster:SetEditModeScale(v) self._editScale = v end
MinimapCluster.BorderTop = MinimapCluster:CreateTexture(nil, "BACKGROUND")
MinimapCluster.ZoneTextButton = CreateFrame("Button", nil, MinimapCluster)
MinimapCluster.ZoneTextButton:SetSize(140, 12); MinimapCluster.ZoneTextButton:SetPoint("TOPLEFT", MinimapCluster.BorderTop, "TOPLEFT", 8, -2)
MinimapZoneText = MinimapCluster.ZoneTextButton:CreateFontString("MinimapZoneText", "OVERLAY", "GameFontNormal")
MinimapZoneText:SetAllPoints(MinimapCluster.ZoneTextButton)
MinimapCluster.Tracking = CreateFrame("Frame", nil, MinimapCluster)
MinimapCluster.Tracking:SetSize(17, 17)
MinimapCluster.Tracking.Background = MinimapCluster.Tracking:CreateTexture(nil, "BACKGROUND")
MinimapCluster.Tracking.Button = CreateFrame("Button", nil, MinimapCluster.Tracking)
MinimapCluster.Tracking.Button:SetSize(15, 15); MinimapCluster.Tracking.Button:SetPoint("CENTER")
MinimapCluster.IndicatorFrame = CreateFrame("Frame", nil, MinimapCluster)
MinimapCluster.IndicatorFrame.MailFrame = CreateFrame("Frame", nil, MinimapCluster.IndicatorFrame)
MinimapCluster.IndicatorFrame.MailFrame:SetSize(21, 16); MinimapCluster.IndicatorFrame.MailFrame:Hide()
MiniMapMailIcon = MinimapCluster.IndicatorFrame.MailFrame:CreateTexture("MiniMapMailIcon", "ARTWORK")
MiniMapMailIcon:SetAllPoints(MinimapCluster.IndicatorFrame.MailFrame)
MinimapCluster.IndicatorFrame.MailFrame.MailIcon = MiniMapMailIcon
MinimapCluster.IndicatorFrame.CraftingOrderFrame = CreateFrame("Frame", nil, MinimapCluster.IndicatorFrame)
MinimapCluster.IndicatorFrame.CraftingOrderFrame:Hide()
MiniMapCraftingOrderIcon = MinimapCluster.IndicatorFrame.CraftingOrderFrame:CreateTexture("MiniMapCraftingOrderIcon", "ARTWORK")
MinimapCluster.MinimapContainer = CreateFrame("Frame", nil, MinimapCluster)
MinimapCluster.MinimapContainer:SetSize(215, 226); MinimapCluster.MinimapContainer:SetPoint("TOP", MinimapCluster, "TOP", 10, -30)
Minimap = CreateFrame("Frame", "Minimap", MinimapCluster.MinimapContainer)
Minimap:SetSize(198, 198); Minimap:SetPoint("CENTER", MinimapCluster.MinimapContainer, "CENTER", 0, 0)
do
  local zoom, ring = 0, {}
  function Minimap:GetZoom() return zoom end
  function Minimap:SetZoom(z) assert(type(z) == "number" and z >= 0 and z <= 5, "Minimap:SetZoom(): 0 to 5"); zoom = z end
  function Minimap:GetZoomLevels() return 6 end
  function Minimap:SetMaskTexture(t) self._mask = t end
  function Minimap:PingLocation(x, y) self._ping = { x, y } end
  function Minimap:SetQuestBlobRingScalar(v) ring.questScalar = v end
  function Minimap:SetQuestBlobRingAlpha(v) ring.questAlpha = v end
  function Minimap:SetArchBlobRingScalar(v) ring.archScalar = v end
  function Minimap:SetArchBlobRingAlpha(v) ring.archAlpha = v end
  function Minimap:SetTaskBlobRingScalar(v) ring.taskScalar = v end
  function Minimap:SetTaskBlobRingAlpha(v) ring.taskAlpha = v end
  M.minimapRing = ring
end
MinimapBackdrop = CreateFrame("Frame", "MinimapBackdrop", Minimap)
MinimapBackdrop:SetAllPoints(Minimap)
MinimapCompassTexture = MinimapBackdrop:CreateTexture("MinimapCompassTexture", "ARTWORK")
MinimapCompassTexture:SetPoint("CENTER", Minimap, "CENTER", -2, 0)
MinimapCompassTextureUnderlay = MinimapBackdrop:CreateTexture("MinimapCompassTextureUnderlay", "BACKGROUND")
Minimap.ZoomIn = CreateFrame("Button", nil, Minimap)
Minimap.ZoomOut = CreateFrame("Button", nil, Minimap)
Minimap.ZoomHitArea = CreateFrame("Frame", nil, Minimap)
MinimapCluster.DielFrame = CreateFrame("Frame", nil, MinimapCluster.MinimapContainer)
MinimapCluster.DielFrame:SetSize(28, 28); MinimapCluster.DielFrame:SetPoint("CENTER", Minimap, "CENTER", 55, 86)

-- Group and instance (S.group: nil / "party" / "raid"; S.instance: { kind = "party" / "raid",
-- maxPlayers, groupSize })
function IsInRaid() return S.group == "raid" end
function IsInGroup() return S.group == "party" or S.group == "raid" end
function IsInInstance()
  if S.instance then return true, S.instance.kind end
  return false, "none"
end
function GetInstanceInfo()
  local i = S.instance or {}
  return "Somewhere", i.kind or "none", 0, "", i.maxPlayers or 0, 0, false, 0, i.groupSize or 0
end

function GetNumGroupMembers()
  if S.group == "raid" then local n = 0 for i = 1, 40 do if S.units and S.units["raid" .. i] then n = n + 1 end end return math.max(n, 1) end
  if S.group == "party" then local n = 1 for i = 1, 4 do if S.units and S.units["party" .. i] then n = n + 1 end end return n end
  return 0
end
function GetNumSubgroupMembers()
  if not S.group then return 0 end
  local n = 0 for i = 1, 4 do if S.units and S.units["party" .. i] then n = n + 1 end end return n
end

-- WoW Forever's basics (SharedXML's Mixin; the keys held, M.shift / M.ctrl / M.alt; the screen; money, S.money; places,
-- S.zone / S.subzone; moving, S.mounted / S.flying / S.swimming / S.indoors / S.speed; resting, S.resting; the server's
-- clock, S.serverTime or the day these tests are for and the game's time since)
function Mixin(object, ...)
  for i = 1, select("#", ...) do
    local mixin = select(i, ...)
    for k, v in pairs(mixin) do object[k] = v end
  end
  return object
end
function CreateFromMixins(...) return Mixin({}, ...) end
-- (a frame pool as the game's: made with createFunc / creationFunc, reset with resetFunc / resetterFunc)
do
  local function Pool(kind, parent, template)
    local pool = { active = {}, free = {}, parent = parent }
    function pool:Acquire()
      local f = table.remove(self.free)
      local new = false
      if not f then
        local make = self.createFunc or self.creationFunc
        f = make and make(self) or CreateFrame(kind or "Frame", nil, self.parent, template)
        new = true
      end
      self.active[f] = true
      return f, new
    end
    function pool:Release(f)
      if not self.active[f] then return false end
      self.active[f] = nil
      local reset = self.resetFunc or self.resetterFunc
      if reset then reset(self, f) end
      self.free[#self.free + 1] = f
      return true
    end
    function pool:ReleaseAll() for f in pairs(self.active) do self:Release(f) end end
    function pool:EnumerateActive() return pairs(self.active) end
    function pool:GetNumActive() local n = 0 for _ in pairs(self.active) do n = n + 1 end return n end
    return pool
  end
  function CreateFramePool(kind, parent, template) return Pool(kind, parent, template) end
  function CreateUnsecuredRegionPoolInstance(template) return Pool("Frame", nil, nil) end
end
-- (the game's map canvas mixins, as HereBeDragons-Pins takes them: tables of methods here)
MapCanvasDataProviderMixin = MapCanvasDataProviderMixin or { GetMap = function(self) return self.owningMap end,
  OnAdded = function(self, map) self.owningMap = map end, OnRemoved = function() end, RemoveAllData = function() end,
  RefreshAllData = function() end, OnShow = function() end, OnHide = function() end, OnMapChanged = function() end }
MapCanvasPinMixin = MapCanvasPinMixin or { OnLoad = function() end, OnAcquired = function() end, OnReleased = function() end,
  SetPosition = function() end, UseFrameLevelType = function() end, GetMap = function(self) return self.owningMap end }
function CreateAndInitFromMixin(mixin, ...) local o = CreateFromMixins(mixin); o:Init(...); return o end
-- the game's anchors (Blizzard_SharedXMLBase/AnchorUtil.lua, as it writes them): a point kept to be set on a region
AnchorMixin = {}
function AnchorMixin:Init(point, relativeTo, relativePoint, x, y) self:Set(point, relativeTo, relativePoint, x, y) end
function AnchorMixin:Set(point, relativeTo, relativePoint, x, y)
  self.point = point; self.relativeTo = relativeTo; self.relativePoint = relativePoint; self.x = x; self.y = y
end
function AnchorMixin:SetRelativeTo(relativeTo) self.relativeTo = relativeTo end
function AnchorMixin:SetOffsets(x, y) self.x = x; self.y = y end
function AnchorMixin:SetFromPoint(region, pointIndex) self:Set(region:GetPoint(pointIndex)) end
function AnchorMixin:Get()
  return self.point or "TOPLEFT", self.relativeTo, self.relativePoint or "TOPLEFT", self.x or 0, self.y or 0
end
function AnchorMixin:GetRelativeTo() return self.relativeTo end
function AnchorMixin:SetPoint(region, clearAllPoints)
  if clearAllPoints then region:ClearAllPoints() end
  region:SetPoint(self:Get())
end
function AnchorMixin:SetPointWithExtraOffset(region, clearAllPoints, extraOffsetX, extraOffsetY)
  if clearAllPoints then region:ClearAllPoints() end
  local point, relativeTo, relativePoint, x, y = self:Get()
  region:SetPoint(point, relativeTo, relativePoint, x + extraOffsetX, y + extraOffsetY)
end
function CreateAnchor(point, relativeTo, relativePoint, x, y)
  return CreateAndInitFromMixin(AnchorMixin, point, relativeTo, relativePoint or point, x or 0, y or 0)
end
AnchorUtil = rawget(_G, "AnchorUtil") or {}
AnchorUtil.CreateAnchor = function(...) return CreateAndInitFromMixin(AnchorMixin, ...) end
function AnchorUtil.CreateAnchorFromPoint(region, pointIndex)
  local anchor = AnchorUtil.CreateAnchor()
  anchor:SetFromPoint(region, pointIndex)
  return anchor
end
-- The game's Lua helpers (Blizzard_SharedXML: TableUtil, MathUtil, ColorUtil, Tooltip, UIParent's panels), as it
-- writes them
function CopyTable(t, shallow)
  local copy = {}
  for k, v in pairs(t) do
    if type(v) == "table" and not shallow then copy[k] = CopyTable(v) else copy[k] = v end
  end
  return copy
end
function tInvert(t) local inv = {}; for k, v in pairs(t) do inv[v] = k end; return inv end
function tContains(t, v) for i = 1, #t do if t[i] == v then return true end end return false end
function tIndexOf(t, v) for i = 1, #t do if t[i] == v then return i end end end
function tDeleteItem(t, v)
  local n = 0
  for i = #t, 1, -1 do if t[i] == v then table.remove(t, i); n = n + 1 end end
  return n
end
function tAppendAll(t, add) for _, v in ipairs(add) do t[#t + 1] = v end end
function tUnorderedRemove(t, i) t[i] = t[#t]; t[#t] = nil end
function Round(v) if v < 0 then return math.ceil(v - .5) end return math.floor(v + .5) end
function Clamp(v, lo, hi) if v > hi then return hi elseif v < lo then return lo end return v end
function Saturate(v) return Clamp(v, 0, 1) end
function Lerp(a, b, t) return a + (b - a) * t end
-- (TableUtil.lua and FunctionUtil.lua, as the game writes them)
function GetOrCreateTableEntry(t, key, defaultValue)
  local v = t[key]
  local isNew = v == nil
  if isNew then if defaultValue ~= nil then v = defaultValue else v = {} end t[key] = v end
  return v, isNew
end
function GetKeysArray(t) local keys = {} for k in pairs(t) do keys[#keys + 1] = k end return keys end
function GetValuesArray(t) local values = {} for _, v in pairs(t) do values[#values + 1] = v end return values end
function CountTable(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
function TableIsEmpty(t) return next(t) == nil end
-- (a function with its first arguments given: the later ones passed on after them; the flat one drops them)
function GenerateClosure(f, ...)
  local n, args = select("#", ...), { ... }
  return function(...)
    local all = { unpack(args, 1, n) }
    local m = select("#", ...)
    for i = 1, m do all[n + i] = select(i, ...) end
    return f(unpack(all, 1, n + m))
  end
end
function GenerateFlatClosure(f, ...)
  local n, args = select("#", ...), { ... }
  return function() return f(unpack(args, 1, n)) end
end
function ApproximatelyEqual(v1, v2, epsilon) return math.abs(v1 - v2) < (epsilon or MATH_EPSILON or 0.000001) end
-- the frame's time in seconds (the game's GetTickTime(): a tick of the mock's tickers, M.Tick, is one 60th)
function GetTickTime() return M.tickTime or (1 / 60) end
-- The game's interpolators (Blizzard_SharedXML/Interpolator.lua, as it writes them): a value moved over a time by a
-- ticker, each step given to a setter
InterpolatorUtil = {}
function InterpolatorUtil.InterpolateLinear(v1, v2, t) return (v1 * (1 - t)) + (v2 * t) end
function InterpolatorUtil.InterpolateEaseOut(v1, v2, t)
  local y = math.sin(t * (math.pi * .5))
  return (v1 * (1 - y)) + (v2 * y)
end
InterpolatorMixin = {}
function InterpolatorMixin:Interpolate(v1, v2, time, setter, finished)
  if self.interpolateTo and ApproximatelyEqual(v1, v2) then return end
  self.interpolateTo = v2
  if self.timer then self.timer:Cancel(); self.timer = nil end
  time = math.max(0, time)
  local elapsed = 0
  local interpolate = function()
    elapsed = elapsed + GetTickTime()
    local u = (time > 0) and Saturate(elapsed / time) or 1
    setter(self.interpolateFunc(v1, v2, u))
    if u >= 1 then
      if finished then finished() end
      self:Cancel()
      return false
    end
    return true
  end
  local continue = interpolate()
  if continue then self.timer = C_Timer.NewTicker(0, interpolate) end
end
function InterpolatorMixin:GetInterpolateTo() return self.interpolateTo end
function InterpolatorMixin:Cancel()
  self.interpolateTo = nil
  if self.timer then self.timer:Cancel(); self.timer = nil end
end
function CreateInterpolator(interpolateFunc)
  local interpolator = CreateFromMixins(InterpolatorMixin)
  interpolator.interpolateFunc = interpolateFunc or InterpolatorUtil.InterpolateEaseOut
  return interpolator
end
-- (the client's Lua has these in its math and table libraries: its MathUtil.lua and TableUtil.lua alias them as
-- Clamp, Lerp, PercentageBetween, Round, RoundToSignificantDigits, Saturate, Sign, tIndexOf, tContains, CountTable,
-- TableIsEmpty, tUnorderedRemove, tDeleteItem, GetKeysArray, GetValuesArray)
math.clamp, math.lerp, math.saturate = Clamp, Lerp, Saturate
function math.normalize(v, lo, hi) if lo == hi then return 0 end return (v - lo) / (hi - lo) end
function math.round(v, digits) if digits then local f = 10 ^ digits return Round(v * f) / f end return Round(v) end
function math.sign(v) return v > 0 and 1 or (v < 0 and -1 or 0) end
table.indexof, table.contains, table.removevalue, table.removeunordered = tIndexOf, tContains, tDeleteItem, tUnorderedRemove
function table.isempty(t) return next(t) == nil end
function table.keys(t) local r = {} for k in pairs(t) do r[#r + 1] = k end return r end
function table.values(t) local r = {} for _, v in pairs(t) do r[#r + 1] = v end return r end
PercentageBetween, RoundToSignificantDigits, Sign = math.normalize, math.round, math.sign
CountTable, TableIsEmpty, GetKeysArray, GetValuesArray = table.count, table.isempty, table.keys, table.values
function RGBToColorCode(r, g, b) return string.format("|cff%02x%02x%02x", r * 255, g * 255, b * 255) end
function CreateAtlasMarkup(atlas, width, height, x, y, r, g, b)
  if r then
    return string.format("|A:%s:%d:%d:%d:%d:%d:%d:%d|a", atlas, height or 0, width or 0, x or 0, y or 0, r * 255, g * 255, b * 255)
  end
  return string.format("|A:%s:%d:%d:%d:%d|a", atlas, height or 0, width or 0, x or 0, y or 0)
end
function RunNextFrame(fn) C_Timer.After(0, fn) end
function CreateCounter(start) local n = start or 0; return function() n = n + 1; return n end end
function CreateVector2D(x, y)
  local v = { x = x, y = y }
  function v:GetXY() return self.x, self.y end
  function v:SetXY(a, b) self.x, self.y = a, b end
  return v
end
local function tipColor(c, r, g, b) if type(c) == "table" and c.r then return c.r, c.g, c.b end return r, g, b end
function GameTooltip_SetTitle(tip, text, color, wrap)
  local r, g, b = tipColor(color or HIGHLIGHT_FONT_COLOR, 1, 1, 1)
  tip:SetText(text, r, g, b, 1, wrap ~= false)
end
function GameTooltip_AddNormalLine(tip, text, wrap) local r, g, b = tipColor(NORMAL_FONT_COLOR, 1, .82, 0); tip:AddLine(text, r, g, b, wrap ~= false) end
function GameTooltip_AddHighlightLine(tip, text, wrap) local r, g, b = tipColor(HIGHLIGHT_FONT_COLOR, 1, 1, 1); tip:AddLine(text, r, g, b, wrap ~= false) end
function GameTooltip_AddInstructionLine(tip, text, wrap) local r, g, b = tipColor(GREEN_FONT_COLOR, .1, 1, .1); tip:AddLine(text, r, g, b, wrap ~= false) end
function GameTooltip_AddDisabledLine(tip, text, wrap) local r, g, b = tipColor(DISABLED_FONT_COLOR, .5, .5, .5); tip:AddLine(text, r, g, b, wrap ~= false) end
function GameTooltip_AddErrorLine(tip, text, wrap) local r, g, b = tipColor(RED_FONT_COLOR, 1, .1, .1); tip:AddLine(text, r, g, b, wrap ~= false) end
function GameTooltip_AddBlankLineToTooltip(tip) tip:AddLine(" ") end
function GameTooltip_SetDefaultAnchor(tip, parent)
  tip:SetOwner(parent, "ANCHOR_NONE")
  tip:ClearAllPoints()
  tip:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -13, 64)
end
function ShowUIPanel(f) if f then f:Show() end end
function GetUIPanelLayoutAttribute(f, name) return f and f.GetAttribute and f:GetAttribute("UIPanelLayout-" .. name) end
-- The game's older dropdowns (Blizzard_UIDropDownMenu): a UIDropDownMenuTemplate frame (its text, its button), the
-- entries its initialize function adds (UIDropDownMenu_AddButton), M.DropDownEntries(frame) / M.DropDownPick(frame,
-- text) to read them and click one (its func gets the entry's button: value, arg1, arg2, checked)
M.TEMPLATES.UIDropDownMenuTemplate = function(f)
  f:SetSize(150, 32)
  local n = f:GetName()
  f.Left = f:CreateTexture(n and n .. "Left", "ARTWORK")
  f.Middle = f:CreateTexture(n and n .. "Middle", "ARTWORK")
  f.Right = f:CreateTexture(n and n .. "Right", "ARTWORK")
  f.Text = f:CreateFontString(n and n .. "Text", "ARTWORK", "GameFontHighlightSmall")
  f.Text:SetPoint("RIGHT", f.Right, "RIGHT", -43, 2)
  f.Button = CreateFrame("Button", n and n .. "Button", f)
  f.Button:SetSize(24, 24); f.Button:SetPoint("TOPRIGHT", f.Right, "TOPRIGHT", -16, -18)
  f.Icon = f:CreateTexture(n and n .. "Icon", "ARTWORK")
  if n then _G[n .. "Text"], _G[n .. "Button"] = f.Text, f.Button end
end
local ddBuilding
function UIDropDownMenu_CreateInfo() return {} end
function UIDropDownMenu_AddButton(info, level)
  assert(ddBuilding, "UIDropDownMenu_AddButton outside an initialize function")
  local copy = {}
  for k, v in pairs(info) do copy[k] = v end
  copy.level = level or 1
  table.insert(ddBuilding, copy)
end
function UIDropDownMenu_Initialize(frame, init, displayMode, level, menuList)
  frame.initialize, frame.displayMode, frame.menuList = init, displayMode, menuList
  local list = {}
  ddBuilding = list
  local ok, err = pcall(init, frame, level or 1, menuList)
  ddBuilding = nil
  if not ok then error(err, 0) end
  frame._ddEntries = list
end
function UIDropDownMenu_SetWidth(frame, w, padding) frame:SetWidth(w + (padding or 25) + 25); frame._ddWidth = w end
function UIDropDownMenu_SetText(frame, text) local t = frame.Text or (frame:GetName() and _G[frame:GetName() .. "Text"]); if t then t:SetText(text) end end
function UIDropDownMenu_GetText(frame) local t = frame.Text or (frame:GetName() and _G[frame:GetName() .. "Text"]); return t and t:GetText() end
function UIDropDownMenu_SetSelectedValue(frame, v) frame.selectedValue = v end
function UIDropDownMenu_GetSelectedValue(frame) return frame.selectedValue end
function UIDropDownMenu_SetSelectedID(frame, id) frame.selectedID = id end
function UIDropDownMenu_GetSelectedID(frame) return frame.selectedID end
function UIDropDownMenu_SetSelectedName(frame, name) frame.selectedName = name end
function UIDropDownMenu_JustifyText(frame, j) if frame.Text then frame.Text:SetJustifyH(j) end end
function UIDropDownMenu_EnableDropDown(frame) frame._ddDisabled = nil end
function UIDropDownMenu_DisableDropDown(frame) frame._ddDisabled = true end
function UIDropDownMenu_SetAnchor(frame, x, y, point, rel, relPoint) frame._ddAnchor = { x, y, point, rel, relPoint } end
function UIDropDownMenu_Refresh(frame) end
function ToggleDropDownMenu(level, value, frame) if frame and frame.initialize then UIDropDownMenu_Initialize(frame, frame.initialize, frame.displayMode, level, frame.menuList) end; M.openDropDown = frame end
function CloseDropDownMenus() M.openDropDown = nil end
function M.DropDownEntries(frame) return frame._ddEntries or {} end
function M.DropDownPick(frame, text)
  for _, e in ipairs(frame._ddEntries or {}) do
    if e.text == text then
      if e.func then e.func({ value = e.value, arg1 = e.arg1, arg2 = e.arg2, checked = e.checked }, e.arg1, e.arg2, e.checked) end
      return e
    end
  end
  error("no dropdown entry " .. tostring(text))
end
-- The game's CallbackRegistryMixin (Blizzard_SharedXML: callbacks by event, each called as fn(owner, ...)) and its
-- EventRegistry, the registry of the UI's own events (Settings.Defaulted...)
CallbackRegistryMixin = {}
function CallbackRegistryMixin:OnLoad() self._callbacks = {} end
function CallbackRegistryMixin:SetUndefinedEventsAllowed(v) self._anyEvent = v end
function CallbackRegistryMixin:GenerateCallbackEvents(events)
  self.Event = self.Event or {}
  for _, e in ipairs(events) do self.Event[e] = e end
end
function CallbackRegistryMixin:RegisterCallback(event, fn, owner, ...)
  assert(type(event) == "string" and type(fn) == "function", "RegisterCallback(event, func, owner)")
  self._callbacks = self._callbacks or {}
  self._callbacks[event] = self._callbacks[event] or {}
  local key = owner == nil and {} or owner
  self._callbacks[event][key] = { fn = fn, owner = owner, args = { n = select("#", ...), ... } }
  return key
end
function CallbackRegistryMixin:RegisterCallbackWithHandle(event, fn, owner, ...)
  local key = self:RegisterCallback(event, fn, owner, ...)
  local registry = self
  return { Unregister = function() registry:UnregisterCallback(event, key) end }
end
function CallbackRegistryMixin:UnregisterCallback(event, owner)
  if self._callbacks and self._callbacks[event] then self._callbacks[event][owner] = nil end
end
function CallbackRegistryMixin:UnregisterEvents(events) for _, e in ipairs(events or {}) do if self._callbacks then self._callbacks[e] = nil end end end
function CallbackRegistryMixin:TriggerEvent(event, ...)
  local list = {}
  for _, cb in pairs(self._callbacks and self._callbacks[event] or {}) do list[#list + 1] = cb end
  for _, cb in ipairs(list) do
    if cb.args.n > 0 then
      local a = {}
      for i = 1, cb.args.n do a[i] = cb.args[i] end
      local n = cb.args.n
      for i = 1, select("#", ...) do a[n + i] = select(i, ...) end
      cb.fn(cb.owner, unpack(a, 1, n + select("#", ...)))
    else
      cb.fn(cb.owner, ...)
    end
  end
end
EventRegistry = CreateFromMixins(CallbackRegistryMixin)
EventRegistry:OnLoad()
-- the game's data providers (forever_scroll.lua, its own code) and this mock's ScrollBox with its views (scroll_mock.lua)
dofile(TOOLS_DIR .. "/forever_scroll.lua")
assert(loadfile(TOOLS_DIR .. "/scroll_mock.lua"))(M)
EventRegistry:SetUndefinedEventsAllowed(true)
function IsControlKeyDown() return M.ctrl == true end
function IsAltKeyDown() return M.alt == true end
function IsMetaKeyDown() return false end
function IsLeftShiftKeyDown() return M.shift == true end
function IsRightShiftKeyDown() return false end
function IsLeftControlKeyDown() return M.ctrl == true end
function IsRightControlKeyDown() return false end
function IsLeftAltKeyDown() return M.alt == true end
function IsRightAltKeyDown() return false end
function IsModifierKeyDown() return IsShiftKeyDown() == true or M.ctrl == true or M.alt == true end
function GetScreenWidth() return (M.ScreenSize()) end
function GetScreenHeight() return select(2, M.ScreenSize()) end
function GetPhysicalScreenSize() return 2560, S.physH or 1359 end
function GetFramerate() return 60 end
function GetNetStats() return 0, 0, 50, 50 end
function GetServerTime() return S.serverTime or (1796256000 + math.floor(GetTime())) end
function GetMoney() return S.money or 0 end
function GetZoneText() return S.zone or "Elwynn Forest" end
function GetRealZoneText() return S.zone or "Elwynn Forest" end
function GetMinimapZoneText() return (S.subzone and S.subzone ~= "") and S.subzone or GetZoneText() end
function IsResting() return S.resting == true end
function IsMounted() return S.mounted == true end
function IsFlying() return S.flying == true end
function IsSwimming() return S.swimming == true end
function IsIndoors() return S.indoors == true end
function IsOutdoors() return S.indoors ~= true end
function GetUnitSpeed() return S.speed or 0, 7, 7, 4.72 end
function GetCoinTextureString(copper)
  local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
  local out = {}
  if g > 0 then out[#out + 1] = g .. "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t" end
  if s > 0 then out[#out + 1] = s .. "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t" end
  if c > 0 or #out == 0 then out[#out + 1] = c .. "|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t" end
  return table.concat(out, " ")
end

-- The game's slider with steppers (MinimalSliderWithSteppersTemplate): callbacks per owner.
MinimalSliderWithSteppersMixin = { Event = { OnValueChanged = "OnValueChanged" }, Label = { Left = 1, Right = 2, Top = 3, Min = 4, Max = 5 } }
M.TEMPLATES.MinimalSliderWithSteppersTemplate = function(f)
  f:SetSize(250, 40)
  f._callbacks = {}
  f.Slider = CreateFrame("Slider", nil, f)
  f.Slider:SetMinMaxValues(0, 1)
  f.Back, f.Forward = CreateFrame("Button", nil, f), CreateFrame("Button", nil, f)
  function f:RegisterCallback(event, fn, owner)
    self._callbacks[event] = self._callbacks[event] or {}
    self._callbacks[event][owner] = fn
  end
  function f:Init(value, minV, maxV, steps)
    self.Slider:SetMinMaxValues(minV, maxV)
    self.Slider:SetValueStep((maxV - minV) / steps)
    self.Slider:SetValue(value)
    self.Slider:SetScript("OnValueChanged", function(_, v)
      for owner, fn in pairs(self._callbacks.OnValueChanged or {}) do fn(owner, v) end
    end)
  end
  function f:SetValue(v) self.Slider:SetValue(v) end
end

-- The game's tagged menus (Blizzard_Menu): descriptions an addon inserts into
-- (Menu.ModifyMenu), each element's initializers giving its size, resetters on release.
HUD_EDIT_MODE_MENU = "Edit Mode"
local Description = {}
Description.__index = Description
local function NewDescription(kind, text, callback)
  return setmetatable({ kind = kind, text = text, callback = callback, initializers = {}, resetters = {}, elements = {} }, Description)
end
function Description:AddInitializer(fn) table.insert(self.initializers, fn) end
function Description:AddResetter(fn) table.insert(self.resetters, fn) end
function Description:SetTooltip(fn) self.tooltip = fn end
function Description:SetEnabled(v) self.enabled = v end
function Description:Insert(d, index)
  if index then table.insert(self.elements, index, d) else table.insert(self.elements, d) end
  return d
end
function Description:EnumerateElementDescriptions() return ipairs(self.elements) end
function Description:CreateButton(text, callback) return self:Insert(NewDescription("button", text, callback)) end
function Description:CreateTitle(text) return self:Insert(NewDescription("title", text)) end
function Description:CreateCheckbox(text, isSelected, setSelected)
  local d = NewDescription("checkbox", text); d.isSelected, d.setSelected = isSelected, setSelected
  return self:Insert(d)
end
function Description:CreateDivider() return self:Insert(NewDescription("divider")) end
function Description:CreateRadio(text, isSelected, setSelected, data)
  local d = NewDescription("radio", text); d.isSelected, d.setSelected, d.data = isSelected, setSelected, data
  return self:Insert(d)
end
Description.CreateHighlightRadio = Description.CreateRadio
function Description:CreateHighlightButton(text, callback) return self:CreateButton(text, callback) end
function Description:CreateRedHighlightButton(text, callback) return self:CreateButton(text, callback) end
function Description:QueueDivider() return self:Insert(NewDescription("divider")) end -- (laid at once: the next element follows it)
MenuUtil.CreateRadio = function(text, isSelected, setSelected, data)
  local d = NewDescription("radio", text); d.isSelected, d.setSelected, d.data = isSelected, setSelected, data
  return d
end
MenuResponse = MenuResponse or { Close = 1, Open = 2, Refresh = 3, CloseAll = 4 }
-- (Blizzard_Menu's variants: the textures of a row's gear and cancel buttons)
MenuVariants = MenuVariants or { GearButtonTexture = "Interface\\WorldMap\\GEAR_64GREY", CancelButtonTexture = "Interface\\Buttons\\UI-StopButton",
  GearButtonAnchor = { "RIGHT" }, GetDefaultContextMenuMixin = function() return {} end }
MenuUtil.CreateFrame = function() return NewDescription("frame") end
-- (MenuUtil's dropdown helpers: a dropdown's whole menu from a list of { text, value })
MenuUtil.CreateRadioMenu = function(dropdown, isSelected, setSelected, ...)
  local list = { ... }
  dropdown:SetupMenu(function(_, root) for _, e in ipairs(list) do root:CreateRadio(e[1], isSelected, setSelected, e[2]) end end)
end
MenuUtil.CreateCheckboxMenu = function(dropdown, isSelected, setSelected, ...)
  local list = { ... }
  dropdown:SetupMenu(function(_, root) for _, e in ipairs(list) do root:CreateCheckbox(e[1], isSelected, setSelected, e[2]) end end)
end
MenuUtil.CreateButtonMenu = function(dropdown, ...)
  local list = { ... }
  dropdown:SetupMenu(function(_, root) for _, e in ipairs(list) do root:CreateButton(e[1], e[2], e[3]) end end)
end
MenuUtil.CreateRootMenuDescription = MenuUtil.CreateRootMenuDescription or function(menuMixin) return NewDescription("root") end
MenuUtil.CreateButton = function(text, callback) return NewDescription("button", text, callback) end
MenuUtil.GetElementText = function(d) return d.text end
MenuUtil.CreateDivider = function() return NewDescription("divider") end
MenuUtil.CreateTitle = function(text) return NewDescription("title", text) end
MenuUtil.CreateCheckbox = function(text, isSelected, setSelected)
  local d = NewDescription("checkbox", text); d.isSelected, d.setSelected = isSelected, setSelected
  return d
end
UNIT_FRAME_DROPDOWN_SUBSECTION_TITLE_OTHER = "Other Options"
ADD_FRIEND = "Add Friend"
M.menuModifiers = {}
Menu = { ModifyMenu = function(tag, fn)
  M.menuModifiers[tag] = M.menuModifiers[tag] or {}
  table.insert(M.menuModifiers[tag], fn)
end }
-- The portrait's menu as the game builds it (its Other Options part), then the addons' changes,
-- then shown: each element gets a frame, sized by its initializers.
function M.OpenUnitMenu(which)
  M.CloseUnitMenu()
  local root = NewDescription("root")
  root:CreateTitle("Lola")
  root:CreateButton("Set Focus")
  root:CreateDivider()
  root:CreateTitle("Other Options")
  root:CreateButton(HUD_EDIT_MODE_MENU)
  root:CreateButton("Voice Chat")
  root:CreateButton("Leave Party")
  for _, fn in ipairs(M.menuModifiers["MENU_UNIT_" .. (which or "SELF")] or {}) do fn(UIParent, root, {}) end
  local shown = { root = root, frames = {} }
  M.menuPool = M.menuPool or {}
  for i, d in ipairs(root.elements) do
    local frame = table.remove(M.menuPool) or CreateFrame("Frame", nil, UIParent)
    frame:SetParent(UIParent)
    frame:Show()
    frame:SetSize(1, 1)
    frame._description = d
    for _, init in ipairs(d.initializers) do
      local w, h = init(frame, d, shown)
      if w and h then frame:SetSize(w, h) end
    end
    shown.frames[i] = frame
  end
  M.unitMenu = shown
  return shown
end
function M.UnitMenuTexts()
  local out = {}
  for i, d in ipairs(M.unitMenu.root.elements) do out[i] = d.text or ("<" .. d.kind .. ">") end
  return out
end
function M.CloseUnitMenu()
  local shown = M.unitMenu
  if not shown then return end
  for _, frame in ipairs(shown.frames) do
    for _, reset in ipairs(frame._description.resetters) do reset(frame) end
    frame:Hide()
    table.insert(M.menuPool, frame) -- reused by the next menu, maybe for another element
  end
  M.unitMenu = nil
end

-- The addon's XML files, read as the game reads them: <Script file> and <Include file> in their order (a path from the
-- XML file's own folder), inline <Script>s, templates (virtual="true") and the frames they make (CreateFrame with
-- inherits), and the frames themselves: name ($parent), parentKey, parentArray, size, anchors, layers (textures, font
-- strings), child frames, scroll child, the button textures, key values, scripts (inline, function=, method=,
-- inherit="prepend"/"append"), OnLoad as the game runs it: a frame's after its children's, once it is whole.
local XML_WIDGETS = { Frame = true, Button = true, CheckButton = true, EditBox = true, ScrollFrame = true, Slider = true,
  StatusBar = true, GameTooltip = true, Cooldown = true, ColorSelect = true }
local XML_ARGS = { OnUpdate = "self, elapsed", OnEvent = "self, event, ...", OnClick = "self, button, down",
  OnMouseUp = "self, button", OnMouseDown = "self, button", OnEnter = "self, motion", OnLeave = "self, motion",
  OnDragStart = "self, button", OnDragStop = "self", OnValueChanged = "self, value, userInput",
  OnTextChanged = "self, userInput", OnCursorChanged = "self, x, y, w, h", OnMouseWheel = "self, delta",
  OnVerticalScroll = "self, offset", OnHorizontalScroll = "self, offset", OnSizeChanged = "self, width, height",
  OnAttributeChanged = "self, name, value", OnChar = "self, text", OnKeyDown = "self, key", OnKeyUp = "self, key",
  OnScrollRangeChanged = "self, xrange, yrange", OnHyperlinkClick = "self, link, text, button",
  OnHyperlinkEnter = "self, link, text", OnHyperlinkLeave = "self, link" }
local function xmlNum(v) return v and tonumber(v) or nil end
local function xmlDims(node) -- <Size x y/> or <Size><AbsDimension x y/></Size>
  local x, y = xmlNum(node.attr.x), xmlNum(node.attr.y)
  for _, c in ipairs(node) do
    if c.tag == "AbsDimension" then x, y = xmlNum(c.attr.x) or x, xmlNum(c.attr.y) or y end
  end
  return x, y
end
local function xmlName(name, parent)
  if name and name:find("$parent", 1, true) then
    name = name:gsub("%$parent", (parent and parent.GetName and parent:GetName()) or "")
  end
  return name
end
local function xmlRelative(spec, parent)
  if not spec then return parent end
  if spec:find("^%$parent") then -- "$parent", "$parent.Key", "$parentName"
    local rest = spec:sub(8)
    if rest == "" then return parent end
    if rest:sub(1, 1) == "." then
      local r = parent
      for key in rest:gmatch("[^%.]+") do r = r and (key == "$parent" and r:GetParent() or r[key]) end
      return r
    end
    return _G[xmlName(spec, parent)]
  end
  return _G[spec]
end
local function xmlAnchors(r, node, parent)
  for _, a in ipairs(node) do
    if a.tag == "Anchor" then
      local x, y = xmlNum(a.attr.x), xmlNum(a.attr.y)
      for _, c in ipairs(a) do if c.tag == "Offset" then local ox, oy = xmlDims(c); x, y = ox or x, oy or y end end
      local rel = a.attr.relativeKey and xmlRelative(a.attr.relativeKey, parent) or xmlRelative(a.attr.relativeTo, parent)
      r:SetPoint(a.attr.point, rel, a.attr.relativePoint or a.attr.point, x or 0, y or 0)
    end
  end
end
local function xmlKey(r, a, parent)
  if a.parentKey and parent then parent[a.parentKey] = r end
  if a.parentArray and parent then
    parent[a.parentArray] = parent[a.parentArray] or {}
    table.insert(parent[a.parentArray], r)
  end
end
local function xmlColor(c) return xmlNum(c.attr.r) or 1, xmlNum(c.attr.g) or 1, xmlNum(c.attr.b) or 1, xmlNum(c.attr.a) or 1 end
-- a font string's font from XML: inherits (a font string template or a font object), font= (a font object or a font
-- file), <FontHeight val> or <FontHeight><AbsValue val/></FontHeight>, outline=, <Color>, <Shadow>, justifyH/V
M.xmlFontTemplates = {}
local XML_OUTLINE = { NORMAL = "OUTLINE", THICK = "THICKOUTLINE" }
local function xmlFontApply(r, node)
  local a = node.attr
  for t in (a.inherits or ""):gmatch("[^,%s]+") do
    if M.xmlFontTemplates[t] then xmlFontApply(r, M.xmlFontTemplates[t])
    elseif M.FontObject(t) then r:SetFontObject(t)
    else error("unknown font string template: " .. t) end
  end
  local height
  for _, c in ipairs(node) do
    if c.tag == "FontHeight" then
      height = xmlNum(c.attr.val) or height
      for _, d in ipairs(c) do if d.tag == "AbsValue" then height = xmlNum(d.attr.val) or height end end
    end
  end
  local flags = XML_OUTLINE[a.outline] or (a.outline and a.outline ~= "NONE" and error("bad outline: " .. a.outline)) or nil
  if a.monochrome == "true" then flags = (flags and flags .. ", " or "") .. "MONOCHROME" end
  if a.font and M.FontObject(a.font) then
    r:SetFontObject(a.font)
  elseif a.font then
    r:SetFont(a.font, height or 12, flags or "")
  end
  if r._font and (height or flags) and not (a.font and not M.FontObject(a.font)) then
    r._font = { r._font[1], height or r._font[2], flags or r._font[3] }
  end
  if a.justifyH then r:SetJustifyH(a.justifyH) end
  if a.justifyV then r:SetJustifyV(a.justifyV) end
  for _, c in ipairs(node) do
    if c.tag == "Color" then r:SetTextColor(xmlColor(c))
    elseif c.tag == "Shadow" then
      for _, d in ipairs(c) do
        if d.tag == "Offset" then r:SetShadowOffset(xmlDims(d))
        elseif d.tag == "Color" then r:SetShadowColor(xmlColor(d)) end
      end
    end
  end
end
M.XmlFontApply = xmlFontApply
M.xmlTextureTemplates = {}
-- a texture's or font string's own part from XML (its templates' first): file, atlas, size, anchors, colour, coords
local function xmlRegionBody(r, node, f)
  local a = node.attr
  local templates = node.tag == "Texture" and M.xmlTextureTemplates or M.xmlFontTemplates
  for t in (a.inherits or ""):gmatch("[^,%s]+") do
    if templates[t] then xmlRegionBody(r, templates[t], f)
    elseif node.tag == "Texture" then error("unknown texture template: " .. t) end
  end
  if node.tag == "Texture" then
    if a.file then r:SetTexture(a.file) end
    if a.atlas and r.SetAtlas then r:SetAtlas(a.atlas, a.useAtlasSize == "true") end
    if a.alphaMode then r:SetBlendMode(a.alphaMode) end
  end
  if a.alpha then r:SetAlpha(tonumber(a.alpha)) end
  if a.hidden == "true" then r:Hide() end
  if a.setAllPoints == "true" then r:SetAllPoints(f) end
  for _, c in ipairs(node) do
    if c.tag == "Size" then local w, h = xmlDims(c); if w then r:SetWidth(w) end; if h then r:SetHeight(h) end
    elseif c.tag == "Anchors" then xmlAnchors(r, c, f)
    elseif c.tag == "Color" then
      if node.tag == "Texture" then r:SetColorTexture(xmlColor(c)) end
    elseif c.tag == "TexCoords" then
      r:SetTexCoord(xmlNum(c.attr.left) or 0, xmlNum(c.attr.right) or 1, xmlNum(c.attr.top) or 0, xmlNum(c.attr.bottom) or 1)
    end
  end
end
local function xmlRegion(f, node, layer)
  local a = node.attr
  local name = xmlName(a.name, f)
  local r
  if node.tag == "Texture" then
    r = f:CreateTexture(name, layer)
  elseif node.tag == "FontString" then
    r = f:CreateFontString(name, layer)
    xmlFontApply(r, node)
  else
    return
  end
  r._name = name
  if name then _G[name] = r end
  xmlKey(r, a, f)
  xmlRegionBody(r, node, f)
  if node.tag == "FontString" and a.text then r:SetText(_G[a.text] or a.text) end
  return r
end
local XmlFrame
local function xmlScript(f, h, where)
  local fn
  if h.attr["function"] then
    fn = _G[h.attr["function"]]
    if type(fn) ~= "function" then error(where .. ": " .. h.tag .. ' function="' .. h.attr["function"] .. '" is no function') end
  elseif h.attr.method then
    local m = h.attr.method
    fn = function(self, ...) return self[m](self, ...) end
  elseif h.text and h.text:find("%S") then
    local src = "return function(" .. (XML_ARGS[h.tag] or "self, ...") .. ")\n" .. h.text .. "\nend"
    fn = assert(loadstring(src, "=" .. where .. ":" .. h.tag))()
  end
  if not fn then return end
  local old = f:GetScript(h.tag)
  if old and h.attr.inherit == "prepend" then
    local new = fn; fn = function(...) new(...); return old(...) end
  elseif old and h.attr.inherit == "append" then
    local new = fn; fn = function(...) old(...); return new(...) end
  end
  f:SetScript(h.tag, fn)
end
local XML_BUTTON_TEXTURES = { NormalTexture = "SetNormalTexture", PushedTexture = "SetPushedTexture",
  HighlightTexture = "SetHighlightTexture", DisabledTexture = "SetDisabledTexture", CheckedTexture = "SetCheckedTexture",
  DisabledCheckedTexture = "SetDisabledCheckedTexture", ThumbTexture = "SetThumbTexture" }
local function xmlApply(f, node, where)
  local a = node.attr
  if a.hidden == "true" then f._shown = false end
  if a.setAllPoints == "true" then f:SetAllPoints(f:GetParent()) end
  if a.frameStrata then f:SetFrameStrata(a.frameStrata) end
  if a.enableMouse == "true" then f:EnableMouse(true) end
  if a.movable == "true" then f:SetMovable(true) end
  if a.toplevel == "true" then f:SetToplevel(true) end
  if a.clampedToScreen == "true" then f:SetClampedToScreen(true) end
  if a.id then f:SetID(tonumber(a.id)) end
  if a.autoFocus and f.SetAutoFocus then f:SetAutoFocus(a.autoFocus == "true") end
  if a.multiLine == "true" and f.SetMultiLine then f:SetMultiLine(true) end
  if a.letters and f.SetMaxLetters then f:SetMaxLetters(tonumber(a.letters)) end
  if a.font and f.SetFontObject then f:SetFontObject(a.font) end
  for _, c in ipairs(node) do
    local t = c.tag
    if t == "Size" then local w, h = xmlDims(c); if w then f:SetWidth(w) end; if h then f:SetHeight(h) end
    elseif t == "Anchors" then xmlAnchors(f, c, f:GetParent())
    elseif t == "Layers" then
      for _, layer in ipairs(c) do
        for _, r in ipairs(layer) do xmlRegion(f, r, layer.attr.level or "ARTWORK") end
      end
    elseif t == "Frames" then
      for _, k in ipairs(c) do if XML_WIDGETS[k.tag] then XmlFrame(k, f, where) end end
    elseif t == "ScrollChild" then
      for _, k in ipairs(c) do if XML_WIDGETS[k.tag] then f:SetScrollChild(XmlFrame(k, f, where)) end end
    elseif t == "Scripts" then
      for _, h in ipairs(c) do xmlScript(f, h, where) end
    elseif t == "KeyValues" then
      for _, kv in ipairs(c) do
        local v, ty = kv.attr.value, kv.attr.type
        if ty == "number" then v = tonumber(v) elseif ty == "boolean" then v = v == "true" elseif ty == "global" then v = _G[v] end
        f[kv.attr.key] = v
      end
    elseif XML_BUTTON_TEXTURES[t] then
      local tex = xmlRegion(f, { tag = "Texture", attr = c.attr, unpack(c) }, "ARTWORK")
      if tex and f[XML_BUTTON_TEXTURES[t]] then f[XML_BUTTON_TEXTURES[t]](f, tex) end
    elseif t == "HitRectInsets" then
      local i = c.attr
      for _, d in ipairs(c) do if d.tag == "AbsInset" then i = d.attr end end
      f:SetHitRectInsets(xmlNum(i.left) or 0, xmlNum(i.right) or 0, xmlNum(i.top) or 0, xmlNum(i.bottom) or 0)
    end
  end
end
local function xmlInherit(f, inherits)
  for t in (inherits or ""):gmatch("[^,%s]+") do
    if t == "BackdropTemplate" then
      M.Backdrop(f)
    elseif M.TEMPLATES[t] then
      M.TEMPLATES[t](f)
    elseif not (M.gameTemplates and M.gameTemplates[t]) then
      error("unknown template: " .. t)
    end
  end
  if M.ApplyGameTemplates then local parts = {}; for t in (inherits or ""):gmatch("[^,%s]+") do parts[#parts + 1] = t end; M.ApplyGameTemplates(f, parts) end
end
M.xmlTemplates = {}
XmlFrame = function(node, parent, where)
  local a = node.attr
  if a.virtual == "true" then
    M.xmlTemplates[a.name] = node
    M.TEMPLATES[a.name] = function(f)
      xmlInherit(f, a.inherits)
      xmlApply(f, node, where)
    end
    return
  end
  if a.parent then parent = _G[a.parent] end
  local f = CreateFrame(node.tag, xmlName(a.name, parent), parent)
  xmlKey(f, a, parent)
  M.xmlBuilding = (M.xmlBuilding or 0) + 1
  xmlInherit(f, a.inherits)
  xmlApply(f, node, where)
  M.xmlBuilding = M.xmlBuilding - 1
  local onLoad = f:GetScript("OnLoad")
  if onLoad then onLoad(f) end
  return f
end
-- the templates' OnLoad, for a frame CreateFrame makes from one (the game runs it once the frame is made)
M.xmlOnLoad = function(f) if not M.xmlBuilding or M.xmlBuilding == 0 then local fn = f:GetScript("OnLoad"); if fn then fn(f) end end end
local function xmlLua(dir, rel, addonName, ns)
  local f = assert(io.open(dir .. "/" .. rel:gsub("\\", "/"), "rb"), "no such file: " .. rel)
  local chunk = assert(loadstring(f:read("*a"), "@" .. rel:gsub("/", "\\"))); f:close()
  chunk(addonName, ns)
end
function M.LoadXml(dir, rel, addonName, ns, skip)
  rel = rel:gsub("/", "\\")
  if skip and skip(rel) then return end
  local root = XMLTREE(dir .. "/" .. rel:gsub("\\", "/"))
  if not root then error("no such XML file: " .. rel) end
  local base = rel:match("^(.*)\\[^\\]*$")
  local function here(file) return (base and base .. "\\" or "") .. file:gsub("/", "\\") end
  for _, node in ipairs(root) do
    if node.tag == "Script" then
      if node.attr.file then
        if not (skip and skip(here(node.attr.file))) then xmlLua(dir, here(node.attr.file), addonName, ns) end
      elseif node.text:find("%S") then
        assert(loadstring(node.text, "=" .. rel))()
      end
    elseif node.tag == "Include" then
      M.LoadXml(dir, here(node.attr.file), addonName, ns, skip)
    elseif XML_WIDGETS[node.tag] then
      XmlFrame(node, nil, rel)
    elseif node.tag == "FontString" and node.attr.virtual == "true" then
      M.xmlFontTemplates[node.attr.name] = node
    elseif node.tag == "Texture" and node.attr.virtual == "true" then
      M.xmlTextureTemplates[node.attr.name] = node
    elseif node.tag == "Font" then
      local fo = CreateFont(node.attr.name)
      for t in (node.attr.inherits or ""):gmatch("[^,%s]+") do fo:CopyFontObject(t) end
      local h
      for _, c in ipairs(node) do
        if c.tag == "FontHeight" then
          h = xmlNum(c.attr.val) or h
          for _, d in ipairs(c) do if d.tag == "AbsValue" then h = xmlNum(d.attr.val) or h end end
        elseif c.tag == "Color" then fo:SetTextColor(xmlColor(c)) end
      end
      if node.attr.font then fo:SetFont(node.attr.font, h or 12, XML_OUTLINE[node.attr.outline] or "") end
    else
      error(rel .. ": <" .. node.tag .. "> at the top of the file, unknown to this mock")
    end
  end
end

-- another addon (its own toc and name): ClassicFriendsList
function M.LoadAddonAs(dir, tocName, addonName, ns)
  local toc = assert(io.open(dir .. "/" .. tocName, "rb")):read("*a")
  local a = M.AddOn(addonName, { loading = true, ns = ns })
  readToc(a, toc)
  for file in toc:gmatch("[^\r\n]+") do
    file = file:match("^%s*(.-)%s*$")
    if not file:match("^#") and file:match("%.lua$") then
      local f = assert(io.open(dir .. "/" .. file:gsub("\\", "/"), "rb"))
      local chunk = assert(loadstring(f:read("*a"), "@" .. file)); f:close()
      chunk(addonName, ns)
    elseif not file:match("^#") and file:match("%.xml$") then
      M.LoadXml(dir, file, addonName, ns)
    end
  end
  a.loading, a.loaded = nil, true
end
-- A new session of the game: a /reload (reload true) or the next login. The logout first (PLAYER_LOGOUT: the addon
-- saves), its saved variables (its .toc's) written and read back as the game does (copies: no table kept), the last
-- load's frames gone (M.Stale), its timers too; the addon loaded again, then ADDON_LOADED, PLAYER_LOGIN and
-- PLAYER_ENTERING_WORLD (isInitialLogin, isReloadingUi). change(saved): edits the files in between. Returns its table.
local function Copy(v, seen)
  if type(v) ~= "table" then return v end
  seen = seen or {}
  if seen[v] then return seen[v] end
  local t = {}
  seen[v] = t
  for k, x in pairs(v) do t[Copy(k, seen)] = Copy(x, seen) end
  return t
end
function M.NewSession(dir, reload, change)
  M.Fire("PLAYER_LOGOUT")
  local toc = assert(io.open(dir .. "/ClaraComboPoints.toc", "rb")):read("*a")
  local names = {}
  for field in toc:gmatch("##%s*SavedVariables[%w]*:%s*([^\r\n]*)") do
    for name in field:gmatch("[%w_]+") do names[#names + 1] = name end
  end
  local saved = {}
  for _, name in ipairs(names) do saved[name] = Copy(rawget(_G, name)) end
  if change then change(saved) end
  M.timers = {}
  for _, name in ipairs(names) do rawset(_G, name, saved[name]) end
  local ns = {}
  M.LoadAddon(dir, ns)
  M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
  M.Fire("PLAYER_ENTERING_WORLD", not reload, reload and true or false)
  return ns
end
-- (the built-in Clique needs its libraries, loaded by XML, which this mock does not read: its files are left out unless
-- a test asks for them, M.withClique, and loads those libraries itself)
-- A load of the addons' code: the first, or again after a /reload, which starts the game's Lua afresh: its libraries
-- (LibStub's) are made again, the addons registered with them (AceAddon) too; only the saved variables, kept by the
-- test, carry over
local function NewLoad()
  M.addonLoads = (M.addonLoads or 0) + 1
  if M.addonLoads > 1 then
    rawset(_G, "LibStub", nil)
    -- (the fonts it made, CreateFont's named globals, are gone too: the game makes them again)
    for name in pairs(M.madeFonts or {}) do rawset(_G, name, nil) end
    M.madeFonts = {}
    -- (the game's load-on-demand addons loaded since are not, until something loads them again; their frames, made
    -- here once, stay)
    for name in pairs(M.lodLoaded or {}) do M.gameAddons[name] = false end
    M.lodLoaded = {}
  end
end
-- A new session of a standalone addon (tocName in dir, loaded as addonName): its own /reload (reload true) or next
-- login, as M.NewSession does for Clara: the logout, its saved variables (its .toc's) written and read back as copies,
-- the last load's frames and timers gone, the addon loaded again, then its ADDON_LOADED. made(): what the other addons
-- make once it is loaded (their minimap buttons...); then PLAYER_LOGIN and PLAYER_ENTERING_WORLD.
function M.NewSessionAs(dir, tocName, addonName, reload, made)
  M.Fire("PLAYER_LOGOUT")
  local toc = assert(io.open(dir .. "/" .. tocName, "rb")):read("*a")
  local names = {}
  for field in toc:gmatch("##%s*SavedVariables[%w]*:%s*([^\r\n]*)") do
    for name in field:gmatch("[%w_]+") do names[#names + 1] = name end
  end
  local saved = {}
  for _, name in ipairs(names) do saved[name] = Copy(rawget(_G, name)) end
  M.timers = {}
  for _, name in ipairs(names) do rawset(_G, name, saved[name]) end
  NewLoad()
  local ns = {}
  M.LoadAddonAs(dir, tocName, addonName, ns)
  M.Fire("ADDON_LOADED", addonName)
  if made then made() end
  M.Fire("PLAYER_LOGIN")
  M.Fire("PLAYER_ENTERING_WORLD", not reload, reload and true or false)
  return ns
end
function M.LoadAddon(dir, ns)
  NewLoad()
  -- (and the module off, unless asked: its newer AceDB is not loaded for the other modules' tests either)
  local db = rawget(_G, "ClaraComboPointsDB")
  local cliqueOff = not M.withClique and not (type(db) == "table" and type(db.qol) == "table" and db.qol.clique ~= nil)
  if cliqueOff then
    if type(db) ~= "table" then db = {}; ClaraComboPointsDB = db end
    db.qol = type(db.qol) == "table" and db.qol or {}
    db.qol.clique = false
  end
  local toc = assert(io.open(dir .. "/ClaraComboPoints.toc", "rb")):read("*a")
  local a = M.AddOn("ClaraComboPoints", { loading = true, ns = ns })
  readToc(a, toc)
  local function skip(file) return not M.withClique and file:find("Modules\\Clique\\", 1, true) ~= nil end
  for file in toc:gmatch("[^\r\n]+") do
    file = file:match("^%s*(.-)%s*$")
    if not file:match("^#") and file:match("%.lua$") and not skip(file) then
      local f = assert(io.open(dir .. "/" .. file:gsub("\\", "/"), "rb"))
      local chunk = assert(loadstring(f:read("*a"), "@" .. file)); f:close()
      chunk("ClaraComboPoints", ns)
    elseif not file:match("^#") and file:match("%.xml$") and not M.noXml then
      M.LoadXml(dir, file, "ClaraComboPoints", ns, skip)
    end
  end
  a.loading, a.loaded = nil, true
end

-- attributes (secure frames read them)
function classes.Frame:SetAttribute(k, v) self._attrs = self._attrs or {}; self._attrs[k] = v end
function classes.Frame:GetAttribute(k) return self._attrs and self._attrs[k] end
-- In combat the game blocks these on protected frames (secure ones and their parents): the call
-- does nothing and M.blocked records it (a test can then fail on it).
M.blocked = {}
M.blockedAll = {} -- (every one, for the run's report: a test may empty M.blocked)
-- (the run's report names the addon's line that made the call, as BugSack does: the first line of the stack not this
-- mock's nor the client's)
local function caller()
  for line in debug.traceback("", 3):gmatch("[^\n]+") do
    local at = line:match("^%s*([^%[%s][^:]*:%d+):")
    if at then return at end
  end
end
function M.Block(what)
  table.insert(M.blocked, what)
  local at = caller()
  table.insert(M.blockedAll, at and (what .. " (" .. at .. ")") or what)
end
-- an action the game forbids an addon at any time (ADDON_ACTION_FORBIDDEN): nothing done, BugSack shows it
M.forbidden = {}
function M.Forbid(what) table.insert(M.forbidden, what) end
local function Guarded(c, name)
  local fn = rawget(c, name)
  if not fn then return end
  c[name] = function(self, ...)
    if M.Locked() and (self._secure or self._protected) then
      M.Block(name .. " on " .. tostring(self._name or self._kind))
      return
    end
    return fn(self, ...)
  end
end
for _, n in ipairs({ "SetPoint", "ClearAllPoints", "SetSize", "SetShown", "Show", "Hide", "SetAllPoints", "SetWidth", "SetHeight" }) do Guarded(classes.Region, n) end
for _, n in ipairs({ "Show", "Hide", "SetScale", "SetAttribute", "SetShown", "SetFrameLevel", "EnableMouse", "SetParent" }) do Guarded(classes.Frame, n) end
-- (SetPassThroughButtons: protected for every frame in a fight, as the game's documentation has it; the mouse buttons a
-- frame lets through to the one under it, M.PassesThrough)
function classes.Frame:SetPassThroughButtons(...)
  if M.Locked() then M.Block("SetPassThroughButtons on " .. tostring(self._name or self._kind)); return end
  self._passThrough = {}
  for i = 1, select("#", ...) do self._passThrough[(select(i, ...))] = true end
end
function M.PassesThrough(f, button) return f._passThrough ~= nil and f._passThrough[button] == true end
-- the engine's override bindings (keys an addon binds over the player's, until it clears them): M.overrideBindings[owner]
-- [key] = its action ("CLICK name:button", "SPELL name", "ITEM name", "MACRO name", or a binding's command); a nil
-- action takes the key's off. In combat the game blocks them (as protected): nothing done, M.blocked records it.
M.overrideBindings = {}
local function Override(what, owner, key, action)
  if M.Locked() then M.Block(what .. " " .. tostring(key)); return end
  local own = M.overrideBindings[owner] or {}
  M.overrideBindings[owner] = own
  own[key] = action
end
local function ButtonName(b) return type(b) == "table" and b.GetName and b:GetName() or b end
function SetOverrideBinding(owner, _, key, command) Override("SetOverrideBinding", owner, key, command) end
function SetOverrideBindingClick(owner, _, key, button, mouse)
  Override("SetOverrideBindingClick", owner, key, button and ("CLICK " .. tostring(ButtonName(button)) .. ":" .. (mouse or "LeftButton")))
end
function SetOverrideBindingSpell(owner, _, key, spell) Override("SetOverrideBindingSpell", owner, key, spell and ("SPELL " .. spell)) end
function SetOverrideBindingItem(owner, _, key, item) Override("SetOverrideBindingItem", owner, key, item and ("ITEM " .. item)) end
function SetOverrideBindingMacro(owner, _, key, macro) Override("SetOverrideBindingMacro", owner, key, macro and ("MACRO " .. macro)) end
function ClearOverrideBindings(owner)
  if M.Locked() then M.Block("ClearOverrideBindings"); return end
  M.overrideBindings[owner] = nil
end

-- the chat: ChatFrame1, a ScrollingMessageFrame as the game's, keeps its lines as the game does and their texts in
-- M.chat too (what tests read); the game's other chat windows (ChatFrame2-10, NUM_CHAT_WINDOWS) come as the game makes
-- them (below); debugstack returns M.stack, the files of the code that writes (the game's chat by default)
ChatFrame1 = CreateFrame("ScrollingMessageFrame", "ChatFrame1", UIParent)
ChatFrame1:SetFontObject(ChatFontNormal) -- (as the game's ChatFrameMixin:OnLoad)
M.chat = {}
function ChatFrame1:AddMessage(text, ...)
  table.insert(M.chat, text)
  M.classes.ScrollingMessageFrame.AddMessage(self, text, ...)
end
function ChatFrame1:RemoveMessagesByPredicate(pred)
  for i = #M.chat, 1, -1 do if pred(M.chat[i]) then table.remove(M.chat, i) end end
  M.classes.ScrollingMessageFrame.RemoveMessagesByPredicate(self, pred)
end
function ChatFrame1:Clear()
  M.chat = {}
  M.classes.ScrollingMessageFrame.Clear(self)
end
DEFAULT_CHAT_FRAME = ChatFrame1
WorldFrame = CreateFrame("Frame", "WorldFrame")
function debugstack() return M.stack or "[Interface/AddOns/Blizzard_ChatFrameBase/Shared/ChatFrame.lua]:10: in function <...>" end

-- more units (S.units[token] = { name, guid, player, enemy, friend, attackable, dead, level, class, classification,
-- controlled }), beside the target above; the map and the channels (S.map = { id, x, y, name }, S.subzone,
-- S.channels = { name, ... } joined in order; M.joined: the joins asked; M.addonSent: the addon messages)
local function Unit(u) return S.units and S.units[u] end
local oldName, oldGUID, oldExists, oldDead, oldAttack = UnitName, UnitGUID, UnitExists, UnitIsDead, UnitCanAttack
function UnitName(u) local x = Unit(u) if x then return x.name end return oldName(u) end
function UnitGUID(u) local x = Unit(u) if x then return x.guid end return oldGUID(u) end
function UnitExists(u) if Unit(u) then return true end return oldExists(u) end
function UnitIsDead(u) local x = Unit(u) if x then return x.dead or false end return oldDead(u) end
function UnitCanAttack(a, b) local x = Unit(b) if x then return x.attackable or false end return oldAttack(a, b) end
function UnitIsPlayer(u) local x = Unit(u) return x and x.player or false end
function UnitIsEnemy(a, b) local x = Unit(b) return x and x.enemy or false end
function UnitIsFriend(a, b) local x = Unit(b) return x and x.friend or false end
function UnitPlayerControlled(u) local x = Unit(u) return x and (x.player or x.controlled) or false end
function UnitLevel(u) local x = Unit(u) return x and x.level or 60 end
-- the level cap, WoW Forever's (60; S.maxLevel to change it): the documented functions return 0 otherwise, as if every
-- character were past it
function GetMaxPlayerLevel() return S.maxLevel or 60 end
function GetMaxLevelForPlayerExpansion() return S.maxLevel or 60 end
function GetMaxLevelForLatestExpansion() return S.maxLevel or 60 end
function UnitClassification(u) local x = Unit(u) return x and x.classification or "normal" end
function UnitOnTaxi() return S.taxi or false end
function strtrim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
function Ambiguate(name) return (name:gsub("%-.*$", "")) end
function IsInGuild() return S.guild or false end
function GetSubZoneText() return S.subzone or "" end
function FlashClientIcon() M.flashed = (M.flashed or 0) + 1 end
function Screenshot() M.shots = (M.shots or 0) + 1 end
function GetBindingKey(name) return S.bindings and S.bindings[name] end
function GetBindingText(key) return key end
C_Map = C_Map or {}
C_Map.GetBestMapForUnit = function(u) return S.map and S.map.id end
C_Map.GetPlayerMapPosition = function(map, u)
  if not (S.map and S.map.x) then return end
  return { GetXY = function() return S.map.x, S.map.y end }
end
C_Map.GetMapInfo = function(map) return { mapID = map, name = S.map and S.map.name or "Map" } end
C_Map.CanSetUserWaypointOnMap = C_Map.CanSetUserWaypointOnMap or function() return true end
C_Map.SetUserWaypoint = C_Map.SetUserWaypoint or function(point) M.waypoint = point end
-- (a world simple enough for HereBeDragons, GPS Forever's: each map 1000 yards wide and high, its top left at
-- -1000 * id yards west, in instance 0; the player's map its only child map known)
C_Map.GetMapWorldSize = function(id) return 1000, 1000 end
C_Map.GetWorldPosFromMapPos = function(id, v)
  local x, y = v:GetXY()
  return 0, CreateVector2D(1000 * (id or 0) - x * 1000, -(y * 1000))
end
C_Map.GetMapChildrenInfo = C_Map.GetMapChildrenInfo or function() return {} end
C_Map.GetMapGroupID = C_Map.GetMapGroupID or function() return nil end
C_Map.HasUserWaypoint = C_Map.HasUserWaypoint or function() return M.waypoint ~= nil end
C_Map.GetUserWaypoint = C_Map.GetUserWaypoint or function() return M.waypoint end
C_Map.ClearUserWaypoint = C_Map.ClearUserWaypoint or function() M.waypoint = nil end
-- (UiMapPoint: the client's, Blizzard_ObjectAPI, forever_code.lua: { uiMapID, position = a Vector2D, z })
M.joined, M.addonSent = {}, {}
function GetChannelList()
  local out = {}
  for i, name in ipairs(S.channels or {}) do out[#out + 1] = i; out[#out + 1] = name; out[#out + 1] = false end
  return unpack(out)
end
function GetChannelName(name)
  for i, n in ipairs(S.channels or {}) do if n:lower() == tostring(name):lower() then return i, n end end
  return 0
end
function JoinChannelByName(name) table.insert(M.joined, name) end
C_ChatInfo.RegisterAddonMessagePrefix = function(prefix) M.prefixes = M.prefixes or {}; M.prefixes[prefix] = true return true end
C_ChatInfo.SendAddonMessage = function(prefix, text, chatType, target) table.insert(M.addonSent, { prefix, text, chatType, target }) end
local oldSend = C_ChatInfo.SendChatMessage
C_ChatInfo.SendChatMessage = function(text, chatType, lang, target)
  if S.hardware == false and chatType == "CHANNEL" then error("SendChatMessage: hardware event needed") end
  oldSend(text, chatType)
  M.sent[#M.sent][3] = target
end

-- a unit's first name and surname (WoW Forever's names): S.units[token].surname; the player's S.surname ("Rose" for the
-- mock's own "Lola")
function UnitNameUnmodified(u)
  local x = Unit(u)
  if x then return x.name, x.surname end
  local name = UnitName(u)
  if u == "player" then return name, S.surname or (name == "Lola" and "Rose" or nil) end
  return name
end

-- WoW Forever's console variables (C_CVar and the globals over it): the game's defaults for the ones Clara reads, the
-- ones set kept in M.cvars, CVAR_UPDATE as one changes
M.cvarDefaults = { minimapZoom = "0", minimapInsideZoom = "0", rotateMinimap = "0",
  ActionButtonUseKeyDown = "1", CameraKeepCharacterCentered = "1", CameraReduceUnexpectedMovement = "0",
  weatherDensity = "2", RAIDweatherDensity = "2", WeatherDensity = "2", particleDensity = "100",
  Sound_EnableAllSound = "1", Sound_EnableEmoteSounds = "1", Sound_EnableMusic = "1", Sound_MasterVolume = "1.0",
  autoLootDefault = "0", cameraDistanceMaxZoomFactor = "1.9", cameraFov = "90", camerafov = "90",
  cameraPitchMoveSpeed = "90", cameraYawMoveSpeed = "180", cameraZoomSpeed = "20", cameraSmoothStyle = "4", cameraView = "0",
  UnitSurnameOwn = "1", UnitNameOwn = "1",
  colorblindMode = "0", ffxDeath = "1", ffxGlow = "1", ffxNether = "1", gamma = "1.0", gxMaximize = "0",
  screenshotFormat = "jpg", showQuestLevel = "0", statusText = "0", statusTextDisplay = "NUMERIC", synchronizeConfig = "1",
  taintLog = "0", timeMgrUseMilitaryTime = "0", uiscale = "1.0", useuiscale = "0", xpBarText = "0",
  test_cameraDynamicPitch = "0", test_cameraDynamicPitchBaseFovPadDownScale = "0.25", test_cameraDynamicPitchBaseFovPadFlying = "0.75",
  test_cameraDynamicPitchSmartPivotCutoffDist = "10", test_cameraHeadMovementDeadZone = "0.015",
  test_cameraHeadMovementFirstPersonDampRate = "20", test_cameraHeadMovementMovingDampRate = "10",
  test_cameraHeadMovementMovingStrength = "0.5", test_cameraHeadMovementRangeScale = "5", test_cameraHeadMovementStandingDampRate = "10",
  test_cameraHeadMovementStandingStrength = "0.3", test_cameraHeadMovementStrength = "0", test_cameraOverShoulder = "0",
  test_cameraTargetFocusEnemyEnable = "0", test_cameraTargetFocusEnemyStrengthPitch = "0.4", test_cameraTargetFocusEnemyStrengthYaw = "0.5",
  test_cameraTargetFocusInteractEnable = "0", test_cameraTargetFocusInteractStrengthPitch = "0.75", test_cameraTargetFocusInteractStrengthYaw = "1.0",
}
M.cvars = {}
C_CVar = {}
function C_CVar.GetCVar(n) local v = M.cvars[n]; if v == nil then v = M.cvarDefaults[n] end; return v end
function C_CVar.SetCVar(n, v)
  if v == nil then return false end
  if type(v) == "boolean" then v = v and "1" or "0" end
  M.cvars[n] = tostring(v)
  M.Fire("CVAR_UPDATE", n, M.cvars[n])
  return true
end
function C_CVar.GetCVarBool(n) local v = C_CVar.GetCVar(n); if v == nil then return nil end; return v ~= "0" and v ~= "" end
function C_CVar.GetCVarDefault(n) return M.cvarDefaults[n] end
function C_CVar.RegisterCVar(n, v) if M.cvarDefaults[n] == nil then M.cvarDefaults[n] = v ~= nil and tostring(v) or "" end end
GetCVar, SetCVar, GetCVarBool, GetCVarDefault, RegisterCVar = C_CVar.GetCVar, C_CVar.SetCVar, C_CVar.GetCVarBool, C_CVar.GetCVarDefault, C_CVar.RegisterCVar
-- WoW Forever's camera (its zoom, M.cameraZoom; the saved views; its moves, kept in M.cameraMoves)
M.cameraZoom, M.cameraView, M.cameraMoves = 15, 0, {}
function GetCameraZoom() return M.cameraZoom end
function CameraZoomIn(d) M.cameraZoom = math.max(0, M.cameraZoom - (d or 1)) end
function CameraZoomOut(d) M.cameraZoom = math.min(39, M.cameraZoom + (d or 1)) end
function SetView(v) M.cameraView = v end
function SaveView(v) M.cameraSaved = v end
function ResetView(v) M.cameraReset = v end
function GetCameraFOVDefaults() return 90, 90, 1 end
function CameraFollowingOn() end
function CameraFollowingOff() end
for _, dir in ipairs({ "Up", "Down", "Left", "Right", "In", "Out" }) do
  _G["MoveView" .. dir .. "Start"] = function(speed) M.cameraMoves[dir] = speed or 1 end
  _G["MoveView" .. dir .. "Stop"] = function() M.cameraMoves[dir] = nil end
end
-- WoW Forever's collections (the mount journal: the mounts a test gives, S.mounts = { { id, name, spellID, ... } }; its
-- filters; the pet journal's sources)
LE_MOUNT_JOURNAL_FILTER_COLLECTED, LE_MOUNT_JOURNAL_FILTER_NOT_COLLECTED, LE_MOUNT_JOURNAL_FILTER_UNUSABLE = 1, 2, 3
-- (the client's own numbered constants, LE_*: their numbers, not their names)
LE_PARTY_CATEGORY_HOME, LE_PARTY_CATEGORY_INSTANCE = 1, 2
LE_LFG_CATEGORY_LFD, LE_LFG_CATEGORY_LFR, LE_LFG_CATEGORY_RF, LE_LFG_CATEGORY_SCENARIO, LE_LFG_CATEGORY_FLEXRAID = 1, 2, 3, 4, 5
LE_LFG_CATEGORY_WORLDPVP, LE_LFG_CATEGORY_BATTLEFIELD = 6, 7
LE_BATTLE_PET_ALLY, LE_BATTLE_PET_ENEMY = 1, 2
Enum.MountTypeMeta = Enum.MountTypeMeta or { NumValues = 4 }
do
  local filters = { [1] = true, [2] = true, [3] = false }
  local function mounts() return S.mounts or {} end
  C_MountJournal = {
    GetMountIDs = function() local t = {} for i, m in ipairs(mounts()) do t[i] = m.id end return t end,
    GetNumDisplayedMounts = function() return #mounts() end,
    GetDisplayedMountInfo = function(i)
      local m = mounts()[i]
      if m then return m.name, m.spellID, m.icon, m.active == true, true, 0, false, false, nil, false, true, m.id end
    end,
    GetMountInfoByID = function(id)
      for _, m in ipairs(mounts()) do
        if m.id == id then return m.name, m.spellID, m.icon, m.active == true, true, 0, false, false, nil, false, true, m.id end
      end
    end,
    GetCollectedFilterSetting = function(f) return filters[f] == true end,
    SetCollectedFilterSetting = function(f, v) filters[f] = v and true or false end,
    IsSourceChecked = function() return true end, SetSourceFilter = function() end, IsValidSourceFilter = function() return true end,
    IsTypeChecked = function() return true end, SetTypeFilter = function() end, IsValidTypeFilter = function() return true end,
    SetDefaultFilters = function() filters = { [1] = true, [2] = true, [3] = false } end,
  }
end
C_PetJournal = C_PetJournal or {}
C_PetJournal.GetNumPetSources = C_PetJournal.GetNumPetSources or function() return 10 end

-- The game's other globals, as WoW Forever has them, for a name this mock does not set (and a test does not):
--  * a capital name: a number its UI code sets (forever_index.lua: its numbers, or the sums it makes of them), a
--    colour for its *_COLOR tables, a global string (forever_globalstrings.lua: its text; else, for a name its code
--    knows, the name itself), else nil and noted in M.unknownCaps, as for a name the game does not have;
--  * a C_ namespace or a global function its API documentation has (fullenv/apidoc.lua): its documented returns;
--    a namespace this mock sets keeps its own functions, the documented ones it lacks are added the same way;
--  * a global function the game's UI code makes as it loads (forever_frames.lua): counts its calls (M.fxCalls);
--  * a frame, texture or font string the game's UI makes as it starts (forever_frames.lua: its XML and the frames its
--    code makes, for WoW Forever): made the first time it is read, of its type, on its parent (made the same way),
--    hidden if its XML hides it, its font if it is a font string; its named children that its parent keys (parentKey)
--    made with it. M.gameFrames: the ones made so.
do
  local IDX = dofile(TOOLS_DIR .. "/forever_index.lua")
  local STRINGS = dofile(TOOLS_DIR .. "/forever_globalstrings.lua")
  local TABLESRC = dofile(TOOLS_DIR .. "/forever_tables.lua")
  -- (the colors of the client's database its code reads: a Color each, NAME_CODE its markup; their values unknown here)
  local DBCOLORS = {}
  for n in TABLESRC.dbcolors:gmatch("%S+") do DBCOLORS[n] = true end
  -- (the plain texts the game's code sets, NAME = "text" outside the global strings: BNET_CLIENT_WOW...)
  local TEXTS = TABLESRC.texts or {}
  TABLESRC = TABLESRC.tables
  M.dbColorsRead = {} -- (the ones read, white here: run.py lists them)
  M.gameTables = {} -- the game's tables made from their source (forever_tables.lua)
  local NAMES = "\n" .. IDX.names .. "\n"
  M.unknownCaps = {}
  M.namedStrings = {} -- the global strings given as their own name (their text unknown here): run.py lists them
  local FX = dofile(TOOLS_DIR .. "/forever_frames.lua")
  local FRAMES = FX.frames
  local KEYED, ALIASES = {}, {} -- a frame's path -> its children's paths that it keys; its fields set to other frames
  for path, d in pairs(FRAMES) do
    if d[6] ~= "" and d[2] ~= "" then KEYED[d[2]] = KEYED[d[2]] or {}; table.insert(KEYED[d[2]], path) end
  end
  for _, a in pairs(FX.aliases) do ALIASES[a[1]] = ALIASES[a[1]] or {}; table.insert(ALIASES[a[1]], a) end
  M.gameFrames = {}
  -- the global functions the game's UI code makes as it loads (forever_frames.lua): one this mock does not write out
  -- does nothing but count its calls (M.fxCalls), as its code is not run here
  local FXFUNCS = {}
  for n in FX.functions:gmatch("[^\n]+") do FXFUNCS[n] = true end
  -- the game's addons: those it loads as it starts (loaded), those it loads on demand (FX.lod: what each brings is
  -- there only once it is loaded: C_AddOns.LoadAddOn, or a test's ADDON_LOADED for it)
  M.gameAddons = {}
  for n in FX.addons:gmatch("[^\n]+") do M.gameAddons[n] = true end
  local LOD = { frames = {}, templates = {}, tables = {}, functions = {}, dialogs = {} }
  for addon, parts in pairs(FX.lod) do
    M.gameAddons[addon] = false
    for kind, names in pairs(parts) do for n in names:gmatch("%S+") do LOD[kind][n] = addon end end
  end
  local function ready(kind, name) local a = LOD[kind][name]; return not a or M.gameAddons[a] == true end
  M.GameReady = ready
  M.fxCalls = {}
  local NATIVES = {}
  for n in FX.natives:gmatch("%S+") do NATIVES[n] = true end
  M.nativeCalls = {}
  -- a game frame's mixins (its templates', then its own): a mixin this mock writes out gives its functions; then each
  -- function the game's mixin has (forever_frames.lua: their names, from its code) that the frame still lacks is there,
  -- doing nothing but counting its calls (M.mixinCalls), as the game's frame has it (its code is not run here)
  M.mixinCalls = {}
  -- (what a mixin's OnLoad does that a test may read: the chat frames' font)
  M.mixinOnLoad = { ChatFrameMixin = function(f) f:SetFontObject(ChatFontNormal) end,
    -- (PartyFrame.lua:20: its pool of member frames, made by its OnLoad; none acquired here, the game's layout not run)
    PartyFrameMixin = function(f)
      if rawget(f, "PartyMemberFramePool") == nil then
        f.PartyMemberFramePool = { EnumerateActive = function() return function() end end, ReleaseAll = function() end,
          GetNumActive = function() return 0 end }
      end
    end,
    -- (TabSystemOwner.lua: a tab owner's tracker, made by its OnLoad, FriendsTabHeader's as the others)
    TabSystemOwnerMixin = function(f) if rawget(f, "internalTabTracker") == nil then TabSystemOwnerMixin.OnLoad(f) end end,
    -- (NineSlicePanelMixin:OnLoad: its layout, its own layoutType or its parent's, lays its border pieces)
    NineSlicePanelMixin = function(f)
      local parent = f.GetParent and f:GetParent()
      local layout = rawget(f, "layoutType") or (type(parent) == "table" and rawget(parent, "layoutType"))
      if layout then NineSliceUtil.ApplyLayoutByName(f, layout) end
    end }
  -- the functions a game template's OnLoad runs (<OnLoad function="X"/>, forever_frames.lua): one written out here does
  -- what the game's does; any other only counts its calls (M.fxCalls), its code not run here
  M.functionOnLoad = {
    -- (SecureHandlers.lua: a secure handler's methods, each calling the game's function of the same work)
    SecureHandler_OnLoad = function(f)
      f.Execute = function(self, body) return SecureHandlerExecute(self, body) end
      f.WrapScript = function(self, frame, script, pre, post) return SecureHandlerWrapScript(frame, script, self, pre, post) end
      f.UnwrapScript = function(self, frame, script) return SecureHandlerUnwrapScript(frame, script) end
      f.SetFrameRef = function(self, id, frame) return SecureHandlerSetFrameRef(self, id, frame) end
    end,
  }
  local STUBS = setmetatable({}, { __mode = "k" }) -- (the empty functions made for a mixin's methods)
  -- (a few of the game's mixin methods as its code writes them, where an empty one would give nil for a value the game
  -- always has: "Mixin:Method" = function)
  M.mixinImpl = M.mixinImpl or {}
  -- PersonalResourceDisplay.lua:586-593
  M.mixinImpl["PersonalResourceDisplayMixin:GetMinimumBarPadding"] = function() return 4 end
  M.mixinImpl["PersonalResourceDisplayMixin:GetBarPadding"] = function(self) return (self.barPadding or 0) + 4 end
  -- EditModeManager.lua:1069 (its layouts, the game's two presets first, as UpdateLayoutInfo leaves them at login)
  M.mixinImpl["EditModeManagerFrameMixin:GetLayouts"] = function(self)
    if self.layoutInfo == nil then
      self.layoutInfo = { activeLayout = 1, layouts = {
        { layoutName = "Modern", layoutType = 0, systems = {} }, { layoutName = "Classic", layoutType = 0, systems = {} } } }
    end
    return self.layoutInfo.layouts
  end
  local function applyMixin(f, name, seen)
    if seen[name] then return end
    seen[name] = true
    local m = FX.mixins[name]
    if m then for par in m[1]:gmatch("[^,]+") do applyMixin(f, par, seen) end end
    local own = rawget(_G, name)
    if type(own) == "table" then -- (as the game mixes them in: a later mixin's function over an earlier one's empty one)
      for k, v in pairs(own) do if type(v) == "function" and (f[k] == nil or STUBS[f[k]]) then f[k] = v end end
    end
    if m then
      for meth in m[2]:gmatch("%S+") do
        if f[meth] == nil and M.mixinImpl[name .. ":" .. meth] then
          f[meth] = M.mixinImpl[name .. ":" .. meth]
        elseif f[meth] == nil then
          local id = name .. ":" .. meth
          local stub = function() M.mixinCalls[id] = (M.mixinCalls[id] or 0) + 1 end
          STUBS[stub] = true
          f[meth] = stub
        end
      end
      if m[3] ~= "" then -- (its callback events: GenerateCallbackEvents gives it .Event, name = name)
        local ev = rawget(f, "Event") or {}
        for e in m[3]:gmatch("%S+") do if ev[e] == nil then ev[e] = e end end
        rawset(f, "Event", ev)
      end
    end
  end
  M.ApplyGameMixin = function(f, name) applyMixin(f, name, {}) end
  local evaluating = {}
  -- (a global table the game's code writes out at the top of a file, built from its source, forever_tables.lua, as
  -- its code makes it, the globals it reads as the mock has them; nil if it has none)
  local function sourceTable(t, k)
    if not TABLESRC[k] or evaluating[k] then return nil end
    evaluating[k] = true
    local v
    local fn = loadstring("return " .. TABLESRC[k])
    if fn then
      setfenv(fn, setmetatable({}, { __index = function(_, name) return t[name] end }))
      local ok, r = pcall(fn)
      if ok and type(r) == "table" then v = r; M.gameTables[k] = true end
    end
    evaluating[k] = nil
    return v
  end
  -- a global table the game's UI code fills as it loads (a mixin, a util: forever_frames.lua), that this mock does
  -- not write out: what its mixins give, then its functions (doing nothing but count their calls) and its .Event
  local function gameTable(t, name)
    local tbl = {}
    rawset(t, name, tbl) -- (made once: a mixin that leads back to it gets it as it is)
    -- (what its code puts in it as it makes it: its source's fields, forever_tables.lua)
    local src = sourceTable(t, name)
    if src then for k, v in pairs(src) do tbl[k] = v end end
    local m = FX.mixins[name]
    for par in m[1]:gmatch("[^,]+") do
      local p = t[par]
      if type(p) == "table" then for k, v in pairs(p) do if tbl[k] == nil then tbl[k] = v end end end
    end
    applyMixin(tbl, name, {})
    return tbl
  end
  -- the game's templates (forever_frames.lua): a frame made from one gets, past what this mock writes out for it, its
  -- children that keys reach that it still lacks (as the game makes them: kind, hidden, their own mixins) and its mixins
  M.gameTemplates = setmetatable({}, { __index = function(_, name)
    if FX.templates[name] and ready("templates", name) then return FX.templates[name] end
  end })
  M.gameFontTemplates = FX.fonttemplates
  M.intrinsics = FX.intrinsics
  local function classFor(kind, depth)
    if M.classes[kind] then return kind end
    for ck in pairs(M.classes) do if type(ck) == "string" and ck:lower() == kind:lower() then return ck end end
    local T = FX.templates[kind] -- (an intrinsic type: what it is made of)
    if T and T[1] ~= kind and (depth or 0) < 10 then return classFor(T[1], (depth or 0) + 1) end
    return "Frame"
  end
  -- (a button's or a slider's own region, as its XML tag: what it is, the setter that makes it the frame's, the field
  -- where this mock keeps it: one already there is kept)
  local REGION_TAGS = {
    NormalTexture = { "Texture", "SetNormalTexture", "_ntex" }, PushedTexture = { "Texture", "SetPushedTexture", "_ptex" },
    DisabledTexture = { "Texture", "SetDisabledTexture", "_dtex" },
    HighlightTexture = { "Texture", "SetHighlightTexture", "_htex" },
    CheckedTexture = { "Texture", "SetCheckedTexture", "_ctex" },
    DisabledCheckedTexture = { "Texture", "SetDisabledCheckedTexture", "_dctex" },
    ThumbTexture = { "Texture", "SetThumbTexture", "_thumb" }, ButtonText = { "FontString", "SetFontString", "_textFS" },
    BarTexture = { "Texture" }, SwipeTexture = { "Texture" }, EdgeTexture = { "Texture" }, BlingTexture = { "Texture" },
  }
  -- (what the XML sets on a frame: its KeyValues, a field it lacks; its button fonts)
  local FONT_SETTERS = { normalFont = "SetNormalFontObject", highlightFont = "SetHighlightFontObject",
                         disabledFont = "SetDisabledFontObject" }
  local function applyProps(f, props)
    if not props then return end
    for k, v in pairs(props) do
      if k:sub(1, 1) == "@" then -- (its place in its parent's list, its id: set as it is made)
      elseif FONT_SETTERS[k] then
        if f[FONT_SETTERS[k]] then f[FONT_SETTERS[k]](f, v) end
      elseif rawget(f, k) == nil then
        if type(v) == "table" then f[k] = _G[v.g] else f[k] = v end
      end
    end
  end
  -- a child of the game's XML: a texture, a font string (its font from its templates), a frame (its mixins); a region
  -- of a button's own is made the button's with its setter. Nil when its parent already has it.
  -- (a child its parent holds only in a list, parentArray: no field of its parent's, "@" and the list's name and place)
  local LISTED = setmetatable({}, { __mode = "k" })
  local function kid(parent, key)
    if key:sub(1, 1) == "@" then return LISTED[parent] and LISTED[parent][key] end
    return rawget(parent, key)
  end
  local function xmlChild(parent, kind, name, inherits, key, mx, props)
    local tag = REGION_TAGS[kind]
    local own = key:sub(1, 1) == "#"
    local listed = key:sub(1, 1) == "@"
    if own then
      if not tag or not tag[2] or not parent[tag[2]] or rawget(parent, tag[3]) ~= nil then return nil end
    elseif key ~= "" and kid(parent, key) ~= nil then
      return nil
    end
    local base = tag and tag[1] or kind
    local c
    if base == "Texture" then
      c = parent:CreateTexture(name)
    elseif base == "FontString" then
      c = parent:CreateFontString(name)
      for tpl in inherits:gmatch("[^,%s]+") do
        if M.xmlFontTemplates and M.xmlFontTemplates[tpl] then M.XmlFontApply(c, M.xmlFontTemplates[tpl]); break end
        tpl = FX.fonttemplates[tpl] or tpl -- (a font string template of the game: its font object)
        if M.gameFonts[tpl] or type(rawget(_G, tpl)) == "table" then c:SetFontObject(tpl); break end
      end
    else
      c = CreateFrame(classFor(kind), name, parent)
      local seen = {}
      for m in mx:gmatch("[^,]+") do applyMixin(c, m, seen) end
      for m in mx:gmatch("[^,]+") do if M.mixinOnLoad[m] then M.mixinOnLoad[m](c) end end
    end
    if listed then LISTED[parent] = LISTED[parent] or {}; LISTED[parent][key] = c
    elseif not own and key ~= "" then parent[key] = c; rawset(c, "_parentKey", key) end
    if tag and tag[2] and parent[tag[2]] then parent[tag[2]](parent, c) end
    local list = props and props["@array"]
    if list then
      if type(rawget(parent, list[1])) ~= "table" then parent[list[1]] = {} end
      parent[list[1]][list[2]] = c
    end
    if props and props["@id"] and c.SetID then c:SetID(props["@id"]) end
    return c
  end
  function M.ApplyGameTemplates(f, parts)
    for _, t in ipairs(parts) do
      local T = M.gameTemplates[t]
      if T then
        -- (a child its XML names "$parent...": named past the nearest named one of the frame and its ancestors, as the
        -- game names it, "MyListScrollBar"; none named, it has no name)
        local named = f
        while named and not (named.GetName and named:GetName()) do named = named.GetParent and named:GetParent() end
        local base = named and named:GetName()
        for _, row in ipairs(T[3]) do
          local rel, kind, hidden, inherits, key, mx, props = row[1], row[2], row[3], row[4], row[5], row[6], row[7]
          local cname = base and row[8] and base .. row[8]:sub(2) or nil
          local parent = f
          local parentRel = rel:match("^(.+)%.[^.]+$")
          if parentRel then for k in parentRel:gmatch("[^.]+") do parent = type(parent) == "table" and kid(parent, k) or nil end end
          if type(parent) == "table" and parent.CreateTexture then
            local c = xmlChild(parent, kind, cname, inherits, key, mx, props)
            if c then
              if hidden then c:Hide() end
              applyProps(c, props)
            end
          end
        end
        local seen = {}
        for m in T[2]:gmatch("[^,]+") do applyMixin(f, m, seen) end
        applyProps(f, T[4])
        for m in T[2]:gmatch("[^,]+") do if M.mixinOnLoad[m] then M.mixinOnLoad[m](f) end end
        for fn in (type(T[5]) == "string" and T[5] or ""):gmatch("[^,]+") do
          if M.functionOnLoad[fn] then M.functionOnLoad[fn](f) else M.fxCalls[fn] = (M.fxCalls[fn] or 0) + 1 end
        end
      end
    end
  end
  local resolve
  -- (a path's frame: a global name read from _G, made there if it is the game's; else its parent's keyed child)
  resolve = function(t, path)
    local parentPath, key = path:match("^(.+)%.([^.]+)$")
    if not parentPath then return t[path] end
    local parent = resolve(t, parentPath)
    return type(parent) == "table" and kid(parent, key) or nil
  end
  local make
  local function makeGame(t, path) -- (a game frame: of no addon's load)
    M.gameBuild = (M.gameBuild or 0) + 1
    local ok, f = pcall(make, t, path)
    M.gameBuild = M.gameBuild - 1
    if not ok then error(f, 0) end
    return f
  end
  make = function(t, path)
    local d = FRAMES[path]
    local kind, parentPath, hidden, base, inherits, key = d[1], d[2], d[3], d[4], d[5], d[6]
    local name = not path:find(".", 1, true) and path or nil
    if name then M.gameFrames[name] = true end -- (made once: a parent that leads back to it is no parent)
    local parent = parentPath ~= "" and resolve(t, parentPath) or nil
    if type(parent) ~= "table" or not parent.CreateTexture then parent = nil end
    local f = xmlChild(parent or UIParent, kind, name, inherits, parent and key or "", d[7], d[8])
    if not f then -- (its parent made it already: that one, under its name too)
      local had = parent and kid(parent, key)
      if name and had ~= nil and rawget(t, name) == nil then rawset(t, name, had) end
      return had
    end
    if name and FX.mixins[name] then applyMixin(f, name, {}) end -- (the functions its code gives the named frame itself)
    if hidden then f:Hide() end
    -- (its own plain key values first, as the game sets them when it makes the frame: its children's OnLoad reads them,
    -- a NineSlice its parent's layoutType)
    for k, v in pairs(d[8] or {}) do
      local tv = type(v)
      if k:sub(1, 1) ~= "@" and not FONT_SETTERS[k] and tv ~= "table" and rawget(f, k) == nil then f[k] = v end
    end
    -- its keyed children, made with it (a named one as a global, the others on it only); then its code's aliases
    for _, child in ipairs(KEYED[path] or {}) do
      if not ready("frames", child) then -- (a load-on-demand addon's, not loaded)
      elseif child:find(".", 1, true) then
        if kid(f, FRAMES[child][6]) == nil then make(t, child) end
      elseif rawget(t, child) == nil then
        local _ = t[child]
      end
    end
    for _, a in ipairs(ALIASES[path] or {}) do
      if rawget(f, a[2]) == nil then f[a[2]] = resolve(t, a[3]) end
    end
    applyProps(f, d[8])
    return f
  end
  local gameFrame = makeGame
  -- a lookup (a function given what to look up, returning a structure: GetFriendInfo(name), GetMapInfo(id)...)
  -- finds nothing in this mock, which has no such data: the client answers nil then, whatever its documentation
  -- says (a table of zeros would say that the friend, the map... exists)
  local function docFunction(name, rets)
    local def = rets[1] and DOC.defs[rets[1][1]]
    local lookup = def and def.kind == "struct"
    return function(...)
      M.docCalls[name] = (M.docCalls[name] or 0) + 1
      if lookup and select("#", ...) > 0 then return nil end
      return DOC.Returns(rets)
    end
  end
  local function docNamespace(ns, t)
    local fns = DOC.namespaces[ns]
    local mt = getmetatable(t)
    if mt then return t end
    return setmetatable(t, { __index = function(nt, fk)
      local rets = fns[fk]
      if rets == nil then return nil end
      local f = docFunction(ns .. "." .. fk, rets)
      rawset(nt, fk, f)
      return f
    end })
  end
  for ns in pairs(DOC.namespaces) do
    local t = rawget(_G, ns)
    if type(t) == "table" then docNamespace(ns, t) end
  end
  M.DocNamespace = docNamespace
  -- Enum and Constants as the game documents them (the ones this mock sets keep their values; the rest are added)
  Enum = Enum or {}
  for name, values in pairs(DOC.Enum) do
    local e = rawget(Enum, name)
    if e == nil then e = {}; Enum[name] = e end
    for k, v in pairs(values) do if e[k] == nil then e[k] = v end end
  end
  Constants = Constants or {}
  for name, values in pairs(DOC.Constants) do
    local c = rawget(Constants, name)
    if c == nil then c = {}; Constants[name] = c end
    for k, v in pairs(values) do if c[k] == nil then c[k] = v end end
  end
  setmetatable(_G, { __index = function(t, k)
    if type(k) ~= "string" then return nil end
    -- (a C_ name all in capitals, C_UI, C_PvP...: an API namespace, below, never a constant)
    if k:match("^[%u_][%u%d_]+$") and #k > 2 and not k:find("^C_") then
      local n = IDX.numbers[k]
      if n == nil and IDX.exprs[k] and not evaluating[k] then
        evaluating[k] = true
        local fn = loadstring("return " .. IDX.exprs[k])
        if fn then
          setfenv(fn, setmetatable({}, { __index = function(_, name) if name == "Constants" then return Constants end return t[name] end }))
          local ok, v = pcall(fn)
          if ok and (type(v) == "number" or type(v) == "string") then n = v end
        end
        evaluating[k] = nil
      end
      if n ~= nil then rawset(t, k, n); return n end
      if IDX.colors[k] and not k:match("S$") then local c = DOC.Color(); rawset(t, k, c); return c end
      if IDX.tables[k] or IDX.colors[k] then
        -- (one the game's code writes out, as it writes it: forever_tables.lua; else an empty table)
        local v = sourceTable(t, k) or {}
        rawset(t, k, v)
        return v
      end
      if TEXTS[k] ~= nil then rawset(t, k, TEXTS[k]); return TEXTS[k] end
      if STRINGS[k] then rawset(t, k, STRINGS[k]); return STRINGS[k] end
      -- (a color of the client's database, Color.lua's: white here, its value unknown; NAME_CODE its markup)
      if DBCOLORS[k] or (k:match("_COLOR$") and NAMES:find("\n" .. k .. "\n", 1, true)) then
        local src = (debug.getinfo(2, "S") or {}).short_src or "?"
        if not src:find("<python>", 1, true) then M.dbColorsRead[k] = src end
        local c = CreateColor(1, 1, 1); rawset(t, k, c); return c
      end
      local base = k:match("^(.+)_CODE$")
      if base and DBCOLORS[base] then local v = t[base]:GenerateHexColorMarkup(); rawset(t, k, v); return v end
      if NAMES:find("\n" .. k .. "\n", 1, true) and not IDX.colors[k] then local src = (debug.getinfo(2, "S") or {}).short_src or "?"; if not src:find("<python>", 1, true) then M.namedStrings[k] = src end; rawset(t, k, k); return k end
      M.unknownCaps[k] = true
      return nil
    end
    if DOC.namespaces[k] then local ns = docNamespace(k, {}); rawset(t, k, ns); return ns end
    if DOC.globals[k] then local f = docFunction(k, DOC.globals[k]); rawset(t, k, f); return f end
    if FXFUNCS[k] and ready("functions", k) then
      local f = function() M.fxCalls[k] = (M.fxCalls[k] or 0) + 1 end
      rawset(t, k, f)
      return f
    end
    if FRAMES[k] and not M.gameFrames[k] and ready("frames", k) then
      local f = gameFrame(t, k)
      if rawget(t, k) == nil then rawset(t, k, f) end
      return rawget(t, k)
    end
    if FX.mixins[k] and not FRAMES[k] and ready("tables", k) then return gameTable(t, k) end
    -- (a table of the game's with no functions of its own: built from its source)
    if TABLESRC[k] and not FRAMES[k] then
      local v = sourceTable(t, k)
      if v then rawset(t, k, v); return v end
    end
    -- (a function of the client's own its code calls, FX.natives, that this mock does not write out and its documentation does not
    -- describe: there, doing nothing but counting its calls (M.nativeCalls); a frame, a table or a function of the
    -- game's code, a load-on-demand addon's among them, is not one)
    if NATIVES[k] and not FRAMES[k] and not FX.mixins[k] and not FXFUNCS[k] and not LOD.frames[k] and not LOD.tables[k]
      and not LOD.functions[k] then
      -- (and giving back what the client gives when there is nothing: a count, 0; a yes or no, false; a key's
      -- action, ""; Battle.net's friends, none of the four counts; anything else, nothing)
      local r = (k == "BNGetNumFriends" and { 0, 0, 0, 0 }) or (k == "GetBindingAction" and { "" })
        or ((k:find("^GetNum") or k:find("^BNGetNum")) and { 0 }) or ((k:find("^Is") or k:find("^Has") or k:find("^Can")) and { false })
        or {}
      local n = #r
      local f = function() M.nativeCalls[k] = (M.nativeCalls[k] or 0) + 1; return unpack(r, 1, n) end
      rawset(t, k, f)
      return f
    end
    return nil
  end })
  -- the game's dialogs (StaticPopupDialogs its code defines, forever_frames.lua) that this mock or a test does not:
  -- their fields as its code sets them (a global's value read as the game reads it); a function of theirs does
  -- nothing but count its calls (M.dialogCalls["WHICH.OnAccept"])
  M.dialogCalls = {}
  local function fillDialogs()
  for which, fields in pairs(FX.dialogs) do
    if rawget(StaticPopupDialogs, which) == nil and ready("dialogs", which) then
      local info = {}
      for k, v in pairs(fields) do
        if type(v) ~= "table" then info[k] = v
        elseif v.g then info[k] = _G[v.g]
        elseif v.f then
          local id = which .. "." .. k
          info[k] = function() M.dialogCalls[id] = (M.dialogCalls[id] or 0) + 1 end
        end
      end
      StaticPopupDialogs[which] = info
    end
  end
  end
  fillDialogs()
  -- the client's own code that this mock runs as it is (forever_code.lua: Blizzard_ObjectAPI's Item, Spell,
  -- ItemLocation..., on the client's API as the mock gives it), in the order the client loads it; its frames the game's
  -- A file run to fill ("fill": the client's TableUtil, FrameUtil...) runs in an environment of its own: what it
  -- defines goes there first; then each global function or table of it this mock does not write out itself goes into
  -- the game's globals (its functions then see the game's globals), a table this mock writes out gets the fields of
  -- the client's it lacks; the mock's own are kept (M.mockOwn: the names the client's code defines that the mock's
  -- own writing gives instead). The file's own locals keep that environment, which reads the game's globals and,
  -- once the file is run, writes there.
  M.gameBuild = (M.gameBuild or 0) + 1
  M.mockOwn = {}
  for _, file in ipairs(dofile(TOOLS_DIR .. "/forever_code.lua")) do
    local fn = assert(loadstring(file[2], "@" .. file[1]))
    local defs, loading = {}, file[3] == "fill"
    if loading then
      setfenv(fn, setmetatable({}, {
        __index = function(_, k) local v = defs[k]; if v == nil then v = _G[k] end; return v end,
        __newindex = function(_, k, v) if loading then defs[k] = v else _G[k] = v end end,
      }))
    end
    local ok, err = pcall(fn)
    if not ok then M.gameBuild = M.gameBuild - 1; error("the client's code " .. file[1] .. ": " .. tostring(err), 0) end
    loading = false
    for k, v in pairs(defs) do
      if type(v) == "function" then setfenv(v, _G) end
      local own = rawget(_G, k)
      if own == nil then
        rawset(_G, k, v)
      elseif type(own) == "table" and type(v) == "table" then
        for f, fv in pairs(v) do
          if rawget(own, f) == nil then
            if type(fv) == "function" then setfenv(fv, _G) end
            own[f] = fv
          end
        end
      elseif own ~= v then
        M.mockOwn[k] = file[1]
      end
    end
  end
  M.gameBuild = M.gameBuild - 1
  -- what the game's OnLoads give some frames of its (their code not run here): AlertFrameMixin:OnLoad its alerts'
  -- subsystems, StatusTrackingBarContainer_OnLoad the XP and reputation bars' list; out of a group, the raid frames
  -- hidden (CompactRaidFrameManager_UpdateContainerVisibility)
  AlertFrame.alertFrameSubSystems = AlertFrame.alertFrameSubSystems or {}
  for _, n in ipairs({ "MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer" }) do _G[n].bars = _G[n].bars or {} end
  CompactRaidFrameContainer:Hide()
  CompactRaidFrameManager:Hide()
  -- a global table of the game's that this mock writes out itself (Settings...): each function the game's has
  -- (forever_frames.lua) that it lacks is there, doing nothing but counting its calls (M.mixinCalls), as for a frame
  M.filledTables = {}
  for name, m in pairs(FX.mixins) do
    local own = rawget(_G, name)
    if type(own) == "table" and ready("tables", name) then
      for meth in m[2]:gmatch("%S+") do
        local ok, v = pcall(function() return own[meth] end)
        if ok and v == nil then
          local id = name .. ":" .. meth
          own[meth] = function() M.mixinCalls[id] = (M.mixinCalls[id] or 0) + 1 end
          M.filledTables[name] = (M.filledTables[name] or 0) + 1
        end
      end
    end
  end
  -- a load-on-demand addon of the game loaded: what it brings is there from then on (its frames made when read)
  function M.LoadGameAddOn(name)
    if M.gameAddons[name] == false then
      M.gameAddons[name] = true; M.lodLoaded = M.lodLoaded or {}; M.lodLoaded[name] = true; fillDialogs()
    end
  end
  local fire = M.Fire
  M.Fire = function(event, ...)
    if event == "ADDON_LOADED" and type((...)) == "string" then M.LoadGameAddOn((...)) end
    return fire(event, ...)
  end
  local isLoaded, loadAddOn = C_AddOns.IsAddOnLoaded, C_AddOns.LoadAddOn
  C_AddOns.IsAddOnLoaded = function(x)
    if type(x) == "string" and M.gameAddons[x] ~= nil and not M.addonByName[x:lower()] then
      return M.gameAddons[x], M.gameAddons[x]
    end
    return isLoaded(x)
  end
  C_AddOns.LoadAddOn = function(x)
    if type(x) == "string" and M.gameAddons[x] ~= nil and not M.addonByName[x:lower()] then
      if not M.gameAddons[x] then M.Fire("ADDON_LOADED", x) end
      return true
    end
    return loadAddOn(x)
  end
  -- the tooltips that compare an item with the one worn, as the game's tooltips keep them (GameTooltip.lua:955,
  -- ItemRef.lua:349: their OnLoad)
  if GameTooltip.shoppingTooltips == nil then GameTooltip.shoppingTooltips = { ShoppingTooltip1, ShoppingTooltip2 } end
  if ItemRefTooltip and ItemRefTooltip.shoppingTooltips == nil then
    ItemRefTooltip.shoppingTooltips = { ItemRefShoppingTooltip1, ItemRefShoppingTooltip2 }
  end
end

-- WoW Forever's secret geometry ("SecretWhenAnchoringSecret" in its API documentation): a font string showing a secret
-- text (a target's name in a fight) gives its place, its size and the mouse over it as secrets, and so does every
-- region anchored to it, to an addon's code (the mock's own reads, and a test's, stay plain). A secret can be neither
-- compared nor counted with: BugSack showed TargetMacro.lua's IsMouseOver on the target's name 11995 times.
local GEOMETRY = { "IsMouseOver", "GetRect", "GetScaledRect", "GetLeft", "GetRight", "GetTop", "GetBottom", "GetCenter",
  "GetWidth", "GetHeight", "GetSize", "GetPoint", "GetPointByName", "Intersects",
  "GetStringWidth", "GetStringHeight", "GetUnboundedStringWidth", "GetNumLines", "IsTruncated", "GetWrappedWidth" }
local function AnchorSecret(r, seen)
  if type(r) ~= "table" or issecretvalue(r) then return false end
  if rawget(r, "_kind") == "FontString" and issecretvalue(rawget(r, "_text")) then return true end
  local points = rawget(r, "_points")
  if not points or #points == 0 then return false end
  seen = seen or {}
  if seen[r] then return false end
  seen[r] = true
  for _, p in ipairs(points) do if AnchorSecret(p[2], seen) then return true end end
  return false
end
M.AnchorSecret = AnchorSecret
local function SecretAll(...)
  local n, t = select("#", ...), { ... }
  for i = 1, n do if t[i] ~= nil and not issecretvalue(t[i]) then t[i] = M.Secret(t[i]) end end
  return unpack(t, 1, n)
end
for _, c in pairs(classes) do
  for _, name in ipairs(GEOMETRY) do
    local fn = rawget(c, name)
    if fn then
      c[name] = function(self, ...)
        if AnchorSecret(self) then
          local info = debug.getinfo(2, "S")
          -- (an addon's file; or a tail call, its caller gone: never the mock's own, which makes none)
          if info and (info.source:find("%.lua$") or info.what == "tail") then return SecretAll(fn(self, ...)) end
        end
        return fn(self, ...)
      end
    end
  end
end

-- WoW Forever's value APIs for unit frames (UnitDocumentation, CurveUtil, StringUtil, DurationUtil,
-- UnitHealPredictionCalculator, as an addon's tainted code sees them): a secret in, a secret out, never readable.
-- Units: S.units[token].health / healthMax / power / powerMax / powerType (else 1000 / 1000 / 0 / 0), the player's
-- S.health, S.healthMax as before; S.incomingHeals[token] = amount; secret while S.secret.
do
  local realFormat = string.format
  -- string.format with a secret argument: its text, secret (the game's: format allowed on secrets, the result one)
  string.format = function(fmt, ...)
    local n, t, any = select("#", ...), { ... }, issecretvalue(fmt)
    for i = 1, n do if issecretvalue(t[i]) then any = true; t[i] = reveal(t[i]) end end
    local out = realFormat(reveal(fmt), unpack(t, 1, n))
    if any then return M.Secret(out) end
    return out
  end
  format = string.format
  local function anySecret(...) for i = 1, select("#", ...) do if issecretvalue((select(i, ...))) then return true end end return false end
  local function out(secret, v) if secret then return M.Secret(v) end return v end

  Enum.LuaCurveType = Enum.LuaCurveType or { Linear = 0, Step = 1, Cosine = 2, Cubic = 3 }
  local function Lerp(a, b, f) return a + (b - a) * f end
  local function Points(self) table.sort(self.points, function(x, y) return x[1] < y[1] end) return self.points end
  local function Around(self, x)
    local pts = Points(self)
    if #pts == 0 then return nil end
    if x <= pts[1][1] then return pts[1], pts[1], 0 end
    if x >= pts[#pts][1] then return pts[#pts], pts[#pts], 0 end
    for i = 2, #pts do
      if x <= pts[i][1] then
        local a, b = pts[i - 1], pts[i]
        local f = (x - a[1]) / (b[1] - a[1])
        if self.type == Enum.LuaCurveType.Step then f = 0 end
        return a, b, f
      end
    end
  end
  local curveMT = {}
  curveMT.__index = curveMT
  function curveMT:SetType(t) self.type = t end
  function curveMT:GetType() return self.type end
  function curveMT:AddPoint(x, y) self.points[#self.points + 1] = { reveal(x), y } end
  function curveMT:ClearPoints() self.points = {} end
  function curveMT:GetPointCount() return #self.points end
  function curveMT:HasSecretValues() return false end
  function curveMT:Evaluate(x)
    local secret = issecretvalue(x)
    local a, b, f = Around(self, reveal(x))
    if not a then return out(secret, 0) end
    if self.color then
      local c = CreateColor(Lerp(a[2].r, b[2].r, f), Lerp(a[2].g, b[2].g, f), Lerp(a[2].b, b[2].b, f), Lerp(a[2].a or 1, b[2].a or 1, f))
      if secret then return M.SecretTable(c) end
      return c
    end
    return out(secret, Lerp(a[2], b[2], f))
  end
  function curveMT:EvaluateUnpacked(x)
    local c = self:Evaluate(x)
    return c.r, c.g, c.b, c.a
  end
  C_CurveUtil = C_CurveUtil or {}
  function C_CurveUtil.CreateCurve() return setmetatable({ points = {}, type = Enum.LuaCurveType.Linear }, curveMT) end
  function C_CurveUtil.CreateColorCurve() return setmetatable({ points = {}, type = Enum.LuaCurveType.Linear, color = true }, curveMT) end
  function C_CurveUtil.EvaluateColorFromBoolean(b, ifTrue, ifFalse)
    if issecretvalue(b) then return M.SecretTable(reveal(b) and ifTrue or ifFalse) end
    return b and ifTrue or ifFalse
  end
  function C_CurveUtil.EvaluateColorValueFromBoolean(b, ifTrue, ifFalse) return out(issecretvalue(b), reveal(b) and ifTrue or ifFalse) end
  CurveConstants = CurveConstants or {}
  CurveConstants.ZeroToOne = C_CurveUtil.CreateCurve(); CurveConstants.ZeroToOne:AddPoint(0, 0); CurveConstants.ZeroToOne:AddPoint(1, 1)
  CurveConstants.ScaleTo100 = C_CurveUtil.CreateCurve(); CurveConstants.ScaleTo100:AddPoint(0, 0); CurveConstants.ScaleTo100:AddPoint(1, 100)
  CurveConstants.Reverse = C_CurveUtil.CreateCurve(); CurveConstants.Reverse:AddPoint(0, 1); CurveConstants.Reverse:AddPoint(1, 0)
  CurveConstants.ReverseTo100 = C_CurveUtil.CreateCurve(); CurveConstants.ReverseTo100:AddPoint(0, 100); CurveConstants.ReverseTo100:AddPoint(1, 0)

  C_StringUtil = C_StringUtil or {}
  function C_StringUtil.WrapString(infix, prefix, suffix)
    local secret = anySecret(infix, prefix, suffix)
    local i = reveal(infix)
    if i == nil or i == "" then return out(secret, "") end
    return out(secret, (reveal(prefix) or "") .. tostring(i) .. (reveal(suffix) or ""))
  end
  function C_StringUtil.TruncateWhenZero(n)
    local v = reveal(n)
    local text = (type(v) ~= "number" or math.floor(v) == 0) and "" or realFormat("%d", v)
    return out(issecretvalue(n), text)
  end
  function C_StringUtil.RoundToNearestString(n) return out(issecretvalue(n), realFormat("%d", math.floor(reveal(n) + 0.5))) end
  function C_StringUtil.FloorToNearestString(n) return out(issecretvalue(n), realFormat("%d", math.floor(reveal(n)))) end
  local formatterMT = { __index = function(t, k)
    if k == "Format" then return function(self, seconds) return out(issecretvalue(seconds), realFormat("%.1f", reveal(seconds) or 0)) end end
    if type(k) == "string" and k:match("^Set") then return function(self, v) rawset(self, "_" .. k, v) end end
    if type(k) == "string" and k:match("^Get") then return function(self) return rawget(self, "_Set" .. k:sub(4)) end end
    return nil
  end }
  function C_StringUtil.CreateSecondsFormatter() return setmetatable({}, formatterMT) end
  function C_StringUtil.CreateAbbreviatedNumberFormatter() return setmetatable({}, formatterMT) end
  local function Abbrev(n)
    local v = reveal(n)
    if type(v) ~= "number" then return tostring(v) end
    if v >= 1e6 then return realFormat("%.1fM", v / 1e6) end
    if v >= 1e4 then return realFormat("%dK", math.floor(v / 1e3)) end
    return realFormat("%d", v)
  end
  AbbreviateNumbers = function(n) return out(issecretvalue(n), Abbrev(n)) end
  AbbreviateLargeNumbers = AbbreviateNumbers
  BreakUpLargeNumbers = function(n)
    local v = reveal(n)
    local s = realFormat("%d", math.floor(tonumber(v) or 0))
    local res = s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
    return out(issecretvalue(n), res)
  end

  C_DurationUtil = C_DurationUtil or {}
  local durationMT = {}
  durationMT.__index = durationMT
  function durationMT:SetTimeFromStart(start, dur, rate) self.start, self.dur, self.rate = start, dur, rate or 1 end
  function durationMT:SetTimeFromEnd(stop, dur, rate) self.start, self.dur, self.rate = stop - dur, dur, rate or 1 end
  function durationMT:SetTimeSpan(a, b) self.start, self.dur = a, b - a end
  function durationMT:Reset() self.start, self.dur = nil, nil end
  durationMT.SetToDefaults = durationMT.Reset
  function durationMT:IsZero() return not self.dur or self.dur == 0 end
  function durationMT:HasSecretValues() return false end
  function durationMT:GetTotalDuration() return self.dur or 0 end
  function durationMT:GetStartTime() return self.start or 0 end
  function durationMT:GetEndTime() return (self.start or 0) + (self.dur or 0) end
  function durationMT:GetElapsedDuration() return math.max(0, GetTime() - (self.start or GetTime())) end
  function durationMT:GetRemainingDuration() return math.max(0, self:GetEndTime() - GetTime()) end
  function durationMT:Assign(o) self.start, self.dur, self.rate = o.start, o.dur, o.rate end
  function C_DurationUtil.CreateDuration() return setmetatable({}, durationMT) end
  local bindingMT = { __index = function(t, k)
    if k == "UpdateFontString" then return function(self) end end
    if k == "IsEnabled" then return function(self) return rawget(self, "_enabled") ~= false end end
    if k == "Enable" then return function(self) rawset(self, "_enabled", true) end end
    if k == "Disable" then return function(self) rawset(self, "_enabled", false) end end
    if type(k) == "string" and k:match("^Set") then return function(self, v) rawset(self, "_" .. k, v) end end
    if type(k) == "string" and k:match("^Get") then return function(self) return rawget(self, "_Set" .. k:sub(4)) end end
    return nil
  end }
  function C_DurationUtil.CreateDurationTextBinding() return setmetatable({}, bindingMT) end

  local function U(u) return S.units and S.units[u] end
  local function HP(u)
    if u == "player" then return S.health or 1000, S.healthMax or 1000 end
    local x = U(u)
    if x then return x.health or 1000, x.healthMax or 1000 end
    if u == "target" and S.target then return S.target.health or 1000, S.target.healthMax or 1000 end
    return 0, 0
  end
  local oldHealth, oldHealthMax, oldPower, oldPowerMax, oldPowerType = UnitHealth, UnitHealthMax, UnitPower, UnitPowerMax, UnitPowerType
  function UnitHealth(u) if u == "player" then return oldHealth(u) end local h = HP(u) return out(S.secret, h) end
  function UnitHealthMax(u) if u == "player" then return oldHealthMax(u) end local _, m = HP(u) return out(S.secret, m) end
  function UnitHealthMissing(u) local h, m = HP(u) return out(S.secret, m - h) end
  function UnitHealthPercent(u, usePredicted, curve)
    local h, m = HP(u)
    local f = m > 0 and h / m or 0
    if curve then return out(S.secret, reveal(curve:Evaluate(f))) end
    return out(S.secret, f)
  end
  function UnitPower(u, p)
    local x = U(u)
    if x then return out(S.secret, x.power or 0) end
    return oldPower(u, p)
  end
  function UnitPowerMax(u, p)
    local x = U(u)
    if x then return out(S.secret, x.powerMax or 0) end
    return oldPowerMax(u, p)
  end
  function UnitPowerType(u)
    local x = U(u)
    if x then return x.powerType or 0, nil end
    return oldPowerType(u)
  end
  function UnitPowerMissing(u, p) return out(S.secret, (reveal(UnitPowerMax(u, p)) or 0) - (reveal(UnitPower(u, p)) or 0)) end
  function UnitPowerPercent(u, p, usePredicted, curve)
    local cur, max = reveal(UnitPower(u, p)) or 0, reveal(UnitPowerMax(u, p)) or 0
    local f = max > 0 and cur / max or 0
    if curve then return out(S.secret, reveal(curve:Evaluate(f))) end
    return out(S.secret, f)
  end
  function UnitGetIncomingHeals(u, healer) return out(true, S.incomingHeals and S.incomingHeals[u] or 0) end
  function UnitGetTotalAbsorbs(u) return out(true, 0) end
  function UnitGetTotalHealAbsorbs(u) return out(true, 0) end
  local calcMT = { __index = function(t, k)
    if k == "GetIncomingHeals" then return function(self) local a = rawget(self, "_heals") or 0 return out(true, a), out(true, 0), out(true, a), false end end
    if k == "GetDamageAbsorbs" or k == "GetHealAbsorbs" then return function(self) return out(true, 0), false end end
    if k == "HasSecretValues" then return function() return true end end
    if type(k) == "string" and (k:match("^Set") or k == "Reset" or k == "ResetPredictedValues") then return function() end end
    if type(k) == "string" and k:match("^Get") then return function() return out(true, 0) end end
    if type(k) == "string" and k:match("^Evaluate") then return function() return out(true, 0) end end
    return nil
  end }
  function CreateUnitHealPredictionCalculator() return setmetatable({}, calcMT) end
  function UnitGetDetailedHealPrediction(u, healer, calc) if calc then rawset(calc, "_heals", S.incomingHeals and S.incomingHeals[u] or 0) end end

  -- the debuff types' display (Blizzard_FrameXMLUtil/AuraUtil.lua's DEBUFF_DISPLAY_INFO, its colors the client's)
  AuraUtil = AuraUtil or {}
  local debuffInfo
  AuraUtil.GetDebuffDisplayInfoTable = function()
    debuffInfo = debuffInfo or {
      Magic = { color = DEBUFF_TYPE_MAGIC_COLOR, abbreviation = DEBUFF_SYMBOL_MAGIC, dispelIconAtlas = "RaidFrame-Icon-DebuffMagic" },
      Curse = { color = DEBUFF_TYPE_CURSE_COLOR, abbreviation = DEBUFF_SYMBOL_CURSE, dispelIconAtlas = "RaidFrame-Icon-DebuffCurse" },
      Disease = { color = DEBUFF_TYPE_DISEASE_COLOR, abbreviation = DEBUFF_SYMBOL_DISEASE, dispelIconAtlas = "RaidFrame-Icon-DebuffDisease" },
      Poison = { color = DEBUFF_TYPE_POISON_COLOR, abbreviation = DEBUFF_SYMBOL_POISON, dispelIconAtlas = "RaidFrame-Icon-DebuffPoison" },
      Bleed = { color = DEBUFF_TYPE_BLEED_COLOR, abbreviation = DEBUFF_SYMBOL_BLEED, dispelIconAtlas = "RaidFrame-Icon-DebuffBleed" },
      None = { color = DEBUFF_TYPE_NONE_COLOR, abbreviation = "" },
    }
    return debuffInfo
  end

  -- the PvP icon's secret-safe setter (Blizzard_UnitFrame/Shared/UnitFrameUtil.lua, defined where C_PvP.GetHonorRewardInfo
  -- is, as in Forever): its icon (Camelot's atlases) shown while the unit is flagged
  UnitFrameUtil = UnitFrameUtil or {}
  local PVP_ATLAS = { Horde = "UI-HUD-UnitFrame-SmallCircle-Horde", Alliance = "UI-HUD-UnitFrame-SmallCircle-Alliance", FFA = "UI-HUD-UnitFrame-Player-PVP-FFAIcon" }
  function UnitFrameUtil.GetUnitPvPIndicatorDisplayInfo(unit)
    local ffa = UnitIsPVPFreeForAll and UnitIsPVPFreeForAll(unit)
    local faction = UnitFactionGroup and UnitFactionGroup(unit)
    local flagged = UnitIsPVP and UnitIsPVP(unit)
    local atlas = ffa and PVP_ATLAS.FFA or PVP_ATLAS[faction or ""]
    return { showPvPIcon = (ffa or flagged) and atlas ~= nil or false, pvpIconAtlas = atlas, showPrestigePortrait = false, showPrestigeBadge = false }
  end
  function UnitFrameUtil.UpdateUnitPvPIndicator(elements, unit)
    local icon = type(elements) == "table" and rawget(elements, "pvpIcon")
    if type(icon) ~= "table" or not icon.SetShown then return end
    local info = UnitFrameUtil.GetUnitPvPIndicatorDisplayInfo(unit)
    if info.showPvPIcon then icon:SetAtlas(info.pvpIconAtlas, true) end
    icon:SetShown(info.showPvPIcon)
  end

  C_PetInfo = C_PetInfo or {}
  C_PetInfo.GetPetHappiness = C_PetInfo.GetPetHappiness or function() if S.pet then return S.pet.happiness or 3, 125, 1 end end
  C_PetInfo.GetPetLoyalty = C_PetInfo.GetPetLoyalty or function() return S.pet and S.pet.loyalty or nil end
  C_PetInfo.GetPetTrainingPoints = C_PetInfo.GetPetTrainingPoints or function() return 0, 0 end
  C_PvP = C_PvP or {}
  C_PvP.GetHonorRewardInfo = C_PvP.GetHonorRewardInfo or function() return nil end
  C_UIFileAsset = C_UIFileAsset or {}
  -- (a file the client knows: the game's own, or an addon's file there on disk as it started; the addon's folder here
  -- is ADDON_DIR, another addon's files unknown)
  C_UIFileAsset.IsKnownFile = function(asset)
    if type(asset) == "number" then return asset > 0 end
    if type(asset) ~= "string" or asset == "" then return false end
    local path = asset:gsub("/", "\\")
    local lower = path:lower()
    if not lower:find("^interface\\addons\\") then return true end
    local addon, rest = path:match("^[^\\]+\\[^\\]+\\([^\\]+)\\(.+)$")
    local dir = rawget(_G, "ADDON_DIR")
    if not (addon and rest and dir) then return false end
    local mine = dir:gsub("[/\\]+$", ""):match("([^/\\]+)$")
    if not mine or mine:lower() ~= addon:lower() then return false end
    local f = io.open(dir .. "/" .. rest:gsub("\\", "/"), "rb")
    if f then f:close() return true end
    return false
  end
  C_UIFileAsset.IsLooseFile = C_UIFileAsset.IsLooseFile or function(asset) return type(asset) == "string" and asset:lower():find("^interface\\addons") ~= nil end
  C_UIFileAsset.GetFileID = C_UIFileAsset.GetFileID or function(asset) return type(asset) == "number" and asset or 1 end
end

-- Attributes, as the game sets them: each set runs the frame's OnAttributeChanged (name, value), an addon's or the game's
do
  local set = classes.Frame.SetAttribute -- (the guarded one: refused on a protected frame in a fight)
  local function raw(self, k, v) self._attrs = self._attrs or {}; self._attrs[k] = v end
  M.RawSetAttribute = raw
  local function changed(self, k, v)
    local s = self._scripts and self._scripts.OnAttributeChanged
    if s then s(self, k, v) end
  end
  function classes.Frame:SetAttribute(k, v)
    if M.Locked() and (self._secure or self._protected) and not M.secureCode then
      M.Block("SetAttribute on " .. tostring(self._name or self._kind))
      return
    end
    raw(self, k, v)
    changed(self, k, v)
  end
  M.SecureSetAttribute = function(f, k, v) raw(f, k, v) changed(f, k, v) end
  -- (the game's own secure code: never refused in a fight; M.Locked false while it runs)
  local locked = M.Locked
  function M.Locked() if M.secureCode then return false end return locked() end
  function M.Secure(fn, ...)
    local old = M.secureCode
    M.secureCode = true
    local r = { pcall(fn, ...) }
    M.secureCode = old
    if not r[1] then error(r[2], 0) end
    return unpack(r, 2, table.maxn(r))
  end
end

-- The restricted environment of secure snippets (RestrictedEnvironment.lua, RestrictedFrames.lua): a snippet gets frame
-- handles, never the frames; the few functions the game gives it; its own globals kept in its frame's environment
do
  local HANDLE, FRAME = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
  local Handle
  local function wrap(v) if type(v) == "table" and rawget(v, "_kind") then return Handle(v) end return v end
  local function unwrap(v) return FRAME[v] or v end
  local function unwrapAll(...)
    local t = { ... }
    for i = 1, select("#", ...) do t[i] = unwrap(t[i]) end
    return unpack(t, 1, select("#", ...))
  end
  local METHODS = {
    GetParent = function(f) return wrap(f:GetParent()) end,
    GetChildren = function(f)
      local out = {}
      for _, k in ipairs({ f:GetChildren() }) do out[#out + 1] = Handle(k) end
      return unpack(out)
    end,
    GetChildList = function(f, t) for _, k in ipairs({ f:GetChildren() }) do t[#t + 1] = Handle(k) end return t end,
    GetFrameRef = function(f, name) return wrap(f:GetAttribute("frameref-" .. name)) end,
    GetAttribute = function(f, k) return wrap(f:GetAttribute(k)) end,
    SetAttribute = function(f, k, v) M.SecureSetAttribute(f, k, unwrap(v)) end,
    Run = function(f, body, ...) return M.RunSnippet(f, f, body, ...) end,
    RunAttribute = function(f, name, ...) return M.RunSnippet(f, f, f:GetAttribute(name), ...) end,
    CallMethod = function(f, name, ...) local fn = f[name] if type(fn) == "function" then fn(f, unwrapAll(...)) end end,
    IsProtected = function(f) return f._protected == true or f._secure == true end,
  }
  function Handle(f)
    local h = HANDLE[f]
    if h then return h end
    h = setmetatable({}, { __index = function(_, k)
      local m = METHODS[k]
      if m then return function(_, ...) return m(f, ...) end end
      local v = f[k]
      if type(v) == "function" then return function(_, ...) return wrap(v(f, unwrapAll(...))) end end
      return nil
    end })
    HANDLE[f], FRAME[h] = h, f
    return h
  end
  M.FrameHandle = Handle
  -- (RestrictedEnvironment.lua's RESTRICTED_FUNCTIONS_SCOPE and ENV, RestrictedExecution.lua's table functions: only these)
  local SAFE = { math = math, string = string, select = select, tonumber = tonumber, tostring = tostring, rawtype = type,
    format = string.format, gmatch = string.gmatch, gsub = string.gsub, strbyte = string.byte, strchar = string.char,
    strfind = string.find, strlen = string.len, strlower = string.lower, strmatch = string.match, strrep = string.rep,
    strrev = string.reverse, strsub = string.sub, strupper = string.upper, abs = math.abs, ceil = math.ceil,
    floor = math.floor, max = math.max, min = math.min, mod = math.fmod, random = math.random,
    newtable = function(...) return { ... } end, pairs = pairs, ipairs = ipairs, next = next, unpack = unpack,
    wipe = function(t) for k in pairs(t) do t[k] = nil end return t end, tinsert = table.insert, tremove = table.remove,
    type = function(v) if FRAME[v] then return "userdata" end return type(v) end,
    table = { maxn = table.maxn, insert = table.insert, remove = table.remove, sort = table.sort, concat = table.concat,
      wipe = function(t) for k in pairs(t) do t[k] = nil end return t end, new = function(...) return { ... } end },
    PlayerInCombat = function() return S.inCombat == true end,
    PlayerInGroup = function() return (IsInRaid() and "raid") or (IsInGroup() and "party") or nil end,
    UnitHasVehicleUI = function() return false end,
    print = function(...) return print(...) end,
  }
  for _, n in ipairs({ "strsplit", "strjoin", "strtrim", "strconcat", "SecureCmdOptionParse", "GetShapeshiftForm",
    "IsStealthed", "UnitExists", "UnitIsDead", "UnitIsGhost", "UnitPlayerOrPetInParty", "UnitPlayerOrPetInRaid",
    "IsAltKeyDown", "IsControlKeyDown", "IsShiftKeyDown", "IsModifierKeyDown", "IsModifiedClick", "GetMouseButtonClicked",
    "IsMounted", "IsSwimming", "IsFlying", "IsIndoors", "IsOutdoors", "GetBindingKey", "GetActionBarPage" }) do
    SAFE[n] = function(...) return _G[n](...) end -- (as the mock has it when called)
  end
  -- (the drivers and unit watches: the game's functions, on the frame of the handle given)
  for _, n in ipairs({ "RegisterStateDriver", "UnregisterStateDriver", "RegisterAttributeDriver",
    "UnregisterAttributeDriver" }) do
    SAFE[n] = function(h, ...) local fn = _G[n] if fn then return fn(unwrap(h), ...) end end
  end
  M.unitWatched = M.unitWatched or setmetatable({}, { __mode = "k" })
  SAFE.RegisterUnitWatch = function(h, asState) M.unitWatched[unwrap(h)] = asState and "state" or true end
  SAFE.UnregisterUnitWatch = function(h) M.unitWatched[unwrap(h)] = nil end
  SAFE.UnitWatchRegistered = function(h) local w = M.unitWatched[unwrap(h)] return w ~= nil, w == "state" end
  M.SnippetGlobals = SAFE
  local ENVS = setmetatable({}, { __mode = "k" })
  local function Env(owner)
    local e = ENVS[owner]
    if not e then
      e = setmetatable({}, { __index = function(_, k)
        if SAFE[k] ~= nil then return SAFE[k] end
        error("not in the restricted environment: " .. tostring(k), 2)
      end })
      ENVS[owner] = e
    end
    return e
  end
  M.SnippetEnv = Env
  -- (CallRestrictedClosure: the body run as function(self, ...) in owner's environment, self the frame's handle)
  function M.RunSnippet(owner, f, body, ...)
    if type(body) ~= "string" then return end
    local chunk = assert(loadstring("return function(self, ...) " .. body .. "\nend", "=snippet"))
    setfenv(chunk, Env(owner))
    local fn = chunk()
    local args = { ... }
    for i = 1, select("#", ...) do args[i] = wrap(args[i]) end
    return M.Secure(fn, Handle(f), unpack(args, 1, select("#", ...)))
  end
end

-- The game's group headers (Blizzard_RestrictedAddOnEnvironment/SecureGroupHeaders.lua): shown, or an attribute set while
-- shown, or a roster change, the header lists its units (solo, party or raid; its group filter; pets for a pet header),
-- makes its buttons ("<name>UnitButton<i>" from its "template" attribute, at least one even with no unit), each set up by
-- its "initialConfigFunction" snippet and its "_initialAttribute-" copies, gives each its unit, shows it, and hides the
-- ones left over. (Its sorting by name or role is not followed: by index.)
do
  local function Units(h, pets)
    local kind
    if IsInRaid() and h:GetAttribute("showRaid") then kind = "RAID"
    elseif IsInGroup() and h:GetAttribute("showParty") then kind = "PARTY"
    elseif h:GetAttribute("showSolo") then kind = "SOLO" end
    local list = {}
    if not kind then return list end
    local tokens = {}
    local filter = h:GetAttribute("groupFilter")
    if not filter and not h:GetAttribute("roleFilter") and not h:GetAttribute("nameList") then filter = "1,2,3,4,5,6,7,8" end
    for t in (filter or ""):gmatch("[^,]+") do tokens[t] = true end
    local names = {}
    for n in (h:GetAttribute("nameList") or ""):gmatch("[^,]+") do names[n] = true end
    local owner = h:GetAttribute("useOwnerUnit")
    local function add(unit, petUnit, subgroup, class)
      local name = UnitName(unit)
      if not name then return end
      if pets and not UnitExists(petUnit) then return end
      local ok = tokens[tostring(subgroup)] or tokens[class or ""] or names[name]
      if ok then list[#list + 1] = (pets and not owner) and petUnit or unit end
    end
    if kind == "RAID" then
      for i = 1, 40 do
        local u = S.units and S.units["raid" .. i]
        if u then add("raid" .. i, "raidpet" .. i, u.subgroup or math.ceil(i / 5), u.class) end
      end
    else
      local start = (kind == "SOLO" or h:GetAttribute("showPlayer")) and 0 or 1
      local stop = kind == "SOLO" and 0 or GetNumSubgroupMembers()
      for i = start, stop do
        local unit = i == 0 and "player" or "party" .. i
        local _, class = UnitClass(unit)
        add(unit, i == 0 and "pet" or "partypet" .. i, 1, class)
      end
    end
    return list
  end
  local ANCHOR = { TOP = { "BOTTOM", 0, -1 }, BOTTOM = { "TOP", 0, 1 }, LEFT = { "RIGHT", 1, 0 }, RIGHT = { "LEFT", -1, 0 } }
  local function Configure(h, list)
    local point = h:GetAttribute("point") or "TOP"
    local rel = ANCHOR[point] or ANCHOR.TOP
    local xOff, yOff = h:GetAttribute("xOffset") or 0, h:GetAttribute("yOffset") or 0
    local start = h:GetAttribute("startingIndex") or 1
    local count = #list
    local shown = count - (start - 1)
    local perColumn = h:GetAttribute("unitsPerColumn")
    local columns = 1
    if perColumn and shown > perColumn then columns = math.min(math.ceil(shown / perColumn), h:GetAttribute("maxColumns") or 1)
    else perColumn = shown end
    local finish = math.min((start - 1) + perColumn * columns, count)
    shown = finish - (start - 1)
    local need = math.max(1, shown)
    if not h:GetAttribute("child" .. need) then
      local template, kind, name = h:GetAttribute("template"), h:GetAttribute("templateType") or "Button", h:GetName()
      for i = 1, need do
        if not h:GetAttribute("child" .. i) then
          local b = CreateFrame(kind, name and (name .. "UnitButton" .. i), h, template)
          rawset(h, i, b)
          M.RunSnippet(h, b, h:GetAttribute("initialConfigFunction"))
          local copy = h:GetAttribute("_initialAttributeNames")
          if type(copy) == "string" then
            for n in copy:gmatch("[^,]+") do M.SecureSetAttribute(b, n, h:GetAttribute("_initialAttribute-" .. n)) end
          end
          M.RawSetAttribute(h, "child" .. i, b)
          M.RawSetAttribute(h, "frameref-child" .. i, b)
        end
      end
    end
    local n, prev = 0, h
    for i = start, finish do
      n = n + 1
      local b = h:GetAttribute("child" .. n)
      b:ClearAllPoints()
      if n == 1 then b:SetPoint(point, h, point, 0, 0)
      else b:SetPoint(point, prev, rel[1], math.abs(rel[2]) * xOff, math.abs(rel[3]) * yOff) end
      M.SecureSetAttribute(b, "unit", list[i])
      M.RunSnippet(b, b, b:GetAttribute("refreshUnitChange"))
      if not b:GetAttribute("statehidden") then b:Show() end
      prev = b
    end
    repeat
      n = n + 1
      local b = h:GetAttribute("child" .. n)
      if b then b:Hide(); b:ClearAllPoints(); M.SecureSetAttribute(b, "unit", nil) end
    until not b
  end
  local function Update(h)
    if h:GetAttribute("_ignore") then return end
    M.headerUpdates = (M.headerUpdates or 0) + 1
    M.Secure(Configure, h, Units(h, h._groupHeader == "pet"))
  end
  M.HeaderUpdate = Update
  local function Header(kind)
    return function(h)
      h._protected, h._groupHeader, h._shown = true, kind, false
      h:SetScript("OnShow", Update)
      h:SetScript("OnAttributeChanged", function(self, name)
        if name == "_ignore" or self:GetAttribute("_ignore") then return end
        if self:IsVisible() then Update(self) end
      end)
      h:SetScript("OnEvent", function(self) if self:IsVisible() then Update(self) end end)
      h:RegisterEvent("GROUP_ROSTER_UPDATE")
      h:RegisterEvent("UNIT_NAME_UPDATE")
    end
  end
  M.TEMPLATES.SecureGroupHeaderTemplate = Header("group")
  M.TEMPLATES.SecureGroupPetHeaderTemplate = Header("pet")
  M.TEMPLATES.SecurePartyHeaderTemplate = function(h) Header("group")(h); M.RawSetAttribute(h, "showParty", true) end
  M.TEMPLATES.SecureRaidGroupHeaderTemplate = function(h) Header("group")(h); M.RawSetAttribute(h, "showRaid", true) end
end

-- The game's secure button helpers (Blizzard_FrameXML/SecureTemplates.lua), as its code writes them: a button's
-- attribute for the modifiers held and the mouse button (frame:GetAttribute(prefix, name, suffix): the exact one, then
-- "*" for the modifiers, then "*" for the button, then both, then the plain name), its unit with its suffix
do
  local function Attr4(frame, prefix, name, suffix)
    for _, k in ipairs({ prefix .. name .. suffix, "*" .. name .. suffix, prefix .. name .. "*", "*" .. name .. "*", name }) do
      local v = frame:GetAttribute(k)
      if v ~= nil then return v end
    end
  end
  function SecureButton_GetModifierPrefix(frame)
    local prefix = ""
    if IsShiftKeyDown() then prefix = "shift-" .. prefix end
    if IsControlKeyDown() then prefix = "ctrl-" .. prefix end
    if IsAltKeyDown() then prefix = "alt-" .. prefix end
    return prefix
  end
  function SecureButton_GetButtonSuffix(button)
    if button == "LeftButton" then return "1" elseif button == "RightButton" then return "2"
    elseif button == "MiddleButton" then return "3" elseif button and button ~= "" then return "-" .. tostring(button) end
    return ""
  end
  function SecureButton_GetModifiedAttribute(frame, name, button, prefix, suffix)
    prefix = prefix or SecureButton_GetModifierPrefix(frame)
    suffix = suffix or SecureButton_GetButtonSuffix(button)
    local value = Attr4(frame, prefix, name, suffix)
    if not value and (frame:GetAttribute("useparent-" .. name) or frame:GetAttribute("useparent*")) then
      local parent = frame.bar or frame:GetParent()
      if parent then value = SecureButton_GetModifiedAttribute(parent, name, button, prefix, suffix) end
    end
    if value == ATTRIBUTE_NOOP then value = nil end
    return value
  end
  function SecureButton_GetAttribute(frame, name) return SecureButton_GetModifiedAttribute(frame, name, nil, "", "") end
  function SecureButton_GetModifiedUnit(self, button)
    local unit = SecureButton_GetModifiedAttribute(self, "unit", button)
    if unit then
      local unitsuffix = SecureButton_GetModifiedAttribute(self, "unitsuffix", button)
      if unitsuffix then
        unit = unit .. unitsuffix
        unit = unit:gsub("^([^%d]+)([%d]+)[pP][eE][tT]", "%1pet%2")
        unit = unit:gsub("^[pP][lL][aA][yY][eE][rR][pP][eE][tT]", "pet")
      end
      return unit -- (no vehicles in WoW Forever's world: UnitHasVehicleUI false)
    end
  end
  function SecureButton_GetUnit(self)
    local unit = SecureButton_GetAttribute(self, "unit")
    if unit then
      local unitsuffix = SecureButton_GetAttribute(self, "unitsuffix")
      if unitsuffix then
        unit = unit .. unitsuffix
        unit = unit:gsub("^([^%d]+)([%d]+)[pP][eE][tT]", "%1pet%2")
      end
      return unit
    end
  end
end

function HideUIPanel(f) if f then f:Hide() end end
M.namedStrings = {} -- (the ones the mock itself read as it set up: not the test's nor the addon's)
M.dbColorsRead = {}
return M
