--!strict
-- AstralFlow UI | Stage 10.5.2 — ProgressBar value model
local ProgressBarValue = {}
ProgressBarValue.__index = ProgressBarValue

export type DisplayMode = "Percentage" | "Fraction" | "Value" | "None"
export type Callback = (number) -> ()
export type Config = {
    Name: string, Description: string?, Icon: string?,
    Min: number?, Max: number?, Default: number?,
    DisplayMode: DisplayMode?, Suffix: string?, Precision: number?,
    Color: Color3?, Animated: boolean?, AnimationDuration: number?,
    Indeterminate: boolean?, Visible: boolean?, Enabled: boolean?, Callback: Callback?,
}
export type Model = typeof(setmetatable({} :: {
    _min: number, _max: number, _default: number, _value: number,
    _displayMode: DisplayMode, _suffix: string, _precision: number,
    _callback: Callback?, _destroyed: boolean,
}, ProgressBarValue))

local function Finite(Value: any): boolean
    return type(Value)=="number" and Value==Value and math.abs(Value)<math.huge
end
local function Number(Value: any): number
    assert(Finite(Value),"[AstralFlow] ProgressBar requires a finite number")
    return Value
end
local function SilentFlag(Silent: boolean?)
    assert(Silent==nil or type(Silent)=="boolean","[AstralFlow] Silent must be a boolean")
end
local function Range(Min: number,Max: number)
    assert(Finite(Min) and Finite(Max) and Min<Max and Finite(Max-Min),
        "[AstralFlow] ProgressBar requires a finite, increasing range")
end
local function Mode(Value: any): DisplayMode
    assert(Value=="Percentage" or Value=="Fraction" or Value=="Value" or Value=="None",
        "[AstralFlow] Invalid ProgressBar DisplayMode")
    return Value
end
local function Precision(Value: any): number
    assert(Finite(Value) and Value>=0 and Value<=6 and Value%1==0,
        "[AstralFlow] Precision must be an integer from 0 to 6")
    return Value
end
local function Amount(Value: number?): number
    local N=if Value==nil then 1 else Number(Value)
    assert(N>=0,"[AstralFlow] ProgressBar amount must be nonnegative")
    return N
end
function ProgressBarValue.ValidateConfig(Config: Config)
    assert(type(Config)=="table" and type(Config.Name)=="string" and #Config.Name>0,
        "[AstralFlow] ProgressBar requires a valid name")
    assert(Config.Description==nil or type(Config.Description)=="string","[AstralFlow] Invalid Description")
    assert(Config.Icon==nil or type(Config.Icon)=="string","[AstralFlow] Invalid Icon")
    assert(Config.Visible==nil or type(Config.Visible)=="boolean","[AstralFlow] Invalid Visible")
    assert(Config.Enabled==nil or type(Config.Enabled)=="boolean","[AstralFlow] Invalid Enabled")
    assert(Config.Callback==nil or type(Config.Callback)=="function","[AstralFlow] Invalid Callback")
    assert(Config.Suffix==nil or type(Config.Suffix)=="string","[AstralFlow] Invalid Suffix")
    assert(Config.Animated==nil or type(Config.Animated)=="boolean","[AstralFlow] Invalid Animated")
    assert(Config.Indeterminate==nil or type(Config.Indeterminate)=="boolean","[AstralFlow] Invalid Indeterminate")
    if Config.Color~=nil then
        local C=Config.Color
        assert(typeof(C)=="Color3" and C.R>=0 and C.R<=1 and C.G>=0 and C.G<=1 and C.B>=0 and C.B<=1,
            "[AstralFlow] Invalid Color")
    end
    if Config.AnimationDuration~=nil then
        assert(Finite(Config.AnimationDuration) and Config.AnimationDuration>=0,
            "[AstralFlow] AnimationDuration must be finite and nonnegative")
    end
    Range(if Config.Min==nil then 0 else Config.Min,if Config.Max==nil then 100 else Config.Max)
    if Config.Default~=nil then Number(Config.Default) end
    if Config.DisplayMode~=nil then Mode(Config.DisplayMode) end
    if Config.Precision~=nil then Precision(Config.Precision) end
end
function ProgressBarValue.new(Config: Config): Model
    ProgressBarValue.ValidateConfig(Config)
    local Min,Max=Config.Min or 0,Config.Max or 100
    local Default=math.clamp(Config.Default or Min,Min,Max)
    return setmetatable({
        _min=Min,_max=Max,_default=Default,_value=Default,
        _displayMode=Config.DisplayMode or "Percentage",_suffix=Config.Suffix or "",
        _precision=Config.Precision or 0,_callback=Config.Callback,_destroyed=false,
    },ProgressBarValue)
end
function ProgressBarValue.GetValue(self: Model): number return self._value end
function ProgressBarValue.GetDefault(self: Model): number return self._default end
function ProgressBarValue.GetRange(self: Model): (number,number) return self._min,self._max end
function ProgressBarValue.GetProgress(self: Model): number
    return (self._value-self._min)/(self._max-self._min)
end
function ProgressBarValue.GetPercentage(self: Model): number return self:GetProgress()*100 end
function ProgressBarValue.IsComplete(self: Model): boolean return self._value==self._max end

local function Commit(self: Model,Value: number,Silent: boolean?): boolean
    if self._value==Value then return false end
    self._value=Value
    if not Silent and self._callback then
        local Ok,Problem=pcall(self._callback,Value)
        if not Ok then warn("[AstralFlow] ProgressBar Callback failed: "..tostring(Problem)) end
    end
    return true
end
function ProgressBarValue.SetValue(self: Model,Value: number,Silent: boolean?): boolean
    if self._destroyed then return false end
    SilentFlag(Silent)
    return Commit(self,math.clamp(Number(Value),self._min,self._max),Silent)
end
function ProgressBarValue.Increment(self: Model,Step: number?,Silent: boolean?): boolean
    if self._destroyed then return false end
    SilentFlag(Silent)
    local N=Amount(Step)
    return Commit(self,math.min(self._max,self._value+N),Silent)
end
function ProgressBarValue.Decrement(self: Model,Step: number?,Silent: boolean?): boolean
    if self._destroyed then return false end
    SilentFlag(Silent)
    local N=Amount(Step)
    return Commit(self,math.max(self._min,self._value-N),Silent)
end
function ProgressBarValue.Reset(self: Model,Silent: boolean?): boolean
    return self:SetValue(self._default,Silent)
end
function ProgressBarValue.Complete(self: Model,Silent: boolean?): boolean
    return self:SetValue(self._max,Silent)
end
function ProgressBarValue.SetRange(self: Model,Min: number,Max: number,Silent: boolean?): boolean
    if self._destroyed then return false end
    SilentFlag(Silent)
    Range(Min,Max)
    if self._min==Min and self._max==Max then return false end
    self._min,self._max=Min,Max
    -- Keep the original configured default; Reset clamps it to the current range.
    Commit(self,math.clamp(self._value,Min,Max),Silent)
    return true
end
function ProgressBarValue.SetProgress(self: Model,Progress: number,Silent: boolean?): boolean
    if self._destroyed then return false end
    SilentFlag(Silent)
    local P=math.clamp(Number(Progress),0,1)
    local V=if P==0 then self._min elseif P==1 then self._max else self._min+(self._max-self._min)*P
    return self:SetValue(V,Silent)
end
function ProgressBarValue.SetPercentage(self: Model,Percentage: number,Silent: boolean?): boolean
    if self._destroyed then return false end
    return self:SetProgress(Number(Percentage)/100,Silent)
end
function ProgressBarValue.GetDisplayMode(self: Model): DisplayMode return self._displayMode end
function ProgressBarValue.SetDisplayMode(self: Model,Value: DisplayMode)
    if not self._destroyed then self._displayMode=Mode(Value) end
end
function ProgressBarValue.SetSuffix(self: Model,Value: string)
    if self._destroyed then return end
    assert(type(Value)=="string","[AstralFlow] Invalid Suffix")
    self._suffix=Value
end
function ProgressBarValue.SetPrecision(self: Model,Value: number)
    if not self._destroyed then self._precision=Precision(Value) end
end
function ProgressBarValue.GetDisplayText(self: Model): string
    local function Format(V: number): string
        local Result=string.format("%."..self._precision.."f",V)
        if tonumber(Result)==0 then Result=string.gsub(Result,"^-","") end
        return Result
    end
    if self._displayMode=="None" then return "" end
    if self._displayMode=="Percentage" then return Format(self:GetPercentage()).."%" end
    if self._displayMode=="Fraction" then return Format(self._value).." / "..Format(self._max)..self._suffix end
    return Format(self._value)..self._suffix
end
function ProgressBarValue.SetCallback(self: Model,Value: Callback?)
    if self._destroyed then return end
    assert(Value==nil or type(Value)=="function","[AstralFlow] Invalid Callback")
    self._callback=Value
end
function ProgressBarValue.Destroy(self: Model)
    self._destroyed=true
    self._callback=nil
end
return ProgressBarValue
