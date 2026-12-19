package.path = "src/?.lua;" .. package.path
local original = print
local chat, logs, debugLines = {}, {}, {}
function print(line) table.insert(debugLines, line) end
local projectPrint = print
function printToAll(line) table.insert(chat, line) end
function log(line) table.insert(logs, line) end
Color = {fromHex = function(hex) return hex end}

require("Test.luaunit_tts")
assert(print == projectPrint)
io.stdout:write("ab")
print("private")
assert(#chat == 0 and debugLines[1] == "private")
io.stdout:write("c\t", "d\n")
assert(chat[1] == "abc     d")
for _, format in ipairs({"TEXT", "TAP"}) do
    chat, logs = {}, {}
    local config = require("Test.luaunit_tts_output")
    config.grid, config.yieldFrequency = false, false
    config.chat, config.log = {format = format}, {format = format}
    local root = config.new({result = {}})
    for _, child in ipairs(root.children) do
        child:emit("a\tb\tc\n12")
        child:emitLine("3\tx")
    end
    for _, lines in ipairs({chat, logs}) do
        assert(#lines == 2)
        assert(lines[1] == "a       b       c")
        assert(lines[2] == "123     x")
    end
end
original("Print and tab checks passed")
