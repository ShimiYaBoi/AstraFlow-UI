
--!strict
-- AstralFlow UI | Components/BaseComponent.lua

--Hi, Roblox Studio Test :DDD

-- LETS GOOOOOOOOOOOOOOOOOOOO

local Animation = require(
    script.Parent.Parent.Utilities.Tween
)

local Theme = require(
    script.Parent.Parent.Core.Theme
)

local BaseComponent = {}
BaseComponent.__index = BaseComponent

export type Config = {
    Name: string,
    Visible: boolean?,
    Enabled: boolean?,
}

export type ComponentObject = typeof(setmetatable({} :: {
    Name: string,
    Type: string,
    Root: GuiObject,

    _enabled: boolean,
    _destroyed: boolean,
    _palette: Theme.Palette,

    _connections: { RBXScriptConnection },

    _themeHandler: ((Theme.Palette) -> ())?,
    _enabledHandler: ((boolean) -> ())?,
    _onDestroyed: (() -> ())?,
}, BaseComponent))

function BaseComponent.new(
    Config: Config,
    ComponentType: string,
    Root: GuiObject,
    Palette: Theme.Palette
): ComponentObject

    assert(
        type(Config) == "table"
            and type(Config.Name) == "string"
            and #Config.Name > 0,
        "[AstralFlow] Component requires a valid name"
    )

    assert(
        type(ComponentType) == "string"
            and #ComponentType > 0,
        "[AstralFlow] Invalid component type"
    )

    assert(
        typeof(Root) == "Instance"
            and Root:IsA("GuiObject"),
        "[AstralFlow] Component requires a GuiObject"
    )

    assert(
        Config.Visible == nil
            or type(Config.Visible) == "boolean",
        "[AstralFlow] Visible must be a boolean"
    )

    assert(
        Config.Enabled == nil
            or type(Config.Enabled) == "boolean",
        "[AstralFlow] Enabled must be a boolean"
    )

    local Self = setmetatable({
        Name = Config.Name,
        Type = ComponentType,
        Root = Root,

        _enabled = Config.Enabled ~= false,
        _destroyed = false,
        _palette = Palette,

        _connections = {} :: { RBXScriptConnection },

        _themeHandler = nil :: ((Theme.Palette) -> ())?,
        _enabledHandler = nil :: ((boolean) -> ())?,
        _onDestroyed = nil :: (() -> ())?,
    }, BaseComponent)

    Root.Visible = Config.Visible ~= false

    Self:_trackConnection(
        Root.Destroying:Connect(function()
            Self:_dispose(false)
        end)
    )

    return Self
end

-- Connection management

function BaseComponent:_trackConnection(
    Connection: RBXScriptConnection
): RBXScriptConnection

    if self._destroyed then
        Connection:Disconnect()
        return Connection
    end

    table.insert(self._connections, Connection)

    return Connection
end

-- Protected callback execution

function BaseComponent:_invokeCallback(
    Callback: ((...any) -> ())?,
    ...: any
): boolean

    if self._destroyed then
        return false
    end

    if Callback == nil then
        return true
    end

    local Success, Error = pcall(Callback, ...)

    if not Success then
        warn(string.format(
            "[AstralFlow] %s '%s' callback failed: %s",
            self.Type,
            self.Name,
            tostring(Error)
        ))
    end

    return Success
end

function BaseComponent:_invoke(
    Callback: ((...any) -> ())?,
    ...: any
): boolean

    if not self:IsEnabled() then
        return false
    end

    return self:_invokeCallback(Callback, ...)
end


-- Theme management

function BaseComponent:_setThemeHandler(
    Handler: (Theme.Palette) -> ()
)
    if self._destroyed then return end

    self._themeHandler = Handler

    Handler(self._palette)
end

function BaseComponent:_applyTheme(
    Palette: Theme.Palette
)
    if self._destroyed then return end

    self._palette = Palette

    if self._themeHandler then
        self._themeHandler(Palette)
    end
end

function BaseComponent:GetPalette(): Theme.Palette
    return table.clone(self._palette)
end

-- Component information

function BaseComponent:GetName(): string
    return self.Name
end

function BaseComponent:GetType(): string
    return self.Type
end

-- Visibility management

function BaseComponent:SetVisible(
    Visible: boolean
)
    if self._destroyed then return end

    assert(
        type(Visible) == "boolean",
        "[AstralFlow] Visible must be a boolean"
    )

    self.Root.Visible = Visible
end

function BaseComponent:IsVisible(): boolean
    return not self._destroyed
        and self.Root.Visible
end

-- Enabled state management

function BaseComponent:_setEnabledHandler(
    Handler: (boolean) -> ()
)
    if self._destroyed then return end

    self._enabledHandler = Handler

    Handler(self._enabled)
end

function BaseComponent:SetEnabled(
    Enabled: boolean
)
    if self._destroyed then return end

    assert(
        type(Enabled) == "boolean",
        "[AstralFlow] Enabled must be a boolean"
    )

    if self._enabled == Enabled then
        return
    end

    self._enabled = Enabled

    if self._enabledHandler then
        self._enabledHandler(Enabled)
    end
end

function BaseComponent:IsEnabled(): boolean
    return not self._destroyed
        and self._enabled
end

-- Lifecycle management

function BaseComponent:IsDestroyed(): boolean
    return self._destroyed
end

function BaseComponent:_dispose(
    DestroyRoot: boolean
)
    if self._destroyed then return end

    self._destroyed = true
    self._enabled = false

    for _, Connection in self._connections do
        Connection:Disconnect()
    end

    table.clear(self._connections)

    Animation.Cancel(self.Root)

    for _, Descendant in self.Root:GetDescendants() do
        Animation.Cancel(Descendant)
    end

    self._themeHandler = nil
    self._enabledHandler = nil

    local OnDestroyed = self._onDestroyed
    self._onDestroyed = nil

    if DestroyRoot then
        self.Root:Destroy()
    end

    if OnDestroyed then
        OnDestroyed()
    end
end

function BaseComponent:Destroy()
    self:_dispose(true)
end

return BaseComponent
