BlatmetroNextBot = BlatmetroNextBot or {}
BlatmetroNextBot.Damage = BlatmetroNextBot.Damage or {}

local Damage = BlatmetroNextBot.Damage

-- Блокируем урон до списания здоровья. Не затрагиваем игроков и сторонние NPC.
hook.Add("EntityTakeDamage", "BlatmetroNextBot.Invulnerable", function(target)
    if target.FrameworkSpawnPosition and target.Config and target.Config.Invulnerable then
        return true
    end
end)

function Damage.InReach(bot, target)
    if not IsValid(bot) or not IsValid(target) then return false end
    if not bot.Config.ContactAttack then
        local range = tonumber(BlatmetroNextBot.GetBotConfig(bot, "AttackRange")) or 75
        return bot:GetPos():DistToSqr(target:GetPos()) <= range * range
    end

    -- Проверка между событиями OnContact, в том числе при длительном касании.
    -- Допуск в одну единицу учитывает зазор между коллизионными объёмами Source.
    local a, b = bot:WorldSpaceAABB()
    local c, d = target:WorldSpaceAABB()
    if a.z > d.z + 1 or c.z > b.z + 1 then return false end
    local dx = math.max(0, a.x - d.x - 1, c.x - b.x - 1)
    local dy = math.max(0, a.y - d.y - 1, c.y - b.y - 1)
    local reach = math.max(0, tonumber(bot.Config.ContactReach) or 0)
    return dx * dx + dy * dy <= reach * reach
end

-- Контакт и обычное обновление AI могут произойти в одном тике.
function Damage.TryAttack(bot, target)
    local now = CurTime()
    if bot.FrameworkKilled or now < (bot.FrameworkNextAttack or 0) then return false end
    bot.FrameworkNextAttack = now + math.max(0.1, tonumber(bot.Config.AttackCooldown) or 1)
    if not bot:AttackTarget(target) then
        bot.FrameworkNextAttack = now
        return false
    end
    if IsValid(bot) and not bot.FrameworkKilled then
        BlatmetroNextBot.Animation.Play(bot, bot.Config.AttackActivity)
        BlatmetroNextBot.Sound.Emit(bot, "Attack")
    end
    return true
end

local function pushPlayer(bot, target)
    local speed = tonumber(bot.Config.KnockbackSpeed) or 0
    if speed <= 0 or not target:IsPlayer() or target:InVehicle() then return false end

    local direction = target:GetPos() - bot:GetPos()
    direction.z = 0
    if direction:LengthSqr() < 0.001 then
        direction = bot:GetForward()
        direction.z = 0
    end
    direction:Normalize()
    local velocity = direction * speed
    velocity.z = tonumber(bot.Config.KnockbackLift) or 0
    target:SetGroundEntity(NULL)
    target:SetAbsVelocity(velocity)
    return true
end

local function hit(bot, target, amount, pushed)
    local info = DamageInfo()
    info:SetDamage(amount)
    -- Убираем дополнительный толчок от величины урона при собственном импульсе.
    if pushed then info:SetBaseDamage(0) end
    info:SetAttacker(bot)
    info:SetInflictor(bot)
    info:SetDamageType(DMG_CLUB)
    info:SetDamagePosition(target:WorldSpaceCenter())
    target:TakeDamageInfo(info)
end

function Damage.ApplyMelee(bot, target)
    if not Damage.InReach(bot, target) then return false end
    if not BlatmetroNextBot.Perception.CanSee(bot, target) then return false end

    -- Здоровье в Source целочисленное. Делим сверхбольшой удар на ограниченное
    -- число частей, сохраняя обычную обработку брони, защиты и смерти.
    local remaining = tonumber(BlatmetroNextBot.GetBotConfig(bot, "AttackDamage")) or 15
    if remaining <= 0 then return false end
    -- Скорость задаём один раз до возможной смерти и создания рэгдолла.
    local pushed = pushPlayer(bot, target)
    for i = 1, 9 do
        local amount = math.min(remaining, 1000000000)
        local previousHP = target:Health()
        hit(bot, target, amount, pushed)
        remaining = remaining - amount
        if remaining <= 0 or not IsValid(bot) or not IsValid(target) then break end
        if target:Health() <= 0 or target:Health() >= previousHP then break end
        if not BlatmetroNextBot.Perception.IsValidTarget(bot, target) then break end
    end
    return true
end

function Damage.HandleInjured(bot, info)
    if not IsValid(bot) or bot.FrameworkKilled or bot.Config.Invulnerable then return end
    bot.FrameworkRecentAttacker = info:GetAttacker()
    bot.FrameworkDamageTime = CurTime()
    BlatmetroNextBot.Sound.Emit(bot, "Hurt")
    BlatmetroNextBot.Core.CallModuleHook("OnDamage", bot, info)
end

function Damage.Kill(bot, info)
    if not IsValid(bot) or bot.FrameworkKilled then return end
    if bot.Config.Invulnerable then
        bot:SetHealth(math.max(1, tonumber(bot.Config.Health) or 100))
        return
    end
    bot.FrameworkKilled = true
    BlatmetroNextBot.Sound.Emit(bot, "Death")
    BlatmetroNextBot.Core.CallModuleHook("OnKilled", bot, info)
    if BlatmetroNextBot.GetBotConfig(bot, "RagdollOnDeath") and bot.BecomeRagdoll then
        bot:BecomeRagdoll(info)
    else
        bot:Remove()
    end
end
