-- Stage 13.7 | Permanent FloatingToggleLayerIntegration regression.
return function(Context)
    local L=Context.Library
    local V,U=Vector2.new,UDim2.fromOffset
    local Policy,Default=L:GetKeybindConflictPolicy(),L:GetDefaultTheme()
    local OriginalNotifications=L:GetNotificationConfiguration()
    local function Clear()
        L:DestroyAll(); L:SetKeybindConflictPolicy("Allow"); L:SetDefaultTheme("Dark"); L:ResetAccent()
        task.wait()
        assert(L:GetWindowCount()==0 and L:GetKeybindCount()==0)
    end
    Context:Defer(function()
        local Clean,CleanupErr=xpcall(Clear,debug.traceback)
        L:SetDefaultTheme(Default); L:SetKeybindConflictPolicy(Policy)
        L:ResetNotificationConfiguration()
        L:ConfigureNotifications(OriginalNotifications)
        if not Clean then error(CleanupErr,0) end
    end)
    local function Test(Name,Run)
        Context:Test(Name,function()
            local Ok,Err=xpcall(function() Clear(); Run() end,debug.traceback)
            local Clean,CleanupErr=xpcall(Clear,debug.traceback)
            if not Ok then error(Err,0) end
            if not Clean then error(CleanupErr,0) end
        end)
    end
    local function Wait(F)
        local Deadline=os.clock()+5
        repeat if F() then return end; task.wait() until os.clock()>=Deadline
        error("Pill layout timed out",2)
    end
    local function New()
        local W=L:Window({Title="Pill layer test",Loading=false,Home=false,FloatingToggle=true,Responsive=true,
            Theme="Dark",Size=V(400,300),MinSize=V(200,150)})
        local P=assert(W._floatingToggle)
        local View=V(1000,700)
        W._viewport=function() return View end; W._lastViewport=View
        P._viewport=function() return View end; P:_refitViewport()
        W.Root.Position=U(100,100); W.Root.Size=U(400,300); W:_rememberNormal()
        Wait(function() return W.Root.AbsoluteSize==V(400,300) and P.Root.AbsoluteSize==V(132,44) end)
        return W,P
    end
    local function Place(W,P,Pos)
        W:SetFloatingTogglePosition(Pos)
        Wait(function() return (P.Root.AbsolutePosition-W.Gui.AbsolutePosition-Pos).Magnitude<=2 end)
        return P.Root.AbsolutePosition+P.Root.AbsoluteSize/2
    end
    local function Input(Kind,Point,State)
        return {UserInputType=Kind,Position=Vector3.new(Point.X,Point.Y,0),UserInputState=State or Enum.UserInputState.Begin}
    end
    local function Tap(P,At,Touch)
        local Kind=if Touch then Enum.UserInputType.Touch else Enum.UserInputType.MouseButton1
        local I=Input(Kind,At)
        assert(P:_beginUncoveredInput(I)); I.UserInputState=Enum.UserInputState.End
        assert(P:_endInput(I))
    end

    Test("Pill sibling and every decorative layer are behind window",function()
        local W,P=New()
        assert(W.Gui.ZIndexBehavior==Enum.ZIndexBehavior.Sibling and P.Root.Parent==W.Gui and W.Root.Parent==W.Gui)
        assert(P.Root.ZIndex<W.Root.ZIndex and P._hitbox.ZIndex<W.Root.ZIndex)
        assert(P._hitbox.ZIndex>P._icon.ZIndex and P._hitbox.ZIndex>P._label.ZIndex and P._hitbox.Interactable)
    end)

    Test("Covered mouse press cannot toggle window",function()
        local W,P=New(); local At=Place(W,P,V(180,180))
        assert(P:_isCoveredAt(At) and not P:_beginUncoveredInput(Input(Enum.UserInputType.MouseButton1,At)))
        assert(W:IsVisible() and not P:_isGesturing())
    end)

    Test("Covered touch press cannot toggle window",function()
        local W,P=New(); local At=Place(W,P,V(180,180))
        assert(not P:_beginUncoveredInput(Input(Enum.UserInputType.Touch,At)))
        assert(W:IsVisible() and not P:_isGesturing())
    end)

    Test("Visible outside pill can hide window with mouse",function()
        local W,P=New(); local At=Place(W,P,V(650,180))
        assert(not P:_isCoveredAt(At)); Tap(P,At,false); assert(not W:IsVisible() and P.Root.Visible)
    end)

    Test("Covered pill becomes available when window hidden",function()
        local W,P=New(); local At=Place(W,P,V(180,180)); assert(P:_isCoveredAt(At))
        assert(W:Hide() and P.Root.Visible and not P:_isCoveredAt(At))
        Tap(P,At,true); assert(W:IsVisible() and P:_isCoveredAt(At) and W:GetFloatingTogglePosition()==V(180,180))
    end)

    Test("Partial overlap blocks only portion inside window",function()
        local W,P=New(); Place(W,P,V(445,180)); local R=P.Root.AbsolutePosition
        local Covered=R+V(10,22); local Exposed=R+V(115,22)
        assert(P:_isCoveredAt(Covered) and not P:_isCoveredAt(Exposed))
        assert(not P:_beginUncoveredInput(Input(Enum.UserInputType.MouseButton1,Covered)))
        Tap(P,Exposed,false); assert(not W:IsVisible())
    end)

    Test("Drag starting outside may finish behind window without toggle",function()
        local W,P=New(); local At=Place(W,P,V(650,180))
        local I=Input(Enum.UserInputType.MouseButton1,At); assert(P:_beginUncoveredInput(I))
        local Dest=At+V(-470,0)
        assert(P:_moveInput(Input(Enum.UserInputType.MouseMovement,Dest,Enum.UserInputState.Change)))
        assert(P:_endInput(Input(Enum.UserInputType.MouseButton1,Dest,Enum.UserInputState.End)))
        assert(W:IsVisible() and W:GetFloatingTogglePosition()==V(180,180) and not P:_isGesturing())
        Wait(function() return P:_isCoveredAt(P.Root.AbsolutePosition+P.Root.AbsoluteSize/2) end)
    end)

    Test("Theme changes preserve behind-window order and position",function()
        local W,P=New(); local At=Place(W,P,V(180,180)); W:SetTheme("Light"); W:SetAccent(Color3.fromRGB(230,145,44))
        assert(W._floatingToggle==P and P.Root.ZIndex<W.Root.ZIndex and P:_isCoveredAt(At))
        assert(P._stroke.Color==W:GetPalette().Accent and W:GetFloatingTogglePosition()==V(180,180))
    end)

    Test("Re-enabled pill uses same lower layer and saved position",function()
        local W,P=New(); Place(W,P,V(180,180)); assert(W:SetFloatingToggleEnabled(false))
        assert(P:IsDestroyed() and W:SetFloatingToggleEnabled(true))
        local Q=assert(W._floatingToggle); Q._viewport=function() return V(1000,700) end; Q:_refitViewport()
        assert(Q~=P and Q._ownerRoot==W.Root and Q.Root.ZIndex<W.Root.ZIndex and W:GetFloatingTogglePosition()==V(180,180))
    end)

    Test("Closing owner destroys pill and releases owner reference",function()
        local W,P=New(); W:Close()
        assert(P:IsDestroyed() and P.Root.Parent==nil and P._ownerRoot==nil)
    end)
end
