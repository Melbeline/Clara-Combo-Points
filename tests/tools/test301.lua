-- Disenchant mode (Disenchant.lua): a line at the portrait menu's end, enchanters only; ticked, a plain left click
-- on a disenchantable bag item disenchants it (no Alt); this session only
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, mail = false, classicui = false, tullarange = false,
  names = false, tooltipanchor = false } }

-- the bags: 1 a green sword, 2 a grey shirt, 3 a potion
local SLOTS = { [1] = { itemID = 101, quality = 2 }, [2] = { itemID = 102, quality = 0 }, [3] = { itemID = 103, quality = 1 } }
local CLASS = { [101] = 2, [102] = 4, [103] = 0 }
C_Container = C_Container or {}
C_Container.GetContainerItemInfo = function(bag, slot) return bag == 0 and SLOTS[slot] or nil end
C_Item.GetItemInfoInstant = function(id) return id, "x", "y", "", 1, CLASS[id], 0 end
function IsAltKeyDown() return M.alt == true end
function GameTooltip:GetOwner() return self._owner end
function GameTooltip:SetBagItem(bag, slot) self._bagItem = bag .. ":" .. slot end

local ns = {}
S.class = "MAGE"; S.locale = "enUS"
S.knownSpells = { [13262] = true }
M.LoadAddon(ADDON_DIR, ns)
-- (Easy Fishing's part, added as it loads: before the world shows)
Menu.ModifyMenu("MENU_UNIT_SELF", function(_, root) root:CreateTitle("Fishing"); root:CreateCheckbox("Fishing mode", function() end, function() end) end)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")

-- a bag item button, the cursor on it, its tooltip shown by the game
local function ItemButton(slot)
  local b = CreateFrame("Button", nil, UIParent)
  b:SetSize(37, 37); b:SetPoint("CENTER", UIParent, "CENTER", slot * 40, 0)
  b.slot = slot
  return b
end
local items = { ItemButton(1), ItemButton(2), ItemButton(3) }
local function Hover(i)
  M.CursorOn(items[i])
  GameTooltip:SetOwner(items[i], "ANCHOR_NONE")
  GameTooltip:SetBagItem(0, i)
end
local de = ClaraDisenchantButton
local function Line()
  local found, at, fishingAt
  for i, d in ipairs(M.unitMenu.root.elements) do
    if d.text == ns.L.MENU_DISENCHANT_MODE then found, at = d, i end
    if d.text == "Fishing mode" then fishingAt = i end
  end
  return found, at, fishingAt
end
M.Fire("PLAYER_ENTERING_WORLD")
M.OpenUnitMenu("SELF")
local line, at, fishingAt = Line()
check(line ~= nil and line.kind == "checkbox", "an enchanter: the Disenchant mode line in the portrait's menu")
check(at and fishingAt and at == fishingAt + 1, "right under Easy Fishing's Fishing mode (" .. tostring(at) .. ", " .. tostring(fishingAt) .. ")")
check(line and not line.isSelected(), "off at first")

Hover(1)
check(not de:IsShown(), "off, no Alt: nothing over the green sword")
line.setSelected()
check(ns:DisenchantMode() and line.isSelected(), "ticked: on")
Hover(1)
check(de:IsShown() and de:GetAttribute("target-slot") == 1, "on, no Alt: the button over the green sword")
M.casts = {}
de:Click("LeftButton")
check(#M.casts == 1 and M.casts[1] == 13262, "a plain left click: one Disenchant")
Hover(2)
check(not de:IsShown(), "a grey shirt: still nothing")
M.alt = true; M.Fire("MODIFIER_STATE_CHANGED", "LALT", 1)
Hover(1)
M.alt = false; M.Fire("MODIFIER_STATE_CHANGED", "LALT", 0)
check(de:IsShown(), "Alt let go: the button stays (the mode)")
line.setSelected()
check(not ns:DisenchantMode() and not de:IsShown(), "unticked: off, the button put away")
M.CloseUnitMenu()

S.knownSpells = {}
M.OpenUnitMenu("SELF")
check(Line() == nil, "not an enchanter: no such line")
M.CloseUnitMenu()
check(ClaraComboPointsDB.disenchantMode == nil, "not kept between sessions")
out("")
out(fails .. " failure(s)")
