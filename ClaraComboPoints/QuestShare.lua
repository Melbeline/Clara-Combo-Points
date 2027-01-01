local C_Timer = ClaraTimerProxy or C_Timer; -- Clara Combo Points - a quest from the chat. Its "Quest accepted: <quest>" line: a double left click on the quest's
-- name shares it with the group, the world map never seen; alone (nothing to share), it opens the map on that quest
-- (its details, as a click on it in the map's quest list shows them). With the box ticked (off by default; Clara's
-- page), the quest tracker's bubble (its "..." in progress mark) ends the line, and a left click on it does the same.
-- The game lets no addon share a quest (QuestLogPushQuest is protected) nor show a quest's details for the player's
-- Share to work (its Share reads the details' quest): as the quest log's own Share (QuestLogCore), a secure pad presses
-- the game's own buttons for the player. Over a quest of these lines, out of combat, an unseen pad takes the place
-- under the mouse; its click runs, in one press, in one script run: the map opened (if shut), its quest pane and the
-- quest's header, the quest's row (its details shown) and, in a group, the game's Share, then its Back, the pane shut
-- again if this press opened it and the map too, by its own close button. All before the screen is drawn again: the
-- map, and the icons other addons put on it (Questie, ForeverRecipes...), never seen nor clickable. A map the player
-- had open stays open. The quest's zone folded in the log: unfolded just before the press (the map lists its quests
-- as it opens) and folded back after it. A quest the game will not let be shared: said, nothing opened. The quest's
-- row not there (the map was open on a list the game had not redone yet): a line asks for the click again. In a
-- fight, a line says why nothing happens.
-- The same share from the game's quest tracker and the world map's quest list: a double middle click on a quest (its
-- title or its objectives). The first middle click on it puts the pad under the mouse, for the second one.

local ADDON, ns = ...
local L = ns.L

local LINK = "addon:" .. ADDON .. ":qshare:" -- addon:ClaraComboPoints:qshare:<quest|share>:<questID>
local DOUBLE = 0.5 -- two left clicks this close: a double one
-- The tracker's bubble: its round mark, its "..." over it (Blizzard_POIButton: a quest in progress)
local BUBBLE = "|A:UI-QuestPoi-QuestNumber:18:18|a|A:Quest-In-Progress-Icon-yellow:12:12:-15:0|a"

function ns:QuestShareBubble() return self.sv ~= nil and self.sv.questShareBubble == true end
function ns:SetQuestShareBubble(on)
  if not self.sv then return end
  self.sv.questShareBubble = on and true or nil
end

local function Say(text, r, g, b)
  if text and UIErrorsFrame then UIErrorsFrame:AddMessage(text, r or 1, g or 0.1, b or 0.1) end
end

---------------------------------------------------------------------------
-- The game's Share pressed for the player (QuestLogCore's own sequence, for any quest of the log)
---------------------------------------------------------------------------
-- (the steps' names short: the pad's macro stays well under a macro's length)
local STEPS = { "Open", "AimPane", "Pane", "AimHeader", "Header", "AimRow", "Row", "Share", "Back", "AimShut", "Shut",
  "AimClose", "Close" }
local AIMED = { "Pane", "Header", "Row", "Share", "Back", "Shut", "Close" }
local proxies, macro, armedID, openedMap, openedPane, shown, grouped
local unfolded -- the quest whose zone Clara unfolded in the log, to fold back
local why -- (the mouse report: why the last one found no row)

local function SetIf(frame, name, value)
  if frame:GetAttribute(name) ~= value then frame:SetAttribute(name, value) end
end

local function Aim(step, target) SetIf(proxies[step], "clickbutton", target or nil) end
local function Disarm() for _, step in ipairs(AIMED) do Aim(step, nil) end end
local function MapUp() return armedID ~= nil and not InCombatLockdown() and WorldMapFrame and WorldMapFrame:IsShown() end

local function AimPane()
  shown, openedPane = false, false
  Disarm()
  if not MapUp() then return end
  local toggle = WorldMapFrame.SidePanelToggle
  openedPane = not QuestMapFrame:IsShown() and toggle ~= nil and toggle.OpenButton ~= nil
  Aim("Pane", openedPane and toggle.OpenButton or nil)
end

-- The log's header of the quest's zone (its index), and whether the quest is under it
local function HeaderOf(questID)
  if C_QuestLog.GetHeaderIndexForQuest then
    local index = C_QuestLog.GetHeaderIndexForQuest(questID)
    if index then return index end
  end
  local header
  for i = 1, C_QuestLog.GetNumQuestLogEntries() do
    local info = C_QuestLog.GetInfo(i)
    if info and info.isHeader then
      header = i
    elseif info and info.questID == questID then
      return header
    end
  end
end

local function Folded(index)
  local info = index and C_QuestLog.GetInfo(index)
  return info ~= nil and info.isHeader == true and info.isCollapsed == true
end

local function FoldedHeader(questID)
  local header = HeaderOf(questID)
  local pool = Folded(header) and QuestScrollFrame and QuestScrollFrame.headerFramePool
  if not pool then return nil end
  for button in pool:EnumerateActive() do
    if button.questLogIndex == header then return button end
  end
end

local function AimHeader()
  if MapUp() and QuestMapFrame:IsShown() then Aim("Header", FoldedHeader(armedID)) end
end

local function AimRow()
  if not (MapUp() and QuestMapFrame:IsShown()) then why = "the map or its quest pane not shown" return end
  local find = _G.QuestLogQuests_GetQuestButton
  local row = find and find(armedID)
  local details = QuestMapFrame.DetailsFrame
  if not row then why = "no row for the quest in the map's list (yet)" return end
  if not issecurevariable(row, "questID") then why = "its row's quest set by an addon" return end
  shown, why = true, nil
  Aim("Row", row)
  if not grouped then return end -- (alone: the map stays open on the quest's details)
  local back = details and details.BackFrame and details.BackFrame.BackButton
  if details and details.ShareButton then Aim("Share", details.ShareButton) end
  if back then Aim("Back", back) end
end

-- In a group, what this press opened shut again: the quest pane, then the map by its own close button (the game's
-- toggle does not always shut it: with its quest pane not as the player keeps it, it only hides the pane)
local function AimShut()
  local toggle = WorldMapFrame and WorldMapFrame.SidePanelToggle
  if grouped and openedPane and MapUp() and toggle then Aim("Shut", toggle.CloseButton) end
end

local function AimClose()
  local border = WorldMapFrame and WorldMapFrame.BorderFrame
  if grouped and openedMap and MapUp() then Aim("Close", border and border.CloseButton or nil) end
end

local AIMS = { AimPane = AimPane, AimHeader = AimHeader, AimRow = AimRow, AimShut = AimShut, AimClose = AimClose }

local function Proxy(name)
  local proxy = CreateFrame("Button", name, UIParent, "SecureActionButtonTemplate")
  proxy:SetSize(1, 1)
  proxy:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -500, 500)
  proxy:EnableMouse(false)
  proxy:RegisterForClicks("AnyUp", "AnyDown")
  proxy:SetAttribute("useOnKeyDown", false)
  proxy:SetAttribute("type", "click")
  return proxy
end

local function Build()
  if proxies then return end
  proxies = {}
  local lines = {}
  for i, step in ipairs(STEPS) do
    proxies[step] = Proxy("CQShare" .. i)
    if AIMS[step] then proxies[step]:SetScript("PreClick", AIMS[step]) end
    -- [nomod] on the map's opening: shift on a map row toggles tracking and the chat-link modifier links it
    lines[i] = string.format(step == "Open" and "/click [nomod] %s" or "/click %s", proxies[step]:GetName())
  end
  macro = table.concat(lines, "\n")
end

-- The quest's zone folded in the log: unfolded now (the map's list, made as the map opens, then has its row)
local function Unfold(questID)
  if unfolded and unfolded ~= questID then unfolded = nil end
  local header = HeaderOf(questID)
  if Folded(header) and ExpandQuestHeader then
    ExpandQuestHeader(header)
    unfolded = questID
  end
end

local function FoldBack()
  if not unfolded then return end
  local header = HeaderOf(unfolded)
  unfolded = nil
  if header and not Folded(header) and CollapseQuestHeader then CollapseQuestHeader(header) end
end

-- The sequence aimed at this quest (out of combat), its macro; nil when it cannot run, and why said
local function Arm(questID)
  if InCombatLockdown() then
    if ERR_NOT_IN_COMBAT then Say(ERR_NOT_IN_COMBAT) end
    return nil
  end
  if not (WorldMapFrame and QuestMapFrame and MinimapCluster and MinimapCluster.ZoneTextButton) then return nil end
  grouped = IsInGroup and IsInGroup() or false
  if grouped and C_QuestLog.IsPushableQuest and C_QuestLog.IsPushableQuest(questID) == false then
    Say(L.QUEST_SHARE_CANT) -- (the game's Share would stay greyed: nothing opened for it)
    return nil
  end
  Unfold(questID)
  if not (C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(questID)) then
    FoldBack()
    return nil
  end
  Build()
  armedID = questID
  -- (the map already open: left as it is)
  openedMap = not WorldMapFrame:IsShown()
  Aim("Open", openedMap and MinimapCluster.ZoneTextButton or nil)
  Disarm()
  return macro
end

local function After()
  if not proxies or InCombatLockdown() then return end
  Disarm()
  Aim("Open", nil)
  if armedID and not shown then
    Say(L.QUEST_SHARE_FROM_MAP) -- (its zone left unfolded: the next try finds the row)
  elseif armedID == unfolded then
    FoldBack()
  end
  armedID = nil
end

function ns:QuestShareReport()
  return ("quest from the chat: the last one %s"):format(why and ("found no row: " .. why) or "shown (or none tried)")
end

---------------------------------------------------------------------------
-- The pad: under the mouse over a quest of these lines, out of combat
---------------------------------------------------------------------------
local pad, hovered, lastClick

local function Pad()
  if pad then return pad end
  pad = CreateFrame("Button", "ClaraQuestSharePad", UIParent, "SecureActionButtonTemplate")
  pad:SetSize(26, 18)
  pad:SetFrameStrata("TOOLTIP")
  pad:RegisterForClicks("LeftButtonUp", "MiddleButtonUp")
  pad:SetAttribute("useOnKeyDown", false)
  pad:SetAttribute("type", "macro")
  pad:SetAttribute("macrotext", "")
  pad:Hide()
  pad:SetScript("PreClick", function(self, button)
    if InCombatLockdown() then return end
    local text = ""
    local target = hovered
    if target then
      local go = false
      if target.kind == "middle" then -- (the quest tracker's, the map's list's: the second middle click)
        go = button == "MiddleButton" and lastClick ~= nil and lastClick.id == target.id and GetTime() - lastClick.at <= DOUBLE
        lastClick = nil
      elseif button == "LeftButton" and target.kind == "share" then
        go = true
      elseif button == "LeftButton" then -- (the quest's name: a double left click)
        if lastClick and lastClick.id == target.id and GetTime() - lastClick.at <= DOUBLE then
          go, lastClick = true, nil
        else
          lastClick = { id = target.id, at = GetTime() }
        end
      end
      if go then text = Arm(target.id) or "" end
    end
    SetIf(self, "macrotext", text)
  end)
  pad:SetScript("PostClick", function(self)
    if InCombatLockdown() then return end
    if self:GetAttribute("macrotext") ~= "" then After() end
    SetIf(self, "macrotext", "")
    if hovered and hovered.kind == "middle" then hovered = nil; self:Hide() end -- (its one click done)
  end)
  pad:SetScript("OnLeave", function(self)
    hovered = nil
    if not InCombatLockdown() then self:Hide() end
  end)
  pad:SetScript("OnEnter", function(self)
    if not hovered or hovered.kind == "middle" then return end
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(hovered.kind == "share" and L.QUEST_SHARE_TIP_BUBBLE or L.QUEST_SHARE_TIP_NAME, 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  pad:HookScript("OnLeave", GameTooltip_Hide)
  return pad
end

local function Parse(link)
  if type(link) ~= "string" or link:sub(1, #LINK) ~= LINK then return nil end
  local kind, id = link:sub(#LINK + 1):match("^(%a+):(%d+)$")
  if not kind then return nil end
  return { kind = kind, id = tonumber(id) }
end

local function OnLinkEnter(_, link)
  local target = Parse(link)
  if not target or InCombatLockdown() then return end
  hovered = target
  local p = Pad()
  local scale = UIParent:GetEffectiveScale()
  local x, y = GetCursorPosition()
  p:ClearAllPoints()
  p:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale)
  p:Show()
end

-- A click on one where no pad stood (in a fight): why nothing happens
if EventRegistry and EventRegistry.RegisterCallback then
  EventRegistry:RegisterCallback("SetItemRef", function(_, link, _, button)
    local target = Parse(link)
    if not target then return end
    if InCombatLockdown() and (target.kind == "share" or button == "LeftButton") and ERR_NOT_IN_COMBAT then
      Say(ERR_NOT_IN_COMBAT)
    end
  end, ns)
end

---------------------------------------------------------------------------
-- The game's quest tracker and the world map's quest list: a double middle click on a quest
---------------------------------------------------------------------------
-- The quest under the mouse there (the tracker's block, the list's title or objective lines), or nil
local function QuestUnderMouse()
  for _, name in ipairs({ "QuestObjectiveTracker", "CampaignQuestObjectiveTracker" }) do
    local module = rawget(_G, name)
    if type(module) == "table" and module.EnumerateActiveBlocks and module.IsVisible and module:IsVisible() then
      local found
      pcall(module.EnumerateActiveBlocks, module, function(block)
        if not found and type(block) == "table" and type(block.id) == "number" and block:IsVisible() and block:IsMouseOver() then
          found = block.id
        end
      end)
      if found then return found end
    end
  end
  local list = rawget(_G, "QuestScrollFrame")
  if type(list) == "table" and list.IsVisible and list:IsVisible() then
    for _, pool in ipairs({ list.titleFramePool, list.objectiveFramePool }) do
      if type(pool) == "table" and pool.EnumerateActive then
        for f in pool:EnumerateActive() do
          if type(f.questID) == "number" and f:IsVisible() and f:IsMouseOver() then return f.questID end
        end
      end
    end
  end
end
ns.QuestUnderMouse = QuestUnderMouse -- (for its test)

-- A middle click released over one: the pad under the mouse a moment, for the second
local mouse = CreateFrame("Frame")
mouse:RegisterEvent("GLOBAL_MOUSE_UP")
mouse:SetScript("OnEvent", function(_, _, button)
  if button ~= "MiddleButton" or InCombatLockdown() then return end
  if pad and pad:IsShown() and pad:IsMouseOver() then return end -- (the second one, on the pad: its own click)
  local id = QuestUnderMouse()
  if not id then return end
  local target = { kind = "middle", id = id }
  hovered, lastClick = target, { id = id, at = GetTime() }
  local p = Pad()
  local scale = UIParent:GetEffectiveScale()
  local x, y = GetCursorPosition()
  p:ClearAllPoints()
  p:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale)
  p:Show()
  -- (no second click in time: the pad away, the tracker and the list as they were)
  C_Timer.After(DOUBLE + 0.1, function()
    if hovered == target and not InCombatLockdown() then hovered = nil; p:Hide() end
  end)
end)

local hookedFrames = {}
local function HookChatFrames()
  for i = 1, (NUM_CHAT_WINDOWS or 10) do
    local frame = _G["ChatFrame" .. i]
    if frame and not hookedFrames[frame] then
      hookedFrames[frame] = true
      frame:HookScript("OnHyperlinkEnter", OnLinkEnter)
    end
  end
end

---------------------------------------------------------------------------
-- The "Quest accepted" lines: the quest's name a link (a double left click shares it), the bubble after it
---------------------------------------------------------------------------
local accepted -- the pattern of the game's line ("Quest accepted: %s")
local recent = {} -- questIDs just accepted (QUEST_ACCEPTED), their time

local function Pattern()
  if accepted == nil then
    local fmt = ERR_QUEST_ACCEPTED_S
    accepted = type(fmt) == "string" and ("^" .. fmt:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%%%s", "(.+)") .. "$") or false
  end
  return accepted or nil
end

local function QuestByTitle(title)
  local now = GetTime()
  for id, at in pairs(recent) do
    if now - at > 60 then
      recent[id] = nil
    elseif now - at < 5 and C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(id) == title then
      return id
    end
  end
  for i = 1, C_QuestLog.GetNumQuestLogEntries() do
    local info = C_QuestLog.GetInfo(i)
    if info and not info.isHeader and info.title == title then return info.questID end
  end
end

local function Filter(_, _, msg, ...)
  if type(msg) ~= "string" or (issecretvalue and issecretvalue(msg)) then return false end
  local pattern = Pattern()
  local title = pattern and msg:match(pattern)
  if not title or title:find("|H", 1, true) then return false end
  local questID = QuestByTitle(title)
  if not questID then return false end
  local link = ("|H%squest:%d|h%s|h"):format(LINK, questID, title)
  local line = ERR_QUEST_ACCEPTED_S:format(link)
  if ns:QuestShareBubble() then line = line .. " " .. ("|H%sshare:%d|h%s|h"):format(LINK, questID, BUBBLE) end
  return false, line, ...
end
ns.QuestShareFilter = Filter

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("QUEST_ACCEPTED")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:SetScript("OnEvent", function(_, event, questID)
  if event == "PLAYER_LOGIN" then
    HookChatFrames()
    local add = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
    if add then add("CHAT_MSG_SYSTEM", Filter) end
  elseif event == "QUEST_ACCEPTED" then
    if type(questID) == "number" then recent[questID] = GetTime() end
  elseif event == "PLAYER_REGEN_DISABLED" then
    -- (the fight begins: the pad away while it still may be moved)
    hovered = nil
    if pad and pad:IsShown() then pad:Hide() end
  end
end)
