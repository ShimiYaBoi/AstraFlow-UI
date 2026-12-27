--!strict
-- AstralFlow UI | Core/Theme.lua

local Dark = require(script.Parent.Parent.Themes.Dark)
local Light = require(script.Parent.Parent.Themes.Light)
local Midnight = require(script.Parent.Parent.Themes.Midnight)
local AMOLED = require(script.Parent.Parent.Themes.AMOLED)
local Nord = require(script.Parent.Parent.Themes.Nord)
local Rose = require(script.Parent.Parent.Themes.Rose)
local Ocean = require(script.Parent.Parent.Themes.Ocean)
local Forest = require(script.Parent.Parent.Themes.Forest)
local Obsidian = require(script.Parent.Parent.Themes.Obsidian)
local ObsidianCyan = require(script.Parent.Parent.Themes.ObsidianCyan)

local Theme = {}

export type Palette = {
    [string]: Color3
}

-- Canonical schema, independent of any particular built-in palette.
local Tokens: { [string]: boolean } = table.freeze({
    Background = true,
    Surface = true,
    Header = true,
    Border = true,
    Text = true,
    Muted = true,
    Accent = true,
    Hover = true,
    Input = true,
    AccentText = true,
    Success = true,
    Warning = true,
    Error = true,
})

local function IsFinite(Value: number): boolean
    return Value == Value and math.abs(Value) < math.huge
end

local function IsColor(Value: any): boolean
    return typeof(Value) == "Color3"
        and IsFinite(Value.R)
        and IsFinite(Value.G)
        and IsFinite(Value.B)
end

local function ValidateColors(Colors: any, Complete: boolean, CopyInto: Palette?)
    assert(type(Colors) == "table", "[AstralFlow] Colors must be a table")

    -- Read only stored entries and never invoke caller-defined metamethods.
    -- In particular, formatting a non-string key with tostring could invoke
    -- __tostring before validation rejects it.
    for Key, Value in next, Colors do
        assert(type(Key) == "string",
            "[AstralFlow] Unknown theme token: non-string key (" .. type(Key) .. ")")
        assert(Tokens[Key] == true, "[AstralFlow] Unknown theme token: " .. Key)
        assert(IsColor(Value), "[AstralFlow] Invalid color: " .. Key)

        if CopyInto then
            CopyInto[Key] = Value
        end
    end

    if Complete then
        for Key in pairs(Tokens) do
            assert(rawget(Colors, Key) ~= nil,
                "[AstralFlow] Missing theme token: " .. Key)
        end
    end
end

local function IsName(Name: any): boolean
    return type(Name) == "string" and string.find(Name, "%S") ~= nil
end

-- Fail immediately if a built-in palette drifts from the shared schema.
ValidateColors(Dark, true)
ValidateColors(Light, true)
ValidateColors(Midnight, true)
ValidateColors(AMOLED, true)
ValidateColors(Nord, true)
ValidateColors(Rose, true)
ValidateColors(Ocean, true)
ValidateColors(Forest, true)
ValidateColors(Obsidian, true)
ValidateColors(ObsidianCyan, true)

local Registry: { [string]: Palette } = {
    Dark = Dark,
    Light = Light,
    Midnight = Midnight,
    AMOLED = AMOLED,
    Nord = Nord,
    Rose = Rose,
    Ocean = Ocean,
    Forest = Forest,
    Obsidian = Obsidian,
    ["Obsidian Cyan"] = ObsidianCyan,
}

function Theme.Exists(Name: string): boolean
    return IsName(Name) and Registry[Name] ~= nil
end

function Theme.Get(Name: string?): Palette
    local ThemeName = if Name == nil then "Dark" else Name
    assert(IsName(ThemeName), "[AstralFlow] Invalid theme name")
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
        assert(IsColor(Accent), "[AstralFlow] Accent must contain finite color channels")
        Palette.Accent = Accent
    end

    return Palette
end

function Theme.Register(
    Name: string,
    Colors: Palette,
    BaseTheme: string?
)
    assert(IsName(Name), "[AstralFlow] Invalid theme name")

    assert(
        not Theme.Exists(Name),
        "[AstralFlow] Theme already exists: " .. Name
    )

    -- A parent must already exist. Resolve to a complete snapshot, not a
    -- live parent reference, so inheritance cannot introduce a cycle.
    local ParentName = if BaseTheme == nil then "Dark" else BaseTheme
    assert(IsName(ParentName), "[AstralFlow] Invalid base theme name")
    assert(ParentName ~= Name, "[AstralFlow] A theme cannot inherit from itself")
    assert(Theme.Exists(ParentName), "[AstralFlow] Unknown base theme: " .. ParentName)

    -- Validate and copy actual overrides into a private parent snapshot.
    -- Publish only after every override and the complete palette are valid.
    local Palette = Theme.Get(ParentName)
    ValidateColors(Colors, false, Palette)
    ValidateColors(Palette, true)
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
