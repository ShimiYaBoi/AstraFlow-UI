-- Permanent regression suite | Stage 11.3.6
return function(Context)
    local L=Context.Library
    local RS=game:GetService("ReplicatedStorage")
    local Root=RS:WaitForChild("AstralFlow")
    local E=require(Root.Utilities.TextEntry)
    local V=Vector2.new
    local Policy=L:GetKeybindConflictPolicy()
    local function Clear() L:DestroyAll(); L:SetKeybindConflictPolicy("Allow"); task.wait(); task.wait() end
    local function Wait(F)
        local D=os.clock()+3
        repeat task.wait() until F() or os.clock()>=D
        assert(F(),"Focus or lifecycle transition timed out; use the focused Studio client")
    end
    local function New()
        local W=L:CreateWindow({Size=V(680,500)})
        local T=W:CreateTab({Name="Main"})
        local S=T:CreateSection({Name="Inputs"})
        W:SelectTab(T)
        task.wait()
        return W,T,S
    end
    local function Input(Patch)
        local W,T,S=New()
        local C={Name="Input",Default="old"}
        for K,X in pairs(Patch or {}) do C[K]=X end
        local I=S:CreateInput(C)
        task.wait()
        return W,T,S,I,I.Root.Field.TextBox
    end
    local function Slider()
        local W,T,S=New()
        local X=S:CreateSlider({Name="Slider",Min=0,Max=100,Default=25,Suffix="%"})
        task.wait()
        return W,T,S,X,X.Root.ValueLabel
    end
    local function Color()
        local W,T,S=New()
        local C=S:CreateColorPicker({Name="Color",Default=Color3.fromRGB(10,20,30)})
        assert(C:Open())
        task.wait(.35)
        return W,T,S,C,C.Root.Panel
    end
    local function Dropdown()
        local W,T,S=New()
        local X=S:CreateDropdown({Name="Search",Options={"Apple","Banana","Cherry"},Default="Apple",Searchable=true})
        assert(X:Open()); task.wait(.35)
        return W,T,S,X,X.Root.Panel.SearchBox
    end
    local function Focus(F)
        F:CaptureFocus()
        Wait(function() return F:IsFocused() end)
        task.wait()
    end
    local function Draft(F,Text)
        Focus(F); F.Text=Text; task.wait()
    end
    local function Return(F)
        assert(E.ReturnPressed(F,function() return true end,function() F:ReleaseFocus(false) end))
        Wait(function() return not F:IsFocused() end)
        task.wait()
    end
    local function Mock()
        local F={Focused=true,Calls=0,Submitted=nil}
        function F:IsFocused() return self.Focused end
        function F:ReleaseFocus(Submitted) self.Focused=false; self.Calls+=1; self.Submitted=Submitted end
        return F
    end
    Context:Defer(function()
        local Ok,Problem=xpcall(Clear,debug.traceback)
        L:SetKeybindConflictPolicy(Policy)
        if not Ok then error(Problem,0) end
    end)
    local function Test(Name,F)
        Context:Test(Name,function()
            local Ok,Err=xpcall(function() Clear(); F() end,debug.traceback)
            local Cleaned,Problem=xpcall(Clear,debug.traceback)
            if not Ok then error(Err,0) end
            if not Cleaned then error(Problem,0) end
        end)
    end
    Test("Native return uses submitted focus release",function() local F=Mock(); assert(E.ReturnPressed(F,function() return true end,function() error("unexpected cancel") end)); assert(F.Calls==1 and F.Submitted==true) end)
    Test("Duplicate native return inert",function() local F=Mock(); local function Yes() return true end; assert(E.ReturnPressed(F,Yes,function() end)); assert(not E.ReturnPressed(F,Yes,function() end) and F.Calls==1) end)
    Test("Unfocused native return inert",function() local F=Mock(); F.Focused=false; assert(not E.ReturnPressed(F,function() error("must not check") end,function() error("must not cancel") end)); assert(F.Calls==0) end)
    Test("Ineligible native return cancels instead of submitting",function() local F=Mock(); assert(not E.ReturnPressed(F,function() return false end,function() F:ReleaseFocus(false) end)); assert(F.Calls==1 and F.Submitted==false) end)
    Test("Submit mode native Return",function() local Calls=0; local W,T,S,I,F=Input({Callback=function(Value) assert(Value=="new"); Calls+=1 end}); Draft(F,"new"); Return(F); assert(I:GetValue()=="new" and Calls==1) end)
    Test("Submit mode ordinary blur does not callback",function() local Calls=0; local W,T,S,I,F=Input({Callback=function() Calls+=1 end}); Draft(F,"blur"); F:ReleaseFocus(false); task.wait(); assert(I:GetValue()=="blur" and Calls==0) end)
    Test("FocusLost mode native Return once",function() local Calls=0; local W,T,S,I,F=Input({CallbackMode="FocusLost",Callback=function() Calls+=1 end}); Draft(F,"new"); Return(F); assert(I:GetValue()=="new" and Calls==1) end)
    Test("Changed mode native Return no duplicate",function() local Calls=0; local W,T,S,I,F=Input({CallbackMode="Changed",Callback=function() Calls+=1 end}); Draft(F,"new"); Return(F); assert(I:GetValue()=="new" and Calls==1) end)
    Test("ClearOnSubmit once",function() local Calls=0; local W,T,S,I,F=Input({ClearOnSubmit=true,Callback=function() Calls+=1 end}); Draft(F,"new"); Return(F); assert(I:GetValue()=="" and Calls==1) end)
    Test("Numeric valid submission",function() local W,T,S,I,F=Input({Default="5",Numeric=true}); Draft(F,"12.5"); Return(F); assert(I:GetValue()=="12.5") end)
    Test("Numeric invalid submission preserves value",function() local Calls=0; local W,T,S,I,F=Input({Default="5",Numeric=true,Callback=function() Calls+=1 end}); Draft(F,"abc"); Return(F); assert(I:GetValue()=="5" and Calls==0) end)
    Test("Required input rejects empty submission",function() local Calls=0; local W,T,S,I,F=Input({AllowEmpty=false,Callback=function() Calls+=1 end}); Draft(F,""); Return(F); assert(I:GetValue()=="old" and Calls==0) end)
    Test("Disabled input rejects focus",function() local W,T,S,I=Input(); I:SetEnabled(false); assert(not I:Focus()) end)
    Test("Hidden input rejects focus",function() local W,T,S,I=Input(); I:SetVisible(false); assert(not I:Focus()) end)
    Test("Modal blocks input focus",function() local W,T,S,I=Input(); W:Dialog({Title="Modal"}); assert(not I:Focus()) end)
    Test("Input disable cancels editing",function() local Calls=0; local W,T,S,I,F=Input({CallbackMode="FocusLost",Callback=function() Calls+=1 end}); Draft(F,"draft"); I:SetEnabled(false); Wait(function() return not F:IsFocused() end); assert(I:GetValue()=="old" and Calls==0) end)
    Test("Window hide cancels editing",function() local Calls=0; local W,T,S,I,F=Input({CallbackMode="FocusLost",Callback=function() Calls+=1 end}); Draft(F,"draft"); assert(W:Hide()); Wait(function() return not F:IsFocused() end); assert(I:GetValue()=="old" and Calls==0) end)
    Test("Window minimize releases input focus",function() local W,T,S,I,F=Input(); Draft(F,"draft"); W:Minimize(); Wait(function() return not F:IsFocused() end); assert(I:GetValue()=="old") end)
    Test("Tab switch releases input focus",function() local W,T,S,I,F=Input(); local Other=W:CreateTab({Name="Other"}); Draft(F,"draft"); W:SelectTab(Other); Wait(function() return not F:IsFocused() end); assert(I:GetValue()=="old") end)
    Test("Modal interrupts input without submission",function() local Calls=0; local W,T,S,I,F=Input({CallbackMode="FocusLost",Callback=function() Calls+=1 end}); Draft(F,"draft"); W:Dialog({Title="Modal"}); Wait(function() return not F:IsFocused() end); assert(I:GetValue()=="old" and Calls==0) end)
    Test("Slider Return commits number",function() local W,T,S,X,F=Slider(); Draft(F,"75"); Return(F); assert(X:GetValue()==75) end)
    Test("Slider invalid value restored",function() local W,T,S,X,F=Slider(); Draft(F,"bad"); Return(F); assert(X:GetValue()==25 and string.find(F.Text,"25",1,true)) end)
    Test("Slider hidden cancels editing",function() local W,T,S,X,F=Slider(); Draft(F,"75"); W:Minimize(); Wait(function() return not F:IsFocused() end); assert(X:GetValue()==25) end)
    Test("Color RGB Return commits",function() local W,T,S,C,P=Color(); Draft(P.R,"100"); Return(P.R); local R,G,B=C:GetRGB(); assert(R==100 and G==20 and B==30) end)
    Test("Color HEX Return commits",function() local W,T,S,C,P=Color(); Draft(P.Hex,"#FF00AA"); Return(P.Hex); assert(C:GetHex()=="#FF00AA") end)
    Test("Closing picker cancels draft",function() local W,T,S,C,P=Color(); Draft(P.R,"200"); assert(C:Close()); Wait(function() return not P.R:IsFocused() end); local R=C:GetRGB(); assert(R==10) end)
    Test("Dropdown native Return keeps search and selection",function() local W,T,S,X,F=Dropdown(); Draft(F,"ban"); Return(F); assert(X:IsOpen() and F.Text=="ban" and X:GetValue()=="Apple") end)
    Test("Dropdown close releases search focus",function() local W,T,S,X,F=Dropdown(); Draft(F,"ban"); assert(X:Close()); Wait(function() return not F:IsFocused() end); assert(F.Text=="") end)
    Test("Dialog Return submits once",function() local W=New(); local Calls=0; local D=W:Dialog({Style="Input",Default="old",Callback=function(Value) assert(Value=="new"); Calls+=1 end}); Wait(function() return D:IsVisible() and D._visuals.Input.TextEditable end); local F=D._visuals.Input; Draft(F,"new"); Return(F); Wait(function() return Calls==1 end); assert(Calls==1) end)
    Test("Dialog invalid Return remains open",function() local W=New(); local Calls=0; local D=W:Dialog({Style="Input",Default="old",Required=true,Callback=function() Calls+=1 end}); Wait(function() return D:IsVisible() and D._visuals.Input.TextEditable end); local F=D._visuals.Input; Draft(F,""); Return(F); assert(D:IsVisible() and not D:IsValid() and Calls==0) end)
end
