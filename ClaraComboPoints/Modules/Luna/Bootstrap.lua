-- Clara Combo Points - Luna Unit Frames 4.330 (Aviana, WTFPL: LICENSE.txt), on the current oUF (MIT-style:
-- oUF/LICENSE.txt), built in for WoW Forever (QoL.lua: off by default, except on the WoW account of Xxjeanne
-- Darkxx and Gauffre Bleue). The first of the module's files: it tells the others whether they run, and gives
-- them their shared table (Luna's own `...`, ns.LunaPrivate). Turned off, none of its files runs: no frame, no
-- event, no library, nothing of Clara's changed. The standalone LunaUnitFrames enabled runs instead (its settings
-- copied at login and logout, into ClaraLunaDB). Glue.lua (the last file) ties Luna's frames to Clara's own
-- features (following, aggro, the PvP timer's seconds, the solo raid frame).

local ADDON, ns = ...

ns.LunaRuns = ns:QolRuns("luna")
if ns.LunaRuns then
  ns.LunaPrivate = {} -- (the standalone's own `...` table)
elseif ns:QolState("luna") == "standalone" then
  local f = CreateFrame("Frame")
  f:RegisterEvent("PLAYER_LOGIN")
  f:RegisterEvent("PLAYER_LOGOUT")
  f:SetScript("OnEvent", function()
    if type(_G.LunaUFDB) == "table" then ClaraLunaDB = CopyTable(_G.LunaUFDB) end
  end)
end

-- Clara's "Options" button of the module: Luna's pages (under Clara's, Options.lua), or the standalone's own
ns:SetQolOpener("luna", function()
  local LUF = ns.LunaPrivate
  if ns.LunaRuns and LUF and LUF.settingsCategoryID then
    ns:OpenSettingsTo(LUF.settingsCategoryID)
  elseif ns:QolState("luna") == "standalone" then
    ns:OpenSettingsTo("LunaUnitFrames") -- (its page as the standalone names it)
  end
end)
