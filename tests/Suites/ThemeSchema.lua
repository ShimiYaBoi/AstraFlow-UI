-- Stage 13.1.5 | Permanent ThemeSchema regression.
return function(Context)
    local Root = game:GetService("ReplicatedStorage"):WaitForChild("AstralFlow")
    local Theme = require(Root.Core.Theme)
    local Library = Context.Library
    local HttpService = game:GetService("HttpService")
    local Tokens = {"Background", "Surface", "Header", "Border", "Text", "Muted", "Accent", "Hover", "Input", "AccentText", "Success", "Warning", "Error"}
    local Allowed = {}
    for _, Key in ipairs(Tokens) do Allowed[Key] = true end
    local Prefix = "SchemaTest_" .. HttpService:GenerateGUID(false) .. "_"
    local Red = Color3.fromRGB(200, 30, 60)
    local Blue = Color3.fromRGB(35, 110, 240)
    local function Test(Name, Run)
        Context:Test(Name, Run)
    end
    local function Reject(Run, Message)
        local Ok, Err = pcall(Run)
        assert(not Ok, "Expected validation failure")
        if Message then assert(string.find(tostring(Err), Message, 1, true), tostring(Err)) end
    end
    local function Complete(Palette)
        local Count = 0
        for Key, Value in pairs(Palette) do
            assert(Allowed[Key] and typeof(Value) == "Color3", tostring(Key))
            Count += 1
        end
        assert(Count == #Tokens)
        for _, Key in ipairs(Tokens) do assert(typeof(Palette[Key]) == "Color3", Key) end
    end
    local function Same(A, B)
        Complete(A); Complete(B)
        for _, Key in ipairs(Tokens) do assert(A[Key] == B[Key], Key) end
    end
    local function Register(Suffix, Colors)
        local Name = Prefix .. Suffix
        Theme.Register(Name, Colors)
        assert(Theme.Exists(Name))
        return Theme.Get(Name), Name
    end
    local function RejectRegistration(Suffix, Colors, Message)
        local Name = Prefix .. Suffix
        local Before = #Theme.GetNames()
        Reject(function() Theme.Register(Name, Colors) end, Message)
        assert(not Theme.Exists(Name) and #Theme.GetNames() == Before, "Invalid theme was registered")
    end

    Test("01 | Dark satisfies all 13 schema tokens", function() Complete(Theme.Get("Dark")) end)
    Test("02 | Light satisfies all 13 schema tokens", function() Complete(Theme.Get("Light")) end)
    Test("03 | Built-in Dark is unchanged", function() Same(Theme.Get("Dark"), require(Root.Themes.Dark)) end)
    Test("04 | Built-in Light is unchanged", function() Same(Theme.Get("Light"), require(Root.Themes.Light)) end)
    Test("05 | Omitted core theme resolves Dark", function() Same(Theme.Get(), Theme.Get("Dark")) end)
    Test("06 | Built-in names are registered", function() assert(Theme.Exists("Dark") and Theme.Exists("Light")) end)
    Test("07 | Unknown name stays unavailable", function()
        assert(not Theme.Exists(Prefix .. "Unknown")); Reject(function() Theme.Get(Prefix .. "Unknown") end, "Unknown theme")
    end)
    Test("08 | Malformed name is rejected", function()
        for _, Value in ipairs({false, 42, {}, "", "  \t"}) do
            assert(not Theme.Exists(Value)); Reject(function() Theme.Get(Value) end, "Invalid theme name")
        end
    end)
    Test("09 | Get returns a detached palette", function()
        local A, B = Theme.Get("Dark"), Theme.Get("Dark"); assert(A ~= B)
        A.Accent = Red; assert(B.Accent == Theme.Get("Dark").Accent)
    end)
    Test("10 | Core resolve without accent preserves palette", function() Same(Theme.Resolve("Light"), Theme.Get("Light")) end)
    Test("11 | Core resolve applies only accent", function()
        local P = Theme.Resolve("Dark", Red); local Original = Theme.Get("Dark")
        for _, Key in ipairs(Tokens) do assert(P[Key] == (if Key == "Accent" then Red else Original[Key]), Key) end
    end)
    Test("12 | Invalid resolve accent is rejected", function()
        for _, Value in ipairs({"red", 1, {}, false}) do Reject(function() Theme.Resolve("Dark", Value) end, "Accent must be a Color3") end
    end)
    Test("13 | Empty palette inherits original Dark", function() local P = Register("Empty", {}); Same(P, Theme.Get("Dark")) end)
    Test("14 | Partial palette resolves every token", function()
        local P = Register("Partial", {Accent = Red}); Complete(P); assert(P.Accent == Red)
        for _, Key in ipairs(Tokens) do if Key ~= "Accent" then assert(P[Key] == Theme.Get("Dark")[Key], Key) end end
    end)
    Test("15 | Every canonical token can be overridden", function()
        local Colors = {}; for _, Key in ipairs(Tokens) do Colors[Key] = Blue end
        local P = Register("Full", Colors); Same(P, Colors)
    end)
    Test("16 | Unknown token rejected atomically", function() RejectRegistration("UnknownToken", {Accent = Red, AccentColor = Blue}, "Unknown theme token") end)
    Test("17 | Numeric token rejected atomically", function() RejectRegistration("NumericToken", {[1] = Red}, "Unknown theme token") end)
    Test("18 | Wrong token case rejected", function() RejectRegistration("WrongCase", {accent = Red}, "Unknown theme token") end)
    Test("19 | String color rejected", function() RejectRegistration("StringColor", {Accent = "#ff0000"}, "Invalid color: Accent") end)
    Test("20 | Number color rejected", function() RejectRegistration("NumberColor", {Text = 1}, "Invalid color: Text") end)
    Test("21 | Boolean color rejected", function() RejectRegistration("BoolColor", {Border = false}, "Invalid color: Border") end)
    Test("22 | Table color rejected", function() RejectRegistration("TableColor", {Surface = {1, 0, 0}}, "Invalid color: Surface") end)
    Test("23 | Non-palette input rejected", function()
        RejectRegistration("NilPalette", nil, "Colors must be a table")
        RejectRegistration("StringPalette", "bad", "Colors must be a table")
        RejectRegistration("NumberPalette", 2, "Colors must be a table")
    end)
    Test("24 | Invalid registration names rejected", function()
        local Before = #Theme.GetNames()
        for _, Value in ipairs({false, 7, {}, "", " \n"}) do Reject(function() Theme.Register(Value, {}) end, "Invalid theme name") end
        Reject(function() Theme.Register(nil, {}) end, "Invalid theme name")
        assert(#Theme.GetNames() == Before)
    end)
    Test("25 | Built-in duplicate rejected without mutation", function()
        local P = Theme.Get("Dark"); Reject(function() Theme.Register("Dark", {Accent = Red}) end, "Theme already exists"); Same(P, Theme.Get("Dark"))
    end)
    Test("26 | Custom duplicate rejected without mutation", function()
        local P, Name = Register("Duplicate", {Accent = Red}); Reject(function() Theme.Register(Name, {Accent = Blue}) end, "Theme already exists"); Same(P, Theme.Get(Name))
    end)
    Test("27 | Frozen caller config is supported", function()
        local Colors = table.freeze({Accent = Red}); local P = Register("Frozen", Colors)
        assert(P.Accent == Red and Colors.Accent == Red and Colors.Background == nil and table.isfrozen(Colors))
    end)
    Test("28 | Registered values isolated from caller and getter", function()
        local Colors = {Accent = Red}; local P, Name = Register("Isolated", Colors)
        Colors.Accent = Blue; P.Accent = Blue; assert(Theme.Get(Name).Accent == Red)
    end)
    Test("29 | Names are sorted, detached, and contain registered items", function()
        local _, Name = Register("Names", {}); local Names = Theme.GetNames()
        assert(table.find(Names, Name)); for I = 2, #Names do assert(Names[I-1] < Names[I]) end
        table.clear(Names); assert(table.find(Theme.GetNames(), Name))
    end)
    Test("30 | Public registration shares schema and detached getters", function()
        local Name = Prefix .. "Public"; Library:RegisterTheme(Name, {Accent = Blue})
        local P = Library:GetTheme(Name); Complete(P); assert(P.Accent == Blue); P.Accent = Red
        assert(Library:GetTheme(Name).Accent == Blue and table.find(Library:GetThemes(), Name))
        local Invalid = Prefix .. "PublicInvalid"; Reject(function() Library:RegisterTheme(Invalid, {Unknown = Red}) end, "Unknown theme token")
        assert(not Theme.Exists(Invalid))
    end)
end
