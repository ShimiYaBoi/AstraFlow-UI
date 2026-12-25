--!strict
-- AstralFlow UI | Home/Providers/Players.lua
-- Event-driven client-visible population and native server capacity.
local SharedSampler = require(script.Parent.SharedSampler)
local ProviderManager = require(script.Parent.Parent.ProviderManager)
local Players = {}

export type Result = {Count: number, Capacity: number?}
export type ReadPlayers = () -> {any}?
export type ReadCapacity = () -> any
export type Connect = (Added: (any) -> (), Removing: (any) -> (), CapacityChanged: () -> ()) -> SharedSampler.Cleanup

local ATTRIBUTE = "AstralFlowMaxPlayers"
local MAX_SAFE_INTEGER = 9007199254740991

local function NonnegativeInteger(Value: any): boolean
    return type(Value) == "number" and Value >= 0 and Value <= MAX_SAFE_INTEGER and Value % 1 == 0
end

function Players.Normalize(Count: any, Capacity: any): Result?
    if not NonnegativeInteger(Count) then return nil end
    -- Never invent, clamp, or misrepresent capacity. A capacity smaller
    -- than the observed population is inconsistent and is omitted.
    local Max = if NonnegativeInteger(Capacity) and Capacity > 0 and Capacity >= Count then Capacity else nil
    return table.freeze({Count = Count, Capacity = Max})
end

function Players.Describe(Value: any): string?
    if type(Value) ~= "table" then return nil end
    local Result = Players.Normalize(Value.Count, Value.Capacity)
    if not Result then return nil end
    if Result.Capacity then return string.format("%.0f / %.0f", Result.Count, Result.Capacity) end
    return string.format("%.0f", Result.Count)
end

local function ReadPopulation(): {Player}
    return game:GetService("Players"):GetPlayers()
end

local function ReadNativeCapacity(): any
    -- Explicit game-owner metadata can override the engine-reported value.
    -- The ordinary client/Studio path does not require that metadata.
    local Ok, Override = pcall(function()
        return game:GetService("ReplicatedStorage"):GetAttribute(ATTRIBUTE)
    end)
    if Ok and NonnegativeInteger(Override) and Override > 0 then
        return Override
    end
    -- MaxPlayers is readable, but the engine can report a different value in
    -- Studio or before its configuration is ready. Normalize validates it;
    -- the provider cannot independently verify a plausible engine value.
    return game:GetService("Players").MaxPlayers
end

local function ConnectPopulation(Added: (any) -> (), Removing: (any) -> (), Changed: () -> ()): SharedSampler.Cleanup
    local Service = game:GetService("Players")
    local RS = game:GetService("ReplicatedStorage")
    local Connections: {RBXScriptConnection} = {}
    local function Disconnect()
        for _, Connection in Connections do Connection:Disconnect() end
        table.clear(Connections)
    end
    local Ok, Err = pcall(function()
        table.insert(Connections, Service.PlayerAdded:Connect(Added))
        table.insert(Connections, Service.PlayerRemoving:Connect(Removing))
        table.insert(Connections, RS:GetAttributeChangedSignal(ATTRIBUTE):Connect(Changed))
    end)
    if not Ok then Disconnect(); error(Err, 0) end
    -- Listen for updates when the environment exposes this property signal.
    -- If unsupported, joins/leaves/metadata changes still refresh the value.
    local SignalOk, Connection = pcall(function()
        return Service:GetPropertyChangedSignal("MaxPlayers"):Connect(Changed)
    end)
    if SignalOk then table.insert(Connections, Connection) end
    return Disconnect
end

function Players.NewSampler(Read: ReadPlayers?, Capacity: ReadCapacity?, ConnectEvents: Connect?): SharedSampler.SamplerObject
    local ReadList = Read or ReadPopulation
    local ReadMax = Capacity or ReadNativeCapacity
    local Connect = ConnectEvents or ConnectPopulation
    return SharedSampler.new(function(C)
        local Revision = 0
        local Known = false
        local Last: Result? = nil
        -- PlayerRemoving can fire before the instance leaves GetPlayers().
        -- Weak identity keys prevent retaining disconnected players.
        local Departing: {[any]: boolean} = setmetatable({}, {__mode = "k"})
        local function Refresh()
            if not C.IsActive() then return end
            Revision += 1
            local Ticket = Revision
            local Ok, List = pcall(ReadList)
            if not C.IsActive() or Ticket ~= Revision then return end
            local CapacityOk, RawMax = pcall(ReadMax)
            if not C.IsActive() or Ticket ~= Revision then return end
            local Result: Result? = nil
            if Ok and type(List) == "table" then
                local Seen: {[any]: boolean} = {}
                local Count = 0
                for _, P in List do
                    if not Seen[P] then
                        Seen[P] = true
                        if not Departing[P] then Count += 1 end
                    end
                end
                for P in Departing do
                    if not Seen[P] then Departing[P] = nil end
                end
                Result = Players.Normalize(Count, if CapacityOk then RawMax else nil)
            end
            if Known and ((Last == nil and Result == nil)
                or (Last ~= nil and Result ~= nil and Last.Count == Result.Count and Last.Capacity == Result.Capacity)) then return end
            Known, Last = true, Result
            C.Publish(Result)
        end
        local Disconnect = Connect(function(P)
            if not C.IsActive() then return end
            Departing[P] = nil
            Refresh()
        end, function(P)
            if not C.IsActive() then return end
            Departing[P] = true
            Refresh()
        end, Refresh)
        C.Defer(Disconnect)
        if C.IsActive() then Refresh() end
    end)
end

local Sampler = Players.NewSampler()

function Players.Start(Context: ProviderManager.Context, Source: SharedSampler.SamplerObject?)
    if not Context.IsActive() then return end
    local Release = (Source or Sampler):Subscribe(function(Value)
        Context.Publish(Value)
    end)
    Context.Defer(Release)
end

function Players.GetSubscriberCount(): number return Sampler:GetSubscriberCount() end
function Players.IsRunning(): boolean return Sampler:IsRunning() end

return Players
