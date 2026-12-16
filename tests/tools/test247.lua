-- A /reload in a fight: the game refuses a frame's keys passing on (SetPropagateKeyboardInput) until the fight ends.
-- DialogKey's key frame and Leatrix Plus's info-card watcher (ShowInfoCards on) take the keyboard only after the
-- fight: no error at the load, no key held back during the fight, both working once it ends; out of a fight, at once.
-- The Alt-click disenchant and right-click Comprehend Scroll secure buttons get their spell after the fight too: the
-- game refuses a secure button's settings in a fight (nothing blocked at the load).
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

S.class = "ROGUE"; S.locale = "enUS"
GetBuildInfo = function() return "1.60.1", "71427", "Dec 14 2026", 16001 end
ClaraLeaPlusDB = { ShowInfoCards = "On" }
local tries = 0
local proto = M.classes.Frame
local real = proto.SetPropagateKeyboardInput
proto.SetPropagateKeyboardInput = function(self, on)
  if M.Locked() then tries = tries + 1 end
  return real(self, on)
end
-- the frames taking the keyboard made while loading (Leatrix's watcher has no name: the keyboard frames made by now)
local function Keyboards()
  local list = {}
  for _, f in ipairs(M.frames) do if f._keyboard then list[#list + 1] = f end end
  return list
end

out("== a /reload in a fight")
S.inCombat = true
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
check(tries == 0, "nothing refused at the load (" .. tries .. ")")
local errors = 0
for _, e in ipairs(M.luaErrors) do if tostring(e):find("Keyboard", 1, true) then errors = errors + 1; out("    " .. tostring(e):sub(1, 200)) end end
check(errors == 0, "no error from the keyboard")
local dk = _G.DialogKeyNS and _G.DialogKeyNS.Core
check(dk and dk.frame, "DialogKey's key frame made")
local held = 0
for _, f in ipairs(Keyboards()) do
  if not f._propagate and f:IsVisible() and f._kind ~= "EditBox" then held = held + 1; out("    " .. tostring(f:GetName() or f._kind) .. " " .. tostring(f._createdAt or "")) end
end
check(held == 0, "during the fight: no shown frame holding the keys back (" .. held .. ")")
check(dk and not dk.frame._keyboard, "DialogKey's frame: the keyboard not taken yet")
-- (only these two buttons' settings looked at: other load-time secure setups, Fishing's, MinimapDrawer's, Leatrix's
-- flares, ClassicUI's, are left as they are, the real game's rule at a load in a fight not known for sure)
local function Ours(list)
  local found = {}
  for _, b in ipairs(list) do
    if tostring(b):find("ClaraDisenchantButton", 1, true) or tostring(b):find("ComprehendScroll", 1, true) or tostring(b):find("ClaraComprehendButton", 1, true)
      or tostring(b):find("Disenchant.lua", 1, true) then found[#found + 1] = tostring(b) end
  end
  return found
end
local blockedAtLoad = Ours(M.blocked)
check(#blockedAtLoad == 0, "nothing of theirs blocked at the load (" .. table.concat(blockedAtLoad, ", ") .. ")")
local de, cs = _G.ClaraDisenchantButton, _G.ClaraComprehendButton
check(de and de:GetAttribute("spell1") == nil and cs and cs:GetAttribute("spell2") == nil, "the secure buttons not set yet")
local before = #Keyboards()

out("== the fight over")
S.inCombat = false
M.Fire("PLAYER_REGEN_ENABLED")
check(dk and dk.frame._keyboard and dk.frame._propagate == true, "DialogKey's frame: the keyboard taken, keys passed on")
check(de:GetAttribute("spell1") == 13262 and de:GetAttribute("alt-type1") == "spell" and de:GetAttribute("useOnKeyDown") == false
  and not de:IsShown(), "the disenchant button set and hidden")
check(cs:GetAttribute("spell2") ~= nil and cs:GetAttribute("type2") == "spell" and not cs:IsShown(), "the Comprehend Scroll button set and hidden")
check(#Ours(M.blocked) == 0, "nothing of theirs blocked after the fight (" .. table.concat(Ours(M.blocked), ", ") .. ")")
local after = Keyboards()
local ok, leatrix = pcall(ns.QolState, ns, "leatrix")
if ok and leatrix == "on" then
  check(#after >= before + 2, "Leatrix's watcher made too (" .. before .. " -> " .. #after .. ")")
else
  out("  (no Leatrix Plus in this edition)")
end
held = 0
for _, f in ipairs(after) do if not f._propagate and f:IsVisible() then held = held + 1 end end
check(held == 0, "every key still going on to the game")

out("== out of a fight: at once")
local ns2 = {}
M.LoadAddon(ADDON_DIR, ns2)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
local dk2 = _G.DialogKeyNS and _G.DialogKeyNS.Core
check(dk2 and dk2.frame and dk2.frame._keyboard and dk2.frame._propagate == true, "DialogKey's frame takes the keyboard at the load")
out("")
out(fails .. " failure(s)")
return fails
