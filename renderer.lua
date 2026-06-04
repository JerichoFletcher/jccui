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

return Renderer
