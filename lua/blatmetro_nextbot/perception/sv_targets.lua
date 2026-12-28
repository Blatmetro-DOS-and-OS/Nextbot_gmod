BlatmetroNextBot = BlatmetroNextBot or {}
BlatmetroNextBot.Perception = BlatmetroNextBot.Perception or {}
BlatmetroNextBot.Targets = BlatmetroNextBot.Perception

local Perception = BlatmetroNextBot.Perception

function Perception.IsValidTarget(bot, target)
    if not IsValid(bot) or not IsValid(target) or target == bot then return false end
    local tracking = BlatmetroNextBot.GetBotConfig(bot, "BehaviorType") == "tracker"
    if target:IsPlayer() then
        if not BlatmetroNextBot.GetBotConfig(bot, "SearchPlayers") then return false end
        if not target:Alive() then return false end
        if tracking and target:GetObserverMode() ~= OBS_MODE_NONE then return false end
    elseif target:IsNPC() or (target.IsNextBot and target:IsNextBot()) then
        if tracking or not BlatmetroNextBot.GetBotConfig(bot, "SearchNPCs") then return false end
        if target.Health and target:Health() <= 0 then return false end
    else
        return false
    end

    if target:IsFlagSet(FL_NOTARGET) then return false end
    if bot.IsValidFrameworkTarget and not bot:IsValidFrameworkTarget(target) then return false end
    return true
end

function Perception.CanSee(bot, target, spotting)
    if not Perception.IsValidTarget(bot, target) then return false end
    local tracking = BlatmetroNextBot.GetBotConfig(bot, "BehaviorType") == "tracker"
    if not tracking then
        if not BlatmetroNextBot.GetBotConfig(bot, "RequireLineOfSight") then return true end
        if bot.Visible and not bot:Visible(target) then return false end
    end

    local trace = util.TraceLine({
        start = bot:WorldSpaceCenter(),
        endpos = target:WorldSpaceCenter(),
        filter = { bot, target },
        mask = tracking and MASK_SHOT or MASK_VISIBLE
    })

    if not trace.Hit then return true end
    -- Над невысоким укрытием можно заметить голову. Для удара нужна прямая линия до корпуса.
    if spotting and target:IsPlayer() then
        return not util.TraceLine({
            start = bot:GetPos() + Vector(0, 0, bot.Config.CollisionMaxs.z - 8),
            endpos = target:EyePos(), filter = { bot, target }, mask = MASK_SHOT
        }).Hit
    end
    return false
end

-- Трекер ищет только игроков. Размер карты не влияет на стоимость поиска.
function Perception.FindNearestPlayer(bot, radius)
    if not IsValid(bot) then return nil end
    local tracking = BlatmetroNextBot.GetBotConfig(bot, "BehaviorType") == "tracker"
    local accept = tracking and Perception.IsValidTarget or Perception.CanSee
    local limit = math.max(0, tonumber(radius) or BlatmetroNextBot.GetBotConfig(bot, "SearchRadius"))
    local bestDistanceSqr = tracking and math.huge or limit * limit
    local origin, nearest = bot:GetPos(), nil
    for _, candidate in player.Iterator() do
        local distanceSqr = origin:DistToSqr(candidate:GetPos())
        if distanceSqr < bestDistanceSqr and accept(bot, candidate) then
            nearest, bestDistanceSqr = candidate, distanceSqr
        end
    end
    return nearest
end

function Perception.FindNearest(bot, radius)
    if not IsValid(bot) then return nil end
    if BlatmetroNextBot.GetBotConfig(bot, "BehaviorType") == "tracker" then
        return Perception.FindNearestPlayer(bot)
    end
    radius = math.max(0, tonumber(radius) or 2000)
    local bestTarget
    local bestDistanceSqr = radius * radius
    local candidates = ents.FindInSphere(bot:GetPos(), radius)

    for _, candidate in ipairs(candidates) do
        if Perception.CanSee(bot, candidate) then
            local distanceSqr = bot:GetPos():DistToSqr(candidate:GetPos())
            if distanceSqr < bestDistanceSqr then
                bestDistanceSqr = distanceSqr
                bestTarget = candidate
            end
        end
    end

    return bestTarget
end

