-- The bank's character list by world (Modules/BankView): a right click on the chest (top left) ticks the worlds
-- (rulesets: PvE, PvP, RP-PvP, RP, Hardcore) whose characters the list shows; all ticked: every character; only PvE:
-- only the PvE characters (one whose world is not known: left out), the character played always kept; the character
-- shown not of a world ticked: the first one listed; All worlds ticks them all again; kept.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
GetBuildInfo = function() return "1.60.1", "71427", "Dec 14 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false,
  leatrix = false, nodesight = false, wst = false, dynamiccam = false, dialogkey = false, xtolevel = false, minimapdrawer = false,
  classicui = false, tullarange = false, tooltipanchor = false, luna = false } }
local now = 1800000000
time = function() return now end
GetNormalizedRealmName = function() return "Forever" end
local oldName = UnitName
function UnitName(u) if u == "player" then return "Clara" end return oldName(u) end
function UnitNameUnmodified(u) if u == "player" then return "Clara", "Moon" end end
local oldLevel = UnitLevel
function UnitLevel(u) if u == "player" then return 19 end return oldLevel and oldLevel(u) end
-- Clara Moon (played, her bank never seen); the banks seen: Cha Moon 10, Charlotte Fox 21, Charlotte Moon 60 (the
-- account WANJ), Elle Woods (no level known)
local function Seen(at, class) return { bags = {}, bank = {}, mail = {}, at = 1, class = class, view = { at = at, t = { 48 }, b = {}, s = {} } } end
ClaraCraftDB = { chars = {
  ["Cha Moon-Forever"] = Seen(now - 600, "HUNTER"),
  ["Charlotte Fox-Forever"] = Seen(now - 60, "HUNTER"),
  ["Charlotte Moon-Forever"] = Seen(now - 86400, "PRIEST"),
  ["Elle Woods-Forever"] = Seen(now - 3600, "HUNTER"),
} }
StoreMicroButton = CreateFrame("Button", "StoreMicroButton", UIParent)
S.class = "MAGE"; S.locale = "enUS"
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD", true, false)
M.Settle()
if not ns.BankViewToggle then out("(no bank view in this version)"); out(""); out("0 failure(s)"); return end
local G = ns.Money
check(G ~= nil and G.db ~= nil, "the gold tracker runs")
-- The gold tracker's records: this account (ICKSTU) and WANJ's
local me = G.db.me
G.db.accounts[me] = { n = "ICKSTU", at = 1 }
G.db.accounts["acc-wanj"] = { n = "WANJ", at = 1 }
local function Rec(n, s, l, a, c) G.db.chars[n .. " " .. s .. "-Forever"] = { n = n, s = s, r = "Forever", l = l, a = a, c = c, m = 0, at = now } end
Rec("Cha", "Moon", 10, me, "HUNTER"); Rec("Charlotte", "Fox", 21, me, "HUNTER"); Rec("Charlotte", "Moon", 60, "acc-wanj", "PRIEST")

local function Names(list) local t = {} for i, k in ipairs(list) do t[i] = ns.BankViewNameOf(k) end return table.concat(t, ", ") end
local GameRules = Enum and Enum.GameRule
-- the worlds: Cha Moon PvP, Charlotte Fox PvE, Charlotte Moon PvE, Elle Woods not known; Clara Moon (played): PvE
G.db.chars["Cha Moon-Forever"].ru = "PvP"
G.db.chars["Charlotte Fox-Forever"].ru = "PvE"
G.db.chars["Charlotte Moon-Forever"].ru = "PvE"
ns.Id.Ruleset = function() return "PvE" end
ns:BankViewToggle()
local f = _G.ClaraBankFrame
check(f and f:IsShown(), "(the bank window shown)")
local chest = f.worldButton
check(chest ~= nil, "a button over the chest, top left")
check(Names(ns.BankViewCharacters()) ~= "" and #ns.BankViewCharacters() == 5, "all ticked at first: every character (" .. Names(ns.BankViewCharacters()) .. ")")
local function Items()
  local t = {}
  for _, it in ipairs(M.menu and M.menu.items or {}) do t[#t + 1] = (it.text or ("<" .. it.kind .. ">")) .. (it.kind == "checkbox" and (it.isSelected(it.data) and "[x]" or "[ ]") or "") end
  return table.concat(t, " | ")
end
chest:Click("RightButton")
check(Items() == "Worlds | PvE[x] | PvP[x] | RP-PvP[x] | RP[x] | Hardcore[x] | <divider> | All worlds", "a right click: the worlds, all ticked (" .. Items() .. ")")
out("== only PvE ticked: the PvE characters, the character played kept")
for _, w in ipairs({ "PvP", "RP-PvP", "RP", "Hardcore" }) do
  chest:Click("RightButton"); M.MenuPick(w)
end
local names = Names(ns.BankViewCharacters())
check(not names:find("Cha Moon", 1, true) and not names:find("Elle Woods", 1, true) and names:find("Charlotte Fox", 1, true)
  and names:find("Charlotte Moon", 1, true) and names:find("Clara Moon", 1, true), "Charlotte Fox, Charlotte Moon and Clara Moon only (" .. names .. ")")
check(ns.sv.bankViewHide and ns.sv.bankViewHide.PvP and not ns.sv.bankViewHide.PvE, "kept in the settings")
out("== PvP ticked too: Cha Moon back")
chest:Click("RightButton"); M.MenuPick("PvP")
check(Names(ns.BankViewCharacters()):find("Cha Moon", 1, true) ~= nil, "Cha Moon listed again")
out("== the character shown not of a world ticked: the first one listed")
chest:Click("RightButton"); M.MenuPick("PvE")
local who
for _, k in ipairs(ns.BankViewCharacters()) do who = who or k end
check(not Names(ns.BankViewCharacters()):find("Charlotte", 1, true), "PvE unticked: no PvE character but the one played")
out("== All worlds: every one ticked again")
chest:Click("RightButton"); M.MenuPick("All worlds")
check(ns.sv.bankViewHide == nil and #ns.BankViewCharacters() == 5, "every character again")
out("== its tooltip says what is ticked")
chest:Click("RightButton"); M.MenuPick("Hardcore")
chest._scripts.OnEnter(chest)
check(GameTooltip._lines[1]:find("PvE, PvP, RP-PvP, RP", 1, true) ~= nil, tostring(GameTooltip._lines[1]))
out("")
out(fails .. " failure(s)")
