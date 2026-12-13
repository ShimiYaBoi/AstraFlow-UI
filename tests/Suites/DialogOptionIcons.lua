-- Permanent regression suite | Stage 10.6.6
return function(Context)
    local L=Context.Library
    local PreviousPolicy=L:GetKeybindConflictPolicy()
    local function ClearCase()
        L:DestroyAll()
        L:SetKeybindConflictPolicy("Allow")
        task.wait()
    end
    Context:Defer(function()
        local Ok,Problem=xpcall(ClearCase,debug.traceback)
        L:SetKeybindConflictPolicy(PreviousPolicy)
        if not Ok then error(Problem,0) end
    end)
    local function New(Multi)
        local W=L:CreateWindow({Title="Option icons"})
        local D=W:Dialog({Style="Options",Title="Select",Options={"Alpha","Beta","Gamma"},Multi=Multi,Default=if Multi then {"Alpha"} else "Alpha"})
        local R=D._visuals.OptionRows
        return W,D,R
    end
    local function Icon(R) return R:FindFirstChild("SelectionIcon") end
    local function Signature(R)
        local I=Icon(R)
        assert(I and I:IsA("ImageLabel") and I.Visible and I.Image~="" and I.ImageRectSize.X>0)
        return I.Image..tostring(I.ImageRectOffset)
    end
    local function Test(Name,F)
        Context:Test(Name,function()
            ClearCase()
            local Ok,Err=xpcall(F,debug.traceback)
            local Cleaned,Problem=xpcall(ClearCase,debug.traceback)
            if not Ok then error(Err,0) end
            if not Cleaned then error(Problem,0) end
        end)
    end
    Test("Single icons render",function() local W,D,R=New(false); assert(Signature(R[1])~=Signature(R[2]) and Signature(R[2])==Signature(R[3])) end)
    Test("Multi icons render",function() local W,D,R=New(true); assert(Signature(R[1])~=Signature(R[2]) and Signature(R[2])==Signature(R[3])) end)
    Test("No text glyphs",function() local W,D,R=New(true); assert(R[1].Text=="" and R[1].Label.Text=="Alpha" and R[2].Label.Text=="Beta") end)
    Test("Single selection switches",function() local W,D,R=New(false); local A,B=Signature(R[1]),Signature(R[2]); assert(D:SetValue("Beta")); assert(Signature(R[1])==B and Signature(R[2])==A) end)
    Test("Multi selection adds",function() local W,D,R=New(true); assert(D:SetValue({"Alpha","Beta"})); assert(Signature(R[1])==Signature(R[2]) and Signature(R[3])~=Signature(R[1])) end)
    Test("Multi selection removes",function() local W,D,R=New(true); assert(D:SetValue({"Beta"})); assert(Signature(R[1])==Signature(R[3]) and Signature(R[2])~=Signature(R[1])) end)
    Test("Clear selection",function() local W,D,R=New(true); D:ClearValue(); assert(Signature(R[1])==Signature(R[2]) and #D:GetValue()==0) end)
    Test("Reset selection",function() local W,D,R=New(false); D:SetValue("Beta"); D:ResetValue(); assert(D:GetValue()=="Alpha" and Signature(R[1])~=Signature(R[2])) end)
    Test("Accent propagation",function() local W,D,R=New(true); W:SetAccent(Color3.fromRGB(25,190,100)); assert(Icon(R[1]).ImageColor3==W:GetPalette().Accent and R[1].Label.TextColor3==W:GetPalette().Accent) end)
    Test("Theme propagation",function() local W,D,R=New(false); local A=Signature(R[1]); W:SetTheme("Light"); assert(Icon(R[2]).ImageColor3==W:GetPalette().Muted and Signature(R[1])==A) end)
end
