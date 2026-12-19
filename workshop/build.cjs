// Run with Node and luabundle 1.6 installed. Use a fresh copy of Workshop item 3488443936.
const fs = require("node:fs");
const path = require("node:path");
const { bundle } = require("luabundle");
const [input, output] = process.argv.slice(2);
const table = JSON.parse(fs.readFileSync(input, "utf8").replace(/^\uFEFF/, ""));
const read = file => fs.readFileSync(path.join(__dirname, file), "utf8").trim();
const compile = file => bundle(path.join(__dirname, file), {
  paths: [path.join(__dirname, "?.lua"), path.join(__dirname, "../src/?.lua")],
  isolate: true
}).replaceAll("\r\n", "\n");
if (String(table.WorkshopID) !== "3488443936" || table.GameMode !== "LuaUnit-TTS")
  throw Error("Expected the LuaUnit-TTS Workshop item");
const parts = new Map(table.ObjectStates.map(o => [o.GUID, o]));
if (table.ObjectStates.filter(o => o.Name !== "HandTrigger").length !== 6)
  throw Error("Unexpected demo layout");
const info = [
  ["7761ad", "red", "c2d63b", "Object tests. Grid on this checker. Click a square for JSON."],
  ["c1e688", "white", "15ea0b", "Global tests. Grid on screen. Click a square for details."],
  ["871599", "black", "813ca9", "Global tests. Grid on this checker. Click a square for details."]
];
const checker = compile("Checker.lua");
for (const [guid, color, card, help] of info) {
  const piece = parts.get(guid);
  const note = parts.get(card);
  if (piece?.Name !== "Checker_" + color || note?.Name !== "Notecard") throw Error("Unexpected demo object");
  piece.LuaScript = checker;
  piece.Description = help;
  note.Description = "Drop the " + color + " checker. " + help;
}
table.LuaScript = compile("Global.lua");
table.SaveName = "LuaUnit-TTS";
table.GameDescription = read("description.txt");
table.TabStates["0"].title = "LuaUnit-TTS";
table.TabStates["0"].body = table.GameDescription;
fs.writeFileSync(output, JSON.stringify(table, null, 2), {flag: "wx"});
