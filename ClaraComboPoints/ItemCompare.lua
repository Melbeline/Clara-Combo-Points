-- Clara Combo Points - Item comparison: the game's own comparison beside an item's tooltip
-- ("Equipped", and "If you replace this item, the following stat changes will occur"), always or only with Shift held:
-- the game's hidden setting alwaysCompareItems (no box for it in the game's options on a computer, only with a
-- gamepad), switched in one click on the module's card. Off by default (0: Shift to compare); the box's choice put back
-- at each login (a profile or /console that changed it meanwhile: the box wins). Kept with Clara's settings.

local ADDON, ns = ...
local L = ns.L

local CVAR = "alwaysCompareItems"
local function Store()
  local sv = ns.sv
  if type(sv) ~= "table" then return {} end
  if type(sv.itemCompare) ~= "table" then sv.itemCompare = {} end
  return sv.itemCompare
end
local function Wanted() return Store().always == true end
local function Apply()
  local set = (C_CVar and C_CVar.SetCVar) or SetCVar
  if set then pcall(set, CVAR, Wanted() and "1" or "0") end
end
ns.ItemCompareApply = Apply -- (for the tests)

ns:SetQolSwitches("itemcompare", {
  { label = "ICMP_SW_ALWAYS", get = Wanted, set = function(on) Store().always = on and true or false; Apply() end },
})

if not ns:QolRuns("itemcompare") then return end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD") -- (again as the world shows: after a profile applied at the login)
events:SetScript("OnEvent", function(self, event)
  if event == "PLAYER_ENTERING_WORLD" then self:UnregisterAllEvents() end
  Apply()
end)
