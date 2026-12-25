-- Stage 12.2.6 | Permanent regression (Modular only; direct provider imports).
return function(Context)
    local Root = game:GetService("ReplicatedStorage"):WaitForChild("AstralFlow")
    local L = Context.Library
    local Game = require(Root.Home.Providers.Game)
    local previousPolicy = L:GetKeybindConflictPolicy()
    local function Clear()
        L:DestroyAll(); L:SetKeybindConflictPolicy("Allow"); task.wait()
        assert(L:GetWindowCount() == 0)
    end
    Context:Defer(function()
        local Ok, Err = xpcall(Clear, debug.traceback)
        L:SetKeybindConflictPolicy(previousPolicy)
        if not Ok then error(Err, 0) end
    end)
    local function Test(Name, Run)
        Context:Test(Name, function()
            local Ok, Err = xpcall(function() Clear(); Run() end, debug.traceback)
            local Clean, CleanupErr = xpcall(Clear, debug.traceback)
            if not Ok then error(Err, 0) end
            if not Clean then error(CleanupErr, 0) end
        end)
    end
    local function Wait(F)
        local Deadline = os.clock() + 5
        repeat task.wait(); if F() then return end until os.clock() >= Deadline
        error("Game provider timed out", 2)
    end
    local function Capture()
        local S = {Active = true, Results = {}}
        return S, {
            IsActive = function() return S.Active end,
            Publish = function(R) table.insert(S.Results, R); return S.Active end,
            Defer = function() end,
        }
    end
    local function Deps(Id, Name)
        return {ReadPlaceId = function() return Id end, LookupName = function() return Name end}
    end
    local function Run(Id, Name)
        local S, C = Capture(); Game.Start(C, Deps(Id, Name)); return S.Results
    end
    local function New(Stats, Anonymous)
        local W = L:CreateWindow({Title = "Game test", Home = {Stats = Stats, Anonymous = Anonymous ~= false, ShowAvatar = false},
            FloatingToggle = false, Theme = "Dark", Responsive = false, Size = Vector2.new(720, 440)})
        local H = W._homeTab
        assert(H and H._providers)
        return W, H._providers, H._dashboard
    end
    local function Replace(M, D)
        local Entry = assert(M._entries.Game)
        local Apply = Entry.Apply
        assert(M:Remove("Game"))
        assert(M:Register("Game", function(C) Game.Start(C, D) end, Apply))
    end
    local function Bad() error("Expected failure") end

    Test("01 | ID published before name", function()
        local R = Run(123, "Example"); assert(#R == 2 and R[1].PlaceId == 123 and R[1].Name == nil and R[2].Name == "Example" and R[2].PlaceId == 123)
    end)
    Test("02 | Missing ID skips metadata", function()
        local S,C = Capture(); local N = 0
        Game.Start(C,{ReadPlaceId=function() return nil end,LookupName=function() N += 1 end})
        assert(N == 0 and #S.Results == 1 and next(S.Results[1]) == nil)
    end)
    Test("03 | Zero ID rejected", function() assert(next(Run(0,"Bad")[1]) == nil) end)
    Test("04 | Invalid numeric IDs rejected", function()
        for _, Id in {-1, 1.5, math.huge, 0/0, 9007199254740992} do assert(next(Run(Id,"Bad")[1]) == nil) end
    end)
    Test("05 | Non-numeric ID rejected", function() assert(next(Run("123","Bad")[1]) == nil) end)
    Test("06 | ID reader error contained", function()
        local S,C = Capture(); Game.Start(C,{ReadPlaceId=Bad,LookupName=Bad}); assert(#S.Results == 1 and next(S.Results[1]) == nil)
    end)
    Test("07 | Name lookup failure retains ID", function()
        local S,C = Capture(); Game.Start(C,{ReadPlaceId=function() return 123 end,LookupName=Bad}); assert(#S.Results == 1 and S.Results[1].PlaceId == 123)
    end)
    Test("08 | Nil or malformed names retain ID", function()
        assert(#Run(123,nil) == 1)
        for _, Name in {false, 123, {}, "", "  ", "a\0b", string.rep("x",513), string.char(255)} do assert(#Run(123,Name) == 1) end
    end)
    Test("09 | Trim and Unicode", function() assert(Run(123,"  Café  ")[2].Name == "Café") end)
    Test("10 | Inactive context never reads ID", function()
        local S,C = Capture(); S.Active=false; local N=0
        Game.Start(C,{ReadPlaceId=function() N+=1; return 123 end,LookupName=Bad}); assert(N==0 and #S.Results==0)
    end)
    Test("11 | Stop after reading ID suppresses result", function()
        local S,C=Capture(); Game.Start(C,{ReadPlaceId=function() S.Active=false; return 123 end,LookupName=Bad}); assert(#S.Results==0)
    end)
    Test("12 | Stop in initial sink prevents lookup", function()
        local S,C=Capture(); local N=0
        C.Publish=function(R) table.insert(S.Results,R); S.Active=false; return false end
        Game.Start(C,{ReadPlaceId=function() return 123 end,LookupName=function() N+=1; return "Late" end})
        assert(N==0 and #S.Results==1)
    end)
    Test("13 | Yielding lookup cannot publish after teardown", function()
        local S,C=Capture(); local Entered,Release,Done=false,false,false
        task.spawn(function()
            Game.Start(C,{ReadPlaceId=function() return 123 end,LookupName=function() Entered=true; Wait(function() return Release end); return "Late" end}); Done=true
        end)
        Wait(function() return Entered end); S.Active=false; Release=true; Wait(function() return Done end)
        assert(#S.Results==1 and S.Results[1].Name==nil)
    end)
    Test("14 | Lookup passes exact place ID", function()
        local S,C=Capture(); Game.Start(C,{ReadPlaceId=function() return 1234567890123 end,LookupName=function(Id) assert(Id==1234567890123); return "Exact" end})
        assert(S.Results[2].Name=="Exact")
    end)
    Test("15 | Cache successful result", function()
        local N=0; local Lookup=Game.NewLookup(function(Id) N+=1; return {Name="Place",AssetId=Id,AssetTypeId=Enum.AssetType.Place.Value} end)
        assert(Lookup(123)=="Place" and Lookup(123)=="Place" and N==1)
    end)
    Test("16 | Cache isolated by ID", function()
        local Lookup=Game.NewLookup(function(Id) return {Name=tostring(Id)} end)
        assert(Lookup(123)=="123" and Lookup(456)=="456" and Lookup(123)=="123")
    end)
    Test("17 | Failure not cached", function()
        local N=0; local Lookup=Game.NewLookup(function() N+=1; if N==1 then error("Expected") end; return {Name="Recovered"} end)
        assert(Lookup(123)==nil and Lookup(123)=="Recovered" and Lookup(123)=="Recovered" and N==2)
    end)
    Test("18 | Wrong asset ID or type rejected", function()
        assert(Game.NewLookup(function() return {Name="Wrong",AssetId=456} end)(123)==nil)
        assert(Game.NewLookup(function() return {Name="Wrong",AssetTypeId=1} end)(123)==nil)
    end)
    Test("19 | Invalid metadata not cached", function()
        local N=0; local Lookup=Game.NewLookup(function() N+=1; return if N==1 then false else {Name="Valid"} end)
        assert(Lookup(123)==nil and Lookup(123)=="Valid" and N==2)
    end)
    Test("20 | Concurrent same ID shares lookup", function()
        local N,Done=0,0; local Release=false; local Results={}
        local Lookup=Game.NewLookup(function() N+=1; Wait(function() return Release end); return {Name="Shared"} end)
        for I=1,3 do task.spawn(function() Results[I]=Lookup(123); Done+=1 end) end
        Wait(function() return N>=1 end); Release=true; Wait(function() return Done==3 end)
        assert(N==1 and Results[1]=="Shared" and Results[2]=="Shared" and Results[3]=="Shared")
    end)
    Test("21 | Concurrent failure releases waiters and allows later retry", function()
        local N,Done=0,0; local Release=false
        local Lookup=Game.NewLookup(function() N+=1; if N==1 then Wait(function() return Release end); error("Expected") end; return {Name="Retry"} end)
        for _=1,2 do task.spawn(function() local R=Lookup(123); assert(R==nil); Done+=1 end) end
        Wait(function() return N>=1 end); Release=true; Wait(function() return Done==2 end)
        assert(N==1 and Lookup(123)=="Retry" and N==2)
    end)
    Test("22 | Omitted Game has no provider", function()
        local _,M,D=New({"FPS"}); assert(M:GetState("Game")==nil and D:GetCard("Game")==nil)
    end)
    Test("23 | Game registers alongside Executor in anonymous mode", function()
        local _,M=New({"Game","Executor"}); assert(M:GetProviderCount()==2 and M:GetState("Game")~=nil and M:GetState("Executor")~=nil and M:GetState("Identity")==nil)
    end)
    Test("24 | Mock result updates existing card and detail", function()
        local _,M,D=New({"Game"}); local C=D:GetCard("Game"); local R=C.Root
        Replace(M,Deps(123,"Mock place")); Wait(function() return C:GetValue()=="Mock place" end)
        assert(C:GetDetail()=="Place ID: 123" and C.Root==R and D:GetCard("Game")==C)
    end)
    Test("25 | Failed name lookup keeps visible ID", function()
        local _,M,D=New({"Game"}); local C=D:GetCard("Game")
        Replace(M,{ReadPlaceId=function() return 987 end,LookupName=Bad})
        Wait(function() return C:GetDetail()=="Place ID: 987" end); assert(C:GetValue()==nil and C.Root.Value.Text=="Unavailable")
    end)
    Test("26 | Missing ID clears prior metadata", function()
        local _,M,D=New({"Game"}); local C=D:GetCard("Game"); C:SetValue("Old"); C:SetDetail("Old")
        Replace(M,Deps(nil,nil)); Wait(function() return C:GetDetail()==nil and C:GetValue()==nil end)
    end)
    Test("27 | Large ID displays without scientific notation", function()
        local _,M,D=New({"Game"}); Replace(M,Deps(1234567890123,"Mock")); local C=D:GetCard("Game")
        Wait(function() return C:GetValue()=="Mock" end); assert(C:GetDetail()=="Place ID: 1234567890123")
    end)
    Test("28 | Detail expands paired row; theme retains metadata", function()
        local W,M,D=New({"Game","FPS"}); Replace(M,Deps(123,"Mock")); local A,B=D:GetCard("Game"),D:GetCard("FPS")
        Wait(function() return A:GetValue()=="Mock" and A.Root.Size.Y.Offset==73 and B.Root.Size.Y.Offset==73 end)
        W:SetTheme("Light"); assert(A:GetValue()=="Mock" and A:GetDetail()=="Place ID: 123")
    end)
    Test("29 | Windows hold independent results and disposal", function()
        local W,M,D=New({"Game"}); local _,N,E=New({"Game"})
        Replace(M,Deps(123,"One")); Replace(N,Deps(456,"Two"))
        Wait(function() return D:GetCard("Game"):GetValue()=="One" and E:GetCard("Game"):GetValue()=="Two" end)
        W:Close(); assert(M:IsDestroyed() and E:GetCard("Game"):GetDetail()=="Place ID: 456")
    end)
    Test("30 | Removing Home invalidates yielding lookup", function()
        local W,M,D=New({"Game"}); local Entered,Release,Done=false,false,false
        Replace(M,{ReadPlaceId=function() return 123 end,LookupName=function() Entered=true; Wait(function() return Release end); Done=true; return "Late" end})
        Wait(function() return Entered end); W:RemoveTab(W:GetHomeTab()); assert(M:IsDestroyed() and D._destroyed)
        Release=true; Wait(function() return Done end); task.wait(); assert(M:IsDestroyed())
    end)
end
