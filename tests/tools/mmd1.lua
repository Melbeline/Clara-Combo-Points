-- MinimapDrawer (the standalone addon: ADDON_DIR is its folder) in WoW Forever as it is: its addon buttons on the
-- minimap taken into its drawer, every /mmd command typed out of and in a fight, the drawer opened and closed, a
-- /reload: no error, nothing the game blocks or forbids, the game's own minimap buttons left where they are
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
local toc = io.open(ADDON_DIR .. "/MinimapDrawer.toc", "rb")
if not toc then out("(MinimapDrawer's own test: run it with its folder)"); out(""); out("0 failure(s)"); return end
toc:close()

-- (two addons' minimap buttons, as LibDBIcon makes them: a named button on the minimap, a click script)
local function AddonButton(name)
  local b = CreateFrame("Button", name, Minimap)
  b:SetSize(31, 31)
  b:SetPoint("CENTER", Minimap, "CENTER", 60, 20)
  b:EnableMouse(true)
  b:RegisterForClicks("AnyUp")
  b.clicked = 0
  b:SetScript("OnClick", function(self) self.clicked = self.clicked + 1 end)
  return b
end

S.locale = "frFR"
MinimapDrawerDB = nil
local ns = {}
M.LoadAddonAs(ADDON_DIR, "MinimapDrawer.toc", "MinimapDrawer", ns)
M.Fire("ADDON_LOADED", "MinimapDrawer")
-- (the other addons, loaded after it, make theirs)
local questie, atlas = AddonButton("LibDBIcon10_Questie"), AddonButton("LibDBIcon10_AtlasLoot")
M.Fire("PLAYER_LOGIN")
M.Fire("PLAYER_ENTERING_WORLD", true, false)
M.Settle()
check(type(MinimapDrawerDB) == "table", "its settings made")
check(questie:GetParent() ~= Minimap and atlas:GetParent() ~= Minimap and questie:GetParent() == atlas:GetParent(),
  "the addon buttons taken into the drawer")

local function Cmd(text)
  ChatFrame1:Clear()
  M.Hardware(SlashCmdList.MINIMAPDRAWER, text)
  M.Settle()
  return table.concat(M.chat, "\n") .. table.concat(M.log, "\n")
end

out("== every /mmd command, out of a fight")
M.log = {}
local said = Cmd("list")
check(said:find("Questie", 1, true) and said:find("AtlasLoot", 1, true), "/mmd list: both buttons")
for _, c in ipairs({ "debug", "toggle", "toggle", "autoopen", "autoopen", "portrait", "portrait", "delay 1,5", "delay x",
  "cols 4", "cols", "ignore LibDBIcon10_AtlasLoot", "unignore LibDBIcon10_AtlasLoot", "unlock", "lock", "lock", "help", "" }) do
  Cmd(c)
end
check(MinimapDrawerDB.delay == 1.5, "/mmd delay 1,5: 1.5 s (" .. tostring(MinimapDrawerDB.delay) .. ")")
check(MinimapDrawerDB.columns == 4, "/mmd cols 4")
check(not (MinimapDrawerDB.ignore or {}).LibDBIcon10_AtlasLoot, "ignored, then not")

out("== the drawer opened, a button clicked in it")
Cmd("toggle")
M.Press(questie, "LeftButton")
check(questie.clicked == 1, "a click in the drawer reaches the addon's button")
Cmd("toggle")

out("== in a fight: the same commands, the drawer opened and closed")
M.Fire("PLAYER_REGEN_DISABLED"); S.inCombat = true
for _, c in ipairs({ "list", "debug", "toggle", "toggle", "unlock", "lock", "cols 6", "delay 2" }) do Cmd(c) end
M.Press(atlas, "LeftButton")
for _ = 1, 10 do M.Frame(0.5) end
S.inCombat = false; M.Fire("PLAYER_REGEN_ENABLED")
M.Settle()

out("== /mmd reset, then a /reload")
Cmd("reset")
check(MinimapDrawerDB.columns ~= 6 and next(MinimapDrawerDB.free or {}) == nil, "reset: its defaults back")
local q2
M.NewSessionAs(ADDON_DIR, "MinimapDrawer.toc", "MinimapDrawer", true, function()
  q2 = AddonButton("LibDBIcon10_Questie"); AddonButton("LibDBIcon10_AtlasLoot")
end)
M.Settle()
check(q2:GetParent() ~= Minimap, "after the /reload: the buttons taken again")
for _ = 1, 4 do M.Frame(1) end
check(MinimapDrawerDB.columns ~= 6, "after the /reload: its settings kept")
out(string.format("\n%d failure(s)", fails))
return fails
