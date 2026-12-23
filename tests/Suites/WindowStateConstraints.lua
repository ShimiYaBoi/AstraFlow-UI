-- Permanent regression suite | Stage 11.1.5
return function(Context)
    local L=Context.Library
    local V=Vector2.new
    local A,B={},{}
    local Origin=V(100,100)
    local Policy=L:GetKeybindConflictPolicy()
    local function Clear() L:DestroyAll(); L:SetKeybindConflictPolicy("Allow"); task.wait() end
    local function New(Config,View)
        local W=L:CreateWindow(Config or {Size=V(600,400),MinSize=V(400,300),MaxSize=V(800,600)})
        W._viewport=function() return View or V(1200,900) end
        W.Root.Position=UDim2.fromOffset(100,100)
        W:_rememberNormal()
        return W
    end
    local function Wait(F)
        local Deadline=os.clock()+3
        repeat task.wait() until F() or os.clock()>=Deadline
        assert(F(),"Geometry transition timed out")
    end
    local function Geometry(W,X,Y,PX,PY)
        local Size=UDim2.fromOffset(X,Y)
        local Pos=UDim2.fromOffset(PX or 100,PY or 100)
        Wait(function() return W.Root.Size==Size and W.Root.Position==Pos end)
    end
    local function Normal(W,X,Y,PX,PY)
        assert(not W.IsMinimized and not W.IsMaximized and W._body.Visible and W._resizeHandle.Visible)
        Geometry(W,X or 600,Y or 400,PX,PY)
    end
    local function Min(W,X,PX,PY)
        assert(W.IsMinimized and not W.IsMaximized and not W._body.Visible and not W._resizeHandle.Visible)
        Geometry(W,X or 600,54,PX,PY)
    end
    local function Max(W,X,Y)
        assert(W.IsMaximized and not W.IsMinimized and W._body.Visible and not W._resizeHandle.Visible)
        Geometry(W,X or 1176,Y or 876,12,12)
    end
    local function Resize(W,X,Y)
        assert(W:_beginWindowGesture("Resize",A,false,Origin))
        assert(W:_moveWindowGesture(B,true,Origin+V(X,Y)))
        assert(W:_endWindowGesture(B,true))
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
    Test("Minimize bypasses minimum height",function() local W=New(); W:Minimize(); Min(W); assert(W._minimumSize==V(400,300)) end)
    Test("Restore after minimize",function() local W=New(); W:Minimize(); Min(W); W:Restore(); Normal(W) end)
    Test("Maximize bypasses maximum size",function() local W=New(); W:Maximize(); Max(W); assert(W._maximumSize==V(800,600)) end)
    Test("Restore after maximize",function() local W=New(); W:Maximize(); Max(W); W:Restore(); Normal(W) end)
    Test("Minimize from maximized",function() local W=New(); W:Maximize(); Max(W); W:Minimize(); Min(W); W:Restore(); Normal(W) end)
    Test("Maximize from minimized",function() local W=New(); W:Minimize(); Min(W); W:Maximize(); Max(W); W:Restore(); Normal(W) end)
    Test("Rapid minimize restore",function() local W=New(); W:Minimize(); W:Restore(); Normal(W) end)
    Test("Rapid maximize restore",function() local W=New(); W:Maximize(); W:Restore(); Normal(W) end)
    Test("Rapid maximize minimize restore",function() local W=New(); W:Maximize(); W:Minimize(); W:Restore(); Normal(W) end)
    Test("Rapid minimize maximize restore",function() local W=New(); W:Minimize(); W:Maximize(); W:Restore(); Normal(W) end)
    Test("Restore interrupted by minimize",function() local W=New(); W:Maximize(); Max(W); W:Restore(); task.wait(.05); W:Minimize(); Min(W); W:Restore(); Normal(W) end)
    Test("Restore interrupted by maximize",function() local W=New(); W:Minimize(); Min(W); W:Restore(); task.wait(.05); W:Maximize(); Max(W); W:Restore(); Normal(W) end)
    Test("Repeated transitions idempotent",function() local W=New(); W:Minimize(); W:Minimize(); Min(W); W:Maximize(); W:Maximize(); Max(W); W:Restore(); W:Restore(); Normal(W) end)
    Test("Fixed size special states",function() local W=New({MinSize=V(500,350),MaxSize=V(500,350)}); W:Minimize(); Min(W,500); W:Maximize(); Max(W); W:Restore(); Normal(W,500,350); Resize(W,100,100); Normal(W,500,350) end)
    Test("Restore remembers resized dimensions",function() local W=New(); Resize(W,90,70); W:Maximize(); W:Restore(); Normal(W,690,470) end)
    Test("Restore remembers moved position",function() local W=New(); assert(W:_beginWindowGesture("Drag",A,false,Origin)); W:_moveWindowGesture(B,true,Origin+V(50,30)); W:_endWindowGesture(B,true); W:Minimize(); W:Maximize(); W:Restore(); Normal(W,600,400,150,130) end)
    Test("Small viewport restore fits",function() local W=New(nil,V(350,250)); W:Maximize(); Max(W,326,226); W:Restore(); Normal(W,350,250,0,0); assert(W._minimumSize==V(400,300)) end)
    Test("Restore clamps position after viewport changes",function() local W=New(); W:Maximize(); W._viewport=function() return V(650,450) end; W:Restore(); Normal(W,600,400,50,50) end)
    Test("Hide show minimized",function() local W=New(); W:Minimize(); assert(W:Hide() and W:Show()); Min(W); W:Restore(); Normal(W) end)
    Test("Hide show maximized",function() local W=New(); W:Maximize(); assert(W:Hide() and W:Show()); Max(W); W:Restore(); Normal(W) end)
    Test("Minimize cancels resize",function() local W=New(); assert(W:_beginWindowGesture("Resize",A,false,Origin)); W:Minimize(); assert(not W:_isWindowGesturing() and not W:_beginWindowGesture("Resize",A,false,Origin)); W:Restore(); Resize(W,50,20); task.wait(.35); Normal(W,650,420) end)
    Test("Maximize cancels active gesture",function() local W=New(); assert(W:_beginWindowGesture("Drag",A,false,Origin)); W:Maximize(); assert(not W:_isWindowGesturing() and not W:_beginWindowGesture("Drag",A,false,Origin)); W:Restore(); Normal(W) end)
    Test("Minimizing disposes modal",function() local W=New(); local D=W:Dialog({Title="Modal"}); W:Minimize(); assert(D:IsDestroyed() and not W:HasActiveDialog()); W:Restore(); Normal(W) end)
    Test("Restore tween interrupted by resize",function() local W=New(); W:Maximize(); Max(W); W:Restore(); Resize(W,50,30); task.wait(.35); Normal(W,650,430); W:Maximize(); W:Restore(); Normal(W,650,430) end)
    Test("Close during state transition",function() local W=New(); W:Maximize(); W:Restore(); W:Close(); task.wait(.35); assert(W.IsClosed and L:GetWindowCount()==0 and not W:_isWindowGesturing() and W.Gui.Parent==nil); W:Minimize(); W:Maximize(); W:Restore() end)
end
