-- The biome the player is in (Biome.lua): a round picture on the minimap's rim beside the game's day and night circle,
-- in halves, thirds or quarters where a place has several biomes; its tooltip; dragged round the rim (along the edge of
-- a square minimap); the biomes on the world map after the player's coordinates; a new biome announced (off by
-- default). The places by their name in the client's language too.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { gps = false, lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, classicui = false, tullarange = false, names = false,
  tooltipanchor = false, mail = false, reverseengineering = false } }
-- the minimap as WoW Forever has it: 198 wide in the middle of its container, the day and night circle on its rim
MinimapCluster = CreateFrame("Frame", "MinimapCluster", UIParent)
MinimapCluster.MinimapContainer = CreateFrame("Frame", nil, MinimapCluster)
MinimapCluster.MinimapContainer:SetSize(215, 226)
MinimapCluster.MinimapContainer:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
Minimap = CreateFrame("Frame", "Minimap", MinimapCluster.MinimapContainer)
Minimap:SetSize(198, 198)
Minimap:SetPoint("CENTER", MinimapCluster.MinimapContainer, "CENTER", 0, 0)
MinimapCluster.DielFrame = CreateFrame("Frame", nil, MinimapCluster.MinimapContainer)
MinimapCluster.DielFrame:SetSize(30, 30)
MinimapCluster.DielFrame:SetPoint("CENTER", 55, 86)
-- the place
local zone, sub = "Duskwood", ""
GetRealZoneText = function() return zone end
GetSubZoneText = function() return sub end
-- the client in French: the areas' names
local french = { [10] = "Bois de la Pénombre", [12] = "Forêt d'Elwynn" }
C_Map = C_Map or {}
C_Map.GetAreaInfo = function(id) return french[id] end

local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
local B = ns.Biome
if not B then out("(no biome in this version)"); out(""); out("0 failure(s)"); return end
M.Fire("PLAYER_ENTERING_WORLD")

local function Shown(ind)
  local n = 0
  for _, t in ipairs(ind.slices) do if t:IsShown() then n = n + 1 end end
  return n
end
local function Go(z, s, event)
  zone, sub = z, s or ""
  M.Fire(event or "ZONE_CHANGED_NEW_AREA")
end

out("== the places and their biomes")
local h = B.Here()
check(h.list[1] == "FOREST" and h.list[2] == "HAUNTED" and #h.list == 2, "Duskwood: Forest and Grassland, Haunted")
Go("Stranglethorn Vale", "Booty Bay")
h = B.Here()
check(h.list[1] == "FOREST" and h.list[2] == "MOUNTAIN" and h.list[3] == "CITY" and h.name == "Booty Bay", "Booty Bay, in Stranglethorn: its own (Forest, Mountainous, City: Biome Ahead 3.2.0)")
Go("Tanaris", "Booty Bay")
check(B.Here().list[1] == "WASTELAND", "a \"Booty Bay\" elsewhere: the zone's")
out("== Biome Ahead 3.2.0's table: Volcanic, the new places, the raids' rooms, an instance by its ID")
Go("Ironforge")
h = B.Here()
check(h.list[1] == "UNDERGROUND" and h.list[2] == "CITY" and h.list[3] == "VOLCANIC", "Ironforge: Underground, City, Volcanic")
Go("Burning Steppes")
check(B.Here().list[3] == "VOLCANIC", "Burning Steppes: Volcanic too")
local inst = nil
IsInInstance = function() return inst ~= nil end
GetInstanceInfo = function() if inst then return inst.name, "raid", 0, "", 0, 0, false, inst.id end end
inst = { name = "Hyjal Summit", id = 2981 }
Go("Hyjal Summit", "Verdant Labyrinth")
h = B.Here()
check(h.name == "Verdant Labyrinth" and h.list[1] == "FOREST" and h.list[3] == "HAUNTED", "a raid's area: Verdant Labyrinth (Forest, Mountainous, Haunted)")
Go("Hyjal Summit", "Pinnacle of the Dream")
check(B.Here().name == "Dreambound Pinnacle", "a room the game names another way (also): Dreambound Pinnacle")
Go("Hyjal Summit", "Hyjal Caverns")
check(B.Here().name == "Hyjal Caverns" and #B.Here().list == 2, "a room by its label: Hyjal Caverns (Forest, Mountainous)")
Go("The Undergrove", "")
h = B.Here()
check(h.name == "Hyjal Caverns", "inside a building (the zone named as a room, an instance): its interior, Hyjal Caverns (" .. tostring(h.name) .. ")")
inst = { name = "Some Other Name", id = 3052 }
Go("Somewhere", "")
check(B.Here().list[1] == "UNDERGROUND" and #B.Here().list == 1, "an instance named none of the table's: by its ID (The Barrow Deeps)")
inst = nil
Go("Bois de la Pénombre")
check(B.Here().list[2] == "HAUNTED", "the client in French: \"Bois de la Pénombre\" is Duskwood")
S.instance = { kind = "party" }
Go("The Deadmines", "", "PLAYER_ENTERING_WORLD")
check(B.Here().list[1] == "UNDERGROUND" and B.Here().list[2] == "CITY", "The Deadmines (a dungeon): Underground, City")
S.instance = nil
Go("Nowhere Land")
check(#B.Here().list == 0, "an unknown place: none")

out("== on the minimap's rim, beside the day and night circle")
local ind = B.Indicator()
check(ind and ind:IsShown() and ind:GetParent() == MinimapCluster.MinimapContainer, "built, in the minimap's container (not in the drawer's reach)")
check(ind.ring._atlas == "UI-HUD-Minimap-Frame-Cycle", "its ring: the day and night circle's")
local p, rel, _, x, y = ind:GetPoint(1)
local r = math.sqrt(x * x + y * y)
local a = math.deg(math.atan2(y, x))
check(rel == Minimap and math.abs(r - math.sqrt(55 * 55 + 86 * 86)) < 0.5, ("on the same circle as the day and night one (%.1f from the centre)"):format(r))
check(a < 57.4 - 20 and a > 57.4 - 35, ("clockwise beside it (%.1f degrees, the day and night circle at 57.4)"):format(a))
check(Shown(ind) == 1 and ind.slices[1]._file and ind.slices[1]._file:find("UNKNOWN", 1, true), "an unknown place: the question mark")
Go("Elwynn Forest")
check(Shown(ind) == 1 and ind.slices[1]._file:find("FOREST", 1, true) and ind.slices[1]._tc[1] == 0 and ind.slices[1]._tc[2] == 1, "Elwynn: the forest, whole")
check(ind.slices[1]._masks and ind.slices[1]._masks[1] == ind.mask, "round (masked)")
Go("Duskwood")
local s1, s2 = ind.slices[1], ind.slices[2]
check(Shown(ind) == 2 and s1._file:find("FOREST", 1, true) and s2._file:find("HAUNTED", 1, true), "Duskwood: two halves, forest and haunted")
check(s1._tc[1] == 0.25 and s1._tc[2] == 0.75 and s1._w == ind.inner / 2, "each half the middle of its picture")
check(ind.lines[1]:IsShown() and not ind.lines[2]:IsShown(), "one line between them")
Go("Alterac Mountains") -- (two) ; Dun Morogh: three
Go("Dun Morogh")
check(Shown(ind) == 3 and ind.slices[3]._file:find("MOUNTAIN", 1, true) and math.abs(ind.slices[1]._tc[1] - 1 / 3) < 1e-6, "Dun Morogh: three thirds")
Go("Undercity")
check(Shown(ind) == 4 and ind.slices[4]._file:find("CITY", 1, true) and ind.slices[4]._tc[3] == 0.25, "Undercity: four quarters")

out("== its tooltip")
ind._scripts.OnEnter(ind)
local tip = table.concat(GameTooltip._lines, "\n")
check(tip:find("Undercity", 1, true) and tip:find("Wasteland", 1, true) and tip:find("Stronghold or City", 1, true), "the place and its biomes")
ind._scripts.OnLeave(ind)
Go("Nowhere Land")
ind._scripts.OnEnter(ind)
check(table.concat(GameTooltip._lines, "\n"):find("No biome known", 1, true) ~= nil, "unknown: said so")
ind._scripts.OnLeave(ind)

out("== dragged round the rim, put back with a right click")
ind._scripts.OnDragStart(ind)
if M.ResetLayout then M.ResetLayout() end
local cx, cy = Minimap:GetCenter()
local eff = Minimap:GetEffectiveScale()
M.cursorX, M.cursorY = (cx - 100) * eff, cy * eff -- (in screen pixels; to the left of the centre: 180 degrees)
M.Frame(0.05)
ind._scripts.OnDragStop(ind)
check(math.abs((ClaraComboPointsDB.biomeAngle or -1) - 180) < 1, "the angle kept: " .. tostring(ClaraComboPointsDB.biomeAngle))
_, _, _, x, y = ind:GetPoint(1)
check(x < -100 and math.abs(y) < 1, "on the left of the rim")
ind._scripts.OnClick(ind, "RightButton")
_, _, _, x, y = ind:GetPoint(1)
check(ClaraComboPointsDB.biomeAngle == nil and x > 0 and y > 0, "a right click: beside the day and night circle again")

out("== a square minimap (Leatrix Plus): along its edge, no day and night circle")
GetMinimapShape = function() return "SQUARE" end
MinimapCluster.DielFrame:Hide()
B.Place(B.DefaultAngle())
_, _, _, x, y = ind:GetPoint(1)
check(math.abs(B.DefaultAngle() - 40) < 0.01 and x <= 99 + 5 + 0.01 and y <= 99 + 5 + 0.01 and (x > 95 or y > 95), ("on the edge, near the top right corner (%.0f, %.0f)"):format(x, y))
GetMinimapShape = nil
MinimapCluster.DielFrame:Show()

out("== on the world map, after the player's coordinates")
local panel = CreateFrame("Frame", nil, UIParent)
panel.CursorCoords = CreateFrame("Frame", nil, panel)
panel.PlayerCoords = CreateFrame("Frame", nil, panel)
panel.PlayerCoords:SetSize(100, 15)
panel.PlayerCoords:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 0, 3)
panel.PlayerCoords.Label = panel.PlayerCoords:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
panel.PlayerCoords.Label:SetAllPoints()
panel.PlayerCoords.Label:SetText("Player: 66.4, 24.0")
WorldMapFrame = CreateFrame("Frame", "WorldMapFrame", UIParent)
WorldMapFrame.overlayFrames = { CreateFrame("Frame", nil, WorldMapFrame), panel }
M.Fire("ADDON_LOADED", "Blizzard_WorldMap")
Go("Duskwood")
local line = B.MapLine()
check(line and line:GetParent() == panel, "a line in the coordinates' strip")
M.Frame(0.3)
local text = line.text:GetText() or ""
check(text:find("Forest and Grassland", 1, true) and text:find("Haunted", 1, true) and text:find("|T", 1, true), "Duskwood's biomes, with their pictures: " .. text)
local lp, lrel, _, lx = line.text:GetPoint(1)
check(lp == "LEFT" and lrel == panel.PlayerCoords and lx > panel.PlayerCoords.Label:GetStringWidth(), "after \"Player: 66.4, 24.0\"")
panel.PlayerCoords:Hide()
M.Frame(0.3)
lp, lrel = line.text:GetPoint(1)
check(lp == "BOTTOMLEFT" and lrel == panel, "no coordinates shown: at the strip's bottom alone")
panel.PlayerCoords:Show()
ns:SetBiomeMapText(false)
check(not line:IsShown(), "its box unticked: gone")
ns:SetBiomeMapText(true)
check(line:IsShown(), "ticked: back")

out("== a new biome announced, off by default")
check(not ns:BiomeAnnounce(), "off by default")
Go("Elwynn Forest")
check(not (B.Banner() and B.Banner():IsShown()), "off: nothing")
ns:SetBiomeAnnounce(true)
Go("Duskwood")
local banner = B.Banner()
check(banner and banner:IsShown() and banner.text:GetText():find("Haunted", 1, true), "on: Duskwood's biomes in the middle of the screen")
M.Frame(0.25)
check(banner:GetAlpha() > 0 and banner:GetAlpha() < 1, "fading in")
for _ = 1, 30 do M.Frame(0.2) end
check(not banner:IsShown(), "then gone")
Go("Duskwood", "Raven Hill")
check(not banner:IsShown(), "the same biomes: not again")
Go("Nowhere Land")
check(not banner:IsShown(), "no biome: nothing announced")

out("== the minimap picture's box")
ns:SetBiomeIcon(false)
check(not ind:IsShown() and ClaraComboPointsDB.biomeIcon == false, "unticked: hidden")
ns:SetBiomeIcon(true)
check(ind:IsShown(), "ticked: shown")
check(ns:BiomeReport():find("biome:", 1, true) ~= nil, "/cl souris: " .. ns:BiomeReport())

out("")
out(fails .. " failure(s)")
