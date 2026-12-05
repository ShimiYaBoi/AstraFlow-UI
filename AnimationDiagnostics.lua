return function(Context)
	-- AstralFlow UI
	-- Stage 8.8.2
	-- Animation Reliability Regression Test

	local ReplicatedStorage =
		game:GetService("ReplicatedStorage")

	local TweenService =
		game:GetService("TweenService")

	local Players =
		game:GetService("Players")

	local Library = Context.Library

	local Animation = assert(Context.Animation)

	Library:DestroyAll()
	Library:SetDefaultTheme("Dark")


	local TestGui = Instance.new("ScreenGui")
	TestGui.Name = "AstralFlowAnimationTest"
	TestGui.ResetOnSpawn = false
	Context:Defer(function()
		for _, Object in TestGui:GetDescendants() do
			Animation.Cancel(Object)
		end
		TestGui:Destroy()
	end)
	TestGui.Parent =
		Players.LocalPlayer:WaitForChild("PlayerGui")

	local function Test(Name, Callback)
		return Context:Test(Name, Callback)
	end

	local function NewFrame()
		local Frame = Instance.new("Frame")

		Frame.Name = "AnimationTestFrame"
		Frame.Size = UDim2.fromOffset(100, 40)
		Frame.Position = UDim2.fromOffset(20, 20)

		Frame.BackgroundColor3 =
			Color3.fromRGB(30, 30, 30)

		Frame.BackgroundTransparency = 0
		Frame.BorderSizePixel = 0
		Frame.Parent = TestGui

		return Frame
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

	local function WaitUntil(Predicate, Timeout)
		local Deadline =
			os.clock() + (Timeout or 2)

		repeat
			if Predicate() then
				return true
			end

			task.wait()
		until os.clock() >= Deadline

		return Predicate()
	end

	local function WaitForAnimation(Object, Timeout)
		assert(
			WaitUntil(function()
				return not Animation.IsAnimating(Object)
			end, Timeout),
			"Animation did not finish before timeout"
		)
	end

	local function AssertPosition(Frame, Expected)
		local Actual = Frame.Position

		assert(
			Near(Actual.X.Scale, Expected.X.Scale)
				and Near(Actual.X.Offset, Expected.X.Offset)
				and Near(Actual.Y.Scale, Expected.Y.Scale)
				and Near(Actual.Y.Offset, Expected.Y.Offset),

			"Position mismatch. Expected "
				.. tostring(Expected)
				.. ", received "
				.. tostring(Actual)
		)
	end

	local function AssertTransparency(Frame, Expected)
		assert(
			Near(Frame.BackgroundTransparency, Expected),

			"Transparency mismatch. Expected "
				.. tostring(Expected)
				.. ", received "
				.. tostring(Frame.BackgroundTransparency)
		)
	end

	local Fast = TweenInfo.new(
		0.08,
		Enum.EasingStyle.Linear
	)

	local Slow = TweenInfo.new(
		0.3,
		Enum.EasingStyle.Linear
	)

	print("--------------------------------")
	print("ASTRALFLOW ANIMATION REGRESSION")
	print("--------------------------------")

	-- =====================================
	-- NATIVE TWEENSERVICE BASELINE
	-- =====================================

	-- Test 1

	Test("Native TweenService single property", function()
		local Frame = NewFrame()

		local Tween = TweenService:Create(
			Frame,
			Fast,
			{
				BackgroundTransparency = 1,
			}
		)

		Tween:Play()

		assert(WaitUntil(function()
			return Tween.PlaybackState
				== Enum.PlaybackState.Completed
		end))

		AssertTransparency(Frame, 1)

		Tween:Destroy()
		Frame:Destroy()
	end)

	-- Test 2

	Test("Native TweenService multiple properties", function()
		local Frame = NewFrame()

		local Target = UDim2.fromOffset(150, 100)
		local Color = Color3.fromRGB(255, 80, 160)

		local Tween = TweenService:Create(
			Frame,
			Fast,
			{
				Position = Target,
				BackgroundColor3 = Color,
				BackgroundTransparency = 0.5,
			}
		)

		Tween:Play()

		assert(WaitUntil(function()
			return Tween.PlaybackState
				== Enum.PlaybackState.Completed
		end))

		AssertPosition(Frame, Target)
		AssertTransparency(Frame, 0.5)

		assert(ColorsEqual(
			Frame.BackgroundColor3,
			Color
			))

		Tween:Destroy()
		Frame:Destroy()
	end)

	-- Test 3

	Test("Native conflicting tween replacement", function()
		local Frame = NewFrame()

		local First = TweenService:Create(
			Frame,
			Slow,
			{
				BackgroundTransparency = 1,
			}
		)

		First:Play()

		task.wait(0.03)

		local Second = TweenService:Create(
			Frame,
			Fast,
			{
				BackgroundTransparency = 0.25,
			}
		)

		Second:Play()

		assert(WaitUntil(function()
			return Second.PlaybackState
				== Enum.PlaybackState.Completed
		end))

		AssertTransparency(Frame, 0.25)

		assert(
			First.PlaybackState
				== Enum.PlaybackState.Cancelled
		)

		First:Destroy()
		Second:Destroy()
		Frame:Destroy()
	end)

	-- =====================================
	-- ANIMATION UTILITY
	-- =====================================

	-- Test 4

	Test("Animation presets", function()
		assert(Near(Animation.Presets.Fast.Time, 0.12),
			"Incorrect Fast duration")

		assert(Near(Animation.Presets.Normal.Time, 0.2),
			"Incorrect Normal duration")

		assert(Near(Animation.Presets.Slow.Time, 0.35),
			"Incorrect Slow duration")

		assert(Near(Animation.Presets.Spring.Time, 0.4),
			"Incorrect Spring duration")
	end)

	-- Test 5

	Test("Single-property animation", function()
		local Frame = NewFrame()

		Animation.Play(Frame, {
			BackgroundTransparency = 1,
		}, "Fast")

		assert(Animation.IsAnimating(Frame))

		WaitForAnimation(Frame)

		AssertTransparency(Frame, 1)

		Frame:Destroy()
	end)

	-- Test 6

	Test("Multiple-property animation", function()
		local Frame = NewFrame()

		local Target = UDim2.fromOffset(200, 100)
		local Color = Color3.fromRGB(151, 105, 255)

		Animation.Play(Frame, {
			Position = Target,
			BackgroundColor3 = Color,
			BackgroundTransparency = 0.5,
		}, "Normal")

		WaitForAnimation(Frame)

		AssertPosition(Frame, Target)
		AssertTransparency(Frame, 0.5)

		assert(ColorsEqual(
			Frame.BackgroundColor3,
			Color
			))

		Frame:Destroy()
	end)

	-- Test 7

	Test("Custom TweenInfo", function()
		local Frame = NewFrame()

		Animation.Play(Frame, {
			BackgroundTransparency = 0.75,
		}, Fast)

		WaitForAnimation(Frame)

		AssertTransparency(Frame, 0.75)

		Frame:Destroy()
	end)

	-- Test 8

	Test("Default animation preset", function()
		local Frame = NewFrame()

		Animation.Play(Frame, {
			BackgroundTransparency = 0.5,
		})

		WaitForAnimation(Frame)

		AssertTransparency(Frame, 0.5)

		Frame:Destroy()
	end)

	-- Test 9

	Test("Completion registry cleanup", function()
		local Frame = NewFrame()

		assert(not Animation.IsAnimating(Frame))

		Animation.Play(Frame, {
			BackgroundTransparency = 1,
		}, Fast)

		assert(Animation.IsAnimating(Frame))

		WaitForAnimation(Frame)

		assert(not Animation.IsAnimating(Frame))

		Frame:Destroy()
	end)

	-- Test 10

	Test("Manual cancellation", function()
		local Frame = NewFrame()

		Animation.Play(Frame, {
			BackgroundTransparency = 1,
		}, Slow)

		task.wait(0.03)

		Animation.Cancel(Frame)

		assert(not Animation.IsAnimating(Frame))

		local CancelledValue =
			Frame.BackgroundTransparency

		task.wait(0.4)

		AssertTransparency(
			Frame,
			CancelledValue
		)

		Frame:Destroy()
	end)

	-- Test 11

	Test("Repeated cancellation is safe", function()
		local Frame = NewFrame()

		Animation.Cancel(Frame)

		Animation.Play(Frame, {
			BackgroundTransparency = 1,
		}, Slow)

		Animation.Cancel(Frame)
		Animation.Cancel(Frame)
		Animation.Cancel(Frame)

		assert(not Animation.IsAnimating(Frame))

		Frame:Destroy()
	end)

	-- Test 12

	Test("Conflicting animation replacement", function()
		local Frame = NewFrame()

		Animation.Play(Frame, {
			BackgroundTransparency = 1,
		}, Slow)

		task.wait(0.03)

		Animation.Play(Frame, {
			BackgroundTransparency = 0.25,
		}, Fast)

		WaitForAnimation(Frame)

		AssertTransparency(Frame, 0.25)

		Frame:Destroy()
	end)

	-- Test 13

	Test("Concurrent non-conflicting animations", function()
		local Frame = NewFrame()

		local Target = UDim2.fromOffset(250, 150)

		Animation.Play(Frame, {
			BackgroundTransparency = 0.8,
		}, Slow)

		Animation.Play(Frame, {
			Position = Target,
		}, Fast)

		WaitForAnimation(Frame)

		AssertTransparency(Frame, 0.8)
		AssertPosition(Frame, Target)

		Frame:Destroy()
	end)

	-- Test 14

	Test("Partial property conflict", function()
		local Frame = NewFrame()

		Animation.Play(Frame, {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(300, 200),
		}, Slow)

		task.wait(0.03)

		Animation.Play(Frame, {
			BackgroundTransparency = 0.2,
		}, Fast)

		local CancelledPosition = Frame.Position

		WaitForAnimation(Frame)

		AssertTransparency(Frame, 0.2)

		-- Current policy:
		-- A property conflict cancels the entire old tween.

		AssertPosition(Frame, CancelledPosition)

		Frame:Destroy()
	end)

	-- Test 15

	Test("Immediate replacement without yielding", function()
		local Frame = NewFrame()

		for Index = 1, 50 do
			Animation.Play(Frame, {
				BackgroundTransparency = Index / 50,
			}, Fast)
		end

		WaitForAnimation(Frame)

		AssertTransparency(Frame, 1)

		Frame:Destroy()
	end)

	-- Test 16

	Test("Rapid replacement across frames", function()
		local Frame = NewFrame()

		for Index = 1, 30 do
			Animation.Play(Frame, {
				BackgroundTransparency = Index / 30,
			}, Fast)

			task.wait()
		end

		WaitForAnimation(Frame)

		AssertTransparency(Frame, 1)

		Frame:Destroy()
	end)

	-- Test 17

	Test("Independent Instance isolation", function()
		local A = NewFrame()
		local B = NewFrame()

		Animation.Play(A, {
			BackgroundTransparency = 1,
		}, Slow)

		Animation.Play(B, {
			BackgroundTransparency = 0.6,
		}, Fast)

		Animation.Cancel(A)

		assert(not Animation.IsAnimating(A))

		WaitForAnimation(B)

		AssertTransparency(B, 0.6)

		A:Destroy()
		B:Destroy()
	end)

	-- Test 18

	Test("Destroy Instance during animation", function()
		local Frame = NewFrame()

		Animation.Play(Frame, {
			BackgroundTransparency = 1,
		}, Slow)

		assert(Animation.IsAnimating(Frame))

		Frame:Destroy()

		WaitForAnimation(Frame)

		assert(not Animation.IsAnimating(Frame))
	end)

	-- Test 19

	Test("Invalid animation preset protection", function()
		local Frame = NewFrame()

		local Success = pcall(function()
			Animation.Play(Frame, {
				BackgroundTransparency = 1,
			}, "InvalidPreset")
		end)

		assert(not Success)
		assert(not Animation.IsAnimating(Frame))

		Frame:Destroy()
	end)

	-- Test 20

	Test("Invalid property preserves existing animation", function()
		local Frame = NewFrame()

		Animation.Play(Frame, {
			BackgroundTransparency = 0.7,
		}, Slow)

		local Success = pcall(function()
			Animation.Play(Frame, {
				InvalidProperty = 123,
			}, Fast)
		end)

		assert(not Success)

		WaitForAnimation(Frame)

		AssertTransparency(Frame, 0.7)

		Frame:Destroy()
	end)

	-- =====================================
	-- COMPONENT INTEGRATION
	-- =====================================

	local Window = Library:CreateWindow({
		Title = "AstralFlow UI",
		Subtitle = "ANIMATION INTEGRATION",
		Theme = "Dark",
		Size = Vector2.new(680, 440),
	})

	local Main = Window:CreateTab({
		Name = "Main",
	})

	local Section = Main:CreateSection({
		Name = "Animation Tests",
	})

	local Toggle = Section:CreateToggle({
		Name = "Animated Toggle",
		Default = false,
	})

	local Button = Section:CreateButton({
		Name = "Animated Button",
	})

	local Track = Toggle.Root:FindFirstChild("Track")
	local Knob = Track and Track:FindFirstChild("Knob")

	-- Test 21

	Test("Toggle repeated ON and OFF animations", function()
		assert(Track, "Track not found")
		assert(Knob, "Knob not found")

		for Index = 1, 10 do
			Toggle:SetValue(true, true)

			WaitForAnimation(Track)
			WaitForAnimation(Knob)

			assert(
				Near(Knob.Position.X.Offset, 30),
				"ON position failed at iteration "
					.. Index
					.. ": "
					.. tostring(Knob.Position)
			)

			assert(ColorsEqual(
				Track.BackgroundColor3,
				Window:GetPalette().Accent
				))

			Toggle:SetValue(false, true)

			WaitForAnimation(Track)
			WaitForAnimation(Knob)

			assert(
				Near(Knob.Position.X.Offset, 12),
				"OFF position failed at iteration "
					.. Index
					.. ": "
					.. tostring(Knob.Position)
			)

			assert(ColorsEqual(
				Track.BackgroundColor3,
				Window:GetPalette().Border
				))
		end
	end)

	-- Test 22

	Test("Rapid Toggle state changes", function()
		assert(Track and Knob)

		for Index = 1, 50 do
			Toggle:Toggle(true)

			if Index % 5 == 0 then
				task.wait()
			end
		end

		Toggle:SetValue(true, true)

		WaitForAnimation(Track)
		WaitForAnimation(Knob)

		assert(Toggle:GetValue() == true)

		assert(
			Near(Knob.Position.X.Offset, 30),
			"Final Toggle position is incorrect"
		)

		assert(ColorsEqual(
			Track.BackgroundColor3,
			Window:GetPalette().Accent
			))
	end)

	-- Test 23

	Test("Rapid theme and accent changes", function()
		assert(Track and Knob)

		for Index = 1, 20 do
			Window:SetTheme(
				if Index % 2 == 0
					then "Dark"
					else "Light"
			)

			Window:SetAccent(
				Color3.fromRGB(
					Index * 10,
					80,
					160
				)
			)

			Toggle:Toggle(true)

			if Index % 5 == 0 then
				task.wait()
			end
		end

		local Accent =
			Color3.fromRGB(255, 80, 160)

		Window:SetTheme("Light")
		Window:SetAccent(Accent)

		Toggle:SetValue(true, true)

		WaitForAnimation(Track)
		WaitForAnimation(Knob)
		WaitForAnimation(Window.Root)
		WaitForAnimation(Button.Root)

		local Palette = Window:GetPalette()

		assert(Window:GetTheme() == "Light")

		assert(ColorsEqual(
			Window.Root.BackgroundColor3,
			Palette.Background
			))

		assert(ColorsEqual(
			Track.BackgroundColor3,
			Accent
			))

		assert(ColorsEqual(
			Toggle:GetPalette().Accent,
			Accent
			))

		assert(ColorsEqual(
			Button:GetPalette().Accent,
			Accent
			))

		assert(Near(Knob.Position.X.Offset, 30))
	end)

	-- Test 24

	Test("Window cleanup during active animations", function()
		assert(Track and Knob)

		Toggle:SetValue(false, true)

		local Instances = Window.Root:GetDescendants()
		table.insert(Instances, Window.Root)

		Window:Close()

		assert(Window.IsClosed)
		assert(Toggle:IsDestroyed())
		assert(Button:IsDestroyed())

		assert(#Toggle._connections == 0)
		assert(#Button._connections == 0)

		for _, Object in Instances do
			assert(
				WaitUntil(function()
					return not Animation.IsAnimating(Object)
				end),

				"Animation registry was not cleared: "
					.. Object.Name
			)
		end

		assert(Library:GetWindowCount() == 0)
	end)

	-- =====================================
	-- FINAL CLEANUP
	-- =====================================

	Library:DestroyAll()
	Library:SetDefaultTheme("Dark")

	-- TestGui cleanup is registered with the runner.
end
