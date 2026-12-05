--!strict
-- AstralFlow UI | Core/Window.lua
-- A Studio-compatible, self-contained window shell.
-- Navigation, components, and theme controllers are integrated in later milestones.

local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local UI = require(script.Parent.Parent.Utilities.Instance)


local Window = {}
Window.__index = Window

export type Config = {
	Title: string?,
	Subtitle: string?,
	Parent: Instance?,
	Size: Vector2?,
	MinSize: Vector2?,
	Accent: Color3?,
}

type WindowObject = typeof(setmetatable({} :: {
	Gui: ScreenGui,
	Root: Frame,
	Content: Frame,
	Sidebar: Frame,
	IsMinimized: boolean,
	IsMaximized: boolean,
	IsClosed: boolean,
	_connections: { RBXScriptConnection },
	_tweens: { Tween },
	_normalPosition: UDim2,
	_normalSize: UDim2,
	_minimumSize: Vector2,
	_maximumSize: Vector2,
	_collapsedHeight: number,
	_resizeHandle: TextButton,
	_minimizeButton: TextButton,
	_maximizeButton: TextButton,
	_titleBar: Frame,
	_title: TextLabel,
	_subtitle: TextLabel,
	_accent: Color3,
	_body: Frame,
}, Window))

local COLORS = {
	Background = Color3.fromRGB(17, 16, 25),
	Surface = Color3.fromRGB(23, 22, 34),
	Header = Color3.fromRGB(27, 25, 40),
	Border = Color3.fromRGB(56, 51, 78),
	Text = Color3.fromRGB(242, 240, 250),
	Muted = Color3.fromRGB(156, 150, 177),
	Accent = Color3.fromRGB(151, 105, 255),
	Hover = Color3.fromRGB(50, 45, 72),
}

local HEADER_HEIGHT = 54
local DEFAULT_SIZE = Vector2.new(680, 440)
local DEFAULT_MIN = Vector2.new(430, 300)
local ANIMATION = TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

local make = UI.Create
local corner = UI.Corner

local function border(parent: Instance, color: Color3)
	UI.Stroke(parent, color, 1, 0.24)
end

local function controlButton(parent: Instance, symbol: string, order: number): TextButton
	local button = make("TextButton", {
		Name = "WindowControl" .. order,
		LayoutOrder = order,
		Size = UDim2.fromOffset(30, 30),
		BackgroundColor3 = COLORS.Header,
		BackgroundTransparency = 1,
		Text = symbol,
		TextColor3 = COLORS.Muted,
		TextSize = 18,
		Font = Enum.Font.GothamMedium,
		AutoButtonColor = false,
		BorderSizePixel = 0,
		ZIndex = 12,
	}, parent) :: TextButton
	corner(button, 7)
	return button
end

local function clampToViewport(position: Vector2, size: Vector2, viewport: Vector2): Vector2
	return Vector2.new(
		math.clamp(position.X, 0, math.max(0, viewport.X - math.min(size.X, viewport.X))),
		math.clamp(position.Y, 0, math.max(0, viewport.Y - math.min(size.Y, viewport.Y)))
	)
end

function Window:_connect(signal: RBXScriptSignal, fn: (...any) -> ())
	table.insert(self._connections, signal:Connect(fn))
end

function Window:_tween(instance: Instance, properties: { [string]: any })
	local tween = TweenService:Create(instance, ANIMATION, properties)
	table.insert(self._tweens, tween)
	tween:Play()
	return tween
end

function Window:_viewport(): Vector2
	local camera = workspace.CurrentCamera
	if camera then
		return camera.ViewportSize
	end
	return Vector2.new(1280, 720)
end

function Window:_applyBounds()
	if self.IsClosed or self.IsMaximized then
		return
	end
	local viewport = self:_viewport()
	local targetSize = self.Root.AbsoluteSize
	local targetPos = Vector2.new(
		self.Root.Position.X.Offset,
		self.Root.Position.Y.Offset
	)
	local bounded = clampToViewport(targetPos, targetSize, viewport)
	self.Root.Position = UDim2.fromOffset(bounded.X, bounded.Y)
end

function Window:_rememberNormal()
	if not self.IsMaximized and not self.IsMinimized then
		self._normalPosition = self.Root.Position
		self._normalSize = self.Root.Size
	end
end

function Window:SetTitle(title: string)
	assert(type(title) == "string", "Window:SetTitle expects a string")
	if not self.IsClosed then
		self._title.Text = title
	end
end

function Window:SetAccent(accent: Color3)
	assert(typeof(accent) == "Color3", "Window:SetAccent expects a Color3")
	if self.IsClosed then
		return
	end
	self._accent = accent
	local stroke = self.Root:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = accent:Lerp(COLORS.Border, 0.7)
	end
end

function Window:Minimize()
	if self.IsClosed or self.IsMinimized then
		return
	end
	if self.IsMaximized then
		self:Restore()
	end
	self:_rememberNormal()
	self.IsMinimized = true
	self._body.Visible = false
	self._resizeHandle.Visible = false
	self._minimizeButton.Text = "+"
	self:_tween(self.Root, { Size = UDim2.fromOffset(self.Root.AbsoluteSize.X, self._collapsedHeight) })
end

function Window:Maximize()
	if self.IsClosed or self.IsMaximized then
		return
	end
	if self.IsMinimized then
		self:Restore()
	end
	self:_rememberNormal()
	self.IsMaximized = true
	self._maximizeButton.Text = "❐"
	self._resizeHandle.Visible = false
	local viewport = self:_viewport()
	self:_tween(self.Root, {
		Position = UDim2.fromOffset(12, 12),
		Size = UDim2.fromOffset(math.max(200, viewport.X - 24), math.max(HEADER_HEIGHT + 40, viewport.Y - 24)),
	})
end

function Window:Restore()
	if self.IsClosed or (not self.IsMinimized and not self.IsMaximized) then
		return
	end
	self.IsMinimized = false
	self.IsMaximized = false
	self._body.Visible = true
	self._resizeHandle.Visible = true
	self._minimizeButton.Text = "−"
	self._maximizeButton.Text = "□"
	self:_tween(self.Root, { Position = self._normalPosition, Size = self._normalSize })
end

function Window:Close()
	if self.IsClosed then
		return
	end
	self.IsClosed = true
	for _, connection in self._connections do
		connection:Disconnect()
	end
	table.clear(self._connections)
	for _, tween in self._tweens do
		tween:Cancel()
		tween:Destroy()
	end
	table.clear(self._tweens)
	self.Gui:Destroy()
end

Window.Destroy = Window.Close

function Window.new(config: Config): WindowObject
	config = config or {}
	local requestedParent = config.Parent
	if requestedParent == nil then
		requestedParent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	end
	assert(requestedParent:IsA("PlayerGui") or requestedParent:IsA("CoreGui"), "Window Parent must be PlayerGui or CoreGui")
	local minimum = config.MinSize or DEFAULT_MIN
	local size = config.Size or DEFAULT_SIZE
	size = Vector2.new(math.max(minimum.X, size.X), math.max(minimum.Y, size.Y))
	local viewport = if workspace.CurrentCamera then workspace.CurrentCamera.ViewportSize else Vector2.new(1280, 720)
	local centered = clampToViewport((viewport - size) / 2, size, viewport)
	local gui = make("ScreenGui", {
		Name = "AstralFlowUI",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 100,
	}, requestedParent) :: ScreenGui
	local root = make("Frame", {
		Name = "Window",
		AnchorPoint = Vector2.zero,
		Position = UDim2.fromOffset(centered.X, centered.Y),
		Size = UDim2.fromOffset(size.X, size.Y),
		BackgroundColor3 = COLORS.Background,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, gui) :: Frame
	corner(root, 12)
	border(root, config.Accent or COLORS.Border)

	local header = make("Frame", {
		Name = "TitleBar",
		BackgroundColor3 = COLORS.Header,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, HEADER_HEIGHT),
		Active = true,
		ZIndex = 10,
	}, root) :: Frame
	corner(header, 12)
	make("Frame", {
		Name = "FlatBottom",
		BackgroundColor3 = COLORS.Header,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 1, -12),
		Size = UDim2.new(1, 0, 0, 12),
		ZIndex = 10,
	}, header)
	local title = make("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		Text = config.Title or "AstralFlow UI",
		TextColor3 = COLORS.Text,
		TextSize = 16,
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(20, 8),
		Size = UDim2.new(1, -166, 0, 22),
		ZIndex = 11,
	}, header) :: TextLabel
	local subtitle = make("TextLabel", {
		Name = "Subtitle",
		BackgroundTransparency = 1,
		Text = config.Subtitle or "YOUR WORKSPACE",
		TextColor3 = COLORS.Muted,
		TextSize = 10,
		Font = Enum.Font.GothamMedium,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(20, 29),
		Size = UDim2.new(1, -166, 0, 14),
		ZIndex = 11,
	}, header) :: TextLabel
	local controls = make("Frame", {
		Name = "Controls",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -15, 0, HEADER_HEIGHT / 2),
		Size = UDim2.fromOffset(102, 30),
		ZIndex = 11,
	}, header) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, controls)
	local minimize = controlButton(controls, "−", 1)
	local maximize = controlButton(controls, "□", 2)
	local close = controlButton(controls, "×", 3)
	local body = make("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, HEADER_HEIGHT),
		Size = UDim2.new(1, 0, 1, -HEADER_HEIGHT),
	}, root) :: Frame
	local sidebar = make("Frame", {
		Name = "Sidebar",
		BackgroundColor3 = COLORS.Surface,
		BorderSizePixel = 0,
		Size = UDim2.new(0, 180, 1, 0),
	}, body) :: Frame
	make("Frame", {
		Name = "Separator",
		BackgroundColor3 = COLORS.Border,
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Position = UDim2.new(1, -1, 0, 0),
		Size = UDim2.new(0, 1, 1, 0),
	}, sidebar)
	local content = make("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(180, 0),
		Size = UDim2.new(1, -180, 1, 0),
		ClipsDescendants = true,
	}, body) :: Frame
	local grip = make("TextButton", {
		Name = "ResizeHandle",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -4, 1, -4),
		Size = UDim2.fromOffset(22, 22),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = "◢",
		TextColor3 = COLORS.Muted,
		TextSize = 18,
		ZIndex = 14,
	}, root) :: TextButton

	local self = setmetatable({
		Gui = gui,
		Root = root,
		Content = content,
		Sidebar = sidebar,
		IsMinimized = false,
		IsMaximized = false,
		IsClosed = false,
		_connections = {} :: { RBXScriptConnection },
		_tweens = {} :: { Tween },
		_normalPosition = root.Position,
		_normalSize = root.Size,
		_minimumSize = minimum,
		_maximumSize = size,
		_collapsedHeight = HEADER_HEIGHT,
		_resizeHandle = grip,
		_minimizeButton = minimize,
		_maximizeButton = maximize,
		_titleBar = header,
		_title = title,
		_subtitle = subtitle,
		_accent = config.Accent or COLORS.Accent,
		_body = body,
	}, Window)

	local dragStart: Vector2? = nil
	local dragPosition: Vector2? = nil
	local dragging = false
	local resizing = false
	local resizeStart: Vector2? = nil
	local resizeSize: Vector2? = nil

	self:_connect(header.InputBegan, function(input: InputObject)
		if self.IsClosed or self.IsMaximized then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true

			dragStart = if input.UserInputType == Enum.UserInputType.Touch
				then Vector2.new(input.Position.X, input.Position.Y)
				else UserInputService:GetMouseLocation()

			dragPosition = Vector2.new(
				root.Position.X.Offset,
				root.Position.Y.Offset
			)
		end
	end)

	self:_connect(grip.InputBegan, function(input: InputObject)
		if self.IsClosed or self.IsMinimized or self.IsMaximized then
			return
		end

		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then

			resizing = true

			resizeStart = if input.UserInputType == Enum.UserInputType.Touch
				then Vector2.new(input.Position.X, input.Position.Y)
				else UserInputService:GetMouseLocation()

			resizeSize = root.AbsoluteSize
		end
	end)

	self:_connect(UserInputService.InputChanged, function(input: InputObject)
		if self.IsClosed then return end
		if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
		local current = if input.UserInputType == Enum.UserInputType.Touch
			then Vector2.new(input.Position.X, input.Position.Y)
			else UserInputService:GetMouseLocation()
		if dragging and dragStart and dragPosition then
			local delta = current - Vector2.new(dragStart.X, dragStart.Y)
			local nextPos = clampToViewport(dragPosition + delta, root.AbsoluteSize, self:_viewport())
			root.Position = UDim2.fromOffset(nextPos.X, nextPos.Y)
			self:_rememberNormal()
		elseif resizing and resizeStart and resizeSize then
			local delta = current - Vector2.new(resizeStart.X, resizeStart.Y)
			local viewportNow = self:_viewport()
			local rootPosition = Vector2.new(
				root.Position.X.Offset,
				root.Position.Y.Offset
			)

			local maxSize = viewportNow - rootPosition
			local nextWidth = math.clamp(resizeSize.X + delta.X, math.min(minimum.X, maxSize.X), math.max(minimum.X, maxSize.X))
			local nextHeight = math.clamp(resizeSize.Y + delta.Y, math.min(minimum.Y, maxSize.Y), math.max(minimum.Y, maxSize.Y))
			root.Size = UDim2.fromOffset(nextWidth, nextHeight)
			self:_rememberNormal()
		end
	end)
	self:_connect(UserInputService.InputEnded, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
			resizing = false
			dragStart = nil
			resizeStart = nil
		end
	end)
	self:_connect(minimize.MouseButton1Click, function()
		if self.IsMinimized then self:Restore() else self:Minimize() end
	end)
	self:_connect(maximize.MouseButton1Click, function()
		if self.IsMaximized then self:Restore() else self:Maximize() end
	end)
	self:_connect(close.MouseButton1Click, function()
		self:Close()
	end)
	for _, button in { minimize, maximize, close } do
		self:_connect(button.MouseEnter, function()
			button.BackgroundTransparency = 0
			button.BackgroundColor3 = COLORS.Hover
			button.TextColor3 = COLORS.Text
		end)
		self:_connect(button.MouseLeave, function()
			button.BackgroundTransparency = 1
			button.TextColor3 = COLORS.Muted
		end)
	end
	return (self :: any) :: WindowObject
end

return Window
