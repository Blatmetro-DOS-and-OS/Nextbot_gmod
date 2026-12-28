# Примеры расширения

Основной пример NextBot уже устанавливается как сущность `npc_blatmetro_example` и находится в `lua/entities/npc_blatmetro_example/`.

Ниже приведён пример серверного расширения. Сохраните его как `lua/autorun/server/blatmetro_custom_example.lua` в собственном аддоне, загружаемом после Blatmetro NextBot Framework:

```lua
if not BlatmetroNextBot then return end

BlatmetroNextBot.API.RegisterState("watch", {
    OnEnter = function(bot)
        bot.WatchUntil = CurTime() + 4
        BlatmetroNextBot.Movement.Stop(bot)
    end,
    Update = function(bot)
        if CurTime() >= (bot.WatchUntil or 0) then
            bot:SetFrameworkState("idle")
        end
    end
})

BlatmetroNextBot.API.RegisterModule("example_counter", {
    Initialize = function(bot)
        bot.ExampleThinkCount = 0
    end,
    Think = function(bot)
        bot.ExampleThinkCount = bot.ExampleThinkCount + 1
    end
})
```

Чтобы использовать `watch` у одного класса, добавьте в его `shared.lua`:

```lua
function ENT:SelectFrameworkState(defaultState, target)
    if not IsValid(target) and self.ShouldWatch then return "watch" end
    return defaultState
end
```

Состояния и хуки модулей выполняются на сервере. Не размещайте `Think` с тяжёлыми поисками или трассировками без собственного интервала.
