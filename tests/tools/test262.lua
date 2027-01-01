-- The sync's lighter form (Modules/Sync, the report's C): a Clara whose hello says z compares in two steps (only its
-- entries' times, L; then only the ones asked for, W; then only those, B), its messages compressed (LibDeflate: "~",
-- the signature, then the deflated message), read only once signed with the key; an older Clara (no z) gets the whole
-- buckets in base64 as before, and a hello is always in base64; a hello back says r and gets none back; the same
-- entries asked of the same character once in a while only; the prices never sent live (the files bring them),
-- not even once the auction house closes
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
      ["dave dee"] = { name = "Dave Dee", last = 40, cats = { bankalt = true } },
      ["frank bold"] = { name = "Frank Bold", last = 50, cats = { mainalt = true } },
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


local function Run() for _ = 1, 3000 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end end
Run()
local channel = "ClaraSync" .. ("%06x"):format(Sync.Hash(ClaraSyncDB.key))
table.insert(S.channels, channel)
M.Fire("PLAYER_ENTERING_WORLD"); Run()
check(Sync.Status().channel, "the hidden channel joined")
local Deflate = LibStub and LibStub("LibDeflate", true)
check(Deflate and Deflate.CompressDeflate, "LibDeflate there (Clara's Libs)")

-- what was sent, read back in either form
local function Read(text)
  if text:sub(1, 1) == "~" then
    local packed = Deflate:DecodeForWoWAddonChannel(text:sub(8))
    return text:sub(2, 7), ns.Deserialize(Deflate:DecompressDeflate(packed)), true
  end
  return text:sub(1, 6), ns.Deserialize(ns.Decode64(text:sub(7)) or ""), false
end
local function Sent(from)
  local whole, msgs = {}, {}
  for i = from or 1, #M.addonSent do
    local p = M.addonSent[i]
    if p[1] == "ClaraSync" then
      local id, k, n, body = p[2]:match("^(%w%w%d)(%d+)/(%d+):(.*)$")
      local slot = p[3] .. tostring(p[4]) .. id
      whole[slot] = whole[slot] or {}
      whole[slot][tonumber(k)] = body
      if #whole[slot] == tonumber(n) then
        local text = table.concat(whole[slot])
        local tag, msg, zipped = Read(text)
        msgs[#msgs + 1] = { tag = tag, msg = msg, zipped = zipped, chatType = p[3], target = p[4], text = text }
        whole[slot] = nil
      end
    end
  end
  return msgs
end
local WHOLE = { Frank = "Frank Bold" }
local function Deliver(msg, sender, chatType, key, zip)
  msg.w = msg.w or WHOLE[sender]
  local text
  if zip then
    local packed = Deflate:EncodeForWoWAddonChannel(Deflate:CompressDeflate(ns.Serialize(msg)))
    text = "~" .. ("%06x"):format(Sync.Hash((key or ClaraSyncDB.key) .. packed)) .. packed
  else
    local payload = ns.Encode64(ns.Serialize(msg))
    text = ("%06x"):format(Sync.Hash((key or ClaraSyncDB.key) .. payload)) .. payload
  end
  local n = math.ceil(#text / 100)
  for i = 1, n do Sync.OnAddon("ClaraSync", "ab1" .. i .. "/" .. n .. ":" .. text:sub((i - 1) * 100 + 1, i * 100), chatType, sender) end
end
local function Of(msgs, t) local out = {} for _, m in ipairs(msgs) do if m.msg and m.msg.t == t then out[#out + 1] = m end end return out end

out("== a hello back (r) from a Clara that compares in two steps (z)")
local mark = #M.addonSent + 1
Deliver({ t = "H", d = {}, z = 1, r = 1 }, "Frank", "CHANNEL")
Run()
local msgs = Sent(mark)
check(#Of(msgs, "L") > 0 and #Of(msgs, "B") == 0, "only each bucket's times (L), none of the entries (" .. #Of(msgs, "L") .. " L)")
check(#Of(msgs, "H") == 0, "a hello back: none back")
local allZipped = true
for _, m in ipairs(Of(msgs, "L")) do if not m.zipped then allZipped = false end end
check(allZipped, "compressed: its hello said it reads that form")
check(Sync.zip["Frank Bold-"] == true, "its Clara noted as reading it")

out("== its first hello (no r)")
mark = #M.addonSent + 1
Deliver({ t = "H", d = {}, z = 1 }, "Frank", "CHANNEL")
Run()
msgs = Sent(mark)
local back = Of(msgs, "H")[1]
check(back and back.msg.r == 1 and back.msg.z == 1 and not back.zipped, "a hello back: r, z, in base64 (any Clara reads a hello)")

out("== its times heard (L): only what it has newer or this one lacks asked for (W)")
local K = "r"
local d = mdb.st.r
local function StampOf(key)
  for b = 1, 8 do for _, e in ipairs(Sync.Stamps(K, b)) do if e[1] == key then return e[2], e[3], b end end end
end
local daveAt, daveHash, daveB = StampOf("dave dee")
local erinAt, erinHash = StampOf("erin eff")
local frankAt, frankHash = StampOf("frank bold")
check(daveAt and erinAt and frankAt, "this one's entries and their times")
mark = #M.addonSent + 1
Deliver({ t = "L", k = K, b = 1, s = {
  { "dave dee", daveAt - 5, 1 },          -- (older there)
  { "erin eff", erinAt + 100, 1 },        -- (newer there)
  { "zoe zed", 10, 1 },                   -- (not here)
  { "frank bold", frankAt, frankHash },   -- (the same)
  { "dave dee2", 1, 1 },
} }, "Frank", "CHANNEL", nil, true)
Run()
msgs = Sent(mark)
local W = Of(msgs, "W")[1]
local wanted = {}
for _, key in ipairs(W and W.msg.q or {}) do wanted[key] = true end
check(W and wanted["erin eff"] and wanted["zoe zed"] and wanted["dave dee2"], "asked for: the newer there and the ones not here")
check(W and not wanted["dave dee"] and not wanted["frank bold"], "not the older there, nor the same")
check(W and W.zipped, "a compressed message read (signed with the key)")
mark = #M.addonSent + 1
Deliver({ t = "L", k = K, b = 1, s = { { "erin eff", erinAt + 100, 1 } } }, "Frank", "CHANNEL", nil, true)
Run()
check(#Of(Sent(mark), "W") == 0, "the same asked again a moment later (two hellos crossing): not asked twice")
mark = #M.addonSent + 1
Deliver({ t = "L", k = K, b = 1, s = { { "dave dee", daveAt, daveHash + 1 } } }, "Frank", "CHANNEL", nil, true)
Run()
W = Of(Sent(mark), "W")[1]
check(W and W.msg.q[1] == "dave dee", "the same time with another content: asked for (the two kept the same way)")

out("== entries asked for (W): only those sent")
mark = #M.addonSent + 1
Deliver({ t = "W", k = K, q = { "dave dee" } }, "Frank", "CHANNEL", nil, true)
Run()
local B = Of(Sent(mark), "B")
check(#B == 1 and #B[1].msg.e == 1 and B[1].msg.e[1][1] == "dave dee" and B[1].msg.e[1][2] == daveAt, "one message, the one entry, with its time")
check(B[1] and B[1].zipped, "compressed")

out("== a compressed message not signed with the key")
local before = mdb.recipients["ivy ink"]
Deliver({ t = "B", k = "r", e = { { "ivy ink", 9999, { n = "Ivy Ink", l = 1, c = {} } } } }, "Frank", "CHANNEL", "wrongkey12345678", true)
check(before == nil and mdb.recipients["ivy ink"] == nil, "nothing undone, nothing taken")
Deliver({ t = "B", k = "r", e = { { "ivy ink", 9999, { n = "Ivy Ink", l = 1, c = {} } } } }, "Frank", "CHANNEL", nil, true)
check(mdb.recipients["ivy ink"] ~= nil, "signed: taken")

out("== the size")
local big = {}
for i = 1, 60 do big[#big + 1] = { "Char " .. i .. "-", 1700000000 + i, { bags = { [2589] = i, [4306] = 3, [2770] = 20 }, bank = { [2592] = 5 }, mail = {}, at = 1700000000 + i, class = "MAGE" } } end
local raw = ns.Serialize({ t = "B", k = "h", e = big })
local plain, packed = #ns.Encode64(raw), #Deflate:EncodeForWoWAddonChannel(Deflate:CompressDeflate(raw))
check(packed < plain * 0.5, ("a character's stock, 60 of them: %d bytes compressed, %d in base64"):format(packed, plain))

out("== an older Clara (no z)")
now = now + 120
mark = #M.addonSent + 1
Deliver({ t = "H", d = {} }, "Frank", "CHANNEL")
Run()
msgs = Sent(mark)
local anyZipped = false
for _, m in ipairs(msgs) do if m.zipped then anyZipped = true end end
check(#Of(msgs, "B") > 0 and #Of(msgs, "L") == 0, "the whole buckets, as before")
check(not anyZipped and Sync.zip["Frank Bold-"] == nil, "in base64 only: it would not read the other form")

out("== the prices: never sent live (the Windows script brings them at logout)")
local Pr = ns.Prices
if Pr and Pr.db then
  M.Fire("AUCTION_HOUSE_CLOSED")
  Deliver({ t = "H", d = {}, z = 1, r = 1 }, "Frank", "CHANNEL") -- (Frank reads the compressed form again)
  Run()
  local function PriceSent(from)
    for _, m in ipairs(Of(Sent(from), "B")) do
      if m.msg.k == "v" then for _, e in ipairs(m.msg.e) do if e[1] == "Forever/106" then return e[3].m end end end
    end
  end
  mark = #M.addonSent + 1
  Pr.Record("106", 1000, 5, "Forever")
  Run()
  check(PriceSent(mark) == nil, "a new price of an item a character holds: not sent")
  mark = #M.addonSent + 1
  Pr.Record("106", 1030, 5, "Forever")
  Run()
  check(PriceSent(mark) == nil and Pr.db.items["Forever/106"].m == 1030, "3 %: kept here, not sent (the files bring it)")
  M.Fire("AUCTION_HOUSE_SHOW")
  mark = #M.addonSent + 1
  Pr.Record("106", 1200, 5, "Forever")
  for _ = 1, 5 do M.RunTimer() end
  check(PriceSent(mark) == nil, "16 %, the auction house open: not sent")
  M.Fire("AUCTION_HOUSE_CLOSED")
  Run()
  check(PriceSent(mark) == nil, "the auction house closed: not sent either")
  M.Fire("AUCTION_HOUSE_SHOW")
  mark = #M.addonSent + 1
  Pr.Record("106", 2000, 5, "Forever")
  Run()
  check(PriceSent(mark) == nil and Pr.db.items["Forever/106"].m == 2000, "left open: kept here, not sent")
  M.Fire("AUCTION_HOUSE_CLOSED")
else
  out("(no prices in this version)")
end

out("")
out(fails .. " failure(s)")
