-- AstralFlow UI | NotificationPublicAPI
return function(Context)
	local Library = Context.Library
	Library:ClearNotifications()
	Library:SetDefaultTheme("Dark")
	Library:ResetNotificationConfiguration()

	local Window = Library:CreateWindow({
		Title = "Notification Manager Test",
		Subtitle = "Stage 9.2.6",
		Theme = "Dark",
		Size = Vector2.new(680, 440),
	})



	local ExtraWindows = {}
	Context:Defer(function()
		Library:ClearNotifications()
		Library:ResetNotificationConfiguration()
		for _, Other in ExtraWindows do Other:Close() end
		Window:Close()
	end)
	local Dark = Window:GetPalette()

	local function Create(Config)
		Config = table.clone(Config or {})

		if Config.Duration == nil then
			Config.Duration = 60
		end

		return Window:Notify(Config)
	end

	local function CreateExtraWindow()
		local Other = Library:CreateWindow({
			Title = "Secondary Window",
			Theme = "Dark",
		})

		table.insert(ExtraWindows, Other)

		return Other
	end

	local function Clear()
		Window:ClearNotifications()

		for _, Other in ExtraWindows do
			Other:Close()
		end

		table.clear(ExtraWindows)

		Window:Restore()
		Library:ConfigureNotifications({Theme = "Dark"})
	end

	local function Test(Name, Callback)
		Context:Test("Manager / " .. Name, Callback)
		Clear()
	end

	local function ExpectError(Callback)
		local Success = pcall(Callback)

		assert(
			not Success,
			"Expected validation error"
		)
	end

	local function WaitUntil(Condition, Timeout)
		local Deadline = os.clock() + (Timeout or 3)

		repeat
			if Condition() then
				return
			end

			task.wait()
		until os.clock() >= Deadline

		assert(Condition(), "Condition timed out")
	end

	local function WaitForVisible(Object)
		WaitUntil(function()
			return Object:GetState() == "Visible"
		end)
	end

	local function WaitForDestroyed(Object)
		WaitUntil(function()
			return Object:IsDestroyed()
		end)
	end



	-- 01
	Test("Initial notification registry is empty", function()
		assert(Window:GetNotificationCount() == 0)
		assert(#Window:GetNotifications() == 0)
	end)

	-- 02
	Test("Public Notify method creates notification", function()
		local Object = Create()

		assert(Object ~= nil)
		assert(Object.Root ~= nil)
		assert(not Object:IsDestroyed())
	end)

	-- 03
	Test("Notify supports default configuration", function()
		local Object = Window:Notify()

		assert(Object:GetTitle() == "Notification")
		assert(Object:GetDescription() == "")
		assert(Object:GetType() == "Info")
		assert(Object:GetDuration() == 5)
		assert(Object:GetIcon() == "info")
	end)

	-- 04
	Test("Notify supports custom configuration", function()
		local Object = Create({
			Title = "Custom",
			Description = "Custom description",
			Type = "Success",
			Duration = 10,
			Icon = "star",
		})

		assert(Object:GetTitle() == "Custom")
		assert(Object:GetDescription() == "Custom description")
		assert(Object:GetType() == "Success")
		assert(Object:GetDuration() == 10)
		assert(Object:GetIcon() == "star")
	end)

	-- 07
	Test("Multiple notifications are registered", function()
		Create()
		Create()
		Create()

		assert(Window:GetNotificationCount() == 3)
	end)

	-- 08
	Test("Registry preserves creation order", function()
		local A = Create()
		local B = Create()
		local C = Create()

		local Registry = Window:GetNotifications()

		assert(Registry[1] == A)
		assert(Registry[2] == B)
		assert(Registry[3] == C)
	end)

	-- 09
	Test("Registry snapshots are isolated", function()
		local Object = Create()

		local Registry = Window:GetNotifications()

		table.clear(Registry)

		assert(Window:GetNotificationCount() == 1)
		assert(Window:GetNotifications()[1] == Object)
	end)

	-- 15
	Test("Repeated destruction is safe", function()
		local Object = Create()

		Object:Destroy()
		Object:Destroy()
		Object:Destroy()

		assert(Window:GetNotificationCount() == 0)
	end)

	-- 16
	Test("Dismissal retains notification during exit", function()
		local Object = Create()

		WaitForVisible(Object)

		assert(Object:Dismiss())
		assert(Object:IsDismissing())

		assert(Window:GetNotificationCount() == 1)
	end)

	-- 19
	Test("Persistent notification remains registered", function()
		local Object = Create({
			Duration = 0,
		})

		WaitForVisible(Object)

		task.wait(0.5)

		assert(Window:GetNotificationCount() == 1)
		assert(not Object:IsDestroyed())
		assert(Object:IsPersistent())
	end)

	-- 25
	Test("Clearing an empty registry is safe", function()
		Window:ClearNotifications()
		Window:ClearNotifications()

		assert(Window:GetNotificationCount() == 0)
	end)

	-- 28
	Test("Invalid configuration type is rejected", function()
		ExpectError(function()
			Window:Notify("Invalid")
		end)

		assert(Window:GetNotificationCount() == 0)
	end)

	-- 35
	Test("Custom accent preserves semantic colors", function()
		local Other = CreateExtraWindow()

		local Object = Other:Notify({
			Type = "Success",
			Duration = 0,
		})

		Other:SetAccent(
			Color3.fromRGB(255, 120, 60)
		)

		assert(Object:GetColor() == Dark.Success)
	end)

	-- 36
	Test("Dynamic setters work through public API", function()
		local Object = Window:Notify({
			Duration = 0,
		})

		assert(Object:SetTitle("Updated"))
		assert(Object:SetDescription("New description"))
		assert(Object:SetType("Success"))
		assert(Object:SetIcon("star"))
		assert(Object:SetDuration(10))
		assert(Object:ResetTimer())

		assert(Window:GetNotificationCount() == 1)
		assert(Window:GetNotifications()[1] == Object)
	end)

	-- 37
	Test("Dynamic duration expiration unregisters object", function()
		local Object = Create({
			Duration = 0,
		})

		WaitForVisible(Object)

		Object:SetDuration(0.3)

		WaitForDestroyed(Object)

		assert(Window:GetNotificationCount() == 0)
	end)

	-- 38
	Test("Different windows share one registry", function()
		local Other = CreateExtraWindow()
		local A = Create()
		local B = Other:Notify({Duration = 0})
		assert(Window:GetNotificationCount() == 2 and Other:GetNotificationCount() == 2)
		assert(Library:GetNotifications()[1] == A and Other:GetNotifications()[2] == B)
		assert(A.Root.Parent == B.Root.Parent)
	end)

	-- 39
	Test("Clearing one window clears shared registry", function()
		local Other = CreateExtraWindow()
		local A = Create()
		local B = Other:Notify({Duration = 0})
		Window:ClearNotifications()
		assert(A:IsDestroyed() and B:IsDestroyed())
		assert(Other:GetNotificationCount() == 0 and Library:GetNotificationCount() == 0)
	end)

	-- 42
	Test("Minimized window permits timer expiration", function()
		local Object = Create({
			Duration = 0.5,
		})

		WaitForVisible(Object)

		Window:Minimize()

		WaitForDestroyed(Object)

		assert(Window:GetNotificationCount() == 0)

		Window:Restore()
	end)

	-- 46
	Test("Closed window rejects notification creation", function()
		local Other = CreateExtraWindow()

		Other:Close()

		ExpectError(function()
			Other:Notify()
		end)

		assert(Other:GetNotificationCount() == 0)
		assert(#Other:GetNotifications() == 0)

		Other:ClearNotifications()
	end)

	Test("Theme changes propagate through public API", function()
		local Object = Create({Type = "Success", Duration = 0})
		Library:ConfigureNotifications({Theme = "Light"})
		assert(Object:GetColor() == Library:GetTheme("Light").Success)
	end)

	Test("Closing window preserves notifications", function()
		local Other = CreateExtraWindow()
		local Object = Other:Notify({Duration = 0})
		Other:Close()
		assert(not Object:IsDestroyed() and Other:GetNotificationCount() == 1)
		assert(Library:GetNotifications()[1] == Object)
	end)

	Clear()
	Window:Close()
	Library:ClearNotifications()
	Library:ResetNotificationConfiguration()
end

