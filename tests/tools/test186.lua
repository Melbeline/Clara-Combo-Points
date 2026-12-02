-- Chat look: a channel's name shortened to its number, "[4. Trade - French 43]" shown "[4]" (its box on by default,
-- on the module's card): the channel's link kept (a click still writes in it), the general and community channels too,
-- a line without a player (no head, no level) too; the other chats untouched; the box off, or Prat's own channel names
-- on: left as the game (or Prat) wrote it.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, classicui = false, tullarange = false, names = false,
  tooltipanchor = false, mail = false, reverseengineering = false } }
local info = { ["Player-1-0001"] = { "Druid", "DRUID", "Night Elf", "NightElf", 3, "Lia", "Forever", 40 } }
function GetPlayerInfoByGUID(guid) local t = info[guid] if t then return unpack(t, 1, 8) end end
local ns = {}
S.class = "DRUID"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
if not ns.ChatLookShort then out("(no channel numbers in this version)"); out(""); out("0 failure(s)"); return end

local entry
local win = { GetFont = function() return "font", 14 end, dirty = 0 }
function win:MarkDisplayDirty() self.dirty = self.dirty + 1 end
win.historyBuffer = { GetEntryAtIndex = function(_, i) return i == 1 and entry or nil end }
local args = { "lf tank", "Lia-Forever", "", "", "", "", 0, 4, "", 0, 12, "Player-1-0001" }
local function Show(line, event, a)
  entry = { message = line, extraData = { 1, 2, 3, event, a or args } }
  ns.ChatLookAfter(win, line, 1, 1, 1, 1, 2, 3, event, a or args)
  return entry.message
end

out("== by default: the number alone")
local sw
for _, x in ipairs(ns.qolSwitches.chatlook) do if x.label == "CL_CHANNEL" then sw = x end end
check(sw and sw.get(), "its box, on by default")
local TRADE = "|Hchannel:channel:4|h[4. Trade - French 43]|h |Hplayer:Lia-Forever:12:CHANNEL:4|h[Lia Moon]|h: lf tank"
local o = Show(TRADE, "CHAT_MSG_CHANNEL")
check(o:find("|Hchannel:channel:4|h[4]|h ", 1, true) == 1 and not o:find("Trade", 1, true), "[4]: " .. o)
check(o:find("|Hplayer:Lia-Forever:12:CHANNEL:4|h[Lia Moon]|h", 1, true) ~= nil, "the rest of the line kept")
local GEN = "[19:46:37] |Hchannel:channel:1|h[1. General - Elwynn Forest]|h |Hplayer:Bob-Forever:13:CHANNEL:1|h[Bob]|h: hi"
local o2 = Show(GEN, "CHAT_MSG_CHANNEL", { "hi", "Bob-Forever", "", "", "", "", 0, 1, "", 0, 13, "nope" })
check(o2 == "[19:46:37] |Hchannel:channel:1|h[1]|h |Hplayer:Bob-Forever:13:CHANNEL:1|h[Bob]|h: hi", "no player known (no head, no level): still [1]: " .. o2)
local COM = "|Hchannel:channel:5|h[5. Community: L2P]|h |Hplayer:Lia-Forever:14:COMMUNITIES_CHANNEL|h[Lia Moon]|h: yo"
check(Show(COM, "CHAT_MSG_COMMUNITIES_CHANNEL"):find("|h[5]|h", 1, true) ~= nil, "a community's channel: [5]")
local PARTY = "|Hchannel:PARTY|h[Party]|h |Hplayer:Lia-Forever:15:PARTY|h[Lia Moon]|h: re"
check(Show(PARTY, "CHAT_MSG_PARTY"):find("[Party]", 1, true) ~= nil, "the party's: untouched")
check(ns.ChatLookShort("|Hchannel:channel:12|h[12. LookingForGroup]|h x") == "|Hchannel:channel:12|h[12]|h x", "two digits: [12]")
local secret = M.Secret(TRADE)
entry = { message = secret, extraData = { 1, 2, 3, "CHAT_MSG_CHANNEL", args } }
local ok = pcall(ns.ChatLookAfter, win, secret, 1, 1, 1, 1, 2, 3, "CHAT_MSG_CHANNEL", args)
check(ok and entry.message == secret, "a line kept secret: left as it is")

out("== Prat's own channel names on: Prat's")
local pratMods = { ChannelNames = { db = { profile = { on = true } } } }
Prat = { Addon = { GetModule = function(_, name) return pratMods[name] end } }
check(Show(TRADE, "CHAT_MSG_CHANNEL"):find("[4. Trade", 1, true) ~= nil, "left as written")
Prat = nil

out("== the box off: the game's")
sw.set(false)
check(ClaraComboPointsDB.chatLook.channel == false and not sw.get(), "unticked: kept")
check(Show(TRADE, "CHAT_MSG_CHANNEL"):find("[4. Trade - French 43]", 1, true) ~= nil, "the whole name")
sw.set(true)
check(sw.get() and ClaraComboPointsDB.chatLook.channel == nil, "ticked again: its default")

out("")
out(fails .. " failure(s)")
