
--!strict
-- AstralFlow UI | init.lua
-- Public library entry point.

local Window = require(script.Core.Window)
local KeybindManager = require(script.Core.KeybindManager)
local Theme = require(script.Core.Theme)
local Icons = require(script.Utilities.Icons)
local Popup = require(script.Overlays.Popup)
local PopupManager = require(script.Core.PopupManager)
local GlobalNotificationManager = require(script.Core.GlobalNotificationManager)
local NotificationManager = require(script.Core.NotificationManager)

local Library = {}

Library.Name = "AstralFlow UI"
Library.Version = "0.1.0-alpha"

export type KeybindConflictPolicy = KeybindManager.ConflictPolicy
export type KeybindBindingKind = KeybindManager.BindingKind
export type KeybindBinding = KeybindManager.Binding
export type KeybindConflict = KeybindManager.Conflict

export type WindowConfig = Window.Config
export type WindowObject = Window.WindowObject
export type LoadingConfig = Window.LoadingConfig
export type LoadingOptions = Window.LoadingOptions
export type LoadingObject = Window.LoadingObject
export type HomeConfig = Window.HomeConfig
export type HomeOptions = Window.HomeOptions
export type HomeSettings = Window.HomeSettings
export type HomeStat = Window.HomeStat
export type HomePageConfig = Window.HomePageConfig
export type HomeEntryConfig = Window.HomeEntryConfig
export type HomeTabConfig = Window.HomeTabConfig
export type HomeTabOptions = Window.HomeTabOptions
export type FloatingToggleConfig = Window.FloatingToggleConfig
export type FloatingToggleOptions = Window.FloatingToggleOptions
export type FloatingToggleSettings = Window.FloatingToggleSettings
export type Palette = Theme.Palette
export type DialogConfig = Window.DialogConfig
export type DialogObject = Window.DialogObject
export type PopupConfig = Popup.Config
export type PopupObject = Popup.PopupObject
export type NotificationConfig = GlobalNotificationManager.NotificationConfig
export type NotificationObject = GlobalNotificationManager.NotificationObject

export type NotificationConfiguration = {
    Theme: string?,
    Accent: Color3?,
    MaxVisibleNotifications: number?,
}

local GlobalThemeOverride: string? = nil
local GlobalAccentOverride: Color3? = nil -- notification-specific override
local LibraryAccentOverride: Color3? = nil
local AccentRevision = 0
local AppliedAccentRevision = 0
local ApplyingAccent = false
local Windows: { WindowObject } = {}
local DefaultTheme = "Dark"
local AppliedNotificationTheme = DefaultTheme
local Popups = PopupManager.new()
local GlobalNotifications = GlobalNotificationManager.new(Theme.Get(DefaultTheme))
local DestroyingAll = false
local DestroyGeneration = 0
local SharedNotificationAPI: Window.NotificationAPI

local function ApplyNotificationPalette(Name: string, Palette: Palette)
    AppliedNotificationTheme = Name
    GlobalNotifications:SetPalette(Palette)
end

local function RefreshNotificationPalette()
    local Name = GlobalThemeOverride or DefaultTheme
    ApplyNotificationPalette(Name, Theme.Resolve(Name, GlobalAccentOverride, LibraryAccentOverride))
end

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

    -- Legacy constructor capacity is an explicit update to the shared queue.
    local RequestedCapacity = Settings.MaxVisibleNotifications
    if RequestedCapacity ~= nil then
        assert(not GlobalNotifications:IsCleaningUp(), "[AstralFlow] Cannot configure notifications during cleanup")
        NotificationManager.ResolveCapacity(RequestedCapacity)
    end

    local InheritedAccent = LibraryAccentOverride
    local Object = Window.new(Settings, SharedNotificationAPI, InheritedAccent)
    if Generation ~= DestroyGeneration or DestroyingAll or Object.IsClosed then
        Object:Close()
        error("[AstralFlow] Window creation was interrupted by library cleanup", 2)
    end

    table.insert(Windows, Object)
    Object._onClosed = function() RemoveWindow(Object) end

    Object.Gui.Destroying:Once(function()
        RemoveWindow(Object)

        if not Object.IsClosed then
            Object:Close()
        end
    end)

    -- A constructor can wait for PlayerGui; reconcile a change made while it was in flight.
    if InheritedAccent ~= LibraryAccentOverride then
        Object:_setInheritedAccent(LibraryAccentOverride)
    end

    if RequestedCapacity ~= nil then
        self:SetMaxVisibleNotifications(RequestedCapacity)
    end

    if Generation ~= DestroyGeneration or DestroyingAll or not Object:_finishStartup() then
        Object:Close()
        error("[AstralFlow] Window creation was interrupted before startup completed", 2)
    end

    return Object
end

-- Short factory alias: same implementation and return type.
Library.Window = Library.CreateWindow

function Library:GetWindows(): { WindowObject }
    CleanupWindows()

    return table.clone(Windows)
end

function Library:GetWindowCount(): number
    CleanupWindows()

    return #Windows
end

-- Global keybind management. Policy persists across DestroyAll, like an
-- explicit library preference; callers can restore Allow explicitly.
function Library:SetKeybindConflictPolicy(Policy: KeybindConflictPolicy): boolean
    assert(not DestroyingAll, "[AstralFlow] Cannot change keybind policy during cleanup")
    return KeybindManager._setConflictPolicy(Policy)
end

function Library:GetKeybindConflictPolicy(): KeybindConflictPolicy
    return KeybindManager._getConflictPolicy()
end

function Library:GetKeybinds(): {KeybindBinding}
    return KeybindManager._getBindings()
end

function Library:GetKeybindCount(): number
    return #KeybindManager._getBindings()
end

function Library:GetKeybindsForKey(Key: Enum.KeyCode?): {KeybindBinding}
    return KeybindManager._getBindingsForKey(Key)
end

function Library:HasKeybindConflict(Key: Enum.KeyCode?): boolean
    return KeybindManager._hasConflict(Key)
end

function Library:GetKeybindConflicts(): {KeybindConflict}
    return KeybindManager._getConflicts()
end

-- Global notification management

function Library:Notify(Config: NotificationConfig?): NotificationObject
    assert(not DestroyingAll and not GlobalNotifications:IsCleaningUp(), "[AstralFlow] Cannot create a notification during cleanup")
    if GlobalNotifications:GetNotificationCount() == 0 then
        RefreshNotificationPalette()
    end
    return GlobalNotifications:Notify(Config)
end

function Library:GetNotifications(): { NotificationObject }
    return GlobalNotifications:GetNotifications()
end

function Library:GetNotificationCount(): number
    return GlobalNotifications:GetNotificationCount()
end

function Library:GetVisibleNotifications(): { NotificationObject }
    return GlobalNotifications:GetVisibleNotifications()
end

function Library:GetVisibleNotificationCount(): number
    return GlobalNotifications:GetVisibleNotificationCount()
end

function Library:GetQueuedNotifications(): { NotificationObject }
    return GlobalNotifications:GetQueuedNotifications()
end

function Library:GetQueuedNotificationCount(): number
    return GlobalNotifications:GetQueuedNotificationCount()
end

function Library:GetMaxVisibleNotifications(): number
    return GlobalNotifications:GetMaxVisibleNotifications()
end

function Library:ClearNotifications()
    GlobalNotifications:ClearNotifications()
end

function Library:SetMaxVisibleNotifications(Value: number)
    assert(not DestroyingAll and not GlobalNotifications:IsCleaningUp(), "[AstralFlow] Cannot configure notifications during notification cleanup")
    GlobalNotifications:SetMaxVisibleNotifications(Value)
end

-- Global notification configuration

function Library:ConfigureNotifications(Config: NotificationConfiguration)
    assert(not DestroyingAll and not GlobalNotifications:IsCleaningUp(), "[AstralFlow] Cannot configure notifications during notification cleanup")
    assert(type(Config) == "table", "[AstralFlow] Notification configuration must be a table")

    -- Validate the entire patch before changing any state.
    for Key in pairs(Config) do
        assert(Key == "Theme" or Key == "Accent" or Key == "MaxVisibleNotifications",
            "[AstralFlow] Unknown notification configuration property: " .. tostring(Key))
    end

    local NextTheme = GlobalThemeOverride
    local NextAccent = GlobalAccentOverride
    local NextCapacity = GlobalNotifications:GetMaxVisibleNotifications()

    if Config.Theme ~= nil then
        assert(type(Config.Theme) == "string" and Theme.Exists(Config.Theme),
            "[AstralFlow] Invalid global notification theme")
        NextTheme = Config.Theme
    end
    if Config.Accent ~= nil then
        assert(typeof(Config.Accent) == "Color3", "[AstralFlow] Accent must be a Color3")
        NextAccent = Config.Accent
    end
    if Config.MaxVisibleNotifications ~= nil then
        NextCapacity = NotificationManager.ResolveCapacity(Config.MaxVisibleNotifications)
    end

    local ChangesPalette = Config.Theme ~= nil or Config.Accent ~= nil
    local NextName = NextTheme or DefaultTheme
    local NextPalette = Theme.Resolve(NextName, NextAccent, LibraryAccentOverride)
    GlobalThemeOverride = NextTheme
    GlobalAccentOverride = NextAccent

    -- Recolor queued objects before a capacity increase promotes them.
    if ChangesPalette then ApplyNotificationPalette(NextName, NextPalette) end
    if Config.MaxVisibleNotifications ~= nil then
        GlobalNotifications:SetMaxVisibleNotifications(NextCapacity)
    end
end

function Library:GetNotificationConfiguration(): NotificationConfiguration
    return {
        Theme = GlobalThemeOverride,
        Accent = GlobalAccentOverride,
        MaxVisibleNotifications = GlobalNotifications:GetMaxVisibleNotifications(),
    }
end

function Library:ResetNotificationConfiguration()
    assert(not DestroyingAll and not GlobalNotifications:IsCleaningUp(), "[AstralFlow] Cannot configure notifications during notification cleanup")
    GlobalThemeOverride = nil
    GlobalAccentOverride = nil
    RefreshNotificationPalette()
    GlobalNotifications:SetMaxVisibleNotifications(NotificationManager.ResolveCapacity(nil))
end

-- Window compatibility methods use this same library-level notification API.
SharedNotificationAPI = {
    Notify = function(Config: NotificationConfig?)
        return Library:Notify(Config)
    end,
    GetNotifications = function()
        return Library:GetNotifications()
    end,
    GetNotificationCount = function()
        return Library:GetNotificationCount()
    end,
    ClearNotifications = function()
        return Library:ClearNotifications()
    end,
    SetMaxVisibleNotifications = function(Value: number)
        return Library:SetMaxVisibleNotifications(Value)
    end,
    GetMaxVisibleNotifications = function()
        return Library:GetMaxVisibleNotifications()
    end,
    GetVisibleNotifications = function()
        return Library:GetVisibleNotifications()
    end,
    GetVisibleNotificationCount = function()
        return Library:GetVisibleNotificationCount()
    end,
    GetQueuedNotifications = function()
        return Library:GetQueuedNotifications()
    end,
    GetQueuedNotificationCount = function()
        return Library:GetQueuedNotificationCount()
    end,
}

-- Popup management

function Library:CreatePopup(Config: PopupConfig?): PopupObject
    assert(not DestroyingAll, "[AstralFlow] Cannot create a Popup during library cleanup")
    local InheritedAccent = LibraryAccentOverride
    local Object = Popups:Create(Config, DefaultTheme, InheritedAccent)
    if InheritedAccent ~= LibraryAccentOverride then
        Object:_setInheritedAccent(LibraryAccentOverride)
    end
    return Object
end

-- Concise overlay factory; shares the existing validation, registry and cleanup.
function Library:Popup(Config: PopupConfig?): PopupObject
    return self:CreatePopup(Config)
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
    Record(pcall(GlobalNotifications.Reset, GlobalNotifications))
    DestroyingAll = false
    if Failed then error(FirstError, 2) end
end

-- Theme management

function Library:RegisterTheme(
    Name: string,
    Colors: Palette,
    BaseTheme: string?
)
    Theme.Register(Name, Colors, BaseTheme)
end

function Library:GetThemes(): { string }
    return Theme.GetNames()
end

function Library:GetTheme(Name: string?): Palette
    return Theme.Get(if Name == nil then DefaultTheme else Name)
end

function Library:SetDefaultTheme(Name: string)
    assert(not DestroyingAll and not GlobalNotifications:IsCleaningUp(), "[AstralFlow] Cannot change theme during cleanup")
    assert(
        Theme.Exists(Name),
        "[AstralFlow] Unknown theme: " .. tostring(Name)
    )

    DefaultTheme = Name
    if GlobalNotifications:GetNotificationCount() == 0 then
        RefreshNotificationPalette()
    end
end

function Library:GetDefaultTheme(): string
    return DefaultTheme
end

function Library:SetTheme(Name: string)
    self:SetDefaultTheme(Name)
    RefreshNotificationPalette()

    for _, Object in self:GetWindows() do
        Object:SetTheme(Name)
    end
    for _, Object in self:GetPopups() do
        Object:SetTheme(Name)
    end
end

-- Global accent preference is separate from theme registration, local object
-- overrides and notification configuration. It survives DestroyAll.
local function SetLibraryAccent(Accent: Color3?)
    assert(not DestroyingAll and not GlobalNotifications:IsCleaningUp(), "[AstralFlow] Cannot change accent during cleanup")

    -- Validate before publishing even when notifications are explicitly overridden.
    Theme.Resolve(DefaultTheme, nil, Accent)
    if LibraryAccentOverride ~= Accent then
        local NotificationTheme = if GlobalNotifications:GetNotificationCount() > 0
            then AppliedNotificationTheme else (GlobalThemeOverride or DefaultTheme)
        Theme.Resolve(NotificationTheme, GlobalAccentOverride, Accent)
        LibraryAccentOverride = Accent
        AccentRevision += 1
    elseif AppliedAccentRevision == AccentRevision then
        return
    end

    -- A synchronous UI listener can call SetAccent/ResetAccent during painting.
    -- Publish the newest preference immediately, but let the active pass unwind.
    -- Restart from fresh snapshots, including the object that was mid-repaint,
    -- so a stale outer paint cannot win over a nested change.
    if ApplyingAccent then return end
    ApplyingAccent = true

    local Ok, Problem = pcall(function()
        repeat
            local Revision = AccentRevision
            local Current = LibraryAccentOverride
            -- Default-theme changes are future-only while the queue is active.
            local NotificationTheme = if GlobalNotifications:GetNotificationCount() > 0
                then AppliedNotificationTheme else (GlobalThemeOverride or DefaultTheme)
            local NotificationPalette = Theme.Resolve(NotificationTheme, GlobalAccentOverride, Current)
            local CurrentWindows = Library:GetWindows()
            local CurrentPopups = Library:GetPopups()

            ApplyNotificationPalette(NotificationTheme, NotificationPalette)
            for _, Object in CurrentWindows do
                if Revision ~= AccentRevision then break end
                Object:_setInheritedAccent(Current)
            end
            for _, Object in CurrentPopups do
                if Revision ~= AccentRevision then break end
                Object:_setInheritedAccent(Current)
            end

            if Revision == AccentRevision then AppliedAccentRevision = Revision end
        until AppliedAccentRevision == AccentRevision
    end)

    ApplyingAccent = false
    if not Ok then error(Problem, 2) end
end

function Library:SetAccent(Color: Color3)
    assert(typeof(Color) == "Color3", "[AstralFlow] Accent must be a Color3")
    SetLibraryAccent(Color)
end

function Library:GetAccent(): Color3
    return LibraryAccentOverride or Theme.Get(DefaultTheme).Accent
end

function Library:ResetAccent()
    SetLibraryAccent(nil)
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
