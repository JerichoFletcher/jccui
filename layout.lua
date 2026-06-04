local layout = {}

--- @alias Size
--- | { type: "fixed", value: number }
--- | { type: "fill" }

--- @param n number
--- @return Size
function layout.fixed(n)
    return { type = "fixed", value = n }
end

--- @return Size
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

--- @class LayoutNode
--- @field style Style
--- @field render fun(self: LayoutNode, r: Renderer, rect: Rect)
--- @field onClick fun(self: LayoutNode, buttonCode: number)?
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

--- @param args { style: StyleOptions?, [integer]: LayoutNode }
--- @return FlexNode
function layout.row(args)
    return setmetatable({
        style = layout.style(args.style),
        flexDirection = "row",
        children = collectIChildren(args),
    }, FlexNode)
end

--- @param args { style: StyleOptions?, [integer]: LayoutNode }
--- @return FlexNode
function layout.col(args)
    return setmetatable({
        style = layout.style(args.style),
        flexDirection = "col",
        children = collectIChildren(args),
    }, FlexNode)
end

return layout
