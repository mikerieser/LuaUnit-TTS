--- @module luaunit_tts
-- Bootstrap for the TTS LuaUnit port: loads core runner, env shim, multi-output,
-- auto-inits on require, and wraps all entry points in coroutines by name.

local lu = require("Test.luaunit")
require("Test.luaunit_tts_env")
local TTSOutput = require("Test.luaunit_tts_output")
TTSOutput.currentRunner = nil

--- Initialize the TTS LuaUnit port.
--- @param scriptOwner :LuaGameObjectScript  drives coroutines & chat/log output
--- @param gridOwner   :LuaGameObjectScript? where the Grid UI attaches
function lu.init(scriptOwner, gridOwner)
    assert(scriptOwner, "luaunit_tts.init: scriptOwner is required")
    lu.LuaUnit.scriptOwner = scriptOwner
    TTSOutput.gridOwner = gridOwner or scriptOwner
    lu.LuaUnit.outputType = TTSOutput
end

-- Auto‐initialize when required inside a TTS object script
local _self = rawget(_G, "self")
if _self then
    lu.init(_self)
end

-- Wrap all core runner methods so they execute inside a named TTS coroutine.
local function wrapWithCoroutine(methodName)
    local orig = lu.LuaUnit[methodName]
    lu.LuaUnit[methodName] = function(self, ...)
        assert(self.scriptOwner,
                "luaunit_tts: call luaunit_tts.init(self[, gridOwner]) in onLoad")
        local args = { ... }
        local coroName = "__luaunit_" .. methodName .. "_coro"
        TTSOutput.currentRunner = self
        
        _G[coroName] = function()
            orig(self, table.unpack(args))
            return 1
        end
        
        startLuaCoroutine(self.scriptOwner, coroName)
    end
end

local methods = { "run", "runSuite", "runSuiteByNames", "runSuiteByInstances" }
for _, method in ipairs(methods) do
    wrapWithCoroutine(method)
end

--- Yield the test coroutine until a condition is met
--- @param conditionFunc function():boolean
function lu.await(conditionFunc)
    return coroutine.yield(conditionFunc)
end

-- Optional developer check. No request is made by requiring this module.
function lu.checkForUpdates(warn)
    warn = warn or print
    local url = "https://raw.githubusercontent.com/mikerieser/LuaUnit-TTS/main/VERSION"
    local function parts(text)
        local major, minor, patch = (text or ""):match("^%s*(%d+)%.(%d+)%.(%d+)%s*$")
        if major then return {tonumber(major), tonumber(minor), tonumber(patch)} end
    end
    local function unavailable()
        warn("Warning: LuaUnit-TTS update check unavailable.")
    end
    local function compare(request)
        local latest = not request.is_error and request.response_code == 200 and parts(request.text)
        local installed = parts(lu.TTS_VERSION)
        if not latest or not installed then return unavailable() end
        for i = 1, 3 do
            if latest[i] > installed[i] then
                warn("Warning: LuaUnit-TTS " .. lu.TTS_VERSION .. " is outdated. Version "
                    .. table.concat(latest, ".") .. " is available.")
                return
            end
            if latest[i] < installed[i] then return end
        end
    end
    if not WebRequest or not pcall(WebRequest.get, url, compare) then unavailable() end
end

--- Return two TTS callbacks for an independently runnable suite in this scope.
function lu.externalSuite(name, scope, gridOwner)
    local read
    local function begin(runId, filter)
        assert(filter == nil or type(filter) == "string", "expected a string filter")
        local cancel
        read, cancel = TTSOutput.ExternalOutput.arm(TTSOutput, runId, name, scope)
        TTSOutput.gridOwner = gridOwner or lu.LuaUnit.scriptOwner
        local ok, err
        if filter and filter ~= "" then
            -- Quote punctuation, including LuaUnit's leading ! exclusion marker.
            read(runId, name).filter = filter
            local pattern = filter:gsub("(%W)", "%%%1")
            ok, err = pcall(lu.LuaUnit.run, lu.LuaUnit, "-p", pattern)
        else
            ok, err = pcall(lu.LuaUnit.run, lu.LuaUnit)
        end
        if not ok then cancel() error(err) end
    end
    return begin, function(id, suite)
        if read then return read(id, suite) end
    end
end

return lu
