# AstralFlow UI

> A Roblox UI library for building windows, tabs and controls, with Lucide icons, themes, toasts, modal dialogs and standalone popups.

**Version:** `0.1.0-alpha` · **API snapshot (GitHub):** [`a567a49`](https://github.com/ShimiYaBoi/AstraFlow-UI/tree/a567a49d463c59554b02a6699d96e0aaecc7cff6cb23b71debf2f98e3b7c887b) on `feature/window-mobile`

Feature sections start with an example, followed by the options and methods you can use. In method signatures, a trailing `?` means the value can be omitted or passed as `nil`. Private fields are not part of the public API.

## Contents

- [Getting started](#getting-started)
- [Library](#library)
- [Window](#window)
- [Tab](#tab)
- [Section](#section)
- [Components](#components): [Button](#button), [Toggle](#toggle), [Slider](#slider), [Input](#input), [Dropdown](#dropdown), [Label](#label), [Paragraph](#paragraph), [Divider](#divider), [Keybind](#keybind), [ColorPicker](#colorpicker), [ProgressBar](#progressbar)
- [Shared interaction and lifecycle](#shared-interaction-and-lifecycle)
- [Keybind management](#keybind-management)
- [Notifications](#notifications)
- [Modal dialogs](#modal-dialogs)
- [Standalone popups](#standalone-popups)
- [Shared types](#shared-types)
- [What's outside this snapshot](#whats-outside-this-snapshot)

## Getting started

In Roblox Studio, sync `src` into `ReplicatedStorage` as an `AstralFlow` ModuleScript (`src/init.lua`) with the remaining source folders and modules beneath it. Run the following from a **LocalScript** in `StarterPlayer > StarterPlayerScripts`. For the single-file build, put `dist/AstralFlow.lua` in a ModuleScript named `AstralFlowStandalone` and change the name in the first line. Pick one distribution per client.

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

Build a UI in this order: **Library → Window → Tab → Section → Component**. Components are created on sections, not directly on tabs. Toasts and popups can be created before any window; modal dialogs need a window.

## Library

`Library.Name` and `Library.Version` expose the library name and version. Built-in themes are Dark and Light.

```lua
Library:SetDefaultTheme("Dark")
print(Library:GetVersion())
```

### Public methods

| Method | Parameters and return |
| --- | --- |
| `Library:CreateWindow` | `(Config: WindowConfig?): WindowObject` |
| `Library:GetWindows` | `(): { WindowObject }` |
| `Library:GetWindowCount` | `(): number` |
| `Library:SetKeybindConflictPolicy` | `(Policy: KeybindConflictPolicy): boolean` |
| `Library:GetKeybindConflictPolicy` | `(): KeybindConflictPolicy` |
| `Library:GetKeybinds` | `(): {KeybindBinding}` |
| `Library:GetKeybindCount` | `(): number` |
| `Library:GetKeybindsForKey` | `(Key: Enum.KeyCode?): {KeybindBinding}` |
| `Library:HasKeybindConflict` | `(Key: Enum.KeyCode?): boolean` |
| `Library:GetKeybindConflicts` | `(): {KeybindConflict}` |
| `Library:Notify` | `(Config: NotificationConfig?): NotificationObject` |
| `Library:GetNotifications` | `(): { NotificationObject }` |
| `Library:GetNotificationCount` | `(): number` |
| `Library:GetVisibleNotifications` | `(): { NotificationObject }` |
| `Library:GetVisibleNotificationCount` | `(): number` |
| `Library:GetQueuedNotifications` | `(): { NotificationObject }` |
| `Library:GetQueuedNotificationCount` | `(): number` |
| `Library:GetMaxVisibleNotifications` | `(): number` |
| `Library:ClearNotifications` | `()` |
| `Library:SetMaxVisibleNotifications` | `(Value: number)` |
| `Library:ConfigureNotifications` | `(Config: NotificationConfiguration)` |
| `Library:GetNotificationConfiguration` | `(): NotificationConfiguration` |
| `Library:ResetNotificationConfiguration` | `()` |
| `Library:CreatePopup` | `(Config: PopupConfig?): PopupObject` |
| `Library:Popup` | `(Config: PopupConfig?): PopupObject` |
| `Library:GetPopups` | `(): { PopupObject }` |
| `Library:GetPopupCount` | `(): number` |
| `Library:DestroyAllPopups` | `()` |
| `Library:DestroyAll` | `()` |
| `Library:RegisterTheme` | `(Name: string, Colors: Palette)` |
| `Library:GetThemes` | `(): { string }` |
| `Library:GetTheme` | `(Name: string?): Palette` |
| `Library:SetDefaultTheme` | `(Name: string)` |
| `Library:GetDefaultTheme` | `(): string` |
| `Library:SetTheme` | `(Name: string)` |
| `Library:GetVersion` | `(): string` |
| `Library:GetIcon` | `(Name: string): Icons.IconData?` |
| `Library:GetIcons` | `(): { string }` |
| `Library:HasIcon` | `(Name: string): boolean` |

See [Notifications](#notifications), [Standalone popups](#standalone-popups), and [Keybind management](#keybind-management) for lifecycle and configuration details.

`SetDefaultTheme` sets the default for subsequent windows. `SetTheme` also updates existing windows, popups and the global notification palette (subject to notification overrides). SetDefaultTheme also refreshes the notification palette when its queue is empty. `DestroyAll` closes all windows, destroys popups and clears global notifications; the library can be reused afterward. Notification configuration and keybind conflict policy persist.

## Window

> The main panel for tabs and settings. Its toggle key hides or shows it without closing it.

```lua
local Window = Library:CreateWindow({
    Title = "Settings",
    Size = Vector2.new(680, 440),
    MinSize = Vector2.new(430, 300),
    MaxSize = Vector2.new(900, 650),
    ToggleKey = Enum.KeyCode.RightShift,
})
Window:SetSize(Vector2.new(720, 500))
print(Window:GetNormalSize())
```

### Options

| Option | Type | Default | What it does |
| --- | --- | --- | --- |
| `Title` | `string?` | `"AstralFlow UI"` | Window title. |
| `Subtitle` | `string?` | `"YOUR WORKSPACE"` | Text under the title. |
| `Icon` | `string?` | `nil` | Lucide icon name. |
| `ToggleKey` | `Enum.KeyCode?` | `Enum.KeyCode.RightShift` | Keyboard shortcut for visibility. |
| `Parent` | `Instance?` | Local player's `PlayerGui` | Parent for the window ScreenGui. Use the default for regular Studio projects. |
| `Size` | `Vector2?` | `Vector2.new(680, 440)` | Starting normal size. |
| `MinSize` | `Vector2?` | `Vector2.new(430, 300)` | Configured minimum size. |
| `MaxSize` | `Vector2?` | `nil` | No configured upper limit when omitted. |
| `Accent` | `Color3?` | Theme accent | Overrides the accent for this window. |
| `Theme` | `string?` | Library default | A registered theme name. |
| `MaxVisibleNotifications` | `number?` | Unchanged | When supplied, changes the library-wide visible toast limit. |

### Public methods

| Method | Parameters and return |
| --- | --- |
| `Window:CreateTab` | `(Config: TabConfig): TabObject` |
| `Window:GetTab` | `(Name: string): TabObject?` |
| `Window:GetTabs` | `(): { TabObject }` |
| `Window:GetActiveTab` | `(): TabObject?` |
| `Window:SelectTab` | `(Target: string \| TabObject)` |
| `Window:GetTabCount` | `(): number` |
| `Window:RemoveTab` | `(Target: string \| TabObject): boolean` |
| `Window:ClearTabs` | `()` |
| `Window:GetActiveDialog` | `(): DialogObject?` |
| `Window:HasActiveDialog` | `(): boolean` |
| `Window:Dialog` | `(Settings: DialogConfig?): DialogObject` |
| `Window:DismissDialog` | `(): boolean` |
| `Window:Notify` | `(Config: NotificationConfig?): NotificationObject` |
| `Window:GetNotifications` | `(): { NotificationObject }` |
| `Window:GetNotificationCount` | `(): number` |
| `Window:ClearNotifications` | `()` |
| `Window:SetMaxVisibleNotifications` | `(Value: number)` |
| `Window:GetMaxVisibleNotifications` | `(): number` |
| `Window:GetVisibleNotifications` | `(): { NotificationObject }` |
| `Window:GetVisibleNotificationCount` | `(): number` |
| `Window:GetQueuedNotifications` | `(): { NotificationObject }` |
| `Window:GetQueuedNotificationCount` | `(): number` |
| `Window:SetTitle` | `(title: string)` |
| `Window:GetIcon` | `(): string?` |
| `Window:SetIcon` | `(Name: string?)` |
| `Window:SetTheme` | `(name: string)` |
| `Window:GetTheme` | `(): string` |
| `Window:GetPalette` | `(): Theme.Palette` |
| `Window:SetAccent` | `(accent: Color3)` |
| `Window:ResetAccent` | `()` |
| `Window:IsVisible` | `(): boolean` |
| `Window:Show` | `(): boolean` |
| `Window:Hide` | `(): boolean` |
| `Window:Toggle` | `(): boolean` |
| `Window:GetKeybinds` | `(): {KeybindBinding}` |
| `Window:GetKeybindCount` | `(): number` |
| `Window:GetToggleKey` | `(): Enum.KeyCode?` |
| `Window:SetToggleKey` | `(Key: Enum.KeyCode?): boolean` |
| `Window:GetSize` | `(): Vector2` |
| `Window:GetNormalSize` | `(): Vector2` |
| `Window:SetSize` | `(Size: Vector2): boolean` |
| `Window:GetMinSize` | `(): Vector2` |
| `Window:GetMaxSize` | `(): Vector2?` |
| `Window:GetSizeConstraints` | `(): (Vector2, Vector2?)` |
| `Window:SetMinSize` | `(Size: Vector2): boolean` |
| `Window:SetMaxSize` | `(Size: Vector2?): boolean` |
| `Window:SetSizeConstraints` | `(MinSize: Vector2, MaxSize: Vector2?): boolean` |
| `Window:Minimize` | `()` |
| `Window:Maximize` | `()` |
| `Window:Restore` | `()` |
| `Window:Close` | `()` |
| `Window:Destroy` | `()` Alias for `Window:Close()`. |

### Sizing behavior

- `Size`, `MinSize`, and `MaxSize` use `Vector2` with positive, finite values on both axes. A maximum must be at least the minimum on both axes. The constructor clamps the requested size to the configured bounds. Runtime resizing also takes the viewport into account.
- `GetSize()` reads the current frame dimensions. `GetNormalSize()` reads the saved dimensions used by Restore, even when the window is minimized or maximized.
- `SetSize()` reports whether the resolved normal geometry changed. It preserves hidden/minimized/maximized state; in maximized mode, the new normal size takes effect on Restore. The bounds setters report whether the configuration changed. Closed windows return `false` for these setters.
- `SetSizeConstraints(min, max)` validates both limits before applying either. Pass `nil` as the maximum to remove the configured cap, or use `SetMaxSize(nil)`. Keep the minimum and maximum in a single call if setting them separately would produce an invalid pair.
- A window drag or resize can use mouse or touch on this snapshot. Portrait/landscape layout and the floating mobile visibility button are not part of this API snapshot.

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

> A navigation entry with one page of sections.

```lua
local Tab = Window:CreateTab({ Name = "Main", Icon = "settings" })
Window:SelectTab(Tab)
```

### Options

| Option | Type | Default | What it does |
| --- | --- | --- | --- |
| `Name` | `string` | required | Sidebar label and tab name. |
| `Icon` | `string?` | `nil` | Lucide icon name. |

| Method | Parameters and return |
| --- | --- |
| `Tab:CreateSection` | `(Config: SectionConfig): SectionObject` |
| `Tab:GetSection` | `(Name: string): SectionObject?` |
| `Tab:GetSections` | `(): { SectionObject }` |
| `Tab:GetSectionCount` | `(): number` |
| `Tab:RemoveSection` | `(Target: string \| SectionObject): boolean` |
| `Tab:ClearSections` | `()` |
| `Tab:IsDestroyed` | `(): boolean` |
| `Tab:Destroy` | `()` |

## Section

> A group of controls on a tab.

```lua
local Section = Tab:CreateSection({ Name = "General" })
Section:SetVisible(true)
```

### Options

| Option | Type | Default | What it does |
| --- | --- | --- | --- |
| `Name` | `string` | required | Section heading and name. |
| `Icon` | `string?` | `nil` | Lucide icon name. |

| Method | Parameters and return |
| --- | --- |
| `Section:SetVisible` | `(Visible: boolean)` |
| `Section:IsVisible` | `(): boolean` |
| `Section:GetPalette` | `(): Theme.Palette` |
| `Section:CreateButton` | `(Config: ButtonConfig): ButtonObject` |
| `Section:CreateToggle` | `(Config: ToggleConfig): ToggleObject` |
| `Section:CreateSlider` | `(Config: SliderConfig): SliderObject` |
| `Section:CreateInput` | `(Config: InputConfig): InputObject` |
| `Section:CreateDropdown` | `(Config: DropdownConfig): DropdownObject` |
| `Section:CreateLabel` | `(Config: LabelConfig): LabelObject` |
| `Section:CreateParagraph` | `(Config: ParagraphConfig): ParagraphObject` |
| `Section:CreateDivider` | `(Config: DividerConfig?): DividerObject` |
| `Section:CreateKeybind` | `(Config: KeybindConfig): KeybindObject` |
| `Section:CreateColorPicker` | `(Config: ColorPickerConfig): ColorPickerObject` |
| `Section:CreateProgressBar` | `(Config: ProgressBarConfig): ProgressBarObject` |
| `Section:ColorPicker` | `(Config: ColorPickerConfig): ColorPickerObject` |
| `Section:GetComponent` | `(Name: string): ComponentObject?` |
| `Section:GetComponents` | `(): { ComponentObject }` |
| `Section:GetComponentCount` | `(): number` |
| `Section:RemoveComponent` | `(Target: string \| ComponentObject): boolean` |
| `Section:ClearComponents` | `()` |
| `Section:Destroy` | `()` |

Component lookup and removal accept the documented name/object targets. Section theme and accent changes propagate automatically to registered components. The `IsDestroyed` boolean property indicates section destruction.

## Components

Every component inherits the following BaseComponent methods. The common configuration requires `Name` and accepts optional `Visible` and `Enabled`; Divider is the exception, with an optional name.

| Option | Type | Default | What it does |
| --- | --- | --- | --- |
| `Name` | `string` | required | Display name. |
| `Visible` | `boolean?` | `true` | Whether the control is drawn. |
| `Enabled` | `boolean?` | `true` | Whether the control accepts interaction. |

| Method | Parameters and return |
| --- | --- |
| `Component:GetPalette` | `(): Theme.Palette` |
| `Component:GetName` | `(): string` |
| `Component:GetType` | `(): string` |
| `Component:SetVisible` | `(Visible: boolean)` |
| `Component:IsVisible` | `(): boolean` |
| `Component:SetEnabled` | `(Enabled: boolean)` |
| `Component:IsEnabled` | `(): boolean` |
| `Component:IsDestroyed` | `(): boolean` |
| `Component:Destroy` | `()` |

### Button

> Runs a callback when pressed.

```lua
local Button = Section:CreateButton({
    Name = "Save",
    Icon = "save",
    Callback = function() print("Saved") end,
})
```

Create with `Section:CreateButton(Config)`.

#### Options

| Option | Type | Default | What it does |
| --- | --- | --- | --- |
| `Description` | `string?` | `""` | Secondary text. |
| `Icon` | `string?` | `nil` | Lucide icon name. |
| `Callback` | `(() -> ())?` | `nil` | Function to call on the documented action or value change. |

#### Additional public methods

| Method | Parameters and return |
| --- | --- |
| `Button:SetName` | `(Name: string)` |
| `Button:SetDescription` | `(Value: string?)` |
| `Button:SetIcon` | `(Value: string?)` |
| `Button:SetCallback` | `(Value: (() -> ())?)` |
| `Button:Fire` | `(): boolean` |

### Toggle

> An on/off control.

```lua
local Toggle = Section:CreateToggle({
    Name = "Show hints",
    Default = true,
    Callback = function(Enabled) print(Enabled) end,
})
Toggle:SetValue(false)
```

Create with `Section:CreateToggle(Config)`.

#### Options

| Option | Type | Default | What it does |
| --- | --- | --- | --- |
| `Description` | `string?` | `""` | Secondary text. |
| `Icon` | `string?` | `nil` | Lucide icon name. |
| `Default` | `boolean?` | `false` | Initial checked state. |
| `Callback` | `((boolean) -> ())?` | `nil` | Function to call on the documented action or value change. |

#### Additional public methods

| Method | Parameters and return |
| --- | --- |
| `Toggle:GetValue` | `(): boolean` |
| `Toggle:SetValue` | `(NewValue: boolean, Silent: boolean?): boolean` |
| `Toggle:Toggle` | `(Silent: boolean?): boolean` |
| `Toggle:SetName` | `(Name: string)` |
| `Toggle:SetDescription` | `(NewDescription: string?)` |
| `Toggle:SetIcon` | `(NewIcon: string?)` |
| `Toggle:SetCallback` | `(NewCallback: ((boolean) -> ())?)` |

### Slider

> A draggable control for a stepped number.

```lua
local Slider = Section:CreateSlider({
    Name = "Volume", Min = 0, Max = 100, Default = 50,
    Increment = 5, Suffix = "%",
    Callback = function(Value) print(Value) end,
})
```

Create with `Section:CreateSlider(Config)`.

#### Options

| Option | Type | Default | What it does |
| --- | --- | --- | --- |
| `Description` | `string?` | `""` | Secondary text. |
| `Icon` | `string?` | `nil` | Lucide icon name. |
| `Min` | `number?` | `0` | Lowest value. |
| `Max` | `number?` | `100` | Highest value. |
| `Default` | `number?` | `Min` | Initial value. |
| `Increment` | `number?` | `1` | Step size. |
| `Suffix` | `string?` | `""` | Text appended to the value. |
| `Callback` | `((number) -> ())?` | `nil` | Function to call on the documented action or value change. |

#### Additional public methods

| Method | Parameters and return |
| --- | --- |
| `Slider:GetValue` | `(): number` |
| `Slider:SetValue` | `(NewValue: number, Silent: boolean?): boolean` |
| `Slider:GetRange` | `(): (number, number)` |
| `Slider:SetRange` | `(NewMin: number, NewMax: number, Silent: boolean?)` |
| `Slider:GetIncrement` | `(): number` |
| `Slider:SetIncrement` | `(NewIncrement: number, Silent: boolean?)` |
| `Slider:SetSuffix` | `(NewSuffix: string)` |
| `Slider:SetName` | `(Name: string)` |
| `Slider:SetDescription` | `(NewDescription: string?)` |
| `Slider:SetIcon` | `(NewIcon: string?)` |
| `Slider:SetCallback` | `(NewCallback: ((number) -> ())?)` |

### Input

> A text field that can report changes or submissions.

```lua
local Input = Section:CreateInput({
    Name = "Display name", Placeholder = "Type a name",
    MaxLength = 24, AllowEmpty = false, CallbackMode = "Submit",
    Callback = function(Value) print(Value) end,
})
```

Create with `Section:CreateInput(Config)`.

#### Options

| Option | Type | Default | What it does |
| --- | --- | --- | --- |
| `Description` | `string?` | `""` | Secondary text. |
| `Icon` | `string?` | `nil` | Lucide icon name. |
| `Default` | `string?` | `""` | Initial value. |
| `Placeholder` | `string?` | `""` | Hint shown when empty. |
| `MaxLength` | `number?` | `nil` | Optional length limit. |
| `Numeric` | `boolean?` | `false` | Enables numeric input filtering. |
| `AllowEmpty` | `boolean?` | `true` | Whether an empty value is accepted. |
| `ClearOnSubmit` | `boolean?` | `false` | Clears after submission. Cannot be used with Changed mode. |
| `CallbackMode` | `CallbackMode?` | `"Submit"` | One of Submit, FocusLost or Changed. |
| `Callback` | `((string) -> ())?` | `nil` | Function to call on the documented action or value change. |

#### Additional public methods

| Method | Parameters and return |
| --- | --- |
| `Input:GetValue` | `(): string` |
| `Input:SetValue` | `(NewValue: string, Silent: boolean?): boolean` |
| `Input:Clear` | `(Silent: boolean?): boolean` |
| `Input:Submit` | `(): boolean` |
| `Input:Focus` | `(): boolean` |
| `Input:ReleaseFocus` | `()` |
| `Input:IsFocused` | `(): boolean` |
| `Input:SetPlaceholder` | `(Placeholder: string)` |
| `Input:SetMaxLength` | `(NewMaxLength: number?)` |
| `Input:SetName` | `(Name: string)` |
| `Input:SetDescription` | `(NewDescription: string?)` |
| `Input:SetIcon` | `(NewIcon: string?)` |
| `Input:SetCallback` | `(NewCallback: ((string) -> ())?)` |

Use `Submit` to react to a submitted value, `FocusLost` to react when the field loses focus, or `Changed` to react as the value changes.

### Dropdown

> A list for selecting one or more options.

```lua
local Dropdown = Section:CreateDropdown({
    Name = "Difficulty", Options = {"Easy", "Normal", "Hard"},
    Default = "Normal",
    Callback = function(Choice) print(Choice) end,
})
```

Create with `Section:CreateDropdown(Config)`.

#### Options

| Option | Type | Default | What it does |
| --- | --- | --- | --- |
| `Description` | `string?` | `""` | Secondary text. |
| `Icon` | `string?` | `nil` | Lucide icon name. |
| `Options` | `{string}?` | `{}` | Available option names. |
| `Default` | `Value` | No selection | String for single select or a list for multi select. |
| `Multi` | `boolean?` | `false` | Allows multiple selections. |
| `Searchable` | `boolean?` | `false` | Shows a search field. |
| `Placeholder` | `string?` | `"Select an option..."` | Label before selection. |
| `MaxVisibleOptions` | `number?` | `5` | Rows shown before scrolling; integer from 1 to 20. |
| `CloseOnSelect` | `boolean?` | `not Multi` | Closes after choosing an option. |
| `Callback` | `((Value) -> ())?` | `nil` | Function to call on the documented action or value change. |

#### Additional public methods

| Method | Parameters and return |
| --- | --- |
| `Dropdown:GetValue` | `(): Value` |
| `Dropdown:SetValue` | `(NewValue: Value, Silent: boolean?): boolean` |
| `Dropdown:Clear` | `(Silent: boolean?): boolean` |
| `Dropdown:SelectAll` | `(Silent: boolean?): boolean` |
| `Dropdown:GetOptions` | `(): {string}` |
| `Dropdown:HasOption` | `(Option: string): boolean` |
| `Dropdown:SetOptions` | `(NewOptions: {string}, Silent: boolean?): boolean` |
| `Dropdown:AddOption` | `(Option: string): boolean` |
| `Dropdown:RemoveOption` | `(Option: string, Silent: boolean?): boolean` |
| `Dropdown:Open` | `(): boolean` |
| `Dropdown:Close` | `(): boolean` |
| `Dropdown:Toggle` | `(): boolean` |
| `Dropdown:IsOpen` | `(): boolean` |
| `Dropdown:SetSearch` | `(NewQuery: string)` |
| `Dropdown:SetPlaceholder` | `(NewPlaceholder: string)` |
| `Dropdown:SetName` | `(Name: string)` |
| `Dropdown:SetDescription` | `(NewDescription: string?)` |
| `Dropdown:SetIcon` | `(NewIcon: string?)` |
| `Dropdown:SetCallback` | `(NewCallback: ((Value) -> ())?)` |

`Value` is `string | {string} | nil`. Multi-selection accepts a list of selected options.

### Label

> A short line of display text.

```lua
local Label = Section:CreateLabel({ Name = "Status", Text = "Ready" })
Label:SetText("Saved")
```

Create with `Section:CreateLabel(Config)`.

#### Options

| Option | Type | Default | What it does |
| --- | --- | --- | --- |
| `Text` | `string?` | `""` | Displayed text. |
| `Icon` | `string?` | `nil` | Lucide icon name. |
| `Color` | `Color3?` | Theme color | Optional text color override. |

#### Additional public methods

| Method | Parameters and return |
| --- | --- |
| `Label:GetText` | `(): string` |
| `Label:SetText` | `(NewText: string)` |
| `Label:GetColor` | `(): Color3` |
| `Label:SetColor` | `(Color: Color3?)` |
| `Label:ResetColor` | `()` |
| `Label:SetName` | `(Name: string)` |
| `Label:SetIcon` | `(NewIcon: string?)` |

### Paragraph

> A longer block of display text.

```lua
local Paragraph = Section:CreateParagraph({
    Name = "About", Text = "Change your settings from the Main tab.",
})
```

Create with `Section:CreateParagraph(Config)`.

#### Options

| Option | Type | Default | What it does |
| --- | --- | --- | --- |
| `Text` | `string?` | `""` | Displayed text. |
| `Icon` | `string?` | `nil` | Lucide icon name. |
| `Color` | `Color3?` | Theme color | Optional text color override. |

#### Additional public methods

| Method | Parameters and return |
| --- | --- |
| `Paragraph:GetText` | `(): string` |
| `Paragraph:SetText` | `(NewText: string)` |
| `Paragraph:GetColor` | `(): Color3` |
| `Paragraph:SetColor` | `(Color: Color3?)` |
| `Paragraph:ResetColor` | `()` |
| `Paragraph:SetName` | `(Name: string)` |
| `Paragraph:SetIcon` | `(NewIcon: string?)` |

### Divider

> A separator with optional text.

```lua
Section:CreateDivider()
Section:CreateDivider({ Text = "Advanced" })
```

Create with `Section:CreateDivider(Config?)`.

#### Options

| Option | Type | Default | What it does |
| --- | --- | --- | --- |
| `Name` | `string?` | `"Divider"` | Handle name. |
| `Text` | `string?` | Supplied `Name`, or empty | Text shown beside the separator. |
| `Color` | `Color3?` | Theme color | Optional color override. |
| `Visible` | `boolean?` | `true` | Whether the control is drawn. |
| `Enabled` | `boolean?` | `true` | Whether the control accepts interaction. |

#### Additional public methods

| Method | Parameters and return |
| --- | --- |
| `Divider:GetText` | `(): string` |
| `Divider:SetText` | `(NewText: string)` |
| `Divider:GetColor` | `(): Color3` |
| `Divider:SetColor` | `(Color: Color3?)` |
| `Divider:ResetColor` | `()` |
| `Divider:SetName` | `(NewName: string)` |

All options are optional; use `Section:CreateDivider()` for a plain divider.

### Keybind

Create with `Section:CreateKeybind(Config)`.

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

#### Options

| Option | Type | Default | What it does |
| --- | --- | --- | --- |
| `Name` | `string` | required | Display name. |
| `Description` | `string?` | `""` | Secondary text. |
| `Icon` | `string?` | `nil` | Lucide icon name. |
| `Default` | `Key?` | `nil` | Initial key, or none. |
| `Enabled` | `boolean?` | `true` | Whether the control accepts interaction. |
| `Visible` | `boolean?` | `true` | Whether the control is drawn. |
| `Callback` | `ActivationCallback?` | `nil` | Fires on key activation. |
| `OnChanged` | `ChangedCallback?` | `nil` | Receives the new key or nil when the binding changes. |

#### Additional public methods

| Method | Parameters and return |
| --- | --- |
| `Keybind:GetValue` | `(): Key?` |
| `Keybind:GetDefault` | `(): Key?` |
| `Keybind:HasConflict` | `(): boolean` |
| `Keybind:GetConflicts` | `(): {KeybindBinding}` |
| `Keybind:SetValue` | `(Value: Key?, Silent: boolean?): boolean` |
| `Keybind:Clear` | `(Silent: boolean?): boolean` |
| `Keybind:Reset` | `(Silent: boolean?): boolean` |
| `Keybind:IsRecording` | `(): boolean` |
| `Keybind:StartRecording` | `(): boolean` |
| `Keybind:CancelRecording` | `(): boolean` |
| `Keybind:SetName` | `(Name: string)` |
| `Keybind:SetDescription` | `(Value: string?)` |
| `Keybind:SetIcon` | `(Value: string?)` |
| `Keybind:SetCallback` | `(Callback: ValueModel.ActivationCallback?)` |
| `Keybind:SetOnChanged` | `(Callback: ValueModel.ChangedCallback?)` |

`Key` is `Enum.KeyCode`. `Callback` receives the activated key; `OnChanged` receives the new key or nil. Escape cancels; Backspace clears. Only one row can record at a time. Clicking outside the window, switching tabs, hiding/minimizing the window or hiding/disabling/destroying the row cancels capture. Processed keyboard events, focused text boxes and mounted modal dialogs suppress normal activation. Opening a modal cancels recording. Duplicate assigned keys activate independently under Allow. Reject and Replace enforce policy on subsequent assignments. During recording, a rejected non-silent assignment shows Key in use or Window key in use for 1.2 seconds and permits immediate retry.

### ColorPicker

Create with `Section:CreateColorPicker(Config)` (alias: `Section:ColorPicker(Config)`).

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

#### Options

| Option | Type | Default | What it does |
| --- | --- | --- | --- |
| `Description` | `string?` | `""` | Secondary text. |
| `Icon` | `string?` | `nil` | Lucide icon name. |
| `Default` | `Color3?` | White | Initial selected color. |
| `Callback` | `((Color3) -> ())?` | `nil` | Function to call on the documented action or value change. |

Default: white. All base component methods apply.

| Method | Parameters and return |
| --- | --- |
| `ColorPicker:GetValue` | `(): Color3` |
| `ColorPicker:SetValue` | `(Color: Color3, Silent: boolean?): boolean` |
| `ColorPicker:GetDefault` | `(): Color3` |
| `ColorPicker:Reset` | `(Silent: boolean?): boolean` |
| `ColorPicker:GetRGB` | `(): (number, number, number)` |
| `ColorPicker:SetRGB` | `(R: number, G: number, B: number, Silent: boolean?): boolean` |
| `ColorPicker:GetHSV` | `(): (number, number, number)` |
| `ColorPicker:SetHSV` | `(H: number, S: number, V: number, Silent: boolean?): boolean` |
| `ColorPicker:GetHex` | `(): string` |
| `ColorPicker:SetHex` | `(Hex: string, Silent: boolean?): boolean` |
| `ColorPicker:Open` | `(): boolean` |
| `ColorPicker:Close` | `(): boolean` |
| `ColorPicker:Toggle` | `(): boolean` |
| `ColorPicker:IsOpen` | `(): boolean` |
| `ColorPicker:SetName` | `(Name: string)` |
| `ColorPicker:SetDescription` | `(Value: string?)` |
| `ColorPicker:SetIcon` | `(Value: string?)` |
| `ColorPicker:SetCallback` | `(Callback: ((Color3) -> ())?)` |

- RGB setters accept integers 0–255. RGB getters round to nearest byte; the underlying color retains precision.
- HSV accepts 0–1. Hue is retained at gray, and hue/saturation at black.
- HEX accepts six hex digits with optional leading hash. Getter returns uppercase with hash.
- Setters return true only when the Color3 changes; HSV coordinates may change without a Color3 change. Silent suppresses callbacks, not visual updates.
- Invalid API inputs raise errors without changing state. Invalid UI edits restore the last valid display.
- Valid text edits commit on Enter or ordinary focus loss. Collapse, hide, disable and destroy cancel pending edits. Modal interaction is blocked.
- Programmatic setters remain available while disabled or hidden; destroyed objects are inert.
- Open/Close/Toggle report whether panel state changed; opening is blocked while hidden, disabled or a modal is mounted.
- Dragging updates live; callbacks execute after visual synchronization. Theme changes never change the selected color.

### ProgressBar

Create with `Section:CreateProgressBar(Config)`. Read-only, programmatically controlled progress.

```lua
local P = Section:CreateProgressBar({
    Name = "Loading", Icon = "download", Max = 50, DisplayMode = "Fraction",
})
P:SetValue(25)
P:SetIndeterminate(true)
P:SetIndeterminate(false)
P:Complete()
```

#### Options

Display modes: `Percentage`, `Fraction`, `Value`, `None`.

| Option | Type | Default | What it does |
| --- | --- | --- | --- |
| `Description` | `string?` | `""` | Secondary text. |
| `Icon` | `string?` | `nil` | Lucide icon name. |
| `Min` | `number?` | `0` | Start of range. |
| `Max` | `number?` | `100` | End of range. |
| `Default` | `number?` | `Min` | Initial progress value. |
| `DisplayMode` | `DisplayMode?` | `"Percentage"` | Value label format: Percentage, Fraction, Value or None. |
| `Suffix` | `string?` | `""` | Text for Value and Fraction modes. |
| `Precision` | `number?` | `0` | Decimal places, from 0 to 6. |
| `Color` | `Color3?` | Theme accent | Optional shared color for icon, label and fill. |
| `Animated` | `boolean?` | `true` | Animates progress changes. |
| `AnimationDuration` | `number?` | `0.25` | Fill animation duration in seconds. |
| `Indeterminate` | `boolean?` | `false` | Shows activity without a visible progress value. |
| `Callback` | `((number) -> ())?` | `nil` | Function to call on the documented action or value change. |

Defaults: range 0–100, value Min, Percentage, empty suffix, precision 0, theme accent, animated true, duration 0.25 seconds, indeterminate false.

| Method | Parameters and return |
| --- | --- |
| `ProgressBar:GetValue` | `(): number` |
| `ProgressBar:GetDefault` | `(): number` |
| `ProgressBar:SetValue` | `(Value: number, Silent: boolean?): boolean` |
| `ProgressBar:Increment` | `(Amount: number?, Silent: boolean?): boolean` |
| `ProgressBar:Decrement` | `(Amount: number?, Silent: boolean?): boolean` |
| `ProgressBar:Reset` | `(Silent: boolean?): boolean` |
| `ProgressBar:Complete` | `(Silent: boolean?): boolean` |
| `ProgressBar:IsComplete` | `(): boolean` |
| `ProgressBar:GetRange` | `(): (number, number)` |
| `ProgressBar:SetRange` | `(Min: number, Max: number, Silent: boolean?): boolean` |
| `ProgressBar:GetProgress` | `(): number` |
| `ProgressBar:SetProgress` | `(Progress: number, Silent: boolean?): boolean` |
| `ProgressBar:GetPercentage` | `(): number` |
| `ProgressBar:SetPercentage` | `(Percentage: number, Silent: boolean?): boolean` |
| `ProgressBar:SetDisplayMode` | `(Mode: DisplayMode)` |
| `ProgressBar:GetDisplayMode` | `(): DisplayMode` |
| `ProgressBar:SetSuffix` | `(Suffix: string)` |
| `ProgressBar:SetPrecision` | `(Precision: number)` |
| `ProgressBar:SetAnimated` | `(Animated: boolean)` |
| `ProgressBar:SetAnimationDuration` | `(Duration: number)` |
| `ProgressBar:SetColor` | `(Color: Color3?)` |
| `ProgressBar:GetColor` | `(): Color3` |
| `ProgressBar:SetIndeterminate` | `(Enabled: boolean)` |
| `ProgressBar:IsIndeterminate` | `(): boolean` |
| `ProgressBar:SetName` | `(Name: string)` |
| `ProgressBar:SetDescription` | `(Value: string?)` |
| `ProgressBar:SetIcon` | `(Value: string?)` |
| `ProgressBar:SetCallback` | `(Callback: ((number) -> ())?)` |

All base component methods apply. Values clamp to the finite range; range must be increasing. Normalized progress clamps to 0–1 and percentage to 0–100. Increment/decrement accept finite nonnegative amounts, default 1. SetRange reports range changes and invokes callback only if current value is clamped. Reset retains the initially clamped default, clamped again to current range. Other value setters report whether value changed. Silent updates suppress callbacks. Precision 0–6; suffix applies to Value and Fraction. Invalid API values raise errors without changing state. Labels update immediately; fill animation is interruptible and snaps when hidden, disabled or animations are off. Indeterminate displays a 30% segment moving in a 1.4s loop and Loading... unless mode None; stores values normally and restores determinate fill when disabled. Hidden or disabled stops the loop; static segment when animations are disabled. SetColor(nil) restores theme accent; custom color applies to icon, label and fill, disabled visuals muted. GetColor returns effective configured/theme color. Destruction releases animations and connections.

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

Create using `Library:Notify(Config?)` or `Window:Notify(Config?)`. Both use one client-local queue shared across windows; this does not send notifications to other players. `Window:ClearNotifications()` clears the shared queue. Window hiding or closing does not hide or clear global notifications. Duration defaults to 5 seconds; 0 creates a persistent notification. Default visible capacity is 5. Extra toasts wait in arrival order.

```lua
local Notification = Library:Notify({
    Title = "Success",
    Description = "Settings saved.",
    Type = "Success",
    Duration = 5,
    Icon = "check-circle",
})
```

### Options

| Option | Type | Default | What it does |
| --- | --- | --- | --- |
| `Title` | `string?` | `"Notification"` | Toast heading. |
| `Description` | `string?` | `""` | Secondary text. |
| `Type` | `NotificationType?` | `"Info"` | Info, Success, Warning or Error. |
| `Duration` | `number?` | `5` | Seconds on screen; `0` keeps it visible until dismissed or cleared. |
| `Icon` | `string?` | Depends on `Type` | Optional Lucide icon override. |

```luau
type NotificationType = "Info" | "Success" | "Warning" | "Error"
type NotificationState = "Queued" | "Entering" | "Visible" | "Dismissing" | "Destroyed"
```

### Global management

The methods below are available on both Library and Window.

| Method | Parameters and return |
| --- | --- |
| `Library:Notify` | `(Config: NotificationConfig?): NotificationObject` |
| `Library:GetNotifications` | `(): { NotificationObject }` |
| `Library:GetNotificationCount` | `(): number` |
| `Library:GetVisibleNotifications` | `(): { NotificationObject }` |
| `Library:GetVisibleNotificationCount` | `(): number` |
| `Library:GetQueuedNotifications` | `(): { NotificationObject }` |
| `Library:GetQueuedNotificationCount` | `(): number` |
| `Library:GetMaxVisibleNotifications` | `(): number` |
| `Library:ClearNotifications` | `()` |
| `Library:SetMaxVisibleNotifications` | `(Value: number)` |

### Library-only configuration

| Option | Type | Default | What it does |
| --- | --- | --- | --- |
| `Theme` | `string?` | Library theme | Global toast theme override. |
| `Accent` | `Color3?` | Theme accent | Accent override for global notifications. |
| `MaxVisibleNotifications` | `number?` | `5` | Visible capacity after reset. |

| Method | Parameters and return |
| --- | --- |
| `Library:ConfigureNotifications` | `(Config: NotificationConfiguration)` |
| `Library:GetNotificationConfiguration` | `(): NotificationConfiguration` |
| `Library:ResetNotificationConfiguration` | `()` |

### Notification object methods

| Method | Parameters and return |
| --- | --- |
| `Notification:GetTitle` | `(): string` |
| `Notification:GetDescription` | `(): string` |
| `Notification:GetType` | `(): NotificationType` |
| `Notification:GetDuration` | `(): number` |
| `Notification:GetIcon` | `(): string` |
| `Notification:GetConfig` | `(): ResolvedConfig` |
| `Notification:SetTitle` | `(Title: string): boolean` |
| `Notification:SetDescription` | `(Description: string): boolean` |
| `Notification:SetType` | `(Kind: NotificationType): boolean` |
| `Notification:SetIcon` | `(Icon: string?): boolean` |
| `Notification:SetDuration` | `(Duration: number): boolean` |
| `Notification:ResetTimer` | `(): boolean` |
| `Notification:GetColor` | `(): Color3` |
| `Notification:GetIconData` | `(): Icons.IconData?` |
| `Notification:IsPersistent` | `(): boolean` |
| `Notification:GetPalette` | `(): Theme.Palette` |
| `Notification:IsTimerRunning` | `(): boolean` |
| `Notification:GetRemainingTime` | `(): number` |
| `Notification:GetProgress` | `(): number` |
| `Notification:GetState` | `(): NotificationState` |
| `Notification:IsQueued` | `(): boolean` |
| `Notification:IsEntering` | `(): boolean` |
| `Notification:IsDismissing` | `(): boolean` |
| `Notification:Dismiss` | `(): boolean` |
| `Notification:IsDestroyed` | `(): boolean` |
| `Notification:Destroy` | `()` |

## Modal dialogs

Create using `Window:Dialog(Config?)`. A window owns its active modal.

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

### Options

| Option | Type | Default | What it does |
| --- | --- | --- | --- |
| `Style` | `DialogStyle?` | `"Info"` | Selects the dialog layout and callback contract below. |
| `Title` | `string?` | `"Dialog"` | Modal title. |
| `Description` | `string?` | `""` | Secondary text. |
| `Icon` | `string?` | Depends on `Style` | Optional Lucide icon override. |
| `IconColor` | `Color3?` | Theme color | Optional icon tint override. |
| `Width` | `number?` | `360` | Requested modal width. |
| `ShowCloseButton` | `boolean?` | `true` | Shows the close control. |
| `CloseOnBackdrop` | `boolean?` | `false` | Allows clicking the backdrop to dismiss. |
| `CloseOnEscape` | `boolean?` | `true` | Allows Escape to dismiss. |
| `Callback` | `ResultCallback?` | `nil` | Function to call on the documented action or value change. |
| `OnClose` | `((CloseReason) -> ())?` | `nil` | Receives the close reason. |
| `OnChanged` | `ChangedCallback?` | `nil` | Receives value changes for Input and Options. |
| `ButtonText` | `string?` | `"Okay"` | Info action label. |
| `ConfirmText` | `string?` | `"Confirm"` | Primary action label; Input defaults to `"Submit"`. |
| `CancelText` | `string?` | `"Cancel"` | Cancel action label. |
| `ConfirmStyle` | `DialogButtonStyle?` | `"Primary"` | Visual style for the confirm action. |
| `Placeholder` | `string?` | `"Enter a value..."` | Input hint text. |
| `Default` | `DialogValue?` | Depends on style | Initial Input or Options value. |
| `Required` | `boolean?` | `false` | Requires a value before submission. |
| `MaxLength` | `number?` | `nil` | Optional Input length limit. |
| `Validate` | `ValidationCallback?` | `nil` | Custom validator returning success and an optional error message. |
| `Options` | `{ string }?` | `nil` | Choices for Options style. |
| `Multi` | `boolean?` | `false` | Enables multiple choices in Options style. |
| `Buttons` | `{ ButtonConfig }?` | `nil` | Button definitions for Custom style. |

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

**Custom dialog button options**

| Option | Type | What it does |
| --- | --- | --- |
| `Name` | `string` | Required button label. |
| `Style` | `"Primary" \| "Secondary" \| "Danger"` | Defaults to Primary. |
| `Callback` | `(() -> ())?` | Runs when clicked. |
| `CloseOnClick` | `boolean?` | Whether activation closes the dialog. |
| `Disabled` | `boolean?` | Prevents activation. |
| `Icon` | `string?` | Optional Lucide icon name. |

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

| Method | Parameters and return |
| --- | --- |
| `Window:GetActiveDialog` | `(): DialogObject?` |
| `Window:HasActiveDialog` | `(): boolean` |
| `Window:Dialog` | `(Settings: DialogConfig?): DialogObject` |
| `Window:DismissDialog` | `(): boolean` |

### Dialog object methods

| Method | Parameters and return |
| --- | --- |
| `Dialog:GetStyle` | `(): DialogStyle` |
| `Dialog:GetTitle` | `(): string` |
| `Dialog:GetDescription` | `(): string` |
| `Dialog:GetIcon` | `(): string` |
| `Dialog:GetIconColor` | `(): Color3` |
| `Dialog:GetIconData` | `(): Icons.IconData?` |
| `Dialog:GetWidth` | `(): number` |
| `Dialog:GetConfig` | `(): ResolvedConfig` |
| `Dialog:GetButtons` | `(): { ResolvedButtonConfig }` |
| `Dialog:GetOptions` | `(): { string }` |
| `Dialog:GetDefault` | `(): DialogValue?` |
| `Dialog:SetTitle` | `(Value: string): boolean` |
| `Dialog:SetDescription` | `(Value: string): boolean` |
| `Dialog:SetIcon` | `(Value: string?): boolean` |
| `Dialog:SetIconColor` | `(Value: Color3?): boolean` |
| `Dialog:SetWidth` | `(Value: number): boolean` |
| `Dialog:GetPalette` | `(): Theme.Palette` |
| `Dialog:GetState` | `(): DialogState` |
| `Dialog:IsEntering` | `(): boolean` |
| `Dialog:IsVisible` | `(): boolean` |
| `Dialog:IsDismissing` | `(): boolean` |
| `Dialog:IsDestroyed` | `(): boolean` |
| `Dialog:GetCloseReason` | `(): CloseReason?` |
| `Dialog:IsValid` | `(): boolean` |
| `Dialog:GetValidationError` | `(): string?` |
| `Dialog:GetValue` | `(): DialogValue?` |
| `Dialog:SetValue` | `(Value: DialogValue?): boolean` |
| `Dialog:ResetValue` | `(): boolean` |
| `Dialog:ClearValue` | `(): boolean` |
| `Dialog:Submit` | `(): boolean` |
| `Dialog:Dismiss` | `(): boolean` |
| `Dialog:Destroy` | `()` |

## Standalone popups

Create using `Library:CreatePopup(Config?)` or `Library:Popup(Config?)`. Popups are independent of windows and do not block the rest of the UI. They render above main windows and below modal dialogs.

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

### Options

| Option | Type | Default | What it does |
| --- | --- | --- | --- |
| `Title` | `string?` | `"Popup"` | Popup title. |
| `Description` | `string?` | `""` | Secondary text. |
| `Icon` | `string?` | `nil` | Lucide icon name. |
| `Image` | `string?` | `nil` | Optional image. |
| `Theme` | `string?` | Library default | A registered theme name. |
| `Accent` | `Color3?` | Theme accent | Popup-specific accent. |
| `Size` | `Vector2?` | `Vector2.new(380, 260)` | Default is clamped to bounds; an explicit out-of-range size is rejected. |
| `MinSize` | `Vector2?` | `Vector2.new(240, 140)` | Configured minimum size. |
| `MaxSize` | `Vector2?` | `nil` | No configured upper limit when omitted. |
| `Position` | `Vector2?` | Centered | Top-left position in pixels. |
| `Parent` | `Instance?` | Local player's `PlayerGui` | Parent for the popup ScreenGui. |
| `Draggable` | `boolean?` | `true` | Enables dragging. |
| `Resizable` | `boolean?` | `false` | Enables resizing. |
| `Animations` | `boolean?` | `true` | Enables popup transitions. |
| `Buttons` | `{ ButtonConfig }?` | `{}` | Action button definitions. |
| `OnClose` | `((CloseReason) -> ())?` | `nil` | Receives the close reason. |

**Popup action options**

| Option | Type | What it does |
| --- | --- | --- |
| `Name` | `string` | Required button label. |
| `Style` | `"Primary" \| "Secondary" \| "Danger"` | Defaults to Primary. |
| `Callback` | `(() -> ())?` | Runs when clicked. |
| `CloseOnClick` | `boolean?` | Whether activation closes the popup. |
| `Disabled` | `boolean?` | Prevents activation. |
| `Icon` | `string?` | Optional Lucide icon name. |

```luau
type ButtonStyle = "Primary" | "Secondary" | "Danger"
type State = "Visible" | "Hidden" | "Destroyed"
type CloseReason = "Closed" | "Destroyed"
```

### Global management

| Method | Parameters and return |
| --- | --- |
| `Library:CreatePopup` | `(Config: PopupConfig?): PopupObject` |
| `Library:Popup` | `(Config: PopupConfig?): PopupObject` |
| `Library:GetPopups` | `(): { PopupObject }` |
| `Library:GetPopupCount` | `(): number` |
| `Library:DestroyAllPopups` | `()` |

### Popup object methods

| Method | Parameters and return |
| --- | --- |
| `Popup:BringToFront` | `(): boolean` |
| `Popup:GetTitle` | `(): string` |
| `Popup:GetDescription` | `(): string` |
| `Popup:GetIcon` | `(): string?` |
| `Popup:GetImage` | `(): string?` |
| `Popup:GetSize` | `(): Vector2` |
| `Popup:GetMinSize` | `(): Vector2` |
| `Popup:GetMaxSize` | `(): Vector2?` |
| `Popup:GetPosition` | `(): Vector2?` |
| `Popup:IsDraggable` | `(): boolean` |
| `Popup:IsResizable` | `(): boolean` |
| `Popup:GetButtons` | `(): { Button }` |
| `Popup:GetTheme` | `(): string` |
| `Popup:GetPalette` | `(): Theme.Palette` |
| `Popup:GetState` | `(): State` |
| `Popup:GetCloseReason` | `(): CloseReason?` |
| `Popup:IsVisible` | `(): boolean` |
| `Popup:IsDestroyed` | `(): boolean` |
| `Popup:SetTitle` | `(Title: string): boolean` |
| `Popup:SetDescription` | `(Description: string): boolean` |
| `Popup:SetTheme` | `(Name: string): boolean` |
| `Popup:SetAccent` | `(Accent: Color3?): boolean` |
| `Popup:Show` | `(): boolean` |
| `Popup:Hide` | `(): boolean` |
| `Popup:Toggle` | `(): boolean` |
| `Popup:Close` | `(): boolean` |
| `Popup:Destroy` | `(): boolean` |

## Shared types

### Theme palette

Use `Window:SetAccent(Color3.fromRGB(...))` to customize one window. For a reusable theme, start from a built-in palette and register it under a new name:

```lua
local Palette = table.clone(Library:GetTheme("Dark"))
Palette.Accent = Color3.fromRGB(139, 92, 246)
Library:RegisterTheme("Violet", Palette)
Library:SetTheme("Violet")
```

```luau
export type Palette = {
    [string]: Color3
}
```

### Icon data

Use a Lucide name such as `settings` in an `Icon` option. Use `Library:HasIcon(Name)` to verify a name or `Library:GetIcons()` to list the available names.

```luau
export type IconData = {
    Image: string,
    ImageRectSize: Vector2,
    ImageRectOffset: Vector2,
}
```

## What's outside this snapshot

This reference is pinned to the GitHub branch commit linked above. It does not treat later Studio-only touch handoffs as committed API. Responsive phone layout, a floating mobile toggle, an optional home/loading screen and configuration persistence are outside this reference. The official showcase remains separate.
