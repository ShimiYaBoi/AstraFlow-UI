
-- AstralFlow UI
-- Stage 8.8.4: Mixed Component Integration

return function(Context)
	local Library = Context.Library

	local function Test(Name, Callback)
		return Context:Test(Name, Callback)
	end

	local function CreateApplication(Title)
		local App = {}

		App.State = {
			Enabled = false,
			Speed = 50,
			Username = "Player",
			Mode = "Normal",
			Applied = 0,
		}

		App.Window = Library:CreateWindow({
			Title = Title,
			Subtitle = "MIXED INTEGRATION TEST",
			Size = Vector2.new(680, 440),
			Theme = "Dark",
		})

		App.Main = App.Window:CreateTab({
			Name = "Main",
			Icon = "house",
		})

		App.Settings = App.Window:CreateTab({
			Name = "Settings",
			Icon = "settings",
		})

		App.Controls = App.Main:CreateSection({
			Name = "Controls",
		})

		App.Appearance = App.Settings:CreateSection({
			Name = "Appearance",
		})

		local function UpdateSummary()
			App.Summary:SetText(string.format(
				"%s | %d | %s",
				App.State.Username,
				App.State.Speed,
				App.State.Mode
			))
		end

		App.Toggle = App.Controls:CreateToggle({
			Name = "Enabled",
			Default = false,

			Callback = function(Value)
				App.State.Enabled = Value
				App.Slider:SetEnabled(Value)
				App.Status:SetText(
					Value and "Enabled" or "Disabled"
				)
			end,
		})

		App.Slider = App.Controls:CreateSlider({
			Name = "Speed",
			Min = 0,
			Max = 100,
			Default = 50,
			Increment = 1,
			Enabled = false,

			Callback = function(Value)
				App.State.Speed = Value
				UpdateSummary()
			end,
		})

		App.Input = App.Controls:CreateInput({
			Name = "Username",
			Default = "Player",

			Callback = function(Value)
				App.State.Username = Value
				UpdateSummary()
			end,
		})

		App.Dropdown = App.Controls:CreateDropdown({
			Name = "Mode",
			Options = {
				"Normal",
				"Fast",
				"Extreme",
			},
			Default = "Normal",

			Callback = function(Value)
				App.State.Mode = Value

				if Value == "Normal" then
					App.Slider:SetValue(50)
				elseif Value == "Fast" then
					App.Slider:SetValue(75)
				elseif Value == "Extreme" then
					App.Slider:SetValue(100)
				end

				UpdateSummary()
			end,
		})

		App.Button = App.Controls:CreateButton({
			Name = "Apply Settings",

			Callback = function()
				App.State.Applied += 1
				App.Status:SetText("Applied")
				UpdateSummary()
			end,
		})

		App.Divider = App.Controls:CreateDivider({
			Name = "Separator",
			Text = "Status",
		})

		App.Status = App.Controls:CreateLabel({
			Name = "Status",
			Text = "Ready",
		})

		App.Summary = App.Controls:CreateParagraph({
			Name = "Summary",
			Text = "Current application settings.",
		})

		App.ThemeSelector =
			App.Appearance:CreateDropdown({
				Name = "Theme",
				Options = {"Dark", "Light"},
				Default = "Dark",

				Callback = function(Value)
					App.Window:SetTheme(Value)
				end,
			})

		return App
	end

	local function CheckPalette(App)
		local Palette = App.Window:GetPalette()

		for _, Tab in App.Window:GetTabs() do
			for _, Section in Tab:GetSections() do
				for _, Component in Section:GetComponents() do
					local Colors = Component:GetPalette()

					assert(Colors.Accent == Palette.Accent)
					assert(Colors.Input == Palette.Input)
					assert(Colors.Text == Palette.Text)
					assert(Colors.Border == Palette.Border)
				end
			end
		end
	end

	local A = CreateApplication("Application A")
	local B

	-- 01
	Test("Complete application construction", function()
		assert(A.Window:GetTabCount() == 2)
		assert(A.Controls:GetComponentCount() == 8)
		assert(A.Appearance:GetComponentCount() == 1)
		assert(Library:GetWindowCount() == 1)
	end)

	-- 02
	Test("Mixed component ordering", function()
		local Expected = {
			"Toggle",
			"Slider",
			"Input",
			"Dropdown",
			"Button",
			"Divider",
			"Label",
			"Paragraph",
		}

		for Index, Component in A.Controls:GetComponents() do
			assert(Component:GetType() == Expected[Index])
			assert(Component.Root.LayoutOrder == Index)
			assert(Component.Root.Parent == A.Controls.Content)
		end
	end)

	-- 03
	Test("Initial application state", function()
		assert(A.Toggle:GetValue() == false)
		assert(A.Slider:GetValue() == 50)
		assert(not A.Slider:IsEnabled())
		assert(A.Input:GetValue() == "Player")
		assert(A.Dropdown:GetValue() == "Normal")
		assert(A.Status:GetText() == "Ready")
	end)

	-- 04
	Test("Toggle enables another component", function()
		A.Toggle:SetValue(true)

		assert(A.State.Enabled)
		assert(A.Slider:IsEnabled())
		assert(A.Status:GetText() == "Enabled")
	end)

	-- 05
	Test("Toggle disables another component", function()
		A.Toggle:SetValue(false)

		assert(not A.State.Enabled)
		assert(not A.Slider:IsEnabled())
		assert(A.Status:GetText() == "Disabled")

		A.Toggle:SetValue(true)
	end)

	-- 06
	Test("Slider updates shared application state", function()
		A.Slider:SetValue(65)

		assert(A.State.Speed == 65)
		assert(A.Summary:GetText() == "Player | 65 | Normal")
	end)

	-- 07
	Test("Input updates application summary", function()
		A.Input:SetValue("Astral")

		assert(A.State.Username == "Astral")
		assert(A.Summary:GetText() == "Astral | 65 | Normal")
	end)

	-- 08
	Test("Dropdown changes slider value", function()
		A.Dropdown:SetValue("Fast")

		assert(A.State.Mode == "Fast")
		assert(A.Slider:GetValue() == 75)
		assert(A.State.Speed == 75)
	end)

	-- 09
	Test("Nested callback propagation", function()
		A.Dropdown:SetValue("Extreme")

		assert(A.Slider:GetValue() == 100)
		assert(A.State.Speed == 100)
		assert(A.Summary:GetText() == "Astral | 100 | Extreme")
	end)

	-- 10
	Test("Button reads shared application state", function()
		assert(A.Button:Fire())

		assert(A.State.Applied == 1)
		assert(A.Status:GetText() == "Applied")
		assert(A.Summary:GetText() == "Astral | 100 | Extreme")
	end)

	-- 11
	Test("Silent update prevents callback cascade", function()
		A.Slider:SetValue(20, true)

		assert(A.Slider:GetValue() == 20)
		assert(A.State.Speed == 100)
		assert(A.Summary:GetText() == "Astral | 100 | Extreme")

		A.Slider:SetValue(100, true)
	end)

	-- 12
	Test("Disabled button blocks application action", function()
		A.Button:SetEnabled(false)

		assert(not A.Button:Fire())
		assert(A.State.Applied == 1)

		A.Button:SetEnabled(true)
		assert(A.Button:Fire())
		assert(A.State.Applied == 2)
	end)

	-- 13
	Test("Cross-tab theme callback", function()
		A.Window:SelectTab(A.Settings)
		A.ThemeSelector:SetValue("Light")

		assert(A.Window:GetTheme() == "Light")
		CheckPalette(A)
	end)

	-- 14
	Test("Accent propagation across tabs", function()
		local Accent = Color3.fromRGB(255, 80, 160)

		A.Window:SetAccent(Accent)

		assert(A.Window:GetPalette().Accent == Accent)
		CheckPalette(A)
	end)

	-- 15
	Test("Custom accent survives theme change", function()
		local Accent = A.Window:GetPalette().Accent

		A.ThemeSelector:SetValue("Dark")

		assert(A.Window:GetTheme() == "Dark")
		assert(A.Window:GetPalette().Accent == Accent)
		CheckPalette(A)
	end)

	-- 16
	Test("Accent reset across all components", function()
		A.Window:ResetAccent()

		assert(
			A.Window:GetPalette().Accent
				== Library:GetTheme("Dark").Accent
		)

		CheckPalette(A)
	end)

	-- 17
	Test("Tab switching preserves component state", function()
		A.Window:SelectTab(A.Main)
		A.Window:SelectTab(A.Settings)
		A.Window:SelectTab(A.Main)

		assert(A.Window:GetActiveTab() == A.Main)
		assert(A.Main.Page.Visible)
		assert(not A.Settings.Page.Visible)

		assert(A.Input:GetValue() == "Astral")
		assert(A.Slider:GetValue() == 100)
		assert(A.Dropdown:GetValue() == "Extreme")
	end)

	-- 18
	Test("Dynamic component inherits current palette", function()
		local Dynamic = A.Controls:CreateLabel({
			Name = "Dynamic",
			Text = "Created at runtime",
		})

		assert(A.Controls:GetComponentCount() == 9)
		assert(Dynamic.Root.LayoutOrder == 9)
		assert(
			Dynamic:GetPalette().Accent
				== A.Window:GetPalette().Accent
		)

		assert(A.Controls:RemoveComponent(Dynamic))
		assert(Dynamic:IsDestroyed())
		assert(A.Controls:GetComponentCount() == 8)
	end)

	-- 19
	Test("Cross-section registry isolation", function()
		local Extra = A.Main:CreateSection({
			Name = "Extra",
		})

		local Label = Extra:CreateLabel({
			Name = "Status",
			Text = "Independent",
		})

		assert(Extra:GetComponent("Status") == Label)
		assert(A.Controls:GetComponent("Status") == A.Status)

		assert(A.Main:RemoveSection(Extra))
		assert(Label:IsDestroyed())
		assert(not A.Status:IsDestroyed())
	end)

	-- 20
	Test("Multiple complete applications", function()
		B = CreateApplication("Application B")

		assert(Library:GetWindowCount() == 2)
		assert(B.Controls:GetComponentCount() == 8)
		assert(B.Status ~= A.Status)
		assert(B.State ~= A.State)
	end)

	-- 21
	Test("Application state isolation", function()
		B.Toggle:SetValue(true)
		B.Input:SetValue("Second")
		B.Dropdown:SetValue("Fast")

		assert(B.State.Username == "Second")
		assert(B.State.Speed == 75)

		assert(A.State.Username == "Astral")
		assert(A.State.Speed == 100)
		assert(A.State.Mode == "Extreme")
	end)

	-- 22
	Test("Independent application themes", function()
		A.Window:SetTheme("Light")
		B.Window:SetTheme("Dark")

		assert(A.Window:GetTheme() == "Light")
		assert(B.Window:GetTheme() == "Dark")

		CheckPalette(A)
		CheckPalette(B)
	end)

	-- 23
	Test("Independent application accents", function()
		local AccentA = Color3.fromRGB(255, 80, 160)
		local AccentB = Color3.fromRGB(80, 180, 255)

		A.Window:SetAccent(AccentA)
		B.Window:SetAccent(AccentB)

		assert(A.Status:GetPalette().Accent == AccentA)
		assert(B.Status:GetPalette().Accent == AccentB)

		CheckPalette(A)
		CheckPalette(B)
	end)

	-- 24
	Test("Rapid mixed-component state changes", function()
		for Index = 1, 50 do
			A.Toggle:SetValue(Index % 2 == 0)
			A.Input:SetValue("Player" .. Index)

			A.Dropdown:SetValue(
				Index % 2 == 0 and "Fast" or "Normal"
			)

			A.Slider:SetValue(Index)

			if Index % 10 == 0 then
				task.wait()
			end
		end

		assert(A.Toggle:GetValue())
		assert(A.Slider:IsEnabled())
		assert(A.State.Username == "Player50")
		assert(A.State.Speed == 50)
		assert(A.State.Mode == "Fast")
		assert(A.Summary:GetText() == "Player50 | 50 | Fast")
	end)

	-- 25
	Test("Rapid mixed-theme changes", function()
		for Index = 1, 30 do
			A.Window:SetTheme(
				Index % 2 == 0 and "Dark" or "Light"
			)

			A.Window:SetAccent(
				Color3.fromRGB(Index * 8, 100, 180)
			)

			if Index % 5 == 0 then
				task.wait()
			end
		end

		A.Window:SetTheme("Dark")
		A.Window:ResetAccent()

		CheckPalette(A)
		CheckPalette(B)
	end)

	-- 26
	Test("Dynamic section cleanup", function()
		local Section = A.Main:CreateSection({
			Name = "Temporary",
		})

		local Components = {
			Section:CreateButton({Name = "Button"}),
			Section:CreateToggle({Name = "Toggle"}),
			Section:CreateSlider({Name = "Slider"}),
			Section:CreateInput({Name = "Input"}),
			Section:CreateDropdown({Name = "Dropdown"}),
			Section:CreateLabel({Name = "Label"}),
			Section:CreateParagraph({Name = "Paragraph"}),
			Section:CreateDivider(),
		}

		Section:ClearComponents()

		assert(Section:GetComponentCount() == 0)

		for _, Component in Components do
			assert(Component:IsDestroyed())
			assert(Component.Root.Parent == nil)
			assert(#Component._connections == 0)
		end

		assert(A.Main:RemoveSection(Section))
		assert(A.Controls:GetComponentCount() == 8)
	end)

	-- 27
	Test("Closing one application preserves another", function()
		local Components = A.Controls:GetComponents()

		A.Window:Close()

		for _, Component in Components do
			assert(Component:IsDestroyed())
			assert(Component.Root.Parent == nil)
			assert(#Component._connections == 0)
		end

		assert(A.ThemeSelector:IsDestroyed())
		assert(A.Controls:GetComponentCount() == 0)
		assert(Library:GetWindowCount() == 1)

		assert(not B.Window.IsClosed)
		assert(B.Controls:GetComponentCount() == 8)
		assert(not B.Status:IsDestroyed())
	end)

	-- 28
	Test("Surviving application remains functional", function()
		B.Dropdown:SetValue("Extreme")
		B.Input:SetValue("Survivor")

		assert(B.Button:Fire())
		assert(B.State.Applied == 1)
		assert(B.State.Speed == 100)
		assert(B.Status:GetText() == "Applied")

		assert(
			B.Summary:GetText()
				== "Survivor | 100 | Extreme"
		)
	end)

	-- 29
	Test("Complete application lifecycle cleanup", function()
		local Components = B.Controls:GetComponents()

		Library:DestroyAll()

		for _, Component in Components do
			assert(Component:IsDestroyed())
			assert(Component.Root.Parent == nil)
			assert(#Component._connections == 0)
		end

		assert(B.ThemeSelector:IsDestroyed())
		assert(B.Window.IsClosed)
		assert(Library:GetWindowCount() == 0)
	end)

	-- 30
	Test("Application recreation after full cleanup", function()
		local C = CreateApplication("Application C")

		assert(Library:GetWindowCount() == 1)
		assert(C.Controls:GetComponentCount() == 8)
		assert(C.State.Applied == 0)
		assert(C.State.Username == "Player")

		C.Toggle:SetValue(true)
		C.Dropdown:SetValue("Fast")

		assert(C.Slider:IsEnabled())
		assert(C.State.Speed == 75)

		C.Window:Close()

		assert(Library:GetWindowCount() == 0)
	end)
end
