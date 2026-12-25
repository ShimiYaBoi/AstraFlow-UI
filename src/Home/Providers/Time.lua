--!strict
-- AstralFlow UI | Home/Providers/Time.lua
-- Shared device wall-clock samples; per-Home formatting stays in the sink.
local SharedSampler = require(script.Parent.SharedSampler)
local ProviderManager = require(script.Parent.Parent.ProviderManager)
local Time = {}

export type Read = () -> number?
export type Schedule = (Delay: number, Callback: () -> ()) -> SharedSampler.Cleanup
local INTERVAL = 1
local MAX_SAFE_INTEGER = 9007199254740991

function Time.Normalize(Value: any): number?
    if type(Value) ~= "number" or math.abs(Value) > MAX_SAFE_INTEGER or Value % 1 ~= 0 then return nil end
    return Value
end

-- Existing TimeFormat is validated by Configuration.Resolve. This also
-- protects the sink from an invalid timestamp or injected/failed formatter.
function Time.Format(Value: any, Format: string): string?
    local Timestamp = Time.Normalize(Value)
    if Timestamp == nil or type(Format) ~= "string" then return nil end
    local Ok, Text = pcall(os.date, Format, Timestamp)
    if not Ok or type(Text) ~= "string" or not string.find(Text, "%S") then return nil end
    return Text
end

local function ReadClock(): number
    return os.time()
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

-- A single wall-clock read per tick for all Time subscribers. Sample the
-- actual clock on every tick rather than incrementing an internal counter:
-- changes to the device clock naturally appear on the next sample.
function Time.NewSampler(ReadClockValue: Read?, Interval: number?, Scheduler: Schedule?): SharedSampler.SamplerObject
    local ReadValue = ReadClockValue or ReadClock
    local Period = if Interval == nil then INTERVAL else Interval
    assert(type(Period) == "number" and Period >= 0.001 and Period < math.huge, "[AstralFlow] Invalid Time sample interval")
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
            C.Publish(if Ok then Time.Normalize(Raw) else nil)
            if not C.IsActive() then return end
            local Scheduled, Cancel = pcall(ScheduleNext, Period, Tick)
            if not Scheduled or type(Cancel) ~= "function" then
                warn("[AstralFlow] Home Time scheduler failed: " .. tostring(Cancel))
                C.Publish(nil)
                return
            end
            if C.IsActive() then Pending = Cancel else Cancel() end
        end
        Tick()
    end)
end

local Sampler = Time.NewSampler()

function Time.Start(Context: ProviderManager.Context, Source: SharedSampler.SamplerObject?)
    if not Context.IsActive() then return end
    local Release = (Source or Sampler):Subscribe(function(Value)
        Context.Publish(Value)
    end)
    Context.Defer(Release)
end

function Time.GetSubscriberCount(): number return Sampler:GetSubscriberCount() end
function Time.IsRunning(): boolean return Sampler:IsRunning() end

return Time
