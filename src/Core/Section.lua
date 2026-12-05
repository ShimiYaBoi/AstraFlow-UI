
--!strict
-- AstralFlow UI | Core/Section.lua

local UI = require(script.Parent.Parent.Utilities.Instance)
local Animation = require(script.Parent.Parent.Utilities.Tween)
local Icons = require(script.Parent.Parent.Utilities.Icons)
local Theme = require(script.Parent.Theme)

local Section = {}
Section.__index = Section

export type Config = {
    Name: string,
    Icon: string?,
}

export type SectionObject = typeof(setmetatable({} :: {
    Name: string,
    Icon: string?,

    Root: Frame,
    Content: Frame,
    IsDestroyed: boolean,

    _header: Frame,
    _title: TextLabel,
    _icon: ImageLabel,
    _divider: Frame,
    _stroke: UIStroke,

    _palette: Theme.Palette,
}, Section))

function Section.new(
    Config: Config,
    Parent: Instance,
    Palette: Theme.Palette,
    Order: number
): SectionObject

    assert(
        type(Config) == "table"
            and type(Config.Name) == "string"
            and #Config.Name > 0,
        "[AstralFlow] Section requires a valid name"
    )

    local IconData = Icons.Get(Config.Icon)
    local HasIcon = IconData ~= nil

    -- Section container

    local Root = UI.Create("Frame", {
        Name = Config.Name .. "Section",

        LayoutOrder = Order,

        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,

        BackgroundColor3 = Palette.Surface,
        BorderSizePixel = 0,
    }, Parent) :: Frame

    UI.Corner(Root, 8)

    local Stroke = UI.Stroke(
        Root,
        Palette.Border,
        1,
        0.15
    )

    UI.Padding(Root, 12, 12, 10, 12)

    UI.List(Root, {
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
    })

    -- Section header

    local Header = UI.Create("Frame", {
        Name = "Header",
        LayoutOrder = 1,

        Size = UDim2.new(1, 0, 0, 24),

        BackgroundTransparency = 1,
        BorderSizePixel = 0,
    }, Root) :: Frame

    -- Lucide icon

    local Icon = UI.Create("ImageLabel", {
        Name = "Icon",

        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(18, 18),

        BackgroundTransparency = 1,

        Image = if IconData
            then IconData.Image
            else "",

        ImageRectSize = if IconData
            then IconData.ImageRectSize
            else Vector2.zero,

        ImageRectOffset = if IconData
            then IconData.ImageRectOffset
            else Vector2.zero,

        ImageColor3 = Palette.Accent,
        ScaleType = Enum.ScaleType.Fit,
        Visible = HasIcon,
    }, Header) :: ImageLabel

    -- Section title

    local TextOffset = if HasIcon then 26 else 0

    local Title = UI.Create("TextLabel", {
        Name = "Title",

        Position = UDim2.fromOffset(TextOffset, 0),
        Size = UDim2.new(1, -TextOffset, 1, 0),

        BackgroundTransparency = 1,

        Text = Config.Name,
        TextColor3 = Palette.Text,
        TextSize = 14,

        Font = Enum.Font.GothamMedium,

        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, Header) :: TextLabel

    -- Header separator

    local Divider = UI.Create("Frame", {
        Name = "Divider",
        LayoutOrder = 2,

        Size = UDim2.new(1, 0, 0, 1),

        BackgroundColor3 = Palette.Border,
        BorderSizePixel = 0,
    }, Root) :: Frame

    -- Component container

    local Content = UI.Create("Frame", {
        Name = "Content",
        LayoutOrder = 3,

        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,

        BackgroundTransparency = 1,
        BorderSizePixel = 0,
    }, Root) :: Frame

    UI.List(Content, {
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
    })

    local Self = setmetatable({
        Name = Config.Name,
        Icon = Config.Icon,

        Root = Root,
        Content = Content,
        IsDestroyed = false,

        _header = Header,
        _title = Title,
        _icon = Icon,
        _divider = Divider,
        _stroke = Stroke,

        _palette = Palette,
    }, Section)

    return Self
end

function Section:_applyTheme(Palette: Theme.Palette)
    if self.IsDestroyed then return end

    self._palette = Palette

    Animation.Play(self.Root, {
        BackgroundColor3 = Palette.Surface,
    }, "Normal")

    Animation.Play(self._title, {
        TextColor3 = Palette.Text,
    }, "Normal")

    Animation.Play(self._icon, {
        ImageColor3 = Palette.Accent,
    }, "Normal")

    Animation.Play(self._divider, {
        BackgroundColor3 = Palette.Border,
    }, "Normal")

    Animation.Play(self._stroke, {
        Color = Palette.Border,
    }, "Normal")
end

function Section:SetVisible(Visible: boolean)
    if self.IsDestroyed then return end

    self.Root.Visible = Visible
end

function Section:IsVisible(): boolean
    return not self.IsDestroyed
        and self.Root.Visible
end

function Section:GetPalette(): Theme.Palette
    return table.clone(self._palette)
end

function Section:Destroy()
    if self.IsDestroyed then return end

    self.IsDestroyed = true

    Animation.Cancel(self.Root)

    for _, Descendant in self.Root:GetDescendants() do
        Animation.Cancel(Descendant)
    end

    self.Root:Destroy()
end

return Section
