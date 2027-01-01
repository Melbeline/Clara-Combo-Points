local C_Timer = ClaraTimerProxy or C_Timer; local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - the Improvements tab of Clara's window (Options.lua): Clara's pages of the game's options
-- (Esc > Options > AddOns > Clara) shown in Clara's own window, as the game shows them. Its panel's size and place,
-- under Clara's header (portrait, title, position, class tabs): its Game and AddOns tabs, its search box on their row,
-- the list of the pages on the left (Clara's only, and those of Clara's own standalone addons that run instead of a
-- module of Clara), the page chosen on the right, Close in the corner. The pages stay in the game's options too: a
-- page is the game's own frame (or its list of settings), shown here while this tab is open.
-- The search finds any words on Clara's pages (not on the class tabs' pages): the pages that hold them, each line
-- that holds them; a click opens the page there, the line found lit a moment.

local ADDON, ns = ...
local L = ns.L

local max, min, floor = math.max, math.min, math.floor

-- The game's options panel (Blizzard_SettingsPanel.xml): its size; under its title, its two tabs and the search box
-- on their row; the list of the pages on the left, the page on the right, Close in the corner. The list WIDER (90 more
-- than the game's 199: the pages' names read whole), the window as much wider, the page as wide as the game's.
local WIDER = 90
local GAME_W, GAME_H = 920 + WIDER, 724
local TAB_X, TAB_Y = 32, -27
local LIST_X, LIST_TOP, LIST_W, LIST_BOTTOM = 18, -76, 199 + WIDER, 46
local PAGE_X, PAGE_RIGHT, PAGE_BOTTOM = LIST_X + LIST_W + 16, 22, 47
local SEARCH_W, SEARCH_H = 350, 22
-- its list (Blizzard_CategoryList.xml): rows of 175 by 20 (here WIDER more), 2 apart, each level 10 further right (and as
-- much narrower: inside the list)
local ROW_W, ROW_H, ROW_GAP, INDENT = 175 + WIDER, 20, 2, 10
local BAR_W = 16
-- In Clara's window: the panel's tabs just under Clara's class tabs (their bottom 84 under the window's top), the
-- panel's top 61 under the window's: the window that much taller than the panel.
local HEAD = 88
local EXTRA = HEAD + TAB_Y
ns.QOL_W, ns.QOL_H = GAME_W, GAME_H + EXTRA

-- Where the window goes on this tab: the panel's part where the game puts its panel (in the middle of the screen, at the
-- interface's scale), Clara's header above it; all of it on the screen (else lower, and smaller if the screen is too
-- low). Its scale, and its bottom above the screen's in its own units.
function ns.QolPlace()
  local screen = UIParent and UIParent:GetHeight() or 768
  if not screen or screen <= 0 then screen = 768 end
  local s = min(1, screen / ns.QOL_H)
  local bottom = screen / 2 - GAME_H * s / 2
  bottom = max(0, min(bottom, screen - ns.QOL_H * s))
  return s, bottom / s
end

---------------------------------------------------------------------------
-- The pages: the game's categories (their names, their subcategories in the order they were registered, their layouts)
---------------------------------------------------------------------------
local function Call(obj, method, ...)
  local fn = obj and obj[method]
  if type(fn) ~= "function" then return nil end
  local ok, a, b = pcall(fn, obj, ...)
  if ok then return a, b end
end

local function Name(c)
  local n = Call(c, "GetName")
  if type(n) ~= "string" then n = type(c) == "table" and c.name end
  return type(n) == "string" and n or ""
end

-- as listed: without the spaces that put a name first (" Clara") and its colour codes
local function Shown(text)
  text = tostring(text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
  return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function Subs(c)
  local list = Call(c, "GetSubcategories")
  return type(list) == "table" and list or {}
end

local function Layout(c)
  if not (c and SettingsPanel and SettingsPanel.GetLayout) then return nil end
  local ok, layout = pcall(SettingsPanel.GetLayout, SettingsPanel, c)
  return ok and layout or nil
end

local function Vertical(layout) return layout and Call(layout, "IsVerticalLayout") == true end

local function Initializers(layout)
  local list = Call(layout, "GetInitializers")
  return type(list) == "table" and list or {}
end

-- Clara's standalone addons (each a copy of one of its modules, run on its own): listed after Clara's pages while
-- they run and the module of Clara they copy does not (no module: Clara never runs it in their place). By their
-- folder's name, their title (in the game's language) and the names their page may have.
local FORKS = {
  { addon = "ClassicQuestLog" },
  { addon = "EasyFishing", key = "fishing", names = { "Easy Fishing" } },
  { addon = "WaterShieldTracker", key = "watershield", names = { "Water Shield Tracker", "Suivi du Bouclier d'eau" } },
  { addon = "ClassicFriendsList" },
  { addon = "MinimapDrawer", key = "minimapdrawer", names = { "Minimap Drawer" } },
}
ns.QOL_FORKS = FORKS

local function Loaded(addon)
  if C_AddOns and C_AddOns.IsAddOnLoaded then return C_AddOns.IsAddOnLoaded(addon) and true or false end
  return IsAddOnLoaded and IsAddOnLoaded(addon) and true or false
end

local function ForkNames(f)
  local names = { [ns:SearchKey(f.addon)] = true }
  for _, n in ipairs(f.names or {}) do names[ns:SearchKey(n)] = true end
  local info = C_AddOns and C_AddOns.GetAddOnInfo
  if info then
    local ok, _, title = pcall(info, f.addon)
    if ok and type(title) == "string" then names[ns:SearchKey(Shown(title))] = true end
  end
  local meta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
  if meta then
    local ok, title = pcall(meta, f.addon, "Title")
    if ok and type(title) == "string" then names[ns:SearchKey(Shown(title))] = true end
  end
  names[""] = nil
  return names
end

-- the first level of the game's list (its AddOns tab's), Clara's own left out
local function TopCategories()
  local list = SettingsPanel and Call(SettingsPanel, "GetAllCategories")
  local out = {}
  for _, c in ipairs(type(list) == "table" and list or {}) do
    if c ~= ns.settingsCategory then out[#out + 1] = c end
  end
  return out
end

-- The forks' pages that are listed (a fork with no page of its own: nothing)
local function ForkCategories()
  local out = {}
  for _, f in ipairs(FORKS) do
    if Loaded(f.addon) and not (f.key and ns.QolState and ns:QolState(f.key) == "on") then
      local names = ForkNames(f)
      local found
      for _, c in ipairs(TopCategories()) do
        if names[ns:SearchKey(Shown(Name(c)))] then found = c break end
      end
      if not found and Settings and Settings.GetCategory then
        for n in pairs(names) do
          local ok, c = pcall(Settings.GetCategory, n)
          if ok and type(c) == "table" and c ~= ns.settingsCategory and not Call(c, "GetParentCategory") then found = c break end
        end
      end
      if found then out[#out + 1] = found end
    end
  end
  table.sort(out, function(a, b) return ns:SearchKey(Shown(Name(a))) < ns:SearchKey(Shown(Name(b))) end)
  return out
end

-- The first level of the list: Clara, then the forks
local function Roots()
  local roots = {}
  if ns.settingsCategory then roots[1] = ns.settingsCategory end
  for _, c in ipairs(ForkCategories()) do roots[#roots + 1] = c end
  return roots
end

-- A page's place in the list, as kept (sv.window.qolPage, sv.window.qolFold): its name and its parents', in a line
local SEP = "\t"
local function PathOf(c)
  local names = {}
  local seen = 0
  while c and seen < 20 do
    table.insert(names, 1, Name(c))
    c = Call(c, "GetParentCategory") or (type(c) == "table" and c.parent) or nil
    seen = seen + 1
  end
  return table.concat(names, SEP)
end

-- Is it in the list (Clara's tree or a fork's)?
local function Listed(c)
  local roots = {}
  for _, r in ipairs(Roots()) do roots[r] = true end
  local seen = 0
  while c and seen < 20 do
    if roots[c] then return true end
    c = Call(c, "GetParentCategory") or (type(c) == "table" and c.parent) or nil
    seen = seen + 1
  end
  return false
end

---------------------------------------------------------------------------
-- The tab
---------------------------------------------------------------------------
local view -- (one: Clara's window is built once)

function ns:QolViewShows() return view ~= nil and view:IsVisible() end

-- A page of the list shown on this tab while it shows (false: not shown here: not listed, or Clara Combo Points)
function ns:ShowInQolView(category, scrollTo)
  if not (view and view:IsVisible() and category) then return false end
  return view:Select(category, scrollTo)
end

function ns.BuildQolView(p, OnRefresh)
  view = CreateFrame("Frame", nil, p)
  view:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -EXTRA)
  view:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", 0, 0)
  view:Hide()
  view:SetFrameLevel(p:GetFrameLevel() + 2)

  -- the lines round the list and the page (the game's panel's inner frame, Options_InnerFrame: 886 by 618, the line
  -- between the list and the page 199 from its left), in three slices so that the line stands at the wider list's
  -- edge: its left (its shaded edge), a slice of the list's even part stretched WIDER more, the rest as it is
  local INNER_FILE, INNER_X, INNER_Y, FILE_SIZE = 1318750, 1, 150, 1024 -- (its place in the game's file: wago.tools)
  local INNER_W, INNER_H = 886, 618
  local SLICES = { { 0, 100 }, { 100, 150, WIDER }, { 150, INNER_W } } -- (from, to, more: in the image's pixels)
  local x = 17
  view.inner = {}
  for _, sl in ipairs(SLICES) do
    local t = view:CreateTexture(nil, "OVERLAY", nil, 2)
    t:SetTexture(INNER_FILE)
    t:SetTexCoord((INNER_X + sl[1]) / FILE_SIZE, (INNER_X + sl[2]) / FILE_SIZE, INNER_Y / FILE_SIZE, (INNER_Y + INNER_H) / FILE_SIZE)
    local w = sl[2] - sl[1] + (sl[3] or 0)
    t:SetSize(w, INNER_H)
    t:SetPoint("TOPLEFT", view, "TOPLEFT", x, -64)
    x = x + w
    view.inner[#view.inner + 1] = t
  end

  -- Its two tabs: the game's options (its Game tab), this one (AddOns)
  local function TabButton(text, onClick)
    local t = CreateFrame("Button", nil, view, "MinimalTabTemplate")
    t:SetHeight(37)
    t.tabText = text
    if t.Text then
      t.Text:SetText(text)
      t:SetWidth((t.Text:GetStringWidth() or 60) + 40)
    end
    t:SetScript("OnClick", onClick)
    return t
  end
  local function Pick(t, on)
    if t.SetSelected then pcall(t.SetSelected, t, on) end
    if t.SetTabSelected then t:SetTabSelected(on) end
    t.isSelected = on
  end
  local gameTab = TabButton(_G.SETTINGS_TAB_GAME or L.QOL_TAB_GAME, function()
    if PlaySound and SOUNDKIT then PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) end
    view:OpenGame()
  end)
  gameTab:SetPoint("TOPLEFT", view, "TOPLEFT", TAB_X, TAB_Y)
  local addonsTab = TabButton(_G.SETTINGS_TAB_ADDONS or L.QOL_TAB_ADDONS, function(self) Pick(self, true) end)
  addonsTab:SetPoint("TOPLEFT", gameTab, "TOPRIGHT", 5, 0)
  Pick(gameTab, false)
  Pick(addonsTab, true)
  view.gameTab, view.addonsTab = gameTab, addonsTab

  -- the page's place
  local container = CreateFrame("Frame", nil, view)
  container:SetPoint("TOPLEFT", view, "TOPLEFT", PAGE_X, LIST_TOP)
  container:SetPoint("BOTTOMRIGHT", view, "BOTTOMRIGHT", -PAGE_RIGHT, PAGE_BOTTOM)
  view.container = container

  -- the search box, on the tabs' row, its right edge over the page's
  local search = CreateFrame("EditBox", "ClaraComboPointsQolSearch", view, "SearchBoxTemplate")
  search:SetSize(SEARCH_W, SEARCH_H)
  search:SetPoint("BOTTOMRIGHT", container, "TOPRIGHT", 4, 20)
  search:SetAutoFocus(false)
  search:SetMaxLetters(64)
  search:SetFrameLevel(view:GetFrameLevel() + 5)
  view.search = search

  -- Close, in the corner
  local close = CreateFrame("Button", nil, view, "UIPanelButtonTemplate")
  close:SetSize(96, 22)
  close:SetPoint("BOTTOMRIGHT", view, "BOTTOMRIGHT", -16, 16)
  close:SetText(_G.CLOSE or L.QOL_CLOSE)
  close:SetScript("OnClick", function() p:Hide() end)
  view.close = close
  if ns.DressButton then ns:DressButton(close) end

  ---------------------------------------------------------------------------
  -- The list on the left
  ---------------------------------------------------------------------------
  local list = CreateFrame("ScrollFrame", nil, view, "ScrollFrameTemplate")
  list:SetPoint("TOPLEFT", view, "TOPLEFT", LIST_X, LIST_TOP)
  list:SetPoint("BOTTOMLEFT", view, "BOTTOMLEFT", LIST_X, LIST_BOTTOM)
  list:SetWidth(LIST_W - BAR_W)
  if list.ScrollBar and list.ScrollBar.SetHideIfUnscrollable then pcall(list.ScrollBar.SetHideIfUnscrollable, list.ScrollBar, true) end
  local rows = CreateFrame("Frame", nil, list)
  rows:SetSize(LIST_W - BAR_W, 10)
  list:SetScrollChild(rows)
  view.list, view.rows = list, rows

  local fold = function() -- (the pages opened or closed by hand: sv.window.qolFold)
    ns.sv.window.qolFold = type(ns.sv.window.qolFold) == "table" and ns.sv.window.qolFold or {}
    return ns.sv.window.qolFold
  end
  -- Its subpages listed? What was chosen by hand; else Clara and its themes open, the rest closed.
  local function Open(c, depth, path)
    local kept = fold()[path]
    if kept ~= nil then return kept end
    return c == ns.settingsCategory or (depth == 1 and Call(c, "GetParentCategory") == ns.settingsCategory)
  end

  local current -- the page shown (a category)
  local buttons = {}
  local shownRows = {} -- the rows of the list as shown: { category, depth, path }

  local function Toggled(b)
    if not b.entry then return end
    local e = b.entry
    fold()[e.path] = not Open(e.category, e.depth, e.path)
    if PlaySound and SOUNDKIT then PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) end
    view:Relist()
  end

  local function Row(i)
    local b = buttons[i]
    if b then return b end
    b = CreateFrame("Button", nil, rows)
    b:SetSize(ROW_W, ROW_H)
    b.Texture = b:CreateTexture(nil, "BACKGROUND")
    b.Texture:SetPoint("CENTER")
    b.Texture:Hide()
    b.Label = b:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    b.Label:SetPoint("TOPLEFT", b, "TOPLEFT", 36, 1)
    b.Label:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 1)
    b.Label:SetJustifyH("LEFT")
    b.Label:SetWordWrap(false)
    b.Toggle = CreateFrame("Button", nil, b)
    b.Toggle:SetSize(22, 22)
    b.Toggle:SetPoint("LEFT", b, "LEFT", 9, 0)
    b.Toggle:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight", "ADD")
    b.Toggle:SetScript("OnClick", function() Toggled(b) end)
    b.Toggle:Hide()
    b:SetScript("OnClick", function(self)
      if not self.entry then return end
      if self.entry.category ~= current and PlaySound and SOUNDKIT then PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) end
      view:Select(self.entry.category)
    end)
    b:SetScript("OnEnter", function(self) self.over = true; view:Paint(self) end)
    b:SetScript("OnLeave", function(self) self.over = nil; view:Paint(self) end)
    buttons[i] = b
    return b
  end

  -- a row's look: the game's (gold on the first level, white below; the page shown white on its bar)
  function view:Paint(b)
    local e = b.entry
    if not e then return end
    local selected = e.category == current and not view.searching
    if selected then
      b.Label:SetFontObject("GameFontHighlight")
      b.Texture:SetAtlas("Options_List_Active", false)
      b.Texture:SetSize(b:GetWidth(), ROW_H) -- (the game's bar, as wide as the row)
      b.Texture:Show()
    else
      b.Label:SetFontObject(e.depth > 0 and "GameFontHighlight" or "GameFontNormal")
      if b.over then
        b.Texture:SetAtlas("Options_List_Hover", false)
        b.Texture:SetSize(b:GetWidth(), ROW_H)
        b.Texture:Show()
      else
        b.Texture:Hide()
      end
    end
  end

  function view:Relist()
    wipe(shownRows)
    local function Walk(c, depth, parentPath)
      local path = parentPath and (parentPath .. SEP .. Name(c)) or Name(c)
      shownRows[#shownRows + 1] = { category = c, depth = depth, path = path }
      if #Subs(c) > 0 and Open(c, depth, path) then
        for _, sub in ipairs(Subs(c)) do Walk(sub, depth + 1, path) end
      end
    end
    for _, r in ipairs(Roots()) do Walk(r, 0, nil) end
    for i, e in ipairs(shownRows) do
      local b = Row(i)
      b.entry = e
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", rows, "TOPLEFT", e.depth * INDENT, -(i - 1) * (ROW_H + ROW_GAP))
      b:SetWidth(ROW_W - e.depth * INDENT)
      b.Label:SetText(Shown(Name(e.category)))
      local hasSubs = #Subs(e.category) > 0
      b.Toggle:SetShown(hasSubs)
      if hasSubs then
        local open = Open(e.category, e.depth, e.path)
        local which = open and "Minus" or "Plus"
        b.Toggle:SetNormalTexture("Interface\\Buttons\\UI-" .. which .. "Button-Up")
        b.Toggle:SetPushedTexture("Interface\\Buttons\\UI-" .. which .. "Button-Down")
      end
      self:Paint(b)
      b:Show()
    end
    for i = #shownRows + 1, #buttons do
      buttons[i].entry = nil
      buttons[i]:Hide()
    end
    rows:SetHeight(max(1, #shownRows * (ROW_H + ROW_GAP)))
    if list.UpdateScrollChildRect then list:UpdateScrollChildRect() end
  end
  view.shownRows, view.buttons = shownRows, buttons

  ---------------------------------------------------------------------------
  -- The page on the right
  ---------------------------------------------------------------------------
  local held -- the canvas shown (the page's frame, ours while it is in the container)
  local vlist -- the game's list of settings, for the pages made of one (made the first time: false if it cannot be)
  local heldLayout -- (the vertical page shown: its list repaired as the game repairs its own)
  local lent -- (the page shown by the game's options open beside: its frame theirs while they show it)
  local note = container:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  note:SetPoint("TOPLEFT", container, "TOPLEFT", 20, -40)
  note:SetPoint("RIGHT", container, "RIGHT", -20, 0)
  note:SetJustifyH("LEFT")
  note:SetWordWrap(true)
  note:Hide()
  local inGame = CreateFrame("Button", nil, container, "UIPanelButtonTemplate")
  inGame:SetSize(260, 24)
  inGame:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 0, -12)
  inGame:SetText(L.QOL_OPEN_IN_GAME)
  inGame:Hide()
  inGame:SetScript("OnClick", function() view:OpenGame(current) end)
  if ns.DressButton then ns:DressButton(inGame) end

  local function VList()
    if vlist == nil then
      local ok, f = pcall(CreateFrame, "Frame", nil, container, "SettingsListTemplate")
      vlist = ok and f or false
      if vlist then
        vlist:SetAllPoints(container)
        vlist:Hide()
        local header = vlist.Header
        if header and header.DefaultsButton then header.DefaultsButton:Hide() end
      end
    end
    return vlist or nil
  end
  view.VList = VList

  local function Release()
    if held and held:GetParent() == container then
      held:Hide()
      held:ClearAllPoints()
      held:SetParent(nil)
    end
    held, heldLayout, lent = nil, nil, nil
    if vlist then vlist:Hide() end
    note:Hide()
    inGame:Hide()
  end
  view.Release = Release

  -- The game's options open beside, on this page (a canvas: one frame, in one place)
  local function GameHolds(c)
    if not (c and SettingsPanel and SettingsPanel:IsShown()) then return false end
    return Call(SettingsPanel, "GetCurrentCategory") == c
  end

  local function Display(c)
    Release()
    if not c then return end
    local layout = Layout(c)
    if Vertical(layout) then
      local lst = VList()
      local ok = false
      if lst then
        if lst.Header and lst.Header.Title then lst.Header.Title:SetText(Name(c)) end
        ok = pcall(lst.Display, lst, Initializers(layout))
      end
      if ok then
        lst:Show()
        heldLayout = layout
        return
      end
    elseif layout and GameHolds(c) then
      -- (the game's options show it: a word and a button to bring them forward; back here once they leave it)
      lent = c
      note:SetText(L.QOL_PAGE_SHOWN_IN_GAME:format(Shown(Name(c))))
      note:Show()
      inGame:SetText(L.QOL_GAME_FORWARD)
      inGame:Show()
      return
    elseif layout then
      local frame = Call(layout, "GetFrame")
      if frame then
        frame:SetParent(container)
        frame:ClearAllPoints()
        local anchors = Call(layout, "GetAnchorPoints")
        if type(anchors) == "table" and #anchors > 0 then
          for _, a in ipairs(anchors) do frame:SetPoint(a.p, a.x, a.y) end
        else
          frame:SetAllPoints(container)
        end
        frame:Show()
        if frame.OnRefresh then pcall(frame.OnRefresh, frame) end
        held = frame
        return
      end
    end
    -- (a page this tab cannot show: in the game's options)
    note:SetText(L.QOL_PAGE_IN_GAME:format(Shown(Name(c))))
    note:Show()
    inGame:SetText(L.QOL_OPEN_IN_GAME)
    inGame:Show()
  end

  -- The game's options open beside this window: a page they take shown there (a word here), given back once they show
  -- another or shut (their page left: its frame hidden by the game, shown here again)
  local function Recheck()
    if not (view:IsVisible() and current) or view.searching then return end
    if held then
      if held:GetParent() ~= container or GameHolds(current) then Display(current) end
    elseif lent then
      if not GameHolds(lent) then Display(current) end
    end
  end
  if SettingsPanel and hooksecurefunc and SettingsPanel.DisplayLayout then
    hooksecurefunc(SettingsPanel, "DisplayLayout", Recheck)
  end
  if SettingsPanel and SettingsPanel.HookScript then
    SettingsPanel:HookScript("OnHide", Recheck)
  end
  view.Recheck = Recheck

  -- A setting changed on a page made of a list: the list shown again as the game shows its own (lines shown or hidden)
  if SettingsPanel and hooksecurefunc and SettingsPanel.RepairDisplay then
    hooksecurefunc(SettingsPanel, "RepairDisplay", function()
      if heldLayout and vlist and vlist:IsVisible() then pcall(vlist.RepairDisplay, vlist, heldLayout) end
    end)
  end

  ---------------------------------------------------------------------------
  -- Choosing a page
  ---------------------------------------------------------------------------
  local function Find(path)
    if type(path) ~= "string" or path == "" then return nil end
    local found
    local function Walk(c, parentPath)
      local cp = parentPath and (parentPath .. SEP .. Name(c)) or Name(c)
      if cp == path then found = c return end
      if path:sub(1, #cp + 1) == cp .. SEP then
        for _, sub in ipairs(Subs(c)) do
          Walk(sub, cp)
          if found then return end
        end
      end
    end
    for _, r in ipairs(Roots()) do
      Walk(r, nil)
      if found then break end
    end
    return found
  end

  -- its parents' rows opened, so that it is listed
  local function Unfold(c)
    local parent = Call(c, "GetParentCategory")
    local seen = 0
    while parent and seen < 20 do
      fold()[PathOf(parent)] = true
      parent = Call(parent, "GetParentCategory")
      seen = seen + 1
    end
  end

  -- the row of the page shown in the list's view
  local function Reveal()
    for i, e in ipairs(shownRows) do
      if e.category == current then
        local h = list:GetHeight() or 0
        local y = (i - 1) * (ROW_H + ROW_GAP)
        local now = list:GetVerticalScroll() or 0
        if h > 0 and (y < now or y + ROW_H > now + h) then
          local range = max(0, rows:GetHeight() - h)
          list:SetVerticalScroll(max(0, min(range, y - h / 2 + ROW_H / 2)))
        end
        return
      end
    end
  end

  -- A page chosen (scrollTo: a line of it to bring in view, lit). Clara Combo Points: Clara's class tabs.
  function view:Select(c, scrollTo)
    if not c or not Listed(c) then return false end
    if c == ns.coreCategory then
      if p.ShowClassTab then p.ShowClassTab() end
      return true
    end
    self.searching = nil
    current = c
    ns.sv.window.qolPage = PathOf(c)
    Unfold(c)
    self:ShowResults(false)
    Display(c)
    self:Relist()
    Reveal()
    if scrollTo then self:Light(scrollTo) end
    self.dirty = true -- (the page built: its words searched from now on)
    return true
  end

  -- The page shown last (sv.window.qolPage), else Clara's first page
  local function Chosen()
    local c = Find(ns.sv.window.qolPage)
    if c == ns.coreCategory then c = nil end
    return c or ns.settingsCategory
  end

  function view:Current() return current end

  -- The game's options: on its Game tab (or on a page), in front of this window (both open: a click brings one forward)
  function view:OpenGame(c)
    if InCombatLockdown() then
      if UIErrorsFrame and ERR_NOT_IN_COMBAT then UIErrorsFrame:AddMessage(ERR_NOT_IN_COMBAT, 1, .1, .1) end
      return
    end
    if c and c == lent and SettingsPanel and SettingsPanel:IsShown() then -- (already on it there: brought forward)
      SettingsPanel:Raise()
      return
    end
    local id = c and Call(c, "GetID")
    if not id then
      for _, top in ipairs(TopCategories()) do
        local set = Call(top, "GetCategorySet")
        if Settings and Settings.CategorySet and set == Settings.CategorySet.Game then id = Call(top, "GetID") break end
      end
    end
    if id and Settings and Settings.OpenToCategory then
      pcall(Settings.OpenToCategory, id)
    elseif C_SettingsUtil and C_SettingsUtil.OpenSettingsPanel then
      pcall(C_SettingsUtil.OpenSettingsPanel)
    elseif SettingsPanel and SettingsPanel.Open then
      pcall(SettingsPanel.Open, SettingsPanel)
    end
    if SettingsPanel and SettingsPanel:IsShown() then SettingsPanel:Raise() end
  end

  ---------------------------------------------------------------------------
  -- The search: the words of Clara's pages (what each page shows: its lines and buttons; a list's settings' names and
  -- descriptions; the pages' names), each word typed found (accents, case and signs aside)
  ---------------------------------------------------------------------------
  local index -- { { category, path, text, key, region, name } }
  local warmed = setmetatable({}, { __mode = "k" }) -- (the pages built in advance for their words: once)
  local indexLang

  local function Clean(text)
    if type(text) ~= "string" then return nil end
    if issecretvalue and issecretvalue(text) then return nil end
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", "")
      :gsub("|H.-|h(.-)|h", "%1"):gsub("|n", " "):gsub("\n", " ")
    text = text:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
    return text ~= "" and text or nil
  end

  -- shown as it is set (its own flag, and its parents' up to the page's frame)
  local function Set(region, top)
    local r, seen = region, 0
    while r and r ~= top and seen < 40 do
      if r.IsShown and not r:IsShown() then return false end
      r = r.GetParent and r:GetParent() or nil
      seen = seen + 1
    end
    return true
  end

  local function Gather(frame, out, seen, top, depth)
    if not frame or seen[frame] or depth > 30 then return end
    seen[frame] = true
    for _, r in ipairs({ frame:GetRegions() }) do
      if r.GetObjectType and r:GetObjectType() == "FontString" and r.GetText then
        local ok, text = pcall(r.GetText, r)
        text = ok and Clean(text) or nil
        if text and Set(r, top) then out[#out + 1] = { text = text, region = r } end
      end
    end
    for _, child in ipairs({ frame:GetChildren() }) do Gather(child, out, seen, top, depth + 1) end
  end

  local function Words(c, path)
    local entries = {}
    local layout = Layout(c)
    if Vertical(layout) then
      for _, init in ipairs(Initializers(layout)) do
        if type(init) == "table" and Call(init, "ShouldShow") ~= false then -- (a row hidden here: this class, edition)
          local data = rawget(init, "data")
          local setting = rawget(init, "setting") or (type(data) == "table" and data.setting) or nil
          if type(data) ~= "table" then data = nil end
          local name = (data and data.name) or Call(init, "GetName") or (setting and (Call(setting, "GetName") or setting.name))
          local tip = (data and data.tooltip) or (setting and setting.tooltip) or rawget(init, "tooltip")
          name, tip = Clean(name), Clean(tip)
          if name then entries[#entries + 1] = { text = name, name = name } end
          if tip then entries[#entries + 1] = { text = tip, name = name } end
        end
      end
    elseif layout then
      local frame = Call(layout, "GetFrame")
      if frame then
        local out = {}
        Gather(frame, out, {}, frame, 0)
        -- (a page built the first time it is shown: built now, for its words)
        if #out == 0 and not warmed[frame] then
          warmed[frame] = true
          local onShow = frame.GetScript and frame:GetScript("OnShow")
          if onShow then pcall(onShow, frame) end
          Gather(frame, out, {}, frame, 0)
        end
        for _, e in ipairs(out) do entries[#entries + 1] = e end
      end
    end
    return entries
  end

  local function Index()
    if index and not view.dirty and indexLang == ns.lang then return index end
    index, indexLang, view.dirty = {}, ns.lang, nil
    local function Walk(c, names)
      local here = {}
      for i, n in ipairs(names) do here[i] = n end
      here[#here + 1] = Shown(Name(c))
      local path = table.concat(here, " > ")
      if c ~= ns.coreCategory then -- (the class tabs' pages: not searched)
        -- (a page: by its place in the list, "weaponswingtimer melee" finds its Melee page)
        index[#index + 1] = { category = c, path = path, text = Shown(Name(c)), key = " " .. ns:SearchKey(path) .. " ", page = true }
        for _, e in ipairs(Words(c, path)) do
          e.category, e.path, e.key = c, path, " " .. ns:SearchKey(e.text) .. " "
          index[#index + 1] = e
        end
      end
      for _, sub in ipairs(Subs(c)) do Walk(sub, here) end
    end
    for _, r in ipairs(Roots()) do Walk(r, {}) end
    return index
  end
  view.Index = Index

  -- the results: under a title, each page found (its place in the list), the lines found on it under it
  local results = CreateFrame("ScrollFrame", nil, container, "ScrollFrameTemplate")
  results:SetPoint("TOPLEFT", container, "TOPLEFT", 0, -50)
  results:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", -BAR_W, 0)
  if results.ScrollBar and results.ScrollBar.SetHideIfUnscrollable then pcall(results.ScrollBar.SetHideIfUnscrollable, results.ScrollBar, true) end
  local found = CreateFrame("Frame", nil, results)
  found:SetSize(1, 1)
  results:SetScrollChild(found)
  results:Hide()
  local resultsTitle = container:CreateFontString(nil, "ARTWORK", "GameFontHighlightHuge")
  resultsTitle:SetPoint("TOPLEFT", container, "TOPLEFT", 7, -22)
  resultsTitle:Hide()
  local none = found:CreateFontString(nil, "ARTWORK", "GameFontDisable")
  none:SetPoint("TOPLEFT", found, "TOPLEFT", 10, -6)
  none:SetJustifyH("LEFT")
  none:Hide()
  local lines = {}
  local LINE_H = 20
  local function Line(i)
    local b = lines[i]
    if b then return b end
    b = CreateFrame("Button", nil, found)
    b:SetHeight(LINE_H)
    b.Text = b:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    b.Text:SetPoint("LEFT", b, "LEFT", 0, 0)
    b.Text:SetPoint("RIGHT", b, "RIGHT", -4, 0)
    b.Text:SetJustifyH("LEFT")
    b.Text:SetWordWrap(false)
    b.Hover = b:CreateTexture(nil, "BACKGROUND")
    b.Hover:SetAllPoints()
    b.Hover:SetColorTexture(1, 1, 1, .08)
    b.Hover:Hide()
    b:SetScript("OnEnter", function(self) self.Hover:Show() end)
    b:SetScript("OnLeave", function(self) self.Hover:Hide() end)
    b:SetScript("OnClick", function(self)
      if not self.hit then return end
      if PlaySound and SOUNDKIT then PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) end
      view:Select(self.hit.category, not self.hit.page and self.hit or nil)
    end)
    lines[i] = b
    return b
  end
  view.lines = lines

  local MAX_LINES = 300
  function view:ShowResults(on)
    self.searching = on or nil
    results:SetShown(on == true)
    resultsTitle:SetShown(on == true)
    if on then
      Release()
      resultsTitle:SetText(L.QOL_SEARCH_RESULTS)
    end
  end

  -- The words typed: the results (nothing typed: the page chosen)
  function view:Search()
    local key = ns:SearchKey(search:GetText() or "")
    if key == "" then
      if self.searching then
        self:ShowResults(false)
        Display(current)
        self:Relist()
      end
      return
    end
    self:ShowResults(true)
    local words = {}
    for w in key:gmatch("%S+") do words[#words + 1] = w end
    local pages, order = {}, {}
    for _, e in ipairs(Index()) do
      local all = true
      for _, w in ipairs(words) do
        if not e.key:find(w, 1, true) then all = false break end
      end
      if all then
        local g = pages[e.category]
        if not g then
          g = { category = e.category, path = e.path, hits = {}, seen = {} }
          pages[e.category] = g
          order[#order + 1] = g
        end
        if not e.page and not g.seen[e.text] then
          g.seen[e.text] = true
          g.hits[#g.hits + 1] = e
        end
      end
    end
    local width = max(100, (results:GetWidth() or 600) - 8)
    found:SetWidth(width)
    local n, y = 0, -4
    for _, g in ipairs(order) do
      if n >= MAX_LINES then break end
      n = n + 1
      local b = Line(n)
      b.hit = { category = g.category, page = true }
      b.Text:SetFontObject("GameFontNormal")
      b.Text:SetText(g.path)
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", found, "TOPLEFT", 6, y)
      b:SetWidth(width - 6)
      b:Show()
      y = y - LINE_H
      for _, hit in ipairs(g.hits) do
        if n >= MAX_LINES then break end
        n = n + 1
        local h = Line(n)
        h.hit = hit
        h.Text:SetFontObject("GameFontHighlight")
        h.Text:SetText(hit.text)
        h:ClearAllPoints()
        h:SetPoint("TOPLEFT", found, "TOPLEFT", 24, y)
        h:SetWidth(width - 24)
        h:Show()
        y = y - LINE_H
      end
      y = y - 6
    end
    for i = n + 1, #lines do
      lines[i].hit = nil
      lines[i]:Hide()
    end
    none:SetText(L.QOL_SEARCH_NONE)
    none:SetShown(n == 0)
    found:SetHeight(max(1, -y + 4))
    if results.UpdateScrollChildRect then results:UpdateScrollChildRect() end
    results:SetVerticalScroll(0)
    self.found = order
    self:Relist() -- (no page lit in the list while the results show)
  end
  search:HookScript("OnTextChanged", function() view:Search() end)
  search:HookScript("OnEditFocusGained", function(self)
    if not view.searching and ns:SearchKey(self:GetText() or "") ~= "" then view:Search() end
  end)
  search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

  ---------------------------------------------------------------------------
  -- A line found, on its page: brought in view (its scrolling part scrolled), lit a moment
  ---------------------------------------------------------------------------
  local glow = CreateFrame("Frame", nil, container)
  glow:SetFrameStrata("DIALOG")
  glow:Hide()
  local function Edge()
    local t = glow:CreateTexture(nil, "OVERLAY")
    t:SetColorTexture(1, .82, 0, .9)
    return t
  end
  local fill = glow:CreateTexture(nil, "BACKGROUND")
  fill:SetAllPoints()
  fill:SetColorTexture(1, .82, 0, .15)
  local top, bottom, left, right = Edge(), Edge(), Edge(), Edge()
  top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT"); top:SetHeight(2)
  bottom:SetPoint("BOTTOMLEFT"); bottom:SetPoint("BOTTOMRIGHT"); bottom:SetHeight(2)
  left:SetPoint("TOPLEFT"); left:SetPoint("BOTTOMLEFT"); left:SetWidth(2)
  right:SetPoint("TOPRIGHT"); right:SetPoint("BOTTOMRIGHT"); right:SetWidth(2)
  view.glow = glow
  local glowToken = 0

  local function ScrollerOf(region)
    local r, seen = region.GetParent and region:GetParent(), 0
    while r and r ~= container and seen < 40 do
      if r.GetObjectType and r:GetObjectType() == "ScrollFrame" and r.GetScrollChild and r:GetScrollChild() then return r end
      r = r.GetParent and r:GetParent() or nil
      seen = seen + 1
    end
  end

  local function LightNow(hit)
    if not view:IsVisible() then return end
    if hit.region then
      local region = hit.region
      if not region:IsVisible() then return end
      local sf = ScrollerOf(region)
      if sf then
        local child = sf:GetScrollChild()
        local ct, rt, h = child:GetTop(), region:GetTop(), sf:GetHeight() or 0
        if ct and rt and h > 0 then
          local y = ct - rt -- (its top under the scrolled part's top)
          local now = sf:GetVerticalScroll() or 0
          if y < now or y + (region:GetHeight() or 0) > now + h then
            local range = sf.GetVerticalScrollRange and sf:GetVerticalScrollRange() or max(0, (child:GetHeight() or 0) - h)
            sf:SetVerticalScroll(max(0, min(range, y - 20)))
          end
        end
      end
      glow:ClearAllPoints()
      glow:SetPoint("TOPLEFT", region, "TOPLEFT", -4, 3)
      glow:SetPoint("BOTTOMRIGHT", region, "BOTTOMRIGHT", 4, -3)
    elseif hit.name and vlist and vlist:IsVisible() then
      pcall(vlist.ScrollToElementByName, vlist, hit.name)
      return
    else
      return
    end
    glowToken = glowToken + 1
    local token = glowToken
    glow:SetAlpha(1)
    glow:Show()
    view.lit = hit
    if C_Timer and C_Timer.After then
      C_Timer.After(2, function() if token == glowToken then glow:Hide() end end)
    end
  end

  function view:Light(hit)
    if C_Timer and C_Timer.After then
      C_Timer.After(0, function() LightNow(hit) end) -- (once the page is laid out)
    else
      LightNow(hit)
    end
  end

  ---------------------------------------------------------------------------
  -- Shown, hidden
  ---------------------------------------------------------------------------
  view:SetScript("OnShow", function(self)
    self.dirty = true
    current = Chosen()
    Unfold(current)
    if ns:SearchKey(search:GetText() or "") ~= "" then
      self:Search()
    else
      self:ShowResults(false)
      Display(current)
      self:Relist()
    end
    Reveal()
  end)
  view:SetScript("OnHide", function()
    Release()
    glow:Hide()
  end)

  OnRefresh(function()
    local on = p.qolActive == true and not ns.optionsHost
    view:SetShown(on)
    if on then
      for _, b in ipairs(buttons) do if b:IsShown() then view:Paint(b) end end
    end
  end)
  -- the language changed: the tabs' and buttons' words, the list again
  if p.relabels then
    p.relabels[#p.relabels + 1] = function()
      gameTab.Text:SetText(_G.SETTINGS_TAB_GAME or L.QOL_TAB_GAME)
      addonsTab.Text:SetText(_G.SETTINGS_TAB_ADDONS or L.QOL_TAB_ADDONS)
      gameTab:SetWidth((gameTab.Text:GetStringWidth() or 60) + 40)
      addonsTab:SetWidth((addonsTab.Text:GetStringWidth() or 60) + 40)
      close:SetText(_G.CLOSE or L.QOL_CLOSE)
      inGame:SetText(lent and L.QOL_GAME_FORWARD or L.QOL_OPEN_IN_GAME)
      if lent then note:SetText(L.QOL_PAGE_SHOWN_IN_GAME:format(Shown(Name(lent)))) end
      view.dirty = true
      if view:IsVisible() then
        if view.searching then view:Search() else view:Relist() end
      end
    end
  end

  p.qolView = view
  return view
end

---------------------------------------------------------------------------
-- A module's page opened (its block's Options button, ns:OpenQol; ns:OpenSettingsTo): on this tab while it shows
---------------------------------------------------------------------------
local function ModuleCategory(key)
  local m
  for _, mod in ipairs(ns.QOL_MODULES or {}) do if mod.key == key then m = mod break end end
  if not m then return nil end
  local theme = ns.qolThemes and ns.qolThemes[m.theme]
  local names = {}
  for _, n in ipairs({ L["QOL_NAV_" .. key:upper()], m.name, m.title }) do
    if type(n) == "string" and n ~= "" then names[ns:SearchKey(n)] = true end
  end
  for _, c in ipairs(Subs(theme)) do
    if names[ns:SearchKey(Shown(Name(c)))] then return c end
  end
end

local openQol = ns.OpenQol
if openQol then
  function ns:OpenQol(key, ...)
    if self:QolViewShows() then
      local c = ModuleCategory(key)
      if c and view:Select(c) then return end
    end
    return openQol(self, key, ...)
  end
end

local openTo = ns.OpenSettingsTo
if openTo then
  function ns:OpenSettingsTo(category, ...)
    if self:QolViewShows() then
      local c = category
      if type(c) == "string" or type(c) == "number" then
        local ok, found = pcall(Settings.GetCategory, c)
        c = ok and found or nil
      end
      if type(c) == "table" and view:Select(c) then return end
    end
    return openTo(self, category, ...)
  end
end
