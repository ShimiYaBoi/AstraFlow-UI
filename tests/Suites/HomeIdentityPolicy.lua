-- Stage 12.7.7 | Permanent Modular-only regression; 25 previously verified focused cases.
return function(Context)
    local Root=game:GetService("ReplicatedStorage"):WaitForChild("AstralFlow")
    local L=Context.Library
    local Identity=require(Root.Home.Providers.Identity)
    local Region=require(Root.Home.Providers.Region)
    local Time=require(Root.Home.Providers.Time)
    local OriginalStart,OriginalRegion=Identity.Start,Region.Start
    local Policy=L:GetKeybindConflictPolicy()
    local Image="rbxassetid://12345" -- Mock result only; never used in production.
    local Starts,Contexts,Regions
    local function Wait(F)
        local Deadline=os.clock()+6
        repeat task.wait(); if F() then return end until os.clock()>=Deadline
        error("Identity policy verification timed out",2)
    end
    local function Clear()
        L:DestroyAll(); L:SetKeybindConflictPolicy("Allow")
        Wait(function() return L:GetWindowCount()==0 and L:GetKeybindCount()==0 and Time.GetSubscriberCount()==0 end)
    end
    Context:Defer(function()
        local Ok,Err=xpcall(Clear,debug.traceback)
        Identity.Start,Region.Start=OriginalStart,OriginalRegion
        L:SetKeybindConflictPolicy(Policy)
        if not Ok then error(Err,0) end
    end)
    local function Test(Name,Run)
        Context:Test(Name,function()
            local Ok,Err=xpcall(function()
                Clear()
                Starts,Contexts,Regions=0,{},{}
                Identity.Start=function(C,A,S)
                    Starts+=1; table.insert(Contexts,{Context=C,Anonymous=A,ShowAvatar=S})
                    C.Publish(Image)
                end
                Region.Start=function(C,Mode)
                    table.insert(Regions,Mode); C.Publish({Kind="Player",Code="US"})
                end
                Run()
            end,debug.traceback)
            local Clean,CleanupErr=xpcall(Clear,debug.traceback)
            Identity.Start,Region.Start=OriginalStart,OriginalRegion
            if not Ok then error(Err,0) end
            if not Clean then error(CleanupErr,0) end
        end)
    end
    local function New(Home,Extra)
        local C={Title="Identity policy test",Home=Home,Loading=false,FloatingToggle=false,
            Size=Vector2.new(720,440),MinSize=Vector2.new(200,150),Responsive=false}
        for K,V in pairs(Extra or {}) do C[K]=V end
        local W=L:CreateWindow(C); local H=W._homeTab
        return W,H and H._dashboard._welcome,H and H._providers,H
    end
    local function Check(W,A,S)
        local C=W:GetHomeConfig()
        assert(C.Anonymous==A and C.ShowAvatar==S,"Privacy config changed")
    end
    local function Hidden(B)
        assert(B._headshot.Image=="" and not B._headshot.Visible)
    end
    local function Anonymous(B,Prefix)
        assert(B.Root.Welcome.Text==(Prefix or "Hello, ").."Anonymous")
        Hidden(B)
    end
    local function Named(B,Prefix)
        assert(B.Root.Welcome.Text==(Prefix or "Hello, ")..Identity.GetName(false))
    end
    local function Reject(F) assert(not pcall(F),"Expected validation rejection") end

    Test("01 | Default privacy configuration",function()
        local W,B,M=New({Stats={}})
        Check(W,false,true); Named(B)
        Wait(function() return Starts==1 and B._headshot.Image==Image end)
        assert(M:GetProviderCount()==1 and Contexts[1].Anonymous==false and Contexts[1].ShowAvatar==true)
    end)
    Test("02 | Anonymous shows a generic avatar without a provider",function()
        local W,B,M=New({Anonymous=true,Stats={}})
        Check(W,true,true); Anonymous(B); task.wait()
        assert(Starts==0 and M:GetState("Identity")==nil and B._placeholder.Visible)
    end)
    Test("03 | Avatar disabled keeps the actual name without a provider",function()
        local W,B,M=New({ShowAvatar=false,Stats={}})
        Check(W,false,false); Named(B); Hidden(B); task.wait()
        assert(Starts==0 and M:GetState("Identity")==nil and not B._avatar.Visible)
    end)
    Test("04 | Anonymous and avatar disabled together",function()
        local W,B,M=New({Anonymous=true,ShowAvatar=false,Stats={}})
        Check(W,true,false); Anonymous(B); task.wait()
        assert(Starts==0 and M:GetProviderCount()==0 and not B._avatar.Visible)
    end)
    Test("05 | Legacy HomeTab configuration retains both flags",function()
        local W,B=New(nil,{HomeTab={Anonymous=true,ShowAvatar=false,Stats={}}})
        Check(W,true,false); Anonymous(B)
    end)
    Test("06 | No public identity mutation or dedicated getter methods",function()
        local W=New({Anonymous=true,Stats={}})
        for _,K in {"SetAnonymous","GetAnonymous","IsAnonymous","SetShowAvatar","GetShowAvatar",
            "SetHomeAnonymous","GetHomeAnonymous","IsHomeAnonymous","SetHomeShowAvatar","GetHomeShowAvatar",
            "SetHomeAvatar","GetHomeAvatar","SetHomeAvatarVisible","IsHomeAvatarVisible"} do
            assert(W[K]==nil,"Unexpected public method: "..K)
        end
    end)
    Test("07 | Caller config changes cannot unmask anonymous identity",function()
        local C={Anonymous=true,ShowAvatar=true,Stats={}}
        local W,B,M=New(C); C.Anonymous=false; C.ShowAvatar=false
        Check(W,true,true); Anonymous(B); task.wait(); assert(Starts==0 and M:GetProviderCount()==0)
    end)
    Test("08 | Snapshot edits cannot alter privacy",function()
        local W,B=New({Anonymous=true,ShowAvatar=false,Stats={}})
        local C=W:GetHomeConfig(); C.Anonymous=false; C.ShowAvatar=true
        Check(W,true,false); Anonymous(B); assert(not B._avatar.Visible)
    end)
    Test("09 | Private metadata setter rejects Anonymous",function()
        local W,B,M=New({Anonymous=true,Stats={}})
        Reject(function() W:_setHomeOption("Anonymous","false") end)
        Reject(function() W:_setHomeOption("Anonymous",false) end)
        Check(W,true,true); Anonymous(B); assert(M:GetProviderCount()==0)
    end)
    Test("10 | Private metadata setter rejects ShowAvatar",function()
        local W,B=New({Anonymous=false,ShowAvatar=false,Stats={}})
        Reject(function() W:_setHomeOption("ShowAvatar","true") end)
        Reject(function() W:_setHomeOption("ShowAvatar",true) end)
        Check(W,false,false); Named(B); assert(not B._avatar.Visible)
    end)
    Test("11 | Private getter only returns approved metadata",function()
        local W=New({Anonymous=true,Stats={}})
        for _,Key in {"Anonymous","ShowAvatar","RegionMode","Stats","Pages","Unknown"} do
            assert(W:_getHomeOption(Key)==nil)
        end
        assert(W:_getHomeOption("Name")=="Home" and W:_getHomeOption("Welcome")=="Hello, ")
    end)
    Test("12 | Unapproved option keys rejected atomically",function()
        local W,B=New({Anonymous=true,Stats={}})
        for _,Key in {"RegionMode","Stats","Pages","Unknown",123,false,{}} do
            Reject(function() W:_setHomeOption(Key,"x") end)
        end
        Reject(function() W:_setHomeOption(nil,"x") end)
        Check(W,true,true); Anonymous(B); assert(#W:GetVisibleHomeStats()==0)
    end)
    Test("13 | All seven approved metadata APIs remain functional",function()
        local W,B=New({Anonymous=true,Stats={}})
        local Pairs={{"Name","Dashboard"},{"Description","Session 2"},{"Icon","info"},
            {"Welcome","Welcome, "},{"Greeting","Private session"},{"SectionName","Stats"},{"TimeFormat","%H:%M:%S"}}
        for _,P in Pairs do assert(W["SetHome"..P[1]](W,P[2])); assert(W["GetHome"..P[1]](W)==P[2]) end
        Check(W,true,true); Anonymous(B,"Welcome, "); assert(B.Root.Greeting.Text=="Private session")
    end)
    Test("14 | Normal identity arguments captured at construction",function()
        local C={Anonymous=false,ShowAvatar=true,Stats={}}
        local W,B=New(C); C.Anonymous=true; C.ShowAvatar=false
        local S=W:GetHomeConfig(); S.Anonymous=true; S.ShowAvatar=false
        Wait(function() return Starts==1 and B._headshot.Image==Image end)
        assert(not Contexts[1].Anonymous and Contexts[1].ShowAvatar); Check(W,false,true)
    end)
    Test("15 | Anonymous rejects unexpected avatar payload",function()
        local W,B=New({Anonymous=true,Stats={}})
        B:_setAvatar(Image); Anonymous(B); assert(B._placeholder.Visible)
    end)
    Test("16 | Disabled avatar rejects unexpected payload",function()
        local W,B=New({ShowAvatar=false,Stats={}})
        B:_setAvatar(Image); Hidden(B); assert(not B._avatar.Visible)
    end)
    Test("17 | Identity is not a public stat",function()
        local W,B,M=New({Anonymous=true,Stats={}})
        Reject(function() W:SetHomeStatVisible("Identity",true) end)
        assert(not W:IsHomeStatVisible("Identity") and M:GetProviderCount()==0); Anonymous(B)
    end)
    Test("18 | Anonymous keeps player region provider and value",function()
        local W,B,M,H=New({Anonymous=true,Stats={"Region"}})
        local Card=H._dashboard:GetCard("Region")
        local Label,Value,Detail=Region.DescribeResult({Kind="Player",Code="US"},"Player")
        Wait(function() return #Regions==1 and Card:GetValue()==Value and Card:GetDetail()==Detail end)
        assert(Regions[1]=="Player" and Card:GetTitle()==Label and Card:GetValue()==Value and Card:GetDetail()==Detail)
        assert(Starts==0 and M:GetProviderCount()==1); Anonymous(B)
    end)
    Test("19 | Region can be hidden and restored without changing anonymity",function()
        local W,B,M,H=New({Anonymous=true,Stats={"Region"}})
        Wait(function() return #Regions==1 end)
        assert(W:SetHomeStatVisible("Region",false) and W:SetHomeStatVisible("Region",true))
        Wait(function() return #Regions==2 end)
        assert(Regions[2]=="Player" and M:GetProviderCount()==1 and Starts==0)
        Check(W,true,true); Anonymous(B)
    end)
    Test("20 | Stat visibility does not restart normal identity",function()
        local W,B,M=New({Stats={"Time"}})
        Wait(function() return Starts==1 and B._headshot.Image==Image end)
        assert(W:SetHomeStatVisible("Time",false) and W:SetHomeStatVisible("Time",true))
        task.wait(); assert(Starts==1 and M:GetProviderCount()==2 and B._headshot.Image==Image)
    end)
    Test("21 | Theme and accent never reveal anonymous headshot",function()
        local W,B=New({Anonymous=true,Stats={}})
        W:SetTheme("Light"); W:SetAccent(Color3.fromRGB(40,150,120)); Anonymous(B)
        Check(W,true,true); assert(B._placeholder.ImageColor3==W:GetPalette().Accent)
    end)
    Test("22 | Tab and window visibility preserve constructor policy",function()
        local W,B,M=New({Anonymous=true,ShowAvatar=false,Stats={}})
        local T=W:Tab({Name="Other"}); W:SelectTab(T); W:Hide(); W:Show(); W:SelectHomeTab()
        Check(W,true,false); Anonymous(B); assert(M:GetProviderCount()==0 and not B._avatar.Visible)
    end)
    Test("23 | Normal and anonymous windows are isolated",function()
        local W,B=New({Stats={}})
        local X,A,M=New({Anonymous=true,Stats={}})
        Wait(function() return Starts==1 and B._headshot.Image==Image end)
        Anonymous(A); assert(M:GetProviderCount()==0); Check(X,true,true); Check(W,false,true)
        W:Close(); Anonymous(A); assert(X:HasHomeTab())
    end)
    Test("24 | Removed Home rejects identity and late provider results",function()
        local W,B,M=New({Stats={}})
        Wait(function() return Starts==1 and B._headshot.Image==Image end)
        local C=Contexts[1].Context; assert(W:RemoveTab(W:GetHomeTab()))
        assert(M:IsDestroyed() and not C.IsActive() and not C.Publish(Image))
        assert(W:GetHomeConfig()==nil and W:_getHomeOption("Anonymous")==nil)
        assert(W:_setHomeOption("Anonymous","false")==false)
        B:_setAvatar(Image); Hidden(B)
    end)
    Test("25 | Invalid privacy flags rejected before window registration",function()
        local Count,Keys=L:GetWindowCount(),L:GetKeybindCount()
        for _,Bad in {"true",0,{},function() end} do
            Reject(function() New({Stats={},Anonymous=Bad}) end)
            Reject(function() New({Stats={},ShowAvatar=Bad}) end)
        end
        assert(L:GetWindowCount()==Count and L:GetKeybindCount()==Keys and Starts==0)
    end)
end
