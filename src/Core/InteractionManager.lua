--!strict
-- AstralFlow UI | exclusive pointer gesture ownership (internal)
local RunService=game:GetService("RunService")
local UserInputService=game:GetService("UserInputService")
local Manager={}
type Lease={Owner: any, Pointer: any, Touch: boolean, Cancel: ()->(), Eligible: ()->boolean}
local Active: Lease?=nil
local Heartbeat: RBXScriptConnection?=nil
local Focus: RBXScriptConnection?=nil
local function Detach(): Lease?
    local Old=Active
    Active=nil
    if Heartbeat then Heartbeat:Disconnect(); Heartbeat=nil end
    if Focus then Focus:Disconnect(); Focus=nil end
    return Old
end
function Manager.CancelAll(): boolean
    local Old=Detach()
    if not Old then return false end
    local Ok,Problem=pcall(Old.Cancel)
    if not Ok then warn("[AstralFlow] Interaction cancellation failed: "..tostring(Problem)) end
    return true
end
function Manager.CancelWithin(Root: Instance): boolean
    local Current=Active
    if not Current then return false end
    local OwnerRoot=Current.Owner.Root
    if typeof(OwnerRoot)=="Instance" and (OwnerRoot==Root or OwnerRoot:IsDescendantOf(Root)) then
        return Manager.CancelAll()
    end
    return false
end
function Manager.IsOwner(Owner: any): boolean return Active~=nil and Active.Owner==Owner end
function Manager.IsBusy(): boolean return Active~=nil end
function Manager.Release(Owner: any): boolean
    if not Manager.IsOwner(Owner) then return false end
    Detach()
    return true
end
function Manager.Claim(Owner: any,Pointer: any,Touch: boolean,Cancel: ()->(),Eligible: ()->boolean): boolean
    if Active or Owner==nil or Pointer==nil or type(Touch)~="boolean" or not Eligible() then return false end
    Active={Owner=Owner,Pointer=Pointer,Touch=Touch,Cancel=Cancel,Eligible=Eligible}
    Heartbeat=RunService.Heartbeat:Connect(function()
        local Current=Active
        if Current then
            local Ok,Result=pcall(Current.Eligible)
            if not Ok or not Result then Manager.CancelAll() end
        end
    end)
    Focus=UserInputService.WindowFocusReleased:Connect(function() Manager.CancelAll() end)
    return true
end
function Manager.MatchesMove(Owner: any,Pointer: any,MouseMovement: boolean): boolean
    local Current=Active
    if not Current or Current.Owner~=Owner then return false end
    if not Current.Eligible() then Manager.CancelAll(); return false end
    if Current.Touch then return Pointer==Current.Pointer end
    return MouseMovement
end
function Manager.MatchesEnd(Owner: any,Pointer: any,MouseRelease: boolean): boolean
    local Current=Active
    if not Current or Current.Owner~=Owner then return false end
    if Current.Touch then return Pointer==Current.Pointer end
    return MouseRelease
end
function Manager._getState()
    return {Owner=if Active then Active.Owner else nil, Touch=if Active then Active.Touch else false,
        HeartbeatConnected=Heartbeat~=nil,FocusConnected=Focus~=nil}
end
return Manager
