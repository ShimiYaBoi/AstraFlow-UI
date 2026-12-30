-- Stage 13.7 | Permanent WindowToggleKeyStringInput regression.
return function(Context)
    local PlayerGui=game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    local L=Context.Library
    local M=require(game:GetService("ReplicatedStorage"):WaitForChild("AstralFlow").Core.KeybindManager)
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

    Test("Keyboard dispatch hides and shows string-configured window",function()
        local W=New("F5"); local R=W.Root
        assert(M._dispatchKeyboard(K.F5,false,false) and not W:IsVisible())
        assert(M._dispatchKeyboard(K.F5,false,false) and W:IsVisible() and W.Root==R)
    end)

    Test("Reassignment changes dispatch key without affecting state",function()
        local W=New("F5"); assert(W:SetToggleKey("F6"))
        assert(not M._dispatchKeyboard(K.F5,false,false) and W:IsVisible())
        assert(M._dispatchKeyboard(K.F6,false,false) and not W:IsVisible())
        assert(M._dispatchKeyboard(K.F6,false,false) and W:IsVisible())
    end)

    Test("Processed or focused keyboard input does not toggle",function()
        local W=New("F5")
        assert(not M._dispatchKeyboard(K.F5,true,false) and W:IsVisible())
        assert(not M._dispatchKeyboard(K.F5,false,true) and W:IsVisible())
    end)

    Test("Recording and modal guards still block window dispatch",function()
        local W=New("F5"); local C=Bind(W,K.Q); assert(C:StartRecording())
        M._dispatchKeyboard(K.F5,false,false); assert(W:IsVisible() and C:GetValue()==K.F5 and not C:IsRecording())
        local D=W:Dialog({Title="Modal"}); assert(not M._dispatchKeyboard(K.F5,false,false) and W:IsVisible())
        D:Destroy(); assert(M._dispatchKeyboard(K.F5,false,false) and not W:IsVisible())
    end)
end
