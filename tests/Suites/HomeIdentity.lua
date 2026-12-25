-- Stage 12.2.6 | Permanent regression (Modular only; direct provider imports).
return function(Context)
    local RS = game:GetService("ReplicatedStorage")
    local Root = RS:WaitForChild("AstralFlow")
    local L = Context.Library
    local Identity = require(Root.Home.Providers.Identity)
    local Policy = L:GetKeybindConflictPolicy()
    local Player = game:GetService("Players").LocalPlayer
    local TestImage = "rbxassetid://12345" -- mock only, never used by production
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
    local function Wait(F, Label)
        local Deadline = os.clock() + 3
        repeat task.wait(); if F() then return end until os.clock() >= Deadline
        error(Label or "Identity layout timed out", 2)
    end
    local function Deps(P, Image, Ready)
        return {GetPlayer = function() return P end, GetThumbnail = function() return Image, Ready end}
    end
    local function Capture()
        local S = {Active = true, Calls = 0}
        local C = {
            IsActive = function() return S.Active end,
            Publish = function(Value) S.Calls += 1; S.Value = Value; return S.Active end,
            Defer = function() end,
        }
        return S, C
    end
    local function New(Home, Extra)
        local Config = {Title = "Identity test", Home = Home, FloatingToggle = false, Theme = "Dark",
            Responsive = false, Size = Vector2.new(720, 440), MinSize = Vector2.new(200, 150)}
        for K, V in pairs(Extra or {}) do Config[K] = V end
        return L:CreateWindow(Config)
    end
    local function Fixture(Home, Extra)
        local W = New(Home, Extra)
        local Ctrl = W._homeTab
        assert(Ctrl and Ctrl._providers, "Home provider manager missing")
        return W, Ctrl._providers, Ctrl._dashboard, Ctrl._dashboard._welcome
    end
    local function Name()
        if Player and string.find(Player.DisplayName, "%S") then return Player.DisplayName end
        if Player and string.find(Player.Name, "%S") then return Player.Name end
        return "Player"
    end
    local function ReplaceIdentity(M, Source)
        local Entry = M._entries.Identity
        assert(Entry, "Identity provider not registered")
        local Apply = Entry.Apply
        assert(M:Remove("Identity"))
        assert(M:Register("Identity", function(C) Identity.Start(C, false, true, Source) end, Apply))
    end
    local function Reject(Home)
        local W, K = L:GetWindowCount(), L:GetKeybindCount()
        assert(not pcall(function() New(Home) end))
        assert(L:GetWindowCount() == W and L:GetKeybindCount() == K)
    end
    local function Generic(B)
        local Icon = L:GetIcon("user-round")
        assert(Icon and B._headshot.Image == "" and not B._headshot.Visible and B._placeholder.Visible)
        assert(B._placeholder.Image == Icon.Image and B._placeholder.ImageRectOffset == Icon.ImageRectOffset)
    end

    Test("01 | Display name preferred over username", function()
        assert(Identity.GetName(false, Deps({DisplayName = "Display", Name = "Username"})) == "Display")
    end)
    Test("02 | Blank display name falls back to username", function()
        assert(Identity.GetName(false, Deps({DisplayName = " ", Name = "Username"})) == "Username")
    end)
    Test("03 | No player or name gives generic Player", function()
        assert(Identity.GetName(false, Deps(nil)) == "Player")
        assert(Identity.GetName(false, Deps({DisplayName = "", Name = ""})) == "Player")
    end)
    Test("04 | Name lookup error contained", function()
        assert(Identity.GetName(false, {GetPlayer = function() error("Expected") end}) == "Player")
    end)
    Test("05 | Anonymous name does not read player", function()
        local Calls = 0
        assert(Identity.GetName(true, {GetPlayer = function() Calls += 1; error("Privacy violation") end}) == "Anonymous")
        assert(Calls == 0)
    end)
    Test("06 | Anonymous provider does not read or request any identity", function()
        local S, C = Capture(); local Calls = 0
        Identity.Start(C, true, true, {GetPlayer = function() Calls += 1; return {UserId = 7} end,
            GetThumbnail = function() Calls += 1; return TestImage, true end})
        assert(Calls == 0 and S.Calls == 0)
    end)
    Test("07 | Disabled avatar never requests thumbnail", function()
        local S, C = Capture(); local Calls = 0
        Identity.Start(C, false, false, {GetPlayer = function() Calls += 1 end,
            GetThumbnail = function() Calls += 1; return TestImage, true end})
        assert(Calls == 0 and S.Calls == 0)
    end)
    Test("08 | Inactive context skips identity entirely", function()
        local S, C = Capture(); S.Active = false; local Calls = 0
        Identity.Start(C, false, true, {GetPlayer = function() Calls += 1 end})
        assert(Calls == 0 and S.Calls == 0)
    end)
    Test("09 | Valid ready thumbnail requested once with correct ID", function()
        local S, C = Capture(); local Calls = 0
        Identity.Start(C, false, true, {GetPlayer = function() return {UserId = 123} end,
            GetThumbnail = function(Id) Calls += 1; assert(Id == 123); return TestImage, true end})
        assert(Calls == 1 and S.Calls == 1 and S.Value == TestImage)
    end)
    Test("10 | Unready thumbnail uses placeholder", function()
        local S, C = Capture()
        Identity.Start(C, false, true, Deps({UserId = 123}, TestImage, false))
        assert(S.Calls == 1 and S.Value == nil)
    end)
    Test("11 | Thumbnail failure uses placeholder", function()
        local S, C = Capture()
        Identity.Start(C, false, true, {GetPlayer = function() return {UserId = 123} end,
            GetThumbnail = function() error("Expected") end})
        assert(S.Calls == 1 and S.Value == nil)
    end)
    Test("12 | Missing or invalid user ID skips thumbnail call", function()
        for _, P in {{}, {UserId = 0}, {UserId = -1}, {UserId = 1.5}, {UserId = "123"}, {UserId = math.huge}} do
            local S, C = Capture(); local Calls = 0
            Identity.Start(C, false, true, {GetPlayer = function() return P end,
                GetThumbnail = function() Calls += 1; return TestImage, true end})
            assert(Calls == 0 and S.Calls == 1 and S.Value == nil)
        end
    end)
    Test("13 | Invalid or empty content rejected", function()
        for _, Image in {"", " ", false, 123, "abc\nxyz", string.char(255), string.rep("A", 2049)} do
            local S, C = Capture()
            Identity.Start(C, false, true, Deps({UserId = 123}, Image, true))
            assert(S.Calls == 1 and S.Value == nil)
        end
    end)
    Test("14 | Context invalidated before thumbnail prevents request", function()
        local S, C = Capture(); local Calls = 0
        Identity.Start(C, false, true, {GetPlayer = function() S.Active = false; return {UserId = 123} end,
            GetThumbnail = function() Calls += 1; return TestImage, true end})
        assert(Calls == 0 and S.Calls == 0)
    end)
    Test("15 | Context invalidated during thumbnail suppresses late image", function()
        local S, C = Capture(); local Began, Release, Done = false, false, false
        task.spawn(function()
            Identity.Start(C, false, true, {GetPlayer = function() return {UserId = 123} end,
                GetThumbnail = function()
                    Began = true
                    local Deadline = os.clock() + 3
                    repeat task.wait() until Release or os.clock() >= Deadline
                    return TestImage, true
                end})
            Done = true
        end)
        Wait(function() return Began end); S.Active = false; Release = true
        Wait(function() return Done end); assert(S.Calls == 0)
    end)
    Test("16 | Default Home enables avatar and disables anonymous", function()
        local W = New(true); local Config = W:GetHomeConfig()
        assert(Config.ShowAvatar == true and Config.Anonymous == false)
    end)
    Test("17 | Explicit booleans retained in resolved snapshots", function()
        local W = New({ShowAvatar = false, Anonymous = true})
        local S = W:GetHomeConfig(); assert(S.ShowAvatar == false and S.Anonymous == true)
        S.ShowAvatar = true; S.Anonymous = false
        assert(W:GetHomeConfig().ShowAvatar == false and W:GetHomeConfig().Anonymous == true)
    end)
    Test("18 | Legacy HomeTab alias supports privacy fields", function()
        local W = New(nil, {HomeTab = {Anonymous = true, ShowAvatar = false}})
        assert(W:GetHomeConfig().Anonymous and not W:GetHomeConfig().ShowAvatar)
    end)
    Test("19 | Non-boolean privacy flags rejected atomically", function()
        for _, Bad in {"true", 1, {}, function() end} do
            Reject({Anonymous = Bad}); Reject({ShowAvatar = Bad})
        end
    end)
    Test("20 | Caller config mutation cannot disable active privacy", function()
        local C = {Anonymous = true, ShowAvatar = true}
        local W, M, _, B = Fixture(C)
        C.Anonymous = false; C.ShowAvatar = false
        assert(W:GetHomeConfig().Anonymous and W:GetHomeConfig().ShowAvatar)
        assert(B.Root.Welcome.Text == "Hello, Anonymous" and M:GetState("Identity") == nil)
        Generic(B)
    end)
    Test("21 | Normal name and avatar placeholder mount synchronously", function()
        local _, M, _, B = Fixture({Stats = {}})
        assert(B.Root.Welcome.Text == "Hello, " .. Name())
        Generic(B)
        assert(M:GetState("Identity") == "Starting" and M:GetProviderCount() == 1)
    end)
    Test("22 | Anonymous panel renders placeholder from first frame", function()
        local _, M, _, B = Fixture({Anonymous = true, Stats = {}})
        assert(B.Root.Welcome.Text == "Hello, Anonymous" and M:GetProviderCount() == 0)
        Generic(B); task.wait(); Generic(B)
        assert(not M:Register("Identity", function() error("Must not run") end, function() end))
    end)
    Test("23 | Hide avatar keeps normal name and avoids provider", function()
        local _, M, _, B = Fixture({ShowAvatar = false, Stats = {}})
        assert(B.Root.Welcome.Text == "Hello, " .. Name() and not B._avatar.Visible)
        assert(M:GetState("Identity") == nil and B._headshot.Image == "")
    end)
    Test("24 | Anonymous plus hidden avatar hides both personal fields", function()
        local _, M, _, B = Fixture({Anonymous = true, ShowAvatar = false, Stats = {}})
        assert(B.Root.Welcome.Text == "Hello, Anonymous" and not B._avatar.Visible)
        assert(M:GetState("Identity") == nil and B._headshot.Image == "")
    end)
    Test("25 | Custom literal welcome and greeting preserved", function()
        local _, _, _, B = Fixture({Anonymous = true, Welcome = "<b>Welcome, </b>", Greeting = "Creator mode"})
        assert(B.Root.Welcome.Text == "<b>Welcome, </b>Anonymous" and not B.Root.Welcome.RichText)
        assert(B.Root.Greeting.Text == "Creator mode")
    end)
    Test("26 | Empty welcome prefix and greeting remain supported", function()
        local _, _, _, B = Fixture({Anonymous = true, Welcome = "", Greeting = ""})
        assert(B.Root.Welcome.Text == "Anonymous" and not B.Root.Greeting.Visible)
    end)
    Test("27 | Unexpected headshot result cannot reveal anonymous identity", function()
        local _, _, _, B = Fixture({Anonymous = true})
        B:_setAvatar(TestImage); Generic(B)
        assert(B.Root.Welcome.Text == "Hello, Anonymous")
    end)
    Test("28 | Hidden avatar rejects even an unexpected result", function()
        local _, _, _, B = Fixture({ShowAvatar = false})
        B:_setAvatar(TestImage)
        assert(B._headshot.Image == "" and not B._headshot.Visible and not B._avatar.Visible)
    end)
    Test("29 | Ready result updates headshot but not banner layout", function()
        local _, M, D, B = Fixture({Stats = {}})
        Wait(function() return D.Root.AbsoluteSize.X >= 430 and D._lastWidth == D.Root.AbsoluteSize.X and not D._queued end)
        local RootFrame, Avatar, Width, Height = B.Root, B._avatar, B.Root.Size.X, B.Root.Size.Y
        ReplaceIdentity(M, Deps({UserId = 123}, TestImage, true))
        Wait(function() return B._headshot.Image == TestImage end)
        assert(B.Root == RootFrame and B._avatar == Avatar and B.Root.Size.X == Width and B.Root.Size.Y == Height)
        assert(B._headshot.Visible and not B._placeholder.Visible and B._headshot.ImageRectSize == Vector2.zero)
    end)
    Test("30 | Failed result restores Lucide placeholder", function()
        local _, M, _, B = Fixture({Stats = {}})
        ReplaceIdentity(M, Deps({UserId = 123}, TestImage, true))
        Wait(function() return B._headshot.Image == TestImage end)
        ReplaceIdentity(M, Deps({UserId = 123}, TestImage, false))
        Wait(function() return B._headshot.Image == "" end); Generic(B)
    end)
    Test("31 | Avatar-disabled text reclaims width", function()
        local _, _, D, A = Fixture({Anonymous = true, ShowAvatar = true})
        local _, _, E, B = Fixture({Anonymous = true, ShowAvatar = false})
        Wait(function() return D.Root.AbsoluteSize.X >= 430 and E.Root.AbsoluteSize.X >= 430
            and A.Root.Welcome.AbsoluteSize.X > 0 and B.Root.Welcome.AbsoluteSize.X > A.Root.Welcome.AbsoluteSize.X end)
        assert(A._avatar.Visible and not B._avatar.Visible)
        assert(A.Root.Welcome.Position.X.Offset > B.Root.Welcome.Position.X.Offset)
        assert(B.Root.Welcome.AbsoluteSize.X > A.Root.Welcome.AbsoluteSize.X)
    end)
    Test("32 | Responsive avatar and text stay inside banner", function()
        local W, _, D, B = Fixture({Anonymous = true, Greeting = string.rep("Long greeting. ", 6)},
            {Responsive = true})
        W:SetSize(Vector2.new(390, 440))
        Wait(function() return D._compact and B._compact and B._avatar.Size.X.Offset == 40 end)
        Wait(function()
            return B._avatar.Visible
                and B._avatar.AbsolutePosition.X + B._avatar.AbsoluteSize.X <= B.Root.Welcome.AbsolutePosition.X
                and B.Root.Greeting.AbsolutePosition.Y + B.Root.Greeting.AbsoluteSize.Y <= B.Root.AbsolutePosition.Y + B.Root.AbsoluteSize.Y + 1
        end)
        W:SetSize(Vector2.new(720, 440))
        Wait(function() return not B._compact and B._avatar.Size.X.Offset == 44 end)
        Generic(B)
    end)
    Test("33 | Placeholder and headshot theme colors are correct", function()
        local W, M, _, B = Fixture({Stats = {}})
        ReplaceIdentity(M, Deps({UserId = 123}, TestImage, true))
        Wait(function() return B._headshot.Image == TestImage end)
        W:SetTheme("Light"); W:SetAccent(Color3.fromRGB(30, 175, 145))
        local P = W:GetPalette()
        assert(B._avatar.BackgroundColor3 == P.Input and B._placeholder.ImageColor3 == P.Accent)
        assert(B._headshot.ImageColor3 == Color3.new(1, 1, 1) and B._headshot.Image == TestImage)
    end)
    Test("34 | Normal and anonymous windows remain isolated", function()
        local W, M, _, A = Fixture({Stats = {}})
        local X, N, _, B = Fixture({Stats = {}, Anonymous = true})
        ReplaceIdentity(M, Deps({UserId = 123}, TestImage, true))
        Wait(function() return A._headshot.Image == TestImage end)
        Generic(B); assert(N:GetProviderCount() == 0 and B.Root.Welcome.Text == "Hello, Anonymous")
        W:Close(); assert(M:IsDestroyed() and not N:IsDestroyed() and X:HasHomeTab()); Generic(B)
    end)
    Test("35 | Removing Home during thumbnail blocks late result", function()
        local W, M, D, B = Fixture({Stats = {}})
        local Began, Release, Finished = false, false, false
        ReplaceIdentity(M, {
            GetPlayer = function() return {UserId = 123} end,
            GetThumbnail = function()
                Began = true
                local Deadline = os.clock() + 3
                repeat task.wait() until Release or os.clock() >= Deadline
                Finished = true
                return TestImage, true
            end,
        })
        Wait(function() return Began end)
        assert(W:RemoveTab(W:GetHomeTab())); Release = true
        Wait(function() return Finished end); task.wait()
        assert(M:IsDestroyed() and D._destroyed and B._destroyed and B.Root.Parent == nil)
        assert(B._headshot.Image == "" and not W:HasHomeTab())
        local X, N, _, A = Fixture({Anonymous = true}); Generic(A)
        L:DestroyAll(); assert(N:IsDestroyed() and X.IsClosed and A._destroyed)
    end)
end
