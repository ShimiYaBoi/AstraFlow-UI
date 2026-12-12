-- AstralFlow UI | NotificationIntegration
return function(Context)
	local RS = game:GetService("ReplicatedStorage")

	local AstralFlow = RS:WaitForChild("AstralFlow")

	local Library = Context.Library
	Library:ClearNotifications()
	Library:SetDefaultTheme("Dark")
	Library:ResetNotificationConfiguration()

	local NotificationManager = require(
		AstralFlow.Core.NotificationManager
	)

	local Animation = require(
		AstralFlow.Utilities.Tween
	)

	local Theme = require(
		AstralFlow.Core.Theme
	)

	local Dark = Theme.Get("Dark")
	local Light = Theme.Get("Light")

	local Window = Library:CreateWindow({
		Title = "Notification Manager Test",
		Subtitle = "Stage 9.2.6",
		Theme = "Dark",
		Size = Vector2.new(680, 440),
		MaxVisibleNotifications = 20,
	})

	local GlobalManager = require(AstralFlow.Core.GlobalNotificationManager)
	-- White-box tests only: observe the actual manager behind the public API.
	-- Restore the method even if the lookup fails.
	local function GetManager()
		local Original = GlobalManager._getManager
		local Captured
		GlobalManager._getManager = function(Self)
			local Result = Original(Self)
			if Result then Captured = Result end
			return Result
		end
		local Ok, Problem = pcall(function()
			Library:GetNotificationCount()
			if not Captured then
				local Sentinel = Library:Notify({Duration = 0})
				Library:GetNotificationCount()
				Sentinel:Destroy()
			end
		end)
		GlobalManager._getManager = Original
		assert(Ok, tostring(Problem))
		assert(Captured)
		return Captured
	end
	local Manager = GetManager()


	local ExtraWindows = {}
	Context:Defer(function()
		Library:ClearNotifications()
		Library:ResetNotificationConfiguration()
		for _, Other in ExtraWindows do Other:Close() end
		Window:Close()
	end)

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
		Library:ClearNotifications()
		Manager = GetManager()

		for _, Other in ExtraWindows do
			Other:Close()
		end

		table.clear(ExtraWindows)

		Window:Restore()
		Library:ConfigureNotifications({Theme = "Dark", Accent = Dark.Accent})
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

	local function CheckDestroyed(Object)
		assert(Object:IsDestroyed())
		assert(Object:GetState() == "Destroyed")
		assert(Object._onDestroyed == nil)
		assert(Object._animationTask == nil)
		assert(Object._timerTask == nil)
		assert(Object._timerDeadline == nil)
		assert(Object._visuals == nil)
		assert(#Object._connections == 0)

		if Object.Root then
			assert(Object.Root.Parent == nil)
		end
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

	-- 05
	Test("Notification root belongs to manager container", function()
		local Object = Create()

		assert(
			Object.Root.Parent
				== Manager.Container
		)
	end)

	-- 06
	Test("Created notification is registered", function()
		local Object = Create()

		assert(Window:GetNotificationCount() == 1)
		assert(Window:GetNotifications()[1] == Object)
		assert(Object._onDestroyed ~= nil)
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

	-- 10
	Test("Layout order increases automatically", function()
		local A = Create()
		local B = Create()
		local C = Create()

		assert(A.Root.LayoutOrder == 1)
		assert(B.Root.LayoutOrder == 2)
		assert(C.Root.LayoutOrder == 3)
	end)

	-- 11
	Test("Removing notification preserves ordering", function()
		local A = Create()
		local B = Create()
		local C = Create()

		B:Destroy()

		local Registry = Window:GetNotifications()

		assert(#Registry == 2)
		assert(Registry[1] == A)
		assert(Registry[2] == C)

		assert(A.Root.LayoutOrder == 1)
		assert(C.Root.LayoutOrder == 3)
	end)

	-- 12
	Test("New notification receives next layout order", function()
		local A = Create()
		local B = Create()

		A:Destroy()

		local C = Create()

		assert(B.Root.LayoutOrder == 2)
		assert(C.Root.LayoutOrder == 3)
	end)

	-- 13
	Test("Layout order resets when registry becomes empty", function()
		local A = Create()
		local B = Create()

		A:Destroy()
		B:Destroy()

		assert(Window:GetNotificationCount() == 0)

		local C = Create()

		assert(C.Root.LayoutOrder == 1)
	end)

	-- 14
	Test("Immediate destruction unregisters synchronously", function()
		local Object = Create()

		Object:Destroy()

		assert(Window:GetNotificationCount() == 0)

		CheckDestroyed(Object)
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

	-- 17
	Test("Completed dismissal unregisters notification", function()
		local Object = Create()

		WaitForVisible(Object)

		Object:Dismiss()

		WaitForDestroyed(Object)

		assert(Window:GetNotificationCount() == 0)

		CheckDestroyed(Object)
	end)

	-- 18
	Test("Automatic expiration unregisters notification", function()
		local Object = Create({
			Duration = 0.3,
		})

		WaitForDestroyed(Object)

		assert(Window:GetNotificationCount() == 0)

		CheckDestroyed(Object)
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

	-- 20
	Test("External root destruction unregisters notification", function()
		local Object = Create()

		Object.Root:Destroy()

		WaitForDestroyed(Object)

		assert(Window:GetNotificationCount() == 0)

		CheckDestroyed(Object)
	end)

	-- 21
	Test("ClearNotifications destroys every notification", function()
		local Objects = {}

		for _ = 1, 10 do
			table.insert(Objects, Create())
		end

		Window:ClearNotifications()

		assert(Window:GetNotificationCount() == 0)

		for _, Object in Objects do
			CheckDestroyed(Object)
		end
	end)

	-- 22
	Test("ClearNotifications works during entrance", function()
		local Object = Create()

		assert(Object:IsEntering())

		Window:ClearNotifications()

		CheckDestroyed(Object)
	end)

	-- 23
	Test("ClearNotifications cancels active timers", function()
		local Object = Create({
			Duration = 10,
		})

		WaitForVisible(Object)

		local Fill = Object._visuals.ProgressFill

		assert(Object:IsTimerRunning())

		Window:ClearNotifications()

		CheckDestroyed(Object)

		assert(not Animation.IsAnimating(Fill))
	end)

	-- 24
	Test("ClearNotifications works during dismissal", function()
		local Object = Create()

		WaitForVisible(Object)

		Object:Dismiss()

		assert(Object:IsDismissing())

		Window:ClearNotifications()

		CheckDestroyed(Object)
	end)

	-- 25
	Test("Clearing an empty registry is safe", function()
		Window:ClearNotifications()
		Window:ClearNotifications()

		assert(Window:GetNotificationCount() == 0)
	end)

	-- 26
	Test("Creation works after clearing registry", function()
		Create()
		Create()

		Window:ClearNotifications()

		local Object = Create()

		assert(Window:GetNotificationCount() == 1)
		assert(Object.Root.LayoutOrder == 1)
	end)

	-- 27
	Test("Invalid configuration does not modify registry", function()
		local Object = Create()

		local Order = Manager._nextLayoutOrder

		ExpectError(function()
			Window:Notify({
				Duration = -1,
			})
		end)

		assert(Window:GetNotificationCount() == 1)
		assert(Window:GetNotifications()[1] == Object)
		assert(Manager._nextLayoutOrder == Order)
	end)

	-- 28
	Test("Invalid configuration type is rejected", function()
		ExpectError(function()
			Window:Notify("Invalid")
		end)

		assert(Window:GetNotificationCount() == 0)
	end)

	-- 29
	Test("New notification inherits window palette", function()
		Library:ConfigureNotifications({Theme = "Light"})

		local Object = Create({
			Type = "Success",
		})

		assert(Object:GetColor() == Light.Success)

		assert(
			Object._visuals.Card.BackgroundColor3
				== Light.Surface
		)
	end)

	-- 30
	Test("Theme changes propagate to existing notifications", function()
		local A = Create({
			Type = "Info",
		})

		local B = Create({
			Type = "Error",
		})

		Library:ConfigureNotifications({Theme = "Light"})

		assert(A:GetColor() == Light.Accent)
		assert(B:GetColor() == Light.Error)

		assert(
			A._visuals.Card.BackgroundColor3
				== Light.Surface
		)

		assert(
			B._visuals.Card.BackgroundColor3
				== Light.Surface
		)
	end)

	-- 31
	Test("Theme propagation preserves active countdown", function()
		local Object = Create({
			Duration = 5,
		})

		WaitForVisible(Object)

		local Deadline = Object._timerDeadline
		local Pending = Object._timerTask

		Library:ConfigureNotifications({Theme = "Light"})

		assert(Object._timerDeadline == Deadline)
		assert(Object._timerTask == Pending)
		assert(Object:IsTimerRunning())
	end)

	-- 32
	Test("Theme propagation works during entrance", function()
		local Object = Create()

		local Version = Object._animationVersion

		Library:ConfigureNotifications({Theme = "Light"})

		assert(Object:IsEntering())
		assert(Object._animationVersion == Version)

		assert(
			Object._visuals.Card.BackgroundColor3
				== Light.Surface
		)

		WaitForVisible(Object)
	end)

	-- 33
	Test("Theme propagation works during dismissal", function()
		local Object = Create()

		WaitForVisible(Object)

		Object:Dismiss()

		Library:ConfigureNotifications({Theme = "Light"})

		assert(Object:IsDismissing())

		assert(
			Object._visuals.Card.BackgroundColor3
				== Light.Surface
		)

		WaitForDestroyed(Object)
	end)

	-- 34
	Test("Custom accent propagates to Info notifications", function()
		local Other = CreateExtraWindow()

		local Object = Other:Notify({
			Type = "Info",
			Duration = 0,
		})

		local Accent = Color3.fromRGB(255, 120, 60)

		Library:ConfigureNotifications({Accent = Accent})

		assert(Object:GetColor() == Accent)

		assert(
			Object._visuals.ProgressFill.BackgroundColor3
				== Accent
		)
	end)

	-- 35
	Test("Custom accent preserves semantic colors", function()
		local Other = CreateExtraWindow()

		local Object = Other:Notify({
			Type = "Success",
			Duration = 0,
		})

		Library:ConfigureNotifications({Accent = Color3.fromRGB(255, 120, 60)})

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

	-- 40
	Test("Window themes do not recolor shared notifications", function()
		local Other = CreateExtraWindow()
		local A = Create()
		local B = Other:Notify({Duration = 0})
		Window:SetTheme("Light")
		assert(A:GetColor() == Dark.Accent and B:GetColor() == Dark.Accent)
		assert(B._visuals.Card.BackgroundColor3 == Dark.Surface)
	end)

	-- 41
	Test("Minimized window retains notifications", function()
		local Object = Create({
			Duration = 0,
		})

		WaitForVisible(Object)

		Window:Minimize()

		assert(Window:GetNotificationCount() == 1)
		assert(not Object:IsDestroyed())

		assert(
			Manager.Container.Parent
				~= Window.Gui
		)

		Window:Restore()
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

	-- 43
	Test("Closing window preserves entering notifications", function()
		local Other = CreateExtraWindow()
		local Object = Other:Notify({Duration = 10})
		assert(Object:IsEntering())
		Other:Close()
		assert(not Object:IsDestroyed())
		assert(Other:GetNotificationCount() == 1)
	end)

	-- 44
	Test("Closing window preserves active notification timers", function()
		local Other = CreateExtraWindow()
		local Object = Other:Notify({Duration = 10})
		WaitForVisible(Object)
		local Deadline = Object._timerDeadline
		Other:Close()
		assert(not Object:IsDestroyed())
		assert(Other:GetNotificationCount() == 1)
		assert(Object:IsTimerRunning() and Object._timerDeadline == Deadline)
	end)

	-- 45
	Test("Closing window preserves dismissing notifications", function()
		local Other = CreateExtraWindow()
		local Object = Other:Notify({Duration = 10})
		WaitForVisible(Object)
		Object:Dismiss()
		Other:Close()
		assert(not Object:IsDestroyed())
		assert(Other:GetNotificationCount() == 1)
		assert(Object:IsDismissing())
		WaitForDestroyed(Object)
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

	-- 47
	Test("Destroyed manager rejects creation", function()
		local Other = CreateExtraWindow()

		local OtherManager = GetManager()

		OtherManager:Destroy()

		assert(OtherManager:IsDestroyed())

		ExpectError(function()
			OtherManager:Notify()
		end)

		assert(OtherManager:GetNotificationCount() == 0)
	end)

	-- 48
	Test("External container destruction cleans registry", function()
		local Other = CreateExtraWindow()

		local OtherManager = GetManager()

		local A = Other:Notify({
			Duration = 10,
		})

		local B = Other:Notify({
			Duration = 0,
		})

		WaitForVisible(A)
		WaitForVisible(B)

		OtherManager.Container:Destroy()

		WaitUntil(function()
			return OtherManager:IsDestroyed()
				and A:IsDestroyed()
				and B:IsDestroyed()
		end)

		assert(Other:GetNotificationCount() == 0)

		CheckDestroyed(A)
		CheckDestroyed(B)
	end)

	-- 49
	Test("Rapid creation and destruction leave no registry entries", function()
		for _ = 1, 50 do
			local Object = Create()

			Object:Destroy()
		end

		assert(Window:GetNotificationCount() == 0)
		assert(Manager._nextLayoutOrder == 0)
	end)

	-- 50
	Test("Simultaneous expirations clean all notifications", function()
		local Objects = {}

		for _ = 1, 20 do
			table.insert(
				Objects,
				Create({
					Duration = 0.3,
				})
			)
		end

		assert(Window:GetNotificationCount() == 20)

		WaitUntil(function()
			return Window:GetNotificationCount() == 0
		end, 5)

		for _, Object in Objects do
			CheckDestroyed(Object)
		end

		assert(Manager._nextLayoutOrder == 0)
	end)

	Clear()
	Window:Close()
	Library:ClearNotifications()
	Library:ResetNotificationConfiguration()
end

