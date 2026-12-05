
-- AstralFlow UI
-- Official Component Showcase
-- Version: 0.1.0-alpha
--
-- This example demonstrates all eight component types,
-- callbacks, themes, accents and dynamic updates.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Set to false to use the modular distribution.
local UseStandalone = true

local Library = require(
    ReplicatedStorage:WaitForChild(
        UseStandalone
            and "AstralFlowStandalone"
            or "AstralFlow"
    )
)

-- Window

local Window = Library:CreateWindow({
    Title = "AstralFlow UI",
    Subtitle = "COMPONENT SHOWCASE",
    Theme = "Dark",
    Size = Vector2.new(680, 440),
})

-- Tabs

local Main = Window:CreateTab({
    Name = "Main",
    Icon = "house",
})

local Features = Window:CreateTab({
    Name = "Features",
    Icon = "layers",
})

local Settings = Window:CreateTab({
    Name = "Settings",
    Icon = "settings",
})

local About = Window:CreateTab({
    Name = "About",
    Icon = "info",
})

-- Application state

local State = {
    Enabled = false,
    Speed = 50,
    Username = "Player",
    Mode = "Normal",
    Features = {"Animations"},
}

-- MAIN TAB

local General = Main:CreateSection({
    Name = "General Controls",
    Icon = "settings",
})

-- Forward declarations for cross-component callbacks.

local SpeedSlider
local StatusLabel
local Summary
local ModeDropdown
local UsernameInput

local function UpdateSummary()
    if not Summary then
        return
    end

    Summary:SetText(string.format(
        "Username: %s\nSpeed: %d\nMode: %s\nControls: %s",
        State.Username,
        State.Speed,
        State.Mode,
        State.Enabled and "Enabled" or "Disabled"
    ))
end

-- Toggle

local EnabledToggle = General:CreateToggle({
    Name = "Enable Controls",
    Description = "Enable or disable the speed slider.",
    Icon = "power",
    Default = false,

    Callback = function(Value)
        State.Enabled = Value

        SpeedSlider:SetEnabled(Value)

        StatusLabel:SetText(
            Value and "Enabled" or "Disabled"
        )

        UpdateSummary()
    end,
})

-- Slider

SpeedSlider = General:CreateSlider({
    Name = "Speed",
    Description = "Drag the slider or enter a value.",
    Icon = "gauge",
    Min = 0,
    Max = 100,
    Default = 50,
    Increment = 1,
    Enabled = false,

    Callback = function(Value)
        State.Speed = Value
        UpdateSummary()
    end,
})

-- Input

UsernameInput = General:CreateInput({
    Name = "Username",
    Icon = "user",
    Default = "Player",
    Placeholder = "Enter your username...",
    MaxLength = 24,
    AllowEmpty = false,
    CallbackMode = "Changed",

    Callback = function(Value)
        State.Username = Value
        UpdateSummary()
    end,
})

-- Single-selection dropdown

ModeDropdown = General:CreateDropdown({
    Name = "Mode",
    Description = "Choose a predefined speed.",
    Icon = "list",
    Options = {
        "Normal",
        "Fast",
        "Extreme",
    },
    Default = "Normal",

    Callback = function(Value)
        State.Mode = Value

        local Speeds = {
            Normal = 50,
            Fast = 75,
            Extreme = 100,
        }

        if Speeds[Value] then
            SpeedSlider:SetValue(Speeds[Value])
        end

        UpdateSummary()
    end,
})

-- Button

General:CreateButton({
    Name = "Apply Settings",
    Description = "Apply the current configuration.",
    Icon = "check",

    Callback = function()
        StatusLabel:SetText("Applied")
        UpdateSummary()

        print("[AstralFlow] Settings applied")
        print("Username:", State.Username)
        print("Speed:", State.Speed)
        print("Mode:", State.Mode)
    end,
})

General:CreateButton({
    Name = "Reset Controls",
    Icon = "rotate-ccw",

    Callback = function()
        EnabledToggle:SetValue(false)
        UsernameInput:SetValue("Player")
        ModeDropdown:SetValue("Normal")
        SpeedSlider:SetValue(50)

        StatusLabel:SetText("Reset")
        UpdateSummary()
    end,
})

-- Divider

General:CreateDivider({
    Text = "Application Status",
})

-- Label

StatusLabel = General:CreateLabel({
    Name = "Status",
    Text = "Ready",
    Icon = "activity",
})

-- Paragraph

Summary = General:CreateParagraph({
    Name = "Configuration Summary",
    Icon = "clipboard",
    Text = "",
})

UpdateSummary()

-- FEATURES TAB

local FeatureSection = Features:CreateSection({
    Name = "Feature Selection",
    Icon = "layers",
})

local SelectedLabel

local FeatureDropdown = FeatureSection:CreateDropdown({
    Name = "Enabled Features",
    Description = "Select multiple options.",
    Icon = "list-checks",

    Options = {
        "Animations",
        "Effects",
        "Sounds",
        "Particles",
        "Shadows",
        "Bloom",
    },

    Default = {"Animations"},
    Multi = true,
    Searchable = true,
    MaxVisibleOptions = 4,
    CloseOnSelect = false,

    Callback = function(Values)
        State.Features = table.clone(Values)

        SelectedLabel:SetText(
            tostring(#Values)
        )
    end,
})

SelectedLabel = FeatureSection:CreateLabel({
    Name = "Selected Features",
    Text = tostring(#State.Features),
    Icon = "check",
})

FeatureSection:CreateButton({
    Name = "Select All",
    Icon = "check-square",

    Callback = function()
        FeatureDropdown:SelectAll()
    end,
})

FeatureSection:CreateButton({
    Name = "Clear Selection",
    Icon = "x",

    Callback = function()
        FeatureDropdown:Clear()
    end,
})

-- Dynamic component demonstration

local DynamicSection = Features:CreateSection({
    Name = "Dynamic Components",
    Icon = "plus",
})

local DynamicLabels = {}
local NextLabel = 0

DynamicSection:CreateButton({
    Name = "Add Label",
    Icon = "plus",

    Callback = function()
        NextLabel += 1

        local Label = DynamicSection:CreateLabel({
            Name = "Dynamic " .. NextLabel,
            Text = "Created at runtime",
        })

        table.insert(DynamicLabels, Label)
    end,
})

DynamicSection:CreateButton({
    Name = "Remove Last Label",
    Icon = "minus",

    Callback = function()
        local Label = table.remove(DynamicLabels)

        if Label then
            DynamicSection:RemoveComponent(Label)
        end
    end,
})

DynamicSection:CreateButton({
    Name = "Clear Dynamic Labels",
    Icon = "trash-2",

    Callback = function()
        for _, Label in DynamicLabels do
            DynamicSection:RemoveComponent(Label)
        end

        table.clear(DynamicLabels)
    end,
})

DynamicSection:CreateDivider()

-- SETTINGS TAB

local Appearance = Settings:CreateSection({
    Name = "Appearance",
    Icon = "palette",
})

local ThemeDropdown = Appearance:CreateDropdown({
    Name = "Theme",
    Icon = "palette",
    Options = Library:GetThemes(),
    Default = "Dark",

    Callback = function(Value)
        Window:SetTheme(Value)
    end,
})

local Accents = {
    Purple = Color3.fromRGB(151, 105, 255),
    Blue = Color3.fromRGB(80, 180, 255),
    Pink = Color3.fromRGB(255, 80, 160),
    Green = Color3.fromRGB(80, 200, 140),
    Orange = Color3.fromRGB(255, 160, 80),
}

local AccentDropdown = Appearance:CreateDropdown({
    Name = "Accent Color",
    Icon = "paintbrush",

    Options = {
        "Purple",
        "Blue",
        "Pink",
        "Green",
        "Orange",
    },

    Default = "Purple",

    Callback = function(Value)
        if Accents[Value] then
            Window:SetAccent(Accents[Value])
        end
    end,
})

Appearance:CreateButton({
    Name = "Reset Appearance",
    Icon = "rotate-ccw",

    Callback = function()
        Window:SetTheme("Dark")
        Window:ResetAccent()

        ThemeDropdown:SetValue("Dark", true)
        AccentDropdown:SetValue("Purple", true)
    end,
})

-- Window management

local WindowControls = Settings:CreateSection({
    Name = "Window Controls",
    Icon = "monitor",
})

WindowControls:CreateButton({
    Name = "Minimize Window",
    Icon = "minus",

    Callback = function()
        Window:Minimize()
    end,
})

WindowControls:CreateButton({
    Name = "Maximize Window",
    Icon = "maximize",

    Callback = function()
        Window:Maximize()
    end,
})

WindowControls:CreateButton({
    Name = "Restore Window",
    Icon = "minimize",

    Callback = function()
        Window:Restore()
    end,
})

WindowControls:CreateDivider()

WindowControls:CreateButton({
    Name = "Close Window",
    Description = "Destroy this example and its components.",
    Icon = "x",

    Callback = function()
        Window:Close()
    end,
})

-- ABOUT TAB

local Information = About:CreateSection({
    Name = "Library Information",
    Icon = "info",
})

Information:CreateLabel({
    Name = "Library",
    Text = Library.Name,
})

Information:CreateLabel({
    Name = "Version",
    Text = Library:GetVersion(),
    Icon = "tag",
})

Information:CreateLabel({
    Name = "Distribution",
    Text = UseStandalone and "Standalone" or "Modular",
})

Information:CreateLabel({
    Name = "Component Types",
    Text = "8",
    Icon = "layers",
})

Information:CreateLabel({
    Name = "Available Icons",
    Text = tostring(#Library:GetIcons()),
    Icon = "image",
})

Information:CreateDivider({
    Text = "About",
})

Information:CreateParagraph({
    Name = "AstralFlow UI",
    Icon = "sparkles",

    Text = "AstralFlow UI is a modular Roblox UI library "
        .. "with customizable themes, Lucide icons, "
        .. "animated interfaces and reusable components.",
})

Information:CreateParagraph({
    Name = "Getting Started",

    Text = "Create a window using Library:CreateWindow(), "
        .. "add tabs and sections, then populate them "
        .. "with components. Each component exposes "
        .. "methods for updating its state at runtime.",
})

Information:CreateParagraph({
    Name = "Available Components",

    Text = "Button, Toggle, Slider, Input, Dropdown, "
        .. "Label, Paragraph and Divider.",
})

-- Select the initial tab.

Window:SelectTab("Main")

print("[AstralFlow] Component showcase loaded")
print("[AstralFlow] Version:", Library:GetVersion())

-- Additional API examples:
--
-- Window:SetTitle("My Application")
-- Window:SetTheme("Light")
-- Window:SetAccent(Color3.fromRGB(255, 80, 160))
-- Window:ResetAccent()
-- Window:SelectTab("Settings")
--
-- EnabledToggle:SetValue(true)
-- SpeedSlider:SetValue(75)
-- UsernameInput:SetValue("Astral")
--
-- General:SetVisible(false)
-- General:GetComponents()
-- General:GetComponentCount()
--
-- Window:Close()
-- Library:DestroyAll()
