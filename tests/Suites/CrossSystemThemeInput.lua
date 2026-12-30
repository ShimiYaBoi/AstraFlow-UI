-- Stage 13.7 | Permanent CrossSystemThemeInput regression.
return function(Context)
    local L=Context.Library
    local M=require(game:GetService("ReplicatedStorage"):WaitForChild("AstralFlow").Core.KeybindManager)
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

    Test("String key toggles window after global theme switch while popup stays visible",function()
        local W=Window({FloatingToggle=true}); local O=Popup(); L:SetTheme("Light")
        assert(W:GetToggleKey()==K.F5)
        assert(M._dispatchKeyboard(K.F5,false,false) and not W:IsVisible() and O:IsVisible())
        PillVisual(W)
        assert(M._dispatchKeyboard(K.F5,false,false) and W:IsVisible())
    end)

    Test("Modal guard blocks another window controls and string toggle across repaint",function()
        local W=Window(); local X=Window({ToggleKey="F6"}); local _,_,_,I,_,D=Controls(X)
        local Modal=Dialog(W); L:SetTheme("Light")
        assert(not D:Open() and not I:Focus() and not M._dispatchKeyboard(K.F6,false,false) and X:IsVisible())
        Modal:Destroy(); assert(D:Open()); D:Close()
        assert(M._dispatchKeyboard(K.F6,false,false) and not X:IsVisible())
    end)

    Test("Recording consumes key despite theme switches and preserves window visibility",function()
        local W=Window(); local _,_,_,_,_,_,Q=Controls(W); local O=Popup(); local N=Notice()
        assert(Q:StartRecording()); L:SetTheme("Ocean")
        assert(Q:IsRecording()); M._dispatchKeyboard(K.F5,false,false)
        assert(not Q:IsRecording() and Q:GetValue()==K.F5 and W:IsVisible())
        PopupVisual(O); NoticeVisual(N)
    end)

    Test("Modal cancels recording and releases guard after theme change",function()
        local W=Window(); local _,_,_,_,_,_,Q=Controls(W)
        assert(Q:StartRecording()); local D=Dialog(W); L:SetTheme("Light")
        assert(not Q:IsRecording() and not Q:StartRecording())
        D:Destroy(); assert(Q:StartRecording()); M._dispatchKeyboard(K.F9,false,false)
        assert(Q:GetValue()==K.F9 and not Q:IsRecording())
    end)
    -- 17–22 | Home, loading, mobile

    Test("Destroying dialog restores popup and owner interactions with latest palette",function()
        local W=Window(); local O=Popup(); local D=Dialog(W); local N=Notice()
        L:SetTheme("Obsidian Cyan"); D:Destroy()
        assert(O:_activateAction(1) and M._dispatchKeyboard(K.F5,false,false) and not W:IsVisible())
        PopupVisual(O); NoticeVisual(N)
    end)

    Test("Recreate mixed systems after destruction receives fresh live objects",function()
        local W=Window({Home=Home(),FloatingToggle=true}); local O=Popup(); local N=Notice(); NoticeVisual(N)
        local R,F,P,NR=W.Root,W._floatingToggle.Root,O._view.Panel,N.Root
        L:DestroyAll()
        local X=Window({Home=Home(),FloatingToggle=true}); local Y=Popup(); local Z=Notice(); L:SetTheme("Light")
        NoticeVisual(Z); assert(X.Root~=R and X._floatingToggle.Root~=F and Y._view.Panel~=P and Z.Root~=NR)
        WindowVisual(X); HomeVisual(X); PillVisual(X); PopupVisual(Y)
        assert(M._dispatchKeyboard(K.F5,false,false) and not X:IsVisible())
    end)
end
