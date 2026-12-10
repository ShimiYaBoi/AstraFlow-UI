-- AstralFlow UI | Permanent regression suite
return function(Context)
    local Library = Context.Library

    local function Clear()
        Library:DestroyAll()
        Library:SetDefaultTheme("Dark")
        assert(Library:GetPopupCount() == 0, "Popups remained after cleanup")
    end

    local function Popup()
        return Library:CreatePopup({Animations = false, Buttons = {{Name = "Keep open", CloseOnClick = false}}})
    end

    local function Overlay(Dialog)
        return assert(Dialog.Root).Parent.Parent
    end

    local function WaitFor(Check)
        local Deadline = os.clock() + 2
        repeat
            if Check() then return true end
            task.wait()
        until os.clock() >= Deadline
        return false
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


    Check("Popup layers are above a regular Window", function()
        local P = Popup()
        local W = Library:CreateWindow()
        assert(P:_getGui().DisplayOrder > W.Gui.DisplayOrder)
    end)

    Check("A Dialog layers above both without raising the owning Window", function()
        local P = Popup()
        local W = Library:CreateWindow()
        local Original = W.Gui.DisplayOrder
        local D = W:Dialog()
        local Screen = Overlay(D)
        assert(Screen:IsA("ScreenGui") and Screen.Parent == W.Gui.Parent and Screen ~= W.Gui)
        assert(Screen.DisplayOrder > P:_getGui().DisplayOrder and P:_getGui().DisplayOrder > W.Gui.DisplayOrder)
        assert(W.Gui.DisplayOrder == Original and W:GetActiveDialog() == D)
    end)

    Check("A new Popup cannot overtake an active Dialog or take its clicks", function()
        local W = Library:CreateWindow()
        local D = W:Dialog()
        local P = Popup()
        assert(Overlay(D).DisplayOrder > P:_getGui().DisplayOrder)
        assert(not P:BringToFront() and not P:_activateAction(1))
        D:Destroy()
        assert(P:BringToFront() and P:_activateAction(1))
    end)

    Check("Most recently mounted Dialog stays above other Dialogs", function()
        local A, B = Library:CreateWindow(), Library:CreateWindow()
        local Old = B:Dialog()
        local Top = A:Dialog()
        assert(Overlay(Top).DisplayOrder > Overlay(Old).DisplayOrder)
        Top:Destroy()
        local P = Popup()
        assert(Overlay(Old).DisplayOrder > P:_getGui().DisplayOrder and not P:_activateAction(1))
    end)

    Check("Replacing a Dialog removes the former overlay", function()
        local W = Library:CreateWindow()
        local A = W:Dialog()
        local Screen = Overlay(A)
        local B = W:Dialog()
        assert(A:IsDestroyed() and Screen.Parent == nil and W:GetActiveDialog() == B)
        assert(Overlay(B).Parent == W.Gui.Parent)
    end)

    Check("Window closure removes its modal but leaves the Popup above remaining Windows", function()
        local W, Other = Library:CreateWindow(), Library:CreateWindow()
        local D = W:Dialog()
        local Screen = Overlay(D)
        local P = Popup()
        W:Close()
        assert(D:IsDestroyed() and Screen.Parent == nil and not P:IsDestroyed())
        assert(P:_getGui().DisplayOrder > Other.Gui.DisplayOrder and P:BringToFront())
    end)

    Check("External modal ScreenGui removal unlocks the Window", function()
        local W = Library:CreateWindow()
        local D = W:Dialog()
        Overlay(D):Destroy()
        assert(WaitFor(function() return D:IsDestroyed() end))
        assert(not W:HasActiveDialog() and not W:_isModalLocked())
    end)

    Check("Library cleanup removes every modal and popup ScreenGui", function()
        local W = Library:CreateWindow()
        local D = W:Dialog()
        local Modal = Overlay(D)
        local P = Popup()
        local PopupGui = P:_getGui()
        Library:DestroyAll()
        assert(W.IsClosed and D:IsDestroyed() and P:IsDestroyed())
        assert(Modal.Parent == nil and PopupGui.Parent == nil)
    end)
end
