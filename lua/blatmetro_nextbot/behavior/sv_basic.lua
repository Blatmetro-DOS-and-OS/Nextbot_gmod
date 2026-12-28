BlatmetroNextBot = BlatmetroNextBot or {}

local function stop(bot, activity)
    BlatmetroNextBot.Movement.Stop(bot)
    BlatmetroNextBot.Animation.Play(bot, activity or BlatmetroNextBot.GetBotConfig(bot, "IdleActivity"))
end

BlatmetroNextBot.RegisterState("idle", {
    OnEnter = function(bot)
        stop(bot)
    end,
    Update = function(bot)
        stop(bot)
    end
})

BlatmetroNextBot.RegisterState("chase", {
    OnEnter = function(bot)
        bot.FrameworkPath = nil
        BlatmetroNextBot.Animation.Play(bot, BlatmetroNextBot.GetBotConfig(bot, "RunActivity"))
        BlatmetroNextBot.Sound.Emit(bot, "Alert")
    end,
    Update = function(bot)
        local target = bot.FrameworkTarget
        if not BlatmetroNextBot.Perception.IsValidTarget(bot, target) then return end
        BlatmetroNextBot.Movement.Step(bot, target:GetPos(), "chase", BlatmetroNextBot.GetBotConfig(bot, "RunSpeed"))
    end
})

BlatmetroNextBot.RegisterState("investigate", {
    OnEnter = function(bot)
        bot.FrameworkPath = nil
    end,
    Update = function(bot)
        local goal = bot.FrameworkLastKnownTargetPosition
        if not isvector(goal) then return end
        BlatmetroNextBot.Animation.Play(bot, BlatmetroNextBot.GetBotConfig(bot, "WalkActivity"))
        local result = BlatmetroNextBot.Movement.Step(bot, goal, "investigate", BlatmetroNextBot.GetBotConfig(bot, "WalkSpeed"))
        if result == "arrived" then
            bot.FrameworkTarget = nil
            bot.FrameworkShouldReturn = true
        end
    end
})

BlatmetroNextBot.RegisterState("return", {
    OnEnter = function(bot)
        bot.FrameworkPath = nil
    end,
    Update = function(bot)
        local goal = bot.FrameworkSpawnPosition
        if not isvector(goal) then return end
        BlatmetroNextBot.Animation.Play(bot, BlatmetroNextBot.GetBotConfig(bot, "WalkActivity"))
        local result = BlatmetroNextBot.Movement.Step(bot, goal, "return", BlatmetroNextBot.GetBotConfig(bot, "WalkSpeed"))
        if result == "arrived" then bot.FrameworkShouldReturn = false end
    end
})

BlatmetroNextBot.RegisterState("patrol", {
    OnEnter = function(bot)
        bot.FrameworkPath = nil
        bot.FrameworkPatrolIndex = bot.FrameworkPatrolIndex or 1
        bot.FrameworkPatrolWaitUntil = 0
    end,
    Update = function(bot)
        local points = BlatmetroNextBot.GetBotConfig(bot, "PatrolPoints") or {}
        if #points == 0 then return end
        if CurTime() < (bot.FrameworkPatrolWaitUntil or 0) then
            BlatmetroNextBot.Movement.Stop(bot)
            BlatmetroNextBot.Animation.Play(bot, BlatmetroNextBot.GetBotConfig(bot, "IdleActivity"))
            return
        end

        local point = points[bot.FrameworkPatrolIndex] or points[1]
        local goal = isvector(point) and point or (IsValid(point) and point:GetPos())
        if not isvector(goal) then
            bot.FrameworkPatrolIndex = (bot.FrameworkPatrolIndex % #points) + 1
            bot.FrameworkPatrolWaitUntil = CurTime() + 0.25
            return
        end

        BlatmetroNextBot.Animation.Play(bot, BlatmetroNextBot.GetBotConfig(bot, "WalkActivity"))
        local result = BlatmetroNextBot.Movement.Step(bot, goal, "patrol", BlatmetroNextBot.GetBotConfig(bot, "WalkSpeed"))
        if result == "arrived" then
            bot.FrameworkPatrolIndex = (bot.FrameworkPatrolIndex % #points) + 1
            bot.FrameworkPatrolWaitUntil = CurTime() + math.max(0, tonumber(BlatmetroNextBot.GetBotConfig(bot, "PatrolWait")) or 2)
        end
    end
})

BlatmetroNextBot.RegisterState("attack", {
    OnEnter = function(bot)
        bot.FrameworkPath = nil
        BlatmetroNextBot.Movement.Stop(bot)
        BlatmetroNextBot.Animation.Play(bot, BlatmetroNextBot.GetBotConfig(bot, "AttackActivity"))
    end,
    Update = function(bot)
        BlatmetroNextBot.Damage.TryAttack(bot, bot.FrameworkTarget)
    end
})
