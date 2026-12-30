-- Stage 13.2.6 | Permanent BuiltInMidnightAMOLED regression.
return function(Context)
    local Root = game:GetService("ReplicatedStorage"):WaitForChild("AstralFlow")
    local L = Context.Library
    local Theme = require(Root.Core.Theme)
    local Midnight = require(Root.Themes.Midnight)
    local AMOLED = require(Root.Themes.AMOLED)
    local Prefix = "MidnightAMOLEDTest_" .. game:GetService("HttpService"):GenerateGUID(false) .. "_"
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

    Test("01 | Midnight module contains complete schema", function() Complete(Midnight); assert(table.isfrozen(Midnight)) end)
    Test("02 | AMOLED module contains complete schema", function() Complete(AMOLED); assert(table.isfrozen(AMOLED)) end)
    Test("03 | Midnight registered at startup", function() assert(Theme.Exists("Midnight")); Same(Theme.Get("Midnight"), Midnight) end)
    Test("04 | AMOLED registered at startup", function() assert(Theme.Exists("AMOLED")); Same(Theme.Get("AMOLED"), AMOLED) end)
    Test("05 | Public sorted names contain all ten built-ins", function()
        local Names = L:GetThemes(); for _, N in ipairs({"AMOLED", "Dark", "Forest", "Light", "Midnight", "Nord", "Obsidian", "Obsidian Cyan", "Ocean", "Rose"}) do assert(table.find(Names, N), N) end
        for I = 2, #Names do assert(Names[I-1] < Names[I]) end
    end)
    Test("06 | Original Dark fully preserved", function() Same(L:GetTheme("Dark"), require(Root.Themes.Dark)); assert(L:GetTheme("Dark").Background == RGB(17,16,25)) end)
    Test("07 | Original Light fully preserved", function() Same(L:GetTheme("Light"), require(Root.Themes.Light)); assert(L:GetTheme("Light").Background == RGB(245,244,250)) end)
    Test("08 | Dark still the default", function() assert(L:GetDefaultTheme() == "Dark"); Same(Theme.Get(), L:GetTheme()) end)
    Test("09 | Midnight approved palette", function()
        local P = L:GetTheme("Midnight"); assert(P.Background == RGB(13,17,32) and P.Surface == RGB(22,29,50) and P.Border == RGB(41,52,78) and P.Accent == RGB(129,140,248) and P.Text == RGB(224,231,255) and P.Muted == RGB(146,157,192))
    end)
    Test("10 | AMOLED approved palette and true black background", function()
        local P = L:GetTheme("AMOLED"); assert(P.Background == RGB(0,0,0) and P.Surface == RGB(13,13,13) and P.Border == RGB(37,37,37) and P.Accent == RGB(167,139,250) and P.Text == RGB(255,255,255) and P.Muted == RGB(161,161,170))
    end)
    Test("11 | Midnight primary text contrast", function() for _, B in ipairs({"Background","Surface","Header","Input","Hover"}) do Readable(Midnight, "Text", B) end end)
    Test("12 | AMOLED primary text contrast", function() for _, B in ipairs({"Background","Surface","Header","Input","Hover"}) do Readable(AMOLED, "Text", B) end end)
    Test("13 | Midnight muted text contrast", function() for _, B in ipairs({"Background","Surface","Header","Input"}) do Readable(Midnight, "Muted", B) end end)
    Test("14 | AMOLED muted text contrast", function() for _, B in ipairs({"Background","Surface","Header","Input"}) do Readable(AMOLED, "Muted", B) end end)
    Test("15 | Midnight accent foreground contrast", function() Readable(Midnight, "AccentText", "Accent") end)
    Test("16 | AMOLED accent foreground contrast", function() Readable(AMOLED, "AccentText", "Accent") end)
    Test("17 | Midnight status colors readable", function() for _, K in ipairs({"Success","Warning","Error"}) do Readable(Midnight, K, "Surface") end end)
    Test("18 | AMOLED status colors readable", function() for _, K in ipairs({"Success","Warning","Error"}) do Readable(AMOLED, K, "Surface") end end)
    Test("19 | Midnight palette snapshots detached", function() local P = L:GetTheme("Midnight"); P.Accent = RGB(255,0,0); Same(L:GetTheme("Midnight"), Midnight) end)
    Test("20 | AMOLED palette snapshots detached", function() local P = L:GetTheme("AMOLED"); P.Background = RGB(255,255,255); Same(L:GetTheme("AMOLED"), AMOLED) end)
    Test("21 | Built-in name reservation and case sensitivity", function()
        Reject(function() L:RegisterTheme("Midnight", {}) end); Reject(function() L:RegisterTheme("AMOLED", {}) end)
        Reject(function() L:GetTheme("midnight") end); Reject(function() L:GetTheme("amoled") end)
        Same(L:GetTheme("Midnight"), Midnight); Same(L:GetTheme("AMOLED"), AMOLED)
    end)
    Test("22 | Custom theme can inherit Midnight", function()
        local Name = Prefix .. "M"; L:RegisterTheme(Name, {Accent = RGB(0,200,180)}, "Midnight"); local Expected = Theme.Get("Midnight"); Expected.Accent = RGB(0,200,180); Same(L:GetTheme(Name), Expected)
    end)
    Test("23 | Custom theme can inherit AMOLED", function()
        local Name = Prefix .. "A"; L:RegisterTheme(Name, {Border = RGB(70,70,70)}, "AMOLED"); local Expected = Theme.Get("AMOLED"); Expected.Border = RGB(70,70,70); Same(L:GetTheme(Name), Expected)
    end)
    Test("24 | Midnight window constructor", function() local W = New("Midnight"); assert(W:GetTheme() == "Midnight"); Same(W:GetPalette(), Midnight) end)
    Test("25 | AMOLED window constructor", function() local W = New("AMOLED"); assert(W:GetTheme() == "AMOLED"); Same(W:GetPalette(), AMOLED) end)
    Test("26 | Windows remain independent", function()
        local A = New("Midnight"); local B = New("AMOLED", {ToggleKey=Enum.KeyCode.F8}); Same(A:GetPalette(), Midnight); Same(B:GetPalette(), AMOLED); assert(A:GetTheme() ~= B:GetTheme())
    end)
    Test("27 | Runtime switch preserves component identity and value", function()
        local W = New("Midnight"); local T = W:CreateTab({Name="Main"}); local X = T:CreateToggle({Name="Enabled", Default=true})
        W:SetTheme("AMOLED"); assert(X:GetValue() and T:GetComponent("Enabled") == X); Same(W:GetPalette(), AMOLED)
        W:SetTheme("Midnight"); assert(X:GetValue() and T:GetComponent("Enabled") == X); Same(W:GetPalette(), Midnight)
    end)
    Test("28 | Accent override and reset work on both new themes", function()
        local Override = RGB(20,210,180); local W = New("Midnight", {Accent=Override}); assert(W:GetPalette().Accent == Override)
        W:SetTheme("AMOLED"); assert(W:GetPalette().Accent == Override); W:ResetAccent(); Same(W:GetPalette(), AMOLED)
        W:SetTheme("Midnight"); Same(W:GetPalette(), Midnight)
    end)
    Test("29 | Registered default resolves new windows", function()
        L:SetDefaultTheme("Midnight"); local A = New(nil); Same(A:GetPalette(), Midnight)
        L:SetDefaultTheme("AMOLED"); local B = New(nil, {ToggleKey=Enum.KeyCode.F8}); Same(B:GetPalette(), AMOLED); Same(A:GetPalette(), Midnight)
    end)
    Test("30 | Global theme switch accepts both new names", function()
        local W = New("Dark"); L:SetTheme("Midnight"); assert(L:GetDefaultTheme() == "Midnight"); Same(W:GetPalette(), Midnight)
        L:SetTheme("AMOLED"); assert(L:GetDefaultTheme() == "AMOLED"); Same(W:GetPalette(), AMOLED)
    end)
end
