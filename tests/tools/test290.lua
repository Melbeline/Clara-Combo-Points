-- BuyEmAll's Complete stack (Modules/BuyEmAll): what the stacks of the item in the bags lack to be full, the game's own
-- stack size for it (GetMerchantItemMaxStack): 77 arrows in stacks of 200: 123; 13 waters in stacks of 20: 7; two
-- stacks begun (77 + 150): 173; none, or every stack full: a whole stack; never more than can be paid for or fits.
-- It sets the amount; Okay buys.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { xtolevel = false, leatrix = false, dynamiccam = false } }
-- the merchant: 1 = Jagged Arrow (stacks of 200), 2 = Melon Juice (stacks of 20)
local ITEMS = { { id = 3030, name = "Jagged Arrow", price = 1, stack = 200 }, { id = 1205, name = "Melon Juice", price = 100, stack = 20 } }
C_MerchantFrame = C_MerchantFrame or {}
C_MerchantFrame.GetItemInfo = function(i) local it = ITEMS[i] return it and { name = it.name, price = it.price, stackCount = 1, numAvailable = -1, hasExtendedCost = false } end
function GetMerchantItemLink(i) local it = ITEMS[i] return it and ("|cffffffff|Hitem:" .. it.id .. "::::::::60:::::|h[" .. it.name .. "]|h|r") end
function GetMerchantItemMaxStack(i) return ITEMS[i] and ITEMS[i].stack end
-- the bags: slots holding { itemID, stackCount }, the rest empty
local bags
local function Bags(list) bags = list end
C_Container = C_Container or {}
C_Container.GetContainerNumSlots = function(bag) return bag == 0 and 16 or 0 end
C_Container.GetContainerNumFreeSlots = function(bag) return 0, 0 end
C_Container.GetContainerItemInfo = function(bag, slot) local b = bag == 0 and bags[slot] return b and { itemID = b[1], stackCount = b[2] } or nil end
C_Item = C_Item or {}
C_Item.GetItemCount = function(id) local n = 0 for _, b in pairs(bags) do if b[1] == id then n = n + b[2] end end return n end
C_Item.GetItemFamily = function() return 0 end
local money = 1000000
function GetMoney() return money end
local bought = {}
function BuyMerchantItem(i, n) bought[#bought + 1] = { i, n } end
function MerchantItemButton_BuyMultipleStacks() end
function MerchantItemButton_OnClick() end

local ns = {}
S.class = "HUNTER"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
local complete = ns.BuyEmAllComplete
if not complete then out("(BuyEmAll not running here)"); out(""); out("0 failure(s)"); return end
local frame = ClaraBuyEmAllFrame
local function Open(i)
  frame:Hide()
  local button = CreateFrame("Button", nil, UIParent)
  button:SetID(i)
  MerchantItemButton_BuyMultipleStacks(button)
end
local function Amount() return ns.BuyEmAllAmount() end

out("== 77 arrows in the bags, stacks of 200: 123")
Bags({ [1] = { 3030, 77 } })
Open(1)
check(frame:IsShown() and complete:IsShown() and complete:GetText() == "Complete stack", "the window, its Complete stack button")
local okayB, stackB
for _, f in ipairs(M.frames) do
  if f._parent == frame and f.GetText then
    if f:GetText() == "Okay" then okayB = f elseif f:GetText() == "Stack" then stackB = f end
  end
end
check(okayB and stackB and complete:GetBottom() >= okayB:GetTop() and complete:GetTop() <= stackB:GetBottom()
  and complete:GetBottom() > frame:GetBottom() and stackB:GetTop() < frame:GetTop() - 50, "between Stack/Max and Okay/Cancel, nothing over another, inside the window")
complete:Click()
check(Amount() == 123, "the amount set to 123 (" .. tostring(Amount()) .. ")")
check(#bought == 0, "nothing bought yet (Okay buys)")
check(GameTooltip._lines[1]:find("123", 1, true) ~= nil, "its tooltip: " .. tostring(GameTooltip._lines[1]))
out("== two stacks begun (77 + 150): 173, every stack full")
Bags({ [1] = { 3030, 77 }, [2] = { 3030, 150 } })
Open(1); complete:Click()
check(Amount() == 173, "173 (" .. tostring(Amount()) .. ")")
out("== 13 waters, stacks of 20: 7")
Bags({ [1] = { 1205, 13 } })
Open(2); complete:Click()
check(Amount() == 7, "7 (" .. tostring(Amount()) .. ")")
out("== none in the bags: a whole stack; every stack full: a whole stack")
Bags({})
Open(2); complete:Click()
check(Amount() == 20, "none: 20 (" .. tostring(Amount()) .. ")")
Bags({ [1] = { 1205, 20 } })
Open(2); complete:Click()
check(Amount() == 20, "a full stack: 20 more (" .. tostring(Amount()) .. ")")
out("== never more than can be paid for")
money = 300 -- (3 juices)
Bags({ [1] = { 1205, 13 } })
Open(2); complete:Click()
check(Amount() == 3, "3 only (" .. tostring(Amount()) .. ")")
money = 1000000
out("== Okay buys what was set")
Bags({ [1] = { 1205, 13 } })
Open(2); complete:Click()
for _, f in ipairs(M.frames) do if f._parent == frame and f.GetText and f:GetText() == "Okay" then f:Click() end end
M.Frame(0.6)
local n = 0
for _, b in ipairs(bought) do if b[1] == 2 then n = n + b[2] end end
check(n == 7, "7 juices bought (" .. n .. ")")
out("")
out(fails .. " failure(s)")
