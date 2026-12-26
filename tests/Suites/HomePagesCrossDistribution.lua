-- Stage 12.5.7 | Portable Home Pages regression (Modular and Standalone).
-- No Modular requires. Every renderer, manager and result sink is obtained
-- from the library selected by Context.Library.
return function(Context)
    local L=Context.Library
    local Policy=L:GetKeybindConflictPolicy()
    local function Clear()
        L:DestroyAll(); L:SetKeybindConflictPolicy("Allow"); task.wait()
        assert(L:GetWindowCount()==0 and L:GetKeybindCount()==0 and L:GetPopupCount()==0 and L:GetNotificationCount()==0)
    end
    Context:Defer(function()
        local Ok,Err=xpcall(Clear,debug.traceback)
        L:SetKeybindConflictPolicy(Policy)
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
    local function Wait(F,Label)
        local End=os.clock()+6
        repeat task.wait(); if F() then return end until os.clock()>=End
        error(Label or "Portable Home pages timed out",2)
    end
    local function Child(F,Height)
        local C=Instance.new("Frame"); C.Name="CustomContent"; C.Size=UDim2.new(1,0,0,Height or 1000)
        C.BackgroundColor3=Color3.fromRGB(40,100,180); C.Parent=F; return C
    end
    local function Pages(Build)
        return {
            {Name="Changelog",Icon="scroll-text",Entries={
                {Title="v1.2",Tag="Latest",Date="Aug 31",Changes={"Added Home pages","Updated navigation"}},
                {Title="v1.1",Date="Aug 30",Content="Plain release notes"},
            }},
            {Name="Info",Icon="info",Content=string.rep("Information paragraph with wrapping.\n\n",60)},
            {Name="Custom",Icon="wrench",Build=Build or function(F) Child(F) end},
        }
    end
    local function Home(Build,Stats)
        return {Name="Home",Desc="Session",Icon="layout-dashboard",Anonymous=true,Stats=Stats or {},Pages=Pages(Build)}
    end
    local function New(H,Options)
        local C={Title="Home pages distribution",Home=if H==nil then Home() else H,Theme="Dark",
            FloatingToggle=false,Responsive=false,Size=Vector2.new(720,440),MinSize=Vector2.new(200,150),ToggleKey=Enum.KeyCode.F6}
        for K,V in pairs(Options or {}) do C[K]=V end
        local W=L:CreateWindow(C); local Ctrl=W._homeTab
        return W,Ctrl and Ctrl._pageManager,Ctrl and Ctrl._dashboard,Ctrl and Ctrl._providers
    end
    local function Selected(M,I,Visible)
        assert(M:GetActiveIndex()==I and M._navigation._active==I and M._navigation.Root.Visible==Visible)
        for J,E in M:GetPages() do
            assert(E.Scroll.Visible==(Visible and I==J),"Wrong page visibility")
            assert(M._navigation._items[J].Indicator.Visible==(J==I),"Wrong page indicator")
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
    local function Gone(M,Pages,Nav)
        assert(M:IsDestroyed() and #M:GetPages()==0 and M:GetActiveIndex()==nil and #M._connections==0)
        assert(Nav:IsDestroyed() and Nav.Root.Parent==nil)
        for _,E in Pages do
            assert(E.Scroll.Parent==nil)
            local R=E.Changelog or E.Information or E.Custom
            if R then
                assert(R:IsDestroyed() and R.Root.Parent==nil)
                if E.Custom then assert(R.Host.Parent==nil and R._thread==nil) else assert(R._connection==nil) end
            end
        end
    end
    Test("01 | Disabled and legacy Home retain previous layout",function()
        local A,M,D=New(false); assert(not A:HasHomeTab() and M==nil and D==nil)
        local W,N,E=New({Anonymous=true,Stats={},Pages={}})
        assert(W:HasHomeTab() and N==nil and E.Root.Parent==W:GetHomeTab().Page)
        assert(W:GetHomeTab().Page.Size==UDim2.fromScale(1,1))
    end)
    Test("02 | All configured page types mount in selected distribution",function()
        local W,M,D=New(); local P=M:GetPages()
        assert(#P==4 and P[1].Kind=="Overview" and P[2].Changelog and P[3].Information and P[4].Custom)
        assert(W:GetTabCount()==1 and D.Root.Parent==P[1].Scroll and P[4].Custom:GetState()=="Pending")
        Selected(M,1,true)
    end)
    Test("03 | Page declarations retain order and names",function()
        local _,M=New()
        for I,Name in {"Overview","Changelog","Info","Custom"} do
            assert(M:GetPage(I).Name==Name and M._navigation._items[I].Label.Text==Name)
        end
    end)
    Test("04 | Home page config snapshots preserve Build identity and detach arrays",function()
        local Build=function() end; local H=Home(Build); local W,M=New(H)
        H.Pages[1].Entries[1].Title="Changed"; local C=W:GetHomeConfig()
        assert(C.Pages[1].Entries[1].Title=="v1.2" and C.Pages[3].Build==Build)
        C.Pages[1].Entries[1].Changes[1]="Changed"; assert(M:GetPage(2).Changelog._cards[1].Bullets[1].Label.Text=="Added Home pages")
    end)
    Test("05 | Malformed page configuration is atomic",function()
        local Count=L:GetWindowCount()
        assert(not pcall(function() New({Pages={{Name="Invalid",Entries={},Content="Conflict"}}}) end))
        assert(L:GetWindowCount()==Count)
    end)
    Test("06 | Changelog preserves order, tags, dates and bullets",function()
        local _,M=New(); local R=M:GetPage(2).Changelog; local A,B=R._cards[1],R._cards[2]
        assert(A.Title.Text=="v1.2" and A.Tag.Text=="Latest" and A.Date.Text=="Aug 31")
        assert(#A.Bullets==2 and A.Bullets[2].Label.Text=="Updated navigation")
        assert(B.Title.Text=="v1.1" and B.Body.Text=="Plain release notes" and #B.Bullets==0)
    end)
    Test("07 | Empty changelog and information have meaningful empty states",function()
        local _,M=New({Anonymous=true,Stats={},Pages={{Name="Notes",Entries={}},{Name="Blank",Content=""}}})
        assert(M:GetPage(2).Changelog._empty.Text=="No changelog entries yet.")
        assert(M:GetPage(3).Information._empty and M:GetPage(3).Information._body.Text=="No information provided.")
    end)
    Test("08 | Information preserves paragraphs and markup literally",function()
        local Value="One\n\n<b>Two</b>"
        local _,M=New({Anonymous=true,Stats={},Pages={{Name="Info",Content=Value}}})
        local R=M:GetPage(2).Information
        assert(R._body.Text==Value and not R._body.RichText and R._body.TextWrapped)
    end)
    Test("09 | Navigation activation updates all selected surfaces",function()
        local _,M=New()
        for _,I in {2,3,4,1} do assert(M._navigation:_activate(I)); Selected(M,I,true) end
    end)
    Test("10 | Invalid indices leave navigation unchanged",function()
        local _,M=New(); M:Select(2)
        for _,I in {0,-1,5,0/0,math.huge,1.5,"Info",false} do
            assert(not M:Select(I) and not M._navigation:_activate(I))
        end
        Selected(M,2,true)
    end)
    Test("11 | Main tabs do not collide with internal page names",function()
        local W,M=New(); local T=W:CreateTab({Name="Info"})
        assert(W:GetTab("Info")==T and W:GetTabCount()==2)
        M:Select(3); W:SelectTab(T); Selected(M,3,false); W:SelectHomeTab(); Selected(M,3,true)
    end)
    Test("12 | Custom Build is deferred until first selection",function()
        local Calls=0; local _,M=New(Home(function() Calls+=1 end)); local R=M:GetPage(4).Custom
        task.wait(); assert(Calls==0 and R:GetState()=="Pending")
        assert(M:Select(4) and Calls==0); Wait(function() return R:GetState()=="Ready" end); assert(Calls==1)
    end)
    Test("13 | Build receives its dedicated host and preserves output",function()
        local Received; local Calls=0; local _,M=New(Home(function(F) Received=F; Calls+=1; Child(F) end))
        local R=Ready(M); local C=R.Host.CustomContent
        M:Select(1); M:Select(3); M:Select(4); task.wait()
        assert(Received==R.Host and C==R.Host.CustomContent and Calls==1)
    end)
    Test("14 | Yielding Build does not block page navigation",function()
        local Release=false
        local _,M=New(Home(function(F) while not Release do task.wait() end; Child(F) end))
        local R=M:GetPage(4).Custom; M:Select(4); Wait(function() return R:GetState()=="Building" end)
        M:Select(2); Selected(M,2,true); Release=true; Wait(function() return R:GetState()=="Ready" end); Selected(M,2,true)
    end)
    Test("15 | Failed Build is contained and does not retry",function()
        local Calls=0; local Partial
        local _,M=New(Home(function(F) Calls+=1; Partial=Child(F); error("Expected portable Build failure") end))
        local R=M:GetPage(4).Custom; M:Select(4); Wait(function() return R:GetState()=="Failed" end)
        assert(Partial.Parent==nil and R._status.Visible); M:Select(3); M:Select(4); task.wait(); assert(Calls==1)
    end)
    Test("16 | Custom and Information preserve separate scroll positions",function()
        local _,M=New(); local R=Ready(M); local C=M:GetPage(4).Scroll; local I=M:GetPage(3).Scroll
        Scroll(C,150); M:Select(3); Scroll(I,200); M:Select(4)
        Wait(function() return math.abs(C.CanvasPosition.Y-150)<2 end)
        M:Select(3); Wait(function() return math.abs(I.CanvasPosition.Y-200)<2 end); assert(R.Host.CustomContent)
    end)
    Test("17 | Hidden window rejects gestures and reopens on same page",function()
        local W,M=New(); M:Select(2); assert(W:Hide() and not M._navigation:_activate(3))
        assert(W:Show()); Selected(M,2,true)
    end)
    Test("18 | Minimize and restore retain custom page instances",function()
        local W,M=New(); local R=Ready(M); local F=R.Host.CustomContent
        W:Minimize(); W:_finishGeometry(); assert(W.IsMinimized and not M._navigation:_activate(2))
        W:Restore(); W:_finishGeometry(); Selected(M,4,true); assert(R.Host.CustomContent==F)
    end)
    Test("19 | Modal blocks navigation and dismissal restores it",function()
        local W,M=New(); local D=W:Dialog({Title="Modal"})
        Wait(function() return D:IsVisible() end)
        assert(not M._navigation:_activate(4) and M:GetPage(4).Custom:GetState()=="Pending")
        D:Destroy(); Wait(function() return not W:HasActiveDialog() end)
        assert(M._navigation:_activate(4)); Wait(function() return M:GetPage(4).Custom:GetState()=="Ready" end)
    end)
    Test("20 | Peer modal also blocks navigation",function()
        local _,M=New(); local W=New(); local D=W:Dialog({Title="Peer"})
        Wait(function() return D:IsVisible() end); assert(not M._navigation:_activate(3))
        D:Destroy(); Wait(function() return not W:HasActiveDialog() end); assert(M._navigation:_activate(3))
    end)
    Test("21 | Popup and notifications coexist with Home selection",function()
        local W,M=New(); local P=L:Popup({Title="Independent",Animations=false}); local N=W:Notify({Title="Notice",Duration=0})
        assert(M._navigation:_activate(3)); Selected(M,3,true); W:Close()
        assert(P:IsVisible() and not N:IsDestroyed())
    end)
    Test("22 | Theme and accent reach renderer chrome but not caller GUI",function()
        local W,M=New(); local R=Ready(M); local F=R.Host.CustomContent; local Color=F.BackgroundColor3
        W:SetTheme("Light"); W:SetAccent(Color3.fromRGB(30,160,200)); local P=W:GetPalette()
        local C=M:GetPage(2).Changelog._cards[1]
        assert(C.Root.BackgroundColor3==P.Input and C.Tag.TextColor3==P.Accent)
        assert(M:GetPage(3).Information._body.TextColor3==P.Text and F.BackgroundColor3==Color)
        assert(M:GetPage(4).Scroll.ScrollBarImageColor3==P.Accent and M._navigation._items[4].Indicator.BackgroundColor3==P.Accent)
    end)
    Test("23 | Compact and desktop transitions update all mounted pages",function()
        local W,M=New(nil,{Responsive=true}); local V=Vector2.new(1200,900)
        W._viewport=function() return V end; W._lastViewport=V
        W.Root.Position=UDim2.fromOffset(100,100); W.Root.Size=UDim2.fromOffset(720,440); W:_rememberNormal()
        local R=Ready(M); Wait(function() return W.Root.AbsoluteSize.X==720 and not W._compact end)
        W:SetSize(Vector2.new(390,440)); Wait(function() return W._compact and M._navigation:GetInset()==56 end)
        assert(R.Host:GetAttribute("AstralFlowCompact")==true and M:GetPage(3).Information._compact)
        W:SetSize(Vector2.new(720,440)); Wait(function() return not W._compact and M._navigation:GetInset()==50 end)
        Selected(M,4,true); assert(not R.Host:GetAttribute("AstralFlowCompact"))
    end)
    Test("24 | Overview provider sink continues while another page is active",function()
        local W,M,D,Providers=New(Home(nil,{"Uptime"}))
        local Apply=Providers._entries.Uptime.Apply; local Ctx
        assert(Providers:Remove("Uptime")); assert(Providers:Register("Uptime",function(C) Ctx=C; C.Publish(10) end,Apply))
        Wait(function() return Ctx and Ctx.IsActive() end)
        local C=D:GetCard("Uptime"); assert(C:GetValue()=="00:00:10")
        Ready(M); assert(Ctx.Publish(3723)); assert(C:GetValue()=="01:02:03")
        W:Close(); assert(not Ctx.IsActive() and C:IsDestroyed())
    end)
    Test("25 | Overview components and values persist across page navigation",function()
        local W,M=New(); local S=W:GetHomeTab():CreateSection({Name="Overview tools"})
        local T=S:CreateToggle({Name="Enabled",Default=true}); local I=S:CreateInput({Name="Text",Default="saved"})
        Ready(M); M:Select(1); assert(T:GetValue()==true and I:GetValue()=="saved" and not T:IsDestroyed())
    end)
    Test("26 | Multiple windows keep independent managers and selection",function()
        local A,M=New(); local B,N=New(); local R=Ready(M); N:Select(3)
        local Pages,Nav=M:GetPages(),M._navigation; A:Close(); Gone(M,Pages,Nav)
        Selected(N,3,true); assert(R:IsDestroyed() and B:HasHomeTab())
    end)
    Test("27 | Removing Home disposes sibling surfaces and selects other tab",function()
        local W,M=New(); local Other=W:CreateTab({Name="Other"}); Ready(M)
        local Pages,Nav=M:GetPages(),M._navigation
        assert(W:RemoveTab(W:GetHomeTab()) and W:GetActiveTab()==Other and not W:HasHomeTab()); Gone(M,Pages,Nav)
    end)
    Test("28 | ClearTabs cancels a scheduled, unstarted Build",function()
        local Calls=0; local W,M=New(Home(function() Calls+=1 end)); local Pages,Nav=M:GetPages(),M._navigation
        M:Select(4); W:ClearTabs(); task.wait(); Gone(M,Pages,Nav); assert(Calls==0 and W:GetTabCount()==0)
    end)
    Test("29 | Closing a yielding Build cancels its managed continuation",function()
        local Release,Continued=false,false
        local W,M=New(Home(function(F) Child(F); while not Release do task.wait() end; Continued=true end))
        local Pages,Nav=M:GetPages(),M._navigation; local R=M:GetPage(4).Custom
        M:Select(4); Wait(function() return R:GetState()=="Building" end)
        W:Close(); Release=true; task.wait(); task.wait(); Gone(M,Pages,Nav); assert(not Continued)
    end)
    Test("30 | DestroyAll and recreate produce fresh page lifecycle",function()
        local Calls=0; local function Build(F) Calls+=1; Child(F) end
        local _,M=New(Home(Build)); local A=Ready(M); local Pages,Nav=M:GetPages(),M._navigation
        L:DestroyAll(); Gone(M,Pages,Nav)
        local _,N=New(Home(Build)); Selected(N,1,true); local B=Ready(N)
        assert(A~=B and Calls==2)
    end)
end
