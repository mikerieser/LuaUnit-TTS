local lu = require("Test.luaunit_tts")
TestDamage = require("Damage")
local output = lu.LuaUnit.outputType
output.log = {format = "TAP", verbosity = lu.VERBOSITY_DEFAULT}

local isGlobal = self == Global
output.chat = {format = isGlobal and "TEXT" or "JSON", verbosity = lu.VERBOSITY_LOW}
beginTests, readSuite = lu.externalSuite(isGlobal and "Global" or "Checker",
    isGlobal and "global" or self.getGUID(), self)
output.gridClickFormat = isGlobal and "PRETTY" or "JSON"

return function(owner, format)
    if output.gridOwner ~= owner and output.gridOwner.UI.getAttribute("TestStatus", "active") == "true" then
        output.gridOwner.UI.setAttribute("TestStatus", "active", "false")
    end
    output.gridOwner = owner
    output.gridClickFormat = format
    printToAll("Click the red square. With 3 HP and 5 damage, health should stop at 0. The example returns -2.", Color.White)
    lu.LuaUnit:run()
end
