local lu = require("Test.luaunit_tts")
TestDemo = require("Test.TestDemo")
local output = lu.LuaUnit.outputType
output.chat = {format = "JSON", verbosity = lu.VERBOSITY_LOW}
output.log = {format = "TAP", verbosity = lu.VERBOSITY_DEFAULT}

return function(owner, format)
    output.gridOwner = owner
    output.gridClickFormat = format
    lu.LuaUnit:run()
end
