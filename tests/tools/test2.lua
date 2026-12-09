local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local ns = {}
S.class = "DEATHKNIGHT" -- not a class of World of Warcraft: Forever
-- fake LibSharedMedia with one extra font and one duplicate name
-- (a LibStub newer than the addon's own, so that it stays: the libraries register in it)
local lsm = { List = function() return { "Arial Narrow", "Expressway" } end,
              Fetch = function(_, _, n) return "Interface\\AddOns\\SharedMedia\\" .. n .. ".ttf" end }
LibStub = setmetatable({ minor = 99, libs = { ["LibSharedMedia-3.0"] = lsm }, minors = {} }, {
  __call = function(self, name, silent) return self.libs[name] end })
function LibStub:NewLibrary(major, minor)
  local old = self.libs[major]
  if old and (self.minors[major] or 0) >= minor then return nil end
  self.libs[major] = old or {}
  self.minors[major] = minor
  return self.libs[major], old and self.minors[major]
end
function LibStub:GetLibrary(major, silent) return self.libs[major] end
-- (the frames Clara's modules make, Modules\: each its own feature, listening to its own events; seen apart below. And
-- the target's and focus's threat box, UnitBoxes.lua, for every class: the threat events its own, with the game's
-- target frame)
local moduleFrames, madeIn = {}, {}
local createFrame = CreateFrame
CreateFrame = function(...)
  local f = createFrame(...)
  local src = debug.getinfo(2, "S").source
  madeIn[f] = src:gsub("^[@=]", "")
  if src:find("Modules\\", 1, true) then moduleFrames[f] = src:match("Modules\\([^\\]+)") end
  return f
end
local FEATURE_HOT = { ["UnitBoxes.lua"] = { UNIT_THREAT_LIST_UPDATE = true, UNIT_THREAT_SITUATION_UPDATE = true } }
M.LoadAddon(ADDON_DIR, ns)
CreateFrame = createFrame
ClaraComboPointsDB = { scale = "bad", colors = { cp1 = { r = "x" } }, outline = "WHAT", fontSize = 500 }
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN")
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end
check(not ns.hud:IsShown(), "HUD hidden for a class without a tab")
check(not M.eventFrames[ns.hud] , "no gameplay events registered")
M.Fire("PLAYER_ENTERING_WORLD", true, false) -- (the quiet chat at login waits for it, for every class)
-- What the features for every character listen to, none of them a combat event: the layer and
-- the instances (Layers.lua: a target, the mouseover, a loading screen), the Interact Key's icons
-- (InteractKey.lua: a key binding or a setting changed), quest progress on nameplates
-- (QuestPlates.lua: a nameplate shown or hidden, the quest log changed), UnitScan (UnitScan.lua: the
-- group's targets, the sightings heard), the screenshots (Screenshots.lua: a level, a boss fight, the zone)
FEATURE_EVENTS = { PLAYER_ENTERING_WORLD = true, PLAYER_TARGET_CHANGED = true, UPDATE_MOUSEOVER_UNIT = true,
  UPDATE_BINDINGS = true, CVAR_UPDATE = true, NAME_PLATE_UNIT_ADDED = true, NAME_PLATE_UNIT_REMOVED = true,
  QUEST_LOG_UPDATE = true, UNIT_TARGET = true, CHAT_MSG_CHANNEL = true, CHAT_MSG_ADDON = true, PLAYER_LEVEL_UP = true,
  ENCOUNTER_START = true, INSTANCE_ENCOUNTER_ENGAGE_UNIT = true, ENCOUNTER_END = true, ZONE_CHANGED_NEW_AREA = true }
-- (Clara's other modules listen to their own events: the chat, the mail, the friends, the loot... For a class without a
-- tab, what must stay quiet is the HUD and anything firing many times a second in a fight)
local HOT = { COMBAT_LOG_EVENT_UNFILTERED = true, UNIT_POWER_UPDATE = true, UNIT_POWER_FREQUENT = true, UNIT_MAXPOWER = true,
  UNIT_AURA = true, UNIT_HEALTH = true, UNIT_POWER_POINT_CHARGE = true, UPDATE_SHAPESHIFT_FORM = true, SPELL_UPDATE_COOLDOWN = true,
  SPELL_UPDATE_USABLE = true, ACTIONBAR_UPDATE_STATE = true, ACTIONBAR_UPDATE_COOLDOWN = true, ACTIONBAR_UPDATE_USABLE = true,
  UNIT_ATTACK_SPEED = true, UNIT_SPELLCAST_START = true, UNIT_SPELLCAST_STOP = true, UNIT_THREAT_LIST_UPDATE = true }
local hot, moduleHot = {}, {}
for f in pairs(M.eventFrames) do
  for e in pairs(f._events or {}) do
    local feature = FEATURE_HOT[madeIn[f] or ""]
    if HOT[e] and moduleFrames[f] then moduleHot[moduleFrames[f] .. " " .. e] = true
    elseif HOT[e] and feature and feature[e] then moduleHot[madeIn[f] .. " " .. e] = true
    elseif HOT[e] then hot[#hot + 1] = e end
  end
end
table.sort(hot)
local listed = {}
for k in pairs(moduleHot) do listed[#listed + 1] = k end
table.sort(listed)
out("  (Clara's modules and features listening to a fight for this class: " .. (#listed > 0 and table.concat(listed, ", ") or "none") .. ")")
check(#hot == 0 and not M.eventFrames[ns.hud], "the HUD idle once in the world, no event of a fight listened to (" .. table.concat(hot, ", ") .. ")")
check(ns.db.scale == 1 and ns.db.colors.cp1.r == 1 and ns.db.outline == "OUTLINE" and ns.db.fontSize == 17, "corrupt saved values repaired")
SlashCmdList.CLARACOMBOPOINTS("")
check(ClaraComboPointsOptions:IsShown(), "options still open on other classes")
local names = {}
for _, f in ipairs(ns:GetFonts()) do names[f.name] = (names[f.name] or 0) + 1 end
check(names["Expressway"] == 1 and names["Arial Narrow"] == 1, "LibSharedMedia fonts merged without duplicates")
out(string.format("\n%d failure(s)", fails))
return fails
