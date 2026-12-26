
--!strict
-- AstralFlow UI | Core/Navigation.lua

local UI = require(script.Parent.Parent.Utilities.Instance)
local Animation = require(script.Parent.Parent.Utilities.Tween)
local Theme = require(script.Parent.Theme)
local Tab = require(script.Parent.Tab)

local Navigation = {}
Navigation.__index = Navigation

export type TabConfig = Tab.Config
export type TabObject = Tab.TabObject

export type NavigationObject = typeof(setmetatable({} :: {
    Container: ScrollingFrame,

    _content: Frame,
    _layout: UIListLayout,
    _padding: UIPadding,
    _compact: boolean,
    _sizeConnection: RBXScriptConnection?,
    _palette: Theme.Palette,

    _tabs: { TabObject },
    _activeTab: TabObject?,
    _nextTabOrder: number,

    _connections: {
        [TabObject]: RBXScriptConnection
    },

    _destroyed: boolean,
}, Navigation))

local COMPACT_TAB_WIDTH = 144
local TAB_GAP = 5
local COMPACT_PADDING = 2

function Navigation.new(
    Sidebar: Frame,
    Content: Frame,
    Palette: Theme.Palette
): NavigationObject

    local Container = UI.Create("ScrollingFrame", {
        Name = "TabContainer",

        Position = UDim2.fromOffset(8, 12),
        Size = UDim2.new(1, -16, 1, -24),

        BackgroundTransparency = 1,
        BorderSizePixel = 0,

        CanvasSize = UDim2.fromOffset(0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,

        ScrollingDirection = Enum.ScrollingDirection.Y,

        ScrollBarThickness = 2,
        ScrollBarImageColor3 = Palette.Accent,

        ClipsDescendants = true,
    }, Sidebar) :: ScrollingFrame

    local Padding = UI.Padding(Container, 2, 4, 2, 2)

    local Layout = UI.List(Container, {
        Padding = UDim.new(0, 5),
        SortOrder = Enum.SortOrder.LayoutOrder,
    })

    local Self = setmetatable({
        Container = Container,

        _content = Content,
        _layout = Layout,
        _padding = Padding,
        _compact = false,
        _sizeConnection = nil :: RBXScriptConnection?,
        _palette = Palette,

        _tabs = {} :: { TabObject },
        _activeTab = nil :: TabObject?,
        _nextTabOrder = 0,

        _connections = {} :: {
            [TabObject]: RBXScriptConnection
        },

        _destroyed = false,
    }, Navigation)

    Self._sizeConnection = Container:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        if Self._compact then Self:_revealActive() end
    end)
    return Self
end

-- Fixed widths allow predictable horizontal overflow for any tab count.
function Navigation:_updateCompactCanvas()
    if not self._compact then return end
    local Count = #self._tabs
    local Width = if Count == 0 then 0
        else Count * COMPACT_TAB_WIDTH + (Count - 1) * TAB_GAP + COMPACT_PADDING * 2
    self.Container.CanvasSize = UDim2.fromOffset(Width, 0)
end

function Navigation:_revealActive()
    if self._destroyed or not self._compact then return end
    local Object = self._activeTab
    if not Object then return end
    local Index = table.find(self._tabs, Object)
    local Width = self.Container.AbsoluteWindowSize.X
    if not Index or Width <= 0 then return end
    local Left = COMPACT_PADDING + (Index - 1) * (COMPACT_TAB_WIDTH + TAB_GAP)
    local Right = Left + COMPACT_TAB_WIDTH
    local X = self.Container.CanvasPosition.X
    if Left < X or Width < COMPACT_TAB_WIDTH then
        X = Left
    elseif Right > X + Width then
        X = Right - Width
    end
    local Limit = math.max(0, self.Container.CanvasSize.X.Offset - Width)
    self.Container.CanvasPosition = Vector2.new(math.clamp(X, 0, Limit), 0)
end

function Navigation:_setCompact(Compact: boolean)
    if self._destroyed or self._compact == Compact then return end
    self._compact = Compact
    local Container = self.Container
    Container.CanvasPosition = Vector2.zero
    Container.CanvasSize = UDim2.fromOffset(0, 0)
    Container.Position = if Compact then UDim2.fromOffset(8, 4) else UDim2.fromOffset(8, 12)
    Container.Size = if Compact then UDim2.new(1, -16, 1, -8) else UDim2.new(1, -16, 1, -24)
    Container.AutomaticCanvasSize = if Compact then Enum.AutomaticSize.None else Enum.AutomaticSize.Y
    Container.ScrollingDirection = if Compact then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y
    Container.ScrollBarThickness = if Compact then 3 else 2
    self._padding.PaddingRight = UDim.new(0, if Compact then COMPACT_PADDING else 4)
    self._layout.FillDirection = if Compact then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
    for _, Object in self._tabs do
        Object:_setCompact(Compact, COMPACT_TAB_WIDTH)
    end
    self:_updateCompactCanvas()
    if Compact then
        task.defer(function() self:_revealActive() end)
    end
end

function Navigation:CreateTab(
    Config: TabConfig
): TabObject

    assert(
        not self._destroyed,
        "[AstralFlow] Navigation has been destroyed"
    )

    assert(
        type(Config) == "table"
            and type(Config.Name) == "string"
            and #Config.Name > 0,
        "[AstralFlow] Tab requires a valid name"
    )

    assert(
        self:GetTab(Config.Name) == nil,
        "[AstralFlow] Tab already exists: " .. Config.Name
    )

    self._nextTabOrder += 1

    local Object = Tab.new(
        Config,
        self.Container,
        self._content,
        self._palette,
        self._nextTabOrder
    )

    table.insert(self._tabs, Object)
    Object:_setCompact(self._compact, COMPACT_TAB_WIDTH)
    self:_updateCompactCanvas()

    self._connections[Object] =
        Object.NavigationButton.Activated:Connect(function()
            if not Object:IsDestroyed() then
                self:SelectTab(Object)
            end
        end)

    Object._onDestroyed = function()
        self:_detachTab(Object)
    end

    if self._activeTab == nil then
        self:SelectTab(Object)
    end

    return Object
end

function Navigation:_detachTab(Object: TabObject)
    local Index = table.find(self._tabs, Object)

    if not Index then
        return
    end

    local Connection = self._connections[Object]

    if Connection then
        Connection:Disconnect()
        self._connections[Object] = nil
    end

    table.remove(self._tabs, Index)
    self:_updateCompactCanvas()

    Object._onDestroyed = nil

    if self._activeTab == Object then
        self._activeTab = nil

        if not self._destroyed then
            local Replacement =
                self._tabs[Index]
                or self._tabs[Index - 1]

            if Replacement then
                self:SelectTab(Replacement)
            end
        end
    end
end

function Navigation:GetTab(Name: string): TabObject?
    for _, Object in self._tabs do
        if Object.Name == Name then
            return Object
        end
    end

    return nil
end

function Navigation:GetTabs(): { TabObject }
    return table.clone(self._tabs)
end

function Navigation:GetTabCount(): number
    return #self._tabs
end

function Navigation:GetActiveTab(): TabObject?
    return self._activeTab
end

function Navigation:SelectTab(
    Target: string | TabObject
)
    if self._destroyed then return end

    local Object: TabObject?

    if type(Target) == "string" then
        Object = self:GetTab(Target)
    else
        Object = Target
    end

    assert(
        Object ~= nil
            and table.find(self._tabs, Object) ~= nil
            and not Object:IsDestroyed(),
        "[AstralFlow] Invalid tab for this window"
    )

    if self._activeTab == Object then
        return
    end

    for _, Current in self._tabs do
        Current:_setSelected(
            Current == Object,
            self._palette
        )
    end

    self._activeTab = Object
    self:_revealActive()
    if self._compact then
        task.defer(function()
            if self._activeTab == Object then self:_revealActive() end
        end)
    end
end

function Navigation:RemoveTab(
    Target: string | TabObject
): boolean

    if self._destroyed then
        return false
    end

    local Object: TabObject?

    if type(Target) == "string" then
        Object = self:GetTab(Target)
    else
        Object = Target
    end

    if not Object
        or not table.find(self._tabs, Object)
    then
        return false
    end

    Object:Destroy()

    return true
end

function Navigation:ClearTabs()
    local Snapshot = table.clone(self._tabs)

    self._activeTab = nil

    for _, Connection in self._connections do
        Connection:Disconnect()
    end

    table.clear(self._connections)
    table.clear(self._tabs)

    for _, Object in Snapshot do
        Object._onDestroyed = nil
        Object:Destroy()
    end

    self._nextTabOrder = 0
    self:_updateCompactCanvas()
    self.Container.CanvasPosition = Vector2.zero
end

function Navigation:SetPalette(
    Palette: Theme.Palette
)
    if self._destroyed then return end

    self._palette = Palette

    Animation.Play(self.Container, {
        ScrollBarImageColor3 = Palette.Accent,
    }, "Normal")

    for _, Object in self._tabs do
        Object:_applyTheme(Palette)
    end
end

function Navigation:Destroy()
    if self._destroyed then return end

    self._destroyed = true
    if self._sizeConnection then
        self._sizeConnection:Disconnect()
        self._sizeConnection = nil
    end

    self:ClearTabs()

    Animation.Cancel(self.Container)

    self.Container:Destroy()
end

return Navigation
