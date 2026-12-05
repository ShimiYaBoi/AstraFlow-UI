
--!strict
-- AstralFlow UI | Core/Tab.lua

local UI = require(script.Parent.Parent.Utilities.Instance)
local Animation = require(script.Parent.Parent.Utilities.Tween)
local Theme = require(script.Parent.Theme)
local Icons = require(script.Parent.Parent.Utilities.Icons)

local Tab = {}
Tab.__index = Tab

export type Config = {
    Name: string,
    Icon: string?,
}

export type TabObject = typeof(setmetatable({} :: {
    Name: string,
    Icon: string?,
    Button: TextButton,
    Page: Frame,
    IsSelected: boolean,

    _label: TextLabel,
    _icon: ImageLabel,
    _indicator: Frame,
    _hovered: boolean,
    _destroyed: boolean,
    _palette: Theme.Palette,
    _connections: { RBXScriptConnection },
}, Tab))

local function ResolveIcon(Icon: string?): string
    if not Icon or Icon == "" then
        return ""
    end

    if string.match(Icon, "^%d+$") then
        return "rbxassetid://" .. Icon
    end

    if string.match(Icon, "^rbxassetid://%d+$")
        or string.match(Icon, "^rbxasset://") then
        return Icon
    end

    return ""
end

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

    local IconData = Icons.Get(Config.Icon)
    local HasIcon = IconData ~= nil

    local Button = UI.Create("TextButton", {
        Name = Config.Name .. "Tab",
        LayoutOrder = Order,

        Size = UDim2.new(1, 0, 0, 38),
        BackgroundColor3 = Palette.Hover,
        BackgroundTransparency = 1,

        Text = "",
        AutoButtonColor = false,
        BorderSizePixel = 0,
    }, Sidebar) :: TextButton

    UI.Corner(Button, 7)

    local Indicator = UI.Create("Frame", {
        Name = "ActiveIndicator",

        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 3, 0.5, 0),
        Size = UDim2.fromOffset(3, 0),

        BackgroundColor3 = Palette.Accent,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
    }, Button) :: Frame

    UI.Corner(Indicator, 2)

    
    local Icon = UI.Create("ImageLabel", {
        Name = "Icon",

        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 14, 0.5, 0),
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

        ImageColor3 = Palette.Muted,
        ScaleType = Enum.ScaleType.Fit,
        Visible = HasIcon,
    }, Button) :: ImageLabel

    local TextOffset = if HasIcon then 42 else 15

    local Label = UI.Create("TextLabel", {
        Name = "Label",

        Position = UDim2.fromOffset(TextOffset, 0),
        Size = UDim2.new(1, -TextOffset - 8, 1, 0),

        BackgroundTransparency = 1,
        Text = Config.Name,
        TextColor3 = Palette.Muted,
        TextSize = 13,

        Font = Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, Button) :: TextLabel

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

        _label = Label,
        _icon = Icon,
        _indicator = Indicator,
        _hovered = false,
        _destroyed = false,
        _palette = Palette,
        _connections = {} :: { RBXScriptConnection },
    }, Tab)

    table.insert(
        Self._connections,
        Button.MouseEnter:Connect(function()
            if Self._destroyed then return end

            Self._hovered = true
            Self:_updateVisual(true)
        end)
    )

    table.insert(
        Self._connections,
        Button.MouseLeave:Connect(function()
            if Self._destroyed then return end

            Self._hovered = false
            Self:_updateVisual(true)
        end)
    )

    Self:_updateVisual(false)

    return Self
end

function Tab:_updateVisual(Animated: boolean)
    if self._destroyed then return end

    local Palette = self._palette
    local Selected = self.IsSelected
    local Hovered = self._hovered

    local BackgroundColor = if Selected
        then Palette.Hover:Lerp(Palette.Accent, 0.08)
        else Palette.Hover

    local BackgroundTransparency = if Selected
        then 0
        elseif Hovered then 0.35
        else 1

    local TextColor = if Selected or Hovered
        then Palette.Text
        else Palette.Muted

    local IconColor = if Selected
        then Palette.Accent
        elseif Hovered then Palette.Text
        else Palette.Muted

    local function Apply(
        Object: Instance,
        Properties: Animation.Properties
    )
        if Animated then
            Animation.Play(Object, Properties, "Fast")
        else
            Animation.Cancel(Object)

            for Property, Value in pairs(Properties) do
                (Object :: any)[Property] = Value
            end
        end
    end

    Apply(self.Button, {
        BackgroundColor3 = BackgroundColor,
        BackgroundTransparency = BackgroundTransparency,
    })

    Apply(self._label, {
        TextColor3 = TextColor,
    })

    Apply(self._icon, {
        ImageColor3 = IconColor,
    })

    Apply(self._indicator, {
        BackgroundColor3 = Palette.Accent,
        BackgroundTransparency = if Selected then 0 else 1,
        Size = UDim2.fromOffset(
            3,
            if Selected then 20 else 0
        ),
    })
end

function Tab:_applyTheme(Palette: Theme.Palette)
    self._palette = Palette
    self:_updateVisual(true)
end

function Tab:_setSelected(
    Selected: boolean,
    Palette: Theme.Palette
)
    if self._destroyed then return end

    self.IsSelected = Selected
    self.Page.Visible = Selected
    self._palette = Palette

    self:_updateVisual(true)
end

function Tab:Destroy()
    if self._destroyed then return end

    self._destroyed = true
    self.IsSelected = false

    for _, Connection in self._connections do
        Connection:Disconnect()
    end

    table.clear(self._connections)

    Animation.Cancel(self.Button)
    Animation.Cancel(self._label)
    Animation.Cancel(self._icon)
    Animation.Cancel(self._indicator)

    self.Button:Destroy()
    self.Page:Destroy()
end

return Tab
