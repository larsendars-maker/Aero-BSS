-- Aero BSS pinned loader
-- This loader always downloads the exact verified Aero.lua revision below.
local SOURCE_URL = "https://raw.githubusercontent.com/larsendars-maker/Aero-BSS/9da8be011444eec158287d5525d32ed5fc1f9ed7/Aero.lua"
local EXPECTED_MARKER = "pinned-build-2026-12-22-r2"

local ok, source = pcall(function()
    return game:HttpGet(SOURCE_URL)
end)
if not ok or type(source) ~= "string" or #source < 100000 then
    error("[Aero Loader] Could not download the pinned Aero source: " .. tostring(source))
end
if not string.find(source, EXPECTED_MARKER, 1, true) then
    error("[Aero Loader] Downloaded source version marker does not match. Refusing to run stale or incorrect code.")
end
local compile, compileError = loadstring(source)
if type(compile) ~= "function" then
    error("[Aero Loader] Source compilation failed: " .. tostring(compileError))
end
return compile()
