--!strict
-- AstralFlow UI | Home/PageNavigation.lua
-- Fixed horizontal navigation strip; no changes to the main tab registry.
local TextService = game:GetService("TextService")
local UI = require(script.Parent.Parent.Utilities.Instance)
local Icons = require(script.Parent.Parent.Utilities.Icons)
local Theme = require(script.Parent.Parent.Core.Theme)

local PageNavigation = {}
PageNavigation.__index = PageNavigation

export type Item = {Name: string, Icon: string?}
type ButtonEntry = {
    Root: TextButton, Label: TextLabel, Icon: ImageLabel, Indicator: Frame,
    HasIcon: boolean, Hovered: boolean, Width: number, Left: number,
}
export type NavigationObject = typeof(setmetatable({} :: {
    Root: ScrollingFrame,
    _items: {ButtonEntry},
    _palette: Theme.Palette,
    _active: number,
    _compact: boolean,
    _destroyed: boolean,
    _connections: {RBXScriptConnection},
    _onSelect: ((number) -> boolean)?,
}, PageNavigation))

local GAP = 5
local function ValidIndex(Index: number): boolean
    return type(Index) == "number" and Index % 1 == 0 and Index >= 1
end
local function Measure(Name: string, HasIcon: boolean): number
    local Ok, Bounds = pcall(function()
        return TextService:GetTextSize(Name, 13, Enum.Font.GothamMedium, Vector2.new(10000, 40))
    end)
    local Width = if Ok then Bounds.X else 100
    return math.clamp(math.ceil(Width + (if HasIcon then 46 else 24)), 96, 190)
end

function PageNavigation:_paint(Index: number)
    local Item = self._items[Index]
    if not Item then return end
    local P = self._palette
    local Selected = self._active == Index
    Item.Root.BackgroundColor3 = if Selected then P.Hover:Lerp(P.Accent, 0.08) else P.Hover
    Item.Root.BackgroundTransparency = if Selected then 0 elseif Item.Hovered then 0.35 else 1
    Item.Label.TextColor3 = if Selected or Item.Hovered then P.Text else P.Muted
    Item.Icon.ImageColor3 = if Selected then P.Accent elseif Item.Hovered then P.Text else P.Muted
    Item.Indicator.BackgroundColor3 = P.Accent
    Item.Indicator.Visible = Selected
end

function PageNavigation:_reveal()
    if self._destroyed then return end
    local Item = self._items[self._active]
    local Width = self.Root.AbsoluteWindowSize.X
    if not Item or Width <= 0 then return end
    local X = self.Root.CanvasPosition.X
    if Item.Left < X or Width < Item.Width then X = Item.Left
    elseif Item.Left + Item.Width > X + Width then X = Item.Left + Item.Width - Width end
    local Max = math.max(0, self.Root.CanvasSize.X.Offset - Width)
    self.Root.CanvasPosition = Vector2.new(math.clamp(X, 0, Max), 0)
end

function PageNavigation:GetInset(): number
    return if self._compact then 56 else 50
end

function PageNavigation:SetCompact(Compact: boolean)
    if self._destroyed then return end
    self._compact = Compact
    local Inset = if Compact then 10 else 14
    local Height = if Compact then 44 else 38
    self.Root.Position = UDim2.fromOffset(Inset, 6)
    self.Root.Size = UDim2.new(1, -Inset * 2, 0, Height)
    local X = 0
    for _, Item in self._items do
        Item.Left = X
        Item.Root.Position = UDim2.fromOffset(X, 0)
        Item.Root.Size = UDim2.fromOffset(Item.Width, Height - 4)
        X += Item.Width + GAP
    end
    self.Root.CanvasSize = UDim2.fromOffset(math.max(0, X - GAP), 0)
    self:_reveal()
end

function PageNavigation:SetSelected(Index: number)
    if self._destroyed or not ValidIndex(Index) or not self._items[Index] then return end
    self._active = Index
    for I in self._items do self:_paint(I) end
    self:_reveal()
end

function PageNavigation:SetVisible(Visible: boolean)
    if self._destroyed then return end
    self.Root.Visible = Visible
    if not Visible then
        for I, Item in self._items do Item.Hovered = false; self:_paint(I) end
    else self:_reveal() end
end

function PageNavigation:_applyTheme(Palette: Theme.Palette)
    if self._destroyed then return end
    self._palette = Palette
    self.Root.ScrollBarImageColor3 = Palette.Accent
    for I in self._items do self:_paint(I) end
end

function PageNavigation:GetButton(Index: number): TextButton?
    if self._destroyed or not ValidIndex(Index) then return nil end
    local Item = self._items[Index]
    return if Item then Item.Root else nil
end

function PageNavigation:_activate(Index: number): boolean
    if self._destroyed or not self.Root.Visible or not ValidIndex(Index) or not self._items[Index] then return false end
    local Select = self._onSelect
    return if Select then Select(Index) else false
end

function PageNavigation.new(Parent: Instance, Items: {Item}, Palette: Theme.Palette, Select: (number) -> boolean): NavigationObject
    local Root = UI.Create("ScrollingFrame", {
        Name = "HomePageNavigation", BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -28, 0, 38),
        CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.None,
        ScrollingDirection = Enum.ScrollingDirection.X, ScrollingEnabled = true,
        ScrollBarThickness = 3, ScrollBarImageColor3 = Palette.Accent, ScrollBarImageTransparency = 0.15,
        HorizontalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
        ClipsDescendants = true, Visible = false,
    }, Parent) :: ScrollingFrame
    local Self = setmetatable({
        Root = Root, _items = {} :: {ButtonEntry}, _palette = Palette, _active = 1,
        _compact = false, _destroyed = false, _connections = {} :: {RBXScriptConnection},
        _onSelect = Select :: ((number) -> boolean)?,
    }, PageNavigation)
    for Index, Config in Items do
        local Data = Icons.Get(Config.Icon)
        local HasIcon = Data ~= nil
        local Button = UI.Create("TextButton", {
            Name = "PageButton" .. tostring(Index), Text = "", AutoButtonColor = false,
            BorderSizePixel = 0, BackgroundColor3 = Palette.Hover, BackgroundTransparency = 1,
        }, Root) :: TextButton
        UI.Corner(Button, 6)
        local Icon = UI.Create("ImageLabel", {
            Name = "Icon", Position = UDim2.new(0, 10, 0.5, -8), Size = UDim2.fromOffset(16, 16),
            BackgroundTransparency = 1, Image = if Data then Data.Image else "",
            ImageRectSize = if Data then Data.ImageRectSize else Vector2.zero,
            ImageRectOffset = if Data then Data.ImageRectOffset else Vector2.zero,
            ImageColor3 = Palette.Muted, ScaleType = Enum.ScaleType.Fit, Visible = HasIcon,
        }, Button) :: ImageLabel
        local Left = if HasIcon then 33 else 12
        local Label = UI.Create("TextLabel", {
            Name = "Label", Text = Config.Name, Position = UDim2.fromOffset(Left, 0),
            Size = UDim2.new(1, -Left - 10, 1, 0), BackgroundTransparency = 1,
            TextColor3 = Palette.Muted, TextSize = 13, Font = Enum.Font.GothamMedium,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        }, Button) :: TextLabel
        local Indicator = UI.Create("Frame", {
            Name = "ActiveIndicator", AnchorPoint = Vector2.new(0.5, 1),
            Position = UDim2.new(0.5, 0, 1, -2), Size = UDim2.fromOffset(22, 2),
            BackgroundColor3 = Palette.Accent, BorderSizePixel = 0, Visible = false,
        }, Button) :: Frame
        UI.Corner(Indicator, 1)
        local Entry: ButtonEntry = {Root = Button, Label = Label, Icon = Icon, Indicator = Indicator,
            HasIcon = HasIcon, Hovered = false, Width = Measure(Config.Name, HasIcon), Left = 0}
        table.insert(Self._items, Entry)
        table.insert(Self._connections, Button.Activated:Connect(function() Self:_activate(Index) end))
        table.insert(Self._connections, Button.MouseEnter:Connect(function()
            if Self._destroyed then return end
            Entry.Hovered = true; Self:_paint(Index)
        end))
        table.insert(Self._connections, Button.MouseLeave:Connect(function()
            if Self._destroyed then return end
            Entry.Hovered = false; Self:_paint(Index)
        end))
    end
    table.insert(Self._connections, Root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() Self:_reveal() end))
    Self:SetCompact(false); Self:SetSelected(1)
    return Self
end

function PageNavigation:IsDestroyed(): boolean return self._destroyed end

function PageNavigation:Destroy()
    if self._destroyed then return end
    self._destroyed = true
    self._onSelect = nil
    for _, Connection in self._connections do Connection:Disconnect() end
    table.clear(self._connections); table.clear(self._items)
    self.Root:Destroy()
end

return PageNavigation
