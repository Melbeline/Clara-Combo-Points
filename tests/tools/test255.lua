-- Clara's bank window (Modules/BankView) placed as Clara's quest log: a window of the game open (the mail, the
-- character's), the bank at its right, its top with theirs (the game's own gap); none: back at its own place; moved by
-- hand beside one: left there while it stays open (that place its own); the world map left out; Clara's quest log
-- (sans) at the bank's right in turn, and back when the bank closes.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
do local f = io.open(ADDON_DIR .. "/Modules/QuestLog/QuestLogWindow.lua", "rb")
  if not f then out("  ok   not in this version (Clara's own quest log: the sans version only (avec: ClassicUI's))"); out("0 failure(s)"); return 0 end
  f:close() end
do local f = io.open(ADDON_DIR .. "/Modules/BankView/BankView.lua", "rb")
  if not f then out("  ok   no bank window in this version"); out("0 failure(s)"); return 0 end
  f:close() end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
GetBuildInfo = function() return "1.60.1", "70938", "Nov 13 2026", 16001 end
-- (every other module off: only this one runs)
ClaraComboPointsDB = { qol = { nodesight = false, classicui = false, doesitdie = false, whatstraining = false,
  enhancedraidframes = false, names = false, lfgforever = false, buyemall = false, leatrix = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, mail = false, tullarange = false, tooltipanchor = false,
  prices = false, sniper = false, whocooldown = false, idtip = false, soloraidframe = false,
  enemycasts = false, fishing = false, unitscan = false, xptext = false } }

-- The game: its quest log (Elwynn open; Westfall folded by the game), the quest API, bindings, the micro button
local LOG = {
  { title = "Elwynn Forest", isHeader = true, headerSortKey = "elwynn" },
  { title = "Wolves Across the Border", questID = 100, level = 2, difficultyLevel = 2 },
  { title = "Kobold Camp Cleanup", questID = 101, level = 4, difficultyLevel = 4 },
  { title = "Westfall", isHeader = true, headerSortKey = "westfall", isCollapsed = true },
  { title = "The Defias Brotherhood", questID = 102, level = 14, difficultyLevel = 14 },
}
local expanded = {}
local function Visible()
  local list, skip = {}, false
  for _, e in ipairs(LOG) do
    if e.isHeader then skip = e.isCollapsed; list[#list + 1] = e elseif not skip then list[#list + 1] = e end
  end
  return list
end
function ExpandQuestHeader(i)
  local e = Visible()[i]
  if e and e.isHeader then e.isCollapsed = false; expanded[#expanded + 1] = e.title end
end
local selected, watched, complete = 0, {}, { [101] = true }
local abandonSet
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
    return copy
  end,
  GetSelectedQuest = function() return selected end,
  SetSelectedQuest = function(id) selected = id end,
  IsComplete = function(id) return complete[id] == true end,
  IsFailed = function() return false end,
  GetQuestWatchType = function(id) return watched[id] end,
  AddQuestWatch = function(id) watched[id] = 0 end,
  RemoveQuestWatch = function(id) watched[id] = nil end,
  IsPushableQuest = function(id) return id ~= 102 end,
  GetMaxNumQuestsCanAccept = function() return 20 end,
  GetQuestTagInfo = function() return nil end,
  SetAbandonQuest = function() abandonSet = selected end,
  GetAbandonQuestName = function()
    for _, e in ipairs(LOG) do if e.questID == selected then return e.title end end
  end,
  GetAbandonQuestItems = function() return {} end,
  IsUnitOnQuest = function(unit, id) return unit == "party1" and id == 100 end,
  GetRequiredMoney = function() return 0 end,
}
local TEXT = { [100] = { "Wolves have been seen across the border.", "Kill 8 Prowlers." },
  [101] = { "Kobolds infest the camp.", "Kill 10 Kobold Vermin." }, [102] = { "Find the Defias.", "Report to Gryan." } }
local function IndexQuest(index) local e = Visible()[index] return e and e.questID end
function GetQuestLogQuestText(index) local t = TEXT[IndexQuest(index)] or {} return t[1], t[2] end
function GetNumQuestLeaderBoards(index) return IndexQuest(index) and 1 or 0 end
function GetQuestLogLeaderBoard(i, index)
  local id = IndexQuest(index)
  if id == 101 then return "Kobold Vermin slain: 10/10", "monster", true end
  return "Prowler slain: 3/8", "monster", false
end
function GetQuestLogTimeLeft() return nil end
function GetNumQuestLogChoices(id) return id == 100 and 2 or 0 end
function GetNumQuestLogRewards(id) return id == 100 and 1 or 0 end
function GetQuestLogRewardMoney(id) return id == 100 and 125 or 0 end
function GetQuestLogRewardXP(id) return id == 100 and 450 or 0 end
function GetQuestLogChoiceInfo(i) return ({ "Worn Leather Gloves", "Worn Mail Gloves" })[i], 132952, 1, 1, true, 2000 + i end
function GetQuestLogRewardInfo(i) return "Minor Healing Potion", 134829, 3, 1, true, 118 end
function GetQuestLink(id) return "|Hquest:" .. id .. "|h[quest]|h" end
function SecondsToTime(s) return s .. " sec" end
function BreakUpLargeNumbers(n) return tostring(n) end
function IsModifiedClick() return false end
function IsModifierKeyDown() return M.shift == true end
function GetNumSubgroupMembers() return S.group == "party" and 1 or 0 end
local cvars = { showQuestLevel = "0" }
function GetCVarBool(name) return cvars[name] == "1" end
function issecurevariable() return true end
UIErrorsFrame = { messages = {} }
function UIErrorsFrame:AddMessage(text) table.insert(self.messages, text) end
ERR_NOT_IN_COMBAT = "You can't do that while in combat"
StaticPopupDialogs.ABANDON_QUEST = { text = "Abandon \"%s\"?", button1 = "Yes", button2 = "No" }
StaticPopupDialogs.ABANDON_QUEST_WITH_ITEMS = { text = "Abandon \"%s\"? %s", button1 = "Yes", button2 = "No" }
-- the override bindings set (key -> button name), and how many times
local overrides, overrideSets = {}, 0
function SetOverrideBindingClick(owner, priority, key, name)
  assert(not S.inCombat, "override binding in combat")
  overrides[key] = name
  overrideSets = overrideSets + 1
end
function ClearOverrideBindings() assert(not S.inCombat, "override binding in combat") overrides = {} end
S.bindings = { TOGGLEQUESTLOG = "L" }
-- the micro button (bottom right), the minimap's zone text (the map's own button), the map
QuestLogMicroButton = CreateFrame("Button", "QuestLogMicroButton", UIParent)
QuestLogMicroButton:SetSize(24, 32)
QuestLogMicroButton:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 900, 4)
QuestLogMicroButton.tooltipText = "Quest Log (L)"
local microClicks = 0
QuestLogMicroButton:SetScript("OnClick", function() microClicks = microClicks + 1 end)
MinimapCluster = CreateFrame("Frame", "MinimapCluster", UIParent)
MinimapCluster.ZoneTextButton = CreateFrame("Button", nil, MinimapCluster)
WorldMapFrame = CreateFrame("Frame", "WorldMapFrame", UIParent); WorldMapFrame:Hide()
QuestMapFrame = CreateFrame("Frame", "QuestMapFrame", WorldMapFrame)
EditModeManagerFrame = CreateFrame("Frame", "EditModeManagerFrame", UIParent); EditModeManagerFrame:Hide()

-- the game's panel manager, as it lays its windows out: the first at the left (16, -116), the next beside it
local slots = {}
function GetUIPanel(key) return slots[key] end
local function Layout()
  local x = 16
  for _, key in ipairs({ "left", "center" }) do
    local p = slots[key]
    if p then
      if key == "center" then x = x + 32 end
      p:ClearAllPoints(); p:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, -116)
      x = x + p:GetWidth()
    end
  end
end
function ShowUIPanel(f)
  if slots.left ~= f and slots.center ~= f then
    if not slots.left then slots.left = f else slots.center = f end
  end
  f:Show(); Layout()
end
function HideUIPanel(f)
  for k, v in pairs(slots) do if v == f then slots[k] = nil end end
  if not slots.left and slots.center then slots.left, slots.center = slots.center, nil end
  f:Hide(); Layout()
end
local function Panel(name, w, h)
  local f = CreateFrame("Frame", name, UIParent); f:SetSize(w, h); f:Hide(); return f
end
MailFrame = Panel("MailFrame", 338, 424)
CommunitiesFrame = Panel("CommunitiesFrame", 814, 426)
CharacterFrame = Panel("CharacterFrame", 338, 424)

StoreMicroButton = CreateFrame("Button", "StoreMicroButton", UIParent)
ClaraCraftDB = { chars = {} }
S.class = "ROGUE"; S.locale = "enUS"
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
local function Run() while M.timers and #M.timers > 0 do M.RunTimer() end end
local Q = ns.QuestLogPrivate
local function F() return _G.ClaraQuestLogFrame end
local function Plain(t) return ((t or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

local function Pos()
  local p, rel, rp, x, y = F():GetPoint(1)
  return x, y, p, rel, rp
end
local function Near(a, b) return a and b and math.abs(a - b) < 0.6 end

local function BankPos()
  local p, rel, rp, x, y = ClaraBankFrame:GetPoint(1)
  return x, y
end
if not ns.BankViewToggle then out("(no bank view)"); out("0 failure(s)"); return end

out("== the bank alone: at its own place (16, -116)")
ns.BankViewToggle()
local bx, by = BankPos()
check(ClaraBankFrame:IsShown() and Near(bx, 16) and Near(by, -116), "at its place: " .. tostring(bx) .. ", " .. tostring(by))
out("== the quest log opened: at the bank's right, its top as beside the game's windows")
Q.Show()
local x, y = Pos()
local bw = ClaraBankFrame:GetWidth()
check(Near(x, 16 + bw + 24) and Near(y, -116 + 12), "beside the bank: " .. tostring(x) .. ", " .. tostring(y))
check(Q.QL.Beside() == ClaraBankFrame, "the log beside the bank")

out("== the mail opened: the bank at its right (the game's gap), the log at the bank's right")
ShowUIPanel(MailFrame)
bx, by = BankPos()
check(Near(bx, 16 + 338 + 32) and Near(by, -116), "the bank beside the mail: " .. tostring(bx) .. ", " .. tostring(by))
check(ns.BankViewBeside() == MailFrame, "beside the mail")
x, y = Pos()
check(Near(x, 16 + 338 + 32 + bw + 24) and Near(y, -116 + 12), "the log beside the bank: " .. tostring(x) .. ", " .. tostring(y))

out("== two windows of the game: the bank beside the rightmost")
ShowUIPanel(CharacterFrame)
bx = BankPos()
check(Near(bx, 16 + 338 + 32 + 338 + 32), "beside the character's window: " .. tostring(bx))
x = Pos()
check(Near(x, bx + bw + 24), "the log after it: " .. tostring(x))
HideUIPanel(CharacterFrame)
bx = BankPos()
check(Near(bx, 16 + 338 + 32), "back beside the mail: " .. tostring(bx))

out("== the mail closed: the bank home, the log beside it")
HideUIPanel(MailFrame)
Run()
bx, by = BankPos()
check(Near(bx, 16) and Near(by, -116) and ns.BankViewBeside() == nil, "the bank home: " .. tostring(bx))
x = Pos()
check(Near(x, 16 + bw + 24), "the log beside the bank: " .. tostring(x))

out("== the bank closed: the log back home")
ClaraBankFrame:Hide()
Run()
x, y = Pos()
check(Near(x, 20) and Near(y, -104), "the log home: " .. tostring(x) .. ", " .. tostring(y))

out("== opened with the mail already open: beside it at once")
ShowUIPanel(MailFrame)
ns.BankViewToggle()
bx = BankPos()
check(Near(bx, 16 + 338 + 32), "beside the mail at once: " .. tostring(bx))

out("== moved by hand beside the mail: left there while it stays open, that place its own")
ClaraBankFrame:ClearAllPoints(); ClaraBankFrame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 500, -200)
ClaraBankFrame:GetScript("OnDragStop")(ClaraBankFrame)
bx, by = BankPos()
check(Near(bx, 500) and Near(by, -200), "dropped there: " .. tostring(bx) .. ", " .. tostring(by))
ns.BankViewPlace()
bx = BankPos()
check(Near(bx, 500), "the mail still open: left there: " .. tostring(bx))
HideUIPanel(MailFrame)
Run()
bx, by = BankPos()
check(Near(bx, 500) and Near(by, -200), "the mail closed: that place its own: " .. tostring(bx) .. ", " .. tostring(by))
check(ns.sv.bankViewPos and ns.sv.bankViewPos[1] == 500, "kept")
ns.sv.bankViewPos = nil

out("== the world map left out")
WorldMapFrame:Show(); slots.left = WorldMapFrame
ns.BankViewPlace()
bx = BankPos()
check(Near(bx, 16), "the map open: the bank at its own place: " .. tostring(bx))
slots.left = nil; WorldMapFrame:Hide()
ClaraBankFrame:Hide(); Q.Hide()

out("")
out(fails .. " failure(s)")
