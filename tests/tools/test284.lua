-- /cl tar Name (TargetMacro.lua, Core.lua): the name in the ClaraTarget macro's /tar line without the macro window
-- (made the first time, the player's other lines kept), said in the chat each time; /cl tar alone: the target's whole
-- name; no name and no target: told how; in a fight: written as it ends.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

local macros = {} -- index -> { name, icon, body, perChar }
function GetMacroIndexByName(name) for i, m in pairs(macros) do if m.name == name then return i end end return 0 end
function GetMacroInfo(i) local m = macros[i] if m then return m.name, m.icon, m.body end end
local edits = {}
function EditMacro(i, name, icon, body) -- (nil name, nil icon: kept, as in the game)
  assert(not S.inCombat, "EditMacro in combat")
  edits[#edits + 1] = { name = name, icon = icon }
  local m = macros[i]
  macros[i] = { name = name or m.name, icon = icon or m.icon, body = body or m.body, perChar = m.perChar }
  return i
end
function CreateMacro(name, icon, body, perChar)
  assert(not S.inCombat, "CreateMacro in combat")
  local i = perChar and 121 or 1
  while macros[i] do i = i + 1 end
  macros[i] = { name = name, icon = icon, body = body, perChar = perChar }
  return i
end
function GetNumMacros()
  local a, c = 0, 0
  for i in pairs(macros) do if i > 120 then c = c + 1 else a = a + 1 end end
  return a, c
end
local targetName = "Hatefury Felsworn"
local oldName = UnitName
function UnitName(u) if u == "target" then return targetName end return oldName(u) end
local said = {}
local oldAdd = DEFAULT_CHAT_FRAME.AddMessage
DEFAULT_CHAT_FRAME.AddMessage = function(self, t, ...) said[#said + 1] = t if oldAdd then return oldAdd(self, t, ...) end end

local ns = {}
S.class = "PRIEST"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
if not ns.TargetMacroCommand then out("(no /cl tar in this version)"); out(""); out("0 failure(s)"); return end
local function Body() local i = GetMacroIndexByName("ClaraTarget") return i > 0 and macros[i].body or nil end
local Cl = SlashCmdList.CLARACOMBOPOINTS

out("== /cl tar Name, no macro yet: made")
local n0 = #said
Cl("tar Gorefang Ravager")
check(Body() == "/tm 8\n/tar Gorefang Ravager", "ClaraTarget made: " .. tostring(Body()))
check(#said > n0 and said[#said]:find("/tar Gorefang Ravager", 1, true), "said in the chat: " .. tostring(said[#said]))
out("== the macro there: only its /tar line changed, the case kept")
local i = GetMacroIndexByName("ClaraTarget")
macros[i].body = "/tm 8\n/tar x\n/cast Shadow Word: Pain"
Cl("tar   Lord Kazzak  ")
check(Body() == "/tm 8\n/tar Lord Kazzak\n/cast Shadow Word: Pain", "the /tar line, /cast kept: " .. Body():gsub("\n", " | "))
out("== /cl target Name: the same")
Cl("target Onyxia")
check(Body():find("/tar Onyxia", 1, true) ~= nil, "/cl target too")
out("== /cl tar alone: the target's whole name")
targetName = "Hatefury Felsworn"
Cl("tar")
check(Body():find("/tar Hatefury Felsworn", 1, true) ~= nil, "the target's name: " .. Body():gsub("\n", " | "))
out("== /cl tar alone, no target: told how, nothing changed")
targetName = nil
local before, n1 = Body(), #said
Cl("tar")
check(Body() == before, "nothing changed")
check(#said > n1 and said[#said]:find("/cl tar", 1, true), "told how: " .. tostring(said[#said]))
out("== in a fight: written as it ends")
S.inCombat = true
Cl("tar Ragnaros")
check(Body() == before, "not in the fight")
S.inCombat = false
M.Fire("PLAYER_REGEN_ENABLED")
check(Body():find("/tar Ragnaros", 1, true) ~= nil, "written as it ends: " .. Body():gsub("\n", " | "))
out("== in the help")
check(ns.L.HELP:find("/cl tar", 1, true) ~= nil, "/cl help names it")
out("")
out(fails .. " failure(s)")
