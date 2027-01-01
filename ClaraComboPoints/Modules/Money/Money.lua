local C_Timer = ClaraTimerProxy or C_Timer; -- Clara - the gold of all the player's characters, on every WoW account: each character's money, level and
-- class, kept as it logs in and as its money or level changes; the other accounts' come through the sync
-- (Sync.lua: live while both are online, the Windows script between sessions). Each WoW account has an id
-- of its own (its saved data being its own) and a name: the one the Windows script knows it by (its WTF
-- folder: ICKSTU, WANJ; 123456789#1 shown as WoW1), or one the player gives it. Shown by a right click on
-- the money at the bottom of the backpack (MoneyUI.lua). Saved in ClaraMoneyDB, for the account.
-- One character, one record: each keeps its GUID (the game's id for it, the same on every computer), and two records
-- of one GUID are one character (renamed, or kept under another name by an older version): the newest kept. Two
-- account ids holding one character are one WoW account (its Clara installed on another computer too made an id of its
-- own): one id kept for both, everywhere (G.Same).
local ADDON, ns = ...
local issecretvalue = issecretvalue or function() return false end

local G = {}
ns.Money = nil -- (set below when the module runs: the sync takes the gold only then)

local CHARS = "abcdefghijklmnopqrstuvwxyz0123456789"
local function Random(n)
  local out = {}
  for i = 1, n do
    local k = math.random(1, #CHARS)
    out[i] = CHARS:sub(k, k)
  end
  return table.concat(out)
end

-- Its profession cooldowns (ProfCooldowns.lua): { [key] = { e = when ready (time()), g = 1 for a transmute } }, the
-- key "s<spell>" or "i<item>"
local function CleanTimers(t)
  if type(t) ~= "table" then return nil end
  local out, n = {}, 0
  for key, v in pairs(t) do
    if type(key) == "string" and key:match("^[si]%d+$") and type(v) == "table" and type(v.e) == "number" and n < 40 then
      out[key] = { e = math.max(0, math.floor(v.e)), g = v.g == 1 and 1 or nil }
      n = n + 1
    end
  end
  return n > 0 and out or nil
end
G.CleanTimers = CleanTimers

-- A record as it may be kept (from this account, another's file or a message): only its known fields
local function CleanChar(rec, at)
  if type(rec) ~= "table" then return nil end
  local out = {
    n = type(rec.n) == "string" and rec.n or nil,
    s = type(rec.s) == "string" and rec.s ~= "" and rec.s:sub(1, 48) or nil, -- (its surname: WoW Forever's names)
    r = type(rec.r) == "string" and rec.r or "",
    c = type(rec.c) == "string" and rec.c or nil,
    l = type(rec.l) == "number" and math.floor(rec.l) or 0,
    m = type(rec.m) == "number" and math.max(0, math.floor(rec.m)) or 0,
    a = type(rec.a) == "string" and rec.a or nil,
    g = type(rec.g) == "string" and #rec.g <= 40 and rec.g:find("^Player%-") and rec.g or nil, -- (its GUID)
    ru = type(rec.ru) == "string" and #rec.ru <= 16 and rec.ru or nil, -- (its world: PvE, PvP, RP, RPPvP; Identity.lua)
    t = CleanTimers(rec.t),
    at = type(at) == "number" and at or (type(rec.at) == "number" and rec.at or 0),
  }
  if not (out.n and out.a) then return nil end
  return out
end
G.CleanChar = CleanChar

-- An account's id as kept: the one it was found to be the same as (l: G.Same, below), else its own
local function CanonIn(accounts, id)
  for _ = 1, 4 do
    local a = type(id) == "string" and accounts[id]
    if not (a and type(a.l) == "string" and a.l ~= id) then break end
    id = a.l
  end
  return id
end
function G.Canon(id) return G.db and CanonIn(G.db.accounts, id) or id end

function G.Clean(db)
  db = type(db) == "table" and db or {}
  local out = { me = type(db.me) == "string" and #db.me >= 4 and db.me or nil, accounts = {}, chars = {}, gone = {},
    order = {}, collapsed = {}, pos = type(db.pos) == "table" and db.pos or nil }
  for id, a in pairs(type(db.accounts) == "table" and db.accounts or {}) do
    if type(id) == "string" and type(a) == "table" and type(a.n) == "string" and a.n ~= "" then
      out.accounts[id] = { n = a.n:sub(1, 24), at = type(a.at) == "number" and a.at or 0, x = a.x == 1 and 1 or nil,
        l = type(a.l) == "string" and a.l ~= id and a.l or nil }
    end
  end
  for key, rec in pairs(type(db.chars) == "table" and db.chars or {}) do
    if type(key) == "string" then out.chars[key] = CleanChar(rec) end
  end
  for _, rec in pairs(out.chars) do rec.a = CanonIn(out.accounts, rec.a) end
  if out.me then out.me = CanonIn(out.accounts, out.me) end
  -- Records kept by the first name alone ("Lia-Realm", earlier versions): under the whole name now ("Lia Moon-Realm"),
  -- the newer kept where both are; the order lists follow
  local moved = {}
  for key, rec in pairs(out.chars) do
    if rec.s and key == rec.n .. "-" .. rec.r then
      local whole = rec.n .. " " .. rec.s .. "-" .. rec.r
      local there = out.chars[whole]
      if not there or (there.at or 0) < (rec.at or 0) then moved[whole] = rec end
      moved[key] = false
    end
  end
  for key, rec in pairs(moved) do
    if rec then out.chars[key] = rec else out.chars[key] = nil end
  end
  for key, at in pairs(type(db.gone) == "table" and db.gone or {}) do
    if type(key) == "string" and type(at) == "number" and not out.chars[key] then out.gone[key] = at end
  end
  for id, list in pairs(type(db.order) == "table" and db.order or {}) do
    if type(id) == "string" and type(list) == "table" then
      local keep = {}
      for _, key in ipairs(list) do
        if type(key) == "string" then
          if out.chars[key] == nil and moved[key] == false then -- (moved under the whole name: its place kept)
            for whole, rec in pairs(out.chars) do
              if rec.n and rec.s and key == rec.n .. "-" .. rec.r and whole == rec.n .. " " .. rec.s .. "-" .. rec.r then key = whole break end
            end
          end
          keep[#keep + 1] = key
        end
      end
      out.order[id] = keep
    end
  end
  for id, on in pairs(type(db.collapsed) == "table" and db.collapsed or {}) do
    if type(id) == "string" and on == true then out.collapsed[id] = true end
  end
  -- (the window's own settings, MoneyUI.lua: kept through logins; they were dropped here)
  if type(db.minGold) == "number" and db.minGold > 0 then out.minGold = db.minGold end
  if type(db.minLevel) == "number" and db.minLevel > 1 then out.minLevel = db.minLevel end
  if type(db.goldSearch) == "string" and db.goldSearch ~= "" then out.goldSearch = db.goldSearch:sub(1, 60) end
  if type(db.levelSearch) == "string" and db.levelSearch ~= "" then out.levelSearch = db.levelSearch:sub(1, 60) end
  if db.showMe == true then out.showMe = true end
  if type(db.totalBottom) == "boolean" then out.totalBottom = db.totalBottom end
  return out
end

-- An account's folder name as the player calls it: 123456789#1 is WoW1 (the launcher's own name for it)
function G.PrettyFolder(folder)
  if type(folder) ~= "string" then return nil end
  local n = folder:match("^%d+#(%d+)$")
  if n then return "WoW" .. n end
  return folder
end

-- The name the Windows script gives another account (its folder): kept unless one was given already
function G.FolderName(id, folder)
  local name = G.PrettyFolder(folder)
  if not (G.db and type(id) == "string" and name) then return false end
  if G.db.accounts[id] then return false end
  G.db.accounts[id] = { n = name, at = 1 } -- (the oldest time: a name the player gives wins everywhere)
  if G.Touched then G.Touched("n", id) end
  return true
end

function G.Rename(id, name)
  if not (G.db and type(id) == "string" and type(name) == "string") then return end
  name = name:gsub("^%s+", ""):gsub("%s+$", ""):sub(1, 24)
  if name == "" then return end
  local was = G.db.accounts[id]
  G.db.accounts[id] = { n = name, at = time(), x = was and was.x or nil }
  if G.Touched then G.Touched("n", id) end
  if G.Changed then G.Changed() end
end

function G.AccountName(id)
  local a = G.db and G.db.accounts[id]
  return a and a.n or nil
end

-- An account the player removed (not one of theirs: one that shares this computer): its characters forgotten, nothing
-- taken from it or shared with it any more, by Clara or the Windows script
function G.Dropped(id)
  local a = G.db and type(id) == "string" and G.db.accounts[id]
  return a and a.x == 1 or false
end

-- Its characters forgotten here (gone: for the other accounts too), as { key = record }
local function ForgetAccount(id, at, tell)
  local list = {}
  for key, rec in pairs(G.db.chars) do if rec.a == id then list[key] = rec end end
  for key in pairs(list) do
    G.db.chars[key] = nil
    G.db.gone[key] = at
    if tell and G.Touched then G.Touched("g", key) end
  end
  G.db.collapsed[id] = nil
  G.db.order[id] = nil
  return list
end
G.ForgetAccount = ForgetAccount

function G.Drop(id)
  if not (G.db and type(id) == "string" and id ~= G.db.me) then return end
  local a = G.db.accounts[id]
  local now = time()
  G.db.accounts[id] = { n = a and a.n or id, at = math.max(now, (a and a.at or 0) + 1), x = 1 }
  local list = ForgetAccount(id, now, true)
  if G.Touched then G.Touched("n", id) end
  if G.OnDrop then G.OnDrop(id, list) end
  if G.Changed then G.Changed() end
end

-- The accounts removed, back (/cl sync restore): their characters come again with the next sync
function G.Undrop()
  if not G.db then return 0 end
  local n = 0
  for id, a in pairs(G.db.accounts) do
    if a.x == 1 then
      G.db.accounts[id] = { n = a.n, at = math.max(time(), (a.at or 0) + 1) }
      if G.Touched then G.Touched("n", id) end
      n = n + 1
    end
  end
  if n > 0 and G.Changed then G.Changed() end
  return n
end

-- A character forgotten (deleted, or one the player no longer plays): gone everywhere, at this time
function G.Forget(key)
  if not (G.db and G.db.chars[key]) then return end
  G.db.chars[key] = nil
  G.db.gone[key] = time()
  if G.Touched then G.Touched("g", key) end
  if G.Changed then G.Changed() end
end

-- The ids made one (G.Same): this account's, its characters', the order and folds kept for them
local function Follow()
  local db = G.db
  db.me = G.Canon(db.me)
  for _, rec in pairs(db.chars) do rec.a = G.Canon(rec.a) end
  local moves = {}
  for id in pairs(db.order) do if G.Canon(id) ~= id then moves[#moves + 1] = id end end
  for _, id in ipairs(moves) do
    local to = G.Canon(id)
    db.order[to] = db.order[to] or {}
    for _, key in ipairs(db.order[id]) do table.insert(db.order[to], key) end
    db.order[id] = nil
  end
  moves = {}
  for id in pairs(db.collapsed) do if G.Canon(id) ~= id then moves[#moves + 1] = id end end
  for _, id in ipairs(moves) do db.collapsed[id] = nil; db.collapsed[G.Canon(id)] = true end
end
G.Follow = Follow

-- Two ids of one WoW account (a character both hold): the smaller kept (every side keeps the same), the other said to
-- be the same as it (shared with the player's other accounts), its characters, its name if the kept one has none, its
-- order and folds moved to it. Never an account removed, nor two this computer's Clara knows apart (G.Distinct: two
-- folders here, two accounts; a character moved from one to the other)
function G.Same(a, b)
  if not G.db then return false end
  a, b = G.Canon(a), G.Canon(b)
  if type(a) ~= "string" or type(b) ~= "string" or a == b or G.Dropped(a) or G.Dropped(b) then return false end
  if G.Distinct and G.Distinct(a, b) then return false end
  local keep, drop = a < b and a or b, a < b and b or a
  local accounts = G.db.accounts
  local was = accounts[drop]
  if was and not accounts[keep] then
    accounts[keep] = { n = was.n, at = was.at }
    if G.Touched then G.Touched("n", keep) end
  end
  accounts[drop] = { n = was and was.n or drop, at = math.max(time(), (was and was.at or 0) + 1), l = keep }
  if G.Touched then G.Touched("n", drop) end
  Follow()
  if G.Changed then G.Changed() end
  return true
end

-- A record from elsewhere (the sync, a file): one of this side's characters under another account id: the same account
function G.SameChar(rec)
  if not (G.db and type(rec) == "table" and type(rec.g) == "string" and type(rec.a) == "string") then return false end
  local a = G.Canon(rec.a)
  for _, r in pairs(G.db.chars) do
    if r.g == rec.g and r.a ~= a then return G.Same(r.a, a) end
  end
  return false
end

-- Two records of one GUID: one character, kept under the newest one's key; the other gone everywhere (its place in the
-- order kept by the one kept)
function G.Dedupe()
  if not G.db then return false end
  local byG = {}
  for key, rec in pairs(G.db.chars) do
    if rec.g then byG[rec.g] = byG[rec.g] or {}; table.insert(byG[rec.g], key) end
  end
  local any = false
  for _, keys in pairs(byG) do
    if #keys > 1 then
      table.sort(keys, function(x, y)
        local rx, ry = G.db.chars[x], G.db.chars[y]
        if (rx.at or 0) ~= (ry.at or 0) then return (rx.at or 0) > (ry.at or 0) end
        if (rx.s ~= nil) ~= (ry.s ~= nil) then return rx.s ~= nil end
        return x < y
      end)
      local keepKey = keys[1]
      for i = 2, #keys do
        local key, rec = keys[i], G.db.chars[keys[i]]
        if rec.a ~= G.db.chars[keepKey].a then G.Same(rec.a, G.db.chars[keepKey].a) end
        G.db.chars[key] = nil
        G.db.gone[key] = math.max(time(), (rec.at or 0) + 1)
        for _, list in pairs(G.db.order) do
          for j, k in ipairs(list) do if k == key then list[j] = keepKey end end
        end
        if G.Touched then G.Touched("g", key) end
        any = true
      end
    end
  end
  if any and G.Changed then G.Changed() end
  return any
end

local runs = ns:QolRuns("money")
ns:SetQolOpener("money", function() if G.Toggle then G.Toggle(true) end end)
if not runs then return end
ns.Money = G

-- This character's surname (WoW Forever: "First Surname"), or nil
local function Surname()
  if not UnitNameUnmodified then return nil end
  local ok, _, surname = pcall(UnitNameUnmodified, "player")
  if not ok or type(surname) ~= "string" or issecretvalue(surname) or surname == "" then return nil end
  return surname
end

-- A character's key: its whole name ("First Surname") and realm. WoW Forever gives the first name alone (UnitName), and
-- two characters can share it on a realm (Lia Moon, Lia Love): keyed by the first name alone, the second took the
-- first's record (its profession cooldowns showed under the other's name).
local function KeyFor(name, surname, realm)
  return name .. ((surname and surname ~= "") and (" " .. surname) or "") .. "-" .. (realm or "")
end
G.KeyFor = KeyFor

-- This character, as it is now: its key (its whole name: Identity.lua), its first name and its realm; nil while its
-- whole name is not known (never keyed by its first name alone)
local function Me()
  local _, _, whole = ns.Id.Me()
  if type(whole) ~= "string" then return nil end
  local realm = ns.Id.Realm()
  local surname = Surname()
  local name = whole
  if surname and whole:sub(-(#surname + 1)) == " " .. surname then name = whole:sub(1, #whole - #surname - 1) end
  return KeyFor(name, surname, realm), name, realm
end
G.Me = Me

-- This character's GUID ("Player-..."), or nil
local function MyGUID()
  if not UnitGUID then return nil end
  local ok, g = pcall(UnitGUID, "player")
  if ok and type(g) == "string" and not issecretvalue(g) and #g <= 40 and g:find("^Player%-") then return g end
end

local function Record()
  if not G.db then return end
  local key, name, realm = Me()
  if not key then return end
  local g = MyGUID()
  local money = GetMoney and GetMoney() or 0
  local level = UnitLevel and UnitLevel("player") or 0
  local _, class = UnitClass("player")
  local surname = Surname()
  local old = G.db.chars[key]
  -- Its record kept by the first name alone ("Lia-Realm"), made before surnames were kept: under the whole name now.
  -- Only this character's (this account's, its class, a level not above its own): another character of that first
  -- name (another account's, a twin of another surname) keeps its own.
  local plain, moved = name .. "-" .. realm, false
  if not old and plain ~= key then
    local was = G.db.chars[plain]
    -- (this account's; or an id another computer's Clara made, never one of this computer's other accounts, whose own
    -- character of that first name it may be)
    local here = was and (was.a == G.db.me or not (G.Distinct and G.Distinct(was.a, G.db.me)))
    if was and not was.s and here and (was.g == nil or was.g == g) and was.c == class and (was.l or 0) <= (level or 0) then
      old, moved = was, true
      G.db.chars[plain] = nil
      G.db.gone[plain] = time()
      if G.Touched then G.Touched("g", plain) end
      for _, list in pairs(G.db.order) do
        for i, k in ipairs(list) do if k == plain then list[i] = key end end
      end
    end
  end
  local ru = ns.Id.Ruleset() or (old and old.ru) -- (its world, for the player's other characters: the friends list's)
  if not moved and old and old.m == money and old.l == level and old.c == class and old.a == G.db.me and old.s == surname
    and old.g == g and old.ru == ru then G.Dedupe() return end
  if old and old.g and g and old.g ~= g then old = nil end -- (another character of this whole name before: deleted)
  G.db.chars[key] = { n = name, s = surname, r = realm, c = class, l = level, m = money, a = G.db.me, g = g, ru = ru,
    t = old and old.t or nil, at = time() }
  G.db.gone[key] = nil
  if G.Touched then G.Touched("g", key) end
  G.Dedupe() -- (this character under another key: renamed, or kept by an older version or another computer)
  if G.Changed then G.Changed() end
end
G.Record = Record

-- The characters of an account, in the order shown: the one the player dragged them in (new ones after,
-- by level), else the highest level first (then by name)
function G.List(id)
  local list = {}
  for key, rec in pairs(G.db.chars) do if rec.a == id then list[#list + 1] = key end end
  local function ByLevel(a, b)
    local ra, rb = G.db.chars[a], G.db.chars[b]
    if ra.l ~= rb.l then return ra.l > rb.l end
    return a < b
  end
  table.sort(list, ByLevel)
  local order = G.db.order[id]
  if not order then return list end
  local rank, out, seen = {}, {}, {}
  for i, key in ipairs(order) do rank[key] = i end
  for _, key in ipairs(order) do
    if G.db.chars[key] and G.db.chars[key].a == id and not seen[key] then out[#out + 1] = key; seen[key] = true end
  end
  for _, key in ipairs(list) do if not seen[key] then out[#out + 1] = key end end
  return out
end

-- The accounts with characters (or this one), by name (ICKSTU, WANJ, WoW1...); unnamed ones after
function G.Accounts()
  local seen, list = { [G.db.me] = true }, { G.db.me }
  for _, rec in pairs(G.db.chars) do
    local a = rec.a and G.Canon(rec.a)
    if a and not seen[a] and not G.Dropped(a) then seen[a] = true; list[#list + 1] = a end
  end
  table.sort(list, function(a, b)
    local na, nb = G.AccountName(a), G.AccountName(b)
    if (na ~= nil) ~= (nb ~= nil) then return na ~= nil end
    if na and nb and na ~= nb then return na < nb end
    return a < b
  end)
  return list
end

-- When an account's characters were last heard of (the newest of their records), or nil
function G.Updated(id)
  local newest
  for _, rec in pairs(G.db.chars) do
    if rec.a == id and type(rec.at) == "number" and rec.at > 1 and (not newest or rec.at > newest) then newest = rec.at end
  end
  return newest
end

-- A character's whole name: "First Surname" (the first name alone for a record made before surnames were kept)
function G.FullName(rec) return rec.s and (rec.n .. " " .. rec.s) or rec.n end

function G.Total(id)
  local sum = 0
  for _, rec in pairs(G.db.chars) do if id == nil or rec.a == id then sum = sum + (rec.m or 0) end end
  return sum
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event, ...)
  if event == "PLAYER_LOGIN" then
    ClaraMoneyDB = G.Clean(ClaraMoneyDB)
    G.db = ClaraMoneyDB
    if not G.db.me then G.db.me = Random(8) end
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_MONEY", "PLAYER_LEVEL_UP" }) do self:RegisterEvent(e) end
    if G.Started then G.Started() end
  elseif event == "PLAYER_ENTERING_WORLD" then
    Record() -- (sent only when something changed since the last time)
  elseif event == "PLAYER_LEVEL_UP" then
    C_Timer.After(1, function() Record() end) -- (UnitLevel is the new one a moment later)
  else
    Record()
  end
end)
