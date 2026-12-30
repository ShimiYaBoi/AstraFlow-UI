-- Stage 13.7 | Permanent OverlayThemeIntegration regression.
return function(Context)
    local L=Context.Library
    local RGB=Color3.fromRGB
    local Amber,Cyan=RGB(230,145,44),RGB(25,180,200)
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
        local Deadline=os.clock()+5
        repeat if F() then return end; task.wait() until os.clock()>=Deadline
        error(Message or "Overlay state timed out",2)
    end
    local function Match(O,P)
        for K,V in pairs(P) do assert(O:GetPalette()[K]==V,"Palette token mismatch: "..K) end
    end
    local function Window(Name,Extra)
        local C={Title="Overlay integration",Theme=Name or "Dark",Loading=false,Home=false,FloatingToggle=false}
        for K,V in pairs(Extra or {}) do C[K]=V end
        return L:Window(C)
    end
    local function Notify(Kind,Extra,Owner)
        local C={Title="Overlay notice",Description="Retained notice content",Type=Kind or "Info",Duration=0}
        for K,V in pairs(Extra or {}) do C[K]=V end
        return (Owner or L):Notify(C)
    end
    local function Buttons()
        return {{Name="Primary",Style="Primary",Icon="check",CloseOnClick=false},
            {Name="Secondary",Style="Secondary",Icon="x",CloseOnClick=false},
            {Name="Danger",Style="Danger",Icon="trash-2",CloseOnClick=false}}
    end
    local function Popup(Name,Extra)
        local C={Title="Popup",Description="Retained popup content",Icon="palette",Theme=Name,Animations=false,Buttons=Buttons()}
        for K,V in pairs(Extra or {}) do C[K]=V end
        return L:Popup(C)
    end
    local function Dialog(W,Style,Extra)
        local C={Title="Dialog",Description="Retained dialog content",Icon="palette",Style=Style}
        for K,V in pairs(Extra or {}) do C[K]=V end
        return W:Dialog(C)
    end
    local function Semantic(P,Kind)
        return if Kind=="Info" then P.Accent else P[Kind]
    end
    local function Lin(X) return if X<=.04045 then X/12.92 else ((X+.055)/1.055)^2.4 end
    local function Lum(C) return .2126*Lin(C.R)+.7152*Lin(C.G)+.0722*Lin(C.B) end
    local function Danger(P) return if 1.05/(Lum(P.Error)+.05)>=4.5 then Color3.new(1,1,1) else Color3.new() end
    local function NoticeVisual(N,P)
        Match(N,P)
        Wait(function() return N._visuals~=nil end,"Notification not mounted")
        local V=N._visuals; local C=Semantic(P,N:GetType())
        assert(N:GetColor()==C)
        assert(V.Card.BackgroundColor3==P.Surface and V.Stroke.Color==P.Border)
        assert(V.Title.TextColor3==P.Text and V.Description.TextColor3==P.Muted)
        assert(V.Icon.ImageColor3==C and V.IconBackground.BackgroundColor3==P.Surface:Lerp(C,.14))
        assert(V.ProgressTrack.BackgroundColor3==P.Input and V.ProgressFill.BackgroundColor3==C)
    end
    local function PopupVisual(O,P)
        Match(O,P)
        local V=assert(O._view)
        assert(V.Panel.BackgroundColor3==P.Background and V.Border.Color==P.Border and V.Header.BackgroundColor3==P.Header)
        assert(V.Title.TextColor3==P.Text and V.Description.TextColor3==P.Muted and V.Close.TextColor3==P.Muted)
        assert(V.Icon.ImageColor3==P.Accent and V.Body.ScrollBarImageColor3==P.Accent and V.Footer.ScrollBarImageColor3==P.Accent)
    end
    local function PopupActions(O,P)
        local A=O._view.Actions
        for I,Pair in ipairs({{P.Accent,P.AccentText},{P.Surface,P.Text},{P.Error,Danger(P)}}) do
            assert(A[I].Button.BackgroundColor3==Pair[1] and A[I].Label.TextColor3==Pair[2] and A[I].Icon.ImageColor3==Pair[2])
        end
    end
    local function DialogVisual(D,P,IconColor)
        Match(D,P)
        local R=assert(D.Root)
        assert(R.BackgroundColor3==P.Surface and R:FindFirstChildOfClass("UIStroke").Color==P.Border)
        assert(R.Header.Title.TextColor3==P.Text and R.Description.TextColor3==P.Muted)
        assert(R.Header.CloseButton.TextColor3==P.Muted and R.Header.Icon.ImageColor3==(IconColor or P.Accent))
    end
    local function Action(D,I,Fill,Text)
        local A=D.Root.Actions["Action"..I]
        assert(A.BackgroundColor3==Fill and A.Label.TextColor3==Text and A.Icon.ImageColor3==Text)
    end
    local function Marker(D,I,Selected,P,Multi)
        local R=D.Root.Content["Option"..I]; local Icon=R.SelectionIcon
        local Data=assert(L:GetIcon(if not Selected then "circle" elseif Multi then "circle-check" else "circle-dot"))
        assert(Icon.Image==Data.Image and Icon.ImageRectOffset==Data.ImageRectOffset and Icon.ImageRectSize==Data.ImageRectSize)
        assert(Icon.ImageColor3==(if Selected then P.Accent else P.Muted))
        assert(R.BackgroundColor3==(if Selected then P.Hover else P.Input))
        assert(R.Label.TextColor3==(if Selected then P.Accent else P.Text))
        assert(R:FindFirstChildOfClass("UIStroke").Color==(if Selected then P.Accent else P.Border))
    end

    -- 01–11: global notifications, real colors and lifecycle.

    Test("All built-in notification palettes render",function()
        for _,Name in ipairs(Names) do
            L:SetDefaultTheme(Name); local N=Notify("Info"); NoticeVisual(N,L:GetTheme(Name)); N:Destroy()
        end
    end)

    Test("Semantic colors repaint across all built-ins",function()
        local Objects={}
        for _,Kind in ipairs({"Info","Success","Warning","Error"}) do table.insert(Objects,Notify(Kind)) end
        for _,Name in ipairs(Names) do
            L:SetTheme(Name); local P=L:GetTheme(Name)
            for _,N in ipairs(Objects) do NoticeVisual(N,P) end
        end
    end)

    Test("Global theme updates mounted toast without replacing root",function()
        local N=Notify(); NoticeVisual(N,L:GetTheme("Dark")); local R=N.Root
        L:SetTheme("Obsidian Cyan"); NoticeVisual(N,L:GetTheme("Obsidian Cyan"))
        assert(N.Root==R and N:GetTitle()=="Overlay notice" and N:GetDescription()=="Retained notice content")
    end)

    Test("Window-local theme does not recolor global notifications",function()
        local W=Window("Dark"); local N=Notify("Info",nil,W)
        W:SetTheme("Light"); NoticeVisual(N,L:GetTheme("Dark"))
        W:SetAccent(Amber); NoticeVisual(N,L:GetTheme("Dark"))
    end)

    Test("Default theme change waits for active queue to drain",function()
        local N=Notify(); L:SetDefaultTheme("Light"); NoticeVisual(N,L:GetTheme("Dark"))
        N:Destroy(); local M=Notify(); NoticeVisual(M,L:GetTheme("Light"))
    end)

    Test("Queued notifications receive latest global palette without mounting",function()
        L:SetMaxVisibleNotifications(1); local A,B=Notify(),Notify("Success")
        assert(B:IsQueued() and B.Root==nil)
        L:SetTheme("Ocean"); Match(B,L:GetTheme("Ocean")); NoticeVisual(A,L:GetTheme("Ocean"))
        assert(B:IsQueued() and B.Root==nil)
    end)

    Test("Promotion uses current theme and semantic colors",function()
        L:SetMaxVisibleNotifications(1); local A,B=Notify(),Notify("Warning")
        L:SetTheme("Rose"); A:Destroy()
        Wait(function() return not B:IsQueued() and B._visuals~=nil end)
        NoticeVisual(B,L:GetTheme("Rose"))
    end)

    Test("Palette and capacity patch paint newly promoted toast",function()
        L:SetMaxVisibleNotifications(1); local A,B=Notify(),Notify("Error")
        L:ConfigureNotifications({Theme="AMOLED",MaxVisibleNotifications=2})
        Wait(function() return not B:IsQueued() and B._visuals~=nil end)
        NoticeVisual(A,L:GetTheme("AMOLED")); NoticeVisual(B,L:GetTheme("AMOLED"))
    end)

    Test("Notification theme and accent overrides survive broadcast and reset",function()
        L:ConfigureNotifications({Theme="Light",Accent=Amber})
        local A,B=Notify(),Notify("Success")
        local P=A:GetPalette()
        L:SetTheme("Nord"); L:SetAccent(Cyan)
        NoticeVisual(A,P); NoticeVisual(B,P); assert(A:GetColor()==Amber and B:GetColor()==L:GetTheme("Light").Success)
        L:ResetAccent(); L:ResetNotificationConfiguration(); NoticeVisual(A,L:GetTheme("Nord")); NoticeVisual(B,L:GetTheme("Nord"))
    end)

    Test("Theme changes do not restart a running toast timer",function()
        local N=Notify("Info",{Duration=20})
        Wait(function() return N:IsTimerRunning() and N:GetState()=="Visible" end)
        task.wait(.15); local Before=N:GetRemainingTime(); local R=N.Root
        L:SetTheme("Light"); NoticeVisual(N,L:GetTheme("Light")); local After=N:GetRemainingTime()
        assert(N.Root==R and N:GetDuration()==20 and N:IsTimerRunning() and After<=Before+.01 and After>0)
    end)

    Test("Window and library notifications use same active palette and queue",function()
        local W=Window("Rose"); local A=Notify("Info",nil,W); local B=Notify("Success")
        L:SetTheme("Forest"); local P=L:GetTheme("Forest")
        NoticeVisual(A,P); NoticeVisual(B,P)
        assert(L:GetNotificationCount()==2 and W:GetNotificationCount()==2)
    end)

    -- 12–20: popup view, state and overrides.

    Test("All built-in popup header and surface tokens render",function()
        for _,Name in ipairs(Names) do local O=Popup(Name); PopupVisual(O,L:GetTheme(Name)); O:Destroy() end
    end)

    Test("Live popup theme switching retains view",function()
        local O=Popup("Dark"); local V=O._view
        for _,Name in ipairs(Names) do assert(O:SetTheme(Name)); PopupVisual(O,L:GetTheme(Name)); assert(O._view==V) end
    end)

    Test("Popup action fills, icons and foregrounds follow all themes",function()
        local O=Popup("Dark")
        for _,Name in ipairs(Names) do O:SetTheme(Name); PopupActions(O,L:GetTheme(Name)) end
    end)

    Test("Popup local accent wins over global and survives theme broadcast",function()
        local O=Popup("Dark",{Accent=Amber}); L:SetAccent(Cyan); L:SetTheme("Light")
        local P=O:GetPalette(); assert(P.Accent==Amber and P.Background==L:GetTheme("Light").Background)
        PopupVisual(O,P); PopupActions(O,P)
        assert(O:SetAccent(nil)); P=O:GetPalette(); assert(P.Accent==Cyan); PopupVisual(O,P); PopupActions(O,P)
    end)

    Test("Popup-only theme leaves windows and notifications unchanged",function()
        local W=Window("Dark"); local N=Notify(); local O=Popup("Dark")
        assert(O:SetTheme("Obsidian Cyan")); PopupVisual(O,L:GetTheme("Obsidian Cyan"))
        assert(W:GetTheme()=="Dark"); NoticeVisual(N,L:GetTheme("Dark"))
    end)

    Test("Hidden popup repaint stays hidden and restores current palette",function()
        local O=Popup("Dark"); local V=O._view; assert(O:Hide())
        assert(O:SetTheme("Light")); PopupVisual(O,L:GetTheme("Light"))
        assert(not O:IsVisible() and not V.Gui.Enabled and O._view==V)
        assert(O:Show() and V.Gui.Enabled); PopupVisual(O,L:GetTheme("Light"))
    end)

    Test("Invalid popup theme is atomic",function()
        local O=Popup("Rose"); local P=O:GetPalette(); local V=O._view
        assert(not O:SetTheme("__missing_stage1363_theme")); assert(O:GetTheme()=="Rose" and O._view==V)
        PopupVisual(O,P); PopupActions(O,P)
    end)

    Test("Popup live geometry and content are preserved",function()
        local O=Popup("Dark"); task.wait(); task.wait(); local R=O._view.Panel; local Pos,Size=R.Position,R.Size
        L:SetTheme("Nord"); PopupVisual(O,L:GetTheme("Nord"))
        assert(O._view.Panel==R and R.Position==Pos and R.Size==Size)
        assert(O._view.Title.Text=="Popup" and O._view.Description.Text=="Retained popup content")
    end)

    Test("Disabled popup actions remain muted and disabled",function()
        local O=Popup("Dark",{Buttons={{Name="Disabled",Style="Danger",Icon="x",Disabled=true}}})
        L:SetTheme("Light"); local P=O:GetPalette(); local A=O._view.Actions[1]
        assert(A.Button.BackgroundColor3==P.Surface and A.Label.TextColor3==P.Muted and A.Icon.ImageColor3==P.Muted)
        assert(not O:_activateAction(1))
    end)

    -- 21–30: all dialog styles and modal coexistence.

    Test("Info dialog shell and action follow each built-in theme",function()
        local W=Window("Dark"); local D=Dialog(W,"Info"); local R=D.Root
        for _,Name in ipairs(Names) do
            W:SetTheme(Name); local P=L:GetTheme(Name); DialogVisual(D,P); Action(D,1,P.Accent,P.AccentText)
            assert(D.Root==R and W:GetActiveDialog()==D)
        end
    end)

    Test("Confirm dialog semantic action colors switch",function()
        local W=Window("Dark"); local D=Dialog(W,"Confirm",{ConfirmStyle="Danger"})
        for _,Name in ipairs({"Light","Obsidian Cyan","Rose"}) do
            W:SetTheme(Name); local P=L:GetTheme(Name); DialogVisual(D,P)
            Action(D,1,P.Input,P.Text); Action(D,2,P.Error,Danger(P))
        end
    end)

    Test("Input dialog preserves entered text and validation colors",function()
        local W=Window("Dark"); local Calls=0
        local D=Dialog(W,"Input",{Default="saved",Placeholder="Type",Validate=function(V) return #V>=3,"Too short" end,OnChanged=function() Calls+=1 end})
        assert(D:SetValue("x")); local Before=Calls
        for _,Name in ipairs({"Light","Ocean","Forest"}) do
            W:SetTheme(Name); local P=L:GetTheme(Name); local F=D.Root.Content.Input
            DialogVisual(D,P)
            assert(D:GetValue()=="x" and F.Text=="x" and F.BackgroundColor3==P.Input and F.TextColor3==P.Text and F.PlaceholderColor3==P.Muted)
            assert(F:FindFirstChildOfClass("UIStroke").Color==P.Error and D.Root.ValidationError.TextColor3==P.Error)
            assert(D.Root.ValidationError.Visible and not D.Root.Actions.Action2.Active and Calls==Before)
        end
    end)

    Test("Single option preserves selected row and Lucide icon",function()
        local W=Window("Dark"); local D=Dialog(W,"Options",{Options={"A","B","C"},Default="B"})
        for _,Name in ipairs(Names) do
            W:SetTheme(Name); local P=L:GetTheme(Name); DialogVisual(D,P)
            for I=1,3 do Marker(D,I,I==2,P,false) end
            assert(D:GetValue()=="B" and D.Root.Content.ScrollBarImageColor3==P.Muted)
        end
    end)

    Test("Multi option preserves selected rows and circle-check icons",function()
        local W=Window("Dark"); local D=Dialog(W,"Options",{Options={"A","B","C"},Multi=true,Default={"A","C"}})
        for _,Name in ipairs({"Light","Obsidian Cyan","Nord"}) do
            W:SetTheme(Name); local P=L:GetTheme(Name); DialogVisual(D,P)
            for I=1,3 do Marker(D,I,I~=2,P,true) end
            assert(table.concat(D:GetValue(),",")=="A,C")
        end
    end)

    Test("Custom dialog action fills and icons follow theme",function()
        local W=Window("Dark"); local D=Dialog(W,"Custom",{Buttons=Buttons()})
        for _,Name in ipairs({"Light","Rose","Ocean"}) do
            W:SetTheme(Name); local P=L:GetTheme(Name); DialogVisual(D,P)
            Action(D,1,P.Accent,P.AccentText); Action(D,2,P.Input,P.Text); Action(D,3,P.Error,Danger(P))
        end
    end)

    Test("Explicit dialog icon color survives runtime theme and accent changes",function()
        local W=Window("Dark"); local D=Dialog(W,"Info",{IconColor=Amber})
        L:SetTheme("Light"); W:SetAccent(Cyan); DialogVisual(D,W:GetPalette(),Amber)
        D:SetIconColor(nil); DialogVisual(D,W:GetPalette())
    end)

    Test("Dialog > popup > window priority survives global theme switch",function()
        local W=Window("Dark"); local O=Popup("Dark"); local D=Dialog(W,"Info")
        Wait(function() return D:IsVisible() end)
        L:SetTheme("Light")
        local Screen=D.Root.Parent.Parent
        assert(Screen.DisplayOrder>O:_getGui().DisplayOrder and O:_getGui().DisplayOrder>W.Gui.DisplayOrder)
        assert(not O:BringToFront() and not O:_activateAction(1))
        D:Destroy(); assert(O:BringToFront() and O:_activateAction(1))
    end)

    Test("Modal guard blocks cross-window input after theme switch and recovers",function()
        local W=Window("Dark"); local X=Window("Rose",{ToggleKey=Enum.KeyCode.F8})
        local T=X:Tab({Name="Controls"}); local C=T:Dropdown({Name="Choice",Options={"A","B"},Default="A"}); local I=T:Input({Name="Text"})
        local D=Dialog(W,"Info"); Wait(function() return D:IsVisible() end)
        L:SetTheme("Ocean"); assert(not C:Open() and not C:Toggle() and not I:Focus() and not C:IsOpen())
        D:Destroy(); assert(C:Open() and C:GetValue()=="A"); assert(C:Close())
    end)

    Test("Mixed overlay cleanup after rapid theme cycle leaves no stale GUI",function()
        local W=Window("Dark"); local O=Popup("Dark"); local D=Dialog(W,"Options",{Options={"A","B"},Default="B"}); local N=Notify()
        local PG=O:_getGui(); local DG=D.Root.Parent.Parent; local NG=N.Root:FindFirstAncestorWhichIsA("ScreenGui")
        for _,Name in ipairs(Names) do L:SetTheme(Name) end
        local P=L:GetTheme(Names[#Names]); NoticeVisual(N,P); PopupVisual(O,P); DialogVisual(D,P)
        L:DestroyAll()
        assert(W.IsClosed and O:IsDestroyed() and D:IsDestroyed() and N:IsDestroyed())
        assert(PG.Parent==nil and DG.Parent==nil and NG.Parent==nil)
    end)
end
