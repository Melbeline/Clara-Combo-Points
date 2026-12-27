-- The game's full-window chat bug set right (ChatWatch.lua): the game's own circular buffer (CircularBuffer.lua, its
-- logic copied here), full, rebuilt by RemoveIf (RemoveMessagesByPredicate: Clara's quiet login after a /reload, a
-- channel left) sets its head to its size instead of 0; the next line written goes past the end and the oldest line
-- (of the session before) reads as the newest. Clara gives the window one more line of room (the game's SetMaxLines)
-- as soon as a rebuild leaves it full: the newest line is the one just written, every line kept in order.
local M, S = MOCK, MOCK.state
local out = function(s) io.write(tostring(s), "\n") end
local fails = 0
local function check(c, m) out((c and "  ok   " or "  FAIL ") .. m); if not c then fails = fails + 1 end end

-- Blizzard_SharedXML/CircularBuffer.lua, its logic (the head a plain number here)
local function NewBuffer(maxElements)
  local b = { head = 0, max = maxElements, elements = {} }
  function b:GetMaxNumElements() return self.max end
  function b:GetNumElements() return #self.elements end
  function b:CalculateElementIndexFromGlobalIndex(g) if g == 0 then return self.max end return (g - 1) % self.max + 1 end
  function b:CalculateElementIndex(index) return self:CalculateElementIndexFromGlobalIndex(self.head - index + 1) end
  function b:GetEntryAtIndex(index)
    if index > 0 and index <= self:GetNumElements() then return self.elements[self:CalculateElementIndex(index)] end
  end
  function b:PushFront(e)
    self.head = self.head + 1
    local i = self.head
    self.elements[i] = e
    self.head = i % self.max
    return i
  end
  function b:ReplaceElements(elements)
    if #elements == 0 then self.head = 0 else self.head = (#elements - 1) % self.max + 1 end
    self.elements = elements
  end
  function b:RemoveIf(pred)
    local elements = {}
    for i = self:GetNumElements(), 1, -1 do
      local e = self.elements[self:CalculateElementIndex(i)]
      if not pred(e.message) then elements[#elements + 1] = e end
    end
    self:ReplaceElements(elements)
  end
  function b:SetMaxNumElements(maxElements)
    if self.max ~= maxElements then
      local elements = {}
      local n = math.min(maxElements, #self.elements)
      for i = 1, n do elements[i] = self:GetEntryAtIndex(n - i + 1) end
      self.max = maxElements
      self:ReplaceElements(elements)
    end
  end
  return b
end
local function NewWindow(name, maxLines)
  local f = CreateFrame("Frame", name, UIParent)
  f.historyBuffer = NewBuffer(maxLines)
  function f:AddMessage(text) self.historyBuffer:PushFront({ message = text }) end
  function f:RemoveMessagesByPredicate(pred) self.historyBuffer:RemoveIf(pred) end
  function f:SetMaxLines(n) self.historyBuffer:SetMaxNumElements(n) end
  function f:Newest() local e = self.historyBuffer:GetEntryAtIndex(1) return e and e.message end
  return f
end

S.class = "ROGUE"; S.locale = "enUS"
local ns = {}
M.LoadAddon(ADDON_DIR, ns)
M.Fire("ADDON_LOADED", "ClaraComboPoints"); M.Fire("PLAYER_LOGIN"); M.Fire("PLAYER_ENTERING_WORLD")

out("== the game's bug, a window Clara does not watch")
local bare = NewWindow("ClaraBugBare", 10)
for i = 1, 10 do bare:AddMessage("old " .. i) end
bare:RemoveMessagesByPredicate(function() return false end) -- (nothing removed: the buffer stays full)
bare:AddMessage("new")
check(bare:Newest() == "old 1", "reproduced: the oldest line reads as the newest (" .. tostring(bare:Newest()) .. ")")

out("== a window Clara watches: set right")
local win = NewWindow("ClaraBugWatched", 10)
ns.ChatWatchHook(win, "ClaraBugWatched")
for i = 1, 10 do win:AddMessage("old " .. i) end
local before = ns.ChatWatchRepaired()
win:RemoveMessagesByPredicate(function() return false end)
check(ns.ChatWatchRepaired() == before + 1 and win.historyBuffer:GetMaxNumElements() == 11, "the full buffer given one more line of room")
win:AddMessage("new")
check(win:Newest() == "new", "the newest line is the one just written (" .. tostring(win:Newest()) .. ")")
local order = {}
for i = win.historyBuffer:GetNumElements(), 1, -1 do order[#order + 1] = win.historyBuffer:GetEntryAtIndex(i).message end
check(table.concat(order, ",") == "old 1,old 2,old 3,old 4,old 5,old 6,old 7,old 8,old 9,old 10,new", "every line kept, in order: " .. table.concat(order, ","))
out("== a line removed (the buffer no longer full): nothing more to do")
before = ns.ChatWatchRepaired()
win:RemoveMessagesByPredicate(function(t) return t == "old 3" end)
check(ns.ChatWatchRepaired() == before and win:Newest() == "new", "left as it is")
win:AddMessage("newer")
check(win:Newest() == "newer", "the next line the newest")
out("== /cl chat says it")
check(ns:ChatReport():find("full-window bug set right this session", 1, true) ~= nil, "in the report")
out("")
out(fails .. " failure(s)")
