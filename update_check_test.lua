package.path = "src/?.lua;" .. package.path
local lu = require("Test.luaunit_tts")
local warnings = {}
local function warn(message) table.insert(warnings, message) end
lu.TTS_VERSION = "2.9.0"
local function check(text, code)
    local callback
    WebRequest = {get = function(url, done)
        assert(url == "https://raw.githubusercontent.com/mikerieser/LuaUnit-TTS/main/VERSION")
        callback = done
    end}
    lu.checkForUpdates(warn)
    callback({response_code = code or 200, text = text})
end
check("2.9.0")
check("1.99.99")
assert(#warnings == 0)
check("2.10.0\n")
assert(#warnings == 1 and warnings[1]:find("2.10.0", 1, true))
check("invalid")
check("3.0.0", 404)
WebRequest = {get = function() error("denied") end}
lu.checkForUpdates(warn)
assert(#warnings == 4)
for i = 2, 4 do assert(warnings[i]:find("unavailable")) end
print("Update checks passed")
