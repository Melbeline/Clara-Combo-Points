-- The game's data providers, as WoW Forever 1.60.1 (build 71346) writes them: Blizzard_SharedXMLBase/TableUtil.lua
-- (its table enumerators), Blizzard_SharedXML/DataProvider.lua, TreeListDataProvider.lua and
-- Shared/TabSystem/TabSystemOwner.lua and ButtonGroup.lua, unchanged. Made from the
-- game's interface code (the Gethe/wow-ui-source "forever" branch); wowmock.lua loads it after its CallbackRegistryMixin.
do
function CreateTableEnumerator(tbl, minIndex, maxIndex)
	minIndex = minIndex and (minIndex - 1) or 0;
	maxIndex = maxIndex or math.huge;

	local function Enumerator(tbl, index)
		index = index + 1;
		if index <= maxIndex then
			local value = tbl[index];
			if value ~= nil then
				return index, value;
			end
		end
	end

	return Enumerator, tbl, minIndex;
end

function CreateTableReverseEnumerator(tbl, minIndex, maxIndex)
	minIndex = minIndex or 1;
	maxIndex = (maxIndex or #tbl) + 1;

	local function Enumerator(tbl, index)
		index = index - 1;
		if index >= minIndex then
			local value = tbl[index];
			if value ~= nil then
				return index, value;
			end
		end
	end

	return Enumerator, tbl, maxIndex;
end
end

do -- DataProvider.lua

DataProviderMixin = CreateFromMixins(CallbackRegistryMixin);

DataProviderMixin:GenerateCallbackEvents(
	{
		"OnSizeChanged",
		"OnInsert",
		"OnRemove",
		"OnSort",
		"OnMove",
	}
);

function DataProviderMixin:Init(tbl)
	CallbackRegistryMixin.OnLoad(self);
	
	self.collection = {};

	if tbl then
		self:InsertTable(tbl);
	end
end

function DataProviderMixin:IsVirtual()
	return false;
end

function DataProviderMixin:Enumerate(indexBegin, indexEnd)
	return CreateTableEnumerator(self.collection, indexBegin, indexEnd);
end

function DataProviderMixin:EnumerateEntireRange()
	local indexBegin, indexEnd = nil, nil;
	return self:Enumerate(indexBegin, indexEnd);
end

function DataProviderMixin:ReverseEnumerate(indexBegin, indexEnd)
	return CreateTableReverseEnumerator(self.collection, indexBegin, indexEnd);
end

function DataProviderMixin:ReverseEnumerateEntireRange()
	local indexBegin, indexEnd = nil, nil;
	return self:ReverseEnumerate(indexBegin, indexEnd);
end

function DataProviderMixin:GetCollection()
	return self.collection;
end

function DataProviderMixin:GetSize()
	return #self.collection;
end

function DataProviderMixin:IsEmpty()
	return self:GetSize() == 0;
end

function DataProviderMixin:InsertInternal(elementData, insertIndex)
	if insertIndex == nil then
		table.insert(self.collection, elementData);
		insertIndex = #self.collection;
	else
		table.insert(self.collection, insertIndex, elementData);
	end

	self:TriggerEvent(DataProviderMixin.Event.OnInsert, insertIndex, elementData, self:HasSortComparator());
end

function DataProviderMixin:InsertAtIndex(elementData, insertIndex)
	self:InsertInternal(elementData, insertIndex);

	self:TriggerEvent(DataProviderMixin.Event.OnSizeChanged, self:HasSortComparator());

	self:Sort();
end

function DataProviderMixin:Insert(...)
	local count = select("#", ...);
	for index = 1, count do
		local value = select(index, ...);
		self:InsertInternal(value);
	end

	if count > 0 then
		self:TriggerEvent(DataProviderMixin.Event.OnSizeChanged, self:HasSortComparator());
	end

	self:Sort();
end

function DataProviderMixin:InsertTable(tbl)
	self:InsertTableRange(tbl, 1, #tbl);
end

function DataProviderMixin:InsertTableRange(tbl, indexBegin, indexEnd)
	if indexEnd - indexBegin < 0 then
		return;
	end

	for index = indexBegin, indexEnd do
		self:InsertInternal(tbl[index]);
	end

	self:TriggerEvent(DataProviderMixin.Event.OnSizeChanged, self:HasSortComparator());

	self:Sort();
end

function DataProviderMixin:MoveElementDataToIndex(elementData, newIndex)
	local currentIndex = self:FindIndex(elementData);
	if not currentIndex then
		error("MoveElementDataToIndex requires elementData to exist.");
	end

	if currentIndex == newIndex then
		return;
	end

	self:RemoveIndex(currentIndex);
	self:InsertAtIndex(elementData, newIndex);

	self:TriggerEvent(DataProviderMixin.Event.OnMove, elementData, currentIndex, newIndex);
end

function DataProviderMixin:Remove(...)
	local removedIndex = nil;
	local originalSize = self:GetSize();
	local count = select("#", ...);
	while count >= 1 do
		local elementData = select(count, ...);
		local index = tIndexOf(self.collection, elementData);
		if index then
			table.remove(self.collection, index);
			self:TriggerEvent(DataProviderMixin.Event.OnRemove, elementData, index);
			removedIndex = index;
		end
		count = count - 1;
	end

	if self:GetSize() ~= originalSize then
		local sorting = false;
		self:TriggerEvent(DataProviderMixin.Event.OnSizeChanged, sorting);
	end

	return removedIndex;
end

function DataProviderMixin:RemoveAllByPredicate(predicate)
	local index = self:GetSize();
	while index >= 1 do
		local elementData = self:Find(index);
		if predicate(elementData) then
			self:RemoveIndex(index);
		end
		index = index - 1;
	end
end

function DataProviderMixin:RemoveByPredicate(predicate)
	local index, elementData = self:FindByPredicate(predicate);
	if elementData then
		self:Remove(elementData);
	end
end

function DataProviderMixin:RemoveIndex(index)
	self:RemoveIndexRange(index, index);
end

function DataProviderMixin:RemoveIndexRange(indexBegin, indexEnd)
	local originalSize = self:GetSize();

	indexBegin = math.max(1, indexBegin);
	indexEnd = math.min(self:GetSize(), indexEnd);
	while indexEnd >= indexBegin do
		local elementData = self.collection[indexEnd];
		table.remove(self.collection, indexEnd);
		self:TriggerEvent(DataProviderMixin.Event.OnRemove, elementData, indexEnd);
		indexEnd = indexEnd - 1;
	end

	if self:GetSize() ~= originalSize then
		local sorting = false;
		self:TriggerEvent(DataProviderMixin.Event.OnSizeChanged, sorting);
	end
end

function DataProviderMixin:ReplaceAtIndex(index, newElementData)
	self:RemoveIndex(index);
	self:InsertAtIndex(newElementData, index);
end

function DataProviderMixin:SetSortComparator(sortComparator, skipSort)
	self.sortComparator = sortComparator;
	if not skipSort then
		self:Sort();
	end
end

function DataProviderMixin:ClearSortComparator()
	self.sortComparator = nil;
end

function DataProviderMixin:HasSortComparator()
	return self.sortComparator ~= nil;
end

function DataProviderMixin:Sort(sortComparator)
	local comparator = self.sortComparator or sortComparator;
	if comparator then
		table.sort(self.collection, comparator);
		self:TriggerEvent(DataProviderMixin.Event.OnSort);
	end
end

function DataProviderMixin:Find(index)
	return self.collection[index];
end

function DataProviderMixin:FindLast()
	return self.collection[self:GetSize()];
end

function DataProviderMixin:FindIndex(elementData)
	for index, elementDataIter in self:Enumerate() do
		if elementDataIter == elementData then
			return index, elementDataIter;
		end
	end
end

function DataProviderMixin:FindByPredicate(predicate)
	for index, elementData in self:Enumerate() do
		if predicate(elementData) then
			return index, elementData;
		end
	end
end

function DataProviderMixin:FindElementDataByPredicate(predicate)
	local index, elementData = self:FindByPredicate(predicate);
	return elementData;
end

function DataProviderMixin:FindIndexByPredicate(predicate)
	local index, elementData = self:FindByPredicate(predicate);
	return index;
end

function DataProviderMixin:ContainsByPredicate(predicate)
	local index, elementData = self:FindByPredicate(predicate);
	return index ~= nil;
end

function DataProviderMixin:ForEach(func)
	for index, elementData in self:Enumerate() do
		func(elementData);
	end
end

function DataProviderMixin:ReverseForEach(func)
	for index, elementData in self:ReverseEnumerate() do
		func(elementData);
	end
end

function DataProviderMixin:Flush()
	local oldCollection = self.collection;
	self.collection = {};
	for index, elementData in ipairs(oldCollection) do
		self:TriggerEvent(DataProviderMixin.Event.OnRemove, elementData, index);
	end
	local sorting = false;
	self:TriggerEvent(DataProviderMixin.Event.OnSizeChanged, sorting);
end

function CreateDataProvider(tbl)
	local dataProvider = CreateFromMixins(DataProviderMixin);
	dataProvider:Init(tbl);
	return dataProvider;
end

local function CreateDefaultIndicesTable(indexCount)
	local tbl = {};
	for index = 1, indexCount do
		table.insert(tbl, {index = index});
	end
	return tbl;
end

function CreateDataProviderByIndexCount(indexCount)
	return CreateDataProvider(CreateDefaultIndicesTable(indexCount));
end

function CreateDataProviderWithAssignedKey(tbl, key)
	local dataProvider = CreateDataProvider();
	for index, value in ipairs(tbl) do
		dataProvider:Insert({[key]=value});
	end
	return dataProvider;
end

end

do -- TreeListDataProvider.lua

local explicitParameterMsg = "Parameter 'excludeCollapsed' is required.";

TreeDataProviderConstants =
{
	Collapsed = true,
	Uncollapsed = false,
	SetChildCollapse = true,
	RetainChildCollapse = false,
	SkipInvalidation = true,
	DoInvalidation = false,
	ExcludeCollapsed = true,
	IncludeCollapsed = false,
};

local TreeNodeMixin = {};

local function CreateTreeNode(dataProvider, parent, data)
	local node = CreateFromMixins(TreeNodeMixin);
	node:Init(dataProvider, parent, data);
	return node;
end


function TreeNodeMixin:Init(dataProvider, parent, data)
	self.nodes = {};
	self.dataProvider = dataProvider;
	self.parent = parent;
	self.data = data;
end

function TreeNodeMixin:GetNodes()
	return self.nodes;
end

function TreeNodeMixin:GetDepth()
	return self.parent and self.parent:GetDepth() + 1 or 0;
end

function TreeNodeMixin:GetData()
	return self.data;
end

function TreeNodeMixin:GetSize()
	return #self.nodes;
end

function TreeNodeMixin:GetFirstNode()
	return self.nodes[1];
end

function TreeNodeMixin:MoveNode(node)
	local skipInvalidation = true;
	self.dataProvider:Remove(node, skipInvalidation);
	local previousParent = node.parent;
	node.parent = self;
	
	self:InsertNode(node);

	self.dataProvider:TriggerEvent(TreeDataProviderMixin.Event.OnMove, node, previousParent, self);	

	return node;
end

function TreeNodeMixin:MoveNodeRelativeTo(node, referenceNode, offset)
	if not tContains(self.nodes, referenceNode) then
		error("MoveNodeRelativeToNode requires reference node to exist.");
	end

	if self:HasSortComparator() then
		error("MoveNodeRelativeToNode cannot move a node into a sorted node.");
	end

	local skipInvalidation = true;
	self.dataProvider:Remove(node, skipInvalidation);
	local previousParent = node.parent;
	node.parent = self;
	
	local referenceNodeIndex = tIndexOf(self.nodes, referenceNode);
	local newNodeIndex = referenceNodeIndex + offset;
	table.insert(self.nodes, newNodeIndex, node);
	
	self:Invalidate();

	self.dataProvider:TriggerEvent(TreeDataProviderMixin.Event.OnMove, node, previousParent, self);	

	return node;
end

function TreeNodeMixin:GetParent()
	return self.parent;
end

function TreeNodeMixin:Flush()
	self.nodes = {};
	self:Invalidate();
end

function TreeNodeMixin:Insert(data)
	local node = CreateTreeNode(self.dataProvider, self, data);
	return self:InsertNode(node);
end

function TreeNodeMixin:InsertNodeAtIndex(data, insertIndex)
	local node = CreateTreeNode(self.dataProvider, self, data);
	return self:InsertNode(node, insertIndex);
end

function TreeNodeMixin:InsertNode(node, insertIndex)
	if insertIndex then
		table.insert(self.nodes, insertIndex, node);
	else
		table.insert(self.nodes, node);
	end

	self:Invalidate();

	self:Sort();

	return node;
end

function TreeNodeMixin:Remove(node, skipInvalidation)
	for index, node2 in ipairs(self.nodes) do
		if node2 == node then
			local removed = table.remove(self.nodes, index);
			if not skipInvalidation then
				self:Invalidate();
			end
			return removed;
		end
	end
end

function TreeNodeMixin:SetSortComparator(sortComparator, affectChildren, skipSort)
	self.sortComparator = sortComparator;
	
	if affectChildren then
		for index, child in ipairs(self.nodes) do
			child:SetSortComparator(sortComparator, affectChildren, skipSort);
		end
	end

	if not skipSort then
		self:Sort();
	end
end

function TreeNodeMixin:HasSortComparator()
	return self.sortComparator ~= nil;
end

function TreeNodeMixin:Sort()
	if self.sortComparator then
		table.sort(self.nodes, self.sortComparator);
		self.dataProvider:TriggerEvent(TreeDataProviderMixin.Event.OnSort);
	end
end

function TreeNodeMixin:Invalidate()
	self.dataProvider:Invalidate();
end

function TreeNodeMixin:SetChildrenCollapsed(collapsed, affectChildren, skipInvalidate)
	for index, child in ipairs(self.nodes) do
		child:SetCollapsed(collapsed, affectChildren, skipInvalidate);
	end
end

function TreeNodeMixin:SetParentsCollapsed(collapsed, skipInvalidate)
	local node = self;
	while node do
		node:SetCollapsed(collapsed, false, skipInvalidate);
		node = node:GetParent();
	end
end

function TreeNodeMixin:SetBranchCollapsed(collapsed, affectChildren, skipInvalidate)
	self:SetCollapsed(collapsed, affectChildren, skipInvalidate);
	self:SetParentsCollapsed(collapsed, skipInvalidate);
end

function TreeNodeMixin:SetCollapsed(collapsed, affectChildren, skipInvalidate)
	self.collapsed = collapsed;
	if affectChildren then
		self:SetChildrenCollapsed(collapsed, TreeDataProviderConstants.SetChildCollapse, TreeDataProviderConstants.SkipInvalidation);
	end
	if not skipInvalidate then
		self:Invalidate();
	end
end

function TreeNodeMixin:ToggleCollapsed(affectChildren, skipInvalidate)
	local newCollapsed = not self:IsCollapsed();
	self:SetCollapsed(newCollapsed, affectChildren, skipInvalidate);
	return newCollapsed;
end

function TreeNodeMixin:IsCollapsed()
	return self.collapsed;
end

local function EnumerateTreeListNode(root, excludeCollapsed)
	local stack = {};
	for _, node in ipairs_reverse(root.nodes) do
		table.insert(stack, node);
	end

	local index = 0;
	local function Enumerator()
		index = index + 1;
		local top = table.remove(stack);
		if top then
			if not excludeCollapsed or not top.collapsed then
				for _, node in ipairs_reverse(top.nodes) do
					table.insert(stack, node);
				end
			end

			return index, top;
		end
	end
	
	return Enumerator;
end

TreeDataProviderMixin = CreateFromMixins(CallbackRegistryMixin);

TreeDataProviderMixin:GenerateCallbackEvents(
	{
		"OnSizeChanged",
		"OnRemove",
		"OnSort",
		"OnMove",
	}
);

function TreeDataProviderMixin:Init()
	CallbackRegistryMixin.OnLoad(self);
	
	self.node = CreateTreeNode(self);
end

function TreeDataProviderMixin:IsVirtual()
	return false;
end

function TreeDataProviderMixin:GetChildrenNodes()
	return self.node:GetNodes();
end

function TreeDataProviderMixin:GetFirstChildNode()
	return self:GetChildrenNodes()[1];
end

function TreeDataProviderMixin:GetRootNode()
	return self.node;
end

function TreeDataProviderMixin:Invalidate()
	local sortPending = false;
	self:TriggerEvent(DataProviderMixin.Event.OnSizeChanged, sortPending);
end

function TreeDataProviderMixin:IsEmpty()
	return self:GetSize(TreeDataProviderConstants.IncludeCollapsed) == 0;
end

function TreeDataProviderMixin:Insert(data)
	return self.node:Insert(data);
end

function TreeDataProviderMixin:InsertAtIndex(data, index)
	return self.node:InsertNodeAtIndex(data, index);
end

function TreeDataProviderMixin:Remove(node)
	if node then
		node.parent:Remove(node);
	end
end

function TreeDataProviderMixin:SetSortComparator(sortComparator, affectChildren, skipSort)
	self.node:SetSortComparator(sortComparator, affectChildren, skipSort);
end

function TreeDataProviderMixin:HasSortComparator()
	return self.node:HasSortComparator();
end

function TreeDataProviderMixin:Sort()
	self.node:Sort();
end

function TreeDataProviderMixin:GetSize(excludeCollapsed)
	assert(excludeCollapsed ~= nil, explicitParameterMsg);
	local count = 0;
	local indexBegin, indexEnd = nil, nil;
	local enumerator = self:Enumerate(indexBegin, indexEnd, excludeCollapsed);
	while enumerator() do
		count = count + 1;
	end
	return count;
end

function TreeDataProviderMixin:SetCollapsedByPredicate(collapsed, predicate)
	local foundNode = self:FindElementDataByPredicate(predicate, TreeDataProviderConstants.IncludeCollapsed);	
	if foundNode then 
		foundNode:SetCollapsed(collapsed);
	end
end

function TreeDataProviderMixin:InsertInParentByPredicate(node, predicate)
	local foundNode = self:FindElementDataByPredicate(predicate, TreeDataProviderConstants.IncludeCollapsed);	
	if foundNode then 
		foundNode:Insert(node);
	end
end

function TreeDataProviderMixin:EnumerateEntireRange()
	local indexBegin, indexEnd = nil, nil;
	return self:Enumerate(indexBegin, indexEnd, TreeDataProviderConstants.IncludeCollapsed);
end

function TreeDataProviderMixin:Enumerate(indexBegin, indexEnd, excludeCollapsed)
	assert(excludeCollapsed ~= nil, explicitParameterMsg);

	indexBegin = indexBegin and (indexBegin - 1) or 0;
	indexEnd = indexEnd or math.huge;

	local enumerator = EnumerateTreeListNode(self.node, excludeCollapsed);
	local index = indexBegin;
	while index > 0 do
		index = index - 1;
		enumerator();
	end

	local function Enumerator()
		if indexBegin <= indexEnd then
			indexBegin = indexBegin + 1;
			return enumerator();
		end
	end
	
	return Enumerator;
end

function TreeDataProviderMixin:ForEach(func, excludeCollapsed)
	assert(excludeCollapsed ~= nil, explicitParameterMsg);
	local indexBegin, indexEnd = nil, nil;
	for index, node in self:Enumerate(indexBegin, indexEnd, excludeCollapsed) do
		func(node);
	end
end

function TreeDataProviderMixin:Find(index, excludeCollapsed)
	assert(excludeCollapsed ~= nil, explicitParameterMsg);
	local indexBegin, indexEnd = nil, nil;
	for nodeIndex, node in self:Enumerate(indexBegin, indexEnd, excludeCollapsed) do
		if nodeIndex == index then
			return node;
		end
	end
end

function TreeDataProviderMixin:FindIndex(node, excludeCollapsed)
	assert(excludeCollapsed ~= nil, explicitParameterMsg);
	local indexBegin, indexEnd = nil, nil;
	for index, node2 in self:Enumerate(indexBegin, indexEnd, excludeCollapsed) do
		if node2 == node then
			return index, node;
		end
	end
end

function TreeDataProviderMixin:FindElementDataByPredicate(predicate, excludeCollapsed)
	assert(excludeCollapsed ~= nil, explicitParameterMsg);
	local index, node = self:FindByPredicate(predicate, excludeCollapsed);
	return node;
end

function TreeDataProviderMixin:FindByPredicate(predicate, excludeCollapsed)
	assert(excludeCollapsed ~= nil, explicitParameterMsg);
	local indexBegin, indexEnd = nil, nil;
	for index, node in self:Enumerate(indexBegin, indexEnd, excludeCollapsed) do
		if predicate(node) then
			return index, node;
		end
	end
end

function TreeDataProviderMixin:FindIndexByPredicate(predicate, excludeCollapsed)
	assert(excludeCollapsed ~= nil, explicitParameterMsg);
	local index, node = self:FindByPredicate(predicate, excludeCollapsed);
	return index;
end

function TreeDataProviderMixin:ContainsByPredicate(predicate, excludeCollapsed)
	assert(excludeCollapsed ~= nil, explicitParameterMsg);
	local index, node = self:FindByPredicate(predicate, excludeCollapsed);
	return index ~= nil;
end

function TreeDataProviderMixin:Flush()
	local oldNode = self.node;
	self.node = CreateTreeNode(self);

	for index, node in EnumerateTreeListNode(oldNode) do
		self:TriggerEvent(TreeDataProviderMixin.Event.OnRemove, node, index);
	end

	local sortPending = false;
	self:TriggerEvent(TreeDataProviderMixin.Event.OnSizeChanged, sortPending);
end

function TreeDataProviderMixin:SetAllCollapsed(collapsed)
	self.node:SetChildrenCollapsed(collapsed, TreeDataProviderConstants.SetChildCollapse, TreeDataProviderConstants.SkipInvalidation);
	self:Invalidate();
end

function TreeDataProviderMixin:CollapseAll()
	self:SetAllCollapsed(TreeDataProviderConstants.Collapsed);
end

function TreeDataProviderMixin:UncollapseAll()
	self:SetAllCollapsed(TreeDataProviderConstants.Uncollapsed);
end

--[[
Linearizes the uncollapsed elements of the tree so that lookups when ignoring the collapsed
sections of the list are performant in scroll box. Consistent with TreeDataProviderMixin,
query and enumeration APIs' default behavior is to include collapsed nodes in any query or 
enumeration API. To assert understanding what this returns, the 'excludeCollapsed' argument
must be provided.

This was originally written as an optimization for larger tree data providers, but since the
performance cost of linearizing the uncollapsed elements of small trees is neglibile by comparison,
this has become the only variant expected to be used.
--]]
LinearizedTreeDataProviderMixin = CreateFromMixins(TreeDataProviderMixin);

function LinearizedTreeDataProviderMixin:GetSize(excludeCollapsed)
	assert(excludeCollapsed ~= nil, explicitParameterMsg);
	if excludeCollapsed then
		return #self:GetLinearized();
	end
	return TreeDataProviderMixin.GetSize(self, excludeCollapsed);
end

function LinearizedTreeDataProviderMixin:Enumerate(indexBegin, indexEnd, excludeCollapsed)
	assert(excludeCollapsed ~= nil, explicitParameterMsg);
	if excludeCollapsed then
		return CreateTableEnumerator(self:GetLinearized(), indexBegin, indexEnd);
	end
	return TreeDataProviderMixin.Enumerate(self, indexBegin, indexEnd, excludeCollapsed);
end

function LinearizedTreeDataProviderMixin:Flush()
	self.linearized = nil;
	TreeDataProviderMixin.Flush(self);
end

function LinearizedTreeDataProviderMixin:Invalidate()
	self.linearized = nil;
	TreeDataProviderMixin.Invalidate(self);
end

function LinearizedTreeDataProviderMixin:GetLinearized()
	if not self.linearized then
		local linearized = {};
		for index, node in EnumerateTreeListNode(self.node, TreeDataProviderConstants.ExcludeCollapsed) do
			table.insert(linearized, node);
		end
		self.linearized = linearized;
	end
	return self.linearized;
end

function CreateTreeDataProvider()
	local dataProvider = CreateFromMixins(LinearizedTreeDataProviderMixin);
	dataProvider:Init();
	return dataProvider;
end

end

do -- TabSystemOwner.lua

TabSystemTrackerMixin = {};

function TabSystemTrackerMixin:OnLoad()
	self:Init();
end

function TabSystemTrackerMixin:Init()
	self.tabbedElements = {};
	self.tabIDToElementSet = {};
	self.tabIDToTabCallback = {};
	self.tabIDToTabDeselectCallback = {};
end

function TabSystemTrackerMixin:AddTab(tabID, ...)
	self.tabIDToElementSet[tabID] = {};

	for i = 1, select("#", ...) do
		self:AddElementToTab(tabID, select(i, ...));
	end
end

function TabSystemTrackerMixin:AddElementToTab(tabID, element)
	table.insert(self.tabbedElements, element);

	local elementSet = GetOrCreateTableEntry(self.tabIDToElementSet, tabID);
	elementSet[element] = true;
end

function TabSystemTrackerMixin:SetTabCallback(tabID, callback)
	self.tabIDToTabCallback[tabID] = callback;
end

function TabSystemTrackerMixin:SetTabDeselectCallback(tabID, callback)
	self.tabIDToTabDeselectCallback[tabID] = callback;
end

function TabSystemTrackerMixin:SetTab(tabID, isUserAction)
	if self.tabID and tabID ~= self.tabID then
		local deselectCallback = self.tabIDToTabDeselectCallback[self.tabID];
		if deselectCallback then
			deselectCallback(isUserAction);
		end
	end

	self.tabID = tabID;

	local elementSet = self.tabIDToElementSet[tabID];
	for i, tabbedElement in ipairs(self.tabbedElements) do
		tabbedElement:SetShown(elementSet and elementSet[tabbedElement]);
	end

	local tabCallback = self.tabIDToTabCallback[tabID];
	if tabCallback then
		tabCallback(isUserAction);
	end
end

function TabSystemTrackerMixin:GetTab()
	return self.tabID;
end

function TabSystemTrackerMixin:GetTabSet()
	return GetKeysArray(self.tabIDToElementSet);
end

function TabSystemTrackerMixin:GetElementsForTab(tabID)
	return GetKeysArray(self.tabIDToElementSet[tabID]);
end


TabSystemOwnerMixin = {};

function TabSystemOwnerMixin:OnLoad()
	self.internalTabTracker = CreateAndInitFromMixin(TabSystemTrackerMixin);
end

function TabSystemOwnerMixin:SetTabSystem(tabSystem)
	self.tabSystem = tabSystem;
	tabSystem:SetTabSelectedCallback(GenerateClosure(self.SetTab, self));
end

function TabSystemOwnerMixin:AddNamedTab(tabName, ...)
	local tabID = self.tabSystem:AddTab(tabName);
	self.internalTabTracker:AddTab(tabID, ...);

	return tabID;
end

function TabSystemOwnerMixin:AddIconTab(tabIcon, ...)
	local tabID = self.tabSystem:AddTab(nil, tabIcon);
	self.internalTabTracker:AddTab(tabID, ...);

	return tabID;
end

function TabSystemOwnerMixin:SetTabCallback(tabID, callback)
	self.internalTabTracker:SetTabCallback(tabID, callback);
end

function TabSystemOwnerMixin:SetTabDeselectCallback(tabID, callback)
	self.internalTabTracker:SetTabDeselectCallback(tabID, callback);
end

function TabSystemOwnerMixin:SetTab(tabID, isUserAction)
	self.internalTabTracker:SetTab(tabID, isUserAction);
	self.tabSystem:SetTabVisuallySelected(tabID);
end

function TabSystemOwnerMixin:RemoveAllTabs()
	self.tabSystem:RemoveAllTabs();
end

function TabSystemOwnerMixin:GetTab()
	return self.internalTabTracker:GetTab();
end

function TabSystemOwnerMixin:GetTabSet()
	return self.internalTabTracker:GetTabSet();
end

function TabSystemOwnerMixin:GetElementsForTab(tabID)
	return self.internalTabTracker:GetElementsForTab(tabID);
end

function TabSystemOwnerMixin:GetTabButton(tabID)
	return self.tabSystem:GetTabButton(tabID);
end

end

do -- ButtonGroup.lua
--[[
	Required Elements - all buttons in the group need to inherit from SelectableButtonMixin
	and have the OnClick handler defined in XML
]]

ButtonGroupBaseMixin = CreateFromMixins(CallbackRegistryMixin);

ButtonGroupBaseMixin:GenerateCallbackEvents(
	{
		"Selected",
		"Unselected",
	}
);

function ButtonGroupBaseMixin:Init()
	CallbackRegistryMixin.OnLoad(self);
	self.buttons = {};
end

function ButtonGroupBaseMixin:SetShown(shown)
	for index, button in ipairs(self.buttons) do
		button:SetShown(shown);
	end
end

function ButtonGroupBaseMixin:AddButton(button)
	self:AddInternal(button);
end

function ButtonGroupBaseMixin:AddButtons(buttons)
	for buttonIndex, button in ipairs(buttons) do
		self:AddInternal(button);
	end
end

function ButtonGroupBaseMixin:AddInternal(button, func, group)
	table.insert(self.buttons, button);

	-- NOTE: The SelectableButton that this is intended to be used with doesn't actually care about the mouseButton argument.
	local previousOnClickScript = button:GetScript("OnClick");
	assert(not button.previousOnClickScript);
	button.previousOnClickScript = previousOnClickScript;

	button:SetScript("OnClick", function(o, mouseButton)
		-- Only run our group's selection changed callback if the button object didn't have a mixin-OnClick method,
		-- or if the OnClick method indicated that selection state actually changed.
		local wasSelected = button:IsSelected();

		if previousOnClickScript then
			previousOnClickScript(button, mouseButton);
		end

		local isSelected = button:IsSelected();
		local selectionChanged = wasSelected ~= isSelected;

		if not previousOnClickScript or selectionChanged then
			func(group, button, button:IsSelected());
		end
	end);
end

function ButtonGroupBaseMixin:RemoveButton(button)
	self:RemoveInternal(button);
end

function ButtonGroupBaseMixin:RemoveButtons(buttons)
	if buttons == self.buttons then
		self:RemoveAllButtons();
	else
		for buttonIndex, button in ipairs(buttons) do
			self:RemoveInternal(button);
		end
	end
end

function ButtonGroupBaseMixin:RemoveInternal(button)
	tDeleteItem(self.buttons, button);

	-- Restore the button's OnClick to whatever it used to be.
	button:SetScript("OnClick", button.previousOnClickScript);
	button.previousOnClickScript = nil;
end

function ButtonGroupBaseMixin:SetButtons(buttons)
	self:RemoveAllButtons();
	self:AddButtons(buttons);
end

function ButtonGroupBaseMixin:RemoveAllButtons()
	for index, button in ipairs_reverse(self.buttons) do
		self:RemoveInternal(button);
	end
end

function ButtonGroupBaseMixin:GetButtons()
	return self.buttons;
end

function ButtonGroupBaseMixin:Reset()
	self:RemoveAllButtons();
	self:UnregisterEvents();
	self.callbacks = {};
end

function ButtonGroupBaseMixin:FindButtonByPredicate(pred)
	for buttonIndex, button in ipairs(self.buttons) do
		if pred(button) then
			return button;
		end
	end
	return nil;
end

function ButtonGroupBaseMixin:GetButtonsByPredicate(pred)
	local buttons = {};
	for buttonIndex, button in ipairs(self.buttons) do
		if pred(button) then
			table.insert(buttons, button);
		end
	end
	return buttons;
end

function ButtonGroupBaseMixin:Unselect(button)
	self:UnselectAtIndex(self:GetButtonIndex(button));
end

function ButtonGroupBaseMixin:Select(button)
	self:SelectAtIndex(self:GetButtonIndex(button));
end

function ButtonGroupBaseMixin:SelectAtIndex(index)
	self:SetSelectedAtIndex(index, true);
end

function ButtonGroupBaseMixin:UnselectAtIndex(index)
	self:SetSelectedAtIndex(index, false);
end

local function SetButtonSelectedAndGetWasChanged(button, selected)
	local wasSelected = button:IsSelected();
	button:SetSelected(selected);
	return wasSelected ~= button:IsSelected();
end

function ButtonGroupBaseMixin:SetSelectedAtIndex(index, selected)
	local button = self:GetAtIndex(index);
	if button then

		if SetButtonSelectedAndGetWasChanged(button, selected) then
			self:OnSelectionChange(button, selected);
		end
	end
end

function ButtonGroupBaseMixin:GetSelectedButtons()
	return self:GetButtonsByPredicate(
		function(button)
			return button:IsSelected();
		end
	);
end

function ButtonGroupBaseMixin:GetButtonIndex(button)
	return tIndexOf(self.buttons, button);
end

function ButtonGroupBaseMixin:GetAtIndex(index)
	return self.buttons[index];
end

ButtonGroupMixin = CreateFromMixins(ButtonGroupBaseMixin);

function ButtonGroupMixin:OnSelectionChange(button, newSelected)
	local event = newSelected and ButtonGroupBaseMixin.Event.Selected or ButtonGroupBaseMixin.Event.Unselected;
	self:TriggerEvent(event, button, self:GetButtonIndex(button));
end

function ButtonGroupMixin:AddInternal(button)
	ButtonGroupBaseMixin.AddInternal(self, button, self.OnSelectionChange, self);
end

function CreateButtonGroup()
	return CreateAndInitFromMixin(ButtonGroupMixin);
end

RadioButtonGroupMixin = CreateFromMixins(ButtonGroupBaseMixin);

function RadioButtonGroupMixin:CanChangeSelection(button, newSelected)
	return not (not newSelected and #self:GetSelectedButtons() == 1);
end

function RadioButtonGroupMixin:OnSelectionChange(button, newSelected)
	-- Deselect everything that was selected
	for selectedButtonIndex, selectedButton in ipairs(self:GetSelectedButtons()) do
		if selectedButton ~= button then
			selectedButton:SetSelected(false);
			self:TriggerEvent(ButtonGroupBaseMixin.Event.Unselected, selectedButton, self:GetButtonIndex(selectedButton));
		end
	end

	-- Select the new thing if appropriate
	if newSelected then
		self:TriggerEvent(ButtonGroupBaseMixin.Event.Selected, button, self:GetButtonIndex(button));
	else
		self:TriggerEvent(ButtonGroupBaseMixin.Event.Unselected, button, self:GetButtonIndex(button));
	end
end

function RadioButtonGroupMixin:AddInternal(button)
	button:SetSelectionChangeInterrupt(GenerateClosure(self.CanChangeSelection, self));
	ButtonGroupBaseMixin.AddInternal(self, button, self.OnSelectionChange, self);
end

function RadioButtonGroupMixin:RemoveInternal(button)
	button:SetSelectionChangeInterrupt(nil);
	ButtonGroupBaseMixin.RemoveInternal(self, button);
end

DeselectableRadioButtonGroupMixin = CreateFromMixins(RadioButtonGroupMixin);

function DeselectableRadioButtonGroupMixin:CanChangeSelection(button, newSelected)
	return true;
end

--[[
	Required Elements - all buttons in the group need to inherit from SelectableButtonTemplate
	and you CAN override the OnLoad, and OnClick handler if needed
]]--
function CreateRadioButtonGroup()
	return CreateAndInitFromMixin(RadioButtonGroupMixin);
end

function CreateDeselectableRadioButtonGroup()
	return CreateAndInitFromMixin(DeselectableRadioButtonGroupMixin);
end


end
