-- Permanent regression suite | Stage 11.1.5
return function(Context)
    local L=Context.Library
    local V=Vector2.new
    local A,B={},{}
    local Origin=V(100,100)
    local PreviousPolicy=L:GetKeybindConflictPolicy()
    local function Clear() L:DestroyAll(); L:SetKeybindConflictPolicy("Allow"); task.wait() end
    local function New(Config,Viewport,Position)
        local W=L:CreateWindow(Config or {Size=V(600,400),MinSize=V(400,300),MaxSize=V(800,600)})
        local View=Viewport or V(1600,1000)
        W._viewport=function() return View end
        local P=Position or V(100,100)
        W.Root.Position=UDim2.fromOffset(P.X,P.Y)
        W:_rememberNormal()
        return W
    end
    local function Begin(W,Touch)
        assert(W:_beginWindowGesture("Resize",A,Touch==true,Origin),"Resize did not start")
    end
    local function Move(W,X,Y,Touch)
        assert(W:_moveWindowGesture(if Touch then A else B,not Touch,Origin+V(X,Y)),"Resize move rejected")
    end
    local function End(W,Touch)
        assert(W:_endWindowGesture(if Touch then A else B,not Touch),"Resize did not end")
    end
    local function Size(W,X,Y)
        assert(W.Root.Size==UDim2.fromOffset(X,Y),("Expected %d x %d, got %s"):format(X,Y,tostring(W.Root.Size)))
    end
    local function Resize(W,X,Y,Touch) Begin(W,Touch); Move(W,X,Y,Touch); End(W,Touch) end
    Context:Defer(function()
        local Ok,Problem=xpcall(Clear,debug.traceback)
        L:SetKeybindConflictPolicy(PreviousPolicy)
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
    Test("Normal mouse resize",function() local W=New(); Resize(W,50,40); Size(W,650,440) end)
    Test("Normal touch resize",function() local W=New(); Resize(W,60,30,true); Size(W,660,430) end)
    Test("Minimum width",function() local W=New(); Resize(W,-500,0); Size(W,400,400) end)
    Test("Minimum height",function() local W=New(); Resize(W,0,-500); Size(W,600,300) end)
    Test("Maximum width",function() local W=New(); Resize(W,1000,0); Size(W,800,400) end)
    Test("Maximum height",function() local W=New(); Resize(W,0,1000); Size(W,600,600) end)
    Test("Both minimum axes",function() local W=New(); Resize(W,-999,-999); Size(W,400,300) end)
    Test("Both maximum axes",function() local W=New(); Resize(W,999,999); Size(W,800,600) end)
    Test("Independent mixed limits",function() local W=New(); Resize(W,999,-999); Size(W,800,300) end)
    Test("Independent opposite limits",function() local W=New(); Resize(W,-999,999); Size(W,400,600) end)
    Test("Fixed dimensions",function() local W=New({MinSize=V(500,350),MaxSize=V(500,350)}); Resize(W,999,-999); Size(W,500,350) end)
    Test("Fixed width only",function() local W=New({Size=V(500,400),MinSize=V(500,300),MaxSize=V(500,700)}); Resize(W,999,90); Size(W,500,490) end)
    Test("Fixed height only",function() local W=New({Size=V(600,350),MinSize=V(400,350),MaxSize=V(800,350)}); Resize(W,80,999); Size(W,680,350) end)
    Test("Unbounded maximum uses viewport",function() local W=New({Size=V(600,400)},V(1000,800)); Resize(W,999,999); Size(W,900,700) end)
    Test("Configured maximum smaller than viewport",function() local W=New(nil,V(1500,1200)); Resize(W,999,999); Size(W,800,600) end)
    Test("Viewport smaller than configured maximum",function() local W=New(nil,V(750,600)); Resize(W,999,999); Size(W,650,500) end)
    Test("Different viewport limit per axis",function() local W=New(nil,V(780,1500)); Resize(W,999,999); Size(W,680,600) end)
    Test("Viewport below configured minimum",function() local W=New(nil,V(350,290)); Resize(W,-999,-999); Size(W,250,190); assert(W._minimumSize==V(400,300) and W._maximumSize==V(800,600)) end)
    Test("Position reduces available space",function() local W=New(nil,V(1000,900),V(370,380)); Resize(W,999,999); Size(W,630,520); assert(W.Root.Position==UDim2.fromOffset(370,380)) end)
    Test("Offscreen anchor bounded",function() local W=New(nil,V(1000,800),V(1200,900)); Resize(W,50,50); Size(W,1,1); assert(W.Root.Position==UDim2.fromOffset(999,799)) end)
    Test("No cumulative delta",function() local W=New(); Begin(W); Move(W,50,30); Size(W,650,430); Move(W,80,20); Size(W,680,420); End(W) end)
    Test("Overshoot then return",function() local W=New(); Begin(W); Move(W,999,999); Size(W,800,600); Move(W,30,40); Size(W,630,440); End(W) end)
    Test("Zero delta retains size",function() local W=New(); Resize(W,0,0); Size(W,600,400) end)
    Test("New gesture uses last size",function() local W=New(); Resize(W,40,20); Resize(W,30,10); Size(W,670,430) end)
    Test("Normal state remembered",function() local W=New(); Resize(W,55,35); assert(W._normalSize==W.Root.Size and W._normalPosition==W.Root.Position) end)
    Test("Touch rejects other pointer",function() local W=New(); Begin(W,true); assert(not W:_moveWindowGesture(B,false,Origin+V(80,80))); Size(W,600,400); Move(W,80,50,true); Size(W,680,450); End(W,true) end)
    Test("Unrelated release preserves touch owner",function() local W=New(); Begin(W,true); assert(not W:_endWindowGesture(B,false)); Move(W,50,60,true); Size(W,650,460); End(W,true) end)
    Test("Mouse ignores touch movement",function() local W=New(); Begin(W); assert(not W:_moveWindowGesture(B,false,Origin+V(80,80))); Size(W,600,400); End(W) end)
    Test("Independent window ownership",function() local W=New(); local X=New(); Begin(W); assert(not X:_beginWindowGesture("Resize",B,true,Origin)); Move(W,50,50); Size(X,600,400); End(W); Resize(X,20,10,true); Size(X,620,410); Size(W,650,450) end)
    Test("Modal cancels resize and permits retry",function() local W=New(); Begin(W); local D=W:Dialog({Title="Modal"}); assert(not W:_isWindowGesturing()); assert(not W:_moveWindowGesture(B,true,Origin+V(400,400))); Size(W,600,400); D:Destroy(); Resize(W,25,25); Size(W,625,425) end)
end
