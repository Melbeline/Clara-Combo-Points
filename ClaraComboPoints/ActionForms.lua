local C_Timer = ClaraTimerProxy or C_Timer; -- Clara Combo Points - on the game's own action bars, a spell that needs a form, a stance or stealth (Enrage: Bear
-- Form; Revenge: Defensive Stance; Ambush: Stealth; Pounce: Cat Form, then Prowl) takes what it needs first, as the
-- HUD's icons do (Clicks.lua: the same reading of what a spell needs, from its tooltip): a press casts the form, the
-- next one the spell (one press, one action: the game's rule). When all is there, the button is the game's own as it
-- was (its action, its rank): one press.
-- How: the game's action buttons are secure, and an addon may change them only out of combat or from a secure
-- snippet. A secure header of Clara's holds, for each action slot, its spell's condition (read out of combat), and the
-- game's own state driver runs its snippet again at each change of form, stealth or bar page, in combat too: the
-- snippet gives each button the game's "macro" type with the cast of what is missing ("/cast Bear Form"), or back its
-- "action" type. Nothing of the game's is called or hooked; a button another addon changed is left alone.
-- A box on Clara's page (on by default).

local _, ns = ...

local BARS = { "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton", "MultiBarRightButton",
  "MultiBarLeftButton", "MultiBar5Button", "MultiBar6Button", "MultiBar7Button" }
local SLOTS = 180          -- the action slots of 15 pages of 12
local RECHECK, RECHECK_FOR = 5, 60 -- after the login, the slots read again this often, this long (tooltips not there yet)

local header
local buttons, conds = {}, {}
local pending, readAt, firstReadAt = false, nil, nil

function ns:FormFirstBars() return not self.sv or self.sv.formFirstBars ~= false end

-- Each button: its slot now (the main bar's from the page the game shows it at, as the game's CalculateAction does;
-- the other bars' fixed), its spell's condition, the button set to match. Only a button of the game's "action" type
-- is changed, or one changed here before.
local REFRESH = [[
  local on = self:GetAttribute("on")
  local page = GetActionBarPage() or 1
  for i = 1, self:GetAttribute("count") or 0 do
    local b = self:GetFrameRef("b" .. i)
    if b then
      local slot = self:GetAttribute("slot" .. i) or ((page - 1) * 12 + b:GetID())
      local cond = on and self:GetAttribute("c" .. slot)
      local r = cond and SecureCmdOptionParse(cond)
      local mine = b:GetAttribute("clara-form")
      local kind = b:GetAttribute("type")
      if r and r ~= "" and r ~= "action" and (kind == "action" or mine) then
        if b:GetAttribute("macrotext") ~= r then b:SetAttribute("macrotext", r) end
        if kind ~= "macro" then b:SetAttribute("type", "macro") end
        if not mine then b:SetAttribute("clara-form", true) end
      elseif mine then
        b:SetAttribute("type", "action")
        b:SetAttribute("macrotext", nil)
        b:SetAttribute("clara-form", nil)
      end
    end
  end
]]
ns.ActionFormsSnippet = REFRESH

-- The slot of a bar other than the main one: the game's own count (CalculateAction), else its bar's page ("actionpage",
-- on the button or a parent: the game's buttons sit in a container on their bar).
local function FixedSlot(b)
  if b.CalculateAction then
    local ok, slot = pcall(b.CalculateAction, b)
    if ok and type(slot) == "number" and slot > 0 then return slot end
  end
  local id = b.GetID and b:GetID()
  local f = b
  for _ = 1, 4 do
    local page = f and f.GetAttribute and f:GetAttribute("actionpage")
    if type(page) == "number" and type(id) == "number" and id > 0 then return id + (page - 1) * 12 end
    f = f and f.GetParent and f:GetParent()
  end
end

local function Make()
  if header then return header end
  if InCombatLockdown() or not RegisterStateDriver then return end
  header = CreateFrame("Frame", "ClaraActionFormsHeader", UIParent, "SecureHandlerStateTemplate")
  local n = 0
  for _, prefix in ipairs(BARS) do
    for i = 1, 12 do
      local b = _G[prefix .. i]
      if type(b) == "table" and b.GetAttribute then
        n = n + 1
        buttons[n] = b
        header:SetFrameRef("b" .. n, b)
        if prefix ~= "ActionButton" then header:SetAttribute("slot" .. n, FixedSlot(b)) end
      end
    end
  end
  header:SetAttribute("count", n)
  for _, state in ipairs({ "form", "stealth", "page", "refresh" }) do header:SetAttribute("_onstate-" .. state, REFRESH) end
  local forms = {}
  for i = 1, 10 do forms[#forms + 1] = ("[form:%d]%d"):format(i, i) end
  RegisterStateDriver(header, "form", table.concat(forms, ";") .. ";0")
  RegisterStateDriver(header, "stealth", "[stealth]1;0")
  RegisterStateDriver(header, "page", "[possessbar]x;[overridebar]o;[vehicleui]v;[bonusbar:1]b1;[bonusbar:2]b2;"
    .. "[bonusbar:3]b3;[bonusbar:4]b4;[bonusbar:5]b5;[bar:2]2;[bar:3]3;[bar:4]4;[bar:5]5;[bar:6]6;1")
  return header
end

-- Each slot's condition read again (out of combat), then the buttons set by the header's snippet.
local function Read()
  if not Make() then pending = true return end
  if InCombatLockdown() then pending = true return end
  pending = false
  readAt = GetTime()
  firstReadAt = firstReadAt or readAt
  local on = ns:FormFirstBars()
  local bar = on and ns.FormStanceBar and ns.FormStanceBar()
  for slot = 1, SLOTS do
    local cond
    if bar and GetActionInfo then
      local kind, id = GetActionInfo(slot)
      if kind == "spell" and type(id) == "number" then cond = ns:FormCondition(id, bar) end
    end
    if conds[slot] ~= cond then
      header:SetAttribute("c" .. slot, cond)
      conds[slot] = cond
    end
  end
  header:SetAttribute("on", on or nil)
  header:SetAttribute("state-refresh", (header:GetAttribute("state-refresh") or 0) + 1)
end
ns.ActionFormsRead = Read

-- A read asked for in a moment (a dragged spell gives several slot changes at once).
local soon = false
local function Soon()
  if soon then return end
  soon = true
  C_Timer.After(.2, function() soon = false; Read() end)
end

function ns:SetFormFirstBars(on)
  if on then self.sv.formFirstBars = nil else self.sv.formFirstBars = false end
  Read()
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event)
  if event == "PLAYER_LOGIN" then
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ACTIONBAR_SLOT_CHANGED", "SPELLS_CHANGED", "PLAYER_REGEN_ENABLED" }) do
      self:RegisterEvent(e)
    end
    pcall(self.RegisterEvent, self, "UPDATE_SHAPESHIFT_FORMS")
    Read()
    -- (just after the login the game may not give the spells' tooltips yet: read again for a minute)
    local t = C_Timer.NewTicker and C_Timer.NewTicker(RECHECK, function(ticker)
      if firstReadAt and GetTime() - firstReadAt >= RECHECK_FOR then return ticker:Cancel() end
      if not InCombatLockdown() then Read() end
    end)
    return
  end
  if event == "PLAYER_REGEN_ENABLED" then
    if pending then Read() end
    return
  end
  if event == "SPELLS_CHANGED" or event == "UPDATE_SHAPESHIFT_FORMS" then
    if ns.FormForget then ns:FormForget() end
  end
  Soon()
end)

-- For /cl souris.
function ns:ActionFormsReport()
  local slots, list = 0, {}
  for slot = 1, SLOTS do
    local cond = conds[slot]
    if cond then
      slots = slots + 1
      if #list < 4 then
        local _, id = GetActionInfo(slot)
        local name = type(id) == "number" and C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
        list[#list + 1] = ("%d %s: %s"):format(slot, tostring(name or id), cond)
      end
    end
  end
  local changed = {}
  for _, b in ipairs(buttons) do
    if b:GetAttribute("clara-form") then changed[#changed + 1] = (b:GetName() or "?") .. " " .. tostring(b:GetAttribute("macrotext")) end
  end
  return ("form first on the game's bars: %s, buttons %d, slots that need a form %d%s; changed now %d%s%s"):format(
    self:FormFirstBars() and "on" or "off", #buttons, slots, #list > 0 and (" (" .. table.concat(list, " | ") .. ")") or "",
    #changed, #changed > 0 and (" (" .. table.concat(changed, " | ") .. ")") or "", pending and "; waiting for the end of the fight" or "")
end
