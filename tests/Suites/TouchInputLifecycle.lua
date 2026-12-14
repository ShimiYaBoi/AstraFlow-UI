-- Permanent regression suite | Stage 11.3.6
return function(Context)
    local RS=game:GetService("ReplicatedStorage")
    local M=require(RS:WaitForChild("AstralFlow").Core.InteractionManager)
    local A,B={},{}
    local P,Q={},{}
    local State=Enum.UserInputState
    local Calls=0
    local function Eligible() return true end
    local function Cancel() Calls+=1 end
    local function Clear()
        M.CancelAll()
        Calls=0
        local S=M._getState()
        assert(not M.IsBusy() and not S.HeartbeatConnected and not S.FocusConnected and not S.PointerStateConnected,"Manager connection leak")
    end
    local function Claim(Owner,Pointer,Touch,OnCancel,Check)
        return M.Claim(Owner or A,Pointer or P,Touch==true,OnCancel or Cancel,Check or Eligible)
    end
    local function Owned(Owner,Touch)
        local S=M._getState()
        assert(M.IsOwner(Owner) and M.IsBusy() and S.Owner==Owner and S.Touch==Touch)
        assert(S.HeartbeatConnected and S.FocusConnected)
    end
    local function Idle()
        local S=M._getState()
        assert(not M.IsBusy() and S.Owner==nil and not S.HeartbeatConnected and not S.FocusConnected and not S.PointerStateConnected)
    end
    local function WaitIdle()
        local Deadline=os.clock()+2
        repeat task.wait() until not M.IsBusy() or os.clock()>=Deadline
        Idle()
    end
    Context:Defer(Clear)
    local function Test(Name,F)
        Context:Test(Name,function()
            local Ok,Err=xpcall(function() Clear(); F() end,debug.traceback)
            local Cleaned,Problem=xpcall(Clear,debug.traceback)
            if not Ok then error(Err,0) end
            if not Cleaned then error(Problem,0) end
        end)
    end
    Test("Idle defaults",function() Idle(); assert(not M.CancelAll() and not M.Release(A)) end)
    Test("Mouse claim",function() assert(Claim()); Owned(A,false) end)
    Test("Touch claim",function() assert(Claim(A,P,true)); Owned(A,true) end)
    Test("Second touch cannot claim",function() assert(Claim(A,P,true)); assert(not Claim(B,Q,true)); Owned(A,true) end)
    Test("Mouse cannot steal touch",function() assert(Claim(A,P,true)); assert(not Claim(B,Q,false)); Owned(A,true) end)
    Test("Touch cannot steal mouse",function() assert(Claim()); assert(not Claim(B,Q,true)); Owned(A,false) end)
    Test("Same owner cannot replace active pointer",function() assert(Claim(A,P,true)); assert(not Claim(A,Q,true)); Owned(A,true) end)
    Test("Touch owner movement",function() assert(Claim(A,P,true)); assert(M.MatchesMove(A,P,false)) end)
    Test("Unrelated pointer movement rejected",function() assert(Claim(A,P,true)); assert(not M.MatchesMove(A,Q,false)); Owned(A,true) end)
    Test("Unrelated owner movement rejected",function() assert(Claim(A,P,true)); assert(not M.MatchesMove(B,P,false)) end)
    Test("Touch lease ignores mouse movement",function() assert(Claim(A,P,true)); assert(not M.MatchesMove(A,P,true)) end)
    Test("Mouse lease ignores touch movement",function() assert(Claim()); assert(not M.MatchesMove(A,P,false)); assert(M.MatchesMove(A,Q,true)) end)
    Test("Touch matching end",function() assert(Claim(A,P,true)); assert(M.MatchesEnd(A,P,false)); assert(not M.MatchesEnd(A,P,true)); assert(M.Release(A)); Idle(); assert(Calls==0) end)
    Test("Unrelated release rejected",function() assert(Claim(A,P,true)); assert(not M.MatchesEnd(A,Q,false) and not M.MatchesEnd(B,P,false) and not M.Release(B)); Owned(A,true) end)
    Test("Mouse release unaffected",function() assert(Claim()); assert(M.MatchesEnd(A,Q,true) and not M.MatchesEnd(A,P,false)) end)
    Test("Touch begin and change ignored",function() assert(Claim(A,P,true)); assert(not M._processPointerState(P,State.Begin)); assert(not M._processPointerState(P,State.Change)); Owned(A,true) end)
    Test("Touch end cancels active lease",function() assert(Claim(A,P,true)); assert(M._processPointerState(P,State.End)); Idle(); assert(Calls==1) end)
    Test("Touch cancellation clears active lease",function() assert(Claim(A,P,true)); assert(M._processPointerState(P,State.Cancel)); Idle(); assert(Calls==1) end)
    Test("Other finger end ignored",function() assert(Claim(A,P,true)); assert(not M._processPointerState(Q,State.End)); Owned(A,true); assert(Calls==0) end)
    Test("Other finger cancellation ignored",function() assert(Claim(A,P,true)); assert(not M._processPointerState(Q,State.Cancel)); Owned(A,true) end)
    Test("Touch state does not cancel mouse lease",function() assert(Claim()); assert(not M._processPointerState(P,State.Cancel)); Owned(A,false) end)
    Test("Duplicate terminal state ignored",function() assert(Claim(A,P,true)); assert(M._processPointerState(P,State.End)); assert(not M._processPointerState(P,State.Cancel) and not M.CancelAll()); assert(Calls==1); Idle() end)
    Test("Stale pointer cannot cancel new lease",function() assert(Claim(A,P,true)); assert(M._processPointerState(P,State.End)); assert(Claim(B,Q,true)); assert(not M._processPointerState(P,State.Cancel)); Owned(B,true) end)
    Test("Explicit release disconnects without cancel callback",function() assert(Claim(A,P,true)); assert(M.Release(A)); Idle(); assert(Calls==0) end)
    Test("Eligibility false rejected",function() assert(not Claim(A,P,true,nil,function() return false end)); Idle() end)
    Test("Eligibility error rejected",function() assert(not Claim(A,P,true,nil,function() error("intentional eligibility test") end)); Idle() end)
    Test("Heartbeat cancels newly ineligible lease",function() local Enabled=true; assert(Claim(A,P,true,nil,function() return Enabled end)); Enabled=false; WaitIdle(); assert(Calls==1) end)
    Test("Move cancels newly ineligible lease",function() local Enabled=true; assert(Claim(A,P,true,nil,function() return Enabled end)); Enabled=false; assert(not M.MatchesMove(A,P,false)); Idle(); assert(Calls==1) end)
    Test("Cancellation error does not leak",function() assert(Claim(A,P,true,function() error("expected cancellation warning") end)); assert(M._processPointerState(P,State.Cancel)); Idle(); assert(Claim(B,Q,true)) end)
    Test("Cancellation callback can acquire new lease",function() assert(Claim(A,P,true,function() assert(not M.IsBusy()); assert(Claim(B,Q,true)) end)); assert(M._processPointerState(P,State.Cancel)); Owned(B,true); assert(M.Release(B)); Idle() end)
end
