-- Stage 13.7 | Permanent WindowToggleKeyString regression.
return function(Context)
    local PlayerGui=game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    local L=Context.Library
    local K=Enum.KeyCode
    local OriginalPolicy,OriginalDefault=L:GetKeybindConflictPolicy(),L:GetDefaultTheme()
    local OriginalNotifications=L:GetNotificationConfiguration()
    local function Clear()
        L:DestroyAll(); L:SetKeybindConflictPolicy("Allow"); L:SetDefaultTheme("Dark")
        task.wait()
        assert(L:GetWindowCount()==0 and L:GetKeybindCount()==0)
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
    local function New(Key,Extra)
        local C={Title="Toggle string test",Loading=false,Home=false,FloatingToggle=false,ToggleKey=Key}
        for A,B in pairs(Extra or {}) do C[A]=B end
        return L:Window(C)
    end
    local function Bind(W,Key,Changed)
        local T=W:Tab({Name="Controls"})
        return T:Keybind({Name="Action",Default=Key,OnChanged=Changed})
    end
    local function Reject(F) assert(not pcall(F),"Expected validation error") end
    local function AtomicConfig(Key)
        local WCount,KCount,CCount=L:GetWindowCount(),L:GetKeybindCount(),#PlayerGui:GetChildren()
        Reject(function() New(Key) end)
        assert(L:GetWindowCount()==WCount and L:GetKeybindCount()==KCount and #PlayerGui:GetChildren()==CCount)
    end
    local function AtomicSetter(W,Key)
        local Before=W:GetToggleKey(); local Count=L:GetKeybindCount()
        Reject(function() W:SetToggleKey(Key) end)
        assert(W:GetToggleKey()==Before and L:GetKeybindCount()==Count)
    end

    Test("Omitted key still defaults to RightShift",function()
        local W=New(nil); assert(W:GetToggleKey()==K.RightShift and W:IsVisible())
    end)

    Test("String RightShift normalizes to Enum.KeyCode",function()
        local W=New("RightShift"); assert(W:GetToggleKey()==K.RightShift and typeof(W:GetToggleKey())=="EnumItem")
    end)

    Test("Function keys and Insert supported as strings",function()
        for _,Name in ipairs({"F5","F6","F8","Insert"}) do
            local W=New(Name); assert(W:GetToggleKey().Name==Name); W:Close()
        end
    end)

    Test("Letter and number key names supported",function()
        local A=New("Q"); local B=New("One")
        assert(A:GetToggleKey()==K.Q and B:GetToggleKey()==K.One)
    end)

    Test("Legacy Enum constructor remains supported",function()
        local W=New(K.Insert); assert(W:GetToggleKey()==K.Insert)
    end)

    Test("CreateWindow and Window aliases normalize frozen configuration",function()
        local C=table.freeze({Title="Frozen",ToggleKey="F7",Loading=false,Home=false,FloatingToggle=false})
        local A=L:CreateWindow(C); local B=L:Window(C)
        assert(C.ToggleKey=="F7" and A:GetToggleKey()==K.F7 and B:GetToggleKey()==K.F7)
    end)

    Test("Reject unknown name atomically",function() AtomicConfig("NotAKey") end)

    Test("Reject empty or whitespace-only names",function()
        for _,Key in ipairs({""," ","\t"}) do AtomicConfig(Key) end
    end)

    Test("Reject wrong case, surrounding whitespace and full Enum expression",function()
        for _,Key in ipairs({"rightshift","F5 "," F5","Enum.KeyCode.F5"}) do AtomicConfig(Key) end
    end)

    Test("Reject reserved and unsupported keys as strings",function()
        for _,Key in ipairs({"Unknown","Escape","Backspace","ButtonA","Thumbstick1","DPadUp"}) do AtomicConfig(Key) end
    end)

    Test("Reject invalid config types and non-key enums",function()
        for _,Key in ipairs({false,5,{},Enum.UserInputType.Keyboard}) do AtomicConfig(Key) end
    end)

    Test("String runtime reassignment stores only Enum value",function()
        local W=New("F5"); assert(W:SetToggleKey("F6") and W:GetToggleKey()==K.F6 and typeof(W:GetToggleKey())=="EnumItem")
    end)

    Test("Enum runtime reassignment remains supported",function()
        local W=New("F5"); assert(W:SetToggleKey(K.F7) and W:GetToggleKey()==K.F7)
    end)

    Test("Same resolved key is no-op across formats",function()
        local W=New(K.F5); assert(not W:SetToggleKey("F5") and not W:SetToggleKey(K.F5))
    end)

    Test("Runtime nil clears and string rebinds",function()
        local W=New("F5"); assert(W:SetToggleKey(nil) and W:GetToggleKey()==nil and not W:SetToggleKey(nil))
        assert(W:SetToggleKey("Insert") and W:GetToggleKey()==K.Insert)
    end)

    Test("Runtime invalid string leaves existing key intact",function()
        local W=New("F5"); for _,Key in ipairs({"Missing","Escape","Unknown","ButtonA",""}) do AtomicSetter(W,Key) end
    end)

    Test("Runtime invalid types leave existing key intact",function()
        local W=New("F5"); for _,Key in ipairs({false,42,{},Enum.UserInputType.Keyboard}) do AtomicSetter(W,Key) end
    end)

    Test("Registry and getter expose resolved enum",function()
        local W=New("F5"); local A=W:GetKeybinds()[1]
        assert(A.Kind=="WindowToggle" and A.Object==W and A.Key==K.F5)
        local B=L:GetKeybindsForKey(K.F5); assert(#B==1 and B[1].Object==W)
        W:SetToggleKey("F6"); assert(#L:GetKeybindsForKey(K.F5)==0 and L:GetKeybindsForKey(K.F6)[1].Object==W)
    end)

    Test("Allow policy detects equivalent string and enum bindings",function()
        local A=New("F5"); local B=New(K.F5)
        assert(A:GetToggleKey()==B:GetToggleKey() and L:HasKeybindConflict(K.F5) and #L:GetKeybindsForKey(K.F5)==2)
    end)

    Test("Reject policy denies duplicate constructor regardless of representation",function()
        local A=New(K.F5); L:SetKeybindConflictPolicy("Reject"); AtomicConfig("F5")
        assert(A:GetToggleKey()==K.F5)
    end)

    Test("Reject policy preserves runtime key on component conflict",function()
        local W=New("F5"); local C=Bind(W,K.F6); L:SetKeybindConflictPolicy("Reject")
        assert(not W:SetToggleKey("F6") and W:GetToggleKey()==K.F5 and C:GetValue()==K.F6)
    end)

    Test("Replace policy clears conflicting component and notifies once",function()
        local W=New("F5"); local Calls=0
        local C=Bind(W,K.F6,function(Value) assert(Value==nil and W:GetToggleKey()==K.F6); Calls+=1 end)
        L:SetKeybindConflictPolicy("Replace")
        assert(W:SetToggleKey("F6") and C:GetValue()==nil and Calls==1)
    end)

    Test("Replace policy constructor clears conflicting component",function()
        local A=New("F5"); local C=Bind(A,K.F6); L:SetKeybindConflictPolicy("Replace")
        local B=New("F6"); assert(B:GetToggleKey()==K.F6 and C:GetValue()==nil and A:GetToggleKey()==K.F5)
    end)

    Test("Replace policy protects another window toggle key",function()
        local A=New("F5"); local B=New(K.F6); L:SetKeybindConflictPolicy("Replace")
        assert(not B:SetToggleKey("F5") and A:GetToggleKey()==K.F5 and B:GetToggleKey()==K.F6)
        AtomicConfig("F5")
    end)

    Test("Component keybinds intentionally still reject string values",function()
        local W=New("F5"); local T=W:Tab({Name="Main"})
        Reject(function() T:Keybind({Name="Invalid",Default="Q"}) end)
        local C=T:Keybind({Name="Valid",Default=K.Q})
        Reject(function() C:SetValue("E") end)
        assert(C:GetValue()==K.Q and W:GetToggleKey()==K.F5 and T:GetComponentCount()==1)
    end)

    Test("Close cleans registry and preserves pill-layer adjustment on recreation",function()
        local W=New("F5",{FloatingToggle=true}); assert(W._floatingToggle.Root.ZIndex<W.Root.ZIndex)
        W:Close(); assert(not W:SetToggleKey("F6") and #L:GetKeybindsForKey(K.F5)==0)
        local X=New("F5",{FloatingToggle=true}); assert(X:GetToggleKey()==K.F5 and X._floatingToggle.Root.ZIndex<X.Root.ZIndex)
    end)
end
