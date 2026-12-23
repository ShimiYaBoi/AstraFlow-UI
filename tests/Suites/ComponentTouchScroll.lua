-- Permanent regression suite | Stage 11.3.6
return function(Context)
    local L=Context.Library
    local V=Vector2.new
    local A,B={},{}
    local Policy=L:GetKeybindConflictPolicy()
    local function Clear() L:DestroyAll(); L:SetKeybindConflictPolicy("Allow"); task.wait() end
    local function Wait(F)
        local D=os.clock()+3
        repeat task.wait() until F() or os.clock()>=D
        assert(F(),"Expected lifecycle transition timed out")
    end
    local function New()
        local W=L:CreateWindow({Size=V(600,440)})
        local T=W:CreateTab({Name="Main"})
        local S=T:CreateSection({Name="Controls"})
        local X=S:CreateSlider({Name="Slider",Min=0,Max=100,Default=0})
        local C=S:CreateColorPicker({Name="Color"})
        W:SelectTab(T); C:Open()
        Wait(function() return X.Root.Hitbox.Track.AbsoluteSize.X>0 and C.Root.Panel.SaturationValue.AbsoluteSize.X>0 and C.Root.Panel.Hue.AbsoluteSize.Y>0 end)
        return W,T,S,X,C,T.Page
    end
    local function SX(X,N) local F=X.Root.Hitbox.Track; return F.AbsolutePosition.X+F.AbsoluteSize.X*N end
    local function CP(C,Kind,N,M) local F=if Kind=="Hue" then C.Root.Panel.Hue else C.Root.Panel.SaturationValue; return F.AbsolutePosition+F.AbsoluteSize*V(N,M) end
    local function Slider(X,Touch) assert(X:_beginSliderDrag(A,Touch~=false,SX(X,.25))) end
    local function Color(C,Touch,Kind) local K=Kind or "SV"; assert(C:_beginColorDrag(K,A,Touch~=false,CP(C,K,.5,.5))) end
    local function EndSlider(X,Touch) assert(X:_endSliderDrag(if Touch==false then B else A,Touch==false)) end
    local function EndColor(C,Touch) assert(C:_endColorDrag(if Touch==false then B else A,Touch==false)) end
    local function Nested(Root)
        local Parent=Root.Parent
        local Inner=Instance.new("ScrollingFrame")
        Inner.Name="NestedScrollTest"; Inner.Size=UDim2.new(1,0,0,320); Inner.CanvasSize=UDim2.fromOffset(0,400)
        Inner.ScrollingEnabled=true; Inner.Parent=Parent; Root.Parent=Inner
        task.wait(); task.wait()
        return Inner,Parent
    end
    Context:Defer(function()
        local Ok,Problem=xpcall(Clear,debug.traceback)
        L:SetKeybindConflictPolicy(Policy)
        if not Ok then error(Problem,0) end
    end)
    local function Test(Name,F)
        Context:Test(Name,function()
            local Ok,Err=xpcall(function() Clear(); F() end,debug.traceback)
            local Cleaned,Problem=xpcall(Clear,debug.traceback)
            if not Ok then error(Err,0) end
            if not Cleaned then error(Problem,0) end
        end)
    end
    Test("Touch slider locks and restores page",function() local W,T,S,X,C,P=New(); assert(P.ScrollingEnabled); Slider(X); assert(not P.ScrollingEnabled); EndSlider(X); assert(P.ScrollingEnabled) end)
    Test("Slider mouse leaves scrolling enabled",function() local W,T,S,X,C,P=New(); Slider(X,false); assert(P.ScrollingEnabled); EndSlider(X,false); assert(P.ScrollingEnabled) end)
    Test("SV touch locks and restores page",function() local W,T,S,X,C,P=New(); Color(C); assert(not P.ScrollingEnabled); EndColor(C); assert(P.ScrollingEnabled) end)
    Test("Hue touch locks and restores page",function() local W,T,S,X,C,P=New(); Color(C,true,"Hue"); assert(not P.ScrollingEnabled); EndColor(C); assert(P.ScrollingEnabled) end)
    Test("Color mouse lock behavior preserved",function() local W,T,S,X,C,P=New(); Color(C,false); assert(not P.ScrollingEnabled); EndColor(C,false); assert(P.ScrollingEnabled) end)
    Test("Slider preserves pre-disabled scroll",function() local W,T,S,X,C,P=New(); P.ScrollingEnabled=false; Slider(X); EndSlider(X); assert(not P.ScrollingEnabled) end)
    Test("Color preserves pre-disabled scroll",function() local W,T,S,X,C,P=New(); P.ScrollingEnabled=false; Color(C); EndColor(C); assert(not P.ScrollingEnabled) end)
    Test("Nested slider locks both ancestors",function() local W,T,S,X,C,P=New(); local I=Nested(X.Root); Slider(X); assert(not I.ScrollingEnabled and not P.ScrollingEnabled); EndSlider(X); assert(I.ScrollingEnabled and P.ScrollingEnabled) end)
    Test("Nested color locks both ancestors",function() local W,T,S,X,C,P=New(); local I=Nested(C.Root); Color(C); assert(not I.ScrollingEnabled and not P.ScrollingEnabled); EndColor(C); assert(I.ScrollingEnabled and P.ScrollingEnabled) end)
    Test("Nested slider preserves mixed flags",function() local W,T,S,X,C,P=New(); local I=Nested(X.Root); I.ScrollingEnabled=false; Slider(X); EndSlider(X); assert(not I.ScrollingEnabled and P.ScrollingEnabled) end)
    Test("Nested color preserves mixed flags",function() local W,T,S,X,C,P=New(); local I=Nested(C.Root); P.ScrollingEnabled=false; Color(C); EndColor(C); assert(I.ScrollingEnabled and not P.ScrollingEnabled) end)
    Test("Unrelated touch cannot unlock slider",function() local W,T,S,X,C,P=New(); Slider(X); assert(not X:_endSliderDrag(B,false) and not P.ScrollingEnabled); EndSlider(X); assert(P.ScrollingEnabled) end)
    Test("Unrelated touch cannot unlock color",function() local W,T,S,X,C,P=New(); Color(C); assert(not C:_endColorDrag(B,false) and not P.ScrollingEnabled); EndColor(C); assert(P.ScrollingEnabled) end)
    Test("Mouse event cannot unlock touch slider",function() local W,T,S,X,C,P=New(); Slider(X); assert(not X:_endSliderDrag(A,true) and not P.ScrollingEnabled); EndSlider(X) end)
    Test("Blocked component cannot change lock",function() local W,T,S,X,C,P=New(); Slider(X); assert(not C:_beginColorDrag("SV",B,true,CP(C,"SV",.5,.5)) and not P.ScrollingEnabled); EndSlider(X); assert(P.ScrollingEnabled) end)
    Test("Ownership transfers with scroll restoration",function() local W,T,S,X,C,P=New(); Slider(X); EndSlider(X); assert(P.ScrollingEnabled); Color(C); assert(not P.ScrollingEnabled); EndColor(C); assert(P.ScrollingEnabled) end)
    Test("Disable slider restores",function() local W,T,S,X,C,P=New(); Slider(X); X:SetEnabled(false); assert(not X:_isSliderDragging() and P.ScrollingEnabled) end)
    Test("Disable color restores",function() local W,T,S,X,C,P=New(); Color(C); C:SetEnabled(false); assert(not C:_isColorDragging() and P.ScrollingEnabled) end)
    Test("Hide slider restores",function() local W,T,S,X,C,P=New(); Slider(X); X:SetVisible(false); assert(not X:_isSliderDragging() and P.ScrollingEnabled) end)
    Test("Close picker restores",function() local W,T,S,X,C,P=New(); Color(C); assert(C:Close() and not C:_isColorDragging() and P.ScrollingEnabled) end)
    Test("Window hide restores",function() local W,T,S,X,C,P=New(); Slider(X); assert(W:Hide()); assert(not X:_isSliderDragging() and P.ScrollingEnabled) end)
    Test("Window minimize restores",function() local W,T,S,X,C,P=New(); Color(C); W:Minimize(); assert(not C:_isColorDragging() and P.ScrollingEnabled) end)
    Test("Modal restores",function() local W,T,S,X,C,P=New(); Color(C); W:Dialog({Title="Modal"}); assert(not C:_isColorDragging() and P.ScrollingEnabled) end)
    Test("Slider destruction restores",function() local W,T,S,X,C,P=New(); Slider(X); X:Destroy(); assert(not X:_isSliderDragging() and P.ScrollingEnabled) end)
    Test("Color destruction restores",function() local W,T,S,X,C,P=New(); Color(C); C:Destroy(); assert(not C:_isColorDragging() and P.ScrollingEnabled) end)
    Test("Tab switch restores",function() local W,T,S,X,C,P=New(); local Other=W:CreateTab({Name="Other"}); Slider(X); W:SelectTab(Other); Wait(function() return not X:_isSliderDragging() and P.ScrollingEnabled end) end)
    Test("Reparent active slider restores old ancestors",function() local W,T,S,X,C,P=New(); local I,Parent=Nested(X.Root); Slider(X); X.Root.Parent=Parent; Wait(function() return not X:_isSliderDragging() end); assert(I.ScrollingEnabled and P.ScrollingEnabled); Slider(X); EndSlider(X); assert(P.ScrollingEnabled) end)
    Test("Destroying callback releases slider lock",function() local W,T,S,X,C,P=New(); X:SetCallback(function() X:Destroy() end); Slider(X); assert(X:IsDestroyed() and P.ScrollingEnabled) end)
    Test("Destroying callback releases color lock",function() local W,T,S,X,C,P=New(); C:SetCallback(function() C:Destroy() end); Color(C); assert(C:IsDestroyed() and P.ScrollingEnabled) end)
    Test("Repeated touch cycles restore original flags",function() local W,T,S,X,C,P=New(); for I=1,5 do Slider(X); EndSlider(X); Color(C); EndColor(C); assert(P.ScrollingEnabled) end end)
end
