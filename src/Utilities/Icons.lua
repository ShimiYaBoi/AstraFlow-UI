
--!strict
-- AstralFlow UI | Utilities/Icons.lua

local Lucide = require(script.Parent.Parent.Vendor.Lucide)

local Icons = {}

export type IconData = {
    Image: string,
    ImageRectSize: Vector2,
    ImageRectOffset: Vector2,
}

local function Normalize(Name: string): string
    Name = string.lower(Name)
    Name = string.gsub(Name, "^lucide%-", "")

    return Name
end

function Icons.Get(Name: string?): IconData?
    if type(Name) ~= "string" or Name == "" then
        return nil
    end

    -- Custom Roblox image assets

    local CustomImage: string? = nil

    if string.match(Name, "^%d+$") then
        CustomImage = "rbxassetid://" .. Name

    elseif string.match(Name, "^rbxassetid://%d+$")
        or string.match(Name, "^rbxasset://") then
        CustomImage = Name
    end

    if CustomImage then
        return {
            Image = CustomImage,
            ImageRectSize = Vector2.zero,
            ImageRectOffset = Vector2.zero,
        }
    end

    -- Lucide icons

    local Key = Normalize(Name)

    local Success, Asset = pcall(function()
        return Lucide.GetAsset(Key, 48)
    end)

    -- Support the newer "house" name with older
    -- Lucide versions that use "home".

    if not Success and Key == "house" then
        Success, Asset = pcall(function()
            return Lucide.GetAsset("home", 48)
        end)
    end

    if not Success or not Asset then
        return nil
    end

    return {
        Image = Asset.Url,
        ImageRectSize = Asset.ImageRectSize,
        ImageRectOffset = Asset.ImageRectOffset,
    }
end

function Icons.Exists(Name: string): boolean
    local Key = Normalize(Name)

    if table.find(Lucide.IconNames, Key) then
        return true
    end

    return Key == "house"
        and table.find(Lucide.IconNames, "home") ~= nil
end

function Icons.GetNames(): { string }
    return table.clone(Lucide.IconNames)
end

return Icons
