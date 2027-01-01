local C_Timer = ClaraTimerProxy or C_Timer; -- Clara Combo Points - a new rank of a spell, just learned, takes the place of the rank just below
-- it on the action bars: only the buttons holding that rank (the highest known until then), and
-- only at that moment. A lower rank put on a bar on purpose (downranking) is never touched, nor a
-- button changed afterwards. Out of combat (the game moves no action then: done when it ends),
-- the cursor left as it was.

local ADDON, ns = ...

local PickupSpell = (C_Spell and C_Spell.PickupSpell) or PickupSpell
local GetSpellName = function(id)
  if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
  return GetSpellInfo and (GetSpellInfo(id))
end
local GetSubtext = (C_Spell and C_Spell.GetSpellSubtext) or GetSpellSubtext
local MAX_SLOT = 180

local function Rank(id)
  local text = GetSubtext and GetSubtext(id)
  return type(text) == "string" and tonumber(text:match("(%d+)")) or nil
end

local function Known(id)
  return IsPlayerSpell and IsPlayerSpell(id) or (IsSpellKnown and IsSpellKnown(id))
end

local TRIES = 10
local queue = {}       -- spells learned, waiting for their bars (in combat, or the spellbook not updated yet): tries
local frame = CreateFrame("Frame")

-- The buttons holding the rank just below the one learned
local function Swap(id)
  local name, rank = GetSpellName(id), Rank(id)
  if not (name and rank and rank > 1) then return true end
  -- the rank just below (the highest until now: ranks are learned in order); lower ones are
  -- downranks, left as they are
  local slots = {}
  for slot = 1, MAX_SLOT do
    local kind, spell = GetActionInfo(slot)
    if kind == "spell" and spell and spell ~= id and Rank(spell) == rank - 1 and GetSpellName(spell) == name then
      slots[#slots + 1] = slot
    end
  end
  if #slots == 0 then return true end
  if GetCursorInfo() then return false end -- (something held: later)
  for _, slot in ipairs(slots) do
    PickupSpell(id)
    PlaceAction(slot)
    ClearCursor() -- (the rank below, back from the bar)
  end
  return true
end

local function Run()
  if InCombatLockdown() then frame:RegisterEvent("PLAYER_REGEN_ENABLED") return end
  frame:UnregisterEvent("PLAYER_REGEN_ENABLED")
  for id, tries in pairs(queue) do
    if Known(id) and Swap(id) or tries >= TRIES then queue[id] = nil else queue[id] = tries + 1 end
  end
  if next(queue) then C_Timer.After(1, Run) elseif ns.SpellRanksRemember then ns.SpellRanksRemember() end
end

local done = {}        -- spells already handled, when: the game tells a learning twice (its event, its chat line)
function ns:SpellLearned(id)
  if type(id) ~= "number" or (issecretvalue and issecretvalue(id)) then return end
  if queue[id] or (done[id] and GetTime() - done[id] < 10) then return end
  done[id] = GetTime()
  queue[id] = 1
  C_Timer.After(0.5, Run) -- (after the spellbook's update)
end


---------------------------------------------------------------------------
-- Dual spec: each spec has its own bars, and a rank learned in one reached only its bars. Back in the other, each spell
-- of its bars that was its highest rank when that spec was last played takes the highest rank known now, only when it is
-- the rank just below it (6 to 7); a spell two ranks or more below the highest (4 when 7 is known) is left as it is, as a
-- lower rank put there on purpose. A spec never seen before: a spell set there in one rank only, the rank just below the
-- highest, is taken up; one in several ranks (downranking) left. /spellrank (asked by the player): every spell of the bars
-- to its highest rank, at once. Out of combat, the cursor left as it was.
---------------------------------------------------------------------------
local function Spec()
  local api = C_SpecializationInfo and C_SpecializationInfo.GetActiveSpecGroup
  local ok, group = pcall(function() return (api and api()) or (GetActiveTalentGroup and GetActiveTalentGroup()) end)
  return ok and type(group) == "number" and group or 1
end

-- The highest rank known of a spell, by its name (the game gives that one for a name)
local function Highest(name)
  local id
  if C_Spell and C_Spell.GetSpellInfo then
    local ok, info = pcall(C_Spell.GetSpellInfo, name)
    id = ok and type(info) == "table" and info.spellID or nil
  elseif GetSpellInfo then
    id = select(7, GetSpellInfo(name))
  end
  if type(id) ~= "number" or (issecretvalue and issecretvalue(id)) or not Known(id) then return nil end
  return id, Rank(id)
end

-- Where the highest ranks stood, per character (its GUID) and spec: { [guid] = { [spec] = { [name] = rank } } }
local function Store()
  local sv = ns.sv
  local guid = UnitGUID and UnitGUID("player")
  if type(sv) ~= "table" or type(guid) ~= "string" or (issecretvalue and issecretvalue(guid)) then return {} end
  if type(sv.rankMax) ~= "table" then sv.rankMax = {} end
  if type(sv.rankMax[guid]) ~= "table" then sv.rankMax[guid] = {} end
  return sv.rankMax[guid]
end

-- The spells of this spec's bars, as they are now: their highest ranks remembered
local function Remember()
  if not GetActionInfo then return end
  local spec = Spec()
  local store = Store()
  local mine = {}
  for slot = 1, MAX_SLOT do
    local kind, spell = GetActionInfo(slot)
    if kind == "spell" and spell then
      local name = GetSpellName(spell)
      if name then
        local _, top = Highest(name)
        if top then mine[name] = top end
      end
    end
  end
  store[spec] = mine
end
ns.SpellRanksRemember = Remember

-- Up to the highest rank: all = every spell (/spellrank), else those that were the highest when this spec was last seen
local function Upgrade(all)
  if not (GetActionInfo and PlaceAction and PickupSpell) or InCombatLockdown() then return false end
  if GetCursorInfo() then return false end
  local spec = Spec()
  local before = Store()[spec]
  local ranks = {} -- (a spell's ranks on these bars: several, a downrank set on purpose)
  local slots = {}
  for slot = 1, MAX_SLOT do
    local kind, spell = GetActionInfo(slot)
    if kind == "spell" and spell then
      local name, rank = GetSpellName(spell), Rank(spell)
      if name and rank then
        ranks[name] = ranks[name] or {}
        ranks[name][rank] = true
        slots[#slots + 1] = { slot = slot, spell = spell, name = name, rank = rank }
      end
    end
  end
  local changed = 0
  for _, x in ipairs(slots) do
    local top, topRank = Highest(x.name)
    if top and topRank and topRank > x.rank then
      local several = 0
      for _ in pairs(ranks[x.name]) do several = several + 1 end
      local was = before and before[x.name]
      -- (by itself, never more than one rank up: two or more below the highest, a rank kept on purpose)
      if all or (topRank - x.rank == 1 and ((was and was == x.rank) or (not was and several == 1))) then
        PickupSpell(top)
        PlaceAction(x.slot)
        ClearCursor()
        changed = changed + 1
      end
    end
  end
  return true, changed
end
ns.SpellRanksUpgrade = Upgrade

local specFrame = CreateFrame("Frame")
local pending -- (a spec change waiting for the fight's end)
local function SpecChanged()
  C_Timer.After(1, function() -- (the new spec's bars set first)
    if InCombatLockdown() then pending = true; specFrame:RegisterEvent("PLAYER_REGEN_ENABLED") return end
    if Upgrade(false) then Remember() end
  end)
end
specFrame:SetScript("OnEvent", function(self, event)
  if event == "PLAYER_REGEN_ENABLED" then
    self:UnregisterEvent("PLAYER_REGEN_ENABLED")
    if pending then pending = nil; SpecChanged() end
  elseif event == "PLAYER_ENTERING_WORLD" then
    self:UnregisterEvent("PLAYER_ENTERING_WORLD")
    C_Timer.After(3, function()
      if Store()[Spec()] then SpecChanged() else Remember() end -- (ranks learned on another spec: taken up)
    end)
  else
    SpecChanged()
  end
end)
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ACTIVE_TALENT_GROUP_CHANGED", "ACTIVE_PLAYER_SPECIALIZATION_CHANGED" }) do
  pcall(specFrame.RegisterEvent, specFrame, e)
end

SLASH_CLARASPELLRANK1 = "/spellrank"
SlashCmdList.CLARASPELLRANK = function()
  local ok, n = Upgrade(true)
  if ok then Remember() end
  if DEFAULT_CHAT_FRAME and ns.L then
    DEFAULT_CHAT_FRAME:AddMessage("|cffff7f00Clara|r " .. (ok and ns.L.SPELLRANK_DONE:format(n or 0) or ns.L.SPELLRANK_LATER))
  end
end

frame:SetScript("OnEvent", Run) -- (the fight over; the learned spells come from LearnedSpells.lua)
