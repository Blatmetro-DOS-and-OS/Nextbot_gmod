BlatmetroNextBot = BlatmetroNextBot or {}
BlatmetroNextBot.Animation = BlatmetroNextBot.Animation or {}

function BlatmetroNextBot.Animation.Play(bot, activity)
    if not IsValid(bot) or not isnumber(activity) then return false end
    if bot.FrameworkActivity == activity then return true end
    bot:StartActivity(activity)
    bot.FrameworkActivity = activity
    return true
end
