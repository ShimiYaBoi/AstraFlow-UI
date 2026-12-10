--!strict
-- AstralFlow UI | Overlays/Dialog.lua
-- Individual modal dialog configuration and lifecycle.

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Theme = require(script.Parent.Parent.Core.Theme)
local Icons = require(script.Parent.Parent.Utilities.Icons)

local UI = require(script.Parent.Parent.Utilities.Instance)

local Dialog = {}
Dialog.__index = Dialog

-- Configuration types

export type DialogStyle =
    "Info"
    | "Confirm"
    | "Input"
    | "Options"
    | "Custom"

export type DialogButtonStyle =
    "Primary"
    | "Secondary"
    | "Danger"

export type DialogState =
    "Entering"
    | "Visible"
    | "Dismissing"
    | "Destroyed"

export type CloseReason =
    "Button"
    | "CloseButton"
    | "Backdrop"
    | "Escape"
    | "Programmatic"
    | "Replaced"
    | "Minimized"
    | "Destroyed"

export type DialogValue = string | { string }

export type ResultCallback = (...any) -> ()

export type ValidationCallback =
    (DialogValue?) -> (boolean, string?)

export type ChangedCallback = (DialogValue?) -> ()

export type ButtonConfig = {
    Name: string,
    Style: DialogButtonStyle?,
    Callback: (() -> ())?,
    CloseOnClick: boolean?,
    Disabled: boolean?,
    Icon: string?,
}

export type ResolvedButtonConfig = {
    Name: string,
    Style: DialogButtonStyle,
    Callback: (() -> ())?,
    CloseOnClick: boolean,
    Disabled: boolean,
    Icon: string?,
}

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

export type ResolvedConfig = {
    Style: DialogStyle,

    Title: string,
    Description: string,
    Icon: string,
    IconColor: Color3?,
    Width: number,

    ShowCloseButton: boolean,
    CloseOnBackdrop: boolean,
    CloseOnEscape: boolean,

    Callback: ResultCallback?,
    OnClose: ((CloseReason) -> ())?,
    OnChanged: ChangedCallback?,

    ButtonText: string,
    ConfirmText: string,
    CancelText: string,
    ConfirmStyle: DialogButtonStyle,

    Placeholder: string,
    Default: DialogValue?,
    Required: boolean,
    MaxLength: number?,
    Validate: ValidationCallback?,

    Options: { string },
    Multi: boolean,

    Buttons: { ResolvedButtonConfig },
}

-- Defaults

local DEFAULT_STYLE: DialogStyle = "Info"
local DEFAULT_TITLE = "Dialog"
local DEFAULT_DESCRIPTION = ""
local DEFAULT_WIDTH = 360

local DEFAULT_ICONS: { [DialogStyle]: string } =
    table.freeze({
        Info = "info",
        Confirm = "help-circle",
        Input = "pencil",
        Options = "list-checks",
        Custom = "info",
    })

type DialogVisuals = {
    Title: TextLabel,
    Description: TextLabel,
    Icon: ImageLabel,
    ThemeBindings: { (Theme.Palette) -> () },
    Backdrop: TextButton,
    Offset: NumberValue,
    Input: TextBox?,
    InputAction: TextButton?,
    OptionRows: { TextButton },
}

-- Object type

export type DialogObject = typeof(
    setmetatable(
        {} :: {
            Style: DialogStyle,
            Title: string,
            Description: string,
            Icon: string,
            IconColor: Color3?,
            Width: number,

            Root: Frame?,
            _layer: Frame?,
            _visuals: DialogVisuals?,
            _tweens: { Tween },
            _animationConnection: RBXScriptConnection?,
            _animationGeneration: number,
            _previousSelection: GuiObject?,
            _busy: boolean,

            _config: ResolvedConfig,
            _value: DialogValue?,
            _valid: boolean,
            _validationError: string?,
            _validationVersion: number,
            _validating: boolean,
            _palette: Theme.Palette,
            _state: DialogState,
            _destroyed: boolean,

            _closeReason: CloseReason?,
            _onDestroyed: (() -> ())?,
            _connections: { RBXScriptConnection },
        },
        Dialog
    )
)

-- Most recently mounted modal owns global keyboard/selection handling.
local MountedDialogs: { DialogObject } = {}

local function TopDialog(): DialogObject?
    return MountedDialogs[#MountedDialogs]
end

-- Validation helpers

local function IsFinite(Value: number): boolean
    return Value == Value
        and Value ~= math.huge
        and Value ~= -math.huge
end

local function ValidateString(
    Value: any,
    Name: string,
    AllowEmpty: boolean
)
    assert(
        type(Value) == "string"
            and (AllowEmpty or #Value > 0),
        "[AstralFlow] Dialog " .. Name
            .. " must be "
            .. (if AllowEmpty
                then "a string"
                else "a non-empty string")
    )
end

local function ValidateBoolean(
    Value: any,
    Name: string
)
    assert(
        Value == nil or type(Value) == "boolean",
        "[AstralFlow] Dialog " .. Name
            .. " must be a boolean"
    )
end

local function ValidateCallback(
    Value: any,
    Name: string
)
    assert(
        Value == nil or type(Value) == "function",
        "[AstralFlow] Dialog " .. Name
            .. " must be a function"
    )
end

local function ValidateStyle(Value: any)
    assert(
        Value == "Info"
            or Value == "Confirm"
            or Value == "Input"
            or Value == "Options"
            or Value == "Custom",
        "[AstralFlow] Invalid Dialog Style"
    )
end

local function ValidateButtonStyle(Value: any)
    assert(
        Value == "Primary"
            or Value == "Secondary"
            or Value == "Danger",
        "[AstralFlow] Invalid Dialog button Style"
    )
end

local function ValidateIcon(Value: any)
    assert(
        Value == nil or type(Value) == "string",
        "[AstralFlow] Dialog Icon must be a string"
    )
end

local function ValidateIconColor(Value: any)
    assert(
        Value == nil or typeof(Value) == "Color3",
        "[AstralFlow] Dialog IconColor must be a Color3"
    )
end

local function ValidateWidth(Value: any)
    assert(
        type(Value) == "number"
            and IsFinite(Value)
            and Value > 0,
        "[AstralFlow] Dialog Width must be a finite positive number"
    )
end

local function ValidateMaxLength(Value: any)
    assert(
        Value == nil
            or (
                type(Value) == "number"
                and IsFinite(Value)
                and Value > 0
                and Value % 1 == 0
            ),
        "[AstralFlow] Dialog MaxLength must be a positive integer"
    )
end

local function ValidateArray(
    Value: any,
    Name: string
)
    assert(
        type(Value) == "table",
        "[AstralFlow] Dialog " .. Name
            .. " must be an array"
    )

    local Count = 0

    for Key in pairs(Value) do
        assert(
            type(Key) == "number"
                and IsFinite(Key)
                and Key >= 1
                and Key % 1 == 0,
            "[AstralFlow] Dialog " .. Name
                .. " must be an array"
        )

        Count += 1
    end

    for Index = 1, Count do
        assert(
            Value[Index] ~= nil,
            "[AstralFlow] Dialog " .. Name
                .. " must not contain gaps"
        )
    end
end

local function ValidateStringArray(
    Value: any,
    Name: string
)
    ValidateArray(Value, Name)

    local Seen: { [string]: boolean } = {}

    for _, Item in ipairs(Value) do
        ValidateString(Item, Name .. " entry", false)

        assert(
            not Seen[Item],
            "[AstralFlow] Dialog " .. Name
                .. " must not contain duplicate values"
        )

        Seen[Item] = true
    end
end

-- Configuration helpers

local function ResolveButton(
    Settings: ButtonConfig
): ResolvedButtonConfig
    assert(
        type(Settings) == "table",
        "[AstralFlow] Dialog button config must be a table"
    )

    ValidateString(Settings.Name, "button Name", false)

    if Settings.Style ~= nil then
        ValidateButtonStyle(Settings.Style)
    end

    ValidateCallback(Settings.Callback, "button Callback")
    ValidateBoolean(Settings.CloseOnClick, "button CloseOnClick")
    ValidateBoolean(Settings.Disabled, "button Disabled")
    ValidateIcon(Settings.Icon)

    return {
        Name = Settings.Name,
        Style = Settings.Style or "Primary",
        Callback = Settings.Callback,

        CloseOnClick =
            if Settings.CloseOnClick ~= nil
                then Settings.CloseOnClick
                else true,

        Disabled = Settings.Disabled == true,
        Icon = Settings.Icon,
    }
end

local function CloneValue(
    Value: DialogValue?
): DialogValue?
    if type(Value) == "table" then
        return table.clone(Value)
    end

    return Value
end

-- Current values are independent of the original configuration.
local function NormalizeValue(Config: ResolvedConfig, Value: DialogValue?): DialogValue?
    if Config.Style == "Input" then
        assert(type(Value) == "string", "[AstralFlow] Input dialog Value must be a string")
        assert(Config.MaxLength == nil or #Value <= Config.MaxLength,
            "[AstralFlow] Input dialog Value exceeds MaxLength")
        return Value
    elseif Config.Style == "Options" then
        if Config.Multi then
            ValidateStringArray(Value, "Value")
            assert(type(Value) == "table")
            for _, Item in ipairs(Value) do
                assert(table.find(Config.Options, Item) ~= nil,
                    "[AstralFlow] Dialog Value contains an unknown option")
            end
            local Ordered: { string } = {}
            for _, Option in ipairs(Config.Options) do
                if table.find(Value, Option) then
                    table.insert(Ordered, Option)
                end
            end
            return Ordered
        end
        assert(Value == nil or type(Value) == "string",
            "[AstralFlow] Options dialog Value must be a string or nil")
        assert(Value == nil or table.find(Config.Options, Value) ~= nil,
            "[AstralFlow] Dialog Value is not a valid option")
        return Value
    end
    return nil
end

local function ValuesEqual(A: DialogValue?, B: DialogValue?): boolean
    if type(A) == "table" and type(B) == "table" then
        if #A ~= #B then return false end
        for Index, Item in ipairs(A) do
            if B[Index] ~= Item then return false end
        end
        return true
    end
    return A == B
end

local function CloneConfig(
    Settings: ResolvedConfig
): ResolvedConfig
    local Snapshot = table.clone(Settings)

    Snapshot.Options = table.clone(Settings.Options)
    Snapshot.Default = CloneValue(Settings.Default)

    Snapshot.Buttons = {}

    for _, Button in ipairs(Settings.Buttons) do
        table.insert(
            Snapshot.Buttons,
            table.clone(Button)
        )
    end

    return Snapshot
end

-- Configuration resolution

function Dialog.ResolveConfig(
    Settings: Config?
): ResolvedConfig
    assert(
        Settings == nil or type(Settings) == "table",
        "[AstralFlow] Dialog config must be a table"
    )

    local Options: Config = Settings or {}

    if Options.Style ~= nil then
        ValidateStyle(Options.Style)
    end

    local Style: DialogStyle =
        Options.Style or DEFAULT_STYLE

    if Options.Title ~= nil then
        ValidateString(Options.Title, "Title", false)
    end

    if Options.Description ~= nil then
        ValidateString(
            Options.Description,
            "Description",
            true
        )
    end

    ValidateIcon(Options.Icon)
    ValidateIconColor(Options.IconColor)

    if Options.Width ~= nil then
        ValidateWidth(Options.Width)
    end

    ValidateBoolean(
        Options.ShowCloseButton,
        "ShowCloseButton"
    )

    ValidateBoolean(
        Options.CloseOnBackdrop,
        "CloseOnBackdrop"
    )

    ValidateBoolean(
        Options.CloseOnEscape,
        "CloseOnEscape"
    )

    ValidateCallback(Options.Callback, "Callback")
    ValidateCallback(Options.OnClose, "OnClose")
    ValidateCallback(Options.OnChanged, "OnChanged")
    assert(Options.OnChanged == nil or Style == "Input" or Style == "Options",
        "[AstralFlow] Dialog OnChanged requires Input or Options style")
    ValidateCallback(Options.Validate, "Validate")

    ValidateBoolean(Options.Required, "Required")
    ValidateBoolean(Options.Multi, "Multi")
    ValidateMaxLength(Options.MaxLength)

    if Options.ButtonText ~= nil then
        ValidateString(
            Options.ButtonText,
            "ButtonText",
            false
        )
    end

    if Options.ConfirmText ~= nil then
        ValidateString(
            Options.ConfirmText,
            "ConfirmText",
            false
        )
    end

    if Options.CancelText ~= nil then
        ValidateString(
            Options.CancelText,
            "CancelText",
            false
        )
    end

    if Options.ConfirmStyle ~= nil then
        ValidateButtonStyle(Options.ConfirmStyle)
    end

    if Options.Placeholder ~= nil then
        ValidateString(
            Options.Placeholder,
            "Placeholder",
            true
        )
    end

    local ResolvedOptions: { string } = {}

    if Options.Options ~= nil then
        ValidateStringArray(
            Options.Options,
            "Options"
        )

        ResolvedOptions = table.clone(Options.Options)
    end

    local ResolvedButtons: { ResolvedButtonConfig } = {}

    if Options.Buttons ~= nil then
        ValidateArray(Options.Buttons, "Buttons")

        for _, Button in ipairs(Options.Buttons) do
            table.insert(
                ResolvedButtons,
                ResolveButton(Button)
            )
        end
    end

    -- Style-specific configuration

    local Default: DialogValue? = Options.Default
    local Multi = Options.Multi == true

    if Style == "Input" then
        assert(
            Default == nil or type(Default) == "string",
            "[AstralFlow] Input dialog Default must be a string"
        )

        Default = Default or ""

        if Options.MaxLength ~= nil then
            assert(
                type(Default) == "string"
                    and #Default <= Options.MaxLength,
                "[AstralFlow] Input dialog Default exceeds MaxLength"
            )
        end

    elseif Style == "Options" then
        assert(
            #ResolvedOptions > 0,
            "[AstralFlow] Options dialog requires at least one option"
        )

        if Multi then
            if Default == nil then
                Default = {}
            end

            ValidateStringArray(Default, "Default")

            assert(type(Default) == "table")

            for _, Selected in ipairs(Default) do
                assert(
                    table.find(
                        ResolvedOptions,
                        Selected
                    ) ~= nil,
                    "[AstralFlow] Dialog Default contains an unknown option"
                )
            end

        else
            assert(
                Default == nil
                    or type(Default) == "string",
                "[AstralFlow] Options dialog Default must be a string"
            )

            if Default ~= nil then
                assert(
                    table.find(
                        ResolvedOptions,
                        Default
                    ) ~= nil,
                    "[AstralFlow] Dialog Default is not a valid option"
                )
            end
        end

    elseif Style == "Custom" then
        assert(
            #ResolvedButtons > 0,
            "[AstralFlow] Custom dialog requires at least one button"
        )

        assert(
            Default == nil,
            "[AstralFlow] Custom dialog does not support Default"
        )

    else
        assert(
            Default == nil,
            "[AstralFlow] Dialog Default is only supported by Input and Options"
        )
    end

    assert(
        Style == "Custom" or Options.Buttons == nil,
        "[AstralFlow] Dialog Buttons require Custom style"
    )

    assert(
        Style == "Options" or Options.Options == nil,
        "[AstralFlow] Dialog Options require Options style"
    )

    assert(
        Style == "Options" or Options.Multi == nil,
        "[AstralFlow] Dialog Multi requires Options style"
    )

    return {
        Style = Style,

        Title = Options.Title or DEFAULT_TITLE,
        Description =
            Options.Description or DEFAULT_DESCRIPTION,

        Icon = Options.Icon or DEFAULT_ICONS[Style],
        IconColor = Options.IconColor,
        Width = Options.Width or DEFAULT_WIDTH,

        ShowCloseButton =
            if Options.ShowCloseButton ~= nil
                then Options.ShowCloseButton
                else true,

        CloseOnBackdrop =
            Options.CloseOnBackdrop == true,

        CloseOnEscape =
            if Options.CloseOnEscape ~= nil
                then Options.CloseOnEscape
                else true,

        Callback = Options.Callback,
        OnClose = Options.OnClose,
        OnChanged = Options.OnChanged,

        ButtonText = Options.ButtonText or "Okay",

        ConfirmText =
            Options.ConfirmText
                or (if Style == "Input"
                    then "Submit"
                    else "Confirm"),

        CancelText = Options.CancelText or "Cancel",

        ConfirmStyle =
            Options.ConfirmStyle or "Primary",

        Placeholder =
            Options.Placeholder or "Enter a value...",

        Default = CloneValue(Default),
        Required = Options.Required == true,
        MaxLength = Options.MaxLength,
        Validate = Options.Validate,

        Options = ResolvedOptions,
        Multi = Multi,

        Buttons = ResolvedButtons,
    }
end

-- Visual construction (Stage 9.4.3)

local function SetImage(Image: ImageLabel, Data: Icons.IconData?)
    Image.Visible = Data ~= nil
    Image.Image = if Data then Data.Image else ""
    Image.ImageRectSize = if Data then Data.ImageRectSize else Vector2.zero
    Image.ImageRectOffset = if Data then Data.ImageRectOffset else Vector2.zero
end

function Dialog._refreshVisuals(self: DialogObject)
    local Visuals = self._visuals
    local Root = self.Root
    if not Visuals or not Root then
        return
    end

    Root.Size = UDim2.fromOffset(self.Width, 0)
    Visuals.Title.Text = self.Title
    Visuals.Description.Text = self.Description
    Visuals.Description.Visible = self.Description ~= ""

    local Data = self:GetIconData()
    SetImage(Visuals.Icon, Data)
    Visuals.Icon.ImageColor3 = self:GetIconColor()

    local Left = if Data then 34 else 0
    local Right = if self._config.ShowCloseButton then 32 else 0
    Visuals.Title.Position = UDim2.fromOffset(Left, 0)
    Visuals.Title.Size = UDim2.new(1, -Left - Right, 0, 28)
    for _, Apply in ipairs(Visuals.ThemeBindings) do
        Apply(self._palette)
    end
end

function Dialog._buildVisuals(self: DialogObject, Owner: Frame)
    assert(not self._destroyed and not self.Root,
        "[AstralFlow] Dialog cannot attach visuals twice")
    local Screen = Owner:FindFirstAncestorWhichIsA("ScreenGui")
    assert(Screen, "[AstralFlow] Dialog owner must belong to a ScreenGui")

    assert(not Screen:FindFirstChild("DialogLayer"),
        "[AstralFlow] Only one modal dialog can be mounted per ScreenGui")
    local Palette = self._palette
    local Bindings: { (Theme.Palette) -> () } = {}
    local function Bind(Apply: (Theme.Palette) -> ())
        table.insert(Bindings, Apply)
        Apply(Palette)
    end

    local Layer = UI.Create("Frame", {
        Name = "DialogLayer",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ClipsDescendants = false,
        ZIndex = 100,
    }) :: Frame
    self._layer = Layer

    local Backdrop = UI.Create("TextButton", {
        Name = "Backdrop",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        Active = true,
        Selectable = false,
        ZIndex = 1,
    }, Layer) :: TextButton

    local Offset = Instance.new("NumberValue")
    Offset.Name = "AnimationOffset"
    Offset.Value = 12
    Offset.Parent = Layer

    local Root = UI.Create("Frame", {
        Name = "Dialog",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(self.Width, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BorderSizePixel = 0,
        Active = true,
        ZIndex = 2,
    }, Layer) :: Frame
    self.Root = Root
    UI.Corner(Root, 10)
    local Stroke = UI.Stroke(Root, Palette.Border)
    UI.Padding(Root, 16, 16, 16, 16)
    UI.List(Root, { Padding = UDim.new(0, 12) })
    Bind(function(P)
        Root.BackgroundColor3 = P.Surface
        Stroke.Color = P.Border
    end)

    local Header = UI.Create("Frame", {
        Name = "Header",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 28),
        AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = 1,
    }, Root) :: Frame

    local Icon = UI.Create("ImageLabel", {
        Name = "Icon",
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(24, 24),
        Position = UDim2.fromOffset(0, 2),
    }, Header) :: ImageLabel

    local Title = UI.Create("TextLabel", {
        Name = "Title",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -66, 0, 28),
        AutomaticSize = Enum.AutomaticSize.Y,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        Font = Enum.Font.GothamBold,
        TextSize = 16,
    }, Header) :: TextLabel

    local Close = UI.Create("TextButton", {
        Name = "CloseButton",
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.fromScale(1, 0),
        Size = UDim2.fromOffset(28, 28),
        BackgroundTransparency = 1,
        Text = "×",
        TextSize = 22,
        Font = Enum.Font.Gotham,
        AutoButtonColor = false,
        Selectable = false,
        Visible = self._config.ShowCloseButton,
        Active = self._config.ShowCloseButton,
    }, Header) :: TextButton

    local Description = UI.Create("TextLabel", {
        Name = "Description",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        Font = Enum.Font.Gotham,
        TextSize = 13,
        LayoutOrder = 2,
    }, Root) :: TextLabel
    Bind(function(P)
        Title.TextColor3 = P.Text
        Close.TextColor3 = P.Muted
        Description.TextColor3 = P.Muted
    end)

    local Config = self._config
    -- Preserve Content.OptionN paths while bounding the option viewport.
    local Content: GuiObject
    if Config.Style == "Options" then
        Content = UI.Create("ScrollingFrame", {
            Name = "Content",
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, math.min(184, #Config.Options * 38 - 4)),
            CanvasSize = UDim2.fromOffset(0, 0),
            ScrollingDirection = Enum.ScrollingDirection.Y,
            ScrollBarThickness = 4,
            VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
            ClipsDescendants = true,
            LayoutOrder = 3,
        }, Root) :: ScrollingFrame
    else
        Content = UI.Create("Frame", {
            Name = "Content",
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 3,
            Visible = Config.Style == "Input",
        }, Root) :: Frame
    end
    local ContentLayout = UI.List(Content, { Padding = UDim.new(0, 6) })
    local OptionRows: { TextButton } = {}
    if Content:IsA("ScrollingFrame") then
        local Scroll = Content
        UI.Padding(Scroll, 1, 1, 1, 1)
        local function UpdateCanvas()
            if self._destroyed then return end
            local Height = math.max(0, ContentLayout.AbsoluteContentSize.Y) + 2
            Scroll.CanvasSize = UDim2.fromOffset(0, Height)
            Scroll.Size = UDim2.new(1, 0, 0, math.min(184, Height))
        end
        table.insert(self._connections, ContentLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(UpdateCanvas))
        Bind(function(P) Scroll.ScrollBarImageColor3 = P.Muted end)
    end

    local InputField: TextBox? = nil
    local InputAction: TextButton? = nil
    if Config.Style == "Input" then
        local Input = UI.Create("TextBox", {
            Name = "Input",
            Size = UDim2.new(1, 0, 0, 36),
            BorderSizePixel = 0,
            Text = if type(self._value) == "string" then self._value else "",
            PlaceholderText = Config.Placeholder,
            TextEditable = false,
            MultiLine = false,
            ClearTextOnFocus = false,
            TextXAlignment = Enum.TextXAlignment.Left,
            Font = Enum.Font.Gotham,
            TextSize = 13,
        }, Content) :: TextBox
        InputField = Input
        UI.Corner(Input, 6)
        UI.Padding(Input, 10, 10)
        local InputStroke = UI.Stroke(Input, Palette.Border)
        Bind(function(P)
            Input.BackgroundColor3 = P.Input
            Input.TextColor3 = P.Text
            Input.PlaceholderColor3 = P.Muted
            InputStroke.Color = if self._validationError then P.Error else P.Border
            local Text = if type(self._value) == "string" then self._value else ""
            if Input.Text ~= Text then Input.Text = Text end
        end)
    elseif Config.Style == "Options" then
        for Index, Option in ipairs(Config.Options) do
            local Default = self._value
            local Selected = if type(Default) == "table"
                then table.find(Default, Option) ~= nil
                else Default == Option
            local Marker = if Config.Multi
                then (if Selected then "☑ " else "☐ ")
                else (if Selected then "● " else "○ ")
            local Row = UI.Create("TextButton", {
                Name = "Option" .. Index,
                Size = UDim2.new(1, 0, 0, 32),
                AutomaticSize = Enum.AutomaticSize.Y,
                BorderSizePixel = 0,
                Text = Marker .. Option,
                TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextSize = 13,
                Font = Enum.Font.Gotham,
                AutoButtonColor = false,
                Selectable = true,
                Active = true,
                LayoutOrder = Index,
            }, Content) :: TextButton
            table.insert(OptionRows, Row)
            local OptionIndex = Index
            table.insert(self._connections, Row.Activated:Connect(function()
                self:_activateOption(OptionIndex)
            end))
            UI.Corner(Row, 6)
            UI.Padding(Row, 10, 10, 6, 6)
            local RowStroke = UI.Stroke(Row, Palette.Border)
            Bind(function(P)
                local Value = self._value
                local Selected = if type(Value) == "table"
                    then table.find(Value, Option) ~= nil else Value == Option
                Row.Text = (if Config.Multi
                    then (if Selected then "☑ " else "☐ ")
                    else (if Selected then "● " else "○ ")) .. Option
                Row.BackgroundColor3 = if Selected then P.Hover else P.Input
                Row.TextColor3 = if Selected then P.Accent else P.Text
                RowStroke.Color = if Selected then P.Accent else P.Border
            end)
        end
    end

    if Config.Style == "Input" or Config.Style == "Options" then
        local ErrorLabel = UI.Create("TextLabel", {
            Name = "ValidationError",
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = "",
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            Font = Enum.Font.Gotham,
            TextSize = 12,
            LayoutOrder = 4,
            Visible = false,
        }, Root) :: TextLabel
        Bind(function(P)
            ErrorLabel.TextColor3 = P.Error
            ErrorLabel.Text = self._validationError or ""
            ErrorLabel.Visible = self._validationError ~= nil
        end)
    end

    local Actions = UI.Create("Frame", {
        Name = "Actions",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = 5,
    }, Root) :: Frame

    type VisualButton = {
        Name: string,
        Style: DialogButtonStyle,
        Disabled: boolean?,
        Icon: string?,
    }
    local Buttons: { VisualButton } = {}
    if Config.Style == "Custom" then
        for _, Button in ipairs(Config.Buttons) do
            table.insert(Buttons, {
                Name = Button.Name, Style = Button.Style,
                Disabled = Button.Disabled, Icon = Button.Icon,
            })
        end
    elseif Config.Style == "Info" then
        table.insert(Buttons, { Name = Config.ButtonText, Style = "Primary" })
    else
        table.insert(Buttons, { Name = Config.CancelText, Style = "Secondary" })
        table.insert(Buttons, { Name = Config.ConfirmText, Style = Config.ConfirmStyle })
    end

    -- Lots of custom actions stack rather than shrinking to unusable widths.
    local Horizontal = #Buttons <= 3
    UI.List(Actions, {
        FillDirection = if Horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
        Padding = UDim.new(0, 8),
    })
    for Index, Button in ipairs(Buttons) do
        local Count = #Buttons
        local Action = UI.Create("TextButton", {
            Name = "Action" .. Index,
            Size = if Horizontal then UDim2.new(1 / Count, -8 * (Count - 1) / Count, 0, 34)
                else UDim2.new(1, 0, 0, 34),
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            Selectable = false,
            Active = not Button.Disabled,
            LayoutOrder = Index,
        }, Actions) :: TextButton
        if (Config.Style == "Input" or Config.Style == "Options") and Index == 2 then InputAction = Action end
        table.insert(self._connections, Action.Activated:Connect(function()
            self:_activateAction(Index)
        end))
        UI.Corner(Action, 6)
        local Data = Icons.Get(Button.Icon)
        local Label = UI.Create("TextLabel", {
            Name = "Label",
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(if Data then 26 else 4, 0),
            Size = UDim2.new(1, if Data then -30 else -8, 1, 0),
            Text = Button.Name,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Font = Enum.Font.GothamMedium,
            TextSize = 13,
        }, Action) :: TextLabel
        local ActionIcon = UI.Create("ImageLabel", {
            Name = "Icon",
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(16, 16),
            Position = UDim2.fromOffset(8, 9),
        }, Action) :: ImageLabel
        SetImage(ActionIcon, Data)
        Bind(function(P)
            Action.BackgroundColor3 = if Button.Style == "Danger" then P.Error
                elseif Button.Style == "Primary" then P.Accent else P.Input
            Label.TextColor3 = if Button.Style == "Secondary" then P.Text else P.AccentText
            ActionIcon.ImageColor3 = Label.TextColor3
            local Disabled = Button.Disabled == true
            if (Config.Style == "Input" or Config.Style == "Options") and Index == 2 then
                Disabled = not self:IsValid()
                Action.Active = not Disabled and self:_canUpdate()
            end
            Action.BackgroundTransparency = if Disabled then 0.5 else 0
            Label.TextTransparency = if Disabled then 0.5 else 0
            ActionIcon.ImageTransparency = Label.TextTransparency
        end)
    end

    self._visuals = {
        Title = Title, Description = Description, Icon = Icon,
        ThemeBindings = Bindings,
        Backdrop = Backdrop, Offset = Offset,
        Input = InputField, InputAction = InputAction, OptionRows = OptionRows,
    }

    local function Recenter()
        if self._destroyed then return end
        local Center = Owner.AbsolutePosition + Owner.AbsoluteSize / 2
            - Layer.AbsolutePosition
        Root.Position = UDim2.fromOffset(Center.X, Center.Y + Offset.Value)
    end
    local function Track(Connection: RBXScriptConnection)
        table.insert(self._connections, Connection)
    end
    if InputField then
        local Field = InputField
        Track(Field:GetPropertyChangedSignal("Text"):Connect(function()
            self:_syncInputText()
        end))
        Track(Field.FocusLost:Connect(function(EnterPressed)
            if EnterPressed and TopDialog() == self then self:Submit() end
        end))
        Track(Field.Focused:Connect(function()
            if TopDialog() ~= self or self._state ~= "Visible" then
                Field:ReleaseFocus()
            end
        end))
        Track(Field.Destroying:Connect(function()
            task.defer(function() self:Destroy() end)
        end))
    end
    Track(Offset:GetPropertyChangedSignal("Value"):Connect(Recenter))
    Track(Close.Activated:Connect(function()
        self:_requestDismiss("CloseButton")
    end))
    Track(Backdrop.Activated:Connect(function()
        self:_requestDismiss("Backdrop")
    end))
    Track(UserInputService.InputBegan:Connect(function(Input, _Processed)
        if Input.KeyCode == Enum.KeyCode.Escape then
            self:_handleEscape()
        end
    end))
    Track(Owner:GetPropertyChangedSignal("AbsolutePosition"):Connect(Recenter))
    Track(Owner:GetPropertyChangedSignal("AbsoluteSize"):Connect(Recenter))
    Track(Layer:GetPropertyChangedSignal("AbsolutePosition"):Connect(Recenter))
    Track(Owner.Destroying:Connect(function()
        self:Destroy()
    end))
    Track(Root.Destroying:Connect(function()
        self:_dispose("Destroyed", false)
    end))
    Track(Layer.Destroying:Connect(function()
        self._layer = nil
        self:_dispose("Destroyed", false)
    end))

    -- External detachment/reparenting is as terminal as destruction.
    Track(Owner.AncestryChanged:Connect(function()
        if not Owner:IsDescendantOf(Screen) then self:Destroy() end
    end))
    Track(Root.AncestryChanged:Connect(function()
        if Root.Parent ~= Layer then self:Destroy() end
    end))
    Track(Layer.AncestryChanged:Connect(function()
        if Layer.Parent ~= Screen then self:Destroy() end
    end))
    Track(Backdrop.Destroying:Connect(function()
        task.defer(function() self:Destroy() end)
    end))
    Track(Offset.Destroying:Connect(function()
        task.defer(function() self:Destroy() end)
    end))

    self:_refreshVisuals()
    self._state = "Entering"
    Layer.Parent = Screen
    if self._destroyed then return end
    table.insert(MountedDialogs, self)
    self._previousSelection = GuiService.SelectedObject
    Track(GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
        local Selected = GuiService.SelectedObject
        if TopDialog() == self and Selected and not Selected:IsDescendantOf(Root) then
            GuiService.SelectedObject = nil
        end
    end))
    GuiService.SelectedObject = nil
    if self._destroyed then return end
    local Focused = UserInputService:GetFocusedTextBox()
    if Focused then Focused:ReleaseFocus() end
    if not self._destroyed then
        Recenter()
        self:_animate(false)
    end
end


-- Object construction

function Dialog._newResolved(
    Config: ResolvedConfig,
    Palette: Theme.Palette,
    Owner: Frame?
): DialogObject
    Config = CloneConfig(Config)

    assert(
        type(Palette) == "table",
        "[AstralFlow] Dialog palette must be a table"
    )

    local self: DialogObject = setmetatable({
        Style = Config.Style,
        Title = Config.Title,
        Description = Config.Description,
        Icon = Config.Icon,
        IconColor = Config.IconColor,
        Width = Config.Width,

        Root = nil,
        _layer = nil,
        _visuals = nil,
        _tweens = {},
        _animationConnection = nil,
        _animationGeneration = 0,
        _previousSelection = nil,
        _busy = false,

        _config = Config,
        _value = NormalizeValue(Config, Config.Default),
        _valid = false,
        _validationError = nil,
        _validationVersion = 0,
        _validating = false,
        _palette = table.clone(Palette),
        _state = "Visible",
        _destroyed = false,

        _closeReason = nil,
        _onDestroyed = nil,
        _connections = {},
    }, Dialog) :: any

    if Config.Style == "Input" or Config.Style == "Options" then
        self:_validateCurrent()
    end

    if Owner then
        local Success, Error = pcall(function()
            self:_buildVisuals(Owner)
        end)
        if not Success then
            self._config.OnClose = nil
            self:Destroy()
            error(Error, 2)
        end
    end

    return self
end

function Dialog.new(
    Settings: Config?,
    Palette: Theme.Palette,
    Owner: Frame?
): DialogObject
    return Dialog._newResolved(Dialog.ResolveConfig(Settings), Palette, Owner)
end

-- Configuration getters

function Dialog.GetStyle(
    self: DialogObject
): DialogStyle
    return self.Style
end

function Dialog.GetTitle(
    self: DialogObject
): string
    return self.Title
end

function Dialog.GetDescription(
    self: DialogObject
): string
    return self.Description
end

function Dialog.GetIcon(
    self: DialogObject
): string
    return self.Icon
end

function Dialog.GetIconColor(
    self: DialogObject
): Color3
    return self.IconColor or self._palette.Accent
end

function Dialog.GetIconData(
    self: DialogObject
): Icons.IconData?
    return Icons.Get(self.Icon)
end

function Dialog.GetWidth(
    self: DialogObject
): number
    return self.Width
end

function Dialog.GetConfig(
    self: DialogObject
): ResolvedConfig
    return CloneConfig(self._config)
end

function Dialog.GetButtons(
    self: DialogObject
): { ResolvedButtonConfig }
    local Buttons: { ResolvedButtonConfig } = {}

    for _, Button in ipairs(self._config.Buttons) do
        table.insert(Buttons, table.clone(Button))
    end

    return Buttons
end

function Dialog.GetOptions(
    self: DialogObject
): { string }
    return table.clone(self._config.Options)
end

function Dialog.GetDefault(
    self: DialogObject
): DialogValue?
    return CloneValue(self._config.Default)
end

-- Configuration setters

function Dialog._canUpdate(
    self: DialogObject
): boolean
    return not self._destroyed
        and (
            self._state == "Entering"
            or self._state == "Visible"
        )
end

function Dialog.SetTitle(
    self: DialogObject,
    Value: string
): boolean
    if not self:_canUpdate() then
        return false
    end

    ValidateString(Value, "Title", false)

    self.Title = Value
    self._config.Title = Value
    self:_refreshVisuals()

    return true
end

function Dialog.SetDescription(
    self: DialogObject,
    Value: string
): boolean
    if not self:_canUpdate() then
        return false
    end

    ValidateString(Value, "Description", true)

    self.Description = Value
    self._config.Description = Value
    self:_refreshVisuals()

    return true
end

function Dialog.SetIcon(
    self: DialogObject,
    Value: string?
): boolean
    if not self:_canUpdate() then
        return false
    end

    ValidateIcon(Value)

    local Icon = Value or DEFAULT_ICONS[self.Style]

    self.Icon = Icon
    self._config.Icon = Icon
    self:_refreshVisuals()

    return true
end

function Dialog.SetIconColor(
    self: DialogObject,
    Value: Color3?
): boolean
    if not self:_canUpdate() then
        return false
    end

    ValidateIconColor(Value)

    self.IconColor = Value
    self._config.IconColor = Value
    self:_refreshVisuals()

    return true
end

function Dialog.SetWidth(
    self: DialogObject,
    Value: number
): boolean
    if not self:_canUpdate() then
        return false
    end

    ValidateWidth(Value)

    self.Width = Value
    self._config.Width = Value
    self:_refreshVisuals()

    return true
end

-- Theme management

function Dialog.GetPalette(
    self: DialogObject
): Theme.Palette
    return table.clone(self._palette)
end

function Dialog._applyTheme(
    self: DialogObject,
    Palette: Theme.Palette
)
    if self._destroyed then
        return
    end

    assert(
        type(Palette) == "table",
        "[AstralFlow] Dialog palette must be a table"
    )

    self._palette = table.clone(Palette)
    self:_refreshVisuals()
end

-- Lifecycle inspection

function Dialog.GetState(
    self: DialogObject
): DialogState
    return self._state
end

function Dialog.IsEntering(
    self: DialogObject
): boolean
    return self._state == "Entering"
end

function Dialog.IsVisible(
    self: DialogObject
): boolean
    return self._state == "Visible"
end

function Dialog.IsDismissing(
    self: DialogObject
): boolean
    return self._state == "Dismissing"
end

function Dialog.IsDestroyed(
    self: DialogObject
): boolean
    return self._destroyed
end

function Dialog.GetCloseReason(
    self: DialogObject
): CloseReason?
    return self._closeReason
end

-- Protected callback invocation

local function InvokeProtected(
    Name: string,
    Callback: (...any) -> (),
    ...: any
)
    local Success, Error = pcall(Callback, ...)

    if not Success then
        warn(
            "[AstralFlow] Dialog "
                .. Name
                .. " failed: "
                .. tostring(Error)
        )
    end
end

-- Validation (Stage 9.5.5). Built-ins run first; stale validator
-- completions cannot overwrite newer values or destroyed dialogs.
function Dialog.IsValid(self: DialogObject): boolean
    return self:_canUpdate() and self._valid and not self._validating
end

function Dialog.GetValidationError(self: DialogObject): string?
    return self._validationError
end

function Dialog._validateCurrent(self: DialogObject): boolean
    if not self:_canUpdate() or (self.Style ~= "Input" and self.Style ~= "Options") then
        return false
    end
    self._validationVersion += 1
    local Version = self._validationVersion
    local Config = self._config
    local Value = CloneValue(self._value)
    local Message: string? = nil

    if Config.Style == "Input" then
        if type(Value) ~= "string" then
            Message = "Please enter a valid value."
        elseif Config.Required and Value:match("%S") == nil then
            Message = "This field is required."
        elseif Config.MaxLength and #Value > Config.MaxLength then
            Message = "Input exceeds the maximum length."
        end
    elseif Config.Required and (Value == nil or (type(Value) == "table" and #Value == 0)) then
        Message = "Please select at least one option."
    end

    local Validator = Config.Validate
    if Message == nil and Validator then
        self._validating = true
        self._valid = false
        self._validationError = nil
        self:_refreshVisuals()
        if not self:_canUpdate() or Version ~= self._validationVersion then return false end
        local Success, Accepted, Detail = pcall(Validator, Value)
        if not self:_canUpdate() or Version ~= self._validationVersion then return false end
        if not Success then
            warn("[AstralFlow] Dialog Validate failed: " .. tostring(Accepted))
            Message = "Validation failed."
        elseif type(Accepted) ~= "boolean" or (Detail ~= nil and type(Detail) ~= "string") then
            warn("[AstralFlow] Dialog Validate returned an invalid result")
            Message = "Validation failed."
        elseif not Accepted then
            Message = if type(Detail) == "string" and Detail:match("%S") then Detail else "Invalid value."
        end
    end

    if not self:_canUpdate() or Version ~= self._validationVersion then return false end
    self._validating = false
    self._validationError = Message
    self._valid = Message == nil
    self:_refreshVisuals()
    return self:IsValid()
end

-- Value management (Stage 9.5.2)
function Dialog.GetValue(self: DialogObject): DialogValue?
    return CloneValue(self._value)
end

function Dialog.SetValue(self: DialogObject, Value: DialogValue?): boolean
    if not self:_canUpdate() or (self.Style ~= "Input" and self.Style ~= "Options") then
        return false
    end

    local Next = NormalizeValue(self._config, Value)
    if ValuesEqual(self._value, Next) then
        return true
    end

    self._value = Next
    local ExpectedVersion = self._validationVersion + 1
    self:_validateCurrent()
    -- A yielding or reentrant validator may have been superseded.
    if self._validationVersion ~= ExpectedVersion then return true end
    local Callback = self._config.OnChanged
    if Callback and self:_canUpdate() then
        InvokeProtected("OnChanged", Callback, CloneValue(Next))
    end
    return true
end

function Dialog.ResetValue(self: DialogObject): boolean
    return self:SetValue(self._config.Default)
end

function Dialog.ClearValue(self: DialogObject): boolean
    if self.Style == "Input" then
        return self:SetValue("")
    elseif self.Style == "Options" and self._config.Multi then
        return self:SetValue({})
    end
    return self:SetValue(nil)
end

-- Input interaction (Stage 9.5.3). MaxLength retains the byte limit
-- established in configuration, but never splits a UTF-8 character.
local function LimitInput(Text: string, MaxLength: number?): string
    if not MaxLength or #Text <= MaxLength then return Text end
    local Last = MaxLength
    while Last > 0 do
        local Candidate = string.sub(Text, 1, Last)
        if utf8.len(Candidate) ~= nil then return Candidate end
        Last -= 1
    end
    return ""
end

function Dialog._syncInputText(self: DialogObject): boolean
    local Visuals = self._visuals
    local Field = if Visuals then Visuals.Input else nil
    if not Field or self._state ~= "Visible" or TopDialog() ~= self then
        return false
    end
    local Text = LimitInput(Field.Text, self._config.MaxLength)
    if Field.Text ~= Text then Field.Text = Text end
    return self:SetValue(Text)
end

-- A row click changes only the selection; confirmation is explicit.
function Dialog._activateOption(self: DialogObject, Index: number): boolean
    if self.Style ~= "Options" or self._state ~= "Visible"
        or self._busy or not self._visuals or TopDialog() ~= self then
        return false
    end
    local Option = self._config.Options[Index]
    if not Option then return false end
    if not self._config.Multi then
        return self:SetValue(Option)
    end
    local Value = self:GetValue()
    if type(Value) ~= "table" then return false end
    local Selected = table.find(Value, Option)
    if Selected then
        table.remove(Value, Selected)
    else
        table.insert(Value, Option)
    end
    return self:SetValue(Value)
end

function Dialog.Submit(self: DialogObject): boolean
    if (self.Style ~= "Input" and self.Style ~= "Options")
        or self._state ~= "Visible" or self._busy or self._validating then
        return false
    end
    if self._visuals then
        if TopDialog() ~= self then return false end
        if self.Style == "Input" then
            -- Synchronize even if the property signal has not run yet.
            self._busy = true
            self:_syncInputText()
            self._busy = false
            if self._state ~= "Visible" or TopDialog() ~= self then return false end
        end
    end
    local ExpectedVersion = self._validationVersion + 1
    local Valid = self:_validateCurrent()
    if not Valid or self._validationVersion ~= ExpectedVersion or self._state ~= "Visible" then
        return false
    end
    if self._visuals and TopDialog() ~= self then return false end
    return self:_requestClose("Button", self._config.Callback, CloneValue(self._value))
end

function Dialog._releaseInputFocus(self: DialogObject)
    local Visuals = self._visuals
    local Field = if Visuals then Visuals.Input else nil
    if Visuals then
        if Visuals.InputAction then Visuals.InputAction.Active = false end
        for _, Row in ipairs(Visuals.OptionRows) do
            Row.Active = false
            Row.Selectable = false
        end
    end
    if Field then
        Field.TextEditable = false
        if Field:IsFocused() then Field:ReleaseFocus() end
    end
end

-- Modal interaction and animation (Stage 9.4.4)

function Dialog._stopAnimation(self: DialogObject)
    self._animationGeneration += 1
    local Connection = self._animationConnection
    self._animationConnection = nil
    if Connection then Connection:Disconnect() end
    for _, Tween in ipairs(self._tweens) do
        Tween:Cancel()
        Tween:Destroy()
    end
    table.clear(self._tweens)
end

function Dialog._animate(self: DialogObject, Closing: boolean)
    self:_stopAnimation()
    local Visuals = self._visuals
    if not Visuals then return end

    local Info = TweenInfo.new(
        if Closing then 0.14 else 0.18,
        Enum.EasingStyle.Quad,
        if Closing then Enum.EasingDirection.In else Enum.EasingDirection.Out
    )
    local Motion = TweenService:Create(Visuals.Offset, Info, {
        Value = if Closing then 12 else 0,
    })
    local Shade = TweenService:Create(Visuals.Backdrop, Info, {
        BackgroundTransparency = if Closing then 1 else 0.45,
    })
    self._tweens = {Motion, Shade}
    local Generation = self._animationGeneration
    self._animationConnection = Motion.Completed:Connect(function(State)
        if State ~= Enum.PlaybackState.Completed or self._destroyed
            or Generation ~= self._animationGeneration then
            return
        end
        self:_stopAnimation()
        -- The two tweens can complete in either order.
        Visuals.Offset.Value = if Closing then 12 else 0
        Visuals.Backdrop.BackgroundTransparency = if Closing then 1 else 0.45
        if Closing and self._state == "Dismissing" then
            self:_dispose(self._closeReason or "Programmatic", true)
        elseif not Closing and self._state == "Entering" then
            self._state = "Visible"
            if Visuals.Input then Visuals.Input.TextEditable = true end
        end
    end)
    Shade:Play()
    Motion:Play()
end

function Dialog._requestClose(
    self: DialogObject,
    Reason: CloseReason,
    Callback: ResultCallback?,
    ...: any
): boolean
    if self._destroyed or self._state == "Dismissing" then
        return false
    end
    self._state = "Dismissing"
    self._validationVersion += 1
    self._validating = false
    self._closeReason = Reason
    self:_stopAnimation()
    self:_releaseInputFocus()
    if self._destroyed then return true end

    if Callback then
        InvokeProtected("Callback", Callback, ...)
    end
    -- Callbacks may destroy the object or yield while its owner is removed.
    if self._destroyed then return true end

    if self._visuals then
        self:_animate(true)
    else
        self:_dispose(Reason, true)
    end
    return true
end

function Dialog._activateAction(self: DialogObject, Index: number): boolean
    if self._state ~= "Visible" or self._busy or not self._visuals or TopDialog() ~= self then
        return false
    end
    local Config = self._config
    if Config.Style == "Info" then
        if Index ~= 1 then return false end
        return self:_requestClose("Button", Config.Callback)
    elseif Config.Style == "Confirm" then
        if Index ~= 1 and Index ~= 2 then return false end
        return self:_requestClose("Button", Config.Callback, Index == 2)
    elseif Config.Style == "Input" or Config.Style == "Options" then
        if Index == 1 then return self:_requestClose("Button", nil) end
        if Index == 2 then return self:Submit() end
        return false
    elseif Config.Style == "Custom" then
        local Button = Config.Buttons[Index]
        if not Button or Button.Disabled then return false end
        if Button.CloseOnClick then
            return self:_requestClose("Button", Button.Callback)
        end
        self._busy = true
        if Button.Callback then
            InvokeProtected("Button Callback", Button.Callback)
        end
        self._busy = false
        return true
    else
        return false
    end
end

function Dialog._handleEscape(self: DialogObject): boolean
    if TopDialog() ~= self then return false end
    return self:_requestDismiss("Escape")
end

function Dialog._requestDismiss(self: DialogObject, Reason: CloseReason): boolean
    if self._state ~= "Visible" or self._busy or (self._visuals and TopDialog() ~= self) then return false end
    if Reason == "CloseButton" and not self._config.ShowCloseButton then return false end
    if Reason == "Backdrop" and not self._config.CloseOnBackdrop then return false end
    if Reason == "Escape" and not self._config.CloseOnEscape then return false end
    return self:_requestClose(Reason, nil)
end


-- Lifecycle disposal

function Dialog._dispose(
    self: DialogObject,
    Reason: CloseReason,
    DestroyRoot: boolean
)
    if self._destroyed then
        return
    end

    self._destroyed = true
    self._busy = false
    self._state = "Destroyed"
    self._validationVersion += 1
    self._validating = false
    self._closeReason = Reason
    self:_stopAnimation()

    for _, Connection in ipairs(self._connections) do
        Connection:Disconnect()
    end

    table.clear(self._connections)
    if DestroyRoot then self:_releaseInputFocus() end

    local Previous = self._previousSelection
    self._previousSelection = nil
    local Index = table.find(MountedDialogs, self)
    local WasTop = Index ~= nil and Index == #MountedDialogs
    if Index then
        local Next = MountedDialogs[Index + 1]
        if Next then
            local NextPrevious = Next._previousSelection
            local Root = self.Root
            if not NextPrevious or (Root and NextPrevious:IsDescendantOf(Root)) then
                Next._previousSelection = Previous
            end
        end
        table.remove(MountedDialogs, Index)
    end
    local Root = self.Root
    local Layer = self._layer
    self.Root = nil
    self._layer = nil
    self._visuals = nil

    if DestroyRoot and Root then
        Root:Destroy()
    end
    if Layer then
        Layer:Destroy()
    end

    local OnDestroyed = self._onDestroyed
    local OnClose = self._config.OnClose

    -- Release callbacks before invoking them.

    self._onDestroyed = nil
    self._config.OnClose = nil
    self._config.Callback = nil
    self._config.Validate = nil
    self._config.OnChanged = nil

    for _, Button in ipairs(self._config.Buttons) do
        Button.Callback = nil
    end

    -- Internal ownership cleanup runs first.

    if OnDestroyed then
        InvokeProtected("OnDestroyed", OnDestroyed)
    end

    -- Restore focus only when the topmost modal is removed, and never
    -- restore a selection outside a still-active modal.
    local Top = TopDialog()
    if WasTop and Previous and Previous.Parent and Previous:IsDescendantOf(game)
        and (not Top or (Top.Root and Previous:IsDescendantOf(Top.Root))) then
        pcall(function() GuiService.SelectedObject = Previous end)
    end

    -- User callback runs after internal cleanup.

    if OnClose then
        InvokeProtected("OnClose", OnClose, Reason)
    end
end

function Dialog.Dismiss(
    self: DialogObject
): boolean
    if self._destroyed or self:IsDismissing() then
        return false
    end

    return self:_requestClose("Programmatic", nil)
end

function Dialog.Destroy(
    self: DialogObject
)
    self:_dispose("Destroyed", true)
end

return Dialog
