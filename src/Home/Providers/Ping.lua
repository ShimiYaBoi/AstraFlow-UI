--!strict
-- AstralFlow UI | Home/Providers/Ping.lua
-- Native round-trip network latency; shared one-second polling per distribution.
local SharedSampler = require(script.Parent.SharedSampler)
local ProviderManager = require(script.Parent.Parent.ProviderManager)
local Ping = {}

export type Tone = "Default" | "Success" | "Warning" | "Error"
export type Read = () -> number?
-- Schedule must return an idempotent cancellation function and invoke the
-- callback asynchronously, at most once. The production scheduler is task.delay.
export type Schedule = (Delay: number, Callback: () -> ()) -> SharedSampler.Cleanup

local INTERVAL = 1
local MAX_SAFE_INTEGER = 9007199254740991

local function ValidMilliseconds(Value: any): boolean
    return type(Value) == "number" and Value >= 0 and Value <= MAX_SAFE_INTEGER and Value % 1 == 0
end

function Ping.ToMilliseconds(Seconds: any): number?
    if type(Seconds) ~= "number" or Seconds < 0 or Seconds ~= Seconds or Seconds >= math.huge then return nil end
    -- GetNetworkPing returns seconds of round-trip latency, not one-way time.
    local Scaled = Seconds * 1000
    if Scaled > MAX_SAFE_INTEGER then return nil end
    local Milliseconds = math.round(Scaled)
    return if ValidMilliseconds(Milliseconds) then Milliseconds else nil
end

function Ping.Describe(Value: any): (string?, Tone)
    if not ValidMilliseconds(Value) then return nil, "Default" end
    local Tone: Tone = if Value < 60 then "Success" elseif Value < 120 then "Warning" else "Error"
    return string.format("%.0f ms", Value), Tone
end

local function ReadNetwork(): number?
    local Player = game:GetService("Players").LocalPlayer
    return if Player then Player:GetNetworkPing() else nil
end

local function SchedulePoll(Delay: number, Callback: () -> ()): SharedSampler.Cleanup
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

-- One read per completed poll, one outstanding timer, no overlapping reads
-- in a generation. Read errors/invalid results publish unavailable and
-- recover on the next scheduled poll. No requests while unsubscribed.
function Ping.NewSampler(ReadSeconds: Read?, Interval: number?, Scheduler: Schedule?): SharedSampler.SamplerObject
    local ReadValue = ReadSeconds or ReadNetwork
    local Period = if Interval == nil then INTERVAL else Interval
    assert(type(Period) == "number" and Period >= 0.001 and Period < math.huge, "[AstralFlow] Invalid Ping sample interval")
    local ScheduleNext = Scheduler or SchedulePoll
    return SharedSampler.new(function(C)
        local Pending: SharedSampler.Cleanup? = nil
        C.Defer(function()
            local Cancel = Pending
            Pending = nil
            if Cancel then Cancel() end
        end)
        local function Poll()
            Pending = nil
            if not C.IsActive() then return end
            local Ok, Seconds = pcall(ReadValue)
            if not C.IsActive() then return end
            C.Publish(if Ok then Ping.ToMilliseconds(Seconds) else nil)
            if not C.IsActive() then return end
            local Scheduled, Cancel = pcall(ScheduleNext, Period, Poll)
            if not Scheduled or type(Cancel) ~= "function" then
                -- A scheduler failure cannot spin, silently retain stale
                -- latency, or crash another provider. No automatic retry.
                warn("[AstralFlow] Home Ping scheduler failed: " .. tostring(Cancel))
                C.Publish(nil)
                return
            end
            if C.IsActive() then Pending = Cancel else Cancel() end
        end
        Poll() -- initial sample is deferred by SharedSampler startup
    end)
end

local Sampler = Ping.NewSampler()

function Ping.Start(Context: ProviderManager.Context, Source: SharedSampler.SamplerObject?)
    if not Context.IsActive() then return end
    local Release = (Source or Sampler):Subscribe(function(Value)
        Context.Publish(Value)
    end)
    Context.Defer(Release)
end

function Ping.GetSubscriberCount(): number return Sampler:GetSubscriberCount() end
function Ping.IsRunning(): boolean return Sampler:IsRunning() end

return Ping
