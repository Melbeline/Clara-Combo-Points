-- The tooltip's level line: a player's sex after their race ("Level 27 High Order Skyborne Female Druid"), on the game's
-- line and on Leatrix Plus's (which adds it the same way); never twice; a creature or an unknown sex left alone.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

local units = {
  target = { player = true, race = "High Order Skyborne", sex = 3 },
  party1 = { player = true, race = "Night Elf", sex = 2 },
  party2 = { player = true, race = "Human", sex = 1 },
  mouseover = { player = false, race = nil, sex = 2 },
}
UnitIsPlayer = function(u) return units[u] and units[u].player or false end
UnitRace = function(u) local r = units[u] and units[u].race return r, r end
UnitSex = function(u) return units[u] and units[u].sex or 1 end
S.class = "ROGUE"; S.locale = "enUS"
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")

local function Tip(unit, ...)
  local tip = { name = "ClaraSexTip", texts = { ... } }
  function tip:GetName() return self.name end
  function tip:GetUnit() return "x", unit end
  function tip:NumLines() return #self.texts end
  for i, t in ipairs(tip.texts) do
    local line = { text = t }
    function line:GetText() return self.text end
    function line:SetText(x) self.text = x end
    _G["ClaraSexTipTextLeft" .. i] = line
  end
  ns.TooltipSexLine(tip)
  return _G.ClaraSexTipTextLeft2.text, _G.ClaraSexTipTextLeft3 and _G.ClaraSexTipTextLeft3.text
end
check(ns.UnitSexWord("target") == "Female" and ns.UnitSexWord("party1") == "Male" and ns.UnitSexWord("party2") == nil, "the words: Female, Male, none when unknown")
local l2 = Tip("target", "Hashe Hashirion", "Level 27 High Order Skyborne |cffff7c0aDruid|r", "Alliance")
check(l2 == "Level 27 High Order Skyborne Female |cffff7c0aDruid|r", "after the race, before the class: " .. tostring(l2))
local _, l3 = Tip("party1", "Elle Woods", "<Under Average>", "Level 58 Night Elf Druid")
check(l3 == "Level 58 Night Elf Male Druid", "a guild line first: on the level line under it: " .. tostring(l3))
l2 = Tip("target", "Hashe Hashirion", "Level 27 High Order Skyborne Female Druid")
check(l2 == "Level 27 High Order Skyborne Female Druid", "already there (Leatrix's): not twice")
l2 = Tip("party2", "Someone", "Level 10 Human Mage")
check(l2 == "Level 10 Human Mage", "sex unknown: left alone")
l2 = Tip("mouseover", "Bristleback Boar", "Level 5 Beast")
check(l2 == "Level 5 Beast", "a creature: left alone")
local f = io.open(ADDON_DIR .. "/Modules/LeatrixPlus/Leatrix_Plus.lua", "rb")
if f then
  local src = f:read("*a"); f:close()
  check(src:find("ClaraNS.UnitSexWord(unit)", 1, true) ~= nil, "Leatrix Plus's level line: the sex added after the race too")
end
out("")
out(fails .. " failure(s)")
