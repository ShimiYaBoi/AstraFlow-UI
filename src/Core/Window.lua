--!strict
-- AstralFlow UI | Core/Window.lua
-- A Studio-compatible, self-contained window shell.
-- Navigation, components, and theme controllers are integrated in later milestones.

local UserInputService = game:GetService("UserInputService")

local Animation = require(script.Parent.Parent.Utilities.Tween)
local UI = require(script.Parent.Parent.Utilities.Instance)
local Theme = require(script.Parent.Theme)
local Icons = require(script.Parent.Parent.Utilities.Icons)
local Navigation = require(script.Parent.Navigation)
local HomeTab = require(script.Parent.HomeTab)
local LoadingConfiguration = require(script.Parent.Parent.Loading.Configuration)
local LoadingScreen = require(script.Parent.Parent.Loading.LoadingScreen)
local FloatingToggle = require(script.Parent.FloatingToggle)
local KeybindValue = require(script.Parent.KeybindValue)
local KeybindManager = require(script.Parent.KeybindManager)
local InteractionManager=require(script.Parent.InteractionManager)
local NotificationManager = require(script.Parent.NotificationManager)

local DialogOverlay = require(script.Parent.Parent.Overlays.Dialog)

local Window = {}
Window.__index = Window

export type Config = {
    Title: string?,
    Subtitle: string?,
    Icon: string?,
    ToggleKey: Enum.KeyCode?,
    Parent: Instance?,
    Size: Vector2?,
    MinSize: Vector2?,
    MaxSize: Vector2?,
    Responsive: boolean?,
    FloatingToggle: FloatingToggle.Config?,
    Home: HomeTab.Config?,
    Loading: LoadingConfiguration.Config?,
    HomeTab: HomeTab.Config?,
    Accent: Color3?,
    Theme: string?,
    MaxVisibleNotifications: number?,
}

export type LoadingConfig = LoadingConfiguration.Config
export type LoadingOptions = LoadingConfiguration.Options
export type LoadingObject = LoadingScreen.PublicObject
export type HomeConfig = HomeTab.Config
export type HomeOptions = HomeTab.Options
export type HomeSettings = HomeTab.Settings
export type HomeStat = HomeTab.Stat
export type HomePageConfig = HomeTab.Page
export type HomeEntryConfig = HomeTab.Entry
export type HomeTabConfig = HomeTab.Config
export type HomeTabOptions = HomeTab.Options
export type FloatingToggleConfig = FloatingToggle.Config
export type FloatingToggleOptions = FloatingToggle.Options
export type FloatingToggleSettings = FloatingToggle.Settings
export type TabConfig = Navigation.TabConfig
export type NotificationConfig = NotificationManager.NotificationConfig

export type NotificationObject = NotificationManager.NotificationObject
export type DialogConfig = DialogOverlay.Config
export type DialogObject = DialogOverlay.DialogObject

type TabObject = Navigation.TabObject
type NavigationObject = Navigation.NavigationObject
export type NotificationAPI = {
    Notify: (NotificationConfig?) -> NotificationObject,
    GetNotifications: () -> { NotificationObject },
    GetNotificationCount: () -> number,
    ClearNotifications: () -> (),
    SetMaxVisibleNotifications: (number) -> (),
    GetMaxVisibleNotifications: () -> number,
    GetVisibleNotifications: () -> { NotificationObject },
    GetVisibleNotificationCount: () -> number,
    GetQueuedNotifications: () -> { NotificationObject },
    GetQueuedNotificationCount: () -> number,
}

export type WindowObject = typeof(setmetatable({} :: {
	Gui: ScreenGui,
	Root: Frame,
	Content: Frame,
	Sidebar: Frame,
	IsMinimized: boolean,
	IsMaximized: boolean,
	IsClosed: boolean,
	_connections: { RBXScriptConnection },
	_normalPosition: UDim2,
	_normalSize: UDim2,
    _responsive: boolean,
    _compact: boolean,
    _floatingToggle: FloatingToggle.FloatingToggleObject?,
    _loading: LoadingScreen.LoadingObject?,
    _loadingPending: boolean,
    _startupReady: boolean,
    _loadingConnections: {RBXScriptConnection},
    _floatingToggleSettings: FloatingToggle.Settings,
    _savedFloatingTogglePosition: Vector2?,
    _preferredNormalPosition: UDim2,
    _preferredNormalSize: UDim2,
    _lastViewport: Vector2,
    _viewportConnection: RBXScriptConnection?,
    _geometryTarget: {Position: UDim2, Size: UDim2}?,
	_minimumSize: Vector2,
	_maximumSize: Vector2?,
	_collapsedHeight: number,
	_resizeHandle: TextButton,
	_minimizeButton: TextButton,
	_maximizeButton: TextButton,
	_titleBar: Frame,
    _controlsFrame: Frame,
    _titleIcon: ImageLabel,
    _iconName: string?,
    _toggleKey: Enum.KeyCode?,
	_title: TextLabel,
	_subtitle: TextLabel,
	_themeName: string,
	_palette: Theme.Palette,
	_accentOverride: Color3?,
	_inheritedAccent: Color3?,

	_rootStroke: UIStroke,
	_headerBottom: Frame,
	_separator: Frame,

	_controls: { TextButton },
	_hovered: { [TextButton]: boolean },
	_body: Frame,
	_navigation: NavigationObject,
    _homeTab: HomeTab.HomeTabObject?,
	_notificationAPI: NotificationAPI,
	_activeDialog: DialogObject?,
	_dialogTransition: boolean,
	_cancelGesture: () -> (),
    _onClosed: (() -> ())?,
}, Window))

local HEADER_HEIGHT = 54
local COMPACT_BREAKPOINT = 560
local COMPACT_NAV_HEIGHT = 60
local SIDEBAR_WIDTH = 180
local DEFAULT_SIZE = Vector2.new(680, 440)
local DEFAULT_MIN = Vector2.new(430, 300)

-- Validate before creating GUI instances or registering keybinds.
local function ValidateSize(Value: any, Name: string): Vector2
    assert(typeof(Value) == "Vector2", "[AstralFlow] Window " .. Name .. " must be a Vector2")
    assert(
        Value.X > 0 and Value.X < math.huge and Value.Y > 0 and Value.Y < math.huge,
        "[AstralFlow] Window " .. Name .. " dimensions must be finite and positive"
    )
    return Value
end

local function ValidateConstraints(MinSize: any, MaxSize: any): (Vector2, Vector2?)
    local Minimum = ValidateSize(MinSize, "MinSize")
    local Maximum = if MaxSize == nil then nil else ValidateSize(MaxSize, "MaxSize")
    if Maximum then
        assert(Maximum.X >= Minimum.X and Maximum.Y >= Minimum.Y,
            "[AstralFlow] Window MaxSize must be at least MinSize on both axes")
    end
    return Minimum, Maximum
end

local function ResolveSizeConfig(Config: Config): (Vector2, Vector2, Vector2?)
    local Minimum, Maximum = ValidateConstraints(
        if Config.MinSize == nil then DEFAULT_MIN else Config.MinSize, Config.MaxSize)
    local Requested = if Config.Size == nil then DEFAULT_SIZE else ValidateSize(Config.Size, "Size")

    local Size = Vector2.new(
        math.clamp(Requested.X, Minimum.X, if Maximum then Maximum.X else math.huge),
        math.clamp(Requested.Y, Minimum.Y, if Maximum then Maximum.Y else math.huge)
    )
    return Size, Minimum, Maximum
end


local make = UI.Create
local corner = UI.Corner

local function controlButton(
	parent: Instance,
	symbol: string,
	order: number,
	palette: Theme.Palette
): TextButton

	local button = make("TextButton", {
		Name = "WindowControl" .. order,
		LayoutOrder = order,
		Size = UDim2.fromOffset(30, 30),

		BackgroundColor3 = palette.Hover,
		BackgroundTransparency = 1,

		Text = symbol,
		TextColor3 = palette.Muted,
		TextSize = 18,

		Font = Enum.Font.GothamMedium,
		AutoButtonColor = false,
		BorderSizePixel = 0,
		ZIndex = 12,
	}, parent) :: TextButton

	corner(button, 7)

	return button
end

local function clampToViewport(position: Vector2, size: Vector2, viewport: Vector2): Vector2
	return Vector2.new(
		math.clamp(position.X, 0, math.max(0, viewport.X - math.min(size.X, viewport.X))),
		math.clamp(position.Y, 0, math.max(0, viewport.Y - math.min(size.Y, viewport.Y)))
	)
end

-- The viewport is the hard upper bound for an interactive resize.
-- When the available area is smaller than the configured minimum,
-- temporarily lower the effective minimum without changing configuration.
local function ClampResizeAxis(Requested: number, Minimum: number, Maximum: number?, Available: number): number
    local Upper = math.min(math.max(1, Available), Maximum or math.huge)
    local Lower = math.min(Minimum, Upper)
    return math.clamp(Requested, Lower, Upper)
end

-- A camera may temporarily have no valid viewport during initialization.
local function CurrentViewport(): Vector2
    local Camera = workspace.CurrentCamera
    if Camera then
        local Size = Camera.ViewportSize
        if Size.X > 0 and Size.Y > 0 then return Size end
    end
    return Vector2.new(1280, 720)
end

local function ConstrainSize(Requested: Vector2, Minimum: Vector2, Maximum: Vector2?): Vector2
    return Vector2.new(
        math.clamp(Requested.X, Minimum.X, if Maximum then Maximum.X else math.huge),
        math.clamp(Requested.Y, Minimum.Y, if Maximum then Maximum.Y else math.huge)
    )
end

local function FitSize(Requested: Vector2, Minimum: Vector2, Maximum: Vector2?, Viewport: Vector2): Vector2
    return Vector2.new(
        ClampResizeAxis(Requested.X, Minimum.X, if Maximum then Maximum.X else nil, Viewport.X),
        ClampResizeAxis(Requested.Y, Minimum.Y, if Maximum then Maximum.Y else nil, Viewport.Y)
    )
end

local function OffsetVector(Value: UDim2): Vector2
    return Vector2.new(Value.X.Offset, Value.Y.Offset)
end

function Window:_connect(signal: RBXScriptSignal, fn: (...any) -> ())
	table.insert(self._connections, signal:Connect(fn))
end

function Window:_tween(instance: Instance, properties: { [string]: any })
	return Animation.Play(instance, properties, "Normal")
end

function Window:_viewport(): Vector2
    return CurrentViewport()
end

-- Layout follows the displayed width, not the input device or orientation.
-- Pages, components, and selected tabs retain their original identity.
function Window:_updateResponsiveLayout(): boolean
    if self.IsClosed then return false end
    local Compact = self._responsive and self.Root.Size.X.Offset < COMPACT_BREAKPOINT
    if self._compact == Compact then return false end
    self._compact = Compact
    self.Root:SetAttribute("AstralFlowCompact", Compact)
    self._controlsFrame.Size = UDim2.fromOffset(if Compact then 144 else 102, if Compact then 44 else 30)
    self._controlsFrame.Position = UDim2.new(1, if Compact then -10 else -15, 0, HEADER_HEIGHT / 2)
    for _, Button in self._controls do
        Button.Size = if Compact then UDim2.fromOffset(44, 44) else UDim2.fromOffset(30, 30)
    end
    self._resizeHandle.Size = if Compact then UDim2.fromOffset(40, 40) else UDim2.fromOffset(22, 22)
    self:SetIcon(self._iconName)
    self.Sidebar.Size = if Compact then UDim2.new(1, 0, 0, COMPACT_NAV_HEIGHT)
        else UDim2.new(0, SIDEBAR_WIDTH, 1, 0)
    self._separator.Position = if Compact then UDim2.new(0, 0, 1, -1) else UDim2.new(1, -1, 0, 0)
    self._separator.Size = if Compact then UDim2.new(1, 0, 0, 1) else UDim2.new(0, 1, 1, 0)
    self.Content.Position = if Compact then UDim2.fromOffset(0, COMPACT_NAV_HEIGHT)
        else UDim2.fromOffset(SIDEBAR_WIDTH, 0)
    self.Content.Size = if Compact then UDim2.new(1, 0, 1, -COMPACT_NAV_HEIGHT)
        else UDim2.new(1, -SIDEBAR_WIDTH, 1, 0)
    self._navigation:_setCompact(Compact)
    return true
end

function Window:_applyBounds()
	if self.IsClosed or self.IsMaximized then
		return
	end
	local viewport = self:_viewport()
	local targetSize = self.Root.AbsoluteSize
	local targetPos = Vector2.new(
		self.Root.Position.X.Offset,
		self.Root.Position.Y.Offset
	)
	local bounded = clampToViewport(targetPos, targetSize, viewport)
	self.Root.Position = UDim2.fromOffset(bounded.X, bounded.Y)
end

function Window:_rememberNormal()
	if not self.IsMaximized and not self.IsMinimized then
		self._normalPosition = self.Root.Position
		self._normalSize = self.Root.Size
        self._preferredNormalPosition = self._normalPosition
        self._preferredNormalSize = self._normalSize
	end
end

function Window:CreateTab(Config: TabConfig): TabObject
    assert(
        not self.IsClosed,
        "[AstralFlow] Cannot create a tab in a closed window"
    )

    return self._navigation:CreateTab(Config)
end

-- Short factory alias; retains normal navigation registration.
Window.Tab = Window.CreateTab

function Window:GetTab(Name: string): TabObject?
    return self._navigation:GetTab(Name)
end

function Window:GetTabs(): { TabObject }
    return self._navigation:GetTabs()
end

function Window:GetActiveTab(): TabObject?
    return self._navigation:GetActiveTab()
end

function Window:SelectTab(Target: string | TabObject)
    if self.IsClosed then return end

    self._navigation:SelectTab(Target)
end

function Window:GetTabCount(): number
    return self._navigation:GetTabCount()
end

function Window:RemoveTab(
    Target: string | TabObject
): boolean

    if self.IsClosed then
        return false
    end

    return self._navigation:RemoveTab(Target)
end

function Window:ClearTabs()
    if self.IsClosed then return end

    self._navigation:ClearTabs()
end

-- Home API. The Home tab is still owned by the normal navigation registry.
-- These methods never create, resurrect, or show a window or a removed tab.
function Window:GetHomeTab(): TabObject?
    if self.IsClosed then return nil end
    local Controller = self._homeTab
    return if Controller then Controller:GetTab() else nil
end

function Window:HasHomeTab(): boolean
    return self:GetHomeTab() ~= nil
end

function Window:SelectHomeTab(): boolean
    local Object = self:GetHomeTab()
    if not Object then return false end
    self:SelectTab(Object)
    return true
end

function Window:GetHomeConfig(): HomeSettings?
    if self.IsClosed then return nil end
    local Controller = self._homeTab
    return if Controller then Controller:GetConfig() else nil
end

-- Home configuration setters are inert when Home is disabled or removed.
function Window:_setHomeOption(Key: HomeTab.CustomizationKey, Value: string): boolean
    if self.IsClosed then return false end
    local Controller = self._homeTab
    return if Controller then Controller:_setOption(Key, Value, self._navigation) else false
end

function Window:_getHomeOption(Key: HomeTab.CustomizationKey): string?
    if self.IsClosed then return nil end
    local Controller = self._homeTab
    return if Controller then Controller:_getOption(Key) else nil
end

function Window:SetHomeName(Value: string): boolean
    return self:_setHomeOption("Name", Value)
end

function Window:GetHomeName(): string?
    return self:_getHomeOption("Name")
end

function Window:SetHomeDescription(Value: string): boolean
    return self:_setHomeOption("Desc", Value)
end

function Window:GetHomeDescription(): string?
    return self:_getHomeOption("Desc")
end

function Window:SetHomeIcon(Value: string): boolean
    return self:_setHomeOption("Icon", Value)
end

function Window:GetHomeIcon(): string?
    return self:_getHomeOption("Icon")
end

function Window:SetHomeWelcome(Value: string): boolean
    return self:_setHomeOption("Welcome", Value)
end

function Window:GetHomeWelcome(): string?
    return self:_getHomeOption("Welcome")
end

function Window:SetHomeGreeting(Value: string): boolean
    return self:_setHomeOption("Greeting", Value)
end

function Window:GetHomeGreeting(): string?
    return self:_getHomeOption("Greeting")
end

function Window:SetHomeSectionName(Value: string): boolean
    return self:_setHomeOption("SectionName", Value)
end

function Window:GetHomeSectionName(): string?
    return self:_getHomeOption("SectionName")
end

function Window:SetHomeTimeFormat(Value: string): boolean
    return self:_setHomeOption("TimeFormat", Value)
end

function Window:GetHomeTimeFormat(): string?
    return self:_getHomeOption("TimeFormat")
end

function Window:SetHomeStatVisible(Key: HomeStat, Visible: boolean): boolean
    if self.IsClosed then return false end
    local Controller = self._homeTab
    return if Controller then Controller:_setStatVisible(Key, Visible) else false
end

function Window:IsHomeStatVisible(Key: HomeStat): boolean
    if self.IsClosed then return false end
    local Controller = self._homeTab
    return if Controller then Controller:_isStatVisible(Key) else false
end

function Window:GetVisibleHomeStats(): {HomeStat}
    if self.IsClosed then return {} end
    local Controller = self._homeTab
    return if Controller then Controller:_getVisibleStats() else {}
end

-- Dialog API

function Window:GetActiveDialog(): DialogObject?
    local Object = self._activeDialog
    if Object and not Object:IsDestroyed() then
        return Object
    end
    return nil
end

function Window:HasActiveDialog(): boolean
    return self:GetActiveDialog() ~= nil
end

function Window:_isModalLocked(): boolean
    return self._dialogTransition or self:HasActiveDialog()
end

function Window:_disposeActiveDialog(Reason: DialogOverlay.CloseReason)
    local Object = self:GetActiveDialog()
    if Object then
        Object:_dispose(Reason, true)
    end
end

function Window:Dialog(Settings: DialogConfig?): DialogObject
    assert(not self.IsClosed, "[AstralFlow] Cannot open a dialog in a closed window")
    assert(not self.IsMinimized, "[AstralFlow] Cannot open a dialog in a minimized window")
    assert(self:IsVisible(), "[AstralFlow] Cannot open a dialog in a hidden window")
    assert(not self._dialogTransition, "[AstralFlow] Dialog transition already in progress")

    -- Validate before replacing the old modal.
    local Resolved = DialogOverlay.ResolveConfig(Settings)
    self._dialogTransition = true
    KeybindManager._cancelRecording()
    self._cancelGesture()

    local Success, Result = pcall(function()
        self:_disposeActiveDialog("Replaced")
        assert(not self.IsClosed and not self.IsMinimized and self:IsVisible(),
            "[AstralFlow] Window became unavailable during dialog replacement")

        local Object = DialogOverlay._newResolved(Resolved, self._palette, self.Root)
        if self.IsClosed or self.IsMinimized or not self:IsVisible() or Object:IsDestroyed() then
            Object:Destroy()
            error("[AstralFlow] Window became unavailable during dialog creation")
        end
        self._activeDialog = Object
        Object._onDestroyed = function()
            if self._activeDialog == Object then
                self._activeDialog = nil
            end
        end
        return Object
    end)

    self._dialogTransition = false
    if not Success then
        error(Result, 2)
    end
    return Result
end

function Window:DismissDialog(): boolean
    local Object = self:GetActiveDialog()
    if not Object then return false end
    return Object:Dismiss()
end


-- Notification API

function Window:Notify(
    Config: NotificationConfig?
): NotificationObject

    assert(
        not self.IsClosed,
        "[AstralFlow] Cannot create a notification in a closed window"
    )

    return self._notificationAPI.Notify(Config)
end

function Window:GetNotifications(): { NotificationObject }
    return self._notificationAPI.GetNotifications()
end

function Window:GetNotificationCount(): number
    return self._notificationAPI.GetNotificationCount()
end

function Window:ClearNotifications()
    if self.IsClosed then
        return
    end

    self._notificationAPI.ClearNotifications()
end

function Window:SetMaxVisibleNotifications(Value: number)
    if self.IsClosed then
        return
    end

    self._notificationAPI.SetMaxVisibleNotifications(
        Value
    )
end

function Window:GetMaxVisibleNotifications(): number
    return self._notificationAPI.GetMaxVisibleNotifications()
end

function Window:GetVisibleNotifications(): { NotificationObject }
    return self._notificationAPI.GetVisibleNotifications()
end

function Window:GetVisibleNotificationCount(): number
    return self._notificationAPI.GetVisibleNotificationCount()
end

function Window:GetQueuedNotifications(): { NotificationObject }
    return self._notificationAPI.GetQueuedNotifications()
end

function Window:GetQueuedNotificationCount(): number
    return self._notificationAPI.GetQueuedNotificationCount()
end

function Window:SetTitle(title: string)
	assert(type(title) == "string", "Window:SetTitle expects a string")
	if not self.IsClosed then
		self._title.Text = title
	end
end


-- Optional top-left title-bar icon; uses the same icon resolver as components.
function Window:GetIcon(): string?
    return self._iconName
end

function Window:SetIcon(Name: string?)
    if self.IsClosed then return end
    assert(Name == nil or type(Name) == "string", "[AstralFlow] Window Icon must be a string or nil")
    local Data = Icons.Get(Name)
    self._iconName = Name
    self._titleIcon.Image = if Data then Data.Image else ""
    self._titleIcon.ImageRectSize = if Data then Data.ImageRectSize else Vector2.zero
    self._titleIcon.ImageRectOffset = if Data then Data.ImageRectOffset else Vector2.zero
    self._titleIcon.Visible = Data ~= nil
    local Left = if Data then 54 else 20
    self._title.Position = UDim2.fromOffset(Left, 8)
    self._subtitle.Position = UDim2.fromOffset(Left, 29)
    local Reserved = if self._compact then 184 else 166
    self._title.Size = UDim2.new(1, -Reserved - (Left - 20), 0, 22)
    self._subtitle.Size = UDim2.new(1, -Reserved - (Left - 20), 0, 14)
    self._title.TextTruncate = if self._compact then Enum.TextTruncate.AtEnd else Enum.TextTruncate.None
    self._subtitle.TextTruncate = self._title.TextTruncate
end

function Window:_updateControl(
	button: TextButton,
	animated: boolean
)
	local palette = self._palette
	local hovered = self._hovered[button] == true

	local properties = {
		BackgroundColor3 = palette.Hover,
		BackgroundTransparency = if hovered then 0 else 1,
		TextColor3 = if hovered
			then palette.Text
			else palette.Muted,
	}

	if animated then
		Animation.Play(button, properties, "Fast")
	else
		Animation.Cancel(button)

		button.BackgroundColor3 = properties.BackgroundColor3
		button.BackgroundTransparency = properties.BackgroundTransparency
		button.TextColor3 = properties.TextColor3
	end
end

function Window:_applyTheme()
	if self.IsClosed then
		return
	end

	local palette = self._palette
    if self._floatingToggle then self._floatingToggle:SetPalette(palette) end
    if self._loading then self._loading:_applyTheme(palette) end

    Animation.Play(self._titleIcon, {ImageColor3 = palette.Accent}, "Normal")
	Animation.Play(self.Root, {
		BackgroundColor3 = palette.Background,
	}, "Normal")

	Animation.Play(self._titleBar, {
		BackgroundColor3 = palette.Header,
	}, "Normal")

	Animation.Play(self._headerBottom, {
		BackgroundColor3 = palette.Header,
	}, "Normal")

	Animation.Play(self.Sidebar, {
		BackgroundColor3 = palette.Surface,
	}, "Normal")

	Animation.Play(self._separator, {
		BackgroundColor3 = palette.Border,
	}, "Normal")

	Animation.Play(self._title, {
		TextColor3 = palette.Text,
	}, "Normal")

	Animation.Play(self._subtitle, {
		TextColor3 = palette.Muted,
	}, "Normal")

	Animation.Play(self._resizeHandle, {
		TextColor3 = palette.Muted,
	}, "Normal")

	Animation.Play(self._rootStroke, {
		Color = palette.Accent:Lerp(palette.Border, 0.7),
	}, "Normal")

	for _, button in self._controls do
		self:_updateControl(button, true)
	end
	self._navigation:SetPalette(palette)

	local DialogObject = self:GetActiveDialog()
	if DialogObject then DialogObject:_applyTheme(palette) end
end

function Window:SetTheme(name: string)
	if self.IsClosed then
		return
	end

	local palette = Theme.Resolve(
		name,
		self._accentOverride,
		self._inheritedAccent
	)

	self._themeName = name
	self._palette = palette

	self:_applyTheme()
end

function Window:GetTheme(): string
	return self._themeName
end

function Window:GetPalette(): Theme.Palette
	return table.clone(self._palette)
end

function Window:SetAccent(accent: Color3)
	assert(
		typeof(accent) == "Color3",
		"Window:SetAccent expects a Color3"
	)

	if self.IsClosed then
		return
	end

	-- Resolve and validate before changing the override or live palette.
	local palette = Theme.Resolve(self._themeName, accent, self._inheritedAccent)
	self._accentOverride = accent
	self._palette = palette

	self:_applyTheme()
end

function Window:ResetAccent()
	if self.IsClosed then
		return
	end

	local palette = Theme.Resolve(self._themeName, nil, self._inheritedAccent)
	self._accentOverride = nil
	self._palette = palette

	self:_applyTheme()
end

-- Internal library hook. Record inherited state separately from the local
-- override so an eventual ResetAccent reveals the latest inherited value.
function Window:_setInheritedAccent(accent: Color3?)
    if self.IsClosed then return end
    local palette = Theme.Resolve(self._themeName, self._accentOverride, accent)
    self._inheritedAccent = accent
    if self._accentOverride == nil then
        self._palette = palette
        self:_applyTheme()
    end
end


-- Floating-toggle settings are retained even when no pill is mounted.
function Window:_mountFloatingToggle()
    if self.IsClosed or self:_isLoading() then return end
    if self._floatingToggle and not self._floatingToggle:IsDestroyed() then return end
    local Settings = table.clone(self._floatingToggleSettings)
    Settings.Enabled = true
    local Pill = FloatingToggle.new(self.Gui, Settings, self._palette,
        function() self:Toggle() end,
        function()
            return not self.IsClosed and not self:_isModalLocked()
                and not DialogOverlay._hasMountedModal() and not KeybindManager._isRecording()
        end, self._savedFloatingTogglePosition)
    self._floatingToggle = Pill
    Pill._onDestroyed = function()
        if self._floatingToggle == Pill then
            self._savedFloatingTogglePosition = Pill._preferredPosition
            self._floatingToggle = nil
            self._floatingToggleSettings.Enabled = false
        end
    end
end

function Window:IsFloatingToggleEnabled(): boolean
    if self:_isLoading() then return self._floatingToggleSettings.Enabled end
    local Pill = self._floatingToggle
    return not self.IsClosed and Pill ~= nil and not Pill:IsDestroyed()
end

function Window:GetFloatingToggleConfig(): FloatingToggle.Settings
    local Settings = table.clone(self._floatingToggleSettings)
    Settings.Enabled = self:IsFloatingToggleEnabled()
    return Settings
end

function Window:SetFloatingToggleEnabled(Enabled: boolean): boolean
    if self.IsClosed then return false end
    assert(type(Enabled) == "boolean", "[AstralFlow] FloatingToggle Enabled must be a boolean")
    if self:IsFloatingToggleEnabled() == Enabled then return false end
    if self:_isLoading() then
        self._floatingToggleSettings.Enabled = Enabled
        return true
    end
    if Enabled then
        local Old = self._floatingToggle
        if Old then self._savedFloatingTogglePosition = Old._preferredPosition end
        self:_mountFloatingToggle()
    else
        local Pill = self._floatingToggle
        if Pill then
            self._savedFloatingTogglePosition = Pill._preferredPosition
            self._floatingToggle = nil
            Pill:Destroy()
        end
    end
    self._floatingToggleSettings.Enabled = Enabled
    return true
end

function Window:GetFloatingToggleText(): string
    return self._floatingToggleSettings.Text
end

function Window:SetFloatingToggleText(Text: string?): boolean
    if self.IsClosed then return false end
    -- Reuse creation validation, including non-blank text and nil fallback.
    local Resolved = FloatingToggle.ResolveConfig({Text = Text}, false, self._title.Text, self._iconName).Text
    if Resolved == self._floatingToggleSettings.Text then return false end
    self._floatingToggleSettings.Text = Resolved
    if self._floatingToggle then self._floatingToggle:_setText(Resolved) end
    return true
end

function Window:GetFloatingToggleIcon(): string
    return self._floatingToggleSettings.Icon
end

function Window:SetFloatingToggleIcon(Name: string?): boolean
    if self.IsClosed then return false end
    local Resolved = FloatingToggle.ResolveConfig({Icon = Name}, false, self._title.Text, self._iconName).Icon
    if Resolved == self._floatingToggleSettings.Icon then return false end
    self._floatingToggleSettings.Icon = Resolved
    if self._floatingToggle then self._floatingToggle:_setIcon(Resolved) end
    return true
end

function Window:IsFloatingToggleDraggable(): boolean
    return self._floatingToggleSettings.Draggable
end

function Window:SetFloatingToggleDraggable(Enabled: boolean): boolean
    if self.IsClosed then return false end
    assert(type(Enabled) == "boolean", "[AstralFlow] FloatingToggle Draggable must be a boolean")
    if self._floatingToggleSettings.Draggable == Enabled then return false end
    self._floatingToggleSettings.Draggable = Enabled
    if self._floatingToggle then self._floatingToggle:_setDraggable(Enabled) end
    return true
end

-- Effective top-left position in ScreenGui-local pixels; nil when unmounted.
function Window:GetFloatingTogglePosition(): Vector2?
    local Pill = self._floatingToggle
    return if Pill and not Pill:IsDestroyed() then Pill:_position() else nil
end

function Window:SetFloatingTogglePosition(Position: Vector2): boolean
    if self.IsClosed then return false end
    assert(typeof(Position) == "Vector2", "[AstralFlow] FloatingToggle Position must be a Vector2")
    assert(math.abs(Position.X) < math.huge and math.abs(Position.Y) < math.huge,
        "[AstralFlow] FloatingToggle Position must be finite")
    local Pill = self._floatingToggle
    if Pill and not Pill:IsDestroyed() then return Pill:_setPreferredPosition(Position) end
    if self._savedFloatingTogglePosition == Position then return false end
    self._savedFloatingTogglePosition = Position
    return true
end

function Window:ResetFloatingTogglePosition(): boolean
    if self.IsClosed then return false end
    local Pill = self._floatingToggle
    if Pill and not Pill:IsDestroyed() then return Pill:_setPreferredPosition(nil) end
    if self._savedFloatingTogglePosition == nil then return false end
    self._savedFloatingTogglePosition = nil
    return true
end

-- A completed controller remains queryable until its owner closes. Disabled
-- or closed windows have no handle; retrieval never creates a loader.
function Window:GetLoadingScreen(): LoadingObject?
    if self.IsClosed then return nil end
    local Controller = self._loading
    return if Controller then Controller:_getPublicHandle() else nil
end

-- The window owns the startup gate. It remains locked even throughout
-- loader disposal, until the *registered* owner accepts the handoff.
function Window:_isLoading(): boolean
    return not self.IsClosed and self._loadingPending
end

function Window:_hasLoadingOwner(): boolean
    local Parent = self.Gui.Parent
    return Parent ~= nil and (Parent:IsA("PlayerGui") or Parent:IsA("CoreGui"))
        and self.Root.Parent == self.Gui
end

function Window:_disconnectLoadingGuards()
    for _, Connection in self._loadingConnections do Connection:Disconnect() end
    table.clear(self._loadingConnections)
end

function Window:_finishLoading(Controller: LoadingScreen.LoadingObject): boolean
    if self.IsClosed or not self._loadingPending or not self._startupReady
        or self._loading ~= Controller or not Controller:IsComplete() then return false end
    if not self:_hasLoadingOwner() then
        self:Close()
        return false
    end

    local function StillOwned(): boolean
        if self.IsClosed then return false end
        if not self:_hasLoadingOwner() then
            self:Close()
            return false
        end
        return true
    end
    self:_disconnectLoadingGuards()
    self._loadingPending = false
    self.Root.Interactable = true
    if not StillOwned() then return false end
    self.Root:SetAttribute("AstralFlowLoading", false)
    if not StillOwned() then return false end
    self:Show()
    if not StillOwned() then return false end
    if self._floatingToggleSettings.Enabled then self:_mountFloatingToggle() end
    return not self.IsClosed
end

-- Called only by Library:CreateWindow, after registry and shared
-- configuration are committed. Home/provider work is not awaited.
function Window:_finishStartup(): boolean
    if self.IsClosed then return false end
    if self._startupReady then return true end
    self._startupReady = true
    if not self._loadingPending then return true end
    local Controller = self._loading
    if not Controller or not self:_hasLoadingOwner() then
        self:Close()
        return false
    end
    if Controller:IsComplete() then
        return self:_finishLoading(Controller)
    end
    if Controller._settings.AutoComplete then Controller:Complete() end
    return not self.IsClosed
end

-- Visibility is independent of minimization, maximization and destruction.
function Window:IsVisible(): boolean
    return not self.IsClosed and not self:_isLoading() and self.Root.Visible and self.Gui.Enabled
end

function Window:Show(): boolean
    if self.IsClosed or self:_isLoading() or self:IsVisible() then return false end
    if self._floatingToggle then self._floatingToggle:_cancelGesture() end
    self.Gui.Enabled = true
    self.Root.Visible = true
    return true
end

function Window:Hide(): boolean
    if self.IsClosed or not self:IsVisible() or self:_isModalLocked() then return false end
    InteractionManager.CancelWithin(self.Root)
    self:_cancelGesture()
    if self._floatingToggle then self._floatingToggle:_cancelGesture() end
    self.Root.Visible = false

    -- Release only input focus belonging to this window.
    local Focused = UserInputService:GetFocusedTextBox()
    if Focused and Focused:IsDescendantOf(self.Root) then
        Focused:ReleaseFocus()
    end
    for _, Button in self._controls do
        self._hovered[Button] = false
        self:_updateControl(Button, false)
    end
    return true
end

function Window:Toggle(): boolean
    if self:IsVisible() then return self:Hide() end
    return self:Show()
end

-- nil clears the binding at runtime; omission in Config uses RightShift.
function Window:GetToggleKey(): Enum.KeyCode?
    return self._toggleKey
end

function Window:SetToggleKey(Key: Enum.KeyCode?): boolean
    if self.IsClosed then return false end
    local Validated = KeybindValue.ValidateKey(Key)
    if self._toggleKey == Validated then return false end
    local Allowed, Conflicts = KeybindManager._planAssignment(Validated, self)
    if not Allowed then return false end
    local Cleared = KeybindManager._applyReplacements(Conflicts)
    self._toggleKey = Validated
    KeybindManager._notifyReplacements(Cleared)
    return true
end

-- Window scope includes the visibility toggle plus its component bindings.
function Window:GetKeybinds(): {KeybindManager.Binding}
    return KeybindManager._getWindowBindings(self)
end

function Window:GetKeybindCount(): number
    return #KeybindManager._getWindowBindings(self)
end

-- Internal input seam for deterministic regression tests.
function Window:_dispatchToggleKey(Key: Enum.KeyCode, Processed: boolean?, Focused: boolean?): boolean
    if self.IsClosed or Processed or Focused or KeybindManager._isRecording()
        or self:_isModalLocked() or DialogOverlay._hasMountedModal()
        or self._toggleKey == nil or Key ~= self._toggleKey then
        return false
    end
    return self:Toggle()
end

-- Canonical normal geometry is updated by normal gestures, never by
-- sampling an intermediate minimize/maximize/restore tween.
-- Resolve against explicit candidate bounds before mutating configuration.
function Window:_resolveNormalGeometry(Requested: Vector2?, minimum: Vector2, maximum: Vector2?): (UDim2, UDim2)
    local viewport = self:_viewport()
    local sourceSize = if self._responsive then self._preferredNormalSize else self._normalSize
    local sourcePosition = if self._responsive and Requested == nil
        then self._preferredNormalPosition else self._normalPosition
    local size = FitSize(Requested or OffsetVector(sourceSize), minimum, maximum, viewport)
    local position = clampToViewport(OffsetVector(sourcePosition), size, viewport)
    return UDim2.fromOffset(position.X, position.Y), UDim2.fromOffset(size.X, size.Y)
end

function Window:_normalGeometry(Requested: Vector2?): (UDim2, UDim2)
    return self:_resolveNormalGeometry(Requested, self._minimumSize, self._maximumSize)
end

-- Shared state targets used by explicit state changes and viewport refits.
function Window:_collapsedGeometry(Position: UDim2, Size: UDim2): (UDim2, UDim2)
    local Height = self._collapsedHeight
    if self._responsive then
        Height = math.min(Height, math.max(1, self:_viewport().Y))
    end
    return Position, UDim2.fromOffset(Size.X.Offset, Height)
end

function Window:_maximizedGeometry(): (UDim2, UDim2)
    local viewport = self:_viewport()
    local marginX = math.min(12, math.max(0, (viewport.X - 1) / 2))
    local marginY = math.min(12, math.max(0, (viewport.Y - 1) / 2))
    return UDim2.fromOffset(marginX, marginY),
        UDim2.fromOffset(math.max(1, viewport.X - marginX * 2), math.max(1, viewport.Y - marginY * 2))
end

function Window:_animateGeometry(Position: UDim2, Size: UDim2)
    self._geometryTarget = {Position = Position, Size = Size}
    -- Both properties are always supplied, so a new state replaces the
    -- previous geometry tween without interrupting unrelated theme tweens.
    self:_tween(self.Root, {Position = Position, Size = Size})
end

function Window:_finishGeometry()
    local Target = self._geometryTarget
    self._geometryTarget = nil
    if Target and (
        Animation.IsAnimating(self.Root)
        or self.Root.Position ~= Target.Position
        or self.Root.Size ~= Target.Size
    ) then
        Animation.Cancel(self.Root)
        self.Root.Position = Target.Position
        self.Root.Size = Target.Size
        self.Root.BackgroundColor3 = self._palette.Background
    end
end

-- Actual offset dimensions (including an in-progress geometry animation).
function Window:GetSize(): Vector2
    return Vector2.new(self.Root.Size.X.Offset, self.Root.Size.Y.Offset)
end

-- Saved normal-state dimensions, independent of minimized/maximized display.
function Window:GetNormalSize(): Vector2
    return Vector2.new(self._normalSize.X.Offset, self._normalSize.Y.Offset)
end

-- Apply resolved normal geometry without changing visibility or window state.
function Window:_setNormalGeometry(Position: UDim2, Size: UDim2): boolean
    if self._normalPosition == Position and self._normalSize == Size then return false end

    InteractionManager.CancelWithin(self.Root)
    self._cancelGesture()
    self._normalPosition = Position
    self._normalSize = Size

    -- A maximized window retains its full viewport geometry and active tween.
    if self.IsMaximized then return true end

    -- Cancel any pending state transition before writing new geometry.
    self:_finishGeometry()
    if self.IsMinimized then
        Position, Size = self:_collapsedGeometry(Position, Size)
    end
    self.Root.Position = Position
    self.Root.Size = Size
    return true
end

function Window:SetSize(Size: Vector2): boolean
    if self.IsClosed then return false end
    local Requested = ValidateSize(Size, "Size")
    local Position, Resolved = self:_normalGeometry(Requested)
    local Changed = self:_setNormalGeometry(Position, Resolved)
    if Changed then
        -- Explicit sizing replaces the saved preference with the achieved size.
        self._preferredNormalPosition = Position
        self._preferredNormalSize = Resolved
    end
    return Changed
end

-- Refit the canonical normal geometry and the currently displayed state.
-- The preferred geometry, visibility, and state flags are never overwritten.
function Window:_refitViewport(): boolean
    if self.IsClosed or not self._responsive then return false end
    local Position, Size = self:_normalGeometry()
    local NormalChanged = self._normalPosition ~= Position or self._normalSize ~= Size
    local DisplayPosition, DisplaySize = Position, Size
    if self.IsMaximized then
        DisplayPosition, DisplaySize = self:_maximizedGeometry()
    elseif self.IsMinimized then
        DisplayPosition, DisplaySize = self:_collapsedGeometry(Position, Size)
    end
    local Target = self._geometryTarget
    local DisplayChanged = self.Root.Position ~= DisplayPosition or self.Root.Size ~= DisplaySize
        or (Target ~= nil and (Target.Position ~= DisplayPosition or Target.Size ~= DisplaySize))
    if not NormalChanged and not DisplayChanged then return false end

    InteractionManager.CancelWithin(self.Root)
    self._cancelGesture()
    self._normalPosition, self._normalSize = Position, Size
    -- A viewport change supersedes any old state-animation target immediately.
    self:_finishGeometry()
    self.Root.Position = DisplayPosition
    self.Root.Size = DisplaySize
    return true
end

-- Deduplicate viewport events (including camera replacements of equal size).
function Window:_onViewportChanged(): boolean
    if self.IsClosed or not self._responsive then return false end
    local Viewport = self:_viewport()
    if Viewport.X <= 0 or Viewport.Y <= 0 or Viewport == self._lastViewport then return false end
    self._lastViewport = Viewport
    -- Even if geometry still fits, an active pointer's coordinate space changed.
    InteractionManager.CancelWithin(self.Root)
    self._cancelGesture()
    self:_refitViewport()
    return true
end

function Window:_bindViewportCamera()
    local Previous = self._viewportConnection
    if Previous then Previous:Disconnect() end
    self._viewportConnection = nil
    if self.IsClosed or not self._responsive then return end
    local Camera = workspace.CurrentCamera
    if not Camera then return end
    local function Refresh()
        if self.IsClosed or workspace.CurrentCamera ~= Camera then return end
        local Viewport = Camera.ViewportSize
        if Viewport.X <= 0 or Viewport.Y <= 0 then return end
        self:_onViewportChanged()
    end
    self._viewportConnection = Camera:GetPropertyChangedSignal("ViewportSize"):Connect(Refresh)
    Refresh()
end

-- Configured bounds, not the temporarily reduced viewport-effective bounds.
function Window:GetMinSize(): Vector2
    return self._minimumSize
end

function Window:GetMaxSize(): Vector2?
    return self._maximumSize
end

function Window:GetSizeConstraints(): (Vector2, Vector2?)
    return self._minimumSize, self._maximumSize
end

-- Atomically validate and resolve both bounds before updating either one.
-- nil MaxSize removes the configured upper limit; the viewport still applies.
function Window:SetSizeConstraints(MinSize: Vector2, MaxSize: Vector2?): boolean
    if self.IsClosed then return false end
    local Minimum, Maximum = ValidateConstraints(MinSize, MaxSize)
    if self._minimumSize == Minimum and self._maximumSize == Maximum then return false end

    local Position, Size = self:_resolveNormalGeometry(nil, Minimum, Maximum)
    self._minimumSize = Minimum
    self._maximumSize = Maximum
    local Preferred = ConstrainSize(OffsetVector(self._preferredNormalSize), Minimum, Maximum)
    self._preferredNormalSize = UDim2.fromOffset(Preferred.X, Preferred.Y)

    if not self:_setNormalGeometry(Position, Size) then
        -- A changed constraint invalidates the active gesture even when
        -- the window already happens to fit within the new bounds.
        InteractionManager.CancelWithin(self.Root)
        self._cancelGesture()
    end
    return true
end

function Window:SetMinSize(Size: Vector2): boolean
    return self:SetSizeConstraints(Size, self._maximumSize)
end

function Window:SetMaxSize(Size: Vector2?): boolean
    return self:SetSizeConstraints(self._minimumSize, Size)
end

function Window:Minimize()
    if self.IsClosed or self:_isLoading() or self.IsMinimized then return end
    InteractionManager.CancelWithin(self.Root)
    self._cancelGesture()
    local Position, Size = self:_normalGeometry()
    self.IsMaximized = false
    self.IsMinimized = true
    self._body.Visible = false
    self._resizeHandle.Visible = false
    self._minimizeButton.Text = "+"
    self._maximizeButton.Text = "□"
    if self._responsive then
        self._normalPosition, self._normalSize = Position, Size
    end
    local DisplayPosition, DisplaySize = self:_collapsedGeometry(Position, Size)
    self:_animateGeometry(DisplayPosition, DisplaySize)
    self:_disposeActiveDialog("Minimized")
end

function Window:Maximize()
    if self.IsClosed or self:_isLoading() or self.IsMaximized then return end
    InteractionManager.CancelWithin(self.Root)
    self._cancelGesture()
    self.IsMinimized = false
    self.IsMaximized = true
    self._body.Visible = true
    self._resizeHandle.Visible = false
    self._minimizeButton.Text = "−"
    self._maximizeButton.Text = "❐"
    local Position, Size = self:_maximizedGeometry()
    self:_animateGeometry(Position, Size)
end

function Window:Restore()
    if self.IsClosed or self:_isLoading() or (not self.IsMinimized and not self.IsMaximized) then return end
    InteractionManager.CancelWithin(self.Root)
    self._cancelGesture()
    local Position, Size = self:_normalGeometry()
    self.IsMinimized = false
    self.IsMaximized = false
    self._normalPosition = Position
    self._normalSize = Size
    self._body.Visible = true
    self._resizeHandle.Visible = true
    self._minimizeButton.Text = "−"
    self._maximizeButton.Text = "□"
    self:_animateGeometry(Position, Size)
end

function Window:Close()
    if self.IsClosed then
        return
    end

    self.IsClosed = true
    self._loadingPending = false
    self:_disconnectLoadingGuards()
    local Loading = self._loading
    self._loading = nil
    if Loading then Loading:_destroy() end
    local Pill = self._floatingToggle
    self._floatingToggle = nil
    self._floatingToggleSettings.Enabled = false
    self._savedFloatingTogglePosition = nil
    if Pill then Pill:Destroy() end
    local ViewportConnection = self._viewportConnection
    if ViewportConnection then ViewportConnection:Disconnect() end
    self._viewportConnection = nil
    self._geometryTarget = nil
    InteractionManager.CancelWithin(self.Root)
    local OnClosed = self._onClosed
    self._onClosed = nil
    if OnClosed then OnClosed() end
    self._toggleKey = nil
    KeybindManager._unregisterWindow(self)
    self._cancelGesture()
    self:_disposeActiveDialog("Destroyed")

    for _, connection in self._connections do
        connection:Disconnect()
    end

    table.clear(self._connections)

    local Success, Error = pcall(function()
        self._navigation:Destroy()
    end)
    self._homeTab = nil

    if not Success then
        warn(
            "[AstralFlow] Navigation cleanup failed:",
            Error
        )
    end


    Animation.Cancel(self.Root)

    for _, descendant in self.Root:GetDescendants() do
        Animation.Cancel(descendant)
    end

    -- A detached/reparented main root is still ours to dispose.
    if self.Root.Parent ~= self.Gui then self.Root:Destroy() end
    self.Gui:Destroy()
end

Window.Destroy = Window.Close

function Window.new(config: Config, Notifications: NotificationAPI, InheritedAccent: Color3?): WindowObject
    config = config or {}
    local HomeSettings = HomeTab.ResolveConfig(config.Home, config.HomeTab)
    local LoadingSettings = LoadingConfiguration.Resolve(config.Loading, config.Title, config.Icon)
    local size, minimum, maximum = ResolveSizeConfig(config)
    assert(config.Responsive == nil or type(config.Responsive) == "boolean",
        "[AstralFlow] Window Responsive must be a boolean")
    local responsive = config.Responsive ~= false
    assert(config.Icon == nil or type(config.Icon) == "string", "[AstralFlow] Window Icon must be a string or nil")

    local FloatingSettings = FloatingToggle.ResolveConfig(config.FloatingToggle, UserInputService.TouchEnabled, config.Title, config.Icon)
    local ToggleKey = KeybindValue.ValidateKey(if config.ToggleKey == nil then Enum.KeyCode.RightShift else config.ToggleKey)

    local themeName = config.Theme or "Dark"
    local palette = Theme.Resolve(themeName, config.Accent, InheritedAccent)
	local requestedParent = config.Parent
	if requestedParent == nil then
		requestedParent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	end
	assert(requestedParent:IsA("PlayerGui") or requestedParent:IsA("CoreGui"), "Window Parent must be PlayerGui or CoreGui")
    local viewport = CurrentViewport()
    local preferredSize = size
    local preferredPosition = clampToViewport((viewport - size) / 2, size, viewport)
    if responsive then
        size = FitSize(preferredSize, minimum, maximum, viewport)
    end
    local centered = clampToViewport((viewport - size) / 2, size, viewport)
    local Accepted, InitialConflicts = KeybindManager._planAssignment(ToggleKey, nil)
    assert(Accepted, "[AstralFlow] Window toggle key conflicts with an existing binding")
	local gui = make("ScreenGui", {
		Name = "AstralFlowUI",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 100,
	}, requestedParent) :: ScreenGui
	local root = make("Frame", {
		Name = "Window",
        Visible = LoadingSettings == nil,
        Interactable = LoadingSettings == nil,
		AnchorPoint = Vector2.zero,
		Position = UDim2.fromOffset(centered.X, centered.Y),
		Size = UDim2.fromOffset(size.X, size.Y),
		BackgroundColor3 = palette.Background,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, gui) :: Frame
    root:SetAttribute("AstralFlowLoading", LoadingSettings ~= nil)
    root:SetAttribute("AstralFlowResponsive", responsive)
    root:SetAttribute("AstralFlowCompact", false)
	corner(root, 12)
	local rootStroke = UI.Stroke(
		root,
		palette.Accent:Lerp(palette.Border, 0.7),
		1,
		0.24
	)

	local header = make("Frame", {
		Name = "TitleBar",
		BackgroundColor3 = palette.Header,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, HEADER_HEIGHT),
		Active = true,
		ZIndex = 10,
	}, root) :: Frame
	corner(header, 12)
	local headerBottom = make("Frame", {
		Name = "FlatBottom",
		BackgroundColor3 = palette.Header,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 1, -12),
		Size = UDim2.new(1, 0, 0, 12),
		ZIndex = 10,
	}, header) :: Frame
    local titleIcon = make("ImageLabel", {
        Name = "TitleIcon",
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.fromOffset(20, HEADER_HEIGHT / 2),
        Size = UDim2.fromOffset(24, 24),
        ImageColor3 = palette.Accent,
        ScaleType = Enum.ScaleType.Fit,
        Visible = false,
        Active = false,
        ZIndex = 11,
    }, header) :: ImageLabel
	local title = make("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		Text = config.Title or "AstralFlow UI",
		TextColor3 = palette.Text,
		TextSize = 16,
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(20, 8),
		Size = UDim2.new(1, -166, 0, 22),
		ZIndex = 11,
	}, header) :: TextLabel
	local subtitle = make("TextLabel", {
		Name = "Subtitle",
		BackgroundTransparency = 1,
		Text = config.Subtitle or "YOUR WORKSPACE",
		TextColor3 = palette.Muted,
		TextSize = 10,
		Font = Enum.Font.GothamMedium,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(20, 29),
		Size = UDim2.new(1, -166, 0, 14),
		ZIndex = 11,
	}, header) :: TextLabel
	local controls = make("Frame", {
		Name = "Controls",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -15, 0, HEADER_HEIGHT / 2),
		Size = UDim2.fromOffset(102, 30),
		ZIndex = 11,
	}, header) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, controls)
	local minimize = controlButton(controls, "−", 1, palette)
	local maximize = controlButton(controls, "□", 2, palette)
	local close = controlButton(controls, "×", 3, palette)
	local body = make("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, HEADER_HEIGHT),
		Size = UDim2.new(1, 0, 1, -HEADER_HEIGHT),
	}, root) :: Frame
	local sidebar = make("Frame", {
		Name = "Sidebar",
		BackgroundColor3 = palette.Surface,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 180, 1, 0),
	}, body) :: Frame
	local separator = make("Frame", {
		Name = "Separator",
		BackgroundColor3 = palette.Border,
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Position = UDim2.new(1, -1, 0, 0),
		Size = UDim2.new(0, 1, 1, 0),
	}, sidebar) :: Frame
	local content = make("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(180, 0),
		Size = UDim2.new(1, -180, 1, 0),
		ClipsDescendants = true,
	}, body) :: Frame
	local navigation = Navigation.new(
    sidebar,
    content,
    palette
)
	local grip = make("TextButton", {
		Name = "ResizeHandle",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -4, 1, -4),
		Size = UDim2.fromOffset(22, 22),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = "◢",
		TextColor3 = palette.Muted,
		TextSize = 18,
		ZIndex = 14,
	}, root) :: TextButton

	local self = setmetatable({
		Gui = gui,
		Root = root,
		Content = content,
		Sidebar = sidebar,
		IsMinimized = false,
		IsMaximized = false,
		IsClosed = false,
		_connections = {} :: { RBXScriptConnection },
		_normalPosition = root.Position,
		_normalSize = root.Size,
        _responsive = responsive,
        _compact = false,
        _floatingToggle = nil :: FloatingToggle.FloatingToggleObject?,
        _loading = nil :: LoadingScreen.LoadingObject?,
        _loadingPending = LoadingSettings ~= nil,
        _startupReady = false,
        _loadingConnections = {} :: {RBXScriptConnection},
        _floatingToggleSettings = FloatingSettings,
        _savedFloatingTogglePosition = nil :: Vector2?,
        _preferredNormalPosition = UDim2.fromOffset(preferredPosition.X, preferredPosition.Y),
        _preferredNormalSize = UDim2.fromOffset(preferredSize.X, preferredSize.Y),
        _lastViewport = viewport,
        _viewportConnection = nil :: RBXScriptConnection?,
        _geometryTarget = nil :: {Position: UDim2, Size: UDim2}?,
		_minimumSize = minimum,
		_maximumSize = maximum,
		_collapsedHeight = HEADER_HEIGHT,
		_resizeHandle = grip,
		_minimizeButton = minimize,
		_maximizeButton = maximize,
		_titleBar = header,
        _controlsFrame = controls,
        _titleIcon = titleIcon,
        _iconName = nil :: string?,
        _toggleKey = ToggleKey,
		_title = title,
		_subtitle = subtitle,
		_themeName = themeName,
		_palette = palette,
		_accentOverride = config.Accent,
		_inheritedAccent = InheritedAccent,

		_rootStroke = rootStroke,
		_headerBottom = headerBottom,
		_separator = separator,

		_controls = { minimize, maximize, close },
		_hovered = {} :: { [TextButton]: boolean },
		_body = body,
		_navigation = navigation,
        _homeTab = nil :: HomeTab.HomeTabObject?,
		_notificationAPI = Notifications,
		_activeDialog = nil :: DialogObject?,
		_dialogTransition = false,
		_cancelGesture = function() end,
        _onClosed = nil :: (() -> ())?,
	}, Window)

    if LoadingSettings then
        local Controller: LoadingScreen.LoadingObject? = nil
        Controller = LoadingScreen.new(gui, LoadingSettings, palette, function()
            if Controller then self:_finishLoading(Controller) end
        end, function() self:Close() end)
        self._loading = Controller

        -- Only the loading owner is guarded; no global modal lock is added.
        local function CheckOwner()
            if self:_isLoading() and not self:_hasLoadingOwner() then self:Close() end
        end
        table.insert(self._loadingConnections, gui:GetPropertyChangedSignal("Parent"):Connect(CheckOwner))
        table.insert(self._loadingConnections, root:GetPropertyChangedSignal("Parent"):Connect(CheckOwner))
        table.insert(self._loadingConnections, root.Destroying:Connect(function()
            if self:_isLoading() then self:Close() end
        end))
        table.insert(self._loadingConnections, root:GetPropertyChangedSignal("Visible"):Connect(function()
            if self:_isLoading() and root.Visible then root.Visible = false end
        end))
    end

    if HomeSettings then
        self._homeTab = HomeTab.new(navigation, HomeSettings)
    end
    self:SetIcon(config.Icon)
    if FloatingSettings.Enabled then self:_mountFloatingToggle() end

    local dragStart: Vector2? = nil
    local dragPosition: Vector2? = nil
    local dragging = false
    local resizing = false
    local resizeStart: Vector2? = nil
    local resizeSize: Vector2? = nil

    self._cancelGesture = function()
        dragging=false
        resizing=false
        dragStart=nil
        dragPosition=nil
        resizeStart=nil
        resizeSize=nil
        InteractionManager.Release(self)
    end
    local function CanGesture(): boolean
        return self:IsVisible() and not self.IsMaximized and not DialogOverlay._hasMountedModal()
            and (not resizing or not self.IsMinimized)
    end
    local Internal=self :: any
    function Internal:_beginWindowGesture(Kind: string,Pointer: any,Touch: boolean,Point: Vector2): boolean
        if Kind~="Drag" and Kind~="Resize" then return false end
        if not CanGesture() or (Kind=="Resize" and self.IsMinimized) then return false end
        if not InteractionManager.Claim(self,Pointer,Touch,self._cancelGesture,CanGesture) then return false end
        self:_finishGeometry()
        if Kind=="Drag" then
            dragging=true
            dragStart=Point
            dragPosition=Vector2.new(root.Position.X.Offset,root.Position.Y.Offset)
        else
            resizing=true
            resizeStart=Point
            resizeSize=Vector2.new(root.Size.X.Offset,root.Size.Y.Offset)
        end
        return true
    end
    function Internal:_moveWindowGesture(Pointer: any,MouseMovement: boolean,current: Vector2): boolean
        if not InteractionManager.MatchesMove(self,Pointer,MouseMovement) then return false end
        if dragging and dragStart and dragPosition then
            local delta=current-dragStart
            local nextPos=clampToViewport(dragPosition+delta,root.AbsoluteSize,self:_viewport())
            root.Position=UDim2.fromOffset(nextPos.X,nextPos.Y)
            if not self.IsMinimized then
                -- Moving an automatically fitted window changes its position,
                -- not the preferred size it will recover on a larger viewport.
                self._normalPosition=root.Position
                self._preferredNormalPosition=root.Position
            end
        elseif resizing and resizeStart and resizeSize then
            local delta=current-resizeStart
            local viewport=self:_viewport()
            -- Preserve the upper-left anchor unless it is outside the viewport.
            local position=Vector2.new(
                math.clamp(root.Position.X.Offset,0,math.max(0,viewport.X-1)),
                math.clamp(root.Position.Y.Offset,0,math.max(0,viewport.Y-1))
            )
            local available=viewport-position
            local maximum=self._maximumSize
            local minimum=self._minimumSize
            local nextWidth=ClampResizeAxis(resizeSize.X+delta.X,minimum.X,if maximum then maximum.X else nil,available.X)
            local nextHeight=ClampResizeAxis(resizeSize.Y+delta.Y,minimum.Y,if maximum then maximum.Y else nil,available.Y)
            root.Position=UDim2.fromOffset(position.X,position.Y)
            root.Size=UDim2.fromOffset(nextWidth,nextHeight)
            self:_rememberNormal()
        end
        return true
    end
    function Internal:_endWindowGesture(Pointer: any,MouseRelease: boolean): boolean
        if not InteractionManager.MatchesEnd(self,Pointer,MouseRelease) then return false end
        self:_cancelGesture()
        return true
    end
    function Internal:_isWindowGesturing(): boolean return InteractionManager.IsOwner(self) end
    local function Point(Input: InputObject): Vector2
        return if Input.UserInputType==Enum.UserInputType.Touch
            then Vector2.new(Input.Position.X,Input.Position.Y) else UserInputService:GetMouseLocation()
    end
    local function Begin(Kind: string,Input: InputObject)
        local T=Input.UserInputType
        if T==Enum.UserInputType.MouseButton1 or T==Enum.UserInputType.Touch then
            Internal:_beginWindowGesture(Kind,Input,T==Enum.UserInputType.Touch,Point(Input))
        end
    end
    self:_connect(header.InputBegan,function(Input)
        -- Header control presses must not become title-bar drags.
        local P=Point(Input)
        local C,S=controls.AbsolutePosition,controls.AbsoluteSize
        if P.X>=C.X and P.X<C.X+S.X and P.Y>=C.Y and P.Y<C.Y+S.Y then return end
        Begin("Drag",Input)
    end)
    self:_connect(grip.InputBegan,function(Input) Begin("Resize",Input) end)
    self:_connect(UserInputService.InputChanged,function(Input)
        if Input.UserInputType==Enum.UserInputType.MouseMovement or Input.UserInputType==Enum.UserInputType.Touch then
            Internal:_moveWindowGesture(Input,Input.UserInputType==Enum.UserInputType.MouseMovement,Point(Input))
        end
    end)
    self:_connect(UserInputService.InputEnded,function(Input)
        Internal:_endWindowGesture(Input,Input.UserInputType==Enum.UserInputType.MouseButton1)
    end)
	self:_connect(minimize.Activated, function()
		if self:_isModalLocked() then return end
		if self.IsMinimized then self:Restore() else self:Minimize() end
	end)
	self:_connect(maximize.Activated, function()
		if self:_isModalLocked() then return end
		if self.IsMaximized then self:Restore() else self:Maximize() end
	end)
	self:_connect(close.Activated, function()
		self:Hide()
	end)


	for _, button in self._controls do
		self:_connect(button.MouseEnter, function()
			if self.IsClosed then
				return
			end

			self._hovered[button] = true
			self:_updateControl(button, true)
		end)

		self:_connect(button.MouseLeave, function()
			if self.IsClosed then
				return
			end

			self._hovered[button] = false
			self:_updateControl(button, true)
		end)
	end


    if self._responsive then
        self:_connect(root:GetPropertyChangedSignal("Size"), function()
            self:_updateResponsiveLayout()
        end)
        self:_updateResponsiveLayout()
        self:_connect(workspace:GetPropertyChangedSignal("CurrentCamera"), function()
            self:_bindViewportCamera()
        end)
        self:_bindViewportCamera()
    end

    if self.IsClosed then return (self :: any) :: WindowObject end
    local Cleared = KeybindManager._applyReplacements(InitialConflicts)
    KeybindManager._registerWindow(self)
    if #Cleared > 0 then task.defer(KeybindManager._notifyReplacements, Cleared) end
	return (self :: any) :: WindowObject
end

return Window
