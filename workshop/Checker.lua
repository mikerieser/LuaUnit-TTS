-- The red checker hosts its own suite. White and black call Global.
local run
if self.getGUID() == "7761ad" then run = require("Suite") end

function runTests()
    if run then
        run(self, "JSON")
    elseif self.getGUID() == "871599" then
        Global.call("runTests", {guid = self.getGUID()})
    else
        Global.call("runTests", {})
    end
end

function onDrop()
    Wait.condition(runTests, function() return self.resting end)
end
