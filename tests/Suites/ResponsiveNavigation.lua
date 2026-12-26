-- Permanent regression suite | Stage 11.4.6
return function(Context)
    local L=Context.Library
    local V,U=Vector2.new,UDim2.fromOffset
    local Policy=L:GetKeybindConflictPolicy()
    local function Clear()
        L:DestroyAll(); L:SetKeybindConflictPolicy("Allow"); task.wait()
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
    local function New(Width,Responsive)
        local W=L:CreateWindow({Size=V(Width or 680,440),MinSize=V(200,150),Responsive=Responsive})
        local View=V(1200,900)
        W._viewport=function() return View end
        W._lastViewport=View
        W.Root.Position=U(100,100); W.Root.Size=U(Width or 680,440); W:_rememberNormal()
        task.wait()
        return W,function(X,Y) View=V(X,Y); W:_onViewportChanged(); task.wait() end
    end
    local function Wait(F)
        local Deadline=os.clock()+3
        repeat task.wait() until F() or os.clock()>=Deadline
        assert(F(),"Timed out waiting for layout")
    end
    local function Resize(W,X,Y)
        W:SetSize(V(X,Y or 440))
        task.wait()
    end
    local function Compact(W)
        assert(W._compact and W._navigation._compact,"Expected compact layout")
        assert(W.Sidebar.Size==UDim2.new(1,0,0,60))
        assert(W.Content.Position==U(0,60) and W.Content.Size==UDim2.new(1,0,1,-60))
        assert(W._separator.Position==UDim2.new(0,0,1,-1) and W._separator.Size==UDim2.new(1,0,0,1))
        local N=W._navigation
        assert(N.Container.ScrollingDirection==Enum.ScrollingDirection.X)
        assert(N.Container.AutomaticCanvasSize==Enum.AutomaticSize.None)
        assert(N._layout.FillDirection==Enum.FillDirection.Horizontal)
    end
    local function Regular(W)
        assert(not W._compact and not W._navigation._compact,"Expected regular layout")
        assert(W.Sidebar.Size==UDim2.new(0,180,1,0))
        assert(W.Content.Position==U(180,0) and W.Content.Size==UDim2.new(1,-180,1,0))
        assert(W._separator.Position==UDim2.new(1,-1,0,0) and W._separator.Size==UDim2.new(0,1,1,0))
        local N=W._navigation
        assert(N.Container.ScrollingDirection==Enum.ScrollingDirection.Y and N.Container.AutomaticCanvasSize==Enum.AutomaticSize.Y)
        assert(N._layout.FillDirection==Enum.FillDirection.Vertical)
    end
    local function Tabs(W,N)
        local A={}
        for i=1,N do A[i]=W:CreateTab({Name="Tab "..i,Icon="home"}) end
        task.wait()
        return A
    end
    Test("Regular layout at 680",function() Regular(New(680)) end)
    Test("Compact layout below breakpoint",function() Compact(New(500)) end)
    Test("Exact breakpoint regular",function() Regular(New(560)) end)
    Test("559 is compact",function() Compact(New(559)) end)
    Test("Responsive opt-out is regular",function() local W=New(400,false); Regular(W); Resize(W,300); Regular(W) end)
    Test("Height alone does not select compact mode",function() local W=New(680); Resize(W,680,200); Regular(W) end)
    Test("Programmatic resize switches compact",function() local W=New(); Resize(W,500); Compact(W) end)
    Test("Resize back restores legacy layout",function() local W=New(500); Resize(W,680); Regular(W) end)
    Test("Viewport-driven layout transition",function() local W,F=New(); F(320,600); Compact(W); F(1200,900); Regular(W) end)
    Test("Manual resize switches layout",function()
        local W=New(); local A,B={},{}; assert(W:_beginWindowGesture("Resize",A,false,V(0,0)))
        assert(W:_moveWindowGesture(B,true,V(-150,0))); assert(W:_endWindowGesture(B,true)); task.wait(); Compact(W)
    end)
    Test("Initial real viewport chooses correct layout",function()
        local W=L:CreateWindow({Size=V(500,440),MinSize=V(200,150)}); Compact(W)
    end)
    Test("Compact tab size",function() local W=New(500); local T=Tabs(W,1)[1]; assert(T.NavigationButton.Size==U(144,44) and T._compact) end)
    Test("Regular tab size unchanged",function() local W=New(); local T=Tabs(W,1)[1]; assert(T.NavigationButton.Size==UDim2.new(1,0,0,38) and not T._compact) end)
    Test("Existing tab and page identity",function()
        local W=New(); local T=Tabs(W,1)[1]; local B,P=T.NavigationButton,T.Page
        Resize(W,450); assert(T.NavigationButton==B and T.Page==P and B.Parent==W._navigation.Container and P.Parent==W.Content); Compact(W)
        Resize(W,680); assert(T.NavigationButton==B and T.Page==P); Regular(W)
    end)
    Test("Selected tab and page survive layout change",function()
        local W=New(); local A=Tabs(W,3); W:SelectTab(A[2]); Resize(W,450)
        assert(W:GetActiveTab()==A[2] and A[2].Page.Visible and A[2].IsSelected and not A[1].Page.Visible)
        Resize(W,680); assert(W:GetActiveTab()==A[2] and A[2].Page.Visible)
    end)
    Test("Compact selection indicator",function()
        local W=New(500); local T=Tabs(W,1)[1]
        Wait(function() return T._indicator.Size==U(24,3) end)
        assert(T._indicator.AnchorPoint==V(.5,1) and T._indicator.Position==UDim2.new(.5,0,1,-3))
    end)
    Test("Regular selection indicator restored",function()
        local W=New(500); local T=Tabs(W,1)[1]; Resize(W,680)
        assert(T._indicator.Size==U(3,20) and T._indicator.AnchorPoint==V(0,.5))
    end)
    Test("Horizontal canvas spans all tabs",function() local W=New(450); Tabs(W,6); assert(W._navigation.Container.CanvasSize==U(6*144+5*5+4,0)) end)
    Test("Selecting last tab scrolls it into view",function()
        local W=New(450); local A=Tabs(W,8); W:SelectTab(A[8]); task.wait()
        local C=W._navigation.Container
        assert(C.CanvasPosition.X>0 and C.CanvasPosition.Y==0,"Last tab was not revealed")
    end)
    Test("Selecting first tab scrolls back",function()
        local W=New(450); local A=Tabs(W,8); W:SelectTab(A[8]); task.wait(); W:SelectTab(A[1]); task.wait()
        assert(W._navigation.Container.CanvasPosition.X<=3)
    end)
    Test("Canvas returns to vertical on expansion",function() local W=New(450); Tabs(W,8); Resize(W,680); Regular(W); assert(W._navigation.Container.CanvasPosition.X==0 and W._navigation.Container.CanvasSize==U(0,0)) end)
    Test("Adding tab after collapse uses compact geometry",function() local W=New(); Tabs(W,1); Resize(W,450); local T=W:CreateTab({Name="Extra"}); assert(T.NavigationButton.Size==U(144,44) and T.NavigationButton.LayoutOrder==2) end)
    Test("Removing tab updates horizontal canvas",function() local W=New(450); local A=Tabs(W,3); assert(W:RemoveTab(A[2])); assert(W:GetTabCount()==2 and W._navigation.Container.CanvasSize==U(297,0)) end)
    Test("Removing active tab selects replacement",function() local W=New(450); local A=Tabs(W,3); W:SelectTab(A[2]); W:RemoveTab(A[2]); assert(W:GetActiveTab()==A[3] and A[3].Page.Visible) end)
    Test("Clear and recreate compact tabs",function() local W=New(450); Tabs(W,3); W:ClearTabs(); assert(W:GetTabCount()==0 and W:GetActiveTab()==nil and W._navigation.Container.CanvasSize==U(0,0)); local T=W:CreateTab({Name="New"}); assert(T.NavigationButton.Size==U(144,44) and T.NavigationButton.LayoutOrder==1) end)
    Test("Section and component values survive",function()
        local W=New(); local T=Tabs(W,1)[1]; local S=T:CreateSection({Name="Settings"})
        local Toggle=S:CreateToggle({Name="Enabled",Default=true}); local Old=Toggle:GetValue()
        Resize(W,450); assert(T:GetSection("Settings")==S and Toggle:GetValue()==Old)
        Resize(W,680); assert(T:GetSection("Settings")==S and Toggle:GetValue()==Old)
    end)
    Test("Theme and accent propagate in compact",function()
        local W=New(450); local T=Tabs(W,1)[1]; local Color=Color3.fromRGB(200,100,80); W:SetAccent(Color)
        assert(T._palette.Accent==Color,"Palette propagation failed")
        Wait(function()
            local C=T._indicator.BackgroundColor3
            return math.abs(C.R-Color.R)<.001 and math.abs(C.G-Color.G)<.001 and math.abs(C.B-Color.B)<.001
        end); Compact(W)
    end)
    Test("Maximize and restore select displayed-width layout",function()
        local W=New(450); W:Maximize(); Wait(function() return W:GetSize().X==1176 and not W._compact end); Regular(W)
        W:Restore(); Wait(function() return W:GetSize().X==450 and W._compact end); Compact(W)
    end)
    Test("Hidden and minimized remain in their state",function()
        local W,F=New(); W:Minimize(); assert(W:Hide()); F(320,400); Compact(W)
        assert(W.IsMinimized and not W:IsVisible() and not W._body.Visible)
        assert(W:Show()); W:Restore(); Wait(function() return W:GetSize()==V(320,400) end); Compact(W)
    end)
    Test("Independent windows and cleanup",function()
        local W=New(450); local O=New(680); local T=Tabs(W,2)[1]; local C=W._navigation._sizeConnection
        Compact(W); Regular(O); W:Close()
        assert(T:IsDestroyed() and C and not C.Connected and not O.IsClosed); Regular(O)
    end)
end
