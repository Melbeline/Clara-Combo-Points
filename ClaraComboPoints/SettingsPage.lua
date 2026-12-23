-- Clara Combo Points - its page in the game's options (Esc > Options > AddOns): the options
-- window brought back on the screen, everything locked, the window's size, a full reset, and
-- how the addon works. Built the first time it is shown.

local ADDON, ns = ...
local L = ns.L

local floor = math.floor

local page = CreateFrame("Frame") -- the game's options panel takes it in and sizes it
page:Hide()
local built
local labels, updates = {}, {} -- texts (again on a language change), states shown

local function Click() if SOUNDKIT and PlaySound then PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) end end

local body -- what the page shows, in a scroll frame: the whole page scrolls when it is taller than the game's panel
local scroll

-- The profession cooldowns' page (QoL.lua puts it under Economy and professions): made here, built with this one
local pcdPage = CreateFrame("Frame")
pcdPage:Hide()
ns.ProfCDPage = pcdPage

local function Button(key, w, onClick)
  local b = CreateFrame("Button", nil, body, "UIPanelButtonTemplate")
  b:SetSize(w, 24)
  if key then labels[#labels + 1] = function() b:SetText(L[key]) end end
  b:SetScript("OnClick", function(self) Click(); onClick(self) end)
  return b
end

local function Text(fontObject, key)
  local fs = body:CreateFontString(nil, "ARTWORK", fontObject)
  fs:SetJustifyH("LEFT")
  if key then labels[#labels + 1] = function() fs:SetText(L[key]) end end
  return fs
end

-- Under the window's size, the rest one under the other: each row placed under the shown one before it (a row not
-- shown takes no room), its texts wrapped in the page's width, its height theirs (Layout).
-- Each page a section: its scroll frame, its body, its rows, where they start (the root page: under the window's
-- size; the profession cooldowns' page: under its title). The helpers make their widgets in the section in use (Use).
local mainSection = { top = 166, rows = {} }
local profSection = { top = 66, rows = {} }
local sections = { mainSection, profSection }
local rows = mainSection.rows
local function Use(section) body, scroll, rows = section.body, section.scroll, section.rows end
local function Row(region, x, height, shown, gap)
  rows[#rows + 1] = { region = region, x = x, height = height, shown = shown, gap = gap or 0 }
end

local function LayoutSection(section)
  local b, sc = section.body, section.scroll
  if not b then return end
  local w = sc:GetWidth()
  if not w or w <= 0 then w = 600 end
  b:SetWidth(w)
  local y = -section.top
  for _, r in ipairs(section.rows) do
    local on = r.shown == nil or r.shown() and true or false
    r.region:SetShown(on)
    if on then
      y = y - r.gap
      r.region:ClearAllPoints()
      r.region:SetPoint("TOPLEFT", b, "TOPLEFT", r.x, y)
      y = y - r.height(w - r.x)
    end
  end
  b:SetHeight(-y + 12)
end
local function Layout()
  for _, section in ipairs(sections) do LayoutSection(section) end
end

-- A text row: wrapped in the page's width
local function TextRow(fs, x, gap)
  fs:SetWordWrap(true)
  Row(fs, x, function(w)
    fs:SetWidth(w - 14)
    return math.ceil(fs:GetStringHeight() or 12) + 4
  end, nil, gap)
end

-- A box and its words beside it, wrapped in the page's width (their first line beside the box)
local function Check(key, get, set, field, shown)
  local check = CreateFrame("CheckButton", nil, body, "UICheckButtonTemplate")
  check:SetSize(26, 26)
  local text = check.Text or check.text
  text:ClearAllPoints()
  text:SetPoint("TOPLEFT", check, "TOPRIGHT", 0, -7)
  text:SetJustifyH("LEFT")
  text:SetWordWrap(true)
  labels[#labels + 1] = function() text:SetText(L[key]) end
  check:SetScript("OnClick", function(self)
    Click()
    set(ns, self:GetChecked() and true or false)
  end)
  updates[#updates + 1] = function() check:SetChecked(get(ns)) end
  if field then page[field] = check end
  Row(check, 10, function(w)
    text:SetWidth(w - 40)
    return math.max(24, math.ceil(text:GetStringHeight() or 12) + 10)
  end, shown)
  return check
end

local function Update()
  for _, fn in ipairs(labels) do fn() end
  for _, fn in ipairs(updates) do fn() end
  Layout()
end

-- The options window, in front (the game's options kept open: both open, a click brings one forward).
local function OpenOptions()
  if ns.QolViewShows and ns:QolViewShows() then -- (this page in Clara's window, its Improvements tab: its class tab)
    ns:ShowClassTab()
    return
  end
  ns:ShowOptions()
end

local function Section(section, frame, name)
  section.scroll = CreateFrame("ScrollFrame", name, frame, "UIPanelScrollFrameTemplate")
  section.scroll:SetPoint("TOPLEFT", 0, 0)
  section.scroll:SetPoint("BOTTOMRIGHT", -26, 4)
  section.body = CreateFrame("Frame", nil, section.scroll)
  section.body:SetSize(600, 10)
  section.scroll:SetScrollChild(section.body)
  section.scroll:SetScript("OnSizeChanged", function() LayoutSection(section) end)
end

local function Build()
  built = true
  Section(mainSection, page, "ClaraComboPointsSettingsScroll")
  Section(profSection, pcdPage, "ClaraComboPointsProfCDScroll")
  Use(mainSection)
  page.body = body
  pcdPage.body = profSection.body

  local title = body:CreateFontString(nil, "ARTWORK", "GameFontHighlightHuge")
  title:SetPoint("TOPLEFT", 7, -22)
  title:SetText("Clara")
  local version = body:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  version:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", 8, 2)
  version:SetText("v" .. ns.VERSION)
  local rule = body:CreateTexture(nil, "ARTWORK")
  rule:SetAtlas("Options_HorizontalDivider", true)
  rule:SetPoint("TOP", 0, -50)

  -- First: the options window back in the middle of the screen, if it was left off it.
  local resetPos = Button("SP_RESET_POS", 270, function()
    ns:ResetWindowPosition()
  end)
  resetPos:SetPoint("TOPLEFT", 10, -66)
  Button("SP_OPEN", 220, OpenOptions):SetPoint("LEFT", resetPos, "RIGHT", 12, 0)

  local lock = Button(nil, 270, function()
    if ns:AllLocked() then ns:SetLocked(false) else ns:LockAll() end
    Update()
  end)
  lock:SetPoint("TOPLEFT", 10, -98)
  updates[#updates + 1] = function() lock:SetText(ns:AllLocked() and L.SP_UNLOCK or L.SP_LOCK_ALL) end
  Button("SP_RESET_ADDON", 220, function() ns:AskResetAddon() end):SetPoint("LEFT", lock, "RIGHT", 12, 0)

  -- The options window's size, as its bottom right corner sets it
  local sizeLabel = Text("GameFontNormal", "SP_WINDOW_SIZE")
  sizeLabel:SetPoint("TOPLEFT", 14, -142)
  local slider = CreateFrame("Slider", nil, body, "UISliderTemplate")
  slider:SetSize(200, 17)
  slider:SetOrientation("HORIZONTAL")
  slider:SetMinMaxValues(ns.MIN_WINDOW_SCALE * 100, ns.MAX_WINDOW_SCALE * 100)
  slider:SetValueStep(5)
  if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
  slider:SetPoint("LEFT", body, "TOPLEFT", 250, -149)
  local value = Text("GameFontHighlightSmall")
  value:SetPoint("LEFT", slider, "RIGHT", 8, 0)
  slider:SetScript("OnValueChanged", function(self, v)
    v = floor(v / 5 + .5) * 5
    value:SetText(v .. " %")
    if not self.silent then ns:SetWindowScale(v / 100) end
  end)
  local defaultSize = Button("SP_DEFAULT_SIZE", 150, function()
    ns:SetWindowScale(nil)
    Update()
  end)
  defaultSize:SetPoint("LEFT", slider, "RIGHT", 60, 0)
  updates[#updates + 1] = function()
    local v = floor(ns:GetWindowScale() * 100 + .5)
    slider.silent = true
    slider:SetValue(v)
    slider.silent = false
    value:SetText(v .. " %")
  end
  local hint = Text("GameFontHighlightSmall", "SP_HINT")
  hint:SetTextColor(.6, .6, .65)
  TextRow(hint, 14)

  -- What the addon adds to the portrait's right-click menu, each part shown or not
  TextRow(Text("GameFontNormal", "SP_MENU"), 14, 10)
  local function MenuCheck(key, field)
    Check(key, function() return ns.sv.menu[field] ~= false end, function(_, on)
      ns:SetMenuOption(field, on) -- (the options window's Visibility page too)
    end)
  end
  MenuCheck("SP_MENU_LINE", "line")
  MenuCheck("SP_MENU_RELOAD", "reload")

  -- The rest of Clara's settings are on its themes' pages (ThemeSettings.lua), with Leatrix Plus's of the same subject.

  -- The profession cooldowns: a page of their own (Economy and professions > Profession cooldowns)
  Use(profSection)
  local pcdTitle = Text("GameFontHighlightHuge", "TP_ECONOMY_PROFCD")
  pcdTitle:SetPoint("TOPLEFT", 7, -22)
  local pcdRule = body:CreateTexture(nil, "ARTWORK")
  pcdRule:SetAtlas("Options_HorizontalDivider", true)
  pcdRule:SetPoint("TOP", 0, -50)
  local function Box(key, get, set, field) Check(key, get, set, field) end
  -- (its box: ticked or not, the list under it shown or not at once)
  Box("SP_PROF_CD", ns.ProfCooldowns, function(n, on) ns.SetProfCooldowns(n, on); Layout() end, "profCooldowns") -- (ProfCooldowns.lua)
  -- (under it, while it is ticked: every character's at once, Shift not needed; ticked by default)
  Check("SP_PROF_CD_ALL", ns.ProfCooldownsAll, ns.SetProfCooldownsAll, "profCooldownsAll", function() return ns:ProfCooldowns() end)
  -- Under it, while it is ticked: which cooldowns the tooltip shows, one box each (Mooncloth, the Salt Shaker, each
  -- transmute), in two columns; the list read again each time the page is laid out (a transmute found since: its box)
  local cdList = CreateFrame("Frame", nil, body)
  cdList:SetSize(400, 10)
  local cdTitle = cdList:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  cdTitle:SetPoint("TOPLEFT", 0, -2)
  cdTitle:SetJustifyH("LEFT")
  labels[#labels + 1] = function() cdTitle:SetText(L.SP_PROF_CD_SHOW) end
  local cdChecks = {}
  page.profCooldownChecks = cdChecks
  local function CdRows(w)
    local list = ns.ProfCD and ns.ProfCD.Choices and ns.ProfCD.Choices() or {}
    local colW = math.max(160, floor((w - 10) / 2))
    local perCol = math.ceil(#list / 2)
    for i, c in ipairs(list) do
      local b = cdChecks[i]
      if not b then
        b = CreateFrame("CheckButton", nil, cdList, "UICheckButtonTemplate")
        b:SetSize(22, 22)
        local text = b.Text or b.text
        text:ClearAllPoints()
        text:SetPoint("LEFT", b, "RIGHT", 2, 1)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
        b:SetScript("OnClick", function(self)
          Click()
          ns.ProfCD.SetShown(self.key, self:GetChecked() and true or false)
        end)
        cdChecks[i] = b
      end
      b.key = c.key
      local text = b.Text or b.text
      text:SetText(c.label)
      text:SetWidth(colW - 28)
      b:SetChecked(c.shown)
      local col, row = i <= perCol and 0 or 1, i <= perCol and i - 1 or i - perCol - 1
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", cdList, "TOPLEFT", col * colW, -18 - row * 22)
      b:Show()
    end
    for i = #list + 1, #cdChecks do cdChecks[i]:Hide() end
    local h = 18 + perCol * 22 + 4
    cdList:SetSize(w, h)
    return h
  end
  Row(cdList, 40, CdRows, function() return ns:ProfCooldowns() end)
  page.profCooldownList = cdList
  -- Then, while it is ticked: the timers coloring when it is ready again (ProfCooldowns.lua, P.Timers). Each: its name and
  -- a red cross deleting it (asked first), its color's swatch (the game's color picker), a slider from 0 to 96 hours
  -- and a box with the same number (either changes the other), then Hours or Minutes: what the slider and the box count
  -- in. "Add timer" under them (10 at most). Saved at each change.
  local tmList = CreateFrame("Frame", nil, body)
  tmList:SetSize(400, 10)
  local tmTitle = tmList:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  tmTitle:SetPoint("TOPLEFT", 0, -2)
  tmTitle:SetJustifyH("LEFT")
  tmTitle:SetWordWrap(true)
  labels[#labels + 1] = function() tmTitle:SetText(L.SP_PROF_CD_TIMERS) end
  local tmGroups = {}
  page.profCooldownTimers = tmGroups
  local tmAdd = CreateFrame("Button", nil, tmList, "UIPanelButtonTemplate")
  tmAdd:SetSize(150, 22)
  labels[#labels + 1] = function() tmAdd:SetText(L.PCD_TIMER_ADD) end
  page.profCooldownAddTimer = tmAdd
  local timers -- (the list as shown, read again at each layout)
  local function SaveTimers() ns.ProfCD.SetTimers(timers) end
  local function Unit(t) return t.u == "m" and 60 or 3600 end
  local function Shown(t)
    local v = t.s / Unit(t)
    if v == floor(v) then return tostring(v) end
    return (("%.2f"):format(v):gsub("0+$", ""):gsub("%.$", ""))
  end
  StaticPopupDialogs.CLARA_PCD_TIMER_DELETE = {
    text = "%s", button1 = YES or "Yes", button2 = NO or "No", timeout = 0, whileDead = true, hideOnEscape = true,
    OnAccept = function(_, data)
      if type(data) ~= "number" or not timers or not timers[data] then return end
      table.remove(timers, data)
      SaveTimers()
      Layout()
    end,
  }
  local function TimerGroup(i)
    local g = tmGroups[i]
    if g then return g end
    g = {}
    g.name = tmList:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    g.delete = CreateFrame("Button", nil, tmList, "UIPanelCloseButton")
    g.delete:SetSize(22, 22)
    g.delete:SetPoint("LEFT", g.name, "RIGHT", 4, 0)
    g.delete:SetScript("OnClick", function()
      Click()
      StaticPopup_Show("CLARA_PCD_TIMER_DELETE", L.PCD_TIMER_DELETE_ASK:format(g.index), nil, g.index)
    end)
    g.delete:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(L.PCD_TIMER_DELETE, 1, 1, 1)
      GameTooltip:Show()
    end)
    g.delete:SetScript("OnLeave", function() GameTooltip:Hide() end)
    -- its color: a swatch (a click opens the game's color picker; Cancel puts the one before back)
    g.swatch = CreateFrame("Button", nil, tmList)
    g.swatch:SetSize(20, 20)
    local back = g.swatch:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    back:SetColorTexture(0.8, 0.8, 0.8, 1)
    g.fill = g.swatch:CreateTexture(nil, "ARTWORK")
    g.fill:SetPoint("TOPLEFT", 2, -2)
    g.fill:SetPoint("BOTTOMRIGHT", -2, 2)
    local function Put(r, gr, b)
      local t = timers and timers[g.index]
      if not t then return end
      t.c = ("%02x%02x%02x"):format(floor(r * 255 + 0.5), floor(gr * 255 + 0.5), floor(b * 255 + 0.5))
      g.fill:SetColorTexture(r, gr, b, 1)
      SaveTimers()
    end
    g.swatch:SetScript("OnClick", function()
      local t = timers and timers[g.index]
      if not (t and ColorPickerFrame) then return end
      Click()
      local r0, g0, b0 = tonumber(t.c:sub(1, 2), 16) / 255, tonumber(t.c:sub(3, 4), 16) / 255, tonumber(t.c:sub(5, 6), 16) / 255
      local opening = true -- (the picker calls back while it is set up: ignored)
      ColorPickerFrame:SetupColorPickerAndShow({
        r = r0, g = g0, b = b0, hasOpacity = false,
        swatchFunc = function() if not opening then Put(ColorPickerFrame:GetColorRGB()) end end,
        cancelFunc = function() Put(r0, g0, b0) end,
      })
      opening = false
    end)
    g.swatch:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(L.PCD_TIMER_COLOR, 1, 1, 1)
      GameTooltip:Show()
    end)
    g.swatch:SetScript("OnLeave", function() GameTooltip:Hide() end)
    -- the slider and the box: the same number, in hours or minutes
    g.slider = CreateFrame("Slider", nil, tmList, "MinimalSliderTemplate")
    g.slider:SetSize(180, 19)
    g.slider:SetValueStep(1)
    if g.slider.SetObeyStepOnDrag then g.slider:SetObeyStepOnDrag(true) end
    g.edit = CreateFrame("EditBox", nil, tmList, "InputBoxTemplate")
    g.edit:SetSize(46, 20)
    g.edit:SetAutoFocus(false)
    g.edit:SetMaxLetters(6)
    g.edit:SetJustifyH("CENTER")
    local filling = false
    local function Fill()
      local t = timers and timers[g.index]
      if not t then return end
      filling = true
      g.slider:SetMinMaxValues(0, ns.ProfCD.MAX_SECONDS / Unit(t))
      g.slider:SetValue(t.s / Unit(t))
      g.edit:SetText(Shown(t))
      if t.u == "m" then g.minutes:LockHighlight(); g.hours:UnlockHighlight()
      else g.hours:LockHighlight(); g.minutes:UnlockHighlight() end
      filling = false
    end
    g.Fill = Fill
    g.slider:SetScript("OnValueChanged", function(_, v)
      if filling then return end
      local t = timers and timers[g.index]
      if not t then return end
      t.s = math.min(ns.ProfCD.MAX_SECONDS, math.max(0, floor(floor(v + 0.5) * Unit(t) + 0.5)))
      filling = true
      g.edit:SetText(Shown(t))
      filling = false
      SaveTimers()
    end)
    local function Typed()
      local t = timers and timers[g.index]
      if not t then return end
      local v = tonumber(((g.edit:GetText() or ""):gsub(",", ".")))
      if v and v == v then
        t.s = math.min(ns.ProfCD.MAX_SECONDS, math.max(0, floor(v * Unit(t) + 0.5)))
        SaveTimers()
      end
      Fill()
    end
    g.edit:SetScript("OnEnterPressed", function(self) Typed(); self:ClearFocus() end)
    g.edit:SetScript("OnEditFocusLost", function(self) self:HighlightText(0, 0); Typed() end)
    g.edit:SetScript("OnEscapePressed", function(self) Fill(); self:ClearFocus() end)
    local function UnitButton(key, u)
      local b = CreateFrame("Button", nil, tmList, "UIPanelButtonTemplate")
      b:SetSize(70, 22)
      labels[#labels + 1] = function() b:SetText(L[key]) end
      b:SetText(L[key])
      b:SetScript("OnClick", function()
        local t = timers and timers[g.index]
        if not t then return end
        Click()
        t.u = u
        SaveTimers()
        Fill()
      end)
      return b
    end
    g.hours = UnitButton("PCD_TIMER_HOURS", "h")
    g.minutes = UnitButton("PCD_TIMER_MINUTES", "m")
    g.swatch:SetPoint("TOPLEFT", g.name, "BOTTOMLEFT", 2, -8)
    g.slider:SetPoint("LEFT", g.swatch, "RIGHT", 10, 0)
    g.edit:SetPoint("LEFT", g.slider, "RIGHT", 14, 0)
    g.hours:SetPoint("LEFT", g.edit, "RIGHT", 6, 0)
    g.minutes:SetPoint("LEFT", g.hours, "RIGHT", 2, 0)
    g.parts = { g.name, g.delete, g.swatch, g.slider, g.edit, g.hours, g.minutes }
    tmGroups[i] = g
    return g
  end
  tmAdd:SetScript("OnClick", function()
    if not timers or #timers >= ns.ProfCD.MAX_TIMERS then return end
    Click()
    local last = timers[#timers]
    timers[#timers + 1] = { s = last and math.max(0, last.s - (last.u == "m" and 15 * 60 or 3600)) or 3600, c = "ffffff",
      u = last and last.u or "h" }
    SaveTimers()
    Layout()
  end)
  local function TimerRows(w)
    timers = ns.ProfCD and ns.ProfCD.Timers and ns.ProfCD.Timers() or {}
    tmTitle:SetWidth(w - 14)
    local y = -(math.ceil(tmTitle:GetStringHeight() or 12) + 10)
    for i, t in ipairs(timers) do
      local g = TimerGroup(i)
      g.index = i
      g.name:SetText(L.PCD_TIMER:format(i))
      g.name:ClearAllPoints()
      g.name:SetPoint("TOPLEFT", tmList, "TOPLEFT", 0, y)
      g.fill:SetColorTexture(tonumber(t.c:sub(1, 2), 16) / 255, tonumber(t.c:sub(3, 4), 16) / 255, tonumber(t.c:sub(5, 6), 16) / 255, 1)
      for _, part in ipairs(g.parts) do part:Show() end
      g.Fill()
      y = y - 58
    end
    for i = #timers + 1, #tmGroups do for _, part in ipairs(tmGroups[i].parts) do part:Hide() end end
    tmAdd:ClearAllPoints()
    tmAdd:SetPoint("TOPLEFT", tmList, "TOPLEFT", 0, y - 2)
    tmAdd:SetShown(#timers < ns.ProfCD.MAX_TIMERS)
    local h = -y + 30
    tmList:SetSize(w, h)
    return h
  end
  Row(tmList, 40, TimerRows, function() return ns:ProfCooldowns() and ns.ProfCD ~= nil end, 4)

  Use(mainSection)
  -- How the addon works: its text in a framed box, the page scrolling over it
  TextRow(Text("GameFontNormalLarge", "SP_HOW"), 14, 12)
  local box = CreateFrame("Frame", nil, body, "InsetFrameTemplate")
  local readme = box:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  readme:SetPoint("TOPLEFT", 10, -8)
  readme:SetJustifyH("LEFT")
  if readme.SetJustifyV then readme:SetJustifyV("TOP") end
  if readme.SetSpacing then readme:SetSpacing(3) end
  readme:SetWordWrap(true)
  labels[#labels + 1] = function() readme:SetText(L.SP_README) end
  Row(box, 10, function(w)
    box:SetWidth(w - 10)
    readme:SetWidth(w - 34)
    local h = math.ceil(readme:GetStringHeight() or 0) + 18
    box:SetHeight(h)
    return h
  end, nil, 6)
  page.readme = readme
end

-- Shown by the game's options panel (each time it opens, and when the page is picked).
function page:OnRefresh()
  if not ns.sv then return end
  if not built then Build() end
  Update()
end

function ns:RefreshSettingsPage()
  if built and (page:IsVisible() or pcdPage:IsVisible()) then Update() end
  if self.RefreshThemeSettings then self:RefreshThemeSettings() end -- (the subject pages' boxes: QoL.lua)
end
-- The profession cooldowns' page: the same (built with the root page)
function pcdPage:OnRefresh()
  if not ns.sv then return end
  if not built then Build() end
  Update()
end
pcdPage:SetScript("OnShow", pcdPage.OnRefresh)

-- Registered as the addon loads, so the AddOns tab lists it from the first opening on: "Clara", its name
-- starting with a space (the game lists the addons by name, and a space comes before every letter and
-- "!": the first of the list). Under it, first, Clara Combo Points (the bar's own options: the options
-- window, Options.lua), then the modules' pages by theme (QoL.lua).
if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
  local ok, category = pcall(Settings.RegisterCanvasLayoutCategory, page, " Clara")
  if ok and category then
    Settings.RegisterAddOnCategory(category)
    ns.settingsCategory = category
    if Settings.RegisterCanvasLayoutSubcategory and ns.CorePage then
      local ok2, core = pcall(Settings.RegisterCanvasLayoutSubcategory, category, ns.CorePage(), "Clara Combo Points")
      if ok2 and core then ns.coreCategory = core end
    end
  end
end
