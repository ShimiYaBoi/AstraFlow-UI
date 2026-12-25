--!strict
-- AstralFlow UI | Core/HomeTab.lua
-- Owns the optional home tab; Navigation owns its registration and selection.

local Navigation = require(script.Parent.Navigation)
local Dashboard = require(script.Parent.Parent.Home.Dashboard)
local PageManager = require(script.Parent.Parent.Home.PageManager)
local Configuration = require(script.Parent.Parent.Home.Configuration)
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

export type HomeTabObject = typeof(setmetatable({} :: {
    _tab: Navigation.TabObject?,
    _dashboard: Dashboard.DashboardObject?,
    _settings: Settings?,
    _providers: ProviderManager.ManagerObject?,
    _pageManager: PageManager.ManagerObject?,
}, HomeTab))

-- Called before the window allocates any GUI or changes shared registries.
-- Always return a fresh configuration; never mutate the caller's table.
function HomeTab.ResolveConfig(Home: Config?, Legacy: Config?): Settings?
    return Configuration.Resolve(Home, Legacy)
end

function HomeTab.new(Navigator: Navigation.NavigationObject, Settings: Settings): HomeTabObject
    local Object = Navigator:CreateTab({Name = Settings.Name, Icon = Settings.Icon})
    Object:_setDescription(Settings.Desc)
    local Layout = Dashboard.new(Object.Page, Object._palette, Settings)
    local Pages = if #Settings.Pages > 0 then PageManager.new(Object, Settings.Pages, Object._palette) else nil
    -- Identity is a separate banner provider, not a statistics card.
    local Keys: {string} = {}
    for _, Key in Settings.Stats do table.insert(Keys, Key) end
    if Settings.ShowAvatar and not Settings.Anonymous then table.insert(Keys, "Identity") end
    local Providers = ProviderManager.new(Keys)
    local Self = setmetatable({
        _tab = Object :: Navigation.TabObject?,
        _dashboard = Layout :: Dashboard.DashboardObject?,
        _settings = Settings :: Settings?,
        _providers = Providers :: ProviderManager.ManagerObject?,
        _pageManager = Pages :: PageManager.ManagerObject?,
    }, HomeTab)

    -- Removing or clearing an existing statistics card stops its provider.
    -- Visibility is intentionally not a lifecycle boundary: providers
    -- remain active while Home is hidden and results are ready on return.
    Layout._onCardRemoved = function(Id)
        if table.find(Settings.Stats, Id) then Providers:Remove(Id) end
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
        Providers:Destroy()
        if Pages then Pages:Destroy() end
        Layout:Destroy()
    end

    -- Register only the requested statistic. The card retains its identity;
    -- the optional version uses the existing expandable detail line.
    local FPSCard = Layout:GetCard("FPS")
    if FPSCard then
        Providers:Register("FPS", function(Context)
            FPS.Start(Context)
        end, function(Value)
            if FPSCard:IsDestroyed() then return end
            local Text, Tone = FPS.Describe(Value)
            FPSCard:_setMeasurement(Text, Tone)
        end)
    end
    local PingCard = Layout:GetCard("Ping")
    if PingCard then
        Providers:Register("Ping", function(Context)
            Ping.Start(Context)
        end, function(Value)
            if PingCard:IsDestroyed() then return end
            local Text, Tone = Ping.Describe(Value)
            PingCard:_setMeasurement(Text, Tone)
        end)
    end
    local RegionCard = Layout:GetCard("Region")
    if RegionCard then
        local Mode = Settings.RegionMode
        local Title = Region.DescribeResult(nil, Mode)
        RegionCard:SetTitle(Title)
        Providers:Register("Region", function(Context)
            -- Anonymous intentionally affects identity only; explicit user
            -- preference keeps country-level region information visible.
            Region.Start(Context, Mode)
        end, function(Value)
            if RegionCard:IsDestroyed() then return end
            local Label, Name, Detail = Region.DescribeResult(Value, Mode)
            if RegionCard:GetTitle() ~= Label then RegionCard:SetTitle(Label) end
            RegionCard:_setMeasurement(Name, "Default")
            if RegionCard:GetDetail() ~= Detail then RegionCard:SetDetail(Detail) end
        end)
    end
    local TimeCard = Layout:GetCard("Time")
    if TimeCard then
        Providers:Register("Time", function(Context)
            Time.Start(Context)
        end, function(Value)
            if TimeCard:IsDestroyed() then return end
            TimeCard:_setMeasurement(Time.Format(Value, Settings.TimeFormat), "Default")
        end)
    end
    local PlayersCard = Layout:GetCard("Players")
    if PlayersCard then
        Providers:Register("Players", function(Context)
            Players.Start(Context)
        end, function(Value)
            if PlayersCard:IsDestroyed() then return end
            PlayersCard:_setMeasurement(Players.Describe(Value), "Default")
        end)
    end
    local UptimeCard = Layout:GetCard("Uptime")
    if UptimeCard then
        Providers:Register("Uptime", function(Context)
            Uptime.Start(Context)
        end, function(Value)
            if UptimeCard:IsDestroyed() then return end
            UptimeCard:_setMeasurement(Uptime.Format(Value), "Default")
        end)
    end
    local ExecutorCard = Layout:GetCard("Executor")
    if ExecutorCard then
        Providers:Register("Executor", function(Context)
            Environment.Start(Context)
        end, function(Result: Environment.Result)
            if ExecutorCard:IsDestroyed() then return end
            ExecutorCard:SetValue(Result.Name)
            ExecutorCard:SetDetail(if Result.Name and Result.Version then "Version: " .. Result.Version else nil)
        end)
    end
    local GameCard = Layout:GetCard("Game")
    if GameCard then
        Providers:Register("Game", function(Context)
            Game.Start(Context)
        end, function(Result: Game.Result)
            if GameCard:IsDestroyed() then return end
            GameCard:SetValue(Result.Name)
            GameCard:SetDetail(if Result.PlaceId then "Place ID: " .. string.format("%.0f", Result.PlaceId) else nil)
        end)
    end
    -- Privacy is decided before any thumbnail work is registered. The banner
    -- already displays its resolved name and placeholder synchronously.
    if Settings.ShowAvatar and not Settings.Anonymous then
        Providers:Register("Identity", function(Context)
            Identity.Start(Context, Settings.Anonymous, Settings.ShowAvatar)
        end, function(Image)
            Layout._welcome:_setAvatar(Image)
        end)
    end
    Providers:Start()
    return Self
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

return HomeTab
