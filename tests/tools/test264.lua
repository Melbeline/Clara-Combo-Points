-- The bank window's Bags tab (Modules/BankView, its data in Modules/Crafting): each character's bags kept slot by slot
-- (its backpack, its four bags with their icon and item, an empty bag slot, its keyring while it holds anything), read
-- again as they change; kept by the cleaning and sent by the sync's character record; the Bags tab under the bank's
-- page tabs (the game's backpack icon): the character played's bags as they are now, another's as last seen, one never
-- seen drawn empty and said; its bag slots (backpack, bags, keyring; an empty one with no lock), each lighting its own
-- slots; picking a character keeps the tab; the list and the search count the bags too.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
GetBuildInfo = function() return "1.60.1", "71427", "Dec 14 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false,
  leatrix = false, nodesight = false, wst = false, dynamiccam = false, dialogkey = false, xtolevel = false, minimapdrawer = false,
  classicui = false, tullarange = false, tooltipanchor = false } }
local now = 1800000000
time = function() return now end
GetNormalizedRealmName = function() return "Forever" end
local oldName = UnitName
function UnitName(u) if u == "player" then return "Elle" end return oldName(u) end
function UnitNameUnmodified(u) if u == "player" then return "Elle", "Woods" end end
-- Lia's bags kept (another account's character, come by the sync); Zoe's bank seen, her bags never
ClaraCraftDB = { chars = {
  ["Lia Moon-Forever"] = { bags = { [2592] = 3 }, bank = {}, mail = {}, at = now - 3 * 86400, class = "PRIEST",
    bv = { at = now - 3 * 86400, t = { 16, 6, 0, 0, 0 }, m = 5, b = { [2] = 133639 }, k = { [2] = "item:4496" },
      s = { [17] = "item:2592;3" }, f = "Lia Moon" } },
  ["Zoe Starfall-Forever"] = { bags = {}, bank = {}, mail = {}, at = 1, class = "MAGE",
    view = { at = now - 60, t = { 28 }, b = {}, s = {}, f = "Zoe Starfall" } },
} }
local names = { [2589] = "Linen Cloth", [2592] = "Wool Cloth", [4306] = "Silk Cloth", [5396] = "Key to Searing Gorge" }
C_Item = C_Item or {}
C_Item.GetItemNameByID = function(id) return names[id] end
C_Item.GetItemIconByID = function(id) return 1000 + id end
C_Item.GetItemQualityByID = function() return 1 end
function SetItemButtonTexture(b, t) b._tex = t end
function SetItemButtonCount(b, n) b._count = n end
function SetItemButtonQuality() end
-- Elle's bags: a backpack of 20 (the authenticator's 4 more), a bag of 10 in her first bag slot, three bag slots empty,
-- a key on her keyring (32 slots)
local function Link(id) return "|cffffffff|Hitem:" .. id .. "::::::::40:::::::::|h[x]|h|r" end
local items = { [0] = { [1] = { hyperlink = Link(2589), stackCount = 20 }, [20] = { hyperlink = Link(4306), stackCount = 2 } },
  [1] = { [3] = { hyperlink = Link(2592), stackCount = 5 } }, [-1] = { [1] = { hyperlink = Link(5396), stackCount = 1 } } }
local sizes = { [0] = 20, [1] = 10, [-1] = 32 }
C_Container = C_Container or {}
C_Container.GetContainerNumSlots = function(bag) return sizes[bag] or 0 end
C_Container.GetContainerItemInfo = function(bag, slot) return items[bag] and items[bag][slot] end
C_Container.ContainerIDToInventoryID = function(bag) if bag >= 1 and bag <= 4 then return 19 + bag end end
S.inventory = { [20] = 4245 }
function GetInventoryItemTexture(unit, slot) return unit == "player" and slot == 20 and 133652 or nil end
StoreMicroButton = CreateFrame("Button", "StoreMicroButton", UIParent)
S.class = "HUNTER"; S.locale = "enUS"
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD", true, false)
M.Settle()
if not (ns.BankViewToggle and ns.Craft and ns.Craft.BagsView) then out("(no bank view in this version)"); out(""); out("0 failure(s)"); return end
local L = ns.L

out("== Elle's bags kept slot by slot at the login")
local me = ClaraCraftDB.chars["Elle Woods-Forever"]
local bv = me and me.bv
check(bv ~= nil, "her bags kept")
bv = bv or { t = {}, s = {}, b = {}, k = {} }
check(bv.t[1] == 20 and bv.t[2] == 10 and bv.t[3] == 0 and bv.t[5] == 0 and bv.t[6] == 32,
  "backpack 20, bag 10, empty bag slots, keyring 32: " .. table.concat(bv.t, " "))
check(bv.y == 6 and bv.m == 6, "the keyring its 6th tab, 6 in all: " .. tostring(bv.y) .. " " .. tostring(bv.m))
check(bv.s[1] == "item:2589::::::::40;20" and bv.s[20] == "item:4306::::::::40;2", "the backpack's items: " .. tostring(bv.s[1]))
check(bv.s[23] == "item:2592::::::::40;5", "the bag's third slot (after the backpack's 20): " .. tostring(bv.s[23]))
check(bv.s[31] == "item:5396::::::::40;1", "the key, on the keyring after the bags (20 + 10): " .. tostring(bv.s[31]))
check(bv.b[2] == 133652 and bv.k[2] == "item:4245", "the bag's icon and item: " .. tostring(bv.b[2]) .. " " .. tostring(bv.k[2]))
check(bv.f == "Elle Woods" and bv.at == now, "her whole name, when")
out("== kept by the cleaning, sent by the sync's record")
local clean = ns.Craft.Clean({ chars = { ["Elle Woods-Forever"] = me } }).chars["Elle Woods-Forever"]
check(clean and clean.bv and clean.bv.y == 6 and clean.bv.s[31] == bv.s[31] and clean.bv.k[2] == "item:4245", "the cleaning keeps it whole")
check(ns.Craft.CleanView({ at = 1, t = { 2 }, b = {}, s = {}, y = 40 }).y == nil, "a bad keyring tab dropped")
local syncText = io.open(ADDON_DIR .. "/Modules/Sync/Sync.lua") and io.open(ADDON_DIR .. "/Modules/Sync/Sync.lua"):read("*a") or ""
check(syncText == "" or syncText:find("view = c.view, bv = c.bv", 1, true) ~= nil, "the sync's character record carries the bags")
out("== an item moved: read again, sent on")
items[1][4], items[1][3] = items[1][3], nil
now = now + 30
ns.Craft.ScanBags()
check(me.bv.s[24] == "item:2592::::::::40;5" and me.bv.s[23] == nil and me.at == now, "the new slot kept, its entry newer")

out("== the window: its Bags tab under the bank's")
ns.BankViewToggle()
local f = ns.BankViewFrame
local bagsTab
for _, tab in ipairs(ns.BankViewTabs) do if tab:IsShown() and tab.bank == "bags" then bagsTab = tab end end
check(bagsTab ~= nil, "a Bags tab")
check(bagsTab and bagsTab.Icon:GetTexture() == "Interface/Icons/INV_Misc_Bag_08", "the classic backpack icon (the player's pick)")
check(ns.BankViewTabs[1].bank == "char" and bagsTab ~= ns.BankViewTabs[1], "after the bank's page")
bagsTab:GetScript("OnMouseUp")(bagsTab)
local title = f.GetTitleText and f:GetTitleText():GetText()
check(title == "Elle Woods's Bags", "its title: " .. tostring(title))
local b = ns.BankViewButtons
local shown = 0
for i = 1, 88 do if b[i]:IsShown() then shown = shown + 1 end end
check(shown == 62, "her 62 slots (20 + 10 + 32): " .. shown)
check(b[1]._tex == 3589 and b[1]._count == 20 and b[24]._tex == 3592, "her items, as they are now")
check(ns.BankViewSeen:GetText() == L.BV_BAGS_LIVE, "said as they are now: " .. tostring(ns.BankViewSeen:GetText()))
local bags = ns.BankViewBags
check(bags[1]:IsShown() and bags[1].kind == "backpack" and bags[1]._tex == "Interface/Icons/ui-hud-actionbar-bag", "the backpack's slot")
check(bags[2].kind == "bag" and bags[2]._tex == 133652 and bags[2].bag == "item:4245", "the bag's slot, its icon and item")
check(bags[3]:IsShown() and bags[3]._tex == nil and not bags[3].DisabledOverlay:IsShown(), "an empty bag slot: empty, no lock")
check(bags[6]:IsShown() and bags[6].kind == "keyring" and not bags[7]:IsShown(), "the keyring last, nothing after it")
bags[2]:GetScript("OnEnter")(bags[2])
local lit, other = 0, false
for i = 1, 88 do
  if b[i].BagIndicator:IsShown() then
    lit = lit + 1
    if i <= 20 or i > 30 then other = true end
  end
end
check(lit == 10 and not other, "the bag hovered: its 10 slots lit blue, none other: " .. lit)
bags[2]:GetScript("OnLeave")(bags[2])
bags[3]:GetScript("OnEnter")(bags[3])
check(GameTooltip:IsShown(), "an empty bag slot's tooltip")
bags[3]:GetScript("OnLeave")(bags[3])

out("== many bags (140 slots): all on one page, the window wider, no page tab more")
sizes[2], sizes[3], sizes[4] = 22, 22, 22; sizes[1] = 22
ns.Craft.ScanBags()
bagsTab:GetScript("OnMouseUp")(bagsTab)
local many = 0
for i = 1, #b do if b[i]:IsShown() then many = many + 1 end end
check(many == 140, "all 140 slots shown: " .. many)
check(f:GetWidth() == 480 + 5 * 50, "13 columns, the window wider: " .. tostring(f:GetWidth()))
check(f:GetHeight() == 460 + 5 * 47, "11 rows high, as a page of the bank: " .. tostring(f:GetHeight()))
local nBags = 0
for _, tab in ipairs(ns.BankViewTabs) do if tab:IsShown() and tab.bank == "bags" then nBags = nBags + 1 end end
check(nBags == 1 and not (ns.BankViewSeen:GetText() or ""):find("/", 1, true), "one Bags tab, no page: " .. tostring(ns.BankViewSeen:GetText()))
check(b[140]:IsShown() and b[140].tab == 6, "the keyring's last slot on it")
sizes[2], sizes[3], sizes[4] = 0, 0, 0; sizes[1] = 10
ns.Craft.ScanBags()
bagsTab:GetScript("OnMouseUp")(bagsTab)
check(math.abs(f:GetWidth() - 480) < 0.01, "back to its own width: " .. tostring(f:GetWidth()))
out("== another character picked: the tab kept, her bags as last seen")
local menu = { rows = {} }
function menu:CreateRadio(label, isOn, pick, key) local r = { label = label, pick = pick, key = key }; self.rows[#self.rows + 1] = r; return r end
ns.BankViewMenu(menu)
local keys = {}
for _, r in ipairs(menu.rows) do keys[r.key] = r end
check(keys["Lia Moon-Forever"] ~= nil, "Lia listed (her bags seen, her bank never)")
keys["Lia Moon-Forever"].pick()
shown = 0
for i = 1, 88 do if b[i]:IsShown() then shown = shown + 1 end end
check(shown == 22 and b[17]._tex == 3592 and b[17]._count == 3, "her bags: 22 slots, her Wool Cloth: " .. shown)
check(ns.BankViewSeen:GetText() == L.BV_SEEN:format(L.BV_DAYS:format(3)), "seen 3 days ago: " .. tostring(ns.BankViewSeen:GetText()))
check(bags[1]:IsShown() and bags[5]:IsShown() and not bags[6]:IsShown(), "her backpack and four bag slots, no keyring")
out("== a character whose bags were never seen")
keys["Zoe Starfall-Forever"].pick()
shown = 0
for i = 1, 88 do if b[i]:IsShown() then shown = shown + 1 end end
check(shown == 16 and ns.BankViewSeen:GetText() == L.BV_BAGS_NEVER, "an empty backpack of 16, said never seen: " .. shown)
out("== the search counts the bags")
check(ns.BankViewHolds("Lia Moon-Forever", "wool cloth"), "Lia holds Wool Cloth in her bags")
check(not ns.BankViewHolds("Zoe Starfall-Forever", "wool cloth"), "Zoe does not")
out("== back to the bank's tab")
local bankTab = ns.BankViewTabs[1]
bankTab:GetScript("OnMouseUp")(bankTab)
check(ns.BankViewSeen:GetText() ~= L.BV_BAGS_NEVER and bags[1].kind == nil, "the bank shown again, its bag slots the bank's")
for _, e in ipairs(M.luaErrors or {}) do out("  error: " .. tostring(e):sub(1, 200)) end
check(#(M.luaErrors or {}) == 0, "no error")
out("")
out(fails .. " failure(s)")
