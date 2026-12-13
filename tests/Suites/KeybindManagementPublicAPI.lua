-- Stage 10.3.7 | Permanent regression: KeybindManagementPublicAPI
return function(Context)
    local Library=Context.Library
    local K=Enum.KeyCode
    local function Clear()
        Library:SetKeybindConflictPolicy("Allow")
        Library:DestroyAll()
        task.wait()
    end
    local function New(Config)
        local W=Library:CreateWindow(Config or {Title="Manager test"})
        local T=W:CreateTab({Name="Main"})
        local S=T:CreateSection({Name="Bindings"})
        W:SelectTab(T)
        return W,S
    end
    local function Test(Name,F)
        Context:Test(Name,function()
            Clear()
            local Ok,Err=xpcall(F,debug.traceback)
            local Clean,Problem=xpcall(Clear,debug.traceback)
            if not Ok then error(Err,0) end
            if not Clean then error(Problem,0) end
        end)
    end
    Context:Defer(Clear)
    local function Bind(S,Name,Key) return S:CreateKeybind({Name=Name,Default=Key}) end
    local function Find(Entries,Object)
        for _,Entry in Entries do if Entry.Object==Object then return Entry end end
    end
    local function Reject(F) assert(not pcall(F),"Expected rejection") end
    Test("Default policy",function() assert(Library:GetKeybindConflictPolicy()=="Allow") end)
    Test("Policy setter and getter",function() assert(Library:SetKeybindConflictPolicy("Reject") and Library:GetKeybindConflictPolicy()=="Reject" and not Library:SetKeybindConflictPolicy("Reject")); assert(Library:SetKeybindConflictPolicy("Replace")) end)
    Test("Invalid policy preserves prior value",function() Library:SetKeybindConflictPolicy("Reject"); Reject(function() Library:SetKeybindConflictPolicy("Other") end); assert(Library:GetKeybindConflictPolicy()=="Reject") end)
    Test("Empty library registry",function() assert(Library:GetKeybindCount()==0 and #Library:GetKeybinds()==0 and #Library:GetKeybindConflicts()==0) end)
    Test("Window toggle entry",function() local W=New(); local B=Library:GetKeybinds()[1]; assert(Library:GetKeybindCount()==1 and B.Kind=="WindowToggle" and B.Object==W and B.Window==W and B.Key==K.RightShift) end)
    Test("Window includes component and unbound rows",function() local W,S=New(); local A=Bind(S,"A",K.E); local B=Bind(S,"B"); assert(W:GetKeybindCount()==3 and Library:GetKeybindCount()==3 and Find(W:GetKeybinds(),B).Key==nil and Find(W:GetKeybinds(),A).Kind=="Component") end)
    Test("Window scope isolation",function() local W,S=New(); local B,T=New({ToggleKey=K.Q}); local A=Bind(S,"A",K.E); local C=Bind(T,"C",K.E); assert(W:GetKeybindCount()==2 and not Find(W:GetKeybinds(),C) and Find(B:GetKeybinds(),C) and Library:GetKeybindCount()==4) end)
    Test("Queries by key",function() local W,S=New(); local A=Bind(S,"A",K.E); assert(#Library:GetKeybindsForKey(K.E)==1 and Library:GetKeybindsForKey(K.E)[1].Object==A and #Library:GetKeybindsForKey(K.Q)==0) end)
    Test("Nil query empty",function() local W,S=New(); Bind(S,"A"); assert(#Library:GetKeybindsForKey(nil)==0 and not Library:HasKeybindConflict(nil)) end)
    Test("Invalid key query rejected",function() Reject(function() Library:GetKeybindsForKey(K.Unknown) end); Reject(function() Library:HasKeybindConflict("E") end) end)
    Test("Unique component no conflict",function() local W,S=New(); local A=Bind(S,"A",K.E); assert(not A:HasConflict() and #A:GetConflicts()==0 and not Library:HasKeybindConflict(K.E)) end)
    Test("Conflict queries exclude self",function() local W,S=New(); local A=Bind(S,"A",K.E); local B=Bind(S,"B",K.E); assert(A:HasConflict() and B:HasConflict() and A:GetConflicts()[1].Object==B and #A:GetConflicts()==1) end)
    Test("Component window conflict",function() local W,S=New(); local A=Bind(S,"A",K.RightShift); assert(A:HasConflict() and A:GetConflicts()[1].Object==W and Library:HasKeybindConflict(K.RightShift)) end)
    Test("Conflict groups",function() local W,S=New(); Bind(S,"A",K.E); Bind(S,"B",K.E); Bind(S,"C",K.RightShift); local G=Library:GetKeybindConflicts(); assert(#G==2 and G[1].Key==K.RightShift and #G[1].Bindings==2 and G[2].Key==K.E) end)
    Test("Snapshot isolation",function() local W,S=New(); local A=Bind(S,"A",K.RightShift); local E=Library:GetKeybinds(); E[1].Key=K.Q; table.clear(E); local G=Library:GetKeybindConflicts(); table.clear(G[1].Bindings); local C=A:GetConflicts(); C[1].Name="Wrong"; assert(Library:GetKeybindCount()==2 and A:HasConflict() and A:GetConflicts()[1].Name~="Wrong") end)
    Test("Rename and rebind reflected",function() local W,S=New(); local A=Bind(S,"A",K.E); A:SetName("Updated"); A:SetValue(K.Q); W:SetTitle("Updated window"); assert(Find(Library:GetKeybinds(),A).Name=="Updated" and Find(Library:GetKeybinds(),W).Name=="Updated window" and #Library:GetKeybindsForKey(K.E)==0) end)
    Test("Clear updates conflict query",function() local W,S=New(); local A=Bind(S,"A",K.E); local B=Bind(S,"B",K.E); B:Clear(); assert(not A:HasConflict() and not B:HasConflict() and not Library:HasKeybindConflict(K.E)) end)
    Test("Reject via public policy",function() local W,S=New(); local A=Bind(S,"A",K.E); local B=Bind(S,"B",K.Q); Library:SetKeybindConflictPolicy("Reject"); assert(not B:SetValue(K.E) and B:GetValue()==K.Q) end)
    Test("Reject constructor via public policy",function() local W,S=New(); Bind(S,"A",K.E); Library:SetKeybindConflictPolicy("Reject"); Reject(function() Bind(S,"B",K.E) end); assert(W:GetKeybindCount()==2) end)
    Test("Replace via public policy",function() local W,S=New(); local A=Bind(S,"A",K.E); local B=Bind(S,"B",K.Q); Library:SetKeybindConflictPolicy("Replace"); assert(B:SetValue(K.E) and A:GetValue()==nil and not Library:HasKeybindConflict(K.E)) end)
    Test("Protected window toggle",function() local W,S=New(); local A=Bind(S,"A",K.Q); Library:SetKeybindConflictPolicy("Replace"); assert(not A:SetValue(K.RightShift) and W:GetToggleKey()==K.RightShift) end)
    Test("Changing policy preserves existing assignments",function() local W,S=New(); local A=Bind(S,"A",K.E); local B=Bind(S,"B",K.E); Library:SetKeybindConflictPolicy("Reject"); assert(A:HasConflict() and B:HasConflict()) end)
    Test("Policy persists across DestroyAll",function() local W,S=New(); Bind(S,"A",K.E); Library:SetKeybindConflictPolicy("Replace"); Library:DestroyAll(); assert(Library:GetKeybindConflictPolicy()=="Replace" and Library:GetKeybindCount()==0); New(); assert(Library:GetKeybindCount()==1) end)
    Test("Window hiding preserves registry",function() local W,S=New(); Bind(S,"A",K.E); W:Hide(); assert(W:GetKeybindCount()==2 and Library:GetKeybindCount()==2) end)
    Test("Disabled and hidden component reserves key",function() local W,S=New(); local A=Bind(S,"A",K.E); local B=Bind(S,"B",K.E); A:SetVisible(false); B:SetEnabled(false); assert(A:HasConflict() and B:HasConflict()) end)
    Test("Destroyed component queries empty",function() local W,S=New(); local A=Bind(S,"A",K.E); Bind(S,"B",K.E); A:Destroy(); assert(not A:HasConflict() and #A:GetConflicts()==0 and Library:GetKeybindCount()==2) end)
    Test("Destroyed window queries empty",function() local W,S=New(); Bind(S,"A",K.E); W:Close(); assert(W:GetKeybindCount()==0 and #W:GetKeybinds()==0 and Library:GetKeybindCount()==0) end)
    Test("External root destruction cleans registry",function() local W,S=New(); local A=Bind(S,"A",K.E); A.Root:Destroy(); task.wait(); assert(A:IsDestroyed() and W:GetKeybindCount()==1) end)
    Test("Window runtime key update visible",function() local W=New(); W:SetToggleKey(K.Q); assert(#Library:GetKeybindsForKey(K.RightShift)==0 and Library:GetKeybindsForKey(K.Q)[1].Object==W); W:SetToggleKey(nil); assert(W:GetKeybindCount()==1 and #Library:GetKeybindsForKey(K.Q)==0) end)
    Test("DestroyAll cleans all bindings and conflicts",function() local W,S=New(); local B,T=New(); Bind(S,"A",K.E); Bind(T,"B",K.E); Library:DestroyAll(); assert(Library:GetKeybindCount()==0 and #Library:GetKeybindConflicts()==0) end)
end
