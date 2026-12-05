
--!strict
-- AstralFlow UI | Core/Theme.lua

local Dark = require(script.Parent.Parent.Themes.Dark)
local Light = require(script.Parent.Parent.Themes.Light)

local Theme = {}

export type Palette = {
    [string]: Color3
}

local Registry: { [string]: Palette } = {
    Dark = Dark,
    Light = Light,
}

function Theme.Exists(Name: string): boolean
    return Registry[Name] ~= nil
end

function Theme.Get(Name: string?): Palette
    local ThemeName = Name or "Dark"
    local Palette = Registry[ThemeName]

    assert(
        Palette,
        "[AstralFlow] Unknown theme: " .. ThemeName
    )

    return table.clone(Palette)
end

function Theme.Resolve(
    Name: string?,
    Accent: Color3?
): Palette

    local Palette = Theme.Get(Name)

    if Accent ~= nil then
        assert(
            typeof(Accent) == "Color3",
            "[AstralFlow] Accent must be a Color3"
        )

        Palette.Accent = Accent
    end

    return Palette
end

function Theme.Register(
    Name: string,
    Colors: Palette
)
    assert(
        type(Name) == "string" and #Name > 0,
        "[AstralFlow] Invalid theme name"
    )

    assert(
        not Theme.Exists(Name),
        "[AstralFlow] Theme already exists: " .. Name
    )

    assert(
        type(Colors) == "table",
        "[AstralFlow] Colors must be a table"
    )

    local Palette = Theme.Get("Dark")

    for Key, Value in pairs(Colors) do
        assert(
            Palette[Key] ~= nil,
            "[AstralFlow] Unknown theme token: "
                .. tostring(Key)
        )

        assert(
            typeof(Value) == "Color3",
            "[AstralFlow] Invalid color: " .. Key
        )

        Palette[Key] = Value
    end

    Registry[Name] = table.freeze(Palette)
end

function Theme.GetNames(): { string }
    local Names: { string } = {}

    for Name in pairs(Registry) do
        table.insert(Names, Name)
    end

    table.sort(Names)

    return Names
end

return Theme
