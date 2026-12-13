-- AstralFlow UI | Permanent regression suite | Modular only
return function(Context)
    -- AstralFlow UI | Stage 9.5.4 | Options dialog regression
    local RS = game:GetService("ReplicatedStorage")
    local Players = game:GetService("Players")
    local AF = RS:WaitForChild("AstralFlow")
    local Dialog = require(AF.Overlays.Dialog)
    local Theme = require(AF.Core.Theme)
    local Icons = require(AF.Utilities.Icons)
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
        Config.Style=Config.Style or "Options"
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


    local function Row(D,I) return D.Root.Content["Option"..I] end
    local function Marker(D,I,Name,Text)
        local R=Row(D,I)
        local Icon=R.SelectionIcon
        local Data=assert(Icons.Get(Name))
        assert(Icon:IsA("ImageLabel") and Icon.Visible)
        Eq(Icon.Image,Data.Image)
        Eq(Icon.ImageRectSize,Data.ImageRectSize)
        Eq(Icon.ImageRectOffset,Data.ImageRectOffset)
        Eq(R.Label.Text,Text)
        Eq(R.Text,"")
    end
    local function Values(D,Expected)
        local V=D:GetValue()
        if type(Expected)=="table" then
            assert(type(V)=="table"); Eq(#V,#Expected)
            for I,X in ipairs(Expected) do Eq(V[I],X) end
        else Eq(V,Expected) end
    end
    Test("01 Single rows exist",function() local D=New(); assert(Row(D,1):IsA("TextButton")); assert(Row(D,3)) end)
    Test("02 Single default marker",function() local D=New({Default="B"}); Marker(D,2,"circle-dot","B"); Marker(D,1,"circle","A") end)
    Test("03 Single selection changes value",function() local D=New(); assert(D:_activateOption(2)); Values(D,"B") end)
    Test("04 Single selection replaces old",function() local D=New({Default="A"}); assert(D:_activateOption(3)); Values(D,"C") end)
    Test("05 Single indicators refresh",function() local D=New({Default="A"}); D:_activateOption(2); Marker(D,1,"circle","A"); Marker(D,2,"circle-dot","B") end)
    Test("06 Single repeat no callback",function() local N=0; local D=New({Default="A",OnChanged=function() N+=1 end}); assert(D:_activateOption(1)); Eq(N,0) end)
    Test("07 Single change callback",function() local N,V=0,nil; local D=New({OnChanged=function(X) N+=1; V=X end}); D:_activateOption(2); Eq(N,1); Eq(V,"B") end)
    Test("08 Single clear resets marker",function() local D=New({Default="A"}); D:ClearValue(); Values(D,nil); Marker(D,1,"circle","A") end)
    Test("09 Single programmatic set",function() local D=New(); D:SetValue("C"); Marker(D,3,"circle-dot","C") end)
    Test("10 Single reset",function() local D=New({Default="A"}); D:_activateOption(2); D:ResetValue(); Values(D,"A") end)
    Test("11 Multi defaults",function() local D=New({Multi=true,Default={"C","A"}}); Values(D,{"A","C"}); Marker(D,1,"circle-check","A") end)
    Test("12 Multi adds",function() local D=New({Multi=true}); D:_activateOption(2); Values(D,{"B"}) end)
    Test("13 Multi removes",function() local D=New({Multi=true,Default={"A","B"}}); D:_activateOption(2); Values(D,{"A"}) end)
    Test("14 Multi canonical order",function() local D=New({Multi=true}); D:_activateOption(3); D:_activateOption(1); Values(D,{"A","C"}) end)
    Test("15 Multi all selected",function() local D=New({Multi=true}); for I=1,3 do D:_activateOption(I) end; Values(D,{"A","B","C"}) end)
    Test("16 Multi toggle empty",function() local D=New({Multi=true}); D:_activateOption(1); D:_activateOption(1); Values(D,{}) end)
    Test("17 Multi markers",function() local D=New({Multi=true}); D:_activateOption(2); Marker(D,2,"circle-check","B"); D:_activateOption(2); Marker(D,2,"circle","B") end)
    Test("18 Multi callback copy",function() local D=New({Multi=true,OnChanged=function(V) V[1]="C" end}); D:_activateOption(1); Values(D,{"A"}) end)
    Test("19 Multi default independent",function() local D=New({Multi=true,Default={"A"}}); D:_activateOption(2); Eq(#D:GetDefault(),1); D:ResetValue(); Values(D,{"A"}) end)
    Test("20 Required single empty disabled",function() local D=New({Required=true}); assert(not D.Root.Actions.Action2.Active); assert(not D:Submit()) end)
    Test("21 Required single picked enabled",function() local D=New({Required=true}); D:_activateOption(1); assert(D.Root.Actions.Action2.Active) end)
    Test("22 Required single clear disabled",function() local D=New({Required=true,Default="A"}); D:ClearValue(); assert(not D.Root.Actions.Action2.Active) end)
    Test("23 Required multi empty disabled",function() local D=New({Required=true,Multi=true}); assert(not D.Root.Actions.Action2.Active); assert(not D:Submit()) end)
    Test("24 Required multi last removed",function() local D=New({Required=true,Multi=true,Default={"A"}}); D:_activateOption(1); assert(not D.Root.Actions.Action2.Active) end)
    Test("25 Required multi adds enabled",function() local D=New({Required=true,Multi=true}); D:_activateOption(1); assert(D.Root.Actions.Action2.Active) end)
    Test("26 Single submit",function() local V,N=nil,0; local D=New({Callback=function(X) V=X; N+=1 end}); D:_activateOption(2); assert(D:Submit()); Closed(D); Eq(V,"B"); Eq(N,1) end)
    Test("27 Multi submit ordered copy",function() local D; local N=0; D=New({Multi=true,Callback=function(V) Eq(V[1],"A"); Eq(V[2],"C"); N+=1; V[1]="B" end}); D:_activateOption(3); D:_activateOption(1); assert(D:Submit()); Closed(D); Values(D,{"A","C"}); Eq(N,1) end)
    Test("28 Optional single nil submit",function() local N=0; local D=New({Callback=function(V) Eq(V,nil); N+=1 end}); assert(D:Submit()); Closed(D); Eq(N,1) end)
    Test("29 Optional multi empty submit",function() local N=0; local D=New({Multi=true,Callback=function(V) Eq(#V,0); N+=1 end}); assert(D:Submit()); Closed(D); Eq(N,1) end)
    Test("30 Confirm button submits",function() local N=0; local D=New({Default="A",Callback=function() N+=1 end}); assert(D:_activateAction(2)); Closed(D); Eq(N,1) end)
    Test("31 Cancel has no result",function() local N=0; local D=New({Callback=function() N+=1 end}); assert(D:_activateAction(1)); Closed(D); Eq(N,0) end)
    Test("32 Duplicate submit prevented",function() local N=0; local D=New({Callback=function() N+=1 end}); assert(D:Submit()); assert(not D:Submit()); Closed(D); Eq(N,1) end)
    Test("33 Invalid row rejected",function() local D=New(); assert(not D:_activateOption(0)); assert(not D:_activateOption(4)); Values(D,nil) end)
    Test("34 Long list scrolls",function() local O={}; for I=1,20 do O[I]="Option "..I end; local D=New({Options=O}); local C=D.Root.Content; assert(C:IsA("ScrollingFrame")); WaitFor(function() return C.CanvasSize.Y.Offset>184 end); assert(C.Size.Y.Offset<=184); assert(Row(D,20)) end)
    Test("35 Short list fits",function() local D=New(); local C=D.Root.Content; WaitFor(function() return C.CanvasSize.Y.Offset>0 end); assert(C.Size.Y.Offset<=184); Eq(C.Size.Y.Offset,C.CanvasSize.Y.Offset) end)
    Test("36 Theme preserves selection",function() local D=New({Default="B"}); local P=Theme.Get("Light"); D:_applyTheme(P); Values(D,"B"); Eq(Row(D,2).Label.TextColor3,P.Accent); Eq(Row(D,2).SelectionIcon.ImageColor3,P.Accent); Marker(D,2,"circle-dot","B") end)
    Test("37 OnChanged destroys reentrantly",function() local D; D=New({OnChanged=function() D:Destroy() end}); assert(D:_activateOption(1)); assert(D:IsDestroyed()) end)
    Test("38 Data-only submit supported",function() local N=0; local D=New({Default="A",Callback=function(V) Eq(V,"A"); N+=1 end},true); assert(D:Submit()); Closed(D); Eq(N,1) end)
    Test("39 Dismiss disables options",function() local D=New(); local R=Row(D,1); assert(D:Dismiss()); assert(not R.Active); assert(not D:_activateOption(1)); Closed(D) end)
    Test("40 Connections cleaned up",function() local D=New(); local C=table.clone(D._connections); D:Destroy(); for _,X in ipairs(C) do assert(not X.Connected) end; assert(not D:_activateOption(1)); assert(not D:Submit()) end)
end

