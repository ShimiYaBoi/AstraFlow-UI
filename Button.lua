return function(Context)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")

	local Library = Context.Library

	Library:DestroyAll()
	Library:SetDefaultTheme("Dark")


	local function Test(Name, Callback)
		return Context:Test(Name, Callback)
	end

	local function ColorsEqual(
		A: Color3,
		B: Color3
	): boolean

		local Tolerance = 0.001

		return math.abs(A.R - B.R) < Tolerance
			and math.abs(A.G - B.G) < Tolerance
			and math.abs(A.B - B.B) < Tolerance
	end

	local Window = Library:CreateWindow({
		Title = "AstralFlow UI",
		Subtitle = "BUTTON REGRESSION TEST",
	})

	local Main = Window:CreateTab({
		Name = "Main",
	})

	local Section = Main:CreateSection({
		Name = "Buttons",
	})

	local Calls = 0

	local Button = Section:CreateButton({
		Name = "Test Button",
		Description = "Test description",
		Icon = "refresh-cw",

		Callback = function()
			Calls += 1
		end,
	})

	Test("Button creation", function()
		assert(Button:GetName() == "Test Button")
		assert(Button:GetType() == "Button")
		assert(Button.Root:IsA("TextButton"))
		assert(Button.Root.Parent == Section.Content)
	end)

	Test("Component registration", function()
		assert(Section:GetComponentCount() == 1)
		assert(Section:GetComponent("Test Button") == Button)
	end)

	Test("Callback execution", function()
		assert(Button:Fire())
		assert(Calls == 1)
	end)

	Test("Callback replacement", function()
		Button:SetCallback(function()
			Calls += 10
		end)

		assert(Button:Fire())
		assert(Calls == 11)
	end)

	Test("Disabled callback protection", function()
		Button:SetEnabled(false)

		assert(not Button:IsEnabled())
		assert(not Button.Root.Interactable)
		assert(not Button:Fire())
		assert(Calls == 11)

		Button:SetEnabled(true)

		assert(Button:IsEnabled())
		assert(Button.Root.Interactable)
		assert(Button:Fire())
		assert(Calls == 21)
	end)

	Test("Initial disabled configuration", function()
		local Disabled = Section:CreateButton({
			Name = "Disabled",
			Enabled = false,

			Callback = function()
				error("Should never execute")
			end,
		})

		assert(not Disabled:IsEnabled())
		assert(not Disabled.Root.Interactable)
		assert(not Disabled:Fire())

		Disabled:Destroy()
	end)

	Test("Visibility management", function()
		Button:SetVisible(false)

		assert(not Button:IsVisible())
		assert(not Button.Root.Visible)

		Button:SetVisible(true)

		assert(Button:IsVisible())
	end)

	Test("Initial hidden configuration", function()
		local Hidden = Section:CreateButton({
			Name = "Hidden",
			Visible = false,
		})

		assert(not Hidden:IsVisible())

		Hidden:Destroy()
	end)

	Test("Dynamic name update", function()
		Button:SetName("Renamed Button")

		assert(Button:GetName() == "Renamed Button")
		assert(Button.Root.Name == "Renamed ButtonButton")

		assert(
			Button.Root.TextContainer.Title.Text
				== "Renamed Button"
		)

		assert(
			Section:GetComponent("Renamed Button")
				== Button
		)

		assert(
			Section:GetComponent("Test Button")
				== nil
		)
	end)

	Test("Dynamic description update", function()
		Button:SetDescription("Updated description")

		local Label =
			Button.Root.TextContainer.Description

		assert(Label.Text == "Updated description")
		assert(Label.Visible)
		assert(Button.Root.Size.Y.Offset == 58)
	end)

	Test("Description removal", function()
		Button:SetDescription(nil)

		assert(
			not Button.Root.TextContainer.Description.Visible
		)

		assert(Button.Root.Size.Y.Offset == 42)

		Button:SetDescription("Restored")

		assert(Button.Root.Size.Y.Offset == 58)
	end)

	Test("Lucide icon update", function()
		Button:SetIcon("settings")

		local Data = Library:GetIcon("settings")
		local Icon = Button.Root.Icon

		assert(Data ~= nil)
		assert(Icon.Visible)
		assert(Icon.Image == Data.Image)
		assert(Icon.ImageRectOffset == Data.ImageRectOffset)
		assert(Icon.ImageRectSize == Data.ImageRectSize)
	end)

	Test("Invalid icon fallback", function()
		Button:SetIcon("invalid-icon-name")

		assert(not Button.Root.Icon.Visible)

		assert(
			Button.Root.TextContainer.Position.X.Offset
				== 12
		)
	end)

	Test("Icon removal", function()
		Button:SetIcon("apple")

		assert(Button.Root.Icon.Visible)

		Button:SetIcon(nil)

		assert(not Button.Root.Icon.Visible)

		Button:SetIcon("apple")
	end)

	Test("Theme propagation", function()
		Window:SetTheme("Light")

		local Palette = Window:GetPalette()

		assert(
			ColorsEqual(Button:GetPalette().Input, Palette.Input),
			"Component palette did not update"
		)

		task.wait(0.5)

		local Actual = Button.Root.BackgroundColor3

		assert(
			ColorsEqual(Actual, Palette.Input)
				or ColorsEqual(Actual, Palette.Hover),
			"Button background did not update: "
				.. tostring(Actual)
		)

		Window:SetTheme("Dark")

		task.wait(0.5)
	end)

	Test("Accent propagation", function()
		local Accent = Color3.fromRGB(255, 80, 160)

		Window:SetAccent(Accent)

		assert(
			ColorsEqual(Button:GetPalette().Accent, Accent),
			"Component accent did not update"
		)

		task.wait(0.5)

		local Actual = Button.Root.Icon.ImageColor3

		assert(
			ColorsEqual(Actual, Accent),
			"Icon accent did not update. Expected: "
				.. tostring(Accent)
				.. " | Actual: "
				.. tostring(Actual)
		)

		Window:ResetAccent()

		task.wait(0.5)
	end)

	Test("Protected callback error", function()
		Button:SetCallback(function()
			error("Intentional button callback error")
		end)

		assert(not Button:Fire())
		assert(not Button:IsDestroyed())
	end)

	Test("Optional callback", function()
		Button:SetCallback(nil)

		assert(Button:Fire())
	end)

	Test("Invalid configuration protection", function()
		local Before = Section:GetComponentCount()
		local ChildrenBefore = #Section.Content:GetChildren()

		local Success = pcall(function()
			Section:CreateButton({
				Name = "",
			})
		end)

		assert(not Success)

		assert(Section:GetComponentCount() == Before)

		assert(
			#Section.Content:GetChildren()
				== ChildrenBefore
		)
	end)

	Test("Direct destruction", function()
		local Temporary = Section:CreateButton({
			Name = "Temporary",
		})

		Temporary:Destroy()

		assert(Temporary:IsDestroyed())
		assert(Temporary.Root.Parent == nil)
		assert(not Temporary:Fire())

		assert(
			Section:GetComponent("Temporary") == nil
		)
	end)

	Test("Section removal", function()
		local Temporary = Section:CreateButton({
			Name = "Remove Me",
		})

		assert(Section:RemoveComponent(Temporary))
		assert(Temporary:IsDestroyed())

		assert(
			Section:GetComponent("Remove Me") == nil
		)
	end)

	Test("Multiple section isolation", function()
		local Other = Main:CreateSection({
			Name = "Other",
		})

		local OtherButton = Other:CreateButton({
			Name = "Other Button",
		})

		assert(not Section:RemoveComponent(OtherButton))
		assert(not OtherButton:IsDestroyed())

		Other:Destroy()

		assert(OtherButton:IsDestroyed())
	end)

	Test("ClearComponents", function()
		local Temporary = Section:CreateButton({
			Name = "Temporary",
		})

		Section:ClearComponents()

		assert(Button:IsDestroyed())
		assert(Temporary:IsDestroyed())
		assert(Section:GetComponentCount() == 0)
	end)

	Test("External root destruction", function()
		local Temporary = Section:CreateButton({
			Name = "External",
		})

		Temporary.Root:Destroy()

		task.wait()

		assert(Temporary:IsDestroyed())
		assert(not Temporary:Fire())
		assert(Section:GetComponentCount() == 0)
	end)

	Test("Window lifecycle cleanup", function()
		local Final = Section:CreateButton({
			Name = "Final Button",
		})

		Window:Close()

		assert(Window.IsClosed)
		assert(Section.IsDestroyed)
		assert(Final:IsDestroyed())
		assert(not Final:Fire())
		assert(Section:GetComponentCount() == 0)
		assert(Library:GetWindowCount() == 0)
	end)
end
