BlatmetroNextBot = BlatmetroNextBot or {}
BlatmetroNextBot.Debug = BlatmetroNextBot.Debug or {}

local debugCvar = CreateConVar("blatmetro_nextbot_debug", "0", FCVAR_ARCHIVE, "Draw Blatmetro NextBot state and target diagnostics.")

function BlatmetroNextBot.Debug.Draw(bot)
    if not IsValid(bot) then return end
    local enabled = debugCvar:GetBool() or BlatmetroNextBot.GetBotConfig(bot, "Debug")
    if not enabled then return end

    local label = "BNB: " .. tostring(bot.FrameworkState or "uninitialized")
    if bot.FrameworkNavigationStatus and bot.FrameworkNavigationStatus ~= "moving" and bot.FrameworkNavigationStatus ~= "arrived" then
        label = label .. " | nav: " .. bot.FrameworkNavigationStatus
    end
    if IsValid(bot.FrameworkTarget) then
        label = label .. " | target: " .. bot.FrameworkTarget:GetClass()
        local tint = bot.FrameworkTargetVisible and Color(80, 255, 100) or Color(255, 80, 80)
        debugoverlay.Line(bot:WorldSpaceCenter(), bot.FrameworkTarget:WorldSpaceCenter(), 0.12, tint, true)
    end
    if bot.FrameworkLastHeardAt and CurTime() - bot.FrameworkLastHeardAt < 1 then
        debugoverlay.Line(bot:WorldSpaceCenter(), bot.FrameworkLastHeardPosition, 0.12, Color(80, 180, 255), true)
    end
    debugoverlay.Text(bot:GetPos() + Vector(0, 0, 90), label, 0.12, true)
end
