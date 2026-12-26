-- A right click on a scroll to comprehend, in the bags, casts Comprehend Scroll on it (ComprehendScroll.lua): mages
-- only, one click, one cast, on that scroll; the left and the middle click go through to the bag's own button (pick it
-- up; Clara's mail menu); a modifier held, a fight, another class, the spell unknown, its box off: nothing over it
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, classicui = false, tullarange = false, names = false, tooltipanchor = false } }

-- the bags: 1 Scroll: CWAL, 2 a scroll not in Clara's list (capitals), 3 a herb, 4 a scroll of another kind
local NAMES = { [211785] = "Scroll: CWAL", [299999] = "Scroll: NEW WORDS", [765] = "Silverleaf", [300000] = "Scroll: Wrath of the Swarm" }
local SLOTS = { [1] = 211785, [2] = 299999, [3] = 765, [4] = 300000 }
C_Container = C_Container or {}
C_Container.GetContainerNumSlots = function(bag) return bag == 0 and 16 or 0 end
C_Container.GetContainerItemInfo = function(bag, slot)
  local id = bag == 0 and SLOTS[slot]
  if not id then return nil end
  return { itemID = id, stackCount = 1, quality = 1, hyperlink = "|cffffffff|Hitem:" .. id .. "::::|h[" .. NAMES[id] .. "]|h|r" }
end
C_Item.GetItemNameByID = function(id) return NAMES[id] end
function GameTooltip:GetOwner() return self._owner end
function GameTooltip:SetBagItem(bag, slot) self._bagItem = bag .. ":" .. slot end
local focus
function GetMouseFoci() return { focus } end

local ns = {}
S.class = "MAGE"; S.locale = "enUS"
S.knownSpells = { [1296017] = true }
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")

-- a bag item button, the cursor on it, its tooltip shown by the game
local function ItemButton(slot)
  local b = CreateFrame("Button", nil, UIParent)
  b:SetSize(37, 37); b:SetPoint("CENTER", UIParent, "CENTER", slot * 40, 0)
  b.GetBagID = function() return 0 end
  b.GetID = function() return slot end
  return b
end
local items = { ItemButton(1), ItemButton(2), ItemButton(3), ItemButton(4) }
local function Hover(i, bag)
  M.CursorOn(items[i])
  focus = items[i]
  GameTooltip:SetOwner(items[i], "ANCHOR_NONE")
  GameTooltip:SetBagItem(bag or 0, i)
end
local cs = ClaraComprehendButton

out("== a mage who knows the spell")
Hover(1)
check(cs:IsShown() and cs:GetAttribute("target-bag") == 0 and cs:GetAttribute("target-slot") == 1, "over Scroll: CWAL, aimed at it")
check(M.PassesThrough(cs, "LeftButton") and M.PassesThrough(cs, "MiddleButton") and not M.PassesThrough(cs, "RightButton"),
  "the left and the middle click go through to the bag's button; the right one is its")
M.casts = {}
cs:Click("RightButton")
check(#M.casts == 1 and M.casts[1] == 1296017, "a right click: one Comprehend Scroll (" .. table.concat(M.casts, ",") .. ")")
check(not cs:IsShown(), "then put away (the next hover brings it back)")
Hover(1)
M.casts = {}
cs:Click("LeftButton")
check(#M.casts == 0, "a left click: no spell (the bag's own button picks the scroll up)")

out("== the middle click: Clara's mail menu, as on any item")
Hover(1)
focus = cs -- (the cursor over Clara's button, laid over the scroll)
M.Fire("GLOBAL_MOUSE_UP", "MiddleButton")
check(M.menu and M.menu.items[1] and M.menu.items[1].text == "Scroll: CWAL",
  "middle click on the scroll: the mail menu for it (" .. tostring(M.menu and M.menu.items[1] and M.menu.items[1].text) .. ")")
if M.menu then M.menu:Close() end
M.casts = {}
cs:Click("MiddleButton")
check(#M.casts == 0, "and no spell")

out("== the scrolls only")
Hover(2)
check(cs:IsShown(), "a scroll not in Clara's list, its name in capitals: also")
Hover(3)
check(not cs:IsShown(), "a herb: nothing")
Hover(4)
check(not cs:IsShown(), "a scroll of another kind: nothing")
Hover(1, 5)
check(not cs:IsShown(), "outside the bags: nothing")

out("== a modifier held: the bag's own button")
Hover(1)
M.shift = true
M.Fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
check(not cs:IsShown(), "Shift held: put away")
M.shift = false
M.Fire("MODIFIER_STATE_CHANGED", "LSHIFT", 0)
check(cs:IsShown(), "let go: back over the scroll")
M.alt = true
Hover(1)
check(not cs:IsShown(), "a hover with Alt held: nothing")
M.alt = false

out("== mages only")
S.class = "PRIEST"
Hover(1)
check(not cs:IsShown(), "a priest: nothing")
S.class = "WARLOCK"
Hover(1)
check(not cs:IsShown(), "a warlock: nothing")
S.class = "MAGE"
S.knownSpells = {}
Hover(1)
check(not cs:IsShown(), "a mage without the spell: nothing")
S.knownSpells = { [1296017] = true }

out("== its box, a fight")
ns:SetComprehendClick(false)
Hover(1)
check(not cs:IsShown() and ClaraComboPointsDB.comprehendClick == false, "its box off: nothing")
ns:SetComprehendClick(true)
Hover(1)
check(cs:IsShown(), "on again")
M.Fire("PLAYER_REGEN_DISABLED")
S.inCombat = true
check(not cs:IsShown(), "a fight: put away before it")
Hover(1)
check(not cs:IsShown(), "in a fight: nothing")
check(#M.blocked == 0, "nothing blocked (" .. table.concat(M.blocked, ", ") .. ")")
S.inCombat = false
M.Fire("PLAYER_REGEN_ENABLED")

out("== the mail, a trade or a vendor open: the game's right click (put in the letter, the trade, sold)")
Hover(1)
check(cs:IsShown(), "no such window: on")
for _, name in ipairs({ "MailFrame", "TradeFrame", "MerchantFrame" }) do
  local w = _G[name] or CreateFrame("Frame", name, UIParent)
  w:Show()
  Hover(1)
  check(not cs:IsShown(), name .. " open: the scroll's button put away")
  w:Hide()
  Hover(1)
  check(cs:IsShown(), name .. " closed: on again")
end

local line = ns.ComprehendReport and ns:ComprehendReport() or ""
check(line:find("Right%-click Comprehend Scroll: box true, mage true, known true") ~= nil, "its line in /cl souris (" .. line .. ")")

out(fails .. " failure(s)")
