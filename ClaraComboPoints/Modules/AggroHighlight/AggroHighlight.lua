local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - ClassicAggroHighlight (1.3.3, by dev7355608, MIT), built in (QoL.lua): who has aggro, on the
-- game's raid-style frames (party and raid, their pets too), in the threat color: yellow (about to take it), orange
-- (has it, not first), red (has it). Only in a group: alone (Solo Raid Frame's frame), none.
--
-- WoW Forever's raid frames have the game's own highlight (CompactUnitFrame_UpdateAggroHighlight, behind the game's
-- "Display Aggro Highlight" box), at the bottom of their artwork. ClassicAggroHighlight itself cannot run in Forever:
-- it hooks the game's CompactRaidFrameContainer_GetUnitFrame, gone from this client (an error at its loading, the rest
-- of it never run). Here, after each of the game's own updates of a frame's highlight (its threat events, its unit
-- changing), ClassicAggroHighlight's: a texture of Clara's on the frame, over its other artwork, in the threat color,
-- the game's own then hidden (not drawn twice). Nothing of the game's is called or written: its frames' fields only
-- read (a frame's field written by an addon taints the game's next updates of it, and its secret health then fails),
-- its updates hooked (hooksecurefunc). The game's reading kept secret (UnitThreatSituation, where threat is restricted):
-- the game's own highlight left as the game set it.

local ADDON, ns = ...

if not ns:QolRuns("aggrohighlight") then return end

local issecret = issecretvalue or function() return false end

-- ClassicAggroHighlight's art: the game's own atlas, or the file it comes from
local ATLAS = "RaidFrame-AgroFrame"
local FILE, COORDS = "Interface\\RaidFrame\\Raid-FrameHighlights", { 0.00781250, 0.55468750, 0.00781250, 0.27343750 }
-- its colors by threat status (the game's GetThreatStatusColor for 1 to 3, when it gives none)
local COLORS = { { 1, 1, 0.47 }, { 1, 0.6, 0 }, { 1, 0, 0 } }

local overlays = setmetatable({}, { __mode = "k" }) -- the game's frame -> Clara's texture on it

local function Yes(v) return v == true and not issecret(v) end

local function Color(status)
  if GetThreatStatusColor then
    local ok, r, g, b = pcall(GetThreatStatusColor, status)
    if ok and type(r) == "number" and type(g) == "number" and type(b) == "number"
      and not (issecret(r) or issecret(g) or issecret(b)) then
      return r, g, b
    end
  end
  return unpack(COLORS[status] or COLORS[3])
end

-- A raid-style frame of the group's (its name the game's: CompactPartyFrameMember1, CompactRaidFrame1,
-- CompactRaidGroup1Member1, their pets'), not an enemy's (the nameplates read the player's threat on them)
local function GroupFrame(frame)
  if type(frame) ~= "table" or (frame.IsForbidden and frame:IsForbidden()) then return false end
  local opt = frame.optionTable
  if type(opt) == "table" and opt.usePlayerForAggroHighlightThreat then return false end
  local name = frame.GetName and frame:GetName()
  return type(name) == "string" and not issecret(name) and name:find("^Compact") ~= nil
end

local function Overlay(frame)
  local tex = overlays[frame]
  if tex then return tex end
  tex = frame:CreateTexture(nil, "ARTWORK", nil, 7)
  local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(ATLAS)
  if info then
    tex:SetAtlas(ATLAS)
  else
    tex:SetTexture(FILE)
    tex:SetTexCoord(unpack(COORDS))
  end
  tex:SetAllPoints(frame)
  tex:Hide()
  overlays[frame] = tex
  return tex
end

-- A unit's threat status, nil while there is none to show; secret: false (the game's reading stands)
local function Status(unit)
  if not Yes(IsInGroup()) then return nil end -- (alone: none, Solo Raid Frame's frame included)
  if type(unit) ~= "string" or issecret(unit) then return false end
  if unit:find("target$") then return nil end -- (the main tanks' and assists' targets: none, as ClassicAggroHighlight)
  local exists = UnitExists(unit)
  if issecret(exists) then return false end
  if not exists then return nil end
  local status = UnitThreatSituation(unit)
  if issecret(status) then return false end
  if type(status) == "number" and status > 0 then return status end
  return nil
end

local function Update(frame)
  if not GroupFrame(frame) then return end
  local status = Status(frame.displayedUnit)
  local tex = overlays[frame]
  if status == false then -- (secret: the game's own highlight, as it set it)
    if tex then tex:Hide() end
    return
  end
  if frame.aggroHighlight and frame.aggroHighlight.Hide then frame.aggroHighlight:Hide() end
  if status then
    tex = tex or Overlay(frame)
    tex:SetVertexColor(Color(status))
    tex:Show()
  elseif tex then
    tex:Hide()
  end
end
ns.AggroHighlightUpdate = Update -- (for the tests)

-- Luna's party and raid frames (Glue.lua, when Luna runs): the same highlight on them, for the unit they show
-- (no highlight of the game's there to hide; a hidden threat: none)
function ns.AggroHighlightPaint(frame, unit)
  if type(frame) ~= "table" or not frame.CreateTexture then return end
  local status = Status(unit)
  local tex = overlays[frame]
  if status then
    tex = tex or Overlay(frame)
    tex:SetVertexColor(Color(status))
    tex:Show()
  elseif tex then
    tex:Hide()
  end
end
ns.AggroHighlightOverlay = function(frame) return overlays[frame] end

if type(CompactUnitFrame_UpdateAggroHighlight) == "function" then
  hooksecurefunc("CompactUnitFrame_UpdateAggroHighlight", Update)
end

-- The group gone (alone again) or changed: each frame seen read again at once (the game updates them as it goes)
local events = CreateFrame("Frame")
events:RegisterEvent("GROUP_ROSTER_UPDATE")
events:RegisterEvent("GROUP_LEFT")
events:SetScript("OnEvent", function()
  for frame in pairs(overlays) do Update(frame) end -- (Luna's frames: Glue.lua's own events)
end)

-- For the report (/cl souris): the frames that have Clara's highlight, those showing it
function ns:AggroHighlightReport()
  local seen, shown = 0, 0
  for _, tex in pairs(overlays) do
    seen = seen + 1
    if tex:IsShown() then shown = shown + 1 end
  end
  return ("ClassicAggroHighlight: %d frame(s), %d highlighted, %s"):format(seen, shown,
    Yes(IsInGroup()) and "in a group" or "alone (none shown)")
end
