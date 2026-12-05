return function(Context)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")

	local Library = Context.Library

	local BaseComponent = assert(Context.BaseComponent)

	local Animation = assert(Context.Animation)

	Library:DestroyAll()
	Library:SetDefaultTheme("Dark")


	local function Test(Name, Callback)
		return Context:Test(Name, Callback)
	end

	local Window = Library:CreateWindow({
		Title = "AstralFlow UI",
		Subtitle = "COMPONENT REGRESSION TEST",
	})

	local Tab = Window:CreateTab({
		Name = "Main",
	})

	local Section = Tab:CreateSection({
		Name = "Components",
	})

	local function CreateComponent(ParentSection, Name, Config)
		local Root = Instance.new("Frame")

		Root.Name = Name
		Root.Size = UDim2.new(1, 0, 0, 40)
		Root.BorderSizePixel = 0
		Root.Parent = ParentSection.Content

		local Settings = table.clone(Config or {})
		Settings.Name = Name

		local Object = BaseComponent.new(
			Settings,
			"TestComponent",
			Root,
			ParentSection:GetPalette()
		)

		Object:_setThemeHandler(function(Palette)
			Root.BackgroundColor3 = Palette.Input
		end)

		return ParentSection:_registerComponent(Object)
	end

	local A = CreateComponent(Section, "A")
	local B = CreateComponent(Section, "B")
	local C = CreateComponent(Section, "C")

	Test("Component registration", function()
		assert(Section:GetComponentCount() == 3)
		assert(Section:GetComponent("A") == A)
		assert(A:GetName() == "A")
		assert(A:GetType() == "TestComponent")
	end)

	Test("Component ordering", function()
		assert(A.Root.LayoutOrder == 1)
		assert(B.Root.LayoutOrder == 2)
		assert(C.Root.LayoutOrder == 3)
	end)

	Test("Registry snapshot isolation", function()
		local Components = Section:GetComponents()
		table.clear(Components)

		assert(Section:GetComponentCount() == 3)
	end)

	Test("Visibility management", function()
		B:SetVisible(false)

		assert(not B:IsVisible())
		assert(not B.Root.Visible)

		B:SetVisible(true)

		assert(B:IsVisible())
	end)

	Test("Enabled state management", function()
		local Calls = 0

		local function Callback()
			Calls += 1
		end

		A:SetEnabled(false)

		assert(not A:IsEnabled())
		assert(not A:_invoke(Callback))
		assert(Calls == 0)

		A:SetEnabled(true)

		assert(A:IsEnabled())
		assert(A:_invoke(Callback))
		assert(Calls == 1)
	end)

	Test("Callback argument forwarding", function()
		local Received

		A:_invoke(function(Value)
			Received = Value
		end, 123)

		assert(Received == 123)
	end)

	Test("Callback error protection", function()
		local Success = A:_invoke(function()
			error("Intentional test error")
		end)

		assert(not Success)
		assert(not A:IsDestroyed())
	end)

	Test("Initial component configuration", function()
		local Hidden = CreateComponent(Section, "Hidden", {
			Visible = false,
			Enabled = false,
		})

		assert(not Hidden:IsVisible())
		assert(not Hidden:IsEnabled())

		Hidden:Destroy()
	end)

	Test("Theme propagation", function()
		Window:SetTheme("Light")

		assert(
			A:GetPalette().Input
				== Window:GetPalette().Input
		)

		assert(
			A.Root.BackgroundColor3
				== Window:GetPalette().Input
		)

		Window:SetTheme("Dark")
	end)

	Test("Accent propagation", function()
		local Accent = Color3.fromRGB(255, 80, 160)

		Window:SetAccent(Accent)

		assert(A:GetPalette().Accent == Accent)
		assert(B:GetPalette().Accent == Accent)
		assert(C:GetPalette().Accent == Accent)

		Window:ResetAccent()
	end)

	Test("Palette snapshot isolation", function()
		local Palette = A:GetPalette()

		Palette.Accent = Color3.new(0, 0, 0)

		assert(
			A:GetPalette().Accent
				== Window:GetPalette().Accent
		)
	end)

	Test("Connection cleanup", function()
		local Event = Instance.new("BindableEvent")

		local Connection = A:_trackConnection(
			Event.Event:Connect(function() end)
		)

		assert(Connection.Connected)

		A:Destroy()

		assert(not Connection.Connected)
		assert(A:IsDestroyed())
		assert(Section:GetComponent("A") == nil)

		Event:Destroy()
	end)

	Test("Component removal by name", function()
		assert(Section:RemoveComponent("B"))
		assert(B:IsDestroyed())
		assert(B.Root.Parent == nil)
		assert(Section:GetComponentCount() == 1)
	end)

	Test("Animation cleanup", function()
		Animation.Play(C.Root, {
			BackgroundTransparency = 1,
		}, TweenInfo.new(5))

		assert(Animation.IsAnimating(C.Root))

		C:Destroy()

		assert(not Animation.IsAnimating(C.Root))
		assert(Section:GetComponentCount() == 0)
	end)

	Test("Duplicate names", function()
		local First = CreateComponent(Section, "Duplicate")
		local Second = CreateComponent(Section, "Duplicate")

		assert(Section:GetComponent("Duplicate") == First)
		assert(Section:RemoveComponent(Second))
		assert(Second:IsDestroyed())
		assert(not First:IsDestroyed())

		First:Destroy()
	end)

	Test("Cross-section isolation", function()
		local Other = Tab:CreateSection({
			Name = "Other",
		})

		local Object = CreateComponent(Other, "OtherComponent")

		assert(not Section:RemoveComponent(Object))
		assert(not Object:IsDestroyed())
		assert(Other:GetComponentCount() == 1)

		Other:Destroy()

		assert(Object:IsDestroyed())
	end)

	Test("ClearComponents", function()
		local First = CreateComponent(Section, "First")
		local Second = CreateComponent(Section, "Second")

		Section:ClearComponents()

		assert(First:IsDestroyed())
		assert(Second:IsDestroyed())
		assert(Section:GetComponentCount() == 0)

		local New = CreateComponent(Section, "New")

		assert(New.Root.LayoutOrder == 1)

		New:Destroy()
	end)

	Test("External root destruction", function()
		local Object = CreateComponent(Section, "External")

		Object.Root:Destroy()

		-- Allow deferred Roblox signals to execute.
		task.wait()

		assert(Object:IsDestroyed())
		assert(Section:GetComponentCount() == 0)
	end)

	Test("Repeated destruction", function()
		local Object = CreateComponent(Section, "Repeated")

		Object:Destroy()
		Object:Destroy()

		assert(Object:IsDestroyed())
		assert(not Object:IsEnabled())
		assert(not Object:IsVisible())
		assert(Section:GetComponentCount() == 0)
	end)

	Test("Window lifecycle cleanup", function()
		local First = CreateComponent(Section, "CleanupA")
		local Second = CreateComponent(Section, "CleanupB")

		Window:Close()

		assert(Window.IsClosed)
		assert(Section.IsDestroyed)
		assert(First:IsDestroyed())
		assert(Second:IsDestroyed())
		assert(Section:GetComponentCount() == 0)
		assert(Library:GetWindowCount() == 0)
	end)
end
