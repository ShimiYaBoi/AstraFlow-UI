-- Stage 12.4.7 | Permanent Modular-only regression.
return function(Context)
    local Root=game:GetService("ReplicatedStorage"):WaitForChild("AstralFlow")
    local L=Context.Library
    local P=Root.Home.Providers
    local FPS, Ping, Region=require(P.FPS),require(P.Ping),require(P.Region)
    local Clock, Players, Uptime=require(P.Time),require(P.Players),require(P.Uptime)
    local Shared=require(P.SharedSampler)
    local Native={FPS=FPS,Ping=Ping,Time=Clock,Players=Players,Uptime=Uptime}
    local Keys={"FPS","Ping","Executor","Game","Region","Time","Players","Uptime"}
    local Image="rbxassetid://12345" -- deterministic test payload only
    local Base=1704067200 -- deterministic UTC timestamp
    local Policy=L:GetKeybindConflictPolicy()
    local Sources={}
    local function Wait(F,Label)
        local Deadline=os.clock()+6
        repeat task.wait(); if F() then return end until os.clock()>=Deadline
        error(Label or "Session dashboard integration timed out",2)
    end
    local function NativeCounts(N,PlayerRegion,ServerRegion)
        for Key,Module in Native do
            assert(Module.GetSubscriberCount()==N,Key.." subscriber count")
            assert(Module.IsRunning()==(N>0),Key.." running state")
        end
        assert(Region.GetSubscriberCount("Player")==PlayerRegion and Region.GetSubscriberCount("Server")==ServerRegion)
        assert(Region.IsRunning("Player")== (PlayerRegion>0) and Region.IsRunning("Server")== (ServerRegion>0))
    end
    local function Clear()
        L:DestroyAll()
        for _,S in Sources do S:Destroy() end
        table.clear(Sources)
        L:SetKeybindConflictPolicy("Allow"); task.wait()
        assert(L:GetWindowCount()==0 and L:GetKeybindCount()==0)
        NativeCounts(0,0,0)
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
        local Config={Title="Session integration",Home=Home,Theme="Dark",
            FloatingToggle=false,Responsive=false,Size=Vector2.new(720,440),MinSize=Vector2.new(200,150)}
        for K,V in pairs(Extra or {}) do Config[K]=V end
        local W=L:CreateWindow(Config); local H=W._homeTab
        return W,H and H._providers,H and H._dashboard
    end
    local function Source(Value)
        local T={Starts=0,Stops=0}
        local S=Shared.new(function(C)
            T.Context=C; T.Starts+=1
            C.Defer(function() T.Stops+=1 end)
            C.Publish(Value)
        end)
        table.insert(Sources,S)
        T.Source=S
        return T
    end
    local function Fixture()
        local Values={FPS=60,Ping=32,Executor={Name="Mock runtime",Version="1.2"},
            Game={Name="Mock game",PlaceId=123},Region={Kind="Player",Code="IL"},
            Time=Base,Players={Count=12,Capacity=20},Uptime=3723,Identity=Image}
        local X={}
        for Key,Value in Values do X[Key]=Source(Value) end
        return X
    end
    local function Attach(M,X)
        for Key,T in X do
            local Entry=M._entries[Key]
            if Entry then
                local Apply=Entry.Apply
                assert(M:Remove(Key))
                assert(M:Register(Key,function(C)
                    local Release=T.Source:Subscribe(function(Value) C.Publish(Value) end)
                    C.Defer(Release)
                end,Apply))
            end
        end
    end
    local function Mock(Home,Extra,X)
        local W,M,D=New(Home or {Anonymous=true,TimeFormat="!%H:%M"},Extra)
        X=X or Fixture(); Attach(M,X)
        Wait(function()
            for Key,T in X do
                if M:GetState(Key)~=nil and (not T.Context or not T.Context.IsActive() or M:GetState(Key)~="Active") then return false end
            end
            return true
        end)
        return W,M,D,X
    end
    local function Emit(X,Key,Value)
        assert(X[Key].Context.Publish(Value))
    end
    local function Check(W,D,Key,Value,Tone,Detail,Title)
        local C=assert(D:GetCard(Key)); local Palette=W:GetPalette()
        Tone=Tone or "Default"
        assert(C:GetValue()==Value,Key.." unexpected value: "..tostring(C:GetValue()))
        assert(C:GetTone()==Tone and C:GetDetail()==Detail,Key.." tone or detail mismatch")
        if Title then assert(C:GetTitle()==Title,Key.." title mismatch") end
        assert(C.Root.Value.Text==(Value or "Unavailable"))
        assert(C.Root.Value.TextColor3==(if Value==nil then Palette.Muted elseif Tone=="Default" then Palette.Text else Palette[Tone]))
        return C
    end
    local function Defaults(W,D)
        Check(W,D,"FPS","60 FPS","Success"); Check(W,D,"Ping","32 ms","Success")
        Check(W,D,"Executor","Mock runtime",nil,"Version: 1.2")
        Check(W,D,"Game","Mock game",nil,"Place ID: 123")
        Check(W,D,"Region","Israel",nil,"Country code: IL","Player Region")
        Check(W,D,"Time","00:00"); Check(W,D,"Players","12 / 20"); Check(W,D,"Uptime","01:02:03")
    end
    local function Ordered(D,Order)
        local Cards=D:GetCards()
        assert(#Cards==#Order)
        for I,Key in Order do assert(Cards[I]==D:GetCard(Key)) end
    end
    local function Sub(X,Key,N)
        assert(X[Key].Source:GetSubscriberCount()==N,Key.." mock count")
        assert(X[Key].Source:IsRunning()==(N>0),Key.." mock running state")
    end
    local function All(X,N,Identity)
        for _,Key in Keys do Sub(X,Key,N) end
        Sub(X,"Identity",Identity or 0)
    end
    local function Layout(D)
        Wait(function() return D.Root.AbsoluteSize.X>0 and not D._queued and not D._layingOut end)
    end
    local function Snapshot(D)
        local S={Size=D.Root.Size,Canvas=D._page.CanvasPosition,Cards={}}
        for _,Key in Keys do
            local C=D:GetCard(Key)
            if C then S.Cards[Key]={Card=C,Size=C.Root.Size,Position=C.Root.Position} end
        end
        return S
    end
    local function Stable(D,S)
        assert(D.Root.Size==S.Size and D._page.CanvasPosition==S.Canvas and not D._queued)
        for Key,V in S.Cards do
            local C=D:GetCard(Key)
            assert(C==V.Card and C.Root.Size==V.Size and C.Root.Position==V.Position,Key.." layout changed")
        end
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
    local function ActualReady(D)
        Wait(function()
            return D:GetCard("FPS"):GetValue()~=nil and D:GetCard("Time"):GetValue()~=nil
                and D:GetCard("Players"):GetValue()~=nil and D:GetCard("Uptime"):GetValue()~=nil
                and D:GetCard("Executor"):GetValue()=="Roblox Studio"
        end)
        local Count=#game:GetService("Players"):GetPlayers()
        assert(tonumber(string.match(D:GetCard("Players"):GetValue(),"^%d+"))==Count)
        assert(string.match(D:GetCard("Uptime"):GetValue(),"^%d+:%d%d:%d%d$"))
    end

    Test("01 | Disabled Home starts no providers",function()
        local W,M,D=New(false); task.wait()
        assert(not W:HasHomeTab() and M==nil and D==nil); NativeCounts(0,0,0)
    end)
    Test("02 | Empty anonymous Home has no providers or cards",function()
        local _,M,D=New({Anonymous=true,Stats={}}); task.wait()
        assert(M:GetProviderCount()==0 and #D:GetCards()==0); NativeCounts(0,0,0)
    end)
    Test("03 | Normal default Home registers eight stats and Identity",function()
        local W,M,D=New(true)
        Ordered(D,Keys); assert(M:GetProviderCount()==9 and W:GetHomeConfig().RegionMode=="Player")
        for _,Key in Keys do assert(M:GetState(Key)~=nil) end
        assert(M:GetState("Identity")~=nil)
    end)
    Test("04 | Anonymous default has all eight live stats without Identity",function()
        local W,M,D=New({Anonymous=true})
        ActualReady(D); Ordered(D,Keys); NativeCounts(1,1,0)
        assert(M:GetProviderCount()==8 and M:GetActiveCount()==8 and M:GetState("Identity")==nil)
        assert(D._welcome.Root.Welcome.Text=="Hello, Anonymous" and D._welcome._headshot.Image=="")
        assert(D:GetCard("Region"):GetTitle()=="Player Region" and W:GetHomeConfig().Anonymous)
    end)
    Test("05 | Requested subset and order are exact",function()
        local _,M,D=New({Anonymous=true,Stats={"Uptime","Region","Players"}})
        Wait(function() return Uptime.GetSubscriberCount()==1 and Players.GetSubscriberCount()==1 and Region.GetSubscriberCount("Player")==1 end)
        Ordered(D,{"Uptime","Region","Players"}); assert(M:GetProviderCount()==3 and M:GetState("Time")==nil)
        assert(not Clock.IsRunning() and not FPS.IsRunning() and not Ping.IsRunning())
    end)
    Test("06 | Every actual sink routes its own deterministic result",function()
        local W,M,D,X=Mock(); Defaults(W,D); All(X,1)
        assert(M:GetActiveCount()==8); Ordered(D,Keys)
    end)
    Test("07 | TimeFormat independent of fixed uptime formatting",function()
        local W,_,D=Mock({Anonymous=true,Stats={"Time","Uptime"},TimeFormat="!%H:%M:%S"})
        Check(W,D,"Time","00:00:00"); Check(W,D,"Uptime","01:02:03")
    end)
    Test("08 | Explicit server region shows location detail",function()
        local X=Fixture(); local W,_,D=Mock({Anonymous=true,RegionMode="Server",Stats={"Region"}},nil,X)
        Emit(X,"Region",{Kind="Server",Code="LHR"})
        Check(W,D,"Region","London",nil,"United Kingdom (LHR)","Server Region")
    end)
    Test("09 | Auto region result changes title without changing card",function()
        local W,_,D,X=Mock({Anonymous=true,RegionMode="Auto",Stats={"Region"}})
        local C=Check(W,D,"Region","Israel",nil,"Country code: IL","Player Region")
        Emit(X,"Region",{Kind="Server",Code="FRA"})
        assert(Check(W,D,"Region","Frankfurt",nil,"Germany (FRA)","Server Region")==C)
        Emit(X,"Region",{Kind="Player",Code="IL"}); assert(Check(W,D,"Region","Israel",nil,"Country code: IL","Player Region")==C)
    end)
    Test("10 | Player count updates do not change other cards",function()
        local W,_,D,X=Mock()
        Emit(X,"Players",{Count=13,Capacity=20}); Check(W,D,"Players","13 / 20")
        Check(W,D,"Time","00:00"); Check(W,D,"Uptime","01:02:03"); Check(W,D,"Region","Israel",nil,"Country code: IL")
    end)
    Test("11 | Invalid region retains the title and peers",function()
        local W,_,D,X=Mock()
        Emit(X,"Region",{Kind="Player",Code="INVALID"}); Check(W,D,"Region",nil,nil,nil,"Player Region")
        Check(W,D,"Players","12 / 20"); Check(W,D,"Time","00:00"); Check(W,D,"Uptime","01:02:03")
    end)
    Test("12 | Missing session statistics recover independently",function()
        local W,_,D,X=Mock()
        for _,Key in {"Region","Players","Time","Uptime"} do Emit(X,Key,nil); Check(W,D,Key,nil) end
        Check(W,D,"FPS","60 FPS","Success"); Check(W,D,"Game","Mock game",nil,"Place ID: 123")
        Changed(X); Latest(W,D)
    end)
    Test("13 | Malformed session payloads never fabricate measurements",function()
        local W,_,D,X=Mock()
        Emit(X,"Time",0/0); Emit(X,"Uptime",-1); Emit(X,"Players",{Count=-1,Capacity=20}); Emit(X,"Region",{})
        for _,Key in {"Time","Uptime","Players","Region"} do Check(W,D,Key,nil) end
        Check(W,D,"Ping","32 ms","Success")
    end)
    Test("14 | Population zero and unknown capacity remain valid",function()
        local W,_,D,X=Mock()
        Emit(X,"Players",{Count=0,Capacity=20}); Check(W,D,"Players","0 / 20")
        Emit(X,"Players",{Count=0}); Check(W,D,"Players","0")
        Emit(X,"Players",{Count=12,Capacity=2}); Check(W,D,"Players","12")
    end)
    Test("15 | Clock rolls over but duration exceeds 24 hours",function()
        local W,_,D,X=Mock({Anonymous=true,TimeFormat="!%H:%M:%S"})
        Emit(X,"Time",Base+86399); Emit(X,"Uptime",86399)
        Check(W,D,"Time","23:59:59"); Check(W,D,"Uptime","23:59:59")
        Emit(X,"Time",Base+86400); Emit(X,"Uptime",86400)
        Check(W,D,"Time","00:00:00"); Check(W,D,"Uptime","24:00:00")
    end)
    Test("16 | Repeated live value updates preserve layout and scroll",function()
        local W,_,D,X=Mock(); Layout(D)
        local Before=Snapshot(D)
        for I=1,30 do
            Emit(X,"FPS",60+I); Emit(X,"Ping",32+I); Emit(X,"Time",Base+I*60)
            Emit(X,"Players",{Count=I,Capacity=40}); Emit(X,"Uptime",3723+I)
        end
        Stable(D,Before); Check(W,D,"Players","30 / 40")
    end)
    Test("17 | Region detail appears and disappears with one row reflow",function()
        local W,_,D,X=Mock(); Layout(D)
        local C=D:GetCard("Region"); local Height=D.Root.Size.Y.Offset
        Emit(X,"Region",nil)
        Wait(function() return not D._queued and D.Root.Size.Y.Offset<Height end)
        Emit(X,"Region",{Kind="Player",Code="IL"})
        Wait(function() return not D._queued and D.Root.Size.Y.Offset==Height end)
        assert(D:GetCard("Region")==C); Defaults(W,D)
    end)
    Test("18 | Long region names retain layout and subsequent rows",function()
        local W,_,D,X=Mock(); Layout(D); local Before=Snapshot(D)
        Emit(X,"Region",{Kind="Player",Code="GS"})
        Check(W,D,"Region","South Georgia & the South Sandwich Islands",nil,"Country code: GS","Player Region")
        Stable(D,Before)
    end)
    Test("19 | Theme/accent propagate to all existing stat cards",function()
        local W,_,D,X=Mock(); Changed(X)
        W:SetTheme("Light"); W:SetAccent(Color3.fromRGB(30,160,200)); Latest(W,D)
        for _,C in D:GetCards() do assert(C.Root.Icon.ImageColor3==W:GetPalette().Accent and C.Root.BackgroundColor3==W:GetPalette().Input) end
        W:SetTheme("Dark"); Latest(W,D)
    end)
    Test("20 | Responsive compact and desktop retain all sources and cards",function()
        local W,_,D,X=Mock(nil,{Responsive=true})
        local View=Vector2.new(1200,900)
        W._viewport=function() return View end; W._lastViewport=View
        W.Root.Position=UDim2.fromOffset(100,100); W.Root.Size=UDim2.fromOffset(720,440); W:_rememberNormal()
        Wait(function() return W.Root.AbsoluteSize.X==720 and D._columns==2 and not D._compact and not D._queued end)
        local Cards=D:GetCards()
        W:SetSize(Vector2.new(390,440))
        Wait(function() return W._compact and D._compact and D._columns==1 and not D._queued end)
        Changed(X); Latest(W,D)
        W:SetSize(Vector2.new(720,440))
        Wait(function() return not W._compact and not D._compact and D._columns==2 and not D._queued end)
        for I,C in D:GetCards() do assert(C==Cards[I]) end
        All(X,1); Latest(W,D)
    end)
    Test("21 | Hidden window keeps all sources subscribed",function()
        local W,_,D,X=Mock(); W:Hide(); Changed(X); W:Show(); Latest(W,D); All(X,1)
    end)
    Test("22 | Minimize maximize restore retain live values",function()
        local W,_,D,X=Mock(); W:Minimize(); Changed(X); W:Maximize(); W:Restore()
        Latest(W,D); All(X,1)
    end)
    Test("23 | Other tab does not pause dashboard providers",function()
        local W,_,D,X=Mock(); W:SelectTab(W:CreateTab({Name="Other"})); Changed(X)
        assert(W:SelectHomeTab()); Latest(W,D); All(X,1)
    end)
    Test("24 | Shared mock sources serve independent window cards",function()
        local A,_,D,X=Mock(); local B,_,E=Mock(nil,{Theme="Light"},X)
        Wait(function() for _,K in Keys do if X[K].Source:GetSubscriberCount()~=2 then return false end end return true end)
        Changed(X); Latest(A,D); Latest(B,E)
        for _,K in Keys do assert(D:GetCard(K)~=E:GetCard(K) and X[K].Starts==1) end
        All(X,2)
    end)
    Test("25 | Two native default dashboards share six live sources",function()
        local A,_,D=New({Anonymous=true}); local B,_,E=New({Anonymous=true})
        ActualReady(D); ActualReady(E); NativeCounts(2,2,0)
        A:Close(); NativeCounts(1,1,0); B:Close(); NativeCounts(0,0,0)
    end)
    Test("26 | Native region modes subscribe independently",function()
        local A=New({Anonymous=true,Stats={"Region"},RegionMode="Player"})
        local B=New({Anonymous=true,Stats={"Region"},RegionMode="Server"})
        Wait(function() return Region.GetSubscriberCount("Player")==1 and Region.GetSubscriberCount("Server")==1 end)
        NativeCounts(0,1,1)
        A:Close(); NativeCounts(0,0,1); B:Close(); NativeCounts(0,0,0)
    end)
    Test("27 | Removing Players releases only Players",function()
        local W,M,D,X=Mock(); assert(D:RemoveCard("Players"))
        Sub(X,"Players",0); assert(X.Players.Stops==1 and M:GetState("Players")==nil and M:GetProviderCount()==7)
        for _,K in Keys do if K~="Players" then Sub(X,K,1) end end
        Emit(X,"Uptime",3724); Check(W,D,"Uptime","01:02:04")
    end)
    Test("28 | Direct Uptime card destruction releases exactly once",function()
        local _,M,D,X=Mock(); local C=D:GetCard("Uptime"); C:Destroy(); C:Destroy()
        assert(X.Uptime.Stops==1 and not X.Uptime.Context.Publish(5) and M:GetState("Uptime")==nil and D:GetCard("Uptime")==nil)
        Sub(X,"Time",1)
    end)
    Test("29 | Clearing stats preserves normal identity and banner",function()
        local W,M,D,X=Mock({Anonymous=false,TimeFormat="!%H:%M"})
        Wait(function() return D._welcome._headshot.Image==Image end)
        D:ClearCards("Stats")
        Wait(function() return not D._grid.Visible end)
        assert(W:HasHomeTab() and M:GetProviderCount()==1 and M:GetState("Identity")=="Active")
        All(X,0,1); assert(D._welcome._headshot.Image==Image)
    end)
    Test("30 | Removing Home invalidates all old result targets",function()
        local W,M,D,X=Mock(); local Cards=D:GetCards()
        assert(W:RemoveTab(W:GetHomeTab()) and not W:HasHomeTab())
        assert(M:IsDestroyed() and D._destroyed); All(X,0)
        for _,K in Keys do assert(X[K].Stops==1 and not X[K].Context.Publish(1)) end
        for _,C in Cards do assert(C:IsDestroyed() and C.Root.Parent==nil) end
    end)
    Test("31 | Direct Home tab destruction disposes all providers",function()
        local W,M,D,X=Mock(); W:GetHomeTab():Destroy()
        assert(not W:HasHomeTab() and M:IsDestroyed() and D._destroyed); All(X,0)
    end)
    Test("32 | ClearTabs closes Home providers with other tabs",function()
        local W,M,D,X=Mock(); W:CreateTab({Name="Other"}); W:ClearTabs()
        assert(W:GetTabCount()==0 and not W:HasHomeTab() and M:IsDestroyed() and D._destroyed); All(X,0)
    end)
    Test("33 | Closing one window preserves remaining shared subscribers",function()
        local A,M,D,X=Mock(); local B,N,E=Mock(nil,nil,X)
        Wait(function() for _,K in Keys do if X[K].Source:GetSubscriberCount()~=2 then return false end end return true end)
        A:Close(); assert(M:IsDestroyed() and D._destroyed and not N:IsDestroyed())
        All(X,1); Changed(X); Latest(B,E)
        B:Close(); All(X,0)
    end)
    Test("34 | DestroyAll rejects stale results and native recreation works",function()
        local _,M,D,X=Mock(); L:DestroyAll()
        assert(M:IsDestroyed() and D._destroyed); All(X,0)
        for _,K in Keys do assert(not X[K].Context.Publish(10)) end
        local _,N,E=New({Anonymous=true}); ActualReady(E); NativeCounts(1,1,0); assert(N:GetProviderCount()==8)
    end)
    Test("35 | Manager stop/restart creates fresh source generations",function()
        local W,M,D,X=Mock(); local Old={}
        for _,K in Keys do Old[K]=X[K].Context end
        assert(M:Stop()); All(X,0); assert(M:Start())
        Wait(function() for _,K in Keys do if X[K].Starts~=2 then return false end end return true end)
        for _,K in Keys do assert(not Old[K].Publish(1) and X[K].Stops==1) end
        All(X,1); Defaults(W,D)
    end)
end
