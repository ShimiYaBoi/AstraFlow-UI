return function(Context)
	-- AstralFlow UI
	-- Public API Smoke Test

	local ReplicatedStorage = game:GetService("ReplicatedStorage")

	local Library = Context.Library

	Library:DestroyAll()

	local Window = Library:CreateWindow({
		Title = "AstralFlow UI",
		Subtitle = "PUBLIC API SMOKE TEST",
		Size = Vector2.new(680, 440),
		Theme = "Dark",
	})

	local Tab = Window:CreateTab({
		Name = "Main",
	})

	local Section = Tab:CreateSection({
		Name = "Components",
	})


	local function Test(Name, Callback)
		return Context:Test(Name, Callback)
	end

	local Factories = {
		{
			Method = "CreateButton",
			Type = "Button",
			Config = {
				Name = "Button",
			},
		},
		{
			Method = "CreateToggle",
			Type = "Toggle",
			Config = {
				Name = "Toggle",
			},
		},
		{
			Method = "CreateSlider",
			Type = "Slider",
			Config = {
				Name = "Slider",
			},
		},
		{
			Method = "CreateInput",
			Type = "Input",
			Config = {
				Name = "Input",
			},
		},
		{
			Method = "CreateDropdown",
			Type = "Dropdown",
			Config = {
				Name = "Dropdown",
				Options = {"A", "B"},
			},
		},
		{
			Method = "CreateLabel",
			Type = "Label",
			Config = {
				Name = "Label",
				Text = "Working",
			},
		},
		{
			Method = "CreateParagraph",
			Type = "Paragraph",
			Config = {
				Name = "Paragraph",
				Text = "Public API smoke test.",
			},
		},
		{
			Method = "CreateDivider",
			Type = "Divider",
			Config = {
				Name = "Divider",
			},
		},
	}

	-- Tests 1-8: Public component factories

	for _, Entry in Factories do
		Test(Entry.Method, function()
			local Factory = Section[Entry.Method]

			assert(
				type(Factory) == "function",
				Entry.Method .. " is missing"
			)

			local Object = Factory(
				Section,
				Entry.Config
			)

			assert(
				Object:GetType() == Entry.Type,
				"Incorrect component type"
			)

			assert(
				Object.Root.Parent == Section.Content,
				"Incorrect component parent"
			)

			assert(
				Section:GetComponent(Entry.Config.Name)
					== Object,
				"Component was not registered"
			)

			assert(not Object:IsDestroyed())
		end)
	end

	-- Test 9: Registry completeness

	Test("All eight components registered", function()
		assert(Section:GetComponentCount() == 8)
	end)

	-- Test 10: Component ordering

	Test("Component ordering", function()
		local Components = Section:GetComponents()

		assert(#Components == 8)

		for Index, Object in Components do
			assert(
				Object:GetType()
					== Factories[Index].Type
			)

			assert(
				Object.Root.LayoutOrder == Index
			)
		end
	end)

	-- Test 11: Theme propagation

	Test("All components receive Light theme", function()
		Window:SetTheme("Light")

		local Palette = Window:GetPalette()

		for _, Object in Section:GetComponents() do
			local Colors = Object:GetPalette()

			assert(
				Colors.Input == Palette.Input,
				Object:GetType() .. " theme mismatch"
			)

			assert(Colors.Text == Palette.Text)
			assert(Colors.Accent == Palette.Accent)
		end
	end)

	-- Test 12: Accent propagation

	Test("All components receive accent", function()
		local Accent = Color3.fromRGB(255, 80, 160)

		Window:SetAccent(Accent)

		for _, Object in Section:GetComponents() do
			assert(
				Object:GetPalette().Accent == Accent,
				Object:GetType() .. " accent mismatch"
			)
		end

		Window:ResetAccent()
	end)

	-- Test 13: Complete lifecycle cleanup

	Test("Complete lifecycle cleanup", function()
		local Components = Section:GetComponents()

		Window:Close()

		for _, Object in Components do
			assert(
				Object:IsDestroyed(),
				Object:GetType() .. " was not destroyed"
			)

			assert(
				#Object._connections == 0,
				Object:GetType() .. " leaked connections"
			)
		end

		assert(Section:GetComponentCount() == 0)
		assert(Library:GetWindowCount() == 0)
	end)

	-- Ensure cleanup even if a test failed.

	Library:DestroyAll()
end
