--!strict
-- AstralFlow UI | Stage 10.5.6 — public API and lifecycle
local BaseComponent=require(script.Parent.BaseComponent)
local ValueModel=require(script.Parent.Parent.Core.ProgressBarValue)
local Theme=require(script.Parent.Parent.Core.Theme)
local UI=require(script.Parent.Parent.Utilities.Instance)
local Icons=require(script.Parent.Parent.Utilities.Icons)

local Animation=require(script.Parent.Parent.Utilities.Tween)

local ProgressBar={}
export type Config=ValueModel.Config
export type ProgressBarObject=BaseComponent.ComponentObject & {
    Description: string?, Icon: string?,
    GetValue: (ProgressBarObject)->number,
    GetDefault: (ProgressBarObject)->number,
    SetValue: (ProgressBarObject,number,boolean?)->boolean,
    Increment: (ProgressBarObject,number?,boolean?)->boolean,
    Decrement: (ProgressBarObject,number?,boolean?)->boolean,
    Reset: (ProgressBarObject,boolean?)->boolean,
    Complete: (ProgressBarObject,boolean?)->boolean,
    IsComplete: (ProgressBarObject)->boolean,
    GetRange: (ProgressBarObject)->(number,number),
    SetRange: (ProgressBarObject,number,number,boolean?)->boolean,
    GetProgress: (ProgressBarObject)->number,
    SetProgress: (ProgressBarObject,number,boolean?)->boolean,
    GetPercentage: (ProgressBarObject)->number,
    SetPercentage: (ProgressBarObject,number,boolean?)->boolean,
    SetDisplayMode: (ProgressBarObject,ValueModel.DisplayMode)->(),
    GetDisplayMode: (ProgressBarObject)->ValueModel.DisplayMode,
    SetSuffix: (ProgressBarObject,string)->(),
    SetPrecision: (ProgressBarObject,number)->(),
    SetAnimated: (ProgressBarObject,boolean)->(),
    SetAnimationDuration: (ProgressBarObject,number)->(),
    SetColor: (ProgressBarObject,Color3?)->(),
    GetColor: (ProgressBarObject)->Color3,
    SetIndeterminate: (ProgressBarObject,boolean)->(),
    IsIndeterminate: (ProgressBarObject)->boolean,
    SetName: (ProgressBarObject,string)->(),
    SetDescription: (ProgressBarObject,string?)->(),
    SetIcon: (ProgressBarObject,string?)->(),
    SetCallback: (ProgressBarObject,ValueModel.Callback?)->(),
}
function ProgressBar.new(Config: Config,Parent: Instance,Palette: Theme.Palette): ProgressBarObject
    ValueModel.ValidateConfig(Config)
    local Model=ValueModel.new(Config)
    local Callback=Config.Callback
    Model:SetCallback(nil)
    local Root=UI.Create("Frame",{Name=Config.Name.."ProgressBar",Size=UDim2.new(1,0,0,60),
        BackgroundColor3=Palette.Input,BorderSizePixel=0,ClipsDescendants=true},Parent) :: Frame
    UI.Corner(Root,7)
    local Stroke=UI.Stroke(Root,Palette.Border,1,.2)
    local Icon=UI.Create("ImageLabel",{Name="Icon",Position=UDim2.fromOffset(12,12),
        Size=UDim2.fromOffset(18,18),BackgroundTransparency=1,ScaleType=Enum.ScaleType.Fit,
        Visible=false,Active=false},Root) :: ImageLabel
    local Title=UI.Create("TextLabel",{Name="Title",Position=UDim2.fromOffset(12,10),
        Size=UDim2.new(1,-100,0,20),Text=Config.Name,Font=Enum.Font.GothamMedium,
        TextSize=13,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,
        BackgroundTransparency=1},Root) :: TextLabel
    local Description=UI.Create("TextLabel",{Name="Description",Position=UDim2.fromOffset(12,29),
        Size=UDim2.new(1,-100,0,18),Text=Config.Description or "",Font=Enum.Font.Gotham,
        TextSize=11,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,
        BackgroundTransparency=1},Root) :: TextLabel
    local Display=UI.Create("TextLabel",{Name="Display",AnchorPoint=Vector2.new(1,0),
        Position=UDim2.new(1,-12,0,10),Size=UDim2.new(.35,0,0,20),
        Text="",Font=Enum.Font.GothamMedium,TextSize=12,
        TextXAlignment=Enum.TextXAlignment.Right,TextTruncate=Enum.TextTruncate.AtEnd,
        BackgroundTransparency=1},Root) :: TextLabel
    local Track=UI.Create("Frame",{Name="Track",Position=UDim2.new(0,12,1,-20),
        Size=UDim2.new(1,-24,0,8),BackgroundColor3=Palette.Surface,BorderSizePixel=0,
        ClipsDescendants=true,Active=false},Root) :: Frame
    UI.Corner(Track,4)
    local Fill=UI.Create("Frame",{Name="Fill",Size=UDim2.new(0,0,1,0),
        BackgroundColor3=Palette.Accent,BorderSizePixel=0,Active=false},Track) :: Frame
    UI.Corner(Fill,4)
    local Segment=UI.Create("Frame",{Name="Indeterminate",Size=UDim2.fromScale(.3,1),
        Position=UDim2.fromScale(.35,0),BackgroundColor3=Palette.Accent,
        BorderSizePixel=0,Visible=false,Active=false},Track) :: Frame
    UI.Corner(Segment,4)
    local Object=BaseComponent.new(Config,"ProgressBar",Root,Palette) :: any
    Object.Description=Config.Description
    Object.Icon=Config.Icon
    local Animated=Config.Animated~=false
    local Duration=Config.AnimationDuration or .25
    local CustomColor=Config.Color
    local Indeterminate=Config.Indeterminate==true
    local function VisibleInTree(): boolean
        local A: Instance?=Root
        while A do
            if A:IsA("GuiObject") and not A.Visible then return false end
            if A:IsA("ScreenGui") and not A.Enabled then return false end
            A=A.Parent
        end
        return true
    end
    local function CanAnimate(): boolean
        return Animated and Duration>0 and Object:IsEnabled() and VisibleInTree()
    end
    local function Layout()
        local HasDescription=Object.Description~=nil and Object.Description~=""
        local Left=if Icon.Visible then 38 else 12
        Root.Size=UDim2.new(1,0,0,if HasDescription then 78 else 60)
        Title.Position=UDim2.fromOffset(Left,10)
        Title.Size=if Model:GetDisplayMode()=="None" then UDim2.new(1,-Left-12,0,20) else UDim2.new(.65,-Left-18,0,20)
        Description.Position=UDim2.fromOffset(Left,29)
        Description.Size=UDim2.new(1,-Left-12,0,18)
        Description.Visible=HasDescription
    end
    local function RefreshDisplay()
        Display.Text=if Indeterminate and Model:GetDisplayMode()~="None" then "Loading..." else Model:GetDisplayText()
        Display.Visible=Model:GetDisplayMode()~="None"
    end
    local function Snap()
        Animation.Cancel(Fill)
        Fill.Size=UDim2.fromScale(Model:GetProgress(),1)
        Fill.Visible=not Indeterminate and Model:GetProgress()>0
    end
    local function Refresh(Animate: boolean)
        RefreshDisplay()
        local Goal=UDim2.fromScale(Model:GetProgress(),1)
        if not Indeterminate and Animate and CanAnimate() and Fill.Size~=Goal then
            Fill.Visible=true
            Animation.Play(Fill,{Size=Goal},TweenInfo.new(Duration,Enum.EasingStyle.Quad,Enum.EasingDirection.Out))
        else
            Snap()
        end
    end
    local function UpdateSegment()
        if not Indeterminate then
            Animation.Cancel(Segment)
            Segment.Visible=false
            return
        end
        Segment.Visible=true
        if CanAnimate() then
            if not Animation.IsAnimating(Segment) then
                Segment.Position=UDim2.fromScale(-.3,0)
                Animation.Play(Segment,{Position=UDim2.fromScale(1,0)},
                    TweenInfo.new(1.4,Enum.EasingStyle.Linear,Enum.EasingDirection.Out,-1,false))
            end
        else
            Animation.Cancel(Segment)
            Segment.Position=UDim2.fromScale(.35,0)
        end
    end
    local function Style()
        local C=Object:GetPalette()
        local Enabled=Object:IsEnabled()
        Root.BackgroundColor3=C.Input
        Stroke.Color=C.Border
        Title.TextColor3=if Enabled then C.Text else C.Muted
        Description.TextColor3=C.Muted
        local Effective=CustomColor or C.Accent
        Icon.ImageColor3=if Enabled then Effective else C.Muted
        Display.TextColor3=if Enabled then Effective else C.Muted
        Track.BackgroundColor3=C.Surface
        Fill.BackgroundColor3=if Enabled then Effective else C.Muted
        Segment.BackgroundColor3=Fill.BackgroundColor3
    end
    local function Update(Silent: boolean?,Operation: (()->boolean)): boolean
        if Object:IsDestroyed() then return false end
        assert(Silent==nil or type(Silent)=="boolean","[AstralFlow] Silent must be a boolean")
        local Before=Model:GetValue()
        local PreviousProgress=Model:GetProgress()
        local Result=Operation()
        if Model:GetProgress()~=PreviousProgress then Refresh(true) else RefreshDisplay() end
        if Model:GetValue()~=Before and not Silent then Object:_invokeCallback(Callback,Model:GetValue()) end
        return Result
    end
    function Object:GetValue() return Model:GetValue() end
    function Object:GetDefault() return Model:GetDefault() end
    function Object:GetRange() return Model:GetRange() end
    function Object:GetProgress() return Model:GetProgress() end
    function Object:GetPercentage() return Model:GetPercentage() end
    function Object:IsComplete() return Model:IsComplete() end
    function Object:SetValue(V: number,Silent: boolean?) return Update(Silent,function() return Model:SetValue(V,true) end) end
    function Object:Increment(N: number?,Silent: boolean?) return Update(Silent,function() return Model:Increment(N,true) end) end
    function Object:Decrement(N: number?,Silent: boolean?) return Update(Silent,function() return Model:Decrement(N,true) end) end
    function Object:Reset(Silent: boolean?) return Update(Silent,function() return Model:Reset(true) end) end
    function Object:Complete(Silent: boolean?) return Update(Silent,function() return Model:Complete(true) end) end
    function Object:SetRange(A: number,B: number,Silent: boolean?) return Update(Silent,function() return Model:SetRange(A,B,true) end) end
    function Object:SetProgress(V: number,Silent: boolean?) return Update(Silent,function() return Model:SetProgress(V,true) end) end
    function Object:SetPercentage(V: number,Silent: boolean?) return Update(Silent,function() return Model:SetPercentage(V,true) end) end
    function Object:GetDisplayMode() return Model:GetDisplayMode() end
    function Object:SetDisplayMode(Value: ValueModel.DisplayMode)
        if self:IsDestroyed() then return end
        Model:SetDisplayMode(Value); RefreshDisplay(); Layout()
    end
    function Object:SetSuffix(Value: string)
        if self:IsDestroyed() then return end
        Model:SetSuffix(Value); RefreshDisplay()
    end
    function Object:SetPrecision(Value: number)
        if self:IsDestroyed() then return end
        Model:SetPrecision(Value); RefreshDisplay()
    end
    function Object:SetAnimated(Value: boolean)
        if self:IsDestroyed() then return end
        assert(type(Value)=="boolean","[AstralFlow] Invalid Animated")
        Animated=Value
        if not Animated then Snap() end
        UpdateSegment()
    end
    function Object:SetAnimationDuration(Value: number)
        if self:IsDestroyed() then return end
        assert(type(Value)=="number" and Value>=0 and Value<math.huge,"[AstralFlow] Invalid AnimationDuration")
        Duration=Value
        if Duration==0 then Snap() end
        UpdateSegment()
    end
    function Object:GetColor(): Color3 return CustomColor or self:GetPalette().Accent end
    function Object:SetColor(Value: Color3?)
        if self:IsDestroyed() then return end
        assert(Value==nil or (typeof(Value)=="Color3" and Value.R>=0 and Value.R<=1
            and Value.G>=0 and Value.G<=1 and Value.B>=0 and Value.B<=1),"[AstralFlow] Invalid Color")
        CustomColor=Value
        Style()
    end
    function Object:IsIndeterminate(): boolean return not self:IsDestroyed() and Indeterminate end
    function Object:SetIndeterminate(Value: boolean)
        if self:IsDestroyed() then return end
        assert(type(Value)=="boolean","[AstralFlow] Invalid Indeterminate")
        if Value==Indeterminate then return end
        Indeterminate=Value
        Refresh(false)
        UpdateSegment()
    end
    function Object:_isIndeterminateAnimating(): boolean
        return not self:IsDestroyed() and Animation.IsAnimating(Segment)
    end
    function Object:_isProgressAnimating(): boolean return not self:IsDestroyed() and Animation.IsAnimating(Fill) end
    function Object:SetVisible(Value: boolean)
        BaseComponent.SetVisible(self,Value)
        if not self:IsDestroyed() then
            if not Value then Snap() end
            UpdateSegment()
        end
    end
    function Object:SetName(Value: string)
        if self:IsDestroyed() then return end
        assert(type(Value)=="string" and #Value>0,"[AstralFlow] Invalid name")
        self.Name=Value; Root.Name=Value.."ProgressBar"; Title.Text=Value
    end
    function Object:SetDescription(Value: string?)
        if self:IsDestroyed() then return end
        assert(Value==nil or type(Value)=="string","[AstralFlow] Invalid description")
        self.Description=Value; Description.Text=Value or ""; Layout()
    end
    function Object:SetIcon(Value: string?)
        if self:IsDestroyed() then return end
        assert(Value==nil or type(Value)=="string","[AstralFlow] Invalid icon")
        self.Icon=Value
        local Data=Icons.Get(Value)
        Icon.Image=if Data then Data.Image else ""
        Icon.ImageRectSize=if Data then Data.ImageRectSize else Vector2.zero
        Icon.ImageRectOffset=if Data then Data.ImageRectOffset else Vector2.zero
        Icon.Visible=Data~=nil
        Layout()
    end
    function Object:SetCallback(Value: ValueModel.Callback?)
        if self:IsDestroyed() then return end
        assert(Value==nil or type(Value)=="function","[AstralFlow] Invalid Callback")
        Callback=Value
    end
    function Object:_dispose(DestroyRoot: boolean)
        if self:IsDestroyed() then return end
        Animation.Cancel(Segment)
        Callback=nil; Model:Destroy()
        BaseComponent._dispose(self,DestroyRoot)
    end
    Object:_setThemeHandler(Style)
    Object:_setEnabledHandler(function(Enabled: boolean)
        Style()
        if not Enabled then Snap() end
        UpdateSegment()
    end)
    Object:_trackConnection(Fill:GetPropertyChangedSignal("Size"):Connect(function()
        Fill.Visible=not Indeterminate and Fill.Size.X.Scale>0
    end))
    local A: Instance?=Root
    local function OnVisibility()
        if Object:IsDestroyed() then return end
        if not VisibleInTree() then Snap() end
        UpdateSegment()
    end
    while A do
        if A:IsA("GuiObject") then
            Object:_trackConnection(A:GetPropertyChangedSignal("Visible"):Connect(OnVisibility))
        elseif A:IsA("ScreenGui") then
            Object:_trackConnection(A:GetPropertyChangedSignal("Enabled"):Connect(OnVisibility))
        end
        A=A.Parent
    end
    Object:SetIcon(Config.Icon)
    Refresh(false)
    UpdateSegment()
    return Object :: ProgressBarObject
end
return ProgressBar
