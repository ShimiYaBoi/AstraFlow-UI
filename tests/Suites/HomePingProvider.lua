-- Stage 12.3.6 | Permanent Modular-only regression.
return function(Context)
    local Root=game:GetService("ReplicatedStorage"):WaitForChild("AstralFlow")
    local L = Context.Library
    local Ping=require(Root.Home.Providers.Ping)
    local FPS=require(Root.Home.Providers.FPS)
    local Manager=require(Root.Home.ProviderManager)
    local Policy=L:GetKeybindConflictPolicy()
    local Samplers,Managers={},{}
    local function Clear()
        L:DestroyAll()
        for _,M in Managers do M:Destroy() end
        for _,S in Samplers do S:Destroy() end
        table.clear(Managers); table.clear(Samplers)
        L:SetKeybindConflictPolicy("Allow"); task.wait()
        assert(L:GetWindowCount()==0 and L:GetKeybindCount()==0 and Ping.GetSubscriberCount()==0 and not Ping.IsRunning())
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
        error("Ping provider timed out",2)
    end
    local function Record()
        local R={Calls=0}
        return R,function(Value) R.Calls+=1; R.Value=Value end
    end
    local function Mock(Reader,Interval)
        local T={Reads=0,Schedules=0,Cancels=0,Seconds=0.032}
        local S=Ping.NewSampler(function()
            T.Reads+=1
            if Reader then return Reader(T) end
            return T.Seconds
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
            local Entry=assert(T.Pending,"No scheduled poll"); T.Pending=nil; Entry.Callback()
        end
        table.insert(Samplers,S)
        return S,T
    end
    local function Ready(T) Wait(function() return T.Pending~=nil end) end
    local function New(Stats)
        local W=L:CreateWindow({Title="Ping test",Home={Stats=Stats,Anonymous=true},FloatingToggle=false,
            Theme="Dark",Responsive=false,Size=Vector2.new(720,440),MinSize=Vector2.new(200,150)})
        local H=assert(W._homeTab)
        return W,assert(H._providers),assert(H._dashboard)
    end
    local function Replace(M,S)
        local Apply=assert(M._entries.Ping).Apply
        assert(M:Remove("Ping")); assert(M:Register("Ping",function(C) Ping.Start(C,S) end,Apply))
    end
    local function CheckCard(W,C,Text,Tone)
        local P=W:GetPalette()
        assert(C:GetValue()==Text and C:GetTone()==Tone and C.Root.Value.Text==(Text or "Unavailable"))
        assert(C.Root.Value.TextColor3==(if Text==nil then P.Muted elseif Tone=="Default" then P.Text else P[Tone]))
        assert(C:GetDetail()==nil)
    end
    local function Noop() end

    Test("01 | Seconds convert to round-trip milliseconds without doubling",function()
        assert(Ping.ToMilliseconds(0.032)==32 and Ping.ToMilliseconds(0.125)==125 and Ping.ToMilliseconds(1)==1000)
    end)
    Test("02 | Zero latency is valid",function() assert(Ping.ToMilliseconds(0)==0) end)
    Test("03 | Fractional milliseconds round to nearest integer",function()
        assert(Ping.ToMilliseconds(0.03249)==32 and Ping.ToMilliseconds(0.03251)==33 and Ping.ToMilliseconds(0.0004)==0)
    end)
    Test("04 | High latency is not capped",function() assert(Ping.ToMilliseconds(5.123)==5123) end)
    Test("05 | Invalid and nonfinite latency rejected",function()
        assert(Ping.ToMilliseconds(nil)==nil)
        for _,Bad in {false,"0.1",-0.1,math.huge,-math.huge,0/0,{},1e308} do assert(Ping.ToMilliseconds(Bad)==nil) end
    end)
    Test("06 | Exact semantic boundaries",function()
        for _,Case in {{0,"Success"},{59,"Success"},{60,"Warning"},{119,"Warning"},{120,"Error"},{5123,"Error"}} do
            local Text,Tone=Ping.Describe(Case[1]); assert(Text==tostring(Case[1]).." ms" and Tone==Case[2])
        end
    end)
    Test("07 | Invalid display value becomes unavailable",function()
        local T,Tone=Ping.Describe(nil); assert(T==nil and Tone=="Default")
        for _,Bad in {false,"32",-1,1.5,math.huge,0/0,{},9007199254740992} do
            local Text,Color=Ping.Describe(Bad); assert(Text==nil and Color=="Default")
        end
    end)
    Test("08 | Custom interval accepted; invalid intervals rejected",function()
        local S,T=Mock(nil,0.5); S:Subscribe(Noop); Ready(T); assert(T.Delay==0.5)
        for _,Bad in {0,-1,math.huge,0/0,false,"1",0.0001} do assert(not pcall(Ping.NewSampler,nil,Bad)) end
    end)
    Test("09 | Idle sampler performs no reads",function()
        local S,T=Mock(); task.wait(); assert(T.Reads==0 and T.Schedules==0 and not S:IsRunning())
    end)
    Test("10 | Initial read deferred and next poll scheduled at one second",function()
        local S,T=Mock(); local R,F=Record(); S:Subscribe(F)
        assert(T.Reads==0 and R.Calls==0); Ready(T)
        assert(T.Reads==1 and R.Value==32 and T.Delay==1 and T.Schedules==1)
    end)
    Test("11 | Multiple subscribers share one read and one timer",function()
        local S,T=Mock(); local A,F=Record(); local B,G=Record()
        S:Subscribe(F); S:Subscribe(G); Ready(T)
        assert(T.Reads==1 and T.Schedules==1 and A.Value==32 and B.Value==32)
        T.Seconds=0.08; T.Fire(); assert(T.Reads==2 and T.Schedules==2 and A.Value==80 and B.Value==80)
    end)
    Test("12 | Repeated rounded values suppress duplicate publication",function()
        local S,T=Mock(); local R,F=Record(); S:Subscribe(F); Ready(T)
        T.Seconds=0.0322; T.Fire(); assert(R.Calls==1 and T.Reads==2 and T.Schedules==2)
        T.Seconds=0.033; T.Fire(); assert(R.Calls==2 and R.Value==33)
    end)
    Test("13 | Late subscriber replays current sample without another read",function()
        local S,T=Mock(); S:Subscribe(Noop); Ready(T)
        local R,F=Record(); S:Subscribe(F); assert(R.Calls==1 and R.Value==32 and T.Reads==1)
    end)
    Test("14 | Missing LocalPlayer-style result becomes unavailable and retries",function()
        local S,T=Mock(function(State) if State.Reads==1 then return nil end; return 0.05 end)
        local R,F=Record(); S:Subscribe(F); Ready(T)
        assert(R.Calls==1 and R.Value==nil); T.Fire(); assert(R.Calls==2 and R.Value==50)
    end)
    Test("15 | Read exception clears prior value and recovers next poll",function()
        local S,T=Mock(function(State) if State.Reads==2 then error("Expected mock read failure") end; return 0.09 end)
        local R,F=Record(); S:Subscribe(F); Ready(T); assert(R.Value==90)
        T.Fire(); assert(R.Value==nil and R.Calls==2); T.Fire(); assert(R.Value==90 and R.Calls==3)
    end)
    Test("16 | Invalid result does not fabricate zero",function()
        local S,T=Mock(); local R,F=Record(); S:Subscribe(F); Ready(T)
        T.Seconds=-1; T.Fire(); assert(R.Calls==2 and R.Value==nil)
        T.Seconds=0; T.Fire(); assert(R.Calls==3 and R.Value==0)
    end)
    Test("17 | Continued unavailable readings do not fan out again",function()
        local S,T=Mock(function() return nil end); local R,F=Record(); S:Subscribe(F); Ready(T)
        T.Fire(); T.Fire(); assert(R.Calls==1 and T.Reads==3 and T.Schedules==3)
    end)
    Test("18 | Removing one subscriber leaves peer polling",function()
        local S,T=Mock(); local A,F=Record(); local B,G=Record(); local Drop=S:Subscribe(F); S:Subscribe(G); Ready(T)
        Drop(); T.Seconds=0.07; T.Fire(); assert(A.Value==32 and B.Value==70 and T.Cancels==0)
    end)
    Test("19 | Last release cancels pending timer and clears latest sample",function()
        local S,T=Mock(); local Drop=S:Subscribe(Noop); Ready(T); Drop(); Drop()
        local Known=S:GetLatest(); assert(T.Cancels==1 and T.Pending==nil and not S:IsRunning() and not Known)
    end)
    Test("20 | Release before deferred start prevents any read",function()
        local S,T=Mock(); local Drop=S:Subscribe(Noop); Drop(); task.wait(); task.wait()
        assert(T.Reads==0 and T.Schedules==0)
    end)
    Test("21 | Old timer callback cannot read or publish to new generation",function()
        local S,T=Mock(); local Drop=S:Subscribe(Noop); Ready(T); local Old=T.Pending.Callback; Drop()
        local R,F=Record(); T.Seconds=0.1; S:Subscribe(F); Ready(T); local Reads=T.Reads
        Old(); assert(T.Reads==Reads and R.Value==100 and T.Pending~=nil)
    end)
    Test("22 | In-flight yielding read cannot publish or reschedule after release",function()
        local Entered,Release,Done=false,false,false
        local S,T=Mock(function()
            Entered=true; Wait(function() return Release end); Done=true; return 0.045
        end)
        local R,F=Record(); local Drop=S:Subscribe(F)
        Wait(function() return Entered end); Drop(); Release=true; Wait(function() return Done end); task.wait()
        assert(R.Calls==0 and T.Schedules==0 and not S:IsRunning())
    end)
    Test("23 | Scheduler failure reports unavailable without retry loop",function()
        local S=Ping.NewSampler(function() return 0.032 end,1,function() error("Expected scheduler warning") end)
        table.insert(Samplers,S); local R,F=Record(); S:Subscribe(F)
        Wait(function() return R.Calls==2 end); task.wait(); assert(R.Value==nil and R.Calls==2)
    end)
    Test("24 | ProviderManager stop/start releases and restarts timer",function()
        local S,T=Mock(); local M=Manager.new({"Ping"}); table.insert(Managers,M); local R,F=Record()
        M:Register("Ping",function(C) Ping.Start(C,S) end,F); M:Start(); Ready(T)
        M:Stop(); assert(T.Cancels==1 and not S:IsRunning())
        T.Seconds=0.12; M:Start(); Ready(T); assert(T.Reads==2 and R.Value==120)
    end)
    Test("25 | Omitted Ping has no provider, card or polling source",function()
        local _,M,D=New({"FPS"}); task.wait()
        assert(M:GetState("Ping")==nil and D:GetCard("Ping")==nil and Ping.GetSubscriberCount()==0)
    end)
    Test("26 | Real network provider registers and displays valid native data when available",function()
        local W,M,D=New({"Ping"}); local C=D:GetCard("Ping")
        Wait(function() return Ping.GetSubscriberCount()==1 and M:GetState("Ping")=="Active" end)
        local Ok,Seconds=pcall(function() return game:GetService("Players").LocalPlayer:GetNetworkPing() end)
        if Ok and Ping.ToMilliseconds(Seconds)~=nil then Wait(function() return C:GetValue()~=nil end) end
        local Value=C:GetValue()
        if Value~=nil then
            local N=tonumber(string.match(Value,"^(%d+) ms$")); assert(N~=nil)
            local Text,Tone=Ping.Describe(N); CheckCard(W,C,Text,Tone)
        else CheckCard(W,C,nil,"Default") end
        assert(Ping.IsRunning())
    end)
    Test("27 | Two real windows share latest value and release independently",function()
        local W,_,D=New({"Ping"}); local _,_,E=New({"Ping"})
        Wait(function() return Ping.GetSubscriberCount()==2 end); task.wait()
        assert(D:GetCard("Ping")~=E:GetCard("Ping") and D:GetCard("Ping"):GetValue()==E:GetCard("Ping"):GetValue())
        W:Close(); assert(Ping.GetSubscriberCount()==1 and Ping.IsRunning())
    end)
    Test("28 | Mock latency applies exact card tones",function()
        local W,M,D=New({"Ping"}); local S,T=Mock(); Replace(M,S); Ready(T); local C=D:GetCard("Ping")
        for _,Case in {{0,"Success"},{59,"Success"},{60,"Warning"},{119,"Warning"},{120,"Error"},{500,"Error"}} do
            T.Seconds=Case[1]/1000; T.Fire(); CheckCard(W,C,tostring(Case[1]).." ms",Case[2])
        end
    end)
    Test("29 | Failed sample clears previous card value and tone",function()
        local W,M,D=New({"Ping"}); local S,T=Mock(); Replace(M,S); Ready(T); local C=D:GetCard("Ping")
        CheckCard(W,C,"32 ms","Success"); T.Seconds=nil; T.Fire(); CheckCard(W,C,nil,"Default")
        T.Seconds=0.2; T.Fire(); CheckCard(W,C,"200 ms","Error")
    end)
    Test("30 | Value changes do not reflow or modify card identity",function()
        local W,M,D=New({"FPS","Ping"}); local S,T=Mock(); Replace(M,S); local C=D:GetCard("Ping")
        Wait(function() return T.Pending~=nil and not D._queued and C.Root.AbsoluteSize.X>0 end)
        local Frame,Height=C.Root,C.Root.Size.Y.Offset
        T.Seconds=0.12; T.Fire(); CheckCard(W,C,"120 ms","Error")
        assert(C.Root==Frame and C.Root.Size.Y.Offset==Height and not D._queued)
        W:SetTheme("Light"); W:SetAccent(Color3.fromRGB(55,130,180)); CheckCard(W,C,"120 ms","Error")
    end)
    Test("31 | Hide/show and navigation retain polling source",function()
        local W,M,D=New({"Ping"}); local S,T=Mock(); Replace(M,S); Ready(T)
        W:Hide(); T.Seconds=0.1; T.Fire(); W:Show()
        local Other=W:CreateTab({Name="Other"}); W:SelectTab(Other); W:Minimize(); W:Restore(); W:SelectHomeTab()
        assert(T.Reads==2 and T.Cancels==0 and D:GetCard("Ping"):GetValue()=="100 ms")
    end)
    Test("32 | Removing Ping stops source without affecting FPS",function()
        local _,M,D=New({"FPS","Ping"}); local S,T=Mock(); Replace(M,S); Ready(T)
        Wait(function() return FPS.GetSubscriberCount()==1 end)
        D:RemoveCard("Ping")
        assert(T.Cancels==1 and M:GetState("Ping")==nil and FPS.GetSubscriberCount()==1)
    end)
    Test("33 | Clear stats releases real Ping and FPS sources",function()
        local _,M,D=New({"Ping","FPS"})
        Wait(function() return Ping.GetSubscriberCount()==1 and FPS.GetSubscriberCount()==1 end)
        D:ClearCards("Stats")
        assert(Ping.GetSubscriberCount()==0 and FPS.GetSubscriberCount()==0 and not Ping.IsRunning() and M:GetProviderCount()==0)
    end)
    Test("34 | Removing Home cancels pending source and rejects stale callback",function()
        local W,M,D=New({"Ping"}); local S,T=Mock(); Replace(M,S); Ready(T); local Old=T.Pending.Callback
        W:RemoveTab(W:GetHomeTab()); Old()
        assert(M:IsDestroyed() and D._destroyed and T.Cancels==1 and T.Reads==1)
    end)
    Test("35 | DestroyAll and recreation tear down and restart real sampler",function()
        local _,A=New({"Ping"}); local _,B=New({"Ping"}); Wait(function() return Ping.GetSubscriberCount()==2 end)
        L:DestroyAll(); assert(A:IsDestroyed() and B:IsDestroyed() and Ping.GetSubscriberCount()==0 and not Ping.IsRunning())
        local _,M,D=New({"Ping"}); Wait(function() return Ping.GetSubscriberCount()==1 end)
        assert(M:IsRunning() and Ping.IsRunning() and D:GetCard("Ping")~=nil)
    end)
end
