-- Alts' profile export (AltSetup.lua): an addon's stored data (RestedXP's guides, megabytes) never kept with the
-- settings, so the export stays a short text the box shows and Ctrl+C copies; saved profiles holding it cleaned
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

local ns = {}
S.class = "DRUID"; S.locale = "enUS"; S.powerType = 3; S.energy = 100
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")
M.Frame(0.016)
local L = ns.L

-- this character's AceDB key (as AltSetup reads it: an AceDB loaded's own, else its whole name)
local keys = { [ns.Id.AceKey() or "?"] = true }
local AceDB = LibStub and LibStub("AceDB-3.0", true)
if AceDB and AceDB.db_registry then
  for db in pairs(AceDB.db_registry) do
    local k = db.claraFirstNameKey or (type(db.keys) == "table" and db.keys.char)
    if type(k) == "string" then keys[k] = true end
  end
end
local function Keys(profile) local t = {} for k in pairs(keys) do t[k] = profile end return t end

-- a guide addon: its shared profile holds its guides (2 MB in the player's game: 4000 steps here, about 400 KB)
local guides = {}
for i = 1, 4000 do
  guides["Guide " .. i] = { name = "Guide " .. i, steps = { "Go to the " .. i .. "th camp and talk to someone there", i, true } }
end
_G.BigGuideDB = { profileKeys = Keys("global"), profiles = { global = { guides = guides } } }
-- an ordinary addon's settings
_G.SmallSetDB = { profileKeys = Keys("Default"), profiles = { Default = { scale = 1.2, colors = { r = 1, g = .5 }, shown = true } } }

local t0 = os.clock()
local p = ns:SaveAltProfile("Par défaut")
check(p and p.ace.SmallSetDB and p.ace.SmallSetDB.data.scale == 1.2, "an addon's settings kept")
check(p and p.ace.BigGuideDB == nil, "an addon's stored data (its guides) left out")
local text = ns:ExportAltProfile("Par défaut")
check(text and text:sub(1, 6) == "CCPA1:" and #text < 20000, "the export: a short text (" .. tostring(text and #text) .. " letters)")
check(os.clock() - t0 < 2, "saved and exported at once (" .. string.format("%.2f", os.clock() - t0) .. " s)")
local ok, name = ns:ImportAltProfile(text)
check(ok and ns.sv.alts.profiles[name].ace.SmallSetDB.data.colors.g == .5, "imported back: the settings there")
if ok then ns.sv.alts.profiles[name] = nil; ns.sv.alts.default = "Par défaut" end

-- an addon's settings just under the limit kept, a bigger one left out
local mid = {}
for i = 1, 300 do mid["option" .. i] = "value" .. i end -- (about 6000 letters)
_G.MidDB = { profileKeys = Keys("Default"), profiles = { Default = mid } }
p = ns:SaveAltProfile("Par défaut")
check(p.ace.MidDB ~= nil, "an addon with 300 settings kept")

-- the export box: the text shown, selected for Ctrl+C
ns:ShowOptions(); M.Frame(0.016)
local w = _G.ClaraComboPointsOptions
local picker = w.altsPicker
M.Press(picker); M.Frame(0.016)
M.MenuPick('Export "Par défaut"...')
local box = w.altsText
local edit
local function Find(f)
  for _, c in ipairs({ f:GetChildren() }) do
    if c.GetObjectType and c:GetObjectType() == "EditBox" then edit = c return end
    Find(c)
  end
end
if box then Find(box) end
check(box and box:IsShown() and edit and edit:GetText() == ns:ExportAltProfile("Par défaut"), "the export box shows the text")

-- a profile saved before (the guides in it): cleaned at login, its settings kept
local sv = { alts = { profiles = { old = { cvars = { a = "1" }, bars = {}, ace = {
  BigGuideDB = { key = "global", data = { guides = guides } },
  SmallSetDB = { key = "Default", data = { scale = 1 } } } } }, done = {} } }
ns:InitAlts(sv)
local c = sv.alts.profiles.old
check(c and c.ace.BigGuideDB == nil and c.ace.SmallSetDB and c.ace.SmallSetDB.data.scale == 1,
  "a profile saved with the guides: cleaned at login, the settings kept")

out(fails == 0 and "ALL PASS" or (fails .. " failure(s)"))
