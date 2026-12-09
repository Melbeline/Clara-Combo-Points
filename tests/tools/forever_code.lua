-- The Lua files of the WoW Forever client's own addons that the mock runs as they are, in the order the client
-- loads them: { its path, its code, "run" or "fill" }. Made by make_forever_code.py (forever_tree/Interface/AddOns).
return {
{ "Interface/AddOns/Blizzard_SharedXMLBase/Mixin.lua", [==[
local select = select;
local pairs = pairs;

local PrivateMixin = Mixin;
local PrivateCreateFromMixins = CreateFromMixins;

function CreateAndInitFromMixin(mixin, ...)
	local object = PrivateCreateFromMixins(mixin);
	object:Init(...);
	return object;
end

-- Note: This should only be used for security purposes during the initial load process in-game.
function CreateSecureMixinCopy(mixin)
	local mixinCopy = PrivateMixin({}, mixin);
	setmetatable(mixinCopy, { __metatable = false, });
	return mixinCopy;
end

-- Secure Mixins
-- where ... are the mixins to mixin
function SecureMixin(object, ...)
	if ( not issecure() ) then
		return;
	end

	for i = 1, select("#", ...) do
		local mixin = select(i, ...);
		for k, v in pairs(mixin) do
			object[k] = v;
		end
	end

	return object;
end

-- This is Private because we need a pristine copy to reference in CreateFromSecureMixins.
local SecureMixinPrivate = SecureMixin;

-- where ... are the mixins to mixin
function CreateFromSecureMixins(...)
	if ( not issecure() ) then
		return;
	end

	return SecureMixinPrivate({}, ...)
end

function ApplySecureDelegatesToTable(tbl)
	for key, value in pairs(tbl) do
		if type(value) == "function" then
			local originalFunction = value;
			tbl[key] = CreateSecureDelegate(originalFunction);
		end
	end
end
]==], "fill" },
{ "Interface/AddOns/Blizzard_SharedXMLBase/TableUtil.lua", [==[
local tRemove = table.remove;
local tInsert = table.insert;
local tWipe = table.wipe;

TableUtil = {};

TableUtil.Constants =
{
	AssociativePriorityTable = true,
	ArraylikePriorityTable = false,
	IsIndexTable = true,
};

-- Global aliases for backwards compatibility.
tIndexOf = table.indexof;
tContains = table.contains;
CountTable = table.count;
TableIsEmpty = table.isempty;
tUnorderedRemove = table.removeunordered;
tDeleteItem = table.removevalue;
GetKeysArray = table.keys;
GetValuesArray = table.values;

function ipairs_reverse(table)
	local function Enumerator(table, index)
		index = index - 1;
		local value = table[index];
		if value ~= nil then
			return index, value;
		end
	end
	return Enumerator, table, #table + 1;
end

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

function TableUtil.SafeCountTable(tbl, isIndexTable)
	if tbl == nil then
		return 0;
	end

	if isIndexTable then
		return #tbl;
	end

	return table.count(tbl);
end

function TableUtil.SafeCountIndexTable(tbl)
	local isIndexTable = true;
	return TableUtil.SafeCountTable(tbl, isIndexTable);
end

function TableUtil.ContainsAllKeys(lhsTable, rhsTable)
	for key, _ in pairs(lhsTable) do
		if rhsTable[key] == nil then
			return false;
		end
	end
	-- Check for any keys that are in rhsTable and not lhsTable.
	for key, _ in pairs(rhsTable) do
		if lhsTable[key] == nil then
			return false;
		end
	end
	return true;
end

function TableUtil.CompareValuesAsKeys(lhsTable, rhsTable, valueToKeyOp)
	local lhsKeys = CopyTransformedValuesAsKeys(lhsTable, valueToKeyOp);
	local rhsKeys = CopyTransformedValuesAsKeys(rhsTable, valueToKeyOp);
	return TableUtil.ContainsAllKeys(lhsKeys, rhsKeys)
end

-- This is a deep compare on the values of the table (based on depth) but not a deep comparison
-- of the keys, as this would be an expensive check and won't be necessary in most cases.
function tCompare(lhsTable, rhsTable, depth)
	depth = depth or 1;
	for key, value in pairs(lhsTable) do
		if type(value) == "table" then
			local rhsValue = rhsTable[key];
			if type(rhsValue) ~= "table" then
				return false;
			end
			if depth > 1 then
				if not tCompare(value, rhsValue, depth - 1) then
					return false;
				end
			end
		elseif value ~= rhsTable[key] then
			return false;
		end
	end

	-- Check for any keys that are in rhsTable and not lhsTable.
	for key, value in pairs(rhsTable) do
		if lhsTable[key] == nil then
			return false;
		end
	end

	return true;
end

function tInvert(tbl)
	local inverted = {};
	for k, v in pairs(tbl) do
		inverted[v] = k;
	end
	return inverted;
end

function tInvertToArray(tbl)
	local index = 1;
	local copy = {};
	for k in pairs(tbl) do
		copy[k] = index;
		index = index + 1;
	end
	return tInvert(copy);
end

function TableUtil.TrySet(tbl, key)
	if not tbl[key] then
		tbl[key] = true;
		return true;
	end
	return false;
end

function TableUtil.CopyUnique(tbl, isIndexTable)
	local found = {};
	local function FilterPredicate(value)
		return TableUtil.TrySet(found, value);
	end

	return tFilter(tbl, FilterPredicate, isIndexTable);
end

function TableUtil.CopyUniqueByPredicate(tbl, isIndexTable, unaryPredicate)
	local found = {};
	local function FilterPredicate(value)
		return TableUtil.TrySet(found, unaryPredicate(value));
	end

	return tFilter(tbl, FilterPredicate, isIndexTable);
end

function tFilter(tbl, pred, isIndexTable)
	local out = {};

	if (isIndexTable) then
		local currentIndex = 1;
		for i, v in ipairs(tbl) do
			if (pred(v)) then
				out[currentIndex] = v;
				currentIndex = currentIndex + 1;
			end
		end
	else
		for k, v in pairs(tbl) do
			if (pred(v)) then
				out[k] = v;
			end
		end
	end

	return out;
end

function tAppendAll(table, addedArray)
	for i, element in ipairs(addedArray) do
		tinsert(table, element);
	end
end

function tInsertUnique(tbl, item)
	if not tContains(tbl, item) then
		table.insert(tbl, item);
		return #tbl;
	end
	return nil;
end

function CopyTable(settings, shallow)
	local copy = {};
	for k, v in pairs(settings) do
		if type(v) == "table" and not shallow then
			copy[k] = CopyTable(v);
		else
			copy[k] = v;
		end
	end
	return copy;
end

function CopyTableSafe(settings, shallow)
	if not settings then
		return nil;
	end

	return CopyTable(settings, shallow);
end

function MergeTable(destination, source)
	for k, v in pairs(source) do
		destination[k] = v;
	end
end

-- Useful if there are external references to a table but we want to set
-- that table's key-value pairs to be exactly the same as another table's key-value pairs.
function SetTablePairsToTable(destination, source)
	tWipe(destination);
	MergeTable(destination, source);
end

function Accumulate(tbl)
	local count = 0;
	for k, v in pairs(tbl) do
		count = count + v;
	end
	return count;
end

function AccumulateOp(tbl, op)
	local count = 0;
	for k, v in pairs(tbl) do
		count = count + op(v);
	end
	return count;
end

function TableUtil.Execute(tbl, op)
	for k, v in pairs(tbl) do
		op(v);
	end
end

function TableUtil.ExecuteUntil(tbl, op)
	for k, v in pairs(tbl) do
		local operationResult = op(v);
		if operationResult then
			return operationResult;
		end
	end

	return nil;
end

function TableUtil.Transform(tbl, op)
	local result = {};
	for k, v in pairs(tbl) do
		table.insert(result, op(v));
	end
	return result;
end

-- Returns the value in a table deemed smallest by evaluating each value returned by the op function parameter.
-- The return of the op function must return a number.
function TableUtil.FindMin(tbl, op)
	local result = nil;
	local min = math.huge;
	for k, v in pairs(tbl) do
		local value = op(v);
		if value < min then
			min = value;
			result = v;
		end
	end
	return result;
end

-- Returns the value in a table deemed largest by evaluating each value returned by the op function parameter.
-- The return of the op function must return a number.
function TableUtil.FindMax(tbl, op)
	local result = nil;
	local max = -math.huge;
	for k, v in pairs(tbl) do
		local value = op(v);
		if value > max then
			max = value;
			result = v;
		end
	end
	return result;
end

function ContainsIf(tbl, pred)
	for k, v in pairs(tbl) do
		if (pred(v)) then
			return true;
		end
	end

	return false;
end

function FindInTable(tbl, value)
	for k, v in pairs(tbl) do
		if v == value then
			return k, v;
		end
	end

	return nil;
end

function FindInTableIf(tbl, pred)
	for k, v in pairs(tbl) do
		if (pred(v)) then
			return k, v;
		end
	end

	return nil;
end

function FindValueInTableIf(tbl, pred)
	local _, value = FindInTableIf(tbl, pred);
	return value;
end

local function FindSortedIndexImplementation(tbl, searchComparison, startIndex, rangeStart, rangeEnd)
	local comparisonResult = searchComparison(tbl[startIndex]);
	if comparisonResult == 0 then
		return startIndex;
	end

	if comparisonResult > 0 then
		if startIndex >= rangeEnd then
			return startIndex + 1;
		end

		rangeStart = startIndex + 1;
		return FindSortedIndexImplementation(tbl, searchComparison, startIndex + math.ceil((rangeEnd - startIndex) / 2), rangeStart, rangeEnd);
	end

	-- comparisonResult < 0
	if startIndex <= rangeStart then
		return startIndex;
	end

	rangeEnd = startIndex - 1;
	return FindSortedIndexImplementation(tbl, searchComparison, math.floor(startIndex / 2), rangeStart, rangeEnd);
end

function FindSortedIndex(tbl, searchComparison)
	local numTable = #tbl;
	local startingIndex = math.ceil(numTable / 2);
	if startingIndex == 0 then
		return 1;
	end

	return FindSortedIndexImplementation(tbl, searchComparison, startingIndex, 1, numTable);
end

function TableHasAnyEntries(tbl)
	return next(tbl) ~= nil;
end

function CopyValuesAsKeys(tbl)
	local output = {};
	for k, v in ipairs(tbl) do
		output[v] = v;
	end
	return output;
end

function CopyTransformedValuesAsKeys(tbl, transformOp)
	local output = {};
	for _, v in ipairs(tbl) do
		output[transformOp(v)] = v;
	end
	return output;
end

-- Addresses the problem where nil values within a varargs list are not preserved when constructing
-- a table, resulting a table with a smaller size than expected. Should be paired with a call to
-- SafeUnpack when unpacking the table.
function SafePack(...)
	local tbl = { ... };
	tbl.n = select("#", ...);
	return tbl;
end

-- Upacks a table that was constructed using SafePack.
function SafeUnpack(tbl, startIndex)
	return unpack(tbl, startIndex or 1, tbl.n);
end

-- Returns the length of a table, accounting for the possibility of a table constructed using SafePack.
function SafeLength(tbl)
	if not tbl then
		return 0;
	end

	local operatorCount = #tbl;
	local safePackCount = tbl.n;

	if safePackCount and operatorCount ~= safePackCount then
		return safePackCount;
	end

	return operatorCount;
end

function GetOrCreateTableEntry(table, key, defaultValue)
	local currentValue = table[key];
	local isNewValue = (currentValue == nil);
	if isNewValue then
		if defaultValue ~= nil then
			currentValue = defaultValue;
		else
			currentValue = {};
		end
		table[key] = currentValue;
	end

	return currentValue, isNewValue;
end

function GetOrCreateTableEntryByCallback(table, key, callback)
	local currentValue = table[key];
	local isNewValue = (currentValue == nil);
	if isNewValue then
		currentValue = callback(key);
		table[key] = currentValue;
	end

	return currentValue, isNewValue;
end

function GetOrCreateTableEntryByMethod(table, key, method, owner)
	local currentValue = table[key];
	local isNewValue = (currentValue == nil);
	if isNewValue then
		currentValue = method(owner, key);
		table[key] = currentValue;
	end

	return currentValue, isNewValue;
end

function GetRandomArrayEntry(array)
	return array[math.random(1, #array)];
end

function GetRandomTableValue(tbl)
	local value;
	local n = 0;
	for k, v in pairs(tbl) do
		n = n + 1;
		local r = math.random();
		if r <= (1 / n) then
			value = v;
		end
	end
	return value;
end

function GetPairsArray(tbl)
	local pairsArray = {};
	for key, value in pairs(tbl) do
		tInsert(pairsArray, { key = key, value = value, });
	end

	return pairsArray;
end

function SwapTableEntries(lhsTable, rhsTable, key)
	local lhsValue = lhsTable[key];
	lhsTable[key] = rhsTable[key];
	rhsTable[key] = lhsValue;
end

function GetKeysArraySortedByValue(tbl)
	local keysArray = GetKeysArray(tbl);

	table.sort(keysArray, function(a, b)
		return tbl[a] < tbl[b];
	end);

	return keysArray;
end

function TableUtil.GetTableValueListFromEnumeration(tableKey, ...)
	local values = {};
	for enumerationKey, tbl in ... do
		table.insert(values, tbl[tableKey]);
	end

	return values;
end

function TableUtil.GetHighestNumericalValueInTable(table)
	local highestValue = nil;
	for key, value in pairs(table) do
		if type(value) == "number" and (not highestValue or value > highestValue) then
			highestValue = value;
		end
	end
	return highestValue;
end

-- Useful for debugging the differences between two tables.
function CollectTableDifferences(actual, expected, path, differences, depth)
	path = path or "";
	differences = differences or {};
	depth = depth or 10;

	if depth <= 0 then
		return differences;
	end

	-- Check if types match
	local actualType = type(actual);
	local expectedType = type(expected);

	if actualType ~= expectedType then
		table.insert(differences, {
			path = path == "" and "root" or path,
			actual = actual,
			expected = expected,
			reason = "type mismatch"
		});
		return differences;
	end

	-- If not tables, do direct comparison
	if actualType ~= "table" then
		if actual ~= expected then
			table.insert(differences, {
				path = path == "" and "root" or path,
				actual = actual,
				expected = expected,
				reason = "value mismatch"
			});
		end
		return differences;
	end

	-- Both are tables, compare recursively
	local checkedKeys = {};

	-- Check all keys in expected
	for key, expectedValue in pairs(expected) do
		checkedKeys[key] = true;
		local actualValue = actual[key];
		local keyPath = path == "" and tostring(key) or (path .. "." .. tostring(key));

		if actualValue == nil then
			table.insert(differences, {
				path = keyPath,
				actual = nil,
				expected = expectedValue,
				reason = "missing in actual"
			});
		else
			CollectTableDifferences(actualValue, expectedValue, keyPath, differences, depth - 1);
		end
	end

	-- Check for extra keys in actual
	for key, actualValue in pairs(actual) do
		if not checkedKeys[key] then
			local keyPath = path == "" and tostring(key) or (path .. "." .. tostring(key));
			table.insert(differences, {
				path = keyPath,
				actual = actualValue,
				expected = nil,
				reason = "extra in actual"
			});
		end
	end

	return differences;
end

--[[
This utility creates and returns a table of elements that are sorted by value "priority".

Arguments:
comparator - comparator(A, B) returns whether A has higher priority than B
isAssociative - whether the table should be associative (true) or array-like (false). Only values have priorities for associative tables, not keys.

Return usage:
t[k]/t:Get(k) - returns the value stored with key/index k
t[k] = v (Associative only) - stores the value v at key k, sorting accordingly
t:Insert(v) (Array-like only) - inserts the value v, sorting accordingly
t:Remove(k) - removes the element at key/index k
t:Iterate(cb) - calls function cb on each key/index value pair in sorted priority order. !!WARNING!! This must be used instead of pairs(t)/ipairs(t)
t:GetTop() - returns the highest priority element
t:Pop() - returns and removes the highest priority element
t:GetBottom() - returns the lowest priority element
t:Size() - returns the number of stored elements. !!WARNING!! This must be used instead of #t
t:Clear() - removes all elements
--]]
function TableUtil.CreatePriorityTable(comparator, isAssociative)
	local sortedArray = {};

	local ShiftPositionMap;
	local keyToPosMap;
	if isAssociative then
		keyToPosMap = {};

		ShiftPositionMap = function(position, shiftUp)
			local mod = shiftUp and 1 or -1;
			for k, p in pairs(keyToPosMap) do
				if p >= position then
					keyToPosMap[k] = p + mod;
				end
			end
		end
	end

	local function SortedInsert(k, v)
		if isAssociative then
			local prevPos = keyToPosMap[k];
			if prevPos then
				tRemove(sortedArray, prevPos);
				local shiftUp = false;
				ShiftPositionMap(prevPos, shiftUp);
			end
		end

		local top = (#sortedArray > 0) and (#sortedArray + 1) or 1;
		local bottom = 1;
		while top ~= bottom do
			local mid = math.floor((top - bottom) / 2) + bottom;
			if not comparator(v, sortedArray[mid]) then
				bottom = mid + 1;
			else
				top = mid;
			end
		end
		local idx = bottom;
		tInsert(sortedArray, idx, v);

		if isAssociative then
			local shiftUp = true;
			ShiftPositionMap(idx, shiftUp);
			keyToPosMap[k] = idx;
		end
	end

	local t = {};

	local function GetKey(k)
		if isAssociative then
			return keyToPosMap[k];
		end
		return k;
	end

	function t:Get(k)
		local key = GetKey(k);
		return key and sortedArray[key] or nil;
	end

	if not isAssociative then
		function t:Insert(v)
			SortedInsert(nil, v)
		end
	end

	function t:Remove(k)
		local key = GetKey(k);
		if key then
			tRemove(sortedArray, key);
			if isAssociative then
				keyToPosMap[k] = nil;
				local shiftUp = false;
				ShiftPositionMap(key, shiftUp);
			end
		end
	end

	function t:GetTop()
		return #sortedArray > 0 and sortedArray[1] or nil;
	end

	function t:GetBottom()
		return #sortedArray > 0 and sortedArray[#sortedArray] or nil;
	end

	function t:Pop()
		if t:Size() == 0 then
			return nil;
		end

		local top = t:GetTop();
		local removalKey = isAssociative and tInvert(keyToPosMap)[1] or 1;
		t:Remove(removalKey);
		return top;
	end

	function t:Iterate(callback, ...)
		local posToKeyMap = isAssociative and tInvert(keyToPosMap) or nil;
		for pos, v in ipairs(sortedArray) do
			local key = isAssociative and posToKeyMap[pos] or pos;
			local done = callback(key, v, ...);
			if done then
				return;
			end
		end
	end

	function t:Size()
		return #sortedArray;
	end

	function t:Clear()
		sortedArray = {};
		if isAssociative then
			keyToPosMap = {};
		end
	end

	local mt =
	{
		__index = function(t, k)
			return t:Get(k);
		end,
	};
	if isAssociative then
		mt.__newindex = function(t, k, v)
			if v ~= nil then
				SortedInsert(k, v);
			else
				t:Remove(k);
			end
		end
	else
		mt.__newindex = function(t, k, v)
			error("Attempted to assign a value to an array-like priority queue index. Use Insert()/Remove() instead.")
		end
	end

	setmetatable(t, mt);

	return t;
end
]==], "fill" },
{ "Interface/AddOns/Blizzard_SharedXMLBase/EnumUtil.lua", [==[
EnumUtil = {};

function EnumUtil.MakeEnum(...)
	return tInvert({...});
end

function EnumUtil.IsValid(enumClass, enumValue)
	return tContains(enumClass, enumValue);
end

function EnumUtil.GenerateNameTranslation(enum)
	local keysByValue = tInvert(enum);
	return function (enumValue)
		local key = keysByValue[enumValue];
		return key or UNKNOWN..enumValue;
	end
end
]==], "fill" },
{ "Interface/AddOns/Blizzard_SharedXMLBase/LocaleUtil.lua", [==[LocaleUtil = {};

function LocaleUtil.GetLanguageAtlas(localeName)
	return string.format("Lang-Regions-%s", localeName);
end

function LocaleUtil.GetLanguageRestartAtlas(localeName)
	return string.format("lang-alert-%s", localeName);
end

-- Retrieves the localized display name for a locale.
function LocaleUtil.GetLocaleDisplayName(localeName)
	localeName = string.upper(localeName);

	-- LOCALE_DISPLAY_NAME_ strings take precedence and allow locale display names to differ from the
	-- LFG_LIST_LANGUAGE_ strings (e.g. to add "Simplified/Traditional" qualifiers for Chinese locales).
	local localeKey = "LOCALE_DISPLAY_NAME_" .. localeName;
	if _G[localeKey] then
		return _G[localeKey];
	end

	local globalKey = "LFG_LIST_LANGUAGE_" .. localeName;
	return _G[globalKey] or localeName;
end
]==], "fill" },
{ "Interface/AddOns/Blizzard_SharedXMLBase/FunctionUtil.lua", [==[function ExecuteFrameScript(frame, scriptName, ...)
	local script = frame:GetScript(scriptName);
	if script then
		xpcall(script, CallErrorHandler, frame, ...);
	end
end

function CallMethodOnNearestAncestor(self, methodName, ...)
	local ancestor = self:GetParent();
	while ancestor and not ancestor[methodName] do
		ancestor = ancestor:GetParent();
	end

	if ancestor then
		return true, ancestor[methodName](ancestor, ...);
	end

	return false;
end

function GetValueOrCallFunction(tbl, key, ...)
	if not tbl then
		return;
	end

	local value = tbl[key];
	if type(value) == "function" then
		return value(...);
	else
		return value;
	end
end

local function CompositeIterator(iteratorCallbackArray)
	if #iteratorCallbackArray == 0 then
		return nop;
	end

	local iteratorIndex = 1;
	local currentIterator, currentTable, iteratorKey = iteratorCallbackArray[1]();
	local function AdvanceIterators()
		if currentIterator == nil then
			return nil;
		end

		local nextKey = currentIterator(currentTable, iteratorKey);
		if nextKey ~= nil then
			iteratorKey = nextKey;
			return nextKey;
		end

		if iteratorIndex < #iteratorCallbackArray then
			iteratorIndex = iteratorIndex + 1;
			currentIterator, currentTable, iteratorKey = iteratorCallbackArray[iteratorIndex]();
			return AdvanceIterators();
		end

		currentIterator = nil;
		return nil;
	end

	return AdvanceIterators;
end

function IteratePools(...)
	local callbackArray = {};
	for i = 1, select("#", ...) do
		local pool = select(i, ...);
		table.insert(callbackArray, GenerateClosure(pool.EnumerateActive, pool));
	end

	return CompositeIterator(callbackArray);
end

function IterateTables(iteratorFunction, ...)
	local callbackArray = {};
	for i = 1, select("#", ...) do
		local tbl = select(i, ...);
		table.insert(callbackArray, GenerateClosure(iteratorFunction, tbl));
	end

	return CompositeIterator(callbackArray);
end

local s_passThroughClosureGenerators = {
	function(f) return function(...) return f(...); end; end,
	function(f, a) return function(...) return f(a, ...); end; end,
	function(f, a, b) return function(...) return f(a, b, ...); end; end,
	function(f, a, b, c) return function(...) return f(a, b, c, ...); end; end,
	function(f, a, b, c, d) return function(...) return f(a, b, c, d, ...); end; end,
	function(f, a, b, c, d, e) return function(...) return f(a, b, c, d, e, ...); end; end,
};

local s_flatClosureGenerators = {
	function(f) return function() return f(); end; end,
	function(f, a) return function() return f(a); end; end,
	function(f, a, b) return function() return f(a, b); end; end,
	function(f, a, b, c) return function() return f(a, b, c); end; end,
	function(f, a, b, c, d) return function() return f(a, b, c, d); end; end,
	function(f, a, b, c, d, e) return function() return f(a, b, c, d, e); end; end,
};

local function GenerateClosureInternal(generatorArray, f, ...)
	local count = select("#", ...);
	local generator = generatorArray[count + 1];
	if generator then
		return generator(f, ...);
	end

	assertsafe("Closure generation does not support more than " .. (#generatorArray - 1) .. " parameters");
	return nil;
end

-- Syntactic sugar for function(...) return f(a, b, c, ...); end
function GenerateClosure(f, ...)
	return GenerateClosureInternal(s_passThroughClosureGenerators, f, ...);
end

-- Generates a closure with the specified arguments that will ignore extra arguments when called later. Useful for passing
-- through callbacks to APIs where we don't want extra arguments to be passed through, i.e. simple OnClick scripts.
-- This is equivalent to: function() return f(a, b, c); end INSTEAD OF function(...) return f(a, b, c, ...); end
function GenerateFlatClosure(f, ...)
	return GenerateClosureInternal(s_flatClosureGenerators, f, ...);
end

function RunNextFrame(callback)
	C_Timer.After(0, callback);
end

FunctionUtil = {};

function FunctionUtil.CheckInvokeMethod(table, methodName, ...)
	if table then
		return table[methodName](table, ...);
	end

	return nil;
end

function FunctionUtil.SafeInvokeMethod(table, methodName, ...)
	local method = table[methodName];
	if method then
		return method(table, ...);
	end

	return nil;
end
]==], "fill" },
{ "Interface/AddOns/Blizzard_SharedXMLBase/MathUtil.lua", [==[
MathUtil = 
{
	Epsilon = .000001,
};

MathUtil.ApproxZero = MathUtil.Epsilon;
MathUtil.ApproxOne = 1.0 - MathUtil.Epsilon;

-- Global aliases for backwards compatibility.
Clamp = math.clamp;
Lerp = math.lerp;
PercentageBetween = math.normalize;
Round = math.round;
RoundToSignificantDigits = math.round;
Saturate = math.saturate;
Sign = math.sign;

local securecallfunction = securecallfunction;
function CreateCounter(initialCount, step)
	local count = initialCount or 0;
	step = step or 1;
	local counter = function()
		count = count + step;
		return count;
	end;
    return function()
        return securecallfunction(counter);
    end;
end

function Wrap(value, max)
	-- math.wrap uses a half-open [min, max) interval.
	return math.wrap(value, 1, max + 1);
end

function ClampDegrees(value)
	return math.wrap(value, 0, 360);
end

function ClampMod(value, mod)
	return math.wrap(value, 0, mod);
end

function NegateIf(value, condition)
	return condition and -value or value;
end

function PercentageBetween(value, startValue, endValue)
	if startValue == endValue then
		return 0.0;
	end
	return (value - startValue) / (endValue - startValue);
end

function ClampedPercentageBetween(value, startValue, endValue)
	return math.saturate(math.normalize(value, startValue, endValue));
end

local TARGET_FRAME_PER_SEC = 60.0;
function DeltaLerp(startValue, endValue, amount, timeSec)
	return math.lerp(startValue, endValue, math.saturate(amount * timeSec * TARGET_FRAME_PER_SEC));
end

function FrameDeltaLerp(startValue, endValue, amount)
	return DeltaLerp(startValue, endValue, amount, GetTickTime());
end

function RandomFloatInRange(minValue, maxValue)
	return math.lerp(minValue, maxValue, math.random());
end

-- Rounds the value to to the closest multiple of the passed multiplier
-- Ex: (55, 50) => 50, (85, 50) => 100
function RoundToNearestMultiple(value, multiplier)
	return math.round(value / multiplier) * multiplier;
end

function Square(value)
	return value * value;
end

function WithinRange(value, min, max)
	return value >= min and value <= max;
end

function WithinRangeExclusive(value, min, max)
	return value > min and value < max;
end

function ApproximatelyEqual(v1, v2, epsilon)
	return math.abs(v1 - v2) < (epsilon or MathUtil.Epsilon);
end

function CalculateDistanceSq(x1, y1, x2, y2)
	local dx = x2 - x1;
	local dy = y2 - y1;
	return (dx * dx) + (dy * dy);
end

function CalculateDistance(x1, y1, x2, y2)
	return math.sqrt(CalculateDistanceSq(x1, y1, x2, y2));
end

function CalculateAngleBetween(x1, y1, x2, y2)
	return math.atan2(y2 - y1, x2 - x1);
end

AccumulatorMixin = {};

function AccumulatorMixin:Init(initialCount)
	self.count = initialCount or 0;
end

function AccumulatorMixin:Add(count)
	self.count = self.count + count;
	return self.count;
end

function AccumulatorMixin:Subtract(count)
	self.count = self.count - count;
	return self.count;
end

function AccumulatorMixin:Count()
	return self.count;
end

function AccumulatorMixin:Reset(resetCount)
	self.count = resetCount or 0;
end

function CreateAccumulator(initialCount)
	return CreateAndInitFromMixin(AccumulatorMixin, initialCount);
end
]==], "fill" },
{ "Interface/AddOns/Blizzard_SharedXMLBase/Rectangle.lua", [==[RectangleMixin = {};

function CreateRectangle(left, right, top, bottom)
	local rectangle = CreateFromMixins(RectangleMixin);
	rectangle:OnLoad(left, right, top,  bottom);
	return rectangle;
end

function RectangleMixin:OnLoad(left, right, top, bottom)
	self:SetSides(left or 0.0, right or 0.0, top or 0.0, bottom or 0.0);
end

function RectangleMixin:SetSides(left, right, top, bottom)
	self.left = left;
	self.right = right;
	self.top = top;
	self.bottom = bottom;
end

function RectangleMixin:Reset()
	self.left = 0.0;
	self.right = 0.0;
	self.top = 0.0;
	self.bottom = 0.0;
end

function RectangleMixin:Stretch(x, y)
	self:Adjust(-x, x, -y, y);
end

function RectangleMixin:Move(x, y)
	self:Adjust(x, x, y, y);
end

function RectangleMixin:Adjust(left, right, top, bottom)
	self.left = self.left + left;
	self.right = self.right + right;
	self.top = self.top + top;
	self.bottom = self.bottom + bottom;
end

function RectangleMixin:IsEmpty()
	return self.left == self.right or self.top == self.bottom;
end

function RectangleMixin:IsInsideOut()
	return self.left > self.right or self.top > self.bottom;
end

function RectangleMixin:EnclosesPoint(x, y)
	return x >= self.left and x <= self.right and y >= self.top and y <= self.bottom;
end

function RectangleMixin:EnclosesRect(otherRect)
	return self:EnclosesPoint(otherRect:GetLeft(), otherRect:GetTop()) and self:EnclosesPoint(otherRect:GetRight(), otherRect:GetBottom());
end

function RectangleMixin:IntersectsRect(otherRect)
	return not (
		self.left > otherRect.right or
		self.right < otherRect.left or
		self.top > otherRect.bottom or
		self.bottom < otherRect.top
	);
end

function RectangleMixin:GetTop()
	return self.top;
end

function RectangleMixin:GetBottom()
	return self.bottom;
end

function RectangleMixin:GetLeft()
	return self.left;
end

function RectangleMixin:GetRight()
	return self.right;
end

function RectangleMixin:GetWidth()
	return self.right - self.left;
end

function RectangleMixin:GetHeight()
	return self.bottom - self.top;
end

function RectangleMixin:GetCenter()
	return Lerp(self.left, self.right, .5), Lerp(self.top, self.bottom, .5);
end

function RectangleMixin:GetCenterH()
	return Lerp(self.left, self.right, .5);
end

function RectangleMixin:GetCenterV()
	return Lerp(self.top, self.bottom, .5);
end

function RectangleMixin:SetTop(top)
	self.top = top;
end

function RectangleMixin:SetBottom(bottom)
	self.bottom = bottom;
end

function RectangleMixin:SetLeft(left)
	self.left = left;
end

function RectangleMixin:SetRight(right)
	self.right = right;
end

function RectangleMixin:SetWidth(width)
	self.right = self.left + width;
end

function RectangleMixin:SetHeight(height)
	self.bottom = self.top + height;
end

function RectangleMixin:SetSize(width, height)
	self:SetWidth(width);
	self:SetHeight(height);
end

function RectangleMixin:SetCenter(x, y)
	local width = self:GetWidth();
	local height = self:GetHeight();

	self.left = x - width * .5;
	self.right = x + width * .5;

	self.top = y - height * .5;
	self.bottom = y + height * .5;
end]==], "fill" },
{ "Interface/AddOns/Blizzard_SharedXMLBase/Flags.lua", [==[
function Flags_CreateMask(...)
	local mask = 0;
	for i = 1, select("#", ...) do
		mask = bit.bor(mask, select(i, ...));
	end

	return mask;
end

function Flags_CreateMaskFromTable(flagsTable)
	local mask = 0;
	for flagName, flagValue in pairs(flagsTable) do
		mask = bit.bor(mask, flagValue);
	end

	return mask;
end

FlagsUtilConstants = {
	CombineShouldSet = true;
};

FlagsUtil = {};

function FlagsUtil.MakeFlags(...)
	local flags = {};
	for index = 1, select("#", ...) do
		flags[select(index,...)] = bit.lshift(1, (index-1));
	end
	return flags;
end

function FlagsUtil.IsSet(bitMask, flagOrMask)
	return bit.band(bitMask, flagOrMask) == flagOrMask;
end

function FlagsUtil.IsAnySet(bitMask, mask)
	return bit.band(bitMask, mask) ~= 0;
end

function FlagsUtil.IsAnythingSet(bitMask)
	return bitMask ~= 0;
end

function FlagsUtil.Combine(lhsFlagOrMask, rhsFlagOrMask, shouldSet)
	if shouldSet then
		return bit.bor(lhsFlagOrMask, rhsFlagOrMask);
	else
		return bit.band(lhsFlagOrMask, bit.bnot(rhsFlagOrMask));
	end
end

FlagsMixin = {};

function FlagsMixin:OnLoad(initialFlags)
	self.flags = initialFlags or 0;
end

function FlagsMixin:AddNamedFlagsFromTable(flagsTable)
	assert(flagsTable.flags == nil);
	Mixin(self, flagsTable);
end

function FlagsMixin:AddNamedMask(flagName, mask)
	assert(self[flagName] == nil);
	self[flagName] = mask;
end

function FlagsMixin:Set(flag)
	self.flags = bit.bor(self.flags, flag);
end

function FlagsMixin:Clear(flag)
	self.flags = bit.band(self.flags, bit.bnot(flag));
end

function FlagsMixin:SetOrClear(flag, isSet)
	if isSet then
		self:Set(flag);
	else
		self:Clear(flag);
	end
end

function FlagsMixin:ClearAll()
	self.flags = 0;
end

function FlagsMixin:IsAnySet()
	return self.flags ~= 0;
end

function FlagsMixin:AreNoneSet()
	return self.flags == 0;
end

function FlagsMixin:AreAnySet(flagOrMask)
	return FlagsUtil.IsAnySet(self.flags, flagOrMask);
end

function FlagsMixin:IsSet(flagOrMask)
	return FlagsUtil.IsSet(self.flags, flagOrMask);
end

function FlagsMixin:GetFlags()
	return self.flags;
end

function CreateFlags(initialFlags)
	local flags = CreateFromMixins(FlagsMixin);
	flags:OnLoad(initialFlags);
	return flags;
end

DirtyFlagsMixin = CreateFromMixins(FlagsMixin);

function DirtyFlagsMixin:OnLoad()
	FlagsMixin.OnLoad(self);
	self.isDirty = false;
end

function DirtyFlagsMixin:MarkDirty(flag)
	if flag ~= nil then
		self:Set(flag);
	end

	self.isDirty = true;
end

function DirtyFlagsMixin:MarkClean()
	self:ClearAll();
	self.isDirty = false;
end

function DirtyFlagsMixin:IsDirty(flag)
	if flag ~= nil then
		return self:IsSet(flag);
	else
		return self.isDirty;
	end
end
]==], "fill" },
{ "Interface/AddOns/Blizzard_SharedXMLBase/FrameUtil.lua", [==[
local tDeleteItem = tDeleteItem;

-- Alpha animation stuff
FADEFRAMES = {};
FLASHFRAMES = {};


FrameUtil = {};

function FrameUtil.RegisterUpdateFunction(frame, frequencySeconds, func)
	-- Prevents the OnUpdate handler from running the same frame it was
	-- removed.
	frame.canUpdate = true;

	local elapsed = frequencySeconds;
	frame:SetScript("OnUpdate", function(self, dt)
		if self.canUpdate then
			elapsed = elapsed - dt;
			if elapsed <= 0 then
				elapsed = frequencySeconds;
				func(frame, dt);
			end
		end
	end);
end

function FrameUtil.UnregisterUpdateFunction(frame)
	frame.canUpdate = false;
	frame:SetScript("OnUpdate", nil);
end

function FrameUtil.RegisterFrameForEvents(frame, events)
	for i, event in ipairs(events) do
		frame:RegisterEvent(event);
	end
end

function FrameUtil.UnregisterFrameForEvents(frame, events)
	for i, event in ipairs(events) do
		frame:UnregisterEvent(event);
	end
end

function FrameUtil.RegisterFrameForUnitEvents(frame, events, ...)
	for i, event in ipairs(events) do
		frame:RegisterUnitEvent(event, ...);
	end
end

function FrameUtil.RegisterFrameForEventCallbacks(frame, events)
	for event, callback in pairs(events) do
		frame:RegisterEventCallback(event, callback);
	end
end

function FrameUtil.UnregisterFrameForEventCallbacks(frame, events)
	for event, _callback in pairs(events) do
		frame:UnregisterEventCallback(event);
	end
end

function FrameUtil.RegisterFrameForEventCallbackFields(frame, events)
	for event, callbackName in pairs(events) do
		local callback = frame[callbackName];
		frame:RegisterEventCallback(event, callback);
	end
end

function FrameUtil.DialogStyleGlobalMouseDown(frame, buttonName, ...)
	local mouseFoci = GetMouseFoci();
	if DoesAncestryIncludeAny(frame, mouseFoci) then
		return;
	end

	for i = 1, select("#", ...) do
		local alternateFrame = select(i, ...);
		if DoesAncestryIncludeAny(alternateFrame, mouseFoci) then
			return;
		end
	end

	frame:Hide();
end

local StandardScriptHandlerSet = {
	OnLoad = true,
	OnShow = true,
	OnHide = true,
	OnEvent = true,
	OnEnter = true,
	OnLeave = true,
	OnClick = true,
	OnDragStart = true,
	OnReceiveDrag = true,

	-- Other scripts can/should be added here as needed.

	-- Many OnUpdates are set dynamically. Leave this off for now.
	-- OnUpdate = false,
};

-- ... is a list of tables to mixin.
function FrameUtil.SpecializeFrameWithMixins(frame, ...)
	Mixin(frame, ...);
	FrameUtil.ReflectStandardScriptHandlers(frame);
end

function FrameUtil.ReflectStandardScriptHandlers(frame)
	for scriptHandlerKey, shouldBeSet in pairs(StandardScriptHandlerSet) do
		local scriptHandler = frame[scriptHandlerKey];
		if scriptHandler ~= nil then
			frame:SetScript(scriptHandlerKey, scriptHandler);
		end
	end

	if frame.OnLoad then
		frame:OnLoad();
	end

	if frame.OnShow and frame:IsVisible() then
		frame:OnShow();
	end
end

-- This doesn't strictly speaking require a frame, but that's the likely usage of it so I'm leaving it here for now.
function FrameUtil.RegisterForVariablesLoaded(frame, loadMethod)
	if frame.savedVariablesEventRegistered then
		error("Cannot re-register for variables loaded.");
		return;
	end

	frame.savedVariablesEventRegistered = true;

	local function VariablesLoadedCallback(callbackSelf)
		loadMethod(frame);
	end

	EventUtil.ContinueOnVariablesLoaded(VariablesLoadedCallback);
end

-- Only expected to return differently in glues and in-game.
function FrameUtil.GetRootParent(frame)
	local parent = frame:GetParent();
	while parent do
		local nextParent = parent:GetParent();
		if not nextParent then
			break;
		end
		parent = nextParent;
	end
	return parent;
end

function FrameUtil.CreateFrame(name, parent, template)
	-- NOTE: This use of the template type is not strictly correct, but should mostly work.
	local templateInfo = C_XMLUtil.GetTemplateInfo(template);
	local frameType = templateInfo and templateInfo.type or "Frame";
	return CreateFrame(frameType, name, parent, template);
end

function FrameUtil.UpdateScaleForFit(frame, extraWidth, extraHeight)
	extraWidth = extraWidth or 0;
	extraHeight = extraHeight or 0;

	FrameUtil.UpdateScaleForFitSpecific(frame, frame:GetWidth() + extraWidth, frame:GetHeight() + extraHeight);
end

function FrameUtil.UpdateScaleForFitSpecific(frame, specificWidth, specificHeight)
	frame:SetScale(1);

	local topLevelParent = GetAppropriateTopLevelParent();
	local horizRatio = topLevelParent:GetWidth() / (specificWidth or frame:GetWidth());
	local vertRatio = topLevelParent:GetHeight() / (specificHeight or frame:GetHeight());

	if (horizRatio < 1 or vertRatio < 1) then
		frame:SetScale(min(horizRatio, vertRatio));
	end
end

function LowerFrameLevel(frame)
	frame:SetFrameLevel(frame:GetFrameLevel()-1);
end

function RaiseFrameLevel(frame)
	frame:SetFrameLevel(frame:GetFrameLevel()+1);
end

function RaiseFrameLevelByTwo(frame)
	frame:SetFrameLevel(frame:GetFrameLevel()+2);
end

function DoesAncestryInclude(ancestry, frame)
	if ancestry then
		local currentFrame = frame;
		while currentFrame do
			if currentFrame == ancestry then
				return true;
			end
			currentFrame = currentFrame:GetParent();
		end
	end
	return false;
end

function DoesAncestryIncludeAny(ancestry, frames)
	for _, frame in ipairs(frames) do
		if DoesAncestryInclude(ancestry, frame) then
			return true;
		end
	end
	return false;
end

function GetUnscaledFrameRect(frame, scale)
	local frameLeft, frameBottom, frameWidth, frameHeight = frame:GetScaledRect();
	if frameLeft == nil then
		-- Defaulted returned for diagnosing invalid rects in layout frames.
		local defaulted = true;
		return 1, 1, 1, 1, defaulted;
	end

	return frameLeft / scale, frameBottom / scale, frameWidth / scale, frameHeight / scale;
end

function GetScaledCenter(frame)
	local x, y = frame:GetCenter();
	local effectiveScale = frame:GetEffectiveScale();
	if x == nil or y == nil or effectiveScale == nil then
		-- Defaulted returned for diagnosing invalid rects in layout frames.
		local defaulted = true;
		return 0, 0, defaulted;
	end

	return x * effectiveScale, y * effectiveScale;
end

FrameUtilQuadrantEnum = {
	BottomLeft = 1;
	BottomRight = 2;
	TopLeft = 3;
	TopRight = 4;
};

function FrameUtil.GetScreenQuadrant(frame)
	local centerX, centerY = frame:GetCenter();
	centerX = centerX * frame:GetScale();
	centerY = centerY * frame:GetScale();
	local halfScreenWidth = UIParent:GetWidth() / 2;
	local halfScreenHeight = UIParent:GetHeight() / 2;

	if centerY < halfScreenHeight then
		if centerX < halfScreenWidth then
			return FrameUtilQuadrantEnum.BottomLeft;
		else
			return FrameUtilQuadrantEnum.BottomRight;
		end
	else
		if centerX < halfScreenWidth then
			return FrameUtilQuadrantEnum.TopLeft;
		else
			return FrameUtilQuadrantEnum.TopRight;
		end
	end
end

function ApplyDefaultScale(frame, minScale, maxScale)
	local scale = GetDefaultScale();

	if minScale then
		scale = math.max(scale, minScale);
	end

	if maxScale then
		scale = math.min(scale, maxScale);
	end

	frame:SetScale(scale);
end

function FitToParent(parent, frame)
	local horizRatio = parent:GetWidth() / frame:GetWidth();
	local vertRatio = parent:GetHeight() / frame:GetHeight();

	if ( horizRatio < 1 or vertRatio < 1 ) then
		frame:SetScale(min(horizRatio, vertRatio));
		frame:SetPoint("CENTER", 0, 0);
	end

end

local alternateTopLevelParent;
function SetAlternateTopLevelParent(parent)
	alternateTopLevelParent = parent;
	EventRegistry:TriggerEvent("UI.AlternateTopLevelParentChanged", parent);
end

function ClearAlternateTopLevelParent()
	alternateTopLevelParent = nil;
	EventRegistry:TriggerEvent("UI.AlternateTopLevelParentChanged");
end

-- optionalExcludedParent: Frame to avoid returning if it is currently the alternateTopLevelParent; Useful for frames that might currently be the alternate but need the root top for scaling
function GetAppropriateTopLevelParent(optionalExcludedParent)
	if alternateTopLevelParent and alternateTopLevelParent:IsShown() and (not optionalExcludedParent or alternateTopLevelParent ~= optionalExcludedParent) then
		return alternateTopLevelParent;
	end

	return UIParent or GlueParent;
end

function SetAppropriateTopLevelParent(frame)
	local parent = GetAppropriateTopLevelParent();
	if parent then
		frame:SetParent(parent);
	end
end
function GetAppropriateTooltip()
	return UIParent and GameTooltip or GlueTooltip;
end

-- Frame fading and flashing --

local frameFadeManager = CreateFrame("FRAME");

local function UIFrameFadeContains(frame)
	for i, fadeFrame in ipairs(FADEFRAMES) do
		if ( fadeFrame == frame ) then
			return true;
		end
	end

	return false;
end

-- Generic fade function
function UIFrameFade(frame, fadeInfo)
	if (not frame) then
		return;
	end
	if ( not fadeInfo.mode ) then
		fadeInfo.mode = "IN";
	end
	if ( fadeInfo.mode == "IN" ) then
		if ( not fadeInfo.startAlpha ) then
			fadeInfo.startAlpha = 0;
		end
		if ( not fadeInfo.endAlpha ) then
			fadeInfo.endAlpha = 1.0;
		end
	elseif ( fadeInfo.mode == "OUT" ) then
		if ( not fadeInfo.startAlpha ) then
			fadeInfo.startAlpha = 1.0;
		end
		if ( not fadeInfo.endAlpha ) then
			fadeInfo.endAlpha = 0;
		end
	end
	frame:SetAlpha(fadeInfo.startAlpha);

	frame.fadeInfo = fadeInfo;
	frame:Show();
	
	-- secure so we don't spread taint to other frames in FADEFRAMES
	if securecallfunction(UIFrameFadeContains, frame) then
		return;
	end
	tinsert(FADEFRAMES, frame);
	frameFadeManager:SetScript("OnUpdate", UIFrameFade_OnUpdate);
end

-- Convenience function to do a simple fade in
function UIFrameFadeIn(frame, timeToFade, startAlpha, endAlpha)
	local fadeInfo = {};
	fadeInfo.mode = "IN";
	fadeInfo.timeToFade = timeToFade;
	fadeInfo.startAlpha = startAlpha;
	fadeInfo.endAlpha = endAlpha;
	UIFrameFade(frame, fadeInfo);
end

-- Convenience function to do a simple fade out
function UIFrameFadeOut(frame, timeToFade, startAlpha, endAlpha)
	local fadeInfo = {};
	fadeInfo.mode = "OUT";
	fadeInfo.timeToFade = timeToFade;
	fadeInfo.startAlpha = startAlpha;
	fadeInfo.endAlpha = endAlpha;
	UIFrameFade(frame, fadeInfo);
end

function UIFrameFadeRemoveFrame(frame)
	securecallfunction(tDeleteItem, FADEFRAMES, frame);
end

-- Function that actually performs the alpha change
--[[
Fading frame attribute listing
============================================================
frame.timeToFade  [Num]		Time it takes to fade the frame in or out
frame.mode  ["IN", "OUT"]	Fade mode
frame.finishedFunc [func()]	Function that is called when fading is finished
frame.finishedArg1 [ANYTHING]	Argument to the finishedFunc
frame.finishedArg2 [ANYTHING]	Argument to the finishedFunc
frame.finishedArg3 [ANYTHING]	Argument to the finishedFunc
frame.finishedArg4 [ANYTHING]	Argument to the finishedFunc
frame.fadeHoldTime [Num]	Time to hold the faded state
 ]]

function UIFrameFade_OnUpdate(self, elapsed)
	local index = 1;
	local frame, fadeInfo;
	while FADEFRAMES[index] do
		frame = FADEFRAMES[index];
		fadeInfo = FADEFRAMES[index].fadeInfo;
		-- Reset the timer if there isn't one, this is just an internal counter
		if ( not fadeInfo.fadeTimer ) then
			fadeInfo.fadeTimer = 0;
		end
		fadeInfo.fadeTimer = fadeInfo.fadeTimer + elapsed;

		-- If the fadeTimer is less then the desired fade time then set the alpha otherwise hold the fade state, call the finished function, or just finish the fade
		if ( fadeInfo.fadeTimer < fadeInfo.timeToFade ) then
			if ( fadeInfo.mode == "IN" ) then
				frame:SetAlpha((fadeInfo.fadeTimer / fadeInfo.timeToFade) * (fadeInfo.endAlpha - fadeInfo.startAlpha) + fadeInfo.startAlpha);
			elseif ( fadeInfo.mode == "OUT" ) then
				frame:SetAlpha(((fadeInfo.timeToFade - fadeInfo.fadeTimer) / fadeInfo.timeToFade) * (fadeInfo.startAlpha - fadeInfo.endAlpha)  + fadeInfo.endAlpha);
			end
		else
			frame:SetAlpha(fadeInfo.endAlpha);
			-- If there is a fadeHoldTime then wait until its passed to continue on
			if ( fadeInfo.fadeHoldTime and fadeInfo.fadeHoldTime > 0  ) then
				fadeInfo.fadeHoldTime = fadeInfo.fadeHoldTime - elapsed;
			else
				-- Complete the fade and call the finished function if there is one
				UIFrameFadeRemoveFrame(frame);
				if ( fadeInfo.finishedFunc ) then
					fadeInfo.finishedFunc(fadeInfo.finishedArg1, fadeInfo.finishedArg2, fadeInfo.finishedArg3, fadeInfo.finishedArg4);
					fadeInfo.finishedFunc = nil;
				end
			end
		end

		index = index + 1;
	end

	if ( #FADEFRAMES == 0 ) then
		self:SetScript("OnUpdate", nil);
	end
end

function UIFrameIsFading(frame)
	-- secure so we don't spread taint to other frames in FADEFRAMES
	return securecallfunction(UIFrameFadeContains, frame);
end

local frameFlashManager = CreateFrame("FRAME");

local UIFrameFlashTimers = {};
local UIFrameFlashTimerRefCount = {};

-- Function to start a frame flashing
function UIFrameFlash(frame, fadeInTime, fadeOutTime, flashDuration, showWhenDone, flashInHoldTime, flashOutHoldTime, syncId)
	if ( frame ) then
		-- If frame is already set to flash then return
		if (UIFrameIsFlashing(frame)) then
			return;
		end

		if (syncId) then
			frame.syncId = syncId;
			if (UIFrameFlashTimers[syncId] == nil) then
				UIFrameFlashTimers[syncId] = 0;
				UIFrameFlashTimerRefCount[syncId] = 0;
			end
			UIFrameFlashTimerRefCount[syncId] = UIFrameFlashTimerRefCount[syncId]+1;
		else
			frame.syncId = nil;
		end

		-- Time it takes to fade in a flashing frame
		frame.fadeInTime = fadeInTime;
		-- Time it takes to fade out a flashing frame
		frame.fadeOutTime = fadeOutTime;
		-- How long to keep the frame flashing, -1 means forever
		frame.flashDuration = flashDuration;
		-- Show the flashing frame when the fadeOutTime has passed
		frame.showWhenDone = showWhenDone;
		-- Internal timer
		frame.flashTimer = 0;
		-- How long to hold the faded in state
		frame.flashInHoldTime = flashInHoldTime;
		-- How long to hold the faded out state
		frame.flashOutHoldTime = flashOutHoldTime;

		tinsert(FLASHFRAMES, frame);

		frameFlashManager:SetScript("OnUpdate", UIFrameFlash_OnUpdate);
	end
end

local function UIFrameFlashUpdateTimers(syncId, timer, elapsed)
	UIFrameFlashTimers[syncId] = timer + elapsed;
end

-- Called every frame to update flashing frames
function UIFrameFlash_OnUpdate(self, elapsed)
	local frame;
	local index = #FLASHFRAMES;

	-- Update timers for all synced frames
	-- secure so we don't spread taint to other frames
	secureexecuterange(UIFrameFlashTimers, UIFrameFlashUpdateTimers, elapsed);

	while FLASHFRAMES[index] do
		frame = FLASHFRAMES[index];
		frame.flashTimer = frame.flashTimer + elapsed;

		if ( (frame.flashTimer > frame.flashDuration) and frame.flashDuration ~= -1 ) then
			UIFrameFlashStop(frame);
		else
			local flashTime = frame.flashTimer;
			local alpha;

			if (frame.syncId) then
				flashTime = UIFrameFlashTimers[frame.syncId];
			end

			flashTime = flashTime%(frame.fadeInTime+frame.fadeOutTime+(frame.flashInHoldTime or 0)+(frame.flashOutHoldTime or 0));
			if (flashTime < frame.fadeInTime) then
				alpha = flashTime/frame.fadeInTime;
			elseif (flashTime < frame.fadeInTime+(frame.flashInHoldTime or 0)) then
				alpha = 1;
			elseif (flashTime < frame.fadeInTime+(frame.flashInHoldTime or 0)+frame.fadeOutTime) then
				alpha = 1 - ((flashTime - frame.fadeInTime - (frame.flashInHoldTime or 0))/frame.fadeOutTime);
			else
				alpha = 0;
			end

			frame:SetAlpha(alpha);
			frame:Show();
		end

		-- Loop in reverse so that removing frames is safe
		index = index - 1;
	end

	if ( #FLASHFRAMES == 0 ) then
		self:SetScript("OnUpdate", nil);
	end
end

-- Function to see if a frame is already flashing
local function UIFrameFlashContains(frame)
	for i, fadeFrame in ipairs(FLASHFRAMES) do
		if ( fadeFrame == frame ) then
			return true;
		end
	end

	return false;
end

function UIFrameIsFlashing(frame)
	-- secure so we don't spread taint to other frames in FLASHFRAMES
	return securecallfunction(UIFrameFlashContains, frame);
end

-- Function to stop flashing
function UIFrameFlashStop(frame)
	-- secure so we don't spread taint to other frames in FLASHFRAMES
	securecallfunction(tDeleteItem, FLASHFRAMES, frame);
	frame:SetAlpha(1.0);
	frame.flashTimer = nil;
	if (frame.syncId) then
		UIFrameFlashTimerRefCount[frame.syncId] = UIFrameFlashTimerRefCount[frame.syncId]-1;
		if (UIFrameFlashTimerRefCount[frame.syncId] == 0) then
			UIFrameFlashTimers[frame.syncId] = nil;
			UIFrameFlashTimerRefCount[frame.syncId] = nil;
		end
		frame.syncId = nil;
	end
	if ( frame.showWhenDone ) then
		frame:Show();
	else
		frame:Hide();
	end
end

-- Sets a frame parent, but retains old frame strata and frame level
function FrameUtil.SetParentMaintainRenderLayering(frame, parent)
	local origStrata = frame:GetFrameStrata();
	local origFrameLevel = frame:GetFrameLevel();
	local origWindow = frame:GetWindow();

	frame:SetParent(parent);
	frame:SetWindow(origWindow);
	frame:SetFrameStrata(origStrata);
	frame:SetFrameLevel(origFrameLevel);
end

-- Sets a frame to the appropriate top level parent.
function FrameUtil.RegisterForTopLevelParentChanged(frame)
	EventRegistry:RegisterCallback("UI.AlternateTopLevelParentChanged", function (callbackFrame)
		FrameUtil.UpdateTopLevelParent(frame);
	end, frame);
end

-- Sets a frame to the appropriate top level parent.
function FrameUtil.UpdateTopLevelParent(frame)
	local oldParent = frame:GetParent();
	local newParent = GetAppropriateTopLevelParent();
	if newParent and newParent ~= oldParent then
		FrameUtil.SetParentMaintainRenderLayering(frame, newParent);
	end
end

-- AnimTransitionMixin - A configurable mixin for animated transitions when showing and hiding.
-- Alpha and/or scale could be added in the future if needed.

-- Mixes in and initializes the AnimTransitionMixin to a frame to give it animated show/hide capabilities.
-- config: see DEFAULT_ANIM_TRANSITION_CONFIG for parameters.
function FrameUtil.InitFrameAnimTransition(frame, config)
	Mixin(frame, AnimTransitionMixin);
	frame:InitAnimTransition(config);
end

AnimTransitionMixinTransitionType = {
	SlideLeft = 1,
	SlideRight = 2,
	SlideTop = 3,
	SlideBottom = 4,
};

AnimTransitionMixin = {};

local DEFAULT_ANIM_TRANSITION_CONFIG = {
	distanceX = nil, -- If nil, uses frame width
	distanceY = nil, -- If nil, uses frame height
	translationType = nil, -- Value from AnimTransitionMixinTransitionType enum
	duration = 0.3, -- Animation duration in seconds
	easingFunction = nil, -- Easing function from EasingUtil
	hideOnAnimOut = false, -- Hide the frame when out animation completes
	onAnimInFinish = nil, -- Callback when in animation finishes
	onAnimOutFinish = nil, -- Callback when out animation finishes
};

-- Initialize the animation configuration for this instance
-- config: A table with optional properties matching DEFAULT_ANIM_TRANSITION_CONFIG
function AnimTransitionMixin:InitAnimTransition(config)
	config = config or {};

	local defaultConfig = CopyTable(DEFAULT_ANIM_TRANSITION_CONFIG);
	self.animTransitionConfig = Mixin(defaultConfig, config);
end

function AnimTransitionMixin:StartAnimIn()
	if not self.animTransitionConfig then
		error("AnimTransitionMixin: Must call InitAnimTransition before StartAnimIn");
		return;
	end

	self:StartAnimTransition(false);
end

function AnimTransitionMixin:StartAnimOut()
	if not self.animTransitionConfig then
		error("AnimTransitionMixin: Must call InitAnimTransition before StartAnimOut");
		return;
	end

	self:StartAnimTransition(true);
end

function AnimTransitionMixin:CancelAnimTransition()
	if self.animTransitionCancelFunc then
		self.animTransitionCancelFunc();
		self.animTransitionCancelFunc = nil;
	end
end

-- Only meant to be used internally. Call StartAnimIn or StartAnimOut instead.
function AnimTransitionMixin:StartAnimTransition(isOut)
	self:CancelAnimTransition();

	local config = self.animTransitionConfig;

	if not isOut then
		self:Show();
	end

	local distanceX, distanceY = self:GetTranslationDeltas(config.translationType, isOut);

	local needsClampRestore = false;
	if distanceX ~= 0 or distanceY ~= 0 then
		if self:IsClampedToScreen() then
			needsClampRestore = true;
			self:SetClampedToScreen(false);
		end

		-- Set starting state for "in" animation (reverse of the final state)
		if not isOut then
			self:AdjustPointsOffset(-distanceX, -distanceY);
		end
	end

	local variationCallback = ScriptAnimationUtil.GenerateEasedVariationCallback(config.easingFunction, distanceX, distanceY);

	local function OnAnimFinish()
		if isOut and config.hideOnAnimOut then
			self:Hide();
		end

		if needsClampRestore then
			self:SetClampedToScreen(true);
		end

		if isOut then
			if distanceX ~= 0 or distanceY ~= 0 then
				self:AdjustPointsOffset(-distanceX, -distanceY);
			end
		end

		self.animTransitionCancelFunc = nil;

		local callback = isOut and config.onAnimOutFinish or config.onAnimInFinish;
		if callback then
			callback(self);
		end
	end

	self.animTransitionCancelFunc = ScriptAnimationUtil.StartScriptAnimation(self, variationCallback, config.duration, OnAnimFinish);
end

function AnimTransitionMixin:GetTranslationDeltas(translationType, isOut)
	if translationType == AnimTransitionMixinTransitionType.SlideLeft then
		local width = self.animTransitionConfig.distanceX or self:GetWidth();
		return isOut and -width or width, 0;
	elseif translationType == AnimTransitionMixinTransitionType.SlideRight then
		local width = self.animTransitionConfig.distanceX or self:GetWidth();
		return isOut and width or -width, 0;
	elseif translationType == AnimTransitionMixinTransitionType.SlideTop then
		local height = self.animTransitionConfig.distanceY or self:GetHeight();
		return 0, isOut and height or -height;
	elseif translationType == AnimTransitionMixinTransitionType.SlideBottom then
		local height = self.animTransitionConfig.distanceY or self:GetHeight();
		return 0, isOut and -height or height;
	end

	return 0, 0;
end
]==], "fill" },
{ "Interface/AddOns/Blizzard_SharedXML/Shared/Scroll/ScrollUtil.lua", [==[
local function ContainsCursor(frame, cx, cy)
	return cy <= frame:GetTop() and cy >= frame:GetBottom()
		and cx >= frame:GetLeft() and cx <= frame:GetRight();
end

local function ContainsCursorVertically(frame, cy)
	return cy <= frame:GetTop() and cy >= frame:GetBottom();
end

ScrollUtil = {};

-- For public addons to access frames post-acquire, post-initialization and post-release. It can be correct
-- to use both AddInitializedFrameCallback and AddAcquiredFrameCallback depending on the modifications
-- being made.

-- Assigns a callback to be invoked every time a frame is initialized. Initialization occurs after
-- every frame has been anchored and a layout pass performed, which is necessary if the frame's initializer
-- needs to ask for information about it's size to inform layout decisions within itself.
-- For convenience, you can leverage the 'iterateExisting' argument to immediately invoke the callback on any existing frames.
function ScrollUtil.AddInitializedFrameCallback(scrollBox, callback, owner, iterateExisting)
	if iterateExisting then
		scrollBox:ForEachFrame(callback);
	end

	local function OnInitialized(o, frame, elementData)
		callback(o, frame, elementData);
	end
	scrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnInitializedFrame, OnInitialized, owner);
end

-- Assigns a callback to be invoked every time a frame is acquired. This is suitable if you need to perform
-- modifications to the frame prior to the initializer being called, or more likely if you're trying to make
-- one-time modifications if it's the first time the frame has ever been displayed in the ScrollBox (see 'new').
function ScrollUtil.AddAcquiredFrameCallback(scrollBox, callback, owner, iterateExisting)
	if iterateExisting then
		scrollBox:ForEachFrame(callback);
	end

	local function OnAcquired(o, frame, elementData, new)
		callback(o, frame, elementData, new);
	end
	scrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnAcquiredFrame, OnAcquired, owner);
end

-- Useful for being notified when a frame has been released and to remove any behavior
-- if you've opted into using a single template type for frames with varied behavior.
function ScrollUtil.AddReleasedFrameCallback(scrollBox, callback, owner)
	local function OnReleased(o, frame, elementData)
		callback(o, frame, elementData);
	end
	scrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnReleasedFrame, OnReleased, owner);
end

local function RegisterWithScrollBox(scrollBox, scrollBar)
	local onScrollBoxScroll = function(o, scrollPercentage, visibleExtentPercentage, panExtentPercentage)
		scrollBar:SetScrollPercentage(scrollPercentage, ScrollBoxConstants.NoScrollInterpolation);
		scrollBar:SetVisibleExtentPercentage(visibleExtentPercentage);
		scrollBar:SetPanExtentPercentage(panExtentPercentage);
	end;
	scrollBox:RegisterCallback(BaseScrollBoxEvents.OnScroll, onScrollBoxScroll, scrollBar);

	local onSizeChanged = function(o, width, height, visibleExtentPercentage)
		scrollBar:SetVisibleExtentPercentage(visibleExtentPercentage);
	end;
	scrollBox:RegisterCallback(BaseScrollBoxEvents.OnSizeChanged, onSizeChanged, scrollBar);

	local onScrollBoxAllowScroll = function(o, allowScroll)
		scrollBar:SetScrollAllowed(allowScroll);
	end;
	scrollBox:RegisterCallback(BaseScrollBoxEvents.OnAllowScrollChanged, onScrollBoxAllowScroll, scrollBar);
end

local function RegisterWithScrollBar(scrollBox, scrollBar)
	local onScrollBarScroll = function(o, scrollPercentage)
		scrollBox:SetScrollPercentage(scrollPercentage, ScrollBoxConstants.NoScrollInterpolation);
	end;
	scrollBar:RegisterCallback(BaseScrollBoxEvents.OnScroll, onScrollBarScroll, scrollBox);

	local onScrollBarAllowScroll = function(o, allowScroll)
		scrollBox:SetScrollAllowed(allowScroll);
	end;

	scrollBar:RegisterCallback(BaseScrollBoxEvents.OnAllowScrollChanged, onScrollBarAllowScroll, scrollBox);
end

local function EnsureScrollBoxRegistration(scrollBox, scrollBar)
	if scrollBox.registeredScrollBar and scrollBox.registeredScrollBar ~= scrollBar then
		error("ScrollUtil.RegisterScrollBoxWithScrollBar expected a 1:1 pairing, but this ScrollBox is already registered with another ScrollBar.");
	end

	if scrollBox.registeredScrollBar == scrollBar then
		return;
	end

	RegisterWithScrollBox(scrollBox, scrollBar);
	scrollBox.registeredScrollBar = scrollBar;
end

local function EnsureScrollBarRegistration(scrollBox, scrollBar)
	if scrollBar.registeredScrollBox and scrollBar.registeredScrollBox ~= scrollBox then
		error("ScrollUtil.RegisterScrollBoxWithScrollBar expected a 1:1 pairing, but this ScrollBar is already registered with another ScrollBox.");
	end

	if scrollBar.registeredScrollBox == scrollBox then
		return;
	end

	RegisterWithScrollBar(scrollBox, scrollBar);
	scrollBar.registeredScrollBox = scrollBox;
end

local function ApplyInterpolationCompatibility(scrollBox, scrollBar)
	if not scrollBar:CanInterpolateScroll() or not scrollBox:CanInterpolateScroll() then
		scrollBar:SetInterpolateScroll(false);
		scrollBox:SetInterpolateScroll(false);
	end
end

local function BindScrollBoxWithScrollBar(scrollBox, scrollBar)
	EnsureScrollBoxRegistration(scrollBox, scrollBar);
	EnsureScrollBarRegistration(scrollBox, scrollBar);
	ApplyInterpolationCompatibility(scrollBox, scrollBar);
end

local function InitializeScrollBar(scrollBox, scrollBar)
	scrollBar:Init(scrollBox:GetVisibleExtentPercentage(), scrollBox:CalculatePanExtentPercentage());
end

local function InitScrollBoxWithScrollBarInternal(scrollBox, scrollBar, scrollBoxView)
	BindScrollBoxWithScrollBar(scrollBox, scrollBar);
	scrollBox:Init(scrollBoxView);
	InitializeScrollBar(scrollBox, scrollBar);
end

-- ScrollBoxList variant intended for the majority of registration and initialization cases.
function ScrollUtil.InitScrollBoxListWithScrollBar(scrollBox, scrollBar, scrollBoxView)
	InitScrollBoxWithScrollBarInternal(scrollBox, scrollBar, scrollBoxView);
end

-- ScrollBox variant intended for the majority of registration and initialization cases.
-- Currently implemented identically to InitScrollBoxListWithScrollBar but allows for
-- changes to be made easier without public deprecation problems.
function ScrollUtil.InitScrollBoxWithScrollBar(scrollBox, scrollBar, scrollBoxView)
	InitScrollBoxWithScrollBarInternal(scrollBox, scrollBar, scrollBoxView);
end

-- Rarely used in cases where the ScrollBox was previously initialized.
function ScrollUtil.RegisterScrollBoxWithScrollBar(scrollBox, scrollBar)
	BindScrollBoxWithScrollBar(scrollBox, scrollBar);
end

-- Rarely used in cases where a ScrollBox was previously initialized.
function ScrollUtil.InitScrollBar(scrollBox, scrollBar)
	EnsureScrollBarRegistration(scrollBox, scrollBar);
	InitializeScrollBar(scrollBox, scrollBar);
end

local function ConvertScrollPercentage(messageFrame, scrollPercentage)
	if messageFrame:GetInsertMode() == SCROLLING_MESSAGE_FRAME_INSERT_MODE_TOP then
		return scrollPercentage;
	end
	return 1.0 - scrollPercentage;
end

function ScrollUtil.InitScrollingMessageFrameWithScrollBar(messageFrame, scrollBar, noMouseWheel)
	-- Prevent message frame outbound messages from interferring with scroll bar while a drag or hold
	-- is in progress.
	scrollBar:EnableInternalPriority();

	-- Require snapping so that any scrollbar position changes cannot occur without a corresponding
	-- SMF offset change.
	scrollBar:EnableSnapToInterval();

	messageFrame:AddOnDisplayRefreshedCallback(function(messageFrame)
		local maxScrollRange = messageFrame:GetMaxScrollRange();
		local scrollPercentage = 0;
		local panExtentPercentage = 0;
		if maxScrollRange > 0 then
			scrollPercentage = messageFrame:GetScrollOffset() / maxScrollRange;
			panExtentPercentage = 1 / maxScrollRange;
		end

		scrollPercentage = ConvertScrollPercentage(messageFrame, scrollPercentage);
		scrollBar:SetScrollPercentage(scrollPercentage, ScrollBoxConstants.NoScrollInterpolation);

		local visibleExtentPercentage = 0;
		local messages = messageFrame:GetNumMessages();
		if messages > 1 then
			visibleExtentPercentage = 1 / messages;
		end

		scrollBar:SetVisibleExtentPercentage(visibleExtentPercentage);
		scrollBar:SetPanExtentPercentage(panExtentPercentage);
	end);

	if not noMouseWheel then
		local function onMouseWheel(scrollFrame, value)
			value = NegateIf(value, scrollFrame:GetInsertMode() == SCROLLING_MESSAGE_FRAME_INSERT_MODE_TOP);
			messageFrame:ScrollByAmount(value * 3);
		end
		messageFrame:EnableMouseWheel(true);
		messageFrame:SetScript("OnMouseWheel", onMouseWheel);
	end

	local onScrollBarScroll = function(o, scrollPercentage)
		scrollPercentage = ConvertScrollPercentage(messageFrame, scrollPercentage);
		local scrollOffset = math.floor((scrollPercentage * messageFrame:GetMaxScrollRange()) + .0001);
		messageFrame:SetScrollOffset(scrollOffset);
	end;
	scrollBar:RegisterCallback(BaseScrollBoxEvents.OnScroll, onScrollBarScroll, messageFrame);
end

-- Compatible with "ScrollFrameTemplate"
function ScrollUtil.InitScrollFrameWithScrollBar(scrollFrame, scrollBar)
	local onVerticalScroll = function(scrollFrame, offset)
		local verticalScrollRange = scrollFrame:GetVerticalScrollRange();
		local scrollPercentage = 0;
		if verticalScrollRange > 0 then
			scrollPercentage = offset / verticalScrollRange;
		end
		scrollBar:SetScrollPercentage(scrollPercentage, ScrollBoxConstants.NoScrollInterpolation);
	end

	scrollFrame:SetScript("OnVerticalScroll", onVerticalScroll);
	
	scrollFrame.GetPanExtent = function(self)
		return self.panExtent;
	end

	scrollFrame.SetPanExtent = function(self, panExtent)
		self.panExtent = panExtent;
	end
	
	-- 30 is used in the absence of accurate individual element extents.
	-- Anything larger will require multiple scrolls of the mouse, but shouldn't 
	-- be too much friction to be annoying.
	scrollFrame:SetPanExtent(30);

	local onScrollRangeChanged = function(scrollFrame, hScrollRange, vScrollRange)
		onVerticalScroll(scrollFrame, scrollFrame:GetVerticalScroll());

		local visibleExtentPercentage = 0;
		local height = scrollFrame:GetHeight();
		if height > 0 then
			visibleExtentPercentage = height / (vScrollRange + height);
		end

		scrollBar:SetVisibleExtentPercentage(visibleExtentPercentage);

		local panExtentPercentage = 0;
		local verticalScrollRange = scrollFrame:GetVerticalScrollRange();
		if verticalScrollRange > 0 then
			panExtentPercentage = Saturate(scrollFrame:GetPanExtent() / verticalScrollRange);
		end
		scrollBar:SetPanExtentPercentage(panExtentPercentage);
	end;

	scrollFrame:SetScript("OnScrollRangeChanged", onScrollRangeChanged);

	local onMouseWheel = function(scrollFrame, value)
		scrollBar:ScrollStepInDirection(-value);
	end

	scrollFrame:SetScript("OnMouseWheel", onMouseWheel);

	local onScrollBarScroll = function(o, scrollPercentage)
		local scroll = scrollPercentage * scrollFrame:GetVerticalScrollRange();
		scrollFrame:SetVerticalScroll(scroll);
	end;
	scrollBar:RegisterCallback(BaseScrollBoxEvents.OnScroll, onScrollBarScroll, scrollFrame);
end

function ScrollUtil.EnableSnapToInterval(scrollBox, scrollBar)
	scrollBox:EnableSnapToInterval();
	scrollBar:EnableSnapToInterval();
end

-- Utility for managing the visibility of a ScrollBar and reanchoring of the
-- ScrollBox as the visibility changes.
ManagedScrollBarVisibilityBehaviorMixin = CreateFromMixins(CallbackRegistryMixin);

ManagedScrollBarVisibilityBehaviorMixin:GenerateCallbackEvents(
	{
		"OnVisibilityChanged",
	}
);

function ManagedScrollBarVisibilityBehaviorMixin:Init(scrollBox, scrollBar, scrollBoxAnchorsWithBar, scrollBoxAnchorsWithoutBar)
	CallbackRegistryMixin.OnLoad(self);

	self.scrollBox = scrollBox;
	self.scrollBar = scrollBar;

	if scrollBoxAnchorsWithBar and scrollBoxAnchorsWithoutBar then
		self.scrollBoxAnchorsWithBar = scrollBoxAnchorsWithBar;
		self.scrollBoxAnchorsWithoutBar = scrollBoxAnchorsWithoutBar;
	end

	scrollBox:RegisterCallback(BaseScrollBoxEvents.OnLayout, self.EvaluateVisibility, self);

	local onSizeChanged = function(o, width, height, visibleExtentPercentage)
		self:EvaluateVisibility();
	end;
	scrollBox:RegisterCallback(BaseScrollBoxEvents.OnSizeChanged, onSizeChanged, scrollBar);

	local force = true;
	self:EvaluateVisibility(force);
end

function ManagedScrollBarVisibilityBehaviorMixin:GetScrollBox()
	return self.scrollBox;
end

function ManagedScrollBarVisibilityBehaviorMixin:GetScrollBar()
	return self.scrollBar;
end

function ManagedScrollBarVisibilityBehaviorMixin:EvaluateVisibility(force)
	local visible = self:GetScrollBox():HasScrollableExtent();
	if not force and visible == self:GetScrollBar():IsShown() then
		return;
	end

	self:GetScrollBar():SetShown(visible);

	if self.scrollBoxAnchorsWithBar and self.scrollBoxAnchorsWithoutBar then
		local anchors = visible and self.scrollBoxAnchorsWithBar or self.scrollBoxAnchorsWithoutBar;
		if self.appliedAnchors == anchors then
			return;
		end
		self.appliedAnchors = anchors;

		local scrollBox = self:GetScrollBox();
		scrollBox:ClearAllPoints();

		-- Issue here to resolve:
		-- This will invalidate the ScrollBox and scroll target rects, preventing layout calculations from
		-- being correct in grid view. The incorrect calculations are overwritten by doing a full update
		-- in the size changed handler (see OnScrollTargetSizeChanged in ScrollBox.lua).
		local clearAllPoints = false;
		for index, anchor in ipairs(anchors) do
			anchor:SetPoint(scrollBox, clearAllPoints);
		end
	end

	self:TriggerEvent(ManagedScrollBarVisibilityBehaviorMixin.Event.OnVisibilityChanged, visible);
end

function ScrollUtil.AddManagedScrollBarVisibilityBehavior(scrollBox, scrollBar, scrollBoxAnchorsWithBar, scrollBoxAnchorsWithoutBar)
	local behavior = CreateFromMixins(ManagedScrollBarVisibilityBehaviorMixin);
	behavior:Init(scrollBox, scrollBar, scrollBoxAnchorsWithBar, scrollBoxAnchorsWithoutBar);
	return behavior;
end

SelectionBehaviorMixin = CreateFromMixins(CallbackRegistryMixin);

SelectionBehaviorFlags = FlagsUtil.MakeFlags("Deselectable", "Intrusive", "MultiSelect");

SelectionBehaviorMixin:GenerateCallbackEvents(
	{
		"OnSelectionChanged",
	}
);

function SelectionBehaviorMixin.IsIntrusiveSelected(frame)
	if frame then
		local elementData = nil;
		if frame.GetElementData then
			elementData = frame:GetElementData();
		end
		return SelectionBehaviorMixin.IsElementDataIntrusiveSelected(elementData);
	end
	return false;
end

-- Intrusive accessors
function SelectionBehaviorMixin.IsElementDataIntrusiveSelected(elementData)
	if elementData then
		return not not elementData.selected;
	end
	return false;
end

-- Extrusive accessors (default)
function SelectionBehaviorMixin:IsSelected(frame)
	if frame then
		return self:IsElementDataSelected(frame:GetElementData());
	end
	return false;
end

function SelectionBehaviorMixin:IsElementDataSelected(elementData)
	if elementData then
		return (self.selections and self.selections[elementData] == true) or (not not elementData.selected);
	end
	return false;
end

-- "..." are SelectionBehaviorFlags
function SelectionBehaviorMixin:Init(scrollBox, ...)
	CallbackRegistryMixin.OnLoad(self);

	self.scrollBox = scrollBox;
	self.selectionFlags = CreateFromMixins(FlagsMixin);
	self.selectionFlags:OnLoad();

	self:SetSelectionFlags(...);

	if not self.selectionFlags:IsSet(SelectionBehaviorFlags.Intrusive) then
		self.selections = {};
	end

	scrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnDataProviderReassigned, self.OnScrollBoxDataProviderReassigned, self);
end

function SelectionBehaviorMixin:OnScrollBoxDataProviderReassigned()
	-- Important to clear references to previous data provider elements to prevent a memory leak.
	-- ClearSelections does not work here because the data provider is already reassigned and GetSelectedElementData returns an empty list.
	self.selections = {};
end

function SelectionBehaviorMixin:SetSelectionFlags(...)
	for index = 1, select("#", ...) do
		self.selectionFlags:Set(select(index, ...));
	end
end

function SelectionBehaviorMixin:HasSelection()
	return #self:GetSelectedElementData() > 0;
end

function SelectionBehaviorMixin:GetFirstSelectedElementData()
	local selected = self:GetSelectedElementData();
	return selected[1];
end

function SelectionBehaviorMixin:GetSelectedElementData()
	local selected = {};
	if self.scrollBox:HasDataProvider() then
		for index, elementData in self.scrollBox:EnumerateDataProviderEntireRange() do
			if self:IsElementDataSelected(elementData) then
				table.insert(selected, elementData);
			end
		end
	end
	return selected;
end

function SelectionBehaviorMixin:IsFlagSet(flag)
	return self.selectionFlags:IsSet(flag);
end

function SelectionBehaviorMixin:DeselectByPredicate(predicate)
	local deselected = {};
	if self.scrollBox:HasDataProvider() then
		for index, elementData in self.scrollBox:EnumerateDataProviderEntireRange() do
			if predicate(elementData) then
				self:SetElementDataSelected_Internal(elementData, false);
				table.insert(deselected, elementData);
			end
		end
	end
	return deselected;
end

function SelectionBehaviorMixin:DeselectSelectedElements()
	return self:DeselectByPredicate(function(elementData)
		return self:IsElementDataSelected(elementData);
	end);
end

function SelectionBehaviorMixin:ClearSelections()
	local deselected = self:DeselectSelectedElements();
	for index, data in ipairs(deselected) do
		self:TriggerEvent(SelectionBehaviorMixin.Event.OnSelectionChanged, data, false);
	end
end

function SelectionBehaviorMixin:ToggleSelectElementData(elementData)
	local oldSelected = self:IsElementDataSelected(elementData);
	if oldSelected and not (self:IsFlagSet(SelectionBehaviorFlags.Deselectable) or self:IsFlagSet(SelectionBehaviorFlags.MultiSelect)) then
		return;
	end

	local newSelected = not oldSelected;
	self:SetElementDataSelected_Internal(elementData, newSelected);
	return newSelected;
end

function SelectionBehaviorMixin:SelectFirstElementData(predicate)
	-- Select the first element which satisfies the predicate
	for index, elementData in self.scrollBox:EnumerateDataProviderEntireRange() do
		if not predicate or predicate(elementData) then
			self:SelectElementData(elementData);
			return;
		end
	end
end

function SelectionBehaviorMixin:SelectLastElementData(predicate)
	-- Select the last element which satisfies the predicate
	for index, elementData in self.scrollBox:ReverseEnumerateDataProviderEntireRange() do
		if not predicate or predicate(elementData) then
			self:SelectElementData(elementData);
			return;
		end
	end
end

function SelectionBehaviorMixin:SelectNextElementData(predicate)
	return self:SelectOffsetElementData(1, predicate);
end

function SelectionBehaviorMixin:SelectPreviousElementData(predicate)
	return self:SelectOffsetElementData(-1, predicate);
end

function SelectionBehaviorMixin:IsFirstElementDataSelected()
	local dataProvider = self.scrollBox:GetDataProvider();
	if not dataProvider then
		return false;
	end
	local firstElementData = dataProvider:Find(1);
	if not firstElementData then
		return false;
	end
	return self:IsElementDataSelected(firstElementData);
end

function SelectionBehaviorMixin:IsLastElementDataSelected()
	local dataProvider = self.scrollBox:GetDataProvider();
	if not dataProvider then
		return false;
	end
	local lastElementData = dataProvider:Find(dataProvider:GetSize());
	if not lastElementData then
		return false;
	end
	return self:IsElementDataSelected(lastElementData);
end

function SelectionBehaviorMixin:SelectOffsetElementData(offset, predicate)
	local dataProvider = self.scrollBox:GetDataProvider();
	if dataProvider then
		local currentElementData = self:GetFirstSelectedElementData();
		if currentElementData == nil then
			-- Cannot do a relative selection without at least one selection.
			error("Attempted to select an adjacent element without an existing selection.")
		end

		local currentIndex = dataProvider:FindIndex(currentElementData);
		local offsetIndex = currentIndex + offset;
		local searchOffset = offset > 0 and 1 or -1;

		-- Find the first element data which satisfies the predicate
		-- Starting at the current offsetIndex and moving in the direction of the offset
		local offsetElementData = dataProvider:Find(offsetIndex);
		while offsetElementData do
			if not predicate or predicate(offsetElementData) then
				self:SelectElementData(offsetElementData);
				return offsetElementData, offsetIndex;
			end

			offsetIndex = offsetIndex + searchOffset;
			offsetElementData = dataProvider:Find(offsetIndex);
		end
	end
end

local function SecureSelectElementData(behavior, elementData)
	behavior:SetElementDataSelected_Internal(elementData, true);
end

function SelectionBehaviorMixin:SelectElementData(elementData)
	securecallfunction(SecureSelectElementData, self, elementData);
end

local function SecureDeselectElementData(behavior, elementData)
	behavior:SetElementDataSelected_Internal(elementData, false);
end

function SelectionBehaviorMixin:DeselectElementData(elementData)
	securecallfunction(SecureDeselectElementData, self, elementData);
end

function SelectionBehaviorMixin:SelectElementDataByPredicate(predicate)
	local elementData = self.scrollBox:FindElementDataByPredicate(predicate);
	if elementData then
		self:SelectElementData(elementData);
	end
	return elementData;
end

function SelectionBehaviorMixin:SetElementDataSelected_Internal(elementData, newSelected)
	local deselected = nil;
	if newSelected then
		if not self.selectionFlags:IsSet(SelectionBehaviorFlags.MultiSelect) then
			deselected = self:DeselectByPredicate(function(data)
				return data ~= elementData and self:IsElementDataSelected(data);
			end);
		end
	end

	local changed = self:IsElementDataSelected(elementData) ~= newSelected;
	if self.selectionFlags:IsSet(SelectionBehaviorFlags.Intrusive) then
		elementData.selected = newSelected;
	else
		self.selections[elementData] = newSelected or nil;
	end

	if deselected then
		for index, data in ipairs(deselected) do
			self:TriggerEvent(SelectionBehaviorMixin.Event.OnSelectionChanged, data, false);
		end
	end

	if changed then
		self:TriggerEvent(SelectionBehaviorMixin.Event.OnSelectionChanged, elementData, newSelected);
	end
end

function SelectionBehaviorMixin:Select(frame)
	return self:SelectElementData(frame:GetElementData());
end

function SelectionBehaviorMixin:Deselect(frame)
	return self:DeselectElementData(frame:GetElementData());
end

function SelectionBehaviorMixin:ToggleSelect(frame)
	return self:ToggleSelectElementData(frame:GetElementData());
end

function ScrollUtil.AddSelectionBehavior(scrollBox, ...)
	local behavior = CreateFromMixins(SelectionBehaviorMixin);
	behavior:Init(scrollBox, ...);
	return behavior;
end

DragIntersectionArea =
{
	Below = 1,
	Above = 2,
	Inside = 3,
};

ScrollBoxDragBehavior = {};

-- Returns a cursor y relative to the bottom of the frame, and the height of the frame accounting for insets.
local function GetRelativeCursorRange(frame, cy, dragBehavior)
	local insetBottom, insetTop = dragBehavior:GetCursorHitInsets();
	local bottom = frame:GetBottom() + insetBottom;
	local height = frame:GetHeight() - (insetBottom + insetTop);
	local relativeCursorY = cy - bottom;
	return relativeCursorY, height;
end

local function GetAreaOfRelativeCursor(dragBehavior, relativeCursorY, height, frame)
	local destinationData = {};
	local parentFrame = dragBehavior.childToParent[frame];
	if parentFrame then
		destinationData.parentElementData = parentFrame:GetElementData();
	end

	local contextData = {
		sourceData = dragBehavior.sourceData,
		destinationData = destinationData,
	}

	local elementData = frame:GetElementData();
	local areaMargin = dragBehavior:GetAreaIntersectMargin(elementData, sourceElementData, contextData);
	if relativeCursorY < areaMargin then
		return DragIntersectionArea.Below;
	elseif relativeCursorY + areaMargin > height then
		return DragIntersectionArea.Above;
	end
	return DragIntersectionArea.Inside;
end

function ScrollBoxDragBehavior:Init(scrollBox)
	scrollBox.dragBehavior = self;
	
	self.dragging = false;
	self.dragEnabled = true;
	self.candidate = {};
	self.lastCandidate = {};
	self.scrollBox = scrollBox;
	self.delegate = scrollBox.DragDelegate;
	self.delegate.pools = CreateFramePoolCollection();
	self.childToParent = {};

	self.dropPreviewFactory = function(template)
		local frame = self:AcquireFromPool(template);
		self.dropPreview = frame;

		frame:Show();
		frame:ClearAllPoints();
		frame:SetParent(scrollBox);
		frame:SetFrameStrata("DIALOG");
		return frame;
	end
end

function ScrollBoxDragBehavior:RebuildOnDrop()
	local hasDraggableChildren = (self.getChildrenFrames ~= nil) and (self.getChildrenElementData ~= nil);
	return hasDraggableChildren;
end

function ScrollBoxDragBehavior:ClearCandidate()
	wipe(self.candidate);
end

function ScrollBoxDragBehavior:GetDragging()
	return self.dragging;
end

function ScrollBoxDragBehavior:SetDragging(dragging)
	self.dragging = dragging;
end

function ScrollBoxDragBehavior:SetDragEnabled(dragEnabled)
	self.dragEnabled = dragEnabled;
end

function ScrollBoxDragBehavior:IsDragEnabled()
	return self.dragEnabled;
end

-- areaMargin can be a number or function:
-- areaMargin(elementData, sourceElementData, contextData)
function ScrollBoxDragBehavior:SetAreaIntersectMargin(areaMargin)
	if type(margin) == "number" then
		self.areaMargin = math.max(areaMargin, 0);
	else
		self.areaMargin = areaMargin;
	end
end

function ScrollBoxDragBehavior:GetAreaIntersectMargin(elementData, sourceElementData, contextData)
	if not self.areaMargin then
		return 5;
	end

	if type(self.areaMargin) == "number" then
		return self.areaMargin;
	end

	return self.areaMargin(elementData, sourceElementData, contextData);
end

function ScrollBoxDragBehavior:GetNotifyDragStart()
	return self.notifyDragStart;
end

function ScrollBoxDragBehavior:SetNotifyDragStart(notifyDragStart)
	self.notifyDragStart = notifyDragStart;
end

--[[
dragPredicate: function(frame, elementData)
]]
function ScrollBoxDragBehavior:GetDragPredicate()
	return self.dragPredicate;
end

function ScrollBoxDragBehavior:SetDragPredicate(dragPredicate)
	self.dragPredicate = dragPredicate;
end

function ScrollBoxDragBehavior:GetDragRelativeToCursor()
	return self.dragRelativeToCursor;
end

function ScrollBoxDragBehavior:SetDragRelativeToCursor(dragRelativeToCursor)
	self.dragRelativeToCursor = dragRelativeToCursor;
end

function ScrollBoxDragBehavior:SetNotifyDropCandidates(notifyDropCandidates)
	self.notifyDropCandidates = notifyDropCandidates;
end

function ScrollBoxDragBehavior:GetNotifyDropCandidates()
	return self.notifyDropCandidates;
end

function ScrollBoxDragBehavior:SetNotifyDragReceived(dragReceived)
	self.notifyDragReceived = dragReceived;
end

function ScrollBoxDragBehavior:GetNotifyDragReceived()
	return self.notifyDragReceived;
end

--[[
See ScrollUtil.GenerateCursorFactory for example.
cursorFactory: function(elementData)
]]
function ScrollBoxDragBehavior:GetCursorFactory()
	if not self.cursorFactory then
		self.cursorFactory = ScrollUtil.GenerateCursorFactory(self.scrollBox);
	end
	return self.cursorFactory;
end

function ScrollBoxDragBehavior:SetCursorFactory(cursorFactory)
	self.cursorFactory = cursorFactory;
end

--[[
dropLeave: function(candidate)
]]
function ScrollBoxDragBehavior:GetDropLeave()
	return self.dropLeave;
end

function ScrollBoxDragBehavior:SetDropLeave(dropLeave)
	self.dropLeave = dropLeave;
end

--[[
dropEnter: function(factory, candidate)
]]
function ScrollBoxDragBehavior:GetDropEnter()
	return self.dropEnter;
end

function ScrollBoxDragBehavior:SetDropEnter(dropEnter)
	self.dropEnter = dropEnter;
end

--[[
dropPredicate = function(sourceElementData, contextData)
]]
function ScrollBoxDragBehavior:GetDropPredicate()
	return self.dropPredicate;
end

function ScrollBoxDragBehavior:SetDropPredicate(dropPredicate)
	self.dropPredicate = dropPredicate;
end

--[[
postDrop = function(contextData)
]]
function ScrollBoxDragBehavior:GetPostDrop()
	return self.postDrop;
end

function ScrollBoxDragBehavior:SetPostDrop(postDrop)
	self.postDrop = postDrop;
end

--[[
funalizeDrop = function(contextData)
]]
function ScrollBoxDragBehavior:GetFinalizeDrop()
	return self.finalizeDrop;
end

function ScrollBoxDragBehavior:SetFinalizeDrop(finalizeDrop)
	self.finalizeDrop = finalizeDrop;
end

--[[
getChildrenFrames = function(frame)
]]
function ScrollBoxDragBehavior:GetChildrenFrames()
	return self.getChildrenFrames;
end

function ScrollBoxDragBehavior:SetGetChildrenFrames(getChildrenFrames)
	self.getChildrenFrames = getChildrenFrames;
end

--[[
getChildrenElementData = function(elementData)
]]
function ScrollBoxDragBehavior:GetChildrenElementData()
	return self.getChildrenElementData;
end

function ScrollBoxDragBehavior:SetGetChildrenElementData(getChildrenElementData)
	self.getChildrenElementData = getChildrenElementData;
end

function ScrollBoxDragBehavior:GetChildrenElementDataTbl(parentElementData)
	return self.getChildrenElementData and self.getChildrenElementData(parentElementData) or nil;
end

function ScrollBoxDragBehavior:SetReorderable(reorderable)
	self.reorderable = reorderable;
end

function ScrollBoxDragBehavior:GetReorderable()
	return self.reorderable;
end

function ScrollBoxDragBehavior:GetCursorHitInsets()
	local cursorHitInsets = self.cursorHitInsets;
	if not cursorHitInsets then
		return 0, 0;
	end
	
	local bottom = cursorHitInsets.bottom or 0;
	local top = cursorHitInsets.top or 0;
	return bottom, top;
end

function ScrollBoxDragBehavior:SetCursorHitInsets(bottom, top)
	self.cursorHitInsets = {bottom = bottom, top = top};
end

function ScrollBoxDragBehavior:ScrollBoxContainsCursor(cx, cy)
	return ContainsCursor(self.scrollBox, cx, cy);
end

function ScrollBoxDragBehavior:ReleaseToPool(frame)
	self.delegate.pools:Release(frame);
end

function ScrollBoxDragBehavior:AcquireFromPool(template)
	local templateInfo = C_XMLUtil.GetTemplateInfo(template);
	local cursorParent = FrameUtil.GetRootParent(self.scrollBox);
	local pool = self.delegate.pools:GetOrCreatePool(templateInfo.type, cursorParent, template);
	return pool:Acquire();
end

function ScrollBoxDragBehavior:AbortDrag()
	self.delegate:AbortDrag();
end

function ScrollBoxDragBehavior:NotifyStateInternal(frame, dragging)
	if frame:GetElementData() == self.sourceData.elementData then
		local notifyDragStart = self:GetNotifyDragStart();
		if notifyDragStart then
			notifyDragStart(frame, dragging);
		end	
	else
		local notifyDropCandidates = self:GetNotifyDropCandidates();
		if notifyDropCandidates then
			notifyDropCandidates(frame, dragging, self.sourceData.elementData);
		end
	end
end

function ScrollBoxDragBehavior:NotifyState(frame, dragging)
	self:NotifyStateInternal(frame, dragging);

	local getChildrenFrames = self:GetChildrenFrames();
	local childrenFrames = getChildrenFrames and getChildrenFrames(frame);
	if childrenFrames then
		for index, childFrame in ipairs(childrenFrames) do
			self:NotifyStateInternal(childFrame, dragging);
		end
	end
end
	
function ScrollBoxDragBehavior:NotifyStates(dragging)
	for index, frame in self.scrollBox:EnumerateFrames() do
		self:NotifyState(frame, dragging);
	end
end
	
function ScrollBoxDragBehavior:ClearDropPreview()
	self:DropLeave();

	if self.dropPreview then
		self:ReleaseToPool(self.dropPreview);
		self.dropPreview = nil;
	end
end
		
function ScrollBoxDragBehavior:DropLeave()
	-- The frame may have released. If so, avoid any notification as the caller can't get to the
	-- data that would inform them what type of frame it was to undo any effect.
	local candidate = self.lastCandidate;
	if not candidate or not candidate.frame or not candidate.frame.GetElementData then
		return;
	end

	local dropLeave = self:GetDropLeave();
	if dropLeave then
		dropLeave(candidate);
	end
end

function ScrollBoxDragBehavior:FindFrame(elementData)
	for _, frame in self.scrollBox:EnumerateFrames() do
		if frame:GetElementData() == elementData then
			return frame;
		end

		local getChildrenFrames = self:GetChildrenFrames();
		local childrenFrames = getChildrenFrames and getChildrenFrames(frame);
		if childrenFrames then
			for _, childFrame in ipairs(childrenFrames) do
				if childFrame:GetElementData() == elementData then
					return frame;
				end
			end
		end
	end
end

local function GetPanFactor(elapsed, delta)
	local coef = 4;
	local range = 50;
	local v = Clamp(math.abs(delta) / range, 0, 1);
	return coef * elapsed * math.max(.1, math.pow(v, 3));
end

function ScrollBoxDragBehavior:TryVerticalEdgeScroll(elapsed, cx, cy)
	local top = self.scrollBox:GetTop();
	local topDelta = cy - top;
	if topDelta > 0 then
		local panFactor = GetPanFactor(elapsed, topDelta);
		self.scrollBox:ScrollDecrease(panFactor);
	else
		local bottom = self.scrollBox:GetBottom();
		local bottomDelta = cy - bottom;
		if bottomDelta < 0 then
			local panFactor = GetPanFactor(elapsed, bottomDelta);
			self.scrollBox:ScrollIncrease(panFactor);
		end
	end
end

function ScrollBoxDragBehavior:Register(onDragStop, onDragUpdate)
	local cursorParent = FrameUtil.GetRootParent(self.scrollBox);

	local function OnDragStopInternal()
		self.delegate:SetScript("OnUpdate", nil);

		self:DropLeave();
		self:NotifyStates(false);

		-- Will release both the cursor and drop preview frames.
		self.delegate.pools:ReleaseAll();
		self.dropPreview = nil;
		self.cursorFrame = nil;
		self:SetDragging(false);

		-- Save the current scroll offset and reapply it if any changes occurred.
		local scrollOffset = self.scrollBox:GetDerivedScrollOffset();
		local handled = onDragStop();
		if handled then
			self.scrollBox:ScrollToOffset(scrollOffset);

			-- Because the drop operation can easily affect the positions of elements other than the drag or drop
			-- candidate, it is inferred that the data provider will need to be parsed anyways to process all of
			-- the element order changes. Also passing both the new and old state of the source and destination data
			-- for ease of finding where elements were removed or inserted from.
			local contextData = 
			{
				dataProvider = self.scrollBox:GetDataProvider(),
			};

			if self.dropResult then
				MergeTable(contextData, self.dropResult);
			end

			local postDrop = self:GetPostDrop();
			if postDrop then
				postDrop(contextData);
			end

			-- Will rebuild if any child frames were involved in the drop.
			if self:RebuildOnDrop() then
				self.scrollBox:Rebuild(ScrollBoxConstants.RetainScrollPosition);
			end

			local finalizeDrop = self:GetFinalizeDrop();
			if finalizeDrop then
				finalizeDrop(contextData);
			end
		end

		self:ClearCandidate();
	end

	self.delegate:SetScript("OnDragStop", OnDragStopInternal);

	local function OnDragStartInternal(frame)
		if not self:IsDragEnabled() then
			-- Dragging is explicitly disabled.
			return;
		end

		local dragPredicate = self:GetDragPredicate();
		if dragPredicate and not dragPredicate(frame, frame:GetElementData()) then
			-- Cannot drag this frame.
			return;
		end

		
		-- The drag operation is transfered to a delegate frame that is always visible so that the dragging continues after
		-- the frame the OnDragStart actually originated from becomes hidden. If this returns false, it indicates capture was
		-- already released, which could be the case if the frame was quickly hidden before this event was received.
		if not frame:InterceptStartDrag(self.delegate) then
			return;
		end

		self:SetDragging(true);

		self.sourceData = {
			elementData = frame:GetElementData(),
			elementDataIndex = frame:GetElementDataIndex();
		};

		local parentFrame = self.childToParent[frame];
		if parentFrame then
			self.sourceData.parentElementData = parentFrame:GetElementData();
		end

		local elementData = self.sourceData.elementData;

		local cursorFactory = self:GetCursorFactory();
		local cursorTemplate, cursorInitializer = cursorFactory(elementData);
		local cursorFrame = self:AcquireFromPool(cursorTemplate);
		self.cursorFrame = cursorFrame;
		cursorFrame:SetMouseMotionEnabled(false);
		cursorFrame:SetMouseClickEnabled(false);
		cursorFrame:SetFrameStrata("DIALOG");
		cursorFrame:Show();
		if cursorInitializer then
			cursorInitializer(cursorFrame, frame, elementData);
		end

		self:NotifyStates(true);

		local dx, dy = 0, 0;
		if self:GetDragRelativeToCursor() then
			local cx, cy = InputUtil.GetCursorPosition(cursorParent);
			dx = cx - frame:GetLeft();
			dy = cy - frame:GetTop();
		end

		self.delegate:SetScript("OnUpdate", function(delegateFrame, elapsed)
			local cx, cy = InputUtil.GetCursorPosition(cursorParent);
			local x, y = cx - dx, cy - dy;
			self.cursorFrame:SetPoint("TOPLEFT", x, y - cursorParent:GetHeight());

			self:TryVerticalEdgeScroll(elapsed, cx, cy);

			if not self:GetReorderable() then
				return;
			end

			local shallow = true;
			-- self.candidate will be updated on return from the onDragUpdate call. Retain the last candidate
			-- so we can notify of a change, if any.
			self.lastCandidate = CopyTable(self.candidate, shallow);
			self:ClearCandidate();

			local cannotFindCandidate = false;
			local containsCursor = self:ScrollBoxContainsCursor(cx, cy);
			if not containsCursor then
				cannotFindCandidate = true;
			elseif not onDragUpdate(cx, cy) then
				cannotFindCandidate = true;
			end

			if cannotFindCandidate then
				self:ClearDropPreview();
				return;
			end

			local changed = self.lastCandidate.frame ~= self.candidate.frame or self.lastCandidate.area ~= self.candidate.area;
			if not changed then
				-- A valid candidate was found, but was already our current candidate. Keep the
				-- current preview and return.
				return;
			end

			-- Discard the current preview and create a new one.
			self:ClearDropPreview();

			local dropEnter = self:GetDropEnter();
			if dropEnter then
				dropEnter(self.dropPreviewFactory, self.candidate);
			end

			if self.dropPreview then
				self.dropPreview:Show();
			end
		end);
	end

	local onInitialized = function(o, frame, elementData)
		frame:RegisterForDrag("LeftButton");
		frame:SetScript("OnDragStart", OnDragStartInternal);
		
		local notifyDragReceived = self:GetNotifyDragReceived();
		frame:SetScript("OnReceiveDrag", notifyDragReceived);

		local getChildrenFrames = self:GetChildrenFrames();
		local childrenFrames = getChildrenFrames and getChildrenFrames(frame);
		if childrenFrames then
			for index, childFrame in ipairs(childrenFrames) do
				self.childToParent[childFrame] = frame;

				childFrame:RegisterForDrag("LeftButton");
				childFrame:SetScript("OnDragStart", OnDragStartInternal);
				childFrame.GetElementData = function()
					-- The underlying elementData representing this frame cannot be captured else it will refer
					-- to the wrong elementData after a drag operation has shifted it's position. This is also true
					-- of the table containing each child, as it may be replaced rather than emptied or wiped.
					local elementDatas = self:GetChildrenElementDataTbl(elementData);
					return elementDatas[index];
				end;

				childFrame.GetElementDataIndex = function(self)
					return index;
				end;
			end
		end

		if self:GetDragging() then
			self:NotifyState(frame, true);
		end
	end;

	self.scrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnInitializedFrame, onInitialized, onInitialized);

	local onReleased = function(o, frame, elementData)
		if self:GetDragging() then
			self:NotifyState(frame, false);
		end

		frame:SetScript("OnDragStart", nil);
		frame:SetScript("OnReceiveDrag", nil);
	end;
	self.scrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnReleasedFrame, onReleased, onReleased);
end

function CreateScrollBoxDragBehavior(scrollBox)
	local dragBehavior = CreateFromMixins(ScrollBoxDragBehavior);
	dragBehavior:Init(scrollBox);
	return dragBehavior;
end

local function GetTreeCursorIntersectionArea(frame, cy, dragBehavior)
	local relativeCursorY, height = GetRelativeCursorRange(frame, cy, dragBehavior);
	-- Unlike linear, tree interactions require the cursor to be within the frame bounds.
	if relativeCursorY < 0 or relativeCursorY > height then
		return nil;
	end

	return GetAreaOfRelativeCursor(dragBehavior, relativeCursorY, height, frame);
end

function ScrollUtil.AddTreeDragBehavior(scrollBox)
	local dragBehavior = CreateScrollBoxDragBehavior(scrollBox);

	local function OnDragUpdate(cx, cy)
		local sourceData = dragBehavior.sourceData;
		local sourceElementData = sourceData.elementData;
		local sourceElementDataIndex = sourceData.elementDataIndex;

		local candidate = dragBehavior.candidate;
		
		scrollBox:ForEachFrame(function(frame, elementData)
			if sourceElementData == elementData then
				return ScrollBoxConstants.ContinueIteration;
			end

			local parent = elementData:GetParent();
			while parent do
				if parent == sourceElementData then
					return ScrollBoxConstants.ContinueIteration;
				end
				parent = parent:GetParent();
			end

			local area = GetTreeCursorIntersectionArea(frame, cy, dragBehavior);
			if area then
				candidate.frame = frame;
				candidate.area = area;
				candidate.elementData = elementData;

				local elementDataIndex = frame:GetElementDataIndex();
				if elementDataIndex < sourceElementDataIndex then
					return ScrollBoxConstants.StopIteration;
				end
			end
		end);

		return candidate.frame ~= nil;
	end

	local function OnDragStop()
		local sourceData = dragBehavior.sourceData;
		local sourceElementData = sourceData.elementData;

		local candidate = dragBehavior.candidate;
		local elementData = candidate.elementData;
		local area = candidate.area;
		if elementData and area then
			if area == DragIntersectionArea.Below then
				local parent = elementData:GetParent();
				parent:MoveNodeRelativeTo(sourceElementData, elementData, 1);
			elseif area == DragIntersectionArea.Inside then
				elementData:MoveNode(sourceElementData);
			elseif area == DragIntersectionArea.Above then
				local parent = elementData:GetParent();
				parent:MoveNodeRelativeTo(sourceElementData, elementData, 0);
			end

			dragBehavior.dropResult = {};
			return true;
		end
		return false;
	end
	
	dragBehavior:Register(OnDragStop, OnDragUpdate);
	return dragBehavior;
end

function ScrollUtil.GenerateCursorFactory(scrollBox)
	local function CursorFactory(elementData)
		local view = scrollBox:GetView();
		
		local function CursorInitializer(cursorFrame, candidateFrame, elementData)
			cursorFrame:SetSize(candidateFrame:GetSize());
	
			-- Uses the candidate frame's initializer on the cursor frame.
			local template, initializer = view:GetFactoryDataFromElementData(elementData);
			if initializer then
				initializer(cursorFrame, elementData);
			end
		end

		local template = view:GetFactoryDataFromElementData(elementData);
		return template, CursorInitializer;
	end
	return CursorFactory;
end

function ScrollUtil.AddLinearDragBehavior(scrollBox)
	local dragBehavior = CreateScrollBoxDragBehavior(scrollBox);
	
	local function GetArea(frame, cy)
		local relativeCursorY, height = GetRelativeCursorRange(frame, cy, dragBehavior);
		return GetAreaOfRelativeCursor(dragBehavior, relativeCursorY, height, frame);
	end

	local function FindIntersect(frames, cy)
		if not frames then
			return nil;
		end

		local last;
		for index, frame in ipairs(frames) do
			local elementData = frame:GetElementData();
			-- If the frame is configured to support child drags, and the cursor is contained
			-- by the frame, then we return any intersection result that is returned. 
			if ContainsCursorVertically(frame, cy) then
				local getChildrenFrames = dragBehavior:GetChildrenFrames();
				local childrenFrames = getChildrenFrames and getChildrenFrames(frame);
				local childData = FindIntersect(childrenFrames, cy);
				if childData then
					childData.parentElementData = elementData;
					return childData;
				end
			end

			local area = GetArea(frame, cy);
			local data = 
			{
				area = area,
				frame = frame,
				elementData = elementData,
				prevFrame = frames[index - 1],
				nextFrame = frames[index + 1],
			};

			if area == DragIntersectionArea.Above then
				return data;
			elseif area == DragIntersectionArea.Inside then
				return data;
			elseif area == DragIntersectionArea.Below then
				last = data;
			end
		end
	
		return last;
	end

	-- Cannot intersect with a frame above, below, or inside itself.
	local function AllowIntersect(intersectData)
		if not intersectData then
			return false;
		end

		local sourceElementData = dragBehavior.sourceData.elementData;

		-- Cannot intersect with itself
		if intersectData.elementData == sourceElementData then
			return false;
		end

		if intersectData.area == DragIntersectionArea.Below then
			local nextFrame = intersectData.nextFrame;
			if nextFrame and nextFrame:GetElementData() == sourceElementData then
				return false;
				end
		elseif intersectData.area == DragIntersectionArea.Above then
			local prevFrame = intersectData.prevFrame;
			if prevFrame and prevFrame:GetElementData() == sourceElementData then
				return false;
			end
		end

		return true;
	end

	local function OnDragUpdate(cx, cy)
		local intersectData = FindIntersect(scrollBox:GetFrames(), cy);
		if not AllowIntersect(intersectData) then
			return false;
		end

		local dropPredicate = dragBehavior:GetDropPredicate();
		if dropPredicate and (not dropPredicate(dragBehavior.sourceData.elementData, intersectData)) then
			return false;
		end

		local candidate = dragBehavior.candidate;
		MergeTable(candidate, intersectData);
		return true;
	end

	local function OnDragStop()
		local candidate = dragBehavior.candidate;
		if candidate.elementData then
			local area = candidate.area;

			local sourceData = dragBehavior.sourceData;
			local destinationData = {
				elementData = candidate.elementData,
				elementDataIndex = candidate.frame:GetElementDataIndex();
				parentElementData = candidate.parentElementData;
			};

			local dataProvider = dragBehavior.scrollBox:GetDataProvider();

			local function Remove(data)
				local elementData = data.elementData;
				local parentElementData = data.parentElementData;
				if parentElementData then
					local childrenData = dragBehavior:GetChildrenElementDataTbl(parentElementData);
					local index = tIndexOf(childrenData, elementData);
					table.remove(childrenData, index);
				else
					dataProvider:Remove(elementData);
				end
			end

			-- The fixed behavior of an Inside intersection is to swap the elements, and Above or Below
			-- is to move an element. These can support other behaviors in the future, but support for that is being
			-- postponed until we have a use case.

			local insertStates = 
			{
				[sourceData.elementData] = {},
				[destinationData.elementData] = {},
			};

			local function Insert(elementData, insertIndex, parentElementData)
				if parentElementData then
					local childrenData = dragBehavior:GetChildrenElementDataTbl(parentElementData);
					table.insert(childrenData, insertIndex, elementData);
					insertStates[elementData].parentElementData = parentElementData;
				else
					dataProvider:InsertAtIndex(elementData, insertIndex);
				end
				insertStates[elementData].insertIndex = insertIndex;
			end

			local isSwap = area == DragIntersectionArea.Inside;
			if isSwap then

				local function SwapInsert(locationData, elementData)
					local insertIndex = locationData.elementDataIndex;
					local parentElementData = locationData.parentElementData;
					Insert(elementData, insertIndex, parentElementData);
				end

				Remove(destinationData);
				Remove(sourceData);
	
				-- The elements need to be reinserted in ascending index order to restore
				-- the desired positions.
				local datas = {sourceData, destinationData};
				table.sort(datas, function(lhs, rhs)
					return lhs.elementDataIndex < rhs.elementDataIndex;
				end);
				SwapInsert(datas[1], datas[2].elementData);
				SwapInsert(datas[2], datas[1].elementData);
			else
				-- If the intersect is beneath the frame, then the insert index is incremented.
				local insertIndex = candidate.frame:GetElementDataIndex();
				if area == DragIntersectionArea.Below then
					insertIndex = insertIndex + 1;
				end

				-- If the source precedes the destination, then it's removal will cause the insert index to be off by 1.
				-- This is only relevant to elements of the same logical parent, which is either the data provider 
				-- root (parentElementData == nil) or the same parent container table.
				if sourceData.parentElementData == destinationData.parentElementData then
					if sourceData.elementDataIndex < destinationData.elementDataIndex then
						insertIndex = insertIndex - 1;
					end
				end

				Remove(sourceData);
			
				local elementData = sourceData.elementData;
				local parentElementData = destinationData.parentElementData;
				Insert(elementData, insertIndex, parentElementData);
			end

			local function GetUpdatedElementState(elementData)
				local state = insertStates[elementData];
				return {
					elementData = elementData,
					elementDataIndex = state.insertIndex,
					parentElementData = state.parentElementData,
				};
			end

			dragBehavior.dropResult = {
				sourceData = sourceData;
				destinationData = destinationData,
				newSourceData = GetUpdatedElementState(sourceData.elementData),
				newDestinationData = GetUpdatedElementState(destinationData.elementData),
				isSwap = isSwap;
			};

			return true;
		end

		return false;
	end
			
	dragBehavior:Register(OnDragStop, OnDragUpdate);
	return dragBehavior;
end

do
	local function ConfigureDragBehavior(dragBehavior)
		dragBehavior:SetDragRelativeToCursor(true);

		dragBehavior:SetNotifyDragStart(function(sourceFrame, dragging)
			sourceFrame:SetAlpha(dragging and .5 or 1);
			sourceFrame:SetMouseMotionEnabled(not dragging);
		end);

		dragBehavior:SetNotifyDropCandidates(function(candidateFrame, dragging, sourceElementData)
			candidateFrame:SetMouseMotionEnabled(not dragging);
		end);

		dragBehavior:SetDropEnter(function(factory, candidate)
			local candidateArea = candidate.area;
			local candidateFrame = candidate.frame;
			if candidateArea == DragIntersectionArea.Above then
				local frame = factory("ScrollBoxDragLineTemplate");
				frame:SetPoint("BOTTOMLEFT", candidateFrame, "TOPLEFT", 0, 3);
				frame:SetPoint("BOTTOMRIGHT", candidateFrame, "TOPRIGHT", 0, 3);
			elseif candidateArea == DragIntersectionArea.Below then
				local frame = factory("ScrollBoxDragLineTemplate");
				frame:SetPoint("TOPLEFT", candidateFrame, "BOTTOMLEFT", 0, -3);
				frame:SetPoint("TOPRIGHT", candidateFrame, "BOTTOMRIGHT", 0, -3);
			elseif candidateArea == DragIntersectionArea.Inside then
				local frame = factory("ScrollBoxDragBoxTemplate");
				frame:SetPoint("TOPLEFT", candidateFrame, "TOPLEFT", 3, -3);
				frame:SetPoint("BOTTOMRIGHT", candidateFrame, "BOTTOMRIGHT", -3, 3);
			end
		end);
		end
		
	function ScrollUtil.InitDefaultLinearDragBehavior(scrollBox)
		local dragBehavior = ScrollUtil.AddLinearDragBehavior(scrollBox);
		ConfigureDragBehavior(dragBehavior);
		return dragBehavior;
	end
	
	function ScrollUtil.InitDefaultTreeDragBehavior(scrollBox)
		local dragBehavior = ScrollUtil.AddTreeDragBehavior(scrollBox);
		dragBehavior:SetAreaIntersectMargin(5);
		ConfigureDragBehavior(dragBehavior);
		return dragBehavior;
	end
end

-- Frame must support the OnSizeChanged callback (EventButton).
function ScrollUtil.AddResizableChildrenBehavior(scrollBox)
	local onSizeChanged = function(o, width, height)
		--[[
			Few issues here to resolve:
			1) This is called if the size changed during layout or acquire.
			2) We're invalidating every calculated element extent instead of the element that changed.
			3) We cannot update immediately because of a rentrant frame flag invalidation issue.
		]]
		scrollBox:FullUpdate(ScrollBoxConstants.UpdateQueued);
	end;

	local onSubscribe = function(frame, elementData)
		if CallbackRegistryMixin.DoesFrameHaveEvent(frame, EventFrameMixin.Event.OnSizeChanged) then
			frame:RegisterCallback(EventFrameMixin.Event.OnSizeChanged, onSizeChanged, scrollBox);
		end
	end

	local onAcquired = function(o, frame, elementData)
		onSubscribe(frame, elementData);
	end;
	scrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnAcquiredFrame, onAcquired, onAcquired);

	local onReleased = function(o, frame, elementData)
		if CallbackRegistryMixin.DoesFrameHaveEvent(frame, EventFrameMixin.Event.OnSizeChanged) then
			frame:UnregisterCallback(BaseScrollBoxEvents.OnSizeChanged, scrollBox);
		end
	end;
	scrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnReleasedFrame, onReleased, onReleased);

	scrollBox:ForEachFrame(onSubscribe);
end

function ScrollUtil.RegisterAlternateRowBehavior(scrollBox, callback)
	local function OnDataRangeChanged(sortPending)
		local index = scrollBox:GetDataIndexBegin();
		scrollBox:ForEachFrame(function(frame)
			local alternate = index % 2 == 0;
			callback(frame, alternate);
			index = index + 1;
		end);
	end;
	scrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnDataRangeChanged, OnDataRangeChanged, OnDataRangeChanged);
end

function ScrollUtil.AlternateDataValue(dataProvider, predicate, field, initValue)
	if type(initValue) ~= boolean then
		initValue = true;
	end
	if field == nil then
		field = "odd";
	end
	local odd = initValue ~= nil and initValue or true;
	for index, elementDataIter in dataProvider:EnumerateEntireRange() do
		local data = elementDataIter:GetData();
		if predicate and predicate(data) then
			odd = initValue or true;
		else
			data[field] = odd;
			odd = not odd;
		end
	end
end

function ScrollUtil.RegisterTableBuilder(scrollBox, tableBuilder, elementDataTranslator)
	local onInitialized = function(o, frame, elementData)
		tableBuilder:AddRow(frame, elementDataTranslator(elementData));
	end;
	scrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnInitializedFrame, onInitialized, onInitialized);

	local onReleased = function(o, frame, elementData)
		tableBuilder:RemoveRow(frame, elementDataTranslator(elementData));
	end;
	scrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnReleasedFrame, onReleased, onReleased);
end

function ScrollUtil.CalculateScrollBoxElementExtent(count, frameExtent, spacing)
	return (count * frameExtent) + (math.max(0, count-1) * spacing);
end

ScrollBoxFactoryInitializerMixin = {};

function ScrollBoxFactoryInitializerMixin:Init(frameTemplate, data)
	self.frameTemplate = frameTemplate;
	self.data = data or {};
end

function ScrollBoxFactoryInitializerMixin:GetTemplate()
	assert(self.frameTemplate);
	return self.frameTemplate;
end

function ScrollBoxFactoryInitializerMixin:GetExtent()
	return nil;
end

function ScrollBoxFactoryInitializerMixin:Factory(factory, initializer)
	factory(self:GetTemplate(), initializer);
end

function ScrollBoxFactoryInitializerMixin:InitFrame(frame)
	if frame.Init then
		frame:Init(self);
	end
end

function ScrollBoxFactoryInitializerMixin:Resetter(frame)
	if frame.Release then
		frame:Release(self);
	end
end

function ScrollBoxFactoryInitializerMixin:IsTemplate(frameTemplate)
	return frameTemplate == self.frameTemplate;
end

function ScrollUtil.GetScrollableDirections(scrollBox)
	local scrollPercentage = scrollBox:GetScrollPercentage();

	local interpolateTo = scrollBox:GetScrollInterpolator():GetInterpolateTo();
	if interpolateTo then
		scrollPercentage = interpolateTo;
	end
	
	-- Small exponential representations of zero (ex. E-15) don't evaluate as > 0, 
	-- and 1.0 can be represented by .99999XXXXXX.
	local hasScrollableExtent = scrollBox:HasScrollableExtent();
	local scrollEnabled = hasScrollableExtent and scrollBox:IsScrollAllowed();
	local backEnabled = scrollEnabled and scrollPercentage > MathUtil.Epsilon;
	local forwardEnabled = scrollEnabled and scrollPercentage < (1 - MathUtil.Epsilon);
	return backEnabled, forwardEnabled;
end
]==], "fill" },
{ "Interface/AddOns/Blizzard_ObjectAPI/Mainline/ContinuableContainer.lua", [==[ContinuableContainer = {};

--[[
	Expected usage:

	local continuableContainer = ContinuableContainer:Create();
	local item = Item:CreateFromItemLocation(itemLoc);
	continuableContainer:AddContinuable(item);
	... add more continuables

	continuableContainer:ContinueOnLoad(function()
		-- code to execute once all continuables are ready, could be immediate
	end);
]]

--[[static]] function ContinuableContainer:Create()
	return CreateFromMixins(self);
end

function ContinuableContainer:AddContinuables(tbl)
	for index, continuable in pairs(tbl) do
		self:AddContinuable(continuable);
	end
end

function ContinuableContainer:AddContinuable(continuable)
	if not self.continuables or not self.evictableObjects then
		self.continuables = {};
		self.evictableObjects = {};

		self.onContinuableLoadedCallback = function(id, success)
			self.numOutstanding = self.numOutstanding - 1;
			if not success then
				for i, evictableObject in ipairs(self.evictableObjects) do
					if evictableObject:GetItemID() == id then
						table.remove(self.evictableObjects, i);
						break;
					end
				end
			end
			self:CheckIfSatisfied();
		end;
	end

	self.numOutstanding = self:GetNumOutstandingLoads() + 1;
	if continuable:IsDataEvictable() then
		table.insert(self.evictableObjects, continuable);
	end
	table.insert(self.continuables, continuable:ContinueWithCancelOnRecordLoad(self.onContinuableLoadedCallback));
end

function ContinuableContainer:ContinueOnLoad(callbackFunction)
	if type(callbackFunction) ~= "function" then
		error("Usage: ContinuableContainer:ContinueOnLoad(callbackFunction)", 2);
	end

	self.callbackFunction = callbackFunction;
	return self:CheckIfSatisfied();
end

function ContinuableContainer:GetNumOutstandingLoads()
	return self.numOutstanding or 0;
end

function ContinuableContainer:AreAnyLoadsOutstanding()
	return self:GetNumOutstandingLoads() > 0;
end

function ContinuableContainer:Cancel()
	local continuables = self.continuables;
	if continuables then
		self.continuables = nil;
		self.evictableObjects = nil;
		self.numOutstanding = nil;

		for i, continuable in ipairs(continuables) do
			continuable();
		end
	end
end

-- "private"
function ContinuableContainer:CheckIfSatisfied()
	if not self:AreAnyLoadsOutstanding() and self.callbackFunction and self:RecheckEvictableContinuables() then
		local callbackFunction = self.callbackFunction;
		self.callbackFunction = nil;

		self.continuables = nil;
		self.evictableObjects = nil;

		xpcall(callbackFunction, CallErrorHandler);

		return true;
	end

	return false;
end

function ContinuableContainer:RecheckEvictableContinuables()
	local areAllLoaded = true;
	if self.evictableObjects then
		for i, evictableObject in ipairs(self.evictableObjects) do
			if not evictableObject:IsRecordDataCached() then
				areAllLoaded = false;

				self.numOutstanding = self.numOutstanding + 1;
				table.insert(self.continuables, evictableObject:ContinueWithCancelOnRecordLoad(self.onContinuableLoadedCallback));
			end
		end
	end
	return areAllLoaded;
end
]==], "run" },
{ "Interface/AddOns/Blizzard_ObjectAPI/Mainline/ItemLocation.lua", [==[ItemLocation = {};
ItemLocationMixin = {};

--[[static]] function ItemLocation:CreateEmpty()
	local itemLocation = CreateFromMixins(ItemLocationMixin);
	return itemLocation;
end

--[[static]] function ItemLocation:CreateFromBagAndSlot(bagID, slotIndex)
	local itemLocation = ItemLocation:CreateEmpty();
	itemLocation:SetBagAndSlot(bagID, slotIndex);
	return itemLocation;
end

--[[static]] function ItemLocation:CreateFromEquipmentSlot(equipmentSlotIndex)
	local itemLocation = ItemLocation:CreateEmpty();
	itemLocation:SetEquipmentSlot(equipmentSlotIndex);
	return itemLocation;
end

--[[static]] function ItemLocation:ApplyLocationToTooltip(itemLocation, tooltip)
	if itemLocation:IsEquipmentSlot() then
		tooltip:SetInventoryItem("player", itemLocation:GetEquipmentSlot());
	elseif itemLocation:IsBagAndSlot() then
		tooltip:SetBagItem(itemLocation:GetBagAndSlot());
	end
end

function ItemLocationMixin:Clear()
	self.bagID = nil;
	self.slotIndex = nil;
	self.equipmentSlotIndex = nil;
end

function ItemLocationMixin:SetBagAndSlot(bagID, slotIndex)
	self:Clear();

	self.bagID = bagID;
	self.slotIndex = slotIndex;
end

function ItemLocationMixin:GetBagAndSlot()
	return self.bagID, self.slotIndex;
end

function ItemLocationMixin:SetEquipmentSlot(equipmentSlotIndex)
	self:Clear();

	self.equipmentSlotIndex = equipmentSlotIndex;
end

function ItemLocationMixin:GetEquipmentSlot()
	return self.equipmentSlotIndex;
end

function ItemLocationMixin:IsEquipmentSlot()
	return self.equipmentSlotIndex ~= nil;
end

function ItemLocationMixin:IsBagAndSlot()
	return self.bagID ~= nil and self.slotIndex ~= nil;
end

function ItemLocationMixin:HasAnyLocation()
	return self:IsEquipmentSlot() or self:IsBagAndSlot();
end

function ItemLocationMixin:IsValid()
	return C_Item.DoesItemExist(self);
end

function ItemLocationMixin:IsEqualToBagAndSlot(otherBagID, otherSlotIndex)
	local bagID, slotIndex = self:GetBagAndSlot();
	if bagID and slotIndex then
		return bagID == otherBagID and slotIndex == otherSlotIndex;
	end
	return false;
end

function ItemLocationMixin:IsEqualToEquipmentSlot(otherEquipmentSlotIndex)
	local equipmentSlotIndex = self:GetEquipmentSlot();
	if equipmentSlotIndex then
		return equipmentSlotIndex == otherEquipmentSlotIndex;
	end
	return false;
end

function ItemLocationMixin:IsEqualTo(otherItemLocation)
	if otherItemLocation then
		local bagID, slotIndex = self:GetBagAndSlot();
		if bagID and slotIndex then
			local otherBagID, otherSlotIndex = otherItemLocation:GetBagAndSlot();
			return bagID == otherBagID and slotIndex == otherSlotIndex;
		end

		local equipmentSlotIndex = self:GetEquipmentSlot();
		if equipmentSlotIndex then
			local otherEquipmentSlotIndex = otherItemLocation:GetEquipmentSlot();
			return equipmentSlotIndex == otherEquipmentSlotIndex;
		end

		return not otherItemLocation:HasAnyLocation();
	end

	return false;
end]==], "run" },
{ "Interface/AddOns/Blizzard_ObjectAPI/Mainline/AsyncCallbackSystem.lua", [==[--[[
	Queries some data retrieval API (specifically where the data may not be currently available) and when it becomes available
	calls a user-supplied function.  The callback can be canceled if necessary (e.g. the frame that would use the data becomes
	hidden before the data arrives).

	The API is managed so that arbitrary query functions cannot be executed.
--]]

AsyncCallbackAPIType = {
	ASYNC_QUEST = 1,
	ASYNC_ITEM = 2,
	ASYNC_SPELL = 3,
}

local permittedAPI =
{
	[AsyncCallbackAPIType.ASYNC_QUEST] = { event = "QUEST_DATA_LOAD_RESULT", accessor =  C_QuestLog.RequestLoadQuestByID },
	[AsyncCallbackAPIType.ASYNC_ITEM] = { event = "ITEM_DATA_LOAD_RESULT", accessor =  C_Item.RequestLoadItemDataByID },
	[AsyncCallbackAPIType.ASYNC_SPELL] = { event = "SPELL_DATA_LOAD_RESULT", accessor =  C_Spell.RequestLoadSpellData },
};

AsyncCallbackSystemMixin = {};

function AsyncCallbackSystemMixin:Init(apiType)
	self.callbacks = {};

	-- API Type should be set up from key value pairs before OnLoad.
	self.api = permittedAPI[apiType];

	self:SetScript("OnEvent",
		function(self, event, ...)
			if event == self.api.event then
				local id, success = ...;
				if success or apiType == AsyncCallbackAPIType.ASYNC_ITEM then
					self:FireCallbacks(id, success);
				else
					self:ClearCallbacks(id);
				end
			end
		end
	);
	self:RegisterEvent(self.api.event);
end

local CANCELED_SENTINEL = -1;

function AsyncCallbackSystemMixin:AddCallback(id, callbackFunction)
	local callbacks = self:GetOrCreateCallbacks(id);
	table.insert(callbacks, callbackFunction);
	local needsAccessorCall = #callbacks == 1;
	if needsAccessorCall then
		self.api.accessor(id);
	end

	return #callbacks, callbacks;
end

function AsyncCallbackSystemMixin:AddCancelableCallback(id, callbackFunction)
	-- NOTE: If the data is currently availble then the callback will be executed and callbacks cleared, so there will be nothing to cancel.
	local index, callbacks = self:AddCallback(id, callbackFunction);
	return function()
		if #callbacks > 0 and callbacks[index] ~= CANCELED_SENTINEL then
			callbacks[index] = CANCELED_SENTINEL;
			return true;
		end
		return false;
	end;
end

function AsyncCallbackSystemMixin:FireCallbacks(id, success)
	local callbacks = self:GetCallbacks(id);
	if callbacks then
		self:ClearCallbacks(id);
		for i, callback in ipairs(callbacks) do
			if callback ~= CANCELED_SENTINEL then
				xpcall(callback, CallErrorHandler, id, success);
			end
		end

		-- The cancel functions have a reference to this table, so ensure that it's cleared out.
		for i = #callbacks, 1, -1 do
			callbacks[i] = nil;
		end
	end
end

function AsyncCallbackSystemMixin:ClearCallbacks(id)
	self.callbacks[id] = nil;
end

function AsyncCallbackSystemMixin:GetCallbacks(id)
	return self.callbacks[id];
end

function AsyncCallbackSystemMixin:GetOrCreateCallbacks(id)
	local callbacks = self.callbacks[id];
	if not callbacks then
		callbacks = {};
		self.callbacks[id] = callbacks;
	end
	return callbacks;
end

local function CreateListener(apiType)
	local listener = Mixin(CreateFrame("Frame"), AsyncCallbackSystemMixin);
	listener:Init(apiType);
	return listener;
end

ItemEventListener = CreateListener(AsyncCallbackAPIType.ASYNC_ITEM);
SpellEventListener = CreateListener(AsyncCallbackAPIType.ASYNC_SPELL);
QuestEventListener = CreateListener(AsyncCallbackAPIType.ASYNC_QUEST);
]==], "run" },
{ "Interface/AddOns/Blizzard_ObjectAPI/Mainline/ObjectCache.lua", [==[function ObjectCache_Create(mixin)
	return {
		objects = {},

		Get = function(self, key)
			local object = self.objects[key];
			if object then
				if object.CheckRefresh then
					object:CheckRefresh();
				end
				return object;
			end

			object = CreateFromMixins(mixin);
			object:Init(key);
			self.objects[key] = object;
			return object;
		end,
	}
end]==], "run" },
{ "Interface/AddOns/Blizzard_ObjectAPI/Mainline/Item.lua", [==[Item = {};
ItemMixin = {};

--[[static]] function Item:CreateFromItemLocation(itemLocation)
	if type(itemLocation) ~= "table" or type(itemLocation.HasAnyLocation) ~= "function" or not itemLocation:HasAnyLocation() then
		error("Usage: Item:CreateFromItemLocation(notEmptyItemLocation)", 2);
	end
	local item = CreateFromMixins(ItemMixin);
	item:SetItemLocation(itemLocation);
	return item;
end

--[[static]] function Item:CreateFromBagAndSlot(bagID, slotIndex)
	if type(bagID) ~= "number" or type(slotIndex) ~= "number" then
		error("Usage: Item:CreateFromBagAndSlot(bagID, slotIndex)", 2);
	end
	local item = CreateFromMixins(ItemMixin);
	item:SetItemLocation(ItemLocation:CreateFromBagAndSlot(bagID, slotIndex));
	return item;
end

--[[static]] function Item:CreateFromEquipmentSlot(equipmentSlotIndex)
	if type(equipmentSlotIndex) ~= "number" then
		error("Usage: Item:CreateFromEquipmentSlot(equipmentSlotIndex)", 2);
	end
	local item = CreateFromMixins(ItemMixin);
	item:SetItemLocation(ItemLocation:CreateFromEquipmentSlot(equipmentSlotIndex));
	return item;
end

--[[static]] function Item:CreateFromItemLink(itemLink)
	if type(itemLink) ~= "string" then
		error("Usage: Item:CreateFromItemLink(itemLinkString)", 2);
	end
	local item = CreateFromMixins(ItemMixin);
	item:SetItemLink(itemLink);
	return item;
end

--[[static]] function Item:CreateFromItemID(itemID)
	if type(itemID) ~= "number" then
		error("Usage: Item:CreateFromItemID(itemID)", 2);
	end
	local item = CreateFromMixins(ItemMixin);
	item:SetItemID(itemID);
	return item;
end

--[[static]] function Item:CreateFromItemGUID(itemGUID)
	if type(itemGUID) ~= "string" then
		error("Usage: Item:CreateFromItemGUID(itemGUIDString)", 2);
	end
	local item = CreateFromMixins(ItemMixin);
	item:SetItemGUID(itemGUID);
	return item;
end

--[[static]] function Item:DoItemsMatch(item1, item2)
	if not item1 or not item2 then
		return false;
	end

	return item1:Matches(item2);
end

function ItemMixin:Matches(item)
	if not item then
		return false;
	end

	local itemID = item:GetItemID();
	if (itemID ~= nil) and (self:GetItemID() == itemID) then
		return true;
	end

	local itemLocation = item:GetItemLocation();
	if (itemLocation ~= nil) and itemLocation:IsEqualTo(self:GetItemLocation()) then
		return true;
	end

	return false;
end

function ItemMixin:SetItemLocation(itemLocation)
	self:Clear();
	self.itemLocation = itemLocation;
end

function ItemMixin:SetItemLink(itemLink)
	self:Clear();
	self.itemLink = itemLink;
end

function ItemMixin:SetItemID(itemID)
	self:Clear();
	self.itemID = itemID;
end

function ItemMixin:SetItemGUID(itemGUID)
	self:Clear();
	self.itemGUID = itemGUID;
end

function ItemMixin:GetItemLocation()
	if self.itemLocation then
		return self.itemLocation;
	end

	if self.itemGUID then
		return C_Item.GetItemLocation(self.itemGUID);
	end
	return nil;
end

function ItemMixin:GetItemGUID()
	if self.itemGUID then
		return self.itemGUID;
	end

	if self.itemLocation then
		return C_Item.GetItemGUID(self.itemLocation);
	end

	return nil;
end

function ItemMixin:HasItemLocation()
	return self.itemLocation ~= nil;
end

function ItemMixin:Clear()
	self.itemLocation = nil;
	self.itemLink = nil;
	self.itemID = nil;
	self.itemGUID = nil;
end

function ItemMixin:IsItemEmpty()
	if self:GetStaticBackingItem() then
		return not C_Item.DoesItemExistByID(self:GetStaticBackingItem());
	end

	return not self:IsItemInPlayersControl();
end

function ItemMixin:GetStaticBackingItem()
	return self.itemLink or self.itemID;
end

function ItemMixin:IsItemInPlayersControl()
	local itemLocation = self:GetItemLocation();
	return itemLocation and C_Item.DoesItemExist(itemLocation);
end

-- Item API
function ItemMixin:GetItemID()
	local backingItem = self:GetStaticBackingItem();
	if backingItem then
		return C_Item.GetItemInfoInstant(backingItem) or C_Item.GetItemIDForItemInfo(backingItem);
	end

	if not self:IsItemEmpty() then
		return C_Item.GetItemID(self:GetItemLocation());
	end

	return nil;
end

function ItemMixin:IsItemLocked()
	return self:IsItemInPlayersControl() and C_Item.IsLocked(self:GetItemLocation());
end

function ItemMixin:LockItem()
	if self:IsItemInPlayersControl() then
		C_Item.LockItem(self:GetItemLocation());
	end
end

function ItemMixin:UnlockItem()
	if self:IsItemInPlayersControl() then
		C_Item.UnlockItem(self:GetItemLocation());
	end
end

function ItemMixin:GetItemIcon() -- requires item data to be loaded
	if self:GetStaticBackingItem() then
		return C_Item.GetItemIconByID(self:GetStaticBackingItem());
	end

	if not self:IsItemEmpty() then
		return C_Item.GetItemIcon(self:GetItemLocation());
	end
end

function ItemMixin:GetItemName() -- requires item data to be loaded
	if self:GetStaticBackingItem() then
		return C_Item.GetItemNameByID(self:GetStaticBackingItem());
	end

	if not self:IsItemEmpty() then
		return C_Item.GetItemName(self:GetItemLocation());
	end
	return nil;
end

function ItemMixin:GetItemLink() -- requires item data to be loaded
	if self.itemLink then
		return self.itemLink;
	end

	if self.itemID then
		return (select(2, C_Item.GetItemInfo(self.itemID)));
	end

	if not self:IsItemEmpty() then
		return C_Item.GetItemLink(self:GetItemLocation());
	end
	return nil;
end

function ItemMixin:GetItemQuality() -- requires item data to be loaded
	if self:GetStaticBackingItem() then
		return C_Item.GetItemQualityByID(self:GetStaticBackingItem());
	end

	if not self:IsItemEmpty() then
		return C_Item.GetItemQuality(self:GetItemLocation());
	end
	return nil;
end

function ItemMixin:GetStackCount() -- requires item data to be loaded
	if not self:IsItemEmpty() then
		return C_Item.GetStackCount(self:GetItemLocation());
	end
	return nil;
end

function ItemMixin:GetCurrentItemLevel() -- requires item data to be loaded
	if self:GetStaticBackingItem() then
		return (C_Item.GetDetailedItemLevelInfo(self:GetStaticBackingItem()));
	end

	if not self:IsItemEmpty() then
		return C_Item.GetCurrentItemLevel(self:GetItemLocation());
	end
	return nil;
end

function ItemMixin:GetItemQualityColor() -- requires item data to be loaded
	local itemQuality = self:GetItemQuality();
	return ColorManager.GetColorDataForItemQuality(itemQuality); -- may be nil if item data isn't loaded
end

function ItemMixin:GetItemQualityColorRGB() -- requires item data to be loaded
	local colorTbl = self:GetItemQualityColor();
	return colorTbl.color:GetRGB();
end

function ItemMixin:GetItemMaxStackSize() -- requires item data to be loaded
	if self:GetStaticBackingItem() then
		return C_Item.GetItemMaxStackSizeByID(self:GetStaticBackingItem());
	end

	if not self:IsItemEmpty() then
		return C_Item.GetItemMaxStackSize(self:GetItemLocation());
	end
	return nil;
end

function ItemMixin:IsStackable() -- requires item data to be loaded
	local maxStackSize = self:GetItemMaxStackSize();
	return maxStackSize and maxStackSize > 1;
end

function ItemMixin:GetInventoryType()
	if self:GetStaticBackingItem() then
		return C_Item.GetItemInventoryTypeByID(self:GetStaticBackingItem());
	end

	if not self:IsItemEmpty() then
		return C_Item.GetItemInventoryType(self:GetItemLocation());
	end
	return nil;
end

function ItemMixin:GetInventoryTypeName()
	if not self:IsItemEmpty() then
		return select(4, C_Item.GetItemInfoInstant(self:GetItemID()));
	end
end

function ItemMixin:IsItemDataCached()
	if self:GetStaticBackingItem() then
		return C_Item.IsItemDataCachedByID(self:GetStaticBackingItem());
	end

	if not self:IsItemEmpty() then
		return C_Item.IsItemDataCached(self:GetItemLocation());
	end
	return true;
end

function ItemMixin:IsDataEvictable()
	-- Item data could be evicted from the cache
	return true;
end

function ItemMixin:ValidateForContinueOnItemLoad(methodName, callbackFunction)
	if type(callbackFunction) ~= "function" then
		error(("Usage: NonEmptyItem:%s(callbackFunction): invalid callbackFunction"):format(methodName), 3);
	end

	if self:IsItemEmpty() then
		if self.itemLink then
			error(("Usage: NonEmptyItem:%s(callbackFunction) invalid itemLink: <%s>"):format(methodName, self.itemLink), 3);
		elseif self.itemID then
			error(("Usage: NonEmptyItem:%s(callbackFunction) invalid itemID: <%d>"):format(methodName, self.itemID), 3);
		end

		error(("Usage: NonEmptyItem:%s(callbackFunction): invalid item"):format(methodName), 3);
	else
		if not self:GetItemID() then
			error(("Usage: NonEmptyItem:%s(callbackFunction): item appeared non-empty, but had invalid itemID. itemID: <%s>, itemLink: <%s>"):format(methodName, tostring(self.itemID), tostring(self.itemLink)), 3);
		end
	end
end

-- Add a callback to be executed when item data is loaded, if the item data is already loaded then execute it immediately
function ItemMixin:ContinueOnItemLoad(callbackFunction)
	self:ValidateForContinueOnItemLoad("ContinueOnItemLoad", callbackFunction);
	ItemEventListener:AddCallback(self:GetItemID(), callbackFunction);
end

-- Same as ContinueOnItemLoad, except it returns a function that when called will cancel the continue
function ItemMixin:ContinueWithCancelOnItemLoad(callbackFunction)
	self:ValidateForContinueOnItemLoad("ContinueWithCancelOnItemLoad", callbackFunction);
	return ItemEventListener:AddCancelableCallback(self:GetItemID(), callbackFunction);
end

-- Generic aliases for use with ContinuableContainer
function ItemMixin:ContinueWithCancelOnRecordLoad(callbackFunction)
	return self:ContinueWithCancelOnItemLoad(callbackFunction);
end

function ItemMixin:IsRecordDataCached()
	return self:IsItemDataCached();
end]==], "run" },
{ "Interface/AddOns/Blizzard_ObjectAPI/Mainline/Spell.lua", [==[Spell = {};
SpellMixin = {};

--[[static]] function Spell:CreateFromSpellID(spellID)
	local spell = CreateFromMixins(SpellMixin);
	spell:SetSpellID(spellID);
	return spell;
end

function SpellMixin:SetSpellID(spellID)
	self:Clear();
	self.spellID = spellID;
end

function SpellMixin:GetSpellID()
	return self.spellID;
end

function SpellMixin:Clear()
	self.spellID = nil;
end

function SpellMixin:IsSpellEmpty()
	local spellID = self:GetSpellID();
	return not spellID or not C_Spell.DoesSpellExist(spellID);
end

-- Spell API
function SpellMixin:IsSpellDataCached()
	if not self:IsSpellEmpty() then
		return C_Spell.IsSpellDataCached(self:GetSpellID());
	end
	return true;
end

function SpellMixin:IsDataEvictable()
	-- Spell data could be evicted from the cache
	return true;
end

function SpellMixin:GetSpellName()
	return (C_Spell.GetSpellName(self:GetSpellID()));
end

function SpellMixin:GetSpellTexture()
	return (C_Spell.GetSpellTexture(self:GetSpellID()));
end

function SpellMixin:GetSpellSubtext()
	return C_Spell.GetSpellSubtext(self:GetSpellID());
end

function SpellMixin:GetSpellDescription()
	return C_Spell.GetSpellDescription(self:GetSpellID());
end

function SpellMixin:GetSpellDescriptionForItemLocation(itemLocation)
	return C_Spell.GetSpellDescriptionForItemLocation(self:GetSpellID(), itemLocation);
end

-- Add a callback to be executed when spell data is loaded, if the spell data is already loaded then execute it immediately
function SpellMixin:ContinueOnSpellLoad(callbackFunction)
	if type(callbackFunction) ~= "function" or self:IsSpellEmpty() then
		error("Usage: NonEmptySpell:ContinueOnLoad(callbackFunction)", 2);
	end

	SpellEventListener:AddCallback(self:GetSpellID(), callbackFunction);
end

-- Same as ContinueOnSpellLoad, except it returns a function that when called will cancel the continue
function SpellMixin:ContinueWithCancelOnSpellLoad(callbackFunction)
	if type(callbackFunction) ~= "function" or self:IsSpellEmpty() then
		error("Usage: NonEmptySpell:ContinueWithCancelOnSpellLoad(callbackFunction)", 2);
	end

	return SpellEventListener:AddCancelableCallback(self:GetSpellID(), callbackFunction);
end

-- Generic aliases for use with ContinuableContainer
function SpellMixin:ContinueWithCancelOnRecordLoad(callbackFunction)
	return self:ContinueWithCancelOnSpellLoad(callbackFunction);
end

function SpellMixin:IsRecordDataCached()
	return self:IsSpellDataCached();
end
]==], "run" },
{ "Interface/AddOns/Blizzard_ObjectAPI/Mainline/PlayerLocation.lua", [==[PlayerLocation = {};
PlayerLocationMixin = {};

--[[static]] function PlayerLocation:CreateFromGUID(guid)
	local playerLocation = CreateFromMixins(PlayerLocationMixin);
	playerLocation:SetGUID(guid);
	return playerLocation;
end

--[[static]] function PlayerLocation:CreateFromUnit(unit)
	local playerLocation = CreateFromMixins(PlayerLocationMixin);
	playerLocation:SetUnit(unit);
	return playerLocation;
end

--[[static]] function PlayerLocation:CreateFromChatLineID(lineID)
	local playerLocation = CreateFromMixins(PlayerLocationMixin);
	playerLocation:SetChatLineID(lineID);
	return playerLocation;
end

--[[static]] function PlayerLocation:CreateFromCommunityChatData(clubID, streamID, epoch, position)
	local playerLocation = CreateFromMixins(PlayerLocationMixin);
	playerLocation:SetCommunityData(clubID, streamID, epoch, position);
	return playerLocation;
end

--[[static]] function PlayerLocation:CreateFromCommunityInvitation(clubID, guid)
	local playerLocation = CreateFromMixins(PlayerLocationMixin);
	playerLocation:SetCommunityInvitation(clubID, guid);
	return playerLocation;
end

--[[static]] function PlayerLocation:CreateFromBattlefieldScoreIndex(battlefieldScoreIndex)
	local playerLocation = CreateFromMixins(PlayerLocationMixin);
	playerLocation:SetBattlefieldScoreIndex(battlefieldScoreIndex);
	return playerLocation;
end

--[[static]] function PlayerLocation:CreateFromVoiceID(memberID, channelID)
	local playerLocation = CreateFromMixins(PlayerLocationMixin);
	playerLocation:SetVoiceID(memberID, channelID);
	return playerLocation;
end

--[[static]] function PlayerLocation:CreateFromBattleNetID(battleNetID)
	local playerLocation = CreateFromMixins(PlayerLocationMixin);
	playerLocation:SetBattleNetID(battleNetID);
	return playerLocation;
end

--[[public api]]
function PlayerLocationMixin:SetGUID(guid)
	self:ClearAndSetField("guid", guid);
end

function PlayerLocationMixin:IsValid()
	if self:IsGUID() then
		return C_PlayerInfo.GUIDIsPlayer(self:GetGUID()) or C_AccountInfo.IsGUIDBattleNetAccountType(self:GetGUID());
	elseif self:IsCommunityData() then
		return C_Club.CanResolvePlayerLocationFromClubMessageData(self.communityClubID, self.communityStreamID, self.communityEpoch, self.communityPosition);
	elseif self:IsUnit() then
		return UnitIsHumanPlayer(self:GetUnit());
	end

	return true;
end

function PlayerLocationMixin:IsGUID()
	return self.guid ~= nil;
end

function PlayerLocationMixin:IsBattleNetGUID()
	return self.guid and C_AccountInfo.IsGUIDBattleNetAccountType(self.guid);
end

function PlayerLocationMixin:GetGUID()
	return self.guid or self.communityClubInviterGUID;
end

function PlayerLocationMixin:SetUnit(unit)
	self:ClearAndSetField("unit", unit);
end

function PlayerLocationMixin:IsUnit()
	return self.unit ~= nil;
end

function PlayerLocationMixin:GetUnit()
	return self.unit;
end

function PlayerLocationMixin:SetChatLineID(lineID)
	self:ClearAndSetField("chatLineID", lineID);
end

function PlayerLocationMixin:IsChatLineID()
	return self.chatLineID ~= nil;
end

function PlayerLocationMixin:GetChatLineID()
	return self.chatLineID;
end

function PlayerLocationMixin:SetBattlefieldScoreIndex(index)
	self:ClearAndSetField("battlefieldScoreIndex", index);
end

function PlayerLocationMixin:IsBattlefieldScoreIndex()
	return self.battlefieldScoreIndex ~= nil;
end

function PlayerLocationMixin:GetBattlefieldScoreIndex()
	return self.battlefieldScoreIndex;
end

function PlayerLocationMixin:SetVoiceID(memberID, channelID)
	self:Clear();
	self.voiceMemberID = memberID;
	self.voiceChannelID = channelID;
end

function PlayerLocationMixin:IsVoiceID()
	return self.voiceMemberID ~= nil and self.voiceChannelID ~= nil;
end

function PlayerLocationMixin:GetVoiceID()
	return self.voiceMemberID, self.voiceChannelID;
end

function PlayerLocationMixin:SetBattleNetID(battleNetID)
	self:Clear();
	self.battleNetID = battleNetID;
end

function PlayerLocationMixin:IsBattleNetID()
	return self.battleNetID ~= nil;
end

function PlayerLocationMixin:GetBattleNetID()
	return self.battleNetID;
end

function PlayerLocationMixin:SetCommunityData(clubID, streamID, epoch, position)
	self:Clear();
	self.communityClubID = clubID;
	self.communityStreamID = streamID;
	self.communityEpoch = epoch;
	self.communityPosition = position;
end

function PlayerLocationMixin:IsCommunityData()
	return self.communityClubID ~= nil and self.communityStreamID ~= nil and self.communityEpoch ~= nil and self.communityPosition ~= nil;
end

function PlayerLocationMixin:SetCommunityInvitation(clubID, guid)
	self:Clear();
	self.communityClubID = clubID;
	self.communityClubInviterGUID = guid;
end

function PlayerLocationMixin:IsCommunityInvitation()
	return self.communityClubID ~= nil and self.communityClubInviterGUID ~= nil;
end

--[[private api]]
function PlayerLocationMixin:Clear()
	self.guid = nil;
	self.unit = nil;
	self.chatLineID = nil;
	self.battlefieldScoreIndex = nil;
	self.voiceMemberID = nil;
	self.voiceChannelID = nil;
	self.communityClubID = nil;
	self.communityStreamID = nil;
	self.communityEpoch = nil;
	self.communityPosition = nil;
	self.communityClubInviterGUID = nil;
	self.battleNetID = nil;
end

function PlayerLocationMixin:ClearAndSetField(fieldName, field)
	self:Clear();
	self[fieldName] = field;
end
]==], "run" },
{ "Interface/AddOns/Blizzard_ObjectAPI/Mainline/CampaignChapter.lua", [==[local CampaignChapterMixin = {};

function CampaignChapterMixin:Init(chapterID)
	self.chapterID = chapterID;
	Mixin(self, C_CampaignInfo.GetCampaignChapterInfo(chapterID) or { name = "", description = "", rewardQuestID = 0 });
end

function CampaignChapterMixin:IsComplete()
	if self.isComplete then
		return true;
	end

	self.isComplete = C_QuestLine.IsComplete(self.chapterID);
	return self.isComplete;
end

function CampaignChapterMixin:GetID()
	return self.chapterID;
end

function CampaignChapterMixin:IsInProgress()
	local quests = C_QuestLine.GetQuestLineQuests(self:GetID());
	for index, questID in ipairs(quests) do
		if C_QuestLog.IsOnQuest(questID) or C_QuestLog.IsQuestFlaggedCompleted(questID) then
			return true;
		end
	end

	return false;
end

CampaignChapterCache = ObjectCache_Create(CampaignChapterMixin);]==], "run" },
{ "Interface/AddOns/Blizzard_ObjectAPI/Mainline/Campaign.lua", [==[local CampaignMixin = {};

function CampaignMixin:Init(campaignID)
	self.campaignID = campaignID;
	self.chapterIDs = C_CampaignInfo.GetChapterIDs(campaignID) or {};
	Mixin(self, C_CampaignInfo.GetCampaignInfo(campaignID));
end

function CampaignMixin:GetState()
	return C_CampaignInfo.GetState(self:GetID());
end

function CampaignMixin:IsVisible()
	return self:GetState() ~= Enum.CampaignState.Invalid;
end

function CampaignMixin:IsComplete()
	if self.isComplete then
		return true;
	end

	self.isComplete = self:GetState() == Enum.CampaignState.Complete;
	return self.isComplete;
end

function CampaignMixin:GetCurrentChapterID()
	return C_CampaignInfo.GetCurrentChapterID(self:GetID());
end

function CampaignMixin:GetID()
	return self.campaignID;
end

function CampaignMixin:GetChapterCount()
	return #self.chapterIDs;
end

function CampaignMixin:GetCompletedChapterCount()
	local count = 0;
	for index, chapterID in ipairs (self.chapterIDs) do
		if CampaignChapterCache:Get(chapterID):IsComplete() then
			count = count + 1;
		end
	end

	return count;
end

function CampaignMixin:GetFailureReason()
	return C_CampaignInfo.GetFailureReason(self:GetID());
end

function CampaignMixin:UsesNormalQuestIcons()
	return self.usesNormalQuestIcons;
end

function CampaignMixin:IsContainerCampaign()
	return self.isContainerCampaign;
end

CampaignCache = ObjectCache_Create(CampaignMixin);
]==], "run" },
{ "Interface/AddOns/Blizzard_ObjectAPI/Mainline/Quest.lua", [==[local QuestMixin = {};

function QuestMixin:Init(questID)
	self.questID = questID;
	self:CheckRefresh();

	self.title = "";
	self.requiredMoney = 0;
	self.isRepeatable = false;
	self.isLegendary = false;

	QuestEventListener:AddCallback(questID, function()
		self.title = QuestUtils_GetQuestName(questID);
		self.requiredMoney = C_QuestLog.GetRequiredMoney(questID);
		self.isRepeatable = C_QuestLog.IsRepeatableQuest(questID);
		self.isLegendary = C_QuestInfoSystem.GetQuestClassification(questID) == Enum.QuestClassification.Legendary;
	end);
end

function QuestMixin:CheckRefresh()
	if self.hasQuestLogInfo then
		return;
	end

	local questLogIndex = C_QuestLog.GetLogIndexForQuestID(self.questID); -- may not exist, if it doesn't then you get minimal info
	if questLogIndex then
		local questLogInfo = C_QuestLog.GetInfo(questLogIndex);
		if questLogInfo then
			self.hasQuestLogInfo = true;

			Mixin(self, questLogInfo);

			-- Remove all dynamic data that could become stale
			self.questLogIndex = nil;
			self.isOnMap = nil;
			self.isCollapsed = nil;
			self.hasLocalPOI = nil;
		end
	end
end

function QuestMixin:GetID()
	return self.questID;
end

function QuestMixin:GetQuestLogIndex()
	return C_QuestLog.GetLogIndexForQuestID(self:GetID());
end

function QuestMixin:IsComplete()
	return C_QuestLog.IsComplete(self:GetID());
end

function QuestMixin:IsDisabledForSession()
	return C_QuestLog.IsQuestDisabledForSession(self:GetID());
end

function QuestMixin:IsCampaign()
	return self:GetCampaignID() ~= 0;
end

function QuestMixin:GetCampaignID()
	if self.campaignID == nil then
		self.campaignID = C_CampaignInfo.GetCampaignID(self:GetID());
	end

	return self.campaignID;
end

function QuestMixin:IsCalling()
	if self.isCalling == nil then
		self.isCalling = self:GetQuestClassification() == Enum.QuestClassification.Calling;
	end

	return self.isCalling;
end

function QuestMixin:IsImportant()
	if self.isImportant == nil then
		self.isImportant = C_QuestLog.IsImportantQuest(self:GetID());
	end

	return self.isImportant;
end

function QuestMixin:IsMeta()
	if self.isMeta == nil then
		self.isMeta = C_QuestLog.IsMetaQuest(self:GetID());
	end

	return self.isMeta;
end

function QuestMixin:IsRepeatableQuest()
	return self.isRepeatable;
end

function QuestMixin:IsLegendary()
	return self.isLegendary;
end

function QuestMixin:IsOnMap()
	return C_QuestLog.IsOnMap(self:GetID());
end

function QuestMixin:GetQuestClassification()
	-- This could change at runtime
	return C_QuestInfoSystem.GetQuestClassification(self:GetID());
end

QuestCache = ObjectCache_Create(QuestMixin);]==], "run" },
{ "Interface/AddOns/Blizzard_ObjectAPI/Mainline/UiMapPoint.lua", [==[UiMapPoint = {};

function UiMapPoint.CreateFromCoordinates(mapID, x, y, z)
	local uiMapPoint = { uiMapID = mapID, position = CreateVector2D(x, y), z = z };
	return uiMapPoint;
end

function UiMapPoint.CreateFromVector2D(mapID, position, z)
	local uiMapPoint = { uiMapID = mapID, position = position, z = z };
	return uiMapPoint;
end

function UiMapPoint.CreateFromVector3D(mapID, position)
	local uiMapPoint = { uiMapID = mapID, position = CreateVector2D(position.x, position.y), z = position.z };
	return uiMapPoint;
end]==], "run" },
{ "Interface/AddOns/Blizzard_ObjectAPI/Mainline/CovenantCalling.lua", [==[CovenantCallingMixin = {};

function CovenantCallingMixin:Init(bounty)
	if bounty then
		Mixin(self, bounty);
		self.quest = QuestCache:Get(self.questID);
		self.isOnQuest = C_QuestLog.IsOnQuest(self.questID); -- The only reason it's safe to cache this is that when quests are updated, we rebuild everything.
	end

	self.isLockedToday = bounty == nil;
end

function CovenantCallingMixin:SetIndex(index)
	self.index = index;
end

function CovenantCallingMixin:GetIndex()
	return self.index;
end

function CovenantCallingMixin:IsLocked()
	return self.isLockedToday;
end

function CovenantCallingMixin:IsActive()
	return self.isOnQuest;
end

function CovenantCallingMixin:GetState()
	if self:IsLocked() then
		return Enum.CallingStates.QuestCompleted;
	elseif self:IsActive() then
		return Enum.CallingStates.QuestActive;
	else
		return Enum.CallingStates.QuestOffer;
	end
end

function CovenantCallingMixin:GetIcon(covenantData)
	if self:IsLocked() or self.icon == 0 then
		return ("Interface/Pictures/Callings-%s-Head-Disable"):format(covenantData.textureKit);
	end

	return self.icon;
end

function CovenantCallingMixin:GetBang()
	local state = self:GetState();
	if state == Enum.CallingStates.QuestActive and self.quest:IsComplete() then
		return "Callings-Turnin";
	elseif state == Enum.CallingStates.QuestOffer then
		return "Callings-Available";
	end

	return nil;
end

function CovenantCalling_Create(bounty)
	return CreateAndInitFromMixin(CovenantCallingMixin, bounty);
end

local CallingsUpdater = CreateFrame("Frame");
CallingsUpdater:SetScript("OnEvent", function(self, event, ...)
	if event == "COVENANT_CALLINGS_UPDATED" then
		self:OnCallingsUpdated(...)
	elseif event == "QUEST_TURNED_IN" then
		local questID = ...;
		if C_QuestLog.IsQuestCalling(questID) then
			self:Request();
		end
	end
end);

CallingsUpdater:RegisterEvent("COVENANT_CALLINGS_UPDATED");
CallingsUpdater:RegisterEvent("QUEST_TURNED_IN");

function CallingsUpdater:OnCallingsUpdated(callings)
	self.completedCount = 0;
	self.availableCount = 0;
	self.callingsUnlocked = C_CovenantCallings.AreCallingsUnlocked();
	self.callings = callings;

	if self.callingsUnlocked then
		for index = 1, Constants.Callings.MaxCallings do
			local calling = callings[index];
			if calling then
				if not C_QuestLog.IsOnQuest(calling.questID) then
					self.availableCount = self.availableCount + 1;
				end
			else
				self.completedCount = self.completedCount + 1;
			end
		end
	end

	EventRegistry:TriggerEvent("CovenantCallings.CallingsUpdated", self.callings, self.completedCount, self.availableCount);
end

function CallingsUpdater:Request()
	local now = GetTime();
	if not self.lastRequestTime or now - self.lastRequestTime > 1 then
		self.lastRequestTime = now;
		C_CovenantCallings.RequestCallings();
	end
end

function CovenantCalling_CheckCallings()
	CallingsUpdater:Request();
end

function CovenantCalling_GetCompletedCount()
	return CallingsUpdater.completedCount or 0;
end

function CovenantCalling_GetAvailableCount()
	return CallingsUpdater.availableCount or 0;
end

function CovenantCalling_AreCallingsUnlocked()
	return CallingsUpdater.callingsUnlocked;
end]==], "run" },
}
