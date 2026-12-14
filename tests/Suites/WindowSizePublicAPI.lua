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
    local function Reject(W,Value)
        local S,N,P=W:GetSize(),W:GetNormalSize(),W.Root.Position
        local Ok,Err=pcall(function() W:SetSize(Value) end)
        assert(not Ok and string.find(tostring(Err),"Size",1,true),"Expected size validation failure")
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
    Test("Initial size getters",function() local W=New(); Size(W,600,400); Normal(W,600,400) end)
    Test("Set size increases dimensions",function() local W=New(); assert(W:SetSize(V(700,500))); Size(W,700,500); Normal(W,700,500) end)
    Test("Set size decreases dimensions",function() local W=New(); assert(W:SetSize(V(500,350))); Size(W,500,350); Normal(W,500,350) end)
    Test("Same size is a no-op",function() local W=New(); assert(not W:SetSize(V(600,400))); Size(W,600,400) end)
    Test("Minimum clamp",function() local W=New(); assert(W:SetSize(V(20,30))); Size(W,400,300); Normal(W,400,300) end)
    Test("Maximum clamp",function() local W=New(); assert(W:SetSize(V(2000,900))); Size(W,800,600); Normal(W,800,600) end)
    Test("Independent axes",function() local W=New(); assert(W:SetSize(V(200,999))); Size(W,400,600); Normal(W,400,600) end)
    Test("Fixed dimensions",function() local W=New({MinSize=V(500,350),MaxSize=V(500,350)}); assert(not W:SetSize(V(800,200))); Size(W,500,350); Normal(W,500,350) end)
    Test("Unbounded maximum",function() local W=New({Size=V(600,400)}); assert(W:SetSize(V(1000,700))); Size(W,1000,700) end)
    Test("Viewport hard upper bound",function() local W=New(nil,V(550,450)); assert(W:SetSize(V(800,600))); Size(W,550,450); Normal(W,550,450); assert(W.Root.Position==UDim2.fromOffset(0,0)) end)
    Test("Viewport below minimum",function() local W=New(nil,V(250,180)); assert(W:SetSize(V(700,500))); Size(W,250,180); Normal(W,250,180); assert(W._minimumSize==V(400,300)) end)
    Test("Position adjusted to fit",function() local W=New(nil,V(1000,800),V(400,400)); assert(W:SetSize(V(800,600))); Size(W,800,600); assert(W.Root.Position==UDim2.fromOffset(200,200)) end)
    Test("Position retained when possible",function() local W=New(); assert(W:SetSize(V(700,500))); assert(W.Root.Position==UDim2.fromOffset(100,100)) end)
    Test("Reject string",function() Reject(New(),"700,500") end)
    Test("Reject nil",function() Reject(New(),nil) end)
    Test("Reject table",function() Reject(New(),{700,500}) end)
    Test("Reject zero",function() Reject(New(),V(0,500)) end)
    Test("Reject negative",function() Reject(New(),V(700,-5)) end)
    Test("Reject infinite",function() Reject(New(),V(math.huge,500)) end)
    Test("Reject NaN",function() Reject(New(),V(700,0/0)) end)
    Test("Independent windows",function() local W=New(); local X=New(); assert(W:SetSize(V(700,500))); Size(X,600,400); Normal(X,600,400) end)
    Test("Hidden window stays hidden",function() local W=New(); assert(W:Hide()); assert(W:SetSize(V(700,500))); assert(not W:IsVisible()); Size(W,700,500); Normal(W,700,500); assert(W:Show()); Size(W,700,500) end)
    Test("Minimized getters and setter",function() local W=New(); W:Minimize(); WaitSize(W,600,54); Normal(W,600,400); assert(W:SetSize(V(700,500))); assert(W.IsMinimized and not W._body.Visible); Size(W,700,54); Normal(W,700,500); W:Restore(); WaitSize(W,700,500) end)
    Test("Maximized getters and setter",function() local W=New(); W:Maximize(); WaitSize(W,1176,876); Normal(W,600,400); assert(W:SetSize(V(700,500))); assert(W.IsMaximized); Size(W,1176,876); Normal(W,700,500); W:Restore(); WaitSize(W,700,500) end)
    Test("Set size during minimize tween",function() local W=New(); W:Minimize(); assert(W:SetSize(V(700,500))); task.wait(.35); Size(W,700,54); Normal(W,700,500); W:Restore(); WaitSize(W,700,500) end)
    Test("Set size during maximize tween",function() local W=New(); W:Maximize(); assert(W:SetSize(V(700,500))); WaitSize(W,1176,876); Normal(W,700,500); W:Restore(); WaitSize(W,700,500) end)
    Test("Set size during restore tween",function() local W=New(); W:Maximize(); WaitSize(W,1176,876); W:Restore(); assert(W:SetSize(V(700,500))); task.wait(.35); Size(W,700,500); Normal(W,700,500) end)
    Test("Active resize canceled",function() local W=New(); assert(W:_beginWindowGesture("Resize",A,false,Origin)); assert(W:SetSize(V(700,500))); assert(not W:_isWindowGesturing() and not W:_moveWindowGesture(B,true,Origin+V(50,50))); Size(W,700,500); assert(W:_beginWindowGesture("Resize",A,false,Origin)); assert(W:_moveWindowGesture(B,true,Origin+V(30,20))); assert(W:_endWindowGesture(B,true)); Size(W,730,520); Normal(W,730,520) end)
    Test("Invalid size preserves active gesture",function() local W=New(); assert(W:_beginWindowGesture("Resize",A,false,Origin)); Reject(W,V(0,500)); assert(W:_isWindowGesturing()); assert(W:_moveWindowGesture(B,true,Origin+V(30,20))); assert(W:_endWindowGesture(B,true)); Size(W,630,420) end)
    Test("Closed setter inert",function() local W=New(); local N=W:GetNormalSize(); W:Close(); assert(not W:SetSize(V(700,500))); assert(not W:SetSize(nil)); assert(W:GetNormalSize()==N and L:GetWindowCount()==0) end)
end
