-- The quiet login: a player's line in the first 10 s stays, even with Clara's timing wrapper (Timing.lua) and other
-- addons' hooks in the call stack; an addon's own print is still taken out
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
local function has(text) for _, t in ipairs(M.chat) do if t == text then return true end end return false end
local TIMING = "[Interface/AddOns/ClaraComboPoints/Timing.lua]:88: in function <Interface/AddOns/ClaraComboPoints/Timing.lua:86>\n[C]: ?\n"
local PLAYER_STACK = TIMING .. "[C]: in function 'AddMessage'\n"
  .. "[Interface/AddOns/Blizzard_ChatFrameBase/Mainline/ChatFrameOverrides.lua]:410: in function 'MessageEventHandler'\n"
  .. "[Interface/AddOns/Blizzard_ChatFrameBase/Shared/ChatFrame.lua]:14: in function <...>\n"
  .. "[Interface/AddOns/SomeChatAddon/Hooks.lua]:20: in function <...>"
local GAME_PRINT = TIMING .. "[C]: in function 'AddMessage'\n[Interface/AddOns/Blizzard_PrintHandler/Blizzard_PrintHandler.lua]:70: in function <...>"
local ADDON_PRINT = TIMING .. "[C]: in function 'AddMessage'\n[Interface/AddOns/DBM-Core/DBM-Core.lua]:4446: in function <...>"
local function say(text, stack) M.stack = stack; ChatFrame1:AddMessage(text); M.stack = nil end

local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.now = 5
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
M.now = 20
M.Fire("PLAYER_ENTERING_WORLD", false, true)
M.now = 25
say("[Party] Lia Moon: on pouvait skip ce boss", PLAYER_STACK)
check(has("[Party] Lia Moon: on pouvait skip ce boss"), "a player's party line 5 s after a reload: stays")
say("You receive loot: Runecloth", GAME_PRINT)
check(has("You receive loot: Runecloth"), "the game's own line, Clara's timing wrapper in the stack: stays")
say("DBM: 1 mod loaded", ADDON_PRINT)
check(not has("DBM: 1 mod loaded"), "an addon's print in those 10 s: still taken out")
out("")
out(fails .. " failure(s)")
