--!strict
-- AstralFlow UI | Home/ProviderManager.lua
-- Per-Home provider lifecycle. Payload interpretation and caching belong to
-- individual providers; the manager does not poll or call Roblox services.

local ProviderManager = {}
ProviderManager.__index = ProviderManager

export type Cleanup = () -> ()
export type Context = {
    IsActive: () -> boolean,
    Publish: (Payload: any) -> boolean,
    Defer: (Callback: Cleanup) -> (),
}
export type StartProvider = (Context) -> ()
export type ApplyResult = (Payload: any) -> ()
export type State = "Registered" | "Starting" | "Active" | "Failed" | "Stopped"

type Run = {
    Active: boolean,
    Cleanups: {Cleanup},
}
type Entry = {
    Key: string,
    Start: StartProvider,
    Apply: ApplyResult,
    State: State,
    Run: Run?,
}

export type ManagerObject = typeof(setmetatable({} :: {
    _enabled: {[string]: boolean},
    _entries: {[string]: Entry},
    _order: {Entry},
    _running: boolean,
    _stopping: boolean,
    _destroyed: boolean,
}, ProviderManager))

local function ValidKey(Key: any): boolean
    return type(Key) == "string" and string.find(Key, "%S") ~= nil
end

local function CleanupSafely(Key: string, Callback: Cleanup)
    local Ok, Err = pcall(Callback)
    if not Ok then
        warn("[AstralFlow] Home provider '" .. Key .. "' cleanup failed: " .. tostring(Err))
    end
end

local function Finish(Entry: Entry, State: State)
    local Run = Entry.Run
    -- Invalidate before any user/provider callback can reenter the manager.
    Entry.Run = nil
    Entry.State = State
    if not Run then return end
    Run.Active = false
    local Callbacks = Run.Cleanups
    Run.Cleanups = {}
    for Index = #Callbacks, 1, -1 do
        CleanupSafely(Entry.Key, Callbacks[Index])
    end
end

function ProviderManager.new(EnabledKeys: {string}): ManagerObject
    assert(type(EnabledKeys) == "table", "[AstralFlow] Home provider keys must be an array")
    local Enabled: {[string]: boolean} = {}
    local Count, Highest = 0, 0
    for Index, Key in pairs(EnabledKeys) do
        assert(type(Index) == "number" and Index >= 1 and Index % 1 == 0,
            "[AstralFlow] Home provider keys must be a dense array")
        assert(ValidKey(Key) and not Enabled[Key], "[AstralFlow] Invalid or duplicate Home provider key")
        Enabled[Key] = true
        Count += 1
        Highest = math.max(Highest, Index)
    end
    assert(Count == Highest, "[AstralFlow] Home provider keys must be a dense array")

    return setmetatable({
        _enabled = Enabled,
        _entries = {} :: {[string]: Entry},
        _order = {} :: {Entry},
        _running = false,
        _stopping = false,
        _destroyed = false,
    }, ProviderManager)
end

function ProviderManager:_launch(Entry: Entry)
    if self._destroyed or not self._running or Entry.Run or self._entries[Entry.Key] ~= Entry then return end
    local Run: Run = {Active = true, Cleanups = {}}
    Entry.Run = Run
    Entry.State = "Starting"

    local function Current(): boolean
        return Run.Active and self._running and not self._destroyed
            and self._entries[Entry.Key] == Entry and Entry.Run == Run
    end

    local ProviderContext: Context = {
        IsActive = Current,
        Publish = function(Payload: any): boolean
            if not Current() then return false end
            -- Result sinks must be synchronous. A failed sink cannot break
            -- the provider or other providers; a later result may recover.
            local Ok, Err = pcall(Entry.Apply, Payload)
            if not Ok then
                warn("[AstralFlow] Home provider '" .. Entry.Key .. "' result failed: " .. tostring(Err))
                return false
            end
            return Current()
        end,
        Defer = function(Callback: Cleanup)
            assert(type(Callback) == "function", "[AstralFlow] Provider cleanup must be a function")
            if Current() then
                table.insert(Run.Cleanups, Callback)
            else
                -- A yielding Start may acquire a resource after teardown.
                -- Release it immediately rather than retaining it forever.
                CleanupSafely(Entry.Key, Callback)
            end
        end,
    }

    -- Initialization never blocks CreateWindow or tab selection. Engine
    -- requests already in flight may finish, but stale contexts cannot publish.
    task.defer(function()
        if not Current() then return end
        Entry.State = "Active"
        local Ok, Err = pcall(Entry.Start, ProviderContext)
        if not Ok and Current() then
            warn("[AstralFlow] Home provider '" .. Entry.Key .. "' start failed: " .. tostring(Err))
            Finish(Entry, "Failed")
        end
    end)
end

-- Register only enabled keys. Duplicates and disabled keys are safe no-ops.
-- The result sink may route a stat payload to a card or an identity payload
-- to the banner; the provider manager intentionally knows neither shape.
function ProviderManager:Register(Key: string, Start: StartProvider, Apply: ApplyResult): boolean
    if self._destroyed or self._stopping then return false end
    assert(ValidKey(Key), "[AstralFlow] Invalid Home provider key")
    assert(type(Start) == "function" and type(Apply) == "function",
        "[AstralFlow] Home provider requires start and result functions")
    if not self._enabled[Key] or self._entries[Key] then return false end

    local Entry: Entry = {Key = Key, Start = Start, Apply = Apply, State = "Registered", Run = nil}
    self._entries[Key] = Entry
    table.insert(self._order, Entry)
    if self._running then self:_launch(Entry) end
    return true
end

function ProviderManager:Start(): boolean
    if self._destroyed or self._stopping or self._running then return false end
    self._running = true
    for _, Entry in self._order do
        self:_launch(Entry)
    end
    return true
end

function ProviderManager:Stop(): boolean
    if self._destroyed or self._stopping or not self._running then return false end
    self._running = false
    self._stopping = true
    for _, Entry in table.clone(self._order) do
        if self._entries[Entry.Key] == Entry then Finish(Entry, "Stopped") end
    end
    self._stopping = false
    return true
end

function ProviderManager:Remove(Key: string): boolean
    if self._destroyed or self._stopping then return false end
    local Entry = self._entries[Key]
    if not Entry then return false end
    self._entries[Key] = nil
    local Index = table.find(self._order, Entry)
    if Index then table.remove(self._order, Index) end
    Finish(Entry, "Stopped")
    return true
end

-- Only the Home owner may change the set of permitted keys. Register still
-- rejects omitted/disabled keys; Remove alone retains the existing contract.
function ProviderManager:_setKeyEnabled(Key: string, Enabled: boolean): boolean
    if self._destroyed or self._stopping then return false end
    assert(ValidKey(Key), "[AstralFlow] Invalid Home provider key")
    assert(type(Enabled) == "boolean", "[AstralFlow] Provider enabled state must be boolean")
    if Enabled then
        self._enabled[Key] = true
    else
        self._enabled[Key] = nil
        self:Remove(Key)
    end
    return not self._destroyed
end

function ProviderManager:GetState(Key: string): State?
    local Entry = self._entries[Key]
    return if Entry then Entry.State else nil
end

function ProviderManager:GetProviderCount(): number
    return #self._order
end

-- Includes queued starts and live contexts, not failed or stopped providers.
function ProviderManager:GetActiveCount(): number
    if not self._running or self._destroyed then return 0 end
    local Count = 0
    for _, Entry in self._order do
        if Entry.Run and Entry.Run.Active then Count += 1 end
    end
    return Count
end

function ProviderManager:IsRunning(): boolean return self._running end
function ProviderManager:IsDestroyed(): boolean return self._destroyed end

function ProviderManager:Destroy()
    if self._destroyed then return end
    self._destroyed = true
    self._running = false
    local Entries = self._order
    self._order = {}
    table.clear(self._entries)
    table.clear(self._enabled)
    for _, Entry in Entries do Finish(Entry, "Stopped") end
end

return ProviderManager
