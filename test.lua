local jccui = require("jccui")
local L, Screen = jccui.layout, jccui.screen

local root = L.col {
    L.row { style = { bgColor = colors.red, size = L.fixed(2) } },
    L.row {
        L.col { style = { bgColor = colors.green } },
        L.col { style = { bgColor = colors.lime } },
    },
    L.row {
        style = { size = L.fixed(2) },
        L.col { style = { bgColor = colors.blue } },
        L.col { style = { bgColor = colors.cyan } },
        L.col { style = { bgColor = colors.lightBlue } },
    },
}

local screen = Screen.mount(root, ...)
screen:render()
