-- Clara Combo Points - interface improvements: other addons' features, built in (and a few of Clara's
-- own). Each runs only in WoW Forever, and only if not turned off here. When its own addon is enabled,
-- that one runs for that session (its settings are carried over), then it is turned off for the
-- character, so that the built-in one runs from the next reload: never both, and the game loads one
-- copy only (it is turned back on if the module is turned off here).
-- Saved variables load before the files here (## LoadSavedVariablesFirst), so each module
-- knows at once whether it runs.

local ADDON, ns = ...
local L = ns.L

-- The modules, in the order they are listed. standalone: the addon it comes from (the built-in one runs
-- instead of it, from the next reload: it is turned off for the character); theme: the page it is on
-- (combat, chat, interface, quests, economy); keep: its own addon is never turned off (newer than the built-in one:
-- while it is enabled, it runs and the built-in one steps aside).
ns.QOL_MODULES = {
  { key = "buyemall", name = "BuyEmAll", standalone = "BuyEmAllClassic", theme = "economy" },
  { key = "leatrix", name = "Leatrix Plus", standalone = "Leatrix_Plus", theme = "interface" },
  { key = "wst", name = "WeaponSwingTimer", standalone = "WeaponSwingTimer", theme = "combat" },
  { key = "dynamiccam", name = "DynamicCam", standalone = "DynamicCam", theme = "interface" },
  { key = "dialogkey", name = "DialogKey", standalone = "DialogKey_Numy", theme = "quests" },
  { key = "xtolevel", name = "XToLevel", standalone = "XToLevel", theme = "quests" },
  { key = "questlog", name = "Quest log", theme = "quests" }, -- (Clara's own: ClassicUI Forever's 1.x quest log)
  { key = "groupquests", name = "Group quest progress", theme = "quests" }, -- (Clara's own: the group members' quest progress in the tooltips)
  { key = "friendsxp", name = "FriendsXP", theme = "quests" },
  { key = "lootffa", name = "Free for All between Clara players", theme = "quests" }, -- (Clara's own: the loot method by who has Clara) -- (Clara's own: the group members' experience in the experience bar's tooltip)
  { key = "minimapdrawer", name = "MinimapDrawer", standalone = "MinimapDrawer", theme = "interface" },
  { key = "tullarange", name = "tullaRange", standalone = "tullaRange", theme = "combat" },
  { key = "mail", name = "Mail", theme = "economy" }, -- (Clara's own: no addon of its own)
  { key = "money", name = "Gold tracker", theme = "economy" }, -- (Clara's own)
  { key = "prices", name = "Auction house prices shared", theme = "economy" }, -- (Clara's own)
  { key = "sniper", name = "Sniper", theme = "economy" }, -- (Clara's own, a tab beside Auctionator's)
  { key = "tooltipanchor", name = "Tooltip Anchor", theme = "interface" }, -- (Clara's own)
  { key = "xptext", name = "XP bar text", theme = "interface" }, -- (Clara's own: the game's XP bar text, the pet's beside it)
  { key = "whocooldown", name = "/who cooldown", theme = "chat" }, -- (Clara's own: the time left before the next /who)
  { key = "chatsearch", name = "Chat search", theme = "chat" }, -- (Clara's own: the chat searched, the words found marked)
  { key = "savedchat", name = "Saved messages", theme = "chat" }, -- (Clara's own: chat lines kept for good)
  { key = "savedprofs", name = "Saved professions", theme = "economy" }, -- (Clara's own: other players' recipes kept, a tab of the professions window)
  { key = "idtip", name = "idTip", standalone = "idTip", theme = "interface" },
  { key = "itemcompare", name = "Item comparison", theme = "interface" }, -- (Clara's own: the game's alwaysCompareItems in one click)
  -- (Marijan's GPS Forever: a route to a pin on the map, the arrow, quest navigation)
  { key = "gps", name = "GPS Forever", standalone = "GPSForever", theme = "interface" },
  { key = "petfeed", name = "Pet feeding", theme = "combat" }, -- (Clara's own: a hunter's Feed Pet time left on the pet frame)
  { key = "reportmute", name = "Permanent Report Mute", theme = "chat" }, -- (Clara's own: a reported player muted for good)
  { key = "chatlook", name = "Chat look", theme = "chat" }, -- (Clara's own: the race's head and the level by the names, a line copied)
  { key = "chatfilter", name = "Chat blacklist", theme = "chat" }, -- (Clara's own: the lines with a word of its list hidden)
  -- (Clara's own, as TipTac shows them; TipTac enabled: it shows its own, this one steps aside, TipTac never turned off)
  { key = "tooltiptarget", name = "Tooltip target", standalone = "TipTac", title = "TipTac", keep = true, theme = "interface" },
  -- (Melbeline's WaterShieldTracker: Water Shield's charges on its icon, for shamans)
  { key = "watershield", name = "Water Shield Tracker", standalone = "WaterShieldTracker", theme = "combat" },
  { key = "soloraidframe", name = "Solo Raid Frame", standalone = "SoloRaidFrameNV", theme = "combat" },
  { key = "aggrohighlight", name = "ClassicAggroHighlight", standalone = "ClassicAggroHighlight", theme = "combat" },
  -- (Aviana's LunaUnitFrames, on WoW Forever's game code: off by default, except on the WoW account of Xxjeanne Darkxx
  -- and Gauffre Bleue; default = "account")
  { key = "luna", name = "Luna Unit Frames", standalone = "LunaUnitFrames", theme = "combat", default = "account",
    reloadAsk = true }, -- (its box asks to reload at once: one click turns the whole module on or off)
  { key = "lfgforever", name = "LFG Forever", standalone = "LFGForever", theme = "quests" },
  { key = "enemycasts", name = "Enemy Casts", theme = "combat" }, -- (Clara's own)
  -- its own addon running: the text list is that one's, the rest (icons, search, filter) still ours
  { key = "fishing", name = "Fishing", standalone = "EasyFishing", title = "Easy Fishing", keep = true, theme = "economy" },
  { key = "unitscan", name = "UnitScan", theme = "quests" }, -- (Clara's own, heard with UnitScan Hardcore)
  { key = "reverseengineering", name = "Reverse Engineering", standalone = "ReverseEngineering", theme = "economy" },
}

-- WoW Forever builds are 160xx (the modules' own code is for them; the retail builds Clara's
-- TOC also lists are not)
local toc = GetBuildInfo and select(4, GetBuildInfo()) or 0
ns.FOREVER = type(toc) == "number" and toc >= 16000 and toc < 20000

-- Is the addon enabled for this character, and loaded or about to be? (it is in ## OptionalDeps:
-- enabled, it has loaded before Clara Combo Points)
function ns:StandaloneRuns(name)
  local A = C_AddOns
  if not (A and name) then return false end
  if A.IsAddOnLoaded and A.IsAddOnLoaded(name) then return true end
  if A.DoesAddOnExist and not A.DoesAddOnExist(name) then return false end
  if not (A.GetAddOnEnableState and A.IsAddOnLoadable) then return false end
  local who = UnitGUID and UnitGUID("player") or UnitName("player")
  local none = Enum and Enum.AddOnEnableState and Enum.AddOnEnableState.None or 0
  if A.GetAddOnEnableState(name, who) == none then return false end
  return A.IsAddOnLoadable(name, who) == true
end

local modules = {}
for _, m in ipairs(ns.QOL_MODULES) do modules[m.key] = m end

-- A module on by default only on some WoW accounts (default = "account"): the accounts where one of these characters
-- plays (this account's characters are in its own saved variables, Clara's settings being saved per WoW account)
local DEFAULT_ACCOUNT = { ["xxjeanne darkxx"] = true, ["gauffre bleue"] = true }
local function Lowered(text)
  if type(text) ~= "string" or (issecretvalue and issecretvalue(text)) then return nil end
  return (text:match("^([^%-]+)") or text):gsub("^%s+", ""):gsub("%s+$", ""):lower()
end
local function ThisAccount(sv)
  if type(sv) == "table" and type(sv.accountChars) == "table" then
    for name in pairs(sv.accountChars) do
      if DEFAULT_ACCOUNT[Lowered(name) or ""] then return true end
    end
  end
  -- (this character, at its first login: not among them yet)
  if ns.Id and ns.Id.Me then
    local ok, _, _, whole = pcall(ns.Id.Me)
    if ok and DEFAULT_ACCOUNT[Lowered(whole) or ""] then return true end
  end
  -- (the gold tracker's characters of this account)
  local money = type(ClaraMoneyDB) == "table" and ClaraMoneyDB or nil
  if money and type(money.me) == "string" and type(money.chars) == "table" then
    for _, rec in pairs(money.chars) do
      if type(rec) == "table" and rec.a == money.me and type(rec.n) == "string" then
        local whole = rec.n
        if type(rec.s) == "string" and rec.s ~= "" and not whole:lower():find(" " .. rec.s:lower(), 1, true) then
          whole = whole .. " " .. rec.s
        end
        if DEFAULT_ACCOUNT[Lowered(whole) or ""] then return true end
      end
    end
  end
  return false
end
ns.QolThisAccount = ThisAccount -- (for the tests)

-- Wanted? Turned off (sv.qol[key] == false) or on (true, for a module off by default) by hand, else its default
local function Wanted(key)
  local sv = type(ClaraComboPointsDB) == "table" and ClaraComboPointsDB or nil
  local qol = sv and type(sv.qol) == "table" and sv.qol or nil
  local set = qol and qol[key]
  if set == false then return false end
  if set == true then return true end
  local m = modules[key]
  if m and m.default == "account" then return ThisAccount(sv) end
  return true
end

-- Where each module stands this session: "on" (built in, running), "standalone" (its addon runs
-- instead), "off" (turned off), "unavailable" (not WoW Forever). Decided once, as the files load.
local state = {}
for _, m in ipairs(ns.QOL_MODULES) do
  if not ns.FOREVER then
    state[m.key] = "unavailable"
  elseif ns:StandaloneRuns(m.standalone) then
    state[m.key] = "standalone"
  elseif not Wanted(m.key) then
    state[m.key] = "off"
  else
    state[m.key] = "on"
  end
end

function ns:QolState(key) return state[key] end
function ns:QolRuns(key) return state[key] == "on" end

-- Its own addon runs this session, and the built-in one takes over from the next reload?
function ns:QolTakesOver(key)
  return modules[key].standalone ~= nil and not modules[key].keep and state[key] == "standalone" and Wanted(key)
end

-- A module's own addon turned off (or back on) for this character, from the next reload; the
-- ones turned off here are kept (sv.qolTookOver[key][character], the character by its GUID), to be turned back on.
-- (An earlier version's, by "First-Realm": this character's when it can be told, Identity.lua; never by a first name
-- alone otherwise.)
local function Me()
  local guid = UnitGUID and UnitGUID("player")
  if issecretvalue and issecretvalue(guid) then guid = nil end
  return guid, guid
end
local function TookOver(key)
  local _, me = Me()
  local list = ns.sv and ns.sv.qolTookOver and ns.sv.qolTookOver[key]
  if me == nil or list == nil then return false end
  if list[me] == nil and ns.Id then
    local myKey = ns.Id.Me()
    for k, v in pairs(list) do
      if v == true and not ns.Id.IsGUID(k) and myKey and ns.Id.Migrate(k) == myKey then
        list[k], list[me] = nil, true
        break
      end
    end
  end
  return list[me] == true
end
local function StandaloneOn(m, on)
  local A, name, me = C_AddOns, Me()
  if not (A and A.EnableAddOn and A.DisableAddOn and name and ns.sv) then return end
  -- (the character as the game's addon list and StandaloneRuns name it: its GUID. By its first name alone, a WoW
  -- Forever character, "First Surname", was not the one turned off: its own addon ran again at each login)
  local who = name
  if on then
    if not TookOver(m.key) then return end -- (turned off by hand: left so)
    A.EnableAddOn(m.standalone, who)
    ns.sv.qolTookOver[m.key][me] = nil
    if next(ns.sv.qolTookOver[m.key]) == nil then ns.sv.qolTookOver[m.key] = nil end
    if next(ns.sv.qolTookOver) == nil then ns.sv.qolTookOver = nil end
  else
    A.DisableAddOn(m.standalone, who)
    ns.sv.qolTookOver = ns.sv.qolTookOver or {}
    ns.sv.qolTookOver[m.key] = ns.sv.qolTookOver[m.key] or {}
    ns.sv.qolTookOver[m.key][me] = true
  end
  if A.SaveAddOns then A.SaveAddOns() end
end

-- Modules no longer built in: their own addon, turned off here for a character while the built-in one ran,
-- turned back on as that character logs in (from its next reload); the ones turned off by hand stay off
local GONE = {
  { key = "nodesight", standalone = "NodeSight" },
  { key = "enhancedraidframes", standalone = "EnhancedRaidFrames" },
  { key = "doesitdie", standalone = "DoesItDie" },
  { key = "whatstraining", standalone = "WhatsTraining" },
}
ns.QOL_GONE = GONE -- (for the tests)
local GONE_SAVED = { "nodesight", "lofplus", "names", "barscale", "enhancedraidframes", "doesitdie", "whatstraining" }

-- At login: the own addons that run this session are turned off for the next ones.
local takeOver = CreateFrame("Frame")
takeOver:RegisterEvent("PLAYER_LOGIN")
takeOver:SetScript("OnEvent", function(self)
  self:UnregisterEvent("PLAYER_LOGIN")
  for _, m in ipairs(ns.QOL_MODULES) do
    if ns:QolTakesOver(m.key) then StandaloneOn(m, false) end
  end
  for _, m in ipairs(GONE) do StandaloneOn(m, true) end
  -- (their on/off switches dropped)
  local qol = ns.sv and ns.sv.qol
  if type(qol) == "table" then
    for _, key in ipairs(GONE_SAVED) do qol[key] = nil end
    if next(qol) == nil then ns.sv.qol = nil end
  end
end)

-- Turned on or off: from the next session (a module cannot be loaded or unloaded midway). A
-- module that takes over: its own addon turned off with it on (while that one runs), back on
-- with it off.
function ns:QolEnabled(key) return Wanted(key) end
function ns:SetQolEnabled(key, on)
  self.sv.qol = self.sv.qol or {}
  local m = modules[key]
  if on then
    self.sv.qol[key] = (m and m.default) and true or nil -- (a module off by default: on kept)
  else
    self.sv.qol[key] = false
  end
  if next(self.sv.qol) == nil then self.sv.qol = nil end
  if m.standalone and not m.keep and state[key] ~= "unavailable" then
    if not on then
      StandaloneOn(m, true)
    elseif state[key] == "standalone" then
      StandaloneOn(m, false)
    end
  end
  self:RefreshQol()
end

-- A module's options: its own panel (set by the module), else its page in the game's options.
local openers = {}
function ns:SetQolOpener(key, fn) openers[key] = fn end
function ns:OpenQol(key)
  if openers[key] then return openers[key]() end
end
function ns:CanOpenQol(key) return openers[key] ~= nil end
-- Fishing: Easy Fishing's page while it runs, else Clara's own page (its fishing mode box); UnitScan: its page
openers.fishing = function()
  if state.fishing == "standalone" then ns:OpenSettingsTo("Easy Fishing") else ns:OpenSettingsTo(ns.settingsCategory) end
end
openers.unitscan = function() if ns.OpenScanPage then ns:OpenScanPage() end end

-- A module's main switches, on its page of its theme's page of Clara Combo Points' options:
-- { { label = locale key, get = function, set = function(on) }, ... }
ns.qolSwitches = {}
function ns:SetQolSwitches(key, list) self.qolSwitches[key] = list end

---------------------------------------------------------------------------
-- The modules in the game's options (Esc > Options > AddOns > Clara Combo Points), one page per
-- theme: each module of the theme, where it stands, its box (on or off from the next reload), what
-- it does, its main switches and a button to its own pages, which are under the theme's page.
---------------------------------------------------------------------------
local THEMES = { "combat", "chat", "interface", "quests", "economy" }
ns.qolThemes, ns.qolThemePages = {}, {}
local refreshers = {}

function ns:RefreshQol()
  for _, fn in ipairs(refreshers) do fn() end
end
function ns:OnQolRefresh(fn) refreshers[#refreshers + 1] = fn end -- (the options window's Improvements tab too)

-- The modules whose box waits for a reload (turned on or off, or taking over from their own addon)
if ns.AddReloadCheck then ns:AddReloadCheck(function()
  local names = {}
  for _, m in ipairs(ns.QOL_MODULES or {}) do
    local now, wanted = state[m.key], ns:QolEnabled(m.key)
    if (now == "on" and not wanted) or (now == "off" and wanted) or (now == "standalone" and wanted and not m.keep) then
      names[#names + 1] = m.name
    end
  end
  return names
end) end

-- What a module's state says, in a line.
function ns:QolStatusText(m)
  local now = state[m.key]
  local wanted = self:QolEnabled(m.key)
  if now == "unavailable" then return L.QOL_UNAVAILABLE end
  if now == "standalone" and wanted and not m.keep then return L.QOL_TAKEOVER:format(m.name, m.name) end
  if now == "standalone" then return L.QOL_STANDALONE:format(m.title or m.name) end
  if now == "on" and not wanted then return L.QOL_OFF_NEXT end
  if now == "off" and wanted then return L.QOL_ON_NEXT end
  return now == "on" and L.QOL_ON or L.QOL_OFF
end

local function Click() if SOUNDKIT and PlaySound then PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) end end

-- One module on its theme's page; the block's height for where it stands
local function Block(sheet, m, page)
  local check = CreateFrame("CheckButton", nil, sheet, "UICheckButtonTemplate")
  check:SetSize(26, 26)
  local text = check.Text or check.text
  text:SetFontObject("GameFontNormalLarge")
  check:SetScript("OnClick", function(self)
    Click()
    ns:SetQolEnabled(m.key, self:GetChecked())
    if m.reloadAsk and ns.Ask then -- (Luna: one click, then the reload it needs, offered at once)
      ns:Ask(L.QOL_RELOAD_NOW:format(m.name), false,
        { L.RELOAD_UI, function() if C_UI and C_UI.Reload then C_UI.Reload() else ReloadUI() end end }, { L.ALTS_NOT_NOW })
    end
  end)
  local open = CreateFrame("Button", nil, sheet, "UIPanelButtonTemplate")
  open:SetSize(150, 22)
  open:SetScript("OnClick", function() ns:OpenQol(m.key) end)
  local status = sheet:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
  status:SetJustifyH("LEFT")
  status:SetWordWrap(true)
  local about = sheet:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  about:SetJustifyH("LEFT")
  about:SetWordWrap(true)
  about:SetTextColor(.82, .82, .85)
  local switches = {}
  for n, sw in ipairs(ns.qolSwitches[m.key] or {}) do
    local c = CreateFrame("CheckButton", nil, sheet, "UICheckButtonTemplate")
    c:SetSize(22, 22)
    local label = c.Text or c.text
    label:SetFontObject("GameFontHighlightSmall")
    c:SetScript("OnClick", function(self)
      Click()
      sw.set(self:GetChecked() and true or false)
      ns:RefreshQol()
    end)
    switches[n] = { check = c, label = label, sw = sw }
  end
  page["check_" .. m.key], page["open_" .. m.key] = check, open
  return function(y, width) -- (its widgets placed from y down; the next block's y)
    local now = state[m.key]
    text:SetText(L["QOL_NAV_" .. m.key:upper()] or m.name)
    check:SetChecked(ns:QolEnabled(m.key))
    check:SetEnabled(now ~= "unavailable")
    check:ClearAllPoints()
    check:SetPoint("TOPLEFT", sheet, "TOPLEFT", 4, y)
    open:SetText(L.QOL_OPEN)
    open:SetEnabled((now == "on" or now == "standalone") and openers[m.key] ~= nil)
    open:ClearAllPoints()
    open:SetPoint("TOPRIGHT", sheet, "TOPLEFT", width - 4, y - 2)
    status:SetText(ns:QolStatusText(m))
    status:SetTextColor(now == "on" and .25 or 1, now == "on" and .82 or .82, now == "on" and .25 or 0)
    status:SetWidth(width - 34)
    status:ClearAllPoints()
    status:SetPoint("TOPLEFT", sheet, "TOPLEFT", 32, y - 26)
    about:SetText(L["QOL_ABOUT_" .. m.key:upper()] or "")
    about:SetWidth(width - 34)
    about:ClearAllPoints()
    about:SetPoint("TOPLEFT", status, "BOTTOMLEFT", 0, -4)
    y = y - 26 - (status:GetStringHeight() or 12) - 4 - (about:GetStringHeight() or 12) - 4
    for _, s in ipairs(switches) do
      local shown = now == "on"
      s.check:SetShown(shown)
      if shown then
        s.label:SetText(L[s.sw.label] or s.sw.label)
        s.check:SetChecked(s.sw.get() and true or false)
        s.check:ClearAllPoints()
        s.check:SetPoint("TOPLEFT", sheet, "TOPLEFT", 30, y)
        y = y - 22
      end
    end
    return y - 18
  end
end

ns.QolBlock = Block -- (the options window's Improvements tab shows the same, one module a page: Options.lua)

-- A theme's page: its title, a line on the boxes, its modules (they scroll), Reload UI
local function BuildTheme(page, theme)
  page.built = true
  local title = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightHuge")
  title:SetPoint("TOPLEFT", 7, -22)
  local rule = page:CreateTexture(nil, "ARTWORK")
  rule:SetAtlas("Options_HorizontalDivider", true)
  rule:SetPoint("TOP", 0, -50)
  local hint = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  hint:SetPoint("TOPLEFT", 14, -60)
  hint:SetPoint("RIGHT", -14, 0)
  hint:SetJustifyH("LEFT")
  hint:SetWordWrap(true)
  hint:SetTextColor(.6, .6, .65)
  local reload = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
  reload:SetSize(200, 24)
  reload:SetPoint("BOTTOMLEFT", 14, 8)
  reload:SetScript("OnClick", function() if C_UI and C_UI.Reload then C_UI.Reload() else ReloadUI() end end)
  local scroll = CreateFrame("ScrollFrame", nil, page, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 10, -86)
  scroll:SetPoint("BOTTOMRIGHT", -30, 40)
  local sheet = CreateFrame("Frame", nil, scroll)
  sheet:SetSize(1, 1)
  scroll:SetScrollChild(sheet)
  page.scroll, page.sheet = scroll, sheet
  local blocks = {}
  for _, m in ipairs(ns.QOL_MODULES) do
    if m.theme == theme then blocks[#blocks + 1] = Block(sheet, m, page) end
  end
  local function Lay()
    local width = scroll:GetWidth() or 0
    if width <= 0 then width = 600 end
    sheet:SetWidth(width)
    title:SetText(L["QOL_THEME_" .. theme:upper()])
    hint:SetText(L.QOL_HINT)
    reload:SetText(L.RELOAD_UI)
    local y = -4
    for _, lay in ipairs(blocks) do y = lay(y, width) end
    sheet:SetHeight(math.max(1, -y))
    if scroll.UpdateScrollChildRect then scroll:UpdateScrollChildRect() end
  end
  refreshers[#refreshers + 1] = function() if page:IsVisible() then Lay() end end
  scroll:SetScript("OnSizeChanged", function() if page:IsVisible() then Lay() end end)
  page.Lay = Lay
end

---------------------------------------------------------------------------
-- Each theme's settings, first under its page: pages with the game's own controls (its check boxes, sliders,
-- dropdowns, as on the game's pages), each on one subject, Clara's settings of that subject and Leatrix Plus's
-- (Modules/LeatrixPlus/SettingsPages.lua) together; the System page under Clara itself, after the themes. No page
-- opens another window of options: everything is here. leatrix: only while Leatrix Plus runs (only its settings
-- there); canvas: a page of Clara's own frame (its name in ns: made by SettingsPage.lua).
---------------------------------------------------------------------------
local THEME_PAGES = {
  combat = { { id = "combat.frames", name = "TP_COMBAT_FRAMES" } },
  chat = { { id = "chat.window", name = "TP_CHAT_WINDOW" }, { id = "chat.social", name = "TP_CHAT_SOCIAL" } },
  interface = { { id = "interface.general", name = "TP_INTERFACE_GENERAL" },
    { id = "interface.minimap", name = "TP_INTERFACE_MINIMAP", leatrix = true },
    { id = "interface.text", name = "TP_INTERFACE_TEXT", leatrix = true } },
  quests = { { id = "quests.auto", name = "TP_QUESTS_AUTO" } },
  economy = { { id = "economy.items", name = "TP_ECONOMY_ITEMS" }, { id = "economy.gold", name = "TP_ECONOMY_GOLD" },
    { id = "economy.profcd", name = "TP_ECONOMY_PROFCD", canvas = "ProfCDPage" } },
}
ns.themePages = {} -- id -> { category, layout } (a canvas: { category, frame })

local function MakeThemePage(parent, spec)
  if spec.leatrix and not ns:QolRuns("leatrix") then return end
  if not (parent and Settings) then return end
  local name = L[spec.name] or spec.name
  if spec.canvas then
    local frame = ns[spec.canvas]
    if not (frame and Settings.RegisterCanvasLayoutSubcategory) then return end
    local ok, category = pcall(Settings.RegisterCanvasLayoutSubcategory, parent, frame, name)
    if ok and category then ns.themePages[spec.id] = { category = category, frame = frame } end
    return
  end
  if not Settings.RegisterVerticalLayoutSubcategory then return end
  local ok, category, layout = pcall(Settings.RegisterVerticalLayoutSubcategory, parent, name)
  if ok and category then ns.themePages[spec.id] = { category = category, layout = layout } end
end

for _, theme in ipairs(THEMES) do
  local page = CreateFrame("Frame")
  page:Hide()
  function page:OnRefresh()
    if not ns.sv then return end
    if not self.built then BuildTheme(self, theme) end
    self.Lay()
  end
  page:SetScript("OnShow", page.OnRefresh)
  ns.qolThemePages[theme] = page
  if ns.settingsCategory and Settings and Settings.RegisterCanvasLayoutSubcategory then
    local ok, category = pcall(Settings.RegisterCanvasLayoutSubcategory, ns.settingsCategory, page,
      L["QOL_THEME_" .. theme:upper()])
    if ok and category then
      ns.qolThemes[theme] = category
      for _, spec in ipairs(THEME_PAGES[theme] or {}) do MakeThemePage(category, spec) end
    end
  end
end
-- System: one page, under Clara (no module of its own)
if ns.settingsCategory and Settings and Settings.RegisterVerticalLayoutSubcategory then
  local ok, category, layout = pcall(Settings.RegisterVerticalLayoutSubcategory, ns.settingsCategory, L.QOL_THEME_SYSTEM)
  if ok and category then ns.themePages["system"] = { category = category, layout = layout } end
end

-- The subject pages' boxes and sliders of Clara's: told again when a value changes elsewhere (ns:RefreshSettingsPage:
-- the fishing mode from the professions window, Shift+Space given back after the player bound the key...), so a page
-- open at that moment shows it
ns.themeSettings = {}
function ns:RefreshThemeSettings()
  for _, setting in ipairs(self.themeSettings) do
    if setting.NotifyUpdate then pcall(setting.NotifyUpdate, setting) end
  end
end

function ns:ThemePage(id)
  local p = self.themePages[id]
  if p then return p.category, p.layout end
end

local function Shown(init, shown)
  if not (init and shown) then return end
  if init.AddShownPredicate then
    init:AddShownPredicate(function() return shown() and true or false end)
  elseif init.AddModifyPredicate then
    init:AddModifyPredicate(function() return shown() and true or false end)
  end
end

-- A section's title on a page (shown: only while it says so)
function ns:ThemeHeader(id, text, shown)
  local _, layout = self:ThemePage(id)
  if layout and layout.AddInitializer and CreateSettingsListSectionHeaderInitializer then
    local init = CreateSettingsListSectionHeaderInitializer(text)
    if shown and init and init.AddShownPredicate then Shown(init, shown) end
    layout:AddInitializer(init)
    return init
  end
end

-- A button on a page (its row's name, the button's text)
function ns:ThemeButton(id, name, text, onClick, tooltip)
  local _, layout = self:ThemePage(id)
  if layout and layout.AddInitializer and CreateSettingsButtonInitializer then
    local init = CreateSettingsButtonInitializer(name or "", text, onClick, tooltip, true)
    layout:AddInitializer(init)
    return init
  end
end

-- A box of Clara's on a page: { key = its text's key (its name: key .. "_NAME"; the text itself in its tooltip),
-- get = function(ns), set = function(ns, on), shown = function (shown only while it says so), var = its setting's name,
-- default = its feature's default (true or false; "current": whatever it is, the game's Defaults button leaving it) }
function ns:ThemeBox(id, spec)
  local category = self:ThemePage(id)
  if not (category and Settings.RegisterProxySetting and Settings.CreateCheckbox) then return end
  local VarType = Settings.VarType or {}
  local function Get() return ns.sv and spec.get(ns) and true or false end
  local setting = Settings.RegisterProxySetting(category, "Clara_" .. (spec.var or spec.key), VarType.Boolean or "boolean",
    L[spec.key .. "_NAME"] or L[spec.key] or spec.key, spec.default ~= false,
    Get,
    function(on) if ns.sv then spec.set(ns, on and true or false) end end)
  if spec.default == "current" and setting then setting.GetDefaultValue = function() return Get() end end
  if setting then ns.themeSettings[#ns.themeSettings + 1] = setting end
  local init = Settings.CreateCheckbox(category, setting, L[spec.key .. "_NAME"] and L[spec.key] or nil)
  Shown(init, spec.shown)
  return init, setting
end

-- A slider of Clara's: { key, get, set, min, max, step, format = function(value) -> its text, shown, var }
function ns:ThemeSlider(id, spec)
  local category = self:ThemePage(id)
  if not (category and Settings.RegisterProxySetting and Settings.CreateSlider and Settings.CreateSliderOptions) then return end
  local VarType = Settings.VarType or {}
  local setting = Settings.RegisterProxySetting(category, "Clara_" .. (spec.var or spec.key), VarType.Number or "number",
    L[spec.key .. "_NAME"] or L[spec.key] or spec.key, spec.default or spec.min,
    function() return ns.sv and spec.get(ns) or spec.min end,
    function(v) if ns.sv then spec.set(ns, v) end end)
  if setting then ns.themeSettings[#ns.themeSettings + 1] = setting end
  local options = Settings.CreateSliderOptions(spec.min, spec.max, spec.step or 1)
  local label = MinimalSliderWithSteppersMixin and MinimalSliderWithSteppersMixin.Label
  if spec.format and options.SetLabelFormatter and label and label.Right then options:SetLabelFormatter(label.Right, spec.format) end
  local init = Settings.CreateSlider(category, setting, options, L[spec.key .. "_NAME"] and L[spec.key] or nil)
  Shown(init, spec.shown)
  return init, setting
end

-- The page a module's own pages go under: its theme's (else Clara Combo Points' own)
function ns:QolCategory(key)
  local m = modules[key]
  return m and self.qolThemes[m.theme] or self.settingsCategory
end
function ns:QolCategoryID(key)
  local category = self:QolCategory(key)
  return category and category:GetID() or nil
end

-- The game's options opened on a page (from a click: not in combat). category: the page, or the
-- name of another addon's page (found among the game's options; none found: nothing opens).
function ns:OpenSettingsTo(category)
  if type(category) == "string" then
    category = SettingsPanel and SettingsPanel.GetCategory and SettingsPanel:GetCategory(category)
  end
  if not category or InCombatLockdown() or not (Settings and Settings.OpenToCategory) then return end
  local id = category.GetID and category:GetID() or category
  Settings.OpenToCategory(id)
end
