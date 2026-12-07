
-- AstralFlow UI
-- Stage 9.1.4: Notification Foundation Regression

return function(Context)
    local Library = Context.Library

    local function Test(Name, Callback)
        return Context:Test(Name, Callback)
    end

    local function CreateWindow(Title, Theme, Accent)
        return Library:CreateWindow({
            Title = Title,
            Subtitle = "NOTIFICATION FOUNDATION",
            Theme = Theme or "Dark",
            Accent = Accent,
            Size = Vector2.new(680, 440),
        })
    end

    local function CheckPalette(Window)
        local Expected = Window:GetPalette()
        local Actual =
            Window._notificationManager:GetPalette()

        for Key, Value in pairs(Expected) do
            assert(
                Actual[Key] == Value,
                "Palette mismatch: " .. Key
            )
        end
    end

    local function WaitForLifecycle()
        for Index = 1, 3 do
            task.wait()
        end
    end

    local A = CreateWindow("Notification A")
    local ManagerA = A._notificationManager

    local B
    local ManagerB

    local Blue = Color3.fromRGB(80, 180, 255)
    local Pink = Color3.fromRGB(255, 80, 160)

    -- ========================================
    -- Construction and layout
    -- ========================================

    -- 01
    Test("Automatic manager construction", function()
        assert(ManagerA ~= nil)
        assert(not ManagerA:IsDestroyed())
        assert(ManagerA.Container:IsA("Frame"))
    end)

    -- 02
    Test("Independent ScreenGui parenting", function()
        assert(ManagerA.Container.Parent == A.Gui)
        assert(ManagerA.Container.Parent ~= A.Root)

        assert(
            not ManagerA.Container:IsDescendantOf(A.Root)
        )
    end)

    -- 03
    Test("Bottom-right positioning", function()
        local Container = ManagerA.Container

        assert(
            Container.AnchorPoint == Vector2.new(1, 1)
        )

        assert(
            Container.Position
                == UDim2.new(1, -16, 1, -16)
        )

        assert(Container.BackgroundTransparency == 1)
        assert(not Container.Active)
        assert(not Container.ClipsDescendants)
    end)

    -- 04
    Test("Notification stacking layout", function()
        local Layout = ManagerA.Layout

        assert(Layout:IsA("UIListLayout"))
        assert(Layout.Parent == ManagerA.Container)

        assert(
            Layout.FillDirection
                == Enum.FillDirection.Vertical
        )

        assert(
            Layout.VerticalAlignment
                == Enum.VerticalAlignment.Bottom
        )

        assert(
            Layout.HorizontalAlignment
                == Enum.HorizontalAlignment.Right
        )

        assert(
            Layout.SortOrder
                == Enum.SortOrder.LayoutOrder
        )

        assert(Layout.Padding == UDim.new(0, 8))
    end)

    -- 05
    Test("Container size and layering", function()
        local Container = ManagerA.Container

        local Constraint =
            Container:FindFirstChildOfClass(
                "UISizeConstraint"
            )

        assert(Constraint ~= nil)
        assert(Constraint.MaxSize.X == 320)
        assert(Container.ZIndex == 50)
        assert(Container.ZIndex > A.Root.ZIndex)
    end)

    -- ========================================
    -- Theme and palette management
    -- ========================================

    -- 06
    Test("Initial palette propagation", function()
        CheckPalette(A)
    end)

    -- 07
    Test("Palette snapshot isolation", function()
        local Palette = ManagerA:GetPalette()
        local Original = Palette.Accent

        Palette.Accent = Blue

        assert(
            ManagerA:GetPalette().Accent == Original
        )

        assert(A:GetPalette().Accent == Original)
    end)

    -- 08
    Test("Light theme propagation", function()
        A:SetTheme("Light")

        assert(A:GetTheme() == "Light")
        CheckPalette(A)
    end)

    -- 09
    Test("Custom accent propagation", function()
        A:SetAccent(Blue)

        assert(ManagerA:GetPalette().Accent == Blue)
        CheckPalette(A)
    end)

    -- 10
    Test("Accent persists across theme changes", function()
        A:SetTheme("Dark")

        assert(A:GetTheme() == "Dark")
        assert(ManagerA:GetPalette().Accent == Blue)

        CheckPalette(A)
    end)

    -- 11
    Test("Accent reset propagation", function()
        A:ResetAccent()

        assert(
            ManagerA:GetPalette().Accent
                == Library:GetTheme("Dark").Accent
        )

        CheckPalette(A)
    end)

    -- 12
    Test("Repeated theme and accent changes", function()
        for Index = 1, 20 do
            A:SetTheme(
                Index % 2 == 0 and "Dark" or "Light"
            )

            A:SetAccent(
                Index % 2 == 0 and Blue or Pink
            )

            CheckPalette(A)
        end

        A:ResetAccent()
        A:SetTheme("Dark")

        CheckPalette(A)
    end)

    -- ========================================
    -- Multiple-window isolation
    -- ========================================

    -- 13
    Test("Independent managers across windows", function()
        B = CreateWindow(
            "Notification B",
            "Light",
            Pink
        )

        ManagerB = B._notificationManager

        assert(ManagerA ~= ManagerB)

        assert(
            ManagerA.Container ~= ManagerB.Container
        )

        assert(ManagerB.Container.Parent == B.Gui)
        assert(ManagerA.Container.Parent == A.Gui)

        assert(Library:GetWindowCount() == 2)

        CheckPalette(A)
        CheckPalette(B)
    end)

    -- 14
    Test("Independent window theme and accent", function()
        A:SetTheme("Dark")
        A:SetAccent(Blue)

        assert(B:GetTheme() == "Light")
        assert(ManagerB:GetPalette().Accent == Pink)

        assert(ManagerA:GetPalette().Accent == Blue)

        CheckPalette(A)
        CheckPalette(B)
    end)

    -- 15
    Test("Library-wide theme propagation", function()
        Library:SetTheme("Light")

        assert(A:GetTheme() == "Light")
        assert(B:GetTheme() == "Light")

        assert(ManagerA:GetPalette().Accent == Blue)
        assert(ManagerB:GetPalette().Accent == Pink)

        CheckPalette(A)
        CheckPalette(B)

        Library:SetDefaultTheme("Dark")
    end)

    -- ========================================
    -- Window state compatibility
    -- ========================================

    -- 16
    Test("Window position and size independence", function()
        task.wait(0.4)

        local Position = ManagerA.Container.Position
        local Size = ManagerA.Container.Size

        A.Root.Position = UDim2.fromOffset(40, 40)
        A.Root.Size = UDim2.fromOffset(500, 350)

        task.wait()

        assert(ManagerA.Container.Position == Position)
        assert(ManagerA.Container.Size == Size)
        assert(ManagerA.Container.Parent == A.Gui)
    end)

    -- 17
    Test("Minimized window compatibility", function()
        A:Minimize()

        task.wait(0.4)

        assert(A.IsMinimized)
        assert(ManagerA.Container.Visible)
        assert(not ManagerA:IsDestroyed())

        assert(ManagerA.Container.Parent == A.Gui)

        A:Restore()

        task.wait(0.4)

        assert(not A.IsMinimized)
    end)

    -- 18
    Test("Maximized window compatibility", function()
        local Position = ManagerA.Container.Position

        A:Maximize()

        task.wait(0.4)

        assert(A.IsMaximized)
        assert(ManagerA.Container.Visible)
        assert(not ManagerA:IsDestroyed())

        assert(
            ManagerA.Container.Position == Position
        )

        A:Restore()

        task.wait(0.4)

        assert(not A.IsMaximized)
    end)

    -- ========================================
    -- Lifecycle and cleanup
    -- ========================================

    -- 19
    Test("Closing one window preserves another", function()
        A:Close()

        assert(A.IsClosed)
        assert(ManagerA:IsDestroyed())
        assert(ManagerA.Container.Parent == nil)

        assert(not B.IsClosed)
        assert(not ManagerB:IsDestroyed())
        assert(ManagerB.Container.Parent == B.Gui)

        assert(Library:GetWindowCount() == 1)
    end)

    -- 20
    Test("Repeated destruction is safe", function()
        A:Close()
        A:Destroy()

        ManagerA:Destroy()
        ManagerA:Destroy()

        assert(A.IsClosed)
        assert(ManagerA:IsDestroyed())
        assert(#ManagerA._connections == 0)
    end)

    -- 21
    Test("Destroyed manager ignores palette updates", function()
        local Previous = ManagerA:GetPalette()

        ManagerA:SetPalette(
            Library:GetTheme("Dark")
        )

        local Current = ManagerA:GetPalette()

        for Key, Value in pairs(Previous) do
            assert(Current[Key] == Value)
        end
    end)

    -- 22
    Test("External container destruction", function()
        local C = CreateWindow("External Container")
        local ManagerC = C._notificationManager

        ManagerC.Container:Destroy()

        WaitForLifecycle()

        assert(ManagerC:IsDestroyed())
        assert(ManagerC.Container.Parent == nil)
        assert(#ManagerC._connections == 0)

        assert(not C.IsClosed)

        C:SetTheme("Light")
        C:Close()

        assert(C.IsClosed)
        assert(not B.IsClosed)
    end)

    -- 23
    Test("External ScreenGui destruction", function()
        local C = CreateWindow("External ScreenGui")
        local ManagerC = C._notificationManager

        C.Gui:Destroy()

        WaitForLifecycle()

        assert(C.IsClosed)
        assert(ManagerC:IsDestroyed())
        assert(ManagerC.Container.Parent == nil)
        assert(#ManagerC._connections == 0)

        assert(Library:GetWindowCount() == 1)
        assert(not B.IsClosed)
    end)

    -- 24
    Test("Repeated creation and library cleanup", function()
        local Windows = {}
        local Managers = {}

        for Index = 1, 15 do
            local Window = CreateWindow(
                "Lifecycle " .. Index
            )

            table.insert(Windows, Window)

            table.insert(
                Managers,
                Window._notificationManager
            )
        end

        assert(Library:GetWindowCount() == 16)

        Library:DestroyAll()

        WaitForLifecycle()

        for Index, Window in Windows do
            local Manager = Managers[Index]

            assert(Window.IsClosed)
            assert(Window.Gui.Parent == nil)

            assert(Manager:IsDestroyed())
            assert(Manager.Container.Parent == nil)
            assert(#Manager._connections == 0)
        end

        assert(B.IsClosed)
        assert(ManagerB:IsDestroyed())

        assert(Library:GetWindowCount() == 0)

        -- Verify the library remains reusable.

        local Fresh = CreateWindow("Fresh Window")
        local FreshManager = Fresh._notificationManager

        assert(not Fresh.IsClosed)
        assert(not FreshManager:IsDestroyed())
        assert(FreshManager.Container.Parent == Fresh.Gui)

        Fresh:Close()

        assert(FreshManager:IsDestroyed())
        assert(Library:GetWindowCount() == 0)
    end)
end
