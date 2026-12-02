-- The sync live between the player's accounts when the hidden channel does not reach them (Modules/Sync): WoW
-- Forever's realm is many servers, a channel may not span them, a whisper does. The player's characters on their other
-- accounts that the friends list's checks find online, and that were not heard on the channel lately: greeted
-- (whispered) as they are found online, and every change whispered to them as well; heard on the channel: the channel
-- alone. Never a friend's character, never one offline.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, classicui = false, tullarange = false, names = false, tooltipanchor = false } }
GetNormalizedRealmName = function() return "Forever" end
local now = 5000
time = function() return now end
ClaraMoneyDB = { me = "acc1", accounts = { acc1 = { n = "ICKSTU", at = 1 }, acc2 = { n = "WANJ", at = 1 }, fr1 = { n = "FRIEND", at = 1 } },
  chars = {
    ["Frank Bold-Forever"] = { n = "Frank", s = "Bold", r = "Forever", c = "MAGE", l = 20, m = 5, a = "acc2", at = 300 },
    ["Gus Gray-Forever"] = { n = "Gus", s = "Gray", r = "Forever", c = "MAGE", l = 20, m = 5, a = "acc2", at = 300 },
    ["Fay Pal-Forever"] = { n = "Fay", s = "Pal", r = "Forever", c = "MAGE", l = 20, m = 5, a = "fr1", at = 300 },
  } }
ClaraSyncDB = { key = "keykeykeykeykeyk", gen = 1, own = { acc2 = true } }
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
for _ = 1, 30 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end
local Sy, G = ns.Sync, ns.Money
if not (Sy and Sy.Peers) then out("(no sync relay in this version)"); out(""); out("0 failure(s)"); return end
local online = { ["Frank Bold"] = true, ["Fay Pal"] = true }
ns.AltFriends.Online = function(name) return online[name] == true end
local function To(name) local n = 0 for _, m in ipairs(M.addonSent) do if m[1] == "ClaraSync" and m[3] == "WHISPER" and m[4] == name then n = n + 1 end end return n end
local function Drain() for _ = 1, 200 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end end

out("== the player's character online on another account, not heard on the channel: a peer")
local peers = Sy.Peers()
check(#peers == 1 and peers[1] == "Frank Bold", "Frank (WANJ, online) only: " .. table.concat(peers, ", "))
check(Sy.Status().peers == 1, "/cl sync says it")

out("== greeted as found online")
M.addonSent = {}
M.Tick()
Drain()
check(To("Frank Bold") >= 1 and To("Gus Gray") == 0 and To("Fay Pal") == 0, "a hello whispered to Frank, none to Gus (offline) or Fay (a friend's)")

out("== a change: whispered to Frank too")
M.addonSent = {}
now = now + 10
G.db.chars["Lola-Forever"] = nil
Sy.Touched("g", "Frank Bold-Forever")
Drain()
check(To("Frank Bold") >= 1, "the change whispered to Frank")

out("== Frank heard on the channel: the channel alone")
Sy.seen["Frank-Forever"] = GetTime()
Sy.heardOn["Frank-Forever"] = "CHANNEL"
local hadChannel = Sy.Status().channel
check(#Sy.Peers() == (hadChannel and 0 or 1), "heard on the channel" .. (hadChannel and ": not whispered" or " (no channel in this test: still whispered)"))

out("")
out(fails .. " failure(s)")
