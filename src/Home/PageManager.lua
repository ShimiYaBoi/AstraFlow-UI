--!strict
-- AstralFlow UI | Home/PageManager.lua
-- Owns Home-only navigation and independently scrolling page shells.
local UserInputService = game:GetService("UserInputService")
local UI = require(script.Parent.Parent.Utilities.Instance)
local Theme = require(script.Parent.Parent.Core.Theme)
local Tab = require(script.Parent.Parent.Core.Tab)
local InteractionManager = require(script.Parent.Parent.Core.InteractionManager)
local Dialog = require(script.Parent.Parent.Overlays.Dialog)
local Configuration = require(script.Parent.Configuration)
local PageNavigation = require(script.Parent.PageNavigation)
local ChangelogPage = require(script.Parent.ChangelogPage)
local InformationPage = require(script.Parent.InformationPage)
local CustomPage = require(script.Parent.CustomPage)

local PageManager = {}
PageManager.__index = PageManager

export type Kind = "Overview" | "Changelog" | "Information" | "Custom"
export type Entry = {
    Index: number, Name: string, Icon: string?, Kind: Kind,
    Config: Configuration.Page?, Scroll: ScrollingFrame,
    Content: Frame?, Placeholder: TextLabel?, Changelog: ChangelogPage.RendererObject?,
    Information: InformationPage.RendererObject?, Custom: CustomPage.RendererObject?,
}
export type ManagerObject = typeof(setmetatable({} :: {
    _tab: Tab.TabObject,
    _pages: {Entry},
    _navigation: PageNavigation.NavigationObject?,
    _active: number,
    _palette: Theme.Palette,
    _connections: {RBXScriptConnection},
    _selectionCallback: ((boolean) -> ())?,
    _previousPosition: UDim2,
    _previousSize: UDim2,
    _destroyed: boolean,
}, PageManager))

local function KindOf(Config: Configuration.Page): Kind
    if Config.Entries ~= nil then return "Changelog" end
    if Config.Content ~= nil then return "Information" end
    return "Custom"
end

local function MakePage(Parent: Instance, Config: Configuration.Page, Index: number, Palette: Theme.Palette): Entry
    local Scroll = UI.Create("ScrollingFrame", {
        Name = "HomeInternalPage" .. tostring(Index), BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 1, -50),
        CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y, ScrollingEnabled = true,
        ScrollBarThickness = 3, ScrollBarImageColor3 = Palette.Accent, ScrollBarImageTransparency = 0.15,
        VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar, ClipsDescendants = true, Visible = false,
    }, Parent) :: ScrollingFrame
    Scroll:SetAttribute("AstralFlowCompact", false)
    UI.Padding(Scroll, 14, 14, 14, 14)
    UI.List(Scroll, {Padding = UDim.new(0, 12)})
    local Content = UI.Create("Frame", {
        Name = "Content", LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, BorderSizePixel = 0,
    }, Scroll) :: Frame
    UI.List(Content, {Padding = UDim.new(0, 8)})
    local Changelog: ChangelogPage.RendererObject? = nil
    local Information: InformationPage.RendererObject? = nil
    local Custom: CustomPage.RendererObject? = nil
    local Kind = KindOf(Config)
    if Config.Entries ~= nil then
        Changelog = ChangelogPage.new(Content, Config.Entries, Palette)
    elseif Config.Content ~= nil then
        Information = InformationPage.new(Content, Config.Content, Palette)
    else
        Custom = CustomPage.new(Content, Config.Name, assert(Config.Build), Palette)
    end
    return {Index = Index, Name = Config.Name, Icon = Config.Icon, Kind = Kind,
        Config = Config, Scroll = Scroll, Content = Content, Placeholder = nil, Changelog = Changelog, Information = Information, Custom = Custom}
end

local function EffectivelyVisible(Root: Instance): boolean
    local Current: Instance? = Root
    while Current do
        if Current:IsA("GuiObject") and not Current.Visible then return false end
        if Current:IsA("ScreenGui") and not Current.Enabled then return false end
        Current = Current.Parent
    end
    return Root:IsDescendantOf(game)
end

local function CancelWithin(Page: ScrollingFrame)
    InteractionManager.CancelWithin(Page)
    local Focused = UserInputService:GetFocusedTextBox()
    if Focused and Focused:IsDescendantOf(Page) then Focused:ReleaseFocus() end
end

function PageManager:_layout()
    if self._destroyed then return end
    local Nav = self._navigation
    if not Nav then return end
    local Compact = self._tab.Page:GetAttribute("AstralFlowCompact") == true
    Nav:SetCompact(Compact)
    local Top = Nav:GetInset()
    for _, Entry in self._pages do
        local Page = Entry.Scroll
        Page.Position = UDim2.fromOffset(0, Top)
        Page.Size = UDim2.new(1, 0, 1, -Top)
        if Entry.Kind ~= "Overview" then
            Page:SetAttribute("AstralFlowCompact", Compact)
            if Entry.Changelog then Entry.Changelog:_setCompact(Compact) end
            if Entry.Information then Entry.Information:_setCompact(Compact) end
            if Entry.Custom then Entry.Custom:_setCompact(Compact) end
            if self._destroyed then return end
            local Padding = Page:FindFirstChildOfClass("UIPadding")
            if Padding then
                local Inset = UDim.new(0, if Compact then 10 else 14)
                Padding.PaddingLeft, Padding.PaddingRight = Inset, Inset
                Padding.PaddingTop, Padding.PaddingBottom = Inset, Inset
            end
        end
    end
end

function PageManager:_syncVisibility()
    if self._destroyed then return end
    local Selected, ActiveIndex = self._tab.IsSelected, self._active
    local function Current(): boolean
        return not self._destroyed and self._tab.IsSelected == Selected and self._active == ActiveIndex
    end
    for Index, Entry in self._pages do
        Entry.Scroll.Visible = Selected and Index == ActiveIndex
        -- Visibility listeners may reenter selection or dispose the window.
        if not Current() then return end
    end
    local Nav = self._navigation
    if Nav then Nav:SetVisible(Selected) end
    if Selected and Current() then
        local Active = self._pages[ActiveIndex]
        if Active and Active.Custom then Active.Custom:Start() end
    end
end

function PageManager:_setTabSelected(Selected: boolean)
    if self._destroyed then return end
    self:_syncVisibility()
    if not self._destroyed and not Selected and not self._tab.IsSelected then
        local Entry = self._pages[self._active]
        if Entry then CancelWithin(Entry.Scroll) end
    end
end

function PageManager:_applyTheme(Palette: Theme.Palette)
    if self._destroyed then return end
    self._palette = Palette
    local Nav = self._navigation
    if Nav then Nav:_applyTheme(Palette) end
    for _, Entry in self._pages do
        if Entry.Kind ~= "Overview" then Entry.Scroll.ScrollBarImageColor3 = Palette.Accent end
        if Entry.Placeholder then Entry.Placeholder.TextColor3 = Palette.Muted end
        if Entry.Changelog then Entry.Changelog:_applyTheme(Palette) end
        if Entry.Information then Entry.Information:_applyTheme(Palette) end
        if Entry.Custom then Entry.Custom:_applyTheme(Palette) end
    end
end

function PageManager:GetPage(Index: number): Entry?
    if self._destroyed or type(Index) ~= "number" or Index % 1 ~= 0 then return nil end
    return self._pages[Index]
end

function PageManager:GetPages(): {Entry}
    return table.clone(self._pages)
end

function PageManager:GetActivePage(): Entry?
    return self:GetPage(self._active)
end

function PageManager:GetActiveIndex(): number?
    return if self._destroyed then nil else self._active
end

-- Internal programmatic selection: valid even while Home is not the active tab.
-- Gesture-facing activation has a separate effective-visibility/modal guard.
function PageManager:Select(Index: number): boolean
    local Target = self:GetPage(Index)
    if not Target then return false end
    if self._active == Index then return true end
    local Previous = self._pages[self._active]
    self._active = Index
    self:_syncVisibility()
    if self._destroyed then return false end
    local Nav = self._navigation
    if Nav and self._active == Index then Nav:SetSelected(Index) end
    -- Never cancel a restored page if a visibility listener reentered selection.
    if Previous and self._active ~= Previous.Index then CancelWithin(Previous.Scroll) end
    return not self._destroyed and self._active == Index
end

function PageManager:_activate(Index: number): boolean
    local Nav = self._navigation
    if self._destroyed or not self._tab.IsSelected or not Nav
        or not EffectivelyVisible(Nav.Root) or Dialog._hasMountedModal() then return false end
    return self:Select(Index)
end

function PageManager.new(Object: Tab.TabObject, Pages: {Configuration.Page}, Palette: Theme.Palette): ManagerObject
    assert(#Pages > 0 and not Object:IsDestroyed(), "[AstralFlow] Home page manager requires an active tab and pages")
    local Parent = assert(Object.Page.Parent, "[AstralFlow] Home tab page is not mounted")
    local Self = setmetatable({
        _tab = Object, _pages = {} :: {Entry}, _navigation = nil :: PageNavigation.NavigationObject?,
        _active = 1, _palette = Palette, _connections = {} :: {RBXScriptConnection},
        _selectionCallback = nil :: ((boolean) -> ())?, _previousPosition = Object.Page.Position,
        _previousSize = Object.Page.Size, _destroyed = false,
    }, PageManager)
    -- Index, not user-visible title, is the internal identity. A configured
    -- page named Overview cannot replace the built-in dashboard.
    table.insert(Self._pages, {Index = 1, Name = "Overview", Icon = "house", Kind = "Overview",
        Config = nil, Scroll = Object.Page, Content = nil, Placeholder = nil, Changelog = nil, Information = nil, Custom = nil})
    local Items: {PageNavigation.Item} = {{Name = "Overview", Icon = "house"}}
    for _, Config in Pages do
        local Entry = MakePage(Parent, Config, #Self._pages + 1, Palette)
        table.insert(Self._pages, Entry)
        table.insert(Items, {Name = Entry.Name, Icon = Entry.Icon})
    end
    Self._navigation = PageNavigation.new(Parent, Items, Palette, function(Index) return Self:_activate(Index) end)
    local function Selected(Active: boolean) Self:_setTabSelected(Active) end
    Self._selectionCallback = Selected
    Object._onSelectionChanged = Selected
    table.insert(Self._connections, Object.Page:GetAttributeChangedSignal("AstralFlowCompact"):Connect(function() Self:_layout() end))
    Self:_layout()
    Self:_syncVisibility()
    return Self
end

function PageManager:IsDestroyed(): boolean return self._destroyed end

function PageManager:Destroy()
    if self._destroyed then return end
    self._destroyed = true
    local Object = self._tab
    if Object._onSelectionChanged == self._selectionCallback then Object._onSelectionChanged = nil end
    self._selectionCallback = nil
    for _, Connection in self._connections do Connection:Disconnect() end
    table.clear(self._connections)
    local Nav = self._navigation
    self._navigation = nil
    if Nav then Nav:Destroy() end
    local Pages = self._pages
    self._pages = {}
    for _, Entry in Pages do
        if Entry.Kind ~= "Overview" then
            Entry.Scroll.Visible = false
            CancelWithin(Entry.Scroll)
            if Entry.Changelog then Entry.Changelog:Destroy() end
            if Entry.Information then Entry.Information:Destroy() end
            if Entry.Custom then Entry.Custom:Destroy() end
            Entry.Scroll:Destroy()
        end
    end
    if not Object:IsDestroyed() then
        Object.Page.Position = self._previousPosition
        Object.Page.Size = self._previousSize
        Object.Page.Visible = Object.IsSelected
    end
end

return PageManager
