-- Stage 10.5.7 | Permanent regression: ProgressBarAnimation
return function(Context)
    local L=Context.Library
    local W,T,S
    local function Clear()
        L:DestroyAll()
        task.wait()
        W,T,S=nil,nil,nil
    end
    Context:Defer(Clear)
    local function New(C) return S:CreateProgressBar(C or {Name="Progress",AnimationDuration=.2}) end
    local function Fill(P) return P.Root.Track.Fill end
    local function Near(A,B) assert(math.abs(A-B)<.00001,tostring(A).." ~= "..tostring(B)) end
    local function Wait(P,Expected)
        local Deadline=os.clock()+3
        repeat task.wait() until not P:_isProgressAnimating() or os.clock()>=Deadline
        assert(not P:_isProgressAnimating(),"Animation timeout")
        Near(Fill(P).Size.X.Scale,Expected)
    end
    local function Test(Name,F)
        Context:Test(Name,function()
            Clear()
            local Ok,Err=xpcall(function()
                W=L:CreateWindow({Title="Progress animation tests"})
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
    Test("Initial default snaps",function() local P=New({Name="P",Default=60}); Near(Fill(P).Size.X.Scale,.6); assert(not P:_isProgressAnimating()) end)
    Test("Increase animates",function() local P=New(); P:SetValue(80); assert(P:_isProgressAnimating()); Wait(P,.8) end)
    Test("Decrease animates",function() local P=New({Name="P",Default=80}); P:SetValue(20); assert(P:_isProgressAnimating()); Wait(P,.2) end)
    Test("Model and label immediate",function() local P=New(); P:SetValue(75); assert(P:GetValue()==75 and P.Root.Display.Text=="75%"); Wait(P,.75) end)
    Test("Zero fill hides after transition",function() local P=New({Name="P",Default=80}); P:SetValue(0); assert(Fill(P).Visible); Wait(P,0); task.wait(); assert(not Fill(P).Visible) end)
    Test("Zero to positive",function() local P=New(); P:SetValue(40); Wait(P,.4); assert(Fill(P).Visible) end)
    Test("Rapid replacement",function() local P=New(); P:SetValue(90); P:SetValue(20); P:SetValue(60); Wait(P,.6) end)
    Test("Return to displayed value cancels",function() local P=New(); P:SetValue(90); P:SetValue(0); Wait(P,0) end)
    Test("Duplicate value does not cancel",function() local P=New(); P:SetValue(80); assert(not P:SetValue(80) and P:_isProgressAnimating()); Wait(P,.8) end)
    Test("Range change animates ratio",function() local P=New({Name="P",Default=50}); P:SetRange(0,200); Wait(P,.25) end)
    Test("Animated false config",function() local P=New({Name="P",Animated=false}); P:SetValue(80); assert(not P:_isProgressAnimating()); Near(Fill(P).Size.X.Scale,.8) end)
    Test("Disable animation cancels",function() local P=New(); P:SetValue(80); P:SetAnimated(false); assert(not P:_isProgressAnimating()); Near(Fill(P).Size.X.Scale,.8) end)
    Test("Reenable animation",function() local P=New({Name="P",Animated=false}); P:SetAnimated(true); P:SetValue(80); assert(P:_isProgressAnimating()); Wait(P,.8) end)
    Test("Zero duration config",function() local P=New({Name="P",AnimationDuration=0}); P:SetValue(40); assert(not P:_isProgressAnimating()); Near(Fill(P).Size.X.Scale,.4) end)
    Test("Zero duration cancels",function() local P=New(); P:SetValue(50); P:SetAnimationDuration(0); assert(not P:_isProgressAnimating()); Near(Fill(P).Size.X.Scale,.5) end)
    Test("Duration configurable",function() local P=New(); P:SetAnimationDuration(.1); P:Complete(); Wait(P,1) end)
    Test("Invalid animation settings preserve state",function() local P=New(); assert(not pcall(function() P:SetAnimated(1) end)); for _,V in {-1,math.huge,0/0,"bad"} do assert(not pcall(function() P:SetAnimationDuration(V) end)) end; P:SetValue(50); assert(P:_isProgressAnimating()); Wait(P,.5) end)
    Test("Disable component snaps",function() local P=New(); P:SetValue(80); P:SetEnabled(false); assert(not P:_isProgressAnimating()); Near(Fill(P).Size.X.Scale,.8); P:SetValue(30); Near(Fill(P).Size.X.Scale,.3) end)
    Test("Hide component snaps",function() local P=New(); P:SetValue(90); P:SetVisible(false); assert(not P:_isProgressAnimating()); Near(Fill(P).Size.X.Scale,.9) end)
    Test("Hide window snaps",function() local P=New(); P:SetValue(90); W:Hide(); task.wait(.1); assert(not P:_isProgressAnimating()); Near(Fill(P).Size.X.Scale,.9) end)
    Test("Destroy cancels",function() local P=New(); P:SetValue(90); P:Destroy(); assert(P:IsDestroyed() and not P:_isProgressAnimating()) end)
    Test("Percentage display",function() local P=New({Name="P",Max=200,Default=150}); assert(P:GetDisplayMode()=="Percentage" and P.Root.Display.Text=="75%") end)
    Test("Fraction display",function() local P=New({Name="P",Max=200,Default=150}); P:SetDisplayMode("Fraction"); assert(P.Root.Display.Text=="150 / 200") end)
    Test("Value display suffix",function() local P=New({Name="P",Default=50}); P:SetDisplayMode("Value"); P:SetSuffix(" MB"); assert(P.Root.Display.Text=="50 MB") end)
    Test("None display layout",function() local P=New(); P:SetDisplayMode("None"); assert(not P.Root.Display.Visible and P.Root.Title.Size.X.Scale==1); P:SetDisplayMode("Percentage"); assert(P.Root.Display.Visible) end)
    Test("Precision",function() local P=New({Name="P",Default=12.346,DisplayMode="Value"}); P:SetPrecision(2); assert(P.Root.Display.Text=="12.35" and P:GetValue()==12.346) end)
    Test("Formatting during animation",function() local P=New(); P:SetValue(90); P:SetDisplayMode("Value"); P:SetSuffix(" MB"); assert(P.Root.Display.Text=="90 MB" and P:_isProgressAnimating()); Wait(P,.9) end)
    Test("Invalid format atomic",function() local P=New(); assert(not pcall(function() P:SetDisplayMode("bad") end) and not pcall(function() P:SetPrecision(7) end) and not pcall(function() P:SetSuffix(1) end)); assert(P.Root.Display.Text=="0%") end)
    Test("Callbacks do not repeat per frame",function() local N=0; local P=New({Name="P",Callback=function() N+=1 end}); P:SetValue(80); Wait(P,.8); P:SetDisplayMode("Value"); assert(N==1) end)
    Test("Silent animation",function() local N=0; local P=New({Name="P",Callback=function() N+=1 end}); P:SetValue(80,true); Wait(P,.8); assert(N==0) end)
end
