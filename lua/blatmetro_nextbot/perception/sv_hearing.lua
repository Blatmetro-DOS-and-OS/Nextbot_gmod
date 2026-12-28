local Framework = BlatmetroNextBot
local listeners = {}

local function forget(bot)
    listeners[bot] = nil
end

Framework.RegisterModule("blatmetro_hearing", {
    Initialize = function(bot)
        if (tonumber(bot.Config.HearingRadius) or 0) > 0 or (tonumber(bot.Config.GunshotRadius) or 0) > 0 then
            listeners[bot] = true
        end
    end,
    OnRemove = forget,
    OnKilled = forget
})

-- Звук фиксируется в месте события. Игрок может уйти оттуда до следующего тика AI.
local function hear(ply, pos, kind, volume)
    if not IsValid(ply) or not ply:IsPlayer() or volume <= 0 then return end
    local now = CurTime()
    for bot in pairs(listeners) do
        if not IsValid(bot) then
            forget(bot)
        else
            local radius = (tonumber(bot.Config[kind]) or 0) * math.min(1, volume)
            local distance = bot:GetPos():DistToSqr(pos)
            if radius > 0 and distance <= radius * radius and Framework.Perception.IsValidTarget(bot, ply) then
                local previous = bot.FrameworkNoise
                if not previous or previous.time + 0.2 < now or distance <= previous.distance then
                    bot.FrameworkNoise = { source = ply, pos = pos, time = now, distance = distance }
                end
            end
        end
    end
end

hook.Add("PlayerFootstep", "BlatmetroNextBot.Steps", function(ply, pos, foot, sound, volume)
    hear(ply, pos, "HearingRadius", volume or 1)
end)

hook.Add("EntityFireBullets", "BlatmetroNextBot.Shots", function(ent, data)
    if not IsValid(ent) then return end
    local ply = ent
    if not ply:IsPlayer() then ply = data.Attacker end
    if not IsValid(ply) or not ply:IsPlayer() then ply = ent:GetOwner() end
    if IsValid(ply) and ply:IsPlayer() then
        hear(ply, ply:GetPos(), "GunshotRadius", 1)
    end
end)

function Framework.Perception.ConsumeNoise(bot, now)
    local noise = bot.FrameworkNoise
    bot.FrameworkNoise = nil
    if not noise or now - noise.time > 1 then return end
    if not Framework.Perception.IsValidTarget(bot, noise.source) then return end
    bot.FrameworkLastHeardPosition = noise.pos
    bot.FrameworkLastHeardAt = noise.time
    return noise
end
