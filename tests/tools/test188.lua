-- The bank window's character: the realm not told yet at the login (WoW Forever: the window said "?'s Bank", nothing of
-- this character's kept): asked again as the world is entered, as the bags or a bank are read, as the window opens; till
-- then the window shows a bank seen (never "?"). Its state in /cl souris.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false,
  leatrix = false, nodesight = false, wst = false, dynamiccam = false, dialogkey = false, xtolevel = false, minimapdrawer = false,
  classicui = false, tullarange = false, tooltipanchor = false } }
local now = 1800000000
time = function() return now end
local realmKnown = false
GetNormalizedRealmName = function() return realmKnown and "Forever" or nil end
GetRealmName = function() return realmKnown and "Forever" or "" end
local oldName = UnitName
function UnitName(u) if u == "player" then return "Lia" end return oldName(u) end
function UnitNameUnmodified(u) if u == "player" then return "Lia", "Moon" end return UnitName(u) end
-- Elle's bank: 2 tabs (28 + 70 slots: 98, two pages); Lia's never seen; the account bank (24)
local s1 = {}
s1[1] = "item:2589;20"; s1[2] = "item:2592;5"; s1[90] = "item:4306;12"
ClaraCraftDB = { chars = {
  ["Elle Woods-Forever"] = { bags = { [2589] = 3 }, bank = { [2589] = 20, [2592] = 5, [4306] = 12 }, mail = {}, at = now - 7200, class = "HUNTER",
    view = { at = now - 7200, t = { 28, 70 }, b = { [2] = 133639 }, s = s1 } },
  ["Lia Moon-Forever"] = { bags = { [2589] = 7 }, bank = {}, mail = { [2589] = 1 }, at = 1, class = "PRIEST" },
}, account = { [2589] = 4 }, accountAt = now - 60, accountView = { at = now - 60, t = { 24 }, b = {}, s = { [3] = "item:2589;4" } } }
local names = { [2589] = "Linen Cloth", [2592] = "Wool Cloth", [4306] = "Silk Cloth" }
C_Item = C_Item or {}
C_Item.GetItemNameByID = function(id) return names[id] end
C_Item.GetItemIconByID = function(id) return 1000 + id end
C_Item.GetItemQualityByID = function() return 1 end
function SetItemButtonTexture(b, t) b._tex = t end
function SetItemButtonCount(b, n) b._count = n end
function SetItemButtonQuality() end
StoreMicroButton = CreateFrame("Button", "StoreMicroButton", UIParent)
local optionsOpened = 0
S.class = "HUNTER"; S.locale = "enUS"
do -- (the game's portrait frame has its title setter)
  local base = M.TEMPLATES.PortraitFrameTemplate
  M.TEMPLATES.PortraitFrameTemplate = function(f) base(f); f.SetTitle = function(self, t) self.TitleContainer.TitleText:SetText(t) end end
end
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
ns.ToggleOptions = function() optionsOpened = optionsOpened + 1 end
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
if not ns.BankViewToggle then out("(no bank view in this version)"); out(""); out("0 failure(s)"); return end

local C = ns.Craft
out("== the login: the realm not told yet")
check(C.me == nil, "this character not known yet")
local shop = StoreMicroButton
shop:GetScript("OnClick")(shop, "LeftButton")
local f = ns.BankViewFrame
local title = f and f.TitleContainer and f.TitleContainer.TitleText:GetText() or ""
check(f and f:IsShown() and title ~= "" and not title:find("?", 1, true), "the window: a bank seen, no \"?\": " .. title)
local b = ns.BankViewButtons
check(b[1].link == "item:2589", "Elle's bank shown (the one seen)")
local report = C.BankReport()
check(report:find("not known yet", 1, true) and report:find("banks seen 1", 1, true), "/cl souris: " .. report)

out("== the world entered: the realm told")
realmKnown = true
M.Fire("PLAYER_ENTERING_WORLD", true, false)
for _ = 1, 10 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end
check(C.me == "Lia Moon-Forever" and ClaraCraftDB.chars["Lia Moon-Forever"].remote == nil, "this character known: Lia Moon-Forever, her own entry")
check(C.BankReport():find("this character Lia Moon-Forever", 1, true), "said so in /cl souris")

out("")
out(fails .. " failure(s)")
