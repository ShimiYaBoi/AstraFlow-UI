--!strict
-- AstralFlow UI | Home/Providers/Uptime.lua
-- Shared client-session elapsed time; unrelated to wall clock and UI lifetime.
local SharedSampler = require(script.Parent.SharedSampler)
local ProviderManager = require(script.Parent.Parent.ProviderManager)
local Uptime = {}

export type Read = () -> number?
export type Schedule = (Delay: number, Callback: () -> ()) -> SharedSampler.Cleanup
local INTERVAL = 1
local MAX_SAFE_INTEGER = 9007199254740991

function Uptime.Normalize(Value: any): number?
    if type(Value) ~= "number" or Value ~= Value or Value < 0 or Value > MAX_SAFE_INTEGER then return nil end
    return math.floor(Value)
end

-- Duration, not a time of day: hours accumulate beyond 24.
function Uptime.Format(Value: any): string?
    local Seconds = Uptime.Normalize(Value)
    if Seconds == nil then return nil end
    local Hours = math.floor(Seconds / 3600)
    local Minutes = math.floor(Seconds % 3600 / 60)
    return string.format("%02.0f:%02d:%02d", Hours, Minutes, Seconds % 60)
end

local function ReadClock(): number
    -- Roblox elapsed game time on the client, not wall clock or UI age.
    return time()
end

local function ScheduleTick(Delay: number, Callback: () -> ()): SharedSampler.Cleanup
    local Pending: thread? = nil
    Pending = task.delay(Delay, function()
        Pending = nil
        Callback()
    end)
    return function()
        local Task = Pending
        Pending = nil
        if Task then task.cancel(Task) end
    end
end

-- One elapsed-time read per tick for all Uptime subscribers. Always sample
-- the actual session clock, not an incremented counter, so delayed ticks
-- and source teardown/restart never introduce drift or reset the duration.
function Uptime.NewSampler(ReadClockValue: Read?, Interval: number?, Scheduler: Schedule?): SharedSampler.SamplerObject
    local ReadValue = ReadClockValue or ReadClock
    local Period = if Interval == nil then INTERVAL else Interval
    assert(type(Period) == "number" and Period >= 0.001 and Period < math.huge, "[AstralFlow] Invalid Uptime sample interval")
    local ScheduleNext = Scheduler or ScheduleTick
    return SharedSampler.new(function(C)
        local Pending: SharedSampler.Cleanup? = nil
        C.Defer(function()
            local Cancel = Pending
            Pending = nil
            if Cancel then Cancel() end
        end)
        local function Tick()
            Pending = nil
            if not C.IsActive() then return end
            local Ok, Raw = pcall(ReadValue)
            if not C.IsActive() then return end
            C.Publish(if Ok then Uptime.Normalize(Raw) else nil)
            if not C.IsActive() then return end
            local Scheduled, Cancel = pcall(ScheduleNext, Period, Tick)
            if not Scheduled or type(Cancel) ~= "function" then
                warn("[AstralFlow] Home Uptime scheduler failed: " .. tostring(Cancel))
                C.Publish(nil)
                return
            end
            if C.IsActive() then Pending = Cancel else Cancel() end
        end
        Tick()
    end)
end

local Sampler = Uptime.NewSampler()

function Uptime.Start(Context: ProviderManager.Context, Source: SharedSampler.SamplerObject?)
    if not Context.IsActive() then return end
    local Release = (Source or Sampler):Subscribe(function(Value)
        Context.Publish(Value)
    end)
    Context.Defer(Release)
end

function Uptime.GetSubscriberCount(): number return Sampler:GetSubscriberCount() end
function Uptime.IsRunning(): boolean return Sampler:IsRunning() end

return Uptime
