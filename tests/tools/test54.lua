-- The chat windows (ChatPlace.lua, since 24fa397): the general chat placed and sized in Edit Mode only, as the game
-- does; a place Clara kept apart from Edit Mode before let go at the login; nothing of Clara's moves or sizes it.
-- Reset chat position: the last line of an undocked window's tab menu (never the general chat's, nor a docked
-- one's), back in the middle of the screen, saved by the game.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

CHAT_FRAME_ANCHOR_OFFSET_Y = 85
-- (the game's Edit Mode: its default place for the chat, whether it is on; its code not run here)
EditModePresetLayoutManager.GetDefaultSystemAnchorInfo = function(_, system)
  return { point = "BOTTOMLEFT", relativeTo = "UIParent", relativePoint = "BOTTOMLEFT", offsetX = 35, offsetY = 85 }
end
local editMode = false
EditModeManagerFrame.IsEditModeActive = function() return editMode end
ChatFrame1:SetSize(430, 170)
ChatFrame1:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 35, 85)
function ChatFrame1:ApplySystemAnchor() self:ClearAllPoints(); self:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 35, 85) end
function ChatFrame1:UpdateSystemSettingHeight() self:SetSize(self:GetWidth(), 170) end
function ChatFrame1:OnDragStop() end
function ChatFrame1:GetID() return 1 end
local menus = {}
Menu.ModifyMenu = function(tag, fn) menus[#menus + 1] = { tag = tag, fn = fn } end
local saved = {}
function FCF_SavePositionAndDimensions(f) saved[#saved + 1] = f end
local other = ChatFrame3 -- (the game's)
other:SetSize(300, 150); other:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 900, -50)
function FCF_GetChatFrameByID(id) return id == 3 and other or ChatFrame1 end

local ns = {}
ClaraComboPointsDB = { chatPlace = { x = 35, y = 85, w = 600, h = 260 } } -- (kept by an older Clara)
S.class = "MAGE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
local function Run() while M.timers and #M.timers > 0 do M.RunTimer() end end
Run()

check(ClaraComboPointsDB.chatPlace == nil, "the place an older Clara kept apart from Edit Mode: let go at the login")
-- sized by the grip, then Edit Mode lays it out again (a reload): Edit Mode's size, nothing of Clara's
ChatFrame1:SetSize(600, 260)
ChatFrame1:UpdateSystemSettingHeight(); ChatFrame1:ApplySystemAnchor()
Run()
local _, rel, rp, x, y = ChatFrame1:GetPoint(1)
check(math.floor(ChatFrame1:GetHeight() + .5) == 170 and rel == UIParent and rp == "BOTTOMLEFT" and x == 35 and y == 85,
  "Edit Mode's layout stands: its place, its height (" .. math.floor(ChatFrame1:GetHeight() + .5) .. ")")
check(ClaraComboPointsDB.chatPlace == nil, "nothing kept by Clara")

-- the tabs' menu: Reset chat position, last, for an undocked window only
local entry
for _, m in ipairs(menus) do if m.tag == "MENU_FCF_TAB" then entry = m end end
check(entry ~= nil, "an entry in the chat tabs' menu")
local items = {}
local root; root = { CreateDivider = function() items[#items + 1] = "-" end,
  CreateButton = function(_, text, fn) items[#items + 1] = text; root.click = fn end }
entry.fn({ GetID = function() return 1 end }, root)
check(#items == 0, "the general chat's tab: nothing added (Edit Mode places it)")
other.isDocked = true
entry.fn({ GetID = function() return 3 end }, root)
check(#items == 0, "a docked window's tab: nothing added")
other.isDocked = nil
entry.fn({ GetID = function() return 3 end }, root)
check(items[#items] == "Reset chat position" and items[#items - 1] == "-", "an undocked window's: Reset chat position, after a divider")
root.click()
local p, rel2 = other:GetPoint(1)
check(p == "CENTER" and rel2 == UIParent and saved[#saved] == other, "it goes to the middle of the screen, saved by the game")
ns.ChatPlace.Reset(ChatFrame1)
_, rel, rp, x, y = ChatFrame1:GetPoint(1)
check(rp == "BOTTOMLEFT" and x == 35 and y == 85, "the general chat never moved by it")
out("")
out(fails .. " failure(s)")
