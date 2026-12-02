-- A mail the game does not send (seen in game: an item in the mail, another enchanted in the bags with the mail open,
-- then put in it; Send did nothing until every item was taken off and put back). Clara does that by itself: no answer
-- from the game a few seconds after Send, no question of the game's on screen, the mail still holding its items: they
-- are taken off and put back in their slots, the mail sent again, once; still no answer: Send lit, the player told.
-- An answer (sent, failed) or the game's question on screen: nothing done. What happened in /cl souris.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, classicui = false } }
SEND_LABEL = "Send"
ATTACHMENTS_MAX_SEND, ATTACHMENTS_PER_ROW_SEND = 12, 7
MailFrame = CreateFrame("Frame", "MailFrame", UIParent)
MailFrame:SetSize(338, 424)
MailFrame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 20, -100)
SendMailFrame = CreateFrame("Frame", "SendMailFrame", MailFrame)
SendMailFrame:SetAllPoints(MailFrame)
SendMailNameEditBox = CreateFrame("EditBox", "SendMailNameEditBox", SendMailFrame)
SendMailNameEditBox:SetSize(109, 25)
SendMailNameEditBox:SetPoint("TOPLEFT", SendMailFrame, "TOPLEFT", 90, -30)
SendMailSubjectEditBox = CreateFrame("EditBox", "SendMailSubjectEditBox", SendMailFrame)
SendMailScrollFrame = CreateFrame("Frame", "SendMailScrollFrame", SendMailFrame)
SendMailScrollChildFrame = CreateFrame("Frame", "SendMailScrollChildFrame", SendMailScrollFrame)
SendMailHorizontalBarLeft = SendMailFrame:CreateTexture("SendMailHorizontalBarLeft", "BACKGROUND")
SendMailHorizontalBarLeft:SetPoint("TOPLEFT", SendMailFrame, "TOPLEFT", 2, -337)
SendMailHorizontalBarLeft2 = SendMailFrame:CreateTexture("SendMailHorizontalBarLeft2", "BACKGROUND")
SendStationeryBackgroundLeft = SendMailScrollFrame:CreateTexture("SendStationeryBackgroundLeft", "BACKGROUND")
SendStationeryBackgroundRight = SendMailScrollFrame:CreateTexture("SendStationeryBackgroundRight", "BACKGROUND")
SendMailMailButton = CreateFrame("Button", "SendMailMailButton", SendMailFrame)
SendMailMailButton:SetSize(80, 22)
SendMailMailButton:SetText("Send")
function UnitLevel() return 20 end
local realUnitName = UnitName
function UnitName(u) if u == "player" then return "Lola Elle" end return realUnitName(u) end

-- the bags (a stack: locked while on the cursor or in the mail), the cursor, the mail
local BAGS = {}
for slot = 1, 16 do BAGS[slot] = { id = 2447, count = slot } end -- (Peacebloom: 16 stacks, its count its slot)
BAGS[17] = { id = 765, count = 5 }
BAGS[18] = { id = 6948, count = 1, bound = true }
local function Bag(bag, slot) return bag == 0 and BAGS[slot] or nil end
local cursor
C_Container = {
  GetContainerNumSlots = function(bag) return bag == 0 and 20 or 0 end,
  GetContainerItemInfo = function(bag, slot)
    local it = Bag(bag, slot)
    if it then return { itemID = it.id, stackCount = it.count, isLocked = it.locked or false, iconFileID = 100 + it.id,
      quality = 1, isBound = it.bound or false } end
  end,
  PickupContainerItem = function(bag, slot)
    local it = Bag(bag, slot)
    if it and not it.locked then cursor = slot; it.locked = true end
  end,
  UseContainerItem = function() end, -- (the mail full: nothing)
}
function GetCursorInfo() if cursor then return "item", BAGS[cursor].id end end
function ClearCursor() if cursor then BAGS[cursor].locked = nil end cursor = nil end
local attached = {}
function HasSendMailItem(i) return attached[i] ~= nil end
function ClickSendMailItemButton(i, clear)
  if clear then
    if attached[i] then BAGS[attached[i]].locked = nil end
    attached[i] = nil
  elseif cursor then
    attached[i] = cursor
    cursor = nil
  end
end
for i = 1, 12 do
  local b = CreateFrame("Button", "SendMailAttachment" .. i, SendMailFrame)
  b:SetSize(37, 37)
  b.GetID = function() return i end
end
-- the game's update: two rows, the bar under the letter
function SendMailFrame_Update()
  for i = 1, 12 do
    local row, col = math.floor((i - 1) / 7), (i - 1) % 7
    _G["SendMailAttachment" .. i]:SetPoint("TOPLEFT", SendMailFrame, "BOTTOMLEFT", 15 + 45 * col, 127 + 44 * (1 - row))
  end
  SendMailScrollFrame:SetHeight(154)
  SendMailHorizontalBarLeft2:SetPoint("TOPLEFT", SendMailFrame, "BOTTOMLEFT", 2, 191)
end

function GetSendMailItem(i) local slot = attached[i] if slot then return "item", BAGS[slot].id, 1, BAGS[slot].count, 1 end end
local asking = false
function StaticPopup_Visible(which) return asking and which == "CONFIRM_MAIL_ITEM_UNREFUNDABLE" end
C_Item = { GetItemNameByID = function(id) return ({ [2447] = "Peacebloom", [765] = "Silverleaf" })[id] end }
GameTooltip.SetBagItem = function(self, bag, slot) self._bagItem = bag .. ":" .. slot end

-- the mail sent: answered by the game (or not); its items gone from the bags; the mail emptied
local sent, answer = {}, true
local function Reset()
  for i = 1, 12 do
    if attached[i] then BAGS[attached[i]] = nil end
    attached[i] = nil
  end
  SendMailNameEditBox:SetText("")
  SendMailSubjectEditBox:SetText("")
  SendMailFrame_Update()
end
function SendMail(to, subject, body)
  local items = {}
  for i = 1, 12 do if attached[i] then items[#items + 1] = attached[i] end end
  sent[#sent + 1] = { to = to, subject = subject, body = body, items = table.concat(items, ",") }
  if answer then C_Timer.After(0, function() Reset(); M.Fire("MAIL_SEND_SUCCESS") end) end
end
local cod, money = 0, 0
function SetSendMailCOD(v) cod = v end
function SetSendMailMoney(v) money = v end
-- Send clicked: the game's own (its PreClick first)
local function ClickSend(subject)
  if subject then SendMailSubjectEditBox:SetText(subject) end
  local pre = SendMailMailButton._scripts and SendMailMailButton._scripts.PreClick
  if pre then pre(SendMailMailButton, "LeftButton") end
  SendMail(SendMailNameEditBox:GetText(), SendMailSubjectEditBox:GetText(), "a letter")
end

local function Run() while M.timers and #M.timers > 0 do M.RunTimer() end end
local function Attach(slot)
  for i = 1, 12 do
    if not attached[i] then
      C_Container.PickupContainerItem(0, slot)
      ClickSendMailItemButton(i)
      return
    end
  end
end
local function Extra(i) return _G["ClaraMailExtraSlot" .. i] end
local function ExtraShown()
  local n = 0
  for i = 1, 30 do if Extra(i) and Extra(i):IsShown() then n = n + 1 end end
  return n
end
local function H() return math.floor(MailFrame:GetHeight() + .5) end
local function Point(f) local _, _, _, x, y = f:GetPoint(1) return x .. "," .. y end
local function Queued()
  local t = {}
  for i = 1, 30 do
    local b = Extra(i)
    if b and b:IsShown() and b.icon:IsShown() then t[#t + 1] = b.count:GetText() end
  end
  return table.concat(t, " ")
end

-- the bag window, as the game draws it: an item greyed while locked (SetItemButtonDesaturated)
function GetItemButtonIconTexture(button) return button.icon end
function SetItemButtonDesaturated(button, desaturated)
  local icon = GetItemButtonIconTexture(button)
  if icon then icon:SetDesaturated(desaturated) end
end
local bagFrame = CreateFrame("Frame", "ContainerFrame1", UIParent)
bagFrame.buttons = {}
for slot = 1, 20 do
  local b = CreateFrame("Button", nil, bagFrame)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.GetBagID = function() return 0 end
  b.GetID = function() return slot end
  bagFrame.buttons[slot] = b
end
function bagFrame:EnumerateValidItems() return ipairs(self.buttons) end
function ContainerFrameUtil_EnumerateContainerFrames() return ipairs({ bagFrame }) end
local function GameUpdate() -- (the game redraws its bag: each item greyed while locked)
  for slot, b in ipairs(bagFrame.buttons) do SetItemButtonDesaturated(b, BAGS[slot] ~= nil and BAGS[slot].locked == true) end
end
local function Grey(slot) return bagFrame.buttons[slot].icon._desat == true end

local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
local Mail, L = ns.Mail, ns.L
M.Fire("MAIL_SHOW")
SendMailFrame:Show()
SendMailFrame_Update()

local notices = {}
if Mail then Mail.Notice = function(t) notices[#notices + 1] = t end end
if not ns.MailGuardReport then out("(no mail guard in this version)"); out(""); out("0 failure(s)"); return end

out("== an answer: nothing done")
SendMailNameEditBox:SetText("Bob")
Attach(1); Attach(2)
answer = true
ClickSend("Peacebloom")
Run()
check(#sent == 1 and attached[1] == nil and #notices == 0, "sent once, emptied by the game")

out("== no answer from the game: the items taken off and put back, the mail sent again")
SendMailNameEditBox:SetText("Bob")
Attach(3); Attach(5)
local before = tostring(attached[1]) .. "," .. tostring(attached[2])
answer = false
local cleared = 0
local click = ClickSendMailItemButton
ClickSendMailItemButton = function(i, clear) if clear then cleared = cleared + 1 end return click(i, clear) end
ClickSend("Peacebloom (3)")
answer = true
Run()
check(cleared == 2, "both taken off: " .. cleared)
check(#sent == 3 and sent[3].to == "Bob" and sent[3].subject == "Peacebloom (3)" and sent[3].items == "3,5",
  "sent again: to Bob, its subject, its items back in their slots (" .. tostring(sent[3] and sent[3].items) .. ", before " .. before .. ")")
check(attached[1] == nil and #notices == 0, "then sent (the game's answer): nothing more said")
local report = ns:MailGuardReport()
check(report and report:find("no answer", 1, true) and report:find("sent", 1, true), "/cl souris: " .. tostring(report))

out("== still no answer: Send lit, the player told")
SendMailNameEditBox:SetText("Bob")
Attach(6)
answer = false
SendMailMailButton:Disable()
ClickSend("Peacebloom (6)")
Run()
check(#sent == 5 and SendMailMailButton:IsEnabled() and notices[#notices] == L.MAIL_GUARD_CLICK, "tried once more, then a click asked")
ClickSendMailItemButton(1, true)

out("== the game asking (an item's refund): waited for")
SendMailNameEditBox:SetText("Bob")
Attach(7)
asking = true
local n, c0 = #sent, cleared
ClickSend("Peacebloom (7)")
for _ = 1, 3 do M.RunTimer() end
check(#sent == n + 1 and cleared == c0, "nothing taken off while it asks")
asking = false
M.Fire("MAIL_FAILED")
Run()
check(#sent == n + 1, "the game's answer (failed): nothing more done")

out("")
out(fails .. " failure(s)")
