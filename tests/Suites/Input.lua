return function(Context)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")

	local Library = Context.Library

	Library:DestroyAll()
	Library:SetDefaultTheme("Dark")


	local function Test(Name, Callback)
		return Context:Test(Name, Callback)
	end

	local function ColorsEqual(A, B)
		return math.abs(A.R - B.R) < 0.001
			and math.abs(A.G - B.G) < 0.001
			and math.abs(A.B - B.B) < 0.001
	end

	local Window = Library:CreateWindow({
		Title = "AstralFlow UI",
		Subtitle = "INPUT REGRESSION TEST",
	})

	local Main = Window:CreateTab({
		Name = "Main",
	})

	local Section = Main:CreateSection({
		Name = "Inputs",
	})

	local Calls = 0
	local LastValue = nil

	local Input = Section:CreateInput({
		Name = "Test Input",
		Description = "Test description",
		Icon = "user",

		Default = "Initial",
		Placeholder = "Enter text...",

		Callback = function(Value)
			Calls += 1
			LastValue = Value
		end,
	})

	local TextBox = Input.Root.Field.TextBox

	Test("Input creation", function()
		assert(Input:GetName() == "Test Input")
		assert(Input:GetType() == "Input")
		assert(Input.Root:IsA("Frame"))
		assert(TextBox:IsA("TextBox"))
		assert(Input.Root.Parent == Section.Content)
	end)

	Test("Default value", function()
		assert(Input:GetValue() == "Initial")
		assert(TextBox.Text == "Initial")
		assert(Calls == 0)
	end)

	Test("Default configuration", function()
		local Object = Section:CreateInput({
			Name = "Defaults",
		})

		assert(Object:GetValue() == "")
		assert(Object:IsEnabled())
		assert(Object:IsVisible())

		Object:Destroy()
	end)

	Test("Placeholder", function()
		assert(TextBox.PlaceholderText == "Enter text...")
	end)

	Test("Component registration", function()
		assert(Section:GetComponentCount() == 1)
		assert(Section:GetComponent("Test Input") == Input)
	end)

	Test("SetValue and callback", function()
		assert(Input:SetValue("Updated"))
		assert(Input:GetValue() == "Updated")
		assert(TextBox.Text == "Updated")
		assert(Calls == 1)
		assert(LastValue == "Updated")
	end)

	Test("Duplicate value protection", function()
		assert(not Input:SetValue("Updated"))
		assert(Calls == 1)
	end)

	Test("Silent update", function()
		assert(Input:SetValue("Silent", true))
		assert(Input:GetValue() == "Silent")
		assert(Calls == 1)
	end)

	Test("Clear value", function()
		assert(Input:Clear())
		assert(Input:GetValue() == "")
		assert(TextBox.Text == "")
		assert(Calls == 2)
	end)

	Test("Silent clear", function()
		Input:SetValue("Temporary", true)

		local Before = Calls

		assert(Input:Clear(true))
		assert(Input:GetValue() == "")
		assert(Calls == Before)
	end)

	Test("Explicit submission", function()
		Input:SetValue("Submit Test", true)

		local Before = Calls

		assert(Input:Submit())
		assert(Calls == Before + 1)
		assert(LastValue == "Submit Test")
	end)

	Test("Repeated submission", function()
		local Before = Calls

		assert(Input:Submit())
		assert(Input:Submit())

		assert(Calls == Before + 2)
	end)

	Test("ClearOnSubmit", function()
		local Received = nil
		local Count = 0

		local Object = Section:CreateInput({
			Name = "Command",
			Default = "Test command",
			ClearOnSubmit = true,

			Callback = function(Value)
				Received = Value
				Count += 1
			end,
		})

		assert(Object:Submit())
		assert(Received == "Test command")
		assert(Object:GetValue() == "")
		assert(Count == 1)

		Object:Destroy()
	end)

	Test("AllowEmpty validation", function()
		local Count = 0

		local Object = Section:CreateInput({
			Name = "Required",
			AllowEmpty = false,

			Callback = function()
				Count += 1
			end,
		})

		assert(not Object:Submit())
		assert(Count == 0)

		Object:SetValue("Valid", true)

		assert(Object:Submit())
		assert(Count == 1)

		Object:Clear(true)

		assert(not Object:Submit())
		assert(Count == 1)

		Object:Destroy()
	end)

	Test("Numeric input", function()
		local Object = Section:CreateInput({
			Name = "Numeric",
			Numeric = true,
			Default = "100",
		})

		assert(Object:SetValue("250"))
		assert(Object:GetValue() == "250")

		Object:Destroy()
	end)

	Test("Negative decimal input", function()
		local Object = Section:CreateInput({
			Name = "Decimal",
			Numeric = true,
		})

		assert(Object:SetValue("-12.5"))
		assert(Object:GetValue() == "-12.5")

		Object:Destroy()
	end)

	Test("Invalid numeric protection", function()
		local Object = Section:CreateInput({
			Name = "Invalid Numeric",
			Numeric = true,
			Default = "50",
		})

		assert(not Object:SetValue("hello"))
		assert(not Object:SetValue("-"))
		assert(not Object:SetValue("1e999"))

		assert(Object:GetValue() == "50")

		Object:Destroy()
	end)

	Test("Invalid submission appearance", function()
		local Object = Section:CreateInput({
			Name = "Required",
			AllowEmpty = false,
		})

		assert(not Object:Submit())

		local Stroke =
			Object.Root.Field:FindFirstChildOfClass("UIStroke")

		assert(Stroke ~= nil)

		assert(
			ColorsEqual(
				Stroke.Color,
				Object:GetPalette().Error
			)
		)

		Object:SetValue("Valid", true)

		assert(
			not ColorsEqual(
				Stroke.Color,
				Object:GetPalette().Error
			)
		)

		Object:Destroy()
	end)

	Test("MaxLength configuration", function()
		local Object = Section:CreateInput({
			Name = "Limited",
			Default = "123456789",
			MaxLength = 5,
		})

		assert(Object:GetValue() == "12345")

		Object:SetValue("ABCDEFG", true)

		assert(Object:GetValue() == "ABCDE")

		Object:Destroy()
	end)

	Test("UTF-8 character limit", function()
		local Object = Section:CreateInput({
			Name = "Unicode",
			MaxLength = 2,
		})

		Object:SetValue("你好世界", true)

		assert(Object:GetValue() == "你好")
		assert(utf8.len(Object:GetValue()) == 2)

		Object:Destroy()
	end)

	Test("Single-line normalization", function()
		Input:SetValue("Hello\nWorld\r!", true)

		assert(Input:GetValue() == "HelloWorld!")
	end)

	Test("Dynamic MaxLength", function()
		Input:SetValue("ABCDEFG", true)

		local Before = Calls

		Input:SetMaxLength(3)

		assert(Input:GetValue() == "ABC")
		assert(Calls == Before)

		Input:SetMaxLength(nil)
		Input:SetValue("Longer text", true)

		assert(Input:GetValue() == "Longer text")
	end)

	Test("Changed mode", function()
		local Count = 0
		local Received = nil

		local Object = Section:CreateInput({
			Name = "Live",
			CallbackMode = "Changed",

			Callback = function(Value)
				Count += 1
				Received = Value
			end,
		})

		Object.Root.Field.TextBox.Text = "Search"

		task.wait()

		assert(Object:GetValue() == "Search")
		assert(Count == 1)
		assert(Received == "Search")

		Object:Destroy()
	end)

	Test("Changed mode silent update", function()
		local Count = 0

		local Object = Section:CreateInput({
			Name = "Silent Live",
			CallbackMode = "Changed",

			Callback = function()
				Count += 1
			end,
		})

		Object:SetValue("Silent", true)

		task.wait()

		assert(Object:GetValue() == "Silent")
		assert(Count == 0)

		Object:Destroy()
	end)

	Test("Disabled state", function()
		Input:SetEnabled(false)

		assert(not Input:IsEnabled())
		assert(not TextBox.TextEditable)
		assert(not TextBox.Interactable)
		assert(not Input:Focus())
		assert(not Input:Submit())
	end)

	Test("Disabled programmatic update", function()
		local Before = Calls

		assert(Input:SetValue("Disabled update"))
		assert(Input:GetValue() == "Disabled update")
		assert(Calls == Before + 1)

		Input:SetEnabled(true)

		assert(TextBox.TextEditable)
		assert(TextBox.Interactable)
	end)

	Test("Initial disabled configuration", function()
		local Object = Section:CreateInput({
			Name = "Disabled",
			Enabled = false,
			Default = "Disabled text",
		})

		assert(not Object:IsEnabled())
		assert(not Object.Root.Field.TextBox.TextEditable)
		assert(Object:GetValue() == "Disabled text")

		Object:Destroy()
	end)

	Test("Visibility management", function()
		Input:SetVisible(false)

		assert(not Input:IsVisible())
		assert(not Input:Focus())

		Input:SetVisible(true)

		assert(Input:IsVisible())
	end)

	Test("Dynamic placeholder", function()
		Input:SetPlaceholder("New placeholder")

		assert(
			TextBox.PlaceholderText == "New placeholder"
		)
	end)

	Test("Dynamic appearance", function()
		Input:SetName("Renamed Input")

		assert(Input:GetName() == "Renamed Input")
		assert(Section:GetComponent("Renamed Input") == Input)

		Input:SetDescription("Updated description")

		assert(Input.Root.Size.Y.Offset == 92)

		Input:SetDescription(nil)

		assert(Input.Root.Size.Y.Offset == 76)

		Input:SetIcon("settings")
		assert(Input.Root.Icon.Visible)

		Input:SetIcon("invalid-icon-name")
		assert(not Input.Root.Icon.Visible)

		Input:SetIcon("user")
	end)

	Test("Theme propagation", function()
		local Previous = Input:GetValue()

		Window:SetTheme("Light")

		local Palette = Window:GetPalette()

		assert(
			ColorsEqual(
				Input:GetPalette().Input,
				Palette.Input
			)
		)

		assert(
			ColorsEqual(
				Input.Root.Field.BackgroundColor3,
				Palette.Background
			)
		)

		assert(
			ColorsEqual(
				TextBox.TextColor3,
				Palette.Text
			)
		)

		assert(Input:GetValue() == Previous)

		Window:SetTheme("Dark")
	end)

	Test("Accent propagation", function()
		local Accent = Color3.fromRGB(255, 80, 160)

		Window:SetAccent(Accent)

		assert(
			ColorsEqual(
				Input.Root.Icon.ImageColor3,
				Accent
			)
		)

		Window:ResetAccent()
	end)

	Test("Callback replacement", function()
		local Received = nil

		Input:SetCallback(function(Value)
			Received = Value
		end)

		Input:SetValue("Replacement")

		assert(Received == "Replacement")
	end)

	Test("Protected callback error", function()
		Input:SetCallback(function()
			error("Intentional Input callback error")
		end)

		assert(Input:SetValue("Protected"))
		assert(Input:GetValue() == "Protected")

		assert(not Input:Submit())
		assert(not Input:IsDestroyed())

		Input:SetCallback(nil)
	end)

	Test("Invalid value protection", function()
		local Previous = Input:GetValue()

		local Success = pcall(function()
			Input:SetValue(123)
		end)

		assert(not Success)
		assert(Input:GetValue() == Previous)
	end)

	Test("Invalid MaxLength protection", function()
		for _, Invalid in {
			0,
			-5,
			1.5,
			math.huge,
			} do
			local Success = pcall(function()
				Input:SetMaxLength(Invalid)
			end)

			assert(not Success)
		end
	end)

	Test("Invalid configuration protection", function()
		local Before = Section:GetComponentCount()
		local Children = #Section.Content:GetChildren()

		for _, Config in {
			{
				Name = "Invalid Mode",
				CallbackMode = "Invalid",
			},
			{
				Name = "Invalid Numeric",
				Numeric = true,
				Default = "hello",
			},
			{
				Name = "Invalid Limit",
				MaxLength = -1,
			},
			{
				Name = "Invalid Default",
				Default = 123,
			},
			{
				Name = "Invalid Combination",
				CallbackMode = "Changed",
				ClearOnSubmit = true,
			},
			} do
			local Success = pcall(function()
				Section:CreateInput(Config)
			end)

			assert(not Success)
		end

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

		local Slider = Section:CreateSlider({
			Name = "Mixed Slider",
		})

		assert(Section:GetComponentCount() == 4)

		assert(Button:GetType() == "Button")
		assert(Toggle:GetType() == "Toggle")
		assert(Slider:GetType() == "Slider")
		assert(Input:GetType() == "Input")

		assert(Button.Root.LayoutOrder > Input.Root.LayoutOrder)
		assert(Toggle.Root.LayoutOrder > Button.Root.LayoutOrder)
		assert(Slider.Root.LayoutOrder > Toggle.Root.LayoutOrder)

		Button:Destroy()
		Toggle:Destroy()
		Slider:Destroy()
	end)

	Test("Section removal", function()
		local Object = Section:CreateInput({
			Name = "Remove Me",
		})

		assert(Section:RemoveComponent(Object))
		assert(Object:IsDestroyed())
		assert(not Object:SetValue("Destroyed"))
		assert(not Object:Submit())
	end)

	Test("External root destruction", function()
		local Object = Section:CreateInput({
			Name = "External",
		})

		Object.Root:Destroy()

		task.wait()

		assert(Object:IsDestroyed())
		assert(Section:GetComponent("External") == nil)
	end)

	Test("Direct destruction", function()
		Input:Destroy()

		assert(Input:IsDestroyed())
		assert(not Input:SetValue("Destroyed"))
		assert(not Input:Focus())
		assert(not Input:Submit())
		assert(Section:GetComponentCount() == 0)
	end)

	Test("Mixed component cleanup", function()
		local Button = Section:CreateButton({
			Name = "Cleanup Button",
		})

		local Toggle = Section:CreateToggle({
			Name = "Cleanup Toggle",
		})

		local Slider = Section:CreateSlider({
			Name = "Cleanup Slider",
		})

		local Object = Section:CreateInput({
			Name = "Cleanup Input",
		})

		Section:ClearComponents()

		assert(Button:IsDestroyed())
		assert(Toggle:IsDestroyed())
		assert(Slider:IsDestroyed())
		assert(Object:IsDestroyed())

		assert(Section:GetComponentCount() == 0)
	end)

	Test("Window lifecycle cleanup", function()
		local Object = Section:CreateInput({
			Name = "Final Input",
		})

		Window:Close()

		assert(Window.IsClosed)
		assert(Section.IsDestroyed)
		assert(Object:IsDestroyed())

		assert(Section:GetComponentCount() == 0)
		assert(Library:GetWindowCount() == 0)
	end)
end
