-- Clara Combo Points - Luna's fonts, bar textures, backgrounds and borders: LibSharedMedia's (Libs/, loaded for Luna
-- only), shared with every other addon that uses it, as in the standalone Luna. Luna's own files (its bar texture,
-- the borders of its auras, its icons) are under media\ in this module.
local _, ClaraNS = ...
if not (type(ClaraNS) == "table" and ClaraNS.LunaRuns) then return end
local LUF = ClaraNS.LunaPrivate

LUF.MEDIA = "Interface\\AddOns\\" .. (...) .. "\\Modules\\Luna\\media\\"
LUF.SML = LibStub("LibSharedMedia-3.0")
