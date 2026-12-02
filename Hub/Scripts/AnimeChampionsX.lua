pcall(function()
    game.Players.LocalPlayer.DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Invisicam
end)

getgenv().ConfigurationTable = {}

local FolderConfiguration = "Valkyrie Hub"
local FolderSettings = "Valkyrie Hub/AnimeChampionsX"
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    task.wait()
    LocalPlayer = Players.LocalPlayer
end

local IconValkyrie = "113618080375475"
local IconToggle = "104652274234802"
-- UI = Milenium (UI-Library/Milenium/main.luau)
local LibraryUrl = "https://www.valkyriehub.net/api/raw/milenium-lib"

local SessionToken = { }
local SessionConnections = { }

if type(getgenv().ValkyrieCleanup) == "function" then
    pcall(getgenv().ValkyrieCleanup)
end

-- ScreenGui ของ UI รอบก่อน ๆ ที่ cleanup ลบไม่สำเร็จ (Milenium ตั้งชื่อ "\0" ทุกอัน หาตามชื่อไม่ได้)
if type(getgenv().ValkyrieGuis) == "table" then
    for _, Gui in ipairs(getgenv().ValkyrieGuis) do
        pcall(function() Gui:Destroy() end)
    end
end
getgenv().ValkyrieGuis = { }

getgenv().ValkyrieSession = SessionToken

local function TrackConnection(Connection)
    if Connection then
        table.insert(SessionConnections, Connection)
    end
    return Connection
end

local function Alive()
    return getgenv().ValkyrieSession == SessionToken
end

local filenameConfiguration = FolderConfiguration .. "/" .. "Setting_ACX_" .. LocalPlayer.Name .. ".json"

task.spawn(function()
    if isfolder and makefolder then
        if not isfolder(FolderConfiguration) then makefolder(FolderConfiguration) end
        if not isfolder(FolderSettings) then makefolder(FolderSettings) end
    end
end)

---- ============ Configuration ============ ----


local DefaultConfiguration = {
    ["Transparent"] = true,
    ["AntiAFK"] = true,
    ["AutoRejoin"] = false,
    ["AutoExecutor"] = true,
    ["MinimizeBind"] = "End",
    ["Theme"] = "Valkyrie",
    ["Language"] = "English (US)",
    ["FPSValue"] = 144,
    ["LockFPS"] = false,

    -- Farm
    ["AutoFarm"] = false,
    ["TargetMode"] = "Nearest",
    ["SelectedEnemies"] = { },
    ["IncludeBosses"] = false,
    ["TeleportToTarget"] = true,
    ["StandDistance"] = 25,
    ["TweenSpeed"] = 65,
    ["SearchRange"] = 1500,
    ["AutoAbility"] = true,
    ["CollectDrops"] = true,
    ["AutoOpenChest"] = false,
    ["AutoWorldBoss"] = false,
    ["SkipChestCooldown"] = true,
    ["AutoBossGate"] = false,
    ["BossGateWorld"] = "alien",
    ["BossAfterRun"] = "Challenge Again",
    ["BossStopOnLoss"] = true,
    ["PickerOpen"] = false,

    -- Quest
    ["AutoQuest"] = false,
    ["AutoAcceptQuest"] = false,
    ["AutoClaimQuest"] = false,
    ["QuestMissions"] = true,
    ["QuestMeetNpc"] = true,
    ["QuestRepair"] = false,
    ["MissionLostAt"] = { },

    -- Rewards
    ["AutoDailyBonus"] = false,
    ["AutoMilestones"] = false,
    ["AutoSeasonPass"] = false,
    ["AutoFreeStore"] = false,
    ["AutoGifts"] = false,
    ["AutoCountdownPack"] = false,
    ["Codes"] = "",

    -- Champions
    ["AutoSummon"] = false,
    ["SummonBanner"] = "alien",
    ["SummonCount"] = 10,
    ["SummonKeepGems"] = 0,
    ["SummonStopAt"] = { },
    ["AutoEquipBest"] = false,
    ["AutoDismantle"] = false,
    ["DismantleRarities"] = { },

    -- Raid / Run
    ["AutoRaid"] = false,
    ["RaidTier"] = 1,
    ["AutoRaidCard"] = true,
    ["AutoSkipScenes"] = true,
    ["RunAfter"] = "Return To World",

    -- Misc
    ["TravelWorld"] = "alien",

    -- Upgrade
    ["AutoFuse"] = false,
    ["FuseIgnoreShiny"] = false,
    ["AutoEvolve"] = false,
    ["AutoLock"] = false,
    ["LockRarities"] = { },
    ["LockShiny"] = true,
    ["RerollChampion"] = "",
    ["RerollSlot"] = "1",
    ["RerollWanted"] = { },
    ["AutoReroll"] = false,
    ["AutoBoosters"] = false,
    ["BoosterList"] = { },

    -- Shop / Party / Tips / Webhook
    ["AutoMerchant"] = false,
    ["MerchantBuy"] = { },
    ["MerchantKeepGold"] = 0,
    ["AutoAcceptInvite"] = false,
    ["InviteFriendsOnly"] = true,
    ["InviteName"] = "",
    ["AutoSkipTips"] = false,
    ["WebhookURL"] = "",
    ["WebhookPing"] = "",
    ["WebhookRuns"] = true,
    ["WebhookSummon"] = true,
    ["WebhookMinRarity"] = "Legendary",

    ["BlackScreen"] = false,
    ["BlackoutColor"] = "Black",
    }

local function MergeConfiguration(loaded, defaults)
    for key, defaultValue in pairs(defaults) do
        if type(defaultValue) == "table" then
            loaded[key] = MergeConfiguration(type(loaded[key]) == "table" and loaded[key] or {}, defaultValue)
        else
            if loaded[key] == nil then
                loaded[key] = defaultValue
            end
        end
    end
    return loaded
end

function LoadConfiguration()
    if readfile and isfile and isfile(filenameConfiguration) then
        local data = readfile(filenameConfiguration)
        local success, decoded = pcall(function()
            return HttpService:JSONDecode(data)
        end)

        if success and type(decoded) == "table" then
            getgenv().ConfigurationTable = MergeConfiguration(decoded, DefaultConfiguration)
        else
            getgenv().ConfigurationTable = DefaultConfiguration
        end
    else
        getgenv().ConfigurationTable = DefaultConfiguration
    end
end

function SaveConfiguration()
    if writefile and makefolder then
        if not isfolder(FolderConfiguration) then makefolder(FolderConfiguration) end

        local json = HttpService:JSONEncode(getgenv().ConfigurationTable)
        writefile(filenameConfiguration, json)
    end
end

LoadConfiguration()

local function Config()
    return getgenv().ConfigurationTable
end

---- ============ Library (Milenium + ตัวครอบ) ============ ----
--
-- ไลบรารีจริงคือ Milenium (UI-Library/Milenium/main.luau - API: library:window -> window:tab ->
-- page:column -> column:section -> section:toggle/slider/dropdown/button/label/paragraph/keybind)
-- ส่วนโค้ดข้างล่างทั้งสคริปต์เขียนด้วย API เดิม (Window:Page / Page:Section / Section:Toggle ... +
-- Library.Flags/SetFlags) เลยครอบชั้นบาง ๆ แปลงให้ แทนที่จะไล่แก้ call site ทั้งไฟล์
--
-- หน้าตา: Page = แท็บ 2 คอลัมน์ (Columns) เลื่อนได้, Section = กล่องสูงตามเนื้อหาไปอยู่คอลัมน์ Side
-- Category = หัวข้อคั่นแท็บใน sidebar, Status / Guide = การ์ด paragraph (แถบสีซ้าย + ข้อความหลายบรรทัด)
--
-- สิ่งที่ไลบรารีนี้ไม่มี ตัวครอบทำเองหมด:
--   Flags / SetFlags  - ทะเบียนตัวตั้งค่าของ element (ใช้ปิด toggle ตัวอื่นเวลาเปิดโหมดใหม่)
--   Status            - การ์ด paragraph + สีแถบตามสถานะ + progress bar เป็นตัวอักษร

local LibraryMilenium, Library = nil, nil

do
    -- getgenv().MileniumSource = ทดสอบด้วยไฟล์ในเครื่อง (dex inject) ไม่ต้องอัปขึ้นเว็บก่อน
    local Ok, Source = true, getgenv().MileniumSource
    if type(Source) ~= "string" then
        Ok, Source = pcall(game.HttpGet, game, LibraryUrl, true)
    end

    if not (Ok and type(Source) == "string" and #Source > 500) then
        error(string.format(
            "[ValkyrieHub] %s did not return the UI library (%s, %d bytes -- expected 500+)",
            LibraryUrl,
            Ok and "ok" or tostring(Source),
            Ok and #tostring(Source) or 0
        ), 0)
    end

    local Chunk, Err = loadstring(Source)
    if not Chunk then
        error("[ValkyrieHub] UI library did not compile: " .. tostring(Err), 0)
    end

    LibraryMilenium = Chunk()

    if type(LibraryMilenium) ~= "table" then
        error("[ValkyrieHub] UI library ran but returned " .. typeof(LibraryMilenium), 0)
    end

    Library = {
        Milenium = LibraryMilenium,
        Flags = { },        -- [flag] = ค่าปัจจุบัน
        SetFlags = { },     -- [flag] = function(value) ตั้งค่าจากโค้ด (ยิง callback ให้ด้วย)
        StartOn = { },      -- toggle ที่สร้างมาแบบเปิด (ค่าจาก config) ตามลำดับที่สร้าง - ท้ายสคริปต์เริ่มระบบให้
        Window = nil,       -- { selectTab = function(_, index) } ให้โค้ดท้ายไฟล์เรียกเหมือนเดิม
        MileniumWindow = nil,
        Pages = { },
        ArrangeList = { },  -- กล่องที่จะจัดเรียงอัตโนมัติ (ArrangeSections)
        MinimizeKeybind = nil,
        Visible = true
    }

    -- เปิดให้เรียกจากคอนโซล/สคริปต์อื่นได้ (เช็คสถานะ toggle, สั่งเปิด-ปิดจากนอกสคริปต์)
    getgenv().ValkyrieLibrary = Library

    function Library:SetVisible(Value)
        Library.Visible = Value and true or false

        if Library.MileniumWindow then
            pcall(function() Library.MileniumWindow.toggle_menu(Library.Visible) end)
        end

        -- ให้ปุ่มย่อ (keybind) รู้สถานะล่าสุด ไม่งั้นกดครั้งถัดไปจะสลับกลับทางเดิม = ต้องกดสองที
        if Library.MinimizeKeybind then
            Library.MinimizeKeybind.active = Library.Visible
        end
    end

    function Library:Unload()
        pcall(function() LibraryMilenium:unload_menu() end)
    end

    -- ตัว teardown ตัวเต็มอยู่ท้ายไฟล์ ถ้าโหลดพังกลางทาง (เน็ตหลุด, element ตัวใดตัวหนึ่ง error)
    -- จะไม่ถูกตั้ง แล้วการยิงสคริปต์ซ้ำรอบถัดไปหา ValkyrieCleanup ไม่เจอ -> UI ซ้อนกันสองชุด
    -- ตั้งตัวย่อไว้ก่อนตรงนี้ (มีแค่ทิ้ง UI) ตัวเต็มท้ายไฟล์เขียนทับทีหลัง
    getgenv().ValkyrieCleanup = function()
        getgenv().ValkyrieSession = nil
        pcall(function() Library:Unload() end)
        getgenv().ValkyrieCleanup = nil
    end

    function Library:Notify(Title, Description, Content, Delay)
        pcall(function()
            LibraryMilenium.notifications:create_notification({
                name = Library.Tr(Title),
                info = Library.Tr(Description or Content or ""),
                lifetime = tonumber(Delay) or 5
            })
        end)
    end

    -- ธีมของ Milenium (Milenium, Midnight, Sakura ...) - ค่าเก่าที่เซฟไว้เป็นชื่อธีม Hirimi ("Dark")
    -- ไม่มีในลิสต์ = ใช้ธีมตั้งต้น
    function Library:Themes()
        local List = { }
        for _, Name in ipairs(LibraryMilenium.theme_order or { "Milenium" }) do table.insert(List, Name) end
        return List
    end

    function Library:SetTheme(Name)
        if type(Name) ~= "string" or not (LibraryMilenium.themes and LibraryMilenium.themes[Name]) then return end
        pcall(function() LibraryMilenium:set_theme(Name) end)
    end

    function Library:SetLocale(Name)
        pcall(function() LibraryMilenium:set_language(Name or "en") end)
        for Card in pairs(Library.Cards or { }) do pcall(Card.Render) end
    end

    function Library:AddLanguage(Name, Translations)
        pcall(function() LibraryMilenium:add_translations(Name, Translations) end)
    end

    local AutoFlag = 0

    local function FlagOf(Value)
        if type(Value) == "string" and Value ~= "" then return Value end

        AutoFlag = AutoFlag + 1
        return "ACXAuto" .. AutoFlag
    end

    local function Register(Flag, Default, Setter)
        if type(Flag) ~= "string" then return end
        Library.Flags[Flag] = Default
        Library.SetFlags[Flag] = Setter
    end

    -- ชื่อไอคอน lucide ที่โค้ดใช้ (ของเดิมให้ Hirimi แปลงเอง) -> asset id (ค่าเดียวกับในตาราง icons ของ Hirimi)
    local LucideIcons = {
        ["anchor"] = "10709761530", ["coins"] = "10709811110", ["puzzle"] = "10734930886",
        ["settings"] = "10734950309", ["shield"] = "10734951847", ["skull"] = "10734962068",
        ["swords"] = "10734975692", ["target"] = "10734977012", ["trending-up"] = "10747363465",
        ["users"] = "10747373426", ["wind"] = "10747382750", ["info"] = "10723415903",
        ["activity"] = "10709752035", ["map-pin"] = "10734886004", ["compass"] = "10709811445",
        ["shirt"] = "10734952036", ["flask-conical"] = "10734883986", ["eye"] = "10723346959",
        ["wand-2"] = "10747376349", ["mountain-snow"] = "10734897665", ["list-ordered"] = "10723427199",
    }

    local function IconOf(Icon)
        if Icon == nil then return nil end
        Icon = tostring(Icon)
        if Icon:match("^%d+$") then return "rbxassetid://" .. Icon end
        if LucideIcons[Icon] then return "rbxassetid://" .. LucideIcons[Icon] end
        if Icon:find("://", 1, true) then return Icon end
        return nil
    end

    ---- Status card (label + info แบบ Example ของ Milenium: หัวข้อ + ข้อความหลายบรรทัดข้างใต้) ----

    local StateNames = { Idle = true, Running = true, Waiting = true, Done = true, Error = true }

    -- แปลข้อความที่โค้ดเขียนเอง (การ์ด Status / แจ้งเตือน): Milenium แปลเฉพาะ label ที่ข้อความยังเป็นต้นฉบับ
    -- label ที่โค้ดเขียน Text ใหม่หลุดจากระบบแปลถาวร (ผู้ใช้ 2026-10-03: เปลี่ยนภาษาแล้วเปลี่ยนไม่หมด)
    -- ตรงตัวก่อน แล้วลองรูปแบบที่มีตัวเลข/ชื่อ (Library.Patterns: { รูปแบบ Lua, ข้อความไทยที่ใช้ %1 %2 ... })
    Library.Patterns = { }
    Library.Cards = setmetatable({ }, { __mode = "k" })

    function Library.Tr(Text)
        if type(Text) ~= "string" or Text == "" then return Text end
        local Ok, Out = pcall(function() return LibraryMilenium:translate(Text) end)
        if Ok and type(Out) == "string" and Out ~= Text then return Out end
        if LibraryMilenium.language == "en" then return Text end
        for _, Rule in ipairs(Library.Patterns) do
            local Captures = { Text:match(Rule[1]) }
            if #Captures > 0 then
                return (Rule[2]:gsub("%%(%d)", function(Index)
                    local Value = Captures[tonumber(Index)]
                    return Value and Library.Tr(Value) or ""
                end))
            end
        end
        return Text
    end

    local function MakeStatus(Item, Data)
        local Rows = Data.Rows or { }
        local Card = {
            Name = Data.Name or "Status",
            State = "Idle",
            Values = { },
            Progress = nil,
            HasProgress = Data.Progress and true or false
        }

        -- Data.Seperator = true -> เส้นใต้การ์ด (label seperator ของ Milenium)
        local Handle = Item:label({ name = Card.Name, info = "...", seperator = Data.Seperator })
        local Title = Handle.items[ "name" ]
        local Info = Handle.items[ "info" ]

        local function Render()
            local Lines = { }

            -- ผู้ใช้ไม่อยากเห็นคำว่า Idle: แถวที่ค่าเป็น Idle ไม่แสดง / หัวการ์ดไม่ต่อท้าย • IDLE
            for _, Key in ipairs(Rows) do
                local Value = Card.Values[Key]
                if Value ~= nil and Value ~= "" and tostring(Value) ~= "Idle" then
                    table.insert(Lines, Library.Tr(Key) .. ": " .. Library.Tr(tostring(Value)))
                end
            end

            if Card.HasProgress and Card.Progress then
                local Done, Total = Card.Progress[1], Card.Progress[2]
                local Filled = (Total > 0) and math.clamp(math.floor((Done / Total) * 10 + 0.5), 0, 10) or 0
                table.insert(Lines, string.rep("▰", Filled) .. string.rep("▱", 10 - Filled)
                    .. string.format("  %d/%d", Done, Total))
            end

            if #Lines == 0 then Lines[1] = "-" end

            pcall(function()
                Title.Text = Library.Tr(Card.Name)      -- ไม่ต่อท้ายสถานะ (• RUNNING / WAITING / ERROR / DONE) ตามที่ผู้ใช้สั่ง
                Info.Text = table.concat(Lines, "\n")
            end)
        end

        function Card:SetState(State)
            Card.State = StateNames[State] and State or "Idle"
            Render()
        end

        function Card:Set(Key, Value)
            Card.Values[Key] = Value
            Render()
        end

        function Card:SetProgress(Done, Total)
            Card.Progress = { tonumber(Done) or 0, tonumber(Total) or 0 }
            Render()
        end

        function Card:SetVisibility(Bool)
            pcall(function() Handle.items[ "label" ].Visible = Bool and true or false end)
        end

        -- โค้ดเราเขียน Text เอง = ไม่ให้ Milenium แตะ แล้ววาดใหม่เองตอนเปลี่ยนภาษา
        pcall(function() LibraryMilenium:no_translate(Title) end)
        pcall(function() LibraryMilenium:no_translate(Info) end)
        Card.Render = Render
        Library.Cards[Card] = true

        Render()
        return Card
    end

    ---- element ต่าง ๆ (แปลงชื่อ/รูปแบบ config ให้ตรงกับไลบรารี) ----
    --
    -- Milenium ยิง callback ตั้งแต่ตอนสร้าง element (set(default)) = callback ของเรายิงทันทีตั้งแต่โหลด
    -- ซึ่งไม่ใช่พฤติกรรมที่โค้ดเดิมคาด (toggle ที่เซฟไว้ว่าเปิดจะสั่งเริ่มโหมดทันทีตั้งแต่ยังสร้าง UI
    -- ไม่เสร็จ) - กันด้วยการปิดเสียง callback ระหว่างสร้าง แล้วค่อยเปิดตอนสร้างเสร็จ
    local function Gate(Callback)
        local Ready = false

        return function(...)
            if not Ready then return end
            return Callback(...)
        end, function() Ready = true end
    end

    -- ลิสต์ multi เป็น {"a","b"} อยู่แล้ว (ค่าเก่าแบบ {a = true} ก็แปลงให้)
    local function ToList(Value)
        if type(Value) ~= "table" then
            return (Value ~= nil and Value ~= "") and { Value } or { }
        end

        local List = { }
        for Key, Item2 in pairs(Value) do
            if Item2 == true and type(Key) == "string" then
                table.insert(List, Key)
            elseif type(Key) == "number" and type(Item2) == "string" then
                table.insert(List, Item2)
            end
        end

        table.sort(List)
        return List
    end

    -- เรียงตัวอักษรเหมือนของเดิม (Hirimi sort ตัวเลือกเสมอ) - KeepOrder = true ใช้ลำดับที่ส่งมา
    local function Options(List, KeepOrder)
        local Out = { }
        for _, Value in ipairs(List or { }) do table.insert(Out, Value) end
        if not KeepOrder then table.sort(Out, function(A, B) return tostring(A) < tostring(B) end) end
        return Out
    end

    local function MakeSection(Item)
        local Section = { Item = Item }

        function Section:Toggle(Toggle)
            local Flag = FlagOf(Toggle.Flag)
            local Fire, Open = Gate(function(Value)
                Library.Flags[Flag] = Value
                if Toggle.Callback then Toggle.Callback(Value) end
            end)

            local Handle = Item:toggle({
                name = Toggle.Name or "Toggle",
                info = Toggle.Description,
                flag = Flag,
                type = "toggle",
                default = Toggle.Default and true or false,
                seperator = Toggle.Seperator,
                callback = Fire
            })

            Open()

            local Setter = function(Value)
                Handle.enabled = Value and true or false
                Handle.set(Handle.enabled)
            end
            Register(Toggle.Flag, Toggle.Default and true or false, Setter)
            -- เปิดค้างจาก config = จดไว้ ท้ายสคริปต์ยิง callback ให้ (Gate ไม่ยิงตอนสร้าง = โชว์เปิดแต่ระบบไม่เริ่ม)
            if Toggle.Default and type(Toggle.Flag) == "string" then
                table.insert(Library.StartOn, Toggle.Flag)
            end

            Handle.setValue = function(_, Value) Setter(Value) end
            return Handle
        end

        function Section:Slider(Slider)
            local Flag = FlagOf(Slider.Flag)
            local Fire, Open = Gate(function(Value)
                Library.Flags[Flag] = Value
                if Slider.Callback then Slider.Callback(Value) end
            end)

            local Handle = Item:slider({
                name = Slider.Name or "Slider",
                info = Slider.Description,
                flag = Flag,
                min = Slider.Min or 0,
                max = Slider.Max or 100,
                interval = Slider.Decimals or 1,
                default = Slider.Default or Slider.Min or 0,
                suffix = Slider.Suffix or "",
                seperator = Slider.Seperator,
                callback = Fire
            })

            Open()

            Register(Slider.Flag, Slider.Default, function(Value)
                Handle.set(tonumber(Value) or 0)
            end)

            Handle.setValue = function(_, Value) Handle.set(tonumber(Value) or 0) end
            return Handle
        end

        function Section:Dropdown(Dropdown)
            local Multi = Dropdown.Multi and true or false
            local Flag = FlagOf(Dropdown.Flag)

            local Fire, Open = Gate(function(Value)
                local Out = Multi and ToList(Value) or Value
                Library.Flags[Flag] = Out
                if Dropdown.Callback and Out ~= nil then Dropdown.Callback(Out) end
            end)

            local Handle = Item:dropdown({
                name = Dropdown.Name or "Dropdown",
                info = Dropdown.Description,
                flag = Flag,
                items = Options(Dropdown.Items, Dropdown.KeepOrder),
                multi = Multi,
                default = Multi and ToList(Dropdown.Default) or (Dropdown.Default or ""),
                seperator = Dropdown.Seperator,
                callback = Fire
            })

            Open()

            local function SetValue(Value)
                Handle.set(Multi and ToList(Value) or Value)
            end

            -- ค่าที่เซฟไว้ตอน Roblox ยังแปลตัวเลือก (ผู้เล่นภาษาไทย: "Next" เซฟเป็น "ถัดไป") - ไลบรารีจับคู่กลับเป็น
            -- ตัวเลือกจริงแล้ว -> เขียนทับค่าเดิมเป็นภาษาอังกฤษ (เฉพาะค่าที่มีตัวอักษรไทย ไม่แตะรายการที่ยังโหลดไม่ครบ)
            if Dropdown.Callback and Dropdown.Default ~= nil and Handle.get then
                local Translated = false
                for _, Saved in ipairs(ToList(Dropdown.Default)) do
                    if type(Saved) == "string" and Saved:find("[\128-\255]") then Translated = true end
                end
                local Picked = Handle.get()
                if Translated and Picked ~= nil and Picked ~= "" then
                    pcall(Dropdown.Callback, Multi and ToList(Picked) or Picked)
                end
            end

            Register(Dropdown.Flag, Multi and ToList(Dropdown.Default) or Dropdown.Default, SetValue)

            Handle.setValue = function(_, Value) SetValue(Value) end

            -- โค้ดเดิมเรียก :Refresh(รายการใหม่, ค่าที่เลือก)
            function Handle:Refresh(List, Selected)
                Handle.refresh_options(Options(List, Dropdown.KeepOrder))
                SetValue(Selected)
            end

            return Handle
        end

        -- Colorpicker: Callback(Color3, Alpha) - Default = Color3
        function Section:Colorpicker(Picker)
            local Flag = FlagOf(Picker.Flag)
            local Fire, Open = Gate(function(Color, Alpha)
                Library.Flags[Flag] = Color
                if Picker.Callback then Picker.Callback(Color, Alpha) end
            end)

            local Handle = Item:colorpicker({
                name = Picker.Name or "Color",
                flag = Flag,
                color = Picker.Default or Color3.new(1, 1, 1),
                seperator = Picker.Seperator,
                callback = Fire
            })

            Open()
            return Handle
        end

        function Section:Button(Button)
            return Item:button({
                name = Button.Name or "Button",
                callback = Button.Callback or function() end
            })
        end

        -- เส้นใต้ element (Seperator): Toggle/Label ค่าเริ่มไม่มี, Slider/Dropdown ค่าเริ่มมี - ส่ง true/false ทับได้
        -- เช่น Section:Toggle({ ..., Seperator = true }) / Section:Dropdown({ ..., Seperator = false })
        function Section:Label(Text, Seperator)
            local Handle = Item:label({ name = tostring(Text), seperator = Seperator })

            return {
                SetText = function(_, Value)
                    pcall(function() Handle.items[ "name" ].Text = tostring(Value) end)
                end,
                -- ข้อความใส่สีได้ (<font color="#..">) - ฟอนต์กว้างไม่เท่ากัน ใช้สีแทนป้าย [Done]/[ -- ] ให้ชื่อตรงกัน
                SetRichText = function(_, Value)
                    pcall(function()
                        Handle.items[ "name" ].RichText = true
                        Handle.items[ "name" ].Text = tostring(Value)
                    end)
                end
            }
        end

        -- เส้นคั่นในกล่อง: Divider() = เส้นเปล่า / Divider("หัวข้อ") = หัวข้อ + เส้นใต้
        -- (หัวข้อใช้ label({ seperator = true }) ของ Milenium - เส้นเปล่าสร้าง Frame สูง 1 สีเดียวกัน)
        function Section:Divider(Text)
            if Text ~= nil then
                local Handle = Item:label({ name = tostring(Text), seperator = true })
                return {
                    SetText = function(_, Value)
                        pcall(function() Handle.items[ "name" ].Text = tostring(Value) end)
                    end
                }
            end

            local Line = LibraryMilenium:create("Frame", {
                Parent = Item.items[ "elements" ],
                Name = "\0",
                Size = UDim2.new(1, 1, 0, 1),
                BorderSizePixel = 0,
                BackgroundColor3 = Color3.fromRGB(36, 36, 37)
            })
            return { SetVisible = function(_, Value) Line.Visible = Value end }
        end

        -- ช่องพิมพ์ข้อความ
        -- Milenium ตั้ง LayoutOrder -1 = ขึ้นบนสุดของกล่องเสมอ -> คืนเป็น 0 ให้อยู่ตามลำดับที่สร้างเหมือน element อื่น
        function Section:Textbox(Box)
            local Handle = Item:textbox({
                name = Box.Name or "TextBox",
                placeholder = Box.Placeholder,
                default = Box.Default or "",
                flag = FlagOf(Box.Flag),
                callback = function(Text)
                    if Box.Callback then Box.Callback(Text) end
                end
            })
            pcall(function() Handle.items[ "textbox" ].LayoutOrder = 0 end)
            return Handle
        end

        function Section:Status(Data)
            return MakeStatus(Item, Data or { })
        end

        -- การ์ดวิธีใช้ (ข้อความนิ่ง ไม่มีสถานะ/ค่าล่าสุด)
        -- แปลทีละบรรทัด (ข้อความรวมหลายบรรทัดไม่ตรงคีย์ในพจนานุกรม) + เปลี่ยนตามภาษาที่เลือกทีหลัง
        function Section:Guide(Title, Steps)
            Title = Title or "How to use"
            local function Tr(Text)
                local Ok, Out = pcall(function() return LibraryMilenium:translate(Text) end)
                return Ok and type(Out) == "string" and Out or Text
            end
            local function Info()
                local Lines = { }
                for Index, Step in ipairs(Steps or { }) do
                    table.insert(Lines, string.format("%d. %s", Index, Tr(Step)))
                end
                return table.concat(Lines, "\n")
            end
            local Handle = Item:label({ name = Tr(Title), info = Info() })
            local Items = type(Handle) == "table" and Handle.items
            local function Apply()
                pcall(function()
                    if Items.name then Items.name.Text = Tr(Title) end
                    if Items.info then Items.info.Text = Info() end
                end)
            end
            if Items and type(LibraryMilenium.language_callbacks) == "table" then
                table.insert(LibraryMilenium.language_callbacks, Apply)
                pcall(function() LibraryMilenium:no_translate(Items.name) end)
                pcall(function() LibraryMilenium:no_translate(Items.info) end)
            end
            return Handle
        end

        -- keybind ของ Milenium: กดที่ช่องแล้วกดคีย์ใหม่ = เปลี่ยนคีย์, กดคีย์ = ซ่อน/โชว์หน้าต่าง
        -- (โหมด Toggle - active = หน้าต่างเปิดอยู่) คีย์ใหม่ส่งให้ Callback เหมือนของเดิม
        function Section:Keybind(Keybind)
            local Key = Keybind.Default
            if typeof(Key) ~= "EnumItem" then Key = Enum.KeyCode.End end
            local Flag = FlagOf(Keybind.Flag)

            local Handle
            Handle = Item:keybind({
                name = Keybind.Name or "Keybind",
                flag = Flag,
                key = Key,
                mode = "Toggle",
                default = true,
                callback = function(Active)
                    if Handle then Library:SetVisible(Active) end

                    -- flags อัปเดตหลัง callback - อ่านคีย์ใหม่เฟรมถัดไป
                    task.defer(function()
                        local Now = Handle and Handle.key
                        if typeof(Now) == "EnumItem" and Now ~= Key then
                            Key = Now
                            Library.Flags[Flag] = { Key = tostring(Key) }
                            if Keybind.Callback then Keybind.Callback(Key) end
                        end
                    end)
                end
            })

            Library.MinimizeKeybind = Handle
            Register(Keybind.Flag, { Key = tostring(Key) }, function() end)

            return Handle
        end

        -- จัดกล่องอัตโนมัติ (ผู้ใช้ 2026-11-27 "Slider ก็เอาไว้ด้วยกัน"): จำชนิดของทุก element ที่สร้าง
        -- แล้ว Library.ArrangeSections() เรียงตามชนิด ช่องเลือก > แถบเลื่อน > สวิตช์ > ช่องพิมพ์ > ปุ่ม > ข้อความ
        -- และใส่เส้นกั้นเฉพาะตอนเปลี่ยนชนิด (เส้นเดิมของแต่ละ element ลบทิ้ง) - กล่อง UIListLayout เรียงตาม LayoutOrder
        Section.Entries = { }
        local Rank = { Dropdown = 1, Colorpicker = 1, Slider = 2, Toggle = 3, Keybind = 3, Textbox = 4, Button = 5, Label = 6, Status = 6, Guide = 6, Divider = 6 }
        for Kind, Order in pairs(Rank) do
            local Original = Section[Kind]
            if Original then
                Section[Kind] = function(Self, ...)
                    local Container = Item.items and Item.items[ "elements" ]
                    local Before = { }
                    if Container then for _, Child in ipairs(Container:GetChildren()) do Before[Child] = true end end
                    local Result = table.pack(Original(Self, ...))
                    if Container then
                        for _, Child in ipairs(Container:GetChildren()) do
                            if not Before[Child] and Child:IsA("GuiObject") then
                                local Line = Child:IsA("Frame") and Child.Size.Y.Scale == 0 and Child.Size.Y.Offset == 1 and #Child:GetChildren() == 0
                                table.insert(Section.Entries, { Object = Child, Rank = Order, Line = Line })
                            end
                        end
                    end
                    return table.unpack(Result, 1, Result.n)
                end
            end
        end
        table.insert(Library.ArrangeList, Section)

        return Section
    end

    function Library.ArrangeSections()
        for _, Section in ipairs(Library.ArrangeList) do
            pcall(function()
                local Container = Section.Item.items[ "elements" ]
                local List = { }
                for Index, Entry in ipairs(Section.Entries) do
                    if Entry.Line then
                        Entry.Object:Destroy()
                    elseif Entry.Object.Parent == Container then
                        Entry.Index = Index
                        table.insert(List, Entry)
                    end
                end
                table.sort(List, function(A, B)
                    if A.Rank ~= B.Rank then return A.Rank < B.Rank end
                    return A.Index < B.Index
                end)
                for Position, Entry in ipairs(List) do
                    Entry.Object.LayoutOrder = Position * 2
                    local Next = List[Position + 1]
                    if Next and Next.Rank ~= Entry.Rank then
                        LibraryMilenium:create("Frame", {
                            Parent = Container,
                            Name = "\0",
                            Size = UDim2.new(1, 1, 0, 1),
                            BorderSizePixel = 0,
                            LayoutOrder = Position * 2 + 1,
                            BackgroundColor3 = Color3.fromRGB(36, 36, 37)
                        })
                    end
                end
                Section.Entries = List
            end)
        end
    end

    function Library:Window(Data)
        local Bind = Enum.KeyCode[getgenv().ConfigurationTable.MinimizeBind or "End"] or Enum.KeyCode.End

        -- rbxthumb:// เรนเดอร์ instant ไม่ต้องรอ GetUserThumbnailAsync - รูปหัวผู้เล่นมุมซ้ายล่างแบบ Hirimi
        -- ชื่อซ่อนไว้ (สคริปต์โกงไม่อยากให้ชื่อจริงติดสกรีนช็อต) เหลือแค่รูปหัว
        local Avatar = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", LocalPlayer.UserId)

        local WindowMilenium = LibraryMilenium:window({
            name = "Valkyrie",
            suffix = " Hub",
            gameInfo = "Anime Champions X",
            logo = IconValkyrie,
            info_text = "@velkyriehub",
            profile = { avatar = Avatar, name = "Hidden", desc = "@velkyriehub" },
            search_placeholder = "Search...",
        })

        Library.MileniumWindow = WindowMilenium

        for _, Key in ipairs({ "items", "other", "mobile" }) do
            local Gui = LibraryMilenium[Key]
            if typeof(Gui) == "Instance" then table.insert(getgenv().ValkyrieGuis, Gui) end
        end

        -- ธีมตั้งต้น = Midnight - ค่าที่เซฟไว้ไม่ใช่ธีมของ Milenium (เช่น "Dark" สมัย Hirimi) ก็ใช้ Midnight
        local Config = getgenv().ConfigurationTable
        if not (type(Config.Theme) == "string" and LibraryMilenium.themes and LibraryMilenium.themes[Config.Theme]) then
            Config.Theme = "Valkyrie"
        end
        Library:SetTheme(Config.Theme)

        -- ตัวท้ายไฟล์เรียก Library.Window:selectTab(1) (index นับรวมทุกหมวด ตัวแรกที่สร้าง = 1)
        Library.Window = {
            keybind = Bind,
            selectTab = function(_, Index)
                local Page = Library.Pages[Index]
                if Page and Page.open_tab then Page.open_tab() end
            end
        }

        local Window = { Milenium = WindowMilenium }

        -- หมวดคั่นแท็บใน sidebar (General / Settings)
        function Window:Category(Name)
            WindowMilenium:seperator({ name = Name or "General" })
        end

        function Window:SetTransparency() end

        function Window:Page(Page)
            local Tab = WindowMilenium:tab({
                name = Page.Name or "Tab",
                icon = IconOf(Page.Icon) or "rbxassetid://10734950309",
                lucide = Page.Icon,
            })
            table.insert(Library.Pages, Tab)

            -- แบบ Example อันที่ 4 ของ Milenium: section ซ้อนกันในคอลัมน์ - คอลัมน์ละ Side (Columns ช่อง ของเดิม 2)
            -- คอลัมน์เป็น ScrollingFrame: พื้นที่พอ = ทุกกล่องได้เท่าที่ใช้ แล้วแบ่งที่เหลือเท่า ๆ กัน (กล่องเต็ม
            -- คอลัมน์ ไม่เว้นว่างโหรง) / ไม่พอ = ทุกกล่องสูงเต็มเนื้อหา (ไม่บีบ) แล้วเลื่อนทั้งคอลัมน์แทน
            -- คิดใหม่ทุกครั้งที่เนื้อหาหรือขนาดคอลัมน์เปลี่ยน (padding ล่าง 10, ช่องไฟระหว่างกล่อง 10)
            local Columns, Stacks = { }, { }

            local function Restack(Index)
                local Stack = Stacks[Index]
                local Column = Columns[Index].items[ "column" ]
                local Count = #Stack
                if Count == 0 then return end

                -- AbsoluteSize โดน UIScale ของหน้าต่างคูณแล้ว - Size ต้องใส่หน่วยก่อน scale: เทียบจาก
                -- หัวกล่อง (สูง 28 ตายตัว)
                local Ratio = Stack[1].items[ "button" ].AbsoluteSize.Y / 28
                if Ratio <= 0 then return end

                local Full = Column.AbsoluteSize.Y / Ratio - 10
                local Avail = Full - 10 * (Count - 1)

                local Needs, Total = { }, 0
                for I, Box in ipairs(Stack) do
                    -- กรอบ 2 + หัวกล่อง 28 + ช่องล่าง 5 (scrolling สูง -33) + ระยะขอบบน 10 + รายการ (รวม padding
                    -- ล่างของมันแล้ว) = รายการ + 45
                    local Need = math.max(math.ceil(Box.items[ "elements" ].AbsoluteSize.Y / Ratio) + 45, 70)
                    Needs[I] = Need
                    Total = Total + Need
                end

                local Spare = math.max(Avail - Total, 0) / Count
                for I, Box in ipairs(Stack) do
                    Box.items[ "outline" ].Size = UDim2.new(0, 0, 0, math.floor(Needs[I] + Spare))
                end
            end

            local Queued = { }
            local function QueueRestack(Index)
                if Queued[Index] then return end
                Queued[Index] = true
                task.defer(function()
                    Queued[Index] = false
                    pcall(Restack, Index)
                end)
            end

            -- คอลัมน์ว่างซ่อนไว้ (โผล่ตอนมี section แรก) - หน้าที่มี section เดียว = คอลัมน์เดียวเต็มหน้า
            -- แบบ Hirimi (list layout ของหน้าเป็น Fill คอลัมน์ที่เหลือขยายเต็มเอง)
            for Index = 1, math.max(tonumber(Page.Columns) or 1, 1) do
                Columns[Index] = Tab:column({ scroll = true })
                -- แถบเลื่อนล่องหน (ยังเลื่อนด้วยล้อเมาส์/ลากนิ้วได้ปกติ)
                Columns[Index].items[ "column" ].ScrollBarThickness = 0
                Columns[Index].items[ "column" ].ScrollBarImageTransparency = 1
                Columns[Index].items[ "column" ].Visible = false
                Stacks[Index] = { }

                local ColumnIndex = Index
                Columns[Index].items[ "column" ]:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
                    QueueRestack(ColumnIndex)
                end)
            end

            local Object = { Tab = Tab, Columns = Columns }

            function Object:Section(Data2)
                local Side = math.clamp(tonumber(Data2.Side) or 1, 1, #Columns)
                local Box = Columns[Side]:section({
                    name = Data2.Name or "Section",
                    icon = IconOf(Data2.Icon) or "rbxassetid://10723415903",
                    default = true,
                    size = 1
                })

                Box.items[ "scrolling" ].ScrollBarThickness = 0
                Box.items[ "scrolling" ].ScrollBarImageTransparency = 1
                table.insert(Stacks[Side], Box)
                Columns[Side].items[ "column" ].Visible = true
                Box.items[ "elements" ]:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
                    QueueRestack(Side)
                end)
                QueueRestack(Side)

                return MakeSection(Box)
            end

            return Object
        end

        return Window
    end
end

local LocaleByLanguage = {
    ["English (US)"] = "en",
    ["Thai"] = "th"
}

Library.Patterns = {
    { "^Error: (.+)$", "ผิดพลาด: %1" },
}

local function ApplyLanguage(Name)
    Library:SetLocale(LocaleByLanguage[Name] or "en")
end

-- คำแปลไทยของ UI - Milenium จำข้อความอังกฤษเดิมแล้วสลับตามภาษาที่เลือก (คำเดิมจาก WindUI: แปลโดย Spy)
Library:AddLanguage("th", {
    ["Farm"] = "ฟาร์ม",
    ["Auto Farm"] = "ฟาร์มอัตโนมัติ",
    ["Send your champions at enemy packs one after another"] = "ส่งแชมป์เปี้ยนไปตีฝูงมอนทีละฝูงต่อเนื่อง",
    ["Open Target Picker"] = "เปิดหน้าต่างเลือกมอน",
    ["Options"] = "ตัวเลือก",
    ["Tween To Target"] = "บินไปหาเป้า (Tween)",
    ["Fly to the pack - off = only packs already within reach (about 110 studs)"] = "บินไปหาฝูงมอน - ปิด = ตีเฉพาะฝูงที่อยู่ในระยะ (ประมาณ 110 studs)",
    ["Tween Speed"] = "ความเร็วบิน",
    ["Movement"] = "การเคลื่อนที่",
    ["Teleport To Mob"] = "วาร์ปไปหามอน",
    ["Fly (tween) to the pack - off = only packs already within reach (about 110 studs)"] = "บิน (Tween) ไปหาฝูงมอน - ปิด = ตีเฉพาะฝูงที่อยู่ในระยะ (ประมาณ 110 studs)",
    ["Approach Distance"] = "ระยะเข้าใกล้มอน",
    ["How close to stand from the pack - champions attack from up to about 110 studs"] = "ยืนห่างจากฝูงมอนเท่าไร - แชมป์เปี้ยนตีได้ไกลสุดประมาณ 110 studs",
    ["Only look for packs inside this range"] = "หาฝูงมอนเฉพาะในระยะนี้",
    ["Auto Farm Nearest"] = "ฟาร์มมอนที่ใกล้สุด",
    ["Attack the closest pack, one after another (bosses skipped)"] = "ตีฝูงที่ใกล้สุดต่อกันไปเรื่อย ๆ (ข้ามฝูงบอส)",
    ["Auto Farm Selected"] = "ฟาร์มมอนที่เลือก",
    ["Attack only the enemies picked in Target Picker"] = "ตีเฉพาะมอนที่เลือกไว้ในหน้าต่างเลือกมอน",
    ["Distance"] = "ระยะค้นหา",
    ["Nearest"] = "ใกล้สุด",
    ["Selected"] = "ที่เลือก",
    ["Stand Distance"] = "ระยะยืนห่างจากมอน",
    ["Auto Ability"] = "ใช้สกิลอัตโนมัติ",
    ["Cast every champion ability as soon as it is ready"] = "กดสกิลแชมป์เปี้ยนทุกตัวทันทีที่คูลดาวน์เสร็จ",
    ["Collect Drops"] = "เก็บของดรอป",
    ["Walk over loot after each pack dies"] = "เดินไปเก็บของหลังตีฝูงมอนตาย",
    ["Kills"] = "ฆ่าไปแล้ว",
    ["Farm Settings"] = "ตั้งค่าฟาร์ม",
    ["Combat"] = "การต่อสู้",
    ["Loot"] = "ของรางวัล",
    ["Fly over loot after each pack dies"] = "บินผ่านของดรอปหลังตีฝูงมอนตาย",
    ["Auto Open Chest"] = "เปิดกล่องอัตโนมัติ",
    ["Fly to chests you are allowed to open (boss / event chests) and open them - keyed chests only when you own the key"] = "บินไปเปิดกล่องที่เราเปิดได้ (กล่องบอส / อีเว้นท์) - กล่องที่ต้องใช้กุญแจจะเปิดเฉพาะตอนมีกุญแจ",
    ["Boss"] = "บอส",
    ["World Boss"] = "บอสโลก",
    ["Auto World Boss"] = "ตีบอสโลกอัตโนมัติ",
    ["Attack camp bosses as soon as they are up - goes before normal packs (works without Auto Farm)"] = "ตีบอสแคมป์ทันทีที่เกิด - ตีก่อนฝูงปกติ (ใช้ได้แม้ไม่เปิดฟาร์ม)",
    ["Skip When Chest On Cooldown"] = "ข้ามถ้ากล่องยังติดคูลดาวน์",
    ["Leave a boss alone while its reward chest is still on cooldown for you"] = "ไม่ตีบอสตัวที่กล่องรางวัลของเรายังติดคูลดาวน์",
    ["Boss Gate"] = "ประตูบอส",
    ["Auto Boss Gate"] = "ท้าบอสประตูอัตโนมัติ",
    ["Walk to the boss gate and challenge the boss, then fight it and come back (the gate must be repaired, you must be in that world, the hub must auto-execute after teleport)"] = "เดินไปประตูบอสแล้วกดท้า ตีบอสให้แล้วกลับโลก (ต้องซ่อมประตูแล้ว ต้องอยู่ในโลกนั้น และ hub ต้องรันเองหลังย้ายเซิร์ฟ)",
    ["After Run"] = "หลังจบรอบ",
    ["Stop After A Loss"] = "หยุดเมื่อแพ้",
    ["Out of time / wiped = go back to the world and turn Auto Boss Gate off"] = "หมดเวลา / ทีมตาย = กลับโลกแล้วปิดท้าบอสอัตโนมัติ",
    ["Blackout"] = "ปิดภาพเกม",
    ["Stops drawing the game for AFK farming. Shows a clock and how long the hub has been running"] = "หยุดวาดภาพเกมตอน AFK ฟาร์ม แสดงนาฬิกาและเวลาที่ hub ทำงานมา",
    ["Blackout Color"] = "สีจอ Blackout",
    ["The menu still works while the screen is off"] = "เมนูยังใช้งานได้ตอนปิดภาพ",
    ["Ping"] = "ปิง",
    ["Memory"] = "แรม",
    ["Gold"] = "ทอง",
    ["Gems"] = "เพชร",
    ["Game modules not ready - rejoin and try again"] = "โหลดโมดูลเกมไม่สำเร็จ - เข้าเกมใหม่แล้วลองอีกครั้ง",
    ["Change Language"] = "เปลี่ยนภาษา",
    ["Configuration"] = "การตั้งค่า",
    ["FPS Lock"] = "ล็อก FPS",
    ["FPS Value"] = "ค่า FPS",
    ["Framerate and screen"] = "เฟรมเรตและหน้าจอ",
    ["Interface"] = "หน้าตา",
    ["Language"] = "ภาษา",
    ["Loaded - have fun"] = "โหลดเสร็จแล้ว - ขอให้สนุก",
    ["Minimize Bind"] = "ปุ่มย่อหน้าต่าง",
    ["Select Language"] = "เลือกภาษา",
    ["Settings"] = "ตั้งค่า",
    ["Theme"] = "ธีม",
    ["Window and executor options"] = "ตัวเลือกหน้าต่างและ executor",
    -- Quest / Rewards / Champions / Raid / Upgrade / Shop / Misc (2026-11-27)
    ["Quest"] = "เควส",
    ["Auto Quest"] = "ทำเควสอัตโนมัติ",
    ["Accept quests, kill the quest enemies first, start quest missions and claim the rewards (works without Auto Farm)"] = "รับเควส ตีมอนของเควสก่อน เข้าภารกิจของเควส และกดรับรางวัลให้ (ใช้ได้แม้ไม่เปิดฟาร์ม)",
    ["Start Quest Missions"] = "เข้าภารกิจของเควส",
    ["Open and ready the mission a quest asks for (teleports to the mission - the hub must auto-execute)"] = "เปิดห้องภารกิจที่เควสสั่งแล้วกดพร้อม (ย้ายไปด่าน - hub ต้องรันเองหลังย้ายเซิร์ฟ)",
    ["Talk To Quest NPCs"] = "คุยกับ NPC ของเควส",
    ["Walk to and talk to the NPC a quest asks you to find"] = "เดินไปคุยกับ NPC ที่เควสให้ไปหา",
    ["Repair For Quests"] = "ซ่อมของให้เควส",
    ["Pay gold to repair the object a quest asks for (Strange Wreck, ...)"] = "จ่ายทองซ่อมของที่เควสสั่ง (Strange Wreck ฯลฯ)",
    ["Accept / Claim"] = "รับเควส / ส่งเควส",
    ["Auto Accept Quests"] = "รับเควสอัตโนมัติ",
    ["Take every quest an NPC in this world offers"] = "รับทุกเควสที่ NPC ในโลกนี้เปิดให้รับ",
    ["Auto Claim Quests"] = "ส่งเควสอัตโนมัติ",
    ["Claim finished quests (story + daily)"] = "กดรับรางวัลเควสที่ทำเสร็จ (เนื้อเรื่อง + รายวัน)",
    ["Travel"] = "เดินทาง",
    ["World"] = "โลก",
    ["Travel To World"] = "ไปโลกที่เลือก",
    ["Quest Log"] = "สถานะเควส",

    ["Rewards"] = "รางวัล",
    ["Auto Claim"] = "รับรางวัลอัตโนมัติ",
    ["Daily Bonus"] = "โบนัสรายวัน",
    ["Claim the daily bonus once every daily quest is done"] = "รับโบนัสรายวันเมื่อทำเควสรายวันครบ",
    ["Milestones"] = "ไมล์สโตน",
    ["Claim every ready milestone tier"] = "รับรางวัลไมล์สโตนทุกขั้นที่พร้อม",
    ["Season Pass"] = "ซีซั่นพาส",
    ["Claim every unlocked season pass reward"] = "รับรางวัลซีซั่นพาสทุกขั้นที่ปลดแล้ว",
    ["Free Store Items"] = "ของฟรีในร้าน",
    ["Claim free store products"] = "รับของฟรีในร้านค้า",
    ["Countdown Pack"] = "แพ็คนับถอยหลัง",
    ["Claim the countdown pack when its timer ends"] = "รับแพ็คเมื่อนับถอยหลังครบ",
    ["Gifts"] = "ของขวัญ",
    ["Claim gifts from other players (the game removes you from the free-to-play leaderboards)"] = "รับของขวัญจากผู้เล่นอื่น (เกมจะเอาเราออกจากกระดานอันดับผู้เล่นฟรี)",
    ["Codes"] = "โค้ด",
    ["CODE1, CODE2 ..."] = "โค้ด1, โค้ด2 ...",
    ["Redeem Codes"] = "ใส่โค้ด",
    ["Separate codes with a comma or a space"] = "คั่นแต่ละโค้ดด้วยจุลภาคหรือเว้นวรรค",

    ["Champions"] = "แชมป์เปี้ยน",
    ["Summon"] = "สุ่มแชมป์",
    ["Banner"] = "ตู้สุ่ม",
    ["Summon Amount"] = "จำนวนต่อครั้ง",
    ["Keep Gems"] = "เก็บเพชรไว้อย่างน้อย",
    ["Stop summoning when gems would drop below this"] = "หยุดสุ่มเมื่อเพชรจะต่ำกว่าค่านี้",
    ["Auto Summon"] = "สุ่มอัตโนมัติ",
    ["Keep summoning on the banner (stops when storage is full or gems hit the limit)"] = "สุ่มตู้ไปเรื่อย ๆ (หยุดเมื่อช่องเก็บเต็มหรือเพชรถึงขั้นต่ำ)",
    ["Summon Once"] = "สุ่ม 1 ครั้ง",
    ["Stop When You Get"] = "หยุดเมื่อได้",
    ["Turn Auto Summon off as soon as one of these comes out"] = "ปิดสุ่มอัตโนมัติทันทีที่ได้ระดับที่เลือก",
    ["Team"] = "ทีม",
    ["Auto Equip Best"] = "ใส่ทีมที่ดีที่สุดอัตโนมัติ",
    ["Equip the strongest team (same ranking as the game's Equip Best button)"] = "ใส่ทีมที่แรงที่สุด (จัดอันดับเหมือนปุ่ม Equip Best ของเกม)",
    ["Equip Best Now"] = "ใส่ทีมที่ดีที่สุดเลย",
    ["Dismantle"] = "ย่อยแชมป์",
    ["Rarities"] = "ระดับความหายาก",
    ["Auto Dismantle"] = "ย่อยอัตโนมัติ",
    ["Dismantle champions of the picked rarities - never equipped, locked, shiny or traited ones"] = "ย่อยแชมป์ระดับที่เลือก - ไม่ย่อยตัวที่ใส่อยู่ ล็อกไว้ shiny หรือมี trait",

    ["Raid"] = "เรด",
    ["Tier"] = "ระดับ",
    ["Tier 1 opens first - clear a tier to open the next"] = "ระดับ 1 เปิดก่อน - ผ่านระดับไหนจะเปิดระดับถัดไป",
    ["Auto Raid"] = "เล่นเรดอัตโนมัติ",
    ["Open a raid lobby on the tier and ready up, then fight every stage (raids unlock after the Bounty Hunter quest in Pirate Town)"] = "เปิดห้องเรดตามระดับแล้วกดพร้อม ตีทุกด่านให้ (เรดปลดหลังเควส Bounty Hunter ใน Pirate Town)",
    ["Auto Pick Card"] = "เลือกการ์ดอัตโนมัติ",
    ["Vote the first card between raid stages and ready up"] = "โหวตการ์ดใบแรกระหว่างด่านเรดแล้วกดพร้อม",
    ["Runs"] = "รอบเล่น",
    ["Skip Cutscenes"] = "ข้ามฉาก",
    ["Skip mission dialogue and scenes"] = "ข้ามบทพูดและฉากในภารกิจ",
    ["After Mission / Raid"] = "หลังจบภารกิจ / เรด",

    ["Upgrade"] = "อัปเกรด",
    ["Fuse"] = "รวมดาว",
    ["Evolve"] = "วิวัฒนาการ",
    ["Farming"] = "การฟาร์ม",
    ["Quests & Rewards"] = "เควสและรางวัล",
    ["Auto Fuse"] = "รวมดาวอัตโนมัติ",
    ["Star up champions with their duplicate copies (never eats shiny, locked or equipped copies)"] = "เพิ่มดาวแชมป์ด้วยตัวซ้ำ (ไม่ใช้ตัว shiny ตัวที่ล็อก หรือตัวที่ใส่อยู่)",
    ["Ignore Shiny"] = "ข้ามตัว Shiny",
    ["Leave shiny champions out of fusing completely (they are never used up as copies anyway - this also stops them being the one that gets the star)"] = "ไม่เอาตัว shiny มารวมดาวเลย (ปกติเกมไม่เอา shiny ไปเป็นตัวกินอยู่แล้ว - ปุ่มนี้กันไม่ให้ shiny เป็นตัวรับดาวด้วย)",
    ["Auto Evolve"] = "วิวัฒนาการอัตโนมัติ",
    ["Evolve champions as soon as you have the evolve items (uses the items/gold the game asks for)"] = "วิวัฒนาการแชมป์ทันทีที่ของครบ (ใช้ไอเทม/ทองตามที่เกมกำหนด)",
    ["Lock"] = "ล็อก",
    ["Lock Rarities"] = "ระดับที่จะล็อก",
    ["Lock Shiny"] = "ล็อกตัว shiny",
    ["Also lock every shiny champion"] = "ล็อกแชมป์ shiny ทุกตัวด้วย",
    ["Auto Lock"] = "ล็อกอัตโนมัติ",
    ["Lock champions of the picked rarities so they can't be dismantled or fused away"] = "ล็อกแชมป์ระดับที่เลือก กันโดนย่อยหรือโดนรวมดาว",
    ["Boosters"] = "บูสเตอร์",
    ["Auto Use Boosters"] = "ใช้บูสเตอร์อัตโนมัติ",
    ["Use the picked boosters whenever they run out (needs the booster items)"] = "ใช้บูสเตอร์ที่เลือกทุกครั้งที่หมดเวลา (ต้องมีไอเทมบูสเตอร์)",
    ["Trait Reroll"] = "สุ่ม Trait",
    ["Champion"] = "แชมป์",
    ["Refresh Champions"] = "รีเฟรชรายชื่อแชมป์",
    ["Slot"] = "ช่อง",
    ["Wanted Traits"] = "Trait ที่ต้องการ",
    ["Auto Reroll"] = "สุ่ม Trait อัตโนมัติ",
    ["Reroll the slot with trait tokens until one of the wanted traits lands, then stop"] = "สุ่มช่องนี้ด้วย trait token จนได้ trait ที่ต้องการแล้วหยุด",

    ["Shop"] = "ร้านค้า",
    ["Merchant"] = "พ่อค้า",
    ["Items"] = "ของที่จะซื้อ",
    ["Keep Gold"] = "เก็บทองไว้อย่างน้อย",
    ["Never spend gold below this"] = "ไม่ใช้ทองจนต่ำกว่าค่านี้",
    ["Auto Buy"] = "ซื้ออัตโนมัติ",
    ["Buy as many of the picked items as you can afford (weekly limits respected, merchant must be open)"] = "ซื้อของที่เลือกให้มากที่สุดเท่าที่เงินพอ (ไม่เกินลิมิตรายสัปดาห์ และร้านต้องเปิดอยู่)",
    ["Buy Now"] = "ซื้อเลย",
    ["Craft"] = "คราฟต์",
    ["The game has no craft recipes yet - this fills in when they are added"] = "เกมยังไม่มีสูตรคราฟต์ - จะขึ้นเองเมื่อเกมเพิ่มสูตร",

    ["Misc"] = "อื่น ๆ",
    ["Party"] = "ปาร์ตี้",
    ["Auto Accept Invites"] = "รับคำเชิญอัตโนมัติ",
    ["Join party invites automatically"] = "เข้าปาร์ตี้ที่มีคนเชิญให้อัตโนมัติ",
    ["Friends Only"] = "เฉพาะเพื่อน",
    ["Only accept invites from Roblox friends"] = "รับคำเชิญเฉพาะจากเพื่อนใน Roblox",
    ["Invite Player"] = "เชิญผู้เล่น",
    ["Player name"] = "ชื่อผู้เล่น",
    ["Send Invite"] = "ส่งคำเชิญ",
    ["Tips"] = "ทิป",
    ["Skip Tips"] = "ข้ามทิป",
    ["Mark every game tip as seen so the tip popups stop showing"] = "ตั้งให้ทิปของเกมทุกอันเป็นอ่านแล้ว ป๊อปอัปทิปจะไม่ขึ้นอีก",
    ["Webhook"] = "เว็บฮุก",
    ["Discord Webhook URL"] = "ลิงก์ Discord Webhook",
    ["Ping User ID"] = "ID ผู้ใช้ที่จะแท็ก",
    ["Discord user ID (optional)"] = "ID ผู้ใช้ Discord (ไม่ใส่ก็ได้)",
    ["Send Run Results"] = "ส่งผลการเล่นแต่ละรอบ",
    ["Post every boss / mission / raid result"] = "ส่งผลทุกรอบ บอส / ภารกิจ / เรด",
    ["Send New Champions"] = "ส่งแชมป์ใหม่",
    ["Post new champions of the picked rarity or better (and every shiny)"] = "ส่งแชมป์ใหม่ที่ระดับตั้งแต่ที่เลือกขึ้นไป (และตัว shiny ทุกตัว)",
    ["Minimum Rarity"] = "ระดับขั้นต่ำ",
    ["Send Test"] = "ส่งทดสอบ",
    ["Anti-AFK"] = "กันหลุด AFK",
    ["Auto Rejoin"] = "เข้าเกมใหม่อัตโนมัติ",
    ["Auto Executor"] = "รันสคริปต์อัตโนมัติ",
})

ApplyLanguage(getgenv().ConfigurationTable.Language)

local Window = Library:Window({
    Name = "Valkyrie Hub",
    Logo = IconValkyrie
})

Library:Notify("Valkyrie Hub", "Loaded - have fun", 5)

-- ปุ่มลอยเปิด/ปิดเมนู = โลโก้วงกลมแบบ AA (กลางแถบบน ลากย้ายได้ แตะ = เปิด/ปิด)
do
    local Holder = LibraryMilenium and LibraryMilenium["mobile"]
    local Menu = Library.MileniumWindow
    if Holder and Menu and Menu.toggle_menu then
        local TweenService = game:GetService("TweenService")
        local UserInput = game:GetService("UserInputService")
        local Config = getgenv().ConfigurationTable
        pcall(function() Menu.items["mobile_button"].Visible = false end)

        local Button = Instance.new("TextButton")
        Button.Name = "\0"
        Button.Text = ""
        Button.AutoButtonColor = false
        Button.AnchorPoint = Vector2.new(0.5, 0)
        Button.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        Button.BackgroundTransparency = 1
        Button.ZIndex = 50
        Button.Parent = Holder
        Library.LogoButton = Button

        local Corner = Instance.new("UICorner")
        Corner.CornerRadius = UDim.new(0.5, 0)
        Corner.Parent = Button
        Config.ToggleButtonPos = nil

        local GuiService = game:GetService("GuiService")
        local function Screen() return Holder.AbsoluteSize end
        local function Side()
            local Inset = GuiService:GetGuiInset().Y
            local View = Screen()
            local Small = math.min(View.X, View.Y)
            return math.floor(math.clamp(math.max(Inset - 10, Small * 0.07), 36, 54))
        end
        local function Place(X, Y)
            local View, Size = Screen(), Side()
            if View.X <= 0 or View.Y <= 0 then return end
            X = math.clamp(X, Size / 2 + 4, View.X - Size / 2 - 4)
            Y = math.clamp(Y, 4, View.Y - Size - 4)
            Button.Size = UDim2.fromOffset(Size, Size)
            Button.Position = UDim2.new(X / View.X, 0, Y / View.Y, 0)
        end
        local function Home()
            local Size = Side()
            Place(Screen().X / 2, math.max((GuiService:GetGuiInset().Y - Size) / 2, 4))
        end
        Home()
        TrackConnection(Holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            local P, View = Button.Position, Screen()
            Place(P.X.Scale * View.X, P.Y.Scale * View.Y)
        end))
        local Scale = Instance.new("UIScale")
        Scale.Parent = Button

        local Logo = Instance.new("ImageLabel")
        Logo.Name = "\0"
        Logo.BackgroundTransparency = 1
        Logo.AnchorPoint = Vector2.new(0.5, 0.5)
        Logo.Position = UDim2.fromScale(0.5, 0.5)
        Logo.Size = UDim2.fromScale(1, 1)
        Logo.Image = "rbxassetid://" .. IconToggle
        Logo.ScaleType = Enum.ScaleType.Fit
        Logo.ZIndex = 51
        Logo.Parent = Button
        local LogoCorner = Instance.new("UICorner")
        LogoCorner.CornerRadius = UDim.new(0.5, 0)
        LogoCorner.Parent = Logo

        local function Tween(Object, Time, Goal)
            TweenService:Create(Object, TweenInfo.new(Time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), Goal):Play()
        end
        local function Hover(On)
            Tween(Logo, 0.15, { ImageColor3 = On and Color3.fromRGB(200, 200, 200) or Color3.fromRGB(255, 255, 255) })
        end
        Button.MouseEnter:Connect(function() Hover(true) end)
        Button.MouseLeave:Connect(function() Hover(false) end)

        local function IsPress(Input)
            return Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch
        end
        local Start, StartPos, Moved = nil, nil, false
        Button.InputBegan:Connect(function(Input)
            if not IsPress(Input) then return end
            local View = Screen()
            Start, StartPos, Moved = Input.Position, Vector2.new(Button.Position.X.Scale * View.X, Button.Position.Y.Scale * View.Y), false
            Tween(Scale, 0.08, { Scale = 0.9 })
        end)
        TrackConnection(UserInput.InputChanged:Connect(function(Input)
            if not Start then return end
            if Input.UserInputType ~= Enum.UserInputType.MouseMovement and Input.UserInputType ~= Enum.UserInputType.Touch then return end
            local Delta = Input.Position - Start
            if Delta.Magnitude > 6 then Moved = true end
            if Moved then Place(StartPos.X + Delta.X, StartPos.Y + Delta.Y) end
        end))
        TrackConnection(UserInput.InputEnded:Connect(function(Input)
            if not (Start and IsPress(Input)) then return end
            Start = nil
            Tween(Scale, 0.12, { Scale = 1 })
            if not Moved then
                pcall(Menu.toggle_menu, not LibraryMilenium["items"].Enabled)
            end
        end))

        Menu.set_mobile_button = function(Bool) Button.Visible = Bool == true end
    end
end

---- ============ Game Data (วัดสดผ่าน Dex 2026-11-27, place 78266264678775) ============ ----
--
-- เกมเป็น ECS (jecs + Replecs) มอนไม่มี attribute บนโมเดล อ่านผ่านโมดูลของเกมเอง:
--   Packs.activeSummaries() -> { [pack] = { team = "enemy"/"player", centroid, members = { entity } } }
--   world:get(entity, Components.DisplayName / CharacterLevel / CurrentHealth / CharacterModel)
-- สั่งตี = Network.EngagePack:FireServer(replicator:get_server_entity(pack)) (ตัวเดียวกับคลิกมอนในเกม)
--   server รับเฉพาะ pack ที่อยู่ใกล้ตัวผู้เล่น (ATTACK_ORDER.MAX_DISTANCE 120) -> วาร์ปไปใกล้ก่อน (วาร์ปไม่โดนดึงกลับ)
-- Auto Attack ของเกม (SetAutoAttack) ต้องมี gamepass -> ไม่ใช้
-- สกิลแชมป์ = ClientUnitOrderService.AbilityReady / ActivateAbility(ChampionUID)
-- ดรอป = entity DropInfo (state "idle") เก็บด้วยการยืนทับ landingPosition (ระบบดูดของเกมยิง ClaimDrop ให้เอง)

local Game = { }
do
    local function Req(Path)
        local Ok, Module = pcall(require, Path)
        return Ok and Module or nil
    end
    local Shared = ReplicatedStorage:WaitForChild("Shared", 20)
    local Client = ReplicatedStorage:WaitForChild("Client", 20)
    if Shared and Client then
        Game.World = Req(Shared.ecs.world)
        Game.C = Req(Shared.Components)
        Game.Packs = Req(Shared.combat.Packs)
        Game.Rep = Req(Client.replicator)
        Game.Focus = Req(Client.HostileFocus)
        Game.Orders = Req(Client.services.ClientUnitOrderService)
        Game.Net = Req(ReplicatedStorage.Network)
        Game.Defs = Req(Shared.CharacterDefs)
    end
end

function Game.Ready()
    return Game.World and Game.C and Game.Packs and Game.Rep and Game.Net and true or false
end

function Game.Root()
    local Character = LocalPlayer.Character
    return Character and Character:FindFirstChild("HumanoidRootPart"), Character
end

local function Has(Entity, Component)
    if not Component then return false end
    local Ok, Value = pcall(Game.World.has, Game.World, Entity, Component)
    return Ok and Value == true
end

-- ชื่อโมเดลต้นแบบใน ReplicatedStorage.Characters: โมเดลในโลก หรือ CharacterDefs.get(id).character (มอนโลกอื่นไม่มีโมเดลโหลด)
function Game.ModelName(Entity)
    local Model = Game.World:get(Entity, Game.C.CharacterModel)
    if typeof(Model) == "Instance" then return Model.Name end
    local Id = Game.World:get(Entity, Game.C.Character)
    local Ok, Def = pcall(function() return Game.Defs and Id and Game.Defs.get(Id) end)
    return Ok and type(Def) == "table" and Def.character or nil
end

-- pack ศัตรูที่ยังมีตัวรอดทั้งหมด: { Pack, Centroid, Names = { [ชื่อ] = true }, Lead, Level, Boss, Alive }
function Game.Enemies()
    local List = { }
    if not Game.Ready() then return List end
    local Ok, Summaries = pcall(Game.Packs.activeSummaries)
    if not Ok or type(Summaries) ~= "table" then return List end
    local W, C = Game.World, Game.C
    for Pack, Info in pairs(Summaries) do
        if Info.team == "enemy" and Info.centroid and type(Info.members) == "table" then
            local Entry = { Pack = Pack, Centroid = Info.centroid, Names = { }, Ids = { }, Models = { }, Alive = 0, Level = 0, Boss = false }
            for _, Entity in ipairs(Info.members) do
                local Health = W:get(Entity, C.CurrentHealth)
                -- ตัวที่ไม่มี Targetable (เช่น บอสหมอบ Cowering ใน mission รอฉาก) สั่งตีไม่ได้ - สั่งไปทีมจะยืนนิ่ง
                if Health and Health > 0 and (not C.Targetable or Has(Entity, C.Targetable)) then
                    Entry.Alive += 1
                    local Name = W:get(Entity, C.DisplayName) or W:get(Entity, C.Character) or "?"
                    local Level = tonumber(W:get(Entity, C.CharacterLevel)) or 0
                    Entry.Names[Name] = true
                    local Id = W:get(Entity, C.Character)
                    if Id then Entry.Ids[Id] = true end
                    if not Entry.Models[Name] then Entry.Models[Name] = Game.ModelName(Entity) end
                    if Level >= Entry.Level then Entry.Level, Entry.Lead = Level, Name end
                    if Has(Entity, C.OverworldBoss) then
                        local Info = W:get(Entity, C.OverworldBoss)
                        Entry.Boss, Entry.WorldBoss = true, true
                        Entry.Awake = type(Info) == "table" and Info.awake == true
                        Entry.BossId = W:get(Entity, C.Character)
                    elseif Has(Entity, C.BossFight) then
                        Entry.Boss = true
                    end
                end
            end
            if Entry.Alive > 0 then table.insert(List, Entry) end
        end
    end
    return List
end

function Game.PackAlive(Pack)
    local Ok, Alive = pcall(function()
        return Game.Packs.isLivePack(Pack) and Game.Packs.hasActiveMember(Pack)
    end)
    return Ok and Alive and true or false
end

function Game.Engaged(Pack)
    if not Game.Focus then return false end
    local Ok, Focus = pcall(Game.Focus.resolve)
    return Ok and Focus and Focus.packSet and Focus.packSet[Pack] and true or false
end

---- ============ Auto Farm ============ ----

local Farm = { Running = false, Current = nil, LastFire = 0, LastAbility = 0, Kills = 0 }
local Quest = { Targets = { }, Any = false }

local MapParams = RaycastParams.new()
MapParams.FilterType = Enum.RaycastFilterType.Include

-- ความสูงจากพื้นถึงกลาง HumanoidRootPart (ขา + ครึ่งตัว) + เผื่อ 0.5 กันเท้าจมดิน (ผู้ใช้ 2026-11-27)
local function StandHeight()
    local Root, Character = Game.Root()
    local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
    if not (Root and Humanoid) then return 3.5 end
    local Legs = Humanoid.RigType == Enum.HumanoidRigType.R6 and 2 or Humanoid.HipHeight
    return Root.Size.Y / 2 + Legs + 0.5
end

local function FloorY(Position, Above)
    -- พื้นบางโลกเป็น Terrain ไม่ใช่ part ใน Maps (โลก alien วัดสด) -> หาทั้งสองอย่าง
    local Maps = workspace:FindFirstChild("Maps")
    MapParams.FilterDescendantsInstances = Maps and { Maps, workspace.Terrain } or { workspace.Terrain }
    local Hit = workspace:Raycast(Position + Vector3.new(0, Above or 30, 0), Vector3.new(0, -((Above or 30) + 90), 0), MapParams)
    return Hit and Hit.Position.Y
end

local function Ground(Position)
    local Floor = FloorY(Position)
    return Floor and Vector3.new(Position.X, Floor + StandHeight(), Position.Z) or Position
end

-- Tween แบบ Anime Zero (ขยับ HumanoidRootPart เองทุกเฟรม ปิดชนระหว่างทาง แล้วคืนตอนถึง) แต่ให้ไหลลื่น (ผู้ใช้ 2026-11-27):
--   เส้นทางโค้ง Catmull-Rom ผ่านทุกจุดต่อกันไม่หยุด / ความเร็วคงที่ตามระยะทางจริง (เศษระยะยกไปช่วงถัดไป)
--   เร่งตอนออกตัว ~0.25 วิ / ชะลอ 12 studs สุดท้าย / หันตัวตามทิศเดินแบบค่อย ๆ หมุน
-- Keep() คืน false = หยุดกลางทาง (ปิดฟาร์ม)
local function CatmullRom(P0, P1, P2, P3, T)
    local T2, T3 = T * T, T * T * T
    return 0.5 * ((2 * P1) + (P2 - P0) * T + (2 * P0 - 5 * P1 + 4 * P2 - P3) * T2 + (3 * P1 - P0 - 3 * P2 + P3) * T3)
end

function Farm.Glide(Points, Keep, Timeout)
    local Root = Game.Root()
    if not Root or #Points == 0 then return false end
    local Knots = { Root.Position }
    for _, Point in ipairs(Points) do table.insert(Knots, Point) end
    local Line, Total = { Knots[1] }, 0
    for Index = 1, #Knots - 1 do
        local P0, P1 = Knots[math.max(Index - 1, 1)], Knots[Index]
        local P2, P3 = Knots[Index + 1], Knots[math.min(Index + 2, #Knots)]
        local Steps = math.clamp(math.floor((P2 - P1).Magnitude / 3), 3, 60)
        for Step = 1, Steps do
            local Point = Step == Steps and P2 or CatmullRom(P0, P1, P2, P3, Step / Steps)
            Total += (Point - Line[#Line]).Magnitude
            table.insert(Line, Point)
        end
    end

    -- ยกทุกจุดบนเส้นทางให้อยู่เหนือพื้น (เส้นตรง/โค้งระหว่างจุดชอบมุดเนิน) / ตอนบินเช็คซ้ำทุกเฟรมอีกชั้น
    local Stand = StandHeight()
    for Number = 2, #Line do
        local Floor = FloorY(Line[Number], 40)
        if Floor and Line[Number].Y < Floor + Stand then
            Line[Number] = Vector3.new(Line[Number].X, Floor + Stand, Line[Number].Z)
        end
    end

    local Deadline = os.clock() + (Timeout or 60)
    local Ghost, Position, Index, Left, Elapsed = { }, Knots[1], 2, Total, 0
    local Arrived = false
    while os.clock() < Deadline and Alive() and (not Keep or Keep()) do
        Root = Game.Root()
        if not Root then break end
        for _, Part in ipairs(Root.Parent:GetDescendants()) do
            if Part:IsA("BasePart") and Part.CanCollide then
                Part.CanCollide = false
                table.insert(Ghost, Part)
            end
        end
        local Dt = math.min(RunService.Heartbeat:Wait(), 0.1)
        Root = Game.Root()
        if not Root then break end
        Elapsed += Dt
        local Factor = math.min(1, 0.3 + Elapsed * 2.8)
        if Left < 12 then Factor = math.min(Factor, math.max(0.3, Left / 12)) end
        local Budget = (tonumber(Config().TweenSpeed) or 65) * Factor * Dt
        local From = Position
        while Budget > 0 and Index <= #Line do
            local Segment = Line[Index] - Position
            local Length = Segment.Magnitude
            if Length <= Budget then
                Position, Budget, Left, Index = Line[Index], Budget - Length, Left - Length, Index + 1
            else
                Position, Left, Budget = Position + Segment.Unit * Budget, Left - Budget, 0
            end
        end
        local Floor = FloorY(Position, 40)
        if Floor and Position.Y < Floor + Stand then
            Position = Vector3.new(Position.X, Floor + Stand, Position.Z)
        end
        local Flat = Vector3.new(Position.X - From.X, 0, Position.Z - From.Z)
        local Rotation = Root.CFrame.Rotation
        if Flat.Magnitude > 0.01 then
            Rotation = Rotation:Lerp(CFrame.lookAt(Vector3.zero, Flat.Unit), math.min(1, Dt * 8))
        end
        Root.AssemblyLinearVelocity = Vector3.zero
        Root.CFrame = CFrame.new(Position) * Rotation
        if Index > #Line then
            Arrived = true
            break
        end
    end
    for _, Part in ipairs(Ghost) do
        if Part.Parent then Part.CanCollide = true end
    end
    return Arrived
end

function Farm.TweenTo(Position, Keep, Timeout)
    return Farm.Glide({ Position }, Keep, Timeout)
end

local function Farming() return Farm.Active and Farm.Active() or Config().AutoFarm == true end

---- Footer: แผ่นใสใต้เท้าตอนฟาร์ม (ผู้ใช้ 2026-11-27, แบบ King Legacy) ----
-- ยืนบนแผ่นได้ทั้งตอนบินและตอนยืนรอ = ไม่เล่นท่าตก / CanQuery = false -> raycast (เมาส์, หาพื้น) ไม่ชนแผ่นนี้
-- ตอนบิน (ปิดชน + เลื่อน CFrame) Humanoid ชอบสะดุดเข้า FallingDown (วัดสด) -> ปิด state ล้ม/ตกระหว่างฟาร์ม
-- แล้วสั่งกลับเป็น Running / FooterHide คืนค่า state + ลบแผ่น (ปิดฟาร์ม / ตาย / unload)
Farm.Footer = { Size = Vector3.new(4, 0.2, 4), States = { "FallingDown", "Ragdoll", "Freefall", "Climbing" } }

function Farm.FooterHide()
    local Footer = Farm.Footer
    if Footer.Held then
        local Held = Footer.Held
        Footer.Held = nil
        pcall(function()
            for _, Name in ipairs(Footer.States) do Held:SetStateEnabled(Enum.HumanoidStateType[Name], true) end
        end)
    end
    if Footer.Part then
        local Part = Footer.Part
        Footer.Part = nil
        pcall(Part.Destroy, Part)
    end
end

function Farm.FooterPlace()
    local Root, Character = Game.Root()
    local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
    if not (Root and Humanoid) or Humanoid.Health <= 0 or Humanoid.Sit then return Farm.FooterHide() end
    local Footer = Farm.Footer
    local Part = Footer.Part
    if not (Part and Part.Parent) then
        Part = Instance.new("Part")
        Part.Name = "\0"
        Part.Size = Footer.Size
        Part.Anchored, Part.CanCollide, Part.CanTouch, Part.CanQuery = true, true, false, false
        Part.Transparency, Part.CastShadow = 1, false
        Part.Parent = workspace
        Footer.Part = Part
    end
    local Legs = Humanoid.RigType == Enum.HumanoidRigType.R6 and 2 or Humanoid.HipHeight
    Part.CFrame = CFrame.new(Root.Position - Vector3.new(0, Root.Size.Y / 2 + Legs + Footer.Size.Y / 2, 0))
    if Footer.Held ~= Humanoid then
        Footer.Held = Humanoid
        for _, Name in ipairs(Footer.States) do Humanoid:SetStateEnabled(Enum.HumanoidStateType[Name], false) end
    end
    local State = Humanoid:GetState()
    if State == Enum.HumanoidStateType.FallingDown or State == Enum.HumanoidStateType.Ragdoll or State == Enum.HumanoidStateType.Freefall or State == Enum.HumanoidStateType.Climbing then
        Humanoid:ChangeState(Enum.HumanoidStateType.Running)
    end
end

function Farm.FooterStart()
    if Farm.FooterConnection then return end
    Farm.FooterConnection = TrackConnection(RunService.Heartbeat:Connect(function()
        if Alive() and Farm.Active() then
            pcall(Farm.FooterPlace)
        else
            Farm.FooterHide()
            if Farm.FooterConnection then
                Farm.FooterConnection:Disconnect()
                Farm.FooterConnection = nil
            end
        end
    end))
end

-- จุดยืนห่างฝูง StandDistance (ฝั่งที่ตัวเราอยู่) บนพื้น
function Farm.SpotFor(Center, From)
    local Away = (From or Center + Vector3.new(1, 0, 0)) - Center
    Away = Vector3.new(Away.X, 0, Away.Z)
    Away = Away.Magnitude > 1 and Away.Unit or Vector3.new(1, 0, 0)
    return Ground(Center + Away * (tonumber(Config().StandDistance) or 25))
end

local function Face(Center)
    local Root = Game.Root()
    if Root then Root.CFrame = CFrame.lookAt(Root.Position, Vector3.new(Center.X, Root.Position.Y, Center.Z)) end
end

function Farm.MoveNear(Center)
    local Root = Game.Root()
    if not Root then return end
    if Farm.TweenTo(Farm.SpotFor(Center, Root.Position), Farming) then Face(Center) end
end

---- ============ Boss (วัดสด 2026-11-27) ============ ----
--
-- บอสแคมป์ในโลก (World Boss): entity มี Components.OverworldBoss = { awake, worldId } (ตอนนี้มี Spirit User โลก city)
--   ตายแล้วเกิดใหม่ตาม camp.boss.respawnSeconds (300) - จุดเกิดใหม่ = part tag OverworldBossRespawn attr BossRespawnAt
--   กล่องรางวัลบอสมี cooldown ต่อคน: server ยิง OverworldBoss_ChestCooldown(characterId, วินาที)
-- Boss Gate: ประตูบอสของแต่ละโลก (tag BossGate attr WorldId) ต้องซ่อมก่อน (RepairObject "<world>_boss_portal")
--   ท้า = Network.ChallengeBoss:InvokeServer(worldId) -> ย้ายไป place "[RUNS]" (GamemodeState.ActivityId = "boss_<world>")
--   จบรอบ = MatchResults_OutcomeBanner(ผล เช่น "outOfTime") + MatchResults_Open -> ClientMatchResultsService.SetVote("retry" / "lobby")
local Boss = { ChestReady = { }, LastScan = 0 }

function Game.InRun()
    local State = ReplicatedStorage:FindFirstChild("GamemodeState")
    local Id = State and State:GetAttribute("ActivityId")
    return type(Id) == "string" and Id ~= "" and Id or nil
end

-- ลูปฟาร์มทำงานเมื่อ: เปิด Auto Farm / Auto World Boss (ในโลก) หรืออยู่ในห้องบอสแล้วเปิด Auto Boss Gate
function Farm.Active()
    if Boss.Busy then return false end
    if Game.InRun() then return Config().AutoBossGate == true or Config().AutoFarm == true or Config().AutoQuest == true or Config().AutoRaid == true end
    return Config().AutoFarm == true or Config().AutoWorldBoss == true or Config().AutoQuest == true
end

pcall(function()
    local Remotes = ReplicatedStorage:WaitForChild("Network", 10)
    TrackConnection(Remotes.OverworldBoss_ChestCooldown.OnClientEvent:Connect(function(Id, Seconds)
        Boss.ChestReady[Id] = workspace:GetServerTimeNow() + (tonumber(Seconds) or 0)
    end))
    -- ชนะ = เกมไม่ยิง MatchResults_Open (วัดสด: มีแต่ OutcomeBanner "victory") -> โหวตหลังได้ผล 4 วิ / แพ้ = ยิงทั้งคู่
    TrackConnection(Remotes.MatchResults_OutcomeBanner.OnClientEvent:Connect(function(Outcome)
        Boss.Outcome, Boss.Voted = tostring(Outcome), false
        task.delay(4, function() pcall(Boss.AfterRun) end)
    end))
    TrackConnection(Remotes.MatchResults_Open.OnClientEvent:Connect(function()
        task.delay(2, function() pcall(Boss.AfterRun) end)
    end))
    -- replay โดนปฏิเสธ = กลับโลกแทน / เริ่มรอบใหม่ (replay ผ่าน) = รีเซ็ตสถานะโหวต
    TrackConnection(Remotes.Departure_Refused.OnClientEvent:Connect(function()
        if Boss.LastVote == "retry" and Game.InRun() then
            Boss.LastVote = "lobby"
            pcall(function() require(ReplicatedStorage.Client.services.ClientMatchResultsService).SetVote("lobby") end)
        end
    end))
    TrackConnection(Remotes.Gamemode_RunReset.OnClientEvent:Connect(function()
        Boss.Outcome, Boss.Voted, Boss.LastVote = nil, false, nil
    end))
end)

function Boss.ChestOk(Id)
    if not Config().SkipChestCooldown then return true end
    local Ready = Boss.ChestReady[Id]
    return not Ready or workspace:GetServerTimeNow() >= Ready
end

-- บอสแคมป์ที่ตื่นอยู่ ใกล้สุดในระยะค้นหา (ข้ามตัวที่กล่องยังติด cooldown ถ้าเปิดไว้)
function Boss.PickCamp()
    local Root = Game.Root()
    if not Root then return nil end
    local Best, BestDistance
    for _, Entry in ipairs(Game.Enemies()) do
        if Entry.WorldBoss and Entry.Awake and Boss.ChestOk(Entry.BossId) then
            local Distance = (Entry.Centroid - Root.Position).Magnitude
            if Distance <= (tonumber(Config().SearchRange) or 1500) and (not BestDistance or Distance < BestDistance) then
                Best, BestDistance = Entry, Distance
            end
        end
    end
    return Best
end

local function Clock(Seconds)
    Seconds = math.max(0, math.floor(Seconds))
    return string.format("%d:%02d", Seconds // 60, Seconds % 60)
end

-- บรรทัดสถานะบอสแคมป์ทุกโลก: ชื่อ (โลก) - ตื่น / เกิดใน m:ss / หลับ - กล่องพร้อม / กล่องอีก m:ss
function Boss.CampLines()
    local Lines = { }
    local Ok = pcall(function()
        local Overworld = require(ReplicatedStorage.Config.OverworldMode)
        local Defs = Game.Defs or require(ReplicatedStorage.Shared.CharacterDefs)
        local Now = workspace:GetServerTimeNow()
        local Awake, Respawn = { }, { }
        for Entity, Info in Game.World:query(Game.C.OverworldBoss) do
            local Id = Game.World:get(Entity, Game.C.Character)
            if Id and type(Info) == "table" then Awake[Id] = Info.awake == true end
        end
        for _, Marker in ipairs(game:GetService("CollectionService"):GetTagged(Overworld.BossRespawnTag)) do
            local Camp = Overworld.getCamp(Marker:GetAttribute(Overworld.BossWorldAttribute), Marker:GetAttribute(Overworld.BossCampAttribute))
            local At = Marker:GetAttribute(Overworld.BossRespawnAtAttribute)
            if Camp and Camp.bossCharacterId and At then Respawn[Camp.bossCharacterId] = At end
        end
        for _, World in ipairs({ "alien", "pirate", "ninja", "city", "ant" }) do
            local Found, Camps = pcall(Overworld.getCamps, World)
            for _, Camp in pairs(Found and Camps or { }) do
                local Id = Camp.bossCharacterId
                if Id then
                    local Name = Defs.get(Id).displayName
                    local State = Respawn[Id] and Respawn[Id] > Now and ("respawn " .. Clock(Respawn[Id] - Now))
                        or (Awake[Id] and "up" or (Awake[Id] == false and "asleep" or "-"))
                    local Chest = Boss.ChestReady[Id] and Boss.ChestReady[Id] > Now and ("chest " .. Clock(Boss.ChestReady[Id] - Now)) or "chest ready"
                    table.insert(Lines, string.format("%s (%s, Lv %s)  ·  %s  ·  %s", Name, World:gsub("^%l", string.upper), tostring(Camp.level or "?"), State, Chest))
                end
            end
        end
    end)
    if not Ok or #Lines == 0 then return { "No camp boss found" } end
    return Lines
end

-- Boss Gate
function Boss.GateList()
    local List = { }
    pcall(function()
        local Bosses = require(ReplicatedStorage.Config.Bosses)
        local Defs = Game.Defs or require(ReplicatedStorage.Shared.CharacterDefs)
        for World, Def in pairs(Bosses.getAll()) do
            table.insert(List, { World = World, Level = Def.level or 0, Label = string.format("%s - %s (Lv %d)", World:gsub("^%l", string.upper), Defs.get(Def.featuredEnemyId).displayName, Def.level or 0) })
        end
    end)
    table.sort(List, function(A, B) return A.Level < B.Level end)
    return List
end

function Boss.GateRepaired(World)
    local Ok, Repaired = pcall(function()
        local Gate = require(ReplicatedStorage.Config.Repairs).forBossGate(World)
        local Data = require(ReplicatedStorage.Client.services.ClientDataService)
        local Done = require(ReplicatedStorage.Packages.Fusion).peek(Data.Fusion.Repaired)
        return Gate and require(ReplicatedStorage.Shared.RepairRules).isRepaired(Done, Gate.id), Gate
    end)
    return Ok and Repaired
end

function Boss.Challenge()
    local World = Config().BossGateWorld or "alien"
    if not Boss.GateRepaired(World) then return false, "Repair the " .. World .. " boss gate first" end
    local Gate
    for _, Each in ipairs(game:GetService("CollectionService"):GetTagged("BossGate")) do
        if Each:GetAttribute("WorldId") == World then Gate = Each end
    end
    if not Gate then return false, "Go to the " .. World .. " world first" end
    local Root = Game.Root()
    if not Root then return false end
    Boss.Busy = true
    local Ok, Success, Message = pcall(function()
        local Position = Gate:GetPivot().Position
        local Away = Root.Position - Position
        Away = Vector3.new(Away.X, 0, Away.Z)
        Away = Away.Magnitude > 1 and Away.Unit or Vector3.new(1, 0, 0)
        if (Root.Position - Position).Magnitude > 10 then
            Farm.Glide({ Ground(Position + Away * 7) }, function() return Config().AutoBossGate == true end, 40)
        end
        if not Config().AutoBossGate then return false end
        return Game.Net.ChallengeBoss:InvokeServer(World)
    end)
    Boss.Busy = false
    return Ok and Success, Message
end

function Boss.AfterRun()
    local Run = Game.InRun()
    if Boss.Voted or not Run then return end
    local BossRun = Run:find("^boss_") ~= nil
    if BossRun and not Config().AutoBossGate then return end
    if not BossRun and not (Config().AutoQuest or Config().AutoRaid) then return end
    Boss.Voted = true
    local Outcome = (Boss.Outcome or ""):lower()
    local Lost = Outcome:find("time") or Outcome:find("defeat") or Outcome:find("fail") or Outcome:find("lose") or Outcome:find("lost") or Outcome:find("wipe")
    -- server ไม่รับ "retry" ของรอบบอส (วัดสด: Departure_Refused ทุกครั้ง, "lobby" ผ่าน) -> โหวตกลับโลกเสมอ
    -- Challenge Again = Auto Boss Gate เปิดค้าง -> กลับโลกแล้วเดินไปท้าใหม่เอง / Stay In World หรือแพ้ (Stop After A Loss) = ปิด
    if BossRun and (Config().BossAfterRun == "Stay In World" or (Lost and Config().BossStopOnLoss)) then
        Config().AutoBossGate = false
        SaveConfiguration()
    end
    -- แพ้ mission = พักเควส mission นั้น 20 นาที (Auto Quest ไม่วนเข้าไปแพ้ซ้ำ)
    if not BossRun and Lost then
        Config().MissionLostAt = Config().MissionLostAt or { }
        Config().MissionLostAt[Run] = os.time()
        SaveConfiguration()
    end
    -- mission / raid: Replay = โหวตเล่นซ้ำ (ชนะเท่านั้น) / Return To World = กลับโลก (Auto Quest ไปรับเควสต่อ)
    local Vote = "lobby"
    if not BossRun and not Lost and Config().RunAfter == "Replay" then Vote = "retry" end
    Boss.LastVote = Vote
    local Results = require(ReplicatedStorage.Client.services.ClientMatchResultsService)
    pcall(Results.SetVote, Vote)
    -- ยังไม่ย้าย place ใน 10 วิ (โหวตไม่ผ่าน/replay โดนปฏิเสธ) = โหวตกลับโลก
    task.delay(10, function()
        if Alive() and Game.InRun() and Vote == "lobby" then pcall(Results.SetVote, "lobby") end
    end)
end

-- ในโลก: เดินไปประตูแล้วท้าบอสซ้ำทุก 15 วิ (ย้าย place แล้ว hub ต้องรันใหม่) / ในห้องบอส: ลูปฟาร์มตีให้
function Boss.Start()
    if Boss.Running then return end
    Boss.Running = true
    task.spawn(function()
        while Alive() and Config().AutoBossGate do
            if Game.InRun() then
                if not Farm.Running then Farm.Start() end
                task.wait(1)
            else
                local Ok, Message = Boss.Challenge()
                if not Ok and Message and Message ~= Boss.LastMessage then
                    Boss.LastMessage = Message
                    Library:Notify("Boss Gate", Message, 5)
                end
                task.wait(15)
            end
        end
        Boss.Running = false
    end)
end

-- มอนที่เลือก = { [ชื่อ] = ลำดับ 1, 2, 3 ... } (ผู้ใช้ 2026-11-27: เลือกตามลำดับ priority)
-- config เก่าเก็บเป็น true -> แปลงเป็นลำดับตามชื่อครั้งเดียว
local function SelectedRanks()
    local Selected = Config().SelectedEnemies
    if type(Selected) ~= "table" then
        Selected = { }
        Config().SelectedEnemies = Selected
    end
    local Old = { }
    for Name, Rank in pairs(Selected) do
        if type(Rank) ~= "number" then table.insert(Old, Name) end
    end
    if #Old > 0 then
        local List = { }
        for Name, Rank in pairs(Selected) do
            if type(Rank) == "number" then table.insert(List, { Name, Rank }) end
        end
        table.sort(List, function(A, B) return A[2] < B[2] end)
        table.sort(Old)
        for _, Name in ipairs(Old) do table.insert(List, { Name, math.huge }) end
        table.clear(Selected)
        for Index, Each in ipairs(List) do Selected[Each[1]] = Index end
        SaveConfiguration()
    end
    return Selected
end

function Farm.Wanted(Entry)
    if Game.InRun() then
        Entry.Rank = nil
        return true
    end
    if Entry.WorldBoss and Config().AutoWorldBoss then
        Entry.Rank = -2
        return Boss.ChestOk(Entry.BossId) and Entry.Awake == true
    end
    -- มอนของเควสที่รับไว้ (Auto Quest) มาก่อนมอนที่เลือก
    if Config().AutoQuest then
        local Want, Specific = Quest.Want(Entry)
        if Want then
            Entry.Rank = Specific and -1 or -0.5
            return true
        end
    end
    if not Config().AutoFarm then
        Entry.Rank = nil
        return false
    end
    if Config().TargetMode == "Select" then
        local Ranks, Best = SelectedRanks(), nil
        for Name in pairs(Entry.Names) do
            local Rank = Ranks[Name]
            if Rank and (not Best or Rank < Best) then Best, Entry.Lead = Rank, Name end
        end
        Entry.Rank = Best
        return Best ~= nil
    end
    Entry.Rank = nil
    return Config().IncludeBosses or not Entry.Boss
end

function Farm.Pick()
    local Root = Game.Root()
    if not Root then return nil end
    -- บอสแคมป์มาก่อนฝูงปกติ / เปิดแค่ Auto World Boss (ไม่เปิดฟาร์ม) = ตีแต่บอส
    if not Game.InRun() and Config().AutoWorldBoss then
        local Camp = Boss.PickCamp()
        if Camp then return Camp end
    end
    if not (Config().AutoFarm or Config().AutoQuest or Game.InRun()) then return nil end
    local Range = tonumber(Config().SearchRange) or 1500
    if not Config().TeleportToTarget then Range = math.min(Range, 110) end
    -- Selected: ลำดับน้อยสุดก่อน (เจอพร้อมกัน = ตี 1 ก่อน 2) / ลำดับเท่ากันหรือ Nearest = ใกล้สุดก่อน
    local Best, BestRank, BestDistance = nil, math.huge, math.huge
    for _, Entry in ipairs(Game.Enemies()) do
        local Distance = (Entry.Centroid - Root.Position).Magnitude
        if Distance <= Range and Farm.Wanted(Entry) then
            local Rank = Entry.Rank or 0
            if Rank < BestRank or (Rank == BestRank and Distance < BestDistance) then
                Best, BestRank, BestDistance = Entry, Rank, Distance
            end
        end
    end
    return Best
end

function Farm.Abilities()
    if not (Game.Orders and Game.C.ChampionUID) or os.clock() - Farm.LastAbility < 0.5 then return end
    Farm.LastAbility = os.clock()
    for Entity, Uid in Game.World:query(Game.C.ChampionUID) do
        local Pack = Game.Packs.packOf(Entity)
        if Pack and Game.Packs.packOwner(Pack) == LocalPlayer then
            local Ok, Ready = pcall(Game.Orders.AbilityReady, Uid)
            if Ok and Ready then pcall(Game.Orders.ActivateAbility, Uid) end
        end
    end
end

-- เก็บดรอปแบบไหลต่อเนื่อง: เรียงของแบบใกล้สุดต่อกัน (ข้ามชิ้นที่ห่างจุดก่อนหน้าไม่ถึง 8 studs - ระบบดูดของเกม
-- รัศมี 15 studs ดูดเข้าตัวเองตอนผ่าน) แล้ว Glide ผ่านทีเดียว / Final = จุดยืนของฝูงถัดไป ต่อท้ายเส้นทางให้ไหลไปต่อเลย
function Farm.Collect(Final)
    local Root = Game.Root()
    if not (Root and Game.C.DropInfo) then return end
    local Spots, Now = { }, os.clock()
    for _, Info in Game.World:query(Game.C.DropInfo) do
        local Position = typeof(Info) == "table" and Info.landingPosition
        if Info.state == "idle" and typeof(Position) == "Vector3" and Now >= (Info.pickupAt or 0)
            and (Position - Root.Position).Magnitude < 150 then
            table.insert(Spots, Position + Vector3.new(0, 3, 0))
        end
    end
    local Path, From = { }, Root.Position
    while #Spots > 0 do
        local Best, BestDistance = 1, math.huge
        for Index, Spot in ipairs(Spots) do
            local Distance = (Spot - From).Magnitude
            if Distance < BestDistance then Best, BestDistance = Index, Distance end
        end
        local Spot = table.remove(Spots, Best)
        if BestDistance > 8 then
            table.insert(Path, Spot)
            From = Spot
        end
    end
    if Final then table.insert(Path, Final) end
    if #Path > 0 then Farm.Glide(Path, Farming, 30) end
end

---- Auto Open Chest ----
-- กล่อง = instance tag "Chest" (attr ChestId) / เปิด = Network.OpenChest:FireServer(ChestId) ตัวเดียวกับ prompt ของเกม
-- สิทธิ์ = ChestClaimants.mayClaim(ClaimantUserIds) / กล่องล็อก (LockKeyItemId) ต้องมีกุญแจหรืออยู่ใน LockFreeUserIds
-- prompt ของเกมกดได้ในระยะ 15 studs -> บินไปยืนข้างกล่องก่อน / กล่องเดิมลองซ้ำได้ทุก 15 วิ
local Chests = { Tried = { } }

function Chests.Openable(Chest)
    local Id = Chest:GetAttribute("ChestId")
    if not Id then return false end
    Chests.Claim = Chests.Claim or require(ReplicatedStorage.Shared.ChestClaimants)
    local Claim = Chests.Claim
    if not Claim.mayClaim(Chest:GetAttribute(Claim.ATTRIBUTE), LocalPlayer.UserId) then return false end
    local Key = Chest:GetAttribute(Claim.KEY_ATTRIBUTE)
    if type(Key) == "string" and Key ~= "" then
        local Count = 0
        pcall(function()
            local Data = require(ReplicatedStorage.Client.services.ClientDataService)
            Count = require(ReplicatedStorage.Packages.Fusion).peek(Data.Fusion.ItemCounts[Key]) or 0
        end)
        return Claim.opensFor(Chest:GetAttribute(Claim.FREE_ATTRIBUTE), LocalPlayer.UserId, Count)
    end
    return true
end

-- เปิดกล่องที่ใกล้สุดหนึ่งใบ - คืน true ถ้าไปเปิด
function Chests.Step(Keep)
    local Root = Game.Root()
    if not (Root and Game.Net) then return false end
    local Best, BestDistance
    for _, Chest in ipairs(game:GetService("CollectionService"):GetTagged("Chest")) do
        local Id = Chest:GetAttribute("ChestId")
        local Ok, Position = pcall(function() return Chest:GetPivot().Position end)
        if Id and Ok and os.clock() - (Chests.Tried[Id] or -math.huge) > 15 then
            local Distance = (Position - Root.Position).Magnitude
            if Distance <= (tonumber(Config().SearchRange) or 1500) and (not BestDistance or Distance < BestDistance) then
                local Can, Allowed = pcall(Chests.Openable, Chest)
                if Can and Allowed then Best, BestDistance = Chest, Distance end
            end
        end
    end
    if not Best then return false end
    local Id = Best:GetAttribute("ChestId")
    Chests.Tried[Id] = os.clock()
    local Position = Best:GetPivot().Position
    if BestDistance > 8 then
        local Away = Root.Position - Position
        Away = Vector3.new(Away.X, 0, Away.Z)
        Away = Away.Magnitude > 1 and Away.Unit or Vector3.new(1, 0, 0)
        if not Farm.Glide({ Ground(Position + Away * 5) }, Keep, 30) then return false end
    end
    Game.Net.OpenChest:FireServer(Id)
    Chests.Opened = (Chests.Opened or 0) + 1
    task.wait(0.6)
    return true
end

-- ฟาร์มปิดอยู่ = ลูปของตัวเอง / ฟาร์มเปิด = Farm.Step เรียก Chests.Step ตอนว่าง (ไม่แย่งกันบิน)
function Chests.Start()
    if Chests.Running then return end
    Chests.Running = true
    task.spawn(function()
        while Alive() and Config().AutoOpenChest do
            if not Farm.Running then
                pcall(Chests.Step, function() return Config().AutoOpenChest == true and not Farm.Running end)
            end
            task.wait(1)
        end
        Chests.Running = false
    end)
end

function Farm.Step()
    local Root = Game.Root()
    if not Root or Boss.Busy then return end
    local Current = Farm.Current
    -- บอสแคมป์โผล่ระหว่างตีฝูงปกติ = สลับไปตีบอสก่อน (เช็คทุก 2 วิ)
    if Config().AutoWorldBoss and not Game.InRun() and not (Current and Current.WorldBoss) and os.clock() - Boss.LastScan > 2 then
        Boss.LastScan = os.clock()
        local Camp = Boss.PickCamp()
        if Camp then
            Farm.Current, Current, Farm.LastFire = Camp, Camp, 0
        end
    end
    if Current and not Game.PackAlive(Current.Pack) then
        Farm.Kills += 1
        Farm.Current, Current = nil, nil
        if Config().AutoOpenChest then
            task.wait(0.5)
            while Farming() and Chests.Step(Farming) do end
        end
        -- ของดรอปมาจาก server หลังมอนตายแป๊บหนึ่ง (AwardDrops) - รอให้ตกก่อนค่อยเก็บ
        if Config().CollectDrops then
            task.wait(1.2)
            local Next = Farm.Pick()
            local Root2 = Game.Root()
            local Final = Next and Root2 and Config().TeleportToTarget and Farm.SpotFor(Next.Centroid, Root2.Position)
            Farm.Collect(Final)
            if Next then
                Farm.Current, Current, Farm.LastFire = Next, Next, 0
                if Final then Face(Next.Centroid) end
            end
        end
    end
    if Current and not Farm.Wanted(Current) then Farm.Current, Current = nil, nil end
    if not Current then
        Current = Farm.Pick()
        Farm.Current, Farm.LastFire = Current, 0
        if not Current then
            if Config().AutoOpenChest and Chests.Step(Farming) then return end
            if Config().CollectDrops then Farm.Collect() end
            if Game.InRun() then Farm.Advance() end
            return
        end
    end

    local Center = Game.Packs.activeCentroid(Current.Pack) or Current.Centroid
    Current.Centroid = Center
    local Stand = tonumber(Config().StandDistance) or 25
    if Config().TeleportToTarget and (Center - Root.Position).Magnitude > Stand + 15 then
        Farm.MoveNear(Center)
        task.wait(0.2)
    end
    if not Game.Engaged(Current.Pack) and os.clock() - Farm.LastFire > 1.5 then
        local Server = Game.Rep:get_server_entity(Current.Pack)
        if Server then
            Game.Net.EngagePack:FireServer(Server)
            Farm.LastFire = os.clock()
        end
    end
    if Config().AutoAbility and Game.Engaged(Current.Pack) then Farm.Abilities() end
end

-- mission: ด่านเคลียร์แล้วแต่ยังมีศัตรูที่ตีไม่ได้ (เช่น General หมอบ Cowering รอให้ไล่ต้อน) = เดินเข้าไปหาเพื่อเปิดฉากถัดไป
-- (วัดสด alien_corner: เดินถึง 25 studs -> arena 2 -> 4 และ General กลับมา Targetable)
function Farm.Advance()
    if os.clock() - (Farm.LastAdvance or 0) < 3 then return end
    Farm.LastAdvance = os.clock()
    local Root = Game.Root()
    local Ok, Summaries = pcall(Game.Packs.activeSummaries)
    if not (Root and Ok and type(Summaries) == "table") then return end
    local Best, BestDistance
    for _, Info in pairs(Summaries) do
        if Info.team == "enemy" and Info.centroid then
            local Distance = (Info.centroid - Root.Position).Magnitude
            if Distance > 20 and (not BestDistance or Distance < BestDistance) then Best, BestDistance = Info.centroid, Distance end
        end
    end
    if Best then Farm.MoveNear(Best) end
end

function Farm.Start()
    if Farm.Running then return end
    if not Game.Ready() then
        Library:Notify("Auto Farm", "Game modules not ready - rejoin and try again", 5)
        return
    end
    Farm.Running = true
    Farm.FooterStart()
    task.spawn(function()
        while Alive() and Farm.Active() do
            local Ok, Error = pcall(Farm.Step)
            if not Ok then warn("[Valkyrie] Farm.Step: " .. tostring(Error)) end
            task.wait(0.25)
        end
        Farm.Running, Farm.Current = false, nil
    end)
end

function Farm.Stop()
    Farm.Current = nil
    Farm.FooterHide()
    if Game.Net and Game.Net.RetreatUnits then pcall(function() Game.Net.RetreatUnits:FireServer() end) end
end

---- ============ Quest / Rewards / Champions / Raid (ระบบเสริม) ============ ----
-- วัดสด 2026-11-27:
--   เควส = Shared.QuestLogic + Config.Quests / รับ = AcceptNpcQuest(npcId, questId) ไม่ต้องเดินไปหา NPC แต่ต้องอยู่โลกเดียวกัน
--   ("<npc> is in the Overworld" = คนละโลก) / ส่ง = ClaimQuest(questId) ตอน state "claimable"
--   mission = Lobby_SetChosenMission(missionId) ได้หลังรับเควสแล้วเท่านั้น ("Accept this mission from its quest giver first")
--   รางวัล = ClaimDailyBonus / ClaimAllMilestones / ClaimAllSeasonPass / ClaimFreeProduct(key) / CountdownPack_Claim / RedeemCode(code)
--   แชมป์ = PullFromBanner(bannerId, count, ticket?) / ChampionRanking.pickBest -> SetEquippedChampions / DismantleChampions({ uid })
--   raid = Lobby_SetChosenChallenge("raid", tier) (ปลดหลังเควส Bounty Hunter โลก Pirate) / การ์ด Raid_VoteCard + Raid_ReadyNextStage

local Svc = { }
do
    local function Req(Path)
        local Ok, Module = pcall(require, Path)
        return Ok and Module or nil
    end
    local Services = ReplicatedStorage:WaitForChild("Client"):WaitForChild("services")
    Svc.Fusion = Req(ReplicatedStorage.Packages.Fusion)
    Svc.Data = Req(Services.ClientDataService)
    Svc.Context = Req(Services.ClientQuestContext)
    Svc.Lobby = Req(Services.ClientLobbyService)
    Svc.Travel = Req(Services.ClientOverworldTravelService)
    Svc.QL = Req(ReplicatedStorage.Shared.QuestLogic)
    Svc.ML = Req(ReplicatedStorage.Shared.MilestoneLogic)
    Svc.Quests = Req(ReplicatedStorage.Config.Quests)
    Svc.Ranking = Req(ReplicatedStorage.Shared.ChampionRanking)
    Svc.Banners = Req(ReplicatedStorage.Config.BannerConfig)
    Svc.Globals = Req(Services.ClientUIService.UIGlobals)
end

local function Peek(Name)
    local Ok, Value = pcall(function() return Svc.Fusion.peek(Svc.Data.Fusion[Name]) end)
    return Ok and Value or nil
end

local function QuestContext()
    local Ok, Value = pcall(function() return Svc.Fusion.peek(Svc.Context) end)
    return Ok and type(Value) == "table" and Value or nil
end

local function CurrentWorld()
    return LocalPlayer:GetAttribute("OverworldWorldId")
end

local function Invoke(Name, ...)
    local Remote = Game.Net and Game.Net[Name]
    if not Remote then return false, "no remote" end
    local Args = table.pack(...)
    local Ok, A, B = pcall(function() return Remote:InvokeServer(table.unpack(Args, 1, Args.n)) end)
    if not Ok then return false, tostring(A) end
    return A, B
end

-- ผลจาก server: true / { success = true } = ผ่าน / { success = false, reason } = ไม่ผ่าน
local function Succeeded(Result)
    if type(Result) == "table" then return Result.success ~= false and Result.ok ~= false and Result.reason == nil end
    return Result == true
end

local function Fire(Name, ...)
    local Remote = Game.Net and Game.Net[Name]
    if Remote then pcall(Remote.FireServer, Remote, ...) end
end

---- Lobby (mission / raid) ----

local Lobby, Champs = { }, { }

local Rewards = { Next = { } }

local function Every(Key, Seconds)
    if (Rewards.Next[Key] or 0) > os.clock() then return false end
    Rewards.Next[Key] = os.clock() + Seconds
    return true
end


function Lobby.Current()
    local Ok, Value = pcall(function() return Svc.Fusion.peek(Svc.Lobby.CurrentLobby) end)
    return Ok and Value or nil
end

-- กด Ready ของ lobby ที่เราเป็นหัวห้อง (ToggleReady ของเกม = สลับ -> เช็คว่ายังไม่ ready ก่อน)
function Lobby.Ready()
    local Current = Lobby.Current()
    if not (Current and Current.state == "selecting") then return false end
    if Lobby.ReadyAt and os.clock() - Lobby.ReadyAt < 8 then return true end
    -- วัดสด: lobby = { gamemodeId, gamemodeData = { missionId }, readyUserIds = { userId }, leaderUserId, state }
    local Ready = table.find(Current.readyUserIds or { }, LocalPlayer.UserId) ~= nil
    if not Ready then
        Lobby.ReadyAt = os.clock()
        pcall(Svc.Lobby.ToggleReady)
    end
    return true
end

---- Quest ----

Quest.Failed, Quest.Missions, Quest.Meets, Quest.Lines = { }, { }, { }, { }

function Quest.List()
    local Ctx = QuestContext()
    local List = { }
    if not (Ctx and Svc.QL and Svc.Quests) then return List, Ctx end
    for Id, Progress in pairs(Ctx.questProgress or { }) do
        local Ok, State = pcall(Svc.QL.getQuestState, Id, Ctx)
        if Ok then table.insert(List, { Id = Id, State = State, Progress = Progress }) end
    end
    table.sort(List, function(A, B) return A.Id < B.Id end)
    return List, Ctx
end

-- objective ที่ยังไม่ครบ + ตัวนับ (count / target)
function Quest.Unmet(Id, Ctx, Progress)
    local Def = Svc.Quests.getQuest(Id)
    local List = { }
    if not Def then return List, Def end
    local Ok, Result = pcall(Svc.QL.evaluateQuest, Def, Ctx, Progress)
    for Index, Objective in ipairs(Def.objectives or { }) do
        local Eval = Ok and type(Result) == "table" and Result.objectives and Result.objectives[Index]
        if not (type(Eval) == "table" and Eval.met) then
            table.insert(List, { Objective = Objective, Count = type(Eval) == "table" and (Eval.count or Eval.current or Eval.progress) or nil })
        end
    end
    return List, Def
end

function Quest.Refresh()
    local Targets, Any, Missions, Meets, Lines = { }, false, { }, { }, { }
    Quest.Feed, Quest.Repair = false, nil
    local List, Ctx = Quest.List()
    local World = CurrentWorld()
    for _, Each in ipairs(List) do
        if Each.State == "in_progress" then
            local Unmet, Def = Quest.Unmet(Each.Id, Ctx, Each.Progress)
            local Ok, QuestWorld = pcall(Svc.Quests.worldOf, Each.Id)
            local Here = not (Ok and QuestWorld) or QuestWorld == World
            for _, Item in ipairs(Unmet) do
                local Objective = Item.Objective
                local Kind = Objective.kind
                if (Kind == "kill" or Kind == "collect") and Here then
                    if Objective.enemyId then Targets[Objective.enemyId] = true else Any = true end
                elseif Kind == "event" and Here and tostring(Objective.event or ""):find("kill") then
                    Any = true
                elseif Kind == "event" and Objective.event == "champion_fed" then
                    Quest.Feed = true
                elseif Kind == "mission" and Objective.missionId then
                    local LostAt = (Config().MissionLostAt or { })[Objective.missionId]
                    local Wait = LostAt and (LostAt + 1200 - os.time()) or 0
                    if Wait > 0 then
                        Objective = setmetatable({ goal = Objective.missionId .. " (lost - retry in " .. math.ceil(Wait / 60) .. "m)" }, { __index = Objective })
                    else
                        table.insert(Missions, Objective.missionId)
                    end
                elseif Kind == "meet" and Objective.npcId then
                    table.insert(Meets, Objective.npcId)
                elseif Kind == "repair" and Objective.repairId then
                    Quest.Repair = Objective.repairId
                end
                local Goal = Objective.goal or (Objective.enemyId and ("Defeat " .. Objective.enemyId:gsub("_", " "))) or Objective.missionId or Objective.event or Kind
                local Count = (Item.Count and Objective.target) and (" " .. tostring(Item.Count) .. "/" .. tostring(Objective.target)) or (Objective.target and (" x" .. tostring(Objective.target)) or "")
                table.insert(Lines, ((Def and Def.displayName) or Each.Id) .. " - " .. tostring(Goal) .. Count .. (Here and "" or (" (" .. tostring(QuestWorld) .. ")")))
            end
        elseif Each.State == "claimable" then
            local Def = Svc.Quests.getQuest(Each.Id)
            table.insert(Lines, ((Def and Def.displayName) or Each.Id) .. " - ready to claim")
        end
    end
    Quest.Targets, Quest.Any, Quest.Missions, Quest.Meets, Quest.Lines = Targets, Any, Missions, Meets, Lines
end

function Quest.Want(Entry)
    for Id in pairs(Entry.Ids or { }) do
        if Quest.Targets[Id] then return true, true end
    end
    return Quest.Any and not Entry.Boss, false
end

-- รับทุกเควสที่ NPC เปิดให้รับ (คนละโลก server ไม่รับ -> พัก 60 วิ)
function Quest.AcceptAll()
    local Ctx = QuestContext()
    if not (Ctx and Svc.Quests and Svc.QL) then return 0 end
    local Count = 0
    for _, Line in pairs(Svc.Quests.getAllLines()) do
        for _, Id in ipairs(Line.quests or { }) do
            if (Quest.Failed[Id] or 0) < os.clock() then
                local Ok, Offer = pcall(Svc.QL.getOffer, Id, Ctx)
                if Ok and type(Offer) == "table" and Offer.available and Offer.npcId then
                    if Config().QuestMeetNpc and not (Ctx.metGivers or { })[Offer.npcId] then Fire("MeetNpc", Offer.npcId) end
                    local Done = Invoke("AcceptNpcQuest", Offer.npcId, Id)
                    if Done == true then Count += 1 else Quest.Failed[Id] = os.clock() + 60 end
                end
            end
        end
    end
    return Count
end

function Quest.ClaimAll()
    local Count = 0
    for _, Each in ipairs((Quest.List())) do
        local Key = "claim/" .. Each.Id
        if Each.State == "claimable" and (Quest.Failed[Key] or 0) < os.clock() then
            local Done = Invoke("ClaimQuest", Each.Id)
            if Done == true then Count += 1 else Quest.Failed[Key] = os.clock() + 60 end
        end
    end
    return Count
end

-- เควส "Find the <npc>" = เดินไปหา NPC แล้วคุย (MeetNpc ตัวเดียวกับตอนเปิดบทพูด)
function Quest.Meet(NpcId)
    local Root = Game.Root()
    if not Root then return end
    for _, Npc in ipairs(game:GetService("CollectionService"):GetTagged("Npc")) do
        if Npc:GetAttribute("NpcId") == NpcId and Npc:IsDescendantOf(workspace) then
            local Position = Npc:GetPivot().Position
            if (Position - Root.Position).Magnitude > 10 then
                local Away = (Root.Position - Position) * Vector3.new(1, 0, 1)
                Away = Away.Magnitude > 1 and Away.Unit or Vector3.xAxis
                Farm.Glide({ Ground(Position + Away * 6) }, function() return Config().AutoQuest == true end, 40)
            end
            Fire("MeetNpc", NpcId)
            return true
        end
    end
end

function Quest.StartMission(Mission)
    if Game.InRun() or not Svc.Lobby then return end
    local Current = Lobby.Current()
    if not Current then
        if (Quest.Failed["mission/" .. Mission] or 0) < os.clock() then
            Quest.Failed["mission/" .. Mission] = os.clock() + 10
            Fire("Lobby_SetChosenMission", Mission)
        end
        return
    end
    -- กลับจาก mission เกมพากลับเข้า lobby เดิม -> mission ไม่ตรง = เปลี่ยน mission / คนละโหมด = ออก lobby ก่อน
    local Chosen = type(Current.gamemodeData) == "table" and Current.gamemodeData.missionId
    if Current.gamemodeId ~= "stage" then
        if Every("lobbyleave", 10) then pcall(Svc.Lobby.Leave) end
    elseif Chosen ~= Mission then
        if Every("lobbymission", 10) then Fire("Lobby_SetChosenMission", Mission) end
    else
        Lobby.Ready()
    end
end

function Quest.Step()
    local C = Config()
    if C.AutoAcceptQuest or C.AutoQuest then Quest.AcceptAll() end
    if C.AutoClaimQuest or C.AutoQuest then Quest.ClaimAll() end
    Quest.Refresh()
    if not C.AutoQuest or Game.InRun() then return end
    if not Farm.Running and Farm.Active() then Farm.Start() end
    if Quest.Feed and (Quest.Failed.feed or 0) < os.clock() then
        Quest.Failed.feed = os.clock() + 30
        Champs.FeedOnce()
    end
    -- ซ่อม object ที่เควสสั่ง (ใช้ทอง - เปิดเองใน Repair For Quests) / RepairObject(repairId) ตัวเดียวกับประตูบอส
    if C.QuestRepair and Quest.Repair and (Quest.Failed["repair/" .. Quest.Repair] or 0) < os.clock() then
        Quest.Failed["repair/" .. Quest.Repair] = os.clock() + 30
        local Done, Reason = Invoke("RepairObject", Quest.Repair)
        if Done ~= true and Reason then Lobby.LastNotice = tostring(Reason) end
    end
    if Farm.Current or Boss.Busy then return end
    if C.QuestMeetNpc and Quest.Meets[1] then
        Boss.Busy = true
        pcall(Quest.Meet, Quest.Meets[1])
        Boss.Busy = false
    elseif C.QuestMissions and Quest.Missions[1] then
        Quest.StartMission(Quest.Missions[1])
    end
end

---- Rewards ----

function Rewards.Step()
    local C = Config()
    if C.AutoDailyBonus and Every("daily", 10) then
        local Ok, Progress = pcall(Svc.QL.getDailyBonusProgress, QuestContext())
        if Ok and type(Progress) == "table" and Progress.state == "claimable" then Invoke("ClaimDailyBonus") end
    end
    if C.AutoMilestones and Every("milestones", 10) then
        local Ok, Ready = pcall(Svc.ML.allReadyTiers, {
            stats = Peek("Stats") or { },
            discoveredCharacters = Peek("DiscoveredCharacters") or { },
            claimedMilestones = Peek("ClaimedMilestones") or { },
        })
        if Ok and type(Ready) == "table" and #Ready > 0 then Invoke("ClaimAllMilestones") end
    end
    if C.AutoSeasonPass and Every("pass", 30) then Invoke("ClaimAllSeasonPass") end
    if C.AutoFreeStore and Every("free", 15) then
        local Purchased = Peek("PurchasedPacks") or { }
        for Key, Free in pairs(Peek("FreeClaims") or { }) do
            if Free == true and Purchased[Key] ~= true then Invoke("ClaimFreeProduct", Key) end
        end
    end
    if C.AutoGifts and Every("gifts", 15) then
        for Id in pairs(Peek("Gifts") or { }) do Invoke("ClaimGift", Id) end
    end
    if C.AutoCountdownPack and Every("countdown", 15) then Fire("CountdownPack_Claim") end
end

function Rewards.Redeem(Text)
    local Results = { }
    for Code in tostring(Text or ""):gmatch("[^%s,;]+") do
        local Status, Detail = Invoke("RedeemCode", Code)
        table.insert(Results, Code .. ": " .. tostring(Status) .. (type(Detail) == "string" and (" - " .. Detail) or ""))
    end
    return Results
end

---- Champions ----


function Champs.BannerList()
    local List, Unlocked = { }, Peek("UnlockedBanners") or { }
    for Id, Def in pairs(Svc.Banners or { }) do
        if type(Def) == "table" then
            table.insert(List, { Id = Id, Label = (Def.displayName or Id) .. " (" .. Id:gsub("^%l", string.upper) .. ")" .. (Unlocked[Id] and "" or " - locked"), Cost = Def.pullCost or 100 })
        end
    end
    table.sort(List, function(A, B) return A.Id < B.Id end)
    return List
end

function Champs.Count()
    local Count = 0
    for _ in pairs(Peek("Champions") or { }) do Count += 1 end
    return Count
end

function Champs.Pull()
    local C = Config()
    local Id = C.SummonBanner or "alien"
    local Def = Svc.Banners and Svc.Banners[Id]
    if type(Def) ~= "table" then return false, "No banner " .. tostring(Id) end
    if not (Peek("UnlockedBanners") or { })[Id] then return false, "Banner " .. Id .. " is locked" end
    local Count = math.clamp(math.floor(tonumber(C.SummonCount) or 1), 1, Def.maxPullCount or 10)
    local Currency = Def.pullCurrency or "gems"
    local Have = tonumber((Peek("Items") or { })[Currency]) or 0
    local Cost = (Def.pullCost or 100) * Count
    if Have - Cost < (tonumber(C.SummonKeepGems) or 0) then return false, "Not enough " .. Currency end
    local Space = (tonumber(Peek("ChampionStorageCapacity")) or 50) - Champs.Count()
    if Space < Count then return false, "Champion storage full" end
    local Result = Invoke("PullFromBanner", Id, Count, nil)
    return Result ~= nil and Succeeded(Result) or (type(Result) == "table" and Result.success == nil and Result.reason == nil), Result
end

-- ผลสุ่ม (วัดสด): { results = { { uid, championData = { id, shiny, ... } } }, bestResultIndex }
-- ได้ระดับ / shiny ที่ตั้งไว้ใน "หยุดเมื่อได้" = คืนชื่อตัวที่ได้ (ไว้ปิดสุ่มอัตโนมัติ)
function Champs.StopHit(Result)
    local Stop = Config().SummonStopAt or { }
    if next(Stop) == nil or type(Result) ~= "table" then return nil end
    for _, Each in ipairs(Result.results or { }) do
        local Champion = type(Each) == "table" and type(Each.championData) == "table" and Each.championData or nil
        if not (Champion and Champion.id) and type(Each) == "table" and Each.uid then
            Champion = (Peek("Champions") or { })[Each.uid]
        end
        if Champion and Champion.id then
            local Ok, Def = pcall(function() return Game.Defs.get(Champion.id) end)
            local Rarity = Ok and type(Def) == "table" and Def.rarity or nil
            local Name = Ok and type(Def) == "table" and Def.displayName or tostring(Champion.id)
            if (Rarity and Stop[Rarity]) or (Champion.shiny and Stop.Shiny) then
                return (Champion.shiny and "Shiny " or "") .. Name .. " (" .. tostring(Rarity) .. ")"
            end
        end
    end
    return nil
end

local function SameTeam(A, B)
    if #A ~= #B then return false end
    for Index = 1, #A do if A[Index] ~= B[Index] then return false end end
    return true
end

function Champs.EquipBest()
    if Game.InRun() or not Svc.Ranking then return false end
    local Current = Peek("EquippedChampions") or { }
    local Ok, Best = pcall(Svc.Ranking.pickBest, Peek("Champions") or { }, Peek("EquipSlots"), Current)
    if Ok and type(Best) == "table" and #Best > 0 and not SameTeam(Best, Current) then
        Fire("SetEquippedChampions", Best)
        return true
    end
    return false
end

-- แชมป์ที่จะย่อย: rarity ที่เลือก / ไม่ใส่อยู่ / ไม่ล็อก / ไม่ shiny / ไม่มี trait
function Champs.DismantleList()
    local Rarities = Config().DismantleRarities or { }
    local Equipped = { }
    for _, Uid in ipairs(Peek("EquippedChampions") or { }) do Equipped[Uid] = true end
    local List = { }
    for Uid, Champion in pairs(Peek("Champions") or { }) do
        local Ok, Def = pcall(function() return Game.Defs.get(Champion.id) end)
        local Rarity = Ok and type(Def) == "table" and Def.rarity
        local Traits = type(Champion.traits) == "table" and next(Champion.traits) ~= nil
        if Rarity and Rarities[Rarity] and not Equipped[Uid] and not Champion.locked and not Champion.shiny and not Traits then
            table.insert(List, Uid)
        end
    end
    return List
end

function Champs.Dismantle()
    if Game.InRun() then return 0 end
    local List = Champs.DismantleList()
    if #List == 0 then return 0 end
    local Result = Invoke("DismantleChampions", List)
    return Succeeded(Result) and #List or 0
end

-- ป้อนผลไม้ 1 ลูกให้แชมป์ที่ใส่อยู่ (เควส "Power Up" = event champion_fed) / FeedChampion(uid, { [fruit] = จำนวน })
function Champs.FeedOnce()
    local Ok, ItemDefs = pcall(require, ReplicatedStorage.Shared.ItemDefs)
    if not Ok then Ok, ItemDefs = pcall(require, ReplicatedStorage.Config.ItemDefs) end
    for Item, Amount in pairs(Peek("Items") or { }) do
        local Feedable = Ok and type(ItemDefs) == "table" and ItemDefs.isFeedable and select(2, pcall(ItemDefs.isFeedable, Item))
        if (Feedable == true or (not Ok and tostring(Item):find("fruit"))) and (tonumber(Amount) or 0) > 0 then
            for _, Uid in ipairs(Peek("EquippedChampions") or { }) do
                local Result = Invoke("FeedChampion", Uid, { [Item] = 1 })
                if Result and (Result == true or (type(Result) == "table" and Result.ok ~= false and not Result.reason)) then return true end
            end
        end
    end
    return false
end

function Champs.Step()
    local C = Config()
    if Game.InRun() then return end
    if C.AutoSummon and Every("summon", 6) then
        local Ok, Result = Champs.Pull()
        if Ok then
            local Hit = Champs.StopHit(Result)
            if Hit then
                C.AutoSummon = false
                SaveConfiguration()
                pcall(function() Library.SetFlags["ACXAutoSummon"](false) end)
                Champs.LastMessage = "Got " .. Hit .. " - auto summon stopped"
                pcall(function() Library:Notify("Summon", Champs.LastMessage, 10) end)
            end
        elseif Result ~= Champs.LastMessage then
            Champs.LastMessage = Result
        end
    end
    if C.AutoDismantle and Every("dismantle", 20) then Champs.Dismantle() end
    if C.AutoEquipBest and Every("equip", 15) then Champs.EquipBest() end
end

---- Raid ----

local Raid = { }

function Raid.Step()
    local C = Config()
    if Game.InRun() then
        -- ช่วงพักระหว่างด่าน: โหวตการ์ดใบแรกแล้วกดพร้อม
        local Text = Svc.Globals and Svc.Fusion and Svc.Fusion.peek(Svc.Globals.RaidIntermission)
        if C.AutoRaidCard and type(Text) == "string" and Text ~= "" and Text ~= Raid.LastIntermission then
            Raid.LastIntermission = Text
            local Ok, Data = pcall(function() return game:GetService("HttpService"):JSONDecode(Text) end)
            if Ok and type(Data) == "table" then
                local Cards = Data.cards or Data.offers or Data.options or Data.choices
                local First = type(Cards) == "table" and Cards[1]
                local Card = type(First) == "table" and (First.id or First.cardId) or First
                if Card then Fire("Raid_VoteCard", Card) end
            end
            task.delay(1, function() Fire("Raid_ReadyNextStage") end)
        end
        return
    end
    if not C.AutoRaid then return end
    local Current = Lobby.Current()
    if not Current then
        if Every("raid", 10) then Fire("Lobby_SetChosenChallenge", "raid", math.max(1, math.floor(tonumber(C.RaidTier) or 1))) end
    elseif Current.gamemodeId == "raid" then
        Lobby.Ready()
    elseif Every("lobbyleave", 10) then
        pcall(Svc.Lobby.Leave)
    end
end

---- ข้ามบทพูดใน mission / ข้าม tips ----

pcall(function()
    local Remotes = ReplicatedStorage:WaitForChild("Network", 10)
    TrackConnection(Remotes.StageScene_Talk.OnClientEvent:Connect(function()
        if Config().AutoSkipScenes then task.delay(0.6, function() Fire("StageScene_Continue") end) end
    end))
    TrackConnection(Remotes.MissionTalk_Open.OnClientEvent:Connect(function(RunId)
        if Config().AutoSkipScenes then task.delay(0.6, function() Fire("MissionTalk_Ended", RunId) end) end
    end))
    TrackConnection(Remotes.Lobby_Notice.OnClientEvent:Connect(function(Notice)
        local Text = type(Notice) == "table" and (Notice.template or Notice[1]) or Notice
        if type(Notice) == "table" and type(Notice.args) == "table" then
            Text = tostring(Text):gsub("{(%w+)}", function(Key) return tostring(Notice.args[Key] or Key) end)
        end
        Lobby.LastNotice = tostring(Text)
    end))
end)

---- Upgrade: Fuse / Evolve / Lock / Trait Reroll / Booster ----
-- วัดสด 2026-11-27:
--   Fuse (ดาว) = FuseChampion(targetUid, { donorUid }) - ChampionRules.autoFill เลือกตัวซ้ำให้ครบพอดี 1 ดาว (ไม่กิน shiny/ล็อก/ใส่อยู่)
--   Evolve = EvolveChampion(uid) - EvolveRules.evolvesInto(id) / recipeFor / Config.EvolveConfig.COSTS (ki_shard, ทอง ...)
--   Lock = SetChampionLocks({ [uid] = true/false })
--   Trait = RerollChampionTrait(uid, slot) ใช้ trait_tokens ทีละ 1 / ช่อง 2 ต้องมีดาวถึง (TraitDefs.getSlotStarRequirement)
--   Booster = UseBooster(itemId) เฉพาะ ItemDefs.isTimedBoost (xp/damage/gold_booster)

local Upgrade = { }

local function Equipped()
    local Set = { }
    for _, Uid in ipairs(Peek("EquippedChampions") or { }) do Set[Uid] = true end
    return Set
end

local function RarityOf(Champion)
    local Ok, Def = pcall(function() return Game.Defs.get(Champion.id) end)
    return Ok and type(Def) == "table" and Def.rarity or nil, Ok and type(Def) == "table" and Def.displayName or tostring(Champion.id)
end

function Upgrade.ChampionLabel(Uid, Champion)
    local _, Name = RarityOf(Champion)
    return string.format("%s %s(%s)", Name, (Champion.stars or 0) > 0 and (string.rep("*", Champion.stars) .. " ") or "", tostring(Uid):sub(-4))
end

-- รวมดาว: ลองทุกตัวเป็นเป้า (ใส่อยู่ > shiny > ดาว > xp) ใช้แผนแรกที่เกมรับ (ChampionRules.planStarUp)
-- shiny เป็นตัวกินไม่ได้ (autoFill ข้าม) -> ถ้ามี shiny อยู่ ต้องให้ shiny เป็นเป้า
function Upgrade.Fuse()
    local Ok, ChampionRules = pcall(require, ReplicatedStorage.Shared.ChampionRules)
    if not Ok then return 0 end
    local Champions, InTeam = Peek("Champions") or { }, Equipped()
    local IsEquipped = function(Uid) return InTeam[Uid] == true end
    local Candidates = { }
    -- ข้ามตัว Shiny (ผู้ใช้ 2026-11-27): ไม่ให้ shiny เป็นตัวรับดาวด้วย (ตัวกินเกมไม่รับ shiny อยู่แล้ว)
    local IgnoreShiny = Config().FuseIgnoreShiny == true
    for Uid, Champion in pairs(Champions) do
        if not (IgnoreShiny and Champion.shiny) then
            table.insert(Candidates, { Uid = Uid, Score = (InTeam[Uid] and 1e15 or 0) + (Champion.shiny and 1e13 or 0) + (Champion.stars or 0) * 1e10 + (Champion.total_xp or 0) })
        end
    end
    table.sort(Candidates, function(A, B) return A.Score > B.Score end)
    for _, Target in ipairs(Candidates) do
        local Okay, Donors = pcall(ChampionRules.autoFill, Champions, Target.Uid, IsEquipped)
        if Okay and type(Donors) == "table" and #Donors > 0 and ChampionRules.planStarUp(Champions, Target.Uid, Donors, IsEquipped) then
            local Result, Reason = Invoke("FuseChampion", Target.Uid, Donors)
            if Succeeded(Result) then return 1 end
            Upgrade.LastReason = tostring(type(Result) == "table" and Result.reason or Reason)
            return 0
        end
    end
    return 0
end

function Upgrade.Evolve()
    local Ok, EvolveRules = pcall(require, ReplicatedStorage.Shared.EvolveRules)
    if not Ok then return 0 end
    local Items = Peek("Items") or { }
    for Uid, Champion in pairs(Peek("Champions") or { }) do
        -- recipeFor(id) = { from, to, requirements = { { item_id, amount } } } (วัดสด ki_warrior -> ultimate_ki_warrior ใช้ ki_shard 1)
        local Okay, Recipe = pcall(EvolveRules.recipeFor, Champion.id)
        if Okay and type(Recipe) == "table" and Recipe.to then
            local Enough = true
            for _, Need in ipairs(Recipe.requirements or { }) do
                if (tonumber(Items[Need.item_id]) or 0) < (tonumber(Need.amount) or 0) then Enough = false end
            end
            if Enough and (Upgrade.Failed["evolve/" .. Uid] or 0) < os.clock() then
                local Result, Reason = Invoke("EvolveChampion", Uid)
                if Succeeded(Result) then return 1 end
                Upgrade.Failed["evolve/" .. Uid] = os.clock() + 120
                Upgrade.LastReason = tostring(type(Result) == "table" and Result.reason or Reason)
            end
        end
    end
    return 0
end
Upgrade.Failed = { }

function Upgrade.LockPlan()
    local Rarities, Changes, Count = Config().LockRarities or { }, { }, 0
    for Uid, Champion in pairs(Peek("Champions") or { }) do
        local Rarity = RarityOf(Champion)
        if Champion.locked ~= true and ((Rarity and Rarities[Rarity]) or (Config().LockShiny and Champion.shiny)) then
            Changes[Uid], Count = true, Count + 1
        end
    end
    return Changes, Count
end

function Upgrade.Lock()
    local Changes, Count = Upgrade.LockPlan()
    if Count == 0 then return 0 end
    return Succeeded((Invoke("SetChampionLocks", Changes))) and Count or 0
end

-- สุ่ม trait จนได้ตัวที่เลือก (หยุดเองเมื่อได้ / token หมด)
function Upgrade.TraitOf(Uid, Slot)
    local Champion = (Peek("Champions") or { })[Uid]
    local Traits = Champion and Champion.traits or { }
    return Traits[Slot] or Traits[tostring(Slot)] or Traits[tonumber(Slot)]
end

function Upgrade.Reroll()
    local C = Config()
    local Uid, Slot = C.RerollChampion, tostring(C.RerollSlot or "1")
    local Wanted = C.RerollWanted or { }
    if not (Uid and (Peek("Champions") or { })[Uid]) then return false, "Pick a champion" end
    if next(Wanted) == nil then return false, "Pick the traits you want" end
    local Current = Upgrade.TraitOf(Uid, Slot)
    if Current and Wanted[Current] then
        C.AutoReroll = false
        SaveConfiguration()
        pcall(function() Library.SetFlags["ACXAutoReroll"](false) end)
        return false, "Got " .. tostring(Current) .. " - stopped"
    end
    if (tonumber((Peek("Items") or { }).trait_tokens) or 0) < 1 then return false, "No trait tokens left" end
    local Result, Reason = Invoke("RerollChampionTrait", Uid, Slot)
    if not Succeeded(Result) then return false, tostring(type(Result) == "table" and Result.reason or Reason or "Reroll refused") end
    return true, "Rolled: " .. tostring(Upgrade.TraitOf(Uid, Slot))
end

function Upgrade.Boosters()
    local Boosts = Peek("Boosts") or { }
    local Items = Peek("Items") or { }
    local Now = workspace:GetServerTimeNow()
    for Item, On in pairs(Config().BoosterList or { }) do
        local Active = Boosts[Item]
        local Left = type(Active) == "number" and (Active - Now) or (type(Active) == "table" and (tonumber(Active.endsAt or Active.expiresAt or Active.until_ts) or 0) - Now) or 0
        if On and Left <= 5 and (tonumber(Items[Item]) or 0) > 0 then Invoke("UseBooster", Item) end
    end
end

function Upgrade.Step()
    local C = Config()
    if Game.InRun() then return end
    if C.AutoLock and Every("lock", 10) then Upgrade.Lock() end
    if C.AutoFuse and Every("fuse", 8) then Upgrade.Fuse() end
    if C.AutoEvolve and Every("evolve", 15) then Upgrade.Evolve() end
    if C.AutoBoosters and Every("boost", 20) then Upgrade.Boosters() end
    if C.AutoReroll and Every("reroll", 1.5) then
        local _, Message = Upgrade.Reroll()
        Upgrade.RerollMessage = Message
        if Message and (Message:find("stopped") or Message:find("No trait") or Message:find("Pick")) then
            C.AutoReroll = false
            pcall(function() Library.SetFlags["ACXAutoReroll"](false) end)
        end
    end
end

---- Shop: Merchant / Craft ----
-- PurchaseMerchantOffer(merchantId, offerIndex, จำนวน) / MerchantCatalog.isOpen / weeklyLeft / getMaxAffordableQuantity
-- CraftingRecipes ยังว่าง (เกมยังไม่มีสูตร) -> ปุ่ม craft แสดงเฉพาะเมื่อมีสูตร

local Shop = { }

function Shop.Offers()
    local List = { }
    local Ok, Catalog = pcall(require, ReplicatedStorage.Config.MerchantCatalog)
    if not Ok then return List end
    for Id, Merchant in pairs(Catalog.getAll()) do
        for Index, Offer in ipairs(Merchant.offers or { }) do
            local Pack = Offer.packSize and Offer.packSize > 1 and (" x" .. Offer.packSize) or ""
            table.insert(List, {
                Key = Id .. "/" .. Offer.itemId,
                Merchant = Id, Index = Index, Offer = Offer, Currency = Merchant.currencyId,
                Label = string.format("%s: %s%s (%s %s)", (Merchant.displayName or Id):gsub(" Merchant", ""), tostring(Offer.itemId):gsub("_", " "), Pack, tostring(Offer.price), tostring(Merchant.currencyId):gsub("_", " ")),
            })
        end
    end
    table.sort(List, function(A, B) return A.Label < B.Label end)
    return List, Catalog
end

function Shop.Buy()
    local Wanted = Config().MerchantBuy or { }
    if next(Wanted) == nil then return 0 end
    local List, Catalog = Shop.Offers()
    local Bought, Now = 0, workspace:GetServerTimeNow()
    for _, Each in ipairs(List) do
        if Wanted[Each.Key] and (Shop.Failed[Each.Key] or 0) < os.clock() then
            local Merchant = Catalog.get(Each.Merchant)
            local Open = pcall(Catalog.isOpen, Merchant, Now) and Catalog.isOpen(Merchant, Now)
            local Unlocked = select(2, pcall(Catalog.isOfferUnlocked, Each.Offer, Peek("ClearedBosses")))
            local Have = (tonumber((Peek("Items") or { })[Each.Currency]) or 0) - (Each.Currency == "gold" and (tonumber(Config().MerchantKeepGold) or 0) or 0)
            local Ok, Amount = pcall(Catalog.getMaxAffordableQuantity, Each.Offer, math.max(0, Have))
            Amount = Ok and tonumber(Amount) or math.floor(math.max(0, Have) / (Each.Offer.price or math.huge))
            Amount = math.min(Amount, Catalog.maxQuantity or 99)
            local Weekly = Peek("MerchantWeeklyBuys")
            local Okay, Left = pcall(Catalog.weeklyLeft, Each.Offer, Weekly and Weekly[Catalog.weeklyKey(Each.Merchant, Each.Offer.itemId)], Svc.Quests.dailyWeekOf(Now))
            if Okay and Left then Amount = math.min(Amount, Left) end
            if Open and Unlocked ~= false and Amount >= 1 then
                local Result, Reason = Invoke("PurchaseMerchantOffer", Each.Merchant, Each.Index, Amount)
                if Succeeded(Result) then Bought += Amount else Shop.Failed[Each.Key], Shop.LastReason = os.clock() + 60, tostring(type(Result) == "table" and Result.reason or Reason) end
            end
        end
    end
    return Bought
end
Shop.Failed = { }

function Shop.Recipes()
    local Ok, Recipes = pcall(require, ReplicatedStorage.Config.CraftingRecipes)
    local List = { }
    for _, Recipe in pairs(Ok and Recipes or { }) do
        if type(Recipe) == "table" and Recipe.Id then table.insert(List, Recipe) end
    end
    return List
end

function Shop.Step()
    if Game.InRun() then return end
    if Config().AutoMerchant and Every("merchant", 20) then Shop.Buy() end
end

---- Party: รับคำเชิญอัตโนมัติ ----
-- Lobby_InviteReceived(lobbyId, ...) -> Lobby_RespondToInvite(lobbyId, true) / เชิญ = Lobby_InvitePlayer(userId)

local Party = { }
pcall(function()
    TrackConnection(Game.Net.Lobby_InviteReceived.OnClientEvent:Connect(function(LobbyId, FromName, Info)
        if not Config().AutoAcceptInvite or Game.InRun() then return end
        local From = type(FromName) == "string" and Players:FindFirstChild(FromName) or nil
        if not From and type(Info) == "table" then
            local Id = tonumber(Info.leaderUserId or Info.from_user_id or Info.userId)
            From = Id and Players:GetPlayerByUserId(Id)
        end
        if Config().InviteFriendsOnly then
            local Friend = From and select(2, pcall(LocalPlayer.IsFriendsWith, LocalPlayer, From.UserId))
            if Friend ~= true then return end
        end
        Party.LastInvite = tostring(FromName)
        task.delay(1, function() Fire("Lobby_RespondToInvite", LobbyId, true) end)
    end))
end)

function Party.Invite(Name)
    local Target = Players:FindFirstChild(Name or "")
    if not Target then return false, "Player not in this server" end
    if not Lobby.Current() then return false, "Open a mission or raid lobby first" end
    Fire("Lobby_InvitePlayer", Target.UserId)
    return true
end

---- Tips: ข้าม tip ทั้งหมด ----
-- Config.Tips.LOSS/CHAMPIONS/GUARD = { id, max } / server นับ TipsShown[id] -> ยิง Tips_Shown(id) จนครบ max = ไม่ขึ้นอีก

local Tips = { }
function Tips.Skip()
    local Ok, Config_ = pcall(require, ReplicatedStorage.Config.Tips)
    if not Ok then return 0 end
    local Shown, Count = Peek("TipsShown") or { }, 0
    for _, Group in pairs(Config_) do
        if type(Group) == "table" then
            for _, Tip in pairs(Group) do
                if type(Tip) == "table" and type(Tip.id) == "string" and (tonumber(Shown[Tip.id]) or 0) < (tonumber(Tip.max) or 1) then
                    Fire("Tips_Shown", Tip.id)
                    Count += 1
                end
            end
        end
    end
    local Spotlight = LocalPlayer.PlayerGui:FindFirstChild("SpotlightTip")
    if Spotlight and Spotlight:IsA("ScreenGui") then Spotlight.Enabled = false end
    return Count
end

function Tips.Step()
    if Config().AutoSkipTips and Every("tips", 10) then Tips.Skip() end
end

---- Webhook (Discord) ----

local Webhook = { }

function Webhook.Post(Embed)
    local Url = tostring(Config().WebhookURL or "")
    if not Url:match("^https://[%w%.]*discord[%w%.]*%.com/api/webhooks/") then return false, "Invalid webhook URL" end
    local Send = request or http_request or (syn and syn.request) or (http and http.request)
    if not Send then return false, "No request function" end
    local Ping = tostring(Config().WebhookPing or ""):gsub("%D", "")
    Embed.author = { name = LocalPlayer.Name }
    Embed.footer = { text = "Valkyrie Hub · Anime Champions X" }
    Embed.timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ")
    Embed.color = Embed.color or 0x19FFFF
    local Ok, Response = pcall(Send, {
        Url = Url, Method = "POST", Headers = { ["Content-Type"] = "application/json" },
        Body = HttpService:JSONEncode({ username = "Valkyrie Hub", content = Ping ~= "" and ("<@" .. Ping .. ">") or nil, embeds = { Embed } }),
    })
    local Code = Ok and type(Response) == "table" and tonumber(Response.StatusCode) or 0
    return Code >= 200 and Code < 300, Ok and Code or Response
end

function Webhook.Balance()
    local Items = Peek("Items") or { }
    local Function = function(Value) return tostring(math.floor(tonumber(Value) or 0)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "") end
    return string.format("Gold **%s** · Gems **%s** · Trait tokens **%s**", Function(Items.gold), Function(Items.gems), Function(Items.trait_tokens))
end

function Webhook.Run(Outcome)
    if not Config().WebhookRuns then return end
    local State = ReplicatedStorage:FindFirstChild("GamemodeState")
    local Label = State and (State:GetAttribute("StageLabel") or State:GetAttribute("ActivityId")) or "Run"
    local Win = tostring(Outcome):lower():find("victor") ~= nil
    Webhook.Post({
        title = (Win and "Victory" or "Run ended") .. " · " .. tostring(Label),
        description = "Result: **" .. tostring(Outcome) .. "**\n" .. Webhook.Balance(),
        color = Win and 0x2ECC71 or 0xF0283F,
    })
end

-- แชมป์ใหม่จากตู้ (rarity ที่ตั้งไว้ขึ้นไป) - เทียบรายชื่อแชมป์ก่อน/หลัง
Webhook.Known = nil
function Webhook.Summons()
    local Champions = Peek("Champions") or { }
    if Webhook.Known == nil then
        Webhook.Known = { }
        for Uid in pairs(Champions) do Webhook.Known[Uid] = true end
        return
    end
    if not Config().WebhookSummon then
        for Uid in pairs(Champions) do Webhook.Known[Uid] = true end
        return
    end
    local Order = { Rare = 1, Epic = 2, Legendary = 3, Mythic = 4, Secret = 5 }
    local Lines = { }
    for Uid, Champion in pairs(Champions) do
        if not Webhook.Known[Uid] then
            Webhook.Known[Uid] = true
            local Rarity, Name = RarityOf(Champion)
            if (Order[Rarity] or 0) >= (Order[Config().WebhookMinRarity or "Legendary"] or 3) or Champion.shiny then
                table.insert(Lines, "- " .. (Champion.shiny and "Shiny " or "") .. tostring(Name) .. " (" .. tostring(Rarity) .. ")")
            end
        end
    end
    if #Lines > 0 then
        Webhook.Post({ title = "New champion", description = table.concat(Lines, "\n") .. "\n" .. Webhook.Balance(), color = 0xFFD700 })
    end
end

pcall(function()
    TrackConnection(Game.Net.MatchResults_OutcomeBanner.OnClientEvent:Connect(function(Outcome)
        task.spawn(Webhook.Run, Outcome)
    end))
end)

function Webhook.Step()
    if Every("webhook", 3) then pcall(Webhook.Summons) end
end

---- ลูปรวม (ทุก 3 วิ) ----

task.spawn(function()
    while Alive() do
        pcall(Quest.Step)
        pcall(Rewards.Step)
        pcall(Champs.Step)
        pcall(Raid.Step)
        pcall(Upgrade.Step)
        pcall(Shop.Step)
        pcall(Tips.Step)
        pcall(Webhook.Step)
        task.wait(3)
    end
end)

---- ============ Target Picker (หน้าต่างแยก ตามสไตล์ UI ของเกม) ============ ----
--
-- สี/ฟอนต์เอามาจาก Config.ui.Theme ของเกม: พื้นดำทึบ (fill transparency 0.06), ขอบ gradient #0F7FFF > #19FFFF > #0F7FFF
-- เอียง 38 องศา, การ์ด tile #030406 > #0F1C2F ขอบ #263850, การ์ดที่เลือก #26569E > #002547 ขอบขาว,
-- pill toggle #17D7F9 > #0083EE ขอบ #19FFFF, ตัวหนังสือขาวขอบ #001522, ตัวรอง #9FCEEC, บอส #F0283F
-- หัวข้อ Montserrat Heavy / ตัวอ่าน FredokaOne (font ชุดเดียวกับเกม)

local Picker = { Rows = { }, ModelOf = { } }

local Palette = {
    Black = Color3.fromRGB(0, 0, 0),
    Edge = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromHex("0F7FFF")),
        ColorSequenceKeypoint.new(0.5, Color3.fromHex("19FFFF")),
        ColorSequenceKeypoint.new(1, Color3.fromHex("0F7FFF")),
    }),
    Tile = ColorSequence.new(Color3.fromHex("030406"), Color3.fromHex("0F1C2F")),
    TileEdge = Color3.fromHex("263850"),
    Picked = ColorSequence.new(Color3.fromHex("26569E"), Color3.fromHex("002547")),
    Pill = ColorSequence.new(Color3.fromHex("17D7F9"), Color3.fromHex("0083EE")),
    PillTrack = Color3.fromHex("15294D"),
    PillRim = Color3.fromHex("29505E"),
    Cyan = Color3.fromHex("19FFFF"),
    Text = Color3.fromRGB(255, 255, 255),
    Muted = Color3.fromHex("9FCEEC"),
    Outline = Color3.fromHex("001522"),
    Boss = Color3.fromHex("F0283F"),
    Band = Color3.fromHex("003D57"),
}

local FontDisplay = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
local FontBody = Font.new("rbxasset://fonts/families/FredokaOne.json")

local function New(Class, Props, Children)
    local Object = Instance.new(Class)
    for Key, Value in pairs(Props or { }) do Object[Key] = Value end
    for _, Child in ipairs(Children or { }) do Child.Parent = Object end
    return Object
end

local function Corner(Radius) return New("UICorner", { CornerRadius = UDim.new(0, Radius) }) end

local function Stroke(Color, Thickness, Gradient, Rotation, Sharp)
    local Line = New("UIStroke", {
        Color = Gradient and Color3.new(1, 1, 1) or Color, Thickness = Thickness,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Sharp and Enum.LineJoinMode.Miter or Enum.LineJoinMode.Round,
    })
    if Gradient then New("UIGradient", { Color = Gradient, Rotation = Rotation or 38, Parent = Line }) end
    return Line
end

local function Text(Props)
    local Label = New("TextLabel", {
        BackgroundTransparency = 1, FontFace = Props.Font or FontBody, TextSize = Props.Size or 15,
        TextColor3 = Props.Color or Palette.Text, Text = Props.Text or "", TextXAlignment = Props.AlignX or Enum.TextXAlignment.Left,
        Size = Props.Box or UDim2.new(1, 0, 0, 18), Position = Props.Position or UDim2.new(),
        AnchorPoint = Props.Anchor or Vector2.zero, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = Props.Z or 3,
    })
    if Props.Outline ~= false then
        New("UIStroke", { Color = Palette.Outline, Thickness = Props.Outline or 1.4, Parent = Label })
    end
    return Label
end

local function Tween(Object, Goal, Time)
    game:GetService("TweenService"):Create(Object, TweenInfo.new(Time or 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), Goal):Play()
end

-- ปุ่มเหลี่ยมเล็กแบบปุ่ม small ของเกม (corner 3, ขอบ 2) - กดแล้วยุบ 0.94 ตาม Theme.Motion.scale.press
local function SmallButton(Label, Width, OnClick)
    local Button = New("TextButton", {
        AutoButtonColor = false, Text = "", Size = UDim2.fromOffset(Width, 26),
        BackgroundColor3 = Palette.PillTrack, ZIndex = 3,
    }, { Corner(3), Stroke(Palette.PillRim, 2) })
    local Scale = New("UIScale", { Parent = Button })
    local Caption = Text({ Text = Label, Size = 13, AlignX = Enum.TextXAlignment.Center, Box = UDim2.fromScale(1, 1), Z = 4 })
    Caption.Parent = Button
    Button.MouseEnter:Connect(function() Tween(Button, { BackgroundColor3 = Color3.fromHex("1D3A66") }) end)
    Button.MouseLeave:Connect(function() Tween(Button, { BackgroundColor3 = Palette.PillTrack }) Tween(Scale, { Scale = 1 }) end)
    Button.MouseButton1Down:Connect(function() Tween(Scale, { Scale = 0.94 }, 0.08) end)
    Button.MouseButton1Up:Connect(function() Tween(Scale, { Scale = 1 }) end)
    Button.MouseButton1Click:Connect(OnClick)
    return Button
end

-- หน้าต่างสี่เหลี่ยมแนวนอนแบบหน้าต่างหลัก (ลากได้ จำตำแหน่ง) - การ์ดมอนเป็นตาราง / เลือกมอนอย่างเดียว (โหมดอยู่ใน hub)
local PickerSize = Vector2.new(600, 430)

function Picker.Build()
    if Picker.Gui and Picker.Gui.Parent then return Picker.Gui end

    local Gui = New("ScreenGui", { Name = "\0", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 20, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
    local Saved = Config().PickerWindowPos
    local Panel = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(PickerSize.X, PickerSize.Y),
        Position = type(Saved) == "table" and #Saved == 4 and UDim2.new(Saved[1], Saved[2], Saved[3], Saved[4]) or UDim2.fromScale(0.5, 0.5),
        BackgroundColor3 = Palette.Black, Parent = Gui,
    }, { Corner(6), Stroke(nil, 3, Palette.Edge, 38) })
    local Scale = New("UIScale", { Parent = Panel })

    -- จอเล็กย่อทั้งหน้าต่างให้พอดีจอ
    local function Refit()
        local Camera = workspace.CurrentCamera
        local View = Camera and Camera.ViewportSize or Vector2.new(1280, 720)
        Picker.Fit = math.clamp(math.min((View.X - 40) / PickerSize.X, (View.Y - 40) / PickerSize.Y), 0.5, 1)
        Scale.Scale = Picker.Fit
    end
    Refit()
    if workspace.CurrentCamera then
        TrackConnection(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(Refit))
    end

    -- แถบเฉียงหลังหัวข้อ (bands ของหน้าต่างบทสนทนาในเกม: สี #003D57 เอียง -10)
    local Clip = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 70), ClipsDescendants = true, ZIndex = 1, Parent = Panel })
    New("Frame", {
        BackgroundColor3 = Palette.Band, BorderSizePixel = 0, Rotation = -6, Size = UDim2.new(1.3, 0, 0, 30),
        Position = UDim2.new(-0.15, 0, 0, 24), ZIndex = 1, Parent = Clip,
    }, { New("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(1, 0.9) }) }) })
    New("Frame", {
        BackgroundColor3 = Palette.Cyan, BorderSizePixel = 0, Rotation = -6, Size = UDim2.new(0.42, 0, 0, 2),
        Position = UDim2.new(0.4, 0, 0, 30), ZIndex = 2, Parent = Clip,
    }, { New("UIGradient", { Transparency = NumberSequence.new(1, 0) }) })

    Text({ Text = "VALKYRIE  //  TARGET LOCK", Size = 11, Color = Palette.Cyan, Position = UDim2.fromOffset(18, 12), Outline = false }).Parent = Panel
    Text({ Text = "ENEMIES", Font = FontDisplay, Size = 26, Position = UDim2.fromOffset(16, 26), Box = UDim2.fromOffset(200, 30), Outline = 2.2 }).Parent = Panel

    local Count = Text({ Text = "", Font = FontDisplay, Size = 13, Color = Palette.Cyan, AlignX = Enum.TextXAlignment.Right,
        Anchor = Vector2.new(1, 0), Position = UDim2.new(1, -54, 0, 21), Box = UDim2.fromOffset(160, 20) })
    Count.Parent = Panel
    Picker.Count = Count

    local Close = New("TextButton", {
        AutoButtonColor = false, Text = "", Size = UDim2.fromOffset(30, 30), AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -12, 0, 16), BackgroundColor3 = Palette.Black, ZIndex = 4, Parent = Panel,
    }, { Corner(15), Stroke(nil, 2, Palette.Edge, 38) })
    Text({ Text = "X", Font = FontDisplay, Size = 14, AlignX = Enum.TextXAlignment.Center, Box = UDim2.fromScale(1, 1), Z = 5 }).Parent = Close
    Close.MouseButton1Click:Connect(function() Picker.SetOpen(false) end)

    local Hint = Text({ Text = "", Size = 12, Color = Palette.Muted, Position = UDim2.fromOffset(18, 62), Box = UDim2.new(1, -36, 0, 16), Outline = false })
    Hint.Parent = Panel
    Picker.Hint = Hint

    -- ตารางการ์ด 4 คอลัมน์ ในช่อง well มืดแบบเกม
    local Well = New("Frame", {
        Size = UDim2.new(1, -24, 1, -142), Position = UDim2.fromOffset(12, 84), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 2, Parent = Panel,
    }, { Corner(5), New("UIGradient", { Color = ColorSequence.new(Color3.fromHex("090E14"), Color3.fromHex("0C141D")), Rotation = 90 }), Stroke(Color3.fromHex("18293A"), 2) })
    local List = New("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 4, ScrollBarImageColor3 = Color3.new(1, 1, 1), ScrollBarImageTransparency = 0.2,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 3, Parent = Well,
    }, {
        New("UIGridLayout", { CellSize = UDim2.fromOffset(129, 152), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
        New("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }),
    })
    Picker.List = List

    -- แถบล่าง: สถานะซ้าย / ปุ่มขวา
    local Foot = New("Frame", {
        Size = UDim2.new(1, -356, 0, 36), Position = UDim2.new(0, 12, 1, -48), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 2, Parent = Panel,
    }, { Corner(5), New("UIGradient", { Color = Palette.Tile, Rotation = 90 }), Stroke(Palette.TileEdge, 2) })
    local Dot = New("Frame", { Size = UDim2.fromOffset(8, 8), Position = UDim2.new(0, 12, 0.5, -4), BackgroundColor3 = Palette.PillRim, ZIndex = 3, Parent = Foot }, { Corner(4) })
    local Status = Text({ Text = "", Size = 13, Position = UDim2.fromOffset(28, 0), Box = UDim2.new(1, -36, 1, 0), Z = 3 })
    Status.Parent = Foot
    Picker.Dot, Picker.Status = Dot, Status

    local Bar = New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(326, 30), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 1, -45), ZIndex = 2, Parent = Panel },
        { New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Right }) })
    SmallButton("REFRESH", 104, function() Picker.Render() end).Parent = Bar
    SmallButton("ALL", 104, function()
        local Selected = { }
        -- ตัวที่เลือกไว้แล้วคงลำดับเดิม ตัวที่เหลือต่อท้ายตามลำดับการ์ด
        local Ranks, Rest, Next = SelectedRanks(), { }, 0
        for Name, Rank in pairs(Ranks) do
            Selected[Name] = Rank
            Next = math.max(Next, Rank)
        end
        for _, Row in pairs(Picker.Rows) do
            if not Selected[Row.Name] then table.insert(Rest, Row) end
        end
        table.sort(Rest, function(A, B) return A.Row.LayoutOrder < B.Row.LayoutOrder end)
        for _, Row in ipairs(Rest) do
            Next += 1
            Selected[Row.Name] = Next
        end
        Picker.Commit(Selected)
    end).Parent = Bar
    SmallButton("CLEAR", 104, function() Picker.Commit({ }) end).Parent = Bar

    -- ลากจากแถบหัว
    local UserInput = game:GetService("UserInputService")
    local DragStart, PanelStart
    local Grip = New("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, -230, 0, 60), ZIndex = 3, Parent = Panel })
    Grip.InputBegan:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
            DragStart, PanelStart = Input.Position, Panel.Position
        end
    end)
    TrackConnection(UserInput.InputChanged:Connect(function(Input)
        if not DragStart then return end
        if Input.UserInputType ~= Enum.UserInputType.MouseMovement and Input.UserInputType ~= Enum.UserInputType.Touch then return end
        local Delta = Input.Position - DragStart
        Panel.Position = UDim2.new(PanelStart.X.Scale, PanelStart.X.Offset + Delta.X, PanelStart.Y.Scale, PanelStart.Y.Offset + Delta.Y)
    end))
    TrackConnection(UserInput.InputEnded:Connect(function(Input)
        if DragStart and (Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch) then
            DragStart = nil
            local P = Panel.Position
            Config().PickerWindowPos = { P.X.Scale, P.X.Offset, P.Y.Scale, P.Y.Offset }
            SaveConfiguration()
        end
    end))

    if not pcall(function() Gui.Parent = gethui and gethui() or game:GetService("CoreGui") end) then
        Gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
    end
    table.insert(getgenv().ValkyrieGuis, Gui)
    Picker.Gui, Picker.Panel = Gui, Panel
    Picker.Refresh()
    return Gui
end

-- เลือกมอนใน picker = รายชื่อให้ Auto Farm Selected (ไม่สลับโหมดให้ - Nearest / Selected เป็นสวิตช์แยกใน hub)
function Picker.Commit(Selected)
    Config().SelectedEnemies = Selected
    SaveConfiguration()
    Farm.Current = nil
    Picker.Refresh()
end

function Picker.Refresh()
    if Picker.Count then
        local Total = 0
        for _ in pairs(SelectedRanks()) do Total += 1 end
        Picker.Count.Text = Total > 0 and (Total .. " SELECTED") or ""
    end
    if Picker.Hint then
        Picker.Hint.Text = "Tap enemies in priority order - 1 is attacked first, then 2, 3 ..."
    end
    Picker.Render()
end

-- รวม pack ตามชื่อมอน: ชื่อ / ช่วงเลเวล / จำนวน pack / เป็นบอสไหม
function Picker.Catalog()
    local Root = Game.Root()
    local Groups = { }
    for _, Entry in ipairs(Game.Enemies()) do
        local Distance = Root and (Entry.Centroid - Root.Position).Magnitude or 0
        for Name in pairs(Entry.Names) do
            local Group = Groups[Name]
            if not Group then
                Group = { Name = Name, Min = math.huge, Max = 0, Packs = 0, Boss = false, Near = math.huge }
                Groups[Name] = Group
            end
            Group.Packs += 1
            Group.Min, Group.Max = math.min(Group.Min, Entry.Level), math.max(Group.Max, Entry.Level)
            Group.Boss = Group.Boss or Entry.Boss
            Group.Near = math.min(Group.Near, Distance)
            Group.Model = Group.Model or Entry.Models[Name]
            if Entry.Models[Name] then Picker.ModelOf[Name] = Entry.Models[Name] end
        end
    end
    for Name in pairs(SelectedRanks()) do
        if not Groups[Name] then Groups[Name] = { Name = Name, Min = 0, Max = 0, Packs = 0, Boss = false, Near = math.huge } end
    end
    local List = { }
    for _, Group in pairs(Groups) do table.insert(List, Group) end
    table.sort(List, function(A, B)
        if A.Boss ~= B.Boss then return B.Boss end
        if A.Min ~= B.Min then return A.Min < B.Min end
        return A.Name < B.Name
    end)
    return List
end

-- รูปมอน: clone โมเดลต้นแบบของเกม (ReplicatedStorage.Characters.<ชื่อโมเดล> = R15 ชิ้นแข็ง เรนเดอร์ใน viewport ได้)
-- ใส่ ViewportFrame กล้องจับหัว / ไม่มีโมเดล = ตัวย่อชื่อ
local function DrawPreview(Holder, Group)
    local ModelName = Group.Model or Picker.ModelOf[Group.Name]
    local Characters = ReplicatedStorage:FindFirstChild("Characters")
    local Source = ModelName and Characters and Characters:FindFirstChild(ModelName)
    if Source and Source:IsA("Model") then
        -- มอนโลกอื่นยังไม่ได้โหลด mesh -> viewport ว่างจนกว่าจะโหลด สั่งโหลดไว้ก่อน
        task.spawn(pcall, game:GetService("ContentProvider").PreloadAsync, game:GetService("ContentProvider"), { Source })
        local Ok = pcall(function()
            local View = New("ViewportFrame", {
                BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = Holder,
                Ambient = Color3.fromRGB(170, 185, 210), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-0.6, -1, -0.8),
            }, { Corner(4) })
            local Model = Source:Clone()
            for _, Each in ipairs(Model:GetDescendants()) do
                if Each:IsA("BaseScript") or Each:IsA("Sound") or Each:IsA("ParticleEmitter") or Each:IsA("Beam") or Each:IsA("Trail") then Each:Destroy() end
            end
            Model:PivotTo(CFrame.new())
            Model.Parent = View
            local Camera = New("Camera", { FieldOfView = 30, Parent = View })
            View.CurrentCamera = Camera
            local Head = Model:FindFirstChild("Head", true)
            local Target, Facing, Distance
            if Head and Head:IsA("BasePart") then
                Target = Head.Position + Vector3.new(0, -Head.Size.Y * 0.25, 0)
                Facing = Head.CFrame.LookVector
                Distance = math.max(Head.Size.Y, Head.Size.X, 1) * 4.2
            else
                local Frame, Size = Model:GetBoundingBox()
                Target, Facing, Distance = Frame.Position + Vector3.new(0, Size.Y * 0.25, 0), Frame.LookVector, Size.Magnitude * 0.9
            end
            Camera.CFrame = CFrame.new(Target + Facing * Distance + Vector3.new(0, Distance * 0.1, 0), Target)
        end)
        if Ok then return end
    end
    local Initials = ""
    for Word in Group.Name:gmatch("%a+") do
        if #Initials < 2 then Initials = Initials .. Word:sub(1, 1):upper() end
    end
    Text({ Text = Initials, Font = FontDisplay, Size = 18, Color = Palette.Muted, AlignX = Enum.TextXAlignment.Center, Box = UDim2.fromScale(1, 1), Z = 5 }).Parent = Holder
end

-- การ์ดมอน (ช่องตาราง 129 x 152): รูปใหญ่ด้านบน / ชื่อ / เลเวล + จำนวนฝูง / ระยะ / ติ๊กมุมขวาบน / ป้าย BOSS มุมซ้ายบน
local function MakeRow(Group)
    local Row = New("TextButton", { AutoButtonColor = false, Text = "", BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 4 }, { Corner(5) })
    local Fill = New("UIGradient", { Color = Palette.Tile, Rotation = 90, Parent = Row })
    local Edge = Stroke(Palette.TileEdge, 2)
    Edge.Parent = Row

    local Frame = New("Frame", {
        Size = UDim2.new(1, -12, 0, 86), Position = UDim2.fromOffset(6, 6), BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true, ZIndex = 5, Parent = Row,
    }, { Corner(4), New("UIGradient", { Color = ColorSequence.new(Color3.fromHex("1A3354"), Color3.fromHex("0C141D")), Rotation = 90 }) })
    local FrameEdge = Stroke(Palette.TileEdge, 2)
    FrameEdge.Parent = Frame
    DrawPreview(Frame, Group)

    local Name = Text({ Text = Group.Name, Size = 14, Position = UDim2.fromOffset(8, 97), Box = UDim2.new(1, -16, 0, 17), Z = 6 })
    Name.Parent = Row
    local Sub = Text({ Text = "", Size = 11, Color = Palette.Muted, Position = UDim2.fromOffset(8, 116), Box = UDim2.new(1, -16, 0, 13), Outline = false, Z = 6 })
    Sub.Parent = Row
    local Far = Text({ Text = "", Size = 11, Color = Palette.Muted, Position = UDim2.fromOffset(8, 131), Box = UDim2.new(1, -16, 0, 13), Outline = false, Z = 6 })
    Far.Parent = Row

    local Tag = New("Frame", { Size = UDim2.fromOffset(40, 16), Position = UDim2.fromOffset(11, 11), BackgroundColor3 = Palette.Boss, ZIndex = 7, Parent = Row }, { Corner(3) })
    Text({ Text = "BOSS", Font = FontDisplay, Size = 10, AlignX = Enum.TextXAlignment.Center, Box = UDim2.fromScale(1, 1), Z = 8, Outline = 1 }).Parent = Tag
    -- ช่องติ๊ก (TickBox ของเกม: กรอบเหลี่ยม ติ๊กแล้วเติม cyan)
    local Tick = New("Frame", {
        Size = UDim2.fromOffset(20, 20), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -11, 0, 11), BackgroundColor3 = Palette.Black, ZIndex = 7, Parent = Row,
    }, { Corner(3), Stroke(Palette.PillRim, 2) })
    local Check = Text({ Text = "", Font = FontDisplay, Size = 13, Color = Palette.Outline, AlignX = Enum.TextXAlignment.Center, Box = UDim2.fromScale(1, 1), Z = 8, Outline = false })
    Check.Parent = Tick

    local Item = { Name = Group.Name, Row = Row, Fill = Fill, Edge = Edge, FrameEdge = FrameEdge, Sub = Sub, Far = Far, Tag = Tag, Tick = Tick, Check = Check, NameLabel = Name, Drawn = Group.Model ~= nil, Frame = Frame }
    local Scale = New("UIScale", { Parent = Row })
    Row.MouseButton1Click:Connect(function()
        -- กด = ต่อท้ายลำดับ / กดตัวที่เลือกแล้ว = เอาออก แล้วเลื่อนลำดับที่ตามหลังขึ้นมา
        local Ranks = table.clone(SelectedRanks())
        local Rank = Ranks[Item.Name]
        if Rank then
            Ranks[Item.Name] = nil
            for Name, Other in pairs(Ranks) do
                if Other > Rank then Ranks[Name] = Other - 1 end
            end
        else
            local Count = 0
            for _ in pairs(Ranks) do Count += 1 end
            Ranks[Item.Name] = Count + 1
        end
        Picker.Commit(Ranks)
    end)
    Row.MouseButton1Down:Connect(function() Tween(Scale, { Scale = 0.96 }, 0.08) end)
    Row.MouseButton1Up:Connect(function() Tween(Scale, { Scale = 1 }) end)
    Row.MouseEnter:Connect(function() Item.Hover = true Picker.Paint(Item) end)
    Row.MouseLeave:Connect(function() Item.Hover = false Tween(Scale, { Scale = 1 }) Picker.Paint(Item) end)
    return Item
end

function Picker.Paint(Item)
    local Rank = SelectedRanks()[Item.Name]
    local On = Rank ~= nil
    local Group = Item.Group
    -- การ์ดที่สร้างตอนมอนยังไม่โหลด (มีแต่ชื่อที่เซฟไว้) = วาดรูปทีหลังเมื่อรู้ชื่อโมเดล
    if not Item.Drawn and (Group.Model or Picker.ModelOf[Item.Name]) then
        Item.Drawn = true
        for _, Child in ipairs(Item.Frame:GetChildren()) do
            if Child:IsA("ViewportFrame") or Child:IsA("TextLabel") then Child:Destroy() end
        end
        DrawPreview(Item.Frame, Group)
    end
    Item.Fill.Color = On and Palette.Picked or Palette.Tile
    Item.Edge.Color = On and Palette.Text or (Item.Hover and Color3.fromHex("65DEFF") or Palette.TileEdge)
    Item.Edge.Thickness = On and 2.5 or 2
    Item.FrameEdge.Color = Group.Boss and Palette.Boss or (On and Palette.Cyan or Palette.TileEdge)
    Item.Tag.Visible = Group.Boss
    Item.Tick.BackgroundColor3 = On and Palette.Cyan or Palette.Black
    Item.Check.Visible = On
    Item.Check.Text = On and tostring(Rank) or ""
    if Group.Packs == 0 then
        Item.Sub.Text, Item.Far.Text = "not in range", ""
    else
        local Level = Group.Min == Group.Max and ("Lv " .. Group.Max) or ("Lv " .. Group.Min .. "-" .. Group.Max)
        Item.Sub.Text = Level .. "  ·  " .. Group.Packs .. (Group.Packs == 1 and " pack" or " packs")
        Item.Far.Text = Group.Near < math.huge and (math.floor(Group.Near) .. " studs away") or ""
    end
end

function Picker.Render()
    if not (Picker.List and Picker.Gui and Picker.Gui.Enabled) then return end
    local Seen = { }
    for Order, Group in ipairs(Picker.Catalog()) do
        local Item = Picker.Rows[Group.Name]
        if not Item then
            Item = MakeRow(Group)
            Item.Row.Parent = Picker.List
            Picker.Rows[Group.Name] = Item
        end
        Item.Group = Group
        Item.Row.LayoutOrder = Order
        Seen[Group.Name] = true
        Picker.Paint(Item)
    end
    for Name, Item in pairs(Picker.Rows) do
        if not Seen[Name] then
            Item.Row:Destroy()
            Picker.Rows[Name] = nil
        end
    end
end

function Picker.UpdateStatus()
    if not Picker.Status then return end
    local Current = Farm.Current
    local Root = Game.Root()
    if Config().AutoFarm and Current and Root then
        Picker.Dot.BackgroundColor3 = Current.Boss and Palette.Boss or Palette.Cyan
        Picker.Status.Text = ("%s  Lv %d  ·  %d studs  ·  %d kills"):format(Current.Lead or "?", Current.Level or 0,
            math.floor((Current.Centroid - Root.Position).Magnitude), Farm.Kills)
    else
        Picker.Dot.BackgroundColor3 = Palette.PillRim
        Picker.Status.Text = Config().AutoFarm and "Searching for a target..." or "Auto Farm is off"
    end
end

function Picker.SetOpen(Open)
    Config().PickerOpen = Open and true or false
    SaveConfiguration()
    if Open then
        Picker.Build()
        Picker.Gui.Enabled = true
        local Scale = Picker.Panel:FindFirstChildOfClass("UIScale")
        Scale.Scale = (Picker.Fit or 1) * 0.94
        Tween(Scale, { Scale = Picker.Fit or 1 }, 0.22)
        Picker.Refresh()
        if not Picker.Loop then
            Picker.Loop = true
            task.spawn(function()
                local Tick = 0
                while Alive() and Picker.Gui and Picker.Gui.Enabled do
                    pcall(Picker.UpdateStatus)
                    Tick += 1
                    if Tick % 6 == 0 then pcall(Picker.Render) end
                    task.wait(0.5)
                end
                Picker.Loop = false
            end)
        end
    elseif Picker.Gui then
        Picker.Gui.Enabled = false
    end
end

getgenv().ValkyrieACX = { Game = Game, Farm = Farm, Picker = Picker, Boss = Boss, Chests = Chests, Upgrade = Upgrade, Shop = Shop, Party = Party, Tips = Tips, Webhook = Webhook, Quest = Quest, Rewards = Rewards, Champs = Champs, Raid = Raid, Lobby = Lobby, Svc = Svc }

---- ============ Main ============ ----

Window:Category("Farming")

local MainPage = Window:Page({ Name = "Farm", Icon = "swords", Columns = 2 })


-- Nearest / Selected = สวิตช์แยกกัน (ผู้ใช้ 2026-11-27 ตัด dropdown โหมดออก) เปิดได้ทีละอัน: เปิดอันหนึ่ง = อีกอันปิดเอง
-- ข้างในยังเป็น AutoFarm + TargetMode เดิม / Nearest ข้ามฝูงบอส (บอสเลือกเองได้ใน Target Picker)
local FarmSwitching = false
local function ApplyFarm(Mode)
    FarmSwitching = true
    if Mode then Config().TargetMode = Mode end
    Config().AutoFarm = Mode ~= nil
    SaveConfiguration()
    if Mode ~= "Nearest" and Library.SetFlags["ACXFarmNearest"] then pcall(Library.SetFlags["ACXFarmNearest"], false) end
    if Mode ~= "Select" and Library.SetFlags["ACXFarmSelected"] then pcall(Library.SetFlags["ACXFarmSelected"], false) end
    FarmSwitching = false
    Farm.Current = nil
    if Mode then Farm.Start() else Farm.Stop() end
end

local function FarmToggle(Section, Name, Description, Flag, Mode)
    Section:Toggle({
        Name = Name,
        Description = Description,
        Flag = Flag,
        Default = Config().AutoFarm and Config().TargetMode == Mode,
        Seperator = true,
        Callback = function(Value)
            if FarmSwitching then return end
            if Value then
                ApplyFarm(Mode)
            elseif Config().TargetMode == Mode then
                ApplyFarm(nil)
            end
        end
    })
end

-- ซ้าย = Selected + ปุ่มเปิดหน้าต่างเลือกมอน / ขวา = Nearest + ระยะค้นหา
local NearestSection = MainPage:Section({ Name = "Nearest", Icon = "crosshair", Side = 2 })
FarmToggle(NearestSection, "Auto Farm Nearest", "Attack the closest pack, one after another (bosses skipped)", "ACXFarmNearest", "Nearest")

NearestSection:Slider({
    Name = "Distance",
    Description = "Only look for packs inside this range",
    Flag = "ACXSearchRange",
    Min = 100, Max = 5000, Default = Config().SearchRange, Suffix = " studs",
    Seperator = false,
    Callback = function(Value)
        Config().SearchRange = Value
        SaveConfiguration()
    end
})

local SelectedSection = MainPage:Section({ Name = "Selected", Icon = "target", Side = 1 })
FarmToggle(SelectedSection, "Auto Farm Selected", "Attack only the enemies picked in Target Picker", "ACXFarmSelected", "Select")

SelectedSection:Button({
    Name = "Open Target Picker",
    Callback = function() Picker.SetOpen(not (Picker.Gui and Picker.Gui.Enabled)) end
})

if Config().PickerOpen then task.defer(Picker.SetOpen, true) end

---- ============ Farm Settings ============ ----

local FarmSettingsPage = Window:Page({ Name = "Farm Settings", Icon = "sliders-horizontal", Columns = 2 })

local CombatSettings = FarmSettingsPage:Section({ Name = "Combat", Icon = "swords", Side = 1 })

CombatSettings:Toggle({
    Name = "Auto Ability",
    Description = "Cast every champion ability as soon as it is ready",
    Flag = "ACXAutoAbility",
    Default = Config().AutoAbility,
    Seperator = false,
    Callback = function(Value)
        Config().AutoAbility = Value
        SaveConfiguration()
    end
})

local MovementSettings = FarmSettingsPage:Section({ Name = "Movement", Icon = "wind", Side = 1 })

MovementSettings:Toggle({
    Name = "Teleport To Mob",
    Description = "Fly (tween) to the pack - off = only packs already within reach (about 110 studs)",
    Flag = "ACXTeleportToTarget",
    Default = Config().TeleportToTarget,
    Seperator = true,
    Callback = function(Value)
        Config().TeleportToTarget = Value
        SaveConfiguration()
    end
})

MovementSettings:Slider({
    Name = "Approach Distance",
    Description = "How close to stand from the pack - champions attack from up to about 110 studs",
    Flag = "ACXStandDistance",
    Min = 5, Max = 100, Default = Config().StandDistance, Suffix = " studs",
    Callback = function(Value)
        Config().StandDistance = Value
        SaveConfiguration()
    end
})

MovementSettings:Slider({
    Name = "Tween Speed",
    Flag = "ACXTweenSpeed",
    Seperator = false,
    Min = 30, Max = 150, Default = Config().TweenSpeed, Suffix = " studs/s",
    Callback = function(Value)
        Config().TweenSpeed = Value
        SaveConfiguration()
    end
})

local LootSettings = FarmSettingsPage:Section({ Name = "Loot", Icon = "gift", Side = 2 })

LootSettings:Toggle({
    Name = "Collect Drops",
    Description = "Fly over loot after each pack dies",
    Flag = "ACXCollectDrops",
    Default = Config().CollectDrops,
    Seperator = true,
    Callback = function(Value)
        Config().CollectDrops = Value
        SaveConfiguration()
    end
})

LootSettings:Toggle({
    Name = "Auto Open Chest",
    Description = "Fly to chests you are allowed to open (boss / event chests) and open them - keyed chests only when you own the key",
    Flag = "ACXAutoOpenChest",
    Default = Config().AutoOpenChest,
    Callback = function(Value)
        Config().AutoOpenChest = Value
        SaveConfiguration()
        if Value then Chests.Start() end
    end
})
---- ============ Boss ============ ----

local BossPage = Window:Page({ Name = "Boss", Icon = "skull", Columns = 2 })

local CampSection = BossPage:Section({ Name = "World Boss", Icon = "crown", Side = 1 })

CampSection:Toggle({
    Name = "Auto World Boss",
    Description = "Attack camp bosses as soon as they are up - goes before normal packs (works without Auto Farm)",
    Flag = "ACXAutoWorldBoss",
    Default = Config().AutoWorldBoss,
    Seperator = true,
    Callback = function(Value)
        Config().AutoWorldBoss = Value
        SaveConfiguration()
        Farm.Current = nil
        if Value then Farm.Start() elseif not Config().AutoFarm then Farm.Stop() end
    end
})

CampSection:Toggle({
    Name = "Skip When Chest On Cooldown",
    Description = "Leave a boss alone while its reward chest is still on cooldown for you",
    Flag = "ACXSkipChestCooldown",
    Default = Config().SkipChestCooldown,
    Seperator = true,
    Callback = function(Value)
        Config().SkipChestCooldown = Value
        SaveConfiguration()
    end
})

local CampStatus = CampSection:Label("...")
task.spawn(function()
    while Alive() do
        pcall(function() CampStatus:SetText(table.concat(Boss.CampLines(), "\n")) end)
        task.wait(1)
    end
end)

local GateSection = BossPage:Section({ Name = "Boss Gate", Icon = "swords", Side = 2 })

local GateItems, GateWorldOf, GateLabelOf = { }, { }, { }
for _, Each in ipairs(Boss.GateList()) do
    table.insert(GateItems, Each.Label)
    GateWorldOf[Each.Label], GateLabelOf[Each.World] = Each.World, Each.Label
end

GateSection:Dropdown({
    Name = "Boss",
    Flag = "ACXBossGateWorld",
    Items = GateItems,
    KeepOrder = true,
    Default = GateLabelOf[Config().BossGateWorld or "alien"],
    Callback = function(Value)
        local World = GateWorldOf[Value]
        if World then
            Config().BossGateWorld = World
            SaveConfiguration()
        end
    end
})

GateSection:Toggle({
    Name = "Auto Boss Gate",
    Description = "Walk to the boss gate and challenge the boss, then fight it and come back (the gate must be repaired, you must be in that world, the hub must auto-execute after teleport)",
    Flag = "ACXAutoBossGate",
    Default = Config().AutoBossGate,
    Seperator = true,
    Callback = function(Value)
        Config().AutoBossGate = Value
        SaveConfiguration()
        if Value then Boss.Start() end
    end
})

GateSection:Dropdown({
    Name = "After Run",
    Flag = "ACXBossAfterRun",
    Items = { "Challenge Again", "Stay In World" },
    KeepOrder = true,
    Default = Config().BossAfterRun,
    Callback = function(Value)
        if Value == "Challenge Again" or Value == "Stay In World" then
            Config().BossAfterRun = Value
            SaveConfiguration()
        end
    end
})

GateSection:Toggle({
    Name = "Stop After A Loss",
    Description = "Out of time / wiped = go back to the world and turn Auto Boss Gate off",
    Flag = "ACXBossStopOnLoss",
    Default = Config().BossStopOnLoss,
    Seperator = true,
    Callback = function(Value)
        Config().BossStopOnLoss = Value
        SaveConfiguration()
    end
})

local GateStatus = GateSection:Label("...")
task.spawn(function()
    while Alive() do
        pcall(function()
            local World = Config().BossGateWorld or "alien"
            local Repaired, Gate = Boss.GateRepaired(World)
            local Text = World:gsub("^%l", string.upper) .. " gate: " .. (Repaired and "repaired" or ("not repaired" .. (Gate and Gate.price and (" (" .. tostring(Gate.price):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "") .. " gold)") or "")))
            local Run = Game.InRun()
            if Run then Text = Text .. "\nIn run: " .. Run .. (Boss.Outcome and ("  ·  " .. Boss.Outcome) or "") end
            GateStatus:SetText(Text)
        end)
        task.wait(1)
    end
end)

---- ============ Quest / Rewards / Champions / Raid Tabs ============ ----

local function ConfigToggle(Section, Name, Description, Key, After)
    return Section:Toggle({
        Name = Name,
        Description = Description,
        Flag = "ACX" .. Key,
        Default = Config()[Key],
        Seperator = true,
        Callback = function(Value)
            Config()[Key] = Value
            SaveConfiguration()
            if After then After(Value) end
        end
    })
end

local function Thousands(Value)
    local Text = tostring(math.floor(tonumber(Value) or 0))
    return (Text:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

local function StatusLoop(Label, Lines, Every)
    task.spawn(function()
        while Alive() do
            pcall(function() Label:SetText(Lines()) end)
            task.wait(Every or 1)
        end
    end)
end

---- Raid / Runs ----

local RaidPage = Window:Page({ Name = "Raid", Icon = "castle", Columns = 2 })

local RaidSection = RaidPage:Section({ Name = "Raid", Icon = "castle", Side = 1 })
RaidSection:Slider({
    Name = "Tier",
    Description = "Tier 1 opens first - clear a tier to open the next",
    Flag = "ACXRaidTier",
    Min = 1, Max = 30, Default = Config().RaidTier,
    Callback = function(Value)
        Config().RaidTier = Value
        SaveConfiguration()
    end
})
ConfigToggle(RaidSection, "Auto Raid", "Open a raid lobby on the tier and ready up, then fight every stage (raids unlock after the Bounty Hunter quest in Pirate Town)", "AutoRaid", function(Value)
    if Value and Game.InRun() then Farm.Start() end
end)
ConfigToggle(RaidSection, "Auto Pick Card", "Vote the first card between raid stages and ready up", "AutoRaidCard")

local RunSection = RaidPage:Section({ Name = "Runs", Icon = "flag", Side = 2 })
ConfigToggle(RunSection, "Skip Cutscenes", "Skip mission dialogue and scenes", "AutoSkipScenes")
RunSection:Dropdown({
    Name = "After Mission / Raid",
    Flag = "ACXRunAfter",
    Items = { "Return To World", "Replay" },
    KeepOrder = true,
    Default = Config().RunAfter,
    Callback = function(Value)
        if Value == "Return To World" or Value == "Replay" then
            Config().RunAfter = Value
            SaveConfiguration()
        end
    end
})
local RunStatus = RunSection:Label("...")
StatusLoop(RunStatus, function()
    local Run = Game.InRun()
    local Text = Run and ("In run: " .. Run .. (Boss.Outcome and ("  ·  " .. Boss.Outcome) or "")) or "In world: " .. tostring(CurrentWorld())
    local Current = Lobby.Current()
    if Current then Text = Text .. "\nLobby: " .. tostring(Current.gamemodeId) .. " (" .. tostring(Current.state) .. ")" end
    if Lobby.LastNotice then Text = Text .. "\n" .. tostring(Lobby.LastNotice) end
    return Text
end, 1)

Window:Category("Quests & Rewards")

---- Quest ----

local QuestPage = Window:Page({ Name = "Quest", Icon = "scroll-text", Columns = 2 })

local QuestSection = QuestPage:Section({ Name = "Auto Quest", Icon = "scroll-text", Side = 1 })

ConfigToggle(QuestSection, "Auto Quest", "Accept quests, kill the quest enemies first, start quest missions and claim the rewards (works without Auto Farm)", "AutoQuest", function(Value)
    Farm.Current = nil
    if Value then Farm.Start() elseif not (Config().AutoFarm or Config().AutoWorldBoss) then Farm.Stop() end
end)
ConfigToggle(QuestSection, "Start Quest Missions", "Open and ready the mission a quest asks for (teleports to the mission - the hub must auto-execute)", "QuestMissions")
ConfigToggle(QuestSection, "Talk To Quest NPCs", "Walk to and talk to the NPC a quest asks you to find", "QuestMeetNpc")
ConfigToggle(QuestSection, "Repair For Quests", "Pay gold to repair the object a quest asks for (Strange Wreck, ...)", "QuestRepair")

local AcceptSection = QuestPage:Section({ Name = "Accept / Claim", Icon = "check", Side = 1 })
ConfigToggle(AcceptSection, "Auto Accept Quests", "Take every quest an NPC in this world offers", "AutoAcceptQuest")
ConfigToggle(AcceptSection, "Auto Claim Quests", "Claim finished quests (story + daily)", "AutoClaimQuest")

local TravelSection = QuestPage:Section({ Name = "Travel", Icon = "map", Side = 1 })
local TravelWorlds = { "alien", "ninja", "pirate", "city", "ant" }
TravelSection:Dropdown({
    Name = "World",
    Flag = "ACXTravelWorld",
    Items = TravelWorlds,
    KeepOrder = true,
    Default = Config().TravelWorld,
    Callback = function(Value)
        if table.find(TravelWorlds, Value) then
            Config().TravelWorld = Value
            SaveConfiguration()
        end
    end
})
TravelSection:Button({
    Name = "Travel To World",
    Callback = function()
        local Ok, Message = Invoke("Overworld_Travel", Config().TravelWorld)
        if Ok ~= true then Library:Notify("Travel", tostring(Message or "Couldn't travel there yet"), 5) end
    end
})

local QuestStatusSection = QuestPage:Section({ Name = "Quest Log", Icon = "list", Side = 2 })
local QuestStatus = QuestStatusSection:Label("...")
StatusLoop(QuestStatus, function()
    local Lines = { }
    for Index, Line in ipairs(Quest.Lines or { }) do
        if Index > 10 then table.insert(Lines, "...") break end
        table.insert(Lines, Line)
    end
    if #Lines == 0 then Lines[1] = "No active quests" end
    local Current = Lobby.Current()
    if Current then table.insert(Lines, "Lobby: " .. tostring(Current.gamemodeId) .. " (" .. tostring(Current.state) .. ")") end
    if Lobby.LastNotice then table.insert(Lines, "Notice: " .. tostring(Lobby.LastNotice)) end
    return table.concat(Lines, "\n")
end, 2)

---- Rewards ----

local RewardsPage = Window:Page({ Name = "Rewards", Icon = "gift", Columns = 2 })

local ClaimSection = RewardsPage:Section({ Name = "Auto Claim", Icon = "gift", Side = 1 })
ConfigToggle(ClaimSection, "Daily Bonus", "Claim the daily bonus once every daily quest is done", "AutoDailyBonus")
ConfigToggle(ClaimSection, "Milestones", "Claim every ready milestone tier", "AutoMilestones")
ConfigToggle(ClaimSection, "Season Pass", "Claim every unlocked season pass reward", "AutoSeasonPass")
ConfigToggle(ClaimSection, "Free Store Items", "Claim free store products", "AutoFreeStore")
ConfigToggle(ClaimSection, "Countdown Pack", "Claim the countdown pack when its timer ends", "AutoCountdownPack")
ConfigToggle(ClaimSection, "Gifts", "Claim gifts from other players (the game removes you from the free-to-play leaderboards)", "AutoGifts")

local CodeSection = RewardsPage:Section({ Name = "Codes", Icon = "key", Side = 2 })
CodeSection:Textbox({
    Name = "Codes",
    Placeholder = "CODE1, CODE2 ...",
    Flag = "ACXCodes",
    Default = Config().Codes or "",
    Callback = function(Text)
        Config().Codes = Text
        SaveConfiguration()
    end
})
local CodeStatus
CodeSection:Button({
    Name = "Redeem Codes",
    Callback = function()
        local Results = Rewards.Redeem(Config().Codes)
        CodeStatus:SetText(#Results > 0 and table.concat(Results, "\n") or "Type codes first")
    end
})
CodeStatus = CodeSection:Label("Separate codes with a comma or a space")

---- Champions ----

Window:Category("Champions")

local ChampPage = Window:Page({ Name = "Champions", Icon = "users", Columns = 2 })

local SummonSection = ChampPage:Section({ Name = "Summon", Icon = "sparkles", Side = 1 })
local BannerItems, BannerIdOf, BannerLabelOf = { }, { }, { }
for _, Each in ipairs(Champs.BannerList()) do
    table.insert(BannerItems, Each.Label)
    BannerIdOf[Each.Label], BannerLabelOf[Each.Id] = Each.Id, Each.Label
end
SummonSection:Dropdown({
    Name = "Banner",
    Flag = "ACXSummonBanner",
    Items = BannerItems,
    KeepOrder = true,
    Default = BannerLabelOf[Config().SummonBanner or "alien"],
    Callback = function(Value)
        if BannerIdOf[Value] then
            Config().SummonBanner = BannerIdOf[Value]
            SaveConfiguration()
        end
    end
})
SummonSection:Slider({
    Name = "Summon Amount",
    Flag = "ACXSummonCount",
    Min = 1, Max = 10, Default = Config().SummonCount, Suffix = "x",
    Callback = function(Value)
        Config().SummonCount = Value
        SaveConfiguration()
    end
})
SummonSection:Slider({
    Name = "Keep Gems",
    Description = "Stop summoning when gems would drop below this",
    Flag = "ACXSummonKeepGems",
    Min = 0, Max = 50000, Default = Config().SummonKeepGems, Suffix = " gems",
    Callback = function(Value)
        Config().SummonKeepGems = Value
        SaveConfiguration()
    end
})
local StopRarityList = { "Rare", "Epic", "Legendary", "Mythic", "Secret", "Shiny" }
SummonSection:Dropdown({
    Name = "Stop When You Get",
    Description = "Turn Auto Summon off as soon as one of these comes out",
    Flag = "ACXSummonStopAt",
    Items = StopRarityList,
    KeepOrder = true,
    Multi = true,
    Default = (function()
        local List = { }
        for _, Rarity in ipairs(StopRarityList) do if (Config().SummonStopAt or { })[Rarity] then table.insert(List, Rarity) end end
        return List
    end)(),
    Callback = function(List)
        local Picked = { }
        for _, Rarity in ipairs(List) do if table.find(StopRarityList, Rarity) then Picked[Rarity] = true end end
        Config().SummonStopAt = Picked
        SaveConfiguration()
    end
})
ConfigToggle(SummonSection, "Auto Summon", "Keep summoning on the banner (stops when storage is full or gems hit the limit)", "AutoSummon")
local SummonStatus
SummonSection:Button({
    Name = "Summon Once",
    Callback = function()
        local Ok, Message = Champs.Pull()
        if not Ok then Library:Notify("Summon", tostring(Message), 4) end
    end
})
SummonStatus = SummonSection:Label("...")
StatusLoop(SummonStatus, function()
    local Def = Svc.Banners and Svc.Banners[Config().SummonBanner or "alien"]
    local Gems = tonumber((Peek("Items") or { }).gems) or 0
    local Text = "Gems: " .. Thousands(Gems) .. "  ·  Storage: " .. Champs.Count() .. "/" .. tostring(Peek("ChampionStorageCapacity") or "?")
    if type(Def) == "table" then Text = Text .. "\nCost: " .. Thousands((Def.pullCost or 100) * (tonumber(Config().SummonCount) or 1)) .. " " .. tostring(Def.pullCurrency or "gems") end
    if Champs.LastMessage then Text = Text .. "\n" .. Champs.LastMessage end
    return Text
end, 1)

local TeamSection = ChampPage:Section({ Name = "Team", Icon = "shield", Side = 2 })
ConfigToggle(TeamSection, "Auto Equip Best", "Equip the strongest team (same ranking as the game's Equip Best button)", "AutoEquipBest")
TeamSection:Button({
    Name = "Equip Best Now",
    Callback = function()
        if not Champs.EquipBest() then Library:Notify("Team", "Best team is already equipped", 3) end
    end
})

local DismantleSection = ChampPage:Section({ Name = "Dismantle", Icon = "package", Side = 2 })
local RarityList = { "Rare", "Epic", "Legendary", "Mythic" }
local function PickedRarities()
    local List = { }
    for _, Rarity in ipairs(RarityList) do
        if (Config().DismantleRarities or { })[Rarity] then table.insert(List, Rarity) end
    end
    return List
end
DismantleSection:Dropdown({
    Name = "Rarities",
    Flag = "ACXDismantleRarities",
    Items = RarityList,
    KeepOrder = true,
    Multi = true,
    Default = PickedRarities(),
    Callback = function(List)
        local Picked = { }
        for _, Rarity in ipairs(List) do
            if table.find(RarityList, Rarity) then Picked[Rarity] = true end
        end
        Config().DismantleRarities = Picked
        SaveConfiguration()
    end
})
ConfigToggle(DismantleSection, "Auto Dismantle", "Dismantle champions of the picked rarities - never equipped, locked, shiny or traited ones", "AutoDismantle")
local DismantleStatus = DismantleSection:Label("...")
StatusLoop(DismantleStatus, function()
    return "Would dismantle: " .. #Champs.DismantleList() .. " champion(s)"
end, 2)

---- Upgrade ----

local UpgradePage = Window:Page({ Name = "Upgrade", Icon = "star", Columns = 2 })

local FuseSection = UpgradePage:Section({ Name = "Fuse", Icon = "star", Side = 1 })
ConfigToggle(FuseSection, "Auto Fuse", "Star up champions with their duplicate copies (never eats shiny, locked or equipped copies)", "AutoFuse")
ConfigToggle(FuseSection, "Ignore Shiny", "Leave shiny champions out of fusing completely (they are never used up as copies anyway - this also stops them being the one that gets the star)", "FuseIgnoreShiny")
local EvolveSection = UpgradePage:Section({ Name = "Evolve", Icon = "sparkles", Side = 1 })
ConfigToggle(EvolveSection, "Auto Evolve", "Evolve champions as soon as you have the evolve items (uses the items/gold the game asks for)", "AutoEvolve")

local LockSection = UpgradePage:Section({ Name = "Lock", Icon = "shield", Side = 1 })
local LockRarityList = { "Rare", "Epic", "Legendary", "Mythic", "Secret" }
LockSection:Dropdown({
    Name = "Lock Rarities",
    Flag = "ACXLockRarities",
    Items = LockRarityList,
    KeepOrder = true,
    Multi = true,
    Default = (function()
        local List = { }
        for _, Rarity in ipairs(LockRarityList) do if (Config().LockRarities or { })[Rarity] then table.insert(List, Rarity) end end
        return List
    end)(),
    Callback = function(List)
        local Picked = { }
        for _, Rarity in ipairs(List) do if table.find(LockRarityList, Rarity) then Picked[Rarity] = true end end
        Config().LockRarities = Picked
        SaveConfiguration()
    end
})
ConfigToggle(LockSection, "Lock Shiny", "Also lock every shiny champion", "LockShiny")
ConfigToggle(LockSection, "Auto Lock", "Lock champions of the picked rarities so they can't be dismantled or fused away", "AutoLock")
local LockStatus = LockSection:Label("...")
StatusLoop(LockStatus, function()
    local _, Count = Upgrade.LockPlan()
    return "Would lock: " .. Count .. " champion(s)"
end, 2)

local BoostSection = UpgradePage:Section({ Name = "Boosters", Icon = "zap", Side = 1 })
local BoosterItems = { "xp_booster", "damage_booster", "gold_booster" }
BoostSection:Dropdown({
    Name = "Boosters",
    Flag = "ACXBoosterList",
    Items = BoosterItems,
    KeepOrder = true,
    Multi = true,
    Default = (function()
        local List = { }
        for _, Item in ipairs(BoosterItems) do if (Config().BoosterList or { })[Item] then table.insert(List, Item) end end
        return List
    end)(),
    Callback = function(List)
        local Picked = { }
        for _, Item in ipairs(List) do if table.find(BoosterItems, Item) then Picked[Item] = true end end
        Config().BoosterList = Picked
        SaveConfiguration()
    end
})
ConfigToggle(BoostSection, "Auto Use Boosters", "Use the picked boosters whenever they run out (needs the booster items)", "AutoBoosters")

local TraitSection = UpgradePage:Section({ Name = "Trait Reroll", Icon = "wand", Side = 2 })
local TraitChampItems, TraitUidOf = { }, { }
local function RefreshTraitChampions()
    table.clear(TraitChampItems)
    table.clear(TraitUidOf)
    for Uid, Champion in pairs(Peek("Champions") or { }) do
        local Label = Upgrade.ChampionLabel(Uid, Champion)
        table.insert(TraitChampItems, Label)
        TraitUidOf[Label] = Uid
    end
    table.sort(TraitChampItems)
end
RefreshTraitChampions()
local TraitLabelOf = { }
for Label, Uid in pairs(TraitUidOf) do TraitLabelOf[Uid] = Label end
local TraitChampDropdown = TraitSection:Dropdown({
    Name = "Champion",
    Flag = "ACXRerollChampion",
    Items = TraitChampItems,
    KeepOrder = true,
    Default = TraitLabelOf[Config().RerollChampion or ""],
    Callback = function(Value)
        if TraitUidOf[Value] then
            Config().RerollChampion = TraitUidOf[Value]
            SaveConfiguration()
        end
    end
})
TraitSection:Button({
    Name = "Refresh Champions",
    Callback = function()
        RefreshTraitChampions()
        local Current
        for Label, Uid in pairs(TraitUidOf) do if Uid == Config().RerollChampion then Current = Label end end
        pcall(function() TraitChampDropdown:Refresh(TraitChampItems, Current) end)
    end
})
TraitSection:Dropdown({
    Name = "Slot",
    Flag = "ACXRerollSlot",
    Items = { "1", "2" },
    KeepOrder = true,
    Default = tostring(Config().RerollSlot or "1"),
    Callback = function(Value)
        if Value == "1" or Value == "2" then
            Config().RerollSlot = Value
            SaveConfiguration()
        end
    end
})
local TraitList = { }
pcall(function()
    local Defs = require(ReplicatedStorage.Shared.TraitDefs)
    local Order = { Secret = 1, Mythic = 2, Legendary = 3, Epic = 4, Rare = 5 }
    local Ids = Defs.ids()
    table.sort(Ids, function(A, B)
        local RA, RB = Order[Defs.get(A).rarity] or 9, Order[Defs.get(B).rarity] or 9
        if RA ~= RB then return RA < RB end
        return A < B
    end)
    for _, Id in ipairs(Ids) do table.insert(TraitList, Id) end
end)
TraitSection:Dropdown({
    Name = "Wanted Traits",
    Flag = "ACXRerollWanted",
    Items = TraitList,
    KeepOrder = true,
    Multi = true,
    Default = (function()
        local List = { }
        for _, Id in ipairs(TraitList) do if (Config().RerollWanted or { })[Id] then table.insert(List, Id) end end
        return List
    end)(),
    Callback = function(List)
        local Picked = { }
        for _, Id in ipairs(List) do if table.find(TraitList, Id) then Picked[Id] = true end end
        Config().RerollWanted = Picked
        SaveConfiguration()
    end
})
ConfigToggle(TraitSection, "Auto Reroll", "Reroll the slot with trait tokens until one of the wanted traits lands, then stop", "AutoReroll")
local TraitStatus = TraitSection:Label("...")
StatusLoop(TraitStatus, function()
    local Uid = Config().RerollChampion
    local Current = Uid and Upgrade.TraitOf(Uid, tostring(Config().RerollSlot or "1"))
    return "Current trait: " .. tostring(Current or "none") .. "\nTrait tokens: " .. tostring((Peek("Items") or { }).trait_tokens or 0) .. (Upgrade.RerollMessage and ("\n" .. Upgrade.RerollMessage) or "")
end, 1)

---- Shop ----

local ShopPage = Window:Page({ Name = "Shop", Icon = "store", Columns = 2 })

local MerchantSection = ShopPage:Section({ Name = "Merchant", Icon = "coins", Side = 1 })
local OfferItems, OfferKeyOf, OfferLabelOf = { }, { }, { }
for _, Each in ipairs((Shop.Offers())) do
    table.insert(OfferItems, Each.Label)
    OfferKeyOf[Each.Label], OfferLabelOf[Each.Key] = Each.Key, Each.Label
end
MerchantSection:Dropdown({
    Name = "Items",
    Flag = "ACXMerchantBuy",
    Items = OfferItems,
    KeepOrder = true,
    Multi = true,
    Default = (function()
        local List = { }
        for Key in pairs(Config().MerchantBuy or { }) do if OfferLabelOf[Key] then table.insert(List, OfferLabelOf[Key]) end end
        return List
    end)(),
    Callback = function(List)
        local Picked = { }
        for _, Label in ipairs(List) do if OfferKeyOf[Label] then Picked[OfferKeyOf[Label]] = true end end
        Config().MerchantBuy = Picked
        SaveConfiguration()
    end
})
MerchantSection:Slider({
    Name = "Keep Gold",
    Description = "Never spend gold below this",
    Flag = "ACXMerchantKeepGold",
    Min = 0, Max = 100000, Default = Config().MerchantKeepGold, Suffix = " gold",
    Callback = function(Value)
        Config().MerchantKeepGold = Value
        SaveConfiguration()
    end
})
ConfigToggle(MerchantSection, "Auto Buy", "Buy as many of the picked items as you can afford (weekly limits respected, merchant must be open)", "AutoMerchant")
MerchantSection:Button({
    Name = "Buy Now",
    Callback = function()
        local Count = Shop.Buy()
        Library:Notify("Merchant", Count > 0 and ("Bought " .. Count .. " item(s)") or tostring(Shop.LastReason or "Nothing to buy"), 4)
    end
})

local CraftSection = ShopPage:Section({ Name = "Craft", Icon = "hammer", Side = 2 })
local Recipes = Shop.Recipes()
if #Recipes == 0 then
    CraftSection:Label("The game has no craft recipes yet - this fills in when they are added")
else
    for _, Recipe in ipairs(Recipes) do
        CraftSection:Button({
            Name = "Craft " .. tostring(Recipe.Name or Recipe.Id),
            Callback = function()
                local Ok, Reason = Invoke("CraftRecipe", Recipe.Id, 1)
                if Ok ~= true then Library:Notify("Craft", tostring(Reason or "Couldn't craft"), 4) end
            end
        })
    end
end

---- ============ Configuration Tab ============ ----

task.wait()

Window:Category("Settings")

---- Misc ----

local MiscPage = Window:Page({ Name = "Misc", Icon = "layers", Columns = 2 })

local PartySection = MiscPage:Section({ Name = "Party", Icon = "users", Side = 1 })
ConfigToggle(PartySection, "Auto Accept Invites", "Join party invites automatically", "AutoAcceptInvite")
ConfigToggle(PartySection, "Friends Only", "Only accept invites from Roblox friends", "InviteFriendsOnly")
PartySection:Textbox({
    Name = "Invite Player",
    Placeholder = "Player name",
    Flag = "ACXInviteName",
    Default = Config().InviteName or "",
    Callback = function(Text)
        Config().InviteName = Text
        SaveConfiguration()
    end
})
PartySection:Button({
    Name = "Send Invite",
    Callback = function()
        local Ok, Message = Party.Invite(Config().InviteName)
        Library:Notify("Party", Ok and "Invite sent" or tostring(Message), 4)
    end
})

local TipSection = MiscPage:Section({ Name = "Tips", Icon = "info", Side = 1 })
ConfigToggle(TipSection, "Skip Tips", "Mark every game tip as seen so the tip popups stop showing", "AutoSkipTips", function(Value)
    if Value then Tips.Skip() end
end)

local WebhookSection = MiscPage:Section({ Name = "Webhook", Icon = "webhook", Side = 2 })
WebhookSection:Textbox({
    Name = "Discord Webhook URL",
    Placeholder = "https://discord.com/api/webhooks/...",
    Flag = "ACXWebhookURL",
    Default = Config().WebhookURL or "",
    Callback = function(Text)
        Config().WebhookURL = Text
        SaveConfiguration()
    end
})
WebhookSection:Textbox({
    Name = "Ping User ID",
    Placeholder = "Discord user ID (optional)",
    Flag = "ACXWebhookPing",
    Default = Config().WebhookPing or "",
    Callback = function(Text)
        Config().WebhookPing = Text
        SaveConfiguration()
    end
})
ConfigToggle(WebhookSection, "Send Run Results", "Post every boss / mission / raid result", "WebhookRuns")
ConfigToggle(WebhookSection, "Send New Champions", "Post new champions of the picked rarity or better (and every shiny)", "WebhookSummon")
WebhookSection:Dropdown({
    Name = "Minimum Rarity",
    Flag = "ACXWebhookMinRarity",
    Items = { "Rare", "Epic", "Legendary", "Mythic", "Secret" },
    KeepOrder = true,
    Default = Config().WebhookMinRarity,
    Callback = function(Value)
        Config().WebhookMinRarity = Value
        SaveConfiguration()
    end
})
WebhookSection:Button({
    Name = "Send Test",
    Callback = function()
        local Ok, Code = Webhook.Post({ title = "Test · Valkyrie Hub", description = Webhook.Balance() })
        Library:Notify("Webhook", Ok and "Sent" or ("Failed: " .. tostring(Code)), 4)
    end
})


local ConfigPage = Window:Page({ Name = "Configuration", Icon = "settings", Columns = 2 })

local InterfaceSection = ConfigPage:Section({
    Name = "Interface",
    Description = "Window and executor options",
    Icon = "93142176757189",
    Side = 1
})

-- ธีมของ Milenium (Milenium, Midnight, Sakura ...) เปลี่ยนแล้วเห็นผลทันที
InterfaceSection:Dropdown({
    Name = "Theme",
    Flag = "ACXTheme",
    Items = Library:Themes(),
    Default = getgenv().ConfigurationTable.Theme,
    Multi = false,
    Callback = function(Value)
        if type(Value) ~= "string" or Value == "" then return end

        getgenv().ConfigurationTable.Theme = Value
        Library:SetTheme(Value)
        SaveConfiguration()
    end
})

do
local AntiAfk = { Focused = true }

TrackConnection(game:GetService("UserInputService").WindowFocused:Connect(function()
    AntiAfk.Focused = true
end))

TrackConnection(game:GetService("UserInputService").WindowFocusReleased:Connect(function()
    AntiAfk.Focused = false
end))

local VirtualUser = game:GetService("VirtualUser")

-- กันเตะ AFK: คลิก VirtualUser (Roblox Idled) + กดปุ่ม F15 (ไม่มีอะไรผูก) ผ่าน VirtualInputManager = input คีย์บอร์ดจริง
-- (ยกมาจาก BSE ที่เกมนับ AFK จาก UserInputService.InputBegan)
local VirtualInputManager = game:GetService("VirtualInputManager")

local function AntiAfkStep()
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
    pcall(function()
        VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.F15, false, game)
        task.wait(0.05)
        VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.F15, false, game)
    end)
end

local function AntiAfkWait()
    local Delay = 60 + (math.random() - 0.5) * 48

    if math.random() < 0.1 then
        Delay = Delay + 15 + math.random() * 30
    end

    if not AntiAfk.Focused then
        Delay = Delay * 0.7
    end

    return math.max(8, Delay)
end

InterfaceSection:Toggle({
    Name = "Anti-AFK",
    Flag = "ACXAntiAFK",
    Default = getgenv().ConfigurationTable.AntiAFK,
    Callback = function(Value)
        getgenv().ConfigurationTable.AntiAFK = Value
        SaveConfiguration()

        if Value then
            if AntiAfk.Connection then return end

            AntiAfk.Connection = TrackConnection(LocalPlayer.Idled:Connect(function()
                task.spawn(function()
                    pcall(AntiAfkStep)

                    if not AntiAfk.Focused then
                        task.wait(2 + math.random() * 2)
                        pcall(AntiAfkStep)
                    end
                end)
            end))

            AntiAfk.Thread = task.spawn(function()
                while getgenv().ValkyrieSession == SessionToken and getgenv().ConfigurationTable.AntiAFK do
                    task.wait(AntiAfkWait())

                    if not (getgenv().ValkyrieSession == SessionToken and getgenv().ConfigurationTable.AntiAFK) then break end

                    pcall(AntiAfkStep)
                end

                AntiAfk.Thread = nil
            end)
        elseif AntiAfk.Connection then
            AntiAfk.Connection:Disconnect()
            AntiAfk.Connection = nil
            AntiAfk.Thread = nil
        end
    end
})

end

local AutoRejoinConnection = nil

InterfaceSection:Toggle({
    Name = "Auto Rejoin",
    Flag = "ACXAutoRejoin",
    Default = getgenv().ConfigurationTable.AutoRejoin,
    Callback = function(Value)
        getgenv().ConfigurationTable.AutoRejoin = Value
        SaveConfiguration()

        if Value then
            if AutoRejoinConnection then return end

            AutoRejoinConnection = TrackConnection(game:GetService("CoreGui").RobloxPromptGui.promptOverlay.ChildAdded:Connect(function(child)
                if child.Name == "ErrorPrompt" then
                    game:GetService("TeleportService"):Teleport(game.PlaceId, LocalPlayer)
                end
            end))
        elseif AutoRejoinConnection then
            AutoRejoinConnection:Disconnect()
            AutoRejoinConnection = nil
        end
    end
})

InterfaceSection:Toggle({
    Name = "Auto Executor",
    Flag = "ACXAutoExecutor",
    Default = getgenv().ConfigurationTable.AutoExecutor,
    Callback = function(Value)
        getgenv().ConfigurationTable.AutoExecutor = Value
        SaveConfiguration()
    end
})

local function KeyFromName(Name)
    local Ok, Key = pcall(function()
        return Enum.KeyCode[Name]
    end)

    return (Ok and Key) or Enum.KeyCode.End
end

InterfaceSection:Keybind({
    Name = "Minimize Bind",
    Flag = "ACXMinimizeBind",
    Default = KeyFromName(getgenv().ConfigurationTable.MinimizeBind),
    Mode = "Toggle",
    ShowModes = false,
    Callback = function(Key)
        if typeof(Key) ~= "EnumItem" then return end

        local KeyName = Key.Name
        if getgenv().ConfigurationTable.MinimizeBind ~= KeyName then
            getgenv().ConfigurationTable.MinimizeBind = KeyName
            SaveConfiguration()
        end
    end
})

---- ============ FPS ============ ----

local FPSSection = ConfigPage:Section({
    Name = "FPS",
    Description = "Framerate and screen",
    Icon = "110273524101447",
    Side = 2
})

FPSSection:Slider({
    Name = "FPS Value",
    Flag = "ACXFPSValue",
    Min = 1,
    Max = 240,
    Default = getgenv().ConfigurationTable.FPSValue,
    Callback = function(Value)
        getgenv().ConfigurationTable.FPSValue = Value
        SaveConfiguration()
    end
})

FPSSection:Toggle({
    Name = "FPS Lock",
    Flag = "ACXFPSLock",
    Default = getgenv().ConfigurationTable.LockFPS,
    Callback = function(Value)
        getgenv().ConfigurationTable.LockFPS = Value
        SaveConfiguration()

        if Value then
            task.spawn(function()
                pcall(function()
                    while getgenv().ConfigurationTable.LockFPS do
                        task.wait()
                        setfpscap(tonumber(getgenv().ConfigurationTable.FPSValue))
                    end
                    setfpscap(240)
                end)
            end)
        end
    end
})

---- ============ Blackout (แบบ AA) ============ ----
--
-- ปิดการวาดภาพ 3D ตอน AFK ฟาร์ม + จอเต็มโลโก้ / นาฬิกาเวลาที่ hub ทำงาน / FPS Ping แรม ทอง เพชร จำนวนฆ่า / โลก + เป้าที่กำลังตี
-- ทอง / เพชร = ClientDataService.Fusion.Items (gold / gems) ของเกม
local Blackout = { Started = os.clock() }
local DC = {
    Deep = Color3.fromRGB(65, 95, 170),
    Brand = Color3.fromRGB(35, 175, 220),
    Soft = Color3.fromRGB(110, 200, 210),
    Font = Font.new("rbxassetid://12187365364", Enum.FontWeight.SemiBold),
    Bold = Font.new("rbxassetid://12187365364", Enum.FontWeight.Bold),
}
DC.Gradient = ColorSequence.new({
    ColorSequenceKeypoint.new(0, DC.Deep), ColorSequenceKeypoint.new(0.55, DC.Brand), ColorSequenceKeypoint.new(1, DC.Soft),
})

local function Comma(Value)
    if not Value then return "-" end
    local Text, Count = tostring(math.floor(Value)), 0
    repeat
        Text, Count = Text:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
    until Count == 0
    return Text
end

function Blackout.Readings(Frames)
    local Ping, Gold, Gems, World = "-", nil, nil, "-"
    pcall(function() Ping = math.floor(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()) .. " ms" end)
    pcall(function()
        Blackout.Data = Blackout.Data or require(ReplicatedStorage.Client.services.ClientDataService)
        Blackout.Fusion = Blackout.Fusion or require(ReplicatedStorage.Packages.Fusion)
        local Items = Blackout.Fusion.peek(Blackout.Data.Fusion.Items)
        Gold, Gems = Items.gold, Items.gems
    end)
    pcall(function()
        Blackout.Overworld = Blackout.Overworld or require(ReplicatedStorage.Config.OverworldMode)
        local Id = LocalPlayer:GetAttribute(Blackout.Overworld.CurrentWorldAttribute)
        if Id then World = tostring(Id):gsub("^%l", string.upper) end
    end)
    return {
        FPS = tostring(Frames), Ping = Ping,
        Memory = Comma(game:GetService("Stats"):GetTotalMemoryUsageMb()) .. " MB",
        Gold = Comma(Gold), Gems = Comma(Gems), Kills = Comma(Farm.Kills),
        World = World,
    }
end

function Blackout.Set(On)
    pcall(function() RunService:Set3dRenderingEnabled(not On) end)
    if Blackout.Gui then Blackout.Gui:Destroy() Blackout.Gui = nil end
    if Blackout.FrameConn then Blackout.FrameConn:Disconnect() Blackout.FrameConn = nil end
    if not On then return end
    local White = Config().BlackoutColor == "White"
    local Back = White and Color3.fromRGB(246, 247, 249) or Color3.new(0, 0, 0)
    local Ink = White and Color3.fromRGB(20, 22, 28) or Color3.fromRGB(244, 244, 245)
    local Gui = New("ScreenGui", { Name = "\0", IgnoreGuiInset = true, DisplayOrder = -10, ResetOnSpawn = false })
    local Fill = New("Frame", { Parent = Gui, BorderSizePixel = 0, BackgroundColor3 = Back, Size = UDim2.new(1, 0, 1, 0) })
    for _, Each in ipairs({ { 35, DC.Deep }, { -145, DC.Brand } }) do
        local Wash = New("Frame", { Parent = Fill, BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, 0, 1, 0) })
        New("UIGradient", { Parent = Wash, Rotation = Each[1], Color = ColorSequence.new(Each[2], Back),
            Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, White and 0.85 or 0.75), NumberSequenceKeypoint.new(0.5, 1), NumberSequenceKeypoint.new(1, 1) }) })
    end
    New("ImageLabel", {
        Parent = Fill, BackgroundTransparency = 1, Image = "rbxassetid://" .. IconValkyrie, ScaleType = Enum.ScaleType.Fit,
        ImageTransparency = White and 0.9 or 0.93, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.9, 0, 0.9, 0),
    })

    local Column = New("Frame", { Parent = Fill, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, 600, 0, 520) },
        { New("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }) })
    local Scale = New("UIScale", { Parent = Column })
    local function Fit()
        local View = workspace.CurrentCamera.ViewportSize
        Scale.Scale = math.min(1, View.X * 0.92 / 600, View.Y * 0.9 / 520)
    end
    Fit()
    TrackConnection(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(Fit))

    New("ImageLabel", { Parent = Column, LayoutOrder = 1, BackgroundTransparency = 1, Image = "rbxassetid://" .. IconValkyrie, ScaleType = Enum.ScaleType.Fit, Size = UDim2.new(0, 150, 0, 150) })
    local Title = New("TextLabel", { Parent = Column, LayoutOrder = 2, BackgroundTransparency = 1, FontFace = DC.Bold, TextSize = 18, Text = "VALKYRIE HUB", TextColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, 0, 0, 22) })
    New("UIGradient", { Parent = Title, Color = DC.Gradient })
    local Clock = New("TextLabel", { Parent = Column, LayoutOrder = 3, BackgroundTransparency = 1, FontFace = DC.Bold, TextSize = 64, TextColor3 = Ink, Size = UDim2.new(1, 0, 0, 70) })
    local Date = New("TextLabel", { Parent = Column, LayoutOrder = 4, BackgroundTransparency = 1, FontFace = DC.Font, TextSize = 15, TextColor3 = Ink, TextTransparency = 0.4, Size = UDim2.new(1, 0, 0, 18) })
    New("Frame", { Parent = Column, LayoutOrder = 6, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 8) })

    local function Rule(Order)
        local Line = New("Frame", { Parent = Column, LayoutOrder = Order, BorderSizePixel = 0, BackgroundColor3 = Ink, BackgroundTransparency = White and 0.86 or 0.88, Size = UDim2.new(1, 0, 0, 1) })
        New("UIGradient", { Parent = Line, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.18, 0), NumberSequenceKeypoint.new(0.82, 0), NumberSequenceKeypoint.new(1, 1) }) })
    end
    Rule(7)
    local Strip = New("Frame", { Parent = Column, LayoutOrder = 8, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 66) },
        { New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }) })
    local Values = { }
    for Order, Name in ipairs({ "FPS", "Ping", "Memory", "Gold", "Gems", "Kills" }) do
        if Order > 1 then
            New("Frame", { Parent = Strip, LayoutOrder = Order * 2 - 1, BorderSizePixel = 0, BackgroundColor3 = Ink, BackgroundTransparency = White and 0.88 or 0.9, Size = UDim2.new(0, 1, 0, 30) })
        end
        local Cell = New("Frame", { Parent = Strip, LayoutOrder = Order * 2, BackgroundTransparency = 1, Size = UDim2.new(0, 96, 1, 0) })
        New("TextLabel", { Parent = Cell, BackgroundTransparency = 1, FontFace = DC.Font, TextSize = 11, TextColor3 = Ink, TextTransparency = 0.55, Text = string.upper(Library.Tr(Name)), Position = UDim2.new(0, 6, 0, 12), Size = UDim2.new(1, -12, 0, 14) })
        local Value = New("TextLabel", { Parent = Cell, BackgroundTransparency = 1, FontFace = DC.Bold, TextScaled = true, TextColor3 = Ink, Text = "-", Position = UDim2.new(0, 6, 0, 30), Size = UDim2.new(1, -12, 0, 22) })
        New("UITextSizeConstraint", { Parent = Value, MaxTextSize = 20 })
        Values[Name] = Value
    end
    Rule(9)
    local Where = New("Frame", { Parent = Column, LayoutOrder = 10, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30) },
        { New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
    local Dot = New("Frame", { Parent = Where, LayoutOrder = 1, BorderSizePixel = 0, BackgroundColor3 = DC.Brand, Size = UDim2.new(0, 6, 0, 6) }, { Corner(3) })
    local Place = New("TextLabel", { Parent = Where, LayoutOrder = 2, BackgroundTransparency = 1, FontFace = DC.Font, TextSize = 13, TextColor3 = Ink, TextTransparency = 0.25, Text = "-", AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 0, 16) })
    New("TextLabel", { Parent = Column, LayoutOrder = 11, BackgroundTransparency = 1, FontFace = DC.Font, TextSize = 12, TextColor3 = Ink, TextTransparency = 0.6, Text = "Anime Champions X  ·  " .. Library.Tr("The menu still works while the screen is off"), Size = UDim2.new(1, 0, 0, 16) })

    if not pcall(function() Gui.Parent = gethui and gethui() or game:GetService("CoreGui") end) or not Gui.Parent then
        Gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
    end
    table.insert(getgenv().ValkyrieGuis, Gui)
    Blackout.Gui = Gui

    local Frames = 0
    Blackout.FrameConn = TrackConnection(RunService.Heartbeat:Connect(function() Frames += 1 end))
    task.spawn(function()
        while Blackout.Gui == Gui and Gui.Parent do
            local Seconds = math.floor(os.clock() - Blackout.Started)
            Clock.Text = string.format("%02d:%02d:%02d", Seconds // 3600, Seconds % 3600 // 60, Seconds % 60)
            Date.Text = os.date("%A, %d %B %Y")
            local Shown = Frames
            Frames = 0
            local Ok, Readings = pcall(Blackout.Readings, Shown)
            if Ok and Readings then
                for Name, Label in pairs(Values) do Label.Text = Readings[Name] or "-" end
                local Current = Config().AutoFarm and Farm.Current
                Place.Text = Readings.World .. (Current and ("   ·   " .. (Current.Lead or "?") .. " Lv " .. (Current.Level or 0)) or "")
                Dot.BackgroundColor3 = Current and Color3.fromRGB(80, 210, 120) or DC.Brand
            end
            task.wait(1)
        end
    end)
end

FPSSection:Toggle({
    Name = "Blackout",
    Flag = "ACXBlackScreen",
    Description = "Stops drawing the game for AFK farming. Shows a clock and how long the hub has been running",
    Default = getgenv().ConfigurationTable.BlackScreen,
    Callback = function(Value)
        getgenv().ConfigurationTable.BlackScreen = Value
        SaveConfiguration()
        Blackout.Set(Value)
    end
})

FPSSection:Dropdown({
    Name = "Blackout Color",
    Flag = "ACXBlackoutColor",
    Items = { "Black", "White" },
    KeepOrder = true,
    Seperator = false,
    Default = getgenv().ConfigurationTable.BlackoutColor,
    Callback = function(Value)
        if Value ~= "Black" and Value ~= "White" then return end
        getgenv().ConfigurationTable.BlackoutColor = Value
        SaveConfiguration()
        if getgenv().ConfigurationTable.BlackScreen then Blackout.Set(true) end
    end
})

---- ============ Language ============ ----

local LanguageSection = ConfigPage:Section({
    Name = "Language",
    Icon = "90816903776498",
    Side = 2
})

LanguageSection:Dropdown({
    Name = "Select Language",
    Flag = "ACXLanguage",
    Items = { "English (US)", "Thai" },
    Default = getgenv().ConfigurationTable.Language,
    Multi = false,
    Seperator = false,
    Callback = function(Value)
        getgenv().ConfigurationTable.Language = Value
        SaveConfiguration()
    end
})

task.wait()

LanguageSection:Button({
    Name = "Change Language",
    Callback = function()
        ApplyLanguage(getgenv().ConfigurationTable.Language)
    end
})


-- ค้างอยู่แท็บแรก (Farm)
pcall(function() Library.Window:selectTab(1) end)

---- ============ จัดเรียงปุ่มในทุกกล่อง + เส้นกั้นตามชนิด ============ ----
pcall(Library.ArrangeSections)

---- ============ เริ่มระบบที่เซฟว่าเปิดไว้ ============ ----
task.spawn(function()
    task.wait(1)
    for _, Flag in ipairs(Library.StartOn) do
        if getgenv().ValkyrieSession ~= SessionToken then break end
        if Library.Flags[Flag] == true then
            local Set = Library.SetFlags[Flag]
            if Set then pcall(Set, true) end
            task.wait()
        end
    end
end)

---- ============ Cleanup ============ ----

getgenv().ValkyrieCleanup = function()
    getgenv().ValkyrieSession = nil
    pcall(function() if Picker.Gui then Picker.Gui:Destroy() end end)
    pcall(Farm.FooterHide)
    pcall(Blackout.Set, false)
    getgenv().ValkyrieACX = nil

    for _, Connection in ipairs(SessionConnections) do
        pcall(function() Connection:Disconnect() end)
    end
    table.clear(SessionConnections)

    pcall(function()
        Library:Unload()
    end)

    getgenv().ValkyrieCleanup = nil
end
