
-- AstralFlow UI
-- Centralized Regression Test Runner

local TestRunner = {}
TestRunner.__index = TestRunner

function TestRunner.new()
    local Self = setmetatable({
        _suites = {},
        _results = {},
        _running = false,
    }, TestRunner)

    return Self
end

-- Suite registration

function TestRunner:RegisterSuite(Config)
    assert(
        not self._running,
        "Cannot register suites during execution"
    )

    assert(type(Config) == "table")
    assert(type(Config.Name) == "string")
    assert(type(Config.Run) == "function")

    assert(
        type(Config.ExpectedTests) == "number"
            and Config.ExpectedTests > 0
            and Config.ExpectedTests % 1 == 0,
        "Invalid expected test count"
    )

    for _, Suite in self._suites do
        assert(
            Suite.Name ~= Config.Name,
            "Duplicate suite: " .. Config.Name
        )
    end

    table.insert(self._suites, {
        Name = Config.Name,
        Run = Config.Run,
        ExpectedTests = Config.ExpectedTests,
        ModularOnly = Config.ModularOnly == true,
    })
end

-- Distribution cleanup

function TestRunner:_cleanup(Library)
    Library:DestroyAll()
    Library:SetDefaultTheme("Dark")

    -- Allow deferred destruction and GUI
    -- lifecycle events to finish.

    for Index = 1, 3 do
        task.wait()
    end

    assert(
        Library:GetWindowCount() == 0,
        "Windows remained after cleanup"
    )
end

-- Individual suite execution

function TestRunner:_runSuite(
    Suite,
    Distribution
)
    local Library = Distribution.Library

    local Result = {
        Name = Suite.Name,
        Distribution = Distribution.Name,
        Expected = Suite.ExpectedTests,
        Passed = 0,
        Failed = 0,
        Total = 0,
        Duration = 0,
        Success = false,
        Errors = {},
    }

    print("--------------------------------")
    print("[SUITE] " .. Suite.Name)
    print("[DIST] " .. Distribution.Name)
    print("--------------------------------")

    local Started = os.clock()

    local Context = {
        Library = Library,
        Distribution = Distribution.Name,
        Animation = Distribution.Animation,
    }

    local Cleanups = {}

    function Context:Defer(Callback)
        assert(type(Callback) == "function")

        table.insert(Cleanups, Callback)
    end

    function Context:Test(Name, Callback)
        Result.Total += 1

        local TestStarted = os.clock()

        local Success, Error = xpcall(
            Callback,
            debug.traceback
        )

        local Duration =
            os.clock() - TestStarted

        if Success then
            Result.Passed += 1

            print(string.format(
                "[PASS] %02d | %s | %.3fs",
                Result.Total,
                Name,
                Duration
            ))
        else
            Result.Failed += 1

            local Message = string.format(
                "[FAIL] %02d | %s | %s",
                Result.Total,
                Name,
                tostring(Error)
            )

            table.insert(
                Result.Errors,
                Message
            )

            warn(Message)
        end

        return Success
    end

    local Success, Error = xpcall(function()
        self:_cleanup(Library)

        Suite.Run(Context)
    end, debug.traceback)

    if not Success then
        table.insert(
            Result.Errors,
            "Suite runtime error: "
                .. tostring(Error)
        )
    end

    -- Run deferred cleanup callbacks in
    -- reverse registration order.

    for Index = #Cleanups, 1, -1 do
        local CleanupSuccess, CleanupError =
            xpcall(
                Cleanups[Index],
                debug.traceback
            )

        if not CleanupSuccess then
            table.insert(
                Result.Errors,
                "Deferred cleanup failed: "
                    .. tostring(CleanupError)
            )
        end
    end

    local CleanupSuccess, CleanupError =
        xpcall(function()
            self:_cleanup(Library)
        end, debug.traceback)

    if not CleanupSuccess then
        table.insert(
            Result.Errors,
            "Library cleanup failed: "
                .. tostring(CleanupError)
        )
    end

    -- Detect missing or accidentally skipped
    -- regression tests.

    if Result.Total ~= Result.Expected then
        table.insert(
            Result.Errors,
            string.format(
                "Test count mismatch: expected %d, executed %d",
                Result.Expected,
                Result.Total
            )
        )
    end

    Result.Duration =
        os.clock() - Started

    Result.Success =
        Result.Failed == 0
        and Result.Passed == Result.Expected
        and Result.Total == Result.Expected
        and #Result.Errors == 0

    print(string.format(
        "[SUITE RESULT] %s: %d/%d | %.2fs",
        Result.Name,
        Result.Passed,
        Result.Expected,
        Result.Duration
    ))

    if not Result.Success then
        warn("[SUITE FAILED] " .. Result.Name)
    end

    table.insert(self._results, Result)

    return Result
end

-- Distribution execution

function TestRunner:Run(Distributions)
    assert(
        not self._running,
        "TestRunner is already running"
    )

    assert(#self._suites > 0, "No suites registered")
    assert(#Distributions > 0, "No distributions selected")

    self._running = true

    table.clear(self._results)

    local Started = os.clock()

    local Success, Error = xpcall(function()
        for _, Distribution in Distributions do
            print("================================")
            print("DISTRIBUTION: " .. Distribution.Name)
            print("================================")

            for _, Suite in self._suites do
                if Suite.ModularOnly
                    and Distribution.Name ~= "Modular"
                then
                    print(
                        "[SKIP] "
                        .. Suite.Name
                        .. " (modular only)"
                    )
                else
                    self:_runSuite(
                        Suite,
                        Distribution
                    )
                end
            end
        end
    end, debug.traceback)

    self._running = false

    local Summary = self:GetSummary()

    Summary.Duration =
        os.clock() - Started

    if not Success then
        Summary.Success = false
        Summary.RunnerError = tostring(Error)

        warn("[RUNNER ERROR] " .. tostring(Error))
    end

    self:PrintSummary(Summary)

    return Summary
end

-- Reporting

function TestRunner:GetSummary()
    local Summary = {
        Suites = #self._results,
        PassedSuites = 0,
        FailedSuites = 0,
        Passed = 0,
        Failed = 0,
        Total = 0,
        Expected = 0,
        Duration = 0,
        Success = #self._results > 0,
        Distributions = {},
    }

    for _, Result in self._results do
        Summary.Passed += Result.Passed
        Summary.Failed += Result.Failed
        Summary.Total += Result.Total
        Summary.Expected += Result.Expected

        Summary.Duration += Result.Duration

        if Result.Success then
            Summary.PassedSuites += 1
        else
            Summary.FailedSuites += 1
            Summary.Success = false
        end

        local Distribution =
            Summary.Distributions[Result.Distribution]

        if not Distribution then
            Distribution = {
                Passed = 0,
                Failed = 0,
                Total = 0,
                Expected = 0,
                Suites = 0,
                FailedSuites = 0,
            }

            Summary.Distributions[Result.Distribution] =
                Distribution
        end

        Distribution.Passed += Result.Passed
        Distribution.Failed += Result.Failed
        Distribution.Total += Result.Total
        Distribution.Expected += Result.Expected
        Distribution.Suites += 1

        if not Result.Success then
            Distribution.FailedSuites += 1
        end
    end

    return Summary
end

function TestRunner:PrintSummary(Summary)
    print("================================")
    print("ASTRALFLOW REGRESSION SUMMARY")
    print("================================")

    for _, Result in self._results do
        print(string.format(
            "[%s] %s | %s | %d/%d",
            if Result.Success then "PASS" else "FAIL",
            Result.Distribution,
            Result.Name,
            Result.Passed,
            Result.Expected
        ))
    end

    print("--------------------------------")

    for Name, Distribution in Summary.Distributions do
        print(string.format(
            "%s: %d/%d | %d failed suites",
            Name,
            Distribution.Passed,
            Distribution.Expected,
            Distribution.FailedSuites
        ))
    end

    print("--------------------------------")

    print(string.format(
        "Suites passed: %d/%d",
        Summary.PassedSuites,
        Summary.Suites
    ))

    print(string.format(
        "Tests passed: %d/%d",
        Summary.Passed,
        Summary.Expected
    ))

    print("Tests executed:", Summary.Total)
    print("Failed assertions:", Summary.Failed)

    print(string.format(
        "Execution time: %.2fs",
        Summary.Duration
    ))

    if Summary.Success then
        print("[SUCCESS] All regression suites passed!")
    else
        warn("[FAILURE] Regression testing failed!")

        for _, Result in self._results do
            for _, Error in Result.Errors do
                warn(string.format(
                    "[%s / %s] %s",
                    Result.Distribution,
                    Result.Name,
                    Error
                ))
            end
        end
    end

    print("================================")
end

return TestRunner
