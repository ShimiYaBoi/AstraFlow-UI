-- Stage 12.1.7 | Permanent Home regression (Modular and Standalone).
return function(Context)
    local L = Context.Library
    local V, U = Vector2.new, UDim2.fromOffset
    local Policy, DefaultTheme = L:GetKeybindConflictPolicy(), L:GetDefaultTheme()
    local function Clear()
        L:DestroyAll()
        L:SetKeybindConflictPolicy("Allow")
        L:SetDefaultTheme(DefaultTheme)
        task.wait()
        assert(L:GetWindowCount() == 0 and L:GetKeybindCount() == 0)
    end
    Context:Defer(function()
        local Ok, Err = xpcall(Clear, debug.traceback)
        L:SetKeybindConflictPolicy(Policy)
        L:SetDefaultTheme(DefaultTheme)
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
        error(Label or "Responsive home layout timed out", 2)
    end
    local function Near(A, B) return math.abs(A - B) <= 1.1 end
    local function New(Home, Extra)
        local C = {Title = "Home integration test", Home = if Home == nil then true else Home,
            FloatingToggle = false, Theme = "Dark", Responsive = true, Size = V(720, 440), MinSize = V(200, 150)}
        for K, Value in pairs(Extra or {}) do C[K] = Value end
        local W = L:CreateWindow(C)
        local H = W._homeTab:GetTab(); local D = W._homeTab._dashboard
        local View = V(1200, 900)
        W._viewport = function() return View end
        W._lastViewport = View
        W.Root.Position = U(100, 100); W.Root.Size = U(720, 440); W:_rememberNormal()
        Wait(function() return W.Root.AbsoluteSize.X == 720 and not D._compact and D._columns == 2 end)
        local function SetView(X, Y)
            View = V(X, Y)
            W:_onViewportChanged()
            task.wait()
        end
        return W, H, D, SetView
    end
    local function Layout(W, H, D, Compact, Columns)
        Wait(function()
            return W._compact == Compact and H._compact == Compact
                and D._compact == Compact and D._welcome._compact == Compact
                and D._columns == Columns and D._lastWidth == D.Root.AbsoluteSize.X
        end, "Responsive modes did not settle")
        for _, C in D:GetCards() do
            assert(C._compact == Compact and C.Root.Value.TextSize == (if Compact then 19 else 18))
        end
    end
    local function Resize(W, H, D, X, Compact, Columns)
        W:SetSize(V(X, 440))
        Layout(W, H, D, Compact, Columns)
    end
    local function Palette(W, H, D)
        local P = W:GetPalette()
        assert(D.Root.Heading.TextColor3 == P.Text)
        local B = D._welcome
        assert(B.Root.Welcome.TextColor3 == P.Text and B.Root.Greeting.TextColor3 == P.Muted
            and B.Root.Accent.BackgroundColor3 == P.Accent
            and B.Root.BackgroundColor3 == P.Surface:Lerp(P.Accent, 0.09)
            and B._stroke.Color == P.Border:Lerp(P.Accent, 0.20))
        for _, C in D:GetCards() do
            assert(C.Root.BackgroundColor3 == P.Input and C._stroke.Color == P.Border
                and C.Root.Icon.ImageColor3 == P.Accent and C.Root.Title.TextColor3 == P.Muted
                and C.Root.Detail.TextColor3 == P.Muted)
            local Expected = if C:GetValue() == nil then P.Muted elseif C:GetTone() == "Default" then P.Text else P[C:GetTone()]
            assert(C.Root.Value.TextColor3 == Expected)
        end
        if H._description then Wait(function() return H._description.TextColor3 == P.Muted end, "Description theme did not settle") end
    end

    Test("01 | Regular desktop uses existing card dimensions", function()
        local W, H, D = New(); Layout(W, H, D, false, 2)
        local C = D:GetCard("FPS")
        assert(C.Root.Size.Y.Offset == 56 and C.Root.Title.TextSize == 12 and C.Root.Icon.Size == U(18, 18))
    end)
    Test("02 | Compact narrow mode expands font and card height", function()
        local W, H, D = New(); Resize(W, H, D, 390, true, 1)
        local C = D:GetCard("FPS")
        assert(C.Root.Size.Y.Offset == 64 and C.Root.Title.TextSize == 13 and C.Root.Icon.Size == U(20, 20))
    end)
    Test("03 | Compact wide content still uses two columns", function()
        local W, H, D = New(); Resize(W, H, D, 500, true, 2)
        assert(D:GetCard("FPS").Root.Size.X.Scale == 0.5)
    end)
    Test("04 | Regular narrow content may use one column", function()
        local W, H, D = New(); Resize(W, H, D, 600, false, 1)
        assert(D:GetCard("FPS").Root.Size.X.Scale == 1)
    end)
    Test("05 | Desktop recovery restores fonts, icons and size", function()
        local W, H, D = New(); local C = D:GetCard("FPS")
        Resize(W, H, D, 390, true, 1); Resize(W, H, D, 720, false, 2)
        assert(C.Root.Size.Y.Offset == 56 and C.Root.Value.TextSize == 18 and C.Root.Icon.Size == U(18, 18))
        assert(D._welcome.Root.Welcome.TextSize == 21 and D.Root.Heading.TextSize == 18)
    end)
    Test("06 | Resize preserves card identities, values and tone", function()
        local W, H, D = New(); local A = D:GetCards(); local C = A[1]
        W._homeTab._providers:Remove("FPS")
        C:SetValue(60); C:SetTone("Success")
        Resize(W, H, D, 390, true, 1); Resize(W, H, D, 720, false, 2)
        for I, Card in A do assert(D:GetCards()[I] == Card) end
        assert(C:GetValue() == 60 and C:GetTone() == "Success")
    end)
    Test("07 | Compact paired rows grow for detail", function()
        local W, H, D = New(); Resize(W, H, D, 500, true, 2)
        local A, B = D:GetCard("FPS"), D:GetCard("Ping")
        A:SetDetail("Example")
        Wait(function() return A.Root.Size.Y.Offset == 83 and B.Root.Size.Y.Offset == 83 end)
        assert(B:_getPreferredHeight() == 64 and A.Root.Detail.TextSize == 12)
    end)
    Test("08 | Compact paired rows shrink after detail clears", function()
        local W, H, D = New(); Resize(W, H, D, 500, true, 2)
        local A, B = D:GetCard("FPS"), D:GetCard("Ping")
        A:SetDetail("Example"); Wait(function() return B.Root.Size.Y.Offset == 83 end)
        A:SetDetail(nil); Wait(function() return A.Root.Size.Y.Offset == 64 and B.Root.Size.Y.Offset == 64 end)
    end)
    Test("09 | Odd last card stays full-width across modes", function()
        local W, H, D = New({Stats = {"FPS", "Ping", "Game"}})
        local C = D:GetCard("Game")
        Resize(W, H, D, 500, true, 2); assert(C.Root.Size.X.Scale == 1)
        Resize(W, H, D, 390, true, 1); assert(C.Root.Size.X.Scale == 1)
    end)
    Test("10 | Newly mounted internal card inherits compact and palette", function()
        local W, H, D = New(); Resize(W, H, D, 390, true, 1)
        W:SetTheme("Light")
        local C = D:CreateCard("Stats", "sample", {Title = "Sample", Value = 0})
        assert(C._compact and C:_getPreferredHeight() == 64 and C.Root.BackgroundColor3 == W:GetPalette().Input)
    end)
    Test("11 | Compact title and description remain inside navigation button", function()
        local W, H, D = New(); Resize(W, H, D, 390, true, 1)
        Wait(function()
            local Desc = H.NavigationButton.Description
            return Desc.AbsolutePosition.Y >= H.NavigationButton.AbsolutePosition.Y
                and Desc.AbsolutePosition.Y + Desc.AbsoluteSize.Y <= H.NavigationButton.AbsolutePosition.Y + H.NavigationButton.AbsoluteSize.Y
        end)
    end)
    Test("12 | Synthetic phone portrait and landscape refit", function()
        local W, H, D, View = New(); local C = D:GetCard("FPS")
        View(390, 844); Layout(W, H, D, true, 1)
        View(844, 390); Layout(W, H, D, false, 2)
        View(390, 844); Layout(W, H, D, true, 1)
        assert(D:GetCard("FPS") == C)
    end)
    Test("13 | Synthetic tablet and desktop recovery", function()
        local W, H, D, View = New()
        View(390, 844); Layout(W, H, D, true, 1)
        View(768, 1024); Layout(W, H, D, false, 2)
        assert(W:GetSize().X == 720)
    end)
    Test("14 | Responsive false preserves regular metrics", function()
        local W, H, D = New(true, {Responsive = false})
        Resize(W, H, D, 390, false, 1)
        assert(D:GetCard("FPS").Root.Size.Y.Offset == 56 and D._welcome.Root.Welcome.TextSize == 21)
    end)
    Test("15 | Long compact welcome wraps inside banner", function()
        local W, H, D = New({Greeting = string.rep("Good to see you in the dashboard. ", 8)})
        local B = D._welcome; local Before = B.Root.Size.Y.Offset
        Resize(W, H, D, 320, true, 1)
        Wait(function() return B.Root.Size.Y.Offset > Before and Near(B.Root.AbsoluteSize.X, D.Root.AbsoluteSize.X) end)
        assert(B.Root.Welcome.TextSize == 20 and B.Root.Greeting.TextWrapped)
        Wait(function() return B.Root.Greeting.AbsolutePosition.Y + B.Root.Greeting.AbsoluteSize.Y <= B.Root.AbsolutePosition.Y + B.Root.AbsoluteSize.Y + 1 end)
    end)
    Test("16 | Compact grid remains scrollable with custom section", function()
        local W, H, D = New(); Resize(W, H, D, 320, true, 1)
        local S = H:CreateSection({Name = "Extra"})
        Wait(function()
            return H.Page.AbsoluteCanvasSize.Y > H.Page.AbsoluteWindowSize.Y
                and S.Root.AbsolutePosition.Y >= D.Root.AbsolutePosition.Y + D.Root.AbsoluteSize.Y - 1
        end)
    end)
    Test("17 | Empty stats remain collapsed in compact and regular", function()
        local W, H, D = New({Stats = {}})
        Resize(W, H, D, 390, true, 1)
        assert(not D._grid.Visible and not D.Root.Heading.Visible and D.Root.Size.Y.Offset == D._welcome.Root.Size.Y.Offset)
        Resize(W, H, D, 720, false, 2)
        assert(not D._grid.Visible and D.Root.Size.Y.Offset == D._welcome.Root.Size.Y.Offset)
    end)
    Test("18 | Dark and light palettes reach every home visual", function()
        local W, H, D = New(); Palette(W, H, D)
        W:SetTheme("Light"); Palette(W, H, D)
        W:SetTheme("Dark"); Palette(W, H, D)
    end)
    Test("19 | Accent changes and reset propagate", function()
        local W, H, D = New(); local C = D:GetCard("FPS")
        W._homeTab._providers:Remove("FPS")
        C:SetValue(60); C:SetTone("Accent")
        W:SetAccent(Color3.fromRGB(30, 180, 160)); Palette(W, H, D)
        W:ResetAccent(); Palette(W, H, D)
        assert(C.Root.Value.TextColor3 == L:GetTheme("Dark").Accent)
    end)
    Test("20 | Registered custom theme uses entire palette", function()
        local ThemeName = "HomeIntegrationTestTheme"
        if not table.find(L:GetThemes(), ThemeName) then
            L:RegisterTheme(ThemeName, {Accent = Color3.fromRGB(70, 150, 210), Input = Color3.fromRGB(35, 45, 55),
                Muted = Color3.fromRGB(170, 180, 200), Success = Color3.fromRGB(45, 210, 170)})
        end
        local W, H, D = New(true, {Theme = ThemeName})
        W._homeTab._providers:Remove("FPS")
        D:GetCard("FPS"):SetValue(60); D:GetCard("FPS"):SetTone("Success")
        Palette(W, H, D)
    end)
    Test("21 | Semantic tones survive theme switch in compact", function()
        local W, H, D = New(); Resize(W, H, D, 500, true, 2)
        local Tones = {"Default", "Accent", "Success", "Warning", "Error"}
        local Cards = D:GetCards()
        for _, Key in {"FPS","Ping","Executor","Game","Region"} do W._homeTab._providers:Remove(Key) end
        for I, Tone in Tones do Cards[I]:SetValue(I); Cards[I]:SetTone(Tone) end
        W:SetTheme("Light"); Palette(W, H, D)
        for I, Tone in Tones do assert(Cards[I]:GetTone() == Tone) end
    end)
    Test("22 | Global theme propagates across independent windows", function()
        local W, H, D = New(); local X, T, E = New()
        local Custom = Color3.fromRGB(85, 160, 200); X:SetAccent(Custom)
        L:SetTheme("Light"); Palette(W, H, D); Palette(X, T, E)
        assert(X:GetPalette().Accent == Custom)
    end)
    Test("23 | Inactive Home receives compact and theme changes", function()
        local W, H, D = New(); local T = W:CreateTab({Name = "Main"})
        W:SelectTab(T); W:SetSize(V(390, 440))
        Wait(function() return W._compact and H._compact and D._compact and D:GetCard("FPS")._compact end)
        W:SetTheme("Light"); Palette(W, H, D)
        W:SelectTab(H); Layout(W, H, D, true, 1)
        assert(H.Page.Visible and D:GetCard("FPS").Root.Size.Y.Offset == 64)
    end)
    Test("24 | Hidden window receives palette changes", function()
        local W, H, D = New(); W:Hide(); W:SetTheme("Light"); Palette(W, H, D)
        W:Show(); assert(W:IsVisible() and W:GetActiveTab() == H)
    end)
    Test("25 | Minimize, maximize and restore preserve home objects", function()
        local W, H, D = New(); local C = D:GetCard("FPS")
        W:Minimize(); W:Restore(); W:Maximize(); W:Restore()
        Wait(function() return W.Root.AbsoluteSize.X == 720 and not W.IsMinimized and not W.IsMaximized end)
        assert(W:GetActiveTab() == H and D:GetCard("FPS") == C)
    end)
    Test("26 | Rapid width and theme transitions settle on final state", function()
        local W, H, D = New(); local C = D:GetCard("FPS")
        W:SetSize(V(390, 440)); W:SetTheme("Light")
        W:SetSize(V(600, 440)); W:SetTheme("Dark")
        W:SetSize(V(500, 440)); W:SetAccent(Color3.fromRGB(70, 190, 130))
        Layout(W, H, D, true, 2); Palette(W, H, D)
        assert(D:GetCard("FPS") == C and C.Root.Size.Y.Offset == 64)
    end)
    Test("27 | Value-only updates do not trigger reflow", function()
        -- Isolate this presentation test from asynchronously arriving stats.
        local _, _, D = New({Stats = {}, ShowAvatar = false})
        local C = D:CreateCard("Stats", "Sample", {Title = "Sample"})
        Wait(function() return not D._queued end); task.wait()
        local Count = 0
        local Original = D._reflow
        D._reflow = function(Self) Count += 1; Original(Self) end
        for I = 1, 100 do C:SetValue(I) end
        task.wait(); task.wait()
        assert(Count == 0 and C:GetValue() == 100, "Value updates unexpectedly scheduled layout")
        D._reflow = Original
    end)
    Test("28 | Queued reflow becomes inert after Home removal", function()
        local W, H, D = New(); local C = D:GetCard("FPS")
        C:SetDetail("Pending reflow")
        W:RemoveTab(H); task.wait(); task.wait()
        assert(D._destroyed and not D._queued and #D._connections == 0 and C:IsDestroyed())
    end)
    Test("29 | Compact state and palette isolated between windows", function()
        local W, H, D = New(); local X, T, E = New()
        Resize(W, H, D, 390, true, 1); W:SetTheme("Light")
        assert(D._compact and not E._compact and X:GetTheme() == "Dark")
        assert(D:GetCard("FPS").Root.Size.Y.Offset == 64 and E:GetCard("FPS").Root.Size.Y.Offset == 56)
        Palette(W, H, D); Palette(X, T, E)
    end)
    Test("30 | DestroyAll disconnects responsive subscriptions", function()
        local W, H, D = New(); local X, T, E = New()
        Resize(W, H, D, 390, true, 1); local A, B = D:GetCards(), E:GetCards()
        L:DestroyAll(); task.wait()
        assert(D._destroyed and E._destroyed and #D._connections == 0 and #E._connections == 0)
        for _, C in A do assert(C:IsDestroyed() and C._onLayoutChanged == nil) end
        for _, C in B do assert(C:IsDestroyed() and C._onLayoutChanged == nil) end
    end)
end
