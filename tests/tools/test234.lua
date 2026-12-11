-- LunaUnitFrames built in (Modules/Luna, on the current oUF): one module of Clara's, off by default except on the WoW
-- account of Xxjeanne Darkxx and Gauffre Bleue; its box asks to reload at once. Off, none of its files runs past its
-- first lines (nothing made, hooked or registered; Clara's own features as they were). On, its frames come at login with
-- no error and nothing the game would refuse; Clara's features follow it: a double left click on its target frame
-- follows the target, Shift + double left click on a member of its party and raid frames follows them, Clara's aggro
-- highlight on its party and raid frames, the PvP timer with its seconds on its player frame, and its raid frame showing
-- the player alone (Luna's "Show solo") makes Clara's Solo Raid Frame step aside. A health that is a secret: shown, no
-- error. A roster change in a fight: Luna's headers update (the game's secure code), Clara's hooks wait for its end.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
local OTHERS = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false,
  leatrix = false, nodesight = false, wst = false, dynamiccam = false, dialogkey = false, xtolevel = false,
  minimapdrawer = false, classicui = false, tullarange = false, names = false, tooltipanchor = false }
local function Qol(extra) local t = {} for k, v in pairs(OTHERS) do t[k] = v end for k, v in pairs(extra or {}) do t[k] = v end return t end

-- (Luna's files: the line of each one's guard, read from the file; their code past it must not run while Luna is off)
local GUARD = {}
do
  local toc = io.open(ADDON_DIR .. "/ClaraComboPoints.toc"):read("*a")
  for rel in toc:gmatch("Modules\\Luna\\([^\r\n]+%.lua)") do
    local f = io.open(ADDON_DIR .. "/Modules/Luna/" .. rel:gsub("\\", "/"))
    local n = 0
    for line in f:lines() do
      n = n + 1
      if line:find("LunaRuns", 1, true) then break end
    end
    f:close()
    GUARD["Modules\\Luna\\" .. rel] = n
  end
end
local function LunaFile(src) return type(src) == "string" and src:match("^@(Modules\\Luna\\.+)$") end

out("== Off (another account): none of Luna's code runs past its guard")
S.class = "WARRIOR"; S.locale = "enUS"; S.level = 60
ClaraComboPointsDB = { qol = Qol(), accountChars = { ["Lia Moon"] = 1, ["Elle Woods"] = 1 } }
local ran = {}
debug.sethook(function()
  local callee = debug.getinfo(2, "S")
  local file = callee and LunaFile(callee.source)
  if file and callee.what ~= "main" and file ~= "Modules\\Luna\\Bootstrap.lua" then ran[file .. ":" .. callee.linedefined] = true end
  local caller = debug.getinfo(3, "Sl")
  file = caller and LunaFile(caller.source)
  if file and file ~= "Modules\\Luna\\Bootstrap.lua" and caller.currentline > (GUARD[file] or 0) then
    ran[file .. ":" .. caller.currentline] = true
  end
end, "c")
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
debug.sethook()
local hasLuna = false
for _, m in ipairs(ns.QOL_MODULES or {}) do if m.key == "luna" then hasLuna = true end end
if not hasLuna then out("(no Luna in this version)"); out(""); out("0 failure(s)"); return end
local list = {}
for k in pairs(ran) do list[#list + 1] = k end
table.sort(list)
check(next(GUARD) ~= nil and GUARD["Modules\\Luna\\Glue.lua"] ~= nil, "Luna's files found in the toc (" .. #(function() local t = {} for k in pairs(GUARD) do t[#t + 1] = k end return t end)() .. ")")
check(#list == 0, "none of Luna's code past its guard (" .. table.concat(list, ", ", 1, math.min(#list, 5)) .. ")")
check(ns.LunaRuns == false and ns:QolRuns("luna") == false and ns.LunaPrivate == nil, "off: ns.LunaRuns false, no private table")
check(rawget(_G, "LUFUnitplayer") == nil and rawget(_G, "LUFHeaderparty") == nil and rawget(_G, "oUF") == nil, "no frame of Luna's, no oUF global")
check(ClaraLunaDB == nil, "Luna's saved settings untouched (nil)")
check(ns.SoloRaidFrameDriver == nil or ns.SoloRaidFrameDriver:GetAttribute("armed") == true, "Clara's Solo Raid Frame armed as before")
check(ns:QolEnabled("luna") == false, "its box unticked")
for _, e in ipairs(M.luaErrors) do out("  error: " .. tostring(e):sub(1, 160)) end
check(#M.luaErrors == 0, "no error")

out("== The account's default")
local function Default(sv) ClaraComboPointsDB = sv return ns.QolThisAccount(sv) end
check(Default({ accountChars = { ["Gauffre Bleue"] = 1 } }) == true, "Gauffre Bleue among this account's characters: on")
check(Default({ accountChars = { ["xxjeanne darkxx-"] = 1, ["Other"] = 1 } }) == true, "Xxjeanne Darkxx (any case, a dash): on")
check(Default({ accountChars = { ["Lia Moon"] = 1 } }) == false, "another account: off")
ClaraMoneyDB = { me = "acc1", chars = { a = { a = "acc1", n = "Gauffre", s = "Bleue" } } }
check(Default({ accountChars = {} }) == true, "the gold tracker's character of this account (Gauffre + Bleue): on")
ClaraMoneyDB = { me = "acc2", chars = { a = { a = "acc1", n = "Gauffre", s = "Bleue" } } }
check(Default({ accountChars = {} }) == false, "the same character on another account: off")
ClaraMoneyDB = nil
ClaraComboPointsDB = { qol = Qol({ luna = false }), accountChars = { ["Gauffre Bleue"] = 1 } }
ns.sv = ClaraComboPointsDB
check(ns:QolEnabled("luna") == false, "unticked on that account: off")
ClaraComboPointsDB = { qol = Qol({ luna = true }), accountChars = { ["Lia Moon"] = 1 } }
ns.sv = ClaraComboPointsDB
check(ns:QolEnabled("luna") == true, "ticked on another account: on")

out("== Its box: one click, then the reload asked at once")
ClaraComboPointsDB = { qol = Qol(), accountChars = { ["Lia Moon"] = 1 } }
ns.sv = ClaraComboPointsDB
local asked
local realAsk = ns.Ask
ns.Ask = function(_, text, _, b1, b2) asked = { text = text, b1 = b1, b2 = b2 } return true end
ns:SetQolEnabled("luna", true)
check(ClaraComboPointsDB.qol and ClaraComboPointsDB.qol.luna == true, "ticked: kept as on (true)")
ns:SetQolEnabled("luna", false)
check(ClaraComboPointsDB.qol and ClaraComboPointsDB.qol.luna == false, "unticked: kept as off (false)")
local sheet = CreateFrame("Frame", nil, UIParent)
local lay = ns.QolBlock and ns.QolBlock(sheet, (function() for _, m in ipairs(ns.QOL_MODULES) do if m.key == "luna" then return m end end end)(), sheet)
if lay then lay(-4, 600) end
local box
for _, k in ipairs({ sheet:GetChildren() }) do if k._kind == "CheckButton" and not box then box = k end end
if box then box:SetChecked(true); box:GetScript("OnClick")(box) end
check(asked and asked.text:find("Luna Unit Frames", 1, true) and asked.b1 and asked.b1[1] == ns.L.RELOAD_UI,
  "its box ticked: the reload asked at once (" .. tostring(asked and asked.text) .. ")")
ns.Ask = realAsk

out("== On: its frames at login, no error, nothing refused")
S.class = "PRIEST"; S.level = 60
M.luaErrors = {}; M.blocked = {}; M.blockedAll = {}
-- (a new session: this character's account is Gauffre Bleue's)
ns = M.NewSession(ADDON_DIR, false, function(saved)
  saved.ClaraComboPointsDB = { qol = Qol(), accountChars = { ["Gauffre Bleue"] = 1 } }
  saved.ClaraLunaDB = nil
end)
local function Timers() local n = 0 while M.timers and #M.timers > 0 and n < 200 do M.RunTimer() n = n + 1 end end
Timers()
local LUF = ns.LunaPrivate
check(ns.LunaRuns == true and type(LUF) == "table" and type(LUF.db) == "table", "on (Gauffre Bleue's account): Luna's settings made")
check(type(ClaraLunaDB) == "table", "kept in Clara's ClaraLunaDB")
local fi = LUF and LUF.frameIndex or {}
check(fi.player and fi.player:GetName() == "LUFUnitplayer" and fi.target and fi.party and fi.raid1, "its frames: player, target, party, raid")
check(fi.player and fi.player.unit == "player" and fi.player.Health ~= nil, "its player frame: the player's, with a health bar")
-- (a first session: Luna unlocked, as the standalone's first run, its frames shown to be placed: units, none)
check(LUF.db.profile.locked == false and fi.party:GetAttribute("child1") and fi.party:GetAttribute("child1"):IsShown()
  and fi.party:GetAttribute("child1"):GetAttribute("unit") == nil, "unlocked at first (Luna's own first run): its frames shown to be placed")
for _, e in ipairs(M.luaErrors) do out("  error: " .. tostring(e):sub(1, 200)) end
check(#M.luaErrors == 0, "no error")
check(#M.blockedAll == 0, "nothing the game would refuse (" .. tostring(M.blockedAll[1]) .. ")")
-- (locked, as from its options)
LUF.db.profile.locked = true
LUF:UpdateMovers()
Timers()
local solo = fi.raid1 and fi.raid1:GetAttribute("child1")
check(solo ~= nil and solo:GetAttribute("unit") == "player" and solo:IsShown(), "locked: its raid frame shows the player alone (its Show solo)")
check(fi.party:GetAttribute("child1") == nil or not fi.party:GetAttribute("child1"):IsShown(), "its party frame: nothing alone")
check(#M.luaErrors == 0 and #M.blockedAll == 0, "no error, nothing refused")

out("== Its options: pages under Clara's, /luna")
check(LUF.settingsCategoryID ~= nil, "Luna's option pages made, under Clara's (" .. tostring(LUF.settingsCategoryID) .. ")")
local opened
local realOpen = ns.OpenSettingsTo
ns.OpenSettingsTo = function(_, id) opened = id end
ns:OpenQol("luna")
check(opened ~= nil and opened == LUF.settingsCategoryID, "Clara's Options button of the module opens them")
ns.OpenSettingsTo = realOpen
check(type(SlashCmdList.LUNAUF) == "function", "/luna, /luf: Luna's command")

out("== Clara's Solo Raid Frame steps aside")
check(ns.LunaShowsSolo and ns.LunaShowsSolo() == true, "Luna shows the player alone")
check(ns.SoloRaidFrameDriver == nil or ns.SoloRaidFrameDriver:GetAttribute("armed") == false, "Clara's Solo Raid Frame not armed")

out("== Double left click on Luna's target frame: follows the target")
S.target = { name = "Lia Moon", player = true, friend = true }
M.Fire("PLAYER_TARGET_CHANGED")
local tf = fi.target
check(tf and tf:GetScript("OnMouseUp") ~= nil, "its target frame hooked")
local now = 100
GetTime = function() return now end
M.casts = {}
local function Press(f, button)
  M.Hardware(function()
    local up = f:GetScript("OnMouseUp")
    if up then up(f, button or "LeftButton") end
    f:Click(button or "LeftButton")
  end)
end
-- (Clara's next timer only: this mock runs timers in the order queued, never waiting their delay; the disarm after half a
-- second must not run before the second click)
local function Until(armed)
  local queued = #(M.timers or {})
  while queued > 0 and not armed() do M.RunTimer(); queued = queued - 1 end
end
Press(tf)
Until(function() return ns.TargetFollowArmed() end)
check(ns.TargetFollowArmed() == true and tf:GetAttribute("type1") == "macro", "the first click: its next click armed (type1 a macro)")
now = now + 0.2
Press(tf)
local followed = false
for _, c in ipairs(M.casts) do if tostring(c):find("^macro:/follow") then followed = true end end
check(followed, "the second: /follow run by the frame's own click (" .. tostring(M.casts[#M.casts]) .. ")")
Timers()
check(tf:GetAttribute("type1") ~= "macro", "then the frame as it was")

out("== A group: Luna's party frame, Shift + double left click follows, the aggro highlight")
S.group = "party"
S.units = S.units or {}
S.units.party1 = { name = "Lia", player = true, friend = true, class = "MAGE" }
M.Fire("GROUP_ROSTER_UPDATE")
Timers()
local member
for i = 1, 5 do
  local b = fi.party:GetAttribute("child" .. i)
  if b and b:GetAttribute("unit") == "party1" then member = b end
end
check(member ~= nil and member:IsShown(), "Lia in Luna's party frame")
check(member and ns.RaidFollowHooked and ns.RaidFollowHooked(member), "her button hooked for the follow")
if member then
  local shift = true
  IsShiftKeyDown = function() return shift end
  M.casts = {}
  now = now + 5
  Press(member)
  Until(function() return ns.RaidFollowArmed() == member end)
  now = now + 0.2
  Press(member)
  local to
  for _, c in ipairs(M.casts) do if tostring(c):find("^macro:/follow") then to = tostring(c) end end
  check(to and to:find("party1", 1, true), "Shift + double left click: /follow her (" .. tostring(to) .. ")")
  IsShiftKeyDown = function() return false end
  Timers()
end
if ns.AggroHighlightPaint then
  UnitThreatSituation = function(u) if u == "party1" then return 3 end return 0 end
  GetThreatStatusColor = function(s) if s == 3 then return 1, 0, 0 end return .7, .7, .7 end
  M.Fire("UNIT_THREAT_SITUATION_UPDATE", "party1")
  local ov = member and ns.AggroHighlightOverlay and ns.AggroHighlightOverlay(member)
  check(ov and ov:IsShown(), "she has the aggro: Clara's highlight on her Luna frame")
  UnitThreatSituation = function() return 0 end
  M.Fire("UNIT_THREAT_SITUATION_UPDATE", "party1")
  check(not (ov and ov:IsShown()), "no more: hidden")
end

out("== A member joins in a fight: Luna's header updates, Clara's hook at the fight's end")
S.inCombat = true
M.Fire("PLAYER_REGEN_DISABLED")
local hooking, realHook = 0, ns.HookRaidFollow
ns.HookRaidFollow = function(...) hooking = hooking + 1 return realHook(...) end
S.units.party2 = { name = "Third", player = true, friend = true, class = "ROGUE" }
M.blocked = {}
M.Fire("GROUP_ROSTER_UPDATE")
Timers()
local third
for i = 1, 5 do
  local b = fi.party:GetAttribute("child" .. i)
  if b and b:GetAttribute("unit") == "party2" then third = b end
end
check(third ~= nil and third:IsShown(), "Third shown by Luna's header in the fight")
check(#M.blocked == 0, "nothing refused (" .. tostring(M.blocked[1]) .. ")")
check(hooking == 0, "Clara hooks nothing in the fight")
S.inCombat = false
M.Fire("PLAYER_REGEN_ENABLED")
Timers()
check(hooking > 0 and third and ns.RaidFollowHooked and ns.RaidFollowHooked(third), "its frames hooked as it ends (Third's too)")
ns.HookRaidFollow = realHook

out("== A secret health on Luna's target frame: shown, no error")
M.luaErrors = {}
S.secretRestrictions = true
S.target = { name = "Boar", attackable = true, health = M.Secret(40), healthMax = M.Secret(100) }
M.Fire("PLAYER_TARGET_CHANGED")
M.Fire("UNIT_HEALTH", "target")
Timers()
for _, e in ipairs(M.luaErrors) do out("  error: " .. tostring(e):sub(1, 200)) end
check(#M.luaErrors == 0, "no error")
S.secretRestrictions = nil

out("== The PvP timer with its seconds on Luna's player frame")
MINUTE_ONELETTER_ABBR = "%d m" -- (the game's text, as its client has it)
local running, left = true, 272000
IsPVPTimerRunning = function() return running end
GetPVPTimer = function() return left end
M.Fire("PVP_TIMER_UPDATE")
local timer = ns.LunaPvpTimer and ns.LunaPvpTimer()
check(timer and timer:IsShown() and timer:GetText() == "4 m 32",
  "\"" .. tostring(timer and timer:GetText()) .. "\": minutes and seconds")
running = false
if timer and timer.ticker and timer.ticker:GetScript("OnUpdate") then timer.ticker:GetScript("OnUpdate")(timer.ticker, 1) end
check(timer and not timer:IsShown(), "the timer over: hidden")

-- (the edition with ClassicUI: its unit frames' looks on the game's frames, which Luna hides; both on)
local hasClassicUI = false
for _, m in ipairs(ns.QOL_MODULES) do if m.key == "classicui" then hasClassicUI = true end end
if hasClassicUI then
  out("== With ClassicUI on: Luna's frames, the game's hidden, no error")
  M.luaErrors = {}; M.blocked = {}; M.blockedAll = {}
  S.inCombat = false; S.group = nil; S.units = {}; S.target = nil
  ns = M.NewSession(ADDON_DIR, true, function(saved)
    local q = Qol(); q.classicui = nil
    saved.ClaraComboPointsDB = { qol = q, accountChars = { ["Gauffre Bleue"] = 1 } }
  end)
  Timers()
  check(ns:QolRuns("classicui") and ns.LunaRuns, "both run")
  local lf = ns.LunaPrivate and ns.LunaPrivate.frameIndex or {}
  check(lf.player and lf.player:IsVisible(), "Luna's player frame shown")
  check(not (PlayerFrame and PlayerFrame:IsVisible()) and not (TargetFrame and TargetFrame:IsVisible()), "the game's player and target frames hidden (ClassicUI's looks on them unseen)")
  for _, e in ipairs(M.luaErrors) do out("  error: " .. tostring(e):sub(1, 200)) end
  check(#M.luaErrors == 0, "no error")
  check(#M.blockedAll == 0, "nothing refused (" .. tostring(M.blockedAll[1]) .. ")")
  S.target = { name = "Boar", attackable = true }
  M.Fire("PLAYER_TARGET_CHANGED"); Timers()
  check(not (TargetFrame and TargetFrame:IsVisible()) and lf.target and lf.target:IsVisible(), "a target: Luna's frame, not the game's")
  check(#M.luaErrors == 0, "no error")
end

out("")
out(fails .. " failure(s)")
