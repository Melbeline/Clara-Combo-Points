-- Alt over the character window's ammo slot (AmmoFlyout.lua): the arrows and bullets in the bags, one button per
-- kind with its count, in the game's list look; a click puts that ammo in the slot (a drag onto it); the ammo the
-- slot holds left out; bows and crossbows: arrows only, guns: bullets only; gone as Alt is released
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "71427", "Dec 14 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false,
  buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false, dialogkey = false,
  xtolevel = false, minimapdrawer = false, mail = false, classicui = false, tullarange = false, names = false,
  tooltipanchor = false, luna = false } }

-- items: 2519 Heavy Shot (bullet), 2512 Rough Arrow, 2515 Sharp Arrow, 3030 Razor Arrow (level 40), 6948 a hearthstone,
-- 2504 a bow, 2508 a gun
local INFO = { [2519] = { 6, 3 }, [2512] = { 6, 2 }, [2515] = { 6, 2 }, [3030] = { 6, 2 }, [6948] = { 15, 0 },
  [2504] = { 2, 2 }, [2508] = { 2, 3 } }
local MINLEVEL = { [3030] = 40 }
C_Item.GetItemInfoInstant = function(id)
  local i = INFO[id]
  if not i then return nil end
  return id, "x", "y", "", 1000 + id, i[1], i[2]
end
C_Item.GetItemInfo = function(id) return "item" .. id, nil, 1, 1, MINLEVEL[id] or 1 end
-- the bags: bag 0 slot 1-3 Heavy Shot 200 each, slot 4 hearthstone; bag 1 (a quiver) Rough Arrow 200 x2, Sharp Arrow 50,
-- Razor Arrow 20
local BAGS = { [0] = { { 2519, 200 }, { 2519, 200 }, { 2519, 200 }, { 6948, 1 } },
  [1] = { { 2512, 200 }, { 2512, 200 }, { 2515, 50 }, { 3030, 20 } } }
C_Container.GetContainerNumSlots = function(bag) return BAGS[bag] and 16 or 0 end
C_Container.GetContainerItemInfo = function(bag, slot)
  local e = BAGS[bag] and BAGS[bag][slot]
  if not e then return nil end
  return { itemID = e[1], stackCount = e[2], iconFileID = 1000 + e[1], quality = 1, isLocked = false, isBound = false }
end
local picked
C_Container.PickupContainerItem = function(bag, slot)
  local e = BAGS[bag] and BAGS[bag][slot]
  picked = e and e[1]; M.cursorItem = picked
end
local refuse = false
function PickupInventoryItem(slot)
  if slot == 0 and picked and not refuse then S.inventory[0] = picked; picked = nil; M.cursorItem = nil end
end
function CursorHasItem() return M.cursorItem ~= nil end
local clears = 0
local clear0 = ClearCursor
function ClearCursor() clears = clears + 1; picked = nil; return clear0() end
function IsModifiedClick(what) return what == "SHOWITEMFLYOUT" and M.alt == true end
function IsAltKeyDown() return M.alt == true end
function UnitLevel(u) return 20 end
function GameTooltip:SetBagItem(bag, slot) self._bagItem = bag .. ":" .. slot end

-- (the game's item button functions, recorded: the mock has none)
function SetItemButtonTextureVertexColor(b, r, g, bl) b._tint = { r, g, bl } end
function SetItemButtonCount(b, n) b._count = n end
function SetItemButtonTexture(b, t) b._texture = t end
S.inventory = { [18] = 2504, [0] = 2512 } -- a bow; Rough Arrow in the ammo slot
S.class = "HUNTER"; S.locale = "enUS"
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")

local slot = CharacterAmmoSlot
check(slot ~= nil and ns.AmmoFlyoutUpdate ~= nil, "the ammo slot and the module there")
if CharacterFrame then CharacterFrame:Show() end
if PaperDollFrame then PaperDollFrame:Show() end
slot:Show()
slot:SetSize(27, 27)
if not slot:GetPoint() then slot:SetPoint("CENTER", UIParent, "CENTER", 0, -200) end

local function Kinds()
  local t = {}
  for i = 1, 20 do
    local b = _G["ClaraAmmoFlyoutButton" .. i]
    if b and b:IsShown() and b.entry then t[#t + 1] = b.entry.id .. "x" .. b.entry.count end
  end
  return table.concat(t, ",")
end
local function Shown() return ClaraAmmoFlyout ~= nil and ClaraAmmoFlyout:IsShown() end

out("== Over the slot")
M.CursorOn(slot)
slot:GetScript("OnEnter")(slot)
check(not Shown(), "no Alt: no list")
M.alt = true
M.Fire("MODIFIER_STATE_CHANGED", "LALT", 1)
check(Shown(), "Alt held over the slot: the list")
check(Kinds() == "2515x50,3030x20", "a bow: the arrows only, the ones in the slot left out, one per kind (" .. Kinds() .. ")")
local b1 = ClaraAmmoFlyoutButton1
check(b1 and b1:GetParent() == ClaraAmmoFlyoutButtons and ClaraAmmoFlyoutButtons:IsShown(), "its buttons in the list's frame")
local p, rel, rp = ClaraAmmoFlyoutButtons:GetPoint()
check(p == "TOPLEFT" and rel == slot and rp == "BOTTOMLEFT", "opens under the slot")
local razor = ClaraAmmoFlyoutButton2
local function VC(b) local t = b._tint or { 1, 1, 1 } return t[1], t[2] end
local r, g = VC(razor)
check(r > 0.8 and g < 0.1, "the level 40 arrows (level 20): red (" .. tostring(r) .. ", " .. tostring(g) .. ")")
local sharp = ClaraAmmoFlyoutButton1
local r1, g1 = VC(sharp)
check(r1 == 1 and g1 == 1, "the others: their colors")
check(sharp._count == 50 and sharp._texture == 1000 + 2515 and razor._count == 20, "their icons and counts")
M.CursorOn(b1)
b1:GetScript("OnEnter")(b1)
check(GameTooltip._bagItem == "1:3", "its tooltip: the bag item (" .. tostring(GameTooltip._bagItem) .. ")")

out("== A click")
b1:Click("LeftButton")
check(S.inventory[0] == 2515, "Sharp Arrow put in the slot")
check(M.cursorItem == nil, "the cursor empty")
M.Fire("UNIT_INVENTORY_CHANGED", "player")
check(Kinds() == "2512x400,3030x20", "the list read again: Rough Arrow back in it, Sharp Arrow out (" .. Kinds() .. ")")

out("== Refused by the slot: back")
refuse = true
ClaraAmmoFlyoutButton2:Click("LeftButton")
check(S.inventory[0] == 2515 and M.cursorItem == nil and clears >= 1, "not taken: the cursor cleared (the stack back)")
refuse = false

out("== Something on the cursor: left as it was")
M.cursorItem = 6948
ClaraAmmoFlyoutButton1:Click("LeftButton")
check(S.inventory[0] == 2515 and M.cursorItem == 6948, "nothing picked up, the cursor's item kept")
M.cursorItem = nil

out("== Alt released")
M.alt = false
M.Fire("MODIFIER_STATE_CHANGED", "LALT", 0)
M.RunOnUpdate = M.RunOnUpdate
if ClaraAmmoFlyout:IsShown() then local f = ClaraAmmoFlyout:GetScript("OnUpdate") if f then f(ClaraAmmoFlyout, 0.1) end end
check(not Shown(), "gone")

out("== A gun: bullets only")
S.inventory[18] = 2508; S.inventory[0] = 2519
M.alt = true
M.CursorOn(slot)
M.Fire("MODIFIER_STATE_CHANGED", "LALT", 1)
check(not Shown(), "the bullets are in the slot, no other bullets: no list")
S.inventory[0] = nil
M.Fire("MODIFIER_STATE_CHANGED", "LALT", 1)
check(Shown() and Kinds() == "2519x600", "the slot empty: Heavy Shot, its count from 3 stacks (" .. Kinds() .. ")")

out("== No ranged weapon: any ammo")
S.inventory[18] = nil
ns.AmmoFlyoutUpdate()
check(Kinds() == "2519x600,2512x400,2515x50,3030x20", "all the kinds, in the bags' order (" .. Kinds() .. ")")

out("== The game's list for another slot: this one put away")
if EquipmentFlyout_Show and CharacterRangedSlot then
  pcall(EquipmentFlyout_Show, CharacterRangedSlot)
  check(not Shown(), "put away")
else
  out("  (no game list in the mock)")
end

out("== Not over the slot")
M.CursorOn(UIParent)
ns.AmmoFlyoutUpdate()
check(not Shown(), "Alt held elsewhere: no list")

out("== The report")
local line = ns:AmmoFlyoutReport()
check(line:find("Alt over the ammo slot", 1, true) and line:find("last: the cursor held something", 1, true), "its line, with the last click (" .. line .. ")")

for _, e in ipairs(M.luaErrors or {}) do out("  error: " .. tostring(e):sub(1, 200)) end
check(#(M.luaErrors or {}) == 0, "no error")
check(#(M.blockedAll or {}) == 0, "nothing refused")
out("")
out(fails .. " failure(s)")
