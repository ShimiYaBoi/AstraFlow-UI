--!strict
-- AstralFlow UI | Stage 12.6.7 | Loading handoff and owner lifecycle
local UI = require(script.Parent.Parent.Utilities.Instance)
local Theme = require(script.Parent.Parent.Core.Theme)
local Icons = require(script.Parent.Parent.Utilities.Icons)
local Animation = require(script.Parent.Parent.Utilities.Tween)
local Configuration = require(script.Parent.Configuration)

local LoadingScreen = {}
LoadingScreen.__index = LoadingScreen

local ENTER_DURATION = 0.18
local EXIT_DURATION = 0.16
local FILL_DURATION = 0.20
local MOTION_OFFSET = 8
local ENTER_INFO = TweenInfo.new(ENTER_DURATION, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local EXIT_INFO = TweenInfo.new(EXIT_DURATION, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local FILL_INFO = TweenInfo.new(FILL_DURATION, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

type MotionPhase = "Entering" | "Visible" | "Exiting" | "Disposed"

-- The public handle deliberately exposes no GUI, progress, message or disposal methods.
export type PublicObject = {
    Complete: (PublicObject) -> boolean,
    IsComplete: (PublicObject) -> boolean,
}

export type State = "Loading" | "Completing" | "Completed" | "Destroyed"
export type LoadingObject = typeof(setmetatable({} :: {
    Root: Frame?,
    _publicHandle: PublicObject?,
    _status: TextLabel?,
    _message: string,
    _progressTrack: Frame?,
    _progressFill: Frame?,
    _fillConnection: RBXScriptConnection?,
    _motionValue: NumberValue?,
    _motionConnection: RBXScriptConnection?,
    _motionPhase: MotionPhase,
    _progressSegment: Frame?,
    _percentageLabel: TextLabel?,
    _percentage: number,
    _indeterminate: boolean,
    _title: TextLabel?,
    _subtitle: TextLabel?,
    _logoBadge: Frame?,
    _logo: ImageLabel?,
    _logoStroke: UIStroke?,
    _logoIsLucide: boolean,
    _viewportScale: UIScale?,
    _viewportConnection: RBXScriptConnection?,
    _stroke: UIStroke?,
    _settings: Configuration.Settings,
    _state: State,
    _startedAt: number,
    _completionTask: thread?,
    _onCompleted: (() -> ())?,
    _onAborted: (() -> ())?,
    _rootConnection: RBXScriptConnection?,
    _parentConnection: RBXScriptConnection?,
    _ownerGui: ScreenGui?,
}, LoadingScreen))

-- Preserve the caller's exact message for readback, but keep the visual
-- status on one line. Empty/whitespace-only messages hide the label;
-- its row remains reserved to avoid moving the progress track on updates.
local function SingleLine(Message: string): string
    local Text = string.gsub(Message, "[\r\n\t]+", " ")
    return Text
end

function LoadingScreen:_getMessage(): string
    return self._message
end

function LoadingScreen:_setMessage(Message: string): boolean
    if self._state ~= "Loading" then return false end
    assert(type(Message) == "string", "[AstralFlow] Loading Message must be a string")
    if self._message == Message then return false end
    self._message = Message
    local Status = self._status
    if Status then
        Status.Text = SingleLine(Message)
        Status.Visible = string.find(Message, "%S") ~= nil
    end
    return true
end

function LoadingScreen:_applyTheme(Palette: Theme.Palette)
    if self.Root then self.Root.BackgroundColor3 = Palette.Surface end
    if self._status then self._status.TextColor3 = Palette.Text end
    if self._progressTrack then self._progressTrack.BackgroundColor3 = Palette.Input end
    if self._progressFill then self._progressFill.BackgroundColor3 = Palette.Accent end
    if self._progressSegment then self._progressSegment.BackgroundColor3 = Palette.Accent end
    if self._percentageLabel then self._percentageLabel.TextColor3 = Palette.Accent end
    if self._title then self._title.TextColor3 = Palette.Text end
    if self._subtitle then self._subtitle.TextColor3 = Palette.Muted end
    if self._logoBadge then self._logoBadge.BackgroundColor3 = Palette.Input end
    if self._logoStroke then self._logoStroke.Color = Palette.Accent:Lerp(Palette.Border, 0.65) end
    if self._logo then
        self._logo.ImageColor3 = if self._logoIsLucide then Palette.Accent else Color3.new(1, 1, 1)
    end
    if self._stroke then self._stroke.Color = Palette.Accent:Lerp(Palette.Border, 0.7) end
end

-- Animate a single alpha value, leaving viewport sizing, colors and
-- progress geometry under their respective owners. No CanvasGroup or
-- additional ScreenGui is needed, and the motion never changes hit policy.
function LoadingScreen:_applyMotion()
    local Driver, Root = self._motionValue, self.Root
    if not Driver or not Root or not self:_isLoading() then return end
    local Alpha = math.clamp(Driver.Value, 0, 1)
    local Fade = 1 - Alpha
    Root.Position = UDim2.new(0.5, 0, 0.5, math.round(MOTION_OFFSET * Fade))
    Root.BackgroundTransparency = Fade
    if self._stroke then self._stroke.Transparency = 1 - 0.76 * Alpha end
    if self._logoBadge then self._logoBadge.BackgroundTransparency = Fade end
    if self._logoStroke then self._logoStroke.Transparency = 1 - 0.8 * Alpha end
    if self._logo then self._logo.ImageTransparency = Fade end
    if self._title then self._title.TextTransparency = Fade end
    if self._subtitle then self._subtitle.TextTransparency = Fade end
    if self._status then self._status.TextTransparency = Fade end
    if self._percentageLabel then self._percentageLabel.TextTransparency = Fade end
    if self._progressTrack then self._progressTrack.BackgroundTransparency = Fade end
    if self._progressFill then self._progressFill.BackgroundTransparency = Fade end
    if self._progressSegment then self._progressSegment.BackgroundTransparency = Fade end
    if Alpha >= 1 and self._motionPhase == "Entering" then
        self._motionPhase = "Visible"
    end
end

-- Logical progress is independent of the visual mode. No timer invents a
-- percentage: the owning window signals completion once startup is ready.
function LoadingScreen:_getProgress(): number
    return self._percentage / 100
end

function LoadingScreen:_getPercentage(): number
    return self._percentage
end

function LoadingScreen:_isIndeterminate(): boolean
    return self._state == "Loading" and self._indeterminate
end

function LoadingScreen:_refreshProgress(AnimateFill: boolean?)
    local Fill, Segment, Display, Status = self._progressFill, self._progressSegment, self._percentageLabel, self._status
    if not Fill or not Segment or not Display or not Status then return end
    local Fraction = self:_getProgress()
    local Goal = UDim2.fromScale(Fraction, 1)
    if AnimateFill and self._settings.Animations and not self._indeterminate and Fill.Size ~= Goal then
        Fill.Visible = true
        Animation.Play(Fill, {Size = Goal}, FILL_INFO)
    else
        Animation.Cancel(Fill)
        Fill.Size = Goal
        Fill.Visible = not self._indeterminate and Fraction > 0
    end
    Display.Text = tostring(math.floor(self._percentage)) .. "%"
    Display.Visible = not self._indeterminate
    Status.Size = UDim2.new(1, if self._indeterminate then -40 else -104, 0, 22)
    Segment.Visible = self._indeterminate
    if self._indeterminate then
        if self._settings.Animations then
            if not Animation.IsAnimating(Segment) then
                Segment.Position = UDim2.fromScale(-0.3, 0)
                Animation.Play(Segment, {Position = UDim2.fromScale(1, 0)},
                    TweenInfo.new(1.4, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, false))
            end
        else
            Animation.Cancel(Segment)
            Segment.Position = UDim2.fromScale(0.35, 0)
        end
    else
        Animation.Cancel(Segment)
        Segment.Position = UDim2.fromScale(0.35, 0)
    end
end

function LoadingScreen:_setPercentage(Value: number): boolean
    if self._state ~= "Loading" then return false end
    assert(type(Value) == "number" and Value == Value and math.abs(Value) < math.huge,
        "[AstralFlow] Loading percentage must be a finite number")
    local Percentage = math.clamp(Value, 0, 100)
    if self._percentage == Percentage and not self._indeterminate then return false end
    local WasIndeterminate = self._indeterminate
    self._percentage = Percentage
    self._indeterminate = false
    self:_refreshProgress(not WasIndeterminate)
    return true
end

function LoadingScreen:_setIndeterminate(Value: boolean): boolean
    if self._state ~= "Loading" then return false end
    assert(type(Value) == "boolean", "[AstralFlow] Loading Indeterminate must be a boolean")
    if self._indeterminate == Value then return false end
    self._indeterminate = Value
    self:_refreshProgress()
    return true
end

function LoadingScreen:_getState(): State
    return self._state
end

function LoadingScreen:_isLoading(): boolean
    return self._state == "Loading" or self._state == "Completing"
end

function LoadingScreen:IsComplete(): boolean
    return self._state == "Completed"
end

-- Cache a frozen per-controller handle so repeated access is stable. No
-- controller fields or internal mutators are exposed through this surface.
function LoadingScreen:_getPublicHandle(): PublicObject
    local Existing = self._publicHandle
    if Existing then return Existing end
    local Handle: PublicObject = {
        Complete = function(_Handle: PublicObject): boolean
            return self:Complete()
        end,
        IsComplete = function(_Handle: PublicObject): boolean
            return self:IsComplete()
        end,
    }
    self._publicHandle = table.freeze(Handle)
    return Handle
end

function LoadingScreen:_removeVisual()
    local Connection = self._rootConnection
    self._rootConnection = nil
    if Connection then Connection:Disconnect() end
    local ParentConnection = self._parentConnection
    self._parentConnection = nil
    if ParentConnection then ParentConnection:Disconnect() end
    self._ownerGui = nil
    local ViewportConnection = self._viewportConnection
    self._viewportConnection = nil
    if ViewportConnection then ViewportConnection:Disconnect() end
    local MotionConnection, FillConnection = self._motionConnection, self._fillConnection
    self._motionConnection, self._fillConnection = nil, nil
    if MotionConnection then MotionConnection:Disconnect() end
    if FillConnection then FillConnection:Disconnect() end
    local Motion, Fill, Segment = self._motionValue, self._progressFill, self._progressSegment
    if Motion then Animation.Cancel(Motion) end
    if Fill then Animation.Cancel(Fill) end
    if Segment then Animation.Cancel(Segment) end
    self._motionValue = nil
    self._motionPhase = "Disposed"
    local Root = self.Root
    self._progressTrack, self._progressFill, self._progressSegment, self._percentageLabel = nil, nil, nil, nil
    self.Root, self._status, self._stroke = nil, nil, nil
    self._title, self._subtitle = nil, nil
    self._logo, self._logoBadge, self._logoStroke = nil, nil, nil
    self._viewportScale = nil
    if Root then Root:Destroy() end
end

-- Completion is kept in the Completing state through both the minimum
-- display duration and the exit motion. The owner is revealed only once.
function LoadingScreen:_hasOwner(): boolean
    local Root, Gui = self.Root, self._ownerGui
    return Root ~= nil and Gui ~= nil and Gui.Parent ~= nil and Root.Parent == Gui
end

function LoadingScreen:_finishCompletion()
    if self._state ~= "Completing" then return end
    if not self:_hasOwner() then
        self:_destroy()
        return
    end
    self._state = "Completed"
    local Complete = self._onCompleted
    self._onCompleted, self._onAborted = nil, nil
    self:_removeVisual()
    if Complete then Complete() end
end

function LoadingScreen:_beginExit()
    if self._state ~= "Completing" then return end
    local Motion = self._motionValue
    if not self:_hasOwner() or not Motion or not self._settings.Animations then
        self:_finishCompletion()
        return
    end
    self._motionPhase = "Exiting"
    -- Replace any unfinished entrance tween, starting from its current alpha.
    Animation.Play(Motion, {Value = 0}, EXIT_INFO)
    self._completionTask = task.delay(EXIT_DURATION, function()
        self._completionTask = nil
        if self._state ~= "Completing" then return end
        local CurrentMotion = self._motionValue
        if CurrentMotion then
            Animation.Cancel(CurrentMotion)
            CurrentMotion.Value = 0
            self:_applyMotion()
        end
        self:_finishCompletion()
    end)
end

function LoadingScreen:Complete(): boolean
    if self._state ~= "Loading" then return false end
    -- Real startup is already ready. Snap the terminal value (even if a
    -- manual fill tween is running) rather than simulating extra progress.
    self._percentage = 100
    self._indeterminate = false
    self:_refreshProgress(false)
    self._state = "Completing"
    local Minimum = self._settings.MinimumDuration
    if self._settings.Animations then
        Minimum = math.max(Minimum, ENTER_DURATION)
    end
    local Remaining = math.max(0, Minimum - (os.clock() - self._startedAt))
    -- Keep completion deferred even with animations off and zero duration.
    self._completionTask = task.delay(Remaining, function()
        self._completionTask = nil
        self:_beginExit()
    end)
    return true
end

function LoadingScreen:_destroy()
    if self._state == "Destroyed" then return end
    local Abort = if self:_isLoading() then self._onAborted else nil
    self._state = "Destroyed"
    self._indeterminate = false
    local Pending = self._completionTask
    self._completionTask = nil
    if Pending then task.cancel(Pending) end
    self._onCompleted, self._onAborted = nil, nil
    self:_removeVisual()
    -- Active disposal is an abort, never a successful handoff.
    if Abort then Abort() end
end

function LoadingScreen.new(Parent: ScreenGui, Settings: Configuration.Settings, Palette: Theme.Palette,
    OnCompleted: () -> (), OnAborted: () -> ()): LoadingObject
    -- Assets are resolved locally through the same Lucide/custom-asset
    -- utility as the window title icon. A missing logo is genuinely omitted.
    local LogoData = Icons.Get(Settings.Logo)
    local HasTitle = string.find(Settings.Title, "%S") ~= nil
    local HasSubtitle = string.find(Settings.Subtitle, "%S") ~= nil
    local LogoIsLucide = LogoData ~= nil and LogoData.ImageRectSize ~= Vector2.zero

    local Y = 20
    local LogoY = Y
    if LogoData then Y += 68 end
    local TitleY = Y
    if HasTitle then Y += 32 end
    local SubtitleY = Y
    if HasSubtitle then Y += 40 end
    local StatusY = Y + 6
    local TrackY = StatusY + 30
    local Height = TrackY + 8 + 20

    local Root = UI.Create("Frame", {
        Name = "LoadingScreen",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(0.88, 0, 0, Height),
        BackgroundColor3 = Palette.Surface,
        BorderSizePixel = 0,
        Active = true,
        ClipsDescendants = true,
    }, Parent) :: Frame
    UI.Corner(Root, 12)
    UI.Create("UISizeConstraint", {MaxSize = Vector2.new(420, Height)}, Root)
    local Stroke = UI.Stroke(Root, Palette.Accent:Lerp(Palette.Border, 0.7), 1, 0.24)

    -- The card is width-responsive without changing text sizes on normal
    -- mobile screens. Very short viewports scale the whole card to fit.
    -- Entrance/exit offsets and transparency never alter this scale.
    local ViewportScale = UI.Create("UIScale", {Name = "ViewportScale", Scale = 1}, Root) :: UIScale
    local function FitHeight()
        local Viewport = Parent.AbsoluteSize
        if Viewport.Y > 0 then
            ViewportScale.Scale = math.clamp((Viewport.Y - 24) / Height, 0.01, 1)
        else
            ViewportScale.Scale = 1
        end
    end

    local LogoBadge: Frame? = nil
    local Logo: ImageLabel? = nil
    local LogoStroke: UIStroke? = nil
    if LogoData then
        LogoBadge = UI.Create("Frame", {
            Name = "LogoBadge",
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, LogoY),
            Size = UDim2.fromOffset(56, 56),
            BackgroundColor3 = Palette.Input,
            BorderSizePixel = 0,
        }, Root) :: Frame
        UI.Corner(LogoBadge, 14)
        LogoStroke = UI.Stroke(LogoBadge, Palette.Accent:Lerp(Palette.Border, 0.65), 1, 0.2)
        Logo = UI.Create("ImageLabel", {
            Name = "Logo",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(36, 36),
            BackgroundTransparency = 1,
            Image = LogoData.Image,
            ImageRectSize = LogoData.ImageRectSize,
            ImageRectOffset = LogoData.ImageRectOffset,
            ImageColor3 = if LogoIsLucide then Palette.Accent else Color3.new(1, 1, 1),
            ScaleType = Enum.ScaleType.Fit,
        }, LogoBadge) :: ImageLabel
    end

    local Title = UI.Create("TextLabel", {
        Name = "Title",
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, TitleY),
        Size = UDim2.new(1, -40, 0, 28),
        BackgroundTransparency = 1,
        Text = Settings.Title,
        TextColor3 = Palette.Text,
        Font = Enum.Font.GothamBold,
        TextSize = 22,
        TextTruncate = Enum.TextTruncate.AtEnd,
        RichText = false,
        Visible = HasTitle,
    }, Root) :: TextLabel
    local Subtitle = UI.Create("TextLabel", {
        Name = "Subtitle",
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, SubtitleY),
        Size = UDim2.new(1, -40, 0, 36),
        BackgroundTransparency = 1,
        Text = Settings.Subtitle,
        TextColor3 = Palette.Muted,
        Font = Enum.Font.Gotham,
        TextSize = 14,
        TextWrapped = true,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextYAlignment = Enum.TextYAlignment.Top,
        RichText = false,
        Visible = HasSubtitle,
    }, Root) :: TextLabel
    -- Status is literal, single-line, and independent of the progress value.
    local Status = UI.Create("TextLabel", {
        Name = "Status",
        AnchorPoint = Vector2.zero,
        Position = UDim2.new(0, 20, 0, StatusY),
        Size = UDim2.new(1, -104, 0, 22),
        BackgroundTransparency = 1,
        Text = SingleLine(Settings.Message),
        Visible = string.find(Settings.Message, "%S") ~= nil,
        TextWrapped = false,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Palette.Text,
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextTruncate = Enum.TextTruncate.AtEnd,
        RichText = false,
    }, Root) :: TextLabel
    local PercentageLabel = UI.Create("TextLabel", {
        Name = "Percentage",
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -20, 0, StatusY),
        Size = UDim2.fromOffset(56, 22),
        BackgroundTransparency = 1,
        Text = "0%",
        TextColor3 = Palette.Accent,
        TextXAlignment = Enum.TextXAlignment.Right,
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextTruncate = Enum.TextTruncate.AtEnd,
        RichText = false,
        Visible = not Settings.AutoComplete,
    }, Root) :: TextLabel
    local Track = UI.Create("Frame", {
        Name = "ProgressTrack",
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, TrackY),
        Size = UDim2.new(1, -40, 0, 8),
        BackgroundColor3 = Palette.Input,
        BorderSizePixel = 0,
        ClipsDescendants = true,
    }, Root) :: Frame
    UI.Corner(Track, 4)
    local Fill = UI.Create("Frame", {
        Name = "Fill",
        Size = UDim2.fromScale(0, 1),
        BackgroundColor3 = Palette.Accent,
        BorderSizePixel = 0,
        Visible = false,
    }, Track) :: Frame
    UI.Corner(Fill, 4)
    local Segment = UI.Create("Frame", {
        Name = "Indeterminate",
        Position = UDim2.fromScale(0.35, 0),
        Size = UDim2.fromScale(0.3, 1),
        BackgroundColor3 = Palette.Accent,
        BorderSizePixel = 0,
        Visible = Settings.AutoComplete,
    }, Track) :: Frame
    UI.Corner(Segment, 4)

    local MotionValue: NumberValue? = nil
    if Settings.Animations then
        MotionValue = UI.Create("NumberValue", {Name = "MotionAlpha", Value = 0}, Root) :: NumberValue
    end

    FitHeight()
    local Self = setmetatable({
        _publicHandle = nil :: PublicObject?,
        Root = Root, _status = Status, _stroke = Stroke, _message = Settings.Message,
        _progressTrack = Track, _progressFill = Fill, _progressSegment = Segment, _percentageLabel = PercentageLabel,
        _percentage = 0, _indeterminate = Settings.AutoComplete,
        _motionValue = MotionValue, _motionConnection = nil :: RBXScriptConnection?,
        _motionPhase = (if MotionValue then "Entering" else "Visible") :: MotionPhase,
        _fillConnection = nil :: RBXScriptConnection?,
        _title = Title, _subtitle = Subtitle,
        _logoBadge = LogoBadge, _logo = Logo, _logoStroke = LogoStroke,
        _logoIsLucide = LogoIsLucide, _viewportScale = ViewportScale,
        _viewportConnection = nil :: RBXScriptConnection?,
        _settings = table.clone(Settings), _state = "Loading" :: State,
        _startedAt = os.clock(), _completionTask = nil :: thread?,
        _onCompleted = OnCompleted, _onAborted = OnAborted,
        _rootConnection = nil :: RBXScriptConnection?,
        _parentConnection = nil :: RBXScriptConnection?,
        _ownerGui = Parent,
    }, LoadingScreen) :: any
    Self._viewportConnection = Parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        if Self:_isLoading() then FitHeight() end
    end)
    Self._rootConnection = Root.Destroying:Connect(function()
        if not Self:_isLoading() then return end
        -- Do not recursively destroy the instance already being destroyed.
        Self.Root, Self._status, Self._stroke = nil, nil, nil
        Self:_destroy()
    end)
    Self._parentConnection = Root:GetPropertyChangedSignal("Parent"):Connect(function()
        if Self:_isLoading() and not Self:_hasOwner() then Self:_destroy() end
    end)
    -- The size listener only hides a fill once the latest zero target is
    -- reached. It does not schedule callbacks that could outlive retargeting.
    Self._fillConnection = Fill:GetPropertyChangedSignal("Size"):Connect(function()
        if Self:_isLoading() and not Self._indeterminate and Self._percentage == 0
            and Fill.Size.X.Scale <= 0 and Fill.Size.X.Offset == 0 then
            Fill.Visible = false
        end
    end)
    Self:_refreshProgress(false)
    if MotionValue then
        Self._motionConnection = MotionValue:GetPropertyChangedSignal("Value"):Connect(function()
            Self:_applyMotion()
        end)
        Self:_applyMotion()
        Animation.Play(MotionValue, {Value = 1}, ENTER_INFO)
    end
    return Self
end

return LoadingScreen
