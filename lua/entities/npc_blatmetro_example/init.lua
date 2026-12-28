AddCSLuaFile("shared.lua")
AddCSLuaFile("cl_init.lua")
include("shared.lua")

resource.AddSingleFile("materials/" .. ENT.Billboard)
resource.AddSingleFile("sound/" .. ENT.Config.Sounds.Chase)
