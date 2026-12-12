-- Stage 10.4.7 | Permanent regression: ColorPickerIntegration
return function(Context)
    local L=Context.Library
    local function Clear()
        L:DestroyAll()
        L:ClearNotifications()
        task.wait()
    end
    Context:Defer(Clear)
    local Red, Blue, White=Color3.new(1,0,0),Color3.new(0,0,1),Color3.new(1,1,1)
    local function New()
        local W=L:CreateWindow({Title="Color API"})
        local T=W:CreateTab({Name="Main"})
        local S=T:CreateSection({Name="Colors"})
        W:SelectTab(T)
        return W,T,S
    end
    local function Picker(S,C) return S:CreateColorPicker(C or {Name="Color"}) end
    local function Reject(F) assert(not pcall(F),"Expected validation failure") end
    local function Test(Name,F)
        Context:Test(Name,function()
            Clear()
            local Ok,Err=xpcall(F,debug.traceback)
            local Clean,Problem=xpcall(Clear,debug.traceback)
            if not Ok then error(Err,0) end
            if not Clean then error(Problem,0) end
        end)
    end
    Test("Full configuration",function() local W,T,S=New(); local P=Picker(S,{Name="Accent",Description="Details",Icon="palette",Default=Red,Visible=false,Enabled=false}); assert(P:GetName()=="Accent" and P.Description=="Details" and P.Icon=="palette" and P:GetValue()==Red and not P:IsVisible() and not P:IsEnabled()) end)
    Test("Alias and factory parity",function() local W,T,S=New(); local A=Picker(S); local B=S:ColorPicker({Name="Alias"}); assert(A:GetType()==B:GetType() and S:GetComponentCount()==2) end)
    Test("Config validation atomic",function() local W,T,S=New(); for _,C in {{Name=""},{Name="X",Default=12},{Name="X",Enabled=1},{Name="X",Callback=true}} do Reject(function() Picker(S,C) end) end; assert(S:GetComponentCount()==0) end)
    Test("Public conversion getters",function() local W,T,S=New(); local P=Picker(S); P:SetRGB(255,0,0); local R,G,B=P:GetRGB(); local H,A,V=P:GetHSV(); assert(R==255 and G==0 and B==0 and math.min(math.abs(H),math.abs(H-1))<.00001 and math.abs(A-1)<.00001 and math.abs(V-1)<.00001 and P:GetHex()=="#FF0000") end)
    Test("Setters preserve default",function() local W,T,S=New(); local P=Picker(S,{Name="C",Default=Blue}); P:SetValue(Red); P:SetRGB(1,2,3); P:SetHex("FFFFFF"); P:SetHSV(0,1,1); assert(P:GetDefault()==Blue and P:Reset() and P:GetValue()==Blue) end)
    Test("Invalid setters atomic",function() local W,T,S=New(); local P=Picker(S); Reject(function() P:SetValue("bad") end); Reject(function() P:SetRGB(256,0,0) end); Reject(function() P:SetHSV(2,1,1) end); Reject(function() P:SetHex("bad") end); Reject(function() P:SetValue(Red,1) end); assert(P:GetValue()==White) end)
    Test("Silent all methods",function() local W,T,S=New(); local N=0; local P=Picker(S,{Name="C",Callback=function() N+=1 end}); P:SetValue(Red,true); P:SetRGB(1,2,3,true); P:SetHSV(0,1,1,true); P:SetHex("0000FF",true); P:Reset(true); assert(N==0 and P:GetValue()==White) end)
    Test("Callback replacement",function() local W,T,S=New(); local P=Picker(S); local N=0; P:SetCallback(function() N+=1 end); P:SetValue(Red); P:SetCallback(nil); P:SetValue(Blue); assert(N==1) end)
    Test("Callback error contained",function() local W,T,S=New(); local P=Picker(S,{Name="C",Callback=function() error("Expected test warning") end}); assert(P:SetValue(Red) and P:GetValue()==Red) end)
    Test("Callback may destroy picker",function() local W,T,S=New(); local P=Picker(S); P:SetCallback(function() P:Destroy() end); assert(P:SetValue(Red) and P:IsDestroyed() and S:GetComponentCount()==0) end)
    Test("Programmatic update disabled",function() local W,T,S=New(); local P=Picker(S,{Name="C",Enabled=false}); assert(P:SetValue(Red) and P:GetValue()==Red and not P:Open()) end)
    Test("Programmatic update hidden",function() local W,T,S=New(); local P=Picker(S,{Name="C",Visible=false}); assert(P:SetHex("FF0000") and not P:Open()) end)
    Test("Metadata setters",function() local W,T,S=New(); local P=Picker(S); P:SetName("New"); P:SetDescription("Info"); P:SetIcon("palette"); assert(S:GetComponent("New")==P and P.Description=="Info" and P.Icon=="palette"); P:SetDescription(nil); P:SetIcon(nil); assert(P.Description==nil and P.Icon==nil) end)
    Test("Independent same section",function() local W,T,S=New(); local A=Picker(S); local B=Picker(S,{Name="B"}); A:Open(); B:Open(); A:SetValue(Red); assert(A:IsOpen() and B:IsOpen() and B:GetValue()==White) end)
    Test("Independent sections",function() local W,T,S=New(); local A=Picker(S); local B=Picker(T:CreateSection({Name="Other"})); A:SetValue(Red); assert(B:GetValue()==White) end)
    Test("Tab switch closes panel",function() local W,T,S=New(); local P=Picker(S); local Other=W:CreateTab({Name="Other"}); P:Open(); W:SelectTab(Other); task.wait(.2); assert(not P:IsOpen() and not P:Open()); W:SelectTab(T); task.wait(.2); assert(P:Open()) end)
    Test("Independent windows",function() local W,T,S=New(); local X,Y,Z=New(); local A=Picker(S); local B=Picker(Z); A:SetValue(Red); B:SetValue(Blue); W:Close(); assert(A:IsDestroyed() and not B:IsDestroyed() and B:GetValue()==Blue) end)
    Test("Remove by name",function() local W,T,S=New(); local P=Picker(S); assert(S:RemoveComponent("Color") and P:IsDestroyed() and S:GetComponentCount()==0) end)
    Test("Remove by object",function() local W,T,S=New(); local P=Picker(S); assert(S:RemoveComponent(P) and not S:RemoveComponent(P)) end)
    Test("Clear components",function() local W,T,S=New(); local P=Picker(S); local Q=Picker(S,{Name="Q"}); S:ClearComponents(); assert(P:IsDestroyed() and Q:IsDestroyed() and S:GetComponentCount()==0) end)
    Test("Remove section",function() local W,T,S=New(); local P=Picker(S); assert(T:RemoveSection(S) and P:IsDestroyed()) end)
    Test("Remove tab",function() local W,T,S=New(); local P=Picker(S); assert(W:RemoveTab(T) and P:IsDestroyed()) end)
    Test("Destroy all",function() local W,T,S=New(); local P=Picker(S); L:DestroyAll(); assert(P:IsDestroyed() and L:GetWindowCount()==0) end)
    Test("Destroyed object inert",function() local W,T,S=New(); local P=Picker(S); P:Destroy(); assert(not P:Open() and not P:Toggle() and not P:Reset() and not P:SetRGB(1,2,3) and P:GetValue()==White) end)
    Test("Theme and accent propagation",function() local W,T,S=New(); local P=Picker(S,{Name="C",Icon="palette",Default=Red}); W:SetTheme("Light"); W:SetAccent(Blue); task.wait(.4); assert(P:GetPalette().Accent==Blue and P.Root.Header.Icon.ImageColor3==Blue and P:GetValue()==Red) end)
    Test("Keybind registry unchanged",function() local W,T,S=New(); local N=L:GetKeybindCount(); local P=Picker(S); S:CreateKeybind({Name="Bind",Default=Enum.KeyCode.F}); assert(L:GetKeybindCount()==N+1); P:Destroy(); assert(L:GetKeybindCount()==N+1) end)
    Test("Notification coexistence",function() local W,T,S=New(); local P=Picker(S); P:Open(); L:Notify({Title="Color",Description="Test"}); assert(P:IsOpen() and P:SetValue(Red)) end)
    Test("Modal blocks opening and edit",function() local W,T,S=New(); local P=Picker(S); local Q=Picker(S,{Name="Q"}); P:Open(); local D=W:Dialog({Title="Modal"}); assert(not Q:Open() and not P:_commitColorField("Hex","FF0000") and P:GetValue()==White); D:Destroy(); task.wait(.2); assert(Q:Open()) end)
    Test("Modal cancels drag",function() local W,T,S=New(); local P=Picker(S); P:Open(); task.wait(.4); local F=P.Root.Panel.Hue; assert(P:_beginColorDrag("Hue",{},false,F.AbsolutePosition+F.AbsoluteSize*.5)); W:Dialog({Title="Modal"}); task.wait(.2); assert(not P:_isColorDragging()) end)
    Test("Recreate after destruction",function() local W,T,S=New(); local P=Picker(S); P:Destroy(); local Q=Picker(S); assert(Q~=P and Q:Open() and Q:SetValue(Red)) end)
end
