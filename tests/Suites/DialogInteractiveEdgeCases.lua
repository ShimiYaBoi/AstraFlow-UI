-- AstralFlow UI | Permanent regression suite | Modular only
return function(Context)
    -- AstralFlow UI | Stage 9.5.6 | Interactive edge cases
    local RS = game:GetService("ReplicatedStorage")
    local AF = RS:WaitForChild("AstralFlow")
    local Library = Context.Library
    local Dialog = require(AF.Overlays.Dialog)
    local Theme = require(AF.Core.Theme)
    local PlayerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    local Objects, Windows, Gates, Threads = {}, {}, {}, {}
    local function Eq(A,B) assert(A==B,tostring(A).." ~= "..tostring(B)) end
    local function WaitFor(F)
        local Deadline = os.clock()+4
        while not F() and os.clock()<Deadline do task.wait() end
        assert(F(),"Timed out")
    end
    local function New(C)
        local D=Dialog.new(C,Theme.Get("Dark")); table.insert(Objects,D); return D
    end
    local function Window(Responsive)
        local W=Library:CreateWindow({Title="Interactive edge case",Theme="Dark",Parent=PlayerGui,Responsive=Responsive})
        table.insert(Windows,W); return W
    end
    local function Open(W,C)
        local D=W:Dialog(C); table.insert(Objects,D)
        WaitFor(function() return D:IsVisible() end); return D
    end
    local function Gate()
        local E=Instance.new("BindableEvent"); table.insert(Gates,E); return E
    end
    local function Spawn(F)
        local Done,OK,Err=false,false,nil
        local T=task.spawn(function() OK,Err=xpcall(F,debug.traceback); Done=true end)
        table.insert(Threads,T)
        return function() WaitFor(function() return Done end); assert(OK,Err) end
    end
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
        for _, W in ipairs(Windows) do Attempt(function() W:Close() end) end
        table.clear(Windows)
        for _, G in ipairs(Gates) do Attempt(function() G:Destroy() end) end
        table.clear(Gates)
        task.wait()
        Attempt(function() Eq(Library:GetWindowCount(), 0) end)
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
    -- A. Reentrancy and concurrent validation
    Test("01 stale rejection cannot replace newer acceptance",function()
        local G=Gate(); local Started=false
        local D=New({Style="Input",Validate=function(V) if V=="old" then Started=true; G.Event:Wait(); return false,"old" end; return true end})
        local Finish=Spawn(function() D:SetValue("old") end); WaitFor(function() return Started end)
        D:SetValue("new"); G:Fire(); Finish(); Eq(D:GetValue(),"new"); assert(D:IsValid())
    end)
    Test("02 stale acceptance cannot replace newer rejection",function()
        local G=Gate(); local Started=false
        local D=New({Style="Input",Validate=function(V) if V=="old" then Started=true; G.Event:Wait() end; return V~="bad","bad" end})
        local Finish=Spawn(function() D:SetValue("old") end); WaitFor(function() return Started end)
        D:SetValue("bad"); G:Fire(); Finish(); assert(not D:IsValid()); Eq(D:GetValidationError(),"bad")
    end)
    Test("03 superseded OnChanged suppressed",function()
        local G=Gate(); local Started=false; local Seen={}
        local D=New({Style="Input",Validate=function(V) if V=="old" then Started=true; G.Event:Wait() end; return true end,OnChanged=function(V) table.insert(Seen,V) end})
        local Finish=Spawn(function() D:SetValue("old") end); WaitFor(function() return Started end)
        D:SetValue("new"); G:Fire(); Finish(); Eq(#Seen,1); Eq(Seen[1],"new")
    end)
    Test("04 submit blocked during validation",function()
        local G=Gate(); local Started=false
        local D=New({Style="Input",Validate=function(V) if V=="wait" then Started=true; G.Event:Wait() end; return true end})
        local Finish=Spawn(function() D:SetValue("wait") end); WaitFor(function() return Started end)
        assert(not D:Submit()); G:Fire(); Finish(); assert(D:IsValid())
    end)
    Test("05 destroy during validation",function()
        local G=Gate(); local Started=false; local Calls=0
        local D=New({Style="Input",Validate=function(V) if V=="wait" then Started=true; G.Event:Wait() end; return true end,OnChanged=function() Calls+=1 end})
        local Finish=Spawn(function() D:SetValue("wait") end); WaitFor(function() return Started end)
        D:Destroy(); G:Fire(); Finish(); assert(D:IsDestroyed()); assert(not D:IsValid()); Eq(Calls,0)
    end)
    Test("06 dismiss during validation",function()
        local G=Gate(); local Started=false
        local D=New({Style="Input",Validate=function(V) if V=="wait" then Started=true; G.Event:Wait() end; return true end})
        local Finish=Spawn(function() D:SetValue("wait") end); WaitFor(function() return Started end)
        assert(D:Dismiss()); G:Fire(); Finish(); Eq(D:GetCloseReason(),"Programmatic"); assert(not D:IsValid())
    end)
    Test("07 nested SetValue wins",function()
        local D; D=New({Style="Input",Validate=function(V) if V=="old" then D:SetValue("new"); return false,"old" end; return true end})
        D:SetValue("old"); Eq(D:GetValue(),"new"); assert(D:IsValid())
    end)
    Test("08 nested OnChanged wins",function()
        local D; D=New({Style="Input",OnChanged=function(V) if V=="a" then D:SetValue("b") end end}); D:SetValue("a"); Eq(D:GetValue(),"b")
    end)
    Test("09 OnChanged destruction",function()
        local D; D=New({Style="Input",OnChanged=function() D:Destroy() end}); D:SetValue("a"); assert(D:IsDestroyed())
    end)
    Test("10 built-in rejection supersedes yielding validator",function()
        local G=Gate(); local Started=false
        local D=New({Style="Input",Required=true,Default="ok",Validate=function(V) if V=="wait" then Started=true; G.Event:Wait() end; return true end})
        local Finish=Spawn(function() D:SetValue("wait") end); WaitFor(function() return Started end)
        D:ClearValue(); G:Fire(); Finish(); Eq(D:GetValidationError(),"This field is required.")
    end)
    -- B. Submission and callback lifecycle
    Test("11 external state rechecked",function() local Allow=true; local D=New({Style="Input",Validate=function() return Allow,"blocked" end}); Allow=false; assert(not D:Submit()); Eq(D:GetValidationError(),"blocked") end)
    Test("12 yielding submit cannot submit newer value",function()
        local G=Gate(); local Started=false; local Block=false; local Calls=0
        local D=New({Style="Input",Default="a",Validate=function(V) if Block and V=="a" then Started=true; G.Event:Wait() end; return true end,Callback=function() Calls+=1 end})
        Block=true; local Finish=Spawn(function() assert(not D:Submit()) end); WaitFor(function() return Started end)
        D:SetValue("b"); G:Fire(); Finish(); Eq(Calls,0); Eq(D:GetValue(),"b")
    end)
    Test("13 duplicate submit during yielding callback",function()
        local G=Gate(); local Started=false; local Calls=0
        local D=New({Style="Input",Callback=function() Calls+=1; Started=true; G.Event:Wait() end})
        local Finish=Spawn(function() assert(D:Submit()) end); WaitFor(function() return Started end)
        assert(not D:Submit()); assert(D:IsDismissing()); G:Fire(); Finish(); Eq(Calls,1); assert(D:IsDestroyed())
    end)
    Test("14 callback precedes close",function() local Order={}; local D=New({Style="Input",Callback=function() table.insert(Order,"result") end,OnClose=function() table.insert(Order,"close") end}); assert(D:Submit()); Eq(table.concat(Order,","),"result,close") end)
    Test("15 callback can destroy",function() local D; local Calls=0; D=New({Style="Input",Callback=function() D:Destroy() end,OnClose=function() Calls+=1 end}); assert(D:Submit()); assert(D:IsDestroyed()); Eq(Calls,1) end)
    Test("16 callback cannot mutate closing value",function() local D; D=New({Style="Input",Default="a",Callback=function() assert(not D:SetValue("b")) end}); assert(D:Submit()); Eq(D:GetValue(),"a") end)
    Test("17 multi result array isolated",function() local D=New({Style="Options",Multi=true,Options={"A","B"},Default={"A"},Callback=function(V) V[1]="B" end}); assert(D:Submit()); Eq(D:GetValue()[1],"A") end)
    Test("18 nil optional selection callback",function() local N=0; local D=New({Style="Options",Options={"A"},Callback=function(V) Eq(V,nil); N+=1 end}); assert(D:Submit()); Eq(N,1) end)
    Test("19 cancel invalid no result",function() local N=0; local D=Open(Window(),{Style="Input",Required=true,Callback=function() N+=1 end}); assert(D:_activateAction(1)); WaitFor(function() return D:IsDestroyed() end); Eq(N,0) end)
    Test("20 close during pending validation no result",function()
        local G=Gate(); local Started=false; local N=0
        local W=Window(); local D=Open(W,{Style="Input",Validate=function(V) if V=="wait" then Started=true; G.Event:Wait() end; return true end,Callback=function() N+=1 end})
        local Finish=Spawn(function() D:SetValue("wait") end); WaitFor(function() return Started end); W:Close(); G:Fire(); Finish(); assert(D:IsDestroyed()); Eq(N,0)
    end)
    -- C. Ownership and modal interaction
    Test("21 replacement invalidates pending validation",function()
        local G=Gate(); local Started=false; local W=Window()
        local D=Open(W,{Style="Input",Validate=function(V) if V=="wait" then Started=true; G.Event:Wait() end; return true end})
        local Finish=Spawn(function() D:SetValue("wait") end); WaitFor(function() return Started end)
        local Other=Open(W,{Style="Info"}); G:Fire(); Finish(); assert(D:IsDestroyed()); Eq(W:GetActiveDialog(),Other)
    end)
    Test("22 minimize during pending validation",function()
        local G=Gate(); local Started=false; local W=Window(); local D=Open(W,{Style="Input",Validate=function(V) if V=="wait" then Started=true; G.Event:Wait() end; return true end})
        local Finish=Spawn(function() D:SetValue("wait") end); WaitFor(function() return Started end); W:Minimize(); G:Fire(); Finish(); assert(D:IsDestroyed()); assert(not W:HasActiveDialog())
    end)
    Test("23 non-top action rejected",function() local D=Open(Window(),{Style="Info"}); Open(Window(),{Style="Info"}); assert(not D:_activateAction(1)); assert(D:IsVisible()) end)
    Test("24 non-top close rejected",function() local D=Open(Window(),{Style="Input"}); Open(Window(),{Style="Info"}); assert(not D:_requestDismiss("CloseButton")); assert(D:IsVisible()) end)
    Test("25 non-top selection rejected",function() local D=Open(Window(),{Style="Options",Options={"A"}}); Open(Window(),{Style="Info"}); assert(not D:_activateOption(1)); Eq(D:GetValue(),nil) end)
    Test("26 non-top programmatic setter allowed",function() local D=Open(Window(),{Style="Input"}); Open(Window(),{Style="Info"}); assert(D:SetValue("new")); Eq(D:GetValue(),"new") end)
    Test("27 non-top submit rejected then restored",function() local D=Open(Window(),{Style="Input"}); local Other=Open(Window(),{Style="Info"}); assert(not D:Submit()); Other:Destroy(); assert(D:Submit()) end)
    Test("28 replacement from result callback",function() local W=Window(); local Other; local D=Open(W,{Style="Input",Callback=function() Other=W:Dialog({Style="Info"}) end}); assert(D:Submit()); assert(D:IsDestroyed()); assert(Other); Eq(W:GetActiveDialog(),Other) end)
    Test("29 invalid replacement preserves active dialog",function() local W=Window(); local D=Open(W,{Style="Input"}); assert(not pcall(function() W:Dialog({Style="Options",Options={}}) end)); Eq(W:GetActiveDialog(),D) end)
    Test("30 external screen destruction clears active",function() local W=Window(); local D=Open(W,{Style="Input"}); W.Gui:Destroy(); WaitFor(function() return D:IsDestroyed() end); assert(not W:HasActiveDialog()) end)
    -- D. Visual layout and cleanup
    Test("31 input not editable during entrance",function() local W=Window(); local D=W:Dialog({Style="Input"}); table.insert(Objects,D); assert(not D.Root.Content.Input.TextEditable); WaitFor(function() return D:IsVisible() end); assert(D.Root.Content.Input.TextEditable) end)
    Test("32 input disabled on dismissal",function() local D=Open(Window(),{Style="Input"}); local Field=D.Root.Content.Input; assert(D:Dismiss()); assert(not Field.TextEditable) end)
    Test("33 short options padding and inset",function() local D=Open(Window(),{Style="Options",Options={"A","B"}}); local C=D.Root.Content; local P=C:FindFirstChildOfClass("UIPadding"); assert(P); Eq(P.PaddingLeft.Offset,1); Eq(P.PaddingRight.Offset,1); Eq(C.VerticalScrollBarInset,Enum.ScrollBarInset.ScrollBar); Eq(C.Option1.Size.X.Offset,0) end)
    Test("34 short list canvas fits",function() local D=Open(Window(),{Style="Options",Options={"A","B"}}); local C=D.Root.Content; WaitFor(function() return C.CanvasSize.Y.Offset>0 end); Eq(C.CanvasSize.Y.Offset,C.Size.Y.Offset) end)
    Test("35 long list remains bounded",function() local O={}; for I=1,30 do O[I]="Option "..I end; local D=Open(Window(),{Style="Options",Options=O}); local C=D.Root.Content; WaitFor(function() return C.CanvasSize.Y.Offset>184 end); Eq(C.Size.Y.Offset,184); assert(C.ClipsDescendants); assert(C.Option30) end)
    Test("36 fixed width across owner resize with responsive opt-out",function() local W=Window(false); local D=Open(W,{Style="Options",Options={"A"},Width=440}); W.Root.Size=UDim2.fromOffset(260,300); task.wait(); Eq(D.Root.Size.X.Offset,440) end)
    Test("37 theme preserves pending validation result",function() local W=Window(); local D=Open(W,{Style="Input",Required=true}); W:SetTheme("Light"); Eq(D.Root.ValidationError.TextColor3,W:GetPalette().Error); assert(not D:IsValid()) end)
    Test("38 rapid canonical multi updates",function() local D=Open(Window(),{Style="Options",Options={"A","B","C"},Multi=true}); for I=1,50 do D:SetValue({"C","A"}); D:ClearValue() end; Eq(#D:GetValue(),0); D:SetValue({"C","A"}); Eq(table.concat(D:GetValue(),","),"A,C") end)
    Test("39 connections released after destroy",function() local D=Open(Window(),{Style="Input",OnChanged=function() end,Validate=function() return true end}); local Connections=table.clone(D._connections); D:Destroy(); for _,C in ipairs(Connections) do assert(not C.Connected) end; Eq(D.Root,nil); Eq(D:GetConfig().Validate,nil); Eq(D:GetConfig().OnChanged,nil) end)
    Test("40 repeated mount and destroy",function() local W=Window(); local Before=#W.Gui:GetDescendants(); for I=1,10 do local D=W:Dialog({Style="Options",Options={"A","B"}}); D:Destroy(); assert(not W:HasActiveDialog()) end; task.wait(); Eq(#W.Gui:GetDescendants(),Before) end)
end
