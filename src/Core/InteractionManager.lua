--!strict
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
