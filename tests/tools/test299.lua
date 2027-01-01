-- GPS Forever built in (Modules/GPSForever, Marijan's, GPL-3.0-or-later): a middle click on the world map puts your
-- pin but no longer leads there by itself; a right click on the pin opens its menu, "Set as destination" starts the
-- GPS (unticked: it stops), "Remove the pin"; a middle click on the pin removes it. Its launcher: a round button on
-- the world map (the map's column of addon buttons), no icon on the screen; left click: its window, right: stop.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
-- (the game's world map, as GPS Forever reads it: its map ID, its scroll container and canvas)
WorldMapFrame = CreateFrame("Frame", "WorldMapFrame", UIParent)
WorldMapFrame:SetSize(1000, 700); WorldMapFrame:SetPoint("CENTER"); WorldMapFrame:Hide()
WorldMapFrame.ScrollContainer = CreateFrame("Frame", nil, WorldMapFrame)
WorldMapFrame.ScrollContainer:SetAllPoints()
WorldMapFrame.ScrollContainer.Child = CreateFrame("Frame", nil, WorldMapFrame.ScrollContainer)
WorldMapFrame.ScrollContainer.Child:SetAllPoints()
function WorldMapFrame.ScrollContainer:GetCanvasScale() return 1 end
function WorldMapFrame.ScrollContainer:GetNormalizedCursorPosition() return 0.5, 0.5 end
function WorldMapFrame:GetMapID() return 1429 end
function WorldMapFrame:GetCanvas() return self.ScrollContainer.Child end
WorldMapFrame.pinPools = {}
function WorldMapFrame:AddDataProvider(p) p.owningMap = self; if p.OnAdded then p:OnAdded(self) end end
function WorldMapFrame:RemoveAllPinsByTemplate() end
function WorldMapFrame:EnumeratePinsByTemplate() return function() end end
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
for _ = 1, 200 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end
do local f = io.open(ADDON_DIR .. "/Modules/GPSForever/Core.lua", "rb")
  if not f then out("  ok   not in this version (GPS Forever: not in Light)"); out("0 failure(s)"); return 0 end
  f:close() end
local G = ns.GPSPrivate
check(ns.GPSRuns == true and type(G) == "table" and G.Core and G.MapLine and G.UI, "the module runs, in its own table")
check(ns.Sync ~= G.Sync and ns.UI ~= G.UI, "Clara's own table untouched (its sync is Clara's)")
check(type(ClaraGPSDB) == "table", "its settings: ClaraGPSDB")
local Core, MapLine, UI = G.Core, G.MapLine, G.UI

out("== a middle click on the map: the pin, no route by itself")
WorldMapFrame:Show()
local r = Core.MapMiddleClick(1429, 0.5, 0.5, 1000)
check(r == "set" and Core.MyPin() ~= nil, "the pin put (" .. tostring(r) .. ")")
check(Core.dest == nil and not Core.PinIsDest(), "not led there by itself")
MapLine.Redraw()
check(MapLine.pinBtn and MapLine.pinBtn:IsShown(), "a button over the pin (its right click)")

out("== a right click on the pin: its menu, Set as destination")
MapLine.pinBtn:Click("RightButton")
check(M.MenuItem(ns.L.GPS_SET_DEST) and M.MenuItem(ns.L.GPS_REMOVE_PIN), "its menu: Set as destination, Remove the pin")
M.MenuPick(ns.L.GPS_SET_DEST)
check(Core.dest and Core.dest.source == "pin" and Core.PinIsDest() and Core.MyPin().dest == true, "set as destination: the GPS leads there")
out("== the pin moved while it is the destination: still one")
Core.MapMiddleClick(1429, 0.2, 0.2, 1000)
check(Core.MyPin() and Core.MyPin().dest == true and Core.dest and Core.dest.source == "pin", "led to the new place")
MapLine.Redraw()
MapLine.pinBtn:Click("RightButton")
M.MenuPick(ns.L.GPS_SET_DEST)
check(not Core.PinIsDest() and Core.dest == nil and Core.MyPin() ~= nil, "unticked: the navigation stops, the pin stays")
out("== a middle click on the pin: removed")
MapLine.pinBtn:Click("MiddleButton")
check(Core.MyPin() == nil, "removed")

out("== its launcher on the world map, none on the screen")
WorldMapFrame:Hide(); WorldMapFrame:Show()
local b = UI.Launcher()
check(b and b:GetParent() == WorldMapFrame and b:IsShown(), "a button on the world map")
check(_G.GPSForeverButton == nil or _G.GPSForeverButton:GetParent() == WorldMapFrame, "no icon on the screen (UIParent)")
b:GetScript("OnEnter")(b)
local tip = table.concat(GameTooltip._lines or {}, " | ")
check(tip:find("GPS Forever", 1, true) and tip:find(ns.L.GPS_NO_ROUTE, 1, true), "its tooltip: " .. tip:sub(1, 80))
out("== teleport items: the engineers' and WoW Forever's SAF-T / EZ-Thro, in the route's choices when usable")
M.ITEMS[260820] = { "SAF-T Emergency Ripper: Everlook", 133873 }
M.ITEMS[18986] = { "Ultrasafe Transporter: Gadgetzan", 133873 }
local usable = { [260820] = true, [18986] = false }
C_Item.IsUsableItem = function(i) return usable[i] == true, false end
S.bags = S.bags or {}
local saft = { itemID = 260820, level = 55 }
check(not Core.ItemTeleportReady(saft), "not in the bags: not used")
S.bags[260820] = 1
check(Core.ItemTeleportReady(saft), "in the bags, level 60, usable, off cooldown: used")
S.itemCooldowns = { [260820] = { GetTime() - 10, 14400 } }
C_Container = C_Container or {}; C_Container.GetItemCooldown = C_Item.GetItemCooldown
check(not Core.ItemTeleportReady(saft), "on its cooldown: not used")
S.itemCooldowns = nil
S.bags[18986] = 1
check(not Core.ItemTeleportReady({ itemID = 18986, level = 0 }), "an engineer's transporter the game says can't be used (no skill): not used")
Core.MapMiddleClick(1429, 0.5, 0.5, 1000); Core.SetPinDest(true)
local world = Core.BuildWorld({ x = 0, y = 0, inst = 1, zone = 1429 })
local found, foundEngi
for _, tp in ipairs(world and world.teleports or {}) do
  if tp.itemID == 260820 and tp.city == "Everlook" and tp.name == "SAF-T Emergency Ripper: Everlook" then found = true end
  if tp.itemID == 18986 then foundEngi = true end
end
check(found, "the SAF-T Ripper: among the teleports the route may take (to Everlook)")
check(not foundEngi, "the unusable one: not among them")
out("")
out(fails .. " failure(s)")
return fails
