-- Clara's page in the game's options (SettingsPage.lua) laid out in any width: the whole page in a scroll frame (taller
-- than the game's panel: it scrolls, nothing under the panel's bottom); each box's words wrapped in the page's width,
-- the next box under them; the fishing box hidden (its module off): no gap left; the boxes' order kept.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, classicui = false, tullarange = false, names = false,
  tooltipanchor = false, fishing = false } }
local ns = {}
S.class = "ROGUE"; S.locale = "frFR"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
SettingsPanel:SetSize(640, 560)
M.ShowSettingsPage(ns.settingsCategory)
local page = ns.settingsCategory.frame
local body = page.body
check(body ~= nil and _G.ClaraComboPointsSettingsScroll ~= nil, "the page in a scroll frame")
local scroll = _G.ClaraComboPointsSettingsScroll
M.ResetLayout()
local _, _, sw, sh = M.AbsRect(scroll)
local _, _, bw, bh = M.AbsRect(body)
check(bh > sh, ("taller than the panel (%d over %d): it scrolls"):format(bh, sh))
check(math.abs(bw - sw) <= 1, "as wide as the panel's room")

out("== its rows in the width, each under the one before: the hint, the menu's boxes, how it works")
local readme = page.readme
local hint
for _, r in ipairs({ body:GetRegions() }) do
  if r.GetText and r:GetText() == ns.L.SP_HINT then hint = r end
end
local left, _, width = M.AbsRect(body)
local inside = true
for _, fs in ipairs({ hint, readme }) do
  if fs then
    local tl, _, tw = M.AbsRect(fs)
    if tl + tw > left + width + 1 then inside = false end
  end
end
check(hint and readme and inside, "no words past the page's right edge")
local _, hb = M.AbsRect(hint)
local _, rb, _, rh = M.AbsRect(readme)
check(rb + rh < hb, "how it works under the hint")
check(readme:GetStringHeight() > 40, "how it works: on several lines (" .. math.floor(readme:GetStringHeight()) .. ")")

out("== the rest on the themes' pages: none of it on this one")
for _, field in ipairs({ "quietLogin", "whoNames", "noBlink", "threatBox", "disenchant", "specSwap", "interactIcons",
  "chatFocus", "mailSubject", "fishingMode", "bankView" }) do
  if page[field] then check(false, "still on Clara's page: " .. field) end
end
check(M.ClaraBox("SP_CHAT_FOCUS") and M.ClaraBox("SP_CHAT_FOCUS").category.name == ns.L.TP_CHAT_WINDOW, "the chat's: Chat > Chat window")
check(M.ClaraBox("SP_FISHING_MODE") and not M.ClaraBox("SP_FISHING_MODE"):IsShown(), "the fishing box hidden (its module off)")

out("== the profession cooldowns: their own page, in a scroll frame too")
local pcd = ns.themePages and ns.themePages["economy.profcd"]
check(pcd and pcd.frame == ns.ProfCDPage and pcd.category.name == ns.L.TP_ECONOMY_PROFCD, "Economy and professions > Profession cooldowns")
if pcd then
  M.ShowSettingsPage(pcd.category)
  check(_G.ClaraComboPointsProfCDScroll ~= nil and page.profCooldowns ~= nil and page.profCooldowns:IsVisible(), "its box shown there")
end
out("")
out(fails .. " failure(s)")
