
--!strict
-- AstralFlow UI | Core/Section.lua

local UI = require(script.Parent.Parent.Utilities.Instance)
local Animation = require(script.Parent.Parent.Utilities.Tween)
local Icons = require(script.Parent.Parent.Utilities.Icons)
local Theme = require(script.Parent.Theme)
local BaseComponent = require(script.Parent.Parent.Components.BaseComponent)
local Button = require(script.Parent.Parent.Components.Button)
local Toggle = require(script.Parent.Parent.Components.Toggle)
local Slider = require(script.Parent.Parent.Components.Slider)
local Input = require(script.Parent.Parent.Components.Input)
local Dropdown = require(script.Parent.Parent.Components.Dropdown)
local Label = require(script.Parent.Parent.Components.Label)
local Paragraph = require(script.Parent.Parent.Components.Paragraph)
local Divider = require(script.Parent.Parent.Components.Divider)
local Keybind = require(script.Parent.Parent.Components.Keybind)

local ColorPicker = require(script.Parent.Parent.Components.ColorPicker)

local ProgressBar = require(script.Parent.Parent.Components.ProgressBar)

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
    _components: { ComponentObject },
    _nextComponentOrder: number,
    _onDestroyed: (() -> ())?,
}, Section))

export type ComponentObject = BaseComponent.ComponentObject

export type ButtonConfig = Button.Config
export type ButtonObject = Button.ButtonObject

export type ToggleConfig = Toggle.Config
export type ToggleObject = Toggle.ToggleObject

export type SliderConfig = Slider.Config
export type SliderObject = Slider.SliderObject

export type InputConfig = Input.Config
export type InputObject = Input.InputObject

export type DropdownConfig = Dropdown.Config
export type DropdownObject = Dropdown.DropdownObject

export type LabelConfig = Label.Config
export type LabelObject = Label.LabelObject

export type ParagraphConfig = Paragraph.Config
export type ParagraphObject = Paragraph.ParagraphObject

export type DividerConfig = Divider.Config
export type DividerObject = Divider.DividerObject

export type KeybindConfig = Keybind.Config
export type KeybindObject = Keybind.KeybindObject

export type ColorPickerConfig = ColorPicker.Config
export type ColorPickerObject = ColorPicker.ColorPickerObject

export type ProgressBarConfig = ProgressBar.Config
export type ProgressBarObject = ProgressBar.ProgressBarObject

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
        _components = {} :: { ComponentObject },
        _nextComponentOrder = 0,
        _onDestroyed = nil :: (() -> ())?,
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

    -- Propagate the palette to registered components.

    for _, Object in table.clone(self._components) do
        if not Object:IsDestroyed() then
            Object:_applyTheme(Palette)
        end
    end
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

function Section:CreateButton(
    Config: ButtonConfig
): ButtonObject

    assert(
        not self.IsDestroyed,
        "[AstralFlow] Cannot create a button in a destroyed section"
    )

    local Object = Button.new(
        Config,
        self.Content,
        self._palette
    )

    self:_registerComponent(Object)

    return Object
end

function Section:CreateToggle(
    Config: ToggleConfig
): ToggleObject

    assert(
        not self.IsDestroyed,
        "[AstralFlow] Cannot create a toggle in a destroyed section"
    )

    local Object = Toggle.new(
        Config,
        self.Content,
        self._palette
    )

    self:_registerComponent(Object)

    return Object
end

function Section:CreateSlider(
    Config: SliderConfig
): SliderObject

    assert(
        not self.IsDestroyed,
        "[AstralFlow] Cannot create a slider in a destroyed section"
    )

    local Object = Slider.new(
        Config,
        self.Content,
        self._palette
    )

    self:_registerComponent(Object)

    return Object
end

function Section:CreateInput(
    Config: InputConfig
): InputObject

    assert(
        not self.IsDestroyed,
        "[AstralFlow] Cannot create an input in a destroyed section"
    )

    local Object = Input.new(
        Config,
        self.Content,
        self._palette
    )

    self:_registerComponent(Object)

    return Object
end

function Section:CreateDropdown(
    Config: DropdownConfig
): DropdownObject

    assert(
        not self.IsDestroyed,
        "[AstralFlow] Cannot create a Dropdown in a destroyed section"
    )

    local Object = Dropdown.new(
        Config,
        self.Content,
        self._palette
    )

    self:_registerComponent(Object)

    return Object
end


function Section:CreateLabel(
    Config: LabelConfig
): LabelObject

    assert(
        not self.IsDestroyed,
        "[AstralFlow] Cannot create a Label in a destroyed section"
    )

    local Object = Label.new(
        Config,
        self.Content,
        self._palette
    )

    self:_registerComponent(Object)

    return Object
end

function Section:CreateParagraph(
    Config: ParagraphConfig
): ParagraphObject

    assert(
        not self.IsDestroyed,
        "[AstralFlow] Cannot create a Paragraph in a destroyed section"
    )

    local Object = Paragraph.new(
        Config,
        self.Content,
        self._palette
    )

    self:_registerComponent(Object)

    return Object
end

function Section:CreateDivider(
    Config: DividerConfig?
): DividerObject

    assert(
        not self.IsDestroyed,
        "[AstralFlow] Cannot create a Divider in a destroyed section"
    )

    local Object = Divider.new(
        Config,
        self.Content,
        self._palette
    )

    self:_registerComponent(Object)

    return Object
end


function Section:CreateKeybind(
    Config: KeybindConfig
): KeybindObject
    assert(
        not self.IsDestroyed,
        "[AstralFlow] Cannot create a keybind in a destroyed section"
    )

    local Object = Keybind.new(Config, self.Content, self._palette)
    self:_registerComponent(Object)

    return Object
end


function Section:CreateColorPicker(Config: ColorPickerConfig): ColorPickerObject
    assert(not self.IsDestroyed, "[AstralFlow] Cannot create a ColorPicker in a destroyed section")
    local Object = ColorPicker.new(Config, self.Content, self._palette)
    self:_registerComponent(Object)
    return Object
end

Section.ColorPicker = Section.CreateColorPicker

function Section:CreateProgressBar(Config: ProgressBarConfig): ProgressBarObject
    assert(not self.IsDestroyed, "[AstralFlow] Cannot create a ProgressBar in a destroyed section")
    local Object = ProgressBar.new(Config, self.Content, self._palette)
    self:_registerComponent(Object)
    return Object
end

-- Component management

function Section:_registerComponent(
    Object: ComponentObject
): ComponentObject

    assert(
        not self.IsDestroyed,
        "[AstralFlow] Cannot add a component to a destroyed section"
    )

    assert(
        not Object:IsDestroyed(),
        "[AstralFlow] Cannot register a destroyed component"
    )

    assert(
        Object._onDestroyed == nil,
        "[AstralFlow] Component is already registered"
    )

    assert(
        Object.Root.Parent == self.Content,
        "[AstralFlow] Invalid component parent"
    )

    self._nextComponentOrder += 1

    Object.Root.LayoutOrder =
        self._nextComponentOrder

    table.insert(self._components, Object)

    Object._onDestroyed = function()
        self:_detachComponent(Object)
    end

    Object:_applyTheme(self._palette)

    return Object
end

function Section:_detachComponent(
    Object: ComponentObject
)
    local Index = table.find(
        self._components,
        Object
    )

    if Index then
        table.remove(self._components, Index)
    end

    Object._onDestroyed = nil
end

function Section:GetComponent(
    Name: string
): ComponentObject?

    for _, Object in self._components do
        if not Object:IsDestroyed()
            and Object:GetName() == Name
        then
            return Object
        end
    end

    return nil
end

function Section:GetComponents(): { ComponentObject }
    local Components: { ComponentObject } = {}

    for _, Object in self._components do
        if not Object:IsDestroyed() then
            table.insert(Components, Object)
        end
    end

    return Components
end

function Section:GetComponentCount(): number
    return #self:GetComponents()
end

function Section:RemoveComponent(
    Target: string | ComponentObject
): boolean

    if self.IsDestroyed then
        return false
    end

    local Object: ComponentObject?

    if type(Target) == "string" then
        Object = self:GetComponent(Target)
    else
        Object = Target
    end

    if not Object
        or Object:IsDestroyed()
        or not table.find(self._components, Object)
    then
        return false
    end

    Object:Destroy()

    return true
end

function Section:ClearComponents()
    local Snapshot = table.clone(self._components)

    table.clear(self._components)

    for _, Object in Snapshot do
        Object._onDestroyed = nil
        Object:Destroy()
    end

    self._nextComponentOrder = 0
end

function Section:Destroy()
    if self.IsDestroyed then return end

    self.IsDestroyed = true

    -- Destroy registered component objects first.

    self:ClearComponents()

    Animation.Cancel(self.Root)

    for _, Descendant in self.Root:GetDescendants() do
        Animation.Cancel(Descendant)
    end

    self.Root:Destroy()
    local OnDestroyed = self._onDestroyed
    self._onDestroyed = nil
    if OnDestroyed then OnDestroyed() end
end

return Section