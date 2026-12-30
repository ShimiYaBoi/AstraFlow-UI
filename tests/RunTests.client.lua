
local RS = game:GetService("ReplicatedStorage")

local Runner = require(script.Parent.TestRunner).new()
local Suites = script.Parent.Suites

local Mode = "Both"
local OnlySuites = {}

assert(
	Mode == "Both"
		or Mode == "Modular"
		or Mode == "Standalone"
)

for _, Entry in {
	{"Navigation", 14},
	{"BaseComponent", 20, true},
	{"Button", 25},
	{"Toggle", 32},
	{"Slider", 39},
	{"Input", 43},
	{"Dropdown", 50},
	{"Information", 48},
	{"PublicAPI", 13},
	{"PublicAnimation", 16},
	{"AnimationDiagnostics", 24, true},
	{"MixedIntegration", 30},

	-- Notification regression suites

	{"NotificationFoundation", 24},
	{"NotificationObject", 142, true},
	{"NotificationIntegration", 50, true},
	{"NotificationPublicAPI", 21},

	-- Notification queue regression suites

	{"NotificationQueuedLifecycle", 40, true},
	{"NotificationQueue", 40},
	{"NotificationQueuePublicAPI", 40},
	{"NotificationQueueEdgeCases", 30, true},

	-- Dialog regression suites
	{"DialogFoundation", 60, true},
	{"DialogVisuals", 24, true},
	{"DialogInteraction", 30, true},
	{"DialogWindowIntegration", 40},
	{"DialogEdgeCases", 30},

	-- Interactive Dialog regression suites (direct Dialog.new coverage)
	{"DialogValueManagement", 40, true},
	{"DialogInput", 40, true},
	{"DialogOptions", 40, true},
	{"DialogValidation", 40, true},
	{"DialogInteractiveEdgeCases", 40, true},

	-- Popup regression suites
	{"PopupFoundation", 32, true},
	{"PopupVisuals", 24, true},
	{"PopupMotion", 22, true},
	{"PopupLibraryIntegration", 26},
	{"PopupLayerPriority", 8},

	-- Stage 9.7: unified global notifications and public overlays
	{"GlobalNotificationManager", 26, true},
	{"GlobalNotificationPublicAPI", 25},
	{"GlobalNotificationConfiguration", 30},
	{"PublicOverlayAPI", 20},
	{"UnifiedNotification", 25},
	{"OverlayLifecycleIntegration", 29},

	-- Stage 10.2 final regression
	{"WindowKeybindPublicAPI", 25},
	{"KeyboardRoutingIntegration", 30, true},

	-- Stage 10.3 keybind manager regression
	{"KeybindManagerLifecycle", 25, true},
	{"KeybindRegistry", 25, true},
	{"KeybindConflictPolicies", 30, true},
	{"KeybindConflictFeedback", 25, true},
	{"KeybindManagementPublicAPI", 30},

	-- Stage 10.4 ColorPicker regression
	{"ColorPickerValue", 30, true},
	{"ColorPickerVisual", 30},
	{"ColorPickerDrag", 30},
	{"ColorPickerInput", 30},
	{"ColorPickerIntegration", 30},

	-- Stage 10.5 ProgressBar regression
	{"ProgressBarValue", 30, true},
	{"ProgressBarVisual", 30},
	{"ProgressBarAnimation", 30},
	{"ProgressBarIndeterminate", 30},
	{"ProgressBarIntegration", 30},

	-- Stage 10.6 advanced integration regression
	{"AdvancedCrossComponent", 30},
	{"SharedInteraction", 40},
	{"AdvancedLifecycle", 30},
	{"DialogOptionIcons", 10},

	-- Stage 11.1 window size constraints regression
	{"WindowSizeConfiguration", 30},
	{"WindowResizeConstraints", 30},
	{"WindowStateConstraints", 25},

	-- Stage 11.2 runtime window size API regression
	{"WindowSizePublicAPI", 30},
	{"WindowSizeConstraintsPublicAPI", 30},
	{"WindowSizeStateIntegration", 30},

	-- Stage 11.3 touch and native text entry regression
	{"TouchInputLifecycle", 30, true},
	{"WindowPopupTouchIntegration", 30},
	{"ComponentTouchScroll", 30},
	{"TouchTextEntry", 30, true},

	-- Stage 11.4 responsive window and overlay regression
	{"ResponsiveWindowSizing", 30},
	{"ResponsiveWindowState", 30},
	{"ResponsiveNavigation", 30},
	{"AdaptiveControls", 30},

	-- Stage 11.5 floating toggle regression
	{"FloatingToggleVisual", 30},
	{"FloatingToggleGesture", 35, true},
	{"FloatingTogglePublicAPI", 30},
	{"FloatingToggleIntegration", 30, true},

	-- Stage 11.6 desktop/mobile cross-platform regression
	{"DesktopIntegration", 30, true},
	{"PhoneTabletIntegration", 30, true},
	{"HybridInputIntegration", 30, true},
	{"OverlayIntegration", 30, true},
	{"CrossPlatformLifecycle", 30, true},
	{"CrossDistributionIntegration", 10},

	-- Stage 12.1 Home architecture regression (both distributions)
	{"HomeTabLifecycle", 30},
	{"HomeInformationCard", 30},
	{"HomeConfiguration", 30},
	{"HomeWelcomeLayout", 30},
	{"HomeStatisticsGrid", 30},
	{"HomeThemeResponsive", 30},
	{"HomePublicAPI", 30},

	-- Stage 12.2 environment, identity, game metadata and provider lifecycle
	{"HomeProviderManager", 30, true},
	{"HomeEnvironmentProvider", 35, true},
	{"HomeIdentity", 35, true},
	{"HomeGameProvider", 30, true},
	{"HomeProviderIntegration", 35, true},
	{"HomeProviderCrossDistribution", 30},

	-- Stage 12.3 FPS, Ping and shared live sampling
	{"HomeSharedSampler", 35, true},
	{"HomeFPSProvider", 35, true},
	{"HomePingProvider", 35, true},
	{"HomePerformanceIntegration", 35, true},
	{"HomePerformanceCrossDistribution", 30},

	-- Stage 12.4 session statistics and integration
	{"HomeRegionProvider", 60, true},
	{"HomeTimeProvider", 35, true},
	{"HomePlayersProvider", 35, true},
	{"HomeUptimeProvider", 35, true},
	{"HomeSessionIntegration", 35, true},
	{"HomeSessionCrossDistribution", 30},

	-- Stage 12.5 Home internal pages and lifecycle
	{"HomePageNavigation", 35, true},
	{"HomeChangelogPage", 30, true},
	{"HomeInformationPage", 25, true},
	{"HomeCustomPage", 35, true},
	{"HomePagesIntegration", 35, true},
	{"HomePagesCrossDistribution", 30},

	-- Stage 12.6 loading regression. Fourth field true opts out of the
	-- legacy test-only constructor policy and exercises the real default.
	{"LoadingLegacyCompatibility", 8},
	{"LoadingFoundation", 30, true, true},
	{"LoadingVisual", 30, true, true},
	{"LoadingProgress", 30, true, true},
	{"LoadingMessages", 30, true, true},
	{"LoadingAnimation", 30, true, true},
	{"LoadingIntegration", 30, true, true},
	{"LoadingCrossDistribution", 30, false, true},

	-- Stage 12.7 final regression (real default-enabled loading).
	{"HomeCustomization", 30, true, true},
	{"PublicFactoryAliases", 25, false, true},
	{"DirectTabComponents", 38, true, true},
	{"HomeStatVisibility", 35, true, true},
	{"HomeIdentityPolicy", 25, true, true},
	{"LoadingPublicAPI", 30, false, true},
	{"PublicAPIRefinementIntegration", 35, false, true},
	-- Stage 13.1 theme architecture regression
	{"ThemeSchema", 30, true, true},
	{"ThemeInheritance", 30, true, true},
	{"ThemeRegistry", 30, false, true},

	-- Stage 13.2 built-in theme palettes and portable integration.
	{"BuiltInMidnightAMOLED", 30, true, true},
	{"BuiltInNordRose", 30, true, true},
	{"BuiltInOceanForest", 30, true, true},
	{"BuiltInThemeIntegration", 48, false, true},

	-- Stage 13.3 custom themes, Obsidian and empty-tab lifecycle.
	{"CustomPaletteValidation", 30, false, true},
	{"CustomThemePublicAPI", 30, false, true},
	{"BuiltInObsidian", 30, true, true},
	{"EmptyTabState", 30, false, true},

	-- Stage 13.4: pure resolver + portable live accent management.
	{"AccentResolution", 30, true, true},
	{"AccentManagement", 30, false, true},
	{"GlobalAccentManagement", 30, false, true},
	{"AccentColorPickerIntegration", 30, false, true},
	{"AccentEdgeCases", 30, false, true},

	-- Stage 13.7: final theme integration and approved UI refinements.
	{"WindowComponentThemeIntegration", 30, false, true},
	{"OverlayThemeIntegration", 30, false, true},
	{"HomeLoadingMobileThemeIntegration", 30, false, true},
	{"FloatingToggleLayerIntegration", 10, false, true},
	{"WindowToggleKeyString", 26, false, true},
	{"WindowToggleKeyStringInput", 4, true, true},
	{"CrossSystemThemeIntegration", 24, false, true},
	{"CrossSystemThemeInput", 6, true, true},

	} do
	if #OnlySuites > 0 and not table.find(OnlySuites, Entry[1]) then continue end
	Runner:RegisterSuite({
		Name = Entry[1],
		ExpectedTests = Entry[2],
		ModularOnly = Entry[3],
		LegacyImmediateWindows = Entry[4] ~= true,
		Run = require(Suites[Entry[1]]),
	})
end

local Distributions = {}

if Mode ~= "Standalone" then
	local M = RS:WaitForChild("AstralFlow")

	table.insert(Distributions, {
		Name = "Modular",
		Library = require(M),
		Animation = require(M.Utilities.Tween),
		BaseComponent = require(
			M.Components.BaseComponent
		),
	})
end

if Mode ~= "Modular" then
	table.insert(Distributions, {
		Name = "Standalone",
		Library = require(
			RS:WaitForChild("AstralFlowStandalone")
		),
	})
end

assert(
	Runner:Run(Distributions).Success,
	"Regression failed"
)

