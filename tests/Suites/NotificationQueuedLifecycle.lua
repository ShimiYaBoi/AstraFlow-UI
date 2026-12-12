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

	local Dark = Theme.Get("Dark")
	local Light = Theme.Get("Light")

	local Window = Library:CreateWindow({
		Title = "Queued Notification Test",
		Subtitle = "Stage 9.3.2",
		Theme = "Dark",
		Size = Vector2.new(680, 440),
	})

	local Parent = Instance.new("Frame")
	Parent.Size = UDim2.fromOffset(320, 440)
	Parent.Parent = Window.Gui

	local Objects = {}

	local function Track(Object)
		table.insert(Objects, Object)
		return Object
	end

	local function Create(Config)
		return Track(
			Notification._newQueued(Config, Dark)
		)
	end

	local function Clear()
		for _, Object in Objects do
			Object:Destroy()
		end

		table.clear(Objects)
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

	local function CheckQueued(Object)
		assert(Object:GetState() == "Queued")
		assert(Object:IsQueued())
		assert(not Object:IsEntering())
		assert(not Object:IsDismissing())
		assert(not Object:IsDestroyed())

		assert(Object.Root == nil)
		assert(Object._visuals == nil)

		assert(Object._animationTask == nil)
		assert(Object._timerTask == nil)
		assert(Object._timerDeadline == nil)

		assert(not Object:IsTimerRunning())
		assert(Object:GetProgress() == 1)

		assert(#Object._connections == 0)
	end

	local function CheckDestroyed(Object)
		assert(Object:IsDestroyed())
		assert(Object:GetState() == "Destroyed")
		assert(not Object:IsQueued())

		assert(Object._visuals == nil)
		assert(Object._animationTask == nil)
		assert(Object._timerTask == nil)
		assert(Object._timerDeadline == nil)
		assert(Object._onDestroyed == nil)

		assert(#Object._connections == 0)

		assert(Object:GetRemainingTime() == 0)
		assert(Object:GetProgress() == 0)

		if Object.Root then
			assert(Object.Root.Parent == nil)
		end
	end


	-- GROUP A: QUEUED CONSTRUCTION

	Test("Default queued configuration", function()
		local Object = Create()

		CheckQueued(Object)

		assert(Object:GetTitle() == "Notification")
		assert(Object:GetDescription() == "")
		assert(Object:GetType() == "Info")
		assert(Object:GetDuration() == 5)
		assert(Object:GetIcon() == "info")
	end)

	Test("Custom queued configuration", function()
		local Object = Create({
			Title = "Queued success",
			Description = "Waiting",
			Type = "Success",
			Duration = 12,
			Icon = "star",
		})

		CheckQueued(Object)

		assert(Object:GetTitle() == "Queued success")
		assert(Object:GetDescription() == "Waiting")
		assert(Object:GetType() == "Success")
		assert(Object:GetDuration() == 12)
		assert(Object:GetIcon() == "star")
	end)

	Test("Queued persistent notification", function()
		local Object = Create({
			Duration = 0,
		})

		CheckQueued(Object)

		assert(Object:IsPersistent())
		assert(Object:GetRemainingTime() == math.huge)
	end)

	Test("Queued object creates no GUI instances", function()
		local Before = #Parent:GetDescendants()

		local Object = Create()

		CheckQueued(Object)

		assert(#Parent:GetDescendants() == Before)
	end)

	Test("Queued countdown remains inactive", function()
		local Object = Create({
			Duration = 0.1,
		})

		task.wait(0.35)

		CheckQueued(Object)

		assert(Object:GetRemainingTime() == 0.1)
	end)

	Test("Queued configuration is isolated", function()
		local Config = {
			Title = "Original",
			Duration = 5,
		}

		local Object = Create(Config)

		Config.Title = "Changed"
		Config.Duration = 10

		assert(Object:GetTitle() == "Original")
		assert(Object:GetDuration() == 5)
	end)

	Test("Queued palette is isolated", function()
		local Palette = table.clone(Dark)

		local Object = Track(
			Notification._newQueued(nil, Palette)
		)

		Palette.Accent = Color3.new(1, 0, 0)

		assert(Object:GetColor() == Dark.Accent)
	end)

	Test("Invalid queued configuration rejected", function()
		ExpectError(function()
			Create({
				Duration = -1,
			})
		end)

		ExpectError(function()
			Create({
				Title = "",
			})
		end)

		ExpectError(function()
			Create({
				Type = "Invalid",
			})
		end)
	end)

	-- GROUP B: QUEUED SETTERS

	Test("Queued title update", function()
		local Object = Create()

		assert(Object:SetTitle("Updated"))
		assert(Object:GetTitle() == "Updated")

		CheckQueued(Object)
	end)

	Test("Queued description update", function()
		local Object = Create()

		assert(Object:SetDescription("New description"))
		assert(Object:GetDescription() == "New description")

		CheckQueued(Object)
	end)

	Test("Queued type updates default icon", function()
		local Object = Create()

		assert(Object:SetType("Success"))
		assert(Object:GetType() == "Success")
		assert(Object:GetIcon() == "check-circle")

		CheckQueued(Object)
	end)

	Test("Queued custom icon survives type update", function()
		local Object = Create({
			Icon = "star",
		})

		assert(Object:SetType("Warning"))
		assert(Object:GetIcon() == "star")

		CheckQueued(Object)
	end)

	Test("Queued icon update", function()
		local Object = Create()

		assert(Object:SetIcon("heart"))
		assert(Object:GetIcon() == "heart")

		CheckQueued(Object)
	end)

	Test("Queued icon reset", function()
		local Object = Create({
			Type = "Error",
			Icon = "star",
		})

		assert(Object:SetIcon(nil))
		assert(Object:GetIcon() == "x-circle")

		CheckQueued(Object)
	end)

	Test("Queued duration update", function()
		local Object = Create({
			Duration = 5,
		})

		assert(Object:SetDuration(15))
		assert(Object:GetDuration() == 15)
		assert(Object:GetRemainingTime() == 15)

		CheckQueued(Object)
	end)

	Test("Queued timed notification becomes persistent", function()
		local Object = Create()

		assert(Object:SetDuration(0))
		assert(Object:IsPersistent())
		assert(Object:GetRemainingTime() == math.huge)

		CheckQueued(Object)
	end)

	Test("Queued persistent notification becomes timed", function()
		local Object = Create({
			Duration = 0,
		})

		assert(Object:SetDuration(10))
		assert(not Object:IsPersistent())
		assert(Object:GetRemainingTime() == 10)

		CheckQueued(Object)
	end)

	Test("Queued timer reset remains inactive", function()
		local Object = Create({
			Duration = 7,
		})

		assert(Object:ResetTimer())
		assert(Object:GetRemainingTime() == 7)

		CheckQueued(Object)
	end)

	Test("Invalid queued setters preserve configuration", function()
		local Object = Create()

		ExpectError(function()
			Object:SetTitle("")
		end)

		ExpectError(function()
			Object:SetDuration(-1)
		end)

		ExpectError(function()
			Object:SetType("Invalid")
		end)

		assert(Object:GetTitle() == "Notification")
		assert(Object:GetDuration() == 5)
		assert(Object:GetType() == "Info")

		CheckQueued(Object)
	end)

	Test("Queued theme propagation", function()
		local Object = Create()

		Object:_applyTheme(Light)

		assert(Object:GetColor() == Light.Accent)

		CheckQueued(Object)
	end)

	-- GROUP C: DEFERRED ACTIVATION

	Test("Queued activation succeeds", function()
		local Object = Create()

		assert(Object:_activate(Parent))
		assert(Object:GetState() == "Entering")
		assert(not Object:IsQueued())

		assert(Object.Root ~= nil)
		assert(Object.Root.Parent == Parent)
		assert(Object._visuals ~= nil)
	end)

	Test("Activation plays entrance animation", function()
		local Object = Create()

		assert(Object:_activate(Parent))
		assert(Object:IsEntering())

		assert(Object._animationTask ~= nil)

		assert(
			Animation.IsAnimating(
				Object._visuals.Card
			)
		)
	end)

	Test("Activation preserves full duration during entrance", function()
		local Object = Create({
			Duration = 10,
		})

		Object:_activate(Parent)

		assert(not Object:IsTimerRunning())
		assert(Object:GetRemainingTime() == 10)
		assert(Object:GetProgress() == 1)
	end)

	Test("Activation completes entrance", function()
		local Object = Create()

		Object:_activate(Parent)

		WaitForVisible(Object)

		assert(not Object:IsEntering())
		assert(not Object:IsQueued())
		assert(Object._animationTask == nil)

		assert(
			Object._visuals.Card.GroupTransparency == 0
		)
	end)

	Test("Activated notification starts countdown", function()
		local Object = Create({
			Duration = 5,
		})

		Object:_activate(Parent)

		WaitForVisible(Object)

		assert(Object:IsTimerRunning())

		task.wait(0.1)

		assert(Object:GetRemainingTime() < 5)
		assert(Object:GetProgress() < 1)
	end)

	Test("Activation uses updated configuration", function()
		local Object = Create()

		Object:SetTitle("Updated title")
		Object:SetDescription("Updated description")
		Object:SetType("Success")
		Object:SetIcon("star")
		Object:SetDuration(20)

		Object:_activate(Parent)

		local Visual = Object._visuals

		assert(Visual.Title.Text == "Updated title")
		assert(Visual.Description.Text == "Updated description")
		assert(Object:GetType() == "Success")
		assert(Object:GetIcon() == "star")
		assert(Object:GetDuration() == 20)

		assert(
			Visual.ProgressFill.BackgroundColor3
				== Dark.Success
		)
	end)

	Test("Activation uses updated theme", function()
		local Object = Create()

		Object:_applyTheme(Light)
		Object:_activate(Parent)

		assert(
			Object._visuals.Card.BackgroundColor3
				== Light.Surface
		)

		assert(
			Object._visuals.ProgressFill.BackgroundColor3
				== Light.Accent
		)
	end)

	Test("Activated persistent object has no countdown", function()
		local Object = Create({
			Duration = 0,
		})

		Object:_activate(Parent)

		WaitForVisible(Object)

		assert(not Object:IsTimerRunning())
		assert(Object:IsPersistent())
		assert(not Object._visuals.ProgressTrack.Visible)
	end)

	Test("Queued duration starts only after activation", function()
		local Object = Create({
			Duration = 0.2,
		})

		task.wait(0.4)

		CheckQueued(Object)

		Object:_activate(Parent)

		WaitForDestroyed(Object)

		CheckDestroyed(Object)
	end)

	Test("Repeated activation is rejected", function()
		local Object = Create()

		assert(Object:_activate(Parent))

		local Root = Object.Root

		assert(not Object:_activate(Parent))
		assert(Object.Root == Root)

		WaitForVisible(Object)

		assert(not Object:_activate(Parent))
		assert(Object.Root == Root)
	end)

	Test("Invalid activation parent preserves queued state", function()
		local Object = Create()

		ExpectError(function()
			Object:_activate(nil)
		end)

		ExpectError(function()
			Object:_activate(Window.Gui)
		end)

		CheckQueued(Object)
	end)

	-- GROUP D: CANCELLATION AND CLEANUP

	Test("Queued dismissal destroys immediately", function()
		local Object = Create()

		assert(Object:Dismiss())

		CheckDestroyed(Object)

		assert(Object.Root == nil)
	end)

	Test("Queued immediate destruction", function()
		local Object = Create()

		Object:Destroy()

		CheckDestroyed(Object)

		assert(Object.Root == nil)
	end)

	Test("Queued repeated destruction is safe", function()
		local Object = Create()

		Object:Destroy()
		Object:Destroy()

		assert(not Object:Dismiss())

		CheckDestroyed(Object)
	end)

	Test("Destroyed queued object cannot activate", function()
		local Object = Create()

		Object:Destroy()

		assert(not Object:_activate(Parent))

		CheckDestroyed(Object)
	end)

	Test("Destroyed queued object rejects setters", function()
		local Object = Create()

		Object:Destroy()

		assert(not Object:SetTitle("Changed"))
		assert(not Object:SetDescription("Changed"))
		assert(not Object:SetType("Success"))
		assert(not Object:SetIcon("star"))
		assert(not Object:SetDuration(10))
		assert(not Object:ResetTimer())

		CheckDestroyed(Object)
	end)

	Test("Queued destruction callback executes once", function()
		local Object = Create()
		local Calls = 0

		Object._onDestroyed = function()
			Calls += 1
		end

		Object:Destroy()
		Object:Destroy()

		assert(Calls == 1)

		CheckDestroyed(Object)
	end)

	Test("Activated notification cleans resources", function()
		local Object = Create()

		Object:_activate(Parent)

		WaitForVisible(Object)

		assert(Object:IsTimerRunning())

		Object:Destroy()

		CheckDestroyed(Object)
	end)

	-- GROUP E: BACKWARD COMPATIBILITY

	Test("Existing data-only construction unchanged", function()
		local Object = Track(
			Notification.new(nil, Dark, nil)
		)

		assert(Object:GetState() == "Visible")
		assert(not Object:IsQueued())
		assert(Object.Root == nil)
		assert(not Object:IsTimerRunning())

		assert(Object:SetTitle("Updated"))
		assert(not Object:_activate(Parent))

		assert(Object:Dismiss())

		CheckDestroyed(Object)
	end)

	Test("Existing visual construction unchanged", function()
		local Object = Track(
			Notification.new({
				Duration = 5,
			}, Dark, Parent)
		)

		assert(Object:IsEntering())
		assert(not Object:IsQueued())
		assert(Object.Root.Parent == Parent)

		WaitForVisible(Object)

		assert(Object:IsTimerRunning())
		assert(not Object:_activate(Parent))
	end)
end

