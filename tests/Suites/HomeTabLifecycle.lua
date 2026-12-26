-- Stage 12.1.7 | Permanent Home regression (Modular and Standalone).
return function(Context)
    local PlayerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    local L = Context.Library
    local OriginalPolicy = L:GetKeybindConflictPolicy()
    local OriginalCapacity = L:GetMaxVisibleNotifications()

    local function Clear()
        L:DestroyAll()
        L:SetKeybindConflictPolicy("Allow")
        L:SetMaxVisibleNotifications(OriginalCapacity)
        task.wait()
        assert(L:GetWindowCount() == 0 and L:GetKeybindCount() == 0, "Window or binding leaked")
    end

    Context:Defer(function()
        local Ok, Err = xpcall(Clear, debug.traceback)
        L:SetKeybindConflictPolicy(OriginalPolicy)
        L:SetMaxVisibleNotifications(OriginalCapacity)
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

    local function New(Home, Extra)
        local Config = {Title = "Home lifecycle test", HomeTab = Home, FloatingToggle = false, Theme = "Dark", Parent = PlayerGui}
        for K, V in pairs(Extra or {}) do Config[K] = V end
        return L:CreateWindow(Config)
    end

    local function Home(W)
        assert(W._homeTab, "Home controller missing")
        local T = W._homeTab:GetTab()
        assert(T, "Home tab missing")
        return T
    end

    local function GuiCount()
        local N = 0
        for _, Child in PlayerGui:GetChildren() do
            if Child:IsA("ScreenGui") and Child.Name == "AstralFlowUI" then N += 1 end
        end
        return N
    end

    local function Reject(Config)
        local G, W, K, C = GuiCount(), L:GetWindowCount(), L:GetKeybindCount(), L:GetMaxVisibleNotifications()
        local Ok, Err = pcall(function() New(Config, {MaxVisibleNotifications = C + 1}) end)
        assert(not Ok and string.find(tostring(Err), "HomeTab", 1, true), "Expected HomeTab validation failure: " .. tostring(Err))
        assert(GuiCount() == G and L:GetWindowCount() == W and L:GetKeybindCount() == K
            and L:GetMaxVisibleNotifications() == C, "Failed configuration changed shared state")
    end

    local function Removed(W, Controller, T)
        assert(T:IsDestroyed() and T.NavigationButton.Parent == nil and T.Page.Parent == nil)
        assert(Controller:GetTab() == nil and Controller._tab == nil and T._onDispose == nil)
        assert(W:GetTab(T.Name) == nil)
    end

    Test("01 | Omitted HomeTab keeps legacy behavior", function()
        local W = New(nil)
        assert(W._homeTab == nil and W:GetTabCount() == 0 and W:GetActiveTab() == nil)
        local T = W:CreateTab({Name = "Main"})
        assert(W:GetActiveTab() == T)
    end)
    Test("02 | Explicit false disables HomeTab", function()
        local W = New(false)
        assert(W._homeTab == nil and W:GetTabCount() == 0)
        assert(W:CreateTab({Name = "Home"}) == W:GetActiveTab())
    end)
    Test("03 | True creates default Home and house icon", function()
        local W = New(true)
        local T = Home(W)
        assert(T.Name == "Home" and T.Icon == "house" and W:GetTab("Home") == T)
        assert(T.NavigationButton.Icon.Visible and T.NavigationButton.Icon.Image ~= "")
        assert(T.IsSelected and T.Page.Visible and W:GetActiveTab() == T)
    end)
    Test("04 | Empty options use defaults", function()
        local T = Home(New({}))
        assert(T.Name == "Home" and T.Icon == "house")
    end)
    Test("05 | Custom name retains default icon", function()
        local T = Home(New({Name = "Overview"}))
        assert(T.Name == "Overview" and T.NavigationButton.Label.Text == "Overview" and T.Icon == "house")
    end)
    Test("06 | Custom Lucide icon retains default name", function()
        local T = Home(New({Icon = "settings"}))
        local Data = L:GetIcon("settings")
        assert(T.Name == "Home" and T.Icon == "settings" and Data)
        assert(T.NavigationButton.Icon.Image == Data.Image and T.NavigationButton.Icon.ImageRectOffset == Data.ImageRectOffset)
    end)
    Test("07 | Custom image follows normal tab icon behavior", function()
        local T = Home(New({Name = "Dashboard", Icon = "rbxassetid://12345"}))
        assert(T.Name == "Dashboard" and T.NavigationButton.Icon.Image == "rbxassetid://12345")
    end)
    Test("08 | Empty icon explicitly omits icon", function()
        local T = Home(New({Icon = ""}))
        assert(T.Icon == "" and not T.NavigationButton.Icon.Visible)
    end)
    Test("09 | Options table is not mutated or retained", function()
        local Config = {Name = "Overview"}
        local W = New(Config)
        assert(Config.Icon == nil)
        Config.Name = "Edited"; Config.Icon = "settings"
        local T = Home(W)
        assert(T.Name == "Overview" and T.Icon == "house")
        local Other = Home(New(Config))
        assert(Other.Name == "Edited" and Other.Icon == "settings")
    end)
    Test("10 | Invalid configuration types rejected atomically", function()
        for _, Invalid in {1, "true", function() end, Vector2.zero} do Reject(Invalid) end
    end)
    Test("11 | Invalid name type rejected", function() Reject({Name = 42}) end)
    Test("12 | Empty name rejected", function() Reject({Name = ""}) end)
    Test("13 | Whitespace-only name rejected", function() Reject({Name = " \t\n "}) end)
    Test("14 | Invalid icon type rejected", function() Reject({Icon = false}) end)
    Test("15 | Unknown option rejected", function() Reject({Enabled = true}) end)
    Test("16 | Normal tab registry and ordering", function()
        local W = New(true)
        local H = Home(W)
        local A = W:CreateTab({Name = "Main"})
        local B = W:CreateTab({Name = "Settings"})
        local Tabs = W:GetTabs()
        assert(W:GetTabCount() == 3 and Tabs[1] == H and Tabs[2] == A and Tabs[3] == B)
        assert(H.NavigationButton.LayoutOrder < A.NavigationButton.LayoutOrder and A.NavigationButton.LayoutOrder < B.NavigationButton.LayoutOrder)
        assert(W:GetActiveTab() == H)
    end)
    Test("17 | Select by name and object", function()
        local W = New(true); local H = Home(W); local A = W:CreateTab({Name = "Main"})
        W:SelectTab("Main")
        assert(W:GetActiveTab() == A and A.Page.Visible and not H.Page.Visible and not H.IsSelected)
        W:SelectTab(H)
        assert(W:GetActiveTab() == H and H.Page.Visible and H.IsSelected and not A.Page.Visible)
    end)
    Test("18 | Duplicate custom home name rejected", function()
        local W = New({Name = "Overview"}); local H = Home(W)
        assert(not pcall(function() W:CreateTab({Name = "Overview"}) end))
        assert(W:GetTabCount() == 1 and W:GetActiveTab() == H)
        assert(W:CreateTab({Name = "Home"}) ~= H)
    end)
    Test("19 | Supports ordinary sections and components", function()
        local W = New(true); local H = Home(W)
        local S = H:CreateSection({Name = "Custom"})
        local C = S:CreateLabel({Name = "Label", Text = "Hello"})
        assert(H:GetSection("Custom") == S and S:GetComponent("Label") == C)
        assert(C:GetText() == "Hello")
        H:ClearSections()
        assert(H:GetSectionCount() == 0 and Home(W) == H)
    end)
    Test("20 | Remove active home by name selects next", function()
        local W = New(true); local H = Home(W); local Ctrl = W._homeTab
        local A = W:CreateTab({Name = "Main"})
        assert(W:RemoveTab("Home")); Removed(W, Ctrl, H)
        assert(W:GetActiveTab() == A and W:GetTabCount() == 1)
    end)
    Test("21 | Remove home by object", function()
        local W = New(true); local H = Home(W); local Ctrl = W._homeTab
        assert(W:RemoveTab(H)); Removed(W, Ctrl, H)
        assert(W:GetActiveTab() == nil and not W:RemoveTab(H))
    end)
    Test("22 | Direct Tab:Destroy releases home controller", function()
        local W = New(true); local H = Home(W); local Ctrl = W._homeTab
        local A = W:CreateTab({Name = "Main"})
        local S = H:CreateSection({Name = "Custom"})
        H:Destroy(); H:Destroy(); Removed(W, Ctrl, H)
        assert(S.IsDestroyed and W:GetActiveTab() == A and W:GetTabCount() == 1)
    end)
    Test("23 | ClearTabs releases controller without recreating", function()
        local W = New(true); local H = Home(W); local Ctrl = W._homeTab
        local A = W:CreateTab({Name = "Main"})
        W:ClearTabs(); W:ClearTabs(); Removed(W, Ctrl, H)
        assert(A:IsDestroyed() and W:GetTabCount() == 0 and W:GetActiveTab() == nil)
    end)
    Test("24 | Removing inactive home preserves selected tab", function()
        local W = New(true); local H = Home(W); local Ctrl = W._homeTab
        local A = W:CreateTab({Name = "Main"})
        W:SelectTab(A); W:RemoveTab(H); Removed(W, Ctrl, H)
        assert(W:GetActiveTab() == A and A.Page.Visible)
    end)
    Test("25 | Name reuse does not adopt a replacement as home", function()
        local W = New(true); local H = Home(W); local Ctrl = W._homeTab
        H:Destroy()
        local Replacement = W:CreateTab({Name = "Home"})
        assert(Replacement ~= H and W:GetTab("Home") == Replacement and Ctrl:GetTab() == nil)
    end)
    Test("26 | Hide and show preserve selected home and identity", function()
        local W = New(true); local H = Home(W)
        assert(W:Hide() and not W:IsVisible() and Home(W) == H)
        assert(W:Show() and W:IsVisible() and W:GetActiveTab() == H and H.Page.Visible)
    end)
    Test("27 | Minimize and restore preserve tab identity", function()
        local W = New(true); local H = Home(W)
        W:Minimize()
        assert(W.IsMinimized and Home(W) == H and W:GetActiveTab() == H)
        W:Restore()
        assert(not W.IsMinimized and Home(W) == H and H.Page.Visible)
    end)
    Test("28 | Theme and accent propagate via normal tab", function()
        local W = New(true); local H = Home(W)
        local Accent = Color3.fromRGB(20, 190, 160)
        W:SetTheme("Light"); W:SetAccent(Accent)
        assert(H._palette.Accent == Accent and H._palette.Text == W:GetPalette().Text)
        assert(H.IsSelected and W:GetActiveTab() == H, "Home must remain selected")

        -- Roblox tween interpolation may end a few floating-point units
        -- away from the exact Color3 target. Check each visible channel
        -- with a tolerance far smaller than a single 8-bit RGB step.
        local function ColorNear(A, B)
            local Epsilon = 0.0001
            return math.abs(A.R - B.R) <= Epsilon
                and math.abs(A.G - B.G) <= Epsilon
                and math.abs(A.B - B.B) <= Epsilon
        end
        local Icon, Indicator = H.NavigationButton.Icon, H.NavigationButton.ActiveIndicator
        local Deadline = os.clock() + 3
        local StableFrames = 0
        repeat
            task.wait()
            if ColorNear(Icon.ImageColor3, Accent) and ColorNear(Indicator.BackgroundColor3, Accent) then
                StableFrames += 1
            else
                StableFrames = 0
            end
        until StableFrames >= 2 or os.clock() >= Deadline
        assert(StableFrames >= 2, string.format(
            "Home accent did not settle: expected %s; icon %s; indicator %s; selected %s",
            tostring(Accent), tostring(Icon.ImageColor3), tostring(Indicator.BackgroundColor3), tostring(H.IsSelected)
        ))
    end)
    Test("29 | Independent windows and controllers", function()
        local W = New(true); local X = New({Name = "Overview"}); local Y = New(false)
        local H, O = Home(W), Home(X)
        assert(H ~= O and W._homeTab ~= X._homeTab and Y._homeTab == nil)
        W:RemoveTab(H)
        assert(Home(X) == O and X:GetActiveTab() == O and Y:GetTabCount() == 0)
    end)
    Test("30 | Close and DestroyAll release home controllers", function()
        local W = New(true); local X = New(true)
        local H, O = Home(W), Home(X)
        local A, B = W._homeTab, X._homeTab
        W:Close(); W:Close()
        assert(W.IsClosed and W._homeTab == nil); Removed(W, A, H)
        L:DestroyAll()
        assert(X.IsClosed and X._homeTab == nil); Removed(X, B, O)
        assert(L:GetWindowCount() == 0 and L:GetKeybindCount() == 0)
    end)
end
