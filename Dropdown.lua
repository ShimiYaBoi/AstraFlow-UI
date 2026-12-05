return function(Context)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")

	local Library = Context.Library

	Library:DestroyAll()
	Library:SetDefaultTheme("Dark")


	local function Test(Name, Callback)
		return Context:Test(Name, Callback)
	end

	local function ArraysEqual(A, B)
		if #A ~= #B then
			return false
		end

		for Index, Value in A do
			if B[Index] ~= Value then
				return false
			end
		end

		return true
	end

	local function ColorsEqual(A, B)
		return math.abs(A.R - B.R) < 0.001
			and math.abs(A.G - B.G) < 0.001
			and math.abs(A.B - B.B) < 0.001
	end

	local Window = Library:CreateWindow({
		Title = "AstralFlow UI",
		Subtitle = "DROPDOWN REGRESSION TEST",
	})

	local Main = Window:CreateTab({
		Name = "Main",
	})

	local Section = Main:CreateSection({
		Name = "Dropdowns",
	})

	local Calls = 0
	local LastValue = nil

	local Single = Section:CreateDropdown({
		Name = "Difficulty",
		Description = "Select difficulty",
		Icon = "layers",

		Options = {
			"Easy",
			"Normal",
			"Hard",
		},

		Default = "Normal",
		Searchable = true,

		Callback = function(Value)
			Calls += 1
			LastValue = Value
		end,
	})

	local MultiCalls = 0

	local Multi = Section:CreateDropdown({
		Name = "Features",

		Options = {"A", "B", "C", "D"},

		Default = {"A", "C"},

		Multi = true,
		Searchable = true,

		Callback = function()
			MultiCalls += 1
		end,
	})

	-- 1

	Test("Dropdown creation", function()
		assert(Single:GetType() == "Dropdown")
		assert(Single:GetName() == "Difficulty")
		assert(Single.Root:IsA("Frame"))
		assert(Single.Root.Parent == Section.Content)
	end)

	-- 2

	Test("Single default selection", function()
		assert(Single:GetValue() == "Normal")
		assert(Single.Root.Field.ValueLabel.Text == "Normal")
		assert(Calls == 0)
	end)

	-- 3

	Test("Multi default selection", function()
		assert(ArraysEqual(
			Multi:GetValue(),
			{"A", "C"}
			))

		assert(
			Multi.Root.Field.ValueLabel.Text
				== "2 selected"
		)

		assert(MultiCalls == 0)
	end)

	-- 4

	Test("Default empty selection", function()
		local Object = Section:CreateDropdown({
			Name = "Empty",
		})

		assert(Object:GetValue() == nil)
		assert(#Object:GetOptions() == 0)

		Object:Destroy()
	end)

	-- 5

	Test("Component registration", function()
		assert(Section:GetComponentCount() == 2)
		assert(Section:GetComponent("Difficulty") == Single)
		assert(Section:GetComponent("Features") == Multi)
	end)

	-- 6

	Test("Single SetValue", function()
		assert(Single:SetValue("Hard"))
		assert(Single:GetValue() == "Hard")
		assert(Calls == 1)
		assert(LastValue == "Hard")
	end)

	-- 7

	Test("Duplicate value protection", function()
		assert(not Single:SetValue("Hard"))
		assert(Calls == 1)
	end)

	-- 8

	Test("Silent selection update", function()
		assert(Single:SetValue("Easy", true))
		assert(Single:GetValue() == "Easy")
		assert(Calls == 1)
	end)

	-- 9

	Test("Unknown option protection", function()
		assert(not Single:SetValue("Unknown"))
		assert(Single:GetValue() == "Easy")
		assert(Calls == 1)
	end)

	-- 10

	Test("Single Clear", function()
		assert(Single:Clear())
		assert(Single:GetValue() == nil)
		assert(Calls == 2)
		assert(LastValue == nil)
	end)

	-- 11

	Test("Placeholder display", function()
		Single:SetPlaceholder("Choose difficulty...")

		assert(
			Single.Root.Field.ValueLabel.Text
				== "Choose difficulty..."
		)
	end)

	-- 12

	Test("Multi SetValue", function()
		assert(Multi:SetValue({"B", "D"}))

		assert(ArraysEqual(
			Multi:GetValue(),
			{"B", "D"}
			))

		assert(MultiCalls == 1)
	end)

	-- 13

	Test("Multi canonical selection order", function()
		assert(not Multi:SetValue({"D", "B"}))

		assert(ArraysEqual(
			Multi:GetValue(),
			{"B", "D"}
			))

		assert(MultiCalls == 1)
	end)

	-- 14

	Test("Multi duplicate removal", function()
		Multi:SetValue({"A", "A", "C"}, true)

		assert(ArraysEqual(
			Multi:GetValue(),
			{"A", "C"}
			))
	end)

	-- 15

	Test("Multi unknown option protection", function()
		assert(not Multi:SetValue({"A", "Unknown"}))

		assert(ArraysEqual(
			Multi:GetValue(),
			{"A", "C"}
			))
	end)

	-- 16

	Test("Multi SelectAll", function()
		assert(Multi:SelectAll())

		assert(ArraysEqual(
			Multi:GetValue(),
			{"A", "B", "C", "D"}
			))
	end)

	-- 17

	Test("Multi Clear", function()
		assert(Multi:Clear())

		assert(type(Multi:GetValue()) == "table")
		assert(#Multi:GetValue() == 0)
	end)

	-- 18

	Test("Single SelectAll protection", function()
		assert(not Single:SelectAll())
	end)

	-- 19

	Test("GetValue snapshot isolation", function()
		Multi:SetValue({"A", "B"}, true)

		local Snapshot = Multi:GetValue()

		table.clear(Snapshot)

		assert(ArraysEqual(
			Multi:GetValue(),
			{"A", "B"}
			))
	end)

	-- 20

	Test("Callback snapshot isolation", function()
		local Object = Section:CreateDropdown({
			Name = "Snapshot",
			Options = {"A", "B"},
			Multi = true,

			Callback = function(Value)
				table.clear(Value)
			end,
		})

		Object:SetValue({"A", "B"})

		assert(ArraysEqual(
			Object:GetValue(),
			{"A", "B"}
			))

		Object:Destroy()
	end)

	-- 21

	Test("GetOptions snapshot isolation", function()
		local Snapshot = Single:GetOptions()

		table.clear(Snapshot)

		assert(#Single:GetOptions() == 3)
	end)

	-- 22

	Test("Configuration snapshot isolation", function()
		local Options = {"A", "B"}
		local Default = {"A"}

		local Object = Section:CreateDropdown({
			Name = "Config Snapshot",
			Options = Options,
			Default = Default,
			Multi = true,
		})

		table.clear(Options)
		table.clear(Default)

		assert(#Object:GetOptions() == 2)
		assert(ArraysEqual(Object:GetValue(), {"A"}))

		Object:Destroy()
	end)

	-- 23

	Test("HasOption", function()
		assert(Single:HasOption("Easy"))
		assert(not Single:HasOption("Unknown"))
	end)

	-- 24

	Test("AddOption", function()
		assert(Single:AddOption("Extreme"))
		assert(Single:HasOption("Extreme"))
		assert(#Single:GetOptions() == 4)
	end)

	-- 25

	Test("Duplicate option protection", function()
		assert(not Single:AddOption("Extreme"))
		assert(#Single:GetOptions() == 4)
	end)

	-- 26

	Test("Remove unselected option", function()
		Single:SetValue("Easy", true)

		local Before = Calls

		assert(Single:RemoveOption("Normal"))
		assert(not Single:HasOption("Normal"))
		assert(Single:GetValue() == "Easy")
		assert(Calls == Before)
	end)

	-- 27

	Test("Remove selected option", function()
		local Before = Calls

		assert(Single:RemoveOption("Easy"))
		assert(Single:GetValue() == nil)
		assert(Calls == Before + 1)
	end)

	-- 28

	Test("SetOptions preserves selection", function()
		Single:SetValue("Hard", true)

		local Before = Calls

		assert(Single:SetOptions({
			"Hard",
			"Nightmare",
		}))

		assert(Single:GetValue() == "Hard")
		assert(Calls == Before)
	end)

	-- 29

	Test("SetOptions removes invalid selections", function()
		Multi:SetValue({"A", "B"}, true)

		local Before = MultiCalls

		assert(Multi:SetOptions({
			"B",
			"C",
			"D",
		}))

		assert(ArraysEqual(
			Multi:GetValue(),
			{"B"}
			))

		assert(MultiCalls == Before + 1)
	end)

	-- 30

	Test("Silent option replacement", function()
		local Before = MultiCalls

		Multi:SetOptions({"X", "Y"}, true)

		assert(#Multi:GetValue() == 0)
		assert(MultiCalls == Before)
	end)

	-- 31

	Test("Open and close", function()
		local ClosedHeight =
			Single.Root.Size.Y.Offset

		assert(Single:Open())
		assert(Single:IsOpen())
		assert(Single.Root.Panel.Visible)

		assert(
			Single.Root.Size.Y.Offset
				> ClosedHeight
		)

		assert(Single:Close())
		assert(not Single:IsOpen())
		assert(not Single.Root.Panel.Visible)

		assert(
			Single.Root.Size.Y.Offset
				== ClosedHeight
		)
	end)

	-- 32

	Test("Toggle and duplicate state protection", function()
		assert(Single:Toggle())
		assert(Single:IsOpen())
		assert(not Single:Open())

		assert(Single:Toggle())
		assert(not Single:IsOpen())
		assert(not Single:Close())
	end)

	-- 33

	Test("Search filtering", function()
		Single:SetOptions({
			"Easy",
			"Normal",
			"Hard",
			"Extreme",
		}, true)

		Single:Open()
		Single:SetSearch("HARD")

		local Visible = 0

		for _, Child in
			Single.Root.Panel.OptionsList:GetChildren()
		do
			if Child:IsA("TextButton")
				and Child.Visible
			then
				Visible += 1

				assert(Child.Label.Text == "Hard")
			end
		end

		assert(Visible == 1)
	end)

	-- 34

	Test("No search results", function()
		Single:SetSearch("zzzzzz")

		assert(
			Single.Root.Panel.OptionsList.EmptyLabel.Visible
		)

		assert(
			Single.Root.Panel.OptionsList.EmptyLabel.Text
				== "No matching options"
		)
	end)

	-- 35

	Test("Search reset on close", function()
		Single:Close()
		Single:Open()

		assert(Single.Root.Panel.SearchBox.Text == "")

		local Visible = 0

		for _, Child in
			Single.Root.Panel.OptionsList:GetChildren()
		do
			if Child:IsA("TextButton")
				and Child.Visible
			then
				Visible += 1
			end
		end

		assert(Visible == 4)

		Single:Close()
	end)

	-- 36

	Test("Scrollable options limit", function()
		local Object = Section:CreateDropdown({
			Name = "Scrollable",
			Options = {"A", "B", "C", "D", "E"},
			MaxVisibleOptions = 3,
		})

		Object:Open()

		local List = Object.Root.Panel.OptionsList

		assert(List.ScrollingEnabled)
		assert(List.Size.Y.Offset == 98)

		Object:Destroy()
	end)

	-- 37

	Test("Disabled state", function()
		Single:Open()
		Single:SetEnabled(false)

		assert(not Single:IsEnabled())
		assert(not Single:IsOpen())
		assert(not Single:Open())
		assert(not Single.Root.Field.Interactable)
	end)

	-- 38

	Test("Disabled programmatic selection", function()
		local Before = Calls

		Single:SetValue("Extreme")

		assert(Single:GetValue() == "Extreme")
		assert(Calls == Before + 1)

		Single:SetEnabled(true)

		assert(Single.Root.Field.Interactable)
	end)

	-- 39

	Test("Visibility management", function()
		Single:Open()
		Single:SetVisible(false)

		assert(not Single:IsVisible())
		assert(not Single:IsOpen())
		assert(not Single:Open())

		Single:SetVisible(true)

		assert(Single:IsVisible())
	end)

	-- 40

	Test("Dynamic appearance", function()
		Single:SetName("Renamed Dropdown")

		assert(
			Section:GetComponent("Renamed Dropdown")
				== Single
		)

		Single:SetDescription("Updated description")

		assert(Single.Root.Size.Y.Offset == 92)

		Single:SetDescription(nil)

		assert(Single.Root.Size.Y.Offset == 76)

		Single:SetIcon("settings")
		assert(Single.Root.Icon.Visible)

		Single:SetIcon("invalid-icon-name")
		assert(not Single.Root.Icon.Visible)

		Single:SetIcon("layers")
	end)

	-- 41

	Test("Theme propagation", function()
		Single:Open()

		local Previous = Single:GetValue()

		Window:SetTheme("Light")

		local Palette = Window:GetPalette()

		assert(ColorsEqual(
			Single.Root.Field.BackgroundColor3,
			Palette.Background
			))

		assert(ColorsEqual(
			Single.Root.Panel.BackgroundColor3,
			Palette.Background
			))

		assert(Single:GetValue() == Previous)
		assert(Single:IsOpen())

		Window:SetTheme("Dark")

		Single:Close()
	end)

	-- 42

	Test("Accent propagation", function()
		local Accent = Color3.fromRGB(255, 80, 160)

		Single:Open()

		Window:SetAccent(Accent)

		assert(ColorsEqual(
			Single.Root.Icon.ImageColor3,
			Accent
			))

		local Stroke =
			Single.Root.Field:FindFirstChildOfClass("UIStroke")

		assert(ColorsEqual(Stroke.Color, Accent))

		Window:ResetAccent()

		Single:Close()
	end)

	-- 43

	Test("Callback replacement and protection", function()
		local Received = nil

		Single:SetCallback(function(Value)
			Received = Value
		end)

		Single:SetValue("Hard")

		assert(Received == "Hard")

		Single:SetCallback(function()
			error("Intentional Dropdown callback error")
		end)

		assert(Single:SetValue("Easy"))
		assert(Single:GetValue() == "Easy")

		Single:SetCallback(nil)
	end)

	-- 44

	Test("Invalid configuration protection", function()
		local Before = Section:GetComponentCount()
		local Children = #Section.Content:GetChildren()

		for _, Config in {
			{
				Name = "Invalid Options",
				Options = {"A", 123},
			},
			{
				Name = "Invalid Default",
				Options = {"A"},
				Default = "Unknown",
			},
			{
				Name = "Invalid Multi",
				Options = {"A"},
				Multi = true,
				Default = "A",
			},
			{
				Name = "Invalid Limit",
				MaxVisibleOptions = 0,
			},
			{
				Name = "Invalid Search",
				Searchable = "yes",
			},
			} do
			local Success = pcall(function()
				Section:CreateDropdown(Config)
			end)

			assert(not Success)
		end

		assert(Section:GetComponentCount() == Before)
		assert(#Section.Content:GetChildren() == Children)
	end)

	-- 45

	Test("Repeated option rebuild cleanup", function()
		local Object = Section:CreateDropdown({
			Name = "Rebuild",
			Options = {"A", "B"},
		})

		local ConnectionCount =
			#Object._connections

		for Index = 1, 20 do
			Object:SetOptions({
				"Option " .. Index,
				"Second",
			}, true)
		end

		local Rows = 0

		for _, Child in
			Object.Root.Panel.OptionsList:GetChildren()
		do
			if Child:IsA("TextButton") then
				Rows += 1
			end
		end

		assert(Rows == 2)

		assert(
			#Object._connections == ConnectionCount
		)

		Object:Destroy()
	end)

	-- 46

	Test("Mixed component registration", function()
		local Button = Section:CreateButton({
			Name = "Button",
		})

		local Toggle = Section:CreateToggle({
			Name = "Toggle",
		})

		local Slider = Section:CreateSlider({
			Name = "Slider",
		})

		local Input = Section:CreateInput({
			Name = "Input",
		})

		assert(Section:GetComponentCount() == 6)

		assert(
			Button.Root.LayoutOrder
				> Multi.Root.LayoutOrder
		)

		assert(
			Input.Root.LayoutOrder
				> Slider.Root.LayoutOrder
		)

		Button:Destroy()
		Toggle:Destroy()
		Slider:Destroy()
		Input:Destroy()
	end)

	-- 47

	Test("Section removal", function()
		local Object = Section:CreateDropdown({
			Name = "Remove Me",
			Options = {"A"},
		})

		Object:Open()

		assert(Section:RemoveComponent(Object))
		assert(Object:IsDestroyed())
		assert(not Object:IsOpen())
		assert(not Object:SetValue("A"))
		assert(not Object:Open())
	end)

	-- 48

	Test("External root destruction", function()
		local Object = Section:CreateDropdown({
			Name = "External",
			Options = {"A", "B"},
		})

		Object:Open()
		Object.Root:Destroy()

		task.wait()

		assert(Object:IsDestroyed())

		assert(
			Section:GetComponent("External") == nil
		)
	end)

	-- 49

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

		local Input = Section:CreateInput({
			Name = "Cleanup Input",
		})

		Single:Open()
		Multi:Open()

		Section:ClearComponents()

		assert(Single:IsDestroyed())
		assert(Multi:IsDestroyed())
		assert(Button:IsDestroyed())
		assert(Toggle:IsDestroyed())
		assert(Slider:IsDestroyed())
		assert(Input:IsDestroyed())

		assert(Section:GetComponentCount() == 0)
	end)

	-- 50

	Test("Window lifecycle cleanup", function()
		local Object = Section:CreateDropdown({
			Name = "Final Dropdown",
			Options = {"A", "B"},
			Searchable = true,
		})

		Object:Open()

		Window:Close()

		assert(Window.IsClosed)
		assert(Section.IsDestroyed)
		assert(Object:IsDestroyed())

		assert(not Object:IsOpen())
		assert(Section:GetComponentCount() == 0)
		assert(Library:GetWindowCount() == 0)
	end)
end
