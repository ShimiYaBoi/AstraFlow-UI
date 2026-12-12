-- AstralFlow UI | Permanent regression suite
return function(Context)
	local RS = game:GetService("ReplicatedStorage")
	local Players = game:GetService("Players")

	local Library = Context.Library
	Library:ClearNotifications()
	Library:SetDefaultTheme("Dark")
	Library:ResetNotificationConfiguration()
	local NotificationManager, Theme
	if Context.Distribution == "Modular" then
		local AstralFlow = RS:WaitForChild("AstralFlow")
		NotificationManager = require(AstralFlow.Core.NotificationManager)
		Theme = require(AstralFlow.Core.Theme)
	end

	local PlayerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

	local Windows = {}


	local function CreateWindow(Capacity)
		local Window = Library:CreateWindow({
			Title = "Queue Public API Test",
			Subtitle = "Stage 9.3.4",
			Theme = "Dark",
			MaxVisibleNotifications = Capacity,
		})

		table.insert(Windows, Window)

		return Window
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

	local function Clear()
		Library:ClearNotifications()
		Library:ResetNotificationConfiguration()
		for _, Window in Windows do
			Window:Close()
		end

		table.clear(Windows)

		task.wait()
	end

	local function ExpectError(Callback)
		local Success = pcall(Callback)

		assert(not Success, "Expected an error")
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

		assert(#Window:GetVisibleNotifications() == Visible)
		assert(#Window:GetQueuedNotifications() == Queued)
		assert(#Window:GetNotifications() == Visible + Queued)
	end

	local function CheckInvariant(Window)
		local Seen = {}

		local Visible = Window:GetVisibleNotifications()
		local Queued = Window:GetQueuedNotifications()
		local All = Window:GetNotifications()

		for _, Object in Visible do
			assert(not Seen[Object])
			assert(not Object:IsQueued())
			assert(not Object:IsDestroyed())
			assert(Object.Root ~= nil)

			Seen[Object] = true
		end

		for _, Object in Queued do
			assert(not Seen[Object])
			assert(Object:IsQueued())
			assert(not Object:IsDestroyed())
			assert(Object.Root == nil)

			Seen[Object] = true
		end

		local RegistrySeen = {}

		assert(#All == #Visible + #Queued)

		for _, Object in All do
			assert(Seen[Object])
			assert(not RegistrySeen[Object])

			RegistrySeen[Object] = true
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


	-- GROUP A: INITIAL CAPACITY

	Test("Omitted capacity defaults to five", function()
		local Window = CreateWindow()

		assert(Window:GetMaxVisibleNotifications() == 5)

		Fill(Window, 8)

		CheckCounts(Window, 5, 3)
	end)

	Test("Initial capacity of one", function()
		local Window = CreateWindow(1)

		assert(Window:GetMaxVisibleNotifications() == 1)

		Fill(Window, 5)

		CheckCounts(Window, 1, 4)
	end)

	Test("Initial capacity of three", function()
		local Window = CreateWindow(3)

		Fill(Window, 8)

		CheckCounts(Window, 3, 5)
	end)

	Test("Initial capacity above default", function()
		local Window = CreateWindow(10)

		assert(Window:GetMaxVisibleNotifications() == 10)

		Fill(Window, 12)

		CheckCounts(Window, 10, 2)
	end)

	Test("Direct manager constructor retains default", function()
		if Context.Distribution == "Standalone" then
			local Window = CreateWindow()
			assert(Window:GetMaxVisibleNotifications() == 5)
			Fill(Window, 6)
			CheckCounts(Window, 5, 1)
			return
		end

		local Gui = Instance.new("ScreenGui")

		local Manager = NotificationManager.new(
			Gui,
			Theme.Get("Dark")
		)

		local Capacity = Manager:GetMaxVisibleNotifications()

		Manager:Destroy()
		Gui:Destroy()

		assert(Capacity == 5)
	end)

	Test("Direct manager accepts custom capacity", function()
		if Context.Distribution == "Standalone" then
			local Window = CreateWindow(7)
			assert(Window:GetMaxVisibleNotifications() == 7)
			Fill(Window, 8)
			CheckCounts(Window, 7, 1)
			return
		end

		local Gui = Instance.new("ScreenGui")

		local Manager = NotificationManager.new(
			Gui,
			Theme.Get("Dark"),
			7
		)

		local Capacity = Manager:GetMaxVisibleNotifications()

		Manager:Destroy()
		Gui:Destroy()

		assert(Capacity == 7)
	end)

	Test("Window capacity configuration is isolated", function()
		local Config = {
			MaxVisibleNotifications = 3,
		}

		local Window = Library:CreateWindow(Config)

		table.insert(Windows, Window)

		Config.MaxVisibleNotifications = 10

		assert(Window:GetMaxVisibleNotifications() == 3)
	end)

	Test("Invalid initial capacity creates no window", function()
		local Before = Library:GetWindowCount()

		ExpectError(function()
			CreateWindow(0)
		end)

		assert(Library:GetWindowCount() == Before)
	end)

	Test("Invalid initial capacity creates no GUI", function()
		local Before = #PlayerGui:GetChildren()

		ExpectError(function()
			CreateWindow(-1)
		end)

		assert(#PlayerGui:GetChildren() == Before)
	end)

	Test("Invalid constructor values are rejected", function()
		local Values = {
			0,
			-1,
			1.5,
			math.huge,
			-math.huge,
			0 / 0,
			"5",
			false,
			true,
			{},
		}

		for _, Value in Values do
			ExpectError(function()
				CreateWindow(Value)
			end)
		end
	end)

	-- GROUP B: DYNAMIC CAPACITY

	Test("Capacity changes on empty manager", function()
		local Window = CreateWindow()

		Window:SetMaxVisibleNotifications(8)

		assert(Window:GetMaxVisibleNotifications() == 8)

		CheckCounts(Window, 0, 0)
	end)

	Test("Increasing capacity promotes waiting objects", function()
		local Window = CreateWindow(3)
		local Objects = Fill(Window, 8)

		Window:SetMaxVisibleNotifications(5)

		CheckCounts(Window, 5, 3)

		assert(not Objects[4]:IsQueued())
		assert(not Objects[5]:IsQueued())
		assert(Objects[6]:IsQueued())
	end)

	Test("Increasing capacity preserves FIFO order", function()
		local Window = CreateWindow(2)
		local Objects = Fill(Window, 8)

		Window:SetMaxVisibleNotifications(5)

		local Visible = Window:GetVisibleNotifications()

		for Index = 1, 5 do
			assert(Visible[Index] == Objects[Index])
		end

		assert(Window:GetQueuedNotifications()[1] == Objects[6])
	end)

	Test("Increasing capacity beyond queue size", function()
		local Window = CreateWindow(2)

		Fill(Window, 5)

		Window:SetMaxVisibleNotifications(10)

		CheckCounts(Window, 5, 0)
	end)

	Test("Decreasing capacity preserves active objects", function()
		local Window = CreateWindow(5)
		local Objects = Fill(Window, 8)

		Window:SetMaxVisibleNotifications(2)

		CheckCounts(Window, 5, 3)

		for Index = 1, 5 do
			assert(not Objects[Index]:IsDestroyed())
			assert(not Objects[Index]:IsDismissing())
			assert(not Objects[Index]:IsQueued())
		end
	end)

	Test("No promotion while occupancy exceeds capacity", function()
		local Window = CreateWindow(5)
		local Objects = Fill(Window, 8)

		Window:SetMaxVisibleNotifications(2)

		Objects[1]:Destroy()

		CheckCounts(Window, 4, 3)

		assert(Objects[6]:IsQueued())
	end)

	Test("No promotion when occupancy equals capacity", function()
		local Window = CreateWindow(5)
		local Objects = Fill(Window, 8)

		Window:SetMaxVisibleNotifications(2)

		Objects[1]:Destroy()
		Objects[2]:Destroy()
		Objects[3]:Destroy()

		CheckCounts(Window, 2, 3)

		assert(Objects[6]:IsQueued())
	end)

	Test("Promotion resumes below reduced capacity", function()
		local Window = CreateWindow(5)
		local Objects = Fill(Window, 8)

		Window:SetMaxVisibleNotifications(2)

		for Index = 1, 4 do
			Objects[Index]:Destroy()
		end

		CheckCounts(Window, 2, 2)

		assert(not Objects[6]:IsQueued())
		assert(Objects[7]:IsQueued())
	end)

	Test("New notifications queue while above capacity", function()
		local Window = CreateWindow(5)

		Fill(Window, 5)

		Window:SetMaxVisibleNotifications(2)

		local Object = Window:Notify({
			Duration = 0,
		})

		assert(Object:IsQueued())

		CheckCounts(Window, 5, 1)
	end)

	Test("Increasing capacity after reduction", function()
		local Window = CreateWindow(5)

		Fill(Window, 10)

		Window:SetMaxVisibleNotifications(2)
		Window:SetMaxVisibleNotifications(8)

		CheckCounts(Window, 8, 2)
	end)

	Test("Setting same capacity preserves objects", function()
		local Window = CreateWindow(3)
		local Objects = Fill(Window, 6)

		local Root = Objects[1].Root

		Window:SetMaxVisibleNotifications(3)

		CheckCounts(Window, 3, 3)

		assert(Objects[1].Root == Root)
		assert(Objects[4]:IsQueued())
	end)

	Test("Repeated capacity changes preserve invariants", function()
		local Window = CreateWindow(3)

		Fill(Window, 20)

		for _, Capacity in { 5, 1, 8, 2, 10, 4 } do
			Window:SetMaxVisibleNotifications(Capacity)

			assert(
				Window:GetMaxVisibleNotifications() == Capacity
			)

			CheckInvariant(Window)
		end

		CheckCounts(Window, 10, 10)
	end)

	-- GROUP C: VALIDATION

	Test("Zero capacity rejected", function()
		local Window = CreateWindow(3)

		ExpectError(function()
			Window:SetMaxVisibleNotifications(0)
		end)

		assert(Window:GetMaxVisibleNotifications() == 3)
	end)

	Test("Negative capacity rejected", function()
		local Window = CreateWindow(3)

		ExpectError(function()
			Window:SetMaxVisibleNotifications(-5)
		end)

		assert(Window:GetMaxVisibleNotifications() == 3)
	end)

	Test("Fractional capacity rejected", function()
		local Window = CreateWindow(3)

		ExpectError(function()
			Window:SetMaxVisibleNotifications(2.5)
		end)

		assert(Window:GetMaxVisibleNotifications() == 3)
	end)

	Test("Infinite capacity rejected", function()
		local Window = CreateWindow(3)

		ExpectError(function()
			Window:SetMaxVisibleNotifications(math.huge)
		end)

		ExpectError(function()
			Window:SetMaxVisibleNotifications(-math.huge)
		end)

		assert(Window:GetMaxVisibleNotifications() == 3)
	end)

	Test("NaN capacity rejected", function()
		local Window = CreateWindow(3)

		ExpectError(function()
			Window:SetMaxVisibleNotifications(0 / 0)
		end)

		assert(Window:GetMaxVisibleNotifications() == 3)
	end)

	Test("Non-number and nil capacity rejected", function()
		local Window = CreateWindow(3)

		for _, Value in { "5", false, true, {} } do
			ExpectError(function()
				Window:SetMaxVisibleNotifications(Value)
			end)
		end

		ExpectError(function()
			Window:SetMaxVisibleNotifications(nil)
		end)

		assert(Window:GetMaxVisibleNotifications() == 3)
	end)

	Test("Invalid capacity preserves queue and active objects", function()
		local Window = CreateWindow(3)
		local Objects = Fill(Window, 8)

		ExpectError(function()
			Window:SetMaxVisibleNotifications(-1)
		end)

		CheckCounts(Window, 3, 5)
		CheckInvariant(Window)

		assert(Window:GetVisibleNotifications()[1] == Objects[1])
		assert(Window:GetQueuedNotifications()[1] == Objects[4])
	end)

	-- GROUP D: COLLECTION API

	Test("Empty collection getters", function()
		local Window = CreateWindow()

		CheckCounts(Window, 0, 0)
	end)

	Test("Visible getter includes entering objects", function()
		local Window = CreateWindow(2)
		local Objects = Fill(Window, 3)

		assert(Objects[1]:IsEntering())

		local Visible = Window:GetVisibleNotifications()

		assert(#Visible == 2)
		assert(Visible[1] == Objects[1])
		assert(Visible[2] == Objects[2])
	end)

	Test("Visible getter includes dismissing objects", function()
		local Window = CreateWindow(2)
		local Objects = Fill(Window, 3)

		Objects[1]:Dismiss()

		assert(Objects[1]:IsDismissing())

		CheckCounts(Window, 2, 1)

		assert(Window:GetVisibleNotifications()[1] == Objects[1])
	end)

	Test("Queued getter preserves FIFO order", function()
		local Window = CreateWindow(2)
		local Objects = Fill(Window, 5)

		local Queued = Window:GetQueuedNotifications()

		for Index = 1, 3 do
			assert(Queued[Index] == Objects[Index + 2])
		end
	end)

	Test("Visible snapshot is isolated", function()
		local Window = CreateWindow(3)

		Fill(Window, 6)

		local Snapshot = Window:GetVisibleNotifications()

		table.clear(Snapshot)

		CheckCounts(Window, 3, 3)
	end)

	Test("Queued snapshot is isolated", function()
		local Window = CreateWindow(3)

		Fill(Window, 6)

		local Snapshot = Window:GetQueuedNotifications()

		table.clear(Snapshot)

		CheckCounts(Window, 3, 3)
	end)

	Test("Snapshots retain original object identity", function()
		local Window = CreateWindow(2)
		local Objects = Fill(Window, 4)

		local Visible = Window:GetVisibleNotifications()
		local Queued = Window:GetQueuedNotifications()

		assert(Visible[1] == Objects[1])
		assert(Queued[1] == Objects[3])

		Queued[1]:SetTitle("Updated through snapshot")

		assert(Objects[3]:GetTitle() == "Updated through snapshot")
	end)

	-- GROUP E: INTEGRATION AND LIFECYCLE

	Test("Windows share capacity", function()
		local First = CreateWindow(2)
		local Second = CreateWindow(4)
		Fill(First, 6)
		Fill(Second, 6)
		First:SetMaxVisibleNotifications(3)
		assert(Second:GetMaxVisibleNotifications() == 3 and Library:GetMaxVisibleNotifications() == 3)
		CheckCounts(First, 4, 8)
		CheckCounts(Second, 4, 8)
	end)

	Test("Clear preserves configured capacity", function()
		local Window = CreateWindow(3)

		Fill(Window, 10)

		Window:ClearNotifications()

		assert(Window:GetMaxVisibleNotifications() == 3)

		CheckCounts(Window, 0, 0)

		Fill(Window, 5)

		CheckCounts(Window, 3, 2)
	end)

	Test("Capacity changes work while minimized", function()
		local Window = CreateWindow(2)

		Fill(Window, 6)

		Window:Minimize()
		Window:SetMaxVisibleNotifications(4)

		CheckCounts(Window, 4, 2)

		assert(Window.IsMinimized)
	end)

	Test("Closed window API remains safe", function()
		local Window = CreateWindow(3)

		Fill(Window, 8)

		Window:Close()

		CheckCounts(Window, 3, 5)

		assert(Window:GetMaxVisibleNotifications() == 3)

		Window:SetMaxVisibleNotifications(10)
		Window:ClearNotifications()
		CheckCounts(Window, 3, 5)

		assert(Window:GetMaxVisibleNotifications() == 3)

		ExpectError(function()
			Window:Notify()
		end)
	end)
end

