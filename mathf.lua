local mathf = {}

--- @param x number
function mathf.round(x)
    local n, f = math.modf(x)
    if f < 0.5 then return n else return n + 1 end
end

return mathf
