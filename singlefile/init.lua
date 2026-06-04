local mathf = {}

--- @param x number
function mathf.round(x)
    local n, f = math.modf(x)
    if f < 0.5 then return n else return n + 1 end
end

--- @class Rect
--- @field left number
--- @field right number
--- @field top number
--- @field bottom number
local Rect = {}
Rect.__index = Rect

--- @param args
--- | { left: number, right: number, top: number, bottom: number }
--- | { left: number?, right: number?, top: number?, bottom: number?, [1]: Rect }
--- @return Rect
function Rect.new(args)
    local rect = {
        left = args.left or args[1].left,
        right = args.right or args[1].right,
        top = args.top or args[1].top,
        bottom = args.bottom or args[1].bottom,
    }

    if rect.left > rect.right then rect.left, rect.right = rect.right, rect.left end
    if rect.top > rect.bottom then rect.top, rect.bottom = rect.bottom, rect.top end

    return setmetatable(rect, Rect)
end

--- @return number width
--- @return number height
function Rect:getSize()
    return self.right - self.left + 1, self.bottom - self.top + 1
end

--- @return number centerX
--- @return number centerY
function Rect:getCenter()
    return (self.left + self.right) / 2, (self.top + self.bottom) / 2
end

--- @return Rect
function Rect:round()
    return Rect.new {
        left = mathf.round(self.left),
        right = mathf.round(self.right),
        top = mathf.round(self.top),
        bottom = mathf.round(self.bottom),
    }
end

--- @param x number
--- @param y number
--- @return boolean
function Rect:contains(x, y)
    return self.left <= x and x <= self.right and self.top <= y and y <= self.bottom
end

--- @param leftWidth number
--- @return Rect left
--- @return Rect? right
function Rect:splitLeft(leftWidth)
    local w, _ = self:getSize()
    if leftWidth <= 0 then error("Invalid split size " .. leftWidth .. " vs. rect width " .. w, 0) end
    if leftWidth >= w then return Rect.new { self }, nil end
    return Rect.new { self, right = self.left + leftWidth - 1 }, Rect.new { self, left = self.left + leftWidth }
end

--- @param topWidth number
--- @return Rect top
--- @return Rect? bottom
function Rect:splitTop(topWidth)
    local _, h = self:getSize()
    if topWidth <= 0 then error("Invalid split size " .. topWidth .. " vs. rect height " .. h, 0) end
    if topWidth >= h then return Rect.new { self }, nil end
    return Rect.new { self, bottom = self.top + topWidth - 1 }, Rect.new { self, top = self.top + topWidth }
end

--- @class Renderer
--- @field rd Redirect
local Renderer = {}
Renderer.__index = Renderer

--- @param redirect Redirect
--- @return Renderer
function Renderer.new(redirect)
    return setmetatable({
        rd = redirect,
    }, Renderer)
end

--- @return integer width
--- @return integer height
function Renderer:getSize()
    local w, h = self.rd.getSize()
    return w, h
end

--- @param color number
function Renderer:clear(color)
    self.rd.setBackgroundColor(color)
    self.rd.clear()
end

--- @param rect Rect
--- @param color number
function Renderer:fill(rect, color)
    local w, _ = rect:getSize()

    self.rd.setBackgroundColor(color)
    for row = rect.top, rect.bottom, 1 do
        self.rd.setCursorPos(rect.left, row)
        self.rd.write(string.rep(" ", w))
    end
end

--- @param x number
--- @param y number
--- @param fgColor number
--- @param bgColor number
--- @param text string
function Renderer:drawText(x, y, fgColor, bgColor, text)
    self.rd.setTextColor(fgColor)
    self.rd.setBackgroundColor(bgColor)
    self.rd.setCursorPos(x, y)
    self.rd.write(text)
end

local layout = {}

local function defaultStr() return "" end

--- @param x any
--- @return Getter
local function toGetter(x)
    return type(x) == "function" and x or function() return x end
end

--- @alias SizeFixed { type: "fixed", value: number }
--- @alias SizeFill { type: "fill" }
--- @alias Size
--- | SizeFixed
--- | SizeFill

--- Nodes will have a fixed size of n cells.
--- @param n number
--- @return SizeFixed
function layout.fixed(n)
    return { type = "fixed", value = n }
end

--- Nodes will fill the maximum amount of available space, divided evenly with other `fill` nodes.
--- @return SizeFill
function layout.fill()
    return { type = "fill" }
end

--- @class Style
--- @field enabled boolean
--- @field size Size
--- @field fgColor number
--- @field bgColor number

--- @class StyleOptions
--- @field enabled boolean?
--- @field size Size?
--- @field fgColor number?
--- @field bgColor number?

--- Creates a style configuration from the given options.
--- @param args StyleOptions?
--- @return Style
function layout.style(args)
    local enabled = true if args and args.enabled ~= nil then enabled = args.enabled end

    return {
        enabled = enabled,
        size = args and args.size or layout.fill(),
        fgColor = args and args.fgColor or colors.white,
        bgColor = args and args.bgColor or colors.gray,
    }
end

--- @param args table
local function collectIChildren(args)
    local t = {}
    for i, v in ipairs(args) do
        t[i] = v
    end
    return t
end

--- @alias onClickCallback fun(self: LayoutNode, buttonCode: number)

--- @class LayoutNode
--- @field style Style
--- @field render fun(self: LayoutNode, r: Renderer, rect: Rect)
--- @field onClick onClickCallback?
local LayoutNode = { render = function(_, _) end }
LayoutNode.__index = LayoutNode

--- @class MultichildNode : LayoutNode
--- @field children LayoutNode[]
local MultichildNode = setmetatable({}, LayoutNode)
MultichildNode.__index = MultichildNode

--- @class FlexNode : MultichildNode
--- @field flexDirection "row" | "col"
local FlexNode = setmetatable({}, MultichildNode)
FlexNode.__index = FlexNode

--- @param r Renderer
--- @param rect Rect
function FlexNode:render(r, rect)
    r:fill(rect, self.style.bgColor)
end

--- @class LabelNode : LayoutNode
--- @field text Getter
local LabelNode = setmetatable({}, LayoutNode)
LabelNode.__index = LabelNode

--- @param r Renderer
--- @param rect Rect
function LabelNode:render(r, rect)
    local x, y = rect:getCenter()
    r:fill(rect, self.style.bgColor)
    r:drawText(x - #self.text() / 2, y, self.style.fgColor, self.style.bgColor, self.text())
end

--- Creates a flex node that arranges its child nodes horizontally.
--- @param args { style: StyleOptions?, [integer]: LayoutNode }
--- @return FlexNode
function layout.row(args)
    return setmetatable({
        style = layout.style(args.style),
        flexDirection = "row",
        children = collectIChildren(args),
    }, FlexNode)
end

--- Creates a flex node that arranges its child nodes vertically.
--- @param args { style: StyleOptions?, [integer]: LayoutNode }
--- @return FlexNode
function layout.col(args)
    return setmetatable({
        style = layout.style(args.style),
        flexDirection = "col",
        children = collectIChildren(args),
    }, FlexNode)
end

--- Creates a node that displays a given text, optionally from a state getter.
--- @param args { style: StyleOptions?, [1]: string|Getter? }
--- @return LabelNode
function layout.label(args)
    return setmetatable({
        style = layout.style(args.style),
        text = args[1] and toGetter(args[1]) or defaultStr,
    }, LabelNode)
end

--- Creates a node that responds to a click.
--- @param args { style: StyleOptions?, [1]: string|Getter?, onClick: onClickCallback? }
--- @return LabelNode
function layout.button(args)
    return setmetatable({
        style = layout.style(args.style),
        text = args[1] and toGetter(args[1]) or defaultStr,
        onClick = args.onClick,
    }, LabelNode)
end

--- @alias BoundsTable { [integer]: { [LayoutNode]: Rect } }

--- @param node LayoutNode
--- @param rect Rect
--- @param depth integer
--- @param resolvedTable BoundsTable
local function resolveNode(node, rect, depth, resolvedTable)
    if resolvedTable[node] ~= nil then return end

    if node.children == nil then
        if resolvedTable[depth] == nil then resolvedTable[depth] = {} end
        resolvedTable[depth][node] = rect:round()
        return
    end

    node = node --[[@as MultichildNode]]
    local activeChildCount = 0
    local fillChildCount = 0
    local fixedTotalSize = 0
    for _, child in ipairs(node.children) do
        if child.style.enabled then
            if child.style.size.type == "fill" then
                fillChildCount = fillChildCount + 1
            elseif child.style.size.type == "fixed" then
                fixedTotalSize = fixedTotalSize + child.style.size.value
            end
            activeChildCount = activeChildCount + 1
        end
    end

    if node.flexDirection ~= nil then
        node = node --[[@as FlexNode]]

        local w, h = rect:getSize()
        local fillSize, split
        if node.flexDirection == "row" then
            fillSize = (w - fixedTotalSize) / fillChildCount
            split = Rect.splitLeft
        else
            fillSize = (h - fixedTotalSize) / fillChildCount
            split = Rect.splitTop
        end

        local currRect --[[@type Rect]]
        local remainingSpace = Rect.new { rect } --[[@type Rect?]]
        local resolvedChildCount = 0
        for _, child in ipairs(node.children) do
            if remainingSpace == nil then break end
            if child.style.enabled then
                resolvedChildCount = resolvedChildCount + 1
                local sizeOpt = child.style.size
                local size = sizeOpt.type == "fixed" and sizeOpt.value or fillSize

                currRect, remainingSpace = split(remainingSpace, size)
                resolveNode(child, currRect, depth + 1, resolvedTable)
            end
        end
    else error("Unknown multichild node", 0) end

    if resolvedTable[depth] == nil then resolvedTable[depth] = {} end
    resolvedTable[depth][node] = rect:round()
end

--- @param r Renderer
--- @param node LayoutNode
--- @param rect Rect
local function renderNode(r, node, rect)
    node:render(r, rect)
end

--- @class Screen
--- @field isRunning boolean
--- @field root LayoutNode
--- @field states StateManager
--- @field renderer Renderer
--- @field inputSource "term" | "monitor"
--- @field peripheralName string?
--- @field boundsTable BoundsTable
local Screen = {}
Screen.__index = Screen

--- Creates a screen mount using a layout, that can target a computer terminal or a monitor.
--- @param root LayoutNode
--- @param states StateManager?
--- @param peripheralName string?
function Screen.mount(root, states, peripheralName)
    local temp = {
        redirect = term.current(),
        inputSource = "term",
    }

    if peripheralName then
        local p = peripheral.wrap(peripheralName) or error("Peripheral '" .. peripheralName .. "' not found", 0)
        if not peripheral.hasType(p, "monitor") then error("Peripheral '" .. peripheralName .. "' is not a monitor", 0) end

        temp.redirect = p --[[@as Redirect]]
        temp.inputSource = "monitor"
    end

    return setmetatable({
        isRunning = false,
        root = root,
        states = states or StateManager.new(),
        renderer = Renderer.new(temp.redirect),
        inputSource = temp.inputSource,
        peripheralName = peripheralName,
        boundsTable = {},
    }, Screen)
end

--- Calculates the rect bounds of each node in the layout tree. Not recommended to call outside of `Screen:mainLoop()`.
function Screen:resolveBounds()
    local w, h = self.renderer:getSize()
    local rect = Rect.new { left = 1, top = 1, right = w, bottom = h }
    local resolvedTable = {}
    resolveNode(self.root, rect, 1, resolvedTable)
    self.boundsTable = resolvedTable
end

--- Renders the layout onto the screen. Not recommended to call outside of `Screen:mainLoop()`.
function Screen:render()
    self.renderer:clear(colors.black)
    for _, layerNodes in ipairs(self.boundsTable) do
        for node, rect in pairs(layerNodes) do
            renderNode(self.renderer, node, rect)
        end
    end
end

--- Dispatches an event that will be handled by the screen. Not recommended to call outside of `Screen:mainLoop()`.
--- @param event { [1]: string, [integer]: any }
function Screen:dispatchEvent(event)
    if event[1] == "jccui_click" then
        local buttonCode, x, y = event[2], event[3], event[4]
        for _, layer in ipairs(self.boundsTable) do
            for node, rect in pairs(layer) do
                if rect:contains(x, y) and node.onClick then
                    node:onClick(buttonCode)
                end
            end
        end

    elseif event[1] == "terminate" then
        self.isRunning = false
    elseif event[1] == "mouse_click" and self.inputSource == "term" then
        local buttonCode, x, y = event[2], event[3], event[4]
        os.queueEvent("jccui_click", buttonCode, x, y)
    elseif event[1] == "monitor_touch" and self.inputSource == "monitor" then
        local id, x, y = event[2], event[3], event[4]
        if id == self.peripheralName then
            os.queueEvent("jccui_click", 1, x, y)
        end
    end
end

--- Runs the main loop of the application. Only returns when the application is terminated.
function Screen:mainLoop()
    self.isRunning = true
    while self.isRunning do
        self:resolveBounds()
        self:render()

        local event = { os.pullEventRaw() }
        self:dispatchEvent(event)
    end
end

--- @alias Getter fun(): any
--- @alias Setter fun(value: any)

--- @class StateManager
--- @field states { [integer]: any }
--- @field nextId integer
local StateManager = {}
StateManager.__index = StateManager

--- Creates a new state manager.
--- @return StateManager
function StateManager.new()
    return setmetatable({
        states = {},
        nextId = 1,
    }, StateManager)
end

--- Creates a unique state and returns a pair of accessor functions.
--- @param initValue any
--- @return Getter getter
--- @return Setter setter
function StateManager:use(initValue)
    local id = self.nextId
    self.nextId = self.nextId + 1

    self.states[id] = initValue
    return function() return self.states[id] end, function(y) self.states[id] = y end
end

return {
    layout = layout,
    screen = Screen,
    state = StateManager,
}
