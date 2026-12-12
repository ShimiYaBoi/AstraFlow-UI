-- AstralFlow UI | Permanent Stage 9.7 regression: OverlayLifecycleIntegration
return function(Context)
    local L = Context.Library
    local PlayerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    local Fixtures = {}
    local function Clear()
        for _, F in Fixtures do F:Destroy() end
        table.clear(Fixtures)
        L:DestroyAll()
        L:SetDefaultTheme("Dark")
        L:ResetNotificationConfiguration()
    end
    local function Test(Name, Run)
        Context:Test(Name, function()
            local Ok, Problem = xpcall(function()
                Clear()
                Run()
            end, debug.traceback)
            local Clean, CleanupProblem = xpcall(Clear, debug.traceback)
            if not Ok then
                if not Clean then Problem = tostring(Problem) .. "\nCleanup: " .. tostring(CleanupProblem) end
                error(Problem, 0)
            end
            if not Clean then error(CleanupProblem, 0) end
        end)
    end
    Context:Defer(Clear)
    local function W() return L:CreateWindow({}) end
    local function N(Owner, Duration) return (Owner or L):Notify({Duration = Duration or 0}) end
    local function Host(O) return O.Root:FindFirstAncestorWhichIsA("ScreenGui") end
    local function WaitFor(Fn)
        local Deadline = os.clock()+5
        repeat if Fn() then return end; task.wait() until os.clock() >= Deadline
        assert(Fn(),"Condition timed out")
    end
    local function HostCount()
        local Count = 0
        for _, Child in PlayerGui:GetChildren() do
            if Child.Name == "AstralFlowGlobalNotifications" then Count += 1 end
        end
        return Count
    end
    local function Dead(O)
        assert(O:IsDestroyed() and O._timerTask == nil and O._animationTask == nil)
        assert(O._onDestroyed == nil and #O._connections == 0)
        assert(not O.Root or O.Root.Parent == nil)
    end
    local function Queue()
        L:SetMaxVisibleNotifications(1)
        return N(),N(),N()
    end
    Test("External host destroys visible and queued objects", function()
        local A,B,C = Queue()
        Host(A):Destroy()
        WaitFor(function() return A:IsDestroyed() and B:IsDestroyed() and C:IsDestroyed() end)
        Dead(A); Dead(B); Dead(C)
        assert(L:GetNotificationCount()==0 and HostCount()==0)
    end)
    Test("External container destroys shared queue", function()
        local A,B,C=Queue()
        A.Root.Parent:Destroy()
        WaitFor(function() return HostCount()==0 end)
        Dead(A); Dead(B); Dead(C)
    end)
    Test("Detached host retires without registry access", function()
        local A,B=Queue()
        local Old=Host(A)
        Old.Parent=nil
        WaitFor(function() return A:IsDestroyed() and B:IsDestroyed() end)
        assert(Old.Parent==nil and HostCount()==0)
        assert(Host(N())~=Old and HostCount()==1)
    end)
    Test("Detached container retires without registry access", function()
        local A,B=Queue()
        A.Root.Parent.Parent=nil
        WaitFor(function() return A:IsDestroyed() and B:IsDestroyed() end)
        assert(HostCount()==0)
    end)
    Test("Reparented host retires", function()
        local A=N()
        local Folder=Instance.new("Folder")
        table.insert(Fixtures, Folder)
        Folder.Parent=PlayerGui
        Host(A).Parent=Folder
        WaitFor(function() return A:IsDestroyed() end)
        assert(#Folder:GetChildren()==0)
        Folder:Destroy()
    end)
    Test("Reparented container retires", function()
        local A=N()
        local Other=Instance.new("ScreenGui")
        table.insert(Fixtures, Other)
        Other.Parent=PlayerGui
        A.Root.Parent.Parent=Other
        WaitFor(function() return A:IsDestroyed() end)
        assert(#Other:GetChildren()==0 and HostCount()==0)
        Other:Destroy()
    end)
    Test("Immediate recovery after external host removal", function()
        local A=N()
        local Old=Host(A)
        Old.Parent=nil
        local B=N()
        assert(A:IsDestroyed() and Host(B)~=Old and HostCount()==1)
    end)
    Test("Immediate recovery after container removal", function()
        local A=N()
        local Old=Host(A)
        A.Root.Parent.Parent=nil
        local B=N()
        assert(A:IsDestroyed() and Host(B)~=Old and HostCount()==1)
    end)
    Test("Stale callbacks cannot retire new host", function()
        local A=N()
        local Old=Host(A)
        Old:Destroy()
        local B=N()
        task.wait()
        assert(not B:IsDestroyed() and Host(B)~=Old and HostCount()==1)
    end)
    Test("Configuration survives host recreation", function()
        local Accent=Color3.fromRGB(99,55,207)
        L:ConfigureNotifications({Theme="Light",Accent=Accent,MaxVisibleNotifications=1})
        local A=N()
        Host(A):Destroy()
        local B,C=N(),N()
        assert(B:GetPalette().Accent==Accent and B:GetPalette().Surface==L:GetTheme("Light").Surface and C:IsQueued())
    end)
    Test("External release rejects reentrant library notification", function()
        local A=N()
        local Original=A.Destroy
        local Rejected=false
        A.Destroy=function(Self)
            Rejected=not pcall(L.Notify,L,{Duration=0})
            Original(Self)
        end
        Host(A).Parent=nil
        WaitFor(function() return A:IsDestroyed() end)
        assert(Rejected and HostCount()==0)
    end)
    Test("External release rejects configuration without mutation", function()
        local A=N()
        local Original=A.Destroy
        local Rejected=false
        A.Destroy=function(Self)
            Rejected=not pcall(L.ConfigureNotifications,L,{Theme="Light",MaxVisibleNotifications=2})
            Original(Self)
        end
        Host(A).Parent=nil
        WaitFor(function() return A:IsDestroyed() end)
        local C=L:GetNotificationConfiguration()
        assert(Rejected and C.Theme==nil and C.MaxVisibleNotifications==5)
    end)
    Test("External release rejects default-theme mutation", function()
        local A=N()
        local Original=A.Destroy
        local Rejected=false
        A.Destroy=function(Self)
            Rejected=not pcall(L.SetDefaultTheme,L,"Light")
            Original(Self)
        end
        Host(A).Parent=nil
        WaitFor(function() return A:IsDestroyed() end)
        assert(Rejected and L:GetDefaultTheme()=="Dark")
    end)
    Test("Reentrant reads during external release are empty", function()
        local A,B=Queue()
        local Original=A.Destroy
        local Empty=false
        A.Destroy=function(Self)
            Empty=L:GetNotificationCount()==0 and #L:GetNotifications()==0
            Original(Self)
        end
        Host(A).Parent=nil
        WaitFor(function() return A:IsDestroyed() and B:IsDestroyed() end)
        assert(Empty)
    end)
    Test("Repeated DestroyAll during notification cleanup", function()
        local A=N()
        local Original=A.Destroy
        A.Destroy=function(Self) L:DestroyAll(); Original(Self) end
        L:DestroyAll()
        Dead(A)
        assert(HostCount()==0 and not N():IsDestroyed())
    end)
    Test("DestroyAll blocks overlay factories", function()
        local A=N()
        local Original=A.Destroy
        local Rejected=false
        A.Destroy=function(Self)
            Rejected=not pcall(L.Notify,L,{}) and not pcall(L.CreateWindow,L,{}) and not pcall(L.CreatePopup,L,{})
            Original(Self)
        end
        L:DestroyAll()
        assert(Rejected)
    end)
    Test("DestroyAll cancels active timer", function()
        local A=N(L,10)
        WaitFor(function() return A:IsTimerRunning() end)
        L:DestroyAll()
        Dead(A)
    end)
    Test("DestroyAll cancels entering animation", function()
        local A=N()
        assert(A:IsEntering())
        L:DestroyAll()
        Dead(A)
    end)
    Test("DestroyAll cancels dismissing animation", function()
        local A=N()
        WaitFor(function() return A:GetState()=="Visible" end)
        A:Dismiss()
        L:DestroyAll()
        Dead(A)
    end)
    Test("Host release does not promote waiting notifications", function()
        local A,B,C=Queue()
        Host(A).Parent=nil
        WaitFor(function() return B:IsDestroyed() and C:IsDestroyed() end)
        assert(B.Root==nil and C.Root==nil)
    end)
    Test("No delayed promotion after cleanup", function()
        local A,B,C=Queue()
        L:DestroyAll()
        task.wait(0.5)
        assert(B.Root==nil and C.Root==nil and HostCount()==0)
    end)
    Test("Closing last window leaves queue intact", function()
        local A=W()
        L:SetMaxVisibleNotifications(1)
        local X,Y=N(A),N(A)
        A:Close()
        X:Destroy()
        assert(not Y:IsQueued() and not Y:IsDestroyed())
    end)
    Test("Dialog destruction leaves notifications intact", function()
        local A=W()
        local D=A:Dialog({Style="Info"})
        local X=N(A)
        D:Destroy()
        assert(not X:IsDestroyed() and L:GetNotificationCount()==1)
    end)
    Test("Popup destruction leaves notifications intact", function()
        local P=L:Popup({Animations=false})
        local X=N()
        P:Destroy()
        assert(not X:IsDestroyed() and L:GetNotificationCount()==1)
    end)
    Test("External notification host loss leaves overlays intact", function()
        local A=W()
        local D=A:Dialog({Style="Info"})
        local P=L:Popup({Animations=false})
        local X=N(A)
        Host(X):Destroy()
        WaitFor(function() return X:IsDestroyed() end)
        assert(not A.IsClosed and not D:IsDestroyed() and not P:IsDestroyed())
    end)
    Test("DestroyAll cleans mixed overlay scopes", function()
        local A=W()
        local D=A:Dialog({Style="Info"})
        local P=L:Popup({Animations=false})
        local X,Y=Queue()
        L:DestroyAll()
        assert(A.IsClosed and D:IsDestroyed() and P:IsDestroyed())
        Dead(X); Dead(Y)
        assert(L:GetWindowCount()==0 and L:GetPopupCount()==0 and HostCount()==0)
    end)
    Test("Repeated host recreation leaves one stack", function()
        for _=1,10 do
            local A=N()
            assert(HostCount()==1)
            Host(A):Destroy()
            WaitFor(function() return A:IsDestroyed() end)
        end
        assert(HostCount()==0)
    end)
    Test("Repeated DestroyAll preserves configuration", function()
        L:ConfigureNotifications({Theme="Light",MaxVisibleNotifications=2})
        for _=1,10 do N(W()); L:DestroyAll(); L:DestroyAll() end
        local C=L:GetNotificationConfiguration()
        assert(C.Theme=="Light" and C.MaxVisibleNotifications==2 and HostCount()==0)
        assert(N():GetPalette().Surface==L:GetTheme("Light").Surface)
    end)
    Test("Reuse after cleanup leaves no stale objects", function()
        local A,B=Queue()
        L:DestroyAll()
        local C,D=N(),N()
        assert(L:GetNotifications()[1]==C and D:IsQueued() and HostCount()==1)
        A:Destroy(); B:Destroy()
        assert(L:GetNotificationCount()==2)
    end)
    Clear()
end
