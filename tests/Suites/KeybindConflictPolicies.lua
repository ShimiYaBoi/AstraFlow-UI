-- Stage 10.3.7 | Permanent regression: KeybindConflictPolicies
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
    local function Bind(S,Name,Key,Fn) return S:CreateKeybind({Name=Name,Default=Key,OnChanged=Fn}) end
    local function Policy(P) M._setConflictPolicy(P) end
    local function Reject(F) assert(not pcall(F),"Expected rejection") end
    Test("Allow default",function() assert(M._getConflictPolicy()=="Allow") end)
    Test("Policy validation",function() Reject(function() Policy("Other") end); assert(M._getConflictPolicy()=="Allow") end)
    Test("Policy changes are prospective",function() local W,S=New(); local A=Bind(S,"A",K.E); local B=Bind(S,"B",K.E); Policy("Reject"); assert(A:GetValue()==K.E and B:GetValue()==K.E and M._hasConflict(K.E)) end)
    Test("Allow duplicate construction",function() local W,S=New(); Bind(S,"A",K.E); Bind(S,"B",K.E); assert(M._hasConflict(K.E)) end)
    Test("Reject duplicate construction atomic",function() local W,S=New(); local A=Bind(S,"A",K.E); Policy("Reject"); Reject(function() Bind(S,"B",K.E) end); assert(S:GetComponentCount()==1 and A:GetValue()==K.E) end)
    Test("Reject runtime assignment",function() local W,S=New(); local N=0; local A=Bind(S,"A",K.E); local B=Bind(S,"B",K.Q,function() N+=1 end); Policy("Reject"); assert(not B:SetValue(K.E) and B:GetValue()==K.Q and A:GetValue()==K.E and N==0) end)
    Test("Reject capture preserves recording",function() local W,S=New(); local A=Bind(S,"A",K.E); local B=Bind(S,"B",K.Q); Policy("Reject"); B:StartRecording(); M._dispatchKeyboard(K.E); assert(B:IsRecording() and W:IsVisible() and B:GetValue()==K.Q); M._dispatchKeyboard(K.F); assert(not B:IsRecording() and B:GetValue()==K.F) end)
    Test("Reject capture window toggle",function() local W,S=New(); local B=Bind(S,"B",K.Q); Policy("Reject"); B:StartRecording(); M._dispatchKeyboard(K.RightShift); assert(B:IsRecording() and W:IsVisible() and B:GetValue()==K.Q) end)
    Test("Reject reset conflict",function() local W,S=New(); local A=Bind(S,"A",K.E); A:SetValue(K.Q); local B=Bind(S,"B",K.E); Policy("Reject"); assert(not A:Reset() and A:GetValue()==K.Q) end)
    Test("Reject allows clear and free assignment",function() local W,S=New(); local A=Bind(S,"A",K.E); local B=Bind(S,"B",K.Q); Policy("Reject"); assert(A:Clear() and B:SetValue(K.E)) end)
    Test("Reject window constructor duplicate",function() local W=New(); Policy("Reject"); Reject(function() New() end); assert(Library:GetWindowCount()==1 and W:GetToggleKey()==K.RightShift) end)
    Test("Reject window runtime duplicate",function() local W,S=New(); Bind(S,"A",K.E); Policy("Reject"); assert(not W:SetToggleKey(K.E) and W:GetToggleKey()==K.RightShift) end)
    Test("Replace component runtime",function() local W,S=New(); local A=Bind(S,"A",K.E); local B=Bind(S,"B",K.Q); Policy("Replace"); assert(B:SetValue(K.E) and A:GetValue()==nil and B:GetValue()==K.E) end)
    Test("Replace clears all conflicting components",function() local W,S=New(); local A=Bind(S,"A",K.E); local B=Bind(S,"B",K.E); local C=Bind(S,"C",K.Q); Policy("Replace"); assert(C:SetValue(K.E) and A:GetValue()==nil and B:GetValue()==nil and #M._getBindingsForKey(K.E)==1) end)
    Test("Replace protected toggle is atomic",function() local W,S=New(); local A=Bind(S,"A",K.RightShift); local B=Bind(S,"B",K.Q); Policy("Replace"); assert(not B:SetValue(K.RightShift) and A:GetValue()==K.RightShift and B:GetValue()==K.Q and W:GetToggleKey()==K.RightShift) end)
    Test("Replace cannot clear other window",function() local W=New(); local B=New({ToggleKey=K.Q}); Policy("Replace"); assert(not B:SetToggleKey(K.RightShift) and W:GetToggleKey()==K.RightShift and B:GetToggleKey()==K.Q) end)
    Test("Replace window key can clear component",function() local W,S=New(); local A=Bind(S,"A",K.E); Policy("Replace"); assert(W:SetToggleKey(K.E) and A:GetValue()==nil and W:GetToggleKey()==K.E) end)
    Test("Replace callbacks see committed state",function() local W,S=New(); local A,B; local N=0; A=Bind(S,"A",K.E,function(V) assert(V==nil and B:GetValue()==K.E); N+=1 end); B=Bind(S,"B",K.Q); Policy("Replace"); B:SetValue(K.E); assert(N==1) end)
    Test("Silent replacement suppresses callbacks",function() local W,S=New(); local N=0; local A=Bind(S,"A",K.E,function() N+=1 end); local B=Bind(S,"B",K.Q,function() N+=1 end); Policy("Replace"); assert(B:SetValue(K.E,true) and A:GetValue()==nil and N==0) end)
    Test("Replace constructor clears previous row",function() local W,S=New(); local A=Bind(S,"A",K.E); Policy("Replace"); local B=Bind(S,"B",K.E); assert(A:GetValue()==nil and B:GetValue()==K.E and S:GetComponentCount()==2) end)
    Test("Replace constructor rejects protected key",function() local W,S=New(); Policy("Replace"); Reject(function() Bind(S,"A",K.RightShift) end); assert(S:GetComponentCount()==0 and W:GetToggleKey()==K.RightShift) end)
    Test("Replace window constructor clears component",function() local W,S=New(); local A=Bind(S,"A",K.E); Policy("Replace"); local B=New({ToggleKey=K.E}); assert(A:GetValue()==nil and B:GetToggleKey()==K.E) end)
    Test("Replace reset clears competing row",function() local W,S=New(); local A=Bind(S,"A",K.E); A:SetValue(K.Q); local B=Bind(S,"B",K.E); Policy("Replace"); assert(A:Reset() and A:GetValue()==K.E and B:GetValue()==nil) end)
    Test("Replace capture consumes event",function() local W,S=New(); local A=Bind(S,"A",K.E); local B=Bind(S,"B",K.Q); Policy("Replace"); B:StartRecording(); M._dispatchKeyboard(K.E); assert(A:GetValue()==nil and B:GetValue()==K.E and not B:IsRecording()) end)
    Test("Same key no-op under Reject",function() local W,S=New(); local A=Bind(S,"A",K.E); Bind(S,"B",K.E); Policy("Reject"); assert(not A:SetValue(K.E)); A:StartRecording(); M._dispatchKeyboard(K.E); assert(not A:IsRecording() and A:GetValue()==K.E) end)
    Test("Hidden disabled bindings remain protected by Reject",function() local W,S=New(); local A=Bind(S,"A",K.E); local B=Bind(S,"B",K.Q); A:SetEnabled(false); A:SetVisible(false); Policy("Reject"); assert(not B:SetValue(K.E)) end)
    Test("Protected hidden window cannot be replaced",function() local W=New(); local B,T=New({ToggleKey=K.Q}); local A=Bind(T,"A",K.E); W:Hide(); Policy("Replace"); assert(not A:SetValue(K.RightShift) and W:GetToggleKey()==K.RightShift) end)
    Test("Explicit window key clearing allowed",function() local W,S=New(); local A=Bind(S,"A",K.E); Policy("Replace"); assert(W:SetToggleKey(nil) and A:SetValue(K.RightShift)) end)
    Test("Invalid assignment does not clear any key",function() local W,S=New(); local A=Bind(S,"A",K.E); local B=Bind(S,"B",K.Q); Policy("Replace"); Reject(function() B:SetValue(K.Unknown) end); assert(A:GetValue()==K.E and B:GetValue()==K.Q) end)
    Test("Allow still permits duplicates after policy change",function() local W,S=New(); local A=Bind(S,"A",K.E); local B=Bind(S,"B",K.Q); Policy("Reject"); assert(not B:SetValue(K.E)); Policy("Allow"); assert(B:SetValue(K.E) and M._hasConflict(K.E)) end)
end
