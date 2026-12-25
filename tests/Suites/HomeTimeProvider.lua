-- Stage 12.4.7 | Permanent Modular-only regression.
return function(Context)
    local Root=game:GetService("ReplicatedStorage"):WaitForChild("AstralFlow")
    local L=Context.Library
    local Time=require(Root.Home.Providers.Time)
    local Manager=require(Root.Home.ProviderManager)
    local Policy=L:GetKeybindConflictPolicy()
    local Sources,Managers={},{}
    local BASE=1704067200 -- 2024-01-01 00:00:00 UTC, deterministic fixture
    local function Clear()
        L:DestroyAll()
        for _,M in Managers do M:Destroy() end
        for _,S in Sources do S:Destroy() end
        table.clear(Managers); table.clear(Sources)
        L:SetKeybindConflictPolicy("Allow"); task.wait()
        assert(L:GetWindowCount()==0 and L:GetKeybindCount()==0)
        assert(Time.GetSubscriberCount()==0 and not Time.IsRunning())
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
    local function Wait(F)
        local Deadline=os.clock()+6
        repeat task.wait(); if F() then return end until os.clock()>=Deadline
        error("Time provider timed out",2)
    end
    local function Source(Reader,Interval)
        local T={Raw=BASE,Reads=0,Schedules=0,Cancels=0}
        local S=Time.NewSampler(function()
            T.Reads+=1
            if Reader then return Reader(T) end
            return T.Raw
        end,Interval,function(Delay,Callback)
            assert(T.Pending==nil,"Duplicate pending timer")
            T.Schedules+=1; T.Delay=Delay
            local Entry={Callback=Callback}
            T.Pending=Entry
            return function()
                if T.Pending==Entry then T.Pending=nil; T.Cancels+=1 end
            end
        end)
        function T.Fire()
            local Entry=assert(T.Pending,"No scheduled tick"); T.Pending=nil; Entry.Callback()
        end
        table.insert(Sources,S)
        return S,T
    end
    local function Record()
        local R={Calls=0}
        return R,function(V) R.Calls+=1; R.Value=V end
    end
    local function Ready(T) Wait(function() return T.Pending~=nil end) end
    local function New(Stats,Format,Extra)
        local C={Title="Time test",Theme="Dark",Home={Anonymous=true,Stats=Stats,TimeFormat=Format},
            FloatingToggle=false,Responsive=false,Size=Vector2.new(720,440),MinSize=Vector2.new(200,150)}
        for K,V in pairs(Extra or {}) do C[K]=V end
        local W=L:CreateWindow(C); local H=W._homeTab
        return W,H and H._providers,H and H._dashboard
    end
    local function Replace(M,S)
        local Apply=assert(M._entries.Time).Apply
        assert(M:Remove("Time")); assert(M:Register("Time",function(C) Time.Start(C,S) end,Apply))
    end
    local function Check(W,D,Value)
        local C=assert(D:GetCard("Time")); local P=W:GetPalette()
        assert(C:GetValue()==Value and C:GetTone()=="Default" and C:GetDetail()==nil)
        assert(C.Root.Value.Text==(Value or "Unavailable") and C.Root.Value.TextColor3==(if Value==nil then P.Muted else P.Text))
    end
    local function Noop() end
    Test("01 | Default local time format matches platform formatter",function()
        assert(Time.Format(BASE,"%H:%M")==os.date("%H:%M",BASE))
    end)
    Test("02 | Deterministic UTC 24-hour and seconds formats",function()
        assert(Time.Format(BASE+13*3600+42*60+9,"!%H:%M")=="13:42")
        assert(Time.Format(BASE+13*3600+42*60+9,"!%H:%M:%S")=="13:42:09")
    end)
    Test("03 | AM/PM and date formats respect configured format",function()
        for _,F in {"!%I:%M %p","!%Y-%m-%d %H:%M","%I:%M %p","%H:%M:%S"} do
            assert(Time.Format(BASE+13*3600,F)==os.date(F,BASE+13*3600))
        end
    end)
    Test("04 | UTC midnight and date rollover",function()
        assert(Time.Format(BASE-1,"!%Y-%m-%d %H:%M:%S")=="2023-12-31 23:59:59")
        assert(Time.Format(BASE,"!%Y-%m-%d %H:%M:%S")=="2024-01-01 00:00:00")
    end)
    Test("05 | Missing, nonfinite and fractional samples rejected",function()
        assert(Time.Normalize(nil)==nil and Time.Format(nil,"%H:%M")==nil)
        for _,Bad in {false,"123",{},math.huge,-math.huge,0/0,BASE+0.5,1e30} do
            assert(Time.Normalize(Bad)==nil and Time.Format(Bad,"%H:%M")==nil)
        end
        assert(Time.Normalize(0)==0 and Time.Format(0,"!%H:%M")=="00:00")
    end)
    Test("06 | Nonstring, table-producing and blank formats are unavailable",function()
        for _,F in {false,1,{}, "*t","!*t","   ",""} do assert(Time.Format(BASE,F)==nil) end
    end)
    Test("07 | No clock work before subscription",function()
        local S,T=Source(); task.wait()
        assert(T.Reads==0 and T.Schedules==0 and not S:IsRunning())
    end)
    Test("08 | First clock read deferred, schedules one-second timer",function()
        local S,T=Source(); local R,F=Record(); S:Subscribe(F)
        assert(T.Reads==0); Ready(T)
        assert(T.Reads==1 and T.Schedules==1 and T.Delay==1 and R.Value==BASE)
    end)
    Test("09 | Multiple subscribers share one read and timer",function()
        local S,T=Source(); local A,F=Record(); local B,G=Record()
        S:Subscribe(F); S:Subscribe(G); Ready(T); T.Raw=BASE+1; T.Fire()
        assert(T.Reads==2 and T.Schedules==2 and A.Value==BASE+1 and B.Value==BASE+1)
    end)
    Test("10 | Later subscriber replays known timestamp without new read",function()
        local S,T=Source(); S:Subscribe(Noop); Ready(T)
        local R,F=Record(); S:Subscribe(F); assert(R.Value==BASE and R.Calls==1 and T.Reads==1)
    end)
    Test("11 | Equal timestamps suppress repeated publications",function()
        local S,T=Source(); local R,F=Record(); S:Subscribe(F); Ready(T)
        T.Fire(); T.Fire(); assert(T.Reads==3 and R.Calls==1 and T.Schedules==3)
    end)
    Test("12 | Device clock jumps forward and backward are observed",function()
        local S,T=Source(); local R,F=Record(); S:Subscribe(F); Ready(T)
        T.Raw=BASE+3600; T.Fire(); assert(R.Value==BASE+3600)
        T.Raw=BASE-120; T.Fire(); assert(R.Value==BASE-120 and R.Calls==3)
    end)
    Test("13 | Missing initial data recovers next tick",function()
        local S,T=Source(); T.Raw=nil; local R,F=Record(); S:Subscribe(F); Ready(T)
        assert(R.Calls==1 and R.Value==nil); T.Raw=BASE; T.Fire(); assert(R.Calls==2 and R.Value==BASE)
    end)
    Test("14 | Failed read clears previous data and subsequently recovers",function()
        local S,T=Source(function(State) if State.Reads==2 then error("Expected mock read error") end; return State.Raw end)
        local R,F=Record(); S:Subscribe(F); Ready(T)
        T.Fire(); assert(R.Calls==2 and R.Value==nil); T.Fire(); assert(R.Calls==3 and R.Value==BASE)
    end)
    Test("15 | Custom internal interval and invalid intervals",function()
        local S,T=Source(nil,0.25); S:Subscribe(Noop); Ready(T); assert(T.Delay==0.25)
        for _,Bad in {0,-1,math.huge,0/0,0.0001,"1"} do
            assert(not pcall(function() Time.NewSampler(nil,Bad) end))
        end
    end)
    Test("16 | Removing one subscription retains peer",function()
        local S,T=Source(); local A,F=Record(); local B,G=Record()
        local Drop=S:Subscribe(F); S:Subscribe(G); Ready(T); Drop()
        T.Raw=BASE+5; T.Fire(); assert(A.Value==BASE and B.Value==BASE+5 and T.Cancels==0)
    end)
    Test("17 | Final release cancels timer and clears sample",function()
        local S,T=Source(); local Drop=S:Subscribe(Noop); Ready(T); Drop(); Drop()
        local Known=S:GetLatest()
        assert(T.Cancels==1 and T.Pending==nil and not Known and not S:IsRunning())
    end)
    Test("18 | Release before deferred startup skips work",function()
        local S,T=Source(); local Drop=S:Subscribe(Noop); Drop(); task.wait(); task.wait()
        assert(T.Reads==0 and T.Schedules==0)
    end)
    Test("19 | Stale timer cannot publish in restarted generation",function()
        local S,T=Source(); local Drop=S:Subscribe(Noop); Ready(T); local Old=T.Pending.Callback; Drop()
        local R,F=Record(); T.Raw=BASE+30; S:Subscribe(F); Ready(T)
        local Reads=T.Reads; Old(); assert(T.Reads==Reads and R.Value==BASE+30 and T.Pending~=nil)
    end)
    Test("20 | In-flight read cannot publish or reschedule after release",function()
        local Entered,Release,Done=false,false,false
        local S,T=Source(function()
            Entered=true; Wait(function() return Release end); Done=true; return BASE
        end)
        local R,F=Record(); local Drop=S:Subscribe(F); Wait(function() return Entered end)
        Drop(); Release=true; Wait(function() return Done end); task.wait()
        assert(R.Calls==0 and T.Schedules==0 and not S:IsRunning())
    end)
    Test("21 | Scheduler failure clears value without retry loop",function()
        local S=Time.NewSampler(function() return BASE end,1,function() error("Expected Time scheduler warning") end)
        table.insert(Sources,S); local R,F=Record(); S:Subscribe(F)
        Wait(function() return R.Calls==2 end); task.wait(); assert(R.Value==nil and R.Calls==2)
    end)
    Test("22 | Provider manager stop/restart releases pending timer",function()
        local S,T=Source(); local M=Manager.new({"Time"}); table.insert(Managers,M); local R,F=Record()
        M:Register("Time",function(C) Time.Start(C,S) end,F); M:Start(); Ready(T)
        M:Stop(); assert(T.Cancels==1 and not S:IsRunning())
        T.Raw=BASE+60; M:Start(); Ready(T); assert(T.Reads==2 and R.Value==BASE+60)
    end)
    Test("23 | Omitted or disabled Time never subscribes",function()
        local W,M,D=New(nil,nil,{Home=false}); assert(not W:HasHomeTab() and M==nil and D==nil)
        local _,A,B=New({"FPS"}); task.wait()
        assert(A:GetState("Time")==nil and B:GetCard("Time")==nil and not Time.IsRunning())
    end)
    Test("24 | Default Home time uses local format and actual device clock",function()
        local W,M,D=New({"Time"})
        assert(W:GetHomeConfig().TimeFormat=="%H:%M")
        local C=D:GetCard("Time"); Wait(function() return C:GetValue()~=nil end)
        local Now=os.time(); local Value=C:GetValue(); local Matched=false
        for I=-6,1 do if Value==os.date("%H:%M",Now+I) then Matched=true end end
        assert(Matched and M:GetState("Time")=="Active" and Time.GetSubscriberCount()==1)
        Check(W,D,Value)
    end)
    Test("25 | Configured formats share one sample but render independently",function()
        local A,M,D=New({"Time"},"!%H:%M")
        local B,N,E=New({"Time"},"!%H:%M:%S")
        local S,T=Source(); Replace(M,S); Replace(N,S); Ready(T)
        Wait(function() return S:GetSubscriberCount()==2 end)
        Check(A,D,"00:00"); Check(B,E,"00:00:00")
        T.Raw=BASE+61; T.Fire()
        Check(A,D,"00:01"); Check(B,E,"00:01:01")
        assert(T.Reads==2 and T.Schedules==2)
    end)
    Test("26 | Same formatted minute does not refresh or reflow",function()
        local W,M,D=New({"Time"},"!%H:%M"); local S,T=Source(); Replace(M,S); Ready(T)
        local C=D:GetCard("Time"); Wait(function() return not D._queued and C.Root.AbsoluteSize.X>0 end)
        local Calls=0; local Original=C._refreshValue
        C._refreshValue=function(Self) Calls+=1; Original(Self) end
        T.Raw=BASE+1; T.Fire(); T.Raw=BASE+59; T.Fire()
        assert(Calls==0 and not D._queued)
        T.Raw=BASE+60; T.Fire(); C._refreshValue=Original
        assert(Calls==1 and not D._queued); Check(W,D,"00:01")
    end)
    Test("27 | Unavailable sample clears card and recovers without replacement",function()
        local W,M,D=New({"Time"},"!%H:%M:%S"); local S,T=Source(); Replace(M,S); Ready(T)
        local C=D:GetCard("Time"); Check(W,D,"00:00:00")
        T.Raw=nil; T.Fire(); Check(W,D,nil)
        T.Raw=BASE+2; T.Fire(); Check(W,D,"00:00:02"); assert(C==D:GetCard("Time"))
    end)
    Test("28 | Theme/accent retain time card size and default color",function()
        local W,M,D=New({"Time"},"!%H:%M"); local S,T=Source(); Replace(M,S); Ready(T)
        local C=D:GetCard("Time"); Wait(function() return not D._queued and C.Root.AbsoluteSize.X>0 end)
        local Size=C.Root.Size
        W:SetTheme("Light"); W:SetAccent(Color3.fromRGB(20,130,180))
        T.Raw=BASE+60; T.Fire(); Check(W,D,"00:01")
        assert(C.Root.Size==Size and C==D:GetCard("Time") and not D._queued)
    end)
    Test("29 | Anonymous does not stop time provider",function()
        local W,M,D=New({"Time"},"!%H:%M",{Home={Stats={"Time"},Anonymous=true,TimeFormat="!%H:%M"}})
        local S,T=Source(); Replace(M,S); Ready(T); Check(W,D,"00:00")
        assert(M:GetState("Identity")==nil and M:GetState("Time")=="Active")
    end)
    Test("30 | Visibility and navigation keep clock running",function()
        local W,M,D=New({"Time"},"!%H:%M"); local S,T=Source(); Replace(M,S); Ready(T)
        W:Hide(); T.Raw=BASE+60; T.Fire(); W:Show()
        W:SelectTab(W:CreateTab({Name="Other"})); W:Minimize()
        T.Raw=BASE+120; T.Fire(); W:Restore(); W:SelectHomeTab()
        Check(W,D,"00:02"); assert(T.Cancels==0 and S:GetSubscriberCount()==1)
    end)
    Test("31 | Real windows share time source and release independently",function()
        local A=New({"Time"}); local B=New({"Time"})
        Wait(function() return Time.GetSubscriberCount()==2 end)
        A:Close(); assert(Time.GetSubscriberCount()==1 and Time.IsRunning())
        B:Close(); assert(Time.GetSubscriberCount()==0 and not Time.IsRunning())
    end)
    Test("32 | Remove Time leaves other statistic providers registered",function()
        local _,M,D=New({"Time","FPS"}); Wait(function() return Time.GetSubscriberCount()==1 end)
        D:RemoveCard("Time")
        assert(M:GetState("Time")==nil and M:GetState("FPS")~=nil and not Time.IsRunning())
    end)
    Test("33 | Clear stats releases final clock subscription",function()
        local W,M,D=New({"Time"}); Wait(function() return Time.GetSubscriberCount()==1 end)
        D:ClearCards(); assert(W:HasHomeTab() and M:GetProviderCount()==0 and not Time.IsRunning())
    end)
    Test("34 | Removing Home invalidates pending timer and target",function()
        local W,M,D=New({"Time"}); local S,T=Source(); Replace(M,S); Ready(T); local Old=T.Pending.Callback
        assert(W:RemoveTab(W:GetHomeTab())); Old()
        assert(M:IsDestroyed() and D._destroyed and T.Cancels==1 and T.Reads==1)
    end)
    Test("35 | DestroyAll releases every clock and recreate samples again",function()
        local _,M=New({"Time"}); local _,N=New({"Time"})
        Wait(function() return Time.GetSubscriberCount()==2 end)
        L:DestroyAll(); assert(M:IsDestroyed() and N:IsDestroyed() and not Time.IsRunning())
        local W,_,D=New({"Time"},"!%H:%M:%S")
        Wait(function() return D:GetCard("Time"):GetValue()~=nil and Time.GetSubscriberCount()==1 end)
        assert(Time.IsRunning() and W:HasHomeTab())
    end)
end
