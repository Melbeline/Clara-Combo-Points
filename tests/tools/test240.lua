-- The bank from anywhere (Modules/BankView): its character list with each one's level, the character played always in
-- it (its bank never seen, another one shown); sorted by level (the highest first by default), the lowest first, by role
-- (the mail's), by name, by the last visit, by account, the character played at the top; the accounts' menu (the gold
-- tracker's accounts) on the owner's accounts only by default, a box for it; an account picked: its characters alone;
-- the gear by the close button, its menu hanging from it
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
local function Title(f) return f.TitleContainer and f.TitleContainer.TitleText:GetText() end
local function Radios(fn)
  local list, picks = {}, {}
  local root = { SetScrollMode = function() end,
    CreateRadio = function(_, label, isOn, pick, key)
      local e = { label = label, key = key, inits = {} }
      function e:AddInitializer(f) table.insert(self.inits, f) end
      list[#list + 1] = e; picks[key] = pick; e.on = isOn
      return e
    end,
    CreateTitle = function(_, text) list.title = text end, CreateDivider = function() list.divider = true end,
    CreateCheckbox = function(_, label, isOn, toggle, key) list.check = { label = label, isOn = isOn, toggle = toggle } end }
  fn(root)
  return list, picks
end

out("== the list: the character played and the banks seen, the highest level first")
ns.BankViewToggle()
local f = ns.BankViewFrame
local chars = ns.BankViewCharacters()
check(Names(chars) == "Charlotte Moon, Charlotte Fox, Clara Moon, Cha Moon, Elle Woods",
  "by level, a level not known last: " .. Names(chars))
check(Title(f) == ns.L.BV_TITLE:format("Clara Moon"), "opened on the character played's (her bank never seen)")

out("== each row's level at its right")
local rows, picks = Radios(ns.BankViewMenu)
local byKey = {}
for _, e in ipairs(rows) do byKey[e.key] = e end
local function LevelOfRow(key)
  local e = byKey[key]
  if not e or not e.inits[1] then return nil end
  local text
  local button = { AttachFontString = function() return { SetPoint = function() end, SetJustifyH = function() end,
    SetTextToFit = function(_, t) text = t end, SetText = function(_, t) text = t end } end }
  e.inits[1](button)
  return text
end
check((LevelOfRow("Charlotte Moon-Forever") or ""):find("Lvl 60", 1, true) and (LevelOfRow("Charlotte Moon-Forever") or ""):find("ffebebeb", 1, true),
  "Charlotte Moon: Lvl 60, in white (the highest level)")
check((LevelOfRow("Clara Moon-Forever") or ""):find("ffffd100", 1, true) and (LevelOfRow("Clara Moon-Forever") or ""):find("Lvl 19", 1, true),
  "Clara Moon (shown): Lvl 19 in gold")
check((LevelOfRow("Cha Moon-Forever") or ""):find("ff9cc46a", 1, true) ~= nil, "Cha Moon: in green")
check(LevelOfRow("Elle Woods-Forever") == nil, "Elle Woods: no level known, none shown")

out("== another character picked: the character played still in the list (her bank never seen)")
picks["Cha Moon-Forever"]()
check(Title(f) == ns.L.BV_TITLE:format("Cha Moon"), "Cha Moon's bank shown")
rows = Radios(ns.BankViewMenu)
local has = false
for _, e in ipairs(rows) do has = has or e.key == "Clara Moon-Forever" end
check(has, "Clara Moon still in the menu")
check(#rows == 5, "five rows: " .. #rows)

out("== the gear: its menu sorts the list")
local gearRows, gearPicks = Radios(ns.BankViewGearMenu)
check(gearRows.title == ns.L.BV_SORT_TITLE and gearRows.check ~= nil, "its title, its sorts, the character played at the top")
check(ns.BankViewGear ~= nil and ns.BankViewGear._menuAnchor ~= nil, "the gear by the close button, its menu hanging from it")
gearPicks.levelup()
check(Names(ns.BankViewCharacters()) == "Cha Moon, Clara Moon, Charlotte Fox, Charlotte Moon, Elle Woods", "the lowest first: " .. Names(ns.BankViewCharacters()))
gearPicks.name()
check(Names(ns.BankViewCharacters()) == "Cha Moon, Charlotte Fox, Charlotte Moon, Clara Moon, Elle Woods", "by name: " .. Names(ns.BankViewCharacters()))
gearPicks.seen()
check(Names(ns.BankViewCharacters()) == "Charlotte Fox, Cha Moon, Elle Woods, Charlotte Moon, Clara Moon", "the last visit first: " .. Names(ns.BankViewCharacters()))
check(gearPicks.account ~= nil, "by account: offered (the accounts' menu shown)")
gearPicks.account()
check(Names(ns.BankViewCharacters()) == "Charlotte Fox, Clara Moon, Cha Moon, Charlotte Moon, Elle Woods", "by account (ICKSTU, WANJ), then level: " .. Names(ns.BankViewCharacters()))
gearRows.check.toggle()
check(ns.BankViewCharacters()[1] == "Clara Moon-Forever", "the character played at the top")
gearRows.check.toggle()
gearPicks.leveldown()
check(ns.sv.bankViewSort == nil, "the default kept as nothing")
check(Names(ns.BankViewCharacters()) == "Charlotte Moon, Charlotte Fox, Clara Moon, Cha Moon, Elle Woods", "back to the highest first")
out("== by role, as in the mail's list (when it runs)")
if ns.Mail then
  ns.Mail.SetCategory("Elle Woods", "bankalt", true)
  ns.Mail.SetCategory("Cha Moon", "mainalt", true)
  ns.Mail.SetCategory("Charlotte Fox", "friend", true) -- (not a role: a friend's)
  gearPicks.role()
  -- (the character played: Main/alt already, the mail's list taking the account's characters from level 3)
  check(Names(ns.BankViewCharacters()) == "Clara Moon, Cha Moon, Elle Woods, Charlotte Moon, Charlotte Fox",
    "Main/alt (by level), then Bank alt, then the others by level, a friend's mark no role: " .. Names(ns.BankViewCharacters()))
  gearPicks.leveldown()
else
  check(gearPicks.role == nil, "the mail off: no role sort")
end

out("== the accounts' menu: shown on the owner's account")
check(ns:BankViewAccounts(), "on by default here (ICKSTU)")
local ad = ns.BankViewAccountDropdown
check(ad ~= nil and ad:IsShown(), "shown beside the character menu")
local acc, accPicks = Radios(ns.BankViewAccountMenu)
check(#acc == 3 and acc[1].key == "all" and acc[2].label == "ICKSTU" and acc[3].label == "WANJ",
  "All, ICKSTU, WANJ: " .. (acc[1] and acc[1].label or "?") .. ", " .. (acc[2] and acc[2].label or "?") .. ", " .. (acc[3] and acc[3].label or "?"))
accPicks["acc-wanj"]()
check(Names(ns.BankViewCharacters()) == "Charlotte Moon", "WANJ picked: its character alone: " .. Names(ns.BankViewCharacters()))
check(Title(f) == ns.L.BV_TITLE:format("Charlotte Moon"), "the character shown not of it: its first one shown")
rows = Radios(ns.BankViewMenu)
check(#rows == 1, "the character menu: WANJ's alone (" .. #rows .. ")")
accPicks[me]()
check(Names(ns.BankViewCharacters()) == "Charlotte Fox, Clara Moon, Cha Moon", "ICKSTU picked: " .. Names(ns.BankViewCharacters()))
accPicks.all()
check(#ns.BankViewCharacters() == 5, "All: every one")
accPicks["acc-wanj"]()
f:Hide(); ns.BankViewToggle()
check(#ns.BankViewCharacters() == 5 and Title(f) == ns.L.BV_TITLE:format("Clara Moon"), "opened again: All, on the character played")

out("== another player's account: the accounts' menu hidden by default; the box shows it")
G.db.accounts[me] = { n = "MAYAMAS", at = 1 }
f:Hide(); ns.BankViewToggle()
check(not ns:BankViewAccounts() and not ad:IsShown(), "not the owner's: hidden")
local _, gp = Radios(ns.BankViewGearMenu)
check(gp.account == nil, "no sort by account then")
ns:SetBankViewAccounts(true)
check(ad:IsShown(), "the box ticked: shown")
ns:SetBankViewAccounts(false)
G.db.accounts[me] = { n = "ICKSTU", at = 1 }
check(not ad:IsShown(), "unticked on the owner's account: hidden")
ns.sv.bankViewAccounts = nil
f:Hide()

out("")
out(fails .. " failure(s)")
