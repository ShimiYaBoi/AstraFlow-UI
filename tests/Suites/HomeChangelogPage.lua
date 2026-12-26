-- Stage 12.5.7 | Permanent Modular-only regression.
return function(Context)
    local Root=game:GetService("ReplicatedStorage"):WaitForChild("AstralFlow")
    local L=Context.Library
    local Policy=L:GetKeybindConflictPolicy()
    local function Wait(F,Message)
        local End=os.clock()+6
        repeat task.wait(); if F() then return end until os.clock()>=End
        error(Message or "Changelog layout timed out",2)
    end
    local function Clear()
        L:DestroyAll(); L:SetKeybindConflictPolicy("Allow"); task.wait()
        assert(L:GetWindowCount()==0 and L:GetKeybindCount()==0)
    end
    Context:Defer(function()
        local Ok,Err=xpcall(Clear,debug.traceback)
        L:SetKeybindConflictPolicy(Policy)
        if not Ok then error(Err,0) end
    end)
    local function Test(Name,Run)
        Context:Test(Name,function()
            local Ok,Err=xpcall(function() Clear(); Run() end,debug.traceback)
            local Clean,CleanupErr=xpcall(Clear,debug.traceback)
            if not Ok then error(Err,0) end
            if not Clean then error(CleanupErr,0) end
        end)
    end
    local function Entries()
        return {
            {Title="v1.2",Tag="Latest",Date="Aug 31",Changes={"Added the home tab","Improved navigation"}},
            {Title="v1.1",Date="Aug 30",Content="Plain text instead of bullets."},
            {Title="v1.0",Changes={"Initial release"}},
        }
    end
    local function New(Data,Extra,Pages)
        local Config={Title="Changelog test",Theme="Dark",FloatingToggle=false,Responsive=false,
            Size=Vector2.new(720,440),MinSize=Vector2.new(200,150),
            Home={Anonymous=true,Stats={},Pages=Pages or {{Name="Changelog",Icon="scroll-text",Entries=Data or Entries()}}}}
        for K,V in pairs(Extra or {}) do Config[K]=V end
        local W=L:CreateWindow(Config); local M=W._homeTab._pageManager
        local E=M and M:GetPage(2)
        return W,M,E and E.Changelog,E
    end
    local function Show(M,R)
        assert(M:Select(2))
        Wait(function() return R.Root.AbsoluteSize.X>0 and R.Root.AbsoluteSize.Y>0 and R._width==math.floor(R.Root.AbsoluteSize.X) end)
    end
    local function Long()
        return string.rep("A longer release note with readable wrapping and preserved words. ",12)
    end
    local function Gone(R)
        assert(R:IsDestroyed() and R.Root.Parent==nil and R._connection==nil and #R._cards==0)
    end
    local function Fits(C)
        local function LabelFits(T)
            if not T then return true end
            return T.TextBounds.Y<=T.AbsoluteSize.Y+1 and T.TextBounds.X<=T.AbsoluteSize.X+1
        end
        if not LabelFits(C.Title) or not LabelFits(C.Tag) or not LabelFits(C.Date) or not LabelFits(C.Body) then return false end
        for _,B in C.Bullets do if not LabelFits(B.Label) then return false end end
        return true
    end
    Test("01 | Changelog is mounted in its own existing page shell",function()
        local W,M,R,E=New()
        assert(R and E.Kind=="Changelog" and E.Placeholder==nil and R.Root.Parent==E.Content)
        assert(E.Content:FindFirstChild("PendingContent")==nil and W:GetTabCount()==1)
    end)
    Test("02 | Overview remains selected until Changelog is requested",function()
        local W,M,R,E=New()
        assert(M:GetActiveIndex()==1 and W:GetHomeTab().Page.Visible and not E.Scroll.Visible)
        Show(M,R); assert(E.Scroll.Visible and not W:GetHomeTab().Page.Visible)
    end)
    Test("03 | Entries retain declaration order without sorting",function()
        local _,M,R=New({{Title="v1",Changes={}},{Title="v3",Changes={}},{Title="v2",Changes={}}})
        for I,Title in {"v1","v3","v2"} do
            assert(R._cards[I].Title.Text==Title and R._cards[I].Root.LayoutOrder==I)
        end
    end)
    Test("04 | Tag and date are both rendered",function()
        local _,M,R=New(); local C=R._cards[1]
        assert(C.Tag.Text=="Latest" and C.Date.Text=="Aug 31")
    end)
    Test("05 | Date alone and tag alone are supported",function()
        local _,M,R=New({{Title="Date",Date="Today",Content="Text"},{Title="Tag",Tag="Beta",Changes={"Change"}}})
        assert(R._cards[1].Date.Text=="Today" and R._cards[1].Tag==nil)
        assert(R._cards[2].Tag.Text=="Beta" and R._cards[2].Date==nil)
    end)
    Test("06 | Optional absent metadata creates no phantom labels",function()
        local _,M,R=New(); local C=R._cards[3]
        assert(C.Tag==nil and C.Date==nil and C.Root:FindFirstChild("Tag")==nil)
    end)
    Test("07 | Each change has one ordered text and bullet marker",function()
        local _,M,R=New(); local C=R._cards[1]
        assert(#C.Bullets==2 and C.Body==nil)
        for I,Value in {"Added the home tab","Improved navigation"} do
            local B=C.Bullets[I]
            assert(B.Label.Text==Value and B.Dot.Parent==B.Root and B.Root.Name=="Change"..I)
        end
        assert(C.Bullets[1].Root.Position.Y.Offset<C.Bullets[2].Root.Position.Y.Offset)
    end)
    Test("08 | Plain content renders as text without bullets",function()
        local _,M,R=New(); local C=R._cards[2]
        assert(C.Body.Text=="Plain text instead of bullets." and #C.Bullets==0 and C.Body.TextWrapped)
    end)
    Test("09 | Literal markup and newlines preserved without RichText",function()
        local _,M,R=New({{Title="<b>Version</b>",Tag="<i>Beta</i>",Date="A & B",Content="Line 1\n<b>Literal</b> & line 2"},
            {Title="Bullets",Changes={"<font>literal</font>\nNext line"}}})
        local C=R._cards[1]; local B=R._cards[2].Bullets[1].Label
        assert(C.Title.Text=="<b>Version</b>" and C.Body.Text=="Line 1\n<b>Literal</b> & line 2")
        assert(not C.Title.RichText and not C.Tag.RichText and not C.Date.RichText and not C.Body.RichText and not B.RichText)
        assert(B.Text=="<font>literal</font>\nNext line")
    end)
    Test("10 | Blank optional tag and date are omitted",function()
        local _,M,R=New({{Title="Blank",Tag="",Date="  ",Content="Text"}})
        assert(R._cards[1].Tag==nil and R._cards[1].Date==nil)
    end)
    Test("11 | Empty content and empty changes remain valid title-only cards",function()
        local _,M,R=New({{Title="A",Changes={}},{Title="B",Content=""}})
        assert(#R._cards==2 and #R._cards[1].Bullets==0 and R._cards[2].Body==nil and R._empty==nil)
    end)
    Test("12 | Empty entries render an explicit empty state",function()
        local W,M,R=New({}); Show(M,R)
        assert(#R._cards==0 and R._empty.Text=="No changelog entries yet." and R._empty.TextColor3==W:GetPalette().Muted)
    end)
    Test("13 | Duplicate entry titles do not overwrite entries",function()
        local _,M,R=New({{Title="Same",Content="One"},{Title="Same",Content="Two"}})
        assert(#R._cards==2 and R._cards[1].Body.Text=="One" and R._cards[2].Body.Text=="Two")
    end)
    Test("14 | Caller mutations and public snapshots cannot modify visuals",function()
        local Data=Entries(); local W,M,R=New(Data)
        Data[1].Title="Changed"; Data[1].Changes[1]="Changed"; Data[2].Content="Changed"
        local Copy=W:GetHomeConfig(); Copy.Pages[1].Entries[1].Tag="Changed"
        assert(R._cards[1].Title.Text=="v1.2" and R._cards[1].Tag.Text=="Latest")
        assert(R._cards[1].Bullets[1].Label.Text=="Added the home tab" and R._cards[2].Body.Text=="Plain text instead of bullets.")
    end)
    Test("15 | Mixed entry body modes fail before registering a window",function()
        local Count=L:GetWindowCount()
        assert(not pcall(function() New({{Title="Bad",Content="Text",Changes={"Change"}}}) end))
        assert(L:GetWindowCount()==Count)
    end)
    Test("16 | Long text and newlines fit desktop cards",function()
        local _,M,R=New({{Title=Long(),Tag="Latest",Date="Today",Changes={Long(),Long()}},{Title="Plain",Content=Long().."\n"..Long()}})
        Show(M,R); Wait(function() return Fits(R._cards[1]) and Fits(R._cards[2]) end)
        assert(R._cards[1].Root.Size.Y.Offset>150 and R._cards[2].Root.Size.Y.Offset>100)
    end)
    Test("17 | Cards have full width and nonoverlapping vertical layout",function()
        local _,M,R=New(); Show(M,R)
        Wait(function()
            local A,B=R._cards[1].Root,R._cards[2].Root
            return A.AbsoluteSize.X>0 and math.abs(A.AbsoluteSize.X-R.Root.AbsoluteSize.X)<2 and B.AbsolutePosition.Y>=A.AbsolutePosition.Y+A.AbsoluteSize.Y
        end)
    end)
    Test("18 | Long changelog produces a scrollable canvas",function()
        local Data={}; for I=1,18 do Data[I]={Title="Release "..I,Changes={Long()}} end
        local _,M,R,E=New(Data); Show(M,R)
        Wait(function() return E.Scroll.AbsoluteCanvasSize.Y-E.Scroll.AbsoluteWindowSize.Y>200 end)
        E.Scroll.CanvasPosition=Vector2.new(0,200)
        Wait(function() return math.abs(E.Scroll.CanvasPosition.Y-200)<2 end)
    end)
    Test("19 | Page switching preserves release instances and scroll position",function()
        local Data={}; for I=1,15 do Data[I]={Title="Release "..I,Content=Long()} end
        local _,M,R,E=New(Data); Show(M,R)
        Wait(function() return E.Scroll.AbsoluteCanvasSize.Y-E.Scroll.AbsoluteWindowSize.Y>200 end)
        E.Scroll.CanvasPosition=Vector2.new(0,200)
        Wait(function() return math.abs(E.Scroll.CanvasPosition.Y-200)<2 end)
        local First=R._cards[1].Root; M:Select(1); M:Select(2)
        Wait(function() return math.abs(E.Scroll.CanvasPosition.Y-200)<2 end)
        assert(R._cards[1].Root==First and E.Scroll.Visible)
    end)
    Test("20 | Main tab switching and hiding retain selected changelog",function()
        local W,M,R,E=New(); Show(M,R)
        W:SelectTab(W:CreateTab({Name="Other"})); assert(not E.Scroll.Visible)
        W:SelectHomeTab(); assert(E.Scroll.Visible and M:GetActiveIndex()==2)
        W:Hide(); W:Show(); assert(E.Scroll.Visible and M:GetActiveIndex()==2)
    end)
    Test("21 | Theme propagates to mounted and hidden cards",function()
        local W,M,R=New(); local C=R._cards[1]; W:SetTheme("Light"); local P=W:GetPalette()
        assert(C.Root.BackgroundColor3==P.Input and C.Stroke.Color==P.Border and C.Title.TextColor3==P.Text)
        assert(C.Tag.TextColor3==P.Accent and C.Date.TextColor3==P.Muted and C.Bullets[1].Label.TextColor3==P.Text)
        assert(R._cards[2].Body.TextColor3==P.Text)
    end)
    Test("22 | Accent refreshes badge and markers without recreation",function()
        local W,M,R=New(); Show(M,R); local C=R._cards[1]; local Tag=C.Tag
        W:SetAccent(Color3.fromRGB(30,160,200)); local P=W:GetPalette()
        assert(C.Tag==Tag and Tag.TextColor3==P.Accent and Tag.BackgroundColor3==P.Input:Lerp(P.Accent,0.13))
        assert(C.Bullets[1].Dot.BackgroundColor3==P.Accent)
    end)
    Test("23 | Empty-state text follows theme",function()
        local W,M,R=New({}); W:SetTheme("Light"); assert(R._empty.TextColor3==W:GetPalette().Muted)
    end)
    Test("24 | Responsive compact layout wraps content and retains cards",function()
        local W,M,R=New({{Title=Long(),Tag=Long(),Date=Long(),Changes={Long()}},{Title="Plain",Content=Long()}},{Responsive=true})
        local V=Vector2.new(1200,900); W._viewport=function() return V end; W._lastViewport=V
        W.Root.Position=UDim2.fromOffset(100,100); W.Root.Size=UDim2.fromOffset(720,440); W:_rememberNormal()
        Show(M,R); Wait(function() return W.Root.AbsoluteSize.X==720 and not W._compact and not R._compact end)
        local C=R._cards[1]; local Wide=R.Root.AbsoluteSize.X
        W:SetSize(Vector2.new(390,440))
        Wait(function() return W._compact and R._compact and R.Root.AbsoluteSize.X<Wide and R._width==math.floor(R.Root.AbsoluteSize.X) end)
        Wait(function() return Fits(C) and Fits(R._cards[2]) end)
        assert(C.Tag.Position.X.Offset+C.Tag.Size.X.Offset<=C.Date.Position.X.Offset)
        W:SetSize(Vector2.new(720,440)); Wait(function() return not W._compact and not R._compact and R.Root.AbsoluteSize.X>=Wide-2 end)
        assert(R._cards[1]==C)
    end)
    Test("25 | Multiple changelog pages use independent renderers",function()
        local _,M,A=New(nil,nil,{{Name="One",Entries={{Title="A",Content="First"}}},{Name="Two",Entries={{Title="B",Content="Second"}}}})
        local B=M:GetPage(3).Changelog
        assert(A~=B and A._cards[1].Body.Text=="First" and B._cards[1].Body.Text=="Second")
        M:Select(3); assert(not M:GetPage(2).Scroll.Visible and M:GetPage(3).Scroll.Visible)
    end)
    Test("26 | Other page renderers coexist and Build remains lazy",function()
        local Calls=0
        local _,M,R=New(nil,nil,{{Name="Changelog",Entries=Entries()},{Name="Info",Content="Text"},
            {Name="Custom",Build=function() Calls+=1 end}})
        assert(R and M:GetPage(3).Information._body.Text=="Text" and M:GetPage(4).Custom and M:GetPage(3).Changelog==nil)
        M:Select(3); task.wait(); assert(Calls==0)
        M:Select(4); Wait(function() return M:GetPage(4).Custom:GetState()=="Ready" end); assert(Calls==1)
    end)
    Test("27 | Windows own independent renderers and colors",function()
        local A,AM,AR=New(); local B,BM,BR=New()
        A:SetAccent(Color3.fromRGB(20,140,220)); assert(AR~=BR and AR._cards[1].Tag.TextColor3~=BR._cards[1].Tag.TextColor3)
        A:Close(); Gone(AR); assert(not BR:IsDestroyed())
        BM:Select(2); assert(BM:GetPage(2).Scroll.Visible)
    end)
    Test("28 | Removing Home disposes the renderer and connections",function()
        local W,M,R=New(); local C=R._connection
        assert(W:RemoveTab(W:GetHomeTab())); Gone(R); assert(not C.Connected)
    end)
    Test("29 | Direct manager destruction is idempotent",function()
        local W,M,R=New(); M:Select(2); M:Destroy(); M:Destroy()
        Gone(R); assert(W:GetHomeTab().Page.Visible)
        R:_applyTheme(W:GetPalette()); R:_setCompact(true); R:Destroy()
    end)
    Test("30 | DestroyAll and recreation leave no stale renderer",function()
        local _,M,A=New(); local _,N,B=New(); L:DestroyAll(); Gone(A); Gone(B)
        local _,P,C=New(); Show(P,C); assert(C~=A and C~=B and #C._cards==3)
    end)
end
