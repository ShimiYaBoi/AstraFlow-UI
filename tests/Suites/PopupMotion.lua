-- AstralFlow UI | Permanent regression suite
return function(Context)
    local RS = game:GetService("ReplicatedStorage")
    local PlayerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    local AstralFlow = assert(RS:WaitForChild("AstralFlow", 10))
    local Popup = require(AstralFlow.Overlays.Popup)
    local Library = Context.Library
    local Cleanup = {}
    local Zero = Vector2.zero
    local Position = Vector2.new(45, 60)

    local function WaitFor(Check)
        local Deadline = os.clock() + 2
        repeat
            if Check() then return true end
            task.wait()
        until os.clock() >= Deadline
        return false
    end


    local function New(Settings)
        Settings = table.clone(Settings or {})
        if Settings.Animations == nil then Settings.Animations = false end
        local Object = Popup.new(Settings)
        table.insert(Cleanup, function() Object:Destroy() end)
        return Object, Object:_mount(PlayerGui)
    end

    local function Clear()
        local Errors = {}
        for Index = #Cleanup, 1, -1 do
            local Ok, Problem = pcall(Cleanup[Index])
            if not Ok then table.insert(Errors, tostring(Problem)) end
        end
        table.clear(Cleanup)
        assert(#Errors == 0, table.concat(Errors, "\n"))
    end


    local function Check(Name, Run)
        Context:Test(Name, function()
            local Ok, Problem = xpcall(Run, debug.traceback)
            local Clean, CleanupProblem = xpcall(Clear, debug.traceback)
            if not Ok then
                if not Clean then Problem = tostring(Problem) .. "\nCleanup failed: " .. tostring(CleanupProblem) end
                error(Problem, 0)
            end
            if not Clean then error(CleanupProblem, 0) end
        end)
    end
    Context:Defer(Clear)


    Check("Header drag updates logical and rendered position", function()
        local Object, Gui = New({Position = Position})
        assert(Object:_beginGesture("Drag", Zero))
        assert(Object:_updateGesture(Vector2.new(18, 12)))
        Object:_endGesture()
        local ExpectedPosition = Position + Vector2.new(18, 12)
        assert(Object:GetPosition() == ExpectedPosition)
        assert(Gui.Panel.Position == UDim2.fromOffset(ExpectedPosition.X, ExpectedPosition.Y))
    end)

    Check("A centered popup starts dragging from its current location", function()
        local Object, Gui = New()
        assert(WaitFor(function() return Gui.AbsoluteSize.X >= 400 and Gui.AbsoluteSize.Y >= 280 end))
        local Initial = (Gui.AbsoluteSize - Object:GetSize()) / 2
        assert(Object:_beginGesture("Drag", Zero) and Object:_updateGesture(Vector2.new(4, 4)))
        assert(Object:GetPosition() == Initial + Vector2.new(4, 4))
        assert(Gui.Panel.AnchorPoint == Zero)
    end)

    Check("Drag clamps to both viewport edges", function()
        local Object, Gui = New({Position = Position})
        assert(WaitFor(function() return Gui.AbsoluteSize.X > 0 and Gui.AbsoluteSize.Y > 0 end))
        assert(Object:_beginGesture("Drag", Zero))
        Object:_updateGesture(Vector2.new(-99999, -99999))
        assert(Object:GetPosition() == Zero)
        Object:_updateGesture(Vector2.new(99999, 99999))
        local Size, Bounds = Object:GetSize(), Gui.AbsoluteSize
        assert(Object:GetPosition() == Vector2.new(math.max(0, Bounds.X - Size.X), math.max(0, Bounds.Y - Size.Y)))
    end)

    Check("Draggable false prevents drag", function()
        local Object = New({Draggable = false, Position = Position})
        assert(not Object:_beginGesture("Drag", Zero))
        assert(not Object:_updateGesture(Vector2.new(12, 12)) and Object:GetPosition() == Position)
    end)

    Check("Drag and resize cannot both be active on one popup", function()
        local Object = New({Resizable = true})
        assert(Object:_beginGesture("Drag", Zero))
        assert(not Object:_beginGesture("Resize", Zero))
        Object:_endGesture()
        assert(Object:_beginGesture("Resize", Zero))
    end)

    Check("Released pointer cannot move the popup", function()
        local Object = New({Position = Position})
        assert(Object:_beginGesture("Drag", Zero))
        Object:_endGesture()
        assert(not Object:_updateGesture(Vector2.new(24, 24)) and Object:GetPosition() == Position)
    end)

    Check("Hide cancels an active drag without resuming on show", function()
        local Object = New({Position = Position})
        assert(Object:_beginGesture("Drag", Zero) and Object:Hide())
        assert(not Object:_updateGesture(Vector2.new(9, 9)))
        assert(Object:Show() and not Object:_updateGesture(Vector2.new(9, 9)))
    end)

    Check("Resize is off by default and has no grip", function()
        local Object, Gui = New()
        assert(not Object:_beginGesture("Resize", Zero))
        assert(Gui.Panel:FindFirstChild("ResizeGrip") == nil)
    end)

    Check("Resize updates size and keeps the top-left fixed", function()
        local Object, Gui = New({Resizable = true, Position = Position})
        assert(Gui.Panel.ResizeGrip and Object:_beginGesture("Resize", Zero))
        assert(Object:_updateGesture(Vector2.new(12, 9)))
        assert(Object:GetSize() == Vector2.new(392, 269) and Object:GetPosition() == Position)
        assert(Gui.Panel.Size == UDim2.fromOffset(392, 269))
    end)

    Check("Resize honors minimum and maximum", function()
        local Object = New({
            Resizable = true, Position = Zero,
            MinSize = Vector2.new(250, 160), MaxSize = Vector2.new(400, 280),
        })
        assert(Object:_beginGesture("Resize", Zero))
        Object:_updateGesture(Vector2.new(-1000, -1000))
        assert(Object:GetSize() == Vector2.new(250, 160))
        Object:_updateGesture(Vector2.new(1000, 1000))
        assert(Object:GetSize() == Vector2.new(400, 280))
    end)

    Check("Resize cannot expand beyond available viewport space", function()
        local Object, Gui = New({Resizable = true, Position = Position})
        assert(WaitFor(function() return Gui.AbsoluteSize.X > 0 and Gui.AbsoluteSize.Y > 0 end))
        assert(Object:_beginGesture("Resize", Zero))
        Object:_updateGesture(Vector2.new(99999, 99999))
        local Available = Gui.AbsoluteSize - Object:GetPosition()
        assert(Object:GetSize().X == math.max(Available.X, Object:GetMinSize().X))
        assert(Object:GetSize().Y == math.max(Available.Y, Object:GetMinSize().Y))
    end)

    Check("Destroy releases an in-progress gesture immediately", function()
        local Object, Gui = New()
        assert(Object:_beginGesture("Drag", Zero))
        assert(Object:Destroy() and Gui.Parent == nil)
        assert(not Object:_updateGesture(Vector2.new(30, 30)))
    end)

    Check("Most recently shown Popup is on top of older Popups", function()
        local _, A = New()
        local _, B = New()
        assert(B.DisplayOrder > A.DisplayOrder and A.DisplayOrder > 100 and B.DisplayOrder < 300)
    end)

    Check("Bringing a popup forward does not change its position", function()
        local Object, A = New({Position = Position})
        local _, B = New()
        local Before = Object:GetPosition()
        assert(Object:BringToFront() and A.DisplayOrder > B.DisplayOrder)
        assert(Object:GetPosition() == Before)
    end)

    Check("Hidden popup does not focus, and showing raises it again", function()
        local Object, A = New()
        local _, B = New()
        assert(Object:Hide() and not Object:BringToFront())
        assert(Object:Show() and A.DisplayOrder > B.DisplayOrder)
    end)

    Check("Closing a front popup restores next front order", function()
        local _, A = New()
        local Top, B = New()
        local TopOrder = B.DisplayOrder
        assert(Top:Close() and A.DisplayOrder == TopOrder)
    end)

    Check("A mounted Dialog takes priority over Popup input", function()
        local Count = 0
        local Object = New({Buttons = {{Name = "No action", CloseOnClick = false, Callback = function() Count += 1 end}}})
        assert(Object:_beginGesture("Drag", Zero))
        local Window = Library:CreateWindow({Title = "Popup test"})
        table.insert(Cleanup, function() Window:Close() end)
        local Dialog = Window:Dialog({Title = "Modal priority"})
        assert(not Object:BringToFront() and not Object:_updateGesture(Vector2.new(12, 12)))
        assert(not Object:_beginGesture("Drag", Zero) and not Object:_activateAction(1))
        assert(not Object:_requestUiClose() and Count == 0)
        Dialog:Destroy()
        assert(Object:BringToFront() and Object:_activateAction(1) and Count == 1)
    end)

    Check("Disabled animations keep exact scale and close immediately", function()
        local Object, Gui = New({Animations = false})
        assert(Gui.Panel.MotionScale.Scale == 1)
        assert(Object:_requestUiClose() and Object:IsDestroyed() and Gui.Parent == nil)
    end)

    Check("Opening animation reaches full scale", function()
        local Object, Gui = New({Animations = true})
        assert(Object:IsVisible())
        assert(WaitFor(function() return Gui.Panel.MotionScale.Scale == 1 end))
    end)

    Check("Animated user close rejects repeat input and finalizes once", function()
        local Count = 0
        local Object, Gui = New({Animations = true, OnClose = function() Count += 1 end})
        assert(Object:_requestUiClose() and not Object:_requestUiClose())
        assert(not Object:BringToFront() and not Object:_beginGesture("Drag", Zero))
        assert(WaitFor(function() return Object:IsDestroyed() end))
        assert(Gui.Parent == nil and Count == 1 and Object:GetCloseReason() == "Closed")
    end)

    Check("Destroy during an exit cancels pending work without a second callback", function()
        local Count = 0
        local Object, Gui = New({Animations = true, OnClose = function() Count += 1 end})
        assert(Object:_requestUiClose() and Object:Destroy())
        task.wait(0.2)
        assert(Count == 1 and Gui.Parent == nil and Object:GetCloseReason() == "Destroyed")
    end)

    Check("UI action takes the animated close path", function()
        local Count = 0
        local Object = New({Animations = true, Buttons = {{Name = "Close", Callback = function() Count += 1 end}}})
        assert(Object:_activateAction(1, true) and Count == 1)
        assert(not Object:_activateAction(1, true))
        assert(WaitFor(function() return Object:IsDestroyed() end) and Count == 1)
    end)
end
