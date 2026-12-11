-- The mail recipients arranged by dragging (Modules/Mail): a name dragged, a copy of its button following the mouse,
-- the list showing where it would go (the name there faint and lit, the others moved aside); dropped on the names:
-- the player's arrangement kept, the sort chosen kept (no My order any more); dropped away or where it was: nothing
-- changed; held below the names: the list scrolls; the click of the release not taken as a click. The newest keeps the
-- priority: a mail sent puts its name first, top left, and moves every other one place on, the names placed by hand
-- too (never two names swapped: the user's Lia Moon / Clara Moon); a name mailed from another account's character
-- (the sync) first too. By category: its blocks in that order; the box off: no drag; the arrangement kept through a
-- reload (Clean); an earlier version's My order: its arrangement kept, the name mailed last first, sorted by Last
-- sent; its Last sent with an arrangement: newest first, the arrangement dropped.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, classicui = false } }
MailFrame = CreateFrame("Frame", "MailFrame", UIParent)
MailFrame:SetSize(338, 424)
MailFrame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 20, -300)
SendMailFrame = CreateFrame("Frame", "SendMailFrame", MailFrame)
SendMailFrame:SetAllPoints(MailFrame)
SendMailNameEditBox = CreateFrame("EditBox", "SendMailNameEditBox", SendMailFrame)
SendMailNameEditBox:SetSize(109, 25)
SendMailNameEditBox:SetPoint("TOPLEFT", SendMailFrame, "TOPLEFT", 90, -30)
function SendMail() end
function UnitLevel() return 10 end
local NAMES = { "Lia Moon", "Lola Elle", "Ana Sun", "Bea Star", "Cid Rock", "Dan Leaf", "Eve Rain", "Fay Wind",
  "Gus Hill", "Hal Snow", "Ivy Dale", "Jon Mist", "Kai Fern", "Lex Sand", "Mae Glow", "Ned Ash", "Ola Bay", "Pia Dew" }
local recipients = {}
for i, n in ipairs(NAMES) do recipients[n:lower()] = { name = n, last = 1000 - i, cats = {} } end
recipients["ana sun"].cats.friend = true; recipients["eve rain"].cats.friend = true
ClaraMailDB = { recipients = recipients }
local now = 100
GetTime = function() return now end
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
M.Fire("MAIL_SHOW")
local Mail = ns.Mail
local panel = Mail.panel
Mail.toggle:Click()
check(panel:IsShown(), "the window open")

-- The cells, in their order (rows of three); the names they show
local cells = {}
for _, f in ipairs(M.frames) do
  if f._parent == panel and f._kind == "Button" and f.RegisterForDrag and f:GetScript("OnDragStart") then cells[#cells + 1] = f end
end
local function Shown()
  local t = {}
  for _, b in ipairs(cells) do if b:IsShown() and b.entry then t[#t + 1] = b.entry.name end end
  return table.concat(t, ",")
end
local function Cell(name) for _, b in ipairs(cells) do if b:IsShown() and b.entry and b.entry.name == name then return b end end end
local ghost
local function Start(name)
  local b = Cell(name)
  M.CursorOn(b); M.mouseDown = true
  b:GetScript("OnDragStart")(b)
  ghost = _G.ClaraMailDragGhost
  return b
end
-- The mouse over the n-th place of the names (where the name dragged would go)
local function Move(slot)
  M.CursorOn(cells[slot])
  Mail.DragFollow(ghost, 0.01)
end
local function Drop(b)
  M.mouseDown = false
  b:GetScript("OnDragStop")(b)
end
local L = ns.L

out("== Last sent")
check(Shown():sub(1, 26) == "Lia Moon,Lola Elle,Ana Sun", "newest first (" .. Shown():sub(1, 40) .. ")")
check(Mail.db.sort == "last", "sorted by Last sent")

out("== dragged: where it would go, shown")
local from = Start("Ana Sun")
check(ghost and ghost:IsShown() and ghost:GetText() == "Ana Sun", "a copy of its button follows the mouse")
check(Cell("Ana Sun"):GetAlpha() < 1, "at its place: faint")
Move(1)
check(Shown():sub(1, 26) == "Ana Sun,Lia Moon,Lola Elle", "over the first place: first, the others moved one place on (" .. Shown():sub(1, 30) .. ")")
check(Cell("Ana Sun"):GetAlpha() < 1, "where it would go: faint")
check(Mail.db.sort == "last" and #Mail.db.order == 0, "nothing kept yet")
Move(3)
check(Shown():sub(1, 35) == "Lia Moon,Lola Elle,Ana Sun,Bea Star", "back over its own place: as it was")
Move(4)
check(Shown():sub(1, 35) == "Lia Moon,Lola Elle,Bea Star,Ana Sun", "over the fourth: there, after Bea Star")

out("== dropped")
Drop(from)
check(not ghost:IsShown(), "the copy gone")
check(Shown():sub(1, 35) == "Lia Moon,Lola Elle,Bea Star,Ana Sun", "it stays there")
check(Mail.db.sort == "last" and Mail.db.order[4] == "ana sun", "kept, still sorted by Last sent (" .. tostring(Mail.db.sort) .. ")")
check(L.MAIL_SORT_CUSTOM == nil, "no My order any more")
check(Cell("Ana Sun"):GetAlpha() == 1, "no longer faint")
local chosen = SendMailNameEditBox:GetText()
Cell("Bea Star"):Click()
check(SendMailNameEditBox:GetText() == chosen, "the release's click: not a click on a name")
now = now + 1
Cell("Bea Star"):Click()
check(SendMailNameEditBox:GetText() == "Bea Star", "a click later: the name in To")

out("== dropped where it was, or away")
local order = table.concat(Mail.db.order, ",")
from = Start("Lia Moon"); Move(2); Move(1); Drop(from)
check(table.concat(Mail.db.order, ",") == order, "back where it was: nothing changed")
from = Start("Lia Moon"); Move(2)
M.cursorX, M.cursorY = 5, 5 -- (far from the window)
Mail.DragFollow(ghost, 0.01)
check(Shown():sub(1, 18) == "Lia Moon,Lola Elle", "away from the names: shown as it was")
Drop(from)
check(table.concat(Mail.db.order, ",") == order, "dropped away: nothing changed")

out("== held below the names: the list scrolls")
from = Start("Lia Moon")
local last = cells[#cells]
M.CursorOn(last); M.cursorY = M.cursorY - 22 -- (under the last row)
local before = Shown()
for _ = 1, 40 do now = now + 0.01; Mail.DragFollow(ghost, 0.1) end
check(Shown() ~= before, "scrolled")
M.mouseDown = false; Mail.DragFollow(ghost, 0.01) -- (let go: seen by the copy)
check(not ghost:IsShown(), "let go: the drag over")
check(Mail.db.order[1] ~= "lia moon", "dropped further down: moved")

out("== a mail sent: first, the others one place on")
if not Mail.Clean then -- (a version without the saved data's check exposed)
  Mail.Clean = function(t) local saved = ClaraMailDB; ClaraMailDB = t; Mail.Init(); local c = Mail.db; ClaraMailDB = saved; Mail.Init(); return c end
end
Mail.db.sort = "last"; Mail.OnShow() -- (the mailbox opened again: at the top)
local function Names(n)
  local t = {}
  for name in Shown():gmatch("[^,]+") do t[#t + 1] = name; if #t == n then break end end
  return table.concat(t, ",")
end
local before = Names(6)
check(#Mail.db.order >= #NAMES and Mail.db.order[1] ~= "lia moon", "the arrangement as dropped (" .. before .. ")")
local third = before:match("^[^,]+,[^,]+,([^,]+)")
local one, two = before:match("^([^,]+),([^,]+)")
Mail.Record(third); Mail.Changed()
check(Names(4) == third .. "," .. one .. "," .. two .. "," .. before:match("^[^,]+,[^,]+,[^,]+,([^,]+)"),
  "the third mailed: first, the first two moved one place on, the fourth where it was (" .. Names(4) .. ")")
check(Mail.db.sort == "last", "still Last sent")
Mail.Record("Zed New"); Mail.Changed()
check(Names(4) == "Zed New," .. third .. "," .. one .. "," .. two, "a new name mailed: first, every other one place on (" .. Names(4) .. ")")
-- the user's case: Clara Moon first, Charlotte Moon, Lia Moon; a mail to Lia Moon: Lia, Clara, Charlotte (no swap)
local recip = {}
for i, n in ipairs({ "Clara Moon", "Charlotte Moon", "Lia Moon", "Lola Elle", "Xxjeanne Darkxx", "Satella Moon" }) do
  recip[n:lower()] = { name = n, last = 500 - i, cats = {} }
end
local c = Mail.Clean({ recipients = recip, sort = "custom",
  order = { "charlotte moon", "lia moon", "clara moon", "lola elle", "xxjeanne darkxx", "satella moon" } })
check(c.sort == "last" and c.order[1] == "clara moon" and c.order[2] == "charlotte moon" and c.order[3] == "lia moon",
  "an earlier My order: kept as it was shown, the name mailed last first, sorted by Last sent")
check(type(c.orderAt) == "number" and c.orderAt == 499, "its time: the newest mail's")
local saved = Mail.db
Mail.db = c
Mail.Record("Lia Moon")
local o = Mail.Arrangement()
check(table.concat(o, ",", 1, 4) == "lia moon,clara moon,charlotte moon,lola elle",
  "a mail to Lia Moon: Lia Moon first, Clara Moon one place right, no swap (" .. table.concat(o, ",", 1, 4) .. ")")
-- a mail from another account's character (the sync): its name first too, newest first
c.recipients["satella moon"].last = c.orderAt + 10
o = Mail.Arrangement()
check(o[1] == "satella moon" and o[2] == "lia moon", "a name mailed from another account: first (" .. table.concat(o, ",", 1, 3) .. ")")
Mail.Record("Lola Elle")
o = Mail.Arrangement()
check(table.concat(o, ",", 1, 3) == "lola elle,satella moon,lia moon", "then a mail here: first, the other account's second")
Mail.db = saved
local c2 = Mail.Clean({ recipients = recip, sort = "last", order = { "lia moon", "clara moon" } })
check(#c2.order == 0 and c2.orderAt == nil, "an earlier Last sent with an arrangement: newest first, the arrangement dropped")

out("== by category")
Mail.db.sort = "bycat"; Mail.Changed()
local s = Shown()
check(s:find("Ana Sun,Eve Rain", 1, true) or s:find("Eve Rain,Ana Sun", 1, true), "By category: its block")
Mail.Arrange(Mail.Moved(Mail.db.order, "ana sun", "eve rain", true)); Mail.Changed()
check(Shown():find("Eve Rain,Ana Sun", 1, true), "its names in the arrangement's order")
Mail.Record("Ana Sun"); Mail.Changed()
check(Shown():find("Ana Sun,Eve Rain", 1, true), "a mail: first in its block too")

out("== kept through a reload")
for _, sort in ipairs({ "last", "bycat" }) do
  local k = Mail.Clean({ recipients = Mail.db.recipients, categories = Mail.db.categories, sort = sort,
    order = Mail.db.order, orderAt = Mail.db.orderAt })
  check(k.sort == sort and #k.order == #Mail.db.order and k.orderAt == Mail.db.orderAt, sort .. ": the sort and the arrangement kept")
end
local k = Mail.Clean({ recipients = Mail.db.recipients, order = { "ana sun", 12, "nobody", "ana sun", "lia moon" }, orderAt = 5 })
check(#k.order == 2 and k.order[1] == "ana sun" and k.order[2] == "lia moon", "the arrangement checked: unknown and twice out")
local back = Mail.ReadExport(Mail.Export())
check(back and #back.order == #Mail.db.order and back.orderAt == Mail.db.orderAt, "exported and imported: the arrangement kept")

out("== the box off")
Mail.db.fixed = true
Mail.db.sort = "last"; Mail.Changed()
order = table.concat(Mail.db.order, ",")
from = Start(Cell(cells[1].entry.name).entry.name)
check(not (ghost and ghost:IsShown()), "no drag")
Drop(from)
check(table.concat(Mail.db.order, ",") == order, "nothing changed")
out("")
out(fails .. " failure(s)")
