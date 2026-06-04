local jccui = require("jccui")
local L, Screen, S = jccui.layout, jccui.screen, jccui.state

local states = S.new()
local itemStyle = { size = L.fixed(2), bgColor = colors.lime }
local getActiveItem, setActiveItem = states:use("No items")

local root = L.col {
    L.label { "Header", style = { size = L.fixed(3), bgColor = colors.red } },
    L.row {
        L.col {
            style = { bgColor = colors.green },
            L.button { "Button 1", onClick = function() setActiveItem("Item 1") end, style = itemStyle },
            L.button { "Button 2", onClick = function() setActiveItem("Item 2") end, style = itemStyle },
            L.button { "Button 3", onClick = function() setActiveItem("Item 3") end, style = itemStyle },
        },
        L.label { function() return "Selected: " .. getActiveItem() end, style = { bgColor = colors.orange } },
    },
    L.row {
        style = { size = L.fixed(3) },
        L.label { "Footer Left", style = { bgColor = colors.blue } },
        L.label { "Footer Right", style = { bgColor = colors.lightBlue } },
    },
}

local screen = Screen.mount(root, states, ...)
screen:mainLoop()
