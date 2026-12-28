ENT.Base = "base_blatmetro_nextbot"
ENT.Type = "nextbot"

ENT.PrintName = "Blatmetro Example"
ENT.Category = "Blatmetro"
ENT.Spawnable = true
ENT.AdminOnly = false
ENT.Billboard = "entities/npc_blatmetro_example.png"

ENT.Config = {
    Model = "models/Humans/Group01/male_07.mdl",
    RagdollOnDeath = false,
    BehaviorType = "tracker",
    Health = 100,
    Invulnerable = true,
    WalkSpeed = 400,
    RunSpeed = 600,
    AutoJump = true,
    JumpHeight = 120,
    JumpToPlayer = true,
    JumpCooldown = 1.25,
    StepHeight = 24,
    OpenDoors = true,
    ClimbLadders = true,
    TeleportWhenStuck = true,
    Acceleration = 7500,
    Deceleration = 10000,
    ThinkInterval = 0.03,
    RepathInterval = 0.15,
    TargetScanInterval = 0.1,
    SearchRadius = 8000,
    HearingRadius = 1600,
    GunshotRadius = 4800,
    SearchPlayers = true,
    SearchNPCs = false,
    ContactAttack = true,
    ContactReach = 48,
    KnockbackSpeed = 360,
    KnockbackLift = 155,
    AttackDamage = 9000000000,
    AttackCooldown = 0.35,
    ReturnToSpawn = true,
    PatrolPoints = {},
    Sounds = {
        Chase = "blatmetro_nextbot/domofon.wav",
        Attack = "npc/metropolice/gear5.wav",
        Hurt = "npc/metropolice/pain1.wav",
        Death = "npc/metropolice/die1.wav"
    }
}

local class = "npc_blatmetro_example"
list.Set("NPC", class, {
    Name = ENT.PrintName,
    Class = class,
    Category = ENT.Category
})

BlatmetroNextBot.API.RegisterNextBot(class, {
    Name = ENT.PrintName,
    Description = "Быстрый преследователь с трекером игроков и мощным ударом вблизи.",
    Base = "base_blatmetro_nextbot",
    Config = ENT.Config
})
