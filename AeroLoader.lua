-- Aero BSS helper loader
-- The complete project lives in Aero.lua on the main branch.
local SOURCE_URL = "https://raw.githubusercontent.com/larsendars-maker/Aero-BSS/main/Aero.lua"

local ok, source = pcall(function()
    return game:HttpGet(SOURCE_URL)
end)
if not ok or type(source) ~= "string" or #source < 100000 then
    error("[Aero Loader] Could not download Aero.lua from main: " .. tostring(source))
end

local compile, compileError = loadstring(source)
if type(compile) ~= "function" then
    error("[Aero Loader] Aero.lua compilation failed: " .. tostring(compileError))
end

return compile()
