--[[────────────────────────────────────────────────────────────────────────────
    LuaUnit Multi-Output Handler for TTS
    Drop-in replacement to route LuaUnit output to multiple destinations
    (chat, system log, grid GUI) while reusing LuaUnit formatters.
────────────────────────────────────────────────────────────────────────────]] --

local M = require("Test.luaunit")

--[[
    TTSOutput: These are the defaults for the TTSOutput object:
    * chat: ChatOutput (default: enabled) uses verbose output in TAP format to the chat window.
    * log: LogOutput (default: enabled) uses low verbosity output in TEXT format to the system console.
    * grid: GridOutput (default: enabled if gridOwner exists) uses a clickable GUI grid to show test results.
    * gridClickFormat: PRETTY uses LuaUnit's prettystr, JSON reports the selected test.
    * colors: color scheme for all outputs (default: see below) can easily be overridden by the user.
    * yieldFrequency: (default: 10) number of tests between each coroutine.yield
]]
M.TTS_VERSION = "2.0.1"

--- @class TTSOutput: genericOutput
TTSOutput = {
    chat = { format = "TAP", verbosity = M.VERBOSITY_VERBOSE },
    log = { format = "TEXT", verbosity = M.VERBOSITY_LOW },
    gridClickFormat = "PRETTY", -- PRETTY or JSON
    external = false, -- optional one-shot result channel
    grid = true,
    gridOwner = nil, -- set to the object that owns the UI (usually self)
    yieldFrequency = 10, -- number of tests between each coroutine.yield
    
    -- Colors used by all outputs
    colors = {
        [M.NodeStatus.SUCCESS] = "#00FF00", -- bright green (test passed)
        [M.NodeStatus.FAIL] = "#FF0000", -- bright red (test failed)
        [M.NodeStatus.ERROR] = "#FF6600", -- dark orange (test had runtime error)
        [M.NodeStatus.SKIP] = "#FFFF00", -- yellow (test skipped)
        INFO = "#FFFDD0", -- cream (generic info)
        UNKNOWN = "#FF00FF", -- magenta
    },
    
    -- Factory method for LuaUnit's outputType.new() call
    new = function(runner)
        return buildTTSOutput(runner, TTSOutput)
    end
}

--[[────────────────────────────────────────────────────────────────────────────
    TTSMultiOutput: Composite root that delegates to child outputs
────────────────────────────────────────────────────────────────────────────]] --
--- @class TTSMultiOutput: genericOutput
local TTSMultiOutput = { __class__ = "TTSMultiOutput" }
TTSMultiOutput.__index = TTSMultiOutput
setmetatable(TTSMultiOutput, { __index = M.genericOutput })

function TTSMultiOutput.new(runner)
    local t = M.genericOutput.new(runner)
    t.children = {}
    return setmetatable(t, TTSMultiOutput)
end

function TTSMultiOutput:add(child)
    table.insert(self.children, child)
end

-- Delegate all lifecycle methods to child outputs
setmetatable(TTSMultiOutput, {
    __index = function(_, method)
        return function(self, ...)
            for _, child in ipairs(self.children) do
                if child[method] then
                    child[method](child, ...)
                end
            end
        end
    end
})

--[[────────────────────────────────────────────────────────────────────────────
    Output Class Hierarchy:

    M.genericOutput (LuaUnit base)
    ├── TTSMultiOutput (TTS port - composite, delegates to children)
    │
    ├── OUTPUT FORMATTERS (what to output)
    │   ├── M.TextOutput (human readable format)
    │   ├── M.TapOutput (human/machine readable format)
    │   └── JsonOutput (structured suite summary)
    │
    ├── OUTPUT DECORATORS (TTS port - where to output)
    │   ├── ChatOutput (decorates any formatter with colored output to chat window)
    │   └── LogOutput (decorates any formatter with output to system console)
    │
    ├── DIRECT OUTPUTS (TTS port - special destinations)
    │   ├── GridOutput (visual results and test details on click)
    │   └── ExternalOutput (retained suite result for automation)
    │
    └── YieldOutput (TTS port - controls coroutine yieldFrequency)
────────────────────────────────────────────────────────────────────────────]] --

-- Snapshot finalized LuaUnit counts without retaining the runner or test nodes.
local function diagnostic(node)
    return { name = node.testName, message = tostring(node.msg or ""),
             trace = tostring(node.stackTrace or "") }
end

local function testSummary(node)
    return { name = node.testName, status = node.status }
end

local function details(nodes)
    local list = {}
    for i, node in ipairs(nodes) do
        list[i] = diagnostic(node)
    end
    return list
end

local function formatResult(counts, summaryOnly)
    local result = {
        success = counts.successCount,
        failure = counts.failureCount,
        error = counts.errorCount,
        skipped = counts.skippedCount,
        total = counts.runCount + counts.skippedCount
    }
    if not summaryOnly then
        result.failures = details(counts.failedTests)
        result.errors = details(counts.errorTests)
    end
    return result
end

local JsonOutput = { new = M.genericOutput.new }

-- Emit one complete JSON value, without the text emitter's line processing.
function JsonOutput:endSuite()
    if self.verbosity == M.VERBOSITY_QUIET then return end
    local report = formatResult(self.result, self.verbosity <= M.VERBOSITY_LOW)
    if report.failure == 0 then report.failures = nil end
    if report.error == 0 then report.errors = nil end
    if self.verbosity >= M.VERBOSITY_VERBOSE then
        report.tests = {}
        for i, node in ipairs(self.result.allTests) do
            report.tests[i] = testSummary(node)
        end
    end
    self:flush(JSON.encode(report))
end

local formatters = { TAP = M.TapOutput, TEXT = M.TextOutput, JSON = JsonOutput }

local FormatterDecorator = {}
function FormatterDecorator._init(decorator, runner, colors, config)
    local formatter = formatters[config.format] or M.TextOutput
    local self = formatter.new(runner)
    
    self.colors = colors or TTSOutput.colors
    self.verbosity = config.verbosity or M.VERBOSITY_DEFAULT
    for k, v in pairs(_G.Emitter) do
        self[k] = v
    end
    self:init()
    
    return setmetatable(self, {
        __index = function(_, k)
            return decorator[k] or formatter[k]
        end
    })
end

local _colorCache = {}
local function colorFromHex(hex)
    local c = _colorCache[hex]
    if not c then
        c = Color.fromHex(hex)
        _colorCache[hex] = c
    end
    return c
end

local function statusColor(colors, status)
    return colors[status] or colors.INFO
end

--[[────────────────────────────────────────────────────────────────────────────
    ChatOutput: Colored chat window output wrapping a configured formatter
────────────────────────────────────────────────────────────────────────────]] --
--- @class ChatOutput wraps a configured formatter
local ChatOutput = { __class__ = "ChatOutput" }
ChatOutput.__index = ChatOutput

function ChatOutput.new(runner, colors, config)
    return FormatterDecorator._init(ChatOutput, runner, colors, config)
end

function ChatOutput:flush(line)
    local node = self.result.currentNode
    local hex = statusColor(self.colors, node and node.status or "INFO")
    printToAll(line, colorFromHex(hex))
end

--[[────────────────────────────────────────────────────────────────────────────
    LogOutput: System console output wrapping a configured formatter
────────────────────────────────────────────────────────────────────────────]] --
--- @class LogOutput wraps a configured formatter
local LogOutput = { __class__ = "LogOutput" }
LogOutput.__index = LogOutput

function LogOutput.new(runner, colors, config)
    return FormatterDecorator._init(LogOutput, runner, colors, config)
end

function LogOutput:flush(line)
    log(line)
end

-- ExternalOutput: retain one structured result for polling.
-- One retained record per invocation. Readers can keep the same table while polling.
local ResultStore = {}

function ResultStore.new(runId, suite, scope)
    assert(type(runId) == "string" and runId ~= "", "missing runId")
    assert(type(suite) == "string" and suite ~= "", "missing suite")
    assert(type(scope) == "string" and scope ~= "", "missing scope")
    return {
        protocol = "luaunit-tts", version = 1, runId = runId,
        frameworkVersion = M.TTS_VERSION, suite = suite, scope = scope, status = "pending"
    }
end

function ResultStore.read(record, id, name)
    if id == record.runId and name == record.suite then return record end
end

function ResultStore.complete(record, fields)
    if record.status ~= "pending" then return end
    for key, value in pairs(fields) do record[key] = value end
    record.status = "completed"
end

function ResultStore.cancel(record)
    if record.status == "pending" then record.status = "cancelled" end
end

-- The composite calls this channel after the other outputs finish.
local ExternalOutput = {}
ExternalOutput.__index = ExternalOutput

function ExternalOutput.new(runId, suite, scope)
    return setmetatable({ result = ResultStore.new(runId, suite, scope) }, ExternalOutput)
end

function ExternalOutput:read(id, name)
    return ResultStore.read(self.result, id, name)
end

function ExternalOutput:attach(root, runner, config)
    assert(not self.config and self.result.status == "pending", "channel already used")
    self.config = config
    self.counts = runner.result
    root:add(self)
end

local function release(channel)
    local config = channel.config
    if config and config.external == channel then config.external = false end
    channel.config, channel.counts = nil, nil
end

function ExternalOutput:endSuite()
    if not self.counts then return end
    ResultStore.complete(self.result, formatResult(self.counts))
    release(self)
end

function ExternalOutput:cancel()
    ResultStore.cancel(self.result)
    release(self)
end

-- Convenience API for callers that retain only the read and cancel closures.
function ExternalOutput.arm(output, runId, suite, scope)
    assert(not output.external, "suite already armed")
    local channel = ExternalOutput.new(runId, suite, scope)
    output.external = channel
    return function(id, name) return channel:read(id, name) end, function()
        channel:cancel()
        if output.external == channel then output.external = false end
    end
end

TTSOutput.ExternalOutput = ExternalOutput

--[[────────────────────────────────────────────────────────────────────────────
    GridOutput: Grid-based UI output for TTS
────────────────────────────────────────────────────────────────────────────]] --
local function resolveClickFunc(name)
    local prefix = (M.LuaUnit.scriptOwner == Global) and "Global/" or ""
    return prefix .. name
end

local function buildGridUI(originPos)
    local clickFunc = resolveClickFunc("onCloseButtonClick")
    
    local testGrid = {
        tag = "GridLayout",
        attributes = {
            id = "TestGrid",
            cellSize = "50 50",
            spacing = "6 6",
            padding = "10 10 10 10",
            constraint = "FixedColumnCount",
            constraintCount = "10",
            color = "#222222",
            alignment = "UpperCenter"
        },
        children = {}
    }
    local ui = {
        {
            tag = "Panel",
            attributes = {
                id = "TestStatus",
                width = "650",
                height = "700",
                position = originPos or "0 350 -50",
                color = "#666666",
                active = "true"
            },
            children = {
                {
                    tag = "Button",
                    attributes = {
                        id = "CloseButton",
                        text = "X", -- Some TTS fonts omit the Unicode cross.
                        width = "60",
                        height = "60",
                        position = "280 305 0", -- Adjusted for upper-right corner
                        alignment = "MiddleCenter",
                        color = "#DDDDDD",
                        fontStyle = "Bold",
                        textColor = "#FF2222",
                        resizeTextForBestFit = "true",
                        onClick = clickFunc
                    }
                },
                {
                    tag = "VerticalLayout",
                    attributes = {
                        spacing = "10",
                        padding = "10 10 10 10"
                    },
                    children = {
                        {
                            tag = "Text",
                            attributes = {
                                alignment = "MiddleCenter", color = "White",
                                fontStyle = "Bold", resizeTextForBestFit = "true",
                                preferredHeight = "80",
                                text = "Test Progress"
                            }
                        },
                        {
                            tag = "Panel",
                            attributes = {
                                preferredWidth = "580",
                                flexibleHeight = "1",
                                color = "#333333",
                                padding = "10 10 0 10",
                                alignment = "MiddleCenter"
                            },
                            children = {
                                {
                                    tag = "VerticalScrollView",
                                    attributes = {
                                        id = "TestScroll",
                                        preferredHeight = "580",
                                        contentSizeFitter = "vertical",
                                        color = "#222222"
                                    },
                                    children = {
                                        {
                                            tag = "VerticalLayout",
                                            attributes = {
                                                preferredHeight = "580",
                                                contentSizeFitter = "vertical"
                                            },
                                            children = {
                                                testGrid,
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    
    return ui, testGrid
end

function onCloseButtonClick()
    local gridOwner = TTSOutput.gridOwner
    local ui = gridOwner and gridOwner.UI or Global.UI
    ui.setAttribute("TestStatus", "active", "false")
end

--- @class GridOutput: genericOutput
GridOutput = { __class__ = "GridOutput" }
setmetatable(GridOutput, { __index = M.genericOutput })

function onTestSquareClick(_, _, id)
    local runner = TTSOutput.currentRunner
    
    local node = runner.result.allTests[tonumber(id)]
    if not node then
        printToAll("No data for test #" .. id, { 1, 0, 0 })
        return
    end
    
    local text
    if TTSOutput.gridClickFormat == "JSON" then
        local test = diagnostic(node)
        test.status = node.status
        if test.message == "" then test.message = nil end
        if test.trace == "" then test.trace = nil end
        text = JSON.encode(test)
    else
        text = M.prettystr(node)
    end
    printToAll(text, Color.fromHex(TTSOutput.colors[node.status] or TTSOutput.colors.UNKNOWN))
end

function GridOutput.new(runner, config)
    local t = M.genericOutput.new(runner)
    runner.gridOwner = config.gridOwner
    t.gridOwner = config.gridOwner
    t.colors = config.colors or TTSOutput.colors
    return setmetatable(t, { __index = GridOutput })
end

function GridOutput:startSuite()
    local clickFunc = resolveClickFunc("onTestSquareClick")
    
    local isGlobal = (self.gridOwner.guid == "-1")
    local origin = isGlobal and "0 0 0" or nil
    local uiTable, testGrid = buildGridUI(origin)
    
    local totalTests = self:totalTests()
    for i = 1, totalTests do
        local id = tostring(i)
        table.insert(testGrid.children, {
            tag = "Button",
            attributes = {
                id = id,
                onClick = clickFunc,
                width = "50",
                height = "50",
                color = self.colors.INFO,
            }
        })
    end
    
    -- Keep the host's existing HUD and replace only the previous grid.
    local ui = self.gridOwner.UI
    local panels = ui.getXmlTable() or {}
    for i = #panels, 1, -1 do
        local attrs = panels[i].attributes
        if attrs and attrs.id == "TestStatus" then table.remove(panels, i) end
    end
    table.insert(panels, uiTable[1])
    ui.setXmlTable(panels)
end

function GridOutput:endTest(node)
    local id = tostring(node.number)
    local hex = statusColor(self.colors, node.status)
    self.gridOwner.UI.setAttribute(id, "color", hex)
    if self:totalTests() > 100 then
        local completedTests = node.number
        local percent = 1 - (completedTests / self:totalTests())
        self.gridOwner.UI.setAttribute("TestScroll", "verticalNormalizedPosition", tostring(percent))
    end
end

function GridOutput:totalTests()
    return self.runner.result.selectedCount
end

--[[────────────────────────────────────────────────────────────────────────────
    YieldOutput: Isn't really an Output. It's a counter to yield control
    from LuaUnit code to TTS to allow the various outputs to show up.
    It's configurable, as the yield actually introduces a significant performance
    hit when used with the GridOutput. So, if you don't need it, set it to 0.
────────────────────────────────────────────────────────────────────────────]] --
--- @class YieldOutput: genericOutput
local YieldOutput = { __class__ = "YieldOutput" }
YieldOutput.__index = YieldOutput

--- @param freq   number of tests between each coroutine.yield
function YieldOutput.new(freq)
    return setmetatable({ freq = freq, n = 0 }, YieldOutput)
end

function YieldOutput:startSuite(_)
    coroutine.yield(0)
end

function YieldOutput:endSuite(_)
    coroutine.yield(0)
end

function YieldOutput:endTest(_)
    self.n = self.n + 1
    if self.n % self.freq == 0 then
        coroutine.yield(0)
    end
end

---------------------------------------------------------------
-- Factory method to build the complete output graph
---------------------------------------------------------------
function buildTTSOutput(runner, config)
    local root = TTSMultiOutput.new(runner)
    
    -- ChatOutput (enabled unless explicitly disabled)
    if config.chat ~= false then
        root:add(ChatOutput.new(runner, config.colors, config.chat))
    end
    
    -- LogOutput (enabled unless explicitly disabled)
    if config.log ~= false then
        root:add(LogOutput.new(runner, config.colors, config.log))
    end
    
    -- GridOutput (enabled by default if gridOwner exists)
    if config.grid ~= false and config.gridOwner then
        root:add(GridOutput.new(runner, config))
    end
    
    if config.yieldFrequency then
        root:add(YieldOutput.new(config.yieldFrequency))
    end
    
    -- Publish only after all other children, including the final yield.
    if config.external then
        config.external:attach(root, runner, config)
    end
    return root
end

return TTSOutput
