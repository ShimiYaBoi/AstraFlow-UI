-- Stage 13.2.6 | Permanent BuiltInThemeIntegration regression.
return function(Context)
    local Expectations=require(script.Parent.Parent.AccentExpectations)
    -- Uses the library API and existing object visuals, without requiring internal source modules.
    local L = Context.Library
    local Names = {"Dark", "Light", "Midnight", "AMOLED", "Nord", "Rose", "Ocean", "Forest", "Obsidian", "Obsidian Cyan"}
    local Tokens = {"Background", "Surface", "Header", "Border", "Text", "Muted", "Accent", "Hover", "Input", "AccentText", "Success", "Warning", "Error"}
    local OriginalDefault, OriginalPolicy = L:GetDefaultTheme(), L:GetKeybindConflictPolicy()
    local OriginalNotifications = L:GetNotificationConfiguration()
    local RGB = Color3.fromRGB
    local Custom = RGB(35, 190, 160)
    local function Wait(F, Label)
        local Deadline = os.clock() + 5
        repeat if F() then return end; task.wait() until os.clock() >= Deadline
        error(Label or "Theme integration did not settle", 2)
    end
    local function Clear()
        L:DestroyAll(); L:ResetNotificationConfiguration(); L:SetDefaultTheme("Dark"); L:SetKeybindConflictPolicy("Allow")
        for _ = 1, 3 do task.wait() end
        assert(L:GetWindowCount() == 0 and L:GetKeybindCount() == 0 and L:GetPopupCount() == 0 and L:GetNotificationCount() == 0)
    end
    Context:Defer(function()
        local Clean, CleanupErr = xpcall(Clear, debug.traceback)
        L:SetDefaultTheme(OriginalDefault)
        L:ResetNotificationConfiguration()
        L:ConfigureNotifications(OriginalNotifications)
        L:SetKeybindConflictPolicy(OriginalPolicy)
        if not Clean then error(CleanupErr, 0) end
    end)
    local function Test(Name, Run)
        Context:Test(Name, function()
            local Ok, Err = xpcall(function() Clear(); Run() end, debug.traceback)
            local Clean, CleanupErr = xpcall(Clear, debug.traceback)
            if not Ok then error(Err, 0) end
            if not Clean then error(CleanupErr, 0) end
        end)
    end
    local function Match(A, B)
        for _, Key in ipairs(Tokens) do assert(typeof(A[Key]) == "Color3" and A[Key] == B[Key], "Palette mismatch: " .. Key) end
    end
    local function Near(A, B)
        return math.abs(A.R-B.R) < 0.001 and math.abs(A.G-B.G) < 0.001 and math.abs(A.B-B.B) < 0.001
    end
    local function New(Name, Extra)
        local C = {Title="Built-in integration", Icon="palette", Theme=Name, Loading=false, Home=false, FloatingToggle=false}
        for K,V in pairs(Extra or {}) do C[K] = V end
        return L:CreateWindow(C)
    end
    local function WindowVisual(W, P)
        Match(W:GetPalette(), P)
        Wait(function() return Near(W.Root.BackgroundColor3, P.Background)
            and Near(W.Sidebar.BackgroundColor3, P.Surface)
            and Near(W._titleBar.BackgroundColor3, P.Header)
            and Near(W._title.TextColor3, P.Text)
            and Near(W._titleIcon.ImageColor3, P.Accent) end, "Window theme visuals did not settle")
    end
    local function Components(W)
        local T = W:CreateTab({Name="Main", Icon="settings"}); local S = T:CreateSection({Name="Controls"})
        local C = {
            Button = S:CreateButton({Name="Action"}),
            Toggle = S:CreateToggle({Name="Flag", Default=true}),
            Slider = S:CreateSlider({Name="Level", Min=0, Max=100, Default=65}),
            Input = S:CreateInput({Name="Text", Default="Saved"}),
            Dropdown = S:CreateDropdown({Name="Choice", Options={"A","B","C"}, Default="B"}),
            Label = S:CreateLabel({Name="Label", Text="Label text"}),
            Paragraph = S:CreateParagraph({Name="Paragraph", Text="Paragraph text"}),
            Divider = S:CreateDivider({Name="Divider", Text="Group"}),
            Keybind = S:CreateKeybind({Name="Key", Default=Enum.KeyCode.F7}),
            ColorPicker = S:CreateColorPicker({Name="Color", Default=RGB(70,120,210)}),
            ProgressBar = S:CreateProgressBar({Name="Progress", Min=0, Max=100, Default=45, Animated=false}),
        }
        W:SelectTab(T)
        return T,S,C
    end
    local function ComponentPalette(S, C, P)
        Match(S:GetPalette(), P)
        for Name, O in pairs(C) do assert(O:GetType() == Name, Name); Match(O:GetPalette(), P) end
    end
    local function Values(C)
        assert(C.Toggle:GetValue() == true and C.Slider:GetValue() == 65 and C.Input:GetValue() == "Saved" and C.Dropdown:GetValue() == "B")
        assert(C.Keybind:GetValue() == Enum.KeyCode.F7 and C.ColorPicker:GetValue() == RGB(70,120,210) and C.ProgressBar:GetValue() == 45)
    end
    local function HomePalette(W, P)
        local D = W._homeTab._dashboard; local B = D._welcome
        assert(B.Root.Welcome.TextColor3 == P.Text and B.Root.Greeting.TextColor3 == P.Muted)
        assert(B.Root.Accent.BackgroundColor3 == P.Accent and B.Root.BackgroundColor3 == P.Surface:Lerp(P.Accent,0.09))
        local Card = assert(D:GetCard("Time"))
        assert(Card.Root.BackgroundColor3 == P.Input and Card.Root.Icon.ImageColor3 == P.Accent and Card.Root.Title.TextColor3 == P.Muted)
        return D, Card
    end
    local function PillPalette(W, P)
        local F = assert(W._floatingToggle, "Missing enabled floating toggle")
        assert(F.Root.BackgroundColor3 == P.Surface and F._stroke.Color == P.Accent and F._icon.ImageColor3 == P.Accent and F._label.TextColor3 == P.Text)
        return F
    end
    local function LoadingPalette(W, P)
        local S = assert(W._loading, "Missing loading controller")
        assert(S.Root.BackgroundColor3 == P.Surface and S._status.TextColor3 == P.Text)
        assert(S._progressTrack.BackgroundColor3 == P.Input and S._progressFill.BackgroundColor3 == P.Accent and S._percentageLabel.TextColor3 == P.Accent)
        return S
    end
    local function Complete(W, H)
        assert(H:Complete())
        Wait(function() return H:IsComplete() and W:IsVisible() end, "Loading completion timed out")
    end

    -- Four test families for every built-in (40 executions).
    for Index, Name in ipairs(Names) do
        local Next = Names[Index % #Names + 1]
        Test(Name .. " | Window, navigation and all 11 components", function()
            local W = New(Name); local T,S,C = Components(W); local P = L:GetTheme(Name)
            WindowVisual(W,P); ComponentPalette(S,C,P); Values(C)
            assert(W:GetTheme() == Name and W:GetActiveTab() == T and S:GetComponentCount() == 11)
        end)
        Test(Name .. " | Home and floating toggle visuals", function()
            local W = New(Name,{Home={Anonymous=true,Stats={"Time"}},FloatingToggle=true})
            local P = L:GetTheme(Name); local H = assert(W:GetHomeTab()); local D,Card = HomePalette(W,P); local F = PillPalette(W,P)
            W:SetTheme(Next); local NP = L:GetTheme(Next); HomePalette(W,NP); PillPalette(W,NP)
            assert(W:GetHomeTab() == H and W._homeTab._dashboard == D and D:GetCard("Time") == Card and W._floatingToggle == F)
        end)
        Test(Name .. " | Loading palette, live update and completion", function()
            local W = New(Name,{Loading={AutoComplete=false, MinimumDuration=0, Animations=false},FloatingToggle=true})
            local H = assert(W:GetLoadingScreen()); local P = L:GetTheme(Name); local S = LoadingPalette(W,P)
            assert(not H:IsComplete() and not W:IsVisible() and W._floatingToggle == nil)
            W:SetTheme(Next); local NP = L:GetTheme(Next); assert(LoadingPalette(W,NP) == S and W:GetLoadingScreen() == H)
            Complete(W,H); WindowVisual(W,NP); PillPalette(W,NP)
        end)
        Test(Name .. " | Notification, popup and dialog palettes", function()
            L:SetDefaultTheme(Name); local W = New(Name); local P = L:GetTheme(Name)
            local N = L:Notify({Title="Status",Type="Success",Duration=10})
            local Popup = L:CreatePopup({Title="Popup",Animations=false})
            local D = W:Dialog({Title="Dialog",Style="Confirm"})
            assert(Popup:GetTheme() == Name and W:GetActiveDialog() == D and N:GetType() == "Success")
            Match(N:GetPalette(),P); Match(Popup:GetPalette(),P); Match(D:GetPalette(),P)
        end)
    end

    -- Eight cross-theme behavior checks.
    Test("41 | All ten themes cycle without replacing components", function()
        local W = New("Dark"); local T,S,C = Components(W)
        for _, Name in ipairs(Names) do
            W:SetTheme(Name); ComponentPalette(S,C,L:GetTheme(Name)); Values(C)
            assert(W:GetActiveTab() == T and S:GetComponent("Flag") == C.Toggle)
        end
        WindowVisual(W,L:GetTheme(Names[#Names]))
    end)
    Test("42 | Global switching updates independent windows and popup, preserving override", function()
        local W = New("Dark",{Accent=Custom}); local X = New("Light",{ToggleKey=Enum.KeyCode.F8})
        local P = L:CreatePopup({Theme="Dark",Title="Popup",Animations=false})
        for _, Name in ipairs(Names) do
            L:SetTheme(Name); local Expected = L:GetTheme(Name); local Override = Expectations.Resolve(L,Name,Custom)
            Match(W:GetPalette(),Override); Match(X:GetPalette(),Expected); Match(P:GetPalette(),Expected)
            assert(W:GetTheme() == Name and X:GetTheme() == Name and P:GetTheme() == Name)
        end
    end)
    Test("43 | Explicit notification override remains independent of global theme", function()
        L:ConfigureNotifications({Theme="Ocean", Accent=Custom}); local N = L:Notify({Title="Override",Duration=10})
        local P = Expectations.Resolve(L,"Ocean",Custom)
        L:SetTheme("Forest"); Match(N:GetPalette(),P)
        local C = L:GetNotificationConfiguration(); assert(C.Theme == "Ocean" and C.Accent == Custom)
    end)
    Test("44 | All four explicit component color overrides survive every palette", function()
        local W = New("Dark"); local T = W:CreateTab({Name="Overrides"})
        local A = T:CreateLabel({Name="Label",Text="Label",Color=Custom}); local B = T:CreateParagraph({Name="Paragraph",Text="Paragraph",Color=Custom})
        local C = T:CreateDivider({Name="Divider",Text="Group",Color=Custom}); local D = T:CreateProgressBar({Name="Progress",Default=30,Color=Custom,Animated=false})
        for _, Name in ipairs(Names) do W:SetTheme(Name); assert(A:GetColor() == Custom and B:GetColor() == Custom and C:GetColor() == Custom and D:GetColor() == Custom and D:GetValue() == 30) end
    end)
    Test("45 | Hidden window and pill receive theme changes", function()
        local W = New("Midnight",{FloatingToggle=true}); local F = PillPalette(W,L:GetTheme("Midnight")); assert(W:Hide())
        for _, Name in ipairs(Names) do W:SetTheme(Name); Match(W:GetPalette(),L:GetTheme(Name)); assert(PillPalette(W,L:GetTheme(Name)) == F and not W:IsVisible()) end
        assert(W:Show()); WindowVisual(W,L:GetTheme(Names[#Names]))
    end)
    Test("46 | Active modal and global toast update with their theme owners", function()
        local W = New("Dark"); local D = W:Dialog({Title="Dialog",Style="Confirm"}); local N = L:Notify({Title="Notice",Duration=10})
        L:SetTheme("Rose"); Match(D:GetPalette(),L:GetTheme("Rose")); Match(N:GetPalette(),L:GetTheme("Rose")); assert(W:GetActiveDialog() == D)
        L:SetTheme("Ocean"); Match(D:GetPalette(),L:GetTheme("Ocean")); Match(N:GetPalette(),L:GetTheme("Ocean")); assert(W:GetActiveDialog() == D)
    end)
    Test("47 | Default theme affects future objects without recoloring existing ones", function()
        local W = New("Dark"); L:SetDefaultTheme("Nord"); local X = New(nil,{ToggleKey=Enum.KeyCode.F8}); local P = L:CreatePopup({Title="Default",Animations=false})
        assert(X:GetTheme() == "Nord" and P:GetTheme() == "Nord" and W:GetTheme() == "Dark")
        Match(X:GetPalette(),L:GetTheme("Nord")); Match(P:GetPalette(),L:GetTheme("Nord")); Match(W:GetPalette(),L:GetTheme("Dark"))
    end)
    Test("48 | Invalid switch is atomic and DestroyAll allows recreation", function()
        local W = New("Forest"); local Before = W:GetPalette(); assert(not pcall(function() W:SetTheme("__invalid_builtin_theme__") end)); Match(W:GetPalette(),Before); assert(W:GetTheme() == "Forest")
        L:DestroyAll(); local X = New("Ocean"); assert(X:GetTheme() == "Ocean"); Match(X:GetPalette(),L:GetTheme("Ocean"))
    end)
end
