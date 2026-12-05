
--!strict
-- AstralFlow UI | Core/Tab.lua

local UI = require(script.Parent.Parent.Utilities.Instance)
local Theme = require(script.Parent.Theme)

local Tab = {}
Tab.__index = Tab

export type Config = {
    Name: string,
    Icon: string?,
}

type TabObject = typeof(setmetatable({} :: {
    Name: string,
    Icon: string?,
    Button: TextButton,
    Page: Frame,
    IsSelected: boolean,
    _indicator: Frame,
}, Tab))

function Tab.new(
    Config: Config,
    Sidebar: Instance,
    Content: Instance,
    Palette: Theme.Palette,
    Order: number
): TabObject

    assert(
        type(Config.Name) == "string"
            and #Config.Name > 0,
        "[AstralFlow] Tab requires a valid name"
    )

    local Button = UI.Create("TextButton", {
        Name = Config.Name .. "Tab",
        LayoutOrder = Order,

        Size = UDim2.new(1, 0, 0, 38),

        BackgroundColor3 = Palette.Hover,
        BackgroundTransparency = 1,

        Text = Config.Name,
        TextColor3 = Palette.Muted,
        TextSize = 13,
        TextTruncate = Enum.TextTruncate.AtEnd,

        Font = Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left,

        AutoButtonColor = false,
        BorderSizePixel = 0,
    }, Sidebar) :: TextButton

    UI.Corner(Button, 7)
    UI.Padding(Button, 15, 8, 0, 0)

    local Indicator = UI.Create("Frame", {
        Name = "ActiveIndicator",

        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, -12, 0.5, 0),
        Size = UDim2.fromOffset(3, 20),

        BackgroundColor3 = Palette.Accent,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
    }, Button) :: Frame

    UI.Corner(Indicator, 2)

    local Page = UI.Create("Frame", {
        Name = Config.Name .. "Page",

        Size = UDim2.fromScale(1, 1),

        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = true,

        Visible = false,
    }, Content) :: Frame

    local Self = setmetatable({
        Name = Config.Name,
        Icon = Config.Icon,

        Button = Button,
        Page = Page,

        IsSelected = false,

        _indicator = Indicator,
    }, Tab)

    return Self
end

function Tab:_applyTheme(Palette: Theme.Palette)
    self.Button.BackgroundColor3 = Palette.Hover

    self.Button.BackgroundTransparency =
        if self.IsSelected then 0 else 1

    self.Button.TextColor3 =
        if self.IsSelected
        then Palette.Text
        else Palette.Muted

    self._indicator.BackgroundColor3 = Palette.Accent

    self._indicator.BackgroundTransparency =
        if self.IsSelected then 0 else 1
end

function Tab:_setSelected(
    Selected: boolean,
    Palette: Theme.Palette
)
    self.IsSelected = Selected
    self.Page.Visible = Selected

    self:_applyTheme(Palette)
end

return Tab
