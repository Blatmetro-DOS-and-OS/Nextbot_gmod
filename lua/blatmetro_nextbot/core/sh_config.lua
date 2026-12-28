BlatmetroNextBot = BlatmetroNextBot or {}
BlatmetroNextBot.Config = BlatmetroNextBot.Config or {}

BlatmetroNextBot.Config.Defaults = {
    Model = "models/Humans/Group01/male_07.mdl",
    BehaviorType = "hostile",
    Health = 100,
    Invulnerable = false,
    RagdollOnDeath = true,
    WalkSpeed = 180,
    RunSpeed = 420,
    AutoJump = false,
    JumpToPlayer = false,
    StepHeight = 18,
    OpenDoors = false,
    ClimbLadders = false,
    TeleportWhenStuck = false,
    JumpHeight = 58,
    JumpCooldown = 1.25,
    Acceleration = 900,
    Deceleration = 900,
    ThinkInterval = 0.1,
    AttackRange = 75,
    ContactAttack = false,
    ContactReach = 0,
    KnockbackSpeed = 0,
    KnockbackLift = 0,
    AttackDamage = 15,
    AttackCooldown = 1.0,
    SearchRadius = 2000,
    HearingRadius = 0,
    GunshotRadius = 0,
    GuardRadius = 1000,
    LoseTargetDistance = 2600,
    RepathInterval = 0.5,
    PathRetryInterval = 1.0,
    TargetScanInterval = 0.5,
    TargetMemoryTime = 3,
    SearchPlayers = true,
    SearchNPCs = true,
    RequireLineOfSight = true,
    ReturnToSpawn = true,
    PatrolPoints = {},
    PatrolWait = 2,
    AttackActivity = ACT_MELEE_ATTACK1,
    IdleActivity = ACT_IDLE,
    WalkActivity = ACT_WALK,
    RunActivity = ACT_RUN,
    CollisionMins = Vector(-16, -16, 0),
    CollisionMaxs = Vector(16, 16, 72),
    Debug = false,
    Sounds = {}
}

function BlatmetroNextBot.GetConfigValue(config, key)
    config = config or {}
    local value = config[key]

    if value ~= nil then
        return value
    end

    local default = BlatmetroNextBot.Config.Defaults[key]
    return istable(default) and table.Copy(default) or default
end

function BlatmetroNextBot.GetBotConfig(bot, key)
    if not IsValid(bot) then return BlatmetroNextBot.Config.Defaults[key] end
    return BlatmetroNextBot.GetConfigValue(bot.Config, key)
end
