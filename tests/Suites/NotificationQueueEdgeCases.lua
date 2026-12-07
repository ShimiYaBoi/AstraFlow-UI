-- AstralFlow UI | Permanent regression suite
return function(Context)
	local RS = game:GetService("ReplicatedStorage")

	local AstralFlow = RS:WaitForChild("AstralFlow")
	local Library = Context.Library

	local Notification = require(
		AstralFlow.Overlays.Notification
	)

	local Animation = require(
		AstralFlow.Utilities.Tween
	)

	local Theme = require(
		AstralFlow.Core.Theme
	)

	local Light = Theme.Get("Light")

	local Windows = {}
	local Restorations = {}


	local function CreateWindow(Capacity)
		local Window = Library:CreateWindow({
			Title = "Notification Edge Case Test",
			Subtitle = "Stage 9.3.5",
			Theme = "Dark",
			MaxVisibleNotifications = Capacity or 5,
		})

		table.insert(Windows, Window)

		return Window
	end

	local function Create(Window, Duration)
		return Window:Notify({
			Duration = Duration or 0,
		})
	end

	local function Fill(Window, Count, Duration)
		local Objects = {}

		for Index = 1, Count do
			Objects[Index] = Window:Notify({
				Title = "Notification " .. Index,
				Duration = Duration or 0,
			})
		end

		return Objects
	end

	local function Override(Target, Key, Value)
		local Original = rawget(Target, Key)

		table.insert(Restorations, function()
			Target[Key] = Original
		end)

		Target[Key] = Value
	end

	local function Clear()
		for Index = #Restorations, 1, -1 do
			Restorations[Index]()
		end

		table.clear(Restorations)

		for _, Window in Windows do
			Window:Close()
		end

		table.clear(Windows)

		task.wait()
	end

	local function WaitUntil(Condition, Timeout)
		local Deadline = os.clock() + (Timeout or 3)

		repeat
			if Condition() then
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

	local function CheckCounts(Window, Visible, Queued)
		assert(
			Window:GetVisibleNotificationCount() == Visible,
			"Unexpected visible count"
		)

		assert(
			Window:GetQueuedNotificationCount() == Queued,
			"Unexpected queued count"
		)

		assert(
			Window:GetNotificationCount() == Visible + Queued,
			"Unexpected total count"
		)
	end

	local function CheckInvariant(Window)
		local Visible = Window:GetVisibleNotifications()
		local Queued = Window:GetQueuedNotifications()
		local Registry = Window:GetNotifications()

		local Seen = {}

		for _, Object in Visible do
			assert(not Seen[Object])
			assert(not Object:IsDestroyed())
			assert(not Object:IsQueued())
			assert(Object.Root ~= nil)

			Seen[Object] = true
		end

		for _, Object in Queued do
			assert(not Seen[Object])
			assert(Object:IsQueued())
			assert(not Object:IsDestroyed())
			assert(Object.Root == nil)
			assert(not Object:IsTimerRunning())

			Seen[Object] = true
		end

		assert(#Registry == #Visible + #Queued)

		local RegistrySeen = {}

		for _, Object in Registry do
			assert(Seen[Object])
			assert(not RegistrySeen[Object])

			RegistrySeen[Object] = true
		end

		local Manager = Window._notificationManager

		assert(not Manager._isPromoting)
		assert(not Manager._isClearing)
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
	end)


	-- GROUP A: ACTIVATION FAILURE RECOVERY

	Test("Activation error does not block queue", function()
		local Window = CreateWindow(1)
		local Objects = Fill(Window, 3)

		Override(Objects[2], "_activate", function()
			error("Intentional activation failure")
		end)

		Objects[1]:Destroy()

		CheckDestroyed(Objects[2])

		assert(not Objects[3]:IsQueued())

		CheckCounts(Window, 1, 0)
		CheckInvariant(Window)
	end)

	Test("False activation result releases slot", function()
		local Window = CreateWindow(1)
		local Objects = Fill(Window, 3)

		Override(Objects[2], "_activate", function()
			return false
		end)

		Objects[1]:Destroy()

		CheckDestroyed(Objects[2])

		assert(not Objects[3]:IsQueued())

		CheckCounts(Window, 1, 0)
	end)

	Test("Consecutive activation failures recover", function()
		local Window = CreateWindow(1)
		local Objects = Fill(Window, 5)

		for Index = 2, 4 do
			Override(Objects[Index], "_activate", function()
				error("Intentional consecutive failure")
			end)
		end

		Objects[1]:Destroy()

		for Index = 2, 4 do
			CheckDestroyed(Objects[Index])
		end

		assert(not Objects[5]:IsQueued())

		CheckCounts(Window, 1, 0)
		CheckInvariant(Window)
	end)

	Test("Failed activation leaves no occupied slot", function()
		local Window = CreateWindow(1)
		local Objects = Fill(Window, 2)

		Override(Objects[2], "_activate", function()
			return false
		end)

		Objects[1]:Destroy()

		CheckDestroyed(Objects[2])
		CheckCounts(Window, 0, 0)

		local Manager = Window._notificationManager

		assert(Manager._nextLayoutOrder == 0)
		assert(not Manager._isPromoting)
	end)

	Test("Partial construction is cleaned up", function()
		local Window = CreateWindow(1)
		local Objects = Fill(Window, 3)

		local PartialRoot

		Override(Objects[2], "_buildVisuals", function(Self, Parent)
			PartialRoot = Instance.new("Frame")

			Self.Root = PartialRoot

			PartialRoot.Parent = Parent

			error("Intentional partial construction failure")
		end)

		Objects[1]:Destroy()

		assert(PartialRoot ~= nil)
		assert(PartialRoot.Parent == nil)

		CheckDestroyed(Objects[2])

		assert(not Objects[3]:IsQueued())

		CheckCounts(Window, 1, 0)
	end)

	Test("Failed immediate activation allows later creation", function()
		local Window = CreateWindow(1)

		local Original = Notification._activate

		Override(Notification, "_activate", function()
			error("Intentional immediate activation failure")
		end)

		local FailedObject = Create(Window)

		CheckDestroyed(FailedObject)
		CheckCounts(Window, 0, 0)

		Notification._activate = Original

		local New = Create(Window)

		assert(New:IsEntering())
		assert(New.Root.LayoutOrder == 1)

		CheckCounts(Window, 1, 0)
	end)

	-- GROUP B: REENTRANT OPERATIONS

	Test("Object destroys itself during activation", function()
		local Window = CreateWindow(1)
		local Objects = Fill(Window, 3)

		Override(Objects[2], "_activate", function(Self)
			Self:Destroy()

			return false
		end)

		Objects[1]:Destroy()

		CheckDestroyed(Objects[2])

		assert(not Objects[3]:IsQueued())

		CheckCounts(Window, 1, 0)
		CheckInvariant(Window)
	end)

	Test("Nested Notify preserves FIFO order", function()
		local Window = CreateWindow(1)
		local Objects = Fill(Window, 3)

		local Original = Objects[2]._activate
		local Nested

		Override(Objects[2], "_activate", function(Self, Parent)
			Nested = Create(Window)

			return Original(Self, Parent)
		end)

		Objects[1]:Destroy()

		assert(Nested ~= nil)
		assert(Nested:IsQueued())

		local Queued = Window:GetQueuedNotifications()

		assert(Queued[1] == Objects[3])
		assert(Queued[2] == Nested)

		CheckCounts(Window, 1, 2)
		CheckInvariant(Window)
	end)

	Test("Nested promotion does not duplicate objects", function()
		local Window = CreateWindow(1)
		local Objects = Fill(Window, 4)

		local Manager = Window._notificationManager
		local Original = Objects[2]._activate

		Override(Objects[2], "_activate", function(Self, Parent)
			Manager:_promoteQueued()
			Manager:_promoteQueued()

			return Original(Self, Parent)
		end)

		Objects[1]:Destroy()

		CheckCounts(Window, 1, 2)
		CheckInvariant(Window)
	end)

	Test("Capacity increases during promotion", function()
		local Window = CreateWindow(1)
		local Objects = Fill(Window, 5)

		local Original = Objects[2]._activate

		Override(Objects[2], "_activate", function(Self, Parent)
			Window:SetMaxVisibleNotifications(3)

			return Original(Self, Parent)
		end)

		Objects[1]:Destroy()

		CheckCounts(Window, 3, 1)

		assert(Window:GetVisibleNotifications()[1] == Objects[2])
		assert(Window:GetVisibleNotifications()[2] == Objects[3])
		assert(Window:GetVisibleNotifications()[3] == Objects[4])

		CheckInvariant(Window)
	end)

	Test("Clear during activation suppresses promotion", function()
		local Window = CreateWindow(1)
		local Objects = Fill(Window, 5)

		Override(Objects[2], "_activate", function()
			Window:ClearNotifications()

			return false
		end)

		Objects[1]:Destroy()

		for _, Object in Objects do
			CheckDestroyed(Object)
		end

		for Index = 2, 5 do
			assert(Objects[Index].Root == nil)
		end

		CheckCounts(Window, 0, 0)
		CheckInvariant(Window)
	end)

	Test("Window closure during activation stops promotion", function()
		local Window = CreateWindow(1)
		local Objects = Fill(Window, 5)

		Override(Objects[2], "_activate", function()
			Window:Close()

			return false
		end)

		Objects[1]:Destroy()

		assert(Window.IsClosed)

		for _, Object in Objects do
			CheckDestroyed(Object)
		end

		CheckCounts(Window, 0, 0)
		CheckInvariant(Window)
	end)

	-- GROUP C: ANIMATION AND CAPACITY INTERACTION

	Test("Capacity reduction preserves entering objects", function()
		local Window = CreateWindow(5)
		local Objects = Fill(Window, 8)

		Window:SetMaxVisibleNotifications(1)

		for Index = 1, 5 do
			assert(Objects[Index]:IsEntering())
		end

		CheckCounts(Window, 5, 3)
	end)

	Test("Capacity reduction preserves dismissing objects", function()
		local Window = CreateWindow(3)
		local Objects = Fill(Window, 6)

		Objects[1]:Dismiss()

		Window:SetMaxVisibleNotifications(1)

		assert(Objects[1]:IsDismissing())

		CheckCounts(Window, 3, 3)

		WaitUntil(function()
			return Objects[1]:IsDestroyed()
		end)

		CheckCounts(Window, 2, 3)
	end)

	Test("Increasing capacity during dismissal", function()
		local Window = CreateWindow(2)
		local Objects = Fill(Window, 5)

		Objects[1]:Dismiss()

		Window:SetMaxVisibleNotifications(3)

		CheckCounts(Window, 3, 2)

		assert(Objects[1]:IsDismissing())
		assert(not Objects[3]:IsQueued())

		WaitUntil(function()
			return Objects[1]:IsDestroyed()
		end)

		CheckCounts(Window, 3, 1)

		assert(not Objects[4]:IsQueued())
	end)

	Test("Capacity changes preserve active timer deadline", function()
		local Window = CreateWindow(2)
		local Object = Create(Window, 20)

		Fill(Window, 5)

		WaitForVisible(Object)

		local Deadline = Object._timerDeadline
		local Timer = Object._timerTask

		Window:SetMaxVisibleNotifications(1)
		Window:SetMaxVisibleNotifications(4)

		assert(Object._timerDeadline == Deadline)
		assert(Object._timerTask == Timer)
		assert(Object:IsTimerRunning())
	end)

	Test("Queued duration starts fresh after capacity increase", function()
		local Window = CreateWindow(1)

		Create(Window)

		local Queued = Create(Window, 5)

		task.wait(0.5)

		assert(Queued:GetRemainingTime() == 5)

		Window:SetMaxVisibleNotifications(2)

		assert(Queued:IsEntering())
		assert(Queued:GetRemainingTime() == 5)

		WaitForVisible(Queued)

		assert(Queued:IsTimerRunning())
	end)

	Test("Theme change during promotion uses latest palette", function()
		local Window = CreateWindow(1)
		local Objects = Fill(Window, 3)

		local Original = Objects[2]._activate

		Override(Objects[2], "_activate", function(Self, Parent)
			Window:SetTheme("Light")

			return Original(Self, Parent)
		end)

		Objects[1]:Destroy()

		assert(
			Objects[2]._visuals.Card.BackgroundColor3
				== Light.Surface
		)

		assert(Objects[3]:GetColor() == Light.Accent)
	end)

	Test("Simultaneous expiration after capacity reduction", function()
		local Window = CreateWindow(5)
		local Objects = Fill(Window, 10, 0.1)

		Window:SetMaxVisibleNotifications(2)

		CheckCounts(Window, 5, 5)

		WaitUntil(function()
			return Window:GetNotificationCount() == 0
		end, 8)

		for _, Object in Objects do
			CheckDestroyed(Object)
		end

		CheckCounts(Window, 0, 0)
	end)

	Test("Capacity increase accelerates queued expiration", function()
		local Window = CreateWindow(1)
		local Objects = Fill(Window, 10, 0.2)

		Window:SetMaxVisibleNotifications(10)

		CheckCounts(Window, 10, 0)

		WaitUntil(function()
			return Window:GetNotificationCount() == 0
		end, 5)

		for _, Object in Objects do
			CheckDestroyed(Object)
		end
	end)

	-- GROUP D: LIFECYCLE AND RESOURCE CLEANUP

	Test("External ScreenGui destruction clears queue", function()
		local Window = CreateWindow(2)
		local Objects = Fill(Window, 10)

		Window.Gui:Destroy()

		WaitUntil(function()
			return Window.IsClosed
				and Window:GetNotificationCount() == 0
		end)

		for _, Object in Objects do
			CheckDestroyed(Object)
		end

		for Index = 3, 10 do
			assert(Objects[Index].Root == nil)
		end

		CheckCounts(Window, 0, 0)
	end)

	Test("Library DestroyAll clears independent queues", function()
		local First = CreateWindow(2)
		local Second = CreateWindow(3)

		local A = Fill(First, 10)
		local B = Fill(Second, 10)

		Library:DestroyAll()

		assert(Library:GetWindowCount() == 0)

		for _, Objects in { A, B } do
			for _, Object in Objects do
				CheckDestroyed(Object)
			end
		end

		CheckCounts(First, 0, 0)
		CheckCounts(Second, 0, 0)
	end)

	Test("Clear cancels notification animations", function()
		local Window = CreateWindow(2)
		local Objects = Fill(Window, 5, 20)

		WaitForVisible(Objects[1])
		WaitForVisible(Objects[2])

		local Card = Objects[1]._visuals.Card
		local FillBar = Objects[2]._visuals.ProgressFill

		Objects[1]:Dismiss()

		Window:ClearNotifications()

		assert(not Animation.IsAnimating(Card))
		assert(not Animation.IsAnimating(FillBar))

		for _, Object in Objects do
			CheckDestroyed(Object)
		end
	end)

	Test("Destroyed manager retains no queue references", function()
		local Window = CreateWindow(2)
		local Manager = Window._notificationManager

		Fill(Window, 20)

		Manager:Destroy()

		assert(Manager:IsDestroyed())
		assert(#Manager._connections == 0)

		CheckCounts(Window, 0, 0)

		assert(Manager._nextLayoutOrder == 0)
		assert(not Manager._isClearing)
		assert(not Manager._isPromoting)
	end)

	Test("Destroyed manager ignores capacity changes", function()
		local Window = CreateWindow(3)

		Fill(Window, 10)

		Window._notificationManager:Destroy()

		Window:SetMaxVisibleNotifications(10)

		assert(Window:GetMaxVisibleNotifications() == 3)

		CheckCounts(Window, 0, 0)
	end)

	Test("No delayed promotion after clearing queue", function()
		local Window = CreateWindow(2)
		local Objects = Fill(Window, 10, 0.1)

		Objects[1]:Dismiss()

		Window:ClearNotifications()

		task.wait(0.8)

		CheckCounts(Window, 0, 0)

		for _, Object in Objects do
			CheckDestroyed(Object)
		end

		for Index = 3, 10 do
			assert(Objects[Index].Root == nil)
		end
	end)

	-- GROUP E: STRESS AND COMBINED OPERATIONS

	Test("Large queue survives repeated capacity changes", function()
		local Window = CreateWindow(3)

		Fill(Window, 200)

		for _, Capacity in { 10, 1, 20, 5, 15, 2, 25 } do
			Window:SetMaxVisibleNotifications(Capacity)

			CheckInvariant(Window)
		end

		CheckCounts(Window, 25, 175)

		Window:ClearNotifications()

		CheckCounts(Window, 0, 0)
	end)

	Test("Repeated creation and clearing leaves no visuals", function()
		local Window = CreateWindow(5)
		local Manager = Window._notificationManager

		local Baseline = #Manager.Container:GetDescendants()

		for _ = 1, 10 do
			Fill(Window, 20)

			Window:ClearNotifications()

			CheckCounts(Window, 0, 0)

			assert(
				#Manager.Container:GetDescendants() == Baseline
			)
		end
	end)

	Test("Multiple windows preserve independent queue invariants", function()
		local First = CreateWindow(2)
		local Second = CreateWindow(4)
		local Third = CreateWindow(6)

		Fill(First, 20)
		Fill(Second, 20)
		Fill(Third, 20)

		First:SetMaxVisibleNotifications(8)

		Second:GetVisibleNotifications()[1]:Destroy()
		Second:GetQueuedNotifications()[1]:Destroy()

		Third:ClearNotifications()

		CheckCounts(First, 8, 12)
		CheckCounts(Second, 4, 14)
		CheckCounts(Third, 0, 0)

		CheckInvariant(First)
		CheckInvariant(Second)
		CheckInvariant(Third)
	end)

	Test("Combined queue lifecycle remains consistent", function()
		local Window = CreateWindow(3)
		local Objects = Fill(Window, 30)

		Window:SetMaxVisibleNotifications(5)

		Objects[10]:Destroy()
		Objects[1]:Dismiss()

		Window:SetTheme("Light")
		Window:SetMaxVisibleNotifications(2)

		Objects[2]:Destroy()

		WaitUntil(function()
			return Objects[1]:IsDestroyed()
		end)

		CheckCounts(Window, 3, 24)

		Window:SetMaxVisibleNotifications(8)

		CheckCounts(Window, 8, 19)
		CheckInvariant(Window)

		Window:Minimize()

		Window:ClearNotifications()

		Window:Restore()

		local New = Create(Window)

		assert(New.Root.LayoutOrder == 1)
		assert(Window:GetMaxVisibleNotifications() == 8)
		assert(New:GetColor() == Light.Accent)

		CheckCounts(Window, 1, 0)
		CheckInvariant(Window)
	end)
end
