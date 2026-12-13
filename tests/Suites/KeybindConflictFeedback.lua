-- Stage 10.3.7 | Permanent regression: KeybindConflictFeedback
return function(Context)
    local Library=Context.Library
    local AF=game:GetService("ReplicatedStorage"):WaitForChild("AstralFlow")
    local M=require(AF.Core.KeybindManager)
    local K=Enum.KeyCode
    local function Clear()
        Library:SetKeybindConflictPolicy("Allow")
        Library:DestroyAll()
        task.wait()
    end
    local function New(Config)
        local W=Library:CreateWindow(Config or {Title="Manager test"})
        local T=W:CreateTab({Name="Main"})
        local S=T:CreateSection({Name="Bindings"})
        W:SelectTab(T)
        return W,S
    end
    local function State() return M._getState() end
    local function Test(Name,F)
        Context:Test(Name,function()
            Clear()
            local Ok,Err=xpcall(F,debug.traceback)
            local Clean,Problem=xpcall(Clear,debug.traceback)
            if not Ok then error(Err,0) end
            if not Clean then error(Problem,0) end
        end)
    end
    Context:Defer(Clear)
    local function Pair()
        local W,S=New()
        local A=S:CreateKeybind({Name="Inventory",Default=K.E})
        local B=S:CreateKeybind({Name="Sprint",Default=K.Q,Icon="keyboard"})
        M._setConflictPolicy("Reject")
        return W,S,A,B
    end
    local function Display(A) return A.Root.KeyDisplay end
    local function Attempt(A,Key) assert(A:StartRecording()); M._dispatchKeyboard(Key or K.E) end
    local function WaitFor(F)
        local Deadline=os.clock()+3
        repeat if F() then return end; task.wait() until os.clock()>=Deadline
        assert(F(),"Feedback timeout")
    end
    Test("Component conflict feedback",function() local W,S,A,B=Pair(); Attempt(B); assert(Display(B).Text=="Key in use" and B:IsRecording() and B:GetValue()==K.Q) end)
    Test("Window key feedback",function() local W,S,A,B=Pair(); Attempt(B,K.RightShift); assert(Display(B).Text=="Window key in use" and W:IsVisible() and B:IsRecording()) end)
    Test("Error text color",function() local W,S,A,B=Pair(); Attempt(B); assert(Display(B).TextColor3==B:GetPalette().Error) end)
    Test("Error stroke color",function() local W,S,A,B=Pair(); Attempt(B); assert(Display(B):FindFirstChildOfClass("UIStroke").Color==B:GetPalette().Error and B.Root:FindFirstChildOfClass("UIStroke").Color==B:GetPalette().Error) end)
    Test("Error icon color",function() local W,S,A,B=Pair(); Attempt(B); assert(B.Root.Icon.ImageColor3==B:GetPalette().Error) end)
    Test("Feedback expires into recording",function() local W,S,A,B=Pair(); Attempt(B); WaitFor(function() return Display(B).Text=="Press a key..." end); assert(B:IsRecording() and Display(B).TextColor3==B:GetPalette().Accent) end)
    Test("Retry succeeds immediately",function() local W,S,A,B=Pair(); Attempt(B); M._dispatchKeyboard(K.F); assert(Display(B).Text=="F" and not B:IsRecording()) end)
    Test("Escape clears feedback",function() local W,S,A,B=Pair(); Attempt(B); M._dispatchKeyboard(K.Escape); assert(Display(B).Text=="Q" and not B:IsRecording()) end)
    Test("Backspace clears feedback and binding",function() local W,S,A,B=Pair(); Attempt(B); M._dispatchKeyboard(K.Backspace); assert(Display(B).Text=="None" and not B:IsRecording() and B:GetValue()==nil) end)
    Test("Same key ends feedback",function() local W,S,A,B=Pair(); Attempt(B); M._dispatchKeyboard(K.Q); assert(Display(B).Text=="Q" and not B:IsRecording()) end)
    Test("Outside click clears feedback",function() local W,S,A,B=Pair(); Attempt(B); M._dispatchPointer(Vector2.new(-10000,-10000)); assert(Display(B).Text=="Q" and not B:IsRecording()) end)
    Test("Transfer clears old feedback",function() local W,S,A,B=Pair(); Attempt(B); assert(A:StartRecording() and Display(B).Text=="Q" and Display(A).Text=="Press a key...") end)
    Test("Disable clears feedback",function() local W,S,A,B=Pair(); Attempt(B); B:SetEnabled(false); assert(Display(B).Text=="Q" and not B:IsRecording()) end)
    Test("Hide row clears feedback",function() local W,S,A,B=Pair(); Attempt(B); B:SetVisible(false); assert(Display(B).Text=="Q" and not B:IsRecording()) end)
    Test("Hide window clears feedback",function() local W,S,A,B=Pair(); Attempt(B); W:Hide(); task.wait(); assert(Display(B).Text=="Q" and not B:IsRecording()) end)
    Test("Focus clears feedback",function() local W,S,A,B=Pair(); Attempt(B); M._dispatchKeyboard(K.F,false,true); assert(Display(B).Text=="Q" and not B:IsRecording()) end)
    Test("Modal clears feedback",function() local W,S,A,B=Pair(); Attempt(B); local D=W:Dialog({Title="Modal"}); assert(Display(B).Text=="Q" and not B:IsRecording()); D:Destroy() end)
    Test("Theme uses new error color",function() local W,S,A,B=Pair(); Attempt(B); W:SetTheme("Light"); assert(Display(B).Text=="Key in use" and Display(B).TextColor3==W:GetPalette().Error) end)
    Test("Repeated conflict updates message",function() local W,S,A,B=Pair(); Attempt(B); M._dispatchKeyboard(K.RightShift); assert(Display(B).Text=="Window key in use" and B:IsRecording()) end)
    Test("Repeated feedback restarts timeout",function() local W,S,A,B=Pair(); Attempt(B); task.wait(0.7); M._dispatchKeyboard(K.RightShift); task.wait(0.7); assert(Display(B).Text=="Window key in use"); WaitFor(function() return Display(B).Text=="Press a key..." end) end)
    Test("Successful retry prevents stale timer",function() local W,S,A,B=Pair(); Attempt(B); M._dispatchKeyboard(K.F); task.wait(1.4); assert(Display(B).Text=="F" and not B:IsRecording()) end)
    Test("Destroy cancels feedback timer",function() local W,S,A,B=Pair(); Attempt(B); B:Destroy(); task.wait(1.4); assert(B:IsDestroyed() and not M._isRecording()) end)
    Test("Silent rejection has no feedback",function() local W,S,A,B=Pair(); B:StartRecording(); assert(not B:SetValue(K.E,true) and Display(B).Text=="Press a key..." and B:IsRecording()) end)
    Test("Replace accepted without feedback",function() local W,S,A,B=Pair(); M._setConflictPolicy("Replace"); Attempt(B); assert(Display(B).Text=="E" and A:GetValue()==nil and not B:IsRecording()) end)
    Test("Allow accepted without feedback",function() local W,S,A,B=Pair(); M._setConflictPolicy("Allow"); Attempt(B); assert(Display(B).Text=="E" and A:GetValue()==K.E and not B:IsRecording()) end)
end
