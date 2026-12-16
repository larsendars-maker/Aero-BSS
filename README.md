English

AERO BSS is a little project we made for Bee Swarm Simulator. The idea was pretty simple: bring some useful features together and make the game easier and more fun to play.

We also used AI to help us with development. It helped with writing code, adding and improving features, and fixing bugs. It made the whole process a lot easier.

Русский

AERO BSS — небольшой проект, который мы делаем для Bee Swarm Simulator. Идея довольно простая: собрать полезные функции в одном месте, чтобы играть было удобнее и интереснее.

При разработке мы также использовали ИИ. Он помогал нам с кодом, добавлением и улучшением функций, а также с исправлением ошибок. Благодаря этому работать над проектом стало намного проще.

Start/Запуск

local URL = "https://raw.githubusercontent.com/larsendars-maker/Aero-BSS/main/AERO_bss.lua"

print("[AERO BSS] Starting download...")

local success, source = pcall(function()
    return game:HttpGet(URL, true)
end)

if not success then
    warn("[AERO BSS] Download failed: " .. tostring(source))
    return
end

if type(source) ~= "string" or #source < 1000 then
    warn("[AERO BSS] Invalid response. Size: " .. tostring(#tostring(source)))
    return
end

print("[AERO BSS] Downloaded: " .. #source .. " bytes")
print("[AERO BSS] Compiling...")

local compileSuccess, compiled = pcall(function()
    return loadstring(source)
end)

if not compileSuccess or type(compiled) ~= "function" then
    warn("[AERO BSS] Compile error: " .. tostring(compiled))
    return
end

print("[AERO BSS] Running...")

local runSuccess, runError = pcall(compiled)

if not runSuccess then
    warn("[AERO BSS] Runtime error: " .. tostring(runError))
else
    print("[AERO BSS] Script started")
end