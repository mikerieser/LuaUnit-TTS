local run = require("Suite")

function onLoad()
    printToAll("LuaUnit-TTS " .. require("Test.luaunit_tts").TTS_VERSION .. " | Start with the white checker. Drop it, then click the red square. See Getting Started on the table.", Color.Orange)
end

function runTests(params)
    local owner = params and params.guid and getObjectFromGUID(params.guid) or Global
    run(owner, "PRETTY")
end
