-- Stage 12.5.7 | Permanent Modular-only regression.
return function(Context)
    local Root=game:GetService("ReplicatedStorage"):WaitForChild("AstralFlow")
    local L=Context.Library
    local Policy=L:GetKeybindConflictPolicy()
    local function Wait(F,Message)
        local End=os.clock()+6
        repeat task.wait(); if F() then return end until os.clock()>=End
        error(Message or "Information layout timed out",2)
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
    local function New(Value,Extra,Pages)
        local Config={Title="Information test",Theme="Dark",FloatingToggle=false,Responsive=false,
            Size=Vector2.new(720,440),MinSize=Vector2.new(200,150),
            Home={Anonymous=true,Stats={},Pages=Pages or {{Name="Info",Icon="info",Content=if Value==nil then "Sample information." else Value}}}}
        for K,V in pairs(Extra or {}) do Config[K]=V end
        local W=L:CreateWindow(Config); local M=W._homeTab._pageManager
        local E=M and M:GetPage(2)
        return W,M,E and E.Information,E
    end
    local function Show(M,R)
        assert(M:Select(2))
        Wait(function() return R.Root.AbsoluteSize.X>0 and R.Root.AbsoluteSize.Y>0 and R._width==math.floor(R.Root.AbsoluteSize.X) end)
    end
    local function Fits(R)
        local T=R._body
        return T.TextBounds.Y>0 and T.TextBounds.Y<=T.AbsoluteSize.Y+1 and T.TextBounds.X<=T.AbsoluteSize.X+1
    end
    local function Long()
        return string.rep("A longer information paragraph that should wrap naturally on narrow or wide displays. ",60)
    end
    local function Gone(R)
        assert(R:IsDestroyed() and R.Root.Parent==nil and R._connection==nil)
    end
    Test("01 | Information mounts in the existing page shell",function()
        local W,M,R,E=New()
        assert(R and E.Kind=="Information" and E.Placeholder==nil and E.Changelog==nil)
        assert(R.Root.Parent==E.Content and E.Content:FindFirstChild("PendingContent")==nil and W:GetTabCount()==1)
    end)
    Test("02 | Overview is selected by default",function()
        local W,M,R,E=New()
        assert(M:GetActiveIndex()==1 and W:GetHomeTab().Page.Visible and not E.Scroll.Visible)
        Show(M,R); assert(E.Scroll.Visible and not W:GetHomeTab().Page.Visible)
    end)
    Test("03 | Plain content renders in one wrapped card",function()
        local _,M,R=New()
        assert(R._body.Text=="Sample information." and R._body.TextWrapped and R._body.Parent==R.Root)
        assert(R.Root:FindFirstChildOfClass("UICorner") and R.Root:FindFirstChildOfClass("UIStroke"))
    end)
    Test("04 | Literal markup is not interpreted as RichText",function()
        local _,M,R=New("<b>Literal</b> <font color=\"#FF0000\">text</font> & <")
        assert(not R._body.RichText and R._body.Text=="<b>Literal</b> <font color=\"#FF0000\">text</font> & <")
    end)
    Test("05 | Newlines and surrounding whitespace are preserved",function()
        local Value="  First line\n\nSecond paragraph\n  Final line.  "
        local _,M,R=New(Value); assert(R._body.Text==Value and not R._empty)
    end)
    Test("06 | Unicode is preserved without transformation",function()
        local Value="Hello — שלום — こんにちは"
        local _,M,R=New(Value); Show(M,R)
        assert(R._body.Text==Value); Wait(function() return Fits(R) end)
    end)
    Test("07 | Empty string renders a muted empty state",function()
        local W,M,R=New(""); Show(M,R)
        assert(R._empty and R._body.Text=="No information provided." and R._body.TextColor3==W:GetPalette().Muted)
        assert(W:GetHomeConfig().Pages[1].Content=="")
    end)
    Test("08 | Whitespace-only string also renders empty state",function()
        local W,M,R=New(" \n\t "); assert(R._empty and R._body.Text=="No information provided.")
        assert(W:GetHomeConfig().Pages[1].Content==" \n\t ")
    end)
    Test("09 | Invalid content type is rejected atomically",function()
        local Count=L:GetWindowCount()
        assert(not pcall(function() New(42) end)); assert(L:GetWindowCount()==Count)
    end)
    Test("10 | Multiple body types still fail validation",function()
        local Count=L:GetWindowCount()
        assert(not pcall(function() New(nil,nil,{{Name="Bad",Content="Text",Entries={}}}) end))
        assert(L:GetWindowCount()==Count)
    end)
    Test("11 | Caller and returned configurations cannot mutate rendered text",function()
        local Pages={{Name="Info",Content="Original"}}
        local W,M,R=New(nil,nil,Pages); Pages[1].Content="Changed"
        local Copy=W:GetHomeConfig(); Copy.Pages[1].Content="Changed again"
        assert(R._body.Text=="Original" and W:GetHomeConfig().Pages[1].Content=="Original")
    end)
    Test("12 | Card fills page width and text stays inside its padding",function()
        local _,M,R,E=New(); Show(M,R)
        Wait(function() return math.abs(R.Root.AbsoluteSize.X-E.Content.AbsoluteSize.X)<2 and Fits(R) end)
        assert(R._body.Position.X.Offset==14 and R._body.Position.Y.Offset==14)
        assert(R._body.Size.X.Offset+28==R._width and R.Root.Size.Y.Offset==R._body.Size.Y.Offset+28)
    end)
    Test("13 | Long wrapping text expands card height",function()
        local _,M,R=New(Long()); Show(M,R); Wait(function() return Fits(R) end)
        assert(R.Root.Size.Y.Offset>250 and R._body.TextTruncate==Enum.TextTruncate.None)
    end)
    Test("14 | Explicit line breaks expand the card without clipping",function()
        local Value=string.rep("Paragraph.\n\n",20).."End"
        local _,M,R=New(Value); Show(M,R); Wait(function() return Fits(R) end)
        assert(R.Root.Size.Y.Offset>300 and R._body.Text==Value)
    end)
    Test("15 | Long content creates a vertical scroll range",function()
        local _,M,R,E=New(Long()); Show(M,R)
        Wait(function() return E.Scroll.AbsoluteCanvasSize.Y-E.Scroll.AbsoluteWindowSize.Y>200 end)
        E.Scroll.CanvasPosition=Vector2.new(0,200)
        Wait(function() return math.abs(E.Scroll.CanvasPosition.Y-200)<2 end)
    end)
    Test("16 | Page switches retain text instance and scroll position",function()
        local _,M,R,E=New(Long()); Show(M,R)
        Wait(function() return E.Scroll.AbsoluteCanvasSize.Y-E.Scroll.AbsoluteWindowSize.Y>200 end)
        E.Scroll.CanvasPosition=Vector2.new(0,200)
        Wait(function() return math.abs(E.Scroll.CanvasPosition.Y-200)<2 end)
        local Body=R._body; M:Select(1); M:Select(2)
        Wait(function() return math.abs(E.Scroll.CanvasPosition.Y-200)<2 end)
        assert(R._body==Body and E.Scroll.Visible)
    end)
    Test("17 | Tab switching and hide/show preserve selection",function()
        local W,M,R,E=New(); Show(M,R)
        W:SelectTab(W:CreateTab({Name="Other"})); assert(not E.Scroll.Visible)
        W:SelectHomeTab(); assert(E.Scroll.Visible and M:GetActiveIndex()==2)
        W:Hide(); W:Show(); assert(E.Scroll.Visible and M:GetActiveIndex()==2)
    end)
    Test("18 | Theme updates hidden information cards in place",function()
        local W,M,R=New(); local Body=R._body
        W:SetTheme("Light"); local P=W:GetPalette()
        assert(R._body==Body and R.Root.BackgroundColor3==P.Input and R._stroke.Color==P.Border and Body.TextColor3==P.Text)
    end)
    Test("19 | Empty state follows theme and accent remains on navigation and scrollbar",function()
        local W,M,R,E=New(""); W:SetTheme("Light"); W:SetAccent(Color3.fromRGB(35,160,200)); M:Select(2)
        local P=W:GetPalette(); local Nav=M._navigation
        assert(R._body.TextColor3==P.Muted and E.Scroll.ScrollBarImageColor3==P.Accent and Nav._items[2].Indicator.BackgroundColor3==P.Accent)
    end)
    Test("20 | Compact width reflows text and desktop restores padding",function()
        local W,M,R=New(Long(),{Responsive=true})
        local V=Vector2.new(1200,900); W._viewport=function() return V end; W._lastViewport=V
        W.Root.Position=UDim2.fromOffset(100,100); W.Root.Size=UDim2.fromOffset(720,440); W:_rememberNormal()
        Show(M,R)
        Wait(function() return W.Root.AbsoluteSize.X==720 and not W._compact and not R._compact and Fits(R) end)
        local Wide=R.Root.AbsoluteSize.X; local Height=R._body.Size.Y.Offset; local Body=R._body
        W:SetSize(Vector2.new(390,440))
        Wait(function() return W._compact and R._compact and R.Root.AbsoluteSize.X<Wide and R._width==math.floor(R.Root.AbsoluteSize.X) and Fits(R) end)
        assert(R._body.Position.X.Offset==10 and R._body.Size.Y.Offset>Height)
        W:SetSize(Vector2.new(720,440))
        Wait(function() return not W._compact and not R._compact and R.Root.AbsoluteSize.X>=Wide-2 and Fits(R) end)
        assert(R._body==Body and Body.Position.X.Offset==14)
    end)
    Test("21 | Multiple information pages preserve independent content",function()
        local _,M,A=New(nil,nil,{{Name="Info",Content="First"},{Name="Credits",Content="Second"}})
        local B=M:GetPage(3).Information
        assert(A~=B and A._body.Text=="First" and B._body.Text=="Second")
        M:Select(3); assert(not M:GetPage(2).Scroll.Visible and M:GetPage(3).Scroll.Visible)
    end)
    Test("22 | Changelog and Overview coexist with lazy Custom Build",function()
        local Calls=0
        local W,M,R=New(nil,nil,{{Name="Info",Content="Text"},{Name="Changelog",Entries={{Title="v1",Changes={"Update"}}}},
            {Name="Custom",Build=function() Calls+=1 end}})
        local C=M:GetPage(3); local P=M:GetPage(4)
        assert(R and C.Changelog._cards[1].Title.Text=="v1" and C.Information==nil and P.Custom and P.Information==nil)
        M:Select(3); task.wait(); assert(Calls==0)
        M:Select(4); Wait(function() return P.Custom:GetState()=="Ready" end); assert(Calls==1)
        M:Select(1); assert(W:GetHomeTab().Page.Visible)
    end)
    Test("23 | Separate windows have independent renderers and themes",function()
        local A,AM,AR=New("First"); local B,BM,BR=New("Second")
        A:SetTheme("Light"); assert(AR~=BR and AR._body.TextColor3~=BR._body.TextColor3)
        A:Close(); Gone(AR); assert(not BR:IsDestroyed()); Show(BM,BR)
    end)
    Test("24 | Removing Home disconnects renderer and direct destruction is inert",function()
        local W,M,R=New(); local C=R._connection
        assert(W:RemoveTab(W:GetHomeTab())); Gone(R); assert(not C.Connected)
        R:_applyTheme(W:GetPalette()); R:_setCompact(true); R:Destroy()
    end)
    Test("25 | DestroyAll and recreation have no stale information renderer",function()
        local _,M,A=New(); local _,N,B=New(); L:DestroyAll(); Gone(A); Gone(B)
        local _,P,C=New(); Show(P,C); assert(C~=A and C~=B and C._body.Text=="Sample information.")
    end)
end
