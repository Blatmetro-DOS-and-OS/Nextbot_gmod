BlatmetroNextBot = BlatmetroNextBot or {}
BlatmetroNextBot.Sound = BlatmetroNextBot.Sound or {}

function BlatmetroNextBot.Sound.Emit(bot, event, level, pitch)
    if not IsValid(bot) or not isstring(event) then return false end
    local sounds = BlatmetroNextBot.GetBotConfig(bot, "Sounds") or {}
    local soundPath = sounds[event]
    if not isstring(soundPath) or soundPath == "" then return false end
    bot:EmitSound(soundPath, level or 75, pitch or 100)
    return true
end

local function stopChase(bot)
    if not bot.FrameworkChaseSound then return end
    bot.FrameworkChaseSound:Stop()
    bot.FrameworkChaseSound = nil
    bot.FrameworkChaseRepeatAt = nil
end

local function updateChase(bot)
    local target = bot.FrameworkTarget
    if bot.FrameworkState ~= "chase" or bot.FrameworkKilled
        or not IsValid(target) or not target:IsPlayer() or not target:Alive() then
        stopChase(bot)
        return
    end

    local now = CurTime()
    if now < (bot.FrameworkChaseRepeatAt or 0) then return end
    local path = bot.Config.Sounds.Chase
    if not isstring(path) or path == "" then return end

    -- Один источник на бота. Игроки могут оказаться рядом уже после начала погони.
    stopChase(bot)
    local listeners = RecipientFilter()
    listeners:AddAllPlayers()
    local patch = CreateSound(bot, path, listeners)
    local duration = SoundDuration(path)
    bot.FrameworkChaseRepeatAt = now + (duration > 0 and math.max(0.1, duration) or 8)
    if not patch then return end
    bot.FrameworkChaseSound = patch
    patch:SetSoundLevel(85)
    patch:Play()
end

BlatmetroNextBot.RegisterModule("blatmetro_chase_sound", {
    Think = updateChase,
    OnStateChanged = function(bot, previous, current)
        if current ~= "chase" then stopChase(bot) end
    end,
    OnKilled = stopChase,
    OnRemove = stopChase
})
