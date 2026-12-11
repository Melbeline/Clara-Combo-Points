-- The Who list (WoW Forever: the group finder's third tab, WhoList.lua/.xml): each row's third line, the zone (or the
-- guild or race picked for that column) and the guild, in white as the level and race above it, not the game's grey
-- (FRIENDS_GRAY_COLOR, set once when a row is made): the rows made before Clara watched, and those made after.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

C_FriendList = {
  GetNumWhoResults = function() return 0, 0 end,
  GetWhoInfo = function() return nil end,
  SendWho = function() end,
  SortWho = function() end,
}
-- the game's Who tab (WhoList.lua): its scroll box, its rows made from LFGWhoListButtonTemplate (its texts and colours,
-- set once when a row is made), each given its data by InitButton (the class in its colour; the third line's left)
LFGWhoListFrame = CreateFrame("Frame", "LFGWhoListFrame", UIParent)
LFGWhoListFrame:SetSize(300, 400)
local box = CreateFrame("Frame", nil, LFGWhoListFrame, "WowScrollBoxList")
box:SetAllPoints(LFGWhoListFrame)
LFGWhoListFrame.ScrollBox = box
local gray, white = FRIENDS_GRAY_COLOR, HIGHLIGHT_FONT_COLOR
local function Made(row)
  if row.Variable then return end
  for _, key in ipairs({ "Name", "Level", "Race", "Class", "Variable", "GuildName" }) do
    row[key] = row:CreateFontString(nil, "ARTWORK", "GameFontNormalMed1")
  end
  row.Level:SetTextColor(white:GetRGB()); row.Race:SetTextColor(white:GetRGB()); row.Class:SetTextColor(white:GetRGB())
  row.Variable:SetTextColor(gray:GetRGB()); row.GuildName:SetTextColor(gray:GetRGB())
end
local view = CreateScrollBoxListLinearView()
view:SetElementInitializer("Button", function(row, elementData)
  Made(row)
  local info = elementData.info
  row.Name:SetText(info.fullName); row.Level:SetText("Level " .. info.level); row.Race:SetText(info.raceStr)
  row.Class:SetText(info.classStr); row.Class:SetTextColor(.53, .53, .93)
  row.Variable:SetText(info.area); row.GuildName:SetText(info.fullGuildName)
end)
ScrollUtil.InitScrollBoxListWithScrollBar(box, CreateFrame("Frame"), view)
local provider = CreateDataProvider()
provider:Insert({ index = 1, info = { fullName = "Flubbers", level = 60, raceStr = "Gnome", classStr = "Warlock", area = "Onyxia's Lair", fullGuildName = "Nova Core" } })
box:SetDataProvider(provider)
local rows = {}
local function Rows() rows = {}; box:ForEachFrame(function(row) rows[#rows + 1] = row end) return rows end
local function IsWhite(fs) local r, g, b = fs:GetTextColor() return r == 1 and g == 1 and b == 1 end
local first = Rows()[1]
check(first and not IsWhite(first.Variable), "(a row made before Clara: the game's grey)")

local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")

out("== the rows already made")
check(IsWhite(first.Variable) and IsWhite(first.GuildName), "zone and guild in white")
check(IsWhite(first.Level) and IsWhite(first.Race), "level and race still white")
local r, g, b = first.Class:GetTextColor()
check(r == .53 and g == .53 and b == .93, "the class kept in its class colour")
check(first.Name:GetText() == "Flubbers", "the name untouched")

out("== a row made after")
provider:Insert({ index = 2, info = { fullName = "Gleamy", level = 59, raceStr = "Human", classStr = "Mage", area = "Orgrimmar", fullGuildName = "" } })
local second
for _, row in ipairs(Rows()) do if row.Name:GetText() == "Gleamy" then second = row end end
check(second and IsWhite(second.Variable) and IsWhite(second.GuildName), "zone and guild in white")
check(second and second.Variable:GetText() == "Orgrimmar", "its texts the game's")

out("== the column's pick (guild, race): the same line, white")
if ns.WhoVariablePick then ns.WhoVariablePick("guild") end
box:SetDataProvider(provider) -- (the list made again)
local again = Rows()
check(#again > 0 and IsWhite(again[1].Variable) and IsWhite(again[#again].GuildName), "still white")
if ns.WhoVariablePick then ns.WhoVariablePick("zone") end

out(fails == 0 and "ALL PASS" or ("FAILURES: " .. fails))
