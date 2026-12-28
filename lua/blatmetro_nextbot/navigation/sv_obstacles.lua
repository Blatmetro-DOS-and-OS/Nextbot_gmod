local Navigation = BlatmetroNextBot.Navigation
local doors = { prop_door_rotating = true, func_door = true, func_door_rotating = true }

function Navigation.OpenDoor(bot, ent)
    if not bot.Config.OpenDoors or not IsValid(ent) then return false end
    local class = ent:GetClass()
    if not doors[class] then return false end
    local locked = ent:GetInternalVariable("m_bLocked")
    if locked == true or locked == 1 then return false end
    local now = CurTime()
    if now < (bot.FrameworkNextDoorOpen or 0) then return false end
    if class == "prop_door_rotating" then
        if ent:GetInternalVariable("m_eDoorState") ~= 0 then return false end
    elseif ent:GetInternalVariable("m_toggle_state") == 0 then
        return false
    end
    bot.FrameworkNextDoorOpen = now + 1.5
    bot.FrameworkDoorUntil = now + 0.45
    ent:Fire("Open", "", 0, bot, bot)
    return true
end

function Navigation.CheckDoor(bot, goal, now)
    if not bot.Config.OpenDoors then return false end
    if now < (bot.FrameworkDoorUntil or 0) then return true end
    if now < (bot.FrameworkNextDoorCheck or 0) then return false end
    bot.FrameworkNextDoorCheck = now + 0.08
    local path = bot.FrameworkPath
    local segment = path and path:IsValid() and path:GetCurrentGoal()
    local direction = (segment and segment.pos or goal) - bot:GetPos()
    direction.z = 0
    if direction:LengthSqr() < 1 then return false end
    direction:Normalize()
    local start = bot:WorldSpaceCenter()
    local hit = util.TraceLine({
        start = start, endpos = start + direction * 144, filter = bot, mask = MASK_NPCSOLID
    })
    return Navigation.OpenDoor(bot, hit.Entity)
end

-- Проверяем поверхность под ногами и весь объём корпуса, включая запас над головой.
function Navigation.FreeSpot(bot, point)
    if not util.IsInWorld(point) then return end
    local mins, maxs = bot:GetCollisionBounds()
    local tr = util.TraceHull({
        start = point + Vector(0, 0, 18), endpos = point - Vector(0, 0, 32),
        mins = mins, maxs = maxs, filter = bot, mask = MASK_NPCSOLID
    })
    if tr.StartSolid or not tr.Hit or tr.HitNormal.z < 0.7 then return end
    local support = tr.Entity
    if IsValid(support) and (support:IsPlayer() or support:IsNPC() or support:IsNextBot()) then return end
    local pos = tr.HitPos + Vector(0, 0, 2)
    local space = util.TraceHull({
        start = pos, endpos = pos, mins = mins, maxs = maxs, filter = bot, mask = MASK_NPCSOLID
    })
    if not space.Hit and not space.StartSolid and util.IsInWorld(pos) then return pos end
end

local function recoverySpot(bot, origin, sample)
    local area = navmesh.GetNearestNavArea(sample, false, 72, false, true)
    if not IsValid(area) or area:IsBlocked() or area:IsUnderwater() then return end
    local point = area:GetClosestPointOnArea(sample)
    if math.abs(point.z - origin.z) > 48 or origin:DistToSqr(point) < 48 * 48 then return end
    local pos = Navigation.FreeSpot(bot, point)
    if not pos then return end
    -- Не перепрыгиваем сквозь стену или запертую дверь при поиске выхода.
    local check = {
        start = bot:WorldSpaceCenter(), endpos = pos + Vector(0, 0, 36),
        mask = MASK_NPCSOLID, filter = bot
    }
    local line = util.TraceLine(check)
    if line.StartSolid and IsValid(line.Entity) and line.Entity:GetClass() == "prop_physics" then
        -- Если ящик уже зажал бота, повторяем проверку без этого ящика. Место назначения
        -- выше проверено с учётом всех объектов, включая сам ящик.
        check.filter = { bot, line.Entity }
        line = util.TraceLine(check)
    end
    if not line.Hit then return pos end
end

function Navigation.Recover(bot)
    if not bot.Config.TeleportWhenStuck or not Navigation.HasNavMesh() then return false end
    local now = CurTime()
    if now < (bot.FrameworkNextRecovery or 0) then return false end
    bot.FrameworkNextRecovery = now + 2
    local origin = bot:GetPos()
    -- Два круга по восемь проб. При отсутствии места остаёмся на месте и перестраиваем путь.
    for i = 0, 15 do
        local angle = i * math.pi / 4
        local sample = origin + Vector(math.cos(angle), math.sin(angle), 0) * (i < 8 and 96 or 192)
        local pos = recoverySpot(bot, origin, sample)
        if pos then
            bot.loco:SetVelocity(Vector(0, 0, 0))
            bot:SetPos(pos)
            bot.loco:ClearStuck()
            return true
        end
    end
    return false
end

function Navigation.NoProgress(bot, now)
    if not bot.Config.TeleportWhenStuck or not bot.loco:IsOnGround() then
        bot.FrameworkProgressPos = nil
        return false
    end
    local pos = bot:GetPos()
    if not bot.FrameworkProgressPos or pos:DistToSqr(bot.FrameworkProgressPos) > 24 * 24 then
        bot.FrameworkProgressPos = pos
        bot.FrameworkProgressAt = now
    end
    return now - bot.FrameworkProgressAt >= 1.8
end
