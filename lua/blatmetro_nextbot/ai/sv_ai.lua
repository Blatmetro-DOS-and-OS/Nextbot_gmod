BlatmetroNextBot = BlatmetroNextBot or {}
BlatmetroNextBot.AI = BlatmetroNextBot.AI or {}

local AI = BlatmetroNextBot.AI

local function setTarget(bot, target)
    if bot.FrameworkTarget ~= target then BlatmetroNextBot.Movement.Stop(bot) end
    bot.FrameworkTarget = target
    bot.FrameworkShouldReturn = false
    bot.FrameworkLastKnownTargetPosition = target:GetPos()
    bot.FrameworkLastSeenAt = CurTime()
    bot.FrameworkTargetVisible = false
    bot.FrameworkNextSightCheck = 0
end

function AI.Think(bot, deltaTime)
    local now = CurTime()
    deltaTime = deltaTime or 0.1
    local target = bot.FrameworkTarget
    local behaviorType = BlatmetroNextBot.GetBotConfig(bot, "BehaviorType")
    local mayAcquire = behaviorType ~= "passive" and behaviorType ~= "patrol"
    local tracking = behaviorType == "tracker"

    local attacker = bot.FrameworkRecentAttacker
    bot.FrameworkRecentAttacker = nil
    if mayAcquire and not tracking and IsValid(attacker) and now - (bot.FrameworkDamageTime or 0) <= 3
        and bot:CanKeepTarget(attacker) then
        target = attacker
        setTarget(bot, target)
    end

    if target and not bot:CanKeepTarget(target) then
        bot.FrameworkTarget = nil
        target = nil
        bot.FrameworkTargetVisible = false
        bot.FrameworkShouldReturn = true
        if tracking then bot.FrameworkNextTargetScan = 0 end
    end

    local noise = BlatmetroNextBot.Perception.ConsumeNoise(bot, now)
    if noise and mayAcquire and not bot.FrameworkClimb and bot:CanKeepTarget(noise.source) then
        -- Не бросаем видимую цель из-за шагов за другой стеной.
        if not target or (target ~= noise.source and not bot.FrameworkTargetVisible
            and noise.distance < bot:GetPos():DistToSqr(target:GetPos())) then
            target = noise.source
            setTarget(bot, target)
        end
        if target == noise.source and not bot.FrameworkTargetVisible then
            bot.FrameworkLastKnownTargetPosition = noise.pos
            bot.FrameworkLastSeenAt = noise.time
        end
    end

    if not tracking and target and now >= (bot.FrameworkNextSightCheck or 0) then
        bot.FrameworkNextSightCheck = now + 0.2
        if BlatmetroNextBot.Perception.CanSee(bot, target) then
            bot.FrameworkLastKnownTargetPosition = target:GetPos()
            bot.FrameworkLastSeenAt = now
            bot.FrameworkTargetVisible = true
        else
            bot.FrameworkTargetVisible = false
        end
    end

    local scanInterval = math.max(0.1, tonumber(BlatmetroNextBot.GetBotConfig(bot, "TargetScanInterval")) or 0.5)
    if mayAcquire and not target and now >= (bot.FrameworkNextTargetScan or 0) then
        bot.FrameworkNextTargetScan = now + scanInterval
        local nearest = BlatmetroNextBot.Perception.FindNearest(bot, BlatmetroNextBot.GetBotConfig(bot, "SearchRadius"))
        if IsValid(nearest) then
            setTarget(bot, nearest)
            bot.FrameworkTargetVisible = not tracking
            target = nearest
        end
    end

    local desired
    if target then
        local close = BlatmetroNextBot.Damage.InReach(bot, target)
        if tracking then
            bot.FrameworkLastKnownTargetPosition = target:GetPos()
            -- Вблизи проверяем стену в каждом тике, вдали ограничиваем частоту трассировок.
            if close or now >= (bot.FrameworkNextSightCheck or 0) then
                local radius = math.max(0, tonumber(bot.Config.SearchRadius) or 0)
                bot.FrameworkNextSightCheck = now + 0.12
                bot.FrameworkTargetVisible = (close or bot:GetPos():DistToSqr(target:GetPos()) <= radius * radius)
                    and BlatmetroNextBot.Perception.CanSee(bot, target, not close)
            end
            desired = close and bot.FrameworkTargetVisible and "attack" or "chase"
        elseif bot.FrameworkTargetVisible then
            desired = close and "attack" or "chase"
        elseif now - (bot.FrameworkLastSeenAt or now) <= (tonumber(BlatmetroNextBot.GetBotConfig(bot, "TargetMemoryTime")) or 3) then
            desired = "investigate"
        else
            bot.FrameworkTarget = nil
            target = nil
            bot.FrameworkShouldReturn = true
        end
    end

    if not desired then
        if bot.FrameworkShouldReturn and BlatmetroNextBot.GetBotConfig(bot, "ReturnToSpawn") then
            local spawn = bot.FrameworkSpawnPosition
            if isvector(spawn) and bot:GetPos():DistToSqr(spawn) <= 48 * 48 then
                bot.FrameworkShouldReturn = false
            else
                desired = "return"
            end
        end

        if not desired then
            local points = BlatmetroNextBot.GetBotConfig(bot, "PatrolPoints") or {}
            if #points > 0 and behaviorType ~= "passive" then
                desired = "patrol"
            else
                desired = "idle"
            end
        end
    end

    if isfunction(bot.SelectFrameworkState) then
        local ok, customState = pcall(bot.SelectFrameworkState, bot, desired, target)
        if ok and isstring(customState) then desired = customState end
    end

    BlatmetroNextBot.Behavior.SetState(bot, desired)
    local state = BlatmetroNextBot.Behavior.GetState(bot)
    if state and isfunction(state.Update) then
        local ok, err = pcall(state.Update, bot, deltaTime)
        if not ok then
            ErrorNoHalt("[Blatmetro NextBot] State '" .. tostring(bot.FrameworkState) .. "' failed: " .. tostring(err) .. "\n")
            BlatmetroNextBot.Behavior.SetState(bot, "idle")
        end
    end
    BlatmetroNextBot.Core.CallModuleHook("Think", bot, deltaTime)
end
