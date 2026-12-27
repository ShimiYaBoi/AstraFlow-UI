-- Stage 13.3.4 | Permanent BuiltInObsidian regression (Modular only).
return function(Context)
    local Root = game:GetService("ReplicatedStorage"):WaitForChild("AstralFlow")
    local L = Context.Library
    local Theme = require(Root.Core.Theme)
    local Obsidian = require(Root.Themes.Obsidian)
    local ObsidianCyan = require(Root.Themes.ObsidianCyan)
    local Prefix = "ObsidianThemesTest_" .. game:GetService("HttpService"):GenerateGUID(false) .. "_"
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

    Test("01 | Obsidian module contains complete schema", function() Complete(Obsidian); assert(table.isfrozen(Obsidian)) end)
    Test("02 | Obsidian Cyan module contains complete schema", function() Complete(ObsidianCyan); assert(table.isfrozen(ObsidianCyan)) end)
    Test("03 | Obsidian registered at startup", function() assert(Theme.Exists("Obsidian")); Same(Theme.Get("Obsidian"), Obsidian) end)
    Test("04 | Obsidian Cyan registered at startup", function() assert(Theme.Exists("Obsidian Cyan")); Same(Theme.Get("Obsidian Cyan"), ObsidianCyan) end)
    Test("05 | Public sorted names contain all ten built-ins", function()
        local Names = L:GetThemes(); for _, N in ipairs({"AMOLED", "Dark", "Forest", "Light", "Midnight", "Nord", "Obsidian", "Obsidian Cyan", "Ocean", "Rose"}) do assert(table.find(Names, N), N) end
        for I = 2, #Names do assert(Names[I-1] < Names[I]) end
    end)
    Test("06 | Dark, Midnight and Nord remain unchanged", function() Same(L:GetTheme("Dark"), require(Root.Themes.Dark)); assert(L:GetTheme("Dark").Background == RGB(17,16,25)); Same(L:GetTheme("Midnight"), require(Root.Themes.Midnight)); assert(L:GetTheme("Midnight").Accent == RGB(129,140,248)); Same(L:GetTheme("Nord"), require(Root.Themes.Nord)); assert(L:GetTheme("Nord").Accent == RGB(136,192,208)); Same(L:GetTheme("Ocean"), require(Root.Themes.Ocean)) end)
    Test("07 | Light, AMOLED and Rose remain unchanged", function() Same(L:GetTheme("Light"), require(Root.Themes.Light)); assert(L:GetTheme("Light").Background == RGB(245,244,250)); Same(L:GetTheme("AMOLED"), require(Root.Themes.AMOLED)); assert(L:GetTheme("AMOLED").Background == RGB(0,0,0)); Same(L:GetTheme("Rose"), require(Root.Themes.Rose)); assert(L:GetTheme("Rose").Accent == RGB(244,114,168)); Same(L:GetTheme("Forest"), require(Root.Themes.Forest)) end)
    Test("08 | Dark still the default", function() assert(L:GetDefaultTheme() == "Dark"); Same(Theme.Get(), L:GetTheme()) end)
    Test("09 | Obsidian approved palette", function()
        local P = L:GetTheme("Obsidian"); assert(P.Background == RGB(15,15,18) and P.Surface == RGB(23,23,28) and P.Border == RGB(49,49,58) and P.Accent == RGB(245,158,11) and P.Text == RGB(245,245,250) and P.Muted == RGB(160,160,175) and P.Header == RGB(28,28,34)); assert(P.Input==RGB(32,32,40) and P.Hover==RGB(44,44,54) and P.AccentText==RGB(15,15,18) and P.Success==RGB(74,222,128) and P.Warning==RGB(250,204,21) and P.Error==RGB(248,113,113))
    end)
    Test("10 | Obsidian Cyan approved palette", function()
        local P = L:GetTheme("Obsidian Cyan"); assert(P.Background == RGB(15,15,18) and P.Surface == RGB(23,23,28) and P.Border == RGB(49,49,58) and P.Accent == RGB(34,211,238) and P.Text == RGB(245,245,250) and P.Muted == RGB(160,160,175) and P.Header == RGB(20,36,45)); local B=L:GetTheme("Obsidian"); B.Header=RGB(20,36,45); B.Accent=RGB(34,211,238); Same(P,B)
    end)
    Test("11 | Obsidian primary text contrast", function() for _, B in ipairs({"Background","Surface","Header","Input","Hover"}) do Readable(Obsidian, "Text", B) end end)
    Test("12 | ObsidianCyan primary text contrast", function() for _, B in ipairs({"Background","Surface","Header","Input","Hover"}) do Readable(ObsidianCyan, "Text", B) end end)
    Test("13 | Obsidian muted text contrast", function() for _, B in ipairs({"Background","Surface","Header","Input"}) do Readable(Obsidian, "Muted", B) end end)
    Test("14 | ObsidianCyan muted text contrast", function() for _, B in ipairs({"Background","Surface","Header","Input"}) do Readable(ObsidianCyan, "Muted", B) end end)
    Test("15 | Obsidian accent foreground contrast", function() Readable(Obsidian, "AccentText", "Accent") end)
    Test("16 | ObsidianCyan accent foreground contrast", function() Readable(ObsidianCyan, "AccentText", "Accent") end)
    Test("17 | Obsidian status colors readable", function() for _, K in ipairs({"Success","Warning","Error"}) do Readable(Obsidian, K, "Surface") end end)
    Test("18 | ObsidianCyan status colors readable", function() for _, K in ipairs({"Success","Warning","Error"}) do Readable(ObsidianCyan, K, "Surface") end end)
    Test("19 | Obsidian palette snapshots detached", function() local P = L:GetTheme("Obsidian"); P.Accent = RGB(255,0,0); Same(L:GetTheme("Obsidian"), Obsidian) end)
    Test("20 | ObsidianCyan palette snapshots detached", function() local P = L:GetTheme("Obsidian Cyan"); P.Background = RGB(255,255,255); Same(L:GetTheme("Obsidian Cyan"), ObsidianCyan) end)
    Test("21 | Built-in name reservation and case sensitivity", function()
        Reject(function() L:RegisterTheme("Obsidian", {}) end); Reject(function() L:RegisterTheme("Obsidian Cyan", {}) end)
        Reject(function() L:GetTheme("obsidian") end); Reject(function() L:GetTheme("obsidian cyan") end)
        Same(L:GetTheme("Obsidian"), Obsidian); Same(L:GetTheme("Obsidian Cyan"), ObsidianCyan)
    end)
    Test("22 | Custom theme can inherit Obsidian", function()
        local Name = Prefix .. "O"; L:RegisterTheme(Name, {Accent = RGB(0,200,180)}, "Obsidian"); local Expected = Theme.Get("Obsidian"); Expected.Accent = RGB(0,200,180); Same(L:GetTheme(Name), Expected)
    end)
    Test("23 | Custom theme can inherit ObsidianCyan", function()
        local Name = Prefix .. "F"; L:RegisterTheme(Name, {Border = RGB(70,70,70)}, "Obsidian Cyan"); local Expected = Theme.Get("Obsidian Cyan"); Expected.Border = RGB(70,70,70); Same(L:GetTheme(Name), Expected)
    end)
    Test("24 | Obsidian window constructor", function() local W = New("Obsidian"); assert(W:GetTheme() == "Obsidian"); Same(W:GetPalette(), Obsidian) end)
    Test("25 | ObsidianCyan window constructor", function() local W = New("Obsidian Cyan"); assert(W:GetTheme() == "Obsidian Cyan"); Same(W:GetPalette(), ObsidianCyan) end)
    Test("26 | Windows remain independent", function()
        local A = New("Obsidian"); local B = New("Obsidian Cyan", {ToggleKey=Enum.KeyCode.F8}); Same(A:GetPalette(), Obsidian); Same(B:GetPalette(), ObsidianCyan); assert(A:GetTheme() ~= B:GetTheme())
    end)
    Test("27 | Runtime switch preserves component identity and value", function()
        local W = New("Obsidian"); local T = W:CreateTab({Name="Main"}); local X = T:CreateToggle({Name="Enabled", Default=true})
        W:SetTheme("Obsidian Cyan"); assert(X:GetValue() and T:GetComponent("Enabled") == X); Same(W:GetPalette(), ObsidianCyan)
        W:SetTheme("Obsidian"); assert(X:GetValue() and T:GetComponent("Enabled") == X); Same(W:GetPalette(), Obsidian)
    end)
    Test("28 | Accent override and reset work on both new themes", function()
        local Override = RGB(20,210,180); local W = New("Obsidian", {Accent=Override}); assert(W:GetPalette().Accent == Override)
        W:SetTheme("Obsidian Cyan"); assert(W:GetPalette().Accent == Override); W:ResetAccent(); Same(W:GetPalette(), ObsidianCyan)
        W:SetTheme("Obsidian"); Same(W:GetPalette(), Obsidian)
    end)
    Test("29 | Registered default resolves new windows", function()
        L:SetDefaultTheme("Obsidian"); local A = New(nil); Same(A:GetPalette(), Obsidian)
        L:SetDefaultTheme("Obsidian Cyan"); local B = New(nil, {ToggleKey=Enum.KeyCode.F8}); Same(B:GetPalette(), ObsidianCyan); Same(A:GetPalette(), Obsidian)
    end)
    Test("30 | Global theme switch accepts both new names", function()
        local W = New("Dark"); L:SetTheme("Obsidian"); assert(L:GetDefaultTheme() == "Obsidian"); Same(W:GetPalette(), Obsidian)
        L:SetTheme("Obsidian Cyan"); assert(L:GetDefaultTheme() == "Obsidian Cyan"); Same(W:GetPalette(), ObsidianCyan)
    end)
end
