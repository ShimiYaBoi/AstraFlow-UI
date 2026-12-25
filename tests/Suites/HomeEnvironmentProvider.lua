-- Stage 12.2.6 | Permanent regression (Modular only; direct provider imports).
return function(Context)
    local RS = game:GetService("ReplicatedStorage")
    local Root = RS:WaitForChild("AstralFlow")
    local L = Context.Library
    local Environment = require(Root.Home.Providers.Environment)
    local Policy = L:GetKeybindConflictPolicy()
    local function Clear()
        L:DestroyAll()
        L:SetKeybindConflictPolicy("Allow")
        task.wait()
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
        local Deadline = os.clock() + 3
        repeat task.wait(); if F() then return end until os.clock() >= Deadline
        error("Environment provider timed out", 2)
    end
    local function Deps(Studio, Globals)
        return {
            IsStudio = function() return Studio end,
            Lookup = function(Key) return (Globals or {})[Key] end,
        }
    end
    local function Resolve(Globals)
        return Environment.Resolve(Deps(false, Globals))
    end
    local function Named(Value)
        return function() return Value end
    end
    local function New(Home)
        return L:CreateWindow({Title = "Environment provider test", Home = Home, FloatingToggle = false,
            Theme = "Dark", Size = Vector2.new(720, 440)})
    end
    local function Fixture(Home)
        local W = New(Home)
        assert(W._homeTab and W._homeTab._providers, "Home manager missing; synchronize HomeTab.lua")
        return W, W._homeTab._providers, W._homeTab._dashboard
    end

    Test("01 | Studio priority skips optional host lookup", function()
        local Lookups = 0
        local Result = Environment.Resolve({IsStudio = function() return true end,
            Lookup = function() Lookups += 1; error("Must not query host") end})
        assert(Result == "Roblox Studio" and Lookups == 0)
    end)
    Test("02 | Missing detectors give generic Roblox Client fallback", function()
        assert(Resolve({}) == "Roblox Client")
    end)
    Test("03 | Primary optional detector supplies name", function()
        assert(Resolve({identifyexecutor = Named("Mock Host")}) == "Mock Host")
    end)
    Test("04 | Primary success skips secondary detector", function()
        local Keys = {}
        local Result = Environment.Resolve({IsStudio = function() return false end, Lookup = function(Key)
            table.insert(Keys, Key)
            if Key == "identifyexecutor" then return Named("Primary") end
            error("Unexpected fallback")
        end})
        assert(Result == "Primary" and #Keys == 1 and Keys[1] == "identifyexecutor")
    end)
    Test("05 | Outer whitespace trimmed", function()
        assert(Resolve({identifyexecutor = Named("  Mock Host  ")}) == "Mock Host")
    end)
    Test("06 | Primary detector name and version are preserved", function()
        local Name, Version = Resolve({identifyexecutor = function() return "Mock Host", "1.2.3" end})
        assert(Name == "Mock Host" and Version == "1.2.3")
    end)
    Test("07 | Missing primary falls back to secondary", function()
        assert(Resolve({getexecutorname = Named("Fallback")}) == "Fallback")
    end)
    Test("08 | Invalid primary result falls back", function()
        assert(Resolve({identifyexecutor = Named(" "), getexecutorname = Named("Fallback")}) == "Fallback")
    end)
    Test("09 | Throwing primary falls back", function()
        assert(Resolve({identifyexecutor = function() error("Expected") end, getexecutorname = Named("Fallback")}) == "Fallback")
    end)
    Test("10 | Failed detector does not fabricate client label", function()
        assert(Resolve({identifyexecutor = function() error("Expected") end}) == nil)
        assert(Resolve({getexecutorname = false}) == nil)
    end)
    Test("11 | Non-string or blank detector results rejected", function()
        for _, Invalid in {false, 12, {}, "", "   ", Vector2.zero} do
            assert(Resolve({identifyexecutor = Named(Invalid)}) == nil)
        end
        assert(Resolve({identifyexecutor = function() return nil end}) == nil)
    end)
    Test("12 | Non-function primary can recover through fallback", function()
        assert(Resolve({identifyexecutor = true, getexecutorname = Named("Fallback")}) == "Fallback")
    end)
    Test("13 | Internal control characters rejected", function()
        assert(Resolve({identifyexecutor = Named("Mock\nHost")}) == nil)
        assert(Resolve({identifyexecutor = Named("Mock" .. string.char(0) .. "Host")}) == nil)
    end)
    Test("14 | Bounded names accepted, oversized rejected", function()
        assert(Resolve({identifyexecutor = Named(string.rep("A", 128))}) == string.rep("A", 128))
        assert(Resolve({identifyexecutor = Named(string.rep("A", 129))}) == nil)
    end)
    Test("15 | Unicode supported, malformed UTF-8 rejected", function()
        assert(Resolve({identifyexecutor = Named("测试 Host")}) == "测试 Host")
        assert(Resolve({identifyexecutor = Named(string.char(255))}) == nil)
    end)
    Test("16 | Lookup exception can recover through fallback", function()
        local Result = Environment.Resolve({IsStudio = function() return false end, Lookup = function(Key)
            if Key == "identifyexecutor" then error("Expected") end
            return Named("Fallback")
        end})
        assert(Result == "Fallback")
    end)
    Test("17 | Lookup errors without valid fallback give unavailable", function()
        local Result = Environment.Resolve({IsStudio = function() return false end, Lookup = function() error("Expected") end})
        assert(Result == nil)
    end)
    Test("18 | Studio probe errors return unavailable", function()
        local Lookups = 0
        local Result = Environment.Resolve({IsStudio = function() error("Expected") end,
            Lookup = function() Lookups += 1; return Named("Mock") end})
        assert(Result == nil and Lookups == 0)
    end)
    Test("19 | Malformed Studio probe does not guess identity", function()
        local Lookups = 0
        local Result = Environment.Resolve({IsStudio = function() return "false" end,
            Lookup = function() Lookups += 1 end})
        assert(Result == nil and Lookups == 0)
    end)
    Test("20 | Only named host detectors are inspected", function()
        local Keys = {}
        local Result = Environment.Resolve({IsStudio = function() return false end, Lookup = function(Key)
            table.insert(Keys, Key)
            return nil
        end})
        assert(Result == "Roblox Client" and #Keys == 2)
        assert(Keys[1] == "identifyexecutor" and Keys[2] == "getexecutorname")
    end)
    Test("21 | Start publishes one result without polling", function()
        local Values, Probes = {}, 0
        local C = {IsActive = function() return true end, Publish = function(Value)
            table.insert(Values, Value); return true
        end, Defer = function() error("No cleanup expected") end}
        Environment.Start(C, {IsStudio = function() Probes += 1; return true end, Lookup = function() error("Unexpected") end})
        task.wait(); task.wait()
        assert(#Values == 1 and Values[1].Name == "Roblox Studio" and Values[1].Version == nil and Probes == 1)
    end)
    Test("22 | Inactive context skips resolution entirely", function()
        local Calls = 0
        Environment.Start({IsActive = function() return false end, Publish = function() Calls += 1; return false end,
            Defer = function() end}, {IsStudio = function() Calls += 1; return false end,
            Lookup = function() Calls += 1 end})
        assert(Calls == 0)
    end)
    Test("23 | Context invalidated during resolution suppresses late result", function()
        local Active, Published, Began, Finished, Release = true, 0, false, false, false
        task.spawn(function()
            Environment.Start({IsActive = function() return Active end,
                Publish = function() Published += 1; return true end, Defer = function() end},
                {IsStudio = function()
                    Began = true
                    local Deadline = os.clock() + 3
                    repeat task.wait() until Release or os.clock() >= Deadline
                    return true
                end, Lookup = function() return nil end})
            Finished = true
        end)
        Wait(function() return Began end); Active = false; Release = true
        Wait(function() return Finished end); assert(Published == 0)
    end)
    Test("24 | Home disabled or Executor omitted does not register provider", function()
        local A = New(false); assert(A._homeTab == nil)
        local _, M, D = Fixture({Stats = {"Game"}, Anonymous = true})
        assert(M:GetState("Executor") == nil and M:GetProviderCount() == 1 and D:GetCard("Executor") == nil)
        local _, N, E = Fixture({Stats = {}, Anonymous = true})
        assert(N:GetProviderCount() == 0 and #E:GetCards() == 0)
    end)
    Test("25 | Configured Executor card automatically receives Studio label", function()
        local W, M, D = Fixture({Stats = {"Executor"}, Anonymous = true})
        local Card = D:GetCard("Executor")
        Wait(function() return Card:GetValue() == "Roblox Studio" end)
        assert(M:GetState("Executor") == "Active" and M:GetProviderCount() == 1 and M:GetActiveCount() == 1)
        assert(Card.Root.Value.Text == "Roblox Studio" and Card.Root.Value.TextColor3 == W:GetPalette().Text)
    end)
    Test("26 | Default Home registers all implemented providers", function()
        local W, M, D = Fixture(true)
        Wait(function() return D:GetCard("Executor"):GetValue() == "Roblox Studio" end)
        assert(M:GetProviderCount() == 9 and M:GetState("Uptime") ~= nil and M:GetState("Players") ~= nil and M:GetState("Time") ~= nil and M:GetState("Region") ~= nil and M:GetState("Ping") ~= nil and M:GetState("FPS") ~= nil and M:GetState("Game") ~= nil and M:GetState("Identity") ~= nil and #D:GetCards() == 8)
        local Card = D:GetCard("Uptime")
        Wait(function() return Card:GetValue() ~= nil end)
        assert(string.match(Card:GetValue(), "^%d+:%d%d:%d%d$") and Card.Root.Value.TextColor3 == W:GetPalette().Text)
    end)
    Test("27 | Initial asynchronous result preserves card instance and height", function()
        local _, M, D = Fixture({Stats = {"Executor"}, Anonymous = true})
        local Card = D:GetCard("Executor"); local Frame, Height = Card.Root, Card:_getPreferredHeight()
        Wait(function() return Card:GetValue() == "Roblox Studio" end)
        assert(D:GetCard("Executor") == Card and Card.Root == Frame and Card:_getPreferredHeight() == Height)
        assert(Card:GetDetail() == nil and M:GetProviderCount() == 1)
    end)
    Test("28 | Navigation, visibility and theme retain the same provider", function()
        local W, M, D = Fixture({Stats = {"Executor"}, Anonymous = true})
        local Card = D:GetCard("Executor")
        Wait(function() return Card:GetValue() == "Roblox Studio" end)
        local T = W:CreateTab({Name = "Main"}); W:SelectTab(T)
        W:Hide(); W:Show(); W:Minimize(); W:Restore(); W:SelectHomeTab()
        W:SetTheme("Light"); W:SetAccent(Color3.fromRGB(30, 160, 140))
        assert(W._homeTab._providers == M and M:GetActiveCount() == 1 and D:GetCard("Executor") == Card)
        assert(Card:GetValue() == "Roblox Studio" and Card.Root.Icon.ImageColor3 == W:GetPalette().Accent)
    end)
    Test("29 | Independent Home windows preserve their own results", function()
        local W, M, D = Fixture({Stats = {"Executor"}, Anonymous = true}); local X, N, E = Fixture({Stats = {"Executor"}, Anonymous = true})
        local A, B = D:GetCard("Executor"), E:GetCard("Executor")
        Wait(function() return A:GetValue() == "Roblox Studio" and B:GetValue() == "Roblox Studio" end)
        assert(M ~= N and A ~= B)
        W:Close(); assert(M:IsDestroyed() and A:IsDestroyed() and not N:IsDestroyed() and not B:IsDestroyed())
        X:Close(); assert(N:IsDestroyed() and B:IsDestroyed())
    end)
    Test("30 | Remove Home, DestroyAll and recreate release providers", function()
        local W, M, D = Fixture({Stats = {"Executor"}, Anonymous = true})
        local Card = D:GetCard("Executor")
        W:RemoveTab(W:GetHomeTab()); task.wait()
        assert(M:IsDestroyed() and Card:IsDestroyed() and not W:HasHomeTab())
        local X, N, E = Fixture({Stats = {"Executor"}, Anonymous = true})
        Wait(function() return E:GetCard("Executor"):GetValue() == "Roblox Studio" end)
        L:DestroyAll(); assert(N:IsDestroyed() and L:GetWindowCount() == 0)
        local _, P, F = Fixture({Stats = {"Executor"}, Anonymous = true})
        Wait(function() return F:GetCard("Executor"):GetValue() == "Roblox Studio" end)
        assert(P ~= M and P ~= N and P:GetProviderCount() == 1)
    end)

    Test("31 | Studio and generic client have no version", function()
        local A, AV = Environment.Resolve(Deps(true, {identifyexecutor = function() return "Mock", "9" end}))
        local B, BV = Resolve({})
        assert(A == "Roblox Studio" and AV == nil and B == "Roblox Client" and BV == nil)
    end)
    Test("32 | Missing or invalid version retains valid executor name", function()
        for _, Invalid in {false, 123, {}, "", "  ", "1\n2", string.char(255), string.rep("A", 129)} do
            local Name, Version = Resolve({identifyexecutor = function() return "Mock", Invalid end})
            assert(Name == "Mock" and Version == nil)
        end
        local Name, Version = Resolve({identifyexecutor = function() return "Mock" end})
        assert(Name == "Mock" and Version == nil)
    end)
    Test("33 | Valid version trimmed and fallback version kept independently", function()
        local A, AV = Resolve({identifyexecutor = function() return "  Mock  ", " 1.2.3 " end})
        assert(A == "Mock" and AV == "1.2.3")
        local B, BV = Resolve({identifyexecutor = function() return "", "Wrong" end,
            getexecutorname = function() return "Fallback", "2.0" end})
        assert(B == "Fallback" and BV == "2.0")
        local C, CV = Resolve({identifyexecutor = function() return nil, "Wrong" end})
        assert(C == nil and CV == nil)
    end)
    Test("34 | Provider publishes one structured name/version result", function()
        local Result, Calls
        Calls = 0
        local C = {IsActive = function() return true end, Publish = function(Payload)
            Calls += 1; Result = Payload; return true
        end, Defer = function() end}
        Environment.Start(C, Deps(false, {identifyexecutor = function() return "Mock", "3.4" end}))
        assert(Calls == 1 and Result.Name == "Mock" and Result.Version == "3.4")
        Environment.Start(C, Deps(false, {identifyexecutor = function() error("Expected") end}))
        assert(Calls == 2 and Result.Name == nil and Result.Version == nil)
    end)
    Test("35 | Real card sink renders version and clears stale detail", function()
        local W, M, D = Fixture({Stats = {"Executor", "FPS"}, Anonymous = true})
        local Card, Peer = D:GetCard("Executor"), D:GetCard("FPS")
        Wait(function() return Card:GetValue() == "Roblox Studio" end)
        local Apply = M._entries.Executor.Apply
        local function Replace(Globals)
            assert(M:Remove("Executor"))
            assert(M:Register("Executor", function(C) Environment.Start(C, Deps(false, Globals)) end, Apply))
        end
        Replace({identifyexecutor = function() return "Mock", "1.2.3" end})
        Wait(function()
            return Card:GetValue() == "Mock" and Card:GetDetail() == "Version: 1.2.3"
                and Card.Root.Size.Y.Offset == Card:_getPreferredHeight()
                and (D._columns ~= 2 or Peer.Root.Size.Y.Offset == Card.Root.Size.Y.Offset)
        end)
        local Expanded = Card.Root.Size.Y.Offset
        assert(Card.Root.Detail.Visible and Card.Root.Detail.Text == "Version: 1.2.3")
        Replace({identifyexecutor = Named("No Version")})
        Wait(function() return Card:GetValue() == "No Version" and Card:GetDetail() == nil
            and Card.Root.Size.Y.Offset < Expanded and (D._columns ~= 2 or Peer.Root.Size.Y.Offset == Card.Root.Size.Y.Offset) end)
        assert(not Card.Root.Detail.Visible and D:GetCard("Executor") == Card and W:HasHomeTab())
        Replace({identifyexecutor = function() error("Expected") end})
        Wait(function() return Card:GetValue() == nil end)
        assert(Card:GetDetail() == nil and Card.Root.Value.Text == "Unavailable")
    end)
end
