--!strict
-- AstralFlow UI | Home/Providers/Identity.lua
-- Local identity and optional Roblox headshot. Anonymous mode does not read
-- the local player or request a thumbnail. No third-party requests.
local ProviderManager = require(script.Parent.Parent.ProviderManager)
local SharedLookup = require(script.Parent.SharedLookup)

local Identity = {}

export type Dependencies = {
    GetPlayer: () -> any,
    GetThumbnail: (UserId: number) -> (string?, boolean),
}

local function NonBlank(Value: any): boolean
    return type(Value) == "string" and string.find(Value, "%S") ~= nil
end

function Identity.IsImage(Value: any): boolean
    -- Roblox returns a content URL; keep the check independent of its
    -- particular CDN URL format. Never accept empty/invalid/control text.
    if type(Value) ~= "string" or #Value > 2048
        or string.find(Value, "%S") == nil or string.find(Value, "%c") ~= nil then return false end
    local Ok, Length = pcall(utf8.len, Value)
    return Ok and Length ~= nil
end

-- A resolver retains at most one successful headshot, keyed by UserId.
-- A not-ready thumbnail or error is never cached. This seam accepts the
-- same tuple as Roblox's thumbnail API and returns the same tuple shape.
function Identity.NewLookup(Fetch: (number) -> (string?, boolean)): (number) -> (string?, boolean)
    local Resolve = SharedLookup.new(function(UserId): string?
        local Image, Ready = Fetch(UserId)
        return if Ready == true and Identity.IsImage(Image) then Image else nil
    end)
    return function(UserId)
        local Image = Resolve(UserId)
        return Image, Image ~= nil
    end
end

local GetThumbnail = Identity.NewLookup(function(UserId)
    return game:GetService("Players"):GetUserThumbnailAsync(
        UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150
    )
end)

local function Defaults(): Dependencies
    return {
        GetPlayer = function() return game:GetService("Players").LocalPlayer end,
        GetThumbnail = GetThumbnail,
    }
end

-- Resolve synchronously before any GUI can display a name. In anonymous
-- mode, never consult the dependency (including when a thumbnail is hidden).
function Identity.GetName(Anonymous: boolean, Deps: Dependencies?): string
    if Anonymous then return "Anonymous" end
    local Source = Deps or Defaults()
    local Ok, Name = pcall(function()
        local Player = Source.GetPlayer()
        if Player then
            if NonBlank(Player.DisplayName) then return Player.DisplayName end
            if NonBlank(Player.Name) then return Player.Name end
        end
        return "Player"
    end)
    return if Ok and type(Name) == "string" then Name else "Player"
end

-- Only normal, avatar-enabled Home panels start this provider. Recheck the
-- privacy and lifecycle gates before reading the player, then before and
-- after the yielding thumbnail call. Publishing nil retains the placeholder.
function Identity.Start(Context: ProviderManager.Context, Anonymous: boolean, ShowAvatar: boolean, Deps: Dependencies?)
    if Anonymous or not ShowAvatar or not Context.IsActive() then return end
    local Source = Deps or Defaults()
    local Ok, UserId = pcall(function()
        local Player = Source.GetPlayer()
        return if Player then Player.UserId else nil
    end)
    if not Context.IsActive() then return end
    if not Ok or not SharedLookup.IsValidId(UserId) then
        Context.Publish(nil)
        return
    end
    local Ready, Image, IsReady = pcall(Source.GetThumbnail, UserId)
    if not Context.IsActive() then return end
    Context.Publish(if Ready and IsReady == true and Identity.IsImage(Image) then Image else nil)
end

return Identity
