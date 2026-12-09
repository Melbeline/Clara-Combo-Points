-- Clara's own AceDB databases (here WeaponSwingTimer's, ClaraWSTDB) on WoW Forever. The older AceDB Clara carries
-- (Libs/AceDB-3.0, alone while neither DynamicCam nor XToLevel runs) keys a character "Lola - " (its first name, the
-- realm name empty); the newer one (Libs/AceDB-3.0-39, loaded with them) "Lola Rose", its whole name. Clara keeps this
-- character's parts under its whole name with either (Identity.lua: Id.AceKey, Id.AceRekey): the first name's copied
-- there the first time and left as it was. A second character of the same first name ("Lola Moon") gets its own.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

check(GetRealmName() == "", "WoW Forever: no realm name (GetRealmName empty)")
-- what an earlier version left: this first name's settings, by the older AceDB's own key; DynamicCam and XToLevel off
ClaraComboPointsDB = { qol = { dynamiccam = false, xtolevel = false } }
ClaraWSTDB = {
  char = { ["Lola - "] = { mark = "the first name's" } },
  profileKeys = { ["Lola - "] = "Lola - " },
  profiles = { ["Lola - "] = { mark = "red" } },
}
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD", true, false)
local AceDB = LibStub("AceDB-3.0")

out("== Lola Rose, the older AceDB: her whole name, the first name's settings copied there")
check(select(2, LibStub:GetLibrary("AceDB-3.0")) == 33, "the older AceDB (DynamicCam and XToLevel off)")
check(ns.Id.AceKey() == "Lola Rose", "this character's key: her whole name (" .. tostring(ns.Id.AceKey()) .. ")")
local db = ClaraWSTDB
check(db.profileKeys["Lola Rose"] == "Lola Rose", "her profile: named after the whole name (" .. tostring(db.profileKeys["Lola Rose"]) .. ")")
check(db.profiles["Lola Rose"] and db.profiles["Lola Rose"].mark == "red", "with the first name's settings in it")
check(db.char["Lola Rose"] and db.char["Lola Rose"].mark == "the first name's", "her character data: the first name's, copied")
check(db.profiles["Lola - "] and db.profiles["Lola - "].mark == "red" and db.char["Lola - "].mark == "the first name's",
  "the first name's left as they were")
db.profiles["Lola Rose"].mark = "green" -- (changed on Lola Rose)

out("== Lola Moon, the same first name, another character: her own")
local guid = UnitGUID
ns = M.NewSession(ADDON_DIR, false, function()
  S.surname = "Moon"
  UnitGUID = function(u) if u == "player" then return "Player-2" end return guid(u) end
end)
db = ClaraWSTDB
check(ns.Id.AceKey() == "Lola Moon", "her key (" .. tostring(ns.Id.AceKey()) .. ")")
check(db.profileKeys["Lola Moon"] == "Lola Moon" and db.profiles["Lola Moon"]
  and db.profiles["Lola Moon"].mark == "red", "her profile: the first name's, not Lola Rose's changes")
check(db.profiles["Lola Rose"].mark == "green", "Lola Rose's kept as she left it")

local newer = io.open(ADDON_DIR .. "/Libs/AceDB-3.0-39/AceDB-3.0.lua", "rb")
if newer then newer:close() else
  out("(no newer AceDB in this edition: no DynamicCam, no XToLevel)"); out(""); out(fails .. " failure(s)"); return fails
end
out("== Lola Rose again, DynamicCam on: the newer AceDB, the same key, nothing moved")
ns = M.NewSession(ADDON_DIR, true, function(saved)
  S.surname = nil
  UnitGUID = guid
  saved.ClaraComboPointsDB.qol.dynamiccam = true
end)
db = ClaraWSTDB
check(select(2, LibStub:GetLibrary("AceDB-3.0")) == 39, "the newer AceDB")
check(ns.Id.AceKey() == "Lola Rose" and db.profileKeys["Lola Rose"] == "Lola Rose"
  and db.profiles["Lola Rose"].mark == "green", "her profile, green, under the same key")
check(db.profiles["Lola Rose - "] == nil and db.profileKeys["Lola Rose - "] == nil, "no other key made for her")

out("")
out(fails .. " failure(s)")
return fails
