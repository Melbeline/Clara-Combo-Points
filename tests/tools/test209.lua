-- WoW Forever as it is now (build 1.60.1.71139, the player's saved files of 3 December): the game names no realm any
-- more (GetRealmName() and GetNormalizedRealmName() empty, the whole session long: the other addons' own keys say
-- "Julie Fox - "), its names are the region's. A character is "First Surname-" (Identity.lua): this character known,
-- its bank kept as it is opened (refused before for want of a realm: never one kept), its gold record, the sync's own.
-- Its world is its ruleset (PvE, PvP, RP, RP-PvP), told by the game's rules; another's from its own Clara (as it
-- logged in, its gold record), or its GUID's realm number once one of the player's characters of that number told it.
-- The friends list is one per world: the one list of before (every world's together) put in each one's world once it
-- is known, held till then (shown nowhere); never a character of another world shown. The sync carries every world's.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "71427", "Dec 14 2026", 16001 end
GetRealmName = function() return "" end            -- (WoW Forever now: no realm)
GetNormalizedRealmName = function() return "" end
RegionalUniqueNamesEnabled = function() return true end
Constants = Constants or {}
Constants.CharacterNameSeparatorConsts = { CHARACTERNAME_SURNAME_SEPARATOR = " ", CHARACTERNAME_REALMNAME_SEPARATOR = "-" }
-- the game's rules: its ruleset (the ids are the mock's own)
Enum.GameRule = Enum.GameRule or {}
Enum.GameRule.HardcoreRuleset, Enum.GameRule.RPRuleset, Enum.GameRule.PvPRuleset = 901, 902, 903
local rules = {}
C_GameRules = C_GameRules or {}
C_GameRules.IsGameRuleActive = function(id) return rules[id] == true end
local function World(name) rules = { [902] = name == "RP" or name == "RPPvP", [903] = name == "PvP" or name == "RPPvP" } end
World("PvE")

local oldName = UnitName
function UnitName(u) if u == "player" then return "Elle" end return oldName(u) end
function UnitNameUnmodified(u) if u == "player" then return "Elle", "Woods" end end
local oldGUID = UnitGUID
function UnitGUID(u) if u == "player" then return "Player-6949-001FB1D1" end return oldGUID(u) end
local now = 1796330000
time = function() return now end
-- the player's data as their files hold it: the one list of before; the gold tracker's records (no realm: r = "");
-- the sync's own characters, some with the realm names an earlier WoW Forever gave
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false,
  leatrix = false, nodesight = false, wst = false, dynamiccam = false, dialogkey = false, xtolevel = false, minimapdrawer = false,
  classicui = false, tullarange = false, tooltipanchor = false },
  altFriends = {
    ["charlotte moon"] = { name = "Charlotte Moon", t = 0 },     -- (own, PvE: the sync's "…-CAMWOWEU5Realm7PvE")
    ["lalò moonsong"] = { name = "Lalò Moonsong", t = 0 },       -- (own, PvP: "…-CAMWOWEU5Realm6PvP")
    ["charlotte fox"] = { name = "Charlotte Fox", t = 0 },       -- (no realm name: its GUID's number, 6949, the PvE one)
    ["xxjeanne darkxx"] = { name = "Xxjeanne Darkxx", t = 0 },   -- (a stranger: not known)
    ["tease starfall"] = { name = "Tease Starfall", t = 0 },     -- (a stranger: not known)
  },
  altFriendsGone = { ["old pal"] = 5 } }
ClaraMoneyDB = { me = "acc1", accounts = { acc1 = { n = "WANJ", at = 1 }, acc2 = { n = "ICKSTU", at = 1 } },
  chars = {
    ["Elle Woods-"] = { n = "Elle", s = "Woods", r = "", c = "HUNTER", l = 44, m = 5, a = "acc1", g = "Player-6949-001FB1D1", at = now - 900 },
    ["Charlotte Fox-"] = { n = "Charlotte", s = "Fox", r = "", c = "HUNTER", l = 15, m = 5, a = "acc2", g = "Player-6949-012DEE5B", at = now - 900 },
    ["Lia Moon-"] = { n = "Lia", s = "Moon", r = "", c = "PRIEST", l = 30, m = 5, a = "acc2", g = "Player-6949-011829A6", at = now - 900 },
    ["Lovia Moon-"] = { n = "Lovia", s = "Moon", r = "", c = "MAGE", l = 12, m = 5, a = "acc2", ru = "PvP", at = now - 900 },
  } }
ClaraSyncDB = { key = "keykeykeykeykeyk", gen = 1, own = { acc2 = true }, ownChars = {
  ["Charlotte Moon-CAMWOWEU5Realm7PvE"] = true, ["Elle Woods-CAMWOWEU5Realm7PvE"] = true, ["Lalò Moonsong-CAMWOWEU5Realm6PvP"] = true,
  ["Satella Moon-"] = true } }
ClaraCraftDB = { chars = { ["Elle woods-"] = { at = 0, mail = {}, bags = {}, remote = true, bank = {} } } }
S.class = "HUNTER"; S.locale = "enUS"
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD", true, false)
local function Drain() for _ = 1, 200 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end end
Drain()
local Id, A = ns.Id, ns.AltFriends

out("== no realm: this character known by its whole name")
local key, guid = Id.Me()
check(key == "Elle Woods-", "this character: " .. tostring(key))
check(guid == "Player-6949-001FB1D1", "its GUID")
check(Id.Realmless() and Id.Realm() == "", "the game names no realm")
check(Id.Key("Lia Moon") == "Lia Moon-" and Id.Key("Lia Moon-CAMWOWEU5Realm7PvE") == "Lia Moon-", "a name, with or without the realm of before: one key")
check(Id.Same("Lia Moon-CAMWOWEU5Realm7PvE", "lia moon-"), "the same character, the realm of before or none")
check(Id.RealmOf("Lia Moon-") == Id.Realm() and Id.Name("Lia Moon-") == "Lia Moon", "its realm this one's (none): its name alone shown")
check(Id.IsMe("Elle Woods") and Id.IsMe("Player-6949-001FB1D1"), "this character by its name and its GUID")
check(Id.OfSender("Lia Moon", nil) == "Lia Moon-", "a sender's whole name: its key")

out("== the bank kept as it is opened (refused before: no realm)")
local C = ns.Craft
if C and C.db then
  check(C.me == "Elle Woods-", "the bank's character: " .. tostring(C.me))
  C_Container = C_Container or {}
  local items = { [6] = { [1] = { hyperlink = "|cffffffff|Hitem:2589::::::::40:::::::::|h[Linen Cloth]|h|r", stackCount = 7 } } }
  C_Container.GetContainerNumSlots = function(bag) if bag == 6 then return 24 end return 0 end
  C_Container.GetContainerItemInfo = function(bag, slot) return items[bag] and items[bag][slot] end
  C_Container.GetContainerItemID = function(bag, slot) return items[bag] and items[bag][slot] and 2589 or nil end
  M.Fire("BANKFRAME_OPENED"); Drain()
  local mine = C.db.chars["Elle Woods-"]
  check(mine and not mine.remote and (mine.at or 0) > 0, "her entry: her own, read now")
  check(mine and mine.view and mine.view.s and mine.view.s[1] and mine.view.s[1]:find("^item:2589"), "her bank's first slot kept: " .. tostring(mine and mine.view and mine.view.s and mine.view.s[1]))
  M.Fire("BANKFRAME_CLOSED"); Drain()
else
  out("(no bank data in this version)")
end

out("== the gold record: its world with it")
local Gd = ns.Money
if Gd and Gd.db then
  if Gd.Record then Gd.Record() end
  local rec = Gd.db.chars["Elle Woods-"]
  check(rec and rec.ru == "PvE", "Elle's record: PvE")
end

out("== the world: the game's rules")
check(Id.Ruleset() == "PvE", "no PvP, no RP: PvE")
World("PvP"); check(Id.Ruleset() == "PvP", "PvP")
World("RP"); check(Id.Ruleset() == "RP", "RP")
World("RPPvP"); check(Id.Ruleset() == "RPPvP", "RP-PvP")
World("PvE")
check(Id.RulesetOfRealm("CAMWOW EU5 Realm 6 PvP") == "PvP" and Id.RulesetOfRealm("CAMWOWEU5Realm7PvE") == "PvE"
  and Id.RulesetOfRealm("Realm RP-PvP") == "RPPvP" and Id.RulesetOfRealm("Realm RP") == "RP" and Id.RulesetOfRealm("Forever") == nil,
  "a realm's name of before: its ruleset")
check(Id.RulesetOf("Lalò Moonsong") == "PvP", "Lalò: PvP (the sync's realm name of before)")
check(Id.RulesetOf("Charlotte Fox") == "PvE", "Charlotte Fox: PvE (her GUID's number, 6949, Elle's)")
check(Id.RulesetOf("Lovia Moon") == "PvP", "Lovia: PvP (her own Clara's gold record)")
check(Id.RulesetOf("Xxjeanne Darkxx") == nil, "a stranger: not known, never guessed")
check(ClaraComboPointsDB.rulesets and ClaraComboPointsDB.rulesets.c["elle woods"] == "PvE" and ClaraComboPointsDB.rulesets.s["6949"] == "PvE",
  "this character's world kept, its realm number with it")

out("== the friends list: this world's only")
local function Shown()
  local names = {}
  for _, alt in ipairs(A.Sorted()) do names[#names + 1] = alt.name end
  table.sort(names)
  return table.concat(names, ", ")
end
local shown = Shown()
check(shown:find("Charlotte Moon", 1, true) and shown:find("Charlotte Fox", 1, true), "the PvE ones shown: " .. shown)
check(not shown:find("Lalò", 1, true), "Lalò (PvP) never shown on a PvE character")
check(not shown:find("Xxjeanne", 1, true) and not shown:find("Tease", 1, true), "the strangers of no known world: not shown")
local held = table.concat(A.Held(), ", ")
check(held == "Tease Starfall, Xxjeanne Darkxx", "held: " .. held)
check(ClaraComboPointsDB.altFriends == nil and ClaraComboPointsDB.altFriendsGone == nil, "the list of before put away")
local by = ClaraComboPointsDB.altFriendsBy or {}
check(by.PvP and by.PvP.list["lalò moonsong"] ~= nil, "Lalò in the PvP list")
check(not (by.PvE and by.PvE.list["lalò moonsong"]), "...and not in the PvE one")

out("== a held one: placed once its world is known, or added by the player")
Id.Learn("Tease Starfall", "Player-6949-00AA0001") -- (seen: her GUID, number 6949: PvE)
A.Place(true)
check(by.PvE.list["tease starfall"] ~= nil and table.concat(A.Held(), ", ") == "Xxjeanne Darkxx", "Tease: PvE, placed")
A.Add("Xxjeanne Darkxx")
check(by.PvE.list["xxjeanne darkxx"] ~= nil and #A.Held() == 0, "Xxjeanne added by the player here: PvE, no longer held")

out("== a friend's Clara answering: its level, class and zone taken (dropped before: no realm, no key)")
A.Add("Lia Moon")
M.Fire("CHAT_MSG_ADDON", "ClaraFriends", "I|31|PRIEST|Ashenvale~Lia Moon~Player-6949-011829A6", "WHISPER", "Lia")
Drain()
local lia = by.PvE.list["lia moon"]
check(lia and lia.level == 31 and lia.zone == "Ashenvale" and lia.clara, "Lia's answer taken: level 31, Ashenvale")
check(A.Online("Lia Moon"), "Lia online (her Clara answered)")
check(A.Facts("Lia Moon").zone == "Ashenvale", "her zone shown: " .. tostring(A.Facts("Lia Moon").zone))
M.Fire("CHAT_MSG_ADDON", "ClaraFriends", "I|31|PRIEST|Darkshore~Lia Moon~Player-6949-011829A6", "WHISPER", "Lia")
Drain()
check(A.Facts("Lia Moon").zone == "Darkshore", "she moved: her new zone shown: " .. tostring(A.Facts("Lia Moon").zone))

out("== the server asked about each one (no realm): its whisper by the whole name, its not-found line read")
ERR_CHAT_PLAYER_NOT_FOUND_S = ERR_CHAT_PLAYER_NOT_FOUND_S or "No player named '%s' is currently playing."
M.now = M.now or 1000
M.addonSent = {}
local function AskedOf(name)
  local n = 0
  for _, m in ipairs(M.addonSent) do
    if m[1] == "ClaraFriends" and (m[2]:match("^(.-)~[^~]+~[^~]*$") or m[2]) == "?" and m[4] == name then n = n + 1 end
  end
  return n
end
local guard = 0
while AskedOf("Charlotte Moon") == 0 and guard < 120 do M.now = M.now + 1; M.Tick(); Drain(); guard = guard + 1 end
check(AskedOf("Charlotte Moon") > 0, "Charlotte Moon asked, by her whole name (" .. guard .. " s)")
check(AskedOf("Lalò Moonsong") == 0, "Lalò (PvP) never asked from a PvE character")
local line = M.nextLineID and M.nextLineID() or 0
M.Fire("CHAT_MSG_SYSTEM", ERR_CHAT_PLAYER_NOT_FOUND_S:format("Charlotte Moon"), "", "", "", "", "", 0, 0, "", 0, line)
for _ = 1, 8 do M.now = M.now + 1; M.Tick(); Drain() end
check(not A.Online("Charlotte Moon") and A.Known("Charlotte Moon"), "the server's not-found line: Charlotte offline, known")
check(A.Online("Lia Moon"), "Lia still online (her Clara answered)")

out("== on a PvP character: the PvP list alone")
World("PvP")
shown = Shown()
check(shown:find("Lalò Moonsong", 1, true) and not shown:find("Charlotte", 1, true), "PvP: Lalò only: " .. shown)
A.Add("Pvp Pal")
check(by.PvP.list["pvp pal"] ~= nil and not by.PvE.list["pvp pal"], "Pvp Pal added on PvP: the PvP list's")
World("PvE")
check(not Shown():find("Pvp Pal", 1, true), "back on PvE: Pvp Pal not shown")
World("RP")
check(Shown() == "", "an RP character: an empty list of its own: '" .. Shown() .. "'")
World("PvE")

out("== the sync: every world's, each in its own")
local Sy = ns.Sync
if Sy and Sy.Apply and A.AllTables then
  local all = A.AllTables()
  check(all["PvE|charlotte moon"] and all["PvP|lalò moonsong"] and all["PvP|pvp pal"], "its keys: the world and the name")
  check(Sy.Apply("f", "PvP|zed quill", { n = "Zed Quill" }, now + 5) and by.PvP.list["zed quill"] ~= nil and not by.PvE.list["zed quill"],
    "one added on another account's PvP character: in the PvP list here")
  Sy.Apply("f", "kim lee", { n = "Kim Lee" }, now + 5)
  local anywhere = false
  for _, b in pairs(by) do if b.list["kim lee"] then anywhere = true end end
  check(not anywhere and not A.Has("kim lee"), "a key of before (no world): taken in no list")
  check(not Shown():find("Zed", 1, true), "Zed not shown on PvE")
  if Sy.MirrorFriends then
    Sy.MirrorFriends()
    local f = ClaraSyncDB.friends
    check(f and f.list["PvP|zed quill"] and f.list["PvE|charlotte moon"], "the file's copy: every world's, by world")
  end
  local extras = Sy.OwnElsewhere and Sy.OwnElsewhere() or {}
  local e = table.concat(extras, ", ")
  check(e:find("Charlotte Fox", 1, true) and not e:find("Lovia", 1, true), "own characters checked online: this world's only (Lovia, PvP: not): " .. e)
else
  out("(no sync in this version)")
end

out("== /cl souris")
local line = Id.Report()
check(line:find("world PvE", 1, true) and line:find("realm none", 1, true), "the world and the realm said: " .. line)
out("")
out(fails .. " failure(s)")
