-- The friends list's characters shared by the player's WoW accounts (AltFriends.lua, Modules/Sync): each one keeps
-- when it was added or renamed, a removal when; the newer word wins, live (the sync's messages) and between sessions
-- (the Windows script carries ClaraSyncDB, where the list is copied at logout). Two lists from before: put together.
-- WoW Forever tells this character's world (its game rules: PvE here): the lists are by world, keys "PvE|name".
-- Nothing said in the chat; /cl sync counts them. The character played is never shown in its own list.
-- And the player's own characters on their other accounts (the gold tracker's), checked by the friends list without
-- being in it (never shown, never announced, after the list's own and less often): the ones found online and not
-- heard on the hidden channel get the sync's changes by whisper.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

ERR_CHAT_PLAYER_NOT_FOUND_S = "No player named '%s' is currently playing."
ERR_FRIEND_ONLINE_SS = "|Hplayer:%s|h[%s]|h has come online."
ERR_FRIEND_OFFLINE_S = "%s has gone offline."
GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
GetNormalizedRealmName = function() return "Forever" end
Constants = Constants or {}
Constants.CharacterNameSeparatorConsts = { CHARACTERNAME_SURNAME_SEPARATOR = " ", CHARACTERNAME_REALMNAME_SEPARATOR = "-" }
function UnitNameUnmodified(u) if u == "player" then return "Lola", "Moon" end end
M.now = 1000
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, classicui = false, tullarange = false, names = false, tooltipanchor = false }, altFriendsBy = { PvE = { list = { ["ana bell"] = { name = "Ana Bell" }, ["bob ray"] = { name = "Bob Ray" } }, gone = {} } } }
ClaraMoneyDB = { me = "acc1", accounts = { acc1 = { n = "ICKSTU", at = 1 }, acc2 = { n = "WANJ", at = 1 }, fr1 = { n = "FRIEND", at = 1 } },
  chars = {
    ["Frank Bold-Forever"] = { n = "Frank", s = "Bold", r = "Forever", c = "MAGE", l = 20, m = 5, a = "acc2", at = 300 },
    ["Gus Gray-Forever"] = { n = "Gus", s = "Gray", r = "Forever", c = "MAGE", l = 20, m = 5, a = "acc2", at = 300 },
    ["Hal Far-Elsewhere"] = { n = "Hal", s = "Far", r = "Elsewhere", c = "MAGE", l = 20, m = 5, a = "acc2", at = 300 },
    ["Fay Pal-Forever"] = { n = "Fay", s = "Pal", r = "Forever", c = "MAGE", l = 20, m = 5, a = "fr1", at = 300 },
  } }
ClaraSyncDB = { key = "keykeykeykeykeyk", gen = 1, own = { acc2 = true } }
-- the other account's file, as the Windows script brings it: its list (Dee added, Ana removed since; Lola, this one)
local T0 = time()
ClaraSyncIncoming = { WANJ = {
  ClaraMoneyDB = { me = "acc2", accounts = {}, chars = {} },
  ClaraSyncDB = { key = "keykeykeykeykeyk", gen = 1, friends = {
    list = { ["PvE|dee fox"] = { n = "Dee Fox", t = T0 - 100 }, ["PvE|bob ray"] = { n = "Bob Ray", t = 0 }, ["PvE|lola moon"] = { n = "Lola Moon", t = T0 - 90 } },
    gone = { ["PvE|ana bell"] = T0 - 50 } } },
} }
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
local function Drain() for _ = 1, 200 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end end
Drain()
local A, Sy = ns.AltFriends, ns.Sync
if not (A and A.Tables and Sy and Sy.Apply) then out("(no friends list sync in this version)"); out(""); out("0 failure(s)"); return end
local list, gone = A.Tables()

out("== the other account's file, at login")
check(list["dee fox"] and list["dee fox"].name == "Dee Fox", "Dee, added there: here too")
check(list["ana bell"] == nil and gone["ana bell"] == T0 - 50, "Ana, removed there since: removed here")
check(list["bob ray"] ~= nil, "Bob, in both lists from before: kept")
check(Sy.friendsCame.added == 2 and Sy.friendsCame.removed == 1, "counted for /cl sync: 2 added, 1 removed")
local shown = {}
for _, alt in ipairs(A.Sorted()) do shown[#shown + 1] = alt.name end
check(list["lola moon"] and not table.concat(shown, ","):find("Lola Moon", 1, true), "Lola (this character) in the list, not shown: " .. table.concat(shown, ", "))

out("== changed here: when, and sent")
local before = Sy.Digests().f
A.Add("Zed Quill")
check(list["zed quill"] and list["zed quill"].t == time(), "Zed added: when kept")
local after = Sy.Digests().f
check(table.concat(before, ",") ~= table.concat(after, ","), "the sync's digest of the list changed")
M.now = M.now + 5
A.Remove("Zed Quill")
check(list["zed quill"] == nil and gone["zed quill"] == time(), "Zed removed: when kept")
A.Add("Zed Quill")
check(list["zed quill"] and gone["zed quill"] == nil, "added again: no longer removed")
M.now = M.now + 5
A.Rename("Zed Quill", "Zed Quilt")
check(list["zed quilt"] and list["zed quilt"].t == time() and gone["zed quill"] == time(), "renamed: the new name added, the old one removed")

out("== from another account, live: the newer word wins")
check(Sy.Apply("f", "PvE|kim lee", { n = "Kim Lee" }, time() + 5) and list["kim lee"] ~= nil, "Kim, added there: here too")
check(not Sy.Apply("f", "PvE|zed quilt", nil, time() - 100) and list["zed quilt"] ~= nil, "a removal older than Zed's renaming: Zed kept")
check(Sy.Apply("f", "PvE|kim lee", nil, time() + 10) and list["kim lee"] == nil, "Kim removed there later: removed here")
check(not Sy.Apply("f", "PvE|kim lee", { n = "Kim Lee" }, time() + 6) and list["kim lee"] == nil, "an older add: not taken back")
check(Sy.Apply("f", "PvE|cid moon", { n = "Cid Moon" }, 0) and list["cid moon"] ~= nil, "one from before the sync (no time): put together")
check(not Sy.Apply("f", "PvE|dee fox", { n = "dee fox" }, list["dee fox"].t) or list["dee fox"].name == "Dee Fox", "the same time, another spelling: the game's kept")
local said = false
for _, line in ipairs(M.chat or {}) do if line:find("Kim Lee", 1, true) or line:find("Cid Moon", 1, true) then said = true end end
check(not said, "nothing said in the chat")

out("== copied into ClaraSyncDB at logout, for the Windows script")
M.Fire("PLAYER_LOGOUT")
local f = ClaraSyncDB.friends
check(f and f.list["PvE|zed quilt"] and f.list["PvE|zed quilt"].n == "Zed Quilt" and f.list["PvE|zed quilt"].t == list["zed quilt"].t, "Zed Quilt there, with when")
check(f.gone["PvE|kim lee"] and f.gone["PvE|ana bell"] == T0 - 50 and f.list["PvE|kim lee"] == nil, "the removed ones too")

out("== the player's own characters on their other accounts: checked, not shown")
local extras = Sy.OwnElsewhere()
check(table.concat(extras, ",") == "Frank Bold,Gus Gray", "Frank and Gus (WANJ, this realm); not Fay (a friend's), not Hal (another realm): " .. table.concat(extras, ", "))
check(#A.ExtraList() == 2, "the friends list checks them")
M.addonSent, M.chat = {}, {}
M.Fire("PLAYER_ENTERING_WORLD", true, false)
for _ = 1, 40 do M.now = M.now + 1; M.Tick(); Drain() end
local asked, order = {}, {}
for _, m in ipairs(M.addonSent) do
  if m[1] == "ClaraFriends" and (m[2]:match("^(.-)~[^~]+~[^~]*$") or m[2]) == "?" then asked[m[4]] = (asked[m[4]] or 0) + 1; order[#order + 1] = m[4] end
end
check(asked["Frank Bold"] == 1 and asked["Gus Gray"] == 1 and not asked["Fay Pal"], "asked once each (not Fay): " .. table.concat(order, ", "))
check(order[1] == "Frank Bold" or order[1] == "Gus Gray", "greeted at login with the ones known to have Clara (theirs surely has it)")
-- the rounds: everyone due at once, the extras last
local due = A.Due(GetTime() + 1000, 0)
local lastListed, firstExtra = 0, nil
for i, e in ipairs(due) do if e.extra then firstExtra = firstExtra or i else lastListed = i end end
check(#due >= 4 and firstExtra and firstExtra > lastListed, "in the rounds, after the list's own characters")
-- Gus: the server's not-found (offline); Frank: silence (online)
M.Fire("CHAT_MSG_SYSTEM", ERR_CHAT_PLAYER_NOT_FOUND_S:format("Gus Gray"))
M.now = M.now + 30; M.Tick(); Drain()
check(A.Online("Frank Bold") and not A.Online("Gus Gray"), "Frank online (no answer), Gus offline")
check(table.concat(Sy.Peers(), ",") == "Frank Bold", "Frank: whispered the sync's changes: " .. table.concat(Sy.Peers(), ", "))
local announced, shownExtra = false, false
for _, line in ipairs(M.chat) do if line:find("Frank Bold", 1, true) or line:find("Gus Gray", 1, true) then announced = true end end
for _, alt in ipairs(A.Sorted()) do if alt.name == "Frank Bold" or alt.name == "Gus Gray" then shownExtra = true end end
check(not announced and not shownExtra, "neither announced in the chat nor shown in the list")
M.addonSent = {}
for _ = 1, 120 do M.now = M.now + 1; M.Tick() end
local again = 0
for _, m in ipairs(M.addonSent) do if m[1] == "ClaraFriends" and (m[4] == "Frank Bold" or m[4] == "Gus Gray") then again = again + 1 end end
check(again == 0, "not asked again within 2 minutes (every 5)")
local st = Sy.Status()
check(st.extras == 2 and st.friends >= 4, "/cl sync counts them: " .. tostring(st.extras) .. " checked, " .. tostring(st.friends) .. " in the list")
A.Add("Frank Bold")
check(#A.ExtraList() == 1, "Frank added to the list: checked as one of it")

out("")
out(fails .. " failure(s)")
