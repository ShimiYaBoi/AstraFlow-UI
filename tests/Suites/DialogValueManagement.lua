-- AstralFlow UI | Permanent regression suite | Modular only
return function(Context)
    -- AstralFlow UI | Stage 9.5.2 | 40 value management tests
    local RS = game:GetService("ReplicatedStorage")
    local AF = RS:WaitForChild("AstralFlow")
    local Dialog = require(AF.Overlays.Dialog)
    local Theme = require(AF.Core.Theme)
    local Dark = Theme.Get("Dark")
    local Objects = {}
    local function Create(Config, Owner)
        local Object = Dialog.new(Config, Dark, Owner)
        table.insert(Objects, Object)
        return Object
    end
    local function Input(Default, Extra)
        local Config = Extra or {}
        Config.Style = "Input"
        Config.Default = Default
        return Create(Config)
    end
    local function Options(Multi, Default, Extra)
        local Config = Extra or {}
        Config.Style = "Options"
        Config.Options = {"A", "B", "C"}
        Config.Multi = Multi
        Config.Default = Default
        return Create(Config)
    end
    local function Reject(F)
        assert(not pcall(F), "Expected invalid value to raise")
    end
    local function Equal(Value, Expected)
        if type(Expected) == "table" then
            assert(type(Value) == "table" and #Value == #Expected)
            for I, V in ipairs(Expected) do assert(Value[I] == V) end
        else
            assert(Value == Expected)
        end
    end
    local function Clear()
        local Errors = {}
        local function Attempt(Fn)
            local Ok, Error = xpcall(Fn, debug.traceback)
            if not Ok then table.insert(Errors, tostring(Error)) end
        end
        for _, Object in ipairs(Objects) do Attempt(function() Object:Destroy() end) end
        table.clear(Objects)
        task.wait()
        assert(#Errors == 0, table.concat(Errors, "\n"))
    end
    local function Test(Name, F)
        Context:Test(Name, function()
            local Ok, Error = xpcall(F, debug.traceback)
            local Cleaned, CleanupError = xpcall(Clear, debug.traceback)
            if not Ok then
                if not Cleaned then Error = tostring(Error) .. "\nCleanup failed: " .. tostring(CleanupError) end
                error(Error, 0)
            end
            if not Cleaned then error(CleanupError, 0) end
        end)
    end
    Context:Defer(Clear)
    Test("01 Input empty default", function() Equal(Input():GetValue(), "") end)
    Test("02 Input configured default", function() Equal(Input("abc"):GetValue(), "abc") end)
    Test("03 Single empty default", function() Equal(Options(false):GetValue(), nil) end)
    Test("04 Single configured default", function() Equal(Options(false,"B"):GetValue(), "B") end)
    Test("05 Multi empty default", function() Equal(Options(true):GetValue(), {}) end)
    Test("06 Multi default canonical order", function() Equal(Options(true,{"C","A"}):GetValue(), {"A","C"}) end)
    Test("07 Input setter", function()
        local D = Input("a"); assert(D:SetValue("b")); Equal(D:GetValue(),"b")
    end)
    Test("08 Single setter", function()
        local D = Options(false,"A"); assert(D:SetValue("C")); Equal(D:GetValue(),"C")
    end)
    Test("09 Multi setter canonical order", function()
        local D = Options(true); assert(D:SetValue({"C","B"})); Equal(D:GetValue(),{"B","C"})
    end)
    Test("10 Input default unchanged", function()
        local D = Input("a"); D:SetValue("b"); Equal(D:GetDefault(),"a"); Equal(D:GetConfig().Default,"a")
    end)
    Test("11 Multi default unchanged", function()
        local D = Options(true,{"C","A"}); D:SetValue({"B"}); Equal(D:GetDefault(),{"C","A"})
    end)
    Test("12 Input reset", function()
        local D = Input("a"); D:SetValue("b"); assert(D:ResetValue()); Equal(D:GetValue(),"a")
    end)
    Test("13 Single reset nil", function()
        local D = Options(false); D:SetValue("B"); assert(D:ResetValue()); Equal(D:GetValue(),nil)
    end)
    Test("14 Multi reset", function()
        local D = Options(true,{"C","A"}); D:SetValue({"B"}); assert(D:ResetValue()); Equal(D:GetValue(),{"A","C"})
    end)
    Test("15 Input clear required", function()
        local D = Input("a",{Required=true}); assert(D:ClearValue()); Equal(D:GetValue(),"")
    end)
    Test("16 Single clear required", function()
        local D = Options(false,"A",{Required=true}); assert(D:ClearValue()); Equal(D:GetValue(),nil)
    end)
    Test("17 Multi clear required", function()
        local D = Options(true,{"A"},{Required=true}); assert(D:ClearValue()); Equal(D:GetValue(),{})
    end)
    Test("18 Input invalid type", function()
        local D = Input("a"); Reject(function() D:SetValue(12) end); Equal(D:GetValue(),"a")
    end)
    Test("19 Input nil rejected", function()
        local D = Input(); Reject(function() D:SetValue(nil) end)
    end)
    Test("20 Input length boundary", function()
        local D = Input("",{MaxLength=3}); assert(D:SetValue("abc")); Reject(function() D:SetValue("abcd") end); Equal(D:GetValue(),"abc")
    end)
    Test("21 Single unknown option", function()
        local D = Options(false,"A"); Reject(function() D:SetValue("X") end); Equal(D:GetValue(),"A")
    end)
    Test("22 Single table rejected", function()
        local D = Options(false); Reject(function() D:SetValue({"A"}) end)
    end)
    Test("23 Multi string rejected", function()
        local D = Options(true); Reject(function() D:SetValue("A") end)
    end)
    Test("24 Multi nil rejected", function()
        local D = Options(true); Reject(function() D:SetValue(nil) end)
    end)
    Test("25 Multi duplicate rejected", function()
        local D = Options(true,{"B"}); Reject(function() D:SetValue({"A","A"}) end); Equal(D:GetValue(),{"B"})
    end)
    Test("26 Multi unknown rejected", function()
        local D = Options(true); Reject(function() D:SetValue({"A","X"}) end)
    end)
    Test("27 Multi sparse and dictionary rejected", function()
        local D = Options(true); Reject(function() D:SetValue({[2]="A"}) end); Reject(function() D:SetValue({A=true}) end)
    end)
    Test("28 Multi non-string rejected", function()
        local D = Options(true); Reject(function() D:SetValue({1}) end)
    end)
    Test("29 Setter array isolated", function()
        local D = Options(true); local V = {"A"}; D:SetValue(V); V[1]="B"; Equal(D:GetValue(),{"A"})
    end)
    Test("30 Getter array isolated", function()
        local D = Options(true,{"A"}); local V=D:GetValue(); V[1]="C"; Equal(D:GetValue(),{"A"})
    end)
    Test("31 Independent defaults and values", function()
        local Config={Style="Options",Options={"A","B"},Multi=true,Default={"A"}}
        local A=Create(Config); local B=Create(Config); Config.Default[1]="B"; A:SetValue({"B"}); Equal(B:GetValue(),{"A"})
    end)
    Test("32 OnChanged no initialization or no-op", function()
        local Count=0; local D=Input("a",{OnChanged=function() Count+=1 end}); assert(D:SetValue("a")); assert(Count==0)
    end)
    Test("33 OnChanged receives committed value and reset clear", function()
        local Seen={}; local D
        D=Input("a",{OnChanged=function(V) Equal(D:GetValue(),V); table.insert(Seen,V) end})
        D:SetValue("b"); D:ResetValue(); D:ClearValue(); Equal(Seen,{"b","a",""})
    end)
    Test("34 Multi equivalent order no callback", function()
        local Count=0; local D=Options(true,{"A","C"},{OnChanged=function() Count+=1 end}); D:SetValue({"C","A"}); assert(Count==0)
    end)
    Test("35 Callback array isolated", function()
        local D=Options(true,nil,{OnChanged=function(V) V[1]="C" end}); D:SetValue({"A"}); Equal(D:GetValue(),{"A"})
    end)
    Test("36 OnChanged nil and reentrant change", function()
        local Count=0; local D
        D=Options(false,"A",{OnChanged=function(V) Count+=1; if V==nil then D:SetValue("B") end end})
        D:ClearValue(); assert(Count==2); Equal(D:GetValue(),"B")
    end)
    Test("37 Protected callback failure", function()
        local D=Input("",{OnChanged=function() error("Intentional OnChanged failure") end})
        assert(D:SetValue("a")); Equal(D:GetValue(),"a")
    end)
    Test("38 Callback config validation", function()
        Reject(function() Input("",{OnChanged=true}) end)
        Reject(function() Create({Style="Info",OnChanged=function() end}) end)
    end)
    Test("39 Unsupported styles", function()
        for _, Config in ipairs({{Style="Info"},{Style="Confirm"},{Style="Custom",Buttons={{Name="OK"}}}}) do
            local D=Create(Config); Equal(D:GetValue(),nil); assert(not D:SetValue("x")); assert(not D:ResetValue()); assert(not D:ClearValue())
        end
    end)
    Test("40 Destroyed value and callback cleanup", function()
        local Count=0; local D
        D=Input("a",{OnChanged=function() Count+=1; D:Destroy() end})
        assert(D:SetValue("b")); assert(D:IsDestroyed()); assert(D:GetConfig().OnChanged==nil)
        assert(not D:SetValue("c")); assert(not D:ResetValue()); assert(not D:ClearValue()); Equal(D:GetValue(),"b"); assert(Count==1)
    end)
end
