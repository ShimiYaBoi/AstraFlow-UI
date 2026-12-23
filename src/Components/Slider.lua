
--!strict
-- AstralFlow UI | Components/Slider.lua

local UserInputService = game:GetService("UserInputService")
local InteractionManager=require(script.Parent.Parent.Core.InteractionManager)
local Dialog=require(script.Parent.Parent.Overlays.Dialog)
local TextEntry=require(script.Parent.Parent.Utilities.TextEntry)

local BaseComponent = require(script.Parent.BaseComponent)

local UI = require(
    script.Parent.Parent.Utilities.Instance
)

local Icons = require(
    script.Parent.Parent.Utilities.Icons
)

local Theme = require(
    script.Parent.Parent.Core.Theme
)

local Slider = {}

export type Config = BaseComponent.Config & {
    Description: string?,
    Icon: string?,

    Min: number?,
    Max: number?,
    Default: number?,
    Increment: number?,

    Suffix: string?,

    Callback: ((number) -> ())?,
}

export type SliderObject = BaseComponent.ComponentObject & {
    Description: string?,
    Icon: string?,

    GetValue: (SliderObject) -> number,
    SetValue: (SliderObject, number, boolean?) -> boolean,

    GetRange: (SliderObject) -> (number, number),
    SetRange: (SliderObject, number, number, boolean?) -> (),

    GetIncrement: (SliderObject) -> number,
    SetIncrement: (SliderObject, number, boolean?) -> (),

    SetSuffix: (SliderObject, string) -> (),

    SetName: (SliderObject, string) -> (),
    SetDescription: (SliderObject, string?) -> (),
    SetIcon: (SliderObject, string?) -> (),
    SetCallback: (SliderObject, ((number) -> ())?) -> (),
}

-- Numerical utilities

local function IsFinite(Value: any): boolean
    return type(Value) == "number"
        and Value == Value
        and math.abs(Value) < math.huge
end

local function ValidateRange(
    Min: number,
    Max: number,
    Increment: number
)
    assert(
        IsFinite(Min) and IsFinite(Max),
        "[AstralFlow] Slider range must contain finite numbers"
    )

    assert(
        Min < Max and IsFinite(Max - Min),
        "[AstralFlow] Slider Min must be less than Max"
    )

    assert(
        IsFinite(Increment) and Increment > 0,
        "[AstralFlow] Increment must be a positive number"
    )

    assert(
        (Max - Min) / Increment <= 1e12,
        "[AstralFlow] Slider increment is too small for this range"
    )
end

local function ValidateSilent(Silent: boolean?)
    assert(
        Silent == nil or type(Silent) == "boolean",
        "[AstralFlow] Silent must be a boolean"
    )
end

local function Normalize(
    Value: number,
    Min: number,
    Max: number,
    Increment: number
): number

    local Clamped = math.clamp(Value, Min, Max)

    -- Preserve both endpoints.

    if Clamped == Min then
        return Min
    end

    if Clamped == Max then
        return Max
    end

    local Steps = math.round(
        (Clamped - Min) / Increment
    )

    local Snapped = math.clamp(
        Min + Steps * Increment,
        Min,
        Max
    )

    -- Max is also a valid endpoint when the range
    -- is not evenly divisible by Increment.

    if Max - Clamped < math.abs(Snapped - Clamped) then
        Snapped = Max
    end

    if Snapped == Min or Snapped == Max then
        return Snapped
    end

    -- Reduce floating-point display artifacts.

    return math.clamp(
        tonumber(string.format("%.15g", Snapped)) or Snapped,
        Min,
        Max
    )
end

function Slider.new(
    Config: Config,
    Parent: Instance,
    Palette: Theme.Palette
): SliderObject

    -- Configuration validation

    assert(
        type(Config) == "table"
            and type(Config.Name) == "string"
            and #Config.Name > 0,
        "[AstralFlow] Slider requires a valid name"
    )

    assert(
        Config.Description == nil
            or type(Config.Description) == "string",
        "[AstralFlow] Description must be a string"
    )

    assert(
        Config.Icon == nil
            or type(Config.Icon) == "string",
        "[AstralFlow] Icon must be a string"
    )

    assert(
        Config.Suffix == nil
            or type(Config.Suffix) == "string",
        "[AstralFlow] Suffix must be a string"
    )

    assert(
        Config.Callback == nil
            or type(Config.Callback) == "function",
        "[AstralFlow] Callback must be a function"
    )

    assert(
        Config.Enabled == nil
            or type(Config.Enabled) == "boolean",
        "[AstralFlow] Enabled must be a boolean"
    )

    assert(
        Config.Visible == nil
            or type(Config.Visible) == "boolean",
        "[AstralFlow] Visible must be a boolean"
    )

    local Min = if Config.Min == nil
        then 0
        else Config.Min

    local Max = if Config.Max == nil
        then 100
        else Config.Max

    local Increment = if Config.Increment == nil
        then 1
        else Config.Increment

    ValidateRange(Min, Max, Increment)

    local Default = if Config.Default == nil
        then Min
        else Config.Default

    assert(
        IsFinite(Default),
        "[AstralFlow] Default must be a finite number"
    )

    -- Private state

    local Value = Normalize(
        Default,
        Min,
        Max,
        Increment
    )

    local Suffix = Config.Suffix or ""
    local Callback = Config.Callback

    local Hovered = false
    local DragInput: any = nil
    local EditingValue = false


    -- Root

    local Root = UI.Create("Frame", {
        Name = Config.Name .. "Slider",

        Size = UDim2.new(1, 0, 0, 70),

        BackgroundColor3 = Palette.Input,
        BorderSizePixel = 0,

        ClipsDescendants = true,
    }, Parent) :: Frame

    UI.Corner(Root, 7)

    local Stroke = UI.Stroke(
        Root,
        Palette.Border,
        1,
        0.2
    )

    -- Left icon

    local Icon = UI.Create("ImageLabel", {
        Name = "Icon",

        Position = UDim2.fromOffset(12, 12),
        Size = UDim2.fromOffset(18, 18),

        BackgroundTransparency = 1,

        ImageColor3 = Palette.Accent,
        ScaleType = Enum.ScaleType.Fit,

        Visible = false,
        Active = false,
    }, Root) :: ImageLabel

    -- Title and description

    local TextContainer = UI.Create("Frame", {
        Name = "TextContainer",

        Position = UDim2.fromOffset(12, 10),
        Size = UDim2.new(1, -100, 0, 36),

        BackgroundTransparency = 1,
        BorderSizePixel = 0,
    }, Root) :: Frame

    local Title = UI.Create("TextLabel", {
        Name = "Title",

        Size = UDim2.new(1, 0, 0, 18),

        BackgroundTransparency = 1,

        Text = Config.Name,
        TextColor3 = Palette.Text,
        TextSize = 13,

        Font = Enum.Font.GothamMedium,

        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, TextContainer) :: TextLabel

    local Description = UI.Create("TextLabel", {
        Name = "Description",

        Position = UDim2.fromOffset(0, 19),
        Size = UDim2.new(1, 0, 0, 16),

        BackgroundTransparency = 1,

        Text = Config.Description or "",
        TextColor3 = Palette.Muted,
        TextSize = 11,

        Font = Enum.Font.Gotham,

        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,

        Visible = false,
    }, TextContainer) :: TextLabel

    -- Numerical value display


    -- Editable numerical value display

    local ValueLabel = UI.Create("TextBox", {
        Name = "ValueLabel",

        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -12, 0, 10),
        Size = UDim2.fromOffset(70, 22),

        BackgroundColor3 = Palette.Border,
        BorderSizePixel = 0,

        Text = "",
        TextColor3 = Palette.Text,
        TextSize = 12,

        Font = Enum.Font.GothamMedium,

        TextXAlignment = Enum.TextXAlignment.Center,

        ClearTextOnFocus = false,
        MultiLine = false,
        TextEditable = true,

        ClipsDescendants = true,
    }, Root) :: TextBox
    UI.Corner(ValueLabel, 5)

    -- Larger invisible input area for mouse and touch

    local Hitbox = UI.Create("TextButton", {
        Name = "Hitbox",

        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 12, 1, -20),
        Size = UDim2.new(1, -24, 0, 24),

        BackgroundTransparency = 1,
        BorderSizePixel = 0,

        Text = "",
        AutoButtonColor = false,

        Active = true,
        Selectable = false,
    }, Root) :: TextButton

    -- Slider track

    local Track = UI.Create("Frame", {
        Name = "Track",

        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 7, 0.5, 0),
        Size = UDim2.new(1, -14, 0, 6),

        BackgroundColor3 = Palette.Border,
        BorderSizePixel = 0,

        Active = false,
    }, Hitbox) :: Frame

    UI.Corner(Track, 3)

    -- Progress fill

    local Fill = UI.Create("Frame", {
        Name = "Fill",

        Size = UDim2.fromScale(0, 1),

        BackgroundColor3 = Palette.Accent,
        BorderSizePixel = 0,

        Active = false,
    }, Track) :: Frame

    UI.Corner(Fill, 3)

    -- Draggable knob

    local Knob = UI.Create("Frame", {
        Name = "Knob",

        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.fromOffset(14, 14),

        BackgroundColor3 = Palette.Accent,
        BorderSizePixel = 0,

        Active = false,
    }, Track) :: Frame

    UI.Corner(Knob, 7)

    local KnobCenter = UI.Create("Frame", {
        Name = "Center",

        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(6, 6),

        BackgroundColor3 = Palette.AccentText,
        BorderSizePixel = 0,

        Active = false,
    }, Knob) :: Frame

    UI.Corner(KnobCenter, 3)

    -- Range labels

    local MinLabel = UI.Create("TextLabel", {
        Name = "MinLabel",

        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 12, 1, -5),
        Size = UDim2.new(0.5, -12, 0, 14),

        BackgroundTransparency = 1,

        Text = "",
        TextColor3 = Palette.Muted,
        TextSize = 10,

        Font = Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, Root) :: TextLabel

    local MaxLabel = UI.Create("TextLabel", {
        Name = "MaxLabel",

        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -12, 1, -5),
        Size = UDim2.new(0.5, -12, 0, 14),

        BackgroundTransparency = 1,

        Text = "",
        TextColor3 = Palette.Muted,
        TextSize = 10,

        Font = Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Right,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, Root) :: TextLabel

    -- Base component

    local Object = BaseComponent.new(
        Config,
        "Slider",
        Root,
        Palette
    ) :: any

    Object.Description = Config.Description
    Object.Icon = Config.Icon

    -- Layout

    local CompactHost = UI.CompactHost(Parent)
    local function UpdateLayout()
        local Compact = CompactHost ~= nil and CompactHost:GetAttribute("AstralFlowCompact") == true
        if Object:IsDestroyed() then return end

        local HasDescription =
            Object.Description ~= nil
            and Object.Description ~= ""

        local TextOffset = if Icon.Visible
            then 38
            else 12

        Root.Size = UDim2.new(
            1, 0, 0,
            (if HasDescription then 86 else 70) + (if Compact then 38 else 0)
        )

        TextContainer.Position =
            UDim2.fromOffset(TextOffset, 10)

        TextContainer.Size = UDim2.new(
            1, -TextOffset - 90,
            0, 36
        )

        Hitbox.Size = UDim2.new(1, -24, 0, if Compact then 44 else 24)
        ValueLabel.Size = UDim2.fromOffset(70, if Compact then 34 else 22)
        Track.Size = UDim2.new(1, -14, 0, if Compact then 8 else 6)
        Knob.Size = UDim2.fromOffset(if Compact then 20 else 14, if Compact then 20 else 14)
        Description.Visible = HasDescription
    end

    -- Number formatting

    local function FormatNumber(Number: number): string
        return string.format("%.15g", Number)
    end

    -- Immediate value rendering

    local function UpdateValueVisual()
        if Object:IsDestroyed() then return end

        local Alpha = math.clamp(
            (Value - Min) / (Max - Min),
            0,
            1
        )

        Fill.Size = UDim2.fromScale(Alpha, 1)

        Knob.Position = UDim2.fromScale(
            Alpha,
            0.5
        )

        if not EditingValue then
            ValueLabel.Text = FormatNumber(Value) .. Suffix
        end

        MinLabel.Text = FormatNumber(Min)
        MaxLabel.Text = FormatNumber(Max)
    end

    -- Theme and interaction appearance

    local function UpdateColors()
        if Object:IsDestroyed() then return end

        local Colors = Object:GetPalette()
        local Enabled = Object:IsEnabled()

        local Highlighted = Enabled
            and (Hovered or DragInput ~= nil)

        Root.BackgroundColor3 = if Highlighted
            then Colors.Hover
            else Colors.Input

        Stroke.Color = if Highlighted
            then Colors.Accent:Lerp(Colors.Border, 0.45)
            else Colors.Border

        Title.TextColor3 = if Enabled
            then Colors.Text
            else Colors.Muted

        Description.TextColor3 = Colors.Muted

        Description.TextTransparency = if Enabled
            then 0
            else 0.35

        Icon.ImageColor3 = if Enabled
            then Colors.Accent
            else Colors.Muted

        ValueLabel.BackgroundColor3 = Colors.Border

        ValueLabel.TextColor3 = if Enabled
            then Colors.Text
            else Colors.Muted

        Track.BackgroundColor3 = Colors.Border

        local Accent = if Enabled
            then Colors.Accent
            else Colors.Accent:Lerp(Colors.Input, 0.55)

        Fill.BackgroundColor3 = Accent
        Knob.BackgroundColor3 = Accent

        KnobCenter.BackgroundColor3 = Colors.AccentText

        MinLabel.TextColor3 = Colors.Muted
        MaxLabel.TextColor3 = Colors.Muted
    end

    -- Value management

    function Object:GetValue(): number
        return Value
    end

    function Object:SetValue(
        NewValue: number,
        Silent: boolean?
    ): boolean

        if self:IsDestroyed() then
            return false
        end

        assert(
            IsFinite(NewValue),
            "[AstralFlow] Slider value must be a finite number"
        )

        ValidateSilent(Silent)

        local Normalized = Normalize(
            NewValue,
            Min,
            Max,
            Increment
        )

        if Normalized == Value then
            return false
        end

        Value = Normalized

        UpdateValueVisual()

        if not Silent then
            self:_invokeCallback(Callback, Value)
        end

        return true
    end

    -- Range management

    function Object:GetRange(): (number, number)
        return Min, Max
    end

    function Object:SetRange(
        NewMin: number,
        NewMax: number,
        Silent: boolean?
    )
        if self:IsDestroyed() then return end

        ValidateRange(NewMin, NewMax, Increment)
        ValidateSilent(Silent)

        Min = NewMin
        Max = NewMax

        local Changed = self:SetValue(Value, Silent)

        -- The range can change without changing Value.

        if not Changed then
            UpdateValueVisual()
        end
    end

    -- Increment management

    function Object:GetIncrement(): number
        return Increment
    end

    function Object:SetIncrement(
        NewIncrement: number,
        Silent: boolean?
    )
        if self:IsDestroyed() then return end

        ValidateRange(Min, Max, NewIncrement)
        ValidateSilent(Silent)

        Increment = NewIncrement

        self:SetValue(Value, Silent)
    end

    -- Dynamic appearance methods

    function Object:SetSuffix(NewSuffix: string)
        if self:IsDestroyed() then return end

        assert(
            type(NewSuffix) == "string",
            "[AstralFlow] Suffix must be a string"
        )

        Suffix = NewSuffix

        UpdateValueVisual()
    end

    function Object:SetName(Name: string)
        if self:IsDestroyed() then return end

        assert(
            type(Name) == "string" and #Name > 0,
            "[AstralFlow] Invalid slider name"
        )

        self.Name = Name

        Root.Name = Name .. "Slider"
        Title.Text = Name
    end

    function Object:SetDescription(
        NewDescription: string?
    )
        if self:IsDestroyed() then return end

        assert(
            NewDescription == nil
                or type(NewDescription) == "string",
            "[AstralFlow] Description must be a string"
        )

        self.Description = NewDescription

        Description.Text = NewDescription or ""

        UpdateLayout()
    end

    function Object:SetIcon(NewIcon: string?)
        if self:IsDestroyed() then return end

        assert(
            NewIcon == nil or type(NewIcon) == "string",
            "[AstralFlow] Icon must be a string"
        )

        self.Icon = NewIcon

        local Data = Icons.Get(NewIcon)

        Icon.Image = if Data
            then Data.Image
            else ""

        Icon.ImageRectSize = if Data
            then Data.ImageRectSize
            else Vector2.zero

        Icon.ImageRectOffset = if Data
            then Data.ImageRectOffset
            else Vector2.zero

        Icon.Visible = Data ~= nil

        UpdateLayout()
    end

    function Object:SetCallback(
        NewCallback: ((number) -> ())?
    )
        if self:IsDestroyed() then return end

        assert(
            NewCallback == nil
                or type(NewCallback) == "function",
            "[AstralFlow] Callback must be a function"
        )

        Callback = NewCallback
    end

    -- The active interaction lease restores all scroll ancestors.
    local function StopDragging()
        DragInput = nil
        InteractionManager.Release(Object)
        UpdateColors()
    end

    -- Check visibility through the GUI hierarchy.

    local function IsEffectivelyVisible(): boolean
        local Current: Instance? = Root

        while Current do
            if Current:IsA("GuiObject")
                and not Current.Visible
            then
                return false
            end

            if Current:IsA("ScreenGui")
                and not Current.Enabled
            then
                return false
            end

            Current = Current.Parent
        end

        return Root:IsDescendantOf(game)
    end

    local function CanEdit(): boolean
        return not Object:IsDestroyed() and Object:IsEnabled()
            and IsEffectivelyVisible() and not Dialog._hasMountedModal()
    end

    local function CancelValueFocus()
        EditingValue=false
        if ValueLabel:IsFocused() then ValueLabel:ReleaseFocus(false) end
        UpdateValueVisual()
    end

    -- Convert pointer position to numerical value.

    local function UpdateFromPosition(X: number)
        if not Object:IsEnabled()
            or not IsEffectivelyVisible()
        then
            StopDragging()
            return
        end

        local Width = Track.AbsoluteSize.X

        if Width <= 0 then
            return
        end

        local Alpha = math.clamp(
            (X - Track.AbsolutePosition.X) / Width,
            0,
            1
        )

        local NewValue = Min + Alpha * (Max - Min)

        Object:SetValue(NewValue)
    end

    -- Theme integration

    Object:_setThemeHandler(function()
        UpdateColors()
        UpdateValueVisual()
    end)

    -- Enabled state integration


    Object:_setEnabledHandler(function(Enabled: boolean)
        Hitbox.Interactable = Enabled

        ValueLabel.TextEditable = Enabled
        ValueLabel.Interactable = Enabled

        if not Enabled then
            Hovered = false

            if EditingValue then
                EditingValue = false

                ValueLabel:ReleaseFocus()
                UpdateValueVisual()
            end

            StopDragging()
        end

        UpdateColors()
    end)


    -- Visibility integration

    local BaseSetVisible = Object.SetVisible

    function Object:SetVisible(Visible: boolean)
        BaseSetVisible(self, Visible)

        if not Visible and not self:IsDestroyed() then
            EditingValue = false

            ValueLabel:ReleaseFocus()

            StopDragging()
            UpdateValueVisual()
        end
    end

    -- Hover feedback

    Object:_trackConnection(
        Root.MouseEnter:Connect(function()
            if not Object:IsEnabled() then return end

            Hovered = true
            UpdateColors()
        end)
    )

    Object:_trackConnection(
        Root.MouseLeave:Connect(function()
            Hovered = false
            UpdateColors()
        end)
    )


-- Manual value entry

Object:_trackConnection(
    ValueLabel.Focused:Connect(function()
        if not ValueLabel:IsFocused() then return end
        if not CanEdit() then
            CancelValueFocus()
            return
        end

        StopDragging()

        EditingValue = true

        -- Remove suffix while editing.
        ValueLabel.Text = FormatNumber(Value)

        -- Select the entire number.
        ValueLabel.CursorPosition = #ValueLabel.Text + 1
        ValueLabel.SelectionStart = 1
    end)
)

    Object:_trackConnection(
        ValueLabel.FocusLost:Connect(function()
            local WasEditing = EditingValue

            EditingValue = false

            if Object:IsDestroyed() then
                return
            end

            if WasEditing and CanEdit() then
                local EnteredValue = tonumber(ValueLabel.Text)

                if EnteredValue ~= nil
                    and IsFinite(EnteredValue)
                then
                    Object:SetValue(EnteredValue)
                end
            end

            -- Restore formatted text even when the input
            -- was invalid or the value did not change.

            UpdateValueVisual()
        end)
    )


    TextEntry.Watch(ValueLabel,CanEdit,CancelValueFocus,function(Connection)
        Object:_trackConnection(Connection)
    end)

    local function CanDrag(): boolean
        return not Object:IsDestroyed() and Object:IsEnabled()
            and IsEffectivelyVisible() and not Dialog._hasMountedModal()
    end
    -- Internal seams shared by real input and automated tests.
    function Object:_beginSliderDrag(Pointer: any,Touch: boolean,X: number): boolean
        if DragInput~=nil or not CanDrag() then return false end
        if not InteractionManager.Claim(Object,Pointer,Touch,StopDragging,CanDrag) then return false end
        DragInput=Pointer
        if Touch and not InteractionManager.LockScrolling(Object,Root) then
            StopDragging()
            return false
        end
        UpdateColors()
        UpdateFromPosition(X)
        return true
    end
    function Object:_moveSliderDrag(Pointer: any,MouseMovement: boolean,X: number): boolean
        if not InteractionManager.MatchesMove(Object,Pointer,MouseMovement) then return false end
        UpdateFromPosition(X)
        return true
    end
    function Object:_endSliderDrag(Pointer: any,MouseRelease: boolean): boolean
        if not InteractionManager.MatchesEnd(Object,Pointer,MouseRelease) then return false end
        StopDragging()
        return true
    end
    function Object:_isSliderDragging(): boolean return DragInput~=nil end
    Object:_trackConnection(Hitbox.InputBegan:Connect(function(Input)
        local T=Input.UserInputType
        if T==Enum.UserInputType.MouseButton1 or T==Enum.UserInputType.Touch then
            Object:_beginSliderDrag(Input,T==Enum.UserInputType.Touch,Input.Position.X)
        end
    end))
    Object:_trackConnection(UserInputService.InputChanged:Connect(function(Input)
        if Input.UserInputType==Enum.UserInputType.MouseMovement or Input.UserInputType==Enum.UserInputType.Touch then
            Object:_moveSliderDrag(Input,Input.UserInputType==Enum.UserInputType.MouseMovement,Input.Position.X)
        end
    end))
    Object:_trackConnection(UserInputService.InputEnded:Connect(function(Input)
        Object:_endSliderDrag(Input,Input.UserInputType==Enum.UserInputType.MouseButton1)
    end))

    -- Cleanup

    local BaseDestroy = Object._dispose

    function Object:_dispose(DestroyRoot: boolean)
        if self:IsDestroyed() then return end

        Callback = nil
        EditingValue = false

        ValueLabel:ReleaseFocus()

        StopDragging()

        BaseDestroy(self, DestroyRoot)
    end

    -- Initial appearance

    if CompactHost then
        Object:_trackConnection(CompactHost:GetAttributeChangedSignal("AstralFlowCompact"):Connect(function()
            if not Object:IsDestroyed() then UpdateLayout() end
        end))
    end
    Object:SetIcon(Config.Icon)
    Object:SetDescription(Config.Description)

    UpdateColors()
    UpdateValueVisual()

    return Object :: SliderObject
end

return Slider