--!strict
-- AstralFlow UI | Core/PopupManager.lua
-- One registry per Library; Popup owns its own ScreenGui and connections.

local Players = game:GetService("Players")
local Popup = require(script.Parent.Parent.Overlays.Popup)

local PopupManager = {}
PopupManager.__index = PopupManager

export type Manager = typeof(setmetatable({} :: {
    _items: { Popup.PopupObject },
    _destroying: boolean,
    _generation: number,
}, PopupManager))

function PopupManager.new(): Manager
    return setmetatable({
        _items = {},
        _destroying = false,
        _generation = 0,
    }, PopupManager)
end

local function ResolveParent(Requested: Instance?): Instance
    if Requested then return Requested end
    local Player = Players.LocalPlayer
    assert(Player, "[AstralFlow] CreatePopup must run on the client")
    return Player:WaitForChild("PlayerGui")
end

function PopupManager.Create(self: Manager, Config: Popup.Config?, DefaultTheme: string, InheritedAccent: Color3?): Popup.PopupObject
    assert(not self._destroying, "[AstralFlow] Cannot create a Popup during Popup cleanup")
    assert(Config == nil or type(Config) == "table", "[AstralFlow] Popup config must be a table")
    local Generation = self._generation
    local Settings: Popup.Config = table.clone(Config or {})
    if Settings.Theme == nil then Settings.Theme = DefaultTheme end
    local Object = Popup.new(Settings, InheritedAccent)
    local Parent = ResolveParent(Settings.Parent)
    -- PlayerGui can take time to appear. An intervening cleanup invalidates this creation.
    assert(
        Generation == self._generation and not self._destroying,
        "[AstralFlow] Popup creation was interrupted by cleanup"
    )

    local Gui = Object:_mount(Parent)
    if Object:IsDestroyed() or Gui.Parent ~= Parent then
        Object:Destroy()
        error("[AstralFlow] Popup was removed while mounting", 2)
    end
    if Generation ~= self._generation or self._destroying then
        Object:Destroy()
        error("[AstralFlow] Popup creation was interrupted by cleanup", 2)
    end

    Object:_setOwnerCleanup(function()
        local Index = table.find(self._items, Object)
        if Index then table.remove(self._items, Index) end
    end)
    table.insert(self._items, Object)
    return Object
end

function PopupManager.GetPopups(self: Manager): { Popup.PopupObject }
    return table.clone(self._items)
end

function PopupManager.GetCount(self: Manager): number
    return #self._items
end

function PopupManager.DestroyAll(self: Manager)
    if self._destroying then return end
    self._destroying = true
    self._generation += 1

    local Snapshot = self._items
    self._items = {}
    local Failed = false
    local FirstError: any = nil
    for _, Object in ipairs(Snapshot) do
        if not Object:IsDestroyed() then
            local Ok, Problem = pcall(Object.Destroy, Object)
            if not Ok and not Failed then
                Failed = true
                FirstError = Problem
            end
        end
    end
    self._destroying = false
    if Failed then error(FirstError, 2) end
end

return PopupManager
