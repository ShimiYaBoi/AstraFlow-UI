-- Stage 12.1.7 | Permanent Home regression (Modular and Standalone).
return function(Context)
    local L = Context.Library
    local Policy = L:GetKeybindConflictPolicy()
    local Default = {"FPS", "Ping", "Executor", "Game", "Region", "Time", "Players", "Uptime"}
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
    local function Wait(F, Label)
        local Deadline = os.clock() + 3
        repeat task.wait(); if F() then return end until os.clock() >= Deadline
        error(Label or "Statistics layout timed out", 2)
    end
    local function New(Home, Extra)
        local Config = {Title = "Statistics grid test", Home = Home, FloatingToggle = false,
            Theme = "Dark", Responsive = false, Size = Vector2.new(720, 440)}
        for K, V in pairs(Extra or {}) do Config[K] = V end
        local W = L:CreateWindow(Config)
        if not W._homeTab then return W end
        local H = W._homeTab:GetTab(); local D = W._homeTab._dashboard
        Wait(function() return D.Root.AbsoluteSize.X >= 430 and D._columns == 2 end)
        return W, H, D
    end
    local function Resize(W, D, Width, Columns)
        W:SetSize(Vector2.new(Width, 440))
        Wait(function() return D._columns == Columns and (D.Root.AbsoluteSize.X >= 430) == (Columns == 2) end)
    end
    local function Near(A, B) return math.abs(A - B) <= 1.1 end
    local function Reject(F) assert(not pcall(F), "Expected validation error") end
    local function Gone(C)
        assert(C:IsDestroyed() and C.Root.Parent == nil and C._onDestroyed == nil and C._onLayoutChanged == nil)
    end
    local function Empty(D)
        assert(#D:GetCards() == 0 and #D._cards == 0 and next(D._cardsById) == nil)
    end

    Test("01 | Default configuration mounts eight stat cards", function()
        local _, _, D = New(true)
        assert(#D:GetCards() == 8 and #D._grid:GetChildren() == 8)
        for _, Key in Default do assert(D:GetCard(Key), "Missing " .. Key) end
    end)
    Test("02 | Default stat order is exact", function()
        local _, _, D = New(true); local Cards = D:GetCards()
        for I, Key in Default do
            assert(Cards[I] == D:GetCard(Key) and Cards[I].Root.LayoutOrder == I)
        end
    end)
    Test("03 | Custom stats appear in requested order only", function()
        local _, _, D = New({Stats = {"Time", "FPS", "Game"}}); local Cards = D:GetCards()
        assert(#Cards == 3 and Cards[1] == D:GetCard("Time") and Cards[2] == D:GetCard("FPS") and Cards[3] == D:GetCard("Game"))
        assert(D:GetCard("Ping") == nil and D:GetCard("Uptime") == nil)
    end)
    Test("04 | SectionName is rendered instead of Overview", function()
        local _, _, D = New({SectionName = "Session data"})
        assert(D.Root.Heading.Text == "Session data" and D.Root.Heading.Visible)
    end)
    Test("05 | Default section is System info", function()
        local _, _, D = New(true)
        assert(D.Root.Heading.Text == "System info")
    end)
    Test("06 | Empty stats hide entire stats area", function()
        local _, _, D = New({Stats = {}})
        Empty(D)
        assert(not D.Root.Heading.Visible and not D._grid.Visible and D._grid.Size.Y.Offset == 0)
        assert(D.Root.Size.Y.Offset == D._welcome.Root.Size.Y.Offset)
    end)
    Test("07 | Home disabled creates no grid", function()
        local W = New(false); local T = W:CreateTab({Name = "Main"})
        assert(W._homeTab == nil and T.Page:FindFirstChild("HomeDashboard") == nil)
    end)
    Test("08 | Legacy HomeTab alias uses configurable grid", function()
        local W, _, D = New(nil, {HomeTab = {Stats = {"FPS"}}})
        assert(W:GetTab("Home") and #D:GetCards() == 1 and D:GetCard("FPS"))
    end)
    Test("09 | Stat titles and Lucide icons", function()
        local _, _, D = New(true)
        local Icons = {"activity", "wifi", "terminal", "gamepad-2", "globe", "clock", "users", "timer"}
        for I, Key in Default do
            local C = D:GetCard(Key); local Icon = L:GetIcon(Icons[I])
            assert(C:GetTitle() == (if Key == "Region" then "Player Region" else Key) and C:GetIcon() == Icons[I] and Icon)
            assert(C.Root.Icon.Visible and C.Root.Icon.Image == Icon.Image)
        end
    end)
    Test("10 | Unprovided statistics remain unavailable, no fabricated data", function()
        -- All stats now have providers. Explicitly detach the fixture source
        -- and reset its card to exercise the unavailable rendering.
        local W, _, D = New({Stats = {"Uptime"}})
        W._homeTab._providers:Remove("Uptime"); D:GetCard("Uptime"):SetValue(nil)
        for _, C in D:GetCards() do
            assert(C:GetValue() == nil and C.Root.Value.Text == "Unavailable" and C.Root.Value.TextColor3 == W:GetPalette().Muted)
        end
        task.wait()
        for _, C in D:GetCards() do assert(C:GetValue() == nil) end
    end)
    Test("11 | Provider-style value updates preserve card identity", function()
        local W, _, D = New({Stats = {"FPS", "Uptime"}})
        W._homeTab._providers:Remove("FPS")
        W._homeTab._providers:Remove("Uptime"); D:GetCard("Uptime"):SetValue(nil)
        local C = D:GetCard("FPS"); local Object = C.Root
        C:SetValue(60); C:SetTone("Success"); C:SetValue(0)
        assert(C:GetValue() == 0 and C.Root.Value.Text == "0" and D:GetCard("FPS") == C and C.Root == Object)
        assert(D:GetCard("Uptime"):GetValue() == nil)
    end)
    Test("12 | Old placeholder regions are retired", function()
        local _, _, D = New(true)
        for _, Key in {"Environment", "Performance", "Session", "Changelog"} do
            assert(D:GetRegion(Key) == nil and D.Root:FindFirstChild(Key) == nil)
        end
        assert(D.Root.StatisticsGrid == D:GetRegion("Stats"))
    end)
    Test("13 | Wide layout has paired equal-width cards", function()
        local _, _, D = New(true); local A, B = D:GetCard("FPS").Root, D:GetCard("Ping").Root
        Wait(function()
            return Near(A.AbsoluteSize.X, B.AbsoluteSize.X) and Near(A.AbsolutePosition.Y, B.AbsolutePosition.Y)
                and Near(A.AbsoluteSize.X + B.AbsoluteSize.X + 10, D._grid.AbsoluteSize.X)
                and Near(B.AbsolutePosition.X - A.AbsolutePosition.X - A.AbsoluteSize.X, 10)
        end)
    end)
    Test("14 | Second row sits below first with correct gap", function()
        local _, _, D = New(true); local A, B = D:GetCard("FPS").Root, D:GetCard("Executor").Root
        Wait(function() return Near(B.AbsolutePosition.Y - A.AbsolutePosition.Y - A.AbsoluteSize.Y, 10) end)
    end)
    Test("15 | Odd last stat spans available width", function()
        local _, _, D = New({Stats = {"Game", "Ping", "FPS"}}); local C = D:GetCard("FPS").Root
        Wait(function() return Near(C.AbsoluteSize.X, D._grid.AbsoluteSize.X)
            and Near(C.AbsolutePosition.X, D._grid.AbsolutePosition.X) end)
    end)
    Test("16 | Single stat fills full row", function()
        local _, _, D = New({Stats = {"Time"}})
        Wait(function() return Near(D:GetCard("Time").Root.AbsoluteSize.X, D._grid.AbsoluteSize.X) end)
    end)
    Test("17 | Narrow width stacks all cards", function()
        local W, _, D = New(true); Resize(W, D, 500, 1)
        Wait(function()
            local Prev
            for _, C in D:GetCards() do
                if not Near(C.Root.AbsoluteSize.X, D._grid.AbsoluteSize.X) then return false end
                if Prev and not Near(C.Root.AbsolutePosition.Y - Prev.AbsolutePosition.Y - Prev.AbsoluteSize.Y, 10) then return false end
                Prev = C.Root
            end
            return true
        end)
    end)
    Test("18 | Re-expanding restores pair layout and same objects", function()
        local W, _, D = New(true); local Cards = D:GetCards()
        Resize(W, D, 500, 1); Resize(W, D, 720, 2)
        for I, C in Cards do assert(D:GetCards()[I] == C) end
        assert(Cards[1].Root.Size.X.Scale == 0.5 and Cards[2].Root.Size.X.Scale == 0.5)
    end)
    Test("19 | Detail expands both members of pair", function()
        local _, _, D = New({Stats = {"FPS", "Ping"}})
        local A, B = D:GetCard("FPS"), D:GetCard("Ping")
        A:SetDetail("Example")
        Wait(function() return A.Root.Size.Y.Offset == 73 and B.Root.Size.Y.Offset == 73 end)
        assert(A:_getPreferredHeight() == 73 and B:_getPreferredHeight() == 56)
    end)
    Test("20 | Clearing detail shrinks the paired row", function()
        local _, _, D = New({Stats = {"FPS", "Ping"}})
        local A, B = D:GetCard("FPS"), D:GetCard("Ping")
        A:SetDetail("Example"); Wait(function() return B.Root.Size.Y.Offset == 73 end)
        A:SetDetail(nil)
        Wait(function() return A.Root.Size.Y.Offset == 56 and B.Root.Size.Y.Offset == 56 end)
    end)
    Test("21 | Expanded rows reposition following cards", function()
        local _, _, D = New(true)
        local A, C = D:GetCard("FPS"), D:GetCard("Executor")
        local Before = C.Root.Position.Y.Offset
        A:SetDetail("More detail")
        Wait(function() return C.Root.Position.Y.Offset == Before + 17 end)
    end)
    Test("22 | Dashboard scroll canvas includes grid and user section", function()
        local W, H, D = New(true)
        W:SetSize(Vector2.new(500, 440))
        local S = H:CreateSection({Name = "Extra"})
        Wait(function() return D._columns == 1 and H.Page.AbsoluteCanvasSize.Y > H.Page.AbsoluteWindowSize.Y
            and S.Root.AbsolutePosition.Y >= D.Root.AbsolutePosition.Y + D.Root.AbsoluteSize.Y - 1 end)
    end)
    Test("23 | Theme and accent propagate to existing stat cards", function()
        local W, _, D = New(true); local A = D:GetCard("FPS")
        W._homeTab._providers:Remove("FPS")
        W._homeTab._providers:Remove("Uptime"); D:GetCard("Uptime"):SetValue(nil)
        A:SetValue(42); A:SetTone("Accent")
        W:SetTheme("Light"); W:SetAccent(Color3.fromRGB(20, 150, 180))
        local P = W:GetPalette()
        assert(A.Root.Value.TextColor3 == P.Accent and A.Root.BackgroundColor3 == P.Input and A.Root.Icon.ImageColor3 == P.Accent)
        assert(D:GetCard("Uptime").Root.Value.TextColor3 == P.Muted)
    end)
    Test("24 | Invalid or duplicate internal card creation atomic", function()
        local _, _, D = New({Stats = {"FPS"}})
        local Count = #D._grid:GetChildren()
        Reject(function() D:CreateCard("Stats", "FPS", {Title = "Duplicate"}) end)
        Reject(function() D:CreateCard("Environment", "Other", {Title = "Invalid region"}) end)
        Reject(function() D:CreateCard("Stats", "Bad", {Title = ""}) end)
        assert(#D:GetCards() == 1 and #D._grid:GetChildren() == Count and D:GetCard("Bad") == nil)
    end)
    Test("25 | Direct card destruction detaches and reflows", function()
        local _, _, D = New({Stats = {"FPS", "Ping", "Game"}})
        local A, B, C = D:GetCard("FPS"), D:GetCard("Ping"), D:GetCard("Game")
        A:Destroy(); Gone(A)
        assert(D:GetCard("FPS") == nil and #D:GetCards() == 2)
        Wait(function() return B.Root.Size.X.Scale == 0.5 and C.Root.Position.Y.Offset == 0 end)
    end)
    Test("26 | Clear cards collapses grid and leaves banner", function()
        local _, _, D = New(true)
        local Cards = D:GetCards(); D:ClearCards("Stats")
        for _, C in Cards do Gone(C) end
        Empty(D)
        Wait(function() return not D._grid.Visible and not D.Root.Heading.Visible and D.Root.Size.Y.Offset == D._welcome.Root.Size.Y.Offset end)
    end)
    Test("27 | Stats persist during window and tab visibility changes", function()
        local W, H, D = New(true); local A = D:GetCard("FPS")
        W._homeTab._providers:Remove("FPS"); A:SetValue(60)
        local T = W:CreateTab({Name = "Main"}); W:SelectTab(T); W:SelectTab(H)
        W:Hide(); W:Show(); W:Minimize(); W:Restore()
        assert(W:GetActiveTab() == H and D:GetCard("FPS") == A and A:GetValue() == 60)
    end)
    Test("28 | Settings and stat values independent per window", function()
        local W, _, A = New({Stats = {"Uptime", "Time"}})
        local X, _, B = New({Stats = {"Uptime", "Game"}})
        W._homeTab._providers:Remove("Uptime"); X._homeTab._providers:Remove("Uptime")
        B:GetCard("Uptime"):SetValue(nil)
        A:GetCard("Uptime"):SetValue(55)
        assert(B:GetCard("Uptime"):GetValue() == nil and B:GetCard("Time") == nil and A:GetCard("Game") == nil)
        W:Close(); assert(not B._destroyed and X:GetTabCount() == 1)
    end)
    Test("29 | Removing Home disposes all stat cards", function()
        local W, H, D = New(true); local Cards = D:GetCards()
        W:RemoveTab(H)
        for _, C in Cards do Gone(C) end
        Empty(D)
        assert(D._destroyed and #D._connections == 0 and D._grid.Parent == nil)
    end)
    Test("30 | DestroyAll disposes multiple grids", function()
        local _, _, A = New(true); local _, _, B = New({Stats = {"Game"}})
        local First, Second = A:GetCards(), B:GetCards()
        L:DestroyAll()
        for _, C in First do Gone(C) end
        for _, C in Second do Gone(C) end
        Empty(A); Empty(B); assert(A._destroyed and B._destroyed)
    end)
end
