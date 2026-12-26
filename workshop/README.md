# Updating the LuaUnit-TTS Workshop demo

The [Steam Workshop item](https://steamcommunity.com/sharedfiles/filedetails/?id=3488443936)
has Workshop ID `3488443936`. Keep this ID when releasing updates so subscribers
receive the new version.

## What visitors see

The white checker runs [a ship damage example](Damage.lua). The first row
starts with a normal hit, a deliberately broken zero-health rule, a missing
argument and a skipped shield rule. The next 100 tests cover ordinary hits.
The [four-page guide](Getting-Started.pdf) explains the grid and includes a
standalone checker example. The public demo makes no update check.

To revise the guide, run `python getting_started.py` from this folder with
Python 3 and ReportLab installed. Render and review all four pages, commit
and push the PDF, then pin `pdfUrl` in build.cjs to that commit so TTS
downloads the new file. The builder accepts a previous demo with or without
the guide. Check the PDF orientation from the white seat.

## Build a fresh demo

1. Back up any table you want to keep. In TTS, load the subscribed Workshop
   demo and save a fresh local copy before moving pieces or running tests.
   Keep the original file. The build uses its table, three checkers, three
   notecards and GUIDs. It also retains any other save metadata, so review
   the source save for private data and unexpected content before uploading.
2. Use Node.js and `luabundle` 1.6.0. From the repository root run the
   following commands with your own source and destination filenames.
   The installation is only needed to rebuild the Workshop package.

```sh
npm install --prefix workshop --no-save --package-lock=false luabundle@1.6.0
node workshop/build.cjs path/to/original.json path/to/new-demo.json
```

3. Load the new file from the TTS Saves folder. Drop red, white and black
   one at a time. Red shows object tests on the checker with JSON clicks.
   White shows Global tests on screen. Black shows Global tests on the
   checker. Both Global examples use LuaUnit's pretty printer. TestDamage
   intentionally includes one failed assertion, one runtime error and one
   skipped test. The current example also has 101 successes.
4. Reload the clean build before uploading. Check Game Info and the
   notebook. Confirm the game is LuaUnit-TTS and the author is correct.

## Update the existing item

In the TTS Workshop Upload menu select **Update Existing** and confirm
Workshop ID `3488443936`. Keep the thumbnail unless you intend to replace it.

Alternatively, with the tested clean demo hosted, supply its current table
ID to the official TTS CLI. Verify the ID using `tts --json status` first.

```sh
tts --json --expect-table TABLE_ID workshop update --type save --id 3488443936
tts --json workshop status
```

Wait for publication confirmation. If the operation times out, check its
status and Steam change history before retrying. The CLI content update
leaves the existing Steam description in place. Under Steam Owner Controls
use **Edit title & description** to apply [description.txt](description.txt)
and **Change Visibility** to check the audience. Verify the signed-out page,
the GitHub link and the contents of a reloaded Workshop copy.
