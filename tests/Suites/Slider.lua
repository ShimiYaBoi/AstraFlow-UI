return function(Context)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")

	local Library = Context.Library

	Library:DestroyAll()
	Library:SetDefaultTheme("Dark")


	local function Test(Name, Callback)
		return Context:Test(Name, Callback)
	end

	local function Near(A, B)
		return math.abs(A - B) < 0.000001
	end

	local function ColorsEqual(A, B)
		return math.abs(A.R - B.R) < 0.001
			and math.abs(A.G - B.G) < 0.001
			and math.abs(A.B - B.B) < 0.001
	end

	local Window = Library:CreateWindow({
		Title = "AstralFlow UI",
		Subtitle = "SLIDER REGRESSION TEST",
	})

	local Main = Window:CreateTab({
		Name = "Main",
	})

	local Section = Main:CreateSection({
		Name = "Sliders",
	})

	local Calls = 0
	local LastValue = nil

	local Slider = Section:CreateSlider({
		Name = "Test Slider",
		Description = "Test description",
		Icon = "gauge",

		Min = 0,
		Max = 100,
		Default = 25,
		Increment = 5,

		Callback = function(Value)
			Calls += 1
			LastValue = Value
		end,
	})

	Test("Slider creation", function()
		assert(Slider:GetName() == "Test Slider")
		assert(Slider:GetType() == "Slider")
		assert(Slider.Root:IsA("Frame"))
		assert(Slider.Root.Parent == Section.Content)
	end)

	Test("Default value and initialization", function()
		assert(Slider:GetValue() == 25)
		assert(Calls == 0)
		assert(Slider.Root.ValueLabel.Text == "25")
	end)

	Test("Default configuration", function()
		local Object = Section:CreateSlider({
			Name = "Defaults",
		})

		local Min, Max = Object:GetRange()

		assert(Min == 0)
		assert(Max == 100)
		assert(Object:GetValue() == 0)
		assert(Object:GetIncrement() == 1)

		Object:Destroy()
	end)

	Test("Component registration", function()
		assert(Section:GetComponentCount() == 1)
		assert(Section:GetComponent("Test Slider") == Slider)
	end)

	Test("SetValue and callback", function()
		assert(Slider:SetValue(50))
		assert(Slider:GetValue() == 50)
		assert(Calls == 1)
		assert(LastValue == 50)
	end)

	Test("Repeated value protection", function()
		assert(not Slider:SetValue(50))
		assert(Calls == 1)
	end)

	Test("Silent update", function()
		assert(Slider:SetValue(75, true))
		assert(Slider:GetValue() == 75)
		assert(Calls == 1)
	end)

	Test("Minimum clamping", function()
		Slider:SetValue(-100, true)

		assert(Slider:GetValue() == 0)
	end)

	Test("Maximum clamping", function()
		Slider:SetValue(500, true)

		assert(Slider:GetValue() == 100)
	end)

	Test("Increment snapping", function()
		Slider:SetValue(37, true)
		assert(Slider:GetValue() == 35)

		Slider:SetValue(38, true)
		assert(Slider:GetValue() == 40)
	end)

	Test("Normalized duplicate protection", function()
		local Before = Calls

		assert(not Slider:SetValue(41))
		assert(Slider:GetValue() == 40)
		assert(Calls == Before)
	end)

	Test("Immediate visual update", function()
		Slider:SetValue(65, true)

		local Track = Slider.Root.Hitbox.Track

		assert(Near(Track.Fill.Size.X.Scale, 0.65))
		assert(Near(Track.Knob.Position.X.Scale, 0.65))
		assert(Slider.Root.ValueLabel.Text == "65")
	end)

	Test("Decimal increments", function()
		local Object = Section:CreateSlider({
			Name = "Decimal",
			Min = 0,
			Max = 1,
			Increment = 0.1,
		})

		Object:SetValue(0.26, true)

		assert(Near(Object:GetValue(), 0.3))
		assert(Object.Root.ValueLabel.Text == "0.3")

		Object:Destroy()
	end)

	Test("Negative range", function()
		local Object = Section:CreateSlider({
			Name = "Negative",
			Min = -100,
			Max = 100,
			Increment = 5,
			Default = -25,
		})

		Object:SetValue(-37, true)

		assert(Object:GetValue() == -35)

		Object:Destroy()
	end)

	Test("Non-zero increment origin", function()
		local Object = Section:CreateSlider({
			Name = "Offset",
			Min = 3,
			Max = 30,
			Increment = 5,
		})

		Object:SetValue(11, true)

		assert(Object:GetValue() == 13)

		Object:Destroy()
	end)

	Test("Uneven range endpoints", function()
		local Object = Section:CreateSlider({
			Name = "Uneven",
			Min = 0,
			Max = 23,
			Increment = 5,
		})

		Object:SetValue(23, true)
		assert(Object:GetValue() == 23)

		Object:SetValue(22, true)
		assert(Object:GetValue() == 23)

		Object:SetValue(0, true)
		assert(Object:GetValue() == 0)

		Object:Destroy()
	end)

	Test("Range change", function()
		Slider:SetValue(50, true)

		Slider:SetRange(0, 200, true)

		local Min, Max = Slider:GetRange()

		assert(Min == 0)
		assert(Max == 200)
		assert(Slider:GetValue() == 50)

		assert(
			Near(
				Slider.Root.Hitbox.Track.Fill.Size.X.Scale,
				0.25
			)
		)

		assert(Slider.Root.MaxLabel.Text == "200")
	end)

	Test("Range change clamps value", function()
		local Before = Calls

		Slider:SetRange(0, 30)

		assert(Slider:GetValue() == 30)
		assert(Calls == Before + 1)
		assert(LastValue == 30)

		Slider:SetRange(0, 100, true)
	end)

	Test("Increment change", function()
		Slider:SetValue(35, true)
		Slider:SetIncrement(10, true)

		assert(Slider:GetIncrement() == 10)
		assert(Slider:GetValue() == 40)

		Slider:SetIncrement(5, true)
	end)

	Test("Suffix formatting", function()
		Slider:SetSuffix("%")

		assert(Slider.Root.ValueLabel.Text == "40%")

		Slider:SetSuffix("")
	end)

	Test("Disabled state", function()
		Slider:SetEnabled(false)

		assert(not Slider:IsEnabled())
		assert(not Slider.Root.Hitbox.Interactable)
	end)

	Test("Disabled programmatic update", function()
		local Before = Calls

		assert(Slider:SetValue(60))
		assert(Slider:GetValue() == 60)
		assert(Calls == Before + 1)

		Slider:SetEnabled(true)

		assert(Slider.Root.Hitbox.Interactable)
	end)

	Test("Initial disabled configuration", function()
		local Object = Section:CreateSlider({
			Name = "Disabled",
			Enabled = false,
			Default = 50,
		})

		assert(not Object:IsEnabled())
		assert(not Object.Root.Hitbox.Interactable)
		assert(Object:GetValue() == 50)

		Object:Destroy()
	end)

	Test("Visibility management", function()
		Slider:SetVisible(false)
		assert(not Slider:IsVisible())

		Slider:SetVisible(true)
		assert(Slider:IsVisible())
	end)

	Test("Dynamic appearance", function()
		Slider:SetName("Renamed Slider")

		assert(Slider:GetName() == "Renamed Slider")

		assert(
			Section:GetComponent("Renamed Slider") == Slider
		)

		Slider:SetDescription("Updated description")
		assert(Slider.Root.Size.Y.Offset == 86)

		Slider:SetDescription(nil)
		assert(Slider.Root.Size.Y.Offset == 70)

		Slider:SetIcon("settings")
		assert(Slider.Root.Icon.Visible)

		Slider:SetIcon("invalid-icon-name")
		assert(not Slider.Root.Icon.Visible)

		Slider:SetIcon("gauge")
	end)

	Test("Theme propagation", function()
		local Previous = Slider:GetValue()

		Window:SetTheme("Light")

		local Palette = Window:GetPalette()

		assert(
			ColorsEqual(
				Slider:GetPalette().Input,
				Palette.Input
			)
		)

		assert(
			ColorsEqual(
				Slider.Root.BackgroundColor3,
				Palette.Input
			)
				or ColorsEqual(
					Slider.Root.BackgroundColor3,
					Palette.Hover
				)
		)

		assert(
			ColorsEqual(
				Slider.Root.Hitbox.Track.BackgroundColor3,
				Palette.Border
			)
		)

		assert(Slider:GetValue() == Previous)

		Window:SetTheme("Dark")
	end)

	Test("Accent propagation", function()
		local Accent = Color3.fromRGB(255, 80, 160)

		Window:SetAccent(Accent)

		local Track = Slider.Root.Hitbox.Track

		assert(ColorsEqual(Track.Fill.BackgroundColor3, Accent))
		assert(ColorsEqual(Track.Knob.BackgroundColor3, Accent))
		assert(ColorsEqual(Slider.Root.Icon.ImageColor3, Accent))

		Window:ResetAccent()
	end)

	Test("Callback replacement", function()
		local Received = nil

		Slider:SetCallback(function(Value)
			Received = Value
		end)

		Slider:SetValue(80)

		assert(Received == 80)
	end)

	Test("Protected callback error", function()
		Slider:SetCallback(function()
			error("Intentional slider callback error")
		end)

		assert(Slider:SetValue(85))
		assert(Slider:GetValue() == 85)
		assert(not Slider:IsDestroyed())

		Slider:SetCallback(nil)
	end)

	Test("Invalid value protection", function()
		local Previous = Slider:GetValue()

		for _, Invalid in {
			"invalid",
			math.huge,
			-math.huge,
			0 / 0,
			} do
			local Success = pcall(function()
				Slider:SetValue(Invalid)
			end)

			assert(not Success)
			assert(Slider:GetValue() == Previous)
		end
	end)

	Test("Invalid range protection", function()
		local OldMin, OldMax = Slider:GetRange()

		local Success = pcall(function()
			Slider:SetRange(100, 0)
		end)

		assert(not Success)

		local Min, Max = Slider:GetRange()

		assert(Min == OldMin)
		assert(Max == OldMax)
	end)

	Test("Invalid increment protection", function()
		local Previous = Slider:GetIncrement()

		local Success = pcall(function()
			Slider:SetIncrement(0)
		end)

		assert(not Success)
		assert(Slider:GetIncrement() == Previous)
	end)

	Test("Invalid configuration protection", function()
		local Before = Section:GetComponentCount()
		local Children = #Section.Content:GetChildren()

		local Success = pcall(function()
			Section:CreateSlider({
				Name = "Invalid",
				Min = 100,
				Max = 0,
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

		local Toggle = Section:CreateToggle({
			Name = "Mixed Toggle",
		})

		assert(Section:GetComponentCount() == 3)

		assert(Button:GetType() == "Button")
		assert(Toggle:GetType() == "Toggle")
		assert(Slider:GetType() == "Slider")

		assert(Button.Root.LayoutOrder > Slider.Root.LayoutOrder)
		assert(Toggle.Root.LayoutOrder > Button.Root.LayoutOrder)

		Button:Destroy()
		Toggle:Destroy()
	end)

	Test("Section removal", function()
		local Object = Section:CreateSlider({
			Name = "Remove Me",
		})

		assert(Section:RemoveComponent(Object))
		assert(Object:IsDestroyed())
		assert(not Object:SetValue(50))
	end)

	Test("External root destruction", function()
		local Object = Section:CreateSlider({
			Name = "External",
		})

		Object.Root:Destroy()

		task.wait()

		assert(Object:IsDestroyed())
		assert(Section:GetComponent("External") == nil)
	end)

	Test("Direct destruction", function()
		Slider:Destroy()

		assert(Slider:IsDestroyed())
		assert(not Slider:SetValue(50))
		assert(Section:GetComponentCount() == 0)
	end)

	Test("Mixed component cleanup", function()
		local Button = Section:CreateButton({
			Name = "Cleanup Button",
		})

		local Toggle = Section:CreateToggle({
			Name = "Cleanup Toggle",
		})

		local Object = Section:CreateSlider({
			Name = "Cleanup Slider",
		})

		Section:ClearComponents()

		assert(Button:IsDestroyed())
		assert(Toggle:IsDestroyed())
		assert(Object:IsDestroyed())
		assert(Section:GetComponentCount() == 0)
	end)

	Test("Window lifecycle cleanup", function()
		local Object = Section:CreateSlider({
			Name = "Final Slider",
		})

		Window:Close()

		assert(Window.IsClosed)
		assert(Section.IsDestroyed)
		assert(Object:IsDestroyed())
		assert(Section:GetComponentCount() == 0)
		assert(Library:GetWindowCount() == 0)
	end)
end
