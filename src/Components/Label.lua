
--!strict
-- AstralFlow UI | Components/Label.lua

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

local Label = {}

export type Config = BaseComponent.Config & {
    Text: string?,
    Icon: string?,
    Color: Color3?,
}

export type LabelObject = BaseComponent.ComponentObject & {
    Icon: string?,

    GetText: (LabelObject) -> string,
    SetText: (LabelObject, string) -> (),

    GetColor: (LabelObject) -> Color3,
    SetColor: (LabelObject, Color3?) -> (),
    ResetColor: (LabelObject) -> (),

    SetName: (LabelObject, string) -> (),
    SetIcon: (LabelObject, string?) -> (),
}

function Label.new(
    Config: Config,
    Parent: Instance,
    Palette: Theme.Palette
): LabelObject

    -- Configuration validation

    assert(
        type(Config) == "table"
            and type(Config.Name) == "string"
            and #Config.Name > 0,
        "[AstralFlow] Label requires a valid name"
    )

    assert(
        Config.Text == nil
            or type(Config.Text) == "string",
        "[AstralFlow] Text must be a string"
    )

    assert(
        Config.Icon == nil
            or type(Config.Icon) == "string",
        "[AstralFlow] Icon must be a string"
    )

    assert(
        Config.Color == nil
            or typeof(Config.Color) == "Color3",
        "[AstralFlow] Color must be a Color3"
    )

    assert(
        Config.Visible == nil
            or type(Config.Visible) == "boolean",
        "[AstralFlow] Visible must be a boolean"
    )

    assert(
        Config.Enabled == nil
            or type(Config.Enabled) == "boolean",
        "[AstralFlow] Enabled must be a boolean"
    )

    -- Private state

    local Text = Config.Text or ""
    local ColorOverride = Config.Color

    -- Root

    local Root = UI.Create("Frame", {
        Name = Config.Name .. "Label",

        Size = UDim2.new(1, 0, 0, 40),

        BackgroundColor3 = Palette.Input,
        BorderSizePixel = 0,

        ClipsDescendants = true,
        Active = false,
    }, Parent) :: Frame

    UI.Corner(Root, 7)

    local Stroke = UI.Stroke(
        Root,
        Palette.Border,
        1,
        0.2
    )

    -- Icon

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

    -- Name

    local Title = UI.Create("TextLabel", {
        Name = "Title",

        Position = UDim2.fromOffset(12, 0),
        Size = UDim2.new(0.5, -18, 1, 0),

        BackgroundTransparency = 1,

        Text = Config.Name,
        TextColor3 = Palette.Text,
        TextSize = 13,

        Font = Enum.Font.GothamMedium,

        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,

        Active = false,
    }, Root) :: TextLabel

    -- Value

    local ValueLabel = UI.Create("TextLabel", {
        Name = "ValueLabel",

        Position = UDim2.new(0.5, 6, 0, 0),
        Size = UDim2.new(0.5, -18, 1, 0),

        BackgroundTransparency = 1,

        Text = Text,
        TextColor3 = ColorOverride or Palette.Accent,
        TextSize = 13,

        Font = Enum.Font.GothamMedium,

        TextXAlignment = Enum.TextXAlignment.Right,
        TextTruncate = Enum.TextTruncate.AtEnd,

        Active = false,
    }, Root) :: TextLabel

    -- Base component

    local Object = BaseComponent.new(
        Config,
        "Label",
        Root,
        Palette
    ) :: any

    Object.Icon = Config.Icon

    -- Layout

    local function UpdateLayout()
        if Object:IsDestroyed() then return end

        local Offset =
            if Icon.Visible then 38 else 12

        Title.Position = UDim2.fromOffset(
            Offset,
            0
        )

        if Text == "" then
            Title.Size = UDim2.new(
                1, -Offset - 12,
                1, 0
            )

            ValueLabel.Visible = false
        else
            Title.Size = UDim2.new(
                0.5, -Offset - 6,
                1, 0
            )

            ValueLabel.Visible = true
        end
    end

    -- Appearance

    local function UpdateColors()
        if Object:IsDestroyed() then return end

        local Colors = Object:GetPalette()
        local Enabled = Object:IsEnabled()

        Root.BackgroundColor3 = Colors.Input
        Stroke.Color = Colors.Border

        Title.TextColor3 =
            if Enabled
            then Colors.Text
            else Colors.Muted

        Icon.ImageColor3 =
            if Enabled
            then Colors.Accent
            else Colors.Muted

        ValueLabel.TextColor3 =
            if Enabled
            then ColorOverride or Colors.Accent
            else Colors.Muted
    end

    -- Text management

    function Object:GetText(): string
        return Text
    end

    function Object:SetText(NewText: string)
        if self:IsDestroyed() then return end

        assert(
            type(NewText) == "string",
            "[AstralFlow] Text must be a string"
        )

        Text = NewText
        ValueLabel.Text = NewText

        UpdateLayout()
    end

    -- Color management

    function Object:GetColor(): Color3
        return ColorOverride
            or self:GetPalette().Accent
    end

    function Object:SetColor(Color: Color3?)
        if self:IsDestroyed() then return end

        assert(
            Color == nil
                or typeof(Color) == "Color3",
            "[AstralFlow] Color must be a Color3"
        )

        ColorOverride = Color

        UpdateColors()
    end

    function Object:ResetColor()
        self:SetColor(nil)
    end

    -- Dynamic configuration

    function Object:SetName(Name: string)
        if self:IsDestroyed() then return end

        assert(
            type(Name) == "string"
                and #Name > 0,
            "[AstralFlow] Invalid Label name"
        )

        self.Name = Name

        Root.Name = Name .. "Label"
        Title.Text = Name
    end

    function Object:SetIcon(NewIcon: string?)
        if self:IsDestroyed() then return end

        assert(
            NewIcon == nil
                or type(NewIcon) == "string",
            "[AstralFlow] Icon must be a string"
        )

        self.Icon = NewIcon

        local Data = Icons.Get(NewIcon)

        Icon.Image =
            if Data then Data.Image else ""

        Icon.ImageRectSize =
            if Data
            then Data.ImageRectSize
            else Vector2.zero

        Icon.ImageRectOffset =
            if Data
            then Data.ImageRectOffset
            else Vector2.zero

        Icon.Visible = Data ~= nil

        UpdateLayout()
    end

    -- Theme integration

    Object:_setThemeHandler(function()
        UpdateColors()
    end)

    -- Enabled state integration

    Object:_setEnabledHandler(function()
        UpdateColors()
    end)

    -- Initial appearance

    Object:SetIcon(Config.Icon)

    UpdateLayout()
    UpdateColors()

    return Object :: LabelObject
end

return Label
