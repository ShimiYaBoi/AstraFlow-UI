-- AstralFlow UI | Permanent regression suite
return function(Context)
    local Players = game:GetService("Players")
    local Storage = game:GetService("ReplicatedStorage")
    local PlayerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
    local AstralFlow = Storage:WaitForChild("AstralFlow")
    local Dialog = require(AstralFlow.Overlays.Dialog)
    local Theme = require(AstralFlow.Core.Theme)
    local Icons = require(AstralFlow.Utilities.Icons)
    local Dark = Theme.Get("Dark")
    local Light = Theme.Get("Light")
    local Palette = Dark
    local Current, Screen, Owner
    local function Setup()
        Screen = Instance.new("ScreenGui")
        Screen.Name = "DialogVisualTest"
        Screen.ResetOnSpawn = false
        Screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        Screen.DisplayOrder = 200
        Screen.Parent = PlayerGui
        
        Owner = Instance.new("Frame")
        Owner.Name = "TestWindow"
        Owner.Size = UDim2.fromOffset(640, 400)
        Owner.Position = UDim2.fromScale(0.5, 0.5)
        Owner.AnchorPoint = Vector2.new(0.5, 0.5)
        Owner.ClipsDescendants = true
        Owner.Parent = Screen
    end
    local function Clear()
        local Errors = {}
        local function Attempt(Fn)
            local Ok, Error = xpcall(Fn, debug.traceback)
            if not Ok then table.insert(Errors, tostring(Error)) end
        end
        if Current then Attempt(function() Current:Destroy() end); Current = nil end
        if Screen then Attempt(function() Screen:Destroy() end); Screen = nil end
        Owner = nil
        task.wait()
        assert(#Errors == 0, table.concat(Errors, "\n"))
    end
    local function New(Config)
        Current = Dialog.new(Config, Dark, Owner)
        return Current
    end
    local function Equal(A, B)
        assert(A == B, tostring(A) .. " ~= " .. tostring(B))
    end
    local function Settle()
        task.wait(0.25)
        for _ = 1, 3 do task.wait() end
    end
    local function Action(D, Index)
        return D.Root.Actions["Action" .. Index]
    end


    local function Check(Name, Fn)
        Context:Test(Name, function()
            local Ok, Error = xpcall(function() Setup(); Fn() end, debug.traceback)
            local Cleaned, CleanupError = xpcall(Clear, debug.traceback)
            if not Ok then
                if not Cleaned then Error = tostring(Error) .. "\nCleanup failed: " .. tostring(CleanupError) end
                error(Error, 0)
            end
            if not Cleaned then error(CleanupError, 0) end
        end)
    end
    Context:Defer(Clear)

    Check("01 Data-only constructor", function()
        Current = Dialog.new(nil, Dark)
        Equal(Current.Root, nil)
    end)
    Check("02 Independent layer", function()
        local D = New()
        local Overlay = D.Root.Parent.Parent
        assert(Overlay:IsA("ScreenGui") and Overlay ~= Screen)
        Equal(Overlay.Parent, Screen.Parent)
        assert(Overlay.DisplayOrder > Screen.DisplayOrder)
        Equal(D.Root.Parent.ClipsDescendants, false)
    end)
    Check("03 Default fixed width", function()
        local D = New()
        Equal(D.Root.Size.X, UDim.new(0, 360))
    end)
    Check("04 Custom fixed width", function()
        Equal(New({Width = 420}).Root.Size.X, UDim.new(0, 420))
    end)
    Check("05 Automatic height", function()
        Equal(New().Root.AutomaticSize, Enum.AutomaticSize.Y)
    end)
    Check("06 Resize owner without resizing dialog", function()
        local D = New()
        Settle()
        local Before = D.Root.AbsoluteSize
        Owner.Size = UDim2.fromOffset(200, 150)
        Settle()
        local After = D.Root.AbsoluteSize
        Owner.Size = UDim2.fromOffset(640, 400)
        Equal(After, Before)
    end)
    Check("07 Center tracks owner", function()
        local D = New()
        Settle()
        local Expected = Owner.AbsolutePosition + Owner.AbsoluteSize / 2
        local Actual = D.Root.AbsolutePosition + D.Root.AbsoluteSize / 2
        assert((Actual - Expected).Magnitude <= 2)
    end)
    Check("08 Backdrop ordering", function()
        local D = New()
        local B = D.Root.Parent.Backdrop
        assert(B.Active and B.ZIndex < D.Root.ZIndex)
    end)
    Check("09 Title", function()
        Equal(New({Title = "Hello"}).Root.Header.Title.Text, "Hello")
    end)
    Check("10 Description wraps", function()
        local D = New({Description = "Long description"})
        assert(D.Root.Description.TextWrapped)
        Equal(D.Root.Description.Text, "Long description")
    end)
    Check("11 Empty description hidden", function()
        Equal(New().Root.Description.Visible, false)
    end)
    Check("12 Icon absent", function()
        Equal(New({Icon = ""}).Root.Header.Icon.Visible, false)
    end)
    Check("13 Custom icon color", function()
        local C = Color3.fromRGB(4, 5, 6)
        Equal(New({Icon = "123", IconColor = C}).Root.Header.Icon.ImageColor3, C)
    end)
    Check("14 Close button hidden", function()
        Equal(New({ShowCloseButton = false}).Root.Header.CloseButton.Visible, false)
    end)
    Check("15 Info action", function()
        local D = New({ButtonText = "Continue"})
        Equal(Action(D, 1).Label.Text, "Continue")
        Equal(D.Root.Actions:FindFirstChild("Action2"), nil)
    end)
    Check("16 Confirm actions", function()
        local D = New({Style = "Confirm", ConfirmStyle = "Danger"})
        Equal(Action(D, 1).Label.Text, "Cancel")
        Equal(Action(D, 2).BackgroundColor3, Dark.Error)
    end)
    Check("17 Input preview", function()
        local D = New({Style = "Input", Default = "abc", Placeholder = "Type"})
        Equal(D.Root.Content.Input.Text, "abc")
        Equal(D.Root.Content.Input.PlaceholderText, "Type")
        Equal(Action(D, 2).Label.Text, "Submit")
    end)
    Check("18 Options preview", function()
        local D = New({Style = "Options", Options = {"A", "B", "C"}, Default = "B"})
        assert(D.Root.Content:FindFirstChild("Option3"))
        local Row = D.Root.Content.Option2
        local Data = assert(Icons.Get("circle-dot"))
        Equal(Row.Label.Text, "B")
        Equal(Row.Label.TextColor3, Dark.Accent)
        assert(Row.SelectionIcon.Visible)
        Equal(Row.SelectionIcon.ImageColor3, Dark.Accent)
        Equal(Row.SelectionIcon.Image, Data.Image)
        Equal(Row.SelectionIcon.ImageRectSize, Data.ImageRectSize)
        Equal(Row.SelectionIcon.ImageRectOffset, Data.ImageRectOffset)
    end)
    Check("19 Custom actions", function()
        local D = New({Style = "Custom", Buttons = {
            {Name = "Cancel", Style = "Secondary"},
            {Name = "Delete", Style = "Danger", Disabled = true},
            {Name = "Save", Icon = "123"},
        }})
        Equal(Action(D, 1).Label.Text, "Cancel")
        Equal(Action(D, 2).Active, false)
        Equal(Action(D, 3).Icon.Visible, true)
    end)
    Check("20 Theme changes", function()
        local D = New()
        D:_applyTheme(Light)
        Equal(D.Root.BackgroundColor3, Light.Surface)
        Equal(D.Root.Header.Title.TextColor3, Light.Text)
        Equal(Action(D, 1).BackgroundColor3, Light.Accent)
    end)
    Check("21 Visual setters", function()
        local D = New()
        D:SetTitle("Updated")
        D:SetDescription("Description")
        D:SetIcon("123")
        D:SetIconColor(Color3.new(1, 0, 0))
        D:SetWidth(440)
        Equal(D.Root.Header.Title.Text, "Updated")
        Equal(D.Root.Description.Visible, true)
        Equal(D.Root.Header.Icon.Image, "rbxassetid://123")
        Equal(D.Root.Header.Icon.ImageColor3, Color3.new(1, 0, 0))
        Equal(D.Root.Size.X.Offset, 440)
    end)
    Check("22 Programmatic cleanup", function()
        local D = New()
        local Layer = D.Root.Parent
        local Overlay = Layer.Parent
        D:Dismiss()
        Settle()
        Equal(D.Root, nil)
        Equal(Layer.Parent, nil)
        Equal(Overlay.Parent, nil)
        Equal(#D._connections, 0)
    end)
    Check("23 External root destruction", function()
        local D = New()
        local Overlay = D.Root.Parent.Parent
        D.Root:Destroy()
        Settle()
        assert(D:IsDestroyed())
        Equal(Overlay.Parent, nil)
    end)
    Check("24 Owner destruction", function()
        local D = New()
        local Overlay = D.Root.Parent.Parent
        Owner:Destroy()
        Settle()
        assert(D:IsDestroyed())
        Equal(Overlay.Parent, nil)
    end)
end

