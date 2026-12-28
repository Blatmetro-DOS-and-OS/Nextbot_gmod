BlatmetroNextBot = BlatmetroNextBot or {}
BlatmetroNextBot.Behavior = BlatmetroNextBot.Behavior or {}

function BlatmetroNextBot.Behavior.SetState(bot, stateName)
    if not IsValid(bot) or bot.FrameworkState == stateName then return end
    local oldName = bot.FrameworkState
    local oldState = bot.CustomStates and bot.CustomStates[oldName] or BlatmetroNextBot.States[oldName]
    if oldState and isfunction(oldState.OnExit) then
        local ok, err = pcall(oldState.OnExit, bot, stateName)
        if not ok then ErrorNoHalt("[Blatmetro NextBot] State exit failed: " .. tostring(err) .. "\n") end
    end

    bot.FrameworkState = stateName
    local newState = bot.CustomStates and bot.CustomStates[stateName] or BlatmetroNextBot.States[stateName]
    if newState and isfunction(newState.OnEnter) then
        local ok, err = pcall(newState.OnEnter, bot, oldName)
        if not ok then ErrorNoHalt("[Blatmetro NextBot] State enter failed: " .. tostring(err) .. "\n") end
    end
    BlatmetroNextBot.Core.CallModuleHook("OnStateChanged", bot, oldName, stateName)
end

function BlatmetroNextBot.Behavior.GetState(bot)
    if not IsValid(bot) then return nil end
    if bot.CustomStates and bot.CustomStates[bot.FrameworkState] then
        return bot.CustomStates[bot.FrameworkState]
    end
    return BlatmetroNextBot.States[bot.FrameworkState]
end
