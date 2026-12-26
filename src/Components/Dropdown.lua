
--!strict
-- AstralFlow UI | Components/Dropdown.lua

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

local Dropdown = {}

local OPTION_HEIGHT = 30
local OPTION_GAP = 4
local SEARCH_HEIGHT = 36

export type Value = string | {string} | nil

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

export type DropdownObject = BaseComponent.ComponentObject & {
    Description: string?,
    Icon: string?,

    GetValue: (DropdownObject) -> Value,
    SetValue: (DropdownObject, Value, boolean?) -> boolean,

    Clear: (DropdownObject, boolean?) -> boolean,
    SelectAll: (DropdownObject, boolean?) -> boolean,

    GetOptions: (DropdownObject) -> {string},
    SetOptions: (DropdownObject, {string}, boolean?) -> boolean,

    AddOption: (DropdownObject, string) -> boolean,
    RemoveOption: (DropdownObject, string, boolean?) -> boolean,
    HasOption: (DropdownObject, string) -> boolean,

    Open: (DropdownObject) -> boolean,
    Close: (DropdownObject) -> boolean,
    Toggle: (DropdownObject) -> boolean,
    IsOpen: (DropdownObject) -> boolean,

    SetSearch: (DropdownObject, string) -> (),
    SetPlaceholder: (DropdownObject, string) -> (),

    SetName: (DropdownObject, string) -> (),
    SetDescription: (DropdownObject, string?) -> (),
    SetIcon: (DropdownObject, string?) -> (),
    SetCallback: (DropdownObject, ((Value) -> ())?) -> (),
}

type OptionRow = {
    Button: TextButton,
    Label: TextLabel,
    Check: TextLabel,

    Option: string,
    Hovered: boolean,
}

-- Validation utilities

local function ValidateSilent(Silent: boolean?)
    assert(
        Silent == nil or type(Silent) == "boolean",
        "[AstralFlow] Silent must be a boolean"
    )
end

local function NormalizeOptions(
    Options: {string}
): {string}

    assert(
        type(Options) == "table",
        "[AstralFlow] Options must be an array"
    )

    local Result: {string} = {}
    local Seen: {[string]: boolean} = {}

    local Count = 0

    for Key, Option in pairs(Options) do
        assert(
            type(Key) == "number"
                and Key >= 1
                and Key % 1 == 0
                and Key <= #Options,
            "[AstralFlow] Options must be a dense array"
        )

        assert(
            type(Option) == "string"
                and #Option > 0,
            "[AstralFlow] Options must be non-empty strings"
        )

        Count += 1
    end

    assert(
        Count == #Options,
        "[AstralFlow] Options must be a dense array"
    )

    for _, Option in ipairs(Options) do
        if not Seen[Option] then
            Seen[Option] = true

            table.insert(Result, Option)
        end
    end

    return Result
end

local function NormalizeSelection(
    NewValue: Value,
    Options: {string},
    Multi: boolean
): {string}?

    if NewValue == nil then
        return {}
    end

    if not Multi then
        assert(
            type(NewValue) == "string",
            "[AstralFlow] Single Dropdown requires a string or nil"
        )

        if not table.find(Options, NewValue) then
            return nil
        end

        return {NewValue}
    end

    assert(
        type(NewValue) == "table",
        "[AstralFlow] Multi Dropdown requires an array or nil"
    )

    local Requested = NormalizeOptions(NewValue)

    for _, Option in Requested do
        if not table.find(Options, Option) then
            return nil
        end
    end

    -- Store selections in option order.

    local Result: {string} = {}

    for _, Option in Options do
        if table.find(Requested, Option) then
            table.insert(Result, Option)
        end
    end

    return Result
end

local function ArraysEqual(
    A: {string},
    B: {string}
): boolean

    if #A ~= #B then
        return false
    end

    for Index, Item in A do
        if B[Index] ~= Item then
            return false
        end
    end

    return true
end

local function ApplyIcon(
    Image: ImageLabel,
    Name: string?
)
    local Data = Icons.Get(Name)

    Image.Image =
        if Data then Data.Image else ""

    Image.ImageRectSize =
        if Data then Data.ImageRectSize else Vector2.zero

    Image.ImageRectOffset =
        if Data then Data.ImageRectOffset else Vector2.zero

    Image.Visible = Data ~= nil
end

function Dropdown.new(
    Config: Config,
    Parent: Instance,
    Palette: Theme.Palette
): DropdownObject

    -- Configuration validation

    assert(
        type(Config) == "table"
            and type(Config.Name) == "string"
            and #Config.Name > 0,
        "[AstralFlow] Dropdown requires a valid name"
    )

    for _, Key in {
        "Description",
        "Icon",
        "Placeholder",
    } do
        local Property = (Config :: any)[Key]

        assert(
            Property == nil
                or type(Property) == "string",
            "[AstralFlow] " .. Key .. " must be a string"
        )
    end

    for _, Key in {
        "Multi",
        "Searchable",
        "CloseOnSelect",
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

    assert(
        Config.Callback == nil
            or type(Config.Callback) == "function",
        "[AstralFlow] Callback must be a function"
    )

    local MaxVisibleOptions =
        Config.MaxVisibleOptions or 5

    assert(
        type(MaxVisibleOptions) == "number"
            and MaxVisibleOptions >= 1
            and MaxVisibleOptions <= 20
            and MaxVisibleOptions % 1 == 0,
        "[AstralFlow] MaxVisibleOptions must be an integer from 1 to 20"
    )

    -- Private state

    local Multi = Config.Multi == true
    local Searchable = Config.Searchable == true

    local CloseOnSelect =
        if Config.CloseOnSelect ~= nil
        then Config.CloseOnSelect
        else not Multi

    local Options = NormalizeOptions(
        if Config.Options == nil
        then {}
        else Config.Options
    )

    local InitialSelection = NormalizeSelection(
        Config.Default,
        Options,
        Multi
    )

    assert(
        InitialSelection ~= nil,
        "[AstralFlow] Default contains an unknown option"
    )

    local Selected: {string} = InitialSelection

    local Callback = Config.Callback

    local Placeholder =
        Config.Placeholder or "Select an option..."

    local Opened = false
    local Hovered = false
    local Query = ""

    local Rows: {OptionRow} = {}
    local RowConnections: {RBXScriptConnection} = {}

    -- Root

    local Root = UI.Create("Frame", {
        Name = Config.Name .. "Dropdown",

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

    -- Header icon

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

    -- Selection field

    local Field = UI.Create("TextButton", {
        Name = "Field",

        Position = UDim2.fromOffset(12, 34),
        Size = UDim2.new(1, -24, 0, 32),

        BackgroundColor3 = Palette.Background,
        BorderSizePixel = 0,

        Text = "",
        AutoButtonColor = false,

        Selectable = true,
    }, Root) :: TextButton

    UI.Corner(Field, 5)

    local FieldStroke = UI.Stroke(
        Field,
        Palette.Border,
        1,
        0
    )

    local ValueLabel = UI.Create("TextLabel", {
        Name = "ValueLabel",

        Position = UDim2.fromOffset(10, 0),
        Size = UDim2.new(1, -40, 1, 0),

        BackgroundTransparency = 1,

        Text = Placeholder,
        TextColor3 = Palette.Muted,
        TextSize = 12,

        Font = Enum.Font.Gotham,

        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, Field) :: TextLabel

    local Arrow = UI.Create("ImageLabel", {
        Name = "Arrow",

        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(16, 16),

        BackgroundTransparency = 1,

        ImageColor3 = Palette.Muted,
        ScaleType = Enum.ScaleType.Fit,

        Active = false,
    }, Field) :: ImageLabel

    ApplyIcon(Arrow, "chevron-down")

    -- Expandable panel

    local Panel = UI.Create("Frame", {
        Name = "Panel",

        Position = UDim2.fromOffset(12, 72),
        Size = UDim2.new(1, -24, 0, 0),

        BackgroundColor3 = Palette.Background,
        BorderSizePixel = 0,

        ClipsDescendants = true,
        Visible = false,
    }, Root) :: Frame

    UI.Corner(Panel, 5)

    local PanelStroke = UI.Stroke(
        Panel,
        Palette.Border,
        1,
        0
    )

    -- Search field

    local SearchBox = UI.Create("TextBox", {
        Name = "SearchBox",

        Position = UDim2.fromOffset(6, 6),
        Size = UDim2.new(1, -12, 0, 28),

        BackgroundColor3 = Palette.Input,
        BorderSizePixel = 0,

        Text = "",
        PlaceholderText = "Search options...",

        TextColor3 = Palette.Text,
        PlaceholderColor3 = Palette.Muted,

        TextSize = 12,
        Font = Enum.Font.Gotham,

        TextXAlignment = Enum.TextXAlignment.Left,

        ClearTextOnFocus = false,
        MultiLine = false,

        Visible = Searchable,
    }, Panel) :: TextBox

    UI.Corner(SearchBox, 4)
    UI.Padding(SearchBox, 8, 8, 0, 0)

    -- Scrollable options list

    local List = UI.Create("ScrollingFrame", {
        Name = "OptionsList",

        Position = UDim2.fromOffset(
            6,
            if Searchable then 42 else 6
        ),

        Size = UDim2.new(1, -12, 0, 0),

        BackgroundTransparency = 1,
        BorderSizePixel = 0,

        CanvasSize = UDim2.fromOffset(0, 0),

        AutomaticCanvasSize = Enum.AutomaticSize.Y,

        ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = Palette.Accent,

        VerticalScrollBarInset =
            Enum.ScrollBarInset.ScrollBar,

        ClipsDescendants = true,
    }, Panel) :: ScrollingFrame

    UI.List(List, {
        Padding = UDim.new(0, OPTION_GAP),
        SortOrder = Enum.SortOrder.LayoutOrder,
    })

    local EmptyLabel = UI.Create("TextLabel", {
        Name = "EmptyLabel",

        Size = UDim2.new(1, 0, 0, OPTION_HEIGHT),

        BackgroundTransparency = 1,

        Text = "No options available",
        TextColor3 = Palette.Muted,
        TextSize = 12,

        Font = Enum.Font.Gotham,

        Visible = false,
    }, List) :: TextLabel

    -- Multi-selection controls

    local Footer = UI.Create("Frame", {
        Name = "Footer",

        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 6, 1, -6),
        Size = UDim2.new(1, -12, 0, 26),

        BackgroundTransparency = 1,

        Visible = Multi,
    }, Panel) :: Frame

    local SelectAllButton = UI.Create("TextButton", {
        Name = "SelectAll",

        Size = UDim2.new(0.5, -2, 1, 0),

        BackgroundColor3 = Palette.Input,
        BorderSizePixel = 0,

        Text = "Select all",
        TextColor3 = Palette.Accent,
        TextSize = 11,

        Font = Enum.Font.GothamMedium,
        AutoButtonColor = false,
    }, Footer) :: TextButton

    UI.Corner(SelectAllButton, 4)

    local ClearButton = UI.Create("TextButton", {
        Name = "Clear",

        Position = UDim2.new(0.5, 2, 0, 0),
        Size = UDim2.new(0.5, -2, 1, 0),

        BackgroundColor3 = Palette.Input,
        BorderSizePixel = 0,

        Text = "Clear",
        TextColor3 = Palette.Muted,
        TextSize = 11,

        Font = Enum.Font.GothamMedium,
        AutoButtonColor = false,
    }, Footer) :: TextButton

    UI.Corner(ClearButton, 4)

    -- Base component

    local Object = BaseComponent.new(
        Config,
        "Dropdown",
        Root,
        Palette
    ) :: any

    Object.Description = Config.Description
    Object.Icon = Config.Icon

    -- Selection helpers

    local function IsSelected(Option: string): boolean
        return table.find(Selected, Option) ~= nil
    end

    local function GetPublicValue(): Value
        if Multi then
            return table.clone(Selected)
        end

        return Selected[1]
    end

    local function UpdateSelectionText()
        if Object:IsDestroyed() then return end

        if #Selected == 0 then
            ValueLabel.Text = Placeholder

        elseif #Selected == 1 then
            ValueLabel.Text = Selected[1]

        else
            ValueLabel.Text =
                tostring(#Selected) .. " selected"
        end
    end

    -- Appearance

    local function UpdateRow(
        Row: OptionRow
    )
        local Colors = Object:GetPalette()

        local Chosen = IsSelected(Row.Option)
        local Enabled = Object:IsEnabled()

        Row.Button.BackgroundColor3 =
            if Chosen then
                Colors.Input:Lerp(Colors.Accent, 0.16)
            elseif Row.Hovered and Enabled then
                Colors.Hover
            else
                Colors.Background

        Row.Label.TextColor3 =
            if not Enabled then Colors.Muted
            elseif Chosen then Colors.Accent
            else Colors.Text

        Row.Check.TextColor3 = Colors.Accent
        Row.Check.Visible = Chosen

        Row.Button.Interactable = Enabled
        Row.Button.Selectable = Enabled
    end

    local function UpdateColors()
        if Object:IsDestroyed() then return end

        local Colors = Object:GetPalette()
        local Enabled = Object:IsEnabled()

        Root.BackgroundColor3 =
            if Enabled and (Hovered or Opened)
            then Colors.Hover
            else Colors.Input

        Stroke.Color = Colors.Border

        Title.TextColor3 =
            if Enabled then Colors.Text else Colors.Muted

        Description.TextColor3 = Colors.Muted

        Description.TextTransparency =
            if Enabled then 0 else 0.35

        Icon.ImageColor3 =
            if Enabled then Colors.Accent else Colors.Muted

        Field.BackgroundColor3 = Colors.Background

        FieldStroke.Color =
            if Enabled and Opened
            then Colors.Accent
            else Colors.Border

        ValueLabel.TextColor3 =
            if Enabled and #Selected > 0
            then Colors.Text
            else Colors.Muted

        Arrow.ImageColor3 =
            if Enabled and Opened
            then Colors.Accent
            else Colors.Muted

        Panel.BackgroundColor3 = Colors.Background
        PanelStroke.Color = Colors.Border

        SearchBox.BackgroundColor3 = Colors.Input
        SearchBox.TextColor3 = Colors.Text
        SearchBox.PlaceholderColor3 = Colors.Muted

        List.ScrollBarImageColor3 = Colors.Accent

        EmptyLabel.TextColor3 = Colors.Muted

        SelectAllButton.BackgroundColor3 = Colors.Input
        SelectAllButton.TextColor3 = Colors.Accent

        ClearButton.BackgroundColor3 = Colors.Input
        ClearButton.TextColor3 = Colors.Muted

        for _, Row in Rows do
            UpdateRow(Row)
        end
    end

    -- Layout management

    local CompactHost = UI.CompactHost(Parent)
    local function UpdateLayout()
        local Compact = CompactHost ~= nil and CompactHost:GetAttribute("AstralFlowCompact") == true
        if Object:IsDestroyed() then return end

        local HasDescription =
            Object.Description ~= nil
            and Object.Description ~= ""

        local BaseHeight =
            (if HasDescription then 92 else 76) + (if Compact then 12 else 0)

        local TextOffset =
            if Icon.Visible then 38 else 12

        TextContainer.Position =
            UDim2.fromOffset(TextOffset, 10)

        TextContainer.Size =
            UDim2.new(1, -TextOffset - 12, 0, 36)

        Description.Visible = HasDescription

        local FieldHeight = if Compact then 44 else 32
        local OptionHeight = if Compact then 44 else OPTION_HEIGHT
        local SearchHeight = if Compact then 52 else SEARCH_HEIGHT
        local FooterHeight = if Compact then 44 else 26
        Field.Size = UDim2.new(1, -24, 0, FieldHeight)
        Field.Position = UDim2.fromOffset(12, BaseHeight - FieldHeight - 10)
        SearchBox.Size = UDim2.new(1, -12, 0, if Compact then 44 else 28)
        List.Position = UDim2.fromOffset(6, if Searchable then 6 + SearchHeight else 6)
        Footer.Size = UDim2.new(1, -12, 0, FooterHeight)
        EmptyLabel.Size = UDim2.new(1, 0, 0, OptionHeight)
        for _, Row in Rows do
            Row.Button.Size = UDim2.new(1, 0, 0, OptionHeight)
        end

        Panel.Position = UDim2.fromOffset(
            12,
            BaseHeight - 4
        )

        local VisibleCount = 0

        for _, Row in Rows do
            if Row.Button.Visible then
                VisibleCount += 1
            end
        end

        EmptyLabel.Visible = VisibleCount == 0

        EmptyLabel.Text =
            if #Options == 0
            then "No options available"
            else "No matching options"

        local DisplayCount = math.clamp(
            VisibleCount,
            1,
            MaxVisibleOptions
        )

        local ListHeight =
            DisplayCount * OptionHeight
            + (DisplayCount - 1) * OPTION_GAP

        List.Size = UDim2.new(
            1, -12,
            0, ListHeight
        )

        List.ScrollingEnabled =
            VisibleCount > MaxVisibleOptions

        local PanelHeight =
            12 + ListHeight
            + (if Searchable then SearchHeight else 0)
            + (if Multi then FooterHeight + 6 else 0)

        Panel.Size = UDim2.new(
            1, -24,
            0, PanelHeight
        )

        Panel.Visible = Opened

        Root.Size = UDim2.new(
            1, 0, 0,
            BaseHeight
                + (if Opened then PanelHeight + 6 else 0)
        )

        Arrow.Rotation = if Opened then 180 else 0
    end

    -- Search management

    local function ApplySearch()
        if Object:IsDestroyed() then return end

        local LowerQuery = string.lower(Query)

        for _, Row in Rows do
            Row.Button.Visible =
                LowerQuery == ""
                or string.find(
                    string.lower(Row.Option),
                    LowerQuery,
                    1,
                    true
                ) ~= nil
        end

        List.CanvasPosition = Vector2.zero

        UpdateLayout()
    end

    -- Dynamic option lifecycle

    local function ClearRows()
        for _, Connection in RowConnections do
            Connection:Disconnect()
        end

        table.clear(RowConnections)

        for _, Row in Rows do
            Row.Button:Destroy()
        end

        table.clear(Rows)
    end

    local function TrackRowConnection(
        Connection: RBXScriptConnection
    )
        table.insert(RowConnections, Connection)
    end

    local function RebuildRows()
        if Object:IsDestroyed() then return end

        ClearRows()

        local Colors = Object:GetPalette()

        for Index, Option in Options do
            local Button = UI.Create("TextButton", {
                Name = "Option_" .. tostring(Index),

                LayoutOrder = Index,
                Size = UDim2.new(
                    1, 0,
                    0, OPTION_HEIGHT
                ),

                BackgroundColor3 = Colors.Background,
                BorderSizePixel = 0,

                Text = "",
                AutoButtonColor = false,

                Selectable = true,
            }, List) :: TextButton

            UI.Corner(Button, 4)

            local Label = UI.Create("TextLabel", {
                Name = "Label",

                Position = UDim2.fromOffset(8, 0),
                Size = UDim2.new(1, -34, 1, 0),

                BackgroundTransparency = 1,

                Text = Option,
                TextColor3 = Colors.Text,
                TextSize = 12,

                Font = Enum.Font.Gotham,

                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
            }, Button) :: TextLabel

            local Check = UI.Create("TextLabel", {
                Name = "Check",

                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -8, 0.5, 0),
                Size = UDim2.fromOffset(18, 18),

                BackgroundTransparency = 1,

                Text = "✓",
                TextColor3 = Colors.Accent,
                TextSize = 15,

                Font = Enum.Font.GothamBold,

                Visible = false,
            }, Button) :: TextLabel

            local Row: OptionRow = {
                Button = Button,
                Label = Label,
                Check = Check,

                Option = Option,
                Hovered = false,
            }

            table.insert(Rows, Row)

            TrackRowConnection(
                Button.MouseEnter:Connect(function()
                    if not Object:IsEnabled() then
                        return
                    end

                    Row.Hovered = true

                    UpdateRow(Row)
                end)
            )

            TrackRowConnection(
                Button.MouseLeave:Connect(function()
                    if Object:IsDestroyed() then
                        return
                    end

                    Row.Hovered = false

                    UpdateRow(Row)
                end)
            )

            TrackRowConnection(
                Button.Activated:Connect(function()
                    if not Object:IsEnabled()
                        or not Opened
                        or not Row.Button.Visible
                    then
                        return
                    end

                    if Multi then
                        local NewSelection =
                            table.clone(Selected)

                        local Existing =
                            table.find(NewSelection, Option)

                        if Existing then
                            table.remove(
                                NewSelection,
                                Existing
                            )
                        else
                            table.insert(
                                NewSelection,
                                Option
                            )
                        end

                        Object:SetValue(NewSelection)
                    else
                        Object:SetValue(Option)
                    end

                    if CloseOnSelect
                        and not Object:IsDestroyed()
                    then
                        Object:Close()
                    end
                end)
            )

            UpdateRow(Row)
        end

        ApplySearch()
    end

    -- Value management

    function Object:GetValue(): Value
        return GetPublicValue()
    end

    function Object:SetValue(
        NewValue: Value,
        Silent: boolean?
    ): boolean

        if self:IsDestroyed() then
            return false
        end

        ValidateSilent(Silent)

        local NewSelection = NormalizeSelection(
            NewValue,
            Options,
            Multi
        )

        if not NewSelection then
            return false
        end

        if ArraysEqual(
            Selected,
            NewSelection
        ) then
            return false
        end

        Selected = NewSelection

        UpdateSelectionText()
        UpdateColors()

        if not Silent then
            self:_invokeCallback(
                Callback,
                GetPublicValue()
            )
        end

        return true
    end

    function Object:Clear(
        Silent: boolean?
    ): boolean

        return self:SetValue(nil, Silent)
    end

    function Object:SelectAll(
        Silent: boolean?
    ): boolean

        if self:IsDestroyed()
            or not Multi
        then
            return false
        end

        return self:SetValue(
            table.clone(Options),
            Silent
        )
    end

    -- Option management

    function Object:GetOptions(): {string}
        return table.clone(Options)
    end

    function Object:HasOption(
        Option: string
    ): boolean

        return table.find(Options, Option) ~= nil
    end

    function Object:SetOptions(
        NewOptions: {string},
        Silent: boolean?
    ): boolean

        if self:IsDestroyed() then
            return false
        end

        ValidateSilent(Silent)

        local Normalized =
            NormalizeOptions(NewOptions)

        if ArraysEqual(Options, Normalized) then
            return false
        end

        local PreviousSelection =
            table.clone(Selected)

        Options = Normalized

        local NewSelection: {string} = {}

        -- Preserve selections that still exist.

        for _, Option in Options do
            if table.find(
                PreviousSelection,
                Option
            ) then
                table.insert(
                    NewSelection,
                    Option
                )
            end
        end

        Selected = NewSelection

        RebuildRows()

        UpdateSelectionText()
        UpdateColors()

        if not Silent
            and not ArraysEqual(
                PreviousSelection,
                Selected
            )
        then
            self:_invokeCallback(
                Callback,
                GetPublicValue()
            )
        end

        return true
    end

    function Object:AddOption(
        Option: string
    ): boolean

        if self:IsDestroyed() then
            return false
        end

        assert(
            type(Option) == "string"
                and #Option > 0,
            "[AstralFlow] Option must be a non-empty string"
        )

        if self:HasOption(Option) then
            return false
        end

        local NewOptions = table.clone(Options)

        table.insert(NewOptions, Option)

        return self:SetOptions(NewOptions)
    end

    function Object:RemoveOption(
        Option: string,
        Silent: boolean?
    ): boolean

        if self:IsDestroyed() then
            return false
        end

        ValidateSilent(Silent)

        local Index = table.find(
            Options,
            Option
        )

        if not Index then
            return false
        end

        local NewOptions = table.clone(Options)

        table.remove(NewOptions, Index)

        return self:SetOptions(
            NewOptions,
            Silent
        )
    end

    -- Expanded state management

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

    function Object:Open(): boolean
        if not self:IsEnabled()
            or not IsEffectivelyVisible()
            or Opened
            or Dialog._hasMountedModal()
        then
            return false
        end

        Opened = true

        UpdateLayout()
        UpdateColors()

        return true
    end

    function Object:Close(): boolean
        if self:IsDestroyed()
            or not Opened
        then
            return false
        end

        Opened = false

        if SearchBox:IsFocused() then
            SearchBox:ReleaseFocus()
        end

        Query = ""

        SearchBox.Text = ""

        ApplySearch()
        UpdateColors()

        return true
    end

    function Object:Toggle(): boolean
        if Opened then
            return self:Close()
        end

        return self:Open()
    end

    function Object:IsOpen(): boolean
        return not self:IsDestroyed()
            and Opened
    end

    function Object:SetSearch(
        NewQuery: string
    )
        if self:IsDestroyed() then return end

        assert(
            type(NewQuery) == "string",
            "[AstralFlow] Search query must be a string"
        )

        if not Searchable then
            return
        end

        Query = NewQuery

        if SearchBox.Text ~= NewQuery then
            SearchBox.Text = NewQuery
        end

        ApplySearch()
    end

    -- Dynamic configuration

    function Object:SetPlaceholder(
        NewPlaceholder: string
    )
        if self:IsDestroyed() then return end

        assert(
            type(NewPlaceholder) == "string",
            "[AstralFlow] Placeholder must be a string"
        )

        Placeholder = NewPlaceholder

        UpdateSelectionText()
    end

    function Object:SetName(Name: string)
        if self:IsDestroyed() then return end

        assert(
            type(Name) == "string"
                and #Name > 0,
            "[AstralFlow] Invalid Dropdown name"
        )

        self.Name = Name

        Root.Name = Name .. "Dropdown"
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

        Description.Text =
            NewDescription or ""

        UpdateLayout()
    end

    function Object:SetIcon(
        NewIcon: string?
    )
        if self:IsDestroyed() then return end

        assert(
            NewIcon == nil
                or type(NewIcon) == "string",
            "[AstralFlow] Icon must be a string"
        )

        self.Icon = NewIcon

        ApplyIcon(Icon, NewIcon)

        UpdateLayout()
    end

    function Object:SetCallback(
        NewCallback: ((Value) -> ())?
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

    Object:_setEnabledHandler(function(
        Enabled: boolean
    )
        Field.Interactable = Enabled
        Field.Selectable = Enabled

        SearchBox.Interactable = Enabled
        SearchBox.TextEditable = Enabled

        SelectAllButton.Interactable = Enabled
        ClearButton.Interactable = Enabled

        if not Enabled then
            Hovered = false

            Object:Close()
        end

        UpdateColors()
    end)

    -- Visibility integration

    local BaseSetVisible = Object.SetVisible

    function Object:SetVisible(
        Visible: boolean
    )
        if self:IsDestroyed() then return end

        assert(
            type(Visible) == "boolean",
            "[AstralFlow] Visible must be a boolean"
        )

        if not Visible then
            self:Close()
        end

        BaseSetVisible(self, Visible)
    end

    -- Direct and nested dropdowns share the same ancestor visibility policy.
    -- Close the actual expanded state, not just search-box focus, when a tab,
    -- section, window or ScreenGui becomes hidden.
    local function OnVisibilityChanged()
        if not Object:IsDestroyed() and Opened and not IsEffectivelyVisible() then
            Object:Close()
        end
    end
    Object:_trackConnection(Root.AncestryChanged:Connect(OnVisibilityChanged))
    local Ancestor: Instance? = Root
    while Ancestor do
        if Ancestor:IsA("GuiObject") then
            Object:_trackConnection(Ancestor:GetPropertyChangedSignal("Visible"):Connect(OnVisibilityChanged))
        elseif Ancestor:IsA("ScreenGui") then
            Object:_trackConnection(Ancestor:GetPropertyChangedSignal("Enabled"):Connect(OnVisibilityChanged))
            break
        end
        Ancestor = Ancestor.Parent
    end

    -- User interaction

    Object:_trackConnection(
        Root.MouseEnter:Connect(function()
            if not Object:IsEnabled() then
                return
            end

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

    Object:_trackConnection(
        Field.Activated:Connect(function()
            if Object:IsEnabled() then
                Object:Toggle()
            end
        end)
    )

    Object:_trackConnection(
        SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
            if Object:IsDestroyed() then
                return
            end

            if Query == SearchBox.Text then
                return
            end

            Query = SearchBox.Text

            ApplySearch()
        end)
    )

    Object:_trackConnection(
        SelectAllButton.Activated:Connect(function()
            if Object:IsEnabled() and Opened then
                Object:SelectAll()
            end
        end)
    )

    Object:_trackConnection(
        ClearButton.Activated:Connect(function()
            if Object:IsEnabled() and Opened then
                Object:Clear()
            end
        end)
    )

    TextEntry.Watch(SearchBox,function()
        return Searchable and Opened and not Object:IsDestroyed()
            and Object:IsEnabled() and IsEffectivelyVisible() and not Dialog._hasMountedModal()
    end,function()
        if SearchBox:IsFocused() then SearchBox:ReleaseFocus(false) end
    end,function(Connection)
        Object:_trackConnection(Connection)
    end)

    -- Lifecycle cleanup

    local BaseDestroy = Object._dispose

    function Object:_dispose(
        DestroyRoot: boolean
    )
        if self:IsDestroyed() then return end

        Callback = nil
        Opened = false

        if DestroyRoot
            and SearchBox:IsFocused()
        then
            SearchBox:ReleaseFocus()
        end

        ClearRows()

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

    RebuildRows()

    UpdateSelectionText()
    UpdateColors()
    UpdateLayout()

    return Object :: DropdownObject
end

return Dropdown
