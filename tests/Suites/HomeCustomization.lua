-- Stage 12.7.7 | Permanent Modular-only regression; 30 previously verified focused cases.
return function(Context)
    local Root=game:GetService("ReplicatedStorage"):WaitForChild("AstralFlow")
    local L=Context.Library
    local Config=require(Root.Home.Configuration)
    local Identity=require(Root.Home.Providers.Identity)
    local Time=require(Root.Home.Providers.Time)
    local Icons=require(Root.Utilities.Icons)
    local Policy=L:GetKeybindConflictPolicy()
    local function Wait(F)
        local Deadline=os.clock()+6
        repeat task.wait(); if F() then return end until os.clock()>=Deadline
        error("Home customization verification timed out",2)
    end
    local function Clear()
        L:DestroyAll(); L:SetKeybindConflictPolicy("Allow"); task.wait()
        local Deadline=os.clock()+6
        while (L:GetWindowCount()~=0 or L:GetKeybindCount()~=0) and os.clock()<Deadline do task.wait() end
        assert(L:GetWindowCount()==0 and L:GetKeybindCount()==0)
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
    local function New(Home,Extra)
        local C={Title="Home customization",Theme="Dark",Loading=false,FloatingToggle=false,
            Home=if Home==nil then {Anonymous=true,Stats={"FPS","Time"}} else Home}
        for K,V in pairs(Extra or {}) do C[K]=V end
        local W=L:CreateWindow(C); return W,W._homeTab
    end
    local function Reject(F) assert(not pcall(F),"Expected validation failure") end
    local function Notes(Entries) return {Anonymous=true,Stats={},Pages={{Name="Changelog",Entries=Entries}}} end
    local function Renderer(H) return H._pageManager:GetPage(2).Changelog end

    Test("01 | Default getters match resolved configuration",function()
        local W=New(); local C=W:GetHomeConfig()
        assert(W:GetHomeName()==C.Name and W:GetHomeDescription()==C.Desc and W:GetHomeIcon()==C.Icon)
        assert(W:GetHomeWelcome()==C.Welcome and W:GetHomeGreeting()==C.Greeting)
        assert(W:GetHomeSectionName()==C.SectionName and W:GetHomeTimeFormat()==C.TimeFormat)
    end)
    Test("02 | Configured getters match all supplied values",function()
        local W=New({Name="Dashboard",Desc="Profile",Icon="info",Welcome="Hi ",Greeting="Ready",
            SectionName="Stats",TimeFormat="%H",Anonymous=true,Stats={}})
        assert(W:GetHomeName()=="Dashboard" and W:GetHomeDescription()=="Profile" and W:GetHomeIcon()=="info")
        assert(W:GetHomeWelcome()=="Hi " and W:GetHomeGreeting()=="Ready" and W:GetHomeSectionName()=="Stats")
        assert(W:GetHomeTimeFormat()=="%H")
    end)
    Test("03 | Rename updates registry, labels and instance names",function()
        local W=New(); local T=W:GetHomeTab(); assert(W:SetHomeName("Dashboard"))
        assert(W:GetTab("Dashboard")==T and W:GetTab("Home")==nil and W:GetHomeName()=="Dashboard")
        assert(T.Name=="Dashboard" and T._label.Text=="Dashboard" and T.NavigationButton.Name=="DashboardTab" and T.Page.Name=="DashboardPage")
    end)
    Test("04 | Rename preserves tab selection and page identity",function()
        local W,H=New(); local T=W:GetHomeTab(); local P=T.Page; local D=H._dashboard.Root
        assert(W:SetHomeName("Session") and W:GetHomeTab()==T and W:GetActiveTab()==T)
        assert(T.Page==P and H._dashboard.Root==D and W:GetTabCount()==1)
    end)
    Test("05 | Duplicate and invalid names are atomic",function()
        local W=New(); local T=W:GetHomeTab(); W:CreateTab({Name="Other"})
        for _,V in {"Other","","  ",false,123} do Reject(function() W:SetHomeName(V) end) end
        assert(W:GetHomeName()=="Home" and W:GetTab("Home")==T and T._label.Text=="Home")
    end)
    Test("06 | Renamed Home can be selected and removed by name",function()
        local W=New(); local T=W:GetHomeTab(); W:CreateTab({Name="Other"}); W:SelectTab("Other")
        assert(W:SetHomeName("Session") and W:SelectHomeTab() and W:GetActiveTab()==T)
        assert(W:RemoveTab("Session") and not W:HasHomeTab() and W:GetHomeName()==nil)
    end)
    Test("07 | Description updates the existing label",function()
        local W=New(); local T=W:GetHomeTab(); local D=T._description
        assert(W:SetHomeDescription("Updated") and W:GetHomeDescription()=="Updated" and T._description==D and D.Text=="Updated")
    end)
    Test("08 | Empty description clears and later restores layout",function()
        local W=New(); local T=W:GetHomeTab(); local D=T._description
        assert(W:SetHomeDescription("") and T._description==nil and D.Parent==nil)
        assert(W:SetHomeDescription("Restored") and T._description.Text=="Restored" and W:GetHomeDescription()=="Restored")
    end)
    Test("09 | Lucide icon refresh preserves image object and theme",function()
        local W=New(); local T=W:GetHomeTab(); local I=T._icon
        assert(W:SetHomeIcon("info") and W:GetHomeIcon()=="info" and T.Icon=="info" and T._icon==I and I.Visible)
        local D=assert(Icons.Get("info")); assert(I.Image==D.Image and I.ImageRectOffset==D.ImageRectOffset and I.ImageRectSize==D.ImageRectSize)
        assert(I.ImageColor3==W:GetPalette().Accent)
    end)
    Test("10 | Custom assets, empty and unknown icons are supported",function()
        local W=New(); local I=W:GetHomeTab()._icon
        assert(W:SetHomeIcon("rbxassetid://12345") and I.Image=="rbxassetid://12345" and I.ImageRectSize==Vector2.zero)
        assert(W:SetHomeIcon("") and W:GetHomeIcon()=="" and not I.Visible and I.Image=="")
        assert(W:SetHomeIcon("not-a-real-astralflow-icon") and not I.Visible and I.Image=="")
        assert(W:SetHomeIcon("house") and I.Visible)
    end)
    Test("11 | Welcome prefix updates without disclosing anonymous identity",function()
        local W,H=New(); local B=H._dashboard._welcome
        assert(W:SetHomeWelcome("Welcome back, ") and W:GetHomeWelcome()=="Welcome back, ")
        assert(B._title.Text=="Welcome back, "..Identity.GetName(true) and B._headshot.Image=="")
    end)
    Test("12 | Greeting changes independently of welcome",function()
        local W,H=New(); local B=H._dashboard._welcome; local Title=B._title.Text
        assert(W:SetHomeGreeting("Ready to go") and B._greeting.Text=="Ready to go" and W:GetHomeGreeting()=="Ready to go")
        assert(B._title.Text==Title)
    end)
    Test("13 | Greeting clear and long text reflow at the same width",function()
        local W,H=New(); local B=H._dashboard._welcome; Wait(function() return B.Root.AbsoluteSize.X>0 end)
        assert(W:SetHomeGreeting("") and not B._greeting.Visible); local Height=B._height
        assert(W:SetHomeGreeting(string.rep("Multiple lines of text. ",40)))
        assert(B._greeting.Visible and B._height>Height and H._dashboard.Root.Size.Y.Offset>=B._height)
    end)
    Test("14 | Section name updates existing heading",function()
        local W,H=New(); local D=H._dashboard; local P=D._heading
        assert(W:SetHomeSectionName("System statistics") and W:GetHomeSectionName()=="System statistics")
        assert(D._heading==P and P.Text=="System statistics"); Reject(function() W:SetHomeSectionName(" ") end)
    end)
    Test("15 | Time format refreshes existing subscribed card",function()
        local W,H=New(); local C=H._dashboard:GetCard("Time")
        Wait(function() return C:GetValue()~=nil end)
        local Subscribers=Time.GetSubscriberCount()
        assert(W:SetHomeTimeFormat("Clock") and W:GetHomeTimeFormat()=="Clock" and C:GetValue()=="Clock")
        assert(H._dashboard:GetCard("Time")==C and Time.GetSubscriberCount()==Subscribers)
    end)
    Test("16 | Time format validation keeps last value",function()
        local W,H=New(); local C=H._dashboard:GetCard("Time")
        Wait(function() return C:GetValue()~=nil end); assert(W:SetHomeTimeFormat("Clock"))
        for _,V in {"","  ","!*t","*t",false,123} do Reject(function() W:SetHomeTimeFormat(V) end) end
        assert(W:GetHomeTimeFormat()=="Clock" and C:GetValue()=="Clock")
    end)
    Test("17 | Time format without a Time card never starts a provider",function()
        local W,H=New({Anonymous=true,Stats={}}); local Count=Time.GetSubscriberCount()
        assert(W:SetHomeTimeFormat("%H:%M:%S") and H._dashboard:GetCard("Time")==nil and Time.GetSubscriberCount()==Count)
    end)
    Test("18 | All string setters reject non-string without mutation",function()
        local W=New()
        for _,Name in {"Name","Description","Icon","Welcome","Greeting","SectionName","TimeFormat"} do
            local Before=W["GetHome"..Name](W)
            for _,V in {false,123,{}} do Reject(function() W["SetHome"..Name](W,V) end) end
            Reject(function() W["SetHome"..Name](W,nil) end)
            assert(W["GetHome"..Name](W)==Before)
        end
    end)
    Test("19 | Configuration snapshots track runtime changes and remain detached",function()
        local W=New(); local Old=W:GetHomeConfig()
        assert(W:SetHomeName("New") and W:SetHomeGreeting("Hi") and W:SetHomeTimeFormat("%H"))
        local C=W:GetHomeConfig(); assert(C.Name=="New" and C.Greeting=="Hi" and C.TimeFormat=="%H" and Old.Name=="Home")
        C.Name="External"; assert(W:GetHomeName()=="New")
    end)
    Test("20 | Windows remain independent",function()
        local A=New(); local B=New()
        assert(A:SetHomeName("New") and A:SetHomeWelcome("A ") and A:SetHomeIcon("info"))
        assert(B:GetHomeName()=="Home" and B:GetHomeWelcome()=="Hello, " and B:GetHomeIcon()=="house")
    end)
    Test("21 | Setters do not recreate pages, cards or provider manager",function()
        local W,H=New({Anonymous=true,Stats={"FPS","Time"},Pages={{Name="Notes",Entries={{Title="v1",Text="Notes"}}}}})
        local P,D,M,C=H._pageManager,H._dashboard,H._providers,H._dashboard:GetCard("FPS")
        assert(W:SetHomeName("New") and W:SetHomeDescription("Desc") and W:SetHomeIcon("info"))
        assert(W:SetHomeWelcome("Hi ") and W:SetHomeGreeting("New greeting") and W:SetHomeSectionName("Stats"))
        assert(H._pageManager==P and H._dashboard==D and H._providers==M and D:GetCard("FPS")==C)
        assert(Renderer(H)._cards[1].Body.Text=="Notes")
    end)
    Test("22 | Disabled, removed and destroyed Home are inert",function()
        local A=New(false); local B=New(); local C=New(); B:GetHomeTab():Destroy(); C:Close()
        for _,W in {A,B,C} do
            for _,Name in {"Name","Description","Icon","Welcome","Greeting","SectionName","TimeFormat"} do
                assert(W["GetHome"..Name](W)==nil and W["SetHome"..Name](W,"Valid")==false)
            end
        end
    end)
    Test("23 | Same value is idempotent",function()
        local W=New(); local T=W:GetHomeTab(); local D=T._description
        for _,Name in {"Name","Description","Icon","Welcome","Greeting","SectionName","TimeFormat"} do
            assert(W["SetHome"..Name](W,W["GetHome"..Name](W)))
        end
        assert(T==W:GetHomeTab() and D==T._description)
    end)
    Test("24 | Mixed new Text and List render as blocks and ordered bullets",function()
        local W,H=New(Notes({{Title="v2",Tag="Latest",List={"First","Second"}},{Title="v1",Date="Today",Text="Line 1\nLine 2"}}))
        local C=Renderer(H)._cards; assert(#C==2 and C[1].Tag.Text=="Latest" and #C[1].Bullets==2 and C[1].Body==nil)
        assert(C[1].Bullets[1].Label.Text=="First" and C[1].Bullets[2].Label.Text=="Second")
        assert(C[2].Body.Text=="Line 1\nLine 2" and C[2].Body.TextWrapped and #C[2].Bullets==0)
    end)
    Test("25 | Legacy Content and Changes render and retain snapshot spelling",function()
        local W,H=New(Notes({{Title="v2",Changes={"Old bullet"}},{Title="v1",Content="Old text"}}))
        local C=Renderer(H)._cards; local E=W:GetHomeConfig().Pages[1].Entries
        assert(C[1].Bullets[1].Label.Text=="Old bullet" and C[2].Body.Text=="Old text")
        assert(E[1].Changes[1]=="Old bullet" and E[1].List==nil and E[2].Content=="Old text")
    end)
    Test("26 | New List arrays are cloned in input and snapshots",function()
        local Data={{Title="v1",List={"First","Second"}}}; local W,H=New(Notes(Data))
        Data[1].List[1]="External"; local S=W:GetHomeConfig(); S.Pages[1].Entries[1].List[1]="Snapshot"
        assert(Renderer(H)._cards[1].Bullets[1].Label.Text=="First")
        assert(W:GetHomeConfig().Pages[1].Entries[1].List[1]=="First")
    end)
    Test("27 | All mixed entry content fields and absent content reject atomically",function()
        local Keys={"Text","List","Content","Changes"}; local Count=L:GetWindowCount()
        for I=1,#Keys do for J=I+1,#Keys do
            local E={Title="Invalid"}
            for _,K in {Keys[I],Keys[J]} do E[K]=if K=="Text" or K=="Content" then "text" else {"bullet"} end
            Reject(function() New(Notes({E})) end)
        end end
        Reject(function() New(Notes({{Title="Invalid"}})) end)
        assert(L:GetWindowCount()==Count)
    end)
    Test("28 | Invalid new text and list payloads reject",function()
        for _,V in {false,1,{},function() end} do Reject(function() New(Notes({{Title="Invalid",Text=V}})) end) end
        for _,V in {false,1,"text",{[2]="sparse"},{[1]="valid",Extra="mixed"},{false},{" "}} do
            Reject(function() New(Notes({{Title="Invalid",List=V}})) end)
        end
        assert(L:GetWindowCount()==0)
    end)
    Test("29 | Empty Text/List and unchanged Information Content",function()
        local W,H=New({Anonymous=true,Stats={},Pages={
            {Name="Notes",Entries={{Title="Empty list",List={}},{Title="Empty text",Text=""}}},
            {Name="Info",Content="Information page remains Content"},
        }})
        local C=Renderer(H)._cards; assert(#C==2 and #C[1].Bullets==0 and C[2].Body==nil)
        assert(W:GetHomeConfig().Pages[2].Content=="Information page remains Content")
        Reject(function() New({Pages={{Name="Invalid Info",Text="No"}}}) end)
    end)
    Test("30 | Frozen config and resolved snapshot round-trip",function()
        local E=table.freeze({Title="Release",List=table.freeze({"First"})})
        local C=table.freeze(Notes(table.freeze({E}))); local W=New(C)
        local Snapshot=W:GetHomeConfig(); local Resolved=Config.Resolve(Snapshot,nil)
        assert(Resolved.Pages[1].Entries[1].List[1]=="First" and E.List[1]=="First")
        assert(Resolved.Pages[1].Entries[1].List~=Snapshot.Pages[1].Entries[1].List)
    end)
end
