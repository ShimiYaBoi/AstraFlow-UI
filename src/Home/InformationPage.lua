--!strict
-- AstralFlow UI | Home/InformationPage.lua
-- Presentation-only page for literal, wrapped information text.
local TextService = game:GetService("TextService")
local UI = require(script.Parent.Parent.Utilities.Instance)
local Theme = require(script.Parent.Parent.Core.Theme)

local InformationPage = {}
InformationPage.__index = InformationPage

export type RendererObject = typeof(setmetatable({} :: {
    Root: Frame,
    _body: TextLabel,
    _stroke: UIStroke,
    _empty: boolean,
    _palette: Theme.Palette,
    _compact: boolean,
    _destroyed: boolean,
    _width: number,
    _connection: RBXScriptConnection?,
}, InformationPage))

function InformationPage:_layout()
    if self._destroyed then return end
    local Width = math.floor(self.Root.AbsoluteSize.X)
    if Width <= 0 then Width = 240 end
    self._width = Width
    local Pad = if self._compact then 10 else 14
    local Inner = math.max(1, Width - Pad * 2)
    local Body = self._body
    local Bounds = TextService:GetTextSize(Body.Text, Body.TextSize, Body.Font, Vector2.new(Inner, 1000000))
    local Height = math.max(Body.TextSize + 4, math.ceil(Bounds.Y) + 4)
    Body.Position = UDim2.fromOffset(Pad, Pad)
    Body.Size = UDim2.fromOffset(Inner, Height)
    self.Root.Size = UDim2.new(1, 0, 0, Height + Pad * 2)
end

function InformationPage:_setCompact(Compact: boolean)
    if self._destroyed or self._compact == Compact then return end
    self._compact = Compact
    self:_layout()
end

function InformationPage:_applyTheme(Palette: Theme.Palette)
    if self._destroyed then return end
    self._palette = Palette
    self.Root.BackgroundColor3 = Palette.Input
    self._stroke.Color = Palette.Border
    self._body.TextColor3 = if self._empty then Palette.Muted else Palette.Text
end

function InformationPage.new(Parent: Frame, Content: string, Palette: Theme.Palette): RendererObject
    -- The Home configuration has already validated Content. Blank content
    -- displays a quiet empty state instead of leaving a blank padded card.
    local Empty = string.find(Content, "%S") == nil
    local Root = UI.Create("Frame", {
        Name = "InformationPage", LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 0),
        BackgroundColor3 = Palette.Input, BorderSizePixel = 0,
    }, Parent) :: Frame
    UI.Corner(Root, 8)
    local Stroke = UI.Stroke(Root, Palette.Border, 1, 0.35)
    local Body = UI.Create("TextLabel", {
        Name = "Body", BackgroundTransparency = 1, BorderSizePixel = 0,
        Text = if Empty then "No information provided." else Content,
        TextColor3 = if Empty then Palette.Muted else Palette.Text,
        Font = Enum.Font.Gotham, TextSize = 13, TextWrapped = true,
        TextTruncate = Enum.TextTruncate.None, RichText = false,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    }, Root) :: TextLabel
    local Self = setmetatable({
        Root = Root, _body = Body, _stroke = Stroke, _empty = Empty,
        _palette = Palette, _compact = false, _destroyed = false, _width = -1,
        _connection = nil :: RBXScriptConnection?,
    }, InformationPage)
    Self:_applyTheme(Palette)
    Self:_layout()
    Self._connection = Root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        local Width = math.floor(Root.AbsoluteSize.X)
        if Width > 0 and Width ~= Self._width then Self:_layout() end
    end)
    return Self
end

function InformationPage:IsDestroyed(): boolean return self._destroyed end

function InformationPage:Destroy()
    if self._destroyed then return end
    self._destroyed = true
    if self._connection then self._connection:Disconnect(); self._connection = nil end
    self.Root:Destroy()
end

return InformationPage
