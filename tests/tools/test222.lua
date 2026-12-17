-- The bank from anywhere drawn as WoW Forever's own bank (Modules/BankView, Camelot/BankFrame.xml and .lua): 480 wide,
-- 47 higher for each row past the sixth; the bank's own slots then each bag's, in the order of its bag slots; an empty
-- slot's frame or a full one's; quest marks; 8 bag slots under the slots (a lock on each one not bought, as many as
-- the bank has), hovered: the bag's tooltip and its slots lit blue; a bank never seen: an empty bank, every bag slot
-- locked, one page; the character played by default, the last one picked with the box on. The data: the bank read
-- with its bags, its bag slots at most, its quest marks; kept by the cleaning, bad values dropped; sent at once when
-- the bank closes.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false,
  leatrix = false, nodesight = false, wst = false, dynamiccam = false, dialogkey = false, xtolevel = false, minimapdrawer = false,
  classicui = false, tullarange = false, tooltipanchor = false } }
local now = 1800000000
time = function() return now end
GetNormalizedRealmName = function() return "Forever" end
local oldName = UnitName
function UnitName(u) if u == "player" then return "Elle" end return oldName(u) end
function UnitNameUnmodified(u) if u == "player" then return "Elle", "Woods" end end
-- Elle's bank as the user's screenshot: 48 slots of its own, an Old Toolbox (12), a Heavy Ammo Pouch (14): 74 slots;
-- a quest item in slot 5 (its quest taken), another in slot 6 (one that starts a quest)
local s = {}
s[1] = "item:2589;20"; s[5] = "item:5060;1;q"; s[6] = "item:9326;1;!"; s[49] = "item:2592;5"; s[61] = "item:4306;12"
ClaraCraftDB = { chars = {
  ["Elle Woods-Forever"] = { bags = {}, bank = { [2589] = 20 }, mail = {}, at = now - 7200, class = "HUNTER",
    view = { at = now - 7200, t = { 48, 12, 14 }, b = { [2] = 133639, [3] = 133581 }, k = { [2] = "item:20400", [3] = "item:8218" }, m = 9, s = s } },
  ["Zoe Starfall-Forever"] = { bags = {}, bank = {}, mail = {}, at = 1, class = "MAGE",
    view = { at = now - 60, t = { 48 }, b = {}, s = {}, f = "Zoe Starfall" } },
  ["Lia Moon-Forever"] = { bags = {}, bank = {}, mail = {}, at = 1, class = "PRIEST" },
} }
local names = { [2589] = "Linen Cloth", [2592] = "Wool Cloth", [4306] = "Silk Cloth", [5060] = "Thieves' Tools", [9326] = "Grime-Encrusted Ring" }
C_Item = C_Item or {}
C_Item.GetItemNameByID = function(id) return names[id] end
C_Item.GetItemIconByID = function(id) return 1000 + id end
C_Item.GetItemQualityByID = function() return 1 end
function SetItemButtonTexture(b, t) b._tex = t end
function SetItemButtonCount(b, n) b._count = n end
function SetItemButtonQuality() end
StoreMicroButton = CreateFrame("Button", "StoreMicroButton", UIParent)
S.class = "HUNTER"; S.locale = "enUS"
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
M.Settle() -- (the sync started after the login)
if not ns.BankViewToggle then out("(no bank view in this version)"); out(""); out("0 failure(s)"); return end

local function Atlas(t) return t and rawget(t, "_atlas") end
local function Near(a, b) return type(a) == "number" and math.abs(a - b) < 0.01 end
local function Title(f) return f.TitleContainer and f.TitleContainer.TitleText:GetText() end
local function Shown(b) local n = 0; for i = 1, 88 do if b[i]:IsShown() then n = n + 1 end end; return n end

out("== the window: the game's bank, 480 wide, 47 higher for each row past the sixth")
ns.BankViewToggle()
local f, b, bags = ns.BankViewFrame, ns.BankViewButtons, ns.BankViewBags
check(f:IsShown() and Near(f:GetWidth(), 480), "480 wide: " .. tostring(f:GetWidth()))
check(Near(f:GetHeight(), 460 + 4 * 47), "74 slots, 10 rows: 460 + 4 x 47 high: " .. tostring(f:GetHeight()))

out("== the bank's own slots, then each bag's, in order")
check(Shown(b) == 74, "74 slots shown: " .. Shown(b))
check(b[48].tab == 1 and b[49].tab == 2 and b[60].tab == 2 and b[61].tab == 3 and b[74].tab == 3,
  "slots 1-48 the bank's, 49-60 the Old Toolbox's, 61-74 the Heavy Ammo Pouch's")
check(b[49]._count == 5 and b[61]._count == 12, "the bags' items in their slots")

out("== each slot drawn as the game's")
check(Atlas(b[1]:GetNormalTexture()) == "bank-frame-bag-slotframe", "a full slot: its frame " .. tostring(Atlas(b[1]:GetNormalTexture())))
check(Atlas(b[3]:GetNormalTexture()) == "bank-frame-item-slotframe", "an empty slot: its frame " .. tostring(Atlas(b[3]:GetNormalTexture())))
check(Atlas(b[1].Background) == "bags-item-bankslot64", "its background")
check(b[5].IconQuestTexture:IsShown() and b[5].IconQuestTexture:GetTexture() == (TEXTURE_ITEM_QUEST_BORDER or "Interface\\ContainerFrame\\UI-Icon-QuestBorder"),
  "a quest item: the quest border")
check(b[6].IconQuestTexture:IsShown() and b[6].IconQuestTexture:GetTexture() == (TEXTURE_ITEM_QUEST_BANG or "Interface\\ContainerFrame\\UI-Icon-QuestBang"),
  "an item that starts a quest: the quest bang")
check(not b[1].IconQuestTexture:IsShown() and not b[3].IconQuestTexture:IsShown(), "no mark on another item, nor on an empty slot")

out("== its 8 bag slots: a lock on each one not bought")
local n, locked = 0, 0
for j = 1, #bags do if bags[j]:IsShown() then n = n + 1; if bags[j].DisabledOverlay:IsShown() then locked = locked + 1 end end end
check(n == 8 and locked == 6, "8 bag slots, 6 locked: " .. n .. ", " .. locked)
check(bags[1]._tex == 133639 and bags[2]._tex == 133581 and not bags[1].DisabledOverlay:IsShown(), "the two bags bought: their icons")
local p, rel, rp, x, y = bags[1]:GetPoint(1)
check(p == "LEFT" and rel == f and rp == "BOTTOMLEFT" and x == 200 and y == 115, "the first: as the game's, 200, 115 from its bottom left")
p, rel, rp, x, y = bags[2]:GetPoint(1)
check(p == "TOPLEFT" and rel == bags[1] and x == 50 and y == 0, "the next ones 50 apart")
check(Atlas(bags[3].DisabledOverlay) == "bankslot-icon-lock", "the lock: the game's")

out("== a bag slot hovered: its bag's tooltip, its slots lit blue")
local link, text
local realLink, realText = GameTooltip.SetHyperlink, GameTooltip.SetText
GameTooltip.SetHyperlink = function(self, l) link = l; return realLink(self, l) end
GameTooltip.SetText = function(self, t, ...) text = t; return realText(self, t, ...) end
bags[1]:GetScript("OnEnter")(bags[1])
local lit, wrong = 0, 0
for i = 1, 74 do
  if b[i].BagIndicator:IsShown() then if b[i].tab == 2 then lit = lit + 1 else wrong = wrong + 1 end end
end
check(link == "item:20400", "the Old Toolbox's tooltip: " .. tostring(link))
check(lit == 12 and wrong == 0, "its 12 slots lit, no other: " .. lit .. ", " .. wrong)
check(b[49].BagIndicator:GetTexture() == "Interface\\Store\\store-item-highlight", "the game's blue light")
bags[1]:GetScript("OnLeave")(bags[1])
lit = 0
for i = 1, 88 do if b[i].BagIndicator:IsShown() then lit = lit + 1 end end
check(lit == 0, "the mouse gone: none lit")
bags[4]:GetScript("OnEnter")(bags[4])
check(text == (BANK_BAG_PURCHASE or ns.L.BV_BAG_BUY), "a bag slot not bought: the game's words: " .. tostring(text))
lit = 0
for i = 1, 88 do if b[i].BagIndicator:IsShown() then lit = lit + 1 end end
check(lit == 0, "(its slots: none)")
bags[4]:GetScript("OnLeave")(bags[4])
GameTooltip.SetHyperlink, GameTooltip.SetText = realLink, realText

out("== a bank with fewer bag slots: as many as it has")
ClaraCraftDB.chars["Elle Woods-Forever"].view.m = 4
ns.BankViewRefresh()
n = 0
for j = 1, #bags do if bags[j]:IsShown() then n = n + 1 end end
check(n == 3, "3 bag slots: " .. n)
ClaraCraftDB.chars["Elle Woods-Forever"].view.m = 9
ns.BankViewRefresh()

out("== a bank never seen: empty, every texture drawn, its bag slots locked, one page")
ns.BankViewToggle("Lia Moon-Forever")
local any = false
for i = 1, 88 do any = any or (b[i]:IsShown() and b[i].link ~= nil) end
check(Shown(b) == 48 and not any, "its 48 slots, empty: " .. Shown(b))
check(Atlas(b[1]:GetNormalTexture()) == "bank-frame-item-slotframe", "an empty slot's frame")
n, locked = 0, 0
for j = 1, #bags do if bags[j]:IsShown() then n = n + 1; if bags[j].DisabledOverlay:IsShown() then locked = locked + 1 end end end
check(n == 8 and locked == 8, "8 bag slots, all locked: " .. n .. ", " .. locked)
local tabs = 0
for _, t in ipairs(ns.BankViewTabs) do if t:IsShown() then tabs = tabs + 1 end end
check(tabs == 2, "one page tab, and its Bags: " .. tabs)
check(Near(f:GetHeight(), 460), "460 high")
check(ns.BankViewSeen:GetText() == ns.L.BV_NEVER, "said never seen")
check(Title(f) == ns.L.BV_TITLE:format("Lia Moon"), "its title: her name: " .. tostring(Title(f)))

out("== the character menu: the character played by default, the last one picked with the box on")
f:Hide()
local radios = {}
local root = { CreateRadio = function(_, label, isOn, pick, key) radios[key] = pick end }
ns.BankViewToggle()
check(Title(f) == ns.L.BV_TITLE:format("Elle Woods"), "opened: the character played's")
ns.BankViewMenu(root)
check(radios["Zoe Starfall-Forever"] and radios["Elle Woods-Forever"] and not radios["Lia Moon-Forever"], "the menu: the banks seen")
radios["Zoe Starfall-Forever"]()
check(Title(f) == ns.L.BV_TITLE:format("Zoe Starfall") and ns.sv.bankViewWho == "Zoe Starfall-Forever", "Zoe picked: hers, kept")
f:Hide()
check(not ns:BankViewLast(), "the box off by default")
ns.BankViewToggle()
check(Title(f) == ns.L.BV_TITLE:format("Elle Woods"), "the box off: opened on the character played's")
f:Hide()
ns:SetBankViewLast(true)
ns.BankViewToggle()
check(Title(f) == ns.L.BV_TITLE:format("Zoe Starfall"), "the box on: opened on the last one picked")
f:Hide()
ns.sv.bankViewWho = "Lia Moon-Forever" -- (a bank never seen: not in the menu)
ns.BankViewToggle()
check(Title(f) == ns.L.BV_TITLE:format("Elle Woods"), "the last one picked not in the menu: the character played's")
f:Hide()
ns:SetBankViewLast(false)
check(ns.L.SP_BANK_VIEW_LAST and ns.L.BV_BAG and ns.L.BV_BAG_BUY, "its words")

out("== the bank read with its bags, its bag slots at most, its quest marks")
C_Container = C_Container or {}
local items = { [6] = { [1] = { hyperlink = "|cffffffff|Hitem:5060::::::::40:::::::::|h[Thieves' Tools]|h|r", stackCount = 1 },
  [2] = { hyperlink = "|cffffffff|Hitem:9326::::::::40:::::::::|h[Grime-Encrusted Ring]|h|r", stackCount = 1 } },
  [7] = { [3] = { hyperlink = "|cffffffff|Hitem:2589::::::::40:::::::::|h[Linen Cloth]|h|r", stackCount = 9 } } }
C_Container.GetContainerNumSlots = function(bag) if bag == 6 then return 48 elseif bag == 7 then return 12 end return 0 end
C_Container.GetContainerItemInfo = function(bag, slot) return items[bag] and items[bag][slot] end
C_Container.GetContainerItemQuestInfo = function(bag, slot)
  if bag == 6 and slot == 1 then return { isQuestItem = true, questID = 1234, isActive = true } end
  if bag == 6 and slot == 2 then return { isQuestItem = false, questID = 721, isActive = false } end
  return { isQuestItem = false, isActive = false }
end
C_Bank = C_Bank or {}
local oldMax = C_Bank.FetchMaxNumBankTabs
C_Bank.FetchMaxNumBankTabs = function(kind) return kind == Enum.BankType.Character and 9 or 6 end
local oldExists, oldIcon, oldLink = C_Item.DoesItemExist, C_Item.GetItemIcon, C_Item.GetItemLink
C_Item.DoesItemExist = function(loc) return loc and loc.bagID == Enum.BagIndex.Characterbanktab and loc.slotIndex == 2 end
C_Item.GetItemIcon = function() return 133639 end
C_Item.GetItemLink = function() return "|cffffffff|Hitem:20400::::::::40:::::::::|h[Old Toolbox]|h|r" end
local v = ns.Craft.ViewOf({ 6, 7 }, Enum.BagIndex.Characterbanktab)
C_Item.DoesItemExist, C_Item.GetItemIcon, C_Item.GetItemLink = oldExists, oldIcon, oldLink
C_Bank.FetchMaxNumBankTabs = oldMax
check(v and v.t[1] == 48 and v.t[2] == 12, "its tabs: 48, 12")
check(v and v.s[1] == "item:5060::::::::40;1;q" and v.s[2] == "item:9326::::::::40;1;!" and v.s[51] == "item:2589::::::::40;9",
  "its slots with their quest marks: " .. tostring(v and v.s[1]) .. " " .. tostring(v and v.s[2]) .. " " .. tostring(v and v.s[51]))
check(v and v.b[2] == 133639 and v.k[2] == "item:20400::::::::40", "its bag: its icon, its item for its tooltip: " .. tostring(v and v.k[2]))
check(v and v.m == 9, "its bag slots at most: " .. tostring(v and v.m))

out("== kept by the cleaning, bad values dropped")
local cv = ns.Craft.CleanView({ at = 1, t = { 48, 12 }, b = { [2] = 133639 }, k = { [2] = "item:20400", [3] = "nope", [1] = "item:1", [30] = "item:2" },
  m = 9, s = { [1] = "item:5060;1;q", [2] = "item:9326;1;!" } })
check(cv and cv.k[2] == "item:20400" and cv.k[3] == nil and cv.k[1] == nil and cv.k[30] == nil, "its bags kept, the bad ones dropped")
check(cv and cv.m == 9 and cv.s[1] == "item:5060;1;q" and cv.s[2] == "item:9326;1;!", "its bag slots at most, its quest marks kept")
check(ns.Craft.CleanView({ at = 1, t = {}, b = {}, s = {}, m = 50 }).m == nil and ns.Craft.CleanView({ at = 1, t = {}, b = {}, s = {}, m = "9" }).m == nil,
  "a bad count of bag slots dropped")

out("== the bank closed: what changed sent at once")
check(type(ns.Craft.SendNow) == "function", "the sync's send-now there")
local sent = {}
local oldSend = ns.Craft.SendNow
ns.Craft.SendNow = function(kind) sent[#sent + 1] = kind end
M.Fire("BANKFRAME_OPENED")
M.Fire("BANKFRAME_CLOSED")
ns.Craft.SendNow = oldSend
check(sent[1] == "h", "the bank's data sent: " .. tostring(sent[1]))
out("")
out(fails .. " failure(s)")
