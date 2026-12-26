--!strict
-- AstralFlow UI | Stage 12.6.2 | Loading configuration
local Configuration = {}

export type Options = {
    Title: string?,
    Subtitle: string?,
    Logo: string?,
    Message: string?,
    AutoComplete: boolean?,
    MinimumDuration: number?,
    Animations: boolean?,
}
export type Config = boolean | Options
export type Settings = {
    Title: string,
    Subtitle: string,
    Logo: string?,
    Message: string,
    AutoComplete: boolean,
    MinimumDuration: number,
    Animations: boolean,
}

local Fields = table.freeze({
    Title = true, Subtitle = true, Logo = true, Message = true,
    AutoComplete = true, MinimumDuration = true, Animations = true,
}) :: {[string]: boolean}

function Configuration.Resolve(Value: Config?, WindowTitle: string?, WindowIcon: string?): Settings?
    if Value == false then return nil end
    assert(Value == nil or Value == true or type(Value) == "table",
        "[AstralFlow] Loading must be a boolean or table")
    local Options: Options = if type(Value) == "table" then Value else {}
    for Key in pairs(Options) do
        assert(type(Key) == "string" and Fields[Key], "[AstralFlow] Unknown Loading option: " .. tostring(Key))
    end
    for _, Key in {"Title", "Subtitle", "Logo", "Message"} do
        local Field = (Options :: any)[Key]
        assert(Field == nil or type(Field) == "string", "[AstralFlow] Loading " .. Key .. " must be a string")
    end
    for _, Key in {"AutoComplete", "Animations"} do
        local Field = (Options :: any)[Key]
        assert(Field == nil or type(Field) == "boolean", "[AstralFlow] Loading " .. Key .. " must be a boolean")
    end
    local Duration = if Options.MinimumDuration == nil then 0.8 else Options.MinimumDuration
    assert(type(Duration) == "number" and Duration >= 0 and Duration < math.huge,
        "[AstralFlow] Loading MinimumDuration must be a finite nonnegative number")
    return {
        Title = Options.Title or WindowTitle or "AstralFlow UI",
        Subtitle = Options.Subtitle or "Preparing your workspace",
        Logo = if Options.Logo == nil then WindowIcon else Options.Logo,
        Message = Options.Message or "Initializing...",
        AutoComplete = Options.AutoComplete ~= false,
        MinimumDuration = Duration,
        Animations = Options.Animations ~= false,
    }
end

return Configuration
