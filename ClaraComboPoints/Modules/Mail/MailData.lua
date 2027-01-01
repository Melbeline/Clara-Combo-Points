local C_Timer = ClaraTimerProxy or C_Timer; local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - the mail module's data (MailUI.lua shows it): the characters mail was sent
-- to, newest first (the names the player dragged kept where they were put, each mail sent putting
-- its name first again), and the categories each is
-- in (several at once); the account's own characters join the list as Main/alt once they reach
-- level 3. Categories: four to start with (Main/alt, Bank alt, Friend, Customer), the player's own
-- added or deleted. Items given to a category, or to a
-- character of it (stage 2), stay remembered when the category goes, doing nothing. All of it is
-- account-wide (ClaraMailDB), and passed to another account as a line of text (export / import).

local ADDON, ns = ...
local issecretvalue = issecretvalue or function() return false end
local L = ns.L

if not ns:QolRuns("mail") then return end

local M = {}
ns.Mail = M

local DEFAULTS = { "mainalt", "bankalt", "friend", "customer" } -- (their names: L.MAIL_CAT_<ID>)
local OWN_LEVEL = 3          -- the account's characters join the list as Main/alt from this level
local NAME_MAX = 32          -- a category's name, in letters
local EXPORT_PREFIX = "CCPM1:"
local MAX_IMPORT = 262144

---------------------------------------------------------------------------
-- Saved data
---------------------------------------------------------------------------
local function DefaultCategories()
  local list = {}
  for i, id in ipairs(DEFAULTS) do list[i] = { id = id } end
  return list
end

-- The time of the newest mail in the list
local function Latest(recipients)
  local t = 0
  for _, r in pairs(recipients) do
    if type(r.last) == "number" and r.last > t then t = r.last end
  end
  return t
end

-- a note on a name (the player's own words, shown over the name): at most this many letters
local NOTE_MAX = 120
M.NOTE_MAX = NOTE_MAX

-- the banks' contents: at most this many lines an account, a name this long
local BANK_MAX, BANK_NAME_MAX = 60, 32
M.BANK_MAX, M.BANK_NAME_MAX = BANK_MAX, BANK_NAME_MAX

-- the saved data checked: what is not as it should be is dropped
local function Clean(db)
  db = type(db) == "table" and db or {}
  local categories, known = {}, {}
  if type(db.categories) == "table" then
    for _, c in ipairs(db.categories) do
      if type(c) == "table" and type(c.id) == "string" and not known[c.id]
        and (c.name == nil or (type(c.name) == "string" and c.name ~= "")) then
        known[c.id] = true
        categories[#categories + 1] = { id = c.id, name = c.name }
      end
    end
  else
    categories = DefaultCategories()
    for _, c in ipairs(categories) do known[c.id] = true end
  end
  local recipients = {}
  if type(db.recipients) == "table" then
    for key, r in pairs(db.recipients) do
      if type(key) == "string" and type(r) == "table" and type(r.name) == "string" and r.name ~= "" then
        local cats = {}
        if type(r.cats) == "table" then
          for id, on in pairs(r.cats) do if known[id] and on == true then cats[id] = true end end
        end
        local note = type(r.note) == "string" and r.note:gsub("^%s+", ""):gsub("%s+$", ""):sub(1, NOTE_MAX) or ""
        recipients[key] = { name = r.name, last = type(r.last) == "number" and r.last or 0, cats = cats,
          note = note ~= "" and note or nil }
      end
    end
  end
  local items = {}
  if type(db.items) == "table" then
    for id, a in pairs(db.items) do
      if type(id) == "number" and type(a) == "table" and type(a.cat) == "string" then
        items[id] = { cat = a.cat, who = type(a.who) == "string" and a.who or nil }
      end
    end
  end
  -- the banks' contents (MailBank.lua): for each WoW account (its id, Money.lua), its characters and what each holds,
  -- in the player's order
  local bank = {}
  if type(db.bank) == "table" then
    for id, list in pairs(db.bank) do
      if type(id) == "string" and type(list) == "table" then
        local rows = {}
        for _, row in ipairs(list) do
          if #rows >= BANK_MAX then break end
          if type(row) == "table" and type(row.n) == "string" then
            local n = row.n:gsub("[\r\n|]", ""):gsub("^%s+", ""):gsub("%s+$", ""):sub(1, BANK_NAME_MAX)
            local t = type(row.t) == "string" and row.t:gsub("[\r\n|]", " "):gsub("^%s+", ""):gsub("%s+$", ""):sub(1, NOTE_MAX) or ""
            if n ~= "" or t ~= "" then rows[#rows + 1] = { n = n, t = t } end
          end
        end
        bank[id] = rows
      end
    end
  end
  -- the banks' window as the player arranged it (MailBank.lua): its columns (account ids), their width, its height
  local bankLayout
  if type(db.bankLayout) == "table" then
    local cols = {}
    for _, ids in ipairs(type(db.bankLayout.cols) == "table" and db.bankLayout.cols or {}) do
      if type(ids) == "table" and #cols < 12 then
        local col = {}
        for _, id in ipairs(ids) do if type(id) == "string" then col[#col + 1] = id end end
        if #col > 0 then cols[#cols + 1] = col end
      end
    end
    local w, h = tonumber(db.bankLayout.w), tonumber(db.bankLayout.h)
    bankLayout = { cols = cols, w = w and math.floor(w) or nil, h = h and math.floor(h) or nil }
  end
  local own = {}
  if type(db.own) == "table" then
    for key, on in pairs(db.own) do if type(key) == "string" and on == true then own[key] = true end end
  end
  -- the account's characters by their GUID: the key each was last listed under (one character, one entry)
  local guids = {}
  if type(db.guids) == "table" then
    for guid, key in pairs(db.guids) do if type(guid) == "string" and type(key) == "string" then guids[guid] = key end end
  end
  -- when each entry last changed (the sync between the WoW accounts, Modules/Sync): st[kind][key] = time
  local st = {}
  for _, kind in ipairs({ "r", "c", "i", "o", "b" }) do
    st[kind] = {}
    local from = type(db.st) == "table" and type(db.st[kind]) == "table" and db.st[kind] or {}
    for key, at in pairs(from) do
      if (type(key) == "string" or type(key) == "number") and type(at) == "number" then st[kind][key] = at end
    end
  end
  local sort = type(db.sort) == "string"
    and (db.sort == "last" or db.sort == "bycat" or db.sort == "custom" or known[db.sort]) and db.sort or "last"
  local nextId = type(db.nextId) == "number" and db.nextId >= 1 and math.floor(db.nextId) or 1
  -- the player's own arrangement of the names (dragged in the window): their keys, in order, and the time of the
  -- newest mail when it was last set (a name mailed later from another account's character: first, Order below)
  local order, seen = {}, {}
  if type(db.order) == "table" then
    for _, key in ipairs(db.order) do
      if type(key) == "string" and recipients[key] and not seen[key] then seen[key] = true; order[#order + 1] = key end
    end
  end
  local orderAt = type(db.orderAt) == "number" and db.orderAt or nil
  -- (an earlier version: My order, the arrangement with the name mailed last first, beside Last sent, newest first,
  -- the arrangement unused. One order now: the list kept as it was shown. Sorted by Last sent, newest first: the
  -- arrangement dropped; else the arrangement, the name mailed last first in it.)
  if #order > 0 and not orderAt then
    if sort == "last" then
      order = {}
    else
      local newest, at = nil, 0
      for key, r in pairs(recipients) do if r.last > at then newest, at = key, r.last end end
      if newest then
        local list = { newest }
        for _, key in ipairs(order) do if key ~= newest then list[#list + 1] = key end end
        order = list
      end
      orderAt = Latest(recipients)
    end
  end
  if sort == "custom" then sort = "last" end
  if #order == 0 then orderAt = nil end
  return { categories = categories, recipients = recipients, items = items, own = own, sort = sort, nextId = nextId,
    open = db.open == true or nil, bank = bank, bankOpen = db.bankOpen == true or nil, bankLayout = bankLayout, st = st, guids = guids, order = order, orderAt = orderAt,
    fixed = db.fixed == true or nil }
end

function M.Init()
  ClaraMailDB = Clean(ClaraMailDB)
  M.db = ClaraMailDB
end
M.Clean = Clean

-- An entry changed now (r: a character of the list, c: a category, i: an item given, o: one of the
-- account's characters); one gone keeps its time. The sync (Modules/Sync) sends it on (M.Touched).
local function Stamp(kind, key)
  if key == nil then return end
  M.db.st[kind][key] = time and time() or 0
  if M.Touched then M.Touched(kind, key) end
end
M.Stamp = Stamp

-- a name's key in the list: the character's whole name, first name and surname, lower case (the game's names are not
-- case-sensitive); nil for a first name alone, which tells no one on WoW Forever (Identity.lua)
local function Key(name)
  if type(name) ~= "string" or issecretvalue(name) then return nil end
  name = name:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
  if name == "" or not (ns.Id and ns.Id.IsWhole(name)) then return nil end
  return name:lower(), name
end
M.Key = Key

---------------------------------------------------------------------------
-- Categories
---------------------------------------------------------------------------
function M.CategoryName(id)
  for _, c in ipairs(M.db.categories) do
    if c.id == id then return c.name or L["MAIL_CAT_" .. id:upper()] or id end
  end
end

function M.Categories()
  local list = {}
  for i, c in ipairs(M.db.categories) do list[i] = { id = c.id, name = M.CategoryName(c.id) } end
  return list
end

local function Trim(text, limit)
  if type(text) ~= "string" then return nil end
  text = text:gsub("[|\n\r]", ""):gsub("^%s+", ""):gsub("%s+$", "")
  local chars = {}
  for ch in text:gmatch("[%z\1-\127\192-\255][\128-\191]*") do
    if #chars == limit then break end
    chars[#chars + 1] = ch
  end
  text = table.concat(chars)
  return text ~= "" and text or nil
end

-- Returns its id, or nil and why ("empty", "exists"). Its id ends with this WoW account's mark when
-- the sync runs (M.idMark): two accounts' new categories never share one.
function M.AddCategory(text)
  local name = Trim(text, NAME_MAX)
  if not name then return nil, "empty" end
  for _, c in ipairs(M.Categories()) do
    if c.name:lower() == name:lower() then return nil, "exists" end
  end
  local id = "c" .. M.db.nextId .. (M.idMark or "")
  M.db.nextId = M.db.nextId + 1
  table.insert(M.db.categories, { id = id, name = name })
  Stamp("c", id)
  return id
end

-- Gone from the list and from every character; the items given to it keep it, doing nothing.
function M.DeleteCategory(id)
  for i, c in ipairs(M.db.categories) do
    if c.id == id then
      table.remove(M.db.categories, i)
      for key, r in pairs(M.db.recipients) do
        if r.cats[id] then r.cats[id] = nil; Stamp("r", key) end
      end
      if M.db.sort == id then M.db.sort = "last" end
      Stamp("c", id)
      return true
    end
  end
end

-- The four first categories again, and no character in any; the items keep theirs (dormant), the
-- list of names stays. The account's characters are Main/alt again at their next login.
function M.ResetCategories()
  local gone = {}
  for _, c in ipairs(M.db.categories) do gone[c.id] = true end
  M.db.categories = DefaultCategories()
  for _, c in ipairs(M.db.categories) do gone[c.id] = true end
  for id in pairs(gone) do Stamp("c", id) end
  for key, r in pairs(M.db.recipients) do wipe(r.cats); Stamp("r", key) end
  for key in pairs(M.db.own) do Stamp("o", key) end
  wipe(M.db.own)
  M.db.sort = "last"
end

-- Every entry of the lists stamped now (a whole list replaced: reset, import)
local function StampAll(before)
  local keys = { r = {}, c = {}, i = {}, o = {} }
  for _, db in ipairs({ before, M.db }) do
    for key in pairs(db.recipients) do keys.r[key] = true end
    for _, c in ipairs(db.categories) do keys.c[c.id] = true end
    for id in pairs(db.items) do keys.i[id] = true end
    for key in pairs(db.own) do keys.o[key] = true end
  end
  for kind, list in pairs(keys) do for key in pairs(list) do Stamp(kind, key) end end
end

-- Everything as on the first day: categories, names, the items given to them.
function M.ResetAll()
  local before = M.db
  ClaraMailDB = Clean(nil)
  ClaraMailDB.open = before.open
  ClaraMailDB.st = before.st
  M.db = ClaraMailDB
  StampAll(before)
end

---------------------------------------------------------------------------
-- The characters in the list
---------------------------------------------------------------------------
-- Its entry, made if new. A name typed in lower case takes the capitals of a later one.
local function Entry(name)
  local key, shown = Key(name)
  if not key then return nil end
  local r = M.db.recipients[key]
  if not r then
    r = { name = shown, last = 0, cats = {} }
    M.db.recipients[key] = r
  elseif r.name == r.name:lower() and shown ~= shown:lower() then
    r.name = shown
  end
  return r, key
end

function M.Recipient(name)
  local key = Key(name)
  return key and M.db.recipients[key]
end

-- A mail sent: that name first, top left, the others moved one place on (the names the player dragged too: a mail
-- always puts its name first).
local clock = 0 -- (two mails in the same second keep their order)
function M.Record(name)
  local r, key = Entry(name)
  if not r then return end
  local now = time and time() or 0
  clock = math.max(clock + 0.001, now)
  if #M.db.order > 0 then
    local order = M.Arrangement() -- (the list as it is shown, this name first)
    if order[1] ~= key then order = M.Moved(order, key, order[1]) end
    M.db.order = order
  end
  r.last = clock
  if #M.db.order > 0 then M.db.orderAt = Latest(M.db.recipients) end
  Stamp("r", key)
end

function M.SetCategory(name, id, on)
  local r, key = Entry(name)
  if r and M.CategoryName(id) then
    r.cats[id] = on and true or nil
    Stamp("r", key)
  end
end

function M.HasCategory(name, id)
  local r = M.Recipient(name)
  return r ~= nil and r.cats[id] == true
end

function M.ClearCategories(name)
  local r = M.Recipient(name)
  if r then wipe(r.cats); Stamp("r", (Key(name))) end
end

---------------------------------------------------------------------------
-- The banks' contents (MailBank.lua's window): an account's lines { n = character, t = what it holds }
---------------------------------------------------------------------------
local function BankStamp(id) if Stamp then Stamp("b", id) end end -- (no sync in the Light version)
function M.BankRows(id)
  if not (M.db and type(id) == "string") then return {} end
  M.db.bank[id] = M.db.bank[id] or {}
  return M.db.bank[id]
end
local function Trim(text, max, keep)
  text = type(text) == "string" and text:gsub(keep and "[\r\n|]" or "[\r\n|]", " "):gsub("^%s+", ""):gsub("%s+$", "") or ""
  return text:sub(1, max)
end
-- A line added at the end (its name, its note), or nil past the most
function M.BankAdd(id, name, note)
  local rows = M.BankRows(id)
  if #rows >= BANK_MAX then return nil end
  rows[#rows + 1] = { n = Trim(name, BANK_NAME_MAX), t = Trim(note, NOTE_MAX) }
  BankStamp(id)
  return #rows
end
function M.BankSetName(id, i, name)
  local row = M.BankRows(id)[i]
  if not row then return false end
  row.n = Trim(name, BANK_NAME_MAX)
  BankStamp(id)
  return true
end
function M.BankSetNote(id, i, note)
  local row = M.BankRows(id)[i]
  if not row then return false end
  row.t = Trim(note, NOTE_MAX)
  BankStamp(id)
  return true
end
function M.BankRemove(id, i)
  local rows = M.BankRows(id)
  if not rows[i] then return false end
  table.remove(rows, i)
  BankStamp(id)
  return true
end
-- The line of a character (any account's): id, its index, the line
function M.BankFind(name)
  local key = type(name) == "string" and name:lower():gsub("^%s+", ""):gsub("%s+$", "")
  if not (M.db and key and key ~= "") then return nil end
  for id, rows in pairs(M.db.bank) do
    for i, row in ipairs(rows) do
      if row.n:lower() == key then return id, i, row end
    end
  end
end
-- Lines pasted (one a line: "Name = what it holds", or a tab between them; "[ACCOUNT]" or an account's name alone
-- starts that account's): added to the accounts given (sections: { name = id }), else to id; the same name in an
-- account: its note replaced. Returns how many.
function M.BankImport(text, id, sections)
  if type(text) ~= "string" then return 0 end
  local n, at = 0, id
  for line in (text .. "\n"):gmatch("(.-)\r?\n") do
    line = line:gsub("^%s+", ""):gsub("%s+$", "")
    local head = line:match("^%[(.-)%]$") or (not line:find("[=\t]") and line ~= "" and line)
    local sectionId = head and sections and sections[head:lower()]
    if sectionId then
      at = sectionId
    elseif line ~= "" and at then
      local name, note = line:match("^(.-)%s*=%s*(.*)$")
      if not name then name, note = line:match("^(.-)\t+(.*)$") end
      if name and name ~= "" then
        local rows, done = M.BankRows(at), false
        for i, row in ipairs(rows) do
          if row.n:lower() == name:lower() then M.BankSetNote(at, i, note); done = true break end
        end
        if not done and M.BankAdd(at, name, note) then done = true end
        if done then n = n + 1 end
      end
    end
  end
  return n
end

-- The player's note on a name (nil: none): its line in the banks' contents first, else the one on its name in the list
function M.Note(name)
  local _, _, row = M.BankFind(name)
  if row and row.t ~= "" then return row.t end
  local r = M.Recipient(name)
  return r and r.note or nil
end
function M.SetNote(name, text)
  local id, i = M.BankFind(name)
  if id then return M.BankSetNote(id, i, text) end -- (its line there: the same note)
  local r = M.Recipient(name)
  if not r then return false end
  text = type(text) == "string" and text:gsub("[\r\n]+", " "):gsub("^%s+", ""):gsub("%s+$", ""):sub(1, NOTE_MAX) or ""
  if text == "" then text = nil end
  if r.note == text then return true end
  r.note = text
  Stamp("r", (Key(name)))
  return true
end

function M.Remove(name)
  local key = Key(name)
  if key then M.db.recipients[key] = nil; Stamp("r", key) end
end

-- Its categories' names, in the list's order.
function M.CategoryNames(name)
  local r, names = M.Recipient(name), {}
  if not r then return names end
  for _, c in ipairs(M.Categories()) do
    if r.cats[c.id] then names[#names + 1] = c.name end
  end
  return names
end

-- The characters of a category, newest first.
function M.Members(id)
  local list = {}
  for _, r in pairs(M.db.recipients) do
    if r.cats[id] then list[#list + 1] = r end
  end
  table.sort(list, function(a, b)
    if a.last ~= b.last then return a.last > b.last end
    return a.name:lower() < b.name:lower()
  end)
  return list
end

-- The list as shown: newest first (never mailed: by name), the names the player dragged where they were put;
-- sorted by a category, its characters first (in that order among them); the character logged in left out. Returns the list and how many of
-- it are that category's.
-- (the character logged in is left out: the game sends no mail to oneself)
local function Me()
  local me = {}
  local _, guid, whole = ns.Id.Me()
  local key = Key(whole)
  if key then me[key] = true end
  if guid and M.db.guids[guid] then me[M.db.guids[guid]] = true end
  return me
end
-- The player's own arrangement (the names dragged in the window, MailUI.lua): each key's place in it. While a name is
-- dragged, M.preview: the arrangement as it would be, dropped there.
local function Places()
  local list = M.preview or M.db.order
  if type(list) ~= "table" or #list == 0 then return nil end
  local at = {}
  for i, key in ipairs(list) do at[key] = i end
  return at
end

-- The order of the list: newest first, top left (never mailed: by name). Once the player dragged a name: their
-- arrangement (each mail sent from this account putting its name first in it, M.Record), the names mailed since from
-- another account's character (the sync) before it, newest first, and the names not in it after it. While a name is
-- dragged: the arrangement as it would be, dropped there (every name of the list in it).
local function Order()
  local at = Places()
  if not at then
    return function(a, b)
      if a.last ~= b.last then return a.last > b.last end
      return a.name:lower() < b.name:lower()
    end
  end
  local since = M.preview and math.huge or (M.db.orderAt or 0)
  local place = {}
  for key, r in pairs(M.db.recipients) do place[r] = at[key] or math.huge end
  return function(a, b)
    local na, nb = a.last > since, b.last > since
    if na ~= nb then return na end
    if not na and place[a] ~= place[b] then return place[a] < place[b] end
    if a.last ~= b.last then return a.last > b.last end
    return a.name:lower() < b.name:lower()
  end
end

function M.Sorted(sort)
  sort = sort or M.db.sort
  local first, rest = {}, {}
  local me = Me()
  for key, r in pairs(M.db.recipients) do
    if not me[key] then
      if sort ~= "last" and r.cats[sort] then first[#first + 1] = r else rest[#rest + 1] = r end
    end
  end
  local Newer = Order()
  table.sort(first, Newer)
  table.sort(rest, Newer)
  local n = #first
  for _, r in ipairs(rest) do first[#first + 1] = r end
  return first, n
end

-- An entry's key in the list
function M.KeyOf(r)
  for key, e in pairs(M.db.recipients) do if e == r then return key end end
end

-- The arrangement as it is shown (every name of the list, this character's too), its keys in order
function M.Arrangement()
  local list, Before = {}, Order()
  for _, r in pairs(M.db.recipients) do list[#list + 1] = r end
  table.sort(list, Before)
  for i, r in ipairs(list) do list[i] = M.KeyOf(r) end
  return list
end

-- The arrangement with one name moved: before another one, or after it (after = true); nil: at the end
function M.Moved(order, key, target, after)
  local list = {}
  for _, k in ipairs(order) do if k ~= key then list[#list + 1] = k end end
  local at = #list + 1
  if target then
    for i, k in ipairs(list) do
      if k == target then at = after and i + 1 or i break end
    end
  end
  table.insert(list, at, key)
  return list
end

-- A name dropped: the arrangement kept (the sort chosen kept too), until the next mail puts its name first
function M.Arrange(order)
  M.db.order = order
  M.db.orderAt = Latest(M.db.recipients)
end

-- One character listed twice (its first name alone, from when the game's settings hid its surname,
-- and its whole name): one entry, under the whole name, its categories, its last mail and the
-- items given to it kept.
local function Merge(from, to, shown)
  local db = M.db
  local a = db.recipients[from]
  if from == to or not a then return false end
  local b = db.recipients[to]
  if b then
    for id in pairs(a.cats) do b.cats[id] = true end
    b.last = math.max(b.last or 0, a.last or 0)
  else
    b = a
    db.recipients[to] = b
  end
  if shown then b.name = shown end
  db.recipients[from] = nil
  if db.own[from] and not db.own[to] then db.own[to] = true; Stamp("o", to) end
  for id, item in pairs(db.items) do
    if item.who and item.who:lower() == from then item.who = b.name; Stamp("i", id) end
  end
  Stamp("r", from)
  Stamp("r", to)
  return true
end
M.Merge = Merge

-- Names an earlier version kept by a first name alone ("elle"): under the character's whole name when it can be told
-- (Identity.lua: one of the account's own, else the one character of that first name Clara knows), else out of the list
-- (/cl souris names them): a first name alone tells no one. Once the gold tracker is read (after the login).
function M.Rekey()
  local db, Id, Gd = M.db, ns.Id, ns.Money
  if not (db and Id) then return false end
  local function Own(k)
    if db.own[(Id.Name(k) or ""):lower()] then return true end
    local rec = Gd and Gd.db and Gd.db.chars and Gd.db.chars[k]
    return rec ~= nil and rec.a == Gd.db.me
  end
  local old = {}
  for key, r in pairs(db.recipients) do if not Id.IsWhole(key) then old[#old + 1] = { key, r } end end
  for _, e in ipairs(old) do
    local key, r = e[1], e[2]
    local to = Id.Migrate(key, nil, Own)
    local whole = to and Id.Name(to)
    if whole then
      Merge(key, whole:lower(), whole)
    else
      db.recipients[key] = nil
      Stamp("r", key)
      for id, item in pairs(db.items) do
        if item.who and item.who:lower() == key then item.who = nil; Stamp("i", id) end
      end
      Id.Dropped("mail", r.name or key)
    end
  end
  for key in pairs(db.own) do if not Id.IsWhole(key) then db.own[key] = nil end end
  for guid, key in pairs(db.guids) do if not Id.IsWhole(key) then db.guids[guid] = nil end end
  local order = {}
  for _, key in ipairs(db.order) do if db.recipients[key] then order[#order + 1] = key end end
  db.order = order
  return #old > 0
end

-- This character in the list as Main/alt from level 3 (once: taken off by hand, it stays off), under
-- its whole name; listed before under another name (its GUID tells), one entry again.
function M.AddOwn()
  local level = UnitLevel and UnitLevel("player")
  local _, guid, name = ns.Id.Me() -- (its whole name and GUID)
  if type(name) ~= "string" then return false end
  local key = Key(name)
  if not key then return false end
  if guid then
    local before = M.db.guids[guid]
    if before and before ~= key then Merge(before, key, name) end -- (renamed: its GUID tells)
    M.db.guids[guid] = key
  end
  if M.db.recipients[key] then M.db.recipients[key].name = name end -- (the game's capitals)
  if type(level) ~= "number" or level < OWN_LEVEL or M.db.own[key] then return false end
  M.db.own[key] = true
  Stamp("o", key)
  local r = Entry(name)
  if r then r.cats.mainalt = M.CategoryName("mainalt") and true or nil; Stamp("r", key) end
  return true
end
M.OWN_LEVEL = OWN_LEVEL

---------------------------------------------------------------------------
-- Export / import: the whole of it as one line of text (Profiles.lua's text form)
---------------------------------------------------------------------------
function M.Export()
  local d = M.db
  return EXPORT_PREFIX .. ns.Encode64(ns.Serialize({ v = 1, categories = d.categories, recipients = d.recipients,
    items = d.items, own = d.own, sort = d.sort, nextId = d.nextId, order = d.order, orderAt = d.orderAt }))
end

-- The data in a line of text, checked; nil and why when it is not one of ours.
function M.ReadExport(text)
  if type(text) ~= "string" then return nil, L.MAIL_IMPORT_BAD end
  text = text:gsub("%s", "")
  if #text > MAX_IMPORT or text:sub(1, #EXPORT_PREFIX) ~= EXPORT_PREFIX then return nil, L.MAIL_IMPORT_BAD end
  local raw = ns.Decode64(text:sub(#EXPORT_PREFIX + 1))
  local t = raw and ns.Deserialize(raw)
  if type(t) ~= "table" or t.v ~= 1 or type(t.categories) ~= "table" then return nil, L.MAIL_IMPORT_BAD end
  return Clean(t)
end

-- Replaces this account's.
function M.Import(data)
  local before = M.db
  data.open = before.open
  data.st = before.st
  ClaraMailDB = data
  M.db = ClaraMailDB
  StampAll(before)
end

---------------------------------------------------------------------------
-- Events: the saved data, the mails sent, this character joining the list
---------------------------------------------------------------------------
local sending -- the name a mail is being sent to (SendMail), recorded once it went
local watch = CreateFrame("Frame")
watch:RegisterEvent("ADDON_LOADED")
watch:SetScript("OnEvent", function(self, event, arg)
  if event == "ADDON_LOADED" then
    if arg ~= ADDON then return end
    self:UnregisterEvent("ADDON_LOADED")
    M.Init()
    self:RegisterEvent("PLAYER_LOGIN")
  elseif event == "PLAYER_LOGIN" then
    self:UnregisterEvent("PLAYER_LOGIN")
    if C_Timer and C_Timer.After then C_Timer.After(0, M.Rekey) end -- (the gold tracker read by then)
    if not M.AddOwn() and UnitLevel and (UnitLevel("player") or 0) < OWN_LEVEL then
      self:RegisterEvent("PLAYER_LEVEL_UP") -- (once level 3, not watched any more)
    end
    self:RegisterEvent("MAIL_SHOW")
  elseif event == "PLAYER_LEVEL_UP" then
    if (tonumber(arg) or 0) >= OWN_LEVEL then
      self:UnregisterEvent("PLAYER_LEVEL_UP")
      if C_Timer and C_Timer.After then C_Timer.After(0, M.AddOwn) else M.AddOwn() end -- (UnitLevel up to date)
    end
  elseif event == "MAIL_SHOW" then
    self:RegisterEvent("MAIL_SEND_SUCCESS")
    self:RegisterEvent("MAIL_FAILED")
    self:RegisterEvent("MAIL_CLOSED")
    if M.OnShow then M.OnShow() end
  elseif event == "MAIL_CLOSED" then
    self:UnregisterEvent("MAIL_SEND_SUCCESS")
    self:UnregisterEvent("MAIL_FAILED")
    self:UnregisterEvent("MAIL_CLOSED")
    sending = nil
    if M.OnClose then M.OnClose() end
  elseif event == "MAIL_SEND_SUCCESS" then
    if sending then M.Record(sending) end
    sending = nil
    if M.Changed then M.Changed() end
  elseif event == "MAIL_FAILED" then
    sending = nil
  end
end)
if SendMail then hooksecurefunc("SendMail", function(name) sending = name end) end
