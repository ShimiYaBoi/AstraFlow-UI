-- Stage 10.3.7 | Permanent regression: KeybindManagerLifecycle
return function(Context)
    local Library=Context.Library
    local AF=game:GetService("ReplicatedStorage"):WaitForChild("AstralFlow")
    local M=require(AF.Core.KeybindManager)
    local Component=require(AF.Components.Keybind)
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
    Test("Idle manager disconnected",function() local S=State(); assert(S.ComponentCount==0 and S.WindowCount==0 and S.RecordingOwner==nil and not S.InputConnected and not S.FocusConnected) end)
    Test("Window registration connects manager",function() New(); local S=State(); assert(S.WindowCount==1 and S.InputConnected and S.FocusConnected) end)
    Test("Component registration shares manager",function() local W,S=New(); S:CreateKeybind({Name="A"}); local D=State(); assert(D.ComponentCount==1 and D.WindowCount==1 and D.InputConnected) end)
    Test("Multiple windows and rows",function() local A,S=New(); local B,T=New(); S:CreateKeybind({Name="A"}); T:CreateKeybind({Name="B"}); assert(State().WindowCount==2 and State().ComponentCount==2) end)
    Test("Duplicate registration is inert",function() local W,S=New(); local A=S:CreateKeybind({Name="A"}); M._registerWindow(W); M._registerComponent(A); assert(State().WindowCount==1 and State().ComponentCount==1) end)
    Test("Capture owner comes from manager",function() local W,S=New(); local A=S:CreateKeybind({Name="A"}); assert(A:StartRecording() and M._isRecording() and State().RecordingOwner==A) end)
    Test("Exclusive ownership transfers",function() local W,S=New(); local A=S:CreateKeybind({Name="A"}); local B=S:CreateKeybind({Name="B"}); A:StartRecording(); B:StartRecording(); assert(State().RecordingOwner==B and not A:IsRecording() and B:IsRecording()) end)
    Test("Explicit cancellation clears owner",function() local W,S=New(); local A=S:CreateKeybind({Name="A"}); A:StartRecording(); M._cancelRecording(); assert(not M._isRecording() and not A:IsRecording()) end)
    Test("Capture consumes window toggle",function() local W,S=New(); local A=S:CreateKeybind({Name="A"}); A:StartRecording(); M._dispatchKeyboard(K.RightShift); assert(W:IsVisible() and A:GetValue()==K.RightShift and State().RecordingOwner==nil) end)
    Test("Compatibility seams reference manager",function() assert(Component._dispatchKeyboard==M._dispatchKeyboard and Component._dispatchKey==M._dispatchKey and Component._dispatchPointer==M._dispatchPointer) end)
    Test("Component-only seam does not toggle window",function() local W,S=New(); local N=0; S:CreateKeybind({Name="A",Default=K.RightShift,Callback=function() N+=1 end}); Component._dispatchKey(K.RightShift); assert(N==1 and W:IsVisible()) end)
    Test("Shared dispatch toggles without rows",function() local W=New(); assert(M._dispatchKeyboard(K.RightShift) and not W:IsVisible()); assert(M._dispatchKeyboard(K.RightShift) and W:IsVisible()) end)
    Test("Duplicate assignments preserve Allow behavior",function() local W,S=New(); local N=0; S:CreateKeybind({Name="A",Default=K.E,Callback=function() N+=1 end}); S:CreateKeybind({Name="B",Default=K.E,Callback=function() N+=1 end}); assert(M._dispatchKeyboard(K.E) and N==2) end)
    Test("Processed events blocked",function() local W=New(); assert(not M._dispatchKeyboard(K.RightShift,true) and W:IsVisible()) end)
    Test("Focused events blocked",function() local W=New(); assert(not M._dispatchKeyboard(K.RightShift,false,true) and W:IsVisible()) end)
    Test("Modal globally blocks routing",function() local W=New(); local B=New({ToggleKey=K.Q}); local D=W:Dialog({Title="Modal"}); assert(not M._dispatchKeyboard(K.Q) and B:IsVisible()); D:Destroy(); assert(M._dispatchKeyboard(K.Q) and not B:IsVisible()) end)
    Test("Outside pointer clears owner",function() local W,S=New(); local A=S:CreateKeybind({Name="A",Default=K.E}); A:StartRecording(); assert(M._dispatchPointer(Vector2.new(-10000,-10000)) and not M._isRecording() and A:GetValue()==K.E) end)
    Test("Disabling row releases owner",function() local W,S=New(); local A=S:CreateKeybind({Name="A"}); A:StartRecording(); A:SetEnabled(false); assert(not M._isRecording() and State().ComponentCount==1) end)
    Test("Removing row preserves window listener",function() local W,S=New(); local A=S:CreateKeybind({Name="A"}); A:StartRecording(); A:Destroy(); assert(State().ComponentCount==0 and State().WindowCount==1 and State().InputConnected and not M._isRecording()); assert(M._dispatchKeyboard(K.RightShift)) end)
    Test("Closing one window preserves remaining listener",function() local A=New(); local B=New(); A:Close(); assert(State().WindowCount==1 and State().InputConnected); assert(M._dispatchKeyboard(K.RightShift) and not B:IsVisible()) end)
    Test("Closing final window releases both listeners",function() local W,S=New(); S:CreateKeybind({Name="A"}); W:Close(); local D=State(); assert(D.WindowCount==0 and D.ComponentCount==0 and not D.InputConnected and not D.FocusConnected) end)
    Test("External destruction unregisters",function() local W,S=New(); S:CreateKeybind({Name="A"}); W.Gui:Destroy(); task.wait(); assert(State().WindowCount==0 and State().ComponentCount==0 and not State().InputConnected) end)
    Test("DestroyAll clears active owner",function() local W,S=New(); local A=S:CreateKeybind({Name="A"}); A:StartRecording(); Clear(); assert(not M._isRecording() and not State().InputConnected and State().ComponentCount==0) end)
    Test("Manager reconnects after cleanup",function() local W=New(); W:Close(); local B=New(); assert(State().WindowCount==1 and State().InputConnected and M._dispatchKeyboard(K.RightShift) and not B:IsVisible()) end)
    Test("Diagnostic snapshot cannot modify registry",function() local W=New(); local D=State(); D.WindowCount=99; D.InputConnected=false; assert(State().WindowCount==1 and State().InputConnected) end)
end
