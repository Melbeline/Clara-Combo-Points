-- The game's tooltips (TooltipLines.lua): a whole percentage without its zero ("by 1.0%" shown "by 1%", "1.5%" kept);
-- an item's enchant ("Enchanted: ...") under its white stats, before its green "Equip:" lines (the game's data gives
-- it after them); an item whose enchant comes first, or a tooltip of another kind, as the game writes it
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "71427", "Dec 14 2026", 16001 end
S.class = "PRIEST"; S.locale = "enUS"
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")

local T = Enum.TooltipDataLineType
local WHITE, GREEN = CreateColor(1, 1, 1), CreateColor(0.12, 1, 0.12)
local function Line(kind, text, color, wrap) return { type = kind, leftText = text, leftColor = color or WHITE, wrapText = wrap } end
local function Boots()
  return { type = Enum.TooltipDataType.Item, lines = {
    Line(T.ItemName, "Faith Healer's Boots", CreateColor(0, 0.44, 0.87)),
    Line(T.ItemBinding, "Soulbound"),
    { type = T.EquipSlot, leftText = "Feet", rightText = "Cloth", leftColor = WHITE, rightColor = WHITE },
    Line(T.None, "61 Armor"),
    Line(T.None, "+10 Stamina"),
    Line(T.None, "+12 Intellect"),
    Line(T.None, "+12 Spirit"),
    Line(T.ItemSpellTriggerOnEquip, "Equip: Increases healing done by up to 24 and damage done by up to 8 for all magical spells and effects.", GREEN, true),
    Line(T.ItemSpellTriggerOnEquip, "Equip: Improves your chance to hit by 1.0%.", GREEN, true),
    Line(T.ItemEnchantmentPermanent, "Enchanted: Speed Increase", GREEN),
    Line(T.None, "Durability 40 / 40"),
    Line(T.None, "Requires Level 58"),
  } }
end
local function Texts(tip)
  local t = {}
  for i = 1, tip:NumLines() do t[i] = _G[tip:GetName() .. "TextLeft" .. i]:GetText() end
  return t
end

out("== an item: its enchant under its white stats, before its green Equip: lines")
local tip = GameTooltip
M.ShowTooltipData(tip, Boots())
local t = Texts(tip)
check(tip:NumLines() == 12, "all its lines, none twice (" .. tip:NumLines() .. ")")
check(t[7] == "+12 Spirit" and t[8] == "Enchanted: Speed Increase", "the enchant right under the last white stat (" .. tostring(t[8]) .. ")")
check(t[9]:find("^Equip: Increases healing") and t[10]:find("^Equip: Improves your chance"), "then the Equip: lines, in their order")
check(t[11] == "Durability 40 / 40" and t[12] == "Requires Level 58", "then the rest, as the game gives it")
local r, g, b = _G.GameTooltipTextLeft8:GetTextColor()
check(r == 0.12 and g == 1 and b == 0.12, "the enchant in its own green")
local fr, fg = _G.GameTooltipTextLeft3:GetText(), _G.GameTooltipTextRight3:GetText()
check(fr == "Feet" and fg == "Cloth", "a line with its right side kept")

out("== a whole percentage without its zero; a part kept")
check(t[10] == "Equip: Improves your chance to hit by 1%.", "\"by 1.0%\" shown \"by 1%\" (" .. tostring(t[10]) .. ")")
check(ns.WholePercent("2.0%") == "2%" and ns.WholePercent("by 10.0% and 3.00%") == "by 10% and 3%", "2.0% -> 2%, 10.0% -> 10%, 3.00% -> 3%")
check(ns.WholePercent("1.5%") == nil and ns.WholePercent("by 2.50%") == nil and ns.WholePercent("1.05%") == nil, "1.5%, 2.50%, 1.05% kept")
check(ns.WholePercent("version 1.0 of 3") == nil, "no percent sign: kept")

out("== shown again (the game builds it anew): the same")
M.ShowTooltipData(tip, Boots())
t = Texts(tip)
check(tip:NumLines() == 12 and t[8] == "Enchanted: Speed Increase" and t[9]:find("^Equip:"), "the same order again")
local data = Boots()
M.ShowTooltipData(tip, data)
M.ShowTooltipData(tip, data) -- (the same data's lines twice: the game's RebuildFromTooltipInfo)
t = Texts(tip)
check(tip:NumLines() == 12 and t[8] == "Enchanted: Speed Increase", "its very lines built twice: the same")

out("== the enchant already before the item's spells, or no spell: as the game writes it")
local first = Boots()
table.remove(first.lines, 10)
table.insert(first.lines, 8, Line(T.ItemEnchantmentPermanent, "Enchanted: +8 Spirit", GREEN))
M.ShowTooltipData(tip, first)
t = Texts(tip)
check(tip:NumLines() == 12 and t[8] == "Enchanted: +8 Spirit" and t[9]:find("^Equip:"), "already first: kept there, once")
local plain = Boots()
table.remove(plain.lines, 9); table.remove(plain.lines, 8)
M.ShowTooltipData(tip, plain)
t = Texts(tip)
check(tip:NumLines() == 10 and t[8] == "Enchanted: Speed Increase" and t[9] == "Durability 40 / 40", "no spell line: the enchant where the game puts it")

out("== another kind of tooltip: its lines kept (only whole percentages shortened)")
local spell = { type = Enum.TooltipDataType.Spell, lines = {
  Line(T.None, "Inner Fire"),
  Line(T.ItemEnchantmentPermanent, "Enchanted: not an item's"),
  Line(T.ItemSpellTriggerOnEquip, "Increases armor by 4.0%.", GREEN),
} }
M.ShowTooltipData(tip, spell)
t = Texts(tip)
check(t[2] == "Enchanted: not an item's" and t[3] == "Increases armor by 4%.", "a spell's: its order kept, 4.0% -> 4% (" .. tostring(t[3]) .. ")")
tip:Hide()

for _, e in ipairs(M.luaErrors or {}) do out("  error: " .. tostring(e):sub(1, 200)) end
check(#(M.luaErrors or {}) == 0, "no error")
check(#(M.blockedAll or {}) == 0, "nothing refused")
out("")
out(fails .. " failure(s)")
