-- Stage 12.6.8 | Verify the scoped, test-only legacy constructor policy.
-- This suite deliberately runs under LegacyImmediateWindows in both distributions.
return function(Context)
    local L=Context.Library
    local function Test(Name,Run)
        Context:Test(Name,function()
            L:DestroyAll()
            local Ok,Err=xpcall(Run,debug.traceback)
            local Clean,CleanupErr=xpcall(function() L:DestroyAll() end,debug.traceback)
            if not Ok then error(Err,0) end
            if not Clean then error(CleanupErr,0) end
        end)
    end
    local function Immediate(W)
        assert(W:IsVisible() and W._loading==nil and not W:_isLoading())
    end
    Test("01 | Legacy omitted constructor config stays immediate",function()
        Immediate(L:CreateWindow())
    end)
    Test("02 | Legacy empty config stays immediate",function()
        Immediate(L:CreateWindow({}))
    end)
    Test("03 | Caller-owned frozen config is not mutated",function()
        local C=table.freeze({Title="Legacy",Home=false,FloatingToggle=false})
        local W=L:CreateWindow(C)
        Immediate(W)
        assert(C.Loading==nil and W._title.Text=="Legacy")
    end)
    Test("04 | Explicit false remains opt-out",function()
        Immediate(L:CreateWindow({Loading=false,Home=false}))
    end)
    Test("05 | Explicit true bypasses legacy opt-out",function()
        local W=L:CreateWindow({Loading=true,Home=false})
        assert(W._loading and W:_isLoading() and not W:IsVisible())
    end)
    Test("06 | Explicit loading options bypass legacy opt-out",function()
        local C={Loading={AutoComplete=false,Animations=false,MinimumDuration=0},Home=false}
        local W=L:CreateWindow(C)
        assert(W._loading and W._loading:_getState()=="Loading" and not W:IsVisible())
        assert(C.Loading.AutoComplete==false and C.Loading.MinimumDuration==0)
    end)
    Test("07 | Invalid explicit loading config is not hidden",function()
        assert(not pcall(function() L:CreateWindow({Loading="invalid",Home=false}) end))
        assert(L:GetWindowCount()==0)
    end)
    Test("08 | Real distribution object identity remains intact",function()
        local RS=game:GetService("ReplicatedStorage")
        local Name=if Context.Distribution=="Modular" then "AstralFlow" else "AstralFlowStandalone"
        local Actual=require(RS:WaitForChild(Name))
        assert(Actual==L)
        Immediate(Actual:CreateWindow({Home=false,FloatingToggle=false}))
    end)
end
