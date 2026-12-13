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
    local A,B={},{}
    local function New()
        local W=L:CreateWindow({Title="Pointer tests",Size=Vector2.new(580,400)})
        local T=W:CreateTab({Name="Main"})
        local S=T:CreateSection({Name="Controls"})
        local X=S:CreateSlider({Name="Slider",Min=0,Max=100,Default=0})
        local C=S:CreateColorPicker({Name="Color"})
        W:SelectTab(T)
        C:Open()
        local D=os.clock()+3
        repeat task.wait() until (C.Root.Panel.SaturationValue.AbsoluteSize.X>0 and C.Root.Size.Y.Offset==260 and X.Root.Hitbox.Track.AbsoluteSize.X>0) or os.clock()>=D
        assert(C.Root.Panel.SaturationValue.AbsoluteSize.X>0 and X.Root.Hitbox.Track.AbsoluteSize.X>0,"Layout unavailable")
        return W,T,S,X,C
    end
    local function SX(X,N) local F=X.Root.Hitbox.Track; return F.AbsolutePosition.X+F.AbsoluteSize.X*N end
    local function CP(C,N,M) local F=C.Root.Panel.SaturationValue; return F.AbsolutePosition+F.AbsoluteSize*Vector2.new(N,M) end
    local function Slider(X,Touch) return X:_beginSliderDrag(A,Touch==true,SX(X,.25)) end
    local function Color(C,Touch) return C:_beginColorDrag("SV",A,Touch==true,CP(C,.5,.5)) end
    local function Win(W,Touch,Kind) return W:_beginWindowGesture(Kind or "Drag",A,Touch==true,Vector2.new(100,100)) end
    local function Test(Name,F)
        Context:Test(Name,function()
            ClearCase()
            local Ok,Err=xpcall(F,debug.traceback)
            local Cleaned,Problem=xpcall(ClearCase,debug.traceback)
            if not Ok then error(Err,0) end
            if not Cleaned then error(Problem,0) end
        end)
    end
    Test("Slider claims ownership",function() local W,T,S,X,C=New(); assert(Slider(X) and X:_isSliderDragging()) end)
    Test("Color claims ownership",function() local W,T,S,X,C=New(); assert(Color(C) and C:_isColorDragging()) end)
    Test("Window claims drag ownership",function() local W=New(); assert(Win(W) and W:_isWindowGesturing()) end)
    Test("Window claims resize ownership",function() local W=New(); assert(Win(W,false,"Resize") and W:_isWindowGesturing()) end)
    Test("Slider blocks color",function() local W,T,S,X,C=New(); assert(Slider(X) and not Color(C)) end)
    Test("Color blocks slider",function() local W,T,S,X,C=New(); assert(Color(C) and not Slider(X)) end)
    Test("Slider blocks window drag",function() local W,T,S,X,C=New(); assert(Slider(X) and not Win(W)) end)
    Test("Color blocks window resize",function() local W,T,S,X,C=New(); assert(Color(C) and not Win(W,false,"Resize")) end)
    Test("Window blocks slider",function() local W,T,S,X,C=New(); assert(Win(W) and not Slider(X)) end)
    Test("Window blocks color",function() local W,T,S,X,C=New(); assert(Win(W) and not Color(C)) end)
    Test("Window resize blocks drag",function() local W=New(); assert(Win(W,false,"Resize") and not Win(W)) end)
    Test("Second slider blocked",function() local W,T,S,X,C=New(); local Y=S:CreateSlider({Name="Other",Min=0,Max=100}); assert(Slider(X) and not Slider(Y)) end)
    Test("Second window blocked",function() local W=New(); local V=New(); assert(Win(W) and not Win(V)) end)
    Test("Mouse slider movement",function() local W,T,S,X,C=New(); Slider(X); assert(X:_moveSliderDrag(B,true,SX(X,.8)) and X:GetValue()==80) end)
    Test("Mouse slider ignores touch move",function() local W,T,S,X,C=New(); Slider(X); local V=X:GetValue(); assert(not X:_moveSliderDrag(B,false,SX(X,.8)) and X:GetValue()==V) end)
    Test("Touch slider accepts owner",function() local W,T,S,X,C=New(); Slider(X,true); assert(X:_moveSliderDrag(A,false,SX(X,.8)) and X:GetValue()==80) end)
    Test("Touch slider rejects other pointer",function() local W,T,S,X,C=New(); Slider(X,true); local V=X:GetValue(); assert(not X:_moveSliderDrag(B,false,SX(X,.8)) and X:GetValue()==V) end)
    Test("Touch slider ignores unrelated release",function() local W,T,S,X,C=New(); Slider(X,true); assert(not X:_endSliderDrag(B,false) and X:_isSliderDragging()) end)
    Test("Touch slider owner releases",function() local W,T,S,X,C=New(); Slider(X,true); assert(X:_endSliderDrag(A,false) and not X:_isSliderDragging() and Color(C)) end)
    Test("Mouse slider release transfers ownership",function() local W,T,S,X,C=New(); Slider(X); assert(X:_endSliderDrag(B,true) and Color(C)) end)
    Test("Touch color ignores unrelated move",function() local W,T,S,X,C=New(); Color(C,true); assert(not C:_moveColorDrag(B,false,CP(C,.8,.8))) end)
    Test("Touch color ignores unrelated release",function() local W,T,S,X,C=New(); Color(C,true); assert(not C:_endColorDrag(B,false) and C:_isColorDragging()) end)
    Test("Color owner releases",function() local W,T,S,X,C=New(); Color(C,true); assert(C:_endColorDrag(A,false) and Slider(X)) end)
    Test("Touch window rejects other move",function() local W=New(); Win(W,true); local Old=W.Root.Position; assert(not W:_moveWindowGesture(B,false,Vector2.new(150,150)) and W.Root.Position==Old) end)
    Test("Touch window ignores other release",function() local W=New(); Win(W,true); assert(not W:_endWindowGesture(B,false) and W:_isWindowGesturing()) end)
    Test("Touch window owner releases",function() local W,T,S,X,C=New(); Win(W,true); assert(W:_endWindowGesture(A,false) and Slider(X)) end)
    Test("Mouse window ignores touch move",function() local W=New(); Win(W); assert(not W:_moveWindowGesture(B,false,Vector2.new(200,200))) end)
    Test("Mouse window accepts mouse movement",function() local W=New(); Win(W); assert(W:_moveWindowGesture(B,true,Vector2.new(120,120))) end)
    Test("Window resize accepts owner",function() local W=New(); Win(W,true,"Resize"); assert(W:_moveWindowGesture(A,false,Vector2.new(110,110))) end)
    Test("Modal cancels slider",function() local W,T,S,X,C=New(); Slider(X); W:Dialog({Title="Modal"}); assert(not X:_isSliderDragging() and not Slider(X)) end)
    Test("Modal cancels color",function() local W,T,S,X,C=New(); Color(C); W:Dialog({Title="Modal"}); assert(not C:_isColorDragging() and not Color(C)) end)
    Test("Modal cancels window",function() local W=New(); Win(W); W:Dialog({Title="Modal"}); assert(not W:_isWindowGesturing() and not Win(W)) end)
    Test("Modal in another window cancels gesture",function() local W,T,S,X,C=New(); local V=New(); Slider(X); V:Dialog({Title="Modal"}); assert(not X:_isSliderDragging() and not Slider(X)) end)
    Test("Hide cancels slider",function() local W,T,S,X,C=New(); Slider(X); W:Hide(); assert(not X:_isSliderDragging()); W:Show(); assert(Slider(X)) end)
    Test("Hide cancels color",function() local W,T,S,X,C=New(); Color(C); W:Hide(); assert(not C:_isColorDragging()) end)
    Test("Hide cancels window",function() local W=New(); Win(W); W:Hide(); assert(not W:_isWindowGesturing()) end)
    Test("Disable slider releases ownership",function() local W,T,S,X,C=New(); Slider(X); X:SetEnabled(false); assert(not X:_isSliderDragging() and Color(C)) end)
    Test("Destroy color releases ownership",function() local W,T,S,X,C=New(); Color(C); C:Destroy(); assert(not C:_isColorDragging() and Slider(X)) end)
    Test("Tab change cancels slider",function() local W,T,S,X,C=New(); Slider(X); W:SelectTab(W:CreateTab({Name="Other"})); local D=os.clock()+2; repeat task.wait() until not X:_isSliderDragging() or os.clock()>=D; assert(not X:_isSliderDragging() and Win(W)) end)
    Test("Keybind toggle cancels active gesture",function() local W,T,S,X,C=New(); Slider(X); assert(W:_dispatchToggleKey(Enum.KeyCode.RightShift,false,false) and not W:IsVisible() and not X:_isSliderDragging()) end)
end
