-- Permanent regression suite | Stage 11.5.6
return function(Context)
    local L=Context.Library
    local RS=game:GetService("ReplicatedStorage")
    local Root=RS:WaitForChild("AstralFlow")
    local Manager=require(Root.Core.FloatingToggleManager)
    local Interaction=require(Root.Core.InteractionManager)
    local V=Vector2.new
    local Policy,DefaultTheme=L:GetKeybindConflictPolicy(),L:GetDefaultTheme()
    local function Clear()
        L:DestroyAll()
        L:SetKeybindConflictPolicy("Allow")
        L:SetDefaultTheme(DefaultTheme)
        task.wait()
        assert(Manager._getCount()==0,"Floating toggle registry leaked")
    end
    Context:Defer(function()
        local Ok,Problem=xpcall(Clear,debug.traceback)
        L:SetKeybindConflictPolicy(Policy); L:SetDefaultTheme(DefaultTheme)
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
    local function Fit(P,X,Y)
        P._viewport=function() return V(X,Y) end
        P:_refitViewport()
    end
    local function FitAll(X,Y)
        for _, W in L:GetWindows() do
            local P=W._floatingToggle
            if P then P._viewport=function() return V(X,Y) end end
        end
        Manager.Reflow()
    end
    local function New(C)
        C=table.clone(C or {})
        if C.FloatingToggle==nil then C.FloatingToggle=true end
        local W=L:CreateWindow(C)
        local P=W._floatingToggle
        if P then Fit(P,1000,700) end
        return W,P
    end
    local function Size(P) return V(P.Root.Size.X.Offset,P.Root.Size.Y.Offset) end
    local function Screen(P) return P:_position()+P._host.AbsolutePosition end
    local function Separate(A,B,Gap)
        local P,Q,S,T=Screen(A),Screen(B),Size(A),Size(B)
        Gap=Gap or 8
        return P.X+S.X+Gap<=Q.X+.01 or Q.X+T.X+Gap<=P.X+.01
            or P.Y+S.Y+Gap<=Q.Y+.01 or Q.Y+T.Y+Gap<=P.Y+.01
    end
    local function Bounds(P,X,Y)
        local Q,S=P:_position(),Size(P)
        assert(Q.X>=-.01 and Q.Y>=-.01 and Q.X+S.X<=X+.01 and Q.Y+S.Y<=Y+.01,"Pill outside viewport")
    end
    local function Pairwise(Pills)
        for I=1,#Pills do for J=I+1,#Pills do assert(Separate(Pills[I],Pills[J]),"Pills overlap: "..I.."/"..J) end end
    end
    local function Center(P) return P:_position()+Size(P)/2 end
    local Pointer={}
    local function Begin(P) local C=Center(P); assert(P:_beginGesture(Pointer,false,C)); return C end
    local function Tap(P) local C=Begin(P); assert(P:_endGesture(Pointer,true,C)) end
    local function Palette(W,P)
        local C=W:GetPalette()
        assert(P.Root.BackgroundColor3==C.Surface and P._badge.BackgroundColor3==C.Surface:Lerp(C.Accent,.22))
        assert(P._stroke.Color==C.Accent and P._icon.ImageColor3==C.Accent and P._label.TextColor3==C.Text)
    end
    Test("Single pill retains original placement",function() local W,P=New(); assert(Manager._getCount()==1 and P:_position()==V(856,328) and P.Root.AnchorPoint==V(1,.5) and P.Root.Position==UDim2.new(1,-12,.5,0)) end)
    Test("Two default pills separated",function() local A,P=New(); local B,Q=New(); assert(Manager._getCount()==2 and P:_position()==V(856,328)); Pairwise({P,Q}); assert(Q:_position()==V(856,380)) end)
    Test("Three pill center-out order stable",function()
        local A,P=New(); local B,Q=New(); local C,R=New(); Pairwise({P,Q,R})
        assert(P:_position()==V(856,328) and Q:_position()==V(856,380) and R:_position()==V(856,276))
        Manager.Reflow(); assert(R:_position()==V(856,276))
    end)
    Test("Additional columns in short viewport",function()
        local Pills={}
        for I=1,6 do local W,P=New(); table.insert(Pills,P) end
        FitAll(500,180); Pairwise(Pills)
        local Columns={}
        for _,P in Pills do Bounds(P,500,180); Columns[P:_position().X]=true end
        local Count=0; for _ in Columns do Count+=1 end
        assert(Count>1)
    end)
    Test("Compact packing prevents avoidable overlap",function()
        local A,P=New(); local B,Q=New(); FitAll(156,160); Pairwise({P,Q}); Bounds(P,156,160); Bounds(Q,156,160)
    end)
    Test("Overcrowded viewport remains bounded",function()
        local A,P=New(); local B,Q=New(); local C,R=New(); FitAll(20,10)
        Bounds(P,20,10); Bounds(Q,20,10); Bounds(R,20,10)
        FitAll(1000,700); Pairwise({P,Q,R})
    end)
    Test("Closing earlier window compacts stack",function()
        local A,P=New(); local B,Q=New(); local C,R=New(); A:Close()
        assert(P:IsDestroyed() and Manager._getCount()==2 and Q:_position()==V(856,328)); Pairwise({Q,R})
    end)
    Test("Disable and re-enable joins stack",function()
        local A,P=New(); local B,Q=New(); assert(A:SetFloatingToggleEnabled(false))
        assert(Manager._getCount()==1 and Q:_position()==V(856,328))
        assert(A:SetFloatingToggleEnabled(true)); local R=A._floatingToggle; Fit(R,1000,700)
        assert(P:IsDestroyed() and R~=P and Manager._getCount()==2 and Q:_position()==V(856,328)); Pairwise({Q,R})
    end)
    Test("Hidden window still reserves its pill slot",function()
        local A,P=New(); local B,Q=New(); local Before=Q:_position()
        A:Hide(); assert(P.Root.Visible and A.Gui.Enabled and Q:_position()==Before); Pairwise({P,Q})
    end)
    Test("Disabled ScreenGui releases slot",function()
        local A,P=New(); local B,Q=New(); A.Gui.Enabled=false; task.wait()
        assert(Q:_position()==V(856,328)); A.Gui.Enabled=true; task.wait(); Pairwise({P,Q})
    end)
    Test("Invisible pill releases slot",function()
        local A,P=New(); local B,Q=New(); P.Root.Visible=false; task.wait()
        assert(Q:_position()==V(856,328)); P.Root.Visible=true; task.wait(); Pairwise({P,Q})
    end)
    Test("Explicit position reserves space first",function()
        local A,P=New(); local B,Q=New(); B:SetFloatingTogglePosition(V(856,328))
        assert(Q:_position()==V(856,328) and P:_position()~=V(856,328)); Pairwise({P,Q})
    end)
    Test("Manual overlap remains intentional; auto avoids it",function()
        local A,P=New(); local B,Q=New(); local C,R=New()
        A:SetFloatingTogglePosition(V(856,328)); B:SetFloatingTogglePosition(V(856,328))
        assert(P:_position()==Q:_position() and Separate(P,R) and Separate(Q,R))
    end)
    Test("Reset rejoins automatic layout",function()
        local A,P=New(); local B,Q=New(); B:SetFloatingTogglePosition(V(30,40)); assert(B:ResetFloatingTogglePosition())
        assert(P:_position()==V(856,328) and Q._preferredPosition==nil); Pairwise({P,Q})
    end)
    Test("User drag frees automatic slot",function()
        local A,P=New(); local B,Q=New(); local C=Begin(P)
        local Target=C-V(300,100); assert(P:_moveGesture({},true,Target))
        assert(P:_isGesturing() and P:_endGesture(Pointer,true,Target))
        assert(P:_position()==V(556,228) and Q:_position()==V(856,328) and A:IsVisible()); Pairwise({P,Q})
    end)
    Test("Manual position recovers after viewport expansion",function()
        local A,P=New(); local B,Q=New(); A:SetFloatingTogglePosition(V(750,500))
        FitAll(350,220); Bounds(P,350,220); Bounds(Q,350,220); assert(P._preferredPosition==V(750,500))
        FitAll(1000,700); assert(P:_position()==V(750,500)); Pairwise({P,Q})
    end)
    Test("Viewport resize cancels active pill gesture",function()
        local A,P=New(); local B,Q=New(); local C=Begin(P); FitAll(600,350)
        assert(not P:_isGesturing() and not P:_endGesture(Pointer,true,C) and A:IsVisible()); Pairwise({P,Q})
    end)
    Test("Automatic restack cancels moved pill press",function()
        local A,P=New(); local B,Q=New(); local C=Begin(Q); A:Close()
        assert(Q:_position()==V(856,328) and not Q:_isGesturing() and not Q:_endGesture(Pointer,true,C) and B:IsVisible())
    end)
    Test("Unrelated insertion preserves unchanged press",function()
        local A,P=New(); local C=Begin(P); local B,Q=New()
        assert(P:_isGesturing() and P:_endGesture(Pointer,true,C) and not A:IsVisible() and B:IsVisible())
    end)
    Test("Each pill toggles only owning window",function()
        local A,P=New(); local B,Q=New(); Tap(P); assert(not A:IsVisible() and B:IsVisible())
        Tap(Q); assert(not A:IsVisible() and not B:IsVisible()); Tap(P); assert(A:IsVisible() and not B:IsVisible())
    end)
    Test("Independent theme and accent",function()
        local A,P=New({Theme="Light"}); local B,Q=New({Theme="Dark"}); local Old=Q._stroke.Color
        A:SetAccent(Color3.fromRGB(23,120,219)); Palette(A,P); Palette(B,Q); assert(Q._stroke.Color==Old)
    end)
    Test("Global theme applies to all pills",function()
        local A,P=New({Theme="Dark"}); local B,Q=New({Theme="Dark"}); L:SetTheme("Light")
        Palette(A,P); Palette(B,Q); assert(A:GetTheme()=="Light" and B:GetTheme()=="Light")
    end)
    Test("Re-enable uses latest owning palette",function()
        local A,P=New({Theme="Dark"}); A:SetFloatingToggleEnabled(false); A:SetTheme("Light"); A:SetAccent(Color3.fromRGB(30,140,200))
        A:SetFloatingToggleEnabled(true); local Q=A._floatingToggle; assert(P:IsDestroyed()); Palette(A,Q)
    end)
    Test("Accent reset and hidden pill theme propagation",function()
        local A,P=New({Theme="Dark"}); A:Hide(); A:SetTheme("Light"); A:SetAccent(Color3.fromRGB(220,50,60)); Palette(A,P)
        A:ResetAccent(); Palette(A,P); assert(not A:IsVisible() and P.Root.Visible)
    end)
    Test("Palette changes do not alter position or config",function()
        local A,P=New(); local B,Q=New(); A:SetFloatingToggleText("Custom"); A:SetFloatingTogglePosition(V(80,70))
        local Before=Q:_position(); A:SetTheme("Light"); A:SetAccent(Color3.fromRGB(50,70,100))
        assert(P:_position()==V(80,70) and Q:_position()==Before and A:GetFloatingToggleText()=="Custom")
    end)
    Test("DestroyAll clears registry and active lease",function()
        local A,P=New(); local B,Q=New(); Begin(P); L:DestroyAll()
        assert(Manager._getCount()==0 and not Interaction.IsBusy() and P:IsDestroyed() and Q:IsDestroyed() and #P._connections==0 and #Q._connections==0)
    end)
    Test("External pill destruction unmounts and recovers",function()
        local A,P=New(); local B,Q=New(); A:SetFloatingTogglePosition(V(50,70)); P.Root:Destroy(); task.wait()
        assert(P:IsDestroyed() and A._floatingToggle==nil and not A:IsFloatingToggleEnabled() and Manager._getCount()==1 and Q:_position()==V(856,328))
        assert(A:SetFloatingToggleEnabled(true)); local R=A._floatingToggle; Fit(R,1000,700); assert(R:_position()==V(50,70) and R~=P)
    end)
    Test("External ScreenGui destruction cleans stack",function()
        local A,P=New(); local B,Q=New(); A.Gui:Destroy(); task.wait()
        assert(A.IsClosed and P:IsDestroyed() and Manager._getCount()==1 and Q:_position()==V(856,328))
    end)
    Test("Repeated recreation does not leak",function()
        local A,P=New()
        for I=1,5 do
            local Old=A._floatingToggle; assert(A:SetFloatingToggleEnabled(false) and Manager._getCount()==0 and #Old._connections==0)
            assert(A:SetFloatingToggleEnabled(true) and Manager._getCount()==1)
        end
        A:Close(); assert(Manager._getCount()==0)
    end)
    Test("Layout does not affect window or keybind registries",function()
        local A,P=New(); local B,Q=New(); local Keys,Windows=L:GetKeybindCount(),L:GetWindowCount()
        FitAll(300,300); A:SetFloatingToggleEnabled(false); A:SetFloatingToggleEnabled(true); Manager.Reflow()
        assert(L:GetWindowCount()==Windows and L:GetKeybindCount()==Keys and Manager._getCount()==2)
    end)
end
