-- This mock's ScrollBox (the game's is Blizzard_SharedXML/Shared/Scroll: a list made of the frames its view acquires
-- for the elements in sight, from templates, kept in pools). Here: the elements from the scroll offset on, as many as
-- the box's height holds (all of them when it has none, up to 200), each given a frame of its template (a pool per
-- template, as the game keeps them), its accessors (GetElementData...), then its initializer, with the box's events
-- (OnAcquiredFrame, OnInitializedFrame, OnReleasedFrame) where the game sends them. Its methods the game has that this
-- mock does not write out are there through the template's mixins (forever_frames.lua), doing nothing.
local M = ...
local MAX_FRAMES = 200

local function Box(self)
  local sb = rawget(self, "_sb")
  if not sb then
    sb = { frames = {}, pools = {}, offset = 0, pan = 20 }
    rawset(self, "_sb", sb)
    if not rawget(self, "_callbacks") then CallbackRegistryMixin.OnLoad(self) end
  end
  return sb
end
-- (what a tree's provider is asked with: the game's tree view reads only the nodes shown, ExcludeCollapsed)
local function Ex(sb) if sb.view and sb.view._tree then return TreeDataProviderConstants.ExcludeCollapsed end end
-- (a template's frame type: the game's or an addon's template, or the type itself, "Button", "Frame")
local function TemplateKind(t)
  if type(t) ~= "string" then return "Frame", nil end
  if M.classes and M.classes[t] then return t, nil end
  local first = t:match("^%s*([^,%s]+)")
  local G = M.gameTemplates and M.gameTemplates[first]
  if G then return G[1], t end
  local X = M.xmlTemplates and M.xmlTemplates[first]
  if X then return X.tag, t end
  return "Frame", t
end

-- the views (CreateScrollBoxListLinearView, ...TreeListView, CreateScrollBoxLinearView): what the game's keep that
-- this mock uses; their other methods there, doing nothing
local function NewView(mixin, list, tree, ...)
  local v = { _list = list, _tree = tree, _padding = { ... } }
  function v:SetElementInitializer(template, initializer)
    self._factory = function(factory) factory(template, initializer) end
  end
  function v:SetElementFactory(fn) self._factory = fn end
  function v:SetElementExtent(e) self._extent = e end
  function v:SetElementExtentCalculator(fn) self._calc = fn end
  function v:GetElementExtentCalculator() return self._calc end
  function v:SetElementResetter(fn) self._resetter = fn end
  function v:SetElementIndent(n) self._indent = n end
  function v:GetElementIndent() return self._indent or 0 end
  function v:SetPadding(...) self._padding = { ... } end
  function v:SetPanExtent(e) self._pan = e end
  function v:GetPanExtent() return self._pan end
  function v:SetScrollBox(box) self._box = box end
  function v:GetScrollBox() return self._box end
  function v:GetDataProvider() return self._box and self._box:GetDataProvider() end
  function v:GetFrames() return self._box and self._box:GetFrames() or {} end
  function v:ForEachFrame(fn) if self._box then self._box:ForEachFrame(fn) end end
  function v:EnumerateFrames() return ipairs(self:GetFrames()) end
  function v:FindFrame(elementData) return self._box and self._box:FindFrame(elementData) end
  function v:IsInitialized() return self._box ~= nil end
  if M.ApplyGameMixin then M.ApplyGameMixin(v, mixin) end
  return v
end
function CreateScrollBoxListLinearView(top, bottom, left, right, spacing)
  return NewView("ScrollBoxListLinearViewMixin", true, false, top, bottom, left, right, spacing)
end
function CreateScrollBoxListTreeListView(indent, top, bottom, left, right, spacing)
  local v = NewView("ScrollBoxListTreeListViewMixin", true, true, top, bottom, left, right, spacing)
  v._indent = indent
  return v
end
function CreateScrollBoxLinearView(top, bottom, left, right, spacing)
  return NewView("ScrollBoxLinearViewMixin", false, false, top, bottom, left, right, spacing)
end

ScrollBoxBaseMixin = {}
function ScrollBoxBaseMixin:Init(view)
  local sb = Box(self)
  self:SetView(view)
  sb.inited = true
  self:FullUpdate()
end
function ScrollBoxBaseMixin:SetView(view) Box(self).view = view; if view then view._box = self end end
function ScrollBoxBaseMixin:GetView() return Box(self).view end
function ScrollBoxBaseMixin:HasView() return Box(self).view ~= nil end
function ScrollBoxBaseMixin:GetScrollTarget() return self.ScrollTarget end
function ScrollBoxBaseMixin:SetUpdateLocked(v) Box(self).locked = v end
function ScrollBoxBaseMixin:IsUpdateLocked() return Box(self).locked == true end
function ScrollBoxBaseMixin:GetFrames() local out = {} for i, e in ipairs(Box(self).frames) do out[i] = e.frame end return out end
function ScrollBoxBaseMixin:GetFrameCount() return #Box(self).frames end
function ScrollBoxBaseMixin:FindFrame(elementData)
  for _, e in ipairs(Box(self).frames) do if e.data == elementData then return e.frame end end
end
function ScrollBoxBaseMixin:FindFrameByPredicate(pred)
  for _, e in ipairs(Box(self).frames) do if pred(e.frame, e.data) then return e.frame end end
end
function ScrollBoxBaseMixin:SetPanExtent(e) Box(self).pan = e end
function ScrollBoxBaseMixin:GetPanExtent() return Box(self).pan end
function ScrollBoxBaseMixin:SetInterpolateScroll(v) Box(self).interpolate = v end
function ScrollBoxBaseMixin:GetInterpolateScroll() return Box(self).interpolate == true end
function ScrollBoxBaseMixin:CanInterpolateScroll() return Box(self).interpolate == true end
function ScrollBoxBaseMixin:GetVisibleExtent() return self:GetHeight() or 0 end
function ScrollBoxBaseMixin:GetExtent() return Box(self).extent or 0 end
function ScrollBoxBaseMixin:GetDerivedExtent() return self:GetExtent() end
function ScrollBoxBaseMixin:GetDerivedScrollRange() return math.max(0, self:GetExtent() - self:GetVisibleExtent()) end
function ScrollBoxBaseMixin:GetDerivedScrollOffset() return Box(self).offset end
function ScrollBoxBaseMixin:HasScrollableExtent() return self:GetDerivedScrollRange() > 0 end
function ScrollBoxBaseMixin:GetVisibleExtentPercentage()
  local ext = self:GetExtent()
  if ext <= 0 then return 1 end
  return math.min(1, self:GetVisibleExtent() / ext)
end
function ScrollBoxBaseMixin:GetScrollPercentage()
  local range = self:GetDerivedScrollRange()
  if range <= 0 then return 0 end
  return Box(self).offset / range
end
function ScrollBoxBaseMixin:ScrollToOffset(offset)
  local sb = Box(self)
  sb.offset = math.max(0, math.min(offset or 0, self:GetDerivedScrollRange()))
  self:FullUpdate()
  self:TriggerEvent("OnScroll", self:GetScrollPercentage(), self:GetVisibleExtentPercentage(), 0)
end
function ScrollBoxBaseMixin:SetScrollPercentage(p) self:ScrollToOffset((p or 0) * self:GetDerivedScrollRange()) end
function ScrollBoxBaseMixin:ScrollToBegin() self:ScrollToOffset(0) end
function ScrollBoxBaseMixin:ScrollToEnd() self:ScrollToOffset(self:GetDerivedScrollRange()) end
function ScrollBoxBaseMixin:ScrollInDirection(pct, direction)
  self:ScrollToOffset(Box(self).offset + (direction or 1) * (Box(self).pan or 20))
end
function ScrollBoxBaseMixin:IsAtBegin() return Box(self).offset <= 0 end
function ScrollBoxBaseMixin:IsAtEnd() return Box(self).offset >= self:GetDerivedScrollRange() end
function ScrollBoxBaseMixin:Layout() self:FullUpdate() end
-- (a box that is not a list: the scroll target's own children, laid out by the addon; its extent their height)
function ScrollBoxBaseMixin:FullUpdate()
  local sb = Box(self)
  if not sb.inited or sb.locked then return end
  if sb.view and sb.view._list then return ScrollBoxListMixin.FullUpdateList(self) end
  local target = self.ScrollTarget
  sb.extent = target and target.GetHeight and target:GetHeight() or 0
  self:TriggerEvent("OnLayout")
end

ScrollBoxListMixin = {}
ScrollBoxListMixin.Event = { OnAcquiredFrame = "OnAcquiredFrame", OnInitializedFrame = "OnInitializedFrame",
  OnReleasedFrame = "OnReleasedFrame", OnDataRangeChanged = "OnDataRangeChanged", OnUpdate = "OnUpdate",
  OnDataProviderReassigned = "OnDataProviderReassigned", OnScroll = "OnScroll", OnLayout = "OnLayout" }
ScrollBoxBaseMixin.Event = ScrollBoxListMixin.Event
local function Release(self, sb)
  local view = sb.view
  for _, e in ipairs(sb.frames) do
    if view and view._resetter then view._resetter(e.frame, e.data) end
    self:TriggerEvent("OnReleasedFrame", e.frame, e.data)
    e.frame:Hide(); e.frame:ClearAllPoints()
    e.frame.GetElementData, e.frame.GetElementDataIndex, e.frame.ElementDataMatches = nil, nil, nil
    sb.pools[e.key] = sb.pools[e.key] or {}
    table.insert(sb.pools[e.key], e.frame)
  end
  sb.frames = {}
end
function ScrollBoxListMixin.FullUpdateList(self)
  local sb = Box(self)
  if sb.updating then sb.again = true return end
  sb.updating = true
  repeat
    sb.again = false
    Release(self, sb)
    local view, dp = sb.view, sb.provider
    local total, y = 0, 0
    if view and dp and view._factory then
      local room = self:GetHeight() or 0
      if room <= 0 then room = math.huge end
      local pad = view._padding or {}
      local left, spacing = pad[3] or 0, pad[5] or 0
      for index, elementData in dp:Enumerate(nil, nil, Ex(sb)) do
        local extent = view._calc and view._calc(index, elementData) or view._extent
        local made
        local top = total
        if top + (extent or 20) > sb.offset and y < room and #sb.frames < MAX_FRAMES then
          view._factory(function(template, initializer)
            local kind, tmpl = TemplateKind(template)
            local key = tostring(template)
            local pool = sb.pools[key]
            local frame = pool and table.remove(pool)
            local new = frame == nil
            if new then frame = CreateFrame(kind, nil, self.ScrollTarget or self, tmpl) end
            frame.GetElementData = function() return elementData end
            frame.GetElementDataIndex = function() return index end
            frame.ElementDataMatches = function(_, other) return other == elementData end
            table.insert(sb.frames, { frame = frame, data = elementData, key = key, index = index })
            self:TriggerEvent("OnAcquiredFrame", frame, elementData, new)
            local indent = view._tree and elementData.GetDepth and (view._indent or 0) * math.max(0, elementData:GetDepth() - 1) or 0
            frame:ClearAllPoints()
            frame:SetPoint("TOPLEFT", self.ScrollTarget or self, "TOPLEFT", left + indent, -(top - sb.offset))
            if extent then frame:SetHeight(extent) end
            if initializer then initializer(frame, elementData) end
            frame:Show()
            self:TriggerEvent("OnInitializedFrame", frame, elementData)
            made = frame
          end, elementData)
          if made and not extent then extent = made:GetHeight() end
          y = y + (extent or 20)
        end
        total = total + (extent or 20) + spacing
      end
    end
    sb.extent = total
    if sb.offset > math.max(0, total - (self:GetHeight() or 0)) then sb.offset = math.max(0, total - (self:GetHeight() or 0)) end
  until not sb.again
  sb.updating = false
  self:TriggerEvent("OnLayout")
  self:TriggerEvent("OnUpdate")
end
function ScrollBoxListMixin:SetDataProvider(dp, retainScrollPosition)
  local sb = Box(self)
  if sb.provider and sb.provider.UnregisterCallback then
    for _, e in ipairs({ "OnSizeChanged", "OnInsert", "OnRemove", "OnSort", "OnMove" }) do sb.provider:UnregisterCallback(e, self) end
  end
  sb.provider = dp
  if not retainScrollPosition then sb.offset = 0 end
  if dp and dp.RegisterCallback then
    local function changed() self:FullUpdate() end
    for _, e in ipairs({ "OnSizeChanged", "OnSort", "OnMove" }) do dp:RegisterCallback(e, changed, self) end
  end
  self:TriggerEvent("OnDataProviderReassigned")
  self:FullUpdate()
end
function ScrollBoxListMixin:GetDataProvider() return Box(self).provider end
function ScrollBoxListMixin:HasDataProvider() return Box(self).provider ~= nil end
function ScrollBoxListMixin:RemoveDataProvider() self:SetDataProvider(nil) end
function ScrollBoxListMixin:FlushDataProvider() local dp = Box(self).provider if dp then dp:Flush() end end
function ScrollBoxListMixin:ClearDataProvider() self:SetDataProvider(nil) end
function ScrollBoxListMixin:ForEachFrame(fn) for _, e in ipairs({ unpack(Box(self).frames) }) do fn(e.frame, e.data) end end
function ScrollBoxListMixin:ReverseForEachFrame(fn)
  local list = Box(self).frames
  for i = #list, 1, -1 do fn(list[i].frame, list[i].data) end
end
function ScrollBoxListMixin:EnumerateFrames() return ipairs(self:GetFrames()) end
function ScrollBoxListMixin:ReinitializeFrames() self:FullUpdate() end
function ScrollBoxListMixin:Rebuild() self:FullUpdate() end
function ScrollBoxListMixin:EnumerateDataProvider(b, e) local sb = Box(self) local dp = sb.provider if dp then return dp:Enumerate(b, e, Ex(sb)) end return ipairs({}) end
function ScrollBoxListMixin:EnumerateDataProviderEntireRange() return self:EnumerateDataProvider() end
function ScrollBoxListMixin:ForEachElementData(fn) local sb = Box(self) local dp = sb.provider if dp then dp:ForEach(fn, Ex(sb)) end end
function ScrollBoxListMixin:FindElementData(index) local sb = Box(self) local dp = sb.provider return dp and dp:Find(index, Ex(sb)) end
function ScrollBoxListMixin:FindElementDataIndex(d) local sb = Box(self) local dp = sb.provider return dp and dp:FindIndex(d, Ex(sb)) end
function ScrollBoxListMixin:FindElementDataByPredicate(p) local sb = Box(self) local dp = sb.provider return dp and dp:FindElementDataByPredicate(p, Ex(sb)) end
function ScrollBoxListMixin:FindElementDataIndexByPredicate(p) local sb = Box(self) local dp = sb.provider return dp and dp:FindIndexByPredicate(p, Ex(sb)) end
function ScrollBoxListMixin:FindByPredicate(p) local sb = Box(self) local dp = sb.provider if dp then return dp:FindByPredicate(p, Ex(sb)) end end
function ScrollBoxListMixin:ContainsElementDataByPredicate(p) local sb = Box(self) local dp = sb.provider return dp ~= nil and dp:ContainsByPredicate(p, Ex(sb)) end
function ScrollBoxListMixin:FindFrameElementDataIndex(frame)
  for _, e in ipairs(Box(self).frames) do if e.frame == frame then return e.index end end
end
function ScrollBoxListMixin:GetDataIndexBegin() local f = Box(self).frames[1] return f and f.index or 0 end
function ScrollBoxListMixin:GetDataIndexEnd() local list = Box(self).frames local f = list[#list] return f and f.index or 0 end
function ScrollBoxListMixin:ScrollToElementDataIndex(index)
  local sb, dp = Box(self), Box(self).provider
  if not (dp and sb.view) then return end
  local y = 0
  for i, d in dp:Enumerate(nil, nil, Ex(sb)) do
    if i == index then break end
    y = y + (sb.view._calc and sb.view._calc(i, d) or sb.view._extent or 20)
  end
  self:ScrollToOffset(y)
end
function ScrollBoxListMixin:ScrollToElementData(d) local i = self:FindElementDataIndex(d) if i then self:ScrollToElementDataIndex(i) end end
function ScrollBoxListMixin:ScrollToElementDataByPredicate(p) local i = self:FindElementDataIndexByPredicate(p) if i then self:ScrollToElementDataIndex(i) end end
function ScrollBoxListMixin:ScrollToNearest(index) self:ScrollToElementDataIndex(index) end
function ScrollBoxListMixin:ScrollToFrame(frame) local i = self:FindFrameElementDataIndex(frame) if i then self:ScrollToElementDataIndex(i) end end

-- the game's ScrollUtil, as it calls the box (ScrollUtil.lua: its callbacks; the bar given the box's scroll)
ScrollUtil = rawget(_G, "ScrollUtil") or {}
function ScrollUtil.AddInitializedFrameCallback(scrollBox, callback, owner, iterateExisting)
  if iterateExisting then scrollBox:ForEachFrame(callback) end
  scrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnInitializedFrame, function(o, frame, elementData) callback(o, frame, elementData) end, owner)
end
function ScrollUtil.AddAcquiredFrameCallback(scrollBox, callback, owner, iterateExisting)
  if iterateExisting then scrollBox:ForEachFrame(callback) end
  scrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnAcquiredFrame, function(o, frame, elementData, new) callback(o, frame, elementData, new) end, owner)
end
function ScrollUtil.AddReleasedFrameCallback(scrollBox, callback, owner)
  scrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnReleasedFrame, function(o, frame, elementData) callback(o, frame, elementData) end, owner)
end
function ScrollUtil.RegisterScrollBoxWithScrollBar(scrollBox, scrollBar) rawset(scrollBox, "_bar", scrollBar) end
function ScrollUtil.InitScrollBoxListWithScrollBar(scrollBox, scrollBar, view)
  ScrollUtil.RegisterScrollBoxWithScrollBar(scrollBox, scrollBar)
  scrollBox:Init(view)
end
ScrollUtil.InitScrollBoxWithScrollBar = ScrollUtil.InitScrollBoxListWithScrollBar
function ScrollUtil.InitScrollBar(scrollBox, scrollBar) ScrollUtil.RegisterScrollBoxWithScrollBar(scrollBox, scrollBar) end
-- (the bar shown only while the list scrolls, as the game's behavior does after each layout)
function ScrollUtil.AddManagedScrollBarVisibilityBehavior(scrollBox, scrollBar)
  local behavior = {}
  local function Evaluate() if scrollBar and scrollBar.SetShown then scrollBar:SetShown(scrollBox:HasScrollableExtent()) end end
  scrollBox:RegisterCallback("OnLayout", Evaluate, behavior)
  Evaluate()
  return behavior
end

-- the game's frame pools (Pools.lua): frames of a template made once and handed out again, hidden and unanchored when
-- given back (Pool_HideAndClearAnchors, its default reset)
function Pool_HideAndClearAnchors(pool, region) region:Hide(); region:ClearAllPoints() end
local function NewPool(create, reset)
  local pool = { active = {}, inactive = {}, n = 0 }
  function pool:Acquire()
    local o = table.remove(self.inactive)
    local new = o == nil
    if new then o = create(self) end
    if reset then reset(self, o, new) end
    self.active[o] = true
    self.n = self.n + 1
    return o, new
  end
  function pool:Release(o)
    if not self.active[o] then return false end
    self.active[o] = nil; self.n = self.n - 1
    if reset then reset(self, o, false) end
    table.insert(self.inactive, o)
    return true
  end
  function pool:ReleaseAll() for o in pairs(self.active) do self:Release(o) end end
  function pool:EnumerateActive() return pairs(self.active) end
  function pool:GetNextActive(current) return (next(self.active, current)) end
  function pool:IsActive(o) return self.active[o] == true end
  function pool:GetNumActive() return self.n end
  return pool
end
function CreateObjectPool(createFunc, resetFunc) return NewPool(createFunc, resetFunc) end
function CreateFramePool(frameType, parent, template, resetFunc, forbidden, frameInitializer)
  local kind = frameType or "Frame"
  return NewPool(function()
    local f = CreateFrame(kind, nil, parent, template)
    if frameInitializer then frameInitializer(f) end
    return f
  end, function(pool, f, new) (resetFunc or Pool_HideAndClearAnchors)(pool, f, new) end)
end
function CreateTexturePool(parent, layer, subLayer, template, resetFunc)
  return NewPool(function() return parent:CreateTexture(nil, layer, template, subLayer) end,
    function(pool, t, new) (resetFunc or Pool_HideAndClearAnchors)(pool, t, new) end)
end
function CreateFontStringPool(parent, layer, subLayer, template, resetFunc)
  return NewPool(function() return parent:CreateFontString(nil, layer, template) end,
    function(pool, t, new) (resetFunc or Pool_HideAndClearAnchors)(pool, t, new) end)
end

-- the game's tab system (TabSystemTemplates.lua): TabSystemMixin as it writes it, its buttons (TabSystemButtonMixin)
-- what this mock's need of them; TabSystemOwnerMixin and TabSystemTrackerMixin are the game's own (forever_scroll.lua)
TabSystemMixin = {}
function TabSystemMixin:OnLoad()
  self.tabs = {}
  self.tabPool = CreateFramePool("BUTTON", self, self.tabTemplate)
end
function TabSystemMixin:AddTab(tabText, tabIcon)
  local tabID = #self.tabs + 1
  local newTab = self.tabPool:Acquire()
  table.insert(self.tabs, newTab)
  newTab.layoutIndex = tabID
  if not newTab.Init then Mixin(newTab, TabSystemButtonMixin) end
  newTab:Init(tabID, tabText, tabIcon)
  newTab:Show()
  if self.MarkDirty then self:MarkDirty() end
  return tabID
end
function TabSystemMixin:RemoveAllTabs() wipe(self.tabs); self.tabPool:ReleaseAll() end
function TabSystemMixin:SetTabSelectedCallback(fn) self.tabSelectedCallback = fn end
function TabSystemMixin:SetTab(tabID, isUserAction)
  if not self.tabSelectedCallback(tabID, isUserAction) then self:SetTabVisuallySelected(tabID) end
end
function TabSystemMixin:SetTabVisuallySelected(tabID)
  self.selectedTabID = tabID
  for _, tab in ipairs(self.tabs) do tab:SetTabSelected(tab:GetTabID() == tabID) end
end
function TabSystemMixin:SetTabNotification(tabID, show) self.tabs[tabID]:SetTabNotification(show) end
function TabSystemMixin:SetTabShown(tabID, isShown) self.tabs[tabID]:SetShown(isShown) end
function TabSystemMixin:IsTabShown(tabID) return self.tabs[tabID]:IsShown() end
function TabSystemMixin:SetTabEnabled(tabID, enabled, errorReason) self.tabs[tabID]:SetTabEnabled(enabled, errorReason) end
function TabSystemMixin:IsTabEnabled(tabID) return not self.tabs[tabID]:IsForceDisabled() end
function TabSystemMixin:GetTabWidthConstraints() return self.minTabWidth, self.maxTabWidth end
function TabSystemMixin:GetTabButton(tabID) return self.tabs[tabID] end
function TabSystemMixin:PlayTabSelectSound() if self.tabSelectSound then PlaySound(self.tabSelectSound) end end
TabSystemButtonMixin = {}
function TabSystemButtonMixin:OnClick()
  local tabSystem = self:GetTabSystem()
  tabSystem:SetTab(self:GetTabID(), true)
end
function TabSystemButtonMixin:Init(tabID, tabText, tabIcon)
  self.tabID, self.tabText, self.tabIcon = tabID, tabText, tabIcon
  if not self.Text then self.Text = self:GetFontString() or self:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall") end
  if tabText then self.Text:SetText(tabText) end
  if not self:GetScript("OnClick") then self:SetScript("OnClick", self.OnClick) end
  self:SetTabSelected(false)
end
function TabSystemButtonMixin:SetTabSelected(isSelected) self.isSelected = isSelected end
function TabSystemButtonMixin:IsSelected() return self.isSelected == true end
function TabSystemButtonMixin:GetTabText() return self.tabText end
function TabSystemButtonMixin:SetTooltipText(t) self.tooltipText = t end
function TabSystemButtonMixin:GetTooltipText() return self.tooltipText end
function TabSystemButtonMixin:SetTabEnabled(enabled, errorReason)
  self.forceDisabled = not enabled; self.errorReason = errorReason; self:SetEnabled(enabled)
end
function TabSystemButtonMixin:IsForceDisabled() return self.forceDisabled == true end
function TabSystemButtonMixin:SetTabNotification(show) self.notification = show end
function TabSystemButtonMixin:GetTabID() return self.tabID end
function TabSystemButtonMixin:GetTabSystem() return self:GetParent() end
function TabSystemButtonMixin:UpdateTabWidth() end
