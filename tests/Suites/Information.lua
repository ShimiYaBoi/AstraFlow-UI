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

	local function WaitForLayout()
		for _ = 1, 5 do
			task.wait()
		end
	end

	local Window = Library:CreateWindow({
		Title = "AstralFlow UI",
		Subtitle = "INFORMATION REGRESSION TEST",
		Size = Vector2.new(680, 440),
	})

	local Main = Window:CreateTab({
		Name = "Main",
	})

	local Section = Main:CreateSection({
		Name = "Information",
	})

	local Label = Section:CreateLabel({
		Name = "Status",
		Text = "Online",
		Icon = "activity",
	})

	local Paragraph = Section:CreateParagraph({
		Name = "Instructions",
		Text = "Short text.",
		Icon = "info",
	})

	local Divider = Section:CreateDivider({
		Name = "Information Divider",
	})

	local CustomColor = Color3.fromRGB(
		255, 80, 160
	)

	-- LABEL TESTS

	-- 1

	Test("Label creation", function()
		assert(Label:GetType() == "Label")
		assert(Label:GetName() == "Status")
		assert(Label.Root:IsA("Frame"))
		assert(Label.Root.Parent == Section.Content)
	end)

	-- 2

	Test("Label initial text", function()
		assert(Label:GetText() == "Online")
		assert(Label.Root.ValueLabel.Text == "Online")
	end)

	-- 3

	Test("Label dynamic text", function()
		Label:SetText("Offline")

		assert(Label:GetText() == "Offline")
		assert(Label.Root.ValueLabel.Text == "Offline")
	end)

	-- 4

	Test("Label empty value layout", function()
		Label:SetText("")

		assert(not Label.Root.ValueLabel.Visible)
		assert(Label.Root.Title.Size.X.Scale == 1)

		Label:SetText("Online")

		assert(Label.Root.ValueLabel.Visible)
		assert(Label.Root.Title.Size.X.Scale == 0.5)
	end)

	-- 5

	Test("Label rename and registry", function()
		Label:SetName("Server Status")

		assert(Label:GetName() == "Server Status")
		assert(Label.Root.Title.Text == "Server Status")

		assert(
			Section:GetComponent("Server Status")
				== Label
		)
	end)

	-- 6

	Test("Label icon management", function()
		Label:SetIcon("settings")

		assert(Label.Root.Icon.Visible)
		assert(Label.Root.Title.Position.X.Offset == 38)

		Label:SetIcon("invalid-icon-name")

		assert(not Label.Root.Icon.Visible)
		assert(Label.Root.Title.Position.X.Offset == 12)

		Label:SetIcon(nil)

		assert(not Label.Root.Icon.Visible)

		Label:SetIcon("activity")
	end)

	-- 7

	Test("Label default color", function()
		assert(ColorsEqual(
			Label:GetColor(),
			Window:GetPalette().Accent
			))
	end)

	-- 8

	Test("Label custom color", function()
		Label:SetColor(CustomColor)

		assert(ColorsEqual(
			Label:GetColor(),
			CustomColor
			))

		assert(ColorsEqual(
			Label.Root.ValueLabel.TextColor3,
			CustomColor
			))
	end)

	-- 9

	Test("Label reset color", function()
		Label:ResetColor()

		assert(ColorsEqual(
			Label.Root.ValueLabel.TextColor3,
			Window:GetPalette().Accent
			))
	end)

	-- 10

	Test("Label enabled appearance", function()
		Label:SetColor(CustomColor)
		Label:SetEnabled(false)

		assert(not Label:IsEnabled())

		assert(ColorsEqual(
			Label.Root.ValueLabel.TextColor3,
			Window:GetPalette().Muted
			))

		Label:SetEnabled(true)

		assert(ColorsEqual(
			Label.Root.ValueLabel.TextColor3,
			CustomColor
			))

		Label:ResetColor()
	end)

	-- 11

	Test("Label visibility", function()
		Label:SetVisible(false)
		assert(not Label:IsVisible())

		Label:SetVisible(true)
		assert(Label:IsVisible())
	end)

	-- 12

	Test("Label minimal configuration", function()
		local Object = Section:CreateLabel({
			Name = "Minimal",
		})

		assert(Object:GetText() == "")
		assert(not Object.Root.Icon.Visible)
		assert(not Object.Root.ValueLabel.Visible)

		Object:Destroy()
	end)

	-- PARAGRAPH TESTS

	-- 13

	Test("Paragraph creation", function()
		assert(Paragraph:GetType() == "Paragraph")
		assert(Paragraph:GetName() == "Instructions")
		assert(Paragraph.Root:IsA("Frame"))
		assert(Paragraph.Root.Parent == Section.Content)
	end)

	-- 14

	Test("Paragraph initial text", function()
		assert(Paragraph:GetText() == "Short text.")
		assert(Paragraph.Root.Body.Text == "Short text.")
	end)

	-- 15

	Test("Paragraph automatic sizing properties", function()
		assert(
			Paragraph.Root.AutomaticSize
				== Enum.AutomaticSize.Y
		)

		assert(
			Paragraph.Root.Body.AutomaticSize
				== Enum.AutomaticSize.Y
		)

		assert(Paragraph.Root.Body.TextWrapped)
	end)

	-- 16

	Test("Paragraph dynamic multiline text", function()
		local Text = "First line.\nSecond line.\nThird line."

		Paragraph:SetText(Text)

		assert(Paragraph:GetText() == Text)
		assert(Paragraph.Root.Body.Text == Text)
	end)

	-- 17

	Test("Paragraph height expansion", function()
		Paragraph:SetText("Short text.")

		WaitForLayout()

		local ShortHeight =
			Paragraph.Root.AbsoluteSize.Y

		Paragraph:SetText(
			string.rep(
				"This is a long paragraph for testing "
					.. "automatic text wrapping. ",
				12
			)
		)

		WaitForLayout()

		assert(
			Paragraph.Root.AbsoluteSize.Y > ShortHeight,
			"Paragraph did not expand"
		)
	end)

	-- 18

	Test("Paragraph height contraction", function()
		local LongHeight =
			Paragraph.Root.AbsoluteSize.Y

		Paragraph:SetText("Short text.")

		WaitForLayout()

		assert(
			Paragraph.Root.AbsoluteSize.Y < LongHeight,
			"Paragraph did not contract"
		)
	end)

	-- 19

	Test("Paragraph empty body", function()
		Paragraph:SetText("")

		assert(Paragraph:GetText() == "")
		assert(not Paragraph.Root.Body.Visible)

		Paragraph:SetText("Restored text.")

		assert(Paragraph.Root.Body.Visible)
	end)

	-- 20

	Test("Paragraph rename and registry", function()
		Paragraph:SetName("Updated Instructions")

		assert(
			Paragraph.Root.Header.Title.Text
				== "Updated Instructions"
		)

		assert(
			Section:GetComponent("Updated Instructions")
				== Paragraph
		)
	end)

	-- 21

	Test("Paragraph icon management", function()
		Paragraph:SetIcon("book-open")

		assert(Paragraph.Root.Header.Icon.Visible)

		assert(
			Paragraph.Root.Header.Title.Position.X.Offset
				== 26
		)

		Paragraph:SetIcon("invalid-icon-name")

		assert(not Paragraph.Root.Header.Icon.Visible)

		assert(
			Paragraph.Root.Header.Title.Position.X.Offset
				== 0
		)

		Paragraph:SetIcon("info")
	end)

	-- 22

	Test("Paragraph custom color", function()
		Paragraph:SetColor(CustomColor)

		assert(ColorsEqual(
			Paragraph:GetColor(),
			CustomColor
			))

		assert(ColorsEqual(
			Paragraph.Root.Body.TextColor3,
			CustomColor
			))
	end)

	-- 23

	Test("Paragraph reset color", function()
		Paragraph:ResetColor()

		assert(ColorsEqual(
			Paragraph.Root.Body.TextColor3,
			Window:GetPalette().Muted
			))
	end)

	-- 24

	Test("Paragraph enabled appearance", function()
		Paragraph:SetColor(CustomColor)
		Paragraph:SetEnabled(false)

		assert(not Paragraph:IsEnabled())

		assert(
			Paragraph.Root.Body.TextTransparency == 0.35
				or math.abs(
					Paragraph.Root.Body.TextTransparency - 0.35
				) < 0.001
		)

		Paragraph:SetEnabled(true)

		assert(
			Paragraph.Root.Body.TextTransparency == 0
		)

		assert(ColorsEqual(
			Paragraph.Root.Body.TextColor3,
			CustomColor
			))

		Paragraph:ResetColor()
	end)

	-- 25

	Test("Paragraph visibility", function()
		Paragraph:SetVisible(false)

		assert(not Paragraph:IsVisible())

		Paragraph:SetVisible(true)

		assert(Paragraph:IsVisible())
	end)

	-- 26

	Test("Paragraph minimal configuration", function()
		local Object = Section:CreateParagraph({
			Name = "Minimal Paragraph",
		})

		assert(Object:GetText() == "")
		assert(not Object.Root.Body.Visible)

		Object:Destroy()
	end)

	-- DIVIDER TESTS

	-- 27

	Test("Divider creation", function()
		assert(Divider:GetType() == "Divider")

		assert(
			Divider:GetName()
				== "Information Divider"
		)

		assert(Divider.Root.Parent == Section.Content)
	end)

	-- 28

	Test("Divider default text", function()
		assert(
			Divider:GetText()
				== "Information Divider"
		)

		assert(Divider.Root.TextLabel.Visible)
		assert(Divider.Root.LeftLine.Visible)
		assert(Divider.Root.RightLine.Visible)
		assert(not Divider.Root.Line.Visible)
	end)

	-- 29

	Test("Divider without configuration", function()
		local Object = Section:CreateDivider()

		assert(Object:GetName() == "Divider")
		assert(Object:GetText() == "")

		assert(Object.Root.Line.Visible)
		assert(not Object.Root.TextLabel.Visible)

		Object:Destroy()
	end)

	-- 30

	Test("Divider explicit empty text", function()
		local Object = Section:CreateDivider({
			Name = "Separator",
			Text = "",
		})

		assert(Object:GetName() == "Separator")
		assert(Object:GetText() == "")
		assert(Object.Root.Line.Visible)

		Object:Destroy()
	end)

	-- 31

	Test("Divider dynamic text and layout", function()
		Divider:SetText("")

		assert(Divider.Root.Size.Y.Offset == 12)
		assert(Divider.Root.Line.Visible)
		assert(not Divider.Root.TextLabel.Visible)

		Divider:SetText("SETTINGS")

		assert(Divider.Root.Size.Y.Offset == 24)
		assert(Divider.Root.TextLabel.Visible)
		assert(not Divider.Root.Line.Visible)
	end)

	-- 32

	Test("Divider rename independence", function()
		Divider:SetName("Settings Divider")

		assert(
			Divider:GetName()
				== "Settings Divider"
		)

		assert(Divider:GetText() == "SETTINGS")

		assert(
			Section:GetComponent("Settings Divider")
				== Divider
		)
	end)

	-- 33

	Test("Divider responsive line layout", function()
		WaitForLayout()

		local Root = Divider.Root

		local Width = Root.AbsoluteSize.X
		local TextWidth = Root.TextLabel.Size.X.Offset

		local Left = Root.LeftLine.Size.X.Offset
		local Right = Root.RightLine.Size.X.Offset

		assert(Width > 0)
		assert(TextWidth > 0)
		assert(Left > 0)
		assert(Right > 0)

		assert(math.abs(Left - Right) < 0.01)

		assert(
			Left + Right + TextWidth <= Width + 1
		)
	end)

	-- 34

	Test("Divider custom color", function()
		Divider:SetColor(CustomColor)

		assert(ColorsEqual(
			Divider.Root.LeftLine.BackgroundColor3,
			CustomColor
			))

		assert(ColorsEqual(
			Divider.Root.TextLabel.TextColor3,
			CustomColor
			))
	end)

	-- 35

	Test("Divider reset color", function()
		Divider:ResetColor()

		assert(ColorsEqual(
			Divider.Root.LeftLine.BackgroundColor3,
			Window:GetPalette().Border
			))

		assert(ColorsEqual(
			Divider.Root.TextLabel.TextColor3,
			Window:GetPalette().Muted
			))
	end)

	-- 36

	Test("Divider enabled and visible states", function()
		Divider:SetEnabled(false)

		assert(not Divider:IsEnabled())

		assert(math.abs(
			Divider.Root.TextLabel.TextTransparency
			- 0.45
			) < 0.001)

		Divider:SetEnabled(true)

		assert(
			Divider.Root.TextLabel.TextTransparency == 0
		)

		Divider:SetVisible(false)
		assert(not Divider:IsVisible())

		Divider:SetVisible(true)
		assert(Divider:IsVisible())
	end)

	-- SHARED INTEGRATION TESTS

	-- 37

	Test("Information component registration", function()
		assert(Section:GetComponentCount() == 3)

		local Components = Section:GetComponents()

		assert(Components[1] == Label)
		assert(Components[2] == Paragraph)
		assert(Components[3] == Divider)

		assert(
			Label.Root.LayoutOrder
				< Paragraph.Root.LayoutOrder
		)

		assert(
			Paragraph.Root.LayoutOrder
				< Divider.Root.LayoutOrder
		)
	end)

	-- 38

	Test("Theme propagation", function()
		Window:SetTheme("Light")

		local Palette = Window:GetPalette()

		assert(ColorsEqual(
			Label.Root.BackgroundColor3,
			Palette.Input
			))

		assert(ColorsEqual(
			Paragraph.Root.BackgroundColor3,
			Palette.Input
			))

		assert(ColorsEqual(
			Divider.Root.LeftLine.BackgroundColor3,
			Palette.Border
			))

		Window:SetTheme("Dark")
	end)

	-- 39

	Test("Accent propagation", function()
		Window:SetAccent(CustomColor)

		assert(ColorsEqual(
			Label.Root.ValueLabel.TextColor3,
			CustomColor
			))

		assert(ColorsEqual(
			Paragraph.Root.Header.Icon.ImageColor3,
			CustomColor
			))

		Window:ResetAccent()
	end)

	-- 40

	Test("Custom color persistence", function()
		Label:SetColor(CustomColor)
		Paragraph:SetColor(CustomColor)
		Divider:SetColor(CustomColor)

		Window:SetTheme("Light")

		assert(ColorsEqual(
			Label.Root.ValueLabel.TextColor3,
			CustomColor
			))

		assert(ColorsEqual(
			Paragraph.Root.Body.TextColor3,
			CustomColor
			))

		assert(ColorsEqual(
			Divider.Root.TextLabel.TextColor3,
			CustomColor
			))

		Window:SetTheme("Dark")

		Label:ResetColor()
		Paragraph:ResetColor()
		Divider:ResetColor()
	end)

	-- 41

	Test("Invalid configuration protection", function()
		local Before = Section:GetComponentCount()
		local Children = #Section.Content:GetChildren()

		local InvalidConstructors = {
			function()
				Section:CreateLabel({
					Name = "",
				})
			end,

			function()
				Section:CreateLabel({
					Name = "Invalid",
					Text = 123,
				})
			end,

			function()
				Section:CreateParagraph({
					Name = "Invalid",
					Color = "Red",
				})
			end,

			function()
				Section:CreateParagraph({
					Name = "Invalid",
					Visible = "yes",
				})
			end,

			function()
				Section:CreateDivider({
					Text = false,
				})
			end,

			function()
				Section:CreateDivider({
					Enabled = 1,
				})
			end,
		}

		for _, Constructor in InvalidConstructors do
			local Success = pcall(Constructor)

			assert(not Success)
		end

		assert(Section:GetComponentCount() == Before)

		assert(
			#Section.Content:GetChildren()
				== Children
		)
	end)

	-- 42

	Test("Invalid setter protection", function()
		for _, Object in {Label, Paragraph, Divider} do
			local Previous = Object:GetText()

			local Success = pcall(function()
				Object:SetText(123)
			end)

			assert(not Success)
			assert(Object:GetText() == Previous)

			Success = pcall(function()
				Object:SetColor("Invalid")
			end)

			assert(not Success)
		end
	end)

	-- 43

	Test("Initial disabled and hidden configuration", function()
		local Object = Section:CreateLabel({
			Name = "Hidden Label",
			Text = "Hidden",
			Visible = false,
			Enabled = false,
		})

		assert(not Object:IsVisible())
		assert(not Object:IsEnabled())

		assert(ColorsEqual(
			Object.Root.ValueLabel.TextColor3,
			Window:GetPalette().Muted
			))

		Object:Destroy()
	end)

	-- 44

	Test("Mixed component integration", function()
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

		local Dropdown = Section:CreateDropdown({
			Name = "Dropdown",
			Options = {"A", "B"},
		})

		assert(Section:GetComponentCount() == 8)

		assert(
			Button.Root.LayoutOrder
				> Divider.Root.LayoutOrder
		)

		Button:Destroy()
		Toggle:Destroy()
		Slider:Destroy()
		Input:Destroy()
		Dropdown:Destroy()

		assert(Section:GetComponentCount() == 3)
	end)

	-- 45

	Test("Direct destruction and setter protection", function()
		local Object = Section:CreateLabel({
			Name = "Destroy Me",
			Text = "Original",
		})

		Object:Destroy()
		Object:Destroy()

		assert(Object:IsDestroyed())

		assert(
			Section:GetComponent("Destroy Me") == nil
		)

		Object:SetText("Ignored")

		assert(Object:GetText() == "Original")
	end)

	-- 46

	Test("External root destruction", function()
		local Object = Section:CreateDivider({
			Name = "External",
		})

		Object.Root:Destroy()

		task.wait()

		assert(Object:IsDestroyed())

		assert(
			Section:GetComponent("External") == nil
		)

		assert(#Object._connections == 0)
	end)

	-- 47

	Test("Section removal and mixed cleanup", function()
		local Object = Section:CreateParagraph({
			Name = "Remove Me",
			Text = "Temporary",
		})

		assert(Section:RemoveComponent(Object))
		assert(Object:IsDestroyed())

		Section:ClearComponents()

		assert(Label:IsDestroyed())
		assert(Paragraph:IsDestroyed())
		assert(Divider:IsDestroyed())

		assert(Section:GetComponentCount() == 0)
	end)

	-- 48

	Test("Window lifecycle cleanup", function()
		local FinalLabel = Section:CreateLabel({
			Name = "Final Label",
		})

		local FinalParagraph = Section:CreateParagraph({
			Name = "Final Paragraph",
			Text = "Cleanup test",
		})

		local FinalDivider = Section:CreateDivider()

		Window:Close()

		assert(Window.IsClosed)
		assert(Section.IsDestroyed)

		assert(FinalLabel:IsDestroyed())
		assert(FinalParagraph:IsDestroyed())
		assert(FinalDivider:IsDestroyed())

		assert(#FinalDivider._connections == 0)

		assert(Section:GetComponentCount() == 0)
		assert(Library:GetWindowCount() == 0)
	end)
end
