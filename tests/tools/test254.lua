-- The bank from anywhere (Modules/BankView), its search: the characters whose bank holds an item the search names lit
-- green in the character menu (the game's menu row highlight, in green, kept shown), and their accounts in the accounts'
-- menu; none with no search; the slots lit as before.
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
local POTION, LINEN = 6372, 2589
local names = { [POTION] = "Swim Speed Potion", [LINEN] = "Linen Cloth" }
C_Item = C_Item or {}
local oldName2 = C_Item.GetItemNameByID
C_Item.GetItemNameByID = function(id) return names[id] or (oldName2 and oldName2(id)) end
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


out("== no search: no row lit")
ns.BankViewToggle()
local f = ns.BankViewFrame
ClaraCraftDB.chars["Cha Moon-Forever"].view.s = { "item:6372:0:0:0;3" }
ClaraCraftDB.chars["Charlotte Moon-Forever"].view.s = { [5] = "item:2589:0:0:0;20" }
local function Lit(e)
  local lit
  local button = { AttachTexture = function()
    local t = { shown = false }
    for _, k in ipairs({ "SetAllPoints", "SetBlendMode", "SetDrawLayer", "SetAlpha" }) do t[k] = function() end end
    t.SetTexture = function(_, tex) t.tex = tex end
    t.SetVertexColor = function(_, r, g, b) t.r, t.g, t.b = r, g, b end
    t.Show = function() t.shown = true end
    lit = t
    return t
  end, AttachFontString = function() return { SetPoint = function() end, SetJustifyH = function() end,
    SetTextToFit = function() end, SetText = function() end } end }
  for _, init in ipairs(e.inits) do init(button) end
  return lit and lit.shown and lit
end
local function LitKeys(fn)
  local rows = Radios(fn)
  local t = {}
  for _, e in ipairs(rows) do if Lit(e) then t[#t + 1] = tostring(e.key) end end
  table.sort(t)
  return table.concat(t, ", ")
end
check(LitKeys(ns.BankViewMenu) == "", "characters: none lit")
check(LitKeys(ns.BankViewAccountMenu) == "", "accounts: none lit")

out("== \"swim speed\" searched: Cha Moon lit, and her account (ICKSTU)")
M.Type(ns.BankViewSearch, "swim speed")
check(LitKeys(ns.BankViewMenu) == "Cha Moon-Forever", "characters: Cha Moon alone: " .. LitKeys(ns.BankViewMenu))
check(LitKeys(ns.BankViewAccountMenu) == me, "accounts: ICKSTU alone: " .. LitKeys(ns.BankViewAccountMenu))
local rows = Radios(ns.BankViewMenu)
local cha
for _, e in ipairs(rows) do if e.key == "Cha Moon-Forever" then cha = e end end
local t = Lit(cha)
check(t and t.tex == "Interface\\QuestFrame\\UI-QuestTitleHighlight", "the game's row highlight texture: " .. tostring(t and t.tex))
check(t and t.g > 0.9 and t.r < 0.3 and t.b < 0.3, "in green")

out("== an accent or case aside, part of a word: \"LÏNEN\" lights Charlotte Moon and WANJ")
M.Type(ns.BankViewSearch, "LÏNEN")
check(LitKeys(ns.BankViewMenu) == "Charlotte Moon-Forever", "characters: Charlotte Moon: " .. LitKeys(ns.BankViewMenu))
check(LitKeys(ns.BankViewAccountMenu) == "acc-wanj", "accounts: WANJ: " .. LitKeys(ns.BankViewAccountMenu))

out("== a word no bank holds: none lit; the search cleared: none lit")
M.Type(ns.BankViewSearch, "thorium")
check(LitKeys(ns.BankViewMenu) == "" and LitKeys(ns.BankViewAccountMenu) == "", "none lit")
M.Type(ns.BankViewSearch, "")
check(LitKeys(ns.BankViewMenu) == "" and LitKeys(ns.BankViewAccountMenu) == "", "cleared: none lit")

out("== a character menu row with its level: the level still shown, the row lit too")
M.Type(ns.BankViewSearch, "potion")
rows = Radios(ns.BankViewMenu)
for _, e in ipairs(rows) do if e.key == "Cha Moon-Forever" then cha = e end end
local text
local button = { AttachTexture = function() local t = {} setmetatable(t, { __index = function() return function() end end }) return t end,
  AttachFontString = function() return { SetPoint = function() end, SetJustifyH = function() end,
    SetTextToFit = function(_, s) text = s end, SetText = function(_, s) text = s end } end }
for _, init in ipairs(cha.inits) do init(button) end
check(text and text:find("Lvl 10", 1, true), "her level: " .. tostring(text))
f:Hide()

out("")
out(fails .. " failure(s)")
