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

return StateManager
