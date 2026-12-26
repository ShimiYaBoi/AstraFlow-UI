--!strict
-- AstralFlow UI | Core/ComponentFactory.lua
-- Shared component factories for Tab and Section. The host owns its registry,
-- layout order and lifetime; only the destination parent differs.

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

local Factory = {}

export type ComponentObject = BaseComponent.ComponentObject

-- Structural contract. Neither Tab nor Section is imported here.
export type Host = {
    _componentParent: Instance,
    _componentOwnerKind: string,
    _palette: Theme.Palette,
    _isComponentHostDestroyed: (any) -> boolean,
    _registerComponent: (any, ComponentObject) -> ComponentObject,
}

local function RequireLive(Owner: Host, Kind: string)
    assert(not Owner:_isComponentHostDestroyed(),
        "[AstralFlow] Cannot create a " .. Kind .. " in a destroyed " .. Owner._componentOwnerKind)
end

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

function Factory.CreateButton(Owner: Host, Config: ButtonConfig): ButtonObject
    RequireLive(Owner, "button")
    local Object = Button.new(Config, Owner._componentParent, Owner._palette)
    Owner:_registerComponent(Object)
    return Object
end

function Factory.CreateToggle(Owner: Host, Config: ToggleConfig): ToggleObject
    RequireLive(Owner, "toggle")
    local Object = Toggle.new(Config, Owner._componentParent, Owner._palette)
    Owner:_registerComponent(Object)
    return Object
end

function Factory.CreateSlider(Owner: Host, Config: SliderConfig): SliderObject
    RequireLive(Owner, "slider")
    local Object = Slider.new(Config, Owner._componentParent, Owner._palette)
    Owner:_registerComponent(Object)
    return Object
end

function Factory.CreateInput(Owner: Host, Config: InputConfig): InputObject
    RequireLive(Owner, "input")
    local Object = Input.new(Config, Owner._componentParent, Owner._palette)
    Owner:_registerComponent(Object)
    return Object
end

function Factory.CreateDropdown(Owner: Host, Config: DropdownConfig): DropdownObject
    RequireLive(Owner, "Dropdown")
    local Object = Dropdown.new(Config, Owner._componentParent, Owner._palette)
    Owner:_registerComponent(Object)
    return Object
end

function Factory.CreateLabel(Owner: Host, Config: LabelConfig): LabelObject
    RequireLive(Owner, "Label")
    local Object = Label.new(Config, Owner._componentParent, Owner._palette)
    Owner:_registerComponent(Object)
    return Object
end

function Factory.CreateParagraph(Owner: Host, Config: ParagraphConfig): ParagraphObject
    RequireLive(Owner, "Paragraph")
    local Object = Paragraph.new(Config, Owner._componentParent, Owner._palette)
    Owner:_registerComponent(Object)
    return Object
end

function Factory.CreateDivider(Owner: Host, Config: DividerConfig?): DividerObject
    RequireLive(Owner, "Divider")
    local Object = Divider.new(Config, Owner._componentParent, Owner._palette)
    Owner:_registerComponent(Object)
    return Object
end

function Factory.CreateKeybind(Owner: Host, Config: KeybindConfig): KeybindObject
    RequireLive(Owner, "keybind")
    local Object = Keybind.new(Config, Owner._componentParent, Owner._palette)
    Owner:_registerComponent(Object)
    return Object
end

function Factory.CreateColorPicker(Owner: Host, Config: ColorPickerConfig): ColorPickerObject
    RequireLive(Owner, "ColorPicker")
    local Object = ColorPicker.new(Config, Owner._componentParent, Owner._palette)
    Owner:_registerComponent(Object)
    return Object
end

function Factory.CreateProgressBar(Owner: Host, Config: ProgressBarConfig): ProgressBarObject
    RequireLive(Owner, "ProgressBar")
    local Object = ProgressBar.new(Config, Owner._componentParent, Owner._palette)
    Owner:_registerComponent(Object)
    return Object
end

return Factory
