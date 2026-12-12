-- Stage 10.5.7 | Permanent regression: ProgressBarVisual
return function(Context)
    local L=Context.Library
    local W,T,S
    local function Clear()
        L:DestroyAll()
        task.wait()
        W,T,S=nil,nil,nil
    end
    Context:Defer(Clear)
    local function New(C) local Config=table.clone(C or {Name="Progress"}); Config.Animated=false; return S:CreateProgressBar(Config) end
    local function Fill(P) return P.Root.Track.Fill end
    local function Near(A,B) assert(math.abs(A-B)<.00001,tostring(A).." ~= "..tostring(B)) end
    local function Test(Name,F)
        Context:Test(Name,function()
            Clear()
            local Ok,Err=xpcall(function()
                W=L:CreateWindow({Title="ProgressBar tests"})
                T=W:CreateTab({Name="Main"})
                S=T:CreateSection({Name="Progress"})
                W:SelectTab(T)
                F()
            end,debug.traceback)
            local Clean,Problem=xpcall(Clear,debug.traceback)
            if not Ok then error(Err,0) end
            if not Clean then error(Problem,0) end
        end)
    end
    Test("Registration",function() local P=New(); assert(S:GetComponent("Progress")==P and P:GetType()=="ProgressBar" and S:GetComponentCount()==1) end)
    Test("Read-only frame",function() local P=New(); assert(P.Root:IsA("Frame") and Fill(P):IsA("Frame") and not Fill(P).Active) end)
    Test("Default empty",function() local P=New(); assert(P:GetValue()==0 and not Fill(P).Visible and P.Root.Display.Text=="0%") end)
    Test("Default populated",function() local P=New({Name="P",Default=65}); Near(Fill(P).Size.X.Scale,.65); assert(Fill(P).Visible and P.Root.Display.Text=="65%") end)
    Test("Custom range",function() local P=New({Name="P",Min=10,Max=210,Default=110}); Near(Fill(P).Size.X.Scale,.5); assert(P.Root.Display.Text=="50%") end)
    Test("SetValue",function() local P=New(); assert(P:SetValue(30)); Near(Fill(P).Size.X.Scale,.3); assert(P.Root.Display.Text=="30%") end)
    Test("SetProgress",function() local P=New(); P:SetProgress(.75); Near(Fill(P).Size.X.Scale,.75); assert(P:GetValue()==75) end)
    Test("SetPercentage",function() local P=New(); P:SetPercentage(80); Near(Fill(P).Size.X.Scale,.8) end)
    Test("Increment decrement",function() local P=New(); P:Increment(25); P:Decrement(5); Near(Fill(P).Size.X.Scale,.2) end)
    Test("Complete",function() local P=New(); assert(P:Complete() and P:IsComplete()); assert(Fill(P).Size.X.Scale==1 and P.Root.Display.Text=="100%") end)
    Test("Reset",function() local P=New({Name="P",Default=20}); P:Complete(); P:Reset(); Near(Fill(P).Size.X.Scale,.2) end)
    Test("Clamped value",function() local P=New(); P:SetValue(200); assert(Fill(P).Size.X.Scale==1); P:SetValue(-1); assert(not Fill(P).Visible) end)
    Test("Range updates ratio",function() local P=New({Name="P",Default=50}); P:SetRange(0,200); Near(Fill(P).Size.X.Scale,.25) end)
    Test("Range clamps current value",function() local P=New({Name="P",Default=80}); P:SetRange(0,40); assert(P:GetValue()==40 and Fill(P).Size.X.Scale==1) end)
    Test("Callback after refresh",function() local P=New(); local N=0; P:SetCallback(function(V) assert(V==25 and P.Root.Display.Text=="25%"); N+=1 end); P:SetValue(25); assert(N==1) end)
    Test("Silent update",function() local N=0; local P=New({Name="P",Callback=function() N+=1 end}); P:SetValue(25,true); assert(N==0 and P.Root.Display.Text=="25%") end)
    Test("Identical value",function() local N=0; local P=New({Name="P",Callback=function() N+=1 end}); P:SetValue(25); assert(not P:SetValue(25) and N==1) end)
    Test("Rename",function() local P=New(); P:SetName("New"); assert(P.Root.Title.Text=="New" and S:GetComponent("New")==P) end)
    Test("Description layout",function() local P=New(); assert(P.Root.Size.Y.Offset==60); P:SetDescription("Details"); assert(P.Root.Size.Y.Offset==78 and P.Root.Description.Visible); P:SetDescription(nil); assert(P.Root.Size.Y.Offset==60 and not P.Root.Description.Visible) end)
    Test("Icon layout",function() local P=New(); assert(not P.Root.Icon.Visible); P:SetIcon("download"); assert(P.Root.Icon.Visible and P.Root.Title.Position.X.Offset==38); P:SetIcon(nil); assert(not P.Root.Icon.Visible and P.Root.Title.Position.X.Offset==12) end)
    Test("Custom icon",function() local P=New({Name="P",Icon="rbxassetid://123"}); assert(P.Root.Icon.Image=="rbxassetid://123") end)
    Test("Hidden initialization",function() local P=New({Name="P",Visible=false}); assert(not P:IsVisible()); P:SetVisible(true); assert(P:IsVisible()) end)
    Test("Disabled initialization",function() local P=New({Name="P",Enabled=false,Default=50}); assert(not P:IsEnabled() and Fill(P).BackgroundColor3==P:GetPalette().Muted); P:SetEnabled(true); assert(Fill(P).BackgroundColor3==P:GetPalette().Accent) end)
    Test("Disabled still updates",function() local P=New(); P:SetEnabled(false); assert(P:SetValue(50)); Near(Fill(P).Size.X.Scale,.5) end)
    Test("Theme propagation",function() local P=New({Name="P",Default=50}); W:SetTheme("Light"); task.wait(.3); assert(P.Root.BackgroundColor3==P:GetPalette().Input and P:GetValue()==50); W:SetTheme("Dark") end)
    Test("Accent propagation",function() local P=New(); local C=Color3.fromRGB(22,150,200); W:SetAccent(C); task.wait(.3); assert(Fill(P).BackgroundColor3==C); W:ResetAccent() end)
    Test("Independent bars",function() local P=New(); local Q=New({Name="Other",Default=75}); P:SetValue(10); Near(Fill(Q).Size.X.Scale,.75) end)
    Test("Invalid config atomic",function() assert(not pcall(function() New({Name="P",Min=100,Max=0}) end) and S:GetComponentCount()==0) end)
    Test("Invalid value atomic",function() local P=New(); assert(not pcall(function() P:SetValue(0/0) end) and P:GetValue()==0 and not Fill(P).Visible) end)
    Test("Destroyed inert",function() local P=New(); P:Destroy(); assert(P:IsDestroyed() and not P:SetValue(20) and S:GetComponentCount()==0) end)
end
