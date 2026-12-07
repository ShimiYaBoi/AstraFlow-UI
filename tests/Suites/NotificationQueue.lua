-- AstralFlow UI | Permanent regression suite
return function(Context)
	local Library = Context.Library

	local Window = Library:CreateWindow({
		Title = "Notification Queue Test",
		Subtitle = "Stage 9.3.3",
		Theme = "Dark",
		Size = Vector2.new(680, 440),
	})

	local Manager = Window._notificationManager

	local ExtraWindows = {}


	local function Create(Config)
		local Settings = table.clone(Config or {})

		if Settings.Duration == nil then
			Settings.Duration = 0
		end

		return Window:Notify(Settings)
	end

	local function Fill(Count)
		local Objects = {}

		for Index = 1, Count do
			Objects[Index] = Create({
				Title = "Notification " .. Index,
			})
		end

		return Objects
	end

	local function CreateExtraWindow()
		local Other = Library:CreateWindow({
			Title = "Extra Queue Window",
			Theme = "Dark",
		})

		table.insert(ExtraWindows, Other)

		return Other
	end

	local function CheckCounts(Target, Visible, Queued)
		assert(
			#Target._visibleNotifications == Visible,
			"Unexpected visible count"
		)

		assert(
			#Target._queuedNotifications == Queued,
			"Unexpected queued count"
		)

		assert(
			Target:GetNotificationCount() == Visible + Queued,
			"Unexpected total count"
		)
	end

	local function CheckInvariant(Target)
		local Seen = {}

		for _, Object in Target._visibleNotifications do
			assert(not Seen[Object], "Duplicate object")
			assert(not Object:IsQueued())
			assert(not Object:IsDestroyed())
			assert(Object.Root ~= nil)

			Seen[Object] = true
		end

		for _, Object in Target._queuedNotifications do
			assert(not Seen[Object], "Duplicate object")
			assert(Object:IsQueued())
			assert(not Object:IsDestroyed())
			assert(Object.Root == nil)
			assert(not Object:IsTimerRunning())

			Seen[Object] = true
		end

		local Registry = Target:GetNotifications()
		local RegistrySeen = {}

		assert(
			#Registry ==
				#Target._visibleNotifications
				+ #Target._queuedNotifications
		)

		for _, Object in Registry do
			assert(Seen[Object], "Untracked registry object")
			assert(not RegistrySeen[Object], "Duplicate registry object")

			RegistrySeen[Object] = true
		end
	end

	local function CheckDestroyed(Object)
		assert(Object:IsDestroyed())
		assert(Object:GetState() == "Destroyed")

		assert(Object._visuals == nil)
		assert(Object._animationTask == nil)
		assert(Object._timerTask == nil)
		assert(Object._timerDeadline == nil)
		assert(Object._onDestroyed == nil)

		assert(#Object._connections == 0)

		if Object.Root then
			assert(Object.Root.Parent == nil)
		end
	end

	local function WaitUntil(Callback, Timeout)
		local Deadline = os.clock() + (Timeout or 3)

		repeat
			if Callback() then
				return
			end

			task.wait()
		until os.clock() >= Deadline

		error("Condition timed out")
	end

	local function WaitForVisible(Object)
		WaitUntil(function()
			return Object:GetState() == "Visible"
		end)
	end

	local function ExpectError(Callback)
		local Success = pcall(Callback)

		assert(not Success, "Expected an error")
	end

	local function Clear()
		Window:ClearNotifications()

		for _, Other in ExtraWindows do
			Other:Close()
		end

		table.clear(ExtraWindows)

		Window:Restore()
		Window:SetTheme("Dark")
		Window:ResetAccent()

		task.wait()
	end

	local function Test(Name, Callback)
		Context:Test(Name, function()
			local Success, Error = xpcall(Callback, debug.traceback)
			local Cleaned, CleanupError = xpcall(Clear, debug.traceback)
			if not Success then
				if not Cleaned then
					Error = tostring(Error) .. "\nCleanup failed: " .. tostring(CleanupError)
				end
				error(Error, 0)
			end
			if not Cleaned then
				error(CleanupError, 0)
			end
		end)
	end

	Context:Defer(function()
		Clear()
		Window:Close()
	end)


	-- GROUP A: CAPACITY AND REGISTRATION

	Test("Default capacity is five", function()
		assert(Manager._maxVisibleNotifications == 5)

		CheckCounts(Manager, 0, 0)
	end)

	Test("First notification activates immediately", function()
		local Object = Create()

		assert(Object:IsEntering())
		assert(Object.Root.Parent == Manager.Container)

		CheckCounts(Manager, 1, 0)
	end)

	Test("Five notifications occupy five slots", function()
		Fill(5)

		CheckCounts(Manager, 5, 0)
		CheckInvariant(Manager)
	end)

	Test("Sixth notification remains queued", function()
		local Objects = Fill(6)

		assert(Objects[6]:IsQueued())
		assert(Objects[6].Root == nil)

		CheckCounts(Manager, 5, 1)
	end)

	Test("Large burst respects capacity", function()
		Fill(50)

		CheckCounts(Manager, 5, 45)
		CheckInvariant(Manager)
	end)

	Test("Registry preserves creation order", function()
		local Objects = Fill(10)
		local Registry = Window:GetNotifications()

		for Index, Object in Objects do
			assert(Registry[Index] == Object)
		end
	end)

	Test("Queue preserves FIFO ordering", function()
		local Objects = Fill(10)

		for Index = 1, 5 do
			assert(
				Manager._queuedNotifications[Index]
					== Objects[Index + 5]
			)
		end
	end)

	Test("Queued objects allocate no additional visuals", function()
		Fill(5)

		local Before = #Manager.Container:GetDescendants()

		Fill(20)

		assert(
			#Manager.Container:GetDescendants() == Before
		)

		CheckCounts(Manager, 5, 20)
	end)

	Test("Invalid configuration preserves registry", function()
		Fill(7)

		local Order = Manager._nextLayoutOrder

		ExpectError(function()
			Create({
				Duration = -1,
			})
		end)

		CheckCounts(Manager, 5, 2)

		assert(Manager._nextLayoutOrder == Order)
	end)

	Test("Registry snapshot remains isolated", function()
		Fill(8)

		local Snapshot = Window:GetNotifications()

		table.clear(Snapshot)

		CheckCounts(Manager, 5, 3)
	end)

	-- GROUP B: AUTOMATIC PROMOTION

	Test("Destroying active object promotes oldest queued", function()
		local Objects = Fill(8)

		Objects[1]:Destroy()

		assert(Objects[6]:IsEntering())
		assert(Objects[7]:IsQueued())

		CheckCounts(Manager, 5, 2)
		CheckInvariant(Manager)
	end)

	Test("Promotion preserves object identity", function()
		local Objects = Fill(6)
		local Queued = Objects[6]

		Objects[1]:Destroy()

		assert(Manager._visibleNotifications[5] == Queued)
		assert(Queued.Root ~= nil)
	end)

	Test("Multiple releases preserve FIFO order", function()
		local Objects = Fill(10)

		Objects[2]:Destroy()
		Objects[4]:Destroy()

		assert(Objects[6]:IsEntering())
		assert(Objects[7]:IsEntering())
		assert(Objects[8]:IsQueued())

		CheckCounts(Manager, 5, 3)
		CheckInvariant(Manager)
	end)

	Test("Dismissal retains occupied slot", function()
		local Objects = Fill(6)

		assert(Objects[1]:Dismiss())
		assert(Objects[1]:IsDismissing())
		assert(Objects[6]:IsQueued())

		CheckCounts(Manager, 5, 1)
	end)

	Test("Completed dismissal promotes queued object", function()
		local Objects = Fill(6)

		Objects[1]:Dismiss()

		WaitUntil(function()
			return Objects[1]:IsDestroyed()
				and not Objects[6]:IsQueued()
		end)

		CheckCounts(Manager, 5, 0)
	end)

	Test("Automatic expiration promotes queued object", function()
		local First = Create({
			Duration = 0.15,
		})

		local Objects = Fill(5)
		local Queued = Objects[5]

		assert(Queued:IsQueued())

		WaitUntil(function()
			return First:IsDestroyed()
				and not Queued:IsQueued()
		end)

		CheckCounts(Manager, 5, 0)
	end)

	Test("External root destruction promotes next object", function()
		local Objects = Fill(6)

		Objects[1].Root:Destroy()

		WaitUntil(function()
			return Objects[1]:IsDestroyed()
				and not Objects[6]:IsQueued()
		end)

		CheckCounts(Manager, 5, 0)
	end)

	Test("Persistent notifications occupy slots", function()
		local Objects = Fill(6)

		task.wait(0.5)

		assert(Objects[6]:IsQueued())

		CheckCounts(Manager, 5, 1)
	end)

	Test("Promotion uses increasing layout order", function()
		local Objects = Fill(8)

		Objects[2]:Destroy()

		assert(Objects[6].Root.LayoutOrder == 6)

		Objects[4]:Destroy()

		assert(Objects[7].Root.LayoutOrder == 7)

		CheckInvariant(Manager)
	end)

	Test("Layout order resets when registry is empty", function()
		local Objects = Fill(6)

		for _, Object in Objects do
			Object:Destroy()
		end

		CheckCounts(Manager, 0, 0)

		assert(Manager._nextLayoutOrder == 0)

		local New = Create()

		assert(New.Root.LayoutOrder == 1)
	end)

	-- GROUP C: QUEUED OBJECT OPERATIONS

	Test("Queued destruction removes waiting object", function()
		local Objects = Fill(8)

		Objects[7]:Destroy()

		CheckDestroyed(Objects[7])
		CheckCounts(Manager, 5, 2)

		assert(Manager._queuedNotifications[1] == Objects[6])
		assert(Manager._queuedNotifications[2] == Objects[8])
	end)

	Test("Queued dismissal removes object immediately", function()
		local Objects = Fill(6)

		assert(Objects[6]:Dismiss())

		CheckDestroyed(Objects[6])
		CheckCounts(Manager, 5, 0)
	end)

	Test("Cancelled queued object is never promoted", function()
		local Objects = Fill(7)

		Objects[6]:Destroy()
		Objects[1]:Destroy()

		assert(Objects[6].Root == nil)
		assert(Objects[7]:IsEntering())

		CheckCounts(Manager, 5, 0)
	end)

	Test("Queued configuration updates survive promotion", function()
		local Objects = Fill(6)
		local Queued = Objects[6]

		assert(Queued:SetTitle("Updated"))
		assert(Queued:SetDescription("New description"))
		assert(Queued:SetType("Success"))
		assert(Queued:SetDuration(10))
		assert(Queued:SetIcon("star"))

		Objects[1]:Destroy()

		assert(Queued._visuals.Title.Text == "Updated")

		assert(
			Queued._visuals.Description.Text
				== "New description"
		)

		assert(Queued:GetType() == "Success")
		assert(Queued:GetDuration() == 10)
		assert(Queued:GetIcon() == "star")
	end)

	Test("Queued timer remains inactive while waiting", function()
		Fill(5)

		local Queued = Create({
			Duration = 0.1,
		})

		task.wait(0.4)

		assert(Queued:IsQueued())
		assert(not Queued:IsTimerRunning())
		assert(Queued:GetRemainingTime() == 0.1)
	end)

	Test("Promoted timer starts after entrance", function()
		local Objects = Fill(5)

		local Queued = Create({
			Duration = 5,
		})

		Objects[1]:Destroy()

		assert(Queued:IsEntering())
		assert(not Queued:IsTimerRunning())
		assert(Queued:GetRemainingTime() == 5)

		WaitForVisible(Queued)

		assert(Queued:IsTimerRunning())
	end)

	Test("Queued objects inherit updated theme", function()
		local Objects = Fill(6)

		Window:SetTheme("Light")
		local Light = {
			Accent = Color3.fromRGB(151, 105, 255),
			Surface = Color3.fromRGB(237, 234, 245),
		}

		assert(Objects[6]:GetColor() == Light.Accent)

		Objects[1]:Destroy()

		assert(
			Objects[6]._visuals.Card.BackgroundColor3
				== Light.Surface
		)
	end)

	Test("Queued objects inherit updated accent", function()
		local Objects = Fill(6)
		local Accent = Color3.fromRGB(255, 120, 60)

		Window:SetAccent(Accent)

		assert(Objects[6]:GetColor() == Accent)

		Objects[1]:Destroy()

		assert(
			Objects[6]._visuals.ProgressFill.BackgroundColor3
				== Accent
		)
	end)

	-- GROUP D: CLEANUP AND ISOLATION

	Test("Clear destroys visible and queued objects", function()
		local Objects = Fill(20)

		Window:ClearNotifications()

		for _, Object in Objects do
			CheckDestroyed(Object)
		end

		CheckCounts(Manager, 0, 0)
	end)

	Test("Clear does not activate queued objects", function()
		local Objects = Fill(10)

		Window:ClearNotifications()

		for Index = 6, 10 do
			assert(Objects[Index].Root == nil)
			CheckDestroyed(Objects[Index])
		end
	end)

	Test("Repeated clear is safe", function()
		Fill(10)

		Window:ClearNotifications()
		Window:ClearNotifications()

		CheckCounts(Manager, 0, 0)

		assert(not Manager._isClearing)
		assert(not Manager._isPromoting)
	end)

	Test("Creation works after clearing queue", function()
		Fill(20)

		Window:ClearNotifications()

		local Objects = Fill(6)

		assert(Objects[1].Root.LayoutOrder == 1)
		assert(Objects[6]:IsQueued())

		CheckCounts(Manager, 5, 1)
	end)

	Test("Windows own independent queues", function()
		Fill(8)

		local Other = CreateExtraWindow()

		for Index = 1, 7 do
			Other:Notify({
				Title = tostring(Index),
				Duration = 0,
			})
		end

		CheckCounts(Manager, 5, 3)
		CheckCounts(Other._notificationManager, 5, 2)
	end)

	Test("Clearing one window preserves another queue", function()
		Fill(8)

		local Other = CreateExtraWindow()

		for _ = 1, 6 do
			Other:Notify({
				Duration = 0,
			})
		end

		Window:ClearNotifications()

		CheckCounts(Manager, 0, 0)
		CheckCounts(Other._notificationManager, 5, 1)
	end)

	Test("Window closure destroys queued objects without activation", function()
		local Other = CreateExtraWindow()
		local OtherManager = Other._notificationManager
		local Objects = {}

		for Index = 1, 10 do
			Objects[Index] = Other:Notify({
				Duration = 0,
			})
		end

		Other:Close()

		for Index, Object in Objects do
			CheckDestroyed(Object)

			if Index > 5 then
				assert(Object.Root == nil)
			end
		end

		CheckCounts(OtherManager, 0, 0)

		assert(OtherManager:IsDestroyed())
	end)

	Test("External container destruction clears queue", function()
		local Other = CreateExtraWindow()
		local OtherManager = Other._notificationManager
		local Objects = {}

		for Index = 1, 8 do
			Objects[Index] = Other:Notify({
				Duration = 0,
			})
		end

		OtherManager.Container:Destroy()

		WaitUntil(function()
			return OtherManager:IsDestroyed()
				and OtherManager:GetNotificationCount() == 0
		end)

		for Index, Object in Objects do
			CheckDestroyed(Object)

			if Index > 5 then
				assert(Object.Root == nil)
			end
		end

		CheckCounts(OtherManager, 0, 0)
	end)

	Test("Minimized window continues queue promotion", function()
		local Objects = Fill(6)

		Window:Minimize()

		Objects[1]:Destroy()

		assert(not Objects[6]:IsQueued())

		CheckCounts(Manager, 5, 0)
	end)

	-- GROUP E: STRESS AND REGRESSION

	Test("Rapid queue creation and destruction", function()
		local Objects = Fill(100)

		CheckCounts(Manager, 5, 95)
		CheckInvariant(Manager)

		for Index = #Objects, 1, -1 do
			Objects[Index]:Destroy()
		end

		CheckCounts(Manager, 0, 0)

		assert(Manager._nextLayoutOrder == 0)
		assert(not Manager._isPromoting)
	end)

	Test("Multiple expiration waves empty the queue", function()
		local Objects = {}

		for Index = 1, 20 do
			Objects[Index] = Create({
				Duration = 0.1,
			})
		end

		CheckCounts(Manager, 5, 15)

		WaitUntil(function()
			return Manager:GetNotificationCount() == 0
		end, 8)

		for _, Object in Objects do
			CheckDestroyed(Object)
		end

		CheckCounts(Manager, 0, 0)
	end)

	Test("Mixed operations preserve registry invariants", function()
		local Objects = Fill(20)

		CheckInvariant(Manager)

		Objects[8]:Destroy()
		CheckInvariant(Manager)

		Objects[1]:Destroy()
		CheckInvariant(Manager)

		Objects[3]:Dismiss()
		CheckInvariant(Manager)

		Fill(5)
		CheckInvariant(Manager)

		WaitUntil(function()
			return Objects[3]:IsDestroyed()
		end)

		CheckInvariant(Manager)

		Window:ClearNotifications()

		CheckCounts(Manager, 0, 0)
		CheckInvariant(Manager)
	end)
end
