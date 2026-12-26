--!strict
-- AstralFlow UI | Home/Providers/SharedLookup.lua
-- Private one-shot lookup coordinator. One successful result per resolver,
-- with in-flight requests shared by ID. Callers validate their own payloads.
local SharedLookup = {}

type Pending = {Signal: BindableEvent, Waiters: number, Value: string?}

function SharedLookup.IsValidId(Value: any): boolean
    return type(Value) == "number" and Value > 0 and Value <= 9007199254740991 and Value % 1 == 0
end

function SharedLookup.new(Fetch: (number) -> string?): (number) -> string?
    local CachedId: number? = nil
    local CachedValue: string? = nil
    local InFlight: {[number]: Pending} = {}
    return function(Id: number): string?
        if not SharedLookup.IsValidId(Id) then return nil end
        if CachedId == Id then return CachedValue end
        local Existing = InFlight[Id]
        if Existing then
            Existing.Waiters += 1
            Existing.Signal.Event:Wait()
            Existing.Waiters -= 1
            if Existing.Waiters == 0 then Existing.Signal:Destroy() end
            return Existing.Value
        end
        local Request: Pending = {Signal = Instance.new("BindableEvent"), Waiters = 0, Value = nil}
        InFlight[Id] = Request
        local Ok, Value = pcall(Fetch, Id)
        -- Errors and unavailable results are not cached. A subsequent
        -- independent caller may retry; there is no automatic polling.
        if Ok and type(Value) == "string" and Value ~= "" then
            CachedId, CachedValue = Id, Value
            Request.Value = Value
        end
        InFlight[Id] = nil
        -- Release all waiters regardless of success. An engine request can
        -- outlive its initiating Home; each provider checks its own context
        -- before publication, and one window closing cannot cancel peers.
        if Request.Waiters > 0 then Request.Signal:Fire() else Request.Signal:Destroy() end
        return Request.Value
    end
end

return SharedLookup
