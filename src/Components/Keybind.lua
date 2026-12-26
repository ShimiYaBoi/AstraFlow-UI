--!strict
-- AstralFlow UI | Stage 10.3.6 | Public conflict queries
-- Registered through Section:CreateKeybind.
local UserInputService = game:GetService("UserInputService")

local BaseComponent = require(script.Parent.BaseComponent)
local ValueModel = require(script.Parent.Parent.Core.KeybindValue)
local KeybindManager = require(script.Parent.Parent.Core.KeybindManager)
local Theme = require(script.Parent.Parent.Core.Theme)
local UI = require(script.Parent.Parent.Utilities.Instance)
local Icons = require(script.Parent.Parent.Utilities.Icons)
local Animation = require(script.Parent.Parent.Utilities.Tween)
local Dialog = require(script.Parent.Parent.Overlays.Dialog)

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