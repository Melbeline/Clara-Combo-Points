-- The blue dots (LegacyDots.lua): the Legacy Challenges window's categories mended (a challenge not viewed: a dot on
-- its category and its parents, the game leaving a parent out when its parents were not known as it loaded); the dots
-- hidden everywhere by a box, ticked by default on the player's own accounts only; Blizzard's fix found (a newer build,
-- the game's own dots right in 3 sessions): said once in a window, even with the dots hidden, and the mending stopped.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
local build = "71427"
GetBuildInfo = function() return "1.60.1", build, "Dec 14 2026", 16001 end

-- the game's categories: Classes (500) > Hunter (501); Adventure (600)
local parents = { [500] = -1, [501] = 500, [600] = -1 }
function GetCategoryInfo(id) if parents[id] then return "C" .. id, parents[id] end end
function GetAchievementCategory(id) return id == 9001 and 501 or nil end
-- its list of challenges not viewed (one, Hunter's), and its own reckoning: the parent left out (the fault)
LegacyChallengesUnviewed = { [9001] = 501 }
local gameSet = { [501] = true }
LegacyChallengeViewedUtil = { CategoryHasUnviewedChallenges = function(id) return gameSet[id] or false end }
LegacyChallengeCategoryMixin = { RefreshNotificationIcon = function(self) self.NotificationIcon:SetShown(gameSet[self.node:GetData().categoryInfo.id] or false) end }
-- a menu bar button with its dot
CharacterMicroButton = CreateFrame("Button", "CharacterMicroButton", UIParent)
CharacterMicroButton.NotificationOverlay = CreateFrame("Frame", nil, CharacterMicroButton)
CharacterMicroButton.NotificationOverlay:Hide()
function CharacterMicroButton:SetHasNotification(has) self.NotificationOverlay:SetShown(has) end

local ns = {}
S.class = "HUNTER"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD", true, false)
M.Fire("ADDON_LOADED", "Blizzard_LegacySystem")
if not ns.LegacyDotCategories then out("(not in this version)"); out("0 failure(s)"); return end
ns.Sync = ns.Sync or {}
local own = false
ns.Sync.ThisAccountOwn = function() return own end

-- a category button as the game makes it (its mixin's functions copied: the hooked one)
local function Button(id)
  local b = CreateFrame("Button", nil, UIParent)
  b.NotificationIcon = b:CreateTexture(nil, "OVERLAY")
  b.NotificationIcon:Hide()
  b.node = { GetData = function() return { categoryInfo = { id = id } } end }
  b.RefreshNotificationIcon = LegacyChallengeCategoryMixin.RefreshNotificationIcon
  return b
end
local classes, hunter, adventure = Button(500), Button(501), Button(600)

out("== a friend's account (not one of the player's): the dots shown, mended")
check(not ns:HideBlueDots(), "the box unticked by default")
classes:RefreshNotificationIcon(); hunter:RefreshNotificationIcon(); adventure:RefreshNotificationIcon()
check(hunter.NotificationIcon:IsShown(), "Hunter: its dot (the game's)")
check(classes.NotificationIcon:IsShown(), "Classes, its parent: its dot too (the game left it out)")
check(not adventure.NotificationIcon:IsShown(), "Adventure: none")
CharacterMicroButton:SetHasNotification(true)
check(CharacterMicroButton.NotificationOverlay:IsShown(), "the menu bar's dot: shown")

out("== the player's own account: the dots hidden by default")
own = true
check(ns:HideBlueDots(), "ticked by default")
classes:RefreshNotificationIcon(); hunter:RefreshNotificationIcon()
check(not classes.NotificationIcon:IsShown() and not hunter.NotificationIcon:IsShown(), "the Legacy window's: hidden")
CharacterMicroButton:SetHasNotification(true)
check(not CharacterMicroButton.NotificationOverlay:IsShown(), "the menu bar's: hidden")
ns:SetHideBlueDots(false)
check(ns.sv.hideBlueDots == false and not ns:HideBlueDots(), "unticked: kept (the player's choice)")
check(CharacterMicroButton.NotificationOverlay:IsShown() and classes.NotificationIcon:IsShown(), "shown again at once")
ns:SetHideBlueDots(true)
check(not CharacterMicroButton.NotificationOverlay:IsShown(), "ticked again: hidden")

out("== Blizzard's fix: the fault seen, then a newer build right in 3 sessions: said once, the mending stopped")
ns:LegacyDotsCheck()
check(ns.sv.legacyDots and ns.sv.legacyDots.broken == "71427", "the game's dots wrong: the fault seen on 71427")
gameSet[500] = true -- (the same build, right by chance: not taken for a fix)
ns:LegacyDotsCheck()
check(ns.sv.legacyDots.good == nil and ns.sv.legacyDots.fixed == nil, "right once on the fault's build: no fix")
build = "71600"
M.popup = nil
ns:LegacyDotsCheck(); ns:LegacyDotsCheck()
check(ns.sv.legacyDots.fixed == nil and M.popup == nil, "two sessions right: not yet")
ns:LegacyDotsCheck()
check(ns.sv.legacyDots.fixed == "71600", "three: fixed")
check(M.popup and M.popup.text:find("Blizzard has fixed", 1, true), "said in a window, the dots hidden all the same")
ns:SetHideBlueDots(false)
gameSet[500] = nil
classes:RefreshNotificationIcon()
check(not classes.NotificationIcon:IsShown(), "fixed: Clara no longer mends (the game's own dots)")
check(ns:LegacyDotsReport():find("fixed 71600", 1, true), "its /cl souris line")
for _, e in ipairs(M.luaErrors or {}) do out("  error: " .. tostring(e):sub(1, 200)) end
check(#(M.luaErrors or {}) == 0, "no error")
out("")
out(fails .. " failure(s)")
