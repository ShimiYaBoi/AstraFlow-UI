--!nocheck
-- AstralFlow UI
-- Automatically generated. Do not edit.
-- Licensed under GPL-3.0

local __modules = {}
local __cache = {}
local __loading = {}

local function __require(name)
    if __cache[name] ~= nil then
        return __cache[name]
    end

    assert(not __loading[name],
        "Circular dependency: " .. name)

    local loader = __modules[name]
    assert(loader,
        "Missing module: " .. name)

    __loading[name] = true
    local result = loader()
    __loading[name] = nil

    assert(result ~= nil,
        "Module returned nil: " .. name)

    __cache[name] = result
    return result
end

-- Module: Core/Navigation
__modules["Core/Navigation"] = function()
    
    -- AstralFlow UI | Core/Navigation.lua
    
    local UI = __require("Utilities/Instance")
    local Animation = __require("Utilities/Tween")
    local Theme = __require("Core/Theme")
    local Tab = __require("Core/Tab")
    
    local Navigation = {}
    Navigation.__index = Navigation
    
    export type TabConfig = Tab.Config
    export type TabObject = Tab.TabObject
    
    export type NavigationObject = typeof(setmetatable({} :: {
        Container: ScrollingFrame,
    
        _content: Frame,
        _palette: Theme.Palette,
        _tabs: { TabObject },
        _activeTab: TabObject?,
        _connections: { RBXScriptConnection },
        _destroyed: boolean,
    }, Navigation))
    
    function Navigation.new(
        Sidebar: Frame,
        Content: Frame,
        Palette: Theme.Palette
    ): NavigationObject
    
        local Container = UI.Create("ScrollingFrame", {
            Name = "TabContainer",
    
            Position = UDim2.fromOffset(8, 12),
            Size = UDim2.new(1, -16, 1, -24),
    
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
    
            CanvasSize = UDim2.fromOffset(0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollingDirection = Enum.ScrollingDirection.Y,
    
            ScrollBarThickness = 2,
            ScrollBarImageColor3 = Palette.Accent,
            ClipsDescendants = true,
        }, Sidebar) :: ScrollingFrame
    
        UI.Padding(Container, 2, 4, 2, 2)
    
        UI.List(Container, {
            Padding = UDim.new(0, 5),
            SortOrder = Enum.SortOrder.LayoutOrder,
        })
    
        local Self = setmetatable({
            Container = Container,
    
            _content = Content,
            _palette = Palette,
            _tabs = {} :: { TabObject },
            _activeTab = nil :: TabObject?,
            _connections = {} :: { RBXScriptConnection },
            _destroyed = false,
        }, Navigation)
    
        return Self
    end
    
    function Navigation:CreateTab(
        Config: TabConfig
    ): TabObject
    
        assert(
            not self._destroyed,
            "[AstralFlow] Navigation has been destroyed"
        )
    
        assert(
            type(Config) == "table"
                and type(Config.Name) == "string"
                and #Config.Name > 0,
            "[AstralFlow] Tab requires a valid name"
        )
    
        assert(
            self:GetTab(Config.Name) == nil,
            "[AstralFlow] Tab already exists: " .. Config.Name
        )
    
        local Object = Tab.new(
            Config,
            self.Container,
            self._content,
            self._palette,
            #self._tabs + 1
        )
    
        table.insert(self._tabs, Object)
    
        table.insert(
            self._connections,
            Object.Button.Activated:Connect(function()
                self:SelectTab(Object)
            end)
        )
    
        if self._activeTab == nil then
            self:SelectTab(Object)
        end
    
        return Object
    end
    
    function Navigation:GetTab(Name: string): TabObject?
        for _, Object in self._tabs do
            if Object.Name == Name then
                return Object
            end
        end
    
        return nil
    end
    
    function Navigation:GetTabs(): { TabObject }
        return table.clone(self._tabs)
    end
    
    function Navigation:GetActiveTab(): TabObject?
        return self._activeTab
    end
    
    function Navigation:SelectTab(Target: string | TabObject)
        if self._destroyed then return end
    
        local Object: TabObject?
    
        if type(Target) == "string" then
            Object = self:GetTab(Target)
        else
            Object = Target
        end
    
        assert(
            Object ~= nil
                and table.find(self._tabs, Object) ~= nil,
            "[AstralFlow] Invalid tab for this window"
        )
    
        if self._activeTab == Object then
            return
        end
    
        for _, Current in self._tabs do
            Current:_setSelected(
                Current == Object,
                self._palette
            )
        end
    
        self._activeTab = Object
    end
    
    function Navigation:SetPalette(Palette: Theme.Palette)
        if self._destroyed then return end
    
        self._palette = Palette
    
        Animation.Play(self.Container, {
            ScrollBarImageColor3 = Palette.Accent,
        }, "Normal")
    
        for _, Object in self._tabs do
            Object:_applyTheme(Palette)
        end
    end
    
    function Navigation:Destroy()
        if self._destroyed then return end
    
        self._destroyed = true
    
        for _, Connection in self._connections do
            Connection:Disconnect()
        end
    
        table.clear(self._connections)
    
        for _, Object in self._tabs do
            Object:Destroy()
        end
    
        table.clear(self._tabs)
        self._activeTab = nil
    
        Animation.Cancel(self.Container)
        self.Container:Destroy()
    end
    
    return Navigation
end

-- Module: Core/Tab
__modules["Core/Tab"] = function()
    
    -- AstralFlow UI | Core/Tab.lua
    
    local UI = __require("Utilities/Instance")
    local Animation = __require("Utilities/Tween")
    local Theme = __require("Core/Theme")
    local Icons = __require("Utilities/Icons")
    
    local Tab = {}
    Tab.__index = Tab
    
    export type Config = {
        Name: string,
        Icon: string?,
    }
    
    export type TabObject = typeof(setmetatable({} :: {
        Name: string,
        Icon: string?,
        Button: TextButton,
        Page: Frame,
        IsSelected: boolean,
    
        _label: TextLabel,
        _icon: ImageLabel,
        _indicator: Frame,
        _hovered: boolean,
        _destroyed: boolean,
        _palette: Theme.Palette,
        _connections: { RBXScriptConnection },
    }, Tab))
    
    local function ResolveIcon(Icon: string?): string
        if not Icon or Icon == "" then
            return ""
        end
    
        if string.match(Icon, "^%d+$") then
            return "rbxassetid://" .. Icon
        end
    
        if string.match(Icon, "^rbxassetid://%d+$")
            or string.match(Icon, "^rbxasset://") then
            return Icon
        end
    
        return ""
    end
    
    function Tab.new(
        Config: Config,
        Sidebar: Instance,
        Content: Instance,
        Palette: Theme.Palette,
        Order: number
    ): TabObject
    
        assert(
            type(Config.Name) == "string"
                and #Config.Name > 0,
            "[AstralFlow] Tab requires a valid name"
        )
    
        local Image = Icons.Get(Config.Icon) or ""
        local HasIcon = Image ~= ""
    
        local Button = UI.Create("TextButton", {
            Name = Config.Name .. "Tab",
            LayoutOrder = Order,
    
            Size = UDim2.new(1, 0, 0, 38),
            BackgroundColor3 = Palette.Hover,
            BackgroundTransparency = 1,
    
            Text = "",
            AutoButtonColor = false,
            BorderSizePixel = 0,
        }, Sidebar) :: TextButton
    
        UI.Corner(Button, 7)
    
        local Indicator = UI.Create("Frame", {
            Name = "ActiveIndicator",
    
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 3, 0.5, 0),
            Size = UDim2.fromOffset(3, 0),
    
            BackgroundColor3 = Palette.Accent,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
        }, Button) :: Frame
    
        UI.Corner(Indicator, 2)
    
        local Icon = UI.Create("ImageLabel", {
            Name = "Icon",
    
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 14, 0.5, 0),
            Size = UDim2.fromOffset(18, 18),
    
            BackgroundTransparency = 1,
            Image = Image,
            ImageColor3 = Palette.Muted,
            ScaleType = Enum.ScaleType.Fit,
            Visible = HasIcon,
        }, Button) :: ImageLabel
    
        local TextOffset = if HasIcon then 42 else 15
    
        local Label = UI.Create("TextLabel", {
            Name = "Label",
    
            Position = UDim2.fromOffset(TextOffset, 0),
            Size = UDim2.new(1, -TextOffset - 8, 1, 0),
    
            BackgroundTransparency = 1,
            Text = Config.Name,
            TextColor3 = Palette.Muted,
            TextSize = 13,
    
            Font = Enum.Font.GothamMedium,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, Button) :: TextLabel
    
        local Page = UI.Create("Frame", {
            Name = Config.Name .. "Page",
    
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ClipsDescendants = true,
            Visible = false,
        }, Content) :: Frame
    
        local Self = setmetatable({
            Name = Config.Name,
            Icon = Config.Icon,
    
            Button = Button,
            Page = Page,
            IsSelected = false,
    
            _label = Label,
            _icon = Icon,
            _indicator = Indicator,
            _hovered = false,
            _destroyed = false,
            _palette = Palette,
            _connections = {} :: { RBXScriptConnection },
        }, Tab)
    
        table.insert(
            Self._connections,
            Button.MouseEnter:Connect(function()
                if Self._destroyed then return end
    
                Self._hovered = true
                Self:_updateVisual(true)
            end)
        )
    
        table.insert(
            Self._connections,
            Button.MouseLeave:Connect(function()
                if Self._destroyed then return end
    
                Self._hovered = false
                Self:_updateVisual(true)
            end)
        )
    
        Self:_updateVisual(false)
    
        return Self
    end
    
    function Tab:_updateVisual(Animated: boolean)
        if self._destroyed then return end
    
        local Palette = self._palette
        local Selected = self.IsSelected
        local Hovered = self._hovered
    
        local BackgroundColor = if Selected
            then Palette.Hover:Lerp(Palette.Accent, 0.08)
            else Palette.Hover
    
        local BackgroundTransparency = if Selected
            then 0
            elseif Hovered then 0.35
            else 1
    
        local TextColor = if Selected or Hovered
            then Palette.Text
            else Palette.Muted
    
        local IconColor = if Selected
            then Palette.Accent
            elseif Hovered then Palette.Text
            else Palette.Muted
    
        local function Apply(
            Object: Instance,
            Properties: Animation.Properties
        )
            if Animated then
                Animation.Play(Object, Properties, "Fast")
            else
                Animation.Cancel(Object)
    
                for Property, Value in pairs(Properties) do
                    (Object :: any)[Property] = Value
                end
            end
        end
    
        Apply(self.Button, {
            BackgroundColor3 = BackgroundColor,
            BackgroundTransparency = BackgroundTransparency,
        })
    
        Apply(self._label, {
            TextColor3 = TextColor,
        })
    
        Apply(self._icon, {
            ImageColor3 = IconColor,
        })
    
        Apply(self._indicator, {
            BackgroundColor3 = Palette.Accent,
            BackgroundTransparency = if Selected then 0 else 1,
            Size = UDim2.fromOffset(
                3,
                if Selected then 20 else 0
            ),
        })
    end
    
    function Tab:_applyTheme(Palette: Theme.Palette)
        self._palette = Palette
        self:_updateVisual(true)
    end
    
    function Tab:_setSelected(
        Selected: boolean,
        Palette: Theme.Palette
    )
        if self._destroyed then return end
    
        self.IsSelected = Selected
        self.Page.Visible = Selected
        self._palette = Palette
    
        self:_updateVisual(true)
    end
    
    function Tab:Destroy()
        if self._destroyed then return end
    
        self._destroyed = true
        self.IsSelected = false
    
        for _, Connection in self._connections do
            Connection:Disconnect()
        end
    
        table.clear(self._connections)
    
        Animation.Cancel(self.Button)
        Animation.Cancel(self._label)
        Animation.Cancel(self._icon)
        Animation.Cancel(self._indicator)
    
        self.Button:Destroy()
        self.Page:Destroy()
    end
    
    return Tab
end

-- Module: Core/Theme
__modules["Core/Theme"] = function()
    
    -- AstralFlow UI | Core/Theme.lua
    
    local Dark = __require("Themes/Dark")
    local Light = __require("Themes/Light")
    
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
end

-- Module: Core/Window
__modules["Core/Window"] = function()
    
    -- AstralFlow UI | Core/Window.lua
    -- A Studio-compatible, self-contained window shell.
    -- Navigation, components, and theme controllers are integrated in later milestones.
    
    local UserInputService = game:GetService("UserInputService")
    
    local Animation = __require("Utilities/Tween")
    local UI = __require("Utilities/Instance")
    local Theme = __require("Core/Theme")
    local Navigation = __require("Core/Navigation")
    
    local Window = {}
    Window.__index = Window
    
    export type Config = {
    	Title: string?,
    	Subtitle: string?,
    	Parent: Instance?,
    	Size: Vector2?,
    	MinSize: Vector2?,
    	Accent: Color3?,
    	Theme: string?,
    }
    
    export type TabConfig = Navigation.TabConfig
    
    type TabObject = Navigation.TabObject
    type NavigationObject = Navigation.NavigationObject
    
    type WindowObject = typeof(setmetatable({} :: {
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
    	_minimumSize: Vector2,
    	_maximumSize: Vector2,
    	_collapsedHeight: number,
    	_resizeHandle: TextButton,
    	_minimizeButton: TextButton,
    	_maximizeButton: TextButton,
    	_titleBar: Frame,
    	_title: TextLabel,
    	_subtitle: TextLabel,
    	_themeName: string,
    	_palette: Theme.Palette,
    	_accentOverride: Color3?,
    
    	_rootStroke: UIStroke,
    	_headerBottom: Frame,
    	_separator: Frame,
    
    	_controls: { TextButton },
    	_hovered: { [TextButton]: boolean },
    	_body: Frame,
    	_navigation: NavigationObject,
    }, Window))
    
    local HEADER_HEIGHT = 54
    local DEFAULT_SIZE = Vector2.new(680, 440)
    local DEFAULT_MIN = Vector2.new(430, 300)
    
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
    
    function Window:_connect(signal: RBXScriptSignal, fn: (...any) -> ())
    	table.insert(self._connections, signal:Connect(fn))
    end
    
    function Window:_tween(instance: Instance, properties: { [string]: any })
    	return Animation.Play(instance, properties, "Normal")
    end
    
    function Window:_viewport(): Vector2
    	local camera = workspace.CurrentCamera
    	if camera then
    		return camera.ViewportSize
    	end
    	return Vector2.new(1280, 720)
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
    	end
    end
    
    function Window:CreateTab(Config: TabConfig): TabObject
        assert(
            not self.IsClosed,
            "[AstralFlow] Cannot create a tab in a closed window"
        )
    
        return self._navigation:CreateTab(Config)
    end
    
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
    
    function Window:SetTitle(title: string)
    	assert(type(title) == "string", "Window:SetTitle expects a string")
    	if not self.IsClosed then
    		self._title.Text = title
    	end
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
    end
    
    function Window:SetTheme(name: string)
    	if self.IsClosed then
    		return
    	end
    
    	local palette = Theme.Resolve(
    		name,
    		self._accentOverride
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
    
    	self._accentOverride = accent
    	self._palette.Accent = accent
    
    	self:_applyTheme()
    end
    
    function Window:ResetAccent()
    	if self.IsClosed then
    		return
    	end
    
    	self._accentOverride = nil
    	self._palette = Theme.Get(self._themeName)
    
    	self:_applyTheme()
    end
    
    
    function Window:Minimize()
    	if self.IsClosed or self.IsMinimized then
    		return
    	end
    	if self.IsMaximized then
    		self:Restore()
    	end
    	self:_rememberNormal()
    	self.IsMinimized = true
    	self._body.Visible = false
    	self._resizeHandle.Visible = false
    	self._minimizeButton.Text = "+"
    	self:_tween(self.Root, { Size = UDim2.fromOffset(self.Root.AbsoluteSize.X, self._collapsedHeight) })
    end
    
    function Window:Maximize()
    	if self.IsClosed or self.IsMaximized then
    		return
    	end
    	if self.IsMinimized then
    		self:Restore()
    	end
    	self:_rememberNormal()
    	self.IsMaximized = true
    	self._maximizeButton.Text = "❐"
    	self._resizeHandle.Visible = false
    	local viewport = self:_viewport()
    	self:_tween(self.Root, {
    		Position = UDim2.fromOffset(12, 12),
    		Size = UDim2.fromOffset(math.max(200, viewport.X - 24), math.max(HEADER_HEIGHT + 40, viewport.Y - 24)),
    	})
    end
    
    function Window:Restore()
    	if self.IsClosed or (not self.IsMinimized and not self.IsMaximized) then
    		return
    	end
    	self.IsMinimized = false
    	self.IsMaximized = false
    	self._body.Visible = true
    	self._resizeHandle.Visible = true
    	self._minimizeButton.Text = "−"
    	self._maximizeButton.Text = "□"
    	self:_tween(self.Root, { Position = self._normalPosition, Size = self._normalSize })
    end
    
    function Window:Close()
        if self.IsClosed then
            return
        end
    
        self.IsClosed = true
    
        for _, connection in self._connections do
            connection:Disconnect()
        end
    
        table.clear(self._connections)
    
        local Success, Error = pcall(function()
            self._navigation:Destroy()
        end)
    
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
    
        self.Gui:Destroy()
    end
    
    Window.Destroy = Window.Close
    
    function Window.new(config: Config): WindowObject
    	config = config or {}
    	local themeName = config.Theme or "Dark"
    	local palette = Theme.Resolve(themeName, config.Accent)
    	local requestedParent = config.Parent
    	if requestedParent == nil then
    		requestedParent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    	end
    	assert(requestedParent:IsA("PlayerGui") or requestedParent:IsA("CoreGui"), "Window Parent must be PlayerGui or CoreGui")
    	local minimum = config.MinSize or DEFAULT_MIN
    	local size = config.Size or DEFAULT_SIZE
    	size = Vector2.new(math.max(minimum.X, size.X), math.max(minimum.Y, size.Y))
    	local viewport = if workspace.CurrentCamera then workspace.CurrentCamera.ViewportSize else Vector2.new(1280, 720)
    	local centered = clampToViewport((viewport - size) / 2, size, viewport)
    	local gui = make("ScreenGui", {
    		Name = "AstralFlowUI",
    		ResetOnSpawn = false,
    		IgnoreGuiInset = true,
    		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    		DisplayOrder = 100,
    	}, requestedParent) :: ScreenGui
    	local root = make("Frame", {
    		Name = "Window",
    		AnchorPoint = Vector2.zero,
    		Position = UDim2.fromOffset(centered.X, centered.Y),
    		Size = UDim2.fromOffset(size.X, size.Y),
    		BackgroundColor3 = palette.Background,
    		BorderSizePixel = 0,
    		ClipsDescendants = true,
    	}, gui) :: Frame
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
    		_minimumSize = minimum,
    		_maximumSize = size,
    		_collapsedHeight = HEADER_HEIGHT,
    		_resizeHandle = grip,
    		_minimizeButton = minimize,
    		_maximizeButton = maximize,
    		_titleBar = header,
    		_title = title,
    		_subtitle = subtitle,
    		_themeName = themeName,
    		_palette = palette,
    		_accentOverride = config.Accent,
    
    		_rootStroke = rootStroke,
    		_headerBottom = headerBottom,
    		_separator = separator,
    
    		_controls = { minimize, maximize, close },
    		_hovered = {} :: { [TextButton]: boolean },
    		_body = body,
    		_navigation = navigation,
    	}, Window)
    
    	local dragStart: Vector2? = nil
    	local dragPosition: Vector2? = nil
    	local dragging = false
    	local resizing = false
    	local resizeStart: Vector2? = nil
    	local resizeSize: Vector2? = nil
    
    	self:_connect(header.InputBegan, function(input: InputObject)
    		if self.IsClosed or self.IsMaximized then return end
    		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
    			dragging = true
    
    			dragStart = if input.UserInputType == Enum.UserInputType.Touch
    				then Vector2.new(input.Position.X, input.Position.Y)
    				else UserInputService:GetMouseLocation()
    
    			dragPosition = Vector2.new(
    				root.Position.X.Offset,
    				root.Position.Y.Offset
    			)
    		end
    	end)
    
    	self:_connect(grip.InputBegan, function(input: InputObject)
    		if self.IsClosed or self.IsMinimized or self.IsMaximized then
    			return
    		end
    
    		if input.UserInputType == Enum.UserInputType.MouseButton1
    			or input.UserInputType == Enum.UserInputType.Touch then
    
    			resizing = true
    
    			resizeStart = if input.UserInputType == Enum.UserInputType.Touch
    				then Vector2.new(input.Position.X, input.Position.Y)
    				else UserInputService:GetMouseLocation()
    
    			resizeSize = root.AbsoluteSize
    		end
    	end)
    
    	self:_connect(UserInputService.InputChanged, function(input: InputObject)
    		if self.IsClosed then return end
    		if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
    		local current = if input.UserInputType == Enum.UserInputType.Touch
    			then Vector2.new(input.Position.X, input.Position.Y)
    			else UserInputService:GetMouseLocation()
    		if dragging and dragStart and dragPosition then
    			local delta = current - Vector2.new(dragStart.X, dragStart.Y)
    			local nextPos = clampToViewport(dragPosition + delta, root.AbsoluteSize, self:_viewport())
    			root.Position = UDim2.fromOffset(nextPos.X, nextPos.Y)
    			self:_rememberNormal()
    		elseif resizing and resizeStart and resizeSize then
    			local delta = current - Vector2.new(resizeStart.X, resizeStart.Y)
    			local viewportNow = self:_viewport()
    			local rootPosition = Vector2.new(
    				root.Position.X.Offset,
    				root.Position.Y.Offset
    			)
    
    			local maxSize = viewportNow - rootPosition
    			local nextWidth = math.clamp(resizeSize.X + delta.X, math.min(minimum.X, maxSize.X), math.max(minimum.X, maxSize.X))
    			local nextHeight = math.clamp(resizeSize.Y + delta.Y, math.min(minimum.Y, maxSize.Y), math.max(minimum.Y, maxSize.Y))
    			root.Size = UDim2.fromOffset(nextWidth, nextHeight)
    			self:_rememberNormal()
    		end
    	end)
    	self:_connect(UserInputService.InputEnded, function(input: InputObject)
    		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
    			dragging = false
    			resizing = false
    			dragStart = nil
    			resizeStart = nil
    		end
    	end)
    	self:_connect(minimize.MouseButton1Click, function()
    		if self.IsMinimized then self:Restore() else self:Minimize() end
    	end)
    	self:_connect(maximize.MouseButton1Click, function()
    		if self.IsMaximized then self:Restore() else self:Maximize() end
    	end)
    	self:_connect(close.MouseButton1Click, function()
    		self:Close()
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
    
    
    	return (self :: any) :: WindowObject
    end
    
    return Window
end

-- Module: Themes/Dark
__modules["Themes/Dark"] = function()
    
    -- AstralFlow UI | Themes/Dark.lua
    
    return table.freeze({
        Background = Color3.fromRGB(17, 16, 25),
        Surface = Color3.fromRGB(23, 22, 34),
        Header = Color3.fromRGB(27, 25, 40),
    
        Border = Color3.fromRGB(56, 51, 78),
    
        Text = Color3.fromRGB(242, 240, 250),
        Muted = Color3.fromRGB(156, 150, 177),
    
        Accent = Color3.fromRGB(151, 105, 255),
        Hover = Color3.fromRGB(50, 45, 72),
    
        Input = Color3.fromRGB(31, 29, 45),
        AccentText = Color3.fromRGB(255, 255, 255),
    
        Success = Color3.fromRGB(46, 204, 113),
        Warning = Color3.fromRGB(241, 196, 15),
        Error = Color3.fromRGB(231, 76, 60),
    })
end

-- Module: Themes/Light
__modules["Themes/Light"] = function()
    
    -- AstralFlow UI | Themes/Light.lua
    
    return table.freeze({
        Background = Color3.fromRGB(245, 244, 250),
        Surface = Color3.fromRGB(237, 234, 245),
        Header = Color3.fromRGB(255, 255, 255),
    
        Border = Color3.fromRGB(220, 216, 232),
    
        Text = Color3.fromRGB(36, 33, 51),
        Muted = Color3.fromRGB(119, 113, 135),
    
        Accent = Color3.fromRGB(151, 105, 255),
        Hover = Color3.fromRGB(225, 218, 243),
    
        Input = Color3.fromRGB(232, 228, 242),
        AccentText = Color3.fromRGB(255, 255, 255),
    
        Success = Color3.fromRGB(39, 174, 96),
        Warning = Color3.fromRGB(211, 154, 0),
        Error = Color3.fromRGB(192, 57, 43),
    })
end

-- Module: Utilities/Icons
__modules["Utilities/Icons"] = function()
    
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
end

-- Module: Utilities/Instance
__modules["Utilities/Instance"] = function()
    
    -- AstralFlow UI | Utilities/Instance.lua
    
    local UI = {}
    
    export type Properties = {
    	[string]: any
    }
    
    function UI.Create(
    	ClassName: string,
    	Properties: Properties?,
    	Parent: Instance?
    ): Instance
    
    	local Object = Instance.new(ClassName)
    	local Props = Properties or {}
    
    	local Success, Error = pcall(function()
    		for Property, Value in pairs(Props) do
    			if Property ~= "Parent" then
    				(Object :: any)[Property] = Value
    			end
    		end
    
    		Object.Parent = Parent or Props.Parent
    	end)
    
    	if not Success then
    		Object:Destroy()
    
    		error(
    			string.format(
    				"[AstralFlow] Failed to create %s: %s",
    				ClassName,
    				tostring(Error)
    			),
    			2
    		)
    	end
    
    	return Object
    end
    
    function UI.Corner(
    	Parent: Instance,
    	Radius: number?
    ): UICorner
    
    	return UI.Create("UICorner", {
    		CornerRadius = UDim.new(0, Radius or 8),
    	}, Parent) :: UICorner
    end
    
    function UI.Stroke(
    	Parent: Instance,
    	Color: Color3,
    	Thickness: number?,
    	Transparency: number?
    ): UIStroke
    
    	return UI.Create("UIStroke", {
    		Color = Color,
    		Thickness = Thickness or 1,
    		Transparency = Transparency or 0,
    		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    	}, Parent) :: UIStroke
    end
    
    function UI.Padding(
    	Parent: Instance,
    	Left: number?,
    	Right: number?,
    	Top: number?,
    	Bottom: number?
    ): UIPadding
    
    	return UI.Create("UIPadding", {
    		PaddingLeft = UDim.new(0, Left or 0),
    		PaddingRight = UDim.new(0, Right or 0),
    		PaddingTop = UDim.new(0, Top or 0),
    		PaddingBottom = UDim.new(0, Bottom or 0),
    	}, Parent) :: UIPadding
    end
    
    function UI.List(
    	Parent: Instance,
    	Properties: Properties?
    ): UIListLayout
    
    	local Props: Properties = {
    		FillDirection = Enum.FillDirection.Vertical,
    		SortOrder = Enum.SortOrder.LayoutOrder,
    		Padding = UDim.new(0, 6),
    	}
    
    	for Property, Value in pairs(Properties or {}) do
    		Props[Property] = Value
    	end
    
    	return UI.Create(
    		"UIListLayout",
    		Props,
    		Parent
    	) :: UIListLayout
    end
    
    return UI
end

-- Module: Utilities/Tween
__modules["Utilities/Tween"] = function()
    
    -- AstralFlow UI | Utilities/Tween.lua
    
    local TweenService = game:GetService("TweenService")
    
    local Animation = {}
    
    export type Properties = {
        [string]: any
    }
    
    export type Preset = "Fast" | "Normal" | "Slow" | "Spring"
    
    Animation.Presets = table.freeze({
        Fast = TweenInfo.new(
            0.12,
            Enum.EasingStyle.Quad,
            Enum.EasingDirection.Out
        ),
    
        Normal = TweenInfo.new(
            0.2,
            Enum.EasingStyle.Quart,
            Enum.EasingDirection.Out
        ),
    
        Slow = TweenInfo.new(
            0.35,
            Enum.EasingStyle.Quart,
            Enum.EasingDirection.Out
        ),
    
        Spring = TweenInfo.new(
            0.4,
            Enum.EasingStyle.Back,
            Enum.EasingDirection.Out
        ),
    })
    
    type TweenRecord = {
        Tween: Tween,
        Properties: Properties,
        Connection: RBXScriptConnection?,
    }
    
    type InstanceRecord = {
        Tweens: { TweenRecord },
        Connection: RBXScriptConnection?,
    }
    
    local Active: { [Instance]: InstanceRecord } = {}
    
    local function Cleanup(
        Object: Instance,
        Record: TweenRecord
    )
        local State = Active[Object]
    
        if Record.Connection then
            Record.Connection:Disconnect()
            Record.Connection = nil
        end
    
        if State then
            local Index = table.find(State.Tweens, Record)
    
            if Index then
                table.remove(State.Tweens, Index)
            end
    
            if #State.Tweens == 0 then
                if State.Connection then
                    State.Connection:Disconnect()
                end
    
                Active[Object] = nil
            end
        end
    
        Record.Tween:Destroy()
    end
    
    local function CancelRecord(
        Object: Instance,
        Record: TweenRecord
    )
        if Record.Connection then
            Record.Connection:Disconnect()
            Record.Connection = nil
        end
    
        Record.Tween:Cancel()
        Cleanup(Object, Record)
    end
    
    function Animation.Cancel(Object: Instance)
        local State = Active[Object]
    
        if not State then
            return
        end
    
        for _, Record in table.clone(State.Tweens) do
            CancelRecord(Object, Record)
        end
    end
    
    function Animation.Play(
        Object: Instance,
        Properties: Properties,
        Settings: (Preset | TweenInfo)?
    ): Tween
    
        local Info: TweenInfo
    
        if typeof(Settings) == "TweenInfo" then
            Info = Settings
        elseif type(Settings) == "string" then
            Info = Animation.Presets[Settings]
    
            assert(Info, "[AstralFlow] Invalid animation preset")
        else
            Info = Animation.Presets.Normal
        end
    
        local Goals = table.clone(Properties)
        local Tween = TweenService:Create(Object, Info, Goals)
    
        local State = Active[Object]
    
        -- Cancel animations that modify the same properties.
        if State then
            for _, Record in table.clone(State.Tweens) do
                for Property in pairs(Goals) do
                    if Record.Properties[Property] ~= nil then
                        CancelRecord(Object, Record)
                        break
                    end
                end
            end
        end
    
        State = Active[Object]
    
        if not State then
            State = {
                Tweens = {},
                Connection = nil,
            }
    
            Active[Object] = State
    
            State.Connection = Object.Destroying:Connect(function()
                Animation.Cancel(Object)
            end)
        end
    
        local Record: TweenRecord = {
            Tween = Tween,
            Properties = Goals,
            Connection = nil,
        }
    
        table.insert(State.Tweens, Record)
    
        Record.Connection = Tween.Completed:Connect(function()
            Cleanup(Object, Record)
        end)
    
        Tween:Play()
    
        return Tween
    end
    
    function Animation.IsAnimating(Object: Instance): boolean
        local State = Active[Object]
    
        return State ~= nil and #State.Tweens > 0
    end
    
    return Animation
end

-- Module: init
__modules["init"] = function()
    
    -- AstralFlow UI | init.lua
    -- Public library entry point.
    
    local Window = __require("Core/Window")
    local Theme = __require("Core/Theme")
    local Icons = __require("Utilities/Icons")
    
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
    
    function Library:GetIcon(Name: string): string?
        return Icons.Get(Name)
    end
    
    function Library:GetIcons(): { string }
        return Icons.GetNames()
    end
    
    function Library:HasIcon(Name: string): boolean
        return Icons.Exists(Name)
    end
    
    return Library
end

return __require("init")
