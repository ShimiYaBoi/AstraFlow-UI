-- AstralFlow UI | Permanent regression suite | Modular only
return function(Context)
    -- AstralFlow UI | Stage 9.5.3 | Input dialog regression
    local RS = game:GetService("ReplicatedStorage")
    local Players = game:GetService("Players")
    local AF = RS:WaitForChild("AstralFlow")
    local Dialog = require(AF.Overlays.Dialog)
    local Theme = require(AF.Core.Theme)
    local Dark = Theme.Get("Dark")
    local PlayerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
    local Objects, Screens = {}, {}
    local function Eq(A,B) assert(A==B,tostring(A).." ~= "..tostring(B)) end
    local function WaitFor(F)
        local Deadline=os.clock()+3
        while not F() and os.clock()<Deadline do task.wait() end
        assert(F(),"Timed out")
    end
    local function New(Config, DataOnly, Entering)
        Config=table.clone(Config or {})
        Config.Style=Config.Style or "Input"
        local Owner
        if not DataOnly then
            local Screen=Instance.new("ScreenGui")
            Screen.DisplayOrder=200
            Screen.Parent=PlayerGui
            table.insert(Screens,Screen)
            Owner=Instance.new("Frame")
            Owner.Size=UDim2.fromOffset(640,400)
            Owner.Parent=Screen
        end
        local D=Dialog.new(Config,Dark,Owner)
        table.insert(Objects,D)
        if not Entering then WaitFor(function() return D:IsVisible() end) end
        return D
    end
    local function Field(D) return D.Root.Content.Input end
    local function Apply(D,Value)
        Field(D).Text=Value
        -- Both immediate and deferred Roblox signal behavior supported.
        task.wait()
    end
    local function Closed(D) WaitFor(function() return D:IsDestroyed() end) end
    local function Clear()
        local Errors = {}
        local function Attempt(Fn)
            local Ok, Error = xpcall(Fn, debug.traceback)
            if not Ok then table.insert(Errors, tostring(Error)) end
        end
        for _, Object in ipairs(Objects) do Attempt(function() Object:Destroy() end) end
        table.clear(Objects)
        for _, S in ipairs(Screens) do Attempt(function() S:Destroy() end) end
        table.clear(Screens)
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

    Test("01 Editable input",function() assert(Field(New()).TextEditable) end)
    Test("02 Single-line field",function() assert(not Field(New()).MultiLine) end)
    Test("03 Default and placeholder",function()
        local D=New({Default="abc",Placeholder="Type here"})
        Eq(Field(D).Text,"abc"); Eq(Field(D).PlaceholderText,"Type here")
    end)
    Test("04 Empty default",function() Eq(Field(New()).Text,"") end)
    Test("05 Typing updates value",function() local D=New(); Apply(D,"hello"); Eq(D:GetValue(),"hello") end)
    Test("06 Typing preserves default",function() local D=New({Default="a"}); Apply(D,"b"); Eq(D:GetDefault(),"a") end)
    Test("07 Typing callback once",function()
        local N,V=0,nil
        local D=New({OnChanged=function(X) N+=1; V=X end})
        Apply(D,"abc"); Eq(N,1); Eq(V,"abc")
    end)
    Test("08 Same text no callback",function()
        local N=0; local D=New({Default="a",OnChanged=function() N+=1 end})
        Apply(D,"a"); Eq(N,0)
    end)
    Test("09 SetValue updates text",function() local D=New(); D:SetValue("abc"); Eq(Field(D).Text,"abc") end)
    Test("10 Programmatic setter no duplicate callback",function()
        local N=0; local D=New({OnChanged=function() N+=1 end})
        D:SetValue("abc"); task.wait(); Eq(N,1)
    end)
    Test("11 Reset after typing",function() local D=New({Default="a"}); Apply(D,"b"); D:ResetValue(); Eq(Field(D).Text,"a") end)
    Test("12 Clear after typing",function() local D=New({Default="a"}); D:ClearValue(); Eq(Field(D).Text,"") end)
    Test("13 Theme preserves text",function() local D=New(); Apply(D,"abc"); D:_applyTheme(Theme.Get("Light")); Eq(Field(D).Text,"abc"); Eq(D:GetValue(),"abc") end)
    Test("14 MaxLength exact boundary",function() local D=New({MaxLength=3}); Apply(D,"abc"); Eq(D:GetValue(),"abc") end)
    Test("15 MaxLength truncates paste",function() local D=New({MaxLength=3}); Apply(D,"abcdef"); Eq(Field(D).Text,"abc"); Eq(D:GetValue(),"abc") end)
    Test("16 UTF8 truncation safe",function() local D=New({MaxLength=3}); Apply(D,"éé"); Eq(D:GetValue(),"é"); Eq(Field(D).Text,"é") end)
    Test("17 UTF8 fully fits",function() local D=New({MaxLength=4}); Apply(D,"éé"); Eq(D:GetValue(),"éé") end)
    Test("18 Truncation callback once",function()
        local N=0; local D=New({MaxLength=3,OnChanged=function() N+=1 end})
        Apply(D,"abcdef"); Eq(N,1)
    end)
    Test("19 Invalid public setter preserves field",function()
        local D=New({Default="a",MaxLength=3}); assert(not pcall(function() D:SetValue("abcd") end))
        Eq(D:GetValue(),"a"); Eq(Field(D).Text,"a")
    end)
    Test("20 Optional submit active",function() assert(New().Root.Actions.Action2.Active) end)
    Test("21 Required empty disabled",function() assert(not New({Required=true}).Root.Actions.Action2.Active) end)
    Test("22 Required whitespace disabled",function() local D=New({Required=true}); Apply(D,"  "); assert(not D.Root.Actions.Action2.Active) end)
    Test("23 Required nonempty enables",function() local D=New({Required=true}); Apply(D,"x"); assert(D.Root.Actions.Action2.Active) end)
    Test("24 Clear disables required submit",function() local D=New({Required=true,Default="a"}); D:ClearValue(); assert(not D.Root.Actions.Action2.Active) end)
    Test("25 Submit result",function()
        local N,V=0,nil; local D=New({Callback=function(X) N+=1; V=X end})
        Apply(D,"abc"); assert(D:Submit()); Closed(D); Eq(N,1); Eq(V,"abc")
    end)
    Test("26 Action submit uses current text",function()
        local V; local D=New({Callback=function(X) V=X end})
        Field(D).Text="latest"; assert(D:_activateAction(2)); Closed(D); Eq(V,"latest")
    end)
    Test("27 Optional empty submit",function()
        local V; local D=New({Callback=function(X) V=X end}); assert(D:Submit()); Closed(D); Eq(V,"")
    end)
    Test("28 Required empty stays open",function() local D=New({Required=true}); assert(not D:Submit()); assert(D:IsVisible()) end)
    Test("29 Required whitespace stays open",function() local D=New({Required=true,Default="  "}); assert(not D:Submit()); assert(D:IsVisible()) end)
    Test("30 Cancel no result",function()
        local N=0; local D=New({Callback=function() N+=1 end}); assert(D:_activateAction(1)); Closed(D); Eq(N,0)
    end)
    Test("31 Escape no result",function()
        local N=0; local D=New({Callback=function() N+=1 end}); assert(D:_handleEscape()); Closed(D); Eq(N,0)
    end)
    Test("32 Escape disabled",function() local D=New({CloseOnEscape=false}); assert(not D:_handleEscape()); assert(D:IsVisible()) end)
    Test("33 Duplicate submission rejected",function()
        local N=0; local D=New({Callback=function() N+=1 end}); assert(D:Submit()); assert(not D:Submit()); Closed(D); Eq(N,1)
    end)
    Test("34 Callback order",function()
        local Events={}; local D=New({Callback=function() table.insert(Events,"Result") end,OnClose=function() table.insert(Events,"Close") end})
        assert(D:Submit()); Closed(D); Eq(table.concat(Events,","),"Result,Close")
    end)
    Test("35 Callback error protected",function()
        local D=New({Callback=function() error("Intentional Input callback failure") end}); assert(D:Submit()); Closed(D)
    end)
    Test("36 Reentrant destruction from typing",function()
        local D; D=New({OnChanged=function() D:Destroy() end}); Field(D).Text="x"; Closed(D)
    end)
    Test("37 Data-only submit",function()
        local V; local D=New({Default="data",Callback=function(X) V=X end},true); assert(D:Submit()); Closed(D); Eq(V,"data")
    end)
    Test("38 Noninteractive styles cannot submit",function()
        local D=New({Style="Info"},true); assert(not D:Submit())
        local O=New({Style="Confirm"},true); assert(not O:Submit())
    end)
    Test("39 Dismiss releases input",function()
        local D=New(); local T=Field(D); assert(D:Dismiss()); assert(not T.TextEditable); assert(not D:Submit()); Closed(D)
    end)
    Test("40 Destroy disconnects input connections",function()
        local D=New(); local Connections=table.clone(D._connections); D:Destroy()
        for _,C in ipairs(Connections) do assert(not C.Connected) end
        assert(not D:Submit()); Eq(D.Root,nil)
    end)
end
