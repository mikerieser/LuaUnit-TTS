local lu = require("Test.luaunit_tts")
TestDemo = require("Test.TestDemo")
local output = lu.LuaUnit.outputType
output.chat = {format = "JSON", verbosity = lu.VERBOSITY_LOW}
output.log = {format = "TAP", verbosity = lu.VERBOSITY_DEFAULT}

local isGlobal = self == Global
beginTests, readSuite = lu.externalSuite(isGlobal and "Global" or "Checker",
    isGlobal and "global" or self.getGUID(), self)
output.gridClickFormat = isGlobal and "PRETTY" or "JSON"

return function(owner, format)
    output.gridOwner = owner
    output.gridClickFormat = format
    lu.LuaUnit:run()
end
