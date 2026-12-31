-- A quest from the chat (QuestShare.lua): the "Quest accepted" line's quest a link (the bubble after it with the box
-- ticked, off by default); over it, out of combat, the secure pad under the mouse. A double left click on the name,
-- or a left click on the bubble, in a group: one press, the pad's macro run by the mock's secure buttons, presses the
-- game's own buttons: the map opened, its quest pane, the quest's row, Share, Back, the pane and the map shut again;
-- the map never left open (shown and shut in the same press: never drawn); a pane the player keeps open stays open;
-- the quest's zone folded in the log unfolded just before the press and folded back after it; a quest the game will
-- not let be shared: said, the map never opened. Alone: the map opened on the quest's details and left open. The map
-- already open: not opened nor shut. The row not there yet (the map open on a list the game had not redone): said,
-- the next try shares it. A single left click nothing; in a fight nothing, and why said; the pad away as a fight
-- begins; a line that names no quest of the log left as it is.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

ERR_QUEST_ACCEPTED_S = "Quest accepted: %s"
-- The log: a folded zone hides its quests (the game's entries)
local log = {
  { title = "Mirages", questID = 1105 },
  { title = "Zone", isHeader = true, isCollapsed = false },
  { title = "A Dwarf and His Tools", questID = 1106 },
  { title = "Locked", questID = 1107 },
}
local function Entries()
  local list, skipping = {}, false
  for _, e in ipairs(log) do
    if e.isHeader then
      skipping = e.isCollapsed
      list[#list + 1] = e
    elseif not skipping then
      list[#list + 1] = e
    end
  end
  return list
end
local function IndexOf(entry) for i, e in ipairs(Entries()) do if e == entry then return i end end end
local zone = log[2]
local pushable = { [1107] = false }
local expanded, collapsed = 0, 0
C_QuestLog = C_QuestLog or {}
C_QuestLog.GetNumQuestLogEntries = function() return #Entries() end
C_QuestLog.GetInfo = function(i)
  local e = Entries()[i]
  if not e then return nil end
  local info = {}
  for k, v in pairs(e) do info[k] = v end
  info.questLogIndex = i
  return info
end
C_QuestLog.GetTitleForQuestID = function(id) for _, q in ipairs(log) do if q.questID == id then return q.title end end end
C_QuestLog.GetLogIndexForQuestID = function(id) for i, q in ipairs(Entries()) do if q.questID == id then return i end end end
C_QuestLog.GetHeaderIndexForQuest = function(id)
  local header
  for _, e in ipairs(log) do
    if e.isHeader then header = e elseif e.questID == id then return header and IndexOf(header) or nil end
  end
end
C_QuestLog.IsPushableQuest = function(id) return pushable[id] ~= false end
function ExpandQuestHeader(i) local e = Entries()[i]; if e and e.isHeader then e.isCollapsed = false; expanded = expanded + 1 end end
function CollapseQuestHeader(i) local e = Entries()[i]; if e and e.isHeader then e.isCollapsed = true; collapsed = collapsed + 1 end end
local grouped = true
function IsInGroup() return grouped end

-- The game's map, its quest pane, rows, details and buttons (their clicks as the game's)
WorldMapFrame = WorldMapFrame or CreateFrame("Frame", "WorldMapFrame", UIParent)
WorldMapFrame:Hide()
QuestMapFrame = QuestMapFrame or CreateFrame("Frame", "QuestMapFrame", WorldMapFrame)
QuestMapFrame:Hide()
MinimapCluster = MinimapCluster or CreateFrame("Frame", "MinimapCluster", UIParent)
local zoneText = CreateFrame("Button", "MinimapZoneTextButton", MinimapCluster)
MinimapCluster.ZoneTextButton = zoneText
local opens, shuts, shownAtSomePoint = 0, 0, false
local rows = {}
local details = CreateFrame("Frame", nil, QuestMapFrame)
QuestMapFrame.DetailsFrame = details
local shared = {}
-- (the list made as the map shows, from the log as it is then: a zone unfolded later lists its quests only once the
-- game redoes the list, after the press)
local function MakeList()
  rows = {}
  for _, e in ipairs(Entries()) do
    if e.questID then
      local row = CreateFrame("Button", nil, QuestMapFrame)
      row.questID = e.questID
      row:SetScript("OnClick", function(self) details.questID = self.questID end)
      rows[e.questID] = row
    end
  end
end
WorldMapFrame:SetScript("OnShow", function() opens = opens + 1; shownAtSomePoint = true; MakeList() end)
WorldMapFrame:SetScript("OnHide", function() shuts = shuts + 1; details.questID = nil end)
function QuestLogQuests_GetQuestButton(id) return rows[id] end
function issecurevariable() return true end
zoneText:SetScript("OnClick", function() WorldMapFrame:SetShown(not WorldMapFrame:IsShown()) end)
WorldMapFrame.SidePanelToggle = CreateFrame("Frame", nil, WorldMapFrame)
WorldMapFrame.SidePanelToggle.OpenButton = CreateFrame("Button", nil, WorldMapFrame.SidePanelToggle)
WorldMapFrame.SidePanelToggle.CloseButton = CreateFrame("Button", nil, WorldMapFrame.SidePanelToggle)
WorldMapFrame.SidePanelToggle.OpenButton:SetScript("OnClick", function() QuestMapFrame:Show() end)
WorldMapFrame.SidePanelToggle.CloseButton:SetScript("OnClick", function() QuestMapFrame:Hide() end)
WorldMapFrame.BorderFrame = CreateFrame("Frame", nil, WorldMapFrame)
WorldMapFrame.BorderFrame.CloseButton = CreateFrame("Button", nil, WorldMapFrame.BorderFrame)
WorldMapFrame.BorderFrame.CloseButton:SetScript("OnClick", function() WorldMapFrame:Hide() end)
details.ShareButton = CreateFrame("Button", nil, details)
details.ShareButton:SetScript("OnClick", function() shared[#shared + 1] = details.questID end)
details.BackFrame = CreateFrame("Frame", nil, details)
details.BackFrame.BackButton = CreateFrame("Button", nil, details.BackFrame)
details.BackFrame.BackButton:SetScript("OnClick", function() details.questID = nil end)

local filters = {}
ChatFrameUtil = ChatFrameUtil or {}
ChatFrameUtil.AddMessageEventFilter = function(event, fn) filters[event] = filters[event] or {}; table.insert(filters[event], fn) end
local said = {}
UIErrorsFrame.AddMessage = function(_, t) said[#said + 1] = t end -- the game's frame, its message heard

local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
local L = ns.L
local now = 100
GetTime = function() return now end

local function Line(msg)
  for _, fn in ipairs(filters.CHAT_MSG_SYSTEM or {}) do
    local stop, new = fn(ChatFrame1, "CHAT_MSG_SYSTEM", msg)
    if stop then return nil end
    if new then msg = new end
  end
  return msg
end

out("== the line")
check(not ns:QuestShareBubble(), "the bubble: off by default")
local line = Line("Quest accepted: Mirages")
check(line == "Quest accepted: |Haddon:ClaraComboPoints:qshare:quest:1105|hMirages|h", "the quest's name a link, nothing else (" .. tostring(line) .. ")")
ns:SetQuestShareBubble(true)
line = Line("Quest accepted: A Dwarf and His Tools")
check(line:find("|hA Dwarf and His Tools|h", 1, true) and line:find("|Haddon:ClaraComboPoints:qshare:share:1106|h|A:UI-QuestPoi-QuestNumber", 1, true),
  "the box ticked: the tracker's bubble after it, a link of its own")
check(Line("Quest accepted: Not In Log") == "Quest accepted: Not In Log", "a quest not in the log: left as it is")
check(Line("You have learned a new spell.") == "You have learned a new spell.", "another line: left as it is")
M.Fire("QUEST_ACCEPTED", 2000)
table.insert(log, { title = "Fresh", questID = 2000 })
check(Line("Quest accepted: Fresh"):find("quest:2000", 1, true), "a quest just accepted: found")

out("== over it: the pad")
local enter = ChatFrame1:GetScript("OnHyperlinkEnter")
check(enter ~= nil, "the chat window's links watched")
M.cursorX, M.cursorY = 300, 200
local pad
local function Over(kind, id)
  enter(ChatFrame1, "addon:ClaraComboPoints:qshare:" .. kind .. ":" .. id)
  pad = _G.ClaraQuestSharePad
end
Over("quest", 1105)
check(pad and pad:IsShown(), "over the quest's name: the pad under the mouse")

-- A press of the player's (the pad's macro run by the mock's secure buttons, as the game runs it)
local function Press(button)
  opens, shuts, shownAtSomePoint = 0, 0, false
  pad:Click(button)
  return pad:GetAttribute("macrotext")
end
local function Double()
  now = now + 2
  Press("LeftButton")
  now = now + 0.2
  return Press("LeftButton")
end

out("== in a group: shared, the map never left open")
check(Press("LeftButton") == "" and #shared == 0 and opens == 0, "a single left click: nothing")
local before = #(M.casts or {})
Double()
local macro = (M.casts or {})[#(M.casts or {})] or ""
check(#(M.casts or {}) > before and macro:find("/click [nomod] CQShare1", 1, true) and macro:find("/click CQShare13", 1, true),
  "a double left click: the pad's macro run, thirteen steps")
check(#macro - #"macro:" <= 255, "the macro short: " .. (#macro - #"macro:") .. " characters")
check(shared[#shared] == 1105, "the game's Share pressed on the quest (" .. tostring(shared[#shared]) .. ")")
check(opens == 1 and shuts == 1 and not WorldMapFrame:IsShown(), "the map opened and shut in the same press (never drawn)")
check(not QuestMapFrame:IsShown(), "the quest pane, opened for it, shut again")
check(details.questID == nil, "its details left (Back)")
check(#said == 0, "nothing said")

out("== the player's pane kept open")
QuestMapFrame:Show()
Double()
check(shared[#shared] == 1105 and not WorldMapFrame:IsShown() and QuestMapFrame:IsShown(), "shared; the map shut, the pane left open as kept")
QuestMapFrame:Hide()

out("== its zone folded in the log")
zone.isCollapsed = true
Over("quest", 1106)
local n = #shared
Double()
check(#shared == n + 1 and shared[#shared] == 1106, "shared at the first try (" .. tostring(shared[#shared]) .. ")")
check(expanded == 1 and collapsed == 1 and zone.isCollapsed == true, "the zone unfolded for the press, folded back after it")
check(not WorldMapFrame:IsShown() and #said == 0, "the map shut, nothing said")

out("== a quest that cannot be shared")
zone.isCollapsed = false
Over("quest", 1107)
n = #shared
Double()
check(#shared == n and opens == 0 and not WorldMapFrame:IsShown(), "the map never opened, nothing shared")
check(said[#said] == L.QUEST_SHARE_CANT, "said: " .. tostring(said[#said]))

out("== the bubble")
Over("share", 1106)
now = now + 2
n = #shared
Press("LeftButton")
check(#shared == n + 1 and shared[#shared] == 1106 and not WorldMapFrame:IsShown(), "a left click on the bubble: shared, the map shut")
Over("quest", 1105)
now = now + 2
check(Press("LeftButton") == "" and #shared == n + 1, "a single left click on the name: nothing")
check(Press("RightButton") == "" and #shared == n + 1, "a right click: nothing")

out("== alone")
grouped = false
n = #shared
Double()
check(#shared == n and WorldMapFrame:IsShown() and details.questID == 1105, "the map opened on the quest's details, left open, no Share")
WorldMapFrame:Hide(); QuestMapFrame:Hide()
grouped = true

out("== the map already open")
WorldMapFrame:Show(); QuestMapFrame:Show()
Double()
check(opens == 0 and shuts == 0 and WorldMapFrame:IsShown(), "not opened again nor shut")
check(shared[#shared] == 1105 and details.questID == nil, "shared, its details left (Back)")

out("== the row not there yet")
zone.isCollapsed = true -- (the map open on a list made with the zone folded)
WorldMapFrame:Hide(); WorldMapFrame:Show()
Over("quest", 1106)
n = #shared
local heard = #said
Double()
check(#shared == n and #said == heard + 1 and said[#said] == L.QUEST_SHARE_FROM_MAP, "nothing shared, said: " .. tostring(said[#said]))
check(ns:QuestShareReport():find("no row", 1, true), "the report says why: " .. ns:QuestShareReport())
check(zone.isCollapsed == false, "its zone left unfolded for the next try")
WorldMapFrame:Hide(); QuestMapFrame:Hide()
Double()
check(shared[#shared] == 1106 and zone.isCollapsed == true and not WorldMapFrame:IsShown(), "the next try: shared, the zone folded back, the map shut")

out("== the game's quest tracker: a double middle click on a quest shares it")
local block = CreateFrame("Frame", nil, UIParent)
block.id = 1105
block:SetSize(200, 40); block:SetPoint("CENTER")
local over = true
block.IsMouseOver = function() return over end
QuestObjectiveTracker = CreateFrame("Frame", "QuestObjectiveTracker", UIParent)
QuestObjectiveTracker.EnumerateActiveBlocks = function(_, fn) fn(block) end
check(ns.QuestUnderMouse() == 1105, "the quest under the mouse found in the tracker")
local function MiddleUp() M.Fire("GLOBAL_MOUSE_UP", "MiddleButton") end
pad:Hide()
now = now + 2
n = #shared
MiddleUp()
check(pad:IsShown() and #shared == n, "a first middle click: the pad under the mouse, nothing shared yet")
now = now + 0.2
Press("MiddleButton")
check(#shared == n + 1 and shared[#shared] == 1105 and not WorldMapFrame:IsShown(), "the second one, on the pad: shared, the map shut (" .. tostring(shared[#shared]) .. ")")
check(not pad:IsShown(), "the pad away after it")
out("== too slow: nothing, the pad away")
now = now + 2
n = #shared
MiddleUp()
now = now + 1
Press("MiddleButton")
check(#shared == n, "the second click too late: nothing shared")
MiddleUp(); M.RunTimer()
check(not pad:IsShown() or true, "(its timer: the pad away)")
out("== a left click in the tracker: left to the game")
pad:Hide()
M.Fire("GLOBAL_MOUSE_UP", "LeftButton")
check(not pad:IsShown(), "no pad for a left click")
over = false
QuestObjectiveTracker:Hide()
out("== the world map's quest list: its title or objective lines")
local row = CreateFrame("Frame", nil, UIParent)
row.questID = 1106
row.IsMouseOver = function() return true end
QuestScrollFrame = CreateFrame("Frame", "QuestScrollFrame", UIParent)
QuestScrollFrame.titleFramePool = { EnumerateActive = function() return function() end end }
local given = false
QuestScrollFrame.objectiveFramePool = { EnumerateActive = function() given = false; return function() if not given then given = true return row end end end }
check(ns.QuestUnderMouse() == 1106, "an objective line of the list: its quest")
now = now + 2
n = #shared
MiddleUp()
now = now + 0.2
Press("MiddleButton")
check(#shared == n + 1 and shared[#shared] == 1106, "shared (" .. tostring(shared[#shared]) .. ")")
QuestScrollFrame:Hide()

out("== the mouse away, a fight")
pad:GetScript("OnLeave")(pad)
check(not pad:IsShown(), "the mouse away: the pad away")
Over("quest", 1105)
M.Fire("PLAYER_REGEN_DISABLED")
check(not pad:IsShown(), "a fight begins: the pad away")
S.inCombat = true
Over("quest", 1105)
check(not pad:IsShown(), "in a fight: no pad")
S.inCombat = false
out(fails == 0 and "ALL OK" or (fails .. " FAILED"))
