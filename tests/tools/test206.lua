-- Clara's bank window on WoW Forever's own bank (its client's bag numbers: the keyring -1, the reagent bag 5, the
-- character bank's tabs 6 to 14, the account bank's 15 to 23): the bank read where the game's own bank window takes it
-- (C_Bank.FetchPurchasedBankTabData: the tabs bought, each its container), shown live at the open bank, kept at the
-- close. The game answering first that this character's bank cannot be viewed while its own bank window shows it:
-- read all the same. Nothing read at an open bank: the window says why, never "never seen". Its character menu always
-- holds the character shown (a menu without it blanked the name).
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "71139", "Nov 30 2026", 16001 end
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
-- WoW Forever's bag numbers (BagIndexConstantsDocumentation)
Enum.BagIndex = { Accountbanktab = -3, Characterbanktab = -2, Keyring = -1, Backpack = 0, Bag_1 = 1, Bag_2 = 2, Bag_3 = 3,
  Bag_4 = 4, ReagentBag = 5 }
for i = 1, 9 do Enum.BagIndex["CharacterBankTab_" .. i] = 5 + i; Enum.BagIndex["AccountBankTab_" .. i] = 14 + i end
Enum.BankType = { Character = 0, Guild = 1, Account = 2 }
Enum.PlayerInteractionType = Enum.PlayerInteractionType or {}
Enum.PlayerInteractionType.Banker = 8
-- the bank: two tabs bought (its own 28 slots, a bag of 16)
local tabsBought = { { ID = 6, name = "", icon = 1 }, { ID = 7, name = "", icon = 2 } }
C_Bank = {}
C_Bank.FetchPurchasedBankTabData = function(kind) if kind == Enum.BankType.Character then return tabsBought end return {} end
local canView = true
C_Bank.CanViewBank = function(kind) if kind == Enum.BankType.Character then return canView end return false end
C_Bank.FetchBankLockedReason = function(kind) if kind == Enum.BankType.Account then return 1 end end
C_Bank.ShouldUsePlayerBagsInBank = function() return true end
C_Container = C_Container or {}
local items = { [6] = { [1] = { hyperlink = "|cffffffff|Hitem:2589::::::::44:::::::::|h[Linen Cloth]|h|r", stackCount = 8, itemID = 2589 } },
  [7] = { [2] = { hyperlink = "|cffffffff|Hitem:2592::::::::44:::::::::|h[Wool Cloth]|h|r", stackCount = 16, itemID = 2592 } },
  [-1] = { [1] = { hyperlink = "|cffffffff|Hitem:6948::::::::44:::::::::|h[Hearthstone]|h|r", stackCount = 1, itemID = 6948 } } }
local sizes = { [0] = 16, [-1] = 32, [6] = 28, [7] = 16 }
C_Container.GetContainerNumSlots = function(bag) return sizes[bag] or 0 end
C_Container.GetContainerItemInfo = function(bag, slot) return items[bag] and items[bag][slot] end
StoreMicroButton = CreateFrame("Button", "StoreMicroButton", UIParent)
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
check(C.me == "Elle Woods-Forever", "this character: " .. tostring(C.me))

out("== the bank opened (a banker): its tabs as the game takes them")
BankFrame = CreateFrame("Frame", "BankFrame", UIParent)
function BankFrame:GetActiveBankType() return Enum.BankType.Character end
BankFrame:Show()
M.Fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 8)
Drain()
local c = C.db.chars["Elle Woods-Forever"]
check(c and c.view and c.view.t[1] == 28 and c.view.t[2] == 16, "its two tabs read: " .. tostring(c and c.view and table.concat(c.view.t, "+")))
check(c and c.view and c.view.s[1] == "item:2589::::::::44;8" and c.view.s[30] == "item:2592::::::::44;16", "slot by slot")
check(c and c.bank[6948] == nil, "the keyring (-1 here) not taken for the bank")
ns.BankViewToggle()
local f = ns.BankViewFrame
check(f:IsShown() and ns.BankViewButtons[1].link == "item:2589::::::::44", "shown live: slot 1 Linen Cloth")
check((ns.BankViewSeen:GetText() or ""):find("open", 1, true) ~= nil, "its line: " .. tostring(ns.BankViewSeen:GetText()))
f:Hide()

out("== the game answering first 'not viewable' while its own bank window shows this character's bank: read")
canView = false
items[6][3] = { hyperlink = "|cffffffff|Hitem:4306::::::::44:::::::::|h[Silk Cloth]|h|r", stackCount = 2, itemID = 4306 }
M.Fire("PLAYERBANKSLOTS_CHANGED", 3)
Drain()
check(C.db.chars["Elle Woods-Forever"].view.s[3] == "item:4306::::::::44;2", "read")
canView = true
M.Fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", 8)
BankFrame:Hide()
Drain()

out("== nothing read at an open bank: the window says why; its menu keeps the name")
C.db.chars["Elle Woods-Forever"].view = nil
sizes[6], sizes[7] = 0, 0
BankFrame:Show()
M.Fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 8)
Drain()
ns.BankViewToggle()
local line = ns.BankViewSeen:GetText() or ""
check(line:find("6:0 7:0", 1, true) ~= nil and not line:find("never seen", 1, true), "why: " .. line)
local menu = {}
local root = { CreateRadio = function(_, label) menu[#menu + 1] = label end, SetScrollMode = function() end }
ns.BankViewMenu(root)
check(#menu == 1 and menu[1]:find("Elle Woods", 1, true) ~= nil, "its menu: the character shown in it (" .. #menu .. ")")
f:Hide()

out("")
out(fails .. " failure(s)")
