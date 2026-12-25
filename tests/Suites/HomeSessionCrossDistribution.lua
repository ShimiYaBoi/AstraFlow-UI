-- Stage 12.4.7 | Portable session dashboard regression (Modular and Standalone).
-- No imports of Modular source. All providers/sinks come from Context.Library.
return function(Context)
    local L=Context.Library
    local RS=game:GetService("ReplicatedStorage")
    local RegionAttribute,CapacityAttribute="AstralFlowServerRegion","AstralFlowMaxPlayers"
    local OriginalRegion,OriginalCapacity=RS:GetAttribute(RegionAttribute),RS:GetAttribute(CapacityAttribute)
    local Policy=L:GetKeybindConflictPolicy()
    local Keys={"FPS","Ping","Executor","Game","Region","Time","Players","Uptime"}
    local Base=1704067200
    local Image="rbxassetid://12345"
    local function Clear()
        L:DestroyAll()
        RS:SetAttribute(RegionAttribute,nil); RS:SetAttribute(CapacityAttribute,nil)
        L:SetKeybindConflictPolicy("Allow"); task.wait()
        assert(L:GetWindowCount()==0 and L:GetKeybindCount()==0)
    end
    Context:Defer(function()
        local Ok,Err=xpcall(Clear,debug.traceback)
        RS:SetAttribute(RegionAttribute,OriginalRegion); RS:SetAttribute(CapacityAttribute,OriginalCapacity)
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
        local Deadline=os.clock()+6
        repeat task.wait(); if F() then return end until os.clock()>=Deadline
        error(Label or "Portable session integration timed out",2)
    end
    local function New(Home,Extra)
        local Config={Title="Session distribution regression",Home=Home,Theme="Dark",
            FloatingToggle=false,Responsive=false,Size=Vector2.new(720,440),MinSize=Vector2.new(200,150)}
        for K,V in pairs(Extra or {}) do Config[K]=V end
        local W=L:CreateWindow(Config); local H=W._homeTab
        return W,H and H._providers,H and H._dashboard
    end
    local function Inject(M,Key,Initial)
        local Apply=assert(M._entries[Key],"Missing provider "..Key).Apply
        local S={Starts=0,Stops=0}
        assert(M:Remove(Key))
        assert(M:Register(Key,function(C)
            S.Context=C; S.Starts+=1
            C.Defer(function() S.Stops+=1 end)
            C.Publish(Initial)
        end,Apply))
        return S
    end
    local function Mock(Home,Extra)
        local W,M,D=New(Home or {Anonymous=true,TimeFormat="!%H:%M"},Extra)
        local Values={FPS=60,Ping=32,Executor={Name="Mock runtime",Version="1.2"},
            Game={Name="Mock game",PlaceId=123},Region={Kind="Player",Code="IL"},
            Time=Base,Players={Count=12,Capacity=20},Uptime=3723,Identity=Image}
        local X={}
        for Key,Value in Values do
            if M:GetState(Key)~=nil then X[Key]=Inject(M,Key,Value) end
        end
        Wait(function()
            for _,S in X do if not S.Context or not S.Context.IsActive() then return false end end
            return true
        end)
        return W,M,D,X
    end
    local function Emit(X,Key,Value)
        assert(X[Key].Context.Publish(Value),Key.." publication was rejected")
    end
    local function Check(W,D,Key,Value,Tone,Detail,Title)
        local C=assert(D:GetCard(Key)); local P=W:GetPalette(); Tone=Tone or "Default"
        assert(C:GetValue()==Value,Key.." unexpected value: "..tostring(C:GetValue()))
        assert(C:GetTone()==Tone and C:GetDetail()==Detail,Key.." tone/detail mismatch")
        if Title then assert(C:GetTitle()==Title) end
        assert(C.Root.Value.Text==(Value or "Unavailable"))
        assert(C.Root.Value.TextColor3==(if Value==nil then P.Muted elseif Tone=="Default" then P.Text else P[Tone]))
        return C
    end
    local function DefaultValues(W,D)
        Check(W,D,"FPS","60 FPS","Success"); Check(W,D,"Ping","32 ms","Success")
        Check(W,D,"Executor","Mock runtime",nil,"Version: 1.2")
        Check(W,D,"Game","Mock game",nil,"Place ID: 123")
        Check(W,D,"Region","Israel",nil,"Country code: IL","Player Region")
        Check(W,D,"Time","00:00"); Check(W,D,"Players","12 / 20"); Check(W,D,"Uptime","01:02:03")
    end
    local function Changed(X)
        Emit(X,"FPS",29); Emit(X,"Ping",120); Emit(X,"Region",{Kind="Player",Code="US"})
        Emit(X,"Time",Base+60); Emit(X,"Players",{Count=13,Capacity=20}); Emit(X,"Uptime",3724)
    end
    local function Latest(W,D)
        Check(W,D,"FPS","29 FPS","Error"); Check(W,D,"Ping","120 ms","Error")
        Check(W,D,"Region","United States",nil,"Country code: US","Player Region")
        Check(W,D,"Time","00:01"); Check(W,D,"Players","13 / 20"); Check(W,D,"Uptime","01:02:04")
    end
    local function Order(D,Expected)
        local Cards=D:GetCards(); assert(#Cards==#Expected)
        for I,Key in Expected do assert(Cards[I]==D:GetCard(Key)) end
    end
    local function Stopped(X)
        for Key,S in X do assert(S.Stops==1 and not S.Context.IsActive(),Key.." cleanup") end
    end
    local function Layout(D)
        Wait(function() return D.Root.AbsoluteSize.X>0 and not D._queued and not D._layingOut end)
    end
    local function ExpectedPopulation()
        local Service=game:GetService("Players")
        local Count=#Service:GetPlayers()
        local Max=RS:GetAttribute(CapacityAttribute)
        local function Valid(N)
            return type(N)=="number" and N>0 and N<=9007199254740991 and N%1==0
        end
        if not Valid(Max) then
            local Ok,Raw=pcall(function() return Service.MaxPlayers end)
            Max=if Ok then Raw else nil
        end
        return if Valid(Max) and Max>=Count then string.format("%.0f / %.0f",Count,Max) else tostring(Count)
    end
    local function NativePopulation(W,D)
        Wait(function() return D:GetCard("Players"):GetValue()==ExpectedPopulation() end)
        Check(W,D,"Players",ExpectedPopulation())
    end
    local function NativeReady(W,D)
        Wait(function() return D:GetCard("FPS"):GetValue()~=nil and D:GetCard("Time"):GetValue()~=nil
            and D:GetCard("Uptime"):GetValue()~=nil and D:GetCard("Executor"):GetValue()=="Roblox Studio" end)
        NativePopulation(W,D)
        local T=D:GetCard("Time"):GetValue()
        local Now=os.time(); local Match=false
        for Offset=-6,1 do if T==os.date("%H:%M",Now+Offset) then Match=true end end
        assert(Match,"Native local clock mismatch")
        local H,M,S=string.match(D:GetCard("Uptime"):GetValue(),"^(%d+):(%d%d):(%d%d)$")
        assert(H and M and S,"Native uptime format mismatch")
        local Seconds=tonumber(H)*3600+tonumber(M)*60+tonumber(S)
        assert(Seconds>=math.max(0,math.floor(time())-6) and Seconds<=math.floor(time())+1)
    end

    Test("01 | Disabled and empty Home do not register providers",function()
        local W,M,D=New(false); assert(not W:HasHomeTab() and M==nil and D==nil)
        local _,N,E=New({Anonymous=true,Stats={}}); assert(N:GetProviderCount()==0 and #E:GetCards()==0)
    end)
    Test("02 | Default order and nine non-anonymous providers",function()
        local W,M,D=New(true); Order(D,Keys)
        assert(M:GetProviderCount()==9 and M:GetState("Identity")~=nil and W:GetHomeConfig().RegionMode=="Player")
        for _,Key in Keys do assert(M:GetState(Key)~=nil) end
    end)
    Test("03 | Anonymous default retains all eight stats and no identity",function()
        local W,M,D=New({Anonymous=true}); NativeReady(W,D); Order(D,Keys)
        assert(M:GetProviderCount()==8 and M:GetActiveCount()==8 and M:GetState("Identity")==nil)
        assert(D._welcome.Root.Welcome.Text=="Hello, Anonymous" and D._welcome._headshot.Image=="")
        assert(D:GetCard("Region"):GetTitle()=="Player Region")
    end)
    Test("04 | Configured subset has only requested providers in order",function()
        local _,M,D=New({Anonymous=true,Stats={"Uptime","Region","Players"}})
        Order(D,{"Uptime","Region","Players"})
        assert(M:GetProviderCount()==3 and M:GetState("Time")==nil and M:GetState("FPS")==nil)
    end)
    Test("05 | All eight selected-distribution sinks accept independent results",function()
        local W,M,D=Mock(); DefaultValues(W,D); Order(D,Keys); assert(M:GetActiveCount()==8)
    end)
    Test("06 | TimeFormat changes only local clock",function()
        local W,_,D=Mock({Anonymous=true,Stats={"Time","Uptime"},TimeFormat="!%H:%M:%S"})
        Check(W,D,"Time","00:00:00"); Check(W,D,"Uptime","01:02:03")
    end)
    Test("07 | Server mode location and detail use server payload",function()
        local W,_,D,X=Mock({Anonymous=true,RegionMode="Server",Stats={"Region"}})
        Emit(X,"Region",{Kind="Server",Code="LHR"}); Check(W,D,"Region","London",nil,"United Kingdom (LHR)","Server Region")
    end)
    Test("08 | Auto mode changes label while retaining region card",function()
        local W,_,D,X=Mock({Anonymous=true,RegionMode="Auto",Stats={"Region"}})
        local C=Check(W,D,"Region","Israel",nil,"Country code: IL","Player Region")
        Emit(X,"Region",{Kind="Server",Code="FRA"})
        assert(Check(W,D,"Region","Frankfurt",nil,"Germany (FRA)","Server Region")==C)
        Emit(X,"Region",{Kind="Player",Code="US"})
        assert(Check(W,D,"Region","United States",nil,"Country code: US","Player Region")==C)
    end)
    Test("09 | Unknown and invalid region distinguish unavailable from unmapped",function()
        local W,_,D,X=Mock({Anonymous=true,RegionMode="Auto",Stats={"Region"}})
        Emit(X,"Region",{Kind="Server",Code="ZZZ"}); Check(W,D,"Region","Unmapped region",nil,"Code: ZZZ","Server Region")
        Emit(X,"Region",{Kind="Server",Code="invalid"}); Check(W,D,"Region",nil,nil,nil,"Server Region")
        Emit(X,"Region",{Kind="Player",Code="IL"}); Check(W,D,"Region","Israel",nil,"Country code: IL","Player Region")
    end)
    Test("10 | Anonymous player region retains country and no thumbnail",function()
        local W,M,D=Mock({Anonymous=true,Stats={"Region"}})
        Check(W,D,"Region","Israel",nil,"Country code: IL","Player Region")
        assert(M:GetState("Identity")==nil and D._welcome._headshot.Image=="")
    end)
    Test("11 | Native server metadata late arrival, change and removal",function()
        local W,_,D=New({Anonymous=true,RegionMode="Server",Stats={"Region"}})
        local C=D:GetCard("Region")
        RS:SetAttribute(RegionAttribute,"LHR")
        Wait(function() return C:GetValue()=="London" end)
        Check(W,D,"Region","London",nil,"United Kingdom (LHR)","Server Region")
        RS:SetAttribute(RegionAttribute,"FRA"); Wait(function() return C:GetValue()=="Frankfurt" end)
        RS:SetAttribute(RegionAttribute,nil); Wait(function() return C:GetValue()==nil and C:GetDetail()==nil end)
    end)
    Test("12 | Native Auto falls back, prefers server, then falls back again",function()
        local W,_,D=New({Anonymous=true,RegionMode="Auto",Stats={"Region"}})
        local C=D:GetCard("Region"); Wait(function() return C:GetTitle()=="Player Region" end)
        RS:SetAttribute(RegionAttribute,"LHR")
        Wait(function() return C:GetTitle()=="Server Region" and C:GetValue()=="London" end)
        Check(W,D,"Region","London",nil,"United Kingdom (LHR)","Server Region")
        RS:SetAttribute(RegionAttribute,nil); Wait(function() return C:GetTitle()=="Player Region" end)
        assert(C==D:GetCard("Region"))
    end)
    Test("13 | Native Player mode ignores server metadata",function()
        RS:SetAttribute(RegionAttribute,"LHR")
        local _,M,D=New({Anonymous=true,Stats={"Region"},RegionMode="Player"})
        Wait(function() return M:GetState("Region")=="Active" end); task.wait()
        local C=D:GetCard("Region"); assert(C:GetTitle()=="Player Region")
        RS:SetAttribute(RegionAttribute,"FRA"); task.wait(); assert(C:GetTitle()=="Player Region")
    end)
    Test("14 | Native capacity defaults to Players.MaxPlayers",function()
        local W,_,D=New({Anonymous=true,Stats={"Players"}}); NativePopulation(W,D)
    end)
    Test("15 | Native capacity override changes and restores engine fallback",function()
        local W,_,D=New({Anonymous=true,Stats={"Players"}}); NativePopulation(W,D)
        local Count=#game:GetService("Players"):GetPlayers()
        RS:SetAttribute(CapacityAttribute,Count+12); NativePopulation(W,D)
        RS:SetAttribute(CapacityAttribute,Count+20); NativePopulation(W,D)
        RS:SetAttribute(CapacityAttribute,"invalid"); NativePopulation(W,D)
        RS:SetAttribute(CapacityAttribute,nil); NativePopulation(W,D)
    end)
    Test("16 | Players handles zero, unknown, inconsistent and invalid count",function()
        local W,_,D,X=Mock({Anonymous=true,Stats={"Players"}})
        Emit(X,"Players",{Count=0,Capacity=20}); Check(W,D,"Players","0 / 20")
        Emit(X,"Players",{Count=12}); Check(W,D,"Players","12")
        Emit(X,"Players",{Count=12,Capacity=2}); Check(W,D,"Players","12")
        Emit(X,"Players",{Count=-1,Capacity=20}); Check(W,D,"Players",nil)
    end)
    Test("17 | Invalid clock clears and valid wall time recovers",function()
        local W,_,D,X=Mock({Anonymous=true,Stats={"Time"},TimeFormat="!%H:%M"})
        Emit(X,"Time",0/0); Check(W,D,"Time",nil)
        Emit(X,"Time",Base+3600); Check(W,D,"Time","01:00")
    end)
    Test("18 | Uptime floors fractions, handles invalid and exceeds 24 hours",function()
        local W,_,D,X=Mock({Anonymous=true,Stats={"Uptime"}})
        Emit(X,"Uptime",-1); Check(W,D,"Uptime",nil)
        Emit(X,"Uptime",0.9); Check(W,D,"Uptime","00:00:00")
        Emit(X,"Uptime",360062); Check(W,D,"Uptime","100:01:02")
    end)
    Test("19 | Midnight clock wraps while duration continues",function()
        local W,_,D,X=Mock({Anonymous=true,TimeFormat="!%H:%M:%S",Stats={"Time","Uptime"}})
        Emit(X,"Time",Base+86399); Emit(X,"Uptime",86399)
        Check(W,D,"Time","23:59:59"); Check(W,D,"Uptime","23:59:59")
        Emit(X,"Time",Base+86400); Emit(X,"Uptime",86400)
        Check(W,D,"Time","00:00:00"); Check(W,D,"Uptime","24:00:00")
    end)
    Test("20 | Unavailable session data keeps unrelated cards and recovers",function()
        local W,_,D,X=Mock()
        for _,K in {"Region","Time","Players","Uptime"} do Emit(X,K,nil); Check(W,D,K,nil) end
        Check(W,D,"FPS","60 FPS","Success"); Check(W,D,"Game","Mock game",nil,"Place ID: 123")
        Changed(X); Latest(W,D)
    end)
    Test("21 | Repeated live value-only updates never resize or reorder",function()
        local W,_,D,X=Mock(); Layout(D)
        local Size,Position=D.Root.Size,D._page.CanvasPosition; local Cards={}
        for _,Key in Keys do local C=D:GetCard(Key); Cards[Key]={C,C.Root.Size,C.Root.Position} end
        for I=1,30 do
            Emit(X,"FPS",60+I); Emit(X,"Ping",32+I); Emit(X,"Time",Base+I*60)
            Emit(X,"Players",{Count=I,Capacity=40}); Emit(X,"Uptime",3723+I)
        end
        assert(D.Root.Size==Size and D._page.CanvasPosition==Position and not D._queued)
        for Key,V in Cards do local C=D:GetCard(Key); assert(C==V[1] and C.Root.Size==V[2] and C.Root.Position==V[3]) end
        Check(W,D,"Players","30 / 40")
    end)
    Test("22 | Region detail reflows existing row when presence changes",function()
        local W,_,D,X=Mock(); Layout(D)
        local C=D:GetCard("Region"); local Height=D.Root.Size.Y.Offset
        Emit(X,"Region",nil); Wait(function() return not D._queued and D.Root.Size.Y.Offset<Height end)
        Emit(X,"Region",{Kind="Player",Code="GS"})
        Wait(function() return not D._queued and D.Root.Size.Y.Offset==Height end)
        assert(Check(W,D,"Region","South Georgia & the South Sandwich Islands",nil,"Country code: GS")==C)
    end)
    Test("23 | Theme/accent retain live values and semantic colors",function()
        local W,_,D,X=Mock(); Changed(X)
        W:SetTheme("Light"); W:SetAccent(Color3.fromRGB(30,160,200)); Latest(W,D)
        for _,C in D:GetCards() do assert(C.Root.Icon.ImageColor3==W:GetPalette().Accent and C.Root.BackgroundColor3==W:GetPalette().Input) end
        W:SetTheme("Dark"); Latest(W,D)
    end)
    Test("24 | Responsive compact and desktop keep all card identities",function()
        local W,_,D,X=Mock(nil,{Responsive=true})
        local View=Vector2.new(1200,900); W._viewport=function() return View end; W._lastViewport=View
        W.Root.Position=UDim2.fromOffset(100,100); W.Root.Size=UDim2.fromOffset(720,440); W:_rememberNormal()
        Wait(function() return W.Root.AbsoluteSize.X==720 and D._columns==2 and not D._compact and not D._queued end)
        local Cards=D:GetCards()
        W:SetSize(Vector2.new(390,440))
        Wait(function() return W._compact and D._compact and D._columns==1 and not D._queued end)
        Changed(X); Latest(W,D)
        W:SetSize(Vector2.new(720,440))
        Wait(function() return not W._compact and not D._compact and D._columns==2 and not D._queued end)
        for I,C in D:GetCards() do assert(C==Cards[I]) end
        Latest(W,D)
    end)
    Test("25 | Hide minimize and navigation do not invalidate contexts",function()
        local W,_,D,X=Mock(); W:Hide(); Changed(X); W:Show()
        W:Minimize(); W:Restore(); W:SelectTab(W:CreateTab({Name="Other"}))
        assert(W:SelectHomeTab()); Latest(W,D)
        for _,S in X do assert(S.Context.IsActive() and S.Stops==0) end
    end)
    Test("26 | Two native dashboards stay live after closing a peer",function()
        local A,M,D=New({Anonymous=true}); local B,N,E=New({Anonymous=true})
        NativeReady(A,D); NativeReady(B,E)
        assert(D:GetCard("Uptime")~=E:GetCard("Uptime"))
        A:Close(); assert(M:IsDestroyed() and not N:IsDestroyed() and N:GetActiveCount()==8)
        local Before=E:GetCard("Uptime"):GetValue()
        Wait(function() return E:GetCard("Uptime"):GetValue()~=Before end)
        NativePopulation(B,E)
    end)
    Test("27 | Remove and direct destroy release only selected providers",function()
        local W,M,D,X=Mock()
        assert(D:RemoveCard("Players")); D:GetCard("Uptime"):Destroy()
        for _,K in {"Players","Uptime"} do assert(X[K].Stops==1 and not X[K].Context.Publish(1) and M:GetState(K)==nil) end
        assert(M:GetProviderCount()==6); Emit(X,"Time",Base+60); Check(W,D,"Time","00:01")
    end)
    Test("28 | Clear stats retains normal identity",function()
        local W,M,D,X=Mock({Anonymous=false,TimeFormat="!%H:%M"})
        Wait(function() return D._welcome._headshot.Image==Image end)
        D:ClearCards("Stats"); Wait(function() return not D._grid.Visible end)
        for _,K in Keys do assert(X[K].Stops==1 and not X[K].Context.IsActive()) end
        assert(W:HasHomeTab() and M:GetProviderCount()==1 and X.Identity.Context.IsActive() and D._welcome._headshot.Image==Image)
    end)
    Test("29 | Remove Home and ClearTabs invalidate contexts",function()
        local W,M,D,X=Mock(); assert(W:RemoveTab(W:GetHomeTab()))
        assert(M:IsDestroyed() and D._destroyed and not W:HasHomeTab()); Stopped(X)
        local B,N,E,Y=Mock(); B:CreateTab({Name="Other"}); B:ClearTabs()
        assert(B:GetTabCount()==0 and N:IsDestroyed() and E._destroyed); Stopped(Y)
    end)
    Test("30 | DestroyAll rejects stale results and native recreate resumes",function()
        local _,M,D,X=Mock(); L:DestroyAll()
        assert(M:IsDestroyed() and D._destroyed); Stopped(X)
        for _,S in X do assert(not S.Context.Publish(1)) end
        local W,N,E=New({Anonymous=true}); NativeReady(W,E); assert(N:GetProviderCount()==8)
    end)
end
