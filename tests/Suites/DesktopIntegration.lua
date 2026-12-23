-- Permanent regression suite | Stage 11.7 | Modular only
return function(Context)
    local RS=game:GetService("ReplicatedStorage")
    local UIS=game:GetService("UserInputService")
    local Root=RS:WaitForChild("AstralFlow")
    local L=Context.Library
    local K=require(Root.Core.KeybindManager)
    local M=require(Root.Core.InteractionManager)
    local Layout=require(Root.Core.FloatingToggleManager)
    local TextEntry=require(Root.Utilities.TextEntry)
    local V,U=Vector2.new,UDim2.fromOffset
    local Key=Enum.KeyCode
    local A,B={},{}
    local Policy,DefaultTheme=L:GetKeybindConflictPolicy(),L:GetDefaultTheme()
    local function Clear()
        L:DestroyAll(); M.CancelAll()
        L:SetKeybindConflictPolicy("Allow"); L:SetDefaultTheme(DefaultTheme)
        task.wait()
        assert(not M.IsBusy() and Layout._getCount()==0 and not K._isRecording(),"Interaction state leaked")
    end
    Context:Defer(function()
        local Ok,Problem=xpcall(Clear,debug.traceback)
        L:SetKeybindConflictPolicy(Policy); L:SetDefaultTheme(DefaultTheme)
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
    local function Wait(F,Message)
        local Deadline=os.clock()+3
        repeat task.wait() until F() or os.clock()>=Deadline
        assert(F(),Message or "Desktop integration timed out")
    end
    local function New(Patch)
        local C={Title="Desktop",Icon="home",Theme="Dark",FloatingToggle=false,Size=V(680,440),MinSize=V(430,300),MaxSize=V(900,700)}
        for Name,Value in pairs(Patch or {}) do C[Name]=Value end
        local W=L:CreateWindow(C)
        W._viewport=function() return V(1200,900) end
        W._lastViewport=V(1200,900)
        W.Root.Position=U(100,100); W.Root.Size=U(680,440); W:_rememberNormal()
        local T=W:CreateTab({Name="Main",Icon="home"}); local S=T:CreateSection({Name="Controls"})
        W:SelectTab(T)
        Wait(function() return W.Root.AbsoluteSize.X==680 and not W._compact end)
        return W,T,S
    end
    local function Finish(W) W:_finishGeometry(); task.wait() end
    local function Gesture(W,Kind,Delta)
        assert(W:_beginWindowGesture(Kind,A,false,V(0,0)))
        assert(W:_moveWindowGesture(B,true,Delta))
        assert(W:_endWindowGesture(A,true) and not M.IsBusy())
    end
    local function Dispatch(Value,Processed,Focused) return K._dispatchKeyboard(Value,Processed==true,Focused==true) end
    local function Bind(S,Default,Callback) return S:CreateKeybind({Name="Action",Default=Default,Callback=Callback}) end
    local function Slider(S,Callback)
        local X=S:CreateSlider({Name="Level",Min=0,Max=100,Default=0,Increment=1,Callback=Callback})
        Wait(function() return X.Root.Hitbox.Track.AbsoluteSize.X>0 end)
        return X
    end
    local function SX(X,N) local F=X.Root.Hitbox.Track; return F.AbsolutePosition.X+F.AbsoluteSize.X*N end
    local function Color(S)
        local C=S:CreateColorPicker({Name="Color",Default=Color3.fromRGB(255,0,0)})
        assert(C:Open()); Wait(function() return C.Root.Panel.SaturationValue.AbsoluteSize.X>0 and C.Root.Panel.SaturationValue.AbsoluteSize.Y>0 end)
        task.wait(.35)
        return C
    end
    local function CP(C,X,Y) local F=C.Root.Panel.SaturationValue; return F.AbsolutePosition+F.AbsoluteSize*V(X,Y) end
    local function Focus(F)
        F:CaptureFocus(); Wait(function() return F:IsFocused() end,"TextBox failed to acquire focus")
    end
    local function Pill(W)
        local P=assert(W._floatingToggle)
        P._viewport=function() return V(1200,900) end; P:_refitViewport()
        return P
    end
    local function Tap(P)
        local C=P:_position()+V(P.Root.Size.X.Offset,P.Root.Size.Y.Offset)/2
        assert(P:_beginGesture(A,false,C) and P:_endGesture(A,true,C))
    end
    Test("Default follows device capability, desktop opt-out",function()
        local W=L:CreateWindow({Title="Automatic"}); assert(W:IsFloatingToggleEnabled()==UIS.TouchEnabled)
        local D=New(); assert(not D:IsFloatingToggleEnabled() and D:GetFloatingTogglePosition()==nil)
    end)
    Test("Desktop layout and navigation remain regular",function()
        local W,T,S=New(); assert(W.Sidebar.Size==UDim2.new(0,180,1,0) and W.Content.Position==U(180,0))
        assert(W:GetActiveTab()==T and T.Page.Visible and W._resizeHandle.Size==U(22,22))
        for _,C in W._controls do assert(C.Size==U(30,30)) end
    end)
    Test("Floating toggle explicitly enabled on desktop",function() local W=New({FloatingToggle=true}); local P=Pill(W); assert(P.Root.Visible and W:IsFloatingToggleEnabled()); Tap(P); assert(not W:IsVisible()); Tap(P); assert(W:IsVisible()) end)
    Test("Mouse drag and keyboard visibility preserve position",function() local W=New(); Gesture(W,"Drag",V(80,60)); assert(W.Root.Position==U(180,160)); assert(Dispatch(Key.RightShift) and not W:IsVisible()); assert(Dispatch(Key.RightShift) and W.Root.Position==U(180,160)) end)
    Test("Window resize preserves active tab and value",function() local W,T,S=New(); local X=S:CreateToggle({Name="Flag",Default=true}); Gesture(W,"Resize",V(80,40)); assert(W:GetSize()==V(760,480) and W:GetActiveTab()==T and X:GetValue()) end)
    Test("Mouse resize respects configured minimum and maximum",function() local W=New(); Gesture(W,"Resize",V(-900,-900)); assert(W:GetSize()==V(430,300)); Gesture(W,"Resize",V(900,900)); assert(W:GetSize()==V(900,700)) end)
    Test("Dragged and resized window minimizes and restores",function()
        local W=New(); Gesture(W,"Drag",V(35,45)); Gesture(W,"Resize",V(40,20)); W:Minimize(); Finish(W)
        assert(W.IsMinimized and not W._body.Visible and W:GetSize()==V(720,54)); W:Restore(); Finish(W)
        assert(W:GetSize()==V(720,460) and W.Root.Position==U(135,145) and W._body.Visible)
    end)
    Test("Maximize restore preserves resized geometry",function() local W=New(); Gesture(W,"Resize",V(60,40)); W:Maximize(); Finish(W); assert(W.IsMaximized and W:GetSize()==V(1176,876)); W:Restore(); Finish(W); assert(W:GetSize()==V(740,480) and W.Root.Position==U(100,100)) end)
    Test("Keyboard hides maximized window without resetting state",function() local W=New(); W:Maximize(); Finish(W); Dispatch(Key.RightShift); assert(not W:IsVisible() and W.IsMaximized); Dispatch(Key.RightShift); assert(W:IsVisible() and W.IsMaximized and W:GetSize()==V(1176,876)) end)
    Test("Mouse resize crosses compact breakpoint and back",function()
        local W,T,S=New(); local X=S:CreateToggle({Name="Flag",Default=true})
        Gesture(W,"Resize",V(-180,0)); Wait(function() return W._compact end); assert(W:GetActiveTab()==T and X:GetValue())
        Gesture(W,"Resize",V(180,0)); Wait(function() return not W._compact end); assert(W:GetActiveTab()==T and X:GetValue())
    end)
    Test("Tab round trip retains component identity and values",function()
        local W,T,S=New(); local X=S:CreateToggle({Name="Flag",Default=true})
        local Other=W:CreateTab({Name="Other"}); W:SelectTab(Other); assert(W:GetActiveTab()==Other)
        W:SelectTab(T); assert(W:GetActiveTab()==T and T.Page.Visible and not Other.Page.Visible and X:GetValue() and not X:IsDestroyed())
    end)
    Test("Button action updates progress exactly once",function()
        local W,T,S=New(); local P=S:CreateProgressBar({Name="Progress",Default=0,Animated=false}); local Calls=0
        local C=S:CreateButton({Name="Increment",Callback=function() Calls+=1; P:Increment(10) end})
        assert(C:Fire() and Calls==1 and P:GetValue()==10); C:SetEnabled(false); assert(not C:Fire() and Calls==1)
    end)
    Test("Toggle action drives another component",function()
        local W,T,S=New(); local P=S:CreateProgressBar({Name="Progress",Default=0,Animated=false}); local Calls=0
        local X=S:CreateToggle({Name="Enable",Default=false,Callback=function(Value) Calls+=1; P:SetValue(if Value then 100 else 0) end})
        X:Toggle(); assert(X:GetValue() and P:IsComplete() and Calls==1); X:Toggle(); assert(P:GetValue()==0 and Calls==2)
    end)
    Test("Mouse slider updates progress without locking scroll",function()
        local W,T,S=New(); local P=S:CreateProgressBar({Name="Progress",Default=0,Animated=false}); local X=Slider(S,function(Value) P:SetValue(Value) end)
        assert(T.Page.ScrollingEnabled and X:_beginSliderDrag(A,false,SX(X,.2))); assert(X:_moveSliderDrag(B,true,SX(X,.8)))
        assert(X:_endSliderDrag(A,true) and X:GetValue()==80 and P:GetValue()==80 and T.Page.ScrollingEnabled)
    end)
    Test("Keyboard hide cancels slider and restores interaction",function()
        local W,T,S=New(); local X=Slider(S); assert(X:_beginSliderDrag(A,false,SX(X,.3)))
        assert(Dispatch(Key.RightShift) and not W:IsVisible() and not X:_isSliderDragging() and not M.IsBusy())
        Dispatch(Key.RightShift); assert(X:_beginSliderDrag(A,false,SX(X,.7))); assert(X:_endSliderDrag(A,true))
    end)
    Test("Searchable dropdown retains selection through focus",function()
        local W,T,S=New(); local D=S:CreateDropdown({Name="Choice",Options={"Apple","Banana","Cherry"},Default="Apple",Searchable=true})
        assert(D:Open()); task.wait(.35); local F=D.Root.Panel.SearchBox; Focus(F); F.Text="Ban"; task.wait()
        assert(F:IsFocused() and D:GetValue()=="Apple"); F:ReleaseFocus(false); assert(D:Close() and D:GetValue()=="Apple")
    end)
    Test("Dropdown selection updates button callback context",function()
        local W,T,S=New(); local Selection
        local D=S:CreateDropdown({Name="Choice",Options={"A","B"},Default="A"})
        local C=S:CreateButton({Name="Apply",Callback=function() Selection=D:GetValue() end})
        assert(D:Open() and D:SetValue("B")); D:Close(); assert(C:Fire() and Selection=="B")
    end)
    Test("Color mouse drag locks and restores scrolling",function()
        local W,T,S=New(); local C=Color(S); assert(C:_beginColorDrag("SV",A,false,CP(C,.5,.5)))
        assert(not T.Page.ScrollingEnabled and C:_moveColorDrag(B,true,CP(C,.75,.25)))
        assert(C:_endColorDrag(A,true) and T.Page.ScrollingEnabled); local H,Sat,Val=C:GetHSV(); assert(math.abs(Sat-.75)<.03 and math.abs(Val-.75)<.03)
    end)
    Test("Color editing propagates owner accent when applied",function()
        local W,T,S=New(); local C=Color(S); C:SetCallback(function(Value) W:SetAccent(Value) end)
        assert(C:_commitColorField("Hex","#3399EE")); assert(C:GetHex()=="#3399EE" and W:GetPalette().Accent==C:GetValue())
    end)
    Test("Runtime keyboard remap while visible",function() local W=New(); assert(W:SetToggleKey(Key.F8)); assert(not Dispatch(Key.RightShift) and W:IsVisible()); assert(Dispatch(Key.F8) and not W:IsVisible()); assert(Dispatch(Key.F8) and W:IsVisible()) end)
    Test("Processed keyboard event does not toggle or activate",function()
        local W,T,S=New(); local Calls=0; Bind(S,Key.F8,function() Calls+=1 end)
        assert(not Dispatch(Key.RightShift,true) and not Dispatch(Key.F8,true) and W:IsVisible() and Calls==0)
    end)
    Test("Component keyboard activation does not toggle window",function()
        local W,T,S=New(); local Calls=0; local P=S:CreateProgressBar({Name="Progress",Default=0,Animated=false})
        Bind(S,Key.F8,function() Calls+=1; P:Increment(10) end); assert(Dispatch(Key.F8) and Calls==1 and P:GetValue()==10 and W:IsVisible())
    end)
    Test("Recording window toggle key consumes entire event",function()
        local W,T,S=New(); local Calls=0; local C=Bind(S,Key.F8,function() Calls+=1 end)
        assert(C:StartRecording()); assert(Dispatch(Key.RightShift) and not C:IsRecording() and C:GetValue()==Key.RightShift and W:IsVisible() and Calls==0)
    end)
    Test("Outside desktop click cancels recording, inside does not",function()
        local W,T,S=New(); local C=Bind(S,Key.F8); assert(C:StartRecording()); assert(not K._dispatchPointer(W.Root.AbsolutePosition+V(20,20)) and C:IsRecording())
        assert(K._dispatchPointer(W.Root.AbsolutePosition-V(50,50)) and not C:IsRecording())
    end)
    Test("Focused native TextBox gates keyboard routes",function()
        local W,T,S=New(); local Calls=0; Bind(S,Key.F8,function() Calls+=1 end); local I=S:CreateInput({Name="Text"})
        local F=I.Root.Field.TextBox; Focus(F); local Focused=UIS:GetFocusedTextBox()==F
        assert(Focused and not Dispatch(Key.RightShift,false,Focused) and not Dispatch(Key.F8,false,Focused) and W:IsVisible() and Calls==0)
        F:ReleaseFocus(false); Wait(function() return not F:IsFocused() end); assert(Dispatch(Key.F8) and Calls==1)
    end)
    Test("Keyboard Return submits text once and releases focus",function()
        local W,T,S=New(); local Calls=0; local I=S:CreateInput({Name="Text",Default="old",Callback=function(Value) if Value=="new" then Calls+=1 end end})
        local F=I.Root.Field.TextBox; Focus(F); F.Text="new"; task.wait()
        assert(TextEntry.ReturnPressed(F,function() return true end,function() F:ReleaseFocus(false) end))
        Wait(function() return not F:IsFocused() end); task.wait()
        assert(I:GetValue()=="new" and Calls==1 and Dispatch(Key.RightShift) and not W:IsVisible())
    end)
    Test("Mouse pill drag, tap and keyboard cooperate",function()
        local W=New({FloatingToggle=true}); local P=Pill(W); local Before=P:_position(); local C=Before+V(P.Root.Size.X.Offset,P.Root.Size.Y.Offset)/2
        assert(P:_beginGesture(A,false,C)); assert(P:_moveGesture(B,true,C-V(80,30))); assert(P:_endGesture(A,true,C-V(80,30)))
        assert(P:_position()==Before-V(80,30) and W:IsVisible()); Tap(P); assert(not W:IsVisible()); Dispatch(Key.RightShift); assert(W:IsVisible())
    end)
    Test("Two desktop windows have independent keys and geometry",function()
        local W=New({ToggleKey=Key.F8}); local Q=New({ToggleKey=Key.F9}); Gesture(W,"Drag",V(60,30)); Dispatch(Key.F8)
        assert(not W:IsVisible() and Q:IsVisible() and Q.Root.Position==U(100,100)); Dispatch(Key.F9); assert(not Q:IsVisible()); Dispatch(Key.F8); assert(W:IsVisible() and W.Root.Position==U(160,130))
    end)
    Test("Theme resize and visibility retain component data",function()
        local W,T,S=New({FloatingToggle=true}); local X=S:CreateToggle({Name="Flag",Default=true}); local I=S:CreateInput({Name="Text",Default="saved"})
        local P=Pill(W); local Before=P:_position(); W:SetTheme("Light"); W:SetAccent(Color3.fromRGB(50,140,220)); W:SetSize(V(760,480))
        W:Hide(); W:Show(); assert(X:GetValue() and I:GetValue()=="saved" and P:_position()==Before and P._stroke.Color==W:GetPalette().Accent)
    end)
    Test("Destroy during mouse gesture removes keys, pill and controls",function()
        local W,T,S=New({FloatingToggle=true}); local P=Pill(W); local X=Slider(S); Bind(S,Key.F8,function() end)
        assert(X:_beginSliderDrag(A,false,SX(X,.5))); W:Close(); assert(W.IsClosed and X:IsDestroyed() and P:IsDestroyed() and not M.IsBusy())
        assert(Layout._getCount()==0 and L:GetWindowCount()==0 and L:GetKeybindCount()==0 and not Dispatch(Key.F8))
    end)
end
