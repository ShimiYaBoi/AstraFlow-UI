
--!strict
-- AstralFlow UI | init.lua
-- Public library entry point.

local Window = require(script.Core.Window)
local Theme = require(script.Core.Theme)
local Icons = require(script.Utilities.Icons)
local Popup = require(script.Overlays.Popup)
local PopupManager = require(script.Core.PopupManager)

local Library = {}

Library.Name = "AstralFlow UI"
Library.Version = "0.1.0-alpha"

export type WindowConfig = Window.Config
export type WindowObject = typeof(Window.new({}))
export type Palette = Theme.Palette
export type PopupConfig = Popup.Config
export type PopupObject = Popup.PopupObject

local Windows: { WindowObject } = {}
local DefaultTheme = "Dark"
local Popups = PopupManager.new()
local DestroyingAll = false
local DestroyGeneration = 0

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

    assert(not DestroyingAll, "[AstralFlow] Cannot create a Window during library cleanup")
    local Generation = DestroyGeneration
    local Settings: WindowConfig = table.clone(Config or {})

    if Settings.Theme == nil then
        Settings.Theme = DefaultTheme
    end

    local Object = Window.new(Settings)
    if Generation ~= DestroyGeneration or DestroyingAll then
        Object:Close()
        error("[AstralFlow] Window creation was interrupted by library cleanup", 2)
    end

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

-- Popup management

function Library:CreatePopup(Config: PopupConfig?): PopupObject
    assert(not DestroyingAll, "[AstralFlow] Cannot create a Popup during library cleanup")
    return Popups:Create(Config, DefaultTheme)
end

function Library:GetPopups(): { PopupObject }
    return Popups:GetPopups()
end

function Library:GetPopupCount(): number
    return Popups:GetCount()
end

function Library:DestroyAllPopups()
    Popups:DestroyAll()
end

function Library:DestroyAll()
    if DestroyingAll then return end
    DestroyingAll = true
    DestroyGeneration += 1
    local Snapshot = table.clone(Windows)
    table.clear(Windows)

    local Failed = false
    local FirstError: any = nil
    local function Record(Ok: boolean, Problem: any)
        if not Ok and not Failed then
            Failed = true
            FirstError = Problem
        end
    end

    for _, Object in Snapshot do
        if not Object.IsClosed then
            Record(pcall(Object.Close, Object))
        end
    end
    Record(pcall(Popups.DestroyAll, Popups))
    DestroyingAll = false
    if Failed then error(FirstError, 2) end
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
    for _, Object in self:GetPopups() do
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