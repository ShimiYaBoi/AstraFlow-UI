# AstralFlow UI — Public API Reference

**Version:** 0.1.0-alpha  
**Milestone:** Stage 10.7.2 — Public API Documentation Review  
**Status:** Development snapshot; Stage 10.6 verified, final merge pending.

This reference documents the implemented public API from the audited Stage 10.6.5B runtime and Stage 10.6.6B regression updates. Private underscore-prefixed methods and implementation helpers are intentionally omitted. Signatures are Luau-style reference notation (not executable calls); `?` means optional/nilable. A method without a return annotation returns no documented value.

## Contents

- [Getting started](#getting-started)
- [Library](#library)
- [Window](#window)
- [Tab](#tab)
- [Section](#section)
- [Components](#components)
- [Shared interaction and lifecycle](#shared-interaction-and-lifecycle)
- [Keybind management](#keybind-management)
- [Notifications](#notifications)
- [Modal dialogs](#modal-dialogs)
- [Standalone popups](#standalone-popups)
- [Shared types](#shared-types)
- [Upcoming API](#upcoming-api)

## Getting started

```lua
local Library = require(game:GetService("ReplicatedStorage"):WaitForChild("AstralFlow"))
local Window = Library:CreateWindow({
    Title = "AstralFlow UI",
    Icon = "orbit",
    Theme = "Dark",
    Size = Vector2.new(680, 440),
})
local Tab = Window:CreateTab({Name = "Main", Icon = "settings"})
local Section = Tab:CreateSection({Name = "General"})
Section:CreateButton({
    Name = "Notify",
    Callback = function()
        Library:Notify({Title = "Success", Type = "Success"})
    end,
})
```

For the standalone distribution, require the bundled ModuleScript named `AstralFlowStandalone` instead. Both distributions expose the same public API; do not load both into a production workspace at once.

Hierarchy: Library → Window → Tab → Section → Component. Notifications and standalone popups belong to the library; modal dialogs belong to a window.

## Library

`Library.Name` and `Library.Version` expose the library name and version. Built-in themes are Dark and Light.

### Public methods

```luau
Library:CreateWindow(Config: WindowConfig?): WindowObject
Library:GetWindows(): { WindowObject }
Library:GetWindowCount(): number
Library:SetKeybindConflictPolicy(Policy: KeybindConflictPolicy): boolean
Library:GetKeybindConflictPolicy(): KeybindConflictPolicy
Library:GetKeybinds(): {KeybindBinding}
Library:GetKeybindCount(): number
Library:GetKeybindsForKey(Key: Enum.KeyCode?): {KeybindBinding}
Library:HasKeybindConflict(Key: Enum.KeyCode?): boolean
Library:GetKeybindConflicts(): {KeybindConflict}
Library:Notify(Config: NotificationConfig?): NotificationObject
Library:GetNotifications(): { NotificationObject }
Library:GetNotificationCount(): number
Library:GetVisibleNotifications(): { NotificationObject }
Library:GetVisibleNotificationCount(): number
Library:GetQueuedNotifications(): { NotificationObject }
Library:GetQueuedNotificationCount(): number
Library:GetMaxVisibleNotifications(): number
Library:ClearNotifications()
Library:SetMaxVisibleNotifications(Value: number)
Library:ConfigureNotifications(Config: NotificationConfiguration)
Library:GetNotificationConfiguration(): NotificationConfiguration
Library:ResetNotificationConfiguration()
Library:CreatePopup(Config: PopupConfig?): PopupObject
Library:Popup(Config: PopupConfig?): PopupObject
Library:GetPopups(): { PopupObject }
Library:GetPopupCount(): number
Library:DestroyAllPopups()
Library:DestroyAll()
Library:RegisterTheme(Name: string, Colors: Palette)
Library:GetThemes(): { string }
Library:GetTheme(Name: string?): Palette
Library:SetDefaultTheme(Name: string)
Library:GetDefaultTheme(): string
Library:SetTheme(Name: string)
Library:GetVersion(): string
Library:GetIcon(Name: string): Icons.IconData?
Library:GetIcons(): { string }
Library:HasIcon(Name: string): boolean
```

The notification and popup methods are detailed in their respective sections below.

`SetDefaultTheme` sets the default for subsequent windows. `SetTheme` also updates existing windows, popups and the global notification palette (subject to notification overrides). SetDefaultTheme also refreshes the notification palette when its queue is empty. `DestroyAll` closes all windows, destroys popups and clears global notifications; the library can be reused afterward. Keybind conflict policy persists.

## Window

### Configuration

```luau
export type Config = {
    Title: string?,
    Subtitle: string?,
    Icon: string?,
    ToggleKey: Enum.KeyCode?,
    Parent: Instance?,
    Size: Vector2?,
    MinSize: Vector2?,
    Accent: Color3?,
    Theme: string?,
    MaxVisibleNotifications: number?,
}
```

### Public methods

```luau
Window:CreateTab(Config: TabConfig): TabObject
Window:GetTab(Name: string): TabObject?
Window:GetTabs(): { TabObject }
Window:GetActiveTab(): TabObject?
Window:SelectTab(Target: string | TabObject)
Window:GetTabCount(): number
Window:RemoveTab(Target: string | TabObject): boolean
Window:ClearTabs()
Window:GetActiveDialog(): DialogObject?
Window:HasActiveDialog(): boolean
Window:Dialog(Settings: DialogConfig?): DialogObject
Window:DismissDialog(): boolean
Window:Notify(Config: NotificationConfig?): NotificationObject
Window:GetNotifications(): { NotificationObject }
Window:GetNotificationCount(): number
Window:ClearNotifications()
Window:SetMaxVisibleNotifications(Value: number)
Window:GetMaxVisibleNotifications(): number
Window:GetVisibleNotifications(): { NotificationObject }
Window:GetVisibleNotificationCount(): number
Window:GetQueuedNotifications(): { NotificationObject }
Window:GetQueuedNotificationCount(): number
Window:SetTitle(title: string)
Window:GetIcon(): string?
Window:SetIcon(Name: string?)
Window:SetTheme(name: string)
Window:GetTheme(): string
Window:GetPalette(): Theme.Palette
Window:SetAccent(accent: Color3)
Window:ResetAccent()
Window:IsVisible(): boolean
Window:Show(): boolean
Window:Hide(): boolean
Window:Toggle(): boolean
Window:GetKeybinds(): {KeybindBinding}
Window:GetKeybindCount(): number
Window:GetToggleKey(): Enum.KeyCode?
Window:SetToggleKey(Key: Enum.KeyCode?): boolean
Window:Minimize()
Window:Maximize()
Window:Restore()
Window:Close()
```

```luau
Window:Destroy() -- alias for Close()
```

### Lifecycle and state

- The X control calls `Hide()`, not `Close()`. `Close()` and `Destroy()` permanently destroy the window.
- `Show()`, `Hide()`, and `Toggle()` return true when the visibility changes; otherwise false.
- Hide preserves position, size, selected tab, theme, component values, and minimize/maximize state.
- Active modal dialogs block hiding; opening a modal while hidden is rejected.
- Hiding cancels recording and pointer gestures in that window; assigned component hotkeys remain active.
- RightShift is the default toggle key. Supply `ToggleKey` in configuration or call `SetToggleKey()` at runtime. Constructor nil means default; runtime nil disables toggling. Invalid keys raise a validation error without changing the previous binding. An unchanged or policy-rejected assignment returns false.
- A shared dispatcher gives recording exclusive ownership of the entire keypress. Focused TextBoxes, processed input and mounted modals suppress window toggles and component activation.
- Duplicate assignments trigger multiple actions under the default Allow policy. Reject and Replace constrain subsequent assignments.
- State properties: `IsMinimized`, `IsMaximized`, `IsClosed` (booleans).

## Tab

### Configuration

```luau
export type Config = {
    Name: string,
    Icon: string?,
}
```

```luau
Tab:CreateSection(Config: SectionConfig): SectionObject
Tab:GetSection(Name: string): SectionObject?
Tab:GetSections(): { SectionObject }
Tab:GetSectionCount(): number
Tab:RemoveSection(Target: string | SectionObject): boolean
Tab:ClearSections()
Tab:IsDestroyed(): boolean
Tab:Destroy()
```

## Section

### Configuration

```luau
export type Config = {
    Name: string,
    Icon: string?,
}
```

```luau
Section:SetVisible(Visible: boolean)
Section:IsVisible(): boolean
Section:GetPalette(): Theme.Palette
Section:CreateButton(Config: ButtonConfig): ButtonObject
Section:CreateToggle(Config: ToggleConfig): ToggleObject
Section:CreateSlider(Config: SliderConfig): SliderObject
Section:CreateInput(Config: InputConfig): InputObject
Section:CreateDropdown(Config: DropdownConfig): DropdownObject
Section:CreateLabel(Config: LabelConfig): LabelObject
Section:CreateParagraph(Config: ParagraphConfig): ParagraphObject
Section:CreateDivider(Config: DividerConfig?): DividerObject
Section:CreateKeybind(Config: KeybindConfig): KeybindObject
Section:CreateColorPicker(Config: ColorPickerConfig): ColorPickerObject
Section:CreateProgressBar(Config: ProgressBarConfig): ProgressBarObject
Section:ColorPicker(Config: ColorPickerConfig): ColorPickerObject
Section:GetComponent(Name: string): ComponentObject?
Section:GetComponents(): { ComponentObject }
Section:GetComponentCount(): number
Section:RemoveComponent(Target: string | ComponentObject): boolean
Section:ClearComponents()
Section:Destroy()
```

Component lookup and removal accept the documented name/object targets. Section theme and accent changes propagate automatically to registered components. The `IsDestroyed` boolean property indicates section destruction.

## Components

Every component inherits the following BaseComponent methods. The common configuration requires `Name` and accepts optional `Visible` and `Enabled`; Divider is the exception, with an optional name.

```luau
export type Config = {
    Name: string,
    Visible: boolean?,
    Enabled: boolean?,
}
```

```luau
Component:GetPalette(): Theme.Palette
Component:GetName(): string
Component:GetType(): string
Component:SetVisible(Visible: boolean)
Component:IsVisible(): boolean
Component:SetEnabled(Enabled: boolean)
Component:IsEnabled(): boolean
Component:IsDestroyed(): boolean
Component:Destroy()
```

### Button

Create with `Section:CreateButton(Config)`.

#### Configuration

```luau
export type Config = BaseComponent.Config & {
    Description: string?,
    Icon: string?,
    Callback: (() -> ())?,
}
```

#### Additional public methods

```luau
Button:SetName(Name: string)
Button:SetDescription(Value: string?)
Button:SetIcon(Value: string?)
Button:SetCallback(Value: (() -> ())?)
Button:Fire(): boolean
```

### Toggle

Create with `Section:CreateToggle(Config)`.

#### Configuration

```luau
export type Config = BaseComponent.Config & {
    Description: string?,
    Icon: string?,
    Default: boolean?,
    Callback: ((boolean) -> ())?,
}
```

#### Additional public methods

```luau
Toggle:GetValue(): boolean
Toggle:SetValue(NewValue: boolean, Silent: boolean?): boolean
Toggle:Toggle(Silent: boolean?): boolean
Toggle:SetName(Name: string)
Toggle:SetDescription(NewDescription: string?)
Toggle:SetIcon(NewIcon: string?)
Toggle:SetCallback(NewCallback: ((boolean) -> ())?)
```

### Slider

Create with `Section:CreateSlider(Config)`.

#### Configuration

```luau
export type Config = BaseComponent.Config & {
    Description: string?,
    Icon: string?,

    Min: number?,
    Max: number?,
    Default: number?,
    Increment: number?,

    Suffix: string?,

    Callback: ((number) -> ())?,
}
```

#### Additional public methods

```luau
Slider:GetValue(): number
Slider:SetValue(NewValue: number, Silent: boolean?): boolean
Slider:GetRange(): (number, number)
Slider:SetRange(NewMin: number, NewMax: number, Silent: boolean?)
Slider:GetIncrement(): number
Slider:SetIncrement(NewIncrement: number, Silent: boolean?)
Slider:SetSuffix(NewSuffix: string)
Slider:SetName(Name: string)
Slider:SetDescription(NewDescription: string?)
Slider:SetIcon(NewIcon: string?)
Slider:SetCallback(NewCallback: ((number) -> ())?)
```

### Input

Create with `Section:CreateInput(Config)`.

#### Configuration

```luau
export type Config = BaseComponent.Config & {
    Description: string?,
    Icon: string?,

    Default: string?,
    Placeholder: string?,

    MaxLength: number?,
    Numeric: boolean?,
    AllowEmpty: boolean?,
    ClearOnSubmit: boolean?,

    CallbackMode: CallbackMode?,
    Callback: ((string) -> ())?,
}
```

#### Additional public methods

```luau
Input:GetValue(): string
Input:SetValue(NewValue: string, Silent: boolean?): boolean
Input:Clear(Silent: boolean?): boolean
Input:Submit(): boolean
Input:Focus(): boolean
Input:ReleaseFocus()
Input:IsFocused(): boolean
Input:SetPlaceholder(Placeholder: string)
Input:SetMaxLength(NewMaxLength: number?)
Input:SetName(Name: string)
Input:SetDescription(NewDescription: string?)
Input:SetIcon(NewIcon: string?)
Input:SetCallback(NewCallback: ((string) -> ())?)
```

Input callback modes: `"Submit"`, `"FocusLost"`, and `"Changed"`.

### Dropdown

Create with `Section:CreateDropdown(Config)`.

#### Configuration

```luau
export type Config = BaseComponent.Config & {
    Description: string?,
    Icon: string?,

    Options: {string}?,
    Default: Value,

    Multi: boolean?,
    Searchable: boolean?,

    Placeholder: string?,
    MaxVisibleOptions: number?,
    CloseOnSelect: boolean?,

    Callback: ((Value) -> ())?,
}
```

#### Additional public methods

```luau
Dropdown:GetValue(): Value
Dropdown:SetValue(NewValue: Value, Silent: boolean?): boolean
Dropdown:Clear(Silent: boolean?): boolean
Dropdown:SelectAll(Silent: boolean?): boolean
Dropdown:GetOptions(): {string}
Dropdown:HasOption(Option: string): boolean
Dropdown:SetOptions(NewOptions: {string}, Silent: boolean?): boolean
Dropdown:AddOption(Option: string): boolean
Dropdown:RemoveOption(Option: string, Silent: boolean?): boolean
Dropdown:Open(): boolean
Dropdown:Close(): boolean
Dropdown:Toggle(): boolean
Dropdown:IsOpen(): boolean
Dropdown:SetSearch(NewQuery: string)
Dropdown:SetPlaceholder(NewPlaceholder: string)
Dropdown:SetName(Name: string)
Dropdown:SetDescription(NewDescription: string?)
Dropdown:SetIcon(NewIcon: string?)
Dropdown:SetCallback(NewCallback: ((Value) -> ())?)
```

`Value` is `string | {string} | nil`. Multi-selection accepts a list of selected options.

### Label

Create with `Section:CreateLabel(Config)`.

#### Configuration

```luau
export type Config = BaseComponent.Config & {
    Text: string?,
    Icon: string?,
    Color: Color3?,
}
```

#### Additional public methods

```luau
Label:GetText(): string
Label:SetText(NewText: string)
Label:GetColor(): Color3
Label:SetColor(Color: Color3?)
Label:ResetColor()
Label:SetName(Name: string)
Label:SetIcon(NewIcon: string?)
```

### Paragraph

Create with `Section:CreateParagraph(Config)`.

#### Configuration

```luau
export type Config = BaseComponent.Config & {
    Text: string?,
    Icon: string?,
    Color: Color3?,
}
```

#### Additional public methods

```luau
Paragraph:GetText(): string
Paragraph:SetText(NewText: string)
Paragraph:GetColor(): Color3
Paragraph:SetColor(Color: Color3?)
Paragraph:ResetColor()
Paragraph:SetName(Name: string)
Paragraph:SetIcon(NewIcon: string?)
```

### Divider

Create with `Section:CreateDivider(Config?)`.

#### Configuration

```luau
export type Config = {
    Name: string?,
    Text: string?,
    Color: Color3?,

    Visible: boolean?,
    Enabled: boolean?,
}
```

#### Additional public methods

```luau
Divider:GetText(): string
Divider:SetText(NewText: string)
Divider:GetColor(): Color3
Divider:SetColor(Color: Color3?)
Divider:ResetColor()
Divider:SetName(NewName: string)
```

All configuration fields are optional; use `Section:CreateDivider()` for a plain divider.

### Keybind

Create with `Section:CreateKeybind(Config)`.

#### Configuration

```luau
export type Config = {
    Name: string,
    Description: string?,
    Icon: string?,
    Default: Key?,
    Enabled: boolean?,
    Visible: boolean?,
    Callback: ActivationCallback?,
    OnChanged: ChangedCallback?,
}
```

#### Additional public methods

```luau
Keybind:GetValue(): Key?
Keybind:GetDefault(): Key?
Keybind:HasConflict(): boolean
Keybind:GetConflicts(): {KeybindBinding}
Keybind:SetValue(Value: Key?, Silent: boolean?): boolean
Keybind:Clear(Silent: boolean?): boolean
Keybind:Reset(Silent: boolean?): boolean
Keybind:IsRecording(): boolean
Keybind:StartRecording(): boolean
Keybind:CancelRecording(): boolean
Keybind:SetName(Name: string)
Keybind:SetDescription(Value: string?)
Keybind:SetIcon(Value: string?)
Keybind:SetCallback(Callback: ValueModel.ActivationCallback?)
Keybind:SetOnChanged(Callback: ValueModel.ChangedCallback?)
```

`Key` is `Enum.KeyCode`. `Callback` receives the activated key; `OnChanged` receives the new key or nil. Escape cancels; Backspace clears. Only one row can record at a time. Clicking outside the window, switching tabs, hiding/minimizing the window or hiding/disabling/destroying the row cancels capture. Processed keyboard events, focused text boxes and mounted modal dialogs suppress normal activation. Opening a modal cancels recording. Duplicate assigned keys activate independently under Allow. Reject and Replace enforce policy on subsequent assignments. During recording, a rejected non-silent assignment shows Key in use or Window key in use for 1.2 seconds and permits immediate retry.

```lua
local Binding = Section:CreateKeybind({
    Name = "Sprint",
    Default = Enum.KeyCode.LeftShift,
    Icon = "keyboard",
    Callback = function(Key) print("Activated", Key.Name) end,
    OnChanged = function(Key) print("Changed", Key and Key.Name or "None") end,
})
Binding:SetValue(Enum.KeyCode.Q)
```

### ColorPicker

Create with `Section:CreateColorPicker(Config)` (alias: `Section:ColorPicker(Config)`).

```luau
export type Config = BaseComponent.Config & {
    Description: string?,
    Icon: string?,
    Default: Color3?,
    Callback: ((Color3) -> ())?,
}
```

Default: white. All base component methods apply.

```luau
ColorPicker:GetValue(): Color3
ColorPicker:SetValue(Color: Color3, Silent: boolean?): boolean
ColorPicker:GetDefault(): Color3
ColorPicker:Reset(Silent: boolean?): boolean
ColorPicker:GetRGB(): (number, number, number)
ColorPicker:SetRGB(R: number, G: number, B: number, Silent: boolean?): boolean
ColorPicker:GetHSV(): (number, number, number)
ColorPicker:SetHSV(H: number, S: number, V: number, Silent: boolean?): boolean
ColorPicker:GetHex(): string
ColorPicker:SetHex(Hex: string, Silent: boolean?): boolean
ColorPicker:Open(): boolean
ColorPicker:Close(): boolean
ColorPicker:Toggle(): boolean
ColorPicker:IsOpen(): boolean
ColorPicker:SetName(Name: string)
ColorPicker:SetDescription(Value: string?)
ColorPicker:SetIcon(Value: string?)
ColorPicker:SetCallback(Callback: ((Color3) -> ())?)
```

- RGB setters accept integers 0–255. RGB getters round to nearest byte; the underlying color retains precision.
- HSV accepts 0–1. Hue is retained at gray, and hue/saturation at black.
- HEX accepts six hex digits with optional leading hash. Getter returns uppercase with hash.
- Setters return true only when the Color3 changes; HSV coordinates may change without a Color3 change. Silent suppresses callbacks, not visual updates.
- Invalid API inputs raise errors without changing state. Invalid UI edits restore the last valid display.
- Valid text edits commit on Enter or ordinary focus loss. Collapse, hide, disable and destroy cancel pending edits. Modal interaction is blocked.
- Programmatic setters remain available while disabled or hidden; destroyed objects are inert.
- Open/Close/Toggle report whether panel state changed; opening is blocked while hidden, disabled or a modal is mounted.
- Dragging updates live; callbacks execute after visual synchronization. Theme changes never change the selected color.

```lua
local Picker = Section:CreateColorPicker({
    Name = "Accent",
    Icon = "palette",
    Default = Color3.fromRGB(139, 92, 246),
    Callback = function(Color)
        Window:SetAccent(Color)
    end,
})
Picker:SetHex("#FF8800")
Picker:Reset(true)
```

### ProgressBar

Create with `Section:CreateProgressBar(Config)`. Read-only, programmatically controlled progress.

```luau
export type DisplayMode = "Percentage" | "Fraction" | "Value" | "None"
export type Config = BaseComponent.Config & {
    Description: string?, Icon: string?,
    Min: number?, Max: number?, Default: number?,
    DisplayMode: DisplayMode?, Suffix: string?, Precision: number?,
    Color: Color3?, Animated: boolean?, AnimationDuration: number?,
    Indeterminate: boolean?, Callback: ((number) -> ())?,
}
```

Defaults: range 0–100, value Min, Percentage, empty suffix, precision 0, theme accent, animated true, duration 0.25 seconds, indeterminate false.

```luau
ProgressBar:GetValue(): number
ProgressBar:GetDefault(): number
ProgressBar:SetValue(Value: number, Silent: boolean?): boolean
ProgressBar:Increment(Amount: number?, Silent: boolean?): boolean
ProgressBar:Decrement(Amount: number?, Silent: boolean?): boolean
ProgressBar:Reset(Silent: boolean?): boolean
ProgressBar:Complete(Silent: boolean?): boolean
ProgressBar:IsComplete(): boolean
ProgressBar:GetRange(): (number, number)
ProgressBar:SetRange(Min: number, Max: number, Silent: boolean?): boolean
ProgressBar:GetProgress(): number
ProgressBar:SetProgress(Progress: number, Silent: boolean?): boolean
ProgressBar:GetPercentage(): number
ProgressBar:SetPercentage(Percentage: number, Silent: boolean?): boolean
ProgressBar:SetDisplayMode(Mode: DisplayMode)
ProgressBar:GetDisplayMode(): DisplayMode
ProgressBar:SetSuffix(Suffix: string)
ProgressBar:SetPrecision(Precision: number)
ProgressBar:SetAnimated(Animated: boolean)
ProgressBar:SetAnimationDuration(Duration: number)
ProgressBar:SetColor(Color: Color3?)
ProgressBar:GetColor(): Color3
ProgressBar:SetIndeterminate(Enabled: boolean)
ProgressBar:IsIndeterminate(): boolean
ProgressBar:SetName(Name: string)
ProgressBar:SetDescription(Value: string?)
ProgressBar:SetIcon(Value: string?)
ProgressBar:SetCallback(Callback: ((number) -> ())?)
```

All base component methods apply. Values clamp to the finite range; range must be increasing. Normalized progress clamps to 0–1 and percentage to 0–100. Increment/decrement accept finite nonnegative amounts, default 1. SetRange reports range changes and invokes callback only if current value is clamped. Reset retains the initially clamped default, clamped again to current range. Other value setters report whether value changed. Silent updates suppress callbacks. Precision 0–6; suffix applies to Value and Fraction. Invalid API values raise errors without changing state. Labels update immediately; fill animation is interruptible and snaps when hidden, disabled or animations are off. Indeterminate displays a 30% segment moving in a 1.4s loop and Loading... unless mode None; stores values normally and restores determinate fill when disabled. Hidden or disabled stops the loop; static segment when animations are disabled. SetColor(nil) restores theme accent; custom color applies to icon, label and fill, disabled visuals muted. GetColor returns effective configured/theme color. Destruction releases animations and connections.

```lua
local P = Section:CreateProgressBar({
    Name = "Loading", Icon = "download", Max = 50, DisplayMode = "Fraction",
})
P:SetValue(25)
P:SetIndeterminate(true)
P:SetIndeterminate(false)
P:Complete()
```

## Shared interaction and lifecycle

- Slider dragging, ColorPicker saturation/value and hue dragging, and window dragging/resizing share exclusive pointer ownership across windows. The first eligible gesture owns the interaction until it ends or is canceled.
- On touch devices, only the initiating touch can move or end its gesture; unrelated touch events are ignored. Mouse movement and release are handled separately.
- Mounting a modal cancels active managed pointer gestures. Losing application window focus also releases ownership.
- Hiding, minimizing or closing a window cancels gestures in its subtree; hiding/disabling/removing a component or switching away from a tab cancels its ineligible gesture.
- Pointer restrictions concern physical interaction, not programmatic value setters. Programmatic updates can still be used for cross-component callbacks.
- Removing a component, section or tab disposes its descendants as applicable. Closing a window removes it from the library registry, disposes its modal and descendants, and unregisters its toggle key and component keybinds. Closing one window does not clear the shared notification queue or destroy unrelated windows/popups.
- Repeated explicit destruction is safe. Component `IsVisible()` reports the component's own visibility flag, not the visibility of every ancestor. A hidden parent may suspend or cancel interactions even when that flag remains true.
- The interaction manager and diagnostic seams are internal implementation details, not public API. Popup motion is separate from this managed pointer ownership.

## Keybind management

### Policies

| Policy | Assignment behavior |
| --- | --- |
| Allow (default) | Accepts duplicate assignments |
| Reject | Refuses a key already assigned to another binding |
| Replace | Clears conflicting component assignments; refuses any conflict with another window toggle key |

Policies apply prospectively to constructor defaults, recording, SetValue, Reset and SetToggleKey. Conflicting constructors raise an error before registration. Conflicting setters return false without changing the old value; recording remains active. Silent setters suppress replacement callbacks. Changing policy does not resolve existing duplicates retroactively and DestroyAll preserves policy.

### Public types

```luau
export type KeybindConflictPolicy = "Allow" | "Reject" | "Replace"
export type KeybindBindingKind = "WindowToggle" | "Component"
export type KeybindBinding = {
    Kind: KeybindBindingKind,
    Object: any,
    Window: any?,
    Name: string,
    Key: Enum.KeyCode?,
}
export type KeybindConflict = {
    Key: Enum.KeyCode,
    Bindings: {KeybindBinding},
}
```

Registry results are fresh snapshots, with live object references. Counts include unbound entries and each window toggle. Window-scoped queries include its own toggle plus its components. Disabled and hidden assignments reserve keys; unbound entries do not conflict. Component conflict queries exclude the requesting binding. Invalid query keys are rejected; nil returns no matches.

### Example

```lua
Library:SetKeybindConflictPolicy("Reject")
for _, Group in Library:GetKeybindConflicts() do
    print(Group.Key.Name)
    for _, Binding in Group.Bindings do
        print(Binding.Kind, Binding.Name)
    end
end

-- Explicitly restore the default policy.
Library:SetKeybindConflictPolicy("Allow")
```

## Notifications

Create using `Library:Notify(Config?)` or `Window:Notify(Config?)`. Both refer to one shared global notification queue. Window hiding or closing does not hide or clear global notifications. Duration defaults to 5 seconds; 0 creates a persistent notification. Default visible capacity is 5, with additional notifications queued for promotion.

### Configuration

```luau
export type Config = {
    Title: string?,
    Description: string?,
    Type: NotificationType?,
    Duration: number?,
    Icon: string?,
}
```

```luau
type NotificationType = "Info" | "Success" | "Warning" | "Error"
type NotificationState = "Queued" | "Entering" | "Visible" | "Dismissing" | "Destroyed"
```

### Global management

The methods below are available on both Library and Window.

```luau
Library:Notify(Config: NotificationConfig?): NotificationObject
Library:GetNotifications(): { NotificationObject }
Library:GetNotificationCount(): number
Library:GetVisibleNotifications(): { NotificationObject }
Library:GetVisibleNotificationCount(): number
Library:GetQueuedNotifications(): { NotificationObject }
Library:GetQueuedNotificationCount(): number
Library:GetMaxVisibleNotifications(): number
Library:ClearNotifications()
Library:SetMaxVisibleNotifications(Value: number)
```

### Library-only configuration

```luau
export type NotificationConfiguration = {
    Theme: string?,
    Accent: Color3?,
    MaxVisibleNotifications: number?,
}
```

```luau
Library:ConfigureNotifications(Config: NotificationConfiguration)
Library:GetNotificationConfiguration(): NotificationConfiguration
Library:ResetNotificationConfiguration()
```

### Notification object methods

```luau
Notification:GetTitle(): string
Notification:GetDescription(): string
Notification:GetType(): NotificationType
Notification:GetDuration(): number
Notification:GetIcon(): string
Notification:GetConfig(): ResolvedConfig
Notification:SetTitle(Title: string): boolean
Notification:SetDescription(Description: string): boolean
Notification:SetType(Kind: NotificationType): boolean
Notification:SetIcon(Icon: string?): boolean
Notification:SetDuration(Duration: number): boolean
Notification:ResetTimer(): boolean
Notification:GetColor(): Color3
Notification:GetIconData(): Icons.IconData?
Notification:IsPersistent(): boolean
Notification:GetPalette(): Theme.Palette
Notification:IsTimerRunning(): boolean
Notification:GetRemainingTime(): number
Notification:GetProgress(): number
Notification:GetState(): NotificationState
Notification:IsQueued(): boolean
Notification:IsEntering(): boolean
Notification:IsDismissing(): boolean
Notification:Dismiss(): boolean
Notification:IsDestroyed(): boolean
Notification:Destroy()
```

### Example

```lua
local Notification = Library:Notify({
    Title = "Success",
    Description = "Settings saved.",
    Type = "Success",
    Duration = 5,
    Icon = "check-circle",
})
```

## Modal dialogs

Create using `Window:Dialog(Config?)`. A window owns its active modal.

### Configuration

```luau
export type Config = {
	Style: DialogStyle?,

	Title: string?,
	Description: string?,
	Icon: string?,
	IconColor: Color3?,
	Width: number?,

	ShowCloseButton: boolean?,
	CloseOnBackdrop: boolean?,
	CloseOnEscape: boolean?,

	Callback: ResultCallback?,
	OnClose: ((CloseReason) -> ())?,
	OnChanged: ChangedCallback?,

	ButtonText: string?,
	ConfirmText: string?,
	CancelText: string?,
	ConfirmStyle: DialogButtonStyle?,

	Placeholder: string?,
	Default: DialogValue?,
	Required: boolean?,
	MaxLength: number?,
	Validate: ValidationCallback?,

	Options: { string }?,
	Multi: boolean?,

	Buttons: { ButtonConfig }?,
}
```

```luau
type DialogStyle = "Info" | "Confirm" | "Input" | "Options" | "Custom"
type DialogButtonStyle = "Primary" | "Secondary" | "Danger"
type DialogValue = string | {string}
type DialogState = "Entering" | "Visible" | "Dismissing" | "Destroyed"
type CloseReason = "Button" | "CloseButton" | "Backdrop" | "Escape" | "Programmatic" | "Replaced" | "Minimized" | "Destroyed"
type ResultCallback = (...any) -> ()
type ValidationCallback = (DialogValue?) -> (boolean, string?)
type ChangedCallback = (DialogValue?) -> ()
```

```luau
export type ButtonConfig = {
	Name: string,
	Style: DialogButtonStyle?,
	Callback: (() -> ())?,
	CloseOnClick: boolean?,
	Disabled: boolean?,
	Icon: string?,
}
```

### Dialog style behavior

| Style | Result callback |
| --- | --- |
| Info | Called without a result when its action button is activated |
| Confirm | Receives true for Confirm or false for Cancel |
| Input | Receives the submitted string after validation |
| Options | Receives the submitted option string, nil for an optional unselected single choice, or an ordered list of selected strings in multi mode |
| Custom | Uses each button's own callback; CloseOnClick controls whether the modal closes |

Dismissal via close button, backdrop, Escape or programmatic dismissal is not a successful submission. Input and Options Cancel do not invoke a result callback. Required or invalid values prevent submission. Options use Lucide circle, circle-dot (single selected) and circle-check (multi selected) icons; selection and theme/accent updates are reflected immediately. Modal input priority is independent of programmatic component updates.

### Window modal management

```luau
Window:GetActiveDialog(): DialogObject?
Window:HasActiveDialog(): boolean
Window:Dialog(Settings: DialogConfig?): DialogObject
Window:DismissDialog(): boolean
```

### Dialog object methods

```luau
Dialog:GetStyle(): DialogStyle
Dialog:GetTitle(): string
Dialog:GetDescription(): string
Dialog:GetIcon(): string
Dialog:GetIconColor(): Color3
Dialog:GetIconData(): Icons.IconData?
Dialog:GetWidth(): number
Dialog:GetConfig(): ResolvedConfig
Dialog:GetButtons(): { ResolvedButtonConfig }
Dialog:GetOptions(): { string }
Dialog:GetDefault(): DialogValue?
Dialog:SetTitle(Value: string): boolean
Dialog:SetDescription(Value: string): boolean
Dialog:SetIcon(Value: string?): boolean
Dialog:SetIconColor(Value: Color3?): boolean
Dialog:SetWidth(Value: number): boolean
Dialog:GetPalette(): Theme.Palette
Dialog:GetState(): DialogState
Dialog:IsEntering(): boolean
Dialog:IsVisible(): boolean
Dialog:IsDismissing(): boolean
Dialog:IsDestroyed(): boolean
Dialog:GetCloseReason(): CloseReason?
Dialog:IsValid(): boolean
Dialog:GetValidationError(): string?
Dialog:GetValue(): DialogValue?
Dialog:SetValue(Value: DialogValue?): boolean
Dialog:ResetValue(): boolean
Dialog:ClearValue(): boolean
Dialog:Submit(): boolean
Dialog:Dismiss(): boolean
Dialog:Destroy()
```

### Example

```lua
Window:Dialog({
    Style = "Confirm",
    Title = "Confirm action",
    Description = "Reset your settings?",
    ConfirmText = "Confirm",
    CancelText = "Cancel",
    ConfirmStyle = "Danger",
    Callback = function(Result) print(Result) end,
})
```

## Standalone popups

Create using `Library:CreatePopup(Config?)` or `Library:Popup(Config?)`. Popups are independent of windows.

### Configuration

```luau
export type Config = {
    Title: string?,
    Description: string?,
    Icon: string?,
    Image: string?,
    Theme: string?,
    Accent: Color3?,
    Size: Vector2?,
    MinSize: Vector2?,
    MaxSize: Vector2?,
    Position: Vector2?,
    Parent: Instance?,
    Draggable: boolean?,
    Resizable: boolean?,
    Animations: boolean?,
    Buttons: { ButtonConfig }?,
    OnClose: ((CloseReason) -> ())?,
}
```

```luau
export type ButtonConfig = {
    Name: string,
    Style: ButtonStyle?,
    Callback: (() -> ())?,
    CloseOnClick: boolean?,
    Disabled: boolean?,
    Icon: string?,
}
```

```luau
type ButtonStyle = "Primary" | "Secondary" | "Danger"
type State = "Visible" | "Hidden" | "Destroyed"
type CloseReason = "Closed" | "Destroyed"
```

### Global management

```luau
Library:CreatePopup(Config: PopupConfig?): PopupObject
Library:Popup(Config: PopupConfig?): PopupObject
Library:GetPopups(): { PopupObject }
Library:GetPopupCount(): number
Library:DestroyAllPopups()
```

### Popup object methods

```luau
Popup:BringToFront(): boolean
Popup:GetTitle(): string
Popup:GetDescription(): string
Popup:GetIcon(): string?
Popup:GetImage(): string?
Popup:GetSize(): Vector2
Popup:GetMinSize(): Vector2
Popup:GetMaxSize(): Vector2?
Popup:GetPosition(): Vector2?
Popup:IsDraggable(): boolean
Popup:IsResizable(): boolean
Popup:GetButtons(): { Button }
Popup:GetTheme(): string
Popup:GetPalette(): Theme.Palette
Popup:GetState(): State
Popup:GetCloseReason(): CloseReason?
Popup:IsVisible(): boolean
Popup:IsDestroyed(): boolean
Popup:SetTitle(Title: string): boolean
Popup:SetDescription(Description: string): boolean
Popup:SetTheme(Name: string): boolean
Popup:SetAccent(Accent: Color3?): boolean
Popup:Show(): boolean
Popup:Hide(): boolean
Popup:Toggle(): boolean
Popup:Close(): boolean
Popup:Destroy(): boolean
```

### Example

```lua
local Popup = Library:CreatePopup({
    Title = "Update available",
    Description = "A new version is available.",
    Icon = "package",
    Size = Vector2.new(400, 240),
    Draggable = true,
    Resizable = true,
    Buttons = {
        {Name = "Later", Style = "Secondary", CloseOnClick = true},
        {Name = "Update", Style = "Primary", Callback = function()
            print("Updating...")
        end},
    },
})
```

## Shared types

### Theme palette

```luau
export type Palette = {
    [string]: Color3
}
```

### Icon data

```luau
export type IconData = {
    Image: string,
    ImageRectSize: Vector2,
    ImageRectOffset: Vector2,
}
```

## Upcoming API

The mobile visibility toggle pill is planned, not implemented. Official repository examples will be prepared separately after development is complete; the Studio-only showcase is not a required library file.

---

## Verification status

- Stage 9 final regression: 2060/2060 tests, 64/64 suite executions.
- Stage 10.5.7 regression: 2845/2845 tests, 91/91 suite executions.
- Stage 10.6.6B regression: 3065/3065 tests across Modular and Standalone, as reported by the project owner (99 registered suite executions).
- Stage 10.7.1 source and distribution audit: all 35 bundled modules rebuilt from the pushed sources; standalone output matched the committed distribution byte for byte.

This document does not change the runtime version or introduce new public API methods.
