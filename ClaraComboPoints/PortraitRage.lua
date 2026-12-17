local _, ns = ...
---------------------------------------------------------------------------
-- The rage bar of the player's portrait: the rage about to be spent (a queued next-swing attack such as Heroic Strike,
-- Maul or Cleave, a spell being cast, what Frenzied Regeneration has left to take) marked over the end of its fill, as on
-- Clara's own bar (Core.lua, ns:PendingRage, in the colour chosen there). On the game's bar (PlayerFrame), or on
-- ClassicUI's that stands over it where it runs (its ns.ClassicUIPowerBar). The mark hangs off the bar's fill and
-- is cut to the bar (and to the game's bar's own shape, its ManaBarMask): the rage itself (secret in a fight) is never
-- read. Only while the bar shows rage (warriors, druids in Bear Form). Ticked by default (Esc > Options > AddOns >
-- Clara); unticked, nothing is drawn.
---------------------------------------------------------------------------
local POWER_RAGE = (Enum and Enum.PowerType and Enum.PowerType.Rage) or 1
local REFRESH = 0.1 -- safety refresh (events do the real work), only while the bar shows rage
local issecretvalue = issecretvalue or function() return false end

function ns:PortraitRage() return not self.sv or self.sv.portraitRage ~= false end
function ns:SetPortraitRage(on)
  if on then self.sv.portraitRage = nil else self.sv.portraitRage = false end
  if ns.PortraitRageRefresh then ns.PortraitRageRefresh() end
end

local marks = {}      -- bar -> { fill = texture, seg = mask texture, anchor = the fill it hangs off }
local shownOn, shownCost, lastCost, lastBar -- the bar marked now and with how much; the last mark made (for the report)
local isRage          -- the player's bar on rage (kept while the power type reads secret)

local function Plain(v) if type(v) == "number" and not issecretvalue(v) then return v end end

-- The bar the player sees: ClassicUI's over the game's where it runs, else the game's own.
local function CurrentBar()
  local classic = ns.ClassicUIPowerBar and ns.ClassicUIPowerBar(PlayerFrame)
  if classic and classic:IsShown() then return classic, "ClassicUI's" end
  local game = PlayerFrame_GetManaBar and PlayerFrame_GetManaBar()
  if game then return game, "the game's" end
end

local function Mark(bar)
  local m = marks[bar]
  if m then return m end
  if not (bar.GetStatusBarTexture and bar.CreateTexture and bar.CreateMaskTexture) then return end
  local tex = bar:GetStatusBarTexture()
  if not tex then return end
  local layer, sub = tex:GetDrawLayer()
  m = {}
  -- over the bar's fill, under its texts and spark (OVERLAY)
  m.fill = bar:CreateTexture(nil, layer or "ARTWORK", nil, math.min((sub or 0) + 1, 7))
  m.fill:SetAllPoints(bar)
  m.seg = bar:CreateMaskTexture()
  m.seg:SetTexture("Interface\\Buttons\\WHITE8X8", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
  m.seg:SetWidth(1)
  m.fill:AddMaskTexture(m.seg)
  if bar.ManaBarMask then pcall(m.fill.AddMaskTexture, m.fill, bar.ManaBarMask) end -- the game's bar's own shape
  m.fill:Hide()
  marks[bar] = m
  return m
end

-- the mark hung off the end of the bar's fill (again whenever the bar's fill texture changes)
local function Anchor(bar, m)
  local tex = bar:GetStatusBarTexture()
  if not tex or m.anchor == tex then return tex ~= nil end
  m.seg:ClearAllPoints()
  m.seg:SetPoint("TOPRIGHT", tex, "TOPRIGHT")
  m.seg:SetPoint("BOTTOMRIGHT", tex, "BOTTOMRIGHT")
  m.anchor = tex
  return true
end

local function Color(m)
  local c = ns.db and ns.db.colors and ns.db.colors.cost
  if type(c) == "table" then m.fill:SetColorTexture(c.r or 1, c.g or 1, c.b or 1, c.a or .45)
  else m.fill:SetColorTexture(1, 1, 1, .45) end
end

local function HideMarks(except)
  for bar, m in pairs(marks) do
    if bar ~= except and m.fill:IsShown() then m.fill:Hide() end
  end
end

local function ReadRage()
  local pt = UnitPowerType and UnitPowerType("player")
  if not issecretvalue(pt) and pt ~= nil then isRage = (pt == POWER_RAGE) end
  return isRage
end

local ticking -- Frenzied Regeneration counting down: refreshed each tick
local function Update()
  local bar = ns:PortraitRage() and ReadRage() and CurrentBar()
  local cost = 0
  if bar and ns.PendingRage then cost, ticking = ns:PendingRage() end
  if not bar or cost <= 0 then
    HideMarks()
    shownOn, shownCost = nil, nil
    return
  end
  local m = Mark(bar)
  if not m or not Anchor(bar, m) then return end
  HideMarks(bar)
  local max = Plain(UnitPowerMax("player", POWER_RAGE))
  if not max or max <= 0 then max = 100 end
  local width = bar:GetWidth()
  if not width or width <= 0 then return end
  Color(m)
  m.seg:SetWidth(math.max(1, math.min(width, cost / max * width)))
  if not m.fill:IsShown() then m.fill:Show() end
  shownOn, shownCost = bar, cost
  lastCost, lastBar = cost, bar
end
ns.PortraitRageRefresh = Update

local f = CreateFrame("Frame")
local dirty, since = true, 0
f:SetScript("OnEvent", function() dirty = true end)
f:SetScript("OnUpdate", function(_, elapsed)
  since = since + elapsed
  -- a mark shown, Frenzied Regeneration counting, or the bar on rage: the safety refresh; else only on events
  if dirty or ((shownOn or ticking or isRage) and since >= REFRESH) then
    dirty, since = false, 0
    Update()
  end
end)
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:RegisterEvent("CURRENT_SPELL_CAST_CHANGED")
for _, e in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED",
  "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_AURA", "UNIT_DISPLAYPOWER", "UNIT_MAXPOWER" }) do
  if f.RegisterUnitEvent then f:RegisterUnitEvent(e, "player") else f:RegisterEvent(e) end
end

-- /cl souris
function ns:PortraitRageReport()
  local _, where = CurrentBar()
  return ("portrait rage: box %s, the bar %s, on rage %s, marked now %s, the last mark %s"):format(
    tostring(self:PortraitRage()), tostring(where or "none"), tostring(isRage),
    shownCost and (shownCost .. " rage") or "none",
    lastCost and (lastCost .. " rage on " .. (lastBar == (PlayerFrame_GetManaBar and PlayerFrame_GetManaBar()) and "the game's bar" or "ClassicUI's bar")) or "none yet")
end
