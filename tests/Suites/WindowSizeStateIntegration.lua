-- Permanent regression suite | Stage 11.2.5
return function(Context)
    local L=Context.Library
    local V=Vector2.new
    local A,B={},{}
    local Origin=V(100,100)
    local Policy=L:GetKeybindConflictPolicy()
    local function Clear() L:DestroyAll(); L:SetKeybindConflictPolicy("Allow"); task.wait() end
    local function New(Config,View,Pos)
        local W=L:CreateWindow(Config or {Size=V(600,400),MinSize=V(400,300),MaxSize=V(800,600)})
        W._viewport=function() return View or V(1200,900) end
        local P=Pos or V(100,100)
        W.Root.Position=UDim2.fromOffset(P.X,P.Y)
        W:_rememberNormal()
        return W
    end
    local function Size(W,X,Y)
        assert(W:GetSize()==V(X,Y), "Unexpected actual size: "..tostring(W:GetSize()))
        assert(W.Root.Size==UDim2.fromOffset(X,Y))
    end
    local function Normal(W,X,Y)
        assert(W:GetNormalSize()==V(X,Y), "Unexpected saved normal size: "..tostring(W:GetNormalSize()))
    end
    local function WaitSize(W,X,Y)
        local Deadline=os.clock()+3
        repeat task.wait() until W:GetSize()==V(X,Y) or os.clock()>=Deadline
        Size(W,X,Y)
    end
    local function Bounds(W,Min,Max)
        local M,X=W:GetSizeConstraints()
        assert(M==Min and X==Max,"Incorrect constraint tuple")
        assert(W:GetMinSize()==Min and W:GetMaxSize()==Max,"Incorrect individual getters")
    end
    local function Reject(W,F,Field)
        local M,X=W:GetSizeConstraints()
        local S,N,P=W:GetSize(),W:GetNormalSize(),W.Root.Position
        local Ok,Err=pcall(F)
        assert(not Ok and string.find(tostring(Err),Field,1,true),"Expected validation failure: "..tostring(Err))
        Bounds(W,M,X)
        assert(W:GetSize()==S and W:GetNormalSize()==N and W.Root.Position==P,"Invalid setter changed geometry")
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
    local function Begin(W,Kind,Touch)
        assert(W:_beginWindowGesture(Kind or "Resize",A,Touch==true,Origin))
    end
    local function Move(W,X,Y,Touch)
        assert(W:_moveWindowGesture(if Touch then A else B,not Touch,Origin+V(X,Y)))
    end
    local function End(W,Touch)
        assert(W:_endWindowGesture(if Touch then A else B,not Touch))
    end
    local function Settled(W,X,Y)
        task.wait(.35)
        Size(W,X,Y)
    end
    local function Restore(W,X,Y)
        W:Restore()
        WaitSize(W,X,Y)
        Normal(W,X,Y)
        assert(not W.IsMinimized and not W.IsMaximized)
    end
    Test("Minimized minimum update",function() local W=New(); W:Minimize(); WaitSize(W,600,54); assert(W:SetMinSize(V(700,500))); Size(W,700,54); Normal(W,700,500); assert(W.IsMinimized and not W._body.Visible); Restore(W,700,500) end)
    Test("Minimized maximum update",function() local W=New(); W:Minimize(); WaitSize(W,600,54); assert(W:SetMaxSize(V(500,350))); Size(W,500,54); Normal(W,500,350); Restore(W,500,350) end)
    Test("Minimized unchanged normal geometry",function() local W=New(); W:Minimize(); WaitSize(W,600,54); assert(W:SetMaxSize(V(900,650))); Size(W,600,54); Normal(W,600,400); Restore(W,600,400) end)
    Test("Maximized minimum update",function() local W=New(); W:Maximize(); WaitSize(W,1176,876); assert(W:SetMinSize(V(750,550))); Size(W,1176,876); Normal(W,750,550); assert(W.IsMaximized and not W._resizeHandle.Visible); Restore(W,750,550) end)
    Test("Maximized maximum update",function() local W=New(); W:Maximize(); WaitSize(W,1176,876); assert(W:SetMaxSize(V(500,350))); Size(W,1176,876); Normal(W,500,350); Restore(W,500,350) end)
    Test("Maximized clear maximum and resize",function() local W=New(); W:Maximize(); assert(W:SetMaxSize(nil)); assert(W:SetSize(V(1000,700))); WaitSize(W,1176,876); Normal(W,1000,700); Restore(W,1000,700) end)
    Test("Hidden normal constraint update",function() local W=New(); assert(W:Hide()); assert(W:SetMinSize(V(700,500))); assert(not W:IsVisible()); Size(W,700,500); assert(W:Show()); Normal(W,700,500) end)
    Test("Hidden minimized update",function() local W=New(); W:Minimize(); assert(W:Hide()); assert(W:SetSizeConstraints(V(500,350),V(500,350))); assert(not W:IsVisible() and W.IsMinimized); Settled(W,500,54); assert(W:Show()); Restore(W,500,350) end)
    Test("Hidden maximized update",function() local W=New(); W:Maximize(); assert(W:Hide()); assert(W:SetMaxSize(V(500,350))); assert(not W:IsVisible() and W.IsMaximized); WaitSize(W,1176,876); assert(W:Show()); Restore(W,500,350) end)
    Test("Update during minimize tween",function() local W=New(); W:Minimize(); assert(W:SetMinSize(V(750,550))); Settled(W,750,54); Normal(W,750,550); Restore(W,750,550) end)
    Test("Update during maximize tween",function() local W=New(); W:Maximize(); assert(W:SetMaxSize(V(500,350))); Normal(W,500,350); WaitSize(W,1176,876); Restore(W,500,350) end)
    Test("Update during restore from maximize",function() local W=New(); W:Maximize(); WaitSize(W,1176,876); W:Restore(); assert(W:SetMinSize(V(750,550))); Settled(W,750,550); Normal(W,750,550) end)
    Test("Update during restore from minimize",function() local W=New(); W:Minimize(); WaitSize(W,600,54); W:Restore(); assert(W:SetMaxSize(V(500,350))); Settled(W,500,350); Normal(W,500,350) end)
    Test("Rapid transitions with constraint updates",function() local W=New(); W:Maximize(); assert(W:SetMinSize(V(700,500))); W:Minimize(); assert(W:SetMaxSize(V(750,550))); W:Restore(); Settled(W,700,500); Bounds(W,V(700,500),V(750,550)) end)
    Test("Rapid transition then resize uses new bounds",function() local W=New(); W:Minimize(); assert(W:SetMaxSize(V(700,500))); W:Restore(); Begin(W); Move(W,999,999); End(W); Settled(W,700,500); Normal(W,700,500) end)
    Test("Mouse resize canceled by changed geometry",function() local W=New(); Begin(W); Move(W,30,20); assert(W:SetMaxSize(V(500,350))); assert(not W:_isWindowGesturing() and not W:_moveWindowGesture(B,true,Origin+V(50,50))); Size(W,500,350); Begin(W); Move(W,999,999); End(W); Size(W,500,350) end)
    Test("Touch resize canceled by changed bounds only",function() local W=New(); Begin(W,"Resize",true); assert(W:SetMaxSize(V(900,700))); assert(not W:_isWindowGesturing() and not W:_moveWindowGesture(A,false,Origin+V(40,40))); Size(W,600,400); Begin(W,"Resize",true); Move(W,50,30,true); End(W,true); Size(W,650,430) end)
    Test("Drag canceled by constraint change",function() local W=New(); Begin(W,"Drag"); assert(W:SetMinSize(V(500,350))); assert(not W:_isWindowGesturing()); Begin(W,"Drag"); Move(W,50,30); End(W); assert(W.Root.Position==UDim2.fromOffset(150,130)) end)
    Test("Same bounds preserve active gesture",function() local W=New(); Begin(W); assert(not W:SetSizeConstraints(V(400,300),V(800,600))); assert(W:_isWindowGesturing()); Move(W,30,20); End(W); Size(W,630,420) end)
    Test("Invalid bounds preserve active touch",function() local W=New(); Begin(W,"Resize",true); Reject(W,function() W:SetSizeConstraints(V(700,500),V(600,400)) end,"MaxSize"); assert(W:_isWindowGesturing()); Move(W,30,20,true); End(W,true); Size(W,630,420) end)
    Test("Unrelated window gesture remains active",function() local W=New(); local X=New(); Begin(W); assert(X:SetMinSize(V(700,500))); assert(W:_isWindowGesturing()); Move(W,30,20); End(W); Size(W,630,420); Size(X,700,500) end)
    Test("Fixed dynamic dimensions constrain mouse",function() local W=New(); assert(W:SetSizeConstraints(V(500,350),V(500,350))); Begin(W); Move(W,999,-999); End(W); Size(W,500,350) end)
    Test("Relaxed dynamic dimensions allow touch resize",function() local W=New({MinSize=V(500,350),MaxSize=V(500,350)}); assert(W:SetMaxSize(nil)); Begin(W,"Resize",true); Move(W,150,100,true); End(W,true); Size(W,650,450); Normal(W,650,450) end)
    Test("Modal remains active for programmatic sizing",function() local W=New(); local D=W:Dialog({Title="Modal"}); assert(W:HasActiveDialog()); assert(W:SetSize(V(700,500))); assert(W:SetMaxSize(V(650,450))); Size(W,650,450); assert(W:GetActiveDialog()==D and not D:IsDestroyed()); assert(not W:_beginWindowGesture("Resize",A,false,Origin)); D:Destroy(); Begin(W); End(W) end)
    Test("Component slider drag canceled",function() local W=New(); local S=W:CreateTab({Name="Main"}):CreateSection({Name="Controls"}); local X=S:CreateSlider({Name="Slider",Min=0,Max=100,Default=0}); local F=X.Root.Hitbox.Track; local D=os.clock()+3; repeat task.wait() until F.AbsoluteSize.X>0 or os.clock()>=D; assert(F.AbsoluteSize.X>0); assert(X:_beginSliderDrag(A,false,F.AbsolutePosition.X+F.AbsoluteSize.X*.5)); assert(W:SetMaxSize(V(500,350))); assert(not X:_isSliderDragging()); Begin(W); End(W) end)
    Test("Component color drag canceled",function() local W=New(); local S=W:CreateTab({Name="Main"}):CreateSection({Name="Controls"}); local C=S:CreateColorPicker({Name="Color"}); C:Open(); local F=C.Root.Panel.SaturationValue; local D=os.clock()+3; repeat task.wait() until (F.AbsoluteSize.X>0 and F.AbsoluteSize.Y>0) or os.clock()>=D; assert(F.AbsoluteSize.X>0 and F.AbsoluteSize.Y>0); assert(C:_beginColorDrag("SV",A,false,F.AbsolutePosition+F.AbsoluteSize*.5)); assert(W:SetMinSize(V(700,500))); assert(not C:_isColorDragging()); Begin(W); End(W) end)
    Test("Small viewport restore respects updated bounds",function() local W=New(); W:Maximize(); W._viewport=function() return V(350,250) end; assert(W:SetMinSize(V(700,500))); Bounds(W,V(700,500),V(800,600)); Restore(W,350,250); assert(W.Root.Position==UDim2.fromOffset(0,0)) end)
    Test("Theme change and dynamic size coexist",function() local W=New(); W:SetTheme("Light"); assert(W:SetSizeConstraints(V(500,350),V(550,400))); task.wait(.35); Size(W,550,400); assert(W:GetTheme()=="Light"); Bounds(W,V(500,350),V(550,400)) end)
    Test("Close during dynamic state transition",function() local W=New(); W:Maximize(); assert(W:SetSize(V(700,500))); W:Restore(); assert(W:SetMaxSize(V(500,350))); W:Close(); task.wait(.35); assert(W.IsClosed and W.Gui.Parent==nil and L:GetWindowCount()==0); assert(not W:SetSize(V(600,400)) and not W:SetMaxSize(nil)) end)
    Test("Recreate after gesture and destruction",function() local W=New(); Begin(W); assert(W:SetMinSize(V(700,500))); W:Close(); local X=New(); Bounds(X,V(400,300),V(800,600)); Begin(X); Move(X,20,10); End(X); Size(X,620,410) end)
end
