-- Stage 13.4.7 | Permanent AccentEdgeCases regression.
return function(Context)
    local L=Context.Library
    local Expectations=require(script.Parent.Parent.AccentExpectations)
    local InternalTheme=if Context.Distribution=="Modular" then require(game:GetService("ReplicatedStorage"):WaitForChild("AstralFlow").Core.Theme) else nil
    local RGB=Color3.fromRGB
    local White,Black=RGB(255,255,255),RGB(0,0,0)
    local Cyan,Amber=RGB(20,205,220),RGB(245,170,45)
    local Names={"Dark","Light","Midnight","AMOLED","Nord","Rose","Ocean","Forest","Obsidian","Obsidian Cyan"}
    local OriginalDefault,OriginalPolicy=L:GetDefaultTheme(),L:GetKeybindConflictPolicy()
    local OriginalNotifications=L:GetNotificationConfiguration()
    local function Clear()
        L:DestroyAll(); L:ResetAccent(); L:ResetNotificationConfiguration()
        L:SetDefaultTheme("Dark"); L:SetKeybindConflictPolicy("Allow")
        for _=1,3 do task.wait() end
        assert(L:GetWindowCount()==0 and L:GetPopupCount()==0 and L:GetNotificationCount()==0 and L:GetKeybindCount()==0)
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
    local function Match(O,Name,Local,Global)
        local Actual=O:GetPalette()
        for K,V in pairs(Expectations.Resolve(L,Name,Local,Global)) do assert(Actual[K]==V,"Palette mismatch: "..K) end
    end
    local function Window(Name,Extra)
        local C={Title="Accent edge test",Theme=Name,Icon="palette",Loading=false,Home=false,FloatingToggle=false}
        for K,V in pairs(Extra or {}) do C[K]=V end
        return L:Window(C)
    end
    local function Buttons()
        return {{Name="Primary",Style="Primary",Icon="check",CloseOnClick=false},
            {Name="Danger",Style="Danger",Icon="trash-2",CloseOnClick=false},
            {Name="Secondary",Style="Secondary",Icon="x",CloseOnClick=false}}
    end
    local function Popup(Name,Extra)
        local C={Title="Accent edge popup",Theme=Name,Icon="palette",Animations=false,Buttons=Buttons()}
        for K,V in pairs(Extra or {}) do C[K]=V end
        return L:Popup(C)
    end
    local function Dialog(W,Extra)
        local C={Title="Accent edge dialog",Style="Custom",Buttons=Buttons()}
        for K,V in pairs(Extra or {}) do C[K]=V end
        return W:Dialog(C)
    end
    local function Notify(Kind)
        return L:Notify({Title=Kind or "Info",Type=Kind or "Info",Duration=0})
    end
    local function Near(A,B)
        return math.abs(A.R-B.R)<.001 and math.abs(A.G-B.G)<.001 and math.abs(A.B-B.B)<.001
    end
    local function Wait(F)
        local Deadline=os.clock()+5
        repeat if F() then return end; task.wait() until os.clock()>=Deadline
        error("Visual state timed out",2)
    end
    local function Lin(X)
        X=math.clamp(X,0,1)
        return if X<=.04045 then X/12.92 else ((X+.055)/1.055)^2.4
    end
    local function Lum(C) return .2126*Lin(C.R)+.7152*Lin(C.G)+.0722*Lin(C.B) end
    local function Contrast(A,B)
        local X,Y=Lum(A),Lum(B)
        return (math.max(X,Y)+.05)/(math.min(X,Y)+.05)
    end
    local function Danger(P)
        return if Contrast(P.Error,White)>=4.5 then White else Black
    end
    local function PopupVisual(O)
        local P=O:GetPalette()
        local A=O._view.Actions
        assert(A[1].Button.BackgroundColor3==P.Accent and A[1].Label.TextColor3==P.AccentText and A[1].Icon.ImageColor3==P.AccentText)
        assert(A[2].Button.BackgroundColor3==P.Error and A[2].Label.TextColor3==Danger(P) and A[2].Icon.ImageColor3==Danger(P))
        assert(A[3].Button.BackgroundColor3==P.Surface and A[3].Label.TextColor3==P.Text and A[3].Icon.ImageColor3==P.Text)
        assert(Contrast(A[2].Button.BackgroundColor3,A[2].Label.TextColor3)>=4.5)
    end
    local function DialogVisual(O)
        local P=O:GetPalette()
        local A=assert(O.Root:FindFirstChild("Actions"))
        local B,C,D=A.Action1,A.Action2,A.Action3
        assert(B.BackgroundColor3==P.Accent and B.Label.TextColor3==P.AccentText and B.Icon.ImageColor3==P.AccentText)
        assert(C.BackgroundColor3==P.Error and C.Label.TextColor3==Danger(P) and C.Icon.ImageColor3==Danger(P))
        assert(D.BackgroundColor3==P.Input and D.Label.TextColor3==P.Text and D.Icon.ImageColor3==P.Text)
        assert(Contrast(C.BackgroundColor3,C.Label.TextColor3)>=4.5)
    end
    -- Test-only custom themes: registration is isolated to this fresh Play session.
    local BrightError="__Stage1346BrightError"
    local DarkError="__Stage1346DarkError"
    local function CustomThemes()
        if not table.find(L:GetThemes(),BrightError) then L:RegisterTheme(BrightError,{Error=White},"Dark") end
        if not table.find(L:GetThemes(),DarkError) then L:RegisterTheme(DarkError,{Error=Black},"Light") end
    end

    Test("Danger foreground resolves white and black error fills",function()
        if InternalTheme then
            assert(InternalTheme._resolveDangerText({Error=White})==Black)
            assert(InternalTheme._resolveDangerText({Error=Black})==White)
        end
        CustomThemes()
        local P=Popup(BrightError)
        assert(P._view.Actions[2].Label.TextColor3==Black)
        P:SetTheme(DarkError); assert(P._view.Actions[2].Label.TextColor3==White)
    end)
    Test("All built-in danger foregrounds have at least 4.5 contrast",function()
        local O=Popup("Dark")
        for _,Name in ipairs(Names) do
            O:SetTheme(Name)
            for _,Accent in ipairs({White,Black,Cyan,Amber}) do
                O:SetAccent(Accent)
                local P=O:GetPalette()
                local F=O._view.Actions[2].Label.TextColor3
                assert(F==Danger(P) and Contrast(P.Error,F)>=4.5,Name)
                assert(O._view.Actions[2].Icon.ImageColor3==F)
                if InternalTheme then assert(InternalTheme._resolveDangerText(P)==F) end
            end
        end
    end)
    Test("Popup styles correct on initial mount",function()
        PopupVisual(Popup("Dark"))
    end)
    Test("Popup danger is independent of global white and black",function()
        local P=Popup("Dark"); local F=Danger(P:GetPalette())
        for _,A in ipairs({White,Black,Cyan,Amber}) do
            L:SetAccent(A); PopupVisual(P)
            assert(P._view.Actions[2].Label.TextColor3==F)
        end
    end)
    Test("Popup local override and reset preserve semantic action styling",function()
        local P=Popup("Light",{Accent=White})
        L:SetAccent(Black); PopupVisual(P); Match(P,"Light",White,Black)
        P:SetAccent(nil); PopupVisual(P); Match(P,"Light",nil,Black)
        L:ResetAccent(); PopupVisual(P); Match(P,"Light")
    end)
    Test("Popup theme switch recomputes danger contrast from actual error token",function()
        CustomThemes()
        local P=Popup(BrightError,{Accent=Black}); PopupVisual(P)
        assert(P._view.Actions[2].Label.TextColor3==Black)
        P:SetTheme(DarkError); PopupVisual(P); assert(P._view.Actions[2].Label.TextColor3==White)
    end)
    Test("Disabled popup danger retains existing muted style",function()
        local P=Popup("Dark",{Buttons={{Name="Disabled",Style="Danger",Icon="trash-2",Disabled=true}}})
        L:SetAccent(White)
        local A=P._view.Actions[1]; local C=P:GetPalette()
        assert(A.Button.BackgroundColor3==C.Surface and A.Label.TextColor3==C.Muted and A.Icon.ImageColor3==C.Muted)
    end)
    Test("Dialog styles correct on initial mount",function()
        DialogVisual(Dialog(Window("Dark")))
    end)
    Test("Live dialog danger remains independent of library accent",function()
        local W=Window("Dark"); local D=Dialog(W); local F=Danger(D:GetPalette())
        for _,A in ipairs({White,Black,Cyan}) do
            L:SetAccent(A); DialogVisual(D)
            assert(D.Root.Actions.Action2.Label.TextColor3==F and W:GetActiveDialog()==D)
        end
    end)
    Test("Dialog honors window-local accent and reset",function()
        local W=Window("Light",{Accent=White}); local D=Dialog(W)
        L:SetAccent(Black); Match(D,"Light",White,Black); DialogVisual(D)
        W:ResetAccent(); Match(D,"Light",nil,Black); DialogVisual(D)
    end)
    Test("Confirmation danger action uses error foreground",function()
        local W=Window("Light"); local D=W:Dialog({Title="Danger confirm",Style="Confirm",ConfirmStyle="Danger"})
        L:SetAccent(White)
        local A=D.Root.Actions.Action2; local P=D:GetPalette()
        assert(A.BackgroundColor3==P.Error and A.Label.TextColor3==Danger(P))
        L:SetAccent(Black); assert(A.Label.TextColor3==Danger(D:GetPalette()))
    end)
    Test("Active custom dialog updates danger foreground when base theme changes",function()
        CustomThemes()
        local W=Window(BrightError); local D=Dialog(W)
        L:SetAccent(White); DialogVisual(D); assert(D.Root.Actions.Action2.Label.TextColor3==Black)
        W:SetTheme(DarkError); DialogVisual(D); assert(D.Root.Actions.Action2.Label.TextColor3==White)
    end)
    Test("Dialog disabled action retains transparency and inactive state",function()
        local W=Window("Dark")
        local D=Dialog(W,{Buttons={{Name="Disabled",Style="Danger",Icon="trash-2",Disabled=true}}})
        L:SetAccent(White)
        local A=D.Root.Actions.Action1
        assert(not A.Active and A.BackgroundTransparency==.5 and A.Label.TextTransparency==.5 and A.Icon.ImageTransparency==.5)
        assert(A.Label.TextColor3==Danger(D:GetPalette()))
    end)
    Test("Resolution never mutates authored non-accent tokens",function()
        local W=Window("Dark")
        for _,Name in ipairs(Names) do
            W:SetTheme(Name)
            local P=L:GetTheme(Name)
            for _,A in ipairs({White,Black,Cyan,Amber}) do
                L:SetAccent(A)
                local R=W:GetPalette()
                Match(W,Name,nil,A)
                for K,V in pairs(P) do if K~="Accent" and K~="AccentText" then assert(R[K]==V,Name..":"..K) end end
            end
            for K,V in pairs(P) do assert(L:GetTheme(Name)[K]==V) end
        end
    end)
    Test("Info follows accent; success warning error retain semantic color",function()
        local I,S,W,E=Notify("Info"),Notify("Success"),Notify("Warning"),Notify("Error")
        local Base=L:GetTheme("Dark")
        L:SetAccent(White)
        assert(I:GetColor()==White and S:GetColor()==Base.Success and W:GetColor()==Base.Warning and E:GetColor()==Base.Error)
        L:SetAccent(Black)
        assert(I:GetColor()==Black and S:GetColor()==Base.Success and W:GetColor()==Base.Warning and E:GetColor()==Base.Error)
        assert(Notify("Success"):GetColor()==Base.Success)
    end)
    Test("Notification overrides and semantic tokens remain independent",function()
        L:ConfigureNotifications({Theme="Light",Accent=Amber})
        local I,E=Notify("Info"),Notify("Error")
        L:SetAccent(Cyan); assert(I:GetColor()==Amber and E:GetColor()==L:GetTheme("Light").Error)
        L:ResetAccent(); assert(I:GetColor()==Amber)
        L:SetAccent(Black); L:ResetNotificationConfiguration()
        assert(I:GetColor()==Black and E:GetColor()==L:GetTheme("Dark").Error)
    end)
    Test("Queued notification promotion uses latest resolved palette",function()
        L:SetMaxVisibleNotifications(1)
        local A,B=Notify("Info"),Notify("Success")
        assert(L:GetQueuedNotifications()[1]==B)
        L:SetAccent(White); L:SetAccent(Cyan)
        Match(B,"Dark",nil,Cyan)
        L:SetMaxVisibleNotifications(2)
        Wait(function() return table.find(L:GetVisibleNotifications(),B)~=nil end)
        Match(A,"Dark",nil,Cyan); Match(B,"Dark",nil,Cyan)
        assert(B:GetColor()==L:GetTheme("Dark").Success)
    end)
    Test("Rapid global edits settle visuals on newest value",function()
        local W=Window("Dark"); local P=Popup("Light"); local T=W:Tab({Name="Main"})
        local A=T:Toggle({Name="Flag",Default=true}); local B=T:Slider({Name="Level",Min=0,Max=100,Default=50})
        W:SelectTab(T)
        for I=1,24 do L:SetAccent(if I%2==0 then White else Black) end
        L:SetAccent(Cyan)
        local Palette=Expectations.Resolve(L,"Dark",nil,Cyan)
        Match(A,"Dark",nil,Cyan); Match(B,"Dark",nil,Cyan)
        local Track=A.Root:FindFirstChild("Track"); local Knob=Track and Track:FindFirstChild("Knob")
        local Center=B.Root:FindFirstChild("Center",true)
        assert(Track and Knob and Center)
        Wait(function() return Near(W._titleIcon.ImageColor3,Cyan) and Near(Track.BackgroundColor3,Cyan)
            and Near(Knob.BackgroundColor3,Palette.AccentText) and Near(Center.BackgroundColor3,Palette.AccentText) end)
        assert(A:GetValue() and B:GetValue()==50); Match(P,"Light",nil,Cyan); PopupVisual(P)
    end)
    Test("Rapid theme switches and local resets converge",function()
        local W=Window("Dark",{Accent=Amber}); local P=Popup("Light",{Accent=White})
        for _,N in ipairs(Names) do L:SetAccent(Cyan); L:SetTheme(N); L:SetAccent(Black); Match(W,N,Amber,Black); Match(P,N,White,Black) end
        W:ResetAccent(); P:SetAccent(nil)
        Match(W,Names[#Names],nil,Black); Match(P,Names[#Names],nil,Black)
    end)
    Test("Component instances and values survive repeated propagation",function()
        local W=Window("Dark"); local T=W:Tab({Name="Main"}); local S=T:Section({Name="Nested"})
        local A=T:Toggle({Name="Flag",Default=true}); local B=S:Input({Name="Input",Default="Saved"})
        local C=S:Dropdown({Name="Choice",Options={"A","B"},Default="B"}); local D=S:ColorPicker({Name="Color",Default=Amber})
        local E=S:ProgressBar({Name="Progress",Min=0,Max=100,Default=45,Animated=false})
        local F=S:Keybind({Name="Key",Default=Enum.KeyCode.F7})
        local Roots={A.Root,B.Root,C.Root,D.Root,E.Root,F.Root}
        local Components={A,B,C,D,E,F}
        for _,V in ipairs({White,Black,Cyan}) do L:SetAccent(V) end
        for I,O in ipairs(Components) do assert(O.Root==Roots[I]); Match(O,"Dark",nil,Cyan) end
        assert(A:GetValue() and B:GetValue()=="Saved" and C:GetValue()=="B" and D:GetValue()==Amber and E:GetValue()==45 and F:GetValue()==Enum.KeyCode.F7)
    end)
    Test("Loading screen retains most recent accent through completion",function()
        local W=Window("Dark",{Loading={AutoComplete=false,MinimumDuration=0,Animations=false}})
        local H=W:GetLoadingScreen()
        assert(H and not H:IsComplete())
        L:SetAccent(White); L:SetTheme("Light"); L:SetAccent(Black)
        assert(W._loading._progressFill.BackgroundColor3==Black and H:Complete())
        Wait(function() return H:IsComplete() and W:IsVisible() end)
        Match(W,"Light",nil,Black)
    end)
    Test("Home and mobile pill retain identity across rapid updates",function()
        local W=Window("Dark",{Home={Anonymous=true,Stats={"Time"}},FloatingToggle=true})
        local D=W._homeTab._dashboard; local F=W._floatingToggle
        for _,A in ipairs({White,Black,Cyan}) do L:SetAccent(A) end
        assert(W._homeTab._dashboard==D and W._floatingToggle==F)
        assert(D._welcome.Root.Accent.BackgroundColor3==Cyan and D:GetCard("Time").Root.Icon.ImageColor3==Cyan)
        assert(F._icon.ImageColor3==Cyan and F._stroke.Color==Cyan)
    end)
    Test("Hidden and minimized geometry states survive accent changes",function()
        local W=Window("Dark"); local X=Window("Light"); local P=Popup("Dark")
        W:Hide(); X:Minimize(); P:Hide()
        L:SetAccent(Cyan)
        assert(not W:IsVisible() and X.IsMinimized and not P:IsVisible())
        Match(W,"Dark",nil,Cyan); Match(X,"Light",nil,Cyan); Match(P,"Dark",nil,Cyan)
        W:Show(); X:Restore(); P:Show()
        assert(W:IsVisible() and not X.IsMinimized and P:IsVisible())
    end)
    Test("Identical global preference does not repaint again",function()
        local W=Window("Dark"); local Original=W._setInheritedAccent; local N=0
        W._setInheritedAccent=function(Self,A) N+=1; return Original(Self,A) end
        L:SetAccent(Cyan); L:SetAccent(Cyan)
        assert(N==1)
        L:ResetAccent(); L:ResetAccent(); assert(N==2)
    end)
    Test("Nested global setter during window paint converges even on first object",function()
        local W=Window("Dark"); local X=Window("Light"); local P=Popup("Dark"); local N=Notify()
        local Original=W._setInheritedAccent; local Fired=false
        W._setInheritedAccent=function(Self,A)
            if A==White and not Fired then Fired=true; L:SetAccent(Black) end
            return Original(Self,A)
        end
        L:SetAccent(White)
        assert(Fired and L:GetAccent()==Black)
        Match(W,"Dark",nil,Black); Match(X,"Light",nil,Black); Match(P,"Dark",nil,Black); Match(N,"Dark",nil,Black)
    end)
    Test("Nested global reset during popup repaint restores authored palette",function()
        local W=Window("Dark"); local P=Popup("Light"); local N=Notify()
        local Original=P._setInheritedAccent; local Fired=false
        P._setInheritedAccent=function(Self,A)
            if A==Cyan and not Fired then Fired=true; L:ResetAccent() end
            return Original(Self,A)
        end
        L:SetAccent(Cyan)
        assert(Fired and L:GetAccent()==L:GetTheme("Dark").Accent)
        Match(W,"Dark"); Match(P,"Light"); Match(N,"Dark"); PopupVisual(P)
    end)
    Test("Nested global setter during notification repaint converges",function()
        local N=Notify(); local Q=Notify(); local W=Window("Dark")
        local Original=N._applyTheme; local Fired=false
        N._applyTheme=function(Self,P)
            if P.Accent==White and not Fired then Fired=true; L:SetAccent(Cyan) end
            return Original(Self,P)
        end
        L:SetAccent(White)
        assert(Fired and L:GetAccent()==Cyan)
        Match(N,"Dark",nil,Cyan); Match(Q,"Dark",nil,Cyan); Match(W,"Dark",nil,Cyan)
    end)
    Test("Removing notification during repaint does not skip surviving entry",function()
        local A,B,C=Notify(),Notify(),Notify()
        local Original=A._applyTheme; local Fired=false
        A._applyTheme=function(Self,P)
            if not Fired then Fired=true; Self:Destroy() end
            return Original(Self,P)
        end
        L:SetAccent(Cyan)
        assert(Fired and L:GetNotificationCount()==2)
        Match(B,"Dark",nil,Cyan); Match(C,"Dark",nil,Cyan)
    end)
    Test("Invalid global setter after rapid changes leaves every object intact",function()
        local W=Window("Dark"); local P=Popup("Light"); local N=Notify()
        L:SetAccent(Black); L:SetAccent(Cyan)
        for _,V in ipairs({false,"invalid",1,{}}) do assert(not pcall(L.SetAccent,L,V)) end
        assert(not pcall(L.SetAccent,L,nil))
        for _,V in ipairs({math.huge,-math.huge,0/0}) do
            local Ok,C=pcall(Color3.new,V,0,0)
            if Ok and (C.R~=C.R or math.abs(C.R)==math.huge) then assert(not pcall(L.SetAccent,L,C)) end
        end
        assert(L:GetAccent()==Cyan); Match(W,"Dark",nil,Cyan); Match(P,"Light",nil,Cyan); Match(N,"Dark",nil,Cyan)
    end)
    Test("Cleanup rejects changing preference; recreation retains valid global",function()
        L:SetAccent(Cyan)
        local Rejected=false
        Popup("Dark",{OnClose=function()
            Rejected=not pcall(L.SetAccent,L,White) and not pcall(L.ResetAccent,L)
        end})
        Window("Dark"); Notify()
        L:DestroyAll()
        assert(Rejected and L:GetAccent()==Cyan and L:GetWindowCount()==0 and L:GetPopupCount()==0 and L:GetNotificationCount()==0)
        Match(Window("Light"),"Light",nil,Cyan); Match(Popup("Dark"),"Dark",nil,Cyan); Match(Notify(),"Dark",nil,Cyan)
    end)
end
