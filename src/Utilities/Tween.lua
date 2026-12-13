
--!strict
-- AstralFlow UI | Utilities/Tween.lua

local TweenService = game:GetService("TweenService")

local Animation = {}

export type Properties = {
    [string]: any
}

export type Preset = "Fast" | "Normal" | "Slow" | "Spring"

Animation.Presets = table.freeze({
    Fast = TweenInfo.new(
        0.12,
        Enum.EasingStyle.Quad,
        Enum.EasingDirection.Out
    ),

    Normal = TweenInfo.new(
        0.2,
        Enum.EasingStyle.Quart,
        Enum.EasingDirection.Out
    ),

    Slow = TweenInfo.new(
        0.35,
        Enum.EasingStyle.Quart,
        Enum.EasingDirection.Out
    ),

    Spring = TweenInfo.new(
        0.4,
        Enum.EasingStyle.Back,
        Enum.EasingDirection.Out
    ),
})

type TweenRecord = {
    Tween: Tween,
    Properties: Properties,
    Connection: RBXScriptConnection?,
}

type InstanceRecord = {
    Tweens: { TweenRecord },
    Connection: RBXScriptConnection?,
}

local Active: { [Instance]: InstanceRecord } = {}

local function Cleanup(
    Object: Instance,
    Record: TweenRecord
)
    local State = Active[Object]
    if not State or not table.find(State.Tweens, Record) then return end

    if Record.Connection then
        Record.Connection:Disconnect()
        Record.Connection = nil
    end

    if State then
        local Index = table.find(State.Tweens, Record)

        if Index then
            table.remove(State.Tweens, Index)
        end

        if #State.Tweens == 0 then
            if State.Connection then
                State.Connection:Disconnect()
            end

            Active[Object] = nil
        end
    end

    Record.Tween:Destroy()
end

local function CancelRecord(
    Object: Instance,
    Record: TweenRecord
)
    if Record.Connection then
        Record.Connection:Disconnect()
        Record.Connection = nil
    end

    Record.Tween:Cancel()
    Cleanup(Object, Record)
end

function Animation.Cancel(Object: Instance)
    local State = Active[Object]

    if not State then
        return
    end

    for _, Record in table.clone(State.Tweens) do
        CancelRecord(Object, Record)
    end
end

function Animation.Play(
    Object: Instance,
    Properties: Properties,
    Settings: (Preset | TweenInfo)?
): Tween

    local Info: TweenInfo

    if typeof(Settings) == "TweenInfo" then
        Info = Settings
    elseif type(Settings) == "string" then
        Info = Animation.Presets[Settings]

        assert(Info, "[AstralFlow] Invalid animation preset")
    else
        Info = Animation.Presets.Normal
    end

    local Goals = table.clone(Properties)
    local Tween = TweenService:Create(Object, Info, Goals)

    local State = Active[Object]

    -- Cancel animations that modify the same properties.
    if State then
        for _, Record in table.clone(State.Tweens) do
            for Property in pairs(Goals) do
                if Record.Properties[Property] ~= nil then
                    CancelRecord(Object, Record)
                    break
                end
            end
        end
    end

    State = Active[Object]

    if not State then
        State = {
            Tweens = {},
            Connection = nil,
        }

        Active[Object] = State

        State.Connection = Object.Destroying:Connect(function()
            Animation.Cancel(Object)
        end)
    end

    local Record: TweenRecord = {
        Tween = Tween,
        Properties = Goals,
        Connection = nil,
    }

    table.insert(State.Tweens, Record)

    Record.Connection = Tween.Completed:Connect(function()
        Cleanup(Object, Record)
    end)

    Tween:Play()

    return Tween
end

function Animation.IsAnimating(Object: Instance): boolean
    local State = Active[Object]

    return State ~= nil and #State.Tweens > 0
end

return Animation