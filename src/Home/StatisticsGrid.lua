--!strict
-- AstralFlow UI | Home/StatisticsGrid.lua
-- Ordered stat definitions and responsive row layout; no data collection.

local Configuration = require(script.Parent.Configuration)
local InformationCard = require(script.Parent.InformationCard)

local StatisticsGrid = {}
local GAP = 10
local TWO_COLUMN_WIDTH = 430

local ICONS: {[string]: string} = {
    FPS = "activity",
    Ping = "wifi",
    Executor = "terminal",
    Game = "gamepad-2",
    Region = "globe",
    Time = "clock",
    Players = "users",
    Uptime = "timer",
}
table.freeze(ICONS)

function StatisticsGrid.ConfigFor(Key: Configuration.Stat): InformationCard.Config
    return {Title = Key, Icon = ICONS[Key]}
end

-- Cards are already ordered by the dashboard registry. Both members of a row
-- share its tallest natural height; the last unpaired card spans the full row.
-- Width drives column choice only; height is intrinsic, never a Y scale.
function StatisticsGrid.Layout(Cards: {InformationCard.CardObject}, Width: number): (number, number)
    local Columns = if Width >= TWO_COLUMN_WIDTH then 2 else 1
    local Y = 0
    local Count = #Cards
    for First = 1, Count, Columns do
        local Last = math.min(Count, First + Columns - 1)
        local Paired = Last > First
        local Height = 0
        for Index = First, Last do
            Height = math.max(Height, Cards[Index]:_getPreferredHeight())
        end
        for Index = First, Last do
            local Card = Cards[Index]
            local X = if Paired and Index ~= First then UDim.new(0.5, GAP / 2) else UDim.new(0, 0)
            local CellWidth = if Paired then UDim.new(0.5, -GAP / 2) else UDim.new(1, 0)
            Card.Root.Position = UDim2.new(X.Scale, X.Offset, 0, Y)
            Card:_setGridSize(CellWidth, Height)
        end
        Y += Height
        if Last < Count then Y += GAP end
    end
    return Y, Columns
end

return StatisticsGrid
