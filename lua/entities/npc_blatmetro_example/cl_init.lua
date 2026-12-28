include("shared.lua")

local poster = Material(ENT.Billboard, "smooth mips nocull")
local height = 72
local halfWidth = height * 3 / 4 -- Исходный PNG имеет пропорции 3:2.
local up = Vector(0, 0, height)

function ENT:Initialize()
    if poster:IsError() then return end
    self:DrawShadow(false)
    self:SetRenderBounds(Vector(-halfWidth, -halfWidth, 0), Vector(halfWidth, halfWidth, height))
end

function ENT:Draw(flags)
    if poster:IsError() then
        self:DrawModel(flags)
        return
    end

    -- Поворачиваем только вокруг вертикали, чтобы нижняя кромка оставалась у земли.
    local pos = self:GetPos()
    local right = (pos - EyePos()):Angle():Right() * halfWidth
    local leftEdge, rightEdge = pos - right, pos + right
    render.SetMaterial(poster)
    render.DrawQuad(leftEdge + up, rightEdge + up, rightEdge, leftEdge, color_white)
end
