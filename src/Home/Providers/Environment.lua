--!strict
-- AstralFlow UI | Home/Providers/Environment.lua
-- Local execution environment label. No HTTP, fingerprinting, or polling.
local ProviderManager = require(script.Parent.Parent.ProviderManager)

local Environment = {}

export type Result = {
    Name: string?,
    Version: string?,
}

export type Dependencies = {
    IsStudio: () -> boolean,
    Lookup: (Name: string) -> any,
}

-- Optional names exposed by some host runtimes. Read only these two globals;
-- never invoke unknown hooks or treat an absent hook as proof of identity.
local DETECTORS = table.freeze({"identifyexecutor", "getexecutorname"})

local function ValidText(Value: any): string?
    if type(Value) ~= "string" then return nil end
    local Name = string.match(Value, "^%s*(.-)%s*$")
    if not Name or Name == "" or #Name > 128 or string.find(Name, "%c") then return nil end
    local Ok, Length = pcall(utf8.len, Name)
    if not Ok or Length == nil then return nil end
    return Name
end

-- Pure dependency seam for tests. Studio always takes priority. When neither
-- optional detector exists, Roblox Client is a generic fallback, not an
-- assertion that a host can never have injected code.
function Environment.Resolve(Deps: Dependencies): (string?, string?)
    local Ok, Studio = pcall(Deps.IsStudio)
    if not Ok or type(Studio) ~= "boolean" then return nil, nil end
    if Studio then return "Roblox Studio", nil end

    local Failed = false
    for _, Key in DETECTORS do
        local Read, Detector = pcall(Deps.Lookup, Key)
        if not Read then
            Failed = true
        elseif Detector ~= nil then
            if type(Detector) == "function" then
                local Called, Value, Version = pcall(Detector)
                local Name = if Called then ValidText(Value) else nil
                -- An invalid/missing version must never discard a valid name.
                if Name then return Name, ValidText(Version) end
            end
            Failed = true
        end
    end
    return (if Failed then nil else "Roblox Client"), nil
end

local function DefaultDependencies(): Dependencies
    return {
        IsStudio = function()
            return game:GetService("RunService"):IsStudio()
        end,
        Lookup = function(Name: string): any
            -- Evaluate in this function's script environment, not a caller's
            -- environment. Optional globals need not exist in Studio or a
            -- normal client. Do not read or send any other host information.
            return (getfenv(1) :: {[string]: any})[Name]
        end,
    }
end

-- Manager schedules this once and invalidates the context on teardown.
-- Resolution may yield if a host's optional detector yields; recheck active
-- before publishing and do not schedule further work.
function Environment.Start(Context: ProviderManager.Context, Deps: Dependencies?)
    if not Context.IsActive() then return end
    local Name, Version = Environment.Resolve(Deps or DefaultDependencies())
    local Result: Result = {Name = Name, Version = Version}
    if Context.IsActive() then Context.Publish(Result) end
end

return Environment
