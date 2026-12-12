--!strict
-- AstralFlow UI | ColorPicker data model
local ColorPickerValue = {}
ColorPickerValue.__index = ColorPickerValue

export type Callback = (Color3) -> ()
export type Config = {
	Name: string,
	Description: string?,
	Icon: string?,
	Default: Color3?,
	Visible: boolean?,
	Enabled: boolean?,
	Callback: Callback?,
}
export type Model = typeof(setmetatable({} :: {
	_value: Color3,
	_default: Color3,
	_hue: number,
	_saturation: number,
	_brightness: number,
	_callback: Callback?,
	_destroyed: boolean,
}, ColorPickerValue))

local function InRange(Value: any, Max: number): boolean
	return type(Value) == "number" and Value >= 0 and Value <= Max
end

local function ValidateSilent(Silent: boolean?)
	assert(Silent == nil or type(Silent) == "boolean", "[AstralFlow] Silent must be a boolean")
end

function ColorPickerValue.ValidateColor(Value: any): Color3
	assert(typeof(Value) == "Color3", "[AstralFlow] ColorPicker requires a Color3")
	assert(InRange(Value.R, 1) and InRange(Value.G, 1) and InRange(Value.B, 1),
		"[AstralFlow] Color3 channels must be finite and within 0–1")
	return Value :: Color3
end

function ColorPickerValue.ValidateConfig(Config: Config)
	assert(type(Config) == "table" and type(Config.Name) == "string" and #Config.Name > 0,
		"[AstralFlow] ColorPicker requires a valid name")
	assert(Config.Description == nil or type(Config.Description) == "string", "[AstralFlow] Invalid Description")
	assert(Config.Icon == nil or type(Config.Icon) == "string", "[AstralFlow] Invalid Icon")
	assert(Config.Enabled == nil or type(Config.Enabled) == "boolean", "[AstralFlow] Invalid Enabled")
	assert(Config.Visible == nil or type(Config.Visible) == "boolean", "[AstralFlow] Invalid Visible")
	assert(Config.Callback == nil or type(Config.Callback) == "function", "[AstralFlow] Invalid Callback")
	if Config.Default ~= nil then ColorPickerValue.ValidateColor(Config.Default) end
end

function ColorPickerValue.new(Config: Config): Model
	ColorPickerValue.ValidateConfig(Config)
	local Default = Config.Default or Color3.new(1, 1, 1)
	local H, S, V = Default:ToHSV()
	return setmetatable({
		_value = Default, _default = Default, _hue = H, _saturation = S,
		_brightness = V, _callback = Config.Callback, _destroyed = false,
	}, ColorPickerValue)
end

function ColorPickerValue.GetValue(self: Model): Color3
	return self._value
end

function ColorPickerValue.GetDefault(self: Model): Color3
	return self._default
end

-- HSV coordinates retain hue at gray and hue/saturation at black so a
-- subsequent drag can restore saturation or brightness without losing intent.
local function Commit(self: Model, Color: Color3, H: number, S: number, V: number, Silent: boolean?): boolean
	local Changed = self._value ~= Color
	self._value = Color
	self._hue, self._saturation, self._brightness = H, S, V
	if Changed and not Silent and self._callback then
		local Ok, Problem = pcall(self._callback, Color)
		if not Ok then warn("[AstralFlow] ColorPicker Callback failed: " .. tostring(Problem)) end
	end
	return Changed
end

function ColorPickerValue.SetValue(self: Model, Value: Color3, Silent: boolean?): boolean
	if self._destroyed then return false end
	ValidateSilent(Silent)
	local Color = ColorPickerValue.ValidateColor(Value)
	if Color == self._value then return false end
	local H, S, V = Color:ToHSV()
	if S == 0 then H = self._hue end
	if V == 0 then H, S = self._hue, self._saturation end
	return Commit(self, Color, H, S, V, Silent)
end

function ColorPickerValue.Reset(self: Model, Silent: boolean?): boolean
	if self._destroyed then return false end
	ValidateSilent(Silent)
	local H, S, V = self._default:ToHSV()
	return Commit(self, self._default, H, S, V, Silent)
end

function ColorPickerValue.GetRGB(self: Model): (number, number, number)
	local C = self._value
	return math.round(C.R * 255), math.round(C.G * 255), math.round(C.B * 255)
end

function ColorPickerValue.SetRGB(self: Model, R: number, G: number, B: number, Silent: boolean?): boolean
	if self._destroyed then return false end
	assert(InRange(R, 255) and InRange(G, 255) and InRange(B, 255)
		and R % 1 == 0 and G % 1 == 0 and B % 1 == 0,
		"[AstralFlow] RGB channels must be integers within 0–255")
	return self:SetValue(Color3.fromRGB(R, G, B), Silent)
end

function ColorPickerValue.GetHSV(self: Model): (number, number, number)
	return self._hue, self._saturation, self._brightness
end

function ColorPickerValue.SetHSV(self: Model, H: number, S: number, V: number, Silent: boolean?): boolean
	if self._destroyed then return false end
	ValidateSilent(Silent)
	assert(InRange(H, 1) and InRange(S, 1) and InRange(V, 1),
		"[AstralFlow] HSV channels must be finite and within 0–1")
	return Commit(self, Color3.fromHSV(H, S, V), H, S, V, Silent)
end

function ColorPickerValue.GetHex(self: Model): string
	local R, G, B = self:GetRGB()
	return string.format("#%02X%02X%02X", R, G, B)
end

function ColorPickerValue.SetHex(self: Model, Hex: string, Silent: boolean?): boolean
	if self._destroyed then return false end
	assert(type(Hex) == "string", "[AstralFlow] HEX must be a string")
	local Digits = string.match(Hex, "^#?(%x%x%x%x%x%x)$")
	assert(Digits, "[AstralFlow] HEX must contain exactly six hexadecimal digits")
	return self:SetRGB(
		tonumber(string.sub(Digits, 1, 2), 16) :: number,
		tonumber(string.sub(Digits, 3, 4), 16) :: number,
		tonumber(string.sub(Digits, 5, 6), 16) :: number,
		Silent
	)
end

function ColorPickerValue.SetCallback(self: Model, Handler: Callback?)
	if self._destroyed then return end
	assert(Handler == nil or type(Handler) == "function", "[AstralFlow] Invalid Callback")
	self._callback = Handler
end

function ColorPickerValue.Destroy(self: Model)
	if self._destroyed then return end
	self._destroyed = true
	self._callback = nil
end

return ColorPickerValue
