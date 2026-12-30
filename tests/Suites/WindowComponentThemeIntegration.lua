-- Stage 13.7 | Permanent WindowComponentThemeIntegration regression.
return function(Context)
    local L=Context.Library
    local RGB=Color3.fromRGB
    local Names={"Dark","Light","Midnight","AMOLED","Nord","Rose","Ocean","Forest","Obsidian","Obsidian Cyan"}
    local Custom=RGB(230,145,44)
    local SavedColor=RGB(25,120,230)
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
    local function Near(A,B)
        return math.abs(A.R-B.R)<.001 and math.abs(A.G-B.G)<.001 and math.abs(A.B-B.B)<.001
    end
    local function Wait(F,Label)
        local Deadline=os.clock()+5
        repeat if F() then return end; task.wait() until os.clock()>=Deadline
        error(Label or "Visual state timed out",2)
    end
    local function Match(O,P)
        local Actual=O:GetPalette()
        for K,V in pairs(P) do assert(Actual[K]==V,"Palette mismatch: "..K) end
    end
    local function New(Name,Extra)
        local C={Title="Window theme integration",Theme=Name or "Dark",Icon="palette",Loading=false,Home=false,FloatingToggle=false}
        for K,V in pairs(Extra or {}) do C[K]=V end
        return L:Window(C)
    end
    local function Owners(W)
        local T=W:Tab({Name="Controls",Icon="settings"})
        local S=T:Section({Name="Nested",Icon="layout-list"})
        return T,S
    end
    local function Shell(W,P)
        Match(W,P)
        Wait(function()
            return Near(W.Root.BackgroundColor3,P.Background) and Near(W.Sidebar.BackgroundColor3,P.Surface)
                and Near(W._titleBar.BackgroundColor3,P.Header) and Near(W._headerBottom.BackgroundColor3,P.Header)
                and Near(W._separator.BackgroundColor3,P.Border) and Near(W._title.TextColor3,P.Text)
                and Near(W._subtitle.TextColor3,P.Muted) and Near(W._titleIcon.ImageColor3,P.Accent)
                and Near(W._rootStroke.Color,P.Accent:Lerp(P.Border,.7))
        end,"Window shell did not settle")
    end
    local function SectionVisual(S,P)
        Match(S,P)
        Wait(function() return Near(S.Root.BackgroundColor3,P.Surface) and Near(S._title.TextColor3,P.Text)
            and Near(S._icon.ImageColor3,P.Accent) and Near(S._divider.BackgroundColor3,P.Border)
            and Near(S._stroke.Color,P.Border) end,"Section visual did not settle")
    end
    local function NavVisual(T,P)
        Wait(function() return Near(T._indicator.BackgroundColor3,P.Accent)
            and Near(T.Page.ScrollBarImageColor3,P.Accent) end,"Tab visual did not settle")
    end
    local Configs={
        Button={Icon="mouse-pointer-click"},
        Toggle={Icon="toggle-right",Default=true},
        Slider={Icon="sliders-horizontal",Min=0,Max=100,Default=65},
        Input={Icon="type",Default="Saved"},
        Dropdown={Icon="list",Options={"A","B","C"},Default="B"},
        Label={Icon="tag",Text="Label text"},
        Paragraph={Icon="align-left",Text="Paragraph text"},
        Divider={Text="Group"},
        Keybind={Icon="keyboard",Default=Enum.KeyCode.F7},
        ColorPicker={Icon="palette",Default=SavedColor},
        ProgressBar={Icon="activity",Min=0,Max=100,Default=45,Animated=false},
    }
    local Kinds={"Button","Toggle","Slider","Input","Dropdown","Label","Paragraph","Divider","Keybind","ColorPicker","ProgressBar"}
    local function Make(Owner,Kind,Extra)
        local C=table.clone(Configs[Kind]); C.Name=Kind
        for K,V in pairs(Extra or {}) do C[K]=V end
        local O=Owner["Create"..Kind](Owner,C)
        assert(O:GetType()==Kind)
        return O
    end
    local function Values(C)
        assert(C.Toggle:GetValue()==true and C.Slider:GetValue()==65 and C.Input:GetValue()=="Saved")
        assert(C.Dropdown:GetValue()=="B" and C.Keybind:GetValue()==Enum.KeyCode.F7)
        assert(C.ColorPicker:GetValue()==SavedColor and C.ProgressBar:GetValue()==45)
        assert(C.Label:GetText()=="Label text" and C.Paragraph:GetText()=="Paragraph text" and C.Divider:GetText()=="Group")
    end
    local function All(Owner,Callback)
        local C={}
        for _,Kind in ipairs(Kinds) do
            local Extra={}
            if Callback and table.find({"Button","Toggle","Slider","Input","Dropdown","Keybind","ColorPicker","ProgressBar"},Kind) then Extra.Callback=Callback end
            if Callback and Kind=="Keybind" then Extra.OnChanged=Callback end
            C[Kind]=Make(Owner,Kind,Extra)
        end
        return C
    end
    -- Each family asserts visible property colors, not only palette snapshots.
    local function Visual(O,Kind,P,Override)
        Match(O,P)
        local R=O.Root
        local function Check()
            if Kind=="Divider" then
                return Near(R.LeftLine.BackgroundColor3,Override or P.Border)
                    and Near(R.RightLine.BackgroundColor3,Override or P.Border)
                    and Near(R.TextLabel.TextColor3,Override or P.Muted)
            end
            if Kind=="ColorPicker" then
                return Near(R.BackgroundColor3,P.Input) and Near(R.Header.Icon.ImageColor3,P.Accent)
                    and Near(R.Header.Title.TextColor3,P.Text) and Near(R.Header.Arrow.ImageColor3,P.Muted)
                    and Near(R.Header.Preview.BackgroundColor3,O:GetValue()) and Near(R.Panel.Divider.BackgroundColor3,P.Border)
            end
            if Kind=="ProgressBar" then
                local C=Override or P.Accent
                return Near(R.BackgroundColor3,P.Input) and Near(R.Title.TextColor3,P.Text)
                    and Near(R.Track.BackgroundColor3,P.Surface) and Near(R.Track.Fill.BackgroundColor3,C)
                    and Near(R.Icon.ImageColor3,C) and Near(R.Display.TextColor3,C)
            end
            if Kind=="Label" then
                return Near(R.BackgroundColor3,P.Input) and Near(R.Title.TextColor3,P.Text)
                    and Near(R.Icon.ImageColor3,P.Accent) and Near(R.ValueLabel.TextColor3,Override or P.Accent)
            end
            if Kind=="Paragraph" then
                return Near(R.BackgroundColor3,P.Input) and Near(R.Header.Title.TextColor3,P.Text)
                    and Near(R.Header.Icon.ImageColor3,P.Accent) and Near(R.Body.TextColor3,Override or P.Muted)
            end
            -- Background may be hovered. Check its valid active colors and the semantic icon/title.
            if not (Near(R.BackgroundColor3,P.Input) or Near(R.BackgroundColor3,P.Hover)) then return false end
            if not Near(R.Icon.ImageColor3,P.Accent) or not Near(R.TextContainer.Title.TextColor3,P.Text) then return false end
            if Kind=="Toggle" then
                local On=O:GetValue()
                return Near(R.Track.BackgroundColor3,if On then P.Accent else P.Border)
                    and Near(R.Track.Knob.BackgroundColor3,if On then P.AccentText else P.Muted)
            elseif Kind=="Slider" then
                local T=R.Hitbox.Track
                return Near(T.BackgroundColor3,P.Border) and Near(T.Fill.BackgroundColor3,P.Accent)
                    and Near(T.Knob.BackgroundColor3,P.Accent) and Near(T.Knob.Center.BackgroundColor3,P.AccentText)
            elseif Kind=="Input" then
                return Near(R.Field.BackgroundColor3,P.Background) and Near(R.Field.TextBox.TextColor3,P.Text)
                    and Near(R.Field.TextBox.PlaceholderColor3,P.Muted)
            elseif Kind=="Dropdown" then
                return Near(R.Field.BackgroundColor3,P.Background) and Near(R.Panel.BackgroundColor3,P.Background)
                    and Near(R.Panel.SearchBox.BackgroundColor3,P.Input) and Near(R.Panel.SearchBox.PlaceholderColor3,P.Muted)
                    and Near(R.Panel.OptionsList.ScrollBarImageColor3,P.Accent)
            elseif Kind=="Keybind" then
                return Near(R.KeyDisplay.BackgroundColor3,P.Surface) and Near(R.KeyDisplay.TextColor3,P.Text)
            end
            return true
        end
        Wait(Check,Kind.." visual did not settle")
    end

    Test("All ten built-ins construct correct window shell",function()
        for _,Name in ipairs(Names) do local W=New(Name); Shell(W,L:GetTheme(Name)); W:Close() end
    end)

    Test("Live theme cycle recolors same window shell",function()
        local W=New(); local Root=W.Root
        for _,Name in ipairs(Names) do W:SetTheme(Name); Shell(W,L:GetTheme(Name)); assert(W.Root==Root and W:GetTheme()==Name) end
    end)

    Test("Selected and inactive tab visuals update without selection loss",function()
        local W=New(); local A=W:Tab({Name="A",Icon="settings"}); local B=W:Tab({Name="B",Icon="palette"})
        W:SelectTab(A); local Page=A.Page
        for _,Name in ipairs({"Light","Obsidian Cyan","Nord"}) do
            W:SetTheme(Name); local P=L:GetTheme(Name); NavVisual(A,P); NavVisual(B,P)
            Wait(function() return Near(A._icon.ImageColor3,P.Accent) and Near(A._label.TextColor3,P.Text)
                and A._indicator.BackgroundTransparency==0 and B._indicator.BackgroundTransparency==1 end)
            assert(W:GetActiveTab()==A and A.Page==Page)
        end
    end)

    Test("Empty placeholder colors and identity survive live switching",function()
        local W=New(); local A=W:Tab({Name="A"}); local B=W:Tab({Name="B"}); local State=A._emptyState
        for _,Name in ipairs(Names) do
            W:SetTheme(Name); local P=L:GetTheme(Name)
            for _,T in ipairs({A,B}) do assert(T._emptyIcon.ImageColor3==P.Muted and T._emptyText.TextColor3==P.Muted) end
            assert(A._emptyState==State and A._emptyState.Visible and not B._emptyState.Visible)
        end
    end)

    Test("Section header, icon, border and surface repaint",function()
        local W=New(); local _,S=Owners(W); local R=S.Root
        for _,Name in ipairs(Names) do W:SetTheme(Name); SectionVisual(S,L:GetTheme(Name)); assert(S.Root==R) end
    end)

    Test("Late direct components receive current palette",function()
        local W=New(); local T=Owners(W); W:SetTheme("Obsidian Cyan"); local P=W:GetPalette(); local C=All(T)
        for _,Kind in ipairs(Kinds) do Visual(C[Kind],Kind,P) end
        Values(C); assert(T:GetComponentCount()==11)
    end)

    Test("Late section and nested components receive current palette",function()
        local W=New(); local T=W:Tab({Name="Main"}); W:SetTheme("Light"); local S=T:Section({Name="Late",Icon="settings"})
        local P=W:GetPalette(); SectionVisual(S,P); local C=All(S)
        for _,Kind in ipairs(Kinds) do Visual(C[Kind],Kind,P) end
        Values(C); assert(S:GetComponentCount()==11)
    end)
    -- 08–18: each component in both direct and section ownership, before and after switch.
    for _,Kind in ipairs(Kinds) do
        Test(Kind.." rendered colors in direct and nested owners",function()
            local W=New(); local T,S=Owners(W); local A,B=Make(T,Kind),Make(S,Kind)
            local AR,BR=A.Root,B.Root
            for _,Name in ipairs({"Dark","Light","Obsidian Cyan","Rose"}) do
                W:SetTheme(Name); local P=W:GetPalette(); Visual(A,Kind,P); Visual(B,Kind,P)
                assert(A.Root==AR and B.Root==BR and T:GetComponent(Kind)==A and S:GetComponent(Kind)==B)
            end
        end)
    end
    local Overrides={"Label","Paragraph","Divider","ProgressBar"}

    Test("Explicit component colors survive every built-in theme",function()
        local W=New(); local T,S=Owners(W); local Objects={}
        for _,Kind in ipairs(Overrides) do Objects[Kind]={Make(T,Kind,{Color=Custom}),Make(S,Kind,{Color=Custom})} end
        for _,Name in ipairs(Names) do
            W:SetTheme(Name); local P=W:GetPalette()
            for _,Kind in ipairs(Overrides) do for _,O in ipairs(Objects[Kind]) do
                assert(O:GetColor()==Custom); Visual(O,Kind,P,Custom)
            end end
        end
    end)

    Test("Clearing overrides follows current and future palettes",function()
        local W=New(); local T=Owners(W); local Objects={}
        for _,Kind in ipairs(Overrides) do Objects[Kind]=Make(T,Kind,{Color=Custom}) end
        W:SetTheme("Light")
        for _,O in pairs(Objects) do O:SetColor(nil) end
        for _,Name in ipairs({"Light","Ocean"}) do
            W:SetTheme(Name); local P=W:GetPalette()
            for _,Kind in ipairs(Overrides) do Visual(Objects[Kind],Kind,P) end
        end
    end)

    Test("All control values and callbacks preserved",function()
        local W=New(); local T,S=Owners(W); local Calls=0
        local Callback=function() Calls+=1 end
        local A,B=All(T,Callback),All(S,Callback)
        local Before=Calls
        for _,Name in ipairs(Names) do
            W:SetTheme(Name); Values(A); Values(B)
            assert(Calls==Before,"Theme fired a value callback")
        end
    end)

    Test("Disabled components stay disabled with new muted colors",function()
        local W=New(); local T=Owners(W); local C=All(T)
        for _,O in pairs(C) do O:SetEnabled(false) end
        W:SetTheme("Light"); local P=W:GetPalette()
        for _,O in pairs(C) do assert(not O:IsEnabled()); Match(O,P) end
        Wait(function() return Near(C.Toggle.Root.Icon.ImageColor3,P.Muted)
            and Near(C.Slider.Root.Icon.ImageColor3,P.Muted) and Near(C.ColorPicker.Root.Header.Icon.ImageColor3,P.Muted)
            and Near(C.ProgressBar.Root.Track.Fill.BackgroundColor3,P.Muted) end)
        Values(C)
    end)

    Test("Hidden components and sections stay hidden and repaint",function()
        local W=New(); local T,S=Owners(W); local A=Make(T,"Toggle"); local B=Make(S,"ProgressBar")
        A:SetVisible(false); S:SetVisible(false); W:SetTheme("Ocean"); local P=W:GetPalette()
        assert(not A:IsVisible() and not S.Root.Visible); Visual(A,"Toggle",P); Visual(B,"ProgressBar",P)
        A:SetVisible(true); S:SetVisible(true); assert(A:IsVisible() and S.Root.Visible)
    end)

    Test("Tab selection and page scroll position retained",function()
        local W=New(); local A=W:Tab({Name="Long"}); local B=W:Tab({Name="Other"})
        for I=1,30 do A:Button({Name="Row "..I}) end
        W:SelectTab(A)
        Wait(function() return A.Page.AbsoluteCanvasSize.Y>A.Page.AbsoluteWindowSize.Y+100 end,"No scrollable content")
        A.Page.CanvasPosition=Vector2.new(0,80); task.wait(); local Position=A.Page.CanvasPosition
        assert(Position.Y>0)
        W:SetTheme("Light"); NavVisual(A,W:GetPalette()); assert(W:GetActiveTab()==A and A.Page.CanvasPosition==Position)
        W:SelectTab(B); assert(W:GetActiveTab()==B)
    end)

    Test("Rapid theme changes settle on latest colors",function()
        local W=New(); local T,S=Owners(W); local A=Make(T,"Toggle"); local B=Make(S,"Slider")
        for I=1,30 do W:SetTheme(Names[(I-1)%#Names+1]) end
        W:SetTheme("Obsidian Cyan"); local P=W:GetPalette()
        Shell(W,P); SectionVisual(S,P); Visual(A,"Toggle",P); Visual(B,"Slider",P)
    end)

    Test("Hidden window receives new palette without showing",function()
        local W=New(); local T,S=Owners(W); local C=Make(S,"Toggle"); assert(W:Hide())
        W:SetTheme("Light"); local P=W:GetPalette(); Shell(W,P); Visual(C,"Toggle",P)
        assert(not W:IsVisible()); assert(W:Show()); assert(W:GetActiveTab()==T and C:GetValue())
    end)

    Test("Local accent survives theme switch and reset restores global",function()
        local W=New(); local T=Owners(W); local C=Make(T,"Toggle")
        L:SetAccent(RGB(20,180,200)); W:SetAccent(Custom); W:SetTheme("Light")
        assert(W:GetPalette().Accent==Custom); Visual(C,"Toggle",W:GetPalette())
        W:ResetAccent(); assert(W:GetPalette().Accent==L:GetAccent()); Visual(C,"Toggle",W:GetPalette())
    end)

    Test("Global theme still paints two independent windows",function()
        local W=New("Dark",{Accent=Custom}); local X=New("Rose",{ToggleKey=Enum.KeyCode.F8})
        local T=Owners(W); local U=Owners(X); local A=Make(T,"Toggle"); local B=Make(U,"Toggle")
        L:SetTheme("Nord"); assert(W:GetTheme()=="Nord" and X:GetTheme()=="Nord")
        assert(W:GetPalette().Accent==Custom and X:GetPalette().Accent==L:GetTheme("Nord").Accent)
        Visual(A,"Toggle",W:GetPalette()); Visual(B,"Toggle",X:GetPalette())
    end)

    Test("Custom theme uses registered tokens for live visuals",function()
        local Name="__Stage1362WindowIntegration"
        if not table.find(L:GetThemes(),Name) then
            L:RegisterTheme(Name,{Background=RGB(12,28,40),Accent=RGB(37,150,180)},"Dark")
        end
        local W=New(); local T,S=Owners(W); local C=Make(S,"Slider")
        W:SetTheme(Name); local P=L:GetTheme(Name)
        Shell(W,P); SectionVisual(S,P); Visual(C,"Slider",P)
        assert(W:GetTheme()==Name and C:GetValue()==65)
    end)

    Test("Removal and recreation use latest theme without stale objects",function()
        local W=New(); local T,S=Owners(W); local A=Make(T,"Button"); local B=Make(S,"Toggle")
        A:Destroy(); B:Destroy(); W:SetTheme("Forest"); local P=W:GetPalette()
        local C=Make(T,"Button"); local D=Make(S,"Toggle")
        assert(A:IsDestroyed() and B:IsDestroyed() and C~=A and D~=B)
        Visual(C,"Button",P); Visual(D,"Toggle",P)
    end)
end
