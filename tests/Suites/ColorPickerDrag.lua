-- Stage 10.4.7 | Permanent regression: ColorPickerDrag
return function(Context)
    local L=Context.Library
    local W,T,S
    local function Clear()
        L:DestroyAll()
        task.wait()
        W,T,S=nil,nil,nil
    end
    Context:Defer(Clear)
    local Owner,Other={},{}
    local function Near(A,B) assert(math.abs(A-B)<.0001,tostring(A).." ~= "..tostring(B)) end
    local function New(Config)
        local P=S:CreateColorPicker(Config or {Name="Color"})
        P:Open()
        local Deadline=os.clock()+2
        repeat task.wait() until P.Root.Panel.SaturationValue.AbsoluteSize.X>0 and P.Root.Size.Y.Offset==(if P.Description and P.Description~="" then 276 else 260) or os.clock()>=Deadline
        return P
    end
    local function Point(P,K,X,Y)
        local F=if K=="SV" then P.Root.Panel.SaturationValue else P.Root.Panel.Hue
        return F.AbsolutePosition+F.AbsoluteSize*Vector2.new(X,Y)
    end
    local function Begin(P,K,X,Y,Touch) return P:_beginColorDrag(K,Owner,Touch==true,Point(P,K,X,Y)) end
    local function Move(P,K,X,Y) return P:_moveColorDrag(Other,true,Point(P,K,X,Y)) end
    local function HSV(P,H,S,V) local A,B,C=P:GetHSV(); Near(A,H); Near(B,S); Near(C,V) end
    local function Test(Name,F)
        Context:Test(Name,function()
            Clear()
            local Ok,Err=xpcall(function()
                W=L:CreateWindow({Title="Color drag tests"})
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
    Test("SV hitbox",function() local P=New(); assert(P.Root.Panel.SaturationValue.DragHitbox:IsA("TextButton")) end)
    Test("Hue hitbox",function() local P=New(); assert(P.Root.Panel.Hue.DragHitbox:IsA("TextButton")) end)
    Test("SV begin updates",function() local P=New(); P:SetHSV(.3,.2,.4); assert(Begin(P,"SV",.75,.25)); HSV(P,.3,.75,.75) end)
    Test("Hue begin updates",function() local P=New(); P:SetHSV(.3,.2,.4); assert(Begin(P,"Hue",.5,.6)); HSV(P,.6,.2,.4) end)
    Test("SV mouse move",function() local P=New(); Begin(P,"SV",.5,.5); assert(Move(P,"SV",.8,.2)); HSV(P,0,.8,.8) end)
    Test("Hue mouse move",function() local P=New(); Begin(P,"Hue",.5,.5); assert(Move(P,"Hue",.5,.8)); HSV(P,.8,0,1) end)
    Test("Clamp SV top left",function() local P=New(); Begin(P,"SV",.5,.5); Move(P,"SV",-1,-1); HSV(P,0,0,1) end)
    Test("Clamp SV bottom right",function() local P=New(); Begin(P,"SV",.5,.5); Move(P,"SV",2,2); HSV(P,0,1,0) end)
    Test("Clamp hue top",function() local P=New(); Begin(P,"Hue",.5,.5); Move(P,"Hue",.5,-1); HSV(P,0,0,1) end)
    Test("Clamp hue bottom",function() local P=New(); Begin(P,"Hue",.5,.5); Move(P,"Hue",.5,2); HSV(P,1,0,1) end)
    Test("Mouse release",function() local P=New(); Begin(P,"SV",.5,.5); assert(P:_endColorDrag(Other,true) and not P:_isColorDragging()); assert(not Move(P,"SV",1,1)) end)
    Test("Unrelated release ignored",function() local P=New(); Begin(P,"SV",.5,.5); assert(not P:_endColorDrag(Other,false) and P:_isColorDragging()) end)
    Test("Unrelated movement ignored",function() local P=New(); Begin(P,"SV",.5,.5); assert(not P:_moveColorDrag(Other,false,Point(P,"SV",1,1))); HSV(P,0,.5,.5) end)
    Test("Touch owner movement",function() local P=New(); Begin(P,"SV",.5,.5,true); assert(P:_moveColorDrag(Owner,false,Point(P,"SV",.2,.3))); HSV(P,0,.2,.7) end)
    Test("Other touch ignored",function() local P=New(); Begin(P,"SV",.5,.5,true); assert(not P:_moveColorDrag(Other,false,Point(P,"SV",1,1))); HSV(P,0,.5,.5) end)
    Test("Other touch release ignored",function() local P=New(); Begin(P,"SV",.5,.5,true); assert(not P:_endColorDrag(Other,false) and P:_isColorDragging()) end)
    Test("Touch release",function() local P=New(); Begin(P,"SV",.5,.5,true); assert(P:_endColorDrag(Owner,false) and not P:_isColorDragging()) end)
    Test("Second gesture rejected",function() local P=New(); Begin(P,"SV",.5,.5); assert(not Begin(P,"Hue",.5,.5)) end)
    Test("Other picker cannot capture",function() local P=New(); local Q=New({Name="Other"}); Begin(P,"SV",.5,.5); assert(not Begin(Q,"SV",.5,.5)); P:_endColorDrag(Owner,true); assert(Begin(Q,"SV",.5,.5)) end)
    Test("Collapsed rejects drag",function() local P=New(); P:Close(); assert(not Begin(P,"SV",.5,.5)) end)
    Test("Close cancels",function() local P=New(); Begin(P,"SV",.5,.5); P:Close(); assert(not P:_isColorDragging()) end)
    Test("Disable cancels",function() local P=New(); Begin(P,"SV",.5,.5); P:SetEnabled(false); assert(not P:_isColorDragging() and not Begin(P,"SV",.5,.5)) end)
    Test("Hide cancels",function() local P=New(); Begin(P,"SV",.5,.5); P:SetVisible(false); assert(not P:_isColorDragging()) end)
    Test("Window hide cancels",function() local P=New(); Begin(P,"SV",.5,.5); W:Hide(); task.wait(.1); assert(not P:_isColorDragging()) end)
    Test("Destroy cancels",function() local P=New(); Begin(P,"SV",.5,.5); P:Destroy(); assert(not P:_isColorDragging()); local Q=New(); assert(Begin(Q,"SV",.5,.5)) end)
    Test("Preview live update",function() local P=New(); Begin(P,"SV",1,0); assert(P.Root.Header.Preview.BackgroundColor3==P:GetValue() and P:GetHex()=="#FF0000") end)
    Test("Callback live",function() local N=0; local P=New({Name="Color",Callback=function() N+=1 end}); Begin(P,"SV",1,0); Move(P,"SV",.5,.5); assert(N==2) end)
    Test("Identical coordinate no callback",function() local N=0; local P=New({Name="Color",Callback=function() N+=1 end}); Begin(P,"SV",1,0); Move(P,"SV",1,0); assert(N==1) end)
    Test("Hue preserved at black",function() local P=New(); P:SetHSV(.2,.8,0); Begin(P,"Hue",.5,.7); HSV(P,.7,.8,0); P:_endColorDrag(Owner,true); Begin(P,"SV",.8,0); HSV(P,.7,.8,1) end)
    Test("Scroll state restored",function() local P=New(); local A=P.Root.Parent; while A and not A:IsA("ScrollingFrame") do A=A.Parent end; assert(A,"No scroll ancestor"); local Before=A.ScrollingEnabled; Begin(P,"SV",.5,.5); assert(not A.ScrollingEnabled); P:_endColorDrag(Owner,true); assert(A.ScrollingEnabled==Before) end)
end
