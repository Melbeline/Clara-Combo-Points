local C_Timer = ClaraTimerProxy or C_Timer; local hooksecurefunc = ClaraHookProxy or hooksecurefunc; -- Clara Combo Points - Leatrix Plus's options among Clara's own, on Clara's pages by subject (QoL.lua: the themes'
-- pages), with the game's controls: its check boxes, sliders and dropdowns. No page of its own and no window of its
-- own: its quest and gossip automations on Quests and progress, its vendors on Economy and professions, its chat and
-- social options on Chat, its minimap, tooltip, text and frames on Interface, its graphics, sound and game options on
-- System; under the same headings as in its window (the same heading on two of its pages: one section). Under an
-- option with a gear, the settings of its configuration panel (greyed out while the option is off); a button to that
-- panel only for what a page cannot show (lists, text, positions). Each row works the option's own control in its
-- window (Leatrix_Plus.lua keeps them: its mirror, the window itself never shown), so every option does exactly what
-- it does there. /ltp, its minimap button and its key binding open these pages.
local _, ClaraNS = ...
if not ClaraNS.LeatrixPlus then return end
local Leatrix_Plus = ClaraNS.LeatrixPlus

-- The pages of its window, in its order (Home and Media have no options)
local PAGES = { "Page1", "Page2", "Page3", "Page4", "Page5", "Page6", "Page7", "Page8" }
-- Where they go: Clara's page for the subject (a page of its window, or each of its headings on it)
local ROUTE = {
  Page1 = { Character = "quests.auto", Vendors = "economy.items" },
  Page2 = "chat.social", Page3 = "chat.window", Page4 = "interface.text",
  Page5 = { Enhancements = "interface.text", Extras = "interface.general" },
  Page6 = "interface.text", Page7 = "system", Page8 = "system",
}
-- An option somewhere else than its heading says: { page, section } (section: its heading's text, a key of Clara's
-- texts (TPH_...), or false: Clara's own last section there, no heading)
local FIELD_ROUTE = {
  AutomateQuests = { "quests.auto", "Automation" }, AutomateGossip = { "quests.auto", "Automation" },
  AutoAcceptSummon = { "quests.auto", "Automation" }, AutoAcceptRes = { "quests.auto", "Automation" },
  AutoReleasePvP = { "quests.auto", "Automation" },
  LevelUpScreenshot = { "system", false }, -- (beside Clara's screenshots)
  MinimapModder = { "interface.minimap", "TPH_MINIMAP" }, TipModEnable = { "interface.minimap", "TPH_TOOLTIP" },
  ShowMinimapIcon = { "system", "Leatrix Plus" },
}
-- Not shown: Clara's own settings (its boxes on Quests and progress)
local SKIP = { ClaraQuestPlates = true, ClaraGroupFinderZone = true }
-- Options whose configuration panel the page shows whole: no button to it
local WHOLE = { MuteMountSounds = true, MuteGameSounds = true, FasterLooting = true, AutomateQuests = true,
  AutoRepairGear = true, ShowPlayerChain = true, ClassColFrames = true, QuestFontChange = true, MaxChatHstory = true,
  FilterChatMessages = true, AutoAcceptRes = true, AutoReleasePvP = true, SetWeatherDensity = true }
-- The page of Clara's each page of its window opens (its window asked for: /ltp, its minimap button, a panel's back)
local PAGE_OPENS = { Page0 = "interface.general", Page1 = "quests.auto", Page2 = "chat.social", Page3 = "chat.window",
  Page4 = "interface.text", Page5 = "interface.general", Page6 = "interface.text", Page7 = "system", Page8 = "system" }

local function RelayoutVisible()
  local list = SettingsPanel and SettingsPanel.GetSettingsList and SettingsPanel:GetSettingsList()
  local box = list and list.ScrollBox
  if box and box.ForEachFrame then
    box:ForEachFrame(function(frame) if frame.EvaluateState then pcall(frame.EvaluateState, frame) end end)
  end
end

function Leatrix_Plus.BuildSettingsPages()
  local m = Leatrix_Plus.mirror
  if not (m and ClaraNS.ThemePage and ClaraNS:ThemePage("interface.general") and Settings and Settings.RegisterVerticalLayoutSubcategory and Settings.RegisterProxySetting
    and Settings.CreateCheckbox and Settings.CreateSlider and Settings.CreateDropdown) then return nil end
  local LC, CB, L = m.LC, m.CB, m.L
  local CL = ClaraNS.L
  local function Text(key) local t = key and L[key]; return (type(t) == "string" and t ~= "") and t or key end

  -- which page or panel a control is on
  local pageOf = {}
  for _, page in ipairs(PAGES) do if LC[page] then pageOf[LC[page]] = page end end
  local function Owner(frame)
    for _ = 1, 8 do
      if not frame then return nil end
      if pageOf[frame] or m.panels[frame] then return frame end
      frame = frame.GetParent and frame:GetParent() or nil
    end
  end
  local byOwner = {}
  for _, c in ipairs(m.controls) do
    local owner = Owner(c.parent)
    if owner then
      byOwner[owner] = byOwner[owner] or {}
      table.insert(byOwner[owner], c)
    end
  end
  -- a configuration panel's option: the main check box of the same caption
  local panelsOf = {}
  for _, panel in ipairs(m.panelList) do
    local title = m.panels[panel].title
    if title then
      panelsOf[title] = panelsOf[title] or {}
      table.insert(panelsOf[title], panel)
    end
  end

  local function Button(layout, label, text, onClick, tooltip)
    if CreateSettingsButtonInitializer and layout and layout.AddInitializer then
      layout:AddInitializer(CreateSettingsButtonInitializer(label, text, onClick, tooltip, false))
    end
  end
  local function Header(layout, text)
    if CreateSettingsListSectionHeaderInitializer and layout and layout.AddInitializer then
      layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(text))
    end
  end
  local function Reload() if C_UI and C_UI.Reload then C_UI.Reload() else ReloadUI() end end

  local made = { pages = {}, rows = 0 }
  Leatrix_Plus.settingsPages = made

  local registered = {}
  local function Register(category, c, kind, default, set)
    if registered[c.field] then return nil end -- (one row per option, where it first shows)
    registered[c.field] = true
    return Settings.RegisterProxySetting(category, "ClaraLeaPlus_" .. c.field, kind, c.label, default,
      function()
        local v = LC[c.field]
        if kind == Settings.VarType.Boolean then return v == "On" end
        if v == nil then return default end
        return v
      end,
      function(v)
        set(v)
        RelayoutVisible()
      end)
  end

  local function Check(category, c, tooltip)
    local default = m.defaults[c.field] == "On"
    local setting = Register(category, c, Settings.VarType.Boolean, default, function(v)
      local box = CB[c.field]
      if box and box.SetChecked and box.GetScript then
        box:SetChecked(v and true or false)
        local click = box:GetScript("OnClick")
        if click then click(box, "LeftButton") else LC[c.field] = v and "On" or "Off" end
      else
        LC[c.field] = v and "On" or "Off"
      end
    end)
    if not setting then return nil end
    made.rows = made.rows + 1
    return Settings.CreateCheckbox(category, setting, tooltip)
  end

  local function Slider(category, c, tooltip)
    local default = tonumber(m.defaults[c.field]) or tonumber(LC[c.field]) or c.low
    local setting = Register(category, c, Settings.VarType.Number, default, function(v)
      local slider = CB[c.field]
      if slider and slider.SetValue then slider:SetValue(v) else LC[c.field] = v end
    end)
    local options = Settings.CreateSliderOptions(c.low, c.high, c.step)
    local label = MinimalSliderWithSteppersMixin and MinimalSliderWithSteppersMixin.Label
    if options.SetLabelFormatter and label and label.Right then
      options:SetLabelFormatter(label.Right, function(v)
        local ok, s = pcall(string.format, c.form or "%.0f", v)
        return ok and s or tostring(v)
      end)
    end
    if not setting then return nil end
    made.rows = made.rows + 1
    return Settings.CreateSlider(category, setting, options, tooltip)
  end

  local function Dropdown(category, c)
    local items = c.items or {}
    local first = items[1] and items[1][2]
    local kind = type(first) == "number" and Settings.VarType.Number or Settings.VarType.String
    local default = m.defaults[c.field] or LC[c.field] or first
    local setting = Register(category, c, kind, default, function(v)
      LC[c.field] = v
      local dropdown = CB[c.field]
      if dropdown then
        if dropdown.SignalUpdate then pcall(dropdown.SignalUpdate, dropdown) end
        if dropdown.TriggerEvent and DropdownButtonMixin and DropdownButtonMixin.Event then
          pcall(dropdown.TriggerEvent, dropdown, DropdownButtonMixin.Event.OnMenuClose, dropdown)
        end
      end
    end)
    local function Options()
      local container = Settings.CreateControlTextContainer()
      for _, item in ipairs(items) do container:Add(item[2], tostring(item[1])) end
      return container:GetData()
    end
    if not setting then return nil end
    made.rows = made.rows + 1
    return Settings.CreateDropdown(category, setting, Options)
  end

  local function Parent(init, parentInit, field)
    if not init then return end
    local function on() return LC[field] == "On" end
    if parentInit and init.SetParentInitializer then
      init:SetParentInitializer(parentInit, on)
    elseif init.AddModifyPredicate then
      init:AddModifyPredicate(on)
    end
  end

  -- a configuration panel's own settings, under its option
  local function PanelRows(category, layout, panel, optionInit, optionField)
    local lastHeading
    for _, c in ipairs(byOwner[panel] or {}) do
      if c.kind == "heading" then
        lastHeading = Text(c.caption)
      elseif c.kind == "check" and c.field then
        c.label = Text(c.caption)
        Parent(Check(category, c, c.tip and Text(c.tip) or nil), optionInit, optionField)
      elseif c.kind == "slider" and c.field and CB[c.field] then
        c.label = lastHeading or Text(c.tip)
        Parent(Slider(category, c, c.tip and Text(c.tip) or nil), optionInit, optionField)
      elseif c.kind == "dropdown" and c.field then
        c.label = Text(c.caption)
        Parent(Dropdown(category, c), optionInit, optionField)
      end
    end
  end

  -- Its options in its window's order, each with where it goes: a page of Clara's, a section on it
  local dest, order = {}, {}
  local function Dest(id)
    local d = dest[id]
    if not d then
      local category, layout = ClaraNS:ThemePage(id)
      if not category then return nil end
      d = { id = id, category = category, layout = layout, sections = {}, list = {} }
      dest[id] = d
      order[#order + 1] = d
    end
    return d
  end
  for _, page in ipairs(PAGES) do
    local frame = LC[page]
    local heading, headingText
    for _, c in ipairs(frame and byOwner[frame] or {}) do
      if c.kind == "heading" then
        heading, headingText = c.caption, Text(c.caption)
      elseif c.kind == "check" and c.field and not SKIP[c.field] then
        local route, id, section = FIELD_ROUTE[c.field], nil, headingText
        if route then
          id, section = route[1], route[2]
          if section then section = section:find("^TPH_") and CL[section] or Text(section) end
        else
          id = ROUTE[page]
          if type(id) == "table" then id = id[heading] end
        end
        local d = id and Dest(id)
        if d then
          local key = section or false
          local sec = d.sections[key]
          if not sec then
            sec = { text = section, units = {} }
            d.sections[key] = sec
            if key == false then table.insert(d.list, 1, sec) else d.list[#d.list + 1] = sec end
          end
          sec.units[#sec.units + 1] = c
          if c.reload then d.reload = true end
        end
      end
    end
  end

  -- Then each page's rows: its sections, each under its heading, each option with its panel's settings
  for _, d in ipairs(order) do
    made.pages[#made.pages + 1] = { page = d.id, category = d.category, layout = d.layout }
    for _, sec in ipairs(d.list) do
      if sec.text then Header(d.layout, sec.text) end
      for _, c in ipairs(sec.units) do
        c.label = Text(c.caption) .. (c.reload and "*" or "")
        local tip = c.tip and Text(c.tip) or ""
        if c.reload then tip = tip .. "|n|n* " .. Text("Requires UI reload.") end
        local init = Check(d.category, c, tip)
        local box = CB[c.field]
        if init and init.AddModifyPredicate and box and box.IsEnabled then
          init:AddModifyPredicate(function() return box:IsEnabled() and true or false end) -- (as its window locks it)
        end
        -- its configuration panel: its settings here, then (what a page cannot show) a button to the panel itself
        local gear = box and m.gears[box]
        if gear and panelsOf[c.caption] then -- (its panel is made once the option is on: after the reload it asks)
          for _, panel in ipairs(panelsOf[c.caption] or {}) do PanelRows(d.category, d.layout, panel, init, c.field) end
          if not WHOLE[c.field] then
            Button(d.layout, "", CL.LEAPLUS_MORE, function()
              local button = CB[gear]
              local click = button and button.GetScript and button:GetScript("OnClick")
              if click then click(button, "LeftButton") end
            end, CL.LEAPLUS_MORE_TIP)
          end
        end
      end
    end
    if d.reload then Button(d.layout, "", CL.RELOAD_UI, Reload, CL.LEAPLUS_RELOAD_TIP) end
  end

  -- Its window never shown: asked for (/ltp, its minimap button, its key, a configuration panel's back button), it
  -- opens the page of Clara's with the same options instead (out of a fight: the game's options are not opened in one)
  local window = LC.PageF
  if window and window.HookScript and not Leatrix_Plus.redirected then
    Leatrix_Plus.redirected = true
    local wanted
    for page, id in pairs(PAGE_OPENS) do
      local f = LC[page]
      if f and f.Show then hooksecurefunc(f, "Show", function() wanted = id end) end
    end
    window:HookScript("OnShow", function(self)
      self:Hide()
      C_Timer.After(0, function() -- (its page shown right after it, or before)
        local category = ClaraNS:ThemePage(wanted or "interface.general")
        wanted = nil
        if category then ClaraNS:OpenSettingsTo(category) end
      end)
    end)
  end
  Leatrix_Plus.windowOpens = PAGE_OPENS
  return (ClaraNS:ThemePage("interface.general"))
end

-- Its options marked * changed since the last reload (its own Reload button lit): a reload waits
if ClaraNS.AddReloadCheck then ClaraNS:AddReloadCheck(function()
  local m = Leatrix_Plus.mirror
  local button = m and m.CB and m.CB.ReloadUIButton
  if button and button.IsEnabled and button:IsEnabled() then return "Leatrix Plus" end
end) end
