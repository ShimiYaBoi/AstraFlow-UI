-- Permanent regression suite | Stage 11.2.5
return function(Context)
    local L=Context.Library
    local V=Vector2.new
    local A,B={},{}
    local Origin=V(100,100)
    local Policy=L:GetKeybindConflictPolicy()
    local function Clear() L:DestroyAll(); L:SetKeybindConflictPolicy("Allow"); task.wait() end
    local function New(Config,View,Pos)
        local W=L:CreateWindow(Config or {Size=V(600,400),MinSize=V(400,300),MaxSize=V(800,600)})
        W._viewport=function() return View or V(1200,900) end
        local P=Pos or V(100,100)
        W.Root.Position=UDim2.fromOffset(P.X,P.Y)
        W:_rememberNormal()
        return W
    end
    local function Size(W,X,Y)
        assert(W:GetSize()==V(X,Y), "Unexpected actual size: "..tostring(W:GetSize()))
        assert(W.Root.Size==UDim2.fromOffset(X,Y))
    end
    local function Normal(W,X,Y)
        assert(W:GetNormalSize()==V(X,Y), "Unexpected saved normal size: "..tostring(W:GetNormalSize()))
    end
    local function WaitSize(W,X,Y)
        local Deadline=os.clock()+3
        repeat task.wait() until W:GetSize()==V(X,Y) or os.clock()>=Deadline
        Size(W,X,Y)
    end
    local function Bounds(W,Min,Max)
        local M,X=W:GetSizeConstraints()
        assert(M==Min and X==Max,"Incorrect constraint tuple")
        assert(W:GetMinSize()==Min and W:GetMaxSize()==Max,"Incorrect individual getters")
    end
    local function Reject(W,F,Field)
        local M,X=W:GetSizeConstraints()
        local S,N,P=W:GetSize(),W:GetNormalSize(),W.Root.Position
        local Ok,Err=pcall(F)
        assert(not Ok and string.find(tostring(Err),Field,1,true),"Expected validation failure: "..tostring(Err))
        Bounds(W,M,X)
        assert(W:GetSize()==S and W:GetNormalSize()==N and W.Root.Position==P,"Invalid setter changed geometry")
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
    Test("Default constraints",function() local W=New({}); Bounds(W,V(430,300),nil) end)
    Test("Configured constraints",function() local W=New(); Bounds(W,V(400,300),V(800,600)) end)
    Test("Raise minimum",function() local W=New(); assert(W:SetMinSize(V(700,500))); Bounds(W,V(700,500),V(800,600)); Size(W,700,500); Normal(W,700,500) end)
    Test("Lower minimum does not shrink",function() local W=New(); assert(W:SetMinSize(V(200,150))); Bounds(W,V(200,150),V(800,600)); Size(W,600,400) end)
    Test("Lower maximum",function() local W=New(); assert(W:SetMaxSize(V(500,350))); Bounds(W,V(400,300),V(500,350)); Size(W,500,350); Normal(W,500,350) end)
    Test("Raise maximum does not expand",function() local W=New(); assert(W:SetMaxSize(V(1000,700))); Bounds(W,V(400,300),V(1000,700)); Size(W,600,400) end)
    Test("Clear maximum",function() local W=New(); assert(W:SetMaxSize(nil)); Bounds(W,V(400,300),nil); assert(W:SetSize(V(1000,700))); Size(W,1000,700) end)
    Test("Add maximum to unbounded window",function() local W=New({Size=V(680,440)}); assert(W:SetMaxSize(V(500,350))); Bounds(W,V(430,300),V(500,350)); Size(W,500,350) end)
    Test("Atomic update crosses old maximum",function() local W=New(); assert(W:SetSizeConstraints(V(900,650),V(1000,800))); Bounds(W,V(900,650),V(1000,800)); Size(W,900,650) end)
    Test("Atomic update below old minimum",function() local W=New(); assert(W:SetSizeConstraints(V(200,150),V(300,200))); Bounds(W,V(200,150),V(300,200)); Size(W,300,200) end)
    Test("Atomic mixed axis limits",function() local W=New(); assert(W:SetSizeConstraints(V(650,250),V(900,350))); Bounds(W,V(650,250),V(900,350)); Size(W,650,350) end)
    Test("Atomic clear maximum",function() local W=New(); assert(W:SetSizeConstraints(V(850,650),nil)); Bounds(W,V(850,650),nil); Size(W,850,650) end)
    Test("Fixed size",function() local W=New(); assert(W:SetSizeConstraints(V(500,350),V(500,350))); Size(W,500,350); assert(not W:SetSize(V(1000,100))); Bounds(W,V(500,350),V(500,350)) end)
    Test("Unchanged bounds return false",function() local W=New(); assert(not W:SetMinSize(V(400,300)) and not W:SetMaxSize(V(800,600)) and not W:SetSizeConstraints(V(400,300),V(800,600))); Size(W,600,400) end)
    Test("Already unbounded is unchanged",function() local W=New({}); assert(not W:SetMaxSize(nil)); Bounds(W,V(430,300),nil) end)
    Test("Reject nil minimum",function() local W=New(); Reject(W,function() W:SetMinSize(nil) end,"MinSize") end)
    Test("Reject minimum string",function() local W=New(); Reject(W,function() W:SetMinSize("400,300") end,"MinSize") end)
    Test("Reject maximum false",function() local W=New(); Reject(W,function() W:SetMaxSize(false) end,"MaxSize") end)
    Test("Reject zero minimum",function() local W=New(); Reject(W,function() W:SetMinSize(V(0,300)) end,"MinSize") end)
    Test("Reject negative maximum",function() local W=New(); Reject(W,function() W:SetMaxSize(V(800,-5)) end,"MaxSize") end)
    Test("Reject infinite maximum",function() local W=New(); Reject(W,function() W:SetMaxSize(V(800,math.huge)) end,"MaxSize") end)
    Test("Reject NaN minimum",function() local W=New(); Reject(W,function() W:SetMinSize(V(0/0,300)) end,"MinSize") end)
    Test("Reject minimum above maximum",function() local W=New(); Reject(W,function() W:SetMinSize(V(801,300)) end,"MaxSize") end)
    Test("Reject maximum below minimum",function() local W=New(); Reject(W,function() W:SetMaxSize(V(800,299)) end,"MaxSize") end)
    Test("Reject invalid atomic pair",function() local W=New(); Reject(W,function() W:SetSizeConstraints(V(200,450),V(900,449)) end,"MaxSize") end)
    Test("Reject invalid second argument atomically",function() local W=New(); Reject(W,function() W:SetSizeConstraints(V(500,350),"900,700") end,"MaxSize") end)
    Test("Viewport priority retains configured bounds",function() local W=New(nil,V(350,250)); assert(W:SetMinSize(V(500,350))); Bounds(W,V(500,350),V(800,600)); Size(W,350,250); Normal(W,350,250) end)
    Test("Programmatic size uses updated limits",function() local W=New(); assert(W:SetSizeConstraints(V(500,350),V(700,500))); assert(W:SetSize(V(200,800))); Size(W,500,500); Normal(W,500,500) end)
    Test("Independent window constraints",function() local W=New(); local X=New(); assert(W:SetSizeConstraints(V(500,350),nil)); Bounds(X,V(400,300),V(800,600)); Size(X,600,400) end)
    Test("Closed setters inert",function() local W=New(); W:Close(); assert(not W:SetMinSize(nil) and not W:SetMaxSize(false) and not W:SetSizeConstraints(nil,nil)); Bounds(W,V(400,300),V(800,600)); assert(L:GetWindowCount()==0) end)
end
