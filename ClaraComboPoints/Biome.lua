-- Clara Combo Points - the biome the player is in. In WoW Forever many trinkets, rings and sets work, or work better,
-- in a biome: Forest and Grassland, Marsh and Swamp, Wasteland, Desert, Snowy, Mountainous, Haunted, Underground,
-- Stronghold or City, Volcanic. The game shows none of it, and gives addons no way to ask: the biomes come from a
-- table of places (zones, dungeons, raids, some towns), Wowhead's biome guide as the BiomeInfo addon keeps it (MIT,
-- (c) 2026 Lahume-wow); a zone can have several.
--   * On the minimap's rim, beside the game's day and night circle and drawn like it (its gold ring): a round picture
--     of the biome, cut in halves, thirds or quarters where a place has several. Its tooltip names the place and its
--     biomes. Dragged, it goes round the rim (along the edge of a square minimap, Leatrix Plus's); a right click puts
--     it back beside the day and night circle.
--   * On the world map, in the coordinates' strip at its bottom: the biomes after "Player: 66.4, 24.0", small.
--   * Off by default: a new biome announced in the middle of the screen, the way the game shows a new zone's name.
-- Each a box on Clara's settings page. Nothing is sent, nothing of the game's is changed.
local ADDON, ns = ...
local L = ns.L

function ns:BiomeIcon() return not self.sv or self.sv.biomeIcon ~= false end
function ns:BiomeMapText() return not self.sv or self.sv.biomeMapText ~= false end
function ns:BiomeAnnounce() return self.sv and self.sv.biomeAnnounce == true or false end

local issecret = issecretvalue or function() return false end
local function Plain(v) return v ~= nil and not issecret(v) end
local function Text(v) if Plain(v) and type(v) == "string" and v ~= "" then return v end end
local function Num(v) if Plain(v) and type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge then return v end end

local B = {}
ns.Biome = B

---------------------------------------------------------------------------
-- The biomes and the places
---------------------------------------------------------------------------
local F, M, W, D, S = "FOREST", "MARSH", "WASTELAND", "DESERT", "SNOWY"
local MT, H, U, C, V = "MOUNTAIN", "HAUNTED", "UNDERGROUND", "CITY", "VOLCANIC"
local ORDER = { F, M, W, D, S, MT, H, U, C, V }
B.ORDER = ORDER

local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\Biomes\\"
local COLORS = {
  FOREST = { 0.45, 0.85, 0.35 }, MARSH = { 0.45, 0.75, 0.6 }, WASTELAND = { 0.9, 0.6, 0.35 },
  DESERT = { 1, 0.85, 0.45 }, SNOWY = { 0.7, 0.9, 1 }, MOUNTAIN = { 0.8, 0.75, 0.7 },
  HAUNTED = { 0.7, 0.6, 1 }, UNDERGROUND = { 0.75, 0.62, 0.5 }, CITY = { 1, 0.82, 0.3 }, VOLCANIC = { 1, 0.45, 0.25 },
}
function B.Icon(key) return MEDIA .. (COLORS[key] and key or "UNKNOWN") end
function B.Name(key) return L["BIOME_" .. key] or key end
function B.Colored(key)
  local c = COLORS[key] or { 1, 1, 1 }
  return ("|cff%02x%02x%02x%s|r"):format(c[1] * 255, c[2] * 255, c[3] * 255, B.Name(key))
end

-- [area ID] = { its English name, its biomes... } (the area's name in the client's language read from the game)
local ZONES = {
  -- Eastern Kingdoms
  [36] = { "Alterac Mountains", S, MT }, [45] = { "Arathi Highlands", F, MT }, [3] = { "Badlands", W, D, MT },
  [25] = { "Blackrock Mountain", MT, C }, [4] = { "Blasted Lands", W, D }, [46] = { "Burning Steppes", W, MT },
  [41] = { "Deadwind Pass", W, MT, H }, [1] = { "Dun Morogh", F, S, MT }, [10] = { "Duskwood", F, H },
  [139] = { "Eastern Plaguelands", F, W, H }, [12] = { "Elwynn Forest", F }, [267] = { "Hillsbrad Foothills", F, MT },
  [47] = { "The Hinterlands", F, MT }, [1537] = { "Ironforge", U, C }, [38] = { "Loch Modan", F, MT },
  [44] = { "Redridge Mountains", F, MT }, [16591] = { "Riverglades", F, M }, [51] = { "Searing Gorge", W, MT },
  [130] = { "Silverpine Forest", F, W, H }, [1519] = { "Stormwind City", F, C }, [33] = { "Stranglethorn Vale", F, MT },
  [8] = { "Swamp of Sorrows", F, M, H }, [85] = { "Tirisfal Glades", F, W, H }, [1497] = { "Undercity", W, H, U, C },
  [28] = { "Western Plaguelands", F, W, H }, [40] = { "Westfall", F, W }, [11] = { "Wetlands", F, M },
  -- Kalimdor
  [331] = { "Ashenvale", F }, [16] = { "Azshara", F, MT }, [17] = { "The Barrens", W, D, MT },
  [148] = { "Darkshore", F, M }, [1657] = { "Darnassus", F, C }, [405] = { "Desolace", W, D }, [14] = { "Durotar", W, D },
  [15] = { "Dustwallow Marsh", F, M }, [361] = { "Felwood", F, W, H }, [357] = { "Feralas", F, M },
  [493] = { "Moonglade", F }, [616] = { "Mount Hyjal", F, MT }, [215] = { "Mulgore", F, MT },
  [1637] = { "Orgrimmar", W, D, C }, [16651] = { "Shen'dralas", F, W, H }, [1377] = { "Silithus", W, D },
  [406] = { "Stonetalon Mountains", F, MT }, [440] = { "Tanaris", W, D }, [141] = { "Teldrassil", F },
  [400] = { "Thousand Needles", D, MT }, [1638] = { "Thunder Bluff", MT, C }, [490] = { "Un'Goro Crater", F, M },
  [618] = { "Winterspring", F, S, MT },
  -- Dungeons, raids and the like
  [3428] = { "Ahn'Qiraj", D, C }, [16620] = { "Alcaz Prison", U, C }, [719] = { "Blackfathom Deeps", C },
  [16554] = { "Blackmaw Hold", F, MT, U, C }, [1584] = { "Blackrock Depths", U, C }, [1583] = { "Blackrock Spire", U, C },
  [2677] = { "Blackwing Lair", U, C }, [16544] = { "City of Dalaran", C }, [1581] = { "The Deadmines", U, C },
  [2557] = { "Dire Maul", F, H, C }, [16550] = { "The Drowned City", M, H, C },
  [16732] = { "Excavation Site: Wetlands", F, M }, [721] = { "Gnomeregan", U, C },
  [16919] = { "The Hall of Thanes", H, U, C }, [16842] = { "Krol'dok Stronghold", F, MT, C },
  [2100] = { "Maraudon", M, H, U }, [2717] = { "Molten Core", U }, [3456] = { "Naxxramas", H, C },
  [2159] = { "Onyxia's Lair", U }, [2437] = { "Ragefire Chasm", U }, [722] = { "Razorfen Downs", W, H, C },
  [491] = { "Razorfen Kraul", W, C }, [3429] = { "Ruins of Ahn'Qiraj", D, C }, [16611] = { "Ruins of Lordaeron", W, H, C },
  [796] = { "Scarlet Monastery", H, C }, [2057] = { "Scholomance", H, C }, [209] = { "Shadowfang Keep", F, H, C },
  [16667] = { "The Shaper's Terrace", F, M }, [717] = { "The Stockade", U, C }, [2017] = { "Stratholme", W, H, C },
  [16076] = { "Temple of Ahn'Qiraj", D, C }, [1477] = { "The Temple of Atal'Hakkar", M, H, C },
  [1337] = { "Uldaman", D, U, C }, [718] = { "Wailing Caverns", M, U }, [16593] = { "Zephras Isle", F, MT },
  [1176] = { "Zul'Farrak", W, D, H, C }, [1977] = { "Zul'Gurub", F, H, C },
  -- Battlegrounds and islands
  [2597] = { "Alterac Valley", F, S, MT }, [3358] = { "Arathi Basin", F, MT }, [16606] = { "Darkspear Islands", F },
  [3277] = { "Warsong Gulch", F, C },
}
-- Places inside a zone with their own biomes: [area ID or English name] = { name, biomes..., zone = its zone's ID }
local SUBZONES = {
  [35] = { "Booty Bay", F, C, zone = 33 }, [489] = { "Thalanaar", F, zone = 357 }, [2255] = { "Everlook", C, zone = 618 },
  [976] = { "Gadgetzan", C, zone = 440 }, [3478] = { "Gates of Ahn'Qiraj", D, C, zone = 1377 },
  ["Dalaran"] = { "Dalaran", C, zone = 16544 }, ["Valanaar"] = { "Valanaar", F, C, zone = 16593 },
}
B.ZONES, B.SUBZONES = ZONES, SUBZONES

local function Key(s) return s and s:lower() end

local function AreaName(id)
  local get = type(id) == "number" and C_Map and C_Map.GetAreaInfo
  if not get then return nil end
  local ok, name = pcall(get, id)
  return ok and Text(name) or nil
end

local function Names(id, english)
  local list, here = {}, AreaName(id)
  if here then list[#list + 1] = here end
  if english and english ~= here then list[#list + 1] = english end
  return list
end

local function Biomes(entry)
  local set, list = {}, {}
  for i = 2, #entry do set[entry[i]] = true end
  for _, key in ipairs(ORDER) do if set[key] then list[#list + 1] = key end end
  return list
end

local byZone, bySub, zoneNames
local function Index()
  if byZone then return end
  byZone, bySub, zoneNames = {}, {}, {}
  for id, entry in pairs(ZONES) do
    local names = Names(id, entry[1])
    zoneNames[id] = names
    local place = { name = names[1], list = Biomes(entry) }
    for _, n in ipairs(names) do byZone[Key(n)] = place end
  end
  for id, entry in pairs(SUBZONES) do
    local names = type(id) == "number" and Names(id, entry[1]) or { entry[1] }
    local place = { name = names[1], list = Biomes(entry), zone = entry.zone }
    for _, n in ipairs(names) do
      local k = Key(n)
      bySub[k] = bySub[k] or {}
      table.insert(bySub[k], place)
    end
  end
end

local function InZone(place, zone, instance)
  if not place.zone then return true end
  for _, n in ipairs(zoneNames[place.zone] or {}) do
    local k = Key(n)
    if k == zone or k == instance then return true end
  end
  return false
end

-- Where the player is: { zone, subzone, instance, name, list = { biome keys } }
local function Where()
  Index()
  local zone = Text(GetRealZoneText and GetRealZoneText()) or Text(GetZoneText and GetZoneText())
  local sub = Text(GetSubZoneText and GetSubZoneText())
  local instance
  if IsInInstance and IsInInstance() and GetInstanceInfo then
    local ok, name = pcall(GetInstanceInfo)
    instance = ok and Text(name) or nil
  end
  local kz, ks, ki = Key(zone), Key(sub), Key(instance)
  local place
  for _, p in ipairs(ks and bySub[ks] or {}) do
    if InZone(p, kz, ki) then place = p break end
  end
  place = place or (ki and ks and byZone[ks]) or (kz and byZone[kz]) or (ki and byZone[ki])
    or (not ki and ks and byZone[ks]) -- (a place the game names only as a subzone)
  return { zone = zone, subzone = sub, instance = instance, name = place and place.name or sub or zone or instance,
    list = place and place.list or {} }
end
B.Where = Where

local here
local function Same(a, b)
  if #a ~= #b then return false end
  for i = 1, #a do if a[i] ~= b[i] then return false end end
  return true
end
function B.Here() if not here then here = Where() end return here end

---------------------------------------------------------------------------
-- The picture on the minimap's rim
---------------------------------------------------------------------------
local RING_ATLAS, DISC_ATLAS = "UI-HUD-Minimap-Frame-Cycle", "UI-HUD-Minimap-DayCycle" -- (the day and night circle's)
local ROUND_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local DIEL_X, DIEL_Y = 55, 86 -- (the day and night circle's place, from the minimap's centre: Camelot/Diel.lua)
local GAP = 1                 -- between the two circles
local DEFAULT_ANGLE = 40      -- with no day and night circle to stand beside
local SQUARE_PAD, CORNER_INSET = 5, 10 -- (a square minimap's edge: LibDBIcon's)

local function Atlas(name)
  local get = C_Texture and C_Texture.GetAtlasInfo
  if not get then return nil end
  local ok, info = pcall(get, name)
  if ok and type(info) == "table" and Num(info.width) and Num(info.height) then return info end
end

local function Square() return type(GetMinimapShape) == "function" and GetMinimapShape() == "SQUARE" end

local function Container() return MinimapCluster and MinimapCluster.MinimapContainer or nil end

-- The day and night circle: its angle and distance from the minimap's centre (shown, and round minimap)
local function Diel()
  local diel = MinimapCluster and MinimapCluster.DielFrame
  if not (diel and diel.IsShown and diel:IsShown()) or Square() then return nil end
  local x, y = DIEL_X, DIEL_Y
  local ok, _, _, _, px, py = pcall(diel.GetPoint, diel, 1)
  local s = Container() and Num(Container():GetScale()) or 1
  if ok and Num(px) and Num(py) and s > 0 then x, y = px / s, py / s end
  local r = math.sqrt(x * x + y * y)
  if r < 1 then return nil end
  return math.deg(math.atan2(y, x)), r, diel
end

local ind -- the frame
local function Size()
  local ring = Atlas(RING_ATLAS)
  return ring and ring.width or 30, ring and ring.height or 30
end

-- The default place: beside the day and night circle, clockwise (or 40 degrees up the rim)
local function DefaultAngle()
  local angle, r, diel = Diel()
  if not angle then return DEFAULT_ANGLE end
  local w = Size()
  local dw = Num(diel:GetWidth()) or w
  local chord = math.min(2 * r - 1, dw / 2 + w / 2 + GAP)
  return (angle - math.deg(2 * math.asin(chord / (2 * r)))) % 360
end
B.DefaultAngle = DefaultAngle

local function SavedAngle()
  local a = ns.sv and Num(ns.sv.biomeAngle)
  return a or DefaultAngle()
end

-- Put it on the rim at `angle` degrees (counter-clockwise from the right), as the day and night circle sits on it:
-- the same distance from the centre, its size kept whatever the minimap's scale
local function Place(angle)
  if not ind or not Minimap or ind.classic then return end
  local container = ind:GetParent()
  local s = container and container ~= Minimap and Num(container:GetScale()) or 1
  if s <= 0 then s = 1 end
  ind:SetScale(1 / s)
  local rad = math.rad(angle)
  local x, y = math.cos(rad), math.sin(rad)
  local mw, mh = Num(Minimap:GetWidth()) or 140, Num(Minimap:GetHeight()) or 140
  local ms = container ~= Minimap and Num(Minimap:GetScale()) or 1
  if Square() then
    local hw, hh = mw * ms / 2 + SQUARE_PAD, mh * ms / 2 + SQUARE_PAD
    x = math.max(-hw, math.min(x * (math.sqrt(2) * hw - CORNER_INSET), hw))
    y = math.max(-hh, math.min(y * (math.sqrt(2) * hh - CORNER_INSET), hh))
  else
    local _, r = Diel()
    r = r or (math.max(mw, mh) * ms / 2 + 3)
    x, y = x * r, y * r
  end
  ind:ClearAllPoints()
  ind:SetPoint("CENTER", Minimap, "CENTER", x * s, y * s)
  ind.angle = angle
end
B.Place = Place

-- The picture: one biome whole; two in halves, three in thirds (side by side, the middle of each); four in quarters
local function Paint()
  if not ind then return end
  local list = B.Here().list
  local n = math.min(#list, 4)
  local size = ind.inner
  for i, tex in ipairs(ind.slices) do tex:Hide(); tex:ClearAllPoints() end
  for _, line in ipairs(ind.lines) do line:Hide(); line:ClearAllPoints() end
  if n == 0 then
    local tex = ind.slices[1]
    tex:SetTexture(B.Icon(nil))
    tex:SetTexCoord(0, 1, 0, 1)
    tex:SetAllPoints(ind.disc)
    tex:Show()
    ind.keys = {}
    return
  end
  ind.keys = { unpack(list, 1, n) }
  if n == 4 then
    local half = size / 2
    for i = 1, 4 do
      local tex = ind.slices[i]
      local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
      tex:SetTexture(B.Icon(list[i]))
      tex:SetTexCoord(0.25, 0.75, 0.25, 0.75)
      tex:SetSize(half, half)
      tex:SetPoint("TOPLEFT", ind.disc, "TOPLEFT", col * half, -row * half)
      tex:Show()
    end
    local v, h = ind.lines[1], ind.lines[2]
    v:SetSize(1, size); v:SetPoint("CENTER", ind.disc, "CENTER"); v:Show()
    h:SetSize(size, 1); h:SetPoint("CENTER", ind.disc, "CENTER"); h:Show()
    return
  end
  local w = size / n
  local cut = (1 - 1 / n) / 2
  for i = 1, n do
    local tex = ind.slices[i]
    tex:SetTexture(B.Icon(list[i]))
    tex:SetTexCoord(n == 1 and 0 or cut, n == 1 and 1 or 1 - cut, 0, 1)
    tex:SetSize(w, size)
    tex:SetPoint("TOPLEFT", ind.disc, "TOPLEFT", (i - 1) * w, 0)
    tex:Show()
    if i > 1 then
      local line = ind.lines[i - 1]
      line:SetSize(1, size)
      line:SetPoint("CENTER", ind.disc, "TOPLEFT", (i - 1) * w, -size / 2)
      line:Show()
    end
  end
end
B.Paint = Paint

local function Tooltip(self)
  if self.dragging then return end
  local h = B.Here()
  GameTooltip:SetOwner(self, "ANCHOR_LEFT")
  GameTooltip:SetText(L.BIOME_TITLE, 1, 0.82, 0)
  if h.name then GameTooltip:AddLine(h.name, 1, 1, 1) end
  if #h.list == 0 then
    GameTooltip:AddLine(L.BIOME_NONE, 0.7, 0.7, 0.7, true)
  else
    for _, key in ipairs(h.list) do
      GameTooltip:AddLine(("|T%s:16:16|t %s"):format(B.Icon(key), B.Colored(key)))
    end
  end
  GameTooltip:AddLine(L.BIOME_TIP, 0.6, 0.6, 0.6, true)
  GameTooltip:AddLine(self.classic and L.BIOME_DRAG_SHIFT or L.BIOME_DRAG, 0.5, 0.5, 0.5, true)
  GameTooltip:Show()
end

local function FollowCursor(self)
  local centre = Minimap -- (the day and night circle's centre too: the minimap sits in the middle of its container)
  local cx, cy = centre:GetCenter()
  local scale = centre:GetEffectiveScale()
  local x, y = GetCursorPosition()
  cx, cy, scale, x, y = Num(cx), Num(cy), Num(scale), Num(x), Num(y)
  if not (cx and cy and scale and x and y) or scale <= 0 then return end
  local a = math.deg(math.atan2(y / scale - cy, x / scale - cx)) % 360
  self.dragAngle = a
  Place(a)
end

-- The picture's parts on `frame`, over `disc` (a round `size` wide): four pieces and three lines, masked round
local function Slices(frame, disc, size)
  frame.disc, frame.inner = disc, size
  frame.mask = frame:CreateMaskTexture()
  frame.mask:SetTexture(ROUND_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
  frame.mask:SetAllPoints(disc)
  frame.slices, frame.lines = {}, {}
  for i = 1, 4 do
    local tex = frame:CreateTexture(nil, "ARTWORK", nil, 3)
    tex:AddMaskTexture(frame.mask)
    frame.slices[i] = tex
  end
  for i = 1, 3 do
    local line = frame:CreateTexture(nil, "ARTWORK", nil, 5)
    line:SetColorTexture(0.1, 0.07, 0.03, 0.9)
    line:AddMaskTexture(frame.mask)
    frame.lines[i] = line
  end
end

-- With ClassicUI built in (Clara's version with ClassicUI): a button of its minimap ring, with its look and rules (the
-- nearest clear spot, beside the day and night circle's; its drag, Shift held; its square minimap), the picture
-- cut the same way on its face
local ringSpec, ringShow, ringHide
local function ClassicRing()
  local cui = ns.QolRuns and ns:QolRuns("classicui") and ns.ClassicUIPrivate
  return cui and cui.RingButton and cui or nil
end

local function ResetClassic()
  local cui = ClassicRing()
  if cui and cui.db then cui.db.minimapBiomeAngle = nil end
  if ringSpec then ringSpec.freeAngle = nil end
  if ringShow then ringShow() end
end

local function BuildClassic(cui)
  if not ringSpec then
    ringSpec = {
      name = "ClaraBiomeIndicator", key = "minimapBiome", angleKey = "minimapBiomeAngle",
      angle = 350, free = true, -- (the nearest clear spot: under the mail, right of the map)
      face = function(icon) icon:SetTexture(B.Icon(nil)) end,
      onClick = function(_, mouse) if mouse == "RightButton" then ResetClassic() end end,
      tip = { anchor = "ANCHOR_LEFT", text = L.BIOME_TITLE, r = 1, g = 0.82, b = 0, lines = {} },
    }
    ringShow, ringHide = cui.RingButton(ringSpec)
  end
  ringShow()
  local b = ringSpec.button
  if not b then return nil end
  if not b.slices then
    local face = b.icon
    Slices(b, face, Num(face and face:GetWidth()) or 24)
    if face then face:SetAlpha(0) end
    b.classic = true
    b:SetScript("OnEnter", Tooltip)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  end
  return b
end

local function Build()
  if ind or not Minimap then return ind end
  local cui = ClassicRing()
  if cui then
    ind = BuildClassic(cui)
    if ind then Paint() end
    return ind
  end
  local parent = Container() or Minimap
  ind = CreateFrame("Button", "ClaraBiomeIndicator", parent)
  local w, h = Size()
  ind:SetSize(w, h)
  ind:SetFrameLevel(math.max(5, (Minimap:GetFrameLevel() or 0) + 5)) -- (as the day and night circle: above the arrow)
  ind.ignoreInLayout = true -- (not counted in the minimap cluster's size, as the day and night circle)
  ind:RegisterForClicks("RightButtonUp")
  ind:RegisterForDrag("LeftButton")
  local disc = Atlas(DISC_ATLAS)
  local inner = disc and math.min(disc.width, w - 4) or (w - 8)
  local holder = CreateFrame("Frame", nil, ind)
  holder:SetSize(inner, inner)
  holder:SetPoint("CENTER")
  Slices(ind, holder, inner)
  ind.ring = ind:CreateTexture(nil, "OVERLAY")
  if Atlas(RING_ATLAS) then
    ind.ring:SetAtlas(RING_ATLAS)
    ind.ring:SetAllPoints()
  else -- (another client: the ring of LibDBIcon's buttons)
    ind.ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    ind.ring:SetSize(w * 50 / 31, h * 50 / 31)
    ind.ring:SetPoint("TOPLEFT", ind, "TOPLEFT", -w * 2 / 31, h * 2 / 31)
  end
  ind:SetScript("OnEnter", Tooltip)
  ind:SetScript("OnLeave", function() GameTooltip:Hide() end)
  ind:SetScript("OnClick", function(_, button)
    if button == "RightButton" and ns.sv then
      ns.sv.biomeAngle = nil
      Place(DefaultAngle())
    end
  end)
  ind:SetScript("OnDragStart", function(self)
    self.dragging = true
    self.dragAngle = self.angle
    GameTooltip:Hide()
    self:SetScript("OnUpdate", FollowCursor)
  end)
  ind:SetScript("OnDragStop", function(self)
    self:SetScript("OnUpdate", nil)
    self.dragging = false
    if ns.sv and self.dragAngle then ns.sv.biomeAngle = self.dragAngle end
    Place(SavedAngle())
  end)
  Place(SavedAngle())
  Paint()
  return ind
end
B.Indicator = function() return ind end

local function ShowIcon()
  local on = ns:BiomeIcon()
  if on then Build() end
  if not ind then return end
  if ind.classic then
    if on then ringShow() else ringHide() end
  else
    ind:SetShown(on)
  end
  if on then Place(SavedAngle()); Paint() end
end
B.ShowIcon = ShowIcon

---------------------------------------------------------------------------
-- On the world map: after the player's coordinates
---------------------------------------------------------------------------
local mapLine
local function CoordsPanel()
  local map = WorldMapFrame
  local frames = map and map.overlayFrames
  if type(frames) ~= "table" then return nil end
  for _, f in ipairs(frames) do
    if type(f) == "table" and f.PlayerCoords and f.CursorCoords then return f end
  end
end
B.CoordsPanel = CoordsPanel

function B.MapText()
  local list = B.Here().list
  if #list == 0 then return "" end
  local parts = {}
  for _, key in ipairs(list) do parts[#parts + 1] = ("|T%s:12:12|t %s"):format(B.Icon(key), B.Name(key)) end
  return table.concat(parts, "  ")
end

local function PlaceMapLine(holder)
  local panel = holder:GetParent()
  local coords = panel.PlayerCoords
  local label = coords and coords.Label
  local text = holder.text
  text:SetText(B.MapText())
  local after = coords and coords:IsShown() and label and Num(label:GetStringWidth())
  local mode = after and ("after" .. math.floor(after)) or "alone"
  if mode == holder.mode then return end
  holder.mode = mode
  text:ClearAllPoints()
  if after then
    text:SetPoint("LEFT", coords, "LEFT", after + 10, 0)
  else
    text:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 0, 3)
  end
end

local function MapLine()
  if mapLine then return mapLine end
  local panel = CoordsPanel()
  if not panel then return nil end
  mapLine = CreateFrame("Frame", nil, panel)
  mapLine:SetSize(1, 1)
  mapLine:SetPoint("BOTTOMLEFT")
  mapLine.text = mapLine:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  mapLine.text:SetTextColor(0.8, 0.8, 0.75)
  mapLine:SetScript("OnUpdate", function(self, elapsed)
    self.wait = (self.wait or 0) - elapsed
    if self.wait > 0 then return end
    self.wait = 0.25
    PlaceMapLine(self)
  end)
  return mapLine
end
B.MapLine = function() return mapLine end

local function ShowMapText()
  local on = ns:BiomeMapText()
  if on then MapLine() end
  if not mapLine then return end
  mapLine:SetShown(on)
  if on then mapLine.wait = 0; mapLine.mode = nil end
end
B.ShowMapText = ShowMapText

---------------------------------------------------------------------------
-- A new biome announced, as the game announces a new zone
---------------------------------------------------------------------------
local banner
local FADE_IN, HOLD, FADE_OUT = 0.5, 2.0, 1.5
local function Banner()
  if banner then return banner end
  banner = CreateFrame("Frame", "ClaraBiomeBanner", UIParent)
  banner:SetFrameStrata("LOW")
  banner:SetSize(512, 40)
  local under = _G.PVPArenaTextString or _G.SubZoneTextString
  if under then banner:SetPoint("TOP", under, "BOTTOM", 0, -6) else banner:SetPoint("TOP", UIParent, "TOP", 0, -290) end
  banner.text = banner:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  if _G.SubZoneTextFont then pcall(banner.text.SetFontObject, banner.text, _G.SubZoneTextFont) end
  banner.text:SetPoint("TOP")
  banner:Hide()
  banner:SetScript("OnUpdate", function(self, elapsed)
    self.t = self.t + elapsed
    local t = self.t
    if t < FADE_IN then self:SetAlpha(t / FADE_IN)
    elseif t < FADE_IN + HOLD then self:SetAlpha(1)
    elseif t < FADE_IN + HOLD + FADE_OUT then self:SetAlpha(1 - (t - FADE_IN - HOLD) / FADE_OUT)
    else self:Hide() end
  end)
  return banner
end
B.Banner = function() return banner end

local function Announce(list)
  if #list == 0 then return end
  local parts = {}
  for _, key in ipairs(list) do parts[#parts + 1] = ("|T%s:24:24|t %s"):format(B.Icon(key), B.Colored(key)) end
  local f = Banner()
  f.text:SetText(table.concat(parts, "   "))
  f.t = 0
  f:SetAlpha(0)
  f:Show()
end
B.Announce = Announce

---------------------------------------------------------------------------
-- The place changes
---------------------------------------------------------------------------
local seen = false
local function Refresh()
  local old = here
  here = Where()
  if ind then Paint() end
  if mapLine then mapLine.wait = 0 end
  if old and old.zone and seen and not Same(old.list, here.list) and ns:BiomeAnnounce() then Announce(here.list) end
  if here.zone then seen = true end -- (the zone's name known: not at the login's first moment)
end
B.Refresh = Refresh

function ns:SetBiomeIcon(on)
  if not self.sv then return end
  if on then self.sv.biomeIcon = nil else self.sv.biomeIcon = false end
  ShowIcon()
end
function ns:SetBiomeMapText(on)
  if not self.sv then return end
  if on then self.sv.biomeMapText = nil else self.sv.biomeMapText = false end
  ShowMapText()
end
function ns:SetBiomeAnnounce(on)
  if not self.sv then return end
  self.sv.biomeAnnounce = on and true or nil
end

function ns:BiomeReport()
  local h = B.Here()
  return ("biome: %s / %s%s -> %s; minimap %s%s, map line %s, announce %s"):format(tostring(h.zone), tostring(h.subzone),
    h.instance and (" (" .. h.instance .. ")") or "", #h.list > 0 and table.concat(h.list, ",") or "none",
    ind and ind:IsShown() and (ind.classic and "on ClassicUI's ring" or "shown") or "off",
    ind and ind.angle and (" at " .. math.floor(ind.angle)) or "",
    mapLine and mapLine:IsShown() and "on" or (ns:BiomeMapText() and "waiting for the map" or "off"),
    ns:BiomeAnnounce() and "on" or "off")
end

local hooked = false
local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, arg)
  if event == "ADDON_LOADED" then
    if arg == "Blizzard_WorldMap" then ShowMapText() end
    return
  end
  if event == "PLAYER_LOGIN" then
    ShowIcon()
    ShowMapText()
    if not hooked and MinimapCluster and MinimapCluster.SetEditModeScale then
      hooked = true
      hooksecurefunc(MinimapCluster, "SetEditModeScale", function() if ind then Place(SavedAngle()) end end)
    end
    -- again once every addon has set the minimap up (Leatrix Plus's square one)
    if C_Timer then C_Timer.After(1, function() if ind and ind:IsShown() then Place(SavedAngle()) end end) end
  end
  if event == "PLAYER_ENTERING_WORLD" and ind and ind:IsShown() then Place(SavedAngle()) end
  Refresh()
end)
for _, e in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS",
  "ZONE_CHANGED_NEW_AREA" }) do
  pcall(events.RegisterEvent, events, e)
end
