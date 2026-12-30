-- Stage 13.7 | Permanent CrossSystemThemeIntegration regression.
return function(Context)
    local L=Context.Library
    local K=Enum.KeyCode
    local V=Vector2.new
    local Amber,Cyan=Color3.fromRGB(230,145,44),Color3.fromRGB(25,180,200)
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
        L:SetDefaultTheme(OriginalDefault); L:SetKeybindConflictPolicy(OriginalPolicy)
        L:ResetNotificationConfiguration()
        L:ConfigureNotifications(OriginalNotifications)
        if not Clean then error(CleanupErr,0) end
    end)
    local function Test(Name,Run)
        Context:Test(Name,function()
            local Ok,Err=xpcall(function() Clear(); Run() end,debug.traceback)
            local Clean,CleanupErr=xpcall(Clear,debug.traceback)
            if not Ok then error(Err,0) end
            if not Clean then error(CleanupErr,0) end
        end)
    end
    local function Wait(F,Message)
        local Deadline=os.clock()+6
        repeat if F() then return end; task.wait() until os.clock()>=Deadline
        error(Message or "State timed out",2)
    end
    local function Window(Extra)
        local C={Title="Cross-system integration",Icon="palette",Theme="Dark",Loading=false,Home=false,
            FloatingToggle=false,ToggleKey="F5",Responsive=true,Size=V(720,440),MinSize=V(200,150)}
        for A,B in pairs(Extra or {}) do C[A]=B end
        return L:Window(C)
    end
    local function Popup(Extra)
        local C={Title="Popup",Theme="Dark",Icon="palette",Animations=false,
            Buttons={{Name="Action",Icon="check",Style="Primary",CloseOnClick=false}}}
        for A,B in pairs(Extra or {}) do C[A]=B end
        return L:Popup(C)
    end
    local function Notice(Kind,Owner)
        return (Owner or L):Notify({Title="Notice",Type=Kind or "Info",Duration=0})
    end
    local function Home()
        return {Anonymous=true,ShowAvatar=true,Stats={"Time"},Pages={
            {Name="Changelog",Entries={{Title="v1",List={"Theme integration"}}}},
            {Name="Info",Content="Session information"},
        }}
    end
    local function ManualLoading()
        return {AutoComplete=false,MinimumDuration=0,Animations=false,Logo="star"}
    end
    local function Controls(W)
        local T=W:Tab({Name="Controls",Icon="settings"})
        local S=T:Section({Name="Nested"})
        local B=T:Button({Name="Action",Desc="Initial description",Icon="check"})
        local A=T:Toggle({Name="Flag",Default=true,Icon="toggle-right"})
        local I=S:Input({Name="Text",Default="Saved",Icon="type"})
        local C=S:ColorPicker({Name="Color",Default=Amber,Icon="palette"})
        local D=S:Dropdown({Name="Choice",Options={"A","B"},Default="B",Icon="list"})
        local Q=S:Keybind({Name="Binding",Default=K.F8,Icon="keyboard"})
        W:SelectTab(T)
        return T,B,A,I,C,D,Q
    end
    local function Near(A,B)
        return math.abs(A.R-B.R)<.001 and math.abs(A.G-B.G)<.001 and math.abs(A.B-B.B)<.001
    end
    local function WindowVisual(W)
        local P=W:GetPalette()
        Wait(function() return Near(W.Root.BackgroundColor3,P.Background) and Near(W._titleIcon.ImageColor3,P.Accent)
            and Near(W.Sidebar.BackgroundColor3,P.Surface) end,"Window palette did not settle")
    end
    local function PopupVisual(O)
        local P=O:GetPalette(); local R=O._view
        assert(R.Panel.BackgroundColor3==P.Background and R.Icon.ImageColor3==P.Accent
            and R.Actions[1].Button.BackgroundColor3==P.Accent and R.Actions[1].Label.TextColor3==P.AccentText)
    end
    local function NoticeVisual(N)
        local P=N:GetPalette(); local C=if N:GetType()=="Info" then P.Accent else P[N:GetType()]
        Wait(function() return N._visuals~=nil end)
        local R=N._visuals
        assert(R.Card.BackgroundColor3==P.Surface and R.Icon.ImageColor3==C and N:GetColor()==C)
    end
    local function DialogVisual(D,W)
        local P=W:GetPalette(); assert(D:GetPalette().Accent==P.Accent)
        assert(D.Root.BackgroundColor3==P.Surface and D.Root.Header.Icon.ImageColor3==P.Accent)
    end
    local function HomeVisual(W)
        local H=W._homeTab; local B=H._dashboard._welcome; local P=W:GetPalette()
        assert(B.Root.Accent.BackgroundColor3==P.Accent and B._placeholder.ImageColor3==P.Accent)
        assert(B._headshot.Image=="" and not B._headshot.Visible)
        return H
    end
    local function PillVisual(W)
        local F=assert(W._floatingToggle); local P=W:GetPalette()
        assert(F.Root.BackgroundColor3==P.Surface and F._icon.ImageColor3==P.Accent and F.Root.ZIndex<W.Root.ZIndex)
        return F
    end
    local function ButtonVisual(B,W)
        local P=W:GetPalette()
        Wait(function() return Near(B.Root.Icon.ImageColor3,P.Accent) and Near(B.Root.TextContainer.Title.TextColor3,P.Text) end)
    end
    local function Dialog(W,Extra)
        local C={Title="Modal",Icon="palette",Style="Info"}
        for A,B in pairs(Extra or {}) do C[A]=B end
        return W:Dialog(C)
    end
    -- 01–08 | broadcast, override priority and real visuals

    Test("Global theme updates simultaneously mounted windows, popup, dialog and toast",function()
        local W=Window(); local X=Window({ToggleKey="F6"}); local O=Popup(); local D=Dialog(W); local N=Notice()
        L:SetTheme("Light")
        assert(W:GetTheme()=="Light" and X:GetTheme()=="Light" and O:GetTheme()=="Light")
        assert(N:GetPalette().Background==L:GetTheme("Light").Background)
        WindowVisual(W); WindowVisual(X); PopupVisual(O); DialogVisual(D,W); NoticeVisual(N)
    end)

    Test("Global accent paints every mounted system including Home and pill",function()
        local W=Window({Home=Home(),FloatingToggle=true}); local _,B=Controls(W)
        local O=Popup(); local N=Notice(); local D=Dialog(W)
        L:SetAccent(Cyan)
        assert(W:GetPalette().Accent==Cyan and O:GetPalette().Accent==Cyan and N:GetPalette().Accent==Cyan)
        WindowVisual(W); ButtonVisual(B,W); HomeVisual(W); PillVisual(W); PopupVisual(O); DialogVisual(D,W); NoticeVisual(N)
    end)

    Test("Window local accent isolates its descendants from popup and global notice",function()
        local W=Window({Accent=Amber,Home=Home(),FloatingToggle=true}); local _,B=Controls(W)
        local O=Popup(); local N=Notice("Info",W); local D=Dialog(W)
        L:SetAccent(Cyan); L:SetTheme("Light")
        assert(W:GetPalette().Accent==Amber and O:GetPalette().Accent==Cyan and N:GetPalette().Accent==Cyan)
        ButtonVisual(B,W); HomeVisual(W); PillVisual(W); DialogVisual(D,W); PopupVisual(O); NoticeVisual(N)
    end)

    Test("Popup local override stays independent from owner and global notice",function()
        local W=Window(); local O=Popup({Accent=Amber}); local N=Notice()
        L:SetAccent(Cyan); L:SetTheme("Ocean")
        assert(O:GetPalette().Accent==Amber and W:GetPalette().Accent==Cyan and N:GetPalette().Accent==Cyan)
        PopupVisual(O); WindowVisual(W); NoticeVisual(N)
    end)

    Test("Reset window and popup overrides reveals latest global accent",function()
        local W=Window({Accent=Amber}); local O=Popup({Accent=Amber}); local N=Notice()
        L:SetAccent(Cyan); L:SetTheme("Nord"); W:ResetAccent(); O:SetAccent(nil)
        assert(W:GetPalette().Accent==Cyan and O:GetPalette().Accent==Cyan and N:GetPalette().Accent==Cyan)
        WindowVisual(W); PopupVisual(O); NoticeVisual(N)
    end)

    Test("Notification-specific palette remains separate and resets without remount",function()
        L:ConfigureNotifications({Theme="Light",Accent=Amber})
        local W=Window(); local O=Popup(); local N=Notice()
        NoticeVisual(N); local R=N.Root
        L:SetTheme("Ocean"); L:SetAccent(Cyan)
        assert(N:GetPalette().Accent==Amber and W:GetPalette().Accent==Cyan and O:GetPalette().Accent==Cyan)
        NoticeVisual(N); L:ResetNotificationConfiguration()
        assert(N.Root==R and N:GetPalette().Accent==Cyan and N:GetPalette().Background==L:GetTheme("Ocean").Background)
        NoticeVisual(N)
    end)

    Test("Window-only theme changes stay local including active dialog",function()
        local W=Window({Home=Home(),FloatingToggle=true}); local X=Window({ToggleKey="F6"})
        local O=Popup(); local N=Notice(); local D=Dialog(W)
        W:SetTheme("Rose")
        assert(X:GetTheme()=="Dark" and O:GetTheme()=="Dark" and N:GetPalette().Background==L:GetTheme("Dark").Background)
        WindowVisual(W); HomeVisual(W); PillVisual(W); DialogVisual(D,W); PopupVisual(O); NoticeVisual(N)
    end)

    Test("Invalid local themes do not affect other mounted systems",function()
        local W=Window(); local O=Popup(); local D=Dialog(W); local N=Notice()
        assert(not pcall(function() W:SetTheme("__missing_theme") end) and not O:SetTheme("__missing_theme"))
        assert(W:GetTheme()=="Dark" and O:GetTheme()=="Dark")
        WindowVisual(W); PopupVisual(O); DialogVisual(D,W); NoticeVisual(N)
    end)
    -- 09–16 | state, metadata, visibility, input and priority

    Test("Rapid global switches preserve multiple component values and identities",function()
        local W=Window(); local T,B,A,I,C,D,Q=Controls(W); local Roots={B.Root,A.Root,I.Root,C.Root,D.Root,Q.Root}
        local O=Popup(); local N=Notice()
        for _,Name in ipairs({"Light","Nord","Rose","Obsidian","Obsidian Cyan"}) do L:SetTheme(Name) end
        assert(W:GetActiveTab()==T and A:GetValue() and I:GetValue()=="Saved" and C:GetValue()==Amber
            and D:GetValue()=="B" and Q:GetValue()==K.F8)
        for Index,X in ipairs({B,A,I,C,D,Q}) do assert(X.Root==Roots[Index]) end
        ButtonVisual(B,W); WindowVisual(W); PopupVisual(O); NoticeVisual(N)
    end)

    Test("Renamed Desc metadata survives global theme and accent updates",function()
        local W=Window(); local _,B,_,I=Controls(W)
        assert(B.Desc=="Initial description")
        B:SetDesc("Updated"); I:SetDesc("Nested description")
        L:SetTheme("Light"); L:SetAccent(Cyan)
        assert(B.Desc=="Updated" and I.Desc=="Nested description")
        local function HasText(R,Text)
            for _,X in ipairs(R:GetDescendants()) do
                if X:IsA("TextLabel") and X.Text==Text then return true end
            end
            return false
        end
        assert(HasText(B.Root,"Updated") and HasText(I.Root,"Nested description"))
        ButtonVisual(B,W)
    end)

    Test("Hidden window and popup repaint without becoming visible",function()
        local W=Window({FloatingToggle=true}); local O=Popup(); local N=Notice()
        assert(W:Hide() and O:Hide()); L:SetTheme("Light"); L:SetAccent(Cyan)
        assert(not W:IsVisible() and not O:IsVisible())
        WindowVisual(W); PopupVisual(O); PillVisual(W); NoticeVisual(N)
        assert(W:Show() and O:Show())
    end)

    Test("Modal priority remains above popup and window after global repaint",function()
        local W=Window(); local O=Popup(); local N=Notice(); local D=Dialog(W)
        L:SetTheme("Nord"); L:SetAccent(Cyan)
        assert(D.Root.Parent.Parent.DisplayOrder>O:_getGui().DisplayOrder and O:_getGui().DisplayOrder>W.Gui.DisplayOrder)
        assert(not O:BringToFront() and not O:_activateAction(1))
        D:Destroy(); assert(O:BringToFront() and O:_activateAction(1)); NoticeVisual(N)
    end)

    Test("Active loading and another visible window share global palette",function()
        local W=Window({Loading=ManualLoading(),Home=Home()}); local X=Window({ToggleKey="F6",FloatingToggle=true})
        local O=Popup(); local N=Notice(); local S=W._loading
        L:SetTheme("Light"); L:SetAccent(Cyan)
        assert(not W:IsVisible() and S._progressFill.BackgroundColor3==Cyan and S.Root.BackgroundColor3==W:GetPalette().Surface)
        WindowVisual(X); PillVisual(X); PopupVisual(O); NoticeVisual(N)
    end)

    Test("Loading reveal mounts newest Home and pill while overlays stay alive",function()
        local W=Window({Loading=ManualLoading(),Home=Home(),FloatingToggle=true}); local O=Popup(); local N=Notice()
        local S=W._loading; L:SetTheme("Obsidian Cyan"); L:SetAccent(Cyan)
        assert(W._floatingToggle==nil and S:Complete()); Wait(function() return S:IsComplete() and W:IsVisible() end)
        WindowVisual(W); HomeVisual(W); PillVisual(W); PopupVisual(O); NoticeVisual(N)
    end)

    Test("Hidden Home retains selected page and privacy while popup and toast repaint",function()
        local W=Window({Home=Home(),FloatingToggle=true}); local H=W._homeTab; local Pages=H._pageManager
        Pages:Select(2); local O=Popup(); local N=Notice(); assert(W:Hide())
        L:SetTheme("Rose"); HomeVisual(W); PillVisual(W); PopupVisual(O); NoticeVisual(N)
        assert(Pages:GetActiveIndex()==2 and not W:IsVisible()); assert(W:Show())
    end)

    Test("Responsive compact window keeps state alongside global overlays",function()
        local W=Window({Home=Home(),FloatingToggle=true})
        local View=V(1200,900); W._viewport=function() return View end; W._lastViewport=View
        W.Root.Position=UDim2.fromOffset(100,100); W.Root.Size=UDim2.fromOffset(720,440); W:_rememberNormal()
        Wait(function() return W.Root.AbsoluteSize.X==720 and not W._compact end)
        local T,B,A=Controls(W); local O=Popup(); local N=Notice()
        W:SetSize(V(450,440)); Wait(function() return W._compact and T._compact end)
        L:SetTheme("Light"); ButtonVisual(B,W); PillVisual(W); PopupVisual(O); NoticeVisual(N)
        assert(W:GetActiveTab()==T and A:GetValue())
        W:SetSize(V(720,440)); Wait(function() return not W._compact and not T._compact end)
        assert(W:GetActiveTab()==T and A:GetValue())
    end)

    Test("Hidden pill keeps geometry through global theme and local accent",function()
        local W=Window({FloatingToggle=true}); local F=W._floatingToggle; local O=Popup(); local N=Notice()
        F._viewport=function() return V(1000,700) end; F:_refitViewport()
        W:SetFloatingTogglePosition(V(120,180)); local Pos=W:GetFloatingTogglePosition()
        assert(W:Hide()); L:SetTheme("Nord"); W:SetAccent(Amber)
        assert(PillVisual(W)==F and W:GetFloatingTogglePosition()==Pos and F.Root.Visible)
        PopupVisual(O); NoticeVisual(N); assert(W:Show())
    end)

    Test("Loading with local accent remains isolated while other systems inherit",function()
        local W=Window({Loading=ManualLoading(),Home=Home(),FloatingToggle=true,Accent=Amber}); local O=Popup(); local N=Notice()
        L:SetAccent(Cyan); L:SetTheme("Light"); local S=W._loading
        assert(S._progressFill.BackgroundColor3==Amber and O:GetPalette().Accent==Cyan and N:GetPalette().Accent==Cyan)
        assert(S:Complete()); Wait(function() return S:IsComplete() and W:IsVisible() end)
        assert(W:GetPalette().Accent==Amber); HomeVisual(W); PillVisual(W); PopupVisual(O); NoticeVisual(N)
    end)
    -- 23–30 | queues, isolation, teardown and recovery

    Test("Queued notice promotes with newest theme while dialog remains active",function()
        L:SetMaxVisibleNotifications(1); local W=Window(); local D=Dialog(W); local A=Notice(); local B=Notice("Warning")
        assert(B:IsQueued()); L:SetTheme("Light"); A:Destroy()
        Wait(function() return not B:IsQueued() and B._visuals~=nil end)
        assert(B:GetPalette().Background==L:GetTheme("Light").Background)
        NoticeVisual(B); DialogVisual(D,W)
    end)

    Test("One notification queue serves multiple differently themed windows",function()
        L:SetMaxVisibleNotifications(1); local W=Window({Theme="Rose"}); local X=Window({Theme="Nord",ToggleKey="F6"})
        local A=Notice("Info",W); local B=Notice("Success",X)
        assert(B:IsQueued() and W:GetNotificationCount()==2 and X:GetNotificationCount()==2)
        W:SetTheme("Light"); assert(A:GetPalette().Background==L:GetTheme("Dark").Background)
        L:SetTheme("Ocean"); A:Destroy(); Wait(function() return not B:IsQueued() and B._visuals~=nil end)
        NoticeVisual(B); assert(B:GetPalette().Background==L:GetTheme("Ocean").Background)
    end)

    Test("Closing popup leaves window, Home and toast operational",function()
        local W=Window({Home=Home(),FloatingToggle=true}); local O=Popup(); local N=Notice()
        O:Destroy(); L:SetTheme("Light")
        assert(O:IsDestroyed() and L:GetPopupCount()==0 and W:IsVisible() and not N:IsDestroyed())
        HomeVisual(W); PillVisual(W); NoticeVisual(N)
    end)

    Test("Closing one window leaves other window and global overlays intact",function()
        local W=Window({Home=Home(),FloatingToggle=true}); local X=Window({ToggleKey="F6"})
        local O=Popup(); local N=Notice("Info",W); W:Close(); L:SetTheme("Light")
        assert(W.IsClosed and X:IsVisible() and O:IsVisible() and not N:IsDestroyed())
        assert(#L:GetKeybindsForKey(K.F5)==0 and #L:GetKeybindsForKey(K.F6)==1)
        WindowVisual(X); PopupVisual(O); NoticeVisual(N)
    end)

    Test("New objects inherit current defaults after global theme and accent change",function()
        L:SetTheme("Light"); L:SetAccent(Cyan)
        local W=L:Window({Title="Default",Icon="palette",Home=Home(),FloatingToggle=true,Loading=false,ToggleKey="F5"})
        local O=L:Popup({Title="Default",Icon="palette",Animations=false,Buttons={{Name="Action",Style="Primary",Icon="check",CloseOnClick=false}}}); local N=Notice()
        assert(W:GetTheme()=="Light" and O:GetTheme()=="Light" and W:GetPalette().Accent==Cyan and O:GetPalette().Accent==Cyan)
        WindowVisual(W); HomeVisual(W); PillVisual(W); PopupVisual(O); NoticeVisual(N)
    end)

    Test("DestroyAll removes active mixed-system roots, registries and loading",function()
        local W=Window({Home=Home(),FloatingToggle=true}); local X=Window({Loading=ManualLoading(),ToggleKey="F6"})
        local O=Popup(); local D=Dialog(W); local N=Notice(); NoticeVisual(N)
        local WG,XG,PG,DG,NG=W.Gui,X.Gui,O:_getGui(),D.Root.Parent.Parent,N.Root:FindFirstAncestorWhichIsA("ScreenGui")
        L:SetTheme("Light"); L:DestroyAll()
        assert(W.IsClosed and X.IsClosed and O:IsDestroyed() and D:IsDestroyed() and N:IsDestroyed())
        assert(WG.Parent==nil and XG.Parent==nil and PG.Parent==nil and DG.Parent==nil and NG.Parent==nil)
        assert(L:GetWindowCount()==0 and L:GetPopupCount()==0 and L:GetNotificationCount()==0 and L:GetKeybindCount()==0)
    end)
end
