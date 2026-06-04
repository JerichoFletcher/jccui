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

return layout
