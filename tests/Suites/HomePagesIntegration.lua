-- Stage 12.5.7 | Permanent Modular-only regression.
return function(Context)
    local Root=game:GetService("ReplicatedStorage"):WaitForChild("AstralFlow")
    local L=Context.Library
    local UIS=game:GetService("UserInputService")
    local Interaction=require(Root.Core.InteractionManager)
    local Keys=require(Root.Core.KeybindManager)
    local Dialog=require(Root.Overlays.Dialog)
    local Uptime=require(Root.Home.Providers.Uptime)
    local SavedPolicy=L:GetKeybindConflictPolicy()
    local function Wait(F,Message)
        local End=os.clock()+6
        repeat task.wait(); if F() then return end until os.clock()>=End
        error(Message or "Home page integration timed out",2)
    end
    local function Clear()
        L:DestroyAll(); Interaction.CancelAll(); L:SetKeybindConflictPolicy("Allow"); task.wait()
        assert(L:GetWindowCount()==0 and L:GetKeybindCount()==0 and L:GetPopupCount()==0 and L:GetNotificationCount()==0)
        assert(not Keys._isRecording() and not Interaction.IsBusy() and not Dialog._hasMountedModal())
        assert(Uptime.GetSubscriberCount()==0 and not Uptime.IsRunning())
    end
    Context:Defer(function()
        local Ok,Err=xpcall(Clear,debug.traceback)
        L:SetKeybindConflictPolicy(SavedPolicy)
        if not Ok then error(Err,0) end
    end)
    local function Test(Name,Run)
        Context:Test(Name,function()
            local Ok,Err=xpcall(function() Clear(); Run() end,debug.traceback)
            local Clean,CleanupErr=xpcall(Clear,debug.traceback)
            if not Ok then error(Err,0) end
            if not Clean then error(CleanupErr,0) end
        end)
    end
    local function Child(F,Height)
        local C=Instance.new("Frame"); C.Name="CustomContent"; C.Size=UDim2.new(1,0,0,Height or 100)
        C.BackgroundColor3=Color3.fromRGB(33,125,170); C.Parent=F; return C
    end
    local function Config(Build,Stats)
        local Entries={}
        for I=1,12 do Entries[I]={Title="Release "..I,Tag=if I==1 then "Latest" else nil,Changes={"Implemented Home pages."}} end
        return {Name="Home",Desc="Session",Icon="layout-dashboard",Anonymous=true,Stats=Stats or {},Pages={
            {Name="Changelog",Icon="scroll-text",Entries=Entries},
            {Name="Info",Icon="info",Content=string.rep("Information page, with enough text to scroll.\n\n",55)},
            {Name="Custom",Icon="wrench",Build=Build or function(F) Child(F,1000) end},
        }}
    end
    local function New(Home,Extra)
        local C={Title="Home page integration",Home=Home or Config(),Theme="Dark",FloatingToggle=false,
            Responsive=false,Size=Vector2.new(720,440),MinSize=Vector2.new(200,150),ToggleKey=Enum.KeyCode.F6}
        for K,V in pairs(Extra or {}) do C[K]=V end
        local W=L:CreateWindow(C); local H=W._homeTab
        return W,H and H._pageManager,H and H._dashboard
    end
    local function Selection(M,I,Visible)
        assert(M:GetActiveIndex()==I and M._navigation._active==I and M._navigation.Root.Visible==Visible)
        for J,E in M:GetPages() do
            assert(E.Scroll.Visible==(Visible and I==J),"Page visibility "..J)
            assert(M._navigation._items[J].Indicator.Visible==(J==I),"Indicator "..J)
        end
    end
    local function Ready(M)
        assert(M:Select(4)); local R=M:GetPage(4).Custom
        Wait(function() return R:GetState()=="Ready" end); return R
    end
    local function Scroll(Page,Y)
        Wait(function() return Page.AbsoluteCanvasSize.Y-Page.AbsoluteWindowSize.Y>=Y end)
        Page.CanvasPosition=Vector2.new(0,Y)
        Wait(function() return math.abs(Page.CanvasPosition.Y-Y)<2 end)
    end
    local function Position(Page,Y)
        Wait(function() return math.abs(Page.CanvasPosition.Y-Y)<2 end)
    end
    local function Section(W)
        return W:GetHomeTab():CreateSection({Name="Overview controls"})
    end
    local function Gone(M,Pages,Nav)
        assert(M:IsDestroyed() and M:GetActiveIndex()==nil and #M:GetPages()==0 and #M._connections==0 and M._navigation==nil)
        assert(Nav:IsDestroyed() and Nav.Root.Parent==nil and #Nav._connections==0)
        for _,E in Pages do
            assert(E.Scroll.Parent==nil)
            local R=E.Changelog or E.Information or E.Custom
            if R then
                assert(R:IsDestroyed() and R.Root.Parent==nil)
                if E.Custom then assert(R.Host.Parent==nil and R._thread==nil) else assert(R._connection==nil) end
            end
        end
    end
    Test("01 | Complete Home configuration preserves all four page kinds",function()
        local W,M,D=New(); local P=M:GetPages()
        assert(#P==4 and P[1].Kind=="Overview" and P[2].Changelog and P[3].Information and P[4].Custom)
        assert(W:GetTabCount()==1 and D.Root.Parent==P[1].Scroll and P[4].Custom:GetState()=="Pending")
        for _,E in P do assert(E.Placeholder==nil) end; Selection(M,1,true)
    end)
    Test("02 | Legacy Home with no pages creates no extra surfaces",function()
        local W,M,D=New({Anonymous=true,Stats={}}); local H=W:GetHomeTab()
        assert(M==nil and D.Root.Parent==H.Page and H.Page.Size==UDim2.fromScale(1,1))
        assert(H.Page.Parent:FindFirstChild("HomePageNavigation")==nil)
    end)
    Test("03 | Main tabs and Home internal pages stay separate",function()
        local W,M=New(); local T=W:CreateTab({Name="Custom"})
        assert(W:GetTabCount()==2 and W:GetTab("Custom")==T)
        Ready(M); assert(W:GetActiveTab()==W:GetHomeTab()); W:SelectTab(T); Selection(M,4,false)
        W:SelectHomeTab(); Selection(M,4,true)
    end)
    Test("04 | Navigation gestures select exactly one page",function()
        local _,M=New()
        for _,I in {2,3,4,1,3} do assert(M._navigation:_activate(I)); Selection(M,I,true) end
    end)
    Test("05 | Invalid navigation indices never alter the selected page",function()
        local _,M=New(); M:Select(3); local N=M._navigation
        for _,Bad in {0,-1,9,0.5,math.huge,0/0,"Info",false,{}} do
            assert(not N:_activate(Bad) and N:GetButton(Bad)==nil); N:SetSelected(Bad); assert(not M:Select(Bad))
        end
        assert(not N:_activate(nil) and N:GetButton(nil)==nil); Selection(M,3,true)
    end)
    Test("06 | Changelog and Information preserve independent scroll positions",function()
        local _,M=New(); local A=M:GetPage(2).Scroll; local B=M:GetPage(3).Scroll
        M:Select(2); Scroll(A,180); M:Select(3); Scroll(B,240); M:Select(2); Position(A,180); M:Select(3); Position(B,240)
    end)
    Test("07 | Custom scroll and state persist across navigation",function()
        local Calls=0; local _,M=New(Config(function(F) Calls+=1; Child(F,1200) end))
        local R=Ready(M); local F=R.Host.CustomContent; local E=M:GetPage(4); Scroll(E.Scroll,220)
        M:Select(1); M:Select(2); M:Select(3); M:Select(4); Position(E.Scroll,220)
        assert(R.Host.CustomContent==F and Calls==1)
    end)
    Test("08 | Overview components remain registered and retain values",function()
        local W,M=New(); local S=Section(W)
        local T=S:CreateToggle({Name="Toggle",Default=true})
        local D=S:CreateDropdown({Name="Choice",Options={"A","B"},Default="A"})
        D:SetValue("B"); M:Select(2); Ready(M); M:Select(1)
        assert(T:GetValue()==true and D:GetValue()=="B" and not T:IsDestroyed() and S.Root.Parent==W:GetHomeTab().Page)
    end)
    Test("09 | Keybind recording cancels when leaving Overview",function()
        local W,M=New(); local K=Section(W):CreateKeybind({Name="Bind",Default=Enum.KeyCode.F9})
        assert(K:StartRecording()); M:Select(2); Wait(function() return not K:IsRecording() end)
        assert(not Keys._isRecording() and K:GetValue()==Enum.KeyCode.F9)
        M:Select(1); assert(K:StartRecording()); K:CancelRecording()
    end)
    Test("10 | Color picker closes when its Overview page is hidden",function()
        local W,M=New(); local C=Section(W):CreateColorPicker({Name="Color"})
        assert(C:Open()); M:Select(3); Wait(function() return not C:IsOpen() end)
        M:Select(1); assert(C:Open()); C:Close()
    end)
    Test("11 | Leaving a page releases a focused input",function()
        local W,M=New(); local I=Section(W):CreateInput({Name="Input",Default="saved"})
        assert(I:Focus()); Wait(function() return I:IsFocused() end)
        M:Select(2); Wait(function() return not I:IsFocused() end)
        assert(not I:Focus()); M:Select(1); assert(I:Focus()); I:ReleaseFocus()
    end)
    Test("12 | Custom native TextBox releases focus on page change",function()
        local Box
        local _,M=New(Config(function(F)
            Box=Instance.new("TextBox"); Box.Size=UDim2.new(1,0,0,40); Box.Parent=F
        end))
        Ready(M); Box:CaptureFocus(); Wait(function() return UIS:GetFocusedTextBox()==Box end)
        M:Select(3); Wait(function() return UIS:GetFocusedTextBox()~=Box end)
    end)
    Test("13 | Outgoing page cancels owned pointer lease and restores scroll",function()
        local _,M=New(); local R=Ready(M); local E=M:GetPage(4); local Owner={Root=R.Host.CustomContent}; local Calls=0
        assert(Interaction.Claim(Owner,{},true,function() Calls+=1 end,function() return true end))
        assert(Interaction.LockScrolling(Owner,Owner.Root) and not E.Scroll.ScrollingEnabled)
        M:Select(2); assert(Calls==1 and not Interaction.IsBusy() and E.Scroll.ScrollingEnabled)
    end)
    Test("14 | Page switch does not cancel an unrelated window lease",function()
        local _,M=New(); local W,N=New(); local R=Ready(N); local Owner={Root=R.Host.CustomContent}
        assert(Interaction.Claim(Owner,{},false,function() end,function() return true end))
        M:Select(2); assert(Interaction.IsOwner(Owner)); Interaction.Release(Owner); W:Close()
    end)
    Test("15 | Reentrant gesture cancellation keeps newest selection and indicator",function()
        local _,M=New(); local R=Ready(M); local Owner={Root=R.Host.CustomContent}
        assert(Interaction.Claim(Owner,{},false,function() M:Select(3) end,function() return true end))
        assert(not M:Select(2)); Selection(M,3,true); assert(not Interaction.IsBusy())
    end)
    Test("16 | Gesture cancellation may close owner without stale activation",function()
        local W,M=New(); local R=Ready(M); local P,N=M:GetPages(),M._navigation
        assert(Interaction.Claim({Root=R.Host.CustomContent},{},false,function() W:Close() end,function() return true end))
        assert(not M:Select(2)); Gone(M,P,N); assert(not Interaction.IsBusy())
    end)
    Test("17 | Live Uptime provider continues while custom page is visible",function()
        local W,M,D=New(Config(nil,{"Uptime"})); local C=D:GetCard("Uptime")
        Wait(function() return C:GetValue()~=nil and Uptime.GetSubscriberCount()==1 end)
        Ready(M); local Before=C:GetValue(); Wait(function() return C:GetValue()~=Before end)
        assert(D:GetCard("Uptime")==C and Uptime.GetSubscriberCount()==1)
    end)
    Test("18 | Page creation respects Anonymous and retained RegionMode",function()
        local Home=Config(nil,{"Region"}); Home.RegionMode="Player"
        local W,M,D=New(Home); local C=W:GetHomeConfig()
        assert(C.Anonymous and C.RegionMode=="Player" and D:GetCard("Region"))
        assert(W._homeTab._providers._entries.Identity==nil and C.Pages[1].Entries[1].Title=="Release 1")
    end)
    Test("19 | Window hide/show retains pages and mounted content",function()
        local W,M=New(); local R=Ready(M); local F=R.Host.CustomContent
        assert(W:Hide() and not M._navigation:_activate(2)); assert(W:Show()); Selection(M,4,true)
        assert(R.Host.CustomContent==F)
    end)
    Test("20 | Toggle key preserves active Home page",function()
        local W,M=New(); M:Select(3)
        assert(W:_dispatchToggleKey(Enum.KeyCode.F6,false,false) and not W:IsVisible())
        assert(W:_dispatchToggleKey(Enum.KeyCode.F6,false,false) and W:IsVisible()); Selection(M,3,true)
    end)
    Test("21 | Minimize maximize restore preserve Home selection",function()
        local W,M=New(); local R=Ready(M); local F=R.Host.CustomContent
        W:Minimize(); W:_finishGeometry(); assert(W.IsMinimized and not M._navigation:_activate(1))
        W:Maximize(); W:_finishGeometry(); assert(W.IsMaximized); Selection(M,4,true)
        W:Restore(); W:_finishGeometry(); assert(not W.IsMaximized and not W.IsMinimized)
        Selection(M,4,true); assert(R.Host.CustomContent==F)
    end)
    Test("22 | Floating toggle hides and restores the same Home page",function()
        local W,M=New(nil,{FloatingToggle=true}); M:Select(2); local P=W._floatingToggle
        local function Tap()
            local C=P:_position()+Vector2.new(P.Root.Size.X.Offset,P.Root.Size.Y.Offset)/2
            local Token={}; assert(P:_beginGesture(Token,true,C) and P:_endGesture(Token,false,C))
        end
        Tap(); assert(not W:IsVisible()); Tap(); assert(W:IsVisible()); Selection(M,2,true)
    end)
    Test("23 | Modal in owner window blocks gestures until dismissed",function()
        local W,M=New(); local D=W:Dialog({Title="Modal"})
        Wait(function() return Dialog._hasMountedModal() end); assert(not M._navigation:_activate(4))
        Selection(M,1,true); assert(M:GetPage(4).Custom:GetState()=="Pending")
        D:Destroy(); Wait(function() return not Dialog._hasMountedModal() end); assert(M._navigation:_activate(4))
    end)
    Test("24 | Modal in peer window blocks Home navigation globally",function()
        local _,M=New(); local Q=New(); local D=Q:Dialog({Title="Peer modal"})
        Wait(function() return Dialog._hasMountedModal() end); assert(not M._navigation:_activate(3))
        D:Destroy(); Wait(function() return not Dialog._hasMountedModal() end); assert(M._navigation:_activate(3))
    end)
    Test("25 | Global notifications coexist with Home navigation",function()
        local W,M=New(); local N=W:Notify({Title="Notice",Duration=0}); local Q=L:Notify({Title="Second",Duration=0})
        M:Select(2); M:Select(3); assert(not N:IsDestroyed() and not Q:IsDestroyed() and L:GetNotificationCount()==2)
        W:Close(); assert(not N:IsDestroyed() and not Q:IsDestroyed())
    end)
    Test("26 | Independent popup survives Home window close",function()
        local W,M=New(); local P=L:Popup({Title="Independent",Animations=false})
        assert(M._navigation:_activate(2)); W:Close(); assert(not P:IsDestroyed() and P:IsVisible())
    end)
    Test("27 | Global theme and accent propagate to all page chrome",function()
        local W,M=New(); local R=Ready(M); local F=R.Host.CustomContent; local Color=F.BackgroundColor3
        W:SetTheme("Light"); W:SetAccent(Color3.fromRGB(30,160,200)); local P=W:GetPalette()
        local C=M:GetPage(2).Changelog._cards[1]
        assert(C.Root.BackgroundColor3==P.Input and C.Tag.TextColor3==P.Accent)
        assert(M:GetPage(3).Information._body.TextColor3==P.Text and F.BackgroundColor3==Color)
        for I=2,4 do assert(M:GetPage(I).Scroll.ScrollBarImageColor3==P.Accent) end
    end)
    Test("28 | Responsive transition updates every page without recreation",function()
        local W,M=New(nil,{Responsive=true}); local V=Vector2.new(1200,900)
        W._viewport=function() return V end; W._lastViewport=V
        W.Root.Position=UDim2.fromOffset(100,100); W.Root.Size=UDim2.fromOffset(720,440); W:_rememberNormal()
        local R=Ready(M); Wait(function() return W.Root.AbsoluteSize.X==720 and not W._compact end)
        W:SetSize(Vector2.new(390,440)); Wait(function() return W._compact and M._navigation:GetInset()==56 end)
        for _,E in M:GetPages() do assert(E.Scroll:GetAttribute("AstralFlowCompact")==true and E.Scroll.Position.Y.Offset==56) end
        assert(R.Host:GetAttribute("AstralFlowCompact")==true and M:GetPage(2).Changelog._compact and M:GetPage(3).Information._compact)
        W:SetSize(Vector2.new(720,440)); Wait(function() return not W._compact and M._navigation:GetInset()==50 end)
        Selection(M,4,true); assert(not R.Host:GetAttribute("AstralFlowCompact") and R==M:GetPage(4).Custom)
    end)
    Test("29 | Multiple windows select and dispose independently",function()
        local A,M=New(); local B,N=New(); local R=Ready(M); N:Select(3)
        local P,V=M:GetPages(),M._navigation; A:Close(); Gone(M,P,V)
        Selection(N,3,true); assert(B:HasHomeTab() and R:IsDestroyed())
    end)
    Test("30 | Removing Home selects remaining tab and disposes providers and pages",function()
        local W,M=New(Config(nil,{"Uptime"})); local Q=W:CreateTab({Name="Other"})
        Ready(M); Wait(function() return Uptime.GetSubscriberCount()==1 end)
        local P,N=M:GetPages(),M._navigation
        assert(W:RemoveTab(W:GetHomeTab()) and W:GetActiveTab()==Q and not W:HasHomeTab())
        Gone(M,P,N); assert(Uptime.GetSubscriberCount()==0)
    end)
    Test("31 | Direct Home destruction releases all sibling surfaces",function()
        local W,M=New(); Ready(M); local P,N=M:GetPages(),M._navigation
        W:GetHomeTab():Destroy(); Gone(M,P,N); assert(not W:HasHomeTab())
    end)
    Test("32 | ClearTabs cancels pending Build before deferred execution",function()
        local Calls=0; local W,M=New(Config(function() Calls+=1 end)); local P,N=M:GetPages(),M._navigation
        M:Select(4); W:ClearTabs(); task.wait(); Gone(M,P,N); assert(Calls==0 and W:GetTabCount()==0)
    end)
    Test("33 | External GUI destruction cleans Home and in-flight Build",function()
        local Continued=false; local Release=false
        local W,M=New(Config(function(F) Child(F); while not Release do task.wait() end; Continued=true end))
        local P,N=M:GetPages(),M._navigation; local R=M:GetPage(4).Custom
        M:Select(4); Wait(function() return R:GetState()=="Building" end)
        W.Gui:Destroy(); Wait(function() return W.IsClosed and M:IsDestroyed() end)
        Release=true; task.wait(); Gone(M,P,N); assert(not Continued)
    end)
    Test("34 | DestroyAll releases page managers, provider and overlay resources",function()
        local W,M=New(Config(nil,{"Uptime"})); local Q,N=New(); Ready(M); Ready(N)
        local P,A=M:GetPages(),M._navigation; local R,B=N:GetPages(),N._navigation
        L:Popup({Title="Popup",Animations=false}); L:Notify({Title="Notice",Duration=0}); W:Dialog({Title="Modal"})
        L:DestroyAll(); Gone(M,P,A); Gone(N,R,B)
        assert(L:GetWindowCount()==0 and L:GetPopupCount()==0 and L:GetNotificationCount()==0 and Uptime.GetSubscriberCount()==0)
    end)
    Test("35 | Recreated Home uses fresh state with no stale callback or selection",function()
        local Calls=0; local function Build(F) Calls+=1; Child(F) end
        local W,M=New(Config(Build)); local R=Ready(M); W:Close()
        local Q,N=New(Config(Build)); Selection(N,1,true); local S=Ready(N)
        assert(R~=S and R:IsDestroyed() and Calls==2 and Q:HasHomeTab())
    end)
end
