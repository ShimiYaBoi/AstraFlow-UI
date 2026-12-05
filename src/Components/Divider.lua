
--!strict
-- AstralFlow UI | Components/Divider.lua

local TextService = game:GetService("TextService")

local BaseComponent = require(script.Parent.BaseComponent)

local UI = require(
    script.Parent.Parent.Utilities.Instance
)

local Theme = require(
    script.Parent.Parent.Core.Theme
)

local Divider = {}

export type Config = {
    Name: string?,
    Text: string?,
    Color: Color3?,

    Visible: boolean?,
    Enabled: boolean?,
}

export type DividerObject = BaseComponent.ComponentObject & {
    GetText: (DividerObject) -> string,
    SetText: (DividerObject, string) -> (),

    GetColor: (DividerObject) -> Color3,
    SetColor: (DividerObject, Color3?) -> (),
    ResetColor: (DividerObject) -> (),

    SetName: (DividerObject, string) -> (),
}

function Divider.new(
    Config: Config?,
    Parent: Instance,
    Palette: Theme.Palette
): DividerObject

    assert(
        Config == nil
            or type(Config) == "table",
        "[AstralFlow] Divider requires a configuration table"
    )

    local Settings: Config = Config or {}

    -- Configuration validation

    assert(
        Settings.Name == nil
            or (
                type(Settings.Name) == "string"
                and #Settings.Name > 0
            ),
        "[AstralFlow] Invalid Divider name"
    )

    assert(
        Settings.Text == nil
            or type(Settings.Text) == "string",
        "[AstralFlow] Text must be a string"
    )

    assert(
        Settings.Color == nil
            or typeof(Settings.Color) == "Color3",
        "[AstralFlow] Color must be a Color3"
    )

    assert(
        Settings.Visible == nil
            or type(Settings.Visible) == "boolean",
        "[AstralFlow] Visible must be a boolean"
    )

    assert(
        Settings.Enabled == nil
            or type(Settings.Enabled) == "boolean",
        "[AstralFlow] Enabled must be a boolean"
    )

    -- Private state

    local Name = Settings.Name or "Divider"

    local Text =
        if Settings.Text ~= nil
        then Settings.Text
        else Settings.Name or ""

    local ColorOverride = Settings.Color

    -- Root

    local Root = UI.Create("Frame", {
        Name = Name .. "Divider",

        Size = UDim2.new(1, 0, 0, 12),

        BackgroundTransparency = 1,
        BorderSizePixel = 0,

        ClipsDescendants = true,
        Active = false,
    }, Parent) :: Frame

    -- Plain line

    local Line = UI.Create("Frame", {
        Name = "Line",

        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.new(1, 0, 0, 1),

        BackgroundColor3 = Palette.Border,
        BorderSizePixel = 0,

        Active = false,
    }, Root) :: Frame

    -- Left line

    local LeftLine = UI.Create("Frame", {
        Name = "LeftLine",

        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.fromScale(0, 0.5),

        Size = UDim2.new(0.5, 0, 0, 1),

        BackgroundColor3 = Palette.Border,
        BorderSizePixel = 0,

        Visible = false,
        Active = false,
    }, Root) :: Frame

    -- Right line

    local RightLine = UI.Create("Frame", {
        Name = "RightLine",

        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.fromScale(1, 0.5),

        Size = UDim2.new(0.5, 0, 0, 1),

        BackgroundColor3 = Palette.Border,
        BorderSizePixel = 0,

        Visible = false,
        Active = false,
    }, Root) :: Frame

    -- Centered text

    local TextLabel = UI.Create("TextLabel", {
        Name = "TextLabel",

        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),

        Size = UDim2.fromOffset(0, 20),

        BackgroundTransparency = 1,

        Text = Text,
        TextColor3 = Palette.Muted,
        TextSize = 11,

        Font = Enum.Font.GothamMedium,

        TextTruncate = Enum.TextTruncate.AtEnd,

        Visible = false,
        Active = false,
    }, Root) :: TextLabel

    -- Base component

    local Object = BaseComponent.new({
        Name = Name,
        Visible = Settings.Visible,
        Enabled = Settings.Enabled,
    }, "Divider", Root, Palette) :: any

    -- Layout

    local function UpdateLayout()
        if Object:IsDestroyed() then return end

        local HasText = Text ~= ""

        Root.Size = UDim2.new(
            1, 0, 0,
            if HasText then 24 else 12
        )

        Line.Visible = not HasText

        LeftLine.Visible = HasText
        RightLine.Visible = HasText
        TextLabel.Visible = HasText

        if not HasText then return end

        local AvailableWidth =
            Root.AbsoluteSize.X

        local TextBounds = TextService:GetTextSize(
            Text,
            TextLabel.TextSize,
            TextLabel.Font,
            Vector2.new(100000, 20)
        )

        -- Keep enough room for the side lines.

        local TextWidth = math.min(
            math.ceil(TextBounds.X),
            math.max(0, AvailableWidth - 48)
        )

        TextLabel.Size = UDim2.fromOffset(
            TextWidth,
            20
        )

        local LineWidth = math.max(
            0,
            (AvailableWidth - TextWidth) / 2 - 8
        )

        LeftLine.Size = UDim2.fromOffset(
            LineWidth,
            1
        )

        RightLine.Size = UDim2.fromOffset(
            LineWidth,
            1
        )
    end

    -- Appearance

    local function UpdateColors()
        if Object:IsDestroyed() then return end

        local Colors = Object:GetPalette()
        local Enabled = Object:IsEnabled()

        local LineColor =
            if Enabled
            then ColorOverride or Colors.Border
            else Colors.Border

        local TextColor =
            if Enabled
            then ColorOverride or Colors.Muted
            else Colors.Muted

        Line.BackgroundColor3 = LineColor
        LeftLine.BackgroundColor3 = LineColor
        RightLine.BackgroundColor3 = LineColor

        TextLabel.TextColor3 = TextColor

        local Transparency =
            if Enabled then 0 else 0.45

        Line.BackgroundTransparency = Transparency
        LeftLine.BackgroundTransparency = Transparency
        RightLine.BackgroundTransparency = Transparency

        TextLabel.TextTransparency = Transparency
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

        TextLabel.Text = NewText

        UpdateLayout()
    end

    -- Color management

    function Object:GetColor(): Color3
        return ColorOverride
            or self:GetPalette().Border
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

    -- Registry name management

    function Object:SetName(NewName: string)
        if self:IsDestroyed() then return end

        assert(
            type(NewName) == "string"
                and #NewName > 0,
            "[AstralFlow] Invalid Divider name"
        )

        self.Name = NewName

        Root.Name = NewName .. "Divider"
    end

    -- Theme integration

    Object:_setThemeHandler(function()
        UpdateColors()
    end)

    -- Enabled state integration

    Object:_setEnabledHandler(function()
        UpdateColors()
    end)

    -- Responsive layout

    Object:_trackConnection(
        Root:GetPropertyChangedSignal(
            "AbsoluteSize"
        ):Connect(function()
            UpdateLayout()
        end)
    )

    -- Initial appearance

    UpdateLayout()
    UpdateColors()

    return Object :: DividerObject
end

return Divider
