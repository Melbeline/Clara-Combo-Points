-- The quest log's zones in alphabetical order (Clara's own quest log in the sans version, ClassicUI's in avec, the
-- standalone ClassicQuestLog): the game's headers in any order (it moves them as quests come and go, an abandon among
-- them) listed by name, accents and capitals not counted; a zone's quests in the game's order (by level); quests under
-- no zone first; a zone the game folded opened and in its place; the order the same after the game reorders its log
-- (a quest abandoned); a zone folded in our list still in its place.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
GetBuildInfo = function() return "1.60.1", "71427", "Dec 14 2026", 16001 end
local standalone = io.open(ADDON_DIR .. "/ClassicQuestLog.toc", "rb")
if standalone then standalone:close() end

-- The game's log, its headers in the game's own order
local LOG = {
  { title = "A Loose Quest", questID = 1, level = 10 },
  { title = "Tanaris", isHeader = true },
  { title = "Wastewander Justice", questID = 10, level = 43 },
  { title = "Azshara", isHeader = true },
  { title = "Making Contact", questID = 20, level = 51 },
  { title = "Preserving Eldarath", questID = 21, level = 52 },
  { title = "Reclaiming Ravencrest", questID = 22, level = 55 },
  { title = "Ironforge", isHeader = true, isCollapsed = true },
  { title = "Seeing What Happens", questID = 30, level = 50 },
  { title = "Arcane Runes", questID = 31, level = 52 },
  { title = "les Tarides", isHeader = true },
  { title = "Pas de quartier", questID = 40, level = 20 },
  { title = "The Hinterlands", isHeader = true },
  { title = "Skulk Rock Clean-up", questID = 50, level = 45 },
  { title = "Île Fictive", isHeader = true },
  { title = "Une quête", questID = 60, level = 30 },
  { title = "Alcaz Prison", isHeader = true },
  { title = "A Bit of Wet Work", questID = 70, level = 53 },
}
local function Visible()
  local list, skip = {}, false
  for _, e in ipairs(LOG) do
    if e.isHeader then skip = e.isCollapsed; list[#list + 1] = e elseif not skip then list[#list + 1] = e end
  end
  return list
end
local expanded = {}
function ExpandQuestHeader(i)
  local e = Visible()[i]
  if e and e.isHeader then e.isCollapsed = false; expanded[#expanded + 1] = e.title end
end
local selected = 0
C_QuestLog = {
  GetNumQuestLogEntries = function()
    local n = 0
    for _, e in ipairs(LOG) do if not e.isHeader then n = n + 1 end end
    return #Visible(), n
  end,
  GetInfo = function(i)
    local e = Visible()[i]
    if not e then return nil end
    local copy = {}
    for k, v in pairs(e) do copy[k] = v end
    copy.questLogIndex = i
    copy.difficultyLevel = e.level
    return copy
  end,
  GetSelectedQuest = function() return selected end,
  SetSelectedQuest = function(id) selected = id end,
  IsComplete = function() return false end,
  IsFailed = function() return false end,
  GetQuestWatchType = function() return nil end,
  IsPushableQuest = function() return true end,
  GetMaxNumQuestsCanAccept = function() return 40 end,
  GetQuestTagInfo = function() return nil end,
  GetRequiredMoney = function() return 0 end,
}
function GetQuestLogQuestText() return "", "" end
function GetNumQuestLeaderBoards() return 0 end
function GetQuestLogTimeLeft() return nil end
function GetNumQuestLogChoices() return 0 end
function GetNumQuestLogRewards() return 0 end
function GetQuestLogRewardMoney() return 0 end
function GetQuestLogRewardXP() return 0 end
function IsModifiedClick() return false end
function issecurevariable() return true end
QuestLogMicroButton = CreateFrame("Button", "QuestLogMicroButton", UIParent)
QuestLogMicroButton:SetSize(24, 32)
QuestLogMicroButton:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 900, 4)
MinimapCluster = MinimapCluster or CreateFrame("Frame", "MinimapCluster", UIParent)
MinimapCluster.ZoneTextButton = MinimapCluster.ZoneTextButton or CreateFrame("Button", nil, MinimapCluster)
WorldMapFrame = WorldMapFrame or CreateFrame("Frame", "WorldMapFrame", UIParent); WorldMapFrame:Hide()
QuestMapFrame = QuestMapFrame or CreateFrame("Frame", "QuestMapFrame", WorldMapFrame)

S.class = "ROGUE"; S.locale = "enUS"
local ns = {}
if standalone then
  M.LoadAddonAs(ADDON_DIR, "ClassicQuestLog.toc", "ClassicQuestLog", ns)
  M.Fire("ADDON_LOADED", "ClassicQuestLog")
else
  M.LoadAddon(ADDON_DIR, ns)
  M.Fire("ADDON_LOADED", "ClaraComboPoints")
end
M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
local QL = (standalone and ns.QL) or (ns.QuestLogPrivate and ns.QuestLogPrivate.QL)
  or (ns.ClassicUIPrivate and ns.ClassicUIPrivate.QL)
if not QL then
  out("  ok   not in this version (no quest log of Clara's: Light)")
  out("0 failure(s)")
  return 0
end
out("== " .. (standalone and "ClassicQuestLog" or ns.QuestLogPrivate and "Clara's own quest log" or "ClassicUI's quest log"))

local function Titles()
  local t = {}
  for _, info in ipairs(QL.CollectEntries()) do t[#t + 1] = info.title end
  return table.concat(t, " | ")
end
local function Find(title)
  for _, info in ipairs(QL.CollectEntries()) do if info.title == title then return info end end
end

out("== the game's headers in its own order")
local want = "A Loose Quest | Alcaz Prison | A Bit of Wet Work | Azshara | Making Contact | Preserving Eldarath | "
  .. "Reclaiming Ravencrest | Île Fictive | Une quête | Ironforge | Seeing What Happens | Arcane Runes | les Tarides | "
  .. "Pas de quartier | Tanaris | Wastewander Justice | The Hinterlands | Skulk Rock Clean-up"
local got = Titles()
check(got == want, "zones by name, accents and capitals not counted; a zone's quests in the game's order; the loose quest first\n         " .. got)
check(expanded[1] == "Ironforge", "the zone the game folded: opened, its quests listed")

out("== a quest abandoned: the game reorders its headers")
table.remove(LOG, 6) -- (Preserving Eldarath)
local tanaris = table.remove(LOG, 2); local wet = table.remove(LOG, 2)
table.insert(LOG, tanaris); table.insert(LOG, wet)
local k = #LOG - 3
local alcaz = table.remove(LOG, k); local bit = table.remove(LOG, k)
table.insert(LOG, 2, bit); table.insert(LOG, 2, alcaz)
got = Titles()
check(got == want:gsub("Preserving Eldarath | ", ""), "the same order, the abandoned quest gone\n         " .. got)

out("== a zone folded in our list")
QL.ToggleHeader(Find("Azshara"))
got = Titles()
check(got:find("Alcaz Prison | A Bit of Wet Work | Azshara | Île Fictive", 1, true) ~= nil, "Azshara in its place, its quests hidden\n         " .. got)
QL.ToggleHeader(Find("Azshara"))
check(Titles() == want:gsub("Preserving Eldarath | ", ""), "opened again: as before")
out(fails .. " failure(s)")
