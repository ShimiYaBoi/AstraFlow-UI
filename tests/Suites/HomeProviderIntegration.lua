-- Stage 12.2.6 | Permanent regression (Modular only; direct provider imports).
return function(Context)
    local Root = game:GetService("ReplicatedStorage"):WaitForChild("AstralFlow")
    local L = Context.Library
    local Providers = Root.Home.Providers
    local Shared = require(Providers.SharedLookup)
    local Identity = require(Providers.Identity)
    local Game = require(Providers.Game)
    local Environment = require(Providers.Environment)
    local Policy = L:GetKeybindConflictPolicy()
    local Image = "rbxassetid://12345" -- mock, not a real player thumbnail
    local function Clear()
        L:DestroyAll(); L:SetKeybindConflictPolicy("Allow"); task.wait()
        assert(L:GetWindowCount() == 0 and L:GetKeybindCount() == 0)
    end
    Context:Defer(function()
        local Ok, Err = xpcall(Clear, debug.traceback)
        L:SetKeybindConflictPolicy(Policy)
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
        error("Home provider integration timed out", 2)
    end
    local function Capture()
        local S = {Active = true, Calls = 0}
        return S, {
            IsActive = function() return S.Active end,
            Publish = function(Value) S.Calls += 1; S.Value = Value; return S.Active end,
            Defer = function() end,
        }
    end
    local function New(Stats, Options)
        local Home = {Stats = Stats, Anonymous = true, ShowAvatar = true}
        for K,V in pairs(Options or {}) do Home[K] = V end
        local W = L:CreateWindow({Title = "Provider integration", Home = Home, FloatingToggle = false,
            Theme = "Dark", Responsive = false, Size = Vector2.new(720, 440), MinSize = Vector2.new(200, 150)})
        local H = assert(W._homeTab)
        return W, assert(H._providers), assert(H._dashboard), H._dashboard._welcome
    end
    local function Replace(M, Key, Start)
        local Apply = assert(M._entries[Key], "Missing " .. Key).Apply
        assert(M:Remove(Key)); assert(M:Register(Key, Start, Apply))
    end
    local function MockGame(M, ReadName, Id)
        Replace(M, "Game", function(C)
            Game.Start(C, {ReadPlaceId = function() return Id or 123 end, LookupName = ReadName})
        end)
    end
    local function MockIdentity(M, Fetch, Id)
        Replace(M, "Identity", function(C)
            Identity.Start(C, false, true, {GetPlayer = function() return {UserId = Id or 9} end, GetThumbnail = Fetch})
        end)
    end
    local function MockExecutor(M, Name, Version)
        Replace(M, "Executor", function(C)
            Environment.Start(C, {IsStudio = function() return false end,
                Lookup = function() return function() return Name, Version end end})
        end)
    end
    local function CheckGame(D, Name, Id)
        local C = D:GetCard("Game")
        assert(C and C:GetValue() == Name and C:GetDetail() == "Place ID: " .. tostring(Id or 123))
    end
    local function Bad() error("Expected mock lookup error") end

    Test("01 | Shared resolver caches a single success", function()
        local N = 0
        local Resolve = Shared.new(function(Id) N += 1; return tostring(Id) end)
        assert(Resolve(7) == "7" and Resolve(7) == "7" and N == 1)
        assert(Resolve(8) == "8" and Resolve(7) == "7" and N == 3)
    end)
    Test("02 | Invalid IDs never reach fetch", function()
        local N = 0; local Resolve = Shared.new(function() N += 1; return "Unexpected" end)
        for _,Id in {0, -1, 0.5, math.huge, 0/0, "123", 9007199254740992} do assert(Resolve(Id) == nil) end
        assert(Resolve(nil) == nil and N == 0)
    end)
    Test("03 | Nil error and empty results are not cached", function()
        local N = 0
        local Resolve = Shared.new(function()
            N += 1
            if N == 1 then return nil elseif N == 2 then error("Expected") elseif N == 3 then return "" end
            return "Recovered"
        end)
        assert(Resolve(7) == nil and Resolve(7) == nil and Resolve(7) == nil)
        assert(Resolve(7) == "Recovered" and Resolve(7) == "Recovered" and N == 4)
    end)
    Test("04 | Same ID concurrent callers share success", function()
        local Calls, Done = 0, 0; local Release = false
        local Resolve = Shared.new(function() Calls += 1; Wait(function() return Release end); return "Shared" end)
        local Results = {}
        for I = 1,3 do task.spawn(function() Results[I] = Resolve(7); Done += 1 end) end
        Wait(function() return Calls >= 1 end); Release = true; Wait(function() return Done == 3 end)
        assert(Calls == 1 and Results[1] == "Shared" and Results[2] == "Shared" and Results[3] == "Shared")
    end)
    Test("05 | Distinct concurrent IDs remain independent", function()
        local Calls, Done = 0, 0; local Release = false
        local Resolve = Shared.new(function(Id) Calls += 1; Wait(function() return Release end); return tostring(Id) end)
        local Results = {}
        for _,Id in {7,8} do task.spawn(function() Results[Id] = Resolve(Id); Done += 1 end) end
        Wait(function() return Calls == 2 end); Release = true; Wait(function() return Done == 2 end)
        assert(Results[7] == "7" and Results[8] == "8")
    end)
    Test("06 | Failed concurrent fetch releases all waiters", function()
        local Calls, Done = 0,0; local Release = false
        local Resolve = Shared.new(function()
            Calls += 1
            if Calls == 1 then Wait(function() return Release end); error("Expected") end
            return "Recovered"
        end)
        for _ = 1,3 do task.spawn(function() assert(Resolve(7) == nil); Done += 1 end) end
        Wait(function() return Calls >= 1 end); Release = true; Wait(function() return Done == 3 end)
        assert(Calls == 1 and Resolve(7) == "Recovered" and Calls == 2)
    end)
    Test("07 | Game and avatar resolve independently even at same ID", function()
        local ReadGame = Game.NewLookup(function() return {Name = "Place"} end)
        local ReadAvatar = Identity.NewLookup(function() return Image,true end)
        local Value,Ready = ReadAvatar(7)
        assert(ReadGame(7) == "Place" and Value == Image and Ready == true)
    end)
    Test("08 | Game retains metadata validation", function()
        local ReadGame = Game.NewLookup(function() return {Name = "Wrong",AssetId = 8} end)
        assert(ReadGame(7) == nil)
        local ReadType = Game.NewLookup(function() return {Name = "Wrong",AssetTypeId = 1} end)
        assert(ReadType(7) == nil)
        local Valid = Game.NewLookup(function() return {Name = "  Place  ",AssetId = 7,AssetTypeId = Enum.AssetType.Place.Value} end)
        assert(Valid(7) == "Place")
    end)
    Test("09 | Ready avatar cached; exact user ID passed", function()
        local N = 0
        local Read = Identity.NewLookup(function(Id) assert(Id == 7); N += 1; return Image,true end)
        local A,B = Read(7); local C,D = Read(7)
        assert(A == Image and B and C == Image and D and N == 1)
    end)
    Test("10 | Unready avatar may retry on a later start", function()
        local N = 0
        local Read = Identity.NewLookup(function() N += 1; return Image,N > 1 end)
        local A,B = Read(7); local C,D = Read(7)
        assert(A == nil and B == false and C == Image and D == true and N == 2)
    end)
    Test("11 | Invalid avatar and lookup errors are not cached", function()
        local N = 0
        local Read = Identity.NewLookup(function()
            N += 1; if N == 1 then error("Expected") elseif N == 2 then return "",true end
            return Image,true
        end)
        assert(Read(7) == nil and Read(7) == nil and Read(7) == Image and N == 3)
    end)
    Test("12 | Avatar cache never crosses user IDs", function()
        local Read = Identity.NewLookup(function(Id) return "rbxassetid://" .. Id,true end)
        assert(Read(7) == "rbxassetid://7" and Read(8) == "rbxassetid://8" and Read(7) == "rbxassetid://7")
    end)
    Test("13 | Anonymous never reads cached identity", function()
        local N = 0; local Read = Identity.NewLookup(function() N += 1; return Image,true end)
        assert(Read(7) == Image)
        local S,C = Capture(); local Access = 0
        Identity.Start(C,true,true,{GetPlayer = function() Access += 1; return {UserId = 7} end,
            GetThumbnail = function(Id) Access += 1; return Read(Id) end})
        assert(S.Calls == 0 and Access == 0 and N == 1)
    end)
    Test("14 | Hidden avatar and invalid user ID skip requests", function()
        local N = 0; local Read = Identity.NewLookup(function() N += 1; return Image,true end)
        local S,C = Capture(); Identity.Start(C,false,false,{GetPlayer = Bad,GetThumbnail = Read})
        assert(S.Calls == 0 and N == 0)
        Identity.Start(C,false,true,{GetPlayer = function() return {UserId = 9007199254740992} end,GetThumbnail = Read})
        assert(S.Calls == 1 and S.Value == nil and N == 0)
    end)
    Test("15 | Identity stale context cannot consume a result", function()
        local S,C = Capture(); local Release,Entered,Done = false,false,false
        local Read = Identity.NewLookup(function() Entered = true; Wait(function() return Release end); return Image,true end)
        task.spawn(function() Identity.Start(C,false,true,{GetPlayer = function() return {UserId = 7} end,GetThumbnail = Read}); Done = true end)
        Wait(function() return Entered end); S.Active = false; Release = true
        Wait(function() return Done end); assert(S.Calls == 0 and Read(7) == Image)
    end)
    Test("16 | Home disabled has no manager", function()
        local W = L:CreateWindow({Title = "No Home",Home = false,FloatingToggle = false})
        assert(W._homeTab == nil and not W:HasHomeTab())
    end)
    Test("17 | Only enabled providers are registered", function()
        local _,M,D = New({"Region","Game","Executor"}, {Anonymous = false})
        assert(M:GetProviderCount() == 4 and M:GetState("Region") ~= nil and D:GetCard("Region") ~= nil)
        assert(M:GetState("Game") and M:GetState("Executor") and M:GetState("Identity"))
    end)
    Test("18 | Empty anonymous Home runs no providers", function()
        local _,M,D = New({})
        assert(M:GetProviderCount() == 0 and M:GetActiveCount() == 0 and #D:GetCards() == 0)
    end)
    Test("19 | All three results route to their own targets", function()
        local _,M,D,B = New({"Game","Executor","Uptime"},{Anonymous = false})
        M:Remove("Uptime"); D:GetCard("Uptime"):SetValue(nil)
        local G,E = D:GetCard("Game"),D:GetCard("Executor")
        MockGame(M,function() return "Mock place" end)
        MockExecutor(M,"Mock runtime","1.2")
        MockIdentity(M,function() return Image,true end)
        Wait(function() return G:GetValue() == "Mock place" and E:GetValue() == "Mock runtime" and B._headshot.Image == Image end)
        CheckGame(D,"Mock place"); assert(E:GetDetail() == "Version: 1.2" and D:GetCard("Game") == G and D:GetCard("Uptime"):GetValue() == nil)
    end)
    Test("20 | Failure in one provider does not affect peers", function()
        local _,M,D,B = New({"Game","Executor"},{Anonymous = false})
        MockGame(M,Bad); MockExecutor(M,"Mock runtime","2"); MockIdentity(M,Bad)
        Wait(function() return D:GetCard("Game"):GetDetail() == "Place ID: 123" and D:GetCard("Executor"):GetValue() == "Mock runtime" and B._headshot.Image == "" and B._placeholder.Visible end)
        assert(D:GetCard("Game"):GetValue() == nil and B._headshot.Image == "" and B._placeholder.Visible)
    end)
    Test("21 | RemoveCard immediately unregisters configured provider", function()
        local _,M,D = New({"Game","Executor"})
        local C = D:GetCard("Game")
        assert(D:RemoveCard("Game") and C:IsDestroyed() and D:GetCard("Game") == nil)
        assert(M:GetProviderCount() == 1 and M:GetState("Game") == nil and M:GetState("Executor") ~= nil)
    end)
    Test("22 | Direct card destruction also unregisters", function()
        local _,M,D = New({"Executor"})
        D:GetCard("Executor"):Destroy()
        assert(M:GetProviderCount() == 0 and M:GetActiveCount() == 0 and D:GetCard("Executor") == nil)
    end)
    Test("23 | Removing unprovided or custom card leaves providers intact", function()
        local _,M,D = New({"Game","Uptime"},{Anonymous = false})
        M:Remove("Uptime"); D:RemoveCard("Uptime"); D:CreateCard("Stats","Identity",{Title = "Custom"}):Destroy()
        assert(M:GetProviderCount() == 2 and M:GetState("Identity") and M:GetState("Game"))
    end)
    Test("24 | Clear stats leaves independent banner provider", function()
        local _,M,D,B = New({"Game","Executor","FPS"},{Anonymous = false})
        MockIdentity(M,function() return Image,true end)
        D:ClearCards("Stats")
        Wait(function() return B._headshot.Image == Image and not D._grid.Visible end)
        assert(M:GetProviderCount() == 1 and M:GetState("Identity") and M:GetState("Game") == nil and M:GetState("Executor") == nil)
    end)
    Test("25 | Removed pending provider rejects stale writes and releases cleanup", function()
        local _,M,D = New({"Game","Executor"})
        local Context; local Cleanups = 0
        Replace(M,"Game",function(C) Context = C; C.Defer(function() Cleanups += 1 end) end)
        Wait(function() return Context ~= nil end)
        assert(D:RemoveCard("Game") and Cleanups == 1)
        assert(not Context.IsActive() and not Context.Publish({Name = "Late",PlaceId = 123}))
        Context.Defer(function() Cleanups += 1 end)
        assert(Cleanups == 2 and M:GetState("Executor") ~= nil)
    end)
    Test("26 | Recreating card does not attach old provider or accept stale result", function()
        local _,M,D = New({"Game"}); local Context
        Replace(M,"Game",function(C) Context = C end)
        Wait(function() return Context ~= nil end); D:RemoveCard("Game")
        local C = D:CreateCard("Stats","Game",{Title = "New Game"})
        assert(M:GetState("Game") == nil and not Context.Publish({Name = "Late",PlaceId = 123}) and C:GetValue() == nil)
    end)
    Test("27 | Hidden window completes lookup without restart", function()
        local W,M,D = New({"Game"}); local Entered,Release = false,false; local Calls = 0
        MockGame(M,function() Calls += 1; Entered = true; Wait(function() return Release end); return "Hidden" end)
        Wait(function() return Entered end); W:Hide(); Release = true
        Wait(function() return D:GetCard("Game"):GetValue() == "Hidden" end)
        W:Show(); task.wait(); CheckGame(D,"Hidden"); assert(Calls == 1 and M:IsRunning())
    end)
    Test("28 | Minimize restore and tab switch retain results", function()
        local W,M,D = New({"Game"}); local Calls = 0
        MockGame(M,function() Calls += 1; return "Stable" end)
        Wait(function() return D:GetCard("Game"):GetValue() == "Stable" end)
        local Other = W:CreateTab({Name = "Other"})
        W:SelectTab(Other); W:Minimize(); W:Restore(); W:SelectHomeTab(); task.wait()
        CheckGame(D,"Stable"); assert(Calls == 1 and M:IsRunning() and W:GetActiveTab() == W:GetHomeTab())
    end)
    Test("29 | Theme and resize do not restart providers or recreate cards", function()
        local W,M,D = New({"Game","Executor"}); local Calls = 0; local G = D:GetCard("Game")
        MockGame(M,function() Calls += 1; return "Stable" end)
        Wait(function() return G:GetValue() == "Stable" end)
        W:SetTheme("Light"); W:SetAccent(Color3.fromRGB(50,130,170)); W:SetSize(Vector2.new(500,440)); task.wait()
        CheckGame(D,"Stable"); assert(Calls == 1 and D:GetCard("Game") == G and G.Root.Icon.ImageColor3 == W:GetPalette().Accent)
    end)
    Test("30 | Direct dashboard disposal invalidates provider before GUI teardown", function()
        local _,M,D = New({"Game"}); local Context; local Cleaned = false
        Replace(M,"Game",function(C) Context = C; C.Defer(function() assert(D.Root.Parent ~= nil); Cleaned = true end) end)
        Wait(function() return Context ~= nil end)
        D:Destroy()
        assert(Cleaned and M:IsDestroyed() and not Context.IsActive() and D._destroyed and #D._connections == 0)
        assert(D._onCardRemoved == nil and D._onDispose == nil)
    end)
    Test("31 | Direct Home tab destruction disposes everything", function()
        local W,M,D = New({"Game","Executor"})
        W:GetHomeTab():Destroy()
        assert(not W:HasHomeTab() and M:IsDestroyed() and D._destroyed and M:GetActiveCount() == 0)
    end)
    Test("32 | ClearTabs disposes Home manager", function()
        local W,M,D = New({"Game"})
        W:CreateTab({Name = "Other"}); W:ClearTabs()
        assert(not W:HasHomeTab() and W:GetTabCount() == 0 and M:IsDestroyed() and D._destroyed)
    end)
    Test("33 | Closing a shared game lookup owner preserves surviving window", function()
        local W,M = New({"Game"}); local _,N,D = New({"Game"})
        local Calls = 0; local Release = false
        local Read = Game.NewLookup(function() Calls += 1; Wait(function() return Release end); return {Name = "Shared place"} end)
        MockGame(M,Read); MockGame(N,Read)
        Wait(function() return Calls == 1 and D:GetCard("Game"):GetDetail() == "Place ID: 123" end)
        W:Close(); Release = true
        Wait(function() return D:GetCard("Game"):GetValue() == "Shared place" end)
        assert(M:IsDestroyed() and not N:IsDestroyed() and Calls == 1)
    end)
    Test("34 | Two normal windows share headshot; anonymous window stays generic", function()
        local W,M,_,A = New({}, {Anonymous = false}); local _,N,_,B = New({}, {Anonymous = false})
        local _,P,_,Private = New({})
        local Calls = 0; local Release = false
        local Read = Identity.NewLookup(function() Calls += 1; Wait(function() return Release end); return Image,true end)
        MockIdentity(M,Read); MockIdentity(N,Read)
        Wait(function() return Calls == 1 and N:GetState("Identity") == "Active" end)
        W:Close(); Release = true; Wait(function() return B._headshot.Image == Image end)
        assert(M:IsDestroyed() and A._destroyed and Calls == 1 and P:GetState("Identity") == nil)
        assert(Private.Root.Welcome.Text == "Hello, Anonymous" and Private._headshot.Image == "" and Private._placeholder.Visible)
    end)
    Test("35 | DestroyAll and recreate reject old contexts", function()
        local _,M = New({"Game"}); local _,N = New({"Executor"}); local Old
        Replace(M,"Game",function(C) Old = C end); Wait(function() return Old ~= nil end)
        L:DestroyAll(); assert(M:IsDestroyed() and N:IsDestroyed() and not Old.IsActive())
        local _,P,D = New({"Game"}); MockGame(P,function() return "New session" end)
        Wait(function() return D:GetCard("Game"):GetValue() == "New session" end)
        assert(not Old.Publish({Name = "Late",PlaceId = 999}) and not P:IsDestroyed())
        CheckGame(D,"New session")
    end)
end
