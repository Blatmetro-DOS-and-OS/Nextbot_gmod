-- Blatmetro NextBot Framework: single, ordered loader.
BlatmetroNextBot = BlatmetroNextBot or {}
BlatmetroNextBot.Version = "0.3.0"

local sharedFiles = {
    "blatmetro_nextbot/core/sh_config.lua",
    "blatmetro_nextbot/core/sh_registry.lua",
    "blatmetro_nextbot/api/sh_api.lua"
}

local serverFiles = {
    "blatmetro_nextbot/core/sv_core.lua",
    "blatmetro_nextbot/perception/sv_targets.lua",
    "blatmetro_nextbot/perception/sv_hearing.lua",
    "blatmetro_nextbot/navigation/sv_navigation.lua",
    "blatmetro_nextbot/navigation/sv_obstacles.lua",
    "blatmetro_nextbot/navigation/sv_ladders.lua",
    "blatmetro_nextbot/movement/sv_movement.lua",
    "blatmetro_nextbot/animation/sv_animation.lua",
    "blatmetro_nextbot/sound/sv_sound.lua",
    "blatmetro_nextbot/damage/sv_damage.lua",
    "blatmetro_nextbot/behavior/sv_states.lua",
    "blatmetro_nextbot/behavior/sv_basic.lua",
    "blatmetro_nextbot/ai/sv_ai.lua",
    "blatmetro_nextbot/debug/sv_debug.lua"
}

for _, path in ipairs(sharedFiles) do
    if SERVER then AddCSLuaFile(path) end
    include(path)
end

if SERVER then
    for _, path in ipairs(serverFiles) do
        include(path)
    end

    print("[Blatmetro NextBot] Framework " .. BlatmetroNextBot.Version .. " loaded.")
end
