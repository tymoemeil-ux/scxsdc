-- Obsidian v1.0.0 (bundled from source, MIT) — https://github.com/veraci-ty/obsidian
-- Reactive UI library (Fusion/Vide-like). Bundled offline for vendoring as a ModuleScript.
--!nocheck
--!optimize 2
local __obmods = {}
local __obcache = {}
local function __obreq(id)
	local c = __obcache[id]
	if c then return c.v end
	local m = __obmods[id]
	if not m then error('Obsidian bundle: missing module '..tostring(id)) end
	local v = m()
	__obcache[id] = { v = v }
	return v
end

__obmods["Reactive"] = function()
export type Source<T> = (() -> T) & ((T) -> T)
export type State<T> = {
	get: (State<T>) -> T,
	set: (State<T>, T) -> (),
	update: (State<T>, (T) -> T) -> (),
	source: Source<T>,
}

type Node = {
	cache: any,
	effect: ((any) -> any)?,
	deps: { [SourceNode]: boolean },
	owner: Node?,
	owned: { Node }?,
	cleanups: { () -> () }?,
	dirty: boolean,
}

type SourceNode = {
	cache: any,
	children: { [Node]: boolean },
}

local scopeStack: { Node } = {}
local updateQueue: { Node } = {}
local updateSet: { [Node]: boolean } = {}
local batching = false
local batchDepth = 0

local function getCurrentScope(): Node?
	return scopeStack[#scopeStack]
end

local function pushScope(node: Node)
	table.insert(scopeStack, node)
end

local function popScope()
	table.remove(scopeStack)
end

local function addCleanup(node: Node, fn: () -> ())
	if node.cleanups then
		table.insert(node.cleanups, fn)
	else
		node.cleanups = { fn }
	end
end

local function flushCleanups(node: Node)
	if node.cleanups then
		for _, fn in node.cleanups do
			pcall(fn)
		end
		table.clear(node.cleanups)
	end
end

local function unsubscribe(node: Node)
	for dep in node.deps do
		dep.children[node] = nil
	end
	table.clear(node.deps)
end

local function destroyNode(node: Node)
	flushCleanups(node)
	unsubscribe(node)
	if node.owner and node.owner.owned then
		local idx = table.find(node.owner.owned, node)
		if idx then
			local n = #node.owner.owned
			node.owner.owned[idx] = node.owner.owned[n]
			node.owner.owned[n] = nil
		end
	end
	if node.owned then
		while node.owned[1] do
			destroyNode(node.owned[1])
		end
	end
	node.owner = nil
end

local function destroyOwned(node: Node)
	if node.owned then
		while node.owned[1] do
			destroyNode(node.owned[1])
		end
	end
end

local function evaluateNode(node: Node)
	if not node.effect then
		return false
	end
	local oldCache = node.cache
	flushCleanups(node)
	destroyOwned(node)
	unsubscribe(node)
	pushScope(node)
	local ok, result = pcall(node.effect, node.cache)
	popScope()
	if ok then
		node.cache = result
		node.dirty = false
	end
	return oldCache ~= node.cache
end

local function queueNode(node: Node)
	if not updateSet[node] then
		updateSet[node] = true
		table.insert(updateQueue, node)
	end
end

local function flushQueue()
	local i = 1
	while i <= #updateQueue do
		local node = updateQueue[i]
		updateSet[node] = nil
		if node.owner and node.dirty then
			if evaluateNode(node) then
				for child in node.deps do
					if child.children then
						for c in child.children do
							if c.effect then
								c.dirty = true
								queueNode(c)
							end
						end
					end
				end
			end
		end
		i += 1
	end
	table.clear(updateQueue)
end

local function notifyChildren(srcNode: SourceNode)
	for child in srcNode.children do
		child.dirty = true
		queueNode(child)
	end
	if not batching then
		flushQueue()
	end
end

local function source<T>(initial: T): Source<T>
	local node: SourceNode = {
		cache = initial,
		children = {},
	}
	local function fn(...): T
		if select("#", ...) == 0 then
			local scope = getCurrentScope()
			if scope then
				node.children[scope] = true
				scope.deps[node] = true
			end
			return node.cache
		end
		local newValue = ... :: T
		if node.cache == newValue and (type(newValue) ~= "table" or table.isfrozen(newValue)) then
			return newValue
		end
		node.cache = newValue
		notifyChildren(node)
		return newValue
	end
	return fn
end

local function root<T>(fn: () -> T): (T, () -> ())
	local node: Node = {
		cache = nil,
		effect = nil,
		deps = {},
		owner = nil,
		owned = nil,
		cleanups = nil,
		dirty = false,
	}
	pushScope(node)
	local result = fn()
	popScope()
	return result, function()
		destroyNode(node)
	end
end

local function effect(fn: () -> ()): () -> ()
	local owner = getCurrentScope()
	local node: Node = {
		cache = nil,
		effect = function()
			fn()
			return nil
		end,
		deps = {},
		owner = owner,
		owned = nil,
		cleanups = nil,
		dirty = true,
	}
	if owner then
		if owner.owned then
			table.insert(owner.owned, node)
		else
			owner.owned = { node }
		end
	end
	evaluateNode(node)
	return function()
		destroyNode(node)
	end
end

local function derive<T>(fn: () -> T): () -> T
	local owner = getCurrentScope()
	local node: Node = {
		cache = nil :: any,
		effect = function()
			return fn()
		end,
		deps = {},
		owner = owner,
		owned = nil,
		cleanups = nil,
		dirty = true,
	}
	if owner then
		if owner.owned then
			table.insert(owner.owned, node)
		else
			owner.owned = { node }
		end
	end
	evaluateNode(node)
	return function(): T
		local scope = getCurrentScope()
		if scope then
			for dep in node.deps do
				dep.children[scope] = true
				scope.deps[dep] = true
			end
		end
		if node.dirty then
			evaluateNode(node)
		end
		return node.cache
	end
end

local function Value<T>(initial: T): State<T>
	local src = source(initial)
	return {
		get = function(self): T
			return src()
		end,
		set = function(self, value: T)
			src(value)
		end,
		update = function(self, fn: (T) -> T)
			src(fn(src()))
		end,
		source = src,
	}
end

local function computed<T>(fn: () -> T): () -> T
	return derive(fn)
end

local function peek<T>(value: (() -> T) | State<T>): T
	local prev = scopeStack[#scopeStack]
	scopeStack[#scopeStack] = nil
	local result: T
	if type(value) == "function" then
		result = (value :: () -> T)()
	else
		result = (value :: State<T>):get()
	end
	if prev then
		scopeStack[#scopeStack + 1] = prev
	end
	return result
end

local function untrack<T>(fn: () -> T): T
	local prev = scopeStack[#scopeStack]
	scopeStack[#scopeStack] = nil
	local result = fn()
	if prev then
		scopeStack[#scopeStack + 1] = prev
	end
	return result
end

local function batch(fn: () -> ())
	batchDepth += 1
	if batchDepth == 1 then
		batching = true
	end
	local ok, err = pcall(fn)
	batchDepth -= 1
	if batchDepth == 0 then
		batching = false
		flushQueue()
	end
	if not ok then
		error(err, 2)
	end
end

local function cleanup(fn: () -> ())
	local scope = getCurrentScope()
	if scope then
		addCleanup(scope, fn)
	end
end

return {
	source = source,
	derive = derive,
	effect = effect,
	Value = Value,
	computed = computed,
	peek = peek,
	untrack = untrack,
	batch = batch,
	root = root,
	cleanup = cleanup,
}

end

__obmods["Util"] = function()
@native
local function map<T, U>(list: { T }, fn: (T, number) -> U): { U }
	local out = table.create(#list)
	for i, v in ipairs(list) do
		out[i] = fn(v, i)
	end
	return out
end

@native
local function compact<T>(list: { T? }): { T }
	local out = {}
	for _, v in ipairs(list) do
		if v ~= nil then
			table.insert(out, v :: T)
		end
	end
	return out
end

return {
	map = map,
	compact = compact,
}

end

__obmods["Spring"] = function()
local RunService = game:GetService("RunService")
local Reactive = __obreq("Reactive")

type Source<T> = Reactive.Source<T>
type State<T> = Reactive.State<T>

type SpringState = {
	getTarget: () -> any,
	current: any,
	target: any,
	period: number,
	damping: number,
	output: Source<any>,
}

local springs: { SpringState } = {}
local heartbeat: RBXScriptConnection? = nil

@native
local function lerp(a, b, t)
	if typeof(a) == "number" then
		return a + (b - a) * t
	end
	if typeof(a) == "Color3" then
		return a:Lerp(b, t)
	end
	if typeof(a) == "UDim2" then
		return a:Lerp(b, t)
	end
	if typeof(a) == "Vector2" then
		return a:Lerp(b, t)
	end
	if typeof(a) == "Vector3" then
		return a:Lerp(b, t)
	end
	return b
end

--[[
TODO: stress test this make sure i dont get any nan values, might optimize if this does end up running every frame which i assume it would. 

Maybe clamp alpha: alpha = math.clamp(alpha, 0, 1)?
idk man
--]]
@native
local function stepSprings(dt: number)
	for _, s in springs do
		s.target = s.getTarget()
		local speed = 1 / math.max(s.period, 0.001)
		local alpha = 1 - math.exp(-speed * dt * s.damping)
		s.current = lerp(s.current, s.target, alpha)
		s.output(s.current)
	end
end

local function ensureHeartbeat()
	if heartbeat then
		return
	end
	heartbeat = RunService.Heartbeat:Connect(stepSprings)
end

local function spring<T>(input: (() -> T) | State<T>, period: number?, damping: number?)
	local getter = if type(input) == "function"
		then input :: () -> T
		else function()
			return (input :: State<T>):get()
		end
	local initial = getter()
	local out = Reactive.source(initial)
	local state: SpringState = {
		getTarget = getter,
		current = initial,
		target = initial,
		period = period or 0.35,
		damping = damping or 0.8,
		output = out,
	}
	table.insert(springs, state)
	ensureHeartbeat()
	return function()
		return out()
	end
end

return {
	spring = spring,
}

end

__obmods["Instance"] = function()
local Reactive = __obreq("Reactive")

local Children = {}
local Parent = {}
local OnDestroy = {}
local Ref = {}

export type ComponentProps<T> = T & {
	[any]: any,
}

export type InstanceClassName = 
| "ScreenGui"
| "SurfaceGui"
| "BillboardGui"
| "Frame"
| "TextButton"
| "TextLabel"
| "ImageButton"
| "ImageLabel"
| "ScrollingFrame"
| "ViewportFrame"
| "CanvasGroup"
| "UICorner"
| "UIStroke"
| "UIGradient"
| "UIGridLayout"
| "UIListLayout"
| "UIPadding"
| "UISizeConstraint"
| "UIAspectRatioConstraint"
| "UITextSizeConstraint"
| "TextBox"
| string

export type EstablishedComponentName = string

export type ComponentName = InstanceClassName | EstablishedComponentName

local registry: { [string]: (props: { [any]: any }) -> Instance } = {}
local ctorCache: { [string]: (props: { [any]: any }) -> Instance } = {}

local function applyProps(instance: Instance, props: { [any]: any }): { () -> () }
	local cleanups = {}
	for key, value in props do
		if key == Children then
			local children = value :: { Instance }
			for i = 1, #children do
				children[i].Parent = instance
			end
		elseif key == Parent then
			if type(value) == "function" then
				local stop = Reactive.effect(function()
					instance.Parent = value()
				end)
				table.insert(cleanups, stop)
			else
				instance.Parent = value
			end
		elseif key == OnDestroy then
			table.insert(cleanups, value)
		elseif key == Ref then
			if type(value) == "function" then
				value(instance)
			else
				value:set(instance)
			end
		elseif type(key) == "number" then
			local child = value
			if typeof(child) == "Instance" then
				child.Parent = instance
			elseif type(child) == "function" then
				local stop = Reactive.effect(function()
					local result = child()
					if type(result) == "table" then
						for _, c in result do
							if typeof(c) == "Instance" then
								c.Parent = instance
							end
						end
					elseif typeof(result) == "Instance" then
						result.Parent = instance
					end
				end)
				table.insert(cleanups, stop)
			elseif type(child) == "table" then
				for _, c in child do
					if typeof(c) == "Instance" then
						c.Parent = instance
					end
				end
			end
		else
			local prop = (instance :: any)[key]
			if typeof(prop) == "RBXScriptSignal" then
				local conn = prop:Connect(value)
				table.insert(cleanups, function()
					conn:Disconnect()
				end)
			elseif type(value) == "function" then
				local stop = Reactive.effect(function()
					(instance :: any)[key] = value()
				end)
				table.insert(cleanups, stop)
			else
				(instance :: any)[key] = value
			end
		end
	end
	return cleanups
end

local function createCtor(className: string): (props: { [any]: any }) -> Instance
	return function(props: { [any]: any }): Instance
		local instance = Instance.new(className)
		local cleanups = applyProps(instance, props)
		if #cleanups > 0 then
			instance.Destroying:Once(function()
				for i = 1, #cleanups do
					cleanups[i]()
				end
			end)
		end
		return instance
	end
end

setmetatable(ctorCache, {
	__index = function(self, className: string)
		local ctor = createCtor(className)
		rawset(self, className, ctor)
		return ctor
	end,
})

local function New(className: InstanceClassName)
	return ctorCache[className]
end

local function new(className: ComponentName)
	local established = registry[className]
	if established then
		return established
	end
	return ctorCache[className]
end

local function establish<T>(name: string, factory: (props: ComponentProps<T>) -> Instance): (props: ComponentProps<T>) -> Instance
	registry[name] = factory :: (props: { [any]: any }) -> Instance
	return factory
end

local function mount(render: () -> Instance, parent: Instance): Instance
	local instance, cleanup = Reactive.root(function()
		return render()
	end)
	instance.Parent = parent
	instance.Destroying:Once(function()
		cleanup()
	end)
	return instance
end

local function apply(instance: Instance): (props: { [any]: any }) -> Instance
	return function(props: { [any]: any }): Instance
		local cleanups = applyProps(instance, props)
		if #cleanups > 0 then
			instance.Destroying:Once(function()
				for i = 1, #cleanups do
					cleanups[i]()
				end
			end)
		end
		return instance
	end
end

return {
	New = New,
	new = new,
	Children = Children,
	Parent = Parent,
	OnDestroy = OnDestroy,
	Ref = Ref,
	mount = mount,
	attach = mount,
	establish = establish,
	apply = apply,
}

end

__obmods["core"] = function()
local Reactive = __obreq("Reactive")
local Instance = __obreq("Instance")
local Spring = __obreq("Spring")
local Util = __obreq("Util")

export type Source<T> = Reactive.Source<T>
export type State<T> = Reactive.State<T>
export type Factory = (props: { [any]: any }) -> Instance

local Obsidian = {
	Source = (nil :: any) :: Source<any>,
	State = (nil :: any) :: State<any>,
	source = Reactive.source,
	derive = Reactive.derive,
	effect = Reactive.effect,
	computed = Reactive.computed,
	Value = Reactive.Value,
	peek = Reactive.peek,
	untrack = Reactive.untrack,
	batch = Reactive.batch,
	root = Reactive.root,
	cleanup = Reactive.cleanup,
	New = Instance.New,
	new = Instance.new,
	Children = Instance.Children,
	Parent = Instance.Parent,
	OnDestroy = Instance.OnDestroy,
	Ref = Instance.Ref,
	mount = Instance.mount,
	attach = Instance.attach,
	apply = Instance.apply,
	spring = Spring.spring,
	map = Util.map,
	compact = Util.compact,
}

function Obsidian:Establish(name: string, factory: Factory)
	return Instance.establish(name, factory)
end

return Obsidian

end

return __obreq("core")