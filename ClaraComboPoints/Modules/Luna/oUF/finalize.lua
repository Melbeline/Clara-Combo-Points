local _, ClaraNS = ...
if not (type(ClaraNS) == "table" and ClaraNS.LunaRuns) then return end
local ns = ClaraNS.LunaPrivate

-- It's named Private for a reason!
ns.oUF.Private = nil
