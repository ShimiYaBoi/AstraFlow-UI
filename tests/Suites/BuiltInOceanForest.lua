-- Stage 13.2.6 | Permanent BuiltInOceanForest regression.
return function(Context)
    local Root = game:GetService("ReplicatedStorage"):WaitForChild("AstralFlow")
    local L = Context.Library
    local Theme = require(Root.Core.Theme)
    local Ocean = require(Root.Themes.Ocean)
    local Forest = require(Root.Themes.Forest)
    local Prefix = "OceanForestTest_" .. game:GetService("HttpService"):GenerateGUID(false) .. "_"
    local OriginalDefault = L:GetDefaultTheme()
    local OriginalPolicy = L:GetKeybindConflictPolicy()
    local Tokens = {"Background", "Surface", "Header", "Border", "Text", "Muted", "Accent", "Hover", "Input", "AccentText", "Success", "Warning", "Error"}
    local Known = {}; for _, Key in ipairs(Tokens) do Known[Key] = true end
    local RGB = Color3.fromRGB
    local function Clear()
        L:DestroyAll(); L:SetKeybindConflictPolicy("Allow"); L:SetDefaultTheme("Dark")
        for _ = 1, 3 do task.wait() end
        assert(L:GetWindowCount() == 0 and L:GetKeybindCount() == 0 and L:GetPopupCount() == 0 and L:GetNotificationCount() == 0)
    end
    Context:Defer(function()
        local Clean, CleanupErr = xpcall(Clear, debug.traceback)
        L:SetDefaultTheme(OriginalDefault)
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
    local function Complete(P)
        local Count = 0
        for Key, Value in pairs(P) do
            assert(Known[Key] and typeof(Value) == "Color3", tostring(Key))
            for _, V in ipairs({Value.R, Value.G, Value.B}) do assert(V >= 0 and V <= 1, Key) end
            Count += 1
        end
        assert(Count == #Tokens)
        for _, Key in ipairs(Tokens) do assert(typeof(P[Key]) == "Color3", Key) end
    end
    local function Same(A, B)
        Complete(A); Complete(B); for _, Key in ipairs(Tokens) do assert(A[Key] == B[Key], Key) end
    end
    local function Reject(F)
        assert(not pcall(F), "Expected validation rejection")
    end
    local function Linear(V)
        if V <= 0.04045 then return V / 12.92 end
        return ((V + 0.055) / 1.055) ^ 2.4
    end
    local function Luminance(C)
        return 0.2126 * Linear(C.R) + 0.7152 * Linear(C.G) + 0.0722 * Linear(C.B)
    end
    local function Contrast(A, B)
        local X, Y = Luminance(A), Luminance(B)
        return (math.max(X, Y) + 0.05) / (math.min(X, Y) + 0.05)
    end
    local function Readable(P, Text, Background)
        local Ratio = Contrast(P[Text], P[Background]); assert(Ratio >= 4.5, Text .. " on " .. Background .. ": " .. tostring(Ratio))
    end
    local function New(Name, Extra)
        local C = {Title="Built-in theme test", Theme=Name, Loading=false, Home=false, FloatingToggle=false}
        for K,V in pairs(Extra or {}) do C[K] = V end
        return L:CreateWindow(C)
    end

    Test("01 | Ocean module contains complete schema", function() Complete(Ocean); assert(table.isfrozen(Ocean)) end)
    Test("02 | Forest module contains complete schema", function() Complete(Forest); assert(table.isfrozen(Forest)) end)
    Test("03 | Ocean registered at startup", function() assert(Theme.Exists("Ocean")); Same(Theme.Get("Ocean"), Ocean) end)
    Test("04 | Forest registered at startup", function() assert(Theme.Exists("Forest")); Same(Theme.Get("Forest"), Forest) end)
    Test("05 | Public sorted names contain all ten built-ins", function()
        local Names = L:GetThemes(); for _, N in ipairs({"AMOLED", "Dark", "Forest", "Light", "Midnight", "Nord", "Obsidian", "Obsidian Cyan", "Ocean", "Rose"}) do assert(table.find(Names, N), N) end
        for I = 2, #Names do assert(Names[I-1] < Names[I]) end
    end)
    Test("06 | Dark, Midnight and Nord remain unchanged", function() Same(L:GetTheme("Dark"), require(Root.Themes.Dark)); assert(L:GetTheme("Dark").Background == RGB(17,16,25)); Same(L:GetTheme("Midnight"), require(Root.Themes.Midnight)); assert(L:GetTheme("Midnight").Accent == RGB(129,140,248)); Same(L:GetTheme("Nord"), require(Root.Themes.Nord)); assert(L:GetTheme("Nord").Accent == RGB(136,192,208)) end)
    Test("07 | Light, AMOLED and Rose remain unchanged", function() Same(L:GetTheme("Light"), require(Root.Themes.Light)); assert(L:GetTheme("Light").Background == RGB(245,244,250)); Same(L:GetTheme("AMOLED"), require(Root.Themes.AMOLED)); assert(L:GetTheme("AMOLED").Background == RGB(0,0,0)); Same(L:GetTheme("Rose"), require(Root.Themes.Rose)); assert(L:GetTheme("Rose").Accent == RGB(244,114,168)) end)
    Test("08 | Dark still the default", function() assert(L:GetDefaultTheme() == "Dark"); Same(Theme.Get(), L:GetTheme()) end)
    Test("09 | Ocean approved palette", function()
        local P = L:GetTheme("Ocean"); assert(P.Background == RGB(8,27,41) and P.Surface == RGB(16,43,60) and P.Border == RGB(32,69,87) and P.Accent == RGB(34,211,238) and P.Text == RGB(224,242,254) and P.Muted == RGB(139,174,191))
    end)
    Test("10 | Forest approved palette", function()
        local P = L:GetTheme("Forest"); assert(P.Background == RGB(16,28,22) and P.Surface == RGB(25,43,33) and P.Border == RGB(48,75,57) and P.Accent == RGB(74,222,128) and P.Text == RGB(236,253,245) and P.Muted == RGB(147,181,160))
    end)
    Test("11 | Ocean primary text contrast", function() for _, B in ipairs({"Background","Surface","Header","Input","Hover"}) do Readable(Ocean, "Text", B) end end)
    Test("12 | Forest primary text contrast", function() for _, B in ipairs({"Background","Surface","Header","Input","Hover"}) do Readable(Forest, "Text", B) end end)
    Test("13 | Ocean muted text contrast", function() for _, B in ipairs({"Background","Surface","Header","Input"}) do Readable(Ocean, "Muted", B) end end)
    Test("14 | Forest muted text contrast", function() for _, B in ipairs({"Background","Surface","Header","Input"}) do Readable(Forest, "Muted", B) end end)
    Test("15 | Ocean accent foreground contrast", function() Readable(Ocean, "AccentText", "Accent") end)
    Test("16 | Forest accent foreground contrast", function() Readable(Forest, "AccentText", "Accent") end)
    Test("17 | Ocean status colors readable", function() for _, K in ipairs({"Success","Warning","Error"}) do Readable(Ocean, K, "Surface") end end)
    Test("18 | Forest status colors readable", function() for _, K in ipairs({"Success","Warning","Error"}) do Readable(Forest, K, "Surface") end end)
    Test("19 | Ocean palette snapshots detached", function() local P = L:GetTheme("Ocean"); P.Accent = RGB(255,0,0); Same(L:GetTheme("Ocean"), Ocean) end)
    Test("20 | Forest palette snapshots detached", function() local P = L:GetTheme("Forest"); P.Background = RGB(255,255,255); Same(L:GetTheme("Forest"), Forest) end)
    Test("21 | Built-in name reservation and case sensitivity", function()
        Reject(function() L:RegisterTheme("Ocean", {}) end); Reject(function() L:RegisterTheme("Forest", {}) end)
        Reject(function() L:GetTheme("ocean") end); Reject(function() L:GetTheme("forest") end)
        Same(L:GetTheme("Ocean"), Ocean); Same(L:GetTheme("Forest"), Forest)
    end)
    Test("22 | Custom theme can inherit Ocean", function()
        local Name = Prefix .. "O"; L:RegisterTheme(Name, {Accent = RGB(0,200,180)}, "Ocean"); local Expected = Theme.Get("Ocean"); Expected.Accent = RGB(0,200,180); Same(L:GetTheme(Name), Expected)
    end)
    Test("23 | Custom theme can inherit Forest", function()
        local Name = Prefix .. "F"; L:RegisterTheme(Name, {Border = RGB(70,70,70)}, "Forest"); local Expected = Theme.Get("Forest"); Expected.Border = RGB(70,70,70); Same(L:GetTheme(Name), Expected)
    end)
    Test("24 | Ocean window constructor", function() local W = New("Ocean"); assert(W:GetTheme() == "Ocean"); Same(W:GetPalette(), Ocean) end)
    Test("25 | Forest window constructor", function() local W = New("Forest"); assert(W:GetTheme() == "Forest"); Same(W:GetPalette(), Forest) end)
    Test("26 | Windows remain independent", function()
        local A = New("Ocean"); local B = New("Forest", {ToggleKey=Enum.KeyCode.F8}); Same(A:GetPalette(), Ocean); Same(B:GetPalette(), Forest); assert(A:GetTheme() ~= B:GetTheme())
    end)
    Test("27 | Runtime switch preserves component identity and value", function()
        local W = New("Ocean"); local T = W:CreateTab({Name="Main"}); local X = T:CreateToggle({Name="Enabled", Default=true})
        W:SetTheme("Forest"); assert(X:GetValue() and T:GetComponent("Enabled") == X); Same(W:GetPalette(), Forest)
        W:SetTheme("Ocean"); assert(X:GetValue() and T:GetComponent("Enabled") == X); Same(W:GetPalette(), Ocean)
    end)
    Test("28 | Accent override and reset work on both new themes", function()
        local Override = RGB(20,210,180); local W = New("Ocean", {Accent=Override}); assert(W:GetPalette().Accent == Override)
        W:SetTheme("Forest"); assert(W:GetPalette().Accent == Override); W:ResetAccent(); Same(W:GetPalette(), Forest)
        W:SetTheme("Ocean"); Same(W:GetPalette(), Ocean)
    end)
    Test("29 | Registered default resolves new windows", function()
        L:SetDefaultTheme("Ocean"); local A = New(nil); Same(A:GetPalette(), Ocean)
        L:SetDefaultTheme("Forest"); local B = New(nil, {ToggleKey=Enum.KeyCode.F8}); Same(B:GetPalette(), Forest); Same(A:GetPalette(), Ocean)
    end)
    Test("30 | Global theme switch accepts both new names", function()
        local W = New("Dark"); L:SetTheme("Ocean"); assert(L:GetDefaultTheme() == "Ocean"); Same(W:GetPalette(), Ocean)
        L:SetTheme("Forest"); assert(L:GetDefaultTheme() == "Forest"); Same(W:GetPalette(), Forest)
    end)
end
