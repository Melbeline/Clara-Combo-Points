-- Profession cooldowns (ProfCooldowns.lua): which ones the Professions button's tooltip shows, chosen on Clara's page:
-- under its box (while ticked), one box each (Mooncloth, the Salt Shaker, then each transmute by its name: Classic's the
-- game knows, WoW Forever's own once found, any a character of the player's has), all ticked at first. One unticked:
-- no line (this character's and, Shift held, every character's), not counted in "Transmutes (2)", a character left with
-- none shown not listed, the section gone when nothing is left; its time still read and kept (the sync carries it);
-- ticked again: back. Kept in Clara's settings (sv.profCooldownsHidden).
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "71427", "Dec 14 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false,
  leatrix = false, nodesight = false, wst = false, dynamiccam = false, dialogkey = false, xtolevel = false, minimapdrawer = false,
  classicui = false, tullarange = false, tooltipanchor = false, fishing = false } }
local now = 1800000000
time = function() return now end
M.now = 1000
GetRealmName = function() return "" end
GetNormalizedRealmName = function() return "" end
RAID_CLASS_COLORS = RAID_CLASS_COLORS or {}
RAID_CLASS_COLORS.ROGUE = { r = 1, g = 0.96, b = 0.41 }
RAID_CLASS_COLORS.PRIEST = { r = 1, g = 1, b = 1 }
RAID_CLASS_COLORS.MAGE = { r = 0.25, g = 0.78, b = 0.92 }
-- this WoW account (ICKSTU): Lia Moon (Mooncloth); WANJ's Frank Stone (Arcanite), brought by the sync
ClaraMoneyDB = { me = "acc1", accounts = { acc1 = { n = "ICKSTU", at = 1 }, acc2 = { n = "WANJ", at = 1 } },
  chars = {
    ["Lia Moon-"] = { n = "Lia", s = "Moon", r = "", c = "PRIEST", l = 60, m = 5, a = "acc1", at = 100,
      t = { s18560 = { e = now + 3 * 86400 + 3600 } } },
    ["Frank Stone-"] = { n = "Frank", s = "Stone", r = "", c = "MAGE", l = 60, m = 5, a = "acc2", at = 100,
      t = { s17187 = { e = 0, g = 1 }, s7 = "a bad entry" } },
  } }

local names = { [18560] = "Mooncloth", [17187] = "Transmute: Arcanite", [11479] = "Transmute: Iron to Gold",
  [99999] = "Transmute: Legionite" }
local spellCd = {}
C_Spell.GetSpellName = function(id) return names[id] end
C_Spell.GetSpellCooldown = function(id) local c = spellCd[id] or { 0, 0 } return { startTime = c[1], duration = c[2] } end
S.knownSpells = { [17187] = true }
C_Item.GetItemCount = function(id) if id == 15846 then return 1 end return 0 end
C_Item.GetItemNameByID = function(id) if id == 15846 then return "Salt Shaker" end end
C_Container = C_Container or {}
C_Container.GetItemCooldown = function() return 0, 0, 1 end
local recipes, recipeCd = {}, {}
C_TradeSkillUI = C_TradeSkillUI or {}
C_TradeSkillUI.GetAllRecipeIDs = nil -- (WoW Forever has none: its window reads GetFilteredRecipeIDs)
C_TradeSkillUI.GetFilteredRecipeIDs = function() return recipes end
C_TradeSkillUI.GetRecipeInfo = function(id) return { name = names[id], learned = true } end
C_TradeSkillUI.GetRecipeCooldown = function(id) return recipeCd[id] end
ProfessionMicroButton = { HookScript = function() end, EvaluateTooltipVisibility = function() end }
local function Tip()
  local t = { lines = {} }
  function t:SetOwner(o) self.owner = o; self.lines = {} end
  function t:IsOwned(o) return self.owner == o end
  function t:IsShown() return true end
  function t:ClearLines() self.lines = {} end
  function t:AddLine(l) self.lines[#self.lines + 1] = { l = l } end
  function t:AddDoubleLine(l, r) self.lines[#self.lines + 1] = { l = l, r = r } end
  function t:Show() end
  return t
end
local function Find(t, text) for i, l in ipairs(t.lines) do if l.l and tostring(l.l):find(text, 1, true) then return l, i end end end

local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
local oldName = UnitName
function UnitName(u) if u == "player" then return "Elle" end return oldName(u) end
function UnitNameUnmodified(u) if u == "player" then return "Elle", "Woods" end return UnitName(u) end
function UnitClass() return "Rogue", "ROGUE" end
M.LoadAddon(ADDON_DIR, ns)
local P = ns.ProfCD
if not (P and ns.Money and P.Choices) then out("(no profession cooldowns or gold tracker in this version)"); out(""); out("0 failure(s)"); return end
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD", true, false)
spellCd[17187] = { M.now - 100, 86400 }
local function Timers() for _ = 1, 60 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end end
Timers()
recipes = { 17187, 99999 }
recipeCd[17187] = 86300; recipeCd[99999] = 86300
M.Fire("TRADE_SKILL_LIST_UPDATE"); Timers()
local G = ns.Money
local me = G.db.chars["Elle Woods-"]
check(me and me.t and me.t.s17187 and me.t.s99999 and me.t.i15846, "this character's: Arcanite, Legionite, the Salt Shaker")

out("== the choices: Mooncloth, the Salt Shaker, then each transmute by its name; all ticked at first")
local labels, keys = {}, {}
for _, c in ipairs(P.Choices()) do labels[#labels + 1] = c.label .. (c.shown and "" or " (off)"); keys[c.label] = c.key end
local want = "Mooncloth, Salt Shaker, Transmute: Arcanite, Transmute: Iron to Gold, Transmute: Legionite"
check(table.concat(labels, ", ") == want, table.concat(labels, ", "))
check(ns.sv.profCooldownsHidden == nil, "nothing kept while all are ticked")

out("== Arcanite unticked: no line, not counted with the transmutes; its time still kept")
local tip = Tip()
P.AddTo(tip)
check(Find(tip, ns.L.PCD_TRANSMUTES) ~= nil, "before: Arcanite and Legionite on one line, 'Transmutes'")
P.SetShown(keys["Transmute: Arcanite"], false)
check(ns.sv.profCooldownsHidden and ns.sv.profCooldownsHidden.s17187 == true, "kept in Clara's settings")
tip = Tip(); P.AddTo(tip)
check(Find(tip, "Arcanite") == nil and Find(tip, ns.L.PCD_TRANSMUTES) == nil, "no Arcanite, no 'Transmutes' line")
check(Find(tip, "Transmute: Legionite") ~= nil, "Legionite alone: by its own name")
check(Find(tip, "Salt Shaker") ~= nil, "the Salt Shaker still there")
check(me.t.s17187 and me.t.s17187.e > now, "Arcanite's time still read and kept (for the sync)")
P.Scan()
check(me.t.s17187 and me.t.s17187.e > now, "and after a scan")

out("== Shift held: a character left with none shown not listed")
M.shift = true
tip = Tip(); P.AddTo(tip)
check(Find(tip, "Frank") == nil, "Frank Stone (Arcanite only): not listed")
check(Find(tip, "Lia Moon") ~= nil and Find(tip, "Mooncloth") ~= nil, "Lia Moon and her Mooncloth: listed")
M.shift = false

out("== this character's all unticked: 'none on this character', the hint; everything unticked: no section")
ns:SetProfCooldownsAll(false) -- (the hint: Shift asked for the others)
P.SetShown(keys["Salt Shaker"], false); P.SetShown(keys["Transmute: Legionite"], false)
tip = Tip(); P.AddTo(tip)
check(Find(tip, ns.L.PCD_NONE) ~= nil and Find(tip, ns.L.PCD_SHIFT_HINT) ~= nil, "'none on this character' and the hint (Lia's)")
P.SetShown(keys["Mooncloth"], false)
tip = Tip(); P.AddTo(tip)
check(#tip.lines == 0, "nothing shown: no section (" .. #tip.lines .. " lines)")
local labels2 = {}
for _, c in ipairs(P.Choices()) do labels2[#labels2 + 1] = c.label .. (c.shown and "" or " (off)") end
check(table.concat(labels2, ", ") == "Mooncloth (off), Salt Shaker (off), Transmute: Arcanite (off), Transmute: Iron to Gold, Transmute: Legionite (off)",
  "the boxes as they are: " .. table.concat(labels2, ", "))
check(ns:ProfCooldownsReport():find("unticked i15846, s17187, s18560, s99999", 1, true) ~= nil, ns:ProfCooldownsReport())

out("== ticked again: back")
for _, c in ipairs(P.Choices()) do P.SetShown(c.key, true) end
check(ns.sv.profCooldownsHidden == nil, "nothing kept")
tip = Tip(); P.AddTo(tip)
check(Find(tip, ns.L.PCD_TRANSMUTES) ~= nil and Find(tip, "Salt Shaker") ~= nil, "Arcanite and Legionite, the Salt Shaker")

out("== Clara's page: the boxes under the option, shown while it is ticked")
SettingsPanel:SetSize(640, 560)
-- (its own page: Economy and professions > Profession cooldowns; its widgets kept on Clara's page's table)
M.ShowSettingsPage(ns.themePages["economy.profcd"].category)
local page = ns.settingsCategory.frame
local boxes = page.profCooldownChecks
local shownBoxes = {}
for _, b in ipairs(boxes or {}) do if b:IsShown() then shownBoxes[#shownBoxes + 1] = (b.Text or b.text):GetText() end end
check(page.profCooldownList and page.profCooldownList:IsShown() and #shownBoxes == 5, "the list shown, 5 boxes: " .. table.concat(shownBoxes, ", "))
local all = true
for _, b in ipairs(boxes) do if b:IsShown() and not b:GetChecked() then all = false end end
check(all, "all ticked")
M.ResetLayout()
local main = page.profCooldowns
local _, mb = M.AbsRect(main)
local ll, lb, lw, lh = M.AbsRect(page.profCooldownList)
local ml = M.AbsRect(main)
check(lb + lh <= mb + 1 and ll > ml, "under the option's box, set in")
-- two columns
local c1 = M.AbsRect(boxes[1]); local c4 = M.AbsRect(boxes[4])
check(c4 > c1 + 100, "two columns")
out("== a box clicked: the tooltip follows")
local arc
for _, b in ipairs(boxes) do if (b.Text or b.text):GetText() == "Transmute: Arcanite" then arc = b end end
arc:SetChecked(false); arc:GetScript("OnClick")(arc)
check(P.Hidden("s17187") == true, "Arcanite unticked from the page")
tip = Tip(); P.AddTo(tip)
check(Find(tip, "Arcanite") == nil and Find(tip, ns.L.PCD_TRANSMUTES) == nil, "not in the tooltip")
arc:SetChecked(true); arc:GetScript("OnClick")(arc)
check(not P.Hidden("s17187"), "ticked again")
out("== the option unticked: the list hidden at once, the boxes under it move up")
main:SetChecked(false); main:GetScript("OnClick")(main)
check(not ns:ProfCooldowns() and not page.profCooldownList:IsShown(), "the list hidden")
check(page.profCooldownsAll and not page.profCooldownsAll:IsShown(), "its box for every character's hidden with it")
main:SetChecked(true); main:GetScript("OnClick")(main)
check(ns:ProfCooldowns() and page.profCooldownList:IsShown(), "ticked: shown again")
out("== every character's at once: its box under the first")
local allBox = page.profCooldownsAll
check(allBox and allBox:IsShown() and (allBox.Text or allBox.text):GetText() == ns.L.SP_PROF_CD_ALL, "shown, its text")
local _, ab = M.AbsRect(allBox)
check(ab < mb, "under the first box")
check(allBox:GetChecked() == false, "unticked here (this test unticked it)")
allBox:SetChecked(true); allBox:GetScript("OnClick")(allBox)
check(ns:ProfCooldownsAll() and ns.sv.profCdAll == nil, "ticked: back to the default")
tip = Tip(); P.AddTo(tip)
check(Find(tip, ns.L.PCD_SHIFT_HINT) == nil, "the tooltip: no Shift hint any more")

out("")
out(fails .. " failure(s)")
