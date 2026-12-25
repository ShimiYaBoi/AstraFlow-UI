--!strict
-- AstralFlow UI | Core/HomeTab.lua
-- Owns the optional home tab; Navigation owns its registration and selection.

local Navigation = require(script.Parent.Navigation)
local Dashboard = require(script.Parent.Parent.Home.Dashboard)
local Configuration = require(script.Parent.Parent.Home.Configuration)
local ProviderManager = require(script.Parent.Parent.Home.ProviderManager)
local Environment = require(script.Parent.Parent.Home.Providers.Environment)

local HomeTab = {}
HomeTab.__index = HomeTab

export type Options = Configuration.Options
export type Config = Configuration.Config
export type Settings = Configuration.Settings
export type Stat = Configuration.Stat
export type Page = Configuration.Page
export type Entry = Configuration.Entry

export type HomeTabObject = typeof(setmetatable({} :: {
    _tab: Navigation.TabObject?,
    _dashboard: Dashboard.DashboardObject?,
    _settings: Settings?,
    _providers: ProviderManager.ManagerObject?,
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
    -- Identity is a separate banner provider, not a statistics card.
    local Keys: {string} = {}
    for _, Key in Settings.Stats do table.insert(Keys, Key) end
    table.insert(Keys, "Identity")
    local Providers = ProviderManager.new(Keys)
    local Self = setmetatable({
        _tab = Object :: Navigation.TabObject?,
        _dashboard = Layout :: Dashboard.DashboardObject?,
        _settings = Settings :: Settings?,
        _providers = Providers :: ProviderManager.ManagerObject?,
    }, HomeTab)

    -- Separate from Navigation's detach callback, which is deliberately
    -- cleared during bulk teardown. Runs even for direct Tab:Destroy().
    Object._onThemeChanged = function(Palette)
        Layout:_applyTheme(Palette)
    end
    Object._onDispose = function()
        Self._tab = nil
        Self._dashboard = nil
        Self._settings = nil
        Self._providers = nil
        Providers:Destroy()
        Layout:Destroy()
    end

    -- Register only the requested statistic. The card retains its identity;
    -- the optional version uses the existing expandable detail line.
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
