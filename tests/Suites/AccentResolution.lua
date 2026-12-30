-- Stage 13.4.7 | Permanent AccentResolution regression.
return function(Context)
    local Root = game:GetService("ReplicatedStorage"):WaitForChild("AstralFlow")
    local Theme = require(Root.Core.Theme)
    local Prefix = "AccentResolution_" .. game:GetService("HttpService"):GenerateGUID(false) .. "_"
    local Names = {"Dark","Light","Midnight","AMOLED","Nord","Rose","Ocean","Forest","Obsidian","Obsidian Cyan"}
    local Tokens = {"Background","Surface","Header","Border","Text","Muted","Accent","Hover","Input","AccentText","Success","Warning","Error"}
    local RGB = Color3.fromRGB
    local Black, White = RGB(0,0,0), RGB(255,255,255)
    local Cyan, Amber = RGB(34,211,238), RGB(245,158,11)
    local function Test(Name, Run) Context:Test(Name, Run) end
    -- Independent reference implementation for expected WCAG contrast.
    local function Linear(V)
        V = math.clamp(V,0,1)
        return if V <= 0.04045 then V / 12.92 else ((V + 0.055) / 1.055)^2.4
    end
    local function Lum(C)
        return Linear(C.R)*0.2126 + Linear(C.G)*0.7152 + Linear(C.B)*0.0722
    end
    local function Ratio(A,B)
        local X,Y=Lum(A),Lum(B)
        return (math.max(X,Y)+0.05)/(math.min(X,Y)+0.05)
    end
    local function ExpectedText(Accent, Original)
        if Ratio(Accent,Original) >= 4.5 then return Original end
        return if Ratio(Accent,Black) >= Ratio(Accent,White) then Black else White
    end
    local function Same(A,B)
        local Count=0
        for _,K in ipairs(Tokens) do assert(typeof(A[K])=="Color3" and A[K]==B[K],K) end
        for _ in pairs(A) do Count+=1 end
        assert(Count==#Tokens,"Unexpected palette tokens")
    end
    local function Resolve(Name, Local, Global)
        local Base=Theme.Get(Name)
        local P=Theme.Resolve(Name,Local,Global)
        local Chosen=Local or Global
        if Chosen then
            assert(P.Accent==Chosen,"Accent changed")
            assert(P.AccentText==ExpectedText(Chosen,Base.AccentText),"Incorrect derived foreground")
            assert(Ratio(P.Accent,P.AccentText)>=4.5-1e-10,"Insufficient foreground contrast")
            for _,K in ipairs(Tokens) do
                if K~="Accent" and K~="AccentText" then assert(P[K]==Base[K],K) end
            end
        else Same(P,Base) end
        Same(Theme.Get(Name),Base)
        return P
    end
    local function Custom(Suffix, Overrides, Base)
        local Name=Prefix..Suffix
        Theme.Register(Name,Overrides,Base)
        return Name
    end
    local function Reject(F, Message)
        local Ok,Err=pcall(F)
        assert(not Ok,"Expected rejection")
        assert(string.find(tostring(Err),Message,1,true),tostring(Err))
    end
    local function Finite(V) return V==V and math.abs(V)<math.huge end

    Test("01 | All ten authored palettes remain exact without overrides",function()
        for _,N in ipairs(Names) do Same(Theme.Resolve(N),Theme.Get(N)) end
    end)
    Test("02 | Omitted theme and accents use original Dark",function() Same(Theme.Resolve(),Theme.Get("Dark")) end)
    Test("03 | Explicit nil overrides preserve authored palette",function() Same(Theme.Resolve("Obsidian",nil,nil),Theme.Get("Obsidian")) end)
    Test("04 | Local-only override preserves exact selected color",function() Resolve("Dark",Cyan,nil) end)
    Test("05 | Inherited-only accent resolves without mutating theme",function() Resolve("Light",nil,Cyan) end)
    Test("06 | Local override wins over inherited accent",function() assert(Resolve("Ocean",Amber,Cyan).Accent==Amber) end)
    Test("07 | Explicit black wins over inherited bright accent",function() assert(Resolve("Dark",Black,Cyan).Accent==Black) end)
    Test("08 | White accent on Dark derives black foreground",function() assert(Resolve("Dark",White).AccentText==Black) end)
    Test("09 | Black accent on Obsidian derives white foreground",function() assert(Resolve("Obsidian",Black).AccentText==White) end)
    Test("10 | Dark accent preserves readable authored white",function() assert(Resolve("Dark",RGB(15,15,18)).AccentText==Theme.Get("Dark").AccentText) end)
    Test("11 | Bright accent preserves readable authored Obsidian foreground",function() assert(Resolve("Obsidian",White).AccentText==Theme.Get("Obsidian").AccentText) end)
    Test("12 | Readable nonneutral custom foreground is retained",function()
        local F=RGB(245,220,175); local N=Custom("Readable",{AccentText=F})
        assert(Resolve(N,Black).AccentText==F)
    end)
    Test("13 | Unreadable custom foreground falls back to black",function()
        local N=Custom("Bright",{AccentText=RGB(235,220,210)})
        assert(Resolve(N,White).AccentText==Black)
    end)
    Test("14 | Unreadable custom foreground falls back to white",function()
        local N=Custom("Dark",{AccentText=RGB(20,10,5)})
        assert(Resolve(N,Black).AccentText==White)
    end)
    Test("15 | Stronger endpoint for medium dark gray",function()
        local C=RGB(110,110,110); local N=Custom("GrayDark",{AccentText=C})
        assert(Resolve(N,C).AccentText==White)
    end)
    Test("16 | Stronger endpoint for medium light gray",function()
        local C=RGB(130,130,130); local N=Custom("GrayLight",{AccentText=C})
        assert(Resolve(N,C).AccentText==Black)
    end)
    Test("17 | Preserve readable original even if alternate has greater contrast",function()
        local N=Custom("NotMaximum",{AccentText=Black})
        -- sRGB 117 gray gives black >= 4.5, but white has greater contrast.
        local C=RGB(117,117,117)
        assert(Ratio(C,Black)>=4.5 and Ratio(C,White)>Ratio(C,Black) and Resolve(N,C).AccentText==Black)
    end)
    Test("18 | Accent and AccentText only may change across all ten themes",function()
        for _,N in ipairs(Names) do
            for _,C in ipairs({Black,White,Cyan,Amber,RGB(120,120,120),RGB(255,0,0)}) do Resolve(N,C) end
        end
    end)
    Test("19 | Saturated and neutral sample grid passes contrast",function()
        local N=Custom("Grid",{AccentText=RGB(127,127,127)})
        for R=0,255,51 do for G=0,255,51 do for B=0,255,51 do Resolve(N,RGB(R,G,B)) end end end
    end)
    Test("20 | sRGB low channel branch and threshold neighborhoods",function()
        local N=Custom("Threshold",{AccentText=RGB(118,118,118)})
        for _,V in ipairs({0,0.039,0.04045,0.041,0.08,0.45,0.46,0.47,0.5,1}) do Resolve(N,Color3.new(V,V,V)) end
    end)
    Test("21 | Returned palettes are independent of other resolutions",function()
        local A=Resolve("Obsidian",Cyan); local B=Resolve("Obsidian",Amber)
        assert(A~=B and A.Accent==Cyan and B.Accent==Amber)
        A.Accent=Black; A.AccentText=White; assert(Resolve("Obsidian",Cyan).Accent==Cyan and B.Accent==Amber)
    end)
    Test("22 | Reset by omitting both overrides restores original authored palette",function()
        local N=Custom("Authored",{Accent=White,AccentText=White})
        assert(Resolve(N,White).AccentText==Black)
        Same(Resolve(N,nil,nil),Theme.Get(N)); assert(Theme.Get(N).AccentText==White)
    end)
    Test("23 | Registration inheritance remains exact and isolated",function()
        local A=Custom("Parent",{Accent=Cyan,AccentText=White},"Obsidian")
        local B=Custom("Child",{Border=Amber},A)
        Resolve(A,White); Resolve(B,Black)
        assert(Theme.Get(A).Accent==Cyan and Theme.Get(B).Accent==Cyan and Theme.Get(B).AccentText==White)
    end)
    Test("24 | Wrong local accent types rejected",function()
        for _,V in ipairs({"red",1,{},false}) do Reject(function() Theme.Resolve("Dark",V) end,"Accent must be a Color3") end
    end)
    Test("25 | Wrong inherited accent types rejected even when local accent exists",function()
        for _,V in ipairs({"red",1,{},false}) do
            Reject(function() Theme.Resolve("Dark",nil,V) end,"Accent must be a Color3")
            Reject(function() Theme.Resolve("Dark",Cyan,V) end,"Accent must be a Color3")
        end
    end)
    Test("26 | Nonfinite selected accents rejected if engine permits construction",function()
        for _,V in ipairs({math.huge,-math.huge,0/0}) do
            local Ok,C=pcall(Color3.new,V,0,0)
            if Ok then
                if Finite(C.R) and Finite(C.G) and Finite(C.B) then Resolve("Dark",C)
                else Reject(function() Theme.Resolve("Dark",C) end,"finite color channels")
                    Reject(function() Theme.Resolve("Dark",nil,C) end,"finite color channels") end
            end
        end
    end)
    Test("27 | Finite out-of-range channels keep existing Color3 behavior",function()
        local Ok,C=pcall(Color3.new,1.25,-0.25,0.5)
        if Ok then assert(Finite(C.R) and Finite(C.G) and Finite(C.B)); assert(Resolve("Dark",C).Accent==C) end
    end)
    Test("28 | Unknown or invalid theme name still rejected",function()
        Reject(function() Theme.Resolve(Prefix.."Missing",Cyan) end,"Unknown theme")
        Reject(function() Theme.Resolve("",nil,Cyan) end,"Invalid theme name")
    end)
    Test("29 | Failed resolution cannot modify registry entries or name count",function()
        local N=Custom("Atomic",{Accent=Amber},"Obsidian")
        local P=Theme.Get(N); local Before=Theme.GetNames()
        Reject(function() Theme.Resolve(N,Cyan,false) end,"Accent must be a Color3")
        Same(Theme.Get(N),P); local After=Theme.GetNames(); assert(#Before==#After)
        for I,V in ipairs(Before) do assert(After[I]==V) end
    end)
    Test("30 | Repeated resolution deterministic and not stateful",function()
        local A=Resolve("Obsidian Cyan",nil,Amber)
        Resolve("Obsidian Cyan",White,Cyan)
        local B=Resolve("Obsidian Cyan",nil,Amber); Same(A,B)
        Same(Theme.Resolve("Obsidian Cyan"),Theme.Get("Obsidian Cyan"))
    end)
end
