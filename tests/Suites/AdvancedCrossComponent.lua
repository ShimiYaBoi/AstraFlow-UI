-- Permanent regression suite | Stage 10.6.6
return function(Context)
    local L=Context.Library
    local PreviousPolicy=L:GetKeybindConflictPolicy()
    local function ClearCase()
        L:DestroyAll()
        L:SetKeybindConflictPolicy("Allow")
        task.wait()
    end
    Context:Defer(function()
        local Ok,Problem=xpcall(ClearCase,debug.traceback)
        L:SetKeybindConflictPolicy(PreviousPolicy)
        if not Ok then error(Problem,0) end
    end)
    local Red,Blue=Color3.new(1,0,0),Color3.new(0,0,1)
    local function New()
        local W=L:CreateWindow({Title="Advanced integration"})
        local T=W:CreateTab({Name="Main"})
        local S=T:CreateSection({Name="Controls"})
        W:SelectTab(T)
        return W,T,S
    end
    local function Bar(S,C)
        local Config=table.clone(C or {Name="Progress"})
        Config.Animated=false
        return S:CreateProgressBar(Config)
    end
    local function Test(Name,F)
        Context:Test(Name,function()
            ClearCase()
            local Ok,Err=xpcall(F,debug.traceback)
            local Cleaned,Problem=xpcall(ClearCase,debug.traceback)
            if not Ok then error(Err,0) end
            if not Cleaned then error(Problem,0) end
        end)
    end
    local function Near(A,B) assert(math.abs(A-B)<.00001) end
    local function WaitFor(F)
        local Deadline=os.clock()+3
        repeat task.wait() until F() or os.clock()>=Deadline
        assert(F(),"Timed out")
    end
    Test("ColorPicker changes progress color",function() local W,T,S=New(); local P=Bar(S); local C=S:CreateColorPicker({Name="Color",Callback=function(V) P:SetColor(V) end}); C:SetValue(Red); assert(P:GetColor()==Red) end)
    Test("ColorPicker synchronizes icon fill and label",function() local W,T,S=New(); local P=Bar(S,{Name="P",Icon="download"}); local C=S:CreateColorPicker({Name="Color",Callback=function(V) P:SetColor(V) end}); C:SetHex("0000FF"); assert(P.Root.Icon.ImageColor3==Blue and P.Root.Track.Fill.BackgroundColor3==Blue and P.Root.Display.TextColor3==Blue) end)
    Test("ColorPicker silent does not change target",function() local W,T,S=New(); local P=Bar(S,{Name="P",Color=Blue}); local C=S:CreateColorPicker({Name="Color",Callback=function(V) P:SetColor(V) end}); C:SetValue(Red,true); assert(P:GetColor()==Blue) end)
    Test("ColorPicker changes window accent",function() local W,T,S=New(); local P=Bar(S); local C=S:CreateColorPicker({Name="Accent",Callback=function(V) W:SetAccent(V) end}); C:SetValue(Red); assert(W:GetPalette().Accent==Red and P:GetColor()==Red) end)
    Test("Custom progress color survives accent",function() local W,T,S=New(); local P=Bar(S,{Name="P",Color=Blue}); local C=S:CreateColorPicker({Name="Accent",Callback=function(V) W:SetAccent(V) end}); C:SetValue(Red); assert(P:GetColor()==Blue); P:SetColor(nil); assert(P:GetColor()==Red) end)
    Test("Slider sets progress value",function() local W,T,S=New(); local P=Bar(S); local A=S:CreateSlider({Name="Slider",Min=0,Max=100,Default=0,Callback=function(V) P:SetValue(V) end}); A:SetValue(65); assert(P:GetValue()==65 and P.Root.Display.Text=="65%") end)
    Test("Slider normalized custom range",function() local W,T,S=New(); local P=Bar(S,{Name="P",Min=10,Max=210}); local A=S:CreateSlider({Name="Slider",Min=0,Max=100,Default=0,Callback=function(V) P:SetPercentage(V) end}); A:SetValue(25); Near(P:GetValue(),60) end)
    Test("Silent slider does not change progress",function() local W,T,S=New(); local P=Bar(S); local A=S:CreateSlider({Name="Slider",Min=0,Max=100,Default=0,Callback=function(V) P:SetValue(V) end}); A:SetValue(50,true); assert(P:GetValue()==0) end)
    Test("Progress callback synchronizes slider silently",function() local W,T,S=New(); local A=S:CreateSlider({Name="Slider",Min=0,Max=100,Default=0}); local P=Bar(S,{Name="P",Callback=function(V) A:SetValue(V,true) end}); P:SetValue(70); assert(A:GetValue()==70) end)
    Test("Bidirectional updates avoid recursion",function() local W,T,S=New(); local P=Bar(S); local N=0; local A=S:CreateSlider({Name="Slider",Min=0,Max=100,Default=0,Callback=function(V) N+=1; P:SetValue(V) end}); P:SetCallback(function(V) N+=1; A:SetValue(V,true) end); A:SetValue(40); assert(N==2 and P:GetValue()==40 and A:GetValue()==40) end)
    Test("Toggle controls indeterminate mode",function() local W,T,S=New(); local P=Bar(S); local A=S:CreateToggle({Name="Loading",Default=false,Callback=function(V) P:SetIndeterminate(V) end}); A:SetValue(true); assert(P:IsIndeterminate()); A:SetValue(false); assert(not P:IsIndeterminate()) end)
    Test("Toggle loading retains progress",function() local W,T,S=New(); local P=Bar(S,{Name="P",Default=40}); local A=S:CreateToggle({Name="Loading",Default=false,Callback=function(V) P:SetIndeterminate(V) end}); A:Toggle(); P:SetValue(75); A:Toggle(); assert(P:GetValue()==75 and P.Root.Display.Text=="75%") end)
    Test("Toggle controls enabled state",function() local W,T,S=New(); local P=Bar(S); local A=S:CreateToggle({Name="Enabled",Default=true,Callback=function(V) P:SetEnabled(V) end}); A:SetValue(false); assert(not P:IsEnabled() and P:SetValue(50)); A:SetValue(true); assert(P:IsEnabled()) end)
    Test("Dropdown selects display mode",function() local W,T,S=New(); local P=Bar(S,{Name="P",Default=50}); local D=S:CreateDropdown({Name="Mode",Options={"Percentage","Fraction","Value","None"},Default="Percentage",Callback=function(V) if V then P:SetDisplayMode(V) end end}); D:SetValue("Fraction"); assert(P.Root.Display.Text=="50 / 100"); D:SetValue("None"); assert(not P.Root.Display.Visible) end)
    Test("Dropdown selects progress preset",function() local W,T,S=New(); local P=Bar(S); local D=S:CreateDropdown({Name="Preset",Options={"Zero","Half","Full"},Default="Zero",Callback=function(V) P:SetValue(({Zero=0,Half=50,Full=100})[V] or 0) end}); D:SetValue("Half"); assert(P:GetValue()==50); D:SetValue("Full"); assert(P:IsComplete()) end)
    Test("Input updates progress",function() local W,T,S=New(); local P=Bar(S); local I=S:CreateInput({Name="Amount",Default="0",Numeric=true,Callback=function(V) local N=tonumber(V); if N then P:SetValue(N) end end}); I:SetValue("35"); assert(P:GetValue()==35) end)
    Test("Input updates progress suffix",function() local W,T,S=New(); local P=Bar(S,{Name="P",DisplayMode="Value",Default=25}); local I=S:CreateInput({Name="Units",Default="",Callback=function(V) P:SetSuffix(V) end}); I:SetValue(" MB"); assert(P.Root.Display.Text=="25 MB") end)
    Test("Button completes progress",function() local W,T,S=New(); local P=Bar(S); local B=S:CreateButton({Name="Complete",Callback=function() P:Complete() end}); assert(B:Fire() and P:IsComplete()) end)
    Test("Button resets several components",function() local W,T,S=New(); local P=Bar(S,{Name="P",Default=20}); local C=S:CreateColorPicker({Name="Color",Default=Blue}); P:Complete(); C:SetValue(Red); local B=S:CreateButton({Name="Reset",Callback=function() P:Reset(); C:Reset() end}); B:Fire(); assert(P:GetValue()==20 and C:GetValue()==Blue) end)
    Test("Disabled button does not update target",function() local W,T,S=New(); local P=Bar(S); local B=S:CreateButton({Name="Complete",Enabled=false,Callback=function() P:Complete() end}); assert(not B:Fire() and P:GetValue()==0) end)
    Test("Keybind activation completes progress",function() local W,T,S=New(); local P=Bar(S); local K=S:CreateKeybind({Name="Complete",Default=Enum.KeyCode.F,Callback=function() P:Complete() end}); assert(K:_activateKey(Enum.KeyCode.F) and P:IsComplete()) end)
    Test("Disabled keybind does not update target",function() local W,T,S=New(); local P=Bar(S); local K=S:CreateKeybind({Name="Complete",Default=Enum.KeyCode.F,Enabled=false,Callback=function() P:Complete() end}); assert(not K:_activateKey(Enum.KeyCode.F) and P:GetValue()==0) end)
    Test("Keybind can toggle loading",function() local W,T,S=New(); local P=Bar(S); local K=S:CreateKeybind({Name="Loading",Default=Enum.KeyCode.G,Callback=function() P:SetIndeterminate(not P:IsIndeterminate()) end}); K:_activateKey(Enum.KeyCode.G); assert(P:IsIndeterminate()); K:_activateKey(Enum.KeyCode.G); assert(not P:IsIndeterminate()) end)
    Test("Completion callback creates notification once",function() local W,T,S=New(); local P=Bar(S,{Name="P",Callback=function(V) if V==100 then L:Notify({Title="Complete",Duration=10}) end end}); local N=L:GetNotificationCount(); P:Complete(); P:Complete(); assert(L:GetNotificationCount()==N+1) end)
    Test("Window and library notifications coexist",function() local W,T,S=New(); local P=Bar(S,{Name="P",Callback=function() W:Notify({Title="Progress",Duration=10}) end}); L:Notify({Title="Global",Duration=10}); P:SetValue(50); assert(W:GetNotificationCount()==2 and L:GetNotificationCount()==2) end)
    Test("Button opens modal",function() local W,T,S=New(); local B=S:CreateButton({Name="Modal",Callback=function() W:Dialog({Title="Confirm"}) end}); B:Fire(); assert(W:HasActiveDialog()) end)
    Test("Modal permits programmatic progress",function() local W,T,S=New(); local P=Bar(S); local D=W:Dialog({Title="Working"}); P:SetValue(70); assert(P:GetValue()==70 and W:HasActiveDialog()); D:Destroy() end)
    Test("Cross-section callbacks",function() local W,T,S=New(); local O=T:CreateSection({Name="Other"}); local P=Bar(O); local B=S:CreateButton({Name="Complete",Callback=function() P:Complete() end}); B:Fire(); assert(P:IsComplete()) end)
    Test("Cross-window callbacks",function() local W,T,S=New(); local X,Y,Z=New(); local P=Bar(Z); local C=S:CreateColorPicker({Name="Color",Callback=function(V) P:SetColor(V) end}); C:SetValue(Red); assert(P:GetColor()==Red); W:Close(); assert(not P:IsDestroyed()) end)
    Test("Destroyed target safely ignores callback updates",function() local W,T,S=New(); local P=Bar(S); local B=S:CreateButton({Name="Update",Callback=function() assert(not P:SetValue(50)) end}); P:Destroy(); assert(B:Fire() and P:IsDestroyed()) end)
end
