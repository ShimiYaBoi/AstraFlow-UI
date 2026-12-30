-- Stage 13.7 | Permanent HomeLoadingMobileThemeIntegration regression.
return function(Context)
    local L=Context.Library
    local RGB,V,U=Color3.fromRGB,Vector2.new,UDim2.fromOffset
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
        local Deadline=os.clock()+6
        repeat if F() then return end; task.wait() until os.clock()>=Deadline
        error(Message or "Layout or lifecycle timed out",2)
    end
    local function Near(A,B)
        return math.abs(A.R-B.R)<.001 and math.abs(A.G-B.G)<.001 and math.abs(A.B-B.B)<.001
    end
    local function New(Extra)
        local C={Title="Theme integration",Icon="palette",Theme="Dark",Home=false,Loading=false,FloatingToggle=false,
            Responsive=true,Size=V(720,440),MinSize=V(200,150)}
        for K,X in pairs(Extra or {}) do C[K]=X end
        return L:Window(C)
    end
    local function CustomChild(F)
        local C=Instance.new("Frame"); C.Name="CustomContent"; C.Size=U(180,40); C.BackgroundColor3=Amber; C.Parent=F
    end
    local function Pages(Build)
        return {
            {Name="Changelog",Icon="scroll-text",Entries={{Title="v1.2",Tag="Latest",Date="Aug 31",List={"Added Home","Updated themes"}},
                {Title="v1.1",Date="Aug 30",Text="Plain release notes"}}},
            {Name="Info",Icon="info",Content="Information text"},
            {Name="Custom",Icon="wrench",Build=Build or CustomChild},
        }
    end
    local function Home(C,Extra)
        local Config={Anonymous=true,ShowAvatar=true,Stats={},Welcome="Hello, ",Greeting="Good to see you.",Desc="Session"}
        for K,X in pairs(C or {}) do Config[K]=X end
        local E={Home=Config}
        for K,X in pairs(Extra or {}) do E[K]=X end
        local W=New(E); local H=W._homeTab
        return W,H,H._dashboard,H._dashboard._welcome
    end
    local function Banner(D,B,P)
        assert(D.Root.Heading.TextColor3==P.Text)
        assert(B.Root.BackgroundColor3==P.Surface:Lerp(P.Accent,.09) and B._stroke.Color==P.Border:Lerp(P.Accent,.2))
        assert(B.Root.Welcome.TextColor3==P.Text and B.Root.Greeting.TextColor3==P.Muted and B.Root.Accent.BackgroundColor3==P.Accent)
        assert(B._avatar.BackgroundColor3==P.Input and B._avatarStroke.Color==P.Border:Lerp(P.Accent,.35))
        assert(B._placeholder.ImageColor3==P.Accent and B._headshot.ImageColor3==Color3.new(1,1,1))
    end
    local function Card(C,P)
        assert(C.Root.BackgroundColor3==P.Input and C._stroke.Color==P.Border and C.Root.Icon.ImageColor3==P.Accent)
        assert(C.Root.Title.TextColor3==P.Muted and C.Root.Detail.TextColor3==P.Muted)
        local Expected=if C:GetValue()==nil then P.Muted elseif C:GetTone()=="Default" then P.Text else P[C:GetTone()]
        assert(C.Root.Value.TextColor3==Expected)
    end
    local function FixedStat(H,D,Key,Value)
        H._providers:Remove(Key)
        local C=assert(D:GetCard(Key)); C:SetValue(Value)
        return C
    end
    local function PageNav(M,P)
        local Nav=M._navigation; local Index=M:GetActiveIndex()
        assert(Nav.Root.ScrollBarImageColor3==P.Accent)
        for I,E in ipairs(M:GetPages()) do
            local A=Nav._items[I]
            assert(A.Indicator.BackgroundColor3==P.Accent and A.Indicator.Visible==(I==Index))
            if I==Index then assert(A.Label.TextColor3==P.Text and A.Icon.ImageColor3==P.Accent
                and A.Root.BackgroundColor3==P.Hover:Lerp(P.Accent,.08)) end
            if I>1 then assert(E.Scroll.ScrollBarImageColor3==P.Accent) end
        end
    end
    local function Changelog(R,P)
        local A,B=R._cards[1],R._cards[2]
        for _,C in ipairs({A,B}) do assert(C.Root.BackgroundColor3==P.Input and C.Stroke.Color==P.Border and C.Title.TextColor3==P.Text and C.Date.TextColor3==P.Muted) end
        assert(A.Tag.TextColor3==P.Accent and A.Tag.BackgroundColor3==P.Input:Lerp(P.Accent,.13))
        for _,C in ipairs(A.Bullets) do assert(C.Dot.BackgroundColor3==P.Accent and C.Label.TextColor3==P.Text) end
        assert(B.Body.TextColor3==P.Text)
    end
    local function Information(R,P,Empty)
        assert(R.Root.BackgroundColor3==P.Input and R._stroke.Color==P.Border and R._body.TextColor3==(if Empty then P.Muted else P.Text))
    end
    local function Loading(Options,Extra)
        local C={Loading={AutoComplete=false,MinimumDuration=0,Animations=false,Logo="star"}}
        for K,X in pairs(Options or {}) do C.Loading[K]=X end
        for K,X in pairs(Extra or {}) do C[K]=X end
        local W=New(C); return W,assert(W._loading)
    end
    local function LoadingVisual(S,P)
        assert(S.Root.BackgroundColor3==P.Surface and S._stroke.Color==P.Accent:Lerp(P.Border,.7))
        assert(S._status.TextColor3==P.Text and S._title.TextColor3==P.Text and S._subtitle.TextColor3==P.Muted)
        assert(S._progressTrack.BackgroundColor3==P.Input and S._progressFill.BackgroundColor3==P.Accent and S._progressSegment.BackgroundColor3==P.Accent)
        assert(S._percentageLabel.TextColor3==P.Accent)
        if S._logo then
            assert(S._logoBadge.BackgroundColor3==P.Input and S._logoStroke.Color==P.Accent:Lerp(P.Border,.65))
            assert(S._logo.ImageColor3==(if S._logoIsLucide then P.Accent else Color3.new(1,1,1)))
        end
    end
    local function Finish(W,S)
        Wait(function() return S:IsComplete() and W:IsVisible() end,"Loading did not complete")
    end
    local function Pill(W,P)
        local F=assert(W._floatingToggle)
        assert(F.Root.BackgroundColor3==P.Surface and F._badge.BackgroundColor3==P.Surface:Lerp(P.Accent,.22))
        assert(F._stroke.Color==P.Accent and F._icon.ImageColor3==P.Accent and F._label.TextColor3==P.Text)
        return F
    end
    local function Fixture(W)
        local View=V(1200,900)
        W._viewport=function() return View end; W._lastViewport=View
        W.Root.Position=U(100,100); W.Root.Size=U(720,440); W:_rememberNormal()
        Wait(function() return W.Root.AbsoluteSize.X==720 and not W._compact end)
        return function(X,Y) View=V(X,Y); W:_onViewportChanged(); task.wait() end
    end
    local function Compact(W,T,Expected)
        Wait(function() return W._compact==Expected and W._navigation._compact==Expected and T._compact==Expected end)
        local P=W:GetPalette()
        assert(W._navigation.Container.ScrollingDirection==(if Expected then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y))
        Wait(function() return Near(T._indicator.BackgroundColor3,P.Accent) and Near(T._icon.ImageColor3,P.Accent)
            and Near(T._label.TextColor3,P.Text) and Near(W._navigation.Container.ScrollBarImageColor3,P.Accent)
            and Near(W.Sidebar.BackgroundColor3,P.Surface) end,"Responsive navigation palette did not settle")
    end

    -- 01–17: Home dashboard, pages, privacy and responsive layout.

    Test("Home banner and heading follow all ten themes",function()
        local W,H,D,B=Home(); local R=B.Root
        for _,Name in ipairs(Names) do W:SetTheme(Name); Banner(D,B,W:GetPalette()); assert(B.Root==R and W:GetHomeTab()==H:GetTab()) end
    end)

    Test("Every configured stat card repaints without replacement",function()
        local W,H,D=Home({Stats={"FPS","Ping","Executor","Game","Region","Time","Players","Uptime"}})
        local Cards=D:GetCards(); assert(#Cards==8)
        for _,Name in ipairs(Names) do W:SetTheme(Name); for I,C in ipairs(Cards) do assert(D:GetCards()[I]==C); Card(C,W:GetPalette()) end end
    end)

    Test("Semantic stat tones follow theme independently of accent",function()
        local W,H,D=Home({Stats={"FPS"}}); local C=FixedStat(H,D,"FPS",60)
        for _,Name in ipairs({"Dark","Light","Nord","Obsidian Cyan"}) do
            W:SetTheme(Name); for _,Tone in ipairs({"Default","Success","Warning","Error"}) do C:SetTone(Tone); Card(C,W:GetPalette()) end
        end
    end)

    Test("Unavailable stat uses muted color in every palette",function()
        local W,H,D=Home({Stats={"Ping"}}); local C=FixedStat(H,D,"Ping",nil)
        C:SetTone("Error")
        for _,Name in ipairs(Names) do W:SetTheme(Name); Card(C,W:GetPalette()); assert(C:GetValue()==nil and C.Root.Value.Text=="Unavailable") end
    end)

    Test("Stat value, detail and tone survive theme changes",function()
        local W,H,D=Home({Stats={"FPS"}}); local C=FixedStat(H,D,"FPS",72)
        C:SetDetail("Stable detail"); C:SetTone("Success")
        for _,Name in ipairs(Names) do
            W:SetTheme(Name); Card(C,W:GetPalette())
            assert(D:GetCard("FPS")==C and C:GetValue()==72 and C:GetDetail()=="Stable detail" and C:GetTone()=="Success")
        end
    end)

    Test("Home follows local accent and reset to inherited accent",function()
        local W,H,D,B=Home({Stats={"Time"}},{Accent=Amber}); L:SetAccent(Cyan); L:SetTheme("Light")
        assert(W:GetPalette().Accent==Amber); Banner(D,B,W:GetPalette()); Card(D:GetCard("Time"),W:GetPalette())
        W:ResetAccent(); assert(W:GetPalette().Accent==Cyan); Banner(D,B,W:GetPalette()); Card(D:GetCard("Time"),W:GetPalette())
    end)

    Test("Anonymous avatar remains generic through theme cycle",function()
        local W,H,D,B=Home()
        B:_setAvatar("rbxassetid://12345")
        for _,Name in ipairs(Names) do
            W:SetTheme(Name); Banner(D,B,W:GetPalette())
            assert(B.Root.Welcome.Text=="Hello, Anonymous" and B._headshot.Image=="" and not B._headshot.Visible and B._placeholder.Visible)
            assert(H._providers:GetState("Identity")==nil)
        end
    end)

    Test("Normal headshot keeps original image and untinted colors",function()
        local W,H,D,B=Home({Anonymous=false})
        H._providers:Remove("Identity")
        local Image="rbxassetid://12345"; B:_setAvatar(Image); local Text=B.Root.Welcome.Text
        for _,Name in ipairs(Names) do W:SetTheme(Name); Banner(D,B,W:GetPalette()); assert(B._headshot.Image==Image and B._headshot.Visible and not B._placeholder.Visible and B.Root.Welcome.Text==Text) end
    end)

    Test("Avatar-disabled Home never reveals headshot on repaint",function()
        local W,H,D,B=Home({Anonymous=true,ShowAvatar=false})
        B:_setAvatar("rbxassetid://12345"); W:SetTheme("Light"); Banner(D,B,W:GetPalette())
        assert(not B._avatar.Visible and not B._headshot.Visible and B._headshot.Image=="" and H._providers:GetState("Identity")==nil)
    end)

    Test("Home page navigation indicators and scrolling follow theme",function()
        local W,H=Home({Pages=Pages()}); local M=H._pageManager
        for I=1,3 do
            M:Select(I)
            for _,Name in ipairs({"Dark","Light","Ocean"}) do W:SetTheme(Name); PageNav(M,W:GetPalette()); assert(M:GetActiveIndex()==I) end
        end
    end)

    Test("Changelog List and Text visual cards update without recreation",function()
        local W,H=Home({Pages=Pages()}); local M=H._pageManager; M:Select(2)
        local R=M:GetPage(2).Changelog; local A,B=R._cards[1],R._cards[2]
        for _,Name in ipairs(Names) do W:SetTheme(Name); Changelog(R,W:GetPalette()); assert(R._cards[1]==A and R._cards[2]==B and A.Bullets[1].Label.Text=="Added Home" and B.Body.Text=="Plain release notes") end
    end)

    Test("Empty changelog and information placeholder use muted color",function()
        local W,H=Home({Pages={{Name="Changelog",Entries={}},{Name="Info",Content=""}}})
        local M=H._pageManager; local R=M:GetPage(2).Changelog; local Info=M:GetPage(3).Information
        for _,Name in ipairs(Names) do W:SetTheme(Name); local P=W:GetPalette(); assert(R._empty.TextColor3==P.Muted); Information(Info,P,true) end
    end)

    Test("Information page retains body and card surface",function()
        local W,H=Home({Pages=Pages()}); local M=H._pageManager; local R=M:GetPage(3).Information; local B=R._body
        M:Select(3)
        for _,Name in ipairs(Names) do W:SetTheme(Name); Information(R,W:GetPalette()); assert(R._body==B and B.Text=="Information text") end
    end)

    Test("Custom page retains user colors and does not rebuild",function()
        local Calls=0; local W,H=Home({Pages=Pages(function(F) Calls+=1; CustomChild(F) end)})
        local M=H._pageManager; local E=M:GetPage(4); local R=E.Custom
        assert(R:GetState()=="Pending"); W:SetTheme("Light"); assert(R._status.TextColor3==W:GetPalette().Muted and Calls==0)
        M:Select(4); Wait(function() return R:GetState()=="Ready" end)
        local C=R.Host.CustomContent
        for _,Name in ipairs(Names) do W:SetTheme(Name); assert(R.Host.CustomContent==C and C.BackgroundColor3==Amber and Calls==1 and E.Scroll.ScrollBarImageColor3==W:GetPalette().Accent) end
    end)

    Test("Selected Home page and user scroll position survive theme switch",function()
        local W,H=Home({Pages={{Name="Info",Content=string.rep("Long information paragraph with wrapping.\n\n",60)}}})
        local M=H._pageManager; M:Select(2); local E=M:GetPage(2); local S=E.Scroll
        Wait(function() return S.AbsoluteCanvasSize.Y-S.AbsoluteWindowSize.Y>=80 end)
        S.CanvasPosition=V(0,80); Wait(function() return math.abs(S.CanvasPosition.Y-80)<2 end)
        local Pos=S.CanvasPosition; W:SetTheme("Light"); PageNav(M,W:GetPalette()); task.wait()
        assert(M:GetActiveIndex()==2 and E.Scroll==S and S.Visible and S.CanvasPosition==Pos)
    end)

    Test("Late enabled stat inherits current theme",function()
        local W,H,D=Home({Stats={"Time"}}); W:SetTheme("Ocean")
        assert(W:SetHomeStatVisible("Players",true)); local C=assert(D:GetCard("Players")); Card(C,W:GetPalette())
        assert(W:SetHomeStatVisible("Players",false) and D:GetCard("Players")==nil)
    end)

    Test("Compact Home repaint retains dashboard and cards on desktop recovery",function()
        local W,H,D,B=Home({Stats={"FPS","Ping"}}); Fixture(W); local C=D:GetCard("FPS"); local T=H:GetTab()
        W:SetSize(V(390,440)); Wait(function() return W._compact and D._compact and D._columns==1 end)
        W:SetTheme("Light"); Banner(D,B,W:GetPalette()); Card(C,W:GetPalette()); Compact(W,T,true)
        W:SetSize(V(720,440)); Wait(function() return not D._compact and D._columns==2 end)
        W:SetTheme("Obsidian Cyan"); Banner(D,B,W:GetPalette()); Card(C,W:GetPalette()); Compact(W,T,false); assert(D:GetCard("FPS")==C)
    end)

    -- 18–25: active loading visuals, progress state, and reveal.

    Test("Loading screen initial palette matches all built-ins",function()
        for _,Name in ipairs(Names) do local W,S=Loading(nil,{Theme=Name}); LoadingVisual(S,W:GetPalette()); W:Close() end
    end)

    Test("Live theme cycle preserves loading controller and Lucide logo",function()
        local W,S=Loading(); local R,Logo=S.Root,S._logo
        for _,Name in ipairs(Names) do W:SetTheme(Name); LoadingVisual(S,W:GetPalette()); assert(W._loading==S and S.Root==R and S._logo==Logo and not W:IsVisible() and not S:IsComplete()) end
    end)

    Test("Custom loading image is never tinted",function()
        local W,S=Loading({Logo="123456"}); local Image=S._logo.Image
        W:SetTheme("Light"); W:SetAccent(Amber); LoadingVisual(S,W:GetPalette())
        assert(S._logo.Image==Image and not S._logoIsLucide and S._logo.ImageColor3==Color3.new(1,1,1))
    end)

    Test("Loading without logo still follows current palette",function()
        local W,S=Loading({Logo=""}); assert(S._logo==nil)
        W:SetTheme("Light"); LoadingVisual(S,W:GetPalette()); assert(S._logoBadge==nil)
    end)

    Test("Loading message and progress are preserved during repaint",function()
        local W,S=Loading({Message="Preparing"})
        S:_setPercentage(48); S:_setMessage("Retained message")
        W:SetTheme("Light"); LoadingVisual(S,W:GetPalette())
        assert(S:_getPercentage()==48 and S:_getMessage()=="Retained message" and S._percentageLabel.Text=="48%" and not S:IsComplete())
        W:SetAccent(Cyan); LoadingVisual(S,W:GetPalette()); assert(S:_getPercentage()==48)
    end)

    Test("Completing loading screen adopts theme before reveal",function()
        local W,S=Loading({MinimumDuration=1.5}); assert(S:Complete())
        assert(S:_getState()=="Completing"); W:SetTheme("Ocean"); LoadingVisual(S,W:GetPalette())
        Finish(W,S); assert(W:GetTheme()=="Ocean")
    end)

    Test("Loading reveal creates pill and Home with latest palette",function()
        local W,S=Loading(nil,{FloatingToggle=true,Home={Anonymous=true,Stats={"Time"}}})
        local H=W._homeTab; local D=H._dashboard
        L:SetTheme("Obsidian Cyan"); L:SetAccent(Cyan); LoadingVisual(S,W:GetPalette())
        assert(W._floatingToggle==nil and S:Complete()); Finish(W,S)
        Banner(D,D._welcome,W:GetPalette()); Card(D:GetCard("Time"),W:GetPalette()); Pill(W,W:GetPalette())
    end)

    Test("Explicit loading false does not create an overlay during switching",function()
        local W=New({Loading=false,FloatingToggle=true}); local F=W._floatingToggle
        for _,Name in ipairs(Names) do W:SetTheme(Name); assert(W._loading==nil and W:IsVisible() and Pill(W,W:GetPalette())==F) end
    end)

    -- 26–30: floating pill and responsive navigation.

    Test("All built-ins repaint existing floating toggle controls",function()
        local W=New({FloatingToggle={Text="Restore",Icon="palette"}}); local F=W._floatingToggle
        for _,Name in ipairs(Names) do W:SetTheme(Name); assert(Pill(W,W:GetPalette())==F and F._label.Text=="Restore") end
    end)

    Test("Hidden window pill keeps position, state and latest color",function()
        local W=New({FloatingToggle=true}); local F=W._floatingToggle
        F._viewport=function() return V(1000,700) end; F:_refitViewport()
        W:SetFloatingTogglePosition(V(120,180)); local Pos=W:GetFloatingTogglePosition()
        assert(W:Hide()); W:SetTheme("Light"); W:SetAccent(Amber)
        assert(Pill(W,W:GetPalette())==F and not W:IsVisible() and F.Root.Visible and W:GetFloatingTogglePosition()==Pos)
        assert(W:Show() and W:GetFloatingTogglePosition()==Pos)
    end)

    Test("Independent pills retain local accent through global switch",function()
        local W=New({FloatingToggle=true,Accent=Amber}); local X=New({FloatingToggle=true,ToggleKey=Enum.KeyCode.F8})
        local A,B=W._floatingToggle,X._floatingToggle; L:SetAccent(Cyan); L:SetTheme("Nord")
        assert(W:GetPalette().Accent==Amber and X:GetPalette().Accent==Cyan)
        assert(Pill(W,W:GetPalette())==A and Pill(X,X:GetPalette())==B)
        W:ResetAccent(); assert(W:GetPalette().Accent==Cyan); Pill(W,W:GetPalette())
    end)

    Test("Compact navigation retains selected tab and values during cycle",function()
        local W=New(); Fixture(W); local T=W:Tab({Name="Controls",Icon="settings"}); W:Tab({Name="Other",Icon="palette"})
        local C=T:Toggle({Name="Flag",Default=true}); W:SelectTab(T); W:SetSize(V(450,440))
        for _,Name in ipairs(Names) do W:SetTheme(Name); Compact(W,T,true); assert(W:GetActiveTab()==T and C:GetValue()) end
    end)

    Test("Synthetic portrait and landscape recover current theme and Home page",function()
        local W,H,D,B=Home({Stats={"Time"},Pages=Pages()},{FloatingToggle=true}); local Resize=Fixture(W); local F=W._floatingToggle; local M=H._pageManager
        M:Select(2); local T=H:GetTab()
        Resize(390,844); W:SetTheme("Light"); Compact(W,T,true); Banner(D,B,W:GetPalette()); PageNav(M,W:GetPalette()); Pill(W,W:GetPalette())
        Resize(844,390); W:SetTheme("Obsidian Cyan"); Compact(W,T,false); Banner(D,B,W:GetPalette()); PageNav(M,W:GetPalette()); Pill(W,W:GetPalette())
        assert(M:GetActiveIndex()==2 and W:GetActiveTab()==T and W._floatingToggle==F)
    end)
end
