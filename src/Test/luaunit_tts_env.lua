--[[────────────────────────────────────────────────────────────────────────────
    LuaUnit Bootstrap for TTS
    Thin bootstrap that loads upstream LuaUnit, installs the TTS‑specific
    environment stubs, and handles tab expansion for output.
────────────────────────────────────────────────────────────────────────────]] --
local Emitter = {}

function Emitter:init()
    self.buffer = ""
end

function Emitter:emit(...)
    -- Expand tabs relative to the current line, including earlier writes.
    for i = 1, select("#", ...) do
        local text = tostring(select(i, ...))
        local start = 1
        for pos, separator in text:gmatch("()([\t\n])") do
            self.buffer = self.buffer .. text:sub(start, pos - 1)
            if separator == "\n" then
                self:flush(self.buffer)
                self.buffer = ""
            else
                self.buffer = self.buffer .. string.rep(" ", 8 - #self.buffer % 8)
            end
            start = pos + 1
        end
        self.buffer = self.buffer .. text:sub(start)
    end
end

function Emitter:emitLine(line)
    if line then
        self:emit(line)
    end
    self:emit("\n")
end

-- Export Emitter globally so other modules can use it
_G.Emitter = Emitter

-- Buffer stdout independently of the host or project print function.
local stdoutEmitter = setmetatable({}, { __index = Emitter })
stdoutEmitter:init()
stdoutEmitter.flush = function(_, line)
    printToAll(line)
end

-- Replace io.stdout with Emitter-based version
io = io or {}
io.stdout = {}
io.stdout.write = function(_, ...)
    stdoutEmitter:emit(...)
end

io.stdout.flush = function() end

function os.getenv(key)
    local fake_env = {
        LUAUNIT_OUTPUT = "text",
        LUAUNIT_JUNIT_FNAME = "junit.xml",
        LUAUNIT_DATEFMT = "%Y-%m-%d %H:%M:%S"
    }
    return fake_env[key] or nil
end

os.exit = function()
    error("For Tabletop Simulator features related to the command line arguments are disabled.")
end

io.open = function(_, _)
    return nil, "io.open is disabled in TTS"
end
