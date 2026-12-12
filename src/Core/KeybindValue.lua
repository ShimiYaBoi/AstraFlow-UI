--!strict
-- AstralFlow UI | Stage 10.1.2: Keybind configuration and value management.
-- Data-only model; visual and input dispatch integration follow in 10.1.3/4.

local KeybindValue = {}
KeybindValue.__index = KeybindValue

export type Key = Enum.KeyCode
export type ChangedCallback = (Key?) -> ()
export type ActivationCallback = (Key) -> ()
export type Config = {
	Name: string,
	Description: string?,
	Icon: string?,
	Default: Key?,
	Enabled: boolean?,
	Visible: boolean?,
	Callback: ActivationCallback?,
	OnChanged: ChangedCallback?,
}
export type Model = typeof(setmetatable({} :: {
	_default: Key?,
	_value: Key?,
	_onChanged: ChangedCallback?,
	_callback: ActivationCallback?,
	_destroyed: boolean,
}, KeybindValue))

function KeybindValue.ValidateKey(Value: any): Key?
	if Value == nil then return nil end
	assert(typeof(Value) == "EnumItem" and Value.EnumType == Enum.KeyCode,
		"[AstralFlow] Keybind value must be an Enum.KeyCode or nil")
	local Name = Value.Name

	assert(
		Value ~= Enum.KeyCode.Unknown
			and Value ~= Enum.KeyCode.Escape
			and Value ~= Enum.KeyCode.Backspace
			and not string.match(Name, "^Button")
			and not string.match(Name, "^Thumbstick")
			and not string.match(Name, "^DPad"),
		"[AstralFlow] Keybind requires a supported keyboard key"
	)
	return Value :: Key
end

function KeybindValue.ValidateConfig(Config: Config)
	assert(type(Config) == "table" and type(Config.Name) == "string" and #Config.Name > 0,
		"[AstralFlow] Keybind requires a valid name")
	assert(Config.Description == nil or type(Config.Description) == "string", "[AstralFlow] Invalid description")
	assert(Config.Icon == nil or type(Config.Icon) == "string", "[AstralFlow] Invalid icon")
	assert(Config.Enabled == nil or type(Config.Enabled) == "boolean", "[AstralFlow] Invalid Enabled")
	assert(Config.Visible == nil or type(Config.Visible) == "boolean", "[AstralFlow] Invalid Visible")
	assert(Config.Callback == nil or type(Config.Callback) == "function", "[AstralFlow] Invalid Callback")
	assert(Config.OnChanged == nil or type(Config.OnChanged) == "function", "[AstralFlow] Invalid OnChanged")
	KeybindValue.ValidateKey(Config.Default)
end

function KeybindValue.new(Config: Config): Model
	KeybindValue.ValidateConfig(Config)
	return setmetatable({
		_default = Config.Default, _value = Config.Default,
		_onChanged = Config.OnChanged, _callback = Config.Callback,
		_destroyed = false,
	}, KeybindValue)
end

function KeybindValue.GetValue(self: Model): Key?
	return self._value
end

function KeybindValue.GetDefault(self: Model): Key?
	return self._default
end

function KeybindValue.SetValue(self: Model, Value: Key?, Silent: boolean?): boolean
	if self._destroyed then return false end
	assert(Silent == nil or type(Silent) == "boolean", "[AstralFlow] Silent must be a boolean")
	local Next = KeybindValue.ValidateKey(Value)
	if self._value == Next then return false end
	self._value = Next
	if not Silent and self._onChanged then
		local Ok, Problem = pcall(self._onChanged, Next)
		if not Ok then warn("[AstralFlow] Keybind OnChanged failed: " .. tostring(Problem)) end
	end
	return true
end

function KeybindValue.Reset(self: Model, Silent: boolean?): boolean
	return self:SetValue(self._default, Silent)
end

function KeybindValue.Clear(self: Model, Silent: boolean?): boolean
	return self:SetValue(nil, Silent)
end

function KeybindValue.SetOnChanged(self: Model, Callback: ChangedCallback?)
	if self._destroyed then return end
	assert(Callback == nil or type(Callback) == "function", "[AstralFlow] Invalid OnChanged")
	self._onChanged = Callback
end

function KeybindValue.SetCallback(self: Model, Callback: ActivationCallback?)
	if self._destroyed then return end
	assert(Callback == nil or type(Callback) == "function", "[AstralFlow] Invalid Callback")
	self._callback = Callback
end

-- Input eligibility (focus, modal, enabled, capture) belongs to the later dispatcher.
function KeybindValue.Activate(self: Model, Key: Key): boolean
	if self._destroyed or self._value == nil or Key ~= self._value then return false end
	if self._callback then
		local Ok, Problem = pcall(self._callback, Key)
		if not Ok then
			warn("[AstralFlow] Keybind Callback failed: " .. tostring(Problem))
			return false
		end
	end
	return true
end

function KeybindValue.Destroy(self: Model)
	if self._destroyed then return end
	self._destroyed = true
	self._onChanged = nil
	self._callback = nil
end

return KeybindValue
