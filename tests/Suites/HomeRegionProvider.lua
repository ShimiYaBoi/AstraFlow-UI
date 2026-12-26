-- Stage 12.4.7 | Permanent Modular-only regression.
return function(Context)
    local RS=game:GetService("ReplicatedStorage")
    local Root=RS:WaitForChild("AstralFlow")
    local L=Context.Library
    local Region=require(Root.Home.Providers.Region)
    local Manager=require(Root.Home.ProviderManager)
    local Attribute="AstralFlowServerRegion"
    local Original=RS:GetAttribute(Attribute)
    local Policy=L:GetKeybindConflictPolicy()
    local Sources,Managers={},{}
    local function Clear()
        L:DestroyAll()
        for _,M in Managers do M:Destroy() end
        for _,S in Sources do S:Destroy() end
        table.clear(Managers); table.clear(Sources)
        RS:SetAttribute(Attribute,nil)
        L:SetKeybindConflictPolicy("Allow"); task.wait()
        assert(L:GetWindowCount()==0 and L:GetKeybindCount()==0)
        assert(Region.GetSubscriberCount()==0 and not Region.IsRunning())
    end
    Context:Defer(function()
        local Ok,Err=xpcall(Clear,debug.traceback)
        RS:SetAttribute(Attribute,Original)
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
    local function Wait(F)
        local Deadline=os.clock()+6
        repeat task.wait(); if F() then return end until os.clock()>=Deadline
        error("Region provider timed out",2)
    end
    local function Source(Reader,Connector)
        local T={Raw="IAD",Reads=0,Starts=0,Stops=0}
        local S=Region.NewSampler(function()
            T.Reads+=1
            if Reader then return Reader(T) end
            return T.Raw
        end,function(Changed)
            T.Starts+=1; T.Change=Changed
            if Connector then return Connector(T,Changed) end
            return function() T.Stops+=1; T.Change=nil end
        end)
        table.insert(Sources,S)
        return S,T
    end
    local function Record()
        local R={Calls=0}
        return R,function(V) R.Calls+=1; R.Value=V end
    end
    local function New(Stats,Extra)
        local C={Title="Region test",Theme="Dark",Home={Anonymous=true,Stats=Stats,RegionMode="Server"},
            FloatingToggle=false,Responsive=false,Size=Vector2.new(720,440),MinSize=Vector2.new(200,150)}
        for K,V in pairs(Extra or {}) do C[K]=V end
        local W=L:CreateWindow(C); local H=W._homeTab
        return W,H and H._providers,H and H._dashboard
    end
    local function Ready(T) Wait(function() return T.Reads>0 and T.Change~=nil end) end
    -- Independent expected card fixtures; do not derive expectations from
    -- Region.Describe itself, which is the implementation under test.
    local Expected={
        IAD={"Washington, D.C. area","Virginia, United States (IAD)"},
        LAX={"Los Angeles","California, United States (LAX)"},
        LHR={"London","United Kingdom (LHR)"},
        NRT={"Tokyo","Japan (NRT)"},
        SYD={"Sydney","Australia (SYD)"},
        FRA={"Frankfurt","Germany (FRA)"},
        GRU={"São Paulo","Brazil (GRU)"},
        SIN={"Singapore","Singapore (SIN)"},
        HND={"Tokyo","Japan (HND)"},
        JFK={"New York","New York, United States (JFK)"},
        ZZZ={"Unmapped region","Code: ZZZ"},
    }
    local function Values(Code)
        if Code==nil then return nil,nil end
        local Pair=assert(Expected[Code],"No expected fixture for "..Code)
        return Pair[1],Pair[2]
    end
    local function Check(W,D,Code)
        local Value,Detail=Values(Code)
        local C=assert(D:GetCard("Region")); local P=W:GetPalette()
        assert(C:GetTitle()=="Server Region" and C:GetValue()==Value and C:GetTone()=="Default" and C:GetDetail()==Detail)
        assert(C.Root.Value.Text==(Value or "Unavailable"))
        assert(C.Root.Detail.Text==(Detail or "") and C.Root.Detail.Visible==(Detail~=nil))
        assert(C.Root.Value.TextColor3==(if Value==nil then P.Muted else P.Text))
        assert(C.Root.Detail.TextColor3==P.Muted)
    end
    local function Native(W,D,Code)
        local Value,Detail=Values(Code)
        Wait(function()
            local C=D:GetCard("Region")
            return C:GetValue()==Value and C:GetDetail()==Detail
        end)
        Check(W,D,Code)
    end
    local function Noop() end
    Test("01 | Native uppercase airport code shape is preserved",function()
        for _,V in {"IAD","LAX","LHR","NRT","SYD"} do assert(Region.Normalize(V)==V) end
    end)
    Test("02 | Missing and empty metadata are unavailable",function()
        assert(Region.Normalize(nil)==nil and Region.Normalize("")==nil)
    end)
    Test("03 | Lowercase, whitespace and mixed case rejected",function()
        for _,V in {"iad","Iad"," IAD","IAD ","IAD\n","   "} do assert(Region.Normalize(V)==nil) end
    end)
    Test("04 | Wrong length and nonletter metadata rejected",function()
        for _,V in {"US","US-EAST","ABCD","123","A1D","A_D","市區碼","AAA\0"} do assert(Region.Normalize(V)==nil) end
    end)
    Test("05 | Nonstring metadata rejected",function()
        for _,V in {0,123,true,false,{},Vector3.zero,math.huge,0/0} do assert(Region.Normalize(V)==nil) end
    end)
    Test("06 | Idle source has no reads or connections",function()
        local S,T=Source(); task.wait()
        assert(T.Reads==0 and T.Starts==0 and not S:IsRunning() and S:GetSubscriberCount()==0)
    end)
    Test("07 | First subscription starts deferred and reports initial snapshot",function()
        local S,T=Source(); local R,F=Record(); S:Subscribe(F)
        assert(T.Reads==0 and T.Starts==0); Ready(T)
        assert(T.Reads==1 and T.Starts==1 and R.Calls==1 and R.Value=="IAD")
    end)
    Test("08 | Two subscribers share a single listener and read",function()
        local S,T=Source(); local A,F=Record(); local B,G=Record()
        S:Subscribe(F); S:Subscribe(G); Ready(T)
        assert(T.Starts==1 and T.Reads==1 and A.Value=="IAD" and B.Value=="IAD")
        T.Raw="SYD"; T.Change(); assert(T.Reads==2 and A.Value=="SYD" and B.Value=="SYD")
    end)
    Test("09 | Later subscriber replays without another read",function()
        local S,T=Source(); S:Subscribe(Noop); Ready(T); local R,F=Record(); S:Subscribe(F)
        assert(R.Value=="IAD" and R.Calls==1 and T.Reads==1)
    end)
    Test("10 | No polling when metadata does not change",function()
        local S,T=Source(); S:Subscribe(Noop); Ready(T); task.wait(1.1)
        assert(T.Reads==1 and T.Starts==1)
    end)
    Test("11 | Equal snapshots suppress duplicate result updates",function()
        local S,T=Source(); local R,F=Record(); S:Subscribe(F); Ready(T)
        T.Change(); T.Change(); assert(T.Reads==3 and R.Calls==1)
    end)
    Test("12 | Initially unavailable can recover on metadata change",function()
        local S,T=Source(); T.Raw=nil; local R,F=Record(); S:Subscribe(F); Ready(T)
        assert(R.Calls==1 and R.Value==nil); T.Raw="NRT"; T.Change()
        assert(R.Calls==2 and R.Value=="NRT")
    end)
    Test("13 | Removal and invalid metadata clear the previous value",function()
        local S,T=Source(); local R,F=Record(); S:Subscribe(F); Ready(T)
        T.Raw="invalid"; T.Change(); assert(R.Calls==2 and R.Value==nil)
        T.Raw=nil; T.Change(); assert(R.Calls==2)
        T.Raw="LHR"; T.Change(); assert(R.Calls==3 and R.Value=="LHR")
    end)
    Test("14 | Read failure reports unavailable and event recovers",function()
        local S,T=Source(function(State) if State.Reads==2 then error("Expected read failure") end; return State.Raw end)
        local R,F=Record(); S:Subscribe(F); Ready(T)
        T.Change(); assert(R.Value==nil and R.Calls==2)
        T.Raw="LAX"; T.Change(); assert(R.Value=="LAX" and R.Calls==3)
    end)
    Test("15 | Listener startup failure is isolated",function()
        local S,T=Source(nil,function() error("Expected listener warning") end)
        local R,F=Record(); S:Subscribe(F)
        Wait(function() return R.Calls==1 and not S:IsRunning() end)
        assert(R.Value==nil and T.Reads==0)
    end)
    Test("16 | Removing one subscriber keeps peer listening",function()
        local S,T=Source(); local A,F=Record(); local B,G=Record()
        local Drop=S:Subscribe(F); S:Subscribe(G); Ready(T); Drop()
        T.Raw="LHR"; T.Change(); assert(A.Value=="IAD" and B.Value=="LHR" and T.Stops==0)
    end)
    Test("17 | Last release disconnects exactly once and removes sample",function()
        local S,T=Source(); local Drop=S:Subscribe(Noop); Ready(T); Drop(); Drop()
        local Known=S:GetLatest()
        assert(T.Stops==1 and T.Change==nil and not S:IsRunning() and not Known)
    end)
    Test("18 | Release before deferred startup never connects",function()
        local S,T=Source(); local Drop=S:Subscribe(Noop); Drop(); task.wait(); task.wait()
        assert(T.Starts==0 and T.Reads==0)
    end)
    Test("19 | Restart obtains new metadata; stale callback ignored",function()
        local S,T=Source(); local Drop=S:Subscribe(Noop); Ready(T); local Old=T.Change; Drop()
        local R,F=Record(); T.Raw="SYD"; S:Subscribe(F)
        Wait(function() return R.Value=="SYD" end)
        local Reads=T.Reads; Old(); assert(T.Reads==Reads and T.Starts==2 and T.Stops==1)
    end)
    Test("20 | Superseded yielding read cannot overwrite a newer update",function()
        local Entered,Release,Done=false,false,false
        local S,T=Source(function(State)
            if State.Reads==2 then Entered=true; Wait(function() return Release end); Done=true; return "LAX" end
            return State.Raw
        end)
        local R,F=Record(); S:Subscribe(F); Ready(T)
        task.spawn(T.Change); Wait(function() return Entered end)
        T.Raw="SYD"; T.Change(); Release=true; Wait(function() return Done end); task.wait()
        assert(R.Value=="SYD" and R.Calls==2)
    end)
    Test("21 | Yielding read after last release cannot publish",function()
        local Entered,Release,Done=false,false,false
        local S,T=Source(function()
            Entered=true; Wait(function() return Release end); Done=true; return "IAD"
        end)
        local R,F=Record(); local Drop=S:Subscribe(F); Wait(function() return Entered end)
        Drop(); Release=true; Wait(function() return Done end); task.wait()
        assert(R.Calls==0 and T.Stops==1 and not S:IsRunning())
    end)
    Test("22 | Provider manager stop and restart release and reconnect",function()
        local S,T=Source(); local M=Manager.new({"Region"}); table.insert(Managers,M)
        local R,F=Record(); M:Register("Region",function(C) Region.Start(C,"Server",{Server=S}) end,function(Result) F(Result.Code) end); M:Start(); Ready(T)
        M:Stop(); assert(T.Stops==1 and S:GetSubscriberCount()==0)
        T.Raw="NRT"; M:Start(); Wait(function() return R.Value=="NRT" end)
        assert(T.Starts==2 and T.Reads==2)
    end)
    Test("23 | Disabled and omitted Region never subscribes",function()
        local W,M,D=New(nil,{Home=false}); assert(not W:HasHomeTab() and M==nil and D==nil)
        local _,A,B=New({"FPS"}); task.wait()
        assert(A:GetState("Region")==nil and B:GetCard("Region")==nil and not Region.IsRunning())
    end)
    Test("24 | Missing game metadata displays muted unavailable, not player country",function()
        local W,M,D=New({"Region"})
        Wait(function() return Region.GetSubscriberCount()==1 and M:GetState("Region")=="Active" end)
        task.wait(); Check(W,D,nil)
    end)
    Test("25 | Real attribute preexisting before window is rendered",function()
        RS:SetAttribute(Attribute,"IAD")
        local W,M,D=New({"Region"})
        Native(W,D,"IAD"); assert(M:GetProviderCount()==1)
    end)
    Test("26 | Late replicated metadata updates existing card",function()
        local W,_,D=New({"Region"}); local C=D:GetCard("Region")
        Wait(function() return Region.GetSubscriberCount()==1 end)
        RS:SetAttribute(Attribute,"LHR"); Native(W,D,"LHR")
        assert(D:GetCard("Region")==C)
    end)
    Test("27 | Invalid or removed attribute clears card and recovers",function()
        RS:SetAttribute(Attribute,"LAX"); local W,_,D=New({"Region"}); Native(W,D,"LAX")
        RS:SetAttribute(Attribute,"US"); Native(W,D,nil)
        RS:SetAttribute(Attribute,"NRT"); Native(W,D,"NRT")
        RS:SetAttribute(Attribute,nil); Native(W,D,nil)
    end)
    Test("28 | Two windows subscribe independently to shared server metadata",function()
        RS:SetAttribute(Attribute,"IAD"); local A,_,D=New({"Region"}); local B,_,E=New({"Region"})
        Native(A,D,"IAD"); Native(B,E,"IAD"); assert(Region.GetSubscriberCount()==2)
        A:Close(); assert(Region.GetSubscriberCount()==1 and Region.IsRunning())
        RS:SetAttribute(Attribute,"SYD"); Native(B,E,"SYD")
    end)
    Test("29 | Anonymous mode does not alter server region",function()
        RS:SetAttribute(Attribute,"LHR")
        local W,M,D=New({"Region"},{Home={Stats={"Region"},Anonymous=true,ShowAvatar=true,RegionMode="Server"}})
        Native(W,D,"LHR"); assert(M:GetState("Identity")==nil and D._welcome.Root.Welcome.Text=="Hello, Anonymous")
    end)
    Test("30 | Theme, accent and value changes retain dimensions",function()
        RS:SetAttribute(Attribute,"IAD"); local W,_,D=New({"Region"}); Native(W,D,"IAD")
        local C=D:GetCard("Region"); Wait(function() return not D._queued and C.Root.AbsoluteSize.X>0 end)
        local Size=C.Root.Size
        W:SetTheme("Light"); W:SetAccent(Color3.fromRGB(20,130,180))
        RS:SetAttribute(Attribute,"NRT"); Native(W,D,"NRT")
        assert(C==D:GetCard("Region") and C.Root.Size==Size and not D._queued)
    end)
    Test("31 | Visibility and navigation keep metadata subscription",function()
        RS:SetAttribute(Attribute,"IAD"); local W,_,D=New({"Region"}); Native(W,D,"IAD")
        W:Hide(); RS:SetAttribute(Attribute,"LAX"); Native(W,D,"LAX"); W:Show()
        local Other=W:CreateTab({Name="Other"}); W:SelectTab(Other); W:Minimize()
        RS:SetAttribute(Attribute,"SYD"); Native(W,D,"SYD"); W:Restore(); W:SelectHomeTab()
        assert(Region.GetSubscriberCount()==1)
    end)
    Test("32 | Removing Region leaves other providers intact",function()
        local _,M,D=New({"Region","FPS"})
        Wait(function() return Region.GetSubscriberCount()==1 end)
        D:RemoveCard("Region")
        assert(M:GetState("Region")==nil and M:GetState("FPS")~=nil and not Region.IsRunning())
    end)
    Test("33 | Clear stats disconnects final subscription",function()
        local W,M,D=New({"Region"}); Wait(function() return Region.GetSubscriberCount()==1 end)
        D:ClearCards(); assert(W:HasHomeTab() and M:GetProviderCount()==0 and not Region.IsRunning())
    end)
    Test("34 | Removing Home invalidates metadata target",function()
        local W,M,D=New({"Region"}); Wait(function() return Region.GetSubscriberCount()==1 end)
        assert(W:RemoveTab(W:GetHomeTab()))
        assert(M:IsDestroyed() and D._destroyed and not Region.IsRunning())
        RS:SetAttribute(Attribute,"SYD"); task.wait(); assert(Region.GetSubscriberCount()==0)
    end)
    Test("35 | DestroyAll and fresh window create a new subscription",function()
        RS:SetAttribute(Attribute,"IAD"); local _,M=New({"Region"}); local B,_,E=New({"Region"})
        Native(B,E,"IAD"); Wait(function() return Region.GetSubscriberCount()==2 end)
        L:DestroyAll(); assert(M:IsDestroyed() and not Region.IsRunning())
        RS:SetAttribute(Attribute,"LHR"); local W,_,D=New({"Region"}); Native(W,D,"LHR")
        assert(Region.GetSubscriberCount()==1 and Region.IsRunning())
    end)
    Test("36 | Documented known codes format full region and location",function()
        for _,Code in {"IAD","LAX","LHR","NRT","SYD"} do
            local A,B=Region.Describe(Code); local Name,Detail=Values(Code)
            assert(A==Name and B==Detail)
        end
    end)
    Test("37 | Additional known codes and shared-city aliases format correctly",function()
        for _,Code in {"FRA","GRU","SIN","HND","JFK"} do
            local A,B=Region.Describe(Code); local Name,Detail=Values(Code)
            assert(A==Name and B==Detail)
        end
    end)
    Test("38 | Unknown valid code is visible but no location is invented",function()
        RS:SetAttribute(Attribute,"ZZZ")
        local W,_,D=New({"Region"}); Native(W,D,"ZZZ")
        RS:SetAttribute(Attribute,"LHR"); Native(W,D,"LHR")
    end)
    Test("39 | Missing and malformed codes never retain an old detail",function()
        for _,Code in {"", "invalid", "US", "iad"} do
            local A,B=Region.Describe(Code); assert(A==nil and B==nil)
        end
        local A,B=Region.Describe(nil); assert(A==nil and B==nil)
        RS:SetAttribute(Attribute,"LHR"); local W,_,D=New({"Region"}); Native(W,D,"LHR")
        RS:SetAttribute(Attribute,nil); Native(W,D,nil)
    end)
    Test("40 | Region detail expands and collapses existing card layout",function()
        local W,_,D=New({"Region"}); local C=D:GetCard("Region")
        Wait(function() return Region.GetSubscriberCount()==1 and not D._queued and C.Root.AbsoluteSize.X>0 end)
        local Initial=C.Root.Size.Y.Offset
        RS:SetAttribute(Attribute,"IAD"); Native(W,D,"IAD")
        Wait(function() return not D._queued and C.Root.Size.Y.Offset>Initial end)
        RS:SetAttribute(Attribute,nil); Native(W,D,nil)
        Wait(function() return not D._queued and C.Root.Size.Y.Offset==Initial end)
        assert(D:GetCard("Region")==C)
    end)
    local function PlayerSource(Code,Read)
        local T={Reads=0,Code=Code}
        local S=Region.NewPlayerSampler(function()
            T.Reads+=1
            if Read then return Read(T) end
            return T.Code
        end)
        table.insert(Sources,S)
        return S,T
    end
    local function Bind(M,Mode,S,P)
        local Apply=assert(M._entries.Region).Apply
        assert(M:Remove("Region"))
        assert(M:Register("Region",function(C) Region.Start(C,Mode,{Server=S,Player=P}) end,Apply))
    end
    local function ModeWindow(Mode,Anonymous)
        local Home={Stats={"Region"},Anonymous=Anonymous}
        if Mode~=nil then Home.RegionMode=Mode end
        return New(nil,{Home=Home})
    end
    local function Card(D,Title,Value,Detail)
        local C=D:GetCard("Region")
        Wait(function() return C:GetTitle()==Title and C:GetValue()==Value and C:GetDetail()==Detail end)
        assert(C.Root.Value.Text==(Value or "Unavailable") and C.Root.Detail.Text==(Detail or ""))
    end
    Test("41 | Player is the default RegionMode in config and card",function()
        local W,_,D=ModeWindow(nil,true)
        assert(W:GetHomeConfig().RegionMode=="Player" and D:GetCard("Region"):GetTitle()=="Player Region")
        local Config=W:GetHomeConfig(); Config.RegionMode="Server"
        assert(W:GetHomeConfig().RegionMode=="Player")
    end)
    Test("42 | Explicit modes normalize and invalid modes are atomic",function()
        for _,Mode in {"Player","Server","Auto"} do
            local W=ModeWindow(Mode,true); assert(W:GetHomeConfig().RegionMode==Mode); W:Close()
        end
        for _,Bad in {"player","",true,1,{}} do
            local Count=L:GetWindowCount()
            local Ok=pcall(function() ModeWindow(Bad,true) end)
            assert(not Ok and L:GetWindowCount()==Count)
        end
    end)
    Test("43 | Legacy HomeTab alias accepts RegionMode",function()
        local W=L:CreateWindow({Title="Legacy region",HomeTab={RegionMode="Auto",Stats={"Region"},Anonymous=true},FloatingToggle=false})
        assert(W:GetHomeConfig().RegionMode=="Auto")
    end)
    Test("44 | Country names are formatted without guessing a city",function()
        for _,V in {{"CA","Canada"},{"IL","Israel"},{"US","United States"},{"GB","United Kingdom"},{"JP","Japan"},{"AU","Australia"}} do
            local Name,Detail=Region.DescribePlayer(V[1]); assert(Name==V[2] and Detail=="Country code: "..V[1])
        end
    end)
    Test("45 | Invalid country code and unknown valid code differ",function()
        for _,Bad in {"", "CA ", "ca", "IAD", 1, false} do
            local A,B=Region.DescribePlayer(Bad); assert(A==nil and B==nil)
        end
        local A,B=Region.DescribePlayer("ZZ"); assert(A=="Unmapped region" and B=="Code: ZZ")
    end)
    Test("46 | Player source starts deferred, reads once, shares result",function()
        local P,T=PlayerSource("CA"); local A,F=Record(); local B,G=Record()
        P:Subscribe(F); P:Subscribe(G); assert(T.Reads==0)
        Wait(function() return A.Value=="CA" and B.Value=="CA" end)
        task.wait(); assert(T.Reads==1 and A.Calls==1 and B.Calls==1)
    end)
    Test("47 | Late player subscriber replays without another read",function()
        local P,T=PlayerSource("JP"); local A,F=Record(); P:Subscribe(F)
        Wait(function() return A.Value=="JP" end)
        local B,G=Record(); P:Subscribe(G); assert(B.Value=="JP" and T.Reads==1)
    end)
    Test("48 | Failed native-style lookup becomes unavailable and next generation retries",function()
        local P,T=PlayerSource("CA",function(State) if State.Reads==1 then error("Expected lookup failure") end; return State.Code end)
        local A,F=Record(); local Drop=P:Subscribe(F); Wait(function() return A.Calls==1 end)
        assert(A.Value==nil); Drop()
        local B,G=Record(); P:Subscribe(G); Wait(function() return B.Value=="CA" end); assert(T.Reads==2)
    end)
    Test("49 | In-flight country lookup cannot publish after final release",function()
        local Entered,Release,Done=false,false,false
        local P=PlayerSource(nil,function()
            Entered=true; Wait(function() return Release end); Done=true; return "CA"
        end)
        local A,F=Record(); local Drop=P:Subscribe(F); Wait(function() return Entered end)
        Drop(); Release=true; Wait(function() return Done end); task.wait()
        assert(A.Calls==0 and not P:IsRunning())
    end)
    Test("50 | Player mode does not subscribe to server metadata",function()
        local W,M,D=ModeWindow("Player",true)
        local S,T=Source(); local P,U=PlayerSource("CA"); Bind(M,"Player",S,P)
        Card(D,"Player Region","Canada","Country code: CA")
        assert(T.Starts==0 and U.Reads==1 and S:GetSubscriberCount()==0)
    end)
    Test("51 | Anonymous mode still shows player region, no identity provider",function()
        local W,M,D=ModeWindow(nil,true)
        local P,T=PlayerSource("JP"); Bind(M,"Player",nil,P)
        Card(D,"Player Region","Japan","Country code: JP")
        assert(M:GetState("Identity")==nil and T.Reads==1 and W:GetHomeConfig().Anonymous)
    end)
    Test("52 | Player mode without Anonymous also displays country",function()
        local _,M,D=ModeWindow("Player",false); local P=PlayerSource("IL"); Bind(M,"Player",nil,P)
        Card(D,"Player Region","Israel","Country code: IL")
        assert(M:GetState("Identity")~=nil)
    end)
    Test("53 | Server mode never reads player country",function()
        local _,M,D=ModeWindow("Server",true); local S,T=Source(); local P,U=PlayerSource("CA")
        Bind(M,"Server",S,P); Card(D,"Server Region","Washington, D.C. area","Virginia, United States (IAD)")
        assert(U.Reads==0 and P:GetSubscriberCount()==0 and T.Starts==1)
    end)
    Test("54 | Auto prefers known server metadata and does not acquire player",function()
        local _,M,D=ModeWindow("Auto",true); local S=Source(); local P,U=PlayerSource("CA")
        Bind(M,"Auto",S,P); Card(D,"Server Region","Washington, D.C. area","Virginia, United States (IAD)")
        assert(U.Reads==0 and P:GetSubscriberCount()==0)
    end)
    Test("55 | Auto falls back to clearly labeled player country",function()
        local _,M,D=ModeWindow("Auto",true); local S,T=Source(); T.Raw=nil
        local P,U=PlayerSource("CA"); Bind(M,"Auto",S,P)
        Card(D,"Player Region","Canada","Country code: CA"); assert(U.Reads==1)
    end)
    Test("56 | Late server metadata replaces fallback and releases player",function()
        local _,M,D=ModeWindow("Auto",true); local S,T=Source(); T.Raw=nil
        local P,U=PlayerSource("CA"); Bind(M,"Auto",S,P)
        Card(D,"Player Region","Canada","Country code: CA")
        T.Raw="LHR"; T.Change(); Card(D,"Server Region","London","United Kingdom (LHR)")
        assert(P:GetSubscriberCount()==0 and not P:IsRunning())
        T.Raw=nil; T.Change(); Card(D,"Player Region","Canada","Country code: CA")
        assert(U.Reads==2)
    end)
    Test("57 | Slow fallback cannot overwrite newly available server",function()
        local _,M,D=ModeWindow("Auto",true); local S,T=Source(); T.Raw=nil
        local Entered,Release,Done=false,false,false
        local P=PlayerSource(nil,function()
            Entered=true; Wait(function() return Release end); Done=true; return "CA"
        end)
        Bind(M,"Auto",S,P); Wait(function() return Entered end)
        T.Raw="SYD"; T.Change(); Card(D,"Server Region","Sydney","Australia (SYD)")
        Release=true; Wait(function() return Done end); task.wait()
        Card(D,"Server Region","Sydney","Australia (SYD)"); assert(P:GetSubscriberCount()==0)
    end)
    Test("58 | Auto preserves an unmapped server identifier, not player country",function()
        local _,M,D=ModeWindow("Auto",true); local S,T=Source(); T.Raw="ZZZ"
        local P,U=PlayerSource("CA"); Bind(M,"Auto",S,P)
        Card(D,"Server Region","Unmapped region","Code: ZZZ"); assert(U.Reads==0)
    end)
    Test("59 | Player and Auto share one player lookup until final release",function()
        local A,M,D=ModeWindow("Player",true); local _,N,E=ModeWindow("Auto",true)
        local S,T=Source(); T.Raw=nil; local P,U=PlayerSource("CA")
        Bind(M,"Player",S,P); Bind(N,"Auto",S,P)
        Card(D,"Player Region","Canada","Country code: CA"); Card(E,"Player Region","Canada","Country code: CA")
        assert(P:GetSubscriberCount()==2 and U.Reads==1)
        A:Close(); assert(P:GetSubscriberCount()==1)
        E:RemoveCard("Region"); assert(P:GetSubscriberCount()==0 and S:GetSubscriberCount()==0)
    end)
    Test("60 | Actual default player source starts without server subscription",function()
        local W,M,D=ModeWindow(nil,true)
        Wait(function() return Region.GetSubscriberCount("Player")==1 and M:GetState("Region")=="Active" end)
        assert(Region.GetSubscriberCount("Server")==0 and D:GetCard("Region"):GetTitle()=="Player Region")
        W:Close(); assert(Region.GetSubscriberCount()==0 and not Region.IsRunning())
    end)
end
