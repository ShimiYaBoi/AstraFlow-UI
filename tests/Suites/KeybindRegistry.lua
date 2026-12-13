-- Stage 10.3.7 | Permanent regression: KeybindRegistry
return function(Context)
    local Library=Context.Library
    local AF=game:GetService("ReplicatedStorage"):WaitForChild("AstralFlow")
    local M=require(AF.Core.KeybindManager)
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
    local function State() return M._getState() end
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
    local function Find(Objects,Object)
        for _,Entry in Objects do if Entry.Object==Object then return Entry end end
    end
    Test("Empty registry",function() assert(#M._getBindings()==0 and #M._getConflicts()==0) end)
    Test("Window toggle registered",function() local W=New(); local E=M._getBindings()[1]; assert(E.Kind=="WindowToggle" and E.Object==W and E.Window==W and E.Key==K.RightShift) end)
    Test("Component registered with owner",function() local W,S=New(); local A=Bind(S,"Sprint",K.E); local E=Find(M._getBindings(),A); assert(E.Kind=="Component" and E.Window==W and E.Name=="Sprint" and E.Key==K.E) end)
    Test("Unbound row listed but not conflicting",function() local W,S=New(); local A=Bind(S,"A"); local B=Bind(S,"B"); assert(#M._getBindings()==3 and Find(M._getBindings(),A).Key==nil and #M._getBindingsForKey(nil)==0 and not M._hasConflict(nil)) end)
    Test("Unique key not conflicting",function() local W,S=New(); Bind(S,"A",K.E); assert(#M._getBindingsForKey(K.E)==1 and not M._hasConflict(K.E)) end)
    Test("Component duplicate detected",function() local W,S=New(); local A=Bind(S,"A",K.E); local B=Bind(S,"B",K.E); assert(M._hasConflict(K.E) and #M._getBindingsForKey(K.E)==2 and #M._getConflictsForBinding(A)==1 and M._getConflictsForBinding(A)[1].Object==B) end)
    Test("Window and component conflict",function() local W,S=New(); local A=Bind(S,"A",K.RightShift); assert(M._hasConflict(K.RightShift) and M._getConflictsForBinding(A)[1].Object==W) end)
    Test("Multiple windows share default key",function() local W=New(); local B=New(); assert(M._hasConflict(K.RightShift) and #M._getBindingsForKey(K.RightShift)==2) end)
    Test("Cross-window component conflict",function() local W,S=New({ToggleKey=K.Q}); local B,T=New({ToggleKey=K.Insert}); local A=Bind(S,"A",K.E); local C=Bind(T,"C",K.E); assert(M._getConflictsForBinding(A)[1].Window==B and M._getConflictsForBinding(C)[1].Window==W) end)
    Test("Exclude requesting object",function() local W,S=New(); local A=Bind(S,"A",K.E); local B=Bind(S,"B",K.E); assert(#M._getBindingsForKey(K.E,A)==1 and M._getBindingsForKey(K.E,A)[1].Object==B) end)
    Test("Runtime set updates query",function() local W,S=New(); local A=Bind(S,"A",K.E); A:SetValue(K.Q); assert(#M._getBindingsForKey(K.E)==0 and Find(M._getBindingsForKey(K.Q),A)) end)
    Test("Silent rebind updates query",function() local W,S=New(); local A=Bind(S,"A",K.E); A:SetValue(K.Q,true); assert(#M._getBindingsForKey(K.E)==0 and #M._getBindingsForKey(K.Q)==1) end)
    Test("Clear and reset update query",function() local W,S=New(); local A=Bind(S,"A",K.E); A:Clear(); assert(#M._getBindingsForKey(K.E)==0); A:Reset(); assert(#M._getBindingsForKey(K.E)==1) end)
    Test("Window rebind updates query",function() local W=New(); W:SetToggleKey(K.Q); assert(#M._getBindingsForKey(K.RightShift)==0 and M._getBindingsForKey(K.Q)[1].Object==W); W:SetToggleKey(nil); assert(#M._getBindingsForKey(K.Q)==0 and #M._getBindings()==1) end)
    Test("Capture updates registry",function() local W,S=New(); local A=Bind(S,"A",K.E); A:StartRecording(); M._dispatchKeyboard(K.Q); assert(#M._getBindingsForKey(K.E)==0 and M._getBindingsForKey(K.Q)[1].Object==A) end)
    Test("Disabled hidden rows reserve key",function() local W,S=New(); local A=Bind(S,"A",K.E); local B=Bind(S,"B",K.E); A:SetEnabled(false); B:SetVisible(false); W:Hide(); assert(M._hasConflict(K.E) and #M._getBindingsForKey(K.E)==2) end)
    Test("Rename reflected immediately",function() local W,S=New(); local A=Bind(S,"A",K.E); A:SetName("Updated"); W:SetTitle("New title"); assert(Find(M._getBindings(),A).Name=="Updated" and Find(M._getBindings(),W).Name=="New title") end)
    Test("Window-scoped registry",function() local W,S=New(); local B,T=New(); local A=Bind(S,"A",K.E); Bind(T,"B",K.E); local E=M._getWindowBindings(W); assert(#E==2 and Find(E,A) and Find(E,W)) end)
    Test("Component destruction removes conflict",function() local W,S=New(); local A=Bind(S,"A",K.E); local B=Bind(S,"B",K.E); A:Destroy(); assert(not M._hasConflict(K.E) and #M._getConflictsForBinding(A)==0 and #M._getBindings()==2) end)
    Test("Window close removes all owned bindings",function() local W,S=New(); Bind(S,"A",K.E); W:Hide(); W:Close(); assert(#M._getBindings()==0 and #M._getWindowBindings(W)==0) end)
    Test("DestroyAll clears registry",function() local W,S=New(); Bind(S,"A",K.E); New(); Clear(); assert(#M._getBindings()==0 and #M._getConflicts()==0) end)
    Test("Conflict groups contain only duplicate keys",function() local W,S=New(); Bind(S,"A",K.E); Bind(S,"B",K.E); Bind(S,"C",K.Q); Bind(S,"D",K.Q); local G=M._getConflicts(); assert(#G==2 and G[1].Key==K.E and #G[1].Bindings==2 and G[2].Key==K.Q) end)
    Test("Snapshots cannot alter registry",function() local W,S=New(); local A=Bind(S,"A",K.RightShift); local G=M._getConflicts(); G[1].Bindings[1].Key=K.Q; table.clear(G[1].Bindings); local E=M._getBindings(); E[1].Name="Wrong"; table.clear(E); assert(M._hasConflict(K.RightShift) and #M._getBindings()==2 and Find(M._getBindings(),A).Key==K.RightShift) end)
    Test("Invalid query key rejected",function() assert(not pcall(function() M._getBindingsForKey(K.Unknown) end) and not pcall(function() M._getBindingsForKey("E") end)) end)
    Test("Duplicate assignment activation unchanged",function() local W,S=New(); local N=0; S:CreateKeybind({Name="A",Default=K.E,Callback=function() N+=1 end}); S:CreateKeybind({Name="B",Default=K.E,Callback=function() N+=1 end}); assert(M._hasConflict(K.E) and M._dispatchKeyboard(K.E) and N==2) end)
end
