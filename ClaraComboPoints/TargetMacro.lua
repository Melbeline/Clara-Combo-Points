local C_Timer = ClaraTimerProxy or C_Timer; local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - the target's name into a macro, and following it, by a double click on the target frame.
-- On its name: the macro "ClaraTarget" (made the first time, the account's: "/tm 8" then "/tar <name>"): its "/tar"
-- (or "/target") line takes the name, every other line of the macro (a "/cast" added by the player...) left as it is.
-- A double left click writes the whole name ("Hatefury Felsworn"); a double middle click, its first word only
-- ("Hatefury"). On its portrait: a double left click follows the target (no macro: the target frame's own click runs
-- "/follow", as the game's menu Follow; out of a fight); Shift + double left click, its first word goes in the macro
-- "ClaraFollow" (its "/follow" line, made the first time: "/follow <name>"); Shift + double right click, its whole
-- name. The two spots never share a point: where the name's and the portrait's overlap, a double click does nothing.
-- A player's whole name is "First Surname", as the game's own menu gives it: written so, always (the "first word"
-- clicks too: a first name alone could be anyone); the first word is for creatures only.
-- The game lets no addon change a macro in a fight: written as the fight ends, a line says so. A macro's icon is
-- chosen once, as it is made: one the player picks later stays. A "/tm8" line (the first versions made it so: the
-- game reads no such command) mended to "/tm 8". A box on Clara's page for each spot (on by default); another says in
-- the chat what went in a macro (off by default).

local ADDON, ns = ...
local L = ns.L

local ICON = 134400 -- (the question mark, a file number as the game's own macro window gives: the first spell's icon)
local DOUBLE = 0.5 -- seconds: two clicks this close, a double one
local MAX_BODY = 255

local issecret = issecretvalue or function() return false end

function ns:TargetMacro() return not (self.sv and self.sv.targetMacro == false) end
function ns:SetTargetMacro(on)
  if not self.sv then return end
  if on then self.sv.targetMacro = nil else self.sv.targetMacro = false end
end
function ns:FollowClick() return not (self.sv and self.sv.followClick == false) end
function ns:SetFollowClick(on)
  if not self.sv then return end
  if on then self.sv.followClick = nil else self.sv.followClick = false end
end
function ns:TargetMacroSay() return not (self.sv and self.sv.targetMacroSay == false) end -- (on by default)
function ns:SetTargetMacroSay(on)
  if self.sv then
    if on then self.sv.targetMacroSay = nil else self.sv.targetMacroSay = false end
  end
end

local function Say(text)
  if DEFAULT_CHAT_FRAME and text then DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99Clara|r: " .. text) end
end

-- The two macros: their name, the line the name goes in, the lines that are that line, the lines it goes after
local TARGET = {
  name = "ClaraTarget", verb = "/tar", first = "/tm 8\n/tar ",
  is = { "^%s*/tar%s", "^%s*/tar$", "^%s*/target%s" },
  after = { "^%s*/tm%s*%d", "^%s*/targetmarker" },
}
local FOLLOW = {
  name = "ClaraFollow", verb = "/follow", first = "/follow ",
  is = { "^%s*/follow%s", "^%s*/follow$", "^%s*/fol%s", "^%s*/f%s", "^%s*/f$" },
  after = {},
}

local function Matches(low, patterns)
  for _, p in ipairs(patterns) do if low:match(p) then return true end end
  return false
end

-- The macro's text with its line set to the name (the first such line; none: one after a line it goes after, else first)
local function Body(old, name, macro)
  macro = macro or TARGET
  local line = macro.verb .. " " .. name
  local lines, done = {}, false
  for l in ((old or "") .. "\n"):gmatch("(.-)\r?\n") do
    l = l:gsub("^(%s*/[tT][mM])(%d+%s*)$", "%1 %2") -- ("/tm8": "/tm 8")
    if not done and Matches(l:lower(), macro.is) then l, done = line, true end
    lines[#lines + 1] = l
  end
  while #lines > 0 and lines[#lines] == "" do table.remove(lines) end
  if not done then
    local at = 1
    for i, l in ipairs(lines) do
      if Matches(l:lower(), macro.after) then at = i + 1 break end
    end
    table.insert(lines, at, line)
  end
  return table.concat(lines, "\n")
end
ns.TargetMacroBody = Body -- (for its test)

-- What happened last, for /cl souris
local seen = { button = 0, event = 0 }
local lastWhat, followWhat, blocked = "nothing yet", "nothing yet", nil

-- The macro's text now (nil: no macro of that name)
local function Current(macro)
  local index = GetMacroIndexByName and GetMacroIndexByName(macro.name)
  if type(index) ~= "number" or index <= 0 then return nil, index end
  local _, _, body = GetMacroInfo(index)
  return body, index
end

-- Written in the macro (made the first time); false and why when it cannot be
local function Write(macro, name)
  if not (GetMacroIndexByName and EditMacro and CreateMacro) then return false, "no macro functions" end
  local old, index = Current(macro)
  if old then
    local body = Body(old, name, macro)
    if #body > MAX_BODY then return false, L.TM_TOO_LONG:format(macro.name) end
    EditMacro(index, nil, nil, body) -- (its name and icon left as they are, as the game's own macro window does)
    return true
  end
  local body = macro.first .. name
  local account, character = GetNumMacros()
  local maxAccount, maxCharacter = tonumber(MAX_ACCOUNT_MACROS) or 120, tonumber(MAX_CHARACTER_MACROS) or 18
  account, character = tonumber(account) or 0, tonumber(character) or 0
  if account < maxAccount then
    CreateMacro(macro.name, ICON, body, false)
  elseif character < maxCharacter then
    CreateMacro(macro.name, ICON, body, true)
  else
    return false, L.TM_FULL:format(macro.name)
  end
  return true
end

-- Is its line with the name in the macro now?
local function Kept(macro, name)
  local body = Current(macro)
  return type(body) == "string" and (body .. "\n"):find(macro.verb .. " " .. name .. "\n", 1, true) ~= nil
end

local function Note(macro, text)
  if macro == FOLLOW then followWhat = text else lastWhat = text end
end

local function Apply(macro, name, loud)
  local line = macro.verb .. " " .. name
  if InCombatLockdown and InCombatLockdown() then
    macro.pending = name
    Note(macro, "in a fight: " .. name .. " waits for its end")
    Say(L.TM_AFTER_FIGHT:format(line, macro.name))
    return
  end
  local ok, done, why = pcall(Write, macro, name)
  if not ok then
    Note(macro, "error: " .. tostring(done))
    Say(L.TM_ERROR:format(macro.name, tostring(done)))
    return
  end
  if not done then
    Note(macro, "not written: " .. tostring(why))
    if why then Say(why) end
    return
  end
  if Kept(macro, name) then
    Note(macro, "written: " .. name)
    if loud or ns:TargetMacroSay() then Say(L.TM_WRITTEN:format(macro.name, line)) end
    return
  end
  -- (not there at once: looked at again a moment later, the game's answer may come late)
  Note(macro, "written, not in the macro yet: " .. name)
  local function Again()
    if Kept(macro, name) then
      Note(macro, "written (late): " .. name)
      if loud or ns:TargetMacroSay() then Say(L.TM_WRITTEN:format(macro.name, line)) end
    else
      local body = Current(macro)
      Note(macro, "not kept by the game: " .. name .. (blocked and (", blocked: " .. blocked) or "")
        .. ", the macro now: " .. (body and body:gsub("\n", " | ") or "none"))
      Say(L.TM_NOT_KEPT:format(macro.name))
    end
  end
  if C_Timer and C_Timer.After then C_Timer.After(0.5, Again) else Again() end
end

-- The target's whole name, as the game's own menu gives it ("First Surname" for a player, the creature's name), or nil
-- (said when the game hides it)
local function IsPlayer()
  local ok, player = pcall(function() return UnitIsPlayer and UnitIsPlayer("target") end)
  return ok and not issecret(player) and player == true
end

-- The target's name: a player's whole name ("First Surname", Identity.lua: never its first name alone; nil while not
-- known), a creature's as the game gives it
local function Whole()
  if IsPlayer() then
    local _, _, whole = ns.Id.OfUnit("target")
    return whole
  end
  local ok, name = pcall(ns.FullName, ns, "target")
  if ok and type(name) == "string" and not issecret(name) and name ~= "" then return name end
  name = UnitName and UnitName("target")
  return name
end

-- Its first word (a creature's: "Hatefury"); a player's whole name all the same
local function FirstWord(name)
  if IsPlayer() then return name end
  return name:match("^(%S+)") or name
end

local function TargetName(macro)
  local name = Whole()
  if issecret(name) then
    Note(macro, "the target's name hidden by the game (secret)")
    Say(L.TM_SECRET:format(macro.name))
    return nil
  end
  if type(name) ~= "string" or name == "" then Note(macro, "no target name") return nil end
  return name
end

-- A double click: two releases of one button close together. One release can be seen twice (the button of ours over
-- the spot, and the game's own event for every release): counted once.
local function Clicks()
  local c = { last = nil, lastAt = 0 }
  -- true on the second release of a double click
  function c.Double(button, from, buttons)
    local now = GetTime()
    if now == c.doneAt and button == c.doneButton then return false end
    c.doneAt, c.doneButton = now, button
    seen[from or "button"] = (seen[from or "button"] or 0) + 1
    if not buttons[button] then c.last = nil return false end
    if button ~= c.last or now - c.lastAt > DOUBLE then
      c.last, c.lastAt = button, now
      return false, true
    end
    c.last = nil
    return true
  end
  return c
end

-- On the name: the whole name (left), its first word (middle)
local nameClicks = Clicks()
local NAME_BUTTONS = { LeftButton = true, MiddleButton = true }
local function OnUp(_, button, from)
  if not ns:TargetMacro() then return end
  local double, first = nameClicks.Double(button, from, NAME_BUTTONS)
  if first then lastWhat = "one " .. tostring(button) .. " release, waiting for the second" end
  if not double then return end
  local name = TargetName(TARGET)
  if not name then return end
  if button == "MiddleButton" then name = FirstWord(name) end
  Apply(TARGET, name)
end
ns.TargetMacroClick = OnUp -- (for its test)

-- The follow: the game refuses it to an addon (FollowUnit from one is blocked), not to the target frame's own click. So
-- after a first plain left click on the portrait, for half a second the frame's next plain left click runs "/follow"
-- (its "type1" a macro), as the game's menu Follow; then the frame as it was (what another addon put there, Clique's,
-- given back). The game lets no frame of its change in a fight: none then (undone as one starts).
-- (Luna's target frame too, when it runs: Glue.lua hooks it; armed is the frame armed, or false)
local armed, armGen, saved = false, 0, nil
local function Disarm()
  if not armed then return end
  if InCombatLockdown and InCombatLockdown() then return end
  local f = armed
  armed = false
  if type(f) == "table" and f.SetAttribute then
    f:SetAttribute("type1", saved and saved.type or nil)
    f:SetAttribute("macrotext1", saved and saved.text or nil)
  end
  saved = nil
end
local function Arm(f)
  if not ns:FollowClick() then return end
  if InCombatLockdown and InCombatLockdown() then followWhat = "in a fight: the target frame can't be changed" return end
  f = f or _G.TargetFrame
  if not (type(f) == "table" and f.SetAttribute and f.GetAttribute) then return end
  if armed and armed ~= f then Disarm() end
  if armed ~= f then saved = { type = f:GetAttribute("type1"), text = f:GetAttribute("macrotext1") } end
  armed = f
  armGen = armGen + 1
  local gen = armGen
  f:SetAttribute("type1", "macro")
  f:SetAttribute("macrotext1", "/follow")
  local function Later() if gen == armGen then Disarm() end end
  if C_Timer and C_Timer.After then C_Timer.After(DOUBLE, Later) end
end
ns.TargetFollowArmed = function() return armed ~= false end -- (for its test)

-- On the portrait: a plain double left click follows it (the frame's own click, armed by the first); Shift + double
-- left click: its first word in ClaraFollow; Shift + double right click: its whole name
local portraitClicks = Clicks()
local PORTRAIT_BUTTONS = { LeftButton = true, RightButton = true }
local function OnPortraitUp(frame, button, from)
  if not ns:FollowClick() then return end
  local shift = IsShiftKeyDown and IsShiftKeyDown() and true or false
  local double, first = portraitClicks.Double(button, from, PORTRAIT_BUTTONS)
  if first then
    followWhat = "one " .. tostring(button) .. " release, waiting for the second"
    -- (armed on the next frame: this release's own click, its target, done first)
    if button == "LeftButton" and not shift and not (IsControlKeyDown and IsControlKeyDown()) and not (IsAltKeyDown and IsAltKeyDown()) then
      if C_Timer and C_Timer.After then C_Timer.After(0, function() Arm(frame) end) else Arm(frame) end
    end
  end
  if not double then return end
  if shift then
    local name = TargetName(FOLLOW)
    if not name then return end
    if button == "LeftButton" then name = FirstWord(name) end
    Apply(FOLLOW, name)
    return
  end
  if button == "LeftButton" then
    followWhat = armed and armed == (frame or _G.TargetFrame) and "followed (the target frame's own click: /follow)" or "not followed: the frame was not ready (" .. tostring(followWhat) .. ")"
  end
end
ns.FollowClickUp = OnPortraitUp -- (for its test)

-- Luna's target frame (Glue.lua, when Luna runs): its own releases, anywhere on it, as the portrait's (the game's
-- target frame hidden then, so the game's event finds neither spot)
local lunaTarget = setmetatable({}, { __mode = "k" })
function ns.HookTargetFollow(frame)
  if type(frame) ~= "table" or lunaTarget[frame] or not frame.HookScript then return end
  lunaTarget[frame] = true
  frame:HookScript("OnMouseUp", function(self, button) OnPortraitUp(self, button, "button") end)
end

-- The game's raid and party frames (CompactUnitFrame): Shift + double left click on a member follows them; on another
-- member, the follow goes to them. As the portrait (FollowUnit refused to an addon): a first Shift + left click on a
-- member's frame makes, from the next frame and for half a second, that frame's next Shift + left click run
-- "/follow <its unit>" (its "shift-type1" a macro); then the frame as it was (another addon's Shift + left click
-- given back). A player of the group only: not the player, not a pet. Out of a fight (the game lets no frame of its
-- change in one: none then, undone as one starts). A box on Clara's page (on by default).
function ns:RaidFollow() return not (self.sv and self.sv.raidFollow == false) end
function ns:SetRaidFollow(on)
  if not self.sv then return end
  if on then self.sv.raidFollow = nil else self.sv.raidFollow = false end
end

local raidArmed, raidGen, raidSaved, raidWhat = nil, 0, nil, "nothing yet"
local function RaidDisarm()
  local f = raidArmed
  if not f then return end
  if InCombatLockdown and InCombatLockdown() then return end
  raidArmed = nil
  f:SetAttribute("shift-type1", raidSaved and raidSaved.type or nil)
  f:SetAttribute("shift-macrotext1", raidSaved and raidSaved.text or nil)
  raidSaved = nil
end

-- The member a frame shows, to follow: its unit ("party2", "raid7"), or nil (the player, a pet, no one, unknown)
local function MemberOf(frame)
  local ok, unit = pcall(function() return frame:GetAttribute("unit") or frame.unit end)
  if not ok or type(unit) ~= "string" or issecret(unit) then return nil end
  if not (unit:match("^party%d+$") or unit:match("^raid%d+$")) then return nil end
  local okP, player, me = pcall(function() return UnitIsPlayer(unit), UnitIsUnit(unit, "player") end)
  if not okP or issecret(player) or issecret(me) or player ~= true or me then return nil end
  return unit
end

local function RaidArm(frame)
  if not ns:RaidFollow() then return end
  if InCombatLockdown and InCombatLockdown() then raidWhat = "in a fight: the frame can't be changed" return end
  local unit = MemberOf(frame)
  if not unit then raidWhat = "not a member to follow (the player, a pet, no one)" return end
  if raidArmed and raidArmed ~= frame then RaidDisarm() end
  if raidArmed ~= frame then
    raidSaved = { type = frame:GetAttribute("shift-type1"), text = frame:GetAttribute("shift-macrotext1") }
  end
  raidArmed = frame
  raidGen = raidGen + 1
  local gen = raidGen
  frame:SetAttribute("shift-type1", "macro")
  frame:SetAttribute("shift-macrotext1", "/follow " .. unit)
  raidWhat = "armed: " .. unit
  local function Later() if gen == raidGen then RaidDisarm() end end
  if C_Timer and C_Timer.After then C_Timer.After(DOUBLE, Later) end
end
ns.RaidFollowArmed = function() return raidArmed end -- (for its test)

-- A release on a member's frame: the first Shift + left one arms it (on the next frame: this release's own click done
-- first); the second on the same frame, half a second at most after, is the follow (the frame's own click)
local raidLast, raidLastAt = nil, 0
local function OnRaidUp(frame, button)
  if not ns:RaidFollow() then return end
  local shift = IsShiftKeyDown and IsShiftKeyDown() and true or false
  local other = (IsControlKeyDown and IsControlKeyDown()) or (IsAltKeyDown and IsAltKeyDown())
  if button ~= "LeftButton" or not shift or other then raidLast = nil return end
  local now = GetTime()
  if raidLast == frame and now - raidLastAt <= DOUBLE then
    raidLast = nil
    raidWhat = raidArmed == frame and ("followed (the frame's own click: /follow " .. tostring(MemberOf(frame)) .. ")")
      or ("not followed: the frame was not ready (" .. tostring(raidWhat) .. ")")
    return
  end
  raidLast, raidLastAt = frame, now
  raidWhat = "one Shift + left release, waiting for the second"
  if C_Timer and C_Timer.After then C_Timer.After(0, function() RaidArm(frame) end) else RaidArm(frame) end
end

-- The frames: the game's party and raid ones (by name: "CompactPartyFrameMember2", "CompactRaidFrame7",
-- "CompactRaidGroup1Member3"; and the party frames when not raid-style, PartyFrame.MemberFrame1-4), hooked once each
-- as the game gives them a unit, or as they are looked for; none of the arena's, no name plate. Not in a fight
-- (hooked as it ends).
local raidHooked, raidNot = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
local raidLater = false
local function HookRaid(frame, known)
  if type(frame) ~= "table" or raidHooked[frame] or raidNot[frame] then return end
  local ok, name = pcall(function() return frame:GetName() end)
  local named = ok and type(name) == "string" and not issecret(name) and name:match("^Compact") and not name:match("^CompactArena")
  if not (known or named) or not (frame.HookScript and frame.SetAttribute and frame.GetAttribute) then
    raidNot[frame] = true
    return
  end
  if InCombatLockdown and InCombatLockdown() then raidLater = true return end
  raidHooked[frame] = true
  frame:HookScript("OnMouseUp", OnRaidUp)
end
-- Another addon's party and raid frames (Luna's: Glue.lua), its own unit buttons: hooked the same way
function ns.HookRaidFollow(frame) HookRaid(frame, true) end
ns.RaidFollowHooked = function(frame) return raidHooked[frame] == true end -- (for its test)
local function ScanRaid()
  for i = 1, 5 do HookRaid(_G["CompactPartyFrameMember" .. i]) end
  for i = 1, 40 do HookRaid(_G["CompactRaidFrame" .. i]) end
  for g = 1, 8 do for i = 1, 5 do HookRaid(_G["CompactRaidGroup" .. g .. "Member" .. i]) end end
  local party = _G.PartyFrame
  if type(party) == "table" then for i = 1, 4 do HookRaid(party["MemberFrame" .. i], true) end end
end
if type(CompactUnitFrame_SetUnit) == "function" and hooksecurefunc then
  hooksecurefunc("CompactUnitFrame_SetUnit", function(frame) HookRaid(frame) end)
end

local raidEvents = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "GROUP_ROSTER_UPDATE", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do
  raidEvents:RegisterEvent(e)
end
raidEvents:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_REGEN_DISABLED" then RaidDisarm() return end -- (the last moment the game lets it)
  if event == "PLAYER_REGEN_ENABLED" then RaidDisarm() end
  if InCombatLockdown and InCombatLockdown() then raidLater = true return end
  raidLater = false
  ScanRaid()
end)

local function RaidReport()
  local n = 0
  for _ in pairs(raidHooked) do n = n + 1 end
  return ("raid follow: on %s, frames hooked %d%s, last: %s"):format(tostring(ns:RaidFollow()), n,
    raidLater and " (more after the fight)" or "", raidWhat)
end

-- In the world: Shift + double left click on a friendly player's character follows them. The world's left click is a
-- binding of the game's own (BUTTON1: CAMERAORSELECTORMOVE, which targets what it clicks). A first Shift + left click
-- on a friendly player (a click, not a camera drag: the game targets them, looked at on the next frame) makes, for
-- half a second, Shift + left click the game's own Follow Target binding (FOLLOWTARGET: FollowUnit("target"), the
-- player just targeted); then the world's click as it was (the override cleared). Not the player, not a creature, not
-- an enemy; too far: the game's own answer. Out of a fight (the game lets no binding change in one: none then, undone
-- as one starts). A box on Clara's page (on by default).
function ns:WorldFollow() return not (self.sv and self.sv.worldFollow == false) end
function ns:SetWorldFollow(on)
  if not self.sv then return end
  if on then self.sv.worldFollow = nil else self.sv.worldFollow = false end
end

local WORLD_KEY = "SHIFT-BUTTON1"
local CLICK_TIME, CLICK_MOVE = 0.4, 6 -- (a click: released this soon, the cursor this close; else a camera drag)
local worldOwner = CreateFrame("Frame") -- (the override binding's)
local worldArmed, worldGen, worldWhat = false, 0, "nothing yet"
local downAt, downX, downY, downWorld = nil, 0, 0, false

local function Fighting() return InCombatLockdown and InCombatLockdown() or false end

-- The mouse over the world (no frame of the interface under it)
local function OverWorld()
  local focus
  local foci = GetMouseFoci and GetMouseFoci()
  if type(foci) == "table" then focus = foci[1] elseif GetMouseFocus then focus = GetMouseFocus() end
  return focus == nil or focus == WorldFrame
end

-- The friendly player under the mouse, not the player: its GUID, or nil (a secret: nil)
local function Hovered()
  local ok, guid = pcall(function()
    if not UnitExists("mouseover") or not UnitIsPlayer("mouseover") or UnitIsUnit("mouseover", "player") then return nil end
    if not UnitIsFriend("player", "mouseover") then return nil end
    return UnitGUID("mouseover")
  end)
  if ok and type(guid) == "string" and not issecret(guid) then return guid end
  return nil
end

local function WorldDisarm()
  if not worldArmed or Fighting() then return end
  worldArmed = false
  ClearOverrideBindings(worldOwner)
end

local function WorldArm(guid)
  if not ns:WorldFollow() then return end
  if Fighting() then worldWhat = "in a fight: no binding can be changed" return end
  local ok, target = pcall(UnitGUID, "target")
  if not ok or issecret(target) or target ~= guid then worldWhat = "not targeted by the click (a camera drag?)" return end
  if not (SetOverrideBinding and ClearOverrideBindings) then return end
  worldArmed = true
  worldGen = worldGen + 1
  local gen = worldGen
  SetOverrideBinding(worldOwner, true, WORLD_KEY, "FOLLOWTARGET")
  worldWhat = "armed: the next Shift + left click follows the target"
  local function Later() if gen == worldGen then WorldDisarm() end end
  if C_Timer and C_Timer.After then C_Timer.After(DOUBLE, Later) end
end
ns.WorldFollowArmed = function() return worldArmed end -- (for its test)

local function WorldUp()
  local shift = IsShiftKeyDown and IsShiftKeyDown() and true or false
  local other = (IsControlKeyDown and IsControlKeyDown()) or (IsAltKeyDown and IsAltKeyDown())
  if worldArmed then
    -- (the second click: a Shift + left one on the world ran the game's Follow Target; any other, nothing of ours)
    worldWhat = (shift and not other and downWorld) and "followed (the game's Follow Target binding)" or "another click: given back"
    worldGen = worldGen + 1
    if C_Timer and C_Timer.After then C_Timer.After(0, WorldDisarm) else WorldDisarm() end
    return
  end
  if not ns:WorldFollow() or not shift or other or Fighting() then return end
  if not (downWorld and OverWorld() and downAt) or GetTime() - downAt > CLICK_TIME then return end
  local x, y = GetCursorPosition()
  if math.abs((x or 0) - downX) > CLICK_MOVE or math.abs((y or 0) - downY) > CLICK_MOVE then return end
  local guid = Hovered()
  if not guid then return end
  worldWhat = "one Shift + left click on a player, waiting for the second"
  -- (on the next frame: this click's own targeting done first)
  if C_Timer and C_Timer.After then C_Timer.After(0, function() WorldArm(guid) end) else WorldArm(guid) end
end

local worldEvents = CreateFrame("Frame")
for _, e in ipairs({ "GLOBAL_MOUSE_DOWN", "GLOBAL_MOUSE_UP", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do
  worldEvents:RegisterEvent(e)
end
worldEvents:SetScript("OnEvent", function(_, event, button)
  if event == "GLOBAL_MOUSE_DOWN" then
    if button ~= "LeftButton" then return end
    downAt, downWorld = GetTime(), OverWorld()
    downX, downY = GetCursorPosition()
    downX, downY = downX or 0, downY or 0
  elseif event == "GLOBAL_MOUSE_UP" then
    if button == "LeftButton" then WorldUp() end
  else
    WorldDisarm() -- (a fight starting: the last moment the game lets it; ending: any left over)
  end
end)

local function WorldReport()
  return ("world follow: on %s, armed %s, last: %s"):format(tostring(ns:WorldFollow()), tostring(worldArmed), worldWhat)
end

-- The spots over the target frame: the buttons of ours (GameFixes.lua lays them, above a chat over the frame) and the
-- game's own name and portrait
local function Own(spot)
  local f = _G.TargetFrame
  if type(f) ~= "table" then return nil end
  local own
  if spot == "name" then
    local content = f.TargetFrameContent
    local main = type(content) == "table" and content.TargetFrameContentMain
    own = (type(main) == "table" and main.Name) or f.name
  else
    local container = f.TargetFrameContainer
    own = type(container) == "table" and container.Portrait or f.portrait
  end
  return type(own) == "table" and own or nil
end

local function Spots(spot)
  local list = {}
  for _, b in ipairs(ns.unitCatchers or {}) do
    if b.claraFrame == "TargetFrame" and b.claraSpot == spot then list[#list + 1] = b end
  end
  local own = Own(spot)
  if own then list[#list + 1] = own end
  return list
end

-- WoW Forever makes the place of the game's own name a secret while it shows a secret name (the target's, in a fight),
-- and so the mouse over it: a secret can be neither compared nor read. A frame of ours, laid where it is (its anchor and
-- size read while they are not secrets, to the same region), answers then. (The same for the portrait, should it be one.)
local probes = {}
local function Readable(...)
  for i = 1, select("#", ...) do if issecret((select(i, ...))) then return false end end
  return true
end
local function Probe(spot, own)
  local ok, point, rel, relPoint, x, y = pcall(own.GetPoint, own, 1)
  local okS, w, h = pcall(own.GetSize, own)
  if ok and okS and point and Readable(point, rel, relPoint, x, y, w, h) and type(w) == "number" and w > 0 then
    local p = probes[spot] or CreateFrame("Frame", nil, UIParent)
    probes[spot] = p
    if p.at ~= table.concat({ point, tostring(rel), tostring(relPoint), x, y, w, h }, ":") then
      p.at = table.concat({ point, tostring(rel), tostring(relPoint), x, y, w, h }, ":")
      p:ClearAllPoints()
      p:SetPoint(point, rel, relPoint, x, y)
      p:SetSize(w, h)
    end
  end
  return probes[spot]
end
ns.TargetProbes = probes -- (for its test)

local function Over(spot)
  for _, s in ipairs(Spots(spot)) do
    local ok, over = pcall(s.IsMouseOver, s)
    if ok and not issecret(over) then
      if s == Own(spot) then Probe(spot, s) end -- (its place kept while readable)
    elseif ok then
      local p = s == Own(spot) and Probe(spot, s)
      local okP, overP = pcall(function() return p and p:IsMouseOver() end)
      over = okP and not issecret(overP) and overP
    end
    if ok and over == true then return true end
  end
  return false
end

-- Which spot the mouse is on: "name", "portrait", or nil (neither, both, or the target frame hidden)
local function Where()
  local f = _G.TargetFrame
  if type(f) ~= "table" or not (f.IsVisible and f:IsVisible()) then return nil end
  local name, portrait = Over("name"), Over("portrait")
  if name and not portrait then return "name" end
  if portrait and not name then return "portrait" end
  return nil
end

local function Route(button, from)
  local where = Where()
  if where == "name" then
    if ns:TargetMacro() then OnUp(nil, button, from) end
  elseif where == "portrait" then
    if ns:FollowClick() then OnPortraitUp(nil, button, from) end
  end
end

-- Hooked on the buttons over the name and the portrait; the game's event for every release: the same click caught
-- when another frame lies over them
local hooked = setmetatable({}, { __mode = "k" })
local function Hook()
  for _, b in ipairs(ns.unitCatchers or {}) do
    if b.claraFrame == "TargetFrame" and (b.claraSpot == "name" or b.claraSpot == "portrait") and not hooked[b] and b.HookScript then
      hooked[b] = true
      b:HookScript("OnMouseUp", function(_, button) Route(button, "button") end)
    end
  end
end
ns.OnUnitCatchers = Hook

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("GLOBAL_MOUSE_UP")
events:RegisterEvent("ADDON_ACTION_BLOCKED")
events:RegisterEvent("ADDON_ACTION_FORBIDDEN")
events:SetScript("OnEvent", function(_, event, a, b)
  if event == "GLOBAL_MOUSE_UP" then
    if ns:TargetMacro() or ns:FollowClick() then Route(a, "event") end
    return
  end
  if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
    if a == ADDON and type(b) == "string" and (b:find("Macro", 1, true) or b:find("Follow", 1, true)) then blocked = b end
    return
  end
  if event == "PLAYER_REGEN_DISABLED" then Disarm() return end -- (the last moment the game lets it)
  Hook()
  Disarm()
  if event == "PLAYER_REGEN_ENABLED" then
    for _, macro in ipairs({ TARGET, FOLLOW }) do
      if macro.pending then
        local name = macro.pending
        macro.pending = nil
        Apply(macro, name, true) -- (said once written: the line said in the fight was only a promise)
      end
    end
  end
end)

-- /cl souris: the target macro's line (the mouse on the target's name or portrait while it is taken)
function ns:TargetMacroReport()
  local hooks = 0
  for _ in pairs(hooked) do hooks = hooks + 1 end
  local body, index = Current(TARGET)
  local fbody, findex = Current(FOLLOW)
  local function Text(t, i) return t and ("#" .. tostring(i) .. " " .. t:gsub("\n", " | ")) or ("none (" .. tostring(i) .. ")") end
  return ("target macro: on %s, follow on %s, spots over the name %d, over the portrait %d (hooked %d), the mouse"
    .. " now on %s, releases seen by the buttons %d, by the game's event %d, last: %s, follow last: %s, blocked: %s,"
    .. " ClaraTarget %s, ClaraFollow %s; %s; %s"):format(
    tostring(self:TargetMacro()), tostring(self:FollowClick()), #Spots("name"), #Spots("portrait"), hooks,
    tostring(Where()), seen.button or 0, seen.event or 0, lastWhat, followWhat, blocked or "no",
    Text(body, index), Text(fbody, findex), RaidReport(), WorldReport())
end

-- /cl tar Name: the name in the ClaraTarget macro's "/tar" line, without the macro window (/cl tar alone: the
-- target's whole name). Typed by the player: what was written always said.
function ns:TargetMacroCommand(name)
  name = type(name) == "string" and name:gsub("^%s+", ""):gsub("%s+$", "") or ""
  if name == "" then
    name = TargetName(TARGET)
    if not name then Say(L.TM_CMD_EMPTY) return end
  end
  if #name > 60 then name = name:sub(1, 60) end
  Note(TARGET, "typed: " .. name)
  Apply(TARGET, name, true)
end
