--!strict
-- AstralFlow UI | Home/Providers/FPS.lua
-- Average rendered-frame rate; one shared render connection per distribution.
local SharedSampler = require(script.Parent.SharedSampler)
local ProviderManager = require(script.Parent.Parent.ProviderManager)
local FPS = {}

export type Tone = "Default" | "Success" | "Warning" | "Error"
export type Connect = (OnFrame: (Delta: number) -> ()) -> SharedSampler.Cleanup

local INTERVAL = 1
local EPSILON = 1e-9

local function PositiveFinite(Value: any): boolean
    return type(Value) == "number" and Value > 0 and Value < math.huge
end

-- Count frames across a complete elapsed-time window, rather than averaging
-- instantaneous reciprocals which would bias variable frame rates. Invalid
-- deltas do not advance a measurement; there is no fabricated initial value.
function FPS.NewAccumulator(Interval: number?): (Delta: number) -> (boolean, number?)
    local Period = if Interval == nil then INTERVAL else Interval
    assert(PositiveFinite(Period) and Period >= 0.001, "[AstralFlow] Invalid FPS sample interval")
    local Frames, Elapsed = 0, 0
    return function(Delta: number): (boolean, number?)
        if not PositiveFinite(Delta) then return false, nil end
        Frames += 1
        Elapsed += Delta
        -- Tolerate floating point accumulation at exact sample boundaries.
        if Elapsed + EPSILON < Period then return false, nil end
        local Rate = Frames / Elapsed
        Frames, Elapsed = 0, 0
        if not PositiveFinite(Rate) then return true, nil end
        return true, math.round(Rate)
    end
end

function FPS.Describe(Value: any): (string?, Tone)
    if type(Value) ~= "number" or Value < 0 or Value >= math.huge or Value % 1 ~= 0 then
        return nil, "Default"
    end
    local Tone: Tone = if Value >= 60 then "Success" elseif Value >= 30 then "Warning" else "Error"
    return string.format("%.0f FPS", Value), Tone
end

local function ConnectRender(OnFrame: (Delta: number) -> ()): SharedSampler.Cleanup
    local Connection = game:GetService("RunService").PreRender:Connect(OnFrame)
    return function() Connection:Disconnect() end
end

-- Injectable connection and interval for deterministic Studio verification.
-- The hot render path only accumulates timing; fan-out and GUI mutations are
-- deferred at sample boundaries, never performed directly by the render hook.
function FPS.NewSampler(ConnectFrame: Connect?, Interval: number?): SharedSampler.SamplerObject
    local Connect = ConnectFrame or ConnectRender
    return SharedSampler.new(function(C)
        local Accumulate = FPS.NewAccumulator(Interval)
        local Pending: thread? = nil
        local Latest: number? = nil
        C.Defer(function()
            local Task = Pending
            Pending = nil
            if Task then task.cancel(Task) end
        end)
        local Disconnect = Connect(function(Delta)
            if not C.IsActive() then return end
            local Ready, Value = Accumulate(Delta)
            if not Ready then return end
            Latest = Value
            if Pending then return end
            Pending = task.defer(function()
                Pending = nil
                if C.IsActive() then C.Publish(Latest) end
            end)
        end)
        C.Defer(Disconnect)
    end)
end

local Sampler = FPS.NewSampler()

function FPS.Start(Context: ProviderManager.Context, Source: SharedSampler.SamplerObject?)
    if not Context.IsActive() then return end
    local Release = (Source or Sampler):Subscribe(function(Value)
        Context.Publish(Value)
    end)
    Context.Defer(Release)
end

-- Internal diagnostics; not exposed in the public UI API.
function FPS.GetSubscriberCount(): number return Sampler:GetSubscriberCount() end
function FPS.IsRunning(): boolean return Sampler:IsRunning() end

return FPS
