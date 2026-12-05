return function(Context)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")

	local Library = Context.Library

	Library:DestroyAll()
	Library:SetDefaultTheme("Dark")


	local function Test(Name, Callback)
		return Context:Test(Name, Callback)
	end

	local function ColorsEqual(A, B)
		local Tolerance = 0.001

		return math.abs(A.R - B.R) < Tolerance
			and math.abs(A.G - B.G) < Tolerance
			and math.abs(A.B - B.B) < Tolerance
	end

	local Window = Library:CreateWindow({
		Title = "AstralFlow UI",
		Subtitle = "TOGGLE REGRESSION TEST",
	})

	local Main = Window:CreateTab({
		Name = "Main",
	})

	local Section = Main:CreateSection({
		Name = "Toggles",
	})

	local Calls = 0
	local LastValue = nil

	local Toggle = Section:CreateToggle({
		Name = "Test Toggle",
		Description = "Test description",
		Icon = "zap",
		Default = false,

		Callback = function(Value)
			Calls += 1
			LastValue = Value
		end,
	})

	Test("Toggle creation", function()
		assert(Toggle:GetName() == "Test Toggle")
		assert(Toggle:GetType() == "Toggle")
		assert(Toggle.Root:IsA("TextButton"))
		assert(Toggle.Root.Parent == Section.Content)
	end)

	Test("Default false", function()
		assert(Toggle:GetValue() == false)
		assert(Toggle.Root.Track.Knob.Position.X.Offset == 12)
		assert(Calls == 0)
	end)

	Test("Default true", function()
		local Object = Section:CreateToggle({
			Name = "Default True",
			Default = true,

			Callback = function()
				error("Creation must not invoke callback")
			end,
		})

		assert(Object:GetValue() == true)
		assert(Object.Root.Track.Knob.Position.X.Offset == 30)

		Object:Destroy()
	end)

	Test("Omitted default", function()
		local Object = Section:CreateToggle({
			Name = "No Default",
		})

		assert(Object:GetValue() == false)

		Object:Destroy()
	end)

	Test("Component registration", function()
		assert(Section:GetComponentCount() == 1)
		assert(Section:GetComponent("Test Toggle") == Toggle)
	end)

	Test("SetValue and callback", function()
		assert(Toggle:SetValue(true))
		assert(Toggle:GetValue() == true)
		assert(Calls == 1)
		assert(LastValue == true)
	end)

	Test("Repeated value protection", function()
		assert(not Toggle:SetValue(true))
		assert(Calls == 1)
	end)

	Test("Silent state change", function()
		assert(Toggle:SetValue(false, true))
		assert(Toggle:GetValue() == false)
		assert(Calls == 1)
	end)

	Test("Toggle inversion", function()
		assert(Toggle:Toggle())
		assert(Toggle:GetValue() == true)
		assert(Calls == 2)
		assert(LastValue == true)
	end)

	Test("Silent inversion", function()
		assert(Toggle:Toggle(true))
		assert(Toggle:GetValue() == false)
		assert(Calls == 2)
	end)

	Test("Switch animation ON", function()
		local Track = Toggle.Root.Track
		local Knob = Track.Knob

		print("[DEBUG] Initial value:", Toggle:GetValue())
		print("[DEBUG] Initial position:", Knob.Position)

		local Changed = Toggle:SetValue(true, true)

		print("[DEBUG] Value changed:", Changed)
		print("[DEBUG] Current value:", Toggle:GetValue())

		for Index = 1, 5 do
			task.wait(0.1)

			print(
				"[DEBUG] Position after " .. Index * 0.1 .. "s:",
				Knob.Position.X.Offset
			)
		end

		assert(
			math.abs(Knob.Position.X.Offset - 30) < 0.01,
			"Expected position 30, got "
				.. tostring(Knob.Position.X.Offset)
		)

		assert(
			ColorsEqual(
				Track.BackgroundColor3,
				Toggle:GetPalette().Accent
			),
			"Track did not reach ON color"
		)
	end)

	Test("Switch animation OFF", function()
		Toggle:SetValue(false, true)

		task.wait(0.5)

		local Track = Toggle.Root.Track

		assert(
			math.abs(Track.Knob.Position.X.Offset - 12) < 0.01,
			"Knob did not reach OFF position"
		)

		assert(
			ColorsEqual(
				Track.BackgroundColor3,
				Toggle:GetPalette().Border
			),
			"Track did not reach OFF color"
		)
	end)

	Test("Rapid state changes", function()
		for Index = 1, 10 do
			Toggle:SetValue(Index % 2 == 1, true)
		end

		task.wait(0.5)

		assert(Toggle:GetValue() == false)

		assert(
			math.abs(
				Toggle.Root.Track.Knob.Position.X.Offset - 12
			) < 0.01,
			"Final animation position is incorrect"
		)
	end)

	Test("Disabled state", function()
		Toggle:SetEnabled(false)

		assert(not Toggle:IsEnabled())
		assert(not Toggle.Root.Interactable)
		assert(not Toggle.Root.Selectable)
	end)

	Test("Disabled programmatic update", function()
		local Before = Calls

		assert(Toggle:SetValue(true))
		assert(Toggle:GetValue() == true)
		assert(Calls == Before + 1)

		Toggle:SetEnabled(true)

		assert(Toggle:IsEnabled())
		assert(Toggle.Root.Interactable)
	end)

	Test("Initial disabled configuration", function()
		local Object = Section:CreateToggle({
			Name = "Disabled",
			Default = true,
			Enabled = false,
		})

		assert(not Object:IsEnabled())
		assert(not Object.Root.Interactable)
		assert(Object:GetValue() == true)

		Object:Destroy()
	end)

	Test("Visibility management", function()
		Toggle:SetVisible(false)
		assert(not Toggle:IsVisible())

		Toggle:SetVisible(true)
		assert(Toggle:IsVisible())
	end)

	Test("Dynamic name", function()
		Toggle:SetName("Renamed Toggle")

		assert(Toggle:GetName() == "Renamed Toggle")

		assert(
			Toggle.Root.TextContainer.Title.Text
				== "Renamed Toggle"
		)

		assert(
			Section:GetComponent("Renamed Toggle")
				== Toggle
		)
	end)

	Test("Dynamic description", function()
		Toggle:SetDescription("Updated description")

		assert(Toggle.Root.Size.Y.Offset == 58)

		assert(
			Toggle.Root.TextContainer.Description.Text
				== "Updated description"
		)

		Toggle:SetDescription(nil)

		assert(Toggle.Root.Size.Y.Offset == 42)

		assert(
			not Toggle.Root.TextContainer.Description.Visible
		)
	end)

	Test("Lucide icon management", function()
		Toggle:SetIcon("settings")

		local Data = Library:GetIcon("settings")
		local Icon = Toggle.Root.Icon

		assert(Data ~= nil)
		assert(Icon.Visible)
		assert(Icon.Image == Data.Image)
		assert(Icon.ImageRectOffset == Data.ImageRectOffset)

		Toggle:SetIcon("invalid-icon-name")

		assert(not Icon.Visible)

		assert(
			Toggle.Root.TextContainer.Position.X.Offset == 12
		)

		Toggle:SetIcon("zap")
	end)

	Test("Theme propagation", function()
		Toggle:SetValue(true, true)

		Window:SetTheme("Light")

		local Palette = Window:GetPalette()

		assert(
			ColorsEqual(
				Toggle:GetPalette().Input,
				Palette.Input
			)
		)

		assert(
			ColorsEqual(
				Toggle.Root.BackgroundColor3,
				Palette.Input
			)
				or ColorsEqual(
					Toggle.Root.BackgroundColor3,
					Palette.Hover
				)
		)

		assert(Toggle:GetValue() == true)

		assert(
			ColorsEqual(
				Toggle.Root.Track.BackgroundColor3,
				Palette.Accent
			)
		)

		Window:SetTheme("Dark")
	end)

	Test("Accent propagation", function()
		local Accent = Color3.fromRGB(255, 80, 160)

		Toggle:SetValue(true, true)
		Window:SetAccent(Accent)

		assert(
			ColorsEqual(
				Toggle.Root.Track.BackgroundColor3,
				Accent
			)
		)

		assert(
			ColorsEqual(
				Toggle.Root.Icon.ImageColor3,
				Accent
			)
		)

		Window:ResetAccent()
	end)

	Test("Callback replacement", function()
		local Received = nil

		Toggle:SetCallback(function(Value)
			Received = Value
		end)

		Toggle:SetValue(false, true)
		Toggle:SetValue(true)

		assert(Received == true)
	end)

	Test("Protected callback error", function()
		Toggle:SetCallback(function()
			error("Intentional toggle callback error")
		end)

		assert(Toggle:SetValue(false))
		assert(Toggle:GetValue() == false)
		assert(not Toggle:IsDestroyed())

		Toggle:SetCallback(nil)
	end)

	Test("Invalid value protection", function()
		local Previous = Toggle:GetValue()

		local Success = pcall(function()
			Toggle:SetValue("invalid")
		end)

		assert(not Success)
		assert(Toggle:GetValue() == Previous)
	end)

	Test("Invalid configuration protection", function()
		local Before = Section:GetComponentCount()
		local Children = #Section.Content:GetChildren()

		local Success = pcall(function()
			Section:CreateToggle({
				Name = "Invalid",
				Default = "invalid",
			})
		end)

		assert(not Success)
		assert(Section:GetComponentCount() == Before)
		assert(#Section.Content:GetChildren() == Children)
	end)

	Test("Mixed component registration", function()
		local Button = Section:CreateButton({
			Name = "Mixed Button",
		})

		assert(Section:GetComponentCount() == 2)
		assert(Button:GetType() == "Button")
		assert(Toggle:GetType() == "Toggle")

		assert(
			Button.Root.LayoutOrder
				> Toggle.Root.LayoutOrder
		)

		Button:Destroy()
	end)

	Test("Section removal", function()
		local Object = Section:CreateToggle({
			Name = "Remove Me",
		})

		assert(Section:RemoveComponent(Object))
		assert(Object:IsDestroyed())
		assert(not Object:SetValue(true))
	end)

	Test("External root destruction", function()
		local Object = Section:CreateToggle({
			Name = "External",
		})

		Object.Root:Destroy()

		task.wait()

		assert(Object:IsDestroyed())
		assert(Section:GetComponent("External") == nil)
	end)

	Test("Direct destruction", function()
		Toggle:Destroy()

		assert(Toggle:IsDestroyed())
		assert(not Toggle:SetValue(true))
		assert(not Toggle:Toggle())
		assert(Section:GetComponentCount() == 0)
	end)

	Test("Mixed component cleanup", function()
		local Button = Section:CreateButton({
			Name = "Cleanup Button",
		})

		local Object = Section:CreateToggle({
			Name = "Cleanup Toggle",
		})

		Section:ClearComponents()

		assert(Button:IsDestroyed())
		assert(Object:IsDestroyed())
		assert(Section:GetComponentCount() == 0)
	end)

	Test("Window lifecycle cleanup", function()
		local Object = Section:CreateToggle({
			Name = "Final Toggle",
		})

		Window:Close()

		assert(Window.IsClosed)
		assert(Section.IsDestroyed)
		assert(Object:IsDestroyed())
		assert(Section:GetComponentCount() == 0)
		assert(Library:GetWindowCount() == 0)
	end)
end
