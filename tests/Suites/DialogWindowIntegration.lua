-- AstralFlow UI | Permanent regression suite
return function(Context)
	local Players = game:GetService("Players")
	local PlayerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local Library = Context.Library
	local Windows = {}
	local Tasks = {}
	local W
	local function CreateWindow(Config)
		local Settings = table.clone(Config or {})
		Settings.Parent = PlayerGui
		Settings.Theme = Settings.Theme or "Dark"
		local Object = Library:CreateWindow(Settings)
		table.insert(Windows, Object)
		return Object
	end
	local function New(Config)
		W = CreateWindow(Config)
		return W
	end
	local function Spawn(Fn)
		local Thread = task.spawn(Fn)
		table.insert(Tasks, Thread)
		return Thread
	end
	local function Clear()
		local Errors = {}
		for _, Object in ipairs(Windows) do
			local Ok, Error = xpcall(function() Object:Close() end, debug.traceback)
			if not Ok then table.insert(Errors, tostring(Error)) end
		end
		table.clear(Windows)
		W = nil
		for _, Thread in ipairs(Tasks) do
			if coroutine.status(Thread) ~= "dead" then
				local Deadline = os.clock() + 1
				while coroutine.status(Thread) ~= "dead" and os.clock() < Deadline do task.wait() end
				if coroutine.status(Thread) ~= "dead" then
					task.cancel(Thread)
					table.insert(Errors, "Background test task failed to finish")
				end
			end
		end
		table.clear(Tasks)
		task.wait()
		assert(#Errors == 0, table.concat(Errors, "\n"))
	end
	local function Eq(A, B)
		assert(A == B, tostring(A) .. " ~= " .. tostring(B))
	end
	local function WaitFor(Fn)
		local Deadline = os.clock() + 3
		while not Fn() and os.clock() < Deadline do task.wait() end
		assert(Fn(), "Timed out")
	end
	local function Visible(D)
		WaitFor(function() return D:IsVisible() end)
	end
	local function Destroyed(D)
		WaitFor(function() return D:IsDestroyed() end)
	end
	local function Throws(Fn)
		assert(not pcall(Fn), "Expected rejection")
	end

	local function Check(Name, Fn)
		Context:Test(Name, function()
			local Ok, Error = xpcall(function() Fn() end, debug.traceback)
			local Cleaned, CleanupError = xpcall(Clear, debug.traceback)
			if not Ok then
				if not Cleaned then Error = tostring(Error) .. "\nCleanup failed: " .. tostring(CleanupError) end
				error(Error, 0)
			end
			if not Cleaned then error(CleanupError, 0) end
		end)
	end
	Context:Defer(Clear)

	Check("01 Initial empty ownership", function()
		local X = New()
		Eq(X:GetActiveDialog(), nil)
		Eq(X:HasActiveDialog(), false)
	end)
	Check("02 Empty dismissal", function()
		Eq(New():DismissDialog(), false)
	end)
	Check("03 Default dialog", function()
		local X = New()
		local D = X:Dialog()
		Eq(D:GetStyle(), "Info")
		Eq(D:GetWidth(), 360)
		Eq(X:GetActiveDialog(), D)
	end)
	Check("04 Modal layer preserves Window ownership", function()
		local X = New()
		local D = X:Dialog()
		local Screen = D.Root.Parent.Parent
		if Library.CreatePopup then
			assert(Screen ~= X.Gui and Screen:IsA("ScreenGui"))
			Eq(Screen.Parent, X.Gui.Parent)
			assert(Screen.DisplayOrder > X.Gui.DisplayOrder)
		else
			-- Pre-Popup standalone baseline until Stage 9.6.6 regeneration.
			Eq(Screen, X.Gui)
		end
		Eq(X:GetActiveDialog(), D)
		assert(not D.Root:IsDescendantOf(X.Root))
	end)
	Check("05 Explicit config preserved", function()
		local D = New():Dialog({Title = "Hello", Description = "World", Width = 410})
		Eq(D:GetTitle(), "Hello")
		Eq(D:GetDescription(), "World")
		Eq(D.Root.Size.X.Offset, 410)
	end)
	Check("06 Info callback through Window API", function()
		local Count = 0
		local D = New():Dialog({Callback = function() Count += 1 end})
		Visible(D)
		assert(D:_activateAction(1))
		Destroyed(D)
		Eq(Count, 1)
	end)
	Check("07 Confirm callback", function()
		local Result
		local D = New():Dialog({Style = "Confirm", Callback = function(Value) Result = Value end})
		Visible(D)
		assert(D:_activateAction(2))
		Eq(Result, true)
	end)
	Check("08 Input style", function()
		Eq(New():Dialog({Style = "Input", Default = "abc"}).Root.Content.Input.Text, "abc")
	end)
	Check("09 Options style", function()
		local D = New():Dialog({Style = "Options", Options = {"A", "B"}})
		assert(D.Root.Content:FindFirstChild("Option2"))
	end)
	Check("10 Custom style", function()
		local D = New():Dialog({Style = "Custom", Buttons = {{Name = "Save"}}})
		Eq(D.Root.Actions.Action1.Label.Text, "Save")
	end)
	Check("11 Lock during entry", function()
		local X = New()
		X:Dialog()
		Eq(X:_isModalLocked(), true)
	end)
	Check("12 Lock while visible", function()
		local X = New()
		Visible(X:Dialog())
		Eq(X:_isModalLocked(), true)
	end)
	Check("13 Lock during dismissal", function()
		local X = New()
		local D = X:Dialog()
		Visible(D)
		assert(X:DismissDialog())
		Eq(D:GetState(), "Dismissing")
		Eq(X:_isModalLocked(), true)
	end)
	Check("14 Unlock after dismissal", function()
		local X = New()
		local D = X:Dialog()
		X:DismissDialog()
		Destroyed(D)
		Eq(X:_isModalLocked(), false)
		Eq(X:GetActiveDialog(), nil)
	end)
	Check("15 Direct Destroy updates ownership", function()
		local X = New()
		X:Dialog():Destroy()
		Eq(X:HasActiveDialog(), false)
	end)
	Check("16 Direct Dismiss updates ownership", function()
		local X = New()
		local D = X:Dialog()
		D:Dismiss()
		Destroyed(D)
		Eq(X:GetActiveDialog(), nil)
	end)
	Check("17 Root external destroy", function()
		local X = New()
		local D = X:Dialog()
		D.Root:Destroy()
		Destroyed(D)
		Eq(X:HasActiveDialog(), false)
	end)
	Check("18 Replacement closes previous", function()
		local X = New()
		local A = X:Dialog()
		local B = X:Dialog({Title = "New"})
		Eq(A:GetCloseReason(), "Replaced")
		assert(A:IsDestroyed())
		Eq(X:GetActiveDialog(), B)
	end)
	Check("19 Replacement callback once", function()
		local X = New()
		local Count = 0
		X:Dialog({OnClose = function(Reason)
			Eq(Reason, "Replaced")
			Count += 1
		end})
		X:Dialog()
		Eq(Count, 1)
	end)
	Check("20 Replacement during dismissal", function()
		local X = New()
		local A = X:Dialog()
		A:Dismiss()
		local B = X:Dialog()
		Eq(A:GetCloseReason(), "Replaced")
		Eq(X:GetActiveDialog(), B)
	end)
	Check("21 Exactly one layer", function()
		local X = New()
		local PreviousLayer, PreviousScreen
		local ActiveLayer, ActiveScreen

		for _ = 1, 5 do
			local D = X:Dialog()
			ActiveLayer = D.Root.Parent
			ActiveScreen = ActiveLayer.Parent
			Eq(X:GetActiveDialog(), D)

			if PreviousLayer then
				Eq(PreviousLayer.Parent, nil)
				if PreviousScreen ~= X.Gui then
					Eq(PreviousScreen.Parent, nil)
				end
			end

			PreviousLayer, PreviousScreen = ActiveLayer, ActiveScreen
		end

		local Count = 0
		for _, Child in ActiveScreen:GetChildren() do
			if Child.Name == "DialogLayer" then Count += 1 end
		end
		Eq(Count, 1)
		Eq(ActiveScreen:FindFirstChild("DialogLayer"), ActiveLayer)
	end)
	Check("22 Invalid replacement preserves old", function()
		local X = New()
		local A = X:Dialog()
		Throws(function() X:Dialog({Width = -1}) end)
		Eq(X:GetActiveDialog(), A)
		assert(not A:IsDestroyed())
	end)
	Check("23 Reentrant replacement rejected", function()
		local X = New()
		local Rejected = false
		X:Dialog({OnClose = function()
			Rejected = not pcall(function() X:Dialog() end)
		end})
		local B = X:Dialog()
		assert(Rejected)
		Eq(X:GetActiveDialog(), B)
	end)
	Check("24 Callback closes Window during replacement", function()
		local X = New()
		X:Dialog({OnClose = function() X:Close() end})
		Throws(function() X:Dialog() end)
		Eq(X.IsClosed, true)
		Eq(X:GetActiveDialog(), nil)
		Eq(X._dialogTransition, false)
	end)
	Check("25 Initial Light theme", function()
		local X = New({Theme = "Light"})
		local D = X:Dialog()
		Eq(D.Root.BackgroundColor3, X:GetPalette().Surface)
	end)
	Check("26 Dynamic theme propagation", function()
		local X = New()
		local D = X:Dialog()
		X:SetTheme("Light")
		Eq(D.Root.BackgroundColor3, X:GetPalette().Surface)
		Eq(D:GetPalette().Text, X:GetPalette().Text)
	end)
	Check("27 Accent propagation", function()
		local X = New()
		local D = X:Dialog()
		local Color = Color3.fromRGB(20, 80, 120)
		X:SetAccent(Color)
		Eq(D:GetIconColor(), Color)
		Eq(D.Root.Actions.Action1.BackgroundColor3, Color)
	end)
	Check("28 Reset accent", function()
		local X = New()
		local D = X:Dialog()
		X:SetAccent(Color3.new(1, 0, 0))
		X:ResetAccent()
		Eq(D:GetIconColor(), X:GetPalette().Accent)
	end)
	Check("29 Explicit icon color survives theme", function()
		local X = New()
		local C = Color3.new(1, 0, 0)
		local D = X:Dialog({IconColor = C})
		X:SetTheme("Light")
		Eq(D:GetIconColor(), C)
	end)
	Check("30 Minimize disposes modal", function()
		local X = New()
		local D = X:Dialog()
		X:Minimize()
		Eq(D:GetCloseReason(), "Minimized")
		Eq(X:GetActiveDialog(), nil)
		Eq(X.IsMinimized, true)
	end)
	Check("31 Minimized creation rejected", function()
		local X = New()
		X:Minimize()
		Throws(function() X:Dialog() end)
	end)
	Check("32 Restore allows dialog", function()
		local X = New()
		X:Minimize()
		X:Restore()
		assert(X:Dialog())
	end)
	Check("33 Maximize preserves dialog width", function()
		local X = New()
		local D = X:Dialog()
		X:Maximize()
		Eq(D.Root.Size.X.Offset, 360)
		Eq(X:GetActiveDialog(), D)
	end)
	Check("34 Close destroys modal", function()
		local X = New()
		local D = X:Dialog()
		X:Close()
		Eq(D:GetCloseReason(), "Destroyed")
		Eq(X:HasActiveDialog(), false)
	end)
	Check("35 Closed creation rejected", function()
		local X = New()
		X:Close()
		Throws(function() X:Dialog() end)
	end)
	Check("36 Close during animation", function()
		local X = New()
		local D = X:Dialog()
		D:Dismiss()
		X:Close()
		Eq(#D._tweens, 0)
		Eq(#D._connections, 0)
	end)
	Check("37 OnClose sees cleared ownership", function()
		local X = New()
		local Clear = false
		local D = X:Dialog({OnClose = function() Clear = not X:HasActiveDialog() end})
		D:Destroy()
		Eq(Clear, true)
	end)
	Check("38 Modal and notifications coexist", function()
		local X = New()
		local D = X:Dialog()
		local N = X:Notify({
			Title = "Notification",
			Duration = 0,
		})

		assert(N)
		Eq(X:GetActiveDialog(), D)

		local DialogGui =
			D.Root:FindFirstAncestorWhichIsA("ScreenGui")

		local NotificationGui =
			N.Root:FindFirstAncestorWhichIsA("ScreenGui")

		assert(DialogGui and NotificationGui)
		assert(DialogGui ~= NotificationGui)
		assert(DialogGui.DisplayOrder > NotificationGui.DisplayOrder)
		assert(not N:IsDestroyed())
	end)
	Check("39 Window controls return after close", function()
		local X = New()
		X:Dialog():Destroy()
		Eq(X:_isModalLocked(), false)
		X:Maximize()
		Eq(X.IsMaximized, true)
		X:Restore()
		Eq(X.IsMaximized, false)
	end)
	Check("40 Multiple Windows have independent ownership", function()
		local X = New()
		local Y = CreateWindow({Parent = PlayerGui})
		local Ok, Error = pcall(function()
			local A = X:Dialog()
			local B = Y:Dialog()
			Eq(X:GetActiveDialog(), A)
			Eq(Y:GetActiveDialog(), B)
			A:Destroy()
			assert(Y:HasActiveDialog())
		end)
		Y:Close()
		assert(Ok, Error)
	end)
end
