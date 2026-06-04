local Renderer = require("jccui.renderer")
local Rect = require("jccui.rect")
local StateManager = require("jccui.state")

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

return Screen
