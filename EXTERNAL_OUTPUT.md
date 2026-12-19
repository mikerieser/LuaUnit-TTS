# Structured results with ExternalOutput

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

## Independent suite callbacks

After registering tests, use `beginTests, readSuite = lu.externalSuite("Global", "global", Global)`
in Global or `lu.externalSuite("Checker", self.getGUID(), self)` on an object.
Call `beginTests(runId, filter)` with an optional literal substring, then poll
`readSuite(runId, suiteName)`. Records include the port's `frameworkVersion`
and echo a nonempty `filter`. The protocol remains at version 1.
