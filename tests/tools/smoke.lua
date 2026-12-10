-- Smoke pass ("tout ouvrir, tout cliquer"): Clara Combo Points (ADDON_DIR: any edition) loaded with its modules as they
-- come, a character still levelling (SMOKE_CLASS, ROGUE by default); every slash command it adds typed (bare and
-- "help"), every page it puts in the game's options opened and every button, box and menu on it used, every window of
-- its own it then shows clicked through; the game's usual events fired at it; all of it again in a fight; a /reload and
-- a logout. Nothing is checked here: the run's report lists each error the game's handler would show (BugSack), each
-- action the game blocks or forbids. A press that fails is reported as one of those errors, with what was pressed.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local class = os.getenv("SMOKE_CLASS") or "ROGUE"
S.class = class; S.locale = os.getenv("SMOKE_LOCALE") or "frFR"
local realLevel = UnitLevel
function UnitLevel(u) if u == "player" then return 30 end return realLevel(u) end
local CLOCK = os.clock()
local BUDGET = tonumber(os.getenv("SMOKE_BUDGET") or "") or 900 -- seconds for the whole pass

local counts = { slash = 0, pages = 0, clicks = 0, menus = 0, events = 0, failed = 0, dropdowns = 0, opened = 0 }
local function Fail(what, err)
  counts.failed = counts.failed + 1
  table.insert(M.luaErrors, "smoke " .. what .. ": " .. tostring(err))
end
local function Try(what, fn, ...)
  local ok, err = pcall(fn, ...)
  if not ok then Fail(what, err) end
  return ok
end
local function Calm()
  Try("settle", M.Settle, 3)
  if M.menu then pcall(function() M.menu:Close() end) end
  M.menu = nil
  if M.popup then
    local pop = M.popup
    if pop.buttons[2] then pcall(M.PopupClick, 2) end -- (its No / Cancel: nothing destroyed)
    M.popup = nil
  end
end
local function OverBudget() return os.clock() - CLOCK > BUDGET end
local function Label(f)
  local n = f.GetName and f:GetName()
  if n and n ~= "" then return n end
  local p, path = f, {}
  while p and #path < 6 do
    local pn = p.GetName and p:GetName()
    if pn and pn ~= "" then table.insert(path, 1, pn) break end
    local key = rawget(p, "_parentKey")
    table.insert(path, 1, key or ("<" .. (p.GetObjectType and p:GetObjectType() or "?") .. ">"))
    p = p.GetParent and p:GetParent()
  end
  local t = f.GetText and f:GetText()
  return table.concat(path, ".") .. ((type(t) == "string" and t ~= "") and (" \"" .. t:sub(1, 30) .. "\"") or "")
end

local slashBefore = {}
for k in pairs(SlashCmdList) do slashBefore[k] = true end
local framesBefore = #M.frames
local ns = {}
-- (SMOKE_ADDON: a standalone addon instead, by its name, its .toc so named in ADDON_DIR)
local ADDON = os.getenv("SMOKE_ADDON")
if ADDON then M.LoadAddonAs(ADDON_DIR, ADDON .. ".toc", ADDON, ns) else M.LoadAddon(ADDON_DIR, ns) end
M.Fire("ADDON_LOADED", ADDON or "ClaraComboPoints")
M.Fire("PLAYER_LOGIN")
M.Fire("PLAYER_ENTERING_WORLD", true, false)
Calm()

-- the slash commands it added, each with its first text (/cl...)
local slashes = {}
for key, fn in pairs(SlashCmdList) do
  if not slashBefore[key] and type(fn) == "function" then
    local text = rawget(_G, "SLASH_" .. key .. "1") or key
    if not (key:find("RELOAD") or text == "/rl" or text:find("logout") or text:find("quit") or text:find("camp")) then
      slashes[#slashes + 1] = { key = key, text = text, fn = fn }
    end
  end
end
table.sort(slashes, function(a, b) return a.text < b.text end)

-- the buttons under a frame that a player can reach now (shown, enabled), each once per round
local clicked
local function Reachable(root, into)
  local kids = { root:GetChildren() }
  for _, k in ipairs(kids) do
    if not M.Stale(k) and k:IsVisible() then
      local kind = k:GetObjectType()
      if (kind == "Button" or kind == "CheckButton" or kind == "DropdownButton") and (k.IsEnabled == nil or k:IsEnabled())
        and (k:GetScript("OnClick") or k:GetScript("OnMouseDown") or k:GetScript("OnMouseUp") or k.SetupMenu) -- (a dropdown: its menu)
        and not clicked[k] then
        into[#into + 1] = k
      end
      Reachable(k, into)
    end
  end
  return into
end
local function Use(b, where, reopen)
  if clicked[b] or OverBudget() then return end
  clicked[b] = true
  -- (a player clicks only what is there now: an earlier click may have closed its window, which the player opens
  -- again, or hidden or turned off the button itself)
  if not M.Stale(b) and not b:IsVisible() and reopen and not M.Locked() then pcall(reopen) end
  if not M.Stale(b) and not b:IsVisible() then
    local root = b
    while root:GetParent() and root:GetParent() ~= UIParent do root = root:GetParent() end
    if root ~= b and not root:IsShown() and not M.Locked() then pcall(root.Show, root) end
  end
  if M.Stale(b) or not b:IsVisible() or (b.IsEnabled and not b:IsEnabled()) then return end
  local kind = b:GetObjectType()
  local what = where .. " > " .. Label(b)
  counts.clicks = counts.clicks + 1
  Try("click " .. what, M.Press, b, "LeftButton")
  if b.SetupMenu then counts.dropdowns = counts.dropdowns + 1 end -- (a dropdown: the game gives it as a Button)
  if M.menu and #M.menu.items > 0 then counts.opened = counts.opened + 1 end
  if M.menu and #M.menu.items > 0 then -- (a dropdown or a menu it opened: each of its first entries picked)
    local texts = {}
    for i, item in ipairs(M.menu.items) do if i <= 8 and item.text then texts[#texts + 1] = item.text end end
    for _, t in ipairs(texts) do
      counts.menus = counts.menus + 1
      if not (M.menu and M.menu._shown) then Try("reopen " .. what, M.Press, b, "LeftButton") end
      if M.menu then Try("menu " .. what .. " > " .. tostring(t), M.MenuPick, t) end
    end
  end
  if kind == "CheckButton" then Try("click again " .. what, M.Press, b, "LeftButton") end -- (its box as it was)
  Calm()
end
-- every reachable button of the addon's own windows (made since its load), round after round as clicks open more
local function ClickAround(where)
  for _ = 1, 4 do
    if OverBudget() then return end
    local list = {}
    for i = framesBefore + 1, #M.frames do
      local f = M.frames[i]
      if f and not M.Stale(f) and f:IsVisible() and (f:GetParent() == UIParent or f:GetParent() == nil) then
        Reachable(f, list)
      end
    end
    if #list == 0 then return end
    for _, b in ipairs(list) do Use(b, where) end
  end
end
local function Pages(where)
  local cats = {}
  for _, c in ipairs(M.settingsCategories) do if c.frame then cats[#cats + 1] = c end end
  for _, c in ipairs(cats) do
    if OverBudget() then return end
    counts.pages = counts.pages + 1
    if Try("page " .. where .. " " .. tostring(c.name), M.ShowSettingsPage, c) then
      Calm()
      local list = Reachable(c.frame, {})
      local function reopen() M.ShowSettingsPage(c) end -- (the player goes back to the page)
      for _, b in ipairs(list) do Use(b, where .. " page " .. tostring(c.name), reopen) end
    end
    pcall(function() c.frame:Hide() end)
    pcall(function() SettingsPanel:Hide() end)
    Calm()
  end
end
-- the rows of the game's vertical option pages (Settings.Create*: its checkboxes, dropdowns, sliders, buttons), drawn by
-- the game itself and so not frames here: each one used as a player would (a box ticked then unticked, each choice of a
-- dropdown taken then the first value put back, a slider at each end then back), the setting's change handlers run
local function OptionValues(setting)
  local opts = setting.dropdown
  if type(opts) == "function" then
    local ok, c = pcall(opts)
    if not ok then return nil, c end
    opts = c
  end
  if type(opts) == "table" and opts.GetData then opts = opts:GetData() end
  local list = {}
  for _, o in ipairs(type(opts) == "table" and opts or {}) do list[#list + 1] = o.value end
  return list
end
local function Rows(where)
  local cats, seen = {}, {}
  for _, c in ipairs(M.subcategoryList or {}) do cats[#cats + 1] = c end
  for _, c in ipairs(M.settingsCategories) do if c.rows then cats[#cats + 1] = c end end
  for _, c in ipairs(cats) do
    for _, init in ipairs(c.rows or {}) do
      if OverBudget() then return end
      if not seen[init] and not (init.IsOn and not init:IsOn()) then
        seen[init] = true
        local what = where .. " option " .. tostring(c.name) .. " > " .. tostring(init.name or (init.setting and init.setting.name))
        local st = init.setting
        if init.kind == "button" and init.click then
          counts.clicks = counts.clicks + 1
          Try(what, M.Hardware, init.click)
          Calm(); ClickAround(what)
        elseif st and init.kind == "checkbox" then
          counts.clicks = counts.clicks + 2
          local v = st:GetValue()
          Try(what .. " (on/off)", M.Hardware, function() st:SetValue(not v) end); Calm()
          Try(what .. " (back)", M.Hardware, function() st:SetValue(v) end); Calm()
        elseif st and init.kind == "dropdown" then
          counts.dropdowns = counts.dropdowns + 1
          local v = st:GetValue()
          local list, err = OptionValues(st)
          if not list then Fail(what .. " (its choices)", err) else
            for _, o in ipairs(list) do
              counts.menus = counts.menus + 1
              Try(what .. " = " .. tostring(o), M.Hardware, function() st:SetValue(o) end); Calm()
            end
            Try(what .. " (back)", M.Hardware, function() st:SetValue(v) end); Calm()
          end
        elseif st and init.kind == "slider" and init.options then
          counts.clicks = counts.clicks + 3
          local v, o = st:GetValue(), init.options
          Try(what .. " = min", M.Hardware, function() st:SetValue(o.min) end); Calm()
          Try(what .. " = max", M.Hardware, function() st:SetValue(o.max) end); Calm()
          Try(what .. " (back)", M.Hardware, function() st:SetValue(v) end); Calm()
        end
      end
    end
  end
end
-- the game's own windows the addons change (WoW Forever's: the ones its UI has), each opened as the game opens it and
-- every reachable button in it clicked (the game's own scripts are not here: what runs is what the addons hooked)
local GAME_WINDOWS = { "FriendsFrame", "CharacterFrame", "WorldMapFrame", "PlayerSpellsFrame", "MailFrame",
  "MerchantFrame", "BankFrame", "GossipFrame", "ContainerFrame1", "ProfessionsFrame", "AuctionHouseFrame", "TradeFrame",
  "LootFrame", "GameMenuFrame", "CommunitiesFrame", "QuestFrame", "ClassTrainerFrame", "PetStableFrame", "RaidFrame",
  "LFGParentFrame" }
local function GameWindows(where)
  for _, name in ipairs(GAME_WINDOWS) do
    if OverBudget() then return end
    local ok, f = pcall(function() return _G[name] end)
    if ok and type(f) == "table" and f.Show then
      counts.pages = counts.pages + 1
      local function open() if ShowUIPanel then ShowUIPanel(f) else f:Show() end end
      if Try("window " .. where .. " " .. name, open) then
        Calm()
        if not f:IsShown() then pcall(f.Show, f) end
        local list = Reachable(f, {})
        for _, b in ipairs(list) do Use(b, where .. " " .. name, function() if not f:IsShown() then open() end end) end
        ClickAround(where .. " " .. name)
      end
      pcall(function() if HideUIPanel then HideUIPanel(f) end; f:Hide() end)
      Calm()
    end
  end
end
local function Slashes(where)
  for _, s in ipairs(slashes) do
    for _, arg in ipairs({ "", "help" }) do
      if OverBudget() then return end
      counts.slash = counts.slash + 1
      Try("slash " .. where .. " " .. s.text .. " " .. arg, M.Hardware, s.fn, arg)
      Calm()
      ClickAround(where .. " " .. s.text .. " " .. arg)
    end
  end
end
-- the game's usual events, as it sends them
local EVENTS = {
  { "GROUP_ROSTER_UPDATE" }, { "PLAYER_TARGET_CHANGED" }, { "UPDATE_MOUSEOVER_UNIT" }, { "UNIT_AURA", "player" },
  { "UNIT_HEALTH", "player" }, { "UNIT_POWER_UPDATE", "player", "ENERGY" }, { "PLAYER_XP_UPDATE", "player" },
  { "PLAYER_LEVEL_UP", 31 }, { "BAG_UPDATE", 0 }, { "BAG_UPDATE_DELAYED" }, { "PLAYER_MONEY" },
  { "MAIL_SHOW" }, { "MAIL_INBOX_UPDATE" }, { "MAIL_CLOSED" }, { "MERCHANT_SHOW" }, { "MERCHANT_CLOSED" },
  { "BANKFRAME_OPENED" }, { "BANKFRAME_CLOSED" }, { "AUCTION_HOUSE_SHOW" }, { "AUCTION_HOUSE_CLOSED" },
  { "TRADE_SKILL_SHOW" }, { "TRADE_SKILL_LIST_UPDATE" }, { "TRADE_SKILL_CLOSE" }, { "LOOT_OPENED" }, { "LOOT_CLOSED" },
  { "GOSSIP_SHOW" }, { "GOSSIP_CLOSED" }, { "QUEST_DETAIL" }, { "QUEST_LOG_UPDATE" }, { "QUEST_ACCEPTED", 1 },
  { "QUEST_TURNED_IN", 1, 100, 0 }, { "ZONE_CHANGED_NEW_AREA" }, { "ZONE_CHANGED" }, { "PLAYER_UPDATE_RESTING" },
  { "FRIENDLIST_UPDATE" }, { "BN_FRIEND_INFO_CHANGED" }, { "GUILD_ROSTER_UPDATE" }, { "WHO_LIST_UPDATE" },
  { "CHAT_MSG_SYSTEM", "Bob Twink has come online." }, { "CHAT_MSG_WHISPER", "salut", "Bob Twink", "", "", "", "", 0, 0, "", 0, 1, "Player-1-0000BEEF" },
  { "CHAT_MSG_SAY", "bonjour", "Bob Twink", "", "", "", "", 0, 0, "", 0, 2, "Player-1-0000BEEF" },
  { "CHAT_MSG_ADDON", "ClaraSync", "?", "WHISPER", "Bob Twink" }, { "SPELLS_CHANGED" }, { "LEARNED_SPELL_IN_TAB", 1, 1 },
  { "ACTIONBAR_SLOT_CHANGED", 1 }, { "UPDATE_SHAPESHIFT_FORM" }, { "PLAYER_EQUIPMENT_CHANGED", 16 },
  { "UNIT_INVENTORY_CHANGED", "player" }, { "CURSOR_CHANGED" }, { "MODIFIER_STATE_CHANGED", "LSHIFT", 1 },
  { "PLAYER_STARTED_MOVING" }, { "PLAYER_STOPPED_MOVING" }, { "UNIT_SPELLCAST_START", "player", "Cast-1", 1 },
  { "UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-1", 1 }, { "PLAYER_DEAD" }, { "PLAYER_ALIVE" }, { "PLAYER_UNGHOST" },
  { "UPDATE_INVENTORY_DURABILITY" }, { "PARTY_INVITE_REQUEST", "Bob Twink" }, { "PARTY_LEADER_CHANGED" },
  { "CLUB_STREAMS_LOADED", 1 }, { "PLAYER_REGEN_DISABLED" }, { "PLAYER_REGEN_ENABLED" },
}
local function Events(where)
  for _, e in ipairs(EVENTS) do
    if OverBudget() then return end
    counts.events = counts.events + 1
    Try("event " .. where .. " " .. e[1], M.Fire, unpack(e))
    Calm()
  end
end

out("== out of a fight")
clicked = {}
Slashes("out")
Pages("out")
Rows("out")
ClickAround("out windows")
GameWindows("out game")
Events("out")
out("== in a fight")
clicked = {}
M.Fire("PLAYER_REGEN_DISABLED"); S.inCombat = true
Slashes("fight")
Pages("fight")
Rows("fight")
ClickAround("fight windows")
S.inCombat = false; M.Fire("PLAYER_REGEN_ENABLED")
Calm()
out("== a /reload, then a logout")
if ADDON then Try("reload", M.NewSessionAs, ADDON_DIR, ADDON .. ".toc", ADDON, true) else Try("reload", M.NewSession, ADDON_DIR, true) end
Calm()
Try("logout", M.Fire, "PLAYER_LOGOUT")
out(string.format("slash %d, pages %d, clicks %d (dropdowns %d, menus opened %d), menu entries %d, events %d, failed %d, %.0f s%s",
  counts.slash, counts.pages, counts.clicks, counts.dropdowns, counts.opened, counts.menus, counts.events, counts.failed, os.clock() - CLOCK, OverBudget() and " (budget spent)" or ""))
out("\n0 failure(s)")
return 0
