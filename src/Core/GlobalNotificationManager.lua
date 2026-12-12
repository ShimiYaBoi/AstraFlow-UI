--!strict
-- AstralFlow UI | Core/GlobalNotificationManager.lua
-- Owns the independent notification host; delegates queue and toast behavior.

local Players = game:GetService("Players")
local NotificationManager = require(script.Parent.NotificationManager)
local Notification = require(script.Parent.Parent.Overlays.Notification)
local Theme = require(script.Parent.Theme)

local GlobalNotificationManager = {}
GlobalNotificationManager.__index = GlobalNotificationManager

type Manager = NotificationManager.NotificationManagerObject
export type NotificationConfig = NotificationManager.NotificationConfig
export type NotificationObject = NotificationManager.NotificationObject

export type GlobalNotificationManagerObject = typeof(setmetatable({} :: {
    _manager: Manager?,
    _gui: ScreenGui?,
    _connection: RBXScriptConnection?,
    _ancestryConnection: RBXScriptConnection?,
    _containerConnection: RBXScriptConnection?,
    _releasing: boolean,
    _palette: Theme.Palette,
    _capacity: number,
    _generation: number,
    _resetting: boolean,
    _destroyed: boolean,
}, GlobalNotificationManager))

function GlobalNotificationManager.new(
    Palette: Theme.Palette,
    MaxVisibleNotifications: number?
): GlobalNotificationManagerObject
    assert(type(Palette) == "table", "[AstralFlow] Invalid global notification palette")
    return setmetatable({
        _manager = nil,
        _gui = nil,
        _connection = nil,
        _ancestryConnection = nil,
        _containerConnection = nil,
        _releasing = false,
        _palette = table.clone(Palette),
        _capacity = NotificationManager.ResolveCapacity(MaxVisibleNotifications),
        _generation = 0,
        _resetting = false,
        _destroyed = false,
    }, GlobalNotificationManager)
end

function GlobalNotificationManager._release(self: GlobalNotificationManagerObject, DestroyGui: boolean)
    if self._releasing then return end
    self._releasing = true
    self._generation += 1
    local Connection = self._connection
    local AncestryConnection = self._ancestryConnection
    local ContainerConnection = self._containerConnection
    local ManagerObject = self._manager
    local Gui = self._gui
    self._connection = nil
    self._ancestryConnection = nil
    self._containerConnection = nil
    self._manager = nil
    self._gui = nil
    if Connection then Connection:Disconnect() end
    if AncestryConnection then AncestryConnection:Disconnect() end
    if ContainerConnection then ContainerConnection:Disconnect() end

    local Ok, Problem = true, nil :: any
    if ManagerObject then
        Ok, Problem = pcall(ManagerObject.Destroy, ManagerObject)
    end
    local GuiOk, GuiProblem = true, nil :: any
    if DestroyGui and Gui then
        GuiOk, GuiProblem = pcall(Gui.Destroy, Gui)
    end
    self._releasing = false
    if not Ok then error(Problem, 2) end
    if not GuiOk then error(GuiProblem, 2) end
end

function GlobalNotificationManager._getManager(self: GlobalNotificationManagerObject): Manager?
    if self._releasing or self._resetting or self._destroyed then return nil end
    local ManagerObject = self._manager
    local Gui = self._gui
    if ManagerObject and Gui then
        local Player = Players.LocalPlayer
        if not ManagerObject:IsDestroyed()
            and Player ~= nil
            and Gui.Parent == Player:FindFirstChild("PlayerGui")
            and Gui.Parent ~= nil
            and ManagerObject.Container.Parent == Gui then
            return ManagerObject
        end
        self:_release(true)
    end
    return nil
end

function GlobalNotificationManager._ensureManager(self: GlobalNotificationManagerObject): Manager
    assert(not self._destroyed and not self._resetting and not self._releasing,
        "[AstralFlow] Global notification manager is unavailable")
    local Existing = self:_getManager()
    if Existing then return Existing end
    assert(not self._destroyed and not self._resetting and not self._releasing,
        "[AstralFlow] Global notification manager is unavailable")

    local Generation = self._generation
    local Player = Players.LocalPlayer
    assert(Player, "[AstralFlow] Global notifications must run on the client")
    local Parent = Player:WaitForChild("PlayerGui")

    assert(Generation == self._generation and not self._destroyed and not self._resetting and not self._releasing,
        "[AstralFlow] Global notification creation interrupted by cleanup")

    -- Another caller may have mounted the host while PlayerGui was loading.
    Existing = self:_getManager()
    if Existing then return Existing end
    assert(Generation == self._generation, "[AstralFlow] Global notification host changed")

    local Gui = Instance.new("ScreenGui")
    Gui.Name = "AstralFlowGlobalNotifications"
    Gui.ResetOnSpawn = false
    Gui.IgnoreGuiInset = true
    Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    Gui.DisplayOrder = 290

    local Ok, Result = pcall(NotificationManager.new, Gui, self._palette, self._capacity)
    if not Ok then
        Gui:Destroy()
        error(Result, 2)
    end
    local ManagerObject = Result :: Manager
    self._gui = Gui
    self._manager = ManagerObject
    self._connection = Gui.Destroying:Connect(function()
        if self._gui == Gui then self:_release(false) end
    end)

    self._ancestryConnection = Gui.AncestryChanged:Connect(function()
        if self._gui == Gui and Gui.Parent ~= Parent then self:_release(true) end
    end)
    self._containerConnection = ManagerObject.Container.AncestryChanged:Connect(function()
        if self._gui == Gui and ManagerObject.Container.Parent ~= Gui then self:_release(true) end
    end)

    local Mounted, Problem = pcall(function()
        Gui.Parent = Parent
    end)
    if not Mounted or self._gui ~= Gui or Gui.Parent ~= Parent
        or Generation ~= self._generation or self._destroyed or self._resetting
        or ManagerObject:IsDestroyed() or ManagerObject.Container.Parent ~= Gui then
        if self._gui == Gui then self:_release(true) end
        if not Mounted then error(Problem, 2) end
        error("[AstralFlow] Global notification host removed while mounting", 2)
    end
    return ManagerObject
end

function GlobalNotificationManager.Notify(self: GlobalNotificationManagerObject, Config: NotificationConfig?): NotificationObject
    assert(not self._destroyed and not self._resetting and not self._releasing,
        "[AstralFlow] Global notification manager is unavailable")
    -- Validate before mounting; preserve default-icon behavior by forwarding original options.
    Notification.ResolveConfig(Config)
    return self:_ensureManager():Notify(Config)
end

function GlobalNotificationManager.GetNotifications(self: GlobalNotificationManagerObject): { NotificationObject }
    local ManagerObject = self:_getManager()
    return if ManagerObject then ManagerObject:GetNotifications() else {}
end

function GlobalNotificationManager.GetNotificationCount(self: GlobalNotificationManagerObject): number
    local ManagerObject = self:_getManager()
    return if ManagerObject then ManagerObject:GetNotificationCount() else 0
end

function GlobalNotificationManager.GetVisibleNotifications(self: GlobalNotificationManagerObject): { NotificationObject }
    local ManagerObject = self:_getManager()
    return if ManagerObject then ManagerObject:GetVisibleNotifications() else {}
end

function GlobalNotificationManager.GetVisibleNotificationCount(self: GlobalNotificationManagerObject): number
    local ManagerObject = self:_getManager()
    return if ManagerObject then ManagerObject:GetVisibleNotificationCount() else 0
end

function GlobalNotificationManager.GetQueuedNotifications(self: GlobalNotificationManagerObject): { NotificationObject }
    local ManagerObject = self:_getManager()
    return if ManagerObject then ManagerObject:GetQueuedNotifications() else {}
end

function GlobalNotificationManager.GetQueuedNotificationCount(self: GlobalNotificationManagerObject): number
    local ManagerObject = self:_getManager()
    return if ManagerObject then ManagerObject:GetQueuedNotificationCount() else 0
end

function GlobalNotificationManager.ClearNotifications(self: GlobalNotificationManagerObject)
    local ManagerObject = self:_getManager()
    if ManagerObject then ManagerObject:ClearNotifications() end
end

function GlobalNotificationManager.SetMaxVisibleNotifications(self: GlobalNotificationManagerObject, Value: number)
    assert(not self._destroyed and not self._resetting and not self._releasing, "[AstralFlow] Global notification manager is unavailable")
    assert(type(Value) == "number", "[AstralFlow] Capacity must be a number")
    self._capacity = NotificationManager.ResolveCapacity(Value)
    local ManagerObject = self:_getManager()
    if ManagerObject then ManagerObject:SetMaxVisibleNotifications(self._capacity) end
end

function GlobalNotificationManager.GetMaxVisibleNotifications(self: GlobalNotificationManagerObject): number
    return self._capacity
end

function GlobalNotificationManager.SetPalette(self: GlobalNotificationManagerObject, Palette: Theme.Palette)
    assert(not self._destroyed and not self._resetting and not self._releasing, "[AstralFlow] Global notification manager is unavailable")
    assert(type(Palette) == "table", "[AstralFlow] Invalid global notification palette")
    self._palette = table.clone(Palette)
    local ManagerObject = self:_getManager()
    if ManagerObject then ManagerObject:SetPalette(self._palette) end
end

function GlobalNotificationManager.GetPalette(self: GlobalNotificationManagerObject): Theme.Palette
    return table.clone(self._palette)
end

function GlobalNotificationManager.IsCleaningUp(self: GlobalNotificationManagerObject): boolean
    return self._resetting or self._releasing
end

function GlobalNotificationManager.IsDestroyed(self: GlobalNotificationManagerObject): boolean
    return self._destroyed
end

function GlobalNotificationManager.Reset(self: GlobalNotificationManagerObject)
    if self._destroyed or self._resetting or self._releasing then return end
    self._resetting = true
    local Ok, Problem = pcall(self._release, self, true)
    self._resetting = false
    if not Ok then error(Problem, 2) end
end

function GlobalNotificationManager.Destroy(self: GlobalNotificationManagerObject)
    if self._destroyed then return end
    self._destroyed = true
    self:_release(true)
end

return GlobalNotificationManager
