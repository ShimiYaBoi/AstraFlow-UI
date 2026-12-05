
-- AstralFlow UI
-- Centralized Regression Entry Point

local ReplicatedStorage =
    game:GetService("ReplicatedStorage")

local TestRunner = require(
    script.Parent.TestRunner
)

local Suites = script.Parent.Suites

-- Configuration:
-- "Modular", "Standalone", or "Both"

local Mode = "Both"

assert(
    Mode == "Modular"
        or Mode == "Standalone"
        or Mode == "Both",
    "Invalid regression mode"
)

local Runner = TestRunner.new()

-- Initial suite registration

Runner:RegisterSuite({
    Name = "Public API",
    ExpectedTests = 13,
    Run = require(Suites.PublicAPI),
})

-- Distribution configuration

local Distributions = {}

if Mode == "Modular" or Mode == "Both" then
    local Modular =
        ReplicatedStorage:WaitForChild("AstralFlow")

    table.insert(Distributions, {
        Name = "Modular",
        Library = require(Modular),

        Animation = require(
            Modular.Utilities.Tween
        ),
    })
end

if Mode == "Standalone" or Mode == "Both" then
    local Standalone =
        ReplicatedStorage:WaitForChild(
            "AstralFlowStandalone"
        )

    table.insert(Distributions, {
        Name = "Standalone",
        Library = require(Standalone),
    })
end

-- Execute all registered suites.

local Summary = Runner:Run(Distributions)

assert(
    Summary.Success,
    "[AstralFlow] Centralized regression failed"
)
