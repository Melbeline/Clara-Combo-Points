-- ClassicFriendsList (standalone) with Clara loaded: it stays off (Clara keeps the same list, draws the same rows and
-- the same Add Friend window, answers the same messages): said once in the chat, nothing hooked, nothing asked
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
-- (WoW Forever tells this character's world, PvE here: the list is that world's, ClassicFriendsListDB.friendsBy.PvE.list)
local function Here() local d = ClassicFriendsListDB; local b = type(d) == "table" and type(d.friendsBy) == "table" and d.friendsBy.PvE; return type(b) == "table" and b.list or {} end
local function SetHere(t) ClassicFriendsListDB.friendsBy = ClassicFriendsListDB.friendsBy or {}; ClassicFriendsListDB.friendsBy.PvE = { list = t } end
local function Chat(pat) local n = 0 for _, line in ipairs(M.chat) do if line:find(pat, 1, true) then n = n + 1 end end return n end

FriendsFrame = CreateFrame("Frame", "FriendsFrame", UIParent)
FriendsFrame:Hide()
local prefixes = {}
C_ChatInfo.RegisterAddonMessagePrefix = function(p) prefixes[p] = true return true end
local hooks = 0
function FriendsList_Update() end
local realHook = hooksecurefunc
hooksecurefunc = function(...) hooks = hooks + 1 return realHook(...) end
C_AddOns = C_AddOns or {}
C_AddOns.IsAddOnLoaded = function(name) return name == "ClaraComboPoints" end
-- (Clara, loaded first, runs the community fixes shared by these addons: its copy took them at its login)
ClaraCommunityFix = "ClaraComboPoints"

local ns = {}
S.class = "PRIEST"; S.locale = "enUS"
M.chat = {}
M.LoadAddonAs(ADDON_DIR, "ClassicFriendsList.toc", "ClassicFriendsList", ns)
M.Fire("ADDON_LOADED", "ClassicFriendsList")
SetHere({ ["elle woods"] = { name = "Elle Woods" } })
M.addonSent = {}
M.Fire("PLAYER_LOGIN")
M.Fire("PLAYER_ENTERING_WORLD", true, false)
for _ = 1, 30 do M.now = (M.now or 0) + 1; M.Tick() end
local guard = 0 while M.timers and #M.timers > 0 and guard < 50 do M.RunTimer() guard = guard + 1 end
hooksecurefunc = realHook

check(Chat("Clara is loaded and keeps this same list") == 1, "said once: Clara runs, ClassicFriendsList stays off")
check(not prefixes.ClaraFriends, "the addon messages left to Clara")
check(#M.addonSent == 0, "nobody asked")
check(hooks == 0 and ns.CFL.addPage == nil, "nothing hooked, no Add Friend page")
check(ns.CFL.AddToList() == 0, "no rows")
SlashCmdList.CLASSICFRIENDSLIST("add Rose Thorn")
check(Chat("Clara is loaded") == 2 and Here()["rose thorn"] == nil, "/cfl: says Clara runs, adds nothing")
check(Here()["elle woods"] ~= nil, "its list kept for when Clara is gone")

out("== /rl")
local reloaded = 0
C_UI = C_UI or {}
local realReload = C_UI.Reload
C_UI.Reload = function() reloaded = reloaded + 1 end
check(_G.SLASH_CLASSICFRIENDSLISTRELOAD1 == "/rl" and SlashCmdList.CLASSICFRIENDSLISTRELOAD ~= nil, "/rl there (with Clara loaded)")
SlashCmdList.CLASSICFRIENDSLISTRELOAD("")
check(reloaded == 1, "/rl reloads the interface")
C_UI.Reload = realReload
out(string.format("\n%d failure(s)", fails))
return fails
