-- ClassicFriendsList (standalone): the list is this character's world's only (WoW Forever's rulesets: PvE, PvP, RP,
-- RP-PvP). WoW Forever names no realm (GetRealmName() ""); the world is told by the game rules. The list of before (one
-- for every world) is held, each of its characters put in its world's list as that world is known: the player's own
-- characters (each tells its own as it logs in), any other by its GUID's realm number once that number's world is
-- known (seen or heard: its GUID kept). Held ones are in no list, named by /cfl list; one added again by its name goes
-- in this world's list at once. A PvP friend never shows in a PvE character's list, and the reverse.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

-- WoW Forever: no realm, names with surnames, its game rules
GetBuildInfo = function() return "1.60.1", "71139", "Dec 1 2026", 16001 end
RegionalUniqueNamesEnabled = function() return true end
GetRealmName = function() return "" end
GetNormalizedRealmName = function() return "" end
local world = "PvE"
Enum.GameRule = { HardcoreRuleset = 901, RPRuleset = 902, PvPRuleset = 903 }
C_GameRules = { IsGameRuleActive = function(rule)
  if rule == 902 then return world == "RP" or world == "RPPvP" end
  if rule == 903 then return world == "PvP" or world == "RPPvP" end
  return false
end }
local realName, realGUID = UnitName, UnitGUID
local target = nil -- { first, surname, guid }
function UnitNameUnmodified(u)
  if u == "player" then return "Mia", "Sun" end
  if u == "target" and target then return target[1], target[2] end
  return realName(u)
end
function UnitGUID(u)
  if u == "player" then return "Player-6949-00000001" end
  if u == "target" and target then return target[3] end
  return realGUID(u)
end
function UnitIsPlayer(u) return u == "player" or (u == "target" and target ~= nil) end
function UnitSex() return 3 end
function UnitLevel() return 30 end
ERR_CHAT_PLAYER_NOT_FOUND_S = "No player named '%s' is currently playing."
ERR_FRIEND_ONLINE_SS = "|Hplayer:%s|h[%s]|h has come online."
ERR_FRIEND_OFFLINE_S = "%s has gone offline."
ChatFrameUtil = ChatFrameUtil or {}
ChatFrameUtil.AddMessageEventFilter = function() end
FriendsFrame = CreateFrame("Frame", "FriendsFrame", UIParent)
FriendsFrame:Hide()
GetNetStats = function() return 0, 0, 50, 50 end
C_FriendList = C_FriendList or {}
C_FriendList.SendWho = function() end
C_FriendList.GetNumWhoResults = function() return 0, 0 end

-- The list of before, one for every world, and this account's characters as an earlier version kept them
ClassicFriendsListDB = {
  friends = {
    ["charlotte moon"] = { name = "Charlotte Moon" },                                 -- own, PvE (its GUID: 6949)
    ["lalò moonsong"] = { name = "Lalò Moonsong" },                                   -- own, PvP (told as it logged in)
    ["xxjeanne darkxx"] = { name = "Xxjeanne Darkxx", guid = "Player-6949-00AAAAAA" }, -- a friend, its GUID known: 6949
    ["tease starfall"] = { name = "Tease Starfall" },                                 -- a friend, nothing known
    ["kim lee"] = { name = "Kim Lee", guid = "Player-7000-00BBBBBB" },                -- a friend, a realm number not known
  },
  chars = {
    ["charlotte moon"] = { level = 60, class = "MAGE", guid = "Player-6949-00CCCCCC" },
    ["lalò moonsong"] = { level = 20, class = "ROGUE", guid = "Player-6950-00DDDDDD", ru = "PvP" },
  },
}

M.now = 1000
local ns = {}
S.class = "PRIEST"; S.locale = "enUS"
C_AddOns = C_AddOns or {}
C_AddOns.IsAddOnLoaded = function() return false end
M.LoadAddonAs(ADDON_DIR, "ClassicFriendsList.toc", "ClassicFriendsList", ns)
M.Fire("ADDON_LOADED", "ClassicFriendsList")
local A = ns.CFL
local W = A.World
M.Fire("PLAYER_LOGIN")
local db = ClassicFriendsListDB
local function Names(list)
  local t = {}
  for _, alt in pairs(list or {}) do t[#t + 1] = alt.name end
  table.sort(t)
  return table.concat(t, ", ")
end

out("== this character's world: PvE, told by the game")
check(W.Here() == "PvE", "PvE: " .. tostring(W.Here()))
check(db.chars["mia sun"] and db.chars["mia sun"].ru == "PvE", "kept with its own record")
check(db.rulesets and db.rulesets.s["6949"] == "PvE" and db.rulesets.c["mia sun"] == "PvE", "its GUID's realm number: PvE")

out("== the list of before, each one in its world's list")
check(db.friends == nil, "the list of before let go (each one moved)")
check(Names(W.List("PvE")) == "Charlotte Moon, Xxjeanne Darkxx", "PvE: " .. Names(W.List("PvE")))
check(Names(W.List("PvP")) == "Lalò Moonsong", "PvP: " .. Names(W.List("PvP")))
check(table.concat(W.Held(), ", ") == "Kim Lee, Tease Starfall", "held: " .. table.concat(W.Held(), ", "))
local shown = {}
for _, alt in ipairs(A.Sorted()) do shown[#shown + 1] = alt.name end
check(table.concat(shown, ", ") == "Charlotte Moon, Xxjeanne Darkxx", "this character's list: " .. table.concat(shown, ", "))
M.chat = {}
SlashCmdList.CLASSICFRIENDSLIST("list")
local said = false
for _, l in ipairs(M.chat) do if l:find("Kim Lee, Tease Starfall", 1, true) then said = true end end
check(said, "/cfl list names the ones held")

out("== one held, seen: its GUID tells its world")
target = { "Tease", "Starfall", "Player-6949-00EEEEEE" }
M.Fire("PLAYER_TARGET_CHANGED")
check(W.List("PvE")["tease starfall"] and W.List("PvE")["tease starfall"].guid == "Player-6949-00EEEEEE", "Tease Starfall: PvE, with its GUID")
check(table.concat(W.Held(), ", ") == "Kim Lee", "still held: Kim Lee")
target = { "Kim", "Lee", "Player-7000-00BBBBBB" }
M.Fire("PLAYER_TARGET_CHANGED")
check(table.concat(W.Held(), ", ") == "Kim Lee", "Kim Lee seen, its realm number's world not known: still held, never guessed")

out("== one held, added again by its name: in this world's list")
check(A.Add("Kim Lee") and W.List("PvE")["kim lee"] and W.List("PvE")["kim lee"].guid == "Player-7000-00BBBBBB", "Kim Lee: PvE, what was known of it kept")
check(#W.Held() == 0 and db.friendsHeld == nil, "none held")

out("== a PvP character: the PvP list only")
world = "PvP"
check(W.Here() == "PvP", "PvP")
shown = {}
for _, alt in ipairs(A.Sorted()) do shown[#shown + 1] = alt.name end
check(table.concat(shown, ", ") == "Lalò Moonsong", "PvP: " .. table.concat(shown, ", "))
check(A.Add("Ana Bell") and W.List("PvP")["ana bell"] and not W.List("PvE")["ana bell"], "one added on PvP: in the PvP list alone")
check(A.Remove("Lalò Moonsong") and not W.List("PvP")["lalò moonsong"], "one removed on PvP: from the PvP list")
world = "PvE"
shown = {}
for _, alt in ipairs(A.Sorted()) do shown[#shown + 1] = alt.name end
check(table.concat(shown, ", ") == "Charlotte Moon, Kim Lee, Tease Starfall, Xxjeanne Darkxx", "back on PvE: no PvP friend: " .. table.concat(shown, ", "))

out("== an RP and an RP-PvP character: lists of their own, empty")
world = "RP"
check(W.Here() == "RP" and #A.Sorted() == 0, "RP: none")
world = "RPPvP"
check(W.Here() == "RPPvP" and #A.Sorted() == 0, "RP-PvP: none")
world = "PvE"

out("== elsewhere, no world told (no game rules, no realm's name): the one list, as before")
local rules = C_GameRules
C_GameRules = nil
check(W.Here() == nil, "no world")
check(W.OfRealm("CAMWOW EU5 Realm 6 PvP") == "PvP" and W.OfRealm("CAMWOWEU5Realm7PvE") == "PvE"
  and W.OfRealm("Some RP-PvP") == "RPPvP" and W.OfRealm("Forever") == nil, "a realm's name tells its world, when it does")
C_GameRules = rules

out("")
out(fails .. " failure(s)")
