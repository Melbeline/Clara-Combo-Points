-- Saved messages (Modules/SavedChat): Keep message in a chat name's menu (under Copy Chat Message; not for Battle.net),
-- the line kept with its author, time, channel and the character it was kept on; kept twice: once. Its page (Interface):
-- the authors with their counts (All first), the messages newest first, the search (a part of a word, capitals and
-- accents ignored; Exact match: whole words, accents still ignored), a message's cross, an author's cross (asked first),
-- Copy all shown (one line each). The General tab's menu: a line opening the page in Clara's window. The sync: a kind
-- of its own, deletions carried; the Windows script's file taken in at the login.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

function UnitNameUnmodified(u) if u == "player" then return "Lola", "Moon" end end
local now = 1800000000
GetServerTime = function() return now end
time = function() return now end
-- an older one kept on another of the player's accounts, brought by the Windows script; one deleted there
ClaraMoneyDB = { me = "acc1", accounts = { acc1 = { n = "ICKSTU", at = 1 } }, chars = {} }
ClaraSyncIncoming = { ["WANJ"] = {
  ClaraMoneyDB = { me = "acc2", accounts = { acc2 = { n = "WANJ", at = 2 } }, chars = {} },
  ClaraSyncDB = { key = "zzzzzzzzzzzzzzzz", mine = { ["Gus Gray-"] = true } },
  ClaraSavedChatDB = { msgs = { ["old-1"] = { a = "Yuna Bloom", x = "I can craft [Runecloth Bag]", t = now - 86400, k = "WHISPER",
    on = "Gus Gray", at = now - 86000 } }, gone = { ["gone-1"] = now - 10 } },
} }
ClaraSavedChatDB = { msgs = { ["gone-1"] = { a = "Old Name", x = "deleted elsewhere", t = 5, k = "SAY", at = now - 100 } } }

local lines = {}
C_ChatInfo = C_ChatInfo or {}
C_ChatInfo.GetChatLineText = function(id) return lines[id] end
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
for _ = 1, 300 do
  if ns.Sync and ns.Sync.On and ns.Sync.On() then break end
  if not ns.Sync then break end
  if M.timers and #M.timers > 0 then M.RunTimer() end
end
local SC, L = ns.SavedChat, ns.L
check(SC ~= nil and ns:QolRuns("savedchat"), "the module runs (on by default)")
local printed = {}
ns.Print = function(s) printed[#printed + 1] = tostring(s) end

if ns.Sync then
  out("== the Windows script's file")
  check(SC.db.msgs["old-1"] and SC.db.msgs["old-1"].a == "Yuna Bloom", "a message kept on WANJ taken in")
  check(SC.db.msgs["gone-1"] == nil and SC.db.gone["gone-1"], "one deleted there: deleted here too")
end

out("== Keep message, in a chat name's menu")
local function Menu(tag, ctx)
  local root = MenuUtil.CreateRootMenuDescription()
  root:CreateButton("Whisper")
  for _, fn in ipairs(M.menuModifiers[tag] or {}) do fn(UIParent, root, ctx) end
  return root
end
local function Find(root, text)
  for i, e in root:EnumerateElementDescriptions() do if e.text == text then return e, i end end
end
-- a guild line, then a whisper and a channel line, as the chat gets them
local text1 = "Selling |cffffffff|Hitem:14046::::::::60:::::|h[Runecloth Bag]|h|r, whisper me"
lines[101] = text1
SC.Note(nil, "CHAT_MSG_GUILD", text1, "Lia Moon-", "", "", "", "", 0, 0, nil, 0, 101, "Player-1")
now = now + 60
lines[102] = "Léa sera là demain"
SC.Note(nil, "CHAT_MSG_CHANNEL", lines[102], "Charlotte Fox", "", "4. LookingForGroup", "", "", 0, 4, "LookingForGroup", 0, 102, "Player-2")
now = now + 60
lines[103] = "Leandre arrive"
SC.Note(nil, "CHAT_MSG_WHISPER", lines[103], "Charlotte Fox", "", "", "", "", 0, 0, nil, 0, 103, "Player-2")
local root = Menu("MENU_UNIT_FRIEND", { lineID = 101, name = "Lia Moon", chatType = "GUILD" })
local copy, ci = Find(root, L.COPY_CHAT_MESSAGE)
local keep, ki = Find(root, L.SAVEDCHAT_KEEP)
check(keep ~= nil, "Keep message in the menu")
check(copy and keep and ki == ci + 1, "right under Copy Chat Message")
keep.callback()
local id1
for id, m in pairs(SC.db.msgs) do if m.x == text1 then id1 = id end end
local m1 = id1 and SC.db.msgs[id1]
check(m1 and m1.a == "Lia Moon" and m1.k == "GUILD" and m1.on == "Lola Moon" and m1.t == now - 120, "kept: its author, channel, the character, when written")
check(m1 and m1.x:find("|Hitem:14046", 1, true) ~= nil, "its link kept")
check((printed[#printed] or ""):find("Lia Moon", 1, true) ~= nil, "said in the chat")
keep.callback()
local n = 0
for _, m in pairs(SC.db.msgs) do if m.x == text1 then n = n + 1 end end
check(n == 1 and (printed[#printed] or ""):find("already", 1, true) ~= nil, "kept twice: once, said so")
Find(Menu("MENU_UNIT_FRIEND", { lineID = 102, name = "Charlotte Fox", chatType = "CHANNEL" }), L.SAVEDCHAT_KEEP).callback()
Find(Menu("MENU_UNIT_FRIEND", { lineID = 103, name = "Charlotte Fox", chatType = "WHISPER" }), L.SAVEDCHAT_KEEP).callback()
local chan
for _, m in pairs(SC.db.msgs) do if m.x == lines[102] then chan = m end end
check(chan and chan.c == "4. LookingForGroup", "a channel's number and name kept")
local bn = Menu("MENU_UNIT_BN_FRIEND", { lineID = 103, name = "Somebody", chatType = "BN_WHISPER" })
check(Find(bn, L.SAVEDCHAT_KEEP) == nil, "never in a Battle.net name's menu")
check(SC.Keep({ a = "X", x = "y", k = "BN_WHISPER" }) == nil, "a Battle.net message never kept")
S.inCombat = true
check(Find(Menu("MENU_UNIT_FRIEND", { lineID = 101, name = "Lia Moon" }), L.SAVEDCHAT_KEEP) == nil, "not in combat")
S.inCombat = false

out("== the search")
local function Has(query, exact, text)
  for _, m in pairs(SC.db.msgs) do if m.x == text then return SC.Matches(m, query, exact) end end
end
check(Has("lea", false, lines[102]) and Has("lea", false, lines[103]), "lea: Léa and Leandre (a part of a word, accents ignored)")
check(Has("lea", true, lines[102]) and not Has("lea", true, lines[103]), "exact: Léa only, not Leandre")
check(Has("RUNECLOTH", false, text1), "capitals ignored, a link's text found")
check(Has("charlotte", false, lines[103]), "the author found too")

out("== the page")
local page = SC.page
page:SetSize(640, 460)
page:SetParent(UIParent)
page:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
page:Show()
M.Frame(0.016)
local function Label(f) return f and ((f.text and f.text._text) or (f._textFS and f._textFS._text)) end
local function Rows(kind)
  local out2 = {}
  for _, f in ipairs(M.frames) do
    if f._kind == "Button" and f:IsVisible() then
      if kind == "author" and f.count then out2[#out2 + 1] = f end
      if kind == "msg" and f.head then out2[#out2 + 1] = f end
    end
  end
  table.sort(out2, function(a, b) return (a:GetTop() or 0) > (b:GetTop() or 0) end)
  return out2
end
local authors = Rows("author")
check(#authors >= 3 and authors[1].name._text == L.SAVEDCHAT_ALL, "All first")
local allCount = tonumber(authors[1].count._text)
check(allCount == SC.Count(), "All's count: every message (" .. tostring(allCount) .. ")")
local names = {}
for i = 2, #authors do names[#names + 1] = authors[i].name._text .. "=" .. authors[i].count._text end
out("   " .. table.concat(names, ", "))
check(table.concat(names, ","):find("Charlotte Fox=2", 1, true) ~= nil, "an author with its count")
local msgs = Rows("msg")
check(#msgs >= 3 and msgs[1].m and msgs[1].m.x == lines[103], "newest first")
check(msgs[1].head._text:find("Charlotte Fox", 1, true) and msgs[1].head._text:find("kept on Lola Moon", 1, true), "its head: author, date, channel, where kept")
-- an author picked
for _, r in ipairs(authors) do if r.author == "Charlotte Fox" then r:Click() end end
M.Frame(0.016)
msgs = Rows("msg")
check(#msgs == 2, "Charlotte Fox picked: her two messages (" .. #msgs .. ")")
SC.state.author = nil
-- the search box
SC.state.query = "lea"; SC.Refresh(); M.Frame(0.016)
check(#Rows("msg") == 2, "lea: two messages")
SC.state.exact = true; SC.Refresh(); M.Frame(0.016)
check(#Rows("msg") == 1, "exact: one")
SC.state.query = "nothing like it"; SC.Refresh()
check(SC.ui.empty:IsShown() and SC.ui.empty._text == L.SAVEDCHAT_NONE_FOUND, "none found: said so")
SC.state.query, SC.state.exact = "", false; SC.Refresh(); M.Frame(0.016)
-- a click: the copy box
local shownText
local rawShow = ns.ShowCopyBox
ns.ShowCopyBox = function(t) shownText = t end
msgs = Rows("msg")
msgs[1]:Click()
for _ = 1, 200 do if shownText or not (M.timers and #M.timers > 0) then break end M.RunTimer() end
check(shownText == lines[103], "a click: its text in the copy box")
if msgs[1]:GetScript("OnHyperlinkClick") then
  shownText = nil
  local rawRef, refd = SetItemRef, nil
  SetItemRef = function(l) refd = l end
  msgs[1]:GetScript("OnMouseDown")(msgs[1])
  msgs[1]:GetScript("OnClick")(msgs[1])
  msgs[1]:GetScript("OnHyperlinkClick")(msgs[1], "item:14046", "[Runecloth Bag]", "LeftButton")
  for _ = 1, 200 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end
  check(refd == "item:14046" and shownText == nil, "a click on one of its links: the link opened, no copy box")
  SetItemRef = rawRef
else
  out("   (no hyperlinks in the mock's buttons: the link click not tried)")
end
ns.ShowCopyBox = rawShow
-- Copy all shown
local copied
local rawLines = ns.ShowCopyLines
ns.ShowCopyLines = function(l) copied = l end
for _, f in ipairs(M.frames) do if f._kind == "Button" and f:IsVisible() and Label(f) == L.SAVEDCHAT_COPY_ALL then f:Click() end end
check(type(copied) == "table" and #copied == SC.Count() and copied[1]:find("Charlotte Fox: Leandre arrive", 1, true) ~= nil,
  "Copy all shown: one line each, newest first")
ns.ShowCopyLines = rawLines
-- the real copy box with several lines: kept on lines
ns.ShowCopyLines({ "first |cffff0000red|r line", "second line" })
local box = _G.ClaraChatCopyBox
check(box and box.text == "first red line\nsecond line", "the copy box: one line each")
if box then box:Hide() end
-- a message's cross
local before = SC.Count()
local target = msgs[1].id
msgs[1].del:Click()
check(SC.Count() == before - 1 and SC.db.gone[target], "its cross: deleted (kept as deleted, for the other accounts)")
-- an author's cross: asked first
authors = Rows("author")
local lia
for _, r in ipairs(authors) do if r.author == "Lia Moon" then lia = r end end
local asked
local rawPopup = StaticPopup_Show
StaticPopup_Show = function(which, text, _, data) asked = { which = which, text = text, data = data } end
lia.del:Click()
check(asked and asked.which == "CLARA_SAVEDCHAT_DELETE_AUTHOR" and asked.text:find("Lia Moon", 1, true), "an author's cross: asked first")
check(SC.Count() == before - 1, "nothing deleted before the answer")
StaticPopupDialogs.CLARA_SAVEDCHAT_DELETE_AUTHOR.OnAccept(nil, asked.data)
local left = 0
for _, m in pairs(SC.db.msgs) do if m.a == "Lia Moon" then left = left + 1 end end
check(left == 0, "yes: all her messages deleted")
StaticPopup_Show = rawPopup

out("== the General tab's menu")
local tabRoot = MenuUtil.CreateRootMenuDescription()
local tab1 = _G.ChatFrame1Tab or CreateFrame("Button", "ChatFrame1Tab", UIParent)
if not _G.ChatFrame1 then _G.ChatFrame1 = CreateFrame("Frame", "ChatFrame1", UIParent) end
if tab1.SetID then tab1:SetID(1) end
DEFAULT_CHAT_FRAME = DEFAULT_CHAT_FRAME or _G.ChatFrame1
for _, fn in ipairs(M.menuModifiers["MENU_FCF_TAB"] or {}) do fn(tab1, tabRoot) end
local open = Find(tabRoot, L.QOL_NAV_SAVEDCHAT)
check(open ~= nil, "Saved messages in the General tab's menu")
local tab2 = _G.ChatFrame2Tab or CreateFrame("Button", "ChatFrame2Tab", UIParent)
if tab2.SetID then tab2:SetID(2) end
if not _G.ChatFrame2 then _G.ChatFrame2 = CreateFrame("Frame", "ChatFrame2", UIParent) end
local root2 = MenuUtil.CreateRootMenuDescription()
for _, fn in ipairs(M.menuModifiers["MENU_FCF_TAB"] or {}) do fn(tab2, root2) end
check(Find(root2, L.QOL_NAV_SAVEDCHAT) == nil, "not in another tab's")
page:Hide()
if open then
  open.callback()
  for _ = 1, 5 do if M.timers and #M.timers > 0 then M.RunTimer() end end
  M.Frame(0.016)
  check(page:IsVisible(), "it opens the page (in Clara's window)")
end

if ns.Sync and ns.Sync.Digests then
  out("== the sync")
  local d = ns.Sync.Digests()
  check(type(d.m) == "table", "a kind of its own in the sync")
  local entries = ns.Sync.BucketEntries and nil
  -- a message kept on another account comes in
  local key = "abc-00000001"
  ns.Sync.MergeFrom({ mail = ns.Mail and ns.Mail.db, craft = ns.Craft and ns.Craft.db, money = ns.Money and ns.Money.db,
    prices = ns.Prices and ns.Prices.db, friends = { list = {}, gone = {} },
    chat = { msgs = { [key] = { a = "Zed Zap", x = "hi", t = now, k = "SAY", on = "Gus Gray", at = now + 5 } }, gone = {} } })
  check(SC.db.msgs[key] and SC.db.msgs[key].a == "Zed Zap", "one kept on another account: here")
  ns.Sync.MergeFrom({ mail = ns.Mail and ns.Mail.db, craft = ns.Craft and ns.Craft.db, money = ns.Money and ns.Money.db,
    prices = ns.Prices and ns.Prices.db, friends = { list = {}, gone = {} }, chat = { msgs = {}, gone = { [key] = now + 50 } } })
  check(SC.db.msgs[key] == nil and SC.db.gone[key] == now + 50, "deleted there: deleted here")
end
out("")
out(fails .. " failure(s)")
return fails
