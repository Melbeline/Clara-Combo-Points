-- The banks' contents (Modules/Mail/MailBank.lua): Notes, after the Recipients window's category buttons, opens a sheet
-- by WoW account (its name over it), each line a character and what it holds; a click on a name: in To; a right click
-- on a name: rename, remove the line; on what it holds: edit, clear; Add a line under each part; lines pasted at once;
-- the note shown in the names' tooltips. On the player's own accounts (ICKSTU, WANJ, the WoW accounts linked to them):
-- every own account's part; on anyone else's: only this account's, empty at first. Kept through logins.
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
if not (Mail and Mail.ToggleBank) then out("(no banks' contents in this version)"); out(""); out("0 failure(s)"); return end
local G = ns.Money
level = 3
M.Fire("PLAYER_LEVEL_UP", 3); while M.timers and #M.timers > 0 do M.RunTimer() end
M.Fire("MAIL_SHOW")
local panel = Mail.panel
Mail.toggle:Click()
check(panel:IsShown(), "(the Recipients window open)")
local tp, _, trp = panel.TitleContainer.TitleText:GetPoint(1)
check(tp == "CENTER", "Recipients: its title centred (in the middle of the title bar, or of the room left of Export)")
local function Labels() return table.concat(Mail.BankLines(), " | ") end

out("== someone else's account: only this account's part, empty, Add a line")
G.db.accounts[G.db.me] = { n = "OTHERACC", at = 1 }
local notes, friend
for _, f in ipairs(M.frames) do
  if f._parent == panel and f.GetText and f:IsShown() then
    if f:GetText() == "Notes" then notes = f elseif f:GetText() == "Customer" then friend = f end
  end
end
check(notes ~= nil, "a Notes button after the category buttons")
local sameLine = friend and notes and math.abs(notes:GetTop() - friend:GetTop()) < 1 and notes:GetLeft() > friend:GetRight()
local nextLine = friend and notes and notes:GetTop() < friend:GetBottom() + 1 and math.abs(notes:GetLeft() - (panel:GetLeft() + 12)) < 1
check(sameLine or nextLine, "after the last one (Customer), or at the start of the next line when no room is left")
notes:Click()
local win = _G.ClaraMailBank
check(win and win:IsShown() and ClaraMailDB.bankOpen == true, "a click: the banks' contents shown (kept open for next time)")
check(win.TitleContainer.TitleText:GetText() == "Bank contents", "its title")
check(Labels() == "[OTHERACC] | +", "only this account's part, empty, its Add button (" .. Labels() .. ")")

out("== the player's own accounts: every own account's part, in order")
G.db.accounts[G.db.me] = { n = "ICKSTU", at = 1 }
G.db.accounts.acc2 = { n = "WANJ", at = 1 }
G.db.accounts.acc3 = { n = "WoW1", at = 1 }
G.db.accounts.acc4 = { n = "OTHERACC", at = 1 } -- (the friend's, on this computer: not one of the player's)
G.db.chars["cara est-"] = { a = "acc2", n = "Cara", s = "Est", m = 0, l = 10, at = 1 }
G.db.chars["miss x-"] = { a = "acc3", n = "Miss", s = "X", m = 0, l = 10, at = 1 }
G.db.chars["zed zed-"] = { a = "acc4", n = "Zed", s = "Zed", m = 0, l = 10, at = 1 }
local mine = { acc2 = true, acc3 = true }
if ns.Sync then ns.Sync.OwnAccount = function(id) return mine[id] == true end end
check(ns.OwnersAccount(), "(one of the player's accounts)")
Mail.BankRefresh()
local sync = ns.Sync ~= nil
local expect = sync and "[ICKSTU] | + | [WANJ] | + | [WoW1] | +" or "[ICKSTU] | +"
check(Labels() == expect, "ICKSTU, WANJ, WoW1, each with its Add button; the friend's left out (" .. Labels() .. ")")

out("== lines pasted at once, by account")
local box = Mail.UI.TextBox()
win.import:Click()
check(box:IsShown() and box.onAction, "Import: the text box")
box.onAction("ICKSTU\nAna Nord = Ores\nBea Sud = Gems\n[WANJ]\nCara Est = Cloth\nDana Vent\tLeather\n")
expect = sync and "[ICKSTU] | Ana Nord: Ores | Bea Sud: Gems | + | [WANJ] | Cara Est: Cloth | Dana Vent: Leather | + | [WoW1] | +"
  or "[ICKSTU] | Ana Nord: Ores | Bea Sud: Gems | Cara Est: Cloth | Dana Vent: Leather | +"
check(Labels() == expect, "imported, each under its account (" .. Labels() .. ")")
box.onAction("[ICKSTU]\nBea Sud = Rare gems")
check(Labels():find("Bea Sud: Rare gems", 1, true) and not Labels():find("Gems |", 1, true), "a name already there: what it holds replaced")
if sync then check(ClaraMailDB.st.b[G.db.me] == now, "stamped for the sync") end

out("== the names' tooltips: the note")
check(Mail.Note("Dana Vent") == "Leather", "the note of its line")
Mail.SetCategory("Dana Vent", "bankalt", true) -- (in the Recipients list too)
Mail.SetNote("Dana Vent", "Leather and hides")
local _, _, row = Mail.BankFind("Dana Vent")
check(row and row.t == "Leather and hides", "a note set on the name: its line's, the same")

out("== a click on a name: in To; a right click: rename, remove")
local function LineOf(name)
  for _, l in ipairs(Mail.BankCells()) do if l.name:IsShown() and l.name.entry.row.n == name then return l end end
end
local l = LineOf("Cara Est")
l.name:Click("LeftButton")
check(SendMailNameEditBox:GetText() == "Cara Est", "a click: in To")
l.name:Click("RightButton")
check(M.MenuItem("Rename") and M.MenuItem("Remove the line"), "a right click on the name: Rename, Remove the line")
M.MenuPick("Rename")
local ed = Mail.BankEditor()
check(ed and ed:IsShown() and ed:GetText() == "Cara Est", "rename: typed over the name")
ed:SetText("Cara Ouest"); ed._scripts.OnEnterPressed(ed)
check(LineOf("Cara Ouest") ~= nil and LineOf("Cara Est") == nil, "renamed")
LineOf("Cara Ouest").name:Click("RightButton"); M.MenuPick("Remove the line")
check(LineOf("Cara Ouest") == nil, "removed")

out("== a right click on what it holds: edit, clear")
l = LineOf("Ana Nord")
l.note:Click("RightButton")
check(M.MenuItem("Edit what it holds") and M.MenuItem("Clear what it holds"), "its menu")
M.MenuPick("Edit what it holds")
ed:SetText("Ore"); ed._scripts.OnEnterPressed(ed)
check(LineOf("Ana Nord").note.text:GetText() == "Ore", "edited")
LineOf("Ana Nord").note:Click("RightButton"); M.MenuPick("Clear what it holds")
check(LineOf("Ana Nord").note.text:GetText() == "", "cleared")
ed:SetText("x"); ed._scripts.OnEscapePressed(ed)

out("== Add a line: under the part, its name then what it holds")
local add
for _, c in ipairs(Mail.BankCells()) do if c.add:IsShown() and c.add.entry.add == G.db.me then add = c.add end end
check(add ~= nil, "ICKSTU's Add a line")
add:Click()
check(ed:IsShown() and ed:GetText() == "", "a new line: its name typed first")
ed:SetText("Eva Pluie"); ed._scripts.OnEnterPressed(ed)
check(ed:IsShown(), "then what it holds")
ed:SetText("Herbs"); ed._scripts.OnEnterPressed(ed)
check(Labels():find("Eva Pluie: Herbs | +", 1, true) ~= nil, "added at the end of ICKSTU's part (" .. Labels() .. ")")

out("== kept through a login")
local kept = Mail.Clean(ClaraMailDB)
local n = 0
for _, r in ipairs(kept.bank[G.db.me] or {}) do n = n + 1 end
check(n == (sync and 3 or 4) and kept.bankOpen == true, "the lines and the window left open, kept")
out("== the mailbox closed and opened again: shown as it was left")
M.Fire("MAIL_CLOSED"); win:Hide()
M.Fire("MAIL_SHOW")
check(win:IsShown(), "shown again")
out("")
out(fails .. " failure(s)")
