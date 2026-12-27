
--!strict
-- AstralFlow UI | Core/Tab.lua

local UI = require(script.Parent.Parent.Utilities.Instance)
local Animation = require(script.Parent.Parent.Utilities.Tween)
local Theme = require(script.Parent.Theme)
local Icons = require(script.Parent.Parent.Utilities.Icons)
local Section = require(script.Parent.Section)
local ComponentFactory = require(script.Parent.ComponentFactory)

local Tab = {}
Tab.__index = Tab

export type Config = {
    Name: string,
    Icon: string?,
}

export type SectionConfig = Section.Config
export type SectionObject = Section.SectionObject
export type ComponentObject = ComponentFactory.ComponentObject
export type ButtonConfig = ComponentFactory.ButtonConfig
export type ButtonObject = ComponentFactory.ButtonObject
export type ToggleConfig = ComponentFactory.ToggleConfig
export type ToggleObject = ComponentFactory.ToggleObject
export type SliderConfig = ComponentFactory.SliderConfig
export type SliderObject = ComponentFactory.SliderObject
export type InputConfig = ComponentFactory.InputConfig
export type InputObject = ComponentFactory.InputObject
export type DropdownConfig = ComponentFactory.DropdownConfig
export type DropdownObject = ComponentFactory.DropdownObject
export type LabelConfig = ComponentFactory.LabelConfig
export type LabelObject = ComponentFactory.LabelObject
export type ParagraphConfig = ComponentFactory.ParagraphConfig
export type ParagraphObject = ComponentFactory.ParagraphObject
export type DividerConfig = ComponentFactory.DividerConfig
export type DividerObject = ComponentFactory.DividerObject
export type KeybindConfig = ComponentFactory.KeybindConfig
export type KeybindObject = ComponentFactory.KeybindObject
export type ColorPickerConfig = ComponentFactory.ColorPickerConfig
export type ColorPickerObject = ComponentFactory.ColorPickerObject
export type ProgressBarConfig = ComponentFactory.ProgressBarConfig
export type ProgressBarObject = ComponentFactory.ProgressBarObject

export type TabObject = typeof(setmetatable({} :: {
    Name: string,
    Icon: string?,
    NavigationButton: TextButton,
    Page: ScrollingFrame,
    IsSelected: boolean,

    _label: TextLabel,
    _description: TextLabel?,
    _emptyState: Frame?,
    _emptyIcon: ImageLabel?,
    _emptyText: TextLabel?,
    _icon: ImageLabel,
    _indicator: Frame,
    _compact: boolean,
    _hovered: boolean,
    _destroyed: boolean,
    _palette: Theme.Palette,
    _connections: { RBXScriptConnection },
    _sections: { SectionObject },
    _components: { ComponentObject },
    _componentParent: Instance,
    _componentOwnerKind: string,
    _nextContentOrder: number,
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

    -- A sibling of the scrolling page, not part of its UIListLayout/canvas.
    -- Only the selected, structurally empty tab shows this noninteractive group.
    local EmptyData = Icons.Get("inbox")
    local EmptyState = UI.Create("Frame", {
        Name = Config.Name .. "EmptyState",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(1, -24, 0, 84),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Active = false,
        Visible = false,
        ZIndex = 2,
    }, Content) :: Frame
    local EmptyIcon = UI.Create("ImageLabel", {
        Name = "Icon",
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.fromScale(0.5, 0),
        Size = UDim2.fromOffset(34, 34),
        BackgroundTransparency = 1,
        Image = if EmptyData then EmptyData.Image else "",
        ImageRectSize = if EmptyData then EmptyData.ImageRectSize else Vector2.zero,
        ImageRectOffset = if EmptyData then EmptyData.ImageRectOffset else Vector2.zero,
        ImageColor3 = Palette.Muted,
        ScaleType = Enum.ScaleType.Fit,
        Visible = EmptyData ~= nil,
        Active = false,
        ZIndex = 2,
    }, EmptyState) :: ImageLabel
    local EmptyText = UI.Create("TextLabel", {
        Name = "Message",
        Position = UDim2.fromOffset(0, 44),
        Size = UDim2.new(1, 0, 0, 32),
        BackgroundTransparency = 1,
        Text = "This tab is empty",
        TextColor3 = Palette.Muted,
        TextSize = 14,
        Font = Enum.Font.GothamMedium,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextYAlignment = Enum.TextYAlignment.Center,
        Active = false,
        ZIndex = 2,
    }, EmptyState) :: TextLabel

    local Self = setmetatable({
        Name = Config.Name,
        Icon = Config.Icon,

        NavigationButton = Button,
        Page = Page,
        IsSelected = false,

        _label = Label,
        _description = nil :: TextLabel?,
        _emptyState = EmptyState :: Frame?,
        _emptyIcon = EmptyIcon :: ImageLabel?,
        _emptyText = EmptyText :: TextLabel?,
        _icon = Icon,
        _indicator = Indicator,
        _compact = false,
        _hovered = false,
        _destroyed = false,
        _palette = Palette,
        _connections = {} :: { RBXScriptConnection },
        _sections = {} :: { SectionObject },
        _components = {} :: { ComponentObject },
        _componentParent = Page :: Instance,
        _componentOwnerKind = "tab",
        _nextContentOrder = 0,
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

    table.insert(Self._connections, Page:GetPropertyChangedSignal("Visible"):Connect(function()
        Self:_refreshEmptyState()
    end))
    table.insert(Self._connections, Page.Destroying:Connect(function()
        Self:_disableEmptyState()
    end))
    Self:_updateVisual(false)
    Self:_refreshEmptyState()

    return Self
end

function Tab:_refreshEmptyState()
    local State = self._emptyState
    if self._destroyed or not State then return end
    State.Visible = self.IsSelected and self.Page.Visible
        and #self._sections == 0 and #self._components == 0
    local Icon, Text = self._emptyIcon, self._emptyText
    if Icon then Icon.ImageColor3 = self._palette.Muted end
    if Text then Text.TextColor3 = self._palette.Muted end
end

-- Home owns its own dashboard, even if its stats and component lists are empty.
function Tab:_disableEmptyState()
    local State = self._emptyState
    self._emptyState = nil
    self._emptyIcon = nil
    self._emptyText = nil
    if State then State:Destroy() end
end

-- Optional second line used by the built-in home tab only. Ordinary tabs
-- keep their existing navigation button dimensions and label positions.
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

-- Internal metadata changes preserve page, registry identity and selection.
function Tab:_setName(Name: string)
    if self._destroyed then return end
    self.Name = Name
    self.NavigationButton.Name = Name .. "Tab"
    self.Page.Name = Name .. "Page"
    if self._emptyState then self._emptyState.Name = Name .. "EmptyState" end
    self._label.Text = Name
end

function Tab:_setIcon(Name: string)
    if self._destroyed then return end
    local Data = Icons.Get(Name)
    self.Icon = Name
    self._icon.Image = if Data then Data.Image else ""
    self._icon.ImageRectSize = if Data then Data.ImageRectSize else Vector2.zero
    self._icon.ImageRectOffset = if Data then Data.ImageRectOffset else Vector2.zero
    self._icon.Visible = Data ~= nil
    self:_layoutLabels()
    self:_updateVisual(false)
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
            }, self.NavigationButton) :: TextLabel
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
    self.NavigationButton.Size = if Compact then UDim2.fromOffset(Width, 44) else UDim2.new(1, 0, 0, 38)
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

    Apply(self.NavigationButton, {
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
    self:_refreshEmptyState()

    Animation.Play(self.Page, {
        ScrollBarImageColor3 = Palette.Accent,
    }, "Normal")

    self:_cleanupSections()

    for _, Object in self._sections do
        Object:_applyTheme(Palette)
    end
    for _, Object in table.clone(self._components) do
        if not Object:IsDestroyed() then Object:_applyTheme(Palette) end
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
    self:_refreshEmptyState()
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

    self._nextContentOrder += 1

    local Object = Section.new(
        Config,
        self.Page,
        self._palette,
        self._nextContentOrder
    )

    table.insert(self._sections, Object)
    Object._onDestroyed = function()
        local Index = table.find(self._sections, Object)
        if Index then table.remove(self._sections, Index) end
        self:_refreshEmptyState()
    end
    self:_refreshEmptyState()

    return Object
end

-- Short factory alias; sections retain their existing ownership.
Tab.Section = Tab.CreateSection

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
    self:_refreshEmptyState()

    return true
end

function Tab:ClearSections()
    local Sections = table.clone(self._sections)

    table.clear(self._sections)

    for _, Object in Sections do
        Object._onDestroyed = nil
        Object:Destroy()
    end

    if #self._sections == 0 and #self._components == 0 then
        self._nextContentOrder = 0
    end
    self:_refreshEmptyState()
end

-- Tab-owned components sit directly in Page, not in an invisible Section.
-- The mixed section/component order is monotonic while either kind remains.
function Tab:_isComponentHostDestroyed(): boolean
    return self._destroyed
end

Tab.CreateButton = ComponentFactory.CreateButton
Tab.Button = Tab.CreateButton
Tab.CreateToggle = ComponentFactory.CreateToggle
Tab.Toggle = Tab.CreateToggle
Tab.CreateSlider = ComponentFactory.CreateSlider
Tab.Slider = Tab.CreateSlider
Tab.CreateInput = ComponentFactory.CreateInput
Tab.Input = Tab.CreateInput
Tab.CreateDropdown = ComponentFactory.CreateDropdown
Tab.Dropdown = Tab.CreateDropdown
Tab.CreateLabel = ComponentFactory.CreateLabel
Tab.Label = Tab.CreateLabel
Tab.CreateParagraph = ComponentFactory.CreateParagraph
Tab.Paragraph = Tab.CreateParagraph
Tab.CreateDivider = ComponentFactory.CreateDivider
Tab.Divider = Tab.CreateDivider
Tab.CreateKeybind = ComponentFactory.CreateKeybind
Tab.Keybind = Tab.CreateKeybind
Tab.CreateColorPicker = ComponentFactory.CreateColorPicker
Tab.ColorPicker = Tab.CreateColorPicker
Tab.CreateProgressBar = ComponentFactory.CreateProgressBar
Tab.ProgressBar = Tab.CreateProgressBar

function Tab:_registerComponent(Object: ComponentObject): ComponentObject
    assert(not self._destroyed, "[AstralFlow] Cannot add a component to a destroyed tab")
    assert(not Object:IsDestroyed(), "[AstralFlow] Cannot register a destroyed component")
    assert(Object._onDestroyed == nil, "[AstralFlow] Component is already registered")
    assert(Object.Root.Parent == self.Page, "[AstralFlow] Invalid component parent")

    self._nextContentOrder += 1
    Object.Root.LayoutOrder = self._nextContentOrder
    table.insert(self._components, Object)
    Object._onDestroyed = function()
        self:_detachComponent(Object)
    end
    Object:_applyTheme(self._palette)
    self:_refreshEmptyState()
    return Object
end

function Tab:_detachComponent(Object: ComponentObject)
    local Index = table.find(self._components, Object)
    if Index then table.remove(self._components, Index) end
    Object._onDestroyed = nil
    self:_refreshEmptyState()
end

-- These methods intentionally inspect direct components only.
-- Components within sections continue to belong to their respective sections.
function Tab:GetComponent(Name: string): ComponentObject?
    for _, Object in self._components do
        if not Object:IsDestroyed() and Object:GetName() == Name then return Object end
    end
    return nil
end

function Tab:GetComponents(): { ComponentObject }
    local Result: { ComponentObject } = {}
    for _, Object in self._components do
        if not Object:IsDestroyed() then table.insert(Result, Object) end
    end
    return Result
end

function Tab:GetComponentCount(): number
    return #self:GetComponents()
end

function Tab:RemoveComponent(Target: string | ComponentObject): boolean
    if self._destroyed then return false end
    local Object = if type(Target) == "string" then self:GetComponent(Target) else Target
    if not Object or Object:IsDestroyed() or not table.find(self._components, Object) then return false end
    Object:Destroy()
    return true
end

function Tab:ClearComponents()
    local Snapshot = table.clone(self._components)
    table.clear(self._components)
    for _, Object in Snapshot do
        Object._onDestroyed = nil
        Object:Destroy()
    end
    if #self._sections == 0 and #self._components == 0 then
        self._nextContentOrder = 0
    end
    self:_refreshEmptyState()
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

    self:ClearComponents()
    self:ClearSections()

    Animation.Cancel(self.NavigationButton)
    Animation.Cancel(self._label)
    if self._description then
        Animation.Cancel(self._description)
        self._description = nil
    end
    Animation.Cancel(self._icon)
    Animation.Cancel(self._indicator)
    Animation.Cancel(self.Page)

    self:_disableEmptyState()
    self.NavigationButton:Destroy()
    self.Page:Destroy()

    local OnDestroyed = self._onDestroyed
    self._onDestroyed = nil

    if OnDestroyed then
        OnDestroyed()
    end
end

return Tab
