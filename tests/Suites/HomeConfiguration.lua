-- Stage 12.1.7 | Permanent Home regression (Modular and Standalone).
return function(Context)
    local PlayerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    local L = Context.Library
    local Policy, Capacity = L:GetKeybindConflictPolicy(), L:GetMaxVisibleNotifications()

    local function Clear()
        L:DestroyAll()
        L:SetKeybindConflictPolicy("Allow")
        L:SetMaxVisibleNotifications(Capacity)
        task.wait()
        assert(L:GetWindowCount() == 0 and L:GetKeybindCount() == 0, "Window or binding leaked")
    end
    Context:Defer(function()
        local Ok, Err = xpcall(Clear, debug.traceback)
        L:SetKeybindConflictPolicy(Policy)
        L:SetMaxVisibleNotifications(Capacity)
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
    local function New(Home, Legacy, Extra)
        local C = {Title = "Home config test", Home = Home, HomeTab = Legacy, Parent = PlayerGui, FloatingToggle = false}
        for K, V in pairs(Extra or {}) do C[K] = V end
        return L:CreateWindow(C)
    end
    local function Settings(W)
        assert(W._homeTab and W._homeTab._settings, "Missing resolved home settings")
        return W._homeTab._settings
    end
    local function GuiCount()
        local Count = 0
        for _, Child in PlayerGui:GetChildren() do
            if Child:IsA("ScreenGui") and Child.Name == "AstralFlowUI" then Count += 1 end
        end
        return Count
    end
    local function Reject(Home, Legacy)
        local G, W, K, C = GuiCount(), L:GetWindowCount(), L:GetKeybindCount(), L:GetMaxVisibleNotifications()
        local Ok, Err = pcall(function() New(Home, Legacy, {MaxVisibleNotifications = C + 1}) end)
        assert(not Ok and string.find(tostring(Err), "HomeTab", 1, true), "Expected HomeTab validation failure: " .. tostring(Err))
        assert(GuiCount() == G and L:GetWindowCount() == W and L:GetKeybindCount() == K
            and L:GetMaxVisibleNotifications() == C, "Rejected configuration changed shared state")
    end
    local function Full(Build)
        return {
            Name = "Overview", Desc = "Session", Icon = "layout-dashboard",
            Welcome = "Hello, ", Greeting = "Good to see you.", SectionName = "System info",
            Stats = {"FPS", "Ping", "Executor", "Game", "Region", "Time", "Players", "Uptime"},
            TimeFormat = "%H:%M",
            Pages = {
                {Name = "Changelog", Icon = "scroll-text", Entries = {
                    {Title = "v1.2", Tag = "Latest", Changes = {"Added the home tab"}},
                    {Title = "v1.1", Date = "Aug 30", Content = "Plain text instead of bullets."},
                }},
                {Name = "Info", Icon = "info", Content = "Wrapped text in a card."},
                {Name = "Custom", Icon = "wrench", Build = Build or function() end},
            },
        }
    end

    Test("01 | Both options omitted keeps legacy behavior", function()
        local W = New()
        assert(W._homeTab == nil and W:GetTabCount() == 0 and W:GetActiveTab() == nil)
    end)
    Test("02 | Explicit Home false disables", function()
        local W = New(false)
        assert(W._homeTab == nil and W:GetTabCount() == 0)
    end)
    Test("03 | Home true resolves defaults and selects tab", function()
        local W = New(true); local S = Settings(W)
        assert(S.Name == "Home" and S.Icon == "house" and S.Desc == "Session")
        assert(S.Welcome == "Hello, " and S.Greeting == "Good to see you." and S.SectionName == "System info")
        assert(S.TimeFormat == "%H:%M" and #S.Stats == 8 and #S.Pages == 0)
        assert(W:GetActiveTab() == W:GetTab("Home") and W:GetTabCount() == 1)
    end)
    Test("04 | Empty Home options resolve defaults", function()
        local W = New({}); local S = Settings(W)
        assert(S.Name == "Home" and S.Icon == "house" and S.Stats[1] == "FPS" and S.Stats[8] == "Uptime")
    end)
    Test("05 | Legacy HomeTab alias uses same configuration", function()
        local W = New(nil, {Name = "Legacy", Icon = "settings", Stats = {"Time"}})
        local S = Settings(W)
        assert(S.Name == "Legacy" and S.Icon == "settings" and #S.Stats == 1 and S.Stats[1] == "Time")
        assert(W:GetActiveTab() == W:GetTab("Legacy"))
    end)
    Test("06 | Legacy HomeTab false disables", function()
        local W = New(nil, false)
        assert(W._homeTab == nil and W:GetTabCount() == 0)
    end)
    Test("07 | Both properties rejected even if false", function()
        Reject(true, true); Reject(false, true); Reject(true, false); Reject(false, false)
    end)
    Test("08 | Invalid top-level configuration types rejected", function()
        for _, Bad in {1, "Home", Vector2.zero, function() end} do Reject(Bad); Reject(nil, Bad) end
    end)
    Test("09 | Full configuration accepted with ordinary tab", function()
        local W = New(Full()); local S = Settings(W)
        assert(S.Name == "Overview" and S.Desc == "Session" and S.Icon == "layout-dashboard")
        assert(W:GetTabCount() == 1 and W:GetActiveTab() == W:GetTab("Overview"))
        assert(#S.Stats == 8 and #S.Pages == 3 and S.SectionName == "System info")
        assert(W:GetTab("Changelog") == nil and W:GetTab("Info") == nil)
    end)
    Test("10 | Invalid text field types rejected", function()
        for _, Key in {"Desc", "Icon", "Welcome", "Greeting", "Name", "SectionName"} do Reject({[Key] = 42}) end
    end)
    Test("11 | Blank home names rejected", function()
        Reject({Name = ""}); Reject({Name = " \t "})
    end)
    Test("12 | Blank section names rejected", function()
        Reject({SectionName = ""}); Reject({SectionName = "\n "})
    end)
    Test("13 | Unknown home options rejected", function()
        Reject({Enabled = true}); Reject({Stat = {"FPS"}})
    end)
    Test("14 | Explicit empty optional text retained", function()
        local W = New({Desc = "", Icon = "", Welcome = "", Greeting = ""})
        local S = Settings(W)
        assert(S.Desc == "" and S.Icon == "" and S.Welcome == "" and S.Greeting == "")
        assert(not W:GetTab("Home").NavigationButton.Icon.Visible)
    end)
    Test("15 | Stats preserve explicit selection and order", function()
        local W = New({Stats = {"Time", "Game", "Ping"}}); local A = Settings(W).Stats
        assert(#A == 3 and A[1] == "Time" and A[2] == "Game" and A[3] == "Ping")
    end)
    Test("16 | Empty stats means no requested statistics", function()
        assert(#Settings(New({Stats = {}})).Stats == 0)
    end)
    Test("17 | Unknown, duplicate and non-string stats rejected", function()
        Reject({Stats = {"Unknown"}}); Reject({Stats = {"FPS", "FPS"}}); Reject({Stats = {1}})
    end)
    Test("18 | Sparse or mixed stats arrays rejected", function()
        Reject({Stats = {[1] = "FPS", [3] = "Ping"}})
        Reject({Stats = {"FPS", Extra = "Ping"}}); Reject({Stats = "FPS"})
    end)
    Test("19 | Valid custom time format retained", function()
        assert(Settings(New({TimeFormat = "%H:%M:%S"})).TimeFormat == "%H:%M:%S")
    end)
    Test("20 | Invalid or table-valued time formats rejected", function()
        Reject({TimeFormat = ""}); Reject({TimeFormat = false}); Reject({TimeFormat = "*t"}); Reject({TimeFormat = "!*t"})
    end)
    Test("21 | All three page kinds and entry styles preserved", function()
        local Callback = function() end
        local P = Settings(New(Full(Callback))).Pages
        assert(P[1].Name == "Changelog" and P[1].Icon == "scroll-text")
        assert(P[1].Entries[1].Tag == "Latest" and P[1].Entries[1].Changes[1] == "Added the home tab")
        assert(P[1].Entries[2].Date == "Aug 30" and P[1].Entries[2].Content == "Plain text instead of bullets.")
        assert(P[2].Name == "Info" and P[2].Content == "Wrapped text in a card.")
        assert(P[3].Name == "Custom" and P[3].Build == Callback)
    end)
    Test("22 | Empty pages and explicit empty entries/content", function()
        assert(#Settings(New({Pages = {}})).Pages == 0)
        local P = Settings(New({Pages = {{Name = "Notes", Entries = {}}, {Name = "Blank", Content = ""}}})).Pages
        assert(#P == 2 and #P[1].Entries == 0 and P[2].Content == "")
    end)
    Test("23 | Invalid page collection, names and keys rejected", function()
        Reject({Pages = true}); Reject({Pages = {[2] = {Name = "A", Content = ""}}})
        Reject({Pages = {{Name = " ", Content = ""}}})
        Reject({Pages = {{Name = "A", Content = ""}, {Name = "A", Content = "B"}}})
        Reject({Pages = {{Name = "A", Content = "", Extra = true}}})
    end)
    Test("24 | Invalid page payloads and ambiguous kinds rejected", function()
        for _, P in {
            {Name = "A"}, {Name = "A", Content = "", Entries = {}},
            {Name = "A", Build = "bad"}, {Name = "A", Content = true},
            {Name = "A", Entries = false}, {Name = "A", Icon = 1, Content = ""},
        } do Reject({Pages = {P}}) end
    end)
    Test("25 | Invalid entry schema rejected", function()
        for _, E in {
            {Title = "", Content = ""}, {Title = "A"},
            {Title = "A", Content = "", Changes = {}},
            {Title = "A", Tag = 1, Content = ""}, {Title = "A", Date = true, Content = ""},
            {Title = "A", Content = 1}, {Title = "A", Content = "", Extra = true},
        } do Reject({Pages = {{Name = "Notes", Entries = {E}}}}) end
    end)
    Test("26 | Invalid changes and nested arrays rejected", function()
        for _, Value in {true, {1}, {" "}, {[2] = "B"}, {"A", Foo = "B"}} do
            Reject({Pages = {{Name = "Notes", Entries = {{Title = "A", Changes = Value}}}}})
        end
        Reject({Pages = {{Name = "Notes", Entries = {[2] = {Title = "A", Content = ""}}}}})
    end)
    Test("27 | Caller tables deeply copied without mutation", function()
        local C = Full(); local W = New(C); local S = Settings(W)
        assert(S ~= C and S.Stats ~= C.Stats and S.Pages ~= C.Pages)
        assert(S.Pages[1] ~= C.Pages[1] and S.Pages[1].Entries[1].Changes ~= C.Pages[1].Entries[1].Changes)
        C.Name = "Changed"; C.Stats[1] = "Time"; C.Pages[1].Name = "Changed"
        C.Pages[1].Entries[1].Title = "Changed"; C.Pages[1].Entries[1].Changes[1] = "Changed"
        assert(S.Name == "Overview" and S.Stats[1] == "FPS" and S.Pages[1].Name == "Changelog")
        assert(S.Pages[1].Entries[1].Title == "v1.2" and S.Pages[1].Entries[1].Changes[1] == "Added the home tab")
        local Input = {}; New(Input); assert(next(Input) == nil)
    end)
    Test("28 | Build callbacks are stored but never invoked yet", function()
        local Calls = 0
        local Callback = function() Calls += 1 end
        local W = New(Full(Callback))
        assert(Settings(W).Pages[3].Build == Callback and Calls == 0)
        W:Close(); task.wait()
        assert(Calls == 0)
    end)
    Test("29 | Default and custom settings isolated across windows", function()
        local A, B = Settings(New(true)), Settings(New(true))
        assert(A ~= B and A.Stats ~= B.Stats and A.Pages ~= B.Pages)
        A.Stats[1] = "Time"
        assert(B.Stats[1] == "FPS")
        local C = Full()
        local X, Y = Settings(New(C)), Settings(New(C))
        assert(X.Pages[1].Entries[1].Changes ~= Y.Pages[1].Entries[1].Changes)
    end)
    Test("30 | Removing and closing release controller settings", function()
        local W = New(Full()); local Ctrl = W._homeTab; local H = Ctrl:GetTab(); local D = Ctrl._dashboard
        W:RemoveTab(H)
        assert(H:IsDestroyed() and Ctrl._settings == nil and Ctrl._dashboard == nil and D._destroyed)
        assert(W:GetTabCount() == 0)
        local X = New(true); local Other = X._homeTab
        X:Close(); assert(Other._settings == nil and X._homeTab == nil)
    end)
end
