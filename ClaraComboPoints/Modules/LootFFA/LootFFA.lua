-- Clara Combo Points - Free for All between Clara players: while the group (party or raid) holds only the player's
-- own characters and players who have Clara, the loot is Free for All; as soon as a player without Clara is in it,
-- Group Loot again. The group's leader only (the game lets no one else change it). Who has Clara: each Clara says so
-- to the group (an unseen addon message, "here") as it joins the group or logs in, and answers another's "here"
-- once; the player's own characters (the gold tracker, the sync) count too. Free for All only once every member is
-- known for one of them, and the group has stayed as it is for a few seconds: an invitation sent is no one yet (the
-- game makes the group at once, the player alone in it), a player just joined is first asked who they are. A Free for
-- All Clara set stays while a newcomer is asked (a Clara player's answer comes in a second or two: no run to the loot
-- for nothing); Group Loot only once their few seconds are gone without an answer. A loot method the leader chose
-- (Master Looter, Round Robin, Need before Greed) is never changed: only Group Loot to Free for All, and back to Group
-- Loot the Free for All Clara set. A loot method changed by hand while in the group (the player, through the game's
-- menu or Clara's line in it; or the group's leader, if it is someone else), not by a Clara: Clara changes it no more
-- in this group, whatever comes or goes, through reloads and relogs; only once the player is out of any group, a new
-- group again as above. (A Clara that sets it tells the group so, its word unseen: the others' Clara know it was not
-- by hand.)
local ADDON, ns = ...
if not ns:QolRuns("lootffa") then return end

local PREFIX = "ClaraLoot"
local WAIT = 4 -- seconds a player just joined has to say it has Clara
local SETTLE = 3 -- seconds the group stays as it is (no one in or out) before Free for All

local issecret = issecretvalue or function() return false end
local F = { heard = {}, joined = {}, set = false, log = {}, changed = nil, manual = false }
ns.LootFFA = F

local function Log(text)
  F.log[#F.log + 1] = (date and date("%H:%M:%S") or "") .. " " .. text
  while #F.log > 8 do table.remove(F.log, 1) end
end

local function InGroup() return IsInGroup and IsInGroup() or false end
local function Leader() return InGroup() and UnitIsGroupLeader and UnitIsGroupLeader("player") or false end
local function Channel()
  if IsInGroup and IsInGroup(LE_PARTY_CATEGORY_INSTANCE or 2) then return "INSTANCE_CHAT" end
  if IsInRaid and IsInRaid() then return "RAID" end
  if InGroup() then return "PARTY" end
end

-- Who a member is (Identity.lua): its GUID, else its key ("First Surname-Realm"); never its first name, which two
-- members may share
local Id = ns.Id
local function IdOf(key, guid) return guid or key end

-- One of the player's own characters: the sync's trust, or the gold tracker's record of one of the player's accounts
-- (under its whole name with its GUID, or under its GUID alone)
local function Own(key, guid)
  local S = ns.Sync
  if key and S and S.Trusted and S.Trusted(key, guid) then return true end
  local G = ns.Money
  local chars = G and G.db and G.db.chars
  if type(chars) ~= "table" then return false end
  local function Mine(rec)
    return type(rec) == "table" and rec.a ~= nil and (rec.a == G.db.me or (S and S.OwnAccount and S.OwnAccount(rec.a)) or false)
  end
  local rec = key and chars[key]
  if rec and not (guid and rec.g and rec.g ~= guid) and Mine(rec) then return true end
  if guid then
    for _, r in pairs(chars) do if type(r) == "table" and r.g == guid and Mine(r) then return true end end
  end
  return false
end

-- The group's members other than the player: { unit, key, guid, name }
local function Members()
  local list = {}
  local raid = IsInRaid and IsInRaid()
  local n = GetNumGroupMembers and GetNumGroupMembers() or 0
  for i = 1, raid and n or math.max(0, n - 1) do
    local unit = (raid and "raid" or "party") .. i
    if UnitExists(unit) and not UnitIsUnit(unit, "player") then
      local key, guid, whole = Id.OfUnit(unit)
      list[#list + 1] = { unit = unit, key = key, guid = guid, name = whole or "?" }
    end
  end
  return list
end

-- Free for All wanted: every other member the player's own, or heard to have Clara, and the group as it is for a few
-- seconds. false: a member without Clara (its few seconds gone). nil: not known yet (a player just joined, its answer
-- awaited; one the game does not name yet; someone just came or left). Third: no one else in the group (an
-- invitation sent, not accepted yet): nothing to decide, the next arrival decides.
local function Wanted()
  local list = Members()
  if #list == 0 then return nil, nil, true end
  local now, awaited = GetTime(), nil
  for _, m in ipairs(list) do
    local id = IdOf(m.key, m.guid)
    if not (id and (F.heard[id] or Own(m.key, m.guid))) then
      local since = (id and F.joined[id]) or F.changed
      if since and now - since < WAIT then awaited = awaited or m.name else return false, m.name end
    end
  end
  if awaited then return nil, awaited end
  if F.changed and now - F.changed < SETTLE then return nil end
  return true
end
F.Wanted = Wanted

local function Method()
  local get = C_PartyInfo and C_PartyInfo.GetLootMethod
  local ok, method = pcall(function() return get and get() end)
  if ok and not issecret(method) then return method end
end

-- The loot method changed by hand, kept for this character (its GUID) through reloads and relogs while in the group
local function Mine() return UnitGUID and UnitGUID("player") end
local function SaveManual(on)
  local sv, me = ns.sv, Mine()
  if type(sv) ~= "table" or not me then return end
  if on then
    sv.lootManual = type(sv.lootManual) == "table" and sv.lootManual or {}
    sv.lootManual[me] = true
  elseif type(sv.lootManual) == "table" then
    sv.lootManual[me] = nil
    if next(sv.lootManual) == nil then sv.lootManual = nil end
  end
end
local function SavedManual()
  local sv, me = ns.sv, Mine()
  return type(sv) == "table" and type(sv.lootManual) == "table" and me ~= nil and sv.lootManual[me] == true
end

-- A loot method a Clara set (this one, or the leader's, by its word): { method, when }. Another one seen: by hand.
local mine, theirs = nil, nil
local TRUST = 10 -- seconds a Clara's change is looked for
local function ByClara(m, now)
  if mine and mine[1] == m and now - mine[2] < TRUST then mine = nil; return true end
  if theirs and theirs[1] == m and now - theirs[2] < TRUST then theirs = nil; return true end
  return false
end

local Soon, Say
local function Set(method)
  mine = { method, GetTime() }
  Say("S" .. tostring(method)) -- (the others' Clara: not by hand)
  C_PartyInfo.SetLootMethod(method)
end

local function Apply()
  if F.manual then return end -- (changed by hand: left as it is until the next group)
  if not (Leader() and C_PartyInfo and C_PartyInfo.SetLootMethod and Enum and Enum.LootMethod) then return end
  local L = Enum.LootMethod
  local want, who, alone = Wanted()
  if alone then return end
  local now = Method()
  if want == true and now == L.Group then
    Set(L.Freeforall)
    F.set = true
    Log("Free for All: only the player's characters and Clara players")
  elseif want == false and now == L.Freeforall and F.set then
    -- (a newcomer being asked keeps the Free for All: only one without Clara, their seconds gone, ends it)
    Set(L.Group)
    F.set = false
    Log("Group Loot: " .. tostring(who) .. " has no Clara")
  end
  -- (not known yet: looked at again in a second)
  if want == nil then Soon() end
end
F.Apply = Apply

local pending = false
function Soon()
  if pending then return end
  pending = true
  C_Timer.After(1, function() pending = false; Apply() end)
end

-- (each word says who sends it: this character's whole name and GUID)
function Say(text)
  local channel = Channel()
  text = Id.Tag(text)
  if text and channel and C_ChatInfo and C_ChatInfo.SendAddonMessage then pcall(C_ChatInfo.SendAddonMessage, PREFIX, text, channel) end
end

-- Who was in the group at the last look: a newcomer gets its few seconds; someone in or out, the group's settling
-- starts again
local seen, seenCount = {}, 0
local function Roster()
  local now, list, changed = {}, Members(), false
  for _, m in ipairs(list) do
    local id = IdOf(m.key, m.guid)
    if id then
      now[id] = true
      if not seen[id] then F.joined[id] = GetTime(); changed = true end
    end
  end
  for id in pairs(seen) do if not now[id] then changed = true end end
  if changed or #list ~= seenCount or not F.changed then F.changed = GetTime() end
  for key in pairs(F.heard) do if not now[key] then F.heard[key] = nil end end
  for key in pairs(F.joined) do if not now[key] then F.joined[key] = nil end end
  seen, seenCount = now, #list
end

-- The loot method as it was last seen in this group: one changed since, not by a Clara (looked at once its word had
-- time to come), was changed by hand
local function Judge(m)
  if F.manual or not InGroup() then return end
  if ByClara(m, GetTime()) then return end
  C_Timer.After(2, function()
    if F.manual or not InGroup() or ByClara(m, GetTime()) then return end
    F.manual, F.set = true, false
    SaveManual(true)
    Log("loot method changed by hand: left as it is until the next group")
  end)
end
-- (the group's first seconds, as the game sets it up, or after a reload: the method read, nothing judged)
local GRACE = 5
local function Seen(changed)
  local m = Method()
  if m == nil or not InGroup() then return end
  local was = F.method
  F.method = m
  if changed and was ~= nil and was ~= m and not (F.since and GetTime() - F.since < GRACE) then Judge(m) end
end

local wasIn = false
local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, a, b, c, d)
  if event == "CHAT_MSG_ADDON" then
    if a ~= PREFIX or (c ~= "PARTY" and c ~= "RAID" and c ~= "INSTANCE_CHAT") then return end
    -- (by the whole name and GUID it says, a member of the group with them: an older Clara's word, saying neither, is
    -- no one's)
    local word, key, guid = Id.Untag(d, b, c)
    if not key or Id.IsMe(key) then return end
    F.heard[IdOf(key, guid)] = GetTime()
    if word == "H" then Say("C") end -- (a Clara that just joined: told this one has it too)
    local set = type(word) == "string" and tonumber(word:match("^S(%d+)$"))
    if set then theirs = { set, GetTime() } end -- (the loot method a Clara sets: not by hand)
    Soon()
  elseif event == "PARTY_LOOT_METHOD_CHANGED" then
    Seen(true)
  elseif event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_ENTERING_WORLD" or event == "PARTY_LEADER_CHANGED" then
    if not InGroup() then
      -- (out of any group: a loot method changed by hand is forgotten, the next group is Clara's again)
      wasIn, seen, seenCount, F.set, F.changed, F.method, F.manual = false, {}, 0, false, nil, nil, false
      mine, theirs = nil, nil
      wipe(F.heard); wipe(F.joined)
      SaveManual(false)
      return
    end
    if not wasIn then
      F.since = GetTime()
      if SavedManual() then F.manual = true end -- (a reload or relog in the same group)
    end
    Roster()
    Seen(false)
    if not wasIn or (event == "PLAYER_ENTERING_WORLD" and (a or b)) then
      wasIn = true
      C_Timer.After(1, function() if InGroup() then Say("H") end end)
    end
    Soon()
  end
end)
if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX) end
for _, e in ipairs({ "CHAT_MSG_ADDON", "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "PARTY_LEADER_CHANGED",
  "PARTY_LOOT_METHOD_CHANGED" }) do
  pcall(events.RegisterEvent, events, e)
end

-- For /cl souris
function ns:LootFFAReport()
  local heard = {}
  for id in pairs(F.heard) do heard[#heard + 1] = Id.IsGUID(id) and (Id.OfGUID(id) or id) or id end
  table.sort(heard)
  return ("loot free for all: leader %s, Clara heard from %s, set by Clara %s, changed by hand %s%s"):format(tostring(Leader()),
    #heard > 0 and table.concat(heard, ", ") or "none", tostring(F.set), tostring(F.manual),
    #F.log > 0 and (" | " .. table.concat(F.log, " | ")) or "")
end
