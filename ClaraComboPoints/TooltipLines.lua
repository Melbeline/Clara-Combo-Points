local ADDON, ns = ...

-- Two things in the game's tooltips:
--  * a whole percentage written with its zero: "by 1.0%" shown "by 1%" (a part kept: "1.5%" as it is);
--  * an item's enchant ("Enchanted: ...") put under its white stats, before its green "Equip:", "Use:" and
--    "Chance on hit:" lines: the game's tooltip data gives it after them.
-- Both only in the tooltips the game builds from its data (TooltipDataProcessor): never what an addon adds after.

local function Secret(v) return issecretvalue and v ~= nil and issecretvalue(v) or false end

---------------------------------------------------------------------------
-- 1.0% -> 1%
---------------------------------------------------------------------------
local function Whole(text)
  if type(text) ~= "string" or Secret(text) or not text:find("%d%.0+%%") then return nil end
  return (text:gsub("(%d)%.0+%%", "%1%%"))
end
ns.WholePercent = Whole -- (for the tests)

local function WholeLines(tip)
  local name = tip and tip.GetName and tip:GetName()
  if not name or not tip.NumLines then return end
  for i = 1, tip:NumLines() do
    for _, side in ipairs({ "TextLeft", "TextRight" }) do
      local fs = _G[name .. side .. i]
      local text = fs and fs.GetText and fs:GetText()
      local whole = Whole(text)
      if whole then fs:SetText(whole) end
    end
  end
end

---------------------------------------------------------------------------
-- The enchant before the item's spells
---------------------------------------------------------------------------
local LT = Enum and Enum.TooltipDataLineType or {}
local ENCHANT = LT.ItemEnchantmentPermanent or 15
local SPELLS = {
  [LT.ItemSpellTriggerOnUse or 44] = true,
  [LT.ItemSpellTriggerOnEquip or 45] = true,
  [LT.ItemSpellTriggerOnProc or 46] = true,
}
local moved = setmetatable({}, { __mode = "k" }) -- the enchant lines written earlier: left out where the game puts them

-- The item's first spell line: its enchant, given after it, written first
local function BeforeSpell(tip, lineData)
  local info = tip and tip.processingInfo
  local data = info and info.tooltipData
  local lines = type(data) == "table" and data.lines
  if type(lines) ~= "table" or type(lineData) ~= "table" then return end
  if Enum and Enum.TooltipDataType and data.type ~= Enum.TooltipDataType.Item then return end
  local at
  for i, l in ipairs(lines) do
    if l == lineData then at = i; break end
    if SPELLS[l.type] then return end -- (not the first spell line: the enchant written already, if any)
  end
  if not at then return end
  for i = at + 1, #lines do
    local l = lines[i]
    if type(l) == "table" and l.type == ENCHANT then
      local text = l.leftText
      if type(text) ~= "string" or Secret(text) or l.rightText ~= nil then return end
      local color = l.leftColor or GREEN_FONT_COLOR
      local r, g, b = 0.12, 1, 0.12
      if color and color.GetRGB then r, g, b = color:GetRGB() end
      moved[l] = true
      tip:AddLine(text, r, g, b, l.wrapText or false)
      return
    end
  end
end

local function Enchant(_, lineData)
  if type(lineData) == "table" and moved[lineData] then
    moved[lineData] = nil
    return true -- (written already, above the item's spells)
  end
end

---------------------------------------------------------------------------
-- Hooked once
---------------------------------------------------------------------------
local P = TooltipDataProcessor
if P and P.AddTooltipPostCall then
  P.AddTooltipPostCall(P.AllTypes, function(tip) pcall(WholeLines, tip) end)
end
if P and P.AddLinePreCall then
  for kind in pairs(SPELLS) do
    P.AddLinePreCall(kind, function(tip, lineData) pcall(BeforeSpell, tip, lineData) end)
  end
  P.AddLinePreCall(ENCHANT, function(tip, lineData)
    local ok, consumed = pcall(Enchant, tip, lineData)
    return ok and consumed or nil
  end)
end
