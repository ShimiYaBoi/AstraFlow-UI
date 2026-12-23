-- Permanent regression suite | Stage 11.3.6
return function(Context)
    local L=Context.Library
    local V=Vector2.new
    local A,B={},{}
    local O=V(100,100)
    local Policy=L:GetKeybindConflictPolicy()
    local function Clear() L:DestroyAll(); L:SetKeybindConflictPolicy("Allow"); task.wait() end
    local function Win()
        local W=L:CreateWindow({Size=V(600,400),MinSize=V(400,300),MaxSize=V(800,600)})
        W._viewport=function() return V(1200,900) end
        W.Root.Position=UDim2.fromOffset(100,100); W:_rememberNormal()
        return W
    end
    local function Pop(Patch)
        local C={Title="Popup touch",Size=V(300,200),MinSize=V(240,140),MaxSize=V(500,400),Position=V(20,20),Resizable=true,Animations=false}
        for K,Value in pairs(Patch or {}) do C[K]=Value end
        local P=L:CreatePopup(C)
        task.wait(); task.wait()
        local G=P:_getGui()
        assert(G and G.AbsoluteSize.X>0 and G.AbsoluteSize.Y>0,"Popup viewport unavailable")
        return P
    end
    local function BeginW(W,Kind,Touch)
        return W:_beginWindowGesture(Kind or "Drag",A,Touch==true,O)
    end
    local function BeginP(P,Kind,Touch,Pointer)
        return P:_beginGesture(Kind or "Drag",O,if Touch then (Pointer or A) else nil)
    end
    local function MoveP(P,X,Y,Touch,Pointer)
        return P:_movePointerGesture(Pointer or (if Touch then A else B),not Touch,O+V(X,Y))
    end
    local function EndP(P,Touch,Pointer)
        return P:_endPointerGesture(Pointer or (if Touch then A else B),not Touch)
    end
    Context:Defer(function()
        local Ok,Problem=xpcall(Clear,debug.traceback)
        L:SetKeybindConflictPolicy(Policy)
        if not Ok then error(Problem,0) end
    end)
    local function Test(Name,F)
        Context:Test(Name,function()
            local Ok,Err=xpcall(function() Clear(); F() end,debug.traceback)
            local Cleaned,Problem=xpcall(Clear,debug.traceback)
            if not Ok then error(Err,0) end
            if not Cleaned then error(Problem,0) end
        end)
    end
    Test("Legacy popup mouse gesture seam",function() local P=Pop(); assert(P:_beginGesture("Drag",O)); assert(P:_updateGesture(O+V(15,10))); P:_endGesture(); assert(not P:_isGesturing() and not P:_updateGesture(O)) end)
    Test("Mouse popup drag",function() local P=Pop(); assert(BeginP(P)); assert(P:_isGesturing() and MoveP(P,15,10)); assert(P:GetPosition()==V(35,30)); assert(EndP(P) and not P:_isGesturing()) end)
    Test("Touch popup drag",function() local P=Pop(); assert(BeginP(P,"Drag",true) and MoveP(P,20,15,true)); assert(P:GetPosition()==V(40,35)); assert(EndP(P,true)) end)
    Test("Touch popup resize",function() local P=Pop(); assert(BeginP(P,"Resize",true) and MoveP(P,20,10,true)); assert(P:GetSize()==V(320,210)); assert(EndP(P,true)) end)
    Test("Touch popup ignores other finger movement",function() local P=Pop(); assert(BeginP(P,"Drag",true)); assert(not MoveP(P,20,20,true,B)); assert(P:GetPosition()==V(20,20)) end)
    Test("Touch popup ignores other finger release",function() local P=Pop(); assert(BeginP(P,"Drag",true)); assert(not EndP(P,true,B) and P:_isGesturing()); assert(EndP(P,true)) end)
    Test("Touch popup ignores mouse",function() local P=Pop(); assert(BeginP(P,"Drag",true)); assert(not MoveP(P,30,30,false,A) and not EndP(P,false,A)); assert(P:_isGesturing()) end)
    Test("Mouse popup ignores touch",function() local P=Pop(); assert(BeginP(P)); assert(not MoveP(P,30,30,true) and not EndP(P,true)); assert(P:_isGesturing()); assert(EndP(P)) end)
    Test("Popup cannot claim second gesture",function() local P=Pop(); assert(BeginP(P,"Drag",true)); assert(not BeginP(P,"Resize",true,B)); assert(EndP(P,true)) end)
    Test("Two popups share one gesture",function() local P=Pop(); local Q=Pop(); assert(BeginP(P,"Drag",true)); assert(not BeginP(Q,"Drag",true,B)); assert(EndP(P,true) and BeginP(Q,"Drag",true,B)); assert(EndP(Q,true,B)) end)
    Test("Window drag blocks popup",function() local W=Win(); local P=Pop(); assert(BeginW(W,"Drag",true)); assert(not BeginP(P,"Drag",true,B)); assert(W:_endWindowGesture(A,false)); assert(BeginP(P)) end)
    Test("Popup drag blocks window resize",function() local W=Win(); local P=Pop(); assert(BeginP(P,"Drag",true)); assert(not BeginW(W,"Resize",true)); assert(EndP(P,true) and BeginW(W,"Resize",true)) end)
    Test("Window resize blocks popup mouse",function() local W=Win(); local P=Pop(); assert(BeginW(W,"Resize",true)); assert(not BeginP(P)); assert(W:_endWindowGesture(A,false)); assert(BeginP(P)) end)
    Test("Popup mouse resize blocks window touch",function() local W=Win(); local P=Pop(); assert(BeginP(P,"Resize")); assert(not BeginW(W,"Drag",true)); assert(EndP(P) and BeginW(W,"Drag",true)) end)
    Test("Modal cancels popup immediately",function() local W=Win(); local P=Pop(); assert(BeginP(P,"Drag",true)); local D=W:Dialog({Title="Modal"}); assert(not P:_isGesturing() and not P:_updateGesture(O+V(15,10))); assert(not BeginP(P,"Drag",true)); D:Destroy(); assert(BeginP(P,"Drag",true)) end)
    Test("Hide cancels popup gesture",function() local P=Pop(); local W=Win(); assert(BeginP(P,"Resize",true)); assert(P:Hide() and not P:_isGesturing()); assert(BeginW(W)); assert(W:_endWindowGesture(B,true)); assert(P:Show() and BeginP(P)) end)
    Test("Close cancels popup gesture",function() local P=Pop(); local W=Win(); assert(BeginP(P,"Drag",true)); assert(P:Close() and not P:_isGesturing()); assert(BeginW(W)) end)
    Test("Destroy cancels popup gesture",function() local P=Pop(); local W=Win(); assert(BeginP(P,"Resize",true)); assert(P:Destroy() and not P:_isGesturing()); assert(BeginW(W)) end)
    Test("External GUI destruction releases popup",function() local P=Pop(); local W=Win(); assert(BeginP(P,"Drag",true)); P:_getGui():Destroy(); local D=os.clock()+2; repeat task.wait() until P:IsDestroyed() or os.clock()>=D; assert(P:IsDestroyed() and not P:_isGesturing() and BeginW(W)) end)
    Test("Animated close releases immediately",function() local P=Pop({Animations=true}); local W=Win(); assert(BeginP(P,"Drag",true)); assert(P:_requestUiClose()); assert(not P:_isGesturing() and BeginW(W)) end)
    Test("Unrelated popup destruction preserves active gesture",function() local P=Pop(); local Q=Pop(); assert(BeginP(P,"Drag",true)); assert(Q:Destroy() and P:_isGesturing()); assert(MoveP(P,20,10,true)) end)
    Test("Unrelated window closure preserves popup",function() local P=Pop(); local W=Win(); assert(BeginP(P,"Drag",true)); W:Close(); assert(P:_isGesturing() and MoveP(P,20,10,true)) end)
    Test("Popup closure preserves window gesture",function() local W=Win(); local P=Pop(); assert(BeginW(W)); assert(P:Destroy() and W:_isWindowGesturing()); assert(W:_moveWindowGesture(B,true,O+V(20,20))) end)
    Test("Draggable false does not claim",function() local P=Pop({Draggable=false}); local W=Win(); assert(not BeginP(P,"Drag",true) and BeginW(W)) end)
    Test("Resizable false does not claim",function() local P=Pop({Resizable=false}); local W=Win(); assert(not BeginP(P,"Resize",true) and BeginW(W)) end)
    Test("Dynamic window sizing does not cancel popup",function() local W=Win(); local P=Pop(); assert(BeginP(P,"Drag",true)); assert(W:SetSize(V(700,500)) and P:_isGesturing()); assert(EndP(P,true)) end)
    Test("Popup minimum resize retained",function() local P=Pop(); assert(BeginP(P,"Resize",true)); assert(MoveP(P,-999,-999,true)); assert(P:GetSize()==V(240,140)); assert(EndP(P,true)) end)
    Test("Popup maximum resize retained",function() local P=Pop(); assert(BeginP(P,"Resize",true)); assert(MoveP(P,999,999,true)); local G=P:_getGui(); local Bnd=G.AbsoluteSize-P:GetPosition(); assert(P:GetSize()==V(math.max(240,math.min(500,Bnd.X)),math.max(140,math.min(400,Bnd.Y)))); assert(EndP(P,true)) end)
    Test("Release before close callback",function() local W=Win(); local Started=false; local P=Pop({OnClose=function() Started=BeginW(W) end}); assert(BeginP(P,"Drag",true)); assert(P:Close() and Started and W:_isWindowGesturing()) end)
    Test("DestroyAll recovers ownership",function() local P=Pop(); assert(BeginP(P,"Drag",true)); L:DestroyAll(); assert(not P:_isGesturing()); local W=Win(); local Q=Pop(); assert(BeginP(Q,"Drag",true) and EndP(Q,true) and BeginW(W)) end)
end
