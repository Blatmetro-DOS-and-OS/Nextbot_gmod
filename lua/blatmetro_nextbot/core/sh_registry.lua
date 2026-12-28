BlatmetroNextBot = BlatmetroNextBot or {}
BlatmetroNextBot.Behaviors = BlatmetroNextBot.Behaviors or {}
BlatmetroNextBot.States = BlatmetroNextBot.States or {}
BlatmetroNextBot.Modules = BlatmetroNextBot.Modules or {}
BlatmetroNextBot.NextBots = BlatmetroNextBot.NextBots or {}

local function validName(name)
    return isstring(name) and string.Trim(name) ~= ""
end

function BlatmetroNextBot.RegisterNextBot(className, definition)
    if not validName(className) or not istable(definition) then
        ErrorNoHalt("[Blatmetro NextBot] RegisterNextBot requires a class name and definition table.\n")
        return false
    end

    BlatmetroNextBot.NextBots[className] = table.Copy(definition)
    return true
end

function BlatmetroNextBot.RegisterState(name, state)
    if not validName(name) or not istable(state) then
        ErrorNoHalt("[Blatmetro NextBot] RegisterState requires a name and state table.\n")
        return false
    end

    BlatmetroNextBot.States[name] = state
    return true
end

function BlatmetroNextBot.RegisterModule(name, module)
    if not validName(name) or not istable(module) then
        ErrorNoHalt("[Blatmetro NextBot] RegisterModule requires a name and module table.\n")
        return false
    end

    BlatmetroNextBot.Modules[name] = module
    return true
end

function BlatmetroNextBot.RegisterBehavior(name, callback)
    if not validName(name) then
        ErrorNoHalt("[Blatmetro NextBot] Behavior name must be a non-empty string.\n")
        return false
    end

    if not isfunction(callback) then
        ErrorNoHalt("[Blatmetro NextBot] Behavior callback must be a function.\n")
        return false
    end

    BlatmetroNextBot.Behaviors[name] = callback
    return true
end

function BlatmetroNextBot.RunBehavior(name, bot, ...)
    local callback = BlatmetroNextBot.Behaviors[name]

    if not callback then
        return false, "Unknown behavior: " .. tostring(name)
    end

    local ok, result = pcall(callback, bot, ...)
    if not ok then
        ErrorNoHalt("[Blatmetro NextBot] Behavior '" .. name .. "' failed: " .. tostring(result) .. "\n")
        return false, result
    end

    return true, result
end
