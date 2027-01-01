local C_Timer = ClaraTimerProxy or C_Timer; -- Clara Combo Points - a quest's log, to send it as it is: from the quest accepted to the quest handed in, everything
-- that tells the state of the action bars, the spells and the fights is written down, each line with its time. Asked
-- by the user after the druid's Skyborne cat form quest (The Great Windborne Cat Spirit, 98404, at Moonglade): in a
-- fight there the bars stayed on their page, only the bar shown worked, the spell book hid most spells and the bags'
-- items could not be used. Written: the quest's own events; the fights; the forms; the bars' state (page, bonus bar,
-- override, vehicle, possess, temporary shapeshift); the player's buffs and debuffs coming and going; the spells cast;
-- the spell book's count of spells; the game's red error messages; an action the game refused to an addon (blocked or
-- forbidden, and which addon). Kept for the account (a reload, a logout: the log goes on). The quest handed in: a
-- window with the whole log selected, to copy (Ctrl+C) and paste. /cl quete shows it again at any time (also while
-- the quest is still on, or after it was abandoned), /cl quete off empties it.
local ADDON, ns = ...
local L = ns.L

local QUESTS = { [98404] = true } -- (the quests traced: The Great Windborne Cat Spirit)
local MAX_LINES = 4000

local issecret = issecretvalue or function() return false end
local function Show(v)
  if v == nil then return "nil" end
  if issecret(v) then return "(secret)" end
  return tostring(v)
end

local function Store()
  local sv = ns.sv
  if not sv then return nil end
  if type(sv.questTrace) ~= "table" then sv.questTrace = nil end
  return sv.questTrace
end

local function Stamp()
  local d = date and date("%H:%M:%S") or "?"
  local t = GetTime and GetTime() or 0
  return ("%s (%.1f)"):format(d, t)
end

local function Add(text)
  local trace = Store()
  if not trace or not trace.on then return end
  trace.lines = trace.lines or {}
  if #trace.lines >= MAX_LINES then
    if not trace.cut then trace.cut = true; trace.lines[#trace.lines + 1] = "... (the log is full: the rest left out)" end
    return
  end
  trace.lines[#trace.lines + 1] = Stamp() .. "  " .. text
end
ns.QuestTraceAdd = Add -- (for the tests)

local function Call(f, ...)
  if type(f) ~= "function" then return nil end
  local ok, a, b = pcall(f, ...)
  if ok then return a, b end
end

-- The bars' state, in one line
local function BarsState()
  return ("combat %s, form %s, stealth %s, page %s, bonus %s (has %s), override %s (index %s), vehicle %s (in %s), possess %s, temp shapeshift %s"):format(
    Show(Call(InCombatLockdown)), Show(Call(GetShapeshiftForm)), Show(Call(IsStealthed)), Show(Call(GetActionBarPage)),
    Show(Call(GetBonusBarOffset)), Show(Call(HasBonusActionBar)), Show(Call(HasOverrideActionBar)), Show(Call(GetOverrideBarIndex)),
    Show(Call(HasVehicleActionBar)), Show(Call(UnitInVehicle, "player")), Show(Call(IsPossessBarVisible)), Show(Call(HasTempShapeshiftActionBar)))
end

-- The spell book's lines and how many spells each holds
local function BookState()
  local book = C_SpellBook
  if not (book and book.GetNumSpellBookSkillLines and book.GetSpellBookSkillLineInfo) then return "spell book: ?" end
  local n = Call(book.GetNumSpellBookSkillLines)
  if type(n) ~= "number" or issecret(n) then return "spell book: " .. Show(n) end
  local parts = {}
  for i = 1, n do
    local info = Call(book.GetSpellBookSkillLineInfo, i)
    if type(info) == "table" then parts[#parts + 1] = ("%s %s"):format(Show(info.name), Show(info.numSpellBookItems)) end
  end
  return "spell book: " .. table.concat(parts, ", ")
end

-- The player's auras by instance: name and spell, to tell those coming and going
local auras = {}
local function AuraLabel(a)
  return ("%s (%s)%s"):format(Show(a.name), Show(a.spellId), (not issecret(a.isHarmful) and a.isHarmful) and " debuff" or "")
end
local function ReadAuras()
  local now = {}
  local get = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
  if not get then return now end
  for _, filter in ipairs({ "HELPFUL", "HARMFUL" }) do
    for i = 1, 80 do
      local a = Call(get, "player", i, filter)
      if type(a) ~= "table" then break end
      local id = a.auraInstanceID
      if id ~= nil and not issecret(id) then now[id] = AuraLabel(a) end
    end
  end
  return now
end
local function AurasChanged()
  local now = ReadAuras()
  for id, label in pairs(now) do if not auras[id] then Add("aura on: " .. label) end end
  for id, label in pairs(auras) do if not now[id] then Add("aura off: " .. label) end end
  auras = now
end

local function Start(questID, why)
  local sv = ns.sv
  if not sv then return end
  sv.questTrace = { on = true, quest = questID, lines = {} }
  local _, class = UnitClass("player")
  Add(("== log started (%s): quest %s, %s, %s level %s, Clara %s"):format(why, Show(questID), Show(UnitName("player")),
    Show(class), Show(UnitLevel("player")), Show(ns.VERSION)))
  Add(BarsState())
  Add(BookState())
  auras = ReadAuras()
  for _, label in pairs(auras) do Add("aura already on: " .. label) end
end

local function Text()
  local trace = Store()
  if not trace or not trace.lines or #trace.lines == 0 then return nil end
  return table.concat(trace.lines, "\n")
end
ns.QuestTraceText = Text -- (for the tests)

local function ShowLog()
  local text = Text()
  if not text then
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(L.QUEST_TRACE_EMPTY, 1, 0.82, 0) end
    return
  end
  if ns.ShowCopyText then ns:ShowCopyText(L.QUEST_TRACE_TITLE, L.QUEST_TRACE_HINT, text) end
end
ns.QuestTraceShow = ShowLog

function ns:QuestTraceCommand(arg)
  if arg == "off" then
    if self.sv then self.sv.questTrace = nil end
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(L.QUEST_TRACE_CLEARED, 1, 0.82, 0) end
    return
  end
  ShowLog()
end

local EVENTS = { "PLAYER_LOGIN", "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED", "PLAYER_REGEN_DISABLED",
  "PLAYER_REGEN_ENABLED", "UPDATE_SHAPESHIFT_FORM", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR",
  "UPDATE_OVERRIDE_ACTIONBAR", "UPDATE_VEHICLE_ACTIONBAR", "UPDATE_POSSESS_BAR", "UNIT_AURA", "UNIT_SPELLCAST_SUCCEEDED",
  "SPELLS_CHANGED", "UI_ERROR_MESSAGE", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN", "PLAYER_ENTERING_WORLD" }
local BAR_EVENTS = { UPDATE_SHAPESHIFT_FORM = true, ACTIONBAR_PAGE_CHANGED = true, UPDATE_BONUS_ACTIONBAR = true,
  UPDATE_OVERRIDE_ACTIONBAR = true, UPDATE_VEHICLE_ACTIONBAR = true, UPDATE_POSSESS_BAR = true }

local frame = CreateFrame("Frame")
for _, e in ipairs(EVENTS) do pcall(frame.RegisterEvent, frame, e) end
local function OnEvent(_, event, a, b, c)
  if event == "QUEST_ACCEPTED" then
    if not issecret(a) and QUESTS[a] then Start(a, "accepted") end
    return
  end
  local trace = Store()
  if event == "PLAYER_LOGIN" then
    -- (the quest already on and no log yet: started now)
    if not (trace and trace.on) and C_QuestLog and C_QuestLog.IsOnQuest then
      for id in pairs(QUESTS) do if Call(C_QuestLog.IsOnQuest, id) == true then Start(id, "on at login") break end end
    elseif trace and trace.on then
      auras = ReadAuras()
      Add("== login (a reload or a new session)")
    end
    return
  end
  if not (trace and trace.on) then return end
  if event == "QUEST_TURNED_IN" then
    if not issecret(a) and a == trace.quest then
      Add("== quest handed in: " .. Show(a))
      Add(BarsState())
      Add(BookState())
      trace.on = false
      C_Timer.After(0.5, ShowLog)
    end
  elseif event == "QUEST_REMOVED" then
    if not issecret(a) and a == trace.quest then Add("quest removed from the log (handed in or abandoned): " .. Show(a)) end
  elseif event == "PLAYER_REGEN_DISABLED" then
    Add("== fight starts: " .. BarsState())
  elseif event == "PLAYER_REGEN_ENABLED" then
    Add("== fight ends: " .. BarsState())
  elseif BAR_EVENTS[event] then
    Add(event .. ": " .. BarsState())
  elseif event == "UNIT_AURA" then
    if a == "player" then AurasChanged() end
  elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
    if a == "player" then
      local name = C_Spell and C_Spell.GetSpellName and Call(C_Spell.GetSpellName, c)
      Add(("spell cast: %s (%s)"):format(Show(name), Show(c)))
    end
  elseif event == "SPELLS_CHANGED" then
    Add(BookState())
  elseif event == "UI_ERROR_MESSAGE" then
    Add(("game error: %s (%s)"):format(Show(b), Show(a)))
  elseif event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
    Add(("%s: addon %s, %s"):format(event == "ADDON_ACTION_FORBIDDEN" and "FORBIDDEN" or "BLOCKED", Show(a), Show(b)))
  elseif event == "PLAYER_ENTERING_WORLD" then
    Add("entering the world: " .. BarsState())
  end
end
frame:SetScript("OnEvent", OnEvent)
ns.QuestTraceEvent = function(event, ...) OnEvent(frame, event, ...) end -- (for the tests)
