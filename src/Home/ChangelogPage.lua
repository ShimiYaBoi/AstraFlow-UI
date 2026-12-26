--!strict
-- AstralFlow UI | Home/ChangelogPage.lua
-- Presentation-only release notes, in the exact order supplied by Home.Pages.
local TextService = game:GetService("TextService")
local UI = require(script.Parent.Parent.Utilities.Instance)
local Theme = require(script.Parent.Parent.Core.Theme)
local Configuration = require(script.Parent.Configuration)

local ChangelogPage = {}
ChangelogPage.__index = ChangelogPage

type Bullet = {Root: Frame, Dot: Frame, Label: TextLabel}
type Card = {
    Root: Frame, Stroke: UIStroke, Title: TextLabel,
    Tag: TextLabel?, Date: TextLabel?, Body: TextLabel?, Bullets: {Bullet},
}
export type RendererObject = typeof(setmetatable({} :: {
    Root: Frame, _cards: {Card}, _empty: TextLabel?, _palette: Theme.Palette,
    _compact: boolean, _destroyed: boolean, _width: number,
    _connection: RBXScriptConnection?,
}, ChangelogPage))

local function Present(Value: string?): boolean
    return Value ~= nil and string.find(Value, "%S") ~= nil
end

local function Label(Parent: Instance, Name: string, Value: string, Font: Enum.Font, Color: Color3): TextLabel
    return UI.Create("TextLabel", {
        Name = Name, Text = Value, TextColor3 = Color, Font = Font, TextSize = 13,
        TextWrapped = true, RichText = false, TextTruncate = Enum.TextTruncate.None,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
        BackgroundTransparency = 1, BorderSizePixel = 0,
    }, Parent) :: TextLabel
end

local function Measure(Value: string, Size: number, Font: Enum.Font, Width: number): Vector2
    return TextService:GetTextSize(Value, Size, Font, Vector2.new(math.max(1, Width), 1000000))
end

-- Measure only at a known width. Use a little room for font rounding so
-- wrapped text never needs to be truncated to fit a fixed-height row.
local function Place(Text: TextLabel, X: number, Y: number, Width: number, Size: number, Inset: number?): number
    local Pad = Inset or 0
    Width = math.max(1, Width)
    Text.TextSize = Size
    local Bounds = Measure(Text.Text, Size, Text.Font, Width - Pad * 2)
    local Height = math.max(Size + 4, math.ceil(Bounds.Y) + 4) + Pad * 2
    Text.Position = UDim2.fromOffset(X, Y)
    Text.Size = UDim2.fromOffset(Width, Height)
    return Height
end

local function MakeCard(Parent: Frame, Entry: Configuration.Entry, Index: number, P: Theme.Palette): Card
    local Root = UI.Create("Frame", {
        Name = "ChangelogEntry" .. Index, LayoutOrder = Index, Size = UDim2.new(1, 0, 0, 0),
        BackgroundColor3 = P.Input, BorderSizePixel = 0,
    }, Parent) :: Frame
    UI.Corner(Root, 8)
    local Stroke = UI.Stroke(Root, P.Border, 1, 0.35)
    local Title = Label(Root, "Title", Entry.Title, Enum.Font.GothamBold, P.Text)
    local Tag: TextLabel? = nil
    if Present(Entry.Tag) then
        Tag = Label(Root, "Tag", Entry.Tag :: string, Enum.Font.GothamMedium, P.Accent)
        Tag.BackgroundTransparency = 0
        Tag.TextXAlignment = Enum.TextXAlignment.Center
        Tag.TextYAlignment = Enum.TextYAlignment.Center
        UI.Corner(Tag, 5)
        UI.Padding(Tag, 5, 5, 5, 5)
    end
    local Date: TextLabel? = nil
    if Present(Entry.Date) then Date = Label(Root, "Date", Entry.Date :: string, Enum.Font.Gotham, P.Muted) end
    local Body: TextLabel? = nil
    local Text = Entry.Text or Entry.Content
    if Present(Text) then Body = Label(Root, "Body", Text :: string, Enum.Font.Gotham, P.Text) end
    local Bullets: {Bullet} = {}
    for I, Change in Entry.List or Entry.Changes or {} do
        local Row = UI.Create("Frame", {
            Name = "Change" .. I, BackgroundTransparency = 1, BorderSizePixel = 0,
        }, Root) :: Frame
        local Dot = UI.Create("Frame", {
            Name = "Bullet", Position = UDim2.fromOffset(1, 7), Size = UDim2.fromOffset(5, 5),
            BackgroundColor3 = P.Accent, BorderSizePixel = 0,
        }, Row) :: Frame
        UI.Corner(Dot, 3)
        table.insert(Bullets, {Root = Row, Dot = Dot, Label = Label(Row, "Text", Change, Enum.Font.Gotham, P.Text)})
    end
    return {Root = Root, Stroke = Stroke, Title = Title, Tag = Tag, Date = Date, Body = Body, Bullets = Bullets}
end

function ChangelogPage:_layout()
    if self._destroyed then return end
    local Width = math.floor(self.Root.AbsoluteSize.X)
    if Width <= 0 then Width = 240 end -- first layout before the page is mounted
    self._width = Width
    local Compact = self._compact
    local Pad = if Compact then 10 else 14
    local Inner = math.max(1, Width - Pad * 2)
    local Gap = if Compact then 8 else 10
    local Y = 0
    local List = self.Root:FindFirstChildOfClass("UIListLayout")
    if List then List.Padding = UDim.new(0, Gap) end
    for I, C in self._cards do
        local Top = Pad
        Top += Place(C.Title, Pad, Top, Inner, if Compact then 14 else 15)
        local Tag, Date = C.Tag, C.Date
        if Tag or Date then
            Top += 5
            local TagHeight, DateHeight, TagWidth = 0, 0, 0
            if Tag then
                local Needed = math.ceil(Measure(Tag.Text, 11, Tag.Font, 100000).X) + 16
                -- Long tags wrap instead of forcing the date or card offscreen.
                local MaxWidth = if Date then math.max(1, math.floor(Inner * 0.55)) else Inner
                TagWidth = math.min(math.max(36, Needed), MaxWidth)
                TagHeight = Place(Tag, Pad, Top, TagWidth, 11, 5)
            end
            if Date then
                local Offset = if Tag then TagWidth + 8 else 0
                Date.TextXAlignment = if Tag then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
                DateHeight = Place(Date, Pad + Offset, Top, math.max(1, Inner - Offset), 12)
            end
            Top += math.max(TagHeight, DateHeight)
        end
        if C.Body then
            Top += 8
            Top += Place(C.Body, Pad, Top, Inner, 13)
        elseif #C.Bullets > 0 then
            Top += 8
            for J, B in C.Bullets do
                local Height = Place(B.Label, 14, 0, math.max(1, Inner - 14), 13)
                B.Root.Position = UDim2.fromOffset(Pad, Top)
                B.Root.Size = UDim2.fromOffset(Inner, Height)
                Top += Height
                if J < #C.Bullets then Top += 4 end
            end
        end
        local Height = Top + Pad
        C.Root.Size = UDim2.new(1, 0, 0, Height)
        Y += Height
        if I < #self._cards then Y += Gap end
    end
    if self._empty then Y = Place(self._empty, 0, 0, Width, 13) end
    self.Root.Size = UDim2.new(1, 0, 0, Y)
end

function ChangelogPage:_setCompact(Compact: boolean)
    if self._destroyed or self._compact == Compact then return end
    self._compact = Compact
    self:_layout()
end

function ChangelogPage:_applyTheme(P: Theme.Palette)
    if self._destroyed then return end
    self._palette = P
    if self._empty then self._empty.TextColor3 = P.Muted end
    for _, C in self._cards do
        C.Root.BackgroundColor3 = P.Input
        C.Stroke.Color = P.Border
        C.Title.TextColor3 = P.Text
        if C.Tag then
            C.Tag.TextColor3 = P.Accent
            C.Tag.BackgroundColor3 = P.Input:Lerp(P.Accent, 0.13)
        end
        if C.Date then C.Date.TextColor3 = P.Muted end
        if C.Body then C.Body.TextColor3 = P.Text end
        for _, B in C.Bullets do B.Dot.BackgroundColor3 = P.Accent; B.Label.TextColor3 = P.Text end
    end
end

function ChangelogPage.new(Parent: Frame, Entries: {Configuration.Entry}, P: Theme.Palette): RendererObject
    local Root = UI.Create("Frame", {
        Name = "ChangelogPage", LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 0),
        BackgroundTransparency = 1, BorderSizePixel = 0,
    }, Parent) :: Frame
    UI.List(Root, {Padding = UDim.new(0, 10)})
    local Self = setmetatable({
        Root = Root, _cards = {} :: {Card}, _empty = nil :: TextLabel?, _palette = P,
        _compact = false, _destroyed = false, _width = -1, _connection = nil :: RBXScriptConnection?,
    }, ChangelogPage)
    for I, Entry in Entries do table.insert(Self._cards, MakeCard(Root, Entry, I, P)) end
    if #Entries == 0 then Self._empty = Label(Root, "EmptyState", "No changelog entries yet.", Enum.Font.Gotham, P.Muted) end
    Self:_applyTheme(P)
    Self:_layout()
    Self._connection = Root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        local Width = math.floor(Root.AbsoluteSize.X)
        if Width > 0 and Width ~= Self._width then Self:_layout() end
    end)
    return Self
end

function ChangelogPage:IsDestroyed(): boolean return self._destroyed end

function ChangelogPage:Destroy()
    if self._destroyed then return end
    self._destroyed = true
    if self._connection then self._connection:Disconnect(); self._connection = nil end
    table.clear(self._cards)
    self._empty = nil
    self.Root:Destroy()
end

return ChangelogPage
