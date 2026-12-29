-- Profession cooldowns: when each is ready again. Under the professions window's "Cooldown remaining: ..." (the recipe
-- shown), a gold line "Ready again: Thu 22:13"; in the Professions micro button's tooltip, after each time left, grey,
-- colored by the timers (at first: orange from 12 hours left, yellow from 6, light yellow from 1).
-- On this computer's clock: today the hour alone, "tomorrow", a weekday within the week, else the date. The box off:
-- nothing added.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

GetBuildInfo = function() return "1.60.1", "70000", "Oct 1 2026", 16001 end
ClaraComboPointsDB = { qol = { lfgforever = false, whatstraining = false, doesitdie = false, enhancedraidframes = false, buyemall = false,
  leatrix = false, nodesight = false, wst = false, dynamiccam = false, dialogkey = false, xtolevel = false, minimapdrawer = false,
  classicui = false, tullarange = false, tooltipanchor = false } }
date = date or (os and os.date)
if not date then out("(no date in this Lua)"); out("0 failure(s)"); return end
M.now = 0
local now = time()
GetNormalizedRealmName = function() return "Forever" end
COOLDOWN_REMAINING = "Cooldown remaining:"
local names = { [18560] = "Mooncloth" }
local LEFT = 2 * 86400 + 3 * 3600
local spellCd = { [18560] = { M.now - (4 * 86400 - LEFT), 4 * 86400 } }
C_Spell.GetSpellName = function(id) return names[id] end
C_Spell.GetSpellCooldown = function(id) local c = spellCd[id] or { 0, 0 } return { startTime = c[1], duration = c[2] } end
S.knownSpells = { [18560] = true }
C_Item.GetItemCount = function() return 0 end
C_TradeSkillUI = C_TradeSkillUI or {}
C_TradeSkillUI.GetAllRecipeIDs = nil -- (WoW Forever has none: its window reads GetFilteredRecipeIDs)
C_TradeSkillUI.GetFilteredRecipeIDs = function() return {} end
local recipeLeft = 5 * 3600
C_TradeSkillUI.GetRecipeCooldown = function(id) if id == 18560 then return recipeLeft end end
ProfessionMicroButton = { HookScript = function() end, EvaluateTooltipVisibility = function() end }

local function Tip()
  local t = { lines = {} }
  function t:SetOwner(o) self.owner = o; self.lines = {} end
  function t:IsOwned(o) return self.owner == o end
  function t:IsShown() return true end
  function t:ClearLines() self.lines = {} end
  function t:AddLine(l) self.lines[#self.lines + 1] = { l = l } end
  function t:AddDoubleLine(l, r, lr, lg, lb, rr, rg, rb) self.lines[#self.lines + 1] = { l = l, r = r, lc = { lr, lg, lb }, rc = { rr, rg, rb } } end
  function t:Show() end
  return t
end
GameTooltip = Tip()

local ns = {}
S.class = "PRIEST"; S.locale = "enUS"; S.name = "Lia"
M.LoadAddon(ADDON_DIR, ns)
local P = ns.ProfCD
if not (P and P.ReadyAt) then out("(no profession cooldowns in this version)"); out(""); out("0 failure(s)"); return end
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD", true, false)
for _ = 1, 60 do if not (M.timers and #M.timers > 0) then break end M.RunTimer() end

out("== when: on this computer's clock")
M.cvars.timeMgrUseMilitaryTime = "1" -- (the game's clock in 24 hours; its default is 12)
local function hm(e) local t = date("*t", e) return ("%02d:%02d"):format(t.hour, t.min) end
local n = date("*t", now)
local midnight = now - (n.hour * 3600 + n.min * 60 + n.sec)
local today = midnight + 23 * 3600 + 59 * 60 -- (23:59 today)
if today > now then check(P.ReadyAt(today) == hm(today), "today: the hour alone, " .. tostring(P.ReadyAt(today))) end
local tomorrow = midnight + 86400 + 3 * 3600 + 12 * 60
check(P.ReadyAt(tomorrow) == "tomorrow 03:12", "tomorrow: " .. tostring(P.ReadyAt(tomorrow)))
local days = { "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat" }
local three = midnight + 3 * 86400 + 22 * 3600 + 13 * 60
check(P.ReadyAt(three) == days[date("*t", three).wday] .. " 22:13", "within the week: its weekday, " .. tostring(P.ReadyAt(three)))
local far = midnight + 9 * 86400 + 60
local ft = date("*t", far)
check(P.ReadyAt(far) == ("%d/%d 00:01"):format(ft.month, ft.day), "later: its date, " .. tostring(P.ReadyAt(far)))
check(P.ReadyAt(now - 5) == nil and P.ReadyAt(nil) == nil, "ready already: nothing")
M.cvars.timeMgrUseMilitaryTime = "0"
check(P.ReadyAt(tomorrow) == "tomorrow 3:12 AM", "the game's clock in 12 hours: " .. tostring(P.ReadyAt(tomorrow)))
M.cvars.timeMgrUseMilitaryTime = "1"

out("== the Professions micro button's tooltip")
ns:SetProfCooldownsAll(false) -- (this character's lines alone, as Shift not held: the colors tested)
local tip = Tip()
tip:SetOwner(ProfessionMicroButton)
P.AddTo(tip)
local line
for _, l in ipairs(tip.lines) do if l.l == "Mooncloth" then line = l end end
local want = P.ReadyAt(now + LEFT)
check(line and line.r and line.r:find(P.Format(LEFT), 1, true) == 1, "the time left first: " .. tostring(line and line.r))
-- (the whole line in the color: the cooldown, the time left, the ready time)
local function Is(c, hex)
  if type(c) ~= "table" then return false end
  local r, g, b = tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
  return math.abs(c[1] - r) < 0.01 and math.abs(c[2] - g) < 0.01 and math.abs(c[3] - b) < 0.01
end
check(line and want and line.r:find(want, 1, true) and not line.r:find("|c", 1, true) and Is(line.rc, "9d9d9d") and Is(line.lc, "9d9d9d"),
  "then when it is ready again; the whole line grey (over every timer): " .. tostring(want))
-- the colors by the timers (Clara's page): at first 12 hours orange, 6 hours yellow, 1 hour light yellow
local function Shown(left)
  spellCd[18560] = { M.now - (4 * 86400 - left), 4 * 86400 }
  P.Scan()
  local t = Tip()
  t:SetOwner(ProfessionMicroButton)
  P.AddTo(t)
  for _, l in ipairs(t.lines) do if l.l == "Mooncloth" then return l.r, P.ReadyAt(now + left), l end end
end
local r, w, ln = Shown(12 * 3600 + 60)
check(r and w and r:find(w, 1, true) and Is(ln.rc, "9d9d9d") and Is(ln.lc, "9d9d9d"), "the defaults: 12 hours and 1 minute left: grey: " .. tostring(r))
r, w, ln = Shown(12 * 3600)
check(r and w and r:find(w, 1, true) and Is(ln.rc, "ff8040") and Is(ln.lc, "ff8040"), "12 hours: orange: " .. tostring(r))
r, w, ln = Shown(6 * 3600)
check(r and w and r:find(w, 1, true) and Is(ln.rc, "ffff00") and Is(ln.lc, "ffff00"), "6 hours: yellow: " .. tostring(r))
r, w, ln = Shown(59 * 60)
check(r and w and r:find(w, 1, true) and Is(ln.rc, "f2e6b3") and Is(ln.lc, "f2e6b3"), "59 minutes: light yellow: " .. tostring(r))
-- the player's own timers: 6 hours orange, 2 hours yellow
ns.ProfCD.SetTimers({ { s = 2 * 3600, c = "ffff00", u = "h" }, { s = 6 * 3600, c = "FF8040", u = "h" } })
r, w, ln = Shown(6 * 3600 + 60)
check(r and w and r:find(w, 1, true) and Is(ln.rc, "9d9d9d") and Is(ln.lc, "9d9d9d"), "6 hours and 1 minute left: still grey: " .. tostring(r))
r, w, ln = Shown(5 * 3600 + 9 * 60)
check(r and w and r:find(w, 1, true) and Is(ln.rc, "ff8040") and Is(ln.lc, "ff8040"), "under 6 hours: orange: " .. tostring(r))
r, w, ln = Shown(6 * 3600 - 1)
check(r and w and r:find(w, 1, true) and Is(ln.rc, "ff8040") and Is(ln.lc, "ff8040"), "6 hours less a second: orange")
r, w, ln = Shown(2 * 3600 + 60)
check(r and w and r:find(w, 1, true) and Is(ln.rc, "ff8040") and Is(ln.lc, "ff8040"), "2 hours and 1 minute: still orange")
r, w, ln = Shown(2 * 3600)
check(r and w and r:find(w, 1, true) and Is(ln.rc, "ffff00") and Is(ln.lc, "ffff00"), "2 hours exactly: yellow: " .. tostring(r))
r, w, ln = Shown(1 * 3600 + 50 * 60)
check(r and w and r:find(w, 1, true) and Is(ln.rc, "ffff00") and Is(ln.lc, "ffff00"), "1 hour 50: yellow: " .. tostring(r))
check(P.AtColor(10 * 3600) == "ff9d9d9d" and P.AtColor(3 * 3600) == "ffff8040" and P.AtColor(600) == "ffffff00", "the colors by the time left")
ns.ProfCD.SetTimers({})
check(P.AtColor(600) == "ff9d9d9d", "every timer deleted: grey")
ns.sv.profCdTimers = nil
spellCd[18560] = { M.now - (4 * 86400 - LEFT), 4 * 86400 }
P.Scan()

out("== the professions window: under the game's cooldown line")
local form = CreateFrame("Frame")
form.Cooldown = form:CreateFontString(nil, "ARTWORK", "GameFontRedSmall")
form.MinimizedCooldown = form:CreateFontString(nil, "ARTWORK", "GameFontRedSmall")
function form:GetRecipeInfo() return { recipeID = 18560, name = "Mooncloth" } end
ProfessionsFrame = { CraftingPage = { SchematicForm = form } }
M.Fire("ADDON_LOADED", "Blizzard_Professions")
form.Cooldown:SetText("Cooldown remaining: 5 Hr")
local text = form.Cooldown:GetText()
local at = P.ReadyAt(now + recipeLeft)
check(text == "Cooldown remaining: 5 Hr\n|cffffd100Ready again: " .. tostring(at) .. "|r", "a gold line under it: " .. tostring(text))
form.MinimizedCooldown:SetText("Cooldown remaining: 5 Hr")
check(form.MinimizedCooldown:GetText():find("Ready again", 1, true) ~= nil, "the window minimized: the same")
form.Cooldown:SetText("Requires Tailoring (250)")
check(form.Cooldown:GetText() == "Requires Tailoring (250)", "another text: left as it is")
recipeLeft = nil
form.Cooldown:SetText("Cooldown remaining: 5 Hr")
check(form.Cooldown:GetText() == "Cooldown remaining: 5 Hr", "no cooldown told by the game: nothing added")
recipeLeft = 3600
ns:SetProfCooldowns(false)
form.Cooldown:SetText("Cooldown remaining: 1 Hr")
check(form.Cooldown:GetText() == "Cooldown remaining: 1 Hr", "the box off: nothing added")

out("")
out(fails .. " failure(s)")
