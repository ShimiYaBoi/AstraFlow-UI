-- Stage 13.1.5 | Permanent ThemeInheritance regression.
return function(Context)
    local Root = game:GetService("ReplicatedStorage"):WaitForChild("AstralFlow")
    local Theme = require(Root.Core.Theme)
    local Library = Context.Library
    local Prefix = "InheritanceTest_" .. game:GetService("HttpService"):GenerateGUID(false) .. "_"
    local Tokens = {"Background", "Surface", "Header", "Border", "Text", "Muted", "Accent", "Hover", "Input", "AccentText", "Success", "Warning", "Error"}
    local Known = {}
    for _, Key in ipairs(Tokens) do Known[Key] = true end
    local Red = Color3.fromRGB(220, 38, 38)
    local Blue = Color3.fromRGB(56, 189, 248)
    local Green = Color3.fromRGB(46, 204, 113)
    local function Test(Name, Run)
        Context:Test(Name, Run)
    end
    local function Complete(P)
        local Count = 0
        for Key, Value in pairs(P) do
            assert(Known[Key] and typeof(Value) == "Color3", tostring(Key)); Count += 1
        end
        assert(Count == #Tokens)
        for _, Key in ipairs(Tokens) do assert(typeof(P[Key]) == "Color3", Key) end
    end
    local function Same(A, B)
        Complete(A); Complete(B)
        for _, Key in ipairs(Tokens) do assert(A[Key] == B[Key], Key) end
    end
    local function Expected(Base, Overrides)
        local P = Theme.Get(Base)
        for Key, Value in pairs(Overrides) do P[Key] = Value end
        return P
    end
    local function Register(Suffix, Colors, Base)
        local Name = Prefix .. Suffix
        Theme.Register(Name, Colors, Base)
        assert(Theme.Exists(Name))
        return Name, Theme.Get(Name)
    end
    local function Reject(Run, Message)
        local Ok, Err = pcall(Run)
        assert(not Ok, "Expected validation failure")
        if Message then assert(string.find(tostring(Err), Message, 1, true), tostring(Err)) end
    end
    local function RejectRegistration(Suffix, Colors, Base, Message)
        local Name = Prefix .. Suffix
        local Before = Theme.GetNames()
        Reject(function() Theme.Register(Name, Colors, Base) end, Message)
        local After = Theme.GetNames()
        assert(not Theme.Exists(Name) and #Before == #After, "Invalid child was registered")
        for I, Value in ipairs(Before) do assert(After[I] == Value, "Registry changed") end
    end

    Test("01 | Legacy omitted parent inherits Dark", function()
        local _, P = Register("Default", {Accent = Red}); Same(P, Expected("Dark", {Accent = Red}))
    end)
    Test("02 | Explicit nil parent inherits Dark", function()
        local Name = Prefix .. "Nil"; Theme.Register(Name, {}, nil); Same(Theme.Get(Name), Theme.Get("Dark"))
    end)
    Test("03 | Explicit Dark parent", function()
        local _, P = Register("Dark", {Accent = Blue}, "Dark"); Same(P, Expected("Dark", {Accent = Blue}))
    end)
    Test("04 | Explicit Light parent", function()
        local _, P = Register("Light", {Accent = Blue}, "Light"); Same(P, Expected("Light", {Accent = Blue}))
    end)
    Test("05 | Empty overrides inherit entire selected parent", function()
        local _, P = Register("Empty", {}, "Light"); Same(P, Theme.Get("Light"))
    end)
    Test("06 | Multiple overrides preserve remaining parent tokens", function()
        local O = {Accent = Red, Border = Blue, Header = Green}
        local _, P = Register("Multiple", O, "Light"); Same(P, Expected("Light", O))
    end)
    Test("07 | Full overrides allowed with selected parent", function()
        local O = {}; for _, Key in ipairs(Tokens) do O[Key] = Red end
        local _, P = Register("Full", O, "Light"); Same(P, O)
    end)
    Test("08 | Custom parent inherits resolved Light values", function()
        local Parent = Register("CustomParent", {Accent = Blue}, "Light")
        local _, Child = Register("CustomChild", {Border = Red}, Parent)
        Same(Child, Expected(Parent, {Border = Red})); assert(Child.Background == Theme.Get("Light").Background)
    end)
    Test("09 | Child override wins over custom parent", function()
        local Parent = Register("OverrideParent", {Accent = Red}, "Light")
        local _, Child = Register("OverrideChild", {Accent = Blue}, Parent)
        assert(Child.Accent == Blue and Theme.Get(Parent).Accent == Red)
    end)
    Test("10 | Empty custom child is exact independent snapshot", function()
        local Parent, P = Register("CloneParent", {Accent = Green}, "Light")
        local _, C = Register("CloneChild", {}, Parent); Same(P, C); assert(P ~= C)
    end)
    Test("11 | Three-generation precedence", function()
        local A = Register("ThreeA", {Accent = Red}, "Light")
        local B = Register("ThreeB", {Border = Blue}, A)
        local _, C = Register("ThreeC", {Header = Green}, B)
        Same(C, Expected("Light", {Accent = Red, Border = Blue, Header = Green}))
    end)
    Test("12 | Deep chain resolves all tokens without recursion", function()
        local Base = "Light"
        for I = 1, 16 do Base = Register("Deep" .. I, if I == 1 then {Accent = Red} else {}, Base) end
        Same(Theme.Get(Base), Expected("Light", {Accent = Red}))
    end)
    Test("13 | Unknown parent rejected atomically", function()
        RejectRegistration("MissingBase", {Accent = Red}, Prefix .. "Missing", "Unknown base theme")
    end)
    Test("14 | Case-sensitive parent names", function()
        RejectRegistration("WrongCase", {}, "light", "Unknown base theme")
    end)
    Test("15 | Blank parent name rejected", function()
        RejectRegistration("EmptyName", {}, "", "Invalid base theme name")
        RejectRegistration("WhitespaceName", {}, " \t", "Invalid base theme name")
    end)
    Test("16 | Boolean parent rejected", function() RejectRegistration("BoolBase", {}, false, "Invalid base theme name") end)
    Test("17 | Numeric parent rejected", function() RejectRegistration("NumBase", {}, 42, "Invalid base theme name") end)
    Test("18 | Table parent rejected", function() RejectRegistration("TableBase", {}, {}, "Invalid base theme name") end)
    Test("19 | Self-inheritance rejected", function()
        RejectRegistration("Self", {}, Prefix .. "Self", "cannot inherit from itself")
    end)
    Test("20 | Forward reference cannot create a cycle", function()
        RejectRegistration("ForwardA", {}, Prefix .. "ForwardB", "Unknown base theme")
        RejectRegistration("ForwardB", {}, Prefix .. "ForwardA", "Unknown base theme")
    end)
    Test("21 | Duplicate cannot reparent an existing theme", function()
        local A, P = Register("DuplicateA", {Accent = Red}, "Light")
        local B = Register("DuplicateB", {}, A)
        Reject(function() Theme.Register(A, {Accent = Blue}, B) end, "Theme already exists")
        Same(P, Theme.Get(A)); Same(Theme.Get(B), P)
    end)
    Test("22 | Invalid child token does not alter parent", function()
        local A, P = Register("InvalidTokenParent", {Accent = Red}, "Light")
        RejectRegistration("BadToken", {Accent = Blue, Nope = Green}, A, "Unknown theme token")
        Same(P, Theme.Get(A))
    end)
    Test("23 | Invalid child color does not alter parent", function()
        local A, P = Register("InvalidColorParent", {Accent = Red}, "Light")
        RejectRegistration("BadColor", {Border = "red"}, A, "Invalid color")
        Same(P, Theme.Get(A))
    end)
    Test("24 | Frozen caller overrides supported", function()
        local O = table.freeze({Accent = Red}); local _, C = Register("Frozen", O, "Light")
        assert(table.isfrozen(O) and O.Accent == Red and O.Background == nil); Same(C, Expected("Light", O))
    end)
    Test("25 | Parent caller and getter mutations cannot affect children", function()
        local O = {Accent = Red}; local A, P = Register("IsolatedParent", O, "Light")
        local B = Register("IsolatedChild", {}, A)
        O.Accent = Blue; P.Accent = Green
        assert(Theme.Get(A).Accent == Red and Theme.Get(B).Accent == Red)
    end)
    Test("26 | Child caller and getter mutations cannot affect parent or child", function()
        local A = Register("ChildMutParent", {Accent = Red}, "Light")
        local O = {Accent = Blue}; local B, P = Register("ChildMutChild", O, A)
        O.Accent = Green; P.Accent = Green
        assert(Theme.Get(A).Accent == Red and Theme.Get(B).Accent == Blue)
    end)
    Test("27 | Siblings remain isolated", function()
        local A = Register("SiblingParent", {Accent = Red}, "Light")
        local B, P = Register("SiblingA", {Accent = Blue}, A)
        local C = Register("SiblingB", {Accent = Green}, A); P.Accent = Red
        assert(Theme.Get(A).Accent == Red and Theme.Get(B).Accent == Blue and Theme.Get(C).Accent == Green)
    end)
    Test("28 | Resolve accent affects only resolved child copy", function()
        local A = Register("ResolveParent", {Accent = Red}, "Light")
        local B = Register("ResolveChild", {}, A)
        local P = Theme.Resolve(B, Blue); Same(P, Expected(B, {Accent = Blue}))
        assert(Theme.Get(A).Accent == Red and Theme.Get(B).Accent == Red)
    end)
    Test("29 | Built-ins and registry remain intact", function()
        Same(Theme.Get("Dark"), require(Root.Themes.Dark)); Same(Theme.Get("Light"), require(Root.Themes.Light))
        local Names = Theme.GetNames(); assert(table.find(Names, "Light") and table.find(Names, Prefix .. "Light"))
        for I = 2, #Names do assert(Names[I - 1] < Names[I]) end
    end)
    Test("30 | Existing public API still registers Dark-based themes", function()
        local Name = Prefix .. "PublicLegacy"; Library:RegisterTheme(Name, {Accent = Red})
        Same(Library:GetTheme(Name), Expected("Dark", {Accent = Red})); assert(table.find(Library:GetThemes(), Name))
    end)
end
