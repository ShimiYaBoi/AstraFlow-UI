--!strict
-- AstralFlow UI | Home/Dashboard.lua
-- Owns the welcome banner and ordered, configurable statistics grid.

local UI = require(script.Parent.Parent.Utilities.Instance)
local Theme = require(script.Parent.Parent.Core.Theme)
local InformationCard = require(script.Parent.InformationCard)
local Configuration = require(script.Parent.Configuration)
local WelcomeBanner = require(script.Parent.WelcomeBanner)
local StatisticsGrid = require(script.Parent.StatisticsGrid)

local Dashboard = {}
Dashboard.__index = Dashboard

type CardEntry = {
    Id: string,
    Card: InformationCard.CardObject,
}

export type DashboardObject = typeof(setmetatable({} :: {
    Root: Frame,
    _heading: TextLabel,
    _welcome: WelcomeBanner.BannerObject,
    _grid: Frame,
    _page: ScrollingFrame,
    _compact: boolean,
    _lastWidth: number?,
    _palette: Theme.Palette,
    _cards: {CardEntry},
    _cardsById: {[string]: CardEntry},
    _nextCardOrder: number,
    _connections: { RBXScriptConnection },
    _destroyed: boolean,
    _columns: number,
    _layingOut: boolean,
    _queued: boolean,
    _onCardRemoved: ((Id: string) -> ())?,
    _onDispose: (() -> ())?,
}, Dashboard))

local GAP = 10
local HEADING_HEIGHT = 26

function Dashboard:_reflow()
    if self._destroyed or self._layingOut then return end
    self._layingOut = true
    local Width = self.Root.AbsoluteSize.X
    self._lastWidth = Width
    local Compact = self._page:GetAttribute("AstralFlowCompact") == true
    if self._compact ~= Compact then
        self._compact = Compact
        self._welcome:_setCompact(Compact)
        self._heading.TextSize = if Compact then 19 else 18
        for _, Entry in self._cards do Entry.Card:_setCompact(Compact) end
    end
    local BannerHeight = self._welcome:_layout(Width)
    local Cards = self:GetCards()
    local GridHeight, Columns = StatisticsGrid.Layout(Cards, Width)
    self._columns = Columns
    local HasStats = #Cards > 0
    self._heading.Visible = HasStats
    self._grid.Visible = HasStats
    self._heading.Position = UDim2.fromOffset(0, BannerHeight + GAP)
    local GridTop = BannerHeight + GAP + HEADING_HEIGHT + GAP
    self._grid.Position = UDim2.fromOffset(0, GridTop)
    self._grid.Size = UDim2.new(1, 0, 0, GridHeight)
    self.Root.Size = UDim2.new(1, 0, 0, if HasStats then GridTop + GridHeight else BannerHeight)
    self._layingOut = false
end

-- Coalesce width and intrinsic card-height changes. Value-only updates
-- never change the layout and therefore do not schedule a reflow.
function Dashboard:_scheduleReflow()
    if self._destroyed or self._queued then return end
    self._queued = true
    task.defer(function()
        self._queued = false
        if not self._destroyed then self:_reflow() end
    end)
end

function Dashboard.new(Page: ScrollingFrame, Palette: Theme.Palette, Settings: Configuration.Settings): DashboardObject
    local Root = UI.Create("Frame", {
        Name = "HomeDashboard",
        LayoutOrder = 0,
        Size = UDim2.new(1, 0, 0, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
    }, Page) :: Frame
    local Banner = WelcomeBanner.new(Root, Palette, Settings)
    local Heading = UI.Create("TextLabel", {
        Name = "Heading",
        Size = UDim2.new(1, 0, 0, HEADING_HEIGHT),
        BackgroundTransparency = 1,
        Text = Settings.SectionName,
        TextColor3 = Palette.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Font = Enum.Font.GothamBold,
        TextSize = 18,
        Visible = false,
    }, Root) :: TextLabel
    local Grid = UI.Create("Frame", {
        Name = "StatisticsGrid",
        Size = UDim2.new(1, 0, 0, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Visible = false,
    }, Root) :: Frame
    local Self = setmetatable({
        Root = Root,
        _heading = Heading,
        _welcome = Banner,
        _grid = Grid,
        _page = Page,
        _compact = false,
        _lastWidth = nil :: number?,
        _palette = Palette,
        _cards = {} :: {CardEntry},
        _cardsById = {} :: {[string]: CardEntry},
        _nextCardOrder = 0,
        _connections = {} :: { RBXScriptConnection },
        _destroyed = false,
        _columns = 1,
        _layingOut = false,
        _queued = false,
        _onCardRemoved = nil :: ((Id: string) -> ())?,
        _onDispose = nil :: (() -> ())?,
    }, Dashboard)

    for _, Key in Settings.Stats do
        Self:CreateCard("Stats", Key, StatisticsGrid.ConfigFor(Key))
    end
    table.insert(Self._connections, Root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        -- A reflow writes only the root height. Do not schedule another pass
        -- just because our own height changed; width changes still reflow.
        if Root.AbsoluteSize.X ~= Self._lastWidth then
            Self:_scheduleReflow()
        end
    end))
    table.insert(Self._connections, Page:GetAttributeChangedSignal("AstralFlowCompact"):Connect(function()
        Self:_scheduleReflow()
    end))

    Self:_reflow()
    return Self
end

-- The new dashboard has one stats host; the previous four placeholder
-- regions have been retired. These helpers are private to the home system.
function Dashboard:GetRegion(Key: string): Frame?
    if self._destroyed or Key ~= "Stats" then return nil end
    return self._grid
end

function Dashboard:CreateCard(RegionKey: string, Id: string, Config: InformationCard.Config): InformationCard.CardObject
    assert(not self._destroyed, "[AstralFlow] Cannot create a card in a destroyed dashboard")
    assert(type(Id) == "string" and string.find(Id, "%S") ~= nil, "[AstralFlow] Card Id must be a non-blank string")
    local Host = self:GetRegion(RegionKey)
    assert(Host, "[AstralFlow] Unknown dashboard region")
    assert(self._cardsById[Id] == nil, "[AstralFlow] Dashboard card already exists: " .. Id)

    local Order = self._nextCardOrder + 1
    local Card = InformationCard.new(Config, Host, self._palette, Order)
    Card:_setCompact(self._compact)
    self._nextCardOrder = Order
    local Entry: CardEntry = {Id = Id, Card = Card}
    self._cardsById[Id] = Entry
    table.insert(self._cards, Entry)
    Card._onLayoutChanged = function() self:_scheduleReflow() end
    Card._onDestroyed = function()
        self._cardsById[Id] = nil
        local Index = table.find(self._cards, Entry)
        if Index then table.remove(self._cards, Index) end
        local OnCardRemoved = self._onCardRemoved
        if OnCardRemoved then OnCardRemoved(Id) end
        self:_scheduleReflow()
    end
    self:_scheduleReflow()
    return Card
end

-- Future providers look up configured stat keys instead of creating cards.
-- Stats omitted by the caller have no card and return nil.
function Dashboard:GetCard(Id: string): InformationCard.CardObject?
    local Entry = self._cardsById[Id]
    return if Entry then Entry.Card else nil
end

function Dashboard:GetCards(RegionKey: string?): {InformationCard.CardObject}
    local Result: {InformationCard.CardObject} = {}
    if RegionKey ~= nil and RegionKey ~= "Stats" then return Result end
    for _, Entry in self._cards do table.insert(Result, Entry.Card) end
    return Result
end

-- Reinsert a restored stat before its next visible sibling without replacing
-- any neighboring card. The grid consumes this registry order directly.
function Dashboard:_moveCardBefore(Id: string, BeforeId: string)
    if self._destroyed or Id == BeforeId then return end
    local Entry, Before = self._cardsById[Id], self._cardsById[BeforeId]
    if not Entry or not Before then return end
    local Index = table.find(self._cards, Entry)
    if not Index then return end
    table.remove(self._cards, Index)
    table.insert(self._cards, assert(table.find(self._cards, Before)), Entry)
    for Order, Item in self._cards do
        Item.Card.Root.LayoutOrder = Order
    end
    self:_scheduleReflow()
end

function Dashboard:RemoveCard(Id: string): boolean
    local Card = self:GetCard(Id)
    if not Card then return false end
    Card:Destroy()
    return true
end

function Dashboard:ClearCards(RegionKey: string?)
    for _, Card in self:GetCards(RegionKey) do Card:Destroy() end
end

function Dashboard:_applyTheme(Palette: Theme.Palette)
    if self._destroyed then return end
    self._palette = Palette
    self._heading.TextColor3 = Palette.Text
    self._welcome:_applyTheme(Palette)
    for _, Entry in self._cards do Entry.Card:_applyTheme(Palette) end
end

function Dashboard:Destroy()
    if self._destroyed then return end
    self._destroyed = true
    self._queued = false
    -- Invalidate providers before removing their result targets, including
    -- direct internal dashboard destruction. Drop lifecycle hooks first.
    local OnDispose = self._onDispose
    self._onDispose = nil
    self._onCardRemoved = nil
    if OnDispose then OnDispose() end
    for _, Connection in self._connections do Connection:Disconnect() end
    table.clear(self._connections)
    self:ClearCards()
    self._welcome:Destroy()
    self.Root:Destroy()
end

return Dashboard
