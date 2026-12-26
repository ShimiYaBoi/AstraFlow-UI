return function(Context)
	-- AstralFlow UI
	-- Stage 8.8.2
	-- Public Animation Integration Test

	local ReplicatedStorage =
		game:GetService("ReplicatedStorage")


	local Library = Context.Library

	Library:DestroyAll()
	Library:SetDefaultTheme("Dark")


	-- =====================================
	-- TEST UTILITIES
	-- =====================================

	local function Test(Name, Callback)
		return Context:Test(Name, Callback)
	end

	local function Near(A, B, Tolerance)
		return math.abs(A - B)
			<= (Tolerance or 0.001)
	end

	local function ColorsEqual(A, B)
		return Near(A.R, B.R)
			and Near(A.G, B.G)
			and Near(A.B, B.B)
	end

	local function UDim2Equal(A, B)
		return Near(A.X.Scale, B.X.Scale)
			and Near(A.X.Offset, B.X.Offset)
			and Near(A.Y.Scale, B.Y.Scale)
			and Near(A.Y.Offset, B.Y.Offset)
	end

	local function WaitFor(Predicate, Message)
		local Deadline = os.clock() + 3
		local StableSince = nil

		repeat
			if Predicate() then
				StableSince = StableSince or os.clock()

				if os.clock() - StableSince >= 0.25 then
					return
				end
			else
				StableSince = nil
			end

			task.wait()
		until os.clock() >= Deadline

		error(
			Message or "Animation target was not reached",
			2
		)
	end

	local function CreateTestWindow(Name)
		local Window = Library:CreateWindow({
			Title = Name,
			Subtitle = "PUBLIC ANIMATION TEST",
			Size = Vector2.new(680, 440),
			Theme = "Dark",
		})

		local Main = Window:CreateTab({
			Name = "Main",
			Icon = "house",
		})

		local Settings = Window:CreateTab({
			Name = "Settings",
			Icon = "settings",
		})

		local Section = Main:CreateSection({
			Name = "Components",
		})

		local Toggle = Section:CreateToggle({
			Name = "Animated Toggle",
			Default = false,
		})

		local Button = Section:CreateButton({
			Name = "Animated Button",
		})

		local Track =
			Toggle.Root:FindFirstChild("Track")

		assert(Track, "Toggle Track not found")

		local Knob = Track:FindFirstChild("Knob")

		assert(Knob, "Toggle Knob not found")

		return {
			Window = Window,
			Main = Main,
			Settings = Settings,
			Section = Section,
			Toggle = Toggle,
			Button = Button,
			Track = Track,
			Knob = Knob,
		}
	end

	local function WaitForToggle(Context, Expected)
		local Palette = Context.Window:GetPalette()

		local ExpectedPosition =
			if Expected then 30 else 12

		local ExpectedColor =
			if Expected
			then Palette.Accent
			else Palette.Border

		WaitFor(function()
			return Context.Toggle:GetValue() == Expected

				and Near(
					Context.Knob.Position.X.Offset,
					ExpectedPosition
				)

				and ColorsEqual(
					Context.Track.BackgroundColor3,
					ExpectedColor
				)
		end,

		"Toggle animation mismatch. Expected: "
			.. tostring(Expected)
		)
	end

	local function WaitForTheme(Context)
		local Palette = Context.Window:GetPalette()

		WaitFor(function()
			return ColorsEqual(
				Context.Window.Root.BackgroundColor3,
				Palette.Background
			)

				and ColorsEqual(
					Context.Window.Sidebar.BackgroundColor3,
					Palette.Surface
				)

				and ColorsEqual(
					Context.Main.Page.ScrollBarImageColor3,
					Palette.Accent
				)
		end, "Window theme animation mismatch")
	end

	local function WaitForTab(Context, Target)
		WaitFor(function()
			return Context.Window:GetActiveTab() == Target

				and Context.Main.Page.Visible
				== (Target == Context.Main)

				and Context.Settings.Page.Visible
				== (Target == Context.Settings)

				and Near(
					Target.NavigationButton.BackgroundTransparency,
					0
				)
		end, "Tab selection animation mismatch")
	end

	-- =====================================
	-- INITIAL SETUP
	-- =====================================

	print("--------------------------------")
	print("ASTRALFLOW PUBLIC ANIMATION TEST")

	print(
		"Distribution:",
		Context.Distribution
	)

	print("--------------------------------")

	local A = CreateTestWindow("Animation Window A")

	-- =====================================
	-- TOGGLE ANIMATIONS
	-- =====================================

	-- Test 1

	Test("Toggle ON animation", function()
		A.Toggle:SetValue(true, true)

		WaitForToggle(A, true)
	end)

	-- Test 2

	Test("Toggle OFF animation", function()
		A.Toggle:SetValue(false, true)

		WaitForToggle(A, false)
	end)

	-- Test 3

	Test("Repeated Toggle animations", function()
		for Index = 1, 5 do
			A.Toggle:SetValue(true, true)
			WaitForToggle(A, true)

			A.Toggle:SetValue(false, true)
			WaitForToggle(A, false)
		end
	end)

	-- Test 4

	Test("Immediate Toggle state replacement", function()
		for Index = 1, 100 do
			A.Toggle:Toggle(true)
		end

		A.Toggle:SetValue(true, true)

		WaitForToggle(A, true)
	end)

	-- Test 5

	Test("Rapid Toggle changes across frames", function()
		for Index = 1, 30 do
			A.Toggle:Toggle(true)

			task.wait()
		end

		A.Toggle:SetValue(false, true)

		WaitForToggle(A, false)
	end)

	-- =====================================
	-- THEME AND ACCENT ANIMATIONS
	-- =====================================

	-- Test 6

	Test("Light theme transition", function()
		A.Toggle:SetValue(true, true)

		A.Window:SetTheme("Light")

		WaitForTheme(A)
		WaitForToggle(A, true)

		assert(A.Window:GetTheme() == "Light")

		assert(ColorsEqual(
			A.Toggle:GetPalette().Background,
			A.Window:GetPalette().Background
			))
	end)

	-- Test 7

	Test("Accent transition and reset", function()
		local Accent = Color3.fromRGB(255, 80, 160)

		A.Window:SetAccent(Accent)

		WaitForTheme(A)
		WaitForToggle(A, true)

		assert(ColorsEqual(
			A.Track.BackgroundColor3,
			Accent
			))

		A.Window:ResetAccent()

		WaitForTheme(A)
		WaitForToggle(A, true)
	end)

	-- Test 8

	Test("Rapid theme and accent replacement", function()
		for Index = 1, 30 do
			A.Window:SetTheme(
				if Index % 2 == 0
					then "Dark"
					else "Light"
			)

			A.Window:SetAccent(
				Color3.fromRGB(
					Index * 8,
					100,
					180
				)
			)

			A.Toggle:Toggle(true)

			if Index % 5 == 0 then
				task.wait()
			end
		end

		local FinalAccent =
			Color3.fromRGB(80, 180, 255)

		A.Window:SetTheme("Dark")
		A.Window:SetAccent(FinalAccent)

		A.Toggle:SetValue(true, true)

		WaitForTheme(A)
		WaitForToggle(A, true)

		assert(A.Window:GetTheme() == "Dark")

		assert(ColorsEqual(
			A.Track.BackgroundColor3,
			FinalAccent
			))
	end)

	-- =====================================
	-- TAB ANIMATIONS
	-- =====================================

	-- Test 9

	Test("Tab selection transition", function()
		A.Window:SelectTab(A.Settings)

		WaitForTab(A, A.Settings)

		A.Window:SelectTab(A.Main)

		WaitForTab(A, A.Main)
	end)

	-- Test 10

	Test("Rapid tab selection replacement", function()
		for Index = 1, 50 do
			A.Window:SelectTab(
				if Index % 2 == 0
					then A.Main
					else A.Settings
			)

			if Index % 5 == 0 then
				task.wait()
			end
		end

		A.Window:SelectTab(A.Settings)

		WaitForTab(A, A.Settings)

		A.Window:SelectTab(A.Main)

		WaitForTab(A, A.Main)
	end)

	-- =====================================
	-- WINDOW ANIMATIONS
	-- =====================================

	local NormalSize = A.Window.Root.Size
	local NormalPosition = A.Window.Root.Position

	-- Test 11

	Test("Window minimize and restore", function()
		A.Window:Minimize()

		WaitFor(function()
			return A.Window.IsMinimized

				and A.Window.Root.Size.Y.Offset
				< NormalSize.Y.Offset
		end, "Window did not minimize")

		A.Window:Restore()

		WaitFor(function()
			return not A.Window.IsMinimized

				and UDim2Equal(
					A.Window.Root.Size,
					NormalSize
				)

				and UDim2Equal(
					A.Window.Root.Position,
					NormalPosition
				)
		end, "Window did not restore")
	end)

	-- Test 12

	Test("Window maximize and restore", function()
		A.Window:Maximize()

		WaitFor(function()
			return A.Window.IsMaximized

				and UDim2Equal(
					A.Window.Root.Position,
					UDim2.fromOffset(12, 12)
				)
		end, "Window did not maximize")

		A.Window:Restore()

		WaitFor(function()
			return not A.Window.IsMaximized

				and UDim2Equal(
					A.Window.Root.Size,
					NormalSize
				)

				and UDim2Equal(
					A.Window.Root.Position,
					NormalPosition
				)
		end, "Window did not restore")
	end)

	-- Test 13

	Test("Repeated Window animation cycles", function()
		for Index = 1, 3 do
			A.Window:Minimize()

			WaitFor(function()
				return A.Window.IsMinimized

					and A.Window.Root.Size.Y.Offset
					< NormalSize.Y.Offset
			end)

			A.Window:Restore()

			WaitFor(function()
				return not A.Window.IsMinimized

					and UDim2Equal(
						A.Window.Root.Size,
						NormalSize
					)
			end)

			A.Window:Maximize()

			WaitFor(function()
				return A.Window.IsMaximized

					and UDim2Equal(
						A.Window.Root.Position,
						UDim2.fromOffset(12, 12)
					)
			end)

			A.Window:Restore()

			WaitFor(function()
				return not A.Window.IsMaximized

					and UDim2Equal(
						A.Window.Root.Size,
						NormalSize
					)

					and UDim2Equal(
						A.Window.Root.Position,
						NormalPosition
					)
			end)
		end
	end)

	-- =====================================
	-- MULTIPLE WINDOW ISOLATION
	-- =====================================

	local B = CreateTestWindow("Animation Window B")

	-- Test 14

	Test("Independent Toggle animations", function()
		A.Toggle:SetValue(false, true)
		B.Toggle:SetValue(true, true)

		WaitForToggle(A, false)
		WaitForToggle(B, true)

		A.Toggle:SetValue(true, true)
		B.Toggle:SetValue(false, true)

		WaitForToggle(A, true)
		WaitForToggle(B, false)
	end)

	-- Test 15

	Test("Independent theme and accent animations", function()
		local AccentA = Color3.fromRGB(255, 80, 160)
		local AccentB = Color3.fromRGB(80, 200, 255)

		A.Window:SetTheme("Light")
		A.Window:SetAccent(AccentA)

		B.Window:SetTheme("Dark")
		B.Window:SetAccent(AccentB)

		A.Toggle:SetValue(true, true)
		B.Toggle:SetValue(true, true)

		WaitForTheme(A)
		WaitForTheme(B)

		WaitForToggle(A, true)
		WaitForToggle(B, true)

		assert(ColorsEqual(
			A.Track.BackgroundColor3,
			AccentA
			))

		assert(ColorsEqual(
			B.Track.BackgroundColor3,
			AccentB
			))

		assert(A.Window:GetTheme() == "Light")
		assert(B.Window:GetTheme() == "Dark")
	end)

	-- =====================================
	-- LIFECYCLE
	-- =====================================

	-- Test 16

	Test("Window destruction during animations", function()
		A.Toggle:SetValue(false, true)
		B.Toggle:SetValue(false, true)

		A.Window:SetTheme("Dark")
		B.Window:SetTheme("Light")

		A.Window:Close()

		assert(A.Window.IsClosed)
		assert(A.Toggle:IsDestroyed())
		assert(A.Button:IsDestroyed())

		assert(A.Toggle.Root.Parent == nil)
		assert(A.Button.Root.Parent == nil)

		assert(not B.Window.IsClosed)
		assert(not B.Toggle:IsDestroyed())

		WaitForTheme(B)
		WaitForToggle(B, false)

		B.Window:Close()

		assert(B.Window.IsClosed)
		assert(B.Toggle:IsDestroyed())
		assert(B.Button:IsDestroyed())

		assert(Library:GetWindowCount() == 0)
	end)

	-- =====================================
	-- FINAL CLEANUP
	-- =====================================

	Library:DestroyAll()
	Library:SetDefaultTheme("Dark")
end
