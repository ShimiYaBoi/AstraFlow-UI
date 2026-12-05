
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
    _palette: Theme.Palette,

    _tabs: { TabObject },
    _activeTab: TabObject?,
    _nextTabOrder: number,

    _connections: {
        [TabObject]: RBXScriptConnection
    },

    _destroyed: boolean,
}, Navigation))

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

    UI.Padding(Container, 2, 4, 2, 2)

    UI.List(Container, {
        Padding = UDim.new(0, 5),
        SortOrder = Enum.SortOrder.LayoutOrder,
    })

    local Self = setmetatable({
        Container = Container,

        _content = Content,
        _palette = Palette,

        _tabs = {} :: { TabObject },
        _activeTab = nil :: TabObject?,
        _nextTabOrder = 0,

        _connections = {} :: {
            [TabObject]: RBXScriptConnection
        },

        _destroyed = false,
    }, Navigation)

    return Self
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

    self._connections[Object] =
        Object.Button.Activated:Connect(function()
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

    self:ClearTabs()

    Animation.Cancel(self.Container)

    self.Container:Destroy()
end

return Navigation
