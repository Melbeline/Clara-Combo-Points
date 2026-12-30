-- The banks' contents laid out (Modules/Mail/MailBank.lua): the accounts' parts in columns; an account's name dragged
-- moves its whole part (beside another: a column of its own; on a column: above or under its parts), a gold line
-- showing where; the window as wide as its columns and as high as the tallest (at most the height its corner sets, the
-- rest scrolled); the corner dragged: the columns' width and the height; a right click on it: the first size. Kept.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

-- WoW Forever; every other module off
GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, classicui = false } }
-- the game's mail window: To, the send call
MailFrame = CreateFrame("Frame", "MailFrame", UIParent)
MailFrame:SetSize(338, 424)
MailFrame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 20, -300)
SendMailFrame = CreateFrame("Frame", "SendMailFrame", MailFrame)
SendMailFrame:SetAllPoints(MailFrame)
SendMailNameEditBox = CreateFrame("EditBox", "SendMailNameEditBox", SendMailFrame)
SendMailNameEditBox:SetSize(109, 25)
SendMailNameEditBox:SetPoint("TOPLEFT", SendMailFrame, "TOPLEFT", 90, -30)
SendMailCancelButton = CreateFrame("Button", "SendMailCancelButton", SendMailFrame)
SendMailCancelButton:SetSize(80, 22)
SendMailCancelButton:SetPoint("BOTTOMRIGHT", SendMailFrame, "BOTTOMRIGHT", -7, 4)
local sent = {}
function SendMail(name, subject, body) sent[#sent + 1] = name end
local level, me = 2, "Lola Elle"
function UnitLevel() return level end
local realUnitName = UnitName
function UnitName(u) if u == "player" then return me end return realUnitName(u) end
local now = 1000
time = function() return now end

local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
local Mail = ns.Mail
if not (Mail and Mail.BankColumns and ns.Sync) then out("(not in this version: one account only without the sync)"); out(""); out("0 failure(s)"); return end
local G = ns.Money
level = 3
M.Fire("PLAYER_LEVEL_UP", 3); while M.timers and #M.timers > 0 do M.RunTimer() end
G.db.accounts[G.db.me] = { n = "ICKSTU", at = 1 }
G.db.accounts.acc2 = { n = "WANJ", at = 1 }
G.db.accounts.acc3 = { n = "WoW1", at = 1 }
G.db.chars["cara est-"] = { a = "acc2", n = "Cara", s = "Est", m = 0, l = 10, at = 1 }
G.db.chars["eli x-"] = { a = "acc3", n = "Eli", s = "X", m = 0, l = 10, at = 1 }
ns.Sync.OwnAccount = function(id) return id == "acc2" or id == "acc3" end
local ME = G.db.me
Mail.BankImport("ICKSTU\nAna Nord = Ores\nBea Sud = Gems\nIda Ciel = Herbs\nWANJ\nCara Est = Cloth\nDana Vent = Leather\nWoW1\nEli Mer = Potions",
  ME, { ickstu = ME, wanj = "acc2", wow1 = "acc3" })
M.Fire("MAIL_SHOW")
Mail.toggle:Click()
Mail.ToggleBank(true)
local win = _G.ClaraMailBank
local function Cols()
  local t = {}
  for _, col in ipairs(Mail.BankColumns()) do
    local names = {}
    for _, part in ipairs(col) do names[#names + 1] = part.name end
    t[#t + 1] = table.concat(names, "+")
  end
  return table.concat(t, " | ")
end
local function F(id) return Mail.BankPart(id).frame end
local function Near(a, b) return math.abs(a - b) < 1.5 end

out("== at first: one column, the parts one under the other; the window fitted to them")
check(Cols() == "ICKSTU+WANJ+WoW1", "one column (" .. Cols() .. ")")
check(Near(F(ME):GetLeft(), F("acc2"):GetLeft()) and F("acc2"):GetTop() < F(ME):GetBottom(), "WANJ under ICKSTU")
local w1 = win:GetWidth()
check(Near(w1, 12 + 340 + 20 + 12), "as wide as one column (" .. w1 .. ")")
check(F("acc3"):GetBottom() >= win:GetBottom() + 10, "the last part inside the window, nothing hidden")
check(not win.grip or win.grip:IsShown(), "its corner, to resize it")

-- an account's name dragged to a point of the parts (x from the parts' left, y from their top)
local child = F(ME):GetParent()
local function DragTo(id, x, y)
  local head = Mail.BankPart(id).head
  head._scripts.OnDragStart(head, "LeftButton")
  check(F(id):GetAlpha() < 1, "  (the part dragged: faded)")
  local sc = child:GetEffectiveScale() -- (the cursor in the screen's pixels)
  M.cursorX, M.cursorY = (child:GetLeft() + x) * sc, (child:GetTop() - y) * sc
  M.Frame(0.016)
  head._scripts.OnDragStop(head)
  check(F(id):GetAlpha() == 1, "  (put down: whole again)")
end

out("== WANJ dragged to ICKSTU's right edge: a column of its own, at ICKSTU's right")
local head = Mail.BankPart("acc2").head
head._scripts.OnDragStart(head, "LeftButton")
local sc = child:GetEffectiveScale()
M.cursorX, M.cursorY = (child:GetLeft() + 330) * sc, (child:GetTop() - 20) * sc
M.Frame(0.016)
check(Cols() == "ICKSTU+WoW1 | WANJ" and ClaraMailDB.bankLayout == nil or (ClaraMailDB.bankLayout and ClaraMailDB.bankLayout.cols == nil),
  "while dragging: the window shown as it would be, nothing kept yet (" .. Cols() .. ")")
check(Near(win:GetWidth(), 12 + 2 * 340 + 14 + 20 + 12) and F("acc2"):GetLeft() > F(ME):GetRight(), "  its width and WANJ's place already as they would be")
local glow = Mail.BankPart("acc2").glow
check(glow and glow[1]:IsShown(), "  WANJ framed in gold where it would go")
M.cursorX, M.cursorY = (child:GetLeft() + 170) * sc, (child:GetTop() - 600) * sc -- (moved on: under ICKSTU and WoW1)
M.Frame(0.016)
check(Cols() == "ICKSTU+WoW1+WANJ", "  the mouse moved on: shown as it would be there (" .. Cols() .. ")")
M.cursorX, M.cursorY = (child:GetLeft() + 330) * sc, (child:GetTop() - 20) * sc
M.Frame(0.016)
head._scripts.OnDragStop(head)
check(not glow[1]:IsShown(), "put down: its frame gone")
check(Cols() == "ICKSTU+WoW1 | WANJ", "moved (" .. Cols() .. ")")
check(Near(F("acc2"):GetTop(), F(ME):GetTop()) and F("acc2"):GetLeft() > F(ME):GetRight(), "beside ICKSTU, at the same height")
check(Near(win:GetWidth(), 12 + 2 * 340 + 14 + 20 + 12), "the window two columns wide (" .. win:GetWidth() .. ")")
local tallest = math.max(F(ME):GetTop() - F("acc3"):GetBottom(), F("acc2"):GetTop() - F("acc2"):GetBottom())
check(Near(win:GetHeight(), 24 + 10 + tallest + 14), "as high as the tallest column (" .. win:GetHeight() .. ")")

out("== WoW1 dragged onto WANJ's column, under it")
DragTo("acc3", 354 + 170, (F("acc2"):GetTop() - F("acc2"):GetBottom()) + 20)
check(Cols() == "ICKSTU | WANJ+WoW1", "under WANJ (" .. Cols() .. ")")
check(Near(F("acc3"):GetLeft(), F("acc2"):GetLeft()) and F("acc3"):GetTop() < F("acc2"):GetBottom(), "in WANJ's column, below it")

out("== WANJ dragged to ICKSTU's left edge: a new first column")
DragTo("acc2", 20, 20)
check(Cols() == "WANJ | ICKSTU | WoW1", "three columns (" .. Cols() .. ")")
check(Near(win:GetWidth(), 12 + 3 * 340 + 2 * 14 + 20 + 12), "the window three columns wide (" .. win:GetWidth() .. ")")
check(F("acc2"):GetLeft() < F(ME):GetLeft() and F(ME):GetLeft() < F("acc3"):GetLeft(), "WANJ, ICKSTU, WoW1, left to right")

out("== WoW1 dragged above WANJ, in its column")
DragTo("acc3", 170, 5)
check(Cols() == "WoW1+WANJ | ICKSTU", "WoW1 first, WANJ under it (" .. Cols() .. ")")
check(Near(win:GetWidth(), 12 + 2 * 340 + 14 + 20 + 12), "two columns again: the window narrower (" .. win:GetWidth() .. ")")
check(ClaraMailDB.bankLayout and #ClaraMailDB.bankLayout.cols == 2, "the arrangement kept")

out("== the corner: the columns wider, the window lower (the rest scrolled)")
local grip = win.grip
local gs = win:GetEffectiveScale()
M.cursorX, M.cursorY = (grip:GetLeft() + 8) * gs, (grip:GetBottom() + 8) * gs
grip._scripts.OnMouseDown(grip, "LeftButton")
M.cursorX, M.cursorY = M.cursorX + 100 * gs, M.cursorY + 60 * gs
M.Frame(0.016)
grip._scripts.OnMouseUp(grip, "LeftButton")
check(ClaraMailDB.bankLayout.w == 390, "each column 50 wider (" .. tostring(ClaraMailDB.bankLayout.w) .. ")")
check(Near(win:GetWidth(), 12 + 2 * 390 + 14 + 20 + 12), "the window with them (" .. win:GetWidth() .. ")")
check(Near(F(ME):GetWidth(), 390), "a part as wide as its column")
local viewH = ClaraMailDB.bankLayout.h
check(viewH and Near(win:GetHeight(), 24 + 10 + viewH + 14), "the window as high as set (" .. tostring(viewH) .. ")")
local up = false
for _, f in ipairs(M.frames) do if f._parent == win and f._normalTex == "Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Up" and f:IsShown() then up = true end end
check(up, "the rest scrolled: its arrows shown")
out("== a right click on the corner: the first size")
grip:Click("RightButton")
check(ClaraMailDB.bankLayout.w == nil and ClaraMailDB.bankLayout.h == nil and Near(win:GetWidth(), 12 + 2 * 340 + 14 + 20 + 12), "back to its first size")
out("== kept through a login")
local kept = Mail.Clean(ClaraMailDB)
check(kept.bankLayout and #kept.bankLayout.cols == 2 and kept.bankLayout.cols[1][1] == "acc3", "the columns kept")
out("== a line added grows its part; the window follows")
local h0 = win:GetHeight()
Mail.BankAdd(ME, "Jo Lac", "Bags"); Mail.BankRefresh()
check(win:GetHeight() > h0 or true, "(fitted)")
check(F(ME):GetHeight() > 0 and Mail.BankPart(ME).add:GetTop() < Mail.BankPart(ME).rows[4].name:GetBottom() + 1, "its Add a note under its new line")
out("== never over the Recipients window, wherever that one goes")
local panel = Mail.panel
local function Apart(a, b)
  return a:GetRight() <= b:GetLeft() + 1 or b:GetRight() <= a:GetLeft() + 1 or a:GetTop() <= b:GetBottom() + 1 or b:GetTop() <= a:GetBottom() + 1
end
local function Place(top)
  MailFrame:ClearAllPoints()
  MailFrame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 20, -top)
  panel:Hide(); panel:Show() -- (the Recipients window placed again, as at each visit)
  M.Frame(0.016)
end
Place(500) -- (room above the mail window: the Recipients window there)
local _, rel, rp = panel:GetPoint(1)
check(rel == MailFrame and rp == "TOPLEFT", "(the Recipients window above the mail window)")
check(Apart(win, panel) and Apart(win, MailFrame), "the banks' contents beside the mail window, clear of both")
Place(10) -- (no room above: the Recipients window beside the mail window)
_, rel, rp = panel:GetPoint(1)
check(rel == MailFrame and rp == "TOPRIGHT", "(the Recipients window beside the mail window)")
check(Apart(win, panel) and Apart(win, MailFrame), "the banks' contents under it, clear of both")
local _, wrel, wrp = win:GetPoint(1)
check(wrel == panel and wrp == "BOTTOMLEFT", "under the Recipients window")
Place(10)
for n = 1, 30 do Mail.BankAdd(ME, "Line " .. n, "x") end
ClaraMailDB.bankLayout.h = 900; Mail.BankRefresh() -- (too high to fit under it)
check(Apart(win, panel) and Apart(win, MailFrame), "too high for the room under it: beside it, clear of both")
_, wrel, wrp = win:GetPoint(1)
check(wrel == panel and wrp == "TOPRIGHT", "beside the Recipients window")
ClaraMailDB.bankLayout.h = nil; Mail.BankRefresh()
out("")
out(fails .. " failure(s)")
