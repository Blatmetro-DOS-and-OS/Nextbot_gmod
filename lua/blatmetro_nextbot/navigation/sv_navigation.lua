BlatmetroNextBot = BlatmetroNextBot or {}
BlatmetroNextBot.Navigation = BlatmetroNextBot.Navigation or {}

local Navigation = BlatmetroNextBot.Navigation

function Navigation.HasNavMesh()
    if not navmesh or not navmesh.IsLoaded then return false end
    if not navmesh.IsLoaded() then return false end
    return navmesh.GetNavAreaCount() > 0
end

local function hasArea(position)
    if not Navigation.HasNavMesh() then return false end
    local ok, area = pcall(navmesh.GetNearestNavArea, position, false, 1000, false, true)
    if not ok or not IsValid(area) then return false end
    if area.IsBlocked and area:IsBlocked() then return false end
    return true
end

function Navigation.Stop(bot)
    if not IsValid(bot) then return end
    bot.FrameworkClimb = nil
    bot.FrameworkPathToLadder = nil
    bot.FrameworkProgressPos = nil
    bot.FrameworkPath = nil
    bot.FrameworkPathOwner = nil
    bot.FrameworkPathGoal = nil
    bot.FrameworkPathComputedAt = nil
    bot.FrameworkPathRetryAt = nil
    bot.FrameworkNavigationStatus = "stopped"
    if bot.loco then
        -- При потере цели гасим движение вперёд, сохраняя скорость падения.
        local z = bot.loco:IsOnGround() and 0 or bot.loco:GetVelocity().z
        bot.loco:SetVelocity(Vector(0, 0, z))
    end
end

local function recover(bot, owner, now)
    local moved = bot:HandleStuck()
    bot.FrameworkPath = nil
    bot.FrameworkPathOwner = owner
    bot.FrameworkPathRetryAt = now + (moved and 0.1 or 0.5)
    bot.FrameworkNavigationStatus = moved and "recovered" or "stuck"
    return bot.FrameworkNavigationStatus
end

-- Tick-based path following keeps target/state checks responsive and bounds path rebuilds.
function Navigation.Step(bot, goal, owner)
    if not IsValid(bot) or not isvector(goal) then return "invalid" end
    owner = owner or "default"
    local now = CurTime()

    if bot.FrameworkPathOwner ~= owner then
        Navigation.Stop(bot)
        bot.FrameworkPathOwner = owner
    end

    if not Navigation.HasNavMesh() then
        bot.FrameworkClimb = nil
        bot.FrameworkProgressPos = nil
        bot.FrameworkPath = nil
        bot.FrameworkNavigationStatus = "no_navmesh"
        if not Navigation.WarnedNoMesh then
            Navigation.WarnedNoMesh = true
            ErrorNoHalt("[Blatmetro NextBot] Nav Mesh is missing or empty; bots will wait until a route is available.\n")
        end
        return "no_navmesh"
    end

    if bot.Config.ClimbLadders and Navigation.Climb(bot, goal, now) then
        bot.FrameworkNavigationStatus = "climbing"
        return "climbing"
    end
    if Navigation.CheckDoor(bot, goal, now) then
        bot.FrameworkProgressPos = nil
        bot.FrameworkNavigationStatus = "door"
        bot.loco:SetDesiredSpeed(0)
        return "door"
    end

    local tolerance = math.max(8, tonumber(BlatmetroNextBot.GetBotConfig(bot, "GoalTolerance")) or 28)
    if bot:GetPos():DistToSqr(goal) <= tolerance * tolerance then
        Navigation.Stop(bot)
        bot.FrameworkNavigationStatus = "arrived"
        return "arrived"
    end

    if bot.loco:IsStuck() then return recover(bot, owner, now) end
    local retryAt = bot.FrameworkPathRetryAt or 0
    local path = bot.FrameworkPath
    local repath = math.max(0.1, tonumber(BlatmetroNextBot.GetBotConfig(bot, "RepathInterval")) or 0.5)
    local age = bot.FrameworkPathComputedAt and (now - bot.FrameworkPathComputedAt) or math.huge
    local tracking = owner == "chase" and bot.Config.BehaviorType == "tracker"
    -- Часто обновляем движение, но не строим заново тот же длинный маршрут.
    local threshold = bot.FrameworkPathToLadder and 200 or 16
    local moved = not bot.FrameworkPathGoal or bot.FrameworkPathGoal:DistToSqr(goal) >= threshold * threshold
    local mustCompute = not path or not path:IsValid()
        or (age >= repath and (not tracking or moved or age >= 1))

    if mustCompute then
        if now < retryAt or (tracking and age < repath) then
            bot.FrameworkNavigationStatus = "retrying"
            return "retrying"
        end
        if not hasArea(goal) or not hasArea(bot:GetPos()) then
            bot.FrameworkPath = nil
            bot.FrameworkPathRetryAt = now + math.max(0.25, tonumber(BlatmetroNextBot.GetBotConfig(bot, "PathRetryInterval")) or 1)
            bot.FrameworkNavigationStatus = "unreachable"
            return "unreachable"
        end

        if not path then
            local ok, result = pcall(Path, "Follow")
            if not ok or not result then
                bot.FrameworkPathRetryAt = now + 1
                bot.FrameworkNavigationStatus = "failed"
                return "failed"
            end
            path = result
            path:SetMinLookAheadDistance(250)
            path:SetGoalTolerance(tolerance)
            bot.FrameworkPath = path
        end

        local ok, complete = pcall(path.Compute, path, bot, goal)
        bot.FrameworkPathToLadder = nil
        if ok and not complete and bot.Config.ClimbLadders then
            local approach = Navigation.LadderApproach(bot, goal, now)
            if approach then
                ok = pcall(path.Compute, path, bot, approach)
                bot.FrameworkPathToLadder = true
            end
        end
        bot.FrameworkPathComputedAt = now
        bot.FrameworkPathGoal = goal
        if not ok or not path:IsValid() then
            bot.FrameworkPath = nil
            bot.FrameworkPathRetryAt = now + math.max(0.25, tonumber(BlatmetroNextBot.GetBotConfig(bot, "PathRetryInterval")) or 1)
            bot.FrameworkNavigationStatus = "failed"
            return "failed"
        end
    end

    path = bot.FrameworkPath
    if path and path:IsValid() then
        path:Update(bot)
        if bot.loco:IsStuck() or Navigation.NoProgress(bot, now) then
            return recover(bot, owner, now)
        end
    end

    bot.FrameworkNavigationStatus = "moving"
    return "moving"
end
