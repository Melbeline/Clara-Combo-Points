local C_Timer = ClaraTimerProxy or C_Timer; -- Clara Combo Points - the main action bar's page arrows and number on its right, as in Classic 1.15.9 (after the 12th
-- button), instead of on its left where WoW Forever's bar has them. A box on Clara's page switches between the two (on
-- the right by default). Moved out of combat only (the bar's frames are the game's: never touched in a fight), again
-- after Edit Mode lays the bar out, and back to the game's own place when unticked. ClassicUI's bar (its own arrows,
-- already on the right): left alone.
local ADDON, ns = ...

function ns:PageArrowsRight() return not self.sv or self.sv.pageArrowsRight ~= false end

local saved -- (the game's own anchor, to put it back)
local pending = false

local function Widget()
  local bar = rawget(_G, "MainActionBar") or rawget(_G, "MainMenuBar")
  local page = bar and bar.ActionBarPageNumber
  return bar, page
end

local function Place()
  local bar, page = Widget()
  if not (bar and page and page.ClearAllPoints) then return false end
  if ns.QolRuns and ns:QolRuns("classicui") then return false end
  if InCombatLockdown() then
    pending = true
    return false
  end
  if not saved then
    local ok, point, rel, relPoint, x, y = pcall(page.GetPoint, page, 1)
    if ok and point then saved = { point, rel, relPoint, x, y } end
  end
  page:ClearAllPoints()
  if ns:PageArrowsRight() then
    -- (against the 12th button, on the bar's own right margin: further right, they sat on the micro menu's character
    -- button when the menu is placed just after the bar)
    page:SetPoint("BOTTOMLEFT", bar, "BOTTOMRIGHT", -5, 9)
  elseif saved then
    page:SetPoint(saved[1], saved[2], saved[3], saved[4], saved[5])
  else
    page:SetPoint("BOTTOMRIGHT", bar, "BOTTOMLEFT", -4, 9) -- (the game's: MainActionBar.xml)
  end
  return true
end
ns.PageArrowsPlace = Place -- (for the tests)

function ns:SetPageArrowsRight(on)
  if not self.sv then return end
  if on then self.sv.pageArrowsRight = nil else self.sv.pageArrowsRight = false end
  Place()
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_REGEN_ENABLED" then
    if pending then pending = false; Place() end
  else
    C_Timer.After(0.5, Place) -- (after the game's own layout)
  end
end)
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "EDIT_MODE_LAYOUTS_UPDATED" }) do
  pcall(events.RegisterEvent, events, e)
end
