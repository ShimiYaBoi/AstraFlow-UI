--!strict
-- AstralFlow UI | Home/WelcomeBanner.lua
-- Local greeting and optional avatar; layout is measured, no provider tasks.

local TextService = game:GetService("TextService")
local UI = require(script.Parent.Parent.Utilities.Instance)
local Theme = require(script.Parent.Parent.Core.Theme)
local Configuration = require(script.Parent.Configuration)
local Icons = require(script.Parent.Parent.Utilities.Icons)
local Identity = require(script.Parent.Providers.Identity)

local WelcomeBanner = {}
WelcomeBanner.__index = WelcomeBanner

export type BannerObject = typeof(setmetatable({} :: {
    Root: Frame,
    _title: TextLabel,
    _greeting: TextLabel,
    _accent: Frame,
    _stroke: UIStroke,
    _avatar: Frame,
    _avatarStroke: UIStroke,
    _headshot: ImageLabel,
    _placeholder: ImageLabel,
    _hasPlaceholder: boolean,
    _showAvatar: boolean,
    _anonymous: boolean,
    _destroyed: boolean,
    _lastWidth: number?,
    _compact: boolean,
    _height: number,
}, WelcomeBanner))

local LEFT = 21
local RIGHT = 13
local INSET = 12
local GAP = 3
local MIN_TITLE = 25
local MIN_GREETING = 18

local function Label(Parent: Frame, Name: string, Text: string, Font: Enum.Font, Size: number, Color: Color3): TextLabel
    return UI.Create("TextLabel", {
        Name = Name,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = Text,
        Font = Font,
        TextSize = Size,
        TextColor3 = Color,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true,
        RichText = false,
    }, Parent) :: TextLabel
end

local function Height(LabelObject: TextLabel, Width: number, Minimum: number): number
    local Dimensions = TextService:GetTextSize(LabelObject.Text, LabelObject.TextSize, LabelObject.Font,
        Vector2.new(Width, 100000))
    return math.max(Minimum, math.ceil(Dimensions.Y) + 2)
end

-- Called by the dashboard whenever its real content width changes.
-- No Y scale is used, so the measured height does not depend on itself.
function WelcomeBanner:_layout(Width: number): number
    if self._destroyed then return 0 end
    local Available = math.floor(if Width > 0 then Width else 260)
    local Left = math.min(if self._compact then 20 else LEFT, math.max(0, Available - 1))
    local Right = math.min(if self._compact then 11 else RIGHT, math.max(0, Available - Left - 1))
    local InnerWidth = math.max(1, Available - Left - Right)
    local AvatarSize = if self._compact then 40 else 44
    local AvatarGap = 12
    -- Reclaim all text width when the avatar is disabled or the panel is
    -- exceptionally narrow. Ordinary phone widths still show the avatar.
    local HasAvatar = self._showAvatar and InnerWidth >= AvatarSize + AvatarGap + 90
    local TextLeft = Left + (if HasAvatar then AvatarSize + AvatarGap else 0)
    local ContentWidth = math.max(1, Available - TextLeft - Right)
    if self._lastWidth == Available then return self._height end
    self._lastWidth = Available
    local TitleHeight = Height(self._title, ContentWidth, MIN_TITLE)
    local HasGreeting = self._greeting.Text ~= ""
    local GreetingHeight = if HasGreeting then Height(self._greeting, ContentWidth, MIN_GREETING) else 0
    local TextHeight = TitleHeight + (if HasGreeting then GAP + GreetingHeight else 0)
    local InnerHeight = math.max(TextHeight, if HasAvatar then AvatarSize else 0)
    local TextTop = INSET + math.floor((InnerHeight - TextHeight) / 2)
    self._accent.Visible = Left >= 15
    self._avatar.Visible = HasAvatar
    self._avatar.Size = UDim2.fromOffset(AvatarSize, AvatarSize)
    self._avatar.Position = UDim2.fromOffset(Left, INSET + math.floor((InnerHeight - AvatarSize) / 2))
    self._title.Position = UDim2.fromOffset(TextLeft, TextTop)
    self._title.Size = UDim2.new(1, -TextLeft - Right, 0, TitleHeight)
    self._greeting.Position = UDim2.fromOffset(TextLeft, TextTop + TitleHeight + GAP)
    self._greeting.Size = UDim2.new(1, -TextLeft - Right, 0, GreetingHeight)
    self._greeting.Visible = HasGreeting
    local Total = INSET * 2 + InnerHeight
    self.Root.Size = UDim2.new(1, 0, 0, Total)
    self._height = Total
    return Total
end

function WelcomeBanner:_setText(Welcome: string, Greeting: string)
    if self._destroyed then return end
    self._title.Text = Welcome .. Identity.GetName(self._anonymous)
    self._greeting.Text = Greeting
    self._lastWidth = nil
end

function WelcomeBanner:_setCompact(Compact: boolean)
    if self._destroyed or self._compact == Compact then return end
    self._compact = Compact
    self._title.TextSize = if Compact then 20 else 21
    self._lastWidth = nil -- font and insets changed, even if width did not
end

function WelcomeBanner:_applyTheme(Palette: Theme.Palette)
    if self._destroyed then return end
    self.Root.BackgroundColor3 = Palette.Surface:Lerp(Palette.Accent, 0.09)
    self._stroke.Color = Palette.Border:Lerp(Palette.Accent, 0.20)
    self._accent.BackgroundColor3 = Palette.Accent
    self._title.TextColor3 = Palette.Text
    self._greeting.TextColor3 = Palette.Muted
    self._avatar.BackgroundColor3 = Palette.Input
    self._avatarStroke.Color = Palette.Border:Lerp(Palette.Accent, 0.35)
    self._placeholder.ImageColor3 = Palette.Accent
    -- Never tint the actual profile image with the theme accent.
    self._headshot.ImageColor3 = Color3.new(1, 1, 1)
end

function WelcomeBanner:_setAvatar(Image: string?)
    if self._destroyed then return end
    -- Defense in depth: even an unexpected result cannot populate an
    -- anonymous or avatar-disabled banner, not even in an invisible ImageLabel.
    local Actual = if self._showAvatar and not self._anonymous and Identity.IsImage(Image) then Image else nil
    self._headshot.Image = Actual or ""
    self._headshot.Visible = Actual ~= nil
    self._placeholder.Visible = Actual == nil and self._hasPlaceholder
end

function WelcomeBanner.new(Parent: Frame, Palette: Theme.Palette, Settings: Configuration.Settings): BannerObject
    local Root = UI.Create("Frame", {
        Name = "WelcomeBanner",
        Size = UDim2.new(1, 0, 0, 70),
        BackgroundColor3 = Palette.Surface,
        BorderSizePixel = 0,
        ClipsDescendants = true,
    }, Parent) :: Frame
    UI.Corner(Root, 9)
    local Stroke = UI.Stroke(Root, Palette.Border, 1, 0.15)
    local Accent = UI.Create("Frame", {
        Name = "Accent",
        Position = UDim2.fromOffset(10, INSET),
        Size = UDim2.new(0, 3, 1, -INSET * 2),
        BackgroundColor3 = Palette.Accent,
        BorderSizePixel = 0,
    }, Root) :: Frame
    UI.Corner(Accent, 2)
    local Avatar = UI.Create("Frame", {
        Name = "Avatar", BackgroundColor3 = Palette.Input, BorderSizePixel = 0,
        Size = UDim2.fromOffset(44, 44), ClipsDescendants = true, Visible = false,
    }, Root) :: Frame
    UI.Corner(Avatar, 999)
    local AvatarStroke = UI.Stroke(Avatar, Palette.Border, 1)
    local Headshot = UI.Create("ImageLabel", {
        Name = "Headshot", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
        BorderSizePixel = 0, Image = "", ScaleType = Enum.ScaleType.Crop, Visible = false,
    }, Avatar) :: ImageLabel
    UI.Corner(Headshot, 999)
    local Data = Icons.Get("user-round")
    local Placeholder = UI.Create("ImageLabel", {
        Name = "Placeholder", AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(24, 24),
        BackgroundTransparency = 1, BorderSizePixel = 0,
        Image = if Data then Data.Image else "",
        ImageRectSize = if Data then Data.ImageRectSize else Vector2.zero,
        ImageRectOffset = if Data then Data.ImageRectOffset else Vector2.zero,
        Visible = Data ~= nil, ImageColor3 = Palette.Accent,
    }, Avatar) :: ImageLabel
    local Title = Label(Root, "Welcome", Settings.Welcome .. Identity.GetName(Settings.Anonymous), Enum.Font.GothamBold, 21, Palette.Text)
    local Greeting = Label(Root, "Greeting", Settings.Greeting, Enum.Font.Gotham, 13, Palette.Muted)
    local Self = setmetatable({
        Root = Root, _title = Title, _greeting = Greeting,
        _accent = Accent, _stroke = Stroke, _destroyed = false,
        _avatar = Avatar, _avatarStroke = AvatarStroke, _headshot = Headshot,
        _placeholder = Placeholder, _hasPlaceholder = Data ~= nil,
        _showAvatar = Settings.ShowAvatar, _anonymous = Settings.Anonymous,
        _lastWidth = nil :: number?, _height = 0, _compact = false,
    }, WelcomeBanner)
    Self:_applyTheme(Palette)
    Self:_layout(Parent.AbsoluteSize.X)
    return Self
end

function WelcomeBanner:Destroy()
    if self._destroyed then return end
    self._destroyed = true
    self._headshot.Image = ""
    self._headshot.Visible = false
    self.Root:Destroy()
end

return WelcomeBanner
