-- Stage 11.7 | Both distributions: no direct implementation-module imports.
-- A small portable parity suite based on the verified 11.6 integration behaviors.
return function(Context)
    local L=Context.Library
    local UIS=game:GetService("UserInputService")
    local V,U=Vector2.new,UDim2.fromOffset
    local Policy=L:GetKeybindConflictPolicy()
    local DefaultTheme=L:GetDefaultTheme()
    local Capacity=L:GetMaxVisibleNotifications()
    local function Clear()
        L:DestroyAll()
        L:SetKeybindConflictPolicy("Allow")
        L:SetDefaultTheme(DefaultTheme)
        L:SetMaxVisibleNotifications(Capacity)
        task.wait()
        assert(L:GetWindowCount()==0 and L:GetKeybindCount()==0 and L:GetPopupCount()==0 and L:GetNotificationCount()==0)
    end
    Context:Defer(function()
        local Ok,Problem=xpcall(Clear,debug.traceback)
        L:SetKeybindConflictPolicy(Policy)
        L:SetDefaultTheme(DefaultTheme)
        L:SetMaxVisibleNotifications(Capacity)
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
    local function Wait(F)
        local Deadline=os.clock()+3
        repeat task.wait() until F() or os.clock()>=Deadline
        assert(F(),"Cross-distribution integration timed out")
    end
    local function New(Patch)
        local Config={Title="Parity",Size=V(680,440),MinSize=V(430,300),MaxSize=V(900,700),FloatingToggle=true}
        for Name,Value in pairs(Patch or {}) do Config[Name]=Value end
        local W=L:CreateWindow(Config)
        local T=W:CreateTab({Name="Main"}); local S=T:CreateSection({Name="Controls"})
        W:SelectTab(T)
        return W,T,S
    end
    local function Fixture()
        local W,T,S=New()
        local View=V(1200,900)
        W._viewport=function() return View end
        W._lastViewport=View
        W.Root.Position=U(100,100); W.Root.Size=U(680,440); W:_rememberNormal()
        local P=W._floatingToggle
        P._viewport=function() return View end; P:_refitViewport()
        Wait(function() return W.Root.AbsoluteSize==V(680,440) and not W._compact end)
        return W,T,S,function(Next)
            View=Next; W:_onViewportChanged(); P:_refitViewport()
            Wait(function()
                local Size=W:GetSize()
                return W.Root.AbsoluteSize==Size and W._compact==(Size.X<560)
            end)
            task.wait()
        end
    end
    local function Drop(S)
        return S:CreateDropdown({Name="Choice",Options={"A","B"},Default="A"})
    end
    local function Modal(W)
        local D=W:Dialog({Title="Modal"})
        Wait(function() return D:IsVisible() end)
        return D
    end
    local function Notify(Owner)
        return (Owner or L):Notify({Title="Notice",Duration=0})
    end
    Test("Automatic pill follows touch capability, explicit override works",function()
        local W=L:CreateWindow({Title="Automatic"}); assert(W:IsFloatingToggleEnabled()==UIS.TouchEnabled)
        local Q=New({FloatingToggle=false}); assert(not Q:IsFloatingToggleEnabled())
        assert(Q:SetFloatingToggleEnabled(true) and Q:IsFloatingToggleEnabled())
    end)
    Test("Dropdown modal guard and recovery (11.6.5B)",function()
        local W,T,S=New(); local C=Drop(S); local I=S:CreateInput({Name="Text"})
        local D=Modal(W)
        assert(not I:Focus() and not C:Open() and not C:IsOpen())
        assert(not C:Toggle() and not C:IsOpen() and C:GetValue()=="A")
        D:Destroy(); assert(C:Open() and C:GetValue()=="A"); assert(C:Close())
    end)
    Test("Modal guard also blocks dropdown in another window",function()
        local W=New(); local Q,T,S=New({ToggleKey=Enum.KeyCode.F8}); local C=Drop(S)
        local D=Modal(W); assert(not C:Open() and not C:Toggle() and not C:IsOpen())
        D:Destroy(); assert(C:Open() and C:SetValue("B") and C:GetValue()=="B")
    end)
    Test("Responsive geometry and pill recover across orientation",function()
        local W,T,S,R=Fixture()
        R(V(390,844)); assert(W:GetSize()==V(390,440) and W._compact)
        R(V(844,390)); assert(W:GetSize()==V(680,390) and not W._compact)
        R(V(1200,900)); assert(W:GetSize()==V(680,440) and W.Root.Position==U(100,100))
        assert(W:GetFloatingTogglePosition()==V(1056,428))
    end)
    Test("Cross-component values survive orientation and theme change",function()
        local W,T,S,R=Fixture(); local X=S:CreateToggle({Name="Flag",Default=true})
        local I=S:CreateInput({Name="Text",Default="saved"}); local C=Drop(S); C:SetValue("B")
        local P=S:CreateProgressBar({Name="Progress",Default=45,Animated=false})
        R(V(390,844)); W:SetTheme("Light"); R(V(844,390)); R(V(768,1024))
        assert(W:GetActiveTab()==T and X:GetValue() and I:GetValue()=="saved" and C:GetValue()=="B" and P:GetValue()==45)
    end)
    Test("Independent popup and notice survive window visibility change",function()
        local W=New(); local P=L:Popup({Title="Popup",Animations=false}); local N=Notify(W)
        assert(W:Hide() and P:IsVisible() and not N:IsDestroyed())
        assert(W:Show() and W:IsVisible() and P:IsVisible() and L:GetNotificationCount()==1)
    end)
    Test("Modal blocks popup action and permits it after dismissal",function()
        local W=New(); local Calls=0
        local P=L:Popup({Title="Popup",Animations=false,Buttons={{Name="Apply",CloseOnClick=false,Callback=function() Calls+=1 end}}})
        local D=Modal(W)
        assert(not P:_activateAction(1,true) and not P:BringToFront() and Calls==0)
        D:Destroy(); assert(P:_activateAction(1,true) and Calls==1 and P:IsVisible())
    end)
    Test("Global and window notification queue advances under modal",function()
        local W=New(); L:SetMaxVisibleNotifications(1); local X=Notify(W); local D=Modal(W); local Y=Notify(L); local Z=Notify(W)
        assert(Y:IsQueued() and Z:IsQueued() and L:GetNotificationCount()==3)
        X:Destroy(); assert(not Y:IsQueued() and Z:IsQueued())
        Y:Destroy(); assert(not Z:IsQueued() and W:GetActiveDialog()==D)
    end)
    Test("Removing recording component clears registered binding",function()
        local W,T,S=New(); local C=S:CreateKeybind({Name="Action",Default=Enum.KeyCode.F9})
        assert(C:StartRecording() and L:GetKeybindCount()==2)
        S:ClearComponents(); assert(C:IsDestroyed() and L:GetKeybindCount()==1)
        local Q=S:CreateKeybind({Name="Action",Default=Enum.KeyCode.F9})
        assert(Q:StartRecording() and Q:CancelRecording() and L:GetKeybindCount()==2)
    end)
    Test("Mixed DestroyAll cleans and recreates both distributions",function()
        local W,T,S=New(); local P=L:Popup({Title="Popup",Animations=false}); local N=Notify(W); local D=Modal(W)
        local Pill=W._floatingToggle
        L:DestroyAll()
        assert(W.IsClosed and Pill:IsDestroyed() and D:IsDestroyed() and P:IsDestroyed() and N:IsDestroyed())
        assert(L:GetWindowCount()==0 and L:GetPopupCount()==0 and L:GetNotificationCount()==0 and L:GetKeybindCount()==0)
        local Q,T2,S2=New(); local C=Drop(S2); assert(Q:IsFloatingToggleEnabled() and C:Open())
    end)
end
