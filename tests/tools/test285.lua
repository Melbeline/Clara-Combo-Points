-- Alt profiles' key bindings (AltSetup.lua): saved with the profile, put on a new character as its own (the game's
-- character set: Enum.BindingSet.Character), how many the game kept said in /cl souris; at the next login (after the
-- reload) looked at again: lost on the way, put back (said in the chat), twice at most; all there: let go.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

ClaraComboPointsDB = { qol = { xtolevel = false } }
-- the game's key bindings: commands in order, each with its keys
local COMMANDS = { "MOVEFORWARD", "JUMP", "ACTIONBUTTON1", "TOGGLEBAG" }
local bound = {} -- key -> command
local saved = {}
local function Defaults() bound = { W = "MOVEFORWARD", SPACE = "JUMP", ["1"] = "ACTIONBUTTON1", B = "TOGGLEBAG" } end
Defaults()
function GetNumBindings() return #COMMANDS end
function GetBinding(i)
  local c = COMMANDS[i]
  local keys = {}
  for k, cmd in pairs(bound) do if cmd == c then keys[#keys + 1] = k end end
  table.sort(keys)
  return c, "category", unpack(keys)
end
function SetBinding(key, command) bound[key] = command end
function GetBindingAction(key) return bound[key] or "" end
function SaveBindings(set) saved[#saved + 1] = set end
local SET = 1
function GetCurrentBindingSet() return SET end
-- the action bars 2 to 8: set by the game's call, kept by the server, which mirrors them back a moment later
local BARS, sentBars = { true, false, false, false, false, false, false }, nil
function GetActionBarToggles() return unpack(BARS, 1, 7) end
function SetActionBarToggles(...) sentBars = { ... } end
local function Mirror() if sentBars then BARS, sentBars = sentBars, nil end end
local LEVEL, GUID = 40, "Player-1"
function UnitLevel() return LEVEL end
function UnitGUID(u) if u == "player" then return GUID end end
EditModeManagerFrame.layoutInfo = nil -- (no layout: put on at once)

local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
if not ns.AltKeysCheck then out("(no key bindings check in this version)"); out(""); out("0 failure(s)"); return end
local function Timers() local n = 0 while M.timers and #M.timers > 0 and n < 30 do M.RunTimer(); n = n + 1 end end
Timers()

out("== the profile: this character's keys")
bound = { E = "MOVEFORWARD", SPACE = "JUMP", Q = "ACTIONBUTTON1", B = "TOGGLEBAG" } -- (its own: E forward, Q button 1)
ns:SaveAltProfile("Default")
local p = ns.sv.alts.profiles.Default
check(p and p.bindings and #p.bindings.list == 4, "its 4 commands kept with their keys")

out("== a new character: the profile's keys put on, as its own")
Defaults(); saved = {}
GUID, LEVEL = "Player-2", 1
M.timers = {}; M.popup = nil
ns:AltsAtLogin(); Timers()
check(bound.E == "MOVEFORWARD" and bound.Q == "ACTIONBUTTON1" and bound.W == nil and bound["1"] == nil, "E forward, Q button 1; W and 1 unbound")
check(saved[#saved] == 2, "saved as the character's own set (" .. tostring(saved[#saved]) .. ")")
check(ns:AltKeysReport():find("4 of 4 keys bound", 1, true), "/cl souris: " .. ns:AltKeysReport())
check(ns.sv.alts.keys and ns.sv.alts.keys.who == "Player-2", "remembered, to be looked at after the reload")

out("== after the reload: lost on the way (the game's defaults again: E and Q), put back once, said")
Defaults()
M.timers = {}; M.popup = nil; M.chat = {}
local printed = {}
local oldPrint = ns.Print
ns.Print = function(s) printed[#printed + 1] = s end
ns:AltsAtLogin(); Timers()
check(bound.E == "MOVEFORWARD" and bound.Q == "ACTIONBUTTON1", "put back")
check(printed[1] and printed[1]:find("2 key bindings", 1, true), "said in the chat: " .. tostring(printed[1]))
check(ns:AltKeysReport():find("2 of 4 kept, put back (now 4)", 1, true), "/cl souris: " .. ns:AltKeysReport())
out("== the next login: all there, let go")
M.timers = {}
ns:AltsAtLogin(); Timers()
check(ns.sv.alts.keys == nil and ns:AltKeysReport():find("all 4 kept", 1, true), "all kept: " .. ns:AltKeysReport())
out("== another character's login: nothing looked at")
ns.sv.alts.keys = { who = "Player-2", list = { E = "MOVEFORWARD" }, tries = 0 }
GUID, LEVEL = "Player-9", 40
Defaults(); M.timers = {}
ns:AltsAtLogin(); Timers()
check(bound.E == nil and ns.sv.alts.keys ~= nil, "not this character's: left alone")
out("== put back twice already: given up, said in the report")
GUID = "Player-2"
ns.sv.alts.keys.tries = 2
ns:AltsAtLogin(); Timers()
check(ns.sv.alts.keys == nil and ns:AltKeysReport():find("put back twice already", 1, true), ns:AltKeysReport())
ns.Print = oldPrint

out("== the reload asked only once the game kept the bars and the keys (the server's answer)")
GUID, LEVEL = "Player-1", 40
BARS = { true, true, false, false, false, false, true } -- (this character's: bar 8 shown)
bound = { E = "MOVEFORWARD", SPACE = "JUMP", Q = "ACTIONBUTTON1", B = "TOGGLEBAG" }
ns:SaveAltProfile("Default")
BARS = { true, false, false, false, false, false, false }; Defaults()
GUID, LEVEL = "Player-5", 1
M.timers = {}; M.popup = nil; sentBars = nil
ns:AltsAtLogin()
for _ = 1, 8 do if M.popup then break end M.RunTimer() end
check(M.popup == nil and sentBars ~= nil and sentBars[7] == true, "bar 8 sent, not mirrored back yet: no question yet")
Mirror()
M.Fire("UPDATE_BINDINGS")
for _ = 1, 30 do if M.popup or not (M.timers and #M.timers > 0) then break end M.RunTimer() end
check(M.popup ~= nil, "kept: the reload asked")
check(ns:AltKeysReport():find("kept by the game before the reload", 1, true) ~= nil, "/cl souris: " .. ns:AltKeysReport())
out("")
out(fails .. " failure(s)")
