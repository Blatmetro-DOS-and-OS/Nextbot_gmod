BlatmetroNextBot = BlatmetroNextBot or {}
BlatmetroNextBot.Core = BlatmetroNextBot.Core or {}

local Core = BlatmetroNextBot.Core

function Core.CallModuleHook(hookName, bot, ...)
    for moduleName, module in pairs(BlatmetroNextBot.Modules) do
        local callback = module[hookName]
        if isfunction(callback) then
            local ok, err = pcall(callback, bot, ...)
            if not ok then
                ErrorNoHalt("[Blatmetro NextBot] Module '" .. moduleName .. "' " .. hookName .. " failed: " .. tostring(err) .. "\n")
            end
        end
    end
end

function Core.InitializeBot(bot)
    Core.CallModuleHook("Initialize", bot)
end
