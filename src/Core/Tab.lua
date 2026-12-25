
--!strict
-- AstralFlow UI | Core/Tab.lua

local UI = require(script.Parent.Parent.Utilities.Instance)
local Animation = require(script.Parent.Parent.Utilities.Tween)
local Theme = require(script.Parent.Theme)
local Icons = require(script.Parent.Parent.Utilities.Icons)
local Section = require(script.Parent.Section)

local Tab = {}
Tab.__index = Tab

export type Config = {
    Name: string,
    Icon: string?,
}

export type SectionConfig = Section.Config
export type SectionObject = Section.SectionObject

export type TabObject = typeof(setmetatable({} :: {
    Name: string,
    Icon: string?,
    Button: TextButton,
    Page: ScrollingFrame,
    IsSelected: boolean,

    _label: TextLabel,
    _description: TextLabel?,
    _icon: ImageLabel,
    _indicator: Frame,
    _compact: boolean,
    _hovered: boolean,
    _destroyed: boolean,
    _palette: Theme.Palette,
    _connections: { RBXScriptConnection },
    _sections: { SectionObject },
    _nextSectionOrder: number,
    _onDestroyed: (() -> ())?,
    _onDispose: (() -> ())?,
    _onThemeChanged: ((Theme.Palette) -> ())?,
    _onSelectionChanged: ((boolean) -> ())?,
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

    local Page = UI.Create("ScrollingFrame", {
        Name = Config.Name .. "Page",

        Size = UDim2.fromScale(1, 1),

        BackgroundTransparency = 1,
        BorderSizePixel = 0,

        CanvasSize = UDim2.fromOffset(0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,

        ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollingEnabled = true,

        ScrollBarThickness = 3,
        ScrollBarImageColor3 = Palette.Accent,
        ScrollBarImageTransparency = 0.15,

        VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,

        ClipsDescendants = true,
        Visible = false,
    }, Content) :: ScrollingFrame

    Page:SetAttribute("AstralFlowCompact", false)
    UI.Padding(Page, 14, 14, 14, 14)

    UI.List(Page, {
        Padding = UDim.new(0, 12),
        SortOrder = Enum.SortOrder.LayoutOrder,
    })

    local Self = setmetatable({
        Name = Config.Name,
        Icon = Config.Icon,

        Button = Button,
        Page = Page,
        IsSelected = false,

        _label = Label,
        _description = nil :: TextLabel?,
        _icon = Icon,
        _indicator = Indicator,
        _compact = false,
        _hovered = false,
        _destroyed = false,
        _palette = Palette,
        _connections = {} :: { RBXScriptConnection },
        _sections = {} :: { SectionObject },
        _nextSectionOrder = 0,
        _onDestroyed = nil :: (() -> ())?,
        _onDispose = nil :: (() -> ())?,
        _onThemeChanged = nil :: ((Theme.Palette) -> ())?,
        _onSelectionChanged = nil :: ((boolean) -> ())?,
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

-- Optional second line used by the built-in home tab only. Ordinary tabs
-- keep their exact existing dimensions, label positions and instance tree.
function Tab:_layoutLabels()
    local Left = if self._icon.Visible then 42 else 15
    local Description = self._description
    if Description then
        self._label.Position = UDim2.new(0, Left, 0.5, -17)
        self._label.Size = UDim2.new(1, -Left - 8, 0, 17)
        Description.Position = UDim2.new(0, Left, 0.5, 0)
        Description.Size = UDim2.new(1, -Left - 8, 0, 14)
    else
        self._label.Position = UDim2.fromOffset(Left, 0)
        self._label.Size = UDim2.new(1, -Left - 8, 1, 0)
    end
end

function Tab:_setDescription(Text: string)
    if self._destroyed then return end
    local Description = self._description
    if Text == "" then
        if Description then
            self._description = nil
            Animation.Cancel(Description)
            Description:Destroy()
        end
    else
        if not Description then
            Description = UI.Create("TextLabel", {
                Name = "Description",
                BackgroundTransparency = 1,
                TextColor3 = self._palette.Muted,
                TextSize = 11,
                Font = Enum.Font.Gotham,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                RichText = false,
                Active = false,
            }, self.Button) :: TextLabel
            self._description = Description
        end
        Description.Text = Text
    end
    self:_layoutLabels()
end

-- Reuse the existing button/page; changing navigation direction never
-- recreates content or changes selection.
function Tab:_setCompact(Compact: boolean, Width: number)
    if self._destroyed or self._compact == Compact then return end
    self._compact = Compact
    self.Page:SetAttribute("AstralFlowCompact", Compact)
    local Padding = self.Page:FindFirstChildOfClass("UIPadding")
    if Padding then
        local Inset = UDim.new(0, if Compact then 10 else 14)
        Padding.PaddingLeft, Padding.PaddingRight = Inset, Inset
        Padding.PaddingTop, Padding.PaddingBottom = Inset, Inset
    end
    self.Button.Size = if Compact then UDim2.fromOffset(Width, 44) else UDim2.new(1, 0, 0, 38)
    self._indicator.AnchorPoint = if Compact then Vector2.new(0.5, 1) else Vector2.new(0, 0.5)
    self._indicator.Position = if Compact then UDim2.new(0.5, 0, 1, -3) else UDim2.new(0, 3, 0.5, 0)
    self:_layoutLabels()
    self:_updateVisual(false)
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

    local Description = self._description
    if Description then
        Apply(Description, {TextColor3 = Palette.Muted})
    end

    Apply(self._indicator, {
        BackgroundColor3 = Palette.Accent,
        BackgroundTransparency = if Selected then 0 else 1,
        Size = if self._compact
            then UDim2.fromOffset(if Selected then 24 else 0, 3)
            else UDim2.fromOffset(3, if Selected then 20 else 0),
    })
end

function Tab:_applyTheme(Palette: Theme.Palette)
    if self._destroyed then return end

    self._palette = Palette

    self:_updateVisual(true)

    Animation.Play(self.Page, {
        ScrollBarImageColor3 = Palette.Accent,
    }, "Normal")

    self:_cleanupSections()

    for _, Object in self._sections do
        Object:_applyTheme(Palette)
    end
    local OnThemeChanged = self._onThemeChanged
    if OnThemeChanged then OnThemeChanged(Palette) end
end

function Tab:_setSelected(
    Selected: boolean,
    Palette: Theme.Palette
)
    if self._destroyed then return end

    self.IsSelected = Selected
    local OnSelectionChanged = self._onSelectionChanged
    if OnSelectionChanged then OnSelectionChanged(Selected) else self.Page.Visible = Selected end
    self._palette = Palette

    self:_updateVisual(true)
end

function Tab:_cleanupSections()
    for Index = #self._sections, 1, -1 do
        if self._sections[Index].IsDestroyed then
            table.remove(self._sections, Index)
        end
    end
end

function Tab:CreateSection(
    Config: SectionConfig
): SectionObject

    assert(
        not self._destroyed,
        "[AstralFlow] Cannot create a section in a destroyed tab"
    )

    assert(
        type(Config) == "table"
            and type(Config.Name) == "string"
            and #Config.Name > 0,
        "[AstralFlow] Section requires a valid name"
    )

    assert(
        self:GetSection(Config.Name) == nil,
        "[AstralFlow] Section already exists: " .. Config.Name
    )

    self._nextSectionOrder += 1

    local Object = Section.new(
        Config,
        self.Page,
        self._palette,
        self._nextSectionOrder
    )

    table.insert(self._sections, Object)
    Object._onDestroyed = function()
        local Index = table.find(self._sections, Object)
        if Index then table.remove(self._sections, Index) end
    end

    return Object
end

function Tab:GetSection(Name: string): SectionObject?
    self:_cleanupSections()

    for _, Object in self._sections do
        if Object.Name == Name then
            return Object
        end
    end

    return nil
end

function Tab:GetSections(): { SectionObject }
    self:_cleanupSections()

    return table.clone(self._sections)
end

function Tab:GetSectionCount(): number
    self:_cleanupSections()

    return #self._sections
end

function Tab:RemoveSection(
    Target: string | SectionObject
): boolean

    self:_cleanupSections()

    local Object: SectionObject?

    if type(Target) == "string" then
        Object = self:GetSection(Target)
    else
        Object = Target
    end

    if not Object then
        return false
    end

    local Index = table.find(
        self._sections,
        Object
    )

    if not Index then
        return false
    end

    table.remove(self._sections, Index)
    Object._onDestroyed = nil

    Object:Destroy()

    return true
end

function Tab:ClearSections()
    local Sections = table.clone(self._sections)

    table.clear(self._sections)

    for _, Object in Sections do
        Object._onDestroyed = nil
        Object:Destroy()
    end

    self._nextSectionOrder = 0
end

function Tab:IsDestroyed(): boolean
    return self._destroyed
end


function Tab:Destroy()
    if self._destroyed then return end

    self._destroyed = true
    self.IsSelected = false

    local OnDispose = self._onDispose
    self._onDispose = nil
    self._onThemeChanged = nil
    self._onSelectionChanged = nil
    if OnDispose then OnDispose() end

    for _, Connection in self._connections do
        Connection:Disconnect()
    end

    table.clear(self._connections)

    self:ClearSections()

    Animation.Cancel(self.Button)
    Animation.Cancel(self._label)
    if self._description then
        Animation.Cancel(self._description)
        self._description = nil
    end
    Animation.Cancel(self._icon)
    Animation.Cancel(self._indicator)
    Animation.Cancel(self.Page)

    self.Button:Destroy()
    self.Page:Destroy()

    local OnDestroyed = self._onDestroyed
    self._onDestroyed = nil

    if OnDestroyed then
        OnDestroyed()
    end
end

return Tab