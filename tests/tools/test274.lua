-- HUD icons: the minimap's tracking spells (Find Herbs, Find Minerals) shown alike. Off: their own icon, grey. On: their
-- own icon, lit, with the gold border, never the white star (Find Herbs on, not on any action bar, showed the star: the
-- user's screen 2, while Find Minerals on showed its own icon with the border, screen 1).
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

local HERBS, MINERALS = 2383, 2580
local HERBS_ICON, MINERALS_ICON = 133939, 136025
M.SPELLS[HERBS] = { "Find Herbs", HERBS_ICON, 0 }
M.SPELLS[MINERALS] = { "Find Minerals", MINERALS_ICON, 0 }
local tracking = { { name = "Find Herbs", type = "spell", active = false, texture = HERBS_ICON, spellID = HERBS },
  { name = "Find Minerals", type = "spell", active = false, texture = MINERALS_ICON, spellID = MINERALS },
  { name = "Flight Master", type = "townsfolk", active = true, texture = 1 } }
C_Minimap = C_Minimap or {}
C_Minimap.GetNumTrackingTypes = function() return #tracking end
C_Minimap.GetTrackingInfo = function(i) return tracking[i] end
-- (no action bar holds them)
C_ActionBar = C_ActionBar or {}
C_ActionBar.FindSpellActionButtons = function() return {} end
local function Buffs()
  local list = {}
  for _, t in ipairs(tracking) do
    if t.type == "spell" and t.active then
      list[#list + 1] = { name = t.name, icon = t.texture, spellId = t.spellID, duration = 0, expirationTime = 0, source = "player", sourceUnit = "player" }
    end
  end
  S.auras = S.auras or {}
  S.auras.player = list
end

S.class = "ROGUE"; S.locale = "enUS"; S.powerType = 3; S.energy = 100
S.knownSpells = { [HERBS] = true, [MINERALS] = true }
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
M.now = 100
M.Frame(0.016)
ns.db.rows.above[1] = { HERBS, MINERALS }
ns:LayoutIcons()
M.Frame(0.016)
local function slotOf(name)
  local found
  ns:ForEachIcon(function(slot) if slot.name == name then found = slot end end)
  return found
end
local function Changed()
  Buffs()
  for _, e in ipairs({ "MINIMAP_UPDATE_TRACKING", "ACTIONBAR_UPDATE_STATE", "SPELL_UPDATE_ICON", "UNIT_AURA" }) do
    M.Fire(e, e == "UNIT_AURA" and "player" or nil)
  end
  M.Frame(0.016); M.Frame(0.016)
end
local function Level(f) if f._level then return f._level end local p = f._parent return p and Level(p) + 1 or 0 end
local function GameButton(slot)
  for _, c in ipairs(M.containers or {}) do
    for _, s in pairs(c._slots) do
      local b = s.button
      local p = b._points and b._points[1]
      if b:IsShown() and p and p[2] == slot then return b, { icon = b._icon } end
    end
  end
end
-- what is seen: Clara's image above the game's aura button, else the aura button's, else the icon's own
local function Seen(slot)
  local button, rec = GameButton(slot)
  if slot.active and slot.active:IsShown() and (not button or Level(slot.over) > Level(button)) then return slot.active:GetTexture() end
  if button then return rec.icon:GetTexture() end
  return slot.icon:GetTexture()
end
local herbs, minerals = slotOf("Find Herbs"), slotOf("Find Minerals")
check(herbs and minerals, "both on the HUD")
check(ns:IconIsTrackingSpell("Find Herbs") and not ns:IconIsTrackingSpell("Stealth"), "the minimap's tracking spells known as such")

local function Look(slot, name)
  return ("%s: %s, %s, %s"):format(name, tostring(Seen(slot)), slot.isChecked and "border" or "no border",
    slot.icon._desat and "grey" or "lit")
end
out("== both off: their own icons, grey, no border")
Changed()
check(Seen(herbs) == HERBS_ICON and not herbs.isChecked and herbs.icon._desat, Look(herbs, "Find Herbs"))
check(Seen(minerals) == MINERALS_ICON and not minerals.isChecked and minerals.icon._desat, Look(minerals, "Find Minerals"))

out("== Find Herbs on: its own icon, lit, the gold border (not the star)")
tracking[1].active = true; Changed()
check(Seen(herbs) == HERBS_ICON and herbs.isChecked and not herbs.icon._desat, Look(herbs, "Find Herbs"))
check(not (herbs.active and herbs.active:IsShown()), "no other image over it")
check(Seen(minerals) == MINERALS_ICON and not minerals.isChecked, "Find Minerals off: unchanged")

out("== Find Minerals on (Find Herbs off): the same look")
tracking[1].active = false; tracking[2].active = true; Changed()
check(Seen(minerals) == MINERALS_ICON and minerals.isChecked and not minerals.icon._desat, Look(minerals, "Find Minerals"))
check(Seen(herbs) == HERBS_ICON and not herbs.isChecked and herbs.icon._desat, Look(herbs, "Find Herbs") .. " (off again)")
check(#(M.blocked or {}) == 0, "nothing blocked")
out("")
out(fails .. " failure(s)")
