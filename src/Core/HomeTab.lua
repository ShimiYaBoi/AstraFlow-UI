--!strict
-- AstralFlow UI | Core/HomeTab.lua
-- Owns the optional home tab; Navigation owns its registration and selection.

local Navigation = require(script.Parent.Navigation)
local Dashboard = require(script.Parent.Parent.Home.Dashboard)
local PageManager = require(script.Parent.Parent.Home.PageManager)
local Configuration = require(script.Parent.Parent.Home.Configuration)
local InformationCard = require(script.Parent.Parent.Home.InformationCard)
local StatisticsGrid = require(script.Parent.Parent.Home.StatisticsGrid)
local ProviderManager = require(script.Parent.Parent.Home.ProviderManager)
local Environment = require(script.Parent.Parent.Home.Providers.Environment)
local Game = require(script.Parent.Parent.Home.Providers.Game)
local Identity = require(script.Parent.Parent.Home.Providers.Identity)
local FPS = require(script.Parent.Parent.Home.Providers.FPS)
local Ping = require(script.Parent.Parent.Home.Providers.Ping)
local Region = require(script.Parent.Parent.Home.Providers.Region)
local Time = require(script.Parent.Parent.Home.Providers.Time)
local Players = require(script.Parent.Parent.Home.Providers.Players)
local Uptime = require(script.Parent.Parent.Home.Providers.Uptime)

local HomeTab = {}
HomeTab.__index = HomeTab

export type Options = Configuration.Options
export type Config = Configuration.Config
export type Settings = Configuration.Settings
export type Stat = Configuration.Stat
export type RegionMode = Configuration.RegionMode
export type Page = Configuration.Page
export type Entry = Configuration.Entry
export type CustomizationKey = "Name" | "Desc" | "Icon" | "Welcome" | "Greeting" | "SectionName" | "TimeFormat"

-- Luau annotations are not runtime validation. Keep this allowlist limited to
-- mutable metadata; privacy, region mode, stats and pages are not generic options.
local CUSTOMIZATION_KEYS: {[string]: boolean} = table.freeze({
    Name = true, Desc = true, Icon = true, Welcome = true,
    Greeting = true, SectionName = true, TimeFormat = true,
})

local function IsCustomizationKey(Key: any): boolean
    return type(Key) == "string" and CUSTOMIZATION_KEYS[Key] == true
end

export type HomeTabObject = typeof(setmetatable({} :: {
    _tab: Navigation.TabObject?,
    _dashboard: Dashboard.DashboardObject?,
    _settings: Settings?,
    _providers: ProviderManager.ManagerObject?,
    _pageManager: PageManager.ManagerObject?,
    _lastTimeSample: number?,
    _statOrder: {Stat},
    _statTransitions: {[string]: boolean},
}, HomeTab))

-- Called before the window allocates any GUI or changes shared registries.
-- Always return a fresh configuration; never mutate the caller's table.
function HomeTab.ResolveConfig(Home: Config?, Legacy: Config?): Settings?
    return Configuration.Resolve(Home, Legacy)
end

function HomeTab.new(Navigator: Navigation.NavigationObject, Settings: Settings): HomeTabObject
    -- Capture the constructor-only identity policy before any deferred work.
    -- The banner receives the same resolved flags and retains them for life.
    local Anonymous, ShowAvatar = Settings.Anonymous, Settings.ShowAvatar
    local Object = Navigator:CreateTab({Name = Settings.Name, Icon = Settings.Icon})
    Object:_disableEmptyState()
    Object:_setDescription(Settings.Desc)
    local Layout = Dashboard.new(Object.Page, Object._palette, Settings)
    local Pages = if #Settings.Pages > 0 then PageManager.new(Object, Settings.Pages, Object._palette) else nil
    -- Identity is a separate banner provider, not a statistics card.
    local Keys: {string} = {}
    for _, Key in Settings.Stats do table.insert(Keys, Key) end
    if ShowAvatar and not Anonymous then table.insert(Keys, "Identity") end
    local Providers = ProviderManager.new(Keys)
    local Self = setmetatable({
        _tab = Object :: Navigation.TabObject?,
        _dashboard = Layout :: Dashboard.DashboardObject?,
        _settings = Settings :: Settings?,
        _providers = Providers :: ProviderManager.ManagerObject?,
        _pageManager = Pages :: PageManager.ManagerObject?,
        _lastTimeSample = nil :: number?,
        _statOrder = table.clone(Settings.Stats),
        _statTransitions = {} :: {[string]: boolean},
    }, HomeTab)

    -- Only explicit stat removal is a provider lifecycle boundary. Hiding
    -- the Home tab/window itself leaves providers active as before.
    Layout._onCardRemoved = function(Id)
        local Index = table.find(Settings.Stats, Id :: Stat)
        if not Index then return end
        table.remove(Settings.Stats, Index)
        if Id == "Time" then Self._lastTimeSample = nil end
        Providers:_setKeyEnabled(Id, false)
    end
    Layout._onDispose = function()
        Providers:Destroy()
    end

    -- Separate from Navigation's detach callback, which is deliberately
    -- cleared during bulk teardown. Runs even for direct Tab:Destroy().
    Object._onThemeChanged = function(Palette)
        Layout:_applyTheme(Palette)
        if Pages then Pages:_applyTheme(Palette) end
    end
    Object._onDispose = function()
        Self._tab = nil
        Self._dashboard = nil
        Self._settings = nil
        Self._providers = nil
        Self._pageManager = nil
        Self._lastTimeSample = nil
        table.clear(Self._statOrder)
        Providers:Destroy()
        if Pages then Pages:Destroy() end
        Layout:Destroy()
    end

    -- Preserve the original provider startup sequence; visible card order
    -- is still the caller's configured order.
    local StartupOrder: {Stat} = {"FPS", "Ping", "Region", "Time", "Players", "Uptime", "Executor", "Game"}
    for _, Key in StartupOrder do
        local Card = Layout:GetCard(Key)
        if Card then Self:_registerStat(Key, Card) end
    end
    -- Privacy is decided before any thumbnail work is registered. The banner
    -- already displays its resolved name and placeholder synchronously.
    if ShowAvatar and not Anonymous then
        Providers:Register("Identity", function(Context)
            Identity.Start(Context, Anonymous, ShowAvatar)
        end, function(Image)
            Layout._welcome:_setAvatar(Image)
        end)
    end
    Providers:Start()
    return Self
end

-- The same provider registrations and sinks serve initial creation and
-- restored runtime cards. Each registration captures only its own card.
function HomeTab:_registerStat(Key: Stat, Card: InformationCard.CardObject): boolean
    local Providers, Settings = self._providers, self._settings
    if not Providers or not Settings then return false end
    if Key == "FPS" then
        return Providers:Register("FPS", function(Context)
            FPS.Start(Context)
        end, function(Value)
            if Card:IsDestroyed() then return end
            local Text, Tone = FPS.Describe(Value)
            Card:_setMeasurement(Text, Tone)
        end)
    elseif Key == "Ping" then
        return Providers:Register("Ping", function(Context)
            Ping.Start(Context)
        end, function(Value)
            if Card:IsDestroyed() then return end
            local Text, Tone = Ping.Describe(Value)
            Card:_setMeasurement(Text, Tone)
        end)
    elseif Key == "Region" then
        local Mode = Settings.RegionMode
        local Title = Region.DescribeResult(nil, Mode)
        Card:SetTitle(Title)
        return Providers:Register("Region", function(Context)
            -- Anonymous intentionally affects identity only; explicit user
            -- preference keeps country-level region information visible.
            Region.Start(Context, Mode)
        end, function(Value)
            if Card:IsDestroyed() then return end
            local Label, Name, Detail = Region.DescribeResult(Value, Mode)
            if Card:GetTitle() ~= Label then Card:SetTitle(Label) end
            Card:_setMeasurement(Name, "Default")
            if Card:GetDetail() ~= Detail then Card:SetDetail(Detail) end
        end)
    elseif Key == "Time" then
        return Providers:Register("Time", function(Context)
            Time.Start(Context)
        end, function(Value)
            if Card:IsDestroyed() then return end
            self._lastTimeSample = Time.Normalize(Value)
            Card:_setMeasurement(Time.Format(Value, Settings.TimeFormat), "Default")
        end)
    elseif Key == "Players" then
        return Providers:Register("Players", function(Context)
            Players.Start(Context)
        end, function(Value)
            if Card:IsDestroyed() then return end
            Card:_setMeasurement(Players.Describe(Value), "Default")
        end)
    elseif Key == "Uptime" then
        return Providers:Register("Uptime", function(Context)
            Uptime.Start(Context)
        end, function(Value)
            if Card:IsDestroyed() then return end
            Card:_setMeasurement(Uptime.Format(Value), "Default")
        end)
    elseif Key == "Executor" then
        return Providers:Register("Executor", function(Context)
            Environment.Start(Context)
        end, function(Result: Environment.Result)
            if Card:IsDestroyed() then return end
            Card:SetValue(Result.Name)
            Card:SetDetail(if Result.Name and Result.Version then "Version: " .. Result.Version else nil)
        end)
    elseif Key == "Game" then
        return Providers:Register("Game", function(Context)
            Game.Start(Context)
        end, function(Result: Game.Result)
            if Card:IsDestroyed() then return end
            Card:SetValue(Result.Name)
            Card:SetDetail(if Result.PlaceId then "Place ID: " .. string.format("%.0f", Result.PlaceId) else nil)
        end)
    end
    return false
end

function HomeTab:_getVisibleStats(): {Stat}
    local Settings, Layout = self._settings, self._dashboard
    if not Settings or not Layout or Layout._destroyed or not self:GetTab() then return {} end
    return table.clone(Settings.Stats)
end

function HomeTab:_isStatVisible(Key: any): boolean
    if not Configuration._isStat(Key) then return false end
    return table.find(self:_getVisibleStats(), Key) ~= nil
end

function HomeTab:_setStatVisible(Key: Stat, Visible: boolean): boolean
    local Settings, Layout, Providers = self._settings, self._dashboard, self._providers
    if not self:GetTab() or not Settings or not Layout or Layout._destroyed or not Providers or Providers:IsDestroyed() or Providers._stopping then
        return false
    end
    assert(Configuration._isStat(Key), "[AstralFlow] Unknown Home stat: " .. tostring(Key))
    assert(type(Visible) == "boolean", "[AstralFlow] Home stat visibility must be boolean")
    if self._statTransitions[Key] then return false end
    local CurrentIndex = table.find(Settings.Stats, Key)
    if (CurrentIndex ~= nil) == Visible then return true end

    self._statTransitions[Key] = true
    local Ok, Result = pcall(function(): boolean
        if not Visible then
            -- Commit visibility and invalidate the old generation before
            -- destroying its card. Cleanup can reenter or close the window.
            table.remove(Settings.Stats, assert(CurrentIndex))
            if Key == "Time" then self._lastTimeSample = nil end
            Providers:_setKeyEnabled(Key, false)
            if not Layout._destroyed then
                Layout:RemoveCard(Key)
                Layout:_reflow()
            end
            return self:GetTab() ~= nil
        end

        -- A previously omitted stat gets a stable slot at the end, while a
        -- previously hidden one returns to its former relative position.
        local Order = table.find(self._statOrder, Key)
        if Layout:GetCard(Key) then return false end
        if not Providers:_setKeyEnabled(Key, true) then return false end
        local Card = Layout:CreateCard("Stats", Key, StatisticsGrid.ConfigFor(Key))
        if not Order then
            table.insert(self._statOrder, Key)
            Order = #self._statOrder
        end
        local Index = #Settings.Stats + 1
        for I, Other in Settings.Stats do
            local OtherOrder = table.find(self._statOrder, Other)
            if OtherOrder and OtherOrder > Order then
                Index = I
                break
            end
        end
        local NextKey = Settings.Stats[Index]
        table.insert(Settings.Stats, Index, Key)
        if NextKey then Layout:_moveCardBefore(Key, NextKey) end
        if not self:_registerStat(Key, Card) then
            -- Do not leave a visible card with no corresponding registration.
            Layout:RemoveCard(Key)
            Providers:_setKeyEnabled(Key, false)
            Layout:_reflow()
            return false
        end
        Layout:_reflow()
        return true
    end)
    self._statTransitions[Key] = nil
    if not Ok then error(Result, 2) end
    return Result
end

function HomeTab:GetTab(): Navigation.TabObject?
    local Object = self._tab
    if Object and not Object:IsDestroyed() then
        return Object
    end
    return nil
end

function HomeTab:GetConfig(): Settings?
    local Settings = self._settings
    if not Settings or not self:GetTab() then return nil end
    return Configuration.CloneSettings(Settings)
end

-- Only approved string metadata is mutable through these helpers. Identity configuration,
-- changelog pages and provider ownership remain private.
function HomeTab:_getOption(Key: CustomizationKey): string?
    local Settings = self._settings
    if not Settings or not self:GetTab() or not IsCustomizationKey(Key) then return nil end
    return Settings[Key]
end

function HomeTab:_setOption(Key: CustomizationKey, Value: string, Navigator: Navigation.NavigationObject): boolean
    local Object = self:GetTab()
    local Settings, Layout = self._settings, self._dashboard
    if not Object or not Settings or not Layout or Layout._destroyed then return false end
    assert(IsCustomizationKey(Key), "[AstralFlow] Home option is not mutable metadata: " .. tostring(Key))
    assert(type(Value) == "string", "[AstralFlow] Home " .. Key .. " must be a string")
    if Key == "Name" or Key == "SectionName" then
        assert(string.find(Value, "%S") ~= nil, "[AstralFlow] Home " .. Key .. " must be non-blank")
    elseif Key == "TimeFormat" then
        Configuration._resolveTimeFormat(Value)
    end
    if Key == "Name" then
        local Existing = Navigator:GetTab(Value)
        assert(not Existing or Existing == Object, "[AstralFlow] Tab already exists: " .. Value)
    end
    if Settings[Key] == Value then return true end

    if Key == "Name" then
        Object:_setName(Value)
    elseif Key == "Desc" then
        Object:_setDescription(Value)
    elseif Key == "Icon" then
        Object:_setIcon(Value)
    elseif Key == "Welcome" then
        Layout._welcome:_setText(Value, Settings.Greeting)
        Layout:_reflow()
    elseif Key == "Greeting" then
        Layout._welcome:_setText(Settings.Welcome, Value)
        Layout:_reflow()
    elseif Key == "SectionName" then
        Layout._heading.Text = Value
    elseif Key == "TimeFormat" then
        local Card = Layout:GetCard("Time")
        if Card and not Card:IsDestroyed() then
            Card:_setMeasurement(Time.Format(self._lastTimeSample, Value), "Default")
        end
    end
    Settings[Key] = Value
    return true
end

return HomeTab
