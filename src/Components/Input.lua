
--!strict
-- AstralFlow UI | Components/Input.lua

local BaseComponent = require(script.Parent.BaseComponent)

local UI = require(
    script.Parent.Parent.Utilities.Instance
)

local Icons = require(
    script.Parent.Parent.Utilities.Icons
)

local Theme = require(
    script.Parent.Parent.Core.Theme
)

local TextEntry = require(script.Parent.Parent.Utilities.TextEntry)
local Dialog = require(script.Parent.Parent.Overlays.Dialog)

local Input = {}

export type CallbackMode =
    "Submit" | "FocusLost" | "Changed"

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

export type InputObject = BaseComponent.ComponentObject & {
    Description: string?,
    Icon: string?,

    GetValue: (InputObject) -> string,
    SetValue: (InputObject, string, boolean?) -> boolean,
    Clear: (InputObject, boolean?) -> boolean,

    Submit: (InputObject) -> boolean,

    Focus: (InputObject) -> boolean,
    ReleaseFocus: (InputObject) -> (),
    IsFocused: (InputObject) -> boolean,

    SetPlaceholder: (InputObject, string) -> (),
    SetMaxLength: (InputObject, number?) -> (),

    SetName: (InputObject, string) -> (),
    SetDescription: (InputObject, string?) -> (),
    SetIcon: (InputObject, string?) -> (),
    SetCallback: (InputObject, ((string) -> ())?) -> (),
}

-- Validation utilities

local function ValidateMaxLength(MaxLength: number?)
    assert(
        MaxLength == nil
            or (
                type(MaxLength) == "number"
                and MaxLength >= 1
                and MaxLength < math.huge
                and MaxLength % 1 == 0
            ),
        "[AstralFlow] MaxLength must be a positive integer"
    )
end

local function ValidateSilent(Silent: boolean?)
    assert(
        Silent == nil or type(Silent) == "boolean",
        "[AstralFlow] Silent must be a boolean"
    )
end

local function NormalizeText(
    Text: string,
    MaxLength: number?
): string

    -- Input is single-line.

    Text = string.gsub(Text, "[\r\n]", "")

    if MaxLength then
        local Length = utf8.len(Text)

        if Length and Length > MaxLength then
            local Boundary = utf8.offset(
                Text,
                MaxLength + 1
            )

            if Boundary then
                Text = string.sub(
                    Text,
                    1,
                    Boundary - 1
                )
            end
        end
    end

    return Text
end

local function IsValidValue(
    Text: string,
    Numeric: boolean,
    AllowEmpty: boolean
): boolean

    if utf8.len(Text) == nil then
        return false
    end

    if Text == "" then
        return AllowEmpty
    end

    if not Numeric then
        return true
    end

    local Number = tonumber(Text)

    return Number ~= nil
        and Number == Number
        and math.abs(Number) < math.huge
end

function Input.new(
    Config: Config,
    Parent: Instance,
    Palette: Theme.Palette
): InputObject

    -- Configuration validation

    assert(
        type(Config) == "table"
            and type(Config.Name) == "string"
            and #Config.Name > 0,
        "[AstralFlow] Input requires a valid name"
    )

    assert(
        Config.Description == nil
            or type(Config.Description) == "string",
        "[AstralFlow] Description must be a string"
    )

    assert(
        Config.Icon == nil
            or type(Config.Icon) == "string",
        "[AstralFlow] Icon must be a string"
    )

    assert(
        Config.Default == nil
            or type(Config.Default) == "string",
        "[AstralFlow] Default must be a string"
    )

    assert(
        Config.Placeholder == nil
            or type(Config.Placeholder) == "string",
        "[AstralFlow] Placeholder must be a string"
    )

    assert(
        Config.Callback == nil
            or type(Config.Callback) == "function",
        "[AstralFlow] Callback must be a function"
    )

    for _, Key in {
        "Numeric",
        "AllowEmpty",
        "ClearOnSubmit",
        "Enabled",
        "Visible",
    } do
        local Property = (Config :: any)[Key]

        assert(
            Property == nil
                or type(Property) == "boolean",
            "[AstralFlow] " .. Key .. " must be a boolean"
        )
    end

    ValidateMaxLength(Config.MaxLength)

    local Mode: CallbackMode =
        Config.CallbackMode or "Submit"

    assert(
        Mode == "Submit"
            or Mode == "FocusLost"
            or Mode == "Changed",
        "[AstralFlow] Invalid Input callback mode"
    )

    local Numeric = Config.Numeric == true
    local AllowEmpty = Config.AllowEmpty ~= false
    local ClearOnSubmit = Config.ClearOnSubmit == true

    assert(
        not (Mode == "Changed" and ClearOnSubmit),
        "[AstralFlow] ClearOnSubmit cannot be used with Changed mode"
    )

    -- Private state

    local MaxLength = Config.MaxLength
    local Callback = Config.Callback

    local Value = NormalizeText(
        Config.Default or "",
        MaxLength
    )

    assert(
        utf8.len(Value) ~= nil,
        "[AstralFlow] Default must contain valid UTF-8"
    )

    assert(
        Value == ""
            or IsValidValue(Value, Numeric, AllowEmpty),
        "[AstralFlow] Invalid Input default value"
    )

    local Focused = false
    local Hovered = false
    local Invalid = false

    local WritingText = false
    local Submitting = false

    -- Root

    local Root = UI.Create("Frame", {
        Name = Config.Name .. "Input",

        Size = UDim2.new(1, 0, 0, 76),

        BackgroundColor3 = Palette.Input,
        BorderSizePixel = 0,

        ClipsDescendants = true,
    }, Parent) :: Frame

    UI.Corner(Root, 7)

    local Stroke = UI.Stroke(
        Root,
        Palette.Border,
        1,
        0.2
    )

    -- Icon

    local Icon = UI.Create("ImageLabel", {
        Name = "Icon",

        Position = UDim2.fromOffset(12, 12),
        Size = UDim2.fromOffset(18, 18),

        BackgroundTransparency = 1,

        ImageColor3 = Palette.Accent,
        ScaleType = Enum.ScaleType.Fit,

        Visible = false,
        Active = false,
    }, Root) :: ImageLabel

    -- Text container

    local TextContainer = UI.Create("Frame", {
        Name = "TextContainer",

        Position = UDim2.fromOffset(12, 10),
        Size = UDim2.new(1, -24, 0, 36),

        BackgroundTransparency = 1,
        BorderSizePixel = 0,
    }, Root) :: Frame

    local Title = UI.Create("TextLabel", {
        Name = "Title",

        Size = UDim2.new(1, 0, 0, 18),

        BackgroundTransparency = 1,

        Text = Config.Name,
        TextColor3 = Palette.Text,
        TextSize = 13,

        Font = Enum.Font.GothamMedium,

        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, TextContainer) :: TextLabel

    local Description = UI.Create("TextLabel", {
        Name = "Description",

        Position = UDim2.fromOffset(0, 19),
        Size = UDim2.new(1, 0, 0, 16),

        BackgroundTransparency = 1,

        Text = Config.Description or "",
        TextColor3 = Palette.Muted,
        TextSize = 11,

        Font = Enum.Font.Gotham,

        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,

        Visible = false,
    }, TextContainer) :: TextLabel

    -- Input field

    local Field = UI.Create("Frame", {
        Name = "Field",

        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 12, 1, -10),
        Size = UDim2.new(1, -24, 0, 32),

        BackgroundColor3 = Palette.Background,
        BorderSizePixel = 0,
    }, Root) :: Frame

    UI.Corner(Field, 5)

    local FieldStroke = UI.Stroke(
        Field,
        Palette.Border,
        1,
        0
    )

    local TextBox = UI.Create("TextBox", {
        Name = "TextBox",

        Position = UDim2.fromOffset(10, 0),
        Size = UDim2.new(1, -20, 1, 0),

        BackgroundTransparency = 1,
        BorderSizePixel = 0,

        Text = Value,
        TextColor3 = Palette.Text,

        PlaceholderText = Config.Placeholder or "",
        PlaceholderColor3 = Palette.Muted,

        TextSize = 12,
        Font = Enum.Font.Gotham,

        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,

        ClearTextOnFocus = false,
        MultiLine = false,
        TextEditable = true,

        ClipsDescendants = true,
    }, Field) :: TextBox

    -- Base component

    local Object = BaseComponent.new(
        Config,
        "Input",
        Root,
        Palette
    ) :: any

    Object.Description = Config.Description
    Object.Icon = Config.Icon

    -- Layout management

    local CompactHost = UI.CompactHost(Parent)
    local function UpdateLayout()
        local Compact = CompactHost ~= nil and CompactHost:GetAttribute("AstralFlowCompact") == true
        if Object:IsDestroyed() then return end

        local HasDescription =
            Object.Description ~= nil
            and Object.Description ~= ""

        local TextOffset = if Icon.Visible
            then 38
            else 12

        Root.Size = UDim2.new(
            1, 0, 0,
            (if HasDescription then 92 else 76) + (if Compact then 12 else 0)
        )

        TextContainer.Position =
            UDim2.fromOffset(TextOffset, 10)

        TextContainer.Size = UDim2.new(
            1, -TextOffset - 12,
            0, 36
        )

        Field.Size = UDim2.new(1, -24, 0, if Compact then 44 else 32)
        Description.Visible = HasDescription
    end

    -- Appearance management

    local function UpdateColors()
        if Object:IsDestroyed() then return end

        local Colors = Object:GetPalette()
        local Enabled = Object:IsEnabled()

        Root.BackgroundColor3 =
            if Enabled and (Hovered or Focused)
            then Colors.Hover
            else Colors.Input

        Stroke.Color =
            if Enabled and Focused
            then Colors.Accent:Lerp(Colors.Border, 0.45)
            else Colors.Border

        Title.TextColor3 =
            if Enabled then Colors.Text else Colors.Muted

        Description.TextColor3 = Colors.Muted

        Description.TextTransparency =
            if Enabled then 0 else 0.35

        Icon.ImageColor3 =
            if Enabled then Colors.Accent else Colors.Muted

        Field.BackgroundColor3 =
            if Enabled
            then Colors.Background
            else Colors.Input

        FieldStroke.Color =
            if not Enabled then Colors.Border
            elseif Invalid then Colors.Error
            elseif Focused then Colors.Accent
            else Colors.Border

        TextBox.TextColor3 =
            if Enabled then Colors.Text else Colors.Muted

        TextBox.PlaceholderColor3 = Colors.Muted
    end

    -- Safe text synchronization

    local function WriteText(Text: string)
        if TextBox.Text == Text then return end

        WritingText = true
        TextBox.Text = Text
        WritingText = false
    end

    local function IsEffectivelyVisible(): boolean
        local Current: Instance? = Root

        while Current do
            if Current:IsA("GuiObject")
                and not Current.Visible
            then
                return false
            end

            if Current:IsA("ScreenGui")
                and not Current.Enabled
            then
                return false
            end

            Current = Current.Parent
        end

        return Root:IsDescendantOf(game)
    end

    -- Value management

    function Object:GetValue(): string
        return Value
    end

    function Object:SetValue(
        NewValue: string,
        Silent: boolean?
    ): boolean

        if self:IsDestroyed() then
            return false
        end

        assert(
            type(NewValue) == "string",
            "[AstralFlow] Input value must be a string"
        )

        ValidateSilent(Silent)

        NewValue = NormalizeText(
            NewValue,
            MaxLength
        )

        assert(
            utf8.len(NewValue) ~= nil,
            "[AstralFlow] Input value must contain valid UTF-8"
        )

        if NewValue ~= ""
            and not IsValidValue(
                NewValue,
                Numeric,
                AllowEmpty
            )
        then
            return false
        end

        local Changed = Value ~= NewValue

        Value = NewValue
        Invalid = false

        WriteText(Value)
        UpdateColors()

        if Changed
            and not Silent
            and IsValidValue(
                Value,
                Numeric,
                AllowEmpty
            )
        then
            self:_invokeCallback(Callback, Value)
        end

        return Changed
    end

    function Object:Clear(
        Silent: boolean?
    ): boolean

        return self:SetValue("", Silent)
    end

    -- Submission

    function Object:Submit(): boolean
        if not self:IsEnabled()
            or Submitting
        then
            return false
        end

        local SubmittedValue = NormalizeText(
            TextBox.Text,
            MaxLength
        )

        if not IsValidValue(
            SubmittedValue,
            Numeric,
            AllowEmpty
        ) then
            Invalid = true

            UpdateColors()

            return false
        end

        self:SetValue(SubmittedValue, true)

        Submitting = true

        local Success = self:_invokeCallback(
            Callback,
            SubmittedValue
        )

        Submitting = false

        if Success
            and ClearOnSubmit
            and not self:IsDestroyed()
            and Value == SubmittedValue
        then
            self:Clear(true)
        end

        return Success
    end

    local function CanEdit(): boolean
        return not Object:IsDestroyed() and Object:IsEnabled()
            and IsEffectivelyVisible() and not Dialog._hasMountedModal()
    end

    -- Focus management

    function Object:Focus(): boolean
        if not CanEdit() then return false end
        TextBox:CaptureFocus()

        return true
    end

    function Object:ReleaseFocus()
        if self:IsDestroyed() then return end

        TextBox:ReleaseFocus()
    end

    function Object:IsFocused(): boolean
        return not self:IsDestroyed()
            and TextBox:IsFocused()
    end

    local function CancelFocus()
        Focused = false
        Invalid = false

        -- Restore the accepted value before
        -- releasing the TextBox.

        WriteText(Value)

        if TextBox:IsFocused() then
            TextBox:ReleaseFocus()
        end

        UpdateColors()
    end

    -- Dynamic configuration

    function Object:SetPlaceholder(
        Placeholder: string
    )
        if self:IsDestroyed() then return end

        assert(
            type(Placeholder) == "string",
            "[AstralFlow] Placeholder must be a string"
        )

        TextBox.PlaceholderText = Placeholder
    end

    function Object:SetMaxLength(
        NewMaxLength: number?
    )
        if self:IsDestroyed() then return end

        ValidateMaxLength(NewMaxLength)

        local Normalized = NormalizeText(
            Value,
            NewMaxLength
        )

        assert(
            Normalized == ""
                or IsValidValue(
                    Normalized,
                    Numeric,
                    AllowEmpty
                ),
            "[AstralFlow] MaxLength would invalidate the current value"
        )

        MaxLength = NewMaxLength

        self:SetValue(Normalized, true)
    end

    function Object:SetName(Name: string)
        if self:IsDestroyed() then return end

        assert(
            type(Name) == "string" and #Name > 0,
            "[AstralFlow] Invalid input name"
        )

        self.Name = Name

        Root.Name = Name .. "Input"
        Title.Text = Name
    end

    function Object:SetDescription(
        NewDescription: string?
    )
        if self:IsDestroyed() then return end

        assert(
            NewDescription == nil
                or type(NewDescription) == "string",
            "[AstralFlow] Description must be a string"
        )

        self.Description = NewDescription

        Description.Text = NewDescription or ""

        UpdateLayout()
    end

    function Object:SetIcon(NewIcon: string?)
        if self:IsDestroyed() then return end

        assert(
            NewIcon == nil
                or type(NewIcon) == "string",
            "[AstralFlow] Icon must be a string"
        )

        self.Icon = NewIcon

        local Data = Icons.Get(NewIcon)

        Icon.Image =
            if Data then Data.Image else ""

        Icon.ImageRectSize =
            if Data then Data.ImageRectSize else Vector2.zero

        Icon.ImageRectOffset =
            if Data then Data.ImageRectOffset else Vector2.zero

        Icon.Visible = Data ~= nil

        UpdateLayout()
    end

    function Object:SetCallback(
        NewCallback: ((string) -> ())?
    )
        if self:IsDestroyed() then return end

        assert(
            NewCallback == nil
                or type(NewCallback) == "function",
            "[AstralFlow] Callback must be a function"
        )

        Callback = NewCallback
    end

    -- Theme integration

    Object:_setThemeHandler(function()
        UpdateColors()
    end)

    -- Enabled state integration

    Object:_setEnabledHandler(function(Enabled: boolean)
        TextBox.TextEditable = Enabled
        TextBox.Interactable = Enabled

        if not Enabled then
            Hovered = false

            CancelFocus()
        end

        UpdateColors()
    end)

    -- Visibility integration

    local BaseSetVisible = Object.SetVisible

    function Object:SetVisible(Visible: boolean)
        if self:IsDestroyed() then return end

        assert(
            type(Visible) == "boolean",
            "[AstralFlow] Visible must be a boolean"
        )

        if not Visible then
            CancelFocus()
        end

        BaseSetVisible(self, Visible)
    end

    -- Hover feedback

    Object:_trackConnection(
        Root.MouseEnter:Connect(function()
            if not Object:IsEnabled() then return end

            Hovered = true

            UpdateColors()
        end)
    )

    Object:_trackConnection(
        Root.MouseLeave:Connect(function()
            Hovered = false

            UpdateColors()
        end)
    )

    -- Focus gained

    Object:_trackConnection(
        TextBox.Focused:Connect(function()
            if not TextBox:IsFocused() then return end
            if not CanEdit() then
                CancelFocus()

                return
            end

            Focused = true
            Invalid = false

            UpdateColors()
        end)
    )

    -- Text changed

    Object:_trackConnection(
        TextBox:GetPropertyChangedSignal("Text"):Connect(function()
            if WritingText
                or Object:IsDestroyed()
            then
                return
            end

            if not Object:IsEnabled() then
                WriteText(Value)

                return
            end

            local Text = NormalizeText(
                TextBox.Text,
                MaxLength
            )

            if TextBox.Text ~= Text then
                WriteText(Text)
            end

            Invalid = false

            if Mode == "Changed" then
                if IsValidValue(
                    Text,
                    Numeric,
                    AllowEmpty
                ) then
                    Object:SetValue(Text)
                end
            end

            UpdateColors()
        end)
    )

    -- Focus lost

    Object:_trackConnection(
        TextBox.FocusLost:Connect(function(EnterPressed)
            local WasFocused = Focused

            Focused = false

            if Object:IsDestroyed() then
                return
            end

            if not WasFocused or not CanEdit() then
                WriteText(Value)

                UpdateColors()

                return
            end

            local ShouldSubmit =
                Mode == "FocusLost"
                or (
                    Mode == "Submit"
                    and EnterPressed
                )

            if ShouldSubmit then
                Object:Submit()
            else
                -- Accept valid text without submitting.

                local Text = NormalizeText(
                    TextBox.Text,
                    MaxLength
                )

                if IsValidValue(
                    Text,
                    Numeric,
                    AllowEmpty
                ) then
                    Object:SetValue(Text, true)
                else
                    Invalid = true
                end
            end

            UpdateColors()
        end)
    )

    TextEntry.Watch(TextBox,CanEdit,CancelFocus,function(Connection)
        Object:_trackConnection(Connection)
    end)

    -- Lifecycle cleanup

    local BaseDestroy = Object._dispose

    function Object:_dispose(DestroyRoot: boolean)
        if self:IsDestroyed() then return end

        Callback = nil
        Focused = false

        if DestroyRoot and TextBox:IsFocused() then
            TextBox:ReleaseFocus()
        end

        BaseDestroy(self, DestroyRoot)
    end

    -- Initial appearance

    if CompactHost then
        Object:_trackConnection(CompactHost:GetAttributeChangedSignal("AstralFlowCompact"):Connect(function()
            if not Object:IsDestroyed() then UpdateLayout() end
        end))
    end
    Object:SetIcon(Config.Icon)
    Object:SetDescription(Config.Description)

    UpdateColors()

    return Object :: InputObject
end

return Input
