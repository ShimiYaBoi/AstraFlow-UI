--!strict
-- AstralFlow UI | Home/Providers/Region.lua
-- Server metadata and optional native country-level player region.
local SharedSampler = require(script.Parent.SharedSampler)
local ProviderManager = require(script.Parent.Parent.ProviderManager)
local Configuration = require(script.Parent.Parent.Configuration)
local CountryNames = require(script.Parent.CountryNames)
local Region = {}

export type Read = () -> any
export type Connect = (Changed: () -> ()) -> SharedSampler.Cleanup
export type Mode = Configuration.RegionMode
export type Kind = "Player" | "Server"
export type Result = {Kind: Kind, Code: string?}
export type Sources = {Server: SharedSampler.SamplerObject?, Player: SharedSampler.SamplerObject?}

local ATTRIBUTE = "AstralFlowServerRegion"

-- ServerRegion is an uppercase, three-letter airport code. Validate its
-- shape, not an imagined geolocation or the existence of a specific airport.
function Region.Normalize(Value: any): string?
    if type(Value) ~= "string" or not string.match(Value, "^[A-Z][A-Z][A-Z]$") then return nil end
    return Value
end

-- Curated airport-code to metropolitan-area labels. This is a display
-- index, not a list of active Roblox data centers or their exact addresses.
-- No network lookup: future codes remain explicitly unmapped.
type Location = {Name: string, Country: string}
local LOCATIONS: {[string]: Location} = {
    IAD = {Name = "Washington, D.C. area", Country = "Virginia, United States"},
    LAX = {Name = "Los Angeles", Country = "California, United States"},
    SJC = {Name = "San Jose", Country = "California, United States"},
    SFO = {Name = "San Francisco", Country = "California, United States"},
    SEA = {Name = "Seattle", Country = "Washington, United States"},
    DFW = {Name = "Dallas-Fort Worth", Country = "Texas, United States"},
    DAL = {Name = "Dallas", Country = "Texas, United States"},
    ORD = {Name = "Chicago", Country = "Illinois, United States"},
    ATL = {Name = "Atlanta", Country = "Georgia, United States"},
    MIA = {Name = "Miami", Country = "Florida, United States"},
    JFK = {Name = "New York", Country = "New York, United States"},
    LGA = {Name = "New York", Country = "New York, United States"},
    EWR = {Name = "Newark", Country = "New Jersey, United States"},
    YYZ = {Name = "Toronto", Country = "Ontario, Canada"},
    YVR = {Name = "Vancouver", Country = "British Columbia, Canada"},
    MEX = {Name = "Mexico City", Country = "Mexico"},
    GRU = {Name = "São Paulo", Country = "Brazil"},
    LHR = {Name = "London", Country = "United Kingdom"},
    LGW = {Name = "London", Country = "United Kingdom"},
    AMS = {Name = "Amsterdam", Country = "Netherlands"},
    CDG = {Name = "Paris", Country = "France"},
    FRA = {Name = "Frankfurt", Country = "Germany"},
    WAW = {Name = "Warsaw", Country = "Poland"},
    MAD = {Name = "Madrid", Country = "Spain"},
    ARN = {Name = "Stockholm", Country = "Sweden"},
    NRT = {Name = "Tokyo", Country = "Japan"},
    HND = {Name = "Tokyo", Country = "Japan"},
    ICN = {Name = "Seoul", Country = "South Korea"},
    HKG = {Name = "Hong Kong", Country = "China"},
    SIN = {Name = "Singapore", Country = "Singapore"},
    BOM = {Name = "Mumbai", Country = "India"},
    DEL = {Name = "Delhi", Country = "India"},
    CGK = {Name = "Jakarta", Country = "Indonesia"},
    KUL = {Name = "Kuala Lumpur", Country = "Malaysia"},
    SYD = {Name = "Sydney", Country = "Australia"},
    MEL = {Name = "Melbourne", Country = "Australia"},
    DXB = {Name = "Dubai", Country = "United Arab Emirates"},
    JNB = {Name = "Johannesburg", Country = "South Africa"},
}
for _, Location in LOCATIONS do table.freeze(Location) end
table.freeze(LOCATIONS)

-- Preserve the native identifier as detail; missing and unknown are
-- distinct. An unmapped identifier cannot be used to invent a location.
function Region.Describe(Value: any): (string?, string?)
    local Code = Region.Normalize(Value)
    if not Code then return nil, nil end
    local Location = LOCATIONS[Code]
    if not Location then return "Unmapped region", "Code: " .. Code end
    return Location.Name, Location.Country .. " (" .. Code .. ")"
end

local function ReadMetadata(): any
    return game:GetService("ReplicatedStorage"):GetAttribute(ATTRIBUTE)
end

local function ConnectMetadata(Changed: () -> ()): SharedSampler.Cleanup
    local Connection = game:GetService("ReplicatedStorage"):GetAttributeChangedSignal(ATTRIBUTE):Connect(Changed)
    return function() Connection:Disconnect() end
end

-- One event connection per distribution. Subscribe before the initial read
-- so late server replication can recover an initially unavailable value.
-- No timer, HTTP, player country lookup, or client-side ServerRegion read.
function Region.NewSampler(Read: Read?, Connect: Connect?): SharedSampler.SamplerObject
    local ReadValue = Read or ReadMetadata
    local ConnectChanged = Connect or ConnectMetadata
    return SharedSampler.new(function(C)
        local Revision = 0
        local function Refresh()
            if not C.IsActive() then return end
            Revision += 1
            local Current = Revision
            local Ok, Raw = pcall(ReadValue)
            -- An injected read may yield; reject stale results and old runs.
            if not C.IsActive() or Current ~= Revision then return end
            C.Publish(if Ok then Region.Normalize(Raw) else nil)
        end
        local Disconnect = ConnectChanged(Refresh)
        C.Defer(Disconnect)
        if C.IsActive() then Refresh() end
    end)
end

local ServerSampler = Region.NewSampler()

function Region.NormalizeCountry(Value: any): string?
    if type(Value) ~= "string" or not string.match(Value, "^[A-Z][A-Z]$") then return nil end
    return Value
end

function Region.DescribePlayer(Value: any): (string?, string?)
    local Code = Region.NormalizeCountry(Value)
    if not Code then return nil, nil end
    local Name = CountryNames[Code]
    if not Name then return "Unmapped region", "Code: " .. Code end
    return Name, "Country code: " .. Code
end

local function ReadPlayerRegion(): any
    local Player = game:GetService("Players").LocalPlayer
    if not Player then return nil end
    return game:GetService("LocalizationService"):GetCountryRegionForPlayerAsync(Player)
end

-- One deferred native lookup per active sampler generation. No polling.
-- A late result cannot publish after the final release; subsequent active
-- generations can retry unavailable/failed reads.
function Region.NewPlayerSampler(Read: Read?): SharedSampler.SamplerObject
    local ReadValue = Read or ReadPlayerRegion
    return SharedSampler.new(function(C)
        local Ok, Raw = pcall(ReadValue)
        if C.IsActive() then C.Publish(if Ok then Region.NormalizeCountry(Raw) else nil) end
    end)
end

local PlayerSampler = Region.NewPlayerSampler()

function Region.DescribeResult(Value: any, Mode: Mode): (string, string?, string?)
    local Kind: Kind = if Mode == "Player" then "Player" else "Server"
    local Code: any = nil
    if type(Value) == "table" then
        if (Mode == "Auto" and (Value.Kind == "Player" or Value.Kind == "Server")) or Value.Kind == Kind then
            Kind = Value.Kind
            Code = Value.Code
        end
    end
    local Name, Detail
    if Kind == "Server" then Name, Detail = Region.Describe(Code)
    else Name, Detail = Region.DescribePlayer(Code) end
    return Kind .. " Region", Name, Detail
end

function Region.Start(Context: ProviderManager.Context, Mode: Mode, Deps: Sources?)
    if not Context.IsActive() then return end
    local Server = if Deps and Deps.Server then Deps.Server else ServerSampler
    local Player = if Deps and Deps.Player then Deps.Player else PlayerSampler
    if Mode == "Player" or Mode == "Server" then
        local Kind: Kind = Mode
        local Source = if Kind == "Player" then Player else Server
        local Release = Source:Subscribe(function(Value)
            Context.Publish({Kind = Kind, Code = Value})
        end)
        Context.Defer(Release)
        return
    end

    -- Auto prefers server data. Subscribe to player country only while no
    -- server code is available. A ticket prevents stale fallback publications.
    local Active = false
    local Revision = 0
    local ReleasePlayer: SharedSampler.Cleanup? = nil
    local function DropPlayer()
        Active = false
        Revision += 1
        local Release = ReleasePlayer
        ReleasePlayer = nil
        if Release then Release() end
    end
    Context.Defer(DropPlayer)
    local ReleaseServer = Server:Subscribe(function(Value)
        if not Context.IsActive() then return end
        local Code = Region.Normalize(Value)
        if Code then
            DropPlayer()
            Context.Publish({Kind = "Server", Code = Code})
        elseif not Active then
            Active = true
            Revision += 1
            local Ticket = Revision
            Context.Publish({Kind = "Player"})
            if not Context.IsActive() or not Active or Revision ~= Ticket then return end
            local Release = Player:Subscribe(function(Country)
                if Context.IsActive() and Active and Revision == Ticket then
                    Context.Publish({Kind = "Player", Code = Country})
                end
            end)
            if Context.IsActive() and Active and Revision == Ticket then
                ReleasePlayer = Release
            else
                Release()
            end
        end
    end)
    Context.Defer(ReleaseServer)
end

function Region.GetSubscriberCount(Mode: Kind?): number
    if Mode == "Server" then return ServerSampler:GetSubscriberCount() end
    if Mode == "Player" then return PlayerSampler:GetSubscriberCount() end
    return ServerSampler:GetSubscriberCount() + PlayerSampler:GetSubscriberCount()
end

function Region.IsRunning(Mode: Kind?): boolean
    if Mode == "Server" then return ServerSampler:IsRunning() end
    if Mode == "Player" then return PlayerSampler:IsRunning() end
    return ServerSampler:IsRunning() or PlayerSampler:IsRunning()
end

return Region
