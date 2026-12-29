-- The sync between the WoW accounts (Modules/Sync): the other accounts' files merged at login (the newer
-- entry wins, an entry removed stays removed, the lists from before the sync put together), the key
-- shared (a newer generation first, then the smaller), the hidden channel, only the player's own accounts' characters
-- (played on one of them: each account's own list, brought by the script), nothing to the group, no question asked of
-- a stranger met in a group, the entries exchanged live (signed, in parts), each change sent as it comes
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, classicui = false, tullarange = false, names = false,
  tooltipanchor = false } }
MailFrame = CreateFrame("Frame", "MailFrame", UIParent)
SendMailFrame = CreateFrame("Frame", "SendMailFrame", MailFrame)
SendMailNameEditBox = CreateFrame("EditBox", "SendMailNameEditBox", SendMailFrame)
function SendMail() end
function UnitLevel() return 60 end
function UnitNameUnmodified(u) if u == "player" then return "Lola", "Moon" end end
local now = 5000
time = function() return now end
S.channels = { "General", "Trade" }
-- this account's lists, from before the sync (no times yet)
ClaraMailDB = { recipients = {
  ["dave dee"] = { name = "Dave Dee", last = 10, cats = { friend = true } },
  ["carol cee"] = { name = "Carol Cee", last = 20, cats = {} },
  ["erin eff"] = { name = "Erin Eff", last = 30, cats = {} } },
  st = { r = { ["carol cee"] = 1500, ["erin eff"] = 3000 } } }
-- another account's file, put in this one's by the script
ClaraSyncIncoming = { ["WANJ"] = {
  ClaraMailDB = { recipients = {
      ["dave dee"] = { name = "Dave Dee", last = 40, cats = { bankalt = true }, note = "herbes" },
      ["frank bold"] = { name = "Frank Bold", last = 50, cats = { mainalt = true }, note = "étoffes" },
      ["erin eff"] = { name = "Erin Eff", last = 60, cats = { customer = true } } },
    own = { ["frank bold"] = true },
    st = { r = { ["carol cee"] = 2000, ["frank bold"] = 2500, ["erin eff"] = 2900 }, o = { ["frank bold"] = 2500 } } },
  ClaraCraftDB = { chars = { ["Frank Bold-"] = { bags = { [106] = 7 }, bank = {}, mail = {}, at = 2600, class = "MAGE" } },
    sends = { ["Frank Bold--2700-1"] = { to = "Lola Moon-", at = 2700, items = { [106] = 3 } } } },
  ClaraSyncDB = { key = "0000aaaa0000aaaa", trusted = { ["Frank Bold-"] = true }, mine = { ["Frank Bold-"] = true } },
} }

local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
if not ns.Sync then out("(no sync between accounts in this version)"); out(""); out("0 failure(s)"); return end
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
local function Run() while M.timers and #M.timers > 0 do M.RunTimer() end end
for _ = 1, 20 do if ClaraSyncDB then break end M.RunTimer() end -- (the sync starts the next frame, after the others)
M.Fire("PLAYER_ENTERING_WORLD")
local Sync, Mail, Craft = ns.Sync, ns.Mail, ns.Craft
local mdb = ClaraMailDB

out("== the other accounts' files, at login")
check(Sync and ClaraSyncIncoming == nil, "taken in, then dropped from this account's file")
check(mdb.recipients["frank bold"] and mdb.recipients["frank bold"].cats.mainalt and mdb.own["frank bold"], "a character only the other account knew: here now")
check(mdb.recipients["carol cee"] == nil, "removed there after it changed here: removed here too")
check(mdb.recipients["frank bold"].note == "étoffes", "its note came with it (" .. tostring(mdb.recipients["frank bold"].note) .. ")")
check(mdb.recipients["dave dee"].note == "herbes", "the lists put together: the other's note taken, none here")
check(mdb.recipients["erin eff"] and mdb.recipients["erin eff"].last == 30 and not mdb.recipients["erin eff"].cats.customer, "changed here later: this account's kept")
check(mdb.recipients["dave dee"].cats.friend and mdb.recipients["dave dee"].cats.bankalt and mdb.recipients["dave dee"].last == 40,
  "from before the sync on both sides: the two put together")
check(Craft.db.chars["Frank Bold-"] and Craft.db.chars["Frank Bold-"].bags[106] == 7, "the other account's stock")
check(Craft.Mailed("Lola Moon-", 106) == 3, "and the mail it sent here")
check(ClaraSyncDB.gen == 1 and ClaraSyncDB.key ~= "0000aaaa0000aaaa" and next(ClaraSyncDB.trusted) == nil,
  "a file's key of an older generation: this account's own new one kept (made again once), no trusted list of before")
check(Sync.Trusted("Frank Bold-") and ClaraSyncDB.ownChars["Frank Bold-"], "the characters played there: the player's")
-- (WANJ's file has no gold: an account without gold, the script copies only what exists)
for _ = 1, 30 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end
local warned = false
for _, line in ipairs(M.log or {}) do if line:find("Installer", 1, true) then warned = true end end
check(not warned, "an account without gold: no message (an old script cannot be told from it)")
if ns.Money then
  local listed = false
  for _, id in ipairs(ns.Money.Accounts()) do if id ~= ns.Money.db.me then listed = true end end
  check(not listed, "and no column for it in the gold window")
end

out("== the channel")
Run()
local channel = "ClaraSync" .. ("%06x"):format(Sync.Hash(ClaraSyncDB.key))
local function Joined(name) for _, n in ipairs(M.joined) do if n == name then return true end end return false end
check(Joined(channel), "the hidden channel joined, after the game's own")
table.insert(S.channels, channel)
M.Fire("PLAYER_ENTERING_WORLD"); Run()
check(Sync.Status().channel, "in it")

-- what was sent: the parts put together, read back
local function Sent(from)
  local whole, msgs = {}, {}
  for i = from or 1, #M.addonSent do
    local p = M.addonSent[i]
    if p[1] == "ClaraSync" then
      local id, k, n, body = p[2]:match("^(%w%w%d)(%d+)/(%d+):(.*)$")
      local slot = p[3] .. id
      whole[slot] = whole[slot] or {}
      whole[slot][tonumber(k)] = body
      if #whole[slot] == tonumber(n) then
        local text = table.concat(whole[slot])
        local msg = ns.Deserialize(ns.Decode64(text:sub(7)))
        msgs[#msgs + 1] = { tag = text:sub(1, 6), msg = msg, chatType = p[3], target = p[4], text = text }
        whole[slot] = nil
      end
    end
  end
  return msgs
end
-- a message as another client sends it
local WHOLE = { Frank = "Frank Bold", Zed = "Zed Zap", Mallory = "Mallory Mal" }
local function Deliver(msg, sender, chatType, key)
  msg.w = msg.w or WHOLE[sender] -- (its whole name: the game's sender is its first name alone)
  local payload = ns.Encode64(ns.Serialize(msg))
  local tag = key == false and "------" or ("%06x"):format(Sync.Hash((key or ClaraSyncDB.key) .. payload))
  local text = tag .. payload
  local n = math.ceil(#text / 100)
  for i = 1, n do Sync.OnAddon("ClaraSync", "ab1" .. i .. "/" .. n .. ":" .. text:sub((i - 1) * 100 + 1, i * 100), chatType, sender) end
end

out("== each change as it comes")
local mark = #M.addonSent + 1
Mail.SetCategory("Gus Gray", "friend", true)
check(mdb.st.r["gus gray"] == now, "a change here: its time kept")
Run()
local msgs = Sent(mark)
local got
for _, m in ipairs(msgs) do if m.msg.t == "B" and m.msg.k == "r" then got = m end end
check(got and got.chatType == "CHANNEL" and got.msg.e[1][1] == "gus gray" and got.msg.e[1][3].c.friend, "sent on the channel at once, signed")
check(got and got.tag == ("%06x"):format(Sync.Hash(ClaraSyncDB.key .. got.text:sub(7))), "its signature: the shared key's")

out("== another of the player's characters, live")
now = 6000
Deliver({ t = "B", k = "r", e = { { "gus gray", 5900, { n = "Gus Gray", l = 99, c = { bankalt = true } } }, { "hal hue", 5800, { n = "Hal Hue", l = 1, c = {} } } } },
  "Frank", "CHANNEL")
check(mdb.recipients["gus gray"].cats.bankalt and not mdb.recipients["gus gray"].cats.friend and mdb.recipients["hal hue"], "its newer entries taken")
Deliver({ t = "B", k = "r", e = { { "gus gray", 100, false } } }, "Frank", "CHANNEL")
check(mdb.recipients["gus gray"], "an older removal: ignored")
Deliver({ t = "B", k = "r", e = { { "hal hue", 5950, false } } }, "Frank", "CHANNEL")
check(mdb.recipients["hal hue"] == nil and mdb.st.r["hal hue"] == 5950, "a newer removal: removed, its time kept")
Deliver({ t = "B", k = "r", e = { { "ivy ink", 5950, { n = "Ivy Ink", l = 1, c = {} } } } }, "Mallory", "CHANNEL", "wrongkey12345678")
check(mdb.recipients["ivy ink"] == nil, "signed with another key: nothing taken")
S.inCombat = false

out("== meeting: what the other lacks")
mark = #M.addonSent + 1
local digests = Sync.Digests()
digests.r = { 0, 0, 0, 0, 0, 0, 0, 0 }
Deliver({ t = "H", d = digests }, "Frank", "CHANNEL")
Run()
msgs = Sent(mark)
local buckets, hello = 0, false
for _, m in ipairs(msgs) do
  if m.msg.t == "B" and m.msg.k == "r" then buckets = buckets + 1 end
  if m.msg.t == "H" then hello = true end
end
check(buckets > 0 and buckets <= 8, "its digests differ: the differing buckets sent (" .. buckets .. ")")
check(hello, "and a hello back, for what it has that this one lacks")
mark = #M.addonSent + 1
Deliver({ t = "H", d = Sync.Digests() }, "Frank", "CHANNEL")
Run()
buckets = 0
for _, m in ipairs(Sent(mark)) do if m.msg.t == "B" then buckets = buckets + 1 end end
check(buckets == 0, "the same digests: nothing sent")

out("== a character met in a group, not the player's")
S.group = "party"
mark = #M.addonSent + 1
Deliver({ t = "H", d = {} }, "Zed", "PARTY", "zedkey0000000000")
Run()
check(not (M.popup and M.popup.which == "CLARA_SYNC_TRUST"), "unknown, its hello: no question asked")
check(#Sent(mark) == 0, "and nothing sent to it")
local before = ClaraSyncDB.key
Deliver({ t = "K", k = "0000000000000001" }, "Zed", "WHISPER", false)
check(ClaraSyncDB.key == before, "a key whispered by one not the player's: ignored")
Deliver({ t = "B", k = "r", e = { { "ivy ink", 9999, { n = "Ivy Ink", l = 1, c = {} } } } }, "Zed", "CHANNEL")
check(mdb.recipients["ivy ink"] == nil, "signed with our key by one not the player's (a key once known elsewhere): nothing taken")

out("== the player's own character, with another key")
-- (Frank in this character's party: a message on the group's channel is taken only from one of its members)
S.units = S.units or {}
S.units.party1 = { name = "Frank", surname = "Bold", guid = "Player-1-0000FB01", player = true }
local soloName = UnitNameUnmodified
function UnitNameUnmodified(u) local x = S.units and S.units[u] if x and x.surname then return x.name, x.surname end return soloName(u) end
GetNumSubgroupMembers = function() return 1 end
mark = #M.addonSent + 1
Deliver({ t = "H", d = {} }, "Frank", "PARTY", "frankkey00000000")
Run()
local key
for _, m in ipairs(Sent(mark)) do if m.msg.t == "K" and m.chatType == "WHISPER" then key = m end end
check(key and (key.target == "Frank Bold" or key.target == "Frank Bold-") and key.tag == "------", "our key whispered to it")
Deliver({ t = "K", k = "00000000zzzzzzzz" }, "Frank", "WHISPER", false)
Run()
check(ClaraSyncDB.key == "00000000zzzzzzzz", "its key smaller: taken")
check(Joined("ClaraSync" .. ("%06x"):format(Sync.Hash("00000000zzzzzzzz"))), "the channel changed with it")
table.insert(S.channels, "ClaraSync" .. ("%06x"):format(Sync.Hash("00000000zzzzzzzz")))
M.Fire("PLAYER_ENTERING_WORLD"); Run()
local group = false
for _, p in ipairs(M.addonSent) do if p[1] == "ClaraSync" and (p[3] == "PARTY" or p[3] == "RAID") then group = true end end
check(not group, "nothing of the sync ever sent to the group")

out("== the stock")
mark = #M.addonSent + 1
S.bags = { [106] = 1 }
S.container = nil
Craft.db.chars["Lola Moon-"].at = 0
Craft.ScanBags()
Run()
check(#Sent(mark) > 0, "a character's stock: sent")
Deliver({ t = "B", k = "h", e = { { "Lola Moon-", 99999, { bags = { [106] = 999 }, bank = {}, mail = {}, at = 99999 } } } }, "Zed", "CHANNEL")
check(Craft.db.chars["Lola Moon-"].bags[106] ~= 999, "this character's own stock: never taken from another")

out("== off")
Sync.SetOn(false)
mark = #M.addonSent + 1
Mail.SetCategory("Jo Jay", "friend", true)
Run()
check(#Sent(mark) == 0, "unticked: nothing sent")
Sync.SetOn(true)

out("")
out(fails .. " failure(s)")
