--!strict
-- AstralFlow UI | Core/FloatingToggle.lua
-- Per-window floating toggle, exclusive pointer ownership and safe geometry.

local UserInputService = game:GetService("UserInputService")

local UI = require(script.Parent.Parent.Utilities.Instance)
local Icons = require(script.Parent.Parent.Utilities.Icons)
local Theme = require(script.Parent.Theme)
local InteractionManager = require(script.Parent.InteractionManager)
local LayoutManager = require(script.Parent.FloatingToggleManager)

local FloatingToggle = {}
FloatingToggle.__index = FloatingToggle

export type Options = {
    Enabled: boolean?,
    Text: string?,
    Icon: string?,
    Draggable: boolean?,
}

export type Config = boolean | Options
export type Settings = {
    Enabled: boolean,
    Text: string,
    Icon: string,
    Draggable: boolean,
}

export type FloatingToggleObject = typeof(setmetatable({} :: {
    Root: TextButton,
    _label: TextLabel,
    _hitbox: TextButton,
    _icon: ImageLabel,
    _badge: Frame,
    _stroke: UIStroke,
    _settings: Settings,
    _palette: Theme.Palette,
    _destroyed: boolean,
    _onDestroyed: (() -> ())?,
    _host: ScreenGui,
    _ownerRoot: GuiObject?,
    _connections: {RBXScriptConnection},
    _onToggle: () -> (),
    _canToggle: () -> boolean,
    _preferredPosition: Vector2?,
    _autoPosition: Vector2?,
    _lastViewport: Vector2?,
    _gestureStart: Vector2?,
    _gestureOrigin: Vector2?,
    _dragged: boolean,
    _inputOffset: Vector2?,
}, FloatingToggle))

local DEFAULT_ICON = "layout-grid"
local DEFAULT_TEXT = "AstralFlow UI"
local WIDTH, HEIGHT, MARGIN, THRESHOLD = 132, 44, 12, 8

-- InputObject.Position and GuiBase2d.AbsolutePosition share the GUI inset
-- coordinate space. Do not mix them with GetMouseLocation's raw screen space.
local function Point(Input: InputObject): Vector2
    return Vector2.new(Input.Position.X, Input.Position.Y)
end

local function NonBlank(Value: any): boolean
    return type(Value) == "string" and string.find(Value, "%S") ~= nil
end

-- Resolve before creating any GUI or mutating window/keybind registries.
-- nil inherits the current touch capability; an explicit options table opts in.
function FloatingToggle.ResolveConfig(
    Config: Config?,
    TouchEnabled: boolean,
    WindowTitle: string?,
    WindowIcon: string?
): Settings
    assert(Config == nil or type(Config) == "boolean" or type(Config) == "table",
        "[AstralFlow] FloatingToggle requires a boolean or options table")
    local Options: Options = if type(Config) == "table" then Config else {}
    assert(Options.Enabled == nil or type(Options.Enabled) == "boolean",
        "[AstralFlow] FloatingToggle Enabled must be a boolean")
    assert(Options.Draggable == nil or type(Options.Draggable) == "boolean",
        "[AstralFlow] FloatingToggle Draggable must be a boolean")
    assert(Options.Text == nil or NonBlank(Options.Text),
        "[AstralFlow] FloatingToggle Text must be a non-blank string")
    assert(Options.Icon == nil or type(Options.Icon) == "string",
        "[AstralFlow] FloatingToggle Icon must be a string")

    local Enabled = if Config == nil then TouchEnabled
        elseif type(Config) == "boolean" then Config
        else Options.Enabled ~= false
    local Text = Options.Text or (if NonBlank(WindowTitle) then WindowTitle :: string else DEFAULT_TEXT)
    local Icon = Options.Icon or WindowIcon or DEFAULT_ICON
    if not Icons.Get(Icon) then Icon = DEFAULT_ICON end
    return {
        Enabled = Enabled,
        Text = Text,
        Icon = Icon,
        Draggable = Options.Draggable ~= false,
    }
end

function FloatingToggle.new(Parent: ScreenGui, Settings: Settings, Palette: Theme.Palette,
    OnToggle: () -> (), CanToggle: () -> boolean, PreferredPosition: Vector2?, OwnerRoot: GuiObject?): FloatingToggleObject
    local Root = UI.Create("TextButton", {
        Name = "FloatingToggle",
        AnchorPoint = Vector2.new(1, .5),
        Position = UDim2.new(1, -12, .5, 0),
        Size = UDim2.fromOffset(132, 44),
        BackgroundColor3 = Palette.Surface,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "",
        Active = true,
        Interactable = true,
        Selectable = false,
        -- Keep this whole sibling subtree below the owning window.
        ZIndex = 1,
        ClipsDescendants = true,
    }, Parent) :: TextButton
    UI.Corner(Root, 22)
    local Stroke = UI.Stroke(Root, Palette.Accent, 1, .2)

    local Badge = UI.Create("Frame", {
        Name = "IconBadge",
        AnchorPoint = Vector2.new(0, .5),
        Position = UDim2.new(0, 8, .5, 0),
        Size = UDim2.fromOffset(28, 28),
        BorderSizePixel = 0,
        Active = false,
        ZIndex = 2,
    }, Root) :: Frame
    UI.Corner(Badge, 14)

    local Data = Icons.Get(Settings.Icon)
    local Icon = UI.Create("ImageLabel", {
        Name = "Icon",
        AnchorPoint = Vector2.new(.5, .5),
        Position = UDim2.fromScale(.5, .5),
        Size = UDim2.fromOffset(17, 17),
        BackgroundTransparency = 1,
        Image = if Data then Data.Image else "",
        ImageRectSize = if Data then Data.ImageRectSize else Vector2.zero,
        ImageRectOffset = if Data then Data.ImageRectOffset else Vector2.zero,
        Visible = Data ~= nil,
        ScaleType = Enum.ScaleType.Fit,
        Active = false,
        ZIndex = 3,
    }, Badge) :: ImageLabel

    local Label = UI.Create("TextLabel", {
        Name = "Label",
        Position = UDim2.fromOffset(44, 0),
        Size = UDim2.new(1, -52, 1, 0),
        BackgroundTransparency = 1,
        Text = Settings.Text,
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Active = false,
        ZIndex = 2,
    }, Root) :: TextLabel

    -- Put a dedicated transparent target above every decorative child.
    -- Input arrives on the same GuiButton regardless of which part was pressed.
    local Hitbox = UI.Create("TextButton", {
        Name = "Hitbox",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        Active = true,
        Interactable = true,
        Selectable = false,
        ZIndex = 4,
    }, Root) :: TextButton

    local Self = setmetatable({
        Root = Root,
        _label = Label,
        _hitbox = Hitbox,
        _icon = Icon,
        _badge = Badge,
        _stroke = Stroke,
        _settings = table.clone(Settings),
        _palette = Palette,
        _destroyed = false,
        _onDestroyed = nil :: (() -> ())?,
        _host = Parent,
        _ownerRoot = OwnerRoot,
        _connections = {} :: {RBXScriptConnection},
        _onToggle = OnToggle,
        _canToggle = CanToggle,
        _preferredPosition = PreferredPosition,
        _autoPosition = nil :: Vector2?,
        _lastViewport = nil :: Vector2?,
        _gestureStart = nil :: Vector2?,
        _gestureOrigin = nil :: Vector2?,
        _dragged = false,
        _inputOffset = nil :: Vector2?,
    }, FloatingToggle)
    Self:SetPalette(Palette)
    LayoutManager.Register(Self)
    Self:_bindInput()
    return Self
end

-- Use the actual ScreenGui coordinate space when available.
function FloatingToggle:_viewport(): Vector2
    local Size = self._host.AbsoluteSize
    if Size.X > 0 and Size.Y > 0 then return Size end
    local Camera = workspace.CurrentCamera
    if Camera and Camera.ViewportSize.X > 0 and Camera.ViewportSize.Y > 0 then
        return Camera.ViewportSize
    end
    return Vector2.new(1280, 720)
end

local function Geometry(Viewport: Vector2): (Vector2, Vector2)
    local Margin = Vector2.new(
        math.min(MARGIN, math.max(0, (Viewport.X - 1) / 2)),
        math.min(MARGIN, math.max(0, (Viewport.Y - 1) / 2)))
    return Vector2.new(
        math.min(WIDTH, math.max(1, Viewport.X - 2 * Margin.X)),
        math.min(HEIGHT, math.max(1, Viewport.Y - 2 * Margin.Y))), Margin
end

local function ClampPosition(P: Vector2, V: Vector2, Size: Vector2, Margin: Vector2): Vector2
    return Vector2.new(
        math.clamp(P.X, Margin.X, math.max(Margin.X, V.X - Size.X - Margin.X)),
        math.clamp(P.Y, Margin.Y, math.max(Margin.Y, V.Y - Size.Y - Margin.Y)))
end

function FloatingToggle:_position(): Vector2
    local V = self:_viewport()
    local Size, Margin = Geometry(V)
    local P = self._preferredPosition or self._autoPosition
    if not P then return Vector2.new(V.X - Size.X - Margin.X, (V.Y - Size.Y) / 2) end
    return ClampPosition(P, V, Size, Margin)
end

function FloatingToggle:_layoutInfo(): LayoutManager.LayoutInfo
    local V = self:_viewport()
    local Size, Margin = Geometry(V)
    local Origin = self._host.AbsolutePosition
    local Preferred = self._preferredPosition
    return {
        Visible = not self._destroyed and self.Root.Parent == self._host
            and self._host.Parent ~= nil and self._host.Enabled and self.Root.Visible,
        Origin = Origin,
        Size = Size,
        Min = Origin + Margin,
        Max = Origin + Vector2.new(math.max(Margin.X, V.X - Size.X - Margin.X),
            math.max(Margin.Y, V.Y - Size.Y - Margin.Y)),
        Default = Origin + Vector2.new(V.X - Size.X - Margin.X, (V.Y - Size.Y) / 2),
        Preferred = if Preferred then Origin + ClampPosition(Preferred, V, Size, Margin) else nil,
    }
end

function FloatingToggle:_applyLayout(Auto: Vector2?)
    if self._destroyed then return end
    local V = self:_viewport()
    -- An automatic restack or viewport resize must not turn an ongoing press
    -- into a stale tap. Manual drag updates themselves do not cancel the lease.
    if (self._lastViewport and self._lastViewport ~= V)
        or (not self._preferredPosition and self._autoPosition ~= Auto) then
        self:_cancelGesture()
    end
    self._autoPosition = Auto
    self._lastViewport = V
    local Size, Margin = Geometry(V)
    self.Root.Size = UDim2.fromOffset(Size.X, Size.Y)
    if not self._preferredPosition and not self._autoPosition then
        self.Root.AnchorPoint = Vector2.new(1, .5)
        self.Root.Position = UDim2.new(1, -Margin.X, .5, 0)
    else
        local P = self:_position()
        self.Root.AnchorPoint = Vector2.zero
        self.Root.Position = UDim2.fromOffset(P.X, P.Y)
    end
end

function FloatingToggle:_refitViewport()
    if not self._destroyed then LayoutManager.Reflow() end
end

function FloatingToggle:_eligible(): boolean
    return not self._destroyed and self.Root.Parent == self._host
        and self._host.Parent ~= nil and self._host.Enabled and self.Root.Visible
        and self.Root.Interactable and self._hitbox.Interactable and self._canToggle()
end

function FloatingToggle:_contains(P: Vector2): boolean
    local Origin = self:_position()
    local Size = Geometry(self:_viewport())
    return P.X >= Origin.X and P.Y >= Origin.Y
        and P.X <= Origin.X + Size.X and P.Y <= Origin.Y + Size.Y
end

function FloatingToggle:_cancelGesture()
    InteractionManager.Release(self)
    self._gestureStart = nil
    self._gestureOrigin = nil
    self._dragged = false
    self._inputOffset = nil
end

function FloatingToggle:_beginGesture(Pointer: any, Touch: boolean, Position: Vector2): boolean
    if not self:_eligible() then return false end
    self:_refitViewport()
    if not self:_contains(Position) then return false end
    if not InteractionManager.Claim(self, Pointer, Touch,
        function() self:_cancelGesture() end,
        function() return self:_eligible() end,
        function(Input) self:_endGesture(Input, false, self:_inputPoint(Input)) end) then return false end
    self._gestureStart = Position
    self._gestureOrigin = self:_position()
    self._dragged = false
    return true
end

function FloatingToggle:_updateGesture(Position: Vector2)
    local Start, Origin = self._gestureStart, self._gestureOrigin
    if not Start or not Origin then return end
    local Delta = Position - Start
    if Delta.Magnitude >= THRESHOLD then self._dragged = true end
    if self._dragged and self._settings.Draggable then
        self._preferredPosition = Origin + Delta
        -- Store the clamped user-selected position, not off-screen overshoot.
        self._preferredPosition = self:_position()
        self:_refitViewport()
    end
end

function FloatingToggle:_moveGesture(Pointer: any, MouseMovement: boolean, Position: Vector2): boolean
    if not InteractionManager.MatchesMove(self, Pointer, MouseMovement) then return false end
    self:_updateGesture(Position)
    return true
end

function FloatingToggle:_endGesture(Pointer: any, MouseRelease: boolean, Position: Vector2): boolean
    if not InteractionManager.MatchesEnd(self, Pointer, MouseRelease) then return false end
    if not self:_eligible() then self:_cancelGesture(); return false end
    self:_updateGesture(Position)
    local Tap = self._gestureStart ~= nil and not self._dragged and self:_contains(Position)
    self:_cancelGesture()
    if Tap then self._onToggle() end
    return true
end

function FloatingToggle:_isGesturing(): boolean
    return InteractionManager.IsOwner(self)
end

-- Freeze the translation between the rendered hitbox and the model's local
-- geometry at press time. This keeps drag deltas stable even when a GUI layout
-- update lags a frame, and handles safe-area/inset changes between gestures.
function FloatingToggle:_inputPoint(Input: InputObject): Vector2
    local Offset = self._inputOffset or (self:_position() - self.Root.AbsolutePosition)
    return Point(Input) + Offset
end

function FloatingToggle:_beginInput(Input: InputObject): boolean
    local Kind = Input.UserInputType
    if Kind ~= Enum.UserInputType.MouseButton1 and Kind ~= Enum.UserInputType.Touch then return false end
    if not self:_eligible() or self:_isGesturing() then return false end
    self:_refitViewport()
    local Offset = self:_position() - self.Root.AbsolutePosition
    if not self:_beginGesture(Input, Kind == Enum.UserInputType.Touch, Point(Input) + Offset) then
        return false
    end
    self._inputOffset = Offset
    return true
end

function FloatingToggle:_moveInput(Input: InputObject): boolean
    local Kind = Input.UserInputType
    if not self:_isGesturing() or (Kind ~= Enum.UserInputType.MouseMovement and Kind ~= Enum.UserInputType.Touch) then
        return false
    end
    return self:_moveGesture(Input, Kind == Enum.UserInputType.MouseMovement, self:_inputPoint(Input))
end

function FloatingToggle:_endInput(Input: InputObject): boolean
    local Kind = Input.UserInputType
    if not self:_isGesturing() or (Kind ~= Enum.UserInputType.MouseButton1 and Kind ~= Enum.UserInputType.Touch) then
        return false
    end
    local MouseRelease = Kind == Enum.UserInputType.MouseButton1
    if Input.UserInputState == Enum.UserInputState.Cancel then
        if InteractionManager.MatchesEnd(self, Input, MouseRelease) then
            self:_cancelGesture()
            return true
        end
        return false
    end
    return self:_endGesture(Input, MouseRelease, self:_inputPoint(Input))
end

-- A covered pill must not receive a new press through its own window,
-- even if a lower GuiObject's input event is delivered. Let existing
-- drags finish normally so they can be moved under the window.
function FloatingToggle:_isCoveredAt(Position: Vector2): boolean
    local Owner = self._ownerRoot
    if not Owner or Owner.Parent ~= self._host or not Owner.Visible or not self._host.Enabled then
        return false
    end
    local TopLeft, Size = Owner.AbsolutePosition, Owner.AbsoluteSize
    return Size.X > 0 and Size.Y > 0
        and Position.X >= TopLeft.X and Position.X < TopLeft.X + Size.X
        and Position.Y >= TopLeft.Y and Position.Y < TopLeft.Y + Size.Y
end

function FloatingToggle:_beginUncoveredInput(Input: InputObject): boolean
    if self:_isCoveredAt(Point(Input)) then return false end
    return self:_beginInput(Input)
end

function FloatingToggle:_bindInput()
    local function Connect(Signal: RBXScriptSignal, Callback: (...any) -> ())
        table.insert(self._connections, Signal:Connect(Callback))
    end
    Connect(self._hitbox.InputBegan, function(Input: InputObject) self:_beginUncoveredInput(Input) end)
    Connect(UserInputService.InputChanged, function(Input: InputObject) self:_moveInput(Input) end)
    Connect(UserInputService.InputEnded, function(Input: InputObject) self:_endInput(Input) end)
    Connect(self._host:GetPropertyChangedSignal("AbsoluteSize"), function() self:_refitViewport() end)
    Connect(self._host:GetPropertyChangedSignal("AbsolutePosition"), function()
        self:_cancelGesture()
        self:_refitViewport()
    end)
    Connect(self._host:GetPropertyChangedSignal("Enabled"), function()
        if not self:_eligible() then self:_cancelGesture() end
        self:_refitViewport()
    end)
    Connect(self.Root:GetPropertyChangedSignal("Visible"), function()
        if not self:_eligible() then self:_cancelGesture() end
        self:_refitViewport()
    end)
    Connect(self.Root.AncestryChanged, function()
        if not self:_eligible() then self:_cancelGesture() end
        self:_refitViewport()
    end)
    Connect(self.Root.Destroying, function() self:_dispose(false) end)
end

-- Window validates and resolves the public API before calling these methods.
function FloatingToggle:_setText(Text: string)
    if self._destroyed then return end
    self._settings.Text = Text
    self._label.Text = Text
end

function FloatingToggle:_setIcon(Name: string)
    if self._destroyed then return end
    local Data = Icons.Get(Name)
    self._settings.Icon = Name
    self._icon.Image = if Data then Data.Image else ""
    self._icon.ImageRectSize = if Data then Data.ImageRectSize else Vector2.zero
    self._icon.ImageRectOffset = if Data then Data.ImageRectOffset else Vector2.zero
    self._icon.Visible = Data ~= nil
end

function FloatingToggle:_setDraggable(Enabled: boolean)
    if self._destroyed then return end
    self:_cancelGesture()
    self._settings.Draggable = Enabled
end

function FloatingToggle:_setPreferredPosition(Position: Vector2?): boolean
    if self._destroyed or self._preferredPosition == Position then return false end
    self:_cancelGesture()
    self._preferredPosition = Position
    self:_refitViewport()
    return true
end

function FloatingToggle:SetPalette(Palette: Theme.Palette)
    if self._destroyed then return end
    self._palette = Palette
    self.Root.BackgroundColor3 = Palette.Surface
    self._badge.BackgroundColor3 = Palette.Surface:Lerp(Palette.Accent, .22)
    self._stroke.Color = Palette.Accent
    self._icon.ImageColor3 = Palette.Accent
    self._label.TextColor3 = Palette.Text
end

function FloatingToggle:IsDestroyed(): boolean
    return self._destroyed
end

function FloatingToggle:_dispose(DestroyRoot: boolean)
    if self._destroyed then return end
    self._destroyed = true
    self:_cancelGesture()
    for _, Connection in self._connections do Connection:Disconnect() end
    table.clear(self._connections)
    LayoutManager.Unregister(self)
    self._ownerRoot = nil
    local OnDestroyed = self._onDestroyed
    self._onDestroyed = nil
    if OnDestroyed then OnDestroyed() end
    if DestroyRoot then self.Root:Destroy() end
end

function FloatingToggle:Destroy()
    self:_dispose(true)
end

return FloatingToggle
