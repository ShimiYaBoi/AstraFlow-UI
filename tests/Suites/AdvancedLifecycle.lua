-- Permanent regression suite | Stage 10.6.6
return function(Context)
    local L=Context.Library
    local PreviousPolicy=L:GetKeybindConflictPolicy()
    local function ClearCase()
        L:DestroyAll()
        L:SetKeybindConflictPolicy("Allow")
        task.wait()
    end
    Context:Defer(function()
        local Ok,Problem=xpcall(ClearCase,debug.traceback)
        L:SetKeybindConflictPolicy(PreviousPolicy)
        if not Ok then error(Problem,0) end
    end)
    local Pointer={}
    local function New()
        local W=L:CreateWindow({Title="Lifecycle",Size=Vector2.new(620,450)})
        local T=W:CreateTab({Name="Main"})
        local S=T:CreateSection({Name="Controls"})
        return W,T,S
    end
    local function Slider(S)
        local X=S:CreateSlider({Name="Slider",Min=0,Max=100,Default=0})
        local F=X.Root.Hitbox.Track
        local D=os.clock()+3
        repeat task.wait() until F.AbsoluteSize.X>0 or os.clock()>D
        assert(F.AbsoluteSize.X>0)
        return X,F.AbsolutePosition.X+F.AbsoluteSize.X*.5
    end
    local function Color(S)
        local C=S:CreateColorPicker({Name="Color"})
        C:Open()
        local F=C.Root.Panel.SaturationValue
        local D=os.clock()+3
        repeat task.wait() until F.AbsoluteSize.X>0 and F.AbsoluteSize.Y>0 or os.clock()>D
        assert(F.AbsoluteSize.X>0 and F.AbsoluteSize.Y>0)
        return C,F.AbsolutePosition+F.AbsoluteSize*.5
    end
    local function Test(Name,F)
        Context:Test(Name,function()
            ClearCase()
            local Ok,Err=xpcall(F,debug.traceback)
            local Cleaned,Problem=xpcall(ClearCase,debug.traceback)
            if not Ok then error(Err,0) end
            if not Cleaned then error(Problem,0) end
        end)
    end
    Test("Component unregisters immediately",function() local W,T,S=New(); local P=S:CreateProgressBar({Name="P"}); P:Destroy(); assert(P:IsDestroyed() and S:GetComponentCount()==0) end)
    Test("Component destruction idempotent",function() local W,T,S=New(); local P=S:CreateProgressBar({Name="P"}); P:Destroy(); P:Destroy(); assert(P:IsDestroyed()) end)
    Test("Remove component by name",function() local W,T,S=New(); local K=S:CreateKeybind({Name="K"}); assert(S:RemoveComponent("K") and K:IsDestroyed() and S:GetComponentCount()==0) end)
    Test("Remove component by object",function() local W,T,S=New(); local C=S:CreateColorPicker({Name="C"}); assert(S:RemoveComponent(C) and C:IsDestroyed()) end)
    Test("Clear components",function() local W,T,S=New(); local K=S:CreateKeybind({Name="K"}); local C=S:CreateColorPicker({Name="C"}); S:ClearComponents(); assert(K:IsDestroyed() and C:IsDestroyed() and S:GetComponentCount()==0) end)
    Test("Recreate component name",function() local W,T,S=New(); S:CreateProgressBar({Name="P"}):Destroy(); assert(not S:CreateProgressBar({Name="P"}):IsDestroyed()) end)
    Test("Direct section detach",function() local W,T,S=New(); S:Destroy(); assert(#T._sections==0 and T:GetSectionCount()==0) end)
    Test("Section destroys children",function() local W,T,S=New(); local C=S:CreateColorPicker({Name="C"}); S:Destroy(); assert(C:IsDestroyed() and S.IsDestroyed) end)
    Test("Remove section",function() local W,T,S=New(); assert(T:RemoveSection(S) and S.IsDestroyed and T:GetSectionCount()==0) end)
    Test("Clear sections",function() local W,T,S=New(); local V=T:CreateSection({Name="Other"}); T:ClearSections(); assert(S.IsDestroyed and V.IsDestroyed and T:GetSectionCount()==0) end)
    Test("Recreate section name",function() local W,T,S=New(); S:Destroy(); assert(not T:CreateSection({Name="Controls"}).IsDestroyed) end)
    Test("Direct tab destroy",function() local W,T,S=New(); T:Destroy(); assert(T:IsDestroyed() and S.IsDestroyed and W:GetTabCount()==0) end)
    Test("Remove tab",function() local W,T,S=New(); assert(W:RemoveTab(T) and S.IsDestroyed) end)
    Test("Clear tabs",function() local W,T,S=New(); W:ClearTabs(); assert(T:IsDestroyed() and W:GetTabCount()==0) end)
    Test("Close window cascade",function() local W,T,S=New(); local K=S:CreateKeybind({Name="K"}); W:Close(); assert(W.IsClosed and T:IsDestroyed() and S.IsDestroyed and K:IsDestroyed() and L:GetWindowCount()==0) end)
    Test("Repeated window close",function() local W=New(); W:Close(); W:Close(); assert(W.IsClosed and L:GetWindowCount()==0) end)
    Test("Slider destroy releases pointer",function() local W,T,S=New(); local X,P=Slider(S); assert(X:_beginSliderDrag(Pointer,false,P)); X:Destroy(); assert(not X:_isSliderDragging() and W:_beginWindowGesture("Drag",Pointer,false,Vector2.zero)) end)
    Test("Color destroy releases pointer",function() local W,T,S=New(); local C,P=Color(S); assert(C:_beginColorDrag("SV",Pointer,false,P)); C:Destroy(); assert(not C:_isColorDragging() and W:_beginWindowGesture("Drag",Pointer,false,Vector2.zero)) end)
    Test("Section destroy releases pointer",function() local W,T,S=New(); local X,P=Slider(S); assert(X:_beginSliderDrag(Pointer,false,P)); S:Destroy(); assert(not X:_isSliderDragging() and W:_beginWindowGesture("Drag",Pointer,false,Vector2.zero)) end)
    Test("Window close releases pointer",function() local W=New(); local V=New(); assert(W:_beginWindowGesture("Drag",Pointer,false,Vector2.zero)); W:Close(); assert(V:_beginWindowGesture("Drag",Pointer,false,Vector2.zero)) end)
    Test("Closing unrelated window preserves pointer",function() local W=New(); local V=New(); assert(W:_beginWindowGesture("Drag",Pointer,false,Vector2.zero)); V:Close(); assert(W:_isWindowGesturing()) end)
    Test("Keybind unregister",function() local W,T,S=New(); local N=L:GetKeybindCount(); local K=S:CreateKeybind({Name="K",Default=Enum.KeyCode.F}); assert(L:GetKeybindCount()==N+1); K:Destroy(); assert(L:GetKeybindCount()==N) end)
    Test("Recording owner released",function() local W,T,S=New(); local A=S:CreateKeybind({Name="A"}); local B=S:CreateKeybind({Name="B"}); assert(A:StartRecording()); A:Destroy(); assert(not A:IsRecording() and B:StartRecording()) end)
    Test("Window unregisters toggle and components",function() local W,T,S=New(); S:CreateKeybind({Name="K",Default=Enum.KeyCode.F}); W:Close(); assert(L:GetKeybindCount()==0) end)
    Test("Determinate animation stops",function() local W,T,S=New(); local P=S:CreateProgressBar({Name="P",Default=0,Animated=true,AnimationDuration=2}); P:SetValue(80); assert(P:_isProgressAnimating()); P:Destroy(); assert(not P:_isProgressAnimating()) end)
    Test("Indeterminate animation stops",function() local W,T,S=New(); local P=S:CreateProgressBar({Name="P",Indeterminate=true}); assert(P:_isIndeterminateAnimating()); P:Destroy(); assert(not P:_isIndeterminateAnimating()) end)
    Test("Destroyed progress callback inert",function() local W,T,S=New(); local Calls=0; local P=S:CreateProgressBar({Name="P",Callback=function() Calls+=1 end}); P:Destroy(); assert(not P:SetValue(80) and Calls==0) end)
    Test("Dialog destroyed with window",function() local W=New(); local D=W:Dialog({Title="Modal"}); W:Close(); assert(D:IsDestroyed()) end)
    Test("DestroyAll clears shared state",function() local W,T,S=New(); S:CreateKeybind({Name="K",Default=Enum.KeyCode.F}); L:Notify({Title="Cleanup",Duration=10}); L:DestroyAll(); assert(W.IsClosed and L:GetWindowCount()==0 and L:GetKeybindCount()==0 and L:GetVisibleNotificationCount()==0) end)
    Test("Repeated creation and teardown",function() for I=1,8 do local W,T,S=New(); local P=S:CreateProgressBar({Name="P"}); S:CreateKeybind({Name="K"}); W:Close(); assert(P:IsDestroyed() and L:GetWindowCount()==0 and L:GetKeybindCount()==0) end end)
end
