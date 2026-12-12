-- Stage 10.4.7 | Permanent regression: ColorPickerVisual
return function(Context)
    local L=Context.Library
    local W,T,S
    local function Clear()
        L:DestroyAll()
        task.wait()
        W,T,S=nil,nil,nil
    end
    Context:Defer(Clear)
    local Red,Blue,White=Color3.new(1,0,0),Color3.new(0,0,1),Color3.new(1,1,1)
    local function New(C) return S:CreateColorPicker(C or {Name="Color"}) end
    local function Test(Name,F)
        Context:Test(Name,function()
            Clear()
            local Ok,Err=xpcall(function()
                W=L:CreateWindow({Title="ColorPicker tests"})
                T=W:CreateTab({Name="Main"})
                S=T:CreateSection({Name="Colors"})
                W:SelectTab(T)
                F()
            end,debug.traceback)
            local Clean,Problem=xpcall(Clear,debug.traceback)
            if not Ok then error(Err,0) end
            if not Clean then error(Problem,0) end
        end)
    end
    local function Reject(F) assert(not pcall(F),"Expected validation failure") end
    local function Header(P) return P.Root.Header end
    local function Panel(P) return P.Root.Panel end
    Test("Registration",function() local P=New(); assert(S:GetComponent("Color")==P and S:GetComponentCount()==1 and P:GetType()=="ColorPicker") end)
    Test("Alias factory",function() local P=S:ColorPicker({Name="Alias"}); assert(S:GetComponent("Alias")==P) end)
    Test("Default collapsed",function() local P=New(); assert(not P:IsOpen() and P.Root.Size.Y.Offset==42) end)
    Test("Description height",function() local P=New({Name="Color",Description="Details"}); assert(P.Root.Size.Y.Offset==58 and Header(P).Description.Visible) end)
    Test("Default swatch",function() local P=New(); assert(Header(P).Preview.BackgroundColor3==White) end)
    Test("Configured swatch",function() local P=New({Name="Color",Default=Red}); assert(Header(P).Preview.BackgroundColor3==Red) end)
    Test("Open",function() local P=New(); assert(P:Open() and P:IsOpen()); local Deadline=os.clock()+2; repeat task.wait() until P.Root.Size.Y.Offset==260 or os.clock()>=Deadline; assert(P.Root.Size.Y.Offset==260,"Unexpected panel height: "..tostring(P.Root.Size.Y.Offset)) end)
    Test("Close",function() local P=New(); P:Open(); assert(P:Close() and not P:IsOpen()); local Deadline=os.clock()+2; repeat task.wait() until P.Root.Size.Y.Offset==42 or os.clock()>=Deadline; assert(P.Root.Size.Y.Offset==42) end)
    Test("Toggle",function() local P=New(); assert(P:Toggle() and P:IsOpen() and P:Toggle() and not P:IsOpen()) end)
    Test("Idempotent open close",function() local P=New(); assert(not P:Close()); assert(P:Open() and not P:Open()) end)
    Test("Rapid transitions",function() local P=New(); P:Open(); P:Close(); P:Open(); local Deadline=os.clock()+2; repeat task.wait() until P.Root.Size.Y.Offset==260 or os.clock()>=Deadline; assert(P:IsOpen() and P.Root.Size.Y.Offset==260) end)
    Test("RGB fields",function() local P=New(); P:SetRGB(12,34,56); assert(Panel(P).R.Text=="R: 12" and Panel(P).G.Text=="G: 34" and Panel(P).B.Text=="B: 56") end)
    Test("HEX field",function() local P=New(); P:SetHex("#123456"); assert(Panel(P).Hex.Text=="#123456") end)
    Test("HSV markers",function() local P=New(); P:SetHSV(.5,.25,.75); assert(Panel(P).SaturationValue.Marker.Position==UDim2.fromScale(.25,.25) and Panel(P).Hue.Marker.Position==UDim2.fromScale(.5,.5)) end)
    Test("SV hue base",function() local P=New(); P:SetHSV(0,.5,.5); assert(Panel(P).SaturationValue.BackgroundColor3==Red) end)
    Test("Programmatic value",function() local P=New(); assert(P:SetValue(Blue) and P:GetValue()==Blue and Header(P).Preview.BackgroundColor3==Blue) end)
    Test("Reset",function() local P=New({Name="Color",Default=Red}); P:SetValue(Blue); assert(P:Reset() and P:GetValue()==Red and P:GetDefault()==Red) end)
    Test("Callback after visual refresh",function() local P=New(); local Count=0; P:SetCallback(function(C) assert(C==Red and Header(P).Preview.BackgroundColor3==C); Count+=1 end); P:SetValue(Red); assert(Count==1) end)
    Test("Silent update",function() local Count=0; local P=New({Name="Color",Callback=function() Count+=1 end}); P:SetValue(Red,true); assert(Count==0 and Header(P).Preview.BackgroundColor3==Red) end)
    Test("Duplicate callback prevention",function() local Count=0; local P=New({Name="Color",Callback=function() Count+=1 end}); P:SetValue(Red); assert(not P:SetValue(Red) and Count==1) end)
    Test("Rename",function() local P=New(); P:SetName("Renamed"); assert(Header(P).Title.Text=="Renamed" and S:GetComponent("Renamed")==P) end)
    Test("Description update",function() local P=New(); P:SetDescription("New"); assert(Header(P).Description.Visible and P.Root.Size.Y.Offset==58); P:SetDescription(nil); assert(not Header(P).Description.Visible and P.Root.Size.Y.Offset==42) end)
    Test("Icon update",function() local P=New(); P:SetIcon("palette"); assert(Header(P).Icon.Visible); P:SetIcon(nil); assert(not Header(P).Icon.Visible) end)
    Test("Disabled closes",function() local P=New(); P:Open(); P:SetEnabled(false); assert(not P:IsOpen() and not P:Open() and not Header(P).Interactable); P:SetEnabled(true); assert(P:Open()) end)
    Test("Hidden closes",function() local P=New(); P:Open(); P:SetVisible(false); assert(not P:IsOpen() and not P:Open()); P:SetVisible(true); assert(P:Open()) end)
    Test("Window hide closes",function() local P=New(); P:Open(); W:Hide(); task.wait(.5); assert(not P:IsOpen() and not P:Open()); W:Show() end)
    Test("Theme retains color",function() local P=New(); P:SetValue(Red); W:SetTheme("Light"); task.wait(.4); assert(P.Root.BackgroundColor3==P:GetPalette().Input and Header(P).Preview.BackgroundColor3==Red); W:SetTheme("Dark") end)
    Test("Invalid config not registered",function() Reject(function() New({Name="Color",Default="bad"}) end); assert(S:GetComponentCount()==0) end)
    Test("Invalid setter preserves visuals",function() local P=New(); Reject(function() P:SetHex("bad") end); assert(P:GetValue()==White and Header(P).Preview.BackgroundColor3==White) end)
    Test("Destroy open picker",function() local P=New(); P:Open(); P:Destroy(); assert(P:IsDestroyed() and not P:IsOpen() and not P:SetValue(Red) and S:GetComponentCount()==0) end)
end
