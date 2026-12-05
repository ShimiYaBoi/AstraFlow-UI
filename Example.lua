
-- AstralFlow UI
-- Public API Example
-- Version: 0.1.0-alpha

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Library = require(
    ReplicatedStorage.AstralFlowStandalone
)

local Window = Library:CreateWindow({
    Title = "AstralFlow UI",
    Subtitle = "PUBLIC API EXAMPLE",
    Theme = "Dark",
    Size = UDim2.fromOffset(680, 440),
    Accent = Color3.fromRGB(151, 105, 255),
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

-- Sections

local General = Main:CreateSection({
    Name = "General",
    Icon = "settings",
})

local Movement = Main:CreateSection({
    Name = "Movement",
    Icon = "footprints",
})

local Advanced = Features:CreateSection({
    Name = "Advanced",
    Icon = "terminal",
})

local Appearance = Settings:CreateSection({
    Name = "Appearance",
    Icon = "palette",
})

local Information = About:CreateSection({
    Name = "Library Information",
    Icon = "info",
})

-- Temporary informational label

local Label = Instance.new("TextLabel")

Label.Size = UDim2.new(1, 0, 0, 40)
Label.BackgroundTransparency = 1
Label.Text = "AstralFlow UI " .. Library:GetVersion()
Label.TextColor3 = Information:GetPalette().Muted
Label.TextSize = 13
Label.Font = Enum.Font.Gotham
Label.TextWrapped = true
Label.Parent = Information.Content

-- Navigation

Window:SelectTab("Main")

-- Library information

print("Library:", Library.Name)
print("Version:", Library:GetVersion())
print("Available icons:", #Library:GetIcons())
print("Window count:", Library:GetWindowCount())
print("Tab count:", Window:GetTabCount())
print("Main sections:", Main:GetSectionCount())

-- Additional API examples

-- Window:SetTheme("Light")
-- Window:SetAccent(Color3.fromRGB(255, 80, 160))
-- Window:ResetAccent()
-- Window:SelectTab("Settings")
-- Movement:SetVisible(false)
-- Main:RemoveSection("Movement")
-- Window:RemoveTab("About")
-- Window:ClearTabs()
-- Window:Close()
-- Library:DestroyAll()
