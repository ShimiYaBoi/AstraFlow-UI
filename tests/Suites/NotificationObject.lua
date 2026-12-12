-- AstralFlow UI | Notification object regression

local function TestContainer(Window)
	local Container = Instance.new("Frame")
	Container.Size = UDim2.fromOffset(320, 440)
	Container.BackgroundTransparency = 1
	Container.Parent = Window.Gui
	return Container
end

local function RunObject(Context)
	local RS = game:GetService("ReplicatedStorage")
	local AstralFlow = RS:WaitForChild("AstralFlow")

	local Notification = require(
		AstralFlow.Overlays.Notification
	)

	local Theme = require(AstralFlow.Core.Theme)

	local Dark = Theme.Get("Dark")
	local Light = Theme.Get("Light")


	local function Test(Name, Callback)
		Context:Test("Object / " .. Name, Callback)
	end

	local function ExpectError(Callback)
		local Success = pcall(Callback)

		assert(not Success, "Expected an error")
	end

	-- 01
	Test("Default configuration", function()
		local Object = Notification.new({}, Dark)

		assert(Object:GetTitle() == "Notification")
		assert(Object:GetDescription() == "")
		assert(Object:GetType() == "Info")
		assert(Object:GetDuration() == 5)
		assert(Object:GetIcon() == "info")
		assert(not Object:IsPersistent())
		assert(not Object:IsDestroyed())
	end)

	-- 02
	Test("Nil configuration", function()
		local Object = Notification.new(nil, Dark)

		assert(Object:GetTitle() == "Notification")
		assert(Object:GetDuration() == 5)
	end)

	-- 03
	Test("Custom configuration", function()
		local Object = Notification.new({
			Title = "Saved",
			Description = "Configuration saved.",
			Type = "Success",
			Duration = 8,
			Icon = "settings",
		}, Dark)

		assert(Object:GetTitle() == "Saved")

		assert(
			Object:GetDescription()
				== "Configuration saved."
		)

		assert(Object:GetType() == "Success")
		assert(Object:GetDuration() == 8)
		assert(Object:GetIcon() == "settings")
	end)

	-- 04
	Test("All semantic types", function()
		for _, Kind in {
			"Info",
			"Success",
			"Warning",
			"Error",
			} do
			local Object = Notification.new({
				Type = Kind,
			}, Dark)

			assert(Object:GetType() == Kind)
		end
	end)

	-- 05
	Test("Automatic default icons", function()
		local Expected = {
			Info = "info",
			Success = "check-circle",
			Warning = "alert-triangle",
			Error = "x-circle",
		}

		for Kind, Icon in pairs(Expected) do
			local Object = Notification.new({
				Type = Kind,
			}, Dark)

			assert(Object:GetIcon() == Icon)

			assert(
				Object:GetIconData() ~= nil,
				"Unresolved default icon: " .. Icon
			)
		end
	end)

	-- 06
	Test("Custom icon resolution", function()
		local Object = Notification.new({
			Icon = "settings",
		}, Dark)

		assert(Object:GetIconData() ~= nil)
	end)

	-- 07
	Test("Custom Roblox asset icon", function()
		local Object = Notification.new({
			Icon = "123456789",
		}, Dark)

		local Data = Object:GetIconData()

		assert(Data ~= nil)
		assert(Data.Image == "rbxassetid://123456789")
		assert(Data.ImageRectSize == Vector2.zero)
	end)

	-- 08
	Test("Empty icon disables icon", function()
		local Object = Notification.new({
			Icon = "",
		}, Dark)

		assert(Object:GetIcon() == "")
		assert(Object:GetIconData() == nil)
	end)

	-- 09
	Test("Unknown icon resolves safely", function()
		local Object = Notification.new({
			Icon = "astralflow-invalid-icon-test",
		}, Dark)

		assert(Object:GetIconData() == nil)
	end)

	-- 10
	Test("Persistent notification", function()
		local Object = Notification.new({
			Duration = 0,
		}, Dark)

		assert(Object:GetDuration() == 0)
		assert(Object:IsPersistent())
	end)

	-- 11
	Test("Fractional duration", function()
		local Object = Notification.new({
			Duration = 2.5,
		}, Dark)

		assert(Object:GetDuration() == 2.5)
		assert(not Object:IsPersistent())
	end)

	-- 12
	Test("Dark semantic colors", function()
		local Tokens = {
			Info = "Accent",
			Success = "Success",
			Warning = "Warning",
			Error = "Error",
		}

		for Kind, Token in pairs(Tokens) do
			local Object = Notification.new({
				Type = Kind,
			}, Dark)

			assert(Object:GetColor() == Dark[Token])
		end
	end)

	-- 13
	Test("Light semantic colors", function()
		local Tokens = {
			Info = "Accent",
			Success = "Success",
			Warning = "Warning",
			Error = "Error",
		}

		for Kind, Token in pairs(Tokens) do
			local Object = Notification.new({
				Type = Kind,
			}, Light)

			assert(Object:GetColor() == Light[Token])
		end
	end)

	-- 14
	Test("Custom accent color", function()
		local Accent = Color3.fromRGB(80, 180, 255)

		local Palette = Theme.Resolve("Dark", Accent)

		local Info = Notification.new({
			Type = "Info",
		}, Palette)

		local Success = Notification.new({
			Type = "Success",
		}, Palette)

		assert(Info:GetColor() == Accent)
		assert(Success:GetColor() == Dark.Success)
	end)

	-- 15
	Test("Theme propagation", function()
		local Object = Notification.new({
			Type = "Success",
		}, Dark)

		Object:_applyTheme(Light)

		assert(Object:GetColor() == Light.Success)

		assert(
			Object:GetPalette().Background
				== Light.Background
		)
	end)

	-- 16
	Test("Original configuration isolation", function()
		local Config = {
			Title = "Original",
			Duration = 5,
		}

		local Object = Notification.new(Config, Dark)

		Config.Title = "Changed"
		Config.Duration = 100

		assert(Object:GetTitle() == "Original")
		assert(Object:GetDuration() == 5)
	end)

	-- 17
	Test("Configuration snapshot isolation", function()
		local Object = Notification.new({}, Dark)

		local Config = Object:GetConfig()

		Config.Title = "Changed"
		Config.Duration = 100

		assert(Object:GetTitle() == "Notification")
		assert(Object:GetDuration() == 5)
	end)

	-- 18
	Test("Palette isolation", function()
		local Palette = Theme.Get("Dark")
		local Object = Notification.new({}, Palette)

		local Original = Object:GetColor()

		Palette.Accent = Color3.new(0, 0, 0)

		local Snapshot = Object:GetPalette()
		Snapshot.Accent = Color3.new(1, 1, 1)

		assert(Object:GetColor() == Original)
	end)

	-- 19
	Test("Independent notification objects", function()
		local A = Notification.new({
			Title = "A",
			Type = "Info",
		}, Dark)

		local B = Notification.new({
			Title = "B",
			Type = "Success",
		}, Light)

		assert(A ~= B)
		assert(A:GetTitle() == "A")
		assert(B:GetTitle() == "B")

		A:_applyTheme(Light)
		A:Destroy()

		assert(A:IsDestroyed())
		assert(not B:IsDestroyed())
		assert(B:GetColor() == Light.Success)
	end)

	-- 20
	Test("Invalid configuration table", function()
		for _, Value in {false, 123, "Invalid"} do
			ExpectError(function()
				Notification.new(Value, Dark)
			end)
		end
	end)

	-- 21
	Test("Invalid title and description", function()
		for _, Config in {
			{Title = ""},
			{Title = false},
			{Title = 123},
			{Description = false},
			{Description = 123},
			} do
			ExpectError(function()
				Notification.new(Config, Dark)
			end)
		end
	end)

	-- 22
	Test("Invalid notification types", function()
		for _, Kind in {
			"Unknown",
			"success",
			"",
			false,
			123,
			} do
			ExpectError(function()
				Notification.new({
					Type = Kind,
				}, Dark)
			end)
		end
	end)

	-- 23
	Test("Invalid durations", function()
		for _, Duration in {
			-1,
			math.huge,
			-math.huge,
			0 / 0,
			"5",
			false,
			} do
			ExpectError(function()
				Notification.new({
					Duration = Duration,
				}, Dark)
			end)
		end
	end)

	-- 24
	Test("Invalid icon values", function()
		for _, Icon in {false, 123, {}} do
			ExpectError(function()
				Notification.new({
					Icon = Icon,
				}, Dark)
			end)
		end
	end)

	-- 25
	Test("Safe repeated destruction", function()
		local Object = Notification.new({}, Dark)

		Object:Destroy()
		Object:Destroy()

		assert(Object:IsDestroyed())
	end)

	-- 26
	Test("Destroyed object ignores theme updates", function()
		local Object = Notification.new({
			Type = "Success",
		}, Dark)

		Object:Destroy()
		Object:_applyTheme(Light)

		assert(Object:GetColor() == Dark.Success)
		assert(Object:IsDestroyed())
	end)
end

local function RunVisual(Context)
	local RS = game:GetService("ReplicatedStorage")
	local AstralFlow = RS:WaitForChild("AstralFlow")

	local Library = Context.Library

	local Notification = require(
		AstralFlow.Overlays.Notification
	)

	local Theme = require(AstralFlow.Core.Theme)

	local Window = Library:CreateWindow({
		Title = "Notification Visual Test",
		Subtitle = "Stage 9.2.2",
		Theme = "Dark",
		Size = Vector2.new(680, 440),
	})

	local Manager = {Container = TestContainer(Window)}

	local Dark = Theme.Get("Dark")
	local Light = Theme.Get("Light")

	local Objects = {}
	Context:Defer(function()
		for _, Object in Objects do Object:Destroy() end
		Window:Close()
	end)


	local function Test(Name, Callback)
		Context:Test("Visual / " .. Name, Callback)
	end

	local function Create(Config, Palette)
		Config = table.clone(Config or {})

		if Config.Duration == nil then
			Config.Duration = 60
		end
		local Object = Notification.new(
			Config,
			Palette or Dark,
			Manager.Container
		)

		Object.Root.LayoutOrder = #Objects + 1

		table.insert(Objects, Object)

		return Object
	end

	local function WaitForLayout()
		for Index = 1, 3 do
			task.wait()
		end
	end

	-- Create visual examples

	local Info = Create({
		Title = "Information",
		Description = "Your settings have been updated.",
		Type = "Info",
	})

	local Success = Create({
		Title = "Success",
		Description = "Configuration saved successfully.",
		Type = "Success",
	})

	local Warning = Create({
		Title = "Warning",
		Description = "Your session is about to expire.",
		Type = "Warning",
	})

	local ErrorNotification = Create({
		Title = "Error",
		Description = "Unable to load configuration.",
		Type = "Error",
	})

	WaitForLayout()

	-- 01
	Test("Visual root creation", function()
		assert(Info.Root ~= nil)
		assert(Info.Root:IsA("Frame"))
		assert(Info.Root.Name == "Notification")
		assert(Info.Root.Visible)
	end)

	-- 02
	Test("Correct manager parenting", function()
		for _, Object in Objects do
			assert(
				Object.Root.Parent == Manager.Container
			)
		end
	end)

	-- 03
	Test("Complete visual references", function()
		local Visual = Info._visuals

		assert(Visual.Root == Info.Root)
		assert(Visual.Stroke:IsA("UIStroke"))
		assert(Visual.Body:IsA("Frame"))
		assert(Visual.Icon:IsA("ImageLabel"))
		assert(Visual.Title:IsA("TextLabel"))
		assert(Visual.Description:IsA("TextLabel"))
		assert(Visual.CloseButton:IsA("TextButton"))
		assert(Visual.ProgressTrack:IsA("Frame"))
		assert(Visual.ProgressFill:IsA("Frame"))
		assert(Visual.Card:IsA("CanvasGroup"))
		assert(Visual.Card.Parent == Visual.Root)
	end)

	-- 04
	Test("Correct notification text", function()
		assert(
			Info._visuals.Title.Text
				== Info:GetTitle()
		)

		assert(
			Info._visuals.Description.Text
				== Info:GetDescription()
		)
	end)

	-- 05
	Test("Dark semantic icon colors", function()
		for _, Object in Objects do
			assert(
				Object._visuals.Icon.ImageColor3
					== Object:GetColor()
			)
		end
	end)

	-- 06
	Test("Semantic progress colors", function()
		for _, Object in Objects do
			assert(
				Object._visuals.ProgressFill.BackgroundColor3
					== Object:GetColor()
			)
		end
	end)

	-- 07
	Test("Icon asset rendering", function()
		for _, Object in Objects do
			local Data = Object:GetIconData()
			local Icon = Object._visuals.Icon

			assert(Data ~= nil)
			assert(Icon.Image == Data.Image)

			assert(
				Icon.ImageRectSize
					== Data.ImageRectSize
			)

			assert(
				Icon.ImageRectOffset
					== Data.ImageRectOffset
			)
		end
	end)

	-- 08
	Test("Automatic sizing", function()
		assert(
			Info.Root.AutomaticSize
				== Enum.AutomaticSize.Y
		)

		assert(Info.Root.AbsoluteSize.Y >= 60)

		assert(
			Info.Root.AbsoluteSize.X
				== Manager.Container.AbsoluteSize.X
		)
	end)

	-- 09
	Test("Progress indicator has valid size", function()
		for _, Object in Objects do
			local Size =
				Object._visuals.ProgressFill.Size

			assert(Size.X.Scale >= 0)
			assert(Size.X.Scale <= 1)
			assert(Size.X.Offset == 0)
			assert(Size.Y.Scale == 1)
			assert(Size.Y.Offset == 0)
		end
	end)

	-- 10
	Test("Persistent notification hides progress", function()
		local Object = Create({
			Title = "Persistent",
			Description = "Requires manual dismissal.",
			Duration = 0,
		})

		assert(Object:IsPersistent())
		assert(not Object._visuals.ProgressTrack.Visible)

		Object:Destroy()
	end)

	-- 11
	Test("Empty icon expands text area", function()
		local Object = Create({
			Title = "No Icon",
			Description = "Expanded text content.",
			Icon = "",
		})

		local Visual = Object._visuals

		assert(not Visual.IconBackground.Visible)

		assert(
			Visual.TextContent.Position
				== UDim2.fromOffset(0, 0)
		)

		assert(
			Visual.TextContent.Size
				== UDim2.new(1, -28, 0, 0)
		)

		Object:Destroy()
	end)

	-- 12
	Test("Invalid icon hides icon background", function()
		local Object = Create({
			Icon = "astralflow-invalid-icon-test",
		})

		assert(not Object._visuals.IconBackground.Visible)
		assert(Object._visuals.Icon.Image == "")

		Object:Destroy()
	end)

	-- 13
	Test("Empty description is hidden", function()
		local Object = Create({
			Title = "Title Only",
		})

		assert(not Object._visuals.Description.Visible)

		Object:Destroy()
	end)

	-- 14
	Test("Long description increases height", function()
		local Object = Create({
			Title = "Long Description",

			Description = string.rep(
				"This is a wrapped notification description. ",
				8
			),
		})

		WaitForLayout()

		assert(Object._visuals.Description.TextWrapped)

		assert(
			Object.Root.AbsoluteSize.Y
				> Info.Root.AbsoluteSize.Y
		)

		Object:Destroy()
	end)

	-- 15
	Test("Light theme visual propagation", function()
		for _, Object in {
			Info,
			Success,
			Warning,
			ErrorNotification,
			} do
			Object:_applyTheme(Light)

			local Visual = Object._visuals

			assert(
				Visual.Card.BackgroundColor3
					== Light.Surface
			)

			assert(
				Visual.Title.TextColor3
					== Light.Text
			)

			assert(
				Visual.Description.TextColor3
					== Light.Muted
			)

			assert(
				Visual.Stroke.Color
					== Light.Border
			)

			assert(
				Visual.Icon.ImageColor3
					== Object:GetColor()
			)
		end
	end)

	-- 16
	Test("Custom accent visual propagation", function()
		local Accent = Color3.fromRGB(80, 180, 255)

		local Palette = Theme.Resolve(
			"Dark",
			Accent
		)

		Info:_applyTheme(Palette)

		assert(
			Info._visuals.Icon.ImageColor3
				== Accent
		)

		assert(
			Info._visuals.ProgressFill.BackgroundColor3
				== Accent
		)

		Info:_applyTheme(Light)
	end)

	-- 17
	Test("Invalid visual parent rejected", function()
		local Result = pcall(function()
			Notification.new({}, Dark, Window.Gui)
		end)

		assert(not Result)
	end)

	-- 18
	Test("Data-only construction still supported", function()
		local Object = Notification.new({}, Dark)

		assert(Object.Root == nil)
		assert(Object._visuals == nil)
		assert(not Object:IsDestroyed())

		Object:Destroy()

		assert(Object:IsDestroyed())
	end)

	-- 19
	Test("Visual destruction", function()
		local Object = Create({
			Title = "Destroy Test",
		})

		local Root = Object.Root

		Object:Destroy()

		assert(Object:IsDestroyed())
		assert(Root.Parent == nil)
		assert(Object._visuals == nil)
		assert(#Object._connections == 0)
	end)

	-- 20
	Test("External root destruction", function()
		local Object = Create({
			Title = "External Destruction",
		})

		Object.Root:Destroy()

		WaitForLayout()

		assert(Object:IsDestroyed())
		assert(Object._visuals == nil)
		assert(#Object._connections == 0)
	end)

	-- 21
	Test("Repeated visual destruction", function()
		local Object = Create({})

		Object:Destroy()
		Object:Destroy()

		assert(Object:IsDestroyed())
	end)

	-- 22
	Test("Destroyed visual ignores theme updates", function()
		local Object = Create({
			Type = "Success",
		})

		Object:Destroy()
		Object:_applyTheme(Light)

		assert(Object:GetColor() == Dark.Success)
	end)

	for _, Object in Objects do
		Object:Destroy()
	end
	Window:Close()
end

local function RunAnimation(Context)
	local RS = game:GetService("ReplicatedStorage")
	local AstralFlow = RS:WaitForChild("AstralFlow")

	local Library = Context.Library

	local Notification = require(
		AstralFlow.Overlays.Notification
	)

	local Animation = require(
		AstralFlow.Utilities.Tween
	)

	local Theme = require(AstralFlow.Core.Theme)

	local Dark = Theme.Get("Dark")
	local Light = Theme.Get("Light")

	local Window = Library:CreateWindow({
		Title = "Notification Animation Test",
		Subtitle = "Stage 9.2.3",
		Theme = "Dark",
		Size = Vector2.new(680, 440),
	})

	local Manager = {Container = TestContainer(Window)}

	local Objects = {}
	Context:Defer(function()
		for _, Object in Objects do Object:Destroy() end
		Window:Close()
	end)

	local NextOrder = 0



	local function Create(Config)
		Config = table.clone(Config or {})

		if Config.Duration == nil then
			Config.Duration = 60
		end

		local Object = Notification.new(
			Config,
			Window:GetPalette(),
			Manager.Container
		)

		NextOrder += 1

		Object.Root.LayoutOrder = NextOrder

		table.insert(Objects, Object)

		return Object
	end

	local function Clear()
		for _, Object in Objects do
			Object:Destroy()
		end

		table.clear(Objects)
	end

	local function Test(Name, Callback)
		Context:Test("Animation / " .. Name, Callback)
		Clear()
	end

	local function WaitUntil(Condition, Timeout)
		local Deadline = os.clock() + (Timeout or 2)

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
	Test("Initial entering state", function()
		local Object = Create()

		assert(Object:GetState() == "Entering")
		assert(Object:IsEntering())
		assert(not Object:IsDismissing())
		assert(not Object:IsDestroyed())

		Clear()
	end)

	-- 02
	Test("Initial hidden visual properties", function()
		local Object = Create()
		local Card = Object._visuals.Card

		assert(Card.GroupTransparency == 1)

		assert(
			Card.Position
				== UDim2.new(1, 24, 0, 0)
		)

		Clear()
	end)

	-- 03
	Test("Entrance completes successfully", function()
		local Object = Create()

		WaitForVisible(Object)

		assert(Object:GetState() == "Visible")
		assert(not Object:IsEntering())
		assert(not Object:IsDestroyed())

		Clear()
	end)

	-- 04
	Test("Final entrance visual properties", function()
		local Object = Create()

		WaitForVisible(Object)

		local Card = Object._visuals.Card

		assert(Card.GroupTransparency == 0)

		assert(
			Card.Position
				== UDim2.fromOffset(0, 0)
		)

		assert(not Animation.IsAnimating(Card))

		Clear()
	end)

	-- 05
	Test("Stationary root during entrance", function()
		local Object = Create()

		task.wait()

		local Root = Object.Root
		local Position = Root.Position

		WaitForVisible(Object)

		assert(Root.Position == Position)

		Clear()
	end)

	-- 06
	Test("Animated dismissal starts", function()
		local Object = Create()

		WaitForVisible(Object)

		assert(Object:Dismiss() == true)
		assert(Object:IsDismissing())
		assert(not Object:IsDestroyed())
		assert(Object.Root.Parent == Manager.Container)

		Clear()
	end)

	-- 07
	Test("Dismissal completes destruction", function()
		local Object = Create()

		WaitForVisible(Object)

		local Root = Object.Root

		Object:Dismiss()

		WaitForDestroyed(Object)

		assert(Object:GetState() == "Destroyed")
		assert(Root.Parent == nil)

		Clear()
	end)

	-- 08
	Test("Repeated dismissal is rejected", function()
		local Object = Create()

		WaitForVisible(Object)

		assert(Object:Dismiss() == true)
		assert(Object:Dismiss() == false)
		assert(Object:Dismiss() == false)

		WaitForDestroyed(Object)

		Clear()
	end)

	-- 09
	Test("Dismissal interrupts entrance", function()
		local Object = Create()

		assert(Object:IsEntering())
		assert(Object:Dismiss() == true)
		assert(Object:IsDismissing())

		WaitForDestroyed(Object)

		task.wait(0.4)

		assert(Object:GetState() == "Destroyed")

		Clear()
	end)

	-- 10
	Test("Immediate destruction during entrance", function()
		local Object = Create()
		local Card = Object._visuals.Card

		Object:Destroy()

		assert(Object:IsDestroyed())
		assert(Object:GetState() == "Destroyed")
		assert(not Animation.IsAnimating(Card))
		assert(Object._animationTask == nil)

		Clear()
	end)

	-- 11
	Test("Immediate destruction during dismissal", function()
		local Object = Create()

		WaitForVisible(Object)

		local Card = Object._visuals.Card

		Object:Dismiss()
		Object:Destroy()

		assert(Object:IsDestroyed())
		assert(not Animation.IsAnimating(Card))
		assert(Object._animationTask == nil)

		Clear()
	end)

	-- 12
	Test("Destroyed notification rejects dismissal", function()
		local Object = Create()

		Object:Destroy()

		assert(Object:Dismiss() == false)

		Clear()
	end)

	-- 13
	Test("Data-only dismissal", function()
		local Object = Notification.new({}, Dark)

		assert(Object:GetState() == "Visible")
		assert(Object:Dismiss() == true)
		assert(Object:IsDestroyed())
		assert(Object:Dismiss() == false)
	end)

	-- 14
	Test("Theme update during entrance", function()
		local Object = Create({
			Type = "Success",
		})

		Object:_applyTheme(Light)

		assert(Object:IsEntering())

		WaitForVisible(Object)

		assert(
			Object._visuals.Card.BackgroundColor3
				== Light.Surface
		)

		assert(
			Object._visuals.Icon.ImageColor3
				== Light.Success
		)

		assert(
			Object._visuals.Card.GroupTransparency == 0
		)

		Clear()
	end)

	-- 15
	Test("Theme update during dismissal", function()
		local Object = Create()

		WaitForVisible(Object)

		Object:Dismiss()
		Object:_applyTheme(Light)

		assert(Object:IsDismissing())

		WaitForDestroyed(Object)

		Clear()
	end)

	-- 16
	Test("External destruction during entrance", function()
		local Object = Create()
		local Card = Object._visuals.Card

		Object.Root:Destroy()

		WaitForDestroyed(Object)

		assert(not Animation.IsAnimating(Card))
		assert(Object._animationTask == nil)

		Clear()
	end)

	-- 17
	Test("External destruction during dismissal", function()
		local Object = Create()

		WaitForVisible(Object)

		local Card = Object._visuals.Card

		Object:Dismiss()
		Object.Root:Destroy()

		WaitForDestroyed(Object)

		assert(not Animation.IsAnimating(Card))
		assert(Object._animationTask == nil)

		Clear()
	end)

	-- 18
	Test("Independent notification animations", function()
		local A = Create({
			Title = "A",
		})

		local B = Create({
			Title = "B",
		})

		A:Dismiss()

		WaitForDestroyed(A)
		WaitForVisible(B)

		assert(not B:IsDestroyed())

		Clear()
	end)

	-- 19
	Test("Close button disabled during dismissal", function()
		local Object = Create()

		WaitForVisible(Object)

		Object:Dismiss()

		assert(
			not Object._visuals.CloseButton.Interactable
		)

		assert(
			not Object._visuals.CloseButton.Selectable
		)

		WaitForDestroyed(Object)

		Clear()
	end)

	-- 20
	Test("Animation cleanup after dismissal", function()
		local Object = Create()

		WaitForVisible(Object)

		local Card = Object._visuals.Card

		Object:Dismiss()

		WaitForDestroyed(Object)

		assert(Object._animationTask == nil)
		assert(Object._visuals == nil)
		assert(#Object._connections == 0)
		assert(not Animation.IsAnimating(Card))

		Clear()
	end)

	-- 21
	Test("Persistent notification animates normally", function()
		local Object = Create({
			Duration = 0,
		})

		WaitForVisible(Object)

		assert(Object:IsPersistent())
		assert(not Object._visuals.ProgressTrack.Visible)

		Object:Dismiss()

		WaitForDestroyed(Object)

		Clear()
	end)

	-- 22
	Test("Rapid creation and dismissal", function()
		for Index = 1, 20 do
			local Object = Create({
				Title = "Stress Test " .. Index,
			})

			Object:Dismiss()
		end

		for _, Object in Objects do
			WaitForDestroyed(Object)

			assert(Object._animationTask == nil)
			assert(#Object._connections == 0)
		end

		Clear()
	end)

	-- 23
	Test("Window closure during entrance", function()
		local OtherWindow = Library:CreateWindow({
			Title = "Entrance Cleanup",
		})

		local Object = Notification.new(
			{},
			Dark,
			TestContainer(OtherWindow)
		)

		local Card = Object._visuals.Card

		OtherWindow:Close()

		WaitForDestroyed(Object)

		assert(not Animation.IsAnimating(Card))
		assert(Object._animationTask == nil)
	end)

	-- 24
	Test("Window closure during dismissal", function()
		local OtherWindow = Library:CreateWindow({
			Title = "Dismissal Cleanup",
		})

		local Object = Notification.new(
			{},
			Dark,
			TestContainer(OtherWindow)
		)

		WaitForVisible(Object)

		local Card = Object._visuals.Card

		Object:Dismiss()
		OtherWindow:Close()

		WaitForDestroyed(Object)

		assert(not Animation.IsAnimating(Card))
		assert(Object._animationTask == nil)
	end)
	Clear()
	Window:Close()
end

local function RunTimer(Context)
	local RS = game:GetService("ReplicatedStorage")
	local AstralFlow = RS:WaitForChild("AstralFlow")

	local Library = Context.Library

	local Notification = require(
		AstralFlow.Overlays.Notification
	)

	local Animation = require(
		AstralFlow.Utilities.Tween
	)

	local Theme = require(AstralFlow.Core.Theme)

	local Dark = Theme.Get("Dark")
	local Light = Theme.Get("Light")

	local Window = Library:CreateWindow({
		Title = "Notification Timer Test",
		Subtitle = "Stage 9.2.4",
		Theme = "Dark",
		Size = Vector2.new(680, 440),
	})

	local Manager = {Container = TestContainer(Window)}

	local Objects = {}
	Context:Defer(function()
		for _, Object in Objects do Object:Destroy() end
		Window:Close()
	end)
	local NextOrder = 0


	local function Create(Config)
		local Object = Notification.new(
			Config or {},
			Window:GetPalette(),
			Manager.Container
		)

		NextOrder += 1
		Object.Root.LayoutOrder = NextOrder

		table.insert(Objects, Object)

		return Object
	end

	local function Clear()
		for _, Object in Objects do
			Object:Destroy()
		end

		table.clear(Objects)
	end

	local function Test(Name, Callback)
		Context:Test("Timer / " .. Name, Callback)
		Clear()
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

	local function CheckTimerCleanup(Object)
		assert(not Object:IsTimerRunning())
		assert(Object._timerTask == nil)
		assert(Object._timerStartedAt == nil)
		assert(Object._timerDeadline == nil)
	end

	-- 01
	Test("Timer inactive during entrance", function()
		local Object = Create({
			Duration = 2,
		})

		assert(Object:IsEntering())
		assert(not Object:IsTimerRunning())
		assert(Object._timerTask == nil)
	end)

	-- 02
	Test("Full remaining time during entrance", function()
		local Object = Create({
			Duration = 5,
		})

		assert(Object:GetRemainingTime() == 5)
		assert(Object:GetProgress() == 1)
	end)

	-- 03
	Test("Timer starts after entrance", function()
		local Object = Create({
			Duration = 2,
		})

		WaitForVisible(Object)

		assert(Object:IsTimerRunning())
		assert(Object._timerTask ~= nil)
		assert(Object._timerStartedAt ~= nil)
		assert(Object._timerDeadline ~= nil)
	end)

	-- 04
	Test("Remaining time decreases", function()
		local Object = Create({
			Duration = 2,
		})

		WaitForVisible(Object)

		local Before = Object:GetRemainingTime()

		task.wait(0.25)

		local After = Object:GetRemainingTime()

		assert(After < Before)
		assert(After > 0)
	end)

	-- 05
	Test("Progress value decreases", function()
		local Object = Create({
			Duration = 2,
		})

		WaitForVisible(Object)

		local Before = Object:GetProgress()

		task.wait(0.25)

		local After = Object:GetProgress()

		assert(After < Before)
		assert(After > 0)
		assert(After <= 1)
	end)

	-- 06
	Test("Progress bar animates", function()
		local Object = Create({
			Duration = 2,
		})

		WaitForVisible(Object)

		local Fill = Object._visuals.ProgressFill

		assert(Animation.IsAnimating(Fill))

		local Before = Fill.Size.X.Scale

		task.wait(0.3)

		assert(Fill.Size.X.Scale < Before)
	end)

	-- 07
	Test("Progress matches remaining time", function()
		local Object = Create({
			Duration = 2,
		})

		WaitForVisible(Object)

		task.wait(0.4)

		local Expected = Object:GetProgress()
		local Actual =
			Object._visuals.ProgressFill.Size.X.Scale

		assert(
			math.abs(Expected - Actual) < 0.15,
			"Progress indicator is out of sync"
		)
	end)

	-- 08
	Test("Automatic dismissal and destruction", function()
		local Object = Create({
			Duration = 0.5,
		})

		local Root = Object.Root

		WaitForDestroyed(Object)

		assert(Object:GetState() == "Destroyed")
		assert(Root.Parent == nil)
	end)

	-- 09
	Test("Duration starts after entrance finishes", function()
		local StartedAt = os.clock()

		local Object = Create({
			Duration = 0.5,
		})

		WaitForDestroyed(Object)

		local Lifetime = os.clock() - StartedAt

		-- 0.30 entrance + 0.50 visible + 0.20 exit.

		assert(
			Lifetime >= 0.95,
			"Notification expired too early"
		)
	end)

	-- 10
	Test("Fractional duration expires correctly", function()
		local Object = Create({
			Duration = 0.25,
		})

		WaitForDestroyed(Object)

		assert(Object:IsDestroyed())
	end)

	-- 11
	Test("Very short duration expires safely", function()
		local Object = Create({
			Duration = 0.01,
		})

		WaitForDestroyed(Object)

		CheckTimerCleanup(Object)
	end)

	-- 12
	Test("Persistent notification has no timer", function()
		local Object = Create({
			Duration = 0,
		})

		WaitForVisible(Object)

		assert(Object:IsPersistent())
		assert(not Object:IsTimerRunning())
		assert(Object._timerTask == nil)
		assert(Object._timerDeadline == nil)
	end)

	-- 13
	Test("Persistent notification remains visible", function()
		local Object = Create({
			Duration = 0,
		})

		WaitForVisible(Object)

		task.wait(1)

		assert(Object:GetState() == "Visible")
		assert(not Object:IsDestroyed())
	end)

	-- 14
	Test("Persistent progress remains hidden", function()
		local Object = Create({
			Duration = 0,
		})

		WaitForVisible(Object)

		local Visual = Object._visuals

		assert(not Visual.ProgressTrack.Visible)

		assert(
			not Animation.IsAnimating(
				Visual.ProgressFill
			)
		)
	end)

	-- 15
	Test("Persistent remaining time and progress", function()
		local Object = Create({
			Duration = 0,
		})

		WaitForVisible(Object)

		assert(Object:GetRemainingTime() == math.huge)
		assert(Object:GetProgress() == 1)
	end)

	-- 16
	Test("Persistent notification can be dismissed", function()
		local Object = Create({
			Duration = 0,
		})

		WaitForVisible(Object)

		assert(Object:Dismiss())

		WaitForDestroyed(Object)

		CheckTimerCleanup(Object)
	end)

	-- 17
	Test("Manual dismissal cancels countdown", function()
		local Object = Create({
			Duration = 2,
		})

		WaitForVisible(Object)

		assert(Object:IsTimerRunning())

		Object:Dismiss()

		assert(Object:IsDismissing())

		CheckTimerCleanup(Object)

		WaitForDestroyed(Object)
	end)

	-- 18
	Test("Manual dismissal stops progress animation", function()
		local Object = Create({
			Duration = 2,
		})

		WaitForVisible(Object)

		local Fill = Object._visuals.ProgressFill

		task.wait(0.2)

		Object:Dismiss()

		assert(not Animation.IsAnimating(Fill))

		local Size = Fill.Size

		task.wait(0.05)

		assert(Fill.Size == Size)

		WaitForDestroyed(Object)
	end)

	-- 19
	Test("Dismissal during entrance never starts timer", function()
		local Object = Create({
			Duration = 2,
		})

		Object:Dismiss()

		WaitForDestroyed(Object)

		task.wait(0.35)

		CheckTimerCleanup(Object)
	end)

	-- 20
	Test("Immediate destruction cancels timer", function()
		local Object = Create({
			Duration = 2,
		})

		WaitForVisible(Object)

		local Fill = Object._visuals.ProgressFill

		Object:Destroy()

		CheckTimerCleanup(Object)

		assert(not Animation.IsAnimating(Fill))
	end)

	-- 21
	Test("External destruction cancels timer", function()
		local Object = Create({
			Duration = 2,
		})

		WaitForVisible(Object)

		local Fill = Object._visuals.ProgressFill

		Object.Root:Destroy()

		WaitForDestroyed(Object)

		CheckTimerCleanup(Object)

		assert(not Animation.IsAnimating(Fill))
	end)

	-- 22
	Test("Theme change preserves countdown", function()
		local Object = Create({
			Duration = 3,
			Type = "Success",
		})

		WaitForVisible(Object)

		task.wait(0.2)

		local Deadline = Object._timerDeadline
		local Timer = Object._timerTask
		local Before = Object:GetRemainingTime()

		Object:_applyTheme(Light)

		assert(Object._timerDeadline == Deadline)
		assert(Object._timerTask == Timer)

		assert(
			Object._visuals.ProgressFill.BackgroundColor3
				== Light.Success
		)

		task.wait(0.2)

		assert(Object:GetRemainingTime() < Before)
	end)

	-- 23
	Test("Accent change preserves progress animation", function()
		local Object = Create({
			Duration = 3,
			Type = "Info",
		})

		WaitForVisible(Object)

		local Fill = Object._visuals.ProgressFill
		local Deadline = Object._timerDeadline

		local Accent = Color3.fromRGB(80, 180, 255)

		Object:_applyTheme(
			Theme.Resolve("Dark", Accent)
		)

		assert(Fill.BackgroundColor3 == Accent)
		assert(Animation.IsAnimating(Fill))
		assert(Object._timerDeadline == Deadline)
	end)

	-- 24
	Test("Independent notification timers", function()
		local A = Create({
			Duration = 0.5,
		})

		local B = Create({
			Duration = 3,
		})

		WaitForDestroyed(A)

		assert(not B:IsDestroyed())
		assert(B:IsTimerRunning())
		assert(B:GetRemainingTime() > 0)
	end)

	-- 25
	Test("Dismissing one timer preserves another", function()
		local A = Create({
			Duration = 3,
		})

		local B = Create({
			Duration = 3,
		})

		WaitForVisible(A)
		WaitForVisible(B)

		local Deadline = B._timerDeadline

		A:Dismiss()

		assert(not A:IsTimerRunning())
		assert(B:IsTimerRunning())
		assert(B._timerDeadline == Deadline)
	end)

	-- 26
	Test("Data-only object does not expire", function()
		local Object = Notification.new({
			Duration = 0.1,
		}, Dark)

		task.wait(0.3)

		assert(not Object:IsDestroyed())
		assert(not Object:IsTimerRunning())
		assert(Object:GetRemainingTime() == 0.1)
		assert(Object:GetProgress() == 1)

		Object:Destroy()
	end)

	-- 27
	Test("Destroyed object reports zero progress", function()
		local Object = Create({
			Duration = 3,
		})

		WaitForVisible(Object)

		Object:Destroy()

		assert(Object:GetRemainingTime() == 0)
		assert(Object:GetProgress() == 0)

		CheckTimerCleanup(Object)
	end)

	-- 28
	Test("Automatic expiration cleans all resources", function()
		local Object = Create({
			Duration = 0.4,
		})

		local Card = Object._visuals.Card
		local Fill = Object._visuals.ProgressFill

		WaitForDestroyed(Object)

		CheckTimerCleanup(Object)

		assert(Object._animationTask == nil)
		assert(Object._visuals == nil)
		assert(#Object._connections == 0)

		assert(not Animation.IsAnimating(Card))
		assert(not Animation.IsAnimating(Fill))
	end)

	-- 29
	Test("Multiple simultaneous expirations", function()
		for Index = 1, 20 do
			Create({
				Title = "Timer Stress " .. Index,
				Duration = 0.3,
			})
		end

		for _, Object in Objects do
			WaitForDestroyed(Object)

			CheckTimerCleanup(Object)

			assert(#Object._connections == 0)
		end
	end)

	-- 30
	Test("Window closure cancels active timers", function()
		local OtherWindow = Library:CreateWindow({
			Title = "Timer Cleanup",
		})

		local Object = Notification.new(
			{
				Duration = 5,
			},
			Dark,
			TestContainer(OtherWindow)
		)

		table.insert(Objects, Object)

		WaitForVisible(Object)

		local Fill = Object._visuals.ProgressFill

		assert(Object:IsTimerRunning())

		OtherWindow:Close()

		WaitForDestroyed(Object)

		CheckTimerCleanup(Object)

		assert(not Animation.IsAnimating(Fill))
	end)
	Clear()
	Window:Close()
end

local function RunSetter(Context)
	local RS = game:GetService("ReplicatedStorage")
	local AstralFlow = RS:WaitForChild("AstralFlow")

	local Library = Context.Library

	local Notification = require(
		AstralFlow.Overlays.Notification
	)

	local Animation = require(
		AstralFlow.Utilities.Tween
	)

	local Theme = require(AstralFlow.Core.Theme)

	local Dark = Theme.Get("Dark")
	local Light = Theme.Get("Light")

	local Window = Library:CreateWindow({
		Title = "Notification Setter Test",
		Subtitle = "Stage 9.2.5",
		Theme = "Dark",
		Size = Vector2.new(680, 440),
	})

	local Manager = {Container = TestContainer(Window)}

	local Objects = {}
	Context:Defer(function()
		for _, Object in Objects do Object:Destroy() end
		Window:Close()
	end)
	local NextOrder = 0


	local function Create(Config, DataOnly)
		Config = table.clone(Config or {})

		if Config.Duration == nil then
			Config.Duration = 60
		end

		local Parent = nil

		if not DataOnly then
			Parent = Manager.Container
		end

		local Object = Notification.new(
			Config,
			Window:GetPalette(),
			Parent
		)

		if Object.Root then
			NextOrder += 1
			Object.Root.LayoutOrder = NextOrder
		end

		table.insert(Objects, Object)

		return Object
	end

	local function Clear()
		for _, Object in Objects do
			Object:Destroy()
		end

		table.clear(Objects)
	end

	local function Test(Name, Callback)
		Context:Test("Setter / " .. Name, Callback)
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

	local function WaitForLayout()
		for _ = 1, 5 do
			task.wait()
		end
	end

	local function CheckTimerInactive(Object)
		assert(not Object:IsTimerRunning())
		assert(Object._timerTask == nil)
		assert(Object._timerDeadline == nil)
		assert(Object._timerStartedAt == nil)
	end

	-- 01
	Test("SetTitle updates configuration", function()
		local Object = Create()

		assert(Object:SetTitle("Updated Title"))
		assert(Object:GetTitle() == "Updated Title")
		assert(Object:GetConfig().Title == "Updated Title")
	end)

	-- 02
	Test("SetTitle updates visual text", function()
		local Object = Create()

		Object:SetTitle("New Title")

		assert(
			Object._visuals.Title.Text == "New Title"
		)
	end)

	-- 03
	Test("SetDescription updates configuration", function()
		local Object = Create()

		assert(Object:SetDescription("Updated description"))

		assert(
			Object:GetDescription()
				== "Updated description"
		)
	end)

	-- 04
	Test("SetDescription updates visual text", function()
		local Object = Create()

		Object:SetDescription("New description")

		assert(
			Object._visuals.Description.Text
				== "New description"
		)

		assert(Object._visuals.Description.Visible)
	end)

	-- 05
	Test("Empty description hides label", function()
		local Object = Create({
			Description = "Original description",
		})

		assert(Object:SetDescription(""))

		assert(Object:GetDescription() == "")
		assert(not Object._visuals.Description.Visible)
	end)

	-- 06
	Test("Description can be restored", function()
		local Object = Create({
			Description = "",
		})

		assert(not Object._visuals.Description.Visible)

		Object:SetDescription("Restored")

		assert(Object._visuals.Description.Visible)
		assert(Object._visuals.Description.Text == "Restored")
	end)

	-- 07
	Test("Long description expands notification", function()
		local Object = Create({
			Description = "Short",
		})

		WaitForVisible(Object)
		WaitForLayout()

		local Before = Object.Root.AbsoluteSize.Y

		Object:SetDescription(
			string.rep("Long description text. ", 20)
		)

		WaitUntil(function()
			return Object.Root.AbsoluteSize.Y > Before
		end)
	end)

	-- 08
	Test("Short description shrinks notification", function()
		local Object = Create({
			Description =
				string.rep("Long description text. ", 20),
		})

		WaitForVisible(Object)
		WaitForLayout()

		local Before = Object.Root.AbsoluteSize.Y

		Object:SetDescription("Short")

		WaitUntil(function()
			return Object.Root.AbsoluteSize.Y < Before
		end)
	end)

	-- 09
	Test("SetType updates semantic configuration", function()
		local Object = Create()

		assert(Object:SetType("Success"))
		assert(Object:GetType() == "Success")
		assert(Object:GetColor() == Dark.Success)
	end)

	-- 10
	Test("SetType updates visual colors", function()
		local Object = Create()

		Object:SetType("Error")

		assert(
			Object._visuals.Icon.ImageColor3
				== Dark.Error
		)

		assert(
			Object._visuals.ProgressFill.BackgroundColor3
				== Dark.Error
		)

		assert(
			Object._visuals.IconBackground.BackgroundColor3
				== Dark.Surface:Lerp(Dark.Error, 0.14)
		)
	end)

	-- 11
	Test("All semantic types update correctly", function()
		local Object = Create()

		local Expected = {
			Info = Dark.Accent,
			Success = Dark.Success,
			Warning = Dark.Warning,
			Error = Dark.Error,
		}

		for Kind, Color in Expected do
			assert(Object:SetType(Kind))
			assert(Object:GetType() == Kind)
			assert(Object:GetColor() == Color)
		end
	end)

	-- 12
	Test("Default icon follows semantic type", function()
		local Object = Create()

		local Expected = {
			Info = "info",
			Success = "check-circle",
			Warning = "alert-triangle",
			Error = "x-circle",
		}

		for Kind, Icon in Expected do
			Object:SetType(Kind)

			assert(Object:GetIcon() == Icon)
			assert(Object:GetIconData() ~= nil)
		end
	end)

	-- 13
	Test("Custom icon survives type changes", function()
		local Object = Create({
			Icon = "star",
		})

		Object:SetType("Error")

		assert(Object:GetIcon() == "star")
		assert(Object._hasCustomIcon)
	end)

	-- 14
	Test("Explicit default icon remains custom", function()
		local Object = Create({
			Type = "Info",
			Icon = "info",
		})

		Object:SetType("Success")

		assert(Object:GetIcon() == "info")
		assert(Object._hasCustomIcon)
	end)

	-- 15
	Test("SetIcon updates icon configuration", function()
		local Object = Create()

		assert(Object:SetIcon("star"))
		assert(Object:GetIcon() == "star")
		assert(Object._hasCustomIcon)
	end)

	-- 16
	Test("SetIcon updates image properties", function()
		local Object = Create()

		Object:SetIcon("star")

		local Data = Object:GetIconData()
		local Icon = Object._visuals.Icon

		assert(Data ~= nil)
		assert(Icon.Image == Data.Image)
		assert(Icon.ImageRectSize == Data.ImageRectSize)
		assert(Icon.ImageRectOffset == Data.ImageRectOffset)
	end)

	-- 17
	Test("Empty icon hides icon and expands text", function()
		local Object = Create()

		Object:SetIcon("")

		local Visual = Object._visuals

		assert(Object:GetIcon() == "")
		assert(not Visual.IconBackground.Visible)

		assert(
			Visual.TextContent.Position
				== UDim2.fromOffset(0, 0)
		)

		assert(
			Visual.TextContent.Size
				== UDim2.new(1, -28, 0, 0)
		)
	end)

	-- 18
	Test("Hidden icon survives type changes", function()
		local Object = Create({
			Icon = "",
		})

		Object:SetType("Warning")

		assert(Object:GetIcon() == "")
		assert(not Object._visuals.IconBackground.Visible)
	end)

	-- 19
	Test("Nil icon restores semantic default", function()
		local Object = Create({
			Type = "Success",
			Icon = "star",
		})

		assert(Object:SetIcon(nil))

		assert(Object:GetIcon() == "check-circle")
		assert(not Object._hasCustomIcon)
		assert(Object._visuals.IconBackground.Visible)

		Object:SetType("Error")

		assert(Object:GetIcon() == "x-circle")
	end)

	-- 20
	Test("Unknown icon safely hides image", function()
		local Object = Create()

		Object:SetIcon("invalid-icon-123456")

		assert(Object:GetIconData() == nil)
		assert(Object._visuals.Icon.Image == "")
		assert(not Object._visuals.IconBackground.Visible)
	end)

	-- 21
	Test("Numeric asset icon resolves", function()
		local Object = Create()

		Object:SetIcon("123456789")

		local Data = Object:GetIconData()

		assert(Data ~= nil)
		assert(Data.Image == "rbxassetid://123456789")
	end)

	-- 22
	Test("Appearance setters preserve active timer", function()
		local Object = Create({
			Duration = 5,
		})

		WaitForVisible(Object)

		local Deadline = Object._timerDeadline
		local Timer = Object._timerTask
		local Version = Object._timerVersion

		Object:SetTitle("Updated")
		Object:SetDescription("Updated description")
		Object:SetType("Success")
		Object:SetIcon("star")

		assert(Object._timerDeadline == Deadline)
		assert(Object._timerTask == Timer)
		assert(Object._timerVersion == Version)
		assert(Object:IsTimerRunning())
	end)

	-- 23
	Test("SetDuration restarts active countdown", function()
		local Object = Create({
			Duration = 5,
		})

		WaitForVisible(Object)

		task.wait(0.2)

		assert(Object:SetDuration(10))

		assert(Object:GetDuration() == 10)
		assert(Object:GetRemainingTime() > 9.5)
		assert(Object:IsTimerRunning())
	end)

	-- 24
	Test("Timed notification becomes persistent", function()
		local Object = Create({
			Duration = 0.5,
		})

		WaitForVisible(Object)

		assert(Object:SetDuration(0))

		assert(Object:IsPersistent())
		assert(Object:GetRemainingTime() == math.huge)
		assert(not Object._visuals.ProgressTrack.Visible)

		CheckTimerInactive(Object)

		task.wait(0.8)

		assert(Object:GetState() == "Visible")
	end)

	-- 25
	Test("Persistent notification becomes timed", function()
		local Object = Create({
			Duration = 0,
		})

		WaitForVisible(Object)

		assert(Object:SetDuration(0.5))

		assert(not Object:IsPersistent())
		assert(Object:IsTimerRunning())
		assert(Object._visuals.ProgressTrack.Visible)

		WaitForDestroyed(Object)
	end)

	-- 26
	Test("Duration changes during entrance", function()
		local Object = Create({
			Duration = 5,
		})

		assert(Object:IsEntering())

		Object:SetDuration(0.5)

		assert(Object:IsEntering())
		assert(not Object:IsTimerRunning())
		assert(Object:GetRemainingTime() == 0.5)

		WaitForVisible(Object)

		assert(Object:IsTimerRunning())

		WaitForDestroyed(Object)
	end)

	-- 27
	Test("Persistent transition during entrance", function()
		local Object = Create({
			Duration = 0.3,
		})

		Object:SetDuration(0)

		WaitForVisible(Object)

		task.wait(0.6)

		assert(Object:IsPersistent())
		assert(not Object:IsDestroyed())

		CheckTimerInactive(Object)
	end)

	-- 28
	Test("ResetTimer restores full countdown", function()
		local Object = Create({
			Duration = 3,
		})

		WaitForVisible(Object)

		task.wait(0.3)

		local Before = Object:GetRemainingTime()

		assert(Object:ResetTimer())

		assert(Object:GetRemainingTime() > Before)
		assert(Object:GetProgress() > 0.95)
	end)

	-- 29
	Test("ResetTimer invalidates old expiration", function()
		local Object = Create({
			Duration = 1,
		})

		WaitForVisible(Object)

		task.wait(0.4)

		Object:ResetTimer()

		task.wait(0.7)

		assert(Object:GetState() == "Visible")

		WaitForDestroyed(Object)
	end)

	-- 30
	Test("ResetTimer on persistent notification", function()
		local Object = Create({
			Duration = 0,
		})

		WaitForVisible(Object)

		assert(Object:ResetTimer())

		assert(Object:IsPersistent())
		assert(Object:GetProgress() == 1)
		assert(not Object._visuals.ProgressTrack.Visible)

		CheckTimerInactive(Object)
	end)

	-- 31
	Test("Data-only setters work without visuals", function()
		local Object = Create({}, true)

		assert(Object:SetTitle("Data Only"))
		assert(Object:SetDescription("Updated"))
		assert(Object:SetType("Success"))
		assert(Object:SetIcon("star"))
		assert(Object:SetDuration(10))
		assert(Object:ResetTimer())

		assert(Object.Root == nil)
		assert(Object._visuals == nil)
		assert(Object:GetRemainingTime() == 10)
		assert(Object:GetProgress() == 1)

		CheckTimerInactive(Object)
	end)

	-- 32
	Test("Setters preserve entrance animation", function()
		local Object = Create()

		local Version = Object._animationVersion
		local Pending = Object._animationTask

		Object:SetTitle("Updated")
		Object:SetDescription("New description")
		Object:SetType("Warning")
		Object:SetIcon("star")
		Object:SetDuration(10)
		Object:ResetTimer()

		assert(Object:IsEntering())
		assert(Object._animationVersion == Version)
		assert(Object._animationTask == Pending)

		WaitForVisible(Object)
	end)

	-- 33
	Test("Invalid titles are rejected", function()
		local Object = Create()

		local Original = Object:GetTitle()

		for _, Value in {"", 123, false, {}} do
			ExpectError(function()
				Object:SetTitle(Value)
			end)
		end

		ExpectError(function()
			Object:SetTitle(nil)
		end)

		assert(Object:GetTitle() == Original)
	end)

	-- 34
	Test("Invalid descriptions are rejected", function()
		local Object = Create({
			Description = "Original",
		})

		for _, Value in {123, false, {}} do
			ExpectError(function()
				Object:SetDescription(Value)
			end)
		end

		ExpectError(function()
			Object:SetDescription(nil)
		end)

		assert(Object:GetDescription() == "Original")
	end)

	-- 35
	Test("Invalid types are rejected", function()
		local Object = Create()

		for _, Value in {
			"success",
			"Invalid",
			"",
			123,
			false,
			{},
			} do
			ExpectError(function()
				Object:SetType(Value)
			end)
		end

		ExpectError(function()
			Object:SetType(nil)
		end)

		assert(Object:GetType() == "Info")
	end)

	-- 36
	Test("Invalid durations preserve active timer", function()
		local Object = Create({
			Duration = 5,
		})

		WaitForVisible(Object)

		local Deadline = Object._timerDeadline
		local Timer = Object._timerTask

		for _, Value in {
			-1,
			math.huge,
			-math.huge,
			0 / 0,
			"5",
			false,
			{},
			} do
			ExpectError(function()
				Object:SetDuration(Value)
			end)
		end

		ExpectError(function()
			Object:SetDuration(nil)
		end)

		assert(Object:GetDuration() == 5)
		assert(Object._timerDeadline == Deadline)
		assert(Object._timerTask == Timer)
	end)

	-- 37
	Test("Invalid icons are rejected", function()
		local Object = Create()

		for _, Value in {123, false, {}} do
			ExpectError(function()
				Object:SetIcon(Value)
			end)
		end

		assert(Object:GetIcon() == "info")
		assert(not Object._hasCustomIcon)
	end)

	-- 38
	Test("Dismissing notification rejects setters", function()
		local Object = Create()

		WaitForVisible(Object)

		Object:Dismiss()

		assert(Object:SetTitle("Rejected") == false)
		assert(Object:SetDescription("Rejected") == false)
		assert(Object:SetType("Error") == false)
		assert(Object:SetIcon("star") == false)
		assert(Object:SetDuration(10) == false)
		assert(Object:ResetTimer() == false)

		assert(Object:IsDismissing())

		WaitForDestroyed(Object)
	end)

	-- 39
	Test("Destroyed notification rejects setters", function()
		local Object = Create()

		local Original = Object:GetConfig()

		Object:Destroy()

		assert(Object:SetTitle("Rejected") == false)
		assert(Object:SetDescription("Rejected") == false)
		assert(Object:SetType("Error") == false)
		assert(Object:SetIcon("star") == false)
		assert(Object:SetDuration(10) == false)
		assert(Object:ResetTimer() == false)

		local Current = Object:GetConfig()

		for Key, Value in Original do
			assert(Current[Key] == Value)
		end

		CheckTimerInactive(Object)
	end)

	-- 40
	Test("Dynamic updates preserve theme and cleanup", function()
		local Object = Create({
			Duration = 0,
		})

		WaitForVisible(Object)

		Object:_applyTheme(Light)

		Object:SetTitle("Download Complete")
		Object:SetDescription("Successfully downloaded.")
		Object:SetType("Success")
		Object:SetIcon(nil)
		Object:SetDuration(0.5)

		local Visual = Object._visuals
		local Card = Visual.Card
		local Fill = Visual.ProgressFill

		assert(Visual.Title.Text == "Download Complete")
		assert(Visual.Card.BackgroundColor3 == Light.Surface)
		assert(Visual.Icon.ImageColor3 == Light.Success)
		assert(Fill.BackgroundColor3 == Light.Success)

		WaitForDestroyed(Object)

		CheckTimerInactive(Object)

		assert(Object._animationTask == nil)
		assert(Object._visuals == nil)
		assert(#Object._connections == 0)
		assert(not Animation.IsAnimating(Card))
		assert(not Animation.IsAnimating(Fill))
	end)
	Clear()
	Window:Close()
end

return function(Context)
	RunObject(Context)
	RunVisual(Context)
	RunAnimation(Context)
	RunTimer(Context)
	RunSetter(Context)
end

