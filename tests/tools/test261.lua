-- The subject pages' boxes of Clara's follow a value changed elsewhere (QoL.lua: ns:RefreshThemeSettings, called by
-- ns:RefreshSettingsPage): the fishing mode turned on from the professions window shows ticked on Economy > Items at
-- once, the page open or not; ticking the box there still sets the mode
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
local ns = {}
S.class = "ROGUE"; S.locale = "enUS"
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
M.Settle()

local setting = Settings.GetSetting("Clara_SP_FISHING_MODE")
check(setting ~= nil, "the fishing mode's box: a setting of the game's")
local told = {}
Settings.SetOnValueChangedCallback("Clara_SP_FISHING_MODE", function(_, s, value) told[#told + 1] = value end)

out("== the mode turned on elsewhere: the box told")
ns:SetFishingMode(true)
M.Settle()
check(told[#told] == true, "told: on (" .. tostring(told[#told]) .. ")")
check(setting and setting:GetValue() == true, "the box reads it: on")
ns:SetFishingMode(false)
M.Settle()
check(told[#told] == false, "turned off elsewhere: told off (" .. tostring(told[#told]) .. ")")

out("== the box ticked: the mode set")
setting:SetValue(true)
M.Settle()
check(ns:FishingMode() == true, "the mode: on")
setting:SetValue(false)
M.Settle()
check(ns:FishingMode() == false, "the mode: off")

out("== every subject box told on a refresh")
local n = 0
for _, s in ipairs(ns.themeSettings or {}) do
  Settings.SetOnValueChangedCallback(s.variable, function() n = n + 1 end)
end
ns:RefreshSettingsPage()
check(#(ns.themeSettings or {}) > 30 and n == #ns.themeSettings, n .. " told of " .. #(ns.themeSettings or {}))

for _, e in ipairs(M.luaErrors) do out("    " .. tostring(e):sub(1, 300)) end
check(#M.luaErrors == 0, "no Lua error")
out("")
out(fails .. " failure(s)")
