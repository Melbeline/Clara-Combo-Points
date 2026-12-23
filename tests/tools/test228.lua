-- DialogKey (Modules/DialogKey): Auctionator's purchase windows (Paying ... for one item; Confirm purchase of ... for a stack) accepted by the key (Space):
-- on by default on the owner's accounts only (ICKSTU, WANJ, the WoW1 linked to them), off on anyone else's; its box in
-- DialogKey's options kept either way. The key clicks Accept through DialogKey's override binding (the player's press),
-- never while typing elsewhere, never in a fight; Auctionator's search box let go when the window shows, the chat's not;
-- with no purchase window (or the option off) the key left to the game (jump).
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
local dk = _G.DialogKeyNS
if not (dk and dk.Core and dk.AuctionatorBuyOn) then out("  FAIL DialogKey not running"); out("1 failure(s)"); return end
local core = dk.Core
local proxy = core.frame
check(proxy and proxy:GetName() == "DialogKey_Numy_MainClickProxyFrame", "DialogKey's key frame")

out("== by default: on the owner's accounts only")
local money, sync = ns.Money, ns.Sync
core.db.auctionatorBuy = nil
ns.Money = { db = { me = "THIS", accounts = { THIS = { n = "ICKSTU" } } } }
check(dk.AuctionatorBuyOn() == true, "ICKSTU: on")
ns.Money.db.accounts = { THIS = { n = "Wanj" } }
check(dk.AuctionatorBuyOn() == true, "WANJ: on")
ns.Money.db.accounts = { OTHER = { n = "ICKSTU" }, THIS = { n = "WoW1" } }
ns.Sync = { OwnAccount = function(id) return id == "OTHER" end }
check(dk.AuctionatorBuyOn() == true, "the WoW1 linked to ICKSTU: on")
ns.Sync = { OwnAccount = function() return false end }
check(dk.AuctionatorBuyOn() == false, "another player's WoW1 (an ICKSTU seen, not linked): off")
ns.Money.db.accounts = { THIS = { n = "MAYAMAS" } }
check(dk.AuctionatorBuyOn() == false, "MAYAMAS: off")
ns.Money = nil
check(dk.AuctionatorBuyOn() == false, "no gold data at all: off")
dk.SetAuctionatorBuy(true)
check(core.db.auctionatorBuy == true and dk.AuctionatorBuyOn() == true, "ticked on another's account: kept on")
ns.Money = { db = { me = "THIS", accounts = { THIS = { n = "ICKSTU" } } } }
dk.SetAuctionatorBuy(false)
check(core.db.auctionatorBuy == false and dk.AuctionatorBuyOn() == false, "unticked on the owner's account: kept off")
core.db.auctionatorBuy = nil

out("== its box in DialogKey's options")
local opts = dk.GetOptionsTable and dk:GetOptionsTable() or nil
local function Find(t, key, depth)
  if type(t) ~= "table" or (depth or 0) > 8 then return nil end
  if t[key] then return t[key] end
  for _, v in pairs(t) do local r = Find(v, key, (depth or 0) + 1) if r then return r end end
end
local box = Find(opts or dk.options or {}, "auctionatorBuy")
if not box and dk.optionsTable then box = Find(dk.optionsTable, "auctionatorBuy") end
check(box and box.type == "toggle", "a box 'auctionatorBuy'")
if box then
  check(box.get() == true, "its box ticked on the owner's account")
  box.set(nil, false); check(core.db.auctionatorBuy == false and box.get() == false, "unticked: kept off")
  box.set(nil, true); check(core.db.auctionatorBuy == true and box.get() == true, "ticked: kept on")
  check(type(box.name) == "string" and box.name:find("Auctionator", 1, true) ~= nil, "its name: " .. tostring(box.name))
end

ns.Money, ns.Sync = money, sync
core.db.auctionatorBuy = true -- (ticked: the rest the same on any account)
out("== Auctionator's purchase window")
local shopping = CreateFrame("Frame", "AuctionatorShoppingFrame", UIParent)
local buyItem = CreateFrame("Frame", "AuctionatorBuyItemFrame", shopping)
local dialog = CreateFrame("Frame", nil, buyItem); dialog:Hide()
buyItem.BuyDialog = dialog
local bought = 0
dialog.Buy = CreateFrame("Button", nil, dialog)
dialog.Buy:SetScript("OnClick", function() bought = bought + 1; dialog:Hide() end)
dialog.Cancel = CreateFrame("Button", nil, dialog)
local search = CreateFrame("EditBox", nil, shopping)
M.Fire("AUCTION_HOUSE_SHOW"); M.Settle()
check(dk.AuctionatorBuyDialog() == dialog, "the window found")

local function Press(key)
  M.overrideBindings[proxy] = nil
  proxy:SetAttribute("clickbutton", nil)
  M.Key(proxy, key or "SPACE")
  local action = M.overrideBindings[proxy] and M.overrideBindings[proxy][key or "SPACE"]
  return action, proxy:GetAttribute("clickbutton")
end

local action, target = Press()
check(action == nil and target == nil, "no window shown: the key left to the game (" .. tostring(action) .. ")")
dialog:Show()
action, target = Press()
check(action == "CLICK DialogKey_Numy_MainClickProxyFrame:LeftButton" and target == dialog.Buy,
  "the window shown: the key clicks Accept (" .. tostring(action) .. ")")
check(proxy._propagate ~= false, "the key not swallowed")
M.Press(proxy, "LeftButton") -- (the bound key's click: the player's press through DialogKey's button)
check(bought == 1 and not dialog:IsShown(), "the click bought the item, the window closed (" .. bought .. ")")
dialog:Show()

out("== typing")
search:SetFocus()
dialog:Hide(); dialog:Show()
check(GetCurrentKeyBoardFocus() == nil, "the search box let go when the window shows")
action, target = Press()
check(target == dialog.Buy, "then the key clicks Accept")
local chat = CreateFrame("EditBox", "ChatFrame1EditBox", UIParent)
chat:SetFocus()
dialog:Hide(); dialog:Show()
check(GetCurrentKeyBoardFocus() == chat, "the chat's box kept")
action, target = Press()
check(action == nil, "typing in the chat: the key left to the box")
chat:ClearFocus()

out("== off")
core.db.auctionatorBuy = false
dialog:Hide(); search:SetFocus(); dialog:Show()
check(GetCurrentKeyBoardFocus() == search, "off: the search box kept")
search:ClearFocus()
action, target = Press()
check(action == nil and target ~= dialog.Buy, "off: the key left to the game")
core.db.auctionatorBuy = true

out("== in a fight")
S.inCombat = true; M.Fire("PLAYER_REGEN_DISABLED")
action = Press()
check(action == nil, "in a fight: nothing bound")
S.inCombat = false; M.Fire("PLAYER_REGEN_ENABLED")

out("== a stack bought by quantity (Confirm purchase of x1 for ...?): its Accept by the key")
local buyCom = CreateFrame("Frame", "AuctionatorBuyCommodityFrame", shopping) -- (made after the auction house showed)
local final = CreateFrame("Frame", nil, buyCom); final:Hide()
buyCom.FinalConfirmationDialog = final
local confirmed = 0
final.AcceptButton = CreateFrame("Button", nil, final)
final.AcceptButton:SetScript("OnClick", function() confirmed = confirmed + 1; final:Hide() end)
final.CancelButton = CreateFrame("Button", nil, final)
local quantity = CreateFrame("EditBox", nil, buyCom)
dialog:Hide()
action = Press() -- (the key's check hooks the frames made late)
check(action == nil, "no window shown: the key free")
check(dk.AuctionatorCommodityDialog() == final, "the stack's window found")
quantity:SetFocus()
final:Show()
check(GetCurrentKeyBoardFocus() == nil, "the quantity box let go when the window shows")
action, target = Press()
check(action == "CLICK DialogKey_Numy_MainClickProxyFrame:LeftButton" and target == final.AcceptButton,
  "the window shown: the key clicks Accept (" .. tostring(action) .. ")")
M.Press(proxy, "LeftButton")
check(confirmed == 1 and not final:IsShown(), "the click confirmed the purchase, the window closed (" .. confirmed .. ")")
core.db.auctionatorBuy = false
final:Show()
action, target = Press()
check(action == nil and target ~= final.AcceptButton, "off: the key left to the game")
core.db.auctionatorBuy = true
final:Hide()

out("== another frame's window not mistaken")
dialog:Hide()
action = Press()
check(action == nil, "the window hidden again: the key free")
check(#(M.blocked or {}) == 0, "nothing blocked")
out("")
out(fails .. " failure(s)")
