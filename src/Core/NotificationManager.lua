
--!strict
-- AstralFlow UI | Core/NotificationManager.lua
-- Manages notification creation, stacking, queue and lifecycle.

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

local DEFAULT_MAX_VISIBLE = 5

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
            _visibleNotifications: { NotificationObject },
            _queuedNotifications: { NotificationObject },

            _maxVisibleNotifications: number,
            _nextLayoutOrder: number,

            _isClearing: boolean,
            _isPromoting: boolean,
        },
        NotificationManager
    )
)

-- Collection helpers

local function ValidateCapacity(Value: number): number
    assert(
        type(Value) == "number"
            and Value > 0
            and Value < math.huge
            and Value % 1 == 0,
        "[AstralFlow] MaxVisibleNotifications must be a finite positive integer"
    )

    return Value
end

function NotificationManager.ResolveCapacity(
    Value: number?
): number

    if Value == nil then
        return DEFAULT_MAX_VISIBLE
    end

    return ValidateCapacity(Value)
end

local function RemoveObject(
    Collection: { NotificationObject },
    Object: NotificationObject
): boolean

    local Index = table.find(Collection, Object)

    if not Index then
        return false
    end

    table.remove(Collection, Index)

    return true
end

-- Constructor

function NotificationManager.new(
    Parent: ScreenGui,
    Palette: Theme.Palette,
    MaxVisibleNotifications: number?
    ): NotificationManagerObject

    local Capacity = NotificationManager.ResolveCapacity(
        MaxVisibleNotifications
    )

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
    }) :: UIListLayout

    local self: NotificationManagerObject = setmetatable({
        Container = Container,
        Layout = Layout,

        _palette = table.clone(Palette),
        _destroyed = false,

        _connections = {} :: { RBXScriptConnection },

        _notifications = {} :: { NotificationObject },
        _visibleNotifications = {} :: { NotificationObject },
        _queuedNotifications = {} :: { NotificationObject },

        _maxVisibleNotifications = Capacity,
        _nextLayoutOrder = 0,

        _isClearing = false,
        _isPromoting = false,
    }, NotificationManager)

    table.insert(
        self._connections,
        Container.Destroying:Connect(function()
            self:_dispose(false)
        end)
    )

    return self
end

-- Queue management

function NotificationManager.SetMaxVisibleNotifications(
    self: NotificationManagerObject,
    Value: number
)
    if self._destroyed then
        return
    end

    local Capacity = ValidateCapacity(Value)

    self._maxVisibleNotifications = Capacity

    self:_promoteQueued()
end

function NotificationManager.GetMaxVisibleNotifications(
    self: NotificationManagerObject
): number

    return self._maxVisibleNotifications
end

function NotificationManager._canPromote(
    self: NotificationManagerObject
): boolean

    return not self._destroyed
        and not self._isClearing
        and self.Container.Parent ~= nil
        and #self._queuedNotifications > 0
        and #self._visibleNotifications
            < self._maxVisibleNotifications
end

function NotificationManager._promoteQueued(
    self: NotificationManagerObject
)
    if self._isPromoting
        or not self:_canPromote()
    then
        return
    end

    self._isPromoting = true

    while self:_canPromote() do
        -- FIFO: remove the oldest waiting object.

        local Object = table.remove(
            self._queuedNotifications,
            1
        )

        if not Object then
            break
        end

        if Object:IsDestroyed() then
            self:_unregister(Object)
            continue
        end

        -- Reserve the visible slot before activation.

        table.insert(
            self._visibleNotifications,
            Object
        )

        local Success, Result = pcall(function()
            return Object:_activate(self.Container)
        end)

        -- An object may have been destroyed by an
        -- external event during activation.

        if Object:IsDestroyed() then
            continue
        end

        if not Success or Result ~= true then
            warn(
                "[AstralFlow] Notification activation failed: "
                    .. tostring(Result)
            )

            Object:Destroy()

            continue
        end

        self._nextLayoutOrder += 1

        local Root = Object.Root

        if Root then
            Root.LayoutOrder = self._nextLayoutOrder
        end
    end

    self._isPromoting = false
end

-- Notification registry

function NotificationManager._unregister(
    self: NotificationManagerObject,
    Object: NotificationObject
)
    local WasRegistered = RemoveObject(
        self._notifications,
        Object
    )

    RemoveObject(
        self._visibleNotifications,
        Object
    )

    RemoveObject(
        self._queuedNotifications,
        Object
    )

    -- Reset ordering only when every live
    -- notification has been removed.

    if #self._notifications == 0 then
        self._nextLayoutOrder = 0
    end

    if WasRegistered then
        self:_promoteQueued()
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

    assert(
        not self._isClearing,
        "[AstralFlow] Cannot create a notification while clearing notifications"
    )

    -- Validate configuration and construct the object
    -- without allocating visual instances.

    local Object = Notification._newQueued(
        Config,
        self._palette
    )

    -- Register before activation.

    table.insert(
        self._notifications,
        Object
    )

    table.insert(
        self._queuedNotifications,
        Object
    )

    Object._onDestroyed = function()
        self:_unregister(Object)
    end

    -- Activate immediately if a slot is available.
    -- Otherwise, leave the object in the queue.

    self:_promoteQueued()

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

function NotificationManager.GetVisibleNotifications(
    self: NotificationManagerObject
): { NotificationObject }

    return table.clone(
        self._visibleNotifications
    )
end

function NotificationManager.GetVisibleNotificationCount(
    self: NotificationManagerObject
): number

    return #self._visibleNotifications
end

function NotificationManager.GetQueuedNotifications(
    self: NotificationManagerObject
): { NotificationObject }

    return table.clone(
        self._queuedNotifications
    )
end

function NotificationManager.GetQueuedNotificationCount(
    self: NotificationManagerObject
): number

    return #self._queuedNotifications
end

function NotificationManager.ClearNotifications(
    self: NotificationManagerObject
)
    if self._isClearing then
        return
    end

    -- Suspend promotion during bulk destruction.

    self._isClearing = true

    local Snapshot = table.clone(
        self._notifications
    )

    for _, Object in Snapshot do
        Object:Destroy()
    end

    table.clear(self._notifications)
    table.clear(self._visibleNotifications)
    table.clear(self._queuedNotifications)

    self._nextLayoutOrder = 0

    self._isClearing = false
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

    -- Includes both visible and queued objects. A synchronous UI/property
    -- listener may destroy a toast during repaint, removing it from the live
    -- registry. Snapshot the array so surviving entries cannot be skipped.
    for _, Object in table.clone(self._notifications) do
        if self._destroyed then break end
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

    -- Prevent promotion before destroying objects.

    self._destroyed = true

    for _, Connection in self._connections do
        Connection:Disconnect()
    end

    table.clear(self._connections)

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
