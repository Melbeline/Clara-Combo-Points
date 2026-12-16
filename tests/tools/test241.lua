-- Water Shield Tracker, built in: shown only while the character knows Water Shield, however it has it: one of its
-- IDs known; its name in the spellbook (another ID, a spell not learned yet left out); a talent bought in any of the
-- talent trees (whichever tree or row, or the talent's overriding spell). Asked again as the talents and spells change.
-- Its test mode (/ws test, its box): on any class, in any case, shown unlocked with 3 charges and "Test", draggable;
-- off again: hidden. Nothing refused in combat.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
GetBuildInfo = function() return "1.60.1", "70959", "Nov 17 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false,
  leatrix = false, nodesight = false, wst = false, dynamiccam = false, dialogkey = false, xtolevel = false, minimapdrawer = false,
  mail = false, classicui = false, tullarange = false, names = false, tooltipanchor = false, idtip = false, soloraidframe = false,
  enemycasts = false, reverseengineering = false } }
M.TEMPLATES.UIRadioButtonTemplate = M.TEMPLATES.UIRadioButtonTemplate or function(b) end
GetCursorPosition = GetCursorPosition or function() return 0, 0 end
local SpellInfo = C_Spell.GetSpellInfo
local NAMES = { [409941] = "Water Shield", [77777] = "Water Shield", [88888] = "Lightning Shield" }
C_Spell.GetSpellInfo = function(id)
  if NAMES[id] then return { name = NAMES[id], spellID = id, iconID = 132315 } end
  return SpellInfo(id)
end
local SpellName = C_Spell.GetSpellName
C_Spell.GetSpellName = function(id) if NAMES[id] then return NAMES[id] end return SpellName and SpellName(id) end

-- The game's spellbook (C_SpellBook) and talent trees (C_ClassTalents, C_Traits), as WoW Forever gives them
local book = {}   -- { name, spellID, future }
local trees = {}  -- [treeID] = { { spellID, rank, overridden } }
C_SpellBook = {
  IsSpellKnownOrInSpellBook = function(id) return (S.knownSpells or {})[id] == true end,
  IsSpellKnown = function(id) return (S.knownSpells or {})[id] == true end,
  FindSpellBookSlotForSpell = function(spell, hidden, flyouts, future)
    for i, e in ipairs(book) do
      if (e.name == spell or e.spellID == spell) and (future or not e.future) then return i, 0 end
    end
  end,
  GetSpellBookItemInfo = function(slot)
    local e = book[slot]
    return e and { actionID = e.spellID, spellID = e.spellID, itemType = e.future and 2 or 1, name = e.name, subName = "",
      iconID = 132315, isPassive = false, isOffSpec = false }
  end,
}
Enum.SpellBookItemType = { None = 0, Spell = 1, FutureSpell = 2, PetAction = 3, Flyout = 4 }
Enum.SpellBookSpellBank = { Player = 0, Pet = 1 }
local function NodeOf(n) return trees[math.floor(n / 100)] and trees[math.floor(n / 100)][n % 100] end
C_ClassTalents = { GetActiveConfigID = function() return 7 end }
C_Traits = {
  GetConfigInfo = function(c)
    local ids = {} for id in pairs(trees) do ids[#ids + 1] = id end table.sort(ids)
    return { ID = c, treeIDs = ids }
  end,
  GetTreeNodes = function(t) local n = {} for i in ipairs(trees[t] or {}) do n[i] = t * 100 + i end return n end,
  GetNodeInfo = function(c, node)
    local e = NodeOf(node)
    return e and { ID = node, activeRank = e.rank or 0, activeEntry = { entryID = node, rank = e.rank or 0 } }
  end,
  GetEntryInfo = function(c, entry) return { definitionID = entry } end,
  GetDefinitionInfo = function(def)
    local e = NodeOf(def)
    return e and { spellID = e.spellID, overriddenSpellID = e.overridden }
  end,
}

local ns = {}
S.class = "MAGE"; S.locale = "enUS"; S.knownSpells = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD", true, false)
local W = ns.WaterShield
local function Shown() return W.frame ~= nil and W.frame:IsShown() end

out("== not known: nothing made")
check(ns:QolRuns("watershield") and not W.frame and _G.ClaraWaterShieldCastButton == nil, "no frame, no secure button")

out("== in the spellbook by its name (another ID), not learned yet: still nothing")
book[1] = { name = "Water Shield", spellID = 77777, future = true }
M.Fire("SPELLS_CHANGED")
check(not Shown() and not W.Known(), "a spell not learned yet: not known")
book[1].future = nil
M.Fire("SPELLS_CHANGED")
local known, id = W.Known()
check(known and id == 77777 and Shown(), "learned: known by its spellbook's ID (" .. tostring(id) .. "), shown")
check(_G.ClaraWaterShieldCastButton:GetAttribute("spell") == "Water Shield", "its click casts it by its name")
book[1] = nil
M.Fire("SPELLS_CHANGED")
check(not W.Known() and not Shown(), "gone from the spellbook: hidden")

out("== a talent, in the second tree, on its 3rd row")
trees[1] = { { spellID = 88888, rank = 1 } }
trees[2] = { { spellID = 1, rank = 1 }, { spellID = 2, rank = 0 }, { spellID = 77777, rank = 0 } }
M.Fire("TRAIT_CONFIG_UPDATED", 7)
check(not W.Known() and not Shown(), "not bought: not known")
trees[2][3].rank = 1
M.Fire("TRAIT_CONFIG_UPDATED", 7)
known, id = W.Known()
check(known and id == 77777 and Shown(), "bought: known (" .. tostring(id) .. "), shown")
trees[2][3].rank = 0
M.Fire("PLAYER_TALENT_UPDATE")
check(not Shown(), "refunded: hidden")
out("== moved to the first tree, as the overriding spell of another talent")
trees[1][1] = { spellID = 88888, rank = 2, overridden = 409941 }
M.Fire("ACTIVE_TALENT_GROUP_CHANGED")
known, id = W.Known()
check(known and id == 409941 and Shown(), "known by the talent's overriding spell (" .. tostring(id) .. ")")
trees[1][1].overridden = nil
M.Fire("TRAIT_CONFIG_UPDATED", 7)
check(not Shown(), "taken away: hidden")

out("== baseline: one of its IDs known")
S.knownSpells[409941] = true
M.Fire("LEARNED_SPELL_IN_SKILL_LINE", 409941)
check(W.Known() and Shown(), "known, shown")
S.knownSpells[409941] = nil
M.Fire("SPELLS_CHANGED")
check(not Shown(), "unlearned: hidden")

out("== its test mode, by /ws test: any class, any case")
local said = {}
local print0 = print
print = function(t) said[#said + 1] = tostring(t) end
SlashCmdList.CLARAWATERSHIELD("test")
print = print0
check(W.Test() and Shown(), "shown, though not known")
check((said[1] or ""):find("Test mode on", 1, true), "it says so (" .. tostring(said[1]) .. ")")
local texts = {}
for _, r in ipairs(M.regions) do
  if r._parent == W.frame and r._kind == "FontString" and r._shown ~= false and r._text then texts[#texts + 1] = tostring(r._text) end
end
local t = table.concat(texts, " | ")
check(t:find("3", 1, true) and t:find("Test", 1, true), "3 charges and \"Test\" (" .. t .. ")")
ClaraWaterShieldDB = ClaraWaterShieldDB or {}
ClaraWaterShieldDB.locked = true
local cast = _G.ClaraWaterShieldCastButton
check(cast:IsMouseEnabled(), "its button takes the mouse (to drag it)")
local moved
local Start = W.frame.StartMoving
W.frame.StartMoving = function(self) moved = true end
if cast._scripts.OnDragStart then cast._scripts.OnDragStart(cast) end
W.frame.StartMoving = Start
check(moved, "locked or not: dragged in test mode")

out("== in combat, test mode off then on: nothing refused")
M.blocked = {}
S.inCombat = true
SlashCmdList.CLARAWATERSHIELD("test")
for _ = 1, 20 do M.Fire("UNIT_AURA", "player") end
SlashCmdList.CLARAWATERSHIELD("test")
S.inCombat = false
M.Fire("PLAYER_REGEN_ENABLED")
check(#M.blocked == 0, "none refused (" .. #M.blocked .. ")" .. (M.blocked[1] and (": " .. M.blocked[1]) or ""))
check(W.Test() and Shown(), "the fight over: shown (test mode on)")
print = function() end
SlashCmdList.CLARAWATERSHIELD("test")
print = print0
check(not W.Test() and not Shown(), "/ws test again: off, hidden")

out("== its page: the test box follows /ws test")
local page, parts = ns.WaterShieldPage, ns.WaterShieldParts
page:Show()
if page._scripts and page._scripts.OnShow then page._scripts.OnShow(page) end
check(parts.test and not parts.test:GetChecked() and parts.allClasses == nil, "its test box, unticked; no \"every class\" box")
parts.test:Click()
check(W.Test() and Shown(), "ticked: shown")
parts.test:Click()
check(not W.Test() and not Shown(), "unticked: hidden")
out(string.format("\n%d failure(s)", fails))
return fails
