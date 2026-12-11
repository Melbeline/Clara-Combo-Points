-- The PvP timer by the faction icon of the player's portrait with its seconds (GameFixes.lua): the game writes "4 m"
-- (PlayerFrame_OnUpdate, from PlayerPVPTimerText.timeLeft, milliseconds); Clara writes it again just after: "4 m 32",
-- the seconds as a bare number ("4 m 05"; "32" under a minute), the minutes in the game's own word. A box on Clara's
-- page (ticked by default); unticked: the game's text. A hidden timer, a secret count: left to the game.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
MINUTE_ONELETTER_ABBR, SECOND_ONELETTER_ABBR = "%d m", "%d s"
-- the game's player frame and its timer text, its OnUpdate as the game's (SecondsToTimeAbbrev: minutes above 90 s)
PlayerFrame = CreateFrame("Button", "PlayerFrame", UIParent)
PlayerPVPTimerText = PlayerFrame:CreateFontString("PlayerPVPTimerText", "OVERLAY", "GameFontNormalSmall")
PlayerFrame:SetScript("OnUpdate", function(self, elapsed)
  local t = PlayerPVPTimerText
  if issecretvalue and issecretvalue(t.timeLeft) then return end -- (the test's stand-in for the game: not the point)
  if t.timeLeft then
    t.timeLeft = t.timeLeft - elapsed * 1000
    local s = math.floor(t.timeLeft / 1000)
    if t.timeLeft < 0 then t:Hide() end
    if s >= 90 then t:SetFormattedText(MINUTE_ONELETTER_ABBR, math.ceil(s / 60)) else t:SetFormattedText(SECOND_ONELETTER_ABBR, s) end
  else
    t:Hide()
  end
end)
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
local t = PlayerPVPTimerText

out("== the seconds after the minutes")
check(ns:PvpSeconds(), "on by default")
t:Show(); t.timeLeft = 272000
M.Frame(0)
check(t:GetText() == "4 m 32", "4 min 32 s left: '4 m 32' (" .. tostring(t:GetText()) .. ")")
t.timeLeft = 65400
M.Frame(0)
check(t:GetText() == "1 m 05", "1 min 5 s: '1 m 05' (" .. tostring(t:GetText()) .. ")")
t.timeLeft = 32900
M.Frame(0)
check(t:GetText() == "32", "under a minute: the number alone (" .. tostring(t:GetText()) .. ")")
t.timeLeft = 61000
M.Frame(1)
check(t:GetText() == "1 m 00", "counted down with the game's own count (" .. tostring(t:GetText()) .. ")")
M.Frame(1)
check(t:GetText() == "59", "then 59 (" .. tostring(t:GetText()) .. ")")

out("== the game's words for the minutes")
MINUTE_ONELETTER_ABBR = "%d min"
t.timeLeft = 272000
M.Frame(0)
check(t:GetText() == "4 min 32", "another language's minute word (" .. tostring(t:GetText()) .. ")")
MINUTE_ONELETTER_ABBR = "%d m"

out("== unticked: the game's own")
ns:SetPvpSeconds(false)
check(ns.sv.pvpSeconds == false and not ns:PvpSeconds(), "kept unticked")
t.timeLeft = 272000
M.Frame(0)
check(t:GetText() == "5 m", "the game's text (" .. tostring(t:GetText()) .. ")")
ns:SetPvpSeconds(true)
M.Frame(0)
check(ns.sv.pvpSeconds == nil and t:GetText() == "4 m 32", "ticked again: the seconds back at the next frame")

out("== left to the game")
t.timeLeft = 500
M.Frame(1)
check(not t:IsShown(), "run out: hidden by the game, left so")
t.timeLeft = nil
t:Show(); t:SetText("x")
M.Frame(0)
check(not t:IsShown(), "no count: the game's")
t:Show(); t.timeLeft = M.Secret and M.Secret(272000) or 272000
local ok = pcall(M.Frame, 0)
check(ok, "a secret count: no error")
check(ns.PvpTimerText(M.Secret and M.Secret(5000) or nil) == nil, "a secret count: not read")
check(ns.PvpTimerText(-5) == nil and ns.PvpTimerText("x") == nil, "a bad count: nothing")

out("== its box on Clara's page")
local L = ns.L
check(type(L.SP_PVP_SECONDS) == "string" and L.SP_PVP_SECONDS:find("4 m 32", 1, true), "its text")
M.ShowSettingsPage(ns.settingsCategory)
local page = ns.settingsCategory.frame
local found
for _, f in ipairs(M.frames) do
  if f.GetChecked and f.IsVisible and f:IsVisible() then
    local label = f.Text or f.text
    if label and label.GetText and label:GetText() == L.SP_PVP_SECONDS then found = f end
  end
end
check(found ~= nil and found:GetChecked(), "the box on Clara's page, ticked")
if found then
  found:SetChecked(false); found:GetScript("OnClick")(found)
  check(ns.sv.pvpSeconds == false, "unticked from the box")
  found:SetChecked(true); found:GetScript("OnClick")(found)
  check(ns.sv.pvpSeconds == nil, "ticked again from the box")
end

out("")
out(fails .. " failure(s)")
