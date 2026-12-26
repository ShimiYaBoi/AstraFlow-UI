--!strict
-- AstralFlow UI | Home/Configuration.lua
-- Normalize and validate the full declarative Home configuration before GUI creation.
-- This module never creates instances, invokes Build callbacks, or starts providers.

local Configuration = {}

export type RegionMode = "Player" | "Server" | "Auto"

export type Stat = "FPS" | "Ping" | "Executor" | "Game" | "Region" | "Time" | "Players" | "Uptime"

export type Entry = {
    Title: string,
    Tag: string?,
    Date: string?,
    List: {string}?,
    Text: string?,
    Changes: {string}?, -- Legacy alias for List.
    Content: string?, -- Legacy alias for Text.
}

export type Page = {
    Name: string,
    Icon: string?,
    Entries: {Entry}?,
    Content: string?,
    Build: ((Frame) -> ())?,
}

export type Options = {
    Name: string?,
    Desc: string?,
    Icon: string?,
    ShowAvatar: boolean?,
    Anonymous: boolean?,
    RegionMode: RegionMode?,
    Welcome: string?,
    Greeting: string?,
    SectionName: string?,
    Stats: {Stat}?,
    TimeFormat: string?,
    Pages: {Page}?,
}

export type Config = boolean | Options

export type Settings = {
    Name: string,
    Desc: string,
    Icon: string,
    ShowAvatar: boolean,
    Anonymous: boolean,
    RegionMode: RegionMode,
    Welcome: string,
    Greeting: string,
    SectionName: string,
    Stats: {Stat},
    TimeFormat: string,
    Pages: {Page},
}

local DEFAULT_STATS: {Stat} = {"FPS", "Ping", "Executor", "Game", "Region", "Time", "Players", "Uptime"}
table.freeze(DEFAULT_STATS)
local ALLOWED_STATS: {[string]: boolean} = {
    FPS = true, Ping = true, Executor = true, Game = true, Region = true, Time = true, Players = true, Uptime = true,
}
table.freeze(ALLOWED_STATS)
local HOME_FIELDS: {[string]: boolean} = {Name = true, Desc = true, Icon = true, ShowAvatar = true, Anonymous = true, RegionMode = true, Welcome = true, Greeting = true,
    SectionName = true, Stats = true, TimeFormat = true, Pages = true}
local PAGE_FIELDS: {[string]: boolean} = {Name = true, Icon = true, Entries = true, Content = true, Build = true}
local ENTRY_FIELDS: {[string]: boolean} = {Title = true, Tag = true, Date = true, List = true, Text = true, Changes = true, Content = true}

local function Fields(Value: any, Allowed: {[string]: boolean}, Path: string)
    assert(type(Value) == "table", "[AstralFlow] " .. Path .. " must be a table")
    for Key in pairs(Value) do
        assert(type(Key) == "string" and Allowed[Key],
            "[AstralFlow] Unknown " .. Path .. " option: " .. tostring(Key))
    end
end

local function NonBlank(Value: any): boolean
    return type(Value) == "string" and string.find(Value, "%S") ~= nil
end

local function OptionalString(Value: any, Path: string)
    assert(Value == nil or type(Value) == "string", "[AstralFlow] " .. Path .. " must be a string")
end

-- Do not use # alone to validate arrays: sparse and mixed tables must not be
-- silently truncated or accepted in an arbitrary iteration order.
local function ArrayLength(Value: any, Path: string): number
    assert(type(Value) == "table", "[AstralFlow] " .. Path .. " must be an array")
    local Count, Highest = 0, 0
    for Key in pairs(Value) do
        assert(type(Key) == "number" and Key >= 1 and Key % 1 == 0,
            "[AstralFlow] " .. Path .. " must be a dense array")
        Count += 1
        Highest = math.max(Highest, Key)
    end
    assert(Count == Highest, "[AstralFlow] " .. Path .. " must be a dense array")
    return Count
end

function Configuration._isStat(Key: any): boolean
    return type(Key) == "string" and ALLOWED_STATS[Key] == true
end

local function ResolveStats(Value: any): {Stat}
    if Value == nil then return table.clone(DEFAULT_STATS) end
    local Count = ArrayLength(Value, "HomeTab Stats")
    local Result: {Stat} = {}
    local Seen: {[string]: boolean} = {}
    for Index = 1, Count do
        local Key = Value[Index]
        assert(Configuration._isStat(Key),
            "[AstralFlow] Unknown HomeTab stat: " .. tostring(Key))
        assert(not Seen[Key], "[AstralFlow] Duplicate HomeTab stat: " .. Key)
        Seen[Key] = true
        table.insert(Result, Key :: Stat)
    end
    return Result
end

local function ResolveEntries(Value: any): {Entry}
    local Count = ArrayLength(Value, "HomeTab Page Entries")
    local Result: {Entry} = {}
    for Index = 1, Count do
        local Source = Value[Index]
        Fields(Source, ENTRY_FIELDS, "HomeTab Entry")
        assert(NonBlank(Source.Title), "[AstralFlow] HomeTab Entry Title must be a non-blank string")
        OptionalString(Source.Tag, "HomeTab Entry Tag")
        OptionalString(Source.Date, "HomeTab Entry Date")
        OptionalString(Source.Text, "HomeTab Entry Text")
        OptionalString(Source.Content, "HomeTab Entry Content")
        local KindCount = (if Source.Text ~= nil then 1 else 0)
            + (if Source.List ~= nil then 1 else 0)
            + (if Source.Content ~= nil then 1 else 0)
            + (if Source.Changes ~= nil then 1 else 0)
        assert(KindCount == 1, "[AstralFlow] HomeTab Entry requires exactly one of Text, List, Content or Changes")
        local ListSource = if Source.List ~= nil then Source.List else Source.Changes
        local List: {string}? = nil
        if ListSource ~= nil then
            local Count = ArrayLength(ListSource, "HomeTab Entry List")
            local Copy: {string} = {}
            for ItemIndex = 1, Count do
                local Item = ListSource[ItemIndex]
                assert(NonBlank(Item), "[AstralFlow] HomeTab Entry List must contain non-blank strings")
                table.insert(Copy, Item)
            end
            List = Copy
        end
        -- Retain the caller's chosen spelling for compatible snapshots and
        -- round-trip configuration; only one of the four fields is populated.
        table.insert(Result, {
            Title = Source.Title, Tag = Source.Tag, Date = Source.Date,
            List = if Source.List ~= nil then List else nil,
            Changes = if Source.Changes ~= nil then List else nil,
            Text = Source.Text, Content = Source.Content,
        })
    end
    return Result
end

local function ResolvePages(Value: any): {Page}
    if Value == nil then return {} end
    local Count = ArrayLength(Value, "HomeTab Pages")
    local Result: {Page} = {}
    local Seen: {[string]: boolean} = {}
    for Index = 1, Count do
        local Source = Value[Index]
        Fields(Source, PAGE_FIELDS, "HomeTab Page")
        assert(NonBlank(Source.Name), "[AstralFlow] HomeTab Page Name must be a non-blank string")
        assert(not Seen[Source.Name], "[AstralFlow] Duplicate HomeTab Page: " .. Source.Name)
        Seen[Source.Name] = true
        OptionalString(Source.Icon, "HomeTab Page Icon")
        OptionalString(Source.Content, "HomeTab Page Content")
        assert(Source.Build == nil or type(Source.Build) == "function",
            "[AstralFlow] HomeTab Page Build must be a function")
        local KindCount = (if Source.Entries ~= nil then 1 else 0)
            + (if Source.Content ~= nil then 1 else 0)
            + (if Source.Build ~= nil then 1 else 0)
        assert(KindCount == 1, "[AstralFlow] HomeTab Page requires exactly one of Entries, Content or Build")
        table.insert(Result, {
            Name = Source.Name,
            Icon = Source.Icon,
            Entries = if Source.Entries ~= nil then ResolveEntries(Source.Entries) else nil,
            Content = Source.Content,
            Build = Source.Build,
        })
    end
    return Result
end

function Configuration._resolveTimeFormat(Value: any): string
    if Value == nil then return "%H:%M" end
    assert(NonBlank(Value), "[AstralFlow] HomeTab TimeFormat must be a non-blank string")
    -- Validate using the same formatter that the future clock provider will use.
    -- A fixed sample timestamp avoids relying on the machine's current time.
    local OK, Sample = pcall(os.date, Value, 946684800)
    assert(OK and type(Sample) == "string", "[AstralFlow] HomeTab TimeFormat must produce a string")
    return Value
end

function Configuration.Resolve(Home: Config?, Legacy: Config?): Settings?
    assert(Home == nil or Legacy == nil, "[AstralFlow] Specify either Home or HomeTab, not both")
    local Source = if Home ~= nil then Home else Legacy
    assert(Source == nil or type(Source) == "boolean" or type(Source) == "table",
        "[AstralFlow] HomeTab requires a boolean or options table")
    if Source == nil or Source == false then return nil end

    local Options: Options = if type(Source) == "table" then Source else {}
    Fields(Options, HOME_FIELDS, "HomeTab")
    assert(Options.Name == nil or NonBlank(Options.Name), "[AstralFlow] HomeTab Name must be a non-blank string")
    assert(Options.SectionName == nil or NonBlank(Options.SectionName), "[AstralFlow] HomeTab SectionName must be a non-blank string")
    OptionalString(Options.Desc, "HomeTab Desc")
    OptionalString(Options.Icon, "HomeTab Icon")
    assert(Options.ShowAvatar == nil or type(Options.ShowAvatar) == "boolean",
        "[AstralFlow] HomeTab ShowAvatar must be a boolean")
    assert(Options.Anonymous == nil or type(Options.Anonymous) == "boolean",
        "[AstralFlow] HomeTab Anonymous must be a boolean")
    OptionalString(Options.Welcome, "HomeTab Welcome")
    OptionalString(Options.Greeting, "HomeTab Greeting")

    local Mode = Options.RegionMode
    assert(Mode == nil or Mode == "Player" or Mode == "Server" or Mode == "Auto",
        "[AstralFlow] HomeTab RegionMode must be Player, Server, or Auto")

    return {
        Name = Options.Name or "Home",
        Desc = Options.Desc or "Session",
        Icon = Options.Icon or "house",
        ShowAvatar = if Options.ShowAvatar == nil then true else Options.ShowAvatar,
        Anonymous = Options.Anonymous == true,
        RegionMode = Mode or "Player",
        Welcome = Options.Welcome or "Hello, ",
        Greeting = Options.Greeting or "Good to see you.",
        SectionName = Options.SectionName or "System info",
        Stats = ResolveStats(Options.Stats),
        TimeFormat = Configuration._resolveTimeFormat(Options.TimeFormat),
        Pages = ResolvePages(Options.Pages),
    }
end

-- Return a detached snapshot of already normalized settings. Build functions
-- are intentionally preserved by identity, but all configuration tables are
-- copied. This never validates again or executes caller callbacks.
function Configuration.CloneSettings(Source: Settings): Settings
    local Copy = table.clone(Source)
    Copy.Stats = table.clone(Source.Stats)
    Copy.Pages = {}
    for _, Page in Source.Pages do
        local PageCopy = table.clone(Page)
        local Entries = Page.Entries
        if Entries then
            local EntryCopies: {Entry} = {}
            for _, Entry in Entries do
                local EntryCopy = table.clone(Entry)
                if Entry.List then EntryCopy.List = table.clone(Entry.List) end
                local Changes = Entry.Changes
                if Changes then EntryCopy.Changes = table.clone(Changes) end
                table.insert(EntryCopies, EntryCopy)
            end
            PageCopy.Entries = EntryCopies
        end
        table.insert(Copy.Pages, PageCopy)
    end
    return Copy
end

return Configuration
