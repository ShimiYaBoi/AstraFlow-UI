--!strict
-- AstralFlow UI | Overlays/Popup.lua
-- Stage 9.6.4: pointer gestures, popup stacking, and transitions.

local Theme = require(script.Parent.Parent.Core.Theme)
local UI = require(script.Parent.Parent.Utilities.Instance)
local Icons = require(script.Parent.Parent.Utilities.Icons)
local Animation = require(script.Parent.Parent.Utilities.Tween)
local Dialog = require(script.Parent.Dialog)
local InteractionManager = require(script.Parent.Parent.Core.InteractionManager)

local InputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local Popup = {}
Popup.__index = Popup

export type ButtonStyle = "Primary" | "Secondary" | "Danger"
export type State = "Visible" | "Hidden" | "Destroyed"
export type CloseReason = "Closed" | "Destroyed"

export type ButtonConfig = {
    Name: string,
    Style: ButtonStyle?,
    Callback: (() -> ())?,
    CloseOnClick: boolean?,
    Disabled: boolean?,
    Icon: string?,
}

export type Button = {
    Name: string,
    Style: ButtonStyle,
    Callback: (() -> ())?,
    CloseOnClick: boolean,
    Disabled: boolean,
    Icon: string?,
}

export type Config = {
    Title: string?,
    Description: string?,
    Icon: string?,
    Image: string?,
    Theme: string?,
    Accent: Color3?,
    Size: Vector2?,
    MinSize: Vector2?,
    MaxSize: Vector2?,
    Position: Vector2?,
    Parent: Instance?,
    Draggable: boolean?,
    Resizable: boolean?,
    Animations: boolean?,
    Buttons: { ButtonConfig }?,
    OnClose: ((CloseReason) -> ())?,
}

type Settings = {
    Title: string,
    Description: string,
    Icon: string?,
    Image: string?,
    Theme: string,
    Accent: Color3?,
    Size: Vector2,
    MinSize: Vector2,
    MaxSize: Vector2?,
    Position: Vector2?,
    Draggable: boolean,
    Resizable: boolean,
    Animations: boolean,
    Buttons: { Button },
}

type ActionView = {
    Button: TextButton,
    Label: TextLabel,
    Icon: ImageLabel?,
}

export type GestureKind = "Drag" | "Resize"
type Gesture = {
    Kind: GestureKind,
    Point: Vector2,
    Position: Vector2,
    Size: Vector2,
}
type PopupView = {
    Gui: ScreenGui,
    Parent: Instance?,
    Scale: UIScale,
    Grip: TextLabel?,
    Gesture: Gesture?,
    Closing: boolean,
    ExitTween: Tween?,
    ExitConnection: RBXScriptConnection?,
    Panel: Frame,
    Border: UIStroke,
    Header: Frame,
    DragRegion: Frame,
    Title: TextLabel,
    Icon: ImageLabel?,
    Close: TextButton,
    Body: ScrollingFrame,
    Description: TextLabel,
    Footer: ScrollingFrame,
    Actions: { ActionView },
    Connections: { RBXScriptConnection },
}

export type PopupObject = typeof(setmetatable({} :: {
    _settings: Settings,
    _palette: Theme.Palette,
    _inheritedAccent: Color3?,
    _state: State,
    _view: PopupView?,
    _actionBusy: boolean,
    _closeReason: CloseReason?,
    _onClose: ((CloseReason) -> ())?,
    _ownerCleanup: (() -> ())?,
}, Popup))

local DEFAULT_SIZE = Vector2.new(380, 260)
local DEFAULT_MIN_SIZE = Vector2.new(240, 140)

local function IsFinite(Value: number): boolean
    return Value == Value and Value > -math.huge and Value < math.huge
end

local function CheckVector(Value: any, Name: string, Positive: boolean): Vector2
    assert(typeof(Value) == "Vector2", "[AstralFlow] Popup " .. Name .. " must be a Vector2")
    assert(IsFinite(Value.X) and IsFinite(Value.Y), "[AstralFlow] Popup " .. Name .. " must be finite")
    if Positive then
        assert(Value.X > 0 and Value.Y > 0, "[AstralFlow] Popup " .. Name .. " must be positive")
    end
    return Value
end

local function CheckOptionalType(Value: any, Expected: string, Name: string)
    assert(
        Value == nil or typeof(Value) == Expected,
        "[AstralFlow] Popup " .. Name .. " must be a " .. Expected
    )
end

local function NonBlank(Value: any): boolean
    return type(Value) == "string" and string.find(Value, "%S") ~= nil
end

local function Fits(Minimum: Vector2, Maximum: Vector2): boolean
    return Minimum.X <= Maximum.X and Minimum.Y <= Maximum.Y
end

local function ResolveButtons(Raw: { ButtonConfig }?): { Button }
    local Result: { Button } = {}
    if Raw == nil then
        return Result
    end

    assert(type(Raw) == "table", "[AstralFlow] Popup Buttons must be an array")
    local Count = 0
    for Key in pairs(Raw) do
        assert(
            type(Key) == "number" and IsFinite(Key) and Key > 0 and Key % 1 == 0,
            "[AstralFlow] Popup Buttons must be an array"
        )
        Count += 1
    end

    for Index = 1, Count do
        local Input = rawget(Raw, Index)
        assert(type(Input) == "table", "[AstralFlow] Popup Buttons must contain button configs without gaps")
        assert(NonBlank(Input.Name), "[AstralFlow] Popup button Name must not be blank")
        local Style = Input.Style
        assert(
            Style == nil or Style == "Primary" or Style == "Secondary" or Style == "Danger",
            "[AstralFlow] Invalid Popup button Style"
        )
        CheckOptionalType(Input.Callback, "function", "button Callback")
        CheckOptionalType(Input.CloseOnClick, "boolean", "button CloseOnClick")
        CheckOptionalType(Input.Disabled, "boolean", "button Disabled")
        CheckOptionalType(Input.Icon, "string", "button Icon")
        Result[Index] = {
            Name = Input.Name,
            Style = Style or "Primary",
            Callback = Input.Callback,
            CloseOnClick = Input.CloseOnClick ~= false,
            Disabled = Input.Disabled == true,
            Icon = Input.Icon,
        }
    end
    return Result
end

function Popup.new(Config: Config?, InheritedAccent: Color3?): PopupObject
    assert(Config == nil or type(Config) == "table", "[AstralFlow] Popup config must be a table")
    local Input: Config = Config or {}
    local Title = if Input.Title == nil then "Popup" else Input.Title
    assert(NonBlank(Title), "[AstralFlow] Popup Title must not be blank")

    CheckOptionalType(Input.Description, "string", "Description")
    CheckOptionalType(Input.Icon, "string", "Icon")
    CheckOptionalType(Input.Image, "string", "Image")
    CheckOptionalType(Input.Theme, "string", "Theme")
    CheckOptionalType(Input.Accent, "Color3", "Accent")
    CheckOptionalType(Input.Draggable, "boolean", "Draggable")
    CheckOptionalType(Input.Resizable, "boolean", "Resizable")
    CheckOptionalType(Input.Animations, "boolean", "Animations")
    local Parent = Input.Parent
    assert(
        Parent == nil or (typeof(Parent) == "Instance" and (Parent:IsA("PlayerGui") or Parent:IsA("CoreGui"))),
        "[AstralFlow] Popup Parent must be PlayerGui or CoreGui"
    )
    CheckOptionalType(Input.OnClose, "function", "OnClose")

    local Name = Input.Theme or "Dark"
    local Palette = Theme.Resolve(Name, Input.Accent, InheritedAccent)
    local MinSize = if Input.MinSize == nil then DEFAULT_MIN_SIZE else CheckVector(Input.MinSize, "MinSize", true)
    local MaxSize = if Input.MaxSize == nil then nil else CheckVector(Input.MaxSize, "MaxSize", true)
    assert(MaxSize == nil or Fits(MinSize, MaxSize), "[AstralFlow] Popup MaxSize must not be smaller than MinSize")

    local Size: Vector2
    if Input.Size == nil then
        local MaxX = if MaxSize then MaxSize.X else math.huge
        local MaxY = if MaxSize then MaxSize.Y else math.huge
        Size = Vector2.new(
            math.clamp(DEFAULT_SIZE.X, MinSize.X, MaxX),
            math.clamp(DEFAULT_SIZE.Y, MinSize.Y, MaxY)
        )
    else
        Size = CheckVector(Input.Size, "Size", true)
        assert(
            Fits(MinSize, Size) and (MaxSize == nil or Fits(Size, MaxSize)),
            "[AstralFlow] Popup Size must be within MinSize and MaxSize"
        )
    end

    local Resolved: Settings = {
        Title = Title,
        Description = Input.Description or "",
        Icon = Input.Icon,
        Image = Input.Image,
        Theme = Name,
        Accent = Input.Accent,
        Size = Size,
        MinSize = MinSize,
        MaxSize = MaxSize,
        Position = if Input.Position == nil then nil else CheckVector(Input.Position, "Position", false),
        Draggable = Input.Draggable ~= false,
        Resizable = Input.Resizable == true,
        Animations = Input.Animations ~= false,
        Buttons = ResolveButtons(Input.Buttons),
    }

    local Self: PopupObject = setmetatable({
        _settings = Resolved,
        _palette = Palette,
        _inheritedAccent = InheritedAccent,
        _state = "Visible" :: State,
        _view = nil,
        _actionBusy = false,
        _closeReason = nil,
        _onClose = Input.OnClose,
        _ownerCleanup = nil,
    }, Popup)
    return Self
end

local function PutIcon(Parent: Instance, Icon: Icons.IconData, Name: string, Size: number): ImageLabel
    return UI.Create("ImageLabel", {
        Name = Name,
        BackgroundTransparency = 1,
        Image = Icon.Image,
        ImageRectSize = Icon.ImageRectSize,
        ImageRectOffset = Icon.ImageRectOffset,
        ScaleType = Enum.ScaleType.Fit,
        Size = UDim2.fromOffset(Size, Size),
    }, Parent) :: ImageLabel
end

local function Paint(Self: PopupObject)
    local View = Self._view
    if not View then return end

    local Palette = Self._palette
    local Settings = Self._settings
    View.Panel.BackgroundColor3 = Palette.Background
    View.Border.Color = Palette.Border
    View.Header.BackgroundColor3 = Palette.Header
    View.Title.TextColor3 = Palette.Text
    View.Close.TextColor3 = Palette.Muted
    View.Description.TextColor3 = Palette.Muted
    View.Body.ScrollBarImageColor3 = Palette.Accent
    View.Footer.ScrollBarImageColor3 = Palette.Accent
    if View.Grip then View.Grip.TextColor3 = Palette.Muted end
    if View.Icon then View.Icon.ImageColor3 = Palette.Accent end

    for Index, Action in ipairs(View.Actions) do
        local Button = Settings.Buttons[Index]
        local Fill = Palette.Accent
        local TextColor = Palette.AccentText
        if Button.Disabled then
            Fill = Palette.Surface
            TextColor = Palette.Muted
        elseif Button.Style == "Secondary" then
            Fill = Palette.Surface
            TextColor = Palette.Text
        elseif Button.Style == "Danger" then
            Fill = Palette.Error
            TextColor = Theme._resolveDangerText(Palette)
        end
        Action.Button.BackgroundColor3 = Fill
        Action.Label.TextColor3 = TextColor
        if Action.Icon then Action.Icon.ImageColor3 = TextColor end
    end
end

local function BuildView(Self: PopupObject, Gui: ScreenGui): PopupView
    local Settings = Self._settings
    local Position = Settings.Position
    local Panel = UI.Create("Frame", {
        Name = "Panel",
        Active = true,
        ClipsDescendants = true,
        BorderSizePixel = 0,
        AnchorPoint = if Position then Vector2.zero else Vector2.new(0.5, 0.5),
        Position = if Position then UDim2.fromOffset(Position.X, Position.Y) else UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(Settings.Size.X, Settings.Size.Y),
    }, Gui) :: Frame
    UI.Corner(Panel, 12)
    local Border = UI.Stroke(Panel, Self._palette.Border, 1)
    Border.BorderStrokePosition = Enum.BorderStrokePosition.Inner
    local Scale = UI.Create("UIScale", {Name = "MotionScale", Scale = 1}, Panel) :: UIScale

    local Header = UI.Create("Frame", {
        Name = "Header",
        Active = true,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(1, 1),
        Size = UDim2.new(1, -2, 0, 43),
    }, Panel) :: Frame
    -- Inset the header fill so its rounded top follows the Panel's inner edge.
    local HeaderCorners = UI.Corner(Header, 0)
    HeaderCorners.TopLeftRadius = UDim.new(0, 11)
    HeaderCorners.TopRightRadius = UDim.new(0, 11)
    HeaderCorners.BottomLeftRadius = UDim.new(0, 0)
    HeaderCorners.BottomRightRadius = UDim.new(0, 0)

    local IconData = Icons.Get(Settings.Icon)
    local Icon: ImageLabel? = nil
    local Left = 14
    if IconData then
        local HeaderIcon = PutIcon(Header, IconData, "Icon", 18)
        HeaderIcon.Position = UDim2.fromOffset(14, 13)
        Icon = HeaderIcon
        Left = 40
    end

    local Title = UI.Create("TextLabel", {
        Name = "Title",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(Left, 0),
        Size = UDim2.new(1, -Left - 46, 1, 0),
        Font = Enum.Font.GothamBold,
        RichText = false,
        Text = Settings.Title,
        TextSize = 16,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, Header) :: TextLabel

    local DragRegion = UI.Create("Frame", {
        Name = "DragRegion",
        Active = true,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.new(1, -42, 1, 0),
        ZIndex = 2,
    }, Header) :: Frame

    local Close = UI.Create("TextButton", {
        Name = "Close",
        Active = true,
        BackgroundTransparency = 1,
        Modal = false,
        Position = UDim2.new(1, -40, 0, 6),
        Size = UDim2.fromOffset(32, 32),
        Font = Enum.Font.GothamBold,
        Text = "×",
        TextSize = 22,
    }, Header) :: TextButton

    local HasActions = #Settings.Buttons > 0
    local Body = UI.Create("ScrollingFrame", {
        Name = "Body",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Position = UDim2.fromOffset(14, 51),
        Size = UDim2.new(1, -28, 1, if HasActions then -103 else -61),
        CanvasSize = UDim2.fromOffset(0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollBarThickness = 4,
        VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
    }, Panel) :: ScrollingFrame
    UI.Padding(Body, 0, 6, 3, 4)
    UI.List(Body, {Padding = UDim.new(0, 8)})

    local Description = UI.Create("TextLabel", {
        Name = "Description",
        LayoutOrder = 1,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Font = Enum.Font.Gotham,
        Text = Settings.Description,
        RichText = false,
        TextSize = 14,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        Visible = Settings.Description ~= "",
    }, Body) :: TextLabel

    local Image = Settings.Image
    if Image and Image ~= "" then
        UI.Create("ImageLabel", {
            Name = "Banner",
            LayoutOrder = 2,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 112),
            Image = Image,
            ScaleType = Enum.ScaleType.Fit,
        }, Body)
    end

    local Footer = UI.Create("ScrollingFrame", {
        Name = "Actions",
        Visible = HasActions,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Position = UDim2.new(0, 14, 1, -46),
        Size = UDim2.new(1, if Settings.Resizable then -42 else -28, 0, 40),
        CanvasSize = UDim2.fromOffset(0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.X,
        ScrollingDirection = Enum.ScrollingDirection.X,
        ScrollBarThickness = 4,
        HorizontalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
    }, Panel) :: ScrollingFrame
    UI.List(Footer, {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8)})

    local Actions: { ActionView } = {}
    for Index, Config in ipairs(Settings.Buttons) do
        local ButtonIconData = Icons.Get(Config.Icon)
        local Button = UI.Create("TextButton", {
            Name = "Action" .. Index,
            LayoutOrder = Index,
            BorderSizePixel = 0,
            Active = not Config.Disabled,
            Selectable = not Config.Disabled,
            AutoButtonColor = not Config.Disabled,
            Modal = false,
            Size = UDim2.fromOffset(132, 32),
            Font = Enum.Font.GothamMedium,
            Text = "",
        }, Footer) :: TextButton
        UI.Corner(Button, 7)

        local ButtonIcon: ImageLabel? = nil
        local TextLeft = if ButtonIconData then 30 else 8
        local Label = UI.Create("TextLabel", {
            Name = "Label",
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(TextLeft, 0),
            Size = UDim2.new(1, -TextLeft - 8, 1, 0),
            Font = Enum.Font.GothamMedium,
            Text = Config.Name,
            RichText = false,
            TextSize = 13,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = if ButtonIconData then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center,
        }, Button) :: TextLabel
        if ButtonIconData then
            local ImageLabel = PutIcon(Button, ButtonIconData, "Icon", 14)
            ImageLabel.Position = UDim2.fromOffset(9, 9)
            ButtonIcon = ImageLabel
        end
        Actions[Index] = {Button = Button, Label = Label, Icon = ButtonIcon}
    end

    local Grip: TextLabel? = nil
    if Settings.Resizable then
        Grip = UI.Create("TextLabel", {
            Name = "ResizeGrip",
            Active = true,
            BackgroundTransparency = 1,
            Position = UDim2.new(1, -22, 1, -20),
            Size = UDim2.fromOffset(19, 17),
            Text = "◢",
            TextSize = 14,
            Font = Enum.Font.GothamBold,
            ZIndex = 2,
        }, Panel) :: TextLabel
    end
    return {
        Gui = Gui,
        Parent = nil,
        Scale = Scale,
        Grip = Grip,
        Gesture = nil,
        Closing = false,
        ExitTween = nil,
        ExitConnection = nil,
        Panel = Panel,
        Border = Border,
        Header = Header,
        DragRegion = DragRegion,
        Title = Title,
        Icon = Icon,
        Close = Close,
        Body = Body,
        Description = Description,
        Footer = Footer,
        Actions = Actions,
        Connections = {},
    }
end

-- Popups sit above normal Windows (100), below Dialogs (301+).
local Stack: { PopupView } = {}
local TopOrder = 279

local function Restack(Parent: Instance?)
    if not Parent then return end
    local Order = TopOrder
    for Index = #Stack, 1, -1 do
        local View = Stack[Index]
        if View.Gui.Parent == Parent then
            View.Gui.DisplayOrder = Order
            Order = math.max(200, Order - 1)
        end
    end
end

local function Untrack(View: PopupView)
    local Index = table.find(Stack, View)
    if Index then
        table.remove(Stack, Index)
        Restack(View.Parent)
    end
end

local function Raise(View: PopupView)
    local Index = table.find(Stack, View)
    if Index then table.remove(Stack, Index) end
    table.insert(Stack, View)
    Restack(View.Parent)
end

local function CanInteract(Self: PopupObject, View: PopupView): boolean
    return Self._view == View and Self._state == "Visible"
        and View.Gui.Parent ~= nil and View.Gui.Enabled
        and not View.Closing and not Dialog._hasMountedModal()
end

local function Viewport(View: PopupView): Vector2
    local Size = View.Gui.AbsoluteSize
    if Size.X > 0 and Size.Y > 0 then return Size end
    local Camera = workspace.CurrentCamera
    return if Camera then Camera.ViewportSize else Vector2.zero
end

local function ClampPosition(Position: Vector2, Size: Vector2, ViewSize: Vector2): Vector2
    return Vector2.new(
        math.clamp(Position.X, 0, math.max(0, ViewSize.X - Size.X)),
        math.clamp(Position.Y, 0, math.max(0, ViewSize.Y - Size.Y))
    )
end

local function Place(Self: PopupObject, View: PopupView, Position: Vector2, Size: Vector2)
    Self._settings.Position = Position
    Self._settings.Size = Size
    View.Panel.AnchorPoint = Vector2.zero
    View.Panel.Position = UDim2.fromOffset(Position.X, Position.Y)
    View.Panel.Size = UDim2.fromOffset(Size.X, Size.Y)
end

local function Refit(Self: PopupObject, View: PopupView)
    local Bounds = Viewport(View)
    if Bounds.X <= 0 or Bounds.Y <= 0 then return end
    local Settings = Self._settings
    local Size = Vector2.new(math.min(Settings.Size.X, Bounds.X), math.min(Settings.Size.Y, Bounds.Y))
    View.Panel.Size = UDim2.fromOffset(Size.X, Size.Y)
    if Settings.Position then
        local Position = ClampPosition(Settings.Position, Size, Bounds)
        Settings.Position = Position
        View.Panel.AnchorPoint = Vector2.zero
        View.Panel.Position = UDim2.fromOffset(Position.X, Position.Y)
    else
        View.Panel.AnchorPoint = Vector2.new(.5,.5)
        View.Panel.Position = UDim2.fromScale(.5,.5)
    end
    local Compact = Bounds.X < 560
    View.Close.Position = UDim2.new(1, if Compact then -44 else -40, 0, if Compact then 2 else 6)
    View.Close.Size = if Compact then UDim2.fromOffset(40,40) else UDim2.fromOffset(32,32)
    View.DragRegion.Size = UDim2.new(1, if Compact then -46 else -42, 1, 0)
    View.Footer.Position = UDim2.new(0,14,1,if Compact then -58 else -46)
    View.Footer.Size = UDim2.new(1,if Settings.Resizable then (if Compact then -56 else -42) else -28,0,if Compact then 52 else 40)
    View.Body.Size = UDim2.new(1,-28,1,if #Settings.Buttons>0 then (if Compact then -115 else -103) else -61)
    for _, Action in View.Actions do
        Action.Button.Size = UDim2.fromOffset(132,if Compact then 44 else 32)
        if Action.Icon then Action.Icon.Position = UDim2.fromOffset(9,if Compact then 15 else 9) end
    end
    if View.Grip then
        View.Grip.Position = UDim2.new(1,if Compact then -34 else -22,1,if Compact then -34 else -20)
        View.Grip.Size = if Compact then UDim2.fromOffset(32,32) else UDim2.fromOffset(19,17)
    end
end

local function AnimateOpen(Self: PopupObject, View: PopupView)
    Animation.Cancel(View.Scale)
    View.Scale.Scale = 1
    if Self._settings.Animations then
        View.Scale.Scale = 0.96
        Animation.Play(View.Scale, {Scale = 1}, "Fast")
    end
end

local function CancelGesture(Self: PopupObject, View: PopupView)
    View.Gesture = nil
    InteractionManager.Release(Self)
end

local function ReleaseView(Self: PopupObject, View: PopupView)
    CancelGesture(Self, View)
    Untrack(View)
    Animation.Cancel(View.Scale)
    for _, Connection in ipairs(View.Connections) do Connection:Disconnect() end
    table.clear(View.Connections)

    local ExitConnection = View.ExitConnection
    View.ExitConnection = nil
    if ExitConnection then ExitConnection:Disconnect() end
    local ExitTween = View.ExitTween
    View.ExitTween = nil
    if ExitTween then
        ExitTween:Cancel()
        ExitTween:Destroy()
    end
end

function Popup.BringToFront(self: PopupObject): boolean
    local View = self._view
    if not View or not CanInteract(self, View) then return false end
    Raise(View)
    return true
end

-- nil is the legacy mouse gesture seam; a non-nil pointer identifies a touch.
function Popup._beginGesture(self: PopupObject, Kind: GestureKind, Point: Vector2, Pointer: any?): boolean
    local View = self._view
    if not View or View.Gesture or not CanInteract(self, View) then return false end
    local Settings = self._settings
    if Kind == "Drag" then
        if not Settings.Draggable then return false end
    elseif Kind == "Resize" then
        if not Settings.Resizable then return false end
    else
        return false
    end

    local Bounds = Viewport(View)
    if Bounds.X <= 0 or Bounds.Y <= 0 then return false end
    if not InteractionManager.Claim(self, Pointer or self, Pointer ~= nil,
        function() CancelGesture(self, View) end,
        function() return CanInteract(self, View) end) then
        return false
    end
    Animation.Cancel(View.Scale)
    View.Scale.Scale = 1
    Raise(View)
    local Size = Vector2.new(View.Panel.Size.X.Offset, View.Panel.Size.Y.Offset)
    local BasePosition = Settings.Position or (Bounds - Size) / 2
    View.Gesture = {
        Kind = Kind,
        Point = Point,
        Position = BasePosition,
        Size = Size,
    }
    return true
end

function Popup._updateGesture(self: PopupObject, Point: Vector2): boolean
    local View = self._view
    local Gesture = if View then View.Gesture else nil
    if not View or not Gesture then return false end
    if not CanInteract(self, View) or not InteractionManager.IsOwner(self) then
        CancelGesture(self, View)
        return false
    end
    local Bounds = Viewport(View)
    if Bounds.X <= 0 or Bounds.Y <= 0 then return false end
    local Delta = Point - Gesture.Point
    if Gesture.Kind == "Drag" then
        local Position = ClampPosition(Gesture.Position + Delta, Gesture.Size, Bounds)
        self._settings.Position = Position
        View.Panel.AnchorPoint = Vector2.zero
        View.Panel.Position = UDim2.fromOffset(Position.X, Position.Y)
    else
        local Minimum = self._settings.MinSize
        local Maximum = self._settings.MaxSize
        local Position = ClampPosition(Gesture.Position, Minimum, Bounds)
        local Available = Bounds - Position
        local Limit = Vector2.new(
            math.max(1, math.min(Available.X, if Maximum then Maximum.X else math.huge)),
            math.max(1, math.min(Available.Y, if Maximum then Maximum.Y else math.huge))
        )
        local Size = Vector2.new(
            math.clamp(Gesture.Size.X + Delta.X, math.min(Minimum.X, Limit.X), Limit.X),
            math.clamp(Gesture.Size.Y + Delta.Y, math.min(Minimum.Y, Limit.Y), Limit.Y)
        )
        Place(self, View, Position, Size)
    end
    return true
end

function Popup._endGesture(self: PopupObject)
    local View = self._view
    if View then CancelGesture(self, View) end
end

-- Real input and deterministic tests share the same ownership routing.
function Popup._movePointerGesture(self: PopupObject, Pointer: any, MouseMovement: boolean, Point: Vector2): boolean
    if not InteractionManager.MatchesMove(self, Pointer, MouseMovement) then return false end
    return self:_updateGesture(Point)
end

function Popup._endPointerGesture(self: PopupObject, Pointer: any, MouseRelease: boolean): boolean
    if not InteractionManager.MatchesEnd(self, Pointer, MouseRelease) then return false end
    self:_endGesture()
    return true
end

function Popup._isGesturing(self: PopupObject): boolean
    return InteractionManager.IsOwner(self)
end

local function InputPoint(Input: InputObject): Vector2
    return Vector2.new(Input.Position.X, Input.Position.Y)
end

local function IsPress(Input: InputObject): boolean
    return Input.UserInputType == Enum.UserInputType.MouseButton1
        or Input.UserInputType == Enum.UserInputType.Touch
end

local function WirePointer(Self: PopupObject, View: PopupView)
    local Wired = View.Connections
    local function Connect(Signal: RBXScriptSignal, Callback: (...any) -> ())
        table.insert(Wired, Signal:Connect(Callback))
    end
    local function FocusOnPress(Input: InputObject)
        if IsPress(Input) and (not InteractionManager.IsBusy() or InteractionManager.IsOwner(Self)) then
            Self:BringToFront()
        end
    end
    Connect(View.Panel.InputBegan, FocusOnPress)
    Connect(View.Header.InputBegan, FocusOnPress)
    Connect(View.Body.InputBegan, FocusOnPress)
    Connect(View.Footer.InputBegan, FocusOnPress)
    Connect(View.DragRegion.InputBegan, function(Input: InputObject)
        if not IsPress(Input) then return end
        local Point = InputPoint(Input)
        local Pointer = if Input.UserInputType == Enum.UserInputType.Touch then Input else nil
        Self:_beginGesture("Drag", Point, Pointer)
    end)
    local Grip = View.Grip
    if Grip then
        Connect(Grip.InputBegan, function(Input: InputObject)
            if not IsPress(Input) then return end
            local Pointer = if Input.UserInputType == Enum.UserInputType.Touch then Input else nil
            Self:_beginGesture("Resize", InputPoint(Input), Pointer)
        end)
    end
    Connect(InputService.InputChanged, function(Input: InputObject)
        local Kind = Input.UserInputType
        if Kind == Enum.UserInputType.Touch or Kind == Enum.UserInputType.MouseMovement then
            Self:_movePointerGesture(Input, Kind == Enum.UserInputType.MouseMovement, InputPoint(Input))
        end
    end)
    Connect(InputService.InputEnded, function(Input: InputObject)
        Self:_endPointerGesture(Input, Input.UserInputType == Enum.UserInputType.MouseButton1)
    end)
    Connect(View.Gui:GetPropertyChangedSignal("AbsoluteSize"), function()
        Self:_endGesture()
        Refit(Self, View)
    end)
end

-- UI closes can animate; programmatic Close and Destroy stay synchronous.
function Popup._requestUiClose(self: PopupObject): boolean
    local View = self._view
    if not View or not CanInteract(self, View) then return false end
    if not self._settings.Animations then return self:Close() end

    CancelGesture(self, View)
    View.Closing = true
    Animation.Cancel(View.Scale)
    local Tween = TweenService:Create(View.Scale, Animation.Presets.Fast, {Scale = 0.96})
    View.ExitTween = Tween
    View.ExitConnection = Tween.Completed:Connect(function()
        if self._view == View and View.ExitTween == Tween then
            self:Close()
        end
    end)
    Tween:Play()
    return true
end

function Popup._activateAction(self: PopupObject, Index: number, FromUi: boolean?): boolean
    local View = self._view
    if not View or not CanInteract(self, View) or self._actionBusy then
        return false
    end
    local Action = self._settings.Buttons[Index]
    if Action == nil or Action.Disabled then
        return false
    end

    self._actionBusy = true
    if Action.Callback then
        local Ok = pcall(Action.Callback)
        if not Ok then warn("[AstralFlow] Popup action callback failed") end
    end
    self._actionBusy = false

    if Action.CloseOnClick and not self:IsDestroyed() then
        if FromUi and self:IsVisible() and not Dialog._hasMountedModal() then
            self:_requestUiClose()
        else
            self:Close()
        end
    end
    return true
end

-- Internal mount entry point used by PopupManager and isolated Studio tests.
function Popup._mount(self: PopupObject, Parent: Instance): ScreenGui
    assert(not self:IsDestroyed(), "[AstralFlow] Cannot mount a destroyed Popup")
    assert(
        typeof(Parent) == "Instance" and (Parent:IsA("PlayerGui") or Parent:IsA("CoreGui")),
        "[AstralFlow] Popup parent must be PlayerGui or CoreGui"
    )

    local Existing = self._view
    if Existing then
        assert(Existing.Gui.Parent == Parent, "[AstralFlow] Popup is already mounted")
        return Existing.Gui
    end

    local Gui = UI.Create("ScreenGui", {
        Name = "AstralFlowPopup",
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = TopOrder,
        Enabled = self:IsVisible(),
    }, nil) :: ScreenGui

    local Wired: { RBXScriptConnection } = {}
    local Ok, Error = pcall(function()
        local View = BuildView(self, Gui)
        View.Connections = Wired
        self._view = View
        Paint(self)

        WirePointer(self, View)
        table.insert(Wired, View.Close.Activated:Connect(function()
            self:_requestUiClose()
        end))
        for Index, Slot in ipairs(View.Actions) do
            table.insert(Wired, Slot.Button.Activated:Connect(function()
                if self:BringToFront() then self:_activateAction(Index, true) end
            end))
        end
        table.insert(Wired, Gui.Destroying:Connect(function()
            if self._view == View then
                -- The engine is already destroying this GUI.
                self._view = nil
                ReleaseView(self, View)
                self:Destroy()
            end
        end))
        Gui.Parent = Parent
        View.Parent = Parent
        Refit(self, View)
        if self:IsVisible() then
            Raise(View)
            AnimateOpen(self, View)
        end
    end)

    if not Ok then
        local View = self._view
        self._view = nil
        if View then ReleaseView(self, View) end
        Gui:Destroy()
        error(Error, 2)
    end
    return Gui
end

function Popup._getGui(self: PopupObject): ScreenGui?
    local View = self._view
    return if View then View.Gui else nil
end

function Popup.GetTitle(self: PopupObject): string
    return self._settings.Title
end

function Popup.GetDescription(self: PopupObject): string
    return self._settings.Description
end

function Popup.GetIcon(self: PopupObject): string?
    return self._settings.Icon
end

function Popup.GetImage(self: PopupObject): string?
    return self._settings.Image
end

function Popup.GetSize(self: PopupObject): Vector2
    return self._settings.Size
end

function Popup.GetMinSize(self: PopupObject): Vector2
    return self._settings.MinSize
end

function Popup.GetMaxSize(self: PopupObject): Vector2?
    return self._settings.MaxSize
end

function Popup.GetPosition(self: PopupObject): Vector2?
    return self._settings.Position
end

function Popup.IsDraggable(self: PopupObject): boolean
    return self._settings.Draggable
end

function Popup.IsResizable(self: PopupObject): boolean
    return self._settings.Resizable
end

function Popup.GetButtons(self: PopupObject): { Button }
    local Snapshot: { Button } = {}
    for Index, Entry in ipairs(self._settings.Buttons) do
        Snapshot[Index] = table.clone(Entry)
    end
    return Snapshot
end

function Popup.GetTheme(self: PopupObject): string
    return self._settings.Theme
end

function Popup.GetPalette(self: PopupObject): Theme.Palette
    return table.clone(self._palette)
end

function Popup.GetState(self: PopupObject): State
    return self._state
end

function Popup.GetCloseReason(self: PopupObject): CloseReason?
    return self._closeReason
end

function Popup.IsVisible(self: PopupObject): boolean
    return self._state == "Visible"
end

function Popup.IsDestroyed(self: PopupObject): boolean
    return self._state == "Destroyed"
end

function Popup.SetTitle(self: PopupObject, Title: string): boolean
    if self:IsDestroyed() or not NonBlank(Title) then
        return false
    end
    self._settings.Title = Title
    local View = self._view
    if View then View.Title.Text = Title end
    return true
end

function Popup.SetDescription(self: PopupObject, Description: string): boolean
    if self:IsDestroyed() or type(Description) ~= "string" then
        return false
    end
    self._settings.Description = Description
    local View = self._view
    if View then
        View.Description.Text = Description
        View.Description.Visible = Description ~= ""
    end
    return true
end

function Popup.SetTheme(self: PopupObject, Name: string): boolean
    if self:IsDestroyed() or type(Name) ~= "string" or not Theme.Exists(Name) then
        return false
    end
    self._palette = Theme.Resolve(Name, self._settings.Accent, self._inheritedAccent)
    self._settings.Theme = Name
    Paint(self)
    return true
end

-- Passing nil removes the local override, revealing inherited or authored accent.
function Popup.SetAccent(self: PopupObject, Accent: Color3?): boolean
    if self:IsDestroyed() or (Accent ~= nil and typeof(Accent) ~= "Color3") then
        return false
    end
    -- Preserve the boolean failure contract, including non-finite Color3s.
    local Ok, Palette = pcall(Theme.Resolve, self._settings.Theme, Accent, self._inheritedAccent)
    if not Ok then return false end
    self._palette = Palette
    self._settings.Accent = Accent
    Paint(self)
    return true
end

-- Internal library hook. A global accent never overwrites a popup's own.
function Popup._setInheritedAccent(self: PopupObject, Accent: Color3?): boolean
    if self:IsDestroyed() then return false end
    local Ok, Palette = pcall(Theme.Resolve, self._settings.Theme, self._settings.Accent, Accent)
    if not Ok then return false end
    self._inheritedAccent = Accent
    if self._settings.Accent == nil then
        self._palette = Palette
        Paint(self)
    end
    return true
end

-- Return true only when visibility changes.
function Popup.Show(self: PopupObject): boolean
    if self._state ~= "Hidden" then
        return false
    end
    self._state = "Visible"
    local View = self._view
    if View then
        View.Gui.Enabled = true
        Raise(View)
        AnimateOpen(self, View)
    end
    return true
end

function Popup.Hide(self: PopupObject): boolean
    local View = self._view
    if self._state ~= "Visible" or (View and View.Closing) then
        return false
    end
    self._state = "Hidden"
    if View then
        CancelGesture(self, View)
        Untrack(View)
        Animation.Cancel(View.Scale)
        View.Scale.Scale = 1
        View.Gui.Enabled = false
    end
    return true
end

function Popup.Toggle(self: PopupObject): boolean
    if self:IsVisible() then
        return self:Hide()
    end
    return self:Show()
end

function Popup._setOwnerCleanup(self: PopupObject, Cleanup: () -> ())
    assert(not self:IsDestroyed() and self._ownerCleanup == nil, "[AstralFlow] Popup already owned or destroyed")
    self._ownerCleanup = Cleanup
end

local function Finish(Self: PopupObject, Reason: CloseReason): boolean
    if Self:IsDestroyed() then
        return false
    end

    Self._state = "Destroyed"
    Self._closeReason = Reason
    local Callback = Self._onClose
    Self._onClose = nil
    local OwnerCleanup = Self._ownerCleanup
    Self._ownerCleanup = nil
    table.clear(Self._settings.Buttons)

    local View = Self._view
    Self._view = nil
    if View then
        ReleaseView(Self, View)
        View.Gui:Destroy()
    end

    if OwnerCleanup then OwnerCleanup() end

    if Callback ~= nil then
        local Ok = pcall(Callback, Reason)
        if not Ok then
            warn("[AstralFlow] Popup OnClose callback failed")
        end
    end
    return true
end

function Popup.Close(self: PopupObject): boolean
    return Finish(self, "Closed")
end

function Popup.Destroy(self: PopupObject): boolean
    return Finish(self, "Destroyed")
end

return Popup
