-- Stage 10.5.7 | Permanent regression: ProgressBarIntegration
return function(Context)
    local L=Context.Library
    local function Clear()
        L:DestroyAll()
        task.wait()
    end
    Context:Defer(Clear)
    local Red,Blue=Color3.new(1,0,0),Color3.new(0,0,1)
    local function New()
        local W=L:CreateWindow({Title="Progress API"})
        local T=W:CreateTab({Name="Main"})
        local S=T:CreateSection({Name="Progress"})
        W:SelectTab(T)
        return W,T,S
    end
    local function Bar(S,C) return S:CreateProgressBar(C or {Name="Progress"}) end
    local function Reject(F) assert(not pcall(F),"Expected validation failure") end
    local function Near(A,B) assert(math.abs(A-B)<.00001,tostring(A).." ~= "..tostring(B)) end
    local function Test(Name,F)
        Context:Test(Name,function()
            Clear()
            local Ok,Err=xpcall(F,debug.traceback)
            local Clean,Problem=xpcall(Clear,debug.traceback)
            if not Ok then error(Err,0) end
            if not Clean then error(Problem,0) end
        end)
    end
    Test("Full configuration",function() local W,T,S=New(); local P=Bar(S,{Name="P",Description="Details",Icon="download",Min=10,Max=110,Default=60,Color=Red,Animated=false,AnimationDuration=.5,DisplayMode="Value",Suffix=" MB",Precision=2,Visible=false,Enabled=false,Indeterminate=true}); assert(P:GetName()=="P" and P.Description=="Details" and P.Icon=="download" and P:GetValue()==60 and P:GetColor()==Red and P:GetDisplayMode()=="Value" and P:IsIndeterminate() and not P:IsVisible() and not P:IsEnabled()); assert(not P:_isIndeterminateAnimating()) end)
    Test("Factory registration",function() local W,T,S=New(); local P=Bar(S); assert(S:GetComponent("Progress")==P and P:GetType()=="ProgressBar" and S:GetComponentCount()==1) end)
    Test("Invalid config atomic",function() local W,T,S=New(); for _,C in {{Name=""},{Name="P",Min=100,Max=0},{Name="P",Color="invalid"},{Name="P",AnimationDuration=-1},{Name="P",Precision=8}} do Reject(function() Bar(S,C) end) end; assert(S:GetComponentCount()==0) end)
    Test("Value public methods",function() local W,T,S=New(); local P=Bar(S,{Name="P",Min=10,Max=110,Default=20}); P:Increment(5); P:Decrement(); assert(P:GetValue()==24); P:SetProgress(.5); Near(P:GetValue(),60); P:SetPercentage(75); Near(P:GetValue(),85); Near(P:GetProgress(),.75); Near(P:GetPercentage(),75); P:Complete(); assert(P:IsComplete()); P:Reset(); assert(P:GetValue()==20 and P:GetDefault()==20) end)
    Test("Range public methods",function() local W,T,S=New(); local P=Bar(S,{Name="P",Default=50}); assert(P:SetRange(10,210)); local A,B=P:GetRange(); assert(A==10 and B==210 and P:GetValue()==50 and not P:SetRange(10,210)); Near(P:GetProgress(),.2) end)
    Test("Range callback only when clamped",function() local W,T,S=New(); local N=0; local P=Bar(S,{Name="P",Default=50,Callback=function() N+=1 end}); P:SetRange(0,200); assert(N==0); P:SetRange(60,100); assert(N==1 and P:GetValue()==60) end)
    Test("Invalid runtime settings atomic",function() local W,T,S=New(); local P=Bar(S); Reject(function() P:SetRange(100,0) end); Reject(function() P:SetValue(0/0) end); Reject(function() P:SetProgress(math.huge) end); Reject(function() P:SetAnimated(1) end); Reject(function() P:SetColor("bad") end); assert(P:GetValue()==0 and P:GetDisplayMode()=="Percentage") end)
    Test("Silent update methods",function() local W,T,S=New(); local N=0; local P=Bar(S,{Name="P",Callback=function() N+=1 end}); P:SetValue(20,true); P:Increment(10,true); P:Decrement(5,true); P:SetProgress(.5,true); P:SetPercentage(25,true); P:Complete(true); P:SetRange(0,50,true); P:Reset(true); assert(N==0 and P:GetValue()==0) end)
    Test("Callback replacement and error isolation",function() local W,T,S=New(); local P=Bar(S); P:SetCallback(function() error("Expected test warning") end); assert(P:SetValue(20)); local N=0; P:SetCallback(function() N+=1 end); P:SetValue(30); P:SetCallback(nil); P:SetValue(40); assert(N==1) end)
    Test("Callback destroys bar",function() local W,T,S=New(); local P=Bar(S); P:SetCallback(function() P:Destroy() end); assert(P:SetValue(20) and P:IsDestroyed() and not P:_isProgressAnimating()) end)
    Test("Metadata setters",function() local W,T,S=New(); local P=Bar(S); P:SetName("New"); P:SetDescription("Details"); P:SetIcon("download"); assert(S:GetComponent("New")==P and P.Description=="Details" and P.Root.Icon.Visible); P:SetIcon(nil); P:SetDescription(nil); assert(not P.Root.Icon.Visible and not P.Root.Description.Visible) end)
    Test("Icon uses configured color",function() local W,T,S=New(); local P=Bar(S,{Name="P",Icon="download",Color=Red}); assert(P.Root.Icon.ImageColor3==Red and P.Root.Display.TextColor3==Red and P.Root.Track.Fill.BackgroundColor3==Red) end)
    Test("Icon follows runtime color and reset",function() local W,T,S=New(); local P=Bar(S,{Name="P",Icon="download"}); P:SetColor(Blue); assert(P.Root.Icon.ImageColor3==Blue); P:SetColor(nil); assert(P.Root.Icon.ImageColor3==P:GetPalette().Accent) end)
    Test("Icon disabled and restored",function() local W,T,S=New(); local P=Bar(S,{Name="P",Icon="download",Color=Red}); P:SetEnabled(false); assert(P.Root.Icon.ImageColor3==P:GetPalette().Muted); P:SetEnabled(true); assert(P.Root.Icon.ImageColor3==Red) end)
    Test("Theme and custom color",function() local W,T,S=New(); local P=Bar(S,{Name="P",Icon="download",Color=Red,Default=50}); W:SetTheme("Light"); W:SetAccent(Blue); task.wait(.3); assert(P:GetColor()==Red and P.Root.Icon.ImageColor3==Red and P:GetValue()==50); P:SetColor(nil); assert(P.Root.Icon.ImageColor3==Blue) end)
    Test("Independent sections",function() local W,T,S=New(); local P=Bar(S); local Q=Bar(T:CreateSection({Name="Other"})); P:SetValue(30); assert(Q:GetValue()==0) end)
    Test("Independent windows",function() local W,T,S=New(); local X,Y,Z=New(); local P=Bar(S,{Name="P",Indeterminate=true}); local Q=Bar(Z,{Name="Q",Indeterminate=true}); W:Close(); assert(P:IsDestroyed() and not P:_isIndeterminateAnimating() and Q:_isIndeterminateAnimating()) end)
    Test("Tab switch suspends loading",function() local W,T,S=New(); local P=Bar(S,{Name="P",Indeterminate=true}); local Other=W:CreateTab({Name="Other"}); W:SelectTab(Other); task.wait(.2); assert(not P:_isIndeterminateAnimating()); W:SelectTab(T); task.wait(.2); assert(P:_isIndeterminateAnimating()) end)
    Test("Tab switch snaps progress",function() local W,T,S=New(); local P=Bar(S,{Name="P",AnimationDuration=2}); local Other=W:CreateTab({Name="Other"}); P:SetValue(80); W:SelectTab(Other); task.wait(.2); assert(not P:_isProgressAnimating()); Near(P.Root.Track.Fill.Size.X.Scale,.8) end)
    Test("Remove by name",function() local W,T,S=New(); local P=Bar(S,{Name="P",Indeterminate=true}); assert(S:RemoveComponent("P") and P:IsDestroyed() and S:GetComponentCount()==0 and not P:_isIndeterminateAnimating()) end)
    Test("Remove by object",function() local W,T,S=New(); local P=Bar(S); P:SetValue(40); assert(S:RemoveComponent(P) and P:IsDestroyed() and not P:_isProgressAnimating()) end)
    Test("Clear components",function() local W,T,S=New(); local P=Bar(S,{Name="P",Indeterminate=true}); local Q=Bar(S); Q:SetValue(70); S:ClearComponents(); assert(P:IsDestroyed() and Q:IsDestroyed() and S:GetComponentCount()==0) end)
    Test("Remove section",function() local W,T,S=New(); local P=Bar(S,{Name="P",Indeterminate=true}); assert(T:RemoveSection(S) and P:IsDestroyed() and not P:_isIndeterminateAnimating()) end)
    Test("Remove tab",function() local W,T,S=New(); local P=Bar(S,{Name="P",Indeterminate=true}); assert(W:RemoveTab(T) and P:IsDestroyed()) end)
    Test("Destroy all",function() local W,T,S=New(); local P=Bar(S,{Name="P",Indeterminate=true}); L:DestroyAll(); assert(P:IsDestroyed() and L:GetWindowCount()==0 and not P:_isIndeterminateAnimating()) end)
    Test("External root destruction",function() local W,T,S=New(); local P=Bar(S,{Name="P",Indeterminate=true}); P.Root:Destroy(); task.wait(); assert(P:IsDestroyed() and S:GetComponentCount()==0 and not P:_isIndeterminateAnimating()) end)
    Test("Destroyed object inert",function() local W,T,S=New(); local P=Bar(S); P:Destroy(); assert(not P:SetValue(10) and not P:Complete() and not P:Reset() and not P:SetRange(0,20)); P:SetIndeterminate(true); P:SetColor(Red); assert(not P:IsIndeterminate()) end)
    Test("ColorPicker integration",function() local W,T,S=New(); local P=Bar(S,{Name="P",Icon="download"}); local C=S:CreateColorPicker({Name="Color",Callback=function(V) P:SetColor(V) end}); C:SetValue(Red); assert(P:GetColor()==Red and P.Root.Icon.ImageColor3==Red) end)
    Test("Keybind registry isolation",function() local W,T,S=New(); local N=L:GetKeybindCount(); local P=Bar(S); local K=S:CreateKeybind({Name="Bind",Default=Enum.KeyCode.F}); assert(L:GetKeybindCount()==N+1); P:SetValue(50); P:Destroy(); assert(L:GetKeybindCount()==N+1) end)
    Test("Notification and modal coexistence",function() local W,T,S=New(); local P=Bar(S,{Name="P",Indeterminate=true}); L:Notify({Title="Progress"}); local D=W:Dialog({Title="Modal"}); P:SetValue(40); assert(P:IsIndeterminate() and P:GetValue()==40 and P:_isIndeterminateAnimating()); D:Destroy() end)
end
