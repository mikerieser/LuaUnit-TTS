# Working with LuaUnit-TTS

## Testing a mod

- Read the mod's own instructions and find its test entry points. If the mod
  vendors only the framework files, link to this guide from its own AGENTS.md
  or give the agent this guide directly.
- Agree on the behavior and a concrete example. Write the smallest test that
  demonstrates it. Confirm it fails for the intended reason before changing
  the implementation. Rerun it and then run the affected suites.
- Use `require("Test.luaunit_tts")` in TTS. Register global `Test*` tables
  with `test*` methods in the script that owns the behavior. Use
  `lu.assertEquals(expected, actual)`. Clean up spawned fixtures after each test.
- Keep test imports and developer-only update checks out of player releases.
  See [the first test](README.md#quick-start) and
  [suite callbacks](EXTERNAL_OUTPUT.md).

## Verification

- Use the mod's normal deployment workflow on a backed-up development table.
  Trigger the tests in-game, for example by dropping the checker. Inspect
  the grid and click any failed squares for details.
- Confirm the intended tests ran in every expected scope. Report failures,
  errors and skips separately. A run with zero matching tests gives no
  evidence of a pass.
- For automated runs, read the structured completion record for each suite.
  Chat and log output can help diagnose failures.
- Distinguish local checks from tests observed in TTS. State what remains
  unverified if the game is unavailable.

## Maintaining this repository

LuaUnit-TTS owns test execution, grid rendering and structured results.
Preserve the manual workflow when changing automation.

Run these checks from the repository root with Lua 5.2.

```sh
lua environment_test.lua
lua external_output_test.lua
lua json_output_test.lua
lua update_check_test.lua
```

For a release, keep VERSION and the TTS_VERSION constant in
src/Test/luaunit_tts_output.lua in sync. Follow [the Workshop guide](workshop/README.md)
for the three-checker demo. Its one failure, one error and one skip are intentional.
