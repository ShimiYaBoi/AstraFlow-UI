-- AstralFlow UI | Permanent regression suite | Modular only
return function(Context)
    -- AstralFlow UI | Stage 9.5.5 | Validation regression
    local RS = game:GetService("ReplicatedStorage")
    local Players = game:GetService("Players")
    local AF = RS:WaitForChild("AstralFlow")
    local Dialog = require(AF.Overlays.Dialog)
    local Theme = require(AF.Core.Theme)
    local Dark = Theme.Get("Dark")
    local PlayerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
    local Objects, Screens, Gates, Threads = {}, {}, {}, {}
    local function Eq(A,B) assert(A==B,tostring(A).." ~= "..tostring(B)) end
    local function WaitFor(F)
        local Deadline=os.clock()+3
        while not F() and os.clock()<Deadline do task.wait() end
        assert(F(),"Timed out")
    end
    local function New(Config, DataOnly, Entering)
        Config=table.clone(Config or {})
        Config.Style=Config.Style or "Input"
        if Config.Style=="Options" then Config.Options=Config.Options or {"A","B","C"} end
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
    local function Closed(D) WaitFor(function() return D:IsDestroyed() end) end
    local function Clear()
        local Errors = {}
        local function Attempt(Fn)
            local Ok, Error = xpcall(Fn, debug.traceback)
            if not Ok then table.insert(Errors, tostring(Error)) end
        end
        for _, T in ipairs(Threads) do
            Attempt(function() if coroutine.status(T) ~= "dead" then task.cancel(T) end end)
        end
        table.clear(Threads)
        for _, Object in ipairs(Objects) do Attempt(function() Object:Destroy() end) end
        table.clear(Objects)
        for _, S in ipairs(Screens) do Attempt(function() S:Destroy() end) end
        table.clear(Screens)
        for _, G in ipairs(Gates) do Attempt(function() G:Destroy() end) end
        table.clear(Gates)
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



    local function Input(Config,Mounted)
        return New(Config,not Mounted)
    end
    local function Options(Config,Mounted)
        Config=table.clone(Config or {}); Config.Style="Options"
        return New(Config,not Mounted)
    end
    local function Invalid(D,Message)
        assert(not D:IsValid()); Eq(D:GetValidationError(),Message)
    end
    local function Valid(D)
        assert(D:IsValid()); Eq(D:GetValidationError(),nil)
    end
    Test("01 Optional input empty valid",function() Valid(Input()) end)
    Test("02 Required input empty invalid",function() Invalid(Input({Required=true}),"This field is required.") end)
    Test("03 Whitespace invalid",function() Invalid(Input({Required=true,Default=" 	"}),"This field is required.") end)
    Test("04 Required input nonempty valid",function() Valid(Input({Required=true,Default="a"})) end)
    Test("05 Required single empty invalid",function() Invalid(Options({Required=true}),"Please select at least one option.") end)
    Test("06 Required single chosen valid",function() Valid(Options({Required=true,Default="A"})) end)
    Test("07 Required multi empty invalid",function() Invalid(Options({Required=true,Multi=true}),"Please select at least one option.") end)
    Test("08 Required multi selected valid",function() Valid(Options({Required=true,Multi=true,Default={"A"}})) end)
    Test("09 Optional single nil valid",function() Valid(Options()) end)
    Test("10 Optional multi empty valid",function() Valid(Options({Multi=true})) end)
    Test("11 Initial validator called once",function() local N=0; local D=Input({Default="abc",Validate=function(V) Eq(V,"abc"); N+=1; return true end}); Valid(D); Eq(N,1) end)
    Test("12 Custom reject with message",function() Invalid(Input({Validate=function() return false,"Too short" end}),"Too short") end)
    Test("13 Custom reject fallback",function() Invalid(Input({Validate=function() return false end}),"Invalid value.") end)
    Test("14 Empty custom message fallback",function() Invalid(Input({Validate=function() return false,"  " end}),"Invalid value.") end)
    Test("15 Accepted message ignored",function() Valid(Input({Validate=function() return true,"Ignored" end})) end)
    Test("16 Required fails before custom",function() local N=0; local D=Input({Required=true,Validate=function() N+=1; return true end}); Invalid(D,"This field is required."); Eq(N,0) end)
    Test("17 SetValue revalidates",function() local D=Input({Validate=function(V) return #V>=3,"Too short" end}); D:SetValue("abc"); Valid(D); D:SetValue("a"); Invalid(D,"Too short") end)
    Test("18 No-op setter skips validator",function() local N=0; local D=Input({Default="a",Validate=function() N+=1; return true end}); D:SetValue("a"); Eq(N,1) end)
    Test("19 Reset revalidates",function() local D=Input({Default="abc",Validate=function(V) return #V>=3,"Too short" end}); D:SetValue("x"); D:ResetValue(); Valid(D) end)
    Test("20 Clear revalidates",function() local D=Input({Required=true,Default="a"}); D:ClearValue(); Invalid(D,"This field is required.") end)
    Test("21 OnChanged sees completed validation",function() local D; local N=0; D=Input({Required=true,OnChanged=function(V) if V=="x" then Valid(D); N+=1 end end}); D:SetValue("x"); Eq(N,1) end)
    Test("22 Validator receives nil",function() local N=0; local D=Options({Validate=function(V) Eq(V,nil); N+=1; return true end}); Valid(D); Eq(N,1) end)
    Test("23 Validator receives defensive array",function() local D=Options({Multi=true,Default={"A"},Validate=function(V) V[1]="C"; return true end}); Eq(D:GetValue()[1],"A"); Valid(D) end)
    Test("24 Validator sees canonical order",function() local N=0; local D=Options({Multi=true,Default={"C","A"},Validate=function(V) Eq(V[1],"A"); Eq(V[2],"C"); N+=1; return true end}); Eq(N,1); Valid(D) end)
    Test("25 Validator error protected",function() Invalid(Input({Validate=function() error("Intentional validator failure") end}),"Validation failed.") end)
    Test("26 Invalid boolean result protected",function() Invalid(Input({Validate=function() return "yes" end}),"Validation failed.") end)
    Test("27 Invalid message result protected",function() Invalid(Input({Validate=function() return false,123 end}),"Validation failed.") end)
    Test("28 Invalid submit stays open",function() local N=0; local D=Input({Validate=function() return false,"No" end,Callback=function() N+=1 end}); assert(not D:Submit()); assert(D:IsVisible()); Eq(N,0) end)
    Test("29 Submit rechecks external validation",function() local Allow=true; local N=0; local D=Input({Validate=function() return Allow,"Blocked" end,Callback=function() N+=1 end}); Valid(D); Allow=false; assert(not D:Submit()); Invalid(D,"Blocked"); Eq(N,0) end)
    Test("30 Submit rechecks and accepts",function() local Allow=false; local N=0; local D=Input({Validate=function() return Allow,"Blocked" end,Callback=function() N+=1 end}); Allow=true; assert(D:Submit()); Closed(D); Eq(N,1) end)
    Test("31 Valid Options submit rechecks",function() local N=0; local D=Options({Default="A",Validate=function() N+=1; return true end}); assert(D:Submit()); Eq(N,2) end)
    Test("32 Error label visible and styled",function() local D=Input({Required=true},true); local E=D.Root.ValidationError; assert(E.Visible); Eq(E.Text,"This field is required."); Eq(E.TextColor3,Dark.Error); assert(not D.Root.Actions.Action2.Active) end)
    Test("33 Error label clears and enables submit",function() local D=Input({Required=true},true); D:SetValue("ok"); assert(not D.Root.ValidationError.Visible); assert(D.Root.Actions.Action2.Active) end)
    Test("34 Options error label updates",function() local D=Options({Multi=true,Required=true},true); assert(D.Root.ValidationError.Visible); D:_activateOption(1); assert(not D.Root.ValidationError.Visible); D:_activateOption(1); assert(D.Root.ValidationError.Visible) end)
    Test("35 Theme changes preserve validation",function() local D=Input({Required=true},true); local P=Theme.Get("Light"); D:_applyTheme(P); Eq(D.Root.ValidationError.TextColor3,P.Error); Invalid(D,"This field is required.") end)
    Test("36 Noninteractive validation not applied",function() local N=0; local D=New({Style="Info",Validate=function() N+=1; return false end},true); Eq(N,0); assert(not D:IsValid()); Eq(D:GetValidationError(),nil) end)
    Test("37 Validator destroys object",function() local D; D=Input({Validate=function(V) if V=="destroy" then D:Destroy() end; return true end}); D:SetValue("destroy"); assert(D:IsDestroyed()); assert(not D:IsValid()); assert(D:GetConfig().Validate==nil) end)
    Test("38 Stale reentrant validator ignored",function() local D; D=Input({Validate=function(V) if V=="old" then D:SetValue("new"); return false,"Stale" end; return true end}); D:SetValue("old"); Eq(D:GetValue(),"new"); Valid(D) end)
    Test("39 Yielded stale validation ignored",function()
        local Gate=Instance.new("BindableEvent"); table.insert(Gates,Gate); local Started,Finished=false,false
        local D=Input({Validate=function(V) if V=="old" then Started=true; Gate.Event:Wait(); return false,"Stale" end; return true end})
        table.insert(Threads,task.spawn(function() D:SetValue("old"); Finished=true end))
        WaitFor(function() return Started end); assert(not D:IsValid()); D:SetValue("new"); Valid(D); Gate:Fire(); WaitFor(function() return Finished end); Eq(D:GetValue(),"new"); Valid(D)
    end)
    Test("40 Destroyed cannot validate or submit",function() local N=0; local D=Input({Validate=function() N+=1; return true end}); D:Destroy(); assert(not D:IsValid()); assert(not D:SetValue("x")); assert(not D:Submit()); Eq(N,1) end)
end
