--!strict
-- AstralFlow UI | Home/Providers/SharedSampler.lua
-- Private reference-counted live source. One generation per active source,
-- shared across subscribers. Measurement and formatting are provider concerns.
local SharedSampler = {}
SharedSampler.__index = SharedSampler

export type Cleanup = () -> ()
export type Subscriber = (Value: any) -> ()
export type SourceContext = {
    IsActive: () -> boolean,
    Publish: (Value: any) -> boolean,
    Defer: (Callback: Cleanup) -> (),
}
export type StartSource = (Context: SourceContext) -> ()
type Entry = {Callback: Subscriber?}
type Run = {Cleanups: {Cleanup}}

export type SamplerObject = typeof(setmetatable({} :: {
    _start: StartSource,
    _entries: {Entry},
    _run: Run?,
    _hasValue: boolean,
    _value: any,
    _revision: number,
    _destroyed: boolean,
}, SharedSampler))

local function SafeCleanup(Callback: Cleanup)
    local Ok, Err = pcall(Callback)
    if not Ok then warn("[AstralFlow] Home sampler cleanup failed: " .. tostring(Err)) end
end

local function ReleaseRun(Run: Run)
    local Callbacks = Run.Cleanups
    Run.Cleanups = {}
    for Index = #Callbacks, 1, -1 do SafeCleanup(Callbacks[Index]) end
end

local function Deliver(Entry: Entry, Value: any)
    local Callback = Entry.Callback
    if not Callback then return end
    local Ok, Err = pcall(Callback, Value)
    if not Ok then warn("[AstralFlow] Home sampler subscriber failed: " .. tostring(Err)) end
end

function SharedSampler.new(Start: StartSource): SamplerObject
    assert(type(Start) == "function", "[AstralFlow] Home sampler requires a source function")
    return setmetatable({
        _start = Start,
        _entries = {} :: {Entry},
        _run = nil :: Run?,
        _hasValue = false,
        _value = nil :: any,
        _revision = 0,
        _destroyed = false,
    }, SharedSampler)
end

function SharedSampler:_clearValue()
    self._hasValue = false
    self._value = nil
    self._revision += 1
end

function SharedSampler:_stop()
    local Run = self._run
    -- Invalidate first, even if a cleanup callback reenters the sampler.
    self._run = nil
    if not Run then return end
    ReleaseRun(Run)
end

function SharedSampler:_publish(Run: Run, Value: any): boolean
    if self._destroyed or self._run ~= Run then return false end
    -- nil is a legitimate unavailable sample, distinct from no sample yet.
    -- Scalar equality suppresses duplicate UI updates. Tables, if used by
    -- future providers, must be immutable and replaced when their data changes.
    if self._hasValue and self._value == Value then return true end
    self._hasValue = true
    self._value = Value
    self._revision += 1
    local Revision = self._revision
    for _, Entry in table.clone(self._entries) do
        -- A reentrant publish supersedes an older fan-out. A subscriber
        -- removed during delivery is skipped; a newly added one replays
        -- the current sample rather than joining this snapshot.
        if self._destroyed or self._run ~= Run or self._revision ~= Revision then break end
        Deliver(Entry, Value)
    end
    return not self._destroyed and self._run == Run
end

function SharedSampler:_fail(Run: Run)
    if self._destroyed or self._run ~= Run then return end
    -- Invalidate the generation before sending failure. A subscriber cannot
    -- reenter the failed source and replace Unavailable with an old sample.
    self._run = nil
    local Changed = not self._hasValue or self._value ~= nil
    self._hasValue = true
    self._value = nil
    self._revision += 1
    local Revision = self._revision
    local Entries = table.clone(self._entries)
    ReleaseRun(Run)
    if Changed then
        for _, Entry in Entries do
            if self._destroyed or self._revision ~= Revision then break end
            Deliver(Entry, nil)
        end
    end
end

function SharedSampler:_launch()
    if self._destroyed or self._run or #self._entries == 0 then return end
    local Run: Run = {Cleanups = {}}
    self._run = Run
    local function Current(): boolean
        return not self._destroyed and self._run == Run
    end
    local Context: SourceContext = {
        IsActive = Current,
        Publish = function(Value: any): boolean
            return self:_publish(Run, Value)
        end,
        Defer = function(Callback: Cleanup)
            assert(type(Callback) == "function", "[AstralFlow] Sampler cleanup must be a function")
            if Current() then
                table.insert(Run.Cleanups, Callback)
            else
                SafeCleanup(Callback)
            end
        end,
    }
    -- Never block window creation or subscription on engine/service work.
    -- Returning from Start does not stop the source; cleanup owns its lifetime.
    task.defer(function()
        if not Current() then return end
        local Ok, Err = pcall(self._start, Context)
        if not Ok and Current() then
            warn("[AstralFlow] Home sampler start failed: " .. tostring(Err))
            self:_fail(Run)
            -- Existing subscribers retain unavailable; a later subscription
            -- may try a new generation. There is no uncontrolled retry loop.
        end
    end)
end

-- Each call owns an independent, idempotent release. Subscriber callbacks
-- and resource cleanup must be synchronous; sources can run async work and
-- must register cleanup as soon as resources are acquired.
function SharedSampler:Subscribe(Callback: Subscriber): Cleanup
    assert(type(Callback) == "function", "[AstralFlow] Home sampler subscriber must be a function")
    if self._destroyed then return function() end end
    local Entry: Entry = {Callback = Callback}
    table.insert(self._entries, Entry)
    self:_launch()
    if self._hasValue then Deliver(Entry, self._value) end

    return function()
        if not Entry.Callback then return end
        Entry.Callback = nil
        local Index = table.find(self._entries, Entry)
        if Index then table.remove(self._entries, Index) end
        if #self._entries == 0 then
            self:_clearValue()
            self:_stop()
        end
    end
end

function SharedSampler:GetSubscriberCount(): number return #self._entries end
-- Includes deferred startup, but not a failed/stopped generation.
function SharedSampler:IsRunning(): boolean return self._run ~= nil end
function SharedSampler:IsDestroyed(): boolean return self._destroyed end
function SharedSampler:GetLatest(): (boolean, any) return self._hasValue, self._value end

function SharedSampler:Destroy()
    if self._destroyed then return end
    self._destroyed = true
    for _, Entry in self._entries do Entry.Callback = nil end
    table.clear(self._entries)
    self:_clearValue()
    self:_stop()
end

return SharedSampler
