
--!strict
-- AstralFlow UI | Components/Toggle.lua

local BaseComponent = require(script.Parent.BaseComponent)

local UI = require(
    script.Parent.Parent.Utilities.Instance
)

local Animation = require(
    script.Parent.Parent.Utilities.Tween
)

local Icons = require(
    script.Parent.Parent.Utilities.Icons
)

local Theme = require(
    script.Parent.Parent.Core.Theme
)

local Toggle = {}

export type Config = BaseComponent.Config & {
    Description: string?,
    Icon: string?,
    Default: boolean?,
    Callback: ((boolean) -> ())?,
}

export type ToggleObject = BaseComponent.ComponentObject & {
    Description: string?,
    Icon: string?,

    GetValue: (ToggleObject) -> boolean,
    SetValue: (ToggleObject, boolean, boolean?) -> boolean,
    Toggle: (ToggleObject, boolean?) -> boolean,

    SetName: (ToggleObject, string) -> (),
    SetDescription: (ToggleObject, string?) -> (),
    SetIcon: (ToggleObject, string?) -> (),
    SetCallback: (ToggleObject, ((boolean) -> ())?) -> (),
}

function Toggle.new(
    Config: Config,
    Parent: Instance,
    Palette: Theme.Palette
): ToggleObject

    -- Configuration validation

    assert(
        type(Config) == "table"
            and type(Config.Name) == "string"
            and #Config.Name > 0,
        "[AstralFlow] Toggle requires a valid name"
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
        Config.Default == nil
            or type(Config.Default) == "boolean",
        "[AstralFlow] Default must be a boolean"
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

    -- Root

    local Root = UI.Create("TextButton", {
        Name = Config.Name .. "Toggle",

        Size = UDim2.new(1, 0, 0, 42),

        BackgroundColor3 = Palette.Input,
        BorderSizePixel = 0,

        Text = "",
        AutoButtonColor = false,

        ClipsDescendants = true,
        Selectable = true,
    }, Parent) :: TextButton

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

        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 12, 0.5, 0),
        Size = UDim2.fromOffset(18, 18),

        BackgroundTransparency = 1,

        ImageColor3 = Palette.Accent,
        ScaleType = Enum.ScaleType.Fit,

        Visible = false,
        Active = false,
    }, Root) :: ImageLabel

    -- Text container

    local TextContainer = UI.Create("Frame", {
        Name = "TextContainer",

        Position = UDim2.fromOffset(12, 0),
        Size = UDim2.new(1, -78, 1, 0),

        BackgroundTransparency = 1,
        BorderSizePixel = 0,

        Active = false,
    }, Root) :: Frame

    local Title = UI.Create("TextLabel", {
        Name = "Title",

        Size = UDim2.fromScale(1, 1),

        BackgroundTransparency = 1,

        Text = Config.Name,
        TextColor3 = Palette.Text,
        TextSize = 13,

        Font = Enum.Font.GothamMedium,

        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,

        Active = false,
    }, TextContainer) :: TextLabel

    local Description = UI.Create("TextLabel", {
        Name = "Description",

        Position = UDim2.fromOffset(0, 29),
        Size = UDim2.new(1, 0, 0, 16),

        BackgroundTransparency = 1,

        Text = Config.Description or "",
        TextColor3 = Palette.Muted,
        TextSize = 11,

        Font = Enum.Font.Gotham,

        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,

        Visible = false,
        Active = false,
    }, TextContainer) :: TextLabel

    -- Switch track

    local Track = UI.Create("Frame", {
        Name = "Track",

        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -12, 0.5, 0),
        Size = UDim2.fromOffset(42, 24),

        BackgroundColor3 = Palette.Border,
        BorderSizePixel = 0,

        Active = false,
    }, Root) :: Frame

    UI.Corner(Track, 12)

    -- Switch knob

    local Knob = UI.Create("Frame", {
        Name = "Knob",

        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 12, 0.5, 0),
        Size = UDim2.fromOffset(18, 18),

        BackgroundColor3 = Palette.Muted,
        BorderSizePixel = 0,

        Active = false,
    }, Track) :: Frame

    UI.Corner(Knob, 9)

    -- Base component

    local Object = BaseComponent.new(
        Config,
        "Toggle",
        Root,
        Palette
    ) :: any

    Object.Description = Config.Description
    Object.Icon = Config.Icon

    -- Private state

    local Value = Config.Default == true
    local Callback = Config.Callback
    local Hovered = false

    -- Layout management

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
            if HasDescription then 58 else (if Compact then 48 else 42)
        )

        TextContainer.Position =
            UDim2.fromOffset(TextOffset, 0)

        TextContainer.Size = UDim2.new(
            1, -TextOffset - 66,
            1, 0
        )

        Title.Position = if HasDescription
            then UDim2.fromOffset(0, 10)
            else UDim2.fromOffset(0, 0)

        Title.Size = if HasDescription
            then UDim2.new(1, 0, 0, 18)
            else UDim2.fromScale(1, 1)

        Description.Visible = HasDescription
    end

    -- Animation helper

    local function Apply(
        Target: Instance,
        Properties: Animation.Properties,
        Animated: boolean
    )
        if Animated then
            Animation.Play(
                Target,
                Properties,
                "Fast"
            )
        else
            Animation.Cancel(Target)

            for Property, PropertyValue in pairs(Properties) do
                (Target :: any)[Property] = PropertyValue
            end
        end
    end

    -- Row appearance

    local function UpdateRow(Animated: boolean)
        if Object:IsDestroyed() then return end

        local Colors = Object:GetPalette()
        local Enabled = Object:IsEnabled()

        Apply(Root, {
            BackgroundColor3 = if Enabled and Hovered
                then Colors.Hover
                else Colors.Input,
        }, Animated)

        Apply(Stroke, {
            Color = if Enabled and Hovered
                then Colors.Accent:Lerp(Colors.Border, 0.45)
                else Colors.Border,
        }, Animated)

        Apply(Title, {
            TextColor3 = if Enabled
                then Colors.Text
                else Colors.Muted,
        }, Animated)

        Apply(Description, {
            TextColor3 = Colors.Muted,

            TextTransparency = if Enabled
                then 0
                else 0.35,
        }, Animated)

        Apply(Icon, {
            ImageColor3 = if Enabled
                then Colors.Accent
                else Colors.Muted,
        }, Animated)
    end

    -- Switch appearance

    local function UpdateSwitch(Animated: boolean)
        if Object:IsDestroyed() then return end

        local Colors = Object:GetPalette()
        local Enabled = Object:IsEnabled()

        local TrackColor = if Value
            then Colors.Accent
            else Colors.Border

        if not Enabled then
            TrackColor = TrackColor:Lerp(
                Colors.Input,
                0.55
            )
        end

        local KnobColor = if Value
            then Colors.AccentText
            else Colors.Muted

        if not Enabled then
            KnobColor = KnobColor:Lerp(
                Colors.Input,
                0.35
            )
        end

        Apply(Track, {
            BackgroundColor3 = TrackColor,
        }, Animated)

        Apply(Knob, {
            Position = UDim2.new(
                0,
                if Value then 30 else 12,
                0.5,
                0
            ),

            BackgroundColor3 = KnobColor,
        }, Animated)
    end

    -- Value management

    function Object:GetValue(): boolean
        return Value
    end

    function Object:SetValue(
        NewValue: boolean,
        Silent: boolean?
    ): boolean

        if self:IsDestroyed() then
            return false
        end

        assert(
            type(NewValue) == "boolean",
            "[AstralFlow] Toggle value must be a boolean"
        )

        assert(
            Silent == nil or type(Silent) == "boolean",
            "[AstralFlow] Silent must be a boolean"
        )

        if Value == NewValue then
            return false
        end

        Value = NewValue

        UpdateSwitch(true)

        if not Silent then
            self:_invokeCallback(
                Callback,
                Value
            )
        end

        return true
    end

    function Object:Toggle(
        Silent: boolean?
    ): boolean

        return self:SetValue(
            not Value,
            Silent
        )
    end

    -- Dynamic text and icon methods

    function Object:SetName(Name: string)
        if self:IsDestroyed() then return end

        assert(
            type(Name) == "string" and #Name > 0,
            "[AstralFlow] Invalid toggle name"
        )

        self.Name = Name

        Root.Name = Name .. "Toggle"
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
        NewCallback: ((boolean) -> ())?
    )
        if self:IsDestroyed() then return end

        assert(
            NewCallback == nil
                or type(NewCallback) == "function",
            "[AstralFlow] Callback must be a function"
        )

        Callback = NewCallback
    end

    -- Theme integration
    -- Direct updates prevent the issue found in Stage 8.2.

    Object:_setThemeHandler(function()
        UpdateRow(false)
        UpdateSwitch(false)
    end)

    -- Enabled state integration

    Object:_setEnabledHandler(function(Enabled: boolean)
        Root.Interactable = Enabled
        Root.Selectable = Enabled

        if not Enabled then
            Hovered = false
        end

        UpdateRow(false)
        UpdateSwitch(false)
    end)

    -- Hover feedback

    Object:_trackConnection(
        Root.MouseEnter:Connect(function()
            if not Object:IsEnabled() then return end

            Hovered = true

            UpdateRow(true)
        end)
    )

    Object:_trackConnection(
        Root.MouseLeave:Connect(function()
            Hovered = false

            UpdateRow(true)
        end)
    )

    -- User interaction

    Object:_trackConnection(
        Root.Activated:Connect(function()
            if not Object:IsEnabled() then return end

            Object:Toggle()
        end)
    )

    -- Release callback on destruction

    local BaseDestroy = Object._dispose

    function Object:_dispose(DestroyRoot: boolean)
        Callback = nil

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

    UpdateRow(false)
    UpdateSwitch(false)

    return Object :: ToggleObject
end

return Toggle
