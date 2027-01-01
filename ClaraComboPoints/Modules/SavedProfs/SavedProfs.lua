local C_Timer = ClaraTimerProxy or C_Timer; local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - saved professions. A profession opened from a player's link in the chat (the game's window,
-- "Tailoring [Yuna]") gets a Save button right of its rank bar: Yuna's recipes kept for good, with her rank and the
-- date; opened again later, her list is brought up to date by itself. The player's own windows are kept the same way,
-- by themselves; the recipes Reverse Engineering knows of the player's characters come in too.
-- They are shown in a tab of the professions window, under the others (the enchanting book's icon): the professions'
-- icons (greyed: nobody saved), then one profession: a Crafter name menu (the player's characters first, then the
-- others; a cross deletes the one chosen, asked first), their rank bar ("Tailoring 239/300") and the date, their
-- recipes by the game's categories with a search (a star: none of the player's characters knows it) and, clicked,
-- the recipe's detail (what it makes, its reagents with how many are in the bags, who of the player's knows it).
-- Shift held over an item: "Can be made by: Yuna, ..." in its tooltip.
-- The player's own WoW accounts share them (the sync, in game and by the Windows script); any other account keeps
-- its own.

local ADDON, ns = ...
local L = ns.L

local issecret = issecretvalue or function() return false end

---------------------------------------------------------------------------
-- The data (ClaraSavedProfsDB, this WoW account's): rec[key] = { n = the crafter's name, l = the profession's skill
-- line, p = its name, r = rank, x = rank most, ic = its icon, at = when saved (or brought up to date), on = the
-- character it was saved on, o = true: one of the player's characters, c = { the categories' names },
-- s = "recipe:category:item,..." (the recipes known: their category's place in c, the item they make) };
-- gone[key] = when deleted (so that a deletion goes to the other accounts too);
-- cache[recipe] = { o = item made, q = how many, r = { { item, count }, ... } } (reagents seen in a window: this
-- account's, not shared; the game asked first)
---------------------------------------------------------------------------
local SP = {}
ns.SavedProfs = SP

local function Str(v) return type(v) == "string" and not issecret(v) and v ~= "" and v or nil end
local function Num(v) return type(v) == "number" and not issecret(v) and v or nil end

local function CleanList(s)
  if type(s) ~= "string" then return nil end
  local out, n = {}, 0
  for id, cat, item in s:gmatch("(%d+):(%d+):(%d*)") do
    n = n + 1
    out[n] = id .. ":" .. cat .. ":" .. item
  end
  return n > 0 and table.concat(out, ",") or nil
end

local function CleanRec(r)
  if type(r) ~= "table" or not (Str(r.n) and tonumber(r.l)) then return nil end
  local s = CleanList(r.s)
  if not s then return nil end
  local c = {}
  for i, name in ipairs(type(r.c) == "table" and r.c or {}) do c[i] = Str(name) or "?" end
  return { n = r.n, l = tonumber(r.l), p = Str(r.p), r = tonumber(r.r), x = tonumber(r.x),
    ic = (type(r.ic) == "number" or Str(r.ic)) and r.ic or nil, at = tonumber(r.at) or 0, on = Str(r.on),
    o = r.o == true or nil, c = c, s = s }
end

function SP.Clean(db)
  db = type(db) == "table" and db or {}
  local out = { rec = {}, gone = {}, cache = {} }
  for key, r in pairs(type(db.rec) == "table" and db.rec or {}) do
    if type(key) == "string" then out.rec[key] = CleanRec(r) end
  end
  for key, at in pairs(type(db.gone) == "table" and db.gone or {}) do
    if type(key) == "string" and type(at) == "number" then out.gone[key] = at end
  end
  for id, x in pairs(type(db.cache) == "table" and db.cache or {}) do
    if type(id) == "number" and type(x) == "table" and type(x.r) == "table" then
      local r = {}
      for _, pair in ipairs(x.r) do
        if type(pair) == "table" and tonumber(pair[1]) and tonumber(pair[2]) then r[#r + 1] = { tonumber(pair[1]), tonumber(pair[2]) } end
      end
      out.cache[id] = { o = tonumber(x.o), q = tonumber(x.q), r = r }
    end
  end
  -- (one or the other, the newer)
  for key, at in pairs(out.gone) do
    local r = out.rec[key]
    if r then
      if r.at > at then out.gone[key] = nil else out.rec[key] = nil end
    end
  end
  return out
end

ClaraSavedProfsDB = SP.Clean(ClaraSavedProfsDB)
SP.db = ClaraSavedProfsDB

function SP.Key(name, line) return tostring(name):lower() .. "@" .. tostring(line) end

local listeners = {}
function SP.OnChange(fn) listeners[#listeners + 1] = fn end
local function Changed()
  SP.index = nil
  for _, fn in ipairs(listeners) do pcall(fn) end
end
SP.Changed = Changed

-- (the sync, when it runs: a change here sent to the player's other accounts)
local function Touched(key) if SP.Touched then pcall(SP.Touched, "x", key) end end

local function Me()
  local first, last = nil, nil
  if UnitNameUnmodified then first, last = UnitNameUnmodified("player") end
  if not first and UnitName then first = UnitName("player") end
  first, last = Str(first), Str(last)
  if not first then return nil end
  return last and (first .. " " .. last) or first
end
SP.Me = Me

-- The same crafter, rank and recipes: nothing to bring up to date
local function Same(a, b)
  return a and b and a.n == b.n and a.r == b.r and a.x == b.x and a.s == b.s and a.p == b.p
    and table.concat(a.c or {}, "\n") == table.concat(b.c or {}, "\n")
end

-- Saved (or brought up to date: only when something changed). Returns its key
function SP.Save(rec)
  rec = CleanRec(rec)
  if not rec then return nil end
  local db = SP.db
  local key = SP.Key(rec.n, rec.l)
  local old = db.rec[key]
  if Same(old, rec) then return key, false end
  rec.at = math.max(time(), (old and old.at or 0) + 1, (db.gone[key] or 0) + 1)
  rec.on = rec.on or Me()
  db.rec[key] = rec
  db.gone[key] = nil
  Touched(key)
  Changed()
  return key, true
end

function SP.Delete(key)
  local db = SP.db
  local r = db.rec[key]
  if not r then return false end
  db.rec[key] = nil
  db.gone[key] = math.max(time(), (r.at or 0) + 1)
  Touched(key)
  Changed()
  return true
end

-- From another of the player's accounts (the sync): kept if newer (Sync.lua compares the times)
function SP.Put(key, rec, at)
  local db = SP.db
  if type(key) ~= "string" or type(at) ~= "number" then return end
  local r = type(rec) == "table" and CleanRec(rec)
  if r then
    r.at = at
    db.rec[key] = r
    db.gone[key] = nil
  else
    db.rec[key] = nil
    db.gone[key] = at
  end
  Changed()
end

function SP.Count()
  local n = 0
  for _ in pairs(SP.db.rec) do n = n + 1 end
  return n
end

-- A record's recipes: { [recipe] = { cat = index, item = item } } (read once a record and time)
local parsed = setmetatable({}, { __mode = "k" })
function SP.Recipes(rec)
  if type(rec) ~= "table" then return {} end
  local p = parsed[rec]
  if p and p.s == rec.s then return p.list end
  local list = {}
  for id, cat, item in (rec.s or ""):gmatch("(%d+):(%d+):(%d*)") do
    list[tonumber(id)] = { cat = tonumber(cat), item = tonumber(item) }
  end
  parsed[rec] = { s = rec.s, list = list }
  return list
end

if not ns:QolRuns("savedprofs") then return end

---------------------------------------------------------------------------
-- The professions (their skill lines): the classic ones, in this order, then any other a record has
---------------------------------------------------------------------------
local LINES = { 171, 164, 333, 202, 165, 197, 185, 129, 186 }
local ICONS = {
  [171] = "Interface\\Icons\\Trade_Alchemy", [164] = "Interface\\Icons\\Trade_BlackSmithing",
  [333] = "Interface\\Icons\\Trade_Engraving", [202] = "Interface\\Icons\\Trade_Engineering",
  [165] = "Interface\\Icons\\Trade_LeatherWorking", [197] = "Interface\\Icons\\Trade_Tailoring",
  [185] = "Interface\\Icons\\INV_Misc_Food_15", [129] = "Interface\\Icons\\Spell_Holy_SealOfSacrifice",
  [186] = "Interface\\Icons\\Trade_Mining",
}
local TAB_ICON = "Interface\\Icons\\INV_Misc_Profession_Book_Enchanting"

local function LineName(line)
  for _, r in pairs(SP.db.rec) do if r.l == line and r.p then return r.p end end
  local api = C_TradeSkillUI
  local name = api and api.GetTradeSkillDisplayName and select(2, pcall(api.GetTradeSkillDisplayName, line))
  if Str(name) then return name end
  return L["SPROF_LINE_" .. line] or ("#" .. line)
end
SP.LineName = LineName

local function LineIcon(line)
  if ICONS[line] then return ICONS[line] end
  for _, r in pairs(SP.db.rec) do if r.l == line and r.ic then return r.ic end end
  return TAB_ICON
end

---------------------------------------------------------------------------
-- The player's characters' recipes from Reverse Engineering (sans/avec: ns.Craft), each character's by profession:
-- shown like a saved one ("virtual"), unless that character's own window saved it already
---------------------------------------------------------------------------
local function CraftDb() return ns.Craft and ns.Craft.db end

local function ShortName(key) return (tostring(key):gsub("%-.*$", "")) end

local function LineOfName(name)
  if not name then return nil end
  local low = name:lower()
  for _, line in ipairs(LINES) do if LineName(line):lower() == low then return line end end
  for _, r in pairs(SP.db.rec) do if r.p and r.p:lower() == low then return r.l end end
  return nil
end

local function Virtuals()
  local out = {}
  local db = CraftDb()
  if not (db and db.recipes and db.chars) then return out end
  local by = {} -- key -> entry
  for id, r in pairs(db.recipes) do
    if type(r) == "table" and type(r.w) == "table" and r.p then
      local line = LineOfName(r.p)
      if line then
        for who in pairs(r.w) do
          if db.chars[who] then
            local name = ShortName(who)
            local key = SP.Key(name, line)
            if not SP.db.rec[key] then
              local e = by[key]
              if not e then
                e = { key = key, n = name, l = line, p = r.p, own = true, virtual = true, at = 0, list = {} }
                by[key] = e
              end
              e.list[id] = { cat = 0, item = tonumber(r.o) }
              e.at = math.max(e.at, tonumber(r.t) or 0)
            end
          end
        end
      end
    end
  end
  for _, e in pairs(by) do out[#out + 1] = e end
  return out
end

-- Everyone saved (and the virtual ones): { key, n, l, p, r, x, at, own, virtual, rec, list }
local function Entries(line)
  local out = {}
  for key, r in pairs(SP.db.rec) do
    if not line or r.l == line then
      out[#out + 1] = { key = key, n = r.n, l = r.l, p = r.p, r = r.r, x = r.x, at = r.at, own = r.o, rec = r,
        list = SP.Recipes(r) }
    end
  end
  for _, e in ipairs(Virtuals()) do
    if not line or e.l == line then out[#out + 1] = e end
  end
  table.sort(out, function(a, b)
    if (a.own and true or false) ~= (b.own and true or false) then return a.own and true or false end
    return a.n:lower() < b.n:lower()
  end)
  return out
end
SP.Entries = Entries

-- Recipes any of the player's characters knows
local function OwnKnows(id)
  for _, r in pairs(SP.db.rec) do
    if r.o and SP.Recipes(r)[id] then return true end
  end
  local db = CraftDb()
  local r = db and db.recipes and db.recipes[id]
  if r and type(r.w) == "table" then
    for who in pairs(r.w) do if db.chars and db.chars[who] then return true end end
  end
  return false
end
SP.OwnKnows = OwnKnows

local function OwnKnowers(id)
  local names, seen = {}, {}
  for _, r in pairs(SP.db.rec) do
    if r.o and SP.Recipes(r)[id] and not seen[r.n] then seen[r.n] = true names[#names + 1] = r.n end
  end
  local db = CraftDb()
  local r = db and db.recipes and db.recipes[id]
  if r and type(r.w) == "table" then
    for who in pairs(r.w) do
      local name = ShortName(who)
      if db.chars and db.chars[who] and not seen[name] then seen[name] = true names[#names + 1] = name end
    end
  end
  table.sort(names)
  return names
end

-- Who makes an item: { name, ... } (every record, the player's characters too)
local function Makers(item)
  if not SP.index then
    local index = {}
    local function Add(it, name)
      if not it then return end
      local t = index[it]
      if not t then t = {} index[it] = t end
      t[name] = true
    end
    for _, r in pairs(SP.db.rec) do
      for _, x in pairs(SP.Recipes(r)) do Add(x.item, r.n) end
    end
    for _, e in ipairs(Virtuals()) do
      for _, x in pairs(e.list) do Add(x.item, e.n) end
    end
    SP.index = index
  end
  local t = SP.index[item]
  if not t then return nil end
  local names = {}
  for name in pairs(t) do names[#names + 1] = name end
  table.sort(names)
  return names
end
SP.Makers = Makers

---------------------------------------------------------------------------
-- The window read: who, which profession, its rank, the recipes known (their categories and items); the reagents
-- kept aside (this account's cache)
---------------------------------------------------------------------------
local function Call(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b = pcall(fn, ...)
  if ok then return a, b end
  return nil
end

local function ReadWindow()
  local api = C_TradeSkillUI
  if not (api and api.GetBaseProfessionInfo and api.GetRecipeInfo) then return nil end
  if Call(api.IsTradeSkillGuild) then return nil end
  if Call(api.IsNPCCrafting) then return nil end
  local linked, linkedName = Call(api.IsTradeSkillLinked)
  local who = linked and Str(linkedName) or (not linked and Me()) or nil
  if not who then return nil end
  local info = Call(api.GetChildProfessionInfo)
  if type(info) ~= "table" or not Num(info.professionID) or info.professionID == 0 then info = Call(api.GetBaseProfessionInfo) end
  if type(info) ~= "table" then return nil end
  local line = Num(info.parentProfessionID) or Num(info.professionID)
  if not line or line == 0 then return nil end
  local pname = Str(info.parentProfessionName) or Str(info.professionName)
  local ids = Call(api.GetAllRecipeIDs) or Call(api.GetFilteredRecipeIDs) or {}
  local cats, catAt, parts = {}, {}, {}
  local cache = SP.db.cache
  for _, id in ipairs(ids) do
    local r = Call(api.GetRecipeInfo, id)
    if type(r) == "table" and r.learned then
      local cname = nil
      local cid = Num(r.categoryID)
      if cid then
        local c = Call(api.GetCategoryInfo, cid)
        cname = type(c) == "table" and Str(c.name) or nil
      end
      cname = cname or L.SPROF_OTHER
      local at = catAt[cname]
      if not at then cats[#cats + 1] = cname at = #cats catAt[cname] = at end
      local item = nil
      local out = Call(api.GetRecipeOutputItemData, id)
      if type(out) == "table" then item = Num(out.itemID) end
      if not cache[id] then
        local sch = Call(api.GetRecipeSchematic, id, false)
        if type(sch) == "table" then
          item = item or Num(sch.outputItemID)
          local reagents = {}
          for _, slot in ipairs(type(sch.reagentSlotSchematics) == "table" and sch.reagentSlotSchematics or {}) do
            local first = type(slot.reagents) == "table" and slot.reagents[1]
            local rid = first and Num(first.itemID)
            local need = Num(slot.quantityRequired)
            if rid and need then reagents[#reagents + 1] = { rid, need } end
          end
          cache[id] = { o = item, q = Num(sch.quantityMin), r = reagents }
        end
      else
        item = item or cache[id].o
      end
      parts[#parts + 1] = ("%d:%d:%s"):format(id, at, item and tostring(item) or "")
    end
  end
  if #parts == 0 then return nil end
  local icon = Call(api.GetTradeSkillTexture, Num(info.professionID) or line)
  return { n = who, l = line, p = pname, r = Num(info.skillLevel), x = Num(info.maxSkillLevel),
    ic = (type(icon) == "number" or Str(icon)) and icon or nil, o = not linked or nil, c = cats,
    s = table.concat(parts, ",") }, linked
end
SP.ReadWindow = ReadWindow

-- The window as it is now: the player's own saved by itself; a linked one brought up to date if saved already,
-- else waiting for the Save button
SP.pending = nil
local UpdateSave -- (below)
local function Capture()
  SP.pending = nil
  local rec, linked = ReadWindow()
  if not rec then
    if UpdateSave then UpdateSave() end
    return
  end
  local key = SP.Key(rec.n, rec.l)
  if not linked or SP.db.rec[key] then
    SP.Save(rec)
  else
    SP.pending = rec
  end
  if UpdateSave then UpdateSave() end
end
SP.Capture = Capture

local token = 0
local function Soon()
  token = token + 1
  local mine = token
  C_Timer.After(0.3, function() if mine == token then Capture() end end)
end

local events = CreateFrame("Frame")
for _, e in ipairs({ "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_DATA_SOURCE_CHANGED", "TRADE_SKILL_CLOSE",
  "MODIFIER_STATE_CHANGED", "GET_ITEM_INFO_RECEIVED", "ITEM_DATA_LOAD_RESULT", "SPELL_DATA_LOAD_RESULT" }) do
  pcall(events.RegisterEvent, events, e)
end

---------------------------------------------------------------------------
-- Shift held over an item: who of the saved ones makes it
---------------------------------------------------------------------------
local function AddMakers(tip, data)
  if not (IsShiftKeyDown and IsShiftKeyDown()) then return end
  if type(data) ~= "table" then return end
  local item = Num(data.id)
  if not item then return end
  local names = Makers(item)
  if not names or #names == 0 then return end
  tip:AddLine(L.SPROF_TIP_MAKERS:format(table.concat(names, ", ")), 0.25, 1, 0.25, true)
end
SP.AddMakers = AddMakers
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
  TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tip, data) pcall(AddMakers, tip, data) end)
end

-- (Shift pressed or let go over an item: its tooltip again, the line there or gone)
local function RefreshTip()
  local tip = GameTooltip
  if not (tip and tip.IsShown and tip:IsShown()) then return end
  if tip.GetItem and not select(2, tip:GetItem()) then return end
  if tip.RefreshData then pcall(tip.RefreshData, tip) end
end

---------------------------------------------------------------------------
-- The page, in the professions window
---------------------------------------------------------------------------
local PAD = 10
local BAR_W = 10

local ui, state = {}, { line = nil, key = nil, query = "", first = 0, collapsed = {}, recipe = nil, onlyNew = nil }
SP.ui, SP.state = ui, state

local function Fold(s)
  if ns.SearchKey then return ns:SearchKey(tostring(s or "")) end
  return tostring(s or ""):lower()
end

-- A scroll bar in the game's look (the mail list's, as the saved messages have it)
local function Pieces(frame, layer, atlas)
  local top = frame:CreateTexture(nil, layer)
  top:SetAtlas(atlas .. "-top", true)
  top:SetPoint("TOPLEFT")
  local bottom = frame:CreateTexture(nil, layer)
  bottom:SetAtlas(atlas .. "-bottom", true)
  bottom:SetPoint("BOTTOMLEFT")
  local middle = frame:CreateTexture(nil, layer)
  middle:SetAtlas(atlas .. "-middle")
  middle:SetPoint("TOPLEFT", top, "BOTTOMLEFT")
  middle:SetPoint("BOTTOMRIGHT", bottom, "TOPRIGHT")
end

local function ScrollBar(parent, onScroll)
  local bar = CreateFrame("Frame", nil, parent)
  bar:SetWidth(BAR_W)
  Pieces(bar, "BACKGROUND", "minimal-scrollbar-track")
  local thumb = CreateFrame("Button", nil, bar)
  thumb:SetWidth(8)
  Pieces(thumb, "ARTWORK", "minimal-scrollbar-small-thumb")
  bar.first, bar.total, bar.shown = 0, 0, 1
  local function Most() return math.max(0, bar.total - bar.shown) end
  function bar:Set(first, total, shown)
    self.first, self.total, self.shown = first, total, math.max(1, shown)
    local h = self:GetHeight() or 0
    local most = Most()
    local size = h
    if most > 0 and h > 0 then size = math.min(h, math.max(16, math.floor(h * self.shown / total + 0.5))) end
    thumb.size = size
    thumb:SetHeight(math.max(size, 1))
    thumb:ClearAllPoints()
    thumb:SetPoint("TOP", self, "TOP", 0, -(most > 0 and (h - size) * first / most or 0))
    self:SetShown(most > 0)
  end
  local function CursorY()
    local _, y = GetCursorPosition()
    return (y or 0) / (bar:GetEffectiveScale() or 1)
  end
  thumb:SetScript("OnMouseDown", function()
    thumb.grab = { y = CursorY(), first = bar.first }
    thumb:SetScript("OnUpdate", function()
      if not IsMouseButtonDown("LeftButton") then thumb.grab = nil thumb:SetScript("OnUpdate", nil) return end
      local room = (bar:GetHeight() or 0) - (thumb.size or 0)
      if room <= 0 then return end
      local first = thumb.grab.first + math.floor((thumb.grab.y - CursorY()) * Most() / room + 0.5)
      onScroll(math.max(0, math.min(Most(), first)))
    end)
  end)
  thumb:SetScript("OnMouseUp", function() thumb.grab = nil thumb:SetScript("OnUpdate", nil) end)
  bar:EnableMouse(true)
  bar:SetScript("OnMouseDown", function()
    local top = thumb:GetTop()
    local y = CursorY()
    if top and y > top then onScroll(math.max(0, bar.first - bar.shown))
    else onScroll(math.min(Most(), bar.first + bar.shown)) end
  end)
  return bar
end

-- The rank bar in 1.15.9's look (the professions window's, ProfessionBar.lua's)
local BAR_TEX = "Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar"
local BORDER_TEX = "Interface\\PaperDollInfoFrame\\UI-Character-Skills-BarBorder"
local function ClassicBar(parent)
  local bar = CreateFrame("StatusBar", nil, parent)
  bar:SetHeight(15)
  bar:SetStatusBarTexture(BAR_TEX)
  bar:SetStatusBarColor(0, 0, 1, 0.5)
  bar:SetMinMaxValues(0, 1)
  bar:SetValue(0)
  local back = bar:CreateTexture(nil, "BACKGROUND")
  back:SetAllPoints(bar)
  back:SetColorTexture(1, 1, 1, 0.2)
  back:SetVertexColor(0, 0, 0.75, 0.5)
  local function Piece(l, r)
    local t = bar:CreateTexture(nil, "OVERLAY")
    t:SetTexture(BORDER_TEX)
    t:SetTexCoord(l, r, 0.193548, 0.774193)
    return t
  end
  local left, right = Piece(0.007843, 0.043137), Piece(0.043137, 0.007843)
  left:SetSize(9, 19)
  left:SetPoint("LEFT", bar, "LEFT", -2, 0)
  right:SetSize(9, 19)
  right:SetPoint("RIGHT", bar, "RIGHT", 3, 0)
  local mid = Piece(0.113726, 0.1490196)
  mid:SetPoint("TOPLEFT", left, "TOPRIGHT")
  mid:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
  bar.text = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  bar.text:SetPoint("CENTER", bar, "CENTER", 0, 1)
  return bar
end

local function Selected()
  if not state.key then return nil end
  for _, e in ipairs(Entries(state.line)) do if e.key == state.key then return e end end
  return nil
end
SP.Selected = Selected

-- Items and spells whose data the client has not loaded yet (their name read "#3858" before): asked for, the page
-- drawn again as each comes (GET_ITEM_INFO_RECEIVED, ITEM_DATA_LOAD_RESULT, SPELL_DATA_LOAD_RESULT)
-- Each asked for once a session only: one the client never gives (its answer a failure) asked again at each redraw
-- drew the page again and again, the rows hidden and shown under the mouse, a click on a recipe lost.
local waitItem, waitSpell, askedItem, askedSpell = {}, {}, {}, {}
SP.waitItem, SP.waitSpell = waitItem, waitSpell
local function WantItem(id)
  if not id or askedItem[id] then return end
  askedItem[id], waitItem[id] = true, true
  if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
end
local function WantSpell(id)
  if not id or askedSpell[id] then return end
  askedSpell[id], waitSpell[id] = true, true
  if C_Spell and C_Spell.RequestLoadSpellData then pcall(C_Spell.RequestLoadSpellData, id) end
end
local function ItemName(id)
  local name = id and C_Item and C_Item.GetItemNameByID and Str(Call(C_Item.GetItemNameByID, id)) or nil
  if id and not name then WantItem(id) end
  return name
end
SP.ItemName = ItemName

-- A recipe's name, icon and link (the game's, asked again until they come)
local function RecipeLook(id, item)
  local api = C_TradeSkillUI
  local r = api and Call(api.GetRecipeInfo, id)
  local name = type(r) == "table" and Str(r.name) or nil
  local icon = type(r) == "table" and r.icon or nil
  if not name and C_Spell and C_Spell.GetSpellName then
    name = Str(Call(C_Spell.GetSpellName, id))
    if not name then WantSpell(id) end
  end
  if not name and item then name = ItemName(item) end
  if not icon and item and C_Item and C_Item.GetItemIconByID then icon = Call(C_Item.GetItemIconByID, item) end
  return name or ("#" .. id), icon or 134400
end
SP.RecipeLook = RecipeLook

-- A recipe's description, as the game's recipe sheet shows it (its spell's); "" while not loaded (asked for)
local function Description(id)
  local text = C_Spell and C_Spell.GetSpellDescription and Str(Call(C_Spell.GetSpellDescription, id)) or nil
  if not text then WantSpell(id) end
  return text or ""
end

-- The rows: the categories (folded or not) and their recipes, filtered by the search (and by the filter: only the
-- recipes none of the player's characters knows)
local function Rows(e)
  local rows = {}
  if not e then return rows end
  local cats = (e.rec and e.rec.c) or {}
  local groups, order = {}, {}
  local query = Fold(state.query or "")
  for id, x in pairs(e.list) do
    local name, icon = RecipeLook(id, x.item)
    local new = not e.own and not OwnKnows(id)
    if (query == "" or Fold(name):find(query, 1, true)) and (not state.onlyNew or new) then
      local cname = cats[x.cat] or L.SPROF_OTHER
      local g = groups[cname]
      if not g then
        g = { name = cname, at = (x.cat and x.cat > 0) and x.cat or 9999, list = {} }
        groups[cname] = g
        order[#order + 1] = g
      end
      g.list[#g.list + 1] = { id = id, item = x.item, name = name, icon = icon, new = new }
    end
  end
  table.sort(order, function(a, b) if a.at ~= b.at then return a.at < b.at end return a.name < b.name end)
  for _, g in ipairs(order) do
    table.sort(g.list, function(a, b) return a.name < b.name end)
    rows[#rows + 1] = { head = true, name = g.name, count = #g.list }
    if not state.collapsed[g.name] or query ~= "" then
      for _, r in ipairs(g.list) do rows[#rows + 1] = r end
    end
  end
  return rows
end
SP.Rows = Rows

local Refresh

---------------------------------------------------------------------------
-- The profession's page, drawn as the game's crafting page (Blizzard_Professions: ProfessionsCraftingPageTemplate, its
-- Camelot look): its rank bar at the top (the game's own), the recipe list at the left (ProfessionsRecipeListTemplate's
-- look: its background, its search box and Filter, gold category headers that fold, the recipes in white, the one
-- chosen and the one under the mouse lit as the game's), the recipe sheet at its right (SchematicFormCraftingTemplate's
-- look: the profession's art, the recipe's round icon, its name and description, "Reagents:" and a slot for each, as the
-- game's, the details under them); the crafter's menu and Back where the game has its Create buttons.
---------------------------------------------------------------------------
local HEAD_H, ROW_H2 = 25, 20

-- The profession as the game's art names it (Enum.Profession): its rank bar's fill and its sheet's art
local KITS = { [171] = "Alchemy", [164] = "Blacksmithing", [333] = "Enchanting", [202] = "Engineering", [165] = "Leatherworking",
  [197] = "Tailoring", [185] = "Cooking", [129] = "FirstAid", [186] = "Mining", [182] = "Herbalism", [393] = "Skinning", [356] = "Fishing" }
local function ProfInfo(e)
  local kit = KITS[e.l]
  return { profession = kit and Enum and Enum.Profession and Enum.Profession[kit] or nil, professionName = e.p or LineName(e.l),
    skillLevel = tonumber(e.r) or 0, maxSkillLevel = tonumber(e.x) or 0, skillModifier = 0, professionID = e.l, parentProfessionID = e.l }
end
local function SheetArt(e)
  if Professions and Professions.GetProfessionBackgroundAtlas then
    local ok, atlas = pcall(Professions.GetProfessionBackgroundAtlas, ProfInfo(e))
    if ok and type(atlas) == "string" then return atlas end
  end
  return "Professions-Recipe-Background"
end

-- A category's header, as the game's (ProfessionsRecipeListCategoryTemplate: the list header's look and behavior, its
-- title gold, lit under the mouse; its fold button)
local function HeaderRow(parent)
  local ok, row = pcall(CreateFrame, "Button", nil, parent, "ListHeaderVisualTemplate, ListHeaderCodeTemplate")
  if not ok or not row then
    row = CreateFrame("Button", nil, parent)
    row.ButtonText = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    row.ButtonText:SetPoint("LEFT", 8, 0)
    row:SetFontString(row.ButtonText)
  end
  row:SetHeight(HEAD_H)
  row.head = true
  if row.SetTitleColor and NORMAL_FONT_COLOR then
    pcall(row.SetTitleColor, row, false, NORMAL_FONT_COLOR)
  elseif row.ButtonText and row.ButtonText.SetTextColor then
    row.ButtonText:SetTextColor(1, 0.82, 0)
  end
  if row.CollapseButton then
    row.CollapseButton:SetScript("OnClick", function() if row:GetScript("OnClick") then row:GetScript("OnClick")(row) end end)
  end
  return row
end

local function RecipeRowNew(parent)
  local row = CreateFrame("Button", nil, parent)
  row:SetHeight(ROW_H2)
  row.Label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight_NoShadow")
  row.Label:SetPoint("LEFT", row, "LEFT", 21, 0)
  row.Label:SetPoint("RIGHT", row, "RIGHT", -20, 0)
  row.Label:SetJustifyH("LEFT")
  row.Label:SetWordWrap(false)
  row.SelectedOverlay = row:CreateTexture(nil, "OVERLAY", nil, 2)
  row.SelectedOverlay:SetAtlas("Professions_Recipe_Active", true)
  row.SelectedOverlay:SetPoint("CENTER", 0, -1)
  row.SelectedOverlay:Hide()
  row.HighlightOverlay = row:CreateTexture(nil, "HIGHLIGHT")
  row.HighlightOverlay:SetAtlas("Professions_Recipe_Hover", true)
  row.HighlightOverlay:SetPoint("CENTER", 0, -1)
  row.HighlightOverlay:SetAlpha(0.5)
  row.star = row:CreateTexture(nil, "OVERLAY")
  row.star:SetSize(14, 13)
  row.star:SetPoint("RIGHT", row, "RIGHT", -4, 0)
  row.star:SetAtlas("auctionhouse-icon-favorite")
  return row
end

local function RowClicked(self)
  local r = self.data
  if not r then return end
  if r.head then
    state.collapsed[r.name] = not state.collapsed[r.name] or nil
  else
    state.recipe = r.id
    if IsModifiedClick and IsModifiedClick("CHATLINK") and ChatEdit_InsertLink then
      local link = C_Spell and C_Spell.GetSpellLink and Call(C_Spell.GetSpellLink, r.id)
      if link then ChatEdit_InsertLink(link) end
    end
  end
  Refresh()
end
local function RowEnter(self)
  local r = self.data
  if not (r and not r.head and r.new) then return end
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:SetText(r.name, 1, 1, 1)
  GameTooltip:AddLine(L.SPROF_NEW_TIP, nil, nil, nil, true)
  GameTooltip:Show()
end

-- A pool of rows of each kind, laid from the top as far as the list goes (headers 25 high, recipes 20)
local function ShowRows()
  local e = Selected()
  local rows = Rows(e)
  ui.heads, ui.recipes = ui.heads or {}, ui.recipes or {}
  -- (the rows kept shown as they are drawn again, the unused ones hidden after: a row hidden and shown again under the
  -- mouse lost the click being made on it)
  for _, r in ipairs(ui.heads) do r.data = nil end
  for _, r in ipairs(ui.recipes) do r.data = nil end
  local h = ui.list:GetHeight() or 0
  if h <= 0 then h = 400 end
  -- (the rows that fit from the first one shown)
  local function Fits(first)
    local used, n = 0, 0
    for i = first + 1, #rows do
      local rh = rows[i].head and HEAD_H or ROW_H2
      if used + rh > h then break end
      used, n = used + rh, n + 1
    end
    return n
  end
  local most = #rows
  for first = 0, #rows do
    if first + Fits(first) >= #rows then most = first break end
  end
  state.first = math.max(0, math.min(state.first, most))
  local shown = Fits(state.first)
  local y, nh, nr = 0, 0, 0
  for i = state.first + 1, state.first + shown do
    local r = rows[i]
    local row
    if r.head then
      nh = nh + 1
      row = ui.heads[nh] or HeaderRow(ui.list)
      ui.heads[nh] = row
      local title = r.name -- (no count: as the game's)
      local region = (row.GetTitleRegion and row:GetTitleRegion()) or row.ButtonText
      if region and region.SetText then region:SetText(title) else row:SetText(title) end
      if row.SetHeaderText then pcall(row.SetHeaderText, row, title) end -- (the game's: its title color too)
      local folded = state.collapsed[r.name] and state.query == ""
      if row.CollapseButton then
        if row.CollapseButton.UpdateCollapsedState then
          pcall(row.CollapseButton.UpdateCollapsedState, row.CollapseButton, folded)
        elseif row.CollapseButton.Icon then
          row.CollapseButton.Icon:SetAtlas(folded and "common-button-list-plus" or "common-button-list-minus", true)
        end
      end
    else
      nr = nr + 1
      row = ui.recipes[nr] or RecipeRowNew(ui.list)
      ui.recipes[nr] = row
      row.Label:SetText(r.name)
      row.SelectedOverlay:SetShown(state.recipe == r.id)
      row.star:SetShown(r.new and true or false)
    end
    row.data = r
    row:SetScript("OnClick", RowClicked)
    if not r.head then -- (a header keeps the game's own: its title lit under the mouse)
      row:SetScript("OnEnter", RowEnter)
      row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", ui.list, "TOPLEFT", 0, -y)
    row:SetPoint("RIGHT", ui.list, "RIGHT", 0, 0)
    row:Show()
    y = y + (r.head and HEAD_H or ROW_H2)
  end
  for i = nh + 1, #ui.heads do ui.heads[i]:Hide() end
  for i = nr + 1, #ui.recipes do ui.recipes[i]:Hide() end
  ui.rows = {} -- (the rows shown, in order, for the tests)
  for _, row in ipairs(ui.heads) do if row:IsShown() then ui.rows[#ui.rows + 1] = row end end
  for _, row in ipairs(ui.recipes) do if row:IsShown() then ui.rows[#ui.rows + 1] = row end end
  table.sort(ui.rows, function(a, b) return (a:GetTop() or 0) > (b:GetTop() or 0) end)
  ui.bar:Set(state.first, #rows, math.max(1, shown))
  ui.none:SetShown(e ~= nil and #rows == 0)
  ui.hint:SetShown(e == nil)
end

-- The recipe clicked: what it makes, its reagents (how many in the bags), who of the player's knows it
local function Reagents(id)
  local api = C_TradeSkillUI
  local sch = api and Call(api.GetRecipeSchematic, id, false)
  if type(sch) == "table" and type(sch.reagentSlotSchematics) == "table" then
    local out = {}
    for _, slot in ipairs(sch.reagentSlotSchematics) do
      local first = type(slot.reagents) == "table" and slot.reagents[1]
      local rid = first and Num(first.itemID)
      local need = Num(slot.quantityRequired)
      if rid and need then out[#out + 1] = { rid, need } end
    end
    if #out > 0 then return out, Num(sch.quantityMin) end
  end
  local c = SP.db.cache[id]
  if c and #c.r > 0 then return c.r, c.q end
  local db = CraftDb()
  local r = db and db.recipes and db.recipes[id]
  if r and type(r.r) == "table" then
    local out = {}
    for i = 1, #r.r - 1, 2 do
      if tonumber(r.r[i]) and tonumber(r.r[i + 1]) then out[#out + 1] = { tonumber(r.r[i]), tonumber(r.r[i + 1]) } end
    end
    if #out > 0 then return out, tonumber(r.m) end
  end
  return nil
end
SP.Reagents = Reagents
-- Reverse Engineering (sans and avec) told a saved recipe's reagents, the ones it does not know itself
do
  SP.ExternalRecipe = function(id)
    local c = SP.db and SP.db.cache[id]
    if not (c and type(c.o) == "number" and type(c.r) == "table" and #c.r > 0) then return nil end
    local list = {}
    for _, pair in ipairs(c.r) do list[#list + 1] = pair[1]; list[#list + 1] = pair[2] end
    return { o = c.o, m = c.q or 1, r = list }
  end
end

local function InBags(item)
  if C_Item and C_Item.GetItemCount then return Call(C_Item.GetItemCount, item, false) or 0 end
  if GetItemCount then return Call(GetItemCount, item) or 0 end
  return 0
end

-- One reagent slot, as the game's (ProfessionsReagentSlotBaseTemplate): its slot (Professions-Slot-bg and -Frame), the
-- item's icon, "0/12 Greater Eternal Essence" at its right (greyed while the bags hold too few); Camelot's width (160:
-- two side by side in the sheet, ProfessionsRecipeSchematicFormOverride.lua), its name on two lines as the game's (108)
local SLOT_W, SLOT_STEP_X, SLOT_STEP_Y = 160, 165, 45
local function ReagentSlot(parent)
  local s = CreateFrame("Frame", nil, parent)
  s:SetSize(SLOT_W, 50)
  local b = CreateFrame("Button", nil, s)
  b:SetSize(39, 39)
  b:SetPoint("LEFT")
  b.SlotBackground = b:CreateTexture(nil, "BACKGROUND")
  b.SlotBackground:SetAtlas("Professions-Slot-bg")
  b.SlotBackground:SetAllPoints()
  b.Icon = b:CreateTexture(nil, "ARTWORK")
  b.Icon:SetPoint("TOPLEFT", 2, -2)
  b.Icon:SetPoint("BOTTOMRIGHT", -2, 2)
  b.IconBorder = b:CreateTexture(nil, "OVERLAY")
  b.IconBorder:SetAtlas("Professions-Slot-Frame")
  b.IconBorder:SetAllPoints()
  b:SetScript("OnEnter", function(self)
    if not self.item then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if GameTooltip.SetItemByID then GameTooltip:SetItemByID(self.item) end
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  b:SetScript("OnClick", function(self)
    if not self.item then return end
    local _, link = C_Item and C_Item.GetItemInfo and C_Item.GetItemInfo(self.item)
    if link and HandleModifiedItemClick then HandleModifiedItemClick(link) end
  end)
  s.Button = b
  s.Name = s:CreateFontString(nil, "BORDER", "GameFontHighlight_NoShadow")
  s.Name:SetSize(108, 36)
  s.Name:SetWordWrap(true)
  s.Name:SetPoint("LEFT", 46, 0)
  s.Name:SetJustifyH("LEFT")
  return s
end

local function DetailRow(d, i)
  d.details = d.details or {}
  local r = d.details[i]
  if r then return r end
  r = {}
  r.label = d.c:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
  r.label:SetJustifyH("LEFT")
  r.value = d.c:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  r.value:SetJustifyH("RIGHT")
  r.value:SetWordWrap(true)
  d.details[i] = r
  return r
end

local function ShowDetail()
  local d = ui.detail
  local e = Selected()
  if e then d.Background:SetAtlas(SheetArt(e), false) end
  local x = e and state.recipe and e.list[state.recipe]
  for _, s in ipairs(d.slots or {}) do s:Hide() end
  for _, r in ipairs(d.details or {}) do r.label:Hide() r.value:Hide() end
  local width = math.max(200, (d:GetWidth() or 360) - 24)
  d.c:SetWidth(width)
  if d.re then d.re.frame:Hide() end
  if not x then
    d.OutputIcon:Hide() d.OutputText:SetText("") d.RequiredText:SetText("") d.Description:SetText("")
    d.ReagentsLabel:Hide()
    d.empty:SetShown(e ~= nil)
    d.OutputIcon.item = nil
    d.c:SetHeight(d.scroll:GetHeight() or 1)
    if d.scroll.ScrollBar then d.scroll.ScrollBar:Hide() end
    d.scroll:SetVerticalScroll(0)
    return
  end
  d.empty:Hide()
  local name, icon = RecipeLook(state.recipe, x.item)
  local reagents, q = Reagents(state.recipe)
  local out = d.OutputIcon
  out.item = x.item
  local quality = x.item and C_Item and C_Item.GetItemQualityByID and Call(C_Item.GetItemQualityByID, x.item) or nil
  -- (the game's own: its count and shadow, its icon, its quality ring)
  local done = Professions and Professions.SetupOutputIconCommon and out.Count and out.CountShadow and out.Icon
    and pcall(Professions.SetupOutputIconCommon, out, q or 1, q or 1, icon, x.item, quality)
  if not done then
    if SetItemButtonTexture then SetItemButtonTexture(out, icon) elseif out.icon then out.icon:SetTexture(icon) end
    if out.Count then out.Count:SetText((q and q > 1) and q or "") end
    if out.CountShadow then out.CountShadow:SetShown(q ~= nil and q > 1) end
    if SetItemButtonQuality and x.item then pcall(SetItemButtonQuality, out, quality, x.item) end
  end
  out:Show()
  d.OutputText:SetText(name)
  -- (in the game's "Requires:" place: none of the player's characters knows it)
  d.RequiredText:SetText((not e.own and not OwnKnows(state.recipe)) and ("|cffff2020" .. L.SPROF_KNOWN_BY_NONE .. "|r") or "")
  d.Description:SetText(Description(state.recipe))
  -- the reagents, two to a row, as the game's
  d.ReagentsLabel:Show()
  d.ReagentsLabel:SetText(reagents and L.SPROF_REAGENTS or L.SPROF_NO_REAGENTS)
  d.slots = d.slots or {}
  local n = 0
  for i, pair in ipairs(reagents or {}) do
    local rid, need = pair[1], pair[2]
    local s = d.slots[i] or ReagentSlot(d.c)
    d.slots[i] = s
    local have = InBags(rid)
    local rname = ItemName(rid) or ("#" .. rid)
    local text = ("%d/%d %s"):format(have, need, rname)
    s.Name:SetText(text)
    if have >= need then s.Name:SetTextColor(1, 1, 1) else s.Name:SetTextColor(0.5, 0.5, 0.5) end
    s.Button.item = rid
    s.Button.Icon:SetTexture(C_Item and C_Item.GetItemIconByID and Call(C_Item.GetItemIconByID, rid) or 134400)
    -- (its border in the item's quality color, as the game's: white items keep the slot's own)
    local quality = C_Item and C_Item.GetItemQualityByID and Num(Call(C_Item.GetItemQualityByID, rid)) or nil
    local color = quality and quality > 1 and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    if color then s.Button.IconBorder:SetVertexColor(color.r, color.g, color.b) else s.Button.IconBorder:SetVertexColor(1, 1, 1) end
    s:ClearAllPoints()
    local col, rowN = (i - 1) % 2, math.floor((i - 1) / 2)
    s:SetPoint("TOPLEFT", d.ReagentsLabel, "BOTTOMLEFT", col * SLOT_STEP_X, -2 - rowN * SLOT_STEP_Y)
    s:Show()
    n = i
  end
  -- the details, as the game's (gold label at the left, its value at the right)
  local lines = {}
  local knowers = OwnKnowers(state.recipe)
  lines[#lines + 1] = { L.SPROF_KNOWN, #knowers > 0 and table.concat(knowers, ", ") or ("|cffff2020" .. L.SPROF_NONE_MINE .. "|r") }
  lines[#lines + 1] = { L.SPROF_CRAFTER_LABEL, e.n }
  if e.at and e.at > 0 and not e.virtual then lines[#lines + 1] = { L.SPROF_SAVED, date(L.SAVEDCHAT_DATE or "%d/%m/%Y %H:%M", e.at) } end
  if e.virtual then lines[#lines + 1] = { L.SPROF_SOURCE, L.SPROF_FROM_RE } end
  local rowsUsed = math.ceil(n / 2)
  local top = d.ReagentsLabel
  local yoff = -(12 + rowsUsed * SLOT_STEP_Y)
  for i, pair in ipairs(lines) do
    local r = DetailRow(d, i)
    r.label:ClearAllPoints()
    r.label:SetPoint("TOPLEFT", top, "BOTTOMLEFT", 0, yoff - (i - 1) * 16)
    r.label:SetText(pair[1])
    r.value:ClearAllPoints()
    r.value:SetPoint("TOPRIGHT", d.c, "TOPLEFT", width - 6, 0)
    r.value:SetPoint("TOP", r.label, "TOP", 0, 0)
    r.value:SetPoint("LEFT", r.label, "RIGHT", 10, 0)
    r.value:SetText(pair[2])
    r.label:Show() r.value:Show()
  end
  -- Reverse Engineering (sans and avec): its panel under the details, as under the reagents in the game's window (the
  -- reagents one of the player's characters makes, and theirs)
  local reHeight = 0
  local below = d.details[#lines] and d.details[#lines].label or top
  if ns.Craft and ns.Craft.NewPanel then
    d.re = d.re or ns.Craft.NewPanel(d.c, function() if Refresh then Refresh() end end)
    local f = d.re.frame
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", below, "BOTTOMLEFT", 0, -14)
    local ok, h = pcall(d.re.Update, d.re, state.recipe, width - 34)
    reHeight = ok and type(h) == "number" and h or 0
    f:SetShown(reHeight > 0)
  end
  -- the sheet's height: all it holds, scrolled when taller than the sheet (nothing cut)
  local descH = d.Description:GetStringHeight() or 0
  local need = 28 + 47 + 14 + descH + 14 + 16 + rowsUsed * SLOT_STEP_Y + 12 + #lines * 16 + (reHeight > 0 and (14 + reHeight) or 0) + 20
  local shown = d.scroll:GetHeight() or 0
  d.c:SetHeight(math.max(shown, need))
  if d.scroll.ScrollBar then d.scroll.ScrollBar:SetShown(need > shown + 1) end
  if need <= shown + 1 then d.scroll:SetVerticalScroll(0) end
  if d.scroll.UpdateScrollChildRect then d.scroll:UpdateScrollChildRect() end
  ui.sheetNeed = need -- (for the tests)
end

local function ShowHeader()
  local e = Selected()
  if ui.dropdown and ui.dropdown.SetDefaultText then ui.dropdown:SetDefaultText(L.SPROF_CRAFTER) end
  -- (its text again; never while its menu is open: a menu made again under the mouse lost the click on a name)
  local open = ui.dropdown and ui.dropdown.IsMenuOpen and ui.dropdown:IsMenuOpen()
  if ui.dropdown and ui.dropdown.GenerateMenu and not open then pcall(ui.dropdown.GenerateMenu, ui.dropdown) end
  ui.delete:SetShown(e ~= nil and not e.virtual)
  if e then
    local info = ProfInfo(e)
    info.profession = -1 -- (no profession's own colors: the game's blue, as its crafting page shows it)
    if ui.rank.Update then
      -- (the game's own rank bar: its fill in the profession's colors; its expansions' menu left out)
      local ok = pcall(ui.rank.Update, ui.rank, info)
      if not ok and ui.rank.Rank and ui.rank.Rank.Text then
        ui.rank.Rank.Text:SetText(("%s %d/%d"):format(info.professionName, info.skillLevel, info.maxSkillLevel))
      end
    else
      local r, x = tonumber(e.r), tonumber(e.x)
      ui.rank:SetValue((r and x and x > 0) and math.min(r / x, 1) or 0)
      ui.rank.text:SetText(r and x and ("%s %d/%d"):format(info.professionName, r, x) or info.professionName)
    end
    if ui.rank.ExpansionDropdownButton then ui.rank.ExpansionDropdownButton:Hide() end
    ui.rank:Show()
  else
    ui.rank:Hide()
  end
  ui.title2:SetText(LineName(state.line))
end

-- The professions' icons (the overview)
local function ShowOverview()
  local lines, seen = {}, {}
  for _, line in ipairs(LINES) do lines[#lines + 1] = line seen[line] = true end
  for _, r in pairs(SP.db.rec) do
    if not seen[r.l] then seen[r.l] = true lines[#lines + 1] = r.l end
  end
  local counts = {}
  for _, e in ipairs(Entries(nil)) do counts[e.l] = (counts[e.l] or 0) + 1 end
  ui.cards = ui.cards or {}
  local cols = math.max(1, math.floor(((ui.overview:GetWidth() or 600) + 12) / 172))
  for i, line in ipairs(lines) do
    local card = ui.cards[i]
    if not card then
      card = CreateFrame("Button", nil, ui.overview)
      card:SetSize(160, 52)
      card.hl = card:CreateTexture(nil, "HIGHLIGHT")
      card.hl:SetAllPoints()
      card.hl:SetColorTexture(1, 1, 1, 0.08)
      card.icon = card:CreateTexture(nil, "ARTWORK")
      card.icon:SetSize(40, 40)
      card.icon:SetPoint("LEFT", card, "LEFT", 6, 0)
      card.name = card:CreateFontString(nil, "ARTWORK", "GameFontNormal")
      card.name:SetPoint("TOPLEFT", card.icon, "TOPRIGHT", 8, -4)
      card.name:SetPoint("RIGHT", card, "RIGHT", -4, 0)
      card.name:SetJustifyH("LEFT")
      card.count = card:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
      card.count:SetPoint("TOPLEFT", card.name, "BOTTOMLEFT", 0, -4)
      card:SetScript("OnClick", function(self)
        if (self.n or 0) == 0 then return end
        SP.OpenLine(self.line)
      end)
      ui.cards[i] = card
    end
    local n = counts[line] or 0
    card.line, card.n = line, n
    card.icon:SetTexture(LineIcon(line))
    card.icon:SetDesaturated(n == 0)
    card.name:SetText(LineName(line))
    card.name:SetTextColor(n == 0 and 0.5 or 1, n == 0 and 0.5 or 0.82, n == 0 and 0.5 or 0)
    card.count:SetText(L.SPROF_COUNT:format(n))
    card.count:SetTextColor(n == 0 and 0.5 or 1, n == 0 and 0.5 or 1, n == 0 and 0.5 or 1)
    card:ClearAllPoints()
    local col, rowN = (i - 1) % cols, math.floor((i - 1) / cols)
    card:SetPoint("TOPLEFT", ui.overview, "TOPLEFT", col * 172, -rowN * 62)
    card:Show()
  end
  for i = #lines + 1, #ui.cards do ui.cards[i]:Hide() end
end

-- The game's crafting page's places (Blizzard_ProfessionsCrafting.xml, Camelot: from the window's top left; the page
-- starts 2 right, 21 down): its rank bar at 110, -40; its recipe list at 5, -72, 304 wide, down to 5 from the bottom;
-- the recipe sheet at its right, 2 apart. Narrow (ClassicUI's window): the sheet under the list.
local RANK_X, RANK_Y = 272, -19 -- (the game's at 108: room at its left for the crafter's menu)
-- The rank bar as wide as the room left at the right of the crafter's menu (the game's way: its overrideWidth)
local function SizeRank(width)
  local bar = ui.rank
  if not bar then return end
  width = math.floor(math.max(160, math.min(453, width)))
  if bar.lastWidth == width then return end
  bar.lastWidth = width
  bar:SetWidth(width)
  for _, key in ipairs({ "Background", "Border" }) do if bar[key] and bar[key].SetWidth then bar[key]:SetWidth(width) end end
  if bar.Fill and bar.Fill.SetWidth then bar.Fill:SetWidth(width - 12) end
  if bar.Mask and bar.GetMaskWidth and bar.ratio then pcall(function() bar.Mask:SetWidth(bar:GetMaskWidth(bar.ratio)) end) end
end
local LIST_X, LIST_Y, LIST_W2 = 3, -51, 304
local BOTTOM_ROW = 32 -- (the game's Create buttons' row: the crafter's menu and Back here)
local function Layout()
  local page = ui.page
  local w = page:GetWidth() or 780
  SizeRank(w - RANK_X - 12)
  ui.listBack:ClearAllPoints()
  ui.detail:ClearAllPoints()
  if w >= 560 then
    ui.listBack:SetPoint("TOPLEFT", page, "TOPLEFT", LIST_X, LIST_Y)
    ui.listBack:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", LIST_X, 3)
    ui.listBack:SetWidth(LIST_W2)
    ui.detail:SetPoint("TOPLEFT", ui.listBack, "TOPRIGHT", 2, 0)
    ui.detail:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -3, BOTTOM_ROW + 3)
  else
    ui.listBack:SetPoint("TOPLEFT", page, "TOPLEFT", LIST_X, LIST_Y)
    ui.listBack:SetPoint("RIGHT", page, "RIGHT", -3, 0)
    ui.listBack:SetHeight(math.max(140, ((page:GetHeight() or 400) - 90) * 0.5))
    ui.detail:SetPoint("TOPLEFT", ui.listBack, "BOTTOMLEFT", 0, -2)
    ui.detail:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -3, BOTTOM_ROW + 3)
  end
end

function Refresh()
  if not (ui.page and ui.page:IsShown()) then return end
  local profView = state.line ~= nil
  ui.overview:SetShown(not profView)
  ui.title:SetShown(not profView)
  ui.about:SetShown(not profView)
  ui.profView:SetShown(profView)
  ui.art:SetShown(not profView) -- (a profession: the window's own dark background, as the game's crafting page)
  if profView then
    if state.key and not Selected() then state.key, state.recipe = nil, nil end
    -- (each part drawn on its own: one failing leaves the others drawn, its error kept for /cl souris)
    for _, part in ipairs({ { "layout", Layout }, { "header", ShowHeader }, { "list", ShowRows }, { "sheet", ShowDetail } }) do
      local ok, err = pcall(part[2])
      if not ok then
        SP.lastError = part[1] .. ": " .. tostring(err)
        if geterrorhandler then pcall(geterrorhandler(), err) end
      end
    end
  else
    ShowOverview()
  end
  SP.redraws = (SP.redraws or 0) + 1
end
SP.Refresh = Refresh

function SP.OpenLine(line)
  state.line, state.key, state.recipe, state.first, state.query = line, nil, nil, 0, ""
  if ui.search then ui.search:SetText("") end
  Refresh()
end

function SP.Choose(key)
  state.key, state.recipe, state.first = key, nil, 0
  Refresh()
end

StaticPopupDialogs.CLARA_SAVEDPROFS_DELETE = {
  text = "%s",
  button1 = YES or "Yes",
  button2 = NO or "No",
  OnAccept = function(_, data)
    if data and data.key then
      SP.Delete(data.key)
      if state.key == data.key then state.key, state.recipe = nil, nil end
      Refresh()
    end
  end,
  timeout = 0,
  whileDead = true,
  hideOnEscape = true,
  preferredIndex = 3,
}

local function CrafterMenu(root)
  local list = Entries(state.line)
  if #list == 0 then
    if root.CreateTitle then root:CreateTitle(L.SPROF_NOBODY) end
    return
  end
  local mineShown, othersShown = false, false
  for _, e in ipairs(list) do
    if e.own and not mineShown and root.CreateTitle then root:CreateTitle(L.SPROF_MINE) mineShown = true end
    if not e.own and not othersShown and root.CreateTitle then root:CreateTitle(L.SPROF_OTHERS) othersShown = true end
    local label = e.n
    if e.r and e.x then label = ("%s  |cffa0a0a0%d/%d|r"):format(e.n, e.r, e.x) end
    local key = e.key
    root:CreateRadio(label, function() return state.key == key end, function() SP.Choose(key) end, key)
  end
end

local function Build(parent)
  local page = CreateFrame("Frame", "ClaraSavedProfsPage", parent)
  ui.page = page
  page:SetPoint("TOPLEFT", parent, "TOPLEFT", 2, -21)
  page:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -2, 2)
  page:EnableMouse(true)
  page:Hide()
  local bg = page:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(0.06, 0.05, 0.04, 1)
  local art = page:CreateTexture(nil, "BORDER")
  ui.art = art
  art:SetAllPoints()
  art:SetAtlas("Profession-Background-Overview")
  -- the overview
  ui.title = page:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  ui.title:SetPoint("TOPLEFT", page, "TOPLEFT", 70, -12)
  ui.title:SetText(L.QOL_NAV_SAVEDPROFS)
  ui.about = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  ui.about:SetPoint("TOPLEFT", ui.title, "BOTTOMLEFT", 0, -6)
  ui.about:SetPoint("RIGHT", page, "RIGHT", -PAD, 0)
  ui.about:SetJustifyH("LEFT")
  ui.about:SetText(L.SPROF_ABOUT)
  ui.overview = CreateFrame("Frame", nil, page)
  ui.overview:SetPoint("TOPLEFT", page, "TOPLEFT", 24, -86)
  ui.overview:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -PAD, PAD)
  -- one profession, drawn as the game's crafting page
  local v = CreateFrame("Frame", nil, page)
  ui.profView = v
  v:SetAllPoints(page)
  v:Hide()
  -- its rank bar: the game's own (ProfessionsRankBarTemplate: its frame, its fill in the profession's colors), its
  -- events left to us; else a bar of the older look
  local okR, bar = pcall(CreateFrame, "Frame", nil, v, "ProfessionsRankBarTemplate")
  if okR and bar and bar.Update then
    bar.ownerManagesEvents = true
    bar:SetFrameStrata(page:GetFrameStrata())
    if bar.ExpansionDropdownButton then bar.ExpansionDropdownButton:Hide() end
    ui.rank = bar
  else
    ui.rank = ClassicBar(v)
    ui.rank:SetWidth(440)
  end
  ui.rank:SetPoint("TOPLEFT", v, "TOPLEFT", RANK_X, RANK_Y)
  -- the recipe list (ProfessionsRecipeListTemplate's look: its background, its inset border)
  local back = CreateFrame("Frame", nil, v)
  ui.listBack = back
  back.Background = back:CreateTexture(nil, "BACKGROUND")
  back.Background:SetAtlas("Professions-background-summarylist")
  back.Background:SetAllPoints()
  local nine = CreateFrame("Frame", nil, back)
  nine:SetAllPoints()
  if NineSliceUtil and NineSliceUtil.ApplyLayoutByName then pcall(NineSliceUtil.ApplyLayoutByName, nine, "InsetFrameTemplate") end
  -- its Filter (the game's filter button): the recipes none of the player's characters knows, alone
  local okF, filter = pcall(CreateFrame, "DropdownButton", nil, back, "WowStyle1FilterDropdownTemplate")
  if okF and filter then
    ui.filter = filter
    filter:SetPoint("TOPRIGHT", back, "TOPRIGHT", -8, -9)
    if filter.SetText then filter:SetText(FILTER or L.SPROF_FILTER) end
    filter:SetupMenu(function(_, root)
      root:CreateCheckbox(L.SPROF_FILTER_NEW, function() return state.onlyNew == true end, function()
        state.onlyNew = not state.onlyNew or nil
        state.first = 0
        Refresh()
      end)
    end)
  end
  -- its search box (the game's)
  local okS, search = pcall(CreateFrame, "EditBox", nil, back, "SearchBoxTemplate")
  if not okS or not search then search = CreateFrame("EditBox", nil, back, "InputBoxTemplate") end
  search:SetHeight(20)
  search:SetAutoFocus(false)
  search:SetPoint("TOPLEFT", back, "TOPLEFT", 13, -8)
  if ui.filter then search:SetPoint("RIGHT", ui.filter, "LEFT", -4, 0) else search:SetPoint("RIGHT", back, "RIGHT", -8, 0) end
  if search.Instructions then search.Instructions:SetText(SEARCH or L.SPROF_SEARCH) end
  search:HookScript("OnTextChanged", function(self)
    local text = self:GetText() or ""
    if text ~= state.query then
      state.query = text
      state.first = 0
      Refresh()
    end
  end)
  search:HookScript("OnEnterPressed", function(self) self:ClearFocus() end)
  ui.search = search
  ui.list = CreateFrame("Frame", nil, back)
  ui.list:SetPoint("TOPLEFT", back, "TOPLEFT", 8, -35)
  ui.list:SetPoint("BOTTOMRIGHT", back, "BOTTOMRIGHT", -20, 5)
  ui.list:EnableMouseWheel(true)
  ui.list:SetScript("OnMouseWheel", function(_, delta)
    state.first = math.max(0, state.first - delta * 3)
    Refresh()
  end)
  ui.bar = ScrollBar(back, function(first) state.first = first Refresh() end)
  ui.bar:SetPoint("TOPLEFT", ui.list, "TOPRIGHT", 4, 0)
  ui.bar:SetPoint("BOTTOMLEFT", ui.list, "BOTTOMRIGHT", 4, 0)
  ui.hint = back:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  ui.hint:SetPoint("TOP", back, "TOP", 0, -60)
  ui.hint:SetWidth(200)
  ui.hint:SetText(L.SPROF_PICK)
  ui.none = back:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  ui.none:SetPoint("TOP", back, "TOP", 0, -60)
  ui.none:SetWidth(200)
  ui.none:SetText(L.SPROF_NONE_FOUND)
  -- the recipe sheet (SchematicFormCraftingTemplate's look: the profession's art, the inside frame's border)
  local d = CreateFrame("Frame", nil, v)
  ui.detail = d
  d.Background = d:CreateTexture(nil, "BACKGROUND")
  d.Background:SetAtlas("Professions-Recipe-Background", false)
  d.Background:SetAllPoints()
  local dnine = CreateFrame("Frame", nil, d)
  dnine:SetAllPoints()
  if NineSliceUtil and NineSliceUtil.ApplyLayoutByName then pcall(NineSliceUtil.ApplyLayoutByName, dnine, "InsetFrameTemplate") end
  -- (what it holds scrolls as one, a bar inside its right edge when there is more below: nothing cut)
  local scroll = CreateFrame("ScrollFrame", nil, d, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", d, "TOPLEFT", 0, -4)
  scroll:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", 0, 4)
  if scroll.ScrollBar then
    scroll.ScrollBar:ClearAllPoints()
    scroll.ScrollBar:SetPoint("TOPRIGHT", d, "TOPRIGHT", -4, -20)
    scroll.ScrollBar:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", -4, 20)
    scroll.ScrollBar:Hide()
  end
  if scroll.EnableMouseWheel then scroll:EnableMouseWheel(true) end
  local c = CreateFrame("Frame", nil, scroll)
  c:SetSize(340, 400)
  scroll:SetScrollChild(c)
  d.scroll, d.c = scroll, c
  local okO, out = pcall(CreateFrame, "Button", nil, c, "ProfessionsOutputButtonTemplate")
  if not okO or not out then
    out = CreateFrame("Button", nil, c)
    out:SetSize(47, 47)
    out.icon = out:CreateTexture(nil, "ARTWORK")
    out.icon:SetAllPoints()
  end
  d.OutputIcon = out
  out:SetPoint("TOPLEFT", c, "TOPLEFT", 28, -24) -- (the game's sheet, not minimized: 28, -28)
  out:SetScript("OnEnter", function(self)
    if not self.item then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if GameTooltip.SetItemByID then GameTooltip:SetItemByID(self.item) end
    GameTooltip:Show()
  end)
  out:SetScript("OnLeave", function() GameTooltip:Hide() end)
  out:SetScript("OnClick", function(self)
    if not self.item then return end
    local _, link = C_Item and C_Item.GetItemInfo and C_Item.GetItemInfo(self.item)
    if link and HandleModifiedItemClick then HandleModifiedItemClick(link) end
  end)
  out:Hide()
  d.OutputText = c:CreateFontString(nil, "ARTWORK", "GameFontHighlightMed2")
  d.OutputText:SetPoint("LEFT", out, "RIGHT", 14, 17)
  d.OutputText:SetWidth(225) -- (the game's, Camelot: GetOutputItemMaxWidth)
  d.OutputText:SetJustifyH("LEFT")
  d.RequiredText = c:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall2")
  d.RequiredText:SetPoint("TOPLEFT", d.OutputText, "BOTTOMLEFT", 0, -3)
  d.RequiredText:SetWidth(250) -- (the game's required tools', Camelot)
  d.RequiredText:SetJustifyH("LEFT")
  d.Description = c:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall2")
  d.Description:SetPoint("TOPLEFT", out, "BOTTOMLEFT", 0, -14)
  d.Description:SetWidth(305) -- (the game's, Camelot: GetDescriptionWidth)
  d.Description:SetJustifyH("LEFT")
  d.Description:SetJustifyV("TOP")
  d.ReagentsLabel = c:CreateFontString(nil, "BACKGROUND", "GameFontNormalSmall")
  d.ReagentsLabel:SetPoint("TOPLEFT", d.Description, "BOTTOMLEFT", 0, -14)
  d.ReagentsLabel:SetJustifyH("LEFT")
  d.ReagentsLabel:Hide()
  d.empty = d:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  d.empty:SetPoint("CENTER", d, "CENTER")
  d.empty:SetWidth(260)
  d.empty:SetText(L.SPROF_PICK_RECIPE)
  -- the bottom row, where the game has its Create buttons: the crafter's menu and its cross, then Back
  local okD, dd = pcall(CreateFrame, "DropdownButton", nil, v, "WowStyle1DropdownTemplate")
  if okD and dd then
    ui.dropdown = dd
    dd:SetWidth(180)
    dd:SetPoint("TOPLEFT", v, "TOPLEFT", 60, -16) -- (at the top, left of the rank bar)
    if dd.SetDefaultText then dd:SetDefaultText(L.SPROF_CRAFTER) end
    dd:SetupMenu(function(_, root) CrafterMenu(root) end)
  end
  ui.delete = CreateFrame("Button", nil, v, "UIPanelCloseButtonNoScripts")
  ui.delete:SetSize(22, 22)
  if ui.dropdown then ui.delete:SetPoint("LEFT", ui.dropdown, "RIGHT", 2, 0) else ui.delete:SetPoint("TOPLEFT", v, "TOPLEFT", 242, -18) end
  ui.delete:SetScript("OnClick", function()
    local e = Selected()
    if not e or e.virtual then return end
    StaticPopup_Show("CLARA_SAVEDPROFS_DELETE", L.SPROF_DELETE_ASK:format(e.n, e.p or LineName(e.l)), nil, { key = e.key })
  end)
  ui.delete:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(L.SPROF_DELETE, 1, 1, 1)
    GameTooltip:Show()
  end)
  ui.delete:SetScript("OnLeave", function() GameTooltip:Hide() end)
  local okB, backBtn = pcall(CreateFrame, "Button", nil, v, "SharedButtonSmallTemplate")
  if not okB or not backBtn then backBtn = CreateFrame("Button", nil, v, "UIPanelButtonTemplate") end
  ui.back = backBtn
  backBtn:SetSize(80, 22)
  backBtn:SetPoint("BOTTOMRIGHT", d, "BOTTOMRIGHT", 0, -BOTTOM_ROW + 4)
  backBtn:SetText(L.SPROF_BACK)
  backBtn:SetScript("OnClick", function()
    state.line, state.key, state.recipe = nil, nil, nil
    Refresh()
  end)
  ui.title2 = v:CreateFontString(nil, "ARTWORK", "GameFontNormal") -- (kept for the tests: the profession's name)
  ui.title2:Hide()
  page:SetScript("OnSizeChanged", function() Refresh() end)
  page:SetScript("OnShow", function() Refresh() end)
  return page
end

---------------------------------------------------------------------------
-- The tab under the window's own (its book page, its professions), and the Save button by the rank bar
---------------------------------------------------------------------------
-- ClassicUI's trade skill window (the edition with ClassicUI), when it shows: its rank bar, all the way across
local function ClassicPanel()
  local cui = ns.ClassicUIPrivate
  local panel = cui and cui.TradeSkillPanel and Call(cui.TradeSkillPanel)
  if panel and panel.IsShown and panel:IsShown() and panel.rank then return panel end
  return nil
end

local tab
local function OtherTabs(frame)
  local list = {}
  if frame.ProfessionsOverviewTab then list[#list + 1] = frame.ProfessionsOverviewTab end
  for _, t in ipairs(frame.rightProfessionTabs or {}) do list[#list + 1] = t end
  return list
end

local function PlaceTab()
  local frame = ProfessionsFrame
  if not (tab and frame) then return end
  local last = nil
  for _, t in ipairs(OtherTabs(frame)) do
    if t:IsShown() then last = t end
  end
  tab:ClearAllPoints()
  if last then tab:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, -2)
  else tab:SetPoint("TOPLEFT", frame, "TOPRIGHT", 0, -60) end
end
SP.PlaceTab = PlaceTab

-- The window's profession tabs dragged to an action bar: the profession's own spell (as from the spellbook); the saved
-- professions' tab: a macro of the character's that opens it
function ClaraComboPoints_SavedProfessions()
  local frame = ProfessionsFrame
  if not (frame and frame:IsShown()) then
    if ToggleProfessionsBook then ToggleProfessionsBook() end
    frame = ProfessionsFrame
  end
  if frame and SP.Setup then SP.Setup() end
  if C_Timer and C_Timer.After then C_Timer.After(0, function() if SP.ShowPage then SP.ShowPage() end end) end
end
function SP.TabMacro()
  if InCombatLockdown() or not (CreateMacro and PickupMacro and GetMacroIndexByName) then return false end
  local name = L.SPROF_MACRO
  local body = "/run ClaraComboPoints_SavedProfessions()"
  local icon = "INV_Misc_Profession_Book_Enchanting"
  local index = GetMacroIndexByName(name)
  if index and index > 0 then
    if EditMacro then EditMacro(index, name, icon, body) end
  else
    local ok, made = pcall(CreateMacro, name, icon, body, true)
    if not ok or not made or made == 0 then return false end
    index = made
  end
  PickupMacro(index)
  return true
end
local function DragTabs(frame)
  for _, t in ipairs(frame and frame.rightProfessionTabs or {}) do
    if not t.claraDrag and t.RegisterForDrag then
      t.claraDrag = true
      t:RegisterForDrag("LeftButton")
      t:HookScript("OnDragStart", function(self)
        local index = self.spellOffsetIndex and self.spellOffsetIndex + 1
        local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
        if not (index and bank and C_SpellBook) then return end
        if C_SpellBook.PickupSpellBookItem then
          pcall(C_SpellBook.PickupSpellBookItem, index, bank)
        else
          local info = C_SpellBook.GetSpellBookItemInfo and C_SpellBook.GetSpellBookItemInfo(index, bank)
          if info and info.spellID and C_Spell and C_Spell.PickupSpell then C_Spell.PickupSpell(info.spellID) end
        end
      end)
    end
  end
end
SP.DragTabs = DragTabs

-- What the window shows: its profession and whose (the game refreshing its tabs over the same one leaves the page
-- open; another profession, or another player's, opened: the page steps aside)
local function WindowSig()
  local api = C_TradeSkillUI
  local line = Professions and Professions.GetEffectiveSkillLineID and Call(Professions.GetEffectiveSkillLineID) or 0
  local linked, name = nil, nil
  if api then linked, name = Call(api.IsTradeSkillLinked) end
  return tostring(line) .. "|" .. tostring(linked and Str(name) or "")
end

local function SetTabChecked(t, on)
  if t.SetChecked then pcall(t.SetChecked, t, on) elseif t.SelectedTexture then t.SelectedTexture:SetShown(on) end
end

-- The game's rank bars sit in the HIGH strata, over any page of the window: hidden while the page shows (the ones
-- shown then), shown again as it goes
local covered = {}
local BOOK_CARDS = { "PrimaryProfession1", "PrimaryProfession2", "SecondaryProfession1", "SecondaryProfession2", "SecondaryProfession3" }
local function HighBars(frame)
  local list = {}
  local bar = frame.CraftingPage and frame.CraftingPage.RankBar
  if bar then list[#list + 1] = bar end
  local content = frame.BookPage and frame.BookPage.ProfessionsContentFrame
  for _, key in ipairs(content and BOOK_CARDS or {}) do
    local card = content[key]
    if card and card.StatusBar then list[#list + 1] = card.StatusBar end
  end
  return list
end
local function CoverBars(frame)
  for _, bar in ipairs(HighBars(frame)) do
    if bar:IsShown() then covered[bar] = true bar:Hide() end
  end
end
local function UncoverBars()
  for bar in pairs(covered) do bar:Show() end
  wipe(covered)
end
SP.covered = covered

local function Look(frame)
  CoverBars(frame)
  for _, t in ipairs(OtherTabs(frame)) do SetTabChecked(t, false) end
  SetTabChecked(tab, true)
  if frame.SetPortraitToAsset then pcall(frame.SetPortraitToAsset, frame, TAB_ICON) end
  if frame.TitleContainer and frame.TitleContainer.TitleText then
    frame.TitleContainer.TitleText:SetText(L.QOL_NAV_SAVEDPROFS)
  elseif frame.SetTitleFormatted then
    pcall(frame.SetTitleFormatted, frame, "%s", L.QOL_NAV_SAVEDPROFS)
  end
end

function SP.ShowPage()
  local frame = ProfessionsFrame
  if not (frame and ui.page) then return end
  local level = (frame:GetFrameLevel() or 1) + 300
  local panel = ClassicPanel()
  if panel then level = math.max(level, (panel:GetFrameLevel() or 1) + 20) end
  ui.page:SetFrameLevel(level)
  state.sig = WindowSig()
  ui.page:Show()
  Look(frame)
  if UpdateSave then UpdateSave() end
  if SP.OnShowPage then pcall(SP.OnShowPage, frame) end
  Refresh()
end

function SP.HidePage()
  if ui.page and ui.page:IsShown() then
    ui.page:Hide()
    UncoverBars()
    if UpdateSave then UpdateSave() end
    if tab then SetTabChecked(tab, false) end
    if SP.OnHidePage then pcall(SP.OnHidePage, ProfessionsFrame) end
  end
end

-- The Save button, right of the rank bar (the game's; ClassicUI's: at its right end, its bar going all the way across)
local saveButton
function UpdateSave()
  if not saveButton then return end
  local frame = ProfessionsFrame
  local api = C_TradeSkillUI
  local linked, linkedName = nil, nil
  if api then linked, linkedName = Call(api.IsTradeSkillLinked) end
  if not (frame and frame:IsShown() and linked and Str(linkedName)) then saveButton:Hide() return end
  -- (the saved professions' page over the window: the button is the game's page's, not shown over it)
  if ui.page and ui.page:IsShown() then saveButton:Hide() return end
  local panel = ClassicPanel()
  local anchor = frame.CraftingPage and frame.CraftingPage.RankBar
  if panel then
    saveButton:ClearAllPoints()
    saveButton:SetParent(panel)
    saveButton:SetPoint("RIGHT", panel.rank, "RIGHT", -4, 1)
    saveButton:SetFrameLevel((panel.rank:GetFrameLevel() or 1) + 5)
  elseif anchor then
    -- (the rank bar sits in the HIGH strata: the button there too, over it, so that nothing of the page covers it)
    saveButton:ClearAllPoints()
    saveButton:SetParent(frame)
    saveButton:SetFrameStrata(anchor:GetFrameStrata() or "HIGH")
    saveButton:SetPoint("LEFT", anchor, "RIGHT", 10, 0)
    saveButton:SetFrameLevel((anchor:GetFrameLevel() or 1) + 5)
  else
    saveButton:ClearAllPoints()
    saveButton:SetParent(frame)
    saveButton:SetFrameStrata("HIGH")
    saveButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -40, -36)
  end
  local saved = nil
  if SP.pending then
    saveButton.rec = SP.pending
    saveButton:SetText(L.SPROF_SAVE)
    saveButton:Enable()
  else
    for _, r in pairs(SP.db.rec) do
      if r.n == linkedName then saved = r break end
    end
    saveButton.rec = nil
    saveButton:SetText(L.SPROF_SAVED)
    saveButton:Disable()
  end
  saveButton.saved = saved
  saveButton:SetWidth(math.max(90, (saveButton:GetFontString() and saveButton:GetFontString():GetStringWidth() or 60) + 24))
  saveButton:Show()
end
SP.UpdateSave = UpdateSave

local function Setup()
  local frame = ProfessionsFrame
  -- (the game's window only: a frame of its own, its scripts hooked)
  if type(frame) ~= "table" or type(frame.HookScript) ~= "function" or tab then return end
  local ok, t = pcall(CreateFrame, "Frame", "ClaraSavedProfsTab", frame, "LargeSideTabButtonTemplate")
  if not ok or not t then t = CreateFrame("Frame", "ClaraSavedProfsTab", frame) t:SetSize(43, 55) end
  tab = t
  SP.tab = t
  if not t.Icon then
    t.Icon = t:CreateTexture(nil, "ARTWORK")
    t.Icon:SetPoint("CENTER", -3, 0)
  end
  t.Icon:SetTexture(TAB_ICON)
  t.Icon:SetSize(30, 30)
  t.Icon:SetTexCoord(0.03125, 0.96875, 0.03125, 0.96875)
  t.tooltipText = L.QOL_NAV_SAVEDPROFS
  t.fillToInterior = true
  if t.SetFillToInterior then pcall(t.SetFillToInterior, t, true) end
  SetTabChecked(t, false)
  t:EnableMouse(true)
  local function Clicked(_, button, upInside)
    if button == "LeftButton" and upInside ~= false then SP.ShowPage() end
  end
  if t.SetCustomOnMouseUpHandler then t:SetCustomOnMouseUpHandler(Clicked) else t:SetScript("OnMouseUp", Clicked) end
  if not t.SetCustomOnMouseUpHandler or not t:GetScript("OnEnter") then
    t:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT", -4, -4)
      GameTooltip:SetText(self.tooltipText)
      GameTooltip:Show()
    end)
    t:SetScript("OnLeave", function() GameTooltip:Hide() end)
  end
  Build(frame)
  PlaceTab()
  DragTabs(frame)
  if frame.RefreshRightTabs then hooksecurefunc(frame, "RefreshRightTabs", function() PlaceTab() DragTabs(frame) end) end
  if t.RegisterForDrag then
    t:RegisterForDrag("LeftButton")
    t:SetScript("OnDragStart", function() SP.TabMacro() end)
  end
  if frame.RightTabSelected then
    hooksecurefunc(frame, "RightTabSelected", function(_, which)
      if which == tab or not (ui.page and ui.page:IsShown()) then return end
      -- (a tab clicked, or another profession or player opened: the page steps aside; the game only refreshing its
      -- tabs over the same window: the page stays, its tab checked)
      local clicked = which and which.IsMouseOver and which:IsMouseOver()
      if clicked or WindowSig() ~= state.sig then SP.HidePage() else Look(frame) end
    end)
  end
  -- (the game setting its title and portrait again over the page: the page's put back)
  for _, method in ipairs({ "Refresh", "SetTitle" }) do
    if type(frame[method]) == "function" then
      hooksecurefunc(frame, method, function() if ui.page and ui.page:IsShown() then Look(frame) end end)
    end
  end
  frame:HookScript("OnHide", function() SP.HidePage() end)
  frame:HookScript("OnShow", function() PlaceTab() UpdateSave() end)
  saveButton = CreateFrame("Button", "ClaraSavedProfsSave", frame, "UIPanelButtonTemplate")
  saveButton:SetSize(110, 22)
  saveButton:Hide()
  saveButton:SetScript("OnClick", function(self)
    if self.rec then
      SP.Save(self.rec)
      SP.pending = nil
      UpdateSave()
    end
  end)
  saveButton:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if self.saved then
      GameTooltip:SetText(L.SPROF_SAVED, 1, 1, 1)
      GameTooltip:AddLine(L.SPROF_SAVED_TIP:format(date(L.SAVEDCHAT_DATE or "%d/%m/%Y %H:%M", self.saved.at or 0)), nil, nil, nil, true)
    else
      GameTooltip:SetText(L.SPROF_SAVE, 1, 1, 1)
      GameTooltip:AddLine(L.SPROF_SAVE_TIP, nil, nil, nil, true)
    end
    GameTooltip:Show()
  end)
  saveButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
  SP.saveButton = saveButton
  if SP.OnSetup then pcall(SP.OnSetup, frame, tab) end
  UpdateSave()
end
SP.Setup = Setup

events:SetScript("OnEvent", function(_, event, a)
  if event == "MODIFIER_STATE_CHANGED" then
    if a == "LSHIFT" or a == "RSHIFT" then RefreshTip() end
    return
  end
  if event == "TRADE_SKILL_CLOSE" then
    SP.pending = nil
    UpdateSave()
    return
  end
  if event == "GET_ITEM_INFO_RECEIVED" or event == "ITEM_DATA_LOAD_RESULT" or event == "SPELL_DATA_LOAD_RESULT" then
    -- (a name or a description asked for come: the page drawn again, once for all that come together)
    local list = event == "SPELL_DATA_LOAD_RESULT" and SP.waitSpell or SP.waitItem
    if list and a and list[a] then
      list[a] = nil
      if not SP.redraw and ui.page and ui.page:IsShown() then
        SP.redraw = true
        C_Timer.After(0.1, function() SP.redraw = nil if Refresh then Refresh() end end)
      end
    end
    return
  end
  Setup()
  Soon()
end)

if EventUtil and EventUtil.ContinueOnAddOnLoaded then
  EventUtil.ContinueOnAddOnLoaded("Blizzard_Professions", Setup)
elseif ProfessionsFrame then
  Setup()
end
SP.OnChange(function() if ui.page and ui.page:IsShown() then Refresh() end UpdateSave() end)

-- The mouse report's line
function SP.Report()
  local own, others = 0, 0
  for _, r in pairs(SP.db.rec) do if r.o then own = own + 1 else others = others + 1 end end
  local api = C_TradeSkillUI
  local linked, linkedName = nil, nil
  if api then linked, linkedName = Call(api.IsTradeSkillLinked) end
  local b = saveButton
  local where = "not made"
  if b then
    local l, t = b:GetLeft(), b:GetTop()
    where = ("%s, %s %d, at %s %s, its parent %s"):format(b:IsShown() and "shown" or "hidden", tostring(b:GetFrameStrata()),
      b:GetFrameLevel() or 0, l and math.floor(l) or "?", t and math.floor(t) or "?",
      b:GetParent() and (b:GetParent():GetName() or "a frame") or "none")
  end
  return ("saved professions: %d saved (%d of the player's characters, %d of others), tab %s, page %s, waiting to be saved: %s; the window linked: %s; its Save button: %s; the page drawn %d times, the recipe picked %s, its last error: %s")
    :format(own + others, own, others, tab and "made" or "not made", ui.page and ui.page:IsShown() and "shown" or "hidden",
      SP.pending and (SP.pending.n .. " (" .. tostring(SP.pending.p or SP.pending.l) .. ")") or "none",
      linked and tostring(linkedName) or "no", where, SP.redraws or 0, tostring(state.recipe), SP.lastError or "none")
end
