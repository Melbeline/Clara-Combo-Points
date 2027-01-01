local C_Timer = ClaraTimerProxy or C_Timer; local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - the sync between the WoW accounts of one Battle.net: the mail module's lists (the
-- characters, the categories, the items given, the account's own characters) and Reverse Engineering's
-- stock (each character's bags, bank and mailbox, the mails sent between them, the account bank, the
-- recipes known), the gold tracker's characters (their gold, level and class; the accounts' names), the
-- friends list's characters (AltFriends.lua: the ones added, renamed, removed) and the auction house prices
-- (Prices.lua: live, only those of the items the player's characters hold), and the world map's place and size when
-- the player shares them (WorldMapMove.lua: kept here, in ClaraSyncDB, which the Windows script already carries). The
-- bar and the modules' other settings are not shared: each WoW account keeps its own.
-- Every entry carries when it last changed; the newer wins (an entry removed keeps that time: removed
-- then). Two ways, together:
--   live, between characters online at the same time: a hidden chat channel only the player's characters join
--   (its name from a key they share), and whispers to the ones online it does not reach (the friends list's, and
--   the player's own on their other accounts, which the friends list checks for it). A change goes out at
--   once (a character's bags at most every two minutes); when two meet, each sends what the other lacks,
--   their entries compared in small batches. Every message is signed with the key;
--   between sessions: the Windows script (Synchro\ClaraSync.ps1) writes the other WoW accounts' data
--   into this one's saved file (ClaraSyncIncoming), merged here at login.
-- Only the player's own WoW accounts: this one and those the Windows script brings from this computer's WTF folders
-- (their ids kept); a character is one of theirs when it logged in on one of them (each account keeps the ones that
-- logged in there, mine; the script brings the others'), or the gold tracker has it on one of those accounts. Nothing goes to the group any more (a party's addons could read it: signed, not hidden), only the hidden
-- channel and whispers to those characters; no "is this one of yours?" question (a friend once said yes stayed
-- trusted). Once (KEY_GEN): a new key (a friend trusted before knew the old one), and what came from accounts that are
-- not the player's dropped (the gold tracker's characters and accounts, their stock, the mail module's own list).

local ADDON, ns = ...
local L = ns.L
local M, C, Gd, Pr = ns.Mail, ns.Craft, ns.Money, ns.Prices
local AF = ns.AltFriends
local SCm = ns.SavedChat -- (the saved chat messages: Modules/SavedChat, loaded before)
local SPm = ns.SavedProfs -- (the saved professions: Modules/SavedProfs, loaded before)
local Id = ns.Id
if not (M or C or Gd or Pr) then return end

local issecret = issecretvalue or function() return false end
local floor, max = math.floor, math.max

local PREFIX = "ClaraSync"
local PART = 230              -- a message's text, at most (the game takes 255 with our marks)
local HELLO_AGAIN = 60        -- the same character greeted at most this often
local CHAR_EVERY = 120        -- a character's bags sent at most this often (the bank closed: at once)
local SEND_EVERY = 0.12       -- between two messages
local CHUNK = 150             -- entries in one message, at most (a scan's prices: several messages)
local THROTTLED = { [3] = true, [8] = true, [11] = true } -- (the game's SendAddonMessageResult: throttled, locked)
local KEY_GEN = 1             -- the key's generation: 1, made again once the sync kept to the player's own accounts

local S = {}
ns.Sync = S

---------------------------------------------------------------------------
-- Its own saved data (ClaraSyncDB): the key, the characters trusted, those declined; on or off
---------------------------------------------------------------------------
local sdb
local function Clean(db)
  db = type(db) == "table" and db or {}
  local function Set(t)
    local out = {}
    for k, v in pairs(type(t) == "table" and t or {}) do if type(k) == "string" and v == true then out[k] = true end end
    return out
  end
  -- (the friends list's characters, copied here at logout for the Windows script, which carries this file's part)
  local friends = { list = {}, gone = {} }
  local f = type(db.friends) == "table" and db.friends or {}
  for key, rec in pairs(type(f.list) == "table" and f.list or {}) do
    if type(key) == "string" and type(rec) == "table" and type(rec.n) == "string" then
      friends.list[key] = { n = rec.n, t = type(rec.t) == "number" and rec.t or 0 }
    end
  end
  for key, at in pairs(type(f.gone) == "table" and f.gone or {}) do
    if type(key) == "string" and type(at) == "number" then friends.gone[key] = at end
  end
  -- (the world map's place and size shared between the player's accounts: { map = { x, y, s, t, ref } })
  local layout = {}
  local lm = type(db.layout) == "table" and db.layout.map
  if type(lm) == "table" and type(lm.t) == "number" and (lm.x == nil or type(lm.x) == "number")
    and (lm.y == nil or type(lm.y) == "number") and (lm.s == nil or type(lm.s) == "number") then
    layout.map = { x = lm.x, y = lm.y, s = lm.s, t = lm.t, ref = lm.ref == true or nil }
  end
  -- (the profession cooldowns' settings shared between the owner's accounts: { timers = { {s, c, u} }, hidden = set, t })
  local pcd
  local pc = db.pcd
  if type(pc) == "table" and type(pc.t) == "number" then
    local timers, hidden
    if type(pc.timers) == "table" then
      timers = {}
      for _, tm in ipairs(pc.timers) do
        if type(tm) == "table" and type(tm.s) == "number" and type(tm.c) == "string" and tm.c:match("^%x%x%x%x%x%x$") then
          timers[#timers + 1] = { s = tm.s, c = tm.c, u = tm.u == "m" and "m" or "h" }
        end
      end
    end
    if type(pc.hidden) == "table" then
      hidden = {}
      for k, v in pairs(pc.hidden) do if type(k) == "string" and v == true then hidden[k] = true end end
    end
    pcd = { timers = timers, hidden = hidden, t = pc.t }
  end
  return { pcd = pcd, layout = layout, key = type(db.key) == "string" and #db.key >= 8 and db.key or nil, trusted = Set(db.trusted),
    declined = Set(db.declined), off = db.off == true or nil, own = Set(db.own),
    mine = Set(db.mine), ownChars = Set(db.ownChars), gen = type(db.gen) == "number" and db.gen or 0, friends = friends }
end

local CHARS = "abcdefghijklmnopqrstuvwxyz0123456789"
local function Random(n)
  local out = {}
  for i = 1, n do
    local k = math.random(1, #CHARS)
    out[i] = CHARS:sub(k, k)
  end
  return table.concat(out)
end

function S.On() return sdb ~= nil and not sdb.off end

---------------------------------------------------------------------------
-- Hashing (not a lock: it keeps out what is not ours)
---------------------------------------------------------------------------
local Pause -- (the heavy work's pause, below: nothing outside it)
local function Hash(s)
  local h = 5381
  for i = 1, #s do
    h = (h * 33 + s:byte(i)) % 16777216
    if i % 4096 == 0 and Pause then Pause() end
  end
  return h
end
S.Hash = Hash

local function Hex(n) return ("%06x"):format(n) end

-- A value written the same way everywhere (keys in order), to compare two clients' entries
local function Canon(v)
  if type(v) ~= "table" then return tostring(v) end
  local keys = {}
  for k in pairs(v) do keys[#keys + 1] = k end
  table.sort(keys, function(a, b)
    if type(a) == type(b) then return a < b end
    return type(a) < type(b)
  end)
  local out = {}
  for i, k in ipairs(keys) do
    out[i] = tostring(k) .. "=" .. Canon(v[k])
    if i % 64 == 0 and Pause then Pause() end
  end
  return "{" .. table.concat(out, ",") .. "}"
end
S.Canon = Canon

---------------------------------------------------------------------------
-- The kinds of entries: where each is, its time, its content
--   r: a character of the mail list   c: a category   i: an item given   o: one of the account's own
--   h: a character's stock            s: a mail sent  a: the account bank p: a recipe known
--   n: an account's name (gold)       g: a character's gold, level and class (and its profession cooldowns)
--   f: a character of the friends list (added or renamed: its name; removed: when)
--   m: a saved chat message (kept: its author, text, time and channel; deleted: when)
--   x: a saved profession (kept: its crafter, rank and recipes; deleted: when)
-- d is { mail = ClaraMailDB, craft = ClaraCraftDB, money = ClaraMoneyDB, chat = ClaraSavedChatDB, profs =
-- ClaraSavedProfsDB } (this account's, or
-- another's from its file)
---------------------------------------------------------------------------
local K = {}
local ORDER = { "c", "r", "i", "o", "b", "h", "s", "a", "p", "n", "g", "v", "f", "m", "x", "w", "k" } -- (categories before the characters in them)

local function Union(a, b)
  for k in pairs(a or {}) do b[k] = true end
  return b
end

if M then
  K.r = { buckets = 8,
    keys = function(d, out) for k in pairs(d.mail.recipients) do out[k] = true end for k in pairs(d.mail.st.r) do out[k] = true end end,
    stamp = function(d, key) return d.mail.st.r[key] or 0 end,
    get = function(d, key)
      local r = d.mail.recipients[key]
      return r and { n = r.name, l = r.last, c = r.cats, t = r.note } or nil
    end,
    put = function(key, rec, at)
      local db = M.db
      if type(key) ~= "string" or not Id.IsWhole(key) then return end -- (an older Clara's first name alone: no one)
      if rec then
        local cats = {}
        for id, on in pairs(type(rec.c) == "table" and rec.c or {}) do if type(id) == "string" and on == true then cats[id] = true end end
        local note = type(rec.t) == "string" and rec.t:sub(1, M.NOTE_MAX or 120) or nil
        db.recipients[key] = { name = type(rec.n) == "string" and rec.n or key, last = type(rec.l) == "number" and rec.l or 0, cats = cats,
          note = note ~= "" and note or nil }
      else
        db.recipients[key] = nil
      end
      db.st.r[key] = at
    end,
    -- the same time on both sides (the lists from before the sync): the two put together
    union = function(key, rec)
      local r = M.db.recipients[key]
      if not (r and rec) then return rec ~= nil and not r end
      r.last = max(r.last or 0, type(rec.l) == "number" and rec.l or 0)
      for id, on in pairs(type(rec.c) == "table" and rec.c or {}) do if type(id) == "string" and on == true then r.cats[id] = true end end
      if not r.note and type(rec.t) == "string" and rec.t ~= "" then r.note = rec.t:sub(1, M.NOTE_MAX or 120) end
      return false
    end,
  }
  K.c = { buckets = 1,
    keys = function(d, out) for _, c in ipairs(d.mail.categories) do out[c.id] = true end for k in pairs(d.mail.st.c) do out[k] = true end end,
    stamp = function(d, key) return d.mail.st.c[key] or 0 end,
    get = function(d, key)
      for _, c in ipairs(d.mail.categories) do if c.id == key then return { n = c.name or false } end end
    end,
    put = function(key, rec, at)
      local db = M.db
      local at_i
      for i, c in ipairs(db.categories) do if c.id == key then at_i = i end end
      if rec then
        local name = type(rec.n) == "string" and rec.n or nil
        if at_i then db.categories[at_i].name = name else table.insert(db.categories, { id = key, name = name }) end
        local n = tonumber(tostring(key):match("^c(%d+)"))
        if n and n >= db.nextId then db.nextId = n + 1 end
      elseif at_i then
        table.remove(db.categories, at_i)
        for _, r in pairs(db.recipients) do r.cats[key] = nil end
        if db.sort == key then db.sort = "last" end
      end
      db.st.c[key] = at
    end,
  }
  K.i = { buckets = 4,
    keys = function(d, out) for k in pairs(d.mail.items) do out[k] = true end for k in pairs(d.mail.st.i) do out[k] = true end end,
    stamp = function(d, key) return d.mail.st.i[key] or 0 end,
    get = function(d, key) local a = d.mail.items[key]; return a and { cat = a.cat, who = a.who } or nil end,
    put = function(key, rec, at)
      if type(key) ~= "number" then return end
      if rec and type(rec.cat) == "string" then
        M.db.items[key] = { cat = rec.cat, who = type(rec.who) == "string" and Id.IsWhole(rec.who) and rec.who or nil }
      else
        M.db.items[key] = nil
      end
      M.db.st.i[key] = at
    end,
  }
  K.o = { buckets = 1,
    keys = function(d, out) for k in pairs(d.mail.own) do out[k] = true end for k in pairs(d.mail.st.o) do out[k] = true end end,
    stamp = function(d, key) return d.mail.st.o[key] or 0 end,
    get = function(d, key) return d.mail.own[key] and true or nil end,
    put = function(key, rec, at)
      if type(key) ~= "string" or not Id.IsWhole(key) then return end
      M.db.own[key] = rec and true or nil
      M.db.st.o[key] = at
    end,
    union = function(key, rec)
      if rec and not M.db.own[key] and Id.IsWhole(key) then M.db.own[key] = true end
      return false
    end,
  }
  -- the banks' contents (MailBank.lua): an account's lines, whole
  K.b = { buckets = 1,
    keys = function(d, out) for k in pairs(d.mail.bank or {}) do out[k] = true end for k in pairs(d.mail.st.b or {}) do out[k] = true end end,
    stamp = function(d, key) return (d.mail.st.b or {})[key] or 0 end,
    get = function(d, key)
      local rows = (d.mail.bank or {})[key]
      if not rows then return nil end
      local out = {}
      for i, row in ipairs(rows) do out[i] = { n = row.n, t = row.t } end
      return out
    end,
    put = function(key, rec, at)
      if type(key) ~= "string" then return end
      local db = M.db
      db.bank = db.bank or {}
      if type(rec) == "table" then
        local rows = {}
        for _, row in ipairs(rec) do
          if #rows >= (M.BANK_MAX or 60) then break end
          if type(row) == "table" and type(row.n) == "string" and type(row.t) == "string" then
            rows[#rows + 1] = { n = row.n:sub(1, M.BANK_NAME_MAX or 32), t = row.t:sub(1, M.NOTE_MAX or 120) }
          end
        end
        db.bank[key] = rows
      else
        db.bank[key] = nil
      end
      db.st.b = db.st.b or {}
      db.st.b[key] = at
    end,
    union = function(key, rec) -- (the same time on both sides: theirs taken when none here)
      return type(rec) == "table" and not (M.db.bank and M.db.bank[key])
    end,
  }
end

if C then
  K.h = { buckets = 8, every = CHAR_EVERY,
    keys = function(d, out) for k in pairs(d.craft.chars) do out[k] = true end end,
    stamp = function(d, key) local c = d.craft.chars[key]; return c and c.at or 0 end,
    get = function(d, key)
      local c = d.craft.chars[key]
      return c and { bags = c.bags, bank = c.bank, mail = c.mail, mailAt = c.mailAt, at = c.at, class = c.class, remote = c.remote, view = c.view, bv = c.bv } or nil
    end,
    put = function(key, rec)
      -- (by its whole name only: an older Clara's first-name entry tells no one; never this character's own)
      if type(key) ~= "string" or not Id.IsWhole(key) or key == C.me or Id.IsMe(key) or type(rec) ~= "table" then return end
      local clean = C.Clean({ chars = { [key] = rec } }).chars[key]
      if clean then C.db.chars[key] = clean end
      if clean and C.BankSeen then C.BankSeen() end -- (the bank window open: that character's bank and bags shown as they are now)
    end,
  }
  K.s = { buckets = 4,
    keys = function(d, out) for k in pairs(d.craft.sends) do out[k] = true end end,
    stamp = function(d, key) local s = d.craft.sends[key]; return s and s.at or 0 end,
    get = function(d, key) return d.craft.sends[key] end,
    put = function(key, rec)
      if type(key) ~= "string" or type(rec) ~= "table" then return end
      local clean = C.Clean({ sends = { [key] = rec } }).sends[key]
      if clean and not Id.IsWhole(clean.to) then return end -- (to a first name alone: no one can be told)
      if clean and time() - clean.at < 30 * 86400 then C.db.sends[key] = clean end
      if clean and not C.db.chars[clean.to] then
        C.db.chars[clean.to] = { bags = {}, bank = {}, mail = {}, at = 0, remote = true }
      end
    end,
  }
  K.a = { buckets = 1,
    keys = function(d, out) if next(d.craft.account) or (d.craft.accountAt or 0) > 0 then out.a = true end end,
    stamp = function(d) return d.craft.accountAt or 0 end,
    get = function(d) return { items = d.craft.account, view = d.craft.accountView } end,
    put = function(_, rec, at)
      local clean = C.Clean({ account = rec and rec.items, accountView = rec and rec.view })
      C.db.account, C.db.accountView = clean.account, clean.accountView
      C.db.accountAt = at
    end,
  }
  K.p = { buckets = 16, live = true, -- (only as they are learned: the files bring the rest)
    keys = function(d, out) for k in pairs(d.craft.recipes) do out[k] = true end end,
    stamp = function(d, key) local r = d.craft.recipes[key]; return r and r.t or 0 end,
    get = function(d, key) return d.craft.recipes[key] end,
    put = function(key, rec, at)
      if type(key) ~= "number" or type(rec) ~= "table" then return end
      local clean = C.Clean({ recipes = { [key] = rec } }).recipes[key]
      if not clean then return end
      for k in pairs(clean.w) do if not Id.IsWhole(k) then clean.w[k] = nil end end -- (who knows it: whole names only)
      local old = C.db.recipes[key]
      if old then Union(old.w, clean.w) end
      C.db.recipes[key] = clean
      C.RecipesChanged()
    end,
    -- whoever knows it, both sides' together
    union = function(key, rec)
      local old = C.db.recipes[key]
      if old and type(rec) == "table" and type(rec.w) == "table" then
        for k, on in pairs(rec.w) do if type(k) == "string" and on == true and Id.IsWhole(k) then old.w[k] = true end end
        C.RecipesChanged()
      end
      return old == nil
    end,
  }
end

if Gd then
  K.n = { buckets = 1,
    keys = function(d, out) for id in pairs(d.money.accounts) do out[id] = true end end,
    stamp = function(d, id) local a = d.money.accounts[id]; return a and a.at or 0 end,
    get = function(d, id) local a = d.money.accounts[id]; return a and { n = a.n, x = a.x, l = a.l } or nil end,
    put = function(id, rec, at)
      if type(id) ~= "string" or type(rec) ~= "table" or type(rec.n) ~= "string" or rec.n == "" then return end
      -- (an account removed on another of the player's: removed here too; this one never)
      local x = rec.x == 1 and id ~= Gd.db.me and 1 or nil
      -- (l: found to be the same account as that one, its Clara installed on another computer too: one id kept)
      local l = type(rec.l) == "string" and rec.l ~= id and not x and rec.l or nil
      Gd.db.accounts[id] = { n = rec.n:sub(1, 24), at = at, x = x, l = l }
      if l and Gd.Follow then Gd.Follow() end
      if x then
        local list = Gd.ForgetAccount(id, at, false)
        if Gd.OnDrop then Gd.OnDrop(id, list) end
      end
      if Gd.Changed then Gd.Changed() end
    end,
  }
  K.g = { buckets = 4, every = 120, -- (gold changes often: sent at most every two minutes)
    keys = function(d, out)
      for key in pairs(d.money.chars) do out[key] = true end
      for key in pairs(d.money.gone) do out[key] = true end
    end,
    stamp = function(d, key) local r = d.money.chars[key]; return r and r.at or d.money.gone[key] or 0 end,
    get = function(d, key)
      local r = d.money.chars[key]
      return r and { n = r.n, s = r.s, r = r.r, c = r.c, l = r.l, m = r.m, a = r.a, g = r.g, ru = r.ru, t = r.t } or nil
    end,
    -- (every record heard, newer or not: one of this side's characters under another id is the same account)
    saw = function(_, rec) if Gd.SameChar then Gd.SameChar(rec) end end,
    put = function(key, rec, at)
      if type(key) ~= "string" then return end
      local clean = rec and Gd.CleanChar(rec, at)
      if clean and Gd.Canon then clean.a = Gd.Canon(clean.a) end
      if clean and Gd.Dropped(clean.a) then return end -- (an account removed: nothing of it taken)
      -- (a record kept by the first name alone, from an earlier version: under the whole name, unless one newer is)
      if clean and clean.s and key == clean.n .. "-" .. clean.r then
        key = clean.n .. " " .. clean.s .. "-" .. clean.r
        local there = Gd.db.chars[key]
        if there and (there.at or 0) >= at then return end
      end
      if clean then
        Gd.db.chars[key] = clean
        Gd.db.gone[key] = nil
      else
        Gd.db.chars[key] = nil
        Gd.db.gone[key] = at
      end
      if Gd.Changed then Gd.Changed() end
    end,
  }
end

if Pr then
  -- an auction house price, by realm and Auctionator's item key: live only (a whole scan comes by the files)
  K.v = { buckets = 16, live = true, heavy = true, every = 20, -- (heavy: not even in an update asked for, a whole scan)
    wait = function() return Pr.ahOpen == true end, -- (sent once the scan is over: the auction house closed)
    keys = function(d, out) for key in pairs(d.prices.items) do out[key] = true end end,
    stamp = function(d, key) local r = d.prices.items[key]; return r and r.t or 0 end,
    get = function(d, key) local r = d.prices.items[key]; return r and { m = r.m, d = r.d, a = r.a } or nil end,
    put = function(key, rec, at) if rec then Pr.Put(key, rec, at) end end,
    union = function() return false end, -- (the same time: the same scan)
  }
end

-- The friends list's characters, every world's (AltFriends.lua: one list per ruleset): { list = key -> { name, t },
-- gone = key -> when }, keys "Ruleset|name" ("PvE|lia moon"; a list of before, no world told: "lia moon")
local function Friends()
  local list, gone
  if AF and AF.AllTables then list, gone = AF.AllTables() end
  return { list = list or {}, gone = gone or {} }
end
-- (its copy in a file: { list = key -> { n, t }, gone })
local function FriendsFrom(f)
  local out = { list = {}, gone = {} }
  for key, rec in pairs(f and f.list or {}) do out.list[key] = { name = rec.n, t = rec.t } end
  for key, at in pairs(f and f.gone or {}) do out.gone[key] = at end
  return out
end
S.friendsCame = { added = 0, removed = 0 } -- (this session, from the player's other accounts: /cl sync)
if AF and AF.Tables and AF.Put and AF.Drop then
  K.f = { buckets = 2,
    keys = function(d, out)
      for key in pairs(d.friends.list) do out[key] = true end
      for key in pairs(d.friends.gone) do out[key] = true end
    end,
    stamp = function(d, key)
      local alt = d.friends.list[key]
      if type(alt) == "table" then return tonumber(alt.t) or 0 end
      return tonumber(d.friends.gone[key]) or 0
    end,
    get = function(d, key)
      local alt = d.friends.list[key]
      return type(alt) == "table" and type(alt.name) == "string" and { n = alt.name } or nil
    end,
    -- (nothing said in the chat: /cl sync counts them)
    put = function(key, rec, at)
      local had = AF.Has and AF.Has(key)
      if rec then
        if type(rec) == "table" and AF.Put(key, rec.n, at) and not had then S.friendsCame.added = S.friendsCame.added + 1 end
      elseif AF.Drop(key, at) and had then
        S.friendsCame.removed = S.friendsCame.removed + 1
      end
    end,
  }
end

if SCm and SCm.Put then
  K.m = { buckets = 4,
    keys = function(d, out)
      for id in pairs(d.chat.msgs) do out[id] = true end
      for id in pairs(d.chat.gone) do out[id] = true end
    end,
    stamp = function(d, key)
      local m = d.chat.msgs[key]
      if type(m) == "table" then return tonumber(m.at) or 0 end
      return tonumber(d.chat.gone[key]) or 0
    end,
    get = function(d, key)
      local m = d.chat.msgs[key]
      return type(m) == "table" and { a = m.a, x = m.x, t = m.t, k = m.k, c = m.c, on = m.on } or nil
    end,
    put = function(key, rec, at) SCm.Put(key, rec, at) end,
  }
end

if SPm and SPm.Put then
  K.x = { buckets = 2,
    keys = function(d, out)
      if not d.profs then return end -- (a file without saved professions)
      for key in pairs(d.profs.rec) do out[key] = true end
      for key in pairs(d.profs.gone) do out[key] = true end
    end,
    stamp = function(d, key)
      if not d.profs then return 0 end
      local r = d.profs.rec[key]
      if type(r) == "table" then return tonumber(r.at) or 0 end
      return tonumber(d.profs.gone[key]) or 0
    end,
    get = function(d, key)
      local r = d.profs and d.profs.rec[key]
      return type(r) == "table" and { n = r.n, l = r.l, p = r.p, r = r.r, x = r.x, ic = r.ic, on = r.on, o = r.o, c = r.c,
        s = r.s } or nil
    end,
    put = function(key, rec, at) SPm.Put(key, rec, at) end,
  }
end

-- The world map's place and size, shared by the player (WorldMapMove.lua): one entry, "map"; the newest wins
K.w = { buckets = 1,
  keys = function(d, out) if d.layout and d.layout.map then out.map = true end end,
  stamp = function(d, key) local r = d.layout and d.layout.map return r and tonumber(r.t) or 0 end,
  get = function(d, key)
    local r = d.layout and d.layout.map
    return type(r) == "table" and { x = r.x, y = r.y, s = r.s, ref = r.ref } or nil
  end,
  put = function(key, rec, at)
    if key ~= "map" or type(rec) ~= "table" or not sdb then return end
    local x, y, sc = tonumber(rec.x), tonumber(rec.y), tonumber(rec.s)
    sdb.layout = sdb.layout or {}
    sdb.layout.map = { x = x, y = y, s = sc, t = at, ref = rec.ref == true or nil }
    if ns.MapLayoutCame then ns.MapLayoutCame(x, y, sc, rec.ref == true) end
  end,
}
-- (WorldMapMove.lua: the place and size given to the player's other accounts, now and through the files)
function S.ShareMapLayout(x, y, sc, ref)
  if not sdb then return false end
  sdb.layout = sdb.layout or {}
  sdb.layout.map = { x = x, y = y, s = sc, t = time(), ref = ref and true or nil }
  if S.Touched then S.Touched("w", "map") end -- (Touched: below)
  return true
end

-- The profession cooldowns' settings (ProfCooldowns.lua: the timers, the cooldowns unticked), shared by the owner's own
-- accounts only (its side decides: ns.OwnersAccount); one entry, "pcd", the newest wins
K.k = { buckets = 1,
  keys = function(d, out) if d.pcd then out.pcd = true end end,
  stamp = function(d) return d.pcd and tonumber(d.pcd.t) or 0 end,
  get = function(d) local r = d.pcd return r and { timers = r.timers, hidden = r.hidden } or nil end,
  put = function(key, rec, at)
    if key ~= "pcd" or type(rec) ~= "table" or not sdb then return end
    if not (ns.OwnersAccount and ns.OwnersAccount() == true) then return end
    local clean = Clean({ pcd = { timers = rec.timers, hidden = rec.hidden, t = at } }).pcd
    if not clean then return end
    sdb.pcd = clean
    if ns.ProfCdSettingsCame then ns.ProfCdSettingsCame(clean.timers, clean.hidden) end
  end,
}
function S.ShareProfCd(timers, hidden)
  if not sdb then return false end
  local copyT, copyH
  if type(timers) == "table" then
    copyT = {}
    for i, tm in ipairs(timers) do copyT[i] = { s = tm.s, c = tm.c, u = tm.u } end
  end
  if type(hidden) == "table" then
    copyH = {}
    for k, v in pairs(hidden) do copyH[k] = v end
  end
  sdb.pcd = { timers = copyT, hidden = copyH, t = time() }
  if S.Touched then S.Touched("k", "pcd") end
  return true
end

local function Dbs() return { mail = M and M.db, craft = C and C.db, money = Gd and Gd.db, prices = Pr and Pr.db, friends = Friends(),
  chat = SCm and SCm.db, profs = SPm and SPm.db, layout = sdb and sdb.layout, pcd = sdb and sdb.pcd } end

local function Keys(kind, d)
  local out = {}
  K[kind].keys(d, out)
  return out
end

-- The heavy work (a hello's comparison of every entry, the entries taken in): done a few milliseconds a frame, in
-- turn, one message after another, not all at once: at each hello of another account's character it held the game
-- more than half a second. A job runs at once; past its time (S.SLICE ms) it goes on in the frames after.
S.SLICE = 5
local jobs, jobNow, sliceAt = {}, nil, 0
local jobLabel = setmetatable({}, { __mode = "k" })
S.jobWorst = {} -- (kind of job -> its longest time in one frame, ms: /cl diag)
local function Clock() return debugprofilestop and debugprofilestop() or 0 end
function Pause()
  if jobNow and coroutine.running() == jobNow and Clock() - sliceAt > S.SLICE then coroutine.yield() end
end
local jobFrame = CreateFrame("Frame")
jobFrame:Hide()
local function RunJobs()
  sliceAt = Clock()
  while jobs[1] do
    local co = jobs[1]
    jobNow = co
    local t0 = Clock()
    local ok, err = coroutine.resume(co)
    jobNow = nil
    local ms, label = Clock() - t0, jobLabel[co] or "?"
    S.lastSlice = { label = label, ms = ms, at = GetTime() }
    if ms > (S.jobWorst[label] or 0) then S.jobWorst[label] = ms end
    if not ok or coroutine.status(co) == "dead" then
      table.remove(jobs, 1)
      jobLabel[co] = nil
      if not ok and geterrorhandler then geterrorhandler()(err) end
    else
      break -- (its time used: on in the next frame)
    end
    if Clock() - sliceAt > S.SLICE then break end
  end
  if jobs[1] then jobFrame:Show() else jobFrame:Hide() end
end
jobFrame:SetScript("OnUpdate", RunJobs)
local function Job(fn, label)
  local co = coroutine.create(fn)
  jobs[#jobs + 1] = co
  jobLabel[co] = label
  if #jobs == 1 and not jobNow then RunJobs() else jobFrame:Show() end
end
S.Job, S.Jobs = Job, function() return #jobs end -- (for the tests and the report)

-- An entry from elsewhere: kept if newer (an older one: left as it is)
local function Apply(kind, key, rec, at)
  local k = K[kind]
  if not k or key == nil or type(at) ~= "number" then return false end
  if rec == false then rec = nil end
  if k.saw and rec then k.saw(key, rec) end
  local mineAt = k.stamp(Dbs(), key)
  if at > mineAt then
    k.put(key, rec, at)
    return true
  elseif at == mineAt then
    if k.union then
      local take = k.union(key, rec)
      if take then k.put(key, rec, at) end
      return true
    end
    -- the same time, two contents: the same one kept on both sides (the larger, as written)
    local here = k.get(Dbs(), key)
    if rec and Canon(rec) > (here and Canon(here) or "") then k.put(key, rec, at) return true end
  end
  return false
end
S.Apply = Apply

local function Changed()
  if Gd and Gd.Dedupe then Gd.Dedupe() end -- (one character come under two names: one kept)
  if M and M.Changed then M.Changed() end
  if C and C.Changed then C.Changed() end
  if Gd and Gd.Changed then Gd.Changed() end
end

-- A whole set of entries (another account's, from its file) taken in
function S.MergeFrom(d)
  local any = false
  for _, kind in ipairs(ORDER) do
    if K[kind] then
      for key in pairs(Keys(kind, d)) do
        if Apply(kind, key, K[kind].get(d, key), K[kind].stamp(d, key)) then any = true end
      end
    end
  end
  return any
end

---------------------------------------------------------------------------
-- Comparing: each kind's entries in buckets, a number for each bucket
---------------------------------------------------------------------------
local function Bucket(key, n) return Hash(tostring(key)) % n + 1 end

-- (a character's stock, its bank seen: tens of kilobytes to write out at each hello; kept by its time, which changes
-- with it)
local printKept = {}
local function Print(key, kind, d)
  local at = K[kind].stamp(d, key)
  local kept = kind == "h" and at > 0 and printKept[key]
  if kept and kept.at == at then return kept.text end
  local rec = K[kind].get(d, key)
  local text = tostring(key) .. "=" .. at .. ":" .. Hash(rec and Canon(rec) or "-")
  if kind == "h" and at > 0 then printKept[key] = { at = at, text = text } end
  return text
end

-- full: the kinds sent only as they change too (an update asked for: the recipes), never the heavy ones (the prices)
function S.Digests(full)
  local d, out = Dbs(), {}
  for _, kind in ipairs(ORDER) do
    local k = K[kind]
    if k and (not k.live or (full and not k.heavy)) then
      local lists = {}
      for key in pairs(Keys(kind, d)) do
        Pause()
        local b = Bucket(key, k.buckets)
        lists[b] = lists[b] or {}
        table.insert(lists[b], Print(key, kind, d))
      end
      local digest = {}
      for b = 1, k.buckets do
        local list = lists[b]
        if list then table.sort(list) digest[b] = Hash(table.concat(list, ";")) else digest[b] = 0 end
      end
      out[kind] = digest
    end
  end
  return out
end

-- A bucket's entries: { { key, time, content or false }, ... }
function S.BucketEntries(kind, b)
  local d, k, list = Dbs(), K[kind], {}
  for key in pairs(Keys(kind, d)) do
    Pause()
    if Bucket(key, k.buckets) == b then list[#list + 1] = { key, k.stamp(d, key), k.get(d, key) or false } end
  end
  return list
end

---------------------------------------------------------------------------
-- Sending: signed, in parts, one part at a time (the game throttles)
---------------------------------------------------------------------------
local queue, sending = {}, false
local me, myKey, realm
local channelName, channelId

-- A character whispered to and found offline (the server's "No player named", or the game's word at once): its parts
-- still waiting dropped, and not whispered again until heard from or the friends list finds it online after a while
-- (its goodbye may never have come: the channel did not reach it). Without this, a character just logged out on
-- another account was whispered every change for minutes, each part a "No player named" line in the chat.
S.GONE_FOR = 120
S.gone = {}      -- lower-case whole name -> when found offline
S.whispered = {} -- lower-case whole name -> when last whispered (its "No player named" ours for a while)
S.TARGET_OFFLINE = 12 -- (the game's SendAddonMessageResult: the one whispered is not online)
function S.Gone(name)
  if type(name) ~= "string" or issecret(name) or name == "" then return end
  local low = name:lower()
  S.gone[low] = GetTime()
  for i = #queue, 1, -1 do
    local e = queue[i]
    if e[2] == "WHISPER" and type(e[3]) == "string" and e[3]:lower() == low then table.remove(queue, i) end
  end
  for key, how in pairs(S.heardOn) do
    local whole = S.WhisperTo and S.WhisperTo(key)
    if how == "WHISPER" and type(whole) == "string" and whole:lower() == low then
      local was = S.seen[key]
      S.seen[key] = nil
      if was and S.Presence then S.Presence(key, false) end
    end
  end
end

-- The name in the server's "No player named '%s' is currently playing", or nil
function S.NotFoundName(text)
  if issecret(text) or type(text) ~= "string" or type(ERR_CHAT_PLAYER_NOT_FOUND_S) ~= "string" then return nil end
  if not S.notFoundPattern then
    local escaped = ERR_CHAT_PLAYER_NOT_FOUND_S:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
    S.notFoundPattern = "^" .. escaped:gsub("%%%%s", "(.+)") .. "$"
  end
  return text:match(S.notFoundPattern)
end

-- Found offline lately, and not heard from since
function S.IsGone(whole, key)
  if type(whole) ~= "string" then return false end
  local at = S.gone[whole:lower()]
  if not at then return false end
  if GetTime() - at > S.GONE_FOR then S.gone[whole:lower()] = nil return false end
  local heard = key and S.seen[key]
  return not (type(heard) == "number" and heard > at)
end

local function Pump()
  local entry = queue[1]
  if not entry then sending = false return end
  local ok, result = pcall(C_ChatInfo.SendAddonMessage, PREFIX, entry[1], entry[2], entry[3])
  if ok and THROTTLED[result] then
    C_Timer.After(1.5, Pump)
    return
  end
  table.remove(queue, 1)
  if entry[2] == "WHISPER" and type(entry[3]) == "string" then
    local codes = Enum and Enum.SendAddonMessageResult
    if ok and (result == S.TARGET_OFFLINE or (codes and codes.TargetOffline ~= nil and result == codes.TargetOffline)) then
      S.Gone(entry[3])
    elseif ok then
      S.whispered[entry[3]:lower()] = GetTime()
      -- (its "No player named", if it has just logged out, hidden as the friends list's own questions' answers are)
      local AFw = ns.AltFriends and ns.AltFriends.Withheld
      if AFw and AFw.Expect then pcall(AFw.Expect, entry[3]) end
    end
  end
  C_Timer.After(SEND_EVERY, Pump)
end

local function Push(text, chatType, target)
  queue[#queue + 1] = { text, chatType, target }
  if not sending then
    sending = true
    C_Timer.After(0, Pump)
  end
end

local msgCount = 0
local Peers -- (below)

-- Compressed (LibDeflate, zlib license, in Clara's Libs): "~", the signature, then the message deflated and made safe
-- for the addon channel; a half to a third of the base64 form. Only for the characters whose Clara reads it (its hello
-- said so: z): an older Clara drops it (not base64) and gets the base64 form as before
local Deflate = LibStub and LibStub("LibDeflate", true)
-- The game's own compression (C_EncodingUtil, the same raw Deflate as LibDeflate's: checked once on a sample, read back
-- by LibDeflate): hundreds of times faster than LibDeflate's, which is written in Lua. A character's stock with its
-- bank seen (tens of kilobytes) held the game more than a second each time it was sent (every half minute while its
-- bags change, at once as the bank closes). Either side reads the other's: the same format.
local EU = C_EncodingUtil
local nativeZip
local function NativeZip()
  if nativeZip ~= nil then return nativeZip end
  nativeZip = false
  if Deflate and EU and type(EU.CompressString) == "function" and type(EU.DecompressString) == "function" then
    local sample = ("Clara Combo Points: the sync's compression checked once. "):rep(12)
    local ok, packed = pcall(EU.CompressString, sample)
    if ok and type(packed) == "string" then
      local ok2, back = pcall(Deflate.DecompressDeflate, Deflate, packed)
      nativeZip = ok2 and back == sample or false
    end
  end
  return nativeZip
end
local function Compress(raw)
  if NativeZip() then
    local ok, packed = pcall(EU.CompressString, raw)
    if ok and type(packed) == "string" then return packed end
  end
  return Deflate:CompressDeflate(raw)
end
local function Decompress(packed)
  if NativeZip() then
    local ok, raw = pcall(EU.DecompressString, packed)
    if ok and type(raw) == "string" then return raw end
  end
  return Deflate:DecompressDeflate(packed)
end
S.NativeZip = NativeZip -- (for the tests and the report)
local ZIP = "~"
S.zip = {}     -- character -> true: its Clara reads the compressed form (its last hello said so)
S.zipName = {} -- the same, by the lower-case name whispered to
-- The game's own form (NATIVE): compressed and written out by the game itself (C_EncodingUtil's CompressString and
-- EncodeBase64), read back the same way: microseconds where LibDeflate's Lua took a second for a character's stock.
-- Said in each hello (n); sent only to Claras that said it, the others get LibDeflate's form as before.
local NATIVE = "!"
S.native = {}     -- character -> true: its Clara reads the game's own form
S.nativeName = {} -- the same, by the lower-case name whispered to
local function NativeHere()
  return EU and type(EU.CompressString) == "function" and type(EU.DecompressString) == "function"
    and type(EU.EncodeBase64) == "function" and type(EU.DecodeBase64) == "function" or false
end
S.NativeHere = NativeHere
local function Reads(to, byKey, byName, peers)
  if to then return byName[tostring(to):lower()] == true end
  local any = false
  for key, at in pairs(S.seen or {}) do
    if type(at) == "number" and GetTime() - at < (S.PRESENT or 150) then
      if not byKey[key] then return false end
      any = true
    end
  end
  for _, peer in ipairs(peers or (Peers and Peers()) or {}) do
    if not byName[tostring(peer):lower()] then return false end
    any = true
  end
  return any
end
function S.CanNative(to, peers) return NativeHere() and Reads(to, S.native, S.nativeName, peers) end
function S.CanZip(to, peers)
  if not Deflate then return false end
  if to then return S.zipName[tostring(to):lower()] == true end
  -- (the hidden channel and the characters whispered with it: each one heard online must read it, and each one
  -- whispered; one not heard yet gets the base64 form until its hello comes; no one heard: the base64 form)
  local any = false
  for key, at in pairs(S.seen or {}) do
    if type(at) == "number" and GetTime() - at < (S.PRESENT or 150) then
      if not S.zip[key] then return false end
      any = true
    end
  end
  for _, peer in ipairs(peers or (Peers and Peers()) or {}) do
    if not S.zipName[tostring(peer):lower()] then return false end
    any = true
  end
  return any
end
S.sent = { zipped = 0, plain = 0, bytes = 0 } -- (this session: /cl sync)
-- A message, signed with the key and cut in parts; to: a character (whispered), or everyone (the hidden channel:
-- never the group, whose addons could read it, and whispered to the player's characters online the channel does not
-- reach: Peers, below); unsigned: the key itself, whispered
local function Send(msg, to, unsigned)
  -- (who sends it, always: its whole name and GUID, the receiver's only way to tell it; never its first name, which the
  -- game gives alone and two characters can share. Signed: its account too, a character of one of the player's accounts
  -- not known yet being taken by it)
  Id.Stamp(msg)
  if not unsigned then msg.a = msg.a or (Gd and Gd.db and Gd.db.me) or nil end
  local text
  if msg.t == "H" and NativeHere() then msg.n = 1 end -- (this one reads the game's own form)
  local raw = ns.Serialize(msg)
  -- (a hello always in the base64 form: any Clara reads it, an older one too, and learns this one is here)
  -- (the characters whispered with the channel: looked for once a message, through every character of the gold tracker)
  local peers = not to and Peers and Peers() or nil
  local zipped = not unsigned and raw and msg.t ~= "H" and S.CanZip(to, peers)
  if not unsigned and raw and msg.t ~= "H" and S.CanNative(to, peers) then
    local ok, packed = pcall(function() return EU.EncodeBase64(EU.CompressString(raw)) end)
    if ok and type(packed) == "string" and packed ~= "" then
      text = NATIVE .. Hex(Hash(sdb.key .. packed)) .. packed
      zipped = true
    end
  end
  if zipped and not text then
    local ok, packed = pcall(function() return Deflate:EncodeForWoWAddonChannel(Compress(raw)) end)
    if ok and type(packed) == "string" then text = ZIP .. Hex(Hash(sdb.key .. packed)) .. packed else zipped = false end
  end
  if not text then
    local payload = ns.Encode64(raw)
    text = (unsigned and "------" or Hex(Hash(sdb.key .. payload))) .. payload
  end
  S.sent[zipped and "zipped" or "plain"] = S.sent[zipped and "zipped" or "plain"] + 1
  S.sent.bytes = S.sent.bytes + #text
  msgCount = msgCount + 1
  local id = Random(2) .. (msgCount % 10)
  local parts = math.ceil(#text / PART)
  for i = 1, parts do
    local part = id .. i .. "/" .. parts .. ":" .. text:sub((i - 1) * PART + 1, i * PART)
    if to then
      Push(part, "WHISPER", to)
    else
      if channelId then Push(part, "CHANNEL", tostring(channelId)) end
      for _, peer in ipairs(peers or {}) do Push(part, "WHISPER", peer) end
    end
  end
end
S.Send = Send

---------------------------------------------------------------------------
-- Who is one of the player's characters
---------------------------------------------------------------------------
-- Where a whisper to a character goes: its whole name ("First Surname"; its realm after it when another), never its
-- first name alone, which finds no one on WoW Forever
local function WhisperTo(key)
  local name, where = Id.Parse(key)
  if not (name and Id.IsWhole(name)) then return nil end
  if where and where ~= realm then return name .. "-" .. where end
  return name
end
S.WhisperTo = WhisperTo

-- One of the player's own WoW accounts: this one, or one the Windows script brought from this computer
local function OwnAccount(id)
  if not id then return false end
  if Gd and Gd.Canon then id = Gd.Canon(id) end -- (an id found to be the same as another: that one's)
  if Gd and Gd.db and Gd.db.me == id then return true end
  if Gd and Gd.Dropped and Gd.Dropped(id) then return false end
  if sdb == nil then return false end
  if sdb.own[id] == true then return true end
  if Gd and Gd.Canon then for own in pairs(sdb.own) do if Gd.Canon(own) == id then return true end end end
  return false
end
S.OwnAccount = OwnAccount
-- Whether this WoW account is one of the player's own: the Windows script has brought another of the player's accounts'
-- data here (it brings a friend's account playing on this computer the auction house prices only)
function S.ThisAccountOwn()
  if not (sdb and Gd and Gd.db and Gd.db.me) then return false end
  for id in pairs(sdb.own) do
    if id ~= Gd.db.me and not (Gd.Dropped and Gd.Dropped(id)) then return true end
  end
  return false
end

-- One of the player's characters, by its key ("First Surname-Realm") and its GUID: logged in on one of the player's
-- accounts, or the gold tracker's on one of them (under that whole name with that GUID, or under its GUID alone:
-- renamed). Never by its first name.
local function Trusted(key, guid)
  if not (key and sdb and Id.IsWhole(key)) then return false end
  if sdb.mine[key] or sdb.ownChars[key] then return true end -- (logged in here, or on another of this computer's)
  local rec = Gd and Gd.db and Gd.db.chars[key]
  if rec ~= nil and not (guid and rec.g and rec.g ~= guid) then return OwnAccount(rec.a) end
  if guid and Gd and Gd.db then
    for _, r in pairs(Gd.db.chars) do
      if type(r) == "table" and r.g == guid then return OwnAccount(r.a) end
    end
  end
  return false
end
S.Trusted = Trusted

---------------------------------------------------------------------------
-- The channel: its name from the key; hidden from the chat
---------------------------------------------------------------------------
-- The player's characters on their other accounts, online (the friends list's checks say so: AltFriends.lua) and not
-- heard on the hidden channel lately: whispered to. WoW Forever's realm is many servers: a channel may not reach a
-- character on another one, a whisper does; without this, a change went over only with the files, after a logout.
S.heardOn = {} -- character (its key) -> "CHANNEL" or "WHISPER": how it was heard last
function Peers()
  local list, AF = {}, ns.AltFriends
  if not (AF and AF.Online and Gd and Gd.db and Gd.db.chars) then return list end
  for _, rec in pairs(Gd.db.chars) do
    -- (by its whole name only: a record without its surname, from an old version, cannot be whispered)
    if type(rec) == "table" and rec.n and rec.s and rec.a and rec.a ~= Gd.db.me and OwnAccount(rec.a) then
      local whole = Gd.FullName(rec)
      local key = Id.Key(whole, rec.r)
      local heard = key and S.seen[key]
      local byChannel = channelId and S.heardOn[key] == "CHANNEL" and heard and GetTime() - heard < S.PRESENT
      if key and not byChannel and (rec.r or "") == (realm or "") and AF.Online(whole) and not S.IsGone(whole, key) then
        list[#list + 1] = whole
      end
    end
  end
  -- (and the ones heard by whisper lately, by their whole name: one not in the gold tracker yet)
  local listed = {}
  for _, name in ipairs(list) do listed[name:lower()] = true end
  for key, how in pairs(S.heardOn) do
    local heard, to = S.seen[key], WhisperTo(key)
    if how == "WHISPER" and to and heard and GetTime() - heard < S.PRESENT and not listed[to:lower()]
      and not S.IsGone(to, key) then
      listed[to:lower()] = true
      list[#list + 1] = to
    end
  end
  -- (and the player's own characters in the group, connected: online for sure, whatever the friends list knows of
  -- them; known by their GUID as one of the player's accounts')
  for _, unit in ipairs(Id.GroupUnits()) do
    if unit ~= "player" and UnitIsConnected then
      local okC, connected = pcall(UnitIsConnected, unit)
      if okC and not issecret(connected) and connected == true then
        local key, guid = Id.OfUnit(unit)
        local to = key and not Id.IsMe(key) and Trusted(key, guid) and WhisperTo(key)
        local heard = to and S.seen[key]
        local byChannel = channelId and S.heardOn[key] == "CHANNEL" and heard and GetTime() - heard < S.PRESENT
        if to and not byChannel and not listed[to:lower()] then
          listed[to:lower()] = true
          list[#list + 1] = to
        end
      end
    end
  end
  return list
end
S.Peers = Peers

local function ChannelName(key) return "ClaraSync" .. Hex(Hash(key)) end

local joinTries, settleWaits = 0, 0
local function Join()
  if not S.On() then return end
  local id = GetChannelName(channelName)
  if id and id > 0 then
    local first = channelId == nil
    channelId = id
    if first then C_Timer.After(1, function() if S.Hello then S.Hello() end end) end -- (the others hear this one come)
    for i = 1, NUM_CHAT_WINDOWS or 10 do
      local frame = _G["ChatFrame" .. i]
      if frame and frame.RemoveChannel then pcall(frame.RemoveChannel, frame, channelName) end
    end
    return
  end
  -- after the game's channels and the ones the server rejoins (settled), to take the last number: never in front
  -- of the player's own (ChatPlace.lua keeps it after them too)
  local channels = ns.ChatChannels
  if channels and channels.Settled and not channels.Settled() and settleWaits < 40 then -- (2 minutes at most)
    settleWaits = settleWaits + 1
    C_Timer.After(3, Join)
    return
  end
  joinTries = joinTries + 1
  if joinTries > 6 then return end
  if select("#", GetChannelList()) == 0 and joinTries < 5 then C_Timer.After(4, Join) return end
  -- (the game's own UI joins with JoinPermanentChannel: the last resort, if the other two are not there)
  local join = JoinChannelByName or JoinTemporaryChannel or JoinPermanentChannel
  if join then pcall(join, channelName) end
  C_Timer.After(5, Join)
end

local function SetKey(key)
  if key == myKey then return end
  if channelName and LeaveChannelByName then pcall(LeaveChannelByName, channelName) end
  myKey, sdb.key = key, key
  channelName, channelId, joinTries = ChannelName(key), nil, 0
  Join()
end

-- Two keys meeting: both sides keep the smaller
local function Adopt(key)
  if type(key) == "string" and #key >= 8 and key < myKey then SetKey(key) return true end
  return false
end

local function Quiet(_, _, _, _, _, channel, ...)
  local base = select(5, ...)
  for _, s in ipairs({ channel, base }) do
    if type(s) == "string" and not issecret(s) and s:find("ClaraSync", 1, true) then return true end
  end
  return false
end
local AddFilter = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
if AddFilter then
  for _, e in ipairs({ "CHAT_MSG_CHANNEL", "CHAT_MSG_CHANNEL_NOTICE", "CHAT_MSG_CHANNEL_NOTICE_USER" }) do AddFilter(e, Quiet) end
end

---------------------------------------------------------------------------
-- Meeting: hello (the digests), the buckets that differ, each change as it comes
---------------------------------------------------------------------------
local greeted = {}    -- character -> when greeted last
S.seen = {}           -- character -> when heard last

-- Presence: each of the player's characters online says so every minute on the channel, and bye when it
-- logs out; heard within PRESENT seconds, it is online. Listeners (the alts in the friends list) hear it
-- come and go.
S.PRESENT = 150
local presenceListeners = {}
function S.OnPresence(fn) presenceListeners[#presenceListeners + 1] = fn end
function S.Presence(key, online)
  for _, fn in ipairs(presenceListeners) do pcall(fn, key, online) end
end
function S.Online(key)
  local at = S.seen[key]
  return type(at) == "number" and GetTime() - at < S.PRESENT
end

local function Hello(to)
  if not S.On() then return end
  Job(function() if S.On() then Send({ t = "H", d = S.Digests(), z = 1 }, to) end end, "hello sent")
end
S.Hello = Hello

-- f: 1, an update asked for (Update, below): everything compared, the recipes too, this one's own data read now, and
-- a hello back whatever the time, so that the asker sends what it has newer; 2, that hello back (no other asked for)
-- Two steps, with a Clara whose hello says z: for each bucket that differs, only its entries' times (L); the other
-- asks for the ones it lacks or has older (W); only those come (B). Before, the whole bucket came for one line changed.
-- An older Clara gets the whole buckets, as before.
function S.Stamps(kind, b)
  local d, k, list = Dbs(), K[kind], {}
  for key in pairs(Keys(kind, d)) do
    Pause()
    if Bucket(key, k.buckets) == b then
      local rec = k.get(d, key)
      list[#list + 1] = { key, k.stamp(d, key), Hash(rec and Canon(rec) or "-") }
    end
  end
  return list
end

local function OnHello(sender, msg, chatType)
  local to = chatType == "WHISPER" and WhisperTo(sender) or nil -- (heard by whisper: answered the same way)
  local full = msg.f == 1 or msg.f == 2
  if msg.f == 1 and S.Fresh then S.Fresh() end
  local theirs = type(msg.d) == "table" and msg.d or {}
  local mine = S.Digests(full)
  for kind, digest in pairs(mine) do
    local other = type(theirs[kind]) == "table" and theirs[kind] or {}
    for b = 1, #digest do
      if digest[b] ~= other[b] and digest[b] ~= 0 then
        if msg.z then
          Send({ t = "L", k = kind, b = b, s = S.Stamps(kind, b) }, to)
        else
          Send({ t = "B", k = kind, b = b, e = S.BucketEntries(kind, b) }, to)
        end
      end
    end
  end
  -- (a hello back, r: not answered by another; an update asked for, f 1: answered whatever the time, f 2)
  if msg.f == 1 then
    greeted[sender] = GetTime()
    Send({ t = "H", d = S.Digests(true), f = 2, z = 1 }, to)
  elseif msg.f ~= 2 and not msg.r and (not greeted[sender] or GetTime() - greeted[sender] > HELLO_AGAIN) then
    greeted[sender] = GetTime()
    if S.On() then Send({ t = "H", d = S.Digests(), z = 1, r = 1 }, to) end
  end
end

-- Its times for a bucket (L): asked for, the entries it has newer or this one lacks (W); a time equal with another
-- content too (the two kept the same way, Apply). The same entry asked of the same character once in a while only
-- (two hellos crossing: one answer)
S.ASK_AGAIN = 20
local asked = {} -- character .. kind .. key -> when asked
local function OnStamps(sender, msg, chatType)
  local k = K[msg.k]
  if not k or type(msg.s) ~= "table" then return end
  local to = chatType == "WHISPER" and WhisperTo(sender) or nil
  local d, want, now = Dbs(), {}, GetTime()
  for _, e in ipairs(msg.s) do
    Pause()
    local key, at, hash = type(e) == "table" and e[1], type(e) == "table" and e[2], type(e) == "table" and e[3]
    if key ~= nil and type(at) == "number" then
      local mineAt, take = k.stamp(d, key), false
      if at > mineAt then
        take = true
      elseif at == mineAt then
        local rec = k.get(d, key)
        take = Hash(rec and Canon(rec) or "-") ~= hash
      end
      local slot = tostring(sender) .. "|" .. msg.k .. "|" .. tostring(key)
      if take and not (asked[slot] and now - asked[slot] < S.ASK_AGAIN) then
        asked[slot] = now
        want[#want + 1] = key
      end
    end
  end
  for first = 1, #want, CHUNK do
    local part = {}
    for i = first, math.min(first + CHUNK - 1, #want) do part[#part + 1] = want[i] end
    Send({ t = "W", k = msg.k, q = part }, to) -- (q: w is the sender's name)
  end
end

-- Entries asked for (W): sent, these only
local function OnWanted(msg, chatType, sender)
  local k = K[msg.k]
  if not k or type(msg.q) ~= "table" then return end
  local to = chatType == "WHISPER" and WhisperTo(sender) or nil
  local d, list = Dbs(), {}
  for _, key in ipairs(msg.q) do
    if key ~= nil then list[#list + 1] = { key, k.stamp(d, key), k.get(d, key) or false } end
  end
  for first = 1, #list, CHUNK do
    local part = {}
    for i = first, math.min(first + CHUNK - 1, #list) do part[#part + 1] = list[i] end
    Send({ t = "B", k = msg.k, e = part }, to)
  end
end

-- (the entries asked for, forgotten after a while)
C_Timer.NewTicker(60, function()
  local now = GetTime()
  for slot, at in pairs(asked) do if now - at > S.ASK_AGAIN then asked[slot] = nil end end
end)

local function OnEntries(list, kind)
  local any = false
  for _, e in ipairs(type(list) == "table" and list or {}) do
    Pause()
    if type(e) == "table" and Apply(kind, e[1], e[2] ~= nil and e[3] or nil, e[2]) then any = true end
  end
  if any then Changed() end
end

-- A change here: out at once (a character's stock at most every two minutes)
local pending, timers, waiting = {}, {}, {}
S.WAIT_AT_MOST = 600
local FlushNow
-- (sent as a job too: a character's stock, tens of kilobytes to write out and sign)
local function Flush(kind, now) Job(function() FlushNow(kind, now) end, "sent " .. tostring(kind)) end
function FlushNow(kind, now)
  timers[kind] = nil
  local d, k, list = Dbs(), K[kind], {}
  -- (a kind that waits: the prices, while the auction house is open, a scan going on; ten minutes at most)
  if not now and k.wait and k.wait() then
    local w = waiting[kind] or { at = GetTime(), n = 0 }
    waiting[kind] = w
    w.n = w.n + 1
    if GetTime() - w.at < S.WAIT_AT_MOST and w.n * (k.every or 1) < S.WAIT_AT_MOST then
      timers[kind] = true
      C_Timer.After(k.every or 1, function() Flush(kind) end)
      return
    end
  end
  waiting[kind] = nil
  for key in pairs(pending[kind] or {}) do list[#list + 1] = { key, k.stamp(d, key), k.get(d, key) or false } end
  pending[kind] = nil
  if not S.On() then return end
  for first = 1, #list, CHUNK do
    local part = {}
    for i = first, math.min(first + CHUNK - 1, #list) do part[#part + 1] = list[i] end
    Send({ t = "B", k = kind, e = part })
  end
end

local function Touched(kind, key)
  if not (K[kind] and S.On()) then return end
  pending[kind] = pending[kind] or {}
  pending[kind][key] = true
  if not timers[kind] then
    timers[kind] = true
    C_Timer.After(K[kind].every or 1, function() Flush(kind) end)
  end
end
S.Touched = Touched

---------------------------------------------------------------------------
-- Receiving
---------------------------------------------------------------------------
local parts = {}   -- sender .. id -> { n, got, list }

local function Handle(sender, chatType, text)
  local native = text:sub(1, 1) == NATIVE
  local zipped = native or text:sub(1, 1) == ZIP
  local tag, payload, msg
  if native then
    tag, payload = text:sub(2, 7), text:sub(8)
    if not (NativeHere() and myKey) or tag ~= Hex(Hash(myKey .. payload)) then return end
    local ok, raw = pcall(function()
      local packed = EU.DecodeBase64(payload)
      return packed and EU.DecompressString(packed)
    end)
    msg = ok and type(raw) == "string" and ns.Deserialize(raw) or nil
  elseif zipped then
    -- (compressed: read only once signed with the key, nothing undone for anyone else)
    tag, payload = text:sub(2, 7), text:sub(8)
    if not (Deflate and myKey) or tag ~= Hex(Hash(myKey .. payload)) then return end
    local ok, raw = pcall(function()
      local packed = Deflate:DecodeForWoWAddonChannel(payload)
      return packed and Decompress(packed)
    end)
    msg = ok and type(raw) == "string" and ns.Deserialize(raw) or nil
  else
    tag, payload = text:sub(1, 6), text:sub(7)
    msg = ns.Deserialize(ns.Decode64(payload) or "")
  end
  if type(msg) ~= "table" then return end
  -- Who sends it: its whole name and GUID, as the message says them and as they fit the game's sender (Identity.lua);
  -- a message that does not say them (an older Clara's), or says another's: nothing taken from it
  local key, guid = Id.FromMessage(sender, msg.w, msg.g, chatType)
  if not key or Id.IsMe(key) or (guid and Id.IsMe(guid)) then return end
  if tag == "------" then
    -- the key, whispered by a character trusted
    if msg.t == "K" and chatType == "WHISPER" and Trusted(key, guid) then
      if not Adopt(msg.k) and type(msg.k) == "string" and msg.k > myKey then Send({ t = "K", k = myKey }, WhisperTo(key), true) end
      Hello()
    end
    return
  end
  if tag ~= Hex(Hash(myKey .. payload)) then
    -- not signed with our key: one of the player's own characters with another key gets ours, whispered
    if msg.t == "H" and Trusted(key, guid) then Send({ t = "K", k = myKey }, WhisperTo(key), true) end
    return
  end
  -- signed: and one of the player's own accounts' characters (a key once known elsewhere opens nothing). One not known
  -- here yet (new, or played since the files last came): signed with the key, which only the player's characters have,
  -- and naming one of the player's own accounts as its own: one of theirs (kept as such)
  if not Trusted(key, guid) then
    if type(msg.a) == "string" and not issecret(msg.a) and OwnAccount(msg.a) then sdb.ownChars[key] = true else return end
  end
  if S.asked and GetTime() - S.asked.at < 30 then S.asked.heard[key] = true end
  if msg.t == "Q" then -- (logging out)
    local was = S.seen[key]
    S.seen[key] = nil
    if was then S.Presence(key, false) end
    return
  end
  local was = S.seen[key]
  S.seen[key] = GetTime()
  S.heardOn[key] = chatType
  if not was or GetTime() - was > S.PRESENT then S.Presence(key, true) end
  -- (its Clara reads the compressed form: its hello says so each time; an older one's does not)
  if msg.t == "H" or zipped then
    local reads = (msg.z or zipped) and true or nil
    S.zip[key] = reads
    local whole = WhisperTo(key)
    if whole then S.zipName[whole:lower()] = reads end
    local readsNative = (msg.n == 1 or native) and true or nil
    S.native[key] = readsNative
    if whole then S.nativeName[whole:lower()] = readsNative end
  end
  Job(function()
    if msg.t == "H" then
      OnHello(key, msg, chatType)
    elseif msg.t == "B" and K[msg.k] then
      OnEntries(msg.e, msg.k)
    elseif msg.t == "L" then
      OnStamps(key, msg, chatType)
    elseif msg.t == "W" then
      OnWanted(msg, chatType, key)
    end
  end, "received " .. tostring(msg.t) .. (msg.k and (" " .. tostring(msg.k)) or ""))
end

local function OnAddon(prefix, text, chatType, sender)
  if prefix ~= PREFIX or type(text) ~= "string" or issecret(text) or not S.On() then return end
  local id, i, n, body = text:match("^(%w%w%d)(%d+)/(%d+):(.*)$")
  i, n = tonumber(i), tonumber(n)
  if not (id and i and n and n >= 1 and i <= n and n <= 400) then return end
  local slot = tostring(sender) .. id
  local p = parts[slot]
  if not p or p.n ~= n then
    p = { n = n, got = 0, list = {}, at = GetTime() }
    parts[slot] = p
  end
  if not p.list[i] then
    p.list[i] = body
    p.got = p.got + 1
  end
  if p.got < n then return end
  parts[slot] = nil
  Handle(sender, chatType, table.concat(p.list))
end
S.OnAddon = OnAddon -- (for the tests)

-- Parts never completed: dropped after a minute
C_Timer.NewTicker(60, function()
  for slot, p in pairs(parts) do if GetTime() - p.at > 60 then parts[slot] = nil end end
end)

---------------------------------------------------------------------------
-- The other accounts' files (the Windows script put them in this one's): merged at login
---------------------------------------------------------------------------
-- Their prices (whole scans: tens of thousands of entries) taken in a few thousand at a time, one frame after
-- another: all at once, at login, took the game past its time limit ("script ran too long")
local PRICES_STEP = 2000
local function MergePrices(files)
  local i, key, oldest = 1, nil, Pr.Oldest()
  local function Step()
    local n = 0
    while files[i] do
      local rec
      key, rec = next(files[i], key)
      if key == nil then
        i = i + 1
      else
        local clean = Pr.CleanEntry(key, rec, oldest)
        if clean then Apply("v", key, { m = clean.m, d = clean.d, a = clean.a }, clean.t) end
        n = n + 1
        if n >= PRICES_STEP then C_Timer.After(0, Step) return end
      end
    end
  end
  Step()
end
S.PRICES_STEP = PRICES_STEP

local function TakeIncoming()
  local incoming = ClaraSyncIncoming
  ClaraSyncIncoming = nil
  if type(incoming) ~= "table" then return false end
  local any = false
  local all, priceFiles = {}, {}
  for folder, src in pairs(incoming) do
    -- (an account without gold has no ClaraMoneyDB: the script copies what exists. Nothing said: it is simply left out
    -- of the gold window, which lists the accounts with characters; an old script cannot be told from it)
    if type(src) == "table" then
      all[folder] = { src = src, d = {
        mail = M and type(src.ClaraMailDB) == "table" and M.Clean(src.ClaraMailDB) or (M and M.Clean(nil)),
        craft = C and type(src.ClaraCraftDB) == "table" and C.Clean(src.ClaraCraftDB) or (C and C.Clean(nil)),
        money = Gd and Gd.Clean(src.ClaraMoneyDB),
        prices = Pr and Pr.Clean(nil), -- (taken after, a few at a time: MergePrices)
        friends = FriendsFrom(Clean(src.ClaraSyncDB).friends),
        chat = SCm and SCm.Clean(src.ClaraSavedChatDB),
        profs = SPm and SPm.Clean(src.ClaraSavedProfsDB),
        layout = Clean(src.ClaraSyncDB).layout,
        pcd = Clean(src.ClaraSyncDB).pcd,
      } }
    end
  end
  -- The accounts the player removed (here, or on another of theirs): nothing taken from their files, their characters
  -- not the player's
  local dropped, skip = {}, {}
  if Gd then
    for id, a in pairs(Gd.db and Gd.db.accounts or {}) do if a.x == 1 then dropped[id] = true end end
    for _, x in pairs(all) do
      local money = x.d.money
      for id, a in pairs(money and money.accounts or {}) do
        if a.x == 1 and id ~= money.me and not (Gd.db and id == Gd.db.me) then dropped[id] = true end
      end
    end
  end
  for _, x in pairs(all) do
    local money = x.d.money
    if money and money.me and dropped[money.me] then
      x.dropped = true
      for key, rec in pairs(money.chars or {}) do
        if type(rec) == "table" and rec.a == money.me then skip[key] = true end
      end
    end
  end
  for folder, x in pairs(all) do
    local src, d = x.src, x.d
    if not x.dropped then
      -- that account's name: its folder, as the Windows script names its part (unless the player named it)
      if Gd and d.money.me and Gd.FolderName(d.money.me, folder) then any = true end
      if d.money and d.money.me then -- (an account of this computer: the player's, and the characters played there)
        sdb.own[d.money.me] = true
        for key, rec in pairs(d.money.chars or {}) do
          if type(rec) == "table" and rec.a == d.money.me and Id.IsWhole(key) then sdb.ownChars[key] = true end
        end
      end
      if S.MergeFrom(d) then any = true end
      local prices = Pr and type(src.ClaraPricesDB) == "table" and src.ClaraPricesDB.items
      if type(prices) == "table" then priceFiles[#priceFiles + 1] = prices end
      local other = type(src.ClaraSyncDB) == "table" and Clean(src.ClaraSyncDB)
      if other then
        for id in pairs(other.own) do if not dropped[id] then sdb.own[id] = true end end
        -- (by their whole names only: an older Clara's first names tell no one)
        for key in pairs(other.mine) do if not skip[key] and Id.IsWhole(key) then sdb.ownChars[key] = true end end
        for key in pairs(other.ownChars) do if not skip[key] and Id.IsWhole(key) then sdb.ownChars[key] = true end end
        -- (the newer generation of key wins, then the smaller key)
        if other.key and (other.gen > sdb.gen or (other.gen == sdb.gen and other.key < sdb.key)) then
          sdb.key, sdb.gen = other.key, other.gen
        end
      end
    end
  end
  if #priceFiles > 0 then MergePrices(priceFiles) end
  -- (what an earlier session had of them: let go)
  for id in pairs(dropped) do sdb.own[id] = nil end
  for key in pairs(skip) do sdb.ownChars[key] = nil; sdb.trusted[key] = nil end
  return any
end
S.TakeIncoming = TakeIncoming

-- What came from accounts that are not the player's (a friend once trusted): their characters out of the gold tracker
-- (forgotten: gone everywhere), their stock out of Reverse Engineering, their names out of the mail module's own list,
-- their accounts out of the gold window. Only once this computer's accounts are known (the script brought one).
local function PurgeOthers()
  if not (Gd and Gd.db and Gd.db.chars) then return false end
  local known = false
  for id in pairs(sdb.own) do if id ~= Gd.db.me then known = true break end end
  if not known then return false end
  -- (a character's name as the mail module keys it: its whole name, lower-case; none without its surname)
  local function MailKey(rec) return rec.s and Gd.FullName(rec):lower() or nil end
  local gone, ownNames = {}, {}
  for key, rec in pairs(Gd.db.chars) do
    if rec.a and not OwnAccount(rec.a) then
      gone[#gone + 1] = key
    elseif MailKey(rec) then
      ownNames[MailKey(rec)] = true
    end
  end
  -- (a Reverse Engineering entry of the player's own, by its whole name: this character's, one played on this account
  -- or seen as theirs, one of theirs in the gold tracker. A stranger of the same first name is another key.)
  local function OwnCraft(k)
    if Id.IsMe(k) or (C and C.me == k) or sdb.mine[k] or sdb.ownChars[k] then return true end
    local r = Gd.db.chars[k]
    return type(r) == "table" and r.a ~= nil and OwnAccount(r.a)
  end
  for _, key in ipairs(gone) do
    local rec = Gd.db.chars[key]
    local mk = MailKey(rec)
    if M and M.db and M.db.own and mk and not ownNames[mk] then M.db.own[mk] = nil end
    if Gd.Forget then Gd.Forget(key) else Gd.db.chars[key] = nil end
    if C and C.db and C.db.chars[key] and not OwnCraft(key) then C.db.chars[key] = nil end
  end
  local any = #gone > 0
  for id in pairs(Gd.db.accounts or {}) do
    if not OwnAccount(id) then Gd.db.accounts[id] = nil; any = true end
  end
  return any
end
S.PurgeOthers = PurgeOthers

---------------------------------------------------------------------------
-- Start
---------------------------------------------------------------------------
local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, ...)
  if event == "CHAT_MSG_ADDON" then
    OnAddon(...)
  elseif event == "GROUP_ROSTER_UPDATE" then
    -- (a group's roster changes all the time: a hello, whispered to every character the channel does not reach, at
    -- most once a minute)
    if not S.helloSoon and GetTime() - (S.rosterHello or -HELLO_AGAIN) >= HELLO_AGAIN then
      S.helloSoon = true
      C_Timer.After(3, function()
        S.helloSoon = nil
        if IsInGroup and IsInGroup() then S.rosterHello = GetTime(); Hello() end
      end)
    end
  elseif event == "CHAT_MSG_SYSTEM" then
    -- (the server's "No player named" for a character whispered just now: logged out, not whispered again)
    local name = S.NotFoundName(...)
    local at = name and S.whispered[name:lower()]
    if at and GetTime() - at < 30 then S.Gone(name) end
  elseif event == "PLAYER_ENTERING_WORLD" then
    joinTries = 0
    C_Timer.After(5, Join)
  elseif event == "PLAYER_LOGOUT" then
    if S.MirrorFriends then S.MirrorFriends() end
    -- bye, at once (the queue would not be sent any more): the others see this one go; not at a reload (back at
    -- once: the others would see it go and come back)
    if S.reloading or not (S.On() and sdb) then return end
    local payload = ns.Encode64(ns.Serialize(Id.Stamp({ t = "Q" })))
    local text = "Qb0" .. "1/1:" .. Hex(Hash(sdb.key .. payload)) .. payload
    if channelId then pcall(C_ChatInfo.SendAddonMessage, PREFIX, text, "CHANNEL", tostring(channelId)) end
    -- (and whispered to the ones the channel does not reach: they stop whispering this one at once)
    for i, peer in ipairs(Peers()) do
      if i > 4 then break end
      pcall(C_ChatInfo.SendAddonMessage, PREFIX, text, "WHISPER", peer)
    end
  end
end)

if type(ReloadUI) == "function" then hooksecurefunc("ReloadUI", function() S.reloading = true end) end
if C_UI and type(C_UI.Reload) == "function" then hooksecurefunc(C_UI, "Reload", function() S.reloading = true end) end

-- Still here: said on the channel every minute (the others count this one online while they hear it)
C_Timer.NewTicker(60, function()
  if S.On() and channelId and #queue == 0 then Send({ t = "P" }) end
end)

-- The friends list's characters copied into this file (the Windows script carries it to the other accounts)
local function MirrorFriends()
  if not (sdb and AF and AF.AllTables) then return end
  local list, gone = AF.AllTables()
  if not list then return end
  local out = { list = {}, gone = {} }
  for key, alt in pairs(list) do
    if type(key) == "string" and type(alt) == "table" and type(alt.name) == "string" then
      out.list[key] = { n = alt.name, t = tonumber(alt.t) or 0 }
    end
  end
  for key, at in pairs(gone or {}) do if type(key) == "string" and type(at) == "number" then out.gone[key] = at end end
  sdb.friends = out
end
S.MirrorFriends = MirrorFriends

-- The player's characters on their other accounts, on this realm and in this world (the gold tracker's; one of another
-- ruleset is never met here): checked by the friends list without being in it, so that the ones online the hidden
-- channel does not reach are found and whispered to
local ownKept
local function OwnElsewhere()
  -- (kept five seconds: the friends list asks for it every two seconds)
  if ownKept and GetTime() - ownKept.at < 5 then
    local copy = {}
    for i, name in ipairs(ownKept.list) do copy[i] = name end
    return copy
  end
  local out = {}
  ownKept = { at = GetTime(), list = out }
  if not (S.On() and Gd and Gd.db and Gd.db.chars) then return out end
  for _, rec in pairs(Gd.db.chars) do
    if type(rec) == "table" and rec.n and rec.s and rec.a and rec.a ~= Gd.db.me and OwnAccount(rec.a) and (rec.r or "") == (realm or "")
      and Id.HereRuleset(Gd.FullName(rec), rec.g) ~= false then
      out[#out + 1] = Gd.FullName(rec) -- (by its whole name: a record without its surname cannot be asked)
    end
  end
  table.sort(out)
  return out
end
S.OwnElsewhere = OwnElsewhere

local function Start()
  ClaraSyncDB = Clean(ClaraSyncDB)
  sdb = ClaraSyncDB
  S.db = sdb
  if not sdb.key then sdb.key = Random(16) end
  -- (once: a new key, the trusted characters of before let go: a friend once said one of the player's knew the old)
  if sdb.gen < KEY_GEN then
    sdb.key, sdb.gen = Random(16), KEY_GEN
    sdb.trusted, sdb.declined = {}, {}
  end
  realm = Id.Realm()
  -- (the characters kept by an earlier version by their first name alone: let go. They tell no one; each comes back
  -- by its whole name: this account's as they log in, the others' from the gold tracker and the files)
  for _, set in ipairs({ sdb.mine, sdb.ownChars, sdb.trusted, sdb.declined }) do
    for key in pairs(set) do if not Id.IsWhole(key) then set[key] = nil end end
  end
  me = Id.Me() -- (its key: "First Surname-Realm")
  if me then sdb.mine[me] = true end -- (a character played on this account: the player's, for the other accounts)
  -- this WoW account's mark on the mail categories it makes (never shared with another account's)
  local sv = ns.sv
  if sv then
    sv.syncMark = sv.syncMark or Random(3)
    if M then M.idMark = "-" .. sv.syncMark end
  end
  if TakeIncoming() then Changed() end
  if PurgeOthers() then Changed() end
  MirrorFriends()
  if AF then
    AF.OnChange = function(key) Touched("f", key) end
    AF.Extras = OwnElsewhere
  end
  myKey = sdb.key
  channelName = ChannelName(myKey)
  if M then M.Touched = Touched end
  if C then
    C.Touched = Touched
    -- (a kind's changes sent now, not at its next turn: the bank just closed)
    C.SendNow = function(kind) if pending[kind] and next(pending[kind]) then Flush(kind) end end
  end
  if Gd then
    Gd.Touched = Touched
    -- (two of this computer's WoW accounts, two folders: never one, whatever character they both hold)
    Gd.Distinct = function(a, b)
      local function Here(id) return id == Gd.db.me or sdb.own[id] == true end
      return Here(a) and Here(b)
    end
    -- (an account removed: no longer one of the player's; its characters' trust let go, a first name another of the
    -- player's characters has kept)
    Gd.OnDrop = function(id, list)
      sdb.own[id] = nil
      for key, rec in pairs(list or {}) do
        sdb.ownChars[key] = nil
        sdb.trusted[key] = nil
        -- (its stock out of Reverse Engineering, its whole name out of the mail module's own list)
        if C and C.db and C.db.chars[key] and C.db.chars[key].remote then C.db.chars[key] = nil end
        if M and M.db and M.db.own and type(rec) == "table" and rec.n and rec.s then M.db.own[Gd.FullName(rec):lower()] = nil end
      end
      Changed()
    end
  end
  if Pr then Pr.Touched = Touched end
  if SCm then SCm.Touched = Touched end
  if SPm then SPm.Touched = Touched end
  if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then C_ChatInfo.RegisterAddonMessagePrefix(PREFIX) end
  for _, e in ipairs({ "CHAT_MSG_ADDON", "CHAT_MSG_SYSTEM", "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "PLAYER_LOGOUT" }) do
    events:RegisterEvent(e)
  end
  C_Timer.After(8, function() Hello() end)
end

function S.SetOn(on)
  sdb.off = not on or nil
  if on then
    joinTries = 0
    Join()
    Hello()
  elseif channelName and LeaveChannelByName then
    pcall(LeaveChannelByName, channelName)
    channelId = nil
  end
end

-- (the characters heard reading the compressed form)
local function ZipPeers()
  local n = 0
  for _ in pairs(S.zip) do n = n + 1 end
  return n
end

-- Where it stands, for its options and /cl sync
function S.Status()
  local online = 0
  for _, at in pairs(S.seen) do if GetTime() - at < 300 then online = online + 1 end end
  local trusted = 0 -- (the player's own accounts known: this one and those the script brought)
  for id in pairs(sdb.own) do if not (Gd and Gd.db and Gd.db.me == id) then trusted = trusted + 1 end end
  if Gd and Gd.db and Gd.db.me then trusted = trusted + 1 end
  local friends = 0
  for _ in pairs(Friends().list) do friends = friends + 1 end
  return { on = S.On(), channel = channelId ~= nil, online = online, trusted = trusted, key = myKey and Hex(Hash(myKey)),
    peers = #Peers(), extras = #OwnElsewhere(), friends = friends, friendsAdded = S.friendsCame.added,
    friendsRemoved = S.friendsCame.removed, sent = S.sent, zipPeers = ZipPeers() }
end

local peerGreeted = {} -- character -> when greeted last by whisper

-- This character's own data read now (its gold, its bags), and the changes waiting sent now (not in half a minute)
function S.Fresh()
  if Gd and Gd.Record then pcall(Gd.Record) end
  if C and C.ScanBags then pcall(C.ScanBags) end
  for kind in pairs(pending) do Flush(kind, true) end
end

-- An update asked for (the gold window's button): the player's characters online on their other accounts asked
-- everything at once, both ways: each sends what it has newer than this one, the whole lists compared (the recipes
-- too; never the prices, a whole scan), and this one sends what it has newer; no waiting for the usual delays. The
-- characters of the other accounts not known online are asked about first (the friends list's unseen question);
-- the ones it finds get the same a few seconds later; the player's characters in the group too. done(names, asked):
-- the ones that answered, after a few seconds (none yet: a few seconds more, a long answer takes its time), and who
-- was asked ({ whispered names }, the hidden channel joined or not)
S.UPDATE_WAIT, S.UPDATE_MORE = 8, 6 -- (then every 2 seconds, UPDATE_MORE times at most, while none answered)
function S.Update(done)
  if not (S.On() and sdb and myKey) then return false end
  S.Fresh()
  if AF and AF.AskExtras then AF.AskExtras() end
  S.asked = { at = GetTime(), heard = {} }
  local sent, asked = {}, { names = {}, channel = channelId ~= nil }
  Send({ t = "H", d = S.Digests(true), f = 1, z = 1 })
  for _, peer in ipairs(Peers()) do
    sent[peer] = true; peerGreeted[peer] = GetTime()
    asked.names[#asked.names + 1] = peer
  end
  C_Timer.After(4, function()
    for _, peer in ipairs(Peers()) do
      if not sent[peer] then
        sent[peer] = true
        peerGreeted[peer] = GetTime()
        asked.names[#asked.names + 1] = peer
        Send({ t = "H", d = S.Digests(true), f = 1, z = 1 }, peer)
      end
    end
  end)
  local more = 0
  local function Report()
    local names = {}
    for name in pairs(S.asked and S.asked.heard or {}) do names[#names + 1] = (name:gsub("%-.*$", "")) end
    if #names == 0 and more < S.UPDATE_MORE then
      more = more + 1
      C_Timer.After(2, Report)
      return
    end
    table.sort(names)
    table.sort(asked.names)
    if done then pcall(done, names, asked) end
  end
  C_Timer.After(S.UPDATE_WAIT, Report)
  return true, asked -- (who was asked right away: Force sync says so at once)
end

-- The player's characters online the channel does not reach: greeted (whispered) as they are found online, again
-- every few minutes at most; their answers come back the same way
C_Timer.NewTicker(20, function()
  if not (S.On() and sdb and myKey) then return end
  for _, peer in ipairs(Peers()) do
    local last = peerGreeted[peer]
    if not last or GetTime() - last > 300 then
      peerGreeted[peer] = GetTime()
      Hello(peer)
    end
  end
end)
S.PeerGreeted = peerGreeted -- (for the tests)

local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN")
login:SetScript("OnEvent", function(self)
  self:UnregisterEvent("PLAYER_LOGIN")
  C_Timer.After(0, Start) -- (after the mail module and Reverse Engineering have their data)
end)
