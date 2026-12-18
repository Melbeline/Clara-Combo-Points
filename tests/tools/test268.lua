-- Leatrix Plus's Edit Mode layout at login (Clara's copy): once it switched the layout from its code, the game's action
-- bars are tainted for the session (in a fight they cannot be laid out again: the main bar, those above it and the XP
-- bar vanish). The reload it needs is asked in Clara's own reload box (WoW Forever reloads only on a click or a key: a
-- reload from a timer is blocked), once for the character, never from a timer.
local out = function(s) io.write(tostring(s), "\n") end
do local f = io.open(ADDON_DIR .. "/Modules/LeatrixPlus/Leatrix_Plus.lua", "rb")
  if not f then out("  ok   not in this version (Leatrix Plus: not in Light)"); out("0 failure(s)"); return 0 end
  f:close() end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
local f = assert(io.open(ADDON_DIR .. "/Modules/LeatrixPlus/Leatrix_Plus.lua", "rb"))
local src = f:read("*a"); f:close()
local a = src:find("local function TryApplyLayout()", 1, true)
local b = src:find("-- Layouts already loaded", 1, true)
check(a and b and a < b, "its code found")
local block = src:sub(a, b - 1)

local function Run(active, sv)
  local env = setmetatable({}, { __index = _G })
  local asked, reloads, timers, printed = {}, 0, 0, {}
  env.LeaPlusLC = { EditModeLayoutName = "Clara", Print = function(_, t) printed[#printed + 1] = t end }
  env.L = setmetatable({}, { __index = function(_, k) return k end })
  env.strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
  local layouts = { { layoutName = "Modern" }, { layoutName = "Clara" } }
  env.EditModeManagerFrame = { layoutInfo = {},
    GetLayouts = function() return layouts end,
    GetActiveLayoutInfo = function() return layouts[active] end }
  env.C_EditMode = { SetActiveLayout = function(i) active = i end }
  env.C_UI = { Reload = function() reloads = reloads + 1 end }
  env.ReloadUI = env.C_UI.Reload
  env.C_Timer = { After = function() timers = timers + 1 end }
  env.InCombatLockdown = function() return false end
  env.UnitGUID = function() return "Player-1" end
  env.time = function() return 1000 end
  env.ClaraNS = { sv = sv, L = { LEA_LAYOUT_RELOAD = "reload to finish" } }
  function env.ClaraNS:AskBarsReload(text) asked[#asked + 1] = text end
  local fn = assert(loadstring(block .. "\nreturn TryApplyLayout()", "@layout"))
  setfenv(fn, env)
  local done = fn()
  return { done = done, active = active, asked = asked, reloads = reloads, timers = timers, printed = printed }
end

out("== the layout switched at login: the reload asked in Clara's box, never from a timer")
local sv = {}
local r = Run(1, sv)
check(r.done and r.active == 2, "the layout switched")
check(#r.asked == 1 and r.asked[1] == "reload to finish", "the reload asked (Clara's box: a click reloads)")
check(r.reloads == 0 and r.timers == 0, "no reload from a timer (blocked by the game)")
check(sv.leaLayoutReload and sv.leaLayoutReload.who == "Player-1", "kept: once for this character")
out("== the same character again within a moment: not asked twice")
r = Run(1, sv)
check(#r.asked == 0 and r.reloads == 0, "not asked again")
out("== the layout already in use: nothing")
r = Run(2, {})
check(r.active == 2 and #r.asked == 0, "nothing switched, nothing asked")
out("")
out(fails .. " failure(s)")
