-- Stage 13.2.6 | Permanent BuiltInNordRose regression.
return function(Context)
    local Root = game:GetService("ReplicatedStorage"):WaitForChild("AstralFlow")
    local L = Context.Library
    local Theme = require(Root.Core.Theme)
    local Nord = require(Root.Themes.Nord)
    local Rose = require(Root.Themes.Rose)
    local Prefix = "NordRoseTest_" .. game:GetService("HttpService"):GenerateGUID(false) .. "_"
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

    Test("01 | Nord module contains complete schema", function() Complete(Nord); assert(table.isfrozen(Nord)) end)
    Test("02 | Rose module contains complete schema", function() Complete(Rose); assert(table.isfrozen(Rose)) end)
    Test("03 | Nord registered at startup", function() assert(Theme.Exists("Nord")); Same(Theme.Get("Nord"), Nord) end)
    Test("04 | Rose registered at startup", function() assert(Theme.Exists("Rose")); Same(Theme.Get("Rose"), Rose) end)
    Test("05 | Public sorted names contain all ten built-ins", function()
        local Names = L:GetThemes(); for _, N in ipairs({"AMOLED", "Dark", "Forest", "Light", "Midnight", "Nord", "Obsidian", "Obsidian Cyan", "Ocean", "Rose"}) do assert(table.find(Names, N), N) end
        for I = 2, #Names do assert(Names[I-1] < Names[I]) end
    end)
    Test("06 | Dark and Midnight remain available and unchanged", function() Same(L:GetTheme("Dark"), require(Root.Themes.Dark)); assert(L:GetTheme("Dark").Background == RGB(17,16,25)); Same(L:GetTheme("Midnight"), require(Root.Themes.Midnight)); assert(L:GetTheme("Midnight").Accent == RGB(129,140,248)) end)
    Test("07 | Light and AMOLED remain available and unchanged", function() Same(L:GetTheme("Light"), require(Root.Themes.Light)); assert(L:GetTheme("Light").Background == RGB(245,244,250)); Same(L:GetTheme("AMOLED"), require(Root.Themes.AMOLED)); assert(L:GetTheme("AMOLED").Background == RGB(0,0,0)) end)
    Test("08 | Dark still the default", function() assert(L:GetDefaultTheme() == "Dark"); Same(Theme.Get(), L:GetTheme()) end)
    Test("09 | Nord approved palette", function()
        local P = L:GetTheme("Nord"); assert(P.Background == RGB(46,52,64) and P.Surface == RGB(59,66,82) and P.Border == RGB(76,86,106) and P.Accent == RGB(136,192,208) and P.Text == RGB(236,239,244) and P.Muted == RGB(174,189,206))
    end)
    Test("10 | Rose approved palette", function()
        local P = L:GetTheme("Rose"); assert(P.Background == RGB(30,19,27) and P.Surface == RGB(44,27,40) and P.Border == RGB(81,48,68) and P.Accent == RGB(244,114,168) and P.Text == RGB(252,231,243) and P.Muted == RGB(189,160,177))
    end)
    Test("11 | Nord primary text contrast", function() for _, B in ipairs({"Background","Surface","Header","Input","Hover"}) do Readable(Nord, "Text", B) end end)
    Test("12 | Rose primary text contrast", function() for _, B in ipairs({"Background","Surface","Header","Input","Hover"}) do Readable(Rose, "Text", B) end end)
    Test("13 | Nord muted text contrast", function() for _, B in ipairs({"Background","Surface","Header","Input"}) do Readable(Nord, "Muted", B) end end)
    Test("14 | Rose muted text contrast", function() for _, B in ipairs({"Background","Surface","Header","Input"}) do Readable(Rose, "Muted", B) end end)
    Test("15 | Nord accent foreground contrast", function() Readable(Nord, "AccentText", "Accent") end)
    Test("16 | Rose accent foreground contrast", function() Readable(Rose, "AccentText", "Accent") end)
    Test("17 | Nord status colors readable", function() for _, K in ipairs({"Success","Warning","Error"}) do Readable(Nord, K, "Surface") end end)
    Test("18 | Rose status colors readable", function() for _, K in ipairs({"Success","Warning","Error"}) do Readable(Rose, K, "Surface") end end)
    Test("19 | Nord palette snapshots detached", function() local P = L:GetTheme("Nord"); P.Accent = RGB(255,0,0); Same(L:GetTheme("Nord"), Nord) end)
    Test("20 | Rose palette snapshots detached", function() local P = L:GetTheme("Rose"); P.Background = RGB(255,255,255); Same(L:GetTheme("Rose"), Rose) end)
    Test("21 | Built-in name reservation and case sensitivity", function()
        Reject(function() L:RegisterTheme("Nord", {}) end); Reject(function() L:RegisterTheme("Rose", {}) end)
        Reject(function() L:GetTheme("nord") end); Reject(function() L:GetTheme("rose") end)
        Same(L:GetTheme("Nord"), Nord); Same(L:GetTheme("Rose"), Rose)
    end)
    Test("22 | Custom theme can inherit Nord", function()
        local Name = Prefix .. "N"; L:RegisterTheme(Name, {Accent = RGB(0,200,180)}, "Nord"); local Expected = Theme.Get("Nord"); Expected.Accent = RGB(0,200,180); Same(L:GetTheme(Name), Expected)
    end)
    Test("23 | Custom theme can inherit Rose", function()
        local Name = Prefix .. "R"; L:RegisterTheme(Name, {Border = RGB(70,70,70)}, "Rose"); local Expected = Theme.Get("Rose"); Expected.Border = RGB(70,70,70); Same(L:GetTheme(Name), Expected)
    end)
    Test("24 | Nord window constructor", function() local W = New("Nord"); assert(W:GetTheme() == "Nord"); Same(W:GetPalette(), Nord) end)
    Test("25 | Rose window constructor", function() local W = New("Rose"); assert(W:GetTheme() == "Rose"); Same(W:GetPalette(), Rose) end)
    Test("26 | Windows remain independent", function()
        local A = New("Nord"); local B = New("Rose", {ToggleKey=Enum.KeyCode.F8}); Same(A:GetPalette(), Nord); Same(B:GetPalette(), Rose); assert(A:GetTheme() ~= B:GetTheme())
    end)
    Test("27 | Runtime switch preserves component identity and value", function()
        local W = New("Nord"); local T = W:CreateTab({Name="Main"}); local X = T:CreateToggle({Name="Enabled", Default=true})
        W:SetTheme("Rose"); assert(X:GetValue() and T:GetComponent("Enabled") == X); Same(W:GetPalette(), Rose)
        W:SetTheme("Nord"); assert(X:GetValue() and T:GetComponent("Enabled") == X); Same(W:GetPalette(), Nord)
    end)
    Test("28 | Accent override and reset work on both new themes", function()
        local Override = RGB(20,210,180); local W = New("Nord", {Accent=Override}); assert(W:GetPalette().Accent == Override)
        W:SetTheme("Rose"); assert(W:GetPalette().Accent == Override); W:ResetAccent(); Same(W:GetPalette(), Rose)
        W:SetTheme("Nord"); Same(W:GetPalette(), Nord)
    end)
    Test("29 | Registered default resolves new windows", function()
        L:SetDefaultTheme("Nord"); local A = New(nil); Same(A:GetPalette(), Nord)
        L:SetDefaultTheme("Rose"); local B = New(nil, {ToggleKey=Enum.KeyCode.F8}); Same(B:GetPalette(), Rose); Same(A:GetPalette(), Nord)
    end)
    Test("30 | Global theme switch accepts both new names", function()
        local W = New("Dark"); L:SetTheme("Nord"); assert(L:GetDefaultTheme() == "Nord"); Same(W:GetPalette(), Nord)
        L:SetTheme("Rose"); assert(L:GetDefaultTheme() == "Rose"); Same(W:GetPalette(), Rose)
    end)
end
