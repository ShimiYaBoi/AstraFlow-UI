-- AstralFlow UI | Permanent regression suite
return function(Context)
    local RS = game:GetService("ReplicatedStorage")
    local PlayerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    local AstralFlow = RS:WaitForChild("AstralFlow", 10)
    assert(AstralFlow, "Missing ReplicatedStorage.AstralFlow")
    local Overlays = AstralFlow:WaitForChild("Overlays", 10)
    assert(Overlays, "Missing AstralFlow.Overlays")
    local PopupModule = Overlays:WaitForChild("Popup", 10)
    assert(PopupModule and PopupModule:IsA("ModuleScript"), "Missing Popup ModuleScript")
    local Popup = require(PopupModule)
    local Theme = require(AstralFlow.Core.Theme)
    local Icons = require(AstralFlow.Utilities.Icons)
    local Tracked = {}

    local function New(Settings, Mount)
        local Object = Popup.new(Settings)
        table.insert(Tracked, Object)
        if Mount == false then return Object end
        local Gui = Object:_mount(PlayerGui)
        return Object, Gui, Gui.Panel
    end

    local function Clear()
        local Errors = {}
        for _, Object in ipairs(Tracked) do
            local Ok, Problem = pcall(Object.Destroy, Object)
            if not Ok then table.insert(Errors, tostring(Problem)) end
        end
        table.clear(Tracked)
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


    Check("Mount creates one standalone ScreenGui and no full-screen backdrop", function()
        local Object, Gui, Panel = New()
        assert(Gui.Parent == PlayerGui and Gui:IsA("ScreenGui"))
        assert(Object:_getGui() == Gui and Panel:IsA("Frame"))
        assert(#Gui:GetChildren() == 1 and not Panel.Header.Close.Modal)
        -- The inset header and inside stroke must not extend past the shell.
        assert(Panel.UIStroke.BorderStrokePosition == Enum.BorderStrokePosition.Inner)
        assert(Panel.Header.Position == UDim2.fromOffset(1, 1))
        assert(Panel.Header.Size == UDim2.new(1, -2, 0, 43))
        local Corners = Panel.Header.UICorner
        assert(Corners.TopLeftRadius == UDim.new(0, 11) and Corners.TopRightRadius == UDim.new(0, 11))
        assert(Corners.BottomLeftRadius == UDim.new(0, 0) and Corners.BottomRightRadius == UDim.new(0, 0))
    end)

    Check("Unmounted construction is still data-only", function()
        local Object = New({}, false)
        assert(Object:_getGui() == nil and Object:IsVisible())
    end)

    Check("Repeated mount on the same parent reuses the GUI", function()
        local Object, Gui = New()
        assert(Object:_mount(PlayerGui) == Gui)
    end)

    Check("Invalid parent is rejected without changing Popup state", function()
        local Object = New({}, false)
        local Ok = pcall(Object._mount, Object, workspace)
        assert(not Ok and Object:_getGui() == nil and Object:IsVisible())
    end)

    Check("Destroyed popup cannot mount", function()
        local Object = New({}, false)
        Object:Destroy()
        assert(not pcall(Object._mount, Object, PlayerGui))
    end)

    Check("Default position is centered and configured size is rendered", function()
        local _, _, Panel = New({Size = Vector2.new(490, 290)})
        assert(Panel.AnchorPoint == Vector2.new(0.5, 0.5))
        assert(Panel.Position == UDim2.fromScale(0.5, 0.5))
        assert(Panel.Size == UDim2.fromOffset(490, 290))
    end)

    Check("Custom position is interpreted as a pixel offset", function()
        local _, _, Panel = New({Position = Vector2.new(24, 60)})
        assert(Panel.AnchorPoint == Vector2.zero and Panel.Position == UDim2.fromOffset(24, 60))
    end)

    Check("Title updates live without interpreting markup", function()
        local Object, _, Panel = New({Title = "Before"})
        local Label = Panel.Header.Title
        assert(Label.Text == "Before" and not Label.RichText)
        assert(Object:SetTitle("<b>After</b>") and Label.Text == "<b>After</b>")
        assert(Label.TextTruncate == Enum.TextTruncate.AtEnd)
    end)

    Check("Description reflows, wraps and hides when cleared", function()
        local Object, _, Panel = New()
        local Label = Panel.Body.Description
        assert(not Label.Visible and Label.TextWrapped and not Label.RichText)
        Object:SetDescription("Popup details")
        assert(Label.Visible and Label.Text == "Popup details")
        Object:SetDescription("")
        assert(not Label.Visible)
    end)

    Check("Header uses the shared Lucide icon sprite fields", function()
        local _, _, Panel = New({Icon = "megaphone"})
        local ExpectedIcon = assert(Icons.Get("megaphone"))
        local Icon = Panel.Header.Icon
        assert(Icon.Image == ExpectedIcon.Image and Icon.ImageRectSize == ExpectedIcon.ImageRectSize)
        assert(Icon.ImageRectOffset == ExpectedIcon.ImageRectOffset)
    end)

    Check("Unknown icon omits the image rather than raising", function()
        local _, _, Panel = New({Icon = "__unknown_popup_icon__"})
        assert(Panel.Header:FindFirstChild("Icon") == nil)
    end)

    Check("Banner preserves the asset and fits without stretching", function()
        local _, _, Panel = New({Image = "rbxassetid://123"})
        assert(Panel.Body.Banner.Image == "rbxassetid://123")
        assert(Panel.Body.Banner.ScaleType == Enum.ScaleType.Fit)
    end)

    Check("Body scrolls without moving the separate footer", function()
        local _, _, Panel = New({Description = string.rep("Long text ", 200), Buttons = {{Name = "Done"}}})
        assert(Panel.Body.ScrollingDirection == Enum.ScrollingDirection.Y)
        assert(Panel.Body.AutomaticCanvasSize == Enum.AutomaticSize.Y)
        assert(Panel.Actions.Parent == Panel and Panel.Actions.Visible)
        assert(Panel.Actions.ScrollingDirection == Enum.ScrollingDirection.X)
        assert(Panel.Actions.AutomaticCanvasSize == Enum.AutomaticSize.X)
    end)

    Check("Empty actions leave the footer hidden", function()
        local _, _, Panel = New()
        assert(not Panel.Actions.Visible)
        assert(Panel.Actions:FindFirstChild("Action1") == nil)
    end)

    Check("Button order, icons and alternate styles are rendered", function()
        local _, _, Panel = New({Buttons = {
            {Name = "First", Icon = "info"},
            {Name = "Cancel", Style = "Secondary"},
            {Name = "Delete", Style = "Danger"},
        }})
        local A, B, C = Panel.Actions.Action1, Panel.Actions.Action2, Panel.Actions.Action3
        local Palette = Theme.Get("Dark")
        assert(A.Label.Text == "First" and B.Label.Text == "Cancel" and C.Label.Text == "Delete")
        assert(A.LayoutOrder == 1 and B.LayoutOrder == 2 and C.LayoutOrder == 3)
        assert(A.Icon.Image == Icons.Get("info").Image)
        assert(A.BackgroundColor3 == Palette.Accent and B.BackgroundColor3 == Palette.Surface)
        assert(C.BackgroundColor3 == Palette.Error)
        assert(not A.Modal and not B.Modal and not C.Modal)
    end)

    Check("Disabled actions are not selectable or dispatched", function()
        local Count = 0
        local Object, _, Panel = New({Buttons = {{Name = "Locked", Disabled = true,
            Callback = function() Count += 1 end}}})
        local Action = Panel.Actions.Action1
        assert(not Action.Active and not Action.Selectable and not Action.AutoButtonColor)
        assert(not Object:_activateAction(1) and Count == 0 and Object:IsVisible())
    end)

    Check("Themes and accents repaint the mounted view", function()
        local Object, _, Panel = New({Icon = "info", Buttons = {{Name = "Okay"}}})
        assert(Object:SetTheme("Light") and Panel.BackgroundColor3 == Theme.Get("Light").Background)
        local Accent = Color3.fromRGB(15, 95, 180)
        assert(Object:SetAccent(Accent))
        assert(Panel.Header.Icon.ImageColor3 == Accent and Panel.Actions.Action1.BackgroundColor3 == Accent)
    end)

    Check("Hide, show, and mount-while-hidden sync ScreenGui.Enabled", function()
        local Object = New({}, false)
        Object:Hide()
        local Gui = Object:_mount(PlayerGui)
        assert(not Gui.Enabled)
        assert(Object:Show() and Gui.Enabled)
        assert(Object:Hide() and not Gui.Enabled)
    end)

    Check("Accepted action closes by default and calls OnClose once", function()
        local Count, Closed = 0, 0
        local Object, Gui = New({
            Buttons = {{Name = "Okay", Callback = function() Count += 1 end}},
            OnClose = function(Reason) if Reason == "Closed" then Closed += 1 end end,
        })
        assert(Object:_activateAction(1) and Count == 1 and Closed == 1)
        assert(Object:IsDestroyed() and Gui.Parent == nil and Object:_getGui() == nil)
        assert(not Object:_activateAction(1) and Count == 1)
    end)

    Check("Keep-open actions reject reentry and hidden dispatch", function()
        local Object, Count, Nested = nil, 0, nil
        Object = New({Buttons = {{Name = "Keep open", CloseOnClick = false, Callback = function()
            Count += 1
            Nested = Object:_activateAction(1)
        end}}})
        assert(Object:_activateAction(1) and Count == 1 and Nested == false and Object:IsVisible())
        Object:Hide()
        assert(not Object:_activateAction(1) and Count == 1)
    end)

    Check("Throwing action callback is protected (one expected warning)", function()
        local Object = New({Buttons = {{Name = "Throw", Callback = function()
            error("Intentional Stage 9.6.3 callback error")
        end}}})
        assert(Object:_activateAction(1) and Object:IsDestroyed())
    end)

    Check("Action may destroy its own popup without double close", function()
        local Object, Count = nil, 0
        Object = New({
            Buttons = {{Name = "Destroy", Callback = function() Object:Destroy() end}},
            OnClose = function() Count += 1 end,
        })
        assert(Object:_activateAction(1) and Object:GetCloseReason() == "Destroyed" and Count == 1)
    end)

    Check("External GUI destruction releases the Popup exactly once", function()
        local Count = 0
        local Object, Gui = New({OnClose = function() Count += 1 end})
        Gui:Destroy()
        -- Support both Immediate and Deferred signal behavior.
        for _ = 1, 5 do
            if Object:IsDestroyed() then break end
            task.wait()
        end
        assert(Object:IsDestroyed() and Object:_getGui() == nil and Count == 1)
        assert(not Object:Destroy() and Count == 1)
    end)

    Check("Closing one Popup does not close another", function()
        local A = New()
        local B, Gui = New()
        assert(A:Close())
        assert(B:IsVisible() and B:_getGui() == Gui and Gui.Parent == PlayerGui)
    end)
end
