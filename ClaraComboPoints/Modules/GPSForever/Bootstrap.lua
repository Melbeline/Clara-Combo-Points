-- Clara Combo Points - GPS Forever v1.4.3 (by Marijan; GPL-3.0-or-later, LICENSE and CREDITS.md here), built in
-- (QoL.lua, theme Interface): a route to a pin on the map (walking, roads, flight paths, boats, zeppelins, portals),
-- drawn on the map and the minimap, a 3D arrow, step by step; /gps. Its quest navigation, the quest goals' window,
-- the party's goal sharing and the marks over quest monsters left out (the player's choice: the navigation only).
-- The first of the module's files: it tells the others whether they run and gives them their own table (Clara's is
-- the one `...` gives them). Its settings are saved in ClaraGPSDB (the standalone's GPSForeverDB taken over once).
-- Clara's changes: its launcher is a round button in the world map's column of addon buttons (with ForeverRecipes',
-- Questie's...; Krowi_WorldMapButtons when another addon has it), not an icon on the screen; a middle click on the
-- map puts the pin as before but no longer leads there by itself: a right click on the pin opens a menu whose
-- "Set as destination" starts the GPS (unticked: it stops). The standalone GPS Forever enabled: it runs, this one
-- steps aside for the session and the standalone is turned off for the character (QoL.lua), the settings carried.

local ADDON, ns = ...

ns.GPSRuns = ns:QolRuns("gps")
if ns.GPSRuns then
  ns.GPSPrivate = {} -- (its own table)
elseif ns:QolTakesOver("gps") then
  local f = CreateFrame("Frame")
  f:RegisterEvent("PLAYER_LOGOUT")
  f:SetScript("OnEvent", function()
    if ClaraGPSDB == nil and type(_G.GPSForeverDB) == "table" then ClaraGPSDB = CopyTable(_G.GPSForeverDB) end
  end)
end
