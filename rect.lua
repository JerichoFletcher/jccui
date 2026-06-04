local mathf = require("jccui.mathf")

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

return Rect
