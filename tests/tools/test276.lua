-- The quest log (QuestTrace.lua): The Great Windborne Cat Spirit (98404) accepted, everything written down (fights,
-- forms, the bars' state, auras coming and going, spells cast, the spell book, game errors, actions refused to an
-- addon), kept through a reload; handed in: the window with the whole log selected; /cl quete again; /cl quete off.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

local page, bonus, override = 1, 0, false
GetActionBarPage = function() return page end
GetBonusBarOffset = function() return bonus end
HasOverrideActionBar = function() return override end
local onQuest = false
C_QuestLog = C_QuestLog or {}
C_QuestLog.IsOnQuest = function(id) return id == 98404 and onQuest end
S.class = "DRUID"; S.locale = "enUS"
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
local function Log() return ns.QuestTraceText() or "" end

out("== nothing logged before the quest")
M.Fire("PLAYER_REGEN_DISABLED"); M.Fire("PLAYER_REGEN_ENABLED")
check(ns.QuestTraceText() == nil, "no log for another quest's time")
M.Fire("QUEST_ACCEPTED", 12345)
check(ns.QuestTraceText() == nil, "another quest accepted: no log")

out("== the quest accepted: the log starts")
S.auras = { player = { { name = "Mark of the Wild", spellId = 1126, id = 1 } } }
onQuest = true
M.Fire("QUEST_ACCEPTED", 98404)
check(Log():find("log started (accepted): quest 98404", 1, true) and Log():find("page 1", 1, true), "its first lines: the quest, the bars' state")
check(Log():find("aura already on: Mark of the Wild (1126)", 1, true) ~= nil, "the auras already on")
S.auras.player[2] = { name = "Spirit of the Cat", spellId = 900001, id = 2 }
M.Fire("UNIT_AURA", "player")
check(Log():find("aura on: Spirit of the Cat (900001)", 1, true) ~= nil, "an aura coming: written")
M.Fire("PLAYER_REGEN_DISABLED")
override = true; page = 1
M.Fire("UPDATE_OVERRIDE_ACTIONBAR")
check(Log():find("== fight starts", 1, true) and Log():find("UPDATE_OVERRIDE_ACTIONBAR: combat", 1, true) and Log():find("override true", 1, true), "the fight and the override bar")
M.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-1", 5215)
check(Log():find("spell cast:", 1, true) and Log():find("(5215)", 1, true), "a spell cast")
M.Fire("UI_ERROR_MESSAGE", 50, "You can't do that right now.")
check(Log():find("game error: You can't do that right now. (50)", 1, true) ~= nil, "a game error")
ns.QuestTraceEvent("ADDON_ACTION_BLOCKED", "SomeAddon", "MultiActionBar_Update()")
check(Log():find("BLOCKED: addon SomeAddon, MultiActionBar_Update()", 1, true) ~= nil, "an action refused to an addon, and which")
table.remove(S.auras.player, 2)
M.Fire("UNIT_AURA", "player")
check(Log():find("aura off: Spirit of the Cat (900001)", 1, true) ~= nil, "an aura going: written")
M.Fire("PLAYER_REGEN_ENABLED")
check(Log():find("== fight ends", 1, true) ~= nil, "the fight's end")

out("== a reload: the log goes on")
ns.QuestTraceEvent("PLAYER_LOGIN")
check(Log():find("== login", 1, true) ~= nil and Log():find("log started", 1, true) ~= nil, "kept, the reload written")

out("== handed in: the window, the whole log selected")
M.Fire("QUEST_TURNED_IN", 98404, 0, 0)
while M.timers and #M.timers > 0 do M.RunTimer() end
local box = _G.ClaraMouseReport
check(box and box:IsShown() and box.title:GetText() == ns.L.QUEST_TRACE_TITLE, "the window shown, its title")
check(box and box.edit:GetText():find("quest handed in: 98404", 1, true) and box.edit:GetText():find("aura on: Spirit of the Cat", 1, true), "the whole log in it")
check(ns.sv.questTrace.on == false, "the log stopped")
local n = #ns.sv.questTrace.lines
M.Fire("PLAYER_REGEN_DISABLED")
check(#ns.sv.questTrace.lines == n, "nothing written after")
box:Hide()
SlashCmdList["CLARACOMBOPOINTS"]("quete")
check(box:IsShown(), "/cl quete: shown again")
box:Hide()
SlashCmdList["CLARACOMBOPOINTS"]("quete off")
check(ns.sv.questTrace == nil and ns.QuestTraceText() == nil, "/cl quete off: emptied")

out("== the quest already on at login (accepted before this version): started then")
ns.QuestTraceEvent("PLAYER_LOGIN")
check(Log():find("log started (on at login): quest 98404", 1, true) ~= nil, "started at login")
check(#(M.blocked or {}) == 0, "nothing blocked")
out("")
out(fails .. " failure(s)")
