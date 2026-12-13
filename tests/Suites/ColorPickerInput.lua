-- Stage 10.4.7 | Permanent regression: ColorPickerInput
return function(Context)
    local L=Context.Library
    local W,T,S
    local function Clear()
        L:DestroyAll()
        task.wait()
        W,T,S=nil,nil,nil
    end
    Context:Defer(Clear)
    local function New(C)
        local P=S:CreateColorPicker(C or {Name="Color"})
        P:Open()
        return P
    end
    local function Edit(P,K,V) return P:_commitColorField(K,V) end
    local function Test(Name,F)
        Context:Test(Name,function()
            Clear()
            local Ok,Err=xpcall(function()
                W=L:CreateWindow({Title="Color input tests"})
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
    Test("RGB fields editable",function() local P=New(); for _,K in {"R","G","B"} do local F=P.Root.Panel[K]; assert(F:IsA("TextBox") and F.TextEditable) end end)
    Test("HEX field editable",function() local P=New(); assert(P.Root.Panel.Hex:IsA("TextBox") and P.Root.Panel.Hex.TextEditable) end)
    Test("R commit",function() local P=New(); assert(Edit(P,"R","12") and P:GetHex()=="#0CFFFF") end)
    Test("G commit",function() local P=New(); assert(Edit(P,"G","34") and P:GetHex()=="#FF22FF") end)
    Test("B commit",function() local P=New(); assert(Edit(P,"B","56") and P:GetHex()=="#FFFF38") end)
    Test("RGB zero",function() local P=New(); assert(Edit(P,"R","0") and P:GetHex()=="#00FFFF") end)
    Test("RGB maximum",function() local P=New(); P:SetRGB(0,0,0); assert(Edit(P,"R","255") and P:GetHex()=="#FF0000") end)
    Test("RGB leading zeros",function() local P=New(); assert(Edit(P,"R","007") and P.Root.Panel.R.Text=="R: 7") end)
    Test("RGB trim",function() local P=New(); assert(Edit(P,"R"," 12 ") and P:GetHex()=="#0CFFFF") end)
    Test("RGB invalid text",function() local P=New(); assert(not Edit(P,"R","abc") and P:GetHex()=="#FFFFFF") end)
    Test("RGB invalid decimal",function() local P=New(); assert(not Edit(P,"R","3.5") and P:GetHex()=="#FFFFFF") end)
    Test("RGB invalid negative",function() local P=New(); assert(not Edit(P,"R","-1") and P:GetHex()=="#FFFFFF") end)
    Test("RGB invalid upper bound",function() local P=New(); assert(not Edit(P,"R","256") and P:GetHex()=="#FFFFFF") end)
    Test("RGB empty restores",function() local P=New(); P.Root.Panel.R.Text=""; assert(not Edit(P,"R","") and P.Root.Panel.R.Text=="R: 255") end)
    Test("RGB preserves other channel precision",function() local P=New(); P:SetValue(Color3.new(.11,.22,.33)); local Old=P:GetValue(); Edit(P,"R","99"); assert(P:GetValue().G==Old.G and P:GetValue().B==Old.B) end)
    Test("HEX canonical",function() local P=New(); assert(Edit(P,"Hex","#123456") and P:GetHex()=="#123456") end)
    Test("HEX lowercase",function() local P=New(); assert(Edit(P,"Hex","#aabbcc") and P.Root.Panel.Hex.Text=="#AABBCC") end)
    Test("HEX no hash",function() local P=New(); assert(Edit(P,"Hex","ff0000") and P:GetHex()=="#FF0000") end)
    Test("HEX trim",function() local P=New(); assert(Edit(P,"Hex","  #00ff00  ") and P:GetHex()=="#00FF00") end)
    Test("HEX invalid format restores",function() local P=New(); for _,V in {"#FFF","##FFFFFF","12345678","GGGGGG",""} do P.Root.Panel.Hex.Text=V; assert(not Edit(P,"Hex",V) and P.Root.Panel.Hex.Text=="#FFFFFF") end end)
    Test("Synchronized RGB from HEX",function() local P=New(); Edit(P,"Hex","010203"); assert(P.Root.Panel.R.Text=="R: 1" and P.Root.Panel.G.Text=="G: 2" and P.Root.Panel.B.Text=="B: 3") end)
    Test("Synchronized HSV from RGB",function() local P=New(); P:SetRGB(0,0,0); Edit(P,"G","255"); local H,A,V=P:GetHSV(); assert(math.abs(H-1/3)<.0001 and A==1 and V==1) end)
    Test("Callback on commit",function() local N=0; local P=New({Name="Color",Callback=function() N+=1 end}); Edit(P,"Hex","FF0000"); assert(N==1) end)
    Test("No callback for invalid or unchanged",function() local N=0; local P=New({Name="Color",Callback=function() N+=1 end}); assert(not Edit(P,"R","255") and not Edit(P,"Hex","FFFFFF") and not Edit(P,"R","bad") and N==0) end)
    Test("Unchanged displayed HEX retains precision",function() local P=New(); P:SetValue(Color3.new(.123,.234,.345)); local C=P:GetValue(); assert(not Edit(P,"Hex",P:GetHex()) and P:GetValue()==C) end)
    Test("Closed field rejects",function() local P=New(); P:Close(); assert(not P.Root.Panel.Hex.TextEditable and not Edit(P,"Hex","FF0000")) end)
    Test("Disabled field rejects",function() local P=New(); P:SetEnabled(false); assert(not P.Root.Panel.R.TextEditable and not Edit(P,"R","12")) end)
    Test("Hidden field rejects",function() local P=New(); P:SetVisible(false); assert(not Edit(P,"Hex","FF0000")) end)
    Test("Window hidden rejects",function() local P=New(); W:Hide(); assert(not Edit(P,"Hex","FF0000")) end)
    Test("Destroyed field rejects",function() local P=New(); P:Destroy(); assert(not Edit(P,"Hex","FF0000")) end)
end
