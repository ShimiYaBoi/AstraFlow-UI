
--!strict
-- AstralFlow UI | Components/Paragraph.lua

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

local Paragraph = {}

export type Config = BaseComponent.Config & {
    Text: string?,
    Icon: string?,
    Color: Color3?,
}

export type ParagraphObject = BaseComponent.ComponentObject & {
    Icon: string?,

    GetText: (ParagraphObject) -> string,
    SetText: (ParagraphObject, string) -> (),

    GetColor: (ParagraphObject) -> Color3,
    SetColor: (ParagraphObject, Color3?) -> (),
    ResetColor: (ParagraphObject) -> (),

    SetName: (ParagraphObject, string) -> (),
    SetIcon: (ParagraphObject, string?) -> (),
}

function Paragraph.new(
    Config: Config,
    Parent: Instance,
    Palette: Theme.Palette
): ParagraphObject

    -- Configuration validation

    assert(
        type(Config) == "table"
            and type(Config.Name) == "string"
            and #Config.Name > 0,
        "[AstralFlow] Paragraph requires a valid name"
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
        Name = Config.Name .. "Paragraph",

        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,

        BackgroundColor3 = Palette.Input,
        BorderSizePixel = 0,

        Active = false,
    }, Parent) :: Frame

    UI.Corner(Root, 7)

    local Stroke = UI.Stroke(
        Root,
        Palette.Border,
        1,
        0.2
    )

    UI.Padding(
        Root,
        12, 12,
        10, 12
    )

    UI.List(Root, {
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
    })

    -- Header

    local Header = UI.Create("Frame", {
        Name = "Header",

        LayoutOrder = 1,

        Size = UDim2.new(1, 0, 0, 20),

        BackgroundTransparency = 1,
        BorderSizePixel = 0,

        Active = false,
    }, Root) :: Frame

    -- Icon

    local Icon = UI.Create("ImageLabel", {
        Name = "Icon",

        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(18, 18),

        BackgroundTransparency = 1,

        ImageColor3 = Palette.Accent,
        ScaleType = Enum.ScaleType.Fit,

        Visible = false,
        Active = false,
    }, Header) :: ImageLabel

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
    }, Header) :: TextLabel

    -- Multiline text

    local Body = UI.Create("TextLabel", {
        Name = "Body",

        LayoutOrder = 2,

        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,

        BackgroundTransparency = 1,

        Text = Text,
        TextColor3 = ColorOverride or Palette.Muted,
        TextSize = 12,

        Font = Enum.Font.Gotham,

        TextWrapped = true,
        RichText = false,

        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,

        Active = false,
        Visible = Text ~= "",
    }, Root) :: TextLabel

    -- Base component

    local Object = BaseComponent.new(
        Config,
        "Paragraph",
        Root,
        Palette
    ) :: any

    Object.Icon = Config.Icon

    -- Layout

    local function UpdateLayout()
        if Object:IsDestroyed() then return end

        local Offset =
            if Icon.Visible then 26 else 0

        Title.Position = UDim2.fromOffset(
            Offset,
            0
        )

        Title.Size = UDim2.new(
            1, -Offset,
            1, 0
        )

        Body.Visible = Text ~= ""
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

        Body.TextColor3 =
            if Enabled
            then ColorOverride or Colors.Muted
            else Colors.Muted

        Body.TextTransparency =
            if Enabled then 0 else 0.35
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

        Body.Text = NewText

        UpdateLayout()
    end

    -- Color management

    function Object:GetColor(): Color3
        return ColorOverride
            or self:GetPalette().Muted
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
            "[AstralFlow] Invalid Paragraph name"
        )

        self.Name = Name

        Root.Name = Name .. "Paragraph"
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

    return Object :: ParagraphObject
end

return Paragraph
