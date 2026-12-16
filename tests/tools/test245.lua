-- The mail recipients window's scroll bar (Modules/Mail/MailUI.lua), in the game's own look (MinimalScrollBar: its
-- arrows, track and thumb atlases): the thumb as long as the share of the list shown (the whole track when the list
-- fits, shorter as the list grows, never under 23), at the top, then lower as the list scrolls (the arrows, the wheel);
-- dragged, the list follows; a click on the track below or above it, a page; the arrows grey at either end.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
local function near(a, b, e) return a and b and math.abs(a - b) <= (e or 0.6) end

GetBuildInfo = function() return "1.60.1", "71427", "Dec 14 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, classicui = false, luna = false } }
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
function SendMail() end
function UnitLevel() return 2 end
local now = 1000
time = function() return now end

local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
local Mail = ns.Mail
local recipients = {}
local function Names(n)
  for k in pairs(ClaraMailDB.recipients) do ClaraMailDB.recipients[k] = nil end
  for i = 1, n do
    local name = ("Name%02d Moon"):format(i)
    ClaraMailDB.recipients[name:lower()] = { name = name, last = 2000 - i, cats = {} }
  end
  ClaraMailDB.order = nil
  if Mail.Changed then Mail.Changed() end
end
Names(6) -- (2 lines of 3: the list fits)
M.Fire("MAIL_SHOW")
local panel = Mail.panel
Mail.toggle:Click()
check(panel:IsShown(), "the recipients window open")
local bar = panel.scrollBar
check(bar and bar.track and bar.thumb and bar.up and bar.down, "its scroll bar: arrows, track, thumb")
if not bar then out(fails .. " failure(s)"); return fails end
local track, thumb, up, down = bar.track, bar.thumb, bar.up, bar.down

out("== the game's look")
check(up.Texture._atlas == "minimal-scrollbar-arrow-top" and down.Texture._atlas == "minimal-scrollbar-arrow-bottom",
  "the arrows: the game's minimal ones (" .. tostring(up.Texture._atlas) .. ")")
check(thumb.Begin._atlas == "minimal-scrollbar-small-thumb-top" and thumb.Middle._atlas == "minimal-scrollbar-small-thumb-middle",
  "the thumb: the game's (" .. tostring(thumb.Middle._atlas) .. ")")
check(track:GetWidth() == 8 and thumb:GetWidth() == 8, "8 wide, as the game's")
local TH = track:GetHeight()
check(TH > 60 and near(track:GetTop(), up:GetBottom() - 4) and near(track:GetBottom(), down:GetTop() + 4),
  "the track between the arrows (" .. TH .. " high)")

out("== a short list: the thumb the whole track")
check(near(thumb:GetHeight(), TH) and near(thumb:GetTop(), track:GetTop()), "6 names (2 lines): the thumb " .. thumb:GetHeight() .. " of " .. TH)
check(not up:IsEnabled() and not down:IsEnabled() and up.Texture._desat and down.Texture._desat, "both arrows grey")

out("== a long list: shorter, at the top")
Names(30) -- (10 lines, 5 shown)
check(near(thumb:GetHeight(), math.floor(TH * 5 / 10 + 0.5)), "30 names (10 lines, 5 shown): half the track (" .. thumb:GetHeight() .. ")")
check(near(thumb:GetTop(), track:GetTop()), "at the top")
check(not up:IsEnabled() and down:IsEnabled() and not down.Texture._desat, "the down arrow on, the up one grey")
Names(150) -- (50 lines)
check(near(thumb:GetHeight(), 23), "150 names (50 lines): never under 23 (" .. thumb:GetHeight() .. ")")
Names(60) -- (20 lines, 5 shown: a quarter)
local size = thumb:GetHeight()
check(near(size, math.floor(TH * 5 / 20 + 0.5)), "60 names (20 lines): a quarter (" .. size .. ")")

out("== scrolled: the thumb follows")
down:Click()
local room = TH - size
check(near(track:GetTop() - thumb:GetTop(), room * 1 / 15), "a row down: the thumb a fifteenth of the way (" .. (track:GetTop() - thumb:GetTop()) .. ")")
check(up:IsEnabled(), "the up arrow on")
for _ = 1, 20 do down:Click() end
check(near(thumb:GetBottom(), track:GetBottom()) and not down:IsEnabled(), "at the end: the thumb at the bottom, the down arrow grey")
panel.wheel:GetScript("OnMouseWheel")(panel.wheel, 1)
check(near(track:GetTop() - thumb:GetTop(), room * 14 / 15), "the wheel up a row: the thumb a row higher")

out("== a click on the track: a page")
for _ = 1, 20 do up:Click() end
check(near(thumb:GetTop(), track:GetTop()), "back at the top")
local sc = track:GetEffectiveScale() -- (the cursor in screen pixels, as the game gives it)
M.cursorX, M.cursorY = (track:GetLeft() + 4) * sc, (track:GetBottom() + 2) * sc
track:GetScript("OnMouseDown")(track, "LeftButton")
check(near(track:GetTop() - thumb:GetTop(), room * 5 / 15), "below the thumb: 5 rows down (" .. (track:GetTop() - thumb:GetTop()) .. ")")
M.cursorY = (track:GetTop() - 1) * sc
track:GetScript("OnMouseDown")(track, "LeftButton")
check(near(thumb:GetTop(), track:GetTop()), "above it: 5 rows up")

out("== dragged: the list follows")
local function FirstName()
  for _, f in ipairs(M.frames) do
    if f._parent == panel and f._kind == "Button" and f.entry and f:IsShown() then
      local l, t = f:GetLeft(), f:GetTop()
      if not best or t > best.t + 0.5 or (math.abs(t - best.t) <= 0.5 and l < best.l) then best = { f = f, l = l, t = t } end
    end
  end
  local b = best; best = nil
  return b and b.f.entry.name
end
check(FirstName() == "Name01 Moon", "the first name at the top: " .. tostring(FirstName()))
M.cursorY = (thumb:GetTop() - 5) * sc
thumb:GetScript("OnMouseDown")(thumb, "LeftButton")
check(thumb.Middle._atlas == "minimal-scrollbar-small-thumb-middle-down", "pressed: the game's pressed thumb")
M.cursorY = M.cursorY - room / 3 * sc -- (a third of the way: 5 rows of 15)
M.Frame(0.02)
check(near(track:GetTop() - thumb:GetTop(), room * 5 / 15), "a third down: the thumb there")
check(FirstName() == "Name16 Moon", "the list 5 rows down: " .. tostring(FirstName()))
M.cursorY = M.cursorY - 10 * room * sc
M.Frame(0.02)
check(near(thumb:GetBottom(), track:GetBottom()), "dragged past the end: at the bottom, no further")
thumb:GetScript("OnMouseUp")(thumb, "LeftButton")
M.cursorY = M.cursorY + 10 * room * sc
M.Frame(0.02)
check(near(thumb:GetBottom(), track:GetBottom()) and thumb.Middle._atlas == "minimal-scrollbar-small-thumb-middle",
  "let go: the list stays, the thumb as before")

out("== the list fits again: the whole track, nothing to drag")
Names(3)
check(near(thumb:GetHeight(), TH) and near(thumb:GetTop(), track:GetTop()), "3 names: the thumb the whole track")
thumb:GetScript("OnMouseDown")(thumb, "LeftButton")
check(thumb.grab == nil, "a press does nothing")

out(string.format("\n%d failure(s)", fails))
return fails
