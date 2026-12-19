-- Run with Lua 5.2. Capture the tables passed to TTS's JSON encoder.
package.path = "src/?.lua;" .. package.path
local lu = require("Test.luaunit")
local output = require("Test.luaunit_tts_output")
lu.LuaUnit.outputType = output
local write = print
require("Test.luaunit_tts_env")
local encoded, chat, logs = {}, {}, {}
JSON = { encode = function(value)
    table.insert(encoded, value)
    return tostring(#encoded)
end }
Color = { fromHex = function(hex) return hex end }
function printToAll(line) table.insert(chat, line) end
function log(line) table.insert(logs, line) end

local function run(chatLevel, logLevel, tests)
    output.chat = {format = "JSON", verbosity = chatLevel}
    output.log = {format = "JSON", verbosity = logLevel}
    output.grid, output.yieldFrequency = false, false
    local read = output.ExternalOutput.arm(output, "run", "suite", "global")
    lu.LuaUnit.new():runSuiteByInstances(tests)
    return read("run", "suite")
end

local pass = {"testPass", function() end}
local r = run(lu.VERBOSITY_LOW, lu.VERBOSITY_DEFAULT, {
    pass, {"testFail", function() lu.fail("failure") end},
    {"testError", function() error("error") end},
    {"testSkip", function() lu.skip("skip") end}
})
assert(#chat == 1 and chat[1] == "1" and #logs == 1 and logs[1] == "2")
for _, field in ipairs({"total", "success", "failure", "error", "skipped"}) do
    assert(encoded[1][field] == r[field] and encoded[2][field] == r[field])
end
assert(not encoded[1].failures and not encoded[1].errors and not encoded[1].tests)
assert(encoded[2].failures[1].message == r.failures[1].message)
assert(encoded[2].errors[1].name == "testError" and not encoded[2].tests)
r = run(lu.VERBOSITY_DEFAULT, lu.VERBOSITY_VERBOSE, {pass})
assert(not encoded[3].tests and not encoded[3].failures and not encoded[3].errors)
assert(encoded[4].tests[1].name == "testPass" and encoded[4].tests[1].status == "SUCCESS")
assert(#r.failures == 0 and #r.errors == 0 and not r.tests)
run(lu.VERBOSITY_QUIET, lu.VERBOSITY_QUIET, {pass})
assert(#chat == 2 and #logs == 2 and #encoded == 4)
local passed = {testName = "testPass", status = lu.NodeStatus.SUCCESS}
local failed = {testName = "testFail", status = lu.NodeStatus.FAIL, msg = "wrong", stackTrace = "line 42"}
output.currentRunner = {result = {allTests = {passed, failed}}}
onTestSquareClick(nil, nil, "1")
assert(chat[3] == lu.prettystr(passed) and #encoded == 4)
output.gridClickFormat = "JSON"
onTestSquareClick(nil, nil, "1")
onTestSquareClick(nil, nil, "2")
assert(chat[4] == "5" and chat[5] == "6")
assert(encoded[5].name == "testPass" and encoded[5].status == passed.status)
assert(not encoded[5].message and not encoded[5].trace)
assert(encoded[6].name == "testFail" and encoded[6].status == failed.status)
assert(encoded[6].message == "wrong" and encoded[6].trace == "line 42")
assert(not failed.message and not passed.name)
output.gridClickFormat = "PRETTY"
onTestSquareClick(nil, nil, "2")
assert(chat[6] == lu.prettystr(failed))
write("JSON channel checks passed")
