local C_Timer = ClaraTimerProxy or C_Timer; local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - the mail module's extra slots. Once the mail's twelve slots are full, two
-- slots more end their second row, then a row more under them each time the last is full (up to six
-- rows), the window taller. What is put there goes in the next mails, sent by themselves once Send is
-- clicked: 12 a mail, to the same character, the subject followed by (2/3); the money and the C.O.D.
-- in the first only, each mail its postage. A mail that fails stops them, the rest kept. Items get
-- there dropped on them, right-clicked in the bags while the mail is full, or chosen for a character
-- (MailItems.lua). Right-click on one: taken off; a click: on the cursor. Should the game send a mail
-- on a click only, Send says which one is next (Send (2/3)).

local ADDON, ns = ...
local L = ns.L
local M = ns.Mail
if not M then return end

local PER_MAIL = ATTACHMENTS_MAX_SEND or 12
local PER_ROW = ATTACHMENTS_PER_ROW_SEND or 7
local GAME_ROWS = 2
local MAX_ROWS = 6
local ROOM = MAX_ROWS * PER_ROW - PER_MAIL -- the extra slots
local STEP = 0.1 -- between two attachments
local NEXT = 0.3 -- after a mail sent (the game empties the mail first)
local WAIT = 5   -- a mail sent without an answer: the game wants a click

local queue = {}     -- the stacks of the extra slots, in order: { bag, slot, id }
local chain          -- the mails of one send: { part, to, subject, armed, sending, waiting }
local manual = false -- the game sends on a click only (found this session)
local slots = {}     -- the extra slots' buttons
local grown, base, barPoint = false, nil, nil -- the window's height, its lower bar's anchor, before

local function Notice(text) if M.Notice then M.Notice(text) end end

local function Find(bag, slot)
  for i, q in ipairs(queue) do
    if q.bag == bag and q.slot == slot then return i end
  end
end
function M.Queued(bag, slot) return Find(bag, slot) ~= nil end

-- The stacks of the extra slots greyed in the bags, as the game greys those in the mail: they wait for the next mails,
-- the game does not lock them. On the game's item buttons (its bags, its one bag, ClassicUI's skin of them), kept grey
-- as the game redraws them (SetItemButtonDesaturated), back to the game's look once off the extra slots.
local function GameLocked(bag, slot)
  local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
  return ok and type(info) == "table" and info.isLocked == true
end
local function BagButton(button)
  if type(button) ~= "table" or type(button.GetBagID) ~= "function" or type(button.GetID) ~= "function" then return end
  local ok, bag = pcall(button.GetBagID, button)
  if ok and type(bag) == "number" then return bag, button:GetID() end
end
local function Grey()
  -- (the bag windows by their names: never the game's own enumerator, its list would be made in Clara's name: GameFixes)
  if not ns.ContainerFrames then return end
  for _, frame in ipairs(ns.ContainerFrames()) do
    if type(frame) == "table" and frame.IsShown and frame:IsShown() and frame.EnumerateValidItems then
      local seen = 0
      for _, button in frame:EnumerateValidItems() do
        seen = seen + 1
        if seen > 300 then break end
        local bag, slot = BagButton(button)
        if bag then
          local queued = Find(bag, slot) ~= nil
          if queued or button.claraQueued then
            button.claraQueued = queued or nil
            SetItemButtonDesaturated(button, queued or GameLocked(bag, slot))
          end
        end
      end
    end
  end
end
M.GreyQueued = Grey
if type(SetItemButtonDesaturated) == "function" then
  hooksecurefunc("SetItemButtonDesaturated", function(button, desaturated)
    if desaturated or #queue == 0 then return end
    local bag, slot = BagButton(button)
    if bag and Find(bag, slot) then
      local icon = GetItemButtonIconTexture and GetItemButtonIconTexture(button)
      if icon then icon:SetDesaturated(true) end
      button.claraQueued = true
    end
  end)
end

local function Attachments()
  local n = 0
  for i = 1, PER_MAIL do
    if HasSendMailItem(i) then n = n + 1 end
  end
  return n
end

-- the mail being written, and how many there are (while it is filled: what it still holds, off)
local function Parts()
  local part = chain and chain.part or 1
  local rest = #queue
  if chain and chain.filling then rest = math.max(0, rest - (PER_MAIL - Attachments())) end
  return part, part + math.ceil(rest / PER_MAIL)
end

local function Plain(subject) return (subject:gsub(" %(%d+/%d+%)$", "")) end
local function Numbered(subject, part, total)
  if total <= 1 then return subject end
  return ("%s (%d/%d)"):format(subject, part, total)
end

---------------------------------------------------------------------------
-- Send: which mail is next
---------------------------------------------------------------------------
local small = false
local function Fonts(button, on)
  if on == small then return end
  small = on
  button:SetNormalFontObject(on and GameFontNormalSmall or GameFontNormal)
  button:SetHighlightFontObject(on and GameFontHighlightSmall or GameFontHighlight)
  button:SetDisabledFontObject(on and GameFontDisableSmall or GameFontDisable)
end

local function Label()
  local button = SendMailMailButton
  if not button then return end
  local part, total = Parts()
  local text = SEND_LABEL or "Send"
  if total > 1 then text = ("%s (%d/%d)"):format(text, part, total) end
  if button:GetText() == text then return end
  Fonts(button, false)
  button:SetText(text)
  local fs = button:GetFontString()
  if total > 1 and fs and fs:GetStringWidth() > button:GetWidth() - 12 then Fonts(button, true) end
end

---------------------------------------------------------------------------
-- The extra slots
---------------------------------------------------------------------------
local Refresh

-- the bag slot last picked up (the stack an item on the cursor comes from)
local picked
local function Picked(id)
  if picked then
    local now, locked = M.SlotInfo(picked[1], picked[2])
    if now == id and locked then return picked[1], picked[2] end
  end
  for _, bag in ipairs(M.Bags()) do
    for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
      local now, locked = M.SlotInfo(bag, slot)
      if now == id and locked and not Find(bag, slot) then return bag, slot end
    end
  end
end

local function Add(bag, slot, id)
  if Find(bag, slot) then return true end
  if #queue >= ROOM then return false end
  queue[#queue + 1] = { bag = bag, slot = slot, id = id }
  return true
end

-- the item on the cursor, from the bags: to the extra slots
local function Dropped()
  local kind, id = GetCursorInfo()
  if kind ~= "item" or type(id) ~= "number" then return end
  local bag, slot = Picked(id)
  if not bag then return end -- (not from the bags)
  ClearCursor()
  if not Add(bag, slot, id) then Notice(L.MAIL_EXTRA_FULL:format(1)) end
  Refresh()
end

local function Clicked(self, mouse)
  if GetCursorInfo() then return Dropped() end
  local q = queue[self.index]
  if not q then return end
  table.remove(queue, self.index)
  if mouse == "RightButton" then
    M.Skip(q.bag, q.slot) -- (as one taken off the mail: not attached again for it)
  else
    C_Container.PickupContainerItem(q.bag, q.slot)
  end
  Refresh()
end

local function Enter(self)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  local q = queue[self.index]
  if q then
    GameTooltip:SetBagItem(q.bag, q.slot)
    local part, total = Parts()
    GameTooltip:AddLine(L.MAIL_EXTRA_PART:format(part + math.ceil(self.index / PER_MAIL), total), .4, .78, 1)
  else
    GameTooltip:SetText(L.MAIL_EXTRA_TIP, 1, 1, 1, 1, true)
  end
  GameTooltip:Show()
end

local function Leave() GameTooltip:Hide() end

local function Slot(i)
  if slots[i] then return slots[i] end
  local b = CreateFrame("Button", "ClaraMailExtraSlot" .. i, SendMailFrame)
  b.index = i
  b:SetSize(37, 37)
  local back = b:CreateTexture(nil, "BACKGROUND")
  back:SetTexture("Interface\\Buttons\\UI-Slot-Background")
  back:SetSize(39, 39)
  back:SetPoint("TOPLEFT", -1, 1)
  back:SetTexCoord(0, .640625, 0, .640625)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetAllPoints()
  b.border = b:CreateTexture(nil, "OVERLAY")
  b.border:SetTexture("Interface\\Common\\WhiteIconFrame")
  b.border:SetAllPoints()
  b.border:Hide()
  b.count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
  b.count:SetJustifyH("RIGHT")
  b.count:SetPoint("BOTTOMRIGHT", -5, 2)
  b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:RegisterForDrag("LeftButton")
  b:SetScript("OnClick", Clicked)
  b:SetScript("OnDragStart", Clicked)
  b:SetScript("OnReceiveDrag", Dropped)
  b:SetScript("OnEnter", Enter)
  b:SetScript("OnLeave", Leave)
  slots[i] = b
  return b
end

local function Paint(b)
  local q = queue[b.index]
  local info = q and C_Container.GetContainerItemInfo(q.bag, q.slot)
  if type(info) ~= "table" or info.itemID ~= q.id then
    b.icon:Hide()
    b.border:Hide()
    b.count:SetText("")
    return
  end
  b.icon:SetTexture(info.iconFileID)
  b.icon:SetDesaturated(info.isLocked and true or false)
  b.icon:Show()
  b.count:SetText((info.stackCount or 1) > 1 and info.stackCount or "")
  local color = info.quality and info.quality >= 2 and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[info.quality]
  if color then
    b.border:SetVertexColor(color.r, color.g, color.b)
    b.border:Show()
  else
    b.border:Hide()
  end
end

---------------------------------------------------------------------------
-- The rows: the game's two, then ours (its own sizes, as SendMailFrame_Update has them)
---------------------------------------------------------------------------
local function Rows()
  if not SendMailFrame:IsShown() or (#queue == 0 and Attachments() < PER_MAIL) then return nil end
  local want = PER_MAIL + #queue + (#queue < ROOM and 1 or 0) -- (and one empty, while there is room)
  return math.max(GAME_ROWS, math.min(MAX_ROWS, math.ceil(want / PER_ROW)))
end

local function Layout(rows)
  local first = SendMailAttachment1
  local iconx, icony = first:GetWidth() + 2, first:GetHeight() + 2
  local areax = SendMailFrame:GetWidth() - 14
  local gapx1 = math.floor((areax - iconx * PER_ROW) / (PER_ROW - 1))
  local gapx2 = math.floor((areax - iconx * PER_ROW - gapx1 * (PER_ROW - 1)) / 2)
  local indentx, indenty = 14 + gapx2, 82 + 6 + icony
  local tabx, taby = iconx + gapx1 - 2, icony + 5
  if not grown then
    grown = true
    base = MailFrame:GetHeight()
    barPoint = { SendMailHorizontalBarLeft:GetPoint(1) }
  end
  local grow = (rows - GAME_ROWS) * taby
  MailFrame:SetHeight(base + grow)
  -- the letter as with the game's two rows, its bars kept on the slots
  local areay = 12 + 5 + icony * GAME_ROWS
  local scroll = 249 - areay
  SendMailScrollFrame:SetHeight(scroll)
  SendMailScrollChildFrame:SetHeight(scroll)
  for _, paper in pairs({ SendStationeryBackgroundLeft or false, SendStationeryBackgroundRight or false }) do
    if paper then
      paper:SetHeight(math.min(scroll, 256))
      paper:SetTexCoord(0, 1, 0, math.min(scroll, 256) / 256)
    end
  end
  SendMailHorizontalBarLeft2:SetPoint("TOPLEFT", SendMailFrame, "BOTTOMLEFT", 2, 96 + areay + grow)
  local point, _, relPoint, x, y = unpack(barPoint)
  if point == "TOPLEFT" and relPoint == "TOPLEFT" then
    SendMailHorizontalBarLeft:SetPoint("TOPLEFT", SendMailFrame, "BOTTOMLEFT", x, base + y)
  end
  for k = 1, rows * PER_ROW do
    local b = k <= PER_MAIL and _G["SendMailAttachment" .. k] or Slot(k - PER_MAIL)
    local row, col = math.floor((k - 1) / PER_ROW), (k - 1) % PER_ROW
    b:SetPoint("TOPLEFT", SendMailFrame, "BOTTOMLEFT", indentx + tabx * col, indenty + taby * (rows - 1 - row))
    if k <= PER_MAIL then b:Enable() else Paint(b) end
    b:Show()
  end
  for i = rows * PER_ROW - PER_MAIL + 1, #slots do slots[i]:Hide() end
end

-- the window as the game has it
local function Restore(fromGame)
  if grown and not fromGame then Layout(GAME_ROWS) end
  for _, b in ipairs(slots) do b:Hide() end
  if not grown then return end
  grown = false
  MailFrame:SetHeight(base)
  local point, rel, relPoint, x, y = unpack(barPoint)
  if point then SendMailHorizontalBarLeft:SetPoint(point, rel, relPoint, x, y) end
end

local hooked = false

function Refresh(fromGame)
  Grey()
  if not hooked then return end
  local rows = Rows()
  if rows then Layout(rows) else Restore(fromGame) end
  Label()
end

-- the stacks still there (moved in the bags: found again; gone: off)
local function Check()
  for i = #queue, 1, -1 do
    local q = queue[i]
    if M.SlotInfo(q.bag, q.slot) ~= q.id then
      local found
      for _, bag in ipairs(M.Bags()) do
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
          local id, locked = M.SlotInfo(bag, slot)
          if not found and id == q.id and not locked and not Find(bag, slot) then found = { bag, slot } end
        end
      end
      if found then q.bag, q.slot = found[1], found[2] else table.remove(queue, i) end
    end
  end
end

-- what a character's items the mail could not hold (MailItems.lua)
function M.Overflow(jobs)
  if not hooked then return end
  local left = 0
  for _, job in ipairs(jobs) do
    if not Add(job.bag, job.slot, job.id) then left = left + 1 end
  end
  if left > 0 then Notice(L.MAIL_EXTRA_FULL:format(left)) end
  Refresh()
end

---------------------------------------------------------------------------
-- The next mails
---------------------------------------------------------------------------
local function Manual()
  manual = true
  Label()
  if SendMailMailButton then SendMailMailButton:Enable() end
  Notice(L.MAIL_EXTRA_CLICK:format(Parts()))
end

-- The game's own question on screen: "This character might be someone you don't know. Really send ... these
-- items?" (its secure dialog, for a character not in the friends list; its accept button locked 3 seconds)
local function GameAsks()
  local dialog = rawget(_G, "SecureTransferDialog")
  return type(dialog) == "table" and dialog.IsShown and dialog:IsShown() and true or false
end

local function Send()
  if not (chain and SendMailFrame:IsShown()) then return end
  Label()
  if manual then return Notice(L.MAIL_EXTRA_CLICK:format(Parts())) end
  local token = {}
  chain.armed, chain.waiting = true, token
  if SetSendMailCOD then SetSendMailCOD(0) end
  if SetSendMailMoney then SetSendMailMoney(0) end
  if SendMailMailButton then SendMailMailButton:Disable() end
  SendMail(chain.to, SendMailSubjectEditBox:GetText(), "")
  -- no answer: the game wants a click; while its question is on screen, the player's answer is awaited (the next
  -- mails then go on by themselves once it is accepted)
  local function Waited()
    if not (chain and chain.waiting == token) then return end
    if GameAsks() then return C_Timer.After(1, Waited) end
    chain.armed, chain.waiting = nil, nil
    Manual()
  end
  C_Timer.After(WAIT, Waited)
end

-- the next mail: the character, the subject numbered, up to 12 of the extra slots
local function Next()
  if not (chain and chain.to and SendMailFrame:IsShown()) then return end
  SendMailNameEditBox:SetText(chain.to)
  chain.filling = true
  SendMailSubjectEditBox:SetText(Numbered(chain.subject, Parts()))
  local taken, put = {}, 0
  local function Step()
    if not (chain and SendMailFrame:IsShown()) then
      if chain then chain.filling = nil end
      return
    end
    if put < PER_MAIL and #queue > 0 then
      if GetCursorInfo() then return C_Timer.After(STEP, Step) end -- (the cursor busy: a moment)
      local index
      for i = 1, PER_MAIL do
        if not taken[i] and not HasSendMailItem(i) then index = i break end
      end
      if index then
        local q = table.remove(queue, 1)
        local id, locked = M.SlotInfo(q.bag, q.slot)
        if id == q.id and not locked then
          taken[index] = true
          put = put + 1
          C_Container.PickupContainerItem(q.bag, q.slot)
          ClickSendMailItemButton(index)
          if GetCursorInfo() then ClearCursor() end
        end
        Refresh()
        return C_Timer.After(STEP, Step)
      end
    end
    chain.filling = nil
    if put == 0 then -- (nothing left of them)
      chain = nil
      return Refresh()
    end
    SendMailSubjectEditBox:SetText(Numbered(chain.subject, Parts()))
    Send()
  end
  Step()
end

-- Send clicked: the mail numbered, when there are more
local function Sending()
  if #queue == 0 and not chain then return end
  chain = chain or { part = 1 }
  chain.armed = true
  local subject = SendMailSubjectEditBox:GetText()
  if subject ~= "" then SendMailSubjectEditBox:SetText(Numbered(Plain(subject), Parts())) end
end

---------------------------------------------------------------------------
-- The hooks and the events
---------------------------------------------------------------------------
local function Hook()
  if hooked or not (MailFrame and SendMailFrame and SendMailFrame_Update and SendMailMailButton and SendMailAttachment1
    and SendMailScrollFrame and SendMailScrollChildFrame and SendMailHorizontalBarLeft and SendMailHorizontalBarLeft2) then
    return
  end
  hooked = true
  hooksecurefunc("SendMailFrame_Update", function() Refresh(true) end)
  SendMailFrame:HookScript("OnShow", function() Refresh() end) -- (the game's update comes just before)
  SendMailFrame:HookScript("OnHide", function() Restore(true) end)
  SendMailMailButton:HookScript("PreClick", Sending)
end

if C_Container and C_Container.PickupContainerItem then
  hooksecurefunc(C_Container, "PickupContainerItem", function(bag, slot) picked = { bag, slot } end)
end

-- a right-click in the bags while the mail is full: to the extra slots (not a bound item)
if C_Container and C_Container.UseContainerItem then
  hooksecurefunc(C_Container, "UseContainerItem", function(bag, slot)
    if not (hooked and SendMailFrame:IsShown()) or Attachments() < PER_MAIL then return end
    local info = C_Container.GetContainerItemInfo(bag, slot)
    if type(info) ~= "table" or info.isBound then return end
    local id = info.itemID
    C_Timer.After(.2, function()
      local now, locked = M.SlotInfo(bag, slot)
      if now ~= id or locked or not SendMailFrame:IsShown() or Attachments() < PER_MAIL then return end
      if not Add(bag, slot, id) then Notice(L.MAIL_EXTRA_FULL:format(1)) end
      Refresh()
    end)
  end)
end

hooksecurefunc("SendMail", function(to, subject)
  if not (chain and chain.armed) then return end
  chain.armed = nil
  chain.to, chain.subject, chain.sending = to, Plain(subject or ""), true
end)

local events = CreateFrame("Frame")
for _, e in ipairs({ "MAIL_SHOW", "MAIL_CLOSED", "MAIL_SEND_SUCCESS", "MAIL_FAILED", "BAG_UPDATE_DELAYED",
  "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do events:RegisterEvent(e) end
pcall(events.RegisterEvent, events, "SECURE_TRANSFER_CANCEL") -- (the game's question answered Cancel)
events:SetScript("OnEvent", function(_, event, who, what)
  if event == "MAIL_SHOW" then
    Hook()
  elseif event == "MAIL_CLOSED" then
    wipe(queue)
    Grey()
    chain = nil
    if hooked then Restore(true) end
    Label()
  elseif event == "MAIL_SEND_SUCCESS" then
    if chain and chain.sending then
      chain.sending, chain.waiting = nil, nil
      if #queue > 0 then
        chain.part = chain.part + 1
        C_Timer.After(NEXT, Next)
      else
        if chain.part > 1 then Notice(L.MAIL_EXTRA_DONE:format(chain.part, chain.to)) end
        chain = nil
      end
    end
    Label()
  elseif event == "MAIL_FAILED" or event == "SECURE_TRANSFER_CANCEL" then
    -- (not sent, or the game's question answered Cancel: Send lit for the player, the rest kept)
    if chain then chain.armed, chain.sending, chain.waiting = nil, nil, nil end
    if event == "SECURE_TRANSFER_CANCEL" and chain and SendMailMailButton then SendMailMailButton:Enable() end
    Label()
  elseif event == "BAG_UPDATE_DELAYED" then
    if hooked and #queue > 0 and SendMailFrame:IsShown() then
      Check()
      Refresh()
    end
  elseif who == ADDON and chain and chain.waiting and tostring(what):find("SendMail", 1, true) then
    chain.armed, chain.waiting = nil, nil -- (ADDON_ACTION_BLOCKED / FORBIDDEN: a click wanted)
    Manual()
  end
end)

---------------------------------------------------------------------------
-- A mail the game does not send. Seen in game: an item in the mail, another enchanted in the bags with the mail open,
-- then put in it: Send did nothing, the items kept in the mail, until every one was taken off and put back. Clara does
-- that by itself: Send clicked, no answer from the game after a few seconds, no question of the game's on screen (an
-- item's refund, a stranger's confirmation), the mail still holding them: its items taken off and put back in their
-- slots, the mail sent again, once (should the game want a click for it, Send is lit and the player told). What
-- happened kept for /cl souris.
---------------------------------------------------------------------------
local GUARD = 4 -- seconds without the game's answer
local guard = { log = {} }
local function Log(text)
  local stamp = date and date("%H:%M:%S") or ""
  guard.log[#guard.log + 1] = stamp .. " " .. text
  while #guard.log > 10 do table.remove(guard.log, 1) end
end

-- A question of the game's about this mail on screen (its answer awaited: nothing done meanwhile)
local function Asking()
  if StaticPopup_Visible and StaticPopup_Visible("CONFIRM_MAIL_ITEM_UNREFUNDABLE") then return true end
  local dialog = rawget(_G, "SecureTransferDialog")
  return type(dialog) == "table" and dialog.IsShown and dialog:IsShown() and true or false
end

-- The mail's items and the bag slots they come from (the game locks them there while in the mail)
local function Attached()
  local list, used = {}, {}
  for i = 1, PER_MAIL do
    if HasSendMailItem(i) then
      local _, id = GetSendMailItem(i)
      local where
      for _, bag in ipairs(M.Bags()) do
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
          local now, locked = M.SlotInfo(bag, slot)
          if not where and now == id and locked and not used[bag .. ":" .. slot] then where = { bag, slot } end
        end
      end
      if not where then return nil, id end
      used[where[1] .. ":" .. where[2]] = true
      list[#list + 1] = { index = i, bag = where[1], slot = where[2], id = id }
    end
  end
  return list
end

local function Resend(sent)
  if not SendMailFrame:IsShown() then return end
  SendMailNameEditBox:SetText(sent.to or "")
  if sent.subject and sent.subject ~= "" then SendMailSubjectEditBox:SetText(sent.subject) end
  local copper = 0
  if SendMailMoney and MoneyInputFrame_GetCopper then
    local ok, c = pcall(MoneyInputFrame_GetCopper, SendMailMoney)
    if ok and type(c) == "number" then copper = c end
  end
  local cod = SendMailCODButton and SendMailCODButton.GetChecked and SendMailCODButton:GetChecked()
  if SetSendMailCOD then pcall(SetSendMailCOD, 0) end
  if SetSendMailMoney then pcall(SetSendMailMoney, 0) end
  if copper > 0 then
    if cod then pcall(SetSendMailCOD, copper) else pcall(SetSendMailMoney, copper) end
  end
  guard.again = true
  local ok = pcall(SendMail, sent.to, SendMailSubjectEditBox:GetText(), sent.body or "")
  if not ok then
    Log("sent again: refused, Send lit")
    if SendMailMailButton then SendMailMailButton:Enable() end
    Notice(L.MAIL_GUARD_CLICK)
  end
end

-- Its items taken off and put back, one after another, then sent again
local function Unstick(sent)
  local list, missing = Attached()
  if not list then
    Log("stuck: an item of the mail not found in the bags (" .. tostring(missing) .. "), left as it is")
    if SendMailMailButton then SendMailMailButton:Enable() end
    return Notice(L.MAIL_GUARD_CLICK)
  end
  Log(("stuck: no answer from the game; %d item(s) taken off and put back"):format(#list))
  for _, a in ipairs(list) do ClickSendMailItemButton(a.index, true) end
  local k = 0
  local function Step()
    if not SendMailFrame:IsShown() then return end
    k = k + 1
    local a = list[k]
    if not a then return Resend(sent) end
    if GetCursorInfo() then ClearCursor() end
    local id, locked = M.SlotInfo(a.bag, a.slot)
    if id == a.id and not locked and not HasSendMailItem(a.index) then
      C_Container.PickupContainerItem(a.bag, a.slot)
      ClickSendMailItemButton(a.index)
      if GetCursorInfo() then ClearCursor() end
    end
    C_Timer.After(STEP + 0.1, Step)
  end
  C_Timer.After(0.3, Step)
end

local function Watch(sent, token)
  C_Timer.After(GUARD, function()
    if guard.token ~= token then return end -- (answered)
    if not SendMailFrame:IsShown() then guard.token = nil return end
    if Asking() then return Watch(sent, token) end -- (the game asks the player: waited for)
    guard.token = nil
    if Attachments() == 0 then return Log("no answer, the mail empty: nothing done") end
    if guard.again then
      Log("sent again: still no answer, Send lit")
      guard.again = nil
      if SendMailMailButton then SendMailMailButton:Enable() end
      return Notice(L.MAIL_GUARD_CLICK)
    end
    Unstick(sent)
  end)
end

hooksecurefunc("SendMail", function(to, subject, body)
  if chain and chain.sending then return end -- (the extra slots' mails: their own watch)
  if not (HasSendMailItem and GetSendMailItem and ClickSendMailItemButton and SendMailFrame and SendMailFrame:IsShown())
    or Attachments() == 0 then return end
  local token = {}
  guard.token = token
  local sent = { to = to, subject = subject, body = body }
  Log(("Send: to %s, %d item(s)%s"):format(tostring(to), Attachments(), guard.again and " (again)" or ""))
  Watch(sent, token)
end)

local answers = CreateFrame("Frame")
for _, e in ipairs({ "MAIL_SEND_SUCCESS", "MAIL_FAILED", "MAIL_CLOSED", "MAIL_LOCK_SEND_ITEMS", "UI_ERROR_MESSAGE" }) do
  answers:RegisterEvent(e)
end
answers:SetScript("OnEvent", function(_, event, a, b)
  if event == "UI_ERROR_MESSAGE" then
    if guard.token and type(b) == "string" and not (issecretvalue and issecretvalue(b)) then Log("the game said: " .. b) end
    return
  end
  if event == "MAIL_LOCK_SEND_ITEMS" then return Log("the game asks about an item's refund (slot " .. tostring(a) .. ")") end
  if guard.token or event ~= "MAIL_CLOSED" then Log(event == "MAIL_SEND_SUCCESS" and "sent" or event:lower()) end
  guard.token, guard.again = nil, nil
end)

function ns:MailGuardReport()
  if #guard.log == 0 then return nil end
  return "mail sent: " .. table.concat(guard.log, " | ")
end
