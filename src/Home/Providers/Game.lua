--!strict
-- AstralFlow UI | Home/Providers/Game.lua
-- One-shot place metadata. Shared successful lookup; no polling.
local ProviderManager = require(script.Parent.Parent.ProviderManager)
local SharedLookup = require(script.Parent.SharedLookup)
local Game = {}

export type Result = {Name: string?, PlaceId: number?}
export type Dependencies = {
    ReadPlaceId: () -> number?,
    LookupName: (PlaceId: number) -> string?,
}
local function ValidName(Value: any): string?
    if type(Value) ~= "string" then return nil end
    local Name = string.match(Value, "^%s*(.-)%s*$")
    if not Name or Name == "" or #Name > 512 or string.find(Name, "%c") then return nil end
    local Ok, Length = pcall(utf8.len, Name)
    if not Ok or Length == nil then return nil end
    return Name
end

-- Cache only the most recent successful lookup; concurrent callers share
-- one request per ID. A failed lookup is not cached across later starts.
function Game.NewLookup(Fetch: (number) -> any): (number) -> string?
    return SharedLookup.new(function(Id): string?
        local Info = Fetch(Id)
        if type(Info) ~= "table" then return nil end
        if Info.AssetId ~= nil and Info.AssetId ~= Id then return nil end
        if Info.AssetTypeId ~= nil and Info.AssetTypeId ~= Enum.AssetType.Place.Value then return nil end
        return ValidName(Info.Name)
    end)
end

local LookupName = Game.NewLookup(function(Id)
    return game:GetService("MarketplaceService"):GetProductInfoAsync(Id, Enum.InfoType.Asset)
end)

local function Defaults(): Dependencies
    return {
        ReadPlaceId = function()
            -- An unpublished Studio document may expose a template PlaceId.
            if game:GetService("RunService"):IsStudio() and game.PlaceVersion == 0 then return nil end
            return game.PlaceId
        end,
        LookupName = LookupName,
    }
end

function Game.Start(Context: ProviderManager.Context, Deps: Dependencies?)
    if not Context.IsActive() then return end
    local Source = Deps or Defaults()
    local Ok, Id = pcall(Source.ReadPlaceId)
    if not Context.IsActive() then return end
    if not Ok or Id == nil or not SharedLookup.IsValidId(Id) then
        Context.Publish({})
        return
    end
    -- Surface the known ID immediately, without waiting for MarketplaceService.
    Context.Publish({PlaceId = Id})
    if not Context.IsActive() then return end
    local Found, Raw = pcall(Source.LookupName, Id)
    if not Context.IsActive() then return end
    local Name = if Found then ValidName(Raw) else nil
    if Name then Context.Publish({Name = Name, PlaceId = Id}) end
end

return Game
