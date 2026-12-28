AddCSLuaFile("shared.lua")
AddCSLuaFile("cl_init.lua")
include("shared.lua")

local Framework = BlatmetroNextBot

local function copyConfig(classConfig, registeredConfig)
    local result = table.Copy(registeredConfig or {})
    for key, value in pairs(classConfig or {}) do
        result[key] = istable(value) and table.Copy(value) or value
    end
    return result
end

function ENT:Initialize()
    local definition = Framework.NextBots[self:GetClass()]
    self.Config = copyConfig(self.Config, definition and definition.Config)
    for key, value in pairs(Framework.Config.Defaults) do
        if self.Config[key] == nil then
            self.Config[key] = istable(value) and table.Copy(value) or value
        end
    end

    self:SetModel(Framework.GetBotConfig(self, "Model"))
    self:SetHealth(math.max(1, tonumber(Framework.GetBotConfig(self, "Health")) or 100))
    self:SetCollisionBounds(
        Framework.GetBotConfig(self, "CollisionMins"),
        Framework.GetBotConfig(self, "CollisionMaxs")
    )

    self.loco:SetDesiredSpeed(Framework.GetBotConfig(self, "WalkSpeed"))
    self.loco:SetAcceleration(math.max(1, tonumber(self.Config.Acceleration) or 900))
    self.loco:SetDeceleration(math.max(1, tonumber(self.Config.Deceleration) or 900))
    self.loco:SetStepHeight(math.max(1, tonumber(self.Config.StepHeight) or 18))
    if self.Config.ClimbLadders then self.loco:SetClimbAllowed(true) end
    self.loco:SetJumpHeight(math.max(0, tonumber(self.Config.JumpHeight) or 58))

    self.FrameworkSpawnPosition = self:GetPos()
    self.FrameworkState = nil
    self.FrameworkTarget = nil
    self.FrameworkTargetVisible = false
    self.FrameworkShouldReturn = false
    self.FrameworkNextTargetScan = 0
    self.FrameworkCustomStates = table.Copy(self.CustomStates or {})
    self.CustomStates = self.FrameworkCustomStates

    Framework.Behavior.SetState(self, "idle")
    Framework.Core.InitializeBot(self)
    Framework.Sound.Emit(self, "Spawn")
end

function ENT:RunBehaviour()
    local lastThink
    while IsValid(self) and not self.FrameworkKilled do
        local interval = math.max(0.02, tonumber(self.Config.ThinkInterval) or 0.1)
        local now = CurTime()
        Framework.AI.Think(self, lastThink and (now - lastThink) or interval)
        lastThink = now
        Framework.Debug.Draw(self)
        coroutine.wait(interval)
    end
end

function ENT:IsValidFrameworkTarget(target)
    if Framework.GetBotConfig(self, "BehaviorType") == "guard" and isvector(self.FrameworkSpawnPosition) then
        local radius = tonumber(Framework.GetBotConfig(self, "GuardRadius")) or 1000
        return target:GetPos():DistToSqr(self.FrameworkSpawnPosition) <= radius * radius
    end
    return true
end

function ENT:SetFrameworkState(state)
    Framework.Behavior.SetState(self, state)
end

function ENT:CanKeepTarget(target)
    if not Framework.Perception.IsValidTarget(self, target) then return false end
    if self.Config.BehaviorType == "tracker" then return true end
    local distance = tonumber(Framework.GetBotConfig(self, "LoseTargetDistance")) or 2600
    return self:GetPos():DistToSqr(target:GetPos()) <= distance * distance
end

function ENT:SelectFrameworkState(defaultState, target)
    return defaultState
end

function ENT:HandleStuck()
    self.loco:ClearStuck()
    Framework.Movement.Stop(self)
    local moved = Framework.Navigation.Recover(self)
    self.loco:SetDesiredSpeed(Framework.GetBotConfig(self, "WalkSpeed"))
    return moved
end

function ENT:OnLandOnGround()
    Framework.Movement.Landed(self)
end

function ENT:AttackTarget(target)
    return Framework.Damage.ApplyMelee(self, target)
end

function ENT:OnContact(other)
    if self.Config.OpenDoors and Framework.Navigation.OpenDoor(self, other) then return end
    if not self.Config.ContactAttack or not IsValid(other) or not other:IsPlayer() then return end
    if self.FrameworkState ~= "chase" and self.FrameworkState ~= "attack" then return end
    Framework.Damage.TryAttack(self, other)
end

function ENT:OnInjured(damageInfo)
    Framework.Damage.HandleInjured(self, damageInfo)
end

function ENT:OnKilled(damageInfo)
    Framework.Damage.Kill(self, damageInfo)
end

function ENT:OnRemove()
    Framework.Core.CallModuleHook("OnRemove", self)
end
