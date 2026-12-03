-- The bank kept as it is seen (Modules/Crafting, Modules/BankView), whatever the sync does at the login: an old gold
-- record by the first name alone ("Elle-Forever", as Reverse Engineering keys this very character) that another
-- account's id kept, let go by the sync as not the player's, takes nothing of this character's stock with it (its bank,
-- its bags); this character's entry, taken away by anything, is put back as it is read. The bank seen open by the game's
-- bank event, or by the newer interaction event (a banker), or by the game's bank window shown: read, kept, shown in
-- Clara's bank window (never "never seen" with the bank open); with the bank open, the window shows it as it is now,
-- as Baganator does (its live bank). An item whose data is not loaded yet read from its place (as Syndicator does); the
-- account bank locked, or answering no slot: what was kept stays. /cl souris: where the bank reading stands.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false,
  leatrix = false, nodesight = false, wst = false, dynamiccam = false, dialogkey = false, xtolevel = false, minimapdrawer = false,
  classicui = false, tullarange = false, tooltipanchor = false, names = false } }
local now = 1800000000
time = function() return now end
GetNormalizedRealmName = function() return "Forever" end
Constants = Constants or {}
Constants.CharacterNameSeparatorConsts = { CHARACTERNAME_SURNAME_SEPARATOR = " ", CHARACTERNAME_REALMNAME_SEPARATOR = "-" }
local oldName = UnitName
function UnitName(u) if u == "player" then return "Elle" end return oldName(u) end
function UnitNameUnmodified(u) if u == "player" then return "Elle", "Woods" end end
function GetMoney() return 31884 end
-- the gold tracker: this account (acc1), WANJ (acc2); an old record by the first name alone, kept under an id the
-- player's accounts do not know (another computer's Clara, or an account removed)
ClaraMoneyDB = { me = "acc1", accounts = { acc1 = { n = "ICKSTU", at = 1 }, acc2 = { n = "WANJ", at = 1 } },
  chars = { ["Elle-Forever"] = { n = "Elle", r = "Forever", c = "ROGUE", l = 40, m = 5, a = "zzz9", at = 100 },
    ["Gus Gray-Forever"] = { n = "Gus", s = "Gray", r = "Forever", c = "MAGE", l = 20, m = 5, a = "acc2", at = 300 } } }
ClaraSyncDB = { key = "keykeykeykeykeyk", gen = 1, own = { acc2 = true } }
ClaraCraftDB = { chars = { ["Elle-Forever"] = { bags = { [2589] = 1 }, bank = {}, mail = {}, at = 10, class = "ROGUE" } } }
-- WoW Forever's bank: its first tab (container 6) of 24 slots, its second (7) of 16; -1 is the keyring, never the bank
MOCK.bankTabs = { [Enum.BankType.Character] = { 6, 7 }, [Enum.BankType.Account] = { 15 } }
C_Container = C_Container or {}
local items = { [6] = { [1] = { hyperlink = "|cffffffff|Hitem:2589::::::::40:::::::::|h[Linen Cloth]|h|r", stackCount = 20, itemID = 2589 } },
  [7] = { [3] = { hyperlink = "|cffffffff|Hitem:2592::::::::40:::::::::|h[Wool Cloth]|h|r", stackCount = 5, itemID = 2592 } },
  [-1] = { [1] = { hyperlink = "|cffffffff|Hitem:6948::::::::40:::::::::|h[Hearthstone]|h|r", stackCount = 1, itemID = 6948 } } }
local sizes = { [6] = 24, [7] = 16, [0] = 16, [-1] = 12 }
C_Container.GetContainerNumSlots = function(bag) return sizes[bag] or 0 end
C_Container.GetContainerItemInfo = function(bag, slot) return items[bag] and items[bag][slot] end
StoreMicroButton = CreateFrame("Button", "StoreMicroButton", UIParent)
-- an account bank (its first tab, container 15), and the game's item places (an item whose data is not loaded: the
-- container answers nothing for it)
local unloaded = {}
C_Item.DoesItemExist = function(loc) return type(loc) == "table" and unloaded[loc.bagID] and unloaded[loc.bagID][loc.slotIndex] ~= nil or false end
C_Item.GetItemID = function(loc) local u = unloaded[loc.bagID] and unloaded[loc.bagID][loc.slotIndex]; return u and u[1] end
C_Item.GetStackCount = function(loc) local u = unloaded[loc.bagID] and unloaded[loc.bagID][loc.slotIndex]; return u and u[2] end
S.class = "ROGUE"; S.locale = "enUS"
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
local function Drain() for _ = 1, 300 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end end
Drain()
local C = ns.Craft
if not (C and ns.BankViewToggle) then out("(no bank view in this version)"); out(""); out("0 failure(s)"); return end
M.Fire("PLAYER_ENTERING_WORLD", true, false)
Drain()

out("== the login: the old record let go, this character's stock kept")
check(C.me == "Elle Woods-Forever", "this character: " .. tostring(C.me))
check(C.db.chars["Elle-Forever"] == nil, "(its old entry by the first name alone moved to its whole name)")
check(C.db.chars["Elle Woods-Forever"] ~= nil, "its entry in Reverse Engineering's data, whatever the sync let go")
check(ns.Money.db.chars["Elle-Forever"] == nil or ns.Money.db.chars["Elle-Forever"].a ~= "zzz9", "(the old record by the first name alone gone)")

out("== the bank opened: read, kept, shown")
M.Fire("BANKFRAME_OPENED")
Drain()
local c = C.db.chars["Elle Woods-Forever"]
check(c and c.view and c.view.t[1] == 24 and c.view.s[1] == "item:2589::::::::40;20", "its bank read slot by slot and kept")
check(c and c.bank[2589] == 20 and c.bank[2592] == 5, "its counts: Linen Cloth 20, Wool Cloth 5")
local chars = ns.BankViewCharacters()
check(chars[1] == "Elle Woods-Forever", "in Clara's bank window's list")
ns.BankViewToggle()
local f = ns.BankViewFrame
check(f:IsShown() and ns.BankViewButtons[1].link == "item:2589::::::::40", "shown in it, slot 1: Linen Cloth")
check(ns.BankViewNameOf("Elle Woods-Forever") == "Elle Woods", "named in full: " .. ns.BankViewNameOf("Elle Woods-Forever"))
M.Fire("BANKFRAME_CLOSED")
f:Hide()

out("== its entry taken away by anything: put back as it is read")
C.db.chars["Elle Woods-Forever"] = nil
items[6][2] = { hyperlink = "|cffffffff|Hitem:4306::::::::40:::::::::|h[Silk Cloth]|h|r", stackCount = 3, itemID = 4306 }
M.Fire("BANKFRAME_OPENED")
Drain()
c = C.db.chars["Elle Woods-Forever"]
check(c and c.view and c.view.s[2] == "item:4306::::::::40;3", "back, its bank as it is now")
M.Fire("BANKFRAME_CLOSED")

out("== the bank seen by the newer interaction event alone (a banker)")
items[6][3] = { hyperlink = "|cffffffff|Hitem:2592::::::::40:::::::::|h[Wool Cloth]|h|r", stackCount = 2, itemID = 2592 }
M.Fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 8)
Drain()
c = C.db.chars["Elle Woods-Forever"]
check(c.view.s[3] == "item:2592::::::::40;2", "read")
M.Fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", 8)
items[6][4] = { hyperlink = "|cffffffff|Hitem:2592::::::::40:::::::::|h[Wool Cloth]|h|r", stackCount = 1, itemID = 2592 }
M.Fire("PLAYERBANKSLOTS_CHANGED", 4)
Drain()
check(C.db.chars["Elle Woods-Forever"].view.s[4] == nil, "closed: a slot's change elsewhere not read (the bank no longer there)")
M.Fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 5) -- (a merchant)
Drain()
check(C.db.chars["Elle Woods-Forever"].view.s[4] == nil, "another window (a merchant): not the bank")

out("== a character banker (the newer kind): read")
items[6][5] = { hyperlink = "|cffffffff|Hitem:2589::::::::40:::::::::|h[Linen Cloth]|h|r", stackCount = 9, itemID = 2589 }
M.Fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 67)
Drain()
check(C.db.chars["Elle Woods-Forever"].view.s[5] == "item:2589::::::::40;9", "read")
M.Fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", 67)
out("== an account banker, this character's bank not viewable there: what was kept stays")
Enum.BankType = Enum.BankType or { Character = 0, Account = 2 }
C_Bank = C_Bank or {}
local oldCan = C_Bank.CanViewBank
C_Bank.CanViewBank = function(kind) return kind ~= Enum.BankType.Character end
items[6][5] = nil
M.Fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 68)
Drain()
check(C.db.chars["Elle Woods-Forever"].view.s[5] == "item:2589::::::::40;9", "kept as it was")
M.Fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", 68)
C_Bank.CanViewBank = oldCan
items[6][5] = { hyperlink = "|cffffffff|Hitem:2589::::::::40:::::::::|h[Linen Cloth]|h|r", stackCount = 9, itemID = 2589 }

out("== the bank seen by the game's bank window shown")
BankFrame = CreateFrame("Frame", "BankFrame", UIParent)
BankFrame:Show()
M.Fire("PLAYERBANKSLOTS_CHANGED", 4)
Drain()
check(C.db.chars["Elle Woods-Forever"].view.s[4] == "item:2592::::::::40;1", "its window shown, a slot changed: read")
BankFrame:Hide()

out("== Clara's bank window at the open bank: the bank as it is now (as Baganator shows it), whatever was kept")
M.Fire("BANKFRAME_OPENED")
Drain()
items[6][6] = { hyperlink = "|cffffffff|Hitem:4306::::::::40:::::::::|h[Silk Cloth]|h|r", stackCount = 7, itemID = 4306 }
C.db.chars["Elle Woods-Forever"].view = nil -- (nothing kept of it, the bank open)
check(ns.BankViewCharacters()[1] == "Elle Woods-Forever", "this character in its list, its bank open, nothing kept")
ns.BankViewToggle()
check(f:IsShown() and ns.BankViewButtons[6].link == "item:4306::::::::40", "a slot changed with no word of it from the game: shown")
local seen = ns.BankViewSeen:GetText() or ""
check(seen:find("open", 1, true) ~= nil, "its line: " .. seen)
M.Fire("BANKFRAME_CLOSED")
Drain()
seen = ns.BankViewSeen:GetText() or ""
check(C.db.chars["Elle Woods-Forever"].view and C.db.chars["Elle Woods-Forever"].view.s[6] == "item:4306::::::::40;7",
  "closed: kept as it was read at the close")
check(seen:find("Seen", 1, true) ~= nil and ns.BankViewButtons[6].link == "item:4306::::::::40", "the window then: as kept, " .. seen)
f:Hide()

out("== the bank closing, no longer told (no slot at all): what was kept stays")
M.Fire("BANKFRAME_OPENED")
Drain()
local before = C.db.chars["Elle Woods-Forever"].bank[2589]
local keptSizes = sizes
sizes = {}
C_Container.GetContainerNumSlots = function(bag) return sizes[bag] or 0 end
M.Fire("BANKFRAME_CLOSED")
Drain()
check(C.db.chars["Elle Woods-Forever"].view.t[1] == 24 and before and C.db.chars["Elle Woods-Forever"].bank[2589] == before, "kept as it was")
sizes = keptSizes
C_Container.GetContainerNumSlots = function(bag) return sizes[bag] or 0 end
check(C.db.chars["Elle Woods-Forever"].bank[6948] == nil, "the keyring (-1, its Hearthstone) never read as the bank")
out("== a bank tab bought: read")
M.Fire("BANKFRAME_OPENED")
Drain()
MOCK.bankTabs[Enum.BankType.Character][3] = 8
sizes[8] = 12
M.Fire("BANK_TABS_CHANGED", 0)
Drain()
check(C.db.chars["Elle Woods-Forever"].view.t[3] == 12, "its new tab's 12 slots")
M.Fire("BANKFRAME_CLOSED")
Drain()

out("== an item whose data the client has not loaded yet (as Syndicator reads it): from its place")
unloaded[6] = { [7] = { 4306, 4 } }
local asked = M.itemRequests or 0
M.Fire("BANKFRAME_OPENED")
Drain()
c = C.db.chars["Elle Woods-Forever"]
check(c.view.s[7] == "item:4306;4", "its slot not empty: " .. tostring(c.view.s[7]))
check(c.bank[4306] and c.bank[4306] >= 4, "counted: Silk Cloth " .. tostring(c.bank[4306]))
check((M.itemRequests or 0) > asked, "its data asked for")
M.Fire("BANKFRAME_CLOSED")
Drain()
unloaded[6] = nil

out("== the account bank: read; locked, or no slot: what was kept stays")
sizes[15] = 8
items[15] = { [1] = { hyperlink = "|cffffffff|Hitem:14047::::::::40:::::::::|h[Runecloth]|h|r", stackCount = 12, itemID = 14047 } }
M.Fire("BANKFRAME_OPENED")
Drain()
check(C.db.account and C.db.account[14047] == 12 and C.db.accountView and C.db.accountView.t[1] == 8, "read: Runecloth 12")
M.Fire("BANKFRAME_CLOSED")
Drain()
C_Bank = C_Bank or {}
local oldLock = C_Bank.FetchBankLockedReason
C_Bank.FetchBankLockedReason = function(kind) if kind == Enum.BankType.Account then return 1 end end
items[15] = {}
M.Fire("BANKFRAME_OPENED")
Drain()
check(C.db.account[14047] == 12 and C.db.accountView.s[1] ~= nil, "locked: kept as it was")
M.Fire("BANKFRAME_CLOSED")
Drain()
C_Bank.FetchBankLockedReason = oldLock
sizes[15] = 0
M.Fire("BANKFRAME_OPENED")
Drain()
check(C.db.account[14047] == 12 and C.db.accountView.t[1] == 8, "no slot at all: kept as it was")
M.Fire("BANKFRAME_CLOSED")
Drain()

out("== /cl souris: where the bank reading stands")
local report = C.BankReport()
check(report:find("Elle Woods-Forever", 1, true) and report:find("banks seen 1", 1, true) and report:find("last read", 1, true), report)

out("")
out(fails .. " failure(s)")
