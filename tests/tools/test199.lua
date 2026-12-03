-- The sync's update asked for (Modules/Sync, the gold window's Update button), and a character of one of the
-- player's own accounts not known here yet: every signed message names its account and its whole name; one signed
-- with the key and naming one of the player's own accounts is one of theirs (kept as such), its gold taken, answered by
-- whisper by its whole name (heard by whisper). Never a message without that account, naming a friend's account, or
-- not signed with the key. Update: this character's data read now, a hello asking for everything (the recipes too,
-- never the prices) to the channel and whispered to the player's characters online, the ones of the other accounts
-- not known online asked about first; the answer: what each has newer, and a hello back whatever the time, its own
-- answer not answered again. The window's button: "..." while it waits, then the ones that answered in the chat.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, classicui = false, tullarange = false, names = false, tooltipanchor = false } }
GetNormalizedRealmName = function() return "Forever" end
Constants = Constants or {}
Constants.CharacterNameSeparatorConsts = { CHARACTERNAME_SURNAME_SEPARATOR = " ", CHARACTERNAME_REALMNAME_SEPARATOR = "-" }
function UnitNameUnmodified(u) if u == "player" then return "Lola", "Moon" end end
local money = 1000
function GetMoney() return money end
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
local function Drain() for _ = 1, 300 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end end
Drain()
local Sy, G = ns.Sync, ns.Money
if not (Sy and Sy.Update) then out("(no sync update in this version)"); out(""); out("0 failure(s)"); return end

local KEY = "keykeykeykeykeyk"
local function From(sender, msg, chatType, key)
  local payload = ns.Encode64(ns.Serialize(msg))
  local text = ("%06x"):format(Sy.Hash((key or KEY) .. payload)) .. payload
  Sy.OnAddon("ClaraSync", "ab11/1:" .. text, chatType or "WHISPER", sender)
end
-- the messages sent, whole again: { msg, chatType, target }
local function Sent()
  local byId, list = {}, {}
  for _, m in ipairs(M.addonSent) do
    if m[1] == "ClaraSync" then
      local id, i, n, body = m[2]:match("^(%w%w%d)(%d+)/(%d+):(.*)$")
      local slot = id .. (m[4] or "") .. m[3]
      local e = byId[slot]
      if not e then e = { parts = {}, n = tonumber(n), chatType = m[3], to = m[4] }; byId[slot] = e; list[#list + 1] = e end
      e.parts[tonumber(i)] = body
    end
  end
  local outList = {}
  for _, e in ipairs(list) do
    local text = table.concat(e.parts)
    local msg = ns.Deserialize(ns.Decode64(text:sub(7)) or "")
    if type(msg) == "table" then outList[#outList + 1] = { msg = msg, chatType = e.chatType, to = e.to } end
  end
  return outList
end
local function Count(t, to, f)
  local n = 0
  for _, s in ipairs(Sent()) do
    if s.msg.t == t and (to == nil or s.to == to) and (f == nil or s.msg.f == f) then n = n + 1 end
  end
  return n
end
local kid = { n = "Kid", s = "Small", r = "Forever", c = "PRIEST", l = 5, m = 77, a = "acc2", at = now - 10 }

out("== a character of WANJ not known here yet")
check(not Sy.Trusted("Kid Small-Forever"), "Kid Small: not known (played on WANJ since the files came)")
From("Kid-Forever", { t = "B", k = "g", e = { { "Kid Small-Forever", kid.at, kid } }, w = "Kid Small" })
check(G.db.chars["Kid Small-Forever"] == nil, "naming no account: nothing taken")
From("Kid-Forever", { t = "B", k = "g", e = { { "Kid Small-Forever", kid.at, kid } }, a = "fr1", w = "Kid Small" })
check(G.db.chars["Kid Small-Forever"] == nil, "naming a friend's account: nothing taken")
From("Kid-Forever", { t = "B", k = "g", e = { { "Kid Small-Forever", kid.at, kid } }, a = "acc2", w = "Kid Small" }, "WHISPER", "anotherkeyanother")
check(G.db.chars["Kid Small-Forever"] == nil, "not signed with the key: nothing taken")
From("Kid-Forever", { t = "B", k = "g", e = { { "Kid Small-Forever", kid.at, kid } }, a = "acc2", w = "Kid Small" })
local rec = G.db.chars["Kid Small-Forever"]
check(rec and rec.l == 5 and rec.m == 77 and rec.a == "acc2", "signed, naming WANJ: its gold taken (level 5)")
check(Sy.Trusted("Kid Small-Forever") and Sy.db.ownChars["Kid Small-Forever"], "one of the player's, kept as such (by its whole name)")
check(not Sy.Trusted("Kid-Forever") and Sy.db.ownChars["Kid-Forever"] == nil, "never by its first name alone")
local peers = table.concat(Sy.Peers(), ",")
check(peers:find("Kid Small", 1, true) ~= nil, "heard by whisper: whispered to by its whole name: " .. peers)

out("== its hello, by whisper: answered by whisper, by its whole name")
M.addonSent = {}
From("Kid-Forever", { t = "H", d = {}, a = "acc2", w = "Kid Small" })
Drain()
check(Count("B", "Kid Small") >= 1, "what this one has, whispered to Kid Small (" .. Count("B", "Kid Small") .. " messages)")
check(Count("H", "Kid Small") == 1, "a hello back to Kid Small")
check(Count("B", "Kid") == 0 and Count("H", "Kid") == 0, "never to the first name alone (no one on WoW Forever)")
local anyOut = Sent()[1]
check(anyOut and anyOut.msg.a == "acc1" and anyOut.msg.w == "Lola Moon", "each message names this account and this character's whole name")

out("== an update asked by Kid: everything, at once, both ways")
M.addonSent = {}
money = 2500
From("Kid-Forever", { t = "H", d = {}, f = 1, a = "acc2", w = "Kid Small" })
Drain()
local me = G.db.chars["Lola Moon-Forever"]
check(me and me.m == 2500, "this character's gold read now (" .. tostring(me and me.m) .. ")")
local sawMine = false
for _, s in ipairs(Sent()) do
  if s.msg.t == "B" and s.msg.k == "g" and s.to == "Kid Small" then
    for _, e in ipairs(s.msg.e or {}) do if e[1] == "Lola Moon-Forever" and type(e[3]) == "table" and e[3].m == 2500 then sawMine = true end end
  end
end
check(sawMine, "its new gold sent to Kid at once (no half-minute wait)")
local back
for _, s in ipairs(Sent()) do if s.msg.t == "H" and s.to == "Kid Small" then back = s.msg end end
check(back and back.f == 2, "a hello back, though Kid was greeted a moment ago (an answer: asks no other)")
check(back and back.d and back.d.v == nil, "never the prices compared (a whole scan)")
if ns.Craft then check(back and back.d and back.d.p ~= nil, "the recipes compared too") end
M.addonSent = {}
From("Kid-Forever", { t = "H", d = {}, f = 2, a = "acc2", w = "Kid Small" })
Drain()
check(Count("H") == 0, "its answer not answered again")

out("== the update asked here")
local online = { ["Frank Bold"] = true, ["Kid Small"] = true }
local Online = ns.AltFriends.Online
ns.AltFriends.Online = function(name) return online[name] == true end
M.addonSent = {}
money = 3000
local names
local started = Sy.Update(function(list) names = list end)
check(started, "started")
check(G.db.chars["Lola Moon-Forever"].m == 3000, "this character's gold read first")
From("Kid-Forever", { t = "H", d = {}, f = 2, a = "acc2", w = "Kid Small" }) -- (Kid's answer)
Drain()
local asked = {}
for _, m in ipairs(M.addonSent) do if m[1] == "ClaraFriends" and (m[2]:match("^(.-)~[^~]+~[^~]*$") or m[2]) == "?" then asked[m[4]] = true end end
check(asked["Gus Gray"] and not asked["Frank Bold"] and not asked["Fay Pal"], "Gus (WANJ, not known online) asked about now; not Frank (online), not Fay (a friend's)")
check(Count("H", "Frank Bold", 1) == 1 and Count("H", "Kid Small", 1) == 1, "a hello asking for everything whispered to Frank and Kid")
check(Count("H", "Fay Pal") == 0, "nothing to Fay")
check(names and table.concat(names, ",") == "Kid Small", "after a few seconds: Kid answered (" .. table.concat(names or {}, ",") .. ")")
ns.AltFriends.Online = Online

out("== the gold window's button")
G.Toggle(true)
local f = ClaraMoneyFrame
check(f and f.update and f.update:IsShown(), "Update beside Reorder and By level")
check(f:GetWidth() >= 2 * 14 + 3 * 120 + 12, "the window wide enough for the three")
M.log = {}
M.addonSent = {}
f.update:GetScript("OnClick")(f.update)
check(f.update:GetText() == "..." and not f.update:IsEnabled(), "waiting: '...'")
From("Frank-Forever", { t = "H", d = {}, f = 2, a = "acc2", w = "Frank Bold" })
for _ = 1, 60 do M.RunTimer() end
Drain()
check(f.update:IsEnabled() and f.update:GetText() == "Update", "then back")
local said = table.concat(M.log, "\n")
check(said:find("up to date with Frank", 1, true) ~= nil, "the ones that answered in the chat: " .. said:gsub("\n", " | "))

out("")
out(fails .. " failure(s)")
