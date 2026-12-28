BlatmetroNextBot = BlatmetroNextBot or {}
BlatmetroNextBot.Movement = BlatmetroNextBot.Movement or {}

local Movement = BlatmetroNextBot.Movement

local function isActor(ent)
    return IsValid(ent) and (ent:IsPlayer() or ent:IsNPC() or ent:IsNextBot())
end

local function tryJump(bot, goal)
    local loco, now = bot.loco, CurTime()
    if now < (bot.FrameworkNextJumpCheck or 0) or not loco:IsOnGround() or loco:IsClimbingOrJumping() then return false end
    bot.FrameworkNextJumpCheck = now + 0.06

    local origin = bot:GetPos()
    local height, step, gravity = loco:GetJumpHeight(), loco:GetStepHeight(), loco:GetGravity()
    if height <= step + 1 or gravity <= 0 then return false end
    local target = bot.FrameworkTarget
    local dz = goal.z - origin.z
    local direction = goal - origin
    direction.z = 0
    -- Игрок на ящике или в прыжке может быть выше бота даже при свободном пути по полу.
    local elevated = bot.Config.JumpToPlayer and IsValid(target) and target:IsPlayer()
        and dz >= 48 and dz <= height + bot.Config.CollisionMaxs.z - 4
        and direction:LengthSqr() <= 200 * 200
    local path = bot.FrameworkPath
    local segment = path and path:IsValid() and path:GetCurrentGoal()
    -- Переход через разрыв Nav Mesh оставляем штатному PathFollower.
    if segment and segment.type == 3 then return false end
    if not elevated then
        if not path or not path:IsValid() then return false end
        direction = (segment and segment.pos or goal) - origin
        direction.z = 0
    end
    local distance = direction:Length()
    if not elevated and distance < 1 then return false end
    if distance > 0 then direction:Normalize() end
    local mins, maxs = bot:GetCollisionBounds()
    local tr = { maxs = maxs, filter = bot, mask = MASK_NPCSOLID }
    local travel = distance
    if elevated then
        -- Цель не должна считаться низким потолком или опорой для приземления.
        tr.filter = { bot, target }
    else
        local probe = math.min(distance, 110)
        tr.start, tr.endpos = origin, origin + direction * probe
        tr.mins = Vector(mins.x, mins.y, step + 1)
        local obstacle = util.TraceHull(tr)
        if not obstacle.Hit or obstacle.StartSolid or obstacle.HitNormal.z >= 0.7 or isActor(obstacle.Entity) then return false end
        travel = math.min(distance, probe * obstacle.Fraction + 64)
    end

    -- Полный объём бота должен пройти под потолком и над препятствием.
    local top = origin + Vector(0, 0, height)
    local offset = direction * travel
    tr.mins = mins
    tr.start, tr.endpos = origin + Vector(0, 0, 1), top
    if util.TraceHull(tr).Hit then return false end
    tr.start, tr.endpos = top, top + offset
    if util.TraceHull(tr).Hit then return false end
    tr.start, tr.endpos = top + offset, origin + offset - Vector(0, 0, step)
    local floor = util.TraceHull(tr)
    if not floor.Hit or floor.StartSolid or floor.HitNormal.z < 0.7 or isActor(floor.Entity) then return false end

    -- На полной скорости погони бот перелетел бы площадку приземления.
    local rise = math.sqrt(2 * gravity * height)
    local flight = rise / gravity + math.sqrt(2 * math.max(0, top.z - floor.HitPos.z) / gravity)
    local speed = travel / flight
    local velocity = direction * speed
    velocity.z = rise
    loco:SetDesiredSpeed(speed)
    if bot:SelectWeightedSequence(ACT_JUMP) >= 0 then
        loco:Jump()
        bot.FrameworkActivity = nil
    else
        -- У скрытой модели спрайтового бота может не быть ACT_JUMP.
        bot:SetGroundEntity(NULL)
    end
    loco:SetVelocity(velocity)
    bot.FrameworkProgressPos = nil
    bot.FrameworkJumpGoal = floor.HitPos
    bot.FrameworkNextJumpCheck = now + math.max(0.25, tonumber(bot.Config.JumpCooldown) or 1.25)
    return true
end

function Movement.Landed(bot)
    if not bot.FrameworkJumpGoal then return end
    bot.FrameworkJumpGoal = nil
    bot.FrameworkPath = nil
    bot.FrameworkPathComputedAt = nil
    if bot.FrameworkState == "chase" then
        BlatmetroNextBot.Animation.Play(bot, bot.Config.RunActivity)
    end
end

function Movement.Stop(bot)
    if not IsValid(bot) then return end
    bot.FrameworkJumpGoal = nil
    BlatmetroNextBot.Navigation.Stop(bot)
    if bot.loco then bot.loco:SetDesiredSpeed(0) end
end

function Movement.Step(bot, goal, owner, speed)
    if not IsValid(bot) then return "invalid" end
    if bot.FrameworkJumpGoal then
        if owner == "chase" and not bot.loco:IsOnGround() then
            bot.loco:Approach(bot.FrameworkJumpGoal, 1)
            return "jumping"
        end
        Movement.Landed(bot)
    end
    bot.loco:SetDesiredSpeed(math.max(0, tonumber(speed) or BlatmetroNextBot.GetBotConfig(bot, "RunSpeed")))
    local status = BlatmetroNextBot.Navigation.Step(bot, goal, owner)
    local canJump = status == "moving" or status == "failed" or status == "unreachable" or status == "retrying"
    if canJump and owner == "chase" and bot.Config.AutoJump and tryJump(bot, goal) then
        bot.FrameworkNavigationStatus = "jumping"
        return "jumping"
    end
    return status
end
