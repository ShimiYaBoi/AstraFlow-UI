--!strict
-- AstralFlow UI | Home/InformationCard.lua
-- A presentation-only information card. Never fetches or polls for data.

local UI = require(script.Parent.Parent.Utilities.Instance)
local Icons = require(script.Parent.Parent.Utilities.Icons)
local Theme = require(script.Parent.Parent.Core.Theme)

local InformationCard = {}
InformationCard.__index = InformationCard

export type Value = string | number
export type Tone = "Default" | "Accent" | "Success" | "Warning" | "Error"
export type Config = {
    Title: string,
    Value: Value?,
    Icon: string?,
    Detail: string?,
    Tone: Tone?,
}

export type CardObject = typeof(setmetatable({} :: {
    Root: Frame,
    _title: TextLabel,
    _valueLabel: TextLabel,
    _detail: TextLabel,
    _icon: ImageLabel,
    _stroke: UIStroke,
    _value: Value?,
    _iconName: string?,
    _tone: Tone,
    _palette: Theme.Palette,
    _destroyed: boolean,
    _onDestroyed: (() -> ())?,
    _onLayoutChanged: (() -> ())?,
    _preferredHeight: number,
    _compact: boolean,
    _gridWidth: UDim?,
    _gridHeight: number?,
}, InformationCard))

local function ValidateTitle(Title: string)
    assert(type(Title) == "string" and string.find(Title, "%S") ~= nil,
        "[AstralFlow] InformationCard Title must be a non-blank string")
end
local function ValidateValue(Value: Value?)
    assert(Value == nil or type(Value) == "string"
        or (type(Value) == "number" and Value == Value and math.abs(Value) < math.huge),
        "[AstralFlow] InformationCard Value must be a string, finite number, or nil")
end
local function ValidateIcon(Icon: string?)
    assert(Icon == nil or type(Icon) == "string", "[AstralFlow] InformationCard Icon must be a string or nil")
end
local function ValidateDetail(Detail: string?)
    assert(Detail == nil or type(Detail) == "string", "[AstralFlow] InformationCard Detail must be a string or nil")
end
local function ValidateTone(Tone: Tone?)
    assert(Tone == nil or Tone == "Default" or Tone == "Accent" or Tone == "Success" or Tone == "Warning" or Tone == "Error",
        "[AstralFlow] Invalid InformationCard Tone")
end

local function MakeLabel(Parent: Frame, Name: string, Font: Enum.Font, Size: number, Color: Color3): TextLabel
    return UI.Create("TextLabel", {
        Name = Name,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Font = Font,
        TextSize = Size,
        TextColor3 = Color,
        Text = "",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        RichText = false,
    }, Parent) :: TextLabel
end

function InformationCard:_layout()
    if self._destroyed then return end
    local Compact = self._compact
    local Left = if self._icon.Visible then (if Compact then 39 else 36) else 11
    local Detail = self._detail.Text ~= ""
    self._detail.Visible = Detail
    self._icon.Size = UDim2.fromOffset(if Compact then 20 else 18, if Compact then 20 else 18)
    self._icon.Position = UDim2.fromOffset(10, if Compact then 12 else 10)
    self._title.TextSize = if Compact then 13 else 12
    self._valueLabel.TextSize = if Compact then 19 else 18
    self._detail.TextSize = if Compact then 12 else 11
    self._title.Position = UDim2.fromOffset(Left, if Compact then 9 else 7)
    self._title.Size = UDim2.new(1, -Left - 10, 0, if Compact then 18 else 16)
    self._valueLabel.Position = UDim2.fromOffset(Left, if Compact then 29 else 25)
    self._valueLabel.Size = UDim2.new(1, -Left - 10, 0, if Compact then 26 else 23)
    self._detail.Position = UDim2.fromOffset(Left, if Compact then 57 else 49)
    self._detail.Size = UDim2.new(1, -Left - 10, 0, if Compact then 18 else 16)
    local Height = if Compact then (if Detail then 83 else 64) else (if Detail then 73 else 56)
    local Changed = Height ~= self._preferredHeight
    self._preferredHeight = Height
    local Width = self._gridWidth or UDim.new(1, 0)
    self.Root.Size = UDim2.new(Width.Scale, Width.Offset, 0, math.max(Height, self._gridHeight or 0))
    if Changed and self._onLayoutChanged then self._onLayoutChanged() end
end

function InformationCard:_setCompact(Compact: boolean)
    if self._destroyed or self._compact == Compact then return end
    self._compact = Compact
    self:_layout()
end

-- Grid dimensions do not change a card's intrinsic preferred height, so
-- shrinking one card's detail can also shrink its paired row correctly.
function InformationCard:_getPreferredHeight(): number
    return self._preferredHeight
end

function InformationCard:_setGridSize(Width: UDim, Height: number)
    if self._destroyed then return end
    self._gridWidth = Width
    self._gridHeight = Height
    self.Root.Size = UDim2.new(Width.Scale, Width.Offset, 0, math.max(self._preferredHeight, Height))
end

function InformationCard:_refreshValue()
    self._valueLabel.Text = if self._value == nil then "Unavailable" else tostring(self._value)
    local Palette = self._palette
    self._valueLabel.TextColor3 = if self._value == nil then Palette.Muted
        elseif self._tone == "Default" then Palette.Text
        else Palette[self._tone]
end

function InformationCard:_applyTheme(Palette: Theme.Palette)
    if self._destroyed then return end
    self._palette = Palette
    self.Root.BackgroundColor3 = Palette.Input
    self._stroke.Color = Palette.Border
    self._title.TextColor3 = Palette.Muted
    self._detail.TextColor3 = Palette.Muted
    self._icon.ImageColor3 = Palette.Accent
    self:_refreshValue()
end

function InformationCard.new(Config: Config, Parent: Frame, Palette: Theme.Palette, Order: number): CardObject
    -- Validate every field before mounting any instance.
    assert(type(Config) == "table", "[AstralFlow] InformationCard requires a configuration table")
    ValidateTitle(Config.Title)
    ValidateValue(Config.Value)
    ValidateIcon(Config.Icon)
    ValidateDetail(Config.Detail)
    ValidateTone(Config.Tone)
    local Root = UI.Create("Frame", {
        Name = "InformationCard",
        LayoutOrder = Order,
        Size = UDim2.new(1, 0, 0, 56),
        BackgroundColor3 = Palette.Input,
        BorderSizePixel = 0,
        ClipsDescendants = true,
    }, Parent) :: Frame
    UI.Corner(Root, 6)
    local Stroke = UI.Stroke(Root, Palette.Border, 1, 0.35)
    local Icon = UI.Create("ImageLabel", {
        Name = "Icon",
        Position = UDim2.fromOffset(10, 10),
        Size = UDim2.fromOffset(18, 18),
        BackgroundTransparency = 1,
        ScaleType = Enum.ScaleType.Fit,
        Visible = false,
        ImageColor3 = Palette.Accent,
    }, Root) :: ImageLabel
    local Title = MakeLabel(Root, "Title", Enum.Font.GothamMedium, 12, Palette.Muted)
    local ValueLabel = MakeLabel(Root, "Value", Enum.Font.GothamBold, 18, Palette.Text)
    local Detail = MakeLabel(Root, "Detail", Enum.Font.Gotham, 11, Palette.Muted)
    Title.Text = Config.Title
    Detail.Text = Config.Detail or ""
    local Self = setmetatable({
        Root = Root,
        _title = Title,
        _valueLabel = ValueLabel,
        _detail = Detail,
        _icon = Icon,
        _stroke = Stroke,
        _value = Config.Value,
        _iconName = nil :: string?,
        _tone = (Config.Tone or "Default") :: Tone,
        _palette = Palette,
        _destroyed = false,
        _onDestroyed = nil :: (() -> ())?,
        _onLayoutChanged = nil :: (() -> ())?,
        _preferredHeight = 56,
        _compact = false,
        _gridWidth = nil :: UDim?,
        _gridHeight = nil :: number?,
    }, InformationCard)
    Self:SetIcon(Config.Icon)
    Self:_applyTheme(Palette)
    return Self
end

function InformationCard:GetValue(): Value? return self._value end
function InformationCard:SetValue(Value: Value?)
    if self._destroyed then return end
    ValidateValue(Value)
    if self._value == Value then return end
    self._value = Value
    self:_refreshValue()
end

-- Live measurements update value and semantic tone as one state change.
-- Validate both before mutating either, and avoid refreshing duplicate pairs.
-- This is private: existing setters retain their independent behavior.
function InformationCard:_setMeasurement(Value: Value?, Tone: Tone?)
    if self._destroyed then return end
    ValidateValue(Value)
    ValidateTone(Tone)
    local Resolved: Tone = Tone or "Default"
    if self._value == Value and self._tone == Resolved then return end
    self._value = Value
    self._tone = Resolved
    self:_refreshValue()
end

function InformationCard:GetTitle(): string return self._title.Text end
function InformationCard:SetTitle(Title: string)
    if self._destroyed then return end
    ValidateTitle(Title)
    self._title.Text = Title
end

function InformationCard:GetIcon(): string? return self._iconName end
function InformationCard:SetIcon(Name: string?)
    if self._destroyed then return end
    ValidateIcon(Name)
    self._iconName = Name
    local Data = Icons.Get(Name)
    self._icon.Image = if Data then Data.Image else ""
    self._icon.ImageRectSize = if Data then Data.ImageRectSize else Vector2.zero
    self._icon.ImageRectOffset = if Data then Data.ImageRectOffset else Vector2.zero
    self._icon.Visible = Data ~= nil
    self:_layout()
end

function InformationCard:GetDetail(): string? return if self._detail.Text == "" then nil else self._detail.Text end
function InformationCard:SetDetail(Detail: string?)
    if self._destroyed then return end
    ValidateDetail(Detail)
    self._detail.Text = Detail or ""
    self:_layout()
end

function InformationCard:GetTone(): Tone return self._tone end
function InformationCard:SetTone(Tone: Tone?)
    if self._destroyed then return end
    ValidateTone(Tone)
    self._tone = Tone or "Default"
    self:_refreshValue()
end

function InformationCard:IsDestroyed(): boolean return self._destroyed end
function InformationCard:Destroy()
    if self._destroyed then return end
    self._destroyed = true
    local OnDestroyed = self._onDestroyed
    self._onDestroyed = nil
    self._onLayoutChanged = nil
    if OnDestroyed then OnDestroyed() end
    self.Root:Destroy()
end

return InformationCard
