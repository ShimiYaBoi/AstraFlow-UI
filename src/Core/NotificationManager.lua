
--!strict
-- AstralFlow UI | Core/NotificationManager.lua
-- Manages notification creation, registry and lifecycle.

local UI = require(script.Parent.Parent.Utilities.Instance)
local Animation = require(script.Parent.Parent.Utilities.Tween)
local Theme = require(script.Parent.Theme)
local Notification = require(script.Parent.Parent.Overlays.Notification)

local NotificationManager = {}
NotificationManager.__index = NotificationManager

local CONTAINER_WIDTH = 320
local SCREEN_MARGIN = 16
local NOTIFICATION_SPACING = 8
local NOTIFICATION_ZINDEX = 50

export type NotificationConfig = Notification.Config
export type NotificationObject = Notification.NotificationObject

export type NotificationManagerObject = typeof(
    setmetatable(
        {} :: {
            Container: Frame,
            Layout: UIListLayout,

            _palette: Theme.Palette,
            _destroyed: boolean,
            _connections: { RBXScriptConnection },

            _notifications: { NotificationObject },
            _nextLayoutOrder: number,
        },
        NotificationManager
    )
)

-- Constructor

function NotificationManager.new(
    Parent: ScreenGui,
    Palette: Theme.Palette
): NotificationManagerObject

    assert(
        typeof(Parent) == "Instance"
            and Parent:IsA("ScreenGui"),
        "[AstralFlow] Notification parent must be a ScreenGui"
    )

    assert(
        type(Palette) == "table",
        "[AstralFlow] Invalid notification palette"
    )

    local Container = UI.Create("Frame", {
        Name = "NotificationContainer",

        AnchorPoint = Vector2.new(1, 1),

        Position = UDim2.new(
            1, -SCREEN_MARGIN,
            1, -SCREEN_MARGIN
        ),

        Size = UDim2.new(
            1, -(SCREEN_MARGIN * 2),
            1, -(SCREEN_MARGIN * 2)
        ),

        BackgroundTransparency = 1,
        BorderSizePixel = 0,

        Active = false,
        ClipsDescendants = false,

        ZIndex = NOTIFICATION_ZINDEX,
    }, Parent) :: Frame

    UI.Create("UISizeConstraint", {
        MaxSize = Vector2.new(
            CONTAINER_WIDTH,
            math.huge
        ),
    }, Container)

    local Layout = UI.List(Container, {
        FillDirection = Enum.FillDirection.Vertical,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
        SortOrder = Enum.SortOrder.LayoutOrder,

        Padding = UDim.new(
            0,
            NOTIFICATION_SPACING
        ),
    })

    local self: NotificationManagerObject = setmetatable({
        Container = Container,
        Layout = Layout,

        _palette = table.clone(Palette),
        _destroyed = false,

        _connections = {} :: { RBXScriptConnection },

        _notifications = {} :: { NotificationObject },
        _nextLayoutOrder = 0,
    }, NotificationManager)

    table.insert(
        self._connections,
        Container.Destroying:Connect(function()
            self:_dispose(false)
        end)
    )

    return self
end

-- Notification registry

function NotificationManager._unregister(
    self: NotificationManagerObject,
    Object: NotificationObject
)
    local Index = table.find(
        self._notifications,
        Object
    )

    if Index then
        table.remove(
            self._notifications,
            Index
        )
    end

    -- Reset ordering when the registry becomes empty.

    if #self._notifications == 0 then
        self._nextLayoutOrder = 0
    end
end

function NotificationManager.Notify(
    self: NotificationManagerObject,
    Config: NotificationConfig?
): NotificationObject

    assert(
        not self._destroyed,
        "[AstralFlow] Cannot create a notification in a destroyed manager"
    )

    local Object = Notification.new(
        Config,
        self._palette,
        self.Container
    )

    self._nextLayoutOrder += 1

    local Root = Object.Root

    if Root then
        Root.LayoutOrder =
            self._nextLayoutOrder
    end

    table.insert(
        self._notifications,
        Object
    )

    -- Synchronize registry when the object is destroyed.

    Object._onDestroyed = function()
        self:_unregister(Object)
    end

    return Object
end

-- Collection management

function NotificationManager.GetNotifications(
    self: NotificationManagerObject
): { NotificationObject }

    return table.clone(
        self._notifications
    )
end

function NotificationManager.GetNotificationCount(
    self: NotificationManagerObject
): number

    return #self._notifications
end

function NotificationManager.ClearNotifications(
    self: NotificationManagerObject
)
    -- Destroy from a snapshot because destruction
    -- callbacks modify the original registry.

    local Snapshot = table.clone(
        self._notifications
    )

    for _, Object in Snapshot do
        Object:Destroy()
    end

    table.clear(self._notifications)

    self._nextLayoutOrder = 0
end

-- Theme management

function NotificationManager.SetPalette(
    self: NotificationManagerObject,
    Palette: Theme.Palette
)
    if self._destroyed then
        return
    end

    assert(
        type(Palette) == "table",
        "[AstralFlow] Invalid notification palette"
    )

    self._palette = table.clone(Palette)

    -- Propagate theme changes to existing notifications.

    for _, Object in self._notifications do
        Object:_applyTheme(self._palette)
    end
end

function NotificationManager.GetPalette(
    self: NotificationManagerObject
): Theme.Palette

    return table.clone(self._palette)
end

-- Lifecycle management

function NotificationManager.IsDestroyed(
    self: NotificationManagerObject
): boolean

    return self._destroyed
end

function NotificationManager._dispose(
    self: NotificationManagerObject,
    DestroyContainer: boolean
)
    if self._destroyed then
        return
    end

    self._destroyed = true

    for _, Connection in self._connections do
        Connection:Disconnect()
    end

    table.clear(self._connections)

    -- Explicitly destroy all registered objects.
    -- This also cancels their timers and animations.

    self:ClearNotifications()

    Animation.Cancel(self.Container)

    for _, Descendant in self.Container:GetDescendants() do
        Animation.Cancel(Descendant)
    end

    if DestroyContainer then
        self.Container:Destroy()
    end
end

function NotificationManager.Destroy(
    self: NotificationManagerObject
)
    self:_dispose(true)
end

return NotificationManager
