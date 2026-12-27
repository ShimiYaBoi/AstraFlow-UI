-- Stage 13.3.4 | Permanent EmptyTabState regression (Modular and Standalone).
return function(Context)
    local L = Context.Library
    local OriginalDefault, OriginalPolicy = L:GetDefaultTheme(), L:GetKeybindConflictPolicy()
    local function Clear()
        L:DestroyAll(); L:SetKeybindConflictPolicy("Allow"); L:SetDefaultTheme("Dark")
        for _ = 1, 3 do task.wait() end
        assert(L:GetWindowCount() == 0 and L:GetKeybindCount() == 0)
    end
    Context:Defer(function()
        local Clean, CleanupErr = xpcall(Clear, debug.traceback)
        L:SetDefaultTheme(OriginalDefault)
        L:SetKeybindConflictPolicy(OriginalPolicy)
        if not Clean then error(CleanupErr, 0) end
    end)
    local function Test(Name, Run)
        Context:Test(Name, function()
            local Ok, Err = xpcall(function() Clear(); Run() end, debug.traceback)
            local Clean, CleanupErr = xpcall(Clear, debug.traceback)
            if not Ok then error(Err, 0) end
            if not Clean then error(CleanupErr, 0) end
        end)
    end
    local function New(Extra)
        local C = {Title="Empty tab test", Theme="Dark", Home=false, Loading=false, FloatingToggle=false,
            Size=Vector2.new(680,440), MinSize=Vector2.new(200,150)}
        for K,V in pairs(Extra or {}) do C[K] = V end
        local W = L:CreateWindow(C)
        return W, W:CreateTab({Name="Main"})
    end
    local function Visible(T, Expected)
        assert(T._emptyState and T._emptyState.Visible == Expected, T.Name .. ": unexpected empty state")
    end
    local function Gone(T, State)
        assert(T._emptyState == nil and T._emptyIcon == nil and T._emptyText == nil and State.Parent == nil)
    end
    local function Wait(F)
        local Deadline=os.clock()+6
        repeat task.wait(); if F() then return end until os.clock()>=Deadline
        error("Timed out waiting for empty-state layout",2)
    end
    local function Centered(T)
        local S, P = T._emptyState, T.Page.Parent
        return S.AbsoluteSize.X > 0 and P.AbsoluteSize.Y > 0
            and (S.AbsolutePosition + S.AbsoluteSize/2 - (P.AbsolutePosition + P.AbsoluteSize/2)).Magnitude <= 2
    end

    Test("01 | Selected empty tab displays placeholder", function() local W,T=New(); assert(W:GetActiveTab()==T); Visible(T,true) end)
    Test("02 | Placeholder uses exact text", function() local _,T=New(); assert(T._emptyText.Text=="This tab is empty") end)
    Test("03 | Lucide inbox asset and sprite rectangle", function()
        local _,T=New(); local A=assert(L:GetIcon("inbox")); local I=T._emptyIcon
        assert(I.Visible and I.Image==A.Image and I.ImageRectOffset==A.ImageRectOffset and I.ImageRectSize==A.ImageRectSize)
    end)
    Test("04 | Centered icon with text beneath", function()
        local _,T=New(); Wait(function() return Centered(T) end)
        local I,M=T._emptyIcon,T._emptyText
        assert(math.abs((I.AbsolutePosition.X+I.AbsoluteSize.X/2)-(M.AbsolutePosition.X+M.AbsoluteSize.X/2))<=2)
        assert(M.AbsolutePosition.Y>=I.AbsolutePosition.Y+I.AbsoluteSize.Y)
    end)
    Test("05 | Sibling avoids scroll layout and input capture", function()
        local _,T=New(); local S=T._emptyState
        assert(S.Parent==T.Page.Parent and not S.Active and not T._emptyIcon.Active and not T._emptyText.Active)
        assert(T.Page:FindFirstChildOfClass("UIListLayout") and not T.Page:FindFirstChild(S.Name))
        assert(T:GetComponentCount()==0 and T:GetSectionCount()==0)
    end)
    Test("06 | Inactive empty tab hidden", function() local W,T=New(); local U=W:Tab({Name="Other"}); Visible(T,true); Visible(U,false) end)
    Test("07 | Selection transfers placeholder", function()
        local W,T=New(); local U=W:Tab({Name="Other"}); W:SelectTab(U); Visible(T,false); Visible(U,true)
        W:SelectTab(T); Visible(T,true); Visible(U,false)
    end)
    Test("08 | Direct component hides placeholder", function() local _,T=New(); T:CreateButton({Name="A"}); Visible(T,false) end)
    Test("09 | Short factory also hides placeholder", function() local _,T=New(); T:Toggle({Name="A"}); Visible(T,false) end)
    Test("10 | Empty section counts as content", function() local _,T=New(); local S=T:Section({Name="A"}); assert(S:GetComponentCount()==0); Visible(T,false) end)
    Test("11 | Nested component removal leaves section populated structurally", function()
        local _,T=New(); local S=T:CreateSection({Name="A"}); S:Button({Name="B"}):Destroy(); Visible(T,false)
    end)
    Test("12 | Destroy direct component restores placeholder", function()
        local _,T=New(); T:Button({Name="A"}):Destroy(); assert(T:GetComponentCount()==0); Visible(T,true)
    end)
    Test("13 | Remove direct component by name", function()
        local _,T=New(); T:Button({Name="A"}); assert(T:RemoveComponent("A")); Visible(T,true)
    end)
    Test("14 | Remove direct component by object", function()
        local _,T=New(); local A=T:Button({Name="A"}); assert(T:RemoveComponent(A)); Visible(T,true)
    end)
    Test("15 | Remove one of multiple components remains nonempty", function()
        local _,T=New(); T:Button({Name="A"}); T:Button({Name="B"}); assert(T:RemoveComponent("A")); Visible(T,false)
        assert(T:RemoveComponent("B")); Visible(T,true)
    end)
    Test("16 | Clear direct components restores placeholder", function()
        local _,T=New(); T:Button({Name="A"}); T:Toggle({Name="B"}); T:ClearComponents(); Visible(T,true)
    end)
    Test("17 | Destroy section restores placeholder", function()
        local _,T=New(); T:CreateSection({Name="A"}):Destroy(); assert(T:GetSectionCount()==0); Visible(T,true)
    end)
    Test("18 | Remove sections by name and object", function()
        local _,T=New(); local A=T:Section({Name="A"}); T:Section({Name="B"}); assert(T:RemoveSection(A)); Visible(T,false)
        assert(T:RemoveSection("B")); Visible(T,true)
    end)
    Test("19 | Clear all sections restores placeholder", function()
        local _,T=New(); T:Section({Name="A"}); T:Section({Name="B"}); T:ClearSections(); Visible(T,true)
    end)
    Test("20 | Mixed ownership: clear sections leaves components", function()
        local _,T=New(); T:Section({Name="A"}); T:Button({Name="B"}); T:ClearSections(); Visible(T,false); T:ClearComponents(); Visible(T,true)
    end)
    Test("21 | Mixed ownership: clear components leaves sections", function()
        local _,T=New(); T:Section({Name="A"}); T:Button({Name="B"}); T:ClearComponents(); Visible(T,false); T:ClearSections(); Visible(T,true)
    end)
    Test("22 | Hidden component still counts structurally", function()
        local _,T=New(); local A=T:Button({Name="A"}); A:SetVisible(false); Visible(T,false); A:Destroy(); Visible(T,true)
    end)
    Test("23 | Invalid creation and failed removal leave placeholder intact", function()
        local _,T=New(); assert(not pcall(function() T:CreateSection({Name=""}) end))
        assert(not pcall(function() T:Button({Name=""}) end))
        assert(not T:RemoveSection("Missing") and not T:RemoveComponent("Missing")); Visible(T,true)
    end)
    Test("24 | Unselected tab mutation does not show placeholder prematurely", function()
        local W,T=New(); local U=W:Tab({Name="Other"}); local A=U:Button({Name="A"}); A:Destroy()
        Visible(U,false); Visible(T,true); W:SelectTab(U); Visible(U,true); Visible(T,false)
    end)
    Test("25 | Live theme updates visible and inactive placeholders", function()
        local W,T=New(); local U=W:Tab({Name="Other"})
        for _,N in ipairs({"Light","AMOLED","Midnight","Nord","Rose","Ocean","Forest","Obsidian","Obsidian Cyan","Dark"}) do
            W:SetTheme(N); local C=W:GetPalette().Muted
            for _,A in ipairs({T,U}) do assert(A._emptyIcon.ImageColor3==C and A._emptyText.TextColor3==C,N) end
            Visible(T,true); Visible(U,false)
        end
    end)
    Test("26 | Resized and compact content stays centered", function()
        local W,T=New(); Wait(function() return Centered(T) end)
        W:SetSize(Vector2.new(390,400)); Wait(function() return Centered(T) end)
        W:SetSize(Vector2.new(650,400)); Wait(function() return Centered(T) end); Visible(T,true)
    end)
    Test("27 | Built-in Home dashboard never gets empty placeholder", function()
        local W,T=New({Home={Anonymous=true,Stats={}}}); local H=assert(W:GetHomeTab())
        assert(H._emptyState==nil and H._emptyIcon==nil and H._emptyText==nil)
        W:SelectTab(H); assert(H.Page.Visible); Visible(T,false)
        W:SelectTab(T); Visible(T,true)
        W:SelectTab(H); H:ClearComponents(); H:ClearSections(); assert(H._emptyState==nil)
    end)
    Test("28 | Ordinary tab called Home is still eligible", function()
        local W,T=New(); local H=W:Tab({Name="Home"}); W:SelectTab(H); Visible(H,true); Visible(T,false)
    end)
    Test("29 | Removing active tab destroys placeholder and selects replacement", function()
        local W,T=New(); local U=W:Tab({Name="Other"}); local S=T._emptyState
        assert(W:RemoveTab(T)); Gone(T,S); assert(W:GetActiveTab()==U); Visible(U,true)
    end)
    Test("30 | ClearTabs and DestroyAll dispose placeholders and allow recreation", function()
        local W,T=New(); local U=W:Tab({Name="Other"}); local A,B=T._emptyState,U._emptyState
        W:ClearTabs(); Gone(T,A); Gone(U,B); assert(W:GetActiveTab()==nil)
        local V=W:Tab({Name="Replacement"}); Visible(V,true); local C=V._emptyState
        L:DestroyAll(); Gone(V,C)
        local _,N=New(); Visible(N,true)
    end)
end
