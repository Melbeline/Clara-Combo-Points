-- Force sync (Options.lua, after the class tabs and Improvements): on the player's own accounts only (ICKSTU, WANJ,
-- the ones the Windows script links), the live sync built in; a press sends everything Clara shares at once to the
-- player's characters online on their other accounts and asks for theirs (Sync.Update), says in the chat who it
-- went to, then who answered; greyed SYNC_LOCK (30) seconds; the class tabs fitted with it in the row. Hidden on a
-- friend's account. (No sync in Clara Light: no button.)
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

function UnitNameUnmodified(u) if u == "player" then return "Lola", "Moon" end end
local now = 5000
GetServerTime = function() return now end
time = function() return now end
ClaraMoneyDB = { me = "acc1", accounts = { acc1 = { n = "ICKSTU", at = 1 } },
  chars = { ["Lola-"] = { n = "Lola", s = "Moon", r = "", c = "ROGUE", l = 30, m = 100, a = "acc1", at = 100 } } }
ClaraSyncIncoming = { ["WANJ"] = {
  ClaraMoneyDB = { me = "acc2", accounts = { acc2 = { n = "WANJ", at = 2 } },
    chars = { ["Frank Bold-"] = { n = "Frank", s = "Bold", r = "", c = "MAGE", l = 20, m = 5, a = "acc2", at = 300 } } },
  ClaraSyncDB = { key = "zzzzzzzzzzzzzzzz", mine = { ["Gus Gray-"] = true } },
} }

local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
for _ = 1, 300 do -- (the sync starts after the login's other work: more of it with ClassicUI)
  if ns.Sync and ns.Sync.On and ns.Sync.On() then break end
  if M.timers and #M.timers > 0 then M.RunTimer() end
end
local L = ns.L
local printed = {}
local rawPrint = ns.Print
ns.Print = function(s, ...) printed[#printed + 1] = tostring(s) end

local function label(f)
  if f.text and f.text._text then return f.text._text end
  if f._textFS then return f._textFS._text end
end
local function find(text)
  for _, f in ipairs(M.frames) do
    if f._kind == "Button" and label(f) == text then return f end
  end
end
ns:ShowOptions()
M.Frame(0.016)
local btn = find(L.FORCE_SYNC or "Force sync")
if not (ns.Sync and ns.Sync.Update) then
  check(btn == nil or not btn:IsVisible(), "no sync in this version: no Force sync")
  out(""); out(fails .. " failure(s)"); return fails
end
check(ns.OwnersAccount() == true, "this account (ICKSTU) is the player's")
check(btn ~= nil and btn:IsVisible(), "Force sync shown on the player's account")
local panel = btn and btn._parent
local qol = panel and panel.qolTab
check(qol ~= nil and btn:GetLeft() and qol:GetRight() and btn:GetLeft() >= qol:GetRight(), "after the Improvements tab")
check(panel and btn:GetRight() <= panel:GetRight() + 1, "inside the window's width (the tabs fitted with it)")
local tip = (L.FORCE_SYNC_TIP or ""):lower()
check(tip:find("gold", 1, true) and tip:find("bank", 1, true) and tip:find("mail", 1, true) and tip:find("friends", 1, true),
  "its tooltip names what it sends")

out("== a press")
local updates, doneFn = 0, nil
local rawUpdate = ns.Sync.Update
ns.Sync.Update = function(done)
  updates = updates + 1
  local started, asked = rawUpdate(function(...) if done then done(...) end end)
  return started, asked
end
ns.Sync.On = ns.Sync.On or function() return true end
printed = {}
btn:Click()
check(updates == 1, "the sync's update asked for (" .. updates .. ")")
local sent = printed[1] or ""
out("   " .. sent)
check(sent:find("Force sync: sent to", 1, true) ~= nil and sent:find("hidden channel", 1, true) ~= nil,
  "the chat says who it went to")
check(not btn:IsEnabled(), "greyed after the press")
btn:Click()
check(updates == 1, "a second press while greyed: nothing")
-- one of the player's characters on another account answers
ns.Sync.asked = ns.Sync.asked or { heard = {} }
ns.Sync.asked.heard["Frank Bold-"] = true
for _ = 1, 40 do if M.timers and #M.timers > 0 then M.RunTimer() end end
local doneLine
for _, p in ipairs(printed) do if p:find("up to date with", 1, true) then doneLine = p end end
out("   " .. tostring(doneLine))
check(doneLine and doneLine:find("Frank Bold", 1, true) ~= nil, "then who answered")
for _ = 1, 20 do if M.timers and #M.timers > 0 then M.RunTimer() end end
check(btn:IsEnabled(), "pressable again after the lock")

out("== none answering")
printed = {}
ns.Sync.Update = function(done)
  updates = updates + 1
  C_Timer.After(8, function() done({}, { names = { "Frank Bold-" }, channel = true }) end)
  return true, { names = { "Frank Bold-" }, channel = true }
end
btn:Click()
for _ = 1, 10 do if M.timers and #M.timers > 0 then M.RunTimer() end end
local all = table.concat(printed, "\n")
check(all:find("sent to Frank Bold", 1, true) ~= nil, "who it went to (the whole name's first part kept)")
check(all:find("none of your characters", 1, true) ~= nil, "none answered: said so")
for _ = 1, 20 do if M.timers and #M.timers > 0 then M.RunTimer() end end

out("== the sync off")
printed = {}
local rawOn = ns.Sync.On
ns.Sync.On = function() return false end
local before = updates
btn:Click()
check(updates == before and (printed[1] or ""):find("live sync is off", 1, true) ~= nil, "the sync off: said so, nothing sent")
ns.Sync.On = rawOn

out("== a friend's account")
local db = ns.Money.db
for id, a in pairs(db.accounts) do if type(a) == "table" then a.n = "WoW1" end end
ns:ToggleOptions()
M.Frame(0.016)
ns:ShowOptions()
M.Frame(0.016)
check(not btn:IsVisible(), "hidden on an account not the player's")
ns.Print = rawPrint
out("")
out(fails .. " failure(s)")
return fails
