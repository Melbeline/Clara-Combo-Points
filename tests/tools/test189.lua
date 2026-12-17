-- Dual spec and the spell ranks (SpellRanks.lua): a rank learned in one spec reached only its bars. Back in the other,
-- each spell of its bars that was its highest rank when that spec was last played takes the highest rank known now,
-- only when it is the rank just below it (6 to 7); two ranks or more below (4 when 7 is known): left, as a lower rank
-- put there on purpose. A spec never seen before: a spell there in one rank only, just below the highest, is taken up;
-- one further below, or in several ranks, left. In a fight: once it is over. /spellrank (asked by the player): every
-- spell of the bars to its highest rank.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false, leatrix = false, nodesight = false, wst = false, dynamiccam = false,
  dialogkey = false, xtolevel = false, minimapdrawer = false, mail = false, classicui = false, tullarange = false,
  names = false, tooltipanchor = false } }
function UnitGUID(u) if u == "player" then return "Player-1-00000001" end end
-- Frostbolt, ranks 1 to 7; Fireball, ranks 1 and 2
local FROST = { 116, 205, 837, 7322, 8406, 8407, 8408 }
local FIRE = { 133, 143 }
local names, ranks = {}, {}
for r, id in ipairs(FROST) do names[id], ranks[id] = "Frostbolt", r end
for r, id in ipairs(FIRE) do names[id], ranks[id] = "Fireball", r end
S.knownSpells, S.subtexts = {}, {}
for id in pairs(names) do S.knownSpells[id] = true; S.subtexts[id] = "Rank " .. ranks[id] end
local spec = 1
C_SpecializationInfo = { GetActiveSpecGroup = function() return spec end }
local actions = {}
function GetActionInfo(slot) local a = actions[slot]; if a then return "spell", a end end
function PlaceAction(slot) local held = M.cursorSpell; M.cursorSpell = actions[slot]; actions[slot] = held end
local said = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, t) said[#said + 1] = t end }

local ns = {}
S.class = "MAGE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
C_Spell.GetSpellName = function(id) return names[id] end
C_Spell.GetSpellInfo = function(name) -- (a name: the highest rank known)
  local list = name == "Frostbolt" and FROST or name == "Fireball" and FIRE or nil
  if not list then return nil end
  for i = #list, 1, -1 do if S.knownSpells[list[i]] then return { name = name, spellID = list[i] } end end
end
local function Run() for _ = 1, 30 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end end
if not ns.SpellRanksUpgrade then out("(no dual spec ranks in this version)"); out(""); out("0 failure(s)"); return end
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")

out("== spec 2 last played with Frostbolt 4 its highest; spec 1 played since, ranks 5 to 7 learned there")
ClaraComboPointsDB.rankMax = { ["Player-1-00000001"] = { [2] = { Frostbolt = 4, Fireball = 2 } } }
spec = 2
actions = { [1] = 7322, [2] = 116, [3] = 143, [4] = 7322 }
M.Fire("ACTIVE_TALENT_GROUP_CHANGED", 2, 1)
Run()
check(actions[1] == 7322 and actions[4] == 7322, "Frostbolt 4, three ranks below the highest now (7): left as it is")
out("== spec 2 last played with Frostbolt 6 its highest; rank 7 learned in spec 1: taken up")
ClaraComboPointsDB.rankMax["Player-1-00000001"][1] = { Frostbolt = 7 }
ClaraComboPointsDB.rankMax["Player-1-00000001"][2] = { Frostbolt = 6, Fireball = 2 }
spec = 1
M.Fire("ACTIVE_TALENT_GROUP_CHANGED", 1, 2)
Run()
spec = 2
actions = { [1] = 8407, [2] = 116, [3] = 143, [4] = 8407 }
M.Fire("ACTIVE_TALENT_GROUP_CHANGED", 2, 1)
Run()
check(actions[1] == 8408 and actions[4] == 8408, "Frostbolt 6 (its highest then, just below 7): rank 7 now, both buttons")
check(actions[2] == 116, "Frostbolt 1 (a downrank put there on purpose): left")
check(actions[3] == 143 and M.cursorSpell == nil, "Fireball 2 (already the highest): untouched, the cursor empty")
check(ClaraComboPointsDB.rankMax["Player-1-00000001"][2].Frostbolt == 7, "spec 2's highest ranks remembered: Frostbolt 7")

out("== a spec never seen: one rank alone taken up, several left")
ClaraComboPointsDB.rankMax["Player-1-00000001"][1] = nil
spec = 1
actions = { [1] = 837, [5] = 133, [6] = 143 }
S.knownSpells[143] = true
M.Fire("ACTIVE_TALENT_GROUP_CHANGED", 1, 2)
Run()
check(actions[1] == 837, "Frostbolt 3, the only rank there but four below the highest: left")
check(actions[5] == 133 and actions[6] == 143, "Fireball in ranks 1 and 2 (a downrank kept): left")
ClaraComboPointsDB.rankMax["Player-1-00000001"][1] = nil
spec = 2; M.Fire("ACTIVE_TALENT_GROUP_CHANGED", 2, 1); Run()
spec = 1
actions = { [1] = 8407 }
M.Fire("ACTIVE_TALENT_GROUP_CHANGED", 1, 2)
Run()
check(actions[1] == 8408, "Frostbolt 6, the only rank there, just below the highest: rank 7")

out("== in a fight: once it is over")
ClaraComboPointsDB.rankMax["Player-1-00000001"][2] = { Frostbolt = 7 }
spec = 2
actions = { [1] = 8408 }
FROST[8] = 25304
names[25304], ranks[25304] = "Frostbolt", 8
S.subtexts[25304] = "Rank 8"
S.knownSpells[25304] = true
S.inCombat = true
M.Fire("ACTIVE_TALENT_GROUP_CHANGED", 2, 1)
Run()
check(actions[1] == 8408, "in the fight: nothing moved")
S.inCombat = false
M.Fire("PLAYER_REGEN_ENABLED")
Run()
check(actions[1] == 25304, "the fight over: rank 8")

out("== /spellrank: every spell to its highest, downranks too")
actions = { [1] = 116, [2] = 133, [3] = 8408 }
SlashCmdList.CLARASPELLRANK("")
check(actions[1] == 25304 and actions[2] == 143 and actions[3] == 25304, "all to their highest rank")
check(said[#said] and said[#said]:find("3", 1, true), "said in the chat: " .. tostring(said[#said]))

out("")
out(fails .. " failure(s)")
