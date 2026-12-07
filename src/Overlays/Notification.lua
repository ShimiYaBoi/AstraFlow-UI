
--!strict
-- AstralFlow UI | Overlays/Notification.lua
-- Individual notification configuration and visuals.

local Theme = require(script.Parent.Parent.Core.Theme)
local Icons = require(script.Parent.Parent.Utilities.Icons)
local UI = require(script.Parent.Parent.Utilities.Instance)
local Animation = require(script.Parent.Parent.Utilities.Tween)

local Notification = {}
Notification.__index = Notification

-- Configuration types

export type NotificationType =
    "Info"
    | "Success"
    | "Warning"
    | "Error"

export type NotificationState =
    "Queued"
    | "Entering"
    | "Visible"
    | "Dismissing"
    | "Destroyed"

export type Config = {
    Title: string?,
    Description: string?,
    Type: NotificationType?,
    Duration: number?,
    Icon: string?,
}

export type ResolvedConfig = {
    Title: string,
    Description: string,
    Type: NotificationType,
    Duration: number,
    Icon: string,
}

-- Visual references

type Visuals = {
    Root: Frame,
    Card: CanvasGroup,
    Stroke: UIStroke,
    Body: Frame,
    IconBackground: Frame,
    Icon: ImageLabel,
    TextContent: Frame,
    Title: TextLabel,
    Description: TextLabel,
    CloseButton: TextButton,
    ProgressTrack: Frame,
    ProgressFill: Frame,
}

-- Defaults

local DEFAULT_TITLE = "Notification"
local DEFAULT_DESCRIPTION = ""
local DEFAULT_TYPE: NotificationType = "Info"
local DEFAULT_DURATION = 5

local ZINDEX = 51
local ICON_SIZE = 36
local CORNER_RADIUS = 9
local ENTER_DURATION = 0.30
local EXIT_DURATION = 0.20

local VISIBLE_POSITION = UDim2.fromOffset(0, 0)
local HIDDEN_POSITION = UDim2.new(1, 24, 0, 0)

local ENTER_TWEEN = TweenInfo.new(
    ENTER_DURATION,
    Enum.EasingStyle.Quart,
    Enum.EasingDirection.Out
)

local EXIT_TWEEN = TweenInfo.new(
    EXIT_DURATION,
    Enum.EasingStyle.Quad,
    Enum.EasingDirection.In
)

local DEFAULT_ICONS: {
    [NotificationType]: string
} = table.freeze({
    Info = "info",
    Success = "check-circle",
    Warning = "alert-triangle",
    Error = "x-circle",
})

local COLOR_TOKENS: {
    [NotificationType]: string
} = table.freeze({
    Info = "Accent",
    Success = "Success",
    Warning = "Warning",
    Error = "Error",
})

-- Object type

export type NotificationObject = typeof(
    setmetatable(
        {} :: {
            Title: string,
            Description: string,
            Type: NotificationType,
            Duration: number,
            Icon: string,

            Root: Frame?,

            _visuals: Visuals?,
            _palette: Theme.Palette,
            _destroyed: boolean,
            _onDestroyed: (() -> ())?,
            _hasCustomIcon: boolean,
            _state: NotificationState,
            _animationVersion: number,
            _animationTask: thread?,
            _timerVersion: number,
            _timerTask: thread?,
            _timerStartedAt: number?,
            _timerDeadline: number?,
            _remainingTime: number,
            _connections: { RBXScriptConnection },
        },
        Notification
    )
)

-- Validation helpers

local function IsFinite(Value: number): boolean
    return Value == Value
        and Value ~= math.huge
        and Value ~= -math.huge
end

local function IsValidType(Value: any): boolean
    return Value == "Info"
        or Value == "Success"
        or Value == "Warning"
        or Value == "Error"
end

local function ValidateTitle(Value: any)
    assert(
        type(Value) == "string"
            and #Value > 0,
        "[AstralFlow] Notification Title must be a non-empty string"
    )
end

local function ValidateDescription(Value: any)
    assert(
        type(Value) == "string",
        "[AstralFlow] Notification Description must be a string"
    )
end

local function ValidateType(Value: any)
    assert(
        IsValidType(Value),
        "[AstralFlow] Invalid notification Type"
    )
end

local function ValidateDuration(Value: any)
    assert(
        type(Value) == "number"
            and IsFinite(Value)
            and Value >= 0,
        "[AstralFlow] Notification Duration must be a finite non-negative number"
    )
end

local function ValidateIcon(Value: any)
    assert(
        Value == nil
            or type(Value) == "string",
        "[AstralFlow] Notification Icon must be a string"
    )
end

-- Configuration resolution

function Notification.ResolveConfig(
    Settings: Config?
): ResolvedConfig

    assert(
        Settings == nil or type(Settings) == "table",
        "[AstralFlow] Notification config must be a table"
    )

    local Options: Config = Settings or {}

    if Options.Title ~= nil then
        ValidateTitle(Options.Title)
    end

    if Options.Description ~= nil then
        ValidateDescription(Options.Description)
    end

    if Options.Type ~= nil then
        ValidateType(Options.Type)
    end

    if Options.Duration ~= nil then
        ValidateDuration(Options.Duration)
    end

    ValidateIcon(Options.Icon)

    local Kind: NotificationType =
        Options.Type or DEFAULT_TYPE

    return {
        Title = Options.Title or DEFAULT_TITLE,

        Description =
            Options.Description or DEFAULT_DESCRIPTION,

        Type = Kind,

        Duration =
            if Options.Duration ~= nil
                then Options.Duration
                else DEFAULT_DURATION,

        Icon = Options.Icon or DEFAULT_ICONS[Kind],
    }
end

-- Visual construction

function Notification._buildVisuals(
    self: NotificationObject,
    Parent: Frame
)
    local Palette = self._palette
    local Color = self:GetColor()

-- Stationary layout root

    local Root = UI.Create("Frame", {
        Name = "Notification",

        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,

        BackgroundTransparency = 1,
        BorderSizePixel = 0,

        Active = false,
        ClipsDescendants = false,

        ZIndex = ZINDEX,
    }) :: Frame

    -- Register the root immediately so partial
    -- construction can be cleaned up safely.

    self.Root = Root

    -- Animated notification card

    local Card = UI.Create("CanvasGroup", {
        Name = "Card",

        Position = VISIBLE_POSITION,

        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,

        BackgroundColor3 = Palette.Surface,
        BorderSizePixel = 0,

        GroupTransparency = 1,

        Active = false,
        ZIndex = ZINDEX,
    }, Root) :: CanvasGroup

    UI.Corner(Card, CORNER_RADIUS)

    local Stroke = UI.Stroke(
        Card,
        Palette.Border,
        1,
        0.15
    )

    UI.List(Card, {
        Padding = UDim.new(0, 0),

        HorizontalAlignment =
            Enum.HorizontalAlignment.Center,
    })

    -- Body

    local Body = UI.Create("Frame", {
        Name = "Body",

        LayoutOrder = 1,

        Size = UDim2.new(1, 0, 0, 60),
        AutomaticSize = Enum.AutomaticSize.Y,

        BackgroundTransparency = 1,
        BorderSizePixel = 0,

        Active = false,
        ZIndex = ZINDEX + 1,
    }, Card) :: Frame

    UI.Padding(Body, 12, 12, 12, 12)

    -- Icon background

    local IconBackground = UI.Create("Frame", {
        Name = "IconBackground",

        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.fromOffset(
            ICON_SIZE,
            ICON_SIZE
        ),

        BackgroundColor3 =
            Palette.Surface:Lerp(Color, 0.14),

        BorderSizePixel = 0,

        Active = false,
        ZIndex = ZINDEX + 2,
    }, Body) :: Frame

    UI.Corner(IconBackground, 7)

    local Icon = UI.Create("ImageLabel", {
        Name = "Icon",

        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(20, 20),

        BackgroundTransparency = 1,

        ImageColor3 = Color,
        ScaleType = Enum.ScaleType.Fit,

        Active = false,
        ZIndex = ZINDEX + 3,
    }, IconBackground) :: ImageLabel

    -- Text content

    local TextContent = UI.Create("Frame", {
        Name = "TextContent",

        Position = UDim2.fromOffset(46, 0),
        Size = UDim2.new(1, -74, 0, 0),

        AutomaticSize = Enum.AutomaticSize.Y,

        BackgroundTransparency = 1,
        BorderSizePixel = 0,

        Active = false,
        ZIndex = ZINDEX + 2,
    }, Body) :: Frame

    UI.List(TextContent, {
        Padding = UDim.new(0, 4),
    })

    local Title = UI.Create("TextLabel", {
        Name = "Title",

        LayoutOrder = 1,

        Size = UDim2.new(1, 0, 0, 18),

        BackgroundTransparency = 1,

        Text = self.Title,
        TextColor3 = Palette.Text,
        TextSize = 14,

        Font = Enum.Font.GothamMedium,

        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,

        RichText = false,

        Active = false,
        ZIndex = ZINDEX + 3,
    }, TextContent) :: TextLabel

    local Description = UI.Create("TextLabel", {
        Name = "Description",

        LayoutOrder = 2,

        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,

        BackgroundTransparency = 1,

        Text = self.Description,
        TextColor3 = Palette.Muted,
        TextSize = 12,

        Font = Enum.Font.Gotham,

        TextWrapped = true,
        RichText = false,

        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,

        Visible = self.Description ~= "",

        Active = false,
        ZIndex = ZINDEX + 3,
    }, TextContent) :: TextLabel

    -- Close button

    local CloseButton = UI.Create("TextButton", {
        Name = "CloseButton",

        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.fromScale(1, 0),
        Size = UDim2.fromOffset(22, 22),

        BackgroundColor3 = Palette.Hover,
        BackgroundTransparency = 1,

        BorderSizePixel = 0,

        Text = "×",
        TextColor3 = Palette.Muted,
        TextSize = 19,

        Font = Enum.Font.GothamMedium,

        AutoButtonColor = false,
        ZIndex = ZINDEX + 4,
    }, Body) :: TextButton

    UI.Corner(CloseButton, 5)

    -- Progress indicator

    local ProgressTrack = UI.Create("Frame", {
        Name = "ProgressTrack",

        LayoutOrder = 2,

        Size = UDim2.new(1, -8, 0, 4),

        BackgroundColor3 = Palette.Input,
        BorderSizePixel = 0,

        Visible = not self:IsPersistent(),

        Active = false,
        ClipsDescendants = true,
        ZIndex = ZINDEX + 1,
    }, Card) :: Frame

    UI.Corner(ProgressTrack, 2)

    local ProgressFill = UI.Create("Frame", {
        Name = "ProgressFill",

        Size = UDim2.fromScale(1, 1),

        BackgroundColor3 = Color,
        BorderSizePixel = 0,

        Active = false,
        ZIndex = ZINDEX + 2,
    }, ProgressTrack) :: Frame

    UI.Corner(ProgressFill, 2)

    -- Store references

    self._visuals = {
        Root = Root,
        Card = Card,
        Stroke = Stroke,
        Body = Body,
        IconBackground = IconBackground,
        Icon = Icon,
        TextContent = TextContent,
        Title = Title,
        Description = Description,
        CloseButton = CloseButton,
        ProgressTrack = ProgressTrack,
        ProgressFill = ProgressFill,
    }

    self:_updateVisuals()

    -- Close button interaction

    table.insert(
        self._connections,
        CloseButton.MouseEnter:Connect(function()
            if self._destroyed then return end

            CloseButton.BackgroundTransparency = 0
            CloseButton.TextColor3 = self._palette.Text
        end)
    )

    table.insert(
        self._connections,
        CloseButton.MouseLeave:Connect(function()
            if self._destroyed then return end

            CloseButton.BackgroundTransparency = 1
            CloseButton.TextColor3 = self._palette.Muted
        end)
    )

    table.insert(
        self._connections,
        CloseButton.Activated:Connect(function()
            self:Dismiss()
        end)
    )

    -- External destruction handling

    table.insert(
        self._connections,
        Root.Destroying:Connect(function()
            self:_dispose(false)
        end)
    )

    -- Parent after construction is complete.

    Root.Parent = Parent

    -- Parenting may trigger external instance events.
    -- Do not start an entrance for a destroyed object.

    if self._destroyed then
        return
    end

    self:_playEntrance()
end

-- Visual updates

function Notification._updateVisuals(
    self: NotificationObject
)
    if self._destroyed then
        return
    end

    local Visual = self._visuals

    if not Visual then
        return
    end

    local Palette = self._palette
    local Color = self:GetColor()
    local IconData = self:GetIconData()

    -- Theme colors

    Visual.Card.BackgroundColor3 = Palette.Surface
    Visual.Stroke.Color = Palette.Border

    Visual.IconBackground.BackgroundColor3 =
        Palette.Surface:Lerp(Color, 0.14)

    Visual.Icon.ImageColor3 = Color

    Visual.Title.TextColor3 = Palette.Text
    Visual.Description.TextColor3 = Palette.Muted

    Visual.CloseButton.BackgroundColor3 =
        Palette.Hover

    Visual.CloseButton.TextColor3 =
        if Visual.CloseButton.BackgroundTransparency == 0
            then Palette.Text
            else Palette.Muted

    Visual.ProgressTrack.BackgroundColor3 =
        Palette.Input

    Visual.ProgressFill.BackgroundColor3 = Color

    -- Text

    Visual.Title.Text = self.Title
    Visual.Description.Text = self.Description

    Visual.Description.Visible =
        self.Description ~= ""

    -- Icon

    Visual.Icon.Image =
        if IconData then IconData.Image else ""

    Visual.Icon.ImageRectSize =
        if IconData
            then IconData.ImageRectSize
            else Vector2.zero

    Visual.Icon.ImageRectOffset =
        if IconData
            then IconData.ImageRectOffset
            else Vector2.zero

    Visual.IconBackground.Visible =
        IconData ~= nil

    -- Layout

    local Offset =
        if IconData then 46 else 0

    Visual.TextContent.Position =
        UDim2.fromOffset(Offset, 0)

    Visual.TextContent.Size =
        UDim2.new(1, -(Offset + 28), 0, 0)

    Visual.ProgressTrack.Visible =
        not self:IsPersistent()
end

-- Constructor

function Notification.new(
    Settings: Config?,
    Palette: Theme.Palette,
    Parent: Frame?
): NotificationObject

    local Resolved = Notification.ResolveConfig(Settings)

    assert(
        type(Palette) == "table",
        "[AstralFlow] Invalid notification palette"
    )

    assert(
        Parent == nil
            or (
                typeof(Parent) == "Instance"
                and Parent:IsA("Frame")
            ),
        "[AstralFlow] Notification parent must be a Frame"
    )

    local self: NotificationObject = setmetatable({
        Title = Resolved.Title,
        Description = Resolved.Description,
        Type = Resolved.Type,
        Duration = Resolved.Duration,
        Icon = Resolved.Icon,

        Root = nil :: Frame?,

        _visuals = nil :: Visuals?,
        _palette = table.clone(Palette),
        _destroyed = false,
        _onDestroyed = nil :: (() -> ())?,
        _hasCustomIcon = Settings ~= nil and Settings.Icon ~= nil,
        _state = "Visible" :: NotificationState,
        _animationVersion = 0,
        _animationTask = nil :: thread?,
        _timerVersion = 0,
        _timerTask = nil :: thread?,
        _timerStartedAt = nil :: number?,
        _timerDeadline = nil :: number?,
        _remainingTime = Resolved.Duration,
        _connections = {} :: { RBXScriptConnection },
    }, Notification)

    if Parent then
        self:_buildVisuals(Parent)
    end

    return self
end

-- Deferred notification construction

function Notification._newQueued(
    Settings: Config?,
    Palette: Theme.Palette
): NotificationObject

    local self = Notification.new(
        Settings,
        Palette,
        nil
    )

    self._state = "Queued"

    return self
end

function Notification._activate(
    self: NotificationObject,
    Parent: Frame
): boolean

    if self._destroyed
        or self._state ~= "Queued"
        or self.Root ~= nil
        or self._visuals ~= nil
    then
        return false
    end

    assert(
        typeof(Parent) == "Instance"
            and Parent:IsA("Frame"),
        "[AstralFlow] Notification parent must be a Frame"
    )

    self:_buildVisuals(Parent)

    return not self._destroyed
end

-- Configuration getters

function Notification.GetTitle(
    self: NotificationObject
): string
    return self.Title
end

function Notification.GetDescription(
    self: NotificationObject
): string
    return self.Description
end

function Notification.GetType(
    self: NotificationObject
): NotificationType
    return self.Type
end

function Notification.GetDuration(
    self: NotificationObject
): number
    return self.Duration
end

function Notification.GetIcon(
    self: NotificationObject
): string
    return self.Icon
end

function Notification.GetConfig(
    self: NotificationObject
): ResolvedConfig

    return {
        Title = self.Title,
        Description = self.Description,
        Type = self.Type,
        Duration = self.Duration,
        Icon = self.Icon,
    }
end

-- Configuration setters

function Notification._canUpdate(
    self: NotificationObject
): boolean

    return not self._destroyed
        and (
            self._state == "Queued"
            or self._state == "Entering"
            or self._state == "Visible"
        )
end

function Notification.SetTitle(
    self: NotificationObject,
    Title: string
): boolean

    if not self:_canUpdate() then
        return false
    end

    ValidateTitle(Title)

    self.Title = Title

    self:_updateVisuals()

    return true
end

function Notification.SetDescription(
    self: NotificationObject,
    Description: string
): boolean

    if not self:_canUpdate() then
        return false
    end

    ValidateDescription(Description)

    self.Description = Description

    self:_updateVisuals()

    return true
end

function Notification.SetType(
    self: NotificationObject,
    Kind: NotificationType
): boolean

    if not self:_canUpdate() then
        return false
    end

    ValidateType(Kind)

    self.Type = Kind

    -- Only replace automatically assigned icons.

    if not self._hasCustomIcon then
        self.Icon = DEFAULT_ICONS[Kind]
    end

    self:_updateVisuals()

    return true
end

function Notification.SetIcon(
    self: NotificationObject,
    Icon: string?
): boolean

    if not self:_canUpdate() then
        return false
    end

    ValidateIcon(Icon)

    self._hasCustomIcon = Icon ~= nil

    self.Icon =
        if Icon ~= nil
            then Icon
            else DEFAULT_ICONS[self.Type]

    self:_updateVisuals()

    return true
end

function Notification._restartTimer(
    self: NotificationObject
)
    self._remainingTime = self.Duration

    local Visual = self._visuals

    if Visual then
        Visual.ProgressFill.Size =
            UDim2.fromScale(1, 1)

        Visual.ProgressTrack.Visible =
            not self:IsPersistent()
    end

    if self._state == "Visible" and Visual then
        self:_startTimer()
    end
end


function Notification.SetDuration(
    self: NotificationObject,
    Duration: number
): boolean

    if not self:_canUpdate() then
        return false
    end

    ValidateDuration(Duration)

    -- Cancel the previous countdown before
    -- changing the configured duration.

    self:_cancelTimer()

    self.Duration = Duration

    self:_restartTimer()

    return true
end


function Notification.ResetTimer(
    self: NotificationObject
): boolean

    if not self:_canUpdate() then
        return false
    end

    self:_cancelTimer()
    self:_restartTimer()

    return true
end

-- Semantic appearance

function Notification.GetColor(
    self: NotificationObject
): Color3

    return self._palette[
        COLOR_TOKENS[self.Type]
    ]
end

function Notification.GetIconData(
    self: NotificationObject
): Icons.IconData?

    return Icons.Get(self.Icon)
end

function Notification.IsPersistent(
    self: NotificationObject
): boolean

    return self.Duration == 0
end

-- Theme management

function Notification.GetPalette(
    self: NotificationObject
): Theme.Palette

    return table.clone(self._palette)
end

function Notification._applyTheme(
    self: NotificationObject,
    Palette: Theme.Palette
)
    if self._destroyed then
        return
    end

    assert(
        type(Palette) == "table",
        "[AstralFlow] Invalid notification palette"
    )

    self._palette = table.clone(Palette)

    self:_updateVisuals()
end


-- Timer management

function Notification.IsTimerRunning(
    self: NotificationObject
): boolean

    return not self._destroyed
        and self._timerDeadline ~= nil
end

function Notification.GetRemainingTime(
    self: NotificationObject
): number

    if self._destroyed then
        return 0
    end

    if self:IsPersistent() then
        return math.huge
    end

    local Deadline = self._timerDeadline

    if Deadline then
        return math.max(
            0,
            Deadline - os.clock()
        )
    end

    return self._remainingTime
end

function Notification.GetProgress(
    self: NotificationObject
): number

    if self._destroyed then
        return 0
    end

    if self:IsPersistent() then
        return 1
    end

    return math.clamp(
        self:GetRemainingTime() / self.Duration,
        0,
        1
    )
end

function Notification._cancelTimer(
    self: NotificationObject
)
    -- Invalidate previous expiration callbacks.

    self._timerVersion += 1

    -- Preserve the remaining countdown time.

    local Deadline = self._timerDeadline

    if Deadline then
        self._remainingTime = math.max(
            0,
            Deadline - os.clock()
        )
    end

    self._timerStartedAt = nil
    self._timerDeadline = nil

    -- Cancel the scheduled expiration.

    local Pending = self._timerTask

    self._timerTask = nil

    if Pending and Pending ~= coroutine.running() then
        task.cancel(Pending)
    end

    -- Stop the progress animation.

    local Visual = self._visuals

    if Visual then
        Animation.Cancel(Visual.ProgressFill)

        if not self:IsPersistent() then
            Visual.ProgressFill.Size = UDim2.fromScale(
                self:GetProgress(),
                1
            )
        end
    end
end

function Notification._startTimer(
    self: NotificationObject
)
    if self._destroyed
        or self._state ~= "Visible"
    then
        return
    end

    local Visual = self._visuals

    if not Visual then
        return
    end

    self._remainingTime = self.Duration

    Visual.ProgressFill.Size =
        UDim2.fromScale(1, 1)

    Visual.ProgressTrack.Visible =
        not self:IsPersistent()

    -- Persistent notifications never expire.

    if self:IsPersistent() then
        return
    end

    local Duration = self.Duration
    local StartedAt = os.clock()

    self._timerStartedAt = StartedAt
    self._timerDeadline = StartedAt + Duration

    local Version = self._timerVersion

    -- Animate the progress indicator.

    Animation.Play(
        Visual.ProgressFill,
        {
            Size = UDim2.fromScale(0, 1),
        },
        TweenInfo.new(
            Duration,
            Enum.EasingStyle.Linear,
            Enum.EasingDirection.In
        )
    )

    -- Schedule automatic dismissal.

    self._timerTask = task.delay(
        Duration,
        function()
            if self._destroyed then
                return
            end

            if Version ~= self._timerVersion then
                return
            end

            if self._state ~= "Visible" then
                return
            end

            self._timerTask = nil
            self._timerStartedAt = nil
            self._timerDeadline = nil
            self._remainingTime = 0

            Animation.Cancel(
                Visual.ProgressFill
            )

            Visual.ProgressFill.Size =
                UDim2.fromScale(0, 1)

            self:Dismiss()
        end
    )
end

-- Animation management

function Notification.GetState(
    self: NotificationObject
): NotificationState

    return self._state
end

function Notification.IsQueued(
    self: NotificationObject
): boolean

    return self._state == "Queued"
end

function Notification.IsEntering(
    self: NotificationObject
): boolean

    return self._state == "Entering"
end

function Notification.IsDismissing(
    self: NotificationObject
): boolean

    return self._state == "Dismissing"
end

function Notification._cancelAnimation(
    self: NotificationObject
)
    -- Invalidate previous animation callbacks.

    self._animationVersion += 1

    local Pending = self._animationTask

    self._animationTask = nil

    if Pending and Pending ~= coroutine.running() then
        task.cancel(Pending)
    end

    local Visual = self._visuals

    if Visual then
        Animation.Cancel(Visual.Card)
    end
end

function Notification._scheduleAnimationEnd(
    self: NotificationObject,
    Duration: number,
    Callback: () -> ()
)
    local Version = self._animationVersion

    self._animationTask = task.delay(
        Duration,
        function()
            if self._destroyed then
                return
            end

            if Version ~= self._animationVersion then
                return
            end

            self._animationTask = nil

            Callback()
        end
    )
end

-- Entrance animation

function Notification._playEntrance(
    self: NotificationObject
)
    if self._destroyed then
        return
    end

    local Visual = self._visuals

    if not Visual then
        self._state = "Visible"
        return
    end

    self:_cancelAnimation()

    self._state = "Entering"

    Visual.Card.Position = HIDDEN_POSITION
    Visual.Card.GroupTransparency = 1

    Animation.Play(
        Visual.Card,
        {
            Position = VISIBLE_POSITION,
            GroupTransparency = 0,
        },
        ENTER_TWEEN
    )

    self:_scheduleAnimationEnd(
        ENTER_DURATION,
        function()
            if self._state ~= "Entering" then
                return
            end

            -- Ensure exact final visual properties.

            Animation.Cancel(Visual.Card)

            Visual.Card.Position = VISIBLE_POSITION
            Visual.Card.GroupTransparency = 0

            self._state = "Visible"

            self:_startTimer()
        end
    )
end

-- Animated dismissal

function Notification.Dismiss(
    self: NotificationObject
): boolean

    if self._destroyed
        or self._state == "Dismissing"
    then
        return false
    end

    local Visual = self._visuals

    if not Visual then
        self:Destroy()
        return true
    end

    self:_cancelAnimation()
    self:_cancelTimer()

    self._state = "Dismissing"

    -- Prevent additional close button interactions.

    Visual.CloseButton.Interactable = false
    Visual.CloseButton.Selectable = false

    Animation.Play(
        Visual.Card,
        {
            Position = HIDDEN_POSITION,
            GroupTransparency = 1,
        },
        EXIT_TWEEN
    )

    self:_scheduleAnimationEnd(
        EXIT_DURATION,
        function()
            if self._state == "Dismissing" then
                self:Destroy()
            end
        end
    )

    return true
end

-- Lifecycle management

function Notification.IsDestroyed(
    self: NotificationObject
): boolean

    return self._destroyed
end


function Notification._dispose(
    self: NotificationObject,
    DestroyRoot: boolean
)
    if self._destroyed then
        return
    end

    self._destroyed = true
    self._state = "Destroyed"

    self:_cancelAnimation()
    self:_cancelTimer()

    self._remainingTime = 0

    -- Disconnect all event connections.

    for _, Connection in self._connections do
        Connection:Disconnect()
    end

    table.clear(self._connections)

    local Root = self.Root

    if Root then
        Animation.Cancel(Root)

        for _, Descendant in Root:GetDescendants() do
            Animation.Cancel(Descendant)
        end

        if DestroyRoot then
            Root:Destroy()
        end
    end

    self._visuals = nil

    -- Notify the owning manager after cleanup.

    local Callback = self._onDestroyed

    self._onDestroyed = nil

    if Callback then
        Callback()
    end
end


function Notification.Destroy(
    self: NotificationObject
)
    self:_dispose(true)
end

return Notification
