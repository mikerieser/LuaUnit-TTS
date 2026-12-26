"""Build with Python 3 and reportlab. No external assets required."""
from pathlib import Path
from reportlab.pdfgen.canvas import Canvas
from reportlab.lib.colors import HexColor

W, H = 640, 800
out = Path(__file__).resolve().with_name("Getting-Started.pdf")
c = Canvas(str(out), pagesize=(W, H), invariant=True)
c.setTitle("Getting Started with LuaUnit-TTS")
c.setAuthor("LuaUnit-TTS")
ink, paper, white = "#112945", "#F8F5EB", "#FFFFFF"
teal, mint, red = "#006D65", "#68E8C2", "#BC3041"
green, orange, yellow = "#138450", "#DF5B16", "#F7BF38"
url = "https://github.com/mikerieser/LuaUnit-TTS"


def box(x, y, w, h, color, r=0):
    c.setFillColor(HexColor(color))
    c.roundRect(x, H-y-h, w, h, r, fill=1, stroke=0)


def text(x, y, s, size=20, color=ink, font="Helvetica", center=False):
    c.setFillColor(HexColor(color))
    c.setFont(font, size)
    width = c.stringWidth(s, font, size)
    assert (x + width/2 if center else x + width) <= W-24, s
    (c.drawCentredString if center else c.drawString)(x, H-y, s)


def title(y, s, size=34, color=ink):
    text(40, y, s, size, color, "Helvetica-Bold")


def body(y, *lines, color=ink):
    for i, s in enumerate(lines):
        text(40, y+27*i, s, 20, color)


def start(n, topic):
    box(0, 0, W, H, paper)
    box(0, 0, W, 58, ink)
    text(40, 37, "LuaUnit-TTS", 21, mint, "Helvetica-Bold")
    text(210, 36, topic.upper(), 15, white, "Helvetica-Bold")
    text(542, 37, f"0{n} / 04", 17, white, "Helvetica-Bold")
    box(40, 742, 560, 2, teal)
    text(40, 774, "github.com/mikerieser/LuaUnit-TTS", 17, teal, "Helvetica-Bold")
    c.linkURL(url, (39, 15, 350, 52), relative=0)
    text(453, 774, "SOURCE CODE", 15, teal, "Helvetica-Bold")


def code(y, lines, size=18):
    lines = lines.splitlines()
    box(40, y, 560, 32+len(lines)*25, ink, 10)
    for i, line in enumerate(lines):
        text(56, y+31+25*i, line, size, mint if "assert" in line or "max" in line else white, "Courier-Bold")


start(1, "Tabletop Simulator")
box(0, 58, W, 308, ink)
title(121, "Getting Started", 50, white)
title(172, "with LuaUnit-TTS", 43, mint)
body(221, "A ship has 3 health. It takes 5 damage.",
     "How much health should it have left?", color=white)
for x, color in [(42, mint), (81, mint), (120, mint)]:
    box(x, 294, 32, 32, color, 5)
text(173, 319, "3 HP", 22, white, "Helvetica-Bold")
text(265, 319, "- 5 damage", 22, white, "Helvetica-Bold")
text(451, 319, "=  ? HP", 25, mint, "Helvetica-Bold")
title(418, "Try it at the table")
body(458, "1. Pick up the white checker and drop it.",
     "2. Wait for the Test Progress grid to appear.",
     "3. Click the red square in the first row.")
box(40, 549, 560, 90, "#FBE3DF", 10)
text(61, 584, "Expected   0", 26, ink, "Helvetica-Bold")
text(330, 584, "Actual   -2", 26, red, "Helvetica-Bold")
text(61, 618, "The ship should stop at zero. The example has a bug.", 19)
body(683, "A test checks a rule by comparing the answer you",
     "expect with the answer your code actually gives.")
c.showPage()

start(2, "Read the grid")
title(119, "What does each square mean?", 35)
body(160, "The first four tests show four possible outcomes.",
     "Click a square to read its details in chat.")
for i, (color, label, detail) in enumerate([
    (green, "Pass", "5 health minus 2 damage leaves 3."),
    (red, "Failure", "The rule says 0. The code returned -2."),
    (orange, "Error", "A missing damage value stopped the calculation."),
    (yellow, "Skipped", "The shield rule is still being designed.")]):
    y = 220+i*73
    box(40, y, 52, 52, color, 7)
    text(66, y+35, str(i+1), 23, ink if i==3 else white, "Helvetica-Bold", True)
    text(111, y+20, label, 20, ink, "Helvetica-Bold")
    text(111, y+47, detail, 18)
body(531, "The other 100 squares check ordinary hits of different",
     "sizes. All 100 should pass. Close the grid with X.")
title(611, "One suite, three ways to see it", 27)
for i, (name, detail) in enumerate([
    ("White", "Global tests with the grid on screen."),
    ("Black", "Global tests with the grid on the checker."),
    ("Red", "Object tests with JSON details on click.")]):
    text(40, 652+i*31, name, 19, teal, "Helvetica-Bold")
    text(125, 652+i*31, detail, 19)
c.showPage()

start(3, "The example")
title(120, "Why did the test turn red?")
body(162, "The demo subtracts damage from health. It forgets",
     "to stop at zero when the hit is larger than the ship's HP.")
code(216, """local function applyDamage(health, damage)
    return health - damage
end""")
title(370, "The test records the rule", 27)
code(393, """function TestDamage:test_2_health_floor()
    lu.assertEquals(0, applyDamage(3, 5))
end""")
body(542, "The first argument is the expected answer. The second",
     "is the result from the game. LuaUnit compares them.")
title(624, "A fix for the game rule", 27)
code(645, "return math.max(0, health - damage)")
text(40, 728, "The demo keeps the bug so everyone can inspect it.", 18)
c.showPage()

start(4, "Your own mod")
title(119, "Run a test on your checker")
body(157, "Use a development save and a Lua editor that bundles",
     "require calls, such as TTS Lua for VS Code.")
title(235, "1    Copy four files", 25)
body(270, "Open the GitHub repository below. From src/Test, copy",
     "these files to Test/ under your Lua source root.")
code(319, """luaunit.lua           luaunit_tts.lua
luaunit_tts_env.lua   luaunit_tts_output.lua""")
title(448, "2    Put this script on a checker", 25)
code(468, """local lu = require("Test.luaunit_tts")
TestShip = {}
function TestShip:test_hit()
    lu.assertEquals(3, 5 - 2)
end
function onDrop()
    lu.LuaUnit:run()
end""")
text(40, 730, "3    Save & Play. Drop the checker. Look for one green square.", 18, teal, "Helvetica-Bold")
c.showPage()
c.save()

