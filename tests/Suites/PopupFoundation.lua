-- AstralFlow UI | Permanent regression suite
return function(Context)
    local RS = game:GetService("ReplicatedStorage")
    local AstralFlow = assert(RS:WaitForChild("AstralFlow", 10))
    local PopupModule = require(AstralFlow.Overlays.Popup)
    local Theme = require(AstralFlow.Core.Theme)
    local Tracked = {}

    local Popup = {}
    function Popup.new(Config)
        local Object = PopupModule.new(Config)
        table.insert(Tracked, Object)
        return Object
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

    local function Reject(Config, Text)
        local Ok, Error = pcall(Popup.new, Config)
        assert(not Ok and string.find(tostring(Error), Text, 1, true), tostring(Error))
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


    Check("Default state and content", function()
        local Object = Popup.new()
        assert(Object:GetTitle() == "Popup" and Object:GetDescription() == "")
        assert(Object:GetState() == "Visible" and Object:IsVisible())
        assert(not Object:IsDestroyed() and Object:GetCloseReason() == nil)
        assert(Object:GetTheme() == "Dark" and #Object:GetButtons() == 0)
        assert(Object:GetIcon() == nil and Object:GetImage() == nil)
    end)

    Check("Default geometry and flags", function()
        local Object = Popup.new()
        assert(Object:GetSize() == Vector2.new(380, 260))
        assert(Object:GetMinSize() == Vector2.new(240, 140))
        assert(Object:GetMaxSize() == nil and Object:GetPosition() == nil)
        assert(Object:IsDraggable() and not Object:IsResizable())
    end)

    Check("Custom geometry, content and flags", function()
        local Object = Popup.new({
            Title = "Release notes", Description = "New features", Icon = "megaphone",
            Image = "rbxassetid://123", Size = Vector2.new(480, 300),
            MinSize = Vector2.new(300, 200), MaxSize = Vector2.new(700, 500),
            Position = Vector2.new(-5, 60), Draggable = false, Resizable = true,
        })
        assert(Object:GetTitle() == "Release notes" and Object:GetDescription() == "New features")
        assert(Object:GetIcon() == "megaphone" and Object:GetImage() == "rbxassetid://123")
        assert(Object:GetSize() == Vector2.new(480, 300))
        assert(Object:GetMinSize() == Vector2.new(300, 200))
        assert(Object:GetMaxSize() == Vector2.new(700, 500))
        assert(Object:GetPosition() == Vector2.new(-5, 60))
        assert(not Object:IsDraggable() and Object:IsResizable())
    end)

    Check("Omitted size clamps to supplied bounds", function()
        assert(Popup.new({MaxSize = Vector2.new(350, 240)}):GetSize() == Vector2.new(350, 240))
        assert(Popup.new({MinSize = Vector2.new(450, 300)}):GetSize() == Vector2.new(450, 300))
    end)

    Check("Non-table config is rejected", function()
        Reject(false, "config must be a table")
    end)

    Check("Blank and non-string titles are rejected", function()
        Reject({Title = "  "}, "Title")
        Reject({Title = false}, "Title")
    end)

    Check("Invalid text fields and interaction flags are rejected", function()
        Reject({Description = false}, "Description")
        Reject({Icon = true}, "Icon")
        Reject({Image = {}}, "Image")
        Reject({Resizable = 1}, "Resizable")
        Reject({Draggable = "no"}, "Draggable")
    end)

    Check("Unknown and invalid themes are rejected", function()
        Reject({Theme = "__PopupUnknownTheme__"}, "Unknown theme")
        Reject({Theme = true}, "Theme")
    end)

    Check("Invalid accent and close callback are rejected", function()
        Reject({Accent = "red"}, "Accent")
        Reject({OnClose = false}, "OnClose")
    end)

    Check("Invalid vector type and non-finite positions are rejected", function()
        Reject({Size = 380}, "Size")
        Reject({Position = Vector2.new(math.huge, 1)}, "Position must be finite")
        Reject({Position = Vector2.new(0 / 0, 1)}, "Position must be finite")
    end)

    Check("Non-positive bounds are rejected", function()
        Reject({MinSize = Vector2.new(0, 140)}, "MinSize must be positive")
        Reject({MaxSize = Vector2.new(600, -1)}, "MaxSize must be positive")
    end)

    Check("Contradictory bounds and out-of-range size are rejected", function()
        Reject({MaxSize = Vector2.new(239, 500)}, "MaxSize must not be smaller")
        Reject({Size = Vector2.new(100, 500)}, "Size must be within")
        Reject({Size = Vector2.new(401, 240), MaxSize = Vector2.new(400, 300)}, "Size must be within")
    end)

    Check("Button defaults and ordering", function()
        local Buttons = Popup.new({Buttons = {{Name = "First"}, {Name = "Second"}}}):GetButtons()
        assert(#Buttons == 2 and Buttons[1].Name == "First" and Buttons[2].Name == "Second")
        assert(Buttons[1].Style == "Primary" and Buttons[1].CloseOnClick and not Buttons[1].Disabled)
    end)

    Check("Explicit button options and callback are stored", function()
        local Callback = function() end
        local Buttons = Popup.new({Buttons = {{
            Name = "Dismiss", Style = "Danger", Callback = Callback,
            CloseOnClick = false, Disabled = true, Icon = "x",
        }}}):GetButtons()
        assert(Buttons[1].Style == "Danger" and Buttons[1].Callback == Callback)
        assert(not Buttons[1].CloseOnClick and Buttons[1].Disabled and Buttons[1].Icon == "x")
    end)

    Check("Sparse and associative buttons are rejected", function()
        Reject({Buttons = {[2] = {Name = "Sparse"}}}, "without gaps")
        Reject({Buttons = {A = {Name = "Associative"}}}, "must be an array")
        Reject({Buttons = true}, "must be an array")
    end)

    Check("Malformed individual buttons are rejected", function()
        Reject({Buttons = {"bad"}}, "button configs")
        Reject({Buttons = {{Name = ""}}}, "button Name")
        Reject({Buttons = {{Name = "OK", Style = "Unknown"}}}, "button Style")
        Reject({Buttons = {{Name = "OK", Callback = true}}}, "button Callback")
        Reject({Buttons = {{Name = "OK", Disabled = 1}}}, "button Disabled")
        Reject({Buttons = {{Name = "OK", CloseOnClick = 1}}}, "button CloseOnClick")
        Reject({Buttons = {{Name = "OK", Icon = false}}}, "button Icon")
    end)

    Check("Original config and nested buttons are isolated", function()
        local Config = {Title = "Before", Buttons = {{Name = "First"}}}
        local Object = Popup.new(Config)
        Config.Title = "After"
        Config.Buttons[1].Name = "Changed"
        table.clear(Config.Buttons)
        assert(Object:GetTitle() == "Before" and Object:GetButtons()[1].Name == "First")
    end)

    Check("Button snapshots do not expose owned data", function()
        local Object = Popup.new({Buttons = {{Name = "Original"}}})
        local Copy = Object:GetButtons()
        Copy[1].Name = "Changed"
        table.clear(Copy)
        assert(Object:GetButtons()[1].Name == "Original")
    end)

    Check("Palette snapshots and theme registry are isolated", function()
        local Object = Popup.new()
        local Palette = Object:GetPalette()
        Palette.Accent = Color3.fromRGB(255, 0, 0)
        assert(Object:GetPalette().Accent == Theme.Get("Dark").Accent)
        assert(Object:GetPalette().Accent == Popup.new():GetPalette().Accent)
    end)

    Check("Theme and accent updates preserve the override", function()
        local Accent = Color3.fromRGB(123, 50, 220)
        local Object = Popup.new({Theme = "Light", Accent = Accent})
        assert(Object:GetTheme() == "Light" and Object:GetPalette().Accent == Accent)
        assert(Object:SetTheme("Dark") and Object:GetPalette().Accent == Accent)
        assert(Object:SetAccent(nil) and Object:GetPalette().Accent == Theme.Get("Dark").Accent)
    end)

    Check("Invalid theme or accent update leaves the popup unchanged", function()
        local Object = Popup.new()
        assert(not Object:SetTheme("__PopupUnknownTheme__"))
        assert(not Object:SetAccent(false))
        assert(Object:GetTheme() == "Dark" and Object:GetPalette().Accent == Theme.Get("Dark").Accent)
    end)

    Check("Text can be updated and invalid updates preserve its value", function()
        local Object = Popup.new()
        assert(Object:SetTitle("Updated") and Object:SetDescription("Details"))
        assert(not Object:SetTitle(" ") and not Object:SetDescription(false))
        assert(Object:GetTitle() == "Updated" and Object:GetDescription() == "Details")
    end)

    Check("Show and hide change state only once", function()
        local Object = Popup.new()
        assert(not Object:Show())
        assert(Object:Hide() and Object:GetState() == "Hidden" and not Object:IsVisible())
        assert(not Object:Hide())
        assert(Object:Show() and Object:GetState() == "Visible")
    end)

    Check("Toggle works independently on multiple popups", function()
        local A, B = Popup.new(), Popup.new()
        assert(A:Toggle() and not A:IsVisible() and B:IsVisible())
        assert(A:Toggle() and A:IsVisible() and B:IsVisible())
    end)

    Check("Hide does not call OnClose", function()
        local Count = 0
        local Object = Popup.new({OnClose = function() Count += 1 end})
        Object:Hide()
        Object:Show()
        assert(Count == 0)
    end)

    Check("Close is terminal and reports Closed once", function()
        local Count, Reason = 0, nil
        local Object = Popup.new({OnClose = function(Value) Count += 1; Reason = Value end})
        assert(Object:Close())
        assert(not Object:Close() and not Object:Destroy())
        assert(Object:IsDestroyed() and not Object:IsVisible())
        assert(Count == 1 and Reason == "Closed" and Object:GetCloseReason() == "Closed")
    end)

    Check("Destroy is terminal from the hidden state", function()
        local Object = Popup.new()
        Object:Hide()
        assert(Object:Destroy() and Object:GetCloseReason() == "Destroyed")
        assert(not Object:Show() and not Object:Hide() and not Object:Toggle())
    end)

    Check("Terminal setters cannot mutate previous values", function()
        local Object = Popup.new()
        Object:Destroy()
        assert(not Object:SetTitle("Changed") and not Object:SetDescription("Changed"))
        assert(not Object:SetTheme("Light") and not Object:SetAccent(Color3.fromRGB(255, 0, 0)))
        assert(Object:GetTitle() == "Popup" and Object:GetTheme() == "Dark")
    end)

    Check("Reentrant callback sees terminal state and released buttons", function()
        local Object
        local Clean, Count = false, 0
        Object = Popup.new({
            Buttons = {{Name = "Unused", Callback = function() end}},
            OnClose = function()
                Count += 1
                Clean = Object:IsDestroyed() and #Object:GetButtons() == 0
                    and not Object:Close() and not Object:Destroy()
            end,
        })
        assert(Object:Destroy() and Clean and Count == 1)
    end)

    Check("Throwing OnClose is protected (one expected warning)", function()
        local Count = 0
        local Object = Popup.new({OnClose = function()
            Count += 1
            error("Intentional Stage 9.6.2 callback error")
        end})
        assert(Object:Close())
        assert(Object:IsDestroyed() and Count == 1 and not Object:Destroy())
    end)

    Check("Close and destroy do not execute button callbacks", function()
        local Count = 0
        local Object = Popup.new({Buttons = {{Name = "Never activate", Callback = function() Count += 1 end}}})
        Object:Close()
        assert(Count == 0)
    end)

    Check("Construction does not mount a Popup or create a Window", function()
        local PlayerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
        local Before = #PlayerGui:GetChildren()
        local Object = Popup.new()
        Object:Hide()
        Object:Show()
        Object:Destroy()
        assert(#PlayerGui:GetChildren() == Before)
    end)
end
