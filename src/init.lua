
--!strict
-- AstralFlow UI | init.lua
-- Public library entry point.

local Window = require(script.Core.Window)
local Theme = require(script.Core.Theme)
local Icons = require(script.Utilities.Icons)

local Library = {}

Library.Name = "AstralFlow UI"
Library.Version = "0.1.0-alpha"

export type WindowConfig = Window.Config
export type WindowObject = typeof(Window.new({}))
export type Palette = Theme.Palette

local Windows: { WindowObject } = {}
local DefaultTheme = "Dark"

local function RemoveWindow(Object: WindowObject)
    local Index = table.find(Windows, Object)

    if Index then
        table.remove(Windows, Index)
    end
end

local function CleanupWindows()
    for Index = #Windows, 1, -1 do
        if Windows[Index].IsClosed then
            table.remove(Windows, Index)
        end
    end
end

-- Window management

function Library:CreateWindow(
    Config: WindowConfig?
): WindowObject

    local Settings: WindowConfig = table.clone(Config or {})

    if Settings.Theme == nil then
        Settings.Theme = DefaultTheme
    end

    local Object = Window.new(Settings)

    table.insert(Windows, Object)

    Object.Gui.Destroying:Once(function()
        RemoveWindow(Object)

        if not Object.IsClosed then
            Object:Close()
        end
    end)

    return Object
end

function Library:GetWindows(): { WindowObject }
    CleanupWindows()

    return table.clone(Windows)
end

function Library:GetWindowCount(): number
    CleanupWindows()

    return #Windows
end

function Library:DestroyAll()
    local Snapshot = table.clone(Windows)

    table.clear(Windows)

    for _, Object in Snapshot do
        if not Object.IsClosed then
            Object:Close()
        end
    end
end

-- Theme management

function Library:RegisterTheme(
    Name: string,
    Colors: Palette
)
    Theme.Register(Name, Colors)
end

function Library:GetThemes(): { string }
    return Theme.GetNames()
end

function Library:GetTheme(Name: string?): Palette
    return Theme.Get(Name or DefaultTheme)
end

function Library:SetDefaultTheme(Name: string)
    assert(
        Theme.Exists(Name),
        "[AstralFlow] Unknown theme: " .. Name
    )

    DefaultTheme = Name
end

function Library:GetDefaultTheme(): string
    return DefaultTheme
end

function Library:SetTheme(Name: string)
    self:SetDefaultTheme(Name)

    for _, Object in self:GetWindows() do
        Object:SetTheme(Name)
    end
end

-- Library information

function Library:GetVersion(): string
    return Library.Version
end

function Library:GetIcon(Name: string): Icons.IconData?
    return Icons.Get(Name)
end

function Library:GetIcons(): { string }
    return Icons.GetNames()
end

function Library:HasIcon(Name: string): boolean
    return Icons.Exists(Name)
end

return Library