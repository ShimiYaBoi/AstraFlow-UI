--!strict
-- AstralFlow UI | Stage 10.3.4 | Conflict resolution policies
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local ValueModel = require(script.Parent.KeybindValue)
local Dialog = require(script.Parent.Parent.Overlays.Dialog)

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