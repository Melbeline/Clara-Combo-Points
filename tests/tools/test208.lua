-- The gold window's Update (Modules/Sync): the player's own characters in the group, connected, are online for sure,
-- whatever the friends list knows: whispered (known by their GUID as one of the player's accounts'); never one offline,
-- never a stranger of the group. An answer slow to come is waited for a few seconds more; none at all: said, with who
-- was asked (by whisper, the hidden channel joined or not).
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
-- the group: Elle Woods (WANJ, online), Lia Moon (this account's, offline), Bob Stone (a stranger)
S.units = { party1 = { name = "Elle", guid = "Player-1-0000E11E", player = true, level = 44, class = "ROGUE" },
  party2 = { name = "Lia", guid = "Player-1-000011A0", player = true, level = 42 },
  party3 = { name = "Bob", guid = "Player-1-00000B0B", player = true, level = 30 } }
local surnames = { player = { "Charlotte", "Moon" }, party1 = { "Elle", "Woods" }, party2 = { "Lia", "Moon" }, party3 = { "Bob", "Stone" } }
function UnitNameUnmodified(u) local s = surnames[u] if s then return s[1], s[2] end end
local oldUnitName = UnitName
function UnitName(u) if u == "player" then return "Charlotte" end return oldUnitName(u) end
local connected = { party1 = true, party2 = false, party3 = true }
function UnitIsConnected(u) return connected[u] == true end
function GetNumSubgroupMembers() return 3 end
function GetNumGroupMembers() return 4 end
local money = 1000
function GetMoney() return money end
local now = 5000
time = function() return now end
ClaraMoneyDB = { me = "acc1", accounts = { acc1 = { n = "ICKSTU", at = 1 }, acc2 = { n = "WANJ", at = 1 }, fr1 = { n = "FRIEND", at = 1 } },
  chars = {
    ["Elle Woods-Forever"] = { n = "Elle", s = "Woods", r = "Forever", c = "ROGUE", l = 44, m = 65122, a = "acc2", at = 300, g = "Player-1-0000E11E" },
    ["Lia Moon-Forever"] = { n = "Lia", s = "Moon", r = "Forever", c = "MAGE", l = 42, m = 5, a = "acc1", at = 300, g = "Player-1-000011A0" },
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

out("== Elle Woods (WANJ) in the group, online; not in the friends list, the hidden channel not reaching her")
check(not ns.AltFriends.Online("Elle Woods"), "(the friends list does not know her online)")
local peers = table.concat(Sy.Peers(), ",")
check(peers == "Elle Woods", "whispered as one of the player's characters online: her alone (not Lia, offline; not Bob, a stranger): " .. peers)

out("== the gold window's Update: she is asked, by whisper")
G.Toggle(true)
local f = ClaraMoneyFrame
M.log = {}
M.addonSent = {}
f.update:GetScript("OnClick")(f.update)
for _ = 1, 3 do M.RunTimer() end
local toElle = 0
for _, m in ipairs(M.addonSent) do if m[1] == "ClaraSync" and m[3] == "WHISPER" and m[4] == "Elle Woods" then toElle = toElle + 1 end end
check(toElle > 0, "whispered to Elle Woods at once (" .. toElle .. " parts so far)")
check(Count("H", "Lia Moon") == 0 and Count("H", "Bob Stone") == 0, "nothing to Lia (offline) nor to Bob (a stranger)")

out("== her answer slow to come (a long one): still taken")
local waited = 0
for _ = 1, 4 do M.RunTimer(); waited = waited + 1 end
From("Elle-Forever", { t = "H", d = {}, f = 2, a = "acc2", w = "Elle Woods", g = "Player-1-0000E11E" })
Drain()
local said = table.concat(M.log, "\n")
check(said:find("up to date with Elle Woods", 1, true) ~= nil, "the window says it: " .. said:gsub("\n", " | "))
check(f.update:IsEnabled() and f.update:GetText() == "Update", "the button back")
check(Count("H", "Elle Woods", 1) == 1, "the whole hello asking for everything whispered to her, once")

out("== no answer at all: said, with who was asked and how")
M.log = {}
f.update:GetScript("OnClick")(f.update)
Drain()
said = table.concat(M.log, "\n")
check(said:find("none of your characters", 1, true) ~= nil, "none answered: said")
check(said:find("asked by whisper: Elle Woods", 1, true) ~= nil, "and who was asked: " .. said:gsub("\n", " | "))
connected.party1 = false
M.log = {}
Sy.seen["Elle Woods-Forever"] = nil
f.update:GetScript("OnClick")(f.update)
Drain()
said = table.concat(M.log, "\n")
check(said:find("asked by whisper: no one", 1, true) ~= nil, "her gone offline, no one else: 'no one' said: " .. said:gsub("\n", " | "))

out("")
out(fails .. " failure(s)")
