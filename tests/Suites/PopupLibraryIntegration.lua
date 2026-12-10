-- AstralFlow UI | Permanent regression suite
return function(Context)
    local PlayerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    local Library = Context.Library

    local function Clear()
        Library:DestroyAll()
        Library:SetDefaultTheme("Dark")
        assert(Library:GetPopupCount() == 0, "Popups remained after cleanup")
    end

    local function Popup(Settings)
        local Copy = table.clone(Settings or {})
        if Copy.Animations == nil then Copy.Animations = false end
        return Library:CreatePopup(Copy)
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


    Check("Popup can be created before any Window", function()
        assert(Library:GetWindowCount() == 0)
        local Object = Library:CreatePopup()
        assert(Object:IsVisible() and Object:GetTitle() == "Popup")
        assert(Library:GetWindowCount() == 0 and Library:GetPopupCount() == 1)
    end)

    Check("Default parent is the local PlayerGui", function()
        local Object = Popup()
        local Gui = Object:_getGui()
        assert(Gui and Gui:IsA("ScreenGui") and Gui.Parent == PlayerGui)
    end)

    Check("Explicit PlayerGui parent is accepted", function()
        local Object = Popup({Parent = PlayerGui})
        assert(Object:_getGui().Parent == PlayerGui)
    end)

    Check("Invalid parent does not register a popup", function()
        local Before = Library:GetPopupCount()
        local Ok = pcall(Library.CreatePopup, Library, {Parent = workspace})
        assert(not Ok and Library:GetPopupCount() == Before)
        assert(not pcall(Library.CreatePopup, Library, {Parent = "PlayerGui"}))
    end)

    Check("Invalid Popup configurations do not register", function()
        assert(not pcall(Library.CreatePopup, Library, false))
        assert(not pcall(Library.CreatePopup, Library, {OnClose = false}))
        assert(not pcall(Library.CreatePopup, Library, {Title = " "}))
        assert(Library:GetPopupCount() == 0)
    end)

    Check("Default theme is inherited without mutating caller config", function()
        Library:SetDefaultTheme("Light")
        local Config = {Title = "Theme test", Animations = false}
        local Object = Library:CreatePopup(Config)
        assert(Object:GetTheme() == "Light" and Config.Theme == nil)
    end)

    Check("Explicit Popup theme overrides the library default", function()
        Library:SetDefaultTheme("Light")
        assert(Popup({Theme = "Dark"}):GetTheme() == "Dark")
    end)

    Check("Changing the default does not recolor existing Popups", function()
        local Existing = Popup()
        Library:SetDefaultTheme("Light")
        assert(Existing:GetTheme() == "Dark" and Popup():GetTheme() == "Light")
    end)

    Check("Library SetTheme broadcasts to Windows and Popups", function()
        local Window = Library:CreateWindow({Title = "Existing Window"})
        local A = Popup()
        local B = Popup({Theme = "Dark"})
        Library:SetTheme("Light")
        assert(Window:GetTheme() == "Light" and A:GetTheme() == "Light" and B:GetTheme() == "Light")
    end)

    Check("Broadcast theme preserves a Popup's accent override", function()
        local Accent = Color3.fromRGB(20, 100, 220)
        local Object = Popup({Accent = Accent})
        Library:SetTheme("Light")
        assert(Object:GetTheme() == "Light" and Object:GetPalette().Accent == Accent)
    end)

    Check("Window SetTheme does not affect independent Popups", function()
        local Window = Library:CreateWindow({Title = "Local theme"})
        local Object = Popup()
        Window:SetTheme("Light")
        assert(Object:GetTheme() == "Dark" and Window:GetTheme() == "Light")
    end)

    Check("Registry returns a defensive array in creation order", function()
        local A, B = Popup({Title = "A"}), Popup({Title = "B"})
        local List = Library:GetPopups()
        assert(List[1] == A and List[2] == B and #List == 2)
        List[1] = B
        table.clear(List)
        assert(Library:GetPopups()[1] == A and Library:GetPopupCount() == 2)
    end)

    Check("Focus does not reorder the registry", function()
        local A = Popup()
        local B = Popup()
        assert(A:BringToFront())
        assert(Library:GetPopups()[1] == A and Library:GetPopups()[2] == B)
    end)

    Check("Hidden Popups stay registered", function()
        local Object = Popup()
        assert(Object:Hide() and Library:GetPopupCount() == 1)
        assert(Library:GetPopups()[1] == Object and Object:Show())
    end)

    Check("Individual Close removes a Popup before OnClose runs", function()
        local Count, Reason, Registered = 0, nil, nil
        local Object = Popup({OnClose = function(Value)
            Count += 1
            Reason, Registered = Value, Library:GetPopupCount()
        end})
        assert(Object:Close() and Count == 1 and Reason == "Closed" and Registered == 0)
        assert(Library:GetPopupCount() == 0 and not Object:Close())
    end)

    Check("Individual Destroy only removes the selected Popup", function()
        local A, B = Popup(), Popup()
        assert(A:Destroy() and A:GetCloseReason() == "Destroyed")
        assert(Library:GetPopupCount() == 1 and Library:GetPopups()[1] == B and B:IsVisible())
    end)

    Check("External ScreenGui destruction unregisters the Popup", function()
        local Object = Popup()
        Object:_getGui():Destroy()
        assert(WaitFor(function() return Library:GetPopupCount() == 0 end))
        assert(Object:IsDestroyed() and Object:GetCloseReason() == "Destroyed")
    end)

    Check("Closing a Window does not close or unregister a Popup", function()
        local Window = Library:CreateWindow({Title = "Independent Window"})
        local Object = Popup()
        local Gui = Object:_getGui()
        Window:Close()
        assert(Window.IsClosed and Library:GetWindowCount() == 0)
        assert(Library:GetPopupCount() == 1 and Object:IsVisible() and Gui.Parent == PlayerGui)
    end)

    Check("DestroyAllPopups leaves Windows alive", function()
        local Window = Library:CreateWindow()
        local A, B = Popup(), Popup()
        B:Hide()
        Library:DestroyAllPopups()
        assert(A:IsDestroyed() and B:IsDestroyed() and Library:GetPopupCount() == 0)
        assert(not Window.IsClosed and Library:GetWindowCount() == 1)
    end)

    Check("DestroyAll removes Windows, Popups, and their GUI instances", function()
        local Window = Library:CreateWindow()
        local A, B = Popup(), Popup()
        local AGui, BGui, WindowGui = A:_getGui(), B:_getGui(), Window.Gui
        Library:DestroyAll()
        assert(Window.IsClosed and A:IsDestroyed() and B:IsDestroyed())
        assert(WindowGui.Parent == nil and AGui.Parent == nil and BGui.Parent == nil)
        assert(Library:GetWindowCount() == 0 and Library:GetPopupCount() == 0)
    end)

    Check("Bulk destruction is safe to repeat and accepts new work afterward", function()
        local Calls = 0
        local A = Popup({OnClose = function() Calls += 1 end})
        Library:DestroyAll()
        Library:DestroyAll()
        Library:DestroyAllPopups()
        assert(A:IsDestroyed() and Calls == 1 and Popup():IsVisible())
    end)

    Check("Closing a single Popup can create a new one from its callback", function()
        local Replacement
        local Original = Popup({OnClose = function()
            Replacement = Popup({Title = "Replacement"})
        end})
        Original:Close()
        assert(Replacement and Library:GetPopupCount() == 1 and Library:GetPopups()[1] == Replacement)
    end)

    Check("Popup sweep blocks creation inside callbacks without corrupting the registry", function()
        local Created, RegistryCount
        Popup({OnClose = function()
            RegistryCount = Library:GetPopupCount()
            Library:DestroyAllPopups()
            Created = pcall(Library.CreatePopup, Library, {})
        end})
        local Other = Popup()
        Library:DestroyAllPopups()
        assert(Created == false and RegistryCount == 0 and Other:IsDestroyed())
        assert(Library:GetPopupCount() == 0 and Popup():IsVisible())
    end)

    Check("Library-wide cleanup blocks reentrant Window and Popup creation", function()
        local PopupCreated, WindowCreated
        Popup({OnClose = function()
            Library:DestroyAll()
            PopupCreated = pcall(Library.CreatePopup, Library)
            WindowCreated = pcall(Library.CreateWindow, Library)
        end})
        local Window = Library:CreateWindow()
        Library:DestroyAll()
        assert(PopupCreated == false and WindowCreated == false and Window.IsClosed)
        assert(Library:GetWindowCount() == 0 and Library:GetPopupCount() == 0)
    end)

    Check("A callback may destroy another Popup in the same sweep", function()
        local Other, Calls = nil, 0
        Popup({OnClose = function()
            Other:Destroy()
            Calls += 1
        end})
        Other = Popup({OnClose = function() Calls += 1 end})
        Library:DestroyAllPopups()
        assert(Other:IsDestroyed() and Calls == 2 and Library:GetPopupCount() == 0)
    end)

    Check("DestroyAll cancels a Popup close transition without double-calling", function()
        local Count = 0
        local Object = Popup({Animations = true, OnClose = function() Count += 1 end})
        assert(Object:_requestUiClose())
        Library:DestroyAll()
        task.wait(0.2)
        assert(Object:GetCloseReason() == "Destroyed" and Count == 1)
        assert(Library:GetPopupCount() == 0)
    end)
end
