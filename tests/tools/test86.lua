-- UnitScan's default list with RareScanner's rares (Rares.lua): a rare new in WoW Forever (Durotar's Dustwind Eggtender)
-- and one of the new zones' (the Zephras Isles' Den'dralass) give the alert by their ID; the test creature and the
-- friendly quest NPCs left out never do. RareScanner 1.60.1.19's rares are in the list; a rare friendly to the player's
-- faction (RareScanner's "friendly" ones, or one the game says is friendly) gives no alert and has no spot on the map.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
GetBuildInfo = function() return "1.60.1", "70888", "Nov 10 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, mail = false, classicui = false, tullarange = false,
  names = false, tooltipanchor = false } }
local CVARS = { EnableBlinkApplicationIcon = "0", nameplateMaxDistance = "20" }
C_CVar = { GetCVar = function(n) return CVARS[n] end, SetCVar = function(n, v) CVARS[n] = tostring(v) end }
ChatFrameUtil = { AddMessageEventFilter = function() end }
EventRegistry = { RegisterCallback = function() end }
function GetInstanceInfo() return "Durotar", "none", 0, "", 5, 0, false, 0 end
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
S.channels = { "General" }
S.map = { id = 1411, x = .51, y = .19, name = "Durotar" }
S.units = {}
M.now = 1000
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
local function Run() while M.timers and #M.timers > 0 do M.RunTimer() end end
local n = 0
for _ in pairs(ns.RARES) do n = n + 1 end
check(n == 519, "519 rares in the default list (" .. n .. ")")
check(ns.RARES[14454] and ns.RARES[14454][1] == "The Windreaver" and ns.RARES[14454][2] == "Le Déchirevent"
  and ns.RARES[14454][3] == "Der Windhäscher", "RareScanner 1.60.1.19: The Windreaver, with its French and German names")
check(ns.RARES[14461] and ns.RARES[14461][2] == nil and ns.RARES[14461][3] == "Baron Glutarr", "Baron Charr: French as in English")
for _, id in ipairs({ 601, 3736, 5348, 8206, 10818, 10819, 14457, 14464, 17075 }) do
  check(ns.RARES[id] ~= nil, "RareScanner 1.60.1.19: #" .. id .. " in the list")
end
local spot = ns.RARE_SPOTS[14457]
check(spot and spot[1] == 60 and spot[2] == 1452 and spot[3]:match("^5660%-4100 "), "Princess Tempestria's spot in Winterspring, main spot first")
check(ns.RARES[276194] and ns.RARES[276194][1] == "Dustwind Eggtender", "Dustwind Eggtender by its ID")
check(ns.RARES[260468] and ns.RARES[260468][1] == '"Pyromancer" Braxton', "a name with quotes kept whole")
check(not ns.RARES[277981] and not ns.RARES[11383] and not ns.RARES[12116], "the test creature and the friendly quest NPCs left out")
check(not ns.RARES[471] and not ns.RARE_SPOTS[471], "RareScanner 1.60.1.20: Mother Fang left out, a normal elite in Forever")
local flashed = M.flashed or 0
S.units.nameplate1 = { name = "Dustwind Eggtender", guid = "Creature-0-4395-1-25-276194-0000ABC", level = 12, classification = "rare" }
M.Fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
Run()
local secure = ClaraScanButton
check(secure and secure:IsShown() and secure.title:GetText() == "Dustwind Eggtender", "a new Forever rare in sight: the alert (" .. tostring(secure and secure.title:GetText()) .. ")")
check((M.flashed or 0) == flashed + 1, "the taskbar flashed")
M.now = M.now + 120
S.units.nameplate2 = { name = "Den'dralass", guid = "Creature-0-4395-1-25-250936-0000ABD", level = 12, classification = "rare" }
M.Fire("NAME_PLATE_UNIT_ADDED", "nameplate2")
Run()
check(ClaraScanButton.title:GetText() == "Den'dralass", "a Zephras Isles rare: the alert")
M.now = M.now + 120
local before = M.flashed or 0
S.units.nameplate3 = { name = "High Priestess Hai'watna", guid = "Creature-0-4395-1-25-11383-0000ABE", level = 57, classification = "normal" }
M.Fire("NAME_PLATE_UNIT_ADDED", "nameplate3")
Run()
check((M.flashed or 0) == before, "a friendly quest NPC left out: no alert")
-- RareScanner's friendly rares: Reginald Holmsby (the Alliance's) and Mosh'gra (the Horde's)
S.faction = "Alliance"
check(ns:RareFriendly(256410) and not ns:RareFriendly(259801), "an Alliance player: Reginald Holmsby friendly, Mosh'gra not")
M.now = M.now + 120
before = M.flashed or 0
S.units.nameplate4 = { name = "Reginald Holmsby", guid = "Creature-0-4395-1-25-256410-0000AC1", level = 38, classification = "rare" }
M.Fire("NAME_PLATE_UNIT_ADDED", "nameplate4")
Run()
check((M.flashed or 0) == before, "an Alliance player: Reginald Holmsby (friendly) gives no alert")
M.now = M.now + 120
S.units.nameplate5 = { name = "Mosh'gra", guid = "Creature-0-4395-1-25-259801-0000AC2", level = 41, classification = "rare" }
M.Fire("NAME_PLATE_UNIT_ADDED", "nameplate5")
Run()
check((M.flashed or 0) == before + 1 and ClaraScanButton.title:GetText() == "Mosh'gra", "an Alliance player: Mosh'gra (the Horde's) gives the alert")
-- one the game says is friendly (an Alliance peacekeeper, for an Alliance player): no alert
M.now = M.now + 120
before = M.flashed or 0
S.units.nameplate6 = { name = "Captain Armistice", guid = "Creature-0-4395-1-25-5793-0000AC3", level = 30, classification = "rare", friend = true }
M.Fire("NAME_PLATE_UNIT_ADDED", "nameplate6")
Run()
check((M.flashed or 0) == before, "a rare the game says is friendly: no alert")
S.units.nameplate6.friend = nil
M.now = M.now + 120
M.Fire("NAME_PLATE_UNIT_ADDED", "nameplate6")
Run()
check((M.flashed or 0) == before + 1, "the same rare, hostile (a Horde player's view): the alert")
-- the map: Reginald Holmsby's spot left out for the Alliance, Mosh'gra's shown
local shown = {}
for _, spot in ipairs(ns.RareMapPoints()[2548] or {}) do shown[spot.id] = true end
check(not shown[256410] and shown[259801], "the map (Alliance): no spot for Reginald Holmsby, Mosh'gra's shown")
S.faction = "Horde"
check(ns:RareFriendly(259801) and not ns:RareFriendly(256410), "a Horde player: Mosh'gra friendly, Reginald Holmsby not")
out(string.format("\n%d failure(s)", fails))
return fails
