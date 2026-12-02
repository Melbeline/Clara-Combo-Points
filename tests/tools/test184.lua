-- Profession cooldowns: when each is ready again. Under the professions window's "Cooldown remaining: ..." (the recipe
-- shown), a gold line "Ready again: Thu 22:13"; in the Professions micro button's tooltip, after each time left, grey.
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
C_TradeSkillUI.GetAllRecipeIDs = function() return {} end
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
  function t:AddDoubleLine(l, r) self.lines[#self.lines + 1] = { l = l, r = r } end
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
GetCVar = function(k) if k == "timeMgrUseMilitaryTime" then return "0" end end
check(P.ReadyAt(tomorrow) == "tomorrow 3:12 AM", "the game's clock in 12 hours: " .. tostring(P.ReadyAt(tomorrow)))
GetCVar = nil

out("== the Professions micro button's tooltip")
local tip = Tip()
tip:SetOwner(ProfessionMicroButton)
P.AddTo(tip)
local line
for _, l in ipairs(tip.lines) do if l.l == "Mooncloth" then line = l end end
local want = P.ReadyAt(now + LEFT)
check(line and line.r and line.r:find(P.Format(LEFT), 1, true) == 1, "the time left first: " .. tostring(line and line.r))
check(line and want and line.r:find("|cff9d9d9d" .. want .. "|r", 1, true), "then when it is ready again, grey: " .. tostring(want))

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
