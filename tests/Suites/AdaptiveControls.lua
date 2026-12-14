-- Permanent regression suite | Stage 11.4.6
return function(Context)
    local L=Context.Library
    local V,U=Vector2.new,UDim2.fromOffset
    local Policy=L:GetKeybindConflictPolicy()
    local function Clear()
        L:DestroyAll(); L:SetKeybindConflictPolicy("Allow"); task.wait()
    end
    Context:Defer(function()
        local Ok,Problem=xpcall(Clear,debug.traceback)
        L:SetKeybindConflictPolicy(Policy)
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
    local function Wait(F,Message)
        local End=os.clock()+3
        repeat task.wait() until F() or os.clock()>=End
        assert(F(),Message or "Adaptive layout timed out")
    end
    local function New(Width,Responsive)
        local W=L:CreateWindow({Title="Test",Icon="home",Size=V(Width or 680,440),MinSize=V(200,150),Responsive=Responsive})
        W._viewport=function() return V(1200,900) end
        W.Root.Position=U(100,100); W.Root.Size=U(Width or 680,440); W:_rememberNormal()
        local T=W:CreateTab({Name="Main"})
        local S=T:CreateSection({Name="Settings"})
        Wait(function() return W._compact==(Responsive~=false and (Width or 680)<560) end)
        return W,T,S
    end
    local function Size(W,X) W:SetSize(V(X,440)); Wait(function() return W._compact==(W._responsive and X<560) end); task.wait() end
    local function Height(Obj,H) assert(Obj.Size.Y.Offset==H,Obj.Name.." expected "..H.." got "..Obj.Size.Y.Offset) end
    local function Drop(S) return S:CreateDropdown({Name="Drop",Options={"A","B","C"},Default={"A"},Multi=true,Searchable=true}) end
    local function Color(S) return S:CreateColorPicker({Name="Color",Default=Color3.fromRGB(255,0,0)}) end
    local function Dialog(W,Config)
        local D=W:Dialog(Config)
        Wait(function() return D:IsVisible() and D.Root and D.Root.AbsoluteSize.Y>32 end)
        return D
    end
    local function Popup(C)
        local P=L:CreatePopup(C)
        task.wait()
        return P,P:_getGui().Panel
    end
    Test("Desktop header dimensions unchanged",function() local W=New(); for _,B in W._controls do assert(B.Size==U(30,30)) end; assert(W._resizeHandle.Size==U(22,22)) end)
    Test("Compact header controls",function() local W=New(450); for _,B in W._controls do assert(B.Size==U(44,44)) end; assert(W._controlsFrame.Size==U(144,44) and W._resizeHandle.Size==U(40,40)) end)
    Test("Header controls restore",function() local W=New(450); Size(W,680); assert(W._controlsFrame.Size==U(102,30) and W._resizeHandle.Size==U(22,22)) end)
    Test("Compact page padding",function() local W,T=New(450); assert(T.Page:GetAttribute("AstralFlowCompact")==true and T.Page:FindFirstChildOfClass("UIPadding").PaddingLeft.Offset==10); Size(W,680); assert(T.Page:FindFirstChildOfClass("UIPadding").PaddingLeft.Offset==14) end)
    Test("Compact button target",function() local W,T,S=New(450); Height(S:CreateButton({Name="B"}).Root,48) end)
    Test("Compact toggle target",function() local W,T,S=New(450); local C=S:CreateToggle({Name="T",Default=true}); Height(C.Root,48); assert(C:GetValue()==true) end)
    Test("Compact keybind target",function() local W,T,S=New(450); local C=S:CreateKeybind({Name="K"}); Height(C.Root,48); Height(C.Root.KeyDisplay,36) end)
    Test("Compact input target",function() local W,T,S=New(450); local C=S:CreateInput({Name="I"}); Height(C.Root,88); Height(C.Root.Field,44) end)
    Test("Compact slider target",function() local W,T,S=New(450); local C=S:CreateSlider({Name="S",Min=0,Max=100,Default=30}); Height(C.Root.Hitbox,44); Height(C.Root.ValueLabel,34); assert(C:GetValue()==30) end)
    Test("Compact dropdown targets",function() local W,T,S=New(450); local C=Drop(S); Height(C.Root.Field,44); Height(C.Root.Panel.SearchBox,44); Height(C.Root.Panel.Footer,44); assert(C:Open()); Height(C.Root.Panel.OptionsList.Option_1,44) end)
    Test("Compact color picker targets",function() local W,T,S=New(450); local C=Color(S); Height(C.Root.Header,48); assert(C:Open()); Height(C.Root.Panel.R,44); Height(C.Root.Panel.Hex,44); Height(C.Root.Panel.Reset,44); assert(C.Root.Panel.Hue.Size.X.Offset==44) end)
    Test("Regular component dimensions unchanged",function()
        local W,T,S=New()
        Height(S:CreateButton({Name="B"}).Root,42)
        Height(S:CreateToggle({Name="T"}).Root,42)
        Height(S:CreateKeybind({Name="K"}).Root,42)
        Height(S:CreateInput({Name="I"}).Root.Field,32)
        Height(S:CreateSlider({Name="S",Min=0,Max=100}).Root.Hitbox,24)
        Height(Drop(S).Root.Field,32)
        Height(Color(S).Root.Header,42)
    end)
    Test("Existing components adapt in both directions",function()
        local W,T,S=New(); local B=S:CreateButton({Name="B"}); local I=S:CreateInput({Name="I"}); local D=Drop(S)
        Size(W,450); Wait(function() return B.Root.Size.Y.Offset==48 and I.Root.Field.Size.Y.Offset==44 and D.Root.Field.Size.Y.Offset==44 end)
        Size(W,680); Wait(function() return B.Root.Size.Y.Offset==42 and I.Root.Field.Size.Y.Offset==32 and D.Root.Field.Size.Y.Offset==32 end)
    end)
    Test("Open dropdown preserves value and state",function() local W,T,S=New(); local D=Drop(S); assert(D:Open()); local Val=D:GetValue(); Size(W,450); assert(D:IsOpen() and D:GetValue()[1]==Val[1]); Height(D.Root.Panel.OptionsList.Option_1,44) end)
    Test("Open picker preserves color and state",function() local W,T,S=New(); local C=Color(S); assert(C:Open()); local Val=C:GetValue(); Size(W,450); assert(C:IsOpen() and C:GetValue()==Val); Height(C.Root.Panel.Hex,44); Size(W,680); Height(C.Root.Panel.Hex,26) end)
    Test("Opt-out remains regular at narrow width",function() local W,T,S=New(450,false); Height(S:CreateInput({Name="I"}).Root.Field,32); assert(W._controlsFrame.Size==U(102,30)) end)
    Test("Description changes retain compact sizing",function() local W,T,S=New(450); local C=S:CreateButton({Name="B"}); C:SetDescription("Description"); Height(C.Root,58); C:SetDescription(nil); Height(C.Root,48) end)
    Test("New components after layout change",function() local W,T,S=New(); Size(W,450); Height(S:CreateInput({Name="New"}).Root.Field,44) end)
    Test("Responsive dialog fits compact owner",function()
        local W=New(320); local D=Dialog(W,{Title="Modal",Width=600})
        Wait(function() return D.Root.Size.X.Offset<=304 end); assert(D:GetWidth()==600)
        assert(D.Root:IsA("ScrollingFrame"))
    end)
    Test("Compact dialog actions enlarged",function() local W=New(450); local D=Dialog(W,{Title="Modal",Style="Confirm"}); Height(D.Root.Actions.Action1,44); Height(D.Root.Actions.Action2,44); Height(D.Root.Header.CloseButton,44) end)
    Test("Compact input dialog enlarged",function() local W=New(450); local D=Dialog(W,{Title="Modal",Style="Input"}); Height(D.Root.Content.Input,44) end)
    Test("Compact options dialog enlarged",function() local W=New(450); local D=Dialog(W,{Title="Modal",Style="Options",Options={"A","B","C"}}); Height(D.Root.Content.Option1,44) end)
    Test("Dialog restores preferred width and targets",function()
        local W=New(320); local D=Dialog(W,{Title="Modal",Width=400})
        Size(W,680); Wait(function() return D.Root.Size.X.Offset==math.min(400,math.max(1,D.Root.Parent.AbsoluteSize.X-16)) and D.Root.Actions.Action1.Size.Y.Offset==34 end)
        assert(D:GetWidth()==400)
    end)
    Test("Dialog width setter preserves requested width",function() local W=New(320); local D=Dialog(W,{Title="Modal"}); assert(D:SetWidth(600)); Wait(function() return D.Root.Size.X.Offset<=304 end); assert(D:GetWidth()==600) end)
    Test("Oversized dialog scrolls vertically",function()
        local W=New(320); local D=Dialog(W,{Title="Long",Description=string.rep("Long content for scroll testing. ",250)})
        Wait(function() return D.Root.ScrollingEnabled and D.Root.CanvasSize.Y.Offset>D.Root.Size.Y.Offset end)
        assert(D.Root.Size.Y.Offset<=D.Root.Parent.AbsoluteSize.Y)
    end)
    Test("Opt-out modal retains frame layout",function() local W=New(450,false); local D=Dialog(W,{Title="Modal",Width=600}); assert(D.Root:IsA("Frame") and D.Root.Size.X.Offset==600); Height(D.Root.Actions.Action1,34) end)
    Test("Oversized popup fits viewport, retains preference",function()
        local P,Panel=Popup({Title="Popup",Size=V(3000,3000),Animations=false})
        local B=P:_getGui().AbsoluteSize
        assert(Panel.Size.X.Offset<=B.X and Panel.Size.Y.Offset<=B.Y and P:GetSize()==V(3000,3000))
    end)
    Test("Positioned oversized popup is clamped",function()
        local P,Panel=Popup({Title="Popup",Size=V(3000,3000),Position=V(5000,5000),Animations=false})
        local B=P:_getGui().AbsoluteSize
        assert(Panel.Position.X.Offset+Panel.Size.X.Offset<=B.X and Panel.Position.Y.Offset+Panel.Size.Y.Offset<=B.Y)
    end)
    Test("Popup drag preserves configured preferred size",function()
        local P,Panel=Popup({Title="Popup",Size=V(3000,3000),Animations=false})
        assert(P:_beginGesture("Drag",V(10,10))); assert(P:_updateGesture(V(20,20))); P:_endGesture()
        assert(P:GetSize()==V(3000,3000))
    end)
    Test("Component cleanup after responsive changes",function()
        local W,T,S=New(450); local A=S:CreateButton({Name="B"}); local B=S:CreateInput({Name="I"})
        Size(W,680); W:Close(); assert(A:IsDestroyed() and B:IsDestroyed() and T:IsDestroyed())
    end)
end
