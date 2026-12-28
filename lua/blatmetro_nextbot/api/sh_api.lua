-- Public developer API is intentionally a small facade over the registries.
BlatmetroNextBot = BlatmetroNextBot or {}
BlatmetroNextBot.API = BlatmetroNextBot.API or {}

local API = BlatmetroNextBot.API

function API.RegisterNextBot(className, definition)
    return BlatmetroNextBot.RegisterNextBot(className, definition)
end

function API.RegisterState(name, state)
    return BlatmetroNextBot.RegisterState(name, state)
end

function API.RegisterModule(name, module)
    return BlatmetroNextBot.RegisterModule(name, module)
end

function API.RegisterBehavior(name, callback)
    return BlatmetroNextBot.RegisterBehavior(name, callback)
end

function API.RunBehavior(name, bot, ...)
    return BlatmetroNextBot.RunBehavior(name, bot, ...)
end

function API.GetConfig(bot, key)
    return BlatmetroNextBot.GetBotConfig(bot, key)
end
