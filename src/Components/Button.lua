
--!strict
-- AstralFlow UI | Components/Button.lua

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

local UserInputService = game:GetService("UserInputService")

local Button = {}

export type Config = BaseComponent.Config & {
    Description: string?,
    Icon: string?,
    Callback: (() -> ())?,
}

export type ButtonObject = BaseComponent.ComponentObject & {
    Description: string?,
    Icon: string?,

    SetName: (ButtonObject, string) -> (),
    SetDescription: (ButtonObject, string?) -> (),
    SetIcon: (ButtonObject, string?) -> (),
    SetCallback: (ButtonObject, (() -> ())?) -> (),
    Fire: (ButtonObject) -> boolean,
}

function Button.new(
    Config: Config,
    Parent: Instance,
    Palette: Theme.Palette
): ButtonObject

    -- Validate configuration before creating instances.

    assert(
        type(Config) == "table"
            and type(Config.Name) == "string"
            and #Config.Name > 0,
        "[AstralFlow] Button requires a valid name"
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

    -- Root button

    local Root = UI.Create("TextButton", {
        Name = Config.Name .. "Button",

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
        Size = UDim2.new(1, -44, 1, 0),

        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Active = false,
    }, Root) :: Frame

    -- Title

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

    -- Description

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

    -- Right arrow

    local ArrowData = Icons.Get("chevron-right")

    local Arrow = UI.Create("ImageLabel", {
        Name = "Arrow",

        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -12, 0.5, 0),
        Size = UDim2.fromOffset(16, 16),

        BackgroundTransparency = 1,

        Image = if ArrowData
            then ArrowData.Image
            else "",

        ImageRectSize = if ArrowData
            then ArrowData.ImageRectSize
            else Vector2.zero,

        ImageRectOffset = if ArrowData
            then ArrowData.ImageRectOffset
            else Vector2.zero,

        ImageColor3 = Palette.Muted,
        ScaleType = Enum.ScaleType.Fit,

        Visible = ArrowData ~= nil,
        Active = false,
    }, Root) :: ImageLabel

    -- Shared component foundation

    local Object = BaseComponent.new(
        Config,
        "Button",
        Root,
        Palette
    ) :: any

    Object.Description = Config.Description
    Object.Icon = Config.Icon

    local Callback = Config.Callback

    local Hovered = false
    local Pressed = false

    local PressInput: InputObject? = nil

    -- Layout management

    local CompactHost = UI.CompactHost(Parent)
    local function UpdateLayout()
        local Compact = CompactHost ~= nil and CompactHost:GetAttribute("AstralFlowCompact") == true
        if Object:IsDestroyed() then return end

        local HasDescription =
            Object.Description ~= nil
            and Object.Description ~= ""

        local HasIcon = Icon.Visible

        local TextOffset = if HasIcon
            then 38
            else 12

        Root.Size = UDim2.new(
            1, 0, 0,
            if HasDescription then 58 else (if Compact then 48 else 42)
        )

        TextContainer.Position =
            UDim2.fromOffset(TextOffset, 0)

        TextContainer.Size = UDim2.new(
            1, -TextOffset - 32,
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

    -- Visual state management

    local function UpdateVisual(Animated: boolean)
        if Object:IsDestroyed() then return end

        local Colors = Object:GetPalette()
        local Enabled = Object:IsEnabled()

        local BackgroundColor = if not Enabled
            then Colors.Input
            elseif Pressed
                then Colors.Hover:Lerp(Colors.Accent, 0.16)
            elseif Hovered
                then Colors.Hover
            else Colors.Input

        local BorderColor = if Enabled
            and (Hovered or Pressed)
            then Colors.Accent:Lerp(Colors.Border, 0.45)
            else Colors.Border

        local function Apply(
            Target: Instance,
            Properties: Animation.Properties
        )
            if Animated then
                Animation.Play(
                    Target,
                    Properties,
                    "Fast"
                )
            else
                Animation.Cancel(Target)

                for Property, Value in pairs(Properties) do
                    (Target :: any)[Property] = Value
                end
            end
        end

        Apply(Root, {
            BackgroundColor3 = BackgroundColor,
        })

        Apply(Stroke, {
            Color = BorderColor,
        })

        Apply(Title, {
            TextColor3 = if Enabled
                then Colors.Text
                else Colors.Muted,
        })

        Apply(Description, {
            TextColor3 = Colors.Muted,
            TextTransparency = if Enabled
                then 0
                else 0.35,
        })

        Apply(Icon, {
            ImageColor3 = if Enabled
                then Colors.Accent
                else Colors.Muted,
        })

        Apply(Arrow, {
            ImageColor3 = if Enabled and Hovered
                then Colors.Accent
                else Colors.Muted,

            ImageTransparency = if Enabled
                then 0
                else 0.35,
        })
    end

    -- Button-specific public methods

    function Object:SetName(Name: string)
        if self:IsDestroyed() then return end

        assert(
            type(Name) == "string" and #Name > 0,
            "[AstralFlow] Invalid button name"
        )

        self.Name = Name

        Root.Name = Name .. "Button"
        Title.Text = Name
    end

    function Object:SetDescription(Value: string?)
        if self:IsDestroyed() then return end

        assert(
            Value == nil or type(Value) == "string",
            "[AstralFlow] Description must be a string"
        )

        self.Description = Value

        Description.Text = Value or ""

        UpdateLayout()
    end

    function Object:SetIcon(Value: string?)
        if self:IsDestroyed() then return end

        assert(
            Value == nil or type(Value) == "string",
            "[AstralFlow] Icon must be a string"
        )

        self.Icon = Value

        local Data = Icons.Get(Value)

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

    function Object:SetCallback(Value: (() -> ())?)
        if self:IsDestroyed() then return end

        assert(
            Value == nil or type(Value) == "function",
            "[AstralFlow] Callback must be a function"
        )

        Callback = Value
    end

    function Object:Fire(): boolean
        return self:_invoke(Callback)
    end

    -- Theme integration

    Object:_setThemeHandler(function()
        UpdateVisual(false)
    end)

    -- Enabled state integration

    Object:_setEnabledHandler(function(Enabled: boolean)
        Root.Interactable = Enabled
        Root.Selectable = Enabled

        if not Enabled then
            Hovered = false
            Pressed = false
            PressInput = nil
        end

        UpdateVisual(true)
    end)

    -- Hover events

    Object:_trackConnection(
        Root.MouseEnter:Connect(function()
            if not Object:IsEnabled() then return end

            Hovered = true

            UpdateVisual(true)
        end)
    )

    Object:_trackConnection(
        Root.MouseLeave:Connect(function()
            Hovered = false
            Pressed = false

            UpdateVisual(true)
        end)
    )

    -- Mouse and touch press feedback

    Object:_trackConnection(
        Root.InputBegan:Connect(function(Input)
            if not Object:IsEnabled() then return end

            if Input.UserInputType
                == Enum.UserInputType.MouseButton1
                or Input.UserInputType
                == Enum.UserInputType.Touch
            then
                PressInput = Input
                Pressed = true

                UpdateVisual(true)
            end
        end)
    )

    -- Release even when the pointer leaves the button.

    Object:_trackConnection(
        UserInputService.InputEnded:Connect(function(Input)
            if PressInput == nil then return end

            if Input == PressInput
                or (
                    PressInput.UserInputType
                        == Enum.UserInputType.MouseButton1
                    and Input.UserInputType
                        == Enum.UserInputType.MouseButton1
                )
            then
                PressInput = nil
                Pressed = false

                UpdateVisual(true)
            end
        end)
    )

    -- Activated supports mouse, touch and gamepad.

    Object:_trackConnection(
        Root.Activated:Connect(function()
            if not Object:IsEnabled() then return end

            Pressed = false
            PressInput = nil

            UpdateVisual(true)

            Object:Fire()
        end)
    )

    -- Release the user callback during destruction.

    local BaseDestroy = Object._dispose

    function Object:_dispose(DestroyRoot: boolean)
        Callback = nil
        PressInput = nil

        BaseDestroy(self, DestroyRoot)
    end

    -- Initial layout and appearance

    if CompactHost then
        Object:_trackConnection(CompactHost:GetAttributeChangedSignal("AstralFlowCompact"):Connect(function()
            if not Object:IsDestroyed() then UpdateLayout() end
        end))
    end
    Object:SetIcon(Config.Icon)
    Object:SetDescription(Config.Description)

    UpdateVisual(false)

    return Object :: ButtonObject
end

return Button
