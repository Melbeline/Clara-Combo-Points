-- DialogKey (Modules/DialogKey): the game's auction house, an item's auctions listed (Browse Auctions): an auction picked,
-- the key (Space) presses Buyout (then the game's confirmation, taken by the key as a popup). Nothing picked (its button
-- greyed), another view, the option off: the key left to the game. On by default on the owner's accounts only.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
local dk = _G.DialogKeyNS
if not (dk and dk.Core and dk.AuctionBuyoutOn) then out("  FAIL DialogKey's Buyout not there"); out("1 failure(s)"); return 1 end
local core = dk.Core
local proxy = core.frame

out("== by default: on the owner's accounts only")
local money = ns.Money
core.db.auctionBuyout = nil
ns.Money = { db = { me = "THIS", accounts = { THIS = { n = "ICKSTU" } } } }
check(dk.AuctionBuyoutOn() == true, "ICKSTU: on")
ns.Money.db.accounts = { THIS = { n = "MAYAMAS" } }
check(dk.AuctionBuyoutOn() == false, "MAYAMAS: off")
dk.SetAuctionBuyout(true)
check(core.db.auctionBuyout == true and dk.AuctionBuyoutOn(), "ticked: kept on")
ns.Money = money

out("== the auction house, an item's list")
AuctionHouseFrameDisplayMode = AuctionHouseFrameDisplayMode or { ItemBuy = { "ItemBuyFrame" }, CommoditiesBuy = { "CommoditiesBuyFrame" } }
local ah = _G.AuctionHouseFrame or CreateFrame("Frame", "AuctionHouseFrame", UIParent)
ah:Show()
ah.ItemBuyFrame = ah.ItemBuyFrame or CreateFrame("Frame", nil, ah)
local bf = CreateFrame("Frame", nil, ah.ItemBuyFrame)
ah.ItemBuyFrame.BuyoutFrame = bf
local bought = 0
bf.BuyoutButton = CreateFrame("Button", nil, bf)
bf.BuyoutButton:SetScript("OnClick", function() bought = bought + 1 end)
ah.displayMode = AuctionHouseFrameDisplayMode.ItemBuy

local function Press(key)
  M.overrideBindings[proxy] = nil
  proxy:SetAttribute("clickbutton", nil)
  M.Key(proxy, key or "SPACE")
  local action = M.overrideBindings[proxy] and M.overrideBindings[proxy][key or "SPACE"]
  return action, proxy:GetAttribute("clickbutton")
end
bf.BuyoutButton:Disable()
local action, target = Press()
check(action == nil and target == nil, "nothing picked (Buyout greyed): the key left to the game")
bf.BuyoutButton:Enable()
action, target = Press()
check(action == "CLICK DialogKey_Numy_MainClickProxyFrame:LeftButton" and target == bf.BuyoutButton, "an auction picked: the key presses Buyout (" .. tostring(action) .. ")")
M.Press(proxy, "LeftButton")
check(bought == 1, "the click: Buyout pressed (" .. bought .. ")")
ah.displayMode = AuctionHouseFrameDisplayMode.CommoditiesBuy
action, target = Press()
check(target ~= bf.BuyoutButton, "another view: not Buyout")
ah.displayMode = AuctionHouseFrameDisplayMode.ItemBuy
dk.SetAuctionBuyout(false)
action, target = Press()
check(target ~= bf.BuyoutButton, "off: not Buyout")
dk.SetAuctionBuyout(true)
out("== typing in the chat")
local chat = _G.ChatFrame1EditBox or CreateFrame("EditBox", "ChatFrame1EditBox", UIParent)
chat:SetFocus()
action, target = Press()
check(action == nil, "the key left to the box")
chat:ClearFocus()
out("")
out(fails .. " failure(s)")
return fails
