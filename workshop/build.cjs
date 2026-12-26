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
const guideId = "a19f02";
const pdfUrl = "https://raw.githubusercontent.com/mikerieser/LuaUnit-TTS/e542565dfb5328986f363956b8ef7f88ee50ae1c/workshop/Getting-Started.pdf";
const parts = new Map(table.ObjectStates.map(o => [o.GUID, o]));
if (table.ObjectStates.filter(o => o.Name !== "HandTrigger" && o.GUID !== guideId).length !== 6)
  throw Error("Unexpected demo layout");
const existing = parts.get(guideId);
if (existing && existing.Name !== "Custom_PDF") throw Error("Guide GUID in use");
const guide = existing || { GUID: guideId, Name: "Custom_PDF" };
Object.assign(guide, {
  Nickname: "Getting Started with LuaUnit-TTS",
  Description: "Start with the white checker. See page 4 to try a test in your mod.",
  Transform: { posX: 0, posY: 1.2, posZ: 7, rotX: 0, rotY: 180, rotZ: 0,
    scaleX: 2.5, scaleY: 1, scaleZ: 2.5 },
  ColorDiffuse: { r: 1, g: 1, b: 1 }, Locked: true, Tooltip: true,
  CustomPDF: { PDFUrl: pdfUrl, PDFPassword: "", PDFPage: 0, PDFPageOffset: 0 }
});
if (!existing) table.ObjectStates.push(guide);
const info = [
  ["7761ad", "red", "c2d63b", "Object tests. Grid on this checker. Click a square for JSON."],
  ["c1e688", "white", "15ea0b", "Click the red square on screen. Why did 3 HP become -2?"],
  ["871599", "black", "813ca9", "Global tests. Grid on this checker. Click a square for details."]
];
const checker = compile("Checker.lua");
for (const [guid, color, card, help] of info) {
  const piece = parts.get(guid);
  const note = parts.get(card);
  if (piece?.Name !== "Checker_" + color || note?.Name !== "Notecard") throw Error("Unexpected demo object");
  piece.LuaScript = checker;
  piece.Description = help;
  if (color === "white") note.Nickname = "[b]Start here[/b]";
  note.Description = "Drop the " + color + " checker. " + help;
}
table.LuaScript = compile("Global.lua");
table.SaveName = "LuaUnit-TTS";
table.GameDescription = read("description.txt");
table.TabStates["0"].title = "LuaUnit-TTS";
table.TabStates["0"].body = table.GameDescription;
fs.writeFileSync(output, JSON.stringify(table, null, 2), {flag: "wx"});
