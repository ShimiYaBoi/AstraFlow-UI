-- Permanent regression suite | Stage 11.7 | Modular only
return function(Context)
    local RS=game:GetService("ReplicatedStorage")
    local UIS=game:GetService("UserInputService")
    local Root=RS:WaitForChild("AstralFlow")
    local PlayerGui=game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    local L=Context.Library
    local K=require(Root.Core.KeybindManager)
    local Dialog=require(Root.Overlays.Dialog)
    local M=require(Root.Core.InteractionManager)
    local Layout=require(Root.Core.FloatingToggleManager)
    local TextEntry=require(Root.Utilities.TextEntry)
    local V,U=Vector2.new,UDim2.fromOffset
    local Key=Enum.KeyCode
    local A,B={},{}
    local Policy,DefaultTheme=L:GetKeybindConflictPolicy(),L:GetDefaultTheme()
    local Capacity=L:GetMaxVisibleNotifications()
    local function Clear()
        L:DestroyAll(); M.CancelAll()
        L:SetKeybindConflictPolicy("Allow"); L:SetDefaultTheme(DefaultTheme); L:SetMaxVisibleNotifications(Capacity)
        task.wait()
        assert(not M.IsBusy() and Layout._getCount()==0 and not K._isRecording() and not Dialog._hasMountedModal(),"Interaction state leaked")
        assert(L:GetWindowCount()==0 and L:GetPopupCount()==0 and L:GetNotificationCount()==0,"Overlay registry leaked")
    end
    Context:Defer(function()
        local Ok,Problem=xpcall(Clear,debug.traceback)
        L:SetKeybindConflictPolicy(Policy); L:SetDefaultTheme(DefaultTheme); L:SetMaxVisibleNotifications(Capacity)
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
        assert(F(),Message or "Cross-platform lifecycle timed out")
    end
    -- Synthetic viewport changes exercise runtime layout without changing Studio's actual device.
    local Phone, Landscape, Tablet = V(390,844), V(844,390), V(768,1024)
    local Desktop=V(1200,900)
    local function New(Patch)
        local C={Title="Cross-platform lifecycle",Icon="home",Theme="Dark",FloatingToggle=true,Size=V(680,440),MinSize=V(430,300),MaxSize=V(900,700)}
        for Name,Value in pairs(Patch or {}) do C[Name]=Value end
        local W=L:CreateWindow(C)
        local View=V(1200,900)
        W._viewport=function() return View end
        W._lastViewport=View
        W.Root.Position=U(100,100); W.Root.Size=U(680,440); W:_rememberNormal()
        local P=W._floatingToggle
        if P then P._viewport=function() return View end; P:_refitViewport() end
        local T=W:CreateTab({Name="Main",Icon="home"}); local S=T:CreateSection({Name="Controls"})
        W:SelectTab(T)
        Wait(function() return W.Root.AbsoluteSize==V(680,440) and not W._compact end)
        local function Resize(Next)
            View=Next
            W:_onViewportChanged()
            if P then P:_refitViewport() end
            Wait(function()
                local Size=W:GetSize()
                return W.Root.AbsoluteSize==Size and W._compact==(Size.X<560)
            end,"Viewport layout did not settle")
            task.wait()
        end
        return W,T,S,Resize,P
    end
    local function Center(P) return P:_position()+V(P.Root.Size.X.Offset,P.Root.Size.Y.Offset)/2 end
    local function Tap(P) local C=Center(P); assert(P:_beginGesture(A,true,C) and P:_endGesture(A,false,C)) end
    local function Slider(S,Callback)
        local X=S:CreateSlider({Name="Level",Min=0,Max=100,Default=25,Increment=1,Callback=Callback})
        Wait(function() return X.Root.Hitbox.Track.AbsoluteSize.X>0 end)
        return X
    end
    local function SX(X,N) local F=X.Root.Hitbox.Track; return F.AbsolutePosition.X+F.AbsoluteSize.X*N end
    local function Color(S)
        local C=S:CreateColorPicker({Name="Color",Default=Color3.fromRGB(255,0,0)})
        assert(C:Open()); task.wait(.35)
        Wait(function() local F=C.Root.Panel.SaturationValue; return F.AbsoluteSize.X>0 and F.AbsoluteSize.Y>0 end)
        return C
    end
    local function CP(C,X,Y) local F=C.Root.Panel.SaturationValue; return F.AbsolutePosition+F.AbsoluteSize*V(X,Y) end
    local function Draft(F,Value)
        F:CaptureFocus(); Wait(function() return F:IsFocused() end)
        F.Text=Value; task.wait()
    end
    local function Return(F)
        assert(TextEntry.ReturnPressed(F,function() return true end,function() F:ReleaseFocus(false) end))
        Wait(function() return not F:IsFocused() end); task.wait()
    end
    local function Modal(W,Config)
        local D=W:Dialog(Config or {Title="Modal"})
        Wait(function() return D:IsVisible() and D.Root and D.Root.AbsoluteSize.Y>32 end,"Dialog did not open")
        return D
    end
    local function Pop(Patch)
        local C={Title="Popup",Size=V(300,200),MinSize=V(240,140),MaxSize=V(500,400),Position=V(20,20),Resizable=true,Animations=false}
        for K,Value in pairs(Patch or {}) do C[K]=Value end
        local P=L:Popup(C)
        local G=P:_getGui()
        Wait(function() return G and G.AbsoluteSize.X>0 and G.AbsoluteSize.Y>0 end)
        task.wait()
        return P,G.Panel
    end
    local function Notify(Owner,Title)
        return (Owner or L):Notify({Title=Title or "Notice",Duration=0})
    end
    local function Host(O) return O.Root:FindFirstAncestorWhichIsA("ScreenGui") end
    local function BeginP(P,Kind) return P:_beginGesture(Kind or "Drag",V(100,100),A) end
    local function EndP(P) return P:_endPointerGesture(A,false) end
    local function Bind(S,Callback) return S:CreateKeybind({Name="Action",Default=Key.F9,Callback=Callback}) end
    local function Dispatch(KeyCode) return K._dispatchKeyboard(KeyCode,false,false) end
    local function Idle()
        local State=M._getState()
        assert(not M.IsBusy() and State.Owner==nil and not State.HeartbeatConnected and not State.FocusConnected
            and not State.PointerStateConnected and not State.ScrollConnected,"Interaction connection leaked")
    end
    local function Empty()
        Idle()
        assert(L:GetWindowCount()==0 and L:GetKeybindCount()==0 and L:GetPopupCount()==0 and L:GetNotificationCount()==0)
        assert(Layout._getCount()==0 and not K._isRecording() and not Dialog._hasMountedModal())
        for _,G in PlayerGui:GetChildren() do
            assert(G.Name~="AstralFlowUI" and G.Name~="AstralFlowPopup" and G.Name~="AstralFlowDialog"
                and G.Name~="AstralFlowGlobalNotifications","Overlay GUI leaked: "..G.Name)
        end
    end
    local function RefitP(P,View)
        P._viewport=function() return View end; P:_refitViewport()
    end
    Test("Component identity and values survive repeated orientation and theme changes",function()
        local W,T,S,R=New(); local X=S:CreateToggle({Name="Flag",Default=true}); local Y=Slider(S)
        local I=S:CreateInput({Name="Text",Default="saved"}); local D=S:CreateDropdown({Name="Choice",Options={"A","B"},Default="B"})
        local C=S:CreateColorPicker({Name="Color",Default=Color3.fromRGB(51,153,238)})
        local P=S:CreateProgressBar({Name="Progress",Default=45,Animated=false}); local Kb=Bind(S)
        for _,View in {Phone,Landscape,Tablet,Desktop,Phone} do
            R(View); W:SetTheme(if W:GetTheme()=="Dark" then "Light" else "Dark")
            assert(W:GetActiveTab()==T and X:GetValue() and Y:GetValue()==25 and I:GetValue()=="saved" and D:GetValue()=="B")
            assert(C:GetHex()=="#3399EE" and P:GetValue()==45 and Kb:GetValue()==Key.F9)
        end
    end)
    Test("Hidden window recovers across phone tablet and desktop",function()
        local W,T,S,R,P=New(); local X=S:CreateToggle({Name="Flag",Default=true}); Tap(P)
        R(Phone); R(Landscape); R(Tablet); assert(not W:IsVisible() and X:GetValue())
        assert(Dispatch(Key.RightShift) and W:IsVisible()); R(Desktop)
        assert(W:GetSize()==V(680,440) and W.Root.Position==U(100,100)); Tap(P); Tap(P); assert(W:IsVisible()); Idle()
    end)
    Test("Minimized and maximized states remain coherent during rotation",function()
        local W,T,S,R=New(); R(Phone); W:Minimize(); W:_finishGeometry(); R(Landscape)
        assert(W.IsMinimized and not W.IsMaximized and W:GetSize()==V(680,54))
        W:Maximize(); W:_finishGeometry(); R(Phone); assert(W.IsMaximized and not W.IsMinimized and W:GetSize()==V(366,820))
        W:Restore(); W:_finishGeometry(); R(Desktop); assert(not W.IsMaximized and not W.IsMinimized and W:GetSize()==V(680,440))
    end)
    Test("Removing active slider releases touch ownership",function()
        local W,T,S,R=New(); R(Phone); local X=Slider(S); assert(X:_beginSliderDrag(A,true,SX(X,.4)))
        assert(S:RemoveComponent(X) and X:IsDestroyed() and T.Page.ScrollingEnabled); Idle()
        local Y=Slider(S); assert(Y:_beginSliderDrag(B,false,SX(Y,.8)) and Y:_endSliderDrag(B,true))
    end)
    Test("Removing section cancels color gesture and restores page",function()
        local W,T,S,R=New(); R(Phone); local C=Color(S); assert(C:_beginColorDrag("SV",A,true,CP(C,.5,.5)))
        assert(T:RemoveSection(S) and C:IsDestroyed() and T.Page.ScrollingEnabled); Idle()
        local Q=T:CreateSection({Name="Recreated"}); local X=Slider(Q); assert(X:_beginSliderDrag(B,true,SX(X,.3)) and X:_endSliderDrag(B,false))
    end)
    Test("Removing tab releases focused input and preserves alternate tab",function()
        local W,T,S,R=New(); R(Phone); local Q=W:CreateTab({Name="Other"}); local I=S:CreateInput({Name="Text",Default="old"}); local F=I.Root.Field.TextBox
        Draft(F,"draft"); assert(W:RemoveTab(T)); Wait(function() return UIS:GetFocusedTextBox()~=F end)
        assert(I:IsDestroyed() and W:GetTabCount()==1 and W:GetActiveTab()==Q); W:SelectTab(Q)
    end)
    Test("Clearing components removes recording and stale keybinds",function()
        local W,T,S=New(); local Calls=0; local X=Bind(S,function() Calls+=1 end); assert(X:StartRecording())
        S:ClearComponents(); assert(X:IsDestroyed() and not K._isRecording() and L:GetKeybindCount()==1)
        assert(not Dispatch(Key.F9) and Calls==0); local Y=Bind(S,function() Calls+=1 end); assert(Dispatch(Key.F9) and Calls==1 and not Y:IsDestroyed())
    end)
    Test("Clearing tabs cancels touch lease and allows new tab",function()
        local W,T,S,R=New(); R(Phone); local X=Slider(S); assert(X:_beginSliderDrag(A,true,SX(X,.4)))
        W:ClearTabs(); assert(X:IsDestroyed() and W:GetTabCount()==0); Idle()
        local Q=W:CreateTab({Name="Recreated"}); W:SelectTab(Q); local Y=Slider(Q:CreateSection({Name="Controls"}))
        assert(Y:_beginSliderDrag(B,true,SX(Y,.7)) and Y:_endSliderDrag(B,false))
    end)
    Test("Disabling pill during touch leaves no stale activation",function()
        local W,T,S,R,P=New(); R(Phone); local C=Center(P); assert(P:_beginGesture(A,true,C))
        assert(W:SetFloatingToggleEnabled(false) and P:IsDestroyed() and #P._connections==0 and Layout._getCount()==0); Idle()
        assert(not P:_endGesture(A,false,C) and W:IsVisible())
        assert(W:SetFloatingToggleEnabled(true)); local Q=W._floatingToggle; RefitP(Q,Phone); Tap(Q); assert(not W:IsVisible())
    end)
    Test("External pill root loss preserves window and saved position",function()
        local W,T,S,R,P=New(); R(Phone); assert(W:SetFloatingTogglePosition(V(30,50)))
        local C=Center(P); assert(P:_beginGesture(A,true,C)); P.Root:Destroy()
        Wait(function() return P:IsDestroyed() and not W:IsFloatingToggleEnabled() end); Idle()
        assert(W:IsVisible() and Layout._getCount()==0 and W:SetFloatingToggleEnabled(true))
        local Q=W._floatingToggle; RefitP(Q,Phone); assert(Q:_position()==V(30,50)); Tap(Q); assert(not W:IsVisible())
    end)
    Test("External window GUI loss preserves independent overlays",function()
        local W,T,S,R,P=New(); R(Phone); local X=Bind(S); local Pop1=Pop(); local N=Notify(W)
        W.Gui:Destroy(); Wait(function() return W.IsClosed and P:IsDestroyed() and X:IsDestroyed() end)
        assert(L:GetWindowCount()==0 and L:GetKeybindCount()==0 and Layout._getCount()==0)
        assert(Pop1:IsVisible() and not N:IsDestroyed()); assert(BeginP(Pop1) and EndP(Pop1)); Idle()
    end)
    Test("Closing owner destroys mounted dialog, keybind and pill",function()
        local W,T,S,R,P=New(); R(Phone); local X=Bind(S); local D=Modal(W)
        W:Close(); assert(W.IsClosed and P:IsDestroyed() and X:IsDestroyed() and D:IsDestroyed())
        assert(W._viewportConnection==nil and #W._connections==0 and #D._connections==0)
        task.wait(); Empty()
    end)
    Test("Closing one window releases its touch and preserves other window",function()
        local W,T,S,R=New({ToggleKey=Key.F8}); local Q,T2,S2=New({ToggleKey=Key.F10}); local X=Slider(S); local Y=Slider(S2)
        assert(X:_beginSliderDrag(A,true,SX(X,.4))); W:Close(); assert(W.IsClosed and X:IsDestroyed() and Q:IsVisible()); Idle()
        assert(Y:_beginSliderDrag(B,false,SX(Y,.8)) and Y:_endSliderDrag(B,true)); assert(Y:GetValue()==80)
        assert(Dispatch(Key.F10) and not Q:IsVisible() and not Dispatch(Key.F8))
    end)
    Test("External popup GUI loss releases touch and allows recreation",function()
        local W=New(); local P=Pop(); assert(BeginP(P)); P:_getGui():Destroy()
        Wait(function() return P:IsDestroyed() and L:GetPopupCount()==0 end); Idle()
        assert(W:IsVisible()); local Q=Pop(); assert(BeginP(Q) and EndP(Q)); assert(L:GetPopupCount()==1)
    end)
    Test("External notification host loss preserves window popup dialog",function()
        local W=New(); local P=Pop(); L:SetMaxVisibleNotifications(1); local X=Notify(W); local N=Notify(L); local D=Modal(W)
        Host(X):Destroy(); Wait(function() return X:IsDestroyed() and N:IsDestroyed() and L:GetNotificationCount()==0 end)
        assert(W:IsVisible() and P:IsVisible() and W:GetActiveDialog()==D)
        local Y=Notify(L); assert(not Y:IsDestroyed() and L:GetNotificationCount()==1); D:Destroy(); assert(BeginP(P) and EndP(P))
    end)
    Test("DestroyAll cancels active notification timer",function()
        local W=New(); local N=L:Notify({Title="Timed",Duration=10})
        Wait(function() return N:IsTimerRunning() end); L:DestroyAll()
        assert(N:IsDestroyed() and N._timerTask==nil and N._animationTask==nil and #N._connections==0)
        task.wait(); Empty()
    end)
    Test("DestroyAll retires queue without delayed resurrection",function()
        local W=New(); L:SetMaxVisibleNotifications(1); local X=Notify(W); local Y=Notify(L); local Z=Notify(W)
        assert(Y:IsQueued() and Z:IsQueued()); L:DestroyAll(); task.wait(.4)
        assert(X:IsDestroyed() and Y:IsDestroyed() and Z:IsDestroyed()); Empty()
        local N=Notify(L); assert(L:GetNotificationCount()==1 and not N:IsQueued())
    end)
    Test("Dialog replacement retires old overlay and restores new one",function()
        local W,T,S,R=New(); R(Phone); local D=Modal(W); local E=Modal(W,{Title="Replacement",Style="Confirm"})
        assert(D:IsDestroyed() and D:GetCloseReason()=="Replaced" and W:GetActiveDialog()==E and Dialog._hasMountedModal())
        R(Landscape); assert(W:GetActiveDialog()==E); E:Destroy(); assert(not Dialog._hasMountedModal())
    end)
    Test("External dialog root destruction unlocks pill and dropdown",function()
        local W,T,S,R,P=New(); R(Phone); local C=S:CreateDropdown({Name="Choice",Options={"A","B"},Default="A"}); local D=Modal(W)
        assert(not C:Open()); D.Root:Destroy(); Wait(function() return D:IsDestroyed() and not Dialog._hasMountedModal() end)
        assert(C:Open() and C:GetValue()=="A"); C:Close(); Tap(P); assert(not W:IsVisible())
    end)
    Test("Top modal owner closure preserves earlier modal lock",function()
        local W=New({ToggleKey=Key.F8}); local Q=New({ToggleKey=Key.F10}); local D=Modal(W); local E=Modal(Q)
        Q:Close(); assert(E:IsDestroyed() and W:GetActiveDialog()==D and Dialog._hasMountedModal())
        assert(not Dispatch(Key.F8)); D:Destroy(); assert(Dispatch(Key.F8) and not W:IsVisible()); Idle()
    end)
    Test("Keybind callback can close owner without stale dispatch",function()
        local W,T,S=New(); local Calls=0; local X=Bind(S,function() Calls+=1; W:Close() end)
        assert(Dispatch(Key.F9) and Calls==1 and W.IsClosed and X:IsDestroyed())
        assert(not Dispatch(Key.F9) and Calls==1); task.wait(); Empty()
    end)
    Test("Button callback can destroy all mixed overlays",function()
        local W,T,S=New(); local P=Pop(); local N=Notify(W); local Calls=0
        local X=S:CreateButton({Name="Destroy",Callback=function() Calls+=1; L:DestroyAll() end})
        assert(X:Fire() and Calls==1 and X:IsDestroyed() and P:IsDestroyed() and N:IsDestroyed())
        task.wait(); Empty()
    end)
    Test("Popup action can destroy its own popup with window intact",function()
        local W=New(); local P; local Calls=0
        P=Pop({Buttons={{Name="Close",CloseOnClick=false,Callback=function() Calls+=1; P:Destroy() end}}})
        assert(P:_activateAction(1,true) and Calls==1 and P:IsDestroyed() and L:GetPopupCount()==0 and W:IsVisible()); Idle()
    end)
    Test("Dialog submit callback can destroy entire library",function()
        local W=New(); local P=Pop(); local N=Notify(W); local Calls=0
        local D=Modal(W,{Title="Input",Style="Input",Default="saved",Callback=function(Value) assert(Value=="saved"); Calls+=1; L:DestroyAll() end})
        assert(D:Submit() and Calls==1 and D:IsDestroyed() and P:IsDestroyed() and N:IsDestroyed()); task.wait(); Empty()
    end)
    Test("Recreated binding activates once with no old pill or key",function()
        local W,T,S,R,P=New(); local OldCalls=0; Bind(S,function() OldCalls+=1 end); W:Close()
        assert(P:IsDestroyed() and not Dispatch(Key.F9)); local Q,T2,S2,R2,QP=New()
        local Calls=0; Bind(S2,function() Calls+=1 end); assert(Dispatch(Key.F9) and Calls==1 and OldCalls==0)
        assert(Layout._getCount()==1 and L:GetKeybindCount()==2); Tap(QP); assert(not Q:IsVisible())
    end)
    Test("Stale touch release cannot affect recreated mouse owner",function()
        local W,T,S=New(); local X=Slider(S); assert(X:_beginSliderDrag(A,true,SX(X,.4))); W:Close(); Idle()
        local Q,T2,S2=New(); local Y=Slider(S2); assert(Y:_beginSliderDrag(B,false,SX(Y,.8)))
        assert(not M._processPointerState(A,Enum.UserInputState.Cancel) and not Y:_endSliderDrag(A,false) and M.IsOwner(Y))
        assert(Y:_endSliderDrag(B,true)); Idle()
    end)
    Test("Independent windows keep keys and state during viewport changes",function()
        local W,T,S,R=New({ToggleKey=Key.F8}); local Q,T2,S2,R2=New({ToggleKey=Key.F10})
        local X=S:CreateToggle({Name="A",Default=true}); local Y=S2:CreateToggle({Name="B",Default=false})
        R(Phone); R2(Tablet); assert(W._compact and not Q._compact and X:GetValue() and not Y:GetValue())
        assert(Dispatch(Key.F8) and not W:IsVisible() and Q:IsVisible()); R(Landscape); R2(Desktop)
        assert(Dispatch(Key.F8) and W:IsVisible() and W:GetActiveTab()==T and Q:GetActiveTab()==T2 and Layout._getCount()==2)
    end)
    Test("Repeated modal popup notification recreation leaves no GUI hosts",function()
        for _=1,3 do
            local W,T,S,R,Pill=New(); R(Phone); local P=Pop(); local N=Notify(W); local D=Modal(W)
            L:DestroyAll(); assert(W.IsClosed and P:IsDestroyed() and N:IsDestroyed() and D:IsDestroyed() and Pill:IsDestroyed())
            task.wait(); Empty()
        end
    end)
    Test("Progress animation stops on owner close through orientation changes",function()
        local W,T,S,R=New(); local P=S:CreateProgressBar({Name="Loading",Indeterminate=true})
        Wait(function() return P:_isIndeterminateAnimating() end); R(Phone); R(Landscape); assert(P:IsIndeterminate())
        W:Close(); assert(P:IsDestroyed() and not P:_isIndeterminateAnimating() and not P:_isProgressAnimating()); task.wait(); Empty()
    end)
    Test("Integrated phone overlay session returns to clean desktop",function()
        local W,T,S,R,Pill=New(); R(Phone); local X=Slider(S); local C=S:CreateDropdown({Name="Choice",Options={"A","B"},Default="A"}); local P=Pop(); local N=Notify(W)
        assert(X:_beginSliderDrag(A,true,SX(X,.7))); local D=Modal(W); assert(not X:_isSliderDragging() and T.Page.ScrollingEnabled and not C:Open())
        R(Landscape); assert(W:GetActiveDialog()==D and P:IsVisible() and not N:IsDestroyed()); D:Destroy()
        assert(C:Open() and C:SetValue("B")); C:Close(); Tap(Pill); assert(not W:IsVisible()); R(Desktop); assert(Dispatch(Key.RightShift) and C:GetValue()=="B" and X:GetValue()==70)
        assert(BeginP(P) and EndP(P)); L:DestroyAll(); task.wait(); Empty()
    end)
end
