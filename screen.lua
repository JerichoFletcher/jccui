local Renderer = require("jccui.renderer")
local Rect = require("jccui.rect")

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
        local currRect --[[@type Rect]]
        local remainingSpace = Rect.new { rect }

        local w, h = remainingSpace:getSize()
        local fillSize, split
        if node.flexDirection == "row" then
            fillSize = (w - fixedTotalSize) / fillChildCount
            split = Rect.splitLeft
        else
            fillSize = (h - fixedTotalSize) / fillChildCount
            split = Rect.splitTop
        end

        local resolvedChildCount = 0
        for _, child in ipairs(node.children) do
            if child.style.enabled then
                resolvedChildCount = resolvedChildCount + 1
                local sizeOpt = child.style.size
                local size = sizeOpt.type == "fixed" and sizeOpt.value or fillSize

                if resolvedChildCount < activeChildCount then
                    currRect, remainingSpace = split(remainingSpace, size)
                else
                    currRect = remainingSpace
                end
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
--- @field root LayoutNode
--- @field renderer Renderer
--- @field inputSource "term" | "monitor"
local Screen = {}
Screen.__index = Screen

--- @param root LayoutNode
--- @param peripheralName string?
function Screen.mount(root, peripheralName)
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
        root = root,
        renderer = Renderer.new(temp.redirect),
        inputSource = temp.inputSource,
    }, Screen)
end

--- @return BoundsTable
function Screen:resolveBounds()
    local w, h = self.renderer:getSize()
    local rect = Rect.new { left = 1, top = 1, right = w, bottom = h }
    local resolvedTable = {}
    resolveNode(self.root, rect, 1, resolvedTable)
    return resolvedTable
end

function Screen:render()
    self.renderer:clear(colors.black)
    local nodeBounds = self:resolveBounds()
    for _, layerNodes in ipairs(nodeBounds) do
        for node, rect in pairs(layerNodes) do
            renderNode(self.renderer, node, rect)
        end
    end
end

return Screen
