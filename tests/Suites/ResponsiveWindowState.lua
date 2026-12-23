-- Permanent regression suite | Stage 11.4.6
return function(Context)
    local L=Context.Library
    local V,U=Vector2.new,UDim2.fromOffset
    local Policy=L:GetKeybindConflictPolicy()
    local A,B={},{}
    local Origin=V(100,100)
    local function Clear()
        L:DestroyAll()
        L:SetKeybindConflictPolicy("Allow")
        task.wait()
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
    local function New(Responsive)
        local W=L:CreateWindow({Size=V(680,440),MinSize=V(430,300),MaxSize=V(900,700),Responsive=Responsive})
        local View=V(1200,900)
        W._viewport=function() return View end
        W._lastViewport=View
        W.Root.Position=U(200,150)
        W.Root.Size=U(680,440)
        W:_rememberNormal()
        return W,function(X,Y) View=V(X,Y); return W:_onViewportChanged() end
    end
    local function Geometry(W,X,Y,PX,PY)
        local Size,Pos=U(X,Y),U(PX,PY)
        assert(W.Root.Size==Size,"Size: "..tostring(W.Root.Size).." expected "..tostring(Size))
        assert(W.Root.Position==Pos,"Position: "..tostring(W.Root.Position).." expected "..tostring(Pos))
    end
    local function WaitGeometry(W,X,Y,PX,PY)
        local Deadline=os.clock()+3
        repeat task.wait() until (W.Root.Size==U(X,Y) and W.Root.Position==U(PX,PY)) or os.clock()>=Deadline
        Geometry(W,X,Y,PX,PY)
    end
    local function Normal(W,X,Y) assert(W:GetNormalSize()==V(X,Y),tostring(W:GetNormalSize())) end
    local function Preferred(W)
        assert(W._preferredNormalSize==U(680,440) and W._preferredNormalPosition==U(200,150),"Preference changed")
    end
    local function Min(W) assert(W.IsMinimized and not W.IsMaximized and not W._body.Visible and not W._resizeHandle.Visible) end
    local function Max(W) assert(W.IsMaximized and not W.IsMinimized and W._body.Visible and not W._resizeHandle.Visible) end
    local function Restored(W) assert(not W.IsMinimized and not W.IsMaximized and W._body.Visible and W._resizeHandle.Visible) end
    Test("Live listener attached",function()
        local W=New(); if workspace.CurrentCamera then assert(W._viewportConnection and W._viewportConnection.Connected) end
    end)
    Test("Opt-out has no camera listener",function() local W=New(false); assert(W._viewportConnection==nil) end)
    Test("Rebind disconnects previous camera connection",function()
        if not workspace.CurrentCamera then error("Requires an active Studio camera") end
        local W=New(); local Old=W._viewportConnection
        W:_bindViewportCamera()
        assert(Old and not Old.Connected and W._viewportConnection and W._viewportConnection.Connected and W._viewportConnection~=Old)
    end)
    Test("Close disconnects camera and workspace observers",function()
        local W=New(); local Old=W._viewportConnection; local Connections=table.clone(W._connections)
        W:Close(); assert(W._viewportConnection==nil)
        if Old then assert(not Old.Connected) end
        for _,C in Connections do assert(not C.Connected) end
    end)
    Test("Destroyed window rejects viewport events",function() local W,F=New(); W:Close(); assert(not F(320,250)); Preferred(W) end)
    Test("Normal refit on viewport event",function() local W,F=New(); assert(F(320,250)); Geometry(W,320,250,0,0); Normal(W,320,250); Preferred(W) end)
    Test("Normal refit recovery",function() local W,F=New(); F(320,250); F(1200,900); Geometry(W,680,440,200,150); Normal(W,680,440); Restored(W) end)
    Test("Duplicate viewport event ignored",function() local W,F=New(); assert(F(320,250)); assert(not F(320,250)); Geometry(W,320,250,0,0) end)
    Test("Invalid viewport ignored",function() local W,F=New(); assert(not F(0,0)); assert(W._lastViewport==V(1200,900)); Geometry(W,680,440,200,150) end)
    Test("Opt-out ignores viewport events",function() local W,F=New(false); assert(not F(320,250)); Geometry(W,680,440,200,150) end)
    Test("Minimized width refits",function() local W,F=New(); W:Minimize(); WaitGeometry(W,680,54,200,150); F(320,250); Geometry(W,320,54,0,0); Min(W); Normal(W,320,250); Preferred(W) end)
    Test("Minimized recovers on expansion",function() local W,F=New(); W:Minimize(); F(320,250); F(1200,900); Geometry(W,680,54,200,150); Min(W); Preferred(W) end)
    Test("Minimized tiny viewport limits collapsed height",function() local W,F=New(); W:Minimize(); F(50,40); Geometry(W,50,40,0,0); Min(W); Normal(W,50,40); F(1200,900); Geometry(W,680,54,200,150) end)
    Test("Restore minimized in portrait",function() local W,F=New(); W:Minimize(); F(320,250); W:Restore(); WaitGeometry(W,320,250,0,0); Restored(W); F(1200,900); Geometry(W,680,440,200,150) end)
    Test("Maximized refits with margins",function() local W,F=New(); W:Maximize(); WaitGeometry(W,1176,876,12,12); F(320,250); Geometry(W,296,226,12,12); Max(W); Normal(W,320,250); Preferred(W) end)
    Test("Maximized refit exceeds configured maximum",function() local W,F=New(); W:Maximize(); F(1600,1000); Geometry(W,1576,976,12,12); Max(W); Normal(W,680,440); assert(W:GetMaxSize()==V(900,700)) end)
    Test("Maximized refits even if normal geometry unchanged",function() local W,F=New(); W:Maximize(); F(1400,1000); Geometry(W,1376,976,12,12); Normal(W,680,440) end)
    Test("Tiny maximized viewport",function() local W,F=New(); W:Maximize(); F(1,1); Geometry(W,1,1,0,0); Max(W); Normal(W,1,1) end)
    Test("Restore maximized in portrait",function() local W,F=New(); W:Maximize(); F(320,250); W:Restore(); WaitGeometry(W,320,250,0,0); Restored(W); F(1200,900); Geometry(W,680,440,200,150) end)
    Test("Hidden normal stays hidden",function() local W,F=New(); assert(W:Hide()); F(320,250); assert(not W:IsVisible()); Geometry(W,320,250,0,0); assert(W:Show()); Geometry(W,320,250,0,0) end)
    Test("Hidden minimized stays minimized",function() local W,F=New(); W:Minimize(); assert(W:Hide()); F(320,250); Min(W); assert(not W:IsVisible()); assert(W:Show()); Geometry(W,320,54,0,0) end)
    Test("Hidden maximized stays maximized",function() local W,F=New(); W:Maximize(); assert(W:Hide()); F(320,250); Max(W); assert(not W:IsVisible()); assert(W:Show()); Geometry(W,296,226,12,12) end)
    Test("Viewport change supersedes maximize animation",function() local W,F=New(); W:Maximize(); F(320,250); task.wait(.35); Geometry(W,296,226,12,12); Max(W) end)
    Test("Viewport change supersedes minimize animation",function() local W,F=New(); W:Minimize(); F(320,250); task.wait(.35); Geometry(W,320,54,0,0); Min(W) end)
    Test("Viewport change supersedes restore animation",function() local W,F=New(); W:Maximize(); WaitGeometry(W,1176,876,12,12); W:Restore(); F(320,250); task.wait(.35); Geometry(W,320,250,0,0); Restored(W) end)
    Test("Rapid orientation changes preserve preference",function() local W,F=New(); W:Maximize(); F(320,250); F(900,400); F(320,250); F(1200,900); task.wait(.35); Geometry(W,1176,876,12,12); W:Restore(); WaitGeometry(W,680,440,200,150); Preferred(W) end)
    Test("Viewport change cancels active resize",function() local W,F=New(); assert(W:_beginWindowGesture("Resize",A,false,Origin)); F(320,250); assert(not W:_isWindowGesturing() and not W:_moveWindowGesture(B,true,Origin+V(40,40))); Geometry(W,320,250,0,0) end)
    Test("Viewport change cancels drag even when size fits",function() local W,F=New(); assert(W:_beginWindowGesture("Drag",A,false,Origin)); F(1400,1000); assert(not W:_isWindowGesturing()); Geometry(W,680,440,200,150) end)
    Test("Repeated viewport does not cancel gesture",function() local W,F=New(); assert(W:_beginWindowGesture("Drag",A,false,Origin)); assert(not F(1200,900)); assert(W:_isWindowGesturing()); assert(W:_endWindowGesture(B,true)) end)
    Test("Multiple windows retain independent state",function()
        local W,F=New(); local O,G=New()
        W:Maximize(); O:Minimize(); F(320,250); G(320,250)
        Geometry(W,296,226,12,12); Geometry(O,320,54,0,0); Max(W); Min(O)
        F(1200,900); Geometry(W,1176,876,12,12); Geometry(O,320,54,0,0); Preferred(W); Preferred(O)
    end)
end
