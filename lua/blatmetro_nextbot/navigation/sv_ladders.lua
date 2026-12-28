local Navigation = BlatmetroNextBot.Navigation

local function clear(bot, from, to)
    local mins, maxs = bot:GetCollisionBounds()
    local tr = util.TraceHull({
        start = from, endpos = to, mins = mins, maxs = maxs, filter = bot, mask = MASK_NPCSOLID
    })
    return not tr.Hit and not tr.StartSolid
end

local function findExit(bot, ladder, goal)
    local top = ladder:GetTop()
    local choices = {
        ladder:GetTopForwardArea(), ladder:GetTopLeftArea(),
        ladder:GetTopRightArea(), ladder:GetTopBehindArea()
    }
    local best, score
    for i = 1, 4 do
        local area = choices[i]
        if IsValid(area) and not area:IsBlocked() then
            local direction = area:GetCenter() - top
            direction.z = 0
            direction:Normalize()
            local point = area:GetClosestPointOnArea(top + direction * 40)
            local distance = point:DistToSqr(goal)
            if (not score or distance < score) and top:DistToSqr(point) < 128 * 128 then
                local exit = Navigation.FreeSpot(bot, point)
                if exit then best, score = exit, distance end
            end
        end
    end
    return best
end

local function plan(bot, ladder, goal, origin)
    if not IsValid(ladder) then return end
    local bottom, top = ladder:GetBottom(), ladder:GetTop()
    if math.abs(bottom.z - origin.z) > 48 or bottom:DistToSqr(origin) > 160 * 160 then return end
    if top.z <= origin.z + 32 or top:DistToSqr(goal) >= bottom:DistToSqr(goal) then return end
    local offset = ladder:GetNormal() * 22
    local entry = bottom + offset
    entry.z = origin.z + 2
    if not clear(bot, origin, entry) then return end
    local exit = findExit(bot, ladder, goal)
    if not exit then return end
    local crest = top + offset
    crest.z = math.max(top.z, exit.z) + 4
    local across = Vector(exit.x, exit.y, crest.z)
    if not clear(bot, entry, crest) or not clear(bot, crest, across) or not clear(bot, across, exit) then return end
    return {entry, crest, across, exit}
end

local function search(point, range, visit)
    local areas = navmesh.FindInBox(point - range, point + range)
    local seen = {}
    for i = 1, math.min(24, #areas) do
        for _, ladder in ipairs(areas[i]:GetLadders()) do
            if IsValid(ladder) and not seen[ladder:GetID()] then
                seen[ladder:GetID()] = true
                local route = visit(ladder)
                if route then return route end
            end
        end
    end
end

-- Если обычный путь обрывается под верхней площадкой, сначала идём к низу лестницы.
function Navigation.LadderApproach(bot, goal, now)
    local origin = bot:GetPos()
    if goal.z - origin.z < 64 or now < (bot.FrameworkNextLadderRoute or 0) then return end
    bot.FrameworkNextLadderRoute = now + 0.75
    return search(goal, Vector(256, 256, 64), function(ladder)
        local top, bottom = ladder:GetTop(), ladder:GetBottom()
        if math.abs(top.z - goal.z) > 64 or top:DistToSqr(goal) > 256 * 256 then return end
        if bottom:DistToSqr(origin) < 120 * 120 or math.abs(bottom.z - origin.z) > 96 then return end
        local area = ladder:GetBottomArea()
        if not IsValid(area) or area:IsBlocked() then return end
        return area:GetClosestPointOnArea(bottom + ladder:GetNormal() * 32)
    end)
end

-- PathFollower не всегда возвращает сегмент с лестницей. Проверяем также связи ближайших зон.
local function nearby(bot, goal, origin)
    local path = bot.FrameworkPath
    local segment = path and path:IsValid() and path:GetCurrentGoal()
    local route = segment and plan(bot, segment.ladder, goal, origin)
    if route then return route end
    return search(origin, Vector(160, 160, 48), function(ladder)
        return plan(bot, ladder, goal, origin)
    end)
end

local function finish(bot, now)
    bot.FrameworkClimb = nil
    bot.FrameworkNextLadderCheck = now + 1
    bot.FrameworkPath = nil
    bot.FrameworkPathToLadder = nil
    bot.FrameworkPathComputedAt = nil
    bot.FrameworkPathRetryAt = nil
    bot.loco:ClearStuck()
end

function Navigation.Climb(bot, goal, now)
    local origin = bot:GetPos()
    local climb = bot.FrameworkClimb
    if not climb then
        if goal.z - origin.z < 40 or now < (bot.FrameworkNextLadderCheck or 0)
            or not bot.loco:IsOnGround() or bot.loco:IsClimbingOrJumping() then return false end
        bot.FrameworkNextLadderCheck = now + 0.15
        local route = nearby(bot, goal, origin)
        if not route then return false end
        climb = {route = route, index = 1, last = now, deadline = now + 3 + (route[2].z - origin.z) / 100}
        bot.FrameworkClimb = climb
        bot.FrameworkProgressPos = nil
        bot.loco:SetDesiredSpeed(0)
    end

    -- Проверка каждого короткого шага позволяет прервать подъём, если выход перекрыли.
    local goalPoint = climb.route[climb.index]
    local delta = goalPoint - origin
    local step = math.min(16, math.max(0, now - climb.last) * 220)
    climb.last = now
    local reached = delta:LengthSqr() <= step * step
    delta:Normalize()
    local to = reached and goalPoint or origin + delta * step
    if now >= climb.deadline or not clear(bot, origin, to) then
        finish(bot, now)
        return false
    end
    bot.loco:SetVelocity(Vector(0, 0, 0))
    bot:SetPos(to)
    if reached then
        climb.index = climb.index + 1
        if climb.index > #climb.route then finish(bot, now) end
    end
    return true
end
