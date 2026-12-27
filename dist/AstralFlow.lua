--!nocheck
-- AstralFlow UI
-- Automatically generated. Do not edit.
-- Licensed under GPL-3.0
-- Third-party license notices
-- Source: https://github.com/latte-soft/lucide-roblox
--
-- # MIT License
-- 
-- Copyright (c) 2023 Latte Softworks <https://latte.to>
-- 
-- Permission is hereby granted, free of charge, to any person obtaining a copy
-- of this software and associated documentation files (the "Software"), to deal
-- in the Software without restriction, including without limitation the rights
-- to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
-- copies of the Software, and to permit persons to whom the Software is
-- furnished to do so, subject to the following conditions:
-- 
-- The above copyright notice and this permission notice shall be included in all
-- copies or substantial portions of the Software.
-- 
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
-- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
-- OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
-- SOFTWARE.
-- 
-- # Lucide License (ISC)
-- 
-- Lucide Icons (this package's icon sources) are licensed under ISC License. You can view it online directly at <https://lucide.dev/license>.
-- 
-- ## ISC License
-- 
-- Copyright (c) for portions of Lucide are held by Cole Bemis 2013-2022 as part of Feather (MIT). All other copyright (c) for Lucide are held by Lucide Contributors 2022.
-- 
-- Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted, provided that the above copyright notice and this permission notice appear in all copies.
-- 
-- THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.


local __modules = {}
local __cache = {}
local __loading = {}

local function __require(name)
    if __cache[name] ~= nil then
        return __cache[name]
    end

    assert(not __loading[name],
        "Circular dependency: " .. name)

    local loader = __modules[name]
    assert(loader,
        "Missing module: " .. name)

    __loading[name] = true
    local result = loader()
    __loading[name] = nil

    assert(result ~= nil,
        "Module returned nil: " .. name)

    __cache[name] = result
    return result
end

-- Module: Components/BaseComponent
__modules["Components/BaseComponent"] = function()
    
    -- AstralFlow UI | Components/BaseComponent.lua
    
    local Animation = __require("Utilities/Tween")
    
    local Theme = __require("Core/Theme")
    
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
end

-- Module: Components/Button
__modules["Components/Button"] = function()
    
    -- AstralFlow UI | Components/Button.lua
    
    local BaseComponent = __require("Components/BaseComponent")
    
    local UI = __require("Utilities/Instance")
    
    local Animation = __require("Utilities/Tween")
    
    local Icons = __require("Utilities/Icons")
    
    local Theme = __require("Core/Theme")
    
    local UserInputService = game:GetService("UserInputService")
    
    local Button = {}
    
    export type Config = BaseComponent.Config & {
        Description: string?,
        Icon: string?,
        Callback: (() -> ())?,
    }
    
    export type ButtonObject = BaseComponent.ComponentObject & {
        Description: string?,
        Icon: string?,
    
        SetName: (ButtonObject, string) -> (),
        SetDescription: (ButtonObject, string?) -> (),
        SetIcon: (ButtonObject, string?) -> (),
        SetCallback: (ButtonObject, (() -> ())?) -> (),
        Fire: (ButtonObject) -> boolean,
    }
    
    function Button.new(
        Config: Config,
        Parent: Instance,
        Palette: Theme.Palette
    ): ButtonObject
    
        -- Validate configuration before creating instances.
    
        assert(
            type(Config) == "table"
                and type(Config.Name) == "string"
                and #Config.Name > 0,
            "[AstralFlow] Button requires a valid name"
        )
    
        assert(
            Config.Description == nil
                or type(Config.Description) == "string",
            "[AstralFlow] Description must be a string"
        )
    
        assert(
            Config.Icon == nil
                or type(Config.Icon) == "string",
            "[AstralFlow] Icon must be a string"
        )
    
        assert(
            Config.Callback == nil
                or type(Config.Callback) == "function",
            "[AstralFlow] Callback must be a function"
        )
    
        assert(
            Config.Enabled == nil
                or type(Config.Enabled) == "boolean",
            "[AstralFlow] Enabled must be a boolean"
        )
    
        assert(
            Config.Visible == nil
                or type(Config.Visible) == "boolean",
            "[AstralFlow] Visible must be a boolean"
        )
    
        -- Root button
    
        local Root = UI.Create("TextButton", {
            Name = Config.Name .. "Button",
    
            Size = UDim2.new(1, 0, 0, 42),
    
            BackgroundColor3 = Palette.Input,
            BorderSizePixel = 0,
    
            Text = "",
            AutoButtonColor = false,
    
            ClipsDescendants = true,
            Selectable = true,
        }, Parent) :: TextButton
    
        UI.Corner(Root, 7)
    
        local Stroke = UI.Stroke(
            Root,
            Palette.Border,
            1,
            0.2
        )
    
        -- Left icon
    
        local Icon = UI.Create("ImageLabel", {
            Name = "Icon",
    
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 12, 0.5, 0),
            Size = UDim2.fromOffset(18, 18),
    
            BackgroundTransparency = 1,
    
            ImageColor3 = Palette.Accent,
            ScaleType = Enum.ScaleType.Fit,
    
            Visible = false,
            Active = false,
        }, Root) :: ImageLabel
    
        -- Text container
    
        local TextContainer = UI.Create("Frame", {
            Name = "TextContainer",
    
            Position = UDim2.fromOffset(12, 0),
            Size = UDim2.new(1, -44, 1, 0),
    
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Active = false,
        }, Root) :: Frame
    
        -- Title
    
        local Title = UI.Create("TextLabel", {
            Name = "Title",
    
            Size = UDim2.fromScale(1, 1),
    
            BackgroundTransparency = 1,
    
            Text = Config.Name,
            TextColor3 = Palette.Text,
            TextSize = 13,
    
            Font = Enum.Font.GothamMedium,
    
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Active = false,
        }, TextContainer) :: TextLabel
    
        -- Description
    
        local Description = UI.Create("TextLabel", {
            Name = "Description",
    
            Position = UDim2.fromOffset(0, 29),
            Size = UDim2.new(1, 0, 0, 16),
    
            BackgroundTransparency = 1,
    
            Text = Config.Description or "",
            TextColor3 = Palette.Muted,
            TextSize = 11,
    
            Font = Enum.Font.Gotham,
    
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
    
            Visible = false,
            Active = false,
        }, TextContainer) :: TextLabel
    
        -- Right arrow
    
        local ArrowData = Icons.Get("chevron-right")
    
        local Arrow = UI.Create("ImageLabel", {
            Name = "Arrow",
    
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -12, 0.5, 0),
            Size = UDim2.fromOffset(16, 16),
    
            BackgroundTransparency = 1,
    
            Image = if ArrowData
                then ArrowData.Image
                else "",
    
            ImageRectSize = if ArrowData
                then ArrowData.ImageRectSize
                else Vector2.zero,
    
            ImageRectOffset = if ArrowData
                then ArrowData.ImageRectOffset
                else Vector2.zero,
    
            ImageColor3 = Palette.Muted,
            ScaleType = Enum.ScaleType.Fit,
    
            Visible = ArrowData ~= nil,
            Active = false,
        }, Root) :: ImageLabel
    
        -- Shared component foundation
    
        local Object = BaseComponent.new(
            Config,
            "Button",
            Root,
            Palette
        ) :: any
    
        Object.Description = Config.Description
        Object.Icon = Config.Icon
    
        local Callback = Config.Callback
    
        local Hovered = false
        local Pressed = false
    
        local PressInput: InputObject? = nil
    
        -- Layout management
    
        local CompactHost = UI.CompactHost(Parent)
        local function UpdateLayout()
            local Compact = CompactHost ~= nil and CompactHost:GetAttribute("AstralFlowCompact") == true
            if Object:IsDestroyed() then return end
    
            local HasDescription =
                Object.Description ~= nil
                and Object.Description ~= ""
    
            local HasIcon = Icon.Visible
    
            local TextOffset = if HasIcon
                then 38
                else 12
    
            Root.Size = UDim2.new(
                1, 0, 0,
                if HasDescription then 58 else (if Compact then 48 else 42)
            )
    
            TextContainer.Position =
                UDim2.fromOffset(TextOffset, 0)
    
            TextContainer.Size = UDim2.new(
                1, -TextOffset - 32,
                1, 0
            )
    
            Title.Position = if HasDescription
                then UDim2.fromOffset(0, 10)
                else UDim2.fromOffset(0, 0)
    
            Title.Size = if HasDescription
                then UDim2.new(1, 0, 0, 18)
                else UDim2.fromScale(1, 1)
    
            Description.Visible = HasDescription
        end
    
        -- Visual state management
    
        local function UpdateVisual(Animated: boolean)
            if Object:IsDestroyed() then return end
    
            local Colors = Object:GetPalette()
            local Enabled = Object:IsEnabled()
    
            local BackgroundColor = if not Enabled
                then Colors.Input
                elseif Pressed
                    then Colors.Hover:Lerp(Colors.Accent, 0.16)
                elseif Hovered
                    then Colors.Hover
                else Colors.Input
    
            local BorderColor = if Enabled
                and (Hovered or Pressed)
                then Colors.Accent:Lerp(Colors.Border, 0.45)
                else Colors.Border
    
            local function Apply(
                Target: Instance,
                Properties: Animation.Properties
            )
                if Animated then
                    Animation.Play(
                        Target,
                        Properties,
                        "Fast"
                    )
                else
                    Animation.Cancel(Target)
    
                    for Property, Value in pairs(Properties) do
                        (Target :: any)[Property] = Value
                    end
                end
            end
    
            Apply(Root, {
                BackgroundColor3 = BackgroundColor,
            })
    
            Apply(Stroke, {
                Color = BorderColor,
            })
    
            Apply(Title, {
                TextColor3 = if Enabled
                    then Colors.Text
                    else Colors.Muted,
            })
    
            Apply(Description, {
                TextColor3 = Colors.Muted,
                TextTransparency = if Enabled
                    then 0
                    else 0.35,
            })
    
            Apply(Icon, {
                ImageColor3 = if Enabled
                    then Colors.Accent
                    else Colors.Muted,
            })
    
            Apply(Arrow, {
                ImageColor3 = if Enabled and Hovered
                    then Colors.Accent
                    else Colors.Muted,
    
                ImageTransparency = if Enabled
                    then 0
                    else 0.35,
            })
        end
    
        -- Button-specific public methods
    
        function Object:SetName(Name: string)
            if self:IsDestroyed() then return end
    
            assert(
                type(Name) == "string" and #Name > 0,
                "[AstralFlow] Invalid button name"
            )
    
            self.Name = Name
    
            Root.Name = Name .. "Button"
            Title.Text = Name
        end
    
        function Object:SetDescription(Value: string?)
            if self:IsDestroyed() then return end
    
            assert(
                Value == nil or type(Value) == "string",
                "[AstralFlow] Description must be a string"
            )
    
            self.Description = Value
    
            Description.Text = Value or ""
    
            UpdateLayout()
        end
    
        function Object:SetIcon(Value: string?)
            if self:IsDestroyed() then return end
    
            assert(
                Value == nil or type(Value) == "string",
                "[AstralFlow] Icon must be a string"
            )
    
            self.Icon = Value
    
            local Data = Icons.Get(Value)
    
            Icon.Image = if Data
                then Data.Image
                else ""
    
            Icon.ImageRectSize = if Data
                then Data.ImageRectSize
                else Vector2.zero
    
            Icon.ImageRectOffset = if Data
                then Data.ImageRectOffset
                else Vector2.zero
    
            Icon.Visible = Data ~= nil
    
            UpdateLayout()
        end
    
        function Object:SetCallback(Value: (() -> ())?)
            if self:IsDestroyed() then return end
    
            assert(
                Value == nil or type(Value) == "function",
                "[AstralFlow] Callback must be a function"
            )
    
            Callback = Value
        end
    
        function Object:Fire(): boolean
            return self:_invoke(Callback)
        end
    
        -- Theme integration
    
        Object:_setThemeHandler(function()
            UpdateVisual(false)
        end)
    
        -- Enabled state integration
    
        Object:_setEnabledHandler(function(Enabled: boolean)
            Root.Interactable = Enabled
            Root.Selectable = Enabled
    
            if not Enabled then
                Hovered = false
                Pressed = false
                PressInput = nil
            end
    
            UpdateVisual(true)
        end)
    
        -- Hover events
    
        Object:_trackConnection(
            Root.MouseEnter:Connect(function()
                if not Object:IsEnabled() then return end
    
                Hovered = true
    
                UpdateVisual(true)
            end)
        )
    
        Object:_trackConnection(
            Root.MouseLeave:Connect(function()
                Hovered = false
                Pressed = false
    
                UpdateVisual(true)
            end)
        )
    
        -- Mouse and touch press feedback
    
        Object:_trackConnection(
            Root.InputBegan:Connect(function(Input)
                if not Object:IsEnabled() then return end
    
                if Input.UserInputType
                    == Enum.UserInputType.MouseButton1
                    or Input.UserInputType
                    == Enum.UserInputType.Touch
                then
                    PressInput = Input
                    Pressed = true
    
                    UpdateVisual(true)
                end
            end)
        )
    
        -- Release even when the pointer leaves the button.
    
        Object:_trackConnection(
            UserInputService.InputEnded:Connect(function(Input)
                if PressInput == nil then return end
    
                if Input == PressInput
                    or (
                        PressInput.UserInputType
                            == Enum.UserInputType.MouseButton1
                        and Input.UserInputType
                            == Enum.UserInputType.MouseButton1
                    )
                then
                    PressInput = nil
                    Pressed = false
    
                    UpdateVisual(true)
                end
            end)
        )
    
        -- Activated supports mouse, touch and gamepad.
    
        Object:_trackConnection(
            Root.Activated:Connect(function()
                if not Object:IsEnabled() then return end
    
                Pressed = false
                PressInput = nil
    
                UpdateVisual(true)
    
                Object:Fire()
            end)
        )
    
        -- Release the user callback during destruction.
    
        local BaseDestroy = Object._dispose
    
        function Object:_dispose(DestroyRoot: boolean)
            Callback = nil
            PressInput = nil
    
            BaseDestroy(self, DestroyRoot)
        end
    
        -- Initial layout and appearance
    
        if CompactHost then
            Object:_trackConnection(CompactHost:GetAttributeChangedSignal("AstralFlowCompact"):Connect(function()
                if not Object:IsDestroyed() then UpdateLayout() end
            end))
        end
        Object:SetIcon(Config.Icon)
        Object:SetDescription(Config.Description)
    
        UpdateVisual(false)
    
        return Object :: ButtonObject
    end
    
    return Button
end

-- Module: Components/ColorPicker
__modules["Components/ColorPicker"] = function()
    
    -- AstralFlow UI | Stage 10.4.6 — API and lifecycle integration
    local UserInputService = game:GetService("UserInputService")
    local RunService = game:GetService("RunService")
    local Dialog = __require("Overlays/Dialog")
    local BaseComponent = __require("Components/BaseComponent")
    local ValueModel = __require("Core/ColorPickerValue")
    local Theme = __require("Core/Theme")
    local UI = __require("Utilities/Instance")
    local Icons = __require("Utilities/Icons")
    local Animation = __require("Utilities/Tween")
    local TextEntry = __require("Utilities/TextEntry")
    
    local ColorPicker = {}
    local InteractionManager=__require("Core/InteractionManager")
    export type Config = ValueModel.Config
    export type ColorPickerObject = BaseComponent.ComponentObject & {
        Description: string?,
        Icon: string?,
        GetValue: (ColorPickerObject) -> Color3,
        GetDefault: (ColorPickerObject) -> Color3,
        SetValue: (ColorPickerObject, Color3, boolean?) -> boolean,
        Reset: (ColorPickerObject, boolean?) -> boolean,
        GetRGB: (ColorPickerObject) -> (number, number, number),
        SetRGB: (ColorPickerObject, number, number, number, boolean?) -> boolean,
        GetHSV: (ColorPickerObject) -> (number, number, number),
        SetHSV: (ColorPickerObject, number, number, number, boolean?) -> boolean,
        GetHex: (ColorPickerObject) -> string,
        SetHex: (ColorPickerObject, string, boolean?) -> boolean,
        Open: (ColorPickerObject) -> boolean,
        Close: (ColorPickerObject) -> boolean,
        Toggle: (ColorPickerObject) -> boolean,
        IsOpen: (ColorPickerObject) -> boolean,
        SetName: (ColorPickerObject, string) -> (),
        SetDescription: (ColorPickerObject, string?) -> (),
        SetIcon: (ColorPickerObject, string?) -> (),
        SetCallback: (ColorPickerObject, ValueModel.Callback?) -> (),
    }
    
    local PANEL_HEIGHT = 218
    local function Text(Parent: Instance, Name: string, Caption: string, Pos: UDim2, Size: UDim2): TextLabel
        return UI.Create("TextLabel", {Name=Name, Text=Caption, Position=Pos, Size=Size,
            BackgroundTransparency=1, Font=Enum.Font.Gotham, TextSize=12,
            TextTruncate=Enum.TextTruncate.AtEnd}, Parent) :: TextLabel
    end
    
    function ColorPicker.new(Config: Config, Parent: Instance, Palette: Theme.Palette): ColorPickerObject
        ValueModel.ValidateConfig(Config)
        local Model = ValueModel.new(Config)
        local Callback = Config.Callback
        Model:SetCallback(nil)
        local Root = UI.Create("Frame", {Name=Config.Name.."ColorPicker", Size=UDim2.new(1,0,0,42),
            BackgroundColor3=Palette.Input, BorderSizePixel=0, ClipsDescendants=true}, Parent) :: Frame
        UI.Corner(Root,7)
        local Stroke = UI.Stroke(Root,Palette.Border,1,0.2)
        local Header = UI.Create("TextButton",{Name="Header",Size=UDim2.new(1,0,0,42),
            BackgroundTransparency=1,Text="",AutoButtonColor=false},Root) :: TextButton
        local Icon = UI.Create("ImageLabel",{Name="Icon",Position=UDim2.new(0,12,0.5,-9),
            Size=UDim2.fromOffset(18,18),BackgroundTransparency=1,Visible=false},Header) :: ImageLabel
        local Title = Text(Header,"Title",Config.Name,UDim2.fromOffset(12,0),UDim2.new(1,-104,1,0))
        Title.Font=Enum.Font.GothamMedium
        Title.TextSize=13
        Title.TextXAlignment=Enum.TextXAlignment.Left
        local Description=Text(Header,"Description",Config.Description or "",UDim2.fromOffset(12,29),UDim2.new(1,-104,0,18))
        Description.TextSize=11
        Description.TextXAlignment=Enum.TextXAlignment.Left
        local Preview=UI.Create("Frame",{Name="Preview",Position=UDim2.new(1,-72,0.5,-13),
            Size=UDim2.fromOffset(42,26),BorderSizePixel=0},Header) :: Frame
        UI.Corner(Preview,5)
        local PreviewStroke=UI.Stroke(Preview,Palette.Border,1,0)
        local Arrow=UI.Create("ImageLabel",{Name="Arrow",AnchorPoint=Vector2.new(.5,.5),
            Position=UDim2.new(1,-16,.5,0),Size=UDim2.fromOffset(16,16),
            BackgroundTransparency=1,ImageColor3=Palette.Muted,ScaleType=Enum.ScaleType.Fit,
            Active=false},Header) :: ImageLabel
        local ArrowData=Icons.Get("chevron-down")
        if ArrowData then
            Arrow.Image=ArrowData.Image
            Arrow.ImageRectSize=ArrowData.ImageRectSize
            Arrow.ImageRectOffset=ArrowData.ImageRectOffset
        end
        local Panel=UI.Create("Frame",{Name="Panel",Position=UDim2.fromOffset(0,42),
            Size=UDim2.new(1,0,0,PANEL_HEIGHT),BackgroundTransparency=1},Root) :: Frame
        local Divider=UI.Create("Frame",{Name="Divider",Position=UDim2.fromOffset(12,0),
            Size=UDim2.new(1,-24,0,1),BorderSizePixel=0},Panel) :: Frame
        local SV=UI.Create("Frame",{Name="SaturationValue",Position=UDim2.fromOffset(12,10),
            Size=UDim2.new(1,-52,0,132),BorderSizePixel=0,ClipsDescendants=true},Panel) :: Frame
        UI.Corner(SV,5)
        local White=UI.Create("Frame",{Name="SaturationGradient",Size=UDim2.fromScale(1,1),
            BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0},SV) :: Frame
        UI.Corner(White,5)
        UI.Create("UIGradient",{Transparency=NumberSequence.new(0,1)},White)
        local Black=UI.Create("Frame",{Name="ValueGradient",Size=UDim2.fromScale(1,1),
            BackgroundColor3=Color3.new(),BorderSizePixel=0},SV) :: Frame
        UI.Corner(Black,5)
        UI.Create("UIGradient",{Rotation=90,Transparency=NumberSequence.new(1,0)},Black)
        local Marker=UI.Create("Frame",{Name="Marker",AnchorPoint=Vector2.new(.5,.5),
            Size=UDim2.fromOffset(12,12),BackgroundTransparency=1,ZIndex=4},SV) :: Frame
        UI.Corner(Marker,6)
        UI.Stroke(Marker,Color3.new(1,1,1),2,0)
        local Hue=UI.Create("Frame",{Name="Hue",Position=UDim2.new(1,-32,0,10),
            Size=UDim2.fromOffset(20,132),BackgroundColor3=Color3.new(1,1,1),
            BorderSizePixel=0,ClipsDescendants=true},Panel) :: Frame
        UI.Corner(Hue,4)
        local Keys={}
        for I=0,6 do table.insert(Keys,ColorSequenceKeypoint.new(I/6,Color3.fromHSV(I/6,1,1))) end
        UI.Create("UIGradient",{Rotation=90,Color=ColorSequence.new(Keys)},Hue)
        local HueMarker=UI.Create("Frame",{Name="Marker",AnchorPoint=Vector2.new(.5,.5),
            Size=UDim2.new(1,-4,0,3),BackgroundColor3=Color3.new(1,1,1),
            BorderSizePixel=0,ZIndex=4,Active=false},Hue) :: Frame
        UI.Corner(HueMarker,1)
        UI.Stroke(HueMarker,Color3.new(0,0,0),1,.2)
        local function FieldBox(Name: string, Position: UDim2, Size: UDim2): TextBox
            local F=UI.Create("TextBox",{Name=Name,Position=Position,Size=Size,
                BackgroundColor3=Palette.Surface,TextColor3=Palette.Text,BorderSizePixel=0,
                Text="",Font=Enum.Font.Gotham,TextSize=12,ClearTextOnFocus=false,
                MultiLine=false,TextEditable=false,Selectable=false},Panel) :: TextBox
            UI.Corner(F,5)
            return F
        end
        local Fields: {TextBox}={}
        for I,Name in {"R","G","B"} do
            table.insert(Fields,FieldBox(Name,UDim2.new((I-1)/3,12-(I-1)*8,0,150),UDim2.new(1/3,-10,0,26)))
        end
        local Hex=FieldBox("Hex",UDim2.fromOffset(12,182),UDim2.new(1,-92,0,26))
        local AllFields={Fields[1],Fields[2],Fields[3],Hex}
        local Reset=UI.Create("TextButton",{Name="Reset",Text="Reset",Font=Enum.Font.GothamMedium,
            TextSize=12,Position=UDim2.new(1,-74,0,182),Size=UDim2.fromOffset(62,26),
            BorderSizePixel=0,AutoButtonColor=false},Panel) :: TextButton
        UI.Corner(Reset,5)
        local Object=BaseComponent.new(Config,"ColorPicker",Root,Palette) :: any
        Object.Description=Config.Description
        Object.Icon=Config.Icon
        local Opened=false
        local Editing: TextBox?=nil
        local function RestoreField(F: TextBox)
            local R,G,B=Model:GetRGB()
            local Values={R=R,G=G,B=B}
            F.Text=if F==Hex then Model:GetHex() else F.Name..": "..tostring(Values[F.Name])
        end
        local function CancelEdit()
            local F=Editing
            Editing=nil
            if F then
                RestoreField(F)
                if F:IsFocused() then F:ReleaseFocus(false) end
            end
            -- Deferred Focused signals must not leave a hidden TextBox focused.
            for _,Box in AllFields do
                if Box:IsFocused() then Box:ReleaseFocus(false) end
            end
        end
        local HeaderHeight=42
        type DragKind = "SV" | "Hue"
        local Drag: {Kind: DragKind, Owner: any, Touch: boolean}? = nil
        local function CancelDrag(): boolean
            if not Drag then return false end
            Drag=nil
            InteractionManager.Release(Object)
            return true
        end
        local CompactHost = UI.CompactHost(Parent)
        local function Layout(Animated: boolean)
            local Compact = CompactHost ~= nil and CompactHost:GetAttribute("AstralFlowCompact") == true
            local HasDescription=Object.Description~=nil and Object.Description~=""
            HeaderHeight=if HasDescription then 58 else (if Compact then 48 else 42)
            local PanelHeight=if Compact then 254 else PANEL_HEIGHT
            Panel.Size=UDim2.new(1,0,0,PanelHeight)
            SV.Size=UDim2.new(1,if Compact then -76 else -52,0,132)
            Hue.Position=UDim2.new(1,if Compact then -56 else -32,0,10)
            Hue.Size=UDim2.fromOffset(if Compact then 44 else 20,132)
            for _,F in Fields do F.Size=UDim2.new(1/3,-10,0,if Compact then 44 else 26) end
            Hex.Position=UDim2.fromOffset(12,if Compact then 200 else 182)
            Hex.Size=UDim2.new(1,-92,0,if Compact then 44 else 26)
            Reset.Position=UDim2.new(1,-74,0,if Compact then 200 else 182)
            Reset.Size=UDim2.fromOffset(62,if Compact then 44 else 26)
            Header.Size=UDim2.new(1,0,0,HeaderHeight)
            Panel.Position=UDim2.fromOffset(0,HeaderHeight)
            local Left=if Icon.Visible then 38 else 12
            Title.Position=UDim2.fromOffset(Left,if HasDescription then 10 else 0)
            Title.Size=UDim2.new(1,-Left-82,0,if HasDescription then 18 else HeaderHeight)
            Description.Position=UDim2.fromOffset(Left,29)
            Description.Size=UDim2.new(1,-Left-82,0,18)
            Description.Visible=HasDescription
            local Size=UDim2.new(1,0,0,HeaderHeight+(if Opened then PanelHeight else 0))
            Animation.Cancel(Root)
            if Animated then Animation.Play(Root,{Size=Size},"Normal") else Root.Size=Size end
            Arrow.Rotation=if Opened then 180 else 0
            -- Keep the panel mounted for the closing animation; clipping hides it.
            if not Opened then CancelDrag(); CancelEdit() end
            Panel.Interactable=Opened and Object:IsEnabled()
            Reset.Selectable=Opened and Object:IsEnabled()
            for _,F in AllFields do
                F.TextEditable=Opened and Object:IsEnabled()
                F.Interactable=F.TextEditable
                F.Selectable=F.TextEditable
            end
        end
        local function Refresh()
            local H,S,V=Model:GetHSV()
            Preview.BackgroundColor3=Model:GetValue()
            SV.BackgroundColor3=Color3.fromHSV(H,1,1)
            Marker.Position=UDim2.fromScale(S,1-V)
            HueMarker.Position=UDim2.fromScale(.5,H)
            for _,F in AllFields do if F~=Editing then RestoreField(F) end end
        end
        local function Style()
            local C=Object:GetPalette()
            local Enabled=Object:IsEnabled()
            Root.BackgroundColor3=C.Input
            Stroke.Color=C.Border
            PreviewStroke.Color=C.Border
            Title.TextColor3=if Enabled then C.Text else C.Muted
            Description.TextColor3=C.Muted
            Icon.ImageColor3=if Enabled then C.Accent else C.Muted
            Arrow.ImageColor3=C.Muted
            Divider.BackgroundColor3=C.Border
            for _,F in Fields do F.BackgroundColor3=C.Surface; F.TextColor3=C.Text end
            Hex.BackgroundColor3=C.Surface; Hex.TextColor3=C.Text
            Reset.BackgroundColor3=C.Surface; Reset.TextColor3=C.Text
            Header.Interactable=Enabled
            Header.Selectable=Enabled
        end
        local function CanOpen(): boolean
            local A: Instance?=Root
            while A do
                if A:IsA("GuiObject") and not A.Visible then return false end
                if A:IsA("ScreenGui") and not A.Enabled then return false end
                A=A.Parent
            end
            return true
        end
        local function Changed(Result: boolean, Silent: boolean?): boolean
            Refresh()
            if Result and not Silent then Object:_invokeCallback(Callback,Model:GetValue()) end
            return Result
        end
        function Object:GetValue() return Model:GetValue() end
        function Object:GetDefault() return Model:GetDefault() end
        function Object:GetRGB() return Model:GetRGB() end
        function Object:GetHSV() return Model:GetHSV() end
        function Object:GetHex() return Model:GetHex() end
        local function ValidateSilent(Silent: boolean?)
            assert(Silent==nil or type(Silent)=="boolean","[AstralFlow] Invalid Silent")
        end
        function Object:SetValue(Value: Color3,Silent: boolean?)
            if self:IsDestroyed() then return false end
            ValidateSilent(Silent)
            return Changed(Model:SetValue(Value,true),Silent)
        end
        function Object:SetRGB(R: number,G: number,B: number,Silent: boolean?)
            if self:IsDestroyed() then return false end
            ValidateSilent(Silent)
            return Changed(Model:SetRGB(R,G,B,true),Silent)
        end
        function Object:SetHSV(H: number,S: number,V: number,Silent: boolean?)
            if self:IsDestroyed() then return false end
            ValidateSilent(Silent)
            return Changed(Model:SetHSV(H,S,V,true),Silent)
        end
        function Object:SetHex(Value: string,Silent: boolean?)
            if self:IsDestroyed() then return false end
            ValidateSilent(Silent)
            return Changed(Model:SetHex(Value,true),Silent)
        end
        function Object:Reset(Silent: boolean?)
            if self:IsDestroyed() then return false end
            ValidateSilent(Silent)
            return Changed(Model:Reset(true),Silent)
        end
        local function CanEdit(): boolean
            return not Object:IsDestroyed() and Opened and Object:IsEnabled()
                and CanOpen() and not Dialog._hasMountedModal()
        end
        -- Internal edit seams used by both FocusLost and regression tests.
        function Object:_commitColorField(Name: string, TextValue: string): boolean
            if not CanEdit() then return false end
            local Value=string.match(TextValue,"^%s*(.-)%s*$") or ""
            if Name=="Hex" then
                if not string.match(Value,"^#?%x%x%x%x%x%x$") then Refresh(); return false end
                local Normalized="#"..string.upper(string.gsub(Value,"^#",""))
                if Normalized==Model:GetHex() then Refresh(); return false end
                return Object:SetHex(Value)
            end
            if Name~="R" and Name~="G" and Name~="B" then return false end
            if not string.match(Value,"^%d+$") then Refresh(); return false end
            local N=tonumber(Value)
            if not N or N>255 then Refresh(); return false end
            local R,G,B=Model:GetRGB()
            local Color=Model:GetValue()
            if (Name=="R" and R==N) or (Name=="G" and G==N) or (Name=="B" and B==N) then
                Refresh(); return false
            end
            -- Preserve full-precision values in the two untouched channels.
            return Object:SetValue(Color3.new(if Name=="R" then N/255 else Color.R,
                if Name=="G" then N/255 else Color.G,if Name=="B" then N/255 else Color.B))
        end
        function Object:_isColorEditing(): boolean return Editing~=nil end
        -- Internal interaction seams shared by real input and regression tests.
        local function CanDrag(): boolean
            return not Object:IsDestroyed() and Opened and Object:IsEnabled()
                and CanOpen() and not Dialog._hasMountedModal()
        end
        local function ApplyPointer(Kind: DragKind, Position: Vector2): boolean
            local Target=if Kind=="SV" then SV else Hue
            local Size=Target.AbsoluteSize
            if Size.X<=0 or Size.Y<=0 then return false end
            local X=math.clamp((Position.X-Target.AbsolutePosition.X)/Size.X,0,1)
            local Y=math.clamp((Position.Y-Target.AbsolutePosition.Y)/Size.Y,0,1)
            local H,S,V=Model:GetHSV()
            if Kind=="SV" then Object:SetHSV(H,X,1-Y) else Object:SetHSV(Y,S,V) end
            return true
        end
        function Object:_beginColorDrag(Kind: DragKind, Owner: any, Touch: boolean, Position: Vector2): boolean
            if Drag or InteractionManager.IsBusy() or not CanDrag() or (Kind~="SV" and Kind~="Hue") then return false end
            local Target=if Kind=="SV" then SV else Hue
            if Target.AbsoluteSize.X<=0 or Target.AbsoluteSize.Y<=0 then return false end
            if Editing then
                local F=Editing
                local Draft=F.Text
                CancelEdit()
                Object:_commitColorField(F.Name,Draft)
                if not CanDrag() or InteractionManager.IsBusy() then return false end
            end
            if not InteractionManager.Claim(Object,Owner,Touch,function() CancelDrag() end,CanDrag) then return false end
            Drag={Kind=Kind,Owner=Owner,Touch=Touch}
            -- Preserve mouse behavior: both mouse and touch color gestures
            -- lock the containing scroll frames until their lease ends.
            if not InteractionManager.LockScrolling(Object,Root) then
                CancelDrag()
                return false
            end
            ApplyPointer(Kind,Position)
            return true
        end
        function Object:_moveColorDrag(Owner: any, IsMouseMovement: boolean, Position: Vector2): boolean
            if not Drag then return false end
            if not CanDrag() then CancelDrag(); return false end
            if not InteractionManager.MatchesMove(Object,Owner,IsMouseMovement) then return false end
            return ApplyPointer(Drag.Kind,Position)
        end
        function Object:_endColorDrag(Owner: any, IsMouseRelease: boolean): boolean
            if not Drag then return false end
            if not InteractionManager.MatchesEnd(Object,Owner,IsMouseRelease) then return false end
            return CancelDrag()
        end
        function Object:_isColorDragging(): boolean return Drag~=nil end
        function Object:IsOpen() return not self:IsDestroyed() and Opened end
        function Object:Open()
            if self:IsDestroyed() or not CanOpen() or not self:IsEnabled() or Opened or Dialog._hasMountedModal() then return false end
            Opened=true; Layout(true); return true
        end
        function Object:Close()
            if not self:IsOpen() then return false end
            Opened=false; Layout(true); return true
        end
        function Object:Toggle() if Opened then return self:Close() else return self:Open() end end
        function Object:SetName(Name: string)
            if self:IsDestroyed() then return end
            assert(type(Name)=="string" and #Name>0,"[AstralFlow] Invalid name")
            self.Name=Name; Root.Name=Name.."ColorPicker"; Title.Text=Name
        end
        function Object:SetDescription(Value: string?)
            if self:IsDestroyed() then return end
            assert(Value==nil or type(Value)=="string","[AstralFlow] Invalid description")
            self.Description=Value; Description.Text=Value or ""; Layout(false)
        end
        function Object:SetIcon(Value: string?)
            if self:IsDestroyed() then return end
            assert(Value==nil or type(Value)=="string","[AstralFlow] Invalid icon")
            self.Icon=Value
            local Data=Icons.Get(Value)
            Icon.Image=if Data then Data.Image else ""
            Icon.ImageRectSize=if Data then Data.ImageRectSize else Vector2.zero
            Icon.ImageRectOffset=if Data then Data.ImageRectOffset else Vector2.zero
            Icon.Visible=Data~=nil
            Layout(false)
        end
        function Object:SetCallback(Value: ValueModel.Callback?)
            if self:IsDestroyed() then return end
            assert(Value==nil or type(Value)=="function","[AstralFlow] Invalid Callback")
            Callback=Value
        end
        function Object:SetVisible(Visible: boolean)
            BaseComponent.SetVisible(self,Visible)
            if not self:IsDestroyed() and not Visible then Opened=false; Layout(false) end
        end
        function Object:_dispose(DestroyRoot: boolean)
            if self:IsDestroyed() then return end
            Opened=false; CancelDrag(); CancelEdit(); Callback=nil; Model:Destroy()
            BaseComponent._dispose(self,DestroyRoot)
        end
        Object:_setThemeHandler(Style)
        Object:_setEnabledHandler(function(Enabled: boolean)
            if not Enabled then Opened=false end
            Layout(false); Style()
        end)
        Object:_trackConnection(Header.Activated:Connect(function()
            if not Dialog._hasMountedModal() then Object:Toggle() end
        end))
        Object:_trackConnection(Reset.Activated:Connect(function()
            if CanEdit() then Object:Reset() end
        end))
        for _,F in AllFields do
            Object:_trackConnection(F.Focused:Connect(function()
                if not F:IsFocused() then return end
                if not CanEdit() then F:ReleaseFocus(false); return end
                CancelDrag()
                if Editing and Editing~=F then RestoreField(Editing) end
                Editing=F
                if F~=Hex then
                    local R,G,B=Model:GetRGB()
                    F.Text=tostring(({R=R,G=G,B=B})[F.Name])
                end
            end))
            Object:_trackConnection(F.FocusLost:Connect(function()
                if Editing~=F then return end
                Editing=nil
                local Draft=F.Text
                if CanEdit() then Object:_commitColorField(F.Name,Draft) end
                if not Object:IsDestroyed() then RestoreField(F) end
            end))
            TextEntry.Watch(F,CanEdit,CancelEdit,function(Connection)
                Object:_trackConnection(Connection)
            end)
        end
        local function Point(Input: InputObject): Vector2
            return Vector2.new(Input.Position.X,Input.Position.Y)
        end
        local function Begin(Kind: DragKind, Input: InputObject)
            local T=Input.UserInputType
            if T==Enum.UserInputType.MouseButton1 or T==Enum.UserInputType.Touch then
                Object:_beginColorDrag(Kind,Input,T==Enum.UserInputType.Touch,Point(Input))
            end
        end
        local function Hitbox(Target: Frame, Kind: DragKind)
            local Hit=UI.Create("TextButton",{Name="DragHitbox",Size=UDim2.fromScale(1,1),
                BackgroundTransparency=1,Text="",AutoButtonColor=false,ZIndex=5,
                Active=true,Selectable=false},Target) :: TextButton
            Object:_trackConnection(Hit.InputBegan:Connect(function(Input) Begin(Kind,Input) end))
        end
        Hitbox(SV,"SV")
        Hitbox(Hue,"Hue")
        Object:_trackConnection(UserInputService.InputChanged:Connect(function(Input)
            if Input.UserInputType==Enum.UserInputType.MouseMovement or Input.UserInputType==Enum.UserInputType.Touch then
                Object:_moveColorDrag(Input,Input.UserInputType==Enum.UserInputType.MouseMovement,Point(Input))
            end
        end))
        Object:_trackConnection(UserInputService.InputEnded:Connect(function(Input)
            Object:_endColorDrag(Input,Input.UserInputType==Enum.UserInputType.MouseButton1)
        end))
        Object:_trackConnection(UserInputService.WindowFocusReleased:Connect(function() CancelEdit() end))
        Object:_trackConnection(RunService.Heartbeat:Connect(function()
            if Editing and not CanEdit() then CancelEdit() end
        end))
        local A: Instance?=Root
        local function VisibilityChanged()
            if not CanOpen() and Opened then Opened=false; Layout(false) end
        end
        while A do
            if A:IsA("GuiObject") then
                Object:_trackConnection(A:GetPropertyChangedSignal("Visible"):Connect(VisibilityChanged))
            elseif A:IsA("ScreenGui") then
                Object:_trackConnection(A:GetPropertyChangedSignal("Enabled"):Connect(VisibilityChanged))
            end
            A=A.Parent
        end
        if CompactHost then
            Object:_trackConnection(CompactHost:GetAttributeChangedSignal("AstralFlowCompact"):Connect(function()
                if not Object:IsDestroyed() then CancelDrag(); Layout(false) end
            end))
        end
        Object:SetIcon(Config.Icon)
        Refresh()
        return Object :: ColorPickerObject
    end
    return ColorPicker
end

-- Module: Components/Divider
__modules["Components/Divider"] = function()
    
    -- AstralFlow UI | Components/Divider.lua
    
    local TextService = game:GetService("TextService")
    
    local BaseComponent = __require("Components/BaseComponent")
    
    local UI = __require("Utilities/Instance")
    
    local Theme = __require("Core/Theme")
    
    local Divider = {}
    
    export type Config = {
        Name: string?,
        Text: string?,
        Color: Color3?,
    
        Visible: boolean?,
        Enabled: boolean?,
    }
    
    export type DividerObject = BaseComponent.ComponentObject & {
        GetText: (DividerObject) -> string,
        SetText: (DividerObject, string) -> (),
    
        GetColor: (DividerObject) -> Color3,
        SetColor: (DividerObject, Color3?) -> (),
        ResetColor: (DividerObject) -> (),
    
        SetName: (DividerObject, string) -> (),
    }
    
    function Divider.new(
        Config: Config?,
        Parent: Instance,
        Palette: Theme.Palette
    ): DividerObject
    
        assert(
            Config == nil
                or type(Config) == "table",
            "[AstralFlow] Divider requires a configuration table"
        )
    
        local Settings: Config = Config or {}
    
        -- Configuration validation
    
        assert(
            Settings.Name == nil
                or (
                    type(Settings.Name) == "string"
                    and #Settings.Name > 0
                ),
            "[AstralFlow] Invalid Divider name"
        )
    
        assert(
            Settings.Text == nil
                or type(Settings.Text) == "string",
            "[AstralFlow] Text must be a string"
        )
    
        assert(
            Settings.Color == nil
                or typeof(Settings.Color) == "Color3",
            "[AstralFlow] Color must be a Color3"
        )
    
        assert(
            Settings.Visible == nil
                or type(Settings.Visible) == "boolean",
            "[AstralFlow] Visible must be a boolean"
        )
    
        assert(
            Settings.Enabled == nil
                or type(Settings.Enabled) == "boolean",
            "[AstralFlow] Enabled must be a boolean"
        )
    
        -- Private state
    
        local Name = Settings.Name or "Divider"
    
        local Text =
            if Settings.Text ~= nil
            then Settings.Text
            else Settings.Name or ""
    
        local ColorOverride = Settings.Color
    
        -- Root
    
        local Root = UI.Create("Frame", {
            Name = Name .. "Divider",
    
            Size = UDim2.new(1, 0, 0, 12),
    
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
    
            ClipsDescendants = true,
            Active = false,
        }, Parent) :: Frame
    
        -- Plain line
    
        local Line = UI.Create("Frame", {
            Name = "Line",
    
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.fromScale(0, 0.5),
            Size = UDim2.new(1, 0, 0, 1),
    
            BackgroundColor3 = Palette.Border,
            BorderSizePixel = 0,
    
            Active = false,
        }, Root) :: Frame
    
        -- Left line
    
        local LeftLine = UI.Create("Frame", {
            Name = "LeftLine",
    
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.fromScale(0, 0.5),
    
            Size = UDim2.new(0.5, 0, 0, 1),
    
            BackgroundColor3 = Palette.Border,
            BorderSizePixel = 0,
    
            Visible = false,
            Active = false,
        }, Root) :: Frame
    
        -- Right line
    
        local RightLine = UI.Create("Frame", {
            Name = "RightLine",
    
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.fromScale(1, 0.5),
    
            Size = UDim2.new(0.5, 0, 0, 1),
    
            BackgroundColor3 = Palette.Border,
            BorderSizePixel = 0,
    
            Visible = false,
            Active = false,
        }, Root) :: Frame
    
        -- Centered text
    
        local TextLabel = UI.Create("TextLabel", {
            Name = "TextLabel",
    
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
    
            Size = UDim2.fromOffset(0, 20),
    
            BackgroundTransparency = 1,
    
            Text = Text,
            TextColor3 = Palette.Muted,
            TextSize = 11,
    
            Font = Enum.Font.GothamMedium,
    
            TextTruncate = Enum.TextTruncate.AtEnd,
    
            Visible = false,
            Active = false,
        }, Root) :: TextLabel
    
        -- Base component
    
        local Object = BaseComponent.new({
            Name = Name,
            Visible = Settings.Visible,
            Enabled = Settings.Enabled,
        }, "Divider", Root, Palette) :: any
    
        -- Layout
    
        local function UpdateLayout()
            if Object:IsDestroyed() then return end
    
            local HasText = Text ~= ""
    
            Root.Size = UDim2.new(
                1, 0, 0,
                if HasText then 24 else 12
            )
    
            Line.Visible = not HasText
    
            LeftLine.Visible = HasText
            RightLine.Visible = HasText
            TextLabel.Visible = HasText
    
            if not HasText then return end
    
            local AvailableWidth =
                Root.AbsoluteSize.X
    
            local TextBounds = TextService:GetTextSize(
                Text,
                TextLabel.TextSize,
                TextLabel.Font,
                Vector2.new(100000, 20)
            )
    
            -- Keep enough room for the side lines.
    
            local TextWidth = math.min(
                math.ceil(TextBounds.X),
                math.max(0, AvailableWidth - 48)
            )
    
            TextLabel.Size = UDim2.fromOffset(
                TextWidth,
                20
            )
    
            local LineWidth = math.max(
                0,
                (AvailableWidth - TextWidth) / 2 - 8
            )
    
            LeftLine.Size = UDim2.fromOffset(
                LineWidth,
                1
            )
    
            RightLine.Size = UDim2.fromOffset(
                LineWidth,
                1
            )
        end
    
        -- Appearance
    
        local function UpdateColors()
            if Object:IsDestroyed() then return end
    
            local Colors = Object:GetPalette()
            local Enabled = Object:IsEnabled()
    
            local LineColor =
                if Enabled
                then ColorOverride or Colors.Border
                else Colors.Border
    
            local TextColor =
                if Enabled
                then ColorOverride or Colors.Muted
                else Colors.Muted
    
            Line.BackgroundColor3 = LineColor
            LeftLine.BackgroundColor3 = LineColor
            RightLine.BackgroundColor3 = LineColor
    
            TextLabel.TextColor3 = TextColor
    
            local Transparency =
                if Enabled then 0 else 0.45
    
            Line.BackgroundTransparency = Transparency
            LeftLine.BackgroundTransparency = Transparency
            RightLine.BackgroundTransparency = Transparency
    
            TextLabel.TextTransparency = Transparency
        end
    
        -- Text management
    
        function Object:GetText(): string
            return Text
        end
    
        function Object:SetText(NewText: string)
            if self:IsDestroyed() then return end
    
            assert(
                type(NewText) == "string",
                "[AstralFlow] Text must be a string"
            )
    
            Text = NewText
    
            TextLabel.Text = NewText
    
            UpdateLayout()
        end
    
        -- Color management
    
        function Object:GetColor(): Color3
            return ColorOverride
                or self:GetPalette().Border
        end
    
        function Object:SetColor(Color: Color3?)
            if self:IsDestroyed() then return end
    
            assert(
                Color == nil
                    or typeof(Color) == "Color3",
                "[AstralFlow] Color must be a Color3"
            )
    
            ColorOverride = Color
    
            UpdateColors()
        end
    
        function Object:ResetColor()
            self:SetColor(nil)
        end
    
        -- Registry name management
    
        function Object:SetName(NewName: string)
            if self:IsDestroyed() then return end
    
            assert(
                type(NewName) == "string"
                    and #NewName > 0,
                "[AstralFlow] Invalid Divider name"
            )
    
            self.Name = NewName
    
            Root.Name = NewName .. "Divider"
        end
    
        -- Theme integration
    
        Object:_setThemeHandler(function()
            UpdateColors()
        end)
    
        -- Enabled state integration
    
        Object:_setEnabledHandler(function()
            UpdateColors()
        end)
    
        -- Responsive layout
    
        Object:_trackConnection(
            Root:GetPropertyChangedSignal(
                "AbsoluteSize"
            ):Connect(function()
                UpdateLayout()
            end)
        )
    
        -- Initial appearance
    
        UpdateLayout()
        UpdateColors()
    
        return Object :: DividerObject
    end
    
    return Divider
end

-- Module: Components/Dropdown
__modules["Components/Dropdown"] = function()
    
    -- AstralFlow UI | Components/Dropdown.lua
    
    local BaseComponent = __require("Components/BaseComponent")
    
    local UI = __require("Utilities/Instance")
    
    local Icons = __require("Utilities/Icons")
    
    local Theme = __require("Core/Theme")
    
    local TextEntry = __require("Utilities/TextEntry")
    local Dialog = __require("Overlays/Dialog")
    
    local Dropdown = {}
    
    local OPTION_HEIGHT = 30
    local OPTION_GAP = 4
    local SEARCH_HEIGHT = 36
    
    export type Value = string | {string} | nil
    
    export type Config = BaseComponent.Config & {
        Description: string?,
        Icon: string?,
    
        Options: {string}?,
        Default: Value,
    
        Multi: boolean?,
        Searchable: boolean?,
    
        Placeholder: string?,
        MaxVisibleOptions: number?,
        CloseOnSelect: boolean?,
    
        Callback: ((Value) -> ())?,
    }
    
    export type DropdownObject = BaseComponent.ComponentObject & {
        Description: string?,
        Icon: string?,
    
        GetValue: (DropdownObject) -> Value,
        SetValue: (DropdownObject, Value, boolean?) -> boolean,
    
        Clear: (DropdownObject, boolean?) -> boolean,
        SelectAll: (DropdownObject, boolean?) -> boolean,
    
        GetOptions: (DropdownObject) -> {string},
        SetOptions: (DropdownObject, {string}, boolean?) -> boolean,
    
        AddOption: (DropdownObject, string) -> boolean,
        RemoveOption: (DropdownObject, string, boolean?) -> boolean,
        HasOption: (DropdownObject, string) -> boolean,
    
        Open: (DropdownObject) -> boolean,
        Close: (DropdownObject) -> boolean,
        Toggle: (DropdownObject) -> boolean,
        IsOpen: (DropdownObject) -> boolean,
    
        SetSearch: (DropdownObject, string) -> (),
        SetPlaceholder: (DropdownObject, string) -> (),
    
        SetName: (DropdownObject, string) -> (),
        SetDescription: (DropdownObject, string?) -> (),
        SetIcon: (DropdownObject, string?) -> (),
        SetCallback: (DropdownObject, ((Value) -> ())?) -> (),
    }
    
    type OptionRow = {
        Button: TextButton,
        Label: TextLabel,
        Check: TextLabel,
    
        Option: string,
        Hovered: boolean,
    }
    
    -- Validation utilities
    
    local function ValidateSilent(Silent: boolean?)
        assert(
            Silent == nil or type(Silent) == "boolean",
            "[AstralFlow] Silent must be a boolean"
        )
    end
    
    local function NormalizeOptions(
        Options: {string}
    ): {string}
    
        assert(
            type(Options) == "table",
            "[AstralFlow] Options must be an array"
        )
    
        local Result: {string} = {}
        local Seen: {[string]: boolean} = {}
    
        local Count = 0
    
        for Key, Option in pairs(Options) do
            assert(
                type(Key) == "number"
                    and Key >= 1
                    and Key % 1 == 0
                    and Key <= #Options,
                "[AstralFlow] Options must be a dense array"
            )
    
            assert(
                type(Option) == "string"
                    and #Option > 0,
                "[AstralFlow] Options must be non-empty strings"
            )
    
            Count += 1
        end
    
        assert(
            Count == #Options,
            "[AstralFlow] Options must be a dense array"
        )
    
        for _, Option in ipairs(Options) do
            if not Seen[Option] then
                Seen[Option] = true
    
                table.insert(Result, Option)
            end
        end
    
        return Result
    end
    
    local function NormalizeSelection(
        NewValue: Value,
        Options: {string},
        Multi: boolean
    ): {string}?
    
        if NewValue == nil then
            return {}
        end
    
        if not Multi then
            assert(
                type(NewValue) == "string",
                "[AstralFlow] Single Dropdown requires a string or nil"
            )
    
            if not table.find(Options, NewValue) then
                return nil
            end
    
            return {NewValue}
        end
    
        assert(
            type(NewValue) == "table",
            "[AstralFlow] Multi Dropdown requires an array or nil"
        )
    
        local Requested = NormalizeOptions(NewValue)
    
        for _, Option in Requested do
            if not table.find(Options, Option) then
                return nil
            end
        end
    
        -- Store selections in option order.
    
        local Result: {string} = {}
    
        for _, Option in Options do
            if table.find(Requested, Option) then
                table.insert(Result, Option)
            end
        end
    
        return Result
    end
    
    local function ArraysEqual(
        A: {string},
        B: {string}
    ): boolean
    
        if #A ~= #B then
            return false
        end
    
        for Index, Item in A do
            if B[Index] ~= Item then
                return false
            end
        end
    
        return true
    end
    
    local function ApplyIcon(
        Image: ImageLabel,
        Name: string?
    )
        local Data = Icons.Get(Name)
    
        Image.Image =
            if Data then Data.Image else ""
    
        Image.ImageRectSize =
            if Data then Data.ImageRectSize else Vector2.zero
    
        Image.ImageRectOffset =
            if Data then Data.ImageRectOffset else Vector2.zero
    
        Image.Visible = Data ~= nil
    end
    
    function Dropdown.new(
        Config: Config,
        Parent: Instance,
        Palette: Theme.Palette
    ): DropdownObject
    
        -- Configuration validation
    
        assert(
            type(Config) == "table"
                and type(Config.Name) == "string"
                and #Config.Name > 0,
            "[AstralFlow] Dropdown requires a valid name"
        )
    
        for _, Key in {
            "Description",
            "Icon",
            "Placeholder",
        } do
            local Property = (Config :: any)[Key]
    
            assert(
                Property == nil
                    or type(Property) == "string",
                "[AstralFlow] " .. Key .. " must be a string"
            )
        end
    
        for _, Key in {
            "Multi",
            "Searchable",
            "CloseOnSelect",
            "Enabled",
            "Visible",
        } do
            local Property = (Config :: any)[Key]
    
            assert(
                Property == nil
                    or type(Property) == "boolean",
                "[AstralFlow] " .. Key .. " must be a boolean"
            )
        end
    
        assert(
            Config.Callback == nil
                or type(Config.Callback) == "function",
            "[AstralFlow] Callback must be a function"
        )
    
        local MaxVisibleOptions =
            Config.MaxVisibleOptions or 5
    
        assert(
            type(MaxVisibleOptions) == "number"
                and MaxVisibleOptions >= 1
                and MaxVisibleOptions <= 20
                and MaxVisibleOptions % 1 == 0,
            "[AstralFlow] MaxVisibleOptions must be an integer from 1 to 20"
        )
    
        -- Private state
    
        local Multi = Config.Multi == true
        local Searchable = Config.Searchable == true
    
        local CloseOnSelect =
            if Config.CloseOnSelect ~= nil
            then Config.CloseOnSelect
            else not Multi
    
        local Options = NormalizeOptions(
            if Config.Options == nil
            then {}
            else Config.Options
        )
    
        local InitialSelection = NormalizeSelection(
            Config.Default,
            Options,
            Multi
        )
    
        assert(
            InitialSelection ~= nil,
            "[AstralFlow] Default contains an unknown option"
        )
    
        local Selected: {string} = InitialSelection
    
        local Callback = Config.Callback
    
        local Placeholder =
            Config.Placeholder or "Select an option..."
    
        local Opened = false
        local Hovered = false
        local Query = ""
    
        local Rows: {OptionRow} = {}
        local RowConnections: {RBXScriptConnection} = {}
    
        -- Root
    
        local Root = UI.Create("Frame", {
            Name = Config.Name .. "Dropdown",
    
            Size = UDim2.new(1, 0, 0, 76),
    
            BackgroundColor3 = Palette.Input,
            BorderSizePixel = 0,
    
            ClipsDescendants = true,
        }, Parent) :: Frame
    
        UI.Corner(Root, 7)
    
        local Stroke = UI.Stroke(
            Root,
            Palette.Border,
            1,
            0.2
        )
    
        -- Header icon
    
        local Icon = UI.Create("ImageLabel", {
            Name = "Icon",
    
            Position = UDim2.fromOffset(12, 12),
            Size = UDim2.fromOffset(18, 18),
    
            BackgroundTransparency = 1,
    
            ImageColor3 = Palette.Accent,
            ScaleType = Enum.ScaleType.Fit,
    
            Visible = false,
            Active = false,
        }, Root) :: ImageLabel
    
        local TextContainer = UI.Create("Frame", {
            Name = "TextContainer",
    
            Position = UDim2.fromOffset(12, 10),
            Size = UDim2.new(1, -24, 0, 36),
    
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
        }, Root) :: Frame
    
        local Title = UI.Create("TextLabel", {
            Name = "Title",
    
            Size = UDim2.new(1, 0, 0, 18),
    
            BackgroundTransparency = 1,
    
            Text = Config.Name,
            TextColor3 = Palette.Text,
            TextSize = 13,
    
            Font = Enum.Font.GothamMedium,
    
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, TextContainer) :: TextLabel
    
        local Description = UI.Create("TextLabel", {
            Name = "Description",
    
            Position = UDim2.fromOffset(0, 19),
            Size = UDim2.new(1, 0, 0, 16),
    
            BackgroundTransparency = 1,
    
            Text = Config.Description or "",
            TextColor3 = Palette.Muted,
            TextSize = 11,
    
            Font = Enum.Font.Gotham,
    
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
    
            Visible = false,
        }, TextContainer) :: TextLabel
    
        -- Selection field
    
        local Field = UI.Create("TextButton", {
            Name = "Field",
    
            Position = UDim2.fromOffset(12, 34),
            Size = UDim2.new(1, -24, 0, 32),
    
            BackgroundColor3 = Palette.Background,
            BorderSizePixel = 0,
    
            Text = "",
            AutoButtonColor = false,
    
            Selectable = true,
        }, Root) :: TextButton
    
        UI.Corner(Field, 5)
    
        local FieldStroke = UI.Stroke(
            Field,
            Palette.Border,
            1,
            0
        )
    
        local ValueLabel = UI.Create("TextLabel", {
            Name = "ValueLabel",
    
            Position = UDim2.fromOffset(10, 0),
            Size = UDim2.new(1, -40, 1, 0),
    
            BackgroundTransparency = 1,
    
            Text = Placeholder,
            TextColor3 = Palette.Muted,
            TextSize = 12,
    
            Font = Enum.Font.Gotham,
    
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, Field) :: TextLabel
    
        local Arrow = UI.Create("ImageLabel", {
            Name = "Arrow",
    
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -10, 0.5, 0),
            Size = UDim2.fromOffset(16, 16),
    
            BackgroundTransparency = 1,
    
            ImageColor3 = Palette.Muted,
            ScaleType = Enum.ScaleType.Fit,
    
            Active = false,
        }, Field) :: ImageLabel
    
        ApplyIcon(Arrow, "chevron-down")
    
        -- Expandable panel
    
        local Panel = UI.Create("Frame", {
            Name = "Panel",
    
            Position = UDim2.fromOffset(12, 72),
            Size = UDim2.new(1, -24, 0, 0),
    
            BackgroundColor3 = Palette.Background,
            BorderSizePixel = 0,
    
            ClipsDescendants = true,
            Visible = false,
        }, Root) :: Frame
    
        UI.Corner(Panel, 5)
    
        local PanelStroke = UI.Stroke(
            Panel,
            Palette.Border,
            1,
            0
        )
    
        -- Search field
    
        local SearchBox = UI.Create("TextBox", {
            Name = "SearchBox",
    
            Position = UDim2.fromOffset(6, 6),
            Size = UDim2.new(1, -12, 0, 28),
    
            BackgroundColor3 = Palette.Input,
            BorderSizePixel = 0,
    
            Text = "",
            PlaceholderText = "Search options...",
    
            TextColor3 = Palette.Text,
            PlaceholderColor3 = Palette.Muted,
    
            TextSize = 12,
            Font = Enum.Font.Gotham,
    
            TextXAlignment = Enum.TextXAlignment.Left,
    
            ClearTextOnFocus = false,
            MultiLine = false,
    
            Visible = Searchable,
        }, Panel) :: TextBox
    
        UI.Corner(SearchBox, 4)
        UI.Padding(SearchBox, 8, 8, 0, 0)
    
        -- Scrollable options list
    
        local List = UI.Create("ScrollingFrame", {
            Name = "OptionsList",
    
            Position = UDim2.fromOffset(
                6,
                if Searchable then 42 else 6
            ),
    
            Size = UDim2.new(1, -12, 0, 0),
    
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
    
            CanvasSize = UDim2.fromOffset(0, 0),
    
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
    
            ScrollingDirection = Enum.ScrollingDirection.Y,
            ScrollBarThickness = 3,
            ScrollBarImageColor3 = Palette.Accent,
    
            VerticalScrollBarInset =
                Enum.ScrollBarInset.ScrollBar,
    
            ClipsDescendants = true,
        }, Panel) :: ScrollingFrame
    
        UI.List(List, {
            Padding = UDim.new(0, OPTION_GAP),
            SortOrder = Enum.SortOrder.LayoutOrder,
        })
    
        local EmptyLabel = UI.Create("TextLabel", {
            Name = "EmptyLabel",
    
            Size = UDim2.new(1, 0, 0, OPTION_HEIGHT),
    
            BackgroundTransparency = 1,
    
            Text = "No options available",
            TextColor3 = Palette.Muted,
            TextSize = 12,
    
            Font = Enum.Font.Gotham,
    
            Visible = false,
        }, List) :: TextLabel
    
        -- Multi-selection controls
    
        local Footer = UI.Create("Frame", {
            Name = "Footer",
    
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 6, 1, -6),
            Size = UDim2.new(1, -12, 0, 26),
    
            BackgroundTransparency = 1,
    
            Visible = Multi,
        }, Panel) :: Frame
    
        local SelectAllButton = UI.Create("TextButton", {
            Name = "SelectAll",
    
            Size = UDim2.new(0.5, -2, 1, 0),
    
            BackgroundColor3 = Palette.Input,
            BorderSizePixel = 0,
    
            Text = "Select all",
            TextColor3 = Palette.Accent,
            TextSize = 11,
    
            Font = Enum.Font.GothamMedium,
            AutoButtonColor = false,
        }, Footer) :: TextButton
    
        UI.Corner(SelectAllButton, 4)
    
        local ClearButton = UI.Create("TextButton", {
            Name = "Clear",
    
            Position = UDim2.new(0.5, 2, 0, 0),
            Size = UDim2.new(0.5, -2, 1, 0),
    
            BackgroundColor3 = Palette.Input,
            BorderSizePixel = 0,
    
            Text = "Clear",
            TextColor3 = Palette.Muted,
            TextSize = 11,
    
            Font = Enum.Font.GothamMedium,
            AutoButtonColor = false,
        }, Footer) :: TextButton
    
        UI.Corner(ClearButton, 4)
    
        -- Base component
    
        local Object = BaseComponent.new(
            Config,
            "Dropdown",
            Root,
            Palette
        ) :: any
    
        Object.Description = Config.Description
        Object.Icon = Config.Icon
    
        -- Selection helpers
    
        local function IsSelected(Option: string): boolean
            return table.find(Selected, Option) ~= nil
        end
    
        local function GetPublicValue(): Value
            if Multi then
                return table.clone(Selected)
            end
    
            return Selected[1]
        end
    
        local function UpdateSelectionText()
            if Object:IsDestroyed() then return end
    
            if #Selected == 0 then
                ValueLabel.Text = Placeholder
    
            elseif #Selected == 1 then
                ValueLabel.Text = Selected[1]
    
            else
                ValueLabel.Text =
                    tostring(#Selected) .. " selected"
            end
        end
    
        -- Appearance
    
        local function UpdateRow(
            Row: OptionRow
        )
            local Colors = Object:GetPalette()
    
            local Chosen = IsSelected(Row.Option)
            local Enabled = Object:IsEnabled()
    
            Row.Button.BackgroundColor3 =
                if Chosen then
                    Colors.Input:Lerp(Colors.Accent, 0.16)
                elseif Row.Hovered and Enabled then
                    Colors.Hover
                else
                    Colors.Background
    
            Row.Label.TextColor3 =
                if not Enabled then Colors.Muted
                elseif Chosen then Colors.Accent
                else Colors.Text
    
            Row.Check.TextColor3 = Colors.Accent
            Row.Check.Visible = Chosen
    
            Row.Button.Interactable = Enabled
            Row.Button.Selectable = Enabled
        end
    
        local function UpdateColors()
            if Object:IsDestroyed() then return end
    
            local Colors = Object:GetPalette()
            local Enabled = Object:IsEnabled()
    
            Root.BackgroundColor3 =
                if Enabled and (Hovered or Opened)
                then Colors.Hover
                else Colors.Input
    
            Stroke.Color = Colors.Border
    
            Title.TextColor3 =
                if Enabled then Colors.Text else Colors.Muted
    
            Description.TextColor3 = Colors.Muted
    
            Description.TextTransparency =
                if Enabled then 0 else 0.35
    
            Icon.ImageColor3 =
                if Enabled then Colors.Accent else Colors.Muted
    
            Field.BackgroundColor3 = Colors.Background
    
            FieldStroke.Color =
                if Enabled and Opened
                then Colors.Accent
                else Colors.Border
    
            ValueLabel.TextColor3 =
                if Enabled and #Selected > 0
                then Colors.Text
                else Colors.Muted
    
            Arrow.ImageColor3 =
                if Enabled and Opened
                then Colors.Accent
                else Colors.Muted
    
            Panel.BackgroundColor3 = Colors.Background
            PanelStroke.Color = Colors.Border
    
            SearchBox.BackgroundColor3 = Colors.Input
            SearchBox.TextColor3 = Colors.Text
            SearchBox.PlaceholderColor3 = Colors.Muted
    
            List.ScrollBarImageColor3 = Colors.Accent
    
            EmptyLabel.TextColor3 = Colors.Muted
    
            SelectAllButton.BackgroundColor3 = Colors.Input
            SelectAllButton.TextColor3 = Colors.Accent
    
            ClearButton.BackgroundColor3 = Colors.Input
            ClearButton.TextColor3 = Colors.Muted
    
            for _, Row in Rows do
                UpdateRow(Row)
            end
        end
    
        -- Layout management
    
        local CompactHost = UI.CompactHost(Parent)
        local function UpdateLayout()
            local Compact = CompactHost ~= nil and CompactHost:GetAttribute("AstralFlowCompact") == true
            if Object:IsDestroyed() then return end
    
            local HasDescription =
                Object.Description ~= nil
                and Object.Description ~= ""
    
            local BaseHeight =
                (if HasDescription then 92 else 76) + (if Compact then 12 else 0)
    
            local TextOffset =
                if Icon.Visible then 38 else 12
    
            TextContainer.Position =
                UDim2.fromOffset(TextOffset, 10)
    
            TextContainer.Size =
                UDim2.new(1, -TextOffset - 12, 0, 36)
    
            Description.Visible = HasDescription
    
            local FieldHeight = if Compact then 44 else 32
            local OptionHeight = if Compact then 44 else OPTION_HEIGHT
            local SearchHeight = if Compact then 52 else SEARCH_HEIGHT
            local FooterHeight = if Compact then 44 else 26
            Field.Size = UDim2.new(1, -24, 0, FieldHeight)
            Field.Position = UDim2.fromOffset(12, BaseHeight - FieldHeight - 10)
            SearchBox.Size = UDim2.new(1, -12, 0, if Compact then 44 else 28)
            List.Position = UDim2.fromOffset(6, if Searchable then 6 + SearchHeight else 6)
            Footer.Size = UDim2.new(1, -12, 0, FooterHeight)
            EmptyLabel.Size = UDim2.new(1, 0, 0, OptionHeight)
            for _, Row in Rows do
                Row.Button.Size = UDim2.new(1, 0, 0, OptionHeight)
            end
    
            Panel.Position = UDim2.fromOffset(
                12,
                BaseHeight - 4
            )
    
            local VisibleCount = 0
    
            for _, Row in Rows do
                if Row.Button.Visible then
                    VisibleCount += 1
                end
            end
    
            EmptyLabel.Visible = VisibleCount == 0
    
            EmptyLabel.Text =
                if #Options == 0
                then "No options available"
                else "No matching options"
    
            local DisplayCount = math.clamp(
                VisibleCount,
                1,
                MaxVisibleOptions
            )
    
            local ListHeight =
                DisplayCount * OptionHeight
                + (DisplayCount - 1) * OPTION_GAP
    
            List.Size = UDim2.new(
                1, -12,
                0, ListHeight
            )
    
            List.ScrollingEnabled =
                VisibleCount > MaxVisibleOptions
    
            local PanelHeight =
                12 + ListHeight
                + (if Searchable then SearchHeight else 0)
                + (if Multi then FooterHeight + 6 else 0)
    
            Panel.Size = UDim2.new(
                1, -24,
                0, PanelHeight
            )
    
            Panel.Visible = Opened
    
            Root.Size = UDim2.new(
                1, 0, 0,
                BaseHeight
                    + (if Opened then PanelHeight + 6 else 0)
            )
    
            Arrow.Rotation = if Opened then 180 else 0
        end
    
        -- Search management
    
        local function ApplySearch()
            if Object:IsDestroyed() then return end
    
            local LowerQuery = string.lower(Query)
    
            for _, Row in Rows do
                Row.Button.Visible =
                    LowerQuery == ""
                    or string.find(
                        string.lower(Row.Option),
                        LowerQuery,
                        1,
                        true
                    ) ~= nil
            end
    
            List.CanvasPosition = Vector2.zero
    
            UpdateLayout()
        end
    
        -- Dynamic option lifecycle
    
        local function ClearRows()
            for _, Connection in RowConnections do
                Connection:Disconnect()
            end
    
            table.clear(RowConnections)
    
            for _, Row in Rows do
                Row.Button:Destroy()
            end
    
            table.clear(Rows)
        end
    
        local function TrackRowConnection(
            Connection: RBXScriptConnection
        )
            table.insert(RowConnections, Connection)
        end
    
        local function RebuildRows()
            if Object:IsDestroyed() then return end
    
            ClearRows()
    
            local Colors = Object:GetPalette()
    
            for Index, Option in Options do
                local Button = UI.Create("TextButton", {
                    Name = "Option_" .. tostring(Index),
    
                    LayoutOrder = Index,
                    Size = UDim2.new(
                        1, 0,
                        0, OPTION_HEIGHT
                    ),
    
                    BackgroundColor3 = Colors.Background,
                    BorderSizePixel = 0,
    
                    Text = "",
                    AutoButtonColor = false,
    
                    Selectable = true,
                }, List) :: TextButton
    
                UI.Corner(Button, 4)
    
                local Label = UI.Create("TextLabel", {
                    Name = "Label",
    
                    Position = UDim2.fromOffset(8, 0),
                    Size = UDim2.new(1, -34, 1, 0),
    
                    BackgroundTransparency = 1,
    
                    Text = Option,
                    TextColor3 = Colors.Text,
                    TextSize = 12,
    
                    Font = Enum.Font.Gotham,
    
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                }, Button) :: TextLabel
    
                local Check = UI.Create("TextLabel", {
                    Name = "Check",
    
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -8, 0.5, 0),
                    Size = UDim2.fromOffset(18, 18),
    
                    BackgroundTransparency = 1,
    
                    Text = "✓",
                    TextColor3 = Colors.Accent,
                    TextSize = 15,
    
                    Font = Enum.Font.GothamBold,
    
                    Visible = false,
                }, Button) :: TextLabel
    
                local Row: OptionRow = {
                    Button = Button,
                    Label = Label,
                    Check = Check,
    
                    Option = Option,
                    Hovered = false,
                }
    
                table.insert(Rows, Row)
    
                TrackRowConnection(
                    Button.MouseEnter:Connect(function()
                        if not Object:IsEnabled() then
                            return
                        end
    
                        Row.Hovered = true
    
                        UpdateRow(Row)
                    end)
                )
    
                TrackRowConnection(
                    Button.MouseLeave:Connect(function()
                        if Object:IsDestroyed() then
                            return
                        end
    
                        Row.Hovered = false
    
                        UpdateRow(Row)
                    end)
                )
    
                TrackRowConnection(
                    Button.Activated:Connect(function()
                        if not Object:IsEnabled()
                            or not Opened
                            or not Row.Button.Visible
                        then
                            return
                        end
    
                        if Multi then
                            local NewSelection =
                                table.clone(Selected)
    
                            local Existing =
                                table.find(NewSelection, Option)
    
                            if Existing then
                                table.remove(
                                    NewSelection,
                                    Existing
                                )
                            else
                                table.insert(
                                    NewSelection,
                                    Option
                                )
                            end
    
                            Object:SetValue(NewSelection)
                        else
                            Object:SetValue(Option)
                        end
    
                        if CloseOnSelect
                            and not Object:IsDestroyed()
                        then
                            Object:Close()
                        end
                    end)
                )
    
                UpdateRow(Row)
            end
    
            ApplySearch()
        end
    
        -- Value management
    
        function Object:GetValue(): Value
            return GetPublicValue()
        end
    
        function Object:SetValue(
            NewValue: Value,
            Silent: boolean?
        ): boolean
    
            if self:IsDestroyed() then
                return false
            end
    
            ValidateSilent(Silent)
    
            local NewSelection = NormalizeSelection(
                NewValue,
                Options,
                Multi
            )
    
            if not NewSelection then
                return false
            end
    
            if ArraysEqual(
                Selected,
                NewSelection
            ) then
                return false
            end
    
            Selected = NewSelection
    
            UpdateSelectionText()
            UpdateColors()
    
            if not Silent then
                self:_invokeCallback(
                    Callback,
                    GetPublicValue()
                )
            end
    
            return true
        end
    
        function Object:Clear(
            Silent: boolean?
        ): boolean
    
            return self:SetValue(nil, Silent)
        end
    
        function Object:SelectAll(
            Silent: boolean?
        ): boolean
    
            if self:IsDestroyed()
                or not Multi
            then
                return false
            end
    
            return self:SetValue(
                table.clone(Options),
                Silent
            )
        end
    
        -- Option management
    
        function Object:GetOptions(): {string}
            return table.clone(Options)
        end
    
        function Object:HasOption(
            Option: string
        ): boolean
    
            return table.find(Options, Option) ~= nil
        end
    
        function Object:SetOptions(
            NewOptions: {string},
            Silent: boolean?
        ): boolean
    
            if self:IsDestroyed() then
                return false
            end
    
            ValidateSilent(Silent)
    
            local Normalized =
                NormalizeOptions(NewOptions)
    
            if ArraysEqual(Options, Normalized) then
                return false
            end
    
            local PreviousSelection =
                table.clone(Selected)
    
            Options = Normalized
    
            local NewSelection: {string} = {}
    
            -- Preserve selections that still exist.
    
            for _, Option in Options do
                if table.find(
                    PreviousSelection,
                    Option
                ) then
                    table.insert(
                        NewSelection,
                        Option
                    )
                end
            end
    
            Selected = NewSelection
    
            RebuildRows()
    
            UpdateSelectionText()
            UpdateColors()
    
            if not Silent
                and not ArraysEqual(
                    PreviousSelection,
                    Selected
                )
            then
                self:_invokeCallback(
                    Callback,
                    GetPublicValue()
                )
            end
    
            return true
        end
    
        function Object:AddOption(
            Option: string
        ): boolean
    
            if self:IsDestroyed() then
                return false
            end
    
            assert(
                type(Option) == "string"
                    and #Option > 0,
                "[AstralFlow] Option must be a non-empty string"
            )
    
            if self:HasOption(Option) then
                return false
            end
    
            local NewOptions = table.clone(Options)
    
            table.insert(NewOptions, Option)
    
            return self:SetOptions(NewOptions)
        end
    
        function Object:RemoveOption(
            Option: string,
            Silent: boolean?
        ): boolean
    
            if self:IsDestroyed() then
                return false
            end
    
            ValidateSilent(Silent)
    
            local Index = table.find(
                Options,
                Option
            )
    
            if not Index then
                return false
            end
    
            local NewOptions = table.clone(Options)
    
            table.remove(NewOptions, Index)
    
            return self:SetOptions(
                NewOptions,
                Silent
            )
        end
    
        -- Expanded state management
    
        local function IsEffectivelyVisible(): boolean
            local Current: Instance? = Root
    
            while Current do
                if Current:IsA("GuiObject")
                    and not Current.Visible
                then
                    return false
                end
    
                if Current:IsA("ScreenGui")
                    and not Current.Enabled
                then
                    return false
                end
    
                Current = Current.Parent
            end
    
            return Root:IsDescendantOf(game)
        end
    
        function Object:Open(): boolean
            if not self:IsEnabled()
                or not IsEffectivelyVisible()
                or Opened
                or Dialog._hasMountedModal()
            then
                return false
            end
    
            Opened = true
    
            UpdateLayout()
            UpdateColors()
    
            return true
        end
    
        function Object:Close(): boolean
            if self:IsDestroyed()
                or not Opened
            then
                return false
            end
    
            Opened = false
    
            if SearchBox:IsFocused() then
                SearchBox:ReleaseFocus()
            end
    
            Query = ""
    
            SearchBox.Text = ""
    
            ApplySearch()
            UpdateColors()
    
            return true
        end
    
        function Object:Toggle(): boolean
            if Opened then
                return self:Close()
            end
    
            return self:Open()
        end
    
        function Object:IsOpen(): boolean
            return not self:IsDestroyed()
                and Opened
        end
    
        function Object:SetSearch(
            NewQuery: string
        )
            if self:IsDestroyed() then return end
    
            assert(
                type(NewQuery) == "string",
                "[AstralFlow] Search query must be a string"
            )
    
            if not Searchable then
                return
            end
    
            Query = NewQuery
    
            if SearchBox.Text ~= NewQuery then
                SearchBox.Text = NewQuery
            end
    
            ApplySearch()
        end
    
        -- Dynamic configuration
    
        function Object:SetPlaceholder(
            NewPlaceholder: string
        )
            if self:IsDestroyed() then return end
    
            assert(
                type(NewPlaceholder) == "string",
                "[AstralFlow] Placeholder must be a string"
            )
    
            Placeholder = NewPlaceholder
    
            UpdateSelectionText()
        end
    
        function Object:SetName(Name: string)
            if self:IsDestroyed() then return end
    
            assert(
                type(Name) == "string"
                    and #Name > 0,
                "[AstralFlow] Invalid Dropdown name"
            )
    
            self.Name = Name
    
            Root.Name = Name .. "Dropdown"
            Title.Text = Name
        end
    
        function Object:SetDescription(
            NewDescription: string?
        )
            if self:IsDestroyed() then return end
    
            assert(
                NewDescription == nil
                    or type(NewDescription) == "string",
                "[AstralFlow] Description must be a string"
            )
    
            self.Description = NewDescription
    
            Description.Text =
                NewDescription or ""
    
            UpdateLayout()
        end
    
        function Object:SetIcon(
            NewIcon: string?
        )
            if self:IsDestroyed() then return end
    
            assert(
                NewIcon == nil
                    or type(NewIcon) == "string",
                "[AstralFlow] Icon must be a string"
            )
    
            self.Icon = NewIcon
    
            ApplyIcon(Icon, NewIcon)
    
            UpdateLayout()
        end
    
        function Object:SetCallback(
            NewCallback: ((Value) -> ())?
        )
            if self:IsDestroyed() then return end
    
            assert(
                NewCallback == nil
                    or type(NewCallback) == "function",
                "[AstralFlow] Callback must be a function"
            )
    
            Callback = NewCallback
        end
    
        -- Theme integration
    
        Object:_setThemeHandler(function()
            UpdateColors()
        end)
    
        -- Enabled state integration
    
        Object:_setEnabledHandler(function(
            Enabled: boolean
        )
            Field.Interactable = Enabled
            Field.Selectable = Enabled
    
            SearchBox.Interactable = Enabled
            SearchBox.TextEditable = Enabled
    
            SelectAllButton.Interactable = Enabled
            ClearButton.Interactable = Enabled
    
            if not Enabled then
                Hovered = false
    
                Object:Close()
            end
    
            UpdateColors()
        end)
    
        -- Visibility integration
    
        local BaseSetVisible = Object.SetVisible
    
        function Object:SetVisible(
            Visible: boolean
        )
            if self:IsDestroyed() then return end
    
            assert(
                type(Visible) == "boolean",
                "[AstralFlow] Visible must be a boolean"
            )
    
            if not Visible then
                self:Close()
            end
    
            BaseSetVisible(self, Visible)
        end
    
        -- Direct and nested dropdowns share the same ancestor visibility policy.
        -- Close the actual expanded state, not just search-box focus, when a tab,
        -- section, window or ScreenGui becomes hidden.
        local function OnVisibilityChanged()
            if not Object:IsDestroyed() and Opened and not IsEffectivelyVisible() then
                Object:Close()
            end
        end
        Object:_trackConnection(Root.AncestryChanged:Connect(OnVisibilityChanged))
        local Ancestor: Instance? = Root
        while Ancestor do
            if Ancestor:IsA("GuiObject") then
                Object:_trackConnection(Ancestor:GetPropertyChangedSignal("Visible"):Connect(OnVisibilityChanged))
            elseif Ancestor:IsA("ScreenGui") then
                Object:_trackConnection(Ancestor:GetPropertyChangedSignal("Enabled"):Connect(OnVisibilityChanged))
                break
            end
            Ancestor = Ancestor.Parent
        end
    
        -- User interaction
    
        Object:_trackConnection(
            Root.MouseEnter:Connect(function()
                if not Object:IsEnabled() then
                    return
                end
    
                Hovered = true
    
                UpdateColors()
            end)
        )
    
        Object:_trackConnection(
            Root.MouseLeave:Connect(function()
                Hovered = false
    
                UpdateColors()
            end)
        )
    
        Object:_trackConnection(
            Field.Activated:Connect(function()
                if Object:IsEnabled() then
                    Object:Toggle()
                end
            end)
        )
    
        Object:_trackConnection(
            SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
                if Object:IsDestroyed() then
                    return
                end
    
                if Query == SearchBox.Text then
                    return
                end
    
                Query = SearchBox.Text
    
                ApplySearch()
            end)
        )
    
        Object:_trackConnection(
            SelectAllButton.Activated:Connect(function()
                if Object:IsEnabled() and Opened then
                    Object:SelectAll()
                end
            end)
        )
    
        Object:_trackConnection(
            ClearButton.Activated:Connect(function()
                if Object:IsEnabled() and Opened then
                    Object:Clear()
                end
            end)
        )
    
        TextEntry.Watch(SearchBox,function()
            return Searchable and Opened and not Object:IsDestroyed()
                and Object:IsEnabled() and IsEffectivelyVisible() and not Dialog._hasMountedModal()
        end,function()
            if SearchBox:IsFocused() then SearchBox:ReleaseFocus(false) end
        end,function(Connection)
            Object:_trackConnection(Connection)
        end)
    
        -- Lifecycle cleanup
    
        local BaseDestroy = Object._dispose
    
        function Object:_dispose(
            DestroyRoot: boolean
        )
            if self:IsDestroyed() then return end
    
            Callback = nil
            Opened = false
    
            if DestroyRoot
                and SearchBox:IsFocused()
            then
                SearchBox:ReleaseFocus()
            end
    
            ClearRows()
    
            BaseDestroy(self, DestroyRoot)
        end
    
        -- Initial appearance
    
        if CompactHost then
            Object:_trackConnection(CompactHost:GetAttributeChangedSignal("AstralFlowCompact"):Connect(function()
                if not Object:IsDestroyed() then UpdateLayout() end
            end))
        end
        Object:SetIcon(Config.Icon)
        Object:SetDescription(Config.Description)
    
        RebuildRows()
    
        UpdateSelectionText()
        UpdateColors()
        UpdateLayout()
    
        return Object :: DropdownObject
    end
    
    return Dropdown
end

-- Module: Components/Input
__modules["Components/Input"] = function()
    
    -- AstralFlow UI | Components/Input.lua
    
    local BaseComponent = __require("Components/BaseComponent")
    
    local UI = __require("Utilities/Instance")
    
    local Icons = __require("Utilities/Icons")
    
    local Theme = __require("Core/Theme")
    
    local TextEntry = __require("Utilities/TextEntry")
    local Dialog = __require("Overlays/Dialog")
    
    local Input = {}
    
    export type CallbackMode =
        "Submit" | "FocusLost" | "Changed"
    
    export type Config = BaseComponent.Config & {
        Description: string?,
        Icon: string?,
    
        Default: string?,
        Placeholder: string?,
    
        MaxLength: number?,
        Numeric: boolean?,
        AllowEmpty: boolean?,
        ClearOnSubmit: boolean?,
    
        CallbackMode: CallbackMode?,
        Callback: ((string) -> ())?,
    }
    
    export type InputObject = BaseComponent.ComponentObject & {
        Description: string?,
        Icon: string?,
    
        GetValue: (InputObject) -> string,
        SetValue: (InputObject, string, boolean?) -> boolean,
        Clear: (InputObject, boolean?) -> boolean,
    
        Submit: (InputObject) -> boolean,
    
        Focus: (InputObject) -> boolean,
        ReleaseFocus: (InputObject) -> (),
        IsFocused: (InputObject) -> boolean,
    
        SetPlaceholder: (InputObject, string) -> (),
        SetMaxLength: (InputObject, number?) -> (),
    
        SetName: (InputObject, string) -> (),
        SetDescription: (InputObject, string?) -> (),
        SetIcon: (InputObject, string?) -> (),
        SetCallback: (InputObject, ((string) -> ())?) -> (),
    }
    
    -- Validation utilities
    
    local function ValidateMaxLength(MaxLength: number?)
        assert(
            MaxLength == nil
                or (
                    type(MaxLength) == "number"
                    and MaxLength >= 1
                    and MaxLength < math.huge
                    and MaxLength % 1 == 0
                ),
            "[AstralFlow] MaxLength must be a positive integer"
        )
    end
    
    local function ValidateSilent(Silent: boolean?)
        assert(
            Silent == nil or type(Silent) == "boolean",
            "[AstralFlow] Silent must be a boolean"
        )
    end
    
    local function NormalizeText(
        Text: string,
        MaxLength: number?
    ): string
    
        -- Input is single-line.
    
        Text = string.gsub(Text, "[\r\n]", "")
    
        if MaxLength then
            local Length = utf8.len(Text)
    
            if Length and Length > MaxLength then
                local Boundary = utf8.offset(
                    Text,
                    MaxLength + 1
                )
    
                if Boundary then
                    Text = string.sub(
                        Text,
                        1,
                        Boundary - 1
                    )
                end
            end
        end
    
        return Text
    end
    
    local function IsValidValue(
        Text: string,
        Numeric: boolean,
        AllowEmpty: boolean
    ): boolean
    
        if utf8.len(Text) == nil then
            return false
        end
    
        if Text == "" then
            return AllowEmpty
        end
    
        if not Numeric then
            return true
        end
    
        local Number = tonumber(Text)
    
        return Number ~= nil
            and Number == Number
            and math.abs(Number) < math.huge
    end
    
    function Input.new(
        Config: Config,
        Parent: Instance,
        Palette: Theme.Palette
    ): InputObject
    
        -- Configuration validation
    
        assert(
            type(Config) == "table"
                and type(Config.Name) == "string"
                and #Config.Name > 0,
            "[AstralFlow] Input requires a valid name"
        )
    
        assert(
            Config.Description == nil
                or type(Config.Description) == "string",
            "[AstralFlow] Description must be a string"
        )
    
        assert(
            Config.Icon == nil
                or type(Config.Icon) == "string",
            "[AstralFlow] Icon must be a string"
        )
    
        assert(
            Config.Default == nil
                or type(Config.Default) == "string",
            "[AstralFlow] Default must be a string"
        )
    
        assert(
            Config.Placeholder == nil
                or type(Config.Placeholder) == "string",
            "[AstralFlow] Placeholder must be a string"
        )
    
        assert(
            Config.Callback == nil
                or type(Config.Callback) == "function",
            "[AstralFlow] Callback must be a function"
        )
    
        for _, Key in {
            "Numeric",
            "AllowEmpty",
            "ClearOnSubmit",
            "Enabled",
            "Visible",
        } do
            local Property = (Config :: any)[Key]
    
            assert(
                Property == nil
                    or type(Property) == "boolean",
                "[AstralFlow] " .. Key .. " must be a boolean"
            )
        end
    
        ValidateMaxLength(Config.MaxLength)
    
        local Mode: CallbackMode =
            Config.CallbackMode or "Submit"
    
        assert(
            Mode == "Submit"
                or Mode == "FocusLost"
                or Mode == "Changed",
            "[AstralFlow] Invalid Input callback mode"
        )
    
        local Numeric = Config.Numeric == true
        local AllowEmpty = Config.AllowEmpty ~= false
        local ClearOnSubmit = Config.ClearOnSubmit == true
    
        assert(
            not (Mode == "Changed" and ClearOnSubmit),
            "[AstralFlow] ClearOnSubmit cannot be used with Changed mode"
        )
    
        -- Private state
    
        local MaxLength = Config.MaxLength
        local Callback = Config.Callback
    
        local Value = NormalizeText(
            Config.Default or "",
            MaxLength
        )
    
        assert(
            utf8.len(Value) ~= nil,
            "[AstralFlow] Default must contain valid UTF-8"
        )
    
        assert(
            Value == ""
                or IsValidValue(Value, Numeric, AllowEmpty),
            "[AstralFlow] Invalid Input default value"
        )
    
        local Focused = false
        local Hovered = false
        local Invalid = false
    
        local WritingText = false
        local Submitting = false
    
        -- Root
    
        local Root = UI.Create("Frame", {
            Name = Config.Name .. "Input",
    
            Size = UDim2.new(1, 0, 0, 76),
    
            BackgroundColor3 = Palette.Input,
            BorderSizePixel = 0,
    
            ClipsDescendants = true,
        }, Parent) :: Frame
    
        UI.Corner(Root, 7)
    
        local Stroke = UI.Stroke(
            Root,
            Palette.Border,
            1,
            0.2
        )
    
        -- Icon
    
        local Icon = UI.Create("ImageLabel", {
            Name = "Icon",
    
            Position = UDim2.fromOffset(12, 12),
            Size = UDim2.fromOffset(18, 18),
    
            BackgroundTransparency = 1,
    
            ImageColor3 = Palette.Accent,
            ScaleType = Enum.ScaleType.Fit,
    
            Visible = false,
            Active = false,
        }, Root) :: ImageLabel
    
        -- Text container
    
        local TextContainer = UI.Create("Frame", {
            Name = "TextContainer",
    
            Position = UDim2.fromOffset(12, 10),
            Size = UDim2.new(1, -24, 0, 36),
    
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
        }, Root) :: Frame
    
        local Title = UI.Create("TextLabel", {
            Name = "Title",
    
            Size = UDim2.new(1, 0, 0, 18),
    
            BackgroundTransparency = 1,
    
            Text = Config.Name,
            TextColor3 = Palette.Text,
            TextSize = 13,
    
            Font = Enum.Font.GothamMedium,
    
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, TextContainer) :: TextLabel
    
        local Description = UI.Create("TextLabel", {
            Name = "Description",
    
            Position = UDim2.fromOffset(0, 19),
            Size = UDim2.new(1, 0, 0, 16),
    
            BackgroundTransparency = 1,
    
            Text = Config.Description or "",
            TextColor3 = Palette.Muted,
            TextSize = 11,
    
            Font = Enum.Font.Gotham,
    
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
    
            Visible = false,
        }, TextContainer) :: TextLabel
    
        -- Input field
    
        local Field = UI.Create("Frame", {
            Name = "Field",
    
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 12, 1, -10),
            Size = UDim2.new(1, -24, 0, 32),
    
            BackgroundColor3 = Palette.Background,
            BorderSizePixel = 0,
        }, Root) :: Frame
    
        UI.Corner(Field, 5)
    
        local FieldStroke = UI.Stroke(
            Field,
            Palette.Border,
            1,
            0
        )
    
        local TextBox = UI.Create("TextBox", {
            Name = "TextBox",
    
            Position = UDim2.fromOffset(10, 0),
            Size = UDim2.new(1, -20, 1, 0),
    
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
    
            Text = Value,
            TextColor3 = Palette.Text,
    
            PlaceholderText = Config.Placeholder or "",
            PlaceholderColor3 = Palette.Muted,
    
            TextSize = 12,
            Font = Enum.Font.Gotham,
    
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Center,
    
            ClearTextOnFocus = false,
            MultiLine = false,
            TextEditable = true,
    
            ClipsDescendants = true,
        }, Field) :: TextBox
    
        -- Base component
    
        local Object = BaseComponent.new(
            Config,
            "Input",
            Root,
            Palette
        ) :: any
    
        Object.Description = Config.Description
        Object.Icon = Config.Icon
    
        -- Layout management
    
        local CompactHost = UI.CompactHost(Parent)
        local function UpdateLayout()
            local Compact = CompactHost ~= nil and CompactHost:GetAttribute("AstralFlowCompact") == true
            if Object:IsDestroyed() then return end
    
            local HasDescription =
                Object.Description ~= nil
                and Object.Description ~= ""
    
            local TextOffset = if Icon.Visible
                then 38
                else 12
    
            Root.Size = UDim2.new(
                1, 0, 0,
                (if HasDescription then 92 else 76) + (if Compact then 12 else 0)
            )
    
            TextContainer.Position =
                UDim2.fromOffset(TextOffset, 10)
    
            TextContainer.Size = UDim2.new(
                1, -TextOffset - 12,
                0, 36
            )
    
            Field.Size = UDim2.new(1, -24, 0, if Compact then 44 else 32)
            Description.Visible = HasDescription
        end
    
        -- Appearance management
    
        local function UpdateColors()
            if Object:IsDestroyed() then return end
    
            local Colors = Object:GetPalette()
            local Enabled = Object:IsEnabled()
    
            Root.BackgroundColor3 =
                if Enabled and (Hovered or Focused)
                then Colors.Hover
                else Colors.Input
    
            Stroke.Color =
                if Enabled and Focused
                then Colors.Accent:Lerp(Colors.Border, 0.45)
                else Colors.Border
    
            Title.TextColor3 =
                if Enabled then Colors.Text else Colors.Muted
    
            Description.TextColor3 = Colors.Muted
    
            Description.TextTransparency =
                if Enabled then 0 else 0.35
    
            Icon.ImageColor3 =
                if Enabled then Colors.Accent else Colors.Muted
    
            Field.BackgroundColor3 =
                if Enabled
                then Colors.Background
                else Colors.Input
    
            FieldStroke.Color =
                if not Enabled then Colors.Border
                elseif Invalid then Colors.Error
                elseif Focused then Colors.Accent
                else Colors.Border
    
            TextBox.TextColor3 =
                if Enabled then Colors.Text else Colors.Muted
    
            TextBox.PlaceholderColor3 = Colors.Muted
        end
    
        -- Safe text synchronization
    
        local function WriteText(Text: string)
            if TextBox.Text == Text then return end
    
            WritingText = true
            TextBox.Text = Text
            WritingText = false
        end
    
        local function IsEffectivelyVisible(): boolean
            local Current: Instance? = Root
    
            while Current do
                if Current:IsA("GuiObject")
                    and not Current.Visible
                then
                    return false
                end
    
                if Current:IsA("ScreenGui")
                    and not Current.Enabled
                then
                    return false
                end
    
                Current = Current.Parent
            end
    
            return Root:IsDescendantOf(game)
        end
    
        -- Value management
    
        function Object:GetValue(): string
            return Value
        end
    
        function Object:SetValue(
            NewValue: string,
            Silent: boolean?
        ): boolean
    
            if self:IsDestroyed() then
                return false
            end
    
            assert(
                type(NewValue) == "string",
                "[AstralFlow] Input value must be a string"
            )
    
            ValidateSilent(Silent)
    
            NewValue = NormalizeText(
                NewValue,
                MaxLength
            )
    
            assert(
                utf8.len(NewValue) ~= nil,
                "[AstralFlow] Input value must contain valid UTF-8"
            )
    
            if NewValue ~= ""
                and not IsValidValue(
                    NewValue,
                    Numeric,
                    AllowEmpty
                )
            then
                return false
            end
    
            local Changed = Value ~= NewValue
    
            Value = NewValue
            Invalid = false
    
            WriteText(Value)
            UpdateColors()
    
            if Changed
                and not Silent
                and IsValidValue(
                    Value,
                    Numeric,
                    AllowEmpty
                )
            then
                self:_invokeCallback(Callback, Value)
            end
    
            return Changed
        end
    
        function Object:Clear(
            Silent: boolean?
        ): boolean
    
            return self:SetValue("", Silent)
        end
    
        -- Submission
    
        function Object:Submit(): boolean
            if not self:IsEnabled()
                or Submitting
            then
                return false
            end
    
            local SubmittedValue = NormalizeText(
                TextBox.Text,
                MaxLength
            )
    
            if not IsValidValue(
                SubmittedValue,
                Numeric,
                AllowEmpty
            ) then
                Invalid = true
    
                UpdateColors()
    
                return false
            end
    
            self:SetValue(SubmittedValue, true)
    
            Submitting = true
    
            local Success = self:_invokeCallback(
                Callback,
                SubmittedValue
            )
    
            Submitting = false
    
            if Success
                and ClearOnSubmit
                and not self:IsDestroyed()
                and Value == SubmittedValue
            then
                self:Clear(true)
            end
    
            return Success
        end
    
        local function CanEdit(): boolean
            return not Object:IsDestroyed() and Object:IsEnabled()
                and IsEffectivelyVisible() and not Dialog._hasMountedModal()
        end
    
        -- Focus management
    
        function Object:Focus(): boolean
            if not CanEdit() then return false end
            TextBox:CaptureFocus()
    
            return true
        end
    
        function Object:ReleaseFocus()
            if self:IsDestroyed() then return end
    
            TextBox:ReleaseFocus()
        end
    
        function Object:IsFocused(): boolean
            return not self:IsDestroyed()
                and TextBox:IsFocused()
        end
    
        local function CancelFocus()
            Focused = false
            Invalid = false
    
            -- Restore the accepted value before
            -- releasing the TextBox.
    
            WriteText(Value)
    
            if TextBox:IsFocused() then
                TextBox:ReleaseFocus()
            end
    
            UpdateColors()
        end
    
        -- Dynamic configuration
    
        function Object:SetPlaceholder(
            Placeholder: string
        )
            if self:IsDestroyed() then return end
    
            assert(
                type(Placeholder) == "string",
                "[AstralFlow] Placeholder must be a string"
            )
    
            TextBox.PlaceholderText = Placeholder
        end
    
        function Object:SetMaxLength(
            NewMaxLength: number?
        )
            if self:IsDestroyed() then return end
    
            ValidateMaxLength(NewMaxLength)
    
            local Normalized = NormalizeText(
                Value,
                NewMaxLength
            )
    
            assert(
                Normalized == ""
                    or IsValidValue(
                        Normalized,
                        Numeric,
                        AllowEmpty
                    ),
                "[AstralFlow] MaxLength would invalidate the current value"
            )
    
            MaxLength = NewMaxLength
    
            self:SetValue(Normalized, true)
        end
    
        function Object:SetName(Name: string)
            if self:IsDestroyed() then return end
    
            assert(
                type(Name) == "string" and #Name > 0,
                "[AstralFlow] Invalid input name"
            )
    
            self.Name = Name
    
            Root.Name = Name .. "Input"
            Title.Text = Name
        end
    
        function Object:SetDescription(
            NewDescription: string?
        )
            if self:IsDestroyed() then return end
    
            assert(
                NewDescription == nil
                    or type(NewDescription) == "string",
                "[AstralFlow] Description must be a string"
            )
    
            self.Description = NewDescription
    
            Description.Text = NewDescription or ""
    
            UpdateLayout()
        end
    
        function Object:SetIcon(NewIcon: string?)
            if self:IsDestroyed() then return end
    
            assert(
                NewIcon == nil
                    or type(NewIcon) == "string",
                "[AstralFlow] Icon must be a string"
            )
    
            self.Icon = NewIcon
    
            local Data = Icons.Get(NewIcon)
    
            Icon.Image =
                if Data then Data.Image else ""
    
            Icon.ImageRectSize =
                if Data then Data.ImageRectSize else Vector2.zero
    
            Icon.ImageRectOffset =
                if Data then Data.ImageRectOffset else Vector2.zero
    
            Icon.Visible = Data ~= nil
    
            UpdateLayout()
        end
    
        function Object:SetCallback(
            NewCallback: ((string) -> ())?
        )
            if self:IsDestroyed() then return end
    
            assert(
                NewCallback == nil
                    or type(NewCallback) == "function",
                "[AstralFlow] Callback must be a function"
            )
    
            Callback = NewCallback
        end
    
        -- Theme integration
    
        Object:_setThemeHandler(function()
            UpdateColors()
        end)
    
        -- Enabled state integration
    
        Object:_setEnabledHandler(function(Enabled: boolean)
            TextBox.TextEditable = Enabled
            TextBox.Interactable = Enabled
    
            if not Enabled then
                Hovered = false
    
                CancelFocus()
            end
    
            UpdateColors()
        end)
    
        -- Visibility integration
    
        local BaseSetVisible = Object.SetVisible
    
        function Object:SetVisible(Visible: boolean)
            if self:IsDestroyed() then return end
    
            assert(
                type(Visible) == "boolean",
                "[AstralFlow] Visible must be a boolean"
            )
    
            if not Visible then
                CancelFocus()
            end
    
            BaseSetVisible(self, Visible)
        end
    
        -- Hover feedback
    
        Object:_trackConnection(
            Root.MouseEnter:Connect(function()
                if not Object:IsEnabled() then return end
    
                Hovered = true
    
                UpdateColors()
            end)
        )
    
        Object:_trackConnection(
            Root.MouseLeave:Connect(function()
                Hovered = false
    
                UpdateColors()
            end)
        )
    
        -- Focus gained
    
        Object:_trackConnection(
            TextBox.Focused:Connect(function()
                if not TextBox:IsFocused() then return end
                if not CanEdit() then
                    CancelFocus()
    
                    return
                end
    
                Focused = true
                Invalid = false
    
                UpdateColors()
            end)
        )
    
        -- Text changed
    
        Object:_trackConnection(
            TextBox:GetPropertyChangedSignal("Text"):Connect(function()
                if WritingText
                    or Object:IsDestroyed()
                then
                    return
                end
    
                if not Object:IsEnabled() then
                    WriteText(Value)
    
                    return
                end
    
                local Text = NormalizeText(
                    TextBox.Text,
                    MaxLength
                )
    
                if TextBox.Text ~= Text then
                    WriteText(Text)
                end
    
                Invalid = false
    
                if Mode == "Changed" then
                    if IsValidValue(
                        Text,
                        Numeric,
                        AllowEmpty
                    ) then
                        Object:SetValue(Text)
                    end
                end
    
                UpdateColors()
            end)
        )
    
        -- Focus lost
    
        Object:_trackConnection(
            TextBox.FocusLost:Connect(function(EnterPressed)
                local WasFocused = Focused
    
                Focused = false
    
                if Object:IsDestroyed() then
                    return
                end
    
                if not WasFocused or not CanEdit() then
                    WriteText(Value)
    
                    UpdateColors()
    
                    return
                end
    
                local ShouldSubmit =
                    Mode == "FocusLost"
                    or (
                        Mode == "Submit"
                        and EnterPressed
                    )
    
                if ShouldSubmit then
                    Object:Submit()
                else
                    -- Accept valid text without submitting.
    
                    local Text = NormalizeText(
                        TextBox.Text,
                        MaxLength
                    )
    
                    if IsValidValue(
                        Text,
                        Numeric,
                        AllowEmpty
                    ) then
                        Object:SetValue(Text, true)
                    else
                        Invalid = true
                    end
                end
    
                UpdateColors()
            end)
        )
    
        TextEntry.Watch(TextBox,CanEdit,CancelFocus,function(Connection)
            Object:_trackConnection(Connection)
        end)
    
        -- Lifecycle cleanup
    
        local BaseDestroy = Object._dispose
    
        function Object:_dispose(DestroyRoot: boolean)
            if self:IsDestroyed() then return end
    
            Callback = nil
            Focused = false
    
            if DestroyRoot and TextBox:IsFocused() then
                TextBox:ReleaseFocus()
            end
    
            BaseDestroy(self, DestroyRoot)
        end
    
        -- Initial appearance
    
        if CompactHost then
            Object:_trackConnection(CompactHost:GetAttributeChangedSignal("AstralFlowCompact"):Connect(function()
                if not Object:IsDestroyed() then UpdateLayout() end
            end))
        end
        Object:SetIcon(Config.Icon)
        Object:SetDescription(Config.Description)
    
        UpdateColors()
    
        return Object :: InputObject
    end
    
    return Input
end

-- Module: Components/Keybind
__modules["Components/Keybind"] = function()
    
    -- AstralFlow UI | Stage 10.3.6 | Public conflict queries
    -- Registered through Section:CreateKeybind.
    local UserInputService = game:GetService("UserInputService")
    
    local BaseComponent = __require("Components/BaseComponent")
    local ValueModel = __require("Core/KeybindValue")
    local KeybindManager = __require("Core/KeybindManager")
    local Theme = __require("Core/Theme")
    local UI = __require("Utilities/Instance")
    local Icons = __require("Utilities/Icons")
    local Animation = __require("Utilities/Tween")
    local Dialog = __require("Overlays/Dialog")
    
    local Keybind = {}
    
    export type Config = ValueModel.Config
    export type Key = ValueModel.Key
    export type KeybindObject = BaseComponent.ComponentObject & {
        Description: string?,
        Icon: string?,
        GetValue: (KeybindObject) -> Key?,
        GetDefault: (KeybindObject) -> Key?,
        HasConflict: (KeybindObject) -> boolean,
        GetConflicts: (KeybindObject) -> {KeybindManager.Binding},
        SetValue: (KeybindObject, Key?, boolean?) -> boolean,
        Clear: (KeybindObject, boolean?) -> boolean,
        Reset: (KeybindObject, boolean?) -> boolean,
        StartRecording: (KeybindObject) -> boolean,
        CancelRecording: (KeybindObject) -> boolean,
        IsRecording: (KeybindObject) -> boolean,
        SetName: (KeybindObject, string) -> (),
        SetDescription: (KeybindObject, string?) -> (),
        SetIcon: (KeybindObject, string?) -> (),
        SetCallback: (KeybindObject, ValueModel.ActivationCallback?) -> (),
        SetOnChanged: (KeybindObject, ValueModel.ChangedCallback?) -> (),
    }
    
    -- Compatibility seams for the existing regression suites.
    Keybind._dispatchKey = KeybindManager._dispatchKey
    Keybind._dispatchPointer = KeybindManager._dispatchPointer
    Keybind._dispatchKeyboard = KeybindManager._dispatchKeyboard
    Keybind._isRecording = KeybindManager._isRecording
    Keybind._cancelRecording = KeybindManager._cancelRecording
    Keybind._registerWindow = KeybindManager._registerWindow
    Keybind._unregisterWindow = KeybindManager._unregisterWindow
    
    function Keybind.new(Config: Config, Parent: Instance, Palette: Theme.Palette): KeybindObject
        ValueModel.ValidateConfig(Config)
        local Accepted, InitialConflicts = KeybindManager._planAssignment(Config.Default, nil)
        assert(Accepted, "[AstralFlow] Keybind default conflicts with an existing binding")
        local Model = ValueModel.new(Config)
        local OnChanged = Config.OnChanged
        -- Visuals must update before change callbacks run.
        Model:SetOnChanged(nil)
    
        local Root = UI.Create("TextButton", {
            Name = Config.Name .. "Keybind",
            Size = UDim2.new(1, 0, 0, 42),
            BackgroundColor3 = Palette.Input,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            ClipsDescendants = true,
            Selectable = true,
        }, Parent) :: TextButton
        UI.Corner(Root, 7)
        local Stroke = UI.Stroke(Root, Palette.Border, 1, 0.2)
        local Icon = UI.Create("ImageLabel", {
            Name = "Icon", AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(18, 18),
            BackgroundTransparency = 1, ImageColor3 = Palette.Accent,
            ScaleType = Enum.ScaleType.Fit, Visible = false, Active = false,
        }, Root) :: ImageLabel
        local TextContainer = UI.Create("Frame", {
            Name = "TextContainer", BackgroundTransparency = 1,
            Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -156, 1, 0),
            Active = false,
        }, Root) :: Frame
        local Title = UI.Create("TextLabel", {
            Name = "Title", Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1, Text = Config.Name,
            TextColor3 = Palette.Text, TextSize = 13, Font = Enum.Font.GothamMedium,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd, Active = false,
        }, TextContainer) :: TextLabel
        local Description = UI.Create("TextLabel", {
            Name = "Description", Position = UDim2.fromOffset(0, 29),
            Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1,
            Text = Config.Description or "", TextColor3 = Palette.Muted,
            TextSize = 11, Font = Enum.Font.Gotham,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd, Active = false,
        }, TextContainer) :: TextLabel
        local Display = UI.Create("TextLabel", {
            Name = "KeyDisplay", AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(124, 28),
            BackgroundColor3 = Palette.Surface, BorderSizePixel = 0,
            Text = "", TextSize = 12, Font = Enum.Font.GothamMedium,
            TextColor3 = Palette.Text, TextTruncate = Enum.TextTruncate.AtEnd,
            Active = false,
        }, Root) :: TextLabel
        UI.Corner(Display, 6)
        local DisplayStroke = UI.Stroke(Display, Palette.Border, 1, 0.15)
        local Object = BaseComponent.new(Config, "Keybind", Root, Palette) :: any
        Object.Description = Config.Description
        Object.Icon = Config.Icon
    
        local Recording = false
        local Hovered = false
        local Feedback: string? = nil
        local FeedbackTask: thread? = nil
        local FEEDBACK_DURATION = 1.2
    
        local function ClearFeedback()
            if FeedbackTask then
                task.cancel(FeedbackTask)
                FeedbackTask = nil
            end
            Feedback = nil
        end
        local function Apply(Target: Instance, Properties: Animation.Properties, Animated: boolean)
            if Animated then
                Animation.Play(Target, Properties, "Fast")
            else
                Animation.Cancel(Target)
                for Property, Value in pairs(Properties) do
                    (Target :: any)[Property] = Value
                end
            end
        end
        local CompactHost = UI.CompactHost(Parent)
        local function UpdateLayout()
            local Compact = CompactHost ~= nil and CompactHost:GetAttribute("AstralFlowCompact") == true
            if Object:IsDestroyed() then return end
            local HasDescription = Object.Description ~= nil and Object.Description ~= ""
            local Left = if Icon.Visible then 38 else 12
            Root.Size = UDim2.new(1, 0, 0, if HasDescription then 58 else (if Compact then 48 else 42))
            Display.Size = UDim2.fromOffset(124, if Compact then 36 else 28)
            TextContainer.Position = UDim2.fromOffset(Left, 0)
            TextContainer.Size = UDim2.new(1, -Left - 148, 1, 0)
            Title.Position = UDim2.fromOffset(0, if HasDescription then 10 else 0)
            Title.Size = if HasDescription then UDim2.new(1, 0, 0, 18) else UDim2.fromScale(1, 1)
            Description.Visible = HasDescription
        end
        local function Update(Animated: boolean)
            if Object:IsDestroyed() then return end
            local Colors = Object:GetPalette()
            local Enabled = Object:IsEnabled()
            local Key = Model:GetValue()
            local Rejected = Enabled and Recording and Feedback ~= nil
            Display.Text = if Rejected then Feedback :: string elseif Recording then "Press a key..." elseif Key then Key.Name else "None"
            Apply(Root, {BackgroundColor3 = if Enabled and Hovered then Colors.Hover else Colors.Input}, Animated)
            Apply(Stroke, {Color = if Rejected then Colors.Error elseif Enabled and (Hovered or Recording) then Colors.Accent:Lerp(Colors.Border, 0.45) else Colors.Border}, Animated)
            Apply(Title, {TextColor3 = if Enabled then Colors.Text else Colors.Muted}, Animated)
            Apply(Description, {TextColor3 = Colors.Muted, TextTransparency = if Enabled then 0 else 0.35}, Animated)
            Apply(Icon, {ImageColor3 = if Rejected then Colors.Error elseif Enabled then Colors.Accent else Colors.Muted}, Animated)
            Apply(Display, {
                BackgroundColor3 = if Rejected then Colors.Error:Lerp(Colors.Surface, 0.85) elseif Recording then Colors.Accent:Lerp(Colors.Surface, 0.75) else Colors.Surface,
                TextColor3 = if Rejected then Colors.Error elseif not Enabled or (not Recording and Key == nil) then Colors.Muted elseif Recording then Colors.Accent else Colors.Text,
            }, Animated)
            Apply(DisplayStroke, {Color = if Rejected then Colors.Error elseif Recording then Colors.Accent else Colors.Border}, Animated)
        end
    
        local function ShowFeedback(Conflicts: {KeybindManager.Binding})
            ClearFeedback()
            Feedback = "Key in use"
            for _, Entry in Conflicts do
                if Entry.Kind == "WindowToggle" then
                    Feedback = "Window key in use"
                    break
                end
            end
            Update(false)
            FeedbackTask = task.delay(FEEDBACK_DURATION, function()
                FeedbackTask = nil
                Feedback = nil
                if not Object:IsDestroyed() then Update(false) end
            end)
        end
    
        -- A hidden ancestor prevents recording, but assigned hotkeys remain active
        -- across tab selection and window minimization.
        local function CanRecord(): boolean
            local Ancestor: Instance? = Root
            while Ancestor do
                if Ancestor:IsA("GuiObject") and not Ancestor.Visible then return false end
                if Ancestor:IsA("ScreenGui") then return Ancestor.Enabled end
                Ancestor = Ancestor.Parent
            end
            return false
        end
    
        function Object:GetValue(): Key? return Model:GetValue() end
        function Object:GetDefault(): Key? return Model:GetDefault() end
        function Object:GetConflicts(): {KeybindManager.Binding}
            return KeybindManager._getConflictsForBinding(self)
        end
        function Object:HasConflict(): boolean
            return #self:GetConflicts() > 0
        end
        function Object:SetValue(Value: Key?, Silent: boolean?): boolean
            if self:IsDestroyed() then return false end
            assert(Silent == nil or type(Silent) == "boolean", "[AstralFlow] Silent must be a boolean")
            local Validated = ValueModel.ValidateKey(Value)
            if Model:GetValue() == Validated then return false end
            local Allowed, Conflicts = KeybindManager._planAssignment(Validated, self)
            if not Allowed then
                if Recording and not Silent then ShowFeedback(Conflicts) end
                return false
            end
            local Cleared = KeybindManager._applyReplacements(Conflicts)
            local Changed = Model:SetValue(Validated, true)
            if not Changed then return false end
            Recording = false
            ClearFeedback()
            KeybindManager._releaseRecording(self)
            Update(true)
            if not Silent then
                self:_invokeCallback(OnChanged, Model:GetValue())
                KeybindManager._notifyReplacements(Cleared)
            end
            return true
        end
        function Object:_notifyReplacement()
            self:_invokeCallback(OnChanged, nil)
        end
        function Object:Clear(Silent: boolean?): boolean return self:SetValue(nil, Silent) end
        function Object:Reset(Silent: boolean?): boolean return self:SetValue(Model:GetDefault(), Silent) end
        function Object:IsRecording(): boolean return not self:IsDestroyed() and Recording end
        function Object:StartRecording(): boolean
            if self:IsDestroyed() or not self:IsEnabled() or not self:IsVisible() or Recording or not CanRecord() then return false end
            if UserInputService:GetFocusedTextBox() or Dialog._hasMountedModal() then return false end
            KeybindManager._claimRecording(self)
            ClearFeedback()
            Recording = true
            Update(true)
            return true
        end
        function Object:CancelRecording(): boolean
            if not self:IsRecording() then return false end
            Recording = false
            ClearFeedback()
            KeybindManager._releaseRecording(self)
            Update(true)
            return true
        end
        function Object:SetName(Name: string)
            if self:IsDestroyed() then return end
            assert(type(Name) == "string" and #Name > 0, "[AstralFlow] Invalid keybind name")
            self.Name = Name
            Root.Name = Name .. "Keybind"
            Title.Text = Name
        end
        function Object:SetDescription(Value: string?)
            if self:IsDestroyed() then return end
            assert(Value == nil or type(Value) == "string", "[AstralFlow] Invalid description")
            self.Description = Value
            Description.Text = Value or ""
            UpdateLayout()
        end
        function Object:SetIcon(Value: string?)
            if self:IsDestroyed() then return end
            assert(Value == nil or type(Value) == "string", "[AstralFlow] Invalid icon")
            self.Icon = Value
            local Data = Icons.Get(Value)
            Icon.Image = if Data then Data.Image else ""
            Icon.ImageRectSize = if Data then Data.ImageRectSize else Vector2.zero
            Icon.ImageRectOffset = if Data then Data.ImageRectOffset else Vector2.zero
            Icon.Visible = Data ~= nil
            UpdateLayout()
        end
        function Object:SetCallback(Callback: ValueModel.ActivationCallback?) Model:SetCallback(Callback) end
        function Object:SetOnChanged(Callback: ValueModel.ChangedCallback?)
            if self:IsDestroyed() then return end
            assert(Callback == nil or type(Callback) == "function", "[AstralFlow] Invalid OnChanged")
            OnChanged = Callback
        end
        -- Internal activation path used by the shared keyboard dispatcher.
        function Object:_activateKey(Key: Key): boolean
            if self:IsDestroyed() or not self:IsEnabled() or not self:IsVisible() or Recording then return false end
            -- Ordinary hidden windows retain their existing activation policy.
            -- Loading is a distinct startup state and must not activate bindings.
            local Ancestor: Instance? = Root
            while Ancestor do
                if Ancestor:GetAttribute("AstralFlowLoading") == true then return false end
                Ancestor = Ancestor.Parent
            end
            return Model:Activate(Key)
        end
        function Object:SetVisible(Visible: boolean)
            BaseComponent.SetVisible(self, Visible)
            if not self:IsDestroyed() and not Visible then
                Recording = false
                ClearFeedback()
                KeybindManager._releaseRecording(self)
                Hovered = false
                Update(false)
            end
        end
        function Object:_dispose(DestroyRoot: boolean)
            if self:IsDestroyed() then return end
            Recording = false
            ClearFeedback()
            KeybindManager._unregisterComponent(self)
            OnChanged = nil
            Model:Destroy()
            BaseComponent._dispose(self, DestroyRoot)
        end
        Object:_setThemeHandler(function() Update(false) end)
        Object:_setEnabledHandler(function(Enabled: boolean)
            Root.Interactable = Enabled
            Root.Selectable = Enabled
            if not Enabled then Recording = false; ClearFeedback(); KeybindManager._releaseRecording(Object); Hovered = false end
            Update(false)
        end)
        Object:_trackConnection(Root.MouseEnter:Connect(function()
            if Object:IsEnabled() then Hovered = true; Update(true) end
        end))
        Object:_trackConnection(Root.MouseLeave:Connect(function()
            Hovered = false; Update(true)
        end))
        Object:_trackConnection(Root.Activated:Connect(function()
            if Object:IsRecording() then Object:CancelRecording() else Object:StartRecording() end
        end))
    
        -- Use the existing component connection lifecycle for visibility observers.
        local Ancestor: Instance? = Root
        local function OnVisibilityChanged()
            if Object:IsRecording() and not CanRecord() then Object:CancelRecording() end
        end
        while Ancestor do
            if Ancestor:IsA("GuiObject") then
                Object:_trackConnection(Ancestor:GetPropertyChangedSignal("Visible"):Connect(OnVisibilityChanged))
            elseif Ancestor:IsA("ScreenGui") then
                Object:_trackConnection(Ancestor:GetPropertyChangedSignal("Enabled"):Connect(OnVisibilityChanged))
                break
            end
            Ancestor = Ancestor.Parent
        end
    
        if CompactHost then
            Object:_trackConnection(CompactHost:GetAttributeChangedSignal("AstralFlowCompact"):Connect(function()
                if not Object:IsDestroyed() then UpdateLayout() end
            end))
        end
        Object:SetIcon(Config.Icon)
        UpdateLayout()
        Update(false)
        local Cleared = KeybindManager._applyReplacements(InitialConflicts)
        KeybindManager._registerComponent(Object)
        if #Cleared > 0 then task.defer(KeybindManager._notifyReplacements, Cleared) end
        return Object :: KeybindObject
    end
    
    return Keybind
end

-- Module: Components/Label
__modules["Components/Label"] = function()
    
    -- AstralFlow UI | Components/Label.lua
    
    local BaseComponent = __require("Components/BaseComponent")
    
    local UI = __require("Utilities/Instance")
    
    local Icons = __require("Utilities/Icons")
    
    local Theme = __require("Core/Theme")
    
    local Label = {}
    
    export type Config = BaseComponent.Config & {
        Text: string?,
        Icon: string?,
        Color: Color3?,
    }
    
    export type LabelObject = BaseComponent.ComponentObject & {
        Icon: string?,
    
        GetText: (LabelObject) -> string,
        SetText: (LabelObject, string) -> (),
    
        GetColor: (LabelObject) -> Color3,
        SetColor: (LabelObject, Color3?) -> (),
        ResetColor: (LabelObject) -> (),
    
        SetName: (LabelObject, string) -> (),
        SetIcon: (LabelObject, string?) -> (),
    }
    
    function Label.new(
        Config: Config,
        Parent: Instance,
        Palette: Theme.Palette
    ): LabelObject
    
        -- Configuration validation
    
        assert(
            type(Config) == "table"
                and type(Config.Name) == "string"
                and #Config.Name > 0,
            "[AstralFlow] Label requires a valid name"
        )
    
        assert(
            Config.Text == nil
                or type(Config.Text) == "string",
            "[AstralFlow] Text must be a string"
        )
    
        assert(
            Config.Icon == nil
                or type(Config.Icon) == "string",
            "[AstralFlow] Icon must be a string"
        )
    
        assert(
            Config.Color == nil
                or typeof(Config.Color) == "Color3",
            "[AstralFlow] Color must be a Color3"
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
    
        -- Private state
    
        local Text = Config.Text or ""
        local ColorOverride = Config.Color
    
        -- Root
    
        local Root = UI.Create("Frame", {
            Name = Config.Name .. "Label",
    
            Size = UDim2.new(1, 0, 0, 40),
    
            BackgroundColor3 = Palette.Input,
            BorderSizePixel = 0,
    
            ClipsDescendants = true,
            Active = false,
        }, Parent) :: Frame
    
        UI.Corner(Root, 7)
    
        local Stroke = UI.Stroke(
            Root,
            Palette.Border,
            1,
            0.2
        )
    
        -- Icon
    
        local Icon = UI.Create("ImageLabel", {
            Name = "Icon",
    
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 12, 0.5, 0),
            Size = UDim2.fromOffset(18, 18),
    
            BackgroundTransparency = 1,
    
            ImageColor3 = Palette.Accent,
            ScaleType = Enum.ScaleType.Fit,
    
            Visible = false,
            Active = false,
        }, Root) :: ImageLabel
    
        -- Name
    
        local Title = UI.Create("TextLabel", {
            Name = "Title",
    
            Position = UDim2.fromOffset(12, 0),
            Size = UDim2.new(0.5, -18, 1, 0),
    
            BackgroundTransparency = 1,
    
            Text = Config.Name,
            TextColor3 = Palette.Text,
            TextSize = 13,
    
            Font = Enum.Font.GothamMedium,
    
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
    
            Active = false,
        }, Root) :: TextLabel
    
        -- Value
    
        local ValueLabel = UI.Create("TextLabel", {
            Name = "ValueLabel",
    
            Position = UDim2.new(0.5, 6, 0, 0),
            Size = UDim2.new(0.5, -18, 1, 0),
    
            BackgroundTransparency = 1,
    
            Text = Text,
            TextColor3 = ColorOverride or Palette.Accent,
            TextSize = 13,
    
            Font = Enum.Font.GothamMedium,
    
            TextXAlignment = Enum.TextXAlignment.Right,
            TextTruncate = Enum.TextTruncate.AtEnd,
    
            Active = false,
        }, Root) :: TextLabel
    
        -- Base component
    
        local Object = BaseComponent.new(
            Config,
            "Label",
            Root,
            Palette
        ) :: any
    
        Object.Icon = Config.Icon
    
        -- Layout
    
        local function UpdateLayout()
            if Object:IsDestroyed() then return end
    
            local Offset =
                if Icon.Visible then 38 else 12
    
            Title.Position = UDim2.fromOffset(
                Offset,
                0
            )
    
            if Text == "" then
                Title.Size = UDim2.new(
                    1, -Offset - 12,
                    1, 0
                )
    
                ValueLabel.Visible = false
            else
                Title.Size = UDim2.new(
                    0.5, -Offset - 6,
                    1, 0
                )
    
                ValueLabel.Visible = true
            end
        end
    
        -- Appearance
    
        local function UpdateColors()
            if Object:IsDestroyed() then return end
    
            local Colors = Object:GetPalette()
            local Enabled = Object:IsEnabled()
    
            Root.BackgroundColor3 = Colors.Input
            Stroke.Color = Colors.Border
    
            Title.TextColor3 =
                if Enabled
                then Colors.Text
                else Colors.Muted
    
            Icon.ImageColor3 =
                if Enabled
                then Colors.Accent
                else Colors.Muted
    
            ValueLabel.TextColor3 =
                if Enabled
                then ColorOverride or Colors.Accent
                else Colors.Muted
        end
    
        -- Text management
    
        function Object:GetText(): string
            return Text
        end
    
        function Object:SetText(NewText: string)
            if self:IsDestroyed() then return end
    
            assert(
                type(NewText) == "string",
                "[AstralFlow] Text must be a string"
            )
    
            Text = NewText
            ValueLabel.Text = NewText
    
            UpdateLayout()
        end
    
        -- Color management
    
        function Object:GetColor(): Color3
            return ColorOverride
                or self:GetPalette().Accent
        end
    
        function Object:SetColor(Color: Color3?)
            if self:IsDestroyed() then return end
    
            assert(
                Color == nil
                    or typeof(Color) == "Color3",
                "[AstralFlow] Color must be a Color3"
            )
    
            ColorOverride = Color
    
            UpdateColors()
        end
    
        function Object:ResetColor()
            self:SetColor(nil)
        end
    
        -- Dynamic configuration
    
        function Object:SetName(Name: string)
            if self:IsDestroyed() then return end
    
            assert(
                type(Name) == "string"
                    and #Name > 0,
                "[AstralFlow] Invalid Label name"
            )
    
            self.Name = Name
    
            Root.Name = Name .. "Label"
            Title.Text = Name
        end
    
        function Object:SetIcon(NewIcon: string?)
            if self:IsDestroyed() then return end
    
            assert(
                NewIcon == nil
                    or type(NewIcon) == "string",
                "[AstralFlow] Icon must be a string"
            )
    
            self.Icon = NewIcon
    
            local Data = Icons.Get(NewIcon)
    
            Icon.Image =
                if Data then Data.Image else ""
    
            Icon.ImageRectSize =
                if Data
                then Data.ImageRectSize
                else Vector2.zero
    
            Icon.ImageRectOffset =
                if Data
                then Data.ImageRectOffset
                else Vector2.zero
    
            Icon.Visible = Data ~= nil
    
            UpdateLayout()
        end
    
        -- Theme integration
    
        Object:_setThemeHandler(function()
            UpdateColors()
        end)
    
        -- Enabled state integration
    
        Object:_setEnabledHandler(function()
            UpdateColors()
        end)
    
        -- Initial appearance
    
        Object:SetIcon(Config.Icon)
    
        UpdateLayout()
        UpdateColors()
    
        return Object :: LabelObject
    end
    
    return Label
end

-- Module: Components/Paragraph
__modules["Components/Paragraph"] = function()
    
    -- AstralFlow UI | Components/Paragraph.lua
    
    local BaseComponent = __require("Components/BaseComponent")
    
    local UI = __require("Utilities/Instance")
    
    local Icons = __require("Utilities/Icons")
    
    local Theme = __require("Core/Theme")
    
    local Paragraph = {}
    
    export type Config = BaseComponent.Config & {
        Text: string?,
        Icon: string?,
        Color: Color3?,
    }
    
    export type ParagraphObject = BaseComponent.ComponentObject & {
        Icon: string?,
    
        GetText: (ParagraphObject) -> string,
        SetText: (ParagraphObject, string) -> (),
    
        GetColor: (ParagraphObject) -> Color3,
        SetColor: (ParagraphObject, Color3?) -> (),
        ResetColor: (ParagraphObject) -> (),
    
        SetName: (ParagraphObject, string) -> (),
        SetIcon: (ParagraphObject, string?) -> (),
    }
    
    function Paragraph.new(
        Config: Config,
        Parent: Instance,
        Palette: Theme.Palette
    ): ParagraphObject
    
        -- Configuration validation
    
        assert(
            type(Config) == "table"
                and type(Config.Name) == "string"
                and #Config.Name > 0,
            "[AstralFlow] Paragraph requires a valid name"
        )
    
        assert(
            Config.Text == nil
                or type(Config.Text) == "string",
            "[AstralFlow] Text must be a string"
        )
    
        assert(
            Config.Icon == nil
                or type(Config.Icon) == "string",
            "[AstralFlow] Icon must be a string"
        )
    
        assert(
            Config.Color == nil
                or typeof(Config.Color) == "Color3",
            "[AstralFlow] Color must be a Color3"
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
    
        -- Private state
    
        local Text = Config.Text or ""
        local ColorOverride = Config.Color
    
        -- Root
    
        local Root = UI.Create("Frame", {
            Name = Config.Name .. "Paragraph",
    
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
    
            BackgroundColor3 = Palette.Input,
            BorderSizePixel = 0,
    
            Active = false,
        }, Parent) :: Frame
    
        UI.Corner(Root, 7)
    
        local Stroke = UI.Stroke(
            Root,
            Palette.Border,
            1,
            0.2
        )
    
        UI.Padding(
            Root,
            12, 12,
            10, 12
        )
    
        UI.List(Root, {
            Padding = UDim.new(0, 6),
            SortOrder = Enum.SortOrder.LayoutOrder,
        })
    
        -- Header
    
        local Header = UI.Create("Frame", {
            Name = "Header",
    
            LayoutOrder = 1,
    
            Size = UDim2.new(1, 0, 0, 20),
    
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
    
            Active = false,
        }, Root) :: Frame
    
        -- Icon
    
        local Icon = UI.Create("ImageLabel", {
            Name = "Icon",
    
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 0, 0.5, 0),
            Size = UDim2.fromOffset(18, 18),
    
            BackgroundTransparency = 1,
    
            ImageColor3 = Palette.Accent,
            ScaleType = Enum.ScaleType.Fit,
    
            Visible = false,
            Active = false,
        }, Header) :: ImageLabel
    
        -- Title
    
        local Title = UI.Create("TextLabel", {
            Name = "Title",
    
            Size = UDim2.fromScale(1, 1),
    
            BackgroundTransparency = 1,
    
            Text = Config.Name,
            TextColor3 = Palette.Text,
            TextSize = 13,
    
            Font = Enum.Font.GothamMedium,
    
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
    
            Active = false,
        }, Header) :: TextLabel
    
        -- Multiline text
    
        local Body = UI.Create("TextLabel", {
            Name = "Body",
    
            LayoutOrder = 2,
    
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
    
            BackgroundTransparency = 1,
    
            Text = Text,
            TextColor3 = ColorOverride or Palette.Muted,
            TextSize = 12,
    
            Font = Enum.Font.Gotham,
    
            TextWrapped = true,
            RichText = false,
    
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
    
            Active = false,
            Visible = Text ~= "",
        }, Root) :: TextLabel
    
        -- Base component
    
        local Object = BaseComponent.new(
            Config,
            "Paragraph",
            Root,
            Palette
        ) :: any
    
        Object.Icon = Config.Icon
    
        -- Layout
    
        local function UpdateLayout()
            if Object:IsDestroyed() then return end
    
            local Offset =
                if Icon.Visible then 26 else 0
    
            Title.Position = UDim2.fromOffset(
                Offset,
                0
            )
    
            Title.Size = UDim2.new(
                1, -Offset,
                1, 0
            )
    
            Body.Visible = Text ~= ""
        end
    
        -- Appearance
    
        local function UpdateColors()
            if Object:IsDestroyed() then return end
    
            local Colors = Object:GetPalette()
            local Enabled = Object:IsEnabled()
    
            Root.BackgroundColor3 = Colors.Input
            Stroke.Color = Colors.Border
    
            Title.TextColor3 =
                if Enabled
                then Colors.Text
                else Colors.Muted
    
            Icon.ImageColor3 =
                if Enabled
                then Colors.Accent
                else Colors.Muted
    
            Body.TextColor3 =
                if Enabled
                then ColorOverride or Colors.Muted
                else Colors.Muted
    
            Body.TextTransparency =
                if Enabled then 0 else 0.35
        end
    
        -- Text management
    
        function Object:GetText(): string
            return Text
        end
    
        function Object:SetText(NewText: string)
            if self:IsDestroyed() then return end
    
            assert(
                type(NewText) == "string",
                "[AstralFlow] Text must be a string"
            )
    
            Text = NewText
    
            Body.Text = NewText
    
            UpdateLayout()
        end
    
        -- Color management
    
        function Object:GetColor(): Color3
            return ColorOverride
                or self:GetPalette().Muted
        end
    
        function Object:SetColor(Color: Color3?)
            if self:IsDestroyed() then return end
    
            assert(
                Color == nil
                    or typeof(Color) == "Color3",
                "[AstralFlow] Color must be a Color3"
            )
    
            ColorOverride = Color
    
            UpdateColors()
        end
    
        function Object:ResetColor()
            self:SetColor(nil)
        end
    
        -- Dynamic configuration
    
        function Object:SetName(Name: string)
            if self:IsDestroyed() then return end
    
            assert(
                type(Name) == "string"
                    and #Name > 0,
                "[AstralFlow] Invalid Paragraph name"
            )
    
            self.Name = Name
    
            Root.Name = Name .. "Paragraph"
            Title.Text = Name
        end
    
        function Object:SetIcon(NewIcon: string?)
            if self:IsDestroyed() then return end
    
            assert(
                NewIcon == nil
                    or type(NewIcon) == "string",
                "[AstralFlow] Icon must be a string"
            )
    
            self.Icon = NewIcon
    
            local Data = Icons.Get(NewIcon)
    
            Icon.Image =
                if Data then Data.Image else ""
    
            Icon.ImageRectSize =
                if Data
                then Data.ImageRectSize
                else Vector2.zero
    
            Icon.ImageRectOffset =
                if Data
                then Data.ImageRectOffset
                else Vector2.zero
    
            Icon.Visible = Data ~= nil
    
            UpdateLayout()
        end
    
        -- Theme integration
    
        Object:_setThemeHandler(function()
            UpdateColors()
        end)
    
        -- Enabled state integration
    
        Object:_setEnabledHandler(function()
            UpdateColors()
        end)
    
        -- Initial appearance
    
        Object:SetIcon(Config.Icon)
    
        UpdateLayout()
        UpdateColors()
    
        return Object :: ParagraphObject
    end
    
    return Paragraph
end

-- Module: Components/ProgressBar
__modules["Components/ProgressBar"] = function()
    
    -- AstralFlow UI | Stage 10.5.6 — public API and lifecycle
    local BaseComponent=__require("Components/BaseComponent")
    local ValueModel=__require("Core/ProgressBarValue")
    local Theme=__require("Core/Theme")
    local UI=__require("Utilities/Instance")
    local Icons=__require("Utilities/Icons")
    
    local Animation=__require("Utilities/Tween")
    
    local ProgressBar={}
    export type Config=ValueModel.Config
    export type ProgressBarObject=BaseComponent.ComponentObject & {
        Description: string?, Icon: string?,
        GetValue: (ProgressBarObject)->number,
        GetDefault: (ProgressBarObject)->number,
        SetValue: (ProgressBarObject,number,boolean?)->boolean,
        Increment: (ProgressBarObject,number?,boolean?)->boolean,
        Decrement: (ProgressBarObject,number?,boolean?)->boolean,
        Reset: (ProgressBarObject,boolean?)->boolean,
        Complete: (ProgressBarObject,boolean?)->boolean,
        IsComplete: (ProgressBarObject)->boolean,
        GetRange: (ProgressBarObject)->(number,number),
        SetRange: (ProgressBarObject,number,number,boolean?)->boolean,
        GetProgress: (ProgressBarObject)->number,
        SetProgress: (ProgressBarObject,number,boolean?)->boolean,
        GetPercentage: (ProgressBarObject)->number,
        SetPercentage: (ProgressBarObject,number,boolean?)->boolean,
        SetDisplayMode: (ProgressBarObject,ValueModel.DisplayMode)->(),
        GetDisplayMode: (ProgressBarObject)->ValueModel.DisplayMode,
        SetSuffix: (ProgressBarObject,string)->(),
        SetPrecision: (ProgressBarObject,number)->(),
        SetAnimated: (ProgressBarObject,boolean)->(),
        SetAnimationDuration: (ProgressBarObject,number)->(),
        SetColor: (ProgressBarObject,Color3?)->(),
        GetColor: (ProgressBarObject)->Color3,
        SetIndeterminate: (ProgressBarObject,boolean)->(),
        IsIndeterminate: (ProgressBarObject)->boolean,
        SetName: (ProgressBarObject,string)->(),
        SetDescription: (ProgressBarObject,string?)->(),
        SetIcon: (ProgressBarObject,string?)->(),
        SetCallback: (ProgressBarObject,ValueModel.Callback?)->(),
    }
    function ProgressBar.new(Config: Config,Parent: Instance,Palette: Theme.Palette): ProgressBarObject
        ValueModel.ValidateConfig(Config)
        local Model=ValueModel.new(Config)
        local Callback=Config.Callback
        Model:SetCallback(nil)
        local Root=UI.Create("Frame",{Name=Config.Name.."ProgressBar",Size=UDim2.new(1,0,0,60),
            BackgroundColor3=Palette.Input,BorderSizePixel=0,ClipsDescendants=true},Parent) :: Frame
        UI.Corner(Root,7)
        local Stroke=UI.Stroke(Root,Palette.Border,1,.2)
        local Icon=UI.Create("ImageLabel",{Name="Icon",Position=UDim2.fromOffset(12,12),
            Size=UDim2.fromOffset(18,18),BackgroundTransparency=1,ScaleType=Enum.ScaleType.Fit,
            Visible=false,Active=false},Root) :: ImageLabel
        local Title=UI.Create("TextLabel",{Name="Title",Position=UDim2.fromOffset(12,10),
            Size=UDim2.new(1,-100,0,20),Text=Config.Name,Font=Enum.Font.GothamMedium,
            TextSize=13,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,
            BackgroundTransparency=1},Root) :: TextLabel
        local Description=UI.Create("TextLabel",{Name="Description",Position=UDim2.fromOffset(12,29),
            Size=UDim2.new(1,-100,0,18),Text=Config.Description or "",Font=Enum.Font.Gotham,
            TextSize=11,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,
            BackgroundTransparency=1},Root) :: TextLabel
        local Display=UI.Create("TextLabel",{Name="Display",AnchorPoint=Vector2.new(1,0),
            Position=UDim2.new(1,-12,0,10),Size=UDim2.new(.35,0,0,20),
            Text="",Font=Enum.Font.GothamMedium,TextSize=12,
            TextXAlignment=Enum.TextXAlignment.Right,TextTruncate=Enum.TextTruncate.AtEnd,
            BackgroundTransparency=1},Root) :: TextLabel
        local Track=UI.Create("Frame",{Name="Track",Position=UDim2.new(0,12,1,-20),
            Size=UDim2.new(1,-24,0,8),BackgroundColor3=Palette.Surface,BorderSizePixel=0,
            ClipsDescendants=true,Active=false},Root) :: Frame
        UI.Corner(Track,4)
        local Fill=UI.Create("Frame",{Name="Fill",Size=UDim2.new(0,0,1,0),
            BackgroundColor3=Palette.Accent,BorderSizePixel=0,Active=false},Track) :: Frame
        UI.Corner(Fill,4)
        local Segment=UI.Create("Frame",{Name="Indeterminate",Size=UDim2.fromScale(.3,1),
            Position=UDim2.fromScale(.35,0),BackgroundColor3=Palette.Accent,
            BorderSizePixel=0,Visible=false,Active=false},Track) :: Frame
        UI.Corner(Segment,4)
        local Object=BaseComponent.new(Config,"ProgressBar",Root,Palette) :: any
        Object.Description=Config.Description
        Object.Icon=Config.Icon
        local Animated=Config.Animated~=false
        local Duration=Config.AnimationDuration or .25
        local CustomColor=Config.Color
        local Indeterminate=Config.Indeterminate==true
        local function VisibleInTree(): boolean
            local A: Instance?=Root
            while A do
                if A:IsA("GuiObject") and not A.Visible then return false end
                if A:IsA("ScreenGui") and not A.Enabled then return false end
                A=A.Parent
            end
            return true
        end
        local function CanAnimate(): boolean
            return Animated and Duration>0 and Object:IsEnabled() and VisibleInTree()
        end
        local function Layout()
            local HasDescription=Object.Description~=nil and Object.Description~=""
            local Left=if Icon.Visible then 38 else 12
            Root.Size=UDim2.new(1,0,0,if HasDescription then 78 else 60)
            Title.Position=UDim2.fromOffset(Left,10)
            Title.Size=if Model:GetDisplayMode()=="None" then UDim2.new(1,-Left-12,0,20) else UDim2.new(.65,-Left-18,0,20)
            Description.Position=UDim2.fromOffset(Left,29)
            Description.Size=UDim2.new(1,-Left-12,0,18)
            Description.Visible=HasDescription
        end
        local function RefreshDisplay()
            Display.Text=if Indeterminate and Model:GetDisplayMode()~="None" then "Loading..." else Model:GetDisplayText()
            Display.Visible=Model:GetDisplayMode()~="None"
        end
        local function Snap()
            Animation.Cancel(Fill)
            Fill.Size=UDim2.fromScale(Model:GetProgress(),1)
            Fill.Visible=not Indeterminate and Model:GetProgress()>0
        end
        local function Refresh(Animate: boolean)
            RefreshDisplay()
            local Goal=UDim2.fromScale(Model:GetProgress(),1)
            if not Indeterminate and Animate and CanAnimate() and Fill.Size~=Goal then
                Fill.Visible=true
                Animation.Play(Fill,{Size=Goal},TweenInfo.new(Duration,Enum.EasingStyle.Quad,Enum.EasingDirection.Out))
            else
                Snap()
            end
        end
        local function UpdateSegment()
            if not Indeterminate then
                Animation.Cancel(Segment)
                Segment.Visible=false
                return
            end
            Segment.Visible=true
            if CanAnimate() then
                if not Animation.IsAnimating(Segment) then
                    Segment.Position=UDim2.fromScale(-.3,0)
                    Animation.Play(Segment,{Position=UDim2.fromScale(1,0)},
                        TweenInfo.new(1.4,Enum.EasingStyle.Linear,Enum.EasingDirection.Out,-1,false))
                end
            else
                Animation.Cancel(Segment)
                Segment.Position=UDim2.fromScale(.35,0)
            end
        end
        local function Style()
            local C=Object:GetPalette()
            local Enabled=Object:IsEnabled()
            Root.BackgroundColor3=C.Input
            Stroke.Color=C.Border
            Title.TextColor3=if Enabled then C.Text else C.Muted
            Description.TextColor3=C.Muted
            local Effective=CustomColor or C.Accent
            Icon.ImageColor3=if Enabled then Effective else C.Muted
            Display.TextColor3=if Enabled then Effective else C.Muted
            Track.BackgroundColor3=C.Surface
            Fill.BackgroundColor3=if Enabled then Effective else C.Muted
            Segment.BackgroundColor3=Fill.BackgroundColor3
        end
        local function Update(Silent: boolean?,Operation: (()->boolean)): boolean
            if Object:IsDestroyed() then return false end
            assert(Silent==nil or type(Silent)=="boolean","[AstralFlow] Silent must be a boolean")
            local Before=Model:GetValue()
            local PreviousProgress=Model:GetProgress()
            local Result=Operation()
            if Model:GetProgress()~=PreviousProgress then Refresh(true) else RefreshDisplay() end
            if Model:GetValue()~=Before and not Silent then Object:_invokeCallback(Callback,Model:GetValue()) end
            return Result
        end
        function Object:GetValue() return Model:GetValue() end
        function Object:GetDefault() return Model:GetDefault() end
        function Object:GetRange() return Model:GetRange() end
        function Object:GetProgress() return Model:GetProgress() end
        function Object:GetPercentage() return Model:GetPercentage() end
        function Object:IsComplete() return Model:IsComplete() end
        function Object:SetValue(V: number,Silent: boolean?) return Update(Silent,function() return Model:SetValue(V,true) end) end
        function Object:Increment(N: number?,Silent: boolean?) return Update(Silent,function() return Model:Increment(N,true) end) end
        function Object:Decrement(N: number?,Silent: boolean?) return Update(Silent,function() return Model:Decrement(N,true) end) end
        function Object:Reset(Silent: boolean?) return Update(Silent,function() return Model:Reset(true) end) end
        function Object:Complete(Silent: boolean?) return Update(Silent,function() return Model:Complete(true) end) end
        function Object:SetRange(A: number,B: number,Silent: boolean?) return Update(Silent,function() return Model:SetRange(A,B,true) end) end
        function Object:SetProgress(V: number,Silent: boolean?) return Update(Silent,function() return Model:SetProgress(V,true) end) end
        function Object:SetPercentage(V: number,Silent: boolean?) return Update(Silent,function() return Model:SetPercentage(V,true) end) end
        function Object:GetDisplayMode() return Model:GetDisplayMode() end
        function Object:SetDisplayMode(Value: ValueModel.DisplayMode)
            if self:IsDestroyed() then return end
            Model:SetDisplayMode(Value); RefreshDisplay(); Layout()
        end
        function Object:SetSuffix(Value: string)
            if self:IsDestroyed() then return end
            Model:SetSuffix(Value); RefreshDisplay()
        end
        function Object:SetPrecision(Value: number)
            if self:IsDestroyed() then return end
            Model:SetPrecision(Value); RefreshDisplay()
        end
        function Object:SetAnimated(Value: boolean)
            if self:IsDestroyed() then return end
            assert(type(Value)=="boolean","[AstralFlow] Invalid Animated")
            Animated=Value
            if not Animated then Snap() end
            UpdateSegment()
        end
        function Object:SetAnimationDuration(Value: number)
            if self:IsDestroyed() then return end
            assert(type(Value)=="number" and Value>=0 and Value<math.huge,"[AstralFlow] Invalid AnimationDuration")
            Duration=Value
            if Duration==0 then Snap() end
            UpdateSegment()
        end
        function Object:GetColor(): Color3 return CustomColor or self:GetPalette().Accent end
        function Object:SetColor(Value: Color3?)
            if self:IsDestroyed() then return end
            assert(Value==nil or (typeof(Value)=="Color3" and Value.R>=0 and Value.R<=1
                and Value.G>=0 and Value.G<=1 and Value.B>=0 and Value.B<=1),"[AstralFlow] Invalid Color")
            CustomColor=Value
            Style()
        end
        function Object:IsIndeterminate(): boolean return not self:IsDestroyed() and Indeterminate end
        function Object:SetIndeterminate(Value: boolean)
            if self:IsDestroyed() then return end
            assert(type(Value)=="boolean","[AstralFlow] Invalid Indeterminate")
            if Value==Indeterminate then return end
            Indeterminate=Value
            Refresh(false)
            UpdateSegment()
        end
        function Object:_isIndeterminateAnimating(): boolean
            return not self:IsDestroyed() and Animation.IsAnimating(Segment)
        end
        function Object:_isProgressAnimating(): boolean return not self:IsDestroyed() and Animation.IsAnimating(Fill) end
        function Object:SetVisible(Value: boolean)
            BaseComponent.SetVisible(self,Value)
            if not self:IsDestroyed() then
                if not Value then Snap() end
                UpdateSegment()
            end
        end
        function Object:SetName(Value: string)
            if self:IsDestroyed() then return end
            assert(type(Value)=="string" and #Value>0,"[AstralFlow] Invalid name")
            self.Name=Value; Root.Name=Value.."ProgressBar"; Title.Text=Value
        end
        function Object:SetDescription(Value: string?)
            if self:IsDestroyed() then return end
            assert(Value==nil or type(Value)=="string","[AstralFlow] Invalid description")
            self.Description=Value; Description.Text=Value or ""; Layout()
        end
        function Object:SetIcon(Value: string?)
            if self:IsDestroyed() then return end
            assert(Value==nil or type(Value)=="string","[AstralFlow] Invalid icon")
            self.Icon=Value
            local Data=Icons.Get(Value)
            Icon.Image=if Data then Data.Image else ""
            Icon.ImageRectSize=if Data then Data.ImageRectSize else Vector2.zero
            Icon.ImageRectOffset=if Data then Data.ImageRectOffset else Vector2.zero
            Icon.Visible=Data~=nil
            Layout()
        end
        function Object:SetCallback(Value: ValueModel.Callback?)
            if self:IsDestroyed() then return end
            assert(Value==nil or type(Value)=="function","[AstralFlow] Invalid Callback")
            Callback=Value
        end
        function Object:_dispose(DestroyRoot: boolean)
            if self:IsDestroyed() then return end
            Animation.Cancel(Segment)
            Callback=nil; Model:Destroy()
            BaseComponent._dispose(self,DestroyRoot)
        end
        Object:_setThemeHandler(Style)
        Object:_setEnabledHandler(function(Enabled: boolean)
            Style()
            if not Enabled then Snap() end
            UpdateSegment()
        end)
        Object:_trackConnection(Fill:GetPropertyChangedSignal("Size"):Connect(function()
            Fill.Visible=not Indeterminate and Fill.Size.X.Scale>0
        end))
        local A: Instance?=Root
        local function OnVisibility()
            if Object:IsDestroyed() then return end
            if not VisibleInTree() then Snap() end
            UpdateSegment()
        end
        while A do
            if A:IsA("GuiObject") then
                Object:_trackConnection(A:GetPropertyChangedSignal("Visible"):Connect(OnVisibility))
            elseif A:IsA("ScreenGui") then
                Object:_trackConnection(A:GetPropertyChangedSignal("Enabled"):Connect(OnVisibility))
            end
            A=A.Parent
        end
        Object:SetIcon(Config.Icon)
        Refresh(false)
        UpdateSegment()
        return Object :: ProgressBarObject
    end
    return ProgressBar
end

-- Module: Components/Slider
__modules["Components/Slider"] = function()
    
    -- AstralFlow UI | Components/Slider.lua
    
    local UserInputService = game:GetService("UserInputService")
    local InteractionManager=__require("Core/InteractionManager")
    local Dialog=__require("Overlays/Dialog")
    local TextEntry=__require("Utilities/TextEntry")
    
    local BaseComponent = __require("Components/BaseComponent")
    
    local UI = __require("Utilities/Instance")
    
    local Icons = __require("Utilities/Icons")
    
    local Theme = __require("Core/Theme")
    
    local Slider = {}
    
    export type Config = BaseComponent.Config & {
        Description: string?,
        Icon: string?,
    
        Min: number?,
        Max: number?,
        Default: number?,
        Increment: number?,
    
        Suffix: string?,
    
        Callback: ((number) -> ())?,
    }
    
    export type SliderObject = BaseComponent.ComponentObject & {
        Description: string?,
        Icon: string?,
    
        GetValue: (SliderObject) -> number,
        SetValue: (SliderObject, number, boolean?) -> boolean,
    
        GetRange: (SliderObject) -> (number, number),
        SetRange: (SliderObject, number, number, boolean?) -> (),
    
        GetIncrement: (SliderObject) -> number,
        SetIncrement: (SliderObject, number, boolean?) -> (),
    
        SetSuffix: (SliderObject, string) -> (),
    
        SetName: (SliderObject, string) -> (),
        SetDescription: (SliderObject, string?) -> (),
        SetIcon: (SliderObject, string?) -> (),
        SetCallback: (SliderObject, ((number) -> ())?) -> (),
    }
    
    -- Numerical utilities
    
    local function IsFinite(Value: any): boolean
        return type(Value) == "number"
            and Value == Value
            and math.abs(Value) < math.huge
    end
    
    local function ValidateRange(
        Min: number,
        Max: number,
        Increment: number
    )
        assert(
            IsFinite(Min) and IsFinite(Max),
            "[AstralFlow] Slider range must contain finite numbers"
        )
    
        assert(
            Min < Max and IsFinite(Max - Min),
            "[AstralFlow] Slider Min must be less than Max"
        )
    
        assert(
            IsFinite(Increment) and Increment > 0,
            "[AstralFlow] Increment must be a positive number"
        )
    
        assert(
            (Max - Min) / Increment <= 1e12,
            "[AstralFlow] Slider increment is too small for this range"
        )
    end
    
    local function ValidateSilent(Silent: boolean?)
        assert(
            Silent == nil or type(Silent) == "boolean",
            "[AstralFlow] Silent must be a boolean"
        )
    end
    
    local function Normalize(
        Value: number,
        Min: number,
        Max: number,
        Increment: number
    ): number
    
        local Clamped = math.clamp(Value, Min, Max)
    
        -- Preserve both endpoints.
    
        if Clamped == Min then
            return Min
        end
    
        if Clamped == Max then
            return Max
        end
    
        local Steps = math.round(
            (Clamped - Min) / Increment
        )
    
        local Snapped = math.clamp(
            Min + Steps * Increment,
            Min,
            Max
        )
    
        -- Max is also a valid endpoint when the range
        -- is not evenly divisible by Increment.
    
        if Max - Clamped < math.abs(Snapped - Clamped) then
            Snapped = Max
        end
    
        if Snapped == Min or Snapped == Max then
            return Snapped
        end
    
        -- Reduce floating-point display artifacts.
    
        return math.clamp(
            tonumber(string.format("%.15g", Snapped)) or Snapped,
            Min,
            Max
        )
    end
    
    function Slider.new(
        Config: Config,
        Parent: Instance,
        Palette: Theme.Palette
    ): SliderObject
    
        -- Configuration validation
    
        assert(
            type(Config) == "table"
                and type(Config.Name) == "string"
                and #Config.Name > 0,
            "[AstralFlow] Slider requires a valid name"
        )
    
        assert(
            Config.Description == nil
                or type(Config.Description) == "string",
            "[AstralFlow] Description must be a string"
        )
    
        assert(
            Config.Icon == nil
                or type(Config.Icon) == "string",
            "[AstralFlow] Icon must be a string"
        )
    
        assert(
            Config.Suffix == nil
                or type(Config.Suffix) == "string",
            "[AstralFlow] Suffix must be a string"
        )
    
        assert(
            Config.Callback == nil
                or type(Config.Callback) == "function",
            "[AstralFlow] Callback must be a function"
        )
    
        assert(
            Config.Enabled == nil
                or type(Config.Enabled) == "boolean",
            "[AstralFlow] Enabled must be a boolean"
        )
    
        assert(
            Config.Visible == nil
                or type(Config.Visible) == "boolean",
            "[AstralFlow] Visible must be a boolean"
        )
    
        local Min = if Config.Min == nil
            then 0
            else Config.Min
    
        local Max = if Config.Max == nil
            then 100
            else Config.Max
    
        local Increment = if Config.Increment == nil
            then 1
            else Config.Increment
    
        ValidateRange(Min, Max, Increment)
    
        local Default = if Config.Default == nil
            then Min
            else Config.Default
    
        assert(
            IsFinite(Default),
            "[AstralFlow] Default must be a finite number"
        )
    
        -- Private state
    
        local Value = Normalize(
            Default,
            Min,
            Max,
            Increment
        )
    
        local Suffix = Config.Suffix or ""
        local Callback = Config.Callback
    
        local Hovered = false
        local DragInput: any = nil
        local EditingValue = false
    
    
        -- Root
    
        local Root = UI.Create("Frame", {
            Name = Config.Name .. "Slider",
    
            Size = UDim2.new(1, 0, 0, 70),
    
            BackgroundColor3 = Palette.Input,
            BorderSizePixel = 0,
    
            ClipsDescendants = true,
        }, Parent) :: Frame
    
        UI.Corner(Root, 7)
    
        local Stroke = UI.Stroke(
            Root,
            Palette.Border,
            1,
            0.2
        )
    
        -- Left icon
    
        local Icon = UI.Create("ImageLabel", {
            Name = "Icon",
    
            Position = UDim2.fromOffset(12, 12),
            Size = UDim2.fromOffset(18, 18),
    
            BackgroundTransparency = 1,
    
            ImageColor3 = Palette.Accent,
            ScaleType = Enum.ScaleType.Fit,
    
            Visible = false,
            Active = false,
        }, Root) :: ImageLabel
    
        -- Title and description
    
        local TextContainer = UI.Create("Frame", {
            Name = "TextContainer",
    
            Position = UDim2.fromOffset(12, 10),
            Size = UDim2.new(1, -100, 0, 36),
    
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
        }, Root) :: Frame
    
        local Title = UI.Create("TextLabel", {
            Name = "Title",
    
            Size = UDim2.new(1, 0, 0, 18),
    
            BackgroundTransparency = 1,
    
            Text = Config.Name,
            TextColor3 = Palette.Text,
            TextSize = 13,
    
            Font = Enum.Font.GothamMedium,
    
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, TextContainer) :: TextLabel
    
        local Description = UI.Create("TextLabel", {
            Name = "Description",
    
            Position = UDim2.fromOffset(0, 19),
            Size = UDim2.new(1, 0, 0, 16),
    
            BackgroundTransparency = 1,
    
            Text = Config.Description or "",
            TextColor3 = Palette.Muted,
            TextSize = 11,
    
            Font = Enum.Font.Gotham,
    
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
    
            Visible = false,
        }, TextContainer) :: TextLabel
    
        -- Numerical value display
    
    
        -- Editable numerical value display
    
        local ValueLabel = UI.Create("TextBox", {
            Name = "ValueLabel",
    
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -12, 0, 10),
            Size = UDim2.fromOffset(70, 22),
    
            BackgroundColor3 = Palette.Border,
            BorderSizePixel = 0,
    
            Text = "",
            TextColor3 = Palette.Text,
            TextSize = 12,
    
            Font = Enum.Font.GothamMedium,
    
            TextXAlignment = Enum.TextXAlignment.Center,
    
            ClearTextOnFocus = false,
            MultiLine = false,
            TextEditable = true,
    
            ClipsDescendants = true,
        }, Root) :: TextBox
        UI.Corner(ValueLabel, 5)
    
        -- Larger invisible input area for mouse and touch
    
        local Hitbox = UI.Create("TextButton", {
            Name = "Hitbox",
    
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 12, 1, -20),
            Size = UDim2.new(1, -24, 0, 24),
    
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
    
            Text = "",
            AutoButtonColor = false,
    
            Active = true,
            Selectable = false,
        }, Root) :: TextButton
    
        -- Slider track
    
        local Track = UI.Create("Frame", {
            Name = "Track",
    
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 7, 0.5, 0),
            Size = UDim2.new(1, -14, 0, 6),
    
            BackgroundColor3 = Palette.Border,
            BorderSizePixel = 0,
    
            Active = false,
        }, Hitbox) :: Frame
    
        UI.Corner(Track, 3)
    
        -- Progress fill
    
        local Fill = UI.Create("Frame", {
            Name = "Fill",
    
            Size = UDim2.fromScale(0, 1),
    
            BackgroundColor3 = Palette.Accent,
            BorderSizePixel = 0,
    
            Active = false,
        }, Track) :: Frame
    
        UI.Corner(Fill, 3)
    
        -- Draggable knob
    
        local Knob = UI.Create("Frame", {
            Name = "Knob",
    
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0, 0.5),
            Size = UDim2.fromOffset(14, 14),
    
            BackgroundColor3 = Palette.Accent,
            BorderSizePixel = 0,
    
            Active = false,
        }, Track) :: Frame
    
        UI.Corner(Knob, 7)
    
        local KnobCenter = UI.Create("Frame", {
            Name = "Center",
    
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(6, 6),
    
            BackgroundColor3 = Palette.AccentText,
            BorderSizePixel = 0,
    
            Active = false,
        }, Knob) :: Frame
    
        UI.Corner(KnobCenter, 3)
    
        -- Range labels
    
        local MinLabel = UI.Create("TextLabel", {
            Name = "MinLabel",
    
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 12, 1, -5),
            Size = UDim2.new(0.5, -12, 0, 14),
    
            BackgroundTransparency = 1,
    
            Text = "",
            TextColor3 = Palette.Muted,
            TextSize = 10,
    
            Font = Enum.Font.Gotham,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, Root) :: TextLabel
    
        local MaxLabel = UI.Create("TextLabel", {
            Name = "MaxLabel",
    
            AnchorPoint = Vector2.new(1, 1),
            Position = UDim2.new(1, -12, 1, -5),
            Size = UDim2.new(0.5, -12, 0, 14),
    
            BackgroundTransparency = 1,
    
            Text = "",
            TextColor3 = Palette.Muted,
            TextSize = 10,
    
            Font = Enum.Font.Gotham,
            TextXAlignment = Enum.TextXAlignment.Right,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, Root) :: TextLabel
    
        -- Base component
    
        local Object = BaseComponent.new(
            Config,
            "Slider",
            Root,
            Palette
        ) :: any
    
        Object.Description = Config.Description
        Object.Icon = Config.Icon
    
        -- Layout
    
        local CompactHost = UI.CompactHost(Parent)
        local function UpdateLayout()
            local Compact = CompactHost ~= nil and CompactHost:GetAttribute("AstralFlowCompact") == true
            if Object:IsDestroyed() then return end
    
            local HasDescription =
                Object.Description ~= nil
                and Object.Description ~= ""
    
            local TextOffset = if Icon.Visible
                then 38
                else 12
    
            Root.Size = UDim2.new(
                1, 0, 0,
                (if HasDescription then 86 else 70) + (if Compact then 38 else 0)
            )
    
            TextContainer.Position =
                UDim2.fromOffset(TextOffset, 10)
    
            TextContainer.Size = UDim2.new(
                1, -TextOffset - 90,
                0, 36
            )
    
            Hitbox.Size = UDim2.new(1, -24, 0, if Compact then 44 else 24)
            ValueLabel.Size = UDim2.fromOffset(70, if Compact then 34 else 22)
            Track.Size = UDim2.new(1, -14, 0, if Compact then 8 else 6)
            Knob.Size = UDim2.fromOffset(if Compact then 20 else 14, if Compact then 20 else 14)
            Description.Visible = HasDescription
        end
    
        -- Number formatting
    
        local function FormatNumber(Number: number): string
            return string.format("%.15g", Number)
        end
    
        -- Immediate value rendering
    
        local function UpdateValueVisual()
            if Object:IsDestroyed() then return end
    
            local Alpha = math.clamp(
                (Value - Min) / (Max - Min),
                0,
                1
            )
    
            Fill.Size = UDim2.fromScale(Alpha, 1)
    
            Knob.Position = UDim2.fromScale(
                Alpha,
                0.5
            )
    
            if not EditingValue then
                ValueLabel.Text = FormatNumber(Value) .. Suffix
            end
    
            MinLabel.Text = FormatNumber(Min)
            MaxLabel.Text = FormatNumber(Max)
        end
    
        -- Theme and interaction appearance
    
        local function UpdateColors()
            if Object:IsDestroyed() then return end
    
            local Colors = Object:GetPalette()
            local Enabled = Object:IsEnabled()
    
            local Highlighted = Enabled
                and (Hovered or DragInput ~= nil)
    
            Root.BackgroundColor3 = if Highlighted
                then Colors.Hover
                else Colors.Input
    
            Stroke.Color = if Highlighted
                then Colors.Accent:Lerp(Colors.Border, 0.45)
                else Colors.Border
    
            Title.TextColor3 = if Enabled
                then Colors.Text
                else Colors.Muted
    
            Description.TextColor3 = Colors.Muted
    
            Description.TextTransparency = if Enabled
                then 0
                else 0.35
    
            Icon.ImageColor3 = if Enabled
                then Colors.Accent
                else Colors.Muted
    
            ValueLabel.BackgroundColor3 = Colors.Border
    
            ValueLabel.TextColor3 = if Enabled
                then Colors.Text
                else Colors.Muted
    
            Track.BackgroundColor3 = Colors.Border
    
            local Accent = if Enabled
                then Colors.Accent
                else Colors.Accent:Lerp(Colors.Input, 0.55)
    
            Fill.BackgroundColor3 = Accent
            Knob.BackgroundColor3 = Accent
    
            KnobCenter.BackgroundColor3 = Colors.AccentText
    
            MinLabel.TextColor3 = Colors.Muted
            MaxLabel.TextColor3 = Colors.Muted
        end
    
        -- Value management
    
        function Object:GetValue(): number
            return Value
        end
    
        function Object:SetValue(
            NewValue: number,
            Silent: boolean?
        ): boolean
    
            if self:IsDestroyed() then
                return false
            end
    
            assert(
                IsFinite(NewValue),
                "[AstralFlow] Slider value must be a finite number"
            )
    
            ValidateSilent(Silent)
    
            local Normalized = Normalize(
                NewValue,
                Min,
                Max,
                Increment
            )
    
            if Normalized == Value then
                return false
            end
    
            Value = Normalized
    
            UpdateValueVisual()
    
            if not Silent then
                self:_invokeCallback(Callback, Value)
            end
    
            return true
        end
    
        -- Range management
    
        function Object:GetRange(): (number, number)
            return Min, Max
        end
    
        function Object:SetRange(
            NewMin: number,
            NewMax: number,
            Silent: boolean?
        )
            if self:IsDestroyed() then return end
    
            ValidateRange(NewMin, NewMax, Increment)
            ValidateSilent(Silent)
    
            Min = NewMin
            Max = NewMax
    
            local Changed = self:SetValue(Value, Silent)
    
            -- The range can change without changing Value.
    
            if not Changed then
                UpdateValueVisual()
            end
        end
    
        -- Increment management
    
        function Object:GetIncrement(): number
            return Increment
        end
    
        function Object:SetIncrement(
            NewIncrement: number,
            Silent: boolean?
        )
            if self:IsDestroyed() then return end
    
            ValidateRange(Min, Max, NewIncrement)
            ValidateSilent(Silent)
    
            Increment = NewIncrement
    
            self:SetValue(Value, Silent)
        end
    
        -- Dynamic appearance methods
    
        function Object:SetSuffix(NewSuffix: string)
            if self:IsDestroyed() then return end
    
            assert(
                type(NewSuffix) == "string",
                "[AstralFlow] Suffix must be a string"
            )
    
            Suffix = NewSuffix
    
            UpdateValueVisual()
        end
    
        function Object:SetName(Name: string)
            if self:IsDestroyed() then return end
    
            assert(
                type(Name) == "string" and #Name > 0,
                "[AstralFlow] Invalid slider name"
            )
    
            self.Name = Name
    
            Root.Name = Name .. "Slider"
            Title.Text = Name
        end
    
        function Object:SetDescription(
            NewDescription: string?
        )
            if self:IsDestroyed() then return end
    
            assert(
                NewDescription == nil
                    or type(NewDescription) == "string",
                "[AstralFlow] Description must be a string"
            )
    
            self.Description = NewDescription
    
            Description.Text = NewDescription or ""
    
            UpdateLayout()
        end
    
        function Object:SetIcon(NewIcon: string?)
            if self:IsDestroyed() then return end
    
            assert(
                NewIcon == nil or type(NewIcon) == "string",
                "[AstralFlow] Icon must be a string"
            )
    
            self.Icon = NewIcon
    
            local Data = Icons.Get(NewIcon)
    
            Icon.Image = if Data
                then Data.Image
                else ""
    
            Icon.ImageRectSize = if Data
                then Data.ImageRectSize
                else Vector2.zero
    
            Icon.ImageRectOffset = if Data
                then Data.ImageRectOffset
                else Vector2.zero
    
            Icon.Visible = Data ~= nil
    
            UpdateLayout()
        end
    
        function Object:SetCallback(
            NewCallback: ((number) -> ())?
        )
            if self:IsDestroyed() then return end
    
            assert(
                NewCallback == nil
                    or type(NewCallback) == "function",
                "[AstralFlow] Callback must be a function"
            )
    
            Callback = NewCallback
        end
    
        -- The active interaction lease restores all scroll ancestors.
        local function StopDragging()
            DragInput = nil
            InteractionManager.Release(Object)
            UpdateColors()
        end
    
        -- Check visibility through the GUI hierarchy.
    
        local function IsEffectivelyVisible(): boolean
            local Current: Instance? = Root
    
            while Current do
                if Current:IsA("GuiObject")
                    and not Current.Visible
                then
                    return false
                end
    
                if Current:IsA("ScreenGui")
                    and not Current.Enabled
                then
                    return false
                end
    
                Current = Current.Parent
            end
    
            return Root:IsDescendantOf(game)
        end
    
        local function CanEdit(): boolean
            return not Object:IsDestroyed() and Object:IsEnabled()
                and IsEffectivelyVisible() and not Dialog._hasMountedModal()
        end
    
        local function CancelValueFocus()
            EditingValue=false
            if ValueLabel:IsFocused() then ValueLabel:ReleaseFocus(false) end
            UpdateValueVisual()
        end
    
        -- Convert pointer position to numerical value.
    
        local function UpdateFromPosition(X: number)
            if not Object:IsEnabled()
                or not IsEffectivelyVisible()
            then
                StopDragging()
                return
            end
    
            local Width = Track.AbsoluteSize.X
    
            if Width <= 0 then
                return
            end
    
            local Alpha = math.clamp(
                (X - Track.AbsolutePosition.X) / Width,
                0,
                1
            )
    
            local NewValue = Min + Alpha * (Max - Min)
    
            Object:SetValue(NewValue)
        end
    
        -- Theme integration
    
        Object:_setThemeHandler(function()
            UpdateColors()
            UpdateValueVisual()
        end)
    
        -- Enabled state integration
    
    
        Object:_setEnabledHandler(function(Enabled: boolean)
            Hitbox.Interactable = Enabled
    
            ValueLabel.TextEditable = Enabled
            ValueLabel.Interactable = Enabled
    
            if not Enabled then
                Hovered = false
    
                if EditingValue then
                    EditingValue = false
    
                    ValueLabel:ReleaseFocus()
                    UpdateValueVisual()
                end
    
                StopDragging()
            end
    
            UpdateColors()
        end)
    
    
        -- Visibility integration
    
        local BaseSetVisible = Object.SetVisible
    
        function Object:SetVisible(Visible: boolean)
            BaseSetVisible(self, Visible)
    
            if not Visible and not self:IsDestroyed() then
                EditingValue = false
    
                ValueLabel:ReleaseFocus()
    
                StopDragging()
                UpdateValueVisual()
            end
        end
    
        -- Hover feedback
    
        Object:_trackConnection(
            Root.MouseEnter:Connect(function()
                if not Object:IsEnabled() then return end
    
                Hovered = true
                UpdateColors()
            end)
        )
    
        Object:_trackConnection(
            Root.MouseLeave:Connect(function()
                Hovered = false
                UpdateColors()
            end)
        )
    
    
    -- Manual value entry
    
    Object:_trackConnection(
        ValueLabel.Focused:Connect(function()
            if not ValueLabel:IsFocused() then return end
            if not CanEdit() then
                CancelValueFocus()
                return
            end
    
            StopDragging()
    
            EditingValue = true
    
            -- Remove suffix while editing.
            ValueLabel.Text = FormatNumber(Value)
    
            -- Select the entire number.
            ValueLabel.CursorPosition = #ValueLabel.Text + 1
            ValueLabel.SelectionStart = 1
        end)
    )
    
        Object:_trackConnection(
            ValueLabel.FocusLost:Connect(function()
                local WasEditing = EditingValue
    
                EditingValue = false
    
                if Object:IsDestroyed() then
                    return
                end
    
                if WasEditing and CanEdit() then
                    local EnteredValue = tonumber(ValueLabel.Text)
    
                    if EnteredValue ~= nil
                        and IsFinite(EnteredValue)
                    then
                        Object:SetValue(EnteredValue)
                    end
                end
    
                -- Restore formatted text even when the input
                -- was invalid or the value did not change.
    
                UpdateValueVisual()
            end)
        )
    
    
        TextEntry.Watch(ValueLabel,CanEdit,CancelValueFocus,function(Connection)
            Object:_trackConnection(Connection)
        end)
    
        local function CanDrag(): boolean
            return not Object:IsDestroyed() and Object:IsEnabled()
                and IsEffectivelyVisible() and not Dialog._hasMountedModal()
        end
        -- Internal seams shared by real input and automated tests.
        function Object:_beginSliderDrag(Pointer: any,Touch: boolean,X: number): boolean
            if DragInput~=nil or not CanDrag() then return false end
            if not InteractionManager.Claim(Object,Pointer,Touch,StopDragging,CanDrag) then return false end
            DragInput=Pointer
            if Touch and not InteractionManager.LockScrolling(Object,Root) then
                StopDragging()
                return false
            end
            UpdateColors()
            UpdateFromPosition(X)
            return true
        end
        function Object:_moveSliderDrag(Pointer: any,MouseMovement: boolean,X: number): boolean
            if not InteractionManager.MatchesMove(Object,Pointer,MouseMovement) then return false end
            UpdateFromPosition(X)
            return true
        end
        function Object:_endSliderDrag(Pointer: any,MouseRelease: boolean): boolean
            if not InteractionManager.MatchesEnd(Object,Pointer,MouseRelease) then return false end
            StopDragging()
            return true
        end
        function Object:_isSliderDragging(): boolean return DragInput~=nil end
        Object:_trackConnection(Hitbox.InputBegan:Connect(function(Input)
            local T=Input.UserInputType
            if T==Enum.UserInputType.MouseButton1 or T==Enum.UserInputType.Touch then
                Object:_beginSliderDrag(Input,T==Enum.UserInputType.Touch,Input.Position.X)
            end
        end))
        Object:_trackConnection(UserInputService.InputChanged:Connect(function(Input)
            if Input.UserInputType==Enum.UserInputType.MouseMovement or Input.UserInputType==Enum.UserInputType.Touch then
                Object:_moveSliderDrag(Input,Input.UserInputType==Enum.UserInputType.MouseMovement,Input.Position.X)
            end
        end))
        Object:_trackConnection(UserInputService.InputEnded:Connect(function(Input)
            Object:_endSliderDrag(Input,Input.UserInputType==Enum.UserInputType.MouseButton1)
        end))
    
        -- Cleanup
    
        local BaseDestroy = Object._dispose
    
        function Object:_dispose(DestroyRoot: boolean)
            if self:IsDestroyed() then return end
    
            Callback = nil
            EditingValue = false
    
            ValueLabel:ReleaseFocus()
    
            StopDragging()
    
            BaseDestroy(self, DestroyRoot)
        end
    
        -- Initial appearance
    
        if CompactHost then
            Object:_trackConnection(CompactHost:GetAttributeChangedSignal("AstralFlowCompact"):Connect(function()
                if not Object:IsDestroyed() then UpdateLayout() end
            end))
        end
        Object:SetIcon(Config.Icon)
        Object:SetDescription(Config.Description)
    
        UpdateColors()
        UpdateValueVisual()
    
        return Object :: SliderObject
    end
    
    return Slider
end

-- Module: Components/Toggle
__modules["Components/Toggle"] = function()
    
    -- AstralFlow UI | Components/Toggle.lua
    
    local BaseComponent = __require("Components/BaseComponent")
    
    local UI = __require("Utilities/Instance")
    
    local Animation = __require("Utilities/Tween")
    
    local Icons = __require("Utilities/Icons")
    
    local Theme = __require("Core/Theme")
    
    local Toggle = {}
    
    export type Config = BaseComponent.Config & {
        Description: string?,
        Icon: string?,
        Default: boolean?,
        Callback: ((boolean) -> ())?,
    }
    
    export type ToggleObject = BaseComponent.ComponentObject & {
        Description: string?,
        Icon: string?,
    
        GetValue: (ToggleObject) -> boolean,
        SetValue: (ToggleObject, boolean, boolean?) -> boolean,
        Toggle: (ToggleObject, boolean?) -> boolean,
    
        SetName: (ToggleObject, string) -> (),
        SetDescription: (ToggleObject, string?) -> (),
        SetIcon: (ToggleObject, string?) -> (),
        SetCallback: (ToggleObject, ((boolean) -> ())?) -> (),
    }
    
    function Toggle.new(
        Config: Config,
        Parent: Instance,
        Palette: Theme.Palette
    ): ToggleObject
    
        -- Configuration validation
    
        assert(
            type(Config) == "table"
                and type(Config.Name) == "string"
                and #Config.Name > 0,
            "[AstralFlow] Toggle requires a valid name"
        )
    
        assert(
            Config.Description == nil
                or type(Config.Description) == "string",
            "[AstralFlow] Description must be a string"
        )
    
        assert(
            Config.Icon == nil
                or type(Config.Icon) == "string",
            "[AstralFlow] Icon must be a string"
        )
    
        assert(
            Config.Default == nil
                or type(Config.Default) == "boolean",
            "[AstralFlow] Default must be a boolean"
        )
    
        assert(
            Config.Callback == nil
                or type(Config.Callback) == "function",
            "[AstralFlow] Callback must be a function"
        )
    
        assert(
            Config.Enabled == nil
                or type(Config.Enabled) == "boolean",
            "[AstralFlow] Enabled must be a boolean"
        )
    
        assert(
            Config.Visible == nil
                or type(Config.Visible) == "boolean",
            "[AstralFlow] Visible must be a boolean"
        )
    
        -- Root
    
        local Root = UI.Create("TextButton", {
            Name = Config.Name .. "Toggle",
    
            Size = UDim2.new(1, 0, 0, 42),
    
            BackgroundColor3 = Palette.Input,
            BorderSizePixel = 0,
    
            Text = "",
            AutoButtonColor = false,
    
            ClipsDescendants = true,
            Selectable = true,
        }, Parent) :: TextButton
    
        UI.Corner(Root, 7)
    
        local Stroke = UI.Stroke(
            Root,
            Palette.Border,
            1,
            0.2
        )
    
        -- Left icon
    
        local Icon = UI.Create("ImageLabel", {
            Name = "Icon",
    
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 12, 0.5, 0),
            Size = UDim2.fromOffset(18, 18),
    
            BackgroundTransparency = 1,
    
            ImageColor3 = Palette.Accent,
            ScaleType = Enum.ScaleType.Fit,
    
            Visible = false,
            Active = false,
        }, Root) :: ImageLabel
    
        -- Text container
    
        local TextContainer = UI.Create("Frame", {
            Name = "TextContainer",
    
            Position = UDim2.fromOffset(12, 0),
            Size = UDim2.new(1, -78, 1, 0),
    
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
    
            Active = false,
        }, Root) :: Frame
    
        local Title = UI.Create("TextLabel", {
            Name = "Title",
    
            Size = UDim2.fromScale(1, 1),
    
            BackgroundTransparency = 1,
    
            Text = Config.Name,
            TextColor3 = Palette.Text,
            TextSize = 13,
    
            Font = Enum.Font.GothamMedium,
    
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
    
            Active = false,
        }, TextContainer) :: TextLabel
    
        local Description = UI.Create("TextLabel", {
            Name = "Description",
    
            Position = UDim2.fromOffset(0, 29),
            Size = UDim2.new(1, 0, 0, 16),
    
            BackgroundTransparency = 1,
    
            Text = Config.Description or "",
            TextColor3 = Palette.Muted,
            TextSize = 11,
    
            Font = Enum.Font.Gotham,
    
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
    
            Visible = false,
            Active = false,
        }, TextContainer) :: TextLabel
    
        -- Switch track
    
        local Track = UI.Create("Frame", {
            Name = "Track",
    
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -12, 0.5, 0),
            Size = UDim2.fromOffset(42, 24),
    
            BackgroundColor3 = Palette.Border,
            BorderSizePixel = 0,
    
            Active = false,
        }, Root) :: Frame
    
        UI.Corner(Track, 12)
    
        -- Switch knob
    
        local Knob = UI.Create("Frame", {
            Name = "Knob",
    
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0, 12, 0.5, 0),
            Size = UDim2.fromOffset(18, 18),
    
            BackgroundColor3 = Palette.Muted,
            BorderSizePixel = 0,
    
            Active = false,
        }, Track) :: Frame
    
        UI.Corner(Knob, 9)
    
        -- Base component
    
        local Object = BaseComponent.new(
            Config,
            "Toggle",
            Root,
            Palette
        ) :: any
    
        Object.Description = Config.Description
        Object.Icon = Config.Icon
    
        -- Private state
    
        local Value = Config.Default == true
        local Callback = Config.Callback
        local Hovered = false
    
        -- Layout management
    
        local CompactHost = UI.CompactHost(Parent)
        local function UpdateLayout()
            local Compact = CompactHost ~= nil and CompactHost:GetAttribute("AstralFlowCompact") == true
            if Object:IsDestroyed() then return end
    
            local HasDescription =
                Object.Description ~= nil
                and Object.Description ~= ""
    
            local TextOffset = if Icon.Visible
                then 38
                else 12
    
            Root.Size = UDim2.new(
                1, 0, 0,
                if HasDescription then 58 else (if Compact then 48 else 42)
            )
    
            TextContainer.Position =
                UDim2.fromOffset(TextOffset, 0)
    
            TextContainer.Size = UDim2.new(
                1, -TextOffset - 66,
                1, 0
            )
    
            Title.Position = if HasDescription
                then UDim2.fromOffset(0, 10)
                else UDim2.fromOffset(0, 0)
    
            Title.Size = if HasDescription
                then UDim2.new(1, 0, 0, 18)
                else UDim2.fromScale(1, 1)
    
            Description.Visible = HasDescription
        end
    
        -- Animation helper
    
        local function Apply(
            Target: Instance,
            Properties: Animation.Properties,
            Animated: boolean
        )
            if Animated then
                Animation.Play(
                    Target,
                    Properties,
                    "Fast"
                )
            else
                Animation.Cancel(Target)
    
                for Property, PropertyValue in pairs(Properties) do
                    (Target :: any)[Property] = PropertyValue
                end
            end
        end
    
        -- Row appearance
    
        local function UpdateRow(Animated: boolean)
            if Object:IsDestroyed() then return end
    
            local Colors = Object:GetPalette()
            local Enabled = Object:IsEnabled()
    
            Apply(Root, {
                BackgroundColor3 = if Enabled and Hovered
                    then Colors.Hover
                    else Colors.Input,
            }, Animated)
    
            Apply(Stroke, {
                Color = if Enabled and Hovered
                    then Colors.Accent:Lerp(Colors.Border, 0.45)
                    else Colors.Border,
            }, Animated)
    
            Apply(Title, {
                TextColor3 = if Enabled
                    then Colors.Text
                    else Colors.Muted,
            }, Animated)
    
            Apply(Description, {
                TextColor3 = Colors.Muted,
    
                TextTransparency = if Enabled
                    then 0
                    else 0.35,
            }, Animated)
    
            Apply(Icon, {
                ImageColor3 = if Enabled
                    then Colors.Accent
                    else Colors.Muted,
            }, Animated)
        end
    
        -- Switch appearance
    
        local function UpdateSwitch(Animated: boolean)
            if Object:IsDestroyed() then return end
    
            local Colors = Object:GetPalette()
            local Enabled = Object:IsEnabled()
    
            local TrackColor = if Value
                then Colors.Accent
                else Colors.Border
    
            if not Enabled then
                TrackColor = TrackColor:Lerp(
                    Colors.Input,
                    0.55
                )
            end
    
            local KnobColor = if Value
                then Colors.AccentText
                else Colors.Muted
    
            if not Enabled then
                KnobColor = KnobColor:Lerp(
                    Colors.Input,
                    0.35
                )
            end
    
            Apply(Track, {
                BackgroundColor3 = TrackColor,
            }, Animated)
    
            Apply(Knob, {
                Position = UDim2.new(
                    0,
                    if Value then 30 else 12,
                    0.5,
                    0
                ),
    
                BackgroundColor3 = KnobColor,
            }, Animated)
        end
    
        -- Value management
    
        function Object:GetValue(): boolean
            return Value
        end
    
        function Object:SetValue(
            NewValue: boolean,
            Silent: boolean?
        ): boolean
    
            if self:IsDestroyed() then
                return false
            end
    
            assert(
                type(NewValue) == "boolean",
                "[AstralFlow] Toggle value must be a boolean"
            )
    
            assert(
                Silent == nil or type(Silent) == "boolean",
                "[AstralFlow] Silent must be a boolean"
            )
    
            if Value == NewValue then
                return false
            end
    
            Value = NewValue
    
            UpdateSwitch(true)
    
            if not Silent then
                self:_invokeCallback(
                    Callback,
                    Value
                )
            end
    
            return true
        end
    
        function Object:Toggle(
            Silent: boolean?
        ): boolean
    
            return self:SetValue(
                not Value,
                Silent
            )
        end
    
        -- Dynamic text and icon methods
    
        function Object:SetName(Name: string)
            if self:IsDestroyed() then return end
    
            assert(
                type(Name) == "string" and #Name > 0,
                "[AstralFlow] Invalid toggle name"
            )
    
            self.Name = Name
    
            Root.Name = Name .. "Toggle"
            Title.Text = Name
        end
    
        function Object:SetDescription(
            NewDescription: string?
        )
            if self:IsDestroyed() then return end
    
            assert(
                NewDescription == nil
                    or type(NewDescription) == "string",
                "[AstralFlow] Description must be a string"
            )
    
            self.Description = NewDescription
    
            Description.Text = NewDescription or ""
    
            UpdateLayout()
        end
    
        function Object:SetIcon(NewIcon: string?)
            if self:IsDestroyed() then return end
    
            assert(
                NewIcon == nil or type(NewIcon) == "string",
                "[AstralFlow] Icon must be a string"
            )
    
            self.Icon = NewIcon
    
            local Data = Icons.Get(NewIcon)
    
            Icon.Image = if Data
                then Data.Image
                else ""
    
            Icon.ImageRectSize = if Data
                then Data.ImageRectSize
                else Vector2.zero
    
            Icon.ImageRectOffset = if Data
                then Data.ImageRectOffset
                else Vector2.zero
    
            Icon.Visible = Data ~= nil
    
            UpdateLayout()
        end
    
        function Object:SetCallback(
            NewCallback: ((boolean) -> ())?
        )
            if self:IsDestroyed() then return end
    
            assert(
                NewCallback == nil
                    or type(NewCallback) == "function",
                "[AstralFlow] Callback must be a function"
            )
    
            Callback = NewCallback
        end
    
        -- Theme integration
        -- Direct updates prevent the issue found in Stage 8.2.
    
        Object:_setThemeHandler(function()
            UpdateRow(false)
            UpdateSwitch(false)
        end)
    
        -- Enabled state integration
    
        Object:_setEnabledHandler(function(Enabled: boolean)
            Root.Interactable = Enabled
            Root.Selectable = Enabled
    
            if not Enabled then
                Hovered = false
            end
    
            UpdateRow(false)
            UpdateSwitch(false)
        end)
    
        -- Hover feedback
    
        Object:_trackConnection(
            Root.MouseEnter:Connect(function()
                if not Object:IsEnabled() then return end
    
                Hovered = true
    
                UpdateRow(true)
            end)
        )
    
        Object:_trackConnection(
            Root.MouseLeave:Connect(function()
                Hovered = false
    
                UpdateRow(true)
            end)
        )
    
        -- User interaction
    
        Object:_trackConnection(
            Root.Activated:Connect(function()
                if not Object:IsEnabled() then return end
    
                Object:Toggle()
            end)
        )
    
        -- Release callback on destruction
    
        local BaseDestroy = Object._dispose
    
        function Object:_dispose(DestroyRoot: boolean)
            Callback = nil
    
            BaseDestroy(self, DestroyRoot)
        end
    
        -- Initial appearance
    
        if CompactHost then
            Object:_trackConnection(CompactHost:GetAttributeChangedSignal("AstralFlowCompact"):Connect(function()
                if not Object:IsDestroyed() then UpdateLayout() end
            end))
        end
        Object:SetIcon(Config.Icon)
        Object:SetDescription(Config.Description)
    
        UpdateRow(false)
        UpdateSwitch(false)
    
        return Object :: ToggleObject
    end
    
    return Toggle
end

-- Module: Core/ColorPickerValue
__modules["Core/ColorPickerValue"] = function()
    
    -- AstralFlow UI | ColorPicker data model
    local ColorPickerValue = {}
    ColorPickerValue.__index = ColorPickerValue
    
    export type Callback = (Color3) -> ()
    export type Config = {
    	Name: string,
    	Description: string?,
    	Icon: string?,
    	Default: Color3?,
    	Visible: boolean?,
    	Enabled: boolean?,
    	Callback: Callback?,
    }
    export type Model = typeof(setmetatable({} :: {
    	_value: Color3,
    	_default: Color3,
    	_hue: number,
    	_saturation: number,
    	_brightness: number,
    	_callback: Callback?,
    	_destroyed: boolean,
    }, ColorPickerValue))
    
    local function InRange(Value: any, Max: number): boolean
    	return type(Value) == "number" and Value >= 0 and Value <= Max
    end
    
    local function ValidateSilent(Silent: boolean?)
    	assert(Silent == nil or type(Silent) == "boolean", "[AstralFlow] Silent must be a boolean")
    end
    
    function ColorPickerValue.ValidateColor(Value: any): Color3
    	assert(typeof(Value) == "Color3", "[AstralFlow] ColorPicker requires a Color3")
    	assert(InRange(Value.R, 1) and InRange(Value.G, 1) and InRange(Value.B, 1),
    		"[AstralFlow] Color3 channels must be finite and within 0–1")
    	return Value :: Color3
    end
    
    function ColorPickerValue.ValidateConfig(Config: Config)
    	assert(type(Config) == "table" and type(Config.Name) == "string" and #Config.Name > 0,
    		"[AstralFlow] ColorPicker requires a valid name")
    	assert(Config.Description == nil or type(Config.Description) == "string", "[AstralFlow] Invalid Description")
    	assert(Config.Icon == nil or type(Config.Icon) == "string", "[AstralFlow] Invalid Icon")
    	assert(Config.Enabled == nil or type(Config.Enabled) == "boolean", "[AstralFlow] Invalid Enabled")
    	assert(Config.Visible == nil or type(Config.Visible) == "boolean", "[AstralFlow] Invalid Visible")
    	assert(Config.Callback == nil or type(Config.Callback) == "function", "[AstralFlow] Invalid Callback")
    	if Config.Default ~= nil then ColorPickerValue.ValidateColor(Config.Default) end
    end
    
    function ColorPickerValue.new(Config: Config): Model
    	ColorPickerValue.ValidateConfig(Config)
    	local Default = Config.Default or Color3.new(1, 1, 1)
    	local H, S, V = Default:ToHSV()
    	return setmetatable({
    		_value = Default, _default = Default, _hue = H, _saturation = S,
    		_brightness = V, _callback = Config.Callback, _destroyed = false,
    	}, ColorPickerValue)
    end
    
    function ColorPickerValue.GetValue(self: Model): Color3
    	return self._value
    end
    
    function ColorPickerValue.GetDefault(self: Model): Color3
    	return self._default
    end
    
    -- HSV coordinates retain hue at gray and hue/saturation at black so a
    -- subsequent drag can restore saturation or brightness without losing intent.
    local function Commit(self: Model, Color: Color3, H: number, S: number, V: number, Silent: boolean?): boolean
    	local Changed = self._value ~= Color
    	self._value = Color
    	self._hue, self._saturation, self._brightness = H, S, V
    	if Changed and not Silent and self._callback then
    		local Ok, Problem = pcall(self._callback, Color)
    		if not Ok then warn("[AstralFlow] ColorPicker Callback failed: " .. tostring(Problem)) end
    	end
    	return Changed
    end
    
    function ColorPickerValue.SetValue(self: Model, Value: Color3, Silent: boolean?): boolean
    	if self._destroyed then return false end
    	ValidateSilent(Silent)
    	local Color = ColorPickerValue.ValidateColor(Value)
    	if Color == self._value then return false end
    	local H, S, V = Color:ToHSV()
    	if S == 0 then H = self._hue end
    	if V == 0 then H, S = self._hue, self._saturation end
    	return Commit(self, Color, H, S, V, Silent)
    end
    
    function ColorPickerValue.Reset(self: Model, Silent: boolean?): boolean
    	if self._destroyed then return false end
    	ValidateSilent(Silent)
    	local H, S, V = self._default:ToHSV()
    	return Commit(self, self._default, H, S, V, Silent)
    end
    
    function ColorPickerValue.GetRGB(self: Model): (number, number, number)
    	local C = self._value
    	return math.round(C.R * 255), math.round(C.G * 255), math.round(C.B * 255)
    end
    
    function ColorPickerValue.SetRGB(self: Model, R: number, G: number, B: number, Silent: boolean?): boolean
    	if self._destroyed then return false end
    	assert(InRange(R, 255) and InRange(G, 255) and InRange(B, 255)
    		and R % 1 == 0 and G % 1 == 0 and B % 1 == 0,
    		"[AstralFlow] RGB channels must be integers within 0–255")
    	return self:SetValue(Color3.fromRGB(R, G, B), Silent)
    end
    
    function ColorPickerValue.GetHSV(self: Model): (number, number, number)
    	return self._hue, self._saturation, self._brightness
    end
    
    function ColorPickerValue.SetHSV(self: Model, H: number, S: number, V: number, Silent: boolean?): boolean
    	if self._destroyed then return false end
    	ValidateSilent(Silent)
    	assert(InRange(H, 1) and InRange(S, 1) and InRange(V, 1),
    		"[AstralFlow] HSV channels must be finite and within 0–1")
    	return Commit(self, Color3.fromHSV(H, S, V), H, S, V, Silent)
    end
    
    function ColorPickerValue.GetHex(self: Model): string
    	local R, G, B = self:GetRGB()
    	return string.format("#%02X%02X%02X", R, G, B)
    end
    
    function ColorPickerValue.SetHex(self: Model, Hex: string, Silent: boolean?): boolean
    	if self._destroyed then return false end
    	assert(type(Hex) == "string", "[AstralFlow] HEX must be a string")
    	local Digits = string.match(Hex, "^#?(%x%x%x%x%x%x)$")
    	assert(Digits, "[AstralFlow] HEX must contain exactly six hexadecimal digits")
    	return self:SetRGB(
    		tonumber(string.sub(Digits, 1, 2), 16) :: number,
    		tonumber(string.sub(Digits, 3, 4), 16) :: number,
    		tonumber(string.sub(Digits, 5, 6), 16) :: number,
    		Silent
    	)
    end
    
    function ColorPickerValue.SetCallback(self: Model, Handler: Callback?)
    	if self._destroyed then return end
    	assert(Handler == nil or type(Handler) == "function", "[AstralFlow] Invalid Callback")
    	self._callback = Handler
    end
    
    function ColorPickerValue.Destroy(self: Model)
    	if self._destroyed then return end
    	self._destroyed = true
    	self._callback = nil
    end
    
    return ColorPickerValue
end

-- Module: Core/ComponentFactory
__modules["Core/ComponentFactory"] = function()
    
    -- AstralFlow UI | Core/ComponentFactory.lua
    -- Shared component factories for Tab and Section. The host owns its registry,
    -- layout order and lifetime; only the destination parent differs.
    
    local Theme = __require("Core/Theme")
    local BaseComponent = __require("Components/BaseComponent")
    local Button = __require("Components/Button")
    local Toggle = __require("Components/Toggle")
    local Slider = __require("Components/Slider")
    local Input = __require("Components/Input")
    local Dropdown = __require("Components/Dropdown")
    local Label = __require("Components/Label")
    local Paragraph = __require("Components/Paragraph")
    local Divider = __require("Components/Divider")
    local Keybind = __require("Components/Keybind")
    local ColorPicker = __require("Components/ColorPicker")
    local ProgressBar = __require("Components/ProgressBar")
    
    local Factory = {}
    
    export type ComponentObject = BaseComponent.ComponentObject
    
    -- Structural contract. Neither Tab nor Section is imported here.
    export type Host = {
        _componentParent: Instance,
        _componentOwnerKind: string,
        _palette: Theme.Palette,
        _isComponentHostDestroyed: (any) -> boolean,
        _registerComponent: (any, ComponentObject) -> ComponentObject,
    }
    
    local function RequireLive(Owner: Host, Kind: string)
        assert(not Owner:_isComponentHostDestroyed(),
            "[AstralFlow] Cannot create a " .. Kind .. " in a destroyed " .. Owner._componentOwnerKind)
    end
    
    export type ButtonConfig = Button.Config
    export type ButtonObject = Button.ButtonObject
    export type ToggleConfig = Toggle.Config
    export type ToggleObject = Toggle.ToggleObject
    export type SliderConfig = Slider.Config
    export type SliderObject = Slider.SliderObject
    export type InputConfig = Input.Config
    export type InputObject = Input.InputObject
    export type DropdownConfig = Dropdown.Config
    export type DropdownObject = Dropdown.DropdownObject
    export type LabelConfig = Label.Config
    export type LabelObject = Label.LabelObject
    export type ParagraphConfig = Paragraph.Config
    export type ParagraphObject = Paragraph.ParagraphObject
    export type DividerConfig = Divider.Config
    export type DividerObject = Divider.DividerObject
    export type KeybindConfig = Keybind.Config
    export type KeybindObject = Keybind.KeybindObject
    export type ColorPickerConfig = ColorPicker.Config
    export type ColorPickerObject = ColorPicker.ColorPickerObject
    export type ProgressBarConfig = ProgressBar.Config
    export type ProgressBarObject = ProgressBar.ProgressBarObject
    
    function Factory.CreateButton(Owner: Host, Config: ButtonConfig): ButtonObject
        RequireLive(Owner, "button")
        local Object = Button.new(Config, Owner._componentParent, Owner._palette)
        Owner:_registerComponent(Object)
        return Object
    end
    
    function Factory.CreateToggle(Owner: Host, Config: ToggleConfig): ToggleObject
        RequireLive(Owner, "toggle")
        local Object = Toggle.new(Config, Owner._componentParent, Owner._palette)
        Owner:_registerComponent(Object)
        return Object
    end
    
    function Factory.CreateSlider(Owner: Host, Config: SliderConfig): SliderObject
        RequireLive(Owner, "slider")
        local Object = Slider.new(Config, Owner._componentParent, Owner._palette)
        Owner:_registerComponent(Object)
        return Object
    end
    
    function Factory.CreateInput(Owner: Host, Config: InputConfig): InputObject
        RequireLive(Owner, "input")
        local Object = Input.new(Config, Owner._componentParent, Owner._palette)
        Owner:_registerComponent(Object)
        return Object
    end
    
    function Factory.CreateDropdown(Owner: Host, Config: DropdownConfig): DropdownObject
        RequireLive(Owner, "Dropdown")
        local Object = Dropdown.new(Config, Owner._componentParent, Owner._palette)
        Owner:_registerComponent(Object)
        return Object
    end
    
    function Factory.CreateLabel(Owner: Host, Config: LabelConfig): LabelObject
        RequireLive(Owner, "Label")
        local Object = Label.new(Config, Owner._componentParent, Owner._palette)
        Owner:_registerComponent(Object)
        return Object
    end
    
    function Factory.CreateParagraph(Owner: Host, Config: ParagraphConfig): ParagraphObject
        RequireLive(Owner, "Paragraph")
        local Object = Paragraph.new(Config, Owner._componentParent, Owner._palette)
        Owner:_registerComponent(Object)
        return Object
    end
    
    function Factory.CreateDivider(Owner: Host, Config: DividerConfig?): DividerObject
        RequireLive(Owner, "Divider")
        local Object = Divider.new(Config, Owner._componentParent, Owner._palette)
        Owner:_registerComponent(Object)
        return Object
    end
    
    function Factory.CreateKeybind(Owner: Host, Config: KeybindConfig): KeybindObject
        RequireLive(Owner, "keybind")
        local Object = Keybind.new(Config, Owner._componentParent, Owner._palette)
        Owner:_registerComponent(Object)
        return Object
    end
    
    function Factory.CreateColorPicker(Owner: Host, Config: ColorPickerConfig): ColorPickerObject
        RequireLive(Owner, "ColorPicker")
        local Object = ColorPicker.new(Config, Owner._componentParent, Owner._palette)
        Owner:_registerComponent(Object)
        return Object
    end
    
    function Factory.CreateProgressBar(Owner: Host, Config: ProgressBarConfig): ProgressBarObject
        RequireLive(Owner, "ProgressBar")
        local Object = ProgressBar.new(Config, Owner._componentParent, Owner._palette)
        Owner:_registerComponent(Object)
        return Object
    end
    
    return Factory
end

-- Module: Core/FloatingToggle
__modules["Core/FloatingToggle"] = function()
    
    -- AstralFlow UI | Core/FloatingToggle.lua
    -- Per-window floating toggle, exclusive pointer ownership and safe geometry.
    
    local UserInputService = game:GetService("UserInputService")
    
    local UI = __require("Utilities/Instance")
    local Icons = __require("Utilities/Icons")
    local Theme = __require("Core/Theme")
    local InteractionManager = __require("Core/InteractionManager")
    local LayoutManager = __require("Core/FloatingToggleManager")
    
    local FloatingToggle = {}
    FloatingToggle.__index = FloatingToggle
    
    export type Options = {
        Enabled: boolean?,
        Text: string?,
        Icon: string?,
        Draggable: boolean?,
    }
    
    export type Config = boolean | Options
    export type Settings = {
        Enabled: boolean,
        Text: string,
        Icon: string,
        Draggable: boolean,
    }
    
    export type FloatingToggleObject = typeof(setmetatable({} :: {
        Root: TextButton,
        _label: TextLabel,
        _hitbox: TextButton,
        _icon: ImageLabel,
        _badge: Frame,
        _stroke: UIStroke,
        _settings: Settings,
        _palette: Theme.Palette,
        _destroyed: boolean,
        _onDestroyed: (() -> ())?,
        _host: ScreenGui,
        _connections: {RBXScriptConnection},
        _onToggle: () -> (),
        _canToggle: () -> boolean,
        _preferredPosition: Vector2?,
        _autoPosition: Vector2?,
        _lastViewport: Vector2?,
        _gestureStart: Vector2?,
        _gestureOrigin: Vector2?,
        _dragged: boolean,
        _inputOffset: Vector2?,
    }, FloatingToggle))
    
    local DEFAULT_ICON = "layout-grid"
    local DEFAULT_TEXT = "AstralFlow UI"
    local WIDTH, HEIGHT, MARGIN, THRESHOLD = 132, 44, 12, 8
    
    -- InputObject.Position and GuiBase2d.AbsolutePosition share the GUI inset
    -- coordinate space. Do not mix them with GetMouseLocation's raw screen space.
    local function Point(Input: InputObject): Vector2
        return Vector2.new(Input.Position.X, Input.Position.Y)
    end
    
    local function NonBlank(Value: any): boolean
        return type(Value) == "string" and string.find(Value, "%S") ~= nil
    end
    
    -- Resolve before creating any GUI or mutating window/keybind registries.
    -- nil inherits the current touch capability; an explicit options table opts in.
    function FloatingToggle.ResolveConfig(
        Config: Config?,
        TouchEnabled: boolean,
        WindowTitle: string?,
        WindowIcon: string?
    ): Settings
        assert(Config == nil or type(Config) == "boolean" or type(Config) == "table",
            "[AstralFlow] FloatingToggle requires a boolean or options table")
        local Options: Options = if type(Config) == "table" then Config else {}
        assert(Options.Enabled == nil or type(Options.Enabled) == "boolean",
            "[AstralFlow] FloatingToggle Enabled must be a boolean")
        assert(Options.Draggable == nil or type(Options.Draggable) == "boolean",
            "[AstralFlow] FloatingToggle Draggable must be a boolean")
        assert(Options.Text == nil or NonBlank(Options.Text),
            "[AstralFlow] FloatingToggle Text must be a non-blank string")
        assert(Options.Icon == nil or type(Options.Icon) == "string",
            "[AstralFlow] FloatingToggle Icon must be a string")
    
        local Enabled = if Config == nil then TouchEnabled
            elseif type(Config) == "boolean" then Config
            else Options.Enabled ~= false
        local Text = Options.Text or (if NonBlank(WindowTitle) then WindowTitle :: string else DEFAULT_TEXT)
        local Icon = Options.Icon or WindowIcon or DEFAULT_ICON
        if not Icons.Get(Icon) then Icon = DEFAULT_ICON end
        return {
            Enabled = Enabled,
            Text = Text,
            Icon = Icon,
            Draggable = Options.Draggable ~= false,
        }
    end
    
    function FloatingToggle.new(Parent: ScreenGui, Settings: Settings, Palette: Theme.Palette,
        OnToggle: () -> (), CanToggle: () -> boolean, PreferredPosition: Vector2?): FloatingToggleObject
        local Root = UI.Create("TextButton", {
            Name = "FloatingToggle",
            AnchorPoint = Vector2.new(1, .5),
            Position = UDim2.new(1, -12, .5, 0),
            Size = UDim2.fromOffset(132, 44),
            BackgroundColor3 = Palette.Surface,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Text = "",
            Active = true,
            Interactable = true,
            Selectable = false,
            ZIndex = 30,
            ClipsDescendants = true,
        }, Parent) :: TextButton
        UI.Corner(Root, 22)
        local Stroke = UI.Stroke(Root, Palette.Accent, 1, .2)
    
        local Badge = UI.Create("Frame", {
            Name = "IconBadge",
            AnchorPoint = Vector2.new(0, .5),
            Position = UDim2.new(0, 8, .5, 0),
            Size = UDim2.fromOffset(28, 28),
            BorderSizePixel = 0,
            Active = false,
            ZIndex = 31,
        }, Root) :: Frame
        UI.Corner(Badge, 14)
    
        local Data = Icons.Get(Settings.Icon)
        local Icon = UI.Create("ImageLabel", {
            Name = "Icon",
            AnchorPoint = Vector2.new(.5, .5),
            Position = UDim2.fromScale(.5, .5),
            Size = UDim2.fromOffset(17, 17),
            BackgroundTransparency = 1,
            Image = if Data then Data.Image else "",
            ImageRectSize = if Data then Data.ImageRectSize else Vector2.zero,
            ImageRectOffset = if Data then Data.ImageRectOffset else Vector2.zero,
            Visible = Data ~= nil,
            ScaleType = Enum.ScaleType.Fit,
            Active = false,
            ZIndex = 32,
        }, Badge) :: ImageLabel
    
        local Label = UI.Create("TextLabel", {
            Name = "Label",
            Position = UDim2.fromOffset(44, 0),
            Size = UDim2.new(1, -52, 1, 0),
            BackgroundTransparency = 1,
            Text = Settings.Text,
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Active = false,
            ZIndex = 31,
        }, Root) :: TextLabel
    
        -- Put a dedicated transparent target above every decorative child.
        -- Input arrives on the same GuiButton regardless of which part was pressed.
        local Hitbox = UI.Create("TextButton", {
            Name = "Hitbox",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            Active = true,
            Interactable = true,
            Selectable = false,
            ZIndex = 33,
        }, Root) :: TextButton
    
        local Self = setmetatable({
            Root = Root,
            _label = Label,
            _hitbox = Hitbox,
            _icon = Icon,
            _badge = Badge,
            _stroke = Stroke,
            _settings = table.clone(Settings),
            _palette = Palette,
            _destroyed = false,
            _onDestroyed = nil :: (() -> ())?,
            _host = Parent,
            _connections = {} :: {RBXScriptConnection},
            _onToggle = OnToggle,
            _canToggle = CanToggle,
            _preferredPosition = PreferredPosition,
            _autoPosition = nil :: Vector2?,
            _lastViewport = nil :: Vector2?,
            _gestureStart = nil :: Vector2?,
            _gestureOrigin = nil :: Vector2?,
            _dragged = false,
            _inputOffset = nil :: Vector2?,
        }, FloatingToggle)
        Self:SetPalette(Palette)
        LayoutManager.Register(Self)
        Self:_bindInput()
        return Self
    end
    
    -- Use the actual ScreenGui coordinate space when available.
    function FloatingToggle:_viewport(): Vector2
        local Size = self._host.AbsoluteSize
        if Size.X > 0 and Size.Y > 0 then return Size end
        local Camera = workspace.CurrentCamera
        if Camera and Camera.ViewportSize.X > 0 and Camera.ViewportSize.Y > 0 then
            return Camera.ViewportSize
        end
        return Vector2.new(1280, 720)
    end
    
    local function Geometry(Viewport: Vector2): (Vector2, Vector2)
        local Margin = Vector2.new(
            math.min(MARGIN, math.max(0, (Viewport.X - 1) / 2)),
            math.min(MARGIN, math.max(0, (Viewport.Y - 1) / 2)))
        return Vector2.new(
            math.min(WIDTH, math.max(1, Viewport.X - 2 * Margin.X)),
            math.min(HEIGHT, math.max(1, Viewport.Y - 2 * Margin.Y))), Margin
    end
    
    local function ClampPosition(P: Vector2, V: Vector2, Size: Vector2, Margin: Vector2): Vector2
        return Vector2.new(
            math.clamp(P.X, Margin.X, math.max(Margin.X, V.X - Size.X - Margin.X)),
            math.clamp(P.Y, Margin.Y, math.max(Margin.Y, V.Y - Size.Y - Margin.Y)))
    end
    
    function FloatingToggle:_position(): Vector2
        local V = self:_viewport()
        local Size, Margin = Geometry(V)
        local P = self._preferredPosition or self._autoPosition
        if not P then return Vector2.new(V.X - Size.X - Margin.X, (V.Y - Size.Y) / 2) end
        return ClampPosition(P, V, Size, Margin)
    end
    
    function FloatingToggle:_layoutInfo(): LayoutManager.LayoutInfo
        local V = self:_viewport()
        local Size, Margin = Geometry(V)
        local Origin = self._host.AbsolutePosition
        local Preferred = self._preferredPosition
        return {
            Visible = not self._destroyed and self.Root.Parent == self._host
                and self._host.Parent ~= nil and self._host.Enabled and self.Root.Visible,
            Origin = Origin,
            Size = Size,
            Min = Origin + Margin,
            Max = Origin + Vector2.new(math.max(Margin.X, V.X - Size.X - Margin.X),
                math.max(Margin.Y, V.Y - Size.Y - Margin.Y)),
            Default = Origin + Vector2.new(V.X - Size.X - Margin.X, (V.Y - Size.Y) / 2),
            Preferred = if Preferred then Origin + ClampPosition(Preferred, V, Size, Margin) else nil,
        }
    end
    
    function FloatingToggle:_applyLayout(Auto: Vector2?)
        if self._destroyed then return end
        local V = self:_viewport()
        -- An automatic restack or viewport resize must not turn an ongoing press
        -- into a stale tap. Manual drag updates themselves do not cancel the lease.
        if (self._lastViewport and self._lastViewport ~= V)
            or (not self._preferredPosition and self._autoPosition ~= Auto) then
            self:_cancelGesture()
        end
        self._autoPosition = Auto
        self._lastViewport = V
        local Size, Margin = Geometry(V)
        self.Root.Size = UDim2.fromOffset(Size.X, Size.Y)
        if not self._preferredPosition and not self._autoPosition then
            self.Root.AnchorPoint = Vector2.new(1, .5)
            self.Root.Position = UDim2.new(1, -Margin.X, .5, 0)
        else
            local P = self:_position()
            self.Root.AnchorPoint = Vector2.zero
            self.Root.Position = UDim2.fromOffset(P.X, P.Y)
        end
    end
    
    function FloatingToggle:_refitViewport()
        if not self._destroyed then LayoutManager.Reflow() end
    end
    
    function FloatingToggle:_eligible(): boolean
        return not self._destroyed and self.Root.Parent == self._host
            and self._host.Parent ~= nil and self._host.Enabled and self.Root.Visible
            and self.Root.Interactable and self._hitbox.Interactable and self._canToggle()
    end
    
    function FloatingToggle:_contains(P: Vector2): boolean
        local Origin = self:_position()
        local Size = Geometry(self:_viewport())
        return P.X >= Origin.X and P.Y >= Origin.Y
            and P.X <= Origin.X + Size.X and P.Y <= Origin.Y + Size.Y
    end
    
    function FloatingToggle:_cancelGesture()
        InteractionManager.Release(self)
        self._gestureStart = nil
        self._gestureOrigin = nil
        self._dragged = false
        self._inputOffset = nil
    end
    
    function FloatingToggle:_beginGesture(Pointer: any, Touch: boolean, Position: Vector2): boolean
        if not self:_eligible() then return false end
        self:_refitViewport()
        if not self:_contains(Position) then return false end
        if not InteractionManager.Claim(self, Pointer, Touch,
            function() self:_cancelGesture() end,
            function() return self:_eligible() end,
            function(Input) self:_endGesture(Input, false, self:_inputPoint(Input)) end) then return false end
        self._gestureStart = Position
        self._gestureOrigin = self:_position()
        self._dragged = false
        return true
    end
    
    function FloatingToggle:_updateGesture(Position: Vector2)
        local Start, Origin = self._gestureStart, self._gestureOrigin
        if not Start or not Origin then return end
        local Delta = Position - Start
        if Delta.Magnitude >= THRESHOLD then self._dragged = true end
        if self._dragged and self._settings.Draggable then
            self._preferredPosition = Origin + Delta
            -- Store the clamped user-selected position, not off-screen overshoot.
            self._preferredPosition = self:_position()
            self:_refitViewport()
        end
    end
    
    function FloatingToggle:_moveGesture(Pointer: any, MouseMovement: boolean, Position: Vector2): boolean
        if not InteractionManager.MatchesMove(self, Pointer, MouseMovement) then return false end
        self:_updateGesture(Position)
        return true
    end
    
    function FloatingToggle:_endGesture(Pointer: any, MouseRelease: boolean, Position: Vector2): boolean
        if not InteractionManager.MatchesEnd(self, Pointer, MouseRelease) then return false end
        if not self:_eligible() then self:_cancelGesture(); return false end
        self:_updateGesture(Position)
        local Tap = self._gestureStart ~= nil and not self._dragged and self:_contains(Position)
        self:_cancelGesture()
        if Tap then self._onToggle() end
        return true
    end
    
    function FloatingToggle:_isGesturing(): boolean
        return InteractionManager.IsOwner(self)
    end
    
    -- Freeze the translation between the rendered hitbox and the model's local
    -- geometry at press time. This keeps drag deltas stable even when a GUI layout
    -- update lags a frame, and handles safe-area/inset changes between gestures.
    function FloatingToggle:_inputPoint(Input: InputObject): Vector2
        local Offset = self._inputOffset or (self:_position() - self.Root.AbsolutePosition)
        return Point(Input) + Offset
    end
    
    function FloatingToggle:_beginInput(Input: InputObject): boolean
        local Kind = Input.UserInputType
        if Kind ~= Enum.UserInputType.MouseButton1 and Kind ~= Enum.UserInputType.Touch then return false end
        if not self:_eligible() or self:_isGesturing() then return false end
        self:_refitViewport()
        local Offset = self:_position() - self.Root.AbsolutePosition
        if not self:_beginGesture(Input, Kind == Enum.UserInputType.Touch, Point(Input) + Offset) then
            return false
        end
        self._inputOffset = Offset
        return true
    end
    
    function FloatingToggle:_moveInput(Input: InputObject): boolean
        local Kind = Input.UserInputType
        if not self:_isGesturing() or (Kind ~= Enum.UserInputType.MouseMovement and Kind ~= Enum.UserInputType.Touch) then
            return false
        end
        return self:_moveGesture(Input, Kind == Enum.UserInputType.MouseMovement, self:_inputPoint(Input))
    end
    
    function FloatingToggle:_endInput(Input: InputObject): boolean
        local Kind = Input.UserInputType
        if not self:_isGesturing() or (Kind ~= Enum.UserInputType.MouseButton1 and Kind ~= Enum.UserInputType.Touch) then
            return false
        end
        local MouseRelease = Kind == Enum.UserInputType.MouseButton1
        if Input.UserInputState == Enum.UserInputState.Cancel then
            if InteractionManager.MatchesEnd(self, Input, MouseRelease) then
                self:_cancelGesture()
                return true
            end
            return false
        end
        return self:_endGesture(Input, MouseRelease, self:_inputPoint(Input))
    end
    
    function FloatingToggle:_bindInput()
        local function Connect(Signal: RBXScriptSignal, Callback: (...any) -> ())
            table.insert(self._connections, Signal:Connect(Callback))
        end
        Connect(self._hitbox.InputBegan, function(Input: InputObject) self:_beginInput(Input) end)
        Connect(UserInputService.InputChanged, function(Input: InputObject) self:_moveInput(Input) end)
        Connect(UserInputService.InputEnded, function(Input: InputObject) self:_endInput(Input) end)
        Connect(self._host:GetPropertyChangedSignal("AbsoluteSize"), function() self:_refitViewport() end)
        Connect(self._host:GetPropertyChangedSignal("AbsolutePosition"), function()
            self:_cancelGesture()
            self:_refitViewport()
        end)
        Connect(self._host:GetPropertyChangedSignal("Enabled"), function()
            if not self:_eligible() then self:_cancelGesture() end
            self:_refitViewport()
        end)
        Connect(self.Root:GetPropertyChangedSignal("Visible"), function()
            if not self:_eligible() then self:_cancelGesture() end
            self:_refitViewport()
        end)
        Connect(self.Root.AncestryChanged, function()
            if not self:_eligible() then self:_cancelGesture() end
            self:_refitViewport()
        end)
        Connect(self.Root.Destroying, function() self:_dispose(false) end)
    end
    
    -- Window validates and resolves the public API before calling these methods.
    function FloatingToggle:_setText(Text: string)
        if self._destroyed then return end
        self._settings.Text = Text
        self._label.Text = Text
    end
    
    function FloatingToggle:_setIcon(Name: string)
        if self._destroyed then return end
        local Data = Icons.Get(Name)
        self._settings.Icon = Name
        self._icon.Image = if Data then Data.Image else ""
        self._icon.ImageRectSize = if Data then Data.ImageRectSize else Vector2.zero
        self._icon.ImageRectOffset = if Data then Data.ImageRectOffset else Vector2.zero
        self._icon.Visible = Data ~= nil
    end
    
    function FloatingToggle:_setDraggable(Enabled: boolean)
        if self._destroyed then return end
        self:_cancelGesture()
        self._settings.Draggable = Enabled
    end
    
    function FloatingToggle:_setPreferredPosition(Position: Vector2?): boolean
        if self._destroyed or self._preferredPosition == Position then return false end
        self:_cancelGesture()
        self._preferredPosition = Position
        self:_refitViewport()
        return true
    end
    
    function FloatingToggle:SetPalette(Palette: Theme.Palette)
        if self._destroyed then return end
        self._palette = Palette
        self.Root.BackgroundColor3 = Palette.Surface
        self._badge.BackgroundColor3 = Palette.Surface:Lerp(Palette.Accent, .22)
        self._stroke.Color = Palette.Accent
        self._icon.ImageColor3 = Palette.Accent
        self._label.TextColor3 = Palette.Text
    end
    
    function FloatingToggle:IsDestroyed(): boolean
        return self._destroyed
    end
    
    function FloatingToggle:_dispose(DestroyRoot: boolean)
        if self._destroyed then return end
        self._destroyed = true
        self:_cancelGesture()
        for _, Connection in self._connections do Connection:Disconnect() end
        table.clear(self._connections)
        LayoutManager.Unregister(self)
        local OnDestroyed = self._onDestroyed
        self._onDestroyed = nil
        if OnDestroyed then OnDestroyed() end
        if DestroyRoot then self.Root:Destroy() end
    end
    
    function FloatingToggle:Destroy()
        self:_dispose(true)
    end
    
    return FloatingToggle
end

-- Module: Core/FloatingToggleManager
__modules["Core/FloatingToggleManager"] = function()
    
    -- AstralFlow UI | shared floating-toggle placement (internal only)
    -- All rectangles use a common GUI screen coordinate space. Explicit positions
    -- reserve their clamped rectangle first; automatic pills fill remaining space.
    local Manager = {}
    local GAP = 8
    
    type Rectangle = { Position: Vector2, Size: Vector2 }
    export type LayoutInfo = {
        Visible: boolean,
        Origin: Vector2,
        Size: Vector2,
        Min: Vector2,
        Max: Vector2,
        Default: Vector2,
        Preferred: Vector2?,
    }
    local Registered: {any} = {}
    local Reflowing = false
    local Pending = false
    
    local function Add(Values: {number}, Seen: {[number]: boolean}, Value: number, Min: number, Max: number)
        local N = math.clamp(Value, Min, Max)
        if not Seen[N] then
            Seen[N] = true
            table.insert(Values, N)
        end
    end
    
    local function Overlap(P: Vector2, Size: Vector2, Other: Rectangle): number
        local Q, S = Other.Position, Other.Size
        local X = math.max(0, math.min(P.X + Size.X + GAP, Q.X + S.X + GAP) - math.max(P.X, Q.X))
        local Y = math.max(0, math.min(P.Y + Size.Y + GAP, Q.Y + S.Y + GAP) - math.max(P.Y, Q.Y))
        return X * Y
    end
    
    local function ScorePosition(P: Vector2, Size: Vector2, Occupied: {Rectangle}): number
        local Score = 0
        for _, R in Occupied do Score += Overlap(P, Size, R) end
        return Score
    end
    
    local function FindPosition(Info: LayoutInfo, Occupied: {Rectangle}, Pack: boolean): (Vector2, number)
        local Min, Max, Size, Default = Info.Min, Info.Max, Info.Size, Info.Default
        local First = if Pack then Vector2.new(Max.X, Min.Y) else Default
        if ScorePosition(First, Size, Occupied) == 0 then return First, 0 end
        local Xs: {number}, Ys: {number} = {}, {}
        local SeenX: {[number]: boolean}, SeenY: {[number]: boolean} = {}, {}
        local StepX, StepY = Size.X + GAP, Size.Y + GAP
        Add(Xs, SeenX, Default.X, Min.X, Max.X)
        Add(Ys, SeenY, Default.Y, Min.Y, Max.Y)
        -- Center-out rows, with edge-aligned rows as additional candidates. This
        -- preserves the original right-center position whenever it is available.
        for X = Max.X, Min.X, -StepX do Add(Xs, SeenX, X, Min.X, Max.X) end
        Add(Xs, SeenX, Min.X, Min.X, Max.X)
        for Y = Default.Y, Max.Y, StepY do Add(Ys, SeenY, Y, Min.Y, Max.Y) end
        for Y = Default.Y, Min.Y, -StepY do Add(Ys, SeenY, Y, Min.Y, Max.Y) end
        for Y = Min.Y, Max.Y, StepY do Add(Ys, SeenY, Y, Min.Y, Max.Y) end
        for Y = Max.Y, Min.Y, -StepY do Add(Ys, SeenY, Y, Min.Y, Max.Y) end
        -- Candidates adjacent to arbitrary manually placed pills.
        for _, R in Occupied do
            Add(Xs, SeenX, R.Position.X - Size.X - GAP, Min.X, Max.X)
            Add(Xs, SeenX, R.Position.X + R.Size.X + GAP, Min.X, Max.X)
            Add(Ys, SeenY, R.Position.Y - Size.Y - GAP, Min.Y, Max.Y)
            Add(Ys, SeenY, R.Position.Y + R.Size.Y + GAP, Min.Y, Max.Y)
        end
        table.sort(Xs, function(A, B) return A > B end)
        table.sort(Ys, function(A, B)
            if Pack then return A < B end
            local DA, DB = math.abs(A - Default.Y), math.abs(B - Default.Y)
            if DA == DB then return A > B end
            return DA < DB
        end)
    
        -- In an overcrowded viewport, keep every pill inside the bounds and
        -- choose the least-overlapping candidate rather than hiding a window toggle.
        local Best, BestScore = Default, math.huge
        for _, X in Xs do
            for _, Y in Ys do
                local P = Vector2.new(X, Y)
                local Score = ScorePosition(P, Size, Occupied)
                if Score == 0 then return P, 0 end
                if Score < BestScore then Best, BestScore = P, Score end
            end
        end
        return Best, BestScore
    end
    
    function Manager.Reflow()
        if Reflowing then Pending = true; return end
        Reflowing = true
        local Ok, Problem = pcall(function()
            repeat
                Pending = false
                local Snapshot = table.clone(Registered)
                local Infos: {[any]: LayoutInfo} = {}
                local Occupied: {Rectangle} = {}
                -- Explicit positions take priority in automatic layout.
                for _, Pill in Snapshot do
                    local Info: LayoutInfo = Pill:_layoutInfo()
                    Infos[Pill] = Info
                    if Info.Visible and Info.Preferred then
                        table.insert(Occupied, {Position = Info.Preferred, Size = Info.Size})
                    end
                end
                local function Plan(Pack: boolean): ({[any]: Vector2}, number)
                    local Used = table.clone(Occupied)
                    local Positions: {[any]: Vector2} = {}
                    local Total = 0
                    for _, Pill in Snapshot do
                        local Info = Infos[Pill]
                        if Info.Visible and not Info.Preferred then
                            local P, Score = FindPosition(Info, Used, Pack)
                            Positions[Pill] = P
                            Total += Score
                            table.insert(Used, {Position = P, Size = Info.Size})
                        end
                    end
                    return Positions, Total
                end
                local Positions, Score = Plan(false)
                -- Center-out placement can strand free room near both ends of a
                -- narrow viewport. Retry from the top edge before accepting overlap.
                if Score > 0 then
                    local Packed, PackedScore = Plan(true)
                    if PackedScore < Score then Positions = Packed end
                end
                for _, Pill in Snapshot do
                    local Info = Infos[Pill]
                    local P = Positions[Pill]
                    local Auto = if P and P ~= Info.Default then P - Info.Origin else nil
                    if not Pill:IsDestroyed() then Pill:_applyLayout(Auto) end
                end
            until not Pending
        end)
        Reflowing = false
        Pending = false
        if not Ok then error(Problem, 2) end
    end
    
    function Manager.Register(Pill: any)
        if table.find(Registered, Pill) then return end
        table.insert(Registered, Pill)
        Manager.Reflow()
    end
    
    function Manager.Unregister(Pill: any)
        local Index = table.find(Registered, Pill)
        if not Index then return end
        table.remove(Registered, Index)
        Manager.Reflow()
    end
    
    function Manager._getCount(): number
        return #Registered
    end
    
    return Manager
end

-- Module: Core/GlobalNotificationManager
__modules["Core/GlobalNotificationManager"] = function()
    
    -- AstralFlow UI | Core/GlobalNotificationManager.lua
    -- Owns the independent notification host; delegates queue and toast behavior.
    
    local Players = game:GetService("Players")
    local NotificationManager = __require("Core/NotificationManager")
    local Notification = __require("Overlays/Notification")
    local Theme = __require("Core/Theme")
    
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
end

-- Module: Core/HomeTab
__modules["Core/HomeTab"] = function()
    
    -- AstralFlow UI | Core/HomeTab.lua
    -- Owns the optional home tab; Navigation owns its registration and selection.
    
    local Navigation = __require("Core/Navigation")
    local Dashboard = __require("Home/Dashboard")
    local PageManager = __require("Home/PageManager")
    local Configuration = __require("Home/Configuration")
    local InformationCard = __require("Home/InformationCard")
    local StatisticsGrid = __require("Home/StatisticsGrid")
    local ProviderManager = __require("Home/ProviderManager")
    local Environment = __require("Home/Providers/Environment")
    local Game = __require("Home/Providers/Game")
    local Identity = __require("Home/Providers/Identity")
    local FPS = __require("Home/Providers/FPS")
    local Ping = __require("Home/Providers/Ping")
    local Region = __require("Home/Providers/Region")
    local Time = __require("Home/Providers/Time")
    local Players = __require("Home/Providers/Players")
    local Uptime = __require("Home/Providers/Uptime")
    
    local HomeTab = {}
    HomeTab.__index = HomeTab
    
    export type Options = Configuration.Options
    export type Config = Configuration.Config
    export type Settings = Configuration.Settings
    export type Stat = Configuration.Stat
    export type RegionMode = Configuration.RegionMode
    export type Page = Configuration.Page
    export type Entry = Configuration.Entry
    export type CustomizationKey = "Name" | "Desc" | "Icon" | "Welcome" | "Greeting" | "SectionName" | "TimeFormat"
    
    -- Luau annotations are not runtime validation. Keep this allowlist limited to
    -- mutable metadata; privacy, region mode, stats and pages are not generic options.
    local CUSTOMIZATION_KEYS: {[string]: boolean} = table.freeze({
        Name = true, Desc = true, Icon = true, Welcome = true,
        Greeting = true, SectionName = true, TimeFormat = true,
    })
    
    local function IsCustomizationKey(Key: any): boolean
        return type(Key) == "string" and CUSTOMIZATION_KEYS[Key] == true
    end
    
    export type HomeTabObject = typeof(setmetatable({} :: {
        _tab: Navigation.TabObject?,
        _dashboard: Dashboard.DashboardObject?,
        _settings: Settings?,
        _providers: ProviderManager.ManagerObject?,
        _pageManager: PageManager.ManagerObject?,
        _lastTimeSample: number?,
        _statOrder: {Stat},
        _statTransitions: {[string]: boolean},
    }, HomeTab))
    
    -- Called before the window allocates any GUI or changes shared registries.
    -- Always return a fresh configuration; never mutate the caller's table.
    function HomeTab.ResolveConfig(Home: Config?, Legacy: Config?): Settings?
        return Configuration.Resolve(Home, Legacy)
    end
    
    function HomeTab.new(Navigator: Navigation.NavigationObject, Settings: Settings): HomeTabObject
        -- Capture the constructor-only identity policy before any deferred work.
        -- The banner receives the same resolved flags and retains them for life.
        local Anonymous, ShowAvatar = Settings.Anonymous, Settings.ShowAvatar
        local Object = Navigator:CreateTab({Name = Settings.Name, Icon = Settings.Icon})
        Object:_disableEmptyState()
        Object:_setDescription(Settings.Desc)
        local Layout = Dashboard.new(Object.Page, Object._palette, Settings)
        local Pages = if #Settings.Pages > 0 then PageManager.new(Object, Settings.Pages, Object._palette) else nil
        -- Identity is a separate banner provider, not a statistics card.
        local Keys: {string} = {}
        for _, Key in Settings.Stats do table.insert(Keys, Key) end
        if ShowAvatar and not Anonymous then table.insert(Keys, "Identity") end
        local Providers = ProviderManager.new(Keys)
        local Self = setmetatable({
            _tab = Object :: Navigation.TabObject?,
            _dashboard = Layout :: Dashboard.DashboardObject?,
            _settings = Settings :: Settings?,
            _providers = Providers :: ProviderManager.ManagerObject?,
            _pageManager = Pages :: PageManager.ManagerObject?,
            _lastTimeSample = nil :: number?,
            _statOrder = table.clone(Settings.Stats),
            _statTransitions = {} :: {[string]: boolean},
        }, HomeTab)
    
        -- Only explicit stat removal is a provider lifecycle boundary. Hiding
        -- the Home tab/window itself leaves providers active as before.
        Layout._onCardRemoved = function(Id)
            local Index = table.find(Settings.Stats, Id :: Stat)
            if not Index then return end
            table.remove(Settings.Stats, Index)
            if Id == "Time" then Self._lastTimeSample = nil end
            Providers:_setKeyEnabled(Id, false)
        end
        Layout._onDispose = function()
            Providers:Destroy()
        end
    
        -- Separate from Navigation's detach callback, which is deliberately
        -- cleared during bulk teardown. Runs even for direct Tab:Destroy().
        Object._onThemeChanged = function(Palette)
            Layout:_applyTheme(Palette)
            if Pages then Pages:_applyTheme(Palette) end
        end
        Object._onDispose = function()
            Self._tab = nil
            Self._dashboard = nil
            Self._settings = nil
            Self._providers = nil
            Self._pageManager = nil
            Self._lastTimeSample = nil
            table.clear(Self._statOrder)
            Providers:Destroy()
            if Pages then Pages:Destroy() end
            Layout:Destroy()
        end
    
        -- Preserve the original provider startup sequence; visible card order
        -- is still the caller's configured order.
        local StartupOrder: {Stat} = {"FPS", "Ping", "Region", "Time", "Players", "Uptime", "Executor", "Game"}
        for _, Key in StartupOrder do
            local Card = Layout:GetCard(Key)
            if Card then Self:_registerStat(Key, Card) end
        end
        -- Privacy is decided before any thumbnail work is registered. The banner
        -- already displays its resolved name and placeholder synchronously.
        if ShowAvatar and not Anonymous then
            Providers:Register("Identity", function(Context)
                Identity.Start(Context, Anonymous, ShowAvatar)
            end, function(Image)
                Layout._welcome:_setAvatar(Image)
            end)
        end
        Providers:Start()
        return Self
    end
    
    -- The same provider registrations and sinks serve initial creation and
    -- restored runtime cards. Each registration captures only its own card.
    function HomeTab:_registerStat(Key: Stat, Card: InformationCard.CardObject): boolean
        local Providers, Settings = self._providers, self._settings
        if not Providers or not Settings then return false end
        if Key == "FPS" then
            return Providers:Register("FPS", function(Context)
                FPS.Start(Context)
            end, function(Value)
                if Card:IsDestroyed() then return end
                local Text, Tone = FPS.Describe(Value)
                Card:_setMeasurement(Text, Tone)
            end)
        elseif Key == "Ping" then
            return Providers:Register("Ping", function(Context)
                Ping.Start(Context)
            end, function(Value)
                if Card:IsDestroyed() then return end
                local Text, Tone = Ping.Describe(Value)
                Card:_setMeasurement(Text, Tone)
            end)
        elseif Key == "Region" then
            local Mode = Settings.RegionMode
            local Title = Region.DescribeResult(nil, Mode)
            Card:SetTitle(Title)
            return Providers:Register("Region", function(Context)
                -- Anonymous intentionally affects identity only; explicit user
                -- preference keeps country-level region information visible.
                Region.Start(Context, Mode)
            end, function(Value)
                if Card:IsDestroyed() then return end
                local Label, Name, Detail = Region.DescribeResult(Value, Mode)
                if Card:GetTitle() ~= Label then Card:SetTitle(Label) end
                Card:_setMeasurement(Name, "Default")
                if Card:GetDetail() ~= Detail then Card:SetDetail(Detail) end
            end)
        elseif Key == "Time" then
            return Providers:Register("Time", function(Context)
                Time.Start(Context)
            end, function(Value)
                if Card:IsDestroyed() then return end
                self._lastTimeSample = Time.Normalize(Value)
                Card:_setMeasurement(Time.Format(Value, Settings.TimeFormat), "Default")
            end)
        elseif Key == "Players" then
            return Providers:Register("Players", function(Context)
                Players.Start(Context)
            end, function(Value)
                if Card:IsDestroyed() then return end
                Card:_setMeasurement(Players.Describe(Value), "Default")
            end)
        elseif Key == "Uptime" then
            return Providers:Register("Uptime", function(Context)
                Uptime.Start(Context)
            end, function(Value)
                if Card:IsDestroyed() then return end
                Card:_setMeasurement(Uptime.Format(Value), "Default")
            end)
        elseif Key == "Executor" then
            return Providers:Register("Executor", function(Context)
                Environment.Start(Context)
            end, function(Result: Environment.Result)
                if Card:IsDestroyed() then return end
                Card:SetValue(Result.Name)
                Card:SetDetail(if Result.Name and Result.Version then "Version: " .. Result.Version else nil)
            end)
        elseif Key == "Game" then
            return Providers:Register("Game", function(Context)
                Game.Start(Context)
            end, function(Result: Game.Result)
                if Card:IsDestroyed() then return end
                Card:SetValue(Result.Name)
                Card:SetDetail(if Result.PlaceId then "Place ID: " .. string.format("%.0f", Result.PlaceId) else nil)
            end)
        end
        return false
    end
    
    function HomeTab:_getVisibleStats(): {Stat}
        local Settings, Layout = self._settings, self._dashboard
        if not Settings or not Layout or Layout._destroyed or not self:GetTab() then return {} end
        return table.clone(Settings.Stats)
    end
    
    function HomeTab:_isStatVisible(Key: any): boolean
        if not Configuration._isStat(Key) then return false end
        return table.find(self:_getVisibleStats(), Key) ~= nil
    end
    
    function HomeTab:_setStatVisible(Key: Stat, Visible: boolean): boolean
        local Settings, Layout, Providers = self._settings, self._dashboard, self._providers
        if not self:GetTab() or not Settings or not Layout or Layout._destroyed or not Providers or Providers:IsDestroyed() or Providers._stopping then
            return false
        end
        assert(Configuration._isStat(Key), "[AstralFlow] Unknown Home stat: " .. tostring(Key))
        assert(type(Visible) == "boolean", "[AstralFlow] Home stat visibility must be boolean")
        if self._statTransitions[Key] then return false end
        local CurrentIndex = table.find(Settings.Stats, Key)
        if (CurrentIndex ~= nil) == Visible then return true end
    
        self._statTransitions[Key] = true
        local Ok, Result = pcall(function(): boolean
            if not Visible then
                -- Commit visibility and invalidate the old generation before
                -- destroying its card. Cleanup can reenter or close the window.
                table.remove(Settings.Stats, assert(CurrentIndex))
                if Key == "Time" then self._lastTimeSample = nil end
                Providers:_setKeyEnabled(Key, false)
                if not Layout._destroyed then
                    Layout:RemoveCard(Key)
                    Layout:_reflow()
                end
                return self:GetTab() ~= nil
            end
    
            -- A previously omitted stat gets a stable slot at the end, while a
            -- previously hidden one returns to its former relative position.
            local Order = table.find(self._statOrder, Key)
            if Layout:GetCard(Key) then return false end
            if not Providers:_setKeyEnabled(Key, true) then return false end
            local Card = Layout:CreateCard("Stats", Key, StatisticsGrid.ConfigFor(Key))
            if not Order then
                table.insert(self._statOrder, Key)
                Order = #self._statOrder
            end
            local Index = #Settings.Stats + 1
            for I, Other in Settings.Stats do
                local OtherOrder = table.find(self._statOrder, Other)
                if OtherOrder and OtherOrder > Order then
                    Index = I
                    break
                end
            end
            local NextKey = Settings.Stats[Index]
            table.insert(Settings.Stats, Index, Key)
            if NextKey then Layout:_moveCardBefore(Key, NextKey) end
            if not self:_registerStat(Key, Card) then
                -- Do not leave a visible card with no corresponding registration.
                Layout:RemoveCard(Key)
                Providers:_setKeyEnabled(Key, false)
                Layout:_reflow()
                return false
            end
            Layout:_reflow()
            return true
        end)
        self._statTransitions[Key] = nil
        if not Ok then error(Result, 2) end
        return Result
    end
    
    function HomeTab:GetTab(): Navigation.TabObject?
        local Object = self._tab
        if Object and not Object:IsDestroyed() then
            return Object
        end
        return nil
    end
    
    function HomeTab:GetConfig(): Settings?
        local Settings = self._settings
        if not Settings or not self:GetTab() then return nil end
        return Configuration.CloneSettings(Settings)
    end
    
    -- Only approved string metadata is mutable through these helpers. Identity configuration,
    -- changelog pages and provider ownership remain private.
    function HomeTab:_getOption(Key: CustomizationKey): string?
        local Settings = self._settings
        if not Settings or not self:GetTab() or not IsCustomizationKey(Key) then return nil end
        return Settings[Key]
    end
    
    function HomeTab:_setOption(Key: CustomizationKey, Value: string, Navigator: Navigation.NavigationObject): boolean
        local Object = self:GetTab()
        local Settings, Layout = self._settings, self._dashboard
        if not Object or not Settings or not Layout or Layout._destroyed then return false end
        assert(IsCustomizationKey(Key), "[AstralFlow] Home option is not mutable metadata: " .. tostring(Key))
        assert(type(Value) == "string", "[AstralFlow] Home " .. Key .. " must be a string")
        if Key == "Name" or Key == "SectionName" then
            assert(string.find(Value, "%S") ~= nil, "[AstralFlow] Home " .. Key .. " must be non-blank")
        elseif Key == "TimeFormat" then
            Configuration._resolveTimeFormat(Value)
        end
        if Key == "Name" then
            local Existing = Navigator:GetTab(Value)
            assert(not Existing or Existing == Object, "[AstralFlow] Tab already exists: " .. Value)
        end
        if Settings[Key] == Value then return true end
    
        if Key == "Name" then
            Object:_setName(Value)
        elseif Key == "Desc" then
            Object:_setDescription(Value)
        elseif Key == "Icon" then
            Object:_setIcon(Value)
        elseif Key == "Welcome" then
            Layout._welcome:_setText(Value, Settings.Greeting)
            Layout:_reflow()
        elseif Key == "Greeting" then
            Layout._welcome:_setText(Settings.Welcome, Value)
            Layout:_reflow()
        elseif Key == "SectionName" then
            Layout._heading.Text = Value
        elseif Key == "TimeFormat" then
            local Card = Layout:GetCard("Time")
            if Card and not Card:IsDestroyed() then
                Card:_setMeasurement(Time.Format(self._lastTimeSample, Value), "Default")
            end
        end
        Settings[Key] = Value
        return true
    end
    
    return HomeTab
end

-- Module: Core/InteractionManager
__modules["Core/InteractionManager"] = function()
    
    -- AstralFlow UI | exclusive pointer gesture ownership (internal)
    local RunService = game:GetService("RunService")
    local UserInputService = game:GetService("UserInputService")
    local Manager = {}
    
    type Lease = {
        Owner: any,
        Pointer: any,
        Touch: boolean,
        Cancel: () -> (),
        Eligible: () -> boolean,
        Input: InputObject?,
        TouchEnded: ((any) -> ())?,
        ScrollRoot: Instance?,
        ScrollStates: {[ScrollingFrame]: boolean},
        ScrollConnection: RBXScriptConnection?,
    }
    local Active: Lease? = nil
    local Heartbeat: RBXScriptConnection? = nil
    local Focus: RBXScriptConnection? = nil
    local PointerState: RBXScriptConnection? = nil
    local RestoringScroll = false
    
    local function Detach(): Lease?
        local Old = Active
        Active = nil
        if Heartbeat then Heartbeat:Disconnect(); Heartbeat = nil end
        if Focus then Focus:Disconnect(); Focus = nil end
        if PointerState then PointerState:Disconnect(); PointerState = nil end
        if Old then
            if Old.ScrollConnection then Old.ScrollConnection:Disconnect(); Old.ScrollConnection = nil end
            -- Restore every original value (including false). A destroyed or
            -- detached scroller must not prevent the rest from being restored.
            RestoringScroll = true
            for Scroller, Enabled in Old.ScrollStates do
                pcall(function() Scroller.ScrollingEnabled = Enabled end)
            end
            table.clear(Old.ScrollStates)
            Old.ScrollRoot = nil
            RestoringScroll = false
        end
        return Old
    end
    
    local function Terminal(State: Enum.UserInputState): boolean
        return State == Enum.UserInputState.End or State == Enum.UserInputState.Cancel
    end
    
    local function EligibleNow(Check: () -> boolean): boolean
        local Ok, Result = pcall(Check)
        return Ok and Result == true
    end
    
    function Manager.CancelAll(): boolean
        local Old = Detach()
        if not Old then return false end
        local Ok, Problem = pcall(Old.Cancel)
        if not Ok then warn("[AstralFlow] Interaction cancellation failed: " .. tostring(Problem)) end
        return true
    end
    
    -- Shared terminal-state handler (also a deterministic test seam).
    -- A different finger or stale lease cannot end the active touch.
    function Manager._processPointerState(Pointer: any, State: Enum.UserInputState): boolean
        local Current = Active
        if not Current or not Current.Touch or Current.Pointer ~= Pointer or not Terminal(State) then
            return false
        end
        -- Optional normal-release handler for tap-capable owners. A touch's
        -- state may become End before UserInputService.InputEnded is delivered.
        -- Cancellation still never activates the owner.
        if State == Enum.UserInputState.End and Current.TouchEnded then
            local Ok, Problem = pcall(Current.TouchEnded, Pointer)
            if not Ok then warn("[AstralFlow] Interaction release failed: " .. tostring(Problem)) end
            if Active ~= Current then return true end
        end
        return Manager.CancelAll()
    end
    
    local function CheckLease(Current: Lease): boolean
        if Active ~= Current then return false end
        local Input = Current.Input
        if Input and Terminal(Input.UserInputState) then
            Manager._processPointerState(Current.Pointer, Input.UserInputState)
            return false
        end
        local Eligible = EligibleNow(Current.Eligible)
        -- An eligibility callback must not let a stale lease cancel a new one.
        if Active ~= Current then return false end
        if not Eligible then
            Manager.CancelAll()
            return false
        end
        return true
    end
    
    function Manager.CancelWithin(Root: Instance): boolean
        local Current = Active
        if not Current then return false end
        local OwnerRoot = Current.Owner.Root
        if typeof(OwnerRoot) == "Instance" and (OwnerRoot == Root or OwnerRoot:IsDescendantOf(Root)) then
            return Manager.CancelAll()
        end
        return false
    end
    
    function Manager.IsOwner(Owner: any): boolean
        return Active ~= nil and Active.Owner == Owner
    end
    
    function Manager.IsBusy(): boolean
        return Active ~= nil
    end
    
    function Manager.Release(Owner: any): boolean
        if not Manager.IsOwner(Owner) then return false end
        Detach()
        return true
    end
    
    function Manager.Claim(Owner: any, Pointer: any, Touch: boolean, Cancel: () -> (), Eligible: () -> boolean, TouchEnded: ((any) -> ())?): boolean
        if RestoringScroll or Active or Owner == nil or Pointer == nil or type(Touch) ~= "boolean"
            or type(Cancel) ~= "function" or type(Eligible) ~= "function" then
            return false
        end
    
        -- Test seams can use opaque pointer tokens. Real touch InputObjects
        -- additionally supply a terminal-state signal and heartbeat fallback.
        local Input: InputObject? = nil
        if Touch and typeof(Pointer) == "Instance" and Pointer:IsA("InputObject") then
            Input = Pointer :: InputObject
            if Input.UserInputType ~= Enum.UserInputType.Touch or Terminal(Input.UserInputState) then
                return false
            end
        end
        if not EligibleNow(Eligible) or Active then return false end
        if Input and Terminal(Input.UserInputState) then return false end
    
        local Current: Lease = {
            Owner = Owner, Pointer = Pointer, Touch = Touch,
            Cancel = Cancel, Eligible = Eligible, Input = Input, TouchEnded = TouchEnded,
            ScrollRoot = nil, ScrollStates = {}, ScrollConnection = nil,
        }
        Active = Current
        Heartbeat = RunService.Heartbeat:Connect(function()
            CheckLease(Current)
        end)
        Focus = UserInputService.WindowFocusReleased:Connect(function()
            if Active == Current then Manager.CancelAll() end
        end)
        if Input then
            local TouchInput = Input
            PointerState = TouchInput:GetPropertyChangedSignal("UserInputState"):Connect(function()
                if Active == Current then
                    Manager._processPointerState(TouchInput, TouchInput.UserInputState)
                end
            end)
        end
        return true
    end
    
    -- Lock all containing ScrollingFrames for this lease, not just the closest.
    -- The lease owns restoration on both normal release and cancellation.
    function Manager.LockScrolling(Owner: any, Root: Instance): boolean
        local Current = Active
        if not Current or Current.Owner ~= Owner then return false end
        if Current.ScrollRoot then return Current.ScrollRoot == Root end
    
        Current.ScrollRoot = Root
        local Ancestor = Root.Parent
        while Ancestor do
            if Ancestor:IsA("ScrollingFrame") then
                Current.ScrollStates[Ancestor] = Ancestor.ScrollingEnabled
            end
            Ancestor = Ancestor.Parent
        end
    
        Current.ScrollConnection = Root.AncestryChanged:Connect(function()
            -- The previous scroll ancestors no longer describe this gesture.
            if Active == Current then Manager.CancelAll() end
        end)
        for Scroller in Current.ScrollStates do
            if Active ~= Current then return false end
            Scroller.ScrollingEnabled = false
        end
        return Active == Current
    end
    
    function Manager.MatchesMove(Owner: any, Pointer: any, MouseMovement: boolean): boolean
        local Current = Active
        if not Current or Current.Owner ~= Owner or not CheckLease(Current) then return false end
        if Current.Touch then return not MouseMovement and Pointer == Current.Pointer end
        return MouseMovement
    end
    
    function Manager.MatchesEnd(Owner: any, Pointer: any, MouseRelease: boolean): boolean
        local Current = Active
        if not Current or Current.Owner ~= Owner then return false end
        if Current.Touch then return not MouseRelease and Pointer == Current.Pointer end
        return MouseRelease
    end
    
    function Manager._getState()
        return {
            Owner = if Active then Active.Owner else nil,
            Touch = if Active then Active.Touch else false,
            HeartbeatConnected = Heartbeat ~= nil,
            FocusConnected = Focus ~= nil,
            PointerStateConnected = PointerState ~= nil,
            ScrollConnected = Active ~= nil and Active.ScrollConnection ~= nil,
        }
    end
    
    return Manager
end

-- Module: Core/KeybindManager
__modules["Core/KeybindManager"] = function()
    
    -- AstralFlow UI | Stage 10.3.4 | Conflict resolution policies
    local UserInputService = game:GetService("UserInputService")
    local GuiService = game:GetService("GuiService")
    local ValueModel = __require("Core/KeybindValue")
    local Dialog = __require("Overlays/Dialog")
    
    local KeybindManager = {}
    type Key = ValueModel.Key
    
    -- Shared across every row, including rows in different windows.
    local RecordingOwner: any = nil
    local Registered: {any} = {}
    local Windows: {any} = {}
    local InputConnection: RBXScriptConnection? = nil
    local FocusConnection: RBXScriptConnection? = nil
    export type ConflictPolicy = "Allow" | "Reject" | "Replace"
    local Policy: ConflictPolicy = "Allow"
    
    function KeybindManager._releaseRecording(Object: any)
        if RecordingOwner == Object then RecordingOwner = nil end
    end
    
    function KeybindManager._isRecording(): boolean
        return RecordingOwner ~= nil
    end
    
    function KeybindManager._cancelRecording()
        if RecordingOwner then RecordingOwner:CancelRecording() end
    end
    
    -- Component-only seam retained for previous regression suites.
    function KeybindManager._dispatchKey(Key: Key, Processed: boolean?, Focused: boolean?): boolean
        if Focused or Dialog._hasMountedModal() then
            KeybindManager._cancelRecording()
            return false
        end
        local Owner = RecordingOwner
        if Owner and Key == Enum.KeyCode.Escape then
            Owner:CancelRecording()
            return true
        end
        if Processed then return false end
        if Owner then
            if Key == Enum.KeyCode.Backspace then
                Owner:CancelRecording()
                Owner:Clear()
            elseif Key ~= nil and Key ~= Enum.KeyCode.Unknown and pcall(ValueModel.ValidateKey, Key) then
                if Owner:GetValue() == Key then
                    Owner:CancelRecording()
                else
                    Owner:SetValue(Key) -- rejected assignment intentionally stays recording
                end
            end
            -- Capture consumes the event even if the requested key is invalid.
            return true
        end
        if Key == nil or Key == Enum.KeyCode.Unknown or not pcall(ValueModel.ValidateKey, Key) then
            return false
        end
        local Activated = false
        for _, Object in table.clone(Registered) do
            if RecordingOwner or Dialog._hasMountedModal() then break end
            if Object:_activateKey(Key) then Activated = true end
        end
        return Activated
    end
    
    -- Outside means outside the containing window, not merely outside the row.
    -- Resolve the top-level GuiObject dynamically so moves/resizes are respected.
    function KeybindManager._dispatchPointer(Position: Vector2): boolean
        local Owner = RecordingOwner
        if not Owner then return false end
    
        local Panel: GuiObject = Owner.Root
        local Ancestor = Panel.Parent
        while Ancestor and Ancestor:IsA("GuiObject") do
            Panel = Ancestor
            Ancestor = Panel.Parent
        end
    
        local Point = Position
        if Ancestor and Ancestor:IsA("ScreenGui") and not Ancestor.IgnoreGuiInset then
            local Inset = GuiService:GetGuiInset()
            Point -= Inset
        end
        local Origin = Panel.AbsolutePosition
        local Size = Panel.AbsoluteSize
        if Point.X >= Origin.X and Point.X < Origin.X + Size.X
            and Point.Y >= Origin.Y and Point.Y < Origin.Y + Size.Y then
            return false
        end
        return Owner:CancelRecording()
    end
    
    -- A single physical keyboard event is routed exactly once. Capture owns the
    -- entire event, including when its change callback exits recording immediately.
    function KeybindManager._dispatchKeyboard(Key: Key, Processed: boolean?, Focused: boolean?): boolean
        if Focused or Dialog._hasMountedModal() then
            KeybindManager._cancelRecording()
            return false
        end
        if RecordingOwner then
            return KeybindManager._dispatchKey(Key, Processed, false)
        end
        if Processed then return false end
    
        local Activated = false
        for _, Window in table.clone(Windows) do
            if RecordingOwner or Dialog._hasMountedModal() then break end
            if Window:_dispatchToggleKey(Key, false, false) then Activated = true end
        end
        if not RecordingOwner and not Dialog._hasMountedModal() then
            if KeybindManager._dispatchKey(Key, false, false) then Activated = true end
        end
        return Activated
    end
    
    local function EnsureInput()
        if InputConnection then return end
        InputConnection = UserInputService.InputBegan:Connect(function(Input, Processed)
            if Input.UserInputType == Enum.UserInputType.Keyboard then
                KeybindManager._dispatchKeyboard(Input.KeyCode, Processed, UserInputService:GetFocusedTextBox() ~= nil)
            elseif Input.UserInputType == Enum.UserInputType.MouseButton1
                or Input.UserInputType == Enum.UserInputType.MouseButton2
                or Input.UserInputType == Enum.UserInputType.Touch then
                local Position = if Input.UserInputType == Enum.UserInputType.Touch
                    then Vector2.new(Input.Position.X, Input.Position.Y)
                    else UserInputService:GetMouseLocation()
                KeybindManager._dispatchPointer(Position)
            end
        end)
        FocusConnection = UserInputService.TextBoxFocused:Connect(KeybindManager._cancelRecording)
    end
    
    local function ReleaseInputIfUnused()
        if #Registered == 0 and #Windows == 0 then
            if InputConnection then InputConnection:Disconnect(); InputConnection = nil end
            if FocusConnection then FocusConnection:Disconnect(); FocusConnection = nil end
        end
    end
    
    function KeybindManager._registerWindow(Window: any)
        if table.find(Windows, Window) then return end
        table.insert(Windows, Window)
        EnsureInput()
    end
    
    function KeybindManager._unregisterWindow(Window: any)
        local Index = table.find(Windows, Window)
        if Index then table.remove(Windows, Index) end
        ReleaseInputIfUnused()
    end
    
    function KeybindManager._registerComponent(Object: any)
        if table.find(Registered, Object) then return end
        table.insert(Registered, Object)
        EnsureInput()
    end
    
    function KeybindManager._unregisterComponent(Object: any)
        KeybindManager._releaseRecording(Object)
        local Index = table.find(Registered, Object)
        if Index then table.remove(Registered, Index) end
        ReleaseInputIfUnused()
    end
    
    -- Capture ownership is centralized; the row owns its visual recording state.
    function KeybindManager._claimRecording(Object: any)
        if RecordingOwner and RecordingOwner ~= Object then
            RecordingOwner:CancelRecording()
        end
        RecordingOwner = Object
    end
    
    -- Snapshots describe live registrations; no cached key index can become stale.
    -- Disabled/hidden bindings still reserve their assigned key. Unbound entries
    -- appear in the registry but never form conflicts.
    export type BindingKind = "WindowToggle" | "Component"
    export type Binding = {
        Kind: BindingKind,
        Object: any,
        Window: any?,
        Name: string,
        Key: Key?,
    }
    export type Conflict = { Key: Key, Bindings: {Binding} }
    
    local function FindWindow(Object: any): any?
        for _, Window in Windows do
            if not Window.IsClosed and Object.Root:IsDescendantOf(Window.Root) then
                return Window
            end
        end
        return nil
    end
    
    function KeybindManager._getBindings(): {Binding}
        local Result: {Binding} = {}
        for _, Window in Windows do
            if not Window.IsClosed then
                table.insert(Result, {
                    Kind = "WindowToggle", Object = Window, Window = Window,
                    Name = Window._title.Text, Key = Window:GetToggleKey(),
                })
            end
        end
        for _, Object in Registered do
            if not Object:IsDestroyed() then
                table.insert(Result, {
                    Kind = "Component", Object = Object, Window = FindWindow(Object),
                    Name = Object:GetName(), Key = Object:GetValue(),
                })
            end
        end
        return Result
    end
    
    function KeybindManager._getWindowBindings(Window: any): {Binding}
        local Result: {Binding} = {}
        if not table.find(Windows, Window) or Window.IsClosed then return Result end
        for _, Entry in KeybindManager._getBindings() do
            if Entry.Window == Window then table.insert(Result, Entry) end
        end
        return Result
    end
    
    function KeybindManager._getBindingsForKey(Value: Key?, Exclude: any?): {Binding}
        local Result: {Binding} = {}
        local Validated = ValueModel.ValidateKey(Value)
        if Validated == nil then return Result end
        for _, Entry in KeybindManager._getBindings() do
            if Entry.Key == Validated and Entry.Object ~= Exclude then
                table.insert(Result, Entry)
            end
        end
        return Result
    end
    
    function KeybindManager._hasConflict(Value: Key?): boolean
        return #KeybindManager._getBindingsForKey(Value) > 1
    end
    
    -- Unregistered/destroyed/unbound objects have no conflicts.
    function KeybindManager._getConflictsForBinding(Object: any): {Binding}
        for _, Entry in KeybindManager._getBindings() do
            if Entry.Object == Object then
                return KeybindManager._getBindingsForKey(Entry.Key, Object)
            end
        end
        return {}
    end
    
    function KeybindManager._getConflicts(): {Conflict}
        local Groups: {[Key]: Conflict} = {}
        local Order: {Conflict} = {}
        for _, Entry in KeybindManager._getBindings() do
            local Assigned = Entry.Key
            if Assigned ~= nil then
                local Group = Groups[Assigned]
                if not Group then
                    Group = {Key = Assigned, Bindings = {}}
                    Groups[Assigned] = Group
                    table.insert(Order, Group)
                end
                table.insert(Group.Bindings, Entry)
            end
        end
        local Result: {Conflict} = {}
        for _, Group in Order do
            if #Group.Bindings > 1 then table.insert(Result, Group) end
        end
        return Result
    end
    
    -- Policy changes are prospective; existing duplicate assignments are untouched.
    function KeybindManager._setConflictPolicy(Value: ConflictPolicy): boolean
        assert(Value == "Allow" or Value == "Reject" or Value == "Replace",
            "[AstralFlow] Invalid keybind conflict policy")
        if Policy == Value then return false end
        Policy = Value
        return true
    end
    
    function KeybindManager._getConflictPolicy(): ConflictPolicy
        return Policy
    end
    
    -- Preflight all conflicts before mutating any binding. Window keys are protected
    -- from replacement, even if another conflicting component could be cleared.
    function KeybindManager._planAssignment(Value: Key?, Object: any?): (boolean, {Binding})
        local Validated = ValueModel.ValidateKey(Value)
        if Validated == nil or Policy == "Allow" then return true, {} end
        local Conflicts = KeybindManager._getBindingsForKey(Validated, Object)
        if #Conflicts == 0 then return true, {} end
        if Policy == "Reject" then return false, Conflicts end
        for _, Entry in Conflicts do
            if Entry.Kind == "WindowToggle" then return false, Conflicts end
        end
        return true, Conflicts
    end
    
    -- Clear silently before publishing callbacks so callbacks observe a committed
    -- registry. The initiating operation controls whether replacement is silent.
    function KeybindManager._applyReplacements(Conflicts: {Binding}): {any}
        local Cleared: {any} = {}
        for _, Entry in Conflicts do
            local Object = Entry.Object
            if Entry.Kind == "Component" and not Object:IsDestroyed()
                and Object:GetValue() == Entry.Key and Object:Clear(true) then
                table.insert(Cleared, Object)
            end
        end
        return Cleared
    end
    
    function KeybindManager._notifyReplacements(Cleared: {any})
        for _, Object in Cleared do
            if not Object:IsDestroyed() and Object:GetValue() == nil then
                Object:_notifyReplacement()
            end
        end
    end
    
    -- Read-only diagnostic snapshot for regression tests (not public API).
    function KeybindManager._getState()
        return {
            ComponentCount = #Registered,
            WindowCount = #Windows,
            RecordingOwner = RecordingOwner,
            InputConnected = InputConnection ~= nil and InputConnection.Connected,
            FocusConnected = FocusConnection ~= nil and FocusConnection.Connected,
        }
    end
    
    return KeybindManager
end

-- Module: Core/KeybindValue
__modules["Core/KeybindValue"] = function()
    
    -- AstralFlow UI | Stage 10.1.2: Keybind configuration and value management.
    -- Data-only model; visual and input dispatch integration follow in 10.1.3/4.
    
    local KeybindValue = {}
    KeybindValue.__index = KeybindValue
    
    export type Key = Enum.KeyCode
    export type ChangedCallback = (Key?) -> ()
    export type ActivationCallback = (Key) -> ()
    export type Config = {
    	Name: string,
    	Description: string?,
    	Icon: string?,
    	Default: Key?,
    	Enabled: boolean?,
    	Visible: boolean?,
    	Callback: ActivationCallback?,
    	OnChanged: ChangedCallback?,
    }
    export type Model = typeof(setmetatable({} :: {
    	_default: Key?,
    	_value: Key?,
    	_onChanged: ChangedCallback?,
    	_callback: ActivationCallback?,
    	_destroyed: boolean,
    }, KeybindValue))
    
    function KeybindValue.ValidateKey(Value: any): Key?
    	if Value == nil then return nil end
    	assert(typeof(Value) == "EnumItem" and Value.EnumType == Enum.KeyCode,
    		"[AstralFlow] Keybind value must be an Enum.KeyCode or nil")
    	local Name = Value.Name
    
    	assert(
    		Value ~= Enum.KeyCode.Unknown
    			and Value ~= Enum.KeyCode.Escape
    			and Value ~= Enum.KeyCode.Backspace
    			and not string.match(Name, "^Button")
    			and not string.match(Name, "^Thumbstick")
    			and not string.match(Name, "^DPad"),
    		"[AstralFlow] Keybind requires a supported keyboard key"
    	)
    	return Value :: Key
    end
    
    function KeybindValue.ValidateConfig(Config: Config)
    	assert(type(Config) == "table" and type(Config.Name) == "string" and #Config.Name > 0,
    		"[AstralFlow] Keybind requires a valid name")
    	assert(Config.Description == nil or type(Config.Description) == "string", "[AstralFlow] Invalid description")
    	assert(Config.Icon == nil or type(Config.Icon) == "string", "[AstralFlow] Invalid icon")
    	assert(Config.Enabled == nil or type(Config.Enabled) == "boolean", "[AstralFlow] Invalid Enabled")
    	assert(Config.Visible == nil or type(Config.Visible) == "boolean", "[AstralFlow] Invalid Visible")
    	assert(Config.Callback == nil or type(Config.Callback) == "function", "[AstralFlow] Invalid Callback")
    	assert(Config.OnChanged == nil or type(Config.OnChanged) == "function", "[AstralFlow] Invalid OnChanged")
    	KeybindValue.ValidateKey(Config.Default)
    end
    
    function KeybindValue.new(Config: Config): Model
    	KeybindValue.ValidateConfig(Config)
    	return setmetatable({
    		_default = Config.Default, _value = Config.Default,
    		_onChanged = Config.OnChanged, _callback = Config.Callback,
    		_destroyed = false,
    	}, KeybindValue)
    end
    
    function KeybindValue.GetValue(self: Model): Key?
    	return self._value
    end
    
    function KeybindValue.GetDefault(self: Model): Key?
    	return self._default
    end
    
    function KeybindValue.SetValue(self: Model, Value: Key?, Silent: boolean?): boolean
    	if self._destroyed then return false end
    	assert(Silent == nil or type(Silent) == "boolean", "[AstralFlow] Silent must be a boolean")
    	local Next = KeybindValue.ValidateKey(Value)
    	if self._value == Next then return false end
    	self._value = Next
    	if not Silent and self._onChanged then
    		local Ok, Problem = pcall(self._onChanged, Next)
    		if not Ok then warn("[AstralFlow] Keybind OnChanged failed: " .. tostring(Problem)) end
    	end
    	return true
    end
    
    function KeybindValue.Reset(self: Model, Silent: boolean?): boolean
    	return self:SetValue(self._default, Silent)
    end
    
    function KeybindValue.Clear(self: Model, Silent: boolean?): boolean
    	return self:SetValue(nil, Silent)
    end
    
    function KeybindValue.SetOnChanged(self: Model, Callback: ChangedCallback?)
    	if self._destroyed then return end
    	assert(Callback == nil or type(Callback) == "function", "[AstralFlow] Invalid OnChanged")
    	self._onChanged = Callback
    end
    
    function KeybindValue.SetCallback(self: Model, Callback: ActivationCallback?)
    	if self._destroyed then return end
    	assert(Callback == nil or type(Callback) == "function", "[AstralFlow] Invalid Callback")
    	self._callback = Callback
    end
    
    -- Input eligibility (focus, modal, enabled, capture) belongs to the later dispatcher.
    function KeybindValue.Activate(self: Model, Key: Key): boolean
    	if self._destroyed or self._value == nil or Key ~= self._value then return false end
    	if self._callback then
    		local Ok, Problem = pcall(self._callback, Key)
    		if not Ok then
    			warn("[AstralFlow] Keybind Callback failed: " .. tostring(Problem))
    			return false
    		end
    	end
    	return true
    end
    
    function KeybindValue.Destroy(self: Model)
    	if self._destroyed then return end
    	self._destroyed = true
    	self._onChanged = nil
    	self._callback = nil
    end
    
    return KeybindValue
end

-- Module: Core/Navigation
__modules["Core/Navigation"] = function()
    
    -- AstralFlow UI | Core/Navigation.lua
    
    local UI = __require("Utilities/Instance")
    local Animation = __require("Utilities/Tween")
    local Theme = __require("Core/Theme")
    local Tab = __require("Core/Tab")
    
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
end

-- Module: Core/NotificationManager
__modules["Core/NotificationManager"] = function()
    
    -- AstralFlow UI | Core/NotificationManager.lua
    -- Manages notification creation, stacking, queue and lifecycle.
    
    local UI = __require("Utilities/Instance")
    local Animation = __require("Utilities/Tween")
    local Theme = __require("Core/Theme")
    local Notification = __require("Overlays/Notification")
    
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
    
        -- Includes both visible and queued objects.
    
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
end

-- Module: Core/PopupManager
__modules["Core/PopupManager"] = function()
    
    -- AstralFlow UI | Core/PopupManager.lua
    -- One registry per Library; Popup owns its own ScreenGui and connections.
    
    local Players = game:GetService("Players")
    local Popup = __require("Overlays/Popup")
    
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
    
    function PopupManager.Create(self: Manager, Config: Popup.Config?, DefaultTheme: string): Popup.PopupObject
        assert(not self._destroying, "[AstralFlow] Cannot create a Popup during Popup cleanup")
        assert(Config == nil or type(Config) == "table", "[AstralFlow] Popup config must be a table")
        local Generation = self._generation
        local Settings: Popup.Config = table.clone(Config or {})
        if Settings.Theme == nil then Settings.Theme = DefaultTheme end
        local Object = Popup.new(Settings)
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
end

-- Module: Core/ProgressBarValue
__modules["Core/ProgressBarValue"] = function()
    
    -- AstralFlow UI | Stage 10.5.2 — ProgressBar value model
    local ProgressBarValue = {}
    ProgressBarValue.__index = ProgressBarValue
    
    export type DisplayMode = "Percentage" | "Fraction" | "Value" | "None"
    export type Callback = (number) -> ()
    export type Config = {
        Name: string, Description: string?, Icon: string?,
        Min: number?, Max: number?, Default: number?,
        DisplayMode: DisplayMode?, Suffix: string?, Precision: number?,
        Color: Color3?, Animated: boolean?, AnimationDuration: number?,
        Indeterminate: boolean?, Visible: boolean?, Enabled: boolean?, Callback: Callback?,
    }
    export type Model = typeof(setmetatable({} :: {
        _min: number, _max: number, _default: number, _value: number,
        _displayMode: DisplayMode, _suffix: string, _precision: number,
        _callback: Callback?, _destroyed: boolean,
    }, ProgressBarValue))
    
    local function Finite(Value: any): boolean
        return type(Value)=="number" and Value==Value and math.abs(Value)<math.huge
    end
    local function Number(Value: any): number
        assert(Finite(Value),"[AstralFlow] ProgressBar requires a finite number")
        return Value
    end
    local function SilentFlag(Silent: boolean?)
        assert(Silent==nil or type(Silent)=="boolean","[AstralFlow] Silent must be a boolean")
    end
    local function Range(Min: number,Max: number)
        assert(Finite(Min) and Finite(Max) and Min<Max and Finite(Max-Min),
            "[AstralFlow] ProgressBar requires a finite, increasing range")
    end
    local function Mode(Value: any): DisplayMode
        assert(Value=="Percentage" or Value=="Fraction" or Value=="Value" or Value=="None",
            "[AstralFlow] Invalid ProgressBar DisplayMode")
        return Value
    end
    local function Precision(Value: any): number
        assert(Finite(Value) and Value>=0 and Value<=6 and Value%1==0,
            "[AstralFlow] Precision must be an integer from 0 to 6")
        return Value
    end
    local function Amount(Value: number?): number
        local N=if Value==nil then 1 else Number(Value)
        assert(N>=0,"[AstralFlow] ProgressBar amount must be nonnegative")
        return N
    end
    function ProgressBarValue.ValidateConfig(Config: Config)
        assert(type(Config)=="table" and type(Config.Name)=="string" and #Config.Name>0,
            "[AstralFlow] ProgressBar requires a valid name")
        assert(Config.Description==nil or type(Config.Description)=="string","[AstralFlow] Invalid Description")
        assert(Config.Icon==nil or type(Config.Icon)=="string","[AstralFlow] Invalid Icon")
        assert(Config.Visible==nil or type(Config.Visible)=="boolean","[AstralFlow] Invalid Visible")
        assert(Config.Enabled==nil or type(Config.Enabled)=="boolean","[AstralFlow] Invalid Enabled")
        assert(Config.Callback==nil or type(Config.Callback)=="function","[AstralFlow] Invalid Callback")
        assert(Config.Suffix==nil or type(Config.Suffix)=="string","[AstralFlow] Invalid Suffix")
        assert(Config.Animated==nil or type(Config.Animated)=="boolean","[AstralFlow] Invalid Animated")
        assert(Config.Indeterminate==nil or type(Config.Indeterminate)=="boolean","[AstralFlow] Invalid Indeterminate")
        if Config.Color~=nil then
            local C=Config.Color
            assert(typeof(C)=="Color3" and C.R>=0 and C.R<=1 and C.G>=0 and C.G<=1 and C.B>=0 and C.B<=1,
                "[AstralFlow] Invalid Color")
        end
        if Config.AnimationDuration~=nil then
            assert(Finite(Config.AnimationDuration) and Config.AnimationDuration>=0,
                "[AstralFlow] AnimationDuration must be finite and nonnegative")
        end
        Range(if Config.Min==nil then 0 else Config.Min,if Config.Max==nil then 100 else Config.Max)
        if Config.Default~=nil then Number(Config.Default) end
        if Config.DisplayMode~=nil then Mode(Config.DisplayMode) end
        if Config.Precision~=nil then Precision(Config.Precision) end
    end
    function ProgressBarValue.new(Config: Config): Model
        ProgressBarValue.ValidateConfig(Config)
        local Min,Max=Config.Min or 0,Config.Max or 100
        local Default=math.clamp(Config.Default or Min,Min,Max)
        return setmetatable({
            _min=Min,_max=Max,_default=Default,_value=Default,
            _displayMode=Config.DisplayMode or "Percentage",_suffix=Config.Suffix or "",
            _precision=Config.Precision or 0,_callback=Config.Callback,_destroyed=false,
        },ProgressBarValue)
    end
    function ProgressBarValue.GetValue(self: Model): number return self._value end
    function ProgressBarValue.GetDefault(self: Model): number return self._default end
    function ProgressBarValue.GetRange(self: Model): (number,number) return self._min,self._max end
    function ProgressBarValue.GetProgress(self: Model): number
        return (self._value-self._min)/(self._max-self._min)
    end
    function ProgressBarValue.GetPercentage(self: Model): number return self:GetProgress()*100 end
    function ProgressBarValue.IsComplete(self: Model): boolean return self._value==self._max end
    
    local function Commit(self: Model,Value: number,Silent: boolean?): boolean
        if self._value==Value then return false end
        self._value=Value
        if not Silent and self._callback then
            local Ok,Problem=pcall(self._callback,Value)
            if not Ok then warn("[AstralFlow] ProgressBar Callback failed: "..tostring(Problem)) end
        end
        return true
    end
    function ProgressBarValue.SetValue(self: Model,Value: number,Silent: boolean?): boolean
        if self._destroyed then return false end
        SilentFlag(Silent)
        return Commit(self,math.clamp(Number(Value),self._min,self._max),Silent)
    end
    function ProgressBarValue.Increment(self: Model,Step: number?,Silent: boolean?): boolean
        if self._destroyed then return false end
        SilentFlag(Silent)
        local N=Amount(Step)
        return Commit(self,math.min(self._max,self._value+N),Silent)
    end
    function ProgressBarValue.Decrement(self: Model,Step: number?,Silent: boolean?): boolean
        if self._destroyed then return false end
        SilentFlag(Silent)
        local N=Amount(Step)
        return Commit(self,math.max(self._min,self._value-N),Silent)
    end
    function ProgressBarValue.Reset(self: Model,Silent: boolean?): boolean
        return self:SetValue(self._default,Silent)
    end
    function ProgressBarValue.Complete(self: Model,Silent: boolean?): boolean
        return self:SetValue(self._max,Silent)
    end
    function ProgressBarValue.SetRange(self: Model,Min: number,Max: number,Silent: boolean?): boolean
        if self._destroyed then return false end
        SilentFlag(Silent)
        Range(Min,Max)
        if self._min==Min and self._max==Max then return false end
        self._min,self._max=Min,Max
        -- Keep the original configured default; Reset clamps it to the current range.
        Commit(self,math.clamp(self._value,Min,Max),Silent)
        return true
    end
    function ProgressBarValue.SetProgress(self: Model,Progress: number,Silent: boolean?): boolean
        if self._destroyed then return false end
        SilentFlag(Silent)
        local P=math.clamp(Number(Progress),0,1)
        local V=if P==0 then self._min elseif P==1 then self._max else self._min+(self._max-self._min)*P
        return self:SetValue(V,Silent)
    end
    function ProgressBarValue.SetPercentage(self: Model,Percentage: number,Silent: boolean?): boolean
        if self._destroyed then return false end
        return self:SetProgress(Number(Percentage)/100,Silent)
    end
    function ProgressBarValue.GetDisplayMode(self: Model): DisplayMode return self._displayMode end
    function ProgressBarValue.SetDisplayMode(self: Model,Value: DisplayMode)
        if not self._destroyed then self._displayMode=Mode(Value) end
    end
    function ProgressBarValue.SetSuffix(self: Model,Value: string)
        if self._destroyed then return end
        assert(type(Value)=="string","[AstralFlow] Invalid Suffix")
        self._suffix=Value
    end
    function ProgressBarValue.SetPrecision(self: Model,Value: number)
        if not self._destroyed then self._precision=Precision(Value) end
    end
    function ProgressBarValue.GetDisplayText(self: Model): string
        local function Format(V: number): string
            local Result=string.format("%."..self._precision.."f",V)
            if tonumber(Result)==0 then Result=string.gsub(Result,"^-","") end
            return Result
        end
        if self._displayMode=="None" then return "" end
        if self._displayMode=="Percentage" then return Format(self:GetPercentage()).."%" end
        if self._displayMode=="Fraction" then return Format(self._value).." / "..Format(self._max)..self._suffix end
        return Format(self._value)..self._suffix
    end
    function ProgressBarValue.SetCallback(self: Model,Value: Callback?)
        if self._destroyed then return end
        assert(Value==nil or type(Value)=="function","[AstralFlow] Invalid Callback")
        self._callback=Value
    end
    function ProgressBarValue.Destroy(self: Model)
        self._destroyed=true
        self._callback=nil
    end
    return ProgressBarValue
end

-- Module: Core/Section
__modules["Core/Section"] = function()
    
    -- AstralFlow UI | Core/Section.lua
    
    local UI = __require("Utilities/Instance")
    local Animation = __require("Utilities/Tween")
    local Icons = __require("Utilities/Icons")
    local Theme = __require("Core/Theme")
    local ComponentFactory = __require("Core/ComponentFactory")
    
    local Section = {}
    Section.__index = Section
    
    export type Config = {
        Name: string,
        Icon: string?,
    }
    
    export type SectionObject = typeof(setmetatable({} :: {
        Name: string,
        Icon: string?,
    
        Root: Frame,
        Content: Frame,
        IsDestroyed: boolean,
    
        _header: Frame,
        _title: TextLabel,
        _icon: ImageLabel,
        _divider: Frame,
        _stroke: UIStroke,
    
        _palette: Theme.Palette,
        _componentParent: Instance,
        _componentOwnerKind: string,
        _components: { ComponentObject },
        _nextComponentOrder: number,
        _onDestroyed: (() -> ())?,
    }, Section))
    
    export type ComponentObject = ComponentFactory.ComponentObject
    
    export type ButtonConfig = ComponentFactory.ButtonConfig
    export type ButtonObject = ComponentFactory.ButtonObject
    
    export type ToggleConfig = ComponentFactory.ToggleConfig
    export type ToggleObject = ComponentFactory.ToggleObject
    
    export type SliderConfig = ComponentFactory.SliderConfig
    export type SliderObject = ComponentFactory.SliderObject
    
    export type InputConfig = ComponentFactory.InputConfig
    export type InputObject = ComponentFactory.InputObject
    
    export type DropdownConfig = ComponentFactory.DropdownConfig
    export type DropdownObject = ComponentFactory.DropdownObject
    
    export type LabelConfig = ComponentFactory.LabelConfig
    export type LabelObject = ComponentFactory.LabelObject
    
    export type ParagraphConfig = ComponentFactory.ParagraphConfig
    export type ParagraphObject = ComponentFactory.ParagraphObject
    
    export type DividerConfig = ComponentFactory.DividerConfig
    export type DividerObject = ComponentFactory.DividerObject
    
    export type KeybindConfig = ComponentFactory.KeybindConfig
    export type KeybindObject = ComponentFactory.KeybindObject
    
    export type ColorPickerConfig = ComponentFactory.ColorPickerConfig
    export type ColorPickerObject = ComponentFactory.ColorPickerObject
    
    export type ProgressBarConfig = ComponentFactory.ProgressBarConfig
    export type ProgressBarObject = ComponentFactory.ProgressBarObject
    
    function Section.new(
        Config: Config,
        Parent: Instance,
        Palette: Theme.Palette,
        Order: number
    ): SectionObject
    
        assert(
            type(Config) == "table"
                and type(Config.Name) == "string"
                and #Config.Name > 0,
            "[AstralFlow] Section requires a valid name"
        )
    
        local IconData = Icons.Get(Config.Icon)
        local HasIcon = IconData ~= nil
    
        -- Section container
    
        local Root = UI.Create("Frame", {
            Name = Config.Name .. "Section",
    
            LayoutOrder = Order,
    
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
    
            BackgroundColor3 = Palette.Surface,
            BorderSizePixel = 0,
        }, Parent) :: Frame
    
        UI.Corner(Root, 8)
    
        local Stroke = UI.Stroke(
            Root,
            Palette.Border,
            1,
            0.15
        )
    
        UI.Padding(Root, 12, 12, 10, 12)
    
        UI.List(Root, {
            Padding = UDim.new(0, 8),
            SortOrder = Enum.SortOrder.LayoutOrder,
        })
    
        -- Section header
    
        local Header = UI.Create("Frame", {
            Name = "Header",
            LayoutOrder = 1,
    
            Size = UDim2.new(1, 0, 0, 24),
    
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
        }, Root) :: Frame
    
        -- Lucide icon
    
        local Icon = UI.Create("ImageLabel", {
            Name = "Icon",
    
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 0, 0.5, 0),
            Size = UDim2.fromOffset(18, 18),
    
            BackgroundTransparency = 1,
    
            Image = if IconData
                then IconData.Image
                else "",
    
            ImageRectSize = if IconData
                then IconData.ImageRectSize
                else Vector2.zero,
    
            ImageRectOffset = if IconData
                then IconData.ImageRectOffset
                else Vector2.zero,
    
            ImageColor3 = Palette.Accent,
            ScaleType = Enum.ScaleType.Fit,
            Visible = HasIcon,
        }, Header) :: ImageLabel
    
        -- Section title
    
        local TextOffset = if HasIcon then 26 else 0
    
        local Title = UI.Create("TextLabel", {
            Name = "Title",
    
            Position = UDim2.fromOffset(TextOffset, 0),
            Size = UDim2.new(1, -TextOffset, 1, 0),
    
            BackgroundTransparency = 1,
    
            Text = Config.Name,
            TextColor3 = Palette.Text,
            TextSize = 14,
    
            Font = Enum.Font.GothamMedium,
    
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, Header) :: TextLabel
    
        -- Header separator
    
        local Divider = UI.Create("Frame", {
            Name = "Divider",
            LayoutOrder = 2,
    
            Size = UDim2.new(1, 0, 0, 1),
    
            BackgroundColor3 = Palette.Border,
            BorderSizePixel = 0,
        }, Root) :: Frame
    
        -- Component container
    
        local Content = UI.Create("Frame", {
            Name = "Content",
            LayoutOrder = 3,
    
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
    
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
        }, Root) :: Frame
    
        UI.List(Content, {
            Padding = UDim.new(0, 6),
            SortOrder = Enum.SortOrder.LayoutOrder,
        })
    
        local Self = setmetatable({
            Name = Config.Name,
            Icon = Config.Icon,
    
            Root = Root,
            Content = Content,
            IsDestroyed = false,
    
            _header = Header,
            _title = Title,
            _icon = Icon,
            _divider = Divider,
            _stroke = Stroke,
    
            _palette = Palette,
            _componentParent = Content :: Instance,
            _componentOwnerKind = "section",
            _components = {} :: { ComponentObject },
            _nextComponentOrder = 0,
            _onDestroyed = nil :: (() -> ())?,
        }, Section)
    
        return Self
    end
    
    
    function Section:_applyTheme(Palette: Theme.Palette)
        if self.IsDestroyed then return end
    
        self._palette = Palette
    
        Animation.Play(self.Root, {
            BackgroundColor3 = Palette.Surface,
        }, "Normal")
    
        Animation.Play(self._title, {
            TextColor3 = Palette.Text,
        }, "Normal")
    
        Animation.Play(self._icon, {
            ImageColor3 = Palette.Accent,
        }, "Normal")
    
        Animation.Play(self._divider, {
            BackgroundColor3 = Palette.Border,
        }, "Normal")
    
        Animation.Play(self._stroke, {
            Color = Palette.Border,
        }, "Normal")
    
        -- Propagate the palette to registered components.
    
        for _, Object in table.clone(self._components) do
            if not Object:IsDestroyed() then
                Object:_applyTheme(Palette)
            end
        end
    end
    
    function Section:SetVisible(Visible: boolean)
        if self.IsDestroyed then return end
    
        self.Root.Visible = Visible
    end
    
    function Section:IsVisible(): boolean
        return not self.IsDestroyed
            and self.Root.Visible
    end
    
    function Section:GetPalette(): Theme.Palette
        return table.clone(self._palette)
    end
    
    function Section:_isComponentHostDestroyed(): boolean
        return self.IsDestroyed
    end
    
    -- Both names share the same typed factory with Tab.
    Section.CreateButton = ComponentFactory.CreateButton
    Section.Button = Section.CreateButton
    Section.CreateToggle = ComponentFactory.CreateToggle
    Section.Toggle = Section.CreateToggle
    Section.CreateSlider = ComponentFactory.CreateSlider
    Section.Slider = Section.CreateSlider
    Section.CreateInput = ComponentFactory.CreateInput
    Section.Input = Section.CreateInput
    Section.CreateDropdown = ComponentFactory.CreateDropdown
    Section.Dropdown = Section.CreateDropdown
    Section.CreateLabel = ComponentFactory.CreateLabel
    Section.Label = Section.CreateLabel
    Section.CreateParagraph = ComponentFactory.CreateParagraph
    Section.Paragraph = Section.CreateParagraph
    Section.CreateDivider = ComponentFactory.CreateDivider
    Section.Divider = Section.CreateDivider
    Section.CreateKeybind = ComponentFactory.CreateKeybind
    Section.Keybind = Section.CreateKeybind
    Section.CreateColorPicker = ComponentFactory.CreateColorPicker
    Section.ColorPicker = Section.CreateColorPicker
    Section.CreateProgressBar = ComponentFactory.CreateProgressBar
    Section.ProgressBar = Section.CreateProgressBar
    
    -- Component management
    
    function Section:_registerComponent(
        Object: ComponentObject
    ): ComponentObject
    
        assert(
            not self.IsDestroyed,
            "[AstralFlow] Cannot add a component to a destroyed section"
        )
    
        assert(
            not Object:IsDestroyed(),
            "[AstralFlow] Cannot register a destroyed component"
        )
    
        assert(
            Object._onDestroyed == nil,
            "[AstralFlow] Component is already registered"
        )
    
        assert(
            Object.Root.Parent == self.Content,
            "[AstralFlow] Invalid component parent"
        )
    
        self._nextComponentOrder += 1
    
        Object.Root.LayoutOrder =
            self._nextComponentOrder
    
        table.insert(self._components, Object)
    
        Object._onDestroyed = function()
            self:_detachComponent(Object)
        end
    
        Object:_applyTheme(self._palette)
    
        return Object
    end
    
    function Section:_detachComponent(
        Object: ComponentObject
    )
        local Index = table.find(
            self._components,
            Object
        )
    
        if Index then
            table.remove(self._components, Index)
        end
    
        Object._onDestroyed = nil
    end
    
    function Section:GetComponent(
        Name: string
    ): ComponentObject?
    
        for _, Object in self._components do
            if not Object:IsDestroyed()
                and Object:GetName() == Name
            then
                return Object
            end
        end
    
        return nil
    end
    
    function Section:GetComponents(): { ComponentObject }
        local Components: { ComponentObject } = {}
    
        for _, Object in self._components do
            if not Object:IsDestroyed() then
                table.insert(Components, Object)
            end
        end
    
        return Components
    end
    
    function Section:GetComponentCount(): number
        return #self:GetComponents()
    end
    
    function Section:RemoveComponent(
        Target: string | ComponentObject
    ): boolean
    
        if self.IsDestroyed then
            return false
        end
    
        local Object: ComponentObject?
    
        if type(Target) == "string" then
            Object = self:GetComponent(Target)
        else
            Object = Target
        end
    
        if not Object
            or Object:IsDestroyed()
            or not table.find(self._components, Object)
        then
            return false
        end
    
        Object:Destroy()
    
        return true
    end
    
    function Section:ClearComponents()
        local Snapshot = table.clone(self._components)
    
        table.clear(self._components)
    
        for _, Object in Snapshot do
            Object._onDestroyed = nil
            Object:Destroy()
        end
    
        self._nextComponentOrder = 0
    end
    
    function Section:Destroy()
        if self.IsDestroyed then return end
    
        self.IsDestroyed = true
    
        -- Destroy registered component objects first.
    
        self:ClearComponents()
    
        Animation.Cancel(self.Root)
    
        for _, Descendant in self.Root:GetDescendants() do
            Animation.Cancel(Descendant)
        end
    
        self.Root:Destroy()
        local OnDestroyed = self._onDestroyed
        self._onDestroyed = nil
        if OnDestroyed then OnDestroyed() end
    end
    
    return Section
end

-- Module: Core/Tab
__modules["Core/Tab"] = function()
    
    -- AstralFlow UI | Core/Tab.lua
    
    local UI = __require("Utilities/Instance")
    local Animation = __require("Utilities/Tween")
    local Theme = __require("Core/Theme")
    local Icons = __require("Utilities/Icons")
    local Section = __require("Core/Section")
    local ComponentFactory = __require("Core/ComponentFactory")
    
    local Tab = {}
    Tab.__index = Tab
    
    export type Config = {
        Name: string,
        Icon: string?,
    }
    
    export type SectionConfig = Section.Config
    export type SectionObject = Section.SectionObject
    export type ComponentObject = ComponentFactory.ComponentObject
    export type ButtonConfig = ComponentFactory.ButtonConfig
    export type ButtonObject = ComponentFactory.ButtonObject
    export type ToggleConfig = ComponentFactory.ToggleConfig
    export type ToggleObject = ComponentFactory.ToggleObject
    export type SliderConfig = ComponentFactory.SliderConfig
    export type SliderObject = ComponentFactory.SliderObject
    export type InputConfig = ComponentFactory.InputConfig
    export type InputObject = ComponentFactory.InputObject
    export type DropdownConfig = ComponentFactory.DropdownConfig
    export type DropdownObject = ComponentFactory.DropdownObject
    export type LabelConfig = ComponentFactory.LabelConfig
    export type LabelObject = ComponentFactory.LabelObject
    export type ParagraphConfig = ComponentFactory.ParagraphConfig
    export type ParagraphObject = ComponentFactory.ParagraphObject
    export type DividerConfig = ComponentFactory.DividerConfig
    export type DividerObject = ComponentFactory.DividerObject
    export type KeybindConfig = ComponentFactory.KeybindConfig
    export type KeybindObject = ComponentFactory.KeybindObject
    export type ColorPickerConfig = ComponentFactory.ColorPickerConfig
    export type ColorPickerObject = ComponentFactory.ColorPickerObject
    export type ProgressBarConfig = ComponentFactory.ProgressBarConfig
    export type ProgressBarObject = ComponentFactory.ProgressBarObject
    
    export type TabObject = typeof(setmetatable({} :: {
        Name: string,
        Icon: string?,
        NavigationButton: TextButton,
        Page: ScrollingFrame,
        IsSelected: boolean,
    
        _label: TextLabel,
        _description: TextLabel?,
        _emptyState: Frame?,
        _emptyIcon: ImageLabel?,
        _emptyText: TextLabel?,
        _icon: ImageLabel,
        _indicator: Frame,
        _compact: boolean,
        _hovered: boolean,
        _destroyed: boolean,
        _palette: Theme.Palette,
        _connections: { RBXScriptConnection },
        _sections: { SectionObject },
        _components: { ComponentObject },
        _componentParent: Instance,
        _componentOwnerKind: string,
        _nextContentOrder: number,
        _onDestroyed: (() -> ())?,
        _onDispose: (() -> ())?,
        _onThemeChanged: ((Theme.Palette) -> ())?,
        _onSelectionChanged: ((boolean) -> ())?,
    }, Tab))
    
    function Tab.new(
        Config: Config,
        Sidebar: Instance,
        Content: Instance,
        Palette: Theme.Palette,
        Order: number
    ): TabObject
    
        assert(
            type(Config.Name) == "string"
                and #Config.Name > 0,
            "[AstralFlow] Tab requires a valid name"
        )
    
        local IconData = Icons.Get(Config.Icon)
        local HasIcon = IconData ~= nil
    
        local Button = UI.Create("TextButton", {
            Name = Config.Name .. "Tab",
            LayoutOrder = Order,
    
            Size = UDim2.new(1, 0, 0, 38),
            BackgroundColor3 = Palette.Hover,
            BackgroundTransparency = 1,
    
            Text = "",
            AutoButtonColor = false,
            BorderSizePixel = 0,
        }, Sidebar) :: TextButton
    
        UI.Corner(Button, 7)
    
        local Indicator = UI.Create("Frame", {
            Name = "ActiveIndicator",
    
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 3, 0.5, 0),
            Size = UDim2.fromOffset(3, 0),
    
            BackgroundColor3 = Palette.Accent,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
        }, Button) :: Frame
    
        UI.Corner(Indicator, 2)
    
        
        local Icon = UI.Create("ImageLabel", {
            Name = "Icon",
    
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 14, 0.5, 0),
            Size = UDim2.fromOffset(18, 18),
    
            BackgroundTransparency = 1,
    
            Image = if IconData
                then IconData.Image
                else "",
    
            ImageRectSize = if IconData
                then IconData.ImageRectSize
                else Vector2.zero,
    
            ImageRectOffset = if IconData
                then IconData.ImageRectOffset
                else Vector2.zero,
    
            ImageColor3 = Palette.Muted,
            ScaleType = Enum.ScaleType.Fit,
            Visible = HasIcon,
        }, Button) :: ImageLabel
    
        local TextOffset = if HasIcon then 42 else 15
    
        local Label = UI.Create("TextLabel", {
            Name = "Label",
    
            Position = UDim2.fromOffset(TextOffset, 0),
            Size = UDim2.new(1, -TextOffset - 8, 1, 0),
    
            BackgroundTransparency = 1,
            Text = Config.Name,
            TextColor3 = Palette.Muted,
            TextSize = 13,
    
            Font = Enum.Font.GothamMedium,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }, Button) :: TextLabel
    
        local Page = UI.Create("ScrollingFrame", {
            Name = Config.Name .. "Page",
    
            Size = UDim2.fromScale(1, 1),
    
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
    
            CanvasSize = UDim2.fromOffset(0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
    
            ScrollingDirection = Enum.ScrollingDirection.Y,
            ScrollingEnabled = true,
    
            ScrollBarThickness = 3,
            ScrollBarImageColor3 = Palette.Accent,
            ScrollBarImageTransparency = 0.15,
    
            VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
    
            ClipsDescendants = true,
            Visible = false,
        }, Content) :: ScrollingFrame
    
        Page:SetAttribute("AstralFlowCompact", false)
        UI.Padding(Page, 14, 14, 14, 14)
    
        UI.List(Page, {
            Padding = UDim.new(0, 12),
            SortOrder = Enum.SortOrder.LayoutOrder,
        })
    
        -- A sibling of the scrolling page, not part of its UIListLayout/canvas.
        -- Only the selected, structurally empty tab shows this noninteractive group.
        local EmptyData = Icons.Get("inbox")
        local EmptyState = UI.Create("Frame", {
            Name = Config.Name .. "EmptyState",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.new(1, -24, 0, 84),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Active = false,
            Visible = false,
            ZIndex = 2,
        }, Content) :: Frame
        local EmptyIcon = UI.Create("ImageLabel", {
            Name = "Icon",
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.fromScale(0.5, 0),
            Size = UDim2.fromOffset(34, 34),
            BackgroundTransparency = 1,
            Image = if EmptyData then EmptyData.Image else "",
            ImageRectSize = if EmptyData then EmptyData.ImageRectSize else Vector2.zero,
            ImageRectOffset = if EmptyData then EmptyData.ImageRectOffset else Vector2.zero,
            ImageColor3 = Palette.Muted,
            ScaleType = Enum.ScaleType.Fit,
            Visible = EmptyData ~= nil,
            Active = false,
            ZIndex = 2,
        }, EmptyState) :: ImageLabel
        local EmptyText = UI.Create("TextLabel", {
            Name = "Message",
            Position = UDim2.fromOffset(0, 44),
            Size = UDim2.new(1, 0, 0, 32),
            BackgroundTransparency = 1,
            Text = "This tab is empty",
            TextColor3 = Palette.Muted,
            TextSize = 14,
            Font = Enum.Font.GothamMedium,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Center,
            TextYAlignment = Enum.TextYAlignment.Center,
            Active = false,
            ZIndex = 2,
        }, EmptyState) :: TextLabel
    
        local Self = setmetatable({
            Name = Config.Name,
            Icon = Config.Icon,
    
            NavigationButton = Button,
            Page = Page,
            IsSelected = false,
    
            _label = Label,
            _description = nil :: TextLabel?,
            _emptyState = EmptyState :: Frame?,
            _emptyIcon = EmptyIcon :: ImageLabel?,
            _emptyText = EmptyText :: TextLabel?,
            _icon = Icon,
            _indicator = Indicator,
            _compact = false,
            _hovered = false,
            _destroyed = false,
            _palette = Palette,
            _connections = {} :: { RBXScriptConnection },
            _sections = {} :: { SectionObject },
            _components = {} :: { ComponentObject },
            _componentParent = Page :: Instance,
            _componentOwnerKind = "tab",
            _nextContentOrder = 0,
            _onDestroyed = nil :: (() -> ())?,
            _onDispose = nil :: (() -> ())?,
            _onThemeChanged = nil :: ((Theme.Palette) -> ())?,
            _onSelectionChanged = nil :: ((boolean) -> ())?,
        }, Tab)
    
        table.insert(
            Self._connections,
            Button.MouseEnter:Connect(function()
                if Self._destroyed then return end
    
                Self._hovered = true
                Self:_updateVisual(true)
            end)
        )
    
        table.insert(
            Self._connections,
            Button.MouseLeave:Connect(function()
                if Self._destroyed then return end
    
                Self._hovered = false
                Self:_updateVisual(true)
            end)
        )
    
        table.insert(Self._connections, Page:GetPropertyChangedSignal("Visible"):Connect(function()
            Self:_refreshEmptyState()
        end))
        table.insert(Self._connections, Page.Destroying:Connect(function()
            Self:_disableEmptyState()
        end))
        Self:_updateVisual(false)
        Self:_refreshEmptyState()
    
        return Self
    end
    
    function Tab:_refreshEmptyState()
        local State = self._emptyState
        if self._destroyed or not State then return end
        State.Visible = self.IsSelected and self.Page.Visible
            and #self._sections == 0 and #self._components == 0
        local Icon, Text = self._emptyIcon, self._emptyText
        if Icon then Icon.ImageColor3 = self._palette.Muted end
        if Text then Text.TextColor3 = self._palette.Muted end
    end
    
    -- Home owns its own dashboard, even if its stats and component lists are empty.
    function Tab:_disableEmptyState()
        local State = self._emptyState
        self._emptyState = nil
        self._emptyIcon = nil
        self._emptyText = nil
        if State then State:Destroy() end
    end
    
    -- Optional second line used by the built-in home tab only. Ordinary tabs
    -- keep their existing navigation button dimensions and label positions.
    function Tab:_layoutLabels()
        local Left = if self._icon.Visible then 42 else 15
        local Description = self._description
        if Description then
            self._label.Position = UDim2.new(0, Left, 0.5, -17)
            self._label.Size = UDim2.new(1, -Left - 8, 0, 17)
            Description.Position = UDim2.new(0, Left, 0.5, 0)
            Description.Size = UDim2.new(1, -Left - 8, 0, 14)
        else
            self._label.Position = UDim2.fromOffset(Left, 0)
            self._label.Size = UDim2.new(1, -Left - 8, 1, 0)
        end
    end
    
    -- Internal metadata changes preserve page, registry identity and selection.
    function Tab:_setName(Name: string)
        if self._destroyed then return end
        self.Name = Name
        self.NavigationButton.Name = Name .. "Tab"
        self.Page.Name = Name .. "Page"
        if self._emptyState then self._emptyState.Name = Name .. "EmptyState" end
        self._label.Text = Name
    end
    
    function Tab:_setIcon(Name: string)
        if self._destroyed then return end
        local Data = Icons.Get(Name)
        self.Icon = Name
        self._icon.Image = if Data then Data.Image else ""
        self._icon.ImageRectSize = if Data then Data.ImageRectSize else Vector2.zero
        self._icon.ImageRectOffset = if Data then Data.ImageRectOffset else Vector2.zero
        self._icon.Visible = Data ~= nil
        self:_layoutLabels()
        self:_updateVisual(false)
    end
    
    function Tab:_setDescription(Text: string)
        if self._destroyed then return end
        local Description = self._description
        if Text == "" then
            if Description then
                self._description = nil
                Animation.Cancel(Description)
                Description:Destroy()
            end
        else
            if not Description then
                Description = UI.Create("TextLabel", {
                    Name = "Description",
                    BackgroundTransparency = 1,
                    TextColor3 = self._palette.Muted,
                    TextSize = 11,
                    Font = Enum.Font.Gotham,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    RichText = false,
                    Active = false,
                }, self.NavigationButton) :: TextLabel
                self._description = Description
            end
            Description.Text = Text
        end
        self:_layoutLabels()
    end
    
    -- Reuse the existing button/page; changing navigation direction never
    -- recreates content or changes selection.
    function Tab:_setCompact(Compact: boolean, Width: number)
        if self._destroyed or self._compact == Compact then return end
        self._compact = Compact
        self.Page:SetAttribute("AstralFlowCompact", Compact)
        local Padding = self.Page:FindFirstChildOfClass("UIPadding")
        if Padding then
            local Inset = UDim.new(0, if Compact then 10 else 14)
            Padding.PaddingLeft, Padding.PaddingRight = Inset, Inset
            Padding.PaddingTop, Padding.PaddingBottom = Inset, Inset
        end
        self.NavigationButton.Size = if Compact then UDim2.fromOffset(Width, 44) else UDim2.new(1, 0, 0, 38)
        self._indicator.AnchorPoint = if Compact then Vector2.new(0.5, 1) else Vector2.new(0, 0.5)
        self._indicator.Position = if Compact then UDim2.new(0.5, 0, 1, -3) else UDim2.new(0, 3, 0.5, 0)
        self:_layoutLabels()
        self:_updateVisual(false)
    end
    
    function Tab:_updateVisual(Animated: boolean)
        if self._destroyed then return end
    
        local Palette = self._palette
        local Selected = self.IsSelected
        local Hovered = self._hovered
    
        local BackgroundColor = if Selected
            then Palette.Hover:Lerp(Palette.Accent, 0.08)
            else Palette.Hover
    
        local BackgroundTransparency = if Selected
            then 0
            elseif Hovered then 0.35
            else 1
    
        local TextColor = if Selected or Hovered
            then Palette.Text
            else Palette.Muted
    
        local IconColor = if Selected
            then Palette.Accent
            elseif Hovered then Palette.Text
            else Palette.Muted
    
        local function Apply(
            Object: Instance,
            Properties: Animation.Properties
        )
            if Animated then
                Animation.Play(Object, Properties, "Fast")
            else
                Animation.Cancel(Object)
    
                for Property, Value in pairs(Properties) do
                    (Object :: any)[Property] = Value
                end
            end
        end
    
        Apply(self.NavigationButton, {
            BackgroundColor3 = BackgroundColor,
            BackgroundTransparency = BackgroundTransparency,
        })
    
        Apply(self._label, {
            TextColor3 = TextColor,
        })
    
        Apply(self._icon, {
            ImageColor3 = IconColor,
        })
    
        local Description = self._description
        if Description then
            Apply(Description, {TextColor3 = Palette.Muted})
        end
    
        Apply(self._indicator, {
            BackgroundColor3 = Palette.Accent,
            BackgroundTransparency = if Selected then 0 else 1,
            Size = if self._compact
                then UDim2.fromOffset(if Selected then 24 else 0, 3)
                else UDim2.fromOffset(3, if Selected then 20 else 0),
        })
    end
    
    function Tab:_applyTheme(Palette: Theme.Palette)
        if self._destroyed then return end
    
        self._palette = Palette
    
        self:_updateVisual(true)
        self:_refreshEmptyState()
    
        Animation.Play(self.Page, {
            ScrollBarImageColor3 = Palette.Accent,
        }, "Normal")
    
        self:_cleanupSections()
    
        for _, Object in self._sections do
            Object:_applyTheme(Palette)
        end
        for _, Object in table.clone(self._components) do
            if not Object:IsDestroyed() then Object:_applyTheme(Palette) end
        end
        local OnThemeChanged = self._onThemeChanged
        if OnThemeChanged then OnThemeChanged(Palette) end
    end
    
    function Tab:_setSelected(
        Selected: boolean,
        Palette: Theme.Palette
    )
        if self._destroyed then return end
    
        self.IsSelected = Selected
        local OnSelectionChanged = self._onSelectionChanged
        if OnSelectionChanged then OnSelectionChanged(Selected) else self.Page.Visible = Selected end
        self._palette = Palette
    
        self:_updateVisual(true)
        self:_refreshEmptyState()
    end
    
    function Tab:_cleanupSections()
        for Index = #self._sections, 1, -1 do
            if self._sections[Index].IsDestroyed then
                table.remove(self._sections, Index)
            end
        end
    end
    
    function Tab:CreateSection(
        Config: SectionConfig
    ): SectionObject
    
        assert(
            not self._destroyed,
            "[AstralFlow] Cannot create a section in a destroyed tab"
        )
    
        assert(
            type(Config) == "table"
                and type(Config.Name) == "string"
                and #Config.Name > 0,
            "[AstralFlow] Section requires a valid name"
        )
    
        assert(
            self:GetSection(Config.Name) == nil,
            "[AstralFlow] Section already exists: " .. Config.Name
        )
    
        self._nextContentOrder += 1
    
        local Object = Section.new(
            Config,
            self.Page,
            self._palette,
            self._nextContentOrder
        )
    
        table.insert(self._sections, Object)
        Object._onDestroyed = function()
            local Index = table.find(self._sections, Object)
            if Index then table.remove(self._sections, Index) end
            self:_refreshEmptyState()
        end
        self:_refreshEmptyState()
    
        return Object
    end
    
    -- Short factory alias; sections retain their existing ownership.
    Tab.Section = Tab.CreateSection
    
    function Tab:GetSection(Name: string): SectionObject?
        self:_cleanupSections()
    
        for _, Object in self._sections do
            if Object.Name == Name then
                return Object
            end
        end
    
        return nil
    end
    
    function Tab:GetSections(): { SectionObject }
        self:_cleanupSections()
    
        return table.clone(self._sections)
    end
    
    function Tab:GetSectionCount(): number
        self:_cleanupSections()
    
        return #self._sections
    end
    
    function Tab:RemoveSection(
        Target: string | SectionObject
    ): boolean
    
        self:_cleanupSections()
    
        local Object: SectionObject?
    
        if type(Target) == "string" then
            Object = self:GetSection(Target)
        else
            Object = Target
        end
    
        if not Object then
            return false
        end
    
        local Index = table.find(
            self._sections,
            Object
        )
    
        if not Index then
            return false
        end
    
        table.remove(self._sections, Index)
        Object._onDestroyed = nil
    
        Object:Destroy()
        self:_refreshEmptyState()
    
        return true
    end
    
    function Tab:ClearSections()
        local Sections = table.clone(self._sections)
    
        table.clear(self._sections)
    
        for _, Object in Sections do
            Object._onDestroyed = nil
            Object:Destroy()
        end
    
        if #self._sections == 0 and #self._components == 0 then
            self._nextContentOrder = 0
        end
        self:_refreshEmptyState()
    end
    
    -- Tab-owned components sit directly in Page, not in an invisible Section.
    -- The mixed section/component order is monotonic while either kind remains.
    function Tab:_isComponentHostDestroyed(): boolean
        return self._destroyed
    end
    
    Tab.CreateButton = ComponentFactory.CreateButton
    Tab.Button = Tab.CreateButton
    Tab.CreateToggle = ComponentFactory.CreateToggle
    Tab.Toggle = Tab.CreateToggle
    Tab.CreateSlider = ComponentFactory.CreateSlider
    Tab.Slider = Tab.CreateSlider
    Tab.CreateInput = ComponentFactory.CreateInput
    Tab.Input = Tab.CreateInput
    Tab.CreateDropdown = ComponentFactory.CreateDropdown
    Tab.Dropdown = Tab.CreateDropdown
    Tab.CreateLabel = ComponentFactory.CreateLabel
    Tab.Label = Tab.CreateLabel
    Tab.CreateParagraph = ComponentFactory.CreateParagraph
    Tab.Paragraph = Tab.CreateParagraph
    Tab.CreateDivider = ComponentFactory.CreateDivider
    Tab.Divider = Tab.CreateDivider
    Tab.CreateKeybind = ComponentFactory.CreateKeybind
    Tab.Keybind = Tab.CreateKeybind
    Tab.CreateColorPicker = ComponentFactory.CreateColorPicker
    Tab.ColorPicker = Tab.CreateColorPicker
    Tab.CreateProgressBar = ComponentFactory.CreateProgressBar
    Tab.ProgressBar = Tab.CreateProgressBar
    
    function Tab:_registerComponent(Object: ComponentObject): ComponentObject
        assert(not self._destroyed, "[AstralFlow] Cannot add a component to a destroyed tab")
        assert(not Object:IsDestroyed(), "[AstralFlow] Cannot register a destroyed component")
        assert(Object._onDestroyed == nil, "[AstralFlow] Component is already registered")
        assert(Object.Root.Parent == self.Page, "[AstralFlow] Invalid component parent")
    
        self._nextContentOrder += 1
        Object.Root.LayoutOrder = self._nextContentOrder
        table.insert(self._components, Object)
        Object._onDestroyed = function()
            self:_detachComponent(Object)
        end
        Object:_applyTheme(self._palette)
        self:_refreshEmptyState()
        return Object
    end
    
    function Tab:_detachComponent(Object: ComponentObject)
        local Index = table.find(self._components, Object)
        if Index then table.remove(self._components, Index) end
        Object._onDestroyed = nil
        self:_refreshEmptyState()
    end
    
    -- These methods intentionally inspect direct components only.
    -- Components within sections continue to belong to their respective sections.
    function Tab:GetComponent(Name: string): ComponentObject?
        for _, Object in self._components do
            if not Object:IsDestroyed() and Object:GetName() == Name then return Object end
        end
        return nil
    end
    
    function Tab:GetComponents(): { ComponentObject }
        local Result: { ComponentObject } = {}
        for _, Object in self._components do
            if not Object:IsDestroyed() then table.insert(Result, Object) end
        end
        return Result
    end
    
    function Tab:GetComponentCount(): number
        return #self:GetComponents()
    end
    
    function Tab:RemoveComponent(Target: string | ComponentObject): boolean
        if self._destroyed then return false end
        local Object = if type(Target) == "string" then self:GetComponent(Target) else Target
        if not Object or Object:IsDestroyed() or not table.find(self._components, Object) then return false end
        Object:Destroy()
        return true
    end
    
    function Tab:ClearComponents()
        local Snapshot = table.clone(self._components)
        table.clear(self._components)
        for _, Object in Snapshot do
            Object._onDestroyed = nil
            Object:Destroy()
        end
        if #self._sections == 0 and #self._components == 0 then
            self._nextContentOrder = 0
        end
        self:_refreshEmptyState()
    end
    
    function Tab:IsDestroyed(): boolean
        return self._destroyed
    end
    
    
    function Tab:Destroy()
        if self._destroyed then return end
    
        self._destroyed = true
        self.IsSelected = false
    
        local OnDispose = self._onDispose
        self._onDispose = nil
        self._onThemeChanged = nil
        self._onSelectionChanged = nil
        if OnDispose then OnDispose() end
    
        for _, Connection in self._connections do
            Connection:Disconnect()
        end
    
        table.clear(self._connections)
    
        self:ClearComponents()
        self:ClearSections()
    
        Animation.Cancel(self.NavigationButton)
        Animation.Cancel(self._label)
        if self._description then
            Animation.Cancel(self._description)
            self._description = nil
        end
        Animation.Cancel(self._icon)
        Animation.Cancel(self._indicator)
        Animation.Cancel(self.Page)
    
        self:_disableEmptyState()
        self.NavigationButton:Destroy()
        self.Page:Destroy()
    
        local OnDestroyed = self._onDestroyed
        self._onDestroyed = nil
    
        if OnDestroyed then
            OnDestroyed()
        end
    end
    
    return Tab
end

-- Module: Core/Theme
__modules["Core/Theme"] = function()
    
    -- AstralFlow UI | Core/Theme.lua
    
    local Dark = __require("Themes/Dark")
    local Light = __require("Themes/Light")
    local Midnight = __require("Themes/Midnight")
    local AMOLED = __require("Themes/AMOLED")
    local Nord = __require("Themes/Nord")
    local Rose = __require("Themes/Rose")
    local Ocean = __require("Themes/Ocean")
    local Forest = __require("Themes/Forest")
    local Obsidian = __require("Themes/Obsidian")
    local ObsidianCyan = __require("Themes/ObsidianCyan")
    
    local Theme = {}
    
    export type Palette = {
        [string]: Color3
    }
    
    -- Canonical schema, independent of any particular built-in palette.
    local Tokens: { [string]: boolean } = table.freeze({
        Background = true,
        Surface = true,
        Header = true,
        Border = true,
        Text = true,
        Muted = true,
        Accent = true,
        Hover = true,
        Input = true,
        AccentText = true,
        Success = true,
        Warning = true,
        Error = true,
    })
    
    local function IsFinite(Value: number): boolean
        return Value == Value and math.abs(Value) < math.huge
    end
    
    local function IsColor(Value: any): boolean
        return typeof(Value) == "Color3"
            and IsFinite(Value.R)
            and IsFinite(Value.G)
            and IsFinite(Value.B)
    end
    
    local function ValidateColors(Colors: any, Complete: boolean, CopyInto: Palette?)
        assert(type(Colors) == "table", "[AstralFlow] Colors must be a table")
    
        -- Read only stored entries and never invoke caller-defined metamethods.
        -- In particular, formatting a non-string key with tostring could invoke
        -- __tostring before validation rejects it.
        for Key, Value in next, Colors do
            assert(type(Key) == "string",
                "[AstralFlow] Unknown theme token: non-string key (" .. type(Key) .. ")")
            assert(Tokens[Key] == true, "[AstralFlow] Unknown theme token: " .. Key)
            assert(IsColor(Value), "[AstralFlow] Invalid color: " .. Key)
    
            if CopyInto then
                CopyInto[Key] = Value
            end
        end
    
        if Complete then
            for Key in pairs(Tokens) do
                assert(rawget(Colors, Key) ~= nil,
                    "[AstralFlow] Missing theme token: " .. Key)
            end
        end
    end
    
    local function IsName(Name: any): boolean
        return type(Name) == "string" and string.find(Name, "%S") ~= nil
    end
    
    -- Fail immediately if a built-in palette drifts from the shared schema.
    ValidateColors(Dark, true)
    ValidateColors(Light, true)
    ValidateColors(Midnight, true)
    ValidateColors(AMOLED, true)
    ValidateColors(Nord, true)
    ValidateColors(Rose, true)
    ValidateColors(Ocean, true)
    ValidateColors(Forest, true)
    ValidateColors(Obsidian, true)
    ValidateColors(ObsidianCyan, true)
    
    local Registry: { [string]: Palette } = {
        Dark = Dark,
        Light = Light,
        Midnight = Midnight,
        AMOLED = AMOLED,
        Nord = Nord,
        Rose = Rose,
        Ocean = Ocean,
        Forest = Forest,
        Obsidian = Obsidian,
        ["Obsidian Cyan"] = ObsidianCyan,
    }
    
    function Theme.Exists(Name: string): boolean
        return IsName(Name) and Registry[Name] ~= nil
    end
    
    function Theme.Get(Name: string?): Palette
        local ThemeName = if Name == nil then "Dark" else Name
        assert(IsName(ThemeName), "[AstralFlow] Invalid theme name")
        local Palette = Registry[ThemeName]
    
        assert(
            Palette,
            "[AstralFlow] Unknown theme: " .. ThemeName
        )
    
        return table.clone(Palette)
    end
    
    function Theme.Resolve(
        Name: string?,
        Accent: Color3?
    ): Palette
        local Palette = Theme.Get(Name)
    
        if Accent ~= nil then
            assert(
                typeof(Accent) == "Color3",
                "[AstralFlow] Accent must be a Color3"
            )
            assert(IsColor(Accent), "[AstralFlow] Accent must contain finite color channels")
            Palette.Accent = Accent
        end
    
        return Palette
    end
    
    function Theme.Register(
        Name: string,
        Colors: Palette,
        BaseTheme: string?
    )
        assert(IsName(Name), "[AstralFlow] Invalid theme name")
    
        assert(
            not Theme.Exists(Name),
            "[AstralFlow] Theme already exists: " .. Name
        )
    
        -- A parent must already exist. Resolve to a complete snapshot, not a
        -- live parent reference, so inheritance cannot introduce a cycle.
        local ParentName = if BaseTheme == nil then "Dark" else BaseTheme
        assert(IsName(ParentName), "[AstralFlow] Invalid base theme name")
        assert(ParentName ~= Name, "[AstralFlow] A theme cannot inherit from itself")
        assert(Theme.Exists(ParentName), "[AstralFlow] Unknown base theme: " .. ParentName)
    
        -- Validate and copy actual overrides into a private parent snapshot.
        -- Publish only after every override and the complete palette are valid.
        local Palette = Theme.Get(ParentName)
        ValidateColors(Colors, false, Palette)
        ValidateColors(Palette, true)
        Registry[Name] = table.freeze(Palette)
    end
    
    function Theme.GetNames(): { string }
        local Names: { string } = {}
    
        for Name in pairs(Registry) do
            table.insert(Names, Name)
        end
    
        table.sort(Names)
        return Names
    end
    
    return Theme
end

-- Module: Core/Window
__modules["Core/Window"] = function()
    
    -- AstralFlow UI | Core/Window.lua
    -- A Studio-compatible, self-contained window shell.
    -- Navigation, components, and theme controllers are integrated in later milestones.
    
    local UserInputService = game:GetService("UserInputService")
    
    local Animation = __require("Utilities/Tween")
    local UI = __require("Utilities/Instance")
    local Theme = __require("Core/Theme")
    local Icons = __require("Utilities/Icons")
    local Navigation = __require("Core/Navigation")
    local HomeTab = __require("Core/HomeTab")
    local LoadingConfiguration = __require("Loading/Configuration")
    local LoadingScreen = __require("Loading/LoadingScreen")
    local FloatingToggle = __require("Core/FloatingToggle")
    local KeybindValue = __require("Core/KeybindValue")
    local KeybindManager = __require("Core/KeybindManager")
    local InteractionManager=__require("Core/InteractionManager")
    local NotificationManager = __require("Core/NotificationManager")
    
    local DialogOverlay = __require("Overlays/Dialog")
    
    local Window = {}
    Window.__index = Window
    
    export type Config = {
        Title: string?,
        Subtitle: string?,
        Icon: string?,
        ToggleKey: Enum.KeyCode?,
        Parent: Instance?,
        Size: Vector2?,
        MinSize: Vector2?,
        MaxSize: Vector2?,
        Responsive: boolean?,
        FloatingToggle: FloatingToggle.Config?,
        Home: HomeTab.Config?,
        Loading: LoadingConfiguration.Config?,
        HomeTab: HomeTab.Config?,
        Accent: Color3?,
        Theme: string?,
        MaxVisibleNotifications: number?,
    }
    
    export type LoadingConfig = LoadingConfiguration.Config
    export type LoadingOptions = LoadingConfiguration.Options
    export type LoadingObject = LoadingScreen.PublicObject
    export type HomeConfig = HomeTab.Config
    export type HomeOptions = HomeTab.Options
    export type HomeSettings = HomeTab.Settings
    export type HomeStat = HomeTab.Stat
    export type HomePageConfig = HomeTab.Page
    export type HomeEntryConfig = HomeTab.Entry
    export type HomeTabConfig = HomeTab.Config
    export type HomeTabOptions = HomeTab.Options
    export type FloatingToggleConfig = FloatingToggle.Config
    export type FloatingToggleOptions = FloatingToggle.Options
    export type FloatingToggleSettings = FloatingToggle.Settings
    export type TabConfig = Navigation.TabConfig
    export type NotificationConfig = NotificationManager.NotificationConfig
    
    export type NotificationObject = NotificationManager.NotificationObject
    export type DialogConfig = DialogOverlay.Config
    export type DialogObject = DialogOverlay.DialogObject
    
    type TabObject = Navigation.TabObject
    type NavigationObject = Navigation.NavigationObject
    export type NotificationAPI = {
        Notify: (NotificationConfig?) -> NotificationObject,
        GetNotifications: () -> { NotificationObject },
        GetNotificationCount: () -> number,
        ClearNotifications: () -> (),
        SetMaxVisibleNotifications: (number) -> (),
        GetMaxVisibleNotifications: () -> number,
        GetVisibleNotifications: () -> { NotificationObject },
        GetVisibleNotificationCount: () -> number,
        GetQueuedNotifications: () -> { NotificationObject },
        GetQueuedNotificationCount: () -> number,
    }
    
    export type WindowObject = typeof(setmetatable({} :: {
    	Gui: ScreenGui,
    	Root: Frame,
    	Content: Frame,
    	Sidebar: Frame,
    	IsMinimized: boolean,
    	IsMaximized: boolean,
    	IsClosed: boolean,
    	_connections: { RBXScriptConnection },
    	_normalPosition: UDim2,
    	_normalSize: UDim2,
        _responsive: boolean,
        _compact: boolean,
        _floatingToggle: FloatingToggle.FloatingToggleObject?,
        _loading: LoadingScreen.LoadingObject?,
        _loadingPending: boolean,
        _startupReady: boolean,
        _loadingConnections: {RBXScriptConnection},
        _floatingToggleSettings: FloatingToggle.Settings,
        _savedFloatingTogglePosition: Vector2?,
        _preferredNormalPosition: UDim2,
        _preferredNormalSize: UDim2,
        _lastViewport: Vector2,
        _viewportConnection: RBXScriptConnection?,
        _geometryTarget: {Position: UDim2, Size: UDim2}?,
    	_minimumSize: Vector2,
    	_maximumSize: Vector2?,
    	_collapsedHeight: number,
    	_resizeHandle: TextButton,
    	_minimizeButton: TextButton,
    	_maximizeButton: TextButton,
    	_titleBar: Frame,
        _controlsFrame: Frame,
        _titleIcon: ImageLabel,
        _iconName: string?,
        _toggleKey: Enum.KeyCode?,
    	_title: TextLabel,
    	_subtitle: TextLabel,
    	_themeName: string,
    	_palette: Theme.Palette,
    	_accentOverride: Color3?,
    
    	_rootStroke: UIStroke,
    	_headerBottom: Frame,
    	_separator: Frame,
    
    	_controls: { TextButton },
    	_hovered: { [TextButton]: boolean },
    	_body: Frame,
    	_navigation: NavigationObject,
        _homeTab: HomeTab.HomeTabObject?,
    	_notificationAPI: NotificationAPI,
    	_activeDialog: DialogObject?,
    	_dialogTransition: boolean,
    	_cancelGesture: () -> (),
        _onClosed: (() -> ())?,
    }, Window))
    
    local HEADER_HEIGHT = 54
    local COMPACT_BREAKPOINT = 560
    local COMPACT_NAV_HEIGHT = 60
    local SIDEBAR_WIDTH = 180
    local DEFAULT_SIZE = Vector2.new(680, 440)
    local DEFAULT_MIN = Vector2.new(430, 300)
    
    -- Validate before creating GUI instances or registering keybinds.
    local function ValidateSize(Value: any, Name: string): Vector2
        assert(typeof(Value) == "Vector2", "[AstralFlow] Window " .. Name .. " must be a Vector2")
        assert(
            Value.X > 0 and Value.X < math.huge and Value.Y > 0 and Value.Y < math.huge,
            "[AstralFlow] Window " .. Name .. " dimensions must be finite and positive"
        )
        return Value
    end
    
    local function ValidateConstraints(MinSize: any, MaxSize: any): (Vector2, Vector2?)
        local Minimum = ValidateSize(MinSize, "MinSize")
        local Maximum = if MaxSize == nil then nil else ValidateSize(MaxSize, "MaxSize")
        if Maximum then
            assert(Maximum.X >= Minimum.X and Maximum.Y >= Minimum.Y,
                "[AstralFlow] Window MaxSize must be at least MinSize on both axes")
        end
        return Minimum, Maximum
    end
    
    local function ResolveSizeConfig(Config: Config): (Vector2, Vector2, Vector2?)
        local Minimum, Maximum = ValidateConstraints(
            if Config.MinSize == nil then DEFAULT_MIN else Config.MinSize, Config.MaxSize)
        local Requested = if Config.Size == nil then DEFAULT_SIZE else ValidateSize(Config.Size, "Size")
    
        local Size = Vector2.new(
            math.clamp(Requested.X, Minimum.X, if Maximum then Maximum.X else math.huge),
            math.clamp(Requested.Y, Minimum.Y, if Maximum then Maximum.Y else math.huge)
        )
        return Size, Minimum, Maximum
    end
    
    
    local make = UI.Create
    local corner = UI.Corner
    
    local function controlButton(
    	parent: Instance,
    	symbol: string,
    	order: number,
    	palette: Theme.Palette
    ): TextButton
    
    	local button = make("TextButton", {
    		Name = "WindowControl" .. order,
    		LayoutOrder = order,
    		Size = UDim2.fromOffset(30, 30),
    
    		BackgroundColor3 = palette.Hover,
    		BackgroundTransparency = 1,
    
    		Text = symbol,
    		TextColor3 = palette.Muted,
    		TextSize = 18,
    
    		Font = Enum.Font.GothamMedium,
    		AutoButtonColor = false,
    		BorderSizePixel = 0,
    		ZIndex = 12,
    	}, parent) :: TextButton
    
    	corner(button, 7)
    
    	return button
    end
    
    local function clampToViewport(position: Vector2, size: Vector2, viewport: Vector2): Vector2
    	return Vector2.new(
    		math.clamp(position.X, 0, math.max(0, viewport.X - math.min(size.X, viewport.X))),
    		math.clamp(position.Y, 0, math.max(0, viewport.Y - math.min(size.Y, viewport.Y)))
    	)
    end
    
    -- The viewport is the hard upper bound for an interactive resize.
    -- When the available area is smaller than the configured minimum,
    -- temporarily lower the effective minimum without changing configuration.
    local function ClampResizeAxis(Requested: number, Minimum: number, Maximum: number?, Available: number): number
        local Upper = math.min(math.max(1, Available), Maximum or math.huge)
        local Lower = math.min(Minimum, Upper)
        return math.clamp(Requested, Lower, Upper)
    end
    
    -- A camera may temporarily have no valid viewport during initialization.
    local function CurrentViewport(): Vector2
        local Camera = workspace.CurrentCamera
        if Camera then
            local Size = Camera.ViewportSize
            if Size.X > 0 and Size.Y > 0 then return Size end
        end
        return Vector2.new(1280, 720)
    end
    
    local function ConstrainSize(Requested: Vector2, Minimum: Vector2, Maximum: Vector2?): Vector2
        return Vector2.new(
            math.clamp(Requested.X, Minimum.X, if Maximum then Maximum.X else math.huge),
            math.clamp(Requested.Y, Minimum.Y, if Maximum then Maximum.Y else math.huge)
        )
    end
    
    local function FitSize(Requested: Vector2, Minimum: Vector2, Maximum: Vector2?, Viewport: Vector2): Vector2
        return Vector2.new(
            ClampResizeAxis(Requested.X, Minimum.X, if Maximum then Maximum.X else nil, Viewport.X),
            ClampResizeAxis(Requested.Y, Minimum.Y, if Maximum then Maximum.Y else nil, Viewport.Y)
        )
    end
    
    local function OffsetVector(Value: UDim2): Vector2
        return Vector2.new(Value.X.Offset, Value.Y.Offset)
    end
    
    function Window:_connect(signal: RBXScriptSignal, fn: (...any) -> ())
    	table.insert(self._connections, signal:Connect(fn))
    end
    
    function Window:_tween(instance: Instance, properties: { [string]: any })
    	return Animation.Play(instance, properties, "Normal")
    end
    
    function Window:_viewport(): Vector2
        return CurrentViewport()
    end
    
    -- Layout follows the displayed width, not the input device or orientation.
    -- Pages, components, and selected tabs retain their original identity.
    function Window:_updateResponsiveLayout(): boolean
        if self.IsClosed then return false end
        local Compact = self._responsive and self.Root.Size.X.Offset < COMPACT_BREAKPOINT
        if self._compact == Compact then return false end
        self._compact = Compact
        self.Root:SetAttribute("AstralFlowCompact", Compact)
        self._controlsFrame.Size = UDim2.fromOffset(if Compact then 144 else 102, if Compact then 44 else 30)
        self._controlsFrame.Position = UDim2.new(1, if Compact then -10 else -15, 0, HEADER_HEIGHT / 2)
        for _, Button in self._controls do
            Button.Size = if Compact then UDim2.fromOffset(44, 44) else UDim2.fromOffset(30, 30)
        end
        self._resizeHandle.Size = if Compact then UDim2.fromOffset(40, 40) else UDim2.fromOffset(22, 22)
        self:SetIcon(self._iconName)
        self.Sidebar.Size = if Compact then UDim2.new(1, 0, 0, COMPACT_NAV_HEIGHT)
            else UDim2.new(0, SIDEBAR_WIDTH, 1, 0)
        self._separator.Position = if Compact then UDim2.new(0, 0, 1, -1) else UDim2.new(1, -1, 0, 0)
        self._separator.Size = if Compact then UDim2.new(1, 0, 0, 1) else UDim2.new(0, 1, 1, 0)
        self.Content.Position = if Compact then UDim2.fromOffset(0, COMPACT_NAV_HEIGHT)
            else UDim2.fromOffset(SIDEBAR_WIDTH, 0)
        self.Content.Size = if Compact then UDim2.new(1, 0, 1, -COMPACT_NAV_HEIGHT)
            else UDim2.new(1, -SIDEBAR_WIDTH, 1, 0)
        self._navigation:_setCompact(Compact)
        return true
    end
    
    function Window:_applyBounds()
    	if self.IsClosed or self.IsMaximized then
    		return
    	end
    	local viewport = self:_viewport()
    	local targetSize = self.Root.AbsoluteSize
    	local targetPos = Vector2.new(
    		self.Root.Position.X.Offset,
    		self.Root.Position.Y.Offset
    	)
    	local bounded = clampToViewport(targetPos, targetSize, viewport)
    	self.Root.Position = UDim2.fromOffset(bounded.X, bounded.Y)
    end
    
    function Window:_rememberNormal()
    	if not self.IsMaximized and not self.IsMinimized then
    		self._normalPosition = self.Root.Position
    		self._normalSize = self.Root.Size
            self._preferredNormalPosition = self._normalPosition
            self._preferredNormalSize = self._normalSize
    	end
    end
    
    function Window:CreateTab(Config: TabConfig): TabObject
        assert(
            not self.IsClosed,
            "[AstralFlow] Cannot create a tab in a closed window"
        )
    
        return self._navigation:CreateTab(Config)
    end
    
    -- Short factory alias; retains normal navigation registration.
    Window.Tab = Window.CreateTab
    
    function Window:GetTab(Name: string): TabObject?
        return self._navigation:GetTab(Name)
    end
    
    function Window:GetTabs(): { TabObject }
        return self._navigation:GetTabs()
    end
    
    function Window:GetActiveTab(): TabObject?
        return self._navigation:GetActiveTab()
    end
    
    function Window:SelectTab(Target: string | TabObject)
        if self.IsClosed then return end
    
        self._navigation:SelectTab(Target)
    end
    
    function Window:GetTabCount(): number
        return self._navigation:GetTabCount()
    end
    
    function Window:RemoveTab(
        Target: string | TabObject
    ): boolean
    
        if self.IsClosed then
            return false
        end
    
        return self._navigation:RemoveTab(Target)
    end
    
    function Window:ClearTabs()
        if self.IsClosed then return end
    
        self._navigation:ClearTabs()
    end
    
    -- Home API. The Home tab is still owned by the normal navigation registry.
    -- These methods never create, resurrect, or show a window or a removed tab.
    function Window:GetHomeTab(): TabObject?
        if self.IsClosed then return nil end
        local Controller = self._homeTab
        return if Controller then Controller:GetTab() else nil
    end
    
    function Window:HasHomeTab(): boolean
        return self:GetHomeTab() ~= nil
    end
    
    function Window:SelectHomeTab(): boolean
        local Object = self:GetHomeTab()
        if not Object then return false end
        self:SelectTab(Object)
        return true
    end
    
    function Window:GetHomeConfig(): HomeSettings?
        if self.IsClosed then return nil end
        local Controller = self._homeTab
        return if Controller then Controller:GetConfig() else nil
    end
    
    -- Home configuration setters are inert when Home is disabled or removed.
    function Window:_setHomeOption(Key: HomeTab.CustomizationKey, Value: string): boolean
        if self.IsClosed then return false end
        local Controller = self._homeTab
        return if Controller then Controller:_setOption(Key, Value, self._navigation) else false
    end
    
    function Window:_getHomeOption(Key: HomeTab.CustomizationKey): string?
        if self.IsClosed then return nil end
        local Controller = self._homeTab
        return if Controller then Controller:_getOption(Key) else nil
    end
    
    function Window:SetHomeName(Value: string): boolean
        return self:_setHomeOption("Name", Value)
    end
    
    function Window:GetHomeName(): string?
        return self:_getHomeOption("Name")
    end
    
    function Window:SetHomeDescription(Value: string): boolean
        return self:_setHomeOption("Desc", Value)
    end
    
    function Window:GetHomeDescription(): string?
        return self:_getHomeOption("Desc")
    end
    
    function Window:SetHomeIcon(Value: string): boolean
        return self:_setHomeOption("Icon", Value)
    end
    
    function Window:GetHomeIcon(): string?
        return self:_getHomeOption("Icon")
    end
    
    function Window:SetHomeWelcome(Value: string): boolean
        return self:_setHomeOption("Welcome", Value)
    end
    
    function Window:GetHomeWelcome(): string?
        return self:_getHomeOption("Welcome")
    end
    
    function Window:SetHomeGreeting(Value: string): boolean
        return self:_setHomeOption("Greeting", Value)
    end
    
    function Window:GetHomeGreeting(): string?
        return self:_getHomeOption("Greeting")
    end
    
    function Window:SetHomeSectionName(Value: string): boolean
        return self:_setHomeOption("SectionName", Value)
    end
    
    function Window:GetHomeSectionName(): string?
        return self:_getHomeOption("SectionName")
    end
    
    function Window:SetHomeTimeFormat(Value: string): boolean
        return self:_setHomeOption("TimeFormat", Value)
    end
    
    function Window:GetHomeTimeFormat(): string?
        return self:_getHomeOption("TimeFormat")
    end
    
    function Window:SetHomeStatVisible(Key: HomeStat, Visible: boolean): boolean
        if self.IsClosed then return false end
        local Controller = self._homeTab
        return if Controller then Controller:_setStatVisible(Key, Visible) else false
    end
    
    function Window:IsHomeStatVisible(Key: HomeStat): boolean
        if self.IsClosed then return false end
        local Controller = self._homeTab
        return if Controller then Controller:_isStatVisible(Key) else false
    end
    
    function Window:GetVisibleHomeStats(): {HomeStat}
        if self.IsClosed then return {} end
        local Controller = self._homeTab
        return if Controller then Controller:_getVisibleStats() else {}
    end
    
    -- Dialog API
    
    function Window:GetActiveDialog(): DialogObject?
        local Object = self._activeDialog
        if Object and not Object:IsDestroyed() then
            return Object
        end
        return nil
    end
    
    function Window:HasActiveDialog(): boolean
        return self:GetActiveDialog() ~= nil
    end
    
    function Window:_isModalLocked(): boolean
        return self._dialogTransition or self:HasActiveDialog()
    end
    
    function Window:_disposeActiveDialog(Reason: DialogOverlay.CloseReason)
        local Object = self:GetActiveDialog()
        if Object then
            Object:_dispose(Reason, true)
        end
    end
    
    function Window:Dialog(Settings: DialogConfig?): DialogObject
        assert(not self.IsClosed, "[AstralFlow] Cannot open a dialog in a closed window")
        assert(not self.IsMinimized, "[AstralFlow] Cannot open a dialog in a minimized window")
        assert(self:IsVisible(), "[AstralFlow] Cannot open a dialog in a hidden window")
        assert(not self._dialogTransition, "[AstralFlow] Dialog transition already in progress")
    
        -- Validate before replacing the old modal.
        local Resolved = DialogOverlay.ResolveConfig(Settings)
        self._dialogTransition = true
        KeybindManager._cancelRecording()
        self._cancelGesture()
    
        local Success, Result = pcall(function()
            self:_disposeActiveDialog("Replaced")
            assert(not self.IsClosed and not self.IsMinimized and self:IsVisible(),
                "[AstralFlow] Window became unavailable during dialog replacement")
    
            local Object = DialogOverlay._newResolved(Resolved, self._palette, self.Root)
            if self.IsClosed or self.IsMinimized or not self:IsVisible() or Object:IsDestroyed() then
                Object:Destroy()
                error("[AstralFlow] Window became unavailable during dialog creation")
            end
            self._activeDialog = Object
            Object._onDestroyed = function()
                if self._activeDialog == Object then
                    self._activeDialog = nil
                end
            end
            return Object
        end)
    
        self._dialogTransition = false
        if not Success then
            error(Result, 2)
        end
        return Result
    end
    
    function Window:DismissDialog(): boolean
        local Object = self:GetActiveDialog()
        if not Object then return false end
        return Object:Dismiss()
    end
    
    
    -- Notification API
    
    function Window:Notify(
        Config: NotificationConfig?
    ): NotificationObject
    
        assert(
            not self.IsClosed,
            "[AstralFlow] Cannot create a notification in a closed window"
        )
    
        return self._notificationAPI.Notify(Config)
    end
    
    function Window:GetNotifications(): { NotificationObject }
        return self._notificationAPI.GetNotifications()
    end
    
    function Window:GetNotificationCount(): number
        return self._notificationAPI.GetNotificationCount()
    end
    
    function Window:ClearNotifications()
        if self.IsClosed then
            return
        end
    
        self._notificationAPI.ClearNotifications()
    end
    
    function Window:SetMaxVisibleNotifications(Value: number)
        if self.IsClosed then
            return
        end
    
        self._notificationAPI.SetMaxVisibleNotifications(
            Value
        )
    end
    
    function Window:GetMaxVisibleNotifications(): number
        return self._notificationAPI.GetMaxVisibleNotifications()
    end
    
    function Window:GetVisibleNotifications(): { NotificationObject }
        return self._notificationAPI.GetVisibleNotifications()
    end
    
    function Window:GetVisibleNotificationCount(): number
        return self._notificationAPI.GetVisibleNotificationCount()
    end
    
    function Window:GetQueuedNotifications(): { NotificationObject }
        return self._notificationAPI.GetQueuedNotifications()
    end
    
    function Window:GetQueuedNotificationCount(): number
        return self._notificationAPI.GetQueuedNotificationCount()
    end
    
    function Window:SetTitle(title: string)
    	assert(type(title) == "string", "Window:SetTitle expects a string")
    	if not self.IsClosed then
    		self._title.Text = title
    	end
    end
    
    
    -- Optional top-left title-bar icon; uses the same icon resolver as components.
    function Window:GetIcon(): string?
        return self._iconName
    end
    
    function Window:SetIcon(Name: string?)
        if self.IsClosed then return end
        assert(Name == nil or type(Name) == "string", "[AstralFlow] Window Icon must be a string or nil")
        local Data = Icons.Get(Name)
        self._iconName = Name
        self._titleIcon.Image = if Data then Data.Image else ""
        self._titleIcon.ImageRectSize = if Data then Data.ImageRectSize else Vector2.zero
        self._titleIcon.ImageRectOffset = if Data then Data.ImageRectOffset else Vector2.zero
        self._titleIcon.Visible = Data ~= nil
        local Left = if Data then 54 else 20
        self._title.Position = UDim2.fromOffset(Left, 8)
        self._subtitle.Position = UDim2.fromOffset(Left, 29)
        local Reserved = if self._compact then 184 else 166
        self._title.Size = UDim2.new(1, -Reserved - (Left - 20), 0, 22)
        self._subtitle.Size = UDim2.new(1, -Reserved - (Left - 20), 0, 14)
        self._title.TextTruncate = if self._compact then Enum.TextTruncate.AtEnd else Enum.TextTruncate.None
        self._subtitle.TextTruncate = self._title.TextTruncate
    end
    
    function Window:_updateControl(
    	button: TextButton,
    	animated: boolean
    )
    	local palette = self._palette
    	local hovered = self._hovered[button] == true
    
    	local properties = {
    		BackgroundColor3 = palette.Hover,
    		BackgroundTransparency = if hovered then 0 else 1,
    		TextColor3 = if hovered
    			then palette.Text
    			else palette.Muted,
    	}
    
    	if animated then
    		Animation.Play(button, properties, "Fast")
    	else
    		Animation.Cancel(button)
    
    		button.BackgroundColor3 = properties.BackgroundColor3
    		button.BackgroundTransparency = properties.BackgroundTransparency
    		button.TextColor3 = properties.TextColor3
    	end
    end
    
    function Window:_applyTheme()
    	if self.IsClosed then
    		return
    	end
    
    	local palette = self._palette
        if self._floatingToggle then self._floatingToggle:SetPalette(palette) end
        if self._loading then self._loading:_applyTheme(palette) end
    
        Animation.Play(self._titleIcon, {ImageColor3 = palette.Accent}, "Normal")
    	Animation.Play(self.Root, {
    		BackgroundColor3 = palette.Background,
    	}, "Normal")
    
    	Animation.Play(self._titleBar, {
    		BackgroundColor3 = palette.Header,
    	}, "Normal")
    
    	Animation.Play(self._headerBottom, {
    		BackgroundColor3 = palette.Header,
    	}, "Normal")
    
    	Animation.Play(self.Sidebar, {
    		BackgroundColor3 = palette.Surface,
    	}, "Normal")
    
    	Animation.Play(self._separator, {
    		BackgroundColor3 = palette.Border,
    	}, "Normal")
    
    	Animation.Play(self._title, {
    		TextColor3 = palette.Text,
    	}, "Normal")
    
    	Animation.Play(self._subtitle, {
    		TextColor3 = palette.Muted,
    	}, "Normal")
    
    	Animation.Play(self._resizeHandle, {
    		TextColor3 = palette.Muted,
    	}, "Normal")
    
    	Animation.Play(self._rootStroke, {
    		Color = palette.Accent:Lerp(palette.Border, 0.7),
    	}, "Normal")
    
    	for _, button in self._controls do
    		self:_updateControl(button, true)
    	end
    	self._navigation:SetPalette(palette)
    
    	local DialogObject = self:GetActiveDialog()
    	if DialogObject then DialogObject:_applyTheme(palette) end
    end
    
    function Window:SetTheme(name: string)
    	if self.IsClosed then
    		return
    	end
    
    	local palette = Theme.Resolve(
    		name,
    		self._accentOverride
    	)
    
    	self._themeName = name
    	self._palette = palette
    
    	self:_applyTheme()
    end
    
    function Window:GetTheme(): string
    	return self._themeName
    end
    
    function Window:GetPalette(): Theme.Palette
    	return table.clone(self._palette)
    end
    
    function Window:SetAccent(accent: Color3)
    	assert(
    		typeof(accent) == "Color3",
    		"Window:SetAccent expects a Color3"
    	)
    
    	if self.IsClosed then
    		return
    	end
    
    	self._accentOverride = accent
    	self._palette.Accent = accent
    
    	self:_applyTheme()
    end
    
    function Window:ResetAccent()
    	if self.IsClosed then
    		return
    	end
    
    	self._accentOverride = nil
    	self._palette = Theme.Get(self._themeName)
    
    	self:_applyTheme()
    end
    
    
    -- Floating-toggle settings are retained even when no pill is mounted.
    function Window:_mountFloatingToggle()
        if self.IsClosed or self:_isLoading() then return end
        if self._floatingToggle and not self._floatingToggle:IsDestroyed() then return end
        local Settings = table.clone(self._floatingToggleSettings)
        Settings.Enabled = true
        local Pill = FloatingToggle.new(self.Gui, Settings, self._palette,
            function() self:Toggle() end,
            function()
                return not self.IsClosed and not self:_isModalLocked()
                    and not DialogOverlay._hasMountedModal() and not KeybindManager._isRecording()
            end, self._savedFloatingTogglePosition)
        self._floatingToggle = Pill
        Pill._onDestroyed = function()
            if self._floatingToggle == Pill then
                self._savedFloatingTogglePosition = Pill._preferredPosition
                self._floatingToggle = nil
                self._floatingToggleSettings.Enabled = false
            end
        end
    end
    
    function Window:IsFloatingToggleEnabled(): boolean
        if self:_isLoading() then return self._floatingToggleSettings.Enabled end
        local Pill = self._floatingToggle
        return not self.IsClosed and Pill ~= nil and not Pill:IsDestroyed()
    end
    
    function Window:GetFloatingToggleConfig(): FloatingToggle.Settings
        local Settings = table.clone(self._floatingToggleSettings)
        Settings.Enabled = self:IsFloatingToggleEnabled()
        return Settings
    end
    
    function Window:SetFloatingToggleEnabled(Enabled: boolean): boolean
        if self.IsClosed then return false end
        assert(type(Enabled) == "boolean", "[AstralFlow] FloatingToggle Enabled must be a boolean")
        if self:IsFloatingToggleEnabled() == Enabled then return false end
        if self:_isLoading() then
            self._floatingToggleSettings.Enabled = Enabled
            return true
        end
        if Enabled then
            local Old = self._floatingToggle
            if Old then self._savedFloatingTogglePosition = Old._preferredPosition end
            self:_mountFloatingToggle()
        else
            local Pill = self._floatingToggle
            if Pill then
                self._savedFloatingTogglePosition = Pill._preferredPosition
                self._floatingToggle = nil
                Pill:Destroy()
            end
        end
        self._floatingToggleSettings.Enabled = Enabled
        return true
    end
    
    function Window:GetFloatingToggleText(): string
        return self._floatingToggleSettings.Text
    end
    
    function Window:SetFloatingToggleText(Text: string?): boolean
        if self.IsClosed then return false end
        -- Reuse creation validation, including non-blank text and nil fallback.
        local Resolved = FloatingToggle.ResolveConfig({Text = Text}, false, self._title.Text, self._iconName).Text
        if Resolved == self._floatingToggleSettings.Text then return false end
        self._floatingToggleSettings.Text = Resolved
        if self._floatingToggle then self._floatingToggle:_setText(Resolved) end
        return true
    end
    
    function Window:GetFloatingToggleIcon(): string
        return self._floatingToggleSettings.Icon
    end
    
    function Window:SetFloatingToggleIcon(Name: string?): boolean
        if self.IsClosed then return false end
        local Resolved = FloatingToggle.ResolveConfig({Icon = Name}, false, self._title.Text, self._iconName).Icon
        if Resolved == self._floatingToggleSettings.Icon then return false end
        self._floatingToggleSettings.Icon = Resolved
        if self._floatingToggle then self._floatingToggle:_setIcon(Resolved) end
        return true
    end
    
    function Window:IsFloatingToggleDraggable(): boolean
        return self._floatingToggleSettings.Draggable
    end
    
    function Window:SetFloatingToggleDraggable(Enabled: boolean): boolean
        if self.IsClosed then return false end
        assert(type(Enabled) == "boolean", "[AstralFlow] FloatingToggle Draggable must be a boolean")
        if self._floatingToggleSettings.Draggable == Enabled then return false end
        self._floatingToggleSettings.Draggable = Enabled
        if self._floatingToggle then self._floatingToggle:_setDraggable(Enabled) end
        return true
    end
    
    -- Effective top-left position in ScreenGui-local pixels; nil when unmounted.
    function Window:GetFloatingTogglePosition(): Vector2?
        local Pill = self._floatingToggle
        return if Pill and not Pill:IsDestroyed() then Pill:_position() else nil
    end
    
    function Window:SetFloatingTogglePosition(Position: Vector2): boolean
        if self.IsClosed then return false end
        assert(typeof(Position) == "Vector2", "[AstralFlow] FloatingToggle Position must be a Vector2")
        assert(math.abs(Position.X) < math.huge and math.abs(Position.Y) < math.huge,
            "[AstralFlow] FloatingToggle Position must be finite")
        local Pill = self._floatingToggle
        if Pill and not Pill:IsDestroyed() then return Pill:_setPreferredPosition(Position) end
        if self._savedFloatingTogglePosition == Position then return false end
        self._savedFloatingTogglePosition = Position
        return true
    end
    
    function Window:ResetFloatingTogglePosition(): boolean
        if self.IsClosed then return false end
        local Pill = self._floatingToggle
        if Pill and not Pill:IsDestroyed() then return Pill:_setPreferredPosition(nil) end
        if self._savedFloatingTogglePosition == nil then return false end
        self._savedFloatingTogglePosition = nil
        return true
    end
    
    -- A completed controller remains queryable until its owner closes. Disabled
    -- or closed windows have no handle; retrieval never creates a loader.
    function Window:GetLoadingScreen(): LoadingObject?
        if self.IsClosed then return nil end
        local Controller = self._loading
        return if Controller then Controller:_getPublicHandle() else nil
    end
    
    -- The window owns the startup gate. It remains locked even throughout
    -- loader disposal, until the *registered* owner accepts the handoff.
    function Window:_isLoading(): boolean
        return not self.IsClosed and self._loadingPending
    end
    
    function Window:_hasLoadingOwner(): boolean
        local Parent = self.Gui.Parent
        return Parent ~= nil and (Parent:IsA("PlayerGui") or Parent:IsA("CoreGui"))
            and self.Root.Parent == self.Gui
    end
    
    function Window:_disconnectLoadingGuards()
        for _, Connection in self._loadingConnections do Connection:Disconnect() end
        table.clear(self._loadingConnections)
    end
    
    function Window:_finishLoading(Controller: LoadingScreen.LoadingObject): boolean
        if self.IsClosed or not self._loadingPending or not self._startupReady
            or self._loading ~= Controller or not Controller:IsComplete() then return false end
        if not self:_hasLoadingOwner() then
            self:Close()
            return false
        end
    
        local function StillOwned(): boolean
            if self.IsClosed then return false end
            if not self:_hasLoadingOwner() then
                self:Close()
                return false
            end
            return true
        end
        self:_disconnectLoadingGuards()
        self._loadingPending = false
        self.Root.Interactable = true
        if not StillOwned() then return false end
        self.Root:SetAttribute("AstralFlowLoading", false)
        if not StillOwned() then return false end
        self:Show()
        if not StillOwned() then return false end
        if self._floatingToggleSettings.Enabled then self:_mountFloatingToggle() end
        return not self.IsClosed
    end
    
    -- Called only by Library:CreateWindow, after registry and shared
    -- configuration are committed. Home/provider work is not awaited.
    function Window:_finishStartup(): boolean
        if self.IsClosed then return false end
        if self._startupReady then return true end
        self._startupReady = true
        if not self._loadingPending then return true end
        local Controller = self._loading
        if not Controller or not self:_hasLoadingOwner() then
            self:Close()
            return false
        end
        if Controller:IsComplete() then
            return self:_finishLoading(Controller)
        end
        if Controller._settings.AutoComplete then Controller:Complete() end
        return not self.IsClosed
    end
    
    -- Visibility is independent of minimization, maximization and destruction.
    function Window:IsVisible(): boolean
        return not self.IsClosed and not self:_isLoading() and self.Root.Visible and self.Gui.Enabled
    end
    
    function Window:Show(): boolean
        if self.IsClosed or self:_isLoading() or self:IsVisible() then return false end
        if self._floatingToggle then self._floatingToggle:_cancelGesture() end
        self.Gui.Enabled = true
        self.Root.Visible = true
        return true
    end
    
    function Window:Hide(): boolean
        if self.IsClosed or not self:IsVisible() or self:_isModalLocked() then return false end
        InteractionManager.CancelWithin(self.Root)
        self:_cancelGesture()
        if self._floatingToggle then self._floatingToggle:_cancelGesture() end
        self.Root.Visible = false
    
        -- Release only input focus belonging to this window.
        local Focused = UserInputService:GetFocusedTextBox()
        if Focused and Focused:IsDescendantOf(self.Root) then
            Focused:ReleaseFocus()
        end
        for _, Button in self._controls do
            self._hovered[Button] = false
            self:_updateControl(Button, false)
        end
        return true
    end
    
    function Window:Toggle(): boolean
        if self:IsVisible() then return self:Hide() end
        return self:Show()
    end
    
    -- nil clears the binding at runtime; omission in Config uses RightShift.
    function Window:GetToggleKey(): Enum.KeyCode?
        return self._toggleKey
    end
    
    function Window:SetToggleKey(Key: Enum.KeyCode?): boolean
        if self.IsClosed then return false end
        local Validated = KeybindValue.ValidateKey(Key)
        if self._toggleKey == Validated then return false end
        local Allowed, Conflicts = KeybindManager._planAssignment(Validated, self)
        if not Allowed then return false end
        local Cleared = KeybindManager._applyReplacements(Conflicts)
        self._toggleKey = Validated
        KeybindManager._notifyReplacements(Cleared)
        return true
    end
    
    -- Window scope includes the visibility toggle plus its component bindings.
    function Window:GetKeybinds(): {KeybindManager.Binding}
        return KeybindManager._getWindowBindings(self)
    end
    
    function Window:GetKeybindCount(): number
        return #KeybindManager._getWindowBindings(self)
    end
    
    -- Internal input seam for deterministic regression tests.
    function Window:_dispatchToggleKey(Key: Enum.KeyCode, Processed: boolean?, Focused: boolean?): boolean
        if self.IsClosed or Processed or Focused or KeybindManager._isRecording()
            or self:_isModalLocked() or DialogOverlay._hasMountedModal()
            or self._toggleKey == nil or Key ~= self._toggleKey then
            return false
        end
        return self:Toggle()
    end
    
    -- Canonical normal geometry is updated by normal gestures, never by
    -- sampling an intermediate minimize/maximize/restore tween.
    -- Resolve against explicit candidate bounds before mutating configuration.
    function Window:_resolveNormalGeometry(Requested: Vector2?, minimum: Vector2, maximum: Vector2?): (UDim2, UDim2)
        local viewport = self:_viewport()
        local sourceSize = if self._responsive then self._preferredNormalSize else self._normalSize
        local sourcePosition = if self._responsive and Requested == nil
            then self._preferredNormalPosition else self._normalPosition
        local size = FitSize(Requested or OffsetVector(sourceSize), minimum, maximum, viewport)
        local position = clampToViewport(OffsetVector(sourcePosition), size, viewport)
        return UDim2.fromOffset(position.X, position.Y), UDim2.fromOffset(size.X, size.Y)
    end
    
    function Window:_normalGeometry(Requested: Vector2?): (UDim2, UDim2)
        return self:_resolveNormalGeometry(Requested, self._minimumSize, self._maximumSize)
    end
    
    -- Shared state targets used by explicit state changes and viewport refits.
    function Window:_collapsedGeometry(Position: UDim2, Size: UDim2): (UDim2, UDim2)
        local Height = self._collapsedHeight
        if self._responsive then
            Height = math.min(Height, math.max(1, self:_viewport().Y))
        end
        return Position, UDim2.fromOffset(Size.X.Offset, Height)
    end
    
    function Window:_maximizedGeometry(): (UDim2, UDim2)
        local viewport = self:_viewport()
        local marginX = math.min(12, math.max(0, (viewport.X - 1) / 2))
        local marginY = math.min(12, math.max(0, (viewport.Y - 1) / 2))
        return UDim2.fromOffset(marginX, marginY),
            UDim2.fromOffset(math.max(1, viewport.X - marginX * 2), math.max(1, viewport.Y - marginY * 2))
    end
    
    function Window:_animateGeometry(Position: UDim2, Size: UDim2)
        self._geometryTarget = {Position = Position, Size = Size}
        -- Both properties are always supplied, so a new state replaces the
        -- previous geometry tween without interrupting unrelated theme tweens.
        self:_tween(self.Root, {Position = Position, Size = Size})
    end
    
    function Window:_finishGeometry()
        local Target = self._geometryTarget
        self._geometryTarget = nil
        if Target and (
            Animation.IsAnimating(self.Root)
            or self.Root.Position ~= Target.Position
            or self.Root.Size ~= Target.Size
        ) then
            Animation.Cancel(self.Root)
            self.Root.Position = Target.Position
            self.Root.Size = Target.Size
            self.Root.BackgroundColor3 = self._palette.Background
        end
    end
    
    -- Actual offset dimensions (including an in-progress geometry animation).
    function Window:GetSize(): Vector2
        return Vector2.new(self.Root.Size.X.Offset, self.Root.Size.Y.Offset)
    end
    
    -- Saved normal-state dimensions, independent of minimized/maximized display.
    function Window:GetNormalSize(): Vector2
        return Vector2.new(self._normalSize.X.Offset, self._normalSize.Y.Offset)
    end
    
    -- Apply resolved normal geometry without changing visibility or window state.
    function Window:_setNormalGeometry(Position: UDim2, Size: UDim2): boolean
        if self._normalPosition == Position and self._normalSize == Size then return false end
    
        InteractionManager.CancelWithin(self.Root)
        self._cancelGesture()
        self._normalPosition = Position
        self._normalSize = Size
    
        -- A maximized window retains its full viewport geometry and active tween.
        if self.IsMaximized then return true end
    
        -- Cancel any pending state transition before writing new geometry.
        self:_finishGeometry()
        if self.IsMinimized then
            Position, Size = self:_collapsedGeometry(Position, Size)
        end
        self.Root.Position = Position
        self.Root.Size = Size
        return true
    end
    
    function Window:SetSize(Size: Vector2): boolean
        if self.IsClosed then return false end
        local Requested = ValidateSize(Size, "Size")
        local Position, Resolved = self:_normalGeometry(Requested)
        local Changed = self:_setNormalGeometry(Position, Resolved)
        if Changed then
            -- Explicit sizing replaces the saved preference with the achieved size.
            self._preferredNormalPosition = Position
            self._preferredNormalSize = Resolved
        end
        return Changed
    end
    
    -- Refit the canonical normal geometry and the currently displayed state.
    -- The preferred geometry, visibility, and state flags are never overwritten.
    function Window:_refitViewport(): boolean
        if self.IsClosed or not self._responsive then return false end
        local Position, Size = self:_normalGeometry()
        local NormalChanged = self._normalPosition ~= Position or self._normalSize ~= Size
        local DisplayPosition, DisplaySize = Position, Size
        if self.IsMaximized then
            DisplayPosition, DisplaySize = self:_maximizedGeometry()
        elseif self.IsMinimized then
            DisplayPosition, DisplaySize = self:_collapsedGeometry(Position, Size)
        end
        local Target = self._geometryTarget
        local DisplayChanged = self.Root.Position ~= DisplayPosition or self.Root.Size ~= DisplaySize
            or (Target ~= nil and (Target.Position ~= DisplayPosition or Target.Size ~= DisplaySize))
        if not NormalChanged and not DisplayChanged then return false end
    
        InteractionManager.CancelWithin(self.Root)
        self._cancelGesture()
        self._normalPosition, self._normalSize = Position, Size
        -- A viewport change supersedes any old state-animation target immediately.
        self:_finishGeometry()
        self.Root.Position = DisplayPosition
        self.Root.Size = DisplaySize
        return true
    end
    
    -- Deduplicate viewport events (including camera replacements of equal size).
    function Window:_onViewportChanged(): boolean
        if self.IsClosed or not self._responsive then return false end
        local Viewport = self:_viewport()
        if Viewport.X <= 0 or Viewport.Y <= 0 or Viewport == self._lastViewport then return false end
        self._lastViewport = Viewport
        -- Even if geometry still fits, an active pointer's coordinate space changed.
        InteractionManager.CancelWithin(self.Root)
        self._cancelGesture()
        self:_refitViewport()
        return true
    end
    
    function Window:_bindViewportCamera()
        local Previous = self._viewportConnection
        if Previous then Previous:Disconnect() end
        self._viewportConnection = nil
        if self.IsClosed or not self._responsive then return end
        local Camera = workspace.CurrentCamera
        if not Camera then return end
        local function Refresh()
            if self.IsClosed or workspace.CurrentCamera ~= Camera then return end
            local Viewport = Camera.ViewportSize
            if Viewport.X <= 0 or Viewport.Y <= 0 then return end
            self:_onViewportChanged()
        end
        self._viewportConnection = Camera:GetPropertyChangedSignal("ViewportSize"):Connect(Refresh)
        Refresh()
    end
    
    -- Configured bounds, not the temporarily reduced viewport-effective bounds.
    function Window:GetMinSize(): Vector2
        return self._minimumSize
    end
    
    function Window:GetMaxSize(): Vector2?
        return self._maximumSize
    end
    
    function Window:GetSizeConstraints(): (Vector2, Vector2?)
        return self._minimumSize, self._maximumSize
    end
    
    -- Atomically validate and resolve both bounds before updating either one.
    -- nil MaxSize removes the configured upper limit; the viewport still applies.
    function Window:SetSizeConstraints(MinSize: Vector2, MaxSize: Vector2?): boolean
        if self.IsClosed then return false end
        local Minimum, Maximum = ValidateConstraints(MinSize, MaxSize)
        if self._minimumSize == Minimum and self._maximumSize == Maximum then return false end
    
        local Position, Size = self:_resolveNormalGeometry(nil, Minimum, Maximum)
        self._minimumSize = Minimum
        self._maximumSize = Maximum
        local Preferred = ConstrainSize(OffsetVector(self._preferredNormalSize), Minimum, Maximum)
        self._preferredNormalSize = UDim2.fromOffset(Preferred.X, Preferred.Y)
    
        if not self:_setNormalGeometry(Position, Size) then
            -- A changed constraint invalidates the active gesture even when
            -- the window already happens to fit within the new bounds.
            InteractionManager.CancelWithin(self.Root)
            self._cancelGesture()
        end
        return true
    end
    
    function Window:SetMinSize(Size: Vector2): boolean
        return self:SetSizeConstraints(Size, self._maximumSize)
    end
    
    function Window:SetMaxSize(Size: Vector2?): boolean
        return self:SetSizeConstraints(self._minimumSize, Size)
    end
    
    function Window:Minimize()
        if self.IsClosed or self:_isLoading() or self.IsMinimized then return end
        InteractionManager.CancelWithin(self.Root)
        self._cancelGesture()
        local Position, Size = self:_normalGeometry()
        self.IsMaximized = false
        self.IsMinimized = true
        self._body.Visible = false
        self._resizeHandle.Visible = false
        self._minimizeButton.Text = "+"
        self._maximizeButton.Text = "□"
        if self._responsive then
            self._normalPosition, self._normalSize = Position, Size
        end
        local DisplayPosition, DisplaySize = self:_collapsedGeometry(Position, Size)
        self:_animateGeometry(DisplayPosition, DisplaySize)
        self:_disposeActiveDialog("Minimized")
    end
    
    function Window:Maximize()
        if self.IsClosed or self:_isLoading() or self.IsMaximized then return end
        InteractionManager.CancelWithin(self.Root)
        self._cancelGesture()
        self.IsMinimized = false
        self.IsMaximized = true
        self._body.Visible = true
        self._resizeHandle.Visible = false
        self._minimizeButton.Text = "−"
        self._maximizeButton.Text = "❐"
        local Position, Size = self:_maximizedGeometry()
        self:_animateGeometry(Position, Size)
    end
    
    function Window:Restore()
        if self.IsClosed or self:_isLoading() or (not self.IsMinimized and not self.IsMaximized) then return end
        InteractionManager.CancelWithin(self.Root)
        self._cancelGesture()
        local Position, Size = self:_normalGeometry()
        self.IsMinimized = false
        self.IsMaximized = false
        self._normalPosition = Position
        self._normalSize = Size
        self._body.Visible = true
        self._resizeHandle.Visible = true
        self._minimizeButton.Text = "−"
        self._maximizeButton.Text = "□"
        self:_animateGeometry(Position, Size)
    end
    
    function Window:Close()
        if self.IsClosed then
            return
        end
    
        self.IsClosed = true
        self._loadingPending = false
        self:_disconnectLoadingGuards()
        local Loading = self._loading
        self._loading = nil
        if Loading then Loading:_destroy() end
        local Pill = self._floatingToggle
        self._floatingToggle = nil
        self._floatingToggleSettings.Enabled = false
        self._savedFloatingTogglePosition = nil
        if Pill then Pill:Destroy() end
        local ViewportConnection = self._viewportConnection
        if ViewportConnection then ViewportConnection:Disconnect() end
        self._viewportConnection = nil
        self._geometryTarget = nil
        InteractionManager.CancelWithin(self.Root)
        local OnClosed = self._onClosed
        self._onClosed = nil
        if OnClosed then OnClosed() end
        self._toggleKey = nil
        KeybindManager._unregisterWindow(self)
        self._cancelGesture()
        self:_disposeActiveDialog("Destroyed")
    
        for _, connection in self._connections do
            connection:Disconnect()
        end
    
        table.clear(self._connections)
    
        local Success, Error = pcall(function()
            self._navigation:Destroy()
        end)
        self._homeTab = nil
    
        if not Success then
            warn(
                "[AstralFlow] Navigation cleanup failed:",
                Error
            )
        end
    
    
        Animation.Cancel(self.Root)
    
        for _, descendant in self.Root:GetDescendants() do
            Animation.Cancel(descendant)
        end
    
        -- A detached/reparented main root is still ours to dispose.
        if self.Root.Parent ~= self.Gui then self.Root:Destroy() end
        self.Gui:Destroy()
    end
    
    Window.Destroy = Window.Close
    
    function Window.new(config: Config, Notifications: NotificationAPI): WindowObject
        config = config or {}
        local HomeSettings = HomeTab.ResolveConfig(config.Home, config.HomeTab)
        local LoadingSettings = LoadingConfiguration.Resolve(config.Loading, config.Title, config.Icon)
        local size, minimum, maximum = ResolveSizeConfig(config)
        assert(config.Responsive == nil or type(config.Responsive) == "boolean",
            "[AstralFlow] Window Responsive must be a boolean")
        local responsive = config.Responsive ~= false
        assert(config.Icon == nil or type(config.Icon) == "string", "[AstralFlow] Window Icon must be a string or nil")
    
        local FloatingSettings = FloatingToggle.ResolveConfig(config.FloatingToggle, UserInputService.TouchEnabled, config.Title, config.Icon)
        local ToggleKey = KeybindValue.ValidateKey(if config.ToggleKey == nil then Enum.KeyCode.RightShift else config.ToggleKey)
    
        local themeName = config.Theme or "Dark"
        local palette = Theme.Resolve(themeName, config.Accent)
    	local requestedParent = config.Parent
    	if requestedParent == nil then
    		requestedParent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    	end
    	assert(requestedParent:IsA("PlayerGui") or requestedParent:IsA("CoreGui"), "Window Parent must be PlayerGui or CoreGui")
        local viewport = CurrentViewport()
        local preferredSize = size
        local preferredPosition = clampToViewport((viewport - size) / 2, size, viewport)
        if responsive then
            size = FitSize(preferredSize, minimum, maximum, viewport)
        end
        local centered = clampToViewport((viewport - size) / 2, size, viewport)
        local Accepted, InitialConflicts = KeybindManager._planAssignment(ToggleKey, nil)
        assert(Accepted, "[AstralFlow] Window toggle key conflicts with an existing binding")
    	local gui = make("ScreenGui", {
    		Name = "AstralFlowUI",
    		ResetOnSpawn = false,
    		IgnoreGuiInset = true,
    		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    		DisplayOrder = 100,
    	}, requestedParent) :: ScreenGui
    	local root = make("Frame", {
    		Name = "Window",
            Visible = LoadingSettings == nil,
            Interactable = LoadingSettings == nil,
    		AnchorPoint = Vector2.zero,
    		Position = UDim2.fromOffset(centered.X, centered.Y),
    		Size = UDim2.fromOffset(size.X, size.Y),
    		BackgroundColor3 = palette.Background,
    		BorderSizePixel = 0,
    		ClipsDescendants = true,
    	}, gui) :: Frame
        root:SetAttribute("AstralFlowLoading", LoadingSettings ~= nil)
        root:SetAttribute("AstralFlowResponsive", responsive)
        root:SetAttribute("AstralFlowCompact", false)
    	corner(root, 12)
    	local rootStroke = UI.Stroke(
    		root,
    		palette.Accent:Lerp(palette.Border, 0.7),
    		1,
    		0.24
    	)
    
    	local header = make("Frame", {
    		Name = "TitleBar",
    		BackgroundColor3 = palette.Header,
    		BorderSizePixel = 0,
    		Size = UDim2.new(1, 0, 0, HEADER_HEIGHT),
    		Active = true,
    		ZIndex = 10,
    	}, root) :: Frame
    	corner(header, 12)
    	local headerBottom = make("Frame", {
    		Name = "FlatBottom",
    		BackgroundColor3 = palette.Header,
    		BorderSizePixel = 0,
    		Position = UDim2.new(0, 0, 1, -12),
    		Size = UDim2.new(1, 0, 0, 12),
    		ZIndex = 10,
    	}, header) :: Frame
        local titleIcon = make("ImageLabel", {
            Name = "TitleIcon",
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.fromOffset(20, HEADER_HEIGHT / 2),
            Size = UDim2.fromOffset(24, 24),
            ImageColor3 = palette.Accent,
            ScaleType = Enum.ScaleType.Fit,
            Visible = false,
            Active = false,
            ZIndex = 11,
        }, header) :: ImageLabel
    	local title = make("TextLabel", {
    		Name = "Title",
    		BackgroundTransparency = 1,
    		Text = config.Title or "AstralFlow UI",
    		TextColor3 = palette.Text,
    		TextSize = 16,
    		Font = Enum.Font.GothamBold,
    		TextXAlignment = Enum.TextXAlignment.Left,
    		Position = UDim2.fromOffset(20, 8),
    		Size = UDim2.new(1, -166, 0, 22),
    		ZIndex = 11,
    	}, header) :: TextLabel
    	local subtitle = make("TextLabel", {
    		Name = "Subtitle",
    		BackgroundTransparency = 1,
    		Text = config.Subtitle or "YOUR WORKSPACE",
    		TextColor3 = palette.Muted,
    		TextSize = 10,
    		Font = Enum.Font.GothamMedium,
    		TextXAlignment = Enum.TextXAlignment.Left,
    		Position = UDim2.fromOffset(20, 29),
    		Size = UDim2.new(1, -166, 0, 14),
    		ZIndex = 11,
    	}, header) :: TextLabel
    	local controls = make("Frame", {
    		Name = "Controls",
    		BackgroundTransparency = 1,
    		AnchorPoint = Vector2.new(1, 0.5),
    		Position = UDim2.new(1, -15, 0, HEADER_HEIGHT / 2),
    		Size = UDim2.fromOffset(102, 30),
    		ZIndex = 11,
    	}, header) :: Frame
    	make("UIListLayout", {
    		FillDirection = Enum.FillDirection.Horizontal,
    		HorizontalAlignment = Enum.HorizontalAlignment.Right,
    		Padding = UDim.new(0, 6),
    		SortOrder = Enum.SortOrder.LayoutOrder,
    	}, controls)
    	local minimize = controlButton(controls, "−", 1, palette)
    	local maximize = controlButton(controls, "□", 2, palette)
    	local close = controlButton(controls, "×", 3, palette)
    	local body = make("Frame", {
    		Name = "Body",
    		BackgroundTransparency = 1,
    		Position = UDim2.fromOffset(0, HEADER_HEIGHT),
    		Size = UDim2.new(1, 0, 1, -HEADER_HEIGHT),
    	}, root) :: Frame
    	local sidebar = make("Frame", {
    		Name = "Sidebar",
    		BackgroundColor3 = palette.Surface,
    		BorderSizePixel = 0,
    		Size = UDim2.new(0, 180, 1, 0),
    	}, body) :: Frame
    	local separator = make("Frame", {
    		Name = "Separator",
    		BackgroundColor3 = palette.Border,
    		BackgroundTransparency = 0.45,
    		BorderSizePixel = 0,
    		Position = UDim2.new(1, -1, 0, 0),
    		Size = UDim2.new(0, 1, 1, 0),
    	}, sidebar) :: Frame
    	local content = make("Frame", {
    		Name = "Content",
    		BackgroundTransparency = 1,
    		Position = UDim2.fromOffset(180, 0),
    		Size = UDim2.new(1, -180, 1, 0),
    		ClipsDescendants = true,
    	}, body) :: Frame
    	local navigation = Navigation.new(
        sidebar,
        content,
        palette
    )
    	local grip = make("TextButton", {
    		Name = "ResizeHandle",
    		AnchorPoint = Vector2.new(1, 1),
    		Position = UDim2.new(1, -4, 1, -4),
    		Size = UDim2.fromOffset(22, 22),
    		BackgroundTransparency = 1,
    		BorderSizePixel = 0,
    		Text = "◢",
    		TextColor3 = palette.Muted,
    		TextSize = 18,
    		ZIndex = 14,
    	}, root) :: TextButton
    
    	local self = setmetatable({
    		Gui = gui,
    		Root = root,
    		Content = content,
    		Sidebar = sidebar,
    		IsMinimized = false,
    		IsMaximized = false,
    		IsClosed = false,
    		_connections = {} :: { RBXScriptConnection },
    		_normalPosition = root.Position,
    		_normalSize = root.Size,
            _responsive = responsive,
            _compact = false,
            _floatingToggle = nil :: FloatingToggle.FloatingToggleObject?,
            _loading = nil :: LoadingScreen.LoadingObject?,
            _loadingPending = LoadingSettings ~= nil,
            _startupReady = false,
            _loadingConnections = {} :: {RBXScriptConnection},
            _floatingToggleSettings = FloatingSettings,
            _savedFloatingTogglePosition = nil :: Vector2?,
            _preferredNormalPosition = UDim2.fromOffset(preferredPosition.X, preferredPosition.Y),
            _preferredNormalSize = UDim2.fromOffset(preferredSize.X, preferredSize.Y),
            _lastViewport = viewport,
            _viewportConnection = nil :: RBXScriptConnection?,
            _geometryTarget = nil :: {Position: UDim2, Size: UDim2}?,
    		_minimumSize = minimum,
    		_maximumSize = maximum,
    		_collapsedHeight = HEADER_HEIGHT,
    		_resizeHandle = grip,
    		_minimizeButton = minimize,
    		_maximizeButton = maximize,
    		_titleBar = header,
            _controlsFrame = controls,
            _titleIcon = titleIcon,
            _iconName = nil :: string?,
            _toggleKey = ToggleKey,
    		_title = title,
    		_subtitle = subtitle,
    		_themeName = themeName,
    		_palette = palette,
    		_accentOverride = config.Accent,
    
    		_rootStroke = rootStroke,
    		_headerBottom = headerBottom,
    		_separator = separator,
    
    		_controls = { minimize, maximize, close },
    		_hovered = {} :: { [TextButton]: boolean },
    		_body = body,
    		_navigation = navigation,
            _homeTab = nil :: HomeTab.HomeTabObject?,
    		_notificationAPI = Notifications,
    		_activeDialog = nil :: DialogObject?,
    		_dialogTransition = false,
    		_cancelGesture = function() end,
            _onClosed = nil :: (() -> ())?,
    	}, Window)
    
        if LoadingSettings then
            local Controller: LoadingScreen.LoadingObject? = nil
            Controller = LoadingScreen.new(gui, LoadingSettings, palette, function()
                if Controller then self:_finishLoading(Controller) end
            end, function() self:Close() end)
            self._loading = Controller
    
            -- Only the loading owner is guarded; no global modal lock is added.
            local function CheckOwner()
                if self:_isLoading() and not self:_hasLoadingOwner() then self:Close() end
            end
            table.insert(self._loadingConnections, gui:GetPropertyChangedSignal("Parent"):Connect(CheckOwner))
            table.insert(self._loadingConnections, root:GetPropertyChangedSignal("Parent"):Connect(CheckOwner))
            table.insert(self._loadingConnections, root.Destroying:Connect(function()
                if self:_isLoading() then self:Close() end
            end))
            table.insert(self._loadingConnections, root:GetPropertyChangedSignal("Visible"):Connect(function()
                if self:_isLoading() and root.Visible then root.Visible = false end
            end))
        end
    
        if HomeSettings then
            self._homeTab = HomeTab.new(navigation, HomeSettings)
        end
        self:SetIcon(config.Icon)
        if FloatingSettings.Enabled then self:_mountFloatingToggle() end
    
        local dragStart: Vector2? = nil
        local dragPosition: Vector2? = nil
        local dragging = false
        local resizing = false
        local resizeStart: Vector2? = nil
        local resizeSize: Vector2? = nil
    
        self._cancelGesture = function()
            dragging=false
            resizing=false
            dragStart=nil
            dragPosition=nil
            resizeStart=nil
            resizeSize=nil
            InteractionManager.Release(self)
        end
        local function CanGesture(): boolean
            return self:IsVisible() and not self.IsMaximized and not DialogOverlay._hasMountedModal()
                and (not resizing or not self.IsMinimized)
        end
        local Internal=self :: any
        function Internal:_beginWindowGesture(Kind: string,Pointer: any,Touch: boolean,Point: Vector2): boolean
            if Kind~="Drag" and Kind~="Resize" then return false end
            if not CanGesture() or (Kind=="Resize" and self.IsMinimized) then return false end
            if not InteractionManager.Claim(self,Pointer,Touch,self._cancelGesture,CanGesture) then return false end
            self:_finishGeometry()
            if Kind=="Drag" then
                dragging=true
                dragStart=Point
                dragPosition=Vector2.new(root.Position.X.Offset,root.Position.Y.Offset)
            else
                resizing=true
                resizeStart=Point
                resizeSize=Vector2.new(root.Size.X.Offset,root.Size.Y.Offset)
            end
            return true
        end
        function Internal:_moveWindowGesture(Pointer: any,MouseMovement: boolean,current: Vector2): boolean
            if not InteractionManager.MatchesMove(self,Pointer,MouseMovement) then return false end
            if dragging and dragStart and dragPosition then
                local delta=current-dragStart
                local nextPos=clampToViewport(dragPosition+delta,root.AbsoluteSize,self:_viewport())
                root.Position=UDim2.fromOffset(nextPos.X,nextPos.Y)
                if not self.IsMinimized then
                    -- Moving an automatically fitted window changes its position,
                    -- not the preferred size it will recover on a larger viewport.
                    self._normalPosition=root.Position
                    self._preferredNormalPosition=root.Position
                end
            elseif resizing and resizeStart and resizeSize then
                local delta=current-resizeStart
                local viewport=self:_viewport()
                -- Preserve the upper-left anchor unless it is outside the viewport.
                local position=Vector2.new(
                    math.clamp(root.Position.X.Offset,0,math.max(0,viewport.X-1)),
                    math.clamp(root.Position.Y.Offset,0,math.max(0,viewport.Y-1))
                )
                local available=viewport-position
                local maximum=self._maximumSize
                local minimum=self._minimumSize
                local nextWidth=ClampResizeAxis(resizeSize.X+delta.X,minimum.X,if maximum then maximum.X else nil,available.X)
                local nextHeight=ClampResizeAxis(resizeSize.Y+delta.Y,minimum.Y,if maximum then maximum.Y else nil,available.Y)
                root.Position=UDim2.fromOffset(position.X,position.Y)
                root.Size=UDim2.fromOffset(nextWidth,nextHeight)
                self:_rememberNormal()
            end
            return true
        end
        function Internal:_endWindowGesture(Pointer: any,MouseRelease: boolean): boolean
            if not InteractionManager.MatchesEnd(self,Pointer,MouseRelease) then return false end
            self:_cancelGesture()
            return true
        end
        function Internal:_isWindowGesturing(): boolean return InteractionManager.IsOwner(self) end
        local function Point(Input: InputObject): Vector2
            return if Input.UserInputType==Enum.UserInputType.Touch
                then Vector2.new(Input.Position.X,Input.Position.Y) else UserInputService:GetMouseLocation()
        end
        local function Begin(Kind: string,Input: InputObject)
            local T=Input.UserInputType
            if T==Enum.UserInputType.MouseButton1 or T==Enum.UserInputType.Touch then
                Internal:_beginWindowGesture(Kind,Input,T==Enum.UserInputType.Touch,Point(Input))
            end
        end
        self:_connect(header.InputBegan,function(Input)
            -- Header control presses must not become title-bar drags.
            local P=Point(Input)
            local C,S=controls.AbsolutePosition,controls.AbsoluteSize
            if P.X>=C.X and P.X<C.X+S.X and P.Y>=C.Y and P.Y<C.Y+S.Y then return end
            Begin("Drag",Input)
        end)
        self:_connect(grip.InputBegan,function(Input) Begin("Resize",Input) end)
        self:_connect(UserInputService.InputChanged,function(Input)
            if Input.UserInputType==Enum.UserInputType.MouseMovement or Input.UserInputType==Enum.UserInputType.Touch then
                Internal:_moveWindowGesture(Input,Input.UserInputType==Enum.UserInputType.MouseMovement,Point(Input))
            end
        end)
        self:_connect(UserInputService.InputEnded,function(Input)
            Internal:_endWindowGesture(Input,Input.UserInputType==Enum.UserInputType.MouseButton1)
        end)
    	self:_connect(minimize.Activated, function()
    		if self:_isModalLocked() then return end
    		if self.IsMinimized then self:Restore() else self:Minimize() end
    	end)
    	self:_connect(maximize.Activated, function()
    		if self:_isModalLocked() then return end
    		if self.IsMaximized then self:Restore() else self:Maximize() end
    	end)
    	self:_connect(close.Activated, function()
    		self:Hide()
    	end)
    
    
    	for _, button in self._controls do
    		self:_connect(button.MouseEnter, function()
    			if self.IsClosed then
    				return
    			end
    
    			self._hovered[button] = true
    			self:_updateControl(button, true)
    		end)
    
    		self:_connect(button.MouseLeave, function()
    			if self.IsClosed then
    				return
    			end
    
    			self._hovered[button] = false
    			self:_updateControl(button, true)
    		end)
    	end
    
    
        if self._responsive then
            self:_connect(root:GetPropertyChangedSignal("Size"), function()
                self:_updateResponsiveLayout()
            end)
            self:_updateResponsiveLayout()
            self:_connect(workspace:GetPropertyChangedSignal("CurrentCamera"), function()
                self:_bindViewportCamera()
            end)
            self:_bindViewportCamera()
        end
    
        if self.IsClosed then return (self :: any) :: WindowObject end
        local Cleared = KeybindManager._applyReplacements(InitialConflicts)
        KeybindManager._registerWindow(self)
        if #Cleared > 0 then task.defer(KeybindManager._notifyReplacements, Cleared) end
    	return (self :: any) :: WindowObject
    end
    
    return Window
end

-- Module: Home/ChangelogPage
__modules["Home/ChangelogPage"] = function()
    
    -- AstralFlow UI | Home/ChangelogPage.lua
    -- Presentation-only release notes, in the exact order supplied by Home.Pages.
    local TextService = game:GetService("TextService")
    local UI = __require("Utilities/Instance")
    local Theme = __require("Core/Theme")
    local Configuration = __require("Home/Configuration")
    
    local ChangelogPage = {}
    ChangelogPage.__index = ChangelogPage
    
    type Bullet = {Root: Frame, Dot: Frame, Label: TextLabel}
    type Card = {
        Root: Frame, Stroke: UIStroke, Title: TextLabel,
        Tag: TextLabel?, Date: TextLabel?, Body: TextLabel?, Bullets: {Bullet},
    }
    export type RendererObject = typeof(setmetatable({} :: {
        Root: Frame, _cards: {Card}, _empty: TextLabel?, _palette: Theme.Palette,
        _compact: boolean, _destroyed: boolean, _width: number,
        _connection: RBXScriptConnection?,
    }, ChangelogPage))
    
    local function Present(Value: string?): boolean
        return Value ~= nil and string.find(Value, "%S") ~= nil
    end
    
    local function Label(Parent: Instance, Name: string, Value: string, Font: Enum.Font, Color: Color3): TextLabel
        return UI.Create("TextLabel", {
            Name = Name, Text = Value, TextColor3 = Color, Font = Font, TextSize = 13,
            TextWrapped = true, RichText = false, TextTruncate = Enum.TextTruncate.None,
            TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
            BackgroundTransparency = 1, BorderSizePixel = 0,
        }, Parent) :: TextLabel
    end
    
    local function Measure(Value: string, Size: number, Font: Enum.Font, Width: number): Vector2
        return TextService:GetTextSize(Value, Size, Font, Vector2.new(math.max(1, Width), 1000000))
    end
    
    -- Measure only at a known width. Use a little room for font rounding so
    -- wrapped text never needs to be truncated to fit a fixed-height row.
    local function Place(Text: TextLabel, X: number, Y: number, Width: number, Size: number, Inset: number?): number
        local Pad = Inset or 0
        Width = math.max(1, Width)
        Text.TextSize = Size
        local Bounds = Measure(Text.Text, Size, Text.Font, Width - Pad * 2)
        local Height = math.max(Size + 4, math.ceil(Bounds.Y) + 4) + Pad * 2
        Text.Position = UDim2.fromOffset(X, Y)
        Text.Size = UDim2.fromOffset(Width, Height)
        return Height
    end
    
    local function MakeCard(Parent: Frame, Entry: Configuration.Entry, Index: number, P: Theme.Palette): Card
        local Root = UI.Create("Frame", {
            Name = "ChangelogEntry" .. Index, LayoutOrder = Index, Size = UDim2.new(1, 0, 0, 0),
            BackgroundColor3 = P.Input, BorderSizePixel = 0,
        }, Parent) :: Frame
        UI.Corner(Root, 8)
        local Stroke = UI.Stroke(Root, P.Border, 1, 0.35)
        local Title = Label(Root, "Title", Entry.Title, Enum.Font.GothamBold, P.Text)
        local Tag: TextLabel? = nil
        if Present(Entry.Tag) then
            Tag = Label(Root, "Tag", Entry.Tag :: string, Enum.Font.GothamMedium, P.Accent)
            Tag.BackgroundTransparency = 0
            Tag.TextXAlignment = Enum.TextXAlignment.Center
            Tag.TextYAlignment = Enum.TextYAlignment.Center
            UI.Corner(Tag, 5)
            UI.Padding(Tag, 5, 5, 5, 5)
        end
        local Date: TextLabel? = nil
        if Present(Entry.Date) then Date = Label(Root, "Date", Entry.Date :: string, Enum.Font.Gotham, P.Muted) end
        local Body: TextLabel? = nil
        local Text = Entry.Text or Entry.Content
        if Present(Text) then Body = Label(Root, "Body", Text :: string, Enum.Font.Gotham, P.Text) end
        local Bullets: {Bullet} = {}
        for I, Change in Entry.List or Entry.Changes or {} do
            local Row = UI.Create("Frame", {
                Name = "Change" .. I, BackgroundTransparency = 1, BorderSizePixel = 0,
            }, Root) :: Frame
            local Dot = UI.Create("Frame", {
                Name = "Bullet", Position = UDim2.fromOffset(1, 7), Size = UDim2.fromOffset(5, 5),
                BackgroundColor3 = P.Accent, BorderSizePixel = 0,
            }, Row) :: Frame
            UI.Corner(Dot, 3)
            table.insert(Bullets, {Root = Row, Dot = Dot, Label = Label(Row, "Text", Change, Enum.Font.Gotham, P.Text)})
        end
        return {Root = Root, Stroke = Stroke, Title = Title, Tag = Tag, Date = Date, Body = Body, Bullets = Bullets}
    end
    
    function ChangelogPage:_layout()
        if self._destroyed then return end
        local Width = math.floor(self.Root.AbsoluteSize.X)
        if Width <= 0 then Width = 240 end -- first layout before the page is mounted
        self._width = Width
        local Compact = self._compact
        local Pad = if Compact then 10 else 14
        local Inner = math.max(1, Width - Pad * 2)
        local Gap = if Compact then 8 else 10
        local Y = 0
        local List = self.Root:FindFirstChildOfClass("UIListLayout")
        if List then List.Padding = UDim.new(0, Gap) end
        for I, C in self._cards do
            local Top = Pad
            Top += Place(C.Title, Pad, Top, Inner, if Compact then 14 else 15)
            local Tag, Date = C.Tag, C.Date
            if Tag or Date then
                Top += 5
                local TagHeight, DateHeight, TagWidth = 0, 0, 0
                if Tag then
                    local Needed = math.ceil(Measure(Tag.Text, 11, Tag.Font, 100000).X) + 16
                    -- Long tags wrap instead of forcing the date or card offscreen.
                    local MaxWidth = if Date then math.max(1, math.floor(Inner * 0.55)) else Inner
                    TagWidth = math.min(math.max(36, Needed), MaxWidth)
                    TagHeight = Place(Tag, Pad, Top, TagWidth, 11, 5)
                end
                if Date then
                    local Offset = if Tag then TagWidth + 8 else 0
                    Date.TextXAlignment = if Tag then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
                    DateHeight = Place(Date, Pad + Offset, Top, math.max(1, Inner - Offset), 12)
                end
                Top += math.max(TagHeight, DateHeight)
            end
            if C.Body then
                Top += 8
                Top += Place(C.Body, Pad, Top, Inner, 13)
            elseif #C.Bullets > 0 then
                Top += 8
                for J, B in C.Bullets do
                    local Height = Place(B.Label, 14, 0, math.max(1, Inner - 14), 13)
                    B.Root.Position = UDim2.fromOffset(Pad, Top)
                    B.Root.Size = UDim2.fromOffset(Inner, Height)
                    Top += Height
                    if J < #C.Bullets then Top += 4 end
                end
            end
            local Height = Top + Pad
            C.Root.Size = UDim2.new(1, 0, 0, Height)
            Y += Height
            if I < #self._cards then Y += Gap end
        end
        if self._empty then Y = Place(self._empty, 0, 0, Width, 13) end
        self.Root.Size = UDim2.new(1, 0, 0, Y)
    end
    
    function ChangelogPage:_setCompact(Compact: boolean)
        if self._destroyed or self._compact == Compact then return end
        self._compact = Compact
        self:_layout()
    end
    
    function ChangelogPage:_applyTheme(P: Theme.Palette)
        if self._destroyed then return end
        self._palette = P
        if self._empty then self._empty.TextColor3 = P.Muted end
        for _, C in self._cards do
            C.Root.BackgroundColor3 = P.Input
            C.Stroke.Color = P.Border
            C.Title.TextColor3 = P.Text
            if C.Tag then
                C.Tag.TextColor3 = P.Accent
                C.Tag.BackgroundColor3 = P.Input:Lerp(P.Accent, 0.13)
            end
            if C.Date then C.Date.TextColor3 = P.Muted end
            if C.Body then C.Body.TextColor3 = P.Text end
            for _, B in C.Bullets do B.Dot.BackgroundColor3 = P.Accent; B.Label.TextColor3 = P.Text end
        end
    end
    
    function ChangelogPage.new(Parent: Frame, Entries: {Configuration.Entry}, P: Theme.Palette): RendererObject
        local Root = UI.Create("Frame", {
            Name = "ChangelogPage", LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 0),
            BackgroundTransparency = 1, BorderSizePixel = 0,
        }, Parent) :: Frame
        UI.List(Root, {Padding = UDim.new(0, 10)})
        local Self = setmetatable({
            Root = Root, _cards = {} :: {Card}, _empty = nil :: TextLabel?, _palette = P,
            _compact = false, _destroyed = false, _width = -1, _connection = nil :: RBXScriptConnection?,
        }, ChangelogPage)
        for I, Entry in Entries do table.insert(Self._cards, MakeCard(Root, Entry, I, P)) end
        if #Entries == 0 then Self._empty = Label(Root, "EmptyState", "No changelog entries yet.", Enum.Font.Gotham, P.Muted) end
        Self:_applyTheme(P)
        Self:_layout()
        Self._connection = Root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            local Width = math.floor(Root.AbsoluteSize.X)
            if Width > 0 and Width ~= Self._width then Self:_layout() end
        end)
        return Self
    end
    
    function ChangelogPage:IsDestroyed(): boolean return self._destroyed end
    
    function ChangelogPage:Destroy()
        if self._destroyed then return end
        self._destroyed = true
        if self._connection then self._connection:Disconnect(); self._connection = nil end
        table.clear(self._cards)
        self._empty = nil
        self.Root:Destroy()
    end
    
    return ChangelogPage
end

-- Module: Home/Configuration
__modules["Home/Configuration"] = function()
    
    -- AstralFlow UI | Home/Configuration.lua
    -- Normalize and validate the full declarative Home configuration before GUI creation.
    -- This module never creates instances, invokes Build callbacks, or starts providers.
    
    local Configuration = {}
    
    export type RegionMode = "Player" | "Server" | "Auto"
    
    export type Stat = "FPS" | "Ping" | "Executor" | "Game" | "Region" | "Time" | "Players" | "Uptime"
    
    export type Entry = {
        Title: string,
        Tag: string?,
        Date: string?,
        List: {string}?,
        Text: string?,
        Changes: {string}?, -- Legacy alias for List.
        Content: string?, -- Legacy alias for Text.
    }
    
    export type Page = {
        Name: string,
        Icon: string?,
        Entries: {Entry}?,
        Content: string?,
        Build: ((Frame) -> ())?,
    }
    
    export type Options = {
        Name: string?,
        Desc: string?,
        Icon: string?,
        ShowAvatar: boolean?,
        Anonymous: boolean?,
        RegionMode: RegionMode?,
        Welcome: string?,
        Greeting: string?,
        SectionName: string?,
        Stats: {Stat}?,
        TimeFormat: string?,
        Pages: {Page}?,
    }
    
    export type Config = boolean | Options
    
    export type Settings = {
        Name: string,
        Desc: string,
        Icon: string,
        ShowAvatar: boolean,
        Anonymous: boolean,
        RegionMode: RegionMode,
        Welcome: string,
        Greeting: string,
        SectionName: string,
        Stats: {Stat},
        TimeFormat: string,
        Pages: {Page},
    }
    
    local DEFAULT_STATS: {Stat} = {"FPS", "Ping", "Executor", "Game", "Region", "Time", "Players", "Uptime"}
    table.freeze(DEFAULT_STATS)
    local ALLOWED_STATS: {[string]: boolean} = {
        FPS = true, Ping = true, Executor = true, Game = true, Region = true, Time = true, Players = true, Uptime = true,
    }
    table.freeze(ALLOWED_STATS)
    local HOME_FIELDS: {[string]: boolean} = {Name = true, Desc = true, Icon = true, ShowAvatar = true, Anonymous = true, RegionMode = true, Welcome = true, Greeting = true,
        SectionName = true, Stats = true, TimeFormat = true, Pages = true}
    local PAGE_FIELDS: {[string]: boolean} = {Name = true, Icon = true, Entries = true, Content = true, Build = true}
    local ENTRY_FIELDS: {[string]: boolean} = {Title = true, Tag = true, Date = true, List = true, Text = true, Changes = true, Content = true}
    
    local function Fields(Value: any, Allowed: {[string]: boolean}, Path: string)
        assert(type(Value) == "table", "[AstralFlow] " .. Path .. " must be a table")
        for Key in pairs(Value) do
            assert(type(Key) == "string" and Allowed[Key],
                "[AstralFlow] Unknown " .. Path .. " option: " .. tostring(Key))
        end
    end
    
    local function NonBlank(Value: any): boolean
        return type(Value) == "string" and string.find(Value, "%S") ~= nil
    end
    
    local function OptionalString(Value: any, Path: string)
        assert(Value == nil or type(Value) == "string", "[AstralFlow] " .. Path .. " must be a string")
    end
    
    -- Do not use # alone to validate arrays: sparse and mixed tables must not be
    -- silently truncated or accepted in an arbitrary iteration order.
    local function ArrayLength(Value: any, Path: string): number
        assert(type(Value) == "table", "[AstralFlow] " .. Path .. " must be an array")
        local Count, Highest = 0, 0
        for Key in pairs(Value) do
            assert(type(Key) == "number" and Key >= 1 and Key % 1 == 0,
                "[AstralFlow] " .. Path .. " must be a dense array")
            Count += 1
            Highest = math.max(Highest, Key)
        end
        assert(Count == Highest, "[AstralFlow] " .. Path .. " must be a dense array")
        return Count
    end
    
    function Configuration._isStat(Key: any): boolean
        return type(Key) == "string" and ALLOWED_STATS[Key] == true
    end
    
    local function ResolveStats(Value: any): {Stat}
        if Value == nil then return table.clone(DEFAULT_STATS) end
        local Count = ArrayLength(Value, "HomeTab Stats")
        local Result: {Stat} = {}
        local Seen: {[string]: boolean} = {}
        for Index = 1, Count do
            local Key = Value[Index]
            assert(Configuration._isStat(Key),
                "[AstralFlow] Unknown HomeTab stat: " .. tostring(Key))
            assert(not Seen[Key], "[AstralFlow] Duplicate HomeTab stat: " .. Key)
            Seen[Key] = true
            table.insert(Result, Key :: Stat)
        end
        return Result
    end
    
    local function ResolveEntries(Value: any): {Entry}
        local Count = ArrayLength(Value, "HomeTab Page Entries")
        local Result: {Entry} = {}
        for Index = 1, Count do
            local Source = Value[Index]
            Fields(Source, ENTRY_FIELDS, "HomeTab Entry")
            assert(NonBlank(Source.Title), "[AstralFlow] HomeTab Entry Title must be a non-blank string")
            OptionalString(Source.Tag, "HomeTab Entry Tag")
            OptionalString(Source.Date, "HomeTab Entry Date")
            OptionalString(Source.Text, "HomeTab Entry Text")
            OptionalString(Source.Content, "HomeTab Entry Content")
            local KindCount = (if Source.Text ~= nil then 1 else 0)
                + (if Source.List ~= nil then 1 else 0)
                + (if Source.Content ~= nil then 1 else 0)
                + (if Source.Changes ~= nil then 1 else 0)
            assert(KindCount == 1, "[AstralFlow] HomeTab Entry requires exactly one of Text, List, Content or Changes")
            local ListSource = if Source.List ~= nil then Source.List else Source.Changes
            local List: {string}? = nil
            if ListSource ~= nil then
                local Count = ArrayLength(ListSource, "HomeTab Entry List")
                local Copy: {string} = {}
                for ItemIndex = 1, Count do
                    local Item = ListSource[ItemIndex]
                    assert(NonBlank(Item), "[AstralFlow] HomeTab Entry List must contain non-blank strings")
                    table.insert(Copy, Item)
                end
                List = Copy
            end
            -- Retain the caller's chosen spelling for compatible snapshots and
            -- round-trip configuration; only one of the four fields is populated.
            table.insert(Result, {
                Title = Source.Title, Tag = Source.Tag, Date = Source.Date,
                List = if Source.List ~= nil then List else nil,
                Changes = if Source.Changes ~= nil then List else nil,
                Text = Source.Text, Content = Source.Content,
            })
        end
        return Result
    end
    
    local function ResolvePages(Value: any): {Page}
        if Value == nil then return {} end
        local Count = ArrayLength(Value, "HomeTab Pages")
        local Result: {Page} = {}
        local Seen: {[string]: boolean} = {}
        for Index = 1, Count do
            local Source = Value[Index]
            Fields(Source, PAGE_FIELDS, "HomeTab Page")
            assert(NonBlank(Source.Name), "[AstralFlow] HomeTab Page Name must be a non-blank string")
            assert(not Seen[Source.Name], "[AstralFlow] Duplicate HomeTab Page: " .. Source.Name)
            Seen[Source.Name] = true
            OptionalString(Source.Icon, "HomeTab Page Icon")
            OptionalString(Source.Content, "HomeTab Page Content")
            assert(Source.Build == nil or type(Source.Build) == "function",
                "[AstralFlow] HomeTab Page Build must be a function")
            local KindCount = (if Source.Entries ~= nil then 1 else 0)
                + (if Source.Content ~= nil then 1 else 0)
                + (if Source.Build ~= nil then 1 else 0)
            assert(KindCount == 1, "[AstralFlow] HomeTab Page requires exactly one of Entries, Content or Build")
            table.insert(Result, {
                Name = Source.Name,
                Icon = Source.Icon,
                Entries = if Source.Entries ~= nil then ResolveEntries(Source.Entries) else nil,
                Content = Source.Content,
                Build = Source.Build,
            })
        end
        return Result
    end
    
    function Configuration._resolveTimeFormat(Value: any): string
        if Value == nil then return "%H:%M" end
        assert(NonBlank(Value), "[AstralFlow] HomeTab TimeFormat must be a non-blank string")
        -- Validate using the same formatter that the future clock provider will use.
        -- A fixed sample timestamp avoids relying on the machine's current time.
        local OK, Sample = pcall(os.date, Value, 946684800)
        assert(OK and type(Sample) == "string", "[AstralFlow] HomeTab TimeFormat must produce a string")
        return Value
    end
    
    function Configuration.Resolve(Home: Config?, Legacy: Config?): Settings?
        assert(Home == nil or Legacy == nil, "[AstralFlow] Specify either Home or HomeTab, not both")
        local Source = if Home ~= nil then Home else Legacy
        assert(Source == nil or type(Source) == "boolean" or type(Source) == "table",
            "[AstralFlow] HomeTab requires a boolean or options table")
        if Source == nil or Source == false then return nil end
    
        local Options: Options = if type(Source) == "table" then Source else {}
        Fields(Options, HOME_FIELDS, "HomeTab")
        assert(Options.Name == nil or NonBlank(Options.Name), "[AstralFlow] HomeTab Name must be a non-blank string")
        assert(Options.SectionName == nil or NonBlank(Options.SectionName), "[AstralFlow] HomeTab SectionName must be a non-blank string")
        OptionalString(Options.Desc, "HomeTab Desc")
        OptionalString(Options.Icon, "HomeTab Icon")
        assert(Options.ShowAvatar == nil or type(Options.ShowAvatar) == "boolean",
            "[AstralFlow] HomeTab ShowAvatar must be a boolean")
        assert(Options.Anonymous == nil or type(Options.Anonymous) == "boolean",
            "[AstralFlow] HomeTab Anonymous must be a boolean")
        OptionalString(Options.Welcome, "HomeTab Welcome")
        OptionalString(Options.Greeting, "HomeTab Greeting")
    
        local Mode = Options.RegionMode
        assert(Mode == nil or Mode == "Player" or Mode == "Server" or Mode == "Auto",
            "[AstralFlow] HomeTab RegionMode must be Player, Server, or Auto")
    
        return {
            Name = Options.Name or "Home",
            Desc = Options.Desc or "Session",
            Icon = Options.Icon or "house",
            ShowAvatar = if Options.ShowAvatar == nil then true else Options.ShowAvatar,
            Anonymous = Options.Anonymous == true,
            RegionMode = Mode or "Player",
            Welcome = Options.Welcome or "Hello, ",
            Greeting = Options.Greeting or "Good to see you.",
            SectionName = Options.SectionName or "System info",
            Stats = ResolveStats(Options.Stats),
            TimeFormat = Configuration._resolveTimeFormat(Options.TimeFormat),
            Pages = ResolvePages(Options.Pages),
        }
    end
    
    -- Return a detached snapshot of already normalized settings. Build functions
    -- are intentionally preserved by identity, but all configuration tables are
    -- copied. This never validates again or executes caller callbacks.
    function Configuration.CloneSettings(Source: Settings): Settings
        local Copy = table.clone(Source)
        Copy.Stats = table.clone(Source.Stats)
        Copy.Pages = {}
        for _, Page in Source.Pages do
            local PageCopy = table.clone(Page)
            local Entries = Page.Entries
            if Entries then
                local EntryCopies: {Entry} = {}
                for _, Entry in Entries do
                    local EntryCopy = table.clone(Entry)
                    if Entry.List then EntryCopy.List = table.clone(Entry.List) end
                    local Changes = Entry.Changes
                    if Changes then EntryCopy.Changes = table.clone(Changes) end
                    table.insert(EntryCopies, EntryCopy)
                end
                PageCopy.Entries = EntryCopies
            end
            table.insert(Copy.Pages, PageCopy)
        end
        return Copy
    end
    
    return Configuration
end

-- Module: Home/CustomPage
__modules["Home/CustomPage"] = function()
    
    -- AstralFlow UI | Home/CustomPage.lua
    -- Lazy, once-per-page Build execution. User GUI stays inside a dedicated host.
    local UI = __require("Utilities/Instance")
    local Theme = __require("Core/Theme")
    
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
end

-- Module: Home/Dashboard
__modules["Home/Dashboard"] = function()
    
    -- AstralFlow UI | Home/Dashboard.lua
    -- Owns the welcome banner and ordered, configurable statistics grid.
    
    local UI = __require("Utilities/Instance")
    local Theme = __require("Core/Theme")
    local InformationCard = __require("Home/InformationCard")
    local Configuration = __require("Home/Configuration")
    local WelcomeBanner = __require("Home/WelcomeBanner")
    local StatisticsGrid = __require("Home/StatisticsGrid")
    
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
end

-- Module: Home/InformationCard
__modules["Home/InformationCard"] = function()
    
    -- AstralFlow UI | Home/InformationCard.lua
    -- A presentation-only information card. Never fetches or polls for data.
    
    local UI = __require("Utilities/Instance")
    local Icons = __require("Utilities/Icons")
    local Theme = __require("Core/Theme")
    
    local InformationCard = {}
    InformationCard.__index = InformationCard
    
    export type Value = string | number
    export type Tone = "Default" | "Accent" | "Success" | "Warning" | "Error"
    export type Config = {
        Title: string,
        Value: Value?,
        Icon: string?,
        Detail: string?,
        Tone: Tone?,
    }
    
    export type CardObject = typeof(setmetatable({} :: {
        Root: Frame,
        _title: TextLabel,
        _valueLabel: TextLabel,
        _detail: TextLabel,
        _icon: ImageLabel,
        _stroke: UIStroke,
        _value: Value?,
        _iconName: string?,
        _tone: Tone,
        _palette: Theme.Palette,
        _destroyed: boolean,
        _onDestroyed: (() -> ())?,
        _onLayoutChanged: (() -> ())?,
        _preferredHeight: number,
        _compact: boolean,
        _gridWidth: UDim?,
        _gridHeight: number?,
    }, InformationCard))
    
    local function ValidateTitle(Title: string)
        assert(type(Title) == "string" and string.find(Title, "%S") ~= nil,
            "[AstralFlow] InformationCard Title must be a non-blank string")
    end
    local function ValidateValue(Value: Value?)
        assert(Value == nil or type(Value) == "string"
            or (type(Value) == "number" and Value == Value and math.abs(Value) < math.huge),
            "[AstralFlow] InformationCard Value must be a string, finite number, or nil")
    end
    local function ValidateIcon(Icon: string?)
        assert(Icon == nil or type(Icon) == "string", "[AstralFlow] InformationCard Icon must be a string or nil")
    end
    local function ValidateDetail(Detail: string?)
        assert(Detail == nil or type(Detail) == "string", "[AstralFlow] InformationCard Detail must be a string or nil")
    end
    local function ValidateTone(Tone: Tone?)
        assert(Tone == nil or Tone == "Default" or Tone == "Accent" or Tone == "Success" or Tone == "Warning" or Tone == "Error",
            "[AstralFlow] Invalid InformationCard Tone")
    end
    
    local function MakeLabel(Parent: Frame, Name: string, Font: Enum.Font, Size: number, Color: Color3): TextLabel
        return UI.Create("TextLabel", {
            Name = Name,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Font = Font,
            TextSize = Size,
            TextColor3 = Color,
            Text = "",
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            RichText = false,
        }, Parent) :: TextLabel
    end
    
    function InformationCard:_layout()
        if self._destroyed then return end
        local Compact = self._compact
        local Left = if self._icon.Visible then (if Compact then 39 else 36) else 11
        local Detail = self._detail.Text ~= ""
        self._detail.Visible = Detail
        self._icon.Size = UDim2.fromOffset(if Compact then 20 else 18, if Compact then 20 else 18)
        self._icon.Position = UDim2.fromOffset(10, if Compact then 12 else 10)
        self._title.TextSize = if Compact then 13 else 12
        self._valueLabel.TextSize = if Compact then 19 else 18
        self._detail.TextSize = if Compact then 12 else 11
        self._title.Position = UDim2.fromOffset(Left, if Compact then 9 else 7)
        self._title.Size = UDim2.new(1, -Left - 10, 0, if Compact then 18 else 16)
        self._valueLabel.Position = UDim2.fromOffset(Left, if Compact then 29 else 25)
        self._valueLabel.Size = UDim2.new(1, -Left - 10, 0, if Compact then 26 else 23)
        self._detail.Position = UDim2.fromOffset(Left, if Compact then 57 else 49)
        self._detail.Size = UDim2.new(1, -Left - 10, 0, if Compact then 18 else 16)
        local Height = if Compact then (if Detail then 83 else 64) else (if Detail then 73 else 56)
        local Changed = Height ~= self._preferredHeight
        self._preferredHeight = Height
        local Width = self._gridWidth or UDim.new(1, 0)
        self.Root.Size = UDim2.new(Width.Scale, Width.Offset, 0, math.max(Height, self._gridHeight or 0))
        if Changed and self._onLayoutChanged then self._onLayoutChanged() end
    end
    
    function InformationCard:_setCompact(Compact: boolean)
        if self._destroyed or self._compact == Compact then return end
        self._compact = Compact
        self:_layout()
    end
    
    -- Grid dimensions do not change a card's intrinsic preferred height, so
    -- shrinking one card's detail can also shrink its paired row correctly.
    function InformationCard:_getPreferredHeight(): number
        return self._preferredHeight
    end
    
    function InformationCard:_setGridSize(Width: UDim, Height: number)
        if self._destroyed then return end
        self._gridWidth = Width
        self._gridHeight = Height
        self.Root.Size = UDim2.new(Width.Scale, Width.Offset, 0, math.max(self._preferredHeight, Height))
    end
    
    function InformationCard:_refreshValue()
        self._valueLabel.Text = if self._value == nil then "Unavailable" else tostring(self._value)
        local Palette = self._palette
        self._valueLabel.TextColor3 = if self._value == nil then Palette.Muted
            elseif self._tone == "Default" then Palette.Text
            else Palette[self._tone]
    end
    
    function InformationCard:_applyTheme(Palette: Theme.Palette)
        if self._destroyed then return end
        self._palette = Palette
        self.Root.BackgroundColor3 = Palette.Input
        self._stroke.Color = Palette.Border
        self._title.TextColor3 = Palette.Muted
        self._detail.TextColor3 = Palette.Muted
        self._icon.ImageColor3 = Palette.Accent
        self:_refreshValue()
    end
    
    function InformationCard.new(Config: Config, Parent: Frame, Palette: Theme.Palette, Order: number): CardObject
        -- Validate every field before mounting any instance.
        assert(type(Config) == "table", "[AstralFlow] InformationCard requires a configuration table")
        ValidateTitle(Config.Title)
        ValidateValue(Config.Value)
        ValidateIcon(Config.Icon)
        ValidateDetail(Config.Detail)
        ValidateTone(Config.Tone)
        local Root = UI.Create("Frame", {
            Name = "InformationCard",
            LayoutOrder = Order,
            Size = UDim2.new(1, 0, 0, 56),
            BackgroundColor3 = Palette.Input,
            BorderSizePixel = 0,
            ClipsDescendants = true,
        }, Parent) :: Frame
        UI.Corner(Root, 6)
        local Stroke = UI.Stroke(Root, Palette.Border, 1, 0.35)
        local Icon = UI.Create("ImageLabel", {
            Name = "Icon",
            Position = UDim2.fromOffset(10, 10),
            Size = UDim2.fromOffset(18, 18),
            BackgroundTransparency = 1,
            ScaleType = Enum.ScaleType.Fit,
            Visible = false,
            ImageColor3 = Palette.Accent,
        }, Root) :: ImageLabel
        local Title = MakeLabel(Root, "Title", Enum.Font.GothamMedium, 12, Palette.Muted)
        local ValueLabel = MakeLabel(Root, "Value", Enum.Font.GothamBold, 18, Palette.Text)
        local Detail = MakeLabel(Root, "Detail", Enum.Font.Gotham, 11, Palette.Muted)
        Title.Text = Config.Title
        Detail.Text = Config.Detail or ""
        local Self = setmetatable({
            Root = Root,
            _title = Title,
            _valueLabel = ValueLabel,
            _detail = Detail,
            _icon = Icon,
            _stroke = Stroke,
            _value = Config.Value,
            _iconName = nil :: string?,
            _tone = (Config.Tone or "Default") :: Tone,
            _palette = Palette,
            _destroyed = false,
            _onDestroyed = nil :: (() -> ())?,
            _onLayoutChanged = nil :: (() -> ())?,
            _preferredHeight = 56,
            _compact = false,
            _gridWidth = nil :: UDim?,
            _gridHeight = nil :: number?,
        }, InformationCard)
        Self:SetIcon(Config.Icon)
        Self:_applyTheme(Palette)
        return Self
    end
    
    function InformationCard:GetValue(): Value? return self._value end
    function InformationCard:SetValue(Value: Value?)
        if self._destroyed then return end
        ValidateValue(Value)
        if self._value == Value then return end
        self._value = Value
        self:_refreshValue()
    end
    
    -- Live measurements update value and semantic tone as one state change.
    -- Validate both before mutating either, and avoid refreshing duplicate pairs.
    -- This is private: existing setters retain their independent behavior.
    function InformationCard:_setMeasurement(Value: Value?, Tone: Tone?)
        if self._destroyed then return end
        ValidateValue(Value)
        ValidateTone(Tone)
        local Resolved: Tone = Tone or "Default"
        if self._value == Value and self._tone == Resolved then return end
        self._value = Value
        self._tone = Resolved
        self:_refreshValue()
    end
    
    function InformationCard:GetTitle(): string return self._title.Text end
    function InformationCard:SetTitle(Title: string)
        if self._destroyed then return end
        ValidateTitle(Title)
        self._title.Text = Title
    end
    
    function InformationCard:GetIcon(): string? return self._iconName end
    function InformationCard:SetIcon(Name: string?)
        if self._destroyed then return end
        ValidateIcon(Name)
        self._iconName = Name
        local Data = Icons.Get(Name)
        self._icon.Image = if Data then Data.Image else ""
        self._icon.ImageRectSize = if Data then Data.ImageRectSize else Vector2.zero
        self._icon.ImageRectOffset = if Data then Data.ImageRectOffset else Vector2.zero
        self._icon.Visible = Data ~= nil
        self:_layout()
    end
    
    function InformationCard:GetDetail(): string? return if self._detail.Text == "" then nil else self._detail.Text end
    function InformationCard:SetDetail(Detail: string?)
        if self._destroyed then return end
        ValidateDetail(Detail)
        self._detail.Text = Detail or ""
        self:_layout()
    end
    
    function InformationCard:GetTone(): Tone return self._tone end
    function InformationCard:SetTone(Tone: Tone?)
        if self._destroyed then return end
        ValidateTone(Tone)
        self._tone = Tone or "Default"
        self:_refreshValue()
    end
    
    function InformationCard:IsDestroyed(): boolean return self._destroyed end
    function InformationCard:Destroy()
        if self._destroyed then return end
        self._destroyed = true
        local OnDestroyed = self._onDestroyed
        self._onDestroyed = nil
        self._onLayoutChanged = nil
        if OnDestroyed then OnDestroyed() end
        self.Root:Destroy()
    end
    
    return InformationCard
end

-- Module: Home/InformationPage
__modules["Home/InformationPage"] = function()
    
    -- AstralFlow UI | Home/InformationPage.lua
    -- Presentation-only page for literal, wrapped information text.
    local TextService = game:GetService("TextService")
    local UI = __require("Utilities/Instance")
    local Theme = __require("Core/Theme")
    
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
end

-- Module: Home/PageManager
__modules["Home/PageManager"] = function()
    
    -- AstralFlow UI | Home/PageManager.lua
    -- Owns Home-only navigation and independently scrolling page shells.
    local UserInputService = game:GetService("UserInputService")
    local UI = __require("Utilities/Instance")
    local Theme = __require("Core/Theme")
    local Tab = __require("Core/Tab")
    local InteractionManager = __require("Core/InteractionManager")
    local Dialog = __require("Overlays/Dialog")
    local Configuration = __require("Home/Configuration")
    local PageNavigation = __require("Home/PageNavigation")
    local ChangelogPage = __require("Home/ChangelogPage")
    local InformationPage = __require("Home/InformationPage")
    local CustomPage = __require("Home/CustomPage")
    
    local PageManager = {}
    PageManager.__index = PageManager
    
    export type Kind = "Overview" | "Changelog" | "Information" | "Custom"
    export type Entry = {
        Index: number, Name: string, Icon: string?, Kind: Kind,
        Config: Configuration.Page?, Scroll: ScrollingFrame,
        Content: Frame?, Placeholder: TextLabel?, Changelog: ChangelogPage.RendererObject?,
        Information: InformationPage.RendererObject?, Custom: CustomPage.RendererObject?,
    }
    export type ManagerObject = typeof(setmetatable({} :: {
        _tab: Tab.TabObject,
        _pages: {Entry},
        _navigation: PageNavigation.NavigationObject?,
        _active: number,
        _palette: Theme.Palette,
        _connections: {RBXScriptConnection},
        _selectionCallback: ((boolean) -> ())?,
        _previousPosition: UDim2,
        _previousSize: UDim2,
        _destroyed: boolean,
    }, PageManager))
    
    local function KindOf(Config: Configuration.Page): Kind
        if Config.Entries ~= nil then return "Changelog" end
        if Config.Content ~= nil then return "Information" end
        return "Custom"
    end
    
    local function MakePage(Parent: Instance, Config: Configuration.Page, Index: number, Palette: Theme.Palette): Entry
        local Scroll = UI.Create("ScrollingFrame", {
            Name = "HomeInternalPage" .. tostring(Index), BackgroundTransparency = 1, BorderSizePixel = 0,
            Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 1, -50),
            CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollingDirection = Enum.ScrollingDirection.Y, ScrollingEnabled = true,
            ScrollBarThickness = 3, ScrollBarImageColor3 = Palette.Accent, ScrollBarImageTransparency = 0.15,
            VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar, ClipsDescendants = true, Visible = false,
        }, Parent) :: ScrollingFrame
        Scroll:SetAttribute("AstralFlowCompact", false)
        UI.Padding(Scroll, 14, 14, 14, 14)
        UI.List(Scroll, {Padding = UDim.new(0, 12)})
        local Content = UI.Create("Frame", {
            Name = "Content", LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, BorderSizePixel = 0,
        }, Scroll) :: Frame
        UI.List(Content, {Padding = UDim.new(0, 8)})
        local Changelog: ChangelogPage.RendererObject? = nil
        local Information: InformationPage.RendererObject? = nil
        local Custom: CustomPage.RendererObject? = nil
        local Kind = KindOf(Config)
        if Config.Entries ~= nil then
            Changelog = ChangelogPage.new(Content, Config.Entries, Palette)
        elseif Config.Content ~= nil then
            Information = InformationPage.new(Content, Config.Content, Palette)
        else
            Custom = CustomPage.new(Content, Config.Name, assert(Config.Build), Palette)
        end
        return {Index = Index, Name = Config.Name, Icon = Config.Icon, Kind = Kind,
            Config = Config, Scroll = Scroll, Content = Content, Placeholder = nil, Changelog = Changelog, Information = Information, Custom = Custom}
    end
    
    local function EffectivelyVisible(Root: Instance): boolean
        local Current: Instance? = Root
        while Current do
            if Current:IsA("GuiObject") and not Current.Visible then return false end
            if Current:IsA("ScreenGui") and not Current.Enabled then return false end
            Current = Current.Parent
        end
        return Root:IsDescendantOf(game)
    end
    
    local function CancelWithin(Page: ScrollingFrame)
        InteractionManager.CancelWithin(Page)
        local Focused = UserInputService:GetFocusedTextBox()
        if Focused and Focused:IsDescendantOf(Page) then Focused:ReleaseFocus() end
    end
    
    function PageManager:_layout()
        if self._destroyed then return end
        local Nav = self._navigation
        if not Nav then return end
        local Compact = self._tab.Page:GetAttribute("AstralFlowCompact") == true
        Nav:SetCompact(Compact)
        local Top = Nav:GetInset()
        for _, Entry in self._pages do
            local Page = Entry.Scroll
            Page.Position = UDim2.fromOffset(0, Top)
            Page.Size = UDim2.new(1, 0, 1, -Top)
            if Entry.Kind ~= "Overview" then
                Page:SetAttribute("AstralFlowCompact", Compact)
                if Entry.Changelog then Entry.Changelog:_setCompact(Compact) end
                if Entry.Information then Entry.Information:_setCompact(Compact) end
                if Entry.Custom then Entry.Custom:_setCompact(Compact) end
                if self._destroyed then return end
                local Padding = Page:FindFirstChildOfClass("UIPadding")
                if Padding then
                    local Inset = UDim.new(0, if Compact then 10 else 14)
                    Padding.PaddingLeft, Padding.PaddingRight = Inset, Inset
                    Padding.PaddingTop, Padding.PaddingBottom = Inset, Inset
                end
            end
        end
    end
    
    function PageManager:_syncVisibility()
        if self._destroyed then return end
        local Selected, ActiveIndex = self._tab.IsSelected, self._active
        local function Current(): boolean
            return not self._destroyed and self._tab.IsSelected == Selected and self._active == ActiveIndex
        end
        for Index, Entry in self._pages do
            Entry.Scroll.Visible = Selected and Index == ActiveIndex
            -- Visibility listeners may reenter selection or dispose the window.
            if not Current() then return end
        end
        local Nav = self._navigation
        if Nav then Nav:SetVisible(Selected) end
        if Selected and Current() then
            local Active = self._pages[ActiveIndex]
            if Active and Active.Custom then Active.Custom:Start() end
        end
    end
    
    function PageManager:_setTabSelected(Selected: boolean)
        if self._destroyed then return end
        self:_syncVisibility()
        if not self._destroyed and not Selected and not self._tab.IsSelected then
            local Entry = self._pages[self._active]
            if Entry then CancelWithin(Entry.Scroll) end
        end
    end
    
    function PageManager:_applyTheme(Palette: Theme.Palette)
        if self._destroyed then return end
        self._palette = Palette
        local Nav = self._navigation
        if Nav then Nav:_applyTheme(Palette) end
        for _, Entry in self._pages do
            if Entry.Kind ~= "Overview" then Entry.Scroll.ScrollBarImageColor3 = Palette.Accent end
            if Entry.Placeholder then Entry.Placeholder.TextColor3 = Palette.Muted end
            if Entry.Changelog then Entry.Changelog:_applyTheme(Palette) end
            if Entry.Information then Entry.Information:_applyTheme(Palette) end
            if Entry.Custom then Entry.Custom:_applyTheme(Palette) end
        end
    end
    
    function PageManager:GetPage(Index: number): Entry?
        if self._destroyed or type(Index) ~= "number" or Index % 1 ~= 0 then return nil end
        return self._pages[Index]
    end
    
    function PageManager:GetPages(): {Entry}
        return table.clone(self._pages)
    end
    
    function PageManager:GetActivePage(): Entry?
        return self:GetPage(self._active)
    end
    
    function PageManager:GetActiveIndex(): number?
        return if self._destroyed then nil else self._active
    end
    
    -- Internal programmatic selection: valid even while Home is not the active tab.
    -- Gesture-facing activation has a separate effective-visibility/modal guard.
    function PageManager:Select(Index: number): boolean
        local Target = self:GetPage(Index)
        if not Target then return false end
        if self._active == Index then return true end
        local Previous = self._pages[self._active]
        self._active = Index
        self:_syncVisibility()
        if self._destroyed then return false end
        local Nav = self._navigation
        if Nav and self._active == Index then Nav:SetSelected(Index) end
        -- Never cancel a restored page if a visibility listener reentered selection.
        if Previous and self._active ~= Previous.Index then CancelWithin(Previous.Scroll) end
        return not self._destroyed and self._active == Index
    end
    
    function PageManager:_activate(Index: number): boolean
        local Nav = self._navigation
        if self._destroyed or not self._tab.IsSelected or not Nav
            or not EffectivelyVisible(Nav.Root) or Dialog._hasMountedModal() then return false end
        return self:Select(Index)
    end
    
    function PageManager.new(Object: Tab.TabObject, Pages: {Configuration.Page}, Palette: Theme.Palette): ManagerObject
        assert(#Pages > 0 and not Object:IsDestroyed(), "[AstralFlow] Home page manager requires an active tab and pages")
        local Parent = assert(Object.Page.Parent, "[AstralFlow] Home tab page is not mounted")
        local Self = setmetatable({
            _tab = Object, _pages = {} :: {Entry}, _navigation = nil :: PageNavigation.NavigationObject?,
            _active = 1, _palette = Palette, _connections = {} :: {RBXScriptConnection},
            _selectionCallback = nil :: ((boolean) -> ())?, _previousPosition = Object.Page.Position,
            _previousSize = Object.Page.Size, _destroyed = false,
        }, PageManager)
        -- Index, not user-visible title, is the internal identity. A configured
        -- page named Overview cannot replace the built-in dashboard.
        table.insert(Self._pages, {Index = 1, Name = "Overview", Icon = "house", Kind = "Overview",
            Config = nil, Scroll = Object.Page, Content = nil, Placeholder = nil, Changelog = nil, Information = nil, Custom = nil})
        local Items: {PageNavigation.Item} = {{Name = "Overview", Icon = "house"}}
        for _, Config in Pages do
            local Entry = MakePage(Parent, Config, #Self._pages + 1, Palette)
            table.insert(Self._pages, Entry)
            table.insert(Items, {Name = Entry.Name, Icon = Entry.Icon})
        end
        Self._navigation = PageNavigation.new(Parent, Items, Palette, function(Index) return Self:_activate(Index) end)
        local function Selected(Active: boolean) Self:_setTabSelected(Active) end
        Self._selectionCallback = Selected
        Object._onSelectionChanged = Selected
        table.insert(Self._connections, Object.Page:GetAttributeChangedSignal("AstralFlowCompact"):Connect(function() Self:_layout() end))
        Self:_layout()
        Self:_syncVisibility()
        return Self
    end
    
    function PageManager:IsDestroyed(): boolean return self._destroyed end
    
    function PageManager:Destroy()
        if self._destroyed then return end
        self._destroyed = true
        local Object = self._tab
        if Object._onSelectionChanged == self._selectionCallback then Object._onSelectionChanged = nil end
        self._selectionCallback = nil
        for _, Connection in self._connections do Connection:Disconnect() end
        table.clear(self._connections)
        local Nav = self._navigation
        self._navigation = nil
        if Nav then Nav:Destroy() end
        local Pages = self._pages
        self._pages = {}
        for _, Entry in Pages do
            if Entry.Kind ~= "Overview" then
                Entry.Scroll.Visible = false
                CancelWithin(Entry.Scroll)
                if Entry.Changelog then Entry.Changelog:Destroy() end
                if Entry.Information then Entry.Information:Destroy() end
                if Entry.Custom then Entry.Custom:Destroy() end
                Entry.Scroll:Destroy()
            end
        end
        if not Object:IsDestroyed() then
            Object.Page.Position = self._previousPosition
            Object.Page.Size = self._previousSize
            Object.Page.Visible = Object.IsSelected
        end
    end
    
    return PageManager
end

-- Module: Home/PageNavigation
__modules["Home/PageNavigation"] = function()
    
    -- AstralFlow UI | Home/PageNavigation.lua
    -- Fixed horizontal navigation strip; no changes to the main tab registry.
    local TextService = game:GetService("TextService")
    local UI = __require("Utilities/Instance")
    local Icons = __require("Utilities/Icons")
    local Theme = __require("Core/Theme")
    
    local PageNavigation = {}
    PageNavigation.__index = PageNavigation
    
    export type Item = {Name: string, Icon: string?}
    type ButtonEntry = {
        Root: TextButton, Label: TextLabel, Icon: ImageLabel, Indicator: Frame,
        HasIcon: boolean, Hovered: boolean, Width: number, Left: number,
    }
    export type NavigationObject = typeof(setmetatable({} :: {
        Root: ScrollingFrame,
        _items: {ButtonEntry},
        _palette: Theme.Palette,
        _active: number,
        _compact: boolean,
        _destroyed: boolean,
        _connections: {RBXScriptConnection},
        _onSelect: ((number) -> boolean)?,
    }, PageNavigation))
    
    local GAP = 5
    local function ValidIndex(Index: number): boolean
        return type(Index) == "number" and Index % 1 == 0 and Index >= 1
    end
    local function Measure(Name: string, HasIcon: boolean): number
        local Ok, Bounds = pcall(function()
            return TextService:GetTextSize(Name, 13, Enum.Font.GothamMedium, Vector2.new(10000, 40))
        end)
        local Width = if Ok then Bounds.X else 100
        return math.clamp(math.ceil(Width + (if HasIcon then 46 else 24)), 96, 190)
    end
    
    function PageNavigation:_paint(Index: number)
        local Item = self._items[Index]
        if not Item then return end
        local P = self._palette
        local Selected = self._active == Index
        Item.Root.BackgroundColor3 = if Selected then P.Hover:Lerp(P.Accent, 0.08) else P.Hover
        Item.Root.BackgroundTransparency = if Selected then 0 elseif Item.Hovered then 0.35 else 1
        Item.Label.TextColor3 = if Selected or Item.Hovered then P.Text else P.Muted
        Item.Icon.ImageColor3 = if Selected then P.Accent elseif Item.Hovered then P.Text else P.Muted
        Item.Indicator.BackgroundColor3 = P.Accent
        Item.Indicator.Visible = Selected
    end
    
    function PageNavigation:_reveal()
        if self._destroyed then return end
        local Item = self._items[self._active]
        local Width = self.Root.AbsoluteWindowSize.X
        if not Item or Width <= 0 then return end
        local X = self.Root.CanvasPosition.X
        if Item.Left < X or Width < Item.Width then X = Item.Left
        elseif Item.Left + Item.Width > X + Width then X = Item.Left + Item.Width - Width end
        local Max = math.max(0, self.Root.CanvasSize.X.Offset - Width)
        self.Root.CanvasPosition = Vector2.new(math.clamp(X, 0, Max), 0)
    end
    
    function PageNavigation:GetInset(): number
        return if self._compact then 56 else 50
    end
    
    function PageNavigation:SetCompact(Compact: boolean)
        if self._destroyed then return end
        self._compact = Compact
        local Inset = if Compact then 10 else 14
        local Height = if Compact then 44 else 38
        self.Root.Position = UDim2.fromOffset(Inset, 6)
        self.Root.Size = UDim2.new(1, -Inset * 2, 0, Height)
        local X = 0
        for _, Item in self._items do
            Item.Left = X
            Item.Root.Position = UDim2.fromOffset(X, 0)
            Item.Root.Size = UDim2.fromOffset(Item.Width, Height - 4)
            X += Item.Width + GAP
        end
        self.Root.CanvasSize = UDim2.fromOffset(math.max(0, X - GAP), 0)
        self:_reveal()
    end
    
    function PageNavigation:SetSelected(Index: number)
        if self._destroyed or not ValidIndex(Index) or not self._items[Index] then return end
        self._active = Index
        for I in self._items do self:_paint(I) end
        self:_reveal()
    end
    
    function PageNavigation:SetVisible(Visible: boolean)
        if self._destroyed then return end
        self.Root.Visible = Visible
        if not Visible then
            for I, Item in self._items do Item.Hovered = false; self:_paint(I) end
        else self:_reveal() end
    end
    
    function PageNavigation:_applyTheme(Palette: Theme.Palette)
        if self._destroyed then return end
        self._palette = Palette
        self.Root.ScrollBarImageColor3 = Palette.Accent
        for I in self._items do self:_paint(I) end
    end
    
    function PageNavigation:GetButton(Index: number): TextButton?
        if self._destroyed or not ValidIndex(Index) then return nil end
        local Item = self._items[Index]
        return if Item then Item.Root else nil
    end
    
    function PageNavigation:_activate(Index: number): boolean
        if self._destroyed or not self.Root.Visible or not ValidIndex(Index) or not self._items[Index] then return false end
        local Select = self._onSelect
        return if Select then Select(Index) else false
    end
    
    function PageNavigation.new(Parent: Instance, Items: {Item}, Palette: Theme.Palette, Select: (number) -> boolean): NavigationObject
        local Root = UI.Create("ScrollingFrame", {
            Name = "HomePageNavigation", BackgroundTransparency = 1, BorderSizePixel = 0,
            Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -28, 0, 38),
            CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.None,
            ScrollingDirection = Enum.ScrollingDirection.X, ScrollingEnabled = true,
            ScrollBarThickness = 3, ScrollBarImageColor3 = Palette.Accent, ScrollBarImageTransparency = 0.15,
            HorizontalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
            ClipsDescendants = true, Visible = false,
        }, Parent) :: ScrollingFrame
        local Self = setmetatable({
            Root = Root, _items = {} :: {ButtonEntry}, _palette = Palette, _active = 1,
            _compact = false, _destroyed = false, _connections = {} :: {RBXScriptConnection},
            _onSelect = Select :: ((number) -> boolean)?,
        }, PageNavigation)
        for Index, Config in Items do
            local Data = Icons.Get(Config.Icon)
            local HasIcon = Data ~= nil
            local Button = UI.Create("TextButton", {
                Name = "PageButton" .. tostring(Index), Text = "", AutoButtonColor = false,
                BorderSizePixel = 0, BackgroundColor3 = Palette.Hover, BackgroundTransparency = 1,
            }, Root) :: TextButton
            UI.Corner(Button, 6)
            local Icon = UI.Create("ImageLabel", {
                Name = "Icon", Position = UDim2.new(0, 10, 0.5, -8), Size = UDim2.fromOffset(16, 16),
                BackgroundTransparency = 1, Image = if Data then Data.Image else "",
                ImageRectSize = if Data then Data.ImageRectSize else Vector2.zero,
                ImageRectOffset = if Data then Data.ImageRectOffset else Vector2.zero,
                ImageColor3 = Palette.Muted, ScaleType = Enum.ScaleType.Fit, Visible = HasIcon,
            }, Button) :: ImageLabel
            local Left = if HasIcon then 33 else 12
            local Label = UI.Create("TextLabel", {
                Name = "Label", Text = Config.Name, Position = UDim2.fromOffset(Left, 0),
                Size = UDim2.new(1, -Left - 10, 1, 0), BackgroundTransparency = 1,
                TextColor3 = Palette.Muted, TextSize = 13, Font = Enum.Font.GothamMedium,
                TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
            }, Button) :: TextLabel
            local Indicator = UI.Create("Frame", {
                Name = "ActiveIndicator", AnchorPoint = Vector2.new(0.5, 1),
                Position = UDim2.new(0.5, 0, 1, -2), Size = UDim2.fromOffset(22, 2),
                BackgroundColor3 = Palette.Accent, BorderSizePixel = 0, Visible = false,
            }, Button) :: Frame
            UI.Corner(Indicator, 1)
            local Entry: ButtonEntry = {Root = Button, Label = Label, Icon = Icon, Indicator = Indicator,
                HasIcon = HasIcon, Hovered = false, Width = Measure(Config.Name, HasIcon), Left = 0}
            table.insert(Self._items, Entry)
            table.insert(Self._connections, Button.Activated:Connect(function() Self:_activate(Index) end))
            table.insert(Self._connections, Button.MouseEnter:Connect(function()
                if Self._destroyed then return end
                Entry.Hovered = true; Self:_paint(Index)
            end))
            table.insert(Self._connections, Button.MouseLeave:Connect(function()
                if Self._destroyed then return end
                Entry.Hovered = false; Self:_paint(Index)
            end))
        end
        table.insert(Self._connections, Root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() Self:_reveal() end))
        Self:SetCompact(false); Self:SetSelected(1)
        return Self
    end
    
    function PageNavigation:IsDestroyed(): boolean return self._destroyed end
    
    function PageNavigation:Destroy()
        if self._destroyed then return end
        self._destroyed = true
        self._onSelect = nil
        for _, Connection in self._connections do Connection:Disconnect() end
        table.clear(self._connections); table.clear(self._items)
        self.Root:Destroy()
    end
    
    return PageNavigation
end

-- Module: Home/ProviderManager
__modules["Home/ProviderManager"] = function()
    
    -- AstralFlow UI | Home/ProviderManager.lua
    -- Per-Home provider lifecycle. Payload interpretation and caching belong to
    -- individual providers; the manager does not poll or call Roblox services.
    
    local ProviderManager = {}
    ProviderManager.__index = ProviderManager
    
    export type Cleanup = () -> ()
    export type Context = {
        IsActive: () -> boolean,
        Publish: (Payload: any) -> boolean,
        Defer: (Callback: Cleanup) -> (),
    }
    export type StartProvider = (Context) -> ()
    export type ApplyResult = (Payload: any) -> ()
    export type State = "Registered" | "Starting" | "Active" | "Failed" | "Stopped"
    
    type Run = {
        Active: boolean,
        Cleanups: {Cleanup},
    }
    type Entry = {
        Key: string,
        Start: StartProvider,
        Apply: ApplyResult,
        State: State,
        Run: Run?,
    }
    
    export type ManagerObject = typeof(setmetatable({} :: {
        _enabled: {[string]: boolean},
        _entries: {[string]: Entry},
        _order: {Entry},
        _running: boolean,
        _stopping: boolean,
        _destroyed: boolean,
    }, ProviderManager))
    
    local function ValidKey(Key: any): boolean
        return type(Key) == "string" and string.find(Key, "%S") ~= nil
    end
    
    local function CleanupSafely(Key: string, Callback: Cleanup)
        local Ok, Err = pcall(Callback)
        if not Ok then
            warn("[AstralFlow] Home provider '" .. Key .. "' cleanup failed: " .. tostring(Err))
        end
    end
    
    local function Finish(Entry: Entry, State: State)
        local Run = Entry.Run
        -- Invalidate before any user/provider callback can reenter the manager.
        Entry.Run = nil
        Entry.State = State
        if not Run then return end
        Run.Active = false
        local Callbacks = Run.Cleanups
        Run.Cleanups = {}
        for Index = #Callbacks, 1, -1 do
            CleanupSafely(Entry.Key, Callbacks[Index])
        end
    end
    
    function ProviderManager.new(EnabledKeys: {string}): ManagerObject
        assert(type(EnabledKeys) == "table", "[AstralFlow] Home provider keys must be an array")
        local Enabled: {[string]: boolean} = {}
        local Count, Highest = 0, 0
        for Index, Key in pairs(EnabledKeys) do
            assert(type(Index) == "number" and Index >= 1 and Index % 1 == 0,
                "[AstralFlow] Home provider keys must be a dense array")
            assert(ValidKey(Key) and not Enabled[Key], "[AstralFlow] Invalid or duplicate Home provider key")
            Enabled[Key] = true
            Count += 1
            Highest = math.max(Highest, Index)
        end
        assert(Count == Highest, "[AstralFlow] Home provider keys must be a dense array")
    
        return setmetatable({
            _enabled = Enabled,
            _entries = {} :: {[string]: Entry},
            _order = {} :: {Entry},
            _running = false,
            _stopping = false,
            _destroyed = false,
        }, ProviderManager)
    end
    
    function ProviderManager:_launch(Entry: Entry)
        if self._destroyed or not self._running or Entry.Run or self._entries[Entry.Key] ~= Entry then return end
        local Run: Run = {Active = true, Cleanups = {}}
        Entry.Run = Run
        Entry.State = "Starting"
    
        local function Current(): boolean
            return Run.Active and self._running and not self._destroyed
                and self._entries[Entry.Key] == Entry and Entry.Run == Run
        end
    
        local ProviderContext: Context = {
            IsActive = Current,
            Publish = function(Payload: any): boolean
                if not Current() then return false end
                -- Result sinks must be synchronous. A failed sink cannot break
                -- the provider or other providers; a later result may recover.
                local Ok, Err = pcall(Entry.Apply, Payload)
                if not Ok then
                    warn("[AstralFlow] Home provider '" .. Entry.Key .. "' result failed: " .. tostring(Err))
                    return false
                end
                return Current()
            end,
            Defer = function(Callback: Cleanup)
                assert(type(Callback) == "function", "[AstralFlow] Provider cleanup must be a function")
                if Current() then
                    table.insert(Run.Cleanups, Callback)
                else
                    -- A yielding Start may acquire a resource after teardown.
                    -- Release it immediately rather than retaining it forever.
                    CleanupSafely(Entry.Key, Callback)
                end
            end,
        }
    
        -- Initialization never blocks CreateWindow or tab selection. Engine
        -- requests already in flight may finish, but stale contexts cannot publish.
        task.defer(function()
            if not Current() then return end
            Entry.State = "Active"
            local Ok, Err = pcall(Entry.Start, ProviderContext)
            if not Ok and Current() then
                warn("[AstralFlow] Home provider '" .. Entry.Key .. "' start failed: " .. tostring(Err))
                Finish(Entry, "Failed")
            end
        end)
    end
    
    -- Register only enabled keys. Duplicates and disabled keys are safe no-ops.
    -- The result sink may route a stat payload to a card or an identity payload
    -- to the banner; the provider manager intentionally knows neither shape.
    function ProviderManager:Register(Key: string, Start: StartProvider, Apply: ApplyResult): boolean
        if self._destroyed or self._stopping then return false end
        assert(ValidKey(Key), "[AstralFlow] Invalid Home provider key")
        assert(type(Start) == "function" and type(Apply) == "function",
            "[AstralFlow] Home provider requires start and result functions")
        if not self._enabled[Key] or self._entries[Key] then return false end
    
        local Entry: Entry = {Key = Key, Start = Start, Apply = Apply, State = "Registered", Run = nil}
        self._entries[Key] = Entry
        table.insert(self._order, Entry)
        if self._running then self:_launch(Entry) end
        return true
    end
    
    function ProviderManager:Start(): boolean
        if self._destroyed or self._stopping or self._running then return false end
        self._running = true
        for _, Entry in self._order do
            self:_launch(Entry)
        end
        return true
    end
    
    function ProviderManager:Stop(): boolean
        if self._destroyed or self._stopping or not self._running then return false end
        self._running = false
        self._stopping = true
        for _, Entry in table.clone(self._order) do
            if self._entries[Entry.Key] == Entry then Finish(Entry, "Stopped") end
        end
        self._stopping = false
        return true
    end
    
    function ProviderManager:Remove(Key: string): boolean
        if self._destroyed or self._stopping then return false end
        local Entry = self._entries[Key]
        if not Entry then return false end
        self._entries[Key] = nil
        local Index = table.find(self._order, Entry)
        if Index then table.remove(self._order, Index) end
        Finish(Entry, "Stopped")
        return true
    end
    
    -- Only the Home owner may change the set of permitted keys. Register still
    -- rejects omitted/disabled keys; Remove alone retains the existing contract.
    function ProviderManager:_setKeyEnabled(Key: string, Enabled: boolean): boolean
        if self._destroyed or self._stopping then return false end
        assert(ValidKey(Key), "[AstralFlow] Invalid Home provider key")
        assert(type(Enabled) == "boolean", "[AstralFlow] Provider enabled state must be boolean")
        if Enabled then
            self._enabled[Key] = true
        else
            self._enabled[Key] = nil
            self:Remove(Key)
        end
        return not self._destroyed
    end
    
    function ProviderManager:GetState(Key: string): State?
        local Entry = self._entries[Key]
        return if Entry then Entry.State else nil
    end
    
    function ProviderManager:GetProviderCount(): number
        return #self._order
    end
    
    -- Includes queued starts and live contexts, not failed or stopped providers.
    function ProviderManager:GetActiveCount(): number
        if not self._running or self._destroyed then return 0 end
        local Count = 0
        for _, Entry in self._order do
            if Entry.Run and Entry.Run.Active then Count += 1 end
        end
        return Count
    end
    
    function ProviderManager:IsRunning(): boolean return self._running end
    function ProviderManager:IsDestroyed(): boolean return self._destroyed end
    
    function ProviderManager:Destroy()
        if self._destroyed then return end
        self._destroyed = true
        self._running = false
        local Entries = self._order
        self._order = {}
        table.clear(self._entries)
        table.clear(self._enabled)
        for _, Entry in Entries do Finish(Entry, "Stopped") end
    end
    
    return ProviderManager
end

-- Module: Home/Providers/CountryNames
__modules["Home/Providers/CountryNames"] = function()
    
    -- ISO alpha-2 display names, from public-domain tzdb iso3166.tab.
    -- Common English display-name adaptations. No network access.
    local Names: {[string]: string} = {
        AD = "Andorra",
        AE = "United Arab Emirates",
        AF = "Afghanistan",
        AG = "Antigua & Barbuda",
        AI = "Anguilla",
        AL = "Albania",
        AM = "Armenia",
        AO = "Angola",
        AQ = "Antarctica",
        AR = "Argentina",
        AS = "Samoa (American)",
        AT = "Austria",
        AU = "Australia",
        AW = "Aruba",
        AX = "Åland Islands",
        AZ = "Azerbaijan",
        BA = "Bosnia & Herzegovina",
        BB = "Barbados",
        BD = "Bangladesh",
        BE = "Belgium",
        BF = "Burkina Faso",
        BG = "Bulgaria",
        BH = "Bahrain",
        BI = "Burundi",
        BJ = "Benin",
        BL = "St Barthelemy",
        BM = "Bermuda",
        BN = "Brunei",
        BO = "Bolivia",
        BQ = "Caribbean NL",
        BR = "Brazil",
        BS = "Bahamas",
        BT = "Bhutan",
        BV = "Bouvet Island",
        BW = "Botswana",
        BY = "Belarus",
        BZ = "Belize",
        CA = "Canada",
        CC = "Cocos (Keeling) Islands",
        CD = "Democratic Republic of the Congo",
        CF = "Central African Rep.",
        CG = "Republic of the Congo",
        CH = "Switzerland",
        CI = "Côte d’Ivoire",
        CK = "Cook Islands",
        CL = "Chile",
        CM = "Cameroon",
        CN = "China",
        CO = "Colombia",
        CR = "Costa Rica",
        CU = "Cuba",
        CV = "Cape Verde",
        CW = "Curaçao",
        CX = "Christmas Island",
        CY = "Cyprus",
        CZ = "Czechia",
        DE = "Germany",
        DJ = "Djibouti",
        DK = "Denmark",
        DM = "Dominica",
        DO = "Dominican Republic",
        DZ = "Algeria",
        EC = "Ecuador",
        EE = "Estonia",
        EG = "Egypt",
        EH = "Western Sahara",
        ER = "Eritrea",
        ES = "Spain",
        ET = "Ethiopia",
        FI = "Finland",
        FJ = "Fiji",
        FK = "Falkland Islands",
        FM = "Micronesia",
        FO = "Faroe Islands",
        FR = "France",
        GA = "Gabon",
        GB = "United Kingdom",
        GD = "Grenada",
        GE = "Georgia",
        GF = "French Guiana",
        GG = "Guernsey",
        GH = "Ghana",
        GI = "Gibraltar",
        GL = "Greenland",
        GM = "Gambia",
        GN = "Guinea",
        GP = "Guadeloupe",
        GQ = "Equatorial Guinea",
        GR = "Greece",
        GS = "South Georgia & the South Sandwich Islands",
        GT = "Guatemala",
        GU = "Guam",
        GW = "Guinea-Bissau",
        GY = "Guyana",
        HK = "Hong Kong",
        HM = "Heard Island & McDonald Islands",
        HN = "Honduras",
        HR = "Croatia",
        HT = "Haiti",
        HU = "Hungary",
        ID = "Indonesia",
        IE = "Ireland",
        IL = "Israel",
        IM = "Isle of Man",
        IN = "India",
        IO = "British Indian Ocean Territory",
        IQ = "Iraq",
        IR = "Iran",
        IS = "Iceland",
        IT = "Italy",
        JE = "Jersey",
        JM = "Jamaica",
        JO = "Jordan",
        JP = "Japan",
        KE = "Kenya",
        KG = "Kyrgyzstan",
        KH = "Cambodia",
        KI = "Kiribati",
        KM = "Comoros",
        KN = "St Kitts & Nevis",
        KP = "North Korea",
        KR = "South Korea",
        KW = "Kuwait",
        KY = "Cayman Islands",
        KZ = "Kazakhstan",
        LA = "Laos",
        LB = "Lebanon",
        LC = "St Lucia",
        LI = "Liechtenstein",
        LK = "Sri Lanka",
        LR = "Liberia",
        LS = "Lesotho",
        LT = "Lithuania",
        LU = "Luxembourg",
        LV = "Latvia",
        LY = "Libya",
        MA = "Morocco",
        MC = "Monaco",
        MD = "Moldova",
        ME = "Montenegro",
        MF = "St Martin (French)",
        MG = "Madagascar",
        MH = "Marshall Islands",
        MK = "North Macedonia",
        ML = "Mali",
        MM = "Myanmar (Burma)",
        MN = "Mongolia",
        MO = "Macao",
        MP = "Northern Mariana Islands",
        MQ = "Martinique",
        MR = "Mauritania",
        MS = "Montserrat",
        MT = "Malta",
        MU = "Mauritius",
        MV = "Maldives",
        MW = "Malawi",
        MX = "Mexico",
        MY = "Malaysia",
        MZ = "Mozambique",
        NA = "Namibia",
        NC = "New Caledonia",
        NE = "Niger",
        NF = "Norfolk Island",
        NG = "Nigeria",
        NI = "Nicaragua",
        NL = "Netherlands",
        NO = "Norway",
        NP = "Nepal",
        NR = "Nauru",
        NU = "Niue",
        NZ = "New Zealand",
        OM = "Oman",
        PA = "Panama",
        PE = "Peru",
        PF = "French Polynesia",
        PG = "Papua New Guinea",
        PH = "Philippines",
        PK = "Pakistan",
        PL = "Poland",
        PM = "St Pierre & Miquelon",
        PN = "Pitcairn",
        PR = "Puerto Rico",
        PS = "Palestine",
        PT = "Portugal",
        PW = "Palau",
        PY = "Paraguay",
        QA = "Qatar",
        RE = "Réunion",
        RO = "Romania",
        RS = "Serbia",
        RU = "Russia",
        RW = "Rwanda",
        SA = "Saudi Arabia",
        SB = "Solomon Islands",
        SC = "Seychelles",
        SD = "Sudan",
        SE = "Sweden",
        SG = "Singapore",
        SH = "St Helena",
        SI = "Slovenia",
        SJ = "Svalbard & Jan Mayen",
        SK = "Slovakia",
        SL = "Sierra Leone",
        SM = "San Marino",
        SN = "Senegal",
        SO = "Somalia",
        SR = "Suriname",
        SS = "South Sudan",
        ST = "Sao Tome & Principe",
        SV = "El Salvador",
        SX = "St Maarten (Dutch)",
        SY = "Syria",
        SZ = "Eswatini (Swaziland)",
        TC = "Turks & Caicos Is",
        TD = "Chad",
        TF = "French S. Terr.",
        TG = "Togo",
        TH = "Thailand",
        TJ = "Tajikistan",
        TK = "Tokelau",
        TL = "East Timor",
        TM = "Turkmenistan",
        TN = "Tunisia",
        TO = "Tonga",
        TR = "Türkiye",
        TT = "Trinidad & Tobago",
        TV = "Tuvalu",
        TW = "Taiwan",
        TZ = "Tanzania",
        UA = "Ukraine",
        UG = "Uganda",
        UM = "US minor outlying islands",
        US = "United States",
        UY = "Uruguay",
        UZ = "Uzbekistan",
        VA = "Vatican City",
        VC = "St Vincent",
        VE = "Venezuela",
        VG = "Virgin Islands (UK)",
        VI = "Virgin Islands (US)",
        VN = "Vietnam",
        VU = "Vanuatu",
        WF = "Wallis & Futuna",
        WS = "Samoa (western)",
        YE = "Yemen",
        YT = "Mayotte",
        ZA = "South Africa",
        ZM = "Zambia",
        ZW = "Zimbabwe",
    }
    return table.freeze(Names)
end

-- Module: Home/Providers/Environment
__modules["Home/Providers/Environment"] = function()
    
    -- AstralFlow UI | Home/Providers/Environment.lua
    -- Local execution environment label. No HTTP, fingerprinting, or polling.
    local ProviderManager = __require("Home/ProviderManager")
    
    local Environment = {}
    
    export type Result = {
        Name: string?,
        Version: string?,
    }
    
    export type Dependencies = {
        IsStudio: () -> boolean,
        Lookup: (Name: string) -> any,
    }
    
    -- Optional names exposed by some host runtimes. Read only these two globals;
    -- never invoke unknown hooks or treat an absent hook as proof of identity.
    local DETECTORS = table.freeze({"identifyexecutor", "getexecutorname"})
    
    local function ValidText(Value: any): string?
        if type(Value) ~= "string" then return nil end
        local Name = string.match(Value, "^%s*(.-)%s*$")
        if not Name or Name == "" or #Name > 128 or string.find(Name, "%c") then return nil end
        local Ok, Length = pcall(utf8.len, Name)
        if not Ok or Length == nil then return nil end
        return Name
    end
    
    -- Pure dependency seam for tests. Studio always takes priority. When neither
    -- optional detector exists, Roblox Client is a generic fallback, not an
    -- assertion that a host can never have injected code.
    function Environment.Resolve(Deps: Dependencies): (string?, string?)
        local Ok, Studio = pcall(Deps.IsStudio)
        if not Ok or type(Studio) ~= "boolean" then return nil, nil end
        if Studio then return "Roblox Studio", nil end
    
        local Failed = false
        for _, Key in DETECTORS do
            local Read, Detector = pcall(Deps.Lookup, Key)
            if not Read then
                Failed = true
            elseif Detector ~= nil then
                if type(Detector) == "function" then
                    local Called, Value, Version = pcall(Detector)
                    local Name = if Called then ValidText(Value) else nil
                    -- An invalid/missing version must never discard a valid name.
                    if Name then return Name, ValidText(Version) end
                end
                Failed = true
            end
        end
        return (if Failed then nil else "Roblox Client"), nil
    end
    
    local function DefaultDependencies(): Dependencies
        return {
            IsStudio = function()
                return game:GetService("RunService"):IsStudio()
            end,
            Lookup = function(Name: string): any
                -- Evaluate in this function's script environment, not a caller's
                -- environment. Optional globals need not exist in Studio or a
                -- normal client. Do not read or send any other host information.
                return (getfenv(1) :: {[string]: any})[Name]
            end,
        }
    end
    
    -- Manager schedules this once and invalidates the context on teardown.
    -- Resolution may yield if a host's optional detector yields; recheck active
    -- before publishing and do not schedule further work.
    function Environment.Start(Context: ProviderManager.Context, Deps: Dependencies?)
        if not Context.IsActive() then return end
        local Name, Version = Environment.Resolve(Deps or DefaultDependencies())
        local Result: Result = {Name = Name, Version = Version}
        if Context.IsActive() then Context.Publish(Result) end
    end
    
    return Environment
end

-- Module: Home/Providers/FPS
__modules["Home/Providers/FPS"] = function()
    
    -- AstralFlow UI | Home/Providers/FPS.lua
    -- Average rendered-frame rate; one shared render connection per distribution.
    local SharedSampler = __require("Home/Providers/SharedSampler")
    local ProviderManager = __require("Home/ProviderManager")
    local FPS = {}
    
    export type Tone = "Default" | "Success" | "Warning" | "Error"
    export type Connect = (OnFrame: (Delta: number) -> ()) -> SharedSampler.Cleanup
    
    local INTERVAL = 1
    local EPSILON = 1e-9
    
    local function PositiveFinite(Value: any): boolean
        return type(Value) == "number" and Value > 0 and Value < math.huge
    end
    
    -- Count frames across a complete elapsed-time window, rather than averaging
    -- instantaneous reciprocals which would bias variable frame rates. Invalid
    -- deltas do not advance a measurement; there is no fabricated initial value.
    function FPS.NewAccumulator(Interval: number?): (Delta: number) -> (boolean, number?)
        local Period = if Interval == nil then INTERVAL else Interval
        assert(PositiveFinite(Period) and Period >= 0.001, "[AstralFlow] Invalid FPS sample interval")
        local Frames, Elapsed = 0, 0
        return function(Delta: number): (boolean, number?)
            if not PositiveFinite(Delta) then return false, nil end
            Frames += 1
            Elapsed += Delta
            -- Tolerate floating point accumulation at exact sample boundaries.
            if Elapsed + EPSILON < Period then return false, nil end
            local Rate = Frames / Elapsed
            Frames, Elapsed = 0, 0
            if not PositiveFinite(Rate) then return true, nil end
            return true, math.round(Rate)
        end
    end
    
    function FPS.Describe(Value: any): (string?, Tone)
        if type(Value) ~= "number" or Value < 0 or Value >= math.huge or Value % 1 ~= 0 then
            return nil, "Default"
        end
        local Tone: Tone = if Value >= 60 then "Success" elseif Value >= 30 then "Warning" else "Error"
        return string.format("%.0f FPS", Value), Tone
    end
    
    local function ConnectRender(OnFrame: (Delta: number) -> ()): SharedSampler.Cleanup
        local Connection = game:GetService("RunService").PreRender:Connect(OnFrame)
        return function() Connection:Disconnect() end
    end
    
    -- Injectable connection and interval for deterministic Studio verification.
    -- The hot render path only accumulates timing; fan-out and GUI mutations are
    -- deferred at sample boundaries, never performed directly by the render hook.
    function FPS.NewSampler(ConnectFrame: Connect?, Interval: number?): SharedSampler.SamplerObject
        local Connect = ConnectFrame or ConnectRender
        return SharedSampler.new(function(C)
            local Accumulate = FPS.NewAccumulator(Interval)
            local Pending: thread? = nil
            local Latest: number? = nil
            C.Defer(function()
                local Task = Pending
                Pending = nil
                if Task then task.cancel(Task) end
            end)
            local Disconnect = Connect(function(Delta)
                if not C.IsActive() then return end
                local Ready, Value = Accumulate(Delta)
                if not Ready then return end
                Latest = Value
                if Pending then return end
                Pending = task.defer(function()
                    Pending = nil
                    if C.IsActive() then C.Publish(Latest) end
                end)
            end)
            C.Defer(Disconnect)
        end)
    end
    
    local Sampler = FPS.NewSampler()
    
    function FPS.Start(Context: ProviderManager.Context, Source: SharedSampler.SamplerObject?)
        if not Context.IsActive() then return end
        local Release = (Source or Sampler):Subscribe(function(Value)
            Context.Publish(Value)
        end)
        Context.Defer(Release)
    end
    
    -- Internal diagnostics; not exposed in the public UI API.
    function FPS.GetSubscriberCount(): number return Sampler:GetSubscriberCount() end
    function FPS.IsRunning(): boolean return Sampler:IsRunning() end
    
    return FPS
end

-- Module: Home/Providers/Game
__modules["Home/Providers/Game"] = function()
    
    -- AstralFlow UI | Home/Providers/Game.lua
    -- One-shot place metadata. Shared successful lookup; no polling.
    local ProviderManager = __require("Home/ProviderManager")
    local SharedLookup = __require("Home/Providers/SharedLookup")
    local Game = {}
    
    export type Result = {Name: string?, PlaceId: number?}
    export type Dependencies = {
        ReadPlaceId: () -> number?,
        LookupName: (PlaceId: number) -> string?,
    }
    local function ValidName(Value: any): string?
        if type(Value) ~= "string" then return nil end
        local Name = string.match(Value, "^%s*(.-)%s*$")
        if not Name or Name == "" or #Name > 512 or string.find(Name, "%c") then return nil end
        local Ok, Length = pcall(utf8.len, Name)
        if not Ok or Length == nil then return nil end
        return Name
    end
    
    -- Cache only the most recent successful lookup; concurrent callers share
    -- one request per ID. A failed lookup is not cached across later starts.
    function Game.NewLookup(Fetch: (number) -> any): (number) -> string?
        return SharedLookup.new(function(Id): string?
            local Info = Fetch(Id)
            if type(Info) ~= "table" then return nil end
            if Info.AssetId ~= nil and Info.AssetId ~= Id then return nil end
            if Info.AssetTypeId ~= nil and Info.AssetTypeId ~= Enum.AssetType.Place.Value then return nil end
            return ValidName(Info.Name)
        end)
    end
    
    local LookupName = Game.NewLookup(function(Id)
        return game:GetService("MarketplaceService"):GetProductInfoAsync(Id, Enum.InfoType.Asset)
    end)
    
    local function Defaults(): Dependencies
        return {
            ReadPlaceId = function()
                -- An unpublished Studio document may expose a template PlaceId.
                if game:GetService("RunService"):IsStudio() and game.PlaceVersion == 0 then return nil end
                return game.PlaceId
            end,
            LookupName = LookupName,
        }
    end
    
    function Game.Start(Context: ProviderManager.Context, Deps: Dependencies?)
        if not Context.IsActive() then return end
        local Source = Deps or Defaults()
        local Ok, Id = pcall(Source.ReadPlaceId)
        if not Context.IsActive() then return end
        if not Ok or Id == nil or not SharedLookup.IsValidId(Id) then
            Context.Publish({})
            return
        end
        -- Surface the known ID immediately, without waiting for MarketplaceService.
        Context.Publish({PlaceId = Id})
        if not Context.IsActive() then return end
        local Found, Raw = pcall(Source.LookupName, Id)
        if not Context.IsActive() then return end
        local Name = if Found then ValidName(Raw) else nil
        if Name then Context.Publish({Name = Name, PlaceId = Id}) end
    end
    
    return Game
end

-- Module: Home/Providers/Identity
__modules["Home/Providers/Identity"] = function()
    
    -- AstralFlow UI | Home/Providers/Identity.lua
    -- Local identity and optional Roblox headshot. Anonymous mode does not read
    -- the local player or request a thumbnail. No third-party requests.
    local ProviderManager = __require("Home/ProviderManager")
    
    local Identity = {}
    
    export type Dependencies = {
        GetPlayer: () -> any,
        GetThumbnail: (UserId: number) -> (string?, boolean),
    }
    
    local function Defaults(): Dependencies
        return {
            GetPlayer = function()
                return game:GetService("Players").LocalPlayer
            end,
            GetThumbnail = function(UserId)
                return game:GetService("Players"):GetUserThumbnailAsync(
                    UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150
                )
            end,
        }
    end
    
    local function NonBlank(Value: any): boolean
        return type(Value) == "string" and string.find(Value, "%S") ~= nil
    end
    
    -- Resolve synchronously before any GUI can display a name. In anonymous
    -- mode, never consult the dependency (including when a thumbnail is hidden).
    function Identity.GetName(Anonymous: boolean, Deps: Dependencies?): string
        if Anonymous then return "Anonymous" end
        local Source = Deps or Defaults()
        local Ok, Name = pcall(function()
            local Player = Source.GetPlayer()
            if Player then
                if NonBlank(Player.DisplayName) then return Player.DisplayName end
                if NonBlank(Player.Name) then return Player.Name end
            end
            return "Player"
        end)
        return if Ok and type(Name) == "string" then Name else "Player"
    end
    
    function Identity.IsImage(Value: any): boolean
        -- Roblox returns a content URL; keep the check independent of its
        -- particular CDN URL format. Never accept empty/invalid/control text.
        if type(Value) ~= "string" or #Value > 2048
            or string.find(Value, "%S") == nil or string.find(Value, "%c") ~= nil then return false end
        local Ok, Length = pcall(utf8.len, Value)
        return Ok and Length ~= nil
    end
    
    -- Only normal, avatar-enabled Home panels start this provider. Recheck the
    -- privacy and lifecycle gates before reading the player, then before and
    -- after the yielding thumbnail call. Publishing nil retains the placeholder.
    function Identity.Start(Context: ProviderManager.Context, Anonymous: boolean, ShowAvatar: boolean, Deps: Dependencies?)
        if Anonymous or not ShowAvatar or not Context.IsActive() then return end
        local Source = Deps or Defaults()
        local Ok, UserId = pcall(function()
            local Player = Source.GetPlayer()
            return if Player then Player.UserId else nil
        end)
        if not Context.IsActive() then return end
        if not Ok or type(UserId) ~= "number" or UserId <= 0 or UserId % 1 ~= 0 or UserId == math.huge then
            Context.Publish(nil)
            return
        end
        local Ready, Image, IsReady = pcall(Source.GetThumbnail, UserId)
        if not Context.IsActive() then return end
        Context.Publish(if Ready and IsReady == true and Identity.IsImage(Image) then Image else nil)
    end
    
    return Identity
end

-- Module: Home/Providers/Ping
__modules["Home/Providers/Ping"] = function()
    
    -- AstralFlow UI | Home/Providers/Ping.lua
    -- Native round-trip network latency; shared one-second polling per distribution.
    local SharedSampler = __require("Home/Providers/SharedSampler")
    local ProviderManager = __require("Home/ProviderManager")
    local Ping = {}
    
    export type Tone = "Default" | "Success" | "Warning" | "Error"
    export type Read = () -> number?
    -- Schedule must return an idempotent cancellation function and invoke the
    -- callback asynchronously, at most once. The production scheduler is task.delay.
    export type Schedule = (Delay: number, Callback: () -> ()) -> SharedSampler.Cleanup
    
    local INTERVAL = 1
    local MAX_SAFE_INTEGER = 9007199254740991
    
    local function ValidMilliseconds(Value: any): boolean
        return type(Value) == "number" and Value >= 0 and Value <= MAX_SAFE_INTEGER and Value % 1 == 0
    end
    
    function Ping.ToMilliseconds(Seconds: any): number?
        if type(Seconds) ~= "number" or Seconds < 0 or Seconds ~= Seconds or Seconds >= math.huge then return nil end
        -- GetNetworkPing returns seconds of round-trip latency, not one-way time.
        local Scaled = Seconds * 1000
        if Scaled > MAX_SAFE_INTEGER then return nil end
        local Milliseconds = math.round(Scaled)
        return if ValidMilliseconds(Milliseconds) then Milliseconds else nil
    end
    
    function Ping.Describe(Value: any): (string?, Tone)
        if not ValidMilliseconds(Value) then return nil, "Default" end
        local Tone: Tone = if Value < 60 then "Success" elseif Value < 120 then "Warning" else "Error"
        return string.format("%.0f ms", Value), Tone
    end
    
    local function ReadNetwork(): number?
        local Player = game:GetService("Players").LocalPlayer
        return if Player then Player:GetNetworkPing() else nil
    end
    
    local function SchedulePoll(Delay: number, Callback: () -> ()): SharedSampler.Cleanup
        local Pending: thread? = nil
        Pending = task.delay(Delay, function()
            Pending = nil
            Callback()
        end)
        return function()
            local Task = Pending
            Pending = nil
            if Task then task.cancel(Task) end
        end
    end
    
    -- One read per completed poll, one outstanding timer, no overlapping reads
    -- in a generation. Read errors/invalid results publish unavailable and
    -- recover on the next scheduled poll. No requests while unsubscribed.
    function Ping.NewSampler(ReadSeconds: Read?, Interval: number?, Scheduler: Schedule?): SharedSampler.SamplerObject
        local ReadValue = ReadSeconds or ReadNetwork
        local Period = if Interval == nil then INTERVAL else Interval
        assert(type(Period) == "number" and Period >= 0.001 and Period < math.huge, "[AstralFlow] Invalid Ping sample interval")
        local ScheduleNext = Scheduler or SchedulePoll
        return SharedSampler.new(function(C)
            local Pending: SharedSampler.Cleanup? = nil
            C.Defer(function()
                local Cancel = Pending
                Pending = nil
                if Cancel then Cancel() end
            end)
            local function Poll()
                Pending = nil
                if not C.IsActive() then return end
                local Ok, Seconds = pcall(ReadValue)
                if not C.IsActive() then return end
                C.Publish(if Ok then Ping.ToMilliseconds(Seconds) else nil)
                if not C.IsActive() then return end
                local Scheduled, Cancel = pcall(ScheduleNext, Period, Poll)
                if not Scheduled or type(Cancel) ~= "function" then
                    -- A scheduler failure cannot spin, silently retain stale
                    -- latency, or crash another provider. No automatic retry.
                    warn("[AstralFlow] Home Ping scheduler failed: " .. tostring(Cancel))
                    C.Publish(nil)
                    return
                end
                if C.IsActive() then Pending = Cancel else Cancel() end
            end
            Poll() -- initial sample is deferred by SharedSampler startup
        end)
    end
    
    local Sampler = Ping.NewSampler()
    
    function Ping.Start(Context: ProviderManager.Context, Source: SharedSampler.SamplerObject?)
        if not Context.IsActive() then return end
        local Release = (Source or Sampler):Subscribe(function(Value)
            Context.Publish(Value)
        end)
        Context.Defer(Release)
    end
    
    function Ping.GetSubscriberCount(): number return Sampler:GetSubscriberCount() end
    function Ping.IsRunning(): boolean return Sampler:IsRunning() end
    
    return Ping
end

-- Module: Home/Providers/Players
__modules["Home/Providers/Players"] = function()
    
    -- AstralFlow UI | Home/Providers/Players.lua
    -- Event-driven client-visible population and native server capacity.
    local SharedSampler = __require("Home/Providers/SharedSampler")
    local ProviderManager = __require("Home/ProviderManager")
    local Players = {}
    
    export type Result = {Count: number, Capacity: number?}
    export type ReadPlayers = () -> {any}?
    export type ReadCapacity = () -> any
    export type Connect = (Added: (any) -> (), Removing: (any) -> (), CapacityChanged: () -> ()) -> SharedSampler.Cleanup
    
    local ATTRIBUTE = "AstralFlowMaxPlayers"
    local MAX_SAFE_INTEGER = 9007199254740991
    
    local function NonnegativeInteger(Value: any): boolean
        return type(Value) == "number" and Value >= 0 and Value <= MAX_SAFE_INTEGER and Value % 1 == 0
    end
    
    function Players.Normalize(Count: any, Capacity: any): Result?
        if not NonnegativeInteger(Count) then return nil end
        -- Never invent, clamp, or misrepresent capacity. A capacity smaller
        -- than the observed population is inconsistent and is omitted.
        local Max = if NonnegativeInteger(Capacity) and Capacity > 0 and Capacity >= Count then Capacity else nil
        return table.freeze({Count = Count, Capacity = Max})
    end
    
    function Players.Describe(Value: any): string?
        if type(Value) ~= "table" then return nil end
        local Result = Players.Normalize(Value.Count, Value.Capacity)
        if not Result then return nil end
        if Result.Capacity then return string.format("%.0f / %.0f", Result.Count, Result.Capacity) end
        return string.format("%.0f", Result.Count)
    end
    
    local function ReadPopulation(): {Player}
        return game:GetService("Players"):GetPlayers()
    end
    
    local function ReadNativeCapacity(): any
        -- Explicit game-owner metadata can override the engine-reported value.
        -- The ordinary client/Studio path does not require that metadata.
        local Ok, Override = pcall(function()
            return game:GetService("ReplicatedStorage"):GetAttribute(ATTRIBUTE)
        end)
        if Ok and NonnegativeInteger(Override) and Override > 0 then
            return Override
        end
        -- MaxPlayers is readable, but the engine can report a different value in
        -- Studio or before its configuration is ready. Normalize validates it;
        -- the provider cannot independently verify a plausible engine value.
        return game:GetService("Players").MaxPlayers
    end
    
    local function ConnectPopulation(Added: (any) -> (), Removing: (any) -> (), Changed: () -> ()): SharedSampler.Cleanup
        local Service = game:GetService("Players")
        local RS = game:GetService("ReplicatedStorage")
        local Connections: {RBXScriptConnection} = {}
        local function Disconnect()
            for _, Connection in Connections do Connection:Disconnect() end
            table.clear(Connections)
        end
        local Ok, Err = pcall(function()
            table.insert(Connections, Service.PlayerAdded:Connect(Added))
            table.insert(Connections, Service.PlayerRemoving:Connect(Removing))
            table.insert(Connections, RS:GetAttributeChangedSignal(ATTRIBUTE):Connect(Changed))
        end)
        if not Ok then Disconnect(); error(Err, 0) end
        -- Listen for updates when the environment exposes this property signal.
        -- If unsupported, joins/leaves/metadata changes still refresh the value.
        local SignalOk, Connection = pcall(function()
            return Service:GetPropertyChangedSignal("MaxPlayers"):Connect(Changed)
        end)
        if SignalOk then table.insert(Connections, Connection) end
        return Disconnect
    end
    
    function Players.NewSampler(Read: ReadPlayers?, Capacity: ReadCapacity?, ConnectEvents: Connect?): SharedSampler.SamplerObject
        local ReadList = Read or ReadPopulation
        local ReadMax = Capacity or ReadNativeCapacity
        local Connect = ConnectEvents or ConnectPopulation
        return SharedSampler.new(function(C)
            local Revision = 0
            local Known = false
            local Last: Result? = nil
            -- PlayerRemoving can fire before the instance leaves GetPlayers().
            -- Weak identity keys prevent retaining disconnected players.
            local Departing: {[any]: boolean} = setmetatable({}, {__mode = "k"})
            local function Refresh()
                if not C.IsActive() then return end
                Revision += 1
                local Ticket = Revision
                local Ok, List = pcall(ReadList)
                if not C.IsActive() or Ticket ~= Revision then return end
                local CapacityOk, RawMax = pcall(ReadMax)
                if not C.IsActive() or Ticket ~= Revision then return end
                local Result: Result? = nil
                if Ok and type(List) == "table" then
                    local Seen: {[any]: boolean} = {}
                    local Count = 0
                    for _, P in List do
                        if not Seen[P] then
                            Seen[P] = true
                            if not Departing[P] then Count += 1 end
                        end
                    end
                    for P in Departing do
                        if not Seen[P] then Departing[P] = nil end
                    end
                    Result = Players.Normalize(Count, if CapacityOk then RawMax else nil)
                end
                if Known and ((Last == nil and Result == nil)
                    or (Last ~= nil and Result ~= nil and Last.Count == Result.Count and Last.Capacity == Result.Capacity)) then return end
                Known, Last = true, Result
                C.Publish(Result)
            end
            local Disconnect = Connect(function(P)
                if not C.IsActive() then return end
                Departing[P] = nil
                Refresh()
            end, function(P)
                if not C.IsActive() then return end
                Departing[P] = true
                Refresh()
            end, Refresh)
            C.Defer(Disconnect)
            if C.IsActive() then Refresh() end
        end)
    end
    
    local Sampler = Players.NewSampler()
    
    function Players.Start(Context: ProviderManager.Context, Source: SharedSampler.SamplerObject?)
        if not Context.IsActive() then return end
        local Release = (Source or Sampler):Subscribe(function(Value)
            Context.Publish(Value)
        end)
        Context.Defer(Release)
    end
    
    function Players.GetSubscriberCount(): number return Sampler:GetSubscriberCount() end
    function Players.IsRunning(): boolean return Sampler:IsRunning() end
    
    return Players
end

-- Module: Home/Providers/Region
__modules["Home/Providers/Region"] = function()
    
    -- AstralFlow UI | Home/Providers/Region.lua
    -- Server metadata and optional native country-level player region.
    local SharedSampler = __require("Home/Providers/SharedSampler")
    local ProviderManager = __require("Home/ProviderManager")
    local Configuration = __require("Home/Configuration")
    local CountryNames = __require("Home/Providers/CountryNames")
    local Region = {}
    
    export type Read = () -> any
    export type Connect = (Changed: () -> ()) -> SharedSampler.Cleanup
    export type Mode = Configuration.RegionMode
    export type Kind = "Player" | "Server"
    export type Result = {Kind: Kind, Code: string?}
    export type Sources = {Server: SharedSampler.SamplerObject?, Player: SharedSampler.SamplerObject?}
    
    local ATTRIBUTE = "AstralFlowServerRegion"
    
    -- ServerRegion is an uppercase, three-letter airport code. Validate its
    -- shape, not an imagined geolocation or the existence of a specific airport.
    function Region.Normalize(Value: any): string?
        if type(Value) ~= "string" or not string.match(Value, "^[A-Z][A-Z][A-Z]$") then return nil end
        return Value
    end
    
    -- Curated airport-code to metropolitan-area labels. This is a display
    -- index, not a list of active Roblox data centers or their exact addresses.
    -- No network lookup: future codes remain explicitly unmapped.
    type Location = {Name: string, Country: string}
    local LOCATIONS: {[string]: Location} = {
        IAD = {Name = "Washington, D.C. area", Country = "Virginia, United States"},
        LAX = {Name = "Los Angeles", Country = "California, United States"},
        SJC = {Name = "San Jose", Country = "California, United States"},
        SFO = {Name = "San Francisco", Country = "California, United States"},
        SEA = {Name = "Seattle", Country = "Washington, United States"},
        DFW = {Name = "Dallas-Fort Worth", Country = "Texas, United States"},
        DAL = {Name = "Dallas", Country = "Texas, United States"},
        ORD = {Name = "Chicago", Country = "Illinois, United States"},
        ATL = {Name = "Atlanta", Country = "Georgia, United States"},
        MIA = {Name = "Miami", Country = "Florida, United States"},
        JFK = {Name = "New York", Country = "New York, United States"},
        LGA = {Name = "New York", Country = "New York, United States"},
        EWR = {Name = "Newark", Country = "New Jersey, United States"},
        YYZ = {Name = "Toronto", Country = "Ontario, Canada"},
        YVR = {Name = "Vancouver", Country = "British Columbia, Canada"},
        MEX = {Name = "Mexico City", Country = "Mexico"},
        GRU = {Name = "São Paulo", Country = "Brazil"},
        LHR = {Name = "London", Country = "United Kingdom"},
        LGW = {Name = "London", Country = "United Kingdom"},
        AMS = {Name = "Amsterdam", Country = "Netherlands"},
        CDG = {Name = "Paris", Country = "France"},
        FRA = {Name = "Frankfurt", Country = "Germany"},
        WAW = {Name = "Warsaw", Country = "Poland"},
        MAD = {Name = "Madrid", Country = "Spain"},
        ARN = {Name = "Stockholm", Country = "Sweden"},
        NRT = {Name = "Tokyo", Country = "Japan"},
        HND = {Name = "Tokyo", Country = "Japan"},
        ICN = {Name = "Seoul", Country = "South Korea"},
        HKG = {Name = "Hong Kong", Country = "China"},
        SIN = {Name = "Singapore", Country = "Singapore"},
        BOM = {Name = "Mumbai", Country = "India"},
        DEL = {Name = "Delhi", Country = "India"},
        CGK = {Name = "Jakarta", Country = "Indonesia"},
        KUL = {Name = "Kuala Lumpur", Country = "Malaysia"},
        SYD = {Name = "Sydney", Country = "Australia"},
        MEL = {Name = "Melbourne", Country = "Australia"},
        DXB = {Name = "Dubai", Country = "United Arab Emirates"},
        JNB = {Name = "Johannesburg", Country = "South Africa"},
    }
    for _, Location in LOCATIONS do table.freeze(Location) end
    table.freeze(LOCATIONS)
    
    -- Preserve the native identifier as detail; missing and unknown are
    -- distinct. An unmapped identifier cannot be used to invent a location.
    function Region.Describe(Value: any): (string?, string?)
        local Code = Region.Normalize(Value)
        if not Code then return nil, nil end
        local Location = LOCATIONS[Code]
        if not Location then return "Unmapped region", "Code: " .. Code end
        return Location.Name, Location.Country .. " (" .. Code .. ")"
    end
    
    local function ReadMetadata(): any
        return game:GetService("ReplicatedStorage"):GetAttribute(ATTRIBUTE)
    end
    
    local function ConnectMetadata(Changed: () -> ()): SharedSampler.Cleanup
        local Connection = game:GetService("ReplicatedStorage"):GetAttributeChangedSignal(ATTRIBUTE):Connect(Changed)
        return function() Connection:Disconnect() end
    end
    
    -- One event connection per distribution. Subscribe before the initial read
    -- so late server replication can recover an initially unavailable value.
    -- No timer, HTTP, player country lookup, or client-side ServerRegion read.
    function Region.NewSampler(Read: Read?, Connect: Connect?): SharedSampler.SamplerObject
        local ReadValue = Read or ReadMetadata
        local ConnectChanged = Connect or ConnectMetadata
        return SharedSampler.new(function(C)
            local Revision = 0
            local function Refresh()
                if not C.IsActive() then return end
                Revision += 1
                local Current = Revision
                local Ok, Raw = pcall(ReadValue)
                -- An injected read may yield; reject stale results and old runs.
                if not C.IsActive() or Current ~= Revision then return end
                C.Publish(if Ok then Region.Normalize(Raw) else nil)
            end
            local Disconnect = ConnectChanged(Refresh)
            C.Defer(Disconnect)
            if C.IsActive() then Refresh() end
        end)
    end
    
    local ServerSampler = Region.NewSampler()
    
    function Region.NormalizeCountry(Value: any): string?
        if type(Value) ~= "string" or not string.match(Value, "^[A-Z][A-Z]$") then return nil end
        return Value
    end
    
    function Region.DescribePlayer(Value: any): (string?, string?)
        local Code = Region.NormalizeCountry(Value)
        if not Code then return nil, nil end
        local Name = CountryNames[Code]
        if not Name then return "Unmapped region", "Code: " .. Code end
        return Name, "Country code: " .. Code
    end
    
    local function ReadPlayerRegion(): any
        local Player = game:GetService("Players").LocalPlayer
        if not Player then return nil end
        return game:GetService("LocalizationService"):GetCountryRegionForPlayerAsync(Player)
    end
    
    -- One deferred native lookup per active sampler generation. No polling.
    -- A late result cannot publish after the final release; subsequent active
    -- generations can retry unavailable/failed reads.
    function Region.NewPlayerSampler(Read: Read?): SharedSampler.SamplerObject
        local ReadValue = Read or ReadPlayerRegion
        return SharedSampler.new(function(C)
            local Ok, Raw = pcall(ReadValue)
            if C.IsActive() then C.Publish(if Ok then Region.NormalizeCountry(Raw) else nil) end
        end)
    end
    
    local PlayerSampler = Region.NewPlayerSampler()
    
    function Region.DescribeResult(Value: any, Mode: Mode): (string, string?, string?)
        local Kind: Kind = if Mode == "Player" then "Player" else "Server"
        local Code: any = nil
        if type(Value) == "table" then
            if (Mode == "Auto" and (Value.Kind == "Player" or Value.Kind == "Server")) or Value.Kind == Kind then
                Kind = Value.Kind
                Code = Value.Code
            end
        end
        local Name, Detail
        if Kind == "Server" then Name, Detail = Region.Describe(Code)
        else Name, Detail = Region.DescribePlayer(Code) end
        return Kind .. " Region", Name, Detail
    end
    
    function Region.Start(Context: ProviderManager.Context, Mode: Mode, Deps: Sources?)
        if not Context.IsActive() then return end
        local Server = if Deps and Deps.Server then Deps.Server else ServerSampler
        local Player = if Deps and Deps.Player then Deps.Player else PlayerSampler
        if Mode == "Player" or Mode == "Server" then
            local Kind: Kind = Mode
            local Source = if Kind == "Player" then Player else Server
            local Release = Source:Subscribe(function(Value)
                Context.Publish({Kind = Kind, Code = Value})
            end)
            Context.Defer(Release)
            return
        end
    
        -- Auto prefers server data. Subscribe to player country only while no
        -- server code is available. A ticket prevents stale fallback publications.
        local Active = false
        local Revision = 0
        local ReleasePlayer: SharedSampler.Cleanup? = nil
        local function DropPlayer()
            Active = false
            Revision += 1
            local Release = ReleasePlayer
            ReleasePlayer = nil
            if Release then Release() end
        end
        Context.Defer(DropPlayer)
        local ReleaseServer = Server:Subscribe(function(Value)
            if not Context.IsActive() then return end
            local Code = Region.Normalize(Value)
            if Code then
                DropPlayer()
                Context.Publish({Kind = "Server", Code = Code})
            elseif not Active then
                Active = true
                Revision += 1
                local Ticket = Revision
                Context.Publish({Kind = "Player"})
                if not Context.IsActive() or not Active or Revision ~= Ticket then return end
                local Release = Player:Subscribe(function(Country)
                    if Context.IsActive() and Active and Revision == Ticket then
                        Context.Publish({Kind = "Player", Code = Country})
                    end
                end)
                if Context.IsActive() and Active and Revision == Ticket then
                    ReleasePlayer = Release
                else
                    Release()
                end
            end
        end)
        Context.Defer(ReleaseServer)
    end
    
    function Region.GetSubscriberCount(Mode: Kind?): number
        if Mode == "Server" then return ServerSampler:GetSubscriberCount() end
        if Mode == "Player" then return PlayerSampler:GetSubscriberCount() end
        return ServerSampler:GetSubscriberCount() + PlayerSampler:GetSubscriberCount()
    end
    
    function Region.IsRunning(Mode: Kind?): boolean
        if Mode == "Server" then return ServerSampler:IsRunning() end
        if Mode == "Player" then return PlayerSampler:IsRunning() end
        return ServerSampler:IsRunning() or PlayerSampler:IsRunning()
    end
    
    return Region
end

-- Module: Home/Providers/SharedLookup
__modules["Home/Providers/SharedLookup"] = function()
    
    -- AstralFlow UI | Home/Providers/SharedLookup.lua
    -- Private one-shot lookup coordinator. One successful result per resolver,
    -- with in-flight requests shared by ID. Callers validate their own payloads.
    local SharedLookup = {}
    
    type Pending = {Signal: BindableEvent, Waiters: number, Value: string?}
    
    function SharedLookup.IsValidId(Value: any): boolean
        return type(Value) == "number" and Value > 0 and Value <= 9007199254740991 and Value % 1 == 0
    end
    
    function SharedLookup.new(Fetch: (number) -> string?): (number) -> string?
        local CachedId: number? = nil
        local CachedValue: string? = nil
        local InFlight: {[number]: Pending} = {}
        return function(Id: number): string?
            if not SharedLookup.IsValidId(Id) then return nil end
            if CachedId == Id then return CachedValue end
            local Existing = InFlight[Id]
            if Existing then
                Existing.Waiters += 1
                Existing.Signal.Event:Wait()
                Existing.Waiters -= 1
                if Existing.Waiters == 0 then Existing.Signal:Destroy() end
                return Existing.Value
            end
            local Request: Pending = {Signal = Instance.new("BindableEvent"), Waiters = 0, Value = nil}
            InFlight[Id] = Request
            local Ok, Value = pcall(Fetch, Id)
            -- Errors and unavailable results are not cached. A subsequent
            -- independent caller may retry; there is no automatic polling.
            if Ok and type(Value) == "string" and Value ~= "" then
                CachedId, CachedValue = Id, Value
                Request.Value = Value
            end
            InFlight[Id] = nil
            -- Release all waiters regardless of success. An engine request can
            -- outlive its initiating Home; each provider checks its own context
            -- before publication, and one window closing cannot cancel peers.
            if Request.Waiters > 0 then Request.Signal:Fire() else Request.Signal:Destroy() end
            return Request.Value
        end
    end
    
    return SharedLookup
end

-- Module: Home/Providers/SharedSampler
__modules["Home/Providers/SharedSampler"] = function()
    
    -- AstralFlow UI | Home/Providers/SharedSampler.lua
    -- Private reference-counted live source. One generation per active source,
    -- shared across subscribers. Measurement and formatting are provider concerns.
    local SharedSampler = {}
    SharedSampler.__index = SharedSampler
    
    export type Cleanup = () -> ()
    export type Subscriber = (Value: any) -> ()
    export type SourceContext = {
        IsActive: () -> boolean,
        Publish: (Value: any) -> boolean,
        Defer: (Callback: Cleanup) -> (),
    }
    export type StartSource = (Context: SourceContext) -> ()
    type Entry = {Callback: Subscriber?}
    type Run = {Cleanups: {Cleanup}}
    
    export type SamplerObject = typeof(setmetatable({} :: {
        _start: StartSource,
        _entries: {Entry},
        _run: Run?,
        _hasValue: boolean,
        _value: any,
        _revision: number,
        _destroyed: boolean,
    }, SharedSampler))
    
    local function SafeCleanup(Callback: Cleanup)
        local Ok, Err = pcall(Callback)
        if not Ok then warn("[AstralFlow] Home sampler cleanup failed: " .. tostring(Err)) end
    end
    
    local function ReleaseRun(Run: Run)
        local Callbacks = Run.Cleanups
        Run.Cleanups = {}
        for Index = #Callbacks, 1, -1 do SafeCleanup(Callbacks[Index]) end
    end
    
    local function Deliver(Entry: Entry, Value: any)
        local Callback = Entry.Callback
        if not Callback then return end
        local Ok, Err = pcall(Callback, Value)
        if not Ok then warn("[AstralFlow] Home sampler subscriber failed: " .. tostring(Err)) end
    end
    
    function SharedSampler.new(Start: StartSource): SamplerObject
        assert(type(Start) == "function", "[AstralFlow] Home sampler requires a source function")
        return setmetatable({
            _start = Start,
            _entries = {} :: {Entry},
            _run = nil :: Run?,
            _hasValue = false,
            _value = nil :: any,
            _revision = 0,
            _destroyed = false,
        }, SharedSampler)
    end
    
    function SharedSampler:_clearValue()
        self._hasValue = false
        self._value = nil
        self._revision += 1
    end
    
    function SharedSampler:_stop()
        local Run = self._run
        -- Invalidate first, even if a cleanup callback reenters the sampler.
        self._run = nil
        if not Run then return end
        ReleaseRun(Run)
    end
    
    function SharedSampler:_publish(Run: Run, Value: any): boolean
        if self._destroyed or self._run ~= Run then return false end
        -- nil is a legitimate unavailable sample, distinct from no sample yet.
        -- Scalar equality suppresses duplicate UI updates. Tables, if used by
        -- future providers, must be immutable and replaced when their data changes.
        if self._hasValue and self._value == Value then return true end
        self._hasValue = true
        self._value = Value
        self._revision += 1
        local Revision = self._revision
        for _, Entry in table.clone(self._entries) do
            -- A reentrant publish supersedes an older fan-out. A subscriber
            -- removed during delivery is skipped; a newly added one replays
            -- the current sample rather than joining this snapshot.
            if self._destroyed or self._run ~= Run or self._revision ~= Revision then break end
            Deliver(Entry, Value)
        end
        return not self._destroyed and self._run == Run
    end
    
    function SharedSampler:_fail(Run: Run)
        if self._destroyed or self._run ~= Run then return end
        -- Invalidate the generation before sending failure. A subscriber cannot
        -- reenter the failed source and replace Unavailable with an old sample.
        self._run = nil
        local Changed = not self._hasValue or self._value ~= nil
        self._hasValue = true
        self._value = nil
        self._revision += 1
        local Revision = self._revision
        local Entries = table.clone(self._entries)
        ReleaseRun(Run)
        if Changed then
            for _, Entry in Entries do
                if self._destroyed or self._revision ~= Revision then break end
                Deliver(Entry, nil)
            end
        end
    end
    
    function SharedSampler:_launch()
        if self._destroyed or self._run or #self._entries == 0 then return end
        local Run: Run = {Cleanups = {}}
        self._run = Run
        local function Current(): boolean
            return not self._destroyed and self._run == Run
        end
        local Context: SourceContext = {
            IsActive = Current,
            Publish = function(Value: any): boolean
                return self:_publish(Run, Value)
            end,
            Defer = function(Callback: Cleanup)
                assert(type(Callback) == "function", "[AstralFlow] Sampler cleanup must be a function")
                if Current() then
                    table.insert(Run.Cleanups, Callback)
                else
                    SafeCleanup(Callback)
                end
            end,
        }
        -- Never block window creation or subscription on engine/service work.
        -- Returning from Start does not stop the source; cleanup owns its lifetime.
        task.defer(function()
            if not Current() then return end
            local Ok, Err = pcall(self._start, Context)
            if not Ok and Current() then
                warn("[AstralFlow] Home sampler start failed: " .. tostring(Err))
                self:_fail(Run)
                -- Existing subscribers retain unavailable; a later subscription
                -- may try a new generation. There is no uncontrolled retry loop.
            end
        end)
    end
    
    -- Each call owns an independent, idempotent release. Subscriber callbacks
    -- and resource cleanup must be synchronous; sources can run async work and
    -- must register cleanup as soon as resources are acquired.
    function SharedSampler:Subscribe(Callback: Subscriber): Cleanup
        assert(type(Callback) == "function", "[AstralFlow] Home sampler subscriber must be a function")
        if self._destroyed then return function() end end
        local Entry: Entry = {Callback = Callback}
        table.insert(self._entries, Entry)
        self:_launch()
        if self._hasValue then Deliver(Entry, self._value) end
    
        return function()
            if not Entry.Callback then return end
            Entry.Callback = nil
            local Index = table.find(self._entries, Entry)
            if Index then table.remove(self._entries, Index) end
            if #self._entries == 0 then
                self:_clearValue()
                self:_stop()
            end
        end
    end
    
    function SharedSampler:GetSubscriberCount(): number return #self._entries end
    -- Includes deferred startup, but not a failed/stopped generation.
    function SharedSampler:IsRunning(): boolean return self._run ~= nil end
    function SharedSampler:IsDestroyed(): boolean return self._destroyed end
    function SharedSampler:GetLatest(): (boolean, any) return self._hasValue, self._value end
    
    function SharedSampler:Destroy()
        if self._destroyed then return end
        self._destroyed = true
        for _, Entry in self._entries do Entry.Callback = nil end
        table.clear(self._entries)
        self:_clearValue()
        self:_stop()
    end
    
    return SharedSampler
end

-- Module: Home/Providers/Time
__modules["Home/Providers/Time"] = function()
    
    -- AstralFlow UI | Home/Providers/Time.lua
    -- Shared device wall-clock samples; per-Home formatting stays in the sink.
    local SharedSampler = __require("Home/Providers/SharedSampler")
    local ProviderManager = __require("Home/ProviderManager")
    local Time = {}
    
    export type Read = () -> number?
    export type Schedule = (Delay: number, Callback: () -> ()) -> SharedSampler.Cleanup
    local INTERVAL = 1
    local MAX_SAFE_INTEGER = 9007199254740991
    
    function Time.Normalize(Value: any): number?
        if type(Value) ~= "number" or math.abs(Value) > MAX_SAFE_INTEGER or Value % 1 ~= 0 then return nil end
        return Value
    end
    
    -- Existing TimeFormat is validated by Configuration.Resolve. This also
    -- protects the sink from an invalid timestamp or injected/failed formatter.
    function Time.Format(Value: any, Format: string): string?
        local Timestamp = Time.Normalize(Value)
        if Timestamp == nil or type(Format) ~= "string" then return nil end
        local Ok, Text = pcall(os.date, Format, Timestamp)
        if not Ok or type(Text) ~= "string" or not string.find(Text, "%S") then return nil end
        return Text
    end
    
    local function ReadClock(): number
        return os.time()
    end
    
    local function ScheduleTick(Delay: number, Callback: () -> ()): SharedSampler.Cleanup
        local Pending: thread? = nil
        Pending = task.delay(Delay, function()
            Pending = nil
            Callback()
        end)
        return function()
            local Task = Pending
            Pending = nil
            if Task then task.cancel(Task) end
        end
    end
    
    -- A single wall-clock read per tick for all Time subscribers. Sample the
    -- actual clock on every tick rather than incrementing an internal counter:
    -- changes to the device clock naturally appear on the next sample.
    function Time.NewSampler(ReadClockValue: Read?, Interval: number?, Scheduler: Schedule?): SharedSampler.SamplerObject
        local ReadValue = ReadClockValue or ReadClock
        local Period = if Interval == nil then INTERVAL else Interval
        assert(type(Period) == "number" and Period >= 0.001 and Period < math.huge, "[AstralFlow] Invalid Time sample interval")
        local ScheduleNext = Scheduler or ScheduleTick
        return SharedSampler.new(function(C)
            local Pending: SharedSampler.Cleanup? = nil
            C.Defer(function()
                local Cancel = Pending
                Pending = nil
                if Cancel then Cancel() end
            end)
            local function Tick()
                Pending = nil
                if not C.IsActive() then return end
                local Ok, Raw = pcall(ReadValue)
                if not C.IsActive() then return end
                C.Publish(if Ok then Time.Normalize(Raw) else nil)
                if not C.IsActive() then return end
                local Scheduled, Cancel = pcall(ScheduleNext, Period, Tick)
                if not Scheduled or type(Cancel) ~= "function" then
                    warn("[AstralFlow] Home Time scheduler failed: " .. tostring(Cancel))
                    C.Publish(nil)
                    return
                end
                if C.IsActive() then Pending = Cancel else Cancel() end
            end
            Tick()
        end)
    end
    
    local Sampler = Time.NewSampler()
    
    function Time.Start(Context: ProviderManager.Context, Source: SharedSampler.SamplerObject?)
        if not Context.IsActive() then return end
        local Release = (Source or Sampler):Subscribe(function(Value)
            Context.Publish(Value)
        end)
        Context.Defer(Release)
    end
    
    function Time.GetSubscriberCount(): number return Sampler:GetSubscriberCount() end
    function Time.IsRunning(): boolean return Sampler:IsRunning() end
    
    return Time
end

-- Module: Home/Providers/Uptime
__modules["Home/Providers/Uptime"] = function()
    
    -- AstralFlow UI | Home/Providers/Uptime.lua
    -- Shared client-session elapsed time; unrelated to wall clock and UI lifetime.
    local SharedSampler = __require("Home/Providers/SharedSampler")
    local ProviderManager = __require("Home/ProviderManager")
    local Uptime = {}
    
    export type Read = () -> number?
    export type Schedule = (Delay: number, Callback: () -> ()) -> SharedSampler.Cleanup
    local INTERVAL = 1
    local MAX_SAFE_INTEGER = 9007199254740991
    
    function Uptime.Normalize(Value: any): number?
        if type(Value) ~= "number" or Value ~= Value or Value < 0 or Value > MAX_SAFE_INTEGER then return nil end
        return math.floor(Value)
    end
    
    -- Duration, not a time of day: hours accumulate beyond 24.
    function Uptime.Format(Value: any): string?
        local Seconds = Uptime.Normalize(Value)
        if Seconds == nil then return nil end
        local Hours = math.floor(Seconds / 3600)
        local Minutes = math.floor(Seconds % 3600 / 60)
        return string.format("%02.0f:%02d:%02d", Hours, Minutes, Seconds % 60)
    end
    
    local function ReadClock(): number
        -- Roblox elapsed game time on the client, not wall clock or UI age.
        return time()
    end
    
    local function ScheduleTick(Delay: number, Callback: () -> ()): SharedSampler.Cleanup
        local Pending: thread? = nil
        Pending = task.delay(Delay, function()
            Pending = nil
            Callback()
        end)
        return function()
            local Task = Pending
            Pending = nil
            if Task then task.cancel(Task) end
        end
    end
    
    -- One elapsed-time read per tick for all Uptime subscribers. Always sample
    -- the actual session clock, not an incremented counter, so delayed ticks
    -- and source teardown/restart never introduce drift or reset the duration.
    function Uptime.NewSampler(ReadClockValue: Read?, Interval: number?, Scheduler: Schedule?): SharedSampler.SamplerObject
        local ReadValue = ReadClockValue or ReadClock
        local Period = if Interval == nil then INTERVAL else Interval
        assert(type(Period) == "number" and Period >= 0.001 and Period < math.huge, "[AstralFlow] Invalid Uptime sample interval")
        local ScheduleNext = Scheduler or ScheduleTick
        return SharedSampler.new(function(C)
            local Pending: SharedSampler.Cleanup? = nil
            C.Defer(function()
                local Cancel = Pending
                Pending = nil
                if Cancel then Cancel() end
            end)
            local function Tick()
                Pending = nil
                if not C.IsActive() then return end
                local Ok, Raw = pcall(ReadValue)
                if not C.IsActive() then return end
                C.Publish(if Ok then Uptime.Normalize(Raw) else nil)
                if not C.IsActive() then return end
                local Scheduled, Cancel = pcall(ScheduleNext, Period, Tick)
                if not Scheduled or type(Cancel) ~= "function" then
                    warn("[AstralFlow] Home Uptime scheduler failed: " .. tostring(Cancel))
                    C.Publish(nil)
                    return
                end
                if C.IsActive() then Pending = Cancel else Cancel() end
            end
            Tick()
        end)
    end
    
    local Sampler = Uptime.NewSampler()
    
    function Uptime.Start(Context: ProviderManager.Context, Source: SharedSampler.SamplerObject?)
        if not Context.IsActive() then return end
        local Release = (Source or Sampler):Subscribe(function(Value)
            Context.Publish(Value)
        end)
        Context.Defer(Release)
    end
    
    function Uptime.GetSubscriberCount(): number return Sampler:GetSubscriberCount() end
    function Uptime.IsRunning(): boolean return Sampler:IsRunning() end
    
    return Uptime
end

-- Module: Home/StatisticsGrid
__modules["Home/StatisticsGrid"] = function()
    
    -- AstralFlow UI | Home/StatisticsGrid.lua
    -- Ordered stat definitions and responsive row layout; no data collection.
    
    local Configuration = __require("Home/Configuration")
    local InformationCard = __require("Home/InformationCard")
    
    local StatisticsGrid = {}
    local GAP = 10
    local TWO_COLUMN_WIDTH = 430
    
    local ICONS: {[string]: string} = {
        FPS = "activity",
        Ping = "wifi",
        Executor = "terminal",
        Game = "gamepad-2",
        Region = "globe",
        Time = "clock",
        Players = "users",
        Uptime = "timer",
    }
    table.freeze(ICONS)
    
    function StatisticsGrid.ConfigFor(Key: Configuration.Stat): InformationCard.Config
        return {Title = Key, Icon = ICONS[Key]}
    end
    
    -- Cards are already ordered by the dashboard registry. Both members of a row
    -- share its tallest natural height; the last unpaired card spans the full row.
    -- Width drives column choice only; height is intrinsic, never a Y scale.
    function StatisticsGrid.Layout(Cards: {InformationCard.CardObject}, Width: number): (number, number)
        local Columns = if Width >= TWO_COLUMN_WIDTH then 2 else 1
        local Y = 0
        local Count = #Cards
        for First = 1, Count, Columns do
            local Last = math.min(Count, First + Columns - 1)
            local Paired = Last > First
            local Height = 0
            for Index = First, Last do
                Height = math.max(Height, Cards[Index]:_getPreferredHeight())
            end
            for Index = First, Last do
                local Card = Cards[Index]
                local X = if Paired and Index ~= First then UDim.new(0.5, GAP / 2) else UDim.new(0, 0)
                local CellWidth = if Paired then UDim.new(0.5, -GAP / 2) else UDim.new(1, 0)
                Card.Root.Position = UDim2.new(X.Scale, X.Offset, 0, Y)
                Card:_setGridSize(CellWidth, Height)
            end
            Y += Height
            if Last < Count then Y += GAP end
        end
        return Y, Columns
    end
    
    return StatisticsGrid
end

-- Module: Home/WelcomeBanner
__modules["Home/WelcomeBanner"] = function()
    
    -- AstralFlow UI | Home/WelcomeBanner.lua
    -- Local greeting and optional avatar; layout is measured, no provider tasks.
    
    local TextService = game:GetService("TextService")
    local UI = __require("Utilities/Instance")
    local Theme = __require("Core/Theme")
    local Configuration = __require("Home/Configuration")
    local Icons = __require("Utilities/Icons")
    local Identity = __require("Home/Providers/Identity")
    
    local WelcomeBanner = {}
    WelcomeBanner.__index = WelcomeBanner
    
    export type BannerObject = typeof(setmetatable({} :: {
        Root: Frame,
        _title: TextLabel,
        _greeting: TextLabel,
        _accent: Frame,
        _stroke: UIStroke,
        _avatar: Frame,
        _avatarStroke: UIStroke,
        _headshot: ImageLabel,
        _placeholder: ImageLabel,
        _hasPlaceholder: boolean,
        _showAvatar: boolean,
        _anonymous: boolean,
        _destroyed: boolean,
        _lastWidth: number?,
        _compact: boolean,
        _height: number,
    }, WelcomeBanner))
    
    local LEFT = 21
    local RIGHT = 13
    local INSET = 12
    local GAP = 3
    local MIN_TITLE = 25
    local MIN_GREETING = 18
    
    local function Label(Parent: Frame, Name: string, Text: string, Font: Enum.Font, Size: number, Color: Color3): TextLabel
        return UI.Create("TextLabel", {
            Name = Name,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Text = Text,
            Font = Font,
            TextSize = Size,
            TextColor3 = Color,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            TextWrapped = true,
            RichText = false,
        }, Parent) :: TextLabel
    end
    
    local function Height(LabelObject: TextLabel, Width: number, Minimum: number): number
        local Dimensions = TextService:GetTextSize(LabelObject.Text, LabelObject.TextSize, LabelObject.Font,
            Vector2.new(Width, 100000))
        return math.max(Minimum, math.ceil(Dimensions.Y) + 2)
    end
    
    -- Called by the dashboard whenever its real content width changes.
    -- No Y scale is used, so the measured height does not depend on itself.
    function WelcomeBanner:_layout(Width: number): number
        if self._destroyed then return 0 end
        local Available = math.floor(if Width > 0 then Width else 260)
        local Left = math.min(if self._compact then 20 else LEFT, math.max(0, Available - 1))
        local Right = math.min(if self._compact then 11 else RIGHT, math.max(0, Available - Left - 1))
        local InnerWidth = math.max(1, Available - Left - Right)
        local AvatarSize = if self._compact then 40 else 44
        local AvatarGap = 12
        -- Reclaim all text width when the avatar is disabled or the panel is
        -- exceptionally narrow. Ordinary phone widths still show the avatar.
        local HasAvatar = self._showAvatar and InnerWidth >= AvatarSize + AvatarGap + 90
        local TextLeft = Left + (if HasAvatar then AvatarSize + AvatarGap else 0)
        local ContentWidth = math.max(1, Available - TextLeft - Right)
        if self._lastWidth == Available then return self._height end
        self._lastWidth = Available
        local TitleHeight = Height(self._title, ContentWidth, MIN_TITLE)
        local HasGreeting = self._greeting.Text ~= ""
        local GreetingHeight = if HasGreeting then Height(self._greeting, ContentWidth, MIN_GREETING) else 0
        local TextHeight = TitleHeight + (if HasGreeting then GAP + GreetingHeight else 0)
        local InnerHeight = math.max(TextHeight, if HasAvatar then AvatarSize else 0)
        local TextTop = INSET + math.floor((InnerHeight - TextHeight) / 2)
        self._accent.Visible = Left >= 15
        self._avatar.Visible = HasAvatar
        self._avatar.Size = UDim2.fromOffset(AvatarSize, AvatarSize)
        self._avatar.Position = UDim2.fromOffset(Left, INSET + math.floor((InnerHeight - AvatarSize) / 2))
        self._title.Position = UDim2.fromOffset(TextLeft, TextTop)
        self._title.Size = UDim2.new(1, -TextLeft - Right, 0, TitleHeight)
        self._greeting.Position = UDim2.fromOffset(TextLeft, TextTop + TitleHeight + GAP)
        self._greeting.Size = UDim2.new(1, -TextLeft - Right, 0, GreetingHeight)
        self._greeting.Visible = HasGreeting
        local Total = INSET * 2 + InnerHeight
        self.Root.Size = UDim2.new(1, 0, 0, Total)
        self._height = Total
        return Total
    end
    
    function WelcomeBanner:_setText(Welcome: string, Greeting: string)
        if self._destroyed then return end
        self._title.Text = Welcome .. Identity.GetName(self._anonymous)
        self._greeting.Text = Greeting
        self._lastWidth = nil
    end
    
    function WelcomeBanner:_setCompact(Compact: boolean)
        if self._destroyed or self._compact == Compact then return end
        self._compact = Compact
        self._title.TextSize = if Compact then 20 else 21
        self._lastWidth = nil -- font and insets changed, even if width did not
    end
    
    function WelcomeBanner:_applyTheme(Palette: Theme.Palette)
        if self._destroyed then return end
        self.Root.BackgroundColor3 = Palette.Surface:Lerp(Palette.Accent, 0.09)
        self._stroke.Color = Palette.Border:Lerp(Palette.Accent, 0.20)
        self._accent.BackgroundColor3 = Palette.Accent
        self._title.TextColor3 = Palette.Text
        self._greeting.TextColor3 = Palette.Muted
        self._avatar.BackgroundColor3 = Palette.Input
        self._avatarStroke.Color = Palette.Border:Lerp(Palette.Accent, 0.35)
        self._placeholder.ImageColor3 = Palette.Accent
        -- Never tint the actual profile image with the theme accent.
        self._headshot.ImageColor3 = Color3.new(1, 1, 1)
    end
    
    function WelcomeBanner:_setAvatar(Image: string?)
        if self._destroyed then return end
        -- Defense in depth: even an unexpected result cannot populate an
        -- anonymous or avatar-disabled banner, not even in an invisible ImageLabel.
        local Actual = if self._showAvatar and not self._anonymous and Identity.IsImage(Image) then Image else nil
        self._headshot.Image = Actual or ""
        self._headshot.Visible = Actual ~= nil
        self._placeholder.Visible = Actual == nil and self._hasPlaceholder
    end
    
    function WelcomeBanner.new(Parent: Frame, Palette: Theme.Palette, Settings: Configuration.Settings): BannerObject
        local Root = UI.Create("Frame", {
            Name = "WelcomeBanner",
            Size = UDim2.new(1, 0, 0, 70),
            BackgroundColor3 = Palette.Surface,
            BorderSizePixel = 0,
            ClipsDescendants = true,
        }, Parent) :: Frame
        UI.Corner(Root, 9)
        local Stroke = UI.Stroke(Root, Palette.Border, 1, 0.15)
        local Accent = UI.Create("Frame", {
            Name = "Accent",
            Position = UDim2.fromOffset(10, INSET),
            Size = UDim2.new(0, 3, 1, -INSET * 2),
            BackgroundColor3 = Palette.Accent,
            BorderSizePixel = 0,
        }, Root) :: Frame
        UI.Corner(Accent, 2)
        local Avatar = UI.Create("Frame", {
            Name = "Avatar", BackgroundColor3 = Palette.Input, BorderSizePixel = 0,
            Size = UDim2.fromOffset(44, 44), ClipsDescendants = true, Visible = false,
        }, Root) :: Frame
        UI.Corner(Avatar, 999)
        local AvatarStroke = UI.Stroke(Avatar, Palette.Border, 1)
        local Headshot = UI.Create("ImageLabel", {
            Name = "Headshot", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
            BorderSizePixel = 0, Image = "", ScaleType = Enum.ScaleType.Crop, Visible = false,
        }, Avatar) :: ImageLabel
        UI.Corner(Headshot, 999)
        local Data = Icons.Get("user-round")
        local Placeholder = UI.Create("ImageLabel", {
            Name = "Placeholder", AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(24, 24),
            BackgroundTransparency = 1, BorderSizePixel = 0,
            Image = if Data then Data.Image else "",
            ImageRectSize = if Data then Data.ImageRectSize else Vector2.zero,
            ImageRectOffset = if Data then Data.ImageRectOffset else Vector2.zero,
            Visible = Data ~= nil, ImageColor3 = Palette.Accent,
        }, Avatar) :: ImageLabel
        local Title = Label(Root, "Welcome", Settings.Welcome .. Identity.GetName(Settings.Anonymous), Enum.Font.GothamBold, 21, Palette.Text)
        local Greeting = Label(Root, "Greeting", Settings.Greeting, Enum.Font.Gotham, 13, Palette.Muted)
        local Self = setmetatable({
            Root = Root, _title = Title, _greeting = Greeting,
            _accent = Accent, _stroke = Stroke, _destroyed = false,
            _avatar = Avatar, _avatarStroke = AvatarStroke, _headshot = Headshot,
            _placeholder = Placeholder, _hasPlaceholder = Data ~= nil,
            _showAvatar = Settings.ShowAvatar, _anonymous = Settings.Anonymous,
            _lastWidth = nil :: number?, _height = 0, _compact = false,
        }, WelcomeBanner)
        Self:_applyTheme(Palette)
        Self:_layout(Parent.AbsoluteSize.X)
        return Self
    end
    
    function WelcomeBanner:Destroy()
        if self._destroyed then return end
        self._destroyed = true
        self._headshot.Image = ""
        self._headshot.Visible = false
        self.Root:Destroy()
    end
    
    return WelcomeBanner
end

-- Module: Loading/Configuration
__modules["Loading/Configuration"] = function()
    
    -- AstralFlow UI | Stage 12.6.2 | Loading configuration
    local Configuration = {}
    
    export type Options = {
        Title: string?,
        Subtitle: string?,
        Logo: string?,
        Message: string?,
        AutoComplete: boolean?,
        MinimumDuration: number?,
        Animations: boolean?,
    }
    export type Config = boolean | Options
    export type Settings = {
        Title: string,
        Subtitle: string,
        Logo: string?,
        Message: string,
        AutoComplete: boolean,
        MinimumDuration: number,
        Animations: boolean,
    }
    
    local Fields = table.freeze({
        Title = true, Subtitle = true, Logo = true, Message = true,
        AutoComplete = true, MinimumDuration = true, Animations = true,
    }) :: {[string]: boolean}
    
    function Configuration.Resolve(Value: Config?, WindowTitle: string?, WindowIcon: string?): Settings?
        if Value == false then return nil end
        assert(Value == nil or Value == true or type(Value) == "table",
            "[AstralFlow] Loading must be a boolean or table")
        local Options: Options = if type(Value) == "table" then Value else {}
        for Key in pairs(Options) do
            assert(type(Key) == "string" and Fields[Key], "[AstralFlow] Unknown Loading option: " .. tostring(Key))
        end
        for _, Key in {"Title", "Subtitle", "Logo", "Message"} do
            local Field = (Options :: any)[Key]
            assert(Field == nil or type(Field) == "string", "[AstralFlow] Loading " .. Key .. " must be a string")
        end
        for _, Key in {"AutoComplete", "Animations"} do
            local Field = (Options :: any)[Key]
            assert(Field == nil or type(Field) == "boolean", "[AstralFlow] Loading " .. Key .. " must be a boolean")
        end
        local Duration = if Options.MinimumDuration == nil then 0.8 else Options.MinimumDuration
        assert(type(Duration) == "number" and Duration >= 0 and Duration < math.huge,
            "[AstralFlow] Loading MinimumDuration must be a finite nonnegative number")
        return {
            Title = Options.Title or WindowTitle or "AstralFlow UI",
            Subtitle = Options.Subtitle or "Preparing your workspace",
            Logo = if Options.Logo == nil then WindowIcon else Options.Logo,
            Message = Options.Message or "Initializing...",
            AutoComplete = Options.AutoComplete ~= false,
            MinimumDuration = Duration,
            Animations = Options.Animations ~= false,
        }
    end
    
    return Configuration
end

-- Module: Loading/LoadingScreen
__modules["Loading/LoadingScreen"] = function()
    
    -- AstralFlow UI | Stage 12.6.7 | Loading handoff and owner lifecycle
    local UI = __require("Utilities/Instance")
    local Theme = __require("Core/Theme")
    local Icons = __require("Utilities/Icons")
    local Animation = __require("Utilities/Tween")
    local Configuration = __require("Loading/Configuration")
    
    local LoadingScreen = {}
    LoadingScreen.__index = LoadingScreen
    
    local ENTER_DURATION = 0.18
    local EXIT_DURATION = 0.16
    local FILL_DURATION = 0.20
    local MOTION_OFFSET = 8
    local ENTER_INFO = TweenInfo.new(ENTER_DURATION, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    local EXIT_INFO = TweenInfo.new(EXIT_DURATION, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
    local FILL_INFO = TweenInfo.new(FILL_DURATION, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    
    type MotionPhase = "Entering" | "Visible" | "Exiting" | "Disposed"
    
    -- The public handle deliberately exposes no GUI, progress, message or disposal methods.
    export type PublicObject = {
        Complete: (PublicObject) -> boolean,
        IsComplete: (PublicObject) -> boolean,
    }
    
    export type State = "Loading" | "Completing" | "Completed" | "Destroyed"
    export type LoadingObject = typeof(setmetatable({} :: {
        Root: Frame?,
        _publicHandle: PublicObject?,
        _status: TextLabel?,
        _message: string,
        _progressTrack: Frame?,
        _progressFill: Frame?,
        _fillConnection: RBXScriptConnection?,
        _motionValue: NumberValue?,
        _motionConnection: RBXScriptConnection?,
        _motionPhase: MotionPhase,
        _progressSegment: Frame?,
        _percentageLabel: TextLabel?,
        _percentage: number,
        _indeterminate: boolean,
        _title: TextLabel?,
        _subtitle: TextLabel?,
        _logoBadge: Frame?,
        _logo: ImageLabel?,
        _logoStroke: UIStroke?,
        _logoIsLucide: boolean,
        _viewportScale: UIScale?,
        _viewportConnection: RBXScriptConnection?,
        _stroke: UIStroke?,
        _settings: Configuration.Settings,
        _state: State,
        _startedAt: number,
        _completionTask: thread?,
        _onCompleted: (() -> ())?,
        _onAborted: (() -> ())?,
        _rootConnection: RBXScriptConnection?,
        _parentConnection: RBXScriptConnection?,
        _ownerGui: ScreenGui?,
    }, LoadingScreen))
    
    -- Preserve the caller's exact message for readback, but keep the visual
    -- status on one line. Empty/whitespace-only messages hide the label;
    -- its row remains reserved to avoid moving the progress track on updates.
    local function SingleLine(Message: string): string
        local Text = string.gsub(Message, "[\r\n\t]+", " ")
        return Text
    end
    
    function LoadingScreen:_getMessage(): string
        return self._message
    end
    
    function LoadingScreen:_setMessage(Message: string): boolean
        if self._state ~= "Loading" then return false end
        assert(type(Message) == "string", "[AstralFlow] Loading Message must be a string")
        if self._message == Message then return false end
        self._message = Message
        local Status = self._status
        if Status then
            Status.Text = SingleLine(Message)
            Status.Visible = string.find(Message, "%S") ~= nil
        end
        return true
    end
    
    function LoadingScreen:_applyTheme(Palette: Theme.Palette)
        if self.Root then self.Root.BackgroundColor3 = Palette.Surface end
        if self._status then self._status.TextColor3 = Palette.Text end
        if self._progressTrack then self._progressTrack.BackgroundColor3 = Palette.Input end
        if self._progressFill then self._progressFill.BackgroundColor3 = Palette.Accent end
        if self._progressSegment then self._progressSegment.BackgroundColor3 = Palette.Accent end
        if self._percentageLabel then self._percentageLabel.TextColor3 = Palette.Accent end
        if self._title then self._title.TextColor3 = Palette.Text end
        if self._subtitle then self._subtitle.TextColor3 = Palette.Muted end
        if self._logoBadge then self._logoBadge.BackgroundColor3 = Palette.Input end
        if self._logoStroke then self._logoStroke.Color = Palette.Accent:Lerp(Palette.Border, 0.65) end
        if self._logo then
            self._logo.ImageColor3 = if self._logoIsLucide then Palette.Accent else Color3.new(1, 1, 1)
        end
        if self._stroke then self._stroke.Color = Palette.Accent:Lerp(Palette.Border, 0.7) end
    end
    
    -- Animate a single alpha value, leaving viewport sizing, colors and
    -- progress geometry under their respective owners. No CanvasGroup or
    -- additional ScreenGui is needed, and the motion never changes hit policy.
    function LoadingScreen:_applyMotion()
        local Driver, Root = self._motionValue, self.Root
        if not Driver or not Root or not self:_isLoading() then return end
        local Alpha = math.clamp(Driver.Value, 0, 1)
        local Fade = 1 - Alpha
        Root.Position = UDim2.new(0.5, 0, 0.5, math.round(MOTION_OFFSET * Fade))
        Root.BackgroundTransparency = Fade
        if self._stroke then self._stroke.Transparency = 1 - 0.76 * Alpha end
        if self._logoBadge then self._logoBadge.BackgroundTransparency = Fade end
        if self._logoStroke then self._logoStroke.Transparency = 1 - 0.8 * Alpha end
        if self._logo then self._logo.ImageTransparency = Fade end
        if self._title then self._title.TextTransparency = Fade end
        if self._subtitle then self._subtitle.TextTransparency = Fade end
        if self._status then self._status.TextTransparency = Fade end
        if self._percentageLabel then self._percentageLabel.TextTransparency = Fade end
        if self._progressTrack then self._progressTrack.BackgroundTransparency = Fade end
        if self._progressFill then self._progressFill.BackgroundTransparency = Fade end
        if self._progressSegment then self._progressSegment.BackgroundTransparency = Fade end
        if Alpha >= 1 and self._motionPhase == "Entering" then
            self._motionPhase = "Visible"
        end
    end
    
    -- Logical progress is independent of the visual mode. No timer invents a
    -- percentage: the owning window signals completion once startup is ready.
    function LoadingScreen:_getProgress(): number
        return self._percentage / 100
    end
    
    function LoadingScreen:_getPercentage(): number
        return self._percentage
    end
    
    function LoadingScreen:_isIndeterminate(): boolean
        return self._state == "Loading" and self._indeterminate
    end
    
    function LoadingScreen:_refreshProgress(AnimateFill: boolean?)
        local Fill, Segment, Display, Status = self._progressFill, self._progressSegment, self._percentageLabel, self._status
        if not Fill or not Segment or not Display or not Status then return end
        local Fraction = self:_getProgress()
        local Goal = UDim2.fromScale(Fraction, 1)
        if AnimateFill and self._settings.Animations and not self._indeterminate and Fill.Size ~= Goal then
            Fill.Visible = true
            Animation.Play(Fill, {Size = Goal}, FILL_INFO)
        else
            Animation.Cancel(Fill)
            Fill.Size = Goal
            Fill.Visible = not self._indeterminate and Fraction > 0
        end
        Display.Text = tostring(math.floor(self._percentage)) .. "%"
        Display.Visible = not self._indeterminate
        Status.Size = UDim2.new(1, if self._indeterminate then -40 else -104, 0, 22)
        Segment.Visible = self._indeterminate
        if self._indeterminate then
            if self._settings.Animations then
                if not Animation.IsAnimating(Segment) then
                    Segment.Position = UDim2.fromScale(-0.3, 0)
                    Animation.Play(Segment, {Position = UDim2.fromScale(1, 0)},
                        TweenInfo.new(1.4, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, false))
                end
            else
                Animation.Cancel(Segment)
                Segment.Position = UDim2.fromScale(0.35, 0)
            end
        else
            Animation.Cancel(Segment)
            Segment.Position = UDim2.fromScale(0.35, 0)
        end
    end
    
    function LoadingScreen:_setPercentage(Value: number): boolean
        if self._state ~= "Loading" then return false end
        assert(type(Value) == "number" and Value == Value and math.abs(Value) < math.huge,
            "[AstralFlow] Loading percentage must be a finite number")
        local Percentage = math.clamp(Value, 0, 100)
        if self._percentage == Percentage and not self._indeterminate then return false end
        local WasIndeterminate = self._indeterminate
        self._percentage = Percentage
        self._indeterminate = false
        self:_refreshProgress(not WasIndeterminate)
        return true
    end
    
    function LoadingScreen:_setIndeterminate(Value: boolean): boolean
        if self._state ~= "Loading" then return false end
        assert(type(Value) == "boolean", "[AstralFlow] Loading Indeterminate must be a boolean")
        if self._indeterminate == Value then return false end
        self._indeterminate = Value
        self:_refreshProgress()
        return true
    end
    
    function LoadingScreen:_getState(): State
        return self._state
    end
    
    function LoadingScreen:_isLoading(): boolean
        return self._state == "Loading" or self._state == "Completing"
    end
    
    function LoadingScreen:IsComplete(): boolean
        return self._state == "Completed"
    end
    
    -- Cache a frozen per-controller handle so repeated access is stable. No
    -- controller fields or internal mutators are exposed through this surface.
    function LoadingScreen:_getPublicHandle(): PublicObject
        local Existing = self._publicHandle
        if Existing then return Existing end
        local Handle: PublicObject = {
            Complete = function(_Handle: PublicObject): boolean
                return self:Complete()
            end,
            IsComplete = function(_Handle: PublicObject): boolean
                return self:IsComplete()
            end,
        }
        self._publicHandle = table.freeze(Handle)
        return Handle
    end
    
    function LoadingScreen:_removeVisual()
        local Connection = self._rootConnection
        self._rootConnection = nil
        if Connection then Connection:Disconnect() end
        local ParentConnection = self._parentConnection
        self._parentConnection = nil
        if ParentConnection then ParentConnection:Disconnect() end
        self._ownerGui = nil
        local ViewportConnection = self._viewportConnection
        self._viewportConnection = nil
        if ViewportConnection then ViewportConnection:Disconnect() end
        local MotionConnection, FillConnection = self._motionConnection, self._fillConnection
        self._motionConnection, self._fillConnection = nil, nil
        if MotionConnection then MotionConnection:Disconnect() end
        if FillConnection then FillConnection:Disconnect() end
        local Motion, Fill, Segment = self._motionValue, self._progressFill, self._progressSegment
        if Motion then Animation.Cancel(Motion) end
        if Fill then Animation.Cancel(Fill) end
        if Segment then Animation.Cancel(Segment) end
        self._motionValue = nil
        self._motionPhase = "Disposed"
        local Root = self.Root
        self._progressTrack, self._progressFill, self._progressSegment, self._percentageLabel = nil, nil, nil, nil
        self.Root, self._status, self._stroke = nil, nil, nil
        self._title, self._subtitle = nil, nil
        self._logo, self._logoBadge, self._logoStroke = nil, nil, nil
        self._viewportScale = nil
        if Root then Root:Destroy() end
    end
    
    -- Completion is kept in the Completing state through both the minimum
    -- display duration and the exit motion. The owner is revealed only once.
    function LoadingScreen:_hasOwner(): boolean
        local Root, Gui = self.Root, self._ownerGui
        return Root ~= nil and Gui ~= nil and Gui.Parent ~= nil and Root.Parent == Gui
    end
    
    function LoadingScreen:_finishCompletion()
        if self._state ~= "Completing" then return end
        if not self:_hasOwner() then
            self:_destroy()
            return
        end
        self._state = "Completed"
        local Complete = self._onCompleted
        self._onCompleted, self._onAborted = nil, nil
        self:_removeVisual()
        if Complete then Complete() end
    end
    
    function LoadingScreen:_beginExit()
        if self._state ~= "Completing" then return end
        local Motion = self._motionValue
        if not self:_hasOwner() or not Motion or not self._settings.Animations then
            self:_finishCompletion()
            return
        end
        self._motionPhase = "Exiting"
        -- Replace any unfinished entrance tween, starting from its current alpha.
        Animation.Play(Motion, {Value = 0}, EXIT_INFO)
        self._completionTask = task.delay(EXIT_DURATION, function()
            self._completionTask = nil
            if self._state ~= "Completing" then return end
            local CurrentMotion = self._motionValue
            if CurrentMotion then
                Animation.Cancel(CurrentMotion)
                CurrentMotion.Value = 0
                self:_applyMotion()
            end
            self:_finishCompletion()
        end)
    end
    
    function LoadingScreen:Complete(): boolean
        if self._state ~= "Loading" then return false end
        -- Real startup is already ready. Snap the terminal value (even if a
        -- manual fill tween is running) rather than simulating extra progress.
        self._percentage = 100
        self._indeterminate = false
        self:_refreshProgress(false)
        self._state = "Completing"
        local Minimum = self._settings.MinimumDuration
        if self._settings.Animations then
            Minimum = math.max(Minimum, ENTER_DURATION)
        end
        local Remaining = math.max(0, Minimum - (os.clock() - self._startedAt))
        -- Keep completion deferred even with animations off and zero duration.
        self._completionTask = task.delay(Remaining, function()
            self._completionTask = nil
            self:_beginExit()
        end)
        return true
    end
    
    function LoadingScreen:_destroy()
        if self._state == "Destroyed" then return end
        local Abort = if self:_isLoading() then self._onAborted else nil
        self._state = "Destroyed"
        self._indeterminate = false
        local Pending = self._completionTask
        self._completionTask = nil
        if Pending then task.cancel(Pending) end
        self._onCompleted, self._onAborted = nil, nil
        self:_removeVisual()
        -- Active disposal is an abort, never a successful handoff.
        if Abort then Abort() end
    end
    
    function LoadingScreen.new(Parent: ScreenGui, Settings: Configuration.Settings, Palette: Theme.Palette,
        OnCompleted: () -> (), OnAborted: () -> ()): LoadingObject
        -- Assets are resolved locally through the same Lucide/custom-asset
        -- utility as the window title icon. A missing logo is genuinely omitted.
        local LogoData = Icons.Get(Settings.Logo)
        local HasTitle = string.find(Settings.Title, "%S") ~= nil
        local HasSubtitle = string.find(Settings.Subtitle, "%S") ~= nil
        local LogoIsLucide = LogoData ~= nil and LogoData.ImageRectSize ~= Vector2.zero
    
        local Y = 20
        local LogoY = Y
        if LogoData then Y += 68 end
        local TitleY = Y
        if HasTitle then Y += 32 end
        local SubtitleY = Y
        if HasSubtitle then Y += 40 end
        local StatusY = Y + 6
        local TrackY = StatusY + 30
        local Height = TrackY + 8 + 20
    
        local Root = UI.Create("Frame", {
            Name = "LoadingScreen",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.new(0.88, 0, 0, Height),
            BackgroundColor3 = Palette.Surface,
            BorderSizePixel = 0,
            Active = true,
            ClipsDescendants = true,
        }, Parent) :: Frame
        UI.Corner(Root, 12)
        UI.Create("UISizeConstraint", {MaxSize = Vector2.new(420, Height)}, Root)
        local Stroke = UI.Stroke(Root, Palette.Accent:Lerp(Palette.Border, 0.7), 1, 0.24)
    
        -- The card is width-responsive without changing text sizes on normal
        -- mobile screens. Very short viewports scale the whole card to fit.
        -- Entrance/exit offsets and transparency never alter this scale.
        local ViewportScale = UI.Create("UIScale", {Name = "ViewportScale", Scale = 1}, Root) :: UIScale
        local function FitHeight()
            local Viewport = Parent.AbsoluteSize
            if Viewport.Y > 0 then
                ViewportScale.Scale = math.clamp((Viewport.Y - 24) / Height, 0.01, 1)
            else
                ViewportScale.Scale = 1
            end
        end
    
        local LogoBadge: Frame? = nil
        local Logo: ImageLabel? = nil
        local LogoStroke: UIStroke? = nil
        if LogoData then
            LogoBadge = UI.Create("Frame", {
                Name = "LogoBadge",
                AnchorPoint = Vector2.new(0.5, 0),
                Position = UDim2.new(0.5, 0, 0, LogoY),
                Size = UDim2.fromOffset(56, 56),
                BackgroundColor3 = Palette.Input,
                BorderSizePixel = 0,
            }, Root) :: Frame
            UI.Corner(LogoBadge, 14)
            LogoStroke = UI.Stroke(LogoBadge, Palette.Accent:Lerp(Palette.Border, 0.65), 1, 0.2)
            Logo = UI.Create("ImageLabel", {
                Name = "Logo",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(36, 36),
                BackgroundTransparency = 1,
                Image = LogoData.Image,
                ImageRectSize = LogoData.ImageRectSize,
                ImageRectOffset = LogoData.ImageRectOffset,
                ImageColor3 = if LogoIsLucide then Palette.Accent else Color3.new(1, 1, 1),
                ScaleType = Enum.ScaleType.Fit,
            }, LogoBadge) :: ImageLabel
        end
    
        local Title = UI.Create("TextLabel", {
            Name = "Title",
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, TitleY),
            Size = UDim2.new(1, -40, 0, 28),
            BackgroundTransparency = 1,
            Text = Settings.Title,
            TextColor3 = Palette.Text,
            Font = Enum.Font.GothamBold,
            TextSize = 22,
            TextTruncate = Enum.TextTruncate.AtEnd,
            RichText = false,
            Visible = HasTitle,
        }, Root) :: TextLabel
        local Subtitle = UI.Create("TextLabel", {
            Name = "Subtitle",
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, SubtitleY),
            Size = UDim2.new(1, -40, 0, 36),
            BackgroundTransparency = 1,
            Text = Settings.Subtitle,
            TextColor3 = Palette.Muted,
            Font = Enum.Font.Gotham,
            TextSize = 14,
            TextWrapped = true,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextYAlignment = Enum.TextYAlignment.Top,
            RichText = false,
            Visible = HasSubtitle,
        }, Root) :: TextLabel
        -- Status is literal, single-line, and independent of the progress value.
        local Status = UI.Create("TextLabel", {
            Name = "Status",
            AnchorPoint = Vector2.zero,
            Position = UDim2.new(0, 20, 0, StatusY),
            Size = UDim2.new(1, -104, 0, 22),
            BackgroundTransparency = 1,
            Text = SingleLine(Settings.Message),
            Visible = string.find(Settings.Message, "%S") ~= nil,
            TextWrapped = false,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextColor3 = Palette.Text,
            Font = Enum.Font.GothamMedium,
            TextSize = 13,
            TextTruncate = Enum.TextTruncate.AtEnd,
            RichText = false,
        }, Root) :: TextLabel
        local PercentageLabel = UI.Create("TextLabel", {
            Name = "Percentage",
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -20, 0, StatusY),
            Size = UDim2.fromOffset(56, 22),
            BackgroundTransparency = 1,
            Text = "0%",
            TextColor3 = Palette.Accent,
            TextXAlignment = Enum.TextXAlignment.Right,
            Font = Enum.Font.GothamMedium,
            TextSize = 13,
            TextTruncate = Enum.TextTruncate.AtEnd,
            RichText = false,
            Visible = not Settings.AutoComplete,
        }, Root) :: TextLabel
        local Track = UI.Create("Frame", {
            Name = "ProgressTrack",
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, TrackY),
            Size = UDim2.new(1, -40, 0, 8),
            BackgroundColor3 = Palette.Input,
            BorderSizePixel = 0,
            ClipsDescendants = true,
        }, Root) :: Frame
        UI.Corner(Track, 4)
        local Fill = UI.Create("Frame", {
            Name = "Fill",
            Size = UDim2.fromScale(0, 1),
            BackgroundColor3 = Palette.Accent,
            BorderSizePixel = 0,
            Visible = false,
        }, Track) :: Frame
        UI.Corner(Fill, 4)
        local Segment = UI.Create("Frame", {
            Name = "Indeterminate",
            Position = UDim2.fromScale(0.35, 0),
            Size = UDim2.fromScale(0.3, 1),
            BackgroundColor3 = Palette.Accent,
            BorderSizePixel = 0,
            Visible = Settings.AutoComplete,
        }, Track) :: Frame
        UI.Corner(Segment, 4)
    
        local MotionValue: NumberValue? = nil
        if Settings.Animations then
            MotionValue = UI.Create("NumberValue", {Name = "MotionAlpha", Value = 0}, Root) :: NumberValue
        end
    
        FitHeight()
        local Self = setmetatable({
            _publicHandle = nil :: PublicObject?,
            Root = Root, _status = Status, _stroke = Stroke, _message = Settings.Message,
            _progressTrack = Track, _progressFill = Fill, _progressSegment = Segment, _percentageLabel = PercentageLabel,
            _percentage = 0, _indeterminate = Settings.AutoComplete,
            _motionValue = MotionValue, _motionConnection = nil :: RBXScriptConnection?,
            _motionPhase = (if MotionValue then "Entering" else "Visible") :: MotionPhase,
            _fillConnection = nil :: RBXScriptConnection?,
            _title = Title, _subtitle = Subtitle,
            _logoBadge = LogoBadge, _logo = Logo, _logoStroke = LogoStroke,
            _logoIsLucide = LogoIsLucide, _viewportScale = ViewportScale,
            _viewportConnection = nil :: RBXScriptConnection?,
            _settings = table.clone(Settings), _state = "Loading" :: State,
            _startedAt = os.clock(), _completionTask = nil :: thread?,
            _onCompleted = OnCompleted, _onAborted = OnAborted,
            _rootConnection = nil :: RBXScriptConnection?,
            _parentConnection = nil :: RBXScriptConnection?,
            _ownerGui = Parent,
        }, LoadingScreen) :: any
        Self._viewportConnection = Parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            if Self:_isLoading() then FitHeight() end
        end)
        Self._rootConnection = Root.Destroying:Connect(function()
            if not Self:_isLoading() then return end
            -- Do not recursively destroy the instance already being destroyed.
            Self.Root, Self._status, Self._stroke = nil, nil, nil
            Self:_destroy()
        end)
        Self._parentConnection = Root:GetPropertyChangedSignal("Parent"):Connect(function()
            if Self:_isLoading() and not Self:_hasOwner() then Self:_destroy() end
        end)
        -- The size listener only hides a fill once the latest zero target is
        -- reached. It does not schedule callbacks that could outlive retargeting.
        Self._fillConnection = Fill:GetPropertyChangedSignal("Size"):Connect(function()
            if Self:_isLoading() and not Self._indeterminate and Self._percentage == 0
                and Fill.Size.X.Scale <= 0 and Fill.Size.X.Offset == 0 then
                Fill.Visible = false
            end
        end)
        Self:_refreshProgress(false)
        if MotionValue then
            Self._motionConnection = MotionValue:GetPropertyChangedSignal("Value"):Connect(function()
                Self:_applyMotion()
            end)
            Self:_applyMotion()
            Animation.Play(MotionValue, {Value = 1}, ENTER_INFO)
        end
        return Self
    end
    
    return LoadingScreen
end

-- Module: Overlays/Dialog
__modules["Overlays/Dialog"] = function()
    
    -- AstralFlow UI | Overlays/Dialog.lua
    -- Individual modal dialog configuration and lifecycle.
    
    local TweenService = game:GetService("TweenService")
    local UserInputService = game:GetService("UserInputService")
    local GuiService = game:GetService("GuiService")
    
    local InteractionManager=__require("Core/InteractionManager")
    local TextEntry=__require("Utilities/TextEntry")
    local Theme = __require("Core/Theme")
    local Icons = __require("Utilities/Icons")
    
    local UI = __require("Utilities/Instance")
    
    local Dialog = {}
    Dialog.__index = Dialog
    
    -- Configuration types
    
    export type DialogStyle =
    	"Info"
    | "Confirm"
    | "Input"
    | "Options"
    | "Custom"
    
    export type DialogButtonStyle =
    	"Primary"
    | "Secondary"
    | "Danger"
    
    export type DialogState =
    	"Entering"
    | "Visible"
    | "Dismissing"
    | "Destroyed"
    
    export type CloseReason =
    	"Button"
    | "CloseButton"
    | "Backdrop"
    | "Escape"
    | "Programmatic"
    | "Replaced"
    | "Minimized"
    | "Destroyed"
    
    export type DialogValue = string | { string }
    
    export type ResultCallback = (...any) -> ()
    
    export type ValidationCallback =
    	(DialogValue?) -> (boolean, string?)
    
    export type ChangedCallback = (DialogValue?) -> ()
    
    export type ButtonConfig = {
    	Name: string,
    	Style: DialogButtonStyle?,
    	Callback: (() -> ())?,
    	CloseOnClick: boolean?,
    	Disabled: boolean?,
    	Icon: string?,
    }
    
    export type ResolvedButtonConfig = {
    	Name: string,
    	Style: DialogButtonStyle,
    	Callback: (() -> ())?,
    	CloseOnClick: boolean,
    	Disabled: boolean,
    	Icon: string?,
    }
    
    export type Config = {
    	Style: DialogStyle?,
    
    	Title: string?,
    	Description: string?,
    	Icon: string?,
    	IconColor: Color3?,
    	Width: number?,
    
    	ShowCloseButton: boolean?,
    	CloseOnBackdrop: boolean?,
    	CloseOnEscape: boolean?,
    
    	Callback: ResultCallback?,
    	OnClose: ((CloseReason) -> ())?,
    	OnChanged: ChangedCallback?,
    
    	ButtonText: string?,
    	ConfirmText: string?,
    	CancelText: string?,
    	ConfirmStyle: DialogButtonStyle?,
    
    	Placeholder: string?,
    	Default: DialogValue?,
    	Required: boolean?,
    	MaxLength: number?,
    	Validate: ValidationCallback?,
    
    	Options: { string }?,
    	Multi: boolean?,
    
    	Buttons: { ButtonConfig }?,
    }
    
    export type ResolvedConfig = {
    	Style: DialogStyle,
    
    	Title: string,
    	Description: string,
    	Icon: string,
    	IconColor: Color3?,
    	Width: number,
    
    	ShowCloseButton: boolean,
    	CloseOnBackdrop: boolean,
    	CloseOnEscape: boolean,
    
    	Callback: ResultCallback?,
    	OnClose: ((CloseReason) -> ())?,
    	OnChanged: ChangedCallback?,
    
    	ButtonText: string,
    	ConfirmText: string,
    	CancelText: string,
    	ConfirmStyle: DialogButtonStyle,
    
    	Placeholder: string,
    	Default: DialogValue?,
    	Required: boolean,
    	MaxLength: number?,
    	Validate: ValidationCallback?,
    
    	Options: { string },
    	Multi: boolean,
    
    	Buttons: { ResolvedButtonConfig },
    }
    
    -- Defaults
    
    local DEFAULT_STYLE: DialogStyle = "Info"
    local DEFAULT_TITLE = "Dialog"
    local DEFAULT_DESCRIPTION = ""
    local DEFAULT_WIDTH = 360
    
    local DEFAULT_ICONS: { [DialogStyle]: string } =
    	table.freeze({
    		Info = "info",
    		Confirm = "help-circle",
    		Input = "pencil",
    		Options = "list-checks",
    		Custom = "info",
    	})
    
    type DialogVisuals = {
    	Title: TextLabel,
    	Description: TextLabel,
    	Icon: ImageLabel,
    	ThemeBindings: { (Theme.Palette) -> () },
    	Backdrop: TextButton,
    	Offset: NumberValue,
    	Input: TextBox?,
    	InputAction: TextButton?,
    	OptionRows: { TextButton },
        Refit: (() -> ())?,
    }
    
    -- Object type
    
    export type DialogObject = typeof(
    	setmetatable(
    		{} :: {
    			Style: DialogStyle,
    			Title: string,
    			Description: string,
    			Icon: string,
    			IconColor: Color3?,
    			Width: number,
    
    			Root: (Frame | ScrollingFrame)?,
    			_layer: Frame?,
    			_overlayScreen: ScreenGui?,
    			_ownerScreen: ScreenGui?,
    			_visuals: DialogVisuals?,
    			_tweens: { Tween },
    			_animationConnection: RBXScriptConnection?,
    			_animationGeneration: number,
    			_previousSelection: GuiObject?,
    			_busy: boolean,
    
    			_config: ResolvedConfig,
    			_value: DialogValue?,
    			_valid: boolean,
    			_validationError: string?,
    			_validationVersion: number,
    			_validating: boolean,
    			_palette: Theme.Palette,
    			_state: DialogState,
    			_destroyed: boolean,
    
    			_closeReason: CloseReason?,
    			_onDestroyed: (() -> ())?,
    			_connections: { RBXScriptConnection },
    		},
    		Dialog
    	)
    )
    
    -- Keep modal ownership on the Window while rendering in a separate screen band.
    local MountedDialogs: { DialogObject } = {}
    local Owners: { [ScreenGui]: DialogObject } = {}
    
    local function TopDialog(): DialogObject?
    	return MountedDialogs[#MountedDialogs]
    end
    
    local function RestackDialogs()
    	for Index, Object in ipairs(MountedDialogs) do
    		local Overlay = Object._overlayScreen
    		if Overlay then
    			Overlay.DisplayOrder = 300 + Index
    		end
    	end
    end
    
    -- Internal query for non-modal overlays.
    function Dialog._hasMountedModal(): boolean
    	return TopDialog() ~= nil
    end
    
    -- Validation helpers
    
    local function IsFinite(Value: number): boolean
    	return Value == Value
    		and Value ~= math.huge
    		and Value ~= -math.huge
    end
    
    local function ValidateString(
    	Value: any,
    	Name: string,
    	AllowEmpty: boolean
    )
    	assert(
    		type(Value) == "string"
    			and (AllowEmpty or #Value > 0),
    		"[AstralFlow] Dialog " .. Name
    			.. " must be "
    			.. (if AllowEmpty
    				then "a string"
    				else "a non-empty string")
    	)
    end
    
    local function ValidateBoolean(
    	Value: any,
    	Name: string
    )
    	assert(
    		Value == nil or type(Value) == "boolean",
    		"[AstralFlow] Dialog " .. Name
    			.. " must be a boolean"
    	)
    end
    
    local function ValidateCallback(
    	Value: any,
    	Name: string
    )
    	assert(
    		Value == nil or type(Value) == "function",
    		"[AstralFlow] Dialog " .. Name
    			.. " must be a function"
    	)
    end
    
    local function ValidateStyle(Value: any)
    	assert(
    		Value == "Info"
    			or Value == "Confirm"
    			or Value == "Input"
    			or Value == "Options"
    			or Value == "Custom",
    		"[AstralFlow] Invalid Dialog Style"
    	)
    end
    
    local function ValidateButtonStyle(Value: any)
    	assert(
    		Value == "Primary"
    			or Value == "Secondary"
    			or Value == "Danger",
    		"[AstralFlow] Invalid Dialog button Style"
    	)
    end
    
    local function ValidateIcon(Value: any)
    	assert(
    		Value == nil or type(Value) == "string",
    		"[AstralFlow] Dialog Icon must be a string"
    	)
    end
    
    local function ValidateIconColor(Value: any)
    	assert(
    		Value == nil or typeof(Value) == "Color3",
    		"[AstralFlow] Dialog IconColor must be a Color3"
    	)
    end
    
    local function ValidateWidth(Value: any)
    	assert(
    		type(Value) == "number"
    			and IsFinite(Value)
    			and Value > 0,
    		"[AstralFlow] Dialog Width must be a finite positive number"
    	)
    end
    
    local function ValidateMaxLength(Value: any)
    	assert(
    		Value == nil
    			or (
    				type(Value) == "number"
    				and IsFinite(Value)
    				and Value > 0
    				and Value % 1 == 0
    			),
    		"[AstralFlow] Dialog MaxLength must be a positive integer"
    	)
    end
    
    local function ValidateArray(
    	Value: any,
    	Name: string
    )
    	assert(
    		type(Value) == "table",
    		"[AstralFlow] Dialog " .. Name
    			.. " must be an array"
    	)
    
    	local Count = 0
    
    	for Key in pairs(Value) do
    		assert(
    			type(Key) == "number"
    				and IsFinite(Key)
    				and Key >= 1
    				and Key % 1 == 0,
    			"[AstralFlow] Dialog " .. Name
    				.. " must be an array"
    		)
    
    		Count += 1
    	end
    
    	for Index = 1, Count do
    		assert(
    			Value[Index] ~= nil,
    			"[AstralFlow] Dialog " .. Name
    				.. " must not contain gaps"
    		)
    	end
    end
    
    local function ValidateStringArray(
    	Value: any,
    	Name: string
    )
    	ValidateArray(Value, Name)
    
    	local Seen: { [string]: boolean } = {}
    
    	for _, Item in ipairs(Value) do
    		ValidateString(Item, Name .. " entry", false)
    
    		assert(
    			not Seen[Item],
    			"[AstralFlow] Dialog " .. Name
    				.. " must not contain duplicate values"
    		)
    
    		Seen[Item] = true
    	end
    end
    
    -- Configuration helpers
    
    local function ResolveButton(
    	Settings: ButtonConfig
    ): ResolvedButtonConfig
    	assert(
    		type(Settings) == "table",
    		"[AstralFlow] Dialog button config must be a table"
    	)
    
    	ValidateString(Settings.Name, "button Name", false)
    
    	if Settings.Style ~= nil then
    		ValidateButtonStyle(Settings.Style)
    	end
    
    	ValidateCallback(Settings.Callback, "button Callback")
    	ValidateBoolean(Settings.CloseOnClick, "button CloseOnClick")
    	ValidateBoolean(Settings.Disabled, "button Disabled")
    	ValidateIcon(Settings.Icon)
    
    	return {
    		Name = Settings.Name,
    		Style = Settings.Style or "Primary",
    		Callback = Settings.Callback,
    
    		CloseOnClick =
    			if Settings.CloseOnClick ~= nil
    			then Settings.CloseOnClick
    			else true,
    
    		Disabled = Settings.Disabled == true,
    		Icon = Settings.Icon,
    	}
    end
    
    local function CloneValue(
    	Value: DialogValue?
    ): DialogValue?
    	if type(Value) == "table" then
    		return table.clone(Value)
    	end
    
    	return Value
    end
    
    -- Current values are independent of the original configuration.
    local function NormalizeValue(Config: ResolvedConfig, Value: DialogValue?): DialogValue?
    	if Config.Style == "Input" then
    		assert(type(Value) == "string", "[AstralFlow] Input dialog Value must be a string")
    		assert(Config.MaxLength == nil or #Value <= Config.MaxLength,
    			"[AstralFlow] Input dialog Value exceeds MaxLength")
    		return Value
    	elseif Config.Style == "Options" then
    		if Config.Multi then
    			ValidateStringArray(Value, "Value")
    			assert(type(Value) == "table")
    			for _, Item in ipairs(Value) do
    				assert(table.find(Config.Options, Item) ~= nil,
    					"[AstralFlow] Dialog Value contains an unknown option")
    			end
    			local Ordered: { string } = {}
    			for _, Option in ipairs(Config.Options) do
    				if table.find(Value, Option) then
    					table.insert(Ordered, Option)
    				end
    			end
    			return Ordered
    		end
    		assert(Value == nil or type(Value) == "string",
    			"[AstralFlow] Options dialog Value must be a string or nil")
    		assert(Value == nil or table.find(Config.Options, Value) ~= nil,
    			"[AstralFlow] Dialog Value is not a valid option")
    		return Value
    	end
    	return nil
    end
    
    local function ValuesEqual(A: DialogValue?, B: DialogValue?): boolean
    	if type(A) == "table" and type(B) == "table" then
    		if #A ~= #B then return false end
    		for Index, Item in ipairs(A) do
    			if B[Index] ~= Item then return false end
    		end
    		return true
    	end
    	return A == B
    end
    
    local function CloneConfig(
    	Settings: ResolvedConfig
    ): ResolvedConfig
    	local Snapshot = table.clone(Settings)
    
    	Snapshot.Options = table.clone(Settings.Options)
    	Snapshot.Default = CloneValue(Settings.Default)
    
    	Snapshot.Buttons = {}
    
    	for _, Button in ipairs(Settings.Buttons) do
    		table.insert(
    			Snapshot.Buttons,
    			table.clone(Button)
    		)
    	end
    
    	return Snapshot
    end
    
    -- Configuration resolution
    
    function Dialog.ResolveConfig(
    	Settings: Config?
    ): ResolvedConfig
    	assert(
    		Settings == nil or type(Settings) == "table",
    		"[AstralFlow] Dialog config must be a table"
    	)
    
    	local Options: Config = Settings or {}
    
    	if Options.Style ~= nil then
    		ValidateStyle(Options.Style)
    	end
    
    	local Style: DialogStyle =
    		Options.Style or DEFAULT_STYLE
    
    	if Options.Title ~= nil then
    		ValidateString(Options.Title, "Title", false)
    	end
    
    	if Options.Description ~= nil then
    		ValidateString(
    			Options.Description,
    			"Description",
    			true
    		)
    	end
    
    	ValidateIcon(Options.Icon)
    	ValidateIconColor(Options.IconColor)
    
    	if Options.Width ~= nil then
    		ValidateWidth(Options.Width)
    	end
    
    	ValidateBoolean(
    		Options.ShowCloseButton,
    		"ShowCloseButton"
    	)
    
    	ValidateBoolean(
    		Options.CloseOnBackdrop,
    		"CloseOnBackdrop"
    	)
    
    	ValidateBoolean(
    		Options.CloseOnEscape,
    		"CloseOnEscape"
    	)
    
    	ValidateCallback(Options.Callback, "Callback")
    	ValidateCallback(Options.OnClose, "OnClose")
    	ValidateCallback(Options.OnChanged, "OnChanged")
    	assert(Options.OnChanged == nil or Style == "Input" or Style == "Options",
    		"[AstralFlow] Dialog OnChanged requires Input or Options style")
    	ValidateCallback(Options.Validate, "Validate")
    
    	ValidateBoolean(Options.Required, "Required")
    	ValidateBoolean(Options.Multi, "Multi")
    	ValidateMaxLength(Options.MaxLength)
    
    	if Options.ButtonText ~= nil then
    		ValidateString(
    			Options.ButtonText,
    			"ButtonText",
    			false
    		)
    	end
    
    	if Options.ConfirmText ~= nil then
    		ValidateString(
    			Options.ConfirmText,
    			"ConfirmText",
    			false
    		)
    	end
    
    	if Options.CancelText ~= nil then
    		ValidateString(
    			Options.CancelText,
    			"CancelText",
    			false
    		)
    	end
    
    	if Options.ConfirmStyle ~= nil then
    		ValidateButtonStyle(Options.ConfirmStyle)
    	end
    
    	if Options.Placeholder ~= nil then
    		ValidateString(
    			Options.Placeholder,
    			"Placeholder",
    			true
    		)
    	end
    
    	local ResolvedOptions: { string } = {}
    
    	if Options.Options ~= nil then
    		ValidateStringArray(
    			Options.Options,
    			"Options"
    		)
    
    		ResolvedOptions = table.clone(Options.Options)
    	end
    
    	local ResolvedButtons: { ResolvedButtonConfig } = {}
    
    	if Options.Buttons ~= nil then
    		ValidateArray(Options.Buttons, "Buttons")
    
    		for _, Button in ipairs(Options.Buttons) do
    			table.insert(
    				ResolvedButtons,
    				ResolveButton(Button)
    			)
    		end
    	end
    
    	-- Style-specific configuration
    
    	local Default: DialogValue? = Options.Default
    	local Multi = Options.Multi == true
    
    	if Style == "Input" then
    		assert(
    			Default == nil or type(Default) == "string",
    			"[AstralFlow] Input dialog Default must be a string"
    		)
    
    		Default = Default or ""
    
    		if Options.MaxLength ~= nil then
    			assert(
    				type(Default) == "string"
    					and #Default <= Options.MaxLength,
    				"[AstralFlow] Input dialog Default exceeds MaxLength"
    			)
    		end
    
    	elseif Style == "Options" then
    		assert(
    			#ResolvedOptions > 0,
    			"[AstralFlow] Options dialog requires at least one option"
    		)
    
    		if Multi then
    			if Default == nil then
    				Default = {}
    			end
    
    			ValidateStringArray(Default, "Default")
    
    			assert(type(Default) == "table")
    
    			for _, Selected in ipairs(Default) do
    				assert(
    					table.find(
    						ResolvedOptions,
    						Selected
    					) ~= nil,
    					"[AstralFlow] Dialog Default contains an unknown option"
    				)
    			end
    
    		else
    			assert(
    				Default == nil
    					or type(Default) == "string",
    				"[AstralFlow] Options dialog Default must be a string"
    			)
    
    			if Default ~= nil then
    				assert(
    					table.find(
    						ResolvedOptions,
    						Default
    					) ~= nil,
    					"[AstralFlow] Dialog Default is not a valid option"
    				)
    			end
    		end
    
    	elseif Style == "Custom" then
    		assert(
    			#ResolvedButtons > 0,
    			"[AstralFlow] Custom dialog requires at least one button"
    		)
    
    		assert(
    			Default == nil,
    			"[AstralFlow] Custom dialog does not support Default"
    		)
    
    	else
    		assert(
    			Default == nil,
    			"[AstralFlow] Dialog Default is only supported by Input and Options"
    		)
    	end
    
    	assert(
    		Style == "Custom" or Options.Buttons == nil,
    		"[AstralFlow] Dialog Buttons require Custom style"
    	)
    
    	assert(
    		Style == "Options" or Options.Options == nil,
    		"[AstralFlow] Dialog Options require Options style"
    	)
    
    	assert(
    		Style == "Options" or Options.Multi == nil,
    		"[AstralFlow] Dialog Multi requires Options style"
    	)
    
    	return {
    		Style = Style,
    
    		Title = Options.Title or DEFAULT_TITLE,
    		Description =
    			Options.Description or DEFAULT_DESCRIPTION,
    
    		Icon = Options.Icon or DEFAULT_ICONS[Style],
    		IconColor = Options.IconColor,
    		Width = Options.Width or DEFAULT_WIDTH,
    
    		ShowCloseButton =
    			if Options.ShowCloseButton ~= nil
    			then Options.ShowCloseButton
    			else true,
    
    		CloseOnBackdrop =
    			Options.CloseOnBackdrop == true,
    
    		CloseOnEscape =
    			if Options.CloseOnEscape ~= nil
    			then Options.CloseOnEscape
    			else true,
    
    		Callback = Options.Callback,
    		OnClose = Options.OnClose,
    		OnChanged = Options.OnChanged,
    
    		ButtonText = Options.ButtonText or "Okay",
    
    		ConfirmText =
    			Options.ConfirmText
    			or (if Style == "Input"
    				then "Submit"
    				else "Confirm"),
    
    		CancelText = Options.CancelText or "Cancel",
    
    		ConfirmStyle =
    			Options.ConfirmStyle or "Primary",
    
    		Placeholder =
    			Options.Placeholder or "Enter a value...",
    
    		Default = CloneValue(Default),
    		Required = Options.Required == true,
    		MaxLength = Options.MaxLength,
    		Validate = Options.Validate,
    
    		Options = ResolvedOptions,
    		Multi = Multi,
    
    		Buttons = ResolvedButtons,
    	}
    end
    
    -- Visual construction (Stage 9.4.3)
    
    local function SetImage(Image: ImageLabel, Data: Icons.IconData?)
    	Image.Visible = Data ~= nil
    	Image.Image = if Data then Data.Image else ""
    	Image.ImageRectSize = if Data then Data.ImageRectSize else Vector2.zero
    	Image.ImageRectOffset = if Data then Data.ImageRectOffset else Vector2.zero
    end
    
    function Dialog._refreshVisuals(self: DialogObject)
    	local Visuals = self._visuals
    	local Root = self.Root
    	if not Visuals or not Root then
    		return
    	end
    
    	if not Visuals.Refit then Root.Size = UDim2.fromOffset(self.Width, 0) end
    	Visuals.Title.Text = self.Title
    	Visuals.Description.Text = self.Description
    	Visuals.Description.Visible = self.Description ~= ""
    
    	local Data = self:GetIconData()
    	SetImage(Visuals.Icon, Data)
    	Visuals.Icon.ImageColor3 = self:GetIconColor()
    
    	local Left = if Data then 34 else 0
    	local Right = if self._config.ShowCloseButton then 32 else 0
    	Visuals.Title.Position = UDim2.fromOffset(Left, 0)
    	Visuals.Title.Size = UDim2.new(1, -Left - Right, 0, 28)
    	for _, Apply in ipairs(Visuals.ThemeBindings) do
    		Apply(self._palette)
    	end
        if Visuals.Refit then Visuals.Refit() end
    end
    
    function Dialog._buildVisuals(self: DialogObject, Owner: Frame)
    	assert(not self._destroyed and not self.Root,
    		"[AstralFlow] Dialog cannot attach visuals twice")
    	local Screen = Owner:FindFirstAncestorWhichIsA("ScreenGui")
    	assert(Screen, "[AstralFlow] Dialog owner must belong to a ScreenGui")
    
    	assert(not Owners[Screen],
    		"[AstralFlow] Only one modal dialog can be mounted per ScreenGui")
    	local Parent = Screen.Parent
    	assert(Parent, "[AstralFlow] Dialog owner ScreenGui must be parented")
    	local Overlay = UI.Create("ScreenGui", {
    		Name = "AstralFlowDialog",
    		ResetOnSpawn = Screen.ResetOnSpawn,
    		Enabled = Screen.Enabled,
    		ZIndexBehavior = Screen.ZIndexBehavior,
    		DisplayOrder = 301,
    	}) :: ScreenGui
    	Overlay.ScreenInsets = Screen.ScreenInsets
    	Overlay.ClipToDeviceSafeArea = Screen.ClipToDeviceSafeArea
    	Overlay.SafeAreaCompatibility = Screen.SafeAreaCompatibility
    	self._overlayScreen = Overlay
    	self._ownerScreen = Screen
    	local Palette = self._palette
    	local Bindings: { (Theme.Palette) -> () } = {}
    	local function Bind(Apply: (Theme.Palette) -> ())
    		table.insert(Bindings, Apply)
    		Apply(Palette)
    	end
    
    	local Layer = UI.Create("Frame", {
    		Name = "DialogLayer",
    		Size = UDim2.fromScale(1, 1),
    		BackgroundTransparency = 1,
    		ClipsDescendants = false,
    		ZIndex = 100,
    	}) :: Frame
    	self._layer = Layer
    
    	local Backdrop = UI.Create("TextButton", {
    		Name = "Backdrop",
    		Size = UDim2.fromScale(1, 1),
    		BackgroundColor3 = Color3.new(0, 0, 0),
    		BackgroundTransparency = 1,
    		BorderSizePixel = 0,
    		Text = "",
    		AutoButtonColor = false,
    		Active = true,
    		Selectable = false,
    		ZIndex = 1,
    	}, Layer) :: TextButton
    
    	local Offset = Instance.new("NumberValue")
    	Offset.Name = "AnimationOffset"
    	Offset.Value = 12
    	Offset.Parent = Layer
    
        local Responsive = Owner:GetAttribute("AstralFlowResponsive") == true
        -- Responsive roots keep the same child paths and support vertical overflow.
        -- Legacy/opt-out owners retain their original Frame and auto-height mode.
    	local Root = UI.Create(if Responsive then "ScrollingFrame" else "Frame", {
    		Name = "Dialog",
    		AnchorPoint = Vector2.new(0.5, 0.5),
    		Size = UDim2.fromOffset(self.Width, 0),
    		AutomaticSize = if Responsive then Enum.AutomaticSize.None else Enum.AutomaticSize.Y,
    		BorderSizePixel = 0,
    		Active = true,
    		ZIndex = 2,
    	}, Layer) :: (Frame | ScrollingFrame)
        if Root:IsA("ScrollingFrame") then
            Root.CanvasSize = UDim2.fromOffset(0, 0)
            Root.ScrollingDirection = Enum.ScrollingDirection.Y
            Root.ScrollBarThickness = 0
            Root.ScrollingEnabled = false
            Root.ScrollBarImageColor3 = Palette.Muted
            Root.ClipsDescendants = true
        end
    	self.Root = Root
    	UI.Corner(Root, 10)
    	local Stroke = UI.Stroke(Root, Palette.Border)
    	UI.Padding(Root, 16, 16, 16, 16)
    	local RootLayout = UI.List(Root, { Padding = UDim.new(0, 12) })
    	Bind(function(P)
    		Root.BackgroundColor3 = P.Surface
    		Stroke.Color = P.Border
            if Root:IsA("ScrollingFrame") then Root.ScrollBarImageColor3 = P.Muted end
    	end)
    
    	local Header = UI.Create("Frame", {
    		Name = "Header",
    		BackgroundTransparency = 1,
    		Size = UDim2.new(1, 0, 0, 28),
    		AutomaticSize = Enum.AutomaticSize.Y,
    		LayoutOrder = 1,
    	}, Root) :: Frame
    
    	local Icon = UI.Create("ImageLabel", {
    		Name = "Icon",
    		BackgroundTransparency = 1,
    		Size = UDim2.fromOffset(24, 24),
    		Position = UDim2.fromOffset(0, 2),
    	}, Header) :: ImageLabel
    
    	local Title = UI.Create("TextLabel", {
    		Name = "Title",
    		BackgroundTransparency = 1,
    		Size = UDim2.new(1, -66, 0, 28),
    		AutomaticSize = Enum.AutomaticSize.Y,
    		TextWrapped = true,
    		TextXAlignment = Enum.TextXAlignment.Left,
    		Font = Enum.Font.GothamBold,
    		TextSize = 16,
    	}, Header) :: TextLabel
    
    	local Close = UI.Create("TextButton", {
    		Name = "CloseButton",
    		AnchorPoint = Vector2.new(1, 0),
    		Position = UDim2.fromScale(1, 0),
    		Size = UDim2.fromOffset(28, 28),
    		BackgroundTransparency = 1,
    		Text = "×",
    		TextSize = 22,
    		Font = Enum.Font.Gotham,
    		AutoButtonColor = false,
    		Selectable = false,
    		Visible = self._config.ShowCloseButton,
    		Active = self._config.ShowCloseButton,
    	}, Header) :: TextButton
    
    	local Description = UI.Create("TextLabel", {
    		Name = "Description",
    		BackgroundTransparency = 1,
    		Size = UDim2.new(1, 0, 0, 0),
    		AutomaticSize = Enum.AutomaticSize.Y,
    		TextWrapped = true,
    		TextXAlignment = Enum.TextXAlignment.Left,
    		Font = Enum.Font.Gotham,
    		TextSize = 13,
    		LayoutOrder = 2,
    	}, Root) :: TextLabel
    	Bind(function(P)
    		Title.TextColor3 = P.Text
    		Close.TextColor3 = P.Muted
    		Description.TextColor3 = P.Muted
    	end)
    
    	local Config = self._config
    	-- Preserve Content.OptionN paths while bounding the option viewport.
    	local Content: GuiObject
    	if Config.Style == "Options" then
    		Content = UI.Create("ScrollingFrame", {
    			Name = "Content",
    			BackgroundTransparency = 1,
    			BorderSizePixel = 0,
    			Size = UDim2.new(1, 0, 0, math.min(184, #Config.Options * 38 - 4)),
    			CanvasSize = UDim2.fromOffset(0, 0),
    			ScrollingDirection = Enum.ScrollingDirection.Y,
    			ScrollBarThickness = 4,
    			VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
    			ClipsDescendants = true,
    			LayoutOrder = 3,
    		}, Root) :: ScrollingFrame
    	else
    		Content = UI.Create("Frame", {
    			Name = "Content",
    			BackgroundTransparency = 1,
    			Size = UDim2.new(1, 0, 0, 0),
    			AutomaticSize = Enum.AutomaticSize.Y,
    			LayoutOrder = 3,
    			Visible = Config.Style == "Input",
    		}, Root) :: Frame
    	end
    	local ContentLayout = UI.List(Content, { Padding = UDim.new(0, 6) })
    	local OptionRows: { TextButton } = {}
    	if Content:IsA("ScrollingFrame") then
    		local Scroll = Content
    		UI.Padding(Scroll, 1, 1, 1, 1)
    		local function UpdateCanvas()
    			if self._destroyed then return end
    			local Height = math.max(0, ContentLayout.AbsoluteContentSize.Y) + 2
    			Scroll.CanvasSize = UDim2.fromOffset(0, Height)
    			Scroll.Size = UDim2.new(1, 0, 0, math.min(184, Height))
    		end
    		table.insert(self._connections, ContentLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(UpdateCanvas))
    		Bind(function(P) Scroll.ScrollBarImageColor3 = P.Muted end)
    	end
    
    	local InputField: TextBox? = nil
    	local InputAction: TextButton? = nil
    	if Config.Style == "Input" then
    		local Input = UI.Create("TextBox", {
    			Name = "Input",
    			Size = UDim2.new(1, 0, 0, 36),
    			BorderSizePixel = 0,
    			Text = if type(self._value) == "string" then self._value else "",
    			PlaceholderText = Config.Placeholder,
    			TextEditable = false,
    			MultiLine = false,
    			ClearTextOnFocus = false,
    			TextXAlignment = Enum.TextXAlignment.Left,
    			Font = Enum.Font.Gotham,
    			TextSize = 13,
    		}, Content) :: TextBox
    		InputField = Input
    		UI.Corner(Input, 6)
    		UI.Padding(Input, 10, 10)
    		local InputStroke = UI.Stroke(Input, Palette.Border)
    		Bind(function(P)
    			Input.BackgroundColor3 = P.Input
    			Input.TextColor3 = P.Text
    			Input.PlaceholderColor3 = P.Muted
    			InputStroke.Color = if self._validationError then P.Error else P.Border
    			local Text = if type(self._value) == "string" then self._value else ""
    			if Input.Text ~= Text then Input.Text = Text end
    		end)
    	elseif Config.Style == "Options" then
    		for Index, Option in ipairs(Config.Options) do
    			local Row = UI.Create("TextButton", {
    				Name = "Option" .. Index,
    				Size = UDim2.new(1, 0, 0, 32),
    				AutomaticSize = Enum.AutomaticSize.Y,
    				BorderSizePixel = 0,
    				Text = "",
    				TextWrapped = true,
    				TextXAlignment = Enum.TextXAlignment.Left,
    				TextSize = 13,
    				Font = Enum.Font.Gotham,
    				AutoButtonColor = false,
    				Selectable = true,
    				Active = true,
    				LayoutOrder = Index,
    			}, Content) :: TextButton
    			table.insert(OptionRows, Row)
    			local OptionIndex = Index
    			table.insert(self._connections, Row.Activated:Connect(function()
    				self:_activateOption(OptionIndex)
    			end))
    			UI.Corner(Row, 6)
    			UI.Padding(Row, 10, 10, 6, 6)
    			UI.List(Row, {
    				FillDirection = Enum.FillDirection.Horizontal,
    				VerticalAlignment = Enum.VerticalAlignment.Center,
    				Padding = UDim.new(0, 8),
    			})
    			local Marker = UI.Create("ImageLabel", {
    				Name = "SelectionIcon",
    				BackgroundTransparency = 1,
    				Size = UDim2.fromOffset(16, 16),
    				ScaleType = Enum.ScaleType.Fit,
    				Active = false,
    				LayoutOrder = 1,
    			}, Row) :: ImageLabel
    			local Label = UI.Create("TextLabel", {
    				Name = "Label",
    				BackgroundTransparency = 1,
    				Size = UDim2.new(1, -24, 0, 20),
    				AutomaticSize = Enum.AutomaticSize.Y,
    				Text = Option,
    				TextWrapped = true,
    				TextXAlignment = Enum.TextXAlignment.Left,
    				TextSize = 13,
    				Font = Enum.Font.Gotham,
    				Active = false,
    				LayoutOrder = 2,
    			}, Row) :: TextLabel
    			local RowStroke = UI.Stroke(Row, Palette.Border)
    			Bind(function(P)
    				local Value = self._value
    				local Selected = if type(Value) == "table"
    					then table.find(Value, Option) ~= nil else Value == Option
    				local IconName = if not Selected then "circle"
    					elseif Config.Multi then "circle-check" else "circle-dot"
    				SetImage(Marker, Icons.Get(IconName))
    				Marker.ImageColor3 = if Selected then P.Accent else P.Muted
    				Row.BackgroundColor3 = if Selected then P.Hover else P.Input
    				Label.TextColor3 = if Selected then P.Accent else P.Text
    				RowStroke.Color = if Selected then P.Accent else P.Border
    			end)
    		end
    	end
    
    	if Config.Style == "Input" or Config.Style == "Options" then
    		local ErrorLabel = UI.Create("TextLabel", {
    			Name = "ValidationError",
    			BackgroundTransparency = 1,
    			Size = UDim2.new(1, 0, 0, 0),
    			AutomaticSize = Enum.AutomaticSize.Y,
    			Text = "",
    			TextWrapped = true,
    			TextXAlignment = Enum.TextXAlignment.Left,
    			Font = Enum.Font.Gotham,
    			TextSize = 12,
    			LayoutOrder = 4,
    			Visible = false,
    		}, Root) :: TextLabel
    		Bind(function(P)
    			ErrorLabel.TextColor3 = P.Error
    			ErrorLabel.Text = self._validationError or ""
    			ErrorLabel.Visible = self._validationError ~= nil
    		end)
    	end
    
    	local Actions = UI.Create("Frame", {
    		Name = "Actions",
    		BackgroundTransparency = 1,
    		Size = UDim2.new(1, 0, 0, 0),
    		AutomaticSize = Enum.AutomaticSize.Y,
    		LayoutOrder = 5,
    	}, Root) :: Frame
    
    	type VisualButton = {
    		Name: string,
    		Style: DialogButtonStyle,
    		Disabled: boolean?,
    		Icon: string?,
    	}
    	local Buttons: { VisualButton } = {}
    	if Config.Style == "Custom" then
    		for _, Button in ipairs(Config.Buttons) do
    			table.insert(Buttons, {
    				Name = Button.Name, Style = Button.Style,
    				Disabled = Button.Disabled, Icon = Button.Icon,
    			})
    		end
    	elseif Config.Style == "Info" then
    		table.insert(Buttons, { Name = Config.ButtonText, Style = "Primary" })
    	else
    		table.insert(Buttons, { Name = Config.CancelText, Style = "Secondary" })
    		table.insert(Buttons, { Name = Config.ConfirmText, Style = Config.ConfirmStyle })
    	end
    
    	-- Lots of custom actions stack rather than shrinking to unusable widths.
    	local Horizontal = #Buttons <= 3
    	local ActionLayout = UI.List(Actions, {
    		FillDirection = if Horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
    		Padding = UDim.new(0, 8),
    	})
        local ActionButtons: {TextButton} = {}
    	for Index, Button in ipairs(Buttons) do
    		local Count = #Buttons
    		local Action = UI.Create("TextButton", {
    			Name = "Action" .. Index,
    			Size = if Horizontal then UDim2.new(1 / Count, -8 * (Count - 1) / Count, 0, 34)
    				else UDim2.new(1, 0, 0, 34),
    			BorderSizePixel = 0,
    			Text = "",
    			AutoButtonColor = false,
    			Selectable = false,
    			Active = not Button.Disabled,
    			LayoutOrder = Index,
    		}, Actions) :: TextButton
            table.insert(ActionButtons, Action)
    		if (Config.Style == "Input" or Config.Style == "Options") and Index == 2 then InputAction = Action end
    		table.insert(self._connections, Action.Activated:Connect(function()
    			self:_activateAction(Index)
    		end))
    		UI.Corner(Action, 6)
    		local Data = Icons.Get(Button.Icon)
    		local Label = UI.Create("TextLabel", {
    			Name = "Label",
    			BackgroundTransparency = 1,
    			Position = UDim2.fromOffset(if Data then 26 else 4, 0),
    			Size = UDim2.new(1, if Data then -30 else -8, 1, 0),
    			Text = Button.Name,
    			TextTruncate = Enum.TextTruncate.AtEnd,
    			Font = Enum.Font.GothamMedium,
    			TextSize = 13,
    		}, Action) :: TextLabel
    		local ActionIcon = UI.Create("ImageLabel", {
    			Name = "Icon",
    			BackgroundTransparency = 1,
    			Size = UDim2.fromOffset(16, 16),
    			Position = UDim2.fromOffset(8, 9),
    		}, Action) :: ImageLabel
    		SetImage(ActionIcon, Data)
    		Bind(function(P)
    			Action.BackgroundColor3 = if Button.Style == "Danger" then P.Error
    				elseif Button.Style == "Primary" then P.Accent else P.Input
    			Label.TextColor3 = if Button.Style == "Secondary" then P.Text else P.AccentText
    			ActionIcon.ImageColor3 = Label.TextColor3
    			local Disabled = Button.Disabled == true
    			if (Config.Style == "Input" or Config.Style == "Options") and Index == 2 then
    				Disabled = not self:IsValid()
    				Action.Active = not Disabled and self:_canUpdate()
    			end
    			Action.BackgroundTransparency = if Disabled then 0.5 else 0
    			Label.TextTransparency = if Disabled then 0.5 else 0
    			ActionIcon.ImageTransparency = Label.TextTransparency
    		end)
    	end
    
    	self._visuals = {
    		Title = Title, Description = Description, Icon = Icon,
    		ThemeBindings = Bindings,
    		Backdrop = Backdrop, Offset = Offset,
    		Input = InputField, InputAction = InputAction, OptionRows = OptionRows,
            Refit = nil,
    	}
    
    	local function Recenter()
    		if self._destroyed then return end
    		local Center = Owner.AbsolutePosition + Owner.AbsoluteSize / 2
    		- Layer.AbsolutePosition
            if Responsive then
                local Bounds = Layer.AbsoluteSize
                local Half = Root.AbsoluteSize / 2
                if Bounds.X > 0 and Bounds.Y > 0 then
                    Center = Vector2.new(
                        math.clamp(Center.X, math.min(Half.X, Bounds.X/2), math.max(Bounds.X-Half.X, Bounds.X/2)),
                        math.clamp(Center.Y + Offset.Value, math.min(Half.Y, Bounds.Y/2), math.max(Bounds.Y-Half.Y, Bounds.Y/2))
                    )
                    Root.Position = UDim2.fromOffset(Center.X, Center.Y)
                    return
                end
            end
    		Root.Position = UDim2.fromOffset(Center.X, Center.Y + Offset.Value)
    	end
        local function Refit()
            if self._destroyed or not Root:IsA("ScrollingFrame") then return end
            local Bounds = Layer.AbsoluteSize
            if Bounds.X <= 0 or Bounds.Y <= 0 then return end
            local Compact = Owner:GetAttribute("AstralFlowCompact") == true or Bounds.X < 560
            local Width = math.min(self.Width, math.max(1, Bounds.X - 16))
            if Compact and Owner.AbsoluteSize.X > 0 then
                Width = math.min(Width, math.max(1, Owner.AbsoluteSize.X - 16))
            end
            local HeaderHeight = if Compact then 44 else 28
            Header.Size = UDim2.new(1, 0, 0, HeaderHeight)
            Close.Size = UDim2.fromOffset(HeaderHeight, HeaderHeight)
            local Left = if Icon.Visible then 34 else 0
            local Right = if Config.ShowCloseButton then HeaderHeight + 4 else 0
            Title.Position = UDim2.fromOffset(Left, if Compact then 8 else 0)
            Title.Size = UDim2.new(1, -Left - Right, 0, 28)
            Icon.Position = UDim2.fromOffset(0, if Compact then 10 else 2)
            if InputField then InputField.Size = UDim2.new(1, 0, 0, if Compact then 44 else 36) end
            for _, Row in OptionRows do
                Row.Size = UDim2.new(1, 0, 0, if Compact then 44 else 32)
            end
            local Across = #Buttons <= 3 and (not Compact or Width >= 300 or #Buttons <= 2)
            ActionLayout.FillDirection = if Across then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
            for _, Action in ActionButtons do
                local Height = if Compact then 44 else 34
                local Count = #Buttons
                Action.Size = if Across then UDim2.new(1 / Count, -8 * (Count - 1) / Count, 0, Height)
                    else UDim2.new(1, 0, 0, Height)
            end
            local FullHeight = RootLayout.AbsoluteContentSize.Y + 32
            local Height = math.min(FullHeight, math.max(1, Bounds.Y - 16))
            Root.Size = UDim2.fromOffset(Width, Height)
            Root.CanvasSize = UDim2.fromOffset(0, FullHeight)
            Root.ScrollingEnabled = FullHeight > Height
            Root.ScrollBarThickness = if Root.ScrollingEnabled then 3 else 0
            if not Root.ScrollingEnabled then Root.CanvasPosition = Vector2.zero end
            Recenter()
        end
        if Responsive and self._visuals then self._visuals.Refit = Refit end
    	local function Track(Connection: RBXScriptConnection)
    		table.insert(self._connections, Connection)
    	end
    	if InputField then
    		local Field = InputField
    		Track(Field:GetPropertyChangedSignal("Text"):Connect(function()
    			self:_syncInputText()
    		end))
    		Track(Field.FocusLost:Connect(function(EnterPressed)
    			if EnterPressed and TopDialog() == self then self:Submit() end
    		end))
    		Track(Field.Focused:Connect(function()
    			if TopDialog() ~= self or self._state ~= "Visible" then
    				Field:ReleaseFocus()
    			end
    		end))
    		TextEntry.Watch(Field,function()
    			return TopDialog()==self and self._state=="Visible" and Field.TextEditable
    		end,function()
    			if Field:IsFocused() then Field:ReleaseFocus(false) end
    		end,Track)
    		Track(Field.Destroying:Connect(function()
    			task.defer(function() self:Destroy() end)
    		end))
    	end
    	Track(Offset:GetPropertyChangedSignal("Value"):Connect(Recenter))
    	Track(Close.Activated:Connect(function()
    		self:_requestDismiss("CloseButton")
    	end))
    	Track(Backdrop.Activated:Connect(function()
    		self:_requestDismiss("Backdrop")
    	end))
    	Track(UserInputService.InputBegan:Connect(function(Input, _Processed)
    		if Input.KeyCode == Enum.KeyCode.Escape then
    			self:_handleEscape()
    		end
    	end))
    	Track(Owner:GetPropertyChangedSignal("AbsolutePosition"):Connect(Recenter))
    	Track(Owner:GetPropertyChangedSignal("AbsoluteSize"):Connect(if Responsive then Refit else Recenter))
    	Track(Layer:GetPropertyChangedSignal("AbsolutePosition"):Connect(Recenter))
        if Responsive then
            Track(Owner:GetAttributeChangedSignal("AstralFlowCompact"):Connect(Refit))
            Track(Layer:GetPropertyChangedSignal("AbsoluteSize"):Connect(Refit))
            Track(RootLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(Refit))
            Track(Root:GetPropertyChangedSignal("AbsoluteSize"):Connect(Recenter))
        end
    	Track(Owner.Destroying:Connect(function()
    		self:Destroy()
    	end))
    	Track(Root.Destroying:Connect(function()
    		self:_dispose("Destroyed", false)
    	end))
    	Track(Layer.Destroying:Connect(function()
    		self._layer = nil
    		self:_dispose("Destroyed", false)
    	end))
    	Track(Overlay.Destroying:Connect(function()
    		self._overlayScreen = nil
    		self._layer = nil
    		self:_dispose("Destroyed", false)
    	end))
    	Track(Screen.Destroying:Connect(function()
    		self:Destroy()
    	end))
    	Track(Screen:GetPropertyChangedSignal("Enabled"):Connect(function()
    		Overlay.Enabled = Screen.Enabled
    	end))
    
    	-- External detachment/reparenting is as terminal as destruction.
    	Track(Owner.AncestryChanged:Connect(function()
    		if not Owner:IsDescendantOf(Screen) then self:Destroy() end
    	end))
    	Track(Root.AncestryChanged:Connect(function()
    		if Root.Parent ~= Layer then self:Destroy() end
    	end))
    	Track(Layer.AncestryChanged:Connect(function()
    		if Layer.Parent ~= Overlay then self:Destroy() end
    	end))
    	Track(Overlay.AncestryChanged:Connect(function()
    		if Overlay.Parent ~= Parent then self:Destroy() end
    	end))
    	Track(Screen.AncestryChanged:Connect(function()
    		if Screen.Parent ~= Parent then self:Destroy() end
    	end))
    	Track(Backdrop.Destroying:Connect(function()
    		task.defer(function() self:Destroy() end)
    	end))
    	Track(Offset.Destroying:Connect(function()
    		task.defer(function() self:Destroy() end)
    	end))
    
    	self:_refreshVisuals()
    	self._state = "Entering"
    	Owners[Screen] = self
    	Layer.Parent = Overlay
    	table.insert(MountedDialogs, self)
    	RestackDialogs()
    	Overlay.Parent = Parent
    	if self._destroyed then return end
    	self._previousSelection = GuiService.SelectedObject
    	Track(GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
    		local Selected = GuiService.SelectedObject
    		if TopDialog() == self and Selected and not Selected:IsDescendantOf(Root) then
    			GuiService.SelectedObject = nil
    		end
    	end))
    	GuiService.SelectedObject = nil
    	if self._destroyed then return end
    	local Focused = UserInputService:GetFocusedTextBox()
    	if Focused then Focused:ReleaseFocus() end
    	if not self._destroyed then
            if Responsive then Refit() else Recenter() end
    		self:_animate(false)
    	end
    end
    
    
    -- Object construction
    
    function Dialog._newResolved(
    	Config: ResolvedConfig,
    	Palette: Theme.Palette,
    	Owner: Frame?
    ): DialogObject
    	Config = CloneConfig(Config)
    
    	assert(
    		type(Palette) == "table",
    		"[AstralFlow] Dialog palette must be a table"
    	)
    
    	local self: DialogObject = setmetatable({
    		Style = Config.Style,
    		Title = Config.Title,
    		Description = Config.Description,
    		Icon = Config.Icon,
    		IconColor = Config.IconColor,
    		Width = Config.Width,
    
    		Root = nil,
    		_layer = nil,
    		_overlayScreen = nil,
    		_ownerScreen = nil,
    		_visuals = nil,
    		_tweens = {},
    		_animationConnection = nil,
    		_animationGeneration = 0,
    		_previousSelection = nil,
    		_busy = false,
    
    		_config = Config,
    		_value = NormalizeValue(Config, Config.Default),
    		_valid = false,
    		_validationError = nil,
    		_validationVersion = 0,
    		_validating = false,
    		_palette = table.clone(Palette),
    		_state = "Visible",
    		_destroyed = false,
    
    		_closeReason = nil,
    		_onDestroyed = nil,
    		_connections = {},
    	}, Dialog) :: any
    
    	if Config.Style == "Input" or Config.Style == "Options" then
    		self:_validateCurrent()
    	end
    
    	if Owner then
    		local Success, Error = pcall(function()
    			self:_buildVisuals(Owner)
                InteractionManager.CancelAll()
    		end)
    		if not Success then
    			self._config.OnClose = nil
    			self:Destroy()
    			error(Error, 2)
    		end
    	end
    
    	return self
    end
    
    function Dialog.new(
    	Settings: Config?,
    	Palette: Theme.Palette,
    	Owner: Frame?
    ): DialogObject
    	return Dialog._newResolved(Dialog.ResolveConfig(Settings), Palette, Owner)
    end
    
    -- Configuration getters
    
    function Dialog.GetStyle(
    	self: DialogObject
    ): DialogStyle
    	return self.Style
    end
    
    function Dialog.GetTitle(
    	self: DialogObject
    ): string
    	return self.Title
    end
    
    function Dialog.GetDescription(
    	self: DialogObject
    ): string
    	return self.Description
    end
    
    function Dialog.GetIcon(
    	self: DialogObject
    ): string
    	return self.Icon
    end
    
    function Dialog.GetIconColor(
    	self: DialogObject
    ): Color3
    	return self.IconColor or self._palette.Accent
    end
    
    function Dialog.GetIconData(
    	self: DialogObject
    ): Icons.IconData?
    	return Icons.Get(self.Icon)
    end
    
    function Dialog.GetWidth(
    	self: DialogObject
    ): number
    	return self.Width
    end
    
    function Dialog.GetConfig(
    	self: DialogObject
    ): ResolvedConfig
    	return CloneConfig(self._config)
    end
    
    function Dialog.GetButtons(
    	self: DialogObject
    ): { ResolvedButtonConfig }
    	local Buttons: { ResolvedButtonConfig } = {}
    
    	for _, Button in ipairs(self._config.Buttons) do
    		table.insert(Buttons, table.clone(Button))
    	end
    
    	return Buttons
    end
    
    function Dialog.GetOptions(
    	self: DialogObject
    ): { string }
    	return table.clone(self._config.Options)
    end
    
    function Dialog.GetDefault(
    	self: DialogObject
    ): DialogValue?
    	return CloneValue(self._config.Default)
    end
    
    -- Configuration setters
    
    function Dialog._canUpdate(
    	self: DialogObject
    ): boolean
    	return not self._destroyed
    		and (
    			self._state == "Entering"
    			or self._state == "Visible"
    		)
    end
    
    function Dialog.SetTitle(
    	self: DialogObject,
    	Value: string
    ): boolean
    	if not self:_canUpdate() then
    		return false
    	end
    
    	ValidateString(Value, "Title", false)
    
    	self.Title = Value
    	self._config.Title = Value
    	self:_refreshVisuals()
    
    	return true
    end
    
    function Dialog.SetDescription(
    	self: DialogObject,
    	Value: string
    ): boolean
    	if not self:_canUpdate() then
    		return false
    	end
    
    	ValidateString(Value, "Description", true)
    
    	self.Description = Value
    	self._config.Description = Value
    	self:_refreshVisuals()
    
    	return true
    end
    
    function Dialog.SetIcon(
    	self: DialogObject,
    	Value: string?
    ): boolean
    	if not self:_canUpdate() then
    		return false
    	end
    
    	ValidateIcon(Value)
    
    	local Icon = Value or DEFAULT_ICONS[self.Style]
    
    	self.Icon = Icon
    	self._config.Icon = Icon
    	self:_refreshVisuals()
    
    	return true
    end
    
    function Dialog.SetIconColor(
    	self: DialogObject,
    	Value: Color3?
    ): boolean
    	if not self:_canUpdate() then
    		return false
    	end
    
    	ValidateIconColor(Value)
    
    	self.IconColor = Value
    	self._config.IconColor = Value
    	self:_refreshVisuals()
    
    	return true
    end
    
    function Dialog.SetWidth(
    	self: DialogObject,
    	Value: number
    ): boolean
    	if not self:_canUpdate() then
    		return false
    	end
    
    	ValidateWidth(Value)
    
    	self.Width = Value
    	self._config.Width = Value
    	self:_refreshVisuals()
    
    	return true
    end
    
    -- Theme management
    
    function Dialog.GetPalette(
    	self: DialogObject
    ): Theme.Palette
    	return table.clone(self._palette)
    end
    
    function Dialog._applyTheme(
    	self: DialogObject,
    	Palette: Theme.Palette
    )
    	if self._destroyed then
    		return
    	end
    
    	assert(
    		type(Palette) == "table",
    		"[AstralFlow] Dialog palette must be a table"
    	)
    
    	self._palette = table.clone(Palette)
    	self:_refreshVisuals()
    end
    
    -- Lifecycle inspection
    
    function Dialog.GetState(
    	self: DialogObject
    ): DialogState
    	return self._state
    end
    
    function Dialog.IsEntering(
    	self: DialogObject
    ): boolean
    	return self._state == "Entering"
    end
    
    function Dialog.IsVisible(
    	self: DialogObject
    ): boolean
    	return self._state == "Visible"
    end
    
    function Dialog.IsDismissing(
    	self: DialogObject
    ): boolean
    	return self._state == "Dismissing"
    end
    
    function Dialog.IsDestroyed(
    	self: DialogObject
    ): boolean
    	return self._destroyed
    end
    
    function Dialog.GetCloseReason(
    	self: DialogObject
    ): CloseReason?
    	return self._closeReason
    end
    
    -- Protected callback invocation
    
    local function InvokeProtected(
    	Name: string,
    	Callback: (...any) -> (),
    	...: any
    )
    	local Success, Error = pcall(Callback, ...)
    
    	if not Success then
    		warn(
    			"[AstralFlow] Dialog "
    				.. Name
    				.. " failed: "
    				.. tostring(Error)
    		)
    	end
    end
    
    -- Validation (Stage 9.5.5). Built-ins run first; stale validator
    -- completions cannot overwrite newer values or destroyed dialogs.
    function Dialog.IsValid(self: DialogObject): boolean
    	return self:_canUpdate() and self._valid and not self._validating
    end
    
    function Dialog.GetValidationError(self: DialogObject): string?
    	return self._validationError
    end
    
    function Dialog._validateCurrent(self: DialogObject): boolean
    	if not self:_canUpdate() or (self.Style ~= "Input" and self.Style ~= "Options") then
    		return false
    	end
    	self._validationVersion += 1
    	local Version = self._validationVersion
    	local Config = self._config
    	local Value = CloneValue(self._value)
    	local Message: string? = nil
    
    	if Config.Style == "Input" then
    		if type(Value) ~= "string" then
    			Message = "Please enter a valid value."
    		elseif Config.Required and Value:match("%S") == nil then
    			Message = "This field is required."
    		elseif Config.MaxLength and #Value > Config.MaxLength then
    			Message = "Input exceeds the maximum length."
    		end
    	elseif Config.Required and (Value == nil or (type(Value) == "table" and #Value == 0)) then
    		Message = "Please select at least one option."
    	end
    
    	local Validator = Config.Validate
    	if Message == nil and Validator then
    		self._validating = true
    		self._valid = false
    		self._validationError = nil
    		self:_refreshVisuals()
    		if not self:_canUpdate() or Version ~= self._validationVersion then return false end
    		local Success, Accepted, Detail = pcall(Validator, Value)
    		if not self:_canUpdate() or Version ~= self._validationVersion then return false end
    		if not Success then
    			warn("[AstralFlow] Dialog Validate failed: " .. tostring(Accepted))
    			Message = "Validation failed."
    		elseif type(Accepted) ~= "boolean" or (Detail ~= nil and type(Detail) ~= "string") then
    			warn("[AstralFlow] Dialog Validate returned an invalid result")
    			Message = "Validation failed."
    		elseif not Accepted then
    			Message = if type(Detail) == "string" and Detail:match("%S") then Detail else "Invalid value."
    		end
    	end
    
    	if not self:_canUpdate() or Version ~= self._validationVersion then return false end
    	self._validating = false
    	self._validationError = Message
    	self._valid = Message == nil
    	self:_refreshVisuals()
    	return self:IsValid()
    end
    
    -- Value management (Stage 9.5.2)
    function Dialog.GetValue(self: DialogObject): DialogValue?
    	return CloneValue(self._value)
    end
    
    function Dialog.SetValue(self: DialogObject, Value: DialogValue?): boolean
    	if not self:_canUpdate() or (self.Style ~= "Input" and self.Style ~= "Options") then
    		return false
    	end
    
    	local Next = NormalizeValue(self._config, Value)
    	if ValuesEqual(self._value, Next) then
    		return true
    	end
    
    	self._value = Next
    	local ExpectedVersion = self._validationVersion + 1
    	self:_validateCurrent()
    	-- A yielding or reentrant validator may have been superseded.
    	if self._validationVersion ~= ExpectedVersion then return true end
    	local Callback = self._config.OnChanged
    	if Callback and self:_canUpdate() then
    		InvokeProtected("OnChanged", Callback, CloneValue(Next))
    	end
    	return true
    end
    
    function Dialog.ResetValue(self: DialogObject): boolean
    	return self:SetValue(self._config.Default)
    end
    
    function Dialog.ClearValue(self: DialogObject): boolean
    	if self.Style == "Input" then
    		return self:SetValue("")
    	elseif self.Style == "Options" and self._config.Multi then
    		return self:SetValue({})
    	end
    	return self:SetValue(nil)
    end
    
    -- Input interaction (Stage 9.5.3). MaxLength retains the byte limit
    -- established in configuration, but never splits a UTF-8 character.
    local function LimitInput(Text: string, MaxLength: number?): string
    	if not MaxLength or #Text <= MaxLength then return Text end
    	local Last = MaxLength
    	while Last > 0 do
    		local Candidate = string.sub(Text, 1, Last)
    		if utf8.len(Candidate) ~= nil then return Candidate end
    		Last -= 1
    	end
    	return ""
    end
    
    function Dialog._syncInputText(self: DialogObject): boolean
    	local Visuals = self._visuals
    	local Field = if Visuals then Visuals.Input else nil
    	if not Field or self._state ~= "Visible" or TopDialog() ~= self then
    		return false
    	end
    	local Text = LimitInput(Field.Text, self._config.MaxLength)
    	if Field.Text ~= Text then Field.Text = Text end
    	return self:SetValue(Text)
    end
    
    -- A row click changes only the selection; confirmation is explicit.
    function Dialog._activateOption(self: DialogObject, Index: number): boolean
    	if self.Style ~= "Options" or self._state ~= "Visible"
    		or self._busy or not self._visuals or TopDialog() ~= self then
    		return false
    	end
    	local Option = self._config.Options[Index]
    	if not Option then return false end
    	if not self._config.Multi then
    		return self:SetValue(Option)
    	end
    	local Value = self:GetValue()
    	if type(Value) ~= "table" then return false end
    	local Selected = table.find(Value, Option)
    	if Selected then
    		table.remove(Value, Selected)
    	else
    		table.insert(Value, Option)
    	end
    	return self:SetValue(Value)
    end
    
    function Dialog.Submit(self: DialogObject): boolean
    	if (self.Style ~= "Input" and self.Style ~= "Options")
    		or self._state ~= "Visible" or self._busy or self._validating then
    		return false
    	end
    	if self._visuals then
    		if TopDialog() ~= self then return false end
    		if self.Style == "Input" then
    			-- Synchronize even if the property signal has not run yet.
    			self._busy = true
    			self:_syncInputText()
    			self._busy = false
    			if self._state ~= "Visible" or TopDialog() ~= self then return false end
    		end
    	end
    	local ExpectedVersion = self._validationVersion + 1
    	local Valid = self:_validateCurrent()
    	if not Valid or self._validationVersion ~= ExpectedVersion or self._state ~= "Visible" then
    		return false
    	end
    	if self._visuals and TopDialog() ~= self then return false end
    	return self:_requestClose("Button", self._config.Callback, CloneValue(self._value))
    end
    
    function Dialog._releaseInputFocus(self: DialogObject)
    	local Visuals = self._visuals
    	local Field = if Visuals then Visuals.Input else nil
    	if Visuals then
    		if Visuals.InputAction then Visuals.InputAction.Active = false end
    		for _, Row in ipairs(Visuals.OptionRows) do
    			Row.Active = false
    			Row.Selectable = false
    		end
    	end
    	if Field then
    		Field.TextEditable = false
    		if Field:IsFocused() then Field:ReleaseFocus() end
    	end
    end
    
    -- Modal interaction and animation (Stage 9.4.4)
    
    function Dialog._stopAnimation(self: DialogObject)
    	self._animationGeneration += 1
    	local Connection = self._animationConnection
    	self._animationConnection = nil
    	if Connection then Connection:Disconnect() end
    	for _, Tween in ipairs(self._tweens) do
    		Tween:Cancel()
    		Tween:Destroy()
    	end
    	table.clear(self._tweens)
    end
    
    function Dialog._animate(self: DialogObject, Closing: boolean)
    	self:_stopAnimation()
    	local Visuals = self._visuals
    	if not Visuals then return end
    
    	local Info = TweenInfo.new(
    		if Closing then 0.14 else 0.18,
    		Enum.EasingStyle.Quad,
    		if Closing then Enum.EasingDirection.In else Enum.EasingDirection.Out
    	)
    	local Motion = TweenService:Create(Visuals.Offset, Info, {
    		Value = if Closing then 12 else 0,
    	})
    	local Shade = TweenService:Create(Visuals.Backdrop, Info, {
    		BackgroundTransparency = if Closing then 1 else 0.45,
    	})
    	self._tweens = {Motion, Shade}
    	local Generation = self._animationGeneration
    	self._animationConnection = Motion.Completed:Connect(function(State)
    		if State ~= Enum.PlaybackState.Completed or self._destroyed
    			or Generation ~= self._animationGeneration then
    			return
    		end
    		self:_stopAnimation()
    		-- The two tweens can complete in either order.
    		Visuals.Offset.Value = if Closing then 12 else 0
    		Visuals.Backdrop.BackgroundTransparency = if Closing then 1 else 0.45
    		if Closing and self._state == "Dismissing" then
    			self:_dispose(self._closeReason or "Programmatic", true)
    		elseif not Closing and self._state == "Entering" then
    			self._state = "Visible"
    			if Visuals.Input then Visuals.Input.TextEditable = true end
    		end
    	end)
    	Shade:Play()
    	Motion:Play()
    end
    
    function Dialog._requestClose(
    	self: DialogObject,
    	Reason: CloseReason,
    	Callback: ResultCallback?,
    	...: any
    ): boolean
    	if self._destroyed or self._state == "Dismissing" then
    		return false
    	end
    	self._state = "Dismissing"
    	self._validationVersion += 1
    	self._validating = false
    	self._closeReason = Reason
    	self:_stopAnimation()
    	self:_releaseInputFocus()
    	if self._destroyed then return true end
    
    	if Callback then
    		InvokeProtected("Callback", Callback, ...)
    	end
    	-- Callbacks may destroy the object or yield while its owner is removed.
    	if self._destroyed then return true end
    
    	if self._visuals then
    		self:_animate(true)
    	else
    		self:_dispose(Reason, true)
    	end
    	return true
    end
    
    function Dialog._activateAction(self: DialogObject, Index: number): boolean
    	if self._state ~= "Visible" or self._busy or not self._visuals or TopDialog() ~= self then
    		return false
    	end
    	local Config = self._config
    	if Config.Style == "Info" then
    		if Index ~= 1 then return false end
    		return self:_requestClose("Button", Config.Callback)
    	elseif Config.Style == "Confirm" then
    		if Index ~= 1 and Index ~= 2 then return false end
    		return self:_requestClose("Button", Config.Callback, Index == 2)
    	elseif Config.Style == "Input" or Config.Style == "Options" then
    		if Index == 1 then return self:_requestClose("Button", nil) end
    		if Index == 2 then return self:Submit() end
    		return false
    	elseif Config.Style == "Custom" then
    		local Button = Config.Buttons[Index]
    		if not Button or Button.Disabled then return false end
    		if Button.CloseOnClick then
    			return self:_requestClose("Button", Button.Callback)
    		end
    		self._busy = true
    		if Button.Callback then
    			InvokeProtected("Button Callback", Button.Callback)
    		end
    		self._busy = false
    		return true
    	else
    		return false
    	end
    end
    
    function Dialog._handleEscape(self: DialogObject): boolean
    	if TopDialog() ~= self then return false end
    	return self:_requestDismiss("Escape")
    end
    
    function Dialog._requestDismiss(self: DialogObject, Reason: CloseReason): boolean
    	if self._state ~= "Visible" or self._busy or (self._visuals and TopDialog() ~= self) then return false end
    	if Reason == "CloseButton" and not self._config.ShowCloseButton then return false end
    	if Reason == "Backdrop" and not self._config.CloseOnBackdrop then return false end
    	if Reason == "Escape" and not self._config.CloseOnEscape then return false end
    	return self:_requestClose(Reason, nil)
    end
    
    
    -- Lifecycle disposal
    
    function Dialog._dispose(
    	self: DialogObject,
    	Reason: CloseReason,
    	DestroyRoot: boolean
    )
    	if self._destroyed then
    		return
    	end
    
    	self._destroyed = true
    	self._busy = false
    	self._state = "Destroyed"
    	self._validationVersion += 1
    	self._validating = false
    	self._closeReason = Reason
    	self:_stopAnimation()
    
    	for _, Connection in ipairs(self._connections) do
    		Connection:Disconnect()
    	end
    
    	table.clear(self._connections)
    	if DestroyRoot then self:_releaseInputFocus() end
    
    	local Previous = self._previousSelection
    	self._previousSelection = nil
    	local Index = table.find(MountedDialogs, self)
    	local WasTop = Index ~= nil and Index == #MountedDialogs
    	if Index then
    		local Next = MountedDialogs[Index + 1]
    		if Next then
    			local NextPrevious = Next._previousSelection
    			local Root = self.Root
    			if not NextPrevious or (Root and NextPrevious:IsDescendantOf(Root)) then
    				Next._previousSelection = Previous
    			end
    		end
    		table.remove(MountedDialogs, Index)
    		RestackDialogs()
    	end
    	local OwnerScreen = self._ownerScreen
    	if OwnerScreen and Owners[OwnerScreen] == self then
    		Owners[OwnerScreen] = nil
    	end
    	local Root = self.Root
    	local Layer = self._layer
    	local Overlay = self._overlayScreen
    	self.Root = nil
    	self._layer = nil
    	self._overlayScreen = nil
    	self._ownerScreen = nil
    	self._visuals = nil
    
    	if DestroyRoot and Root then
    		Root:Destroy()
    	end
    	if Layer then
    		Layer:Destroy()
    	end
    	if Overlay then
    		Overlay:Destroy()
    	end
    
    	local OnDestroyed = self._onDestroyed
    	local OnClose = self._config.OnClose
    
    	-- Release callbacks before invoking them.
    
    	self._onDestroyed = nil
    	self._config.OnClose = nil
    	self._config.Callback = nil
    	self._config.Validate = nil
    	self._config.OnChanged = nil
    
    	for _, Button in ipairs(self._config.Buttons) do
    		Button.Callback = nil
    	end
    
    	-- Internal ownership cleanup runs first.
    
    	if OnDestroyed then
    		InvokeProtected("OnDestroyed", OnDestroyed)
    	end
    
    	-- Restore focus only when the topmost modal is removed, and never
    	-- restore a selection outside a still-active modal.
    	local Top = TopDialog()
    	if WasTop and Previous and Previous.Parent and Previous:IsDescendantOf(game)
    		and (not Top or (Top.Root and Previous:IsDescendantOf(Top.Root))) then
    		pcall(function() GuiService.SelectedObject = Previous end)
    	end
    
    	-- User callback runs after internal cleanup.
    
    	if OnClose then
    		InvokeProtected("OnClose", OnClose, Reason)
    	end
    end
    
    function Dialog.Dismiss(
    	self: DialogObject
    ): boolean
    	if self._destroyed or self:IsDismissing() then
    		return false
    	end
    
    	return self:_requestClose("Programmatic", nil)
    end
    
    function Dialog.Destroy(
    	self: DialogObject
    )
    	self:_dispose("Destroyed", true)
    end
    
    return Dialog
end

-- Module: Overlays/Notification
__modules["Overlays/Notification"] = function()
    
    -- AstralFlow UI | Overlays/Notification.lua
    -- Individual notification configuration and visuals.
    
    local Theme = __require("Core/Theme")
    local Icons = __require("Utilities/Icons")
    local UI = __require("Utilities/Instance")
    local Animation = __require("Utilities/Tween")
    
    local Notification = {}
    Notification.__index = Notification
    
    -- Configuration types
    
    export type NotificationType =
        "Info"
        | "Success"
        | "Warning"
        | "Error"
    
    export type NotificationState =
        "Queued"
        | "Entering"
        | "Visible"
        | "Dismissing"
        | "Destroyed"
    
    export type Config = {
        Title: string?,
        Description: string?,
        Type: NotificationType?,
        Duration: number?,
        Icon: string?,
    }
    
    export type ResolvedConfig = {
        Title: string,
        Description: string,
        Type: NotificationType,
        Duration: number,
        Icon: string,
    }
    
    -- Visual references
    
    type Visuals = {
        Root: Frame,
        Card: CanvasGroup,
        Stroke: UIStroke,
        Body: Frame,
        IconBackground: Frame,
        Icon: ImageLabel,
        TextContent: Frame,
        Title: TextLabel,
        Description: TextLabel,
        CloseButton: TextButton,
        ProgressTrack: Frame,
        ProgressFill: Frame,
    }
    
    -- Defaults
    
    local DEFAULT_TITLE = "Notification"
    local DEFAULT_DESCRIPTION = ""
    local DEFAULT_TYPE: NotificationType = "Info"
    local DEFAULT_DURATION = 5
    
    local ZINDEX = 51
    local ICON_SIZE = 36
    local CORNER_RADIUS = 9
    local ENTER_DURATION = 0.30
    local EXIT_DURATION = 0.20
    
    local VISIBLE_POSITION = UDim2.fromOffset(0, 0)
    local HIDDEN_POSITION = UDim2.new(1, 24, 0, 0)
    
    local ENTER_TWEEN = TweenInfo.new(
        ENTER_DURATION,
        Enum.EasingStyle.Quart,
        Enum.EasingDirection.Out
    )
    
    local EXIT_TWEEN = TweenInfo.new(
        EXIT_DURATION,
        Enum.EasingStyle.Quad,
        Enum.EasingDirection.In
    )
    
    local DEFAULT_ICONS: {
        [NotificationType]: string
    } = table.freeze({
        Info = "info",
        Success = "check-circle",
        Warning = "alert-triangle",
        Error = "x-circle",
    })
    
    local COLOR_TOKENS: {
        [NotificationType]: string
    } = table.freeze({
        Info = "Accent",
        Success = "Success",
        Warning = "Warning",
        Error = "Error",
    })
    
    -- Object type
    
    export type NotificationObject = typeof(
        setmetatable(
            {} :: {
                Title: string,
                Description: string,
                Type: NotificationType,
                Duration: number,
                Icon: string,
    
                Root: Frame?,
    
                _visuals: Visuals?,
                _palette: Theme.Palette,
                _destroyed: boolean,
                _onDestroyed: (() -> ())?,
                _hasCustomIcon: boolean,
                _state: NotificationState,
                _animationVersion: number,
                _animationTask: thread?,
                _timerVersion: number,
                _timerTask: thread?,
                _timerStartedAt: number?,
                _timerDeadline: number?,
                _remainingTime: number,
                _connections: { RBXScriptConnection },
            },
            Notification
        )
    )
    
    -- Validation helpers
    
    local function IsFinite(Value: number): boolean
        return Value == Value
            and Value ~= math.huge
            and Value ~= -math.huge
    end
    
    local function IsValidType(Value: any): boolean
        return Value == "Info"
            or Value == "Success"
            or Value == "Warning"
            or Value == "Error"
    end
    
    local function ValidateTitle(Value: any)
        assert(
            type(Value) == "string"
                and #Value > 0,
            "[AstralFlow] Notification Title must be a non-empty string"
        )
    end
    
    local function ValidateDescription(Value: any)
        assert(
            type(Value) == "string",
            "[AstralFlow] Notification Description must be a string"
        )
    end
    
    local function ValidateType(Value: any)
        assert(
            IsValidType(Value),
            "[AstralFlow] Invalid notification Type"
        )
    end
    
    local function ValidateDuration(Value: any)
        assert(
            type(Value) == "number"
                and IsFinite(Value)
                and Value >= 0,
            "[AstralFlow] Notification Duration must be a finite non-negative number"
        )
    end
    
    local function ValidateIcon(Value: any)
        assert(
            Value == nil
                or type(Value) == "string",
            "[AstralFlow] Notification Icon must be a string"
        )
    end
    
    -- Configuration resolution
    
    function Notification.ResolveConfig(
        Settings: Config?
    ): ResolvedConfig
    
        assert(
            Settings == nil or type(Settings) == "table",
            "[AstralFlow] Notification config must be a table"
        )
    
        local Options: Config = Settings or {}
    
        if Options.Title ~= nil then
            ValidateTitle(Options.Title)
        end
    
        if Options.Description ~= nil then
            ValidateDescription(Options.Description)
        end
    
        if Options.Type ~= nil then
            ValidateType(Options.Type)
        end
    
        if Options.Duration ~= nil then
            ValidateDuration(Options.Duration)
        end
    
        ValidateIcon(Options.Icon)
    
        local Kind: NotificationType =
            Options.Type or DEFAULT_TYPE
    
        return {
            Title = Options.Title or DEFAULT_TITLE,
    
            Description =
                Options.Description or DEFAULT_DESCRIPTION,
    
            Type = Kind,
    
            Duration =
                if Options.Duration ~= nil
                    then Options.Duration
                    else DEFAULT_DURATION,
    
            Icon = Options.Icon or DEFAULT_ICONS[Kind],
        }
    end
    
    -- Visual construction
    
    function Notification._buildVisuals(
        self: NotificationObject,
        Parent: Frame
    )
        local Palette = self._palette
        local Color = self:GetColor()
    
    -- Stationary layout root
    
        local Root = UI.Create("Frame", {
            Name = "Notification",
    
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
    
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
    
            Active = false,
            ClipsDescendants = false,
    
            ZIndex = ZINDEX,
        }) :: Frame
    
        -- Register the root immediately so partial
        -- construction can be cleaned up safely.
    
        self.Root = Root
    
        -- Animated notification card
    
        local Card = UI.Create("CanvasGroup", {
            Name = "Card",
    
            Position = VISIBLE_POSITION,
    
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
    
            BackgroundColor3 = Palette.Surface,
            BorderSizePixel = 0,
    
            GroupTransparency = 1,
    
            Active = false,
            ZIndex = ZINDEX,
        }, Root) :: CanvasGroup
    
        UI.Corner(Card, CORNER_RADIUS)
    
        local Stroke = UI.Stroke(
            Card,
            Palette.Border,
            1,
            0.15
        )
    
        UI.List(Card, {
            Padding = UDim.new(0, 0),
    
            HorizontalAlignment =
                Enum.HorizontalAlignment.Center,
        })
    
        -- Body
    
        local Body = UI.Create("Frame", {
            Name = "Body",
    
            LayoutOrder = 1,
    
            Size = UDim2.new(1, 0, 0, 60),
            AutomaticSize = Enum.AutomaticSize.Y,
    
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
    
            Active = false,
            ZIndex = ZINDEX + 1,
        }, Card) :: Frame
    
        UI.Padding(Body, 12, 12, 12, 12)
    
        -- Icon background
    
        local IconBackground = UI.Create("Frame", {
            Name = "IconBackground",
    
            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.fromOffset(
                ICON_SIZE,
                ICON_SIZE
            ),
    
            BackgroundColor3 =
                Palette.Surface:Lerp(Color, 0.14),
    
            BorderSizePixel = 0,
    
            Active = false,
            ZIndex = ZINDEX + 2,
        }, Body) :: Frame
    
        UI.Corner(IconBackground, 7)
    
        local Icon = UI.Create("ImageLabel", {
            Name = "Icon",
    
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(20, 20),
    
            BackgroundTransparency = 1,
    
            ImageColor3 = Color,
            ScaleType = Enum.ScaleType.Fit,
    
            Active = false,
            ZIndex = ZINDEX + 3,
        }, IconBackground) :: ImageLabel
    
        -- Text content
    
        local TextContent = UI.Create("Frame", {
            Name = "TextContent",
    
            Position = UDim2.fromOffset(46, 0),
            Size = UDim2.new(1, -74, 0, 0),
    
            AutomaticSize = Enum.AutomaticSize.Y,
    
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
    
            Active = false,
            ZIndex = ZINDEX + 2,
        }, Body) :: Frame
    
        UI.List(TextContent, {
            Padding = UDim.new(0, 4),
        })
    
        local Title = UI.Create("TextLabel", {
            Name = "Title",
    
            LayoutOrder = 1,
    
            Size = UDim2.new(1, 0, 0, 18),
    
            BackgroundTransparency = 1,
    
            Text = self.Title,
            TextColor3 = Palette.Text,
            TextSize = 14,
    
            Font = Enum.Font.GothamMedium,
    
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
    
            RichText = false,
    
            Active = false,
            ZIndex = ZINDEX + 3,
        }, TextContent) :: TextLabel
    
        local Description = UI.Create("TextLabel", {
            Name = "Description",
    
            LayoutOrder = 2,
    
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
    
            BackgroundTransparency = 1,
    
            Text = self.Description,
            TextColor3 = Palette.Muted,
            TextSize = 12,
    
            Font = Enum.Font.Gotham,
    
            TextWrapped = true,
            RichText = false,
    
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
    
            Visible = self.Description ~= "",
    
            Active = false,
            ZIndex = ZINDEX + 3,
        }, TextContent) :: TextLabel
    
        -- Close button
    
        local CloseButton = UI.Create("TextButton", {
            Name = "CloseButton",
    
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.fromScale(1, 0),
            Size = UDim2.fromOffset(22, 22),
    
            BackgroundColor3 = Palette.Hover,
            BackgroundTransparency = 1,
    
            BorderSizePixel = 0,
    
            Text = "×",
            TextColor3 = Palette.Muted,
            TextSize = 19,
    
            Font = Enum.Font.GothamMedium,
    
            AutoButtonColor = false,
            ZIndex = ZINDEX + 4,
        }, Body) :: TextButton
    
        UI.Corner(CloseButton, 5)
    
        -- Progress indicator
    
        local ProgressTrack = UI.Create("Frame", {
            Name = "ProgressTrack",
    
            LayoutOrder = 2,
    
            Size = UDim2.new(1, -8, 0, 4),
    
            BackgroundColor3 = Palette.Input,
            BorderSizePixel = 0,
    
            Visible = not self:IsPersistent(),
    
            Active = false,
            ClipsDescendants = true,
            ZIndex = ZINDEX + 1,
        }, Card) :: Frame
    
        UI.Corner(ProgressTrack, 2)
    
        local ProgressFill = UI.Create("Frame", {
            Name = "ProgressFill",
    
            Size = UDim2.fromScale(1, 1),
    
            BackgroundColor3 = Color,
            BorderSizePixel = 0,
    
            Active = false,
            ZIndex = ZINDEX + 2,
        }, ProgressTrack) :: Frame
    
        UI.Corner(ProgressFill, 2)
    
        -- Store references
    
        self._visuals = {
            Root = Root,
            Card = Card,
            Stroke = Stroke,
            Body = Body,
            IconBackground = IconBackground,
            Icon = Icon,
            TextContent = TextContent,
            Title = Title,
            Description = Description,
            CloseButton = CloseButton,
            ProgressTrack = ProgressTrack,
            ProgressFill = ProgressFill,
        }
    
        self:_updateVisuals()
    
        -- Close button interaction
    
        table.insert(
            self._connections,
            CloseButton.MouseEnter:Connect(function()
                if self._destroyed then return end
    
                CloseButton.BackgroundTransparency = 0
                CloseButton.TextColor3 = self._palette.Text
            end)
        )
    
        table.insert(
            self._connections,
            CloseButton.MouseLeave:Connect(function()
                if self._destroyed then return end
    
                CloseButton.BackgroundTransparency = 1
                CloseButton.TextColor3 = self._palette.Muted
            end)
        )
    
        table.insert(
            self._connections,
            CloseButton.Activated:Connect(function()
                self:Dismiss()
            end)
        )
    
        -- External destruction handling
    
        table.insert(
            self._connections,
            Root.Destroying:Connect(function()
                self:_dispose(false)
            end)
        )
    
        -- Parent after construction is complete.
    
        Root.Parent = Parent
    
        -- Parenting may trigger external instance events.
        -- Do not start an entrance for a destroyed object.
    
        if self._destroyed then
            return
        end
    
        self:_playEntrance()
    end
    
    -- Visual updates
    
    function Notification._updateVisuals(
        self: NotificationObject
    )
        if self._destroyed then
            return
        end
    
        local Visual = self._visuals
    
        if not Visual then
            return
        end
    
        local Palette = self._palette
        local Color = self:GetColor()
        local IconData = self:GetIconData()
    
        -- Theme colors
    
        Visual.Card.BackgroundColor3 = Palette.Surface
        Visual.Stroke.Color = Palette.Border
    
        Visual.IconBackground.BackgroundColor3 =
            Palette.Surface:Lerp(Color, 0.14)
    
        Visual.Icon.ImageColor3 = Color
    
        Visual.Title.TextColor3 = Palette.Text
        Visual.Description.TextColor3 = Palette.Muted
    
        Visual.CloseButton.BackgroundColor3 =
            Palette.Hover
    
        Visual.CloseButton.TextColor3 =
            if Visual.CloseButton.BackgroundTransparency == 0
                then Palette.Text
                else Palette.Muted
    
        Visual.ProgressTrack.BackgroundColor3 =
            Palette.Input
    
        Visual.ProgressFill.BackgroundColor3 = Color
    
        -- Text
    
        Visual.Title.Text = self.Title
        Visual.Description.Text = self.Description
    
        Visual.Description.Visible =
            self.Description ~= ""
    
        -- Icon
    
        Visual.Icon.Image =
            if IconData then IconData.Image else ""
    
        Visual.Icon.ImageRectSize =
            if IconData
                then IconData.ImageRectSize
                else Vector2.zero
    
        Visual.Icon.ImageRectOffset =
            if IconData
                then IconData.ImageRectOffset
                else Vector2.zero
    
        Visual.IconBackground.Visible =
            IconData ~= nil
    
        -- Layout
    
        local Offset =
            if IconData then 46 else 0
    
        Visual.TextContent.Position =
            UDim2.fromOffset(Offset, 0)
    
        Visual.TextContent.Size =
            UDim2.new(1, -(Offset + 28), 0, 0)
    
        Visual.ProgressTrack.Visible =
            not self:IsPersistent()
    end
    
    -- Constructor
    
    function Notification.new(
        Settings: Config?,
        Palette: Theme.Palette,
        Parent: Frame?
    ): NotificationObject
    
        local Resolved = Notification.ResolveConfig(Settings)
    
        assert(
            type(Palette) == "table",
            "[AstralFlow] Invalid notification palette"
        )
    
        assert(
            Parent == nil
                or (
                    typeof(Parent) == "Instance"
                    and Parent:IsA("Frame")
                ),
            "[AstralFlow] Notification parent must be a Frame"
        )
    
        local self: NotificationObject = setmetatable({
            Title = Resolved.Title,
            Description = Resolved.Description,
            Type = Resolved.Type,
            Duration = Resolved.Duration,
            Icon = Resolved.Icon,
    
            Root = nil :: Frame?,
    
            _visuals = nil :: Visuals?,
            _palette = table.clone(Palette),
            _destroyed = false,
            _onDestroyed = nil :: (() -> ())?,
            _hasCustomIcon = Settings ~= nil and Settings.Icon ~= nil,
            _state = "Visible" :: NotificationState,
            _animationVersion = 0,
            _animationTask = nil :: thread?,
            _timerVersion = 0,
            _timerTask = nil :: thread?,
            _timerStartedAt = nil :: number?,
            _timerDeadline = nil :: number?,
            _remainingTime = Resolved.Duration,
            _connections = {} :: { RBXScriptConnection },
        }, Notification)
    
        if Parent then
            self:_buildVisuals(Parent)
        end
    
        return self
    end
    
    -- Deferred notification construction
    
    function Notification._newQueued(
        Settings: Config?,
        Palette: Theme.Palette
    ): NotificationObject
    
        local self = Notification.new(
            Settings,
            Palette,
            nil
        )
    
        self._state = "Queued"
    
        return self
    end
    
    function Notification._activate(
        self: NotificationObject,
        Parent: Frame
    ): boolean
    
        if self._destroyed
            or self._state ~= "Queued"
            or self.Root ~= nil
            or self._visuals ~= nil
        then
            return false
        end
    
        assert(
            typeof(Parent) == "Instance"
                and Parent:IsA("Frame"),
            "[AstralFlow] Notification parent must be a Frame"
        )
    
        self:_buildVisuals(Parent)
    
        return not self._destroyed
    end
    
    -- Configuration getters
    
    function Notification.GetTitle(
        self: NotificationObject
    ): string
        return self.Title
    end
    
    function Notification.GetDescription(
        self: NotificationObject
    ): string
        return self.Description
    end
    
    function Notification.GetType(
        self: NotificationObject
    ): NotificationType
        return self.Type
    end
    
    function Notification.GetDuration(
        self: NotificationObject
    ): number
        return self.Duration
    end
    
    function Notification.GetIcon(
        self: NotificationObject
    ): string
        return self.Icon
    end
    
    function Notification.GetConfig(
        self: NotificationObject
    ): ResolvedConfig
    
        return {
            Title = self.Title,
            Description = self.Description,
            Type = self.Type,
            Duration = self.Duration,
            Icon = self.Icon,
        }
    end
    
    -- Configuration setters
    
    function Notification._canUpdate(
        self: NotificationObject
    ): boolean
    
        return not self._destroyed
            and (
                self._state == "Queued"
                or self._state == "Entering"
                or self._state == "Visible"
            )
    end
    
    function Notification.SetTitle(
        self: NotificationObject,
        Title: string
    ): boolean
    
        if not self:_canUpdate() then
            return false
        end
    
        ValidateTitle(Title)
    
        self.Title = Title
    
        self:_updateVisuals()
    
        return true
    end
    
    function Notification.SetDescription(
        self: NotificationObject,
        Description: string
    ): boolean
    
        if not self:_canUpdate() then
            return false
        end
    
        ValidateDescription(Description)
    
        self.Description = Description
    
        self:_updateVisuals()
    
        return true
    end
    
    function Notification.SetType(
        self: NotificationObject,
        Kind: NotificationType
    ): boolean
    
        if not self:_canUpdate() then
            return false
        end
    
        ValidateType(Kind)
    
        self.Type = Kind
    
        -- Only replace automatically assigned icons.
    
        if not self._hasCustomIcon then
            self.Icon = DEFAULT_ICONS[Kind]
        end
    
        self:_updateVisuals()
    
        return true
    end
    
    function Notification.SetIcon(
        self: NotificationObject,
        Icon: string?
    ): boolean
    
        if not self:_canUpdate() then
            return false
        end
    
        ValidateIcon(Icon)
    
        self._hasCustomIcon = Icon ~= nil
    
        self.Icon =
            if Icon ~= nil
                then Icon
                else DEFAULT_ICONS[self.Type]
    
        self:_updateVisuals()
    
        return true
    end
    
    function Notification._restartTimer(
        self: NotificationObject
    )
        self._remainingTime = self.Duration
    
        local Visual = self._visuals
    
        if Visual then
            Visual.ProgressFill.Size =
                UDim2.fromScale(1, 1)
    
            Visual.ProgressTrack.Visible =
                not self:IsPersistent()
        end
    
        if self._state == "Visible" and Visual then
            self:_startTimer()
        end
    end
    
    
    function Notification.SetDuration(
        self: NotificationObject,
        Duration: number
    ): boolean
    
        if not self:_canUpdate() then
            return false
        end
    
        ValidateDuration(Duration)
    
        -- Cancel the previous countdown before
        -- changing the configured duration.
    
        self:_cancelTimer()
    
        self.Duration = Duration
    
        self:_restartTimer()
    
        return true
    end
    
    
    function Notification.ResetTimer(
        self: NotificationObject
    ): boolean
    
        if not self:_canUpdate() then
            return false
        end
    
        self:_cancelTimer()
        self:_restartTimer()
    
        return true
    end
    
    -- Semantic appearance
    
    function Notification.GetColor(
        self: NotificationObject
    ): Color3
    
        return self._palette[
            COLOR_TOKENS[self.Type]
        ]
    end
    
    function Notification.GetIconData(
        self: NotificationObject
    ): Icons.IconData?
    
        return Icons.Get(self.Icon)
    end
    
    function Notification.IsPersistent(
        self: NotificationObject
    ): boolean
    
        return self.Duration == 0
    end
    
    -- Theme management
    
    function Notification.GetPalette(
        self: NotificationObject
    ): Theme.Palette
    
        return table.clone(self._palette)
    end
    
    function Notification._applyTheme(
        self: NotificationObject,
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
    
        self:_updateVisuals()
    end
    
    
    -- Timer management
    
    function Notification.IsTimerRunning(
        self: NotificationObject
    ): boolean
    
        return not self._destroyed
            and self._timerDeadline ~= nil
    end
    
    function Notification.GetRemainingTime(
        self: NotificationObject
    ): number
    
        if self._destroyed then
            return 0
        end
    
        if self:IsPersistent() then
            return math.huge
        end
    
        local Deadline = self._timerDeadline
    
        if Deadline then
            return math.max(
                0,
                Deadline - os.clock()
            )
        end
    
        return self._remainingTime
    end
    
    function Notification.GetProgress(
        self: NotificationObject
    ): number
    
        if self._destroyed then
            return 0
        end
    
        if self:IsPersistent() then
            return 1
        end
    
        return math.clamp(
            self:GetRemainingTime() / self.Duration,
            0,
            1
        )
    end
    
    function Notification._cancelTimer(
        self: NotificationObject
    )
        -- Invalidate previous expiration callbacks.
    
        self._timerVersion += 1
    
        -- Preserve the remaining countdown time.
    
        local Deadline = self._timerDeadline
    
        if Deadline then
            self._remainingTime = math.max(
                0,
                Deadline - os.clock()
            )
        end
    
        self._timerStartedAt = nil
        self._timerDeadline = nil
    
        -- Cancel the scheduled expiration.
    
        local Pending = self._timerTask
    
        self._timerTask = nil
    
        if Pending and Pending ~= coroutine.running() then
            task.cancel(Pending)
        end
    
        -- Stop the progress animation.
    
        local Visual = self._visuals
    
        if Visual then
            Animation.Cancel(Visual.ProgressFill)
    
            if not self:IsPersistent() then
                Visual.ProgressFill.Size = UDim2.fromScale(
                    self:GetProgress(),
                    1
                )
            end
        end
    end
    
    function Notification._startTimer(
        self: NotificationObject
    )
        if self._destroyed
            or self._state ~= "Visible"
        then
            return
        end
    
        local Visual = self._visuals
    
        if not Visual then
            return
        end
    
        self._remainingTime = self.Duration
    
        Visual.ProgressFill.Size =
            UDim2.fromScale(1, 1)
    
        Visual.ProgressTrack.Visible =
            not self:IsPersistent()
    
        -- Persistent notifications never expire.
    
        if self:IsPersistent() then
            return
        end
    
        local Duration = self.Duration
        local StartedAt = os.clock()
    
        self._timerStartedAt = StartedAt
        self._timerDeadline = StartedAt + Duration
    
        local Version = self._timerVersion
    
        -- Animate the progress indicator.
    
        Animation.Play(
            Visual.ProgressFill,
            {
                Size = UDim2.fromScale(0, 1),
            },
            TweenInfo.new(
                Duration,
                Enum.EasingStyle.Linear,
                Enum.EasingDirection.In
            )
        )
    
        -- Schedule automatic dismissal.
    
        self._timerTask = task.delay(
            Duration,
            function()
                if self._destroyed then
                    return
                end
    
                if Version ~= self._timerVersion then
                    return
                end
    
                if self._state ~= "Visible" then
                    return
                end
    
                self._timerTask = nil
                self._timerStartedAt = nil
                self._timerDeadline = nil
                self._remainingTime = 0
    
                Animation.Cancel(
                    Visual.ProgressFill
                )
    
                Visual.ProgressFill.Size =
                    UDim2.fromScale(0, 1)
    
                self:Dismiss()
            end
        )
    end
    
    -- Animation management
    
    function Notification.GetState(
        self: NotificationObject
    ): NotificationState
    
        return self._state
    end
    
    function Notification.IsQueued(
        self: NotificationObject
    ): boolean
    
        return self._state == "Queued"
    end
    
    function Notification.IsEntering(
        self: NotificationObject
    ): boolean
    
        return self._state == "Entering"
    end
    
    function Notification.IsDismissing(
        self: NotificationObject
    ): boolean
    
        return self._state == "Dismissing"
    end
    
    function Notification._cancelAnimation(
        self: NotificationObject
    )
        -- Invalidate previous animation callbacks.
    
        self._animationVersion += 1
    
        local Pending = self._animationTask
    
        self._animationTask = nil
    
        if Pending and Pending ~= coroutine.running() then
            task.cancel(Pending)
        end
    
        local Visual = self._visuals
    
        if Visual then
            Animation.Cancel(Visual.Card)
        end
    end
    
    function Notification._scheduleAnimationEnd(
        self: NotificationObject,
        Duration: number,
        Callback: () -> ()
    )
        local Version = self._animationVersion
    
        self._animationTask = task.delay(
            Duration,
            function()
                if self._destroyed then
                    return
                end
    
                if Version ~= self._animationVersion then
                    return
                end
    
                self._animationTask = nil
    
                Callback()
            end
        )
    end
    
    -- Entrance animation
    
    function Notification._playEntrance(
        self: NotificationObject
    )
        if self._destroyed then
            return
        end
    
        local Visual = self._visuals
    
        if not Visual then
            self._state = "Visible"
            return
        end
    
        self:_cancelAnimation()
    
        self._state = "Entering"
    
        Visual.Card.Position = HIDDEN_POSITION
        Visual.Card.GroupTransparency = 1
    
        Animation.Play(
            Visual.Card,
            {
                Position = VISIBLE_POSITION,
                GroupTransparency = 0,
            },
            ENTER_TWEEN
        )
    
        self:_scheduleAnimationEnd(
            ENTER_DURATION,
            function()
                if self._state ~= "Entering" then
                    return
                end
    
                -- Ensure exact final visual properties.
    
                Animation.Cancel(Visual.Card)
    
                Visual.Card.Position = VISIBLE_POSITION
                Visual.Card.GroupTransparency = 0
    
                self._state = "Visible"
    
                self:_startTimer()
            end
        )
    end
    
    -- Animated dismissal
    
    function Notification.Dismiss(
        self: NotificationObject
    ): boolean
    
        if self._destroyed
            or self._state == "Dismissing"
        then
            return false
        end
    
        local Visual = self._visuals
    
        if not Visual then
            self:Destroy()
            return true
        end
    
        self:_cancelAnimation()
        self:_cancelTimer()
    
        self._state = "Dismissing"
    
        -- Prevent additional close button interactions.
    
        Visual.CloseButton.Interactable = false
        Visual.CloseButton.Selectable = false
    
        Animation.Play(
            Visual.Card,
            {
                Position = HIDDEN_POSITION,
                GroupTransparency = 1,
            },
            EXIT_TWEEN
        )
    
        self:_scheduleAnimationEnd(
            EXIT_DURATION,
            function()
                if self._state == "Dismissing" then
                    self:Destroy()
                end
            end
        )
    
        return true
    end
    
    -- Lifecycle management
    
    function Notification.IsDestroyed(
        self: NotificationObject
    ): boolean
    
        return self._destroyed
    end
    
    
    function Notification._dispose(
        self: NotificationObject,
        DestroyRoot: boolean
    )
        if self._destroyed then
            return
        end
    
        self._destroyed = true
        self._state = "Destroyed"
    
        self:_cancelAnimation()
        self:_cancelTimer()
    
        self._remainingTime = 0
    
        -- Disconnect all event connections.
    
        for _, Connection in self._connections do
            Connection:Disconnect()
        end
    
        table.clear(self._connections)
    
        local Root = self.Root
    
        if Root then
            Animation.Cancel(Root)
    
            for _, Descendant in Root:GetDescendants() do
                Animation.Cancel(Descendant)
            end
    
            if DestroyRoot then
                Root:Destroy()
            end
        end
    
        self._visuals = nil
    
        -- Notify the owning manager after cleanup.
    
        local Callback = self._onDestroyed
    
        self._onDestroyed = nil
    
        if Callback then
            Callback()
        end
    end
    
    
    function Notification.Destroy(
        self: NotificationObject
    )
        self:_dispose(true)
    end
    
    return Notification
end

-- Module: Overlays/Popup
__modules["Overlays/Popup"] = function()
    
    -- AstralFlow UI | Overlays/Popup.lua
    -- Stage 9.6.4: pointer gestures, popup stacking, and transitions.
    
    local Theme = __require("Core/Theme")
    local UI = __require("Utilities/Instance")
    local Icons = __require("Utilities/Icons")
    local Animation = __require("Utilities/Tween")
    local Dialog = __require("Overlays/Dialog")
    local InteractionManager = __require("Core/InteractionManager")
    
    local InputService = game:GetService("UserInputService")
    local TweenService = game:GetService("TweenService")
    
    local Popup = {}
    Popup.__index = Popup
    
    export type ButtonStyle = "Primary" | "Secondary" | "Danger"
    export type State = "Visible" | "Hidden" | "Destroyed"
    export type CloseReason = "Closed" | "Destroyed"
    
    export type ButtonConfig = {
        Name: string,
        Style: ButtonStyle?,
        Callback: (() -> ())?,
        CloseOnClick: boolean?,
        Disabled: boolean?,
        Icon: string?,
    }
    
    export type Button = {
        Name: string,
        Style: ButtonStyle,
        Callback: (() -> ())?,
        CloseOnClick: boolean,
        Disabled: boolean,
        Icon: string?,
    }
    
    export type Config = {
        Title: string?,
        Description: string?,
        Icon: string?,
        Image: string?,
        Theme: string?,
        Accent: Color3?,
        Size: Vector2?,
        MinSize: Vector2?,
        MaxSize: Vector2?,
        Position: Vector2?,
        Parent: Instance?,
        Draggable: boolean?,
        Resizable: boolean?,
        Animations: boolean?,
        Buttons: { ButtonConfig }?,
        OnClose: ((CloseReason) -> ())?,
    }
    
    type Settings = {
        Title: string,
        Description: string,
        Icon: string?,
        Image: string?,
        Theme: string,
        Accent: Color3?,
        Size: Vector2,
        MinSize: Vector2,
        MaxSize: Vector2?,
        Position: Vector2?,
        Draggable: boolean,
        Resizable: boolean,
        Animations: boolean,
        Buttons: { Button },
    }
    
    type ActionView = {
        Button: TextButton,
        Label: TextLabel,
        Icon: ImageLabel?,
    }
    
    export type GestureKind = "Drag" | "Resize"
    type Gesture = {
        Kind: GestureKind,
        Point: Vector2,
        Position: Vector2,
        Size: Vector2,
    }
    type PopupView = {
        Gui: ScreenGui,
        Parent: Instance?,
        Scale: UIScale,
        Grip: TextLabel?,
        Gesture: Gesture?,
        Closing: boolean,
        ExitTween: Tween?,
        ExitConnection: RBXScriptConnection?,
        Panel: Frame,
        Border: UIStroke,
        Header: Frame,
        DragRegion: Frame,
        Title: TextLabel,
        Icon: ImageLabel?,
        Close: TextButton,
        Body: ScrollingFrame,
        Description: TextLabel,
        Footer: ScrollingFrame,
        Actions: { ActionView },
        Connections: { RBXScriptConnection },
    }
    
    export type PopupObject = typeof(setmetatable({} :: {
        _settings: Settings,
        _palette: Theme.Palette,
        _state: State,
        _view: PopupView?,
        _actionBusy: boolean,
        _closeReason: CloseReason?,
        _onClose: ((CloseReason) -> ())?,
        _ownerCleanup: (() -> ())?,
    }, Popup))
    
    local DEFAULT_SIZE = Vector2.new(380, 260)
    local DEFAULT_MIN_SIZE = Vector2.new(240, 140)
    
    local function IsFinite(Value: number): boolean
        return Value == Value and Value > -math.huge and Value < math.huge
    end
    
    local function CheckVector(Value: any, Name: string, Positive: boolean): Vector2
        assert(typeof(Value) == "Vector2", "[AstralFlow] Popup " .. Name .. " must be a Vector2")
        assert(IsFinite(Value.X) and IsFinite(Value.Y), "[AstralFlow] Popup " .. Name .. " must be finite")
        if Positive then
            assert(Value.X > 0 and Value.Y > 0, "[AstralFlow] Popup " .. Name .. " must be positive")
        end
        return Value
    end
    
    local function CheckOptionalType(Value: any, Expected: string, Name: string)
        assert(
            Value == nil or typeof(Value) == Expected,
            "[AstralFlow] Popup " .. Name .. " must be a " .. Expected
        )
    end
    
    local function NonBlank(Value: any): boolean
        return type(Value) == "string" and string.find(Value, "%S") ~= nil
    end
    
    local function Fits(Minimum: Vector2, Maximum: Vector2): boolean
        return Minimum.X <= Maximum.X and Minimum.Y <= Maximum.Y
    end
    
    local function ResolveButtons(Raw: { ButtonConfig }?): { Button }
        local Result: { Button } = {}
        if Raw == nil then
            return Result
        end
    
        assert(type(Raw) == "table", "[AstralFlow] Popup Buttons must be an array")
        local Count = 0
        for Key in pairs(Raw) do
            assert(
                type(Key) == "number" and IsFinite(Key) and Key > 0 and Key % 1 == 0,
                "[AstralFlow] Popup Buttons must be an array"
            )
            Count += 1
        end
    
        for Index = 1, Count do
            local Input = rawget(Raw, Index)
            assert(type(Input) == "table", "[AstralFlow] Popup Buttons must contain button configs without gaps")
            assert(NonBlank(Input.Name), "[AstralFlow] Popup button Name must not be blank")
            local Style = Input.Style
            assert(
                Style == nil or Style == "Primary" or Style == "Secondary" or Style == "Danger",
                "[AstralFlow] Invalid Popup button Style"
            )
            CheckOptionalType(Input.Callback, "function", "button Callback")
            CheckOptionalType(Input.CloseOnClick, "boolean", "button CloseOnClick")
            CheckOptionalType(Input.Disabled, "boolean", "button Disabled")
            CheckOptionalType(Input.Icon, "string", "button Icon")
            Result[Index] = {
                Name = Input.Name,
                Style = Style or "Primary",
                Callback = Input.Callback,
                CloseOnClick = Input.CloseOnClick ~= false,
                Disabled = Input.Disabled == true,
                Icon = Input.Icon,
            }
        end
        return Result
    end
    
    function Popup.new(Config: Config?): PopupObject
        assert(Config == nil or type(Config) == "table", "[AstralFlow] Popup config must be a table")
        local Input: Config = Config or {}
        local Title = if Input.Title == nil then "Popup" else Input.Title
        assert(NonBlank(Title), "[AstralFlow] Popup Title must not be blank")
    
        CheckOptionalType(Input.Description, "string", "Description")
        CheckOptionalType(Input.Icon, "string", "Icon")
        CheckOptionalType(Input.Image, "string", "Image")
        CheckOptionalType(Input.Theme, "string", "Theme")
        CheckOptionalType(Input.Accent, "Color3", "Accent")
        CheckOptionalType(Input.Draggable, "boolean", "Draggable")
        CheckOptionalType(Input.Resizable, "boolean", "Resizable")
        CheckOptionalType(Input.Animations, "boolean", "Animations")
        local Parent = Input.Parent
        assert(
            Parent == nil or (typeof(Parent) == "Instance" and (Parent:IsA("PlayerGui") or Parent:IsA("CoreGui"))),
            "[AstralFlow] Popup Parent must be PlayerGui or CoreGui"
        )
        CheckOptionalType(Input.OnClose, "function", "OnClose")
    
        local Name = Input.Theme or "Dark"
        local Palette = Theme.Resolve(Name, Input.Accent)
        local MinSize = if Input.MinSize == nil then DEFAULT_MIN_SIZE else CheckVector(Input.MinSize, "MinSize", true)
        local MaxSize = if Input.MaxSize == nil then nil else CheckVector(Input.MaxSize, "MaxSize", true)
        assert(MaxSize == nil or Fits(MinSize, MaxSize), "[AstralFlow] Popup MaxSize must not be smaller than MinSize")
    
        local Size: Vector2
        if Input.Size == nil then
            local MaxX = if MaxSize then MaxSize.X else math.huge
            local MaxY = if MaxSize then MaxSize.Y else math.huge
            Size = Vector2.new(
                math.clamp(DEFAULT_SIZE.X, MinSize.X, MaxX),
                math.clamp(DEFAULT_SIZE.Y, MinSize.Y, MaxY)
            )
        else
            Size = CheckVector(Input.Size, "Size", true)
            assert(
                Fits(MinSize, Size) and (MaxSize == nil or Fits(Size, MaxSize)),
                "[AstralFlow] Popup Size must be within MinSize and MaxSize"
            )
        end
    
        local Resolved: Settings = {
            Title = Title,
            Description = Input.Description or "",
            Icon = Input.Icon,
            Image = Input.Image,
            Theme = Name,
            Accent = Input.Accent,
            Size = Size,
            MinSize = MinSize,
            MaxSize = MaxSize,
            Position = if Input.Position == nil then nil else CheckVector(Input.Position, "Position", false),
            Draggable = Input.Draggable ~= false,
            Resizable = Input.Resizable == true,
            Animations = Input.Animations ~= false,
            Buttons = ResolveButtons(Input.Buttons),
        }
    
        local Self: PopupObject = setmetatable({
            _settings = Resolved,
            _palette = Palette,
            _state = "Visible" :: State,
            _view = nil,
            _actionBusy = false,
            _closeReason = nil,
            _onClose = Input.OnClose,
            _ownerCleanup = nil,
        }, Popup)
        return Self
    end
    
    local function PutIcon(Parent: Instance, Icon: Icons.IconData, Name: string, Size: number): ImageLabel
        return UI.Create("ImageLabel", {
            Name = Name,
            BackgroundTransparency = 1,
            Image = Icon.Image,
            ImageRectSize = Icon.ImageRectSize,
            ImageRectOffset = Icon.ImageRectOffset,
            ScaleType = Enum.ScaleType.Fit,
            Size = UDim2.fromOffset(Size, Size),
        }, Parent) :: ImageLabel
    end
    
    local function Paint(Self: PopupObject)
        local View = Self._view
        if not View then return end
    
        local Palette = Self._palette
        local Settings = Self._settings
        View.Panel.BackgroundColor3 = Palette.Background
        View.Border.Color = Palette.Border
        View.Header.BackgroundColor3 = Palette.Header
        View.Title.TextColor3 = Palette.Text
        View.Close.TextColor3 = Palette.Muted
        View.Description.TextColor3 = Palette.Muted
        View.Body.ScrollBarImageColor3 = Palette.Accent
        View.Footer.ScrollBarImageColor3 = Palette.Accent
        if View.Grip then View.Grip.TextColor3 = Palette.Muted end
        if View.Icon then View.Icon.ImageColor3 = Palette.Accent end
    
        for Index, Action in ipairs(View.Actions) do
            local Button = Settings.Buttons[Index]
            local Fill = Palette.Accent
            local TextColor = Palette.AccentText
            if Button.Disabled then
                Fill = Palette.Surface
                TextColor = Palette.Muted
            elseif Button.Style == "Secondary" then
                Fill = Palette.Surface
                TextColor = Palette.Text
            elseif Button.Style == "Danger" then
                Fill = Palette.Error
            end
            Action.Button.BackgroundColor3 = Fill
            Action.Label.TextColor3 = TextColor
            if Action.Icon then Action.Icon.ImageColor3 = TextColor end
        end
    end
    
    local function BuildView(Self: PopupObject, Gui: ScreenGui): PopupView
        local Settings = Self._settings
        local Position = Settings.Position
        local Panel = UI.Create("Frame", {
            Name = "Panel",
            Active = true,
            ClipsDescendants = true,
            BorderSizePixel = 0,
            AnchorPoint = if Position then Vector2.zero else Vector2.new(0.5, 0.5),
            Position = if Position then UDim2.fromOffset(Position.X, Position.Y) else UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(Settings.Size.X, Settings.Size.Y),
        }, Gui) :: Frame
        UI.Corner(Panel, 12)
        local Border = UI.Stroke(Panel, Self._palette.Border, 1)
        Border.BorderStrokePosition = Enum.BorderStrokePosition.Inner
        local Scale = UI.Create("UIScale", {Name = "MotionScale", Scale = 1}, Panel) :: UIScale
    
        local Header = UI.Create("Frame", {
            Name = "Header",
            Active = true,
            BorderSizePixel = 0,
            Position = UDim2.fromOffset(1, 1),
            Size = UDim2.new(1, -2, 0, 43),
        }, Panel) :: Frame
        -- Inset the header fill so its rounded top follows the Panel's inner edge.
        local HeaderCorners = UI.Corner(Header, 0)
        HeaderCorners.TopLeftRadius = UDim.new(0, 11)
        HeaderCorners.TopRightRadius = UDim.new(0, 11)
        HeaderCorners.BottomLeftRadius = UDim.new(0, 0)
        HeaderCorners.BottomRightRadius = UDim.new(0, 0)
    
        local IconData = Icons.Get(Settings.Icon)
        local Icon: ImageLabel? = nil
        local Left = 14
        if IconData then
            local HeaderIcon = PutIcon(Header, IconData, "Icon", 18)
            HeaderIcon.Position = UDim2.fromOffset(14, 13)
            Icon = HeaderIcon
            Left = 40
        end
    
        local Title = UI.Create("TextLabel", {
            Name = "Title",
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(Left, 0),
            Size = UDim2.new(1, -Left - 46, 1, 0),
            Font = Enum.Font.GothamBold,
            RichText = false,
            Text = Settings.Title,
            TextSize = 16,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, Header) :: TextLabel
    
        local DragRegion = UI.Create("Frame", {
            Name = "DragRegion",
            Active = true,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.new(1, -42, 1, 0),
            ZIndex = 2,
        }, Header) :: Frame
    
        local Close = UI.Create("TextButton", {
            Name = "Close",
            Active = true,
            BackgroundTransparency = 1,
            Modal = false,
            Position = UDim2.new(1, -40, 0, 6),
            Size = UDim2.fromOffset(32, 32),
            Font = Enum.Font.GothamBold,
            Text = "×",
            TextSize = 22,
        }, Header) :: TextButton
    
        local HasActions = #Settings.Buttons > 0
        local Body = UI.Create("ScrollingFrame", {
            Name = "Body",
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ClipsDescendants = true,
            Position = UDim2.fromOffset(14, 51),
            Size = UDim2.new(1, -28, 1, if HasActions then -103 else -61),
            CanvasSize = UDim2.fromOffset(0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollingDirection = Enum.ScrollingDirection.Y,
            ScrollBarThickness = 4,
            VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
        }, Panel) :: ScrollingFrame
        UI.Padding(Body, 0, 6, 3, 4)
        UI.List(Body, {Padding = UDim.new(0, 8)})
    
        local Description = UI.Create("TextLabel", {
            Name = "Description",
            LayoutOrder = 1,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Font = Enum.Font.Gotham,
            Text = Settings.Description,
            RichText = false,
            TextSize = 14,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            Visible = Settings.Description ~= "",
        }, Body) :: TextLabel
    
        local Image = Settings.Image
        if Image and Image ~= "" then
            UI.Create("ImageLabel", {
                Name = "Banner",
                LayoutOrder = 2,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 112),
                Image = Image,
                ScaleType = Enum.ScaleType.Fit,
            }, Body)
        end
    
        local Footer = UI.Create("ScrollingFrame", {
            Name = "Actions",
            Visible = HasActions,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ClipsDescendants = true,
            Position = UDim2.new(0, 14, 1, -46),
            Size = UDim2.new(1, if Settings.Resizable then -42 else -28, 0, 40),
            CanvasSize = UDim2.fromOffset(0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.X,
            ScrollingDirection = Enum.ScrollingDirection.X,
            ScrollBarThickness = 4,
            HorizontalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
        }, Panel) :: ScrollingFrame
        UI.List(Footer, {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8)})
    
        local Actions: { ActionView } = {}
        for Index, Config in ipairs(Settings.Buttons) do
            local ButtonIconData = Icons.Get(Config.Icon)
            local Button = UI.Create("TextButton", {
                Name = "Action" .. Index,
                LayoutOrder = Index,
                BorderSizePixel = 0,
                Active = not Config.Disabled,
                Selectable = not Config.Disabled,
                AutoButtonColor = not Config.Disabled,
                Modal = false,
                Size = UDim2.fromOffset(132, 32),
                Font = Enum.Font.GothamMedium,
                Text = "",
            }, Footer) :: TextButton
            UI.Corner(Button, 7)
    
            local ButtonIcon: ImageLabel? = nil
            local TextLeft = if ButtonIconData then 30 else 8
            local Label = UI.Create("TextLabel", {
                Name = "Label",
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(TextLeft, 0),
                Size = UDim2.new(1, -TextLeft - 8, 1, 0),
                Font = Enum.Font.GothamMedium,
                Text = Config.Name,
                RichText = false,
                TextSize = 13,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextXAlignment = if ButtonIconData then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center,
            }, Button) :: TextLabel
            if ButtonIconData then
                local ImageLabel = PutIcon(Button, ButtonIconData, "Icon", 14)
                ImageLabel.Position = UDim2.fromOffset(9, 9)
                ButtonIcon = ImageLabel
            end
            Actions[Index] = {Button = Button, Label = Label, Icon = ButtonIcon}
        end
    
        local Grip: TextLabel? = nil
        if Settings.Resizable then
            Grip = UI.Create("TextLabel", {
                Name = "ResizeGrip",
                Active = true,
                BackgroundTransparency = 1,
                Position = UDim2.new(1, -22, 1, -20),
                Size = UDim2.fromOffset(19, 17),
                Text = "◢",
                TextSize = 14,
                Font = Enum.Font.GothamBold,
                ZIndex = 2,
            }, Panel) :: TextLabel
        end
        return {
            Gui = Gui,
            Parent = nil,
            Scale = Scale,
            Grip = Grip,
            Gesture = nil,
            Closing = false,
            ExitTween = nil,
            ExitConnection = nil,
            Panel = Panel,
            Border = Border,
            Header = Header,
            DragRegion = DragRegion,
            Title = Title,
            Icon = Icon,
            Close = Close,
            Body = Body,
            Description = Description,
            Footer = Footer,
            Actions = Actions,
            Connections = {},
        }
    end
    
    -- Popups sit above normal Windows (100), below Dialogs (301+).
    local Stack: { PopupView } = {}
    local TopOrder = 279
    
    local function Restack(Parent: Instance?)
        if not Parent then return end
        local Order = TopOrder
        for Index = #Stack, 1, -1 do
            local View = Stack[Index]
            if View.Gui.Parent == Parent then
                View.Gui.DisplayOrder = Order
                Order = math.max(200, Order - 1)
            end
        end
    end
    
    local function Untrack(View: PopupView)
        local Index = table.find(Stack, View)
        if Index then
            table.remove(Stack, Index)
            Restack(View.Parent)
        end
    end
    
    local function Raise(View: PopupView)
        local Index = table.find(Stack, View)
        if Index then table.remove(Stack, Index) end
        table.insert(Stack, View)
        Restack(View.Parent)
    end
    
    local function CanInteract(Self: PopupObject, View: PopupView): boolean
        return Self._view == View and Self._state == "Visible"
            and View.Gui.Parent ~= nil and View.Gui.Enabled
            and not View.Closing and not Dialog._hasMountedModal()
    end
    
    local function Viewport(View: PopupView): Vector2
        local Size = View.Gui.AbsoluteSize
        if Size.X > 0 and Size.Y > 0 then return Size end
        local Camera = workspace.CurrentCamera
        return if Camera then Camera.ViewportSize else Vector2.zero
    end
    
    local function ClampPosition(Position: Vector2, Size: Vector2, ViewSize: Vector2): Vector2
        return Vector2.new(
            math.clamp(Position.X, 0, math.max(0, ViewSize.X - Size.X)),
            math.clamp(Position.Y, 0, math.max(0, ViewSize.Y - Size.Y))
        )
    end
    
    local function Place(Self: PopupObject, View: PopupView, Position: Vector2, Size: Vector2)
        Self._settings.Position = Position
        Self._settings.Size = Size
        View.Panel.AnchorPoint = Vector2.zero
        View.Panel.Position = UDim2.fromOffset(Position.X, Position.Y)
        View.Panel.Size = UDim2.fromOffset(Size.X, Size.Y)
    end
    
    local function Refit(Self: PopupObject, View: PopupView)
        local Bounds = Viewport(View)
        if Bounds.X <= 0 or Bounds.Y <= 0 then return end
        local Settings = Self._settings
        local Size = Vector2.new(math.min(Settings.Size.X, Bounds.X), math.min(Settings.Size.Y, Bounds.Y))
        View.Panel.Size = UDim2.fromOffset(Size.X, Size.Y)
        if Settings.Position then
            local Position = ClampPosition(Settings.Position, Size, Bounds)
            Settings.Position = Position
            View.Panel.AnchorPoint = Vector2.zero
            View.Panel.Position = UDim2.fromOffset(Position.X, Position.Y)
        else
            View.Panel.AnchorPoint = Vector2.new(.5,.5)
            View.Panel.Position = UDim2.fromScale(.5,.5)
        end
        local Compact = Bounds.X < 560
        View.Close.Position = UDim2.new(1, if Compact then -44 else -40, 0, if Compact then 2 else 6)
        View.Close.Size = if Compact then UDim2.fromOffset(40,40) else UDim2.fromOffset(32,32)
        View.DragRegion.Size = UDim2.new(1, if Compact then -46 else -42, 1, 0)
        View.Footer.Position = UDim2.new(0,14,1,if Compact then -58 else -46)
        View.Footer.Size = UDim2.new(1,if Settings.Resizable then (if Compact then -56 else -42) else -28,0,if Compact then 52 else 40)
        View.Body.Size = UDim2.new(1,-28,1,if #Settings.Buttons>0 then (if Compact then -115 else -103) else -61)
        for _, Action in View.Actions do
            Action.Button.Size = UDim2.fromOffset(132,if Compact then 44 else 32)
            if Action.Icon then Action.Icon.Position = UDim2.fromOffset(9,if Compact then 15 else 9) end
        end
        if View.Grip then
            View.Grip.Position = UDim2.new(1,if Compact then -34 else -22,1,if Compact then -34 else -20)
            View.Grip.Size = if Compact then UDim2.fromOffset(32,32) else UDim2.fromOffset(19,17)
        end
    end
    
    local function AnimateOpen(Self: PopupObject, View: PopupView)
        Animation.Cancel(View.Scale)
        View.Scale.Scale = 1
        if Self._settings.Animations then
            View.Scale.Scale = 0.96
            Animation.Play(View.Scale, {Scale = 1}, "Fast")
        end
    end
    
    local function CancelGesture(Self: PopupObject, View: PopupView)
        View.Gesture = nil
        InteractionManager.Release(Self)
    end
    
    local function ReleaseView(Self: PopupObject, View: PopupView)
        CancelGesture(Self, View)
        Untrack(View)
        Animation.Cancel(View.Scale)
        for _, Connection in ipairs(View.Connections) do Connection:Disconnect() end
        table.clear(View.Connections)
    
        local ExitConnection = View.ExitConnection
        View.ExitConnection = nil
        if ExitConnection then ExitConnection:Disconnect() end
        local ExitTween = View.ExitTween
        View.ExitTween = nil
        if ExitTween then
            ExitTween:Cancel()
            ExitTween:Destroy()
        end
    end
    
    function Popup.BringToFront(self: PopupObject): boolean
        local View = self._view
        if not View or not CanInteract(self, View) then return false end
        Raise(View)
        return true
    end
    
    -- nil is the legacy mouse gesture seam; a non-nil pointer identifies a touch.
    function Popup._beginGesture(self: PopupObject, Kind: GestureKind, Point: Vector2, Pointer: any?): boolean
        local View = self._view
        if not View or View.Gesture or not CanInteract(self, View) then return false end
        local Settings = self._settings
        if Kind == "Drag" then
            if not Settings.Draggable then return false end
        elseif Kind == "Resize" then
            if not Settings.Resizable then return false end
        else
            return false
        end
    
        local Bounds = Viewport(View)
        if Bounds.X <= 0 or Bounds.Y <= 0 then return false end
        if not InteractionManager.Claim(self, Pointer or self, Pointer ~= nil,
            function() CancelGesture(self, View) end,
            function() return CanInteract(self, View) end) then
            return false
        end
        Animation.Cancel(View.Scale)
        View.Scale.Scale = 1
        Raise(View)
        local Size = Vector2.new(View.Panel.Size.X.Offset, View.Panel.Size.Y.Offset)
        local BasePosition = Settings.Position or (Bounds - Size) / 2
        View.Gesture = {
            Kind = Kind,
            Point = Point,
            Position = BasePosition,
            Size = Size,
        }
        return true
    end
    
    function Popup._updateGesture(self: PopupObject, Point: Vector2): boolean
        local View = self._view
        local Gesture = if View then View.Gesture else nil
        if not View or not Gesture then return false end
        if not CanInteract(self, View) or not InteractionManager.IsOwner(self) then
            CancelGesture(self, View)
            return false
        end
        local Bounds = Viewport(View)
        if Bounds.X <= 0 or Bounds.Y <= 0 then return false end
        local Delta = Point - Gesture.Point
        if Gesture.Kind == "Drag" then
            local Position = ClampPosition(Gesture.Position + Delta, Gesture.Size, Bounds)
            self._settings.Position = Position
            View.Panel.AnchorPoint = Vector2.zero
            View.Panel.Position = UDim2.fromOffset(Position.X, Position.Y)
        else
            local Minimum = self._settings.MinSize
            local Maximum = self._settings.MaxSize
            local Position = ClampPosition(Gesture.Position, Minimum, Bounds)
            local Available = Bounds - Position
            local Limit = Vector2.new(
                math.max(1, math.min(Available.X, if Maximum then Maximum.X else math.huge)),
                math.max(1, math.min(Available.Y, if Maximum then Maximum.Y else math.huge))
            )
            local Size = Vector2.new(
                math.clamp(Gesture.Size.X + Delta.X, math.min(Minimum.X, Limit.X), Limit.X),
                math.clamp(Gesture.Size.Y + Delta.Y, math.min(Minimum.Y, Limit.Y), Limit.Y)
            )
            Place(self, View, Position, Size)
        end
        return true
    end
    
    function Popup._endGesture(self: PopupObject)
        local View = self._view
        if View then CancelGesture(self, View) end
    end
    
    -- Real input and deterministic tests share the same ownership routing.
    function Popup._movePointerGesture(self: PopupObject, Pointer: any, MouseMovement: boolean, Point: Vector2): boolean
        if not InteractionManager.MatchesMove(self, Pointer, MouseMovement) then return false end
        return self:_updateGesture(Point)
    end
    
    function Popup._endPointerGesture(self: PopupObject, Pointer: any, MouseRelease: boolean): boolean
        if not InteractionManager.MatchesEnd(self, Pointer, MouseRelease) then return false end
        self:_endGesture()
        return true
    end
    
    function Popup._isGesturing(self: PopupObject): boolean
        return InteractionManager.IsOwner(self)
    end
    
    local function InputPoint(Input: InputObject): Vector2
        return Vector2.new(Input.Position.X, Input.Position.Y)
    end
    
    local function IsPress(Input: InputObject): boolean
        return Input.UserInputType == Enum.UserInputType.MouseButton1
            or Input.UserInputType == Enum.UserInputType.Touch
    end
    
    local function WirePointer(Self: PopupObject, View: PopupView)
        local Wired = View.Connections
        local function Connect(Signal: RBXScriptSignal, Callback: (...any) -> ())
            table.insert(Wired, Signal:Connect(Callback))
        end
        local function FocusOnPress(Input: InputObject)
            if IsPress(Input) and (not InteractionManager.IsBusy() or InteractionManager.IsOwner(Self)) then
                Self:BringToFront()
            end
        end
        Connect(View.Panel.InputBegan, FocusOnPress)
        Connect(View.Header.InputBegan, FocusOnPress)
        Connect(View.Body.InputBegan, FocusOnPress)
        Connect(View.Footer.InputBegan, FocusOnPress)
        Connect(View.DragRegion.InputBegan, function(Input: InputObject)
            if not IsPress(Input) then return end
            local Point = InputPoint(Input)
            local Pointer = if Input.UserInputType == Enum.UserInputType.Touch then Input else nil
            Self:_beginGesture("Drag", Point, Pointer)
        end)
        local Grip = View.Grip
        if Grip then
            Connect(Grip.InputBegan, function(Input: InputObject)
                if not IsPress(Input) then return end
                local Pointer = if Input.UserInputType == Enum.UserInputType.Touch then Input else nil
                Self:_beginGesture("Resize", InputPoint(Input), Pointer)
            end)
        end
        Connect(InputService.InputChanged, function(Input: InputObject)
            local Kind = Input.UserInputType
            if Kind == Enum.UserInputType.Touch or Kind == Enum.UserInputType.MouseMovement then
                Self:_movePointerGesture(Input, Kind == Enum.UserInputType.MouseMovement, InputPoint(Input))
            end
        end)
        Connect(InputService.InputEnded, function(Input: InputObject)
            Self:_endPointerGesture(Input, Input.UserInputType == Enum.UserInputType.MouseButton1)
        end)
        Connect(View.Gui:GetPropertyChangedSignal("AbsoluteSize"), function()
            Self:_endGesture()
            Refit(Self, View)
        end)
    end
    
    -- UI closes can animate; programmatic Close and Destroy stay synchronous.
    function Popup._requestUiClose(self: PopupObject): boolean
        local View = self._view
        if not View or not CanInteract(self, View) then return false end
        if not self._settings.Animations then return self:Close() end
    
        CancelGesture(self, View)
        View.Closing = true
        Animation.Cancel(View.Scale)
        local Tween = TweenService:Create(View.Scale, Animation.Presets.Fast, {Scale = 0.96})
        View.ExitTween = Tween
        View.ExitConnection = Tween.Completed:Connect(function()
            if self._view == View and View.ExitTween == Tween then
                self:Close()
            end
        end)
        Tween:Play()
        return true
    end
    
    function Popup._activateAction(self: PopupObject, Index: number, FromUi: boolean?): boolean
        local View = self._view
        if not View or not CanInteract(self, View) or self._actionBusy then
            return false
        end
        local Action = self._settings.Buttons[Index]
        if Action == nil or Action.Disabled then
            return false
        end
    
        self._actionBusy = true
        if Action.Callback then
            local Ok = pcall(Action.Callback)
            if not Ok then warn("[AstralFlow] Popup action callback failed") end
        end
        self._actionBusy = false
    
        if Action.CloseOnClick and not self:IsDestroyed() then
            if FromUi and self:IsVisible() and not Dialog._hasMountedModal() then
                self:_requestUiClose()
            else
                self:Close()
            end
        end
        return true
    end
    
    -- Internal mount entry point used by PopupManager and isolated Studio tests.
    function Popup._mount(self: PopupObject, Parent: Instance): ScreenGui
        assert(not self:IsDestroyed(), "[AstralFlow] Cannot mount a destroyed Popup")
        assert(
            typeof(Parent) == "Instance" and (Parent:IsA("PlayerGui") or Parent:IsA("CoreGui")),
            "[AstralFlow] Popup parent must be PlayerGui or CoreGui"
        )
    
        local Existing = self._view
        if Existing then
            assert(Existing.Gui.Parent == Parent, "[AstralFlow] Popup is already mounted")
            return Existing.Gui
        end
    
        local Gui = UI.Create("ScreenGui", {
            Name = "AstralFlowPopup",
            ResetOnSpawn = false,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
            DisplayOrder = TopOrder,
            Enabled = self:IsVisible(),
        }, nil) :: ScreenGui
    
        local Wired: { RBXScriptConnection } = {}
        local Ok, Error = pcall(function()
            local View = BuildView(self, Gui)
            View.Connections = Wired
            self._view = View
            Paint(self)
    
            WirePointer(self, View)
            table.insert(Wired, View.Close.Activated:Connect(function()
                self:_requestUiClose()
            end))
            for Index, Slot in ipairs(View.Actions) do
                table.insert(Wired, Slot.Button.Activated:Connect(function()
                    if self:BringToFront() then self:_activateAction(Index, true) end
                end))
            end
            table.insert(Wired, Gui.Destroying:Connect(function()
                if self._view == View then
                    -- The engine is already destroying this GUI.
                    self._view = nil
                    ReleaseView(self, View)
                    self:Destroy()
                end
            end))
            Gui.Parent = Parent
            View.Parent = Parent
            Refit(self, View)
            if self:IsVisible() then
                Raise(View)
                AnimateOpen(self, View)
            end
        end)
    
        if not Ok then
            local View = self._view
            self._view = nil
            if View then ReleaseView(self, View) end
            Gui:Destroy()
            error(Error, 2)
        end
        return Gui
    end
    
    function Popup._getGui(self: PopupObject): ScreenGui?
        local View = self._view
        return if View then View.Gui else nil
    end
    
    function Popup.GetTitle(self: PopupObject): string
        return self._settings.Title
    end
    
    function Popup.GetDescription(self: PopupObject): string
        return self._settings.Description
    end
    
    function Popup.GetIcon(self: PopupObject): string?
        return self._settings.Icon
    end
    
    function Popup.GetImage(self: PopupObject): string?
        return self._settings.Image
    end
    
    function Popup.GetSize(self: PopupObject): Vector2
        return self._settings.Size
    end
    
    function Popup.GetMinSize(self: PopupObject): Vector2
        return self._settings.MinSize
    end
    
    function Popup.GetMaxSize(self: PopupObject): Vector2?
        return self._settings.MaxSize
    end
    
    function Popup.GetPosition(self: PopupObject): Vector2?
        return self._settings.Position
    end
    
    function Popup.IsDraggable(self: PopupObject): boolean
        return self._settings.Draggable
    end
    
    function Popup.IsResizable(self: PopupObject): boolean
        return self._settings.Resizable
    end
    
    function Popup.GetButtons(self: PopupObject): { Button }
        local Snapshot: { Button } = {}
        for Index, Entry in ipairs(self._settings.Buttons) do
            Snapshot[Index] = table.clone(Entry)
        end
        return Snapshot
    end
    
    function Popup.GetTheme(self: PopupObject): string
        return self._settings.Theme
    end
    
    function Popup.GetPalette(self: PopupObject): Theme.Palette
        return table.clone(self._palette)
    end
    
    function Popup.GetState(self: PopupObject): State
        return self._state
    end
    
    function Popup.GetCloseReason(self: PopupObject): CloseReason?
        return self._closeReason
    end
    
    function Popup.IsVisible(self: PopupObject): boolean
        return self._state == "Visible"
    end
    
    function Popup.IsDestroyed(self: PopupObject): boolean
        return self._state == "Destroyed"
    end
    
    function Popup.SetTitle(self: PopupObject, Title: string): boolean
        if self:IsDestroyed() or not NonBlank(Title) then
            return false
        end
        self._settings.Title = Title
        local View = self._view
        if View then View.Title.Text = Title end
        return true
    end
    
    function Popup.SetDescription(self: PopupObject, Description: string): boolean
        if self:IsDestroyed() or type(Description) ~= "string" then
            return false
        end
        self._settings.Description = Description
        local View = self._view
        if View then
            View.Description.Text = Description
            View.Description.Visible = Description ~= ""
        end
        return true
    end
    
    function Popup.SetTheme(self: PopupObject, Name: string): boolean
        if self:IsDestroyed() or type(Name) ~= "string" or not Theme.Exists(Name) then
            return false
        end
        self._palette = Theme.Resolve(Name, self._settings.Accent)
        self._settings.Theme = Name
        Paint(self)
        return true
    end
    
    -- Passing nil removes the override and restores the current theme's accent.
    function Popup.SetAccent(self: PopupObject, Accent: Color3?): boolean
        if self:IsDestroyed() or (Accent ~= nil and typeof(Accent) ~= "Color3") then
            return false
        end
        self._palette = Theme.Resolve(self._settings.Theme, Accent)
        self._settings.Accent = Accent
        Paint(self)
        return true
    end
    
    -- Return true only when visibility changes.
    function Popup.Show(self: PopupObject): boolean
        if self._state ~= "Hidden" then
            return false
        end
        self._state = "Visible"
        local View = self._view
        if View then
            View.Gui.Enabled = true
            Raise(View)
            AnimateOpen(self, View)
        end
        return true
    end
    
    function Popup.Hide(self: PopupObject): boolean
        local View = self._view
        if self._state ~= "Visible" or (View and View.Closing) then
            return false
        end
        self._state = "Hidden"
        if View then
            CancelGesture(self, View)
            Untrack(View)
            Animation.Cancel(View.Scale)
            View.Scale.Scale = 1
            View.Gui.Enabled = false
        end
        return true
    end
    
    function Popup.Toggle(self: PopupObject): boolean
        if self:IsVisible() then
            return self:Hide()
        end
        return self:Show()
    end
    
    function Popup._setOwnerCleanup(self: PopupObject, Cleanup: () -> ())
        assert(not self:IsDestroyed() and self._ownerCleanup == nil, "[AstralFlow] Popup already owned or destroyed")
        self._ownerCleanup = Cleanup
    end
    
    local function Finish(Self: PopupObject, Reason: CloseReason): boolean
        if Self:IsDestroyed() then
            return false
        end
    
        Self._state = "Destroyed"
        Self._closeReason = Reason
        local Callback = Self._onClose
        Self._onClose = nil
        local OwnerCleanup = Self._ownerCleanup
        Self._ownerCleanup = nil
        table.clear(Self._settings.Buttons)
    
        local View = Self._view
        Self._view = nil
        if View then
            ReleaseView(Self, View)
            View.Gui:Destroy()
        end
    
        if OwnerCleanup then OwnerCleanup() end
    
        if Callback ~= nil then
            local Ok = pcall(Callback, Reason)
            if not Ok then
                warn("[AstralFlow] Popup OnClose callback failed")
            end
        end
        return true
    end
    
    function Popup.Close(self: PopupObject): boolean
        return Finish(self, "Closed")
    end
    
    function Popup.Destroy(self: PopupObject): boolean
        return Finish(self, "Destroyed")
    end
    
    return Popup
end

-- Module: Themes/AMOLED
__modules["Themes/AMOLED"] = function()
    
    -- AstralFlow UI | Themes/AMOLED.lua
    
    return table.freeze({
        Background = Color3.fromRGB(0, 0, 0),
        Surface = Color3.fromRGB(13, 13, 13),
        Header = Color3.fromRGB(20, 20, 20),
    
        Border = Color3.fromRGB(37, 37, 37),
    
        Text = Color3.fromRGB(255, 255, 255),
        Muted = Color3.fromRGB(161, 161, 170),
    
        Accent = Color3.fromRGB(167, 139, 250),
        Hover = Color3.fromRGB(31, 31, 31),
    
        Input = Color3.fromRGB(23, 23, 23),
        AccentText = Color3.fromRGB(16, 16, 24),
    
        Success = Color3.fromRGB(74, 222, 128),
        Warning = Color3.fromRGB(250, 204, 21),
        Error = Color3.fromRGB(248, 113, 113),
    })
end

-- Module: Themes/Dark
__modules["Themes/Dark"] = function()
    
    -- AstralFlow UI | Themes/Dark.lua
    
    return table.freeze({
        Background = Color3.fromRGB(17, 16, 25),
        Surface = Color3.fromRGB(23, 22, 34),
        Header = Color3.fromRGB(27, 25, 40),
    
        Border = Color3.fromRGB(56, 51, 78),
    
        Text = Color3.fromRGB(242, 240, 250),
        Muted = Color3.fromRGB(156, 150, 177),
    
        Accent = Color3.fromRGB(151, 105, 255),
        Hover = Color3.fromRGB(50, 45, 72),
    
        Input = Color3.fromRGB(31, 29, 45),
        AccentText = Color3.fromRGB(255, 255, 255),
    
        Success = Color3.fromRGB(46, 204, 113),
        Warning = Color3.fromRGB(241, 196, 15),
        Error = Color3.fromRGB(231, 76, 60),
    })
end

-- Module: Themes/Forest
__modules["Themes/Forest"] = function()
    
    -- AstralFlow UI | Themes/Forest.lua
    
    return table.freeze({
        Background = Color3.fromRGB(16, 28, 22),
        Surface = Color3.fromRGB(25, 43, 33),
        Header = Color3.fromRGB(32, 56, 42),
    
        Border = Color3.fromRGB(48, 75, 57),
    
        Text = Color3.fromRGB(236, 253, 245),
        Muted = Color3.fromRGB(147, 181, 160),
    
        Accent = Color3.fromRGB(74, 222, 128),
        Hover = Color3.fromRGB(44, 71, 55),
    
        Input = Color3.fromRGB(33, 57, 44),
        AccentText = Color3.fromRGB(16, 16, 24),
    
        Success = Color3.fromRGB(134, 239, 172),
        Warning = Color3.fromRGB(252, 211, 77),
        Error = Color3.fromRGB(253, 164, 175),
    })
end

-- Module: Themes/Light
__modules["Themes/Light"] = function()
    
    -- AstralFlow UI | Themes/Light.lua
    
    return table.freeze({
        Background = Color3.fromRGB(245, 244, 250),
        Surface = Color3.fromRGB(237, 234, 245),
        Header = Color3.fromRGB(255, 255, 255),
    
        Border = Color3.fromRGB(220, 216, 232),
    
        Text = Color3.fromRGB(36, 33, 51),
        Muted = Color3.fromRGB(119, 113, 135),
    
        Accent = Color3.fromRGB(151, 105, 255),
        Hover = Color3.fromRGB(225, 218, 243),
    
        Input = Color3.fromRGB(232, 228, 242),
        AccentText = Color3.fromRGB(255, 255, 255),
    
        Success = Color3.fromRGB(39, 174, 96),
        Warning = Color3.fromRGB(211, 154, 0),
        Error = Color3.fromRGB(192, 57, 43),
    })
end

-- Module: Themes/Midnight
__modules["Themes/Midnight"] = function()
    
    -- AstralFlow UI | Themes/Midnight.lua
    
    return table.freeze({
        Background = Color3.fromRGB(13, 17, 32),
        Surface = Color3.fromRGB(22, 29, 50),
        Header = Color3.fromRGB(28, 36, 64),
    
        Border = Color3.fromRGB(41, 52, 78),
    
        Text = Color3.fromRGB(224, 231, 255),
        Muted = Color3.fromRGB(146, 157, 192),
    
        Accent = Color3.fromRGB(129, 140, 248),
        Hover = Color3.fromRGB(40, 54, 84),
    
        Input = Color3.fromRGB(32, 41, 67),
        AccentText = Color3.fromRGB(16, 16, 24),
    
        Success = Color3.fromRGB(74, 222, 128),
        Warning = Color3.fromRGB(251, 191, 36),
        Error = Color3.fromRGB(251, 113, 133),
    })
end

-- Module: Themes/Nord
__modules["Themes/Nord"] = function()
    
    -- AstralFlow UI | Themes/Nord.lua
    
    return table.freeze({
        Background = Color3.fromRGB(46, 52, 64),
        Surface = Color3.fromRGB(59, 66, 82),
        Header = Color3.fromRGB(52, 60, 75),
    
        Border = Color3.fromRGB(76, 86, 106),
    
        Text = Color3.fromRGB(236, 239, 244),
        Muted = Color3.fromRGB(174, 189, 206),
    
        Accent = Color3.fromRGB(136, 192, 208),
        Hover = Color3.fromRGB(69, 79, 99),
    
        Input = Color3.fromRGB(54, 62, 78),
        AccentText = Color3.fromRGB(16, 16, 24),
    
        Success = Color3.fromRGB(163, 190, 140),
        Warning = Color3.fromRGB(235, 203, 139),
        Error = Color3.fromRGB(242, 156, 163),
    })
end

-- Module: Themes/Obsidian
__modules["Themes/Obsidian"] = function()
    
    -- AstralFlow UI | Themes/Obsidian.lua
    
    return table.freeze({
        Background = Color3.fromRGB(15, 15, 18),
        Surface = Color3.fromRGB(23, 23, 28),
        Header = Color3.fromRGB(28, 28, 34),
    
        Border = Color3.fromRGB(49, 49, 58),
    
        Text = Color3.fromRGB(245, 245, 250),
        Muted = Color3.fromRGB(160, 160, 175),
    
        Accent = Color3.fromRGB(245, 158, 11),
        Hover = Color3.fromRGB(44, 44, 54),
    
        Input = Color3.fromRGB(32, 32, 40),
        AccentText = Color3.fromRGB(15, 15, 18),
    
        Success = Color3.fromRGB(74, 222, 128),
        Warning = Color3.fromRGB(250, 204, 21),
        Error = Color3.fromRGB(248, 113, 113),
    })
end

-- Module: Themes/ObsidianCyan
__modules["Themes/ObsidianCyan"] = function()
    
    -- AstralFlow UI | Themes/ObsidianCyan.lua
    
    return table.freeze({
        Background = Color3.fromRGB(15, 15, 18),
        Surface = Color3.fromRGB(23, 23, 28),
        Header = Color3.fromRGB(20, 36, 45),
    
        Border = Color3.fromRGB(49, 49, 58),
    
        Text = Color3.fromRGB(245, 245, 250),
        Muted = Color3.fromRGB(160, 160, 175),
    
        Accent = Color3.fromRGB(34, 211, 238),
        Hover = Color3.fromRGB(44, 44, 54),
    
        Input = Color3.fromRGB(32, 32, 40),
        AccentText = Color3.fromRGB(15, 15, 18),
    
        Success = Color3.fromRGB(74, 222, 128),
        Warning = Color3.fromRGB(250, 204, 21),
        Error = Color3.fromRGB(248, 113, 113),
    })
end

-- Module: Themes/Ocean
__modules["Themes/Ocean"] = function()
    
    -- AstralFlow UI | Themes/Ocean.lua
    
    return table.freeze({
        Background = Color3.fromRGB(8, 27, 41),
        Surface = Color3.fromRGB(16, 43, 60),
        Header = Color3.fromRGB(18, 51, 72),
    
        Border = Color3.fromRGB(32, 69, 87),
    
        Text = Color3.fromRGB(224, 242, 254),
        Muted = Color3.fromRGB(139, 174, 191),
    
        Accent = Color3.fromRGB(34, 211, 238),
        Hover = Color3.fromRGB(32, 69, 87),
    
        Input = Color3.fromRGB(23, 55, 74),
        AccentText = Color3.fromRGB(16, 16, 24),
    
        Success = Color3.fromRGB(74, 222, 128),
        Warning = Color3.fromRGB(251, 191, 36),
        Error = Color3.fromRGB(251, 113, 133),
    })
end

-- Module: Themes/Rose
__modules["Themes/Rose"] = function()
    
    -- AstralFlow UI | Themes/Rose.lua
    
    return table.freeze({
        Background = Color3.fromRGB(30, 19, 27),
        Surface = Color3.fromRGB(44, 27, 40),
        Header = Color3.fromRGB(54, 32, 49),
    
        Border = Color3.fromRGB(81, 48, 68),
    
        Text = Color3.fromRGB(252, 231, 243),
        Muted = Color3.fromRGB(189, 160, 177),
    
        Accent = Color3.fromRGB(244, 114, 168),
        Hover = Color3.fromRGB(66, 41, 59),
    
        Input = Color3.fromRGB(53, 35, 52),
        AccentText = Color3.fromRGB(16, 16, 24),
    
        Success = Color3.fromRGB(134, 239, 172),
        Warning = Color3.fromRGB(252, 211, 77),
        Error = Color3.fromRGB(253, 164, 175),
    })
end

-- Module: Utilities/Icons
__modules["Utilities/Icons"] = function()
    
    -- AstralFlow UI | Utilities/Icons.lua
    
    local Lucide = __require("Vendor/Lucide")
    
    local Icons = {}
    
    export type IconData = {
        Image: string,
        ImageRectSize: Vector2,
        ImageRectOffset: Vector2,
    }
    
    local function Normalize(Name: string): string
        Name = string.lower(Name)
        Name = string.gsub(Name, "^lucide%-", "")
    
        return Name
    end
    
    function Icons.Get(Name: string?): IconData?
        if type(Name) ~= "string" or Name == "" then
            return nil
        end
    
        -- Custom Roblox image assets
    
        local CustomImage: string? = nil
    
        if string.match(Name, "^%d+$") then
            CustomImage = "rbxassetid://" .. Name
    
        elseif string.match(Name, "^rbxassetid://%d+$")
            or string.match(Name, "^rbxasset://") then
            CustomImage = Name
        end
    
        if CustomImage then
            return {
                Image = CustomImage,
                ImageRectSize = Vector2.zero,
                ImageRectOffset = Vector2.zero,
            }
        end
    
        -- Lucide icons
    
        local Key = Normalize(Name)
    
        local Success, Asset = pcall(function()
            return Lucide.GetAsset(Key, 48)
        end)
    
        -- Support the newer "house" name with older
        -- Lucide versions that use "home".
    
        if not Success and Key == "house" then
            Success, Asset = pcall(function()
                return Lucide.GetAsset("home", 48)
            end)
        end
    
        if not Success or not Asset then
            return nil
        end
    
        return {
            Image = Asset.Url,
            ImageRectSize = Asset.ImageRectSize,
            ImageRectOffset = Asset.ImageRectOffset,
        }
    end
    
    function Icons.Exists(Name: string): boolean
        local Key = Normalize(Name)
    
        if table.find(Lucide.IconNames, Key) then
            return true
        end
    
        return Key == "house"
            and table.find(Lucide.IconNames, "home") ~= nil
    end
    
    function Icons.GetNames(): { string }
        return table.clone(Lucide.IconNames)
    end
    
    return Icons
end

-- Module: Utilities/Instance
__modules["Utilities/Instance"] = function()
    
    -- AstralFlow UI | Utilities/Instance.lua
    
    local UI = {}
    
    export type Properties = {
    	[string]: any
    }
    
    function UI.Create(
    	ClassName: string,
    	Properties: Properties?,
    	Parent: Instance?
    ): Instance
    
    	local Object = Instance.new(ClassName)
    	local Props = Properties or {}
    
    	local Success, Error = pcall(function()
    		for Property, Value in pairs(Props) do
    			if Property ~= "Parent" then
    				(Object :: any)[Property] = Value
    			end
    		end
    
    		Object.Parent = Parent or Props.Parent
    	end)
    
    	if not Success then
    		Object:Destroy()
    
    		error(
    			string.format(
    				"[AstralFlow] Failed to create %s: %s",
    				ClassName,
    				tostring(Error)
    			),
    			2
    		)
    	end
    
    	return Object
    end
    
    function UI.Corner(
    	Parent: Instance,
    	Radius: number?
    ): UICorner
    
    	return UI.Create("UICorner", {
    		CornerRadius = UDim.new(0, Radius or 8),
    	}, Parent) :: UICorner
    end
    
    function UI.Stroke(
    	Parent: Instance,
    	Color: Color3,
    	Thickness: number?,
    	Transparency: number?
    ): UIStroke
    
    	return UI.Create("UIStroke", {
    		Color = Color,
    		Thickness = Thickness or 1,
    		Transparency = Transparency or 0,
    		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    	}, Parent) :: UIStroke
    end
    
    function UI.Padding(
    	Parent: Instance,
    	Left: number?,
    	Right: number?,
    	Top: number?,
    	Bottom: number?
    ): UIPadding
    
    	return UI.Create("UIPadding", {
    		PaddingLeft = UDim.new(0, Left or 0),
    		PaddingRight = UDim.new(0, Right or 0),
    		PaddingTop = UDim.new(0, Top or 0),
    		PaddingBottom = UDim.new(0, Bottom or 0),
    	}, Parent) :: UIPadding
    end
    
    function UI.List(
    	Parent: Instance,
    	Properties: Properties?
    ): UIListLayout
    
    	local Props: Properties = {
    		FillDirection = Enum.FillDirection.Vertical,
    		SortOrder = Enum.SortOrder.LayoutOrder,
    		Padding = UDim.new(0, 6),
    	}
    
    	for Property, Value in pairs(Properties or {}) do
    		Props[Property] = Value
    	end
    
    	return UI.Create(
    		"UIListLayout",
    		Props,
    		Parent
    	) :: UIListLayout
    end
    -- Component layout follows the owning tab's compact attribute.
    -- Standalone components without a tab retain legacy dimensions.
    function UI.CompactHost(Parent: Instance): Instance?
        local Current: Instance? = Parent
        while Current do
            if Current:GetAttribute("AstralFlowCompact") ~= nil then return Current end
            Current = Current.Parent
        end
        return nil
    end
    
    return UI
end

-- Module: Utilities/TextEntry
__modules["Utilities/TextEntry"] = function()
    
    -- Native keyboard completion and focus lifecycle shared by editable fields.
    local UserInputService=game:GetService("UserInputService")
    local InteractionManager=__require("Core/InteractionManager")
    local TextEntry={}
    
    -- Route native keyboard Return through FocusLost's normal submission path.
    -- The focus guard prevents a second submission if focus has already ended.
    function TextEntry.ReturnPressed(Field: TextBox, Eligible: () -> boolean, Cancel: () -> ()): boolean
        if not Field:IsFocused() then return false end
        if not Eligible() then Cancel(); return false end
        Field:ReleaseFocus(true)
        return true
    end
    
    function TextEntry.Watch(Field: TextBox, Eligible: () -> boolean, Cancel: () -> (), Track: (RBXScriptConnection) -> ())
        local function Check()
            if Field:IsFocused() and not Eligible() then Cancel() end
        end
        Track(Field.ReturnPressedFromOnScreenKeyboard:Connect(function()
            TextEntry.ReturnPressed(Field,Eligible,Cancel)
        end))
        Track(Field.Focused:Connect(function()
            if not Field:IsFocused() then return end
            if not Eligible() then Cancel(); return end
            -- Editing text must not leave a concurrent pointer gesture or scroll lock.
            InteractionManager.CancelAll()
        end))
        Track(UserInputService.WindowFocusReleased:Connect(function()
            if Field:IsFocused() then Cancel() end
        end))
        Track(Field.AncestryChanged:Connect(Check))
        local Ancestor: Instance?=Field
        while Ancestor do
            if Ancestor:IsA("GuiObject") then
                Track(Ancestor:GetPropertyChangedSignal("Visible"):Connect(Check))
            elseif Ancestor:IsA("ScreenGui") then
                Track(Ancestor:GetPropertyChangedSignal("Enabled"):Connect(Check))
            end
            Ancestor=Ancestor.Parent
        end
    end
    
    return TextEntry
end

-- Module: Utilities/Tween
__modules["Utilities/Tween"] = function()
    
    -- AstralFlow UI | Utilities/Tween.lua
    
    local TweenService = game:GetService("TweenService")
    
    local Animation = {}
    
    export type Properties = {
        [string]: any
    }
    
    export type Preset = "Fast" | "Normal" | "Slow" | "Spring"
    
    Animation.Presets = table.freeze({
        Fast = TweenInfo.new(
            0.12,
            Enum.EasingStyle.Quad,
            Enum.EasingDirection.Out
        ),
    
        Normal = TweenInfo.new(
            0.2,
            Enum.EasingStyle.Quart,
            Enum.EasingDirection.Out
        ),
    
        Slow = TweenInfo.new(
            0.35,
            Enum.EasingStyle.Quart,
            Enum.EasingDirection.Out
        ),
    
        Spring = TweenInfo.new(
            0.4,
            Enum.EasingStyle.Back,
            Enum.EasingDirection.Out
        ),
    })
    
    type TweenRecord = {
        Tween: Tween,
        Properties: Properties,
        Connection: RBXScriptConnection?,
    }
    
    type InstanceRecord = {
        Tweens: { TweenRecord },
        Connection: RBXScriptConnection?,
    }
    
    local Active: { [Instance]: InstanceRecord } = {}
    
    local function Cleanup(
        Object: Instance,
        Record: TweenRecord
    )
        local State = Active[Object]
        if not State or not table.find(State.Tweens, Record) then return end
    
        if Record.Connection then
            Record.Connection:Disconnect()
            Record.Connection = nil
        end
    
        if State then
            local Index = table.find(State.Tweens, Record)
    
            if Index then
                table.remove(State.Tweens, Index)
            end
    
            if #State.Tweens == 0 then
                if State.Connection then
                    State.Connection:Disconnect()
                end
    
                Active[Object] = nil
            end
        end
    
        Record.Tween:Destroy()
    end
    
    local function CancelRecord(
        Object: Instance,
        Record: TweenRecord
    )
        if Record.Connection then
            Record.Connection:Disconnect()
            Record.Connection = nil
        end
    
        Record.Tween:Cancel()
        Cleanup(Object, Record)
    end
    
    function Animation.Cancel(Object: Instance)
        local State = Active[Object]
    
        if not State then
            return
        end
    
        for _, Record in table.clone(State.Tweens) do
            CancelRecord(Object, Record)
        end
    end
    
    function Animation.Play(
        Object: Instance,
        Properties: Properties,
        Settings: (Preset | TweenInfo)?
    ): Tween
    
        local Info: TweenInfo
    
        if typeof(Settings) == "TweenInfo" then
            Info = Settings
        elseif type(Settings) == "string" then
            Info = Animation.Presets[Settings]
    
            assert(Info, "[AstralFlow] Invalid animation preset")
        else
            Info = Animation.Presets.Normal
        end
    
        local Goals = table.clone(Properties)
        local Tween = TweenService:Create(Object, Info, Goals)
    
        local State = Active[Object]
    
        -- Cancel animations that modify the same properties.
        if State then
            for _, Record in table.clone(State.Tweens) do
                for Property in pairs(Goals) do
                    if Record.Properties[Property] ~= nil then
                        CancelRecord(Object, Record)
                        break
                    end
                end
            end
        end
    
        State = Active[Object]
    
        if not State then
            State = {
                Tweens = {},
                Connection = nil,
            }
    
            Active[Object] = State
    
            State.Connection = Object.Destroying:Connect(function()
                Animation.Cancel(Object)
            end)
        end
    
        local Record: TweenRecord = {
            Tween = Tween,
            Properties = Goals,
            Connection = nil,
        }
    
        table.insert(State.Tweens, Record)
    
        Record.Connection = Tween.Completed:Connect(function()
            Cleanup(Object, Record)
        end)
    
        Tween:Play()
    
        return Tween
    end
    
    function Animation.IsAnimating(Object: Instance): boolean
        local State = Active[Object]
    
        return State ~= nil and #State.Tweens > 0
    end
    
    return Animation
end

-- Module: Vendor/Lucide
__modules["Vendor/Lucide"] = function()
    --!nolint
    --!nocheck
    --!optimize 2
    --!native
    
    --[[
        lucide-roblox - Library to Use the Lucide Icon Set (https://lucide.dev) in Roblox
        MIT License | Copyright (c) 2023 Latte Softworks <https://latte.to>
    
        Package Version: 0.1.3
        Lucide Version: 0.363.0
    ]]
    
    local a local b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,r,s,t,u={function()local b,c,d=a(1)local e return(function(...)export type
    Asset={IconName:string,Id:number,Url:string,ImageRectSize:Vector2,ImageRectOffset:Vector2}local f,g,h=d(c.Icons),d(c.
    VersionInfo),typeof or type local function i(j:string,k:{any},l:{[number]:{string}})for m,n in l do local o,p,q=n[1],n[2
    ],k[m]local r=h(q)if r~=p then error(j..': Argument '..m..' ('..o..'): expected type `'..p..'`, got `'..r..'`',3)end end
    end local function j(k:string):string return string.match(string.lower(k),'^%s*(.*)%s*$')::string end local function k(l
    :Instance,m:{[string]:any}):Instance if m then for n,o in m do if n~='Parent'then l[n]=o end end if m.Parent then l.
    Parent=m.Parent end end return l end local l={PackageVersion=g.PackageVersion,LucideVersion=g.LucideVersion}do local m:{
    string},n,o={},next(f)o=o or{}for p in o do table.insert(m,p)end table.sort(m)table.freeze(m)l.IconNames=m end function
    l.GetAsset(m:string,n:number?):Asset local o=if n==nil then 256 else n i('Lucide.GetAsset',{m,o},{[1]={'iconName',
    'string'},[2]={'iconSize','number'}})local p=j(m)if o<0 then o=-o end local q=if o<=48 then'48px'else'256px'local r=f[q]
    if not r then error[[Lucide.GetAsset: Internal error: Failed to find icon index for specified size]]end local s=r[p]if
    not s then error('Lucide.GetAsset: Failed to find icon by the name of "'..p..'" (@'..q..'), perhaps a spelling mistake?'
    ,2)end local t,u,v=s[1],s[2],s[3]if type(t)~='number'or type(u)~='table'or type(v)~='table'then error
    [[Lucide.GetAsset: Internal error: Invalid auto-generated asset entry]]end local w,x,y='rbxassetid://'..t,Vector2 .new(u
    [1],u[2]),Vector2 .new(v[1],v[2])local z:Asset={IconName=p,Id=t,Url=w,ImageRectSize=x,ImageRectOffset=y}return z end
    function l.GetAllAssets(m:number?):{Asset}local n=if m==nil then 256 else m i('Lucide.GetAllAssets',{n},{[1]={
    'inputSize','number'}})local o={}for p,q in l.IconNames do local r=l.GetAsset(q,n)if r then table.insert(o,r)end end
    return o end function l.ImageLabel(m:string,n:number?,o:{[string]:any}?):ImageLabel local p,q=if n==nil then 256 else n,
    if o==nil then{}else o i('Lucide.ImageLabel',{m,n,o},{[1]={'iconName','string'},[2]={'imageSize','number'},[3]={
    'propertyOverrides','table'}})local r=l.GetAsset(m,p)local s=k(Instance.new'ImageLabel',{Name=r.IconName,Size=UDim2 .
    fromOffset(p,p),BackgroundColor3=Color3 .new(0,0,0),BackgroundTransparency=1,BorderSizePixel=0,Image=r.Url,ImageRectSize
    =r.ImageRectSize,ImageRectOffset=r.ImageRectOffset,ImageColor3=Color3 .new(1,1,1),ScaleType=Enum.ScaleType.Fit})k(s,q)
    return s end table.freeze(l)return l end)()end,function()local b,c,d=a(2)local e return(function(...)return{['48px']={
    rewind={16898613699,{48,48},{563,967}},fuel={16898613353,{48,48},{196,967}},['square-arrow-out-up-right']={16898613777,{
    48,48},{967,514}},['table-cells-split']={16898613777,{48,48},{771,955}},gavel={16898613353,{48,48},{967,808}},['dna-off'
    ]={16898613044,{48,48},{453,967}},['refresh-ccw-dot']={16898613699,{48,48},{869,404}},bean={16898612629,{48,48},{967,906
    }},['arrow-up-right-from-circle']={16898612629,{48,48},{563,967}},['table-columns-split']={16898613777,{48,48},{967,808}
    },bolt={16898612819,{48,48},{306,820}},['square-asterisk']={16898613777,{48,48},{710,771}},feather={16898613353,{48,48},
    {771,98}},['align-horizontal-distribute-center']={16898612629,{48,48},{771,355}},['align-center']={16898612629,{48,48},{
    0,869}},['grip-vertical']={16898613509,{48,48},{0,869}},['person-standing']={16898613699,{48,48},{563,771}},[
    'badge-swiss-franc']={16898612629,{48,48},{771,857}},['between-horizontal-end']={16898612819,{48,48},{771,306}},[
    'rotate-cw']={16898613699,{48,48},{869,453}},framer={16898613353,{48,48},{661,967}},['bus-front']={16898612819,{48,48},{
    869,612}},['shield-ellipsis']={16898613777,{48,48},{771,306}},['file-lock-2']={16898613353,{48,48},{257,918}},[
    'between-vertical-end']={16898612819,{48,48},{257,820}},['globe-lock']={16898613509,{48,48},{820,514}},['toggle-left']={
    16898613869,{48,48},{869,49}},['concierge-bell']={16898613044,{48,48},{869,147}},video={16898613869,{48,48},{355,967}},[
    'arrow-left-square']={16898612629,{48,48},{196,820}},['file-down']={16898613353,{48,48},{98,820}},['picture-in-picture']
    ={16898613699,{48,48},{257,869}},['messages-square']={16898613613,{48,48},{306,869}},grab={16898613509,{48,48},{514,820}
    },['phone-call']={16898613699,{48,48},{514,820}},['chevron-up-circle']={16898612819,{48,48},{820,808}},['server-crash']=
    {16898613699,{48,48},{918,955}},['heading-3']={16898613509,{48,48},{869,306}},squircle={16898613777,{48,48},{820,759}},[
    'wifi-off']={16898613869,{48,48},{918,759}},['sun-medium']={16898613777,{48,48},{661,967}},ungroup={16898613869,{48,48},
    {257,967}},['cloud-download']={16898613044,{48,48},{612,820}},['sigma-square']={16898613777,{48,48},{869,514}},[
    'folder-plus']={16898613353,{48,48},{661,918}},['hard-drive-download']={16898613509,{48,48},{918,0}},['scatter-chart']={
    16898613699,{48,48},{196,967}},pointer={16898613699,{48,48},{661,771}},ligature={16898613509,{48,48},{612,967}},[
    'chevrons-up-down']={16898612819,{48,48},{918,759}},['iteration-cw']={16898613509,{48,48},{869,147}},['rail-symbol']={
    16898613699,{48,48},{967,514}},['square-stack']={16898613777,{48,48},{453,869}},parentheses={16898613613,{48,48},{869,
    906}},['book-up-2']={16898612819,{48,48},{306,869}},flame={16898613353,{48,48},{967,306}},['chevrons-up']={16898612819,{
    48,48},{869,808}},['chevron-right-square']={16898612819,{48,48},{918,710}},['square-mouse-pointer']={16898613777,{48,48}
    ,{869,661}},superscript={16898613777,{48,48},{918,759}},signal={16898613777,{48,48},{918,0}},['file-warning']={
    16898613353,{48,48},{967,514}},hexagon={16898613509,{48,48},{967,0}},['navigation-2-off']={16898613613,{48,48},{918,612}
    },unlock={16898613869,{48,48},{771,710}},['arrows-up-from-line']={16898612629,{48,48},{918,404}},['square-gantt-chart']=
    {16898613777,{48,48},{453,820}},['square-chevron-left']={16898613777,{48,48},{967,49}},scaling={16898613699,{48,48},{967
    ,661}},['inspection-panel']={16898613509,{48,48},{563,918}},['arrow-left-from-line']={16898612629,{48,48},{869,147}},
    ship={16898613777,{48,48},{771,98}},['ticket-percent']={16898613869,{48,48},{257,869}},['arrow-right-square']={
    16898612629,{48,48},{869,404}},['calendar-clock']={16898612819,{48,48},{918,98}},x={16898613869,{48,48},{869,906}},
    voicemail={16898613869,{48,48},{869,710}},presentation={16898613699,{48,48},{771,196}},['tree-palm']={16898613869,{48,48
    },{820,612}},popsicle={16898613699,{48,48},{563,869}},['captions-off']={16898612819,{48,48},{661,869}},[
    'align-vertical-justify-center']={16898612629,{48,48},{49,869}},theater={16898613869,{48,48},{98,771}},tent={16898613869
    ,{48,48},{49,771}},['repeat-1']={16898613699,{48,48},{918,612}},stethoscope={16898613777,{48,48},{147,967}},[
    'screen-share-off']={16898613699,{48,48},{771,906}},['arrow-big-up']={16898612629,{48,48},{918,306}},['volume-x']={
    16898613869,{48,48},{710,869}},['mouse-pointer-click']={16898613613,{48,48},{771,710}},['square-m']={16898613777,{48,48}
    ,{306,967}},['hard-drive']={16898613509,{48,48},{820,98}},['package-minus']={16898613613,{48,48},{771,808}},cloud={
    16898613044,{48,48},{918,306}},['mouse-pointer-square-dashed']={16898613613,{48,48},{710,771}},['flip-horizontal']={
    16898613353,{48,48},{306,967}},['alert-circle']={16898612629,{48,48},{869,0}},unplug={16898613869,{48,48},{710,771}},[
    'badge-cent']={16898612629,{48,48},{612,967}},['check-square-2']={16898612819,{48,48},{820,759}},['monitor-check']={
    16898613613,{48,48},{196,771}},trello={16898613869,{48,48},{612,820}},['paintbrush-2']={16898613613,{48,48},{967,404}},[
    'bar-chart-horizontal']={16898612629,{48,48},{710,967}},['book-plus']={16898612819,{48,48},{771,404}},torus={16898613869
    ,{48,48},{147,771}},['panel-right-close']={16898613613,{48,48},{453,967}},['heart-handshake']={16898613509,{48,48},{869,
    563}},trees={16898613869,{48,48},{661,771}},ham={16898613509,{48,48},{355,771}},text={16898613869,{48,48},{771,98}},[
    'nut-off']={16898613613,{48,48},{98,967}},['bean-off']={16898612629,{48,48},{869,955}},rat={16898613699,{48,48},{869,612
    }},['separator-horizontal']={16898613699,{48,48},{918,906}},['square-arrow-up-right']={16898613777,{48,48},{820,661}},[
    'signal-zero']={16898613777,{48,48},{514,869}},citrus={16898613044,{48,48},{306,820}},['phone-missed']={16898613699,{48,
    48},{771,98}},['user-round-check']={16898613869,{48,48},{869,404}},['battery-medium']={16898612629,{48,48},{869,906}},[
    'square-minus']={16898613777,{48,48},{918,612}},hotel={16898613509,{48,48},{98,869}},['folder-output']={16898613353,{48,
    48},{771,808}},['ice-cream']={16898613509,{48,48},{869,355}},menu={16898613613,{48,48},{49,820}},['arrow-up-left-square'
    ]={16898612629,{48,48},{710,820}},lightbulb={16898613509,{48,48},{918,196}},['badge-help']={16898612629,{48,48},{147,967
    }},angry={16898612629,{48,48},{257,918}},outdent={16898613613,{48,48},{918,661}},['circle-dot-dashed']={16898613044,{48,
    48},{771,514}},speech={16898613777,{48,48},{820,147}},['cake-slice']={16898612819,{48,48},{661,820}},['git-graph']={
    16898613509,{48,48},{0,771}},armchair={16898612629,{48,48},{820,147}},['qr-code']={16898613699,{48,48},{967,257}},copy={
    16898613044,{48,48},{918,612}},goal={16898613509,{48,48},{563,771}},['trending-down']={16898613869,{48,48},{563,869}},
    haze={16898613509,{48,48},{98,820}},nfc={16898613613,{48,48},{612,918}},['receipt-russian-ruble']={16898613699,{48,48},{
    514,967}},disc={16898613044,{48,48},{661,967}},['notebook-tabs']={16898613613,{48,48},{967,98}},['panels-left-bottom']={
    16898613613,{48,48},{820,906}},videotape={16898613869,{48,48},{967,612}},['sun-moon']={16898613777,{48,48},{967,196}},
    calendar={16898612819,{48,48},{355,918}},['minus-circle']={16898613613,{48,48},{869,98}},sunset={16898613777,{48,48},{
    967,710}},['navigation-2']={16898613613,{48,48},{869,661}},['message-square-heart']={16898613613,{48,48},{771,147}},[
    'rectangle-ellipsis']={16898613699,{48,48},{820,196}},['badge-plus']={16898612629,{48,48},{918,710}},['indian-rupee']={
    16898613509,{48,48},{710,771}},['monitor-dot']={16898613613,{48,48},{147,820}},delete={16898613044,{48,48},{661,918}},[
    'clipboard-pen-line']={16898613044,{48,48},{918,0}},['folder-search']={16898613353,{48,48},{918,196}},[
    'utensils-crossed']={16898613869,{48,48},{918,147}},dices={16898613044,{48,48},{918,710}},reply={16898613699,{48,48},{
    612,918}},['flask-round']={16898613353,{48,48},{404,869}},pause={16898613699,{48,48},{0,771}},shrub={16898613777,{48,48}
    ,{306,820}},flag={16898613353,{48,48},{98,918}},underline={16898613869,{48,48},{820,404}},[
    'align-horizontal-distribute-end']={16898612629,{48,48},{355,771}},newspaper={16898613613,{48,48},{661,869}},table={
    16898613777,{48,48},{820,955}},['move-vertical']={16898613613,{48,48},{820,453}},['file-pen-line']={16898613353,{48,48},
    {612,820}},['badge-russian-ruble']={16898612629,{48,48},{820,808}},radius={16898613699,{48,48},{257,967}},['loader-2']={
    16898613509,{48,48},{820,857}},pilcrow={16898613699,{48,48},{612,771}},['scan-face']={16898613699,{48,48},{820,808}},
    spade={16898613777,{48,48},{514,918}},['book-user']={16898612819,{48,48},{918,514}},['flip-vertical']={16898613353,{48,
    48},{918,612}},['square-arrow-down']={16898613777,{48,48},{453,771}},['circle-plus']={16898613044,{48,48},{869,0}},view=
    {16898613869,{48,48},{918,661}},cctv={16898612819,{48,48},{355,967}},['more-horizontal']={16898613613,{48,48},{257,967}}
    ,['file-key-2']={16898613353,{48,48},{404,771}},['pause-octagon']={16898613699,{48,48},{771,0}},[
    'circle-arrow-out-down-left']={16898612819,{48,48},{771,955}},volume={16898613869,{48,48},{661,918}},facebook={
    16898613353,{48,48},{563,771}},['octagon-alert']={16898613613,{48,48},{918,404}},['panel-bottom-dashed']={16898613613,{
    48,48},{918,710}},['book-a']={16898612819,{48,48},{820,563}},['align-end-vertical']={16898612629,{48,48},{820,306}},[
    'user-x-2']={16898613869,{48,48},{771,759}},chrome={16898612819,{48,48},{820,857}},['receipt-japanese-yen']={16898613699
    ,{48,48},{612,869}},rabbit={16898613699,{48,48},{869,355}},['scissors-square']={16898613699,{48,48},{869,808}},[
    'check-square']={16898612819,{48,48},{771,808}},['train-front-tunnel']={16898613869,{48,48},{771,404}},[
    'panel-left-dashed']={16898613613,{48,48},{661,967}},fish={16898613353,{48,48},{869,147}},slack={16898613777,{48,48},{0,
    918}},sliders={16898613777,{48,48},{404,771}},['message-circle-warning']={16898613613,{48,48},{771,612}},map={
    16898613613,{48,48},{306,771}},route={16898613699,{48,48},{404,918}},['arrow-up-left']={16898612629,{48,48},{661,869}},
    award={16898612629,{48,48},{918,661}},['message-square-plus']={16898613613,{48,48},{49,869}},['unfold-horizontal']={
    16898613869,{48,48},{355,869}},['area-chart']={16898612629,{48,48},{869,98}},['music-4']={16898613613,{48,48},{306,967}}
    ,['shield-x']={16898613777,{48,48},{514,820}},['plane-landing']={16898613699,{48,48},{771,147}},['disc-3']={16898613044,
    {48,48},{771,857}},['columns-4']={16898613044,{48,48},{710,771}},['archive-x']={16898612629,{48,48},{967,0}},[
    'square-dashed-kanban']={16898613777,{48,48},{98,918}},['users-2']={16898613869,{48,48},{612,918}},['shield-off']={
    16898613777,{48,48},{820,514}},compass={16898613044,{48,48},{514,967}},vegan={16898613869,{48,48},{967,355}},[
    'message-circle-plus']={16898613613,{48,48},{257,869}},['stop-circle']={16898613777,{48,48},{453,918}},nut={16898613613,
    {48,48},{967,355}},search={16898613699,{48,48},{918,857}},files={16898613353,{48,48},{771,710}},['send-to-back']={
    16898613699,{48,48},{820,955}},['alarm-clock']={16898612629,{48,48},{257,820}},['shopping-basket']={16898613777,{48,48},
    {0,869}},send={16898613699,{48,48},{967,857}},['chevron-left-square']={16898612819,{48,48},{453,918}},['terminal-square'
    ]={16898613869,{48,48},{0,820}},wifi={16898613869,{48,48},{869,808}},['skip-back']={16898613777,{48,48},{147,771}},[
    'wrap-text']={16898613869,{48,48},{869,857}},['file-scan']={16898613353,{48,48},{820,147}},['message-square-dashed']={
    16898613613,{48,48},{918,0}},trophy={16898613869,{48,48},{820,147}},umbrella={16898613869,{48,48},{869,355}},touchpad={
    16898613869,{48,48},{49,869}},['clipboard-copy']={16898613044,{48,48},{820,563}},pentagon={16898613699,{48,48},{771,306}
    },['arrow-up-from-line']={16898612629,{48,48},{820,710}},['circle-chevron-up']={16898613044,{48,48},{771,0}},worm={
    16898613869,{48,48},{918,808}},['lamp-desk']={16898613509,{48,48},{355,918}},['circle-arrow-up']={16898612819,{48,48},{
    967,857}},zap={16898613869,{48,48},{918,906}},boxes={16898612819,{48,48},{196,771}},['swiss-franc']={16898613777,{48,48}
    ,{820,857}},['move-left']={16898613613,{48,48},{98,918}},['chevron-up']={16898612819,{48,48},{710,918}},instagram={
    16898613509,{48,48},{514,967}},['pen-tool']={16898613699,{48,48},{820,0}},['pencil-ruler']={16898613699,{48,48},{0,820}}
    ,['grid-2x2']={16898613509,{48,48},{771,98}},['arrow-big-down-dash']={16898612629,{48,48},{771,196}},['clipboard-edit']=
    {16898613044,{48,48},{771,612}},mic={16898613613,{48,48},{820,612}},['file-minus-2']={16898613353,{48,48},{869,563}},
    gitlab={16898613509,{48,48},{820,257}},['rotate-3d']={16898613699,{48,48},{147,918}},['spell-check']={16898613777,{48,48
    },{196,771}},popcorn={16898613699,{48,48},{612,820}},blocks={16898612819,{48,48},{49,820}},['washing-machine']={
    16898613869,{48,48},{918,710}},siren={16898613777,{48,48},{771,147}},['cloud-sun']={16898613044,{48,48},{0,967}},circle=
    {16898613044,{48,48},{771,355}},['shield-alert']={16898613777,{48,48},{49,771}},rainbow={16898613699,{48,48},{918,563}},
    ['separator-vertical']={16898613699,{48,48},{869,955}},ampersands={16898612629,{48,48},{355,820}},['user-search']={
    16898613869,{48,48},{918,612}},fence={16898613353,{48,48},{98,771}},['square-user-round']={16898613777,{48,48},{355,967}
    },sunrise={16898613777,{48,48},{453,967}},strikethrough={16898613777,{48,48},{869,759}},['calendar-days']={16898612819,{
    48,48},{869,147}},['dollar-sign']={16898613044,{48,48},{820,857}},['message-square-quote']={16898613613,{48,48},{0,918}}
    ,['list-minus']={16898613509,{48,48},{820,808}},['cloud-hail']={16898613044,{48,48},{967,0}},upload={16898613869,{48,48}
    ,{612,869}},['app-window-mac']={16898612629,{48,48},{661,771}},ellipsis={16898613353,{48,48},{771,49}},['copy-check']={
    16898613044,{48,48},{453,820}},history={16898613509,{48,48},{869,98}},satellite={16898613699,{48,48},{147,967}},[
    'bookmark-plus']={16898612819,{48,48},{612,820}},['folder-key']={16898613353,{48,48},{355,967}},['lamp-ceiling']={
    16898613509,{48,48},{404,869}},['circle-power']={16898613044,{48,48},{820,49}},hourglass={16898613509,{48,48},{49,918}},
    keyboard={16898613509,{48,48},{453,820}},triangle={16898613869,{48,48},{869,98}},['layers-2']={16898613509,{48,48},{196,
    869}},['battery-full']={16898612629,{48,48},{967,808}},['user-minus']={16898613869,{48,48},{49,967}},['x-octagon']={
    16898613869,{48,48},{967,808}},['folder-tree']={16898613353,{48,48},{967,404}},command={16898613044,{48,48},{563,918}},[
    'badge-dollar-sign']={16898612629,{48,48},{918,196}},['align-start-vertical']={16898612629,{48,48},{820,98}},[
    'chevrons-down']={16898612819,{48,48},{967,196}},['bluetooth-off']={16898612819,{48,48},{869,257}},cannabis={16898612819
    ,{48,48},{710,820}},book={16898612819,{48,48},{820,612}},hammer={16898613509,{48,48},{306,820}},['circle-minus']={
    16898613044,{48,48},{771,306}},['audio-waveform']={16898612629,{48,48},{967,612}},['moon-star']={16898613613,{48,48},{
    355,869}},['arrow-right']={16898612629,{48,48},{453,820}},sparkle={16898613777,{48,48},{967,0}},wand={16898613869,{48,48
    },{404,967}},['calendar-minus-2']={16898612819,{48,48},{147,869}},['copy-minus']={16898613044,{48,48},{404,869}},[
    'folder-input']={16898613353,{48,48},{453,869}},['book-image']={16898612819,{48,48},{771,147}},shirt={16898613777,{48,48
    },{98,771}},['server-off']={16898613699,{48,48},{967,955}},['move-up']={16898613613,{48,48},{869,404}},['plug-2']={
    16898613699,{48,48},{869,306}},radio={16898613699,{48,48},{306,918}},brackets={16898612819,{48,48},{98,869}},[
    'calendar-heart']={16898612819,{48,48},{196,820}},['list-ordered']={16898613509,{48,48},{710,918}},['mic-off']={
    16898613613,{48,48},{918,514}},['arrow-big-left']={16898612629,{48,48},{98,869}},['square-split-horizontal']={
    16898613777,{48,48},{918,404}},['tree-deciduous']={16898613869,{48,48},{869,563}},['sun-snow']={16898613777,{48,48},{196
    ,967}},['user-2']={16898613869,{48,48},{514,967}},['help-circle']={16898613509,{48,48},{563,869}},['clock-2']={
    16898613044,{48,48},{771,404}},['calendar-fold']={16898612819,{48,48},{820,196}},['fish-off']={16898613353,{48,48},{967,
    49}},baby={16898612629,{48,48},{771,808}},leaf={16898613509,{48,48},{918,661}},['fold-vertical']={16898613353,{48,48},{
    661,869}},hop={16898613509,{48,48},{196,771}},paperclip={16898613613,{48,48},{918,857}},cigarette={16898612819,{48,48},{
    967,759}},minus={16898613613,{48,48},{771,196}},['smile-plus']={16898613777,{48,48},{918,514}},['chevron-right-circle']=
    {16898612819,{48,48},{967,661}},['star-off']={16898613777,{48,48},{612,967}},['git-pull-request-closed']={16898613509,{
    48,48},{771,514}},['badge-check']={16898612629,{48,48},{967,147}},['test-tube-2']={16898613869,{48,48},{771,306}},[
    'kanban-square']={16898613509,{48,48},{98,918}},['plug-zap']={16898613699,{48,48},{771,404}},['heading-4']={16898613509,
    {48,48},{820,355}},['git-pull-request-create']={16898613509,{48,48},{820,0}},['replace-all']={16898613699,{48,48},{771,
    759}},['receipt-swiss-franc']={16898613699,{48,48},{967,49}},['square-dashed-bottom-code']={16898613777,{48,48},{196,820
    }},['clock-7']={16898613044,{48,48},{918,514}},['scan-text']={16898613699,{48,48},{661,967}},['shower-head']={
    16898613777,{48,48},{771,355}},['equal-not']={16898613353,{48,48},{49,771}},['move-down']={16898613613,{48,48},{196,820}
    },['ticket-slash']={16898613869,{48,48},{820,563}},ruler={16898613699,{48,48},{710,869}},['circle-user-round']={
    16898613044,{48,48},{0,869}},subscript={16898613777,{48,48},{820,808}},['alarm-minus']={16898612629,{48,48},{820,514}},[
    'layout-grid']={16898613509,{48,48},{918,404}},cog={16898613044,{48,48},{918,563}},dog={16898613044,{48,48},{869,808}},
    swords={16898613777,{48,48},{967,759}},['panel-right-dashed']={16898613613,{48,48},{967,710}},['ship-wheel']={
    16898613777,{48,48},{820,49}},bot={16898612819,{48,48},{869,98}},['trash-2']={16898613869,{48,48},{257,918}},[
    'chevron-down-square']={16898612819,{48,48},{918,196}},dot={16898613044,{48,48},{918,808}},['file-symlink']={16898613353
    ,{48,48},{967,257}},['clipboard-paste']={16898613044,{48,48},{514,869}},plug={16898613699,{48,48},{404,771}},[
    'book-heart']={16898612819,{48,48},{820,98}},['circle-parking']={16898613044,{48,48},{820,514}},['volume-1']={
    16898613869,{48,48},{820,759}},['circle-chevron-right']={16898612819,{48,48},{967,955}},speaker={16898613777,{48,48},{
    869,98}},timer={16898613869,{48,48},{918,0}},forward={16898613353,{48,48},{771,857}},['file-up']={16898613353,{48,48},{
    453,771}},['between-vertical-start']={16898612819,{48,48},{820,514}},database={16898613044,{48,48},{710,869}},[
    'panel-right']={16898613613,{48,48},{820,857}},['log-out']={16898613509,{48,48},{820,955}},['git-branch-plus']={
    16898613353,{48,48},{967,857}},['clipboard-minus']={16898613044,{48,48},{563,820}},['file-text']={16898613353,{48,48},{
    869,355}},['arrow-right-circle']={16898612629,{48,48},{49,967}},['table-rows-split']={16898613777,{48,48},{869,906}},
    watch={16898613869,{48,48},{869,759}},['cloud-upload']={16898613044,{48,48},{967,257}},banknote={16898612629,{48,48},{
    453,967}},['folder-up']={16898613353,{48,48},{918,453}},['list-checks']={16898613509,{48,48},{404,967}},bug={16898612819
    ,{48,48},{257,967}},['circle-chevron-left']={16898612819,{48,48},{918,955}},['arrow-down']={16898612629,{48,48},{967,49}
    },['arrow-up-down']={16898612629,{48,48},{918,612}},['file-audio']={16898613353,{48,48},{771,355}},['whole-word']={
    16898613869,{48,48},{967,710}},monitor={16898613613,{48,48},{404,820}},['flag-off']={16898613353,{48,48},{820,196}},[
    'align-right']={16898612629,{48,48},{918,0}},['circle-stop']={16898613044,{48,48},{49,820}},infinity={16898613509,{48,48
    },{661,820}},['arrow-big-down']={16898612629,{48,48},{196,771}},['circle-parking-off']={16898613044,{48,48},{257,820}},[
    'calendar-x-2']={16898612819,{48,48},{453,820}},['user-plus']={16898613869,{48,48},{918,355}},['move-diagonal-2']={
    16898613613,{48,48},{967,49}},['gallery-horizontal-end']={16898613353,{48,48},{967,710}},['panel-top-dashed']={
    16898613613,{48,48},{710,967}},['tram-front']={16898613869,{48,48},{306,869}},podcast={16898613699,{48,48},{820,612}},[
    'image-minus']={16898613509,{48,48},{771,453}},['flip-vertical-2']={16898613353,{48,48},{967,563}},github={16898613509,{
    48,48},{0,820}},pocket={16898613699,{48,48},{869,563}},printer={16898613699,{48,48},{196,771}},['megaphone-off']={
    16898613613,{48,48},{514,820}},['file-bar-chart-2']={16898613353,{48,48},{869,514}},['arrow-big-right']={16898612629,{48
    ,48},{0,967}},replace={16898613699,{48,48},{710,820}},['toy-brick']={16898613869,{48,48},{918,257}},[
    'square-chevron-down']={16898613777,{48,48},{514,967}},['dice-1']={16898613044,{48,48},{147,967}},['scan-search']={
    16898613699,{48,48},{710,918}},['sticky-note']={16898613777,{48,48},{918,453}},['shield-check']={16898613777,{48,48},{
    820,257}},['hand-metal']={16898613509,{48,48},{771,612}},['x-circle']={16898613869,{48,48},{771,955}},['spell-check-2']=
    {16898613777,{48,48},{771,196}},['minus-square']={16898613613,{48,48},{820,147}},['box-select']={16898612819,{48,48},{
    820,147}},sprout={16898613777,{48,48},{918,306}},waypoints={16898613869,{48,48},{771,857}},['ice-cream-cone']={
    16898613509,{48,48},{918,306}},['text-quote']={16898613869,{48,48},{514,820}},wind={16898613869,{48,48},{820,857}},[
    'layout-panel-left']={16898613509,{48,48},{453,869}},['circle-percent']={16898613044,{48,48},{563,771}},[
    'circle-arrow-out-down-right']={16898612819,{48,48},{967,808}},['square-x']={16898613777,{48,48},{918,661}},italic={
    16898613509,{48,48},{967,49}},['step-forward']={16898613777,{48,48},{196,918}},['a-arrow-down']={16898612629,{48,48},{
    771,0}},container={16898613044,{48,48},{967,306}},sticker={16898613777,{48,48},{967,404}},['parking-circle-off']={
    16898613613,{48,48},{820,955}},import={16898613509,{48,48},{967,514}},vault={16898613869,{48,48},{98,967}},[
    'square-terminal']={16898613777,{48,48},{404,918}},['file-music']={16898613353,{48,48},{771,661}},beef={16898612819,{48,
    48},{0,771}},['route-off']={16898613699,{48,48},{453,869}},['timer-reset']={16898613869,{48,48},{514,869}},[
    'monitor-stop']={16898613613,{48,48},{820,404}},smile={16898613777,{48,48},{869,563}},['signpost-big']={16898613777,{48,
    48},{869,49}},['folder-lock']={16898613353,{48,48},{967,612}},['square-percent']={16898613777,{48,48},{661,869}},[
    'navigation-off']={16898613613,{48,48},{820,710}},['arrow-left']={16898612629,{48,48},{98,918}},['car-taxi-front']={
    16898612819,{48,48},{967,98}},laugh={16898613509,{48,48},{869,196}},['x-square']={16898613869,{48,48},{918,857}},[
    'step-back']={16898613777,{48,48},{918,196}},equal={16898613353,{48,48},{0,820}},megaphone={16898613613,{48,48},{869,0}}
    ,['calendar-x']={16898612819,{48,48},{404,869}},egg={16898613353,{48,48},{514,771}},['video-off']={16898613869,{48,48},{
    404,918}},['japanese-yen']={16898613509,{48,48},{820,196}},library={16898613509,{48,48},{710,869}},['file-terminal']={
    16898613353,{48,48},{918,306}},quote={16898613699,{48,48},{918,306}},accessibility={16898612629,{48,48},{257,771}},[
    'square-library']={16898613777,{48,48},{355,918}},salad={16898613699,{48,48},{967,147}},['tally-2']={16898613869,{48,48}
    ,{771,0}},sheet={16898613777,{48,48},{820,0}},['circle-check-big']={16898612819,{48,48},{918,906}},['map-pinned']={
    16898613613,{48,48},{771,306}},['corner-down-left']={16898613044,{48,48},{771,759}},dribbble={16898613044,{48,48},{918,
    857}},['pilcrow-square']={16898613699,{48,48},{771,612}},['lamp-wall-up']={16898613509,{48,48},{918,612}},['book-dashed'
    ]={16898612819,{48,48},{514,869}},['unfold-vertical']={16898613869,{48,48},{306,918}},['tree-pine']={16898613869,{48,48}
    ,{771,661}},['receipt-indian-rupee']={16898613699,{48,48},{661,820}},['check-circle-2']={16898612819,{48,48},{918,661}},
    ['flask-conical']={16898613353,{48,48},{453,820}},['package-search']={16898613613,{48,48},{612,967}},columns={
    16898613044,{48,48},{661,820}},['folder-sync']={16898613353,{48,48},{147,967}},fingerprint={16898613353,{48,48},{563,918
    }},['arrow-up-narrow-wide']={16898612629,{48,48},{612,918}},frame={16898613353,{48,48},{710,918}},['clock-12']={
    16898613044,{48,48},{820,355}},images={16898613509,{48,48},{257,967}},lollipop={16898613509,{48,48},{967,857}},[
    'folder-root']={16898613353,{48,48},{612,967}},['arrow-left-circle']={16898612629,{48,48},{918,98}},['lamp-floor']={
    16898613509,{48,48},{306,967}},image={16898613509,{48,48},{306,918}},['baggage-claim']={16898612629,{48,48},{967,196}},
    bike={16898612819,{48,48},{771,563}},option={16898613613,{48,48},{355,967}},['scroll-text']={16898613699,{48,48},{967,
    759}},['toggle-right']={16898613869,{48,48},{820,98}},['ferris-wheel']={16898613353,{48,48},{49,820}},['camera-off']={
    16898612819,{48,48},{306,967}},['function-square']={16898613353,{48,48},{453,967}},group={16898613509,{48,48},{820,306}}
    ,codesandbox={16898613044,{48,48},{257,967}},['message-circle-question']={16898613613,{48,48},{869,514}},['tent-tree']={
    16898613869,{48,48},{771,49}},['rectangle-horizontal']={16898613699,{48,48},{196,820}},subtitles={16898613777,{48,48},{
    771,857}},mail={16898613613,{48,48},{820,0}},['brain-cog']={16898612819,{48,48},{0,967}},['hand-platter']={16898613509,{
    48,48},{612,771}},club={16898613044,{48,48},{771,453}},twitch={16898613869,{48,48},{49,918}},pipette={16898613699,{48,48
    },{869,49}},user={16898613869,{48,48},{661,869}},['align-vertical-space-around']={16898612629,{48,48},{869,306}},[
    'test-tubes']={16898613869,{48,48},{820,514}},wheat={16898613869,{48,48},{453,967}},['axis-3d']={16898612629,{48,48},{
    820,759}},folders={16898613353,{48,48},{967,661}},diff={16898613044,{48,48},{869,759}},puzzle={16898613699,{48,48},{49,
    918}},['package-2']={16898613613,{48,48},{869,710}},indent={16898613509,{48,48},{771,710}},tangent={16898613869,{48,48},
    {771,514}},['power-circle']={16898613699,{48,48},{967,0}},['badge-pound-sterling']={16898612629,{48,48},{869,759}},[
    'mail-minus']={16898613509,{48,48},{967,955}},['circle-slash']={16898613044,{48,48},{98,771}},['app-window']={
    16898612629,{48,48},{612,820}},['move-down-right']={16898613613,{48,48},{820,196}},['parking-square-off']={16898613613,{
    48,48},{869,955}},['clipboard-pen']={16898613044,{48,48},{869,49}},['notepad-text']={16898613613,{48,48},{147,918}},[
    'signal-low']={16898613777,{48,48},{612,771}},home={16898613509,{48,48},{820,147}},list={16898613509,{48,48},{869,808}},
    plus={16898613699,{48,48},{257,918}},['square-arrow-right']={16898613777,{48,48},{918,563}},[
    'scissors-square-dashed-bottom']={16898613699,{48,48},{918,759}},['remove-formatting']={16898613699,{48,48},{967,563}},[
    'bookmark-check']={16898612819,{48,48},{771,661}},['send-horizontal']={16898613699,{48,48},{869,906}},[
    'chevrons-left-right']={16898612819,{48,48},{196,967}},['folder-kanban']={16898613353,{48,48},{404,918}},['a-arrow-up']=
    {16898612629,{48,48},{0,771}},['list-restart']={16898613509,{48,48},{967,196}},['cloud-moon']={16898613044,{48,48},{820,
    147}},['book-audio']={16898612819,{48,48},{771,612}},['vibrate-off']={16898613869,{48,48},{869,453}},['mail-check']={
    16898613509,{48,48},{918,955}},['panel-top-inactive']={16898613613,{48,48},{967,759}},['file-type-2']={16898613353,{48,
    48},{820,404}},['file-code']={16898613353,{48,48},{869,49}},donut={16898613044,{48,48},{771,906}},['list-todo']={
    16898613509,{48,48},{967,453}},dna={16898613044,{48,48},{967,710}},['monitor-down']={16898613613,{48,48},{98,869}},[
    'cassette-tape']={16898612819,{48,48},{918,404}},['battery-low']={16898612629,{48,48},{918,857}},flashlight={16898613353
    ,{48,48},{869,404}},wine={16898613869,{48,48},{710,967}},signpost={16898613777,{48,48},{820,98}},['creative-commons']={
    16898613044,{48,48},{147,918}},['globe-2']={16898613509,{48,48},{257,820}},landmark={16898613509,{48,48},{771,759}},[
    'map-pin']={16898613613,{48,48},{820,257}},['clipboard-x']={16898613044,{48,48},{98,820}},loader={16898613509,{48,48},{
    710,967}},bold={16898612819,{48,48},{355,771}},['dice-2']={16898613044,{48,48},{967,404}},['file-type']={16898613353,{48
    ,48},{771,453}},utensils={16898613869,{48,48},{869,196}},beer={16898612819,{48,48},{257,771}},['file-video-2']={
    16898613353,{48,48},{404,820}},['chef-hat']={16898612819,{48,48},{661,918}},rocket={16898613699,{48,48},{918,147}},bird=
    {16898612819,{48,48},{869,0}},['file-x']={16898613353,{48,48},{869,612}},['move-diagonal']={16898613613,{48,48},{918,98}
    },['folder-minus']={16898613353,{48,48},{918,661}},['door-closed']={16898613044,{48,48},{710,967}},[
    'bluetooth-connected']={16898612819,{48,48},{0,869}},['layout-template']={16898613509,{48,48},{355,967}},['air-vent']={
    16898612629,{48,48},{820,0}},['rows-2']={16898613699,{48,48},{967,612}},['pen-square']={16898613699,{48,48},{514,771}},[
    'panel-bottom-close']={16898613613,{48,48},{967,661}},['hand-heart']={16898613509,{48,48},{869,514}},['file-code-2']={
    16898613353,{48,48},{918,0}},['arrow-down-wide-narrow']={16898612629,{48,48},{563,918}},['clock-10']={16898613044,{48,48
    },{918,257}},drumstick={16898613044,{48,48},{869,955}},['disc-2']={16898613044,{48,48},{820,808}},['skip-forward']={
    16898613777,{48,48},{98,820}},skull={16898613777,{48,48},{49,869}},['chevron-left']={16898612819,{48,48},{404,967}},[
    'split-square-vertical']={16898613777,{48,48},{49,918}},snowflake={16898613777,{48,48},{771,661}},key={16898613509,{48,
    48},{869,404}},['clock-11']={16898613044,{48,48},{869,306}},['sliders-horizontal']={16898613777,{48,48},{820,355}},[
    'ticket-plus']={16898613869,{48,48},{869,514}},['square-dashed-bottom']={16898613777,{48,48},{147,869}},['mic-vocal']={
    16898613613,{48,48},{869,563}},['activity-square']={16898612629,{48,48},{771,514}},['monitor-pause']={16898613613,{48,48
    },{0,967}},['book-open-check']={16898612819,{48,48},{918,257}},projector={16898613699,{48,48},{147,820}},['lasso-select'
    ]={16898613509,{48,48},{967,98}},['folder-open-dot']={16898613353,{48,48},{869,710}},['align-justify']={16898612629,{48,
    48},{563,820}},['log-in']={16898613509,{48,48},{869,906}},tag={16898613777,{48,48},{967,906}},bus={16898612819,{48,48},{
    820,661}},['locate-fixed']={16898613509,{48,48},{967,759}},['bed-single']={16898612629,{48,48},{967,955}},['dice-4']={
    16898613044,{48,48},{453,918}},['file-spreadsheet']={16898613353,{48,48},{49,918}},['sun-dim']={16898613777,{48,48},{710
    ,918}},['clipboard-list']={16898613044,{48,48},{612,771}},gamepad={16898613353,{48,48},{967,759}},['contact-round']={
    16898613044,{48,48},{98,918}},['align-horizontal-space-around']={16898612629,{48,48},{771,612}},['music-2']={16898613613
    ,{48,48},{404,869}},['hard-hat']={16898613509,{48,48},{771,147}},['file-badge']={16898613353,{48,48},{257,869}},[
    'battery-warning']={16898612629,{48,48},{820,955}},rows={16898613699,{48,48},{820,759}},['arrow-down-from-line']={
    16898612629,{48,48},{404,820}},['rows-4']={16898613699,{48,48},{869,710}},biohazard={16898612819,{48,48},{514,820}},[
    'book-up']={16898612819,{48,48},{257,918}},['heading-6']={16898613509,{48,48},{404,771}},['scale-3d']={16898613699,{48,
    48},{453,918}},['chevron-down-circle']={16898612819,{48,48},{967,147}},['mail-x']={16898613613,{48,48},{514,771}},[
    'square-dashed-mouse-pointer']={16898613777,{48,48},{49,967}},['user-cog']={16898613869,{48,48},{147,869}},[
    'satellite-dish']={16898613699,{48,48},{196,918}},['alarm-clock-minus']={16898612629,{48,48},{820,257}},pizza={
    16898613699,{48,48},{820,98}},['pc-case']={16898613699,{48,48},{257,771}},['move-down-left']={16898613613,{48,48},{869,
    147}},school={16898613699,{48,48},{453,967}},orbit={16898613613,{48,48},{967,612}},['file-minus']={16898613353,{48,48},{
    820,612}},['rotate-ccw']={16898613699,{48,48},{967,355}},['align-horizontal-justify-center']={16898612629,{48,48},{257,
    869}},['phone-incoming']={16898613699,{48,48},{820,49}},antenna={16898612629,{48,48},{869,563}},['memory-stick']={
    16898613613,{48,48},{771,98}},['scan-eye']={16898613699,{48,48},{869,759}},['align-center-vertical']={16898612629,{48,48
    },{49,820}},['square-check']={16898613777,{48,48},{563,918}},['align-end-horizontal']={16898612629,{48,48},{869,257}},[
    'message-square-off']={16898613613,{48,48},{98,820}},['folder-open']={16898613353,{48,48},{820,759}},['contact-2']={
    16898613044,{48,48},{147,869}},['parking-circle']={16898613613,{48,48},{967,857}},['menu-square']={16898613613,{48,48},{
    98,771}},['hand-coins']={16898613509,{48,48},{257,869}},['message-circle-code']={16898613613,{48,48},{869,257}},[
    'arrow-up-wide-narrow']={16898612629,{48,48},{147,918}},['copy-x']={16898613044,{48,48},{967,563}},clock={16898613044,{
    48,48},{771,661}},['file-pen']={16898613353,{48,48},{563,869}},['git-compare-arrows']={16898613353,{48,48},{918,955}},[
    'square-arrow-down-right']={16898613777,{48,48},{771,453}},joystick={16898613509,{48,48},{196,820}},[
    'align-vertical-space-between']={16898612629,{48,48},{820,355}},['file-pie-chart']={16898613353,{48,48},{514,918}},gem={
    16898613353,{48,48},{918,857}},['calendar-plus']={16898612819,{48,48},{918,355}},['bell-electric']={16898612819,{48,48},
    {514,771}},['arrow-down-z-a']={16898612629,{48,48},{514,967}},bath={16898612629,{48,48},{820,906}},anvil={16898612629,{
    48,48},{820,612}},['unlink-2']={16898613869,{48,48},{918,563}},['archive-restore']={16898612629,{48,48},{514,918}},
    archive={16898612629,{48,48},{918,49}},['folder-check']={16898613353,{48,48},{563,967}},['arrow-big-left-dash']={
    16898612629,{48,48},{147,820}},['book-key']={16898612819,{48,48},{147,771}},ribbon={16898613699,{48,48},{967,98}},[
    'package-open']={16898613613,{48,48},{710,869}},['arrow-down-0-1']={16898612629,{48,48},{869,355}},['library-big']={
    16898613509,{48,48},{820,759}},['file-json']={16898613353,{48,48},{771,404}},['arrow-down-a-z']={16898612629,{48,48},{
    771,453}},['arrow-down-left']={16898612629,{48,48},{257,967}},['square-scissors']={16898613777,{48,48},{147,918}},[
    'move-up-left']={16898613613,{48,48},{967,306}},['arrow-down-up']={16898612629,{48,48},{612,869}},['folder-heart']={
    16898613353,{48,48},{869,453}},['gauge-circle']={16898613353,{48,48},{820,906}},percent={16898613699,{48,48},{771,563}},
    ['arrow-up-1-0']={16898612629,{48,48},{355,918}},['arrow-up-a-z']={16898612629,{48,48},{306,967}},['circle-arrow-right']
    ={16898612819,{48,48},{820,955}},['panel-bottom-inactive']={16898613613,{48,48},{869,759}},['arrow-up']={16898612629,{48
    ,48},{967,355}},asterisk={16898612629,{48,48},{869,453}},['gallery-vertical']={16898613353,{48,48},{771,906}},[
    'swatch-book']={16898613777,{48,48},{869,808}},['receipt-cent']={16898613699,{48,48},{771,710}},['audio-lines']={
    16898612629,{48,48},{355,967}},['folder-archive']={16898613353,{48,48},{612,918}},['folder-symlink']={16898613353,{48,48
    },{196,918}},['columns-3']={16898613044,{48,48},{771,710}},ban={16898612629,{48,48},{196,967}},['message-square-x']={
    16898613613,{48,48},{404,771}},['paint-roller']={16898613613,{48,48},{147,967}},['folder-search-2']={16898613353,{48,48}
    ,{967,147}},fan={16898613353,{48,48},{869,0}},['badge-euro']={16898612629,{48,48},{196,918}},['badge-info']={16898612629
    ,{48,48},{918,453}},['building-2']={16898612819,{48,48},{967,514}},square={16898613777,{48,48},{869,710}},medal={
    16898613613,{48,48},{563,771}},cake={16898612819,{48,48},{612,869}},['cloud-rain']={16898613044,{48,48},{147,820}},[
    'maximize-2']={16898613613,{48,48},{820,514}},shell={16898613777,{48,48},{771,49}},wrench={16898613869,{48,48},{820,906}
    },badge={16898612629,{48,48},{661,967}},codepen={16898613044,{48,48},{306,918}},['corner-right-down']={16898613044,{48,
    48},{563,967}},['flag-triangle-right']={16898613353,{48,48},{147,869}},network={16898613613,{48,48},{710,820}},[
    'bar-chart-3']={16898612629,{48,48},{918,759}},bell={16898612819,{48,48},{820,257}},['bar-chart']={16898612629,{48,48},{
    967,759}},ratio={16898613699,{48,48},{820,661}},['square-chevron-up']={16898613777,{48,48},{869,147}},['brick-wall']={
    16898612819,{48,48},{918,306}},['user-check']={16898613869,{48,48},{918,98}},proportions={16898613699,{48,48},{98,869}},
    ['alert-octagon']={16898612629,{48,48},{820,49}},plane={16898613699,{48,48},{98,820}},['webhook-off']={16898613869,{48,
    48},{661,967}},['thermometer-sun']={16898613869,{48,48},{0,869}},['square-arrow-left']={16898613777,{48,48},{404,820}},[
    'mouse-pointer']={16898613613,{48,48},{612,869}},heart={16898613509,{48,48},{661,771}},['test-tube-diagonal']={
    16898613869,{48,48},{306,771}},['briefcase-medical']={16898612819,{48,48},{820,404}},['align-vertical-distribute-start']
    ={16898612629,{48,48},{98,820}},mailbox={16898613613,{48,48},{771,49}},['bell-off']={16898612819,{48,48},{771,49}},
    binary={16898612819,{48,48},{563,771}},['book-open-text']={16898612819,{48,48},{869,306}},split={16898613777,{48,48},{0,
    967}},twitter={16898613869,{48,48},{0,967}},calculator={16898612819,{48,48},{563,918}},forklift={16898613353,{48,48},{
    869,759}},bluetooth={16898612819,{48,48},{771,355}},folder={16898613353,{48,48},{404,967}},['square-kanban']={
    16898613777,{48,48},{404,869}},['message-square-diff']={16898613613,{48,48},{869,49}},['square-sigma']={16898613777,{48,
    48},{98,967}},['alarm-plus']={16898612629,{48,48},{771,563}},star={16898613777,{48,48},{967,147}},['rotate-ccw-square']=
    {16898613699,{48,48},{98,967}},castle={16898612819,{48,48},{453,869}},['book-down']={16898612819,{48,48},{918,0}},[
    'file-volume-2']={16898613353,{48,48},{306,918}},['book-headphones']={16898612819,{48,48},{869,49}},power={16898613699,{
    48,48},{820,147}},album={16898612629,{48,48},{514,820}},['book-marked']={16898612819,{48,48},{49,869}},['book-open']={
    16898612819,{48,48},{820,355}},['file-box']={16898613353,{48,48},{771,612}},['book-text']={16898612819,{48,48},{404,771}
    },telescope={16898613869,{48,48},{820,0}},['glass-water']={16898613509,{48,48},{771,306}},filter={16898613353,{48,48},{
    612,869}},glasses={16898613509,{48,48},{306,771}},['piggy-bank']={16898613699,{48,48},{820,563}},['book-type']={
    16898612819,{48,48},{355,820}},cuboid={16898613044,{48,48},{355,967}},['cloud-off']={16898613044,{48,48},{771,196}},[
    'check-check']={16898612819,{48,48},{967,612}},activity={16898612629,{48,48},{514,771}},axe={16898612629,{48,48},{869,
    710}},['plane-takeoff']={16898613699,{48,48},{147,771}},['book-x']={16898612819,{48,48},{869,563}},['cloud-rain-wind']={
    16898613044,{48,48},{196,771}},bookmark={16898612819,{48,48},{514,918}},['zoom-in']={16898613869,{48,48},{869,955}},[
    'square-pilcrow']={16898613777,{48,48},{563,967}},['file-axis-3d']={16898613353,{48,48},{355,771}},['receipt-euro']={
    16898613699,{48,48},{710,771}},['brain-circuit']={16898612819,{48,48},{49,918}},['briefcase-business']={16898612819,{48,
    48},{869,355}},['bug-play']={16898612819,{48,48},{306,918}},['tally-3']={16898613869,{48,48},{0,771}},['clipboard-type']
    ={16898613044,{48,48},{147,771}},brush={16898612819,{48,48},{404,820}},['tally-5']={16898613869,{48,48},{257,771}},[
    'cable-car']={16898612819,{48,48},{771,710}},cable={16898612819,{48,48},{710,771}},['calendar-check']={16898612819,{48,
    48},{967,49}},['user-square-2']={16898613869,{48,48},{869,661}},['calendar-minus']={16898612819,{48,48},{98,918}},[
    'calendar-plus-2']={16898612819,{48,48},{967,306}},linkedin={16898613509,{48,48},{453,918}},['life-buoy']={16898613509,{
    48,48},{661,918}},['calendar-search']={16898612819,{48,48},{820,453}},['circle-chevron-down']={16898612819,{48,48},{967,
    906}},['volume-2']={16898613869,{48,48},{771,808}},['battery-charging']={16898612629,{48,48},{771,955}},['russian-ruble'
    ]={16898613699,{48,48},{661,918}},['square-arrow-up-left']={16898613777,{48,48},{869,612}},['earth-lock']={16898613353,{
    48,48},{771,0}},footprints={16898613353,{48,48},{918,710}},hash={16898613509,{48,48},{147,771}},building={16898612819,{
    48,48},{918,563}},ear={16898613044,{48,48},{967,955}},caravan={16898612819,{48,48},{869,196}},carrot={16898612819,{48,48
    },{196,869}},cherry={16898612819,{48,48},{612,967}},['user-check-2']={16898613869,{48,48},{967,49}},['shield-plus']={
    16898613777,{48,48},{771,563}},moon={16898613613,{48,48},{306,918}},['bell-minus']={16898612819,{48,48},{820,0}},[
    'image-up']={16898613509,{48,48},{355,869}},['case-sensitive']={16898612819,{48,48},{98,967}},drum={16898613044,{48,48},
    {918,906}},['arrow-up-z-a']={16898612629,{48,48},{98,967}},sun={16898613777,{48,48},{967,453}},['gantt-chart-square']={
    16898613353,{48,48},{918,808}},['align-horizontal-justify-start']={16898612629,{48,48},{820,563}},['file-key']={
    16898613353,{48,48},{355,820}},['monitor-smartphone']={16898613613,{48,48},{918,306}},['move-3d']={16898613613,{48,48},{
    514,967}},['scissors-line-dashed']={16898613699,{48,48},{967,710}},['text-select']={16898613869,{48,48},{820,49}},[
    'case-lower']={16898612819,{48,48},{147,918}},['plus-circle']={16898613699,{48,48},{355,820}},['ticket-check']={
    16898613869,{48,48},{355,771}},pyramid={16898613699,{48,48},{0,967}},['chevron-last']={16898612819,{48,48},{967,404}},[
    'user-cog-2']={16898613869,{48,48},{196,820}},['refresh-cw-off']={16898613699,{48,48},{453,820}},piano={16898613699,{48,
    48},{771,355}},['picture-in-picture-2']={16898613699,{48,48},{306,820}},['user-round']={16898613869,{48,48},{967,563}},[
    'flower-2']={16898613353,{48,48},{869,661}},['chevron-up-square']={16898612819,{48,48},{771,857}},['chevrons-left']={
    16898612819,{48,48},{967,453}},['chevrons-right-left']={16898612819,{48,48},{453,967}},car={16898612819,{48,48},{918,147
    }},['keyboard-music']={16898613509,{48,48},{820,453}},['star-half']={16898613777,{48,48},{661,918}},mouse={16898613613,{
    48,48},{563,918}},lock={16898613509,{48,48},{918,857}},['pencil-line']={16898613699,{48,48},{49,771}},mails={16898613613
    ,{48,48},{49,771}},film={16898613353,{48,48},{710,771}},tablet={16898613777,{48,48},{918,906}},['circle-arrow-left']={
    16898612819,{48,48},{820,906}},pi={16898613699,{48,48},{820,306}},trash={16898613869,{48,48},{918,514}},dock={
    16898613044,{48,48},{918,759}},['hdmi-port']={16898613509,{48,48},{49,869}},['circle-arrow-out-up-left']={16898612819,{
    48,48},{918,857}},['case-upper']={16898612819,{48,48},{967,355}},['circle-arrow-out-up-right']={16898612819,{48,48},{869
    ,906}},tags={16898613777,{48,48},{918,955}},croissant={16898613044,{48,48},{967,355}},['circle-check']={16898612819,{48,
    48},{869,955}},bomb={16898612819,{48,48},{257,869}},diameter={16898613044,{48,48},{967,147}},['circle-dashed']={
    16898613044,{48,48},{0,771}},['bar-chart-big']={16898612629,{48,48},{820,857}},['upload-cloud']={16898613869,{48,48},{
    661,820}},['code-xml']={16898613044,{48,48},{404,820}},divide={16898613044,{48,48},{967,453}},grape={16898613509,{48,48}
    ,{820,49}},['play-square']={16898613699,{48,48},{0,918}},['party-popper']={16898613613,{48,48},{918,955}},[
    'circle-ellipsis']={16898613044,{48,48},{820,0}},file={16898613353,{48,48},{820,661}},['user-circle-2']={16898613869,{48
    ,48},{869,147}},truck={16898613869,{48,48},{771,196}},['cloud-sun-rain']={16898613044,{48,48},{49,918}},[
    'calendar-range']={16898612819,{48,48},{869,404}},contact={16898613044,{48,48},{49,967}},['zap-off']={16898613869,{48,48
    },{967,857}},['square-check-big']={16898613777,{48,48},{612,869}},['circle-user']={16898613044,{48,48},{869,257}},[
    'layout-panel-top']={16898613509,{48,48},{404,918}},['roller-coaster']={16898613699,{48,48},{196,869}},['laptop-minimal'
    ]={16898613509,{48,48},{612,918}},['table-properties']={16898613777,{48,48},{918,857}},['clipboard-check']={16898613044,
    {48,48},{869,514}},layout={16898613509,{48,48},{967,612}},['indent-decrease']={16898613509,{48,48},{869,612}},cookie={
    16898613044,{48,48},{869,404}},['message-square-more']={16898613613,{48,48},{147,771}},clipboard={16898613044,{48,48},{
    49,869}},euro={16898613353,{48,48},{771,306}},sparkles={16898613777,{48,48},{918,49}},['heart-off']={16898613509,{48,48}
    ,{820,612}},vibrate={16898613869,{48,48},{453,869}},['clock-3']={16898613044,{48,48},{404,771}},['move-horizontal']={
    16898613613,{48,48},{147,869}},['file-sliders']={16898613353,{48,48},{98,869}},frown={16898613353,{48,48},{967,196}},[
    'move-up-right']={16898613613,{48,48},{918,355}},['cup-soda']={16898613044,{48,48},{967,612}},['stretch-vertical']={
    16898613777,{48,48},{918,710}},['refresh-cw']={16898613699,{48,48},{404,869}},sword={16898613777,{48,48},{710,967}},[
    'cloud-drizzle']={16898613044,{48,48},{563,869}},['laptop-2']={16898613509,{48,48},{661,869}},earth={16898613353,{48,48}
    ,{0,771}},slice={16898613777,{48,48},{869,306}},['land-plot']={16898613509,{48,48},{820,710}},milk={16898613613,{48,48},
    {514,918}},['git-pull-request-draft']={16898613509,{48,48},{771,49}},crown={16898613044,{48,48},{404,918}},['wallet-2']=
    {16898613869,{48,48},{967,147}},settings={16898613777,{48,48},{771,257}},['rotate-cw-square']={16898613699,{48,48},{918,
    404}},atom={16898612629,{48,48},{404,918}},['package-x']={16898613613,{48,48},{967,147}},['bed-double']={16898612629,{48
    ,48},{918,955}},['ice-cream-bowl']={16898613509,{48,48},{967,257}},['circle-dot']={16898613044,{48,48},{514,771}},[
    'grip-horizontal']={16898613509,{48,48},{49,820}},cloudy={16898613044,{48,48},{869,355}},['text-cursor-input']={
    16898613869,{48,48},{771,563}},['folder-git-2']={16898613353,{48,48},{967,355}},['message-square-code']={16898613613,{48
    ,48},{514,869}},clover={16898613044,{48,48},{820,404}},['arrow-down-narrow-wide']={16898612629,{48,48},{967,514}},code={
    16898613044,{48,48},{355,869}},['user-x']={16898613869,{48,48},{710,820}},coins={16898613044,{48,48},{869,612}},dumbbell
    ={16898613044,{48,48},{967,906}},weight={16898613869,{48,48},{196,967}},['alert-triangle']={16898612629,{48,48},{771,98}
    },expand={16898613353,{48,48},{306,771}},scale={16898613699,{48,48},{404,967}},component={16898613044,{48,48},{967,49}},
    ['flashlight-off']={16898613353,{48,48},{918,355}},['panel-top-open']={16898613613,{48,48},{918,808}},computer={
    16898613044,{48,48},{918,98}},construction={16898613044,{48,48},{196,820}},notebook={16898613613,{48,48},{869,196}},[
    'power-square']={16898613699,{48,48},{869,98}},['copy-slash']={16898613044,{48,48},{306,967}},['square-menu']={
    16898613777,{48,48},{967,563}},['circle-play']={16898613044,{48,48},{514,820}},wallet={16898613869,{48,48},{147,967}},
    laptop={16898613509,{48,48},{563,967}},['scan-line']={16898613699,{48,48},{771,857}},['clock-4']={16898613044,{48,48},{
    355,820}},['square-arrow-up']={16898613777,{48,48},{771,710}},copyright={16898613044,{48,48},{820,710}},['chevron-down']
    ={16898612819,{48,48},{196,918}},['unlock-keyhole']={16898613869,{48,48},{820,661}},['clock-1']={16898613044,{48,48},{0,
    918}},['align-horizontal-distribute-start']={16898612629,{48,48},{306,820}},['arrow-down-to-line']={16898612629,{48,48},
    {661,820}},['mouse-pointer-2']={16898613613,{48,48},{820,661}},['refresh-ccw']={16898613699,{48,48},{820,453}},[
    'venetian-mask']={16898613869,{48,48},{918,404}},['calendar-check-2']={16898612819,{48,48},{514,967}},[
    'arrow-down-square']={16898612629,{48,48},{771,710}},spline={16898613777,{48,48},{147,820}},banana={16898612629,{48,48},
    {967,453}},['git-pull-request-create-arrow']={16898613509,{48,48},{514,771}},crosshair={16898613044,{48,48},{453,869}},[
    'list-video']={16898613509,{48,48},{967,710}},['arrow-right-left']={16898612629,{48,48},{918,355}},['bar-chart-4']={
    16898612629,{48,48},{869,808}},['dice-3']={16898613044,{48,48},{918,453}},['dice-5']={16898613044,{48,48},{404,967}},[
    'dice-6']={16898613044,{48,48},{967,661}},['square-plus']={16898613777,{48,48},{918,147}},['timer-off']={16898613869,{48
    ,48},{563,820}},['arrow-big-right-dash']={16898612629,{48,48},{49,918}},['radio-receiver']={16898613699,{48,48},{404,820
    }},shield={16898613777,{48,48},{869,0}},['square-equal']={16898613777,{48,48},{869,404}},backpack={16898612629,{48,48},{
    710,869}},download={16898613044,{48,48},{820,906}},['drafting-compass']={16898613044,{48,48},{771,955}},youtube={
    16898613869,{48,48},{820,955}},['file-plus-2']={16898613353,{48,48},{967,0}},['message-circle-more']={16898613613,{48,48
    },{355,771}},['arrow-down-right']={16898612629,{48,48},{820,661}},['loader-circle']={16898613509,{48,48},{771,906}},
    receipt={16898613699,{48,48},{869,147}},['egg-off']={16898613353,{48,48},{771,514}},bitcoin={16898612819,{48,48},{820,49
    }},['eye-off']={16898613353,{48,48},{820,514}},factory={16898613353,{48,48},{514,820}},['fast-forward']={16898613353,{48
    ,48},{820,49}},['image-off']={16898613509,{48,48},{453,771}},['file-audio-2']={16898613353,{48,48},{820,306}},braces={
    16898612819,{48,48},{147,820}},cone={16898613044,{48,48},{820,196}},['wand-sparkles']={16898613869,{48,48},{453,918}},[
    'square-chevron-right']={16898613777,{48,48},{918,98}},navigation={16898613613,{48,48},{771,759}},['file-check']={
    16898613353,{48,48},{563,820}},['file-cog']={16898613353,{48,48},{820,98}},['file-diff']={16898613353,{48,48},{771,147}}
    ,['file-digit']={16898613353,{48,48},{147,771}},['power-off']={16898613699,{48,48},{918,49}},[
    'align-vertical-distribute-center']={16898612629,{48,48},{771,147}},['tally-1']={16898613777,{48,48},{967,955}},
    ampersand={16898612629,{48,48},{404,771}},['line-chart']={16898613509,{48,48},{196,918}},['shopping-cart']={16898613777,
    {48,48},{869,257}},['align-vertical-justify-end']={16898612629,{48,48},{0,918}},eraser={16898613353,{48,48},{820,257}},[
    'alarm-smoke']={16898612629,{48,48},{563,771}},['file-line-chart']={16898613353,{48,48},{306,869}},['file-input']={
    16898613353,{48,48},{869,306}},['clock-8']={16898613044,{48,48},{869,563}},['server-cog']={16898613699,{48,48},{967,906}
    },['cloud-cog']={16898613044,{48,48},{661,771}},blend={16898612819,{48,48},{771,98}},['search-x']={16898613699,{48,48},{
    967,808}},['radio-tower']={16898613699,{48,48},{355,869}},['list-tree']={16898613509,{48,48},{453,967}},droplet={
    16898613044,{48,48},{820,955}},heater={16898613509,{48,48},{612,820}},eye={16898613353,{48,48},{771,563}},battery={
    16898612629,{48,48},{967,857}},lamp={16898613509,{48,48},{869,661}},['link-2-off']={16898613509,{48,48},{147,967}},[
    'panel-top']={16898613613,{48,48},{869,857}},['file-volume']={16898613353,{48,48},{257,967}},['file-x-2']={16898613353,{
    48,48},{918,563}},['circle-equal']={16898613044,{48,48},{771,49}},['flag-triangle-left']={16898613353,{48,48},{196,820}}
    ,flower={16898613353,{48,48},{820,710}},['fold-horizontal']={16898613353,{48,48},{710,820}},['folder-closed']={
    16898613353,{48,48},{918,147}},['folder-dot']={16898613353,{48,48},{196,869}},['arrow-up-right']={16898612629,{48,48},{
    918,147}},router={16898613699,{48,48},{355,967}},['leafy-green']={16898613509,{48,48},{869,710}},['message-square-dot']=
    {16898613613,{48,48},{820,98}},focus={16898613353,{48,48},{771,759}},copyleft={16898613044,{48,48},{869,661}},[
    'folder-x']={16898613353,{48,48},{453,918}},['form-input']={16898613353,{48,48},{820,808}},['minimize-2']={16898613613,{
    48,48},{967,0}},regex={16898613699,{48,48},{306,967}},['gallery-horizontal']={16898613353,{48,48},{918,759}},university=
    {16898613869,{48,48},{967,514}},['gallery-vertical-end']={16898613353,{48,48},{820,857}},['file-image']={16898613353,{48
    ,48},{918,257}},['at-sign']={16898612629,{48,48},{453,869}},palette={16898613613,{48,48},{453,918}},['user-plus-2']={
    16898613869,{48,48},{967,306}},['gallery-thumbnails']={16898613353,{48,48},{869,808}},['arrow-down-right-from-circle']={
    16898612629,{48,48},{918,563}},cpu={16898613044,{48,48},{196,869}},['split-square-horizontal']={16898613777,{48,48},{98,
    869}},['thumbs-down']={16898613869,{48,48},{820,306}},merge={16898613613,{48,48},{0,869}},ghost={16898613353,{48,48},{
    869,906}},['git-compare']={16898613353,{48,48},{967,955}},['git-fork']={16898613509,{48,48},{771,0}},hospital={
    16898613509,{48,48},{147,820}},['git-merge']={16898613509,{48,48},{771,257}},['folder-edit']={16898613353,{48,48},{98,
    967}},['thumbs-up']={16898613869,{48,48},{771,355}},globe={16898613509,{48,48},{771,563}},palmtree={16898613613,{48,48},
    {404,967}},['bug-off']={16898612819,{48,48},{355,869}},kanban={16898613509,{48,48},{49,967}},['thermometer-snowflake']={
    16898613869,{48,48},{49,820}},apple={16898612629,{48,48},{563,869}},['wine-off']={16898613869,{48,48},{771,906}},[
    'graduation-cap']={16898613509,{48,48},{869,0}},['hand-helping']={16898613509,{48,48},{820,563}},hand={16898613509,{48,
    48},{563,820}},['square-bottom-dashed-scissors']={16898613777,{48,48},{661,820}},stamp={16898613777,{48,48},{710,869}},[
    'candy-off']={16898612819,{48,48},{820,710}},['plug-zap-2']={16898613699,{48,48},{820,355}},['heading-2']={16898613509,{
    48,48},{918,257}},['square-activity']={16898613777,{48,48},{869,355}},['circle-gauge']={16898613044,{48,48},{0,820}},[
    'cigarette-off']={16898612819,{48,48},{710,967}},['arrow-up-0-1']={16898612629,{48,48},{404,869}},['message-circle']={
    16898613613,{48,48},{563,820}},['undo-2']={16898613869,{48,48},{771,453}},headset={16898613509,{48,48},{257,918}},[
    'heart-crack']={16898613509,{48,48},{918,514}},['git-branch']={16898613353,{48,48},{918,906}},shovel={16898613777,{48,48
    },{820,306}},share={16898613777,{48,48},{514,771}},['wallet-cards']={16898613869,{48,48},{918,196}},[
    'square-arrow-out-down-right']={16898613777,{48,48},{306,918}},grip={16898613509,{48,48},{869,257}},['monitor-speaker']=
    {16898613613,{48,48},{869,355}},save={16898613699,{48,48},{918,453}},['cloud-snow']={16898613044,{48,48},{98,869}},[
    'file-question']={16898613353,{48,48},{869,98}},['arrow-big-up-dash']={16898612629,{48,48},{967,257}},coffee={
    16898613044,{48,48},{967,514}},['image-down']={16898613509,{48,48},{820,404}},['beer-off']={16898612819,{48,48},{771,257
    }},['file-bar-chart']={16898613353,{48,48},{820,563}},['bar-chart-2']={16898612629,{48,48},{967,710}},[
    'lock-keyhole-open']={16898613509,{48,48},{820,906}},['chevrons-down-up']={16898612819,{48,48},{661,967}},[
    'clipboard-plus']={16898613044,{48,48},{820,98}},['monitor-up']={16898613613,{48,48},{771,453}},['list-end']={
    16898613509,{48,48},{918,710}},['square-radical']={16898613777,{48,48},{196,869}},play={16898613699,{48,48},{918,257}},[
    'chevrons-right']={16898612819,{48,48},{967,710}},['file-badge-2']={16898613353,{48,48},{306,820}},[
    'message-square-reply']={16898613613,{48,48},{918,257}},['corner-down-right']={16898613044,{48,48},{710,820}},phone={
    16898613699,{48,48},{0,869}},['arrow-left-to-line']={16898612629,{48,48},{147,869}},['lamp-wall-down']={16898613509,{48,
    48},{967,563}},['link-2']={16898613509,{48,48},{967,404}},['repeat']={16898613699,{48,48},{820,710}},[
    'ellipsis-vertical']={16898613353,{48,48},{820,0}},snail={16898613777,{48,48},{820,612}},['paint-bucket']={16898613613,{
    48,48},{196,918}},['square-parking']={16898613777,{48,48},{771,759}},['align-horizontal-justify-end']={16898612629,{48,
    48},{869,514}},lasso={16898613509,{48,48},{918,147}},['align-vertical-distribute-end']={16898612629,{48,48},{147,771}},
    soup={16898613777,{48,48},{612,820}},airplay={16898612629,{48,48},{771,49}},['layout-dashboard']={16898613509,{48,48},{
    967,355}},['heading-1']={16898613509,{48,48},{0,918}},['circle-x']={16898613044,{48,48},{820,306}},['monitor-x']={
    16898613613,{48,48},{453,771}},['octagon-pause']={16898613613,{48,48},{869,453}},['library-square']={16898613509,{48,48}
    ,{771,808}},['square-pen']={16898613777,{48,48},{710,820}},['heart-pulse']={16898613509,{48,48},{771,661}},[
    'database-backup']={16898613044,{48,48},{820,759}},['gantt-chart']={16898613353,{48,48},{869,857}},octagon={16898613613,
    {48,48},{404,918}},ticket={16898613869,{48,48},{612,771}},['message-square']={16898613613,{48,48},{355,820}},[
    'list-filter']={16898613509,{48,48},{869,759}},['train-front']={16898613869,{48,48},{404,771}},['spray-can']={
    16898613777,{48,48},{967,257}},['list-music']={16898613509,{48,48},{771,857}},['utility-pole']={16898613869,{48,48},{196
    ,869}},['list-plus']={16898613509,{48,48},{661,967}},['screen-share']={16898613699,{48,48},{710,967}},['file-clock']={
    16898613353,{48,48},{514,869}},['list-collapse']={16898613509,{48,48},{967,661}},gauge={16898613353,{48,48},{771,955}},
    store={16898613777,{48,48},{404,967}},['circle-arrow-down']={16898612819,{48,48},{869,857}},['notebook-pen']={
    16898613613,{48,48},{563,967}},['egg-fried']={16898613353,{48,48},{257,771}},['calendar-off']={16898612819,{48,48},{49,
    967}},['locate-off']={16898613509,{48,48},{918,808}},['corner-right-up']={16898613044,{48,48},{967,98}},locate={
    16898613509,{48,48},{869,857}},['ticket-x']={16898613869,{48,48},{771,612}},['user-round-plus']={16898613869,{48,48},{
    404,869}},['panel-left-close']={16898613613,{48,48},{710,918}},['lock-keyhole']={16898613509,{48,48},{771,955}},[
    'lock-open']={16898613509,{48,48},{967,808}},['user-round-minus']={16898613869,{48,48},{453,820}},['m-square']={
    16898613509,{48,48},{869,955}},magnet={16898613509,{48,48},{967,906}},['message-square-text']={16898613613,{48,48},{820,
    355}},['mail-plus']={16898613613,{48,48},{0,771}},['mail-search']={16898613613,{48,48},{257,771}},move={16898613613,{48,
    48},{453,820}},['play-circle']={16898613699,{48,48},{49,869}},['git-commit-vertical']={16898613353,{48,48},{967,906}},
    slash={16898613777,{48,48},{918,257}},['map-pin-off']={16898613613,{48,48},{0,820}},aperture={16898612629,{48,48},{771,
    661}},['image-plus']={16898613509,{48,48},{404,820}},['message-circle-heart']={16898613613,{48,48},{771,355}},syringe={
    16898613777,{48,48},{918,808}},info={16898613509,{48,48},{612,869}},['rows-3']={16898613699,{48,48},{918,661}},check={
    16898612819,{48,48},{710,869}},['text-search']={16898613869,{48,48},{869,0}},['square-slash']={16898613777,{48,48},{967,
    355}},sandwich={16898613699,{48,48},{918,196}},['settings-2']={16898613777,{48,48},{0,771}},['file-stack']={16898613353,
    {48,48},{0,967}},['external-link']={16898613353,{48,48},{257,820}},['ice-cream-2']={16898613509,{48,48},{0,967}},[
    'file-archive']={16898613353,{48,48},{869,257}},['signal-high']={16898613777,{48,48},{771,612}},inbox={16898613509,{48,
    48},{918,563}},['flip-horizontal-2']={16898613353,{48,48},{355,918}},['traffic-cone']={16898613869,{48,48},{820,355}},[
    'file-signature']={16898613353,{48,48},{147,820}},['align-horizontal-space-between']={16898612629,{48,48},{612,771}},[
    'message-circle-dashed']={16898613613,{48,48},{820,306}},maximize={16898613613,{48,48},{771,563}},['database-zap']={
    16898613044,{48,48},{771,808}},droplets={16898613044,{48,48},{967,857}},['fish-symbol']={16898613353,{48,48},{918,98}},[
    'message-circle-off']={16898613613,{48,48},{306,820}},['wheat-off']={16898613869,{48,48},{967,453}},['layout-list']={
    16898613509,{48,48},{869,453}},['file-search']={16898613353,{48,48},{196,771}},['download-cloud']={16898613044,{48,48},{
    869,857}},['alarm-clock-plus']={16898612629,{48,48},{306,771}},['circle-dollar-sign']={16898613044,{48,48},{257,771}},
    usb={16898613869,{48,48},{563,918}},['arrow-up-square']={16898612629,{48,48},{869,196}},['receipt-pound-sterling']={
    16898613699,{48,48},{563,918}},scan={16898613699,{48,48},{967,196}},['heading-5']={16898613509,{48,48},{771,404}},undo={
    16898613869,{48,48},{404,820}},['file-search-2']={16898613353,{48,48},{771,196}},minimize={16898613613,{48,48},{918,49}}
    ,['redo-2']={16898613699,{48,48},{49,967}},thermometer={16898613869,{48,48},{869,257}},['filter-x']={16898613353,{48,48}
    ,{661,820}},['sliders-vertical']={16898613777,{48,48},{771,404}},['boom-box']={16898612819,{48,48},{967,0}},['table-2']=
    {16898613777,{48,48},{869,857}},['touchpad-off']={16898613869,{48,48},{98,820}},['diamond-percent']={16898613044,{48,48}
    ,{918,196}},brain={16898612819,{48,48},{967,257}},microwave={16898613613,{48,48},{661,771}},['arrow-down-left-square']={
    16898612629,{48,48},{306,918}},['user-round-cog']={16898613869,{48,48},{820,453}},['octagon-x']={16898613613,{48,48},{
    453,869}},languages={16898613509,{48,48},{710,820}},['file-json-2']={16898613353,{48,48},{820,355}},['alarm-clock-check'
    ]={16898612629,{48,48},{0,820}},guitar={16898613509,{48,48},{771,355}},anchor={16898612629,{48,48},{306,869}},[
    'text-cursor']={16898613869,{48,48},{563,771}},['search-code']={16898613699,{48,48},{820,906}},['square-parking-off']={
    16898613777,{48,48},{820,710}},['notebook-text']={16898613613,{48,48},{918,147}},['arrow-right-to-line']={16898612629,{
    48,48},{820,453}},['ticket-minus']={16898613869,{48,48},{306,820}},['tally-4']={16898613869,{48,48},{771,257}},heading={
    16898613509,{48,48},{355,820}},wallpaper={16898613869,{48,48},{967,404}},['door-open']={16898613044,{48,48},{967,759}},[
    'arrow-down-circle']={16898612629,{48,48},{453,771}},['monitor-play']={16898613613,{48,48},{967,257}},['key-square']={
    16898613509,{48,48},{918,355}},['monitor-off']={16898613613,{48,48},{49,918}},['pocket-knife']={16898613699,{48,48},{918
    ,514}},['book-copy']={16898612819,{48,48},{563,820}},['panel-left-inactive']={16898613613,{48,48},{967,196}},[
    'car-front']={16898612819,{48,48},{563,967}},['file-video']={16898613353,{48,48},{355,869}},['reply-all']={16898613699,{
    48,48},{661,869}},['cloud-moon-rain']={16898613044,{48,48},{869,98}},['zoom-out']={16898613869,{48,48},{967,906}},[
    'search-slash']={16898613699,{48,48},{771,955}},['notepad-text-dashed']={16898613613,{48,48},{196,869}},['circle-alert']
    ={16898612819,{48,48},{918,808}},briefcase={16898612819,{48,48},{771,453}},['list-start']={16898613509,{48,48},{196,967}
    },['more-vertical']={16898613613,{48,48},{967,514}},['a-large-small']={16898612629,{48,48},{771,257}},tractor={
    16898613869,{48,48},{869,306}},waves={16898613869,{48,48},{820,808}},['folder-cog']={16898613353,{48,48},{869,196}},[
    'code-2']={16898613044,{48,48},{453,771}},['clock-5']={16898613044,{48,48},{306,869}},vote={16898613869,{48,48},{612,967
    }},['shield-question']={16898613777,{48,48},{563,771}},['arrow-right-from-line']={16898612629,{48,48},{967,306}},[
    'flame-kindling']={16898613353,{48,48},{49,967}},['square-power']={16898613777,{48,48},{869,196}},['circle-help']={
    16898613044,{48,48},{820,257}},['bring-to-front']={16898612819,{48,48},{453,771}},['move-right']={16898613613,{48,48},{
    49,967}},figma={16898613353,{48,48},{0,869}},['bell-plus']={16898612819,{48,48},{49,771}},sailboat={16898613699,{48,48},
    {612,967}},['hard-drive-upload']={16898613509,{48,48},{869,49}},['pie-chart']={16898613699,{48,48},{869,514}},meh={
    16898613613,{48,48},{820,49}},['mail-warning']={16898613613,{48,48},{771,514}},['music-3']={16898613613,{48,48},{355,918
    }},['pause-circle']={16898613613,{48,48},{967,955}},['panels-right-bottom']={16898613613,{48,48},{771,955}},['file-edit'
    ]={16898613353,{48,48},{49,869}},redo={16898613699,{48,48},{918,355}},['file-lock']={16898613353,{48,48},{918,514}},[
    'square-user']={16898613777,{48,48},{967,612}},['circle-fading-plus']={16898613044,{48,48},{49,771}},workflow={
    16898613869,{48,48},{967,759}},['undo-dot']={16898613869,{48,48},{453,771}},target={16898613869,{48,48},{514,771}},
    tablets={16898613777,{48,48},{869,955}},radar={16898613699,{48,48},{820,404}},drama={16898613044,{48,48},{967,808}},[
    'signal-medium']={16898613777,{48,48},{563,820}},baseline={16898612629,{48,48},{869,857}},martini={16898613613,{48,48},{
    257,820}},contrast={16898613044,{48,48},{918,355}},pickaxe={16898613699,{48,48},{355,771}},['square-divide']={
    16898613777,{48,48},{967,306}},['chevron-left-circle']={16898612819,{48,48},{918,453}},['book-check']={16898612819,{48,
    48},{612,771}},['scan-barcode']={16898613699,{48,48},{918,710}},['book-lock']={16898612819,{48,48},{98,820}},[
    'panel-right-inactive']={16898613613,{48,48},{918,759}},refrigerator={16898613699,{48,48},{355,918}},['divide-circle']={
    16898613044,{48,48},{967,196}},['package-plus']={16898613613,{48,48},{661,918}},['mic-2']={16898613613,{48,48},{257,918}
    },['hop-off']={16898613509,{48,48},{771,196}},warehouse={16898613869,{48,48},{967,661}},['plus-square']={16898613699,{48
    ,48},{306,869}},['square-arrow-out-up-left']={16898613777,{48,48},{257,967}},['save-all']={16898613699,{48,48},{967,404}
    },candy={16898612819,{48,48},{771,759}},['iteration-ccw']={16898613509,{48,48},{918,98}},['corner-left-down']={
    16898613044,{48,48},{661,869}},paintbrush={16898613613,{48,48},{918,453}},['cloud-lightning']={16898613044,{48,48},{918,
    49}},['circle-slash-2']={16898613044,{48,48},{771,98}},['layers-3']={16898613509,{48,48},{147,918}},['credit-card']={
    16898613044,{48,48},{98,967}},['ear-off']={16898613044,{48,48},{918,955}},['git-commit-horizontal']={16898613353,{48,48}
    ,{869,955}},['panel-bottom']={16898613613,{48,48},{771,857}},['square-code']={16898613777,{48,48},{820,196}},[
    'panel-bottom-open']={16898613613,{48,48},{820,808}},['kanban-square-dashed']={16898613509,{48,48},{147,869}},[
    'circle-pause']={16898613044,{48,48},{771,563}},['panel-top-close']={16898613613,{48,48},{771,906}},ambulance={
    16898612629,{48,48},{771,404}},['trending-up']={16898613869,{48,48},{514,918}},['bookmark-x']={16898612819,{48,48},{563,
    869}},['clock-9']={16898613044,{48,48},{820,612}},pen={16898613699,{48,48},{771,49}},['smartphone-nfc']={16898613777,{48
    ,48},{306,869}},['candy-cane']={16898612819,{48,48},{869,661}},unlink={16898613869,{48,48},{869,612}},['parking-meter']=
    {16898613613,{48,48},{918,906}},['gamepad-2']={16898613353,{48,48},{710,967}},['user-round-search']={16898613869,{48,48}
    ,{355,918}},['parking-square']={16898613613,{48,48},{967,906}},['paw-print']={16898613699,{48,48},{771,257}},[
    'arrow-down-right-square']={16898612629,{48,48},{869,612}},['square-split-vertical']={16898613777,{48,48},{869,453}},[
    'circle-off']={16898613044,{48,48},{306,771}},dessert={16898613044,{48,48},{612,967}},eclipse={16898613353,{48,48},{771,
    257}},squirrel={16898613777,{48,48},{771,808}},['percent-circle']={16898613699,{48,48},{306,771}},cylinder={16898613044,
    {48,48},{869,710}},['badge-japanese-yen']={16898612629,{48,48},{453,918}},['circle-divide']={16898613044,{48,48},{771,
    257}},['receipt-text']={16898613699,{48,48},{918,98}},['square-pi']={16898613777,{48,48},{612,918}},[
    'align-center-horizontal']={16898612629,{48,48},{98,771}},['phone-off']={16898613699,{48,48},{98,771}},['pi-square']={
    16898613699,{48,48},{869,257}},['file-output']={16898613353,{48,48},{661,771}},['disc-album']={16898613044,{48,48},{710,
    918}},['percent-square']={16898613699,{48,48},{820,514}},clapperboard={16898613044,{48,48},{257,869}},captions={
    16898612819,{48,48},{612,918}},['wallet-minimal']={16898613869,{48,48},{196,918}},layers={16898613509,{48,48},{98,967}},
    ['umbrella-off']={16898613869,{48,48},{918,306}},['badge-alert']={16898612629,{48,48},{661,918}},[
    'arrow-down-left-from-circle']={16898612629,{48,48},{355,869}},['folder-pen']={16898613353,{48,48},{710,869}},cross={
    16898613044,{48,48},{869,453}},['alarm-check']={16898612629,{48,48},{49,771}},['chevron-right']={16898612819,{48,48},{
    869,759}},pill={16898613699,{48,48},{563,820}},['square-arrow-down-left']={16898613777,{48,48},{820,404}},['share-2']={
    16898613777,{48,48},{771,514}},['arrow-up-from-dot']={16898612629,{48,48},{869,661}},['pin-off']={16898613699,{48,48},{
    514,869}},['align-vertical-justify-start']={16898612629,{48,48},{918,257}},combine={16898613044,{48,48},{612,869}},[
    'tv-2']={16898613869,{48,48},{147,820}},mountain={16898613613,{48,48},{869,612}},cast={16898612819,{48,48},{869,453}},[
    'indent-increase']={16898613509,{48,48},{820,661}},currency={16898613044,{48,48},{918,661}},['shield-ban']={16898613777,
    {48,48},{0,820}},['message-circle-reply']={16898613613,{48,48},{820,563}},['corner-left-up']={16898613044,{48,48},{612,
    918}},['triangle-right']={16898613869,{48,48},{918,49}},['folder-clock']={16898613353,{48,48},{967,98}},link={
    16898613509,{48,48},{918,453}},['pound-sterling']={16898613699,{48,48},{514,918}},type={16898613869,{48,48},{967,257}},
    webhook={16898613869,{48,48},{967,196}},barcode={16898612629,{48,48},{918,808}},['shopping-bag']={16898613777,{48,48},{
    49,820}},bed={16898612819,{48,48},{771,0}},['panel-right-open']={16898613613,{48,48},{869,808}},['pointer-off']={
    16898613699,{48,48},{771,661}},turtle={16898613869,{48,48},{196,771}},camera={16898612819,{48,48},{967,563}},scissors={
    16898613699,{48,48},{820,857}},['user-minus-2']={16898613869,{48,48},{98,918}},['git-pull-request']={16898613509,{48,48}
    ,{49,771}},['bluetooth-searching']={16898612819,{48,48},{820,306}},['arrow-up-to-line']={16898612629,{48,48},{196,869}},
    drill={16898613044,{48,48},{869,906}},['file-check-2']={16898613353,{48,48},{612,771}},['badge-percent']={16898612629,{
    48,48},{967,661}},shuffle={16898613777,{48,48},{257,869}},radiation={16898613699,{48,48},{771,453}},radical={16898613699
    ,{48,48},{453,771}},microscope={16898613613,{48,48},{771,661}},['message-circle-x']={16898613613,{48,48},{612,771}},box=
    {16898612819,{48,48},{771,196}},['align-left']={16898612629,{48,48},{514,869}},['switch-camera']={16898613777,{48,48},{
    771,906}},['file-heart']={16898613353,{48,48},{0,918}},cat={16898612819,{48,48},{404,918}},space={16898613777,{48,48},{
    563,869}},['rectangle-vertical']={16898613699,{48,48},{147,869}},['clipboard-signature']={16898613044,{48,48},{771,147}}
    ,['arrow-up-circle']={16898612629,{48,48},{967,563}},['corner-up-left']={16898613044,{48,48},{918,147}},['clock-6']={
    16898613044,{48,48},{257,918}},['candlestick-chart']={16898612819,{48,48},{918,612}},['key-round']={16898613509,{48,48},
    {967,306}},headphones={16898613509,{48,48},{306,869}},tv={16898613869,{48,48},{98,869}},['book-minus']={16898612819,{48,
    48},{0,918}},['bar-chart-horizontal-big']={16898612629,{48,48},{771,906}},rss={16898613699,{48,48},{771,808}},[
    'user-round-x']={16898613869,{48,48},{306,967}},highlighter={16898613509,{48,48},{918,49}},['rocking-chair']={
    16898613699,{48,48},{869,196}},['square-arrow-out-down-left']={16898613777,{48,48},{355,869}},music={16898613613,{48,48}
    ,{967,563}},handshake={16898613509,{48,48},{514,869}},['check-circle']={16898612819,{48,48},{869,710}},tornado={
    16898613869,{48,48},{771,147}},['copy-plus']={16898613044,{48,48},{355,918}},['folder-git']={16898613353,{48,48},{918,
    404}},['triangle-alert']={16898613869,{48,48},{967,0}},shrink={16898613777,{48,48},{355,771}},sofa={16898613777,{48,48},
    {661,771}},['school-2']={16898613699,{48,48},{967,453}},['search-check']={16898613699,{48,48},{869,857}},crop={
    16898613044,{48,48},{918,404}},['columns-2']={16898613044,{48,48},{820,661}},['mouse-pointer-square']={16898613613,{48,
    48},{661,820}},['flask-conical-off']={16898613353,{48,48},{820,453}},milestone={16898613613,{48,48},{612,820}},['wand-2'
    ]={16898613869,{48,48},{918,453}},['square-dot']={16898613777,{48,48},{918,355}},['badge-minus']={16898612629,{48,48},{
    404,967}},['cloud-fog']={16898613044,{48,48},{514,918}},['milk-off']={16898613613,{48,48},{563,869}},bone={16898612819,{
    48,48},{869,514}},['percent-diamond']={16898613699,{48,48},{257,820}},['package-check']={16898613613,{48,48},{820,759}},
    ['chevron-first']={16898612819,{48,48},{147,967}},pencil={16898613699,{48,48},{820,257}},['shield-minus']={16898613777,{
    48,48},{257,820}},['list-x']={16898613509,{48,48},{918,759}},['stretch-horizontal']={16898613777,{48,48},{967,661}},[
    'panel-left-open']={16898613613,{48,48},{196,967}},['corner-up-right']={16898613044,{48,48},{869,196}},['repeat-2']={
    16898613699,{48,48},{869,661}},pin={16898613699,{48,48},{918,0}},['mail-question']={16898613613,{48,48},{771,257}},gift=
    {16898613353,{48,48},{820,955}},['badge-indian-rupee']={16898612629,{48,48},{967,404}},smartphone={16898613777,{48,48},{
    257,918}},['redo-dot']={16898613699,{48,48},{967,306}},['users-round']={16898613869,{48,48},{563,967}},[
    'align-start-horizontal']={16898612629,{48,48},{869,49}},['message-square-warning']={16898613613,{48,48},{771,404}},[
    'file-plus']={16898613353,{48,48},{918,49}},['git-pull-request-arrow']={16898613509,{48,48},{257,771}},webcam={
    16898613869,{48,48},{710,918}},['arrow-down-to-dot']={16898612629,{48,48},{710,771}},['bell-dot']={16898612819,{48,48},{
    771,514}},['folder-down']={16898613353,{48,48},{147,918}},church={16898612819,{48,48},{771,906}},['square-play']={
    16898613777,{48,48},{967,98}},['badge-x']={16898612629,{48,48},{710,918}},server={16898613777,{48,48},{771,0}},[
    'phone-forwarded']={16898613699,{48,48},{869,0}},diamond={16898613044,{48,48},{196,918}},blinds={16898612819,{48,48},{98
    ,771}},['user-square']={16898613869,{48,48},{820,710}},package={16898613613,{48,48},{918,196}},['alarm-clock-off']={
    16898612629,{48,48},{771,306}},['table-cells-merge']={16898613777,{48,48},{820,906}},['helping-hand']={16898613509,{48,
    48},{514,918}},recycle={16898613699,{48,48},{98,918}},['mountain-snow']={16898613613,{48,48},{918,563}},luggage={
    16898613509,{48,48},{918,906}},['divide-square']={16898613044,{48,48},{196,967}},['bot-message-square']={16898612819,{48
    ,48},{918,49}},['phone-outgoing']={16898613699,{48,48},{49,820}},['smartphone-charging']={16898613777,{48,48},{355,820}}
    ,['panel-left']={16898613613,{48,48},{967,453}},['train-track']={16898613869,{48,48},{355,820}},['bookmark-minus']={
    16898612819,{48,48},{661,771}},['tablet-smartphone']={16898613777,{48,48},{967,857}},['fire-extinguisher']={16898613353,
    {48,48},{514,967}},sigma={16898613777,{48,48},{820,563}},['shield-half']={16898613777,{48,48},{306,771}},terminal={
    16898613869,{48,48},{820,257}},shapes={16898613777,{48,48},{257,771}},['bell-ring']={16898612819,{48,48},{0,820}},[
    'tower-control']={16898613869,{48,48},{0,918}},['arrow-down-1-0']={16898612629,{48,48},{820,404}},users={16898613869,{48
    ,48},{967,98}},scroll={16898613699,{48,48},{918,808}},['arrow-left-right']={16898612629,{48,48},{820,196}},[
    'lightbulb-off']={16898613509,{48,48},{967,147}},['panels-top-left']={16898613613,{48,48},{967,808}},beaker={16898612629
    ,{48,48},{918,906}},['message-square-share']={16898613613,{48,48},{869,306}},annoyed={16898612629,{48,48},{918,514}},[
    'test-tube']={16898613869,{48,48},{257,820}},['user-circle']={16898613869,{48,48},{820,196}},['cooking-pot']={
    16898613044,{48,48},{820,453}},['between-horizontal-start']={16898612819,{48,48},{306,771}},fullscreen={16898613353,{48,
    48},{967,453}},['circuit-board']={16898613044,{48,48},{355,771}},['grid-3x3']={16898613509,{48,48},{98,771}},[
    'mail-open']={16898613613,{48,48},{771,0}},['square-function']={16898613777,{48,48},{820,453}},[
    'arrow-up-left-from-circle']={16898612629,{48,48},{771,759}},variable={16898613869,{48,48},{147,918}},[
    'arrow-up-right-square']={16898612629,{48,48},{967,98}},['pen-line']={16898613699,{48,48},{771,514}}},['256px']={[
    'align-vertical-distribute-center']={16898613509,{256,256},{514,0}},['chevron-down']={16898617411,{256,256},{514,257}},[
    'list-restart']={16898674572,{256,256},{257,257}},['table-cells-split']={16898787819,{256,256},{514,0}},gavel={
    16898672166,{256,256},{514,257}},['dna-off']={16898669271,{256,256},{514,514}},['refresh-ccw-dot']={16898733036,{256,256
    },{257,514}},bean={16898615374,{256,256},{257,0}},['arrow-up-right-from-circle']={16898614410,{256,256},{514,257}},[
    'table-columns-split']={16898787819,{256,256},{257,257}},bolt={16898615799,{256,256},{0,514}},heater={16898673271,{256,
    256},{257,0}},feather={16898669897,{256,256},{0,514}},['align-horizontal-distribute-center']={16898613044,{256,256},{514
    ,514}},['align-center']={16898613044,{256,256},{0,514}},['grip-vertical']={16898672700,{256,256},{514,0}},[
    'person-standing']={16898731539,{256,256},{257,257}},['badge-swiss-franc']={16898615022,{256,256},{514,0}},[
    'between-horizontal-end']={16898615428,{256,256},{514,257}},['rotate-cw']={16898733415,{256,256},{514,0}},framer={
    16898671684,{256,256},{514,514}},['bus-front']={16898616879,{256,256},{0,514}},['shield-ellipsis']={16898734564,{256,256
    },{514,0}},['file-lock-2']={16898670241,{256,256},{0,0}},['between-vertical-end']={16898615428,{256,256},{514,514}},[
    'globe-lock']={16898672599,{256,256},{514,0}},tags={16898788033,{256,256},{514,0}},['concierge-bell']={16898619347,{256,
    256},{257,0}},['user-square']={16898790047,{256,256},{514,257}},['arrow-left-square']={16898614166,{256,256},{257,257}},
    ['file-down']={16898670072,{256,256},{514,514}},['picture-in-picture']={16898731683,{256,256},{514,514}},[
    'messages-square']={16898728402,{256,256},{257,514}},['touchpad-off']={16898788908,{256,256},{257,0}},['user-round-cog']
    ={16898789825,{256,256},{257,514}},['chevron-up-circle']={16898617509,{256,256},{514,257}},['server-crash']={16898734242
    ,{256,256},{514,514}},['heading-3']={16898672954,{256,256},{257,514}},squircle={16898736597,{256,256},{0,514}},[
    'wifi-off']={16898790996,{256,256},{257,514}},['sun-medium']={16898736967,{256,256},{514,257}},['message-square']={
    16898728402,{256,256},{514,257}},['cloud-download']={16898618763,{256,256},{0,257}},['sigma-square']={16898734792,{256,
    256},{257,257}},['folder-plus']={16898671463,{256,256},{257,0}},['hard-drive-download']={16898672829,{256,256},{257,514}
    },['scatter-chart']={16898733817,{256,256},{257,257}},pointer={16898732061,{256,256},{514,514}},['circle-alert']={
    16898617705,{256,256},{514,0}},['chevrons-up-down']={16898617626,{256,256},{514,257}},['iteration-cw']={16898673616,{256
    ,256},{0,0}},['rail-symbol']={16898732665,{256,256},{0,514}},['message-circle-more']={16898675752,{256,256},{0,257}},
    parentheses={16898731166,{256,256},{257,514}},['book-up-2']={16898616524,{256,256},{0,0}},flame={16898670919,{256,256},{
    0,257}},['chevrons-up']={16898617626,{256,256},{257,514}},['chevron-right-square']={16898617509,{256,256},{257,257}},[
    'square-mouse-pointer']={16898736237,{256,256},{257,0}},superscript={16898787671,{256,256},{514,0}},tag={16898788033,{
    256,256},{0,257}},['file-warning']={16898670620,{256,256},{0,257}},hexagon={16898673271,{256,256},{257,257}},[
    'navigation-2-off']={16898730065,{256,256},{257,0}},['eye-off']={16898669772,{256,256},{514,514}},['arrows-up-from-line'
    ]={16898614574,{256,256},{0,514}},['square-gantt-chart']={16898736072,{256,256},{257,257}},['square-chevron-left']={
    16898735845,{256,256},{257,0}},scaling={16898733674,{256,256},{0,514}},['inspection-panel']={16898673523,{256,256},{0,
    514}},['arrow-left-from-line']={16898614166,{256,256},{0,257}},['signal-medium']={16898734792,{256,256},{514,514}},[
    'ticket-percent']={16898788660,{256,256},{257,514}},['arrow-right-square']={16898614275,{256,256},{257,0}},[
    'calendar-clock']={16898616953,{256,256},{0,514}},x={16898791349,{256,256},{257,0}},voicemail={16898790439,{256,256},{
    514,514}},presentation={16898732262,{256,256},{257,514}},['tree-palm']={16898789012,{256,256},{0,514}},badge={
    16898615022,{256,256},{0,514}},['captions-off']={16898617146,{256,256},{514,514}},['align-vertical-justify-center']={
    16898613509,{256,256},{514,257}},theater={16898788479,{256,256},{514,514}},tent={16898788248,{256,256},{257,257}},[
    'repeat-1']={16898733146,{256,256},{0,514}},stethoscope={16898736776,{256,256},{257,257}},['screen-share-off']={
    16898734065,{256,256},{0,257}},['arrow-big-up']={16898613777,{256,256},{514,514}},['volume-x']={16898790615,{256,256},{0
    ,257}},['mouse-pointer-click']={16898729337,{256,256},{0,514}},['square-m']={16898736072,{256,256},{257,514}},[
    'hard-hat']={16898672954,{256,256},{257,0}},['package-minus']={16898730417,{256,256},{257,514}},['iteration-ccw']={
    16898673523,{256,256},{514,514}},pipette={16898731819,{256,256},{257,514}},['flip-horizontal']={16898671019,{256,256},{0
    ,0}},['alert-circle']={16898613044,{256,256},{0,0}},unplug={16898789644,{256,256},{0,0}},['badge-cent']={16898614755,{
    256,256},{514,514}},['check-square-2']={16898617325,{256,256},{514,514}},['monitor-check']={16898728878,{256,256},{257,
    257}},trello={16898789012,{256,256},{514,514}},['paintbrush-2']={16898730641,{256,256},{514,257}},[
    'bar-chart-horizontal']={16898615143,{256,256},{514,257}},['book-open-text']={16898616322,{256,256},{257,257}},[
    'parking-meter']={16898731301,{256,256},{257,0}},cat={16898617325,{256,256},{514,0}},['heart-handshake']={16898673115,{
    256,256},{514,257}},trees={16898789012,{256,256},{257,514}},ham={16898672700,{256,256},{257,514}},text={16898788479,{256
    ,256},{257,514}},['circle-pause']={16898617944,{256,256},{0,514}},['chevron-up-square']={16898617509,{256,256},{257,514}
    },rat={16898732665,{256,256},{257,514}},['separator-horizontal']={16898734242,{256,256},{0,514}},ambulance={16898613613,
    {256,256},{0,257}},['signal-zero']={16898734905,{256,256},{0,0}},citrus={16898618228,{256,256},{0,0}},['phone-missed']={
    16898731539,{256,256},{514,514}},['calendar-off']={16898617053,{256,256},{0,257}},['battery-medium']={16898615240,{256,
    256},{0,514}},['square-minus']={16898736237,{256,256},{0,0}},hotel={16898673358,{256,256},{0,257}},['folder-output']={
    16898671263,{256,256},{514,514}},['ice-cream']={16898673358,{256,256},{257,514}},menu={16898675673,{256,256},{514,257}},
    ['arrow-up-left-square']={16898614410,{256,256},{514,0}},['image-down']={16898673358,{256,256},{514,514}},terminal={
    16898788248,{256,256},{514,257}},angry={16898613613,{256,256},{514,257}},outdent={16898730417,{256,256},{257,257}},[
    'circle-dot-dashed']={16898617884,{256,256},{514,0}},speech={16898735455,{256,256},{257,0}},['cake-slice']={16898616953,
    {256,256},{0,0}},['git-graph']={16898672316,{256,256},{514,514}},armchair={16898613777,{256,256},{0,0}},['qr-code']={
    16898732504,{256,256},{257,257}},copy={16898619423,{256,256},{257,514}},goal={16898672599,{256,256},{0,514}},[
    'trending-down']={16898789153,{256,256},{0,0}},['creative-commons']={16898668482,{256,256},{257,0}},nfc={16898730065,{
    256,256},{257,514}},pickaxe={16898731683,{256,256},{514,257}},car={16898617249,{256,256},{514,0}},['notebook-tabs']={
    16898730298,{256,256},{0,0}},ear={16898669689,{256,256},{0,257}},videotape={16898790439,{256,256},{514,257}},['sun-moon'
    ]={16898736967,{256,256},{257,514}},calendar={16898617146,{256,256},{0,0}},['minus-circle']={16898728878,{256,256},{257,
    0}},['arrow-down-left-from-circle']={16898613869,{256,256},{0,514}},gift={16898672316,{256,256},{0,0}},[
    'message-square-heart']={16898675863,{256,256},{0,514}},['rectangle-ellipsis']={16898733036,{256,256},{0,0}},[
    'badge-plus']={16898615022,{256,256},{0,0}},['indian-rupee']={16898673523,{256,256},{0,257}},['monitor-dot']={
    16898728878,{256,256},{0,514}},delete={16898668755,{256,256},{514,257}},['clipboard-pen-line']={16898618228,{256,256},{
    514,514}},['folder-search']={16898671463,{256,256},{257,257}},['utensils-crossed']={16898790259,{256,256},{257,257}},[
    'arrow-up']={16898614574,{256,256},{257,257}},['arrow-up-from-dot']={16898614410,{256,256},{0,0}},['flask-round']={
    16898670919,{256,256},{257,514}},pause={16898731301,{256,256},{257,514}},shrub={16898734792,{256,256},{0,257}},flag={
    16898670919,{256,256},{0,0}},underline={16898789303,{256,256},{514,257}},['align-horizontal-distribute-end']={
    16898613353,{256,256},{0,0}},newspaper={16898730065,{256,256},{514,257}},table={16898787819,{256,256},{257,514}},[
    'move-vertical']={16898729752,{256,256},{257,257}},['file-pen-line']={16898670241,{256,256},{514,257}},[
    'badge-russian-ruble']={16898615022,{256,256},{0,257}},radius={16898732665,{256,256},{257,257}},['loader-2']={
    16898674684,{256,256},{0,257}},pilcrow={16898731819,{256,256},{514,0}},['corner-left-up']={16898668288,{256,256},{257,
    257}},spade={16898735175,{256,256},{514,257}},['folder-cog']={16898671139,{256,256},{514,0}},['flip-vertical']={
    16898671019,{256,256},{0,257}},['square-arrow-down']={16898735593,{256,256},{257,257}},['circle-plus']={16898617944,{256
    ,256},{514,514}},view={16898790439,{256,256},{257,514}},cctv={16898617325,{256,256},{257,257}},['more-horizontal']={
    16898729337,{256,256},{0,0}},rows={16898733534,{256,256},{257,0}},['pause-octagon']={16898731301,{256,256},{514,257}},[
    'circle-arrow-left']={16898617705,{256,256},{0,514}},volume={16898790615,{256,256},{514,0}},facebook={16898669897,{256,
    256},{257,0}},['octagon-alert']={16898730298,{256,256},{257,514}},['panel-bottom-dashed']={16898730821,{256,256},{0,257}
    },['book-a']={16898615799,{256,256},{514,514}},['align-end-vertical']={16898613044,{256,256},{257,514}},['user-x-2']={
    16898790047,{256,256},{257,514}},chrome={16898617626,{256,256},{514,514}},['receipt-japanese-yen']={16898732855,{256,256
    },{514,0}},rabbit={16898732504,{256,256},{514,257}},['scissors-square']={16898734065,{256,256},{0,0}},['check-square']={
    16898617411,{256,256},{0,0}},['train-front-tunnel']={16898788908,{256,256},{257,514}},['panel-left-dashed']={16898730821
    ,{256,256},{257,514}},['dice-4']={16898669042,{256,256},{0,514}},['message-circle-x']={16898675752,{256,256},{514,514}},
    ['folder-x']={16898671684,{256,256},{0,0}},['message-circle-warning']={16898675752,{256,256},{257,514}},map={16898675359
    ,{256,256},{0,514}},move={16898729752,{256,256},{0,514}},['arrow-up-left']={16898614410,{256,256},{257,257}},award={
    16898614755,{256,256},{0,257}},['arrow-down-wide-narrow']={16898614020,{256,256},{257,514}},['unfold-horizontal']={
    16898789451,{256,256},{257,0}},['area-chart']={16898613699,{256,256},{514,514}},['music-4']={16898729752,{256,256},{514,
    514}},['shield-x']={16898734664,{256,256},{0,0}},['plane-landing']={16898731919,{256,256},{0,0}},['disc-3']={16898669271
    ,{256,256},{0,257}},['columns-4']={16898619182,{256,256},{514,0}},['archive-x']={16898613699,{256,256},{514,257}},[
    'square-dashed-kanban']={16898735845,{256,256},{257,514}},['mouse-pointer-2']={16898729337,{256,256},{257,257}},[
    'shield-off']={16898734564,{256,256},{514,257}},compass={16898619182,{256,256},{257,514}},vegan={16898790439,{256,256},{
    0,0}},['message-circle-plus']={16898675752,{256,256},{257,257}},['stop-circle']={16898736776,{256,256},{257,514}},nut={
    16898730298,{256,256},{514,257}},search={16898734242,{256,256},{257,0}},files={16898670620,{256,256},{514,257}},[
    'send-to-back']={16898734242,{256,256},{514,0}},['alarm-clock']={16898612819,{256,256},{257,257}},['shopping-basket']={
    16898734664,{256,256},{514,257}},send={16898734242,{256,256},{257,257}},['chevron-left-square']={16898617509,{256,256},{
    257,0}},['terminal-square']={16898788248,{256,256},{0,514}},['square-arrow-out-down-left']={16898735593,{256,256},{514,
    257}},['skip-back']={16898734905,{256,256},{0,514}},['zoom-in']={16898791349,{256,256},{0,514}},['file-scan']={
    16898670367,{256,256},{514,0}},['message-square-dashed']={16898675863,{256,256},{0,257}},trophy={16898789153,{256,256},{
    0,514}},umbrella={16898789303,{256,256},{0,514}},touchpad={16898788908,{256,256},{0,257}},['clipboard-copy']={
    16898618228,{256,256},{514,0}},['map-pin-off']={16898675359,{256,256},{0,257}},headset={16898673115,{256,256},{257,257}}
    ,['circle-chevron-up']={16898617803,{256,256},{514,514}},['align-vertical-space-between']={16898613613,{256,256},{257,0}
    },['lamp-desk']={16898673794,{256,256},{514,0}},['circle-arrow-up']={16898617803,{256,256},{0,257}},zap={16898791349,{
    256,256},{257,257}},['triangle-alert']={16898789153,{256,256},{0,257}},['swiss-franc']={16898787671,{256,256},{0,514}},[
    'move-left']={16898729572,{256,256},{514,514}},['chevron-up']={16898617509,{256,256},{514,514}},instagram={16898673523,{
    256,256},{514,257}},['pen-tool']={16898731419,{256,256},{514,0}},['pencil-ruler']={16898731419,{256,256},{514,257}},dna=
    {16898669433,{256,256},{0,0}},['arrow-big-down-dash']={16898613777,{256,256},{257,0}},['clipboard-edit']={16898618228,{
    256,256},{257,257}},mic={16898728659,{256,256},{0,257}},['folder-search-2']={16898671463,{256,256},{514,0}},gitlab={
    16898672450,{256,256},{514,514}},['rotate-3d']={16898733317,{256,256},{514,514}},['spell-check']={16898735455,{256,256},
    {514,0}},popcorn={16898732262,{256,256},{0,0}},blocks={16898615570,{256,256},{514,514}},['washing-machine']={16898790791
    ,{256,256},{0,514}},['badge-minus']={16898614945,{256,256},{257,514}},['cloud-sun']={16898618899,{256,256},{0,514}},
    circle={16898618049,{256,256},{257,514}},['shield-alert']={16898734564,{256,256},{0,0}},rainbow={16898732665,{256,256},{
    514,257}},['separator-vertical']={16898734242,{256,256},{514,257}},ampersands={16898613613,{256,256},{257,257}},[
    'user-search']={16898790047,{256,256},{257,257}},fence={16898669897,{256,256},{514,257}},['square-user-round']={
    16898736597,{256,256},{257,0}},sunrise={16898787671,{256,256},{257,0}},strikethrough={16898736967,{256,256},{0,257}},[
    'calendar-days']={16898616953,{256,256},{514,257}},['dollar-sign']={16898669433,{256,256},{514,0}},puzzle={16898732504,{
    256,256},{0,257}},['list-minus']={16898674572,{256,256},{0,0}},['sun-dim']={16898736967,{256,256},{0,514}},upload={
    16898789644,{256,256},{0,257}},['app-window-mac']={16898613699,{256,256},{0,257}},ellipsis={16898669772,{256,256},{257,0
    }},['copy-check']={16898619423,{256,256},{0,257}},history={16898673271,{256,256},{514,257}},satellite={16898733674,{256,
    256},{0,0}},['bookmark-plus']={16898616524,{256,256},{257,514}},['folder-key']={16898671263,{256,256},{514,0}},[
    'lamp-ceiling']={16898673794,{256,256},{0,257}},['circle-power']={16898618049,{256,256},{0,0}},hourglass={16898673358,{
    256,256},{514,0}},['folder-git']={16898671139,{256,256},{514,514}},bomb={16898615799,{256,256},{514,257}},['layers-2']={
    16898673999,{256,256},{514,514}},['battery-full']={16898615240,{256,256},{514,0}},['user-minus']={16898789825,{256,256},
    {514,0}},['x-octagon']={16898791187,{256,256},{514,514}},['folder-tree']={16898671463,{256,256},{257,514}},command={
    16898619182,{256,256},{514,257}},regex={16898733146,{256,256},{514,0}},hand={16898672829,{256,256},{0,514}},[
    'chevrons-down']={16898617626,{256,256},{257,0}},['bluetooth-off']={16898615799,{256,256},{257,0}},['music-2']={
    16898729752,{256,256},{514,257}},book={16898616524,{256,256},{257,257}},hammer={16898672700,{256,256},{514,514}},[
    'circle-minus']={16898617944,{256,256},{257,0}},['audio-waveform']={16898614755,{256,256},{257,0}},['moon-star']={
    16898729141,{256,256},{257,514}},['arrow-down-narrow-wide']={16898613869,{256,256},{514,514}},sparkle={16898735175,{256,
    256},{257,514}},wand={16898790791,{256,256},{514,0}},['calendar-minus-2']={16898617053,{256,256},{0,0}},['copy-minus']={
    16898619423,{256,256},{514,0}},['folder-input']={16898671263,{256,256},{257,0}},['book-image']={16898616080,{256,256},{
    257,514}},shirt={16898734664,{256,256},{257,257}},['server-off']={16898734421,{256,256},{0,0}},['move-up']={16898729752,
    {256,256},{514,0}},['plug-2']={16898731919,{256,256},{514,257}},radio={16898732665,{256,256},{514,0}},brackets={
    16898616650,{256,256},{514,514}},['calendar-heart']={16898616953,{256,256},{514,514}},['list-ordered']={16898674572,{256
    ,256},{0,257}},['mic-off']={16898728659,{256,256},{0,0}},['arrow-big-left']={16898613777,{256,256},{257,257}},[
    'square-split-horizontal']={16898736398,{256,256},{514,257}},clover={16898619015,{256,256},{0,0}},['sun-snow']={
    16898736967,{256,256},{514,514}},['user-2']={16898789644,{256,256},{257,257}},['help-circle']={16898673271,{256,256},{0,
    257}},['clock-2']={16898618583,{256,256},{257,0}},['calendar-fold']={16898616953,{256,256},{257,514}},['fish-off']={
    16898670775,{256,256},{514,0}},baby={16898614755,{256,256},{0,514}},leaf={16898674337,{256,256},{0,0}},['fold-vertical']
    ={16898671019,{256,256},{257,514}},hop={16898673358,{256,256},{0,0}},['phone-incoming']={16898731539,{256,256},{257,514}
    },cigarette={16898617705,{256,256},{0,257}},minus={16898728878,{256,256},{514,0}},['smile-plus']={16898735040,{256,256},
    {514,514}},['folder-edit']={16898671139,{256,256},{514,257}},['star-off']={16898736776,{256,256},{0,0}},[
    'git-pull-request-closed']={16898672450,{256,256},{0,257}},['badge-check']={16898614945,{256,256},{0,0}},['test-tube-2']
    ={16898788248,{256,256},{257,514}},['kanban-square']={16898673616,{256,256},{257,257}},['plug-zap']={16898731919,{256,
    256},{514,514}},['heading-4']={16898672954,{256,256},{514,514}},['git-pull-request-create']={16898672450,{256,256},{257,
    257}},['replace-all']={16898733146,{256,256},{514,514}},['receipt-swiss-franc']={16898732855,{256,256},{514,257}},[
    'square-dashed-bottom-code']={16898735845,{256,256},{0,514}},['clock-7']={16898618583,{256,256},{514,257}},['scan-text']
    ={16898733817,{256,256},{0,257}},['shower-head']={16898734792,{256,256},{0,0}},['equal-not']={16898669772,{256,256},{0,
    257}},['sliders-horizontal']={16898735040,{256,256},{0,257}},['ticket-slash']={16898788789,{256,256},{0,0}},ruler={
    16898733534,{256,256},{514,0}},['circle-user-round']={16898618049,{256,256},{257,257}},['list-filter']={16898674482,{256
    ,256},{514,514}},['alarm-minus']={16898612819,{256,256},{0,514}},['egg-off']={16898669689,{256,256},{257,514}},cog={
    16898619015,{256,256},{514,514}},dog={16898669433,{256,256},{0,257}},swords={16898787671,{256,256},{514,514}},[
    'panel-right-dashed']={16898731024,{256,256},{514,0}},['ship-wheel']={16898734664,{256,256},{0,257}},bot={16898616650,{
    256,256},{514,0}},['trash-2']={16898789012,{256,256},{0,257}},['chevron-down-square']={16898617411,{256,256},{0,514}},[
    'panel-left-open']={16898731024,{256,256},{0,0}},['file-symlink']={16898670469,{256,256},{257,0}},['clipboard-paste']={
    16898618228,{256,256},{257,514}},['chevron-last']={16898617411,{256,256},{514,514}},['book-heart']={16898616080,{256,256
    },{514,257}},['circle-parking']={16898617944,{256,256},{257,257}},['panel-left']={16898731024,{256,256},{257,0}},[
    'message-circle-off']={16898675752,{256,256},{514,0}},speaker={16898735455,{256,256},{0,0}},timer={16898788789,{256,256}
    ,{0,514}},forward={16898671684,{256,256},{514,257}},['file-up']={16898670469,{256,256},{514,257}},[
    'between-vertical-start']={16898615570,{256,256},{0,0}},database={16898668755,{256,256},{0,514}},['panel-right']={
    16898731024,{256,256},{514,257}},['log-out']={16898674825,{256,256},{257,257}},['git-branch-plus']={16898672316,{256,256
    },{257,0}},['shield-half']={16898734564,{256,256},{257,257}},['square-dot']={16898736072,{256,256},{257,0}},[
    'arrow-right-circle']={16898614166,{256,256},{257,514}},['table-rows-split']={16898787819,{256,256},{514,257}},watch={
    16898790791,{256,256},{514,257}},['cloud-upload']={16898618899,{256,256},{514,257}},['screen-share']={16898734065,{256,
    256},{514,0}},drumstick={16898669562,{256,256},{514,514}},['list-checks']={16898674482,{256,256},{0,514}},bug={
    16898616879,{256,256},{0,257}},['circle-chevron-left']={16898617803,{256,256},{514,257}},['arrow-down']={16898614166,{
    256,256},{0,0}},['arrow-up-down']={16898614275,{256,256},{514,514}},['folder-dot']={16898671139,{256,256},{257,257}},[
    'whole-word']={16898790996,{256,256},{514,257}},monitor={16898729141,{256,256},{514,257}},['flag-off']={16898670775,{256
    ,256},{514,257}},['align-right']={16898613509,{256,256},{0,0}},['circle-stop']={16898618049,{256,256},{514,0}},infinity=
    {16898673523,{256,256},{514,0}},['arrow-big-down']={16898613777,{256,256},{0,257}},['circle-parking-off']={16898617944,{
    256,256},{514,0}},['calendar-x-2']={16898617053,{256,256},{257,514}},['user-plus']={16898789825,{256,256},{0,514}},[
    'move-diagonal-2']={16898729572,{256,256},{0,257}},['gallery-horizontal-end']={16898672004,{256,256},{257,257}},[
    'panel-top-dashed']={16898731024,{256,256},{514,514}},['tram-front']={16898789012,{256,256},{257,0}},podcast={
    16898732061,{256,256},{514,257}},['audio-lines']={16898614755,{256,256},{0,0}},['flip-vertical-2']={16898671019,{256,256
    },{257,0}},github={16898672450,{256,256},{257,514}},['rows-2']={16898733415,{256,256},{257,514}},printer={16898732262,{
    256,256},{514,514}},['megaphone-off']={16898675673,{256,256},{257,0}},['file-bar-chart-2']={16898669984,{256,256},{514,
    257}},['arrow-big-right']={16898613777,{256,256},{514,257}},['file-clock']={16898670072,{256,256},{0,257}},['toy-brick']
    ={16898788908,{256,256},{257,257}},['square-chevron-down']={16898735845,{256,256},{0,0}},smartphone={16898735040,{256,
    256},{257,514}},drill={16898669562,{256,256},{257,257}},['app-window']={16898613699,{256,256},{514,0}},['shield-check']=
    {16898734564,{256,256},{0,257}},['hand-metal']={16898672829,{256,256},{514,0}},['x-circle']={16898791187,{256,256},{257,
    514}},['spell-check-2']={16898735455,{256,256},{0,257}},['minus-square']={16898728878,{256,256},{0,257}},['box-select']=
    {16898616650,{256,256},{257,257}},['list-plus']={16898674572,{256,256},{514,0}},waypoints={16898790791,{256,256},{514,
    514}},['ice-cream-cone']={16898673358,{256,256},{514,257}},['copy-slash']={16898619423,{256,256},{0,514}},wind={
    16898791187,{256,256},{0,0}},['layout-panel-left']={16898674182,{256,256},{0,514}},pill={16898731819,{256,256},{257,257}
    },grip={16898672700,{256,256},{257,257}},['square-x']={16898736597,{256,256},{514,0}},italic={16898673523,{256,256},{257
    ,514}},['step-forward']={16898736776,{256,256},{514,0}},['a-arrow-down']={16898612629,{256,256},{0,0}},container={
    16898619347,{256,256},{257,514}},sticker={16898736776,{256,256},{0,514}},['parking-circle-off']={16898731166,{256,256},{
    514,514}},import={16898673447,{256,256},{514,257}},bird={16898615570,{256,256},{257,257}},['square-terminal']={
    16898736597,{256,256},{0,0}},gem={16898672166,{256,256},{257,514}},beef={16898615374,{256,256},{0,514}},['ticket-x']={
    16898788789,{256,256},{257,0}},['timer-reset']={16898788789,{256,256},{257,257}},['monitor-stop']={16898729141,{256,256}
    ,{514,0}},smile={16898735175,{256,256},{0,0}},['signpost-big']={16898734905,{256,256},{0,257}},cloudy={16898618899,{256,
    256},{514,514}},['square-percent']={16898736237,{256,256},{0,514}},['navigation-off']={16898730065,{256,256},{514,0}},[
    'arrow-left']={16898614166,{256,256},{514,257}},['car-taxi-front']={16898617249,{256,256},{0,257}},laugh={16898673999,{
    256,256},{257,514}},['x-square']={16898791349,{256,256},{0,0}},['step-back']={16898736776,{256,256},{0,257}},equal={
    16898669772,{256,256},{514,0}},megaphone={16898675673,{256,256},{0,257}},['chevron-left']={16898617509,{256,256},{0,257}
    },egg={16898669689,{256,256},{514,514}},['video-off']={16898790439,{256,256},{257,257}},['japanese-yen']={16898673616,{
    256,256},{257,0}},library={16898674337,{256,256},{257,257}},['file-terminal']={16898670469,{256,256},{0,257}},[
    'circle-chevron-down']={16898617803,{256,256},{0,514}},['bell-off']={16898615428,{256,256},{0,257}},['square-library']={
    16898736072,{256,256},{514,257}},salad={16898733534,{256,256},{514,257}},['tally-2']={16898788033,{256,256},{0,514}},
    sheet={16898734421,{256,256},{257,514}},['circle-check-big']={16898617803,{256,256},{514,0}},['map-pinned']={16898675359
    ,{256,256},{257,257}},['corner-down-left']={16898668288,{256,256},{257,0}},dribbble={16898669562,{256,256},{514,0}},[
    'pilcrow-square']={16898731819,{256,256},{0,257}},['lamp-wall-up']={16898673794,{256,256},{514,257}},['book-dashed']={
    16898616080,{256,256},{514,0}},bluetooth={16898615799,{256,256},{514,0}},['tree-pine']={16898789012,{256,256},{514,257}}
    ,['receipt-indian-rupee']={16898732855,{256,256},{0,257}},['check-circle-2']={16898617325,{256,256},{514,257}},[
    'flask-conical']={16898670919,{256,256},{514,257}},['package-search']={16898730641,{256,256},{257,0}},columns={
    16898619182,{256,256},{257,257}},['folder-sync']={16898671463,{256,256},{514,257}},fingerprint={16898670775,{256,256},{
    257,0}},['arrow-up-narrow-wide']={16898614410,{256,256},{0,514}},frame={16898671684,{256,256},{257,514}},['clock-12']={
    16898618583,{256,256},{0,0}},images={16898673447,{256,256},{0,514}},lollipop={16898674825,{256,256},{0,514}},[
    'folder-root']={16898671463,{256,256},{0,257}},['arrow-left-circle']={16898614166,{256,256},{257,0}},['lamp-floor']={
    16898673794,{256,256},{257,257}},image={16898673447,{256,256},{257,257}},['badge-euro']={16898614945,{256,256},{0,257}},
    bike={16898615570,{256,256},{257,0}},option={16898730417,{256,256},{0,257}},['scroll-text']={16898734065,{256,256},{257,
    257}},['toggle-right']={16898788789,{256,256},{257,514}},['ferris-wheel']={16898669897,{256,256},{257,514}},[
    'camera-off']={16898617146,{256,256},{257,0}},['function-square']={16898672004,{256,256},{514,0}},group={16898672700,{
    256,256},{0,514}},codesandbox={16898619015,{256,256},{514,257}},expand={16898669772,{256,256},{514,257}},['tent-tree']={
    16898788248,{256,256},{514,0}},settings={16898734421,{256,256},{514,0}},bitcoin={16898615570,{256,256},{0,514}},[
    'thumbs-up']={16898788660,{256,256},{257,257}},['calendar-search']={16898617053,{256,256},{514,257}},['hand-platter']={
    16898672829,{256,256},{257,257}},['circle-x']={16898618049,{256,256},{514,257}},['file-diff']={16898670072,{256,256},{
    514,257}},['archive-restore']={16898613699,{256,256},{0,514}},['clock-10']={16898618392,{256,256},{257,514}},['dice-1']=
    {16898669042,{256,256},{0,257}},['copy-x']={16898619423,{256,256},{514,257}},['folder-open-dot']={16898671263,{256,256},
    {514,257}},['axis-3d']={16898614755,{256,256},{257,257}},['arrow-down-1-0']={16898613869,{256,256},{257,0}},[
    'clipboard-check']={16898618228,{256,256},{0,257}},['file-x']={16898670620,{256,256},{257,257}},diff={16898669271,{256,
    256},{0,0}},dot={16898669433,{256,256},{257,514}},castle={16898617325,{256,256},{0,257}},['power-circle']={16898732262,{
    256,256},{514,0}},['fast-forward']={16898669897,{256,256},{257,257}},['mail-minus']={16898675156,{256,256},{257,0}},[
    'file-minus-2']={16898670241,{256,256},{0,257}},paintbrush={16898730641,{256,256},{257,514}},cast={16898617325,{256,256}
    ,{257,0}},['parking-square-off']={16898731301,{256,256},{0,257}},['clipboard-pen']={16898618392,{256,256},{0,0}},[
    'settings-2']={16898734421,{256,256},{0,257}},['alarm-clock-off']={16898612819,{256,256},{0,257}},['ice-cream-2']={
    16898673358,{256,256},{257,257}},list={16898674684,{256,256},{257,0}},['file-pie-chart']={16898670241,{256,256},{514,514
    }},['square-arrow-right']={16898735664,{256,256},{257,0}},['scissors-square-dashed-bottom']={16898733817,{256,256},{514,
    514}},['remove-formatting']={16898733146,{256,256},{257,257}},['bookmark-check']={16898616524,{256,256},{0,514}},
    cannabis={16898617146,{256,256},{257,514}},['file-plus-2']={16898670367,{256,256},{0,0}},['bookmark-x']={16898616524,{
    256,256},{514,514}},['a-arrow-up']={16898612629,{256,256},{257,0}},['chevron-right-circle']={16898617509,{256,256},{514,
    0}},caravan={16898617249,{256,256},{257,257}},['file-text']={16898670469,{256,256},{514,0}},['vibrate-off']={16898790439
    ,{256,256},{0,257}},['mail-check']={16898675156,{256,256},{0,0}},['square-split-vertical']={16898736398,{256,256},{257,
    514}},['file-type-2']={16898670469,{256,256},{257,257}},['file-code']={16898670072,{256,256},{257,257}},['file-volume']=
    {16898670620,{256,256},{257,0}},['flag-triangle-left']={16898670775,{256,256},{257,514}},['square-equal']={16898736072,{
    256,256},{0,257}},['scan-barcode']={16898733674,{256,256},{514,257}},['cassette-tape']={16898617325,{256,256},{0,0}},[
    'battery-low']={16898615240,{256,256},{257,257}},['utility-pole']={16898790259,{256,256},{514,257}},folder={16898671684,
    {256,256},{257,0}},signpost={16898734905,{256,256},{514,0}},['file-edit']={16898670171,{256,256},{0,0}},['globe-2']={
    16898672599,{256,256},{0,257}},landmark={16898673999,{256,256},{0,0}},['fish-symbol']={16898670775,{256,256},{257,257}},
    ['form-input']={16898671684,{256,256},{0,514}},loader={16898674684,{256,256},{257,257}},bold={16898615799,{256,256},{257
    ,257}},['dice-2']={16898669042,{256,256},{514,0}},['file-type']={16898670469,{256,256},{0,514}},['book-user']={
    16898616524,{256,256},{0,257}},beer={16898615374,{256,256},{257,514}},['gantt-chart-square']={16898672166,{256,256},{0,
    257}},ghost={16898672166,{256,256},{514,514}},globe={16898672599,{256,256},{257,257}},['satellite-dish']={16898733534,{
    256,256},{514,514}},binary={16898615570,{256,256},{0,257}},['move-diagonal']={16898729572,{256,256},{514,0}},[
    'table-cells-merge']={16898787819,{256,256},{0,257}},['door-closed']={16898669433,{256,256},{0,514}},['image-minus']={
    16898673447,{256,256},{0,0}},utensils={16898790259,{256,256},{0,514}},['paw-print']={16898731301,{256,256},{514,514}},[
    'bar-chart-4']={16898615143,{256,256},{514,0}},['book-x']={16898616524,{256,256},{514,0}},['panel-bottom-close']={
    16898730821,{256,256},{257,0}},['hand-heart']={16898672829,{256,256},{257,0}},['file-code-2']={16898670072,{256,256},{
    514,0}},['move-down-left']={16898729572,{256,256},{257,257}},indent={16898673523,{256,256},{257,0}},joystick={
    16898673616,{256,256},{0,257}},keyboard={16898673794,{256,256},{257,0}},['toggle-left']={16898788789,{256,256},{514,257}
    },skull={16898734905,{256,256},{257,514}},['route-off']={16898733415,{256,256},{257,257}},['dice-6']={16898669042,{256,
    256},{257,514}},lightbulb={16898674337,{256,256},{514,514}},key={16898673616,{256,256},{514,514}},['clock-11']={
    16898618392,{256,256},{514,514}},['list-video']={16898674572,{256,256},{514,514}},['ticket-plus']={16898788660,{256,256}
    ,{514,514}},['square-dashed-bottom']={16898735845,{256,256},{514,257}},['layout-panel-top']={16898674182,{256,256},{514,
    257}},['more-vertical']={16898729337,{256,256},{257,0}},['monitor-pause']={16898728878,{256,256},{514,514}},[
    'book-open-check']={16898616322,{256,256},{514,0}},projector={16898732504,{256,256},{0,0}},['lasso-select']={16898673999
    ,{256,256},{0,514}},maximize={16898675359,{256,256},{514,514}},['text-quote']={16898788479,{256,256},{257,257}},[
    'image-up']={16898673447,{256,256},{514,0}},['message-square-quote']={16898728402,{256,256},{0,0}},bus={16898616879,{256
    ,256},{514,257}},['square-arrow-down-right']={16898735593,{256,256},{514,0}},['bed-single']={16898615374,{256,256},{514,
    0}},['list-music']={16898674572,{256,256},{257,0}},['file-spreadsheet']={16898670367,{256,256},{514,514}},['heart-pulse'
    ]={16898673115,{256,256},{514,514}},['clipboard-list']={16898618228,{256,256},{0,514}},video={16898790439,{256,256},{0,
    514}},['contact-round']={16898619347,{256,256},{0,514}},battery={16898615240,{256,256},{257,514}},microscope={
    16898728659,{256,256},{514,0}},['message-circle-question']={16898675752,{256,256},{0,514}},['file-badge']={16898669984,{
    256,256},{0,514}},['battery-warning']={16898615240,{256,256},{514,257}},['git-pull-request']={16898672450,{256,256},{514
    ,257}},['arrow-down-from-line']={16898613869,{256,256},{257,257}},briefcase={16898616757,{256,256},{514,257}},biohazard=
    {16898615570,{256,256},{514,0}},moon={16898729141,{256,256},{514,514}},['heading-6']={16898673115,{256,256},{257,0}},[
    'scale-3d']={16898733674,{256,256},{514,0}},['chevron-down-circle']={16898617411,{256,256},{257,257}},['mail-x']={
    16898675156,{256,256},{257,514}},['square-dashed-mouse-pointer']={16898735845,{256,256},{514,514}},['user-cog']={
    16898789825,{256,256},{257,0}},['lock-open']={16898674825,{256,256},{257,0}},['mouse-pointer-square-dashed']={
    16898729337,{256,256},{514,257}},pizza={16898731819,{256,256},{514,514}},['pc-case']={16898731419,{256,256},{0,0}},[
    'arrow-up-wide-narrow']={16898614574,{256,256},{0,257}},['mouse-pointer']={16898729337,{256,256},{514,514}},['clock-5']=
    {16898618583,{256,256},{257,257}},dices={16898669042,{256,256},{514,514}},['rotate-ccw']={16898733415,{256,256},{257,0}}
    ,['align-horizontal-justify-center']={16898613353,{256,256},{0,257}},mouse={16898729572,{256,256},{0,0}},antenna={
    16898613613,{256,256},{514,514}},['memory-stick']={16898675673,{256,256},{257,257}},['scan-eye']={16898733674,{256,256},
    {257,514}},['bean-off']={16898615374,{256,256},{0,0}},['square-check']={16898735664,{256,256},{514,514}},unlock={
    16898789451,{256,256},{514,514}},highlighter={16898673271,{256,256},{0,514}},['loader-circle']={16898674684,{256,256},{
    514,0}},['hard-drive-upload']={16898672829,{256,256},{514,514}},['gallery-vertical-end']={16898672004,{256,256},{257,514
    }},['menu-square']={16898675673,{256,256},{0,514}},['hand-coins']={16898672829,{256,256},{0,0}},['notepad-text']={
    16898730298,{256,256},{257,257}},orbit={16898730417,{256,256},{514,0}},['package-open']={16898730417,{256,256},{514,514}
    },clock={16898618763,{256,256},{0,0}},['file-pen']={16898670241,{256,256},{257,514}},['git-compare-arrows']={16898672316
    ,{256,256},{0,514}},['cloud-sun-rain']={16898618899,{256,256},{257,257}},['align-horizontal-justify-start']={16898613353
    ,{256,256},{257,257}},['grid-2x2']={16898672700,{256,256},{0,0}},percent={16898731539,{256,256},{514,0}},vibrate={
    16898790439,{256,256},{514,0}},['calendar-plus']={16898617053,{256,256},{257,257}},brain={16898616757,{256,256},{0,257}}
    ,['arrow-down-z-a']={16898614020,{256,256},{514,514}},bath={16898615240,{256,256},{257,0}},['panel-right-close']={
    16898731024,{256,256},{0,257}},['unlink-2']={16898789451,{256,256},{0,514}},paperclip={16898731166,{256,256},{514,257}},
    ['parking-circle']={16898731301,{256,256},{0,0}},['folder-check']={16898671139,{256,256},{0,0}},['parking-square']={
    16898731301,{256,256},{514,0}},['book-key']={16898616080,{256,256},{514,514}},ribbon={16898733317,{256,256},{257,257}},
    microwave={16898728659,{256,256},{257,257}},['air-vent']={16898612629,{256,256},{514,257}},['library-big']={16898674337,
    {256,256},{0,257}},['file-json']={16898670171,{256,256},{0,514}},['folder-open']={16898671263,{256,256},{257,514}},[
    'monitor-off']={16898728878,{256,256},{257,514}},['square-scissors']={16898736398,{256,256},{514,0}},['move-up-left']={
    16898729752,{256,256},{257,0}},brush={16898616757,{256,256},{514,514}},['folder-heart']={16898671263,{256,256},{0,0}},
    hash={16898672954,{256,256},{0,257}},['arrow-up-1-0']={16898614275,{256,256},{0,514}},['arrow-right']={16898614275,{256,
    256},{514,0}},['arrow-up-a-z']={16898614275,{256,256},{514,257}},['badge-x']={16898615022,{256,256},{257,257}},[
    'panel-bottom-inactive']={16898730821,{256,256},{514,0}},['file-video-2']={16898670469,{256,256},{257,514}},[
    'phone-call']={16898731539,{256,256},{0,514}},construction={16898619347,{256,256},{514,0}},['swatch-book']={16898787671,
    {256,256},{257,257}},['receipt-cent']={16898732855,{256,256},{0,0}},['badge-pound-sterling']={16898615022,{256,256},{257
    ,0}},['folder-archive']={16898671019,{256,256},{514,514}},['folder-symlink']={16898671463,{256,256},{0,514}},[
    'columns-3']={16898619182,{256,256},{0,257}},ban={16898615022,{256,256},{257,514}},['message-square-x']={16898728402,{
    256,256},{0,514}},['paint-roller']={16898730641,{256,256},{0,514}},plug={16898732061,{256,256},{0,0}},gamepad={
    16898672166,{256,256},{257,0}},['book-minus']={16898616322,{256,256},{0,257}},popsicle={16898732262,{256,256},{257,0}},[
    'building-2']={16898616879,{256,256},{514,0}},['circle-slash-2']={16898618049,{256,256},{257,0}},['rectangle-horizontal'
    ]={16898733036,{256,256},{257,0}},cake={16898616953,{256,256},{257,0}},['cloud-rain']={16898618899,{256,256},{0,257}},[
    'maximize-2']={16898675359,{256,256},{257,514}},['redo-2']={16898733036,{256,256},{257,257}},wrench={16898791187,{256,
    256},{514,257}},['repeat-2']={16898733146,{256,256},{514,257}},codepen={16898619015,{256,256},{0,514}},reply={
    16898733317,{256,256},{0,257}},['flag-triangle-right']={16898670775,{256,256},{514,514}},['rotate-ccw-square']={
    16898733415,{256,256},{0,0}},['scan-search']={16898733817,{256,256},{257,0}},bell={16898615428,{256,256},{0,514}},[
    'grid-3x3']={16898672700,{256,256},{257,0}},save={16898733674,{256,256},{0,257}},['music-3']={16898729752,{256,256},{257
    ,514}},focus={16898671019,{256,256},{0,514}},['user-check']={16898789644,{256,256},{514,257}},proportions={16898732504,{
    256,256},{257,0}},['alert-octagon']={16898613044,{256,256},{257,0}},plane={16898731919,{256,256},{0,257}},['webhook-off'
    ]={16898790996,{256,256},{257,0}},carrot={16898617249,{256,256},{0,514}},['square-arrow-left']={16898735593,{256,256},{0
    ,514}},['file-cog']={16898670072,{256,256},{0,514}},heart={16898673271,{256,256},{0,0}},['scan-face']={16898733674,{256,
    256},{514,514}},['folder-down']={16898671139,{256,256},{0,514}},['layout-template']={16898674182,{256,256},{257,514}},
    mailbox={16898675359,{256,256},{0,0}},home={16898673271,{256,256},{257,514}},['traffic-cone']={16898788908,{256,256},{
    514,257}},scissors={16898734065,{256,256},{257,0}},split={16898735455,{256,256},{257,514}},twitter={16898789303,{256,256
    },{0,257}},['locate-off']={16898674684,{256,256},{514,257}},forklift={16898671684,{256,256},{257,257}},[
    'square-arrow-out-up-left']={16898735593,{256,256},{514,514}},component={16898619182,{256,256},{514,514}},[
    'panels-left-bottom']={16898731166,{256,256},{514,0}},['message-square-diff']={16898675863,{256,256},{514,0}},[
    'book-marked']={16898616322,{256,256},{257,0}},['alarm-plus']={16898612819,{256,256},{514,257}},['bluetooth-connected']=
    {16898615799,{256,256},{0,0}},unlink={16898789451,{256,256},{514,257}},signal={16898734905,{256,256},{257,0}},slack={
    16898734905,{256,256},{514,514}},['file-volume-2']={16898670620,{256,256},{0,0}},['pound-sterling']={16898732262,{256,
    256},{0,257}},power={16898732262,{256,256},{514,257}},['skip-forward']={16898734905,{256,256},{514,257}},['m-square']={
    16898674825,{256,256},{257,514}},['git-merge']={16898672450,{256,256},{0,0}},['file-box']={16898669984,{256,256},{514,
    514}},['align-justify']={16898613353,{256,256},{257,514}},['paint-bucket']={16898730641,{256,256},{257,257}},wallpaper={
    16898790791,{256,256},{0,0}},filter={16898670775,{256,256},{0,0}},glasses={16898672599,{256,256},{257,0}},['piggy-bank']
    ={16898731819,{256,256},{257,0}},['square-play']={16898736237,{256,256},{514,514}},shell={16898734421,{256,256},{514,514
    }},['cloud-off']={16898618899,{256,256},{0,0}},['check-check']={16898617325,{256,256},{0,514}},activity={16898612629,{
    256,256},{0,514}},axe={16898614755,{256,256},{514,0}},['plane-takeoff']={16898731919,{256,256},{257,0}},snowflake={
    16898735175,{256,256},{0,257}},['cloud-rain-wind']={16898618899,{256,256},{257,0}},['square-plus']={16898736398,{256,256
    },{0,0}},['dice-5']={16898669042,{256,256},{514,257}},['search-slash']={16898734065,{256,256},{514,514}},['file-axis-3d'
    ]={16898669984,{256,256},{514,0}},['receipt-euro']={16898732855,{256,256},{257,0}},['square-radical']={16898736398,{256,
    256},{0,257}},['cloud-drizzle']={16898618763,{256,256},{514,0}},['bug-play']={16898616879,{256,256},{257,0}},[
    'align-vertical-distribute-start']={16898613509,{256,256},{0,514}},layout={16898674182,{256,256},{514,514}},[
    'square-stack']={16898736398,{256,256},{514,514}},['tally-5']={16898788033,{256,256},{514,514}},squirrel={16898736597,{
    256,256},{514,257}},['pen-square']={16898731419,{256,256},{0,257}},['folder-lock']={16898671263,{256,256},{257,257}},[
    'circle-divide']={16898617884,{256,256},{257,0}},['case-sensitive']={16898617249,{256,256},{257,514}},sunset={
    16898787671,{256,256},{0,257}},linkedin={16898674482,{256,256},{257,257}},['life-buoy']={16898674337,{256,256},{0,514}},
    ['circle-play']={16898617944,{256,256},{257,514}},['tally-4']={16898788033,{256,256},{257,514}},['volume-2']={
    16898790615,{256,256},{257,0}},['battery-charging']={16898615240,{256,256},{0,257}},['russian-ruble']={16898733534,{256,
    256},{257,257}},['wallet-minimal']={16898790615,{256,256},{257,514}},['earth-lock']={16898669689,{256,256},{514,0}},
    footprints={16898671684,{256,256},{514,0}},['text-cursor-input']={16898788479,{256,256},{0,257}},building={16898616879,{
    256,256},{257,257}},['lock-keyhole-open']={16898674684,{256,256},{514,514}},twitch={16898789303,{256,256},{257,0}},[
    'thermometer-sun']={16898788660,{256,256},{257,0}},['switch-camera']={16898787671,{256,256},{514,257}},club={16898619015
    ,{256,256},{257,0}},['shield-plus']={16898734564,{256,256},{257,514}},['alarm-check']={16898612629,{256,256},{514,514}},
    ['bell-minus']={16898615428,{256,256},{257,0}},['log-in']={16898674825,{256,256},{514,0}},['bot-message-square']={
    16898616650,{256,256},{0,257}},drum={16898669562,{256,256},{257,514}},['arrow-up-z-a']={16898614574,{256,256},{514,0}},
    sun={16898787671,{256,256},{0,0}},['layers-3']={16898674182,{256,256},{0,0}},['zoom-out']={16898791349,{256,256},{514,
    257}},['file-key']={16898670171,{256,256},{257,514}},tractor={16898788908,{256,256},{0,514}},['school-2']={16898733817,{
    256,256},{0,514}},['scissors-line-dashed']={16898733817,{256,256},{257,514}},['text-select']={16898788479,{256,256},{514
    ,257}},['file-search']={16898670367,{256,256},{0,514}},['unfold-vertical']={16898789451,{256,256},{0,257}},[
    'ticket-check']={16898788660,{256,256},{0,514}},pyramid={16898732504,{256,256},{514,0}},['hard-drive']={16898672954,{256
    ,256},{0,0}},['user-cog-2']={16898789825,{256,256},{0,0}},['refresh-cw-off']={16898733146,{256,256},{0,0}},[
    'external-link']={16898669772,{256,256},{257,514}},['picture-in-picture-2']={16898731683,{256,256},{257,514}},[
    'file-x-2']={16898670620,{256,256},{514,0}},['flower-2']={16898671019,{256,256},{514,0}},['calendar-x']={16898617053,{
    256,256},{514,514}},['user-round-check']={16898789825,{256,256},{514,257}},['user-round']={16898790047,{256,256},{514,0}
    },['link-2-off']={16898674482,{256,256},{257,0}},['keyboard-music']={16898673794,{256,256},{0,0}},['star-half']={
    16898736597,{256,256},{514,514}},['user-x']={16898790047,{256,256},{514,514}},['code-xml']={16898619015,{256,256},{514,0
    }},['trending-up']={16898789153,{256,256},{257,0}},mails={16898675359,{256,256},{257,0}},['brain-cog']={16898616757,{256
    ,256},{257,0}},tablet={16898788033,{256,256},{0,0}},['users-round']={16898790259,{256,256},{0,257}},pi={16898731683,{256
    ,256},{257,257}},trash={16898789012,{256,256},{514,0}},dock={16898669433,{256,256},{257,0}},['hdmi-port']={16898672954,{
    256,256},{257,257}},braces={16898616650,{256,256},{257,514}},['case-upper']={16898617249,{256,256},{514,514}},['move-3d'
    ]={16898729572,{256,256},{257,0}},wallet={16898790615,{256,256},{514,514}},croissant={16898668482,{256,256},{514,0}},[
    'monitor-speaker']={16898729141,{256,256},{0,257}},waves={16898790791,{256,256},{257,514}},barcode={16898615143,{256,256
    },{514,514}},lock={16898674825,{256,256},{0,257}},['wheat-off']={16898790996,{256,256},{257,257}},bed={16898615374,{256,
    256},{257,257}},quote={16898732504,{256,256},{0,514}},divide={16898669271,{256,256},{257,514}},grape={16898672599,{256,
    256},{514,514}},['play-square']={16898731919,{256,256},{257,257}},['party-popper']={16898731301,{256,256},{257,257}},[
    'file-video']={16898670469,{256,256},{514,514}},university={16898789451,{256,256},{257,257}},['user-circle-2']={
    16898789644,{256,256},{257,514}},truck={16898789153,{256,256},{514,257}},box={16898616650,{256,256},{0,514}},[
    'calendar-range']={16898617053,{256,256},{0,514}},subscript={16898736967,{256,256},{514,0}},['zap-off']={16898791349,{
    256,256},{514,0}},['square-check-big']={16898735664,{256,256},{257,514}},['wand-sparkles']={16898790791,{256,256},{0,257
    }},['square-chevron-up']={16898735845,{256,256},{514,0}},['circle-ellipsis']={16898617884,{256,256},{0,514}},[
    'laptop-minimal']={16898673999,{256,256},{514,0}},['radio-receiver']={16898732665,{256,256},{257,0}},sofa={16898735175,{
    256,256},{514,0}},['square-asterisk']={16898735664,{256,256},{0,514}},wine={16898791187,{256,256},{0,257}},cookie={
    16898619423,{256,256},{0,0}},['message-square-more']={16898675863,{256,256},{514,257}},clapperboard={16898618228,{256,
    256},{257,0}},euro={16898669772,{256,256},{0,514}},['dice-3']={16898669042,{256,256},{257,257}},['heart-off']={
    16898673115,{256,256},{257,514}},['clipboard-minus']={16898618228,{256,256},{514,257}},info={16898673523,{256,256},{257,
    257}},['move-horizontal']={16898729572,{256,256},{257,514}},['file-sliders']={16898670367,{256,256},{257,514}},frown={
    16898672004,{256,256},{0,0}},['cloud-hail']={16898618763,{256,256},{0,514}},['cup-soda']={16898668755,{256,256},{0,0}},[
    'cable-car']={16898616879,{256,256},{257,514}},['lock-keyhole']={16898674825,{256,256},{0,0}},sword={16898787671,{256,
    256},{257,514}},play={16898731919,{256,256},{0,514}},['laptop-2']={16898673999,{256,256},{0,257}},earth={16898669689,{
    256,256},{257,257}},slice={16898735040,{256,256},{257,0}},['land-plot']={16898673794,{256,256},{514,514}},milk={
    16898728659,{256,256},{257,514}},['circle-user']={16898618049,{256,256},{0,514}},['align-left']={16898613353,{256,256},{
    514,514}},['circle-slash']={16898618049,{256,256},{0,257}},contact={16898619347,{256,256},{514,257}},['rotate-cw-square'
    ]={16898733415,{256,256},{0,257}},atom={16898614574,{256,256},{514,514}},['package-x']={16898730641,{256,256},{0,257}},[
    'bed-double']={16898615374,{256,256},{0,257}},anchor={16898613613,{256,256},{0,514}},['circle-dot']={16898617884,{256,
    256},{257,257}},['git-commit-horizontal']={16898672316,{256,256},{514,0}},['git-commit-vertical']={16898672316,{256,256}
    ,{257,257}},['message-circle-code']={16898675673,{256,256},{514,514}},['folder-git-2']={16898671139,{256,256},{257,514}}
    ,['message-square-code']={16898675863,{256,256},{257,0}},['mail-plus']={16898675156,{256,256},{514,0}},[
    'diamond-percent']={16898669042,{256,256},{0,0}},['message-circle-heart']={16898675752,{256,256},{257,0}},[
    'arrow-big-left-dash']={16898613777,{256,256},{514,0}},['circle-arrow-out-down-left']={16898617705,{256,256},{514,257}},
    dumbbell={16898669689,{256,256},{0,0}},['file-music']={16898670241,{256,256},{257,257}},['alert-triangle']={16898613044,
    {256,256},{0,257}},['chevrons-right-left']={16898617626,{256,256},{257,257}},scale={16898733674,{256,256},{257,257}},
    eraser={16898669772,{256,256},{257,257}},['flashlight-off']={16898670919,{256,256},{514,0}},['panel-top-open']={
    16898731166,{256,256},{257,0}},['cloud-lightning']={16898618763,{256,256},{514,257}},ungroup={16898789451,{256,256},{514
    ,0}},notebook={16898730298,{256,256},{0,257}},['power-square']={16898732262,{256,256},{0,514}},sprout={16898735593,{256,
    256},{0,0}},['square-menu']={16898736072,{256,256},{514,514}},['mic-vocal']={16898728659,{256,256},{257,0}},[
    'monitor-smartphone']={16898729141,{256,256},{257,0}},laptop={16898673999,{256,256},{257,257}},['scan-line']={
    16898733817,{256,256},{0,0}},['clock-4']={16898618583,{256,256},{514,0}},['square-arrow-up']={16898735664,{256,256},{257
    ,257}},copyright={16898668288,{256,256},{0,0}},['monitor-up']={16898729141,{256,256},{257,257}},['unlock-keyhole']={
    16898789451,{256,256},{257,514}},usb={16898789644,{256,256},{514,0}},rocket={16898733317,{256,256},{0,514}},[
    'arrow-down-to-line']={16898614020,{256,256},{0,514}},['book-plus']={16898616322,{256,256},{514,257}},['refresh-ccw']={
    16898733036,{256,256},{514,514}},['venetian-mask']={16898790439,{256,256},{257,0}},['calendar-check-2']={16898616953,{
    256,256},{514,0}},['arrow-down-square']={16898614020,{256,256},{514,0}},spline={16898735455,{256,256},{257,257}},mail={
    16898675156,{256,256},{514,514}},['git-pull-request-create-arrow']={16898672450,{256,256},{514,0}},['library-square']={
    16898674337,{256,256},{514,0}},['circle-check']={16898617803,{256,256},{257,257}},['square-arrow-up-right']={16898735664
    ,{256,256},{514,0}},['book-text']={16898616322,{256,256},{257,514}},user={16898790259,{256,256},{0,0}},['file-key-2']={
    16898670171,{256,256},{514,257}},['gallery-horizontal']={16898672004,{256,256},{0,514}},['circle-chevron-right']={
    16898617803,{256,256},{257,514}},['timer-off']={16898788789,{256,256},{514,0}},['arrow-big-right-dash']={16898613777,{
    256,256},{0,514}},['wallet-2']={16898790615,{256,256},{0,514}},cloud={16898618899,{256,256},{257,514}},triangle={
    16898789153,{256,256},{257,257}},backpack={16898614755,{256,256},{514,257}},lamp={16898673794,{256,256},{257,514}},
    flower={16898671019,{256,256},{257,257}},youtube={16898791349,{256,256},{0,257}},['upload-cloud']={16898789644,{256,256}
    ,{257,0}},lasso={16898673999,{256,256},{514,257}},['arrow-down-right']={16898614020,{256,256},{0,257}},sailboat={
    16898733534,{256,256},{0,514}},receipt={16898732855,{256,256},{514,514}},['bell-ring']={16898615428,{256,256},{257,257}}
    ,['heart-crack']={16898673115,{256,256},{0,514}},['tree-deciduous']={16898789012,{256,256},{257,257}},[
    'fire-extinguisher']={16898670775,{256,256},{0,257}},['baggage-claim']={16898615022,{256,256},{514,257}},['image-off']={
    16898673447,{256,256},{257,0}},['arrow-left-to-line']={16898614166,{256,256},{0,514}},['layout-grid']={16898674182,{256,
    256},{514,0}},['pi-square']={16898731683,{256,256},{514,0}},['clock-3']={16898618583,{256,256},{0,257}},[
    'square-chevron-right']={16898735845,{256,256},{0,257}},navigation={16898730065,{256,256},{257,257}},['filter-x']={
    16898670620,{256,256},{514,514}},['bar-chart-3']={16898615143,{256,256},{0,257}},['map-pin']={16898675359,{256,256},{514
    ,0}},['arrow-down-right-from-circle']={16898614020,{256,256},{0,0}},['shopping-bag']={16898734664,{256,256},{0,514}},[
    'chevron-right']={16898617509,{256,256},{0,514}},['tally-1']={16898788033,{256,256},{257,257}},ampersand={16898613613,{
    256,256},{514,0}},['arrow-up-from-line']={16898614410,{256,256},{257,0}},['shopping-cart']={16898734664,{256,256},{257,
    514}},['user-minus-2']={16898789825,{256,256},{0,257}},vote={16898790615,{256,256},{257,257}},['alarm-smoke']={
    16898612819,{256,256},{257,514}},['file-line-chart']={16898670171,{256,256},{514,514}},['file-input']={16898670171,{256,
    256},{514,0}},['clock-8']={16898618583,{256,256},{257,514}},['server-cog']={16898734242,{256,256},{257,514}},[
    'cloud-cog']={16898618763,{256,256},{257,0}},blend={16898615570,{256,256},{514,257}},['search-x']={16898734242,{256,256}
    ,{0,0}},['radio-tower']={16898732665,{256,256},{0,257}},['list-tree']={16898674572,{256,256},{257,514}},droplet={
    16898669562,{256,256},{0,514}},['panel-right-open']={16898731024,{256,256},{0,514}},eye={16898669897,{256,256},{0,0}},
    siren={16898734905,{256,256},{257,257}},star={16898736776,{256,256},{257,0}},banana={16898615022,{256,256},{514,514}},[
    'panel-top']={16898731166,{256,256},{0,257}},donut={16898669433,{256,256},{257,257}},telescope={16898788248,{256,256},{0
    ,257}},['circle-equal']={16898617884,{256,256},{514,257}},['arrow-up-right']={16898614410,{256,256},{514,514}},
    calculator={16898616953,{256,256},{0,257}},magnet={16898674825,{256,256},{514,514}},crown={16898668482,{256,256},{257,
    514}},subtitles={16898736967,{256,256},{257,257}},['brick-wall']={16898616757,{256,256},{514,0}},[
    'message-circle-dashed']={16898675752,{256,256},{0,0}},['leafy-green']={16898674337,{256,256},{257,0}},[
    'message-square-dot']={16898675863,{256,256},{257,257}},['arrow-down-a-z']={16898613869,{256,256},{0,257}},copyleft={
    16898619423,{256,256},{514,514}},['monitor-play']={16898729141,{256,256},{0,0}},['text-cursor']={16898788479,{256,256},{
    514,0}},['minimize-2']={16898728659,{256,256},{514,514}},disc={16898669271,{256,256},{257,257}},locate={16898674684,{256
    ,256},{257,514}},cone={16898619347,{256,256},{0,257}},['heading-1']={16898672954,{256,256},{0,514}},['file-image']={
    16898670171,{256,256},{0,257}},sparkles={16898735175,{256,256},{514,514}},palette={16898730641,{256,256},{514,514}},[
    'user-plus-2']={16898789825,{256,256},{257,257}},['gallery-thumbnails']={16898672004,{256,256},{514,257}},['book-up']={
    16898616524,{256,256},{257,0}},cpu={16898668482,{256,256},{0,0}},['split-square-horizontal']={16898735455,{256,256},{0,
    514}},['thumbs-down']={16898788660,{256,256},{514,0}},merge={16898675673,{256,256},{257,514}},['circle-dashed']={
    16898617884,{256,256},{0,0}},['bar-chart-big']={16898615143,{256,256},{257,257}},['test-tubes']={16898788479,{256,256},{
    257,0}},hospital={16898673358,{256,256},{257,0}},haze={16898672954,{256,256},{514,0}},plus={16898732061,{256,256},{514,0
    }},['align-vertical-space-around']={16898613613,{256,256},{0,0}},['key-square']={16898673616,{256,256},{257,514}},
    palmtree={16898730821,{256,256},{0,0}},['file-audio']={16898669984,{256,256},{0,257}},kanban={16898673616,{256,256},{0,
    514}},['sliders-vertical']={16898735040,{256,256},{514,0}},apple={16898613699,{256,256},{257,257}},['wine-off']={
    16898791187,{256,256},{257,0}},['check-circle']={16898617325,{256,256},{257,514}},cuboid={16898668482,{256,256},{514,514
    }},['square-code']={16898735845,{256,256},{257,257}},['bug-off']={16898616879,{256,256},{0,0}},[
    'circle-arrow-out-up-left']={16898617705,{256,256},{514,514}},['corner-right-down']={16898668288,{256,256},{0,514}},[
    'plug-zap-2']={16898731919,{256,256},{257,514}},['heading-2']={16898672954,{256,256},{514,257}},['square-activity']={
    16898735593,{256,256},{257,0}},['package-plus']={16898730641,{256,256},{0,0}},['cigarette-off']={16898617705,{256,256},{
    257,0}},['align-vertical-justify-start']={16898613509,{256,256},{514,514}},['power-off']={16898732262,{256,256},{257,257
    }},['undo-2']={16898789303,{256,256},{257,514}},router={16898733415,{256,256},{514,257}},['tower-control']={16898788908,
    {256,256},{514,0}},['git-branch']={16898672316,{256,256},{0,257}},shovel={16898734664,{256,256},{514,514}},share={
    16898734421,{256,256},{514,257}},['wallet-cards']={16898790615,{256,256},{514,257}},['square-arrow-out-down-right']={
    16898735593,{256,256},{257,514}},['circuit-board']={16898618049,{256,256},{514,514}},shield={16898734664,{256,256},{257,
    0}},['bar-chart-2']={16898615143,{256,256},{257,0}},['cloud-snow']={16898618899,{256,256},{514,0}},['file-question']={
    16898670367,{256,256},{0,257}},['arrow-big-up-dash']={16898613777,{256,256},{257,514}},['folder-closed']={16898671139,{
    256,256},{0,257}},['smartphone-nfc']={16898735040,{256,256},{514,257}},network={16898730065,{256,256},{0,514}},[
    'file-bar-chart']={16898669984,{256,256},{257,514}},['user-round-x']={16898790047,{256,256},{0,257}},['signal-low']={
    16898734792,{256,256},{257,514}},['mail-question']={16898675156,{256,256},{257,257}},['clipboard-plus']={16898618392,{
    256,256},{257,0}},['file-minus']={16898670241,{256,256},{514,0}},['list-end']={16898674482,{256,256},{257,514}},torus={
    16898788908,{256,256},{0,0}},['arrow-down-left']={16898613869,{256,256},{257,514}},['chevrons-right']={16898617626,{256,
    256},{0,514}},['file-badge-2']={16898669984,{256,256},{257,257}},['message-square-reply']={16898728402,{256,256},{257,0}
    },['corner-down-right']={16898668288,{256,256},{0,257}},['gauge-circle']={16898672166,{256,256},{257,257}},['users-2']={
    16898790259,{256,256},{257,0}},['lamp-wall-down']={16898673794,{256,256},{0,514}},['square-bottom-dashed-scissors']={
    16898735664,{256,256},{514,257}},['repeat']={16898733146,{256,256},{257,514}},['ellipsis-vertical']={16898669772,{256,
    256},{0,0}},snail={16898735175,{256,256},{257,0}},check={16898617411,{256,256},{257,0}},['square-parking']={16898736237,
    {256,256},{514,0}},['align-horizontal-justify-end']={16898613353,{256,256},{514,0}},['mail-search']={16898675156,{256,
    256},{0,514}},['align-vertical-distribute-end']={16898613509,{256,256},{257,257}},soup={16898735175,{256,256},{257,257}}
    ,airplay={16898612629,{256,256},{257,514}},pentagon={16898731419,{256,256},{514,514}},['rocking-chair']={16898733317,{
    256,256},{514,257}},['between-horizontal-start']={16898615428,{256,256},{257,514}},['monitor-x']={16898729141,{256,256},
    {0,514}},['octagon-pause']={16898730298,{256,256},{514,514}},['square-kanban']={16898736072,{256,256},{0,514}},[
    'square-pen']={16898736237,{256,256},{257,257}},['rectangle-vertical']={16898733036,{256,256},{0,257}},[
    'panels-right-bottom']={16898731166,{256,256},{257,257}},['gantt-chart']={16898672166,{256,256},{514,0}},octagon={
    16898730417,{256,256},{257,0}},ticket={16898788789,{256,256},{0,257}},pocket={16898732061,{256,256},{0,514}},['link-2']=
    {16898674482,{256,256},{0,257}},['train-front']={16898788908,{256,256},{514,514}},['spray-can']={16898735455,{256,256},{
    514,514}},['arrow-up-0-1']={16898614275,{256,256},{257,257}},album={16898612819,{256,256},{514,514}},replace={
    16898733317,{256,256},{0,0}},['move-right']={16898729752,{256,256},{0,0}},['hand-helping']={16898672829,{256,256},{0,257
    }},['list-collapse']={16898674482,{256,256},{514,257}},gauge={16898672166,{256,256},{0,514}},store={16898736776,{256,256
    },{514,514}},['circle-arrow-down']={16898617705,{256,256},{257,257}},['notebook-pen']={16898730065,{256,256},{514,514}},
    ['egg-fried']={16898669689,{256,256},{514,257}},ligature={16898674337,{256,256},{514,257}},['sticky-note']={16898736776,
    {256,256},{514,257}},['corner-right-up']={16898668288,{256,256},{514,257}},['badge-help']={16898614945,{256,256},{514,0}
    },['panel-top-inactive']={16898731166,{256,256},{0,0}},['user-round-plus']={16898790047,{256,256},{0,0}},[
    'panel-left-close']={16898730821,{256,256},{514,257}},rewind={16898733317,{256,256},{514,0}},fuel={16898672004,{256,256}
    ,{257,0}},['divide-circle']={16898669271,{256,256},{0,514}},['square-arrow-out-up-right']={16898735664,{256,256},{0,0}},
    ['chevrons-down-up']={16898617626,{256,256},{0,0}},['message-square-text']={16898728402,{256,256},{514,0}},[
    'user-round-search']={16898790047,{256,256},{257,0}},scan={16898733817,{256,256},{514,0}},['monitor-down']={16898728878,
    {256,256},{514,257}},['play-circle']={16898731919,{256,256},{514,0}},['file-digit']={16898670072,{256,256},{257,514}},
    slash={16898735040,{256,256},{0,0}},['split-square-vertical']={16898735455,{256,256},{514,257}},aperture={16898613699,{
    256,256},{257,0}},['arrow-right-left']={16898614275,{256,256},{0,0}},['helping-hand']={16898673271,{256,256},{514,0}},[
    'flask-conical-off']={16898670919,{256,256},{0,514}},['circle-gauge']={16898617884,{256,256},{514,514}},crosshair={
    16898668482,{256,256},{514,257}},['move-down-right']={16898729572,{256,256},{0,514}},['text-search']={16898788479,{256,
    256},{0,514}},['square-slash']={16898736398,{256,256},{0,514}},sandwich={16898733534,{256,256},{257,514}},factory={
    16898669897,{256,256},{0,257}},['chef-hat']={16898617411,{256,256},{0,257}},['arrow-down-to-dot']={16898614020,{256,256}
    ,{257,257}},['image-plus']={16898673447,{256,256},{0,257}},['file-archive']={16898669984,{256,256},{0,0}},['signal-high'
    ]={16898734792,{256,256},{514,257}},inbox={16898673447,{256,256},{257,514}},['flip-horizontal-2']={16898670919,{256,256}
    ,{514,514}},['book-type']={16898616322,{256,256},{514,514}},['file-signature']={16898670367,{256,256},{514,257}},[
    'align-horizontal-space-between']={16898613353,{256,256},{514,257}},['bookmark-minus']={16898616524,{256,256},{514,257}}
    ,['calendar-check']={16898616953,{256,256},{257,257}},['database-zap']={16898668755,{256,256},{257,257}},droplets={
    16898669562,{256,256},{514,257}},boxes={16898616650,{256,256},{514,257}},['bell-electric']={16898615428,{256,256},{0,0}}
    ,['bar-chart']={16898615143,{256,256},{257,514}},['layout-list']={16898674182,{256,256},{257,257}},link={16898674482,{
    256,256},{514,0}},['download-cloud']={16898669433,{256,256},{514,514}},['alarm-clock-plus']={16898612819,{256,256},{514,
    0}},['circle-dollar-sign']={16898617884,{256,256},{0,257}},['activity-square']={16898612629,{256,256},{257,257}},[
    'arrow-up-square']={16898614574,{256,256},{0,0}},['receipt-pound-sterling']={16898732855,{256,256},{257,257}},grab={
    16898672599,{256,256},{514,257}},['align-center-horizontal']={16898613044,{256,256},{514,0}},undo={16898789451,{256,256}
    ,{0,0}},ratio={16898732665,{256,256},{514,514}},minimize={16898728878,{256,256},{0,0}},['user-square-2']={16898790047,{
    256,256},{0,514}},heading={16898673115,{256,256},{0,257}},['panel-top-close']={16898731024,{256,256},{257,514}},[
    'grip-horizontal']={16898672700,{256,256},{0,257}},['boom-box']={16898616650,{256,256},{257,0}},package={16898730641,{
    256,256},{514,0}},['user-round-minus']={16898789825,{256,256},{514,514}},['file-audio-2']={16898669984,{256,256},{257,0}
    },['align-end-horizontal']={16898613044,{256,256},{514,257}},mountain={16898729337,{256,256},{514,0}},[
    'arrow-down-left-square']={16898613869,{256,256},{514,257}},['folder-kanban']={16898671263,{256,256},{0,257}},[
    'octagon-x']={16898730417,{256,256},{0,0}},languages={16898673999,{256,256},{257,0}},['file-json-2']={16898670171,{256,
    256},{257,257}},['alarm-clock-check']={16898612819,{256,256},{0,0}},['refresh-cw']={16898733146,{256,256},{257,0}},medal
    ={16898675673,{256,256},{0,0}},['beer-off']={16898615374,{256,256},{514,257}},['search-code']={16898734065,{256,256},{
    257,514}},['square-parking-off']={16898736237,{256,256},{0,257}},['notebook-text']={16898730298,{256,256},{257,0}},[
    'arrow-right-to-line']={16898614275,{256,256},{0,257}},['ticket-minus']={16898788660,{256,256},{514,257}},[
    'test-tube-diagonal']={16898788248,{256,256},{514,514}},['rows-4']={16898733534,{256,256},{0,0}},['pencil-line']={
    16898731419,{256,256},{0,514}},['door-open']={16898669433,{256,256},{514,257}},['arrow-down-circle']={16898613869,{256,
    256},{514,0}},['pen-line']={16898731419,{256,256},{257,0}},file={16898670620,{256,256},{0,514}},['git-compare']={
    16898672316,{256,256},{514,257}},['pocket-knife']={16898732061,{256,256},{257,257}},['book-copy']={16898616080,{256,256}
    ,{0,257}},['panel-left-inactive']={16898730821,{256,256},{514,514}},['car-front']={16898617249,{256,256},{257,0}},[
    'align-start-horizontal']={16898613509,{256,256},{257,0}},['reply-all']={16898733317,{256,256},{257,0}},[
    'cloud-moon-rain']={16898618763,{256,256},{257,514}},['clipboard-type']={16898618392,{256,256},{514,0}},['contact-2']={
    16898619347,{256,256},{257,257}},['list-todo']={16898674572,{256,256},{514,257}},tablets={16898788033,{256,256},{257,0}}
    ,['pie-chart']={16898731819,{256,256},{0,0}},['list-start']={16898674572,{256,256},{0,514}},milestone={16898728659,{256,
    256},{0,514}},['a-large-small']={16898612629,{256,256},{0,257}},ship={16898734664,{256,256},{514,0}},['percent-circle']=
    {16898731539,{256,256},{0,0}},radiation={16898732504,{256,256},{514,514}},['code-2']={16898619015,{256,256},{0,257}},[
    'tablet-smartphone']={16898787819,{256,256},{514,514}},['phone-forwarded']={16898731539,{256,256},{514,257}},[
    'gallery-vertical']={16898672004,{256,256},{514,514}},['arrow-right-from-line']={16898614166,{256,256},{514,514}},webcam
    ={16898790996,{256,256},{0,0}},['square-power']={16898736398,{256,256},{257,0}},['circle-help']={16898617944,{256,256},{
    0,0}},['bring-to-front']={16898616757,{256,256},{257,514}},archive={16898613699,{256,256},{257,514}},figma={16898669897,
    {256,256},{514,514}},school={16898733817,{256,256},{514,257}},download={16898669562,{256,256},{0,0}},piano={16898731683,
    {256,256},{0,514}},['line-chart']={16898674482,{256,256},{0,0}},folders={16898671684,{256,256},{0,257}},['mail-warning']
    ={16898675156,{256,256},{514,257}},vault={16898790259,{256,256},{514,514}},['pause-circle']={16898731301,{256,256},{0,
    514}},['mic-2']={16898728402,{256,256},{514,514}},['chevrons-left-right']={16898617626,{256,256},{0,257}},redo={
    16898733036,{256,256},{514,257}},['file-lock']={16898670241,{256,256},{257,0}},radar={16898732504,{256,256},{257,514}},[
    'circle-fading-plus']={16898617884,{256,256},{257,514}},workflow={16898791187,{256,256},{514,0}},['undo-dot']={
    16898789303,{256,256},{514,514}},target={16898788248,{256,256},{257,0}},['corner-left-down']={16898668288,{256,256},{514
    ,0}},['indent-increase']={16898673523,{256,256},{0,0}},drama={16898669562,{256,256},{0,257}},['arrow-down-up']={
    16898614020,{256,256},{514,257}},baseline={16898615240,{256,256},{0,0}},martini={16898675359,{256,256},{514,257}},
    contrast={16898619347,{256,256},{514,514}},['shield-ban']={16898734564,{256,256},{257,0}},syringe={16898787819,{256,256}
    ,{0,0}},['chevron-left-circle']={16898617509,{256,256},{0,0}},['book-check']={16898616080,{256,256},{257,0}},['nut-off']
    ={16898730298,{256,256},{0,514}},['book-lock']={16898616322,{256,256},{0,0}},['panel-right-inactive']={16898731024,{256,
    256},{257,257}},['briefcase-medical']={16898616757,{256,256},{0,514}},bookmark={16898616650,{256,256},{0,0}},[
    'heading-5']={16898673115,{256,256},{0,0}},['align-vertical-justify-end']={16898613509,{256,256},{257,514}},['hop-off']=
    {16898673271,{256,256},{514,514}},warehouse={16898790791,{256,256},{257,257}},['plus-square']={16898732061,{256,256},{0,
    257}},['drafting-compass']={16898669562,{256,256},{257,0}},['save-all']={16898733674,{256,256},{257,0}},['plus-circle']=
    {16898732061,{256,256},{257,0}},['square-sigma']={16898736398,{256,256},{257,257}},['clipboard-signature']={16898618392,
    {256,256},{0,257}},['fold-horizontal']={16898671019,{256,256},{514,257}},['notepad-text-dashed']={16898730298,{256,256},
    {514,0}},['glass-water']={16898672599,{256,256},{0,0}},['book-headphones']={16898616080,{256,256},{0,514}},[
    'credit-card']={16898668482,{256,256},{0,257}},['message-circle']={16898675863,{256,256},{0,0}},['square-pilcrow']={
    16898736237,{256,256},{257,514}},radical={16898732665,{256,256},{0,0}},['tally-3']={16898788033,{256,256},{514,257}},[
    'panel-bottom-open']={16898730821,{256,256},{257,257}},['kanban-square-dashed']={16898673616,{256,256},{514,0}},[
    'book-audio']={16898616080,{256,256},{0,0}},['file-search-2']={16898670367,{256,256},{257,257}},['receipt-russian-ruble'
    ]={16898732855,{256,256},{0,514}},['square-arrow-up-left']={16898735664,{256,256},{0,257}},['locate-fixed']={16898674684
    ,{256,256},{0,514}},['clock-9']={16898618583,{256,256},{514,514}},pen={16898731419,{256,256},{257,257}},['navigation-2']
    ={16898730065,{256,256},{0,257}},['candy-cane']={16898617146,{256,256},{257,257}},['book-open']={16898616322,{256,256},{
    0,514}},['user-check-2']={16898789644,{256,256},{0,514}},['gamepad-2']={16898672166,{256,256},{0,0}},['badge-info']={
    16898614945,{256,256},{0,514}},wheat={16898790996,{256,256},{0,514}},['roller-coaster']={16898733317,{256,256},{257,514}
    },['arrow-down-right-square']={16898614020,{256,256},{257,0}},['shield-minus']={16898734564,{256,256},{0,514}},
    thermometer={16898788660,{256,256},{0,257}},dessert={16898668755,{256,256},{257,514}},eclipse={16898669689,{256,256},{0,
    514}},church={16898617705,{256,256},{0,0}},combine={16898619182,{256,256},{0,514}},cylinder={16898668755,{256,256},{0,
    257}},['badge-japanese-yen']={16898614945,{256,256},{514,257}},['calendar-plus-2']={16898617053,{256,256},{514,0}},[
    'receipt-text']={16898732855,{256,256},{257,514}},film={16898670620,{256,256},{257,514}},['book-down']={16898616080,{256
    ,256},{257,257}},asterisk={16898614574,{256,256},{514,257}},cable={16898616879,{256,256},{514,514}},['file-output']={
    16898670241,{256,256},{0,514}},['disc-album']={16898669271,{256,256},{514,0}},['percent-square']={16898731539,{256,256},
    {0,257}},['arrow-down-0-1']={16898613869,{256,256},{0,0}},captions={16898617249,{256,256},{0,0}},diameter={16898668755,{
    256,256},{514,514}},bone={16898615799,{256,256},{257,514}},['umbrella-off']={16898789303,{256,256},{257,257}},[
    'badge-alert']={16898614755,{256,256},{257,514}},flashlight={16898670919,{256,256},{257,257}},['folder-pen']={
    16898671463,{256,256},{0,0}},cross={16898668482,{256,256},{0,514}},['badge-dollar-sign']={16898614945,{256,256},{257,0}}
    ,['ice-cream-bowl']={16898673358,{256,256},{0,514}},worm={16898791187,{256,256},{257,257}},['square-arrow-down-left']={
    16898735593,{256,256},{0,257}},['share-2']={16898734421,{256,256},{0,514}},['circle-arrow-out-down-right']={16898617705,
    {256,256},{257,514}},['ear-off']={16898669689,{256,256},{257,0}},wifi={16898790996,{256,256},{514,514}},[
    'message-square-off']={16898675863,{256,256},{257,514}},['tv-2']={16898789153,{256,256},{514,514}},fish={16898670775,{
    256,256},{0,514}},sliders={16898735040,{256,256},{257,257}},['stretch-horizontal']={16898736967,{256,256},{0,0}},
    currency={16898668755,{256,256},{257,0}},coffee={16898619015,{256,256},{257,514}},['message-circle-reply']={16898675752,
    {256,256},{514,257}},route={16898733415,{256,256},{0,514}},['triangle-right']={16898789153,{256,256},{514,0}},[
    'folder-clock']={16898671139,{256,256},{257,0}},['circle-off']={16898617944,{256,256},{0,257}},['message-square-plus']={
    16898675863,{256,256},{514,514}},type={16898789303,{256,256},{514,0}},webhook={16898790996,{256,256},{0,257}},[
    'candlestick-chart']={16898617146,{256,256},{514,0}},phone={16898731683,{256,256},{0,257}},['package-2']={16898730417,{
    256,256},{0,514}},['chevrons-left']={16898617626,{256,256},{514,0}},['pointer-off']={16898732061,{256,256},{257,514}},
    turtle={16898789153,{256,256},{257,514}},camera={16898617146,{256,256},{0,257}},['thermometer-snowflake']={16898788660,{
    256,256},{0,0}},clipboard={16898618392,{256,256},{0,514}},['send-horizontal']={16898734242,{256,256},{0,257}},[
    'bluetooth-searching']={16898615799,{256,256},{0,257}},['arrow-up-to-line']={16898614574,{256,256},{257,0}},['wrap-text'
    ]={16898791187,{256,256},{0,514}},['file-check-2']={16898670072,{256,256},{0,0}},['badge-percent']={16898614945,{256,256
    },{514,514}},shuffle={16898734792,{256,256},{514,0}},refrigerator={16898733146,{256,256},{0,257}},['rows-3']={
    16898733415,{256,256},{514,514}},sigma={16898734792,{256,256},{0,514}},['milk-off']={16898728659,{256,256},{514,257}},[
    'file-check']={16898670072,{256,256},{257,0}},['pin-off']={16898731819,{256,256},{0,514}},['clock-1']={16898618392,{256,
    256},{514,257}},['file-heart']={16898670171,{256,256},{257,0}},beaker={16898615240,{256,256},{514,514}},space={
    16898735175,{256,256},{0,514}},users={16898790259,{256,256},{514,0}},['shield-question']={16898734564,{256,256},{514,514
    }},['arrow-up-circle']={16898614275,{256,256},{257,514}},['corner-up-left']={16898668288,{256,256},{257,514}},['clock-6'
    ]={16898618583,{256,256},{0,514}},['layout-dashboard']={16898674182,{256,256},{0,257}},['key-round']={16898673616,{256,
    256},{514,257}},headphones={16898673115,{256,256},{514,0}},tv={16898789303,{256,256},{0,0}},['brain-circuit']={
    16898616757,{256,256},{0,0}},['bar-chart-horizontal-big']={16898615143,{256,256},{0,514}},rss={16898733534,{256,256},{0,
    257}},['file-stack']={16898670469,{256,256},{0,0}},['at-sign']={16898614574,{256,256},{257,514}},code={16898619015,{256,
    256},{257,257}},['calendar-minus']={16898617053,{256,256},{257,0}},music={16898730065,{256,256},{0,0}},handshake={
    16898672829,{256,256},{514,257}},['graduation-cap']={16898672599,{256,256},{257,514}},tornado={16898788789,{256,256},{
    514,514}},['copy-plus']={16898619423,{256,256},{257,257}},stamp={16898736597,{256,256},{257,514}},cherry={16898617411,{
    256,256},{514,0}},shrink={16898734792,{256,256},{257,0}},['circle-arrow-out-up-right']={16898617803,{256,256},{0,0}},meh
    ={16898675673,{256,256},{514,0}},['search-check']={16898734065,{256,256},{514,257}},crop={16898668482,{256,256},{257,257
    }},['columns-2']={16898619182,{256,256},{257,0}},['mouse-pointer-square']={16898729337,{256,256},{257,514}},[
    'indent-decrease']={16898673447,{256,256},{514,514}},['align-center-vertical']={16898613044,{256,256},{257,257}},[
    'wand-2']={16898790791,{256,256},{257,0}},anvil={16898613699,{256,256},{0,0}},['align-start-vertical']={16898613509,{256
    ,256},{0,257}},['cloud-fog']={16898618763,{256,256},{257,257}},accessibility={16898612629,{256,256},{514,0}},layers={
    16898674182,{256,256},{257,0}},['percent-diamond']={16898731539,{256,256},{257,0}},['package-check']={16898730417,{256,
    256},{514,257}},['chevron-first']={16898617411,{256,256},{257,514}},pencil={16898731419,{256,256},{257,514}},[
    'database-backup']={16898668755,{256,256},{514,0}},['list-x']={16898674684,{256,256},{0,0}},shapes={16898734421,{256,256
    },{257,257}},['move-down']={16898729572,{256,256},{514,257}},['corner-up-right']={16898668288,{256,256},{514,514}},
    computer={16898619347,{256,256},{0,0}},pin={16898731819,{256,256},{514,257}},['phone-off']={16898731683,{256,256},{0,0}}
    ,['clipboard-x']={16898618392,{256,256},{257,257}},fullscreen={16898672004,{256,256},{0,257}},[
    'align-horizontal-distribute-start']={16898613353,{256,256},{257,0}},['redo-dot']={16898733036,{256,256},{0,514}},[
    'cloud-moon']={16898618763,{256,256},{514,514}},['stretch-vertical']={16898736967,{256,256},{257,0}},[
    'message-square-warning']={16898728402,{256,256},{257,257}},['file-plus']={16898670367,{256,256},{257,0}},[
    'git-pull-request-arrow']={16898672450,{256,256},{257,0}},guitar={16898672700,{256,256},{514,257}},tangent={16898788248,
    {256,256},{0,0}},['bell-dot']={16898615374,{256,256},{514,514}},['panel-bottom']={16898730821,{256,256},{0,514}},[
    'flame-kindling']={16898670919,{256,256},{257,0}},['table-2']={16898787819,{256,256},{257,0}},[
    'align-horizontal-space-around']={16898613353,{256,256},{0,514}},server={16898734421,{256,256},{257,0}},[
    'briefcase-business']={16898616757,{256,256},{257,257}},diamond={16898669042,{256,256},{257,0}},blinds={16898615570,{256
    ,256},{257,514}},weight={16898790996,{256,256},{514,0}},candy={16898617146,{256,256},{514,257}},['volume-1']={
    16898790615,{256,256},{0,0}},['table-properties']={16898787819,{256,256},{0,514}},['git-fork']={16898672316,{256,256},{
    257,514}},recycle={16898733036,{256,256},{514,0}},['mountain-snow']={16898729337,{256,256},{0,257}},luggage={16898674825
    ,{256,256},{514,257}},['divide-square']={16898669271,{256,256},{514,257}},['folder-minus']={16898671263,{256,256},{0,514
    }},['phone-outgoing']={16898731683,{256,256},{257,0}},['smartphone-charging']={16898735040,{256,256},{0,514}},banknote={
    16898615143,{256,256},{0,0}},['train-track']={16898789012,{256,256},{0,0}},['folder-up']={16898671463,{256,256},{514,514
    }},['circle-percent']={16898617944,{256,256},{514,257}},['bell-plus']={16898615428,{256,256},{514,0}},fan={16898669897,{
    256,256},{514,0}},['disc-2']={16898669271,{256,256},{257,0}},['git-pull-request-draft']={16898672450,{256,256},{0,514}},
    coins={16898619182,{256,256},{0,0}},['square-divide']={16898736072,{256,256},{0,0}},scroll={16898734065,{256,256},{0,514
    }},['circle-arrow-right']={16898617803,{256,256},{257,0}},['candy-off']={16898617146,{256,256},{0,514}},['square-pi']={
    16898736237,{256,256},{514,257}},['arrow-left-right']={16898614166,{256,256},{514,0}},['lightbulb-off']={16898674337,{
    256,256},{257,514}},['panels-top-left']={16898731166,{256,256},{0,514}},['move-up-right']={16898729752,{256,256},{0,257}
    },['message-square-share']={16898728402,{256,256},{0,257}},annoyed={16898613613,{256,256},{257,514}},['test-tube']={
    16898788479,{256,256},{0,0}},['user-circle']={16898789644,{256,256},{514,514}},['cooking-pot']={16898619423,{256,256},{
    257,0}},['case-lower']={16898617249,{256,256},{514,257}},['alarm-clock-minus']={16898612819,{256,256},{257,0}},[
    'square-user']={16898736597,{256,256},{0,257}},square={16898736597,{256,256},{257,257}},['mail-open']={16898675156,{256,
    256},{0,257}},['square-function']={16898736072,{256,256},{514,0}},['arrow-up-left-from-circle']={16898614410,{256,256},{
    0,257}},variable={16898790259,{256,256},{257,514}},['arrow-up-right-square']={16898614410,{256,256},{257,514}},[
    'badge-indian-rupee']={16898614945,{256,256},{257,257}}}}end)()end,function()local b,c,d=a(3)local e return(function(...
    )return{PackageVersion='0.1.3',LucideVersion='0.363.0'}end)()end},{{1,2,{'Lucide'},{{2,2,{'Icons'}},{3,2,{'VersionInfo'}
    }}}},'0.4.1','WaxRuntime',string,task,setmetatable,error,next,table,unpack,coroutine,script,type,require,pcall,tostring,
    tonumber,_VERSION local v,w,x,y,z,A,B=k.insert,k.remove,k.freeze or function(v)return v end,m.wrap,f.sub,f.match,f.
    gmatch if t and z(t,1,4)=='Lune'then local C,D=q(p,'@lune/task')if C and D then g=D end end local C=g and g.defer local
    D,E,F,G,H,I,J,K,L=C or function(D,...)y(D)(...)end,{[1]='Folder',[2]='ModuleScript',[3]='Script',[4]='LocalScript',[5]=
    'StringValue'},{},{},{},{},{},{},{}local M,N={GetFullName={{},function(M)local N,O=M.Name,M.Parent while O do N=O.Name..
    '.'..N O=O.Parent end return N end},GetChildren={{},function(M)local N={}for O in j,L[M]do v(N,O)end return N end},
    GetDescendants={{},function(M)local N={}for O in j,L[M]do v(N,O)for P,Q in j,O:GetDescendants()do v(N,Q)end end return N
    end},FindFirstChild={{'string','boolean?'},function(M,N,O)local P=L[M]for Q in j,P do if Q.Name==N then return Q end end
    if O then for R in j,P do return R:FindFirstChild(N,true)end end end},FindFirstAncestor={{'string'},function(M,N)local O
    =M.Parent while O do if O.Name==N then return O end O=O.Parent end end},WaitForChild={{'string','number?'},function(M,N)
    return M:FindFirstChild(N)end}},{}for O,P in j,M do local Q,R,S=P[1],P[2],{}for T,U in j,Q do local V,W=A(U,
    '^([^%?]+)(%??)')S[T]={V,W}end N[O]=function(V,...)if not L[V]then i("Expected ':' not '.' calling member function "..O,
    2)end local W={...}for X,Y in j,S do local Z=W[X]local _,aa,ab=o(Z),Y[1],Y[2]if Z==nil and not ab then i('Argument '..Z
    ..' missing or nil',3)end if aa~='any'and _~=aa and not(_=='nil'and ab)then i('Argument '..X..' expects type "'..aa..
    '", got "'.._..'"',2)end end return R(V,...)end end local function aa(ab,Q,R)local S,T=(h({},{__mode='k'}))
    local function U(V)i(V..' is not a valid (virtual) member of '..ab..' "'..Q..'"',3)end local function V(W)i(
    'Unable to assign (virtual) property '..W..'. Property is read only',3)end local W,X={},{}X.__metatable=false X.__index=
    function(Y,Z)if Z=='ClassName'then return ab elseif Z=='Name'then return Q elseif Z=='Parent'then return R elseif ab==
    'StringValue'and Z=='Value'then return T else local _=N[Z]if _ then return _ end end for _ in j,S do if _.Name==Z then
    return _ end end U(Z)end X.__newindex=function(Y,Z,_)if Z=='ClassName'then V(Z)elseif Z=='Name'then Q=_ elseif Z==
    'Parent'then if _==W then return end if R~=nil then L[R][W]=nil end R=_ if _~=nil then L[_][W]=true end elseif ab==
    'StringValue'and Z=='Value'then T=_ else U(Z)end end X.__tostring=function()return Q end h(W,X)L[W]=S if R~=nil then L[R
    ][W]=true end return W end local function ab(Q,R)local S,T,U,V=Q[1],Q[2],Q[3],Q[4]local W=E[T]local X=U and w(U,1)or W
    local Y=aa(W,X,R)F[S]=Y if U then for Z,_ in j,U do Y[Z]=_ end end if V then for Z,_ in j,V do ab(_,Y)end end return Y
    end local Q=aa('Folder','['..e..']')for R,S in j,c do ab(S,Q)end for T,U in j,b do local V=F[T]G[V]=U H[V]=T local W=V.
    ClassName if W=='LocalScript'or W=='Script'then v(J,V)end end local function V(W)local X,Y=W.ClassName,I[W]if Y and X==
    'ModuleScript'then return l(Y)end local Z=G[W]local function _(ac)ac=r(ac)local ad,ae,af=W:GetFullName(),A(ac,
    '[^:]+:(%d+): (.+)')if not ae or not u then return ad..':*: '..(af or ac)end ae=s(ae)local ag=H[W]local ah=u[ag]local ai
    =ae-ah+1 if ai<0 then ai='?'end return ad..':'..ai..': '..af end if X=='LocalScript'or X=='Script'then local ac,ad=q(Z)
    if not ac then i(_(ad),0)end else local ac={q(Z)}local ad=w(ac,1)if not ad then local ae=w(ac,1)i(_(ae),0)end I[W]=ac
    return l(ac)end end function a(ac)local ad=F[ac]local function ae(af,...)local ag={q(af,...)}local ah=w(ag,1)if not ah
    then i(ag[1],3)end return l(ag)end local af=x(h({},{__index=K,__newindex=function(af,ag,ah)K[ag]=ah end,__len=function()
    return#K end,__iter=function()return j,K end}))local ag,ah=x{version=d,envname=e,shared=af,script=n,require=p},ad
    local function ai(W,...)local X,Y,Z=o(W),'Attempted to call require with a non-ModuleScript',
    'Attempted to call require with self'if X=='table'and L[W]then if W.ClassName~='ModuleScript'then i(Y,2)elseif W==ad
    then i(Z,2)end return V(W)elseif X=='string'and z(W,1,1)~='@'then if#W==0 then i(
    'Attempted to call require with empty string',2)end local _=ad if z(W,1,1)=='/'then _=Q elseif z(W,1,2)=='./'then W=z(W,
    3)end local aj for ak in B(W,'([^/]*)/?')do local al=ak if ak=='..'then al='Parent'end if al~=''then local am=_:
    FindFirstChild(al)if not am then local an=_.Parent if an then am=an:FindFirstChild(al)end end if am then _=am elseif ak
    ~=aj and ak~='init'and ak~='init.server'and ak~='init.client'then i('Virtual script path "'..W..'" not found',2)end end
    aj=ak end if _.ClassName~='ModuleScript'then i(Y,2)elseif _==ad then i(Z,2)end return V(_)end return ae(p,W,...)end
    return ag,ah,ai end for ac,ad in j,J do D(V,ad)end return V(Q:GetChildren()[1])
end

-- Module: init
__modules["init"] = function()
    
    -- AstralFlow UI | init.lua
    -- Public library entry point.
    
    local Window = __require("Core/Window")
    local KeybindManager = __require("Core/KeybindManager")
    local Theme = __require("Core/Theme")
    local Icons = __require("Utilities/Icons")
    local Popup = __require("Overlays/Popup")
    local PopupManager = __require("Core/PopupManager")
    local GlobalNotificationManager = __require("Core/GlobalNotificationManager")
    local NotificationManager = __require("Core/NotificationManager")
    
    local Library = {}
    
    Library.Name = "AstralFlow UI"
    Library.Version = "0.1.0-alpha"
    
    export type KeybindConflictPolicy = KeybindManager.ConflictPolicy
    export type KeybindBindingKind = KeybindManager.BindingKind
    export type KeybindBinding = KeybindManager.Binding
    export type KeybindConflict = KeybindManager.Conflict
    
    export type WindowConfig = Window.Config
    export type WindowObject = Window.WindowObject
    export type LoadingConfig = Window.LoadingConfig
    export type LoadingOptions = Window.LoadingOptions
    export type LoadingObject = Window.LoadingObject
    export type HomeConfig = Window.HomeConfig
    export type HomeOptions = Window.HomeOptions
    export type HomeSettings = Window.HomeSettings
    export type HomeStat = Window.HomeStat
    export type HomePageConfig = Window.HomePageConfig
    export type HomeEntryConfig = Window.HomeEntryConfig
    export type HomeTabConfig = Window.HomeTabConfig
    export type HomeTabOptions = Window.HomeTabOptions
    export type FloatingToggleConfig = Window.FloatingToggleConfig
    export type FloatingToggleOptions = Window.FloatingToggleOptions
    export type FloatingToggleSettings = Window.FloatingToggleSettings
    export type Palette = Theme.Palette
    export type DialogConfig = Window.DialogConfig
    export type DialogObject = Window.DialogObject
    export type PopupConfig = Popup.Config
    export type PopupObject = Popup.PopupObject
    export type NotificationConfig = GlobalNotificationManager.NotificationConfig
    export type NotificationObject = GlobalNotificationManager.NotificationObject
    
    export type NotificationConfiguration = {
        Theme: string?,
        Accent: Color3?,
        MaxVisibleNotifications: number?,
    }
    
    local GlobalThemeOverride: string? = nil
    local GlobalAccentOverride: Color3? = nil
    local Windows: { WindowObject } = {}
    local DefaultTheme = "Dark"
    local Popups = PopupManager.new()
    local GlobalNotifications = GlobalNotificationManager.new(Theme.Get(DefaultTheme))
    local DestroyingAll = false
    local DestroyGeneration = 0
    local SharedNotificationAPI: Window.NotificationAPI
    
    local function ResolveGlobalPalette(): Palette
        return Theme.Resolve(GlobalThemeOverride or DefaultTheme, GlobalAccentOverride)
    end
    
    local function RemoveWindow(Object: WindowObject)
        local Index = table.find(Windows, Object)
    
        if Index then
            table.remove(Windows, Index)
        end
    end
    
    local function CleanupWindows()
        for Index = #Windows, 1, -1 do
            if Windows[Index].IsClosed then
                table.remove(Windows, Index)
            end
        end
    end
    
    -- Window management
    
    function Library:CreateWindow(
        Config: WindowConfig?
    ): WindowObject
    
        assert(not DestroyingAll, "[AstralFlow] Cannot create a Window during library cleanup")
        local Generation = DestroyGeneration
        local Settings: WindowConfig = table.clone(Config or {})
    
        if Settings.Theme == nil then
            Settings.Theme = DefaultTheme
        end
    
        -- Legacy constructor capacity is an explicit update to the shared queue.
        local RequestedCapacity = Settings.MaxVisibleNotifications
        if RequestedCapacity ~= nil then
            assert(not GlobalNotifications:IsCleaningUp(), "[AstralFlow] Cannot configure notifications during cleanup")
            NotificationManager.ResolveCapacity(RequestedCapacity)
        end
    
        local Object = Window.new(Settings, SharedNotificationAPI)
        if Generation ~= DestroyGeneration or DestroyingAll or Object.IsClosed then
            Object:Close()
            error("[AstralFlow] Window creation was interrupted by library cleanup", 2)
        end
    
        table.insert(Windows, Object)
        Object._onClosed = function() RemoveWindow(Object) end
    
        Object.Gui.Destroying:Once(function()
            RemoveWindow(Object)
    
            if not Object.IsClosed then
                Object:Close()
            end
        end)
    
        if RequestedCapacity ~= nil then
            self:SetMaxVisibleNotifications(RequestedCapacity)
        end
    
        if Generation ~= DestroyGeneration or DestroyingAll or not Object:_finishStartup() then
            Object:Close()
            error("[AstralFlow] Window creation was interrupted before startup completed", 2)
        end
    
        return Object
    end
    
    -- Short factory alias: same implementation and return type.
    Library.Window = Library.CreateWindow
    
    function Library:GetWindows(): { WindowObject }
        CleanupWindows()
    
        return table.clone(Windows)
    end
    
    function Library:GetWindowCount(): number
        CleanupWindows()
    
        return #Windows
    end
    
    -- Global keybind management. Policy persists across DestroyAll, like an
    -- explicit library preference; callers can restore Allow explicitly.
    function Library:SetKeybindConflictPolicy(Policy: KeybindConflictPolicy): boolean
        assert(not DestroyingAll, "[AstralFlow] Cannot change keybind policy during cleanup")
        return KeybindManager._setConflictPolicy(Policy)
    end
    
    function Library:GetKeybindConflictPolicy(): KeybindConflictPolicy
        return KeybindManager._getConflictPolicy()
    end
    
    function Library:GetKeybinds(): {KeybindBinding}
        return KeybindManager._getBindings()
    end
    
    function Library:GetKeybindCount(): number
        return #KeybindManager._getBindings()
    end
    
    function Library:GetKeybindsForKey(Key: Enum.KeyCode?): {KeybindBinding}
        return KeybindManager._getBindingsForKey(Key)
    end
    
    function Library:HasKeybindConflict(Key: Enum.KeyCode?): boolean
        return KeybindManager._hasConflict(Key)
    end
    
    function Library:GetKeybindConflicts(): {KeybindConflict}
        return KeybindManager._getConflicts()
    end
    
    -- Global notification management
    
    function Library:Notify(Config: NotificationConfig?): NotificationObject
        assert(not DestroyingAll and not GlobalNotifications:IsCleaningUp(), "[AstralFlow] Cannot create a notification during cleanup")
        if GlobalNotifications:GetNotificationCount() == 0 then
            GlobalNotifications:SetPalette(ResolveGlobalPalette())
        end
        return GlobalNotifications:Notify(Config)
    end
    
    function Library:GetNotifications(): { NotificationObject }
        return GlobalNotifications:GetNotifications()
    end
    
    function Library:GetNotificationCount(): number
        return GlobalNotifications:GetNotificationCount()
    end
    
    function Library:GetVisibleNotifications(): { NotificationObject }
        return GlobalNotifications:GetVisibleNotifications()
    end
    
    function Library:GetVisibleNotificationCount(): number
        return GlobalNotifications:GetVisibleNotificationCount()
    end
    
    function Library:GetQueuedNotifications(): { NotificationObject }
        return GlobalNotifications:GetQueuedNotifications()
    end
    
    function Library:GetQueuedNotificationCount(): number
        return GlobalNotifications:GetQueuedNotificationCount()
    end
    
    function Library:GetMaxVisibleNotifications(): number
        return GlobalNotifications:GetMaxVisibleNotifications()
    end
    
    function Library:ClearNotifications()
        GlobalNotifications:ClearNotifications()
    end
    
    function Library:SetMaxVisibleNotifications(Value: number)
        assert(not DestroyingAll and not GlobalNotifications:IsCleaningUp(), "[AstralFlow] Cannot configure notifications during notification cleanup")
        GlobalNotifications:SetMaxVisibleNotifications(Value)
    end
    
    -- Global notification configuration
    
    function Library:ConfigureNotifications(Config: NotificationConfiguration)
        assert(not DestroyingAll and not GlobalNotifications:IsCleaningUp(), "[AstralFlow] Cannot configure notifications during notification cleanup")
        assert(type(Config) == "table", "[AstralFlow] Notification configuration must be a table")
    
        -- Validate the entire patch before changing any state.
        for Key in pairs(Config) do
            assert(Key == "Theme" or Key == "Accent" or Key == "MaxVisibleNotifications",
                "[AstralFlow] Unknown notification configuration property: " .. tostring(Key))
        end
    
        local NextTheme = GlobalThemeOverride
        local NextAccent = GlobalAccentOverride
        local NextCapacity = GlobalNotifications:GetMaxVisibleNotifications()
    
        if Config.Theme ~= nil then
            assert(type(Config.Theme) == "string" and Theme.Exists(Config.Theme),
                "[AstralFlow] Invalid global notification theme")
            NextTheme = Config.Theme
        end
        if Config.Accent ~= nil then
            assert(typeof(Config.Accent) == "Color3", "[AstralFlow] Accent must be a Color3")
            NextAccent = Config.Accent
        end
        if Config.MaxVisibleNotifications ~= nil then
            NextCapacity = NotificationManager.ResolveCapacity(Config.MaxVisibleNotifications)
        end
    
        local ChangesPalette = Config.Theme ~= nil or Config.Accent ~= nil
        local NextPalette = Theme.Resolve(NextTheme or DefaultTheme, NextAccent)
        GlobalThemeOverride = NextTheme
        GlobalAccentOverride = NextAccent
    
        -- Recolor queued objects before a capacity increase promotes them.
        if ChangesPalette then GlobalNotifications:SetPalette(NextPalette) end
        if Config.MaxVisibleNotifications ~= nil then
            GlobalNotifications:SetMaxVisibleNotifications(NextCapacity)
        end
    end
    
    function Library:GetNotificationConfiguration(): NotificationConfiguration
        return {
            Theme = GlobalThemeOverride,
            Accent = GlobalAccentOverride,
            MaxVisibleNotifications = GlobalNotifications:GetMaxVisibleNotifications(),
        }
    end
    
    function Library:ResetNotificationConfiguration()
        assert(not DestroyingAll and not GlobalNotifications:IsCleaningUp(), "[AstralFlow] Cannot configure notifications during notification cleanup")
        GlobalThemeOverride = nil
        GlobalAccentOverride = nil
        GlobalNotifications:SetPalette(ResolveGlobalPalette())
        GlobalNotifications:SetMaxVisibleNotifications(NotificationManager.ResolveCapacity(nil))
    end
    
    -- Window compatibility methods use this same library-level notification API.
    SharedNotificationAPI = {
        Notify = function(Config: NotificationConfig?)
            return Library:Notify(Config)
        end,
        GetNotifications = function()
            return Library:GetNotifications()
        end,
        GetNotificationCount = function()
            return Library:GetNotificationCount()
        end,
        ClearNotifications = function()
            return Library:ClearNotifications()
        end,
        SetMaxVisibleNotifications = function(Value: number)
            return Library:SetMaxVisibleNotifications(Value)
        end,
        GetMaxVisibleNotifications = function()
            return Library:GetMaxVisibleNotifications()
        end,
        GetVisibleNotifications = function()
            return Library:GetVisibleNotifications()
        end,
        GetVisibleNotificationCount = function()
            return Library:GetVisibleNotificationCount()
        end,
        GetQueuedNotifications = function()
            return Library:GetQueuedNotifications()
        end,
        GetQueuedNotificationCount = function()
            return Library:GetQueuedNotificationCount()
        end,
    }
    
    -- Popup management
    
    function Library:CreatePopup(Config: PopupConfig?): PopupObject
        assert(not DestroyingAll, "[AstralFlow] Cannot create a Popup during library cleanup")
        return Popups:Create(Config, DefaultTheme)
    end
    
    -- Concise overlay factory; shares the existing validation, registry and cleanup.
    function Library:Popup(Config: PopupConfig?): PopupObject
        return self:CreatePopup(Config)
    end
    
    function Library:GetPopups(): { PopupObject }
        return Popups:GetPopups()
    end
    
    function Library:GetPopupCount(): number
        return Popups:GetCount()
    end
    
    function Library:DestroyAllPopups()
        Popups:DestroyAll()
    end
    
    function Library:DestroyAll()
        if DestroyingAll then return end
        DestroyingAll = true
        DestroyGeneration += 1
        local Snapshot = table.clone(Windows)
        table.clear(Windows)
    
        local Failed = false
        local FirstError: any = nil
        local function Record(Ok: boolean, Problem: any)
            if not Ok and not Failed then
                Failed = true
                FirstError = Problem
            end
        end
    
        for _, Object in Snapshot do
            if not Object.IsClosed then
                Record(pcall(Object.Close, Object))
            end
        end
        Record(pcall(Popups.DestroyAll, Popups))
        Record(pcall(GlobalNotifications.Reset, GlobalNotifications))
        DestroyingAll = false
        if Failed then error(FirstError, 2) end
    end
    
    -- Theme management
    
    function Library:RegisterTheme(
        Name: string,
        Colors: Palette,
        BaseTheme: string?
    )
        Theme.Register(Name, Colors, BaseTheme)
    end
    
    function Library:GetThemes(): { string }
        return Theme.GetNames()
    end
    
    function Library:GetTheme(Name: string?): Palette
        return Theme.Get(if Name == nil then DefaultTheme else Name)
    end
    
    function Library:SetDefaultTheme(Name: string)
        assert(not DestroyingAll and not GlobalNotifications:IsCleaningUp(), "[AstralFlow] Cannot change theme during cleanup")
        assert(
            Theme.Exists(Name),
            "[AstralFlow] Unknown theme: " .. tostring(Name)
        )
    
        DefaultTheme = Name
        if GlobalNotifications:GetNotificationCount() == 0 then
            GlobalNotifications:SetPalette(ResolveGlobalPalette())
        end
    end
    
    function Library:GetDefaultTheme(): string
        return DefaultTheme
    end
    
    function Library:SetTheme(Name: string)
        self:SetDefaultTheme(Name)
        GlobalNotifications:SetPalette(ResolveGlobalPalette())
    
        for _, Object in self:GetWindows() do
            Object:SetTheme(Name)
        end
        for _, Object in self:GetPopups() do
            Object:SetTheme(Name)
        end
    end
    
    -- Library information
    
    function Library:GetVersion(): string
        return Library.Version
    end
    
    function Library:GetIcon(Name: string): Icons.IconData?
        return Icons.Get(Name)
    end
    
    function Library:GetIcons(): { string }
        return Icons.GetNames()
    end
    
    function Library:HasIcon(Name: string): boolean
        return Icons.Exists(Name)
    end
    
    return Library
end

return __require("init")
