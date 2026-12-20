-- The gold window (Modules/Money/MoneyUI.lua): a slider at the top left, the least gold a character needs to be
-- listed (All by default; steps from 10 silver to 500 gold); the character played always listed; Reorder shows them
-- all; the totals stay every character's. Kept for the account.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false,
  wst = false, dynamiccam = false, dialogkey = false, xtolevel = false, minimapdrawer = false, mail = false, classicui = false, tullarange = false,
  names = false, tooltipanchor = false, idtip = false, soloraidframe = false, enemycasts = false, reverseengineering = false } }
local money, level = 1234567, 42
function GetMoney() return money end
function UnitLevel(u) return u == "player" and level or 60 end
-- the backpack and its money (the game's coin buttons)
ContainerFrame1 = CreateFrame("Frame", "ContainerFrame1", UIParent)
ContainerFrame1.MoneyFrame = CreateFrame("Frame", "ContainerFrame1MoneyFrame", ContainerFrame1)
for _, k in ipairs({ "GoldButton", "SilverButton", "CopperButton" }) do ContainerFrame1.MoneyFrame[k] = CreateFrame("Button", nil, ContainerFrame1.MoneyFrame) end
-- the other accounts, as the Windows script brings them (their folder names)
ClaraSyncIncoming = {
  ["WANJ"] = { ClaraMoneyDB = { me = "wanjwanj", accounts = { iickstu1 = { n = "ICKSTU", at = 1 } }, chars = {
    ["Bob-"] = { n = "Bob", r = "Forever", c = "WARRIOR", l = 60, m = 5000000, a = "wanjwanj", at = 100 },
    ["Zed-"] = { n = "Zed", r = "Forever", c = "DRUID", l = 12, m = 300, a = "wanjwanj", at = 100 },
    ["Amy-"] = { n = "Amy", r = "Forever", c = "ROGUE", l = 30, m = 10000, a = "wanjwanj", at = 100 } } } },
  ["101896528#1"] = { ClaraMoneyDB = { me = "wow1wow1", chars = {
    ["Kim-"] = { n = "Kim", r = "Forever", c = "ROGUE", l = 25, m = 777, a = "wow1wow1", at = 100 } } } },
}
-- (this character, Lola Rose; its record of an earlier version, by its first name alone)
UnitNameUnmodified = function(u) if u == "player" then return "Lola", "Rose" end return UnitName(u) end
ClaraMoneyDB = { me = "iickstu1", chars = { ["Lola-"] = { n = "Lola", r = "Forever", c = "ROGUE", l = 40, m = 1, a = "iickstu1", at = 50 } } }

local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
M.Fire("PLAYER_ENTERING_WORLD", true, false)
for _ = 1, 50 do if M.timers and #M.timers > 0 then M.RunTimer() end end -- (every timer of the login: their order is not fixed)
local G = ns.Money
local function Shown()
  local t = {}
  for _, fr in ipairs(M.frames) do
    if fr._kind == "Button" and fr.key and G.db.chars[fr.key] and fr:IsShown() then t[#t + 1] = fr.key end
  end
  table.sort(t)
  return table.concat(t, ",")
end
local gold = ContainerFrame1.MoneyFrame.GoldButton
gold:GetScript("OnMouseUp")(gold, "RightButton")
local f = ClaraMoneyFrame
local slider = f and f.minSlider
out("== the slider: All by default")
check(slider and slider:IsShown() and slider.text:GetText() == "All", "at the top left, All")
-- (the dressing made at its first show: its watcher's OnShow, as the game runs it for a shown child)
for _, fr in ipairs(M.frames) do if fr._parent == f and fr._scripts and fr._scripts.OnShow and not fr.GetText then fr._scripts.OnShow(fr) end end
check(f.claraEdge and f.claraEdge.layoutType == "ButtonFrameTemplateNoPortrait", "the game's metal edge (the quest log's): " .. tostring(f.claraEdge and f.claraEdge.layoutType))
local p, rel, rp = slider:GetPoint(1)
check(p == "TOPLEFT" and rel == f and rp == "TOPLEFT", "top left of the window")
local all = Shown()
if ns.Sync then
  check(all == "Amy-,Bob-,Kim-,Lola Rose-,Zed-", "every character listed (" .. all .. ")")
  out("== 1 gold: the characters with less hidden, the one played kept")
  money = 500 -- (the character played: 5 silver)
  M.Fire("PLAYER_MONEY"); for _ = 1, 10 do if M.timers and #M.timers > 0 then M.RunTimer() end end
  slider:SetValue(4)
  check(G.db.minGold == 10000 and slider.text:GetText():find("Min.", 1, true), "1 gold, kept, said under it: " .. tostring(slider.text:GetText()))
  check(Shown() == "Amy-,Bob-,Lola Rose-", "Zed (3 c) and Kim (7 s) hidden, Lola Rose (played) kept (" .. Shown() .. ")")
  check(G.Total("wanjwanj") == 5010300, "the totals: every character's still")
  out("== Reorder: all shown")
  local reorderButton
  for _, fr in ipairs(M.frames) do if fr._kind == "Button" and fr.GetText and fr:GetText() == "Reorder" then reorderButton = fr end end
  reorderButton:Click()
  check(Shown() == "Amy-,Bob-,Kim-,Lola Rose-,Zed-", "reordering: every character (" .. Shown() .. ")")
  reorderButton:Click()
  check(Shown() == "Amy-,Bob-,Lola Rose-", "done: the threshold again")
  out("== back to All")
  slider:SetValue(1)
  check(G.db.minGold == nil and Shown() == all and slider.text:GetText() == "All", "All: every character again")
else
  out("== the Light version: the character played always listed")
  slider:SetValue(9)
  check(G.db.minGold == 5000000 and Shown() == "Lola Rose-", "500 gold: the character played still listed")
  slider:SetValue(1)
end
for _, e in ipairs(M.luaErrors or {}) do out("  error: " .. tostring(e):sub(1, 200)) end
check(#(M.luaErrors or {}) == 0, "no error")
out("")
out(fails .. " failure(s)")
