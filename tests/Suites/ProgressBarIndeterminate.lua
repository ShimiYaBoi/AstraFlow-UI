-- Stage 10.5.7 | Permanent regression: ProgressBarIndeterminate
return function(Context)
    local L=Context.Library
    local W,T,S
    local function Clear()
        L:DestroyAll()
        task.wait()
        W,T,S=nil,nil,nil
    end
    Context:Defer(Clear)
    local Red,Blue=Color3.new(1,0,0),Color3.new(0,0,1)
    local function New(C) return S:CreateProgressBar(C or {Name="Progress"}) end
    local function Fill(P) return P.Root.Track.Fill end
    local function Segment(P) return P.Root.Track.Indeterminate end
    local function Near(A,B) assert(math.abs(A-B)<.00001,tostring(A).." ~= "..tostring(B)) end
    local function Test(Name,F)
        Context:Test(Name,function()
            Clear()
            local Ok,Err=xpcall(function()
                W=L:CreateWindow({Title="Progress mode tests"})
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
    Test("Default theme color",function() local P=New(); assert(P:GetColor()==P:GetPalette().Accent and Fill(P).BackgroundColor3==P:GetColor()) end)
    Test("Custom config color",function() local P=New({Name="P",Color=Red,Default=50}); assert(P:GetColor()==Red and Fill(P).BackgroundColor3==Red and P.Root.Display.TextColor3==Red) end)
    Test("Runtime custom color",function() local P=New(); P:SetColor(Blue); assert(P:GetColor()==Blue and Fill(P).BackgroundColor3==Blue and Segment(P).BackgroundColor3==Blue) end)
    Test("Color reset",function() local P=New({Name="P",Color=Red}); P:SetColor(nil); assert(P:GetColor()==P:GetPalette().Accent and Fill(P).BackgroundColor3==P:GetColor()) end)
    Test("Invalid color atomic",function() local P=New({Name="P",Color=Red}); assert(not pcall(function() P:SetColor("red") end) and P:GetColor()==Red) end)
    Test("Custom color survives theme",function() local P=New({Name="P",Color=Red}); W:SetTheme("Light"); task.wait(.3); assert(P:GetColor()==Red and Fill(P).BackgroundColor3==Red) end)
    Test("Custom color survives accent",function() local P=New({Name="P",Color=Red}); W:SetAccent(Blue); task.wait(.3); assert(P:GetColor()==Red and Fill(P).BackgroundColor3==Red) end)
    Test("Theme-bound color changes with accent",function() local P=New(); W:SetAccent(Blue); task.wait(.3); assert(P:GetColor()==Blue and Fill(P).BackgroundColor3==Blue) end)
    Test("Disabled color restored",function() local P=New({Name="P",Color=Red}); P:SetEnabled(false); assert(Fill(P).BackgroundColor3==P:GetPalette().Muted and P:GetColor()==Red); P:SetEnabled(true); assert(Fill(P).BackgroundColor3==Red) end)
    Test("Default determinate",function() local P=New(); assert(not P:IsIndeterminate() and not Segment(P).Visible and not P:_isIndeterminateAnimating()) end)
    Test("Configured indeterminate",function() local P=New({Name="P",Indeterminate=true,Default=50}); assert(P:IsIndeterminate() and Segment(P).Visible and not Fill(P).Visible and P.Root.Display.Text=="Loading...") end)
    Test("Indeterminate starts",function() local P=New(); P:SetIndeterminate(true); assert(P:_isIndeterminateAnimating() and not P:_isProgressAnimating()) end)
    Test("Segment moves",function() local P=New(); P:SetIndeterminate(true); local A=Segment(P).Position.X.Scale; local D=os.clock()+2; repeat task.wait() until Segment(P).Position.X.Scale~=A or os.clock()>=D; assert(Segment(P).Position.X.Scale~=A) end)
    Test("Idempotent mode",function() local P=New(); P:SetIndeterminate(true); P:SetIndeterminate(true); assert(P:IsIndeterminate() and P:_isIndeterminateAnimating()); P:SetIndeterminate(false); P:SetIndeterminate(false); assert(not P:_isIndeterminateAnimating()) end)
    Test("Invalid mode atomic",function() local P=New(); assert(not pcall(function() P:SetIndeterminate(1) end) and not P:IsIndeterminate()) end)
    Test("Stored progress retained",function() local P=New({Name="P",Default=40}); P:SetIndeterminate(true); task.wait(.1); assert(P:GetValue()==40); Near(P:GetPercentage(),40); P:SetIndeterminate(false); Near(Fill(P).Size.X.Scale,.4) end)
    Test("Update while indeterminate",function() local P=New({Name="P",Indeterminate=true}); P:SetValue(80); assert(P:GetValue()==80 and not Fill(P).Visible and P:_isIndeterminateAnimating()); P:SetIndeterminate(false); Near(Fill(P).Size.X.Scale,.8) end)
    Test("No callbacks for mode changes",function() local N=0; local P=New({Name="P",Callback=function() N+=1 end}); P:SetIndeterminate(true); task.wait(.15); P:SetIndeterminate(false); assert(N==0) end)
    Test("Value callbacks still work",function() local N=0; local P=New({Name="P",Indeterminate=true,Callback=function() N+=1 end}); P:SetValue(20); P:SetValue(30,true); assert(N==1 and P:GetValue()==30) end)
    Test("Entering cancels determinate animation",function() local P=New(); P:SetValue(90); P:SetIndeterminate(true); assert(not P:_isProgressAnimating() and P:_isIndeterminateAnimating() and not Fill(P).Visible) end)
    Test("Exit restores precision and format",function() local P=New({Name="P",Max=200,Default=150,DisplayMode="Fraction",Precision=2}); P:SetIndeterminate(true); P:SetSuffix(" MB"); P:SetIndeterminate(false); assert(P.Root.Display.Text=="150.00 / 200.00 MB" and not Segment(P).Visible) end)
    Test("None mode hides loading label",function() local P=New({Name="P",Indeterminate=true,DisplayMode="None"}); assert(not P.Root.Display.Visible); P:SetDisplayMode("Value"); assert(P.Root.Display.Visible and P.Root.Display.Text=="Loading...") end)
    Test("Disabled suspends resumes",function() local P=New({Name="P",Indeterminate=true}); P:SetEnabled(false); assert(not P:_isIndeterminateAnimating() and Segment(P).Visible); P:SetEnabled(true); assert(P:_isIndeterminateAnimating()) end)
    Test("Hidden suspends resumes",function() local P=New({Name="P",Indeterminate=true}); P:SetVisible(false); assert(not P:_isIndeterminateAnimating()); P:SetVisible(true); assert(P:_isIndeterminateAnimating()) end)
    Test("Window hidden suspends resumes",function() local P=New({Name="P",Indeterminate=true}); W:Hide(); task.wait(.1); assert(not P:_isIndeterminateAnimating()); W:Show(); task.wait(.1); assert(P:_isIndeterminateAnimating()) end)
    Test("Animation disabled static",function() local P=New({Name="P",Indeterminate=true,Animated=false}); assert(not P:_isIndeterminateAnimating() and Segment(P).Visible); Near(Segment(P).Position.X.Scale,.35); P:SetAnimated(true); assert(P:_isIndeterminateAnimating()) end)
    Test("Duration zero static",function() local P=New({Name="P",Indeterminate=true}); P:SetAnimationDuration(0); assert(not P:_isIndeterminateAnimating()); P:SetAnimationDuration(.25); assert(P:_isIndeterminateAnimating()) end)
    Test("Multiple independent segments",function() local P=New({Name="P",Indeterminate=true}); local Q=New({Name="Q",Indeterminate=true}); P:SetIndeterminate(false); assert(not P:_isIndeterminateAnimating() and Q:_isIndeterminateAnimating()) end)
    Test("Complete retained under loading",function() local P=New({Name="P",Indeterminate=true}); P:Complete(); assert(P:IsComplete() and P:IsIndeterminate()); P:SetIndeterminate(false); assert(Fill(P).Size.X.Scale==1 and P.Root.Display.Text=="100%") end)
    Test("Destroy cancels segment",function() local P=New({Name="P",Indeterminate=true}); P:Destroy(); assert(P:IsDestroyed() and not P:_isIndeterminateAnimating() and not P:IsIndeterminate()); P:SetIndeterminate(true) end)
end
