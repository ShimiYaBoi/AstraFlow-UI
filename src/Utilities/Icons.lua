
--!strict
-- AstralFlow UI | Utilities/Icons.lua
-- Icons based on the Lucide icon set.
-- https://lucide.dev

local Icons = {}

local Registry: { [string]: string } = {
    ["house"] = "rbxassetid://10723407389",
    ["home"] = "rbxassetid://10723407389",
    ["layers"] = "rbxassetid://10723424505",
    ["settings"] = "rbxassetid://10734950309",
    ["info"] = "rbxassetid://10723415903",
    ["users"] = "rbxassetid://10747373426",
    ["user"] = "rbxassetid://10747373176",
    ["shield"] = "rbxassetid://10734951847",
    ["palette"] = "rbxassetid://10734910430",
    ["search"] = "rbxassetid://10734943674",
    ["star"] = "rbxassetid://10734966248",
    ["sun"] = "rbxassetid://10734974297",
    ["terminal"] = "rbxassetid://10734982144",
    ["rocket"] = "rbxassetid://10734934585",
}

function Icons.Get(Name: string?): string?
    if type(Name) ~= "string" or Name == "" then
        return nil
    end

    local Key = string.lower(Name)
    Key = string.gsub(Key, "^lucide%-", "")

    if Registry[Key] then
        return Registry[Key]
    end

    if string.match(Name, "^%d+$") then
        return "rbxassetid://" .. Name
    end

    if string.match(Name, "^rbxassetid://%d+$")
        or string.match(Name, "^rbxasset://") then
        return Name
    end

    return nil
end

function Icons.Exists(Name: string): boolean
    local Key = string.lower(Name)
    Key = string.gsub(Key, "^lucide%-", "")

    return Registry[Key] ~= nil
end

function Icons.GetNames(): { string }
    local Names = {}

    for Name in pairs(Registry) do
        table.insert(Names, Name)
    end

    table.sort(Names)

    return Names
end

return Icons
