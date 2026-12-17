-- The options by subject (QoL.lua: the themes' pages; ThemeSettings.lua; Modules/LeatrixPlus/SettingsPages.lua): Clara's
-- settings and Leatrix Plus's of the same subject on one page, with the game's controls (Combat > Frames and targeting,
-- Chat > Chat window, Chat > Social and Who list, Interface > General / Minimap and tooltip / Windows and text, Quests and
-- progress > Quests and automation, Economy and professions > Items, bank and vendors / Profession cooldowns, System);
-- Leatrix Plus's own page and window gone (/ltp, its minimap button, a panel's back: Clara's page with its options);
-- each box a short name, its whole text in its tooltip; a box of another class hidden (and not found by the search);
-- DynamicCam's options: its page among Clara's, not its window.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.showKids = true
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
M.Settle()
local L = ns.L
local lea = ns:QolRuns("leatrix") -- (Light: no Leatrix Plus, no DynamicCam: their parts skipped, their pages absent)

local function Rows(name) return M.PageRows(name) or {} end
local function Index(rows, pred) for i, r in ipairs(rows) do if pred(r) then return i, r end end end
local function Var(v) return function(r) return r.setting and r.setting.variable == v end end
local function Header(text) return function(r) return r.kind == "header" and r.name == text end end
local function HeaderOf(rows, i) for j = i - 1, 1, -1 do if rows[j].kind == "header" then return rows[j].name end end end

out("== the themes, then System")
local names = {}
for _, c in ipairs(M.settingsCategories) do if c.parent == ns.settingsCategory then names[#names + 1] = c.name end end
check(table.concat(names, ",") == "Clara Combo Points,Combat,Chat,Interface,Quests and progress,Economy and professions",
  "under Clara: " .. table.concat(names, ","))
for _, n in ipairs({ L.TP_COMBAT_FRAMES, L.TP_CHAT_WINDOW, L.TP_CHAT_SOCIAL, L.TP_INTERFACE_GENERAL, L.TP_QUESTS_AUTO,
  L.TP_ECONOMY_ITEMS, L.QOL_THEME_SYSTEM }) do
  check(#Rows(n) > 0, n .. ": " .. #Rows(n) .. " rows")
end
for _, n in ipairs({ L.TP_INTERFACE_MINIMAP, L.TP_INTERFACE_TEXT }) do
  if lea then check(#Rows(n) > 0, n .. ": " .. #Rows(n) .. " rows")
  else check(M.PageRows(n) == nil, n .. ": no page without Leatrix Plus") end
end
local leaPage
for _, c in ipairs(M.subcategoryList or {}) do if c.name == "Leatrix Plus" then leaPage = c end end
for _, c in ipairs(M.settingsCategories) do if c.name == "Leatrix Plus" then leaPage = c end end
check(leaPage == nil, "no Leatrix Plus page of its own")
local leaChat = false
for _, c in ipairs(M.subcategoryList or {}) do if c.name == "Chat" and c.parent and c.parent.name == "Leatrix Plus" then leaChat = true end end
check(not leaChat, "nor its pages under it")

if lea then
out("== the chat's: Clara's, then Leatrix Plus's, under their headings")
local chat = Rows(L.TP_CHAT_WINDOW)
local iQuiet = Index(chat, Var("Clara_SP_QUIET_LOGIN"))
local iFrame = Index(chat, Header("Chat Frame"))
local iSticky = Index(chat, Var("ClaraLeaPlus_NoStickyChat"))
check(iQuiet and iFrame and iSticky and iQuiet < iFrame and iFrame < iSticky, "the quiet login, then Chat Frame, then sticky chat")
check(chat[1].kind == "header" and chat[1].name == L.TPH_CHAT, "the page's first row: its heading (" .. tostring(chat[1].name) .. ")")
local social = Rows(L.TP_CHAT_SOCIAL)
check(Index(social, Var("Clara_SP_WHO_NAMES")) and Index(social, Var("ClaraLeaPlus_NoDuelRequests")), "the Who list and Leatrix's blocks together")

out("== the quests and the vendors")
local quests = Rows(L.TP_QUESTS_AUTO)
local iAuto, auto = Index(quests, Var("ClaraLeaPlus_AutomateQuests"))
check(auto and HeaderOf(quests, iAuto) == "Automation", "Automate quests under Automation")
check(Index(quests, Var("ClaraLeaPlus_AutoQuestDaily")) ~= nil, "with its panel's settings (daily quests)")
check(not (quests[iAuto + 7] and quests[iAuto + 7].kind == "button"), "its panel shown whole: no button to it")
check(M.ClaraBox("QUEST_PLATES") and M.ClaraBox("QUEST_PLATES"):IsShown(), "Clara's quest progress on nameplates: one box, Clara's")
check(Index(quests, Var("ClaraLeaPlus_ClaraQuestPlates")) == nil, "not Leatrix's copy of it")
local items = Rows(L.TP_ECONOMY_ITEMS)
local iJunk = Index(items, Var("ClaraLeaPlus_AutoSellJunk"))
check(iJunk and HeaderOf(items, iJunk) == "Vendors" and Index(items, Var("Clara_SP_DISENCHANT")) < iJunk, "the vendors after Clara's items")
local more
for i = iJunk + 1, #items do if items[i].kind == "button" then more = items[i]; break end if items[i].kind == "header" then break end end
check(more and more.buttonText == L.LEAPLUS_MORE, "sell junk: a button to its panel (its list)")

out("== Interface: the minimap and the tooltip; one Visibility heading")
local mini = Rows(L.TP_INTERFACE_MINIMAP)
check(Index(mini, Var("ClaraLeaPlus_MinimapModder")) and Index(mini, Var("ClaraLeaPlus_TipModEnable")), "minimap and tooltip")
check(Index(mini, Header(L.TPH_MINIMAP)) and Index(mini, Header(L.TPH_TOOLTIP)), "under Minimap and Tooltip")
local text = Rows(L.TP_INTERFACE_TEXT)
local vis = 0
for _, r in ipairs(text) do if r.kind == "header" and r.name == "Visibility" then vis = vis + 1 end end
check(vis == 1 and Index(text, Var("ClaraLeaPlus_HideErrorMessages")) and Index(text, Var("ClaraLeaPlus_NoAlerts")),
  "its Text and Frames pages' Visibility: one section (" .. vis .. ")")
local general = Rows(L.TP_INTERFACE_GENERAL)
check(Index(general, Var("Clara_SP_NO_SPELL_PUSH")) < Index(general, Var("ClaraLeaPlus_ShowVolume")), "Clara's first, then Leatrix's extras")

out("== System: the screenshots together")
local system = Rows(L.QOL_THEME_SYSTEM)
local iBoss = Index(system, Var("Clara_SP_BOSS_SHOTS"))
local iLevel = Index(system, Var("ClaraLeaPlus_LevelUpScreenshot"))
check(iBoss and iLevel == iBoss + 1, "Leatrix's level up screenshot right after Clara's boss screenshots")
check(Index(system, Header("Graphics and Sound")) and Index(system, Var("ClaraLeaPlus_MaxCameraZoom")), "its graphics and sound")
else
out("== without Leatrix Plus: Clara's boxes alone")
local chat = Rows(L.TP_CHAT_WINDOW)
check(chat[1].kind == "header" and chat[1].name == L.TPH_CHAT and Index(chat, Var("Clara_SP_QUIET_LOGIN")), "the chat window: its heading, the quiet login")
check(Index(Rows(L.TP_CHAT_SOCIAL), Var("Clara_SP_WHO_NAMES")) ~= nil, "the Who list")
check(M.ClaraBox("QUEST_PLATES") and M.ClaraBox("QUEST_PLATES"):IsShown(), "Clara's quest progress on nameplates")
for _, r in ipairs(Rows(L.TP_ECONOMY_ITEMS)) do
  if r.kind == "header" and r.name == L.TPH_BANK then check(false, "no bank heading without the bank module") end
end
local system = Rows(L.QOL_THEME_SYSTEM)
check(Index(system, Var("Clara_SP_NO_BLINK")) == 2 and Index(system, Var("Clara_SP_BOSS_SHOTS")) == #system, "System: Clara's boxes alone")
end

out("== a short name, the whole text in its tooltip")
local box = M.ClaraBox("SP_CHAT_FOCUS")
check(box and box.name == L.SP_CHAT_FOCUS_NAME and box.Text:GetText() == L.SP_CHAT_FOCUS, "Typing bar keeps the keyboard")

out("== another class's box: hidden, not found by the search")
check(M.ClaraBox("SP_COMPREHEND") and not M.ClaraBox("SP_COMPREHEND"):IsShown(), "Comprehend Scroll: hidden for a rogue")
ns:ShowOptions()
local p = ClaraComboPointsOptions
p.qolTab:Click()
local view = p.qolView
M.Type(view.search, "comprehend scroll")
local hits = 0
for _, b in ipairs(view.lines or {}) do
  if b:IsShown() and b.hit and not b.hit.page and b.Text:GetText():find("Comprehend", 1, true) then hits = hits + 1 end
end
check(hits == 0, "the search: not found (" .. hits .. ")")
M.Type(view.search, "typing bar keeps")
hits = 0
for _, b in ipairs(view.lines or {}) do if b:IsShown() and b.hit and not b.hit.page then hits = hits + 1 end end
check(hits > 0, "a shown one found (" .. hits .. ")")
M.Type(view.search, "")
p:Hide()

if lea then
out("== Leatrix Plus's window: Clara's page instead")
local opened = {}
local real = ns.OpenSettingsTo
ns.OpenSettingsTo = function(self, c) opened[#opened + 1] = c end
SlashCmdList["Leatrix_Plus"]("")
M.Settle()
local LC = ns.LeatrixPlus and ns.LeatrixPlus.mirror and ns.LeatrixPlus.mirror.LC
check(LC and LC.PageF and not LC.PageF:IsShown(), "/ltp: its window not shown")
check(opened[1] and opened[1].name == L.TP_INTERFACE_GENERAL, "Clara's Interface > General instead (" .. tostring(opened[1] and opened[1].name) .. ")")
opened = {}
LC.PageF:Show(); LC.Page3:Show()
M.Settle()
check(not LC.PageF:IsShown() and opened[1] and opened[1].name == L.TP_CHAT_WINDOW, "its Chat page asked for: Chat > Chat window")
opened = {}
ns:OpenQol("leatrix")
check(opened[1] and opened[1].name == L.TP_INTERFACE_GENERAL, "the module's Options button: Clara's page")

out("== DynamicCam: its page among Clara's, not its window")
opened = {}
local cam = DynamicCam
local window = false
if cam then
  local realOpen = cam.OpenMenu
  cam.OpenMenu = function() window = true end
  ns:OpenQol("dynamiccam")
  cam.OpenMenu = realOpen
end
check(cam and not window and opened[1] and opened[1].name == "DynamicCam", "Options: Interface > DynamicCam (" .. tostring(opened[1] and opened[1].name) .. ")")
ns.OpenSettingsTo = real
end

for _, e in ipairs(M.luaErrors) do out("    " .. tostring(e):sub(1, 300)) end
check(#M.luaErrors == 0, "no Lua error")
out("")
out(fails .. " failure(s)")
