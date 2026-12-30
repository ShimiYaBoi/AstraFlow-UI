-- Stage 13.3.4 | Permanent CustomPaletteValidation regression (Modular and Standalone).
return function(Context)
    local L = Context.Library
    local Prefix = "CustomPaletteTest_" .. game:GetService("HttpService"):GenerateGUID(false) .. "_"
    local Names = {"Dark", "Light", "Midnight", "AMOLED", "Nord", "Rose", "Ocean", "Forest", "Obsidian", "Obsidian Cyan"}
    local Tokens = {"Background", "Surface", "Header", "Border", "Text", "Muted", "Accent", "Hover", "Input", "AccentText", "Success", "Warning", "Error"}
    local Known = {}; for _, Key in ipairs(Tokens) do Known[Key] = true end
    local RGB = Color3.fromRGB
    local Red, Blue, Green = RGB(220,38,38), RGB(56,189,248), RGB(46,204,113)
    local OriginalDefault = L:GetDefaultTheme()
    local function Clear()
        L:DestroyAll(); L:SetDefaultTheme(OriginalDefault)
        task.wait()
    end
    Context:Defer(function()
        local Clean, CleanupErr = xpcall(Clear, debug.traceback)
        L:SetDefaultTheme(OriginalDefault)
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
        local Count = 0; for K,V in pairs(P) do assert(Known[K] and typeof(V) == "Color3", tostring(K)); Count += 1 end
        assert(Count == #Tokens); for _, K in ipairs(Tokens) do assert(typeof(P[K]) == "Color3", K) end
    end
    local function Match(A,B)
        Complete(A); Complete(B); for _, K in ipairs(Tokens) do assert(A[K] == B[K], K) end
    end
    local function Expected(Base, Overrides)
        local P = L:GetTheme(Base); for K,V in next, Overrides do P[K] = V end; return P
    end
    local function Register(Suffix, Colors, Base)
        local Name = Prefix .. Suffix; L:RegisterTheme(Name, Colors, Base)
        assert(table.find(L:GetThemes(), Name)); local P = L:GetTheme(Name); Complete(P); return Name,P
    end
    local function Reject(F, Message)
        local Ok, Err = pcall(F); assert(not Ok, "Expected validation rejection")
        if Message then assert(string.find(tostring(Err), Message, 1, true), tostring(Err)) end
    end
    local function SameNames(Before)
        local After = L:GetThemes(); assert(#Before == #After, "Registry size changed")
        for I,Name in ipairs(Before) do assert(After[I] == Name, "Registry entries changed") end
    end
    local function RejectRegistration(Suffix, Colors, Base, Message)
        local Name = Prefix .. Suffix; local Before = L:GetThemes(); local Default = L:GetDefaultTheme()
        Reject(function() L:RegisterTheme(Name,Colors,Base) end, Message); SameNames(Before)
        assert(L:GetDefaultTheme() == Default and not table.find(L:GetThemes(), Name))
        Reject(function() L:GetTheme(Name) end, "Unknown theme")
    end
    local function Finite(V) return V == V and math.abs(V) < math.huge end
    local function FiniteColor(C) return Finite(C.R) and Finite(C.G) and Finite(C.B) end

    Test("01 | Each of ten built-ins can be a custom parent", function()
        for _, Base in ipairs(Names) do local _, P = Register("Base_" .. Base, {Accent=Red}, Base); Match(P, Expected(Base,{Accent=Red})) end
    end)
    Test("02 | Full custom palette overrides all 13 tokens", function()
        local O={}; for I,K in ipairs(Tokens) do O[K]=RGB(I*12, I*8, I*5) end
        local _, P=Register("Complete",O,"Ocean"); Match(P,O)
    end)
    Test("03 | Empty overrides clone the declared parent", function() local _,P=Register("Empty",{},"Forest"); Match(P,L:GetTheme("Forest")) end)
    Test("04 | Legacy omission and explicit nil inherit Dark", function()
        local A=Prefix.."Omitted"; L:RegisterTheme(A,{Accent=Red}); Match(L:GetTheme(A),Expected("Dark",{Accent=Red}))
        local _,B=Register("Nil",{Accent=Blue},nil); Match(B,Expected("Dark",{Accent=Blue}))
    end)
    Test("05 | Explicit invalid parent does not fall back", function()
        for I,V in ipairs({false,42,{},""," "}) do RejectRegistration("BadParent"..I,{},V,"Invalid base theme name") end
    end)
    Test("06 | Registration default independent of active library theme", function()
        L:SetDefaultTheme("Rose"); local _,P=Register("Independent",{Accent=Red}); Match(P,Expected("Dark",{Accent=Red})); assert(L:GetDefaultTheme()=="Rose")
    end)
    Test("07 | Child and grandchild use resolved custom snapshots", function()
        local A=Register("Grandparent",{Accent=Red},"Nord"); local B=Register("Parent",{Input=Blue},A)
        local _,C=Register("Grandchild",{Border=Green},B); Match(C,Expected("Nord",{Accent=Red,Input=Blue,Border=Green}))
    end)
    Test("08 | Distinct case-sensitive custom names allowed", function()
        local A=Register("Case",{Accent=Red}); local B=Register("case",{Accent=Blue}); assert(A~=B and L:GetTheme(A).Accent==Red and L:GetTheme(B).Accent==Blue)
    end)
    Test("09 | Blank and malformed registered names rejected", function()
        local Before=L:GetThemes(); Reject(function() L:RegisterTheme(nil,{}) end,"Invalid theme name")
        for _,V in ipairs({false,0,{},""," \t\n"}) do Reject(function() L:RegisterTheme(V,{}) end,"Invalid theme name") end; SameNames(Before)
    end)
    Test("10 | Nonblank names preserved without trimming", function()
        local N,P=Register("Name with spaces  ",{Accent=Green}); assert(table.find(L:GetThemes(),N) and P.Accent==Green)
        Reject(function() L:GetTheme(string.gsub(N,"%s+$","")) end,"Unknown theme")
    end)
    Test("11 | All ten built-ins protected from overwrite", function()
        local Before=L:GetThemes(); for _,N in ipairs(Names) do local P=L:GetTheme(N); Reject(function() L:RegisterTheme(N,{Accent=Red}) end,"Theme already exists"); Match(L:GetTheme(N),P) end; SameNames(Before)
    end)
    Test("12 | Duplicate custom registration remains atomic", function()
        local N,P=Register("Duplicate",{Accent=Red},"Light"); local Before=L:GetThemes(); Reject(function() L:RegisterTheme(N,{Accent=Blue},"Ocean") end,"Theme already exists"); SameNames(Before); Match(L:GetTheme(N),P)
    end)
    Test("13 | Unknown base rejected without registration", function() RejectRegistration("MissingBase",{},Prefix.."DoesNotExist","Unknown base theme") end)
    Test("14 | Self and forward references rejected", function()
        RejectRegistration("Self",{},Prefix.."Self","cannot inherit from itself"); RejectRegistration("ForwardA",{},Prefix.."ForwardB","Unknown base theme"); RejectRegistration("ForwardB",{},Prefix.."ForwardA","Unknown base theme")
    end)
    Test("15 | Non-table palette inputs rejected", function()
        RejectRegistration("NilColors",nil,"Dark","Colors must be a table")
        for I,V in ipairs({false,1,"color",Red}) do RejectRegistration("BadColors"..I,V,"Dark","Colors must be a table") end
    end)
    Test("16 | Unknown tokens, wrong case and typos rejected", function()
        RejectRegistration("UnknownToken",{Accent=Red,AccentColor=Blue},"Light","Unknown theme token")
        RejectRegistration("WrongCase",{accent=Red},"Light","Unknown theme token")
    end)
    Test("17 | Numeric and boolean palette keys rejected", function()
        RejectRegistration("NumericKey",{[1]=Blue},"Light","Unknown theme token"); RejectRegistration("BoolKey",{[false]=Green},"Light","Unknown theme token")
    end)
    Test("18 | Invalid color types rejected", function()
        for I,V in ipairs({"#ffffff",1,false,{},Vector3.new(1,1,1)}) do RejectRegistration("InvalidColor"..I,{Accent=V},"Dark","Invalid color") end
    end)
    Test("19 | Non-finite RGB values cannot enter the registry", function()
        for I,V in ipairs({math.huge,-math.huge,0/0}) do
            local Ok,C=pcall(Color3.new,V,0,0)
            if Ok and not FiniteColor(C) then RejectRegistration("NonFinite"..I,{Accent=C},"Dark","Invalid color")
            elseif Ok then local _,P=Register("Normalized"..I,{Accent=C},"Dark"); assert(FiniteColor(P.Accent)); print("[INFO] Engine normalized non-finite Color3 channel")
            else print("[INFO] Engine rejected non-finite Color3 constructor") end
        end
    end)
    Test("20 | Finite Color3 values retain existing channel behavior", function()
        local Ok,C=pcall(Color3.new,1.25,-0.25,0.5)
        if Ok then assert(FiniteColor(C)); local _,P=Register("Finite",{Accent=C},"Dark"); assert(P.Accent==C)
        else print("[INFO] Engine rejected out-of-range Color3 constructor") end
    end)
    Test("21 | Getter snapshots mutable without touching registered colors", function()
        local N,P=Register("Getter",{Accent=Red}); P.Accent=Blue; P.Background=nil; local Q=L:GetTheme(N); Complete(Q); assert(Q.Accent==Red and getmetatable(Q)==nil)
    end)
    Test("22 | Frozen caller override table accepted unchanged", function()
        local O=table.freeze({Accent=Red}); local _,P=Register("Frozen",O,"Rose"); assert(table.isfrozen(O) and O.Accent==Red and O.Background==nil); Match(P,Expected("Rose",{Accent=Red}))
    end)
    Test("23 | Mutating caller table after registration cannot affect snapshots", function()
        local O={Accent=Red}; local N=Register("Caller",O,"Ocean"); O.Accent=Blue; O.Input=Green; O.Accent=nil
        Match(L:GetTheme(N),Expected("Ocean",{Accent=Red}))
    end)
    Test("24 | Virtual __index entries are not palette overrides", function()
        local Calls=0; local O=setmetatable({Accent=Red},{__index=function() Calls+=1; error("unexpected __index") end})
        local _,P=Register("VirtualIndex",O,"Light"); Match(P,Expected("Light",{Accent=Red})); assert(Calls==0 and rawget(O,"Background")==nil)
    end)
    Test("25 | Custom iteration metamethods are not invoked", function()
        local Calls=0; local function Trap() Calls+=1; error("unexpected custom iteration") end
        local O=setmetatable({Accent=Red},{__iter=Trap,__pairs=Trap}); local _,P=Register("RawIteration",O,"Nord")
        Match(P,Expected("Nord",{Accent=Red})); assert(Calls==0)
    end)
    Test("26 | Registration never writes into caller table", function()
        local Calls=0; local O=setmetatable({Accent=Red},{__newindex=function() Calls+=1; error("unexpected __newindex") end})
        local _,P=Register("NoWrites",O,"Forest"); assert(Calls==0 and rawget(O,"Accent")==Red and rawget(O,"Background")==nil); Match(P,Expected("Forest",{Accent=Red}))
    end)
    Test("27 | Invalid object key cannot invoke __tostring or reenter registry", function()
        local Calls=0; local Nested=Prefix.."NeverRegistered"; local Key=setmetatable({},{__tostring=function() Calls+=1; L:RegisterTheme(Nested,{}); return "Accent" end})
        RejectRegistration("ObjectKey",{[Key]=Red},"Dark","Unknown theme token"); assert(Calls==0 and not table.find(L:GetThemes(),Nested))
    end)
    Test("28 | Protected caller metatable is not copied into registered palette", function()
        local O=setmetatable({Accent=Red},{__metatable="locked"}); local N,P=Register("Protected",O,"Midnight")
        assert(getmetatable(O)=="locked" and getmetatable(P)==nil and getmetatable(L:GetTheme(N))==nil); Match(P,Expected("Midnight",{Accent=Red}))
    end)
    Test("29 | Invalid override cannot mutate parent; same custom name can be retried", function()
        local A,P=Register("RetryParent",{Accent=Red},"AMOLED")
        RejectRegistration("RetryChild",{Accent=Blue,Border="wrong"},A,"Invalid color"); Match(L:GetTheme(A),P)
        local _,C=Register("RetryChild",{Accent=Blue},A); Match(C,Expected(A,{Accent=Blue})); Match(L:GetTheme(A),P)
    end)
    Test("30 | Custom registration persists after DestroyAll and supports new children", function()
        local A,P=Register("Persistent",{Accent=Green},"Forest"); L:DestroyAll(); Match(L:GetTheme(A),P)
        local _,C=Register("PersistentChild",{Border=Blue},A); Match(C,Expected(A,{Border=Blue}))
    end)
end
