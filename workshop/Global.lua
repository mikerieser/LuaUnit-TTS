local run = require("Suite")

function onLoad()
    printToAll("LuaUnit-TTS " .. require("Test.luaunit_tts").TTS_VERSION .. " | Drop one checker, then click a square. One failure, one error and one skip are intentional.", Color.Orange)
end

function runTests(params)
    local owner = params and params.guid and getObjectFromGUID(params.guid) or Global
    run(owner, "PRETTY")
end
