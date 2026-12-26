--!strict
-- AstralFlow UI | Home/CustomPage.lua
-- Lazy, once-per-page Build execution. User GUI stays inside a dedicated host.
local UI = require(script.Parent.Parent.Utilities.Instance)
local Theme = require(script.Parent.Parent.Core.Theme)

local CustomPage = {}
CustomPage.__index = CustomPage

export type State = "Pending" | "Scheduled" | "Building" | "Ready" | "Failed" | "Destroyed"
export type RendererObject = typeof(setmetatable({} :: {
    Root: Frame,
    Host: Frame,
    _status: TextLabel,
    _name: string,
    _build: ((Frame) -> ())?,
    _state: State,
    _thread: thread?,
    _palette: Theme.Palette,
    _compact: boolean,
    _destroyed: boolean,
}, CustomPage))

function CustomPage:GetState(): State return self._state end
function CustomPage:IsDestroyed(): boolean return self._destroyed end

function CustomPage:_applyTheme(Palette: Theme.Palette)
    if self._destroyed then return end
    self._palette = Palette
    self._status.TextColor3 = if self._state == "Failed" then Palette.Error else Palette.Muted
    -- Never overwrite colors/fonts/layout of user-created descendants.
end

function CustomPage:_setCompact(Compact: boolean)
    if self._destroyed or self._compact == Compact then return end
    self._compact = Compact
    self.Root:SetAttribute("AstralFlowCompact", Compact)
    if not self._destroyed and self.Host.Parent == self.Root then self.Host:SetAttribute("AstralFlowCompact", Compact) end
end

function CustomPage:_fail(Reason: any)
    if self._destroyed then return end
    self._state = "Failed"
    -- Remove partial output, including its instance-owned connections.
    self.Host:Destroy()
    -- A user Destroying listener may close the whole window.
    if self._destroyed then return end
    self._status.Text = "Unable to load custom content."
    self._status.Visible = true
    self:_applyTheme(self._palette)
    warn("[AstralFlow] Home custom page '" .. self._name .. "' Build failed: " .. tostring(Reason))
end

-- Schedule once, only when this internal page is first selected within Home.
-- Defer user work so CreateWindow, page navigation and sibling pages never wait
-- on the callback. A yielding callback owns the same host until teardown.
function CustomPage:Start(): boolean
    if self._destroyed or self._state ~= "Pending" then return false end
    self._state = "Scheduled"
    local Build = self._build
    self._build = nil
    self._thread = task.defer(function()
        if self._destroyed then return end
        self._state = "Building"
        local Ok, Err = pcall(function()
            assert(Build ~= nil, "Missing custom Build callback")
            Build(self.Host)
        end)
        self._thread = nil
        if self._destroyed then return end
        if not Ok then
            self:_fail(Err)
        elseif self.Host.Parent ~= self.Root then
            self:_fail("Build removed its supplied frame")
        else
            self._state = "Ready"
            self._status.Visible = false
        end
    end)
    return true
end

function CustomPage.new(Parent: Frame, Name: string, Build: (Frame) -> (), Palette: Theme.Palette): RendererObject
    local Root = UI.Create("Frame", {
        Name = "CustomPage", LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, BorderSizePixel = 0,
    }, Parent) :: Frame
    UI.List(Root, {Padding = UDim.new(0, 8)})
    Root:SetAttribute("AstralFlowCompact", false)
    local Status = UI.Create("TextLabel", {
        Name = "Status", LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 36),
        Text = "Loading custom content...", TextColor3 = Palette.Muted,
        Font = Enum.Font.Gotham, TextSize = 13, RichText = false, TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
        BackgroundTransparency = 1, BorderSizePixel = 0,
    }, Root) :: TextLabel
    -- The caller owns this frame's internal layout. Offset-sized children or
    -- their own layout can grow it; callers may also set an explicit height.
    local Host = UI.Create("Frame", {
        Name = "BuildHost", LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, BorderSizePixel = 0,
    }, Root) :: Frame
    Host:SetAttribute("AstralFlowCompact", false)
    return setmetatable({
        Root = Root, Host = Host, _status = Status, _name = Name,
        _build = Build :: ((Frame) -> ())?, _state = "Pending" :: State,
        _thread = nil :: thread?, _palette = Palette, _compact = false, _destroyed = false,
    }, CustomPage)
end

function CustomPage:Destroy()
    if self._destroyed then return end
    self._destroyed = true
    self._state = "Destroyed"
    self._build = nil
    local Running = self._thread
    self._thread = nil
    -- Cancel deferred or suspended Build work, but a callback can destroy
    -- its own window. Never cancel the currently executing coroutine.
    if Running and Running ~= coroutine.running() and coroutine.status(Running) ~= "dead" then
        pcall(task.cancel, Running)
    end
    self.Host:Destroy()
    self.Root:Destroy()
end

return CustomPage
