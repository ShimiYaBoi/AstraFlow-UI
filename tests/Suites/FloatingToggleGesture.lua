-- Permanent regression suite | Stage 11.5.6
return function(Context)
    local L=Context.Library
    local RS=game:GetService("ReplicatedStorage")
    local Root=RS:WaitForChild("AstralFlow")
    local M=require(Root.Core.InteractionManager)
    local V=Vector2.new
    local A,B={},{}
    local Policy=L:GetKeybindConflictPolicy()
    local function Clear()
        M.CancelAll()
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
    local function New(Config)
        Config=table.clone(Config or {})
        if Config.FloatingToggle==nil then Config.FloatingToggle=true end
        local W=L:CreateWindow(Config)
        local P=assert(W._floatingToggle)
        local View=V(1000,700)
        P._viewport=function() return View end
        local function Resize(X,Y) View=V(X,Y); P:_refitViewport() end
        P:_refitViewport()
        return W,P,Resize
    end
    local function Center(P) return P:_position()+V(P.Root.Size.X.Offset,P.Root.Size.Y.Offset)/2 end
    local function Begin(P,Pointer,Touch)
        local C=Center(P)
        assert(P:_beginGesture(Pointer or A,Touch==true,C),"Expected gesture")
        return C
    end
    local function Tap(P,Touch)
        local C=Begin(P,A,Touch)
        assert(P:_endGesture(A,not Touch,C))
    end
    local function Drag(P,Delta)
        local C=Begin(P)
        assert(P:_moveGesture(B,true,C+Delta))
        assert(P:_endGesture(A,true,C+Delta))
    end
    local function Idle(P) assert(not P:_isGesturing() and P._gestureStart==nil and not M.IsBusy()) end
    Test("Interactive geometry",function()
        local W,P=New(); assert(P.Root.Active and P.Root.Interactable and not P.Root.Selectable)
        assert(P:_position()==V(856,328) and P.Root.Position==UDim2.new(1,-12,.5,0))
    end)
    Test("Mouse tap hides",function() local W,P=New(); Tap(P,false); assert(not W:IsVisible() and P.Root.Visible); Idle(P) end)
    Test("Mouse tap shows",function() local W,P=New(); assert(W:Hide()); Tap(P,false); assert(W:IsVisible()); Idle(P) end)
    Test("Touch tap hides and restores",function() local W,P=New(); Tap(P,true); assert(not W:IsVisible()); Tap(P,true); assert(W:IsVisible()); Idle(P) end)
    Test("Duplicate release does not toggle",function() local W,P=New(); local C=Begin(P); assert(P:_endGesture(A,true,C)); assert(not P:_endGesture(A,true,C)); assert(not W:IsVisible()); Idle(P) end)
    Test("Subthreshold movement is tap",function() local W,P=New(); local C=Begin(P); P:_moveGesture(B,true,C+V(7,0)); assert(P._preferredPosition==nil); P:_endGesture(A,true,C+V(7,0)); assert(not W:IsVisible()) end)
    Test("Threshold becomes drag",function() local W,P=New(); Drag(P,V(-8,0)); assert(W:IsVisible() and P:_position()==V(848,328)); Idle(P) end)
    Test("Mouse drag repositions",function() local W,P=New(); Drag(P,V(-100,70)); assert(P:_position()==V(756,398) and W:IsVisible()); Idle(P) end)
    Test("Touch drag repositions without toggling",function() local W,P=New(); local C=Begin(P,A,true); P:_moveGesture(A,false,C+V(-60,-70)); P:_endGesture(A,false,C+V(-60,-70)); assert(P:_position()==V(796,258) and W:IsVisible()); Idle(P) end)
    Test("Drag returning to origin cannot tap",function() local W,P=New(); local C=Begin(P); P:_moveGesture(B,true,C-V(40,0)); P:_moveGesture(B,true,C); P:_endGesture(A,true,C); assert(W:IsVisible() and P:_position()==V(856,328)); Idle(P) end)
    Test("Release outside without drag cannot tap",function() local W,P=New(); local C=P:_position()+V(1,22); assert(P:_beginGesture(A,false,C)); P:_endGesture(A,true,C-V(3,0)); assert(W:IsVisible() and P._preferredPosition==nil); Idle(P) end)
    Test("Outside press refused",function() local W,P=New(); assert(not P:_beginGesture(A,false,V(0,0))); Idle(P) end)
    Test("Other touch ignored",function() local W,P=New(); local C=Begin(P,A,true); assert(not P:_beginGesture(B,true,C)); assert(not P:_moveGesture(B,false,C-V(100,0))); assert(not P:_endGesture(B,false,C)); assert(P:_isGesturing()); P:_endGesture(A,false,C); assert(not W:IsVisible()); Idle(P) end)
    Test("Mouse and touch cannot cross",function() local W,P=New(); local C=Begin(P,A,true); assert(not P:_moveGesture(B,true,C)); assert(not P:_endGesture(B,true,C)); P:_endGesture(A,false,C); assert(not W:IsVisible()); C=Begin(P,A,false); assert(not P:_endGesture(B,false,C)); P:_endGesture(A,true,C); assert(W:IsVisible()); Idle(P) end)
    Test("Normal touch state end activates exactly once",function()
        local W,P=New(); local C=Center(P); local Raw=P.Root.AbsolutePosition+(C-P:_position())
        local Input={UserInputType=Enum.UserInputType.Touch,Position=Vector3.new(Raw.X,Raw.Y,0)}
        assert(P:_beginInput(Input))
        assert(M._processPointerState(Input,Enum.UserInputState.End))
        assert(not P:_endGesture(Input,false,C) and not W:IsVisible()); Idle(P)
    end)
    Test("Touch cancellation never taps",function() local W,P=New(); local C=Begin(P,A,true); assert(M._processPointerState(A,Enum.UserInputState.Cancel)); assert(not P:_endGesture(A,false,C) and W:IsVisible()); Idle(P) end)
    Test("Clamp top and left",function() local W,P=New(); Drag(P,V(-5000,-5000)); assert(P:_position()==V(12,12) and W:IsVisible()); Idle(P) end)
    Test("Clamp bottom and right",function() local W,P=New(); Drag(P,V(5000,5000)); assert(P:_position()==V(856,644) and W:IsVisible()); Idle(P) end)
    Test("Default follows viewport",function() local W,P,Resize=New(); Resize(500,420); assert(P:_position()==V(356,188) and P._preferredPosition==nil) end)
    Test("Dragged position clamps and recovers",function() local W,P,Resize=New(); Drag(P,V(-100,100)); assert(P:_position()==V(756,428)); Resize(350,220); assert(P:_position()==V(206,164)); Resize(1000,700); assert(P:_position()==V(756,428)) end)
    Test("Extremely small viewport fits",function() local W,P,Resize=New(); Resize(20,10); local Pos=P:_position(); local Size=V(P.Root.Size.X.Offset,P.Root.Size.Y.Offset); assert(Pos.X>=0 and Pos.Y>=0 and Pos.X+Size.X<=20 and Pos.Y+Size.Y<=10); Resize(1000,700); assert(P.Root.Size==UDim2.fromOffset(132,44)) end)
    Test("Viewport change cancels gesture",function() local W,P,Resize=New(); local C=Begin(P); Resize(550,400); Idle(P); assert(not P:_endGesture(A,true,C) and W:IsVisible()) end)
    Test("Identical viewport preserves gesture",function() local W,P,Resize=New(); local C=Begin(P); Resize(1000,700); assert(P:_isGesturing()); P:_endGesture(A,true,C); assert(not W:IsVisible()); Idle(P) end)
    Test("Non-draggable pill still taps",function() local W,P=New({FloatingToggle={Draggable=false}}); Tap(P,false); assert(not W:IsVisible()); Tap(P,true); assert(W:IsVisible()); Idle(P) end)
    Test("Non-draggable swipe does not tap or move",function() local W,P=New({FloatingToggle={Draggable=false}}); Drag(P,V(-100,20)); assert(P._preferredPosition==nil and W:IsVisible()); Idle(P) end)
    Test("Window and pill exclude each other",function() local W,P=New(); local C=Center(P); assert(W:_beginWindowGesture("Drag",A,false,V(20,20))); assert(not P:_beginGesture(B,true,C)); assert(W:_endWindowGesture(A,true)); Begin(P); assert(not W:_beginWindowGesture("Resize",B,true,V(20,20))); P:_cancelGesture(); Idle(P) end)
    Test("Modal cancels and blocks",function()
        local W,P=New()
        -- Use the owning window's modal; global gate also protects other windows.
        local C=Begin(P); local D=W:Dialog({Title="Modal",Style="Confirm"})
        assert(D and not P:_isGesturing()); assert(not P:_beginGesture(A,false,C) and W:IsVisible())
    end)
    Test("Disabled ScreenGui cancels",function() local W,P=New(); local C=Begin(P); W.Gui.Enabled=false; assert(not P:_endGesture(A,true,C)); Idle(P); assert(not P:_beginGesture(A,false,C)); W.Gui.Enabled=true; assert(W:IsVisible()) end)
    Test("Close releases and disconnects",function() local W,P=New(); Begin(P); W:Close(); assert(P:IsDestroyed() and #P._connections==0 and not M.IsBusy() and P.Root.Parent==nil); assert(not P:_beginGesture(A,false,V(0,0))) end)
    Test("Pills independent even without responsive layout",function()
        local W,P=New({Responsive=false}); local Q,R=New()
        Drag(P,V(-100,0)); assert(P:_position()~=R:_position()); Tap(P,false)
        assert(not W:IsVisible() and Q:IsVisible()); Tap(R,true); assert(not Q:IsVisible() and not W:IsVisible()); Idle(R)
    end)
    -- These use the same event adapters as the live GuiButton/UIS connections,
    -- rather than only calling the local-coordinate gesture test seams.
    local function Input(Kind,Raw,State)
        return {UserInputType=Kind,Position=Vector3.new(Raw.X,Raw.Y,0),UserInputState=State or Enum.UserInputState.Begin}
    end
    local Kind=Enum.UserInputType
    local State=Enum.UserInputState
    local function RenderCenter(P)
        return P.Root.AbsolutePosition+V(P.Root.Size.X.Offset,P.Root.Size.Y.Offset)/2
    end
    Test("Transparent hitbox covers all decoration",function()
        local W,P=New()
        local H=P._hitbox
        assert(H.Parent==P.Root and H:IsA("TextButton") and H.Active and H.Interactable)
        assert(H.Size==UDim2.fromScale(1,1) and H.Position==UDim2.fromOffset(0,0))
        assert(H.BackgroundTransparency==1 and H.ZIndex>P._label.ZIndex and H.ZIndex>P._icon.ZIndex)
    end)
    Test("Mouse event adapter uses rendered GUI coordinates",function()
        local W,P=New(); local R=RenderCenter(P)
        assert(P:_beginInput(Input(Kind.MouseButton1,R)))
        assert(P._gestureStart==Center(P))
        assert(P:_endInput(Input(Kind.MouseButton1,R,State.End)))
        assert(not W:IsVisible()); Idle(P)
    end)
    Test("Mouse input adapter drag uses stable translation",function()
        local W,P=New(); local R=RenderCenter(P); local Start=P:_position()
        assert(P:_beginInput(Input(Kind.MouseButton1,R)))
        assert(P:_moveInput(Input(Kind.MouseMovement,R+V(-60,30),State.Change)))
        assert(P:_moveInput(Input(Kind.MouseMovement,R+V(-90,40),State.Change)))
        assert(P:_endInput(Input(Kind.MouseButton1,R+V(-90,40),State.End)))
        assert(P:_position()==Start+V(-90,40) and W:IsVisible()); Idle(P)
    end)
    Test("Touch input adapter drag and terminal release",function()
        local W,P=New(); local R=RenderCenter(P); local Start=P:_position()
        local I=Input(Kind.Touch,R)
        assert(P:_beginInput(I))
        I.Position=Vector3.new(R.X-90,R.Y+30,0)
        assert(P:_moveInput(I))
        assert(M._processPointerState(I,State.End))
        assert(P:_position()==Start+V(-90,30) and W:IsVisible())
        assert(not P:_endInput(I)); Idle(P)
    end)
    Test("Input adapters refuse unrelated and canceled inputs",function()
        local W,P=New(); local R=RenderCenter(P); local I=Input(Kind.Touch,R)
        assert(not P:_beginInput(Input(Kind.MouseButton2,R)))
        assert(P:_beginInput(I))
        assert(not P:_endInput(Input(Kind.Touch,R,State.Cancel)))
        I.UserInputState=State.Cancel
        assert(P:_endInput(I) and W:IsVisible()); Idle(P)
    end)
end
