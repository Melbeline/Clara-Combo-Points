-- Escape and the options windows of the libraries Clara brings (Libs/AceConfig-3.0/AceConfigDialog-3.0): an options
-- window opened (Luna's, DialogKey's, DynamicCam's, XToLevel's) no longer replaces the game's CloseSpecialWindows (the
-- game's Escape path ran in Clara's name from then on: the game menu, then Edit Mode from it, failed on the secret
-- values, "execution tainted by 'ClaraComboPoints'"). A named frame in UISpecialFrames instead: Escape hides it, and
-- hidden it closes the options windows.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

ClaraComboPointsDB = { qol = { xtolevel = false } }
UISpecialFrames = UISpecialFrames or {}
local gameClose = function() return false end
CloseSpecialWindows = gameClose
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
local ACD = LibStub and LibStub("AceConfigDialog-3.0", true)
local REG = LibStub and LibStub("AceConfigRegistry-3.0", true)
if not (ACD and REG) then out("(no AceConfigDialog in this version)"); out(""); out("0 failure(s)"); return end
REG:RegisterOptionsTable("ClaraTestOptions", { type = "group", name = "Test", args = {
  box = { type = "toggle", name = "A box", get = function() return true end, set = function() end } } })
local ok, err = pcall(ACD.Open, ACD, "ClaraTestOptions")
check(ok, "an options window opened (" .. tostring(err) .. ")")
check(CloseSpecialWindows == gameClose, "the game's CloseSpecialWindows left as it is (not replaced)")
local proxy = _G.ClaraAceConfigDialogEscape
local listed = false
for _, name in ipairs(UISpecialFrames) do if name == "ClaraAceConfigDialogEscape" then listed = true end end
check(proxy and proxy:IsShown() and listed, "a named frame in UISpecialFrames, shown while the window is open")
check(ACD.OpenFrames.ClaraTestOptions ~= nil, "(the window open)")
proxy:Hide() -- (Escape: the game's CloseSpecialWindows hides every shown frame of UISpecialFrames)
M.Frame(0.016); M.Frame(0.016)
check(next(ACD.OpenFrames) == nil, "Escape: the options window closed")
pcall(ACD.Open, ACD, "ClaraTestOptions")
check(proxy:IsShown(), "opened again: the frame shown again")
ACD:Close("ClaraTestOptions"); M.Frame(0.016); M.Frame(0.016)
check(not proxy:IsShown(), "closed another way: the frame hidden too (Escape then opens the game menu at once)")
out("")
out(fails .. " failure(s)")
