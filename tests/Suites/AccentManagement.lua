-- Stage 13.4.7 | Permanent AccentManagement regression.
return function(Context)
    local L=Context.Library
    local Expectations=require(script.Parent.Parent.AccentExpectations)
    local Popup=if Context.Distribution=="Modular" then require(game:GetService("ReplicatedStorage"):WaitForChild("AstralFlow").Overlays.Popup) else nil
    local RGB=Color3.fromRGB
    local Black,White=RGB(0,0,0),RGB(255,255,255)
    local Cyan,Amber=RGB(34,211,238),RGB(245,158,11)
    local Tokens={"Background","Surface","Header","Border","Text","Muted","Accent","Hover","Input","AccentText","Success","Warning","Error"}
    local OriginalDefault,OriginalPolicy=L:GetDefaultTheme(),L:GetKeybindConflictPolicy()
    local OriginalNotifications=L:GetNotificationConfiguration()
    local function Clear()
        L:DestroyAll(); L:ResetAccent(); L:ResetNotificationConfiguration(); L:SetDefaultTheme("Dark"); L:SetKeybindConflictPolicy("Allow")
        for _=1,3 do task.wait() end
        assert(L:GetWindowCount()==0 and L:GetPopupCount()==0 and L:GetKeybindCount()==0 and L:GetNotificationCount()==0)
    end
    Context:Defer(function()
        local Clean,CleanupErr=xpcall(Clear,debug.traceback)
        L:SetDefaultTheme(OriginalDefault)
        L:ResetNotificationConfiguration()
        L:ConfigureNotifications(OriginalNotifications)
        L:SetKeybindConflictPolicy(OriginalPolicy)
        if not Clean then error(CleanupErr,0) end
    end)
    local function Test(Name, Run)
        Context:Test(Name,function()
            local Ok,Err=xpcall(function() Clear(); Run() end,debug.traceback)
            local Clean,CleanupErr=xpcall(Clear,debug.traceback)
            if not Ok then error(Err,0) end
            if not Clean then error(CleanupErr,0) end
        end)
    end
    local function Match(A,B)
        for _,K in ipairs(Tokens) do assert(A[K]==B[K],"Palette mismatch: "..K) end
    end
    local function Check(O,Name,Local,Inherited)
        assert(O:GetTheme()==Name,"Theme identity changed")
        local P=Expectations.Resolve(L,Name,Local,Inherited)
        Match(O:GetPalette(),P)
        return P
    end
    local function New(Extra)
        local C={Title="Accent test",Theme="Dark",Icon="palette",Loading=false,Home=false,FloatingToggle=false}
        for K,V in pairs(Extra or {}) do C[K]=V end
        return L:CreateWindow(C)
    end
    local function NewPopup(Extra)
        local C={Title="Accent popup",Theme="Dark",Icon="palette",Animations=false,
            Buttons={{Name="Primary",Style="Primary",Icon="check",CloseOnClick=false},{Name="Secondary",Style="Secondary"}}}
        for K,V in pairs(Extra or {}) do C[K]=V end
        return L:CreatePopup(C)
    end
    local function Wait(F)
        local Deadline=os.clock()+6
        repeat task.wait(); if F() then return end until os.clock()>=Deadline
        error("Accent visuals did not settle",2)
    end
    local function Near(A,B)
        return math.abs(A.R-B.R)<0.001 and math.abs(A.G-B.G)<0.001 and math.abs(A.B-B.B)<0.001
    end
    local function Reject(F) assert(not pcall(F),"Expected validation rejection") end
    local function Finite(V) return V==V and math.abs(V)<math.huge end
    local function NonFiniteColors()
        local C={}
        for _,V in ipairs({math.huge,-math.huge,0/0}) do
            local Ok,A=pcall(Color3.new,V,0,0)
            if Ok and not (Finite(A.R) and Finite(A.G) and Finite(A.B)) then table.insert(C,A) end
        end
        return C
    end
    local function PopupVisual(P)
        local V=assert(P._view); local C=P:GetPalette(); local A=V.Actions[1]; local B=V.Actions[2]
        assert(V.Icon and V.Icon.ImageColor3==C.Accent)
        assert(A.Button.BackgroundColor3==C.Accent and A.Label.TextColor3==C.AccentText)
        assert(A.Icon and A.Icon.ImageColor3==C.AccentText)
        assert(B.Button.BackgroundColor3==C.Surface and B.Label.TextColor3==C.Text)
        return V
    end

    Test("01 | Window constructor resolves bright accent foreground",function()
        local W=New({Accent=White}); assert(Check(W,"Dark",White).AccentText==Black)
    end)
    Test("02 | No window override preserves all original tokens",function()
        local W=New({Theme="Obsidian Cyan"}); Match(W:GetPalette(),L:GetTheme("Obsidian Cyan"))
    end)
    Test("03 | Live window accents recompute foreground in both directions",function()
        local W=New(); W:SetAccent(White); assert(Check(W,"Dark",White).AccentText==Black)
        W:SetAccent(Black); assert(Check(W,"Dark",Black).AccentText==White)
    end)
    Test("04 | Reset restores exact registered palette",function()
        local W=New({Theme="Obsidian",Accent=White}); W:ResetAccent(); Check(W,"Obsidian")
        assert(W._accentOverride==nil)
    end)
    Test("05 | Theme switch re-resolves retained local accent",function()
        local W=New({Accent=White})
        for _,N in ipairs({"Light","Obsidian Cyan","Forest","Dark"}) do W:SetTheme(N); Check(W,N,White) end
        W:ResetAccent(); Check(W,"Dark")
    end)
    Test("06 | Two windows keep independent accents",function()
        local A=New({Accent=White}); local B=New({Theme="Ocean",ToggleKey=Enum.KeyCode.F8})
        A:SetAccent(Amber); Check(A,"Dark",Amber); Check(B,"Ocean")
        B:SetAccent(Cyan); Check(B,"Ocean",Cyan); Check(A,"Dark",Amber)
    end)
    Test("07 | Invalid window setter types are atomic",function()
        local W=New({Accent=Amber}); local P=W:GetPalette()
        for _,V in ipairs({false,1,"white",{},Vector3.zero}) do Reject(function() W:SetAccent(V) end); Match(W:GetPalette(),P); assert(W._accentOverride==Amber) end
        Reject(function() W:SetAccent(nil) end); Match(W:GetPalette(),P)
    end)
    Test("08 | Nonfinite window accent rejected before commit",function()
        local W=New({Accent=Cyan}); local P=W:GetPalette()
        for _,C in ipairs(NonFiniteColors()) do Reject(function() W:SetAccent(C) end); Match(W:GetPalette(),P); assert(W._accentOverride==Cyan) end
    end)
    Test("09 | Invalid window constructor does not register window or key",function()
        Reject(function() New({Accent="white"}) end)
        for _,C in ipairs(NonFiniteColors()) do Reject(function() New({Accent=C}) end) end
        assert(L:GetWindowCount()==0 and L:GetKeybindCount()==0)
    end)
    Test("10 | Frozen config and palette snapshots remain isolated",function()
        local C=table.freeze({Title="Frozen",Theme="Dark",Accent=White,Loading=false,Home=false,FloatingToggle=false})
        local Base=L:GetTheme("Dark"); local W=L:CreateWindow(C); local Got=W:GetPalette()
        Got.Accent=Amber; Got.AccentText=White; Check(W,"Dark",White); W:SetAccent(Cyan)
        assert(C.Accent==White); Match(L:GetTheme("Dark"),Base)
    end)
    Test("11 | Existing and new direct/nested components use resolved palette",function()
        local W=New(); local T=W:Tab({Name="Main"}); local S=T:Section({Name="Controls"})
        local A=T:Toggle({Name="Direct",Default=true}); local B=S:Slider({Name="Nested",Min=0,Max=100,Default=42})
        W:SetAccent(White); local P=Check(W,"Dark",White)
        local C=S:Button({Name="New"}); for _,O in ipairs({A,B,C,S}) do Match(O:GetPalette(),P) end
        assert(A:GetValue() and B:GetValue()==42 and T:GetComponent("Direct")==A and S:GetComponent("Nested")==B)
    end)
    Test("12 | Toggle track, knob and slider center repaint with derived foreground",function()
        local W=New(); local T=W:Tab({Name="Main"}); W:SelectTab(T)
        local A=T:Toggle({Name="Flag",Default=true}); local B=T:Slider({Name="Level",Min=0,Max=100,Default=50})
        local Track=A.Root:FindFirstChild("Track"); local Knob=Track:FindFirstChild("Knob"); local Center=B.Root:FindFirstChild("Center",true)
        assert(Knob and Center)
        for _,C in ipairs({White,Black}) do
            W:SetAccent(C); local P=W:GetPalette()
            Wait(function() return Near(Track.BackgroundColor3,C) and Near(Knob.BackgroundColor3,P.AccentText)
                and Near(Center.BackgroundColor3,P.AccentText) and Near(W._titleIcon.ImageColor3,C) end)
        end
    end)
    Test("13 | Home and mobile pill receive local accents",function()
        local W=New({Home={Anonymous=true,Stats={"Time"}},FloatingToggle=true}); local D=W._homeTab._dashboard
        local F=assert(W._floatingToggle); local Card=assert(D:GetCard("Time")); W:SetAccent(Cyan)
        assert(Card.Root.Icon.ImageColor3==Cyan and D._welcome.Root.Accent.BackgroundColor3==Cyan
            and F._icon.ImageColor3==Cyan and F._stroke.Color==Cyan and W._floatingToggle==F)
    end)
    Test("14 | Active loading screen receives updated accent and survives reveal",function()
        local W=New({Loading={AutoComplete=false,MinimumDuration=0,Animations=false},FloatingToggle=true})
        local H=assert(W:GetLoadingScreen()); local S=assert(W._loading)
        W:SetAccent(White); assert(S._progressFill.BackgroundColor3==White and W:GetLoadingScreen()==H and not H:IsComplete())
        assert(H:Complete()); Wait(function() return H:IsComplete() and W:IsVisible() end)
        Check(W,"Dark",White)
    end)
    Test("15 | Active dialog receives accent without replacement",function()
        local W=New(); local D=W:Dialog({Title="Confirm",Style="Confirm"})
        W:SetAccent(White); Match(D:GetPalette(),Check(W,"Dark",White)); assert(W:GetActiveDialog()==D)
        W:SetAccent(Black); Match(D:GetPalette(),Check(W,"Dark",Black)); assert(W:GetActiveDialog()==D)
    end)
    Test("16 | Hidden window retains accent, visibility and component value",function()
        local W=New({FloatingToggle=true}); local T=W:Tab({Name="Main"}); local A=T:Toggle({Name="Value",Default=true})
        assert(W:Hide()); W:SetAccent(White); Check(W,"Dark",White); assert(not W:IsVisible() and A:GetValue())
        assert(W:Show()); Match(A:GetPalette(),W:GetPalette()); assert(A:GetValue())
    end)
    Test("17 | Window inherited hook updates local-free object",function()
        local W=New(); W:_setInheritedAccent(Cyan); Check(W,"Dark",nil,Cyan); assert(W._accentOverride==nil)
    end)
    Test("18 | Window local override wins and reset reveals newest inherited accent",function()
        local W=New({Accent=White}); W:_setInheritedAccent(Cyan); Check(W,"Dark",White,Cyan)
        W:_setInheritedAccent(Amber); Check(W,"Dark",White,Amber)
        W:ResetAccent(); Check(W,"Dark",nil,Amber)
    end)
    Test("19 | Window inherited accent survives theme switches and clears",function()
        local W=New(); W:_setInheritedAccent(Black); W:SetTheme("Obsidian"); Check(W,"Obsidian",nil,Black)
        Reject(function() W:_setInheritedAccent(false) end); Check(W,"Obsidian",nil,Black)
        W:_setInheritedAccent(nil); Check(W,"Obsidian")
    end)
    Test("20 | Popup constructors respect explicit and omitted accents",function()
        local A=NewPopup({Accent=White}); local B=NewPopup({Theme="Obsidian Cyan"})
        assert(Check(A,"Dark",White).AccentText==Black); Check(B,"Obsidian Cyan")
        PopupVisual(A); PopupVisual(B)
    end)
    Test("21 | Popup primary action uses derived text and icon colors",function()
        local P=NewPopup(); local V=PopupVisual(P)
        assert(P:SetAccent(White)); assert(Check(P,"Dark",White).AccentText==Black); assert(PopupVisual(P)==V)
        assert(P:SetAccent(Black)); assert(Check(P,"Dark",Black).AccentText==White); assert(PopupVisual(P)==V)
    end)
    Test("22 | Popup nil setter restores registered base accent",function()
        local P=NewPopup({Theme="Obsidian",Accent=White}); assert(P:SetAccent(nil)); Check(P,"Obsidian"); PopupVisual(P)
    end)
    Test("23 | Popup theme switch keeps local accent and live geometry",function()
        local P=NewPopup({Accent=White,Size=Vector2.new(380,260),Position=Vector2.new(20,30)})
        local Size,Position,V=P:GetSize(),P:GetPosition(),P._view
        assert(P:SetTheme("Forest")); Check(P,"Forest",White)
        assert(P:GetSize()==Size and P:GetPosition()==Position and PopupVisual(P)==V)
    end)
    Test("24 | Hidden popup can change accent without becoming visible",function()
        local P=NewPopup(); local V=P._view; assert(P:Hide()); assert(P:SetAccent(White)); Check(P,"Dark",White)
        assert(not P:IsVisible() and not V.Gui.Enabled); assert(P:Show()); assert(PopupVisual(P)==V)
    end)
    Test("25 | Popup invalid type and nonfinite setters return false atomically",function()
        local P=NewPopup({Accent=Cyan}); local Before=P:GetPalette(); local V=P._view
        local Bad={false,1,"white",{},Vector3.zero}; for _,C in ipairs(NonFiniteColors()) do table.insert(Bad,C) end
        for _,C in ipairs(Bad) do assert(P:SetAccent(C)==false); Match(P:GetPalette(),Before); assert(P._settings.Accent==Cyan and P._view==V) end
    end)
    Test("26 | Invalid popup constructors do not register objects",function()
        Reject(function() NewPopup({Accent=false}) end)
        for _,C in ipairs(NonFiniteColors()) do Reject(function() NewPopup({Accent=C}) end) end
        assert(L:GetPopupCount()==0)
    end)
    Test("27 | Window and popup do not recolor each other",function()
        local W=New(); local P=NewPopup({Accent=Amber})
        W:SetAccent(White); Check(W,"Dark",White); Check(P,"Dark",Amber)
        assert(P:SetAccent(Cyan)); Check(W,"Dark",White); Check(P,"Dark",Cyan)
    end)
    Test("28 | Popup inherited priority and reset track latest inherited accent",function()
        local P=NewPopup(); assert(P:_setInheritedAccent(Cyan)); Check(P,"Dark",nil,Cyan)
        assert(P:SetAccent(White)); assert(P:_setInheritedAccent(Amber)); Check(P,"Dark",White,Amber)
        assert(P:_setInheritedAccent(false)==false); assert(P:SetAccent(nil)); Check(P,"Dark",nil,Amber)
        assert(P:SetTheme("Ocean")); Check(P,"Ocean",nil,Amber)
        assert(P:_setInheritedAccent(nil)); Check(P,"Ocean"); PopupVisual(P)
    end)
    Test("29 | Unmounted popup constructor accepts inherited and explicit priority",function()
        if Popup then
            local A=Popup.new({Title="Direct",Theme="Dark"},Cyan)
            local B=Popup.new({Title="Direct",Theme="Light",Accent=White},Amber)
            Check(A,"Dark",nil,Cyan); Check(B,"Light",White,Amber)
            assert(B:SetAccent(nil)); Check(B,"Light",nil,Amber); A:Destroy(); B:Destroy()
        else
            -- Standalone has no direct module constructor. Verify the equivalent
            -- inheritance contract through its own public creation path.
            L:SetAccent(Cyan)
            local A=NewPopup({Theme="Dark"}); Check(A,"Dark",nil,Cyan)
            L:SetAccent(Amber); local B=NewPopup({Theme="Light",Accent=White})
            Check(A,"Dark",nil,Amber); Check(B,"Light",White,Amber)
            assert(B:SetAccent(nil)); Check(B,"Light",nil,Amber); A:Destroy(); B:Destroy()
        end
    end)
    Test("30 | Closed/destroyed objects cannot mutate accent or inherit",function()
        local W=New({Accent=Cyan}); local P=NewPopup({Accent=Amber})
        local WP,PP=W:GetPalette(),P:GetPalette(); W:Close(); P:Destroy()
        W:SetAccent(White); W:ResetAccent(); W:_setInheritedAccent(Black); Match(W:GetPalette(),WP)
        assert(not P:SetAccent(White) and not P:_setInheritedAccent(Black)); Match(P:GetPalette(),PP)
        assert(L:GetWindowCount()==0 and L:GetPopupCount()==0)
    end)
end
