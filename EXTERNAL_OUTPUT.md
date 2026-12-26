# Automate a LuaUnit-TTS suite

If you run tests by dropping a checker, you can skip this guide. For automation,
LuaUnit-TTS provides `lu.externalSuite`. It creates two functions in the script
that owns the tests. A caller can start a run and retrieve the result without parsing chat or log output.

## Choose where the tests run

These examples use [the TestMath module from the README](README.md#organize-your-tests).
Choose the script that owns the tests. If it already imports `lu` and registers
the tests, add only the last line at file scope, after registration and outside
`onLoad`. Keep any manual triggers you already use.

### Global tests

In your development `Global.lua` or a test module loaded by it, use the following
to run the suite named `Global` and show its grid on screen.

```lua
local lu = require("Test.luaunit_tts")
TestMath = require("Test.TestMath")
beginTests, readSuite = lu.externalSuite("Global", "global", Global)
```

### Object tests

In the checker's Lua script or its `TestMain.lua`, use this version to run
the suite named `Checker` and show the grid on the checker.

```lua
local lu = require("Test.luaunit_tts")
TestMath = require("Test.TestMath")
beginTests, readSuite = lu.externalSuite("Checker", self.getGUID(), self)
```

The arguments are the suite name, the script scope and the grid owner.
Putting both assignments in the same script would overwrite the first pair.
The [Workshop example](workshop/Suite.lua) selects the pair for each script.

## Call the suite

Deploy the scripts and call the functions in the script that owns the tests.
Use the object's six-character GUID to address an object script.

1. Call `beginTests(runId, filter)` once. The optional filter selects a
   literal, case-sensitive substring of the qualified test name.
2. Poll `readSuite(runId, suiteName)` in the same script. For the checker
   example the suite name is `"Checker"`. The result includes the port's
   `frameworkVersion` and echoes a nonempty `filter`.
3. Wait for `completed` in every expected scope. Check the counts and
   diagnostics below. A filter matching zero tests gives no evidence of a pass.

## Result contract

Use a fresh run ID for each invocation. For paired suites, use the same
ID in both scopes with distinct suite names and the object GUID as the
object scope. Configure each channel before triggering the suites.
Only the next suite in that scope is observed. Avoid overlapping runs.

Poll readSuite with the matching ID and name. A mismatch returns nil.
The version 1 record has protocol luaunit-tts, runId, suite, scope and
status. It changes from pending to completed at the final endSuite callback
after the other outputs. Inspect success, failure, error and skipped counts.
Total includes skips. The failures and errors lists contain name, message
and trace. Empty lists can arrive as {} through the TTS CLI.

## Custom runners and cancellation

For direct control of the channel lifecycle, use this alternative to `lu.externalSuite`.

ExternalOutput and the shared formatter live in Test/luaunit_tts_output.lua.
The external channel defaults to false. Chat, log, grid and yield settings
are independent. The channel never prints results or sends network messages.

```lua
local lu = require("Test.luaunit_tts")
local output = lu.LuaUnit.outputType
local channel

function beginTests(runId)
    assert(not output.external, "suite already armed")
    channel = output.ExternalOutput.new(runId, "GlobalSuite", "global")
    output.external = channel
    lu.LuaUnit:run()
end

function readSuite(runId, suite)
    if channel then return channel:read(runId, suite) end
end
```

Completion resets output.external to false. Retain the channel handle
until the consumer reads the result. To abandon a run before attachment,
clear output.external and cancel the channel. Cancellation only stops
observation. It does not stop the test coroutine.

For automation, use the equivalent convenience API below. The cancel
closure handles cleanup before or after attachment and preserves a
completed result. A cancelled pending read returns status cancelled.

```lua
local read, cancel = output.ExternalOutput.arm(output, runId, suite, scope)
-- Start the suite, then poll read(runId, suite) from a separate call.
-- Call cancel() on timeout or during cleanup.
```

Run `lua external_output_test.lua` from this repository with Lua 5.2.

## Optional companion

TTS Test Runner (TTR) can call these functions from the command line.
If you use it, match the suite name and callback names in your mod's
`tts-test.json` to the Lua script. The runner's README covers configuration
and deployment. LuaUnit-TTS works independently in the game.
