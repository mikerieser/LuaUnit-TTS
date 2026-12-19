package.path = "src/?.lua;" .. package.path
local lu = require("Test.luaunit")
local output = require("Test.luaunit_tts_output")
local adapter = output.ExternalOutput
lu.LuaUnit.outputType = output
output.grid, output.chat, output.log = false, false, false
assert(output.external == false and output.ExternalOutput == adapter)
local original = output.new
local disabled = output.new({result = {}})
assert(#disabled.children == 1) -- yield only
local channel = output.ExternalOutput.new("run", "fixtures", "global")
output.external = channel
local function read(...) return channel:read(...) end
assert(output.new == original)
assert(not read("old", "fixtures") and not read("run", "other"))
assert(not pcall(adapter.arm, output, "new", "fixtures", "global"))
local function result() return read("run", "fixtures") end
local retained = result()
local manifest = assert(io.open("VERSION"))
assert(retained.frameworkVersion == lu.TTS_VERSION and lu.TTS_VERSION == manifest:read("*l"))
manifest:close()
assert(retained.protocol == "luaunit-tts" and retained.version == 1)
assert(retained.scope == "global" and retained.suite == "fixtures" and retained.runId == "run")
local thread = coroutine.create(function()
    lu.LuaUnit.new():runSuiteByInstances({
        {"testPass", function() end},
        {"testFail", function() lu.fail("expected failure") end},
        {"testError", function() error("expected error") end},
        {"testSkip", function() lu.skip("skip") end}
    })
end)
while coroutine.status(thread) ~= "dead" do
    assert(result().status == "pending")
    assert(coroutine.resume(thread))
end
local done = result()
assert(done == retained and not channel.counts and not channel.config)
channel:cancel()
channel:endSuite()
assert(done.status == "completed" and done.total == 4)
assert(done.success == 1 and done.failure == 1 and done.error == 1 and done.skipped == 1)
assert(done.failures[1].name == "testFail" and done.failures[1].message:find("expected failure"))
assert(done.errors[1].name == "testError" and done.errors[1].message:find("expected error"))
assert(output.new == original and output.external == false)
local nextRead, cancel = adapter.arm(output, "next", "fixtures", "global")
cancel()
assert(nextRead("next", "fixtures").status == "cancelled" and output.new == original)
assert(result() == done)
assert(output.external == false)
local pending, detach = adapter.arm(output, "third", "fixtures", "global")
local root = output.new({result = {}})
assert(#root.children == 2)
detach()
root.children[2]:endSuite()
assert(pending("third", "fixtures").status == "cancelled")
assert(output.external == false and output.new == original)
assert(not pcall(adapter.new, "", "fixtures", "global"))
-- A subsequent run must own its own record and copy diagnostics at completion.
local fetch, clear = adapter.arm(output, "fourth", "fixtures", "6dc3d5")
local node = {testName = "testSnapshot", msg = "before", stackTrace = "trace"}
local counts = {successCount = 0, failureCount = 1, errorCount = 0, skippedCount = 0,
                runCount = 1, failedTests = {node}, errorTests = {}}
output.yieldFrequency = false
output.new({result = counts}):endSuite()
node.msg = "after"
clear()
local snapshot = fetch("fourth", "fixtures")
assert(snapshot.status == "completed" and snapshot.scope == "6dc3d5")
assert(snapshot.failures[1].message == "before" and snapshot.failures[1].trace == "trace")
assert(not fetch("run", "fixtures") and not read("fourth", "fixtures"))
assert(done.total == 4 and done.status == "completed")
print("External output checks passed")
