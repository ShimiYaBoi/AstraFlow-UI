--!strict
-- AstralFlow UI | shared floating-toggle placement (internal only)
-- All rectangles use a common GUI screen coordinate space. Explicit positions
-- reserve their clamped rectangle first; automatic pills fill remaining space.
local Manager = {}
local GAP = 8

type Rectangle = { Position: Vector2, Size: Vector2 }
export type LayoutInfo = {
    Visible: boolean,
    Origin: Vector2,
    Size: Vector2,
    Min: Vector2,
    Max: Vector2,
    Default: Vector2,
    Preferred: Vector2?,
}
local Registered: {any} = {}
local Reflowing = false
local Pending = false

local function Add(Values: {number}, Seen: {[number]: boolean}, Value: number, Min: number, Max: number)
    local N = math.clamp(Value, Min, Max)
    if not Seen[N] then
        Seen[N] = true
        table.insert(Values, N)
    end
end

local function Overlap(P: Vector2, Size: Vector2, Other: Rectangle): number
    local Q, S = Other.Position, Other.Size
    local X = math.max(0, math.min(P.X + Size.X + GAP, Q.X + S.X + GAP) - math.max(P.X, Q.X))
    local Y = math.max(0, math.min(P.Y + Size.Y + GAP, Q.Y + S.Y + GAP) - math.max(P.Y, Q.Y))
    return X * Y
end

local function ScorePosition(P: Vector2, Size: Vector2, Occupied: {Rectangle}): number
    local Score = 0
    for _, R in Occupied do Score += Overlap(P, Size, R) end
    return Score
end

local function FindPosition(Info: LayoutInfo, Occupied: {Rectangle}, Pack: boolean): (Vector2, number)
    local Min, Max, Size, Default = Info.Min, Info.Max, Info.Size, Info.Default
    local First = if Pack then Vector2.new(Max.X, Min.Y) else Default
    if ScorePosition(First, Size, Occupied) == 0 then return First, 0 end
    local Xs: {number}, Ys: {number} = {}, {}
    local SeenX: {[number]: boolean}, SeenY: {[number]: boolean} = {}, {}
    local StepX, StepY = Size.X + GAP, Size.Y + GAP
    Add(Xs, SeenX, Default.X, Min.X, Max.X)
    Add(Ys, SeenY, Default.Y, Min.Y, Max.Y)
    -- Center-out rows, with edge-aligned rows as additional candidates. This
    -- preserves the original right-center position whenever it is available.
    for X = Max.X, Min.X, -StepX do Add(Xs, SeenX, X, Min.X, Max.X) end
    Add(Xs, SeenX, Min.X, Min.X, Max.X)
    for Y = Default.Y, Max.Y, StepY do Add(Ys, SeenY, Y, Min.Y, Max.Y) end
    for Y = Default.Y, Min.Y, -StepY do Add(Ys, SeenY, Y, Min.Y, Max.Y) end
    for Y = Min.Y, Max.Y, StepY do Add(Ys, SeenY, Y, Min.Y, Max.Y) end
    for Y = Max.Y, Min.Y, -StepY do Add(Ys, SeenY, Y, Min.Y, Max.Y) end
    -- Candidates adjacent to arbitrary manually placed pills.
    for _, R in Occupied do
        Add(Xs, SeenX, R.Position.X - Size.X - GAP, Min.X, Max.X)
        Add(Xs, SeenX, R.Position.X + R.Size.X + GAP, Min.X, Max.X)
        Add(Ys, SeenY, R.Position.Y - Size.Y - GAP, Min.Y, Max.Y)
        Add(Ys, SeenY, R.Position.Y + R.Size.Y + GAP, Min.Y, Max.Y)
    end
    table.sort(Xs, function(A, B) return A > B end)
    table.sort(Ys, function(A, B)
        if Pack then return A < B end
        local DA, DB = math.abs(A - Default.Y), math.abs(B - Default.Y)
        if DA == DB then return A > B end
        return DA < DB
    end)

    -- In an overcrowded viewport, keep every pill inside the bounds and
    -- choose the least-overlapping candidate rather than hiding a window toggle.
    local Best, BestScore = Default, math.huge
    for _, X in Xs do
        for _, Y in Ys do
            local P = Vector2.new(X, Y)
            local Score = ScorePosition(P, Size, Occupied)
            if Score == 0 then return P, 0 end
            if Score < BestScore then Best, BestScore = P, Score end
        end
    end
    return Best, BestScore
end

function Manager.Reflow()
    if Reflowing then Pending = true; return end
    Reflowing = true
    local Ok, Problem = pcall(function()
        repeat
            Pending = false
            local Snapshot = table.clone(Registered)
            local Infos: {[any]: LayoutInfo} = {}
            local Occupied: {Rectangle} = {}
            -- Explicit positions take priority in automatic layout.
            for _, Pill in Snapshot do
                local Info: LayoutInfo = Pill:_layoutInfo()
                Infos[Pill] = Info
                if Info.Visible and Info.Preferred then
                    table.insert(Occupied, {Position = Info.Preferred, Size = Info.Size})
                end
            end
            local function Plan(Pack: boolean): ({[any]: Vector2}, number)
                local Used = table.clone(Occupied)
                local Positions: {[any]: Vector2} = {}
                local Total = 0
                for _, Pill in Snapshot do
                    local Info = Infos[Pill]
                    if Info.Visible and not Info.Preferred then
                        local P, Score = FindPosition(Info, Used, Pack)
                        Positions[Pill] = P
                        Total += Score
                        table.insert(Used, {Position = P, Size = Info.Size})
                    end
                end
                return Positions, Total
            end
            local Positions, Score = Plan(false)
            -- Center-out placement can strand free room near both ends of a
            -- narrow viewport. Retry from the top edge before accepting overlap.
            if Score > 0 then
                local Packed, PackedScore = Plan(true)
                if PackedScore < Score then Positions = Packed end
            end
            for _, Pill in Snapshot do
                local Info = Infos[Pill]
                local P = Positions[Pill]
                local Auto = if P and P ~= Info.Default then P - Info.Origin else nil
                if not Pill:IsDestroyed() then Pill:_applyLayout(Auto) end
            end
        until not Pending
    end)
    Reflowing = false
    Pending = false
    if not Ok then error(Problem, 2) end
end

function Manager.Register(Pill: any)
    if table.find(Registered, Pill) then return end
    table.insert(Registered, Pill)
    Manager.Reflow()
end

function Manager.Unregister(Pill: any)
    local Index = table.find(Registered, Pill)
    if not Index then return end
    table.remove(Registered, Index)
    Manager.Reflow()
end

function Manager._getCount(): number
    return #Registered
end

return Manager
