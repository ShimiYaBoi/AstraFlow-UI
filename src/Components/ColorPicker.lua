--!strict
-- AstralFlow UI | Stage 10.4.6 — API and lifecycle integration
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Dialog = require(script.Parent.Parent.Overlays.Dialog)
local BaseComponent = require(script.Parent.BaseComponent)
local ValueModel = require(script.Parent.Parent.Core.ColorPickerValue)
local Theme = require(script.Parent.Parent.Core.Theme)
local UI = require(script.Parent.Parent.Utilities.Instance)
local Icons = require(script.Parent.Parent.Utilities.Icons)
local Animation = require(script.Parent.Parent.Utilities.Tween)
local TextEntry = require(script.Parent.Parent.Utilities.TextEntry)

local ColorPicker = {}
local InteractionManager=require(script.Parent.Parent.Core.InteractionManager)
export type Config = ValueModel.Config
export type ColorPickerObject = BaseComponent.ComponentObject & {
    Description: string?,
    Icon: string?,
    GetValue: (ColorPickerObject) -> Color3,
    GetDefault: (ColorPickerObject) -> Color3,
    SetValue: (ColorPickerObject, Color3, boolean?) -> boolean,
    Reset: (ColorPickerObject, boolean?) -> boolean,
    GetRGB: (ColorPickerObject) -> (number, number, number),
    SetRGB: (ColorPickerObject, number, number, number, boolean?) -> boolean,
    GetHSV: (ColorPickerObject) -> (number, number, number),
    SetHSV: (ColorPickerObject, number, number, number, boolean?) -> boolean,
    GetHex: (ColorPickerObject) -> string,
    SetHex: (ColorPickerObject, string, boolean?) -> boolean,
    Open: (ColorPickerObject) -> boolean,
    Close: (ColorPickerObject) -> boolean,
    Toggle: (ColorPickerObject) -> boolean,
    IsOpen: (ColorPickerObject) -> boolean,
    SetName: (ColorPickerObject, string) -> (),
    SetDescription: (ColorPickerObject, string?) -> (),
    SetIcon: (ColorPickerObject, string?) -> (),
    SetCallback: (ColorPickerObject, ValueModel.Callback?) -> (),
}

local PANEL_HEIGHT = 218
local function Text(Parent: Instance, Name: string, Caption: string, Pos: UDim2, Size: UDim2): TextLabel
    return UI.Create("TextLabel", {Name=Name, Text=Caption, Position=Pos, Size=Size,
        BackgroundTransparency=1, Font=Enum.Font.Gotham, TextSize=12,
        TextTruncate=Enum.TextTruncate.AtEnd}, Parent) :: TextLabel
end

function ColorPicker.new(Config: Config, Parent: Instance, Palette: Theme.Palette): ColorPickerObject
    ValueModel.ValidateConfig(Config)
    local Model = ValueModel.new(Config)
    local Callback = Config.Callback
    Model:SetCallback(nil)
    local Root = UI.Create("Frame", {Name=Config.Name.."ColorPicker", Size=UDim2.new(1,0,0,42),
        BackgroundColor3=Palette.Input, BorderSizePixel=0, ClipsDescendants=true}, Parent) :: Frame
    UI.Corner(Root,7)
    local Stroke = UI.Stroke(Root,Palette.Border,1,0.2)
    local Header = UI.Create("TextButton",{Name="Header",Size=UDim2.new(1,0,0,42),
        BackgroundTransparency=1,Text="",AutoButtonColor=false},Root) :: TextButton
    local Icon = UI.Create("ImageLabel",{Name="Icon",Position=UDim2.new(0,12,0.5,-9),
        Size=UDim2.fromOffset(18,18),BackgroundTransparency=1,Visible=false},Header) :: ImageLabel
    local Title = Text(Header,"Title",Config.Name,UDim2.fromOffset(12,0),UDim2.new(1,-104,1,0))
    Title.Font=Enum.Font.GothamMedium
    Title.TextSize=13
    Title.TextXAlignment=Enum.TextXAlignment.Left
    local Description=Text(Header,"Description",Config.Description or "",UDim2.fromOffset(12,29),UDim2.new(1,-104,0,18))
    Description.TextSize=11
    Description.TextXAlignment=Enum.TextXAlignment.Left
    local Preview=UI.Create("Frame",{Name="Preview",Position=UDim2.new(1,-72,0.5,-13),
        Size=UDim2.fromOffset(42,26),BorderSizePixel=0},Header) :: Frame
    UI.Corner(Preview,5)
    local PreviewStroke=UI.Stroke(Preview,Palette.Border,1,0)
    local Arrow=UI.Create("ImageLabel",{Name="Arrow",AnchorPoint=Vector2.new(.5,.5),
        Position=UDim2.new(1,-16,.5,0),Size=UDim2.fromOffset(16,16),
        BackgroundTransparency=1,ImageColor3=Palette.Muted,ScaleType=Enum.ScaleType.Fit,
        Active=false},Header) :: ImageLabel
    local ArrowData=Icons.Get("chevron-down")
    if ArrowData then
        Arrow.Image=ArrowData.Image
        Arrow.ImageRectSize=ArrowData.ImageRectSize
        Arrow.ImageRectOffset=ArrowData.ImageRectOffset
    end
    local Panel=UI.Create("Frame",{Name="Panel",Position=UDim2.fromOffset(0,42),
        Size=UDim2.new(1,0,0,PANEL_HEIGHT),BackgroundTransparency=1},Root) :: Frame
    local Divider=UI.Create("Frame",{Name="Divider",Position=UDim2.fromOffset(12,0),
        Size=UDim2.new(1,-24,0,1),BorderSizePixel=0},Panel) :: Frame
    local SV=UI.Create("Frame",{Name="SaturationValue",Position=UDim2.fromOffset(12,10),
        Size=UDim2.new(1,-52,0,132),BorderSizePixel=0,ClipsDescendants=true},Panel) :: Frame
    UI.Corner(SV,5)
    local White=UI.Create("Frame",{Name="SaturationGradient",Size=UDim2.fromScale(1,1),
        BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0},SV) :: Frame
    UI.Corner(White,5)
    UI.Create("UIGradient",{Transparency=NumberSequence.new(0,1)},White)
    local Black=UI.Create("Frame",{Name="ValueGradient",Size=UDim2.fromScale(1,1),
        BackgroundColor3=Color3.new(),BorderSizePixel=0},SV) :: Frame
    UI.Corner(Black,5)
    UI.Create("UIGradient",{Rotation=90,Transparency=NumberSequence.new(1,0)},Black)
    local Marker=UI.Create("Frame",{Name="Marker",AnchorPoint=Vector2.new(.5,.5),
        Size=UDim2.fromOffset(12,12),BackgroundTransparency=1,ZIndex=4},SV) :: Frame
    UI.Corner(Marker,6)
    UI.Stroke(Marker,Color3.new(1,1,1),2,0)
    local Hue=UI.Create("Frame",{Name="Hue",Position=UDim2.new(1,-32,0,10),
        Size=UDim2.fromOffset(20,132),BackgroundColor3=Color3.new(1,1,1),
        BorderSizePixel=0,ClipsDescendants=true},Panel) :: Frame
    UI.Corner(Hue,4)
    local Keys={}
    for I=0,6 do table.insert(Keys,ColorSequenceKeypoint.new(I/6,Color3.fromHSV(I/6,1,1))) end
    UI.Create("UIGradient",{Rotation=90,Color=ColorSequence.new(Keys)},Hue)
    local HueMarker=UI.Create("Frame",{Name="Marker",AnchorPoint=Vector2.new(.5,.5),
        Size=UDim2.new(1,-4,0,3),BackgroundColor3=Color3.new(1,1,1),
        BorderSizePixel=0,ZIndex=4,Active=false},Hue) :: Frame
    UI.Corner(HueMarker,1)
    UI.Stroke(HueMarker,Color3.new(0,0,0),1,.2)
    local function FieldBox(Name: string, Position: UDim2, Size: UDim2): TextBox
        local F=UI.Create("TextBox",{Name=Name,Position=Position,Size=Size,
            BackgroundColor3=Palette.Surface,TextColor3=Palette.Text,BorderSizePixel=0,
            Text="",Font=Enum.Font.Gotham,TextSize=12,ClearTextOnFocus=false,
            MultiLine=false,TextEditable=false,Selectable=false},Panel) :: TextBox
        UI.Corner(F,5)
        return F
    end
    local Fields: {TextBox}={}
    for I,Name in {"R","G","B"} do
        table.insert(Fields,FieldBox(Name,UDim2.new((I-1)/3,12-(I-1)*8,0,150),UDim2.new(1/3,-10,0,26)))
    end
    local Hex=FieldBox("Hex",UDim2.fromOffset(12,182),UDim2.new(1,-92,0,26))
    local AllFields={Fields[1],Fields[2],Fields[3],Hex}
    local Reset=UI.Create("TextButton",{Name="Reset",Text="Reset",Font=Enum.Font.GothamMedium,
        TextSize=12,Position=UDim2.new(1,-74,0,182),Size=UDim2.fromOffset(62,26),
        BorderSizePixel=0,AutoButtonColor=false},Panel) :: TextButton
    UI.Corner(Reset,5)
    local Object=BaseComponent.new(Config,"ColorPicker",Root,Palette) :: any
    Object.Description=Config.Description
    Object.Icon=Config.Icon
    local Opened=false
    local Editing: TextBox?=nil
    local function RestoreField(F: TextBox)
        local R,G,B=Model:GetRGB()
        local Values={R=R,G=G,B=B}
        F.Text=if F==Hex then Model:GetHex() else F.Name..": "..tostring(Values[F.Name])
    end
    local function CancelEdit()
        local F=Editing
        Editing=nil
        if F then
            RestoreField(F)
            if F:IsFocused() then F:ReleaseFocus(false) end
        end
        -- Deferred Focused signals must not leave a hidden TextBox focused.
        for _,Box in AllFields do
            if Box:IsFocused() then Box:ReleaseFocus(false) end
        end
    end
    local HeaderHeight=42
    type DragKind = "SV" | "Hue"
    local Drag: {Kind: DragKind, Owner: any, Touch: boolean}? = nil
    local function CancelDrag(): boolean
        if not Drag then return false end
        Drag=nil
        InteractionManager.Release(Object)
        return true
    end
    local CompactHost = UI.CompactHost(Parent)
    local function Layout(Animated: boolean)
        local Compact = CompactHost ~= nil and CompactHost:GetAttribute("AstralFlowCompact") == true
        local HasDescription=Object.Description~=nil and Object.Description~=""
        HeaderHeight=if HasDescription then 58 else (if Compact then 48 else 42)
        local PanelHeight=if Compact then 254 else PANEL_HEIGHT
        Panel.Size=UDim2.new(1,0,0,PanelHeight)
        SV.Size=UDim2.new(1,if Compact then -76 else -52,0,132)
        Hue.Position=UDim2.new(1,if Compact then -56 else -32,0,10)
        Hue.Size=UDim2.fromOffset(if Compact then 44 else 20,132)
        for _,F in Fields do F.Size=UDim2.new(1/3,-10,0,if Compact then 44 else 26) end
        Hex.Position=UDim2.fromOffset(12,if Compact then 200 else 182)
        Hex.Size=UDim2.new(1,-92,0,if Compact then 44 else 26)
        Reset.Position=UDim2.new(1,-74,0,if Compact then 200 else 182)
        Reset.Size=UDim2.fromOffset(62,if Compact then 44 else 26)
        Header.Size=UDim2.new(1,0,0,HeaderHeight)
        Panel.Position=UDim2.fromOffset(0,HeaderHeight)
        local Left=if Icon.Visible then 38 else 12
        Title.Position=UDim2.fromOffset(Left,if HasDescription then 10 else 0)
        Title.Size=UDim2.new(1,-Left-82,0,if HasDescription then 18 else HeaderHeight)
        Description.Position=UDim2.fromOffset(Left,29)
        Description.Size=UDim2.new(1,-Left-82,0,18)
        Description.Visible=HasDescription
        local Size=UDim2.new(1,0,0,HeaderHeight+(if Opened then PanelHeight else 0))
        Animation.Cancel(Root)
        if Animated then Animation.Play(Root,{Size=Size},"Normal") else Root.Size=Size end
        Arrow.Rotation=if Opened then 180 else 0
        -- Keep the panel mounted for the closing animation; clipping hides it.
        if not Opened then CancelDrag(); CancelEdit() end
        Panel.Interactable=Opened and Object:IsEnabled()
        Reset.Selectable=Opened and Object:IsEnabled()
        for _,F in AllFields do
            F.TextEditable=Opened and Object:IsEnabled()
            F.Interactable=F.TextEditable
            F.Selectable=F.TextEditable
        end
    end
    local function Refresh()
        local H,S,V=Model:GetHSV()
        Preview.BackgroundColor3=Model:GetValue()
        SV.BackgroundColor3=Color3.fromHSV(H,1,1)
        Marker.Position=UDim2.fromScale(S,1-V)
        HueMarker.Position=UDim2.fromScale(.5,H)
        for _,F in AllFields do if F~=Editing then RestoreField(F) end end
    end
    local function Style()
        local C=Object:GetPalette()
        local Enabled=Object:IsEnabled()
        Root.BackgroundColor3=C.Input
        Stroke.Color=C.Border
        PreviewStroke.Color=C.Border
        Title.TextColor3=if Enabled then C.Text else C.Muted
        Description.TextColor3=C.Muted
        Icon.ImageColor3=if Enabled then C.Accent else C.Muted
        Arrow.ImageColor3=C.Muted
        Divider.BackgroundColor3=C.Border
        for _,F in Fields do F.BackgroundColor3=C.Surface; F.TextColor3=C.Text end
        Hex.BackgroundColor3=C.Surface; Hex.TextColor3=C.Text
        Reset.BackgroundColor3=C.Surface; Reset.TextColor3=C.Text
        Header.Interactable=Enabled
        Header.Selectable=Enabled
    end
    local function CanOpen(): boolean
        local A: Instance?=Root
        while A do
            if A:IsA("GuiObject") and not A.Visible then return false end
            if A:IsA("ScreenGui") and not A.Enabled then return false end
            A=A.Parent
        end
        return true
    end
    local function Changed(Result: boolean, Silent: boolean?): boolean
        Refresh()
        if Result and not Silent then Object:_invokeCallback(Callback,Model:GetValue()) end
        return Result
    end
    function Object:GetValue() return Model:GetValue() end
    function Object:GetDefault() return Model:GetDefault() end
    function Object:GetRGB() return Model:GetRGB() end
    function Object:GetHSV() return Model:GetHSV() end
    function Object:GetHex() return Model:GetHex() end
    local function ValidateSilent(Silent: boolean?)
        assert(Silent==nil or type(Silent)=="boolean","[AstralFlow] Invalid Silent")
    end
    function Object:SetValue(Value: Color3,Silent: boolean?)
        if self:IsDestroyed() then return false end
        ValidateSilent(Silent)
        return Changed(Model:SetValue(Value,true),Silent)
    end
    function Object:SetRGB(R: number,G: number,B: number,Silent: boolean?)
        if self:IsDestroyed() then return false end
        ValidateSilent(Silent)
        return Changed(Model:SetRGB(R,G,B,true),Silent)
    end
    function Object:SetHSV(H: number,S: number,V: number,Silent: boolean?)
        if self:IsDestroyed() then return false end
        ValidateSilent(Silent)
        return Changed(Model:SetHSV(H,S,V,true),Silent)
    end
    function Object:SetHex(Value: string,Silent: boolean?)
        if self:IsDestroyed() then return false end
        ValidateSilent(Silent)
        return Changed(Model:SetHex(Value,true),Silent)
    end
    function Object:Reset(Silent: boolean?)
        if self:IsDestroyed() then return false end
        ValidateSilent(Silent)
        return Changed(Model:Reset(true),Silent)
    end
    local function CanEdit(): boolean
        return not Object:IsDestroyed() and Opened and Object:IsEnabled()
            and CanOpen() and not Dialog._hasMountedModal()
    end
    -- Internal edit seams used by both FocusLost and regression tests.
    function Object:_commitColorField(Name: string, TextValue: string): boolean
        if not CanEdit() then return false end
        local Value=string.match(TextValue,"^%s*(.-)%s*$") or ""
        if Name=="Hex" then
            if not string.match(Value,"^#?%x%x%x%x%x%x$") then Refresh(); return false end
            local Normalized="#"..string.upper(string.gsub(Value,"^#",""))
            if Normalized==Model:GetHex() then Refresh(); return false end
            return Object:SetHex(Value)
        end
        if Name~="R" and Name~="G" and Name~="B" then return false end
        if not string.match(Value,"^%d+$") then Refresh(); return false end
        local N=tonumber(Value)
        if not N or N>255 then Refresh(); return false end
        local R,G,B=Model:GetRGB()
        local Color=Model:GetValue()
        if (Name=="R" and R==N) or (Name=="G" and G==N) or (Name=="B" and B==N) then
            Refresh(); return false
        end
        -- Preserve full-precision values in the two untouched channels.
        return Object:SetValue(Color3.new(if Name=="R" then N/255 else Color.R,
            if Name=="G" then N/255 else Color.G,if Name=="B" then N/255 else Color.B))
    end
    function Object:_isColorEditing(): boolean return Editing~=nil end
    -- Internal interaction seams shared by real input and regression tests.
    local function CanDrag(): boolean
        return not Object:IsDestroyed() and Opened and Object:IsEnabled()
            and CanOpen() and not Dialog._hasMountedModal()
    end
    local function ApplyPointer(Kind: DragKind, Position: Vector2): boolean
        local Target=if Kind=="SV" then SV else Hue
        local Size=Target.AbsoluteSize
        if Size.X<=0 or Size.Y<=0 then return false end
        local X=math.clamp((Position.X-Target.AbsolutePosition.X)/Size.X,0,1)
        local Y=math.clamp((Position.Y-Target.AbsolutePosition.Y)/Size.Y,0,1)
        local H,S,V=Model:GetHSV()
        if Kind=="SV" then Object:SetHSV(H,X,1-Y) else Object:SetHSV(Y,S,V) end
        return true
    end
    function Object:_beginColorDrag(Kind: DragKind, Owner: any, Touch: boolean, Position: Vector2): boolean
        if Drag or InteractionManager.IsBusy() or not CanDrag() or (Kind~="SV" and Kind~="Hue") then return false end
        local Target=if Kind=="SV" then SV else Hue
        if Target.AbsoluteSize.X<=0 or Target.AbsoluteSize.Y<=0 then return false end
        if Editing then
            local F=Editing
            local Draft=F.Text
            CancelEdit()
            Object:_commitColorField(F.Name,Draft)
            if not CanDrag() or InteractionManager.IsBusy() then return false end
        end
        if not InteractionManager.Claim(Object,Owner,Touch,function() CancelDrag() end,CanDrag) then return false end
        Drag={Kind=Kind,Owner=Owner,Touch=Touch}
        -- Preserve mouse behavior: both mouse and touch color gestures
        -- lock the containing scroll frames until their lease ends.
        if not InteractionManager.LockScrolling(Object,Root) then
            CancelDrag()
            return false
        end
        ApplyPointer(Kind,Position)
        return true
    end
    function Object:_moveColorDrag(Owner: any, IsMouseMovement: boolean, Position: Vector2): boolean
        if not Drag then return false end
        if not CanDrag() then CancelDrag(); return false end
        if not InteractionManager.MatchesMove(Object,Owner,IsMouseMovement) then return false end
        return ApplyPointer(Drag.Kind,Position)
    end
    function Object:_endColorDrag(Owner: any, IsMouseRelease: boolean): boolean
        if not Drag then return false end
        if not InteractionManager.MatchesEnd(Object,Owner,IsMouseRelease) then return false end
        return CancelDrag()
    end
    function Object:_isColorDragging(): boolean return Drag~=nil end
    function Object:IsOpen() return not self:IsDestroyed() and Opened end
    function Object:Open()
        if self:IsDestroyed() or not CanOpen() or not self:IsEnabled() or Opened or Dialog._hasMountedModal() then return false end
        Opened=true; Layout(true); return true
    end
    function Object:Close()
        if not self:IsOpen() then return false end
        Opened=false; Layout(true); return true
    end
    function Object:Toggle() if Opened then return self:Close() else return self:Open() end end
    function Object:SetName(Name: string)
        if self:IsDestroyed() then return end
        assert(type(Name)=="string" and #Name>0,"[AstralFlow] Invalid name")
        self.Name=Name; Root.Name=Name.."ColorPicker"; Title.Text=Name
    end
    function Object:SetDescription(Value: string?)
        if self:IsDestroyed() then return end
        assert(Value==nil or type(Value)=="string","[AstralFlow] Invalid description")
        self.Description=Value; Description.Text=Value or ""; Layout(false)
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
        Layout(false)
    end
    function Object:SetCallback(Value: ValueModel.Callback?)
        if self:IsDestroyed() then return end
        assert(Value==nil or type(Value)=="function","[AstralFlow] Invalid Callback")
        Callback=Value
    end
    function Object:SetVisible(Visible: boolean)
        BaseComponent.SetVisible(self,Visible)
        if not self:IsDestroyed() and not Visible then Opened=false; Layout(false) end
    end
    function Object:_dispose(DestroyRoot: boolean)
        if self:IsDestroyed() then return end
        Opened=false; CancelDrag(); CancelEdit(); Callback=nil; Model:Destroy()
        BaseComponent._dispose(self,DestroyRoot)
    end
    Object:_setThemeHandler(Style)
    Object:_setEnabledHandler(function(Enabled: boolean)
        if not Enabled then Opened=false end
        Layout(false); Style()
    end)
    Object:_trackConnection(Header.Activated:Connect(function()
        if not Dialog._hasMountedModal() then Object:Toggle() end
    end))
    Object:_trackConnection(Reset.Activated:Connect(function()
        if CanEdit() then Object:Reset() end
    end))
    for _,F in AllFields do
        Object:_trackConnection(F.Focused:Connect(function()
            if not F:IsFocused() then return end
            if not CanEdit() then F:ReleaseFocus(false); return end
            CancelDrag()
            if Editing and Editing~=F then RestoreField(Editing) end
            Editing=F
            if F~=Hex then
                local R,G,B=Model:GetRGB()
                F.Text=tostring(({R=R,G=G,B=B})[F.Name])
            end
        end))
        Object:_trackConnection(F.FocusLost:Connect(function()
            if Editing~=F then return end
            Editing=nil
            local Draft=F.Text
            if CanEdit() then Object:_commitColorField(F.Name,Draft) end
            if not Object:IsDestroyed() then RestoreField(F) end
        end))
        TextEntry.Watch(F,CanEdit,CancelEdit,function(Connection)
            Object:_trackConnection(Connection)
        end)
    end
    local function Point(Input: InputObject): Vector2
        return Vector2.new(Input.Position.X,Input.Position.Y)
    end
    local function Begin(Kind: DragKind, Input: InputObject)
        local T=Input.UserInputType
        if T==Enum.UserInputType.MouseButton1 or T==Enum.UserInputType.Touch then
            Object:_beginColorDrag(Kind,Input,T==Enum.UserInputType.Touch,Point(Input))
        end
    end
    local function Hitbox(Target: Frame, Kind: DragKind)
        local Hit=UI.Create("TextButton",{Name="DragHitbox",Size=UDim2.fromScale(1,1),
            BackgroundTransparency=1,Text="",AutoButtonColor=false,ZIndex=5,
            Active=true,Selectable=false},Target) :: TextButton
        Object:_trackConnection(Hit.InputBegan:Connect(function(Input) Begin(Kind,Input) end))
    end
    Hitbox(SV,"SV")
    Hitbox(Hue,"Hue")
    Object:_trackConnection(UserInputService.InputChanged:Connect(function(Input)
        if Input.UserInputType==Enum.UserInputType.MouseMovement or Input.UserInputType==Enum.UserInputType.Touch then
            Object:_moveColorDrag(Input,Input.UserInputType==Enum.UserInputType.MouseMovement,Point(Input))
        end
    end))
    Object:_trackConnection(UserInputService.InputEnded:Connect(function(Input)
        Object:_endColorDrag(Input,Input.UserInputType==Enum.UserInputType.MouseButton1)
    end))
    Object:_trackConnection(UserInputService.WindowFocusReleased:Connect(function() CancelEdit() end))
    Object:_trackConnection(RunService.Heartbeat:Connect(function()
        if Editing and not CanEdit() then CancelEdit() end
    end))
    local A: Instance?=Root
    local function VisibilityChanged()
        if not CanOpen() and Opened then Opened=false; Layout(false) end
    end
    while A do
        if A:IsA("GuiObject") then
            Object:_trackConnection(A:GetPropertyChangedSignal("Visible"):Connect(VisibilityChanged))
        elseif A:IsA("ScreenGui") then
            Object:_trackConnection(A:GetPropertyChangedSignal("Enabled"):Connect(VisibilityChanged))
        end
        A=A.Parent
    end
    if CompactHost then
        Object:_trackConnection(CompactHost:GetAttributeChangedSignal("AstralFlowCompact"):Connect(function()
            if not Object:IsDestroyed() then CancelDrag(); Layout(false) end
        end))
    end
    Object:SetIcon(Config.Icon)
    Refresh()
    return Object :: ColorPickerObject
end
return ColorPicker