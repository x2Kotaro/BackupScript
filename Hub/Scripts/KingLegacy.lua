-- rebuild 2026-12-03: plain embed (VM harden off pending fix)
pcall(function()
    game.Players.LocalPlayer.DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Invisicam
end)

-- ไม่ล้าง getgenv().ConfigurationTable ตรงนี้แล้ว (ผู้ใช้ 2026-11-21: hop แล้ว config หาย): เดิมตั้งเป็น {} ก่อนสั่ง
-- ValkyrieCleanup ของตัวเก่า -> ระบบที่ save ตอนปิด (Stop / callback ตอน unload) เขียน {} ทับไฟล์ -> ตัวใหม่โหลดได้แค่ค่าเริ่มต้น
-- (executor ที่ getgenv ติดข้ามเซิร์ฟ เจอทุกครั้งที่ hop) / ตัวใหม่โหลดทับเองใน LoadConfiguration

local FolderConfiguration = "Valkyrie Hub"
local FolderSettings = "Valkyrie Hub/KingLegacy"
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
-- UI = Milenium (UI-Library/Milenium/main.luau) - ตัวเดียวกับ Anime Zero / BSE / Violence District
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
-- Retire legacy screen-mouse aim hook callback from earlier builds; raycast aim below owns skill targeting now.
getgenv().ValkyrieKLMouseAim = nil
pcall(function() game:GetService("UserInputService").MouseIconEnabled = true end)

local function TrackConnection(Connection)
    if Connection then
        table.insert(SessionConnections, Connection)
    end
    return Connection
end

local function Alive()
    return getgenv().ValkyrieSession == SessionToken
end

local filenameConfiguration = FolderConfiguration .. "/" .. "Setting_KL_" .. LocalPlayer.Name .. ".json"

task.spawn(function()
    if isfolder and makefolder then
        if not isfolder(FolderConfiguration) then makefolder(FolderConfiguration) end
        if not isfolder(FolderSettings) then makefolder(FolderSettings) end
    end
end)

---- ============ Configuration ============ ----

local DefaultConfiguration = {
    ["WebsiteReport"] = true,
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
    ["AutoFarmLevel"] = false,
    ["GatherMobs"] = true,
    ["SwitchTarget"] = true,
    ["SwitchDelay"] = 0.2,
    ["FarmWeapon"] = "Auto",
    ["AutoSkill"] = false,
    ["AutoTransform"] = false,
    ["SilentAim"] = true,
    ["SkillKeys"] = { "Z", "X", "C", "V" },
    ["SkillHold"] = 0.1, -- the old one-for-all value: still the hold of a key that has none of its own
    ["SkillHolds"] = { }, -- [key] = seconds held
    ["AttackPosition"] = "Above",
    ["PositionHeight"] = 8,
    ["OrbitRadius"] = 6,
    ["OrbitSpeed"] = 5,
    ["AttackDelay"] = 0.15,
    ["AutoFarmMob"] = false,
    ["FarmMobs"] = { },
    ["AutoBuso"] = false,
    ["AutoDodge"] = true,
    ["SwiftSkill"] = false,
    ["FastSwap"] = false,
    ["FastSwapDelay"] = 0.2,
    ["AutoSea2"] = false,
    ["AutoSea3"] = false,
    ["AutoDungeon"] = false,
    ["DungeonSafeMode"] = true,
    ["DungeonSea"] = "Second Sea",
    ["DungeonDifficulty"] = "Easy",
    ["DungeonRaceV3"] = true,
    ["DungeonAccessory"] = "Auto (Most Defense)",
    ["DungeonStopOnDeath"] = true,
    ["DungeonSmartDodge"] = true,
    ["DungeonLeaveForBoss"] = false,
    ["DungeonHopBusy"] = false,
    ["StopAtLevel"] = false,
    ["StopLevel"] = 5450,
    ["AutoKen"] = false,
    ["AutoStats"] = false,
    ["StatsOrder"] = { },
    ["PlayerAim"] = false,
    ["AimUseFov"] = true,
    ["AimShowFov"] = true,
    ["AimFace"] = false,
    ["AimMode"] = "Mouse",
    ["AimFov"] = 160,
    ["AimRange"] = 300,
    ["AimLead"] = 0.1,
    ["AutoBounty"] = false,
    ["BountyHop"] = true,
    ["BountySkipFriends"] = true,
    ["KeepPvp"] = false,
    ["BountyOrder"] = "Highest Bounty",
    ["BountyIgnore"] = "",
    ["BountyMin"] = 0,
    ["BountyMinLevel"] = 0,
    ["BountyLevelGap"] = 0,
    ["BountyGiveUp"] = 60,
    ["AvoidPlayers"] = false,
    ["AvoidRadius"] = 150,
    ["StaffHop"] = false,
    ["EspPlayers"] = false,
    ["EspBosses"] = false,
    ["EspFruits"] = false,
    ["EspChests"] = false,
    ["EspMobs"] = false,
    ["EspNpcs"] = false,
    ["EspIslands"] = false,
    ["EspPearls"] = false,
    ["WalkSpeedOn"] = false,
    ["WalkSpeed"] = 50,
    ["JumpOn"] = false,
    ["JumpPower"] = 100,
    ["AirJumpPower"] = 0,
    ["InfiniteGeppo"] = false,
    ["NoStun"] = false,
    ["KnockbackLimit"] = false,
    ["KnockbackCap"] = 80,
    ["DashAnySkill"] = false,
    ["DashStyle"] = "None",
    ["ShadePayGems"] = false,
    ["ResetPayGems"] = false,
    ["AutoGifts"] = false,
    ["AutoDaily"] = false,
    ["AutoBattlePass"] = false,
    ["AutoAlly"] = false,
    ["AutoX2Exp"] = false,
    ["AutoPacks"] = false,
    ["FullBright"] = false,
    ["NoFog"] = false,
    ["NoShadows"] = false,
    ["FreezeTime"] = false,
    ["FreezeHour"] = 12,
    ["CustomFov"] = false,
    ["Fov"] = 90,
    ["MaxZoom"] = false,
    ["RtxGraphics"] = false,
    ["HideEffects"] = false,
    ["AfkScreen"] = false,
    ["BackgroundSaver"] = false,
    ["BackgroundFps"] = 10,
    ["HideOthers"] = false,
    ["Incognito"] = false,
    ["IncognitoAlias"] = "Hidden",
    ["HideGameUi"] = false,
    ["AutoHopTimer"] = false,
    ["AutoHopMinutes"] = 30,
    ["HopDelay"] = 5,
    ["HopRetryDelay"] = 3,
    ["AutoFish"] = false,
    ["FishUseSpot"] = false,
    ["FishSpot"] = { },
    ["FishWhirlpool"] = false,
    ["FishHoverHeight"] = 6,
    ["AutoSellFish"] = false,
    ["FishSellTiers"] = { },
    ["FishSellMinutes"] = 5,
    ["FishUpgradeRod"] = false,
    ["FishOldSecondary"] = "",
    ["DealerList"] = { },
    ["DealerPayBeli"] = true,
    ["DealerPayGems"] = false,
    ["AutoBuyMaterials"] = false,
    ["KeyBuyList"] = { },
    ["AutoBuyKeys"] = false,
    ["KeyOpenList"] = { },
    ["AutoOpenKeys"] = false,
    ["FruitBuyList"] = { },
    ["AutoBuyFruit"] = false,
    ["AbilityBuyList"] = { },
    ["AutoBuyAbilities"] = false,
    ["SwordBuyList"] = { },
    ["AutoBuySwords"] = false,
    ["StyleBuyList"] = { },
    ["AutoBuyStyles"] = false,
    ["AutoUpgradeSword"] = false,
    ["AutoUpgradeAccessory"] = false,
    ["UpgradeStopRank"] = 10,
    ["UpgradeFarm"] = true,
    ["AutoDaily"] = false,
    ["DailySkip"] = { },
    ["KillAura"] = false,
    ["KillAuraRange"] = 25,
    ["AutoMaterialFarm"] = false,
    ["MaterialFarmList"] = { },
    ["MaterialFarmGoal"] = 0,
    ["PityMob"] = "",
    ["AutoCollectFruit"] = false,
    ["AutoSortFruit"] = false,
    ["AutoKaido"] = false,
    ["NotifyFruit"] = true,
    ["NotifyBoss"] = false,
    ["FruitFinderHop"] = false,
    ["PermanentFruit"] = "",
    ["WebhookUrl"] = "",
    ["WebhookFruit"] = false,
    ["WebhookBoss"] = false,
    ["WebhookChest"] = false,
    ["WebhookDaily"] = false,
    ["WebhookLevel"] = false,
    ["ServerAgeMode"] = "Younger Than",
    ["ServerAgeLimit"] = 60,
    ["ServerAgeHop"] = false,
    ["AutoGodlyTree"] = false,
    ["AutoRaceReroll"] = false,
    ["RaceWant"] = { },
    ["RaceRerollPayGems"] = false,
    ["AutoPassiveReroll"] = false,
    ["PassiveBook"] = "",
    ["PassiveWant"] = { },
    ["QuestPayBeli"] = false,
    ["QuestPayGems"] = false,
    ["QuestHandIn"] = false,
    ["EspRange"] = 5000,
    ["EspTextSize"] = 13,
    ["AutoCodes"] = false,
    ["AutoBoss"] = false,
    ["AutoRareBoss"] = false,
    ["AutoSummonBoss"] = false,
    ["AutoSeaEvent"] = false,
    ["AutoSeaBoss"] = false,
    ["AutoGalleon"] = false,
    ["AutoHalloweenBoss"] = false,
    ["SummonSkullKing"] = false,
    ["SkullFarmCandy"] = false,
    ["RareBossList"] = { },
    ["SummonBossList"] = { },
    ["SeaEventList"] = { },
    ["SeaBossList"] = { },
    ["GalleonList"] = { },
    ["HalloweenList"] = { },
    ["BossKindOrder"] = { "Halloween", "Rare", "SeaBoss", "SeaEvent", "Galleon", "Summon", "Quest" },
    ["PriorityOrder"] = { },
    ["BossList"] = { },
    ["BossHop"] = false,
    ["BossNotUp"] = "Hop Server",
    ["SeaEventHop"] = false,
    ["SeaEventHopMinutes"] = 5,
    ["ItemHop"] = false,
    ["ItemSpawnWithin"] = "Under 10 min",
    ["BossTieRule"] = "Most HP",
    ["BossInterrupt"] = true,
    ["SelectSea"] = "Second Sea",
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

-- config จริง = มีคีย์ของ hub (ไฟล์ที่โดนเขียน {} / [] / ครึ่ง ๆ ตอนวาร์ป = ใช้ไม่ได้ -> ไปอ่านสำรอง .bak)
local function RealConfiguration(Table)
    return type(Table) == "table" and Table.AutoFarmLevel ~= nil and Table.AutoExecutor ~= nil
end

local function ReadConfiguration(Path)
    if not (readfile and isfile and isfile(Path)) then return nil end
    local Ok, Decoded = pcall(function() return HttpService:JSONDecode(readfile(Path)) end)
    return Ok and RealConfiguration(Decoded) and Decoded or nil
end

local ConfigurationLoaded = false
function LoadConfiguration()
    local Decoded = ReadConfiguration(filenameConfiguration) or ReadConfiguration(filenameConfiguration .. ".bak")
    -- no file = a copy of the defaults (DefaultConfiguration itself stays untouched for Reset Settings)
    getgenv().ConfigurationTable = Decoded and MergeConfiguration(Decoded, DefaultConfiguration) or MergeConfiguration({ }, DefaultConfiguration)
    ConfigurationLoaded = true
end

-- เขียนเฉพาะ hub ตัวที่ยังรันอยู่ + โหลด config เสร็จแล้ว + ตารางเป็น config จริง (ตัวเก่าที่โดน cleanup ห้ามเขียนทับ)
-- เขียนไฟล์หลักแล้วเขียนสำรอง .bak ด้วย (ไฟล์หลักพังตอนวาร์ป = โหลดจากสำรอง)
function SaveConfiguration()
    if not (ConfigurationLoaded and Alive()) then return end
    local Table = getgenv().ConfigurationTable
    if not RealConfiguration(Table) then return end
    if writefile and makefolder then
        if not isfolder(FolderConfiguration) then makefolder(FolderConfiguration) end
        local Ok, Json = pcall(function() return HttpService:JSONEncode(Table) end)
        if not Ok then return end
        writefile(filenameConfiguration, Json)
        pcall(writefile, filenameConfiguration .. ".bak", Json)
    end
end

LoadConfiguration()

local function Config()
    return getgenv().ConfigurationTable
end

-- user 2026-11-30: no Smart stats any more, only what you pick is upgraded -> a Smart config keeps nothing picked
if not Config().StatsV2 then
    local C = Config()
    if C.StatsMode ~= "Custom" then C.StatsOrder = { } end
    C.StatsMode, C.StatsV2 = nil, true
    SaveConfiguration()
end

-- ย้ายหมวดบอส (ผู้ใช้ 2026-11-21: แยกอีเวนต์ทะเลจริง) - บอส Sea 3 ตามตัวนับ 4 ตัวย้ายจาก Sea Boss ไป Sea Event
-- ที่เลือกไว้ย้ายตาม / เปิด Auto Sea Boss เพื่อตีพวกนี้อยู่ = เปิด Auto Sea Event ให้ (เลือกเฉพาะตัวที่ย้าย ถ้าเดิมปิดอยู่)
if not Config().BossKindsV2 then
    local C = Config()
    local Moved = { "SeaDragon", "ThirdSeaDragon", "ThirdSeaEldritch Crab", "FuryTentacle" }
    local Old = type(C.SeaBossList) == "table" and C.SeaBossList or { }
    local Take, Keep = { }, { }
    for _, Name in ipairs(Old) do
        if table.find(Moved, Name) then table.insert(Take, Name) else table.insert(Keep, Name) end
    end
    if C.AutoSeaBoss and #Old == 0 then Take = table.clone(Moved) end
    if #Take > 0 and C.AutoSeaBoss then
        if not C.AutoSeaEvent then
            C.SeaEventList, C.AutoSeaEvent = Take, true
        elseif type(C.SeaEventList) == "table" and #C.SeaEventList > 0 then
            for _, Name in ipairs(Take) do
                if not table.find(C.SeaEventList, Name) then table.insert(C.SeaEventList, Name) end
            end
        end
        -- เดิมเลือกแต่ตัวที่ย้าย = Auto Sea Boss ไม่มีอะไรเหลือให้ตี (ว่าง = ทุกตัว) -> ปิด
        if #Old > 0 and #Keep == 0 then C.AutoSeaBoss = false end
    end
    C.SeaBossList = Keep
    C.BossKindsV2 = true
    pcall(SaveConfiguration)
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
    local Ok, Source = pcall(game.HttpGet, game, LibraryUrl, true)
    if type(getgenv().MileniumSource) == "string" then
        Ok, Source = true, getgenv().MileniumSource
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
        MinimizeKeybind = nil,
        Visible = true,
        Controls = { },     -- website Scripts Control: pages -> sections -> items
        ControlIndex = { }, -- [flag] = item
        Buttons = { },
        Category = nil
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
        return "KLAuto" .. AutoFlag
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
        ["ghost"] = "10723396107", ["waves"] = "10747376931", ["crown"] = "10709818626", ["calendar"] = "10709789505",
        ["sailboat"] = "10734941354", ["flame"] = "10723376114", ["gauge"] = "10723395708", ["wifi"] = "10747382504",
        ["server"] = "10734949856", ["timer"] = "10734984606", ["gem"] = "10723396000", ["clock"] = "10709805144",
        ["person-standing"] = "10734920149", ["fast-forward"] = "10723354521", ["palette"] = "10734910430",
        ["refresh-cw"] = "10734933222", ["gift"] = "10723396402", ["package"] = "10734909540", ["eye-off"] = "10723346871",
        ["apple"] = "10709761889", ["hammer"] = "10723405360", ["shopping-cart"] = "10734952479", ["key"] = "10723416652",
        ["trophy"] = "10747363809", ["sprout"] = "10734965572", ["tree-pine"] = "10747362748", ["map"] = "10734886202",
        ["bell"] = "10709775704", ["calendar-days"] = "10709789505",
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

    local function MakeSection(Item, Entry)
        local Section = { Item = Item }

        -- AA-style lines (user 2026-12-09): items carry no line of their own; a line goes in only where the block
        -- changes - main toggles (Main = true) / toggles / dropdowns + textboxes / sliders / buttons / labels
        local function Block(Kind)
            if Section.LastBlock and Section.LastBlock ~= Kind then Section:Divider() end
            Section.LastBlock = Kind
        end

        local function Track(Data)
            if Entry and type(Data.Flag) == "string" then
                table.insert(Entry.Items, Data)
                Library.ControlIndex[Data.Flag] = Data
            end
            return Data
        end

        function Section:Toggle(Toggle)
            local Flag = FlagOf(Toggle.Flag)
            Block(Toggle.Main and "main" or "toggle")
            Track({ Kind = "toggle", Flag = Toggle.Flag, Name = Toggle.Name or "Toggle", Description = Toggle.Description })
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
                seperator = false,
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
            Block("slider")
            Track({
                Kind = "slider", Flag = Slider.Flag, Name = Slider.Name or "Slider", Description = Slider.Description,
                Min = Slider.Min or 0, Max = Slider.Max or 100, Step = Slider.Decimals or 1, Suffix = Slider.Suffix,
            })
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
                seperator = false,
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
            Block("choice")
            local Tracked = Track({
                Kind = "dropdown", Flag = Dropdown.Flag, Name = Dropdown.Name or "Dropdown", Description = Dropdown.Description,
                Options = Options(Dropdown.Items, Dropdown.KeepOrder), Multi = Multi,
            })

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
                seperator = false,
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
                Tracked.Options = Options(List, Dropdown.KeepOrder)
                Handle.refresh_options(Options(List, Dropdown.KeepOrder))
                SetValue(Selected)
            end

            return Handle
        end

        -- Colorpicker: Callback(Color3, Alpha) - Default = Color3
        function Section:Colorpicker(Picker)
            local Flag = FlagOf(Picker.Flag)
            Block("choice")
            local Fire, Open = Gate(function(Color, Alpha)
                Library.Flags[Flag] = Color
                if Picker.Callback then Picker.Callback(Color, Alpha) end
            end)

            local Handle = Item:colorpicker({
                name = Picker.Name or "Color",
                flag = Flag,
                color = Picker.Default or Color3.new(1, 1, 1),
                seperator = false,
                callback = Fire
            })

            Open()
            return Handle
        end

        function Section:Button(Button)
            Block("button")
            if Button.Callback then
                local Flag = "KLButton" .. (#Library.Buttons + 1)
                Library.Buttons[#Library.Buttons + 1] = Button.Callback
                Track({ Kind = "button", Flag = Flag, Name = Button.Name or "Button", Callback = Button.Callback })
            end
            return Item:button({
                name = Button.Name or "Button",
                callback = Button.Callback or function() end
            })
        end

        -- เส้นใต้ element (Seperator): Toggle/Label ค่าเริ่มไม่มี, Slider/Dropdown ค่าเริ่มมี - ส่ง true/false ทับได้
        -- เช่น Section:Toggle({ ... }) / Section:Dropdown({ ... })
        function Section:Label(Text)
            Block("label")
            local Handle = Item:label({ name = tostring(Text), seperator = false })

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
            Section.LastBlock = nil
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
            local WebFlag = Box.Flag
            if type(WebFlag) ~= "string" then
                Library.TextboxCount = (Library.TextboxCount or 0) + 1
                WebFlag = "KLTextbox" .. Library.TextboxCount
            end
            Block("choice")
            Track({ Kind = "textbox", Flag = WebFlag, Name = Box.Name or "TextBox", Description = Box.Description, Placeholder = Box.Placeholder, MaxLength = Box.MaxLength })
            local Handle = Item:textbox({
                name = Box.Name or "TextBox",
                placeholder = Box.Placeholder,
                default = Box.Default or "",
                flag = FlagOf(Box.Flag),
                callback = function(Text)
                    Library.Flags[WebFlag] = Text
                    if Box.Callback then Box.Callback(Text) end
                end
            })
            pcall(function() Handle.items[ "textbox" ].LayoutOrder = 0 end)
            Register(WebFlag, Box.Default or "", function(Value) Handle.set(tostring(Value or "")) end)
            return Handle
        end

        function Section:Status(Data)
            Block("label")
            Data = Data or { }
            Data.Seperator = false
            return MakeStatus(Item, Data)
        end

        -- การ์ดวิธีใช้ (ข้อความนิ่ง ไม่มีสถานะ/ค่าล่าสุด)
        -- แปลทีละบรรทัด (ข้อความรวมหลายบรรทัดไม่ตรงคีย์ในพจนานุกรม) + เปลี่ยนตามภาษาที่เลือกทีหลัง
        function Section:Guide(Title, Steps)
            Title = Title or "How to use"
            Block("label")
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
            Block("choice")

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

        return Section
    end

    function Library:Window(Data)
        local Bind = Enum.KeyCode[getgenv().ConfigurationTable.MinimizeBind or "End"] or Enum.KeyCode.End

        -- rbxthumb:// เรนเดอร์ instant ไม่ต้องรอ GetUserThumbnailAsync - รูปหัวผู้เล่นมุมซ้ายล่างแบบ Hirimi
        -- ชื่อซ่อนไว้ (สคริปต์โกงไม่อยากให้ชื่อจริงติดสกรีนช็อต) เหลือแค่รูปหัว
        local Avatar = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", LocalPlayer.UserId)

        local WindowMilenium = LibraryMilenium:window({
            name = "Valkyrie",
            suffix = " Hub",
            gameInfo = "King Legacy",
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

        -- เกมใส่ UIGradient สีรุ้งให้ทุกข้อความที่มีชื่อ "AethyaI" (รวม GUI ของ hub) -> ลบทิ้ง ตัวหนังสือ hub ไม่เรืองแสง
        local function NoGlow(Object)
            if Object:IsA("UIGradient") and Object.Parent and Object.Parent:IsA("TextLabel") then
                task.defer(function() pcall(Object.Destroy, Object) end)
            end
        end
        for _, Gui in ipairs(getgenv().ValkyrieGuis) do
            if typeof(Gui) == "Instance" then
                for _, Object in ipairs(Gui:GetDescendants()) do NoGlow(Object) end
                TrackConnection(Gui.DescendantAdded:Connect(NoGlow))
            end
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
            Library.Category = Name or "General"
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
            local PageEntry = { Name = Page.Name or "Tab", Icon = Page.Icon, Category = Library.Category, Sections = { } }
            table.insert(Library.Controls, PageEntry)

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

                local SectionEntry = { Name = Data2.Name or "Section", Icon = Data2.Icon, Side = Side, Items = { } }
                table.insert(PageEntry.Sections, SectionEntry)
                return MakeSection(Box, SectionEntry)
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

-- คำแปลไทยของ UI - Milenium จำข้อความอังกฤษเดิมแล้วสลับตามภาษาที่เลือก
Library:AddLanguage("th", {
    ["General"] = "ทั่วไป",
    ["Farm Level"] = "ฟาร์มเลเวล",
    ["Auto Boss"] = "ตีบอสอัตโนมัติ",
    ["Hop When No Boss"] = "ย้ายเซิร์ฟเมื่อไม่มีบอส",
    ["When Boss Not Up"] = "เมื่อบอสไม่เกิด",
    ["Farm & Summon"] = "ฟาร์มของแล้วเสกบอส",
    ["A picked boss that can be summoned is not up: hop server, or farm its summon item here, summon it and fight it"] = "บอสที่เลือกไว้ซึ่งเสกได้ยังไม่เกิด: ย้ายเซิร์ฟ หรือฟาร์มของเสกในเซิร์ฟนี้ แล้วเสกบอสมาตี",
    ["Bosses"] = "บอส",
    ["Auto Quest Boss"] = "ตีบอสเควสอัตโนมัติ",
    ["Fight the picked quest bosses when they spawn, other farms wait meanwhile"] = "ตีบอสเควสที่เลือกเมื่อเกิด ฟาร์มอื่นรอระหว่างนั้น",
    ["Auto Rare Boss"] = "ตีบอสหายากอัตโนมัติ",
    ["Fight rare world bosses (King Samurai, Expert Swordman, Ms. Mother, Dragon) when they show up"] = "ตีบอสโลกหายาก (King Samurai, Expert Swordman, Ms. Mother, Dragon) เมื่อโผล่",
    ["Auto Summon Boss"] = "เรียกบอสอัตโนมัติ",
    ["Summon the picked bosses with their item at the quest NPC, then fight them (Second Sea)"] = "เรียกบอสที่เลือกด้วยไอเทมที่ NPC เควส แล้วตีให้ (ทะเลที่สอง)",
    ["Pick bosses per category, category order and rules"] = "เลือกบอสแต่ละหมวด ลำดับหมวด และกติกา",
    ["Server Hop"] = "ย้ายเซิร์ฟ",
    ["Change server when no boss of the enabled categories is alive in this one"] = "ย้ายเซิร์ฟเมื่อหมวดที่เปิดไม่มีบอสสักตัวในเซิร์ฟนี้",
    ["Seconds to wait for a boss before changing server"] = "รอบอสกี่วินาทีก่อนย้ายเซิร์ฟ",
    ["Auto Sea Event"] = "ตีอีเวนต์ทะเลอัตโนมัติ",
    ["Fight timed sea events: Sea King / Hydra / Ghost Ship, Abyssal Tyrant / Drakenfyr / Deepsea Crusher / Chaos Kraken"] = "ตีอีเวนต์ทะเลตามเวลา: Sea King / Hydra / Ghost Ship, Abyssal Tyrant / Drakenfyr / Deepsea Crusher / Chaos Kraken",
    ["Auto Sea Boss"] = "ตีบอสทะเลอัตโนมัติ",
    ["Fight Serpent, Kraken Tentacle and Depth King"] = "ตี Serpent, Kraken Tentacle และ Depth King",
    ["Auto Galleon"] = "ตี Galleon อัตโนมัติ",
    ["Fight Galleon bosses (Third Sea)"] = "ตีบอส Galleon (ทะเลที่สาม)",
    ["Halloween"] = "ฮาโลวีน",
    ["Auto Halloween Boss"] = "ตีบอสฮาโลวีนอัตโนมัติ",
    ["Auto Skull King (Sea 2)"] = "ตี Skull King อัตโนมัติ (ทะเล 2)",
    ["Auto Jack o lantern (Sea 3)"] = "ตี Jack o lantern อัตโนมัติ (ทะเล 3)",
    ["Fight Skull King when it is up - goes to the Second Sea by itself"] = "ตี Skull King เมื่อเกิด - ย้ายไปทะเล 2 เอง",
    ["Fight Jack o lantern when it spawns - goes to the Third Sea by itself"] = "ตี Jack o lantern เมื่อเกิด - ย้ายไปทะเล 3 เอง",
    ["Skull King = Second Sea (200 Candy) / Jack o lantern = Third Sea (spawns every hour)"] = "Skull King = ทะเล 2 (200 Candy) / Jack o lantern = ทะเล 3 (เกิดทุกชั่วโมง)",
    ["Fight Skull King and Jack o lantern when they are up"] = "ตี Skull King และ Jack o lantern เมื่อเกิดอยู่",
    ["Summon Skull King"] = "เรียก Skull King",
    ["Summon Skull King with 200 Candy whenever it is not up (Second Sea)"] = "เรียก Skull King ด้วย 200 Candy ทุกครั้งที่ไม่มีอยู่ (ทะเลที่สอง)",
    ["Quest Boss"] = "บอสเควส",
    ["Rare Boss"] = "บอสหายาก",
    ["Summon Boss"] = "บอสเรียก",
    ["Sea Event"] = "อีเวนต์ทะเล",
    ["Sea Boss"] = "บอสทะเล",
    ["Galleon"] = "Galleon",
    ["Quest bosses respawn in 30-40s. Picked order = priority (1 first), nothing picked = every quest boss"] = "บอสเควสเกิดใหม่ 30-40 วิ ลำดับที่กดเลือก = ลำดับตี (1 ก่อน) ไม่เลือก = บอสเควสทุกตัว",
    ["World bosses that show up rarely. Picked order = priority, nothing picked = all of them"] = "บอสโลกที่นาน ๆ โผล่ ลำดับที่กดเลือก = ลำดับตี ไม่เลือก = ทุกตัว",
    ["Auto Summon Boss uses the item at the quest NPC (Second Sea), then fights it. Nothing picked = all"] = "เรียกบอสอัตโนมัติจะใช้ไอเทมที่ NPC เควส (ทะเลที่สอง) แล้วตีให้ ไม่เลือก = ทุกตัว",
    ["Timed sea events (Second / Third Sea). Picked order = priority, nothing picked = all"] = "อีเวนต์ทะเลตามเวลา (ทะเลที่สอง / สาม) ลำดับที่กดเลือก = ลำดับตี ไม่เลือก = ทั้งหมด",
    ["Serpent shows up in every sea, the others in the Third Sea. Nothing picked = all"] = "Serpent เกิดได้ทุกทะเล ตัวอื่นอยู่ทะเลที่สาม ไม่เลือก = ทั้งหมด",
    ["Galleons only sail in the Third Sea. Nothing picked = all"] = "Galleon แล่นแค่ในทะเลที่สาม ไม่เลือก = ทั้งหมด",
    ["Skull King is summoned with 200 Candy in the Second Sea (Summon Skull King). Nothing picked = all"] = "Skull King เรียกด้วย 200 Candy ที่ทะเลที่สอง (เรียก Skull King) ไม่เลือก = ทั้งหมด",
    ["Next spawn"] = "เกิดครั้งถัดไป",
    ["No sea event timer in this sea"] = "ทะเลนี้ไม่มีตัวจับเวลาอีเวนต์ทะเล",
    ["Sea King"] = "Sea King",
    ["Ghost Ship"] = "Ghost Ship",
    ["Sea Monster"] = "สัตว์ทะเล",
    ["Several bosses of the same pick are up - which one goes first"] = "บอสที่เลือกขึ้นพร้อมกันหลายตัว จะตีตัวไหนก่อน",
    ["Bosses interrupt Auto Farm Level / Mob - off = Auto Boss waits until those are off"] = "บอสแทรกฟาร์มเลเวล / ฟาร์มมอน ปิดแล้ว Auto Boss จะรอจนฟาร์มอื่นปิด",
    ["Category Order"] = "ลำดับหมวด",
    ["When bosses from several categories are up, the top one goes first"] = "เมื่อหลายหมวดมีบอสพร้อมกัน หมวดบนสุดตีก่อน",
    ["Boss Config"] = "ตั้งค่าบอส",
    ["Pick, order and rules"] = "เลือก จัดลำดับ และกติกา",
    ["Sea bosses to fight"] = "บอสทะเลที่จะตี",
    ["Halloween bosses"] = "บอสฮาโลวีน",
    ["Quest bosses respawn in 30-40s"] = "บอสเควสเกิดใหม่ทุก 30-40 วิ",
    ["World bosses that show up rarely (First / Second / Third Sea)"] = "บอสโลกที่นาน ๆ โผล่ (ทะเลที่หนึ่ง / สอง / สาม)",
    ["Summoned with their item at the quest NPC (Second Sea), then fought"] = "เรียกด้วยไอเทมที่ NPC เควส (ทะเลที่สอง) แล้วตีให้",
    ["Sea events with a game timer: Sea King, Hydra, Ghost Ship (Second Sea) / Third Sea monster"] = "อีเวนต์ทะเลที่มีตัวนับของเกม: Sea King, Hydra, Ghost Ship (ทะเลที่สอง) / สัตว์ทะเลทะเลที่สาม",
    ["Serpent and Depth King have their own timers in the Third Sea / Kraken Tentacle is summoned at the altar"] = "ไม่มีตัวนับอีเวนต์: Serpent (น้ำวน ทุกทะเล), Kraken Tentacle (แท่นเรียก), Depth King (ตัวนับของตัวเอง)",
    ["Galleons only sail in the Third Sea"] = "Galleon แล่นแค่ในทะเลที่สาม",
    ["Skull King can be summoned with 200 Candy (Second Sea)"] = "Skull King เรียกได้ด้วย 200 Candy (ทะเลที่สอง)",
    ["Enabled"] = "เปิดใช้งาน",
    ["Summon Skull King (200 Candy)"] = "เรียก Skull King (200 Candy)",
    ["Farm Material"] = "ฟาร์มของ",
    ["Under 200 Candy = farm Candy at every spot that drops it, then summon Skull King and fight it"] = "Candy ไม่ถึง 200 = วนฟาร์ม Candy ทุกจุดที่ดรอป แล้วเรียก Skull King มาตี",
    ["Farm Candy (Skull King)"] = "ฟาร์ม Candy (Skull King)",
    ["Farms Candy, summons Skull King with 200 and fights it - bosses above it go first"] = "ฟาร์ม Candy ครบ 200 เรียก Skull King แล้วตี - บอสที่อยู่เหนือกว่าทำก่อน",
    ["Candy"] = "Candy",
    ["Priority"] = "ลำดับตี",
    ["Nothing picked = fight every boss in this category (tap a card to pick)"] = "ไม่เลือก = ตีทุกตัวในหมวดนี้ (กดการ์ดเพื่อเลือก)",
    ["Search"] = "ค้นหา",
    ["Select All"] = "เลือกทั้งหมด",
    ["No boss matches"] = "ไม่มีบอสที่ตรง",
    ["All"] = "ทั้งหมด",
    ["Picked"] = "ที่เลือก",
    ["Overview"] = "ภาพรวม",
    ["Turn categories on and set which goes first when several have a boss up"] = "เปิดหมวดที่ต้องการ และจัดว่าหมวดไหนตีก่อนเมื่อมีบอสหลายหมวดพร้อมกัน",
    ["picked"] = "ตัวที่เลือก",
    ["All bosses"] = "ทุกตัว",
    ["alive"] = "ตัวเกิดอยู่",
    ["Pick bosses, their order and the category order"] = "เลือกบอส ลำดับบอส และลำดับหมวด",
    ["Pick bosses and their order - category order is on the Priority page"] = "เลือกบอสและลำดับบอส - ลำดับหมวดอยู่ในหน้า Priority",
    -- Priority page
    ["Priority"] = "ลำดับความสำคัญ",
    ["Order"] = "ลำดับ",
    ["Open Priority"] = "เปิดหน้าลำดับ",
    ["Reset Order"] = "รีเซ็ตลำดับ",
    ["Order reset to default"] = "รีเซ็ตลำดับเป็นค่าเริ่มต้นแล้ว",
    ["Running now"] = "กำลังทำ",
    ["Running now: -"] = "กำลังทำ: -",
    ["Opening chest"] = "เปิดกล่อง",
    ["nothing"] = "ไม่มี",
    ["Off"] = "ปิด",
    ["On"] = "เปิด",
    ["RUNNING"] = "กำลังทำ",
    ["Farm Level"] = "ฟาร์มเลเวล",
    ["Farm Mob"] = "ฟาร์มมอน",
    ["Main"] = "หน้าหลัก",
    ["Quests"] = "เควส",
    ["Fruits"] = "ผลไม้",
    ["Fishing"] = "ตกปลา",
    ["Which category goes first, and whether bosses stop Auto Farm, is set on the Priority page (General)"] = "หมวดไหนตีก่อน และบอสจะหยุดฟาร์มไหม ตั้งได้ที่หน้าลำดับความสำคัญ (ทั่วไป)",
    ["Auto Sea 2 / 3"] = "ไปทะเล 2 / 3 อัตโนมัติ",
    ["Drag to reorder"] = "ลากเพื่อจัดลำดับ",
    ["Auto Bounty"] = "ล่าค่าหัวอัตโนมัติ",
    ["Auto Daily Quests"] = "เควสรายวันอัตโนมัติ",
    ["Auto Godly Tree"] = "ต้นไม้ Godly อัตโนมัติ",
    ["Auto Collect Fruit"] = "เก็บผลไม้อัตโนมัติ",
    ["Auto Store Fruit"] = "เก็บผลเข้าคลัง / ทิ้งผลเกิน",
    ["Picks up map fruits that still fit in your storage and stores the fruits you hold; a held fruit whose storage is full is dropped (fruits taken out of storage can't be dropped)"] = "เก็บผลบนแมพที่คลังชนิดนั้นยังไม่เต็ม และเอาผลที่ถืออยู่เข้าคลัง ผลที่คลังชนิดนั้นเต็มแล้วจะโยนทิ้ง (ผลที่ดึงออกจากคลังทิ้งไม่ได้)",
    ["Auto Summon Kaido"] = "เสกไคโดอัตโนมัติ",
    ["Farms Dragon's Orb from Elite Skeleton, summons Kaido (Dragon) at Skull Island and fights it, again and again. Bosses above it on the Priority page (Sea King...) go first, then fruits are collected"] = "ฟาร์ม Dragon's Orb จาก Elite Skeleton แล้วเสกไคโด (Dragon) ที่ Skull Island ตีวนไปเรื่อย ๆ บอสที่อยู่สูงกว่าในหน้า Priority (เช่น Sea King) ตีก่อน แล้วเก็บผลไม้ก่อนกลับมาตีไคโด",
    ["Auto Upgrade"] = "อัปเกรดอัตโนมัติ",
    ["Auto Buy"] = "ซื้ออัตโนมัติ",
    ["Auto Fish"] = "ตกปลาอัตโนมัติ",
    ["Auto Material Farm"] = "ฟาร์มวัตถุดิบอัตโนมัติ",
    ["Auto Race Reroll"] = "สุ่มเผ่าอัตโนมัติ",
    ["Auto Farm Level / Mob"] = "ฟาร์มเลเวล / ฟาร์มมอน",
    ["Stands on the dungeon pad and clears every floor"] = "ยืนบนแท่นดันแล้วเคลียร์ทุกชั้น",
    ["Unlocks and travels to the next sea once your level allows it"] = "ปลดล็อกและย้ายไปทะเลถัดไปเมื่อเลเวลถึง",
    ["Gets the items picked in Item Config (swords, styles, race, haki...)"] = "หาของที่เลือกใน Item Config (ดาบ หมัด เผ่า ฮาคิ...)",
    ["Hunts other players for bounty"] = "ล่าผู้เล่นอื่นเอาค่าหัว",
    ["Takes the daily kill quests and finishes them"] = "รับเควสรายวันแบบฆ่ามอนแล้วทำให้จบ",
    ["Collects the Godly Tree blessing"] = "เก็บพรจากต้นไม้ Godly",
    ["Flies to spawned and dropped fruits and picks them up"] = "บินไปเก็บผลไม้ที่เกิดหรือดรอปในแมพ",
    ["Upgrades your sword and accessories at the NPC"] = "อัปเกรดดาบและเครื่องประดับที่ NPC",
    ["Buys the picked abilities, swords and fighting styles"] = "ซื้อความสามารถ ดาบ และสไตล์การต่อสู้ที่เลือก",
    ["Goes fishing at the picked spot"] = "ไปตกปลาที่จุดที่เลือก",
    ["Farms the mobs and bosses that drop the picked materials"] = "ฟาร์มมอนและบอสที่ดรอปวัตถุดิบที่เลือก",
    ["Rerolls your race until you get a picked one"] = "สุ่มเผ่าจนได้เผ่าที่เลือก",
    ["Fights the picked sea bosses while one is up"] = "ตีบอสทะเลที่เลือกตอนที่มีตัวเกิดอยู่",
    ["Fights the picked bosses while one is up"] = "ตีบอสที่เลือกตอนที่มีตัวเกิดอยู่",
    ["Always has work - nothing below it runs while it is on"] = "มีงานตลอด - ตอนเปิดอยู่ ระบบที่อยู่ต่ำกว่าจะไม่ทำงาน",
    ["Change server when no boss of the enabled categories (Boss, Sea Event, Halloween) is alive in this one"] = "ย้ายเซิร์ฟเมื่อหมวดที่เปิด (บอส, อีเวนต์ทะเล, ฮาโลวีน) ไม่มีบอสสักตัวในเซิร์ฟนี้",
    ["Sea Config"] = "ตั้งค่าบอสทะเล",
    ["Pick sea bosses and their order"] = "เลือกบอสทะเลและลำดับตี",
    ["Next Spawn"] = "เวลาเกิดถัดไป",
    ["Halloween Config"] = "ตั้งค่าบอสฮาโลวีน",
    ["Pick Halloween bosses and their order"] = "เลือกบอสฮาโลวีนและลำดับตี",
    ["Status"] = "สถานะ",
    ["Fighting now"] = "กำลังตีอยู่",
    ["Good morning"] = "อรุณสวัสดิ์",
    ["Good afternoon"] = "สวัสดีตอนบ่าย",
    ["Good evening"] = "สวัสดีตอนเย็น",
    ["Good night"] = "ราตรีสวัสดิ์",
    ["Summoning boss"] = "กำลังเรียกบอส",
    ["Fighting"] = "กำลังตี",
    ["Farming level"] = "กำลังฟาร์มเลเวล",
    ["Farming mobs"] = "กำลังฟาร์มมอน",
    ["Waiting for boss"] = "รอบอสเกิด",
    ["Idle"] = "ว่างอยู่",
    ["No quest"] = "ยังไม่มีเควส",
    ["Exp"] = "Exp",
    ["Lv."] = "Lv.",
    ["Ping"] = "ปิง",
    ["Players"] = "ผู้เล่น",
    ["Server Up"] = "เซิร์ฟเปิดมา",
    ["Session"] = "รันมาแล้ว",
    ["Beli"] = "เงิน",
    ["Gems"] = "เพชร",
    ["Exp / Hour"] = "Exp / ชั่วโมง",
    ["m"] = "ม.",
    ["Up"] = "เปิดมา",
    ["Spawns in"] = "เกิดในอีก",
    ["Not this round"] = "รอบนี้ไม่ได้สุ่มออก",
    ["Server"] = "เซิร์ฟเวอร์",
    ["players"] = "คน",
    ["No boss alive"] = "ไม่มีบอสเกิดอยู่",
    ["Waiting for a boss to spawn"] = "รอบอสเกิด",
    ["Enough to summon Skull King"] = "พอเรียก Skull King แล้ว",
    ["Skull King costs 200 Candy"] = "เรียก Skull King ใช้ 200 Candy",
    ["Boss"] = "บอส",
    ["Priority and rules"] = "ลำดับและกติกา",
    ["Rules"] = "กติกา",
    ["Clear"] = "ล้าง",
    ["Alive"] = "เกิดอยู่",
    ["Not spawned"] = "ยังไม่เกิด",
    ["How Auto Boss picks and when it may stop your other farms"] = "Auto Boss เลือกบอสยังไง และหยุดฟาร์มอื่นได้เมื่อไหร่",
    ["Hop Wait"] = "เวลารอก่อนย้ายเซิร์ฟ",
    ["Hop For Sea Event"] = "ย้ายเซิร์ฟหาอีเวนต์ทะเล",
    ["Hop Server"] = "ย้ายเซิร์ฟ",
    ["Change server until one has the picked sea event up or spawning soon (also Sea King for Auto Sea 3)"] = "ย้ายเซิร์ฟจนเจอเซิร์ฟที่อีเวนต์ทะเลที่เลือกเกิดอยู่หรือใกล้เกิด (รวม Sea King ที่ Auto Sea 3 รอ)",
    ["Spawn Within"] = "เกิดภายใน",
    ["Boss Spawn Within"] = "บอสเกิดภายใน",
    ["Hop Server stays when the boss spawns within this time, else joins a server where it does (sea events, Depth King, Third Sea sea bosses, rare bosses, Bushido Ape). Separate from Sea Event"] = "ย้ายเซิร์ฟจะอยู่ต่อเมื่อบอสเกิดภายในเวลานี้ ไม่งั้นย้ายไปเซิร์ฟที่บอสเกิดภายในเวลานี้ (อีเวนต์ทะเล, Depth King, บอสทะเล Sea 3, บอสหายาก, Bushido Ape) แยกจากหน้า Sea Event",
    ["Change server when the picked items only wait for a boss that is not up - bosses with a known spawn time use Boss Spawn Within"] = "ย้ายเซิร์ฟเมื่อของที่เลือกเหลือแต่รอบอสที่ยังไม่เกิด - บอสที่รู้เวลาเกิดใช้ค่า บอสเกิดภายใน",
    ["Under 5 min"] = "ต่ำกว่า 5 นาที",
    ["Under 10 min"] = "ต่ำกว่า 10 นาที",
    ["Under 20 min"] = "ต่ำกว่า 20 นาที",
    ["Under 30 min"] = "ต่ำกว่า 30 นาที",
    ["Under 1 hour"] = "ต่ำกว่า 1 ชั่วโมง",
    ["Kioru's 6 missions (Kappa, Anubis, Flame User, Sunken Vessel, Biscuit Man, Dough Master) then buy it for $25M. Lv. 3300"] = "ทำ 6 เควสของ Kioru (Kappa, Anubis, Flame User, Sunken Vessel, Biscuit Man, Dough Master) แล้วซื้อ $25M Lv. 3300",
    ["Night Blade (gamepass) + the force of verdant -> Night Blade Master combines them"] = "Night Blade (เกมพาส) + พลังแห่งพงไพร -> ให้ Night Blade Master รวมให้",
    ["Blaze: Gunpowder 150, Essence of Fire, Leather 350 -> beat Sea Kings then Hydras with the blade -> AethyaI's Tear, Gunpowder 2500, Sea's Wraith 3, Lost Ruby 7. Lv. 3900"] = "Blaze: Gunpowder 150, Essence of Fire, Leather 350 -> ถือดาบตี Sea King แล้วตี Hydra -> AethyaI's Tear, Gunpowder 2500, Sea's Wraith 3, Lost Ruby 7 Lv. 3900",
    ["ATK Progression 1-5: boss kills with the sword, firepits (do by hand), Walter, then $30M + Hydra's Tail + 3 Sea King's Fin"] = "ATK Progression 1-5: ถือดาบตีบอส, จุดไฟ (ทำเอง), Walter แล้วจ่าย $30M + Hydra's Tail + Sea King's Fin 3",
    ["Master Of Dark Leg teaches V2 for $30M. Needs Dark Leg equipped and LeePung beaten (Observation V2 chain)"] = "Master Of Dark Leg สอน V2 ราคา $30M ต้องใส่ Dark Leg และชนะ LeePung แล้ว (สาย Observation V2)",
    ["Larua (Iron Ingot 1500, Rusted Scrap 1500) -> Ferrum: beat Dragon -> Oculus (Iron Ingot 3000, Hydra's Tail 2, Lost Ruby 10, Sea King's Fin 3)"] = "Larua (Iron Ingot 1500, Rusted Scrap 1500) -> Ferrum: ตี Dragon -> Oculus (Iron Ingot 3000, Hydra's Tail 2, Lost Ruby 10, Sea King's Fin 3)",
    ["Salmorn (Fresh Fish 1500, Hydra's Tail 2) -> Sukioka: beat Ravthus -> Karamba $30M. Fish race with Fish V2"] = "Salmorn (Fresh Fish 1500, Hydra's Tail 2) -> Sukioka: ตี Ravthus -> Karamba $30M เผ่า Fish ที่มี Fish V2",
    ["Carrot 300 -> Duke, Bean, Meji, Petra, Joey with Electro -> Dragons -> Erast $25M. Needs Mink V2 and Electro equipped"] = "Carrot 300 -> ใช้ Electro ตี Duke, Bean, Meji, Petra, Joey -> ตี Dragon -> Erast $25M ต้องมี Mink V2 และใส่ Electro",
    ["$2M, Fresh Fish 100, Sea King's Blood 3, Sea King's Fin 1 -> hunt Sea Kings -> claim at Fish Progression 2. Fish race, Lv. 3000"] = "$2M, Fresh Fish 100, Sea King's Blood 3, Sea King's Fin 1 -> ล่า Sea King -> รับที่ Fish Progression 2 เผ่า Fish, Lv. 3000",
    ["$2M, Angellic's Feather 350, Lost Ruby 3 -> beat the One Who Above -> claim at Sky Progression 2. Sky race, Lv. 3000"] = "$2M, Angellic's Feather 350, Lost Ruby 3 -> ชนะ 'ผู้อยู่เบื้องบน' -> รับที่ Sky Progression 2 เผ่า Sky, Lv. 3000",
    ["$500K + Carrots to Mink Progression 1-10 (8 -> 4096, 8184 total), then Mink Progression 11. Mink race, Lv. 3000"] = "$500K + Carrot ให้ Mink Progression 1-10 (8 -> 4096 รวม 8184) แล้วคุย Mink Progression 11 เผ่า Mink, Lv. 3000",
    ["Pays each V3 step and does the boss / hit steps with Dark Leg (Third Sea masters). Training, lava and trial steps by hand"] = "จ่ายปลดแต่ละขั้น V3 และทำขั้นตีบอส / ตีสะสมด้วย Dark Leg (ครูอยู่ทะเล 3) ขั้นฝึก ลาวา และทดสอบทำเอง",
    ["Pays each V3 step and does the boss / hit steps with Electro (Third Sea masters). Training, lava and trial steps by hand"] = "จ่ายปลดแต่ละขั้น V3 และทำขั้นตีบอส / ตีสะสมด้วย Electro (ครูอยู่ทะเล 3) ขั้นฝึก ลาวา และทดสอบทำเอง",
    ["Pays each V3 step and does the boss / hit steps with Cyborg (Third Sea masters). Training, lava and trial steps by hand"] = "จ่ายปลดแต่ละขั้น V3 และทำขั้นตีบอส / ตีสะสมด้วย Cyborg (ครูอยู่ทะเล 3) ขั้นฝึก ลาวา และทดสอบทำเอง",
    ["Pays each V3 step and does the boss / hit steps with Dragon Claw (Third Sea masters). Training, lava and trial steps by hand"] = "จ่ายปลดแต่ละขั้น V3 และทำขั้นตีบอส / ตีสะสมด้วย Dragon Claw (ครูอยู่ทะเล 3) ขั้นฝึก ลาวา และทดสอบทำเอง",
    ["No sea event soon - hopping server"] = "อีเวนต์ทะเลยังไม่ใกล้เกิด - ย้ายเซิร์ฟ",
    ["Items"] = "หาของ",
    ["Pick what to get"] = "เลือกของที่จะหา",
    ["Sword quests plus every sword that drops or can be crafted"] = "เควสดาบ และดาบทุกเล่มที่ได้จากดรอปหรือคราฟ",
    ["Buy fighting styles, then their V2 / V3 quests"] = "ซื้อหมัด แล้วทำเควส V2 / V3",
    ["Accessories from drops, sea chests and crafting"] = "เครื่องประดับจากดรอป หีบทะเล และคราฟ",
    ["Haki upgrade quests (Second Sea)"] = "เควสอัปฮาคิ (ทะเล 2)",
    ["Race V2 quests for your race (Second Sea)"] = "เควสเผ่า V2 ตามเผ่าที่เป็นอยู่ (ทะเล 2)",
    ["Nothing picked yet (tap a card to pick)"] = "ยังไม่ได้เลือก (กดการ์ดเพื่อเลือก)",
    ["Nothing matches"] = "ไม่พบของที่ค้นหา",
    ["Missing"] = "ยังไม่มี",
    ["Owned"] = "มีแล้ว",
    ["Ready"] = "พร้อมทำ",
    ["Quest"] = "เควส",
    ["Shop"] = "ร้านค้า",
    ["Accessory"] = "เครื่องประดับ",
    ["You already have"] = "มีอยู่แล้ว:",
    ["Auto Get Items"] = "หาของที่เลือกอัตโนมัติ",
    ["Gets the picked items in order - pays Gems, Beli and materials itself"] = "หาของที่เลือกตามลำดับ - จ่าย Gem, Beli และวัตถุดิบเอง",
    ["Item Config"] = "ตั้งค่าของที่จะหา",
    ["Pick swords, melee, accessories, haki, race and materials"] = "เลือกดาบ หมัด เครื่องประดับ ฮาคิ เผ่า และวัตถุดิบ",
    ["Change server when the picked items only wait for a boss (Hydra, Sea King, Ghost Ship, rare bosses)"] = "ย้ายเซิร์ฟเมื่อของที่เลือกเหลือแต่รอบอส (Hydra, Sea King, เรือผี, บอสหายาก)",
    ["Minutes to wait for a rare boss before hopping (sea events use Spawn Within)"] = "รอบอสหายากกี่นาทีก่อนย้ายเซิร์ฟ (อีเวนต์ทะเลใช้ค่า Spawn Within)",
    ["Item boss not here - hopping server"] = "บอสของที่หาไม่อยู่เซิร์ฟนี้ - ย้ายเซิร์ฟ",
    ["Fruit skills like Gear 4"] = "สกิลผลไม้ เช่น Gear 4",
    ["Other"] = "อื่น ๆ",
    ["Eat the Gum fruit first"] = "ต้องกินผล Gum ก่อน",
    ["Need Lv. 1000"] = "ต้อง Lv. 1000",
    ["Beauty Girl -> Red Bird -> White Man ($1M). Needs Gum fruit eaten and Lv. 1000, First Sea"] = "Beauty Girl -> Red Bird -> White Man ($1M) ต้องกินผล Gum และ Lv. 1000 (ทะเล 1)",
    ["Buy Mini Mace at the sword shop for $3M (First Sea)"] = "ซื้อ Mini Mace ที่ร้านดาบ $3M (ทะเล 1)",
    ["Pick items in Item Config first"] = "เลือกของใน ตั้งค่าของที่จะหา ก่อน",
    ["Missing requirements"] = "ยังไม่มีของที่ต้องใช้",
    ["needs these first:"] = "ต้องมีพวกนี้ก่อน:",
    ["do it by hand"] = "ต้องทำเอง",
    ["Hub does them in this order, then this item. Go now?"] = "hub จะทำตามลำดับนี้ให้ แล้วค่อยทำชิ้นนี้ ไปทำเลยไหม?",
    ["Hub does the rest in this order, then this item. Go now?"] = "ที่เหลือ hub ทำตามลำดับนี้ให้ แล้วค่อยทำชิ้นนี้ ไปทำเลยไหม?",
    ["Go do it now"] = "ไปทำให้เลย",
    ["Only this item"] = "เอาแค่ชิ้นนี้",
    ["Doing the missing items first"] = "กำลังทำของที่ขาดก่อน",
    ["Sword Finder"] = "หาดาบ",
    ["Accessory Finder"] = "หาเครื่องประดับ",
    ["Swords"] = "ดาบ",
    ["Accessories"] = "เครื่องประดับ",
    ["Auto Get Swords"] = "หาดาบที่เลือกอัตโนมัติ",
    ["Auto Get Accessories"] = "หาเครื่องประดับที่เลือกอัตโนมัติ",
    ["Drops, sea chests and crafts the hub can get (owned ones hidden)"] = "ของที่ได้จากดรอป หีบทะเล หรือคราฟ (ที่มีแล้วไม่โชว์)",
    ["Farms each picked item until you own it (this sea first, then travels)"] = "ฟาร์มของที่เลือกทีละชิ้นจนได้ (ทำในทะเลนี้ก่อน แล้วค่อยย้ายทะเล)",
    ["Buy Dark Leg at its shop (Second Sea)"] = "ซื้อ Dark Leg ที่ร้าน (ทะเล 2)",
    ["Buy Cyborg at its shop (Second Sea)"] = "ซื้อ Cyborg ที่ร้าน (ทะเล 2)",
    ["Buy Dragon Claw at its shop (Second Sea)"] = "ซื้อ Dragon Claw ที่ร้าน (ทะเล 2)",
    ["Buy Electro at its shop (Second Sea)"] = "ซื้อ Electro ที่ร้าน (ทะเล 2)",
    ["Buy Water Style at its shop (Second Sea)"] = "ซื้อ Water Style ที่ร้าน (ทะเล 2)",
    ["Race"] = "เผ่า",
    ["Hunt King Samurai (rare boss, Second Sea) until it drops Muramasa (15%)"] = "ล่า King Samurai (บอสหายาก ทะเล 2) จนดรอป Muramasa (15%)",
    ["Kill Sea Beasts 10 times per awake, then Surgit awakens Z and X (50 Gems each)"] = "ฆ่า Sea Beast 10 ตัวต่อการปลุก 1 ครั้ง แล้วให้ Surgit ปลุกสกิล Z และ X (ครั้งละ 50 Gem)",
    ["Lee -> Pung -> beat Dark Beard -> diamonds back to Lee ($35M). Lv. 3600, Second Sea"] = "Lee -> Pung -> ตี Dark Beard -> เอาเพชรไปให้ Lee ($35M) Lv. 3600 ทะเล 2",
    ["Stranger Uncle -> beat LeePung -> pay $45M. Needs Armament V2, Lv. 3600"] = "Stranger Uncle -> ตี LeePung -> จ่าย $45M ต้องมี Armament V2, Lv. 3600",
    ["1000 Log + $2M -> Phoenix's Tear (Ms. Mother) -> Ghost Ship treasure chests. Human, Lv. 3000"] = "Log 1000 + $2M -> Phoenix's Tear (Ms. Mother) -> เปิดหีบเรือผี เผ่า Human, Lv. 3000",
    ["30 Dragon Scale -> beat Pondere 25 times -> $25M. Needs Human V2 and Dragon Claw equipped"] = "Dragon Scale 30 -> ตี Pondere 25 ครั้ง -> $25M ต้องมี Human V2 และใส่ Dragon Claw",
    ["Stay when a picked boss spawns within this many minutes"] = "อยู่ต่อถ้าอีเวนต์จะเกิดภายในกี่นาที",
    ["When Equal"] = "เมื่อลำดับเท่ากัน",
    ["Most HP"] = "เลือดมากสุด",
    ["Least HP"] = "เลือดน้อยสุด",
    ["Nearest"] = "ใกล้สุด",
    ["Stop Farm For Boss"] = "หยุดฟาร์มเพื่อบอส",
    ["Sea"] = "ทะเล",
    ["Auto Sea 2"] = "ไปทะเลที่ 2 อัตโนมัติ",
    ["Auto Sea 3"] = "ไปทะเลที่ 3 อัตโนมัติ",
    ["Dungeon"] = "ดันเจี้ยน",
    ["Personal Dungeon"] = "ดันเจี้ยนส่วนตัว",
    ["Personal Dungeon Mode"] = "โหมดดันเจี้ยนส่วนตัว",
    ["Dungeon Safe Mode"] = "โหมดปลอดภัยดันเจี้ยน",
    ["Retreat below 65% health, resume at 90% (fight on if enemies keep hitting at range), stop Auto Dungeon if health does not recover in 180 seconds"] = "ถอยเมื่อเลือดต่ำกว่า 65% กลับสู้เมื่อถึง 90% (ถอยแล้วยังโดนยิงไกล = กลับไปสู้ต่อ) และหยุด Auto Dungeon หากเลือดไม่ฟื้นใน 180 วินาที",
    ["First Sea - Dungeon Island"] = "ทะเลแรก - Dungeon Island",
    ["Second Sea - Dugeon Island"] = "ทะเลสอง - Dugeon Island",
    ["Third Sea - Land of Detention"] = "ทะเลสาม - Land of Detention",
    ["Auto Dungeon"] = "ลงดันอัตโนมัติ",
    ["Dungeon Sea"] = "เลือกทะเลของดันเจี้ยน",
    ["Travel to the selected sea and repeat its dungeon"] = "เดินทางไปทะเลที่เลือกแล้วลงดันเจี้ยนซ้ำ",
    ["Auto Dodge"] = "หลบอัตโนมัติ",
    ["Swift Skill"] = "สลับสกิลอัจฉริยะ",
    ["Auto Skill also uses your other weapons: when the farm weapon's skills are on cooldown, switch to a weapon with skills ready, cast them, then switch back"] = "ใช้สกิลของอาวุธอื่นด้วย: สกิลอาวุธฟาร์มติดคูลดาวน์ = สลับไปอาวุธที่มีสกิลพร้อม กดสกิล แล้วสลับกลับ",
    ["Retreat when a boss finishes its combo or releases a skill; in the dungeon (hits land from any distance) open Observation Haki when a boss attacks or health is low"] = "ถอยหลบเมื่อบอสจบคอมโบหรือปล่อยสกิล / ในดัน (ตีโดนทุกระยะ) เปิดฮาคิสังเกตตอนบอสออกท่าหรือเลือดต่ำ",
    ["Stand on the dungeon pad, clear all 5 floors and dodge boss combos and skills"] = "ยืนบนแท่นดัน เคลียร์ครบ 5 ชั้น และหลบคอมโบกับสกิลบอส",
    ["Stand on the dungeon pad, clear all 5 floors and the warden, then enter again"] = "ยืนบนแท่นดัน เคลียร์ครบ 5 ชั้นและผู้คุม แล้วลงซ้ำ",
    ["First Sea - Forgotten Prison"] = "ทะเลแรก - Forgotten Prison",
    ["Second Sea - Lavahold Prison"] = "ทะเลสอง - Lavahold Prison",
    ["Third Sea - The Warden's Domain"] = "ทะเลสาม - The Warden's Domain",
    ["Dungeon Difficulty"] = "ความยากดันเจี้ยน",
    ["Third Sea only: the mode Auto Dungeon votes for while the door counts down"] = "เฉพาะทะเล 3: โหมดที่ลงดันอัตโนมัติจะโหวตตอนประตูนับถอยหลัง",
    ["Easy - The Warden's Domain"] = "ง่าย - The Warden's Domain",
    ["Normal - Thunder Ruins"] = "ปกติ - Thunder Ruins",
    ["Hard - Crustacean Cataclysm"] = "ยาก - Crustacean Cataclysm",
    ["Leave Dungeon For Bosses"] = "ออกจากดันไปตีบอส",
    ["When a picked Jack o lantern, sea event, sea boss, galleon or rare boss spawns: fight it, then come back"] = "เมื่อ Jack o lantern / อีเวนต์ทะเล / บอสทะเล / Galleon / บอสหายากที่เลือกเกิด: ไปตีแล้วกลับมา",
    ["Hop When Dungeon Busy"] = "ย้ายเซิร์ฟเมื่อดันมีคนลงอยู่",
    ["Another run is in progress with more than 2 minutes left: hop to a quieter server"] = "มีคนอื่นลงดันอยู่และเหลือเวลาเกิน 2 นาที: ย้ายไปเซิร์ฟที่คนน้อย",
    ["Stop On Death"] = "หยุดเมื่อตาย",
    ["Turn Auto Dungeon off after dying in the dungeon (off = count the death and enter again)"] = "ปิดลงดันอัตโนมัติเมื่อตายในดัน (ปิดตัวนี้ = นับตายแล้วลงใหม่)",
    ["Travel To Door"] = "เดินทางไปประตู",
    ["Inside the dungeon: black bars and a camera that glides after you and slowly circles, so the teleporting is easy to watch"] = "ในดัน: แถบดำบนล่าง + กล้องเลื่อนตามนุ่ม ๆ และหมุนรอบช้า ๆ ดูไม่ลายตาตอนวาร์ปไปมา",
    ["Dungeon Health"] = "เลือดในดันเจี้ยน",
    ["Low health is set automatically from the biggest hit you took and the time left: awaken Race V3 if ready, otherwise dodge briefly and go back in (off = never retreat, fight on)"] = "เลือดต่ำตั้งอัตโนมัติจากดาเมจครั้งใหญ่สุดที่โดนและเวลาที่เหลือ: ใช้เผ่า V3 ถ้าพร้อม ไม่งั้นหลบสั้นๆ แล้วกลับไปสู้ (ปิด = ไม่ถอย สู้ต่อ)",
    ["Race V3 At Low Health"] = "ใช้เผ่า V3 ตอนเลือดต่ำ",
    ["Awaken Race V3 (60s cooldown) at Low Health instead of retreating, if your race has V3"] = "ปลุกเผ่า V3 (คูลดาวน์ 60 วิ) ตอนเลือดต่ำแทนการถอย ถ้าเผ่ามี V3",
    ["Inside the dungeon"] = "อยู่ในดัน",
    ["No dungeon in this sea"] = "ทะเลนี้ไม่มีแท่นดัน",
    ["Run in progress"] = "มีรอบกำลังเล่น",
    ["Door open"] = "ประตูเปิด",
    ["Floor"] = "ชั้น",
    ["Time"] = "เวลา",
    ["Clears"] = "เคลียร์",
    ["Runs"] = "รอบ",
    ["Deaths"] = "ตาย",
    ["Retreats"] = "ถอย",
    ["Total clears"] = "เคลียร์รวม",
    ["Dungeon in use - hopping server"] = "ดันมีคนลงอยู่ - ย้ายเซิร์ฟ",
    ["Lv. 2250+ in First Sea: kill Seasoned Fishman for the Map, hand it in and travel to Second Sea"] = "Lv. 2250+ ในทะเลแรก: ตี Seasoned Fishman เอา Map ไปส่ง แล้วย้ายไปทะเลที่ 2",
    ["Lv. 4000+: farm the materials, craft Heart of Sea, beat the Kraken Tentacles and travel to Third Sea"] = "Lv. 4000+: ฟาร์มวัตถุดิบ คราฟ Heart of Sea ตี Kraken Tentacle แล้วย้ายไปทะเลที่ 3",
    ["Select Sea"] = "เลือกทะเล",
    ["First Sea"] = "ทะเลแรก",
    ["Second Sea"] = "ทะเลที่สอง",
    ["Third Sea"] = "ทะเลที่สาม",
    ["Travel To Sea"] = "ไปทะเลที่เลือก",
    ["Auto Farm"] = "ฟาร์มอัตโนมัติ",
    ["Auto Farm Level"] = "ฟาร์มเลเวลอัตโนมัติ",
    ["Take the best quest for your level, kill the mobs and repeat it"] = "รับเควสที่ดีที่สุดตามเลเวล ฆ่ามอนแล้วรับเควสซ้ำ",
    ["Weapon"] = "อาวุธ",
    ["Weapon used to attack (Auto = the type with your highest stat)"] = "อาวุธที่ใช้ตี (Auto = ประเภทที่อัปสเตตัสไว้สูงสุด)",
    ["Auto"] = "อัตโนมัติ",
    ["Fruit"] = "ผลปีศาจ",
    ["Melee"] = "หมัด",
    ["Sword"] = "ดาบ",
    ["Farm Settings"] = "ตั้งค่าการฟาร์ม",
    ["Skill"] = "สกิล",
    ["Auto Skill"] = "ใช้สกิลอัตโนมัติ",
    ["Use the selected skills of your farm weapon on the target whenever they are off cooldown"] = "ใช้สกิลที่เลือกของอาวุธฟาร์มใส่เป้าทุกครั้งที่คูลดาวน์หมด",
    ["Auto Transform"] = "แปลงร่างอัตโนมัติ",
    ["Transform with your fruit (Dragon, Buddha, Leopard...) while fighting and stay transformed - Auto Skill never uses the transform key"] = "แปลงร่างด้วยผลไม้ (Dragon, Buddha, Leopard...) ตอนสู้ และอยู่ในร่างต่อ - Auto Skill จะไม่กดปุ่มแปลงร่าง",
    ["Silent Aim"] = "ล็อกเป้าสกิล (Silent Aim)",
    ["Skills aim at the farm target (raycast hit point on the mob) instead of your mouse"] = "สกิลเล็งไปที่เป้าที่ฟาร์มอยู่ (จุดที่ Raycast ชนตัวมอน) แทนตำแหน่งเมาส์",
    ["Skills"] = "สกิล",
    ["Which skill keys Auto Skill presses (locked skills are skipped)"] = "ปุ่มสกิลที่ใช้สกิลอัตโนมัติจะกด (สกิลที่ยังไม่ปลดล็อกจะข้าม)",
    ["Hold Z"] = "กด Z ค้าง",
    ["Hold X"] = "กด X ค้าง",
    ["Hold C"] = "กด C ค้าง",
    ["Hold V"] = "กด V ค้าง",
    ["Hold B"] = "กด B ค้าง",
    ["Hold E"] = "กด E ค้าง",
    ["Attack"] = "การโจมตี",
    ["Attack Position"] = "ตำแหน่งโจมตี",
    ["Above / Below = hover over or under the target, Orbit = circle above its head, Behind = stand at its back"] = "ด้านบน / ด้านล่าง = ลอยเหนือหรือใต้เป้า, วนรอบ = หมุนเป็นวงเหนือหัวเป้า, ด้านหลัง = ยืนหลังเป้า",
    ["Above"] = "ด้านบน",
    ["Below"] = "ด้านล่าง",
    ["Orbit"] = "วนรอบ",
    ["Behind"] = "ด้านหลัง",
    ["Distance"] = "ระยะห่าง",
    ["Studs between you and the target (above, below, behind, or orbit height)"] = "ห่างจากเป้ากี่ studs (ด้านบน, ด้านล่าง, ด้านหลัง หรือความสูงตอนวนรอบ)",
    ["Switch Target"] = "สลับเป้า",
    ["Hit the mobs one after another instead of staying on one until it dies (takes over Gather Mobs)"] = "ตีมอนสลับไปทีละตัว ไม่ตีค้างตัวเดียวจนตาย (ใช้แทน Gather Mobs)",
    ["Switch Delay"] = "ดีเลย์สลับเป้า",
    ["Seconds on each mob before moving to the next (Switch Target)"] = "อยู่กับมอนแต่ละตัวกี่วินาทีก่อนสลับตัวถัดไป (สลับเป้า)",
    ["Orbit Radius"] = "รัศมีวนรอบ",
    ["How far from the target you circle (Orbit)"] = "วนห่างจากเป้าแค่ไหน (วนรอบ)",
    ["Orbit Speed"] = "ความเร็ววนรอบ",
    ["How fast you circle the target (Orbit)"] = "วนรอบเป้าเร็วแค่ไหน (วนรอบ)",
    ["Attack Delay"] = "ดีเลย์การตี",
    ["Seconds between attacks"] = "วินาทีระหว่างการตีแต่ละครั้ง",
    ["Farm Mob"] = "ฟาร์มมอน",
    ["Mobs"] = "มอน",
    ["Mobs and bosses to farm (nearest first, no quest)"] = "มอนและบอสที่จะฟาร์ม (ตีตัวที่ใกล้สุดก่อน ไม่รับเควส)",
    ["Auto Farm Mob"] = "ฟาร์มมอนอัตโนมัติ",
    ["Kill the selected mobs without taking quests (Auto Farm Level goes first)"] = "ตีมอนที่เลือกโดยไม่รับเควส (ถ้าเปิดฟาร์มเลเวลอยู่ ฟาร์มเลเวลทำก่อน)",
    ["Haki"] = "ฮาคิ",
    ["Auto Armament Haki"] = "เปิดฮาคิเกราะอัตโนมัติ",
    ["Keep Armament (Buso) Haki on"] = "เปิดฮาคิเกราะ (Buso) ค้างไว้ตลอด",
    ["Anti-AFK"] = "กัน AFK",
    ["Auto Executor"] = "รันอัตโนมัติ (Auto Execute)",
    ["Auto Rejoin"] = "เข้าเซิร์ฟใหม่อัตโนมัติ",
    ["Change Language"] = "เปลี่ยนภาษา",
    ["Reset"] = "รีเซ็ต",
    ["Back to default settings"] = "กลับเป็นค่าเริ่มต้น",
    ["Reset Settings"] = "รีเซ็ตการตั้งค่า",
    ["Turns every option off and back to its default value"] = "ปิดทุกระบบและคืนทุกค่ากลับเป็นค่าเริ่มต้น",
    ["Press again within 5 seconds to reset every setting to default"] = "กดอีกครั้งภายใน 5 วินาทีเพื่อรีเซ็ตทุกการตั้งค่าเป็นค่าเริ่มต้น",
    ["Settings reset to default - reloading the hub"] = "รีเซ็ตเป็นค่าเริ่มต้นแล้ว - กำลังโหลด hub ใหม่",
    ["Saved - execute the script again to see the default settings"] = "บันทึกแล้ว - รันสคริปต์ใหม่อีกครั้งเพื่อดูค่าเริ่มต้น",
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
    ["Stop At Level"] = "หยุดที่เลเวล",
    ["Gather Mobs"] = "รวมมอน",
    ["Hit every mob once so they all chase you, then stand in the middle of the pack and hit them together"] = "ตีมอนทุกตัวก่อนให้วิ่งตามมา แล้วยืนกลางกลุ่มตีรวมทีเดียว",
    ["Turn Auto Farm Level off when you reach the level below"] = "ปิดฟาร์มเลเวลอัตโนมัติเมื่อถึงเลเวลด้านล่าง",
    ["Stop Level"] = "เลเวลที่หยุด",
    ["Level where Stop At Level turns the farm off"] = "เลเวลที่ หยุดที่เลเวล จะปิดฟาร์ม",
    ["Auto Observation Haki"] = "เปิดฮาคิสังเกตอัตโนมัติ",
    ["Keep Observation (Ken) Haki on (in the dungeon Auto Dodge controls it)"] = "เปิดฮาคิสังเกต (Ken) ค้างไว้ (ในดัน หลบอัตโนมัติ คุมเอง)",
    ["Stats"] = "สเตตัส",
    ["Farm"] = "ฟาร์ม",
    ["World"] = "โลก",
    ["Blacksmith"] = "ช่างตีเหล็ก",
    ["Chest Log"] = "ประวัติหีบ",
    ["Farm Missing Materials"] = "ฟาร์มวัตถุดิบที่ขาด",
    ["Farms the materials the next rank still needs (drops, crafting, dungeon, other seas) until it can rank up"] = "ฟาร์มวัตถุดิบที่แรงก์ถัดไปยังขาด (ดรอป คราฟ ดันเจียน ทะเลอื่น) จนอัปได้",
    ["Ranks up the sword you hold at the Blacksmith"] = "อัปแรงก์ดาบที่ใส่อยู่ที่ Blacksmith",
    ["Ranks up the accessory you wear at the Blacksmith"] = "อัปแรงก์เครื่องประดับที่ใส่อยู่ที่ Blacksmith",
    ["Auto Stats"] = "อัปสเตตัสอัตโนมัติ",
    ["Spend free stat points on the stats you pick below, filling each one to the max before the next"] = "ลงแต้มสเตตัสที่เลือกด้านล่างทันทีที่ได้ อัดแต่ละช่องจนเต็มก่อนไปช่องถัดไป",
    ["Upgrade Stats"] = "สเตตัสที่จะอัป",
    ["Only these stats get points (none picked = nothing is upgraded)"] = "ลงแต้มเฉพาะที่เลือก (ไม่เลือก = ไม่อัปอะไร)",
    ["Player"] = "ผู้เล่น",
    ["PvP"] = "PvP",
    ["Skill Aimbot"] = "ล็อกเป้าสกิลใส่ผู้เล่น",
    ["Skills you use yourself fly at the nearest player instead of your mouse (farm targets still use Silent Aim)"] = "สกิลที่กดเองพุ่งไปหาผู้เล่นที่ใกล้สุดแทนเมาส์ (เป้าฟาร์มยังใช้ Silent Aim)",
    ["Use FOV"] = "ใช้วง FOV",
    ["Only pick players inside the FOV circle around your mouse"] = "เลือกเฉพาะผู้เล่นในวง FOV รอบเมาส์",
    ["Show FOV"] = "แสดงวง FOV",
    ["Draw the FOV circle on your screen (only you see it)"] = "วาดวง FOV บนจอ (เห็นคนเดียว)",
    ["Face Target"] = "หันหน้าเข้าเป้า",
    ["Turn your character toward the target so skills go the same way"] = "หันตัวเข้าหาเป้า สกิลไปทางเดียวกัน",
    ["Aim Mode"] = "โหมดเล็ง",
    ["Mouse = closest to your mouse, Character = closest to you"] = "เมาส์ = ใกล้เมาส์สุด, ตัวละคร = ใกล้ตัวสุด",
    ["Mouse"] = "เมาส์",
    ["Character"] = "ตัวละคร",
    ["FOV Size"] = "ขนาดวง FOV",
    ["Radius of the FOV circle"] = "รัศมีวง FOV",
    ["Aim Range"] = "ระยะเล็ง",
    ["Players farther than this are never picked"] = "ผู้เล่นที่ไกลกว่านี้จะไม่ถูกเลือก",
    ["Prediction"] = "เล็งดักหน้า",
    ["Lead moving targets by this many seconds"] = "เล็งดักหน้าเป้าที่วิ่งตามวินาทีนี้",
    ["Bounty Hunt"] = "ล่าค่าหัว",
    ["Auto Bounty Hunt"] = "ล่าค่าหัวอัตโนมัติ",
    ["Turn PvP on and hunt players with PvP on for their bounty (other players can report you)"] = "เปิด PvP แล้วล่าผู้เล่นที่เปิด PvP เอาค่าหัว (อาจโดนรีพอร์ต)",
    ["Hop When No Target"] = "ย้ายเซิร์ฟเมื่อไม่มีเป้า",
    ["Change server after Hop Wait seconds with no target"] = "ย้ายเซิร์ฟเมื่อไม่มีเป้าครบเวลารอ",
    ["Skip Friends"] = "ข้ามเพื่อน",
    ["Never target your Roblox friends (crew members are always skipped)"] = "ไม่ล่าเพื่อน Roblox (ลูกเรือข้ามเสมอ)",
    ["Keep PvP On"] = "เปิด PvP ค้างไว้",
    ["Turn PvP back on whenever the game turns it off"] = "เปิด PvP กลับทุกครั้งที่เกมปิดให้",
    ["Target Order"] = "ลำดับเป้า",
    ["Which player to hunt first"] = "ล่าผู้เล่นคนไหนก่อน",
    ["Highest Bounty"] = "ค่าหัวสูงสุด",
    ["Lowest Health"] = "เลือดน้อยสุด",
    ["Ignore Players"] = "ผู้เล่นที่ไม่ล่า",
    ["Min Bounty"] = "ค่าหัวขั้นต่ำ",
    ["Skip players with less bounty"] = "ข้ามผู้เล่นที่ค่าหัวน้อยกว่านี้",
    ["Min Level"] = "เลเวลขั้นต่ำ",
    ["Skip players below this level"] = "ข้ามผู้เล่นที่เลเวลต่ำกว่านี้",
    ["Level Gap"] = "ช่วงห่างเลเวล",
    ["Skip players this many levels above you (0 = no limit)"] = "ข้ามผู้เล่นที่เลเวลสูงกว่าเราเกินค่านี้ (0 = ไม่จำกัด)",
    ["Give Up After"] = "เลิกหลังจาก",
    ["Seconds of fighting one player before skipping them for 15 minutes"] = "ตีคนเดียวนานเท่านี้ยังไม่ตาย = ข้าม 15 นาที",
    ["Seconds without a target before hopping"] = "รอเป้ากี่วินาทีก่อนย้ายเซิร์ฟ",
    ["Safety"] = "ความปลอดภัย",
    ["Avoid Players"] = "หลบผู้เล่น",
    ["While farming, wait in the sky when another player comes close (friends and crew ignored)"] = "ตอนฟาร์ม มีผู้เล่นอื่นเข้าใกล้ = ลอยรอบนฟ้า (ไม่นับเพื่อนและลูกเรือ)",
    ["Hop On Staff"] = "ย้ายเซิร์ฟเมื่อทีมงานเข้า",
    ["When King Legacy staff join the server: turn the farms off and hop"] = "ทีมงาน King Legacy เข้าเซิร์ฟ: ปิดฟาร์มแล้วย้ายเซิร์ฟ",
    ["Avoid Distance"] = "ระยะหลบผู้เล่น",
    ["How close another player can get before you go up"] = "ผู้เล่นอื่นเข้าใกล้แค่ไหนถึงจะลอยหนี",
    ["ESP"] = "ESP",
    ["Player ESP"] = "ESP ผู้เล่น",
    ["Name, level, health, bounty and distance over every player (friends / crew in green)"] = "ชื่อ เลเวล เลือด ค่าหัว ระยะ เหนือผู้เล่นทุกคน (เพื่อน / ลูกเรือ สีเขียว)",
    ["Boss ESP"] = "ESP บอส",
    ["Every boss, sea boss and sea event that is alive"] = "บอส บอสทะเล และอีเวนต์ทะเลที่เกิดอยู่",
    ["Fruit ESP"] = "ESP ผลไม้",
    ["Devil fruits spawned or dropped on the map"] = "ผลปีศาจที่เกิดหรือถูกทิ้งบนแมพ",
    ["Chest ESP"] = "ESP หีบ",
    ["Boss, sea event and Legacy Island chests"] = "หีบบอส อีเวนต์ทะเล และ Legacy Island",
    ["ESP Range"] = "ระยะ ESP",
    ["Nothing farther than this gets a card"] = "ไกลกว่านี้ไม่แสดง",
    ["Text Size"] = "ขนาดตัวอักษร",
    ["Size of the ESP text"] = "ขนาดตัวอักษร ESP",
    ["No bounty target here - hopping server"] = "ไม่มีเป้าค่าหัว - ย้ายเซิร์ฟ",
    ["Staff in server - hopping"] = "มีทีมงานในเซิร์ฟ - ย้ายเซิร์ฟ",
    ["Travel"] = "เดินทาง",
    ["Island"] = "เกาะ",
    ["Islands of this sea"] = "เกาะในทะเลนี้",
    ["Travel To Island"] = "เดินทางไปเกาะ",
    ["NPC"] = "NPC",
    ["Quest givers, shops and trainers of this sea"] = "NPC รับเควส ร้านค้า และครูฝึกในทะเลนี้",
    ["Travel To NPC"] = "เดินทางไปหา NPC",
    ["Refresh Lists"] = "รีเฟรชรายการ",
    ["Codes"] = "โค้ด",
    ["Auto Redeem Codes"] = "ใส่โค้ดอัตโนมัติ",
    ["Redeem every known code you have not used yet each time the hub loads"] = "ใส่ทุกโค้ดที่ยังไม่เคยใช้ ทุกครั้งที่ฮับโหลด",
    ["Redeem All Codes"] = "ใส่โค้ดทั้งหมด",
    ["A farm is running and may pull you back"] = "มีฟาร์มทำงานอยู่ อาจดึงตัวกลับ",
})

ApplyLanguage(getgenv().ConfigurationTable.Language)

local Window = Library:Window({
    Name = "Valkyrie Hub",
    Logo = IconValkyrie
})

Library:Notify("Valkyrie Hub", "Loaded - have fun", 5)

--// ปุ่มลอยเปิด/ปิดเมนู แบบ AA (ผู้ใช้ 2026-11-14): โลโก้กลมกลางบนจอ ขนาดตามแถบบนของ Roblox ลากย้ายได้ แตะ = เปิด/ปิด
-- ตั้งค่า "Mobile Button" ของไลบรารีคุมปุ่มนี้แทนปุ่มเดิมของ Milenium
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

---- ============ Game Data (King Legacy - First Sea place 4520749081, Dex 2026-11-14) ============ ----
--
-- เควส: ReplicatedStorage.Chest.Modules.QuestManager[ชื่อเควส] = { Level, Mob, Ammount, Rewards, DailyQuest }
--   NPC ที่ให้เควส = ChatDialogue[ชื่อ NPC] (QuestName ซ้อนอยู่ในบทพูด) / NPC ของทะเลนี้อยู่ใน workspace.AllNPC
--   รับ: Functions.Quest:InvokeServer("take", ชื่อเควส) - ไม่เช็คระยะ (ทดสอบห่าง NPC 9432 studs ได้)
--   ยกเลิก: Functions.EtcFunction:InvokeServer("CancelQuest", {})
--   จบเควส server เรียก Functions.QuestRepeat (OnClientInvoke) - ตอบ "Repeat" = รับเควสเดิมต่อทันที
--   สถานะ: LocalPlayer.CurrentQuest (ชื่อ) / LocalPlayer.QuestProgress (จำนวนที่ฆ่า)
-- มอน: workspace.Monster.Mon / workspace.Monster.Boss (StreamingEnabled ปิด = มีครบทุกตัวที่ยังไม่ตาย)
-- ตี: ClientSkillHandler.<Fruit|Sword|FightingStyle>Skills[ชื่ออาวุธ .. "_Client"].M1() (ถืออาวุธก่อน)
--   = SkillAction:InvokeServer("DF_DragonDragon_M1", { MouseHit = _G.MouseHit }) ฯลฯ - ลอยเหนือมอน 8-14 studs ยังโดน
--   ดาเมจตามสเตตัสของประเภทอาวุธ (PlayerStats.DF / Melee / sword)
-- วาร์ป: ตั้ง HumanoidRootPart.CFrame ตรง ๆ ได้ (ทดสอบ 9429 studs ไม่โดนดึงกลับ) = ไม่ต้อง Tween
-- ฮาคิเกราะ: Events.Armament:FireServer() สลับเปิด/ปิด / Character.Services.Haki 1 = เปิด, 0 = ปิด

local Systems = { }
local Aim, Skill, Boss, QueueLoader, Sea
local Pvp, Esp, Stats, Travel, Codes, Extra
local Dodge

local Game = { }
local Chest = ReplicatedStorage:WaitForChild("Chest")

function Game.Remote(Kind, Name)
    local Remotes = Chest:FindFirstChild("Remotes")
    local Folder = Remotes and Remotes:FindFirstChild(Kind)
    return Folder and Folder:FindFirstChild(Name)
end

-- Server-owned data (วัดมาเอง: quest/level/พิกัด) ไม่ฝังในสคริปต์เลย -> เว็บ inject แค่ URL สั้น
-- (getgenv slot "\0\0dl") ตอน serve. ตรงนี้ fetch /api/script-data ตอนเริ่ม (ต้อง launch+hwid สด),
-- ได้ JSON {valid,data=ciphertext} เข้ารหัสด้วย launch key เดียวกับ body -> ถอดด้วย beacon "\0\0rt"[1]
-- ด้วย cipher เดียวกับ lib/script-seal.ts encryptBody (Park-Miller keystream + base64 + ciphertext chaining).
-- peel body = ได้แค่ URL (launch หมดอายุใน 5 นาที) ต้องยิง fetch สด (server throttle/revoke/watermark ได้).
-- fetch พัง / launch หมดอายุ / ไม่มี beacon -> nil (ผู้เรียก fallback ตารางว่าง, ฟีเจอร์ที่ใช้ data ปิดไปเฉยๆ).
function Game.LoadData(Key)
    local Genv = (getgenv and getgenv()) or _G
    local Beacon = Genv[string.char(0, 0, 114, 116)]
    local Base = Genv[string.char(0, 0, 100, 108)]
    if type(Beacon) ~= "table" or type(Beacon[1]) ~= "number" or type(Base) ~= "string" then return nil end
    local Url = Base .. "&key=" .. Key
    local Request = (syn and syn.request) or (http and http.request) or http_request or request
    local Body
    for Try = 1, 3 do
        if Request then
            local Ok, Res = pcall(Request, { Url = Url, Method = "GET" })
            if Ok and type(Res) == "table" and type(Res.Body) == "string" and Res.Body ~= "" then Body = Res.Body break end
        end
        if not Body then
            local Ok, Res = pcall(function() return game:HttpGet(Url) end)
            if Ok and type(Res) == "string" and Res ~= "" then Body = Res break end
        end
        if Try < 3 then task.wait(Try) end
    end
    if not Body then return nil end
    local Ok, Result = pcall(function()
        local Decoded = HttpService:JSONDecode(Body)
        if type(Decoded) ~= "table" or type(Decoded.data) ~= "string" then return nil end
        local Enc = Decoded.data
        local A, M = 48271, 2147483647
        local S = Beacon[1] % M
        if S <= 0 then S = S + M - 1 end
        local Alpha = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
        local Lut = { }
        for I = 1, #Alpha do Lut[string.byte(Alpha, I)] = I - 1 end
        local Out, J, Bits, N, Prev = { }, 0, 0, 0, 0
        for I = 1, #Enc do
            local V = Lut[string.byte(Enc, I)]
            if V then
                Bits = Bits * 64 + V
                N = N + 6
                if N >= 8 then
                    N = N - 8
                    local P = 2 ^ N
                    local X = math.floor(Bits / P) % 256
                    Bits = Bits % P
                    S = (A * S) % M
                    J = J + 1
                    Out[J] = string.char((X - (S % 256) - Prev) % 256)
                    Prev = X
                end
            end
        end
        local Chunk = (loadstring or load)(table.concat(Out))
        if not Chunk then return nil end
        return Chunk()
    end)
    if Ok and type(Result) == "table" then return Result end
    return nil
end

function Game.Stat(Name)
    local Stats = LocalPlayer:FindFirstChild("PlayerStats")
    local Value = Stats and Stats:FindFirstChild(Name)
    return Value and Value.Value
end

function Game.Level()
    return tonumber(Game.Stat("lvl")) or 0
end

function Game.Character()
    local Character = LocalPlayer.Character
    local Root = Character and Character:FindFirstChild("HumanoidRootPart")
    local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
    if Root and Humanoid and Humanoid.Health > 0 then
        return Character, Root, Humanoid
    end
    return nil
end

-- กด Play หน้าจอเริ่มเกมเอง (ReplicatedFirst.LoadingScript: ปุ่ม Play = EtcFunction "EnterTheGame", เข้าเกมแล้ว
-- LocalPlayer มี attr Playing) - คลิกปุ่มจริงก่อน (หน้าโหลดปิดตัวเอง) / ไม่เจอปุ่มใน 8 วิ = ยิงคำสั่งตรง
function Game.AutoPlay()
    local Started = os.clock()
    while Alive() and not LocalPlayer:GetAttribute("Playing") and os.clock() - Started < 90 do
        local Button
        for _, Gui in ipairs(LocalPlayer.PlayerGui:GetDescendants()) do
            if Gui:IsA("GuiButton") and Gui.Name == "Play" and Gui.Visible then Button = Gui break end
        end
        local Clicked = false
        if Button and getconnections then
            for _, Connection in ipairs(getconnections(Button.MouseButton1Click)) do
                if pcall(function() Connection:Fire() end) then Clicked = true end
            end
        end
        if not Clicked and os.clock() - Started > 8 then
            local Remote = Game.Remote("Functions", "EtcFunction")
            if Remote then pcall(function() Remote:InvokeServer("EnterTheGame", { }) end) end
        end
        task.wait(2)
    end
end

Game.Cache = { }
-- measured 2026-12-09: QuestChains.Trials ran before Chest.Assets.Modules.Visuals replicated -> "Requested module
-- experienced an error while loading" for the rest of the server (Roblox caches the failure), and so does everything
-- that requires QuestChains (ChatDialogue, NPCTalk). Electro V3 sat idle: no plan, no hop. A clone is a fresh module
-- = loads now that its dependencies are there; the modules the game logged as failed get rebuilt first and their
-- clones wear the real name while a dependant loads (Game.Rebuilt = original -> required clone, kept unparented)
Game.Rebuilt, Game.RequireRetry = { }, { }

function Game.FailedModules()
    local List, Seen = { }, { }
    local Ok, History = pcall(function() return game:GetService("LogService"):GetLogHistory() end)
    for _, Entry in ipairs(Ok and History or { }) do
        local Text = tostring(Entry.message)
        if Entry.messageType == Enum.MessageType.MessageError and Text:find("^Requested module experienced an error while loading") then
            for Path in Text:gmatch("Script '([^']+)', Line") do
                local Node = game
                for Name in Path:gmatch("[^%.]+") do Node = Node and Node:FindFirstChild(Name) end
                if Node and Node:IsA("ModuleScript") and Node:IsDescendantOf(ReplicatedStorage) and not Seen[Node] then
                    Seen[Node] = true
                    table.insert(List, Node)
                end
            end
        end
    end
    return List
end

function Game.RequireClone(Module)
    local Swapped = { }
    for Original, Fresh in pairs(Game.Rebuilt) do
        if Original ~= Module and Original.Parent then
            table.insert(Swapped, { Original, Original.Name, Original.Parent })
            Fresh.Name, Fresh.Parent = Original.Name, Original.Parent
            Original.Name = Original.Name .. "_old"
        end
    end
    local Copy = Module:Clone()
    Copy.Name, Copy.Parent = Module.Name .. "_vk", Module.Parent
    local Ok, Result = pcall(require, Copy)
    Copy.Parent = nil
    for _, Each in ipairs(Swapped) do
        Game.Rebuilt[Each[1]].Parent = nil
        Each[1].Name = Each[2]
    end
    if Ok and type(Result) == "table" then
        Game.Rebuilt[Module] = Copy
        return Result
    end
    return nil
end

function Game.Require(Module)
    if not Module then return nil end
    if Game.Cache[Module] ~= nil then return Game.Cache[Module] end
    local Ok, Result = pcall(require, Module)
    if not (Ok and type(Result) == "table") and Module:IsA("ModuleScript") and Module.Parent
        and os.clock() - (Game.RequireRetry[Module] or -1e9) > 10 then
        Game.RequireRetry[Module] = os.clock()
        for _, Failed in ipairs(Game.FailedModules()) do
            if Failed ~= Module and not Game.Rebuilt[Failed] and not Failed:IsDescendantOf(Module) and pcall(require, Failed) == false then
                Game.RequireClone(Failed)
            end
        end
        Result = Game.RequireClone(Module)
        Ok = Result ~= nil
    end
    if Ok and type(Result) == "table" then
        Game.Cache[Module] = Result
        return Result
    end
    return nil
end

-- Call game skill code at LocalScript identity (2). Windows executors (Potassium etc.) run at identity 8, where the
-- game's skill modules hit "Cannot require a non-RobloxScript module from a RobloxScript" halfway through -
-- after _G.Cooldowns[...] = true is set, so the key stays on cooldown forever. Identity is restored afterwards.
function Game.Call(Fn, ...)
    if type(Fn) ~= "function" then return false, "not a function" end
    local Old = getthreadidentity and select(2, pcall(getthreadidentity))
    local Swap = setthreadidentity and type(Old) == "number" and Old ~= 2
    if Swap then pcall(setthreadidentity, 2) end
    local Result = table.pack(pcall(Fn, ...))
    if Swap then pcall(setthreadidentity, Old) end
    return table.unpack(Result, 1, Result.n)
end

function Game.Module(Name)
    local Modules = Chest:FindFirstChild("Modules")
    return Game.Require(Modules and Modules:FindFirstChild(Name))
end

function Game.Format(Number)
    Number = tonumber(Number) or 0
    local Units = { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }
    for _, Unit in ipairs(Units) do
        if math.abs(Number) >= Unit[1] then return string.format("%.2f%s", Number / Unit[1], Unit[2]) end
    end
    return tostring(math.floor(Number))
end

---- Level table, like Haze Sea's LevelConfig (user 2026-11-22) ----
--
-- Collected live in all three seas on 2026-11-22: every quest of an NPC in the world, every spot stood on (mob spawned
-- there; Magician on a second look), every quest up to Lv. 5214 taken by name.
-- [sea] = quest givers { Npc, NPC position, { Level, Amount, Quest, Mob, where the mob spawns }, ... }
-- Amount 1 = boss / no position = raid boss: only farmed while it is up.
-- A quest the game adds later is appended at runtime (Game.QuestList), the table does not have to be edited for it.
Game.SeaPlaces = { [4520749081] = 1, [6381829480] = 2, [15759515082] = 3 }
Game.LevelConfig = Game.LoadData("lc") or { }   -- วัดมาเอง: ย้ายขึ้น server (เว็บ inject ต่อ launch), ดู Game.LoadData / lib/script-data

Game.ByQuest, Game.Givers = { }, { }
Game.Levels = { }
for Index, Groups in ipairs(Game.LevelConfig) do
    local Entries = { }
    Game.Givers[Index] = { }
    for _, Group in ipairs(Groups) do
        Game.Givers[Index][Group[1]] = Group[2]
        for Slot = 3, #Group do
            local Row = Group[Slot]
            local Entry = { Level = Row[1], Amount = Row[2], Boss = Row[2] == 1, Name = Row[3], Mob = Row[4],
                Pos = Row[5], Raid = Row[5] == nil, Npc = Group[1], Sea = Index }
            table.insert(Entries, Entry)
            Game.ByQuest[Entry.Name] = Entry
        end
    end
    Game.Levels[Index] = Entries
end

function Game.SeaIndex()
    local Index = Game.SeaPlaces[game.PlaceId]
    if Index then return Index end
    -- another place id (the game's testing places): the sea whose first quest giver stands in this world
    local AllNPC = workspace:FindFirstChild("AllNPC")
    if not AllNPC then return nil end
    for Each, Groups in ipairs(Game.LevelConfig) do
        if AllNPC:FindFirstChild(Groups[1][1]) then return Each end
    end
    return nil
end

-- kill quests the game itself offers here (ChatDialogue of the NPCs in the world + QuestManager)
function Game.GameQuests()
    local Manager, Dialogue = Game.Module("QuestManager"), Game.Module("ChatDialogue")
    local AllNPC = workspace:FindFirstChild("AllNPC")
    if not (Manager and Dialogue and AllNPC) then return nil end

    local Found, Visited = { }, { }
    local function Walk(Node, Npc, Depth)
        if Depth > 12 or Visited[Node] then return end
        Visited[Node] = true
        for Key, Value in pairs(Node) do
            if Key == "QuestName" and type(Value) == "string" then
                local Data = Manager[Value]
                if not Found[Value] and type(Data) == "table" and type(Data.Mob) == "string" and tonumber(Data.Level)
                    and not Data.DailyQuest and Value:sub(1, 5) == "Kill " then
                    local Amount = tonumber(Data.Ammount) or 1
                    Found[Value] = { Name = Value, Npc = Npc, Mob = Data.Mob, Level = tonumber(Data.Level),
                        Amount = Amount, Boss = Amount == 1 }
                end
            elseif type(Value) == "table" then
                Walk(Value, Npc, Depth + 1)
            end
        end
    end
    for Npc, Node in pairs(Dialogue) do
        if type(Node) == "table" and AllNPC:FindFirstChild(tostring(Npc)) then Walk(Node, tostring(Npc), 0) end
    end
    return next(Found) and Found or nil
end

-- Entries of this sea, highest level first: the table, corrected / extended by what the game offers today.
-- The game's modules not readable = the table alone (asked again every 10s).
function Game.QuestList()
    if Game.List then return Game.List end
    if Game.ListDraft and os.clock() - Game.ListAt < 10 then return Game.ListDraft end

    local Ok, Live = pcall(Game.GameQuests)
    if not Ok then Live = nil end
    local List, Known = { }, { }
    local Index = Game.SeaIndex()
    for _, Entry in ipairs(Index and Game.Levels[Index] or { }) do
        Known[Entry.Name] = true
        local Now = Live and Live[Entry.Name]
        if Now then
            -- moved level / renamed mob in a game update = the game is right, the position still helps
            Entry.Level, Entry.Amount, Entry.Boss, Entry.Npc = Now.Level, Now.Amount, Now.Boss, Now.Npc
            if Entry.Mob ~= Now.Mob then Entry.Mob, Entry.Pos, Entry.Raid = Now.Mob, nil, false end
        end
        table.insert(List, Entry)
    end
    for Name, Now in pairs(Live or { }) do
        if not Known[Name] then table.insert(List, Now) end
    end
    table.sort(List, function(A, B)
        if A.Level ~= B.Level then return A.Level > B.Level end
        return A.Amount < B.Amount
    end)
    if Live and #List > 0 then Game.List = List else Game.ListDraft, Game.ListAt = List, os.clock() end
    return List
end

function Game.QuestData(Name)
    local Manager = Game.Module("QuestManager")
    local Data = Manager and Manager[Name]
    if type(Data) == "table" then return Data end
    local Entry = Game.ByQuest[Name]
    return Entry and { Mob = Entry.Mob, Level = Entry.Level, Ammount = Entry.Amount } or nil
end

function Game.NpcPosition(Name)
    if not Name then return nil end
    local AllNPC = workspace:FindFirstChild("AllNPC")
    local Npc = AllNPC and AllNPC:FindFirstChild(Name)
    if Npc and Npc:IsA("BasePart") then return Npc.Position end
    if Npc and Npc:IsA("Model") then return Npc:GetPivot().Position end
    local Index = Game.SeaIndex()
    local Givers = Index and Game.Givers[Index]
    return Givers and Givers[Name] or nil
end

function Game.MobFolders()
    local Monster = workspace:FindFirstChild("Monster")
    if not Monster then return { } end
    local List = { }
    for _, Name in ipairs({ "Mon", "Boss" }) do
        local Folder = Monster:FindFirstChild(Name)
        if Folder then table.insert(List, Folder) end
    end
    return List
end

-- Humanoid ไม่บังคับ (เรือ / บอสทะเลบางตัว) - มี Humanoid ต้องเลือดยังไม่หมด
function Game.MobRoot(Model)
    if not (Model and Model.Parent) then return nil end
    local Humanoid = Model:FindFirstChildOfClass("Humanoid")
    if Humanoid and Humanoid.Health <= 0 then return nil end
    local Root = Model:FindFirstChild("HumanoidRootPart") or (Model:IsA("Model") and Model.PrimaryPart)
    if not (Root and (Humanoid or Model:IsA("Model"))) then return nil end
    -- Hydra: HumanoidRootPart ขนาด 0 ห่างตัวจริง ~160 studs (วัดสด 2026-11-15) -> ตีที่ Body แทน
    local Body = Model:FindFirstChild("Body")
    if Body and Body:IsA("BasePart") and Root.Size.Magnitude < 2 then Root = Body end
    return Root, Humanoid
end

-- จุดเกิดของมอนแต่ละชื่อ (ตำแหน่งแรกที่เห็นตอนยังมีชีวิต) - ไว้ลอยรอตอนมอนตายหมด
-- server เกิดมอนเฉพาะตอนมีผู้เล่นอยู่ใกล้ (วัดสด 2026-11-14: Dead Troupe Captain ไม่มีในแมพเลยจนเข้าไปใกล้ ห่าง NPC
-- เควส ~800) -> ต้องรู้จุดเกิดก่อน: ที่ไม่ใช่มอนเควส (Second Sea) + ที่เห็นเองจำลงไฟล์ (Valkyrie Hub/KL_Spawns.json)
-- quest mobs = Game.LevelConfig, it wins over the file (a saved first sighting can be a mob that was being chased away)
Game.Spawns = { }
Game.SpawnFile = "Valkyrie Hub/KL_Spawns.json"
Game.SeedSpawns = {
    ["Bushido Ape [Lv. 5000]"] = Vector3.new(5110, 401, 8820),
    ["Bandit Boss Tier 4"] = Vector3.new(-5804, 87, 886),
    ["Bandit Boss Tier 5"] = Vector3.new(-4484, 59, 1901),
    ["Bandit Boss Tier 7"] = Vector3.new(9657, 72, -4652),
    ["Bandit Minion Tier 4"] = Vector3.new(-5790, 87, 926),
    ["Bandit Minion Tier 5"] = Vector3.new(-4503, 57, 1936),
    ["Bandit Minion Tier 7"] = Vector3.new(9675, 72, -4618),
    ["Dark Beard [Lv. 3475]"] = Vector3.new(-10274, 99, -4990),
    ["Fishman Boss Tier 1"] = Vector3.new(-5271, 100, 132),
    ["Fishman Boss Tier 2"] = Vector3.new(-4418, 99, -405),
    ["Fishman Boss Tier 3"] = Vector3.new(118, 57, -2424),
    ["Fishman Minion Tier 1"] = Vector3.new(-5273, 100, 138),
    ["Fishman Minion Tier 2"] = Vector3.new(-4370, 99, -415),
    ["Fishman Minion Tier 3"] = Vector3.new(155, 57, -2454),
    ["King Samurai [Lv. 3500]"] = Vector3.new(-5808, 362, 76),
}

function Game.LoadSpawns()
    for Name, Position in pairs(Game.SeedSpawns) do Game.Spawns[Name] = Position end
    pcall(function()
        if not (isfile and isfile(Game.SpawnFile)) then return end
        local Data = HttpService:JSONDecode(readfile(Game.SpawnFile))
        for Name, Each in pairs(Data) do
            if type(Each) == "table" and tonumber(Each[1]) and tonumber(Each[2]) and tonumber(Each[3]) then
                Game.Spawns[Name] = Vector3.new(Each[1], Each[2], Each[3])
            end
        end
    end)
    for _, Entries in ipairs(Game.Levels) do
        for _, Entry in ipairs(Entries) do
            if Entry.Pos then Game.Spawns[Entry.Mob] = Entry.Pos end
        end
    end
end

function Game.MarkSpawn(Name, Position)
    if Game.Spawns[Name] then return end
    Game.Spawns[Name] = Position
    Game.SpawnsDirty = true
end

-- เขียนไฟล์อย่างมาก 10 วิครั้ง ตอนมีจุดใหม่
function Game.SaveSpawns()
    if not (Game.SpawnsDirty and writefile) or os.clock() - (Game.SpawnsSaved or -1e9) < 10 then return end
    Game.SpawnsDirty, Game.SpawnsSaved = false, os.clock()
    local Data = { }
    for Name, Position in pairs(Game.Spawns) do
        Data[Name] = { math.floor(Position.X + 0.5), math.floor(Position.Y + 0.5), math.floor(Position.Z + 0.5) }
    end
    pcall(function() writefile(Game.SpawnFile, HttpService:JSONEncode(Data)) end)
end
Game.LoadSpawns()

-- ถามตำแหน่งมอนจากเกมเอง (ตัวเดียวกับลูกศรนำทางเควสของเกม: EtcFunction "GetEntityLocation") - ตัวละชื่อ 1 ครั้ง / 10 วิ
Game.LocateAt = { }
function Game.EntityLocation(Name)
    if os.clock() - (Game.LocateAt[Name] or -1e9) < 10 then return nil end
    Game.LocateAt[Name] = os.clock()
    local Remote = Game.Remote("Functions", "EtcFunction")
    if not Remote then return nil end
    local Ok, Result = pcall(function() return Remote:InvokeServer("GetEntityLocation", { EntityName = Name }) end)
    if not Ok then return nil end
    if typeof(Result) == "Vector3" then return Result end
    if typeof(Result) == "CFrame" then return Result.Position end
    return nil
end

-- Names = { [ชื่อมอน] = true } -> ตัวที่ใกล้ที่สุดที่ยังไม่ตาย
function Game.FindMob(Names, From, Folders)
    local Best, BestDistance = nil, nil
    for _, Folder in ipairs(Folders or Game.MobFolders()) do
        for _, Model in ipairs(Folder:GetChildren()) do
            local Root = Game.MobRoot(Model)
            if Root then
                Game.MarkSpawn(Model.Name, Root.Position)
                if Names[Model.Name] then
                    local Distance = From and (Root.Position - From).Magnitude or 0
                    if not BestDistance or Distance < BestDistance then
                        Best, BestDistance = Model, Distance
                    end
                end
            end
        end
    end
    return Best
end

-- Every living mob with one of these names within Radius of Origin: { Model, Root, Health, Full }
function Game.FindMobs(Names, Origin, Radius, Folders)
    local List = { }
    for _, Folder in ipairs(Folders or Game.MobFolders()) do
        for _, Model in ipairs(Folder:GetChildren()) do
            if Names[Model.Name] then
                local Root, Humanoid = Game.MobRoot(Model)
                if Root and (Root.Position - Origin).Magnitude <= Radius then
                    local Health = Humanoid and Humanoid.Health or 0
                    table.insert(List, { Model = Model, Root = Root, Health = Health,
                        Full = Humanoid ~= nil and Health >= Humanoid.MaxHealth - 0.5 })
                end
            end
        end
    end
    return List
end

function Game.MobLevel(Name)
    return tonumber(tostring(Name):match("%[Lv%.%s*(%d+)%]")) or 0
end

-- ชื่อมอน/บอสทั้งหมดที่เคยเห็น (ในแมพ + มอนของเควสในทะเลนี้ + ที่เลือกไว้) เรียงตามเลเวล
-- สะสมไว้ ไม่ลบ = บอสที่ตายไปแล้วยังอยู่ในรายการ (ค่าที่เลือกไว้ไม่หลุด)
Game.KnownMobs = { }
function Game.MobNames()
    local Set, List = Game.KnownMobs, { }
    for _, Folder in ipairs(Game.MobFolders()) do
        for _, Model in ipairs(Folder:GetChildren()) do
            if Model:FindFirstChildOfClass("Humanoid") then Set[Model.Name] = true end
        end
    end
    for _, Quest in ipairs(Game.QuestList()) do Set[Quest.Mob] = true end
    for _, Name in ipairs(Config().FarmMobs or { }) do Set[Name] = true end
    for Name in pairs(Set) do table.insert(List, Name) end
    table.sort(List, function(A, B)
        local LA, LB = Game.MobLevel(A), Game.MobLevel(B)
        if LA ~= LB then return LA < LB end
        return A < B
    end)
    return List
end

---- อาวุธ ----

-- ประเภทอาวุธ -> (ค่าใน PlayerStats ที่เก็บชื่ออาวุธ, ค่าสเตตัสของประเภทนั้น)
Game.Weapons = {
    Fruit = { "DFName", "DF" },
    Melee = { "FightingStyle", "Melee" },
    Sword = { "SwordName", "sword" },
}

function Game.HasTool(Name)
    if type(Name) ~= "string" or Name == "" or Name == "None" then return false end
    local Character = LocalPlayer.Character
    local Backpack = LocalPlayer:FindFirstChild("Backpack")
    local Tool = (Character and Character:FindFirstChild(Name)) or (Backpack and Backpack:FindFirstChild(Name))
    return Tool ~= nil and Tool:IsA("Tool")
end

-- ชื่ออาวุธที่จะใช้ตี: Auto = ประเภทที่สเตตัสสูงสุด (ที่มีอาวุธอยู่จริง)
function Game.WeaponName()
    local Kind = (Game.WeaponKindUntil and os.clock() < Game.WeaponKindUntil and Game.WeaponKind) or Config().FarmWeapon or "Auto"
    local Pair = Game.Weapons[Kind]
    if Pair then
        local Name = Game.Stat(Pair[1])
        return Game.HasTool(Name) and Name or nil
    end
    local Best, BestStat = nil, -1
    for _, Each in pairs(Game.Weapons) do
        local Name = Game.Stat(Each[1])
        local Stat = tonumber(Game.Stat(Each[2])) or 0
        if Game.HasTool(Name) and Stat > BestStat then
            Best, BestStat = Name, Stat
        end
    end
    return Best
end

function Game.Equip(Name)
    local Character, _, Humanoid = Game.Character()
    if not (Character and Name) then return nil end
    local Held = Character:FindFirstChild(Name)
    if Held and Held:IsA("Tool") then return Held end
    local Backpack = LocalPlayer:FindFirstChild("Backpack")
    local Tool = Backpack and Backpack:FindFirstChild(Name)
    if Tool and Tool:IsA("Tool") then
        pcall(function() Humanoid:EquipTool(Tool) end)
        return Tool
    end
    return nil
end

-- โฟลเดอร์ client ของอาวุธ, prefix คูลดาวน์ (_G.Cooldowns.SWZ ฯลฯ), โฟลเดอร์ SkillData, สเตตัสที่ใช้
Game.SkillFolders = {
    { "FruitSkills", "DF", "Fruits", "DF" },
    { "SwordSkills", "SW", "Swords", "sword" },
    { "FightingStyleSkills", "FS", "Styles", "Melee" },
}

function Game.SkillModule(Name)
    local Scripts = LocalPlayer:FindFirstChild("PlayerScripts")
    local Services = Scripts and Scripts:FindFirstChild("Services")
    local Handler = Services and Services:FindFirstChild("ClientSkillHandler")
    if not Handler then return nil end
    for _, Each in ipairs(Game.SkillFolders) do
        local Holder = Handler:FindFirstChild(Each[1])
        local Module = Holder and Holder:FindFirstChild(Name .. "_Client")
        if Module then return Game.Require(Module), Each end
    end
    return nil
end

-- ข้อมูลสกิล (ZRequire = สเตตัสขั้นต่ำ) Chest.Modules.SkillData.<Fruits|Swords|Styles>[ชื่อ .. "_Data"]
function Game.SkillData(Name, Each)
    local Modules = Chest:FindFirstChild("Modules")
    local Data = Modules and Modules:FindFirstChild("SkillData")
    local Folder = Data and Data:FindFirstChild(Each[3])
    return Game.Require(Folder and Folder:FindFirstChild(Name .. "_Data"))
end

-- ลูปพื้นฐาน: Key = ชื่อ config ที่เปิด/ปิด, Step = ทำหนึ่งรอบ, Delay = วิระหว่างรอบ
task.spawn(Game.AutoPlay)

local function Loop(Name, Key, Delay, Step)
    local System = { Running = false }
    function System.Start()
        if System.Running then return end
        System.Running = true
        task.spawn(function()
            while Alive() and Config()[Key] do
                local Ok, Err = pcall(Step)
                if not Ok then warn("[ValkyrieHub] " .. Name .. ": " .. tostring(Err)) end
                local Until = os.clock() + Delay
                while Alive() and Config()[Key] and os.clock() < Until do task.wait(0.25) end
            end
            System.Running = false
        end)
    end
    Systems[Name] = System
    return System
end

-- every page made here in tab order (user 2026-12-09: group pages by what they do, AA-style); sections further down
-- attach to these. Inside a section: main toggle -> option toggles -> dropdowns / textboxes -> sliders -> buttons,
-- a line only between two blocks, none under the last item
Pages = { }
local function NewPage(Key, Name, Icon) Pages[Key] = Window:Page({ Name = Name, Icon = Icon, Columns = 2 }) end
Window:Category("Farm")
NewPage("Farm", "Auto Farm", "activity")
NewPage("Boss", "Auto Boss", "skull")
NewPage("SeaEvent", "Sea Event", "waves")
NewPage("Dungeon", "Personal Dungeon", "castle")
NewPage("Items", "Items", "diamond-plus")
NewPage("Quests", "Quests", "scroll-text")
NewPage("Halloween", "Halloween", "ghost")
NewPage("Settings", "Farm Settings", "sliders-horizontal")
NewPage("Priority", "Priority", "list-ordered")
Window:Category("Character")
NewPage("Upgrade", "Upgrade", "hammer")
NewPage("Fruits", "Fruits", "apple")
NewPage("Player", "Player", "person-standing")
Window:Category("PvP")
NewPage("Pvp", "PvP", "crosshair")
NewPage("Esp", "ESP", "eye")
Window:Category("World")
NewPage("Travel", "Travel", "map")
NewPage("Visuals", "Visuals", "sparkles")
NewPage("Server", "Server", "server")
Window:Category("Extra")
NewPage("Rewards", "Rewards", "gift")
NewPage("Shop", "Shop", "store")
NewPage("Fishing", "Fishing", "fish")
NewPage("Webhook", "Webhook", "webhook")
NewPage("Website", "Website", "globe")
Window:Category("Settings")
NewPage("Config", "Configuration", "settings")

local MainPage = Pages.Farm
local DungeonPage = Pages.Dungeon

---- Farm ----
--
-- เธรดเดียวเลือกเป้า (Farm.Step ทุก 0.2 วิ) / Heartbeat ตรึงตัวเหนือเป้า (วาร์ปตรง) / อีกเธรดตี M1 ตาม Attack Delay
-- Auto Farm Level: เควสเลเวลสูงสุดที่รับได้ในทะเลนี้ - เควสบอสเฉพาะตอนบอสเกิดอยู่ ไม่งั้นเควสมอนก่อนหน้านั้น
--   เควสที่ถืออยู่ดีกว่าหรือเท่ากัน / ฆ่าไปบ้างแล้ว / เควสรายวัน = ทำต่อ
--   เควสบอสที่บอสไม่อยู่ / เควสเลเวลต่ำกว่าที่ยังไม่เริ่ม = ยกเลิกแล้วรับใหม่
local Farm = {
    Running = false,
    Target = nil,
    Hover = nil,
    LastTake = 0,
    Plan = nil,
}
Systems.Farm = Farm

-- Silent Aim (สกิล): เกมเล็งจาก _G.MouseHit ของ game env (ยิง ray จากกล้องผ่านเมาส์ทุกเฟรม) + server ถามเมาส์ผ่าน
-- Functions.GetMouse / GetMouseMobile ({ Hit = CFrame, Hit2 = Vector3 }) และ GetMTarget (CFrame, Part)
-- ตอนฟาร์มมีเป้า: ยิง Raycast จากตัวเราไปหาเป้า (ชนเฉพาะโมเดลเป้า) -> จุดที่ชน = ตำแหน่งเมาส์ที่ทุกช่องทางตอบกลับ
-- _G ของเกม: เอา MouseHit ออกจากตารางจริงแล้วตั้ง metatable (เกมเขียนทุกเฟรม -> __newindex เก็บค่าจริงไว้)
Aim = {
    Point = nil,
    Part = nil,
    Hooked = false,
    Old = { },
}
Systems.Aim = { Stop = function() Aim.Unhook() end }

function Aim.Update(Root, TargetRoot)
    if not TargetRoot then
        Aim.Point, Aim.Part = nil, nil
        return
    end
    local Position = TargetRoot.Position
    local Direction = Position - Root.Position
    if Direction.Magnitude > 0.1 then
        local Params = RaycastParams.new()
        Params.FilterType = Enum.RaycastFilterType.Include
        Params.FilterDescendantsInstances = { TargetRoot.Parent }
        local Result = workspace:Raycast(Root.Position, Direction.Unit * (Direction.Magnitude + 10), Params)
        if Result then Position = Result.Position end
    end
    Aim.Point, Aim.Part = CFrame.new(Position), TargetRoot
end

function Aim.Get()
    if Aim.Hooked and Aim.Point and Config().SilentAim and Farm.Running then
        return Aim.Point, Aim.Part
    end
    -- Skill Aimbot (PvP): สกิลที่กดเองตอนไม่มีเป้าฟาร์ม -> ผู้เล่นที่เล็งอยู่
    if Aim.Hooked and Pvp and Pvp.AimPoint and Config().PlayerAim then
        return Pvp.AimPoint, Pvp.AimPart
    end
    return nil
end

function Aim.Hook()
    if Aim.Hooked or not (getrenv and getcallbackvalue) then return end
    local Env = getrenv()
    local G = Env and Env._G
    if type(G) ~= "table" then return end
    local Previous = getmetatable(G)
    if Previous ~= nil and type(Previous) ~= "table" then return end

    Aim.G = G
    Aim.Previous = Previous
    Aim.Real = rawget(G, "MouseHit")
    rawset(G, "MouseHit", nil)
    setmetatable(G, {
        __index = function(_, Key)
            if Key == "MouseHit" then
                local Point = Aim.Get()
                if Point then return Point end
                if Aim.Real ~= nil then return Aim.Real end
            end
            if Previous and Previous.__index then
                return type(Previous.__index) == "function" and Previous.__index(_, Key) or Previous.__index[Key]
            end
            return nil
        end,
        __newindex = function(Table, Key, Value)
            if Key == "MouseHit" then
                Aim.Real = Value
            else
                if Previous and Previous.__newindex then
                    if type(Previous.__newindex) == "function" then Previous.__newindex(Table, Key, Value)
                    else Previous.__newindex[Key] = Value end
                else rawset(Table, Key, Value) end
            end
        end,
    })

    for _, Name in ipairs({ "GetMouse", "GetMouseMobile", "GetMTarget" }) do
        local Remote = Game.Remote("Functions", Name)
        local Ok, Old = pcall(getcallbackvalue, Remote, "OnClientInvoke")
        if Remote and Ok and type(Old) == "function" then
            Aim.Old[Name] = { Remote, Old }
            Remote.OnClientInvoke = function(...)
                local Point, Part = Aim.Get()
                if Point then
                    if Name == "GetMTarget" then return Point, Part end
                    return { Hit = Point, Hit2 = Point.Position }
                end
                return Old(...)
            end
        end
    end
    Aim.Hooked = true
end

function Aim.Unhook()
    if not Aim.Hooked then return end
    Aim.Hooked = false
    if Aim.G then
        pcall(setmetatable, Aim.G, Aim.Previous)
        rawset(Aim.G, "MouseHit", Aim.Real)
    end
    for Name, Pair in pairs(Aim.Old) do
        pcall(function() Pair[1].OnClientInvoke = Pair[2] end)
        Aim.Old[Name] = nil
    end
end

-- Auto Skill: กดสกิลที่เลือกของอาวุธฟาร์มตอนคูลดาวน์หมด - module[Key]() = กด, module.Deactive(Key) = ปล่อย
-- (สกิลกดค้าง เช่น Katana Z ยิงตอนปล่อย) / ข้ามสกิลที่สเตตัสไม่ถึงหรือติดคูลดาวน์ (_G.Cooldowns[prefix .. Key])
Skill = { Casting = false, Keys = { "Z", "X", "C", "V", "B", "E" }, Side = false, SideDistance = 10 }

-- user 2026-11-29: cast from the target's side like Haze Sea (level with it, facing it), not from above / below
function Skill.SidePoint(TargetRoot)
    local Right = TargetRoot.CFrame.RightVector
    Right = Vector3.new(Right.X, 0, Right.Z)
    if Right.Magnitude < 0.01 then Right = Vector3.new(1, 0, 0) end
    -- a plan may cast from further out (dungeon: 30 = 6.8k/s vs 7k/s at 10, out of most melee)
    local Distance = Farm.Plan and Farm.Plan.SideDistance or Skill.SideDistance
    return TargetRoot.Position + Right.Unit * Distance
end

-- each key has its own hold (user 2026-11-22) / never set = the old one-for-all value, so saved configs keep working
function Skill.HoldOf(Key)
    local Holds = Config().SkillHolds
    local Own = type(Holds) == "table" and tonumber(Holds[Key])
    return math.clamp(Own or tonumber(Config().SkillHold) or 0.1, 0, 3)
end


function Skill.Cooldown(Key)
    local Env = getrenv and getrenv()
    local G = Env and Env._G
    local Cooldowns = type(G) == "table" and rawget(G, "Cooldowns")
    return type(Cooldowns) == "table" and Cooldowns[Key] ~= nil
end

-- M1 ตั้งสถานะ Doing ค้างไว้ช่วงหนึ่ง (สกิลเช็ค _G.CheckDoingClient แล้วไม่ทำงาน) -> หยุด M1 แล้วรอหลุดก่อนกด
-- Measured 2026-11-30 (Electro): TotalDoing (client) lasts the whole skill (Z 1.64s) and the server refuses any other
-- skill - same or another weapon - until then; removing TotalDoing early = the skill is refused but its client
-- cooldown still runs (wasted). Stun (server, our own M1 hits / mob hits) also makes the module return.
-- -> wait both out, every frame, up to 3s (1.5s was shorter than a Z).
function Skill.WaitIdle()
    local Env = getrenv and getrenv()
    local G = Env and Env._G
    local Check = type(G) == "table" and rawget(G, "CheckDoingClient")
    if type(Check) ~= "function" then return end
    local Stun = rawget(G, "CheckStunClient")
    local Until = os.clock() + 3
    while os.clock() < Until do
        local Ok, Doing = pcall(Check, LocalPlayer)
        local StunOk, Stunned = false, false
        if type(Stun) == "function" then StunOk, Stunned = pcall(Stun, LocalPlayer) end
        if not (Ok and Doing) and not (StunOk and Stunned) then return end
        RunService.Heartbeat:Wait()
    end
end

-- ปุ่มแปลงร่างของผลไม้ (วัดจากโค้ดสกิลของเกม 2026-11-15): กดตอนอยู่ในร่าง = กลับร่างเดิม
-- Form = ลูกใน Character ตอนอยู่ในร่าง / Auto Skill ข้ามปุ่มนี้เสมอ - แปลงร่างแยกเป็น Auto Transform (ผู้ใช้ 2026-11-15)
Skill.Transforms = {
    DragonDragon = { Key = "V", Form = "Dragon" },
    DragonOldDragonOld = { Key = "V", Form = "Dragon" },
    ErebusErebus = { Key = "V", Form = "Erebus_KL" },
    BuddhaBuddha = { Key = "V", Form = "Buddha" },
    LeopardLeopard = { Key = "V", Form = "Leopard" },
    WolfWolf = { Key = "V", Form = "Wolf" },
    GiraffeGiraffe = { Key = "V", Form = "Giraffe" },
    SpinoSpino = { Key = "V", Form = "Spinosaurus" },
    AlloAllo = { Key = "V", Form = "Allosaurus" },
    BrachioBrachio = { Key = "V", Form = "Brachiosaurus" },
    MammothMammoth = { Key = "V", Form = "MammothModel" },
    ToyToy = { Key = "V", Form = "ToyTrex" },
    VenomVenom = { Key = "B", Form = "DemonForm" },
}

-- ปลดร่างก่อนเปิดหีบเสมอ (ผู้ใช้ 2026-11-15): อยู่ในร่าง = กดปุ่มแปลงซ้ำ (ทุก 1.5 วิ) / คืน true = ยังอยู่ในร่าง รอก่อน
function Skill.Untransform()
    local Character = Game.Character()
    if not Character then return false end
    -- ร่างชื่อซ้ำกันได้ (Dragon / DragonOld = "Dragon") -> ต้องเป็นผลที่เราถืออยู่จริง
    for Fruit, Info in pairs(Skill.Transforms) do
        local Owned = Character:FindFirstChild(Fruit) or LocalPlayer.Backpack:FindFirstChild(Fruit)
        if Owned and Character:FindFirstChild(Info.Form) then
            if not Skill.Casting and os.clock() - (Skill.UntransformAt or -1e9) > 1.5 then
                Skill.UntransformAt = os.clock()
                local Module, Each = Game.SkillModule(Fruit)
                if Module and type(Module[Info.Key]) == "function" and Game.Equip(Fruit) then
                    task.spawn(Skill.Cast, Module, Info.Key, 0.1, Each[2] .. Info.Key)
                end
            end
            return true
        end
    end
    return false
end

-- กดสกิลหนึ่งปุ่ม (กด -> ค้าง Hold วิ -> ปล่อย) / Cooldown = ชื่อคูลดาวน์ (เช่น "DFZ")
-- โค้ดเกม error กลางทาง = task ที่ปล่อยคูลดาวน์ไม่ได้รัน -> ปล่อยเองกันปุ่มนี้ติดคูลดาวน์ถาวร
function Skill.Cast(Module, Key, Hold, Cooldown)
    Skill.Casting = true
    Skill.Beat = os.clock() -- six long holds in a row outlast the 30s "skill loop stalled" check
    Skill.WaitIdle()
    -- never hold through a combo dodge: it would lift us 90 up and the charged skill releases from there
    while Alive() and Farm.Running and os.clock() < Farm.Combo.Until do task.wait(0.05) end
    -- to the side first, one frame to land there, then cast
    Skill.Side = true
    pcall(Farm.Pin, 0)
    task.wait()
    task.spawn(function()
        local Ok, Err = Game.Call(Module[Key])
        if Ok or not Cooldown then return end
        local Env = getrenv and getrenv()
        local Cooldowns = Env and type(Env._G) == "table" and rawget(Env._G, "Cooldowns")
        if type(Cooldowns) == "table" then Cooldowns[Cooldown] = nil end
        warn("[ValkyrieHub] Skill " .. Cooldown .. ": " .. tostring(Err))
    end)
    task.wait(Hold)
    if type(Module.Deactive) == "function" then Game.Call(Module.Deactive, Key) end
    -- no rest after the release (user 2026-11-30 "กดสลับแล้วใช้เลย"): the next cast waits the skill out in WaitIdle
    -- and may swap weapons meanwhile (a swap after the release does not cut the skill: Electro Z kept all 15 ticks)
    Skill.Casting = false
    Skill.SideUntil = os.clock() + 0.35
    task.delay(0.35, function()
        if not Skill.Casting and os.clock() >= (Skill.SideUntil or 0) then Skill.Side = false end
    end)
end

-- Auto Transform: ถือผลไม้ที่แปลงร่างได้ + ยังไม่อยู่ในร่าง + มีเป้าใกล้ ๆ = กดปุ่มแปลง (ไม่กดซ้ำตอนอยู่ในร่าง)
function Skill.TransformStep()
    if not Config().AutoTransform then return end
    local Character, Root = Game.Character()
    local TargetRoot = Farm.Target and Game.MobRoot(Farm.Target)
    if not (Character and Root and TargetRoot) then return end
    if (TargetRoot.Position - Root.Position).Magnitude > (Farm.Reach or 40) + 20 then return end
    for Fruit, Info in pairs(Skill.Transforms) do
        if Character:FindFirstChild(Fruit) or LocalPlayer.Backpack:FindFirstChild(Fruit) then
            if Character:FindFirstChild(Info.Form) then return end
            local Module, Each = Game.SkillModule(Fruit)
            if not (Module and type(Module[Info.Key]) == "function") or Skill.Cooldown(Each[2] .. Info.Key) then return end
            local Data = Game.SkillData(Fruit, Each)
            local Need = Data and tonumber(Data[Info.Key .. "Require"])
            if (tonumber(Game.Stat(Each[4])) or 0) < (Need or 0) or not Game.Equip(Fruit) then return end
            Skill.Cast(Module, Info.Key, 0.1, Each[2] .. Info.Key)
            return
        end
    end
end

-- Undo what a crashed cast leaves behind (older build / identity-8 executor, measured on Potassium 2026-11-21):
-- _G.InstanceDoingClient parents Character.TotalDoing and then requires a module, so a crash leaves the folder in
-- place and _G.Cooldowns[key] set - game skills then return silently forever. Clear either once it outlives any real cast.
-- _G.Cooldowns is a proxy (values live in its metatable, pairs() is empty) - always go through normal indexing.
Skill.Seen = { }
function Skill.Recover()
    local Now = os.clock()
    local Character = Game.Character()
    local Doing = Character and Character:FindFirstChild("TotalDoing")
    if Doing and not Skill.Casting then
        if Skill.Seen.Doing ~= Doing then Skill.Seen.Doing, Skill.Seen.DoingAt = Doing, Now end
        if Now - Skill.Seen.DoingAt > 12 then
            pcall(Doing.Destroy, Doing)
            Skill.Seen.Doing = nil
        end
    elseif not Doing then
        Skill.Seen.Doing = nil
    end

    local Env = getrenv and getrenv()
    local G = Env and Env._G
    local Cooldowns = type(G) == "table" and rawget(G, "Cooldowns")
    if type(Cooldowns) ~= "table" then return end
    for _, Each in ipairs(Game.SkillFolders) do
        for _, Key in ipairs({ "Z", "X", "C", "V", "B", "E", "F" }) do
            local Name = Each[2] .. Key
            if Cooldowns[Name] ~= nil then
                Skill.Seen[Name] = Skill.Seen[Name] or Now
                local _, Length = Game.Call(rawget(G, "GetCooldownClient"), Name)
                if Now - Skill.Seen[Name] > (tonumber(Length) or 60) + 5 then
                    Cooldowns[Name] = nil
                    Skill.Seen[Name] = nil
                end
            else
                Skill.Seen[Name] = nil
            end
        end
    end
end

-- Swift Skill (user 2026-11-29): the farm weapon first (no swap), then the other weapons you own, highest stat first
function Skill.WeaponList()
    local Primary = Game.WeaponName()
    local List = { Primary }
    if not Config().SwiftSkill then return Primary and List or { } end
    local Others = { }
    for _, Each in pairs(Game.Weapons) do
        local Name = Game.Stat(Each[1])
        local Stat = tonumber(Game.Stat(Each[2])) or 0
        -- user 2026-11-30: never swap to a weapon whose stat is not upgraded (e.g. fruit at DF 0 = no damage)
        if Name ~= Primary and Stat > 0 and Game.HasTool(Name) then
            table.insert(Others, { Name = Name, Stat = Stat })
        end
    end
    table.sort(Others, function(A, B) return A.Stat > B.Stat end)
    if not Primary then List = { } end
    for _, Other in ipairs(Others) do table.insert(List, Other.Name) end
    return List
end

-- keys of this weapon that would fire right now (unlocked, off cooldown, not the transform key)
function Skill.Ready(Name)
    local Module, Each = Game.SkillModule(Name)
    if not Module then return nil end
    local Data = Game.SkillData(Name, Each)
    local Stat = tonumber(Game.Stat(Each[4])) or 0
    local Transform = Skill.Transforms[Name]
    local Keys = { }
    for _, Key in ipairs(Config().SkillKeys or { }) do
        local Need = Data and tonumber(Data[Key .. "Require"])
        if not (Transform and Key == Transform.Key) and type(Module[Key]) == "function" and Stat >= (Need or 0)
            and not Skill.Cooldown(Each[2] .. Key) then
            table.insert(Keys, Key)
        end
    end
    return Module, Each, Keys
end

function Skill.InReach()
    local TargetRoot = Farm.Target and Game.MobRoot(Farm.Target)
    local _, Root = Game.Character()
    if not (Farm.On() and Config().AutoSkill and TargetRoot and Root) then return false end
    return (TargetRoot.Position - Root.Position).Magnitude <= (Farm.Reach or 40) + 20
end

function Skill.Step()
    pcall(Skill.Recover)
    pcall(Skill.TransformStep)
    if not Config().AutoSkill then return end
    -- Fast Attack must not swap away while a skill weapon is being readied
    Skill.Busy = true
    local Ok, Err = pcall(Skill.StepWeapons)
    Skill.Busy = false
    if not Ok then error(Err, 0) end
end

function Skill.StepWeapons()
    local Weapons = Skill.WeaponList()
    local Primary = Game.WeaponName()
    local Swapped = false
    for _, Name in ipairs(Weapons) do
        if not Skill.InReach() then break end
        local Module, Each, Keys = Skill.Ready(Name)
        -- swap only to a weapon that has something ready (Swift Skill)
        if Module and #Keys > 0 then
            local Held = Game.Character() and Game.Character():FindFirstChild(Name)
            if Game.Equip(Name) then
                if not Held then
                    Swapped = Swapped or Name ~= Primary
                    RunService.Heartbeat:Wait() -- the skill module checks _G.IsEquiping(name)
                end
                for _, Key in ipairs(Keys) do
                    if not Skill.InReach() then break end
                    if not Skill.Cooldown(Each[2] .. Key) and Game.Equip(Name) then
                        -- Dragon E charges while Module.Deactive("E") stays held; default 0.1s releases before wind-up.
                        local Hold = Skill.HoldOf(Key)
                        local CastHold = Name == "DragonDragon" and Key == "E" and math.max(Hold, 1.25) or Hold
                        Skill.Cast(Module, Key, CastHold, Each[2] .. Key)
                    end
                end
            end
        end
    end
    -- back to the farm weapon for M1
    if Swapped and Primary then Game.Equip(Primary) end
end

-- Auto Boss (แบบ Spectrum) แยก 7 หมวด - ชื่อโมเดลจาก Chest.Modules.RaidBossList (วัดสด Second Sea 2026-11-14)
--   Quest     = บอสเควสใน workspace.Monster.Boss (ตายแล้วโมเดลหาย เกิดใหม่ 30-40 วิ)
--   Rare      = บอสโลกนาน ๆ โผล่ (เกมประกาศผ่าน Events.RaidSummon: King Samurai / Expert Swordman / Ms Mother / Dragon)
--   Summon    = เรียกด้วยไอเทมที่ NPC เควส: EtcFunction:InvokeServer("QuestSpawnBoss", QuestData) (ChatDialogue)
--   SeaEvent  = Sea King (SeaKing) / Hydra (HydraSeaKing) / Ghost Ship (+ลูกเรือใน workspace.GhostMonster) = Sea 2
--               + Abyssal Tyrant (SeaDragon) / Drakenfyr (ThirdSeaDragon) / Deepsea Crusher / Chaos Kraken (FuryTentacle) = Sea 3
--               เกิดตามเวลา: ReplicatedStorage attr SeaMonsterSpawnText / GhostShipSpawnText / Hydra / ThirdSeaMonsterSpawnText
--   SeaBoss   = Serpent (น้ำวน) / Kraken Tentacle (แท่นเรียก) / Depth King (ตัวนับของตัวเอง)
--   Galleon   = "<ชื่อ> Galleon Boss" (Third Sea)
--   Halloween = Skull King (เรียก 200 Candy ที่ NPC SummonSkullKing: EtcFunction:InvokeServer("SpawnSkullKing")) / Jack o lantern
-- โมเดลอยู่ใน Monster.Boss / Monster.Mon / workspace.SeaMonster / GhostMonster / MOB - หลายหมวดเปิดพร้อมกัน = ตามลำดับหมวด (Rules)
Boss = { Known = { }, NoneSince = nil, SummonAt = { } }

Boss.Kinds = {
    { Key = "Quest", Name = "Quest Boss", Toggle = "AutoBoss", List = "BossList" },
    -- บอสโลก (ไม่มีเควส / ไม่มีตัวนับ) จาก RaidBossList + LootConfigs (วัดสด 2026-11-21): Sea 1 Monster /
    -- Sea 2 King Samurai, Expert Swordman, Ms. Mother, Dragon / Sea 3 Bushido Ape, Pteranodon / Lord of Saber, Samurai Soul
    { Key = "Rare", Name = "Rare Boss", Toggle = "AutoRareBoss", List = "RareBossList",
        Names = { "King Samurai [Lv. 3500]", "Expert Swordman [Lv. 3000]", "Ms. Mother [Lv. 7500]", "Dragon [Lv. 5000]",
            "Monster [Lv. 2500]", "Bushido Ape [Lv. 5000]", "Pteranodon [Lv. 12500]", "Lord of Saber [Lv. 8500]", "Samurai Soul [Lv. 7500]" } },
    { Key = "Summon", Name = "Summon Boss", Toggle = "AutoSummonBoss", List = "SummonBossList",
        Names = { "The Ice King [Lv. 3350]", "The Crimson Demon [Lv. 3375]", "Dark Beard [Lv. 3475]", "Lucidus [Lv. 3575]" } },
    -- อีเวนต์ทะเลจริง = มีตัวนับของเกม (LegacyPoseFrame): Sea 2 SeaMonsterSpawnText (Sea King / Hydra) + GhostShipSpawnText /
    -- Sea 3 ThirdSeaMonsterSpawnText (Abyssal Tyrant / Drakenfyr / Deepsea Crusher / Chaos Kraken)
    { Key = "SeaEvent", Name = "Sea Event", Toggle = "AutoSeaEvent", List = "SeaEventList", Sea = true,
        Names = { "SeaKing", "HydraSeaKing", "Ghost Ship", "SeaDragon", "ThirdSeaDragon", "ThirdSeaEldritch Crab", "FuryTentacle" } },
    -- บอสทะเลที่ไม่ใช่อีเวนต์: Serpent (ตกปลาน้ำวน ทุกทะเล) / Kraken Tentacle (แท่นเรียก Sea 2) / Depth King (ตัวนับของตัวเอง Sea 3)
    { Key = "SeaBoss", Name = "Sea Boss", Toggle = "AutoSeaBoss", List = "SeaBossList", Sea = true,
        Names = { "Serpent", "Tentacle", "Depth King" } },
    { Key = "Galleon", Name = "Galleon", Toggle = "AutoGalleon", List = "GalleonList", Sea = true,
        Names = { "Galleon Boss", "Ghost Galleon Boss", "Kraken Galleon Boss", "Royal Galleon Boss", "Shark Galleon Boss", "Whale Galleon Boss" } },
    { Key = "Halloween", Name = "Halloween", Toggle = "AutoHalloweenBoss", List = "HalloweenList",
        Names = { "Skull King", "Jack o lantern [Lv. 10000]" } },
}
Boss.ByKey, Boss.KindOf = { }, { }
for _, Kind in ipairs(Boss.Kinds) do
    Boss.ByKey[Kind.Key] = Kind
    for _, Name in ipairs(Kind.Names or { }) do Boss.KindOf[Name] = Kind.Key end
end

-- เรียกบอส (ChatDialogue: ปุ่ม Confirm = Action QuestSpawnBoss + QuestData) - NPC อยู่ Second Sea
Boss.Summons = {
    ["The Ice King [Lv. 3350]"] = { Npc = "Shred Endangering Quest", Material = "Ice Crystal", Quest = "Kill 1 The Ice King", Ai = "The Ice King" },
    ["The Crimson Demon [Lv. 3375]"] = { Npc = "Shred Endangering Quest", Material = "Magma Crystal", Quest = "Kill 1 The Crimson Demon", Ai = "The Crimson Demon" },
    ["Dark Beard [Lv. 3475]"] = { Npc = "Skull Pirate Island Quest", Material = "Dark Beard's Totem", Quest = "Kill 1 Dark Beard", Ai = "Dark Beard" },
    ["Lucidus [Lv. 3575]"] = { Npc = "Soldier Head Quater 2 Quest", Material = "Lucidus's Totem", Quest = "Kill 1 Lucidus", Ai = "Lucidus" },
}
Boss.SkullCandy = 200
-- user 2026-11-29: wait-and-check SummonGrace (15s) only in a server where the boss just died, or where we summoned
-- it; anywhere else Item Hop / Boss Hop move on as before
Boss.SummonGrace = 15
Boss.DiedAt = { }
function Boss.Summoned(Name)
    local At = Boss.SummonAt and Boss.SummonAt[Name]
    return At ~= nil and os.clock() - At < Boss.SummonGrace
end
function Boss.JustDied(Name)
    local At = Boss.DiedAt[Name]
    return At ~= nil and os.clock() - At < Boss.SummonGrace
end
-- remember when a sea-folder boss (Skull King, Sea King...) dies in this server
function Boss.WatchDeath(Model)
    if not Model:IsA("Model") then return end
    task.spawn(function()
        local Humanoid = Model:FindFirstChildOfClass("Humanoid") or Model:WaitForChild("Humanoid", 10)
        if not Humanoid then return end
        local function Dead()
            local Ok, Key = pcall(Boss.KeyOf, Model)
            Boss.DiedAt[Ok and Key or Model.Name] = os.clock()
        end
        TrackConnection(Humanoid.Died:Connect(Dead))
        TrackConnection(Model.AncestryChanged:Connect(function(_, Parent)
            if not Parent and Humanoid.Health > 0 then Dead() end
        end))
    end)
end
task.spawn(function()
    local Folder = workspace:WaitForChild("SeaMonster", 30)
    if not Folder then return end
    for _, Model in ipairs(Folder:GetChildren()) do Boss.WatchDeath(Model) end
    TrackConnection(Folder.ChildAdded:Connect(Boss.WatchDeath))
end)
function Boss.AnySummoned()
    for Name in pairs(Boss.SummonAt) do
        if Boss.Summoned(Name) then return true end
    end
    for Name in pairs(Boss.DiedAt) do
        if Boss.JustDied(Name) then return true end
    end
    return false
end

-- ชื่อที่โชว์: ตัดเลเวลออก / ชื่อโมเดลไม่มีเลเวล = ชื่อใน RaidBossList (Hydra I -> Hydra)
function Boss.Display(Name)
    if Name:find("%[Lv%.") then return (Name:gsub("%s*%[Lv%.%s*%d+%]", "")) end
    local List = Game.Module("RaidBossList")
    local Entry = List and List[Name]
    if type(Entry) == "table" and type(Entry.Name) == "string" then return (Entry.Name:gsub("%s+I$", "")) end
    return Name
end

function Boss.Folders()
    local List = { }
    local Monster = workspace:FindFirstChild("Monster")
    if Monster then
        for _, Name in ipairs({ "Boss", "Mon" }) do
            local Folder = Monster:FindFirstChild(Name)
            if Folder then table.insert(List, Folder) end
        end
    end
    for _, Name in ipairs({ "SeaMonster", "GhostMonster", "MOB" }) do
        local Folder = workspace:FindFirstChild(Name)
        if Folder then table.insert(List, Folder) end
    end
    return List
end

-- every mob model of Boss.Folders() in one list, shared for Boss.ModelsFor seconds: Boss.Alive runs several times a
-- tick and each call made fresh GetChildren lists of every folder (measured 2026-12-09: ~1200 MobRoot calls a second)
Boss.ModelsFor, Boss.ModelList, Boss.ModelsAt = 0.1, { }, -1e9
function Boss.Models()
    if os.clock() - Boss.ModelsAt < Boss.ModelsFor then return Boss.ModelList end
    local List = { }
    for _, Folder in ipairs(Boss.Folders()) do
        for _, Model in ipairs(Folder:GetChildren()) do List[#List + 1] = Model end
    end
    Boss.ModelList, Boss.ModelsAt = List, os.clock()
    return List
end

-- ชื่อที่ใช้เลือก/จัดลำดับ: ลูกเรือ Ghost Ship (GhostMonster) นับเป็น "Ghost Ship"
function Boss.KeyOf(Model)
    if Model.Parent and Model.Parent.Name == "GhostMonster" then return "Ghost Ship" end
    return Model.Name
end

function Boss.Match(Kind, Model)
    local Key = Boss.KeyOf(Model)
    if Kind.Key == "Quest" then
        local Parent = Model.Parent
        return not Boss.KindOf[Key] and Parent and Parent.Name == "Boss" and Parent.Parent and Parent.Parent.Name == "Monster"
    end
    return Boss.KindOf[Key] == Kind.Key
end

-- ชื่อบอสเควสที่รู้จัก (ในแมพ + บอสของเควสในทะเลนี้ + ที่เลือกไว้) ไม่รวมหมวดอื่น
function Boss.Names()
    local Set, List = Boss.Known, { }
    local Monster = workspace:FindFirstChild("Monster")
    local Folder = Monster and Monster:FindFirstChild("Boss")
    if Folder then
        for _, Model in ipairs(Folder:GetChildren()) do
            if Model:FindFirstChildOfClass("Humanoid") then Set[Model.Name] = true end
        end
    end
    for _, Quest in ipairs(Game.QuestList()) do
        if Quest.Boss then Set[Quest.Mob] = true end
    end
    for _, Name in ipairs(Config().BossList or { }) do Set[Name] = true end
    for Name in pairs(Set) do
        if not Boss.KindOf[Name] then table.insert(List, Name) end
    end
    table.sort(List, function(A, B)
        local LA, LB = Game.MobLevel(A), Game.MobLevel(B)
        if LA ~= LB then return LA < LB end
        return A < B
    end)
    return List
end

function Boss.KindNames(Kind)
    if Kind.Key == "Quest" then return Boss.Names() end
    return Kind.Names
end

-- บอสของหมวดที่ยังมีชีวิต (กรองตามที่เลือก / ไม่เลือก = ทั้งหมวด)
function Boss.Alive(Kind, IgnorePick)
    local Wanted = { }
    if not IgnorePick then
        for _, Name in ipairs(Config()[Kind.List] or { }) do Wanted[Name] = true end
    end
    local All = next(Wanted) == nil
    local List = { }
    for _, Model in ipairs(Boss.Models()) do
        if Boss.Match(Kind, Model) then
            local Key = Boss.KeyOf(Model)
            if All or Wanted[Key] then
                local Root, Humanoid = Game.MobRoot(Model)
                if Root then
                    Game.MarkSpawn(Key, Root.Position)
                    table.insert(List, { Model = Model, Root = Root, Humanoid = Humanoid, Key = Key })
                end
            end
        end
    end
    return List
end

-- กติกาเมื่อลำดับเท่ากัน: Most HP / Least HP / Nearest
function Boss.Better(A, B, From)
    local Rule = Config().BossTieRule
    if Rule == "Nearest" or not (A.Humanoid and B.Humanoid) then
        return (A.Root.Position - From).Magnitude < (B.Root.Position - From).Magnitude
    elseif Rule == "Least HP" then
        return A.Humanoid.Health < B.Humanoid.Health
    end
    return A.Humanoid.Health > B.Humanoid.Health
end

-- several up at once (Kraken = 5 FuryTentacle): one we have not hit yet goes first, so every one gets our damage tag
-- before it dies (user 2026-11-29 "อันนี้ต้องไล่ตีทุกตัว" - others killed 2 of 5 that never got a hit from us);
-- all hit = When Equal rule as before
function Boss.Best(List, From)
    local Best, BestFresh
    for _, Each in ipairs(List) do
        local Fresh = #List > 1 and not Boss.MyTag(Each.Model)
        if not Best or (Fresh and not BestFresh) or (Fresh == BestFresh and Boss.Better(Each, Best, From)) then
            Best, BestFresh = Each, Fresh
        end
    end
    return Best and Best.Model
end

-- ในหมวด: ตามลำดับที่กดเลือก (1 ตีก่อน) / ไม่เลือก = ทั้งหมวดตามกติกา When Equal
function Boss.PickKind(Kind, From)
    local Alive = Boss.Alive(Kind)
    if #Alive == 0 then return nil end
    for _, Want in ipairs(Config()[Kind.List] or { }) do
        local Match = { }
        for _, Each in ipairs(Alive) do
            if Each.Key == Want then table.insert(Match, Each) end
        end
        if #Match > 0 then return Boss.Best(Match, From) end
    end
    return Boss.Best(Alive, From)
end

-- ลำดับหมวด (หน้า Rules) - หมวดที่ไม่อยู่ในรายการต่อท้าย
function Boss.Order()
    local Order, Seen = { }, { }
    -- boss categories in Priority page order
    local Prio = Systems.Priority
    if Prio and Prio.Order then
        for _, Unit in ipairs(Prio.Order()) do
            if Unit.Boss then table.insert(Order, Unit.Boss) end
        end
        return Order
    end
    for _, Key in ipairs(Config().BossKindOrder or { }) do
        local Kind = Boss.ByKey[Key]
        if Kind and not Seen[Key] then
            Seen[Key] = true
            table.insert(Order, Kind)
        end
    end
    for _, Kind in ipairs(Boss.Kinds) do
        if not Seen[Kind.Key] then table.insert(Order, Kind) end
    end
    return Order
end

function Boss.AnyOn()
    for _, Kind in ipairs(Boss.Kinds) do
        if Config()[Kind.Toggle] then return true end
    end
    return Config().SummonSkullKing and true or false
end

function Boss.Pick(From)
    for _, Kind in ipairs(Boss.Order()) do
        if Config()[Kind.Toggle] then
            local Model = Boss.PickKind(Kind, From)
            if Model then
                Boss.Current = Kind
                return Model
            end
        end
    end
    Boss.Current = nil
    return nil
end

---- Rare boss clock (user 2026-11-23: "hop นานแต่ไม่เจอ King Samurai") ----
--
-- Rare bosses spawn on the server's own clock: every Every seconds counted from ReplicatedStorage attr ServerCreatedAt.
-- Measured live 2026-11-23 (Second Sea, server created 1795316350): King Samurai + Ms. Mother both appeared at age
-- 1440m00s to the second, with Events.RaidSummon. The game's server list (GetServerLists) carries the same CreatedAt
-- (diff 0), so the next spawn of every server is known before joining: about 50 of ~860 servers spawn within 3 min.
-- Periods from the wiki (King Samurai 1h, Ms. Mother 2h measured; Expert Swordman 1h, Lord of Saber 1h, Pteranodon 2h
-- wiki only; Lord of Saber measured 2026-12-01: model at age 11h00m05s). Dragon / Monster (summoned), Samurai Soul
-- (quest) have no clock.
-- Bushido Ape (Blood Moon, measured 2026-12-01): board workspace.Island.DayTime "DAY 1..3" ticks at ClockTime 06:00, a game
-- day = 1200 s and the cycle follows the server age (age % 3600 = DAY 1 06:00 + ~13 s, two servers within 40 s). Model
-- appeared at DAY 3 ClockTime 18:00 = age % 3600 = 3013 with the player waiting at its spawn; a server whose night passed
-- with nobody near never spawned it -> Offset = 3013, the hub has to be at the spawn (Game.SeedSpawns) when it is due.
-- Hop picks a server whose spawn is RareLead..RareAhead seconds away (teleport + hub start ~15-20 s), fewest players
-- first; a server whose spawn is that close is waited in instead of hopped out of.
Boss.RareClock = {
    { Name = "King Samurai [Lv. 3500]", Sea = 2, Every = 3600 },
    { Name = "Ms. Mother [Lv. 7500]", Sea = 2, Every = 7200 },
    { Name = "Expert Swordman [Lv. 3000]", Sea = 1, Every = 3600 },
    { Name = "Lord of Saber [Lv. 8500]", Sea = 3, Every = 3600 },
    { Name = "Pteranodon [Lv. 12500]", Sea = 3, Every = 7200 },
    -- Lead: it only spawns with a player at its spawn -> the hub must have loaded and flown there first (a 34 s pick
    -- was too short in the live test)
    { Name = "Bushido Ape [Lv. 5000]", Sea = 3, Every = 3600, Offset = 3013, Lead = 90 },
}
Boss.RareLead, Boss.RareAhead, Boss.RareGrace = 25, 240, 15

-- seconds until the next spawn of a clock in a server created at Born (0 = this second)
function Boss.RareIn(Every, Born, Now, Offset)
    return ((Offset or 0) - (Now - Born)) % Every
end

-- clocks of the rare bosses we want in this sea (Auto Rare Boss on; nothing picked = every boss with a clock)
function Boss.RareClocks(Sea)
    if not Config().AutoRareBoss then return { } end
    local Picked, Set = Config().RareBossList or { }, { }
    for _, Name in ipairs(Picked) do Set[Name] = true end
    local Out = { }
    for _, Clock in ipairs(Boss.RareClock) do
        if Clock.Sea == Sea and (#Picked == 0 or Set[Clock.Name]) then table.insert(Out, Clock) end
    end
    return Out
end

-- the clock that spawns first in that server -> seconds, clock
function Boss.RareNext(Clocks, Born, Now)
    local Best, BestClock
    for _, Clock in ipairs(Clocks) do
        local In = Boss.RareIn(Clock.Every, Born, Now, Clock.Offset)
        if not Best or In < Best then Best, BestClock = In, Clock end
    end
    return Best, BestClock
end

-- stay in this server: a wanted rare boss spawns within RareAhead, or spawned under RareGrace ago (model on its way)
function Boss.RareWaitHere(Clocks, Born, Now)
    for _, Clock in ipairs(Clocks) do
        local In = Boss.RareIn(Clock.Every, Born, Now, Clock.Offset)
        if In <= Boss.RareAhead or Clock.Every - In <= Boss.RareGrace then return true, In, Clock end
    end
    return false
end

-- a server from the game's list worth hopping to
function Boss.RareKeep(Clocks, Born, Now)
    if not Born then return false end
    for _, Clock in ipairs(Clocks) do
        local In = Boss.RareIn(Clock.Every, Born, Now, Clock.Offset)
        if In >= (Clock.Lead or Boss.RareLead) and In <= Boss.RareAhead then return true end
    end
    return false
end

-- ไม่มีบอสเกิด: ลอยรอที่จุดเกิดของบอสที่เลือก (ตามลำดับหมวด) ที่เคยเห็น
-- sea bosses on a marker timer (Depth King, Serpent, Third Sea markers): due within 2 min or out with no model yet =
-- wait above the marker. The server spawns only near players, so waiting anywhere else left Depth King unfought
-- after it was due (user 2026-11-29 "boss เกิดแล้วไม่ยอมไปตีให้"; WaitPoint skipped every Sea kind).
function Boss.SeaWaitPoint()
    if not Boss.Hops then return nil end
    for _, Each in ipairs(Boss.Hops.Timers()) do
        local Kind = Each.Key and Boss.ByKey[Boss.KindOf[Each.Key]]
        if Each.Part and Kind and Kind.Sea and Config()[Kind.Toggle] and (not Each.Left or Each.Left <= 120) then
            local List = Config()[Kind.List] or { }
            if (#List == 0 or table.find(List, Each.Key)) and not Boss.Exists(Each.Key) then
                return Each.Part.Position + Vector3.new(0, 60, 0)
            end
        end
    end
    return nil
end

function Boss.WaitPoint()
    local Sea = Boss.SeaWaitPoint()
    if Sea then return Sea end
    for _, Kind in ipairs(Boss.Order()) do
        if Config()[Kind.Toggle] and not Kind.Sea then
            for _, Name in ipairs(Config()[Kind.List] or { }) do
                if Game.Spawns[Name] then return Game.Spawns[Name] end
            end
        end
    end
    return nil
end

function Boss.Exists(Name)
    for _, Folder in ipairs(Boss.Folders()) do
        for _, Model in ipairs(Folder:GetChildren()) do
            if Boss.KeyOf(Model) == Name and Game.MobRoot(Model) then return true end
        end
    end
    return false
end

function Boss.MaterialCount(Name)
    local Raw = Game.Stat("Material")
    local Ok, Data = pcall(function() return HttpService:JSONDecode(Raw) end)
    return Ok and type(Data) == "table" and tonumber(Data[Name]) or 0
end

-- ไปยืนข้าง NPC (Farm.Pin ตรึงตัวไว้ระหว่างนี้) แล้วยิงคำสั่งเรียก
function Boss.SummonNear(Npc, Fire)
    Boss.Summoning = Npc
    task.wait(0.8)
    local Remote = Game.Remote("Functions", "EtcFunction")
    if Remote then pcall(Fire, Remote) end
    task.wait(0.5)
    Boss.Summoning = nil
end

-- Auto Summon Boss: ทีละตัว ตัวที่เลือก (ไม่เลือก = ทุกตัว) ที่มีไอเทม + เลเวลถึง + NPC อยู่ในทะเลนี้
function Boss.SummonStep()
    local Kind = Boss.ByKey.Summon
    if #Boss.Alive(Kind, true) > 0 then return end
    local List = Config().SummonBossList or { }
    if #List == 0 then List = Kind.Names end
    local Level = Game.Level()
    for _, Name in ipairs(List) do
        local Info = Boss.Summons[Name]
        local Data = Info and Game.QuestData(Info.Quest)
        local Npc = Info and Game.NpcPosition(Info.Npc)
        if Data and Npc and Level >= (tonumber(Data.Level) or 0) and Boss.MaterialCount(Info.Material) > 0
            and os.clock() - (Boss.SummonAt[Name] or -1e9) > 60 then
            Boss.SummonAt[Name] = os.clock()
            Boss.SummonNear(Npc, function(Remote)
                Remote:InvokeServer("QuestSpawnBoss", {
                    LevelNeed = tonumber(Data.Level) or 0, QuestName = Info.Quest, BossName = Name,
                    AI_Name = Info.Ai, MaterialNeed = Info.Material,
                })
            end)
            return
        end
    end
end

-- Summon Skull King: Candy ถึง 200 + NPC SummonSkullKing อยู่ในทะเลนี้ (Second Sea) + ยังไม่มี Skull King
function Boss.SkullStep()
    local Npc = Game.NpcPosition("SummonSkullKing")
    if not Npc or Boss.Exists("Skull King") then return end
    if Boss.MaterialCount("Candy") < Boss.SkullCandy then return end
    if os.clock() - (Boss.SummonAt["Skull King"] or -1e9) < 120 then return end
    Boss.SummonAt["Skull King"] = os.clock()
    Boss.SummonNear(Npc, function(Remote) Remote:InvokeServer("SpawnSkullKing") end)
end

-- ตัวนับขึ้น "UNLEASHED" = Sea King ออกแล้ว แต่ server สร้างโมเดลเฉพาะตอนมีผู้เล่นอยู่ใกล้ (ผู้ใช้ 2026-11-14) และมัน
-- ว่ายไปมา จุดไม่ตายตัว -> บินวนจุดที่เคยเจอ (จุดละ 8 วิ) สูงสุด 4 นาที / เคยเห็นแล้วหายไป = ตายแล้ว เลิกหา
Boss.SeaSpots = { Vector3.new(8121, 33, 323), Vector3.new(3410, 33, 7350), Vector3.new(-6946, 33, -7750) }
-- เข็มทิศของเกมชี้ Sea King / Hydra ไปที่ Part workspace.Areas.LegacyIslandArea / HydraIslandArea (โซน 2000x2000,
-- attr Text = ตัวนับเดียวกับ SeaMonsterSpawnText) - อยู่ใน workspace ทุกคนอ่านได้ ไม่ต้องมีเข็มทิศ (วัดสด 2026-11-15)
Boss.SeaAreaName = { SeaKing = "LegacyIslandArea", HydraSeaKing = "HydraIslandArea" }
function Boss.SeaArea(Key)
    local Areas = workspace:FindFirstChild("Areas")
    local Part = Areas and Areas:FindFirstChild(Boss.SeaAreaName[Key] or "")
    return Part and Part:IsA("BasePart") and Part.Position or nil
end
-- Sea King ตายแล้วแต่ตัวนับยังขึ้น UNLEASHED (วัดสด 2026-11-15) -> ดูเกาะของมัน: workspace.Island["Legacy IslandN"]
-- ป้าย ClockTime ค้าง 00:05:00 ตอนบอสยังอยู่ / เริ่มนับถอยหลังเมื่อบอสตาย
function Boss.SeaKingDead()
    local Island = workspace:FindFirstChild("Island")
    if not Island then return false end
    for _, Each in ipairs(Island:GetChildren()) do
        -- Hydra's island is "Sea King Thunder" (measured 2026-11-23: same ClockTime.SurfaceGui.Countdown, counting down
        -- after Hydra died while the timer still said UNLEASHED - the hub hovered over a dead Hydra's zone)
        if Each.Name:find("^Legacy Island") or Each.Name:find("^Hydra Island") or Each.Name == "Sea King Thunder" then
            local Clock = Each:FindFirstChild("ClockTime")
            local Label = Clock and Clock:FindFirstChild("Countdown", true)
            if Label and Label:IsA("TextLabel") and Label.Text:match("%d+:%d+:%d+") and Label.Text ~= "00:05:00" then
                return true
            end
        end
    end
    return false
end

function Boss.SeaSearchPoint()
    local Text = ReplicatedStorage:GetAttribute("SeaMonsterSpawnText")
    if type(Text) ~= "string" or Boss.TimerSeconds(Text) or Boss.SeaKingDead() then
        Boss.UnleashedSince, Boss.SeaSeen = nil, nil
        return nil
    end
    Boss.UnleashedSince = Boss.UnleashedSince or os.clock()
    for _, Folder in ipairs(Boss.Folders()) do
        for _, Model in ipairs(Folder:GetChildren()) do
            if Model.Name == "SeaKing" or Model.Name == "HydraSeaKing" then
                local Root = Game.MobRoot(Model)
                if Root then
                    Boss.SeaSeen = true
                    local Known = false
                    for _, Spot in ipairs(Boss.SeaSpots) do
                        if (Spot - Root.Position).Magnitude < 1500 then Known = true break end
                    end
                    if not Known then table.insert(Boss.SeaSpots, Vector3.new(Root.Position.X, 33, Root.Position.Z)) end
                    return nil
                end
            end
        end
    end
    if Boss.SeaSeen or os.clock() - Boss.UnleashedSince > 240 then return nil end
    -- โซนของเกมก่อน (โซนย้ายทุกรอบ จุดที่เคยเจอเลยใช้ไม่ได้) - มีโซน = รอที่โซน 2 นาที ไม่เกิด = เลิก (ให้ย้ายเซิร์ฟ)
    -- (วัดสด: Sea King เกิด ~85 วิหลังไปถึงโซน) / ไม่มีโซน = วนจุดที่เคยเจอเหมือนเดิม
    local Area = Boss.SeaArea(ReplicatedStorage:GetAttribute("Hydra") == true and "HydraSeaKing" or "SeaKing")
    if Area then
        if os.clock() - Boss.UnleashedSince < 120 then return Vector3.new(Area.X, 73, Area.Z) end
        return nil
    end
    local Index = math.floor((os.clock() - Boss.UnleashedSince) / 8) % #Boss.SeaSpots + 1
    return Boss.SeaSpots[Index] + Vector3.new(0, 40, 0)
end

-- เวลาเกิดอีเวนต์ทะเล (ตัวนับของเกม)
function Boss.SeaTimers()
    local Attr = function(Name) return ReplicatedStorage:GetAttribute(Name) end
    local Monster = Attr("Hydra") and "Hydra" or "Sea King"
    return Monster, Attr("SeaMonsterSpawnText"), Attr("GhostShipSpawnText"), Attr("ThirdSeaMonsterSpawnText")
end

-- this server's own timer is as close as the best server in the list = wait here (one notice per spawn minute)
function Boss.HereBetter(Keys, Minutes)
    local Stay, Here = Boss.Hops.HereBetter(Keys, Minutes or Config().SeaEventHopMinutes)
    if not Stay then return false end
    local Key = math.floor((os.time() + Here) / 60)
    if Boss.HereNoted ~= Key then
        Boss.HereNoted = Key
        Library:Notify("Valkyrie Hub", ("Boss here in %d:%02d - no server in the list is sooner, waiting"):format(Here // 60, Here % 60), 5)
    end
    return true
end

-- two hop pickers in one (Items waits on Depth King and a rare boss at once): a server either wants is kept,
-- soon = the closer of the two
function Boss.MergeHop(A, B)
    if not (A and B) then return A or B end
    return { Mode = "Age", By = "soon", Strict = A.Strict or B.Strict, Known = A.Known or B.Known,
        Scout = A.Scout or B.Scout, ScoutLast = A.ScoutLast or B.ScoutLast,
        Keep = function(Each)
            local KeepA = A.Keep ~= nil and A.Keep(Each) or false
            local SoonA = tonumber(Each.soon)
            local KeepB = B.Keep ~= nil and B.Keep(Each) or false
            local SoonB = tonumber(Each.soon)
            if KeepA and KeepB then Each.soon = math.min(SoonA or math.huge, SoonB or math.huge)
            elseif KeepA then Each.soon = SoonA
            elseif KeepB then Each.soon = SoonB
            else Each.soon = nil end
            return KeepA or KeepB
        end }
end

function Boss.NextEvent()
    for _, Each in ipairs(Boss.Hops.Timers()) do
        if Each.Event then return Each end
    end
    return nil
end

---- Server hop (every system uses this one) ----
--
-- Rewritten 2026-11-22 (user: "No other server found" on hop). Measured live:
--   * games.roblox.com servers/Public allows 3 requests a minute per IP. The old hop spent one per try (and retried every
--     10s, the sea hopper once per server), so the 4th got a 429 = empty list = "No other server found".
--   * The game has its own Server Browser: ClientNetwork.GetServerLists:InvokeServer() -> list, version /
--     { JobId, PlaceId, PlayerCount, MaxPlayers, Region, CreatedAt } x 1001 in ~0.1s, 12 calls in a row all answered.
--     About 700 are full and it only holds busy servers (7-12 players).
-- So: game list first (2+ free slots) -> Roblox list (cached in a file for every account on this PC, waits out a 429)
--     -> game list (1 free slot) -> nothing new = wait and ask again.
-- Never the same server (user 2026-11-22): every server landed in is skipped for 6h, kept in a file + teleport setting
-- (executors without files) + memory. No Teleport(PlaceId) any more: Roblox matchmaking put us straight back into
-- the server we left (22:31, the one repeat in 66 logged joins). A failed join is only skipped for 2 minutes.
-- HopBody = source text on purpose: the sea hopper runs it from queue_on_teleport before the hub exists.
Boss.HopBody = [====[
local Http = game:GetService("HttpService")
local Players = game:GetService("Players")
local Teleport = game:GetService("TeleportService")
local Storage = game:GetService("ReplicatedStorage")
local Rng = Random.new()
local M = { Busy = false, Tries = 9, Wait = 8, MovingWait = 40, EmptyWait = 5, RetryWait = 3, PublicFresh = 90, PublicStale = 600,
    VisitedFor = 21600, FailedFor = 120, Memory = {} }
local Setting = "ValkyrieVisited"
local Folder = "Valkyrie Hub"

local function Read(Name)
    local Ok, Data = pcall(function()
        if not isfile(Folder .. "/" .. Name) then return nil end
        return Http:JSONDecode(readfile(Folder .. "/" .. Name))
    end)
    return Ok and type(Data) == "table" and Data or {}
end

local function Write(Name, Data)
    pcall(function()
        if not isfolder(Folder) then makefolder(Folder) end
        writefile(Folder .. "/" .. Name, Http:JSONEncode(Data))
    end)
end

-- last 60 hop decisions, kept across servers (why a chain moved on: Valkyrie Hub/KL_HopLog.txt)
function M.Log(Text)
    pcall(function()
        local Name = Folder .. "/KL_HopLog.txt"
        local Old = isfile(Name) and readfile(Name) or ""
        local Lines = {}
        for Line in Old:gmatch("[^\n]+") do table.insert(Lines, Line) end
        while #Lines >= 60 do table.remove(Lines, 1) end
        table.insert(Lines, os.date("%H:%M:%S") .. " " .. game.JobId:sub(1, 8) .. " " .. tostring(Text))
        if not isfolder(Folder) then makefolder(Folder) end
        writefile(Name, table.concat(Lines, "\n"))
    end)
end

local function VisitedFile()
    local Me = Players.LocalPlayer
    return ("KL_Hop_%s.json"):format(Me and tostring(Me.UserId) or "0")
end

-- servers this account was in (VisitedFor) or just failed to join (FailedFor): file + teleport setting + memory
function M.Visited()
    local Out, Now, Name = {}, os.time(), VisitedFile()
    local function Add(From)
        for Id, At in pairs(type(From) == "table" and From or {}) do
            At = tonumber(At)
            if type(Id) == "string" and At and Now - At < M.VisitedFor and (not Out[Id] or At > Out[Id]) then Out[Id] = At end
        end
    end
    Add(Read(Name))
    pcall(function()
        local Kept = Teleport:GetTeleportSetting(Setting)
        if type(Kept) == "string" then Add(Http:JSONDecode(Kept)[Name]) end
    end)
    Add(M.Memory)
    return Out
end

-- KeepFor = seconds to skip it / none = VisitedFor. The server we are in always counts as visited
function M.Mark(Id, KeepFor)
    local List, Now, Name = M.Visited(), os.time(), VisitedFile()
    List[Id] = KeepFor and Now - M.VisitedFor + KeepFor or Now
    List[game.JobId] = Now
    M.Memory = List
    Write(Name, List)
    pcall(function() Teleport:SetTeleportSetting(Setting, Http:JSONEncode({ [Name] = List })) end)
end

-- queue_on_teleport is one slot on some executors, a list on others (Potassium, measured 2026-11-22: the loader queued
-- at hub start ran first and the sea hopper never did / the same hopper queued twice = two hops at once).
-- So every chunk of ours carries an id: only the one queued last runs, once. Other scripts' queues are left alone.
M.QueueKey = "ValkyrieQueue"
-- not the newest id = wait 3s, run if no newer chunk claimed this server by then: a requeue that came too late for the
-- teleport (single-slot executor took the old chunk) moved the id on and the delivered one quit -> nothing ran, the
-- hop chain stopped (measured 2026-11-29, Third Sea: no mark, no hub, stood 7 min)
function M.Wrap(Code)
    local Id = Http:GenerateGUID(false)
    return ([[local T, E = game:GetService("TeleportService"), (getgenv and getgenv()) or _G
if E.ValkyrieQueueRan == game.JobId then return end
local Ok, Want = pcall(T.GetTeleportSetting, T, %q)
if Ok and type(Want) == "string" and Want ~= "" and Want ~= %q then
    task.wait(3)
    if E.ValkyrieQueueRan == game.JobId then return end
end
E.ValkyrieQueueRan = game.JobId
]]):format(M.QueueKey, Id) .. Code, Id
end

-- the id is only moved on once the executor took the chunk: a failed queue leaves the previous one in charge
function M.Queue(Queue, Code, Id)
    if not pcall(Queue, Code) then return false end
    pcall(function() Teleport:SetTeleportSetting(M.QueueKey, Id) end)
    return true
end

-- Third Sea boss timers, what the Legacy Pose compass shows (no compass needed). A marker Part + attribute "Text":
--   workspace.Island: Kraken / SeaDragon / Dragon / Crab Location = the next sea monster, "<name> Galleon Boss", JackOLocation
--   workspace.Areas:  SerpentLocation, DepthKingLocation
-- Measured one whole round 2026-11-22: CrabLocation 00:00:00 -> 1s later Text gone, ThirdSeaMonsterSpawnText "SET SAIL",
-- model ThirdSeaEldritch Crab up -> killed -> marker removed, SeaDragonLocation 01:59:58 = the next one.
M.Markers = {
    KrakenLocation = "FuryTentacle", SeaDragonLocation = "SeaDragon", DragonLocation = "ThirdSeaDragon",
    CrabLocation = "ThirdSeaEldritch Crab", SerpentLocation = "Serpent", DepthKingLocation = "Depth King",
    JackOLocation = "Jack o lantern [Lv. 10000]",
}
M.Events = { SeaDragon = true, ThirdSeaDragon = true, ["ThirdSeaEldritch Crab"] = true, FuryTentacle = true }

function M.Seconds(Text)
    if type(Text) ~= "string" then return nil end
    local Hour, Min, Sec = Text:match("(%d+):(%d+):(%d+)")
    if not Hour then return nil end
    return tonumber(Hour) * 3600 + tonumber(Min) * 60 + tonumber(Sec)
end

-- { Key, Left = seconds / nil = out, Part, Event } soonest first / Key nil = sea monster whose marker is not here yet
-- Depth King killed: DepthKingLocation stays without a Text = read as "out now" and held 120s on a dead king (user
-- 2026-11-29 "ถ้าตายแล้วไม่ต้องรอเกาะหายย้ายเลย"). Measured states (marker without Text in all three):
--   up = cave board (Map.ClockTime.TimeBoard) counts down from 05:00, no chest
--   killed = his chest Map.T1..T5 is in the cave (board still counting)
--   round over = board stands at 05:00, no chest, no Depth King model (hovered 2 min there, nothing came)
-- The board alone is no sign of death: the hub once left a just-spawned king on it. A fresh spawn also shows 05:00 with
-- no model for a moment, and a live king leaves Monster.Boss for ~18s mid-fight while the board stays at 05:00 (measured
-- 2026-11-29), so "round over" only counts once that has lasted M.DepthStillFor seconds (user 2026-11-29
-- "เกิดแล้วย้ายทำไม มันต้องรอสักพักก่อน").
M.DepthStillFor, M.DepthStillAt, M.DepthNear = 90, nil, 1500
-- king dead here = write this server down as not due for M.DeadFor (measured 2026-12-08: a record said due 15:25, the
-- king was sped up, spawned 15:19 and died 15:20 -> the marker has no Text while dead so nothing updated the record and
-- the hop list sent us back to the same dead server 4 times)
M.DeadFor = 7200
function M.NoteDead()
    local Now = os.time()
    local List = M.Known()
    local Rec = List[game.JobId] or {}
    if (tonumber(Rec["Depth King"]) or 0) - Now > M.DeadFor / 2 then return end
    Rec["Depth King"], Rec.at = Now + M.DeadFor, Now
    List[game.JobId] = Rec
    Write(M.KnownName, List)
    M.KnownAt = os.clock()
end

function M.DepthDead()
    local Dead = M.DepthDeadNow()
    if Dead then pcall(M.NoteDead) end
    return Dead
end

function M.DepthDeadNow()
    local Island = workspace:FindFirstChild("Island")
    for _, Each in ipairs(Island and Island:GetChildren() or {}) do
        if Each.Name:find("^Gate of Behemoth") then
            local Map = Each:FindFirstChild("Map")
            for Tier = 1, 5 do
                if Map and Map:FindFirstChild("T" .. Tier) then return true end
            end
            local Board = Map and Map:FindFirstChild("TimeBoard", true)
            local Label = Board and Board:FindFirstChildWhichIsA("TextLabel", true)
            local Monster = workspace:FindFirstChild("Monster")
            local Boss = Monster and Monster:FindFirstChild("Boss")
            -- far from the cave his model never streams in (measured 2026-12-08: king up, we were 17.9k studs away,
            -- read as dead after 90s and hopped away) = "no model" only counts within M.DepthNear of his marker
            local Area = workspace:FindFirstChild("Areas") and workspace.Areas:FindFirstChild("DepthKingLocation")
            local Char = Players.LocalPlayer.Character
            local Root = Char and Char:FindFirstChild("HumanoidRootPart")
            local Near = Area and Root and (Root.Position - Area.Position).Magnitude <= M.DepthNear
            if Label and Label.Text == "05:00" and Near and not (Boss and Boss:FindFirstChild("Depth King")) then
                M.DepthStillAt = M.DepthStillAt or os.clock()
                return os.clock() - M.DepthStillAt >= M.DepthStillFor
            end
        end
    end
    M.DepthStillAt = nil
    return false
end

function M.Timers()
    local Third = Storage:GetAttribute("ThirdSeaMonsterSpawnText")
    if Third == nil then return {} end
    local List, Event, Next = {}, nil, M.Seconds(Third)
    local DepthDead = M.DepthDead()
    for _, Name in ipairs({ "Island", "Areas" }) do
        local Folder = workspace:FindFirstChild(Name)
        for _, Part in ipairs(Folder and Folder:GetChildren() or {}) do
            local Key = M.Markers[Part.Name] or (Part.Name:find("Galleon Boss$") and Part.Name) or nil
            if Key == "Depth King" and DepthDead and not M.Seconds(Part:GetAttribute("Text")) then Key = nil end
            if Key and Part:IsA("BasePart") then
                local Left = M.Seconds(Part:GetAttribute("Text"))
                local Each = { Key = Key, Left = Left, Part = Part }
                if M.Events[Key] then
                    -- counting marker = the next one / none counts = only true once the sea timer says SET SAIL
                    if (Left and not (Event and Event.Left)) or (not Left and not Next and not Event) then Event = Each end
                else
                    table.insert(List, Each)
                end
            end
        end
    end
    Event = Event or {}
    Event.Event, Event.Left = true, Next
    table.insert(List, Event)
    table.sort(List, function(A, B)
        local Left, Right = A.Left or -1, B.Left or -1
        if Left ~= Right then return Left < Right end
        return tostring(A.Key) < tostring(B.Key)
    end)
    return List
end

-- Second Sea: one shared timer for Sea King / Hydra (attr Hydra = this round is Hydra) + the Ghost Ship timer
function M.SecondTimers()
    local List = {}
    local King, Ghost = Storage:GetAttribute("SeaMonsterSpawnText"), Storage:GetAttribute("GhostShipSpawnText")
    if King ~= nil then
        table.insert(List, { Key = Storage:GetAttribute("Hydra") == true and "HydraSeaKing" or "SeaKing", Left = M.Seconds(King), Shared = true })
    end
    if Ghost ~= nil then table.insert(List, { Key = "Ghost Ship", Left = M.Seconds(Ghost) }) end
    -- marker timers here too (measured 2026-12-09: Areas.SerpentLocation counts in the Second Sea)
    for _, Name in ipairs({ "Island", "Areas" }) do
        local Folder = workspace:FindFirstChild(Name)
        for _, Part in ipairs(Folder and Folder:GetChildren() or {}) do
            local Key = M.Markers[Part.Name]
            local Left = Key and Part:IsA("BasePart") and M.Seconds(Part:GetAttribute("Text"))
            if Left then table.insert(List, { Key = Key, Left = Left, Part = Part }) end
        end
    end
    return List
end

-- every boss timer of this sea, for the hop records (Timers() stays Third Sea only: the boss UI adds Sea 2 itself)
function M.AllTimers()
    if Storage:GetAttribute("ThirdSeaMonsterSpawnText") ~= nil then return M.Timers() end
    return M.SecondTimers()
end

-- every timer of a wanted boss that is out or due within Minutes
function M.Soon(Want, Minutes)
    local Out = {}
    for _, Each in ipairs(M.Timers()) do
        local Wanted = Each.Key and Want[Each.Key]
        if not Each.Key then
            for Key in pairs(M.Events) do Wanted = Wanted or Want[Key] end
        end
        if Wanted and (not Each.Left or Each.Left <= Minutes * 60) then table.insert(Out, Each) end
    end
    return Out
end

-- First spawn counted from server start (user 2026-11-29: "Depth King เกิด 2:30 หา server ที่ใกล้เคียง"). The game's
-- Server Browser shows server time = os.time() - CreatedAt, the same CreatedAt as attr ServerCreatedAt. Measured live
-- 2026-11-29 Third Sea, server age 50:02: DepthKingLocation 01:39:59 (= due at age 2:30:00), SerpentLocation 00:39:59
-- (= 1:30:00). After the first round each restarts its own timer (age 2:28:58 server: Depth King 2:17:53 left), so only
-- servers younger than that can be picked from the list; on arrival the marker decides as before.
M.FirstAt = { ["Depth King"] = 9000, Serpent = 5400 }
M.AgeLead = 25 -- teleport + hub start + flying to the marker
M.AgeSlack = 60 -- a target must beat this server's own timer by this much
-- Depth King can be sped up at Lore the Depth (Blood / Turtle Core -3 min, Tail / Ancient Shell -35 min): measured
-- 2026-11-29, 5 of 5 servers aged 0:50-1:41 matched the 2:30 first spawn to the second, 10 of 10 aged 2:07-2:28 had
-- it already (earliest at age 1:58) -> the first-spawn guess is only used up to this age
M.TrustAge = { ["Depth King"] = 6600 }
-- seconds after its due time a sea event is still worth joining for (out, players on it)
M.OutGrace = { SeaKing = 90, HydraSeaKing = 120, ["Ghost Ship"] = 90 }
-- user 2026-11-29 ("หาแบบนี้ซวย ... หา server ใกล้เคียงสุดได้เลย ถ้าไม่เจอกด ref"): no Spawn Within window any more -
-- the server whose first spawn is the soonest (AgeLead or more away) is joined, nothing = ask the list again
-- (what Refresh in the game's browser does), never a random server
-- user 2026-12-09 "ทุกตัวที่มีเวลาเกิดให้หาแบบใกล้เคียง": every wanted boss is picked by the records (Known); only
-- the ones with a measured first spawn (FirstAt) can also be guessed from a server's age
function M.AgeFirsts(Want)
    local Firsts = {}
    for Key, On in pairs(Want) do
        if On then table.insert(Firsts, { Key = Key, At = M.FirstAt[Key] }) end
    end
    return Firsts
end

-- real timers seen in servers we were in (user 2026-11-29 test: 5 of 5 servers just under 2:30 had Depth King sped up
-- at Lore the Depth, and the one good server found was never gone back to - visited = skipped 6h). A server with a
-- record is judged by it: a sped-up one is not joined again, a good one can be returned to.
M.KnownName, M.KnownFor = "KL_BossDue.json", 21600
function M.Known()
    if M.KnownList and os.clock() - M.KnownAt < 5 then return M.KnownList end
    local Raw, Now, Out = Read(M.KnownName), os.time(), {}
    for Id, Rec in pairs(Raw) do
        if type(Rec) == "table" and Now - (tonumber(Rec.at) or 0) < M.KnownFor then Out[Id] = Rec end
    end
    M.KnownList, M.KnownAt = Out, os.clock()
    return Out
end

-- write down every boss timer of this server (Key = os.time() it is due), wanted or not: any later hunt can use it.
-- Sea King / Hydra share one timer = the round that is not coming is dropped
M.Shared = { SeaKing = "HydraSeaKing", HydraSeaKing = "SeaKing" }
function M.Learn()
    local Now, Rec, Changed = os.time(), nil, false
    for _, Each in ipairs(M.AllTimers()) do
        if Each.Key and Each.Left then
            local List = M.Known()
            Rec = Rec or List[game.JobId] or {}
            local Due = Now + Each.Left
            if math.abs((tonumber(Rec[Each.Key]) or 0) - Due) > 3 then Changed = true end
            Rec[Each.Key] = Due
            local Other = Each.Shared and M.Shared[Each.Key]
            if Other and Rec[Other] then Rec[Other], Changed = nil, true end
        end
    end
    if not (Rec and Changed) then return end
    local List = M.Known()
    Rec.at = Now
    List[game.JobId] = Rec
    Write(M.KnownName, List)
    M.KnownAt = os.clock()
end

-- seconds to the soonest wanted spawn of a listed server: its record, else the first spawn by server age
function M.AgeIn(Firsts, Each, Known, Now)
    Now = Now or os.time()
    local Rec, Born, Best = Known and Known[Each.id], tonumber(Each.born), nil
    for _, First in ipairs(Firsts) do
        local In
        if Rec and tonumber(Rec[First.Key]) then
            In = tonumber(Rec[First.Key]) - Now
            -- a sea event that came out moments ago is still being fought there = as good as due now
            if In < M.AgeLead and In > -(M.OutGrace[First.Key] or 0) then In = M.AgeLead end
        elseif Born and First.At and (Now - Born) <= (M.TrustAge[First.Key] or math.huge) then
            In = First.At - (Now - Born)
        end
        if In and In >= M.AgeLead and (not Best or In < Best) then Best = In end
    end
    return Best
end

-- soonest timer of a wanted boss in this server / nil = none counting (also written down for later)
function M.HereLeft(Want)
    local Here
    for _, Each in ipairs(M.AllTimers()) do
        if Each.Key and Want[Each.Key] and Each.Left and (not Here or Each.Left < Here) then Here = Each.Left end
    end
    pcall(M.Learn)
    return Here
end

-- user 2026-11-29 "ย้ายไวแบบตอนแรกแต่มีคุณภาพมากกว่า":
--   target = a server whose wanted boss is due within Spawn Within (record or trusted first spawn) and sooner than
--            here by AgeSlack, soonest first
--   none   = scout: an unknown server (no record, no trusted guess) - old servers first: their timers are anywhere in
--            the 2:30 round, so a few hops find a close one; each visit is written down (Learn) for the next pick
--   (servers aged TrustAge..first spawn are scouted last: almost all of them were sped up already)
function M.AgeOptions(Want, Minutes)
    local Firsts = M.AgeFirsts(Want)
    if #Firsts == 0 then return nil end
    local Here, From, Ahead = M.HereLeft(Want), os.clock(), (tonumber(Minutes) or 5) * 60
    local Known = M.Known()
    -- no record and no trusted guess (a young server due far away is known to be no good)
    local function Unknown(Each)
        return not Known[Each.id] and M.AgeIn(Firsts, Each, nil) == nil
    end
    return { Mode = "Age", By = "soon", Strict = true, Known = Known, Keep = function(Each)
        local In = M.AgeIn(Firsts, Each, Known)
        if In and (In > Ahead or (Here and In > Here - (os.clock() - From) - M.AgeSlack)) then In = nil end
        Each.soon = In
        return In ~= nil
    end, Scout = function(Each)
        if not Unknown(Each) then return false end
        local Born = tonumber(Each.born)
        return not Born or os.time() - Born >= 9000
    end, ScoutLast = function(Each)
        return Unknown(Each)
    end }
end

-- a visited server with a record is judged by it instead of being skipped (Tried = this run's failures stay out)
function M.AgeSkip(Skip, Known, Tried)
    if not Known then return Skip end
    local Out = {}
    for Id in pairs(Skip) do
        if not Known[Id] or (Tried and Tried[Id]) then Out[Id] = true end
    end
    return Out
end

-- soonest wanted spawn in the list (free slot) / nil = none
function M.AgeBest(Want)
    local Firsts = M.AgeFirsts(Want)
    if #Firsts == 0 then return nil end
    local Known = M.Known()
    local Skip, Best = M.AgeSkip(M.Visited(), Known), nil
    for _, Each in ipairs(M.Game()) do
        local Playing, Max = tonumber(Each.playing), tonumber(Each.maxPlayers)
        if Each.id ~= game.JobId and not Skip[Each.id] and Playing and (not Max or Playing < Max) then
            local In = M.AgeIn(Firsts, Each, Known)
            if In and (not Best or In < Best) then Best = In end
        end
    end
    return Best
end

-- stay: due within Spawn Within, or nothing to hop to (no target, no unknown server with a free slot)
function M.HereBetter(Want, Minutes)
    if #M.AgeFirsts(Want) == 0 then return false end
    local Here = M.HereLeft(Want)
    if not Here then return false end
    if Here <= (tonumber(Minutes) or 5) * 60 then return true, Here end
    local Options = M.AgeOptions(Want, Minutes)
    local Skip = M.Visited()
    local Pick = M.Choose(M.Game(), M.AgeSkip(Skip, Options.Known), 1, "soon", Options.Keep)
        or M.Choose(M.Game(), Skip, 1, nil, Options.ScoutLast)
    return Pick == nil, Here
end

function M.Normalize(Raw)
    local Out = {}
    for _, Each in ipairs(type(Raw) == "table" and Raw or {}) do
        if type(Each) == "table" and type(Each.JobId) == "string" and (Each.PlaceId == nil or Each.PlaceId == game.PlaceId) then
            table.insert(Out, { id = Each.JobId, playing = tonumber(Each.PlayerCount), maxPlayers = tonumber(Each.MaxPlayers),
                born = tonumber(Each.CreatedAt), region = Each.Region })
        end
    end
    return Out
end

-- the game's Server Browser list
function M.Game()
    if M.GameList and os.clock() - M.GameAt < 15 then return M.GameList end
    local Remote = Storage
    for _, Name in ipairs({ "Chest", "Assets", "Modules", "Network", "ClientNetwork", "GetServerLists" }) do
        Remote = Remote:WaitForChild(Name, 3)
        if not Remote then return {} end
    end
    local Done, Raw
    task.spawn(function()
        local Ok, Result = pcall(function() return (Remote:InvokeServer()) end)
        Done, Raw = true, Ok and Result or nil
    end)
    local From = os.clock()
    while not Done and os.clock() - From < 6 do task.wait(0.05) end
    local List = M.Normalize(Raw)
    -- an empty answer is kept 5s: one pick asks up to three times, 6s each when the server is silent
    M.GameList, M.GameAt = List, #List > 0 and os.clock() or os.clock() - 10
    return List
end

-- Roblox list: the emptiest servers + ping, 3 requests a minute, so cached on disk
function M.Public()
    local Name = ("KL_Servers_%d.json"):format(game.PlaceId)
    local Cache, Now = Read(Name), os.time()
    local List = type(Cache.List) == "table" and Cache.List or {}
    local Age = Now - (tonumber(Cache.At) or 0)
    if #List > 0 and Age < M.PublicFresh then return List end
    local Old = Age < M.PublicStale and List or {}
    if Now < (tonumber(Cache.WaitUntil) or 0) then return Old end
    local Send = request or http_request or (syn and syn.request) or (http and http.request)
    if not Send then return Old end
    local Ok, Res = pcall(Send, { Method = "GET",
        Url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&excludeFullGames=true&limit=100"):format(game.PlaceId) })
    if not (Ok and type(Res) == "table") then return Old end
    local Left, Reset
    for Key, Value in pairs(type(Res.Headers) == "table" and Res.Headers or {}) do
        local Lower = string.lower(tostring(Key))
        if Lower == "x-ratelimit-remaining" then Left = tonumber(Value)
        elseif Lower == "x-ratelimit-reset" or Lower == "retry-after" then Reset = tonumber(Value) end
    end
    local Fine, Data = pcall(function() return Http:JSONDecode(Res.Body) end)
    local Fresh = {}
    if Fine and type(Data) == "table" and type(Data.data) == "table" then
        for _, Each in ipairs(Data.data) do
            if type(Each.id) == "string" then
                table.insert(Fresh, { id = Each.id, playing = tonumber(Each.playing), maxPlayers = tonumber(Each.maxPlayers), ping = tonumber(Each.ping) })
            end
        end
    end
    if #Fresh > 0 then
        Write(Name, { At = Now, List = Fresh, WaitUntil = Left == 0 and Now + (Reset or 60) or nil })
        return Fresh
    end
    Cache.WaitUntil = Now + (Reset or 30)
    Write(Name, Cache)
    return Old
end

-- one server out of a list: not this one / not skipped / has Spare slots / lowest By (ties = random)
function M.Choose(List, Skip, Spare, By, Keep)
    local Best, Low = {}, nil
    for _, Each in ipairs(List) do
        local Playing, Max = tonumber(Each.playing), tonumber(Each.maxPlayers)
        if type(Each.id) == "string" and Each.id ~= game.JobId and not Skip[Each.id] and Playing and Playing > 0
            and (not Max or Playing <= Max - (Spare or 1)) and (not Keep or Keep(Each)) then
            if By then
                local Value = tonumber(Each[By]) or math.huge
                if not Low or Value < Low then
                    Best, Low = { Each }, Value
                elseif Value == Low then
                    table.insert(Best, Each)
                end
            else
                table.insert(Best, Each)
            end
        end
    end
    if #Best == 0 then return nil end
    return Best[Rng:NextInteger(1, #Best)]
end

-- Options.Mode = nil (any) / "Players" / "Ping" / "Age" (Options.Keep) -> a server not visited, or nil = none right now
function M.Next(Options, Tried)
    local Mode, Skip = Options.Mode, M.Visited()
    for Id in pairs(Tried) do Skip[Id] = true end
    local Pick
    if Mode == "Players" then
        Pick = M.Choose(M.Public(), Skip, 1, "playing") or M.Choose(M.Game(), Skip, 1, "playing")
    elseif Mode == "Ping" then
        Pick = M.Choose(M.Public(), Skip, 1, "ping")
    elseif Mode == "Age" then
        Pick = M.Choose(M.Game(), M.AgeSkip(Skip, Options.Known, Tried), 1, Options.By, Options.Keep)
        if not Pick and Options.Scout then
            Pick = M.Choose(M.Game(), Skip, 2, nil, Options.Scout) or M.Choose(M.Game(), Skip, 1, nil, Options.Scout)
                or M.Choose(M.Game(), Skip, 1, nil, Options.ScoutLast)
            if Pick then Pick.soon = "scout" end
        end
        -- Strict (first-spawn clock): never a random server (measured 2026-11-29: target full -> landed in a 3:18
        -- server) / nil = Run drops the cached list and asks again
        if Options.Strict then return Pick end
    end
    return Pick
        or M.Choose(M.Game(), Skip, 2)
        or M.Choose(M.Public(), Skip, 1)
        or M.Choose(M.Game(), Skip, 1)
end

-- user 2026-12-03: "server full" prompts in quick succession can leave Roblox's prompt overlay dim + Active
-- (RobloxPromptGui.promptOverlay: BackgroundTransparency 0.3, Active = eats every click) after the box is gone
-- -> ClearError, let its tween end, then put the overlay back by hand if no error box is showing
function M.Overlay()
    local Ok, Overlay = pcall(function() return game:GetService("CoreGui").RobloxPromptGui.promptOverlay end)
    return Ok and Overlay or nil
end
function M.BoxShown(Overlay)
    for _, Each in ipairs(Overlay:GetChildren()) do
        if Each:IsA("GuiObject") and Each.Visible then return true end
    end
    return false
end
function M.Unstick()
    local Overlay = M.Overlay()
    if not Overlay or M.BoxShown(Overlay) then return false end
    if Overlay.BackgroundTransparency >= 1 and not Overlay.Active then return false end
    pcall(function()
        Overlay.BackgroundTransparency = 1
        Overlay.Active = false
    end)
    return true
end
function M.ClearPrompt()
    pcall(function() game:GetService("GuiService"):ClearError() end)
    task.wait(0.4)
    local Overlay = M.Overlay()
    if Overlay then
        pcall(function()
            for _, Each in ipairs(Overlay:GetChildren()) do
                if Each.Name == "ErrorPrompt" and Each:IsA("GuiObject") then Each.Visible = false end
            end
        end)
    end
    if M.Unstick() then M.Log("overlay stuck - reset") end
end

-- keeps trying until the teleport takes us away / false = every try failed
function M.Run(Options)
    if M.Busy then return false end
    M.Busy = true
    local Me, Failed, Moving, Why = Players.LocalPlayer, nil, false, nil
    local function Live() return not Options.Alive or Options.Alive() end
    local Connections = {
        Teleport.TeleportInitFailed:Connect(function(Player, Result, Message)
            if Player == Me then Failed, Why = Result and Result.Name or "Failure", Message end
        end),
        Me.OnTeleport:Connect(function(State)
            if State == Enum.TeleportState.Failed then Failed = Failed or "Failure"
            elseif State ~= Enum.TeleportState.RequestedFromServer then Moving = true end
        end),
    }
    local Ok, Err = pcall(function()
        local Tried, Bad = {}, 0
        M.Mark(game.JobId)
        for Try = 1, M.Tries do
            -- measured 2026-12-08: every JobId join failed ("A Http error has occurred" / no answer) while a plain
            -- Teleport to the place went through at once = after 2 such fails join any server instead
            if Bad >= 2 then
                if not Live() then return end
                Failed, Moving, Why = nil, false, nil
                M.Log("try " .. Try .. " random server (JobId joins failing)")
                if Options.OnTry then pcall(Options.OnTry, Try, nil) end
                M.TryAt = os.clock()
                local Sent = pcall(function() Teleport:Teleport(game.PlaceId, Me) end)
                local From = os.clock()
                while Sent and Live() and not Failed and os.clock() - From < (Moving and M.MovingWait or M.Wait) do task.wait(0.1) end
                M.Last = Failed or (Sent and "NoAnswer" or "Error")
                if not Live() then return end
                M.Log("fail " .. tostring(M.Last) .. (Why and (" " .. tostring(Why):sub(1, 60)) or ""))
                M.ClearPrompt()
                pcall(Teleport.TeleportCancel, Teleport)
                Bad = 0
                task.wait(math.max(1, tonumber(Options.RetryWait) or M.RetryWait))
                continue
            end
            local Pick = M.Next(Options, Tried)
            if not Live() then return end
            Failed, Moving, Why = nil, false, nil
            if Options.OnTry then pcall(Options.OnTry, Try, Pick) end
            M.Log(("try %d %s %s"):format(Try, tostring(Options.Mode), Pick and ("%s soon=%s %s/%s"):format(Pick.id:sub(1, 8),
                tostring(Pick.soon), tostring(Pick.playing), tostring(Pick.maxPlayers)) or "none"))
            if Pick then
                Tried[Pick.id] = true
                M.TryAt = os.clock() -- Auto Rejoin leaves the error prompt of a failed try alone
                -- before sending: once it works this script is gone
                M.Mark(Pick.id)
                local Sent = pcall(function() Teleport:TeleportToPlaceInstance(game.PlaceId, Pick.id, Me) end)
                local From = os.clock()
                while Sent and Live() and not Failed and os.clock() - From < (Moving and M.MovingWait or M.Wait) do task.wait(0.1) end
                M.Last = Failed or (Sent and "NoAnswer" or "Error")
                if not Live() then return end
                M.Mark(Pick.id, M.FailedFor)
                M.Log("fail " .. tostring(M.Last) .. (Why and (" " .. tostring(Why):sub(1, 60)) or ""))
                Bad = (M.Last == "NoAnswer" or M.Last == "Failure" or M.Last == "IsTeleporting") and Bad + 1 or 0
                if Options.OnFail then pcall(Options.OnFail, Try, M.Last) end
                M.ClearPrompt()
                -- measured 2026-12-08: try 1 got no answer, then all 8 tries failed IsTeleporting (Roblox still holds the
                -- first request) = cancel it before the next try
                if M.Last == "NoAnswer" or M.Last == "IsTeleporting" then pcall(Teleport.TeleportCancel, Teleport) end
                -- Flooded = too many teleports / IsTeleporting = the last one is still running / else Join Retry Delay
                -- (user 2026-12-03: joins back to back into full servers jam Roblox's prompt)
                local Gap = math.max(1, tonumber(Options.RetryWait) or M.RetryWait)
                task.wait((M.Last == "Flooded" or M.Last == "IsTeleporting") and math.max(6, Gap) or Gap)
            else
                -- nothing new right now: servers fill and empty all the time, ask again
                M.Last = "NoNewServer"
                M.GameList = nil
                task.wait(M.EmptyWait)
            end
        end
    end)
    for _, Each in ipairs(Connections) do Each:Disconnect() end
    M.Busy = false
    if not Ok then warn("[ValkyrieHub] Server hop: " .. tostring(Err)) end
    return false
end

-- countdown popup (right edge) before a hop: "off" / "now" / "timeout" / "cancel" (Check() turned false)
-- plain Instances: the queued sea-hop step uses it too, where the hub UI is not loaded. Drawn like a Milenium
-- section card (outline / inline / header + hairline, Inter SemiBold, 3px element buttons) in the colours of the
-- theme picked in the hub: Texts.Theme carries them as {r, g, b} (JSON-safe for the queued step)
M.Look = {
    accent = { 35, 175, 220 }, section_outline = { 20, 26, 42 }, section = { 12, 15, 23 }, section_header = { 10, 13, 21 },
    separator = { 27, 34, 52 }, element = { 22, 28, 42 }, tab_button = { 24, 31, 48 }, text = { 240, 244, 250 },
    text_info = { 136, 146, 164 }, text_hover = { 110, 200, 210 },
}
function M.Prompt(Seconds, Texts, Check)
    Texts = Texts or {}
    local TweenService = game:GetService("TweenService")
    local Look = {}
    for Role, Rgb in pairs(M.Look) do
        local Own = type(Texts.Theme) == "table" and Texts.Theme[Role]
        local Use = type(Own) == "table" and tonumber(Own[1]) and Own or Rgb
        Look[Role] = Color3.fromRGB(Use[1], Use[2], Use[3])
    end
    local Inter = Font.new("rbxassetid://12187365364", Enum.FontWeight.SemiBold, Enum.FontStyle.Normal)
    local Thai = nil
    if type(Texts.ThaiFont) == "string" then
        pcall(function() Thai = Font.new(Texts.ThaiFont, Enum.FontWeight.SemiBold, Enum.FontStyle.Normal) end)
    end
    local Parent = nil
    pcall(function() Parent = gethui and gethui() end)
    Parent = Parent or game:GetService("CoreGui")
    pcall(function()
        local Old = Parent:FindFirstChild("ValkyrieHopPrompt")
        if Old then Old:Destroy() end
    end)
    local Gui = Instance.new("ScreenGui")
    Gui.Name, Gui.ResetOnSpawn, Gui.DisplayOrder = "ValkyrieHopPrompt", false, 999999
    Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    if not pcall(function() Gui.Parent = Parent end) or not Gui.Parent then
        Gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
    end
    local function Make(Class, Props, Into)
        local Item = Instance.new(Class)
        for Key, Value in pairs(Props) do Item[Key] = Value end
        Item.Parent = Into
        return Item
    end
    local function Round(Item, Radius) Make("UICorner", { CornerRadius = UDim.new(0, Radius) }, Item) return Item end
    local function Text(Props, Into)
        Props.BackgroundTransparency, Props.BorderSizePixel = 1, 0
        Props.FontFace = (Thai and tostring(Props.Text):find("\224[\184\185]")) and Thai or Inter
        return Make("TextLabel", Props, Into)
    end

    local Width, Height = 300, 132
    -- right edge, mid height: the game's HUD fills the bottom corners (weapon / skill panel bottom right)
    local Outline = Round(Make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 24, 0.5, 0),
        Size = UDim2.fromOffset(Width, Height), BackgroundColor3 = Look.section_outline, BorderSizePixel = 0, Active = true }, Gui), 10)
    local Fade = Make("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, GroupTransparency = 1 }, Outline)
    local Inline = Round(Make("Frame", { Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2),
        BackgroundColor3 = Look.section, BorderSizePixel = 0 }, Fade), 10)
    local Head = Round(Make("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Look.section_header, BorderSizePixel = 0 }, Inline), 7)
    Make("Frame", { Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Look.separator, BorderSizePixel = 0 }, Head)
    Make("ImageLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 7), Size = UDim2.fromOffset(16, 16),
        Image = "rbxassetid://" .. tostring(Texts.Logo or "113618080375475"), ScaleType = Enum.ScaleType.Fit }, Head)
    Text({ Text = Texts.Title or "Server Hop", TextSize = 12, TextColor3 = Look.text, TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.fromOffset(32, 1), Size = UDim2.new(1, -44, 1, 0) }, Head)

    local Reason = Texts.Reason ~= "" and Texts.Reason or nil
    local Body = Text({ Text = "", TextSize = 13, TextColor3 = Look.text, TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.fromOffset(12, 40), Size = UDim2.new(1, -24, 0, 16) }, Inline)
    local Why = Text({ Text = Reason or "", TextSize = 12, TextColor3 = Look.text_info, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(12, 58), Size = UDim2.new(1, -24, 0, 15) }, Inline)
    Why.Visible = Reason ~= nil
    local Track = Round(Make("Frame", { Position = UDim2.fromOffset(12, 80), Size = UDim2.new(1, -24, 0, 3),
        BackgroundColor3 = Look.separator, BorderSizePixel = 0 }, Inline), 999)
    local Fill = Round(Make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Look.accent, BorderSizePixel = 0 }, Track), 999)

    local Result = nil
    local function Button(Label, Side, Value, Main)
        local Item = Round(Make("TextButton", { AutoButtonColor = false, Text = "", BorderSizePixel = 0,
            Position = Side == 0 and UDim2.fromOffset(12, 93) or UDim2.new(0.5, 4, 0, 93), Size = UDim2.new(0.5, -16, 0, 28),
            BackgroundColor3 = Look.element }, Inline), 3)
        local Name = Text({ Text = Label, TextSize = 13, TextColor3 = Main and Look.accent or Look.text, Size = UDim2.fromScale(1, 1) }, Item)
        local Rest = Name.TextColor3
        local function To(Obj, Props) TweenService:Create(Obj, TweenInfo.new(0.18, Enum.EasingStyle.Quad), Props):Play() end
        Item.MouseEnter:Connect(function() To(Item, { BackgroundColor3 = Look.tab_button }) To(Name, { TextColor3 = Main and Look.text_hover or Look.text }) end)
        Item.MouseLeave:Connect(function() To(Item, { BackgroundColor3 = Look.element }) To(Name, { TextColor3 = Rest }) end)
        Item.Activated:Connect(function()
            Name.TextColor3 = Look.accent
            Result = Result or Value
        end)
    end
    Button(Texts.Off or "Turn Off Hop", 0, "off")
    Button(Texts.Now or "Hop Now", 1, "now", true)

    local Slide = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    TweenService:Create(Outline, Slide, { Position = UDim2.new(1, -20, 0.5, 0) }):Play()
    TweenService:Create(Fade, Slide, { GroupTransparency = 0 }):Play()
    local Ends = os.clock() + Seconds
    while not Result do
        local Left = Ends - os.clock()
        if Left <= 0 then Result = "timeout" break end
        if Check and not Check() then Result = "cancel" break end
        Body.Text = (Texts.Body or "Hopping server in %ds"):format(math.ceil(Left))
        if Thai and Body.Text:find("\224[\184\185]") then Body.FontFace = Thai end
        Fill.Size = UDim2.fromScale(math.clamp(Left / Seconds, 0, 1), 1)
        task.wait(0.1)
    end
    pcall(function()
        local Out = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        TweenService:Create(Fade, Out, { GroupTransparency = 1 }):Play()
        TweenService:Create(Outline, Out, { Position = UDim2.new(1, 24, 0.5, 0), BackgroundTransparency = 1 }):Play()
        task.delay(0.25, function() pcall(function() Gui:Destroy() end) end)
    end)
    return Result
end

return M
]====]
Boss.Hops = loadstring(Boss.HopBody)()
pcall(Boss.Hops.Mark, game.JobId) -- however we got here (hop / sea travel / Roblox), it is not hopped back into

-- ผู้ใช้ 2026-11-21: "เช็คแล้วไม่เจอ ย้ายได้เลย" -> เช็คหลัง hub เริ่ม 2 วิ (ตัวละคร+โมเดลเข้าครบ) / เวลารอก่อนย้าย = Hop Delay + ป็อปอัพใน Boss.Hop
Boss.HopReadyAt = os.clock() + 2
function Boss.HopReady() return os.clock() >= Boss.HopReadyAt end
Boss.HopAgainAt = 0 -- loops ask every 0.5-2s: one hop at a time, 5s rest after a hop that failed every try

-- user 2026-12-03: Hop Delay seconds + popup before every automatic hop (Turn Off Hop / Hop Now / time up = hop)
-- StaffHop stays out of the list (and hops without the popup)
Boss.HopKeys = { "ItemHop", "BossHop", "SeaEventHop", "FruitFinderHop", "ServerAgeHop", "BountyHop", "AutoHopTimer", "DungeonHopBusy" }
function Boss.AnyHopOn()
    for _, Key in ipairs(Boss.HopKeys) do
        if Config()[Key] then return true end
    end
    return false
end
function Boss.SetHopDelay(Value, Other)
    Value = tonumber(Value)
    if not Value or Config().HopDelay == Value then return end
    Config().HopDelay = Value
    SaveConfiguration()
    local Set = Library.SetFlags and Library.SetFlags[Other]
    if Set then pcall(Set, Value) end
end
function Boss.HopOff()
    for _, Key in ipairs(Boss.HopKeys) do
        if Config()[Key] then
            local Set = Library.SetFlags and Library.SetFlags["KL" .. Key]
            if Set then pcall(Set, false) end
            Config()[Key] = false
        end
    end
    SaveConfiguration()
end
-- the hub's current theme for the hop popup, as {r, g, b} per role (the queued step gets it through JSON)
function Boss.HopTheme()
    local Ok, _, Theme = pcall(function() return LibraryMilenium:get_theme() end)
    if not (Ok and type(Theme) == "table") then return nil end
    local Out = { }
    for Role in pairs(Boss.Hops.Look) do
        local Color = Theme[Role]
        if typeof(Color) == "Color3" then
            Out[Role] = { math.floor(Color.R * 255 + 0.5), math.floor(Color.G * 255 + 0.5), math.floor(Color.B * 255 + 0.5) }
        end
    end
    return Out
end
function Boss.HopTexts(Message)
    return {
        Title = Library.Tr("Server Hop"), Off = Library.Tr("Turn Off Hop"), Now = Library.Tr("Hop Now"),
        Body = Library.Tr("Hopping server in %ds"), Reason = Message and Library.Tr(Message) or "",
        Theme = Boss.HopTheme(), Logo = IconValkyrie, ThaiFont = LibraryMilenium and LibraryMilenium.thai_font_family or nil,
    }
end

-- dim prompt overlay left behind with no error box (see M.Unstick) = nothing can be clicked: put it back after 2s
task.spawn(function()
    local Stuck = 0
    while Alive() do
        local Overlay = Boss.Hops.Overlay()
        local Dim = Overlay and not Boss.Hops.BoxShown(Overlay) and (Overlay.BackgroundTransparency < 1 or Overlay.Active)
        Stuck = Dim and Stuck + 1 or 0
        if Stuck >= 2 and Boss.Hops.Unstick() then
            Boss.Hops.Log("hub: overlay stuck - reset")
            Stuck = 0
        end
        task.wait(1)
    end
end)

function Boss.Hop(Message, Options)
    if Boss.HopStarting or Boss.Hops.Busy or os.clock() < Boss.HopAgainAt then return end
    Boss.HopStarting = true
    Options = Options or { }
    task.spawn(function()
        local Delay = Options.Now and 0 or math.max(0, tonumber(Config().HopDelay) or 0)
        if Delay > 0 then
            local Pick = Boss.Hops.Prompt(Delay, Boss.HopTexts(Message), function() return Alive() and Boss.AnyHopOn() end)
            if Pick == "off" then
                Boss.HopOff()
                Library:Notify("Valkyrie Hub", "Server hop turned off", 5)
            end
            if Pick == "off" or Pick == "cancel" then
                Boss.HopStarting, Boss.HopAgainAt = nil, os.clock() + 5
                return
            end
        end
        Boss.Hops.Log("hub: " .. tostring(Message))
        Library:Notify("Valkyrie Hub", Message or "Hopping server", 3)
        pcall(QueueLoader)
        local Ok, Err = pcall(Boss.Hops.Run, {
            Mode = Options.Mode, Keep = Options.Keep, By = Options.By, Strict = Options.Strict, Known = Options.Known,
            Scout = Options.Scout, ScoutLast = Options.ScoutLast, Alive = Alive, RetryWait = Config().HopRetryDelay,
            OnTry = function(Try, Pick)
                local Where = "Waiting for a server you haven't been to"
                if Pick then
                    Where = ("%s %s/%s"):format(Library.Tr("Joining"), tostring(Pick.playing or "?"), tostring(Pick.maxPlayers or "?"))
                    if Pick.region then Where = Where .. "  " .. tostring(Pick.region) end
                    if Try > 1 then Where = ("%s  (%d)"):format(Where, Try) end
                end
                Library:Notify("Valkyrie Hub", Where, 3)
            end,
            OnFail = function(_, Why)
                Library:Notify("Valkyrie Hub", Why == "GameFull" and "Server full - trying another" or "Join failed - trying another", 3)
            end,
        })
        if not Ok then warn("[ValkyrieHub] Server hop: " .. tostring(Err)) end
        Boss.HopStarting, Boss.HopAgainAt = nil, os.clock() + 5
    end)
end

function Farm.On()
    return Alive() and (Config().AutoFarmLevel or Config().AutoFarmMob or Boss.AnyOn() or Farm.Plan ~= nil or Farm.Chest ~= nil
        or (Boss.ChestHoldPoint and Boss.ChestHoldPoint() ~= nil)
        or (Sea and Sea.Solo ~= nil and Sea.Solo.Parent ~= nil)) and true or false
end

---- Auto Farm Level, like Haze Sea: the level table (Game.LevelConfig) + one function per step ----
--
--   CheckLevel        best entry of this sea for the level
--   CurrentEntry      that, or the fallback while its boss respawns
--   FindFallback      best normal quest under a boss
--   WaitPos / ArrivedAtSpot   where an entry is waited for
--   QuestMatches / AcceptQuest / CancelQuest
--   QuestStep         keeps the quest log on the entry
--   LevelStep         what Farm.Step hunts

-- mob never spawned here = skipped for a while (measured 2026-11-14: Kill 4 Dead Troupe Captain stayed empty and the
-- farm hung): stood at its spot MobWait seconds without one = MobSkip, searched every ring without one = MissingFor
Farm.Missing = { }
Farm.MissingFor = 300
Farm.MobWait = 25
Farm.MobSkip = 60

function Farm.SkipQuest(Name, Seconds)
    Farm.Missing[Name] = os.clock() + (Seconds or Farm.MissingFor)
end

function Farm.IsMissing(Name)
    local Until = Farm.Missing[Name]
    return Until ~= nil and os.clock() < Until
end

-- Quest bosses only exist while a player is near their spawn and respawn 30-40s after dying (measured Third Sea
-- 2026-11-21: from the Forgotten Coliseum Quest 1 island Abyssal Swordsman 4750 / Tempest / Inferno were never in
-- workspace.Monster.Boss, so Lv. 4762 farmed Deepfire Combatant 4550). A boss with a known spawn counts as available.
-- Rotation like Haze Sea (user 2026-11-21): fly to the boss spawn; not up after BossWait seconds there = farm the
-- best normal quest below it for BossHold seconds, then look again. Boss in sight = drop the filler, take the boss.
Farm.BossWait = 5
Farm.BossHold = 45
Farm.SpotRadius = 250
Farm.BossWaitAt = { }
Farm.Filler = nil -- { Boss = boss quest name, Quest = filler entry, Until = os.clock() }

function Farm.EntryOf(Name)
    for _, Entry in ipairs(Game.QuestList()) do
        if Entry.Name == Name then return Entry end
    end
    return nil
end

function Farm.FindEntryByMob(Mob)
    for _, Entry in ipairs(Game.QuestList()) do
        if Entry.Mob == Mob then return Entry end
    end
    return nil
end

function Farm.BossUp(Entry, From)
    return Game.FindMob({ [Entry.Mob] = true }, From) ~= nil
end

function Farm.CheckLevel(Level, From)
    Level = Level or Game.Level()
    for _, Entry in ipairs(Game.QuestList()) do
        if Entry.Level <= Level and not Farm.IsMissing(Entry.Name) then
            if not Entry.Boss or Entry.Pos then return Entry end
            if Farm.BossUp(Entry, From) then return Entry end
            -- not in the table (added by a game update): the game knows where a quest boss spawns even while it is
            -- dead / no answer = raid boss, taken only while it is up
            if not Entry.Raid then
                if Game.Spawns[Entry.Mob] then return Entry end
                local Found = Game.EntityLocation(Entry.Mob)
                if Found then
                    Game.MarkSpawn(Entry.Mob, Found)
                    return Entry
                end
            end
        end
    end
    return nil
end

function Farm.FindFallback(BossEntry, Level)
    Level = Level or Game.Level()
    for _, Entry in ipairs(Game.QuestList()) do
        if not Entry.Boss and Entry.Level < BossEntry.Level and Entry.Level <= Level and not Farm.IsMissing(Entry.Name) then
            return Entry
        end
    end
    return nil
end

function Farm.WaitPos(Entry)
    return Entry.Pos or Game.Spawns[Entry.Mob]
end

function Farm.ArrivedAtSpot(Entry, From)
    local Spot = Farm.WaitPos(Entry)
    return Spot ~= nil and From ~= nil and (Spot - From).Magnitude <= Farm.SpotRadius
end

function Farm.CurrentEntry(From)
    local Want = Farm.CheckLevel(Game.Level(), From)
    if not (Want and Want.Boss) then
        Farm.Filler = nil
        return Want
    end
    if Farm.BossUp(Want, From) then
        Farm.Filler, Farm.BossWaitAt[Want.Name] = nil, nil
        return Want
    end
    local Filler = Farm.Filler
    if Filler and Filler.Boss == Want.Name and os.clock() < Filler.Until and not Farm.IsMissing(Filler.Quest.Name) then
        return Filler.Quest
    end
    Farm.Filler = nil
    if not Farm.ArrivedAtSpot(Want, From) then
        Farm.BossWaitAt[Want.Name] = nil
        return Want
    end
    Farm.BossWaitAt[Want.Name] = Farm.BossWaitAt[Want.Name] or os.clock()
    if os.clock() - Farm.BossWaitAt[Want.Name] < Farm.BossWait then return Want end
    Farm.BossWaitAt[Want.Name] = nil
    local Fallback = Farm.FindFallback(Want)
    if not Fallback then return Want end
    Farm.Filler = { Boss = Want.Name, Quest = Fallback, Until = os.clock() + Farm.BossHold }
    return Fallback
end

function Farm.QuestMatches(Entry)
    return Entry ~= nil and LocalPlayer.CurrentQuest.Value == Entry.Name
end

function Farm.CancelQuest()
    local Remote = Game.Remote("Functions", "EtcFunction")
    if Remote then pcall(function() Remote:InvokeServer("CancelQuest", { }) end) end
end

function Farm.AcceptQuest(Entry)
    if os.clock() - Farm.LastTake < 1 then return end
    Farm.LastTake = os.clock()
    local Remote = Game.Remote("Functions", "Quest")
    if Remote then pcall(function() Remote:InvokeServer("take", Entry.Name) end) end
end

-- คืนชื่อมอนของเควสที่ทำอยู่ + ตำแหน่งสำรอง (NPC) ไว้ลอยรอ + entry ในตาราง
-- ถือเควสเดิมอยู่ก็ต้องคืน NPC ด้วย: มอนเกิดเฉพาะใกล้ผู้เล่น (วัดสด: Dead Troupe Captain ไม่มีในแมพเลย
-- ตอนยืนห่าง 14k studs) - ไม่มีจุดรอ = ยืนนิ่งไม่ตี
-- user 2026-12-06: holding any other quest (daily, half-done, higher level, other feature's) = take the current
-- priority's quest over it right away. "take" replaces the held quest itself (measured: no CancelQuest needed)
function Farm.QuestStep(From)
    local Want = Farm.CurrentEntry(From)
    local Current = LocalPlayer.CurrentQuest.Value
    if not Want then
        local Data = Current ~= "" and Game.QuestData(Current)
        local Mob = Data and type(Data.Mob) == "string" and Data.Mob
        if not (Mob and Current:sub(1, 5) == "Kill " and not Farm.IsMissing(Current)) then return nil end
        Farm.Quest = Current
        local Entry = Farm.EntryOf(Current)
        return Mob, Entry and Entry.Npc, Entry
    end
    if not Farm.QuestMatches(Want) then Farm.AcceptQuest(Want) end
    Farm.Quest = Want.Name
    return Want.Mob, Want.Npc, Want
end

-- normal mob: standing on its spot and not one shows up = skip it for a minute, farm the quest below
function Farm.WatchSpot(Entry, From)
    if not Entry or Entry.Boss or not Farm.ArrivedAtSpot(Entry, From) or Game.FindMob({ [Entry.Mob] = true }, From) then
        Farm.Waiting = nil
        return
    end
    if not Farm.Waiting or Farm.Waiting.Name ~= Entry.Name then Farm.Waiting = { Name = Entry.Name, At = os.clock() } end
    if os.clock() - Farm.Waiting.At < Farm.MobWait then return end
    Farm.Waiting = nil
    Farm.SkipQuest(Entry.Name, Farm.MobSkip)
end

function Farm.LevelStep(From)
    local Mob, Npc, Entry = Farm.QuestStep(From)
    Farm.WatchSpot(Entry, From)
    return Mob, Npc
end

-- จุดค้นหา: NPC ก่อน แล้ววงรัศมี 400 / 800 / 1200 วงละ 8 จุด (วัดสด: มอนเกิดเมื่อผู้เล่นเข้าใกล้ไม่กี่ร้อย studs)
Farm.SearchRings = { 400, 800, 1200 }
Farm.SearchDwell = 3
function Farm.SearchPoint(Key, Center)
    if Farm.SearchKey ~= Key then Farm.SearchKey, Farm.SearchIndex, Farm.SearchAt = Key, 1, os.clock() end
    if os.clock() - Farm.SearchAt >= Farm.SearchDwell then
        Farm.SearchIndex, Farm.SearchAt = Farm.SearchIndex + 1, os.clock()
    end
    local Index = Farm.SearchIndex
    if Index == 1 then return Center end
    local Radius = Farm.SearchRings[(Index - 2) // 8 + 1]
    if not Radius then return nil end
    local Angle = ((Index - 2) % 8) / 8 * math.pi * 2
    return Center + Vector3.new(math.cos(Angle) * Radius, 0, math.sin(Angle) * Radius)
end

-- sea bosses: no height slider (user 2026-11-29 "ให้ hub ปรับที่ดีที่สุดให้") -> stand Farm.SeaClear above the top of
-- the body right over its root (ray down onto the model only), never under Farm.WaterY. Distance from the root centre
-- is no measure here: Hydra's Body centre is Y -35 (top +39), FuryTentacle is a 416-tall column with its root halfway.
-- How far above: measured 2026-11-29 per 10s window (dps / HP lost) - SeaDragon clear 8 = 7.9k / 23.6k, 60 = 3.7k / 28k
-- (died next window), 100 = 4.6k / 7.5k, 140 = 3.8k / 5k, 180 = 1.5k / 0; Eldritch Crab same dps 3..57, hit only close.
-- -> always fight close, no low-health retreat (user 2026-11-29: "ไม่ต้องสนปล่อยตายไปเลย" - a retreat stood far away
-- doing nothing, health comes back ~0.3%/s).
Farm.SeaClear = 8
Farm.SeaTop = { }
function Farm.SeaHeight(Model)
    local Root = Model and Game.MobRoot(Model)
    if not Root then return 45 end
    local Cache = Farm.SeaTop
    if Cache.Model ~= Model or os.clock() - Cache.At > 0.5 then
        local Params = RaycastParams.new()
        Params.FilterType = Enum.RaycastFilterType.Include
        Params.FilterDescendantsInstances = { Model }
        local Hit = workspace:Raycast(Root.Position + Vector3.new(0, 800, 0), Vector3.new(0, -1600, 0), Params)
        local Offset
        if Hit then
            Offset = Hit.Position.Y - Root.Position.Y
        else
            -- parts with CanQuery off: top of the bounding box instead
            local Ok, Box, Size = pcall(Model.GetBoundingBox, Model)
            Offset = Ok and (Box.Position.Y + Size.Y / 2 - Root.Position.Y) or Root.Size.Y / 2
        end
        Cache.Model, Cache.At, Cache.Offset = Model, os.clock(), Offset
    end
    local Height = Cache.Offset + Farm.SeaClear
    -- not under the water line (Farm.Pin clamps too, this keeps Reach right)
    return math.max(Height, Farm.WaterY - Root.Position.Y, Farm.SeaClear)
end
function Farm.SeaStand(Model)
    Farm.HeightOverride = Farm.SeaHeight(Model)
    Farm.Reach = Farm.HeightOverride + 160
end

function Farm.Step()
    local Character, Root = Game.Character()
    if not Character then
        Farm.Target, Farm.Hover = nil, nil
        return
    end

    -- Auto Boss: บอสที่เลือกเกิด = ตีก่อน (Stop Farm For Boss ปิด = รอจนไม่มีฟาร์มอื่นเปิดอยู่)
    -- บอสทะเล (Sea Event / Sea Boss / Galleon) ยืนบนตัวบอสเอง (Farm.SeaStand) + ระยะตีไกลขึ้น
    Farm.HeightOverride, Farm.Reach, Farm.Above, Farm.Anchor, Farm.Spin = nil, 40, nil, nil, nil
    if Boss.Summoning then
        Farm.Target, Farm.Hover = nil, nil
        return
    end

    -- Avoid Players: มีคนอื่นเข้าใกล้ = ลอยสูงรอ (ไม่ตี) จนเขาไป
    local Avoid = Pvp and Pvp.AvoidPoint and Pvp.AvoidPoint(Root.Position)
    if Avoid then
        Farm.Target, Farm.Hover, Farm.Chest = nil, Avoid - Vector3.new(0, (tonumber(Config().PositionHeight) or 8) + 15, 0), nil
        return
    end

    -- Tentacle ที่เราเรียก (SoloDamage = เรา) อยู่ได้จำกัดเวลา -> ตีก่อนทุกอย่าง (ก่อนหีบ / รอหีบ: ฆ่า Tentacle ตัวแรกแล้วเดิมลอยรอหีบ 45 วิ)
    local Solo = Sea and Sea.SoloTentacle and Sea.SoloTentacle()
    if Solo then
        Sea.BusyAt = os.clock()
        Farm.SeaStand(Solo)
        Farm.Target, Farm.Hover = Solo, nil
        return
    end

    -- หีบบอสทะเล: ยืนทับแล้ว touch (ก่อนทุกอย่าง หีบอยู่ไม่นาน)
    local Chest = Boss.ChestTarget()
    Farm.Chest = Chest
    if Chest then
        Farm.Target, Farm.Hover = nil, nil
        -- อยู่ในร่างแปลง = ปลดร่างก่อน (ลอยรอเหนือหีบ ยังไม่เดินชน)
        if Skill.Untransform() then
            -- เวลาปลดร่างไม่นับเป็นเวลาลองเปิดหีบ
            if Chest.Parent then Boss.ChestTried[Chest.Parent] = os.clock() end
            Farm.Chest, Farm.Hover = nil, Chest.Position
            return
        end
        Boss.OpenChest(Chest)
        return
    end
    -- waiting for a chest only once nothing picked is left to fight: a Kraken is 5-7 FuryTentacle, the first one we
    -- hit died and the hub hovered 45s at its spot while the rest lived (measured 2026-11-29)
    local Hold = Boss.ChestHoldPoint()
    if Hold and not (Boss.AnyOn() and Boss.Pick(Root.Position)) then
        Farm.Target, Farm.Hover = nil, Hold
        return
    end

    -- Auto Sea 2 / 3 (Sea.Step ตั้ง Farm.Plan) มาก่อนบอส/ฟาร์ม: Target = ตีตัวนี้ / Mobs = ไล่มอน /
    -- Stand / Chop = Farm.Pin ยืนเอง (Chop ตี M1 ใส่ต้นไม้)
    local Plan = Farm.Plan
    if Plan then
        Farm.Target, Farm.Hover = nil, nil
        if Plan.Weapon then Game.WeaponKind, Game.WeaponKindUntil = Plan.Weapon, os.clock() + 1 end
        Farm.Above, Farm.Spin = Plan.Above, Plan.Spin
        if Plan.Find then
            -- หาเป้าเองทุกรอบ Farm.Step (0.2 วิ) / ไม่มีเป้า + Hold = ค้างตำแหน่งเดิม (ไม่ปล่อยตัวที่ทะลุพื้นร่วง)
            Farm.Target = Plan.Find(Root.Position)
            if Farm.Target or not Plan.Hold then
                Farm.HoldAt = nil
            elseif not Farm.HoldAt then
                Farm.HoldAt = Root.Position
            end
        elseif Plan.Target then
            Farm.Target = Game.MobRoot(Plan.Target) and Plan.Target or nil
        elseif Plan.Mobs and Plan.Rotate then
            Farm.Rotate(Plan.Mobs, Root.Position)
        elseif Plan.Mobs then
            Farm.Chase(Plan.Mobs, Plan.Npc, Root.Position, nil)
        end
        if Plan.Sea then Farm.SeaStand(Farm.Target) end
        if Plan.FinishWeapon then Farm.FinishWith(Plan.FinishWeapon) end
        return
    end

    -- boss vs farm: Priority page order (a boss category above Auto Farm Level / Mob interrupts it)
    local Busy = Config().AutoFarmLevel or Config().AutoFarmMob
    local Prio = Systems.Priority
    local BossTarget
    if Prio and Prio.Boss then
        BossTarget = Prio.Boss(Root.Position)
    else
        BossTarget = Boss.AnyOn() and (Config().BossInterrupt or not Busy) and Boss.Pick(Root.Position)
    end
    if BossTarget then
        if Boss.Current and Boss.Current.Sea then Farm.SeaStand(BossTarget) end
        Farm.Target, Farm.Hover = BossTarget, nil
        return
    end

    local Names, Npc = { }, nil
    if Config().AutoFarmLevel then
        local Mob, Giver = Farm.LevelStep(Root.Position)
        if Mob then Names[Mob] = true end
        Npc = Giver
    elseif Config().AutoFarmMob then
        for _, Name in ipairs(Config().FarmMobs or { }) do Names[Name] = true end
    end

    -- Sea King ออกแล้ว (UNLEASHED) แต่ยังไม่มีโมเดล = ไปหาที่โซนของมันก่อนฟาร์ม (Stop Farm For Boss ปิด = รอจนไม่มีฟาร์ม)
    local SeaKingKey = ReplicatedStorage:GetAttribute("Hydra") == true and "HydraSeaKing" or "SeaKing"
    local SeaFirst = not Busy
        or (Prio and Prio.Rank and Prio.Rank("Boss:SeaEvent") < Prio.Rank("Farm"))
        or (not Prio and Config().BossInterrupt)
    local SeaPoint = Config().AutoSeaEvent and SeaFirst
        and Boss.SeaEventWanted()[SeaKingKey] and Boss.SeaSearchPoint()
    if SeaPoint then
        Farm.Target, Farm.Hover = nil, SeaPoint
        return
    end

    if next(Names) == nil then
        Farm.Target = nil
        Farm.Hover = Boss.AnyOn() and ((Config().AutoSeaEvent and Boss.SeaEventWanted()[SeaKingKey] and Boss.SeaSearchPoint())
            or Boss.WaitPoint()) or nil
        return
    end

    Farm.Chase(Names, Npc, Root.Position, Config().AutoFarmLevel and Farm.Quest)
end

-- target at FinishAt HP or less = force that weapon kind (fast swap off while forced) so it lands the last hits
Farm.FinishAt = 0.25
function Farm.FinishWith(Kind)
    local Target = Farm.Target
    local Model = Target and (Target:IsA("Model") and Target or Target.Parent)
    local Humanoid = Model and Model:FindFirstChildOfClass("Humanoid")
    if Humanoid and Humanoid.MaxHealth > 0 and Humanoid.Health / Humanoid.MaxHealth <= Farm.FinishAt then
        Game.WeaponKind, Game.WeaponKindUntil = Kind, os.clock() + 1
    end
end

-- ไล่มอนตามชื่อ: เจอ = ตี / ไม่เจอ = ลอยรอที่จุดเกิดที่รู้ -> ถามเกม (GetEntityLocation) -> บินวนหารอบ NPC เควส
-- Npc = ชื่อ NPC ใน AllNPC หรือ Vector3 / Quest = เควสที่ข้ามได้ถ้าหาครบทุกวงไม่เจอ
-- Gather Mobs like Haze Sea (user 2026-11-21): mobs spread out = hit each full-health one for TagHold seconds so it
-- aggroes and chases us; two or more within PackRadius = stand over the middle of that pack and hit them together.
-- AggroRadius 400 not Haze's 120: King Legacy quest mobs spawn far apart (Obsidian Seeker 2026-11-21: 3 alive at
-- 9 / 189 / 372 studs). Mobs are server-owned (isnetworkowner false) so they cannot be pulled, only aggroed.
-- Measured on Kill 8 Obsidian Seeker: 7 kills / 40s with or without it - few mobs alive, spawn rate is the limit.
Farm.AggroRadius, Farm.PackRadius, Farm.TagHold = 400, 20, 0.6
Farm.Tagged = setmetatable({ }, { __mode = "k" })
Farm.TagMob, Farm.TagUntil, Farm.Anchor = nil, 0, nil

-- Switch Target (user 2026-11-23): hit the mobs in turn, one after another every SwitchDelay, instead of staying
-- on one until it dies. The list is centred on a fixed point (SwitchCenter), not on the mob we stand on, or the
-- round would drift along a line of mobs and drop the ones behind. Farm.SwitchStep moves to the next one in the
-- attack loop, right before a swing; PickPack keeps the mob of the current turn while it lives.
Farm.SwitchSeq, Farm.SwitchCount = setmetatable({ }, { __mode = "k" }), 0
Farm.SwitchList, Farm.SwitchCenter, Farm.SwitchAt = nil, nil, 0

-- Models = living mobs -> the one after Current in first-seen order (wraps round; Current gone = the first)
function Farm.SwitchNext(Models, Current)
    local Seq = Farm.SwitchSeq
    for _, Model in ipairs(Models) do
        if not Seq[Model] then
            Farm.SwitchCount = Farm.SwitchCount + 1
            Seq[Model] = Farm.SwitchCount
        end
    end
    local Order = table.clone(Models)
    table.sort(Order, function(A, B) return Seq[A] < Seq[B] end)
    if #Order == 0 then return nil end
    for Index, Model in ipairs(Order) do
        if Model == Current then return Order[Index % #Order + 1] end
    end
    return Order[1]
end

function Farm.SwitchDelay()
    return math.clamp(tonumber(Config().SwitchDelay) or 0.2, 0.05, 2)
end

function Farm.SwitchStep()
    local List, Current = Farm.SwitchList, Farm.Target
    if not (Config().SwitchTarget and List and Current) or os.clock() < Farm.SwitchAt then return false end
    local Live, Held = { }, false
    for _, Each in ipairs(List) do
        if Game.MobRoot(Each.Model) then
            table.insert(Live, Each.Model)
            if Each.Model == Current then Held = true end
        end
    end
    -- the target is not ours (boss / plan picked it) = leave it alone
    if not Held then return false end
    Farm.SwitchAt = os.clock() + Farm.SwitchDelay()
    local Next = Farm.SwitchNext(Live, Current)
    if Next and Next ~= Current then
        Farm.Target, Farm.SwitchHeld = Next, Next
        return true
    end
    return false
end

-- Farm.SwitchHeld = the mob of the current turn: plan farms (Items / Material / Sea / Daily / Dungeon) clear
-- Farm.Target before every pick, so the turn went back to the nearest mob every 0.2s and never switched
function Farm.PickSwitch(Names, Lead, LeadRoot, Folders)
    local Center = Farm.SwitchCenter
    if not Center or (LeadRoot.Position - Center).Magnitude > Farm.AggroRadius then
        Center = LeadRoot.Position
        Farm.SwitchCenter = Center
    end
    local List = Game.FindMobs(Names, Center, Farm.AggroRadius, Folders)
    Farm.SwitchList = List
    local Held = Farm.Target or Farm.SwitchHeld
    for _, Each in ipairs(List) do
        if Each.Model == Held then
            Farm.SwitchHeld = Held
            return Held
        end
    end
    Farm.SwitchAt = os.clock() + Farm.SwitchDelay()
    Farm.SwitchHeld = Lead
    return Lead
end

function Farm.PickPack(Names, From, Folders)
    Farm.Anchor = nil
    local Lead = Game.FindMob(Names, From, Folders)
    local LeadRoot = Lead and Game.MobRoot(Lead)
    if LeadRoot and Config().SwitchTarget then return Farm.PickSwitch(Names, Lead, LeadRoot, Folders) end
    Farm.SwitchList, Farm.SwitchHeld = nil, nil
    if not (LeadRoot and Config().GatherMobs) then return Lead end
    local List = Game.FindMobs(Names, LeadRoot.Position, Farm.AggroRadius, Folders)

    local Best, BestCount, BestCenter = nil, 0, nil
    for _, A in ipairs(List) do
        local Sum, Count = Vector3.zero, 0
        for _, B in ipairs(List) do
            if (B.Root.Position - A.Root.Position).Magnitude <= Farm.PackRadius then
                Sum, Count = Sum + B.Root.Position, Count + 1
            end
        end
        if Count > BestCount then Best, BestCount, BestCenter = A, Count, Sum / Count end
    end
    if Best and BestCount > 1 then
        Farm.TagMob, Farm.Anchor = nil, BestCenter
        return Best.Model
    end

    for _, Each in ipairs(List) do
        if Each.Full and not Farm.Tagged[Each.Model] then
            if Farm.TagMob ~= Each.Model then
                Farm.TagMob, Farm.TagUntil = Each.Model, os.clock() + Farm.TagHold
            elseif os.clock() >= Farm.TagUntil then
                Farm.Tagged[Each.Model], Farm.TagMob = true, nil
            end
            return Each.Model
        end
    end
    Farm.TagMob = nil
    local Weakest = nil
    for _, Each in ipairs(List) do
        if not Weakest or Each.Health < Weakest.Health then Weakest = Each end
    end
    return Weakest and Weakest.Model or Lead
end

-- several mobs in one plan (item drops: every dropper of an island) spawn at different spots, and mobs only spawn
-- near players: spot cleared = go to the dropper fought longest ago instead of waiting at one spot (user 2026-12-07,
-- Shark's Fin: Tidal Warrior / Ocean Gladiator / Ripcurrent Raider spawns 600-900 studs apart)
Farm.Fought, Farm.SpotWait = { }, 6
function Farm.RotateSpot(Names, From)
    local Here = Farm.Spot and Names[Farm.Spot] and Game.Spawns[Farm.Spot]
    if Here then
        -- the wait counts from arriving there, not from picking it
        if From and (From - Here).Magnitude > 80 then Farm.SpotSince = os.clock() end
        if os.clock() - Farm.SpotSince < Farm.SpotWait then return Here end
    end
    local Best, BestAt
    for Name in pairs(Names) do
        if Game.Spawns[Name] then
            local At = Farm.Fought[Name] or 0
            if Name == Farm.Spot then At = At + 1e6 end
            if not Best or At < BestAt then Best, BestAt = Name, At end
        end
    end
    if Best and Best ~= Farm.Spot then Farm.Spot, Farm.SpotSince = Best, os.clock() end
    return Best and Game.Spawns[Best]
end

function Farm.Chase(Names, Npc, From, Quest)
    local Target = Farm.PickPack(Names, From)
    Farm.Target = Target
    if Target then
        Farm.Fought[Target.Name] = os.clock()
        Farm.Spot, Farm.SpotSince = Target.Name, os.clock()
        Farm.Hover = nil
        Farm.SearchKey = nil
        return
    end

    Farm.Hover = Farm.RotateSpot(Names, From)
    if Farm.Hover then
        Farm.SearchKey = nil
        return
    end

    for Name in pairs(Names) do
        local Found = Game.EntityLocation(Name)
        if Found then
            Game.MarkSpawn(Name, Found)
            Farm.Hover, Farm.SearchKey = Found, nil
            return
        end
    end

    local Center = typeof(Npc) == "Vector3" and Npc or (Npc and Game.NpcPosition(Npc))
    if not Center then return end
    local Point = Farm.SearchPoint(Quest or Npc, Center)
    if Point then
        Farm.Hover = Point
        return
    end
    if Quest then Farm.SkipQuest(Quest) end
    Farm.SearchKey = nil
    Farm.Hover = Center
end

-- Item rotation (Items.MobGroup, user 2026-12-09 "warp, check, fight, round and round"): fight only what is alive
-- around the spot we are at; spot cleared = straight on to the spot visited longest ago. Waiting at a cleared spot
-- kept the farm on one island, since mobs there respawn within seconds. On arrival, wait up to Farm.SpotWait for the
-- server to spawn them (mobs spawn only near players)
Farm.Visited, Farm.RotateRadius = { }, 300
function Farm.Rotate(Names, From)
    local Spot = Farm.Spot and Names[Farm.Spot] and Game.Spawns[Farm.Spot]
    if Spot then
        local Near = Game.FindMobs(Names, Spot, Farm.RotateRadius)
        if #Near > 0 then
            local Target = Farm.PickPack(Names, From)
            local Root = Target and Game.MobRoot(Target)
            if not (Root and (Root.Position - Spot).Magnitude <= Farm.RotateRadius) then
                table.sort(Near, function(A, B) return (A.Root.Position - From).Magnitude < (B.Root.Position - From).Magnitude end)
                Target, Farm.Anchor = Near[1].Model, nil
            end
            Farm.Target, Farm.Hover, Farm.SearchKey, Farm.RotateHit = Target, nil, nil, true
            Farm.Fought[Target.Name] = os.clock()
            return
        end
        if (From - Spot).Magnitude > 80 then Farm.SpotSince = os.clock() end
        if (From - Spot).Magnitude > 80 or (not Farm.RotateHit and os.clock() - Farm.SpotSince < Farm.SpotWait) then
            Farm.Target, Farm.Hover = nil, Spot
            return
        end
        Farm.Visited[Farm.Spot] = os.clock()
    end
    local Best, BestAt
    for Name in pairs(Names) do
        if Game.Spawns[Name] and Name ~= Farm.Spot then
            local At = Farm.Visited[Name] or 0
            if not Best or At < BestAt then Best, BestAt = Name, At end
        end
    end
    Best = Best or (Spot and Farm.Spot)
    Farm.Spot, Farm.SpotSince, Farm.RotateHit = Best, os.clock(), false
    Farm.Target, Farm.Hover = nil, Best and Game.Spawns[Best]
end

-- NPC ที่ให้เควสฆ่ามอนตัวนี้ (ไว้เป็นจุดค้นหา)
function Farm.NpcForMob(Name)
    local Entry = Farm.FindEntryByMob(Name)
    return Entry and Entry.Npc or nil
end

-- ตำแหน่งรอบเป้า (แบบ Anime Zero): Above / Below = ลอยบน/ใต้เป้าตาม Distance, Orbit = วนเป็นวงเหนือหัวเป้า
-- Behind (user 2026-11-23) = หลังเป้า ระดับเดียวกับลำตัว / Look = ทิศที่เป้าหัน (ตาม CFrame ทุกเฟรม)
-- ระยะห่างทุกตำแหน่ง = สไลเดอร์ Distance อันเดียว (PositionHeight) - user ไม่เอาสไลเดอร์แยกของ Behind
Farm.Angle = 0
-- Never exactly above / below the target (measured live 2026-12-02, Skull King): with X/Z identical, the game's M1
-- turns the character toward MouseHit flattened to our own height = the same point -> NaN CFrame (0.03 s after
-- "True Muramasa M1"). NaN replicates, the server flings us below FallenPartsDestroyHeight (-500), the root is
-- deleted and we die every ~7 s. Any horizontal gap avoids it; 0.75 studs keeps M1 / skills in reach.
Farm.StandNudge = Vector3.new(0.75, 0, 0)
function Farm.StandPoint(Position, Dt, Look)
    local C = Config()
    if Farm.Above then
        -- user 2026-12-07: dungeon fights spin around the target in every direction (around + over + under it)
        -- instead of standing still to be hit. Vertical swing runs at another rate than the turn so the path covers
        -- the whole sphere; capped below straight up / down (the NaN M1 turn, Farm.StandNudge)
        local Spin = Farm.Spin
        if Spin then
            Farm.Angle = (Farm.Angle + (Dt or 0) * Spin.Speed) % (math.pi * 200)
            local Turn, Tilt = Farm.Angle, math.sin(Farm.Angle * Spin.TiltRate) * Spin.TiltMax
            local Flat = math.cos(Tilt) * Spin.Radius
            return Position + Vector3.new(math.cos(Turn) * Flat, math.sin(Tilt) * Spin.Radius, math.sin(Turn) * Flat)
        end
        return Position + Farm.StandNudge + Vector3.new(0, Farm.Above, 0)
    end
    local Height = Farm.HeightOverride or tonumber(C.PositionHeight) or 8
    if C.AttackPosition == "Below" and not Farm.HeightOverride then
        return Position + Farm.StandNudge - Vector3.new(0, Height, 0)
    elseif C.AttackPosition == "Behind" and not Farm.HeightOverride then
        local Flat = Look and Vector3.new(Look.X, 0, Look.Z)
        if Flat and Flat.Magnitude > 0.01 then
            return Position - Flat.Unit * Height
        end
        return Position + Farm.StandNudge + Vector3.new(0, Height, 0)
    elseif C.AttackPosition == "Orbit" then
        local Radius = tonumber(C.OrbitRadius) or 6
        Farm.Angle = (Farm.Angle + Dt * (tonumber(C.OrbitSpeed) or 5) * 0.6) % (math.pi * 2)
        return Position + Vector3.new(math.cos(Farm.Angle) * Radius, Height, math.sin(Farm.Angle) * Radius)
    end
    return Position + Farm.StandNudge + Vector3.new(0, Height, 0)
end

---- Footer: invisible floor under the feet while pinned (user 2026-11-22, like Anime Zero) ----
--
-- Pinned in the air = Humanoid in Freefall ~99% of the frames, fall animation over the farm.
-- Collision group matters: it has to collide with our body (the Humanoid finds floors with the root's group) and not
-- with Default, or every plain ray hits the footer (mouse aim, skills that snap to the ground = climbing on itself).
-- Measured live: "Decoy" / "Plugin_Unselectable_Group" = 0 ray / mouse hits, Default = hit. No such group = no footer.
-- Thin (0.2): a 1 thick one reached into the head of the mob below and was sometimes taken for a ladder (Climbing).
-- A floor alone = missed hits (user 2026-11-22): standing, the Humanoid pulls the pitched body upright inside every
-- physics step (24 deg) and the server aims M1 from that -> 0.35-0.64 hits a swing, 0.6-0.8 without a floor.
-- So once it stands, EvaluateStateMachine is off until the footer goes: 0.004 deg, 0.64-1.13 hits, no fall animation.
-- Not before it stands, FloorMaterial would freeze on Air. FooterHide puts it back (death / walk / stop / unload).
Farm.Footer = { Size = Vector3.new(4, 0.2, 4), Groups = { "Decoy", "Plugin_Unselectable_Group" }, Picked = { }, Retry = { } }

function Farm.FooterGroup(Body)
    local Footer = Farm.Footer
    if Footer.Picked[Body] then return Footer.Picked[Body] end
    -- groups can register after the hub loads: a miss is looked up again every 3 s instead of cached for good
    if (Footer.Retry[Body] or 0) > os.clock() then return false end
    local Physics = game:GetService("PhysicsService")
    for _, Name in ipairs(Footer.Groups) do
        if Physics:IsCollisionGroupRegistered(Name) and Physics:CollisionGroupsAreCollidable(Name, Body)
            and not Physics:CollisionGroupsAreCollidable(Name, "Default") then
            Footer.Picked[Body] = Name
            return Name
        end
    end
    Footer.Retry[Body] = os.clock() + 3
    return false
end

function Farm.FooterRelease()
    local Held = Farm.Footer.Held
    if Held then
        Farm.Footer.Held = nil
        pcall(function() Held.EvaluateStateMachine = true end)
    end
end

function Farm.FooterHide()
    Farm.FooterRelease()
    local Part = Farm.Footer.Part
    if Part then
        Farm.Footer.Part = nil
        pcall(Part.Destroy, Part)
    end
end

function Farm.FooterPlace(Character, Root)
    local Humanoid = Character:FindFirstChildOfClass("Humanoid")
    -- seated = on a ship, the footer would shove it
    if not Humanoid or Humanoid.Health <= 0 or Humanoid.Sit then return Farm.FooterHide() end
    local Group = Farm.FooterGroup(Root.CollisionGroup)
    if not Group then return Farm.FooterHide() end
    local Footer = Farm.Footer
    local Part = Footer.Part
    if not (Part and Part.Parent) then
        Part = Instance.new("Part")
        Part.Name = "\0"
        Part.Size = Footer.Size
        Part.Anchored = true
        Part.CanCollide = true
        Part.CanTouch = false
        Part.Transparency = 1
        Part.CastShadow = false
    end
    if Part.CollisionGroup ~= Group then Part.CollisionGroup = Group end
    -- read every frame: transformations change the hip height / root size
    local Legs = Humanoid.RigType == Enum.HumanoidRigType.R6 and 2 or Humanoid.HipHeight
    Part.CFrame = CFrame.new(Root.Position - Vector3.new(0, Root.Size.Y / 2 + Legs + Footer.Size.Y / 2, 0))
    if not Part.Parent then Part.Parent = workspace end
    Footer.Part = Part
    if Footer.Held ~= Humanoid then
        Farm.FooterRelease()
        if Humanoid.FloorMaterial ~= Enum.Material.Air then
            Footer.Held = Humanoid
            Humanoid.EvaluateStateMachine = false
        end
    end
    -- on the footer but stuck in a fall state (anchored before it landed: fishing) = fall pose: stand it up
    if Footer.Held == Humanoid then
        local State = Humanoid:GetState()
        if State == Enum.HumanoidStateType.Freefall or State == Enum.HumanoidStateType.FallingDown then
            pcall(Humanoid.ChangeState, Humanoid, Enum.HumanoidStateType.Running)
        end
    end
end

Farm.WaterY = 4
-- ตรึงตัวละครที่จุดรอบเป้า หันเข้าหาเป้า + ทะลุกำแพง ทุกเฟรม / ไม่มีเป้า = ลอยสูงรอที่จุดเกิด
function Farm.Pin(Dt)
    local Character, Root = Game.Character()
    if not Root then return Farm.FooterHide() end
    -- แผนนิ่ง (ตกปลา) จบแล้ว = ปลด anchor
    if Farm.Anchored and not (Farm.Plan and Farm.Plan.Still) then
        if Farm.LandHook then pcall(Farm.LandHook) end
        pcall(function() Farm.Anchored.Anchored = false end)
        Farm.Anchored = nil
    end
    local Goal
    local TargetRoot = Farm.Target and Game.MobRoot(Farm.Target)
    if Boss.Summoning then
        TargetRoot = nil
        Goal = CFrame.new(Boss.Summoning + Vector3.new(0, 4, 0))
    elseif Farm.Chest and Farm.Chest.Parent then
        TargetRoot = nil
        if Boss.IslandWalk(Character, Root, Farm.Chest) then
            Farm.FooterHide()
            Aim.Point = nil
            return
        end
        Goal = Farm.Chest.CFrame
    elseif TargetRoot and Dodge and Dodge.Active() then
        Goal = CFrame.lookAt(Dodge.Point(Root, TargetRoot), TargetRoot.Position)
    -- sea bosses (HeightOverride) cast from the stand above: level with Hydra's Body centre = Y -35, inside it, in the sea
    elseif TargetRoot and Skill.Side and Skill.Casting and not Farm.Anchor and not Farm.HeightOverride then
        Goal = CFrame.lookAt(Skill.SidePoint(TargetRoot), TargetRoot.Position)
    elseif TargetRoot then
        -- pack = stand over its middle (the lead is at most PackRadius away, inside M1 / skill reach)
        local Position = Farm.Anchor or TargetRoot.Position
        local Stand = Farm.StandPoint(Position, Dt, TargetRoot.CFrame.LookVector)
        if Farm.OutOfTurn() then
            Stand, Farm.WasOut = Farm.OutPoint(Root, TargetRoot), true
        end
        -- combo dodge always goes up: Attack Position "Below" would go 90 under the map / sea
        if Farm.ComboLifted() then Stand = Stand + Vector3.new(0, Farm.Combo.Height, 0) end
        Goal = CFrame.new(Stand, TargetRoot.Position)
    elseif Farm.Plan and Farm.Plan.SafePosition then
        local Center, Radius = Farm.Plan.SafePosition, Farm.Plan.Kite
        if Radius then
            -- dodge like Spectrum (measured live 2026-12-06): jump to a random point on a ring around the mobs every
            -- KiteEvery s, level with them = aimed shots land where we were (a smooth circle is easy to lead)
            local T = os.clock()
            if not Farm.KiteSpot or T >= (Farm.KiteAt or 0) then
                local Angle = math.random() * math.pi * 2
                local R = Radius * (0.85 + math.random() * 0.3)
                Farm.KiteSpot = Vector3.new(math.cos(Angle) * R, 0, math.sin(Angle) * R)
                Farm.KiteAt = T + (Farm.Plan.KiteEvery or 0.25)
            end
            Center = Center + Farm.KiteSpot
        end
        Goal = CFrame.new(Center)
    elseif Farm.Plan and Farm.Plan.Stand then
        local Spot = Farm.Plan.Stand + Vector3.new(0, 3, 0)
        -- ตกปลาต้องอยู่นิ่ง (วัดสด 2026-11-20: ตั้ง CFrame ทุกเฟรม = เกมยกเลิกการตก 0.6 วิหลังเบ็ดลงน้ำ / anchor นิ่ง = ได้ปลา)
        -- anchored parts do not replicate: stand there unanchored 0.5 s first so the server has us at the spot
        -- (measured 2026-12-08: anchored right after a fall into the sea = server kept us in the water, drowned)
        local Near = Farm.Plan.Still and (Root.Position - Spot).Magnitude < 4
        if not Near then Farm.StillAt = nil elseif not Root.Anchored and not Farm.StillAt then Farm.StillAt = os.clock() end
        if Near and (Root.Anchored or os.clock() - Farm.StillAt >= 0.5) then
            if not Root.Anchored then
                -- หันหน้าเข้าจุดเหวี่ยง (เบ็ดพุ่งตามทิศตัวละคร) แล้วค่อย anchor
                local Face = Farm.Plan.Face
                if Face then Root.CFrame = CFrame.lookAt(Spot, Vector3.new(Face.X, Spot.Y, Face.Z)) end
                Root.Anchored, Farm.Anchored = true, Root
            end
            -- stand on the footer while anchored too (user 2026-12-08: floating while fishing)
            Farm.FooterPlace(Character, Root)
            for _, Part in ipairs(Character:GetChildren()) do
                if Part:IsA("BasePart") and Part.CanCollide then Part.CanCollide = false end
            end
            Aim.Point = nil
            return
        end
        Goal = CFrame.new(Spot)
    elseif Farm.Plan and Farm.Plan.Hold and Farm.HoldAt then
        -- เกมวาร์ปไปห้องถัดไป (ขยับไกลในเฟรมเดียว) = ค้างที่ใหม่แทน
        if (Root.Position - Farm.HoldAt).Magnitude > 50 then Farm.HoldAt = Root.Position end
        Goal = CFrame.new(Farm.HoldAt)
    elseif Farm.Plan and Farm.Plan.Chop then
        Goal = Farm.Plan.Chop
    elseif Farm.Hover then
        Goal = CFrame.new(Farm.Hover + Vector3.new(0, (tonumber(Config().PositionHeight) or 8) + 15, 0))
    end
    -- gap between targets / plans while a farm system runs (user 2026-12-08 "part หาย"): hold where we are on the
    -- footer instead of dropping it; a game warp (new floor / room) moves the hold spot with us
    if Goal then
        Farm.IdleAt = nil
    elseif Farm.On() and not (Character:FindFirstChildOfClass("Humanoid") or {}).Sit then
        if not Farm.IdleAt or (Root.Position - Farm.IdleAt).Magnitude > 50 then Farm.IdleAt = Root.Position end
        Goal = CFrame.new(Farm.IdleAt) * Root.CFrame.Rotation
    else
        Farm.IdleAt = nil
        Farm.FooterHide()
        Aim.Point = nil
        return
    end
    -- water: root Y <= -2.5 = the game swims us (Services.Client AlignPosition pulls to -4.5, DF users drown).
    -- Sea bosses sit low (Depth King / Hydra body under the surface) -> stand+height or a dodge point fell into the sea
    -- (chests keep their own spot: Ghost Ship chests float at sea level and are opened by standing on them)
    if Goal.Y < Farm.WaterY and not Farm.Chest and not Dodge.InDungeon() then
        Goal = Goal + Vector3.new(0, Farm.WaterY - Goal.Y, 0)
    end
    Root.CFrame = Goal
    Root.AssemblyLinearVelocity = Vector3.zero
    Root.AssemblyAngularVelocity = Vector3.zero
    for _, Part in ipairs(Character:GetChildren()) do
        if Part:IsA("BasePart") and Part.CanCollide then Part.CanCollide = false end
    end
    Farm.FooterPlace(Character, Root)
    Aim.Update(Root, TargetRoot)
end

-- Fast Attack (user 2026-11-30 "สับอาวุธไว ๆ"): a different weapon every swing. Measured Third Sea, Fugitive,
-- Muramasa + Electro: the server gates M1 per weapon (~0.4s) and drops calls inside the gate (spam 0.1s on one
-- weapon = 6 hits / 61 calls), so one weapon tops out ~2.5 hits/s. Swapping every 0.2s = each weapon every 0.4s:
-- ~20k / 3.5s vs ~14k single (+40%). Swapping faster than 0.15s lost hits; a weapon with a dead stat
-- (Dragon at DF 0) slowed the others -> only weapons with a stat >= 30% of the best one. Needs one frame between
-- the equip and the M1 (same-frame M1 on the new tool was dropped).
-- Ready[weapon] = when that weapon may swing again (its own gate; calling inside it pushes the gate back).
Farm.Fast = { Index = 0, Count = 1, Ready = { }, ComboRest = 0.95 }

function Farm.FastWeapons()
    local Primary = Game.WeaponName()
    if not Primary then return { } end
    local Owned, Best = { }, 0
    for _, Each in pairs(Game.Weapons) do
        local Name = Game.Stat(Each[1])
        local Stat = tonumber(Game.Stat(Each[2])) or 0
        if Game.HasTool(Name) then
            table.insert(Owned, { Name = Name, Stat = Stat })
            Best = math.max(Best, Stat)
        end
    end
    table.sort(Owned, function(A, B) return A.Stat > B.Stat end)
    local List = { Primary }
    for _, Each in ipairs(Owned) do
        if Each.Name ~= Primary and Each.Stat > 0 and Each.Stat >= Best * 0.3 then table.insert(List, Each.Name) end
    end
    return List
end

function Farm.FastActive()
    if not Config().FastSwap then return false end
    if Game.WeaponKindUntil and os.clock() < Game.WeaponKindUntil then return false end
    if Farm.Plan and (Farm.Plan.Chop or Farm.Plan.NoCombat) then return false end
    return true
end

-- the weapon for this swing: nil = normal attack (off / one weapon / forced weapon kind / chopping),
-- false = Fast Attack but no weapon ready yet (or a skill is being cast) -> skip this tick
function Farm.FastName()
    if not Farm.FastActive() then return nil end
    local List = Farm.FastWeapons()
    if #List < 2 then return nil end
    if Skill.Busy or Skill.Casting then return false end
    local Fast, Now = Farm.Fast, os.clock()
    Fast.Count = #List
    for Step = 1, #List do
        local Index = (Fast.Index + Step - 1) % #List + 1
        if (Fast.Ready[List[Index]] or 0) <= Now then
            Fast.Index = Index
            return List[Index]
        end
    end
    return false
end

function Farm.AttackWait()
    if Farm.Fast.Waiting then return 0.05 end
    if Farm.Fast.On then return math.clamp(tonumber(Config().FastSwapDelay) or 0.2, 0.1, 0.5) end
    return math.clamp(tonumber(Config().AttackDelay) or 0.15, 0.05, 2)
end

-- user 2026-12-07: while nothing can hit (every M1 weapon resting, no skill ready) wait outside the mob's reach,
-- come back in only for the next swing. Dungeon fights only (Farm.Spin). Back in = pin + one frame before the M1
-- (the swing needs our position on the server first, see the attack loop).
Farm.Out = { Min = 0.12, Distance = 75, SkillEvery = 0.1 }
function Farm.M1ReadyIn()
    local Now = os.clock()
    if Farm.ComboLifted() then return Farm.Combo.Until - Now end
    if Farm.Fast.On then
        local Best = math.huge
        for _, Name in ipairs(Farm.FastWeapons()) do Best = math.min(Best, (Farm.Fast.Ready[Name] or 0) - Now) end
        return math.max(Best, 0)
    end
    return math.max((Farm.NextM1 or 0) - Now, 0)
end
function Farm.SkillWaiting()
    if not Config().AutoSkill then return false end
    if Skill.Busy or Skill.Casting then return true end
    local Out, Now = Farm.Out, os.clock()
    if Now - (Out.SkillAt or -1e9) >= Out.SkillEvery then
        Out.SkillAt, Out.SkillReady = Now, false
        for _, Name in ipairs(Skill.WeaponList()) do
            local Ok, Module, _, Keys = pcall(Skill.Ready, Name)
            if Ok and Module and Keys and #Keys > 0 then Out.SkillReady = true break end
        end
    end
    return Out.SkillReady
end
function Farm.OutOfTurn()
    if not Farm.Spin then return false end
    return Farm.M1ReadyIn() > Farm.Out.Min and not Farm.SkillWaiting()
end
function Farm.OutPoint(Root, TargetRoot)
    local Away = Root.Position - TargetRoot.Position
    Away = Vector3.new(Away.X, 0, Away.Z)
    if Away.Magnitude < 1 then Away = Vector3.new(1, 0, 0) end
    return TargetRoot.Position + Away.Unit * Farm.Out.Distance + Vector3.new(0, Farm.Above or 0, 0)
end

function Farm.Attack()
    local Name = Farm.FastName()
    Farm.Fast.On, Farm.Fast.Waiting = Name ~= nil, Name == false
    if Name == false then return end
    local Module, Fresh = Farm.AttackModule(Name)
    if not Module then return end
    if Farm.WasOut then
        Farm.WasOut = false
        pcall(Farm.Pin, 0)
        RunService.Heartbeat:Wait()
        if Skill.Casting or Skill.Busy then return end
    end
    if not Name then
        Game.Call(Module.M1)
        Farm.NextM1 = os.clock() + Farm.AttackWait()
        return
    end
    if Fresh then
        RunService.Heartbeat:Wait()
        if Skill.Casting or Skill.Busy then return end
    end
    -- no waiting on the reply: the next weapon swings on its own gate
    task.spawn(Game.Call, Module.M1)
    Farm.Fast.Last = Name
    Farm.Fast.Ready[Name] = os.clock() + Farm.AttackWait() * Farm.Fast.Count
end

-- พร้อมตีไหม (มีเป้าในระยะ / ถืออาวุธ / ไม่ได้กดสกิลอยู่) -> คืนโมดูลสกิลของอาวุธ (+ true = เพิ่งสลับมาถือ)
function Farm.AttackModule(Weapon)
    if (Dodge and Dodge.Active()) or Farm.ComboLifted() then return nil end
    local TargetRoot = Farm.Target and Game.MobRoot(Farm.Target)
    local Character, Root = Game.Character()
    local Chop = not TargetRoot and Farm.Plan and Farm.Plan.Chop
    if not (Root and (TargetRoot or Chop)) then return end
    if TargetRoot and not Farm.WasOut and (TargetRoot.Position - Root.Position).Magnitude > (Farm.Reach or 40) then return end
    local Name = Weapon or Game.WeaponName()
    local Held = Name and Character:FindFirstChild(Name)
    local Fresh = not (Held and Held:IsA("Tool"))
    if not (Name and Game.Equip(Name)) then return end
    if Skill.Casting then return end
    local Module = Game.SkillModule(Name)
    if not (Module and type(Module.M1) == "function") then return nil end
    if TargetRoot and Farm.ComboAttack(Character, Name) then return nil end
    return Module, Fresh
end

-- จบเควส: server ถามซ้ำ (หน้าต่าง 10 วิ) -> ตอบ Repeat ทันทีถ้าเควสเดิมยังดีที่สุด (บอสตายแล้ว = ไม่รับซ้ำ)
function Farm.HookRepeat()
    local Remote = Game.Remote("Functions", "QuestRepeat")
    if not Remote or Farm.RepeatHooked then return end
    if getcallbackvalue then
        local Ok, Old = pcall(getcallbackvalue, Remote, "OnClientInvoke")
        if Ok and type(Old) == "function" then Farm.OldRepeat = Old end
    end
    Farm.RepeatHooked = true
    Remote.OnClientInvoke = function(...)
        if Alive() and Config().AutoFarmLevel then
            local _, Root = Game.Character()
            local From = Root and Root.Position
            local Want = Farm.CurrentEntry(From)
            -- boss just died = respawning: no repeat, the filler rotation takes over
            if Want and Want.Name == Farm.Quest and not (Want.Boss and not Farm.BossUp(Want, From)) then
                return "Repeat"
            end
            return nil
        end
        if Farm.OldRepeat then return Farm.OldRepeat(...) end
        return nil
    end
end

function Farm.UnhookRepeat()
    local Remote = Game.Remote("Functions", "QuestRepeat")
    if not (Remote and Farm.RepeatHooked) then return end
    Farm.RepeatHooked = false
    if Farm.OldRepeat then Remote.OnClientInvoke = Farm.OldRepeat end
end

-- Mob swings / skills arrive through EntityAnimate ("Play" Attack1.. / "PlayAnimationId"), Skill_Effect and NPCSkill_Effect.
-- Any of them from the target or a mob near us = dodge right away (same frame), then resume.
-- Measured 2026-11-29 (Ruinstep Nomad, Adventure Knife X2): Skill_Effect + PlayAnimationId arrive together, the hit
-- lands 0.11-0.22s later and reaches 250+ studs along the cast line (hit at 146-489 studs while backing straight away)
-- -> skills count from SkillRange, and the dodge goes sideways off the line, far.
-- user 2026-11-29 (2): M1 only = short step out (NearDistance) and straight back in; far only for skills.
-- No going up any more: measured the dungeon mob flying up after us (y +170) = hanging in the air, swings missed.
Dodge = { Until = 0, FarUntil = 0, Distance = 200, NearDistance = 30, SeaDistance = 450, SeaNearDistance = 120, SeaSkillTime = 3 }
function Dodge.InDungeon()
    local Character = LocalPlayer.Character
    return Character and Character:GetAttribute("InDungeon") == true or false
end
-- user 2026-11-29: any mob swing (not only the last combo hit / not only bosses / dungeon too) = dodge at once
Dodge.Range, Dodge.SkillRange = 60, 500
-- skill hit lands 0.11-0.22s after the cast (measured) -> 1s out is enough; 2s halved dungeon DPS (floor timer ran out)
Dodge.SkillTime = 1
-- dungeon: the room's mobs reach us anywhere (Pirate Gunner 9.3k+, Firelord 9.4k) = no range limit there
function Dodge.SkillReach()
    return Dodge.InDungeon() and math.huge or Dodge.SkillRange
end
function Dodge.Near(Model, Range)
    if typeof(Model) ~= "Instance" or not Farm.Target then return false end
    if Model == Farm.Target then return true end
    if Players:GetPlayerFromCharacter(Model) then return false end
    -- dungeon: only the room's mobs (workspace.MOB), not overworld mobs other players are fighting
    if Dodge.InDungeon() then
        local Mob = workspace:FindFirstChild("MOB")
        if not (Mob and Model:IsDescendantOf(Mob)) then return false end
    end
    local MobRoot = Game.MobRoot(Model)
    local _, Root = Game.Character()
    local Humanoid = Model:FindFirstChildOfClass("Humanoid")
    return MobRoot and Root and Humanoid and Humanoid.Health > 0
        and (MobRoot.Position - Root.Position).Magnitude <= (Range or Dodge.Range) or false
end
-- per attacker: a target switch mid-swing keeps the dodge, a dead attacker ends it
Dodge.Attackers = setmetatable({ }, { __mode = "k" })
-- Far = a skill (cast event / long windup) -> 200 out; otherwise an M1 -> NearDistance out
function Dodge.Warn(Model, Duration, Range, Far)
    if not (Alive() and Config().AutoDodge and Farm.Running and Dodge.Near(Model, Range)) then return end
    if Dodge.SmartOn() then return end
    local Now = os.clock()
    local Fresh = not Dodge.Active()
    local WasFar = Dodge.IsFar()
    -- sea bosses wind up longer: Skull King cast -> hit 1.2s (Abyssal Tyrant) / 1.8s (jaw breath 19k), measured 2026-11-29
    local SeaFolder = workspace:FindFirstChild("SeaMonster")
    if Far and SeaFolder and Model:IsDescendantOf(SeaFolder) then Duration = math.max(Duration, Dodge.SeaSkillTime) end
    local Until = Now + Duration
    Dodge.Attackers[Model] = math.max(Dodge.Attackers[Model] or 0, Until)
    Dodge.Until = math.max(Dodge.Until, Until)
    if Far then Dodge.FarUntil = math.max(Dodge.FarUntil, Until) end
    if Fresh then Dodge.Side = nil end
    -- move now, not on the next Heartbeat (the hit can land 0.11s after the cast)
    if Fresh or (Far and not WasFar) then pcall(Farm.Pin, 0) end
end
function Dodge.IsFar()
    return os.clock() < Dodge.FarUntil
end
function Dodge.Active()
    if not ((Config().AutoDodge or Dodge.SmartOn()) and Farm.Target and Game.MobRoot(Farm.Target)) then return false end
    local Now = os.clock()
    if Dodge.Proj and Now < Dodge.Proj.Until and Dodge.Proj.Spot then return true end
    if Now >= Dodge.Until then return false end
    for Model, Until in pairs(Dodge.Attackers) do
        if Until <= Now then Dodge.Attackers[Model] = nil
        elseif Game.MobRoot(Model) then return true end
    end
    return false
end
-- mob Animator: every non-move track = a swing / skill windup. Short track = M1 -> out for (most of) the swing only;
-- a track of SkillLength+ = skill windup (Heartbreaker 1.17s) -> far. Measured M1 tracks 0.5s.
Dodge.Swing = { Hooked = setmetatable({ }, { __mode = "k" }), Min = 0.3, Max = 0.5, Default = 0.45, SkillLength = 1 }
function Dodge.HookSwing(Model)
    if typeof(Model) ~= "Instance" or Dodge.Swing.Hooked[Model] then return end
    local Humanoid = Model:FindFirstChildOfClass("Humanoid")
    local Animator = Humanoid and Humanoid:FindFirstChildOfClass("Animator")
    if not Animator then return end
    Dodge.Swing.Hooked[Model] = true
    TrackConnection(Animator.AnimationPlayed:Connect(function(Track)
        if Dodge.IsMoveAnimation(Track) then return end
        local Length = tonumber(Track.Length) or 0
        local Swing = Dodge.Swing
        if Length >= Swing.SkillLength then
            -- dungeon: MOB attacks come only through the Animator and reach the whole room (Gunner 9k+) = any range
            Dodge.Warn(Model, Dodge.SkillTime, Dodge.SkillReach(), true)
        else
            Dodge.Warn(Model, Length > 0 and math.clamp(Length, Swing.Min, Swing.Max) or Swing.Default)
        end
    end))
end
function Dodge.Point(Root, TargetRoot)
    if os.clock() < Dodge.Proj.Until and Dodge.Proj.Spot then return Dodge.Proj.Spot end
    -- away from the mobs that are swinging (centre of them), not just the farm target
    local Sum, Count, Now = Vector3.zero, 0, os.clock()
    for Model, Until in pairs(Dodge.Attackers) do
        local AttackerRoot = Until > Now and Game.MobRoot(Model)
        if AttackerRoot then Sum, Count = Sum + AttackerRoot.Position, Count + 1 end
    end
    local Centre = Count > 0 and Sum / Count or TargetRoot.Position
    -- side direction picked once per dodge (perpendicular to attackers -> us), so we leave the cast line and stay put
    if not Dodge.Side then
        local Away = Root.Position - Centre
        Away = Vector3.new(Away.X, 0, Away.Z)
        if Away.Magnitude < 1 then Away = Vector3.new(TargetRoot.CFrame.LookVector.X, 0, TargetRoot.CFrame.LookVector.Z) end
        if Away.Magnitude < 0.01 then Away = Vector3.new(1, 0, 0) end
        Away = Away.Unit
        local Side = Vector3.new(-Away.Z, 0, Away.X)
        if math.random() < 0.5 then Side = -Side end
        Dodge.Side = (Side + Away * 0.5).Unit
    end
    local Distance = Dodge.IsFar() and Dodge.Distance or Dodge.NearDistance
    -- user 2026-11-29: sea bosses (Sea King / Hydra / Skull King... in workspace.SeaMonster) are huge = dodge further
    local SeaFolder = workspace:FindFirstChild("SeaMonster")
    if SeaFolder and Farm.Target and Farm.Target:IsDescendantOf(SeaFolder) then
        Distance = Dodge.IsFar() and Dodge.SeaDistance or Dodge.SeaNearDistance
    end
    return Centre + Dodge.Side * Distance + Vector3.new(0, tonumber(Config().PositionHeight) or 8, 0)
end
-- ดัน (วัดสด 2026-11-16): มอนใน workspace.MOB ตีโดนแทบทุกที่ (ลอยเหนือหัว 25 / 60 / ข้าง 40 = ~1.3k ดาเมจ/วิ เท่ากัน,
-- Pirate Gunner ยิงถึง 9.3k-32k studs, Firelord หยุดตีที่ 9.4k) = ถอย 90 studs ไม่มีผล แถมหยุดตี -> ในดันไม่ถอย
-- ท่าตีมาทาง Animator.AnimationPlayed (ไม่ใช่ EntityAnimate) ดาเมจเข้า 0-0.25 วิหลังท่าเริ่ม (Firelord 5,895 เข้าพร้อมท่า)
-- หลบได้ทางเดียว = Ken: Functions.KenEvent สลับ (คูลดาวน์ ~1.05 วิ, RTT ~0.08), Services.KenOpen = เปิดอยู่,
-- Services.KenHaki = ชาร์จ 0-8 (โดน 1 ครั้ง = 1 ชาร์จ ทุกขนาด, ฟื้น 1 / 10 วิ ทั้งตอนเปิดและปิด, ไฟ Firelord 982 กันไม่ได้)
-- -> ปิดไว้เก็บชาร์จ เปิดตอนบอสออกท่า / เหลือแต่บอส / เลือด <= 40% / ชาร์จเต็ม
Dodge.Ken = { Until = 0, ToggleAt = -1e9, Cooldown = 1.1, Window = 1.6, LowHp = 0.4, SaveFloor = 0.08, Hooked = setmetatable({ }, { __mode = "k" }) }
function Dodge.KenState()
    local Character = LocalPlayer.Character
    local Services = Character and Character:FindFirstChild("Services")
    local Open = Services and Services:FindFirstChild("KenOpen")
    local Charges = Services and Services:FindFirstChild("KenHaki")
    if not (Open and Charges) then return nil end
    return Open.Value == true, tonumber(Charges.Value) or 0
end
function Dodge.KenWarn(Duration)
    Dodge.Ken.Until = math.max(Dodge.Ken.Until, os.clock() + (Duration or Dodge.Ken.Window))
end
function Dodge.KenWanted(Charges)
    if not ((Config().AutoDodge or Dodge.SmartOn()) and Dodge.InDungeon()) then return false end
    local Humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if not (Humanoid and Humanoid.Health > 0) then return false end
    -- dungeon healing on the ring (Dungeon.Find sets Save): chip hits there (0.6-3%) ate every charge before we went back
    -- to a boss hitting 18% (measured 2026-12-06) -> keep it closed, charges refill 1 / 10 s for the next fight
    if Dodge.Ken.Save and Humanoid.Health / math.max(Humanoid.MaxHealth, 1) > Dodge.Ken.SaveFloor then return false end
    if Humanoid.Health / math.max(Humanoid.MaxHealth, 1) <= Dodge.Ken.LowHp then return true end
    if os.clock() < Dodge.Ken.Until then return true end
    if Dodge.SmartOn() then
        -- learned: open only for moves that need it, so the charges are there for them
        if Dodge.SmartKenHold() then return true end
        local Folder = workspace:FindFirstChild("MOB")
        Dodge.Ken.Max = math.max(Dodge.Ken.Max or 8, Charges or 0)
        return Folder ~= nil and #Folder:GetChildren() > 0 and (Charges or 0) >= Dodge.Ken.Max
    end
    -- เหลือแต่บอส = ทุกชาร์จกันฮิตบอสพอดี (Firelord ฮิตแรก 5,895 เข้าพร้อมท่าเริ่ม เปิดตามท่าไม่ทัน) -> เปิดค้าง
    local Folder = workspace:FindFirstChild("MOB")
    local Bosses, Others = 0, 0
    for _, Model in ipairs(Folder and Folder:GetChildren() or { }) do
        local MobHumanoid = Model:FindFirstChildOfClass("Humanoid")
        if MobHumanoid and MobHumanoid.Health > 0 then
            if Model:GetAttribute("Boss") ~= nil then Bosses = Bosses + 1 else Others = Others + 1 end
        end
    end
    if Bosses > 0 and Others == 0 then return true end
    -- ชาร์จเต็มแล้วปิดไว้ = ที่ฟื้น (~1 / 10 วิ) เสียเปล่า -> ใช้ส่วนเกินกับลูกน้อง
    Dodge.Ken.Max = math.max(Dodge.Ken.Max or 8, Charges or 0)
    return Bosses + Others > 0 and (Charges or 0) >= Dodge.Ken.Max
end
function Dodge.KenStep()
    local Open, Charges = Dodge.KenState()
    if Open == nil then return end
    local Want = Dodge.KenWanted(Charges)
    -- เปิดค้างตอนชาร์จหมดไม่เสียอะไร แต่ไม่ต้องเปิดใหม่ถ้าไม่มีชาร์จ
    if Want and not Open and Charges <= 0 then return end
    if Want == Open or os.clock() - Dodge.Ken.ToggleAt < Dodge.Ken.Cooldown then return end
    -- ออกจากดันแล้ว = คืน Ken ให้ผู้เล่นตามเดิม (ปิดเฉพาะที่เราเปิดเอง)
    if not Want and not Dodge.InDungeon() and not Dodge.Ken.Opened then return end
    local Remote = Game.Remote("Functions", "KenEvent")
    if not Remote then return end
    Dodge.Ken.ToggleAt = os.clock()
    Dodge.Ken.Opened = Want
    task.spawn(pcall, Remote.InvokeServer, Remote)
end
---- Smart Dodge (dungeon only, user 2026-12-08): every mob animation id is learned live - does it hurt us, how long
-- after the windup the hit lands, how much, and does stepping out save it. A hurting one = teleport out Lead s before
-- the learned hit time and back Spread s after; ones that never hurt are ignored (no DPS lost on harmless swings);
-- ones that still land while we are out open Ken for the window instead of moving. Track.Length reads 0 when the
-- animation starts (measured 2026-12-08), so the old length test called most skills an M1.
-- Measured first sample: Heartbreaker 15587826111 lands 0.49 s after the windup for 7.1 % HP.
Dodge.Smart = { File = "Valkyrie Hub/KL_DodgeLearn.json", Data = { }, Pending = { }, Lead = 0.2, Spread = 0.3,
    Window = 3.5, MinDmg = 0.8, KenTick = 1, Instant = 0.15, Trust = 3, Unknown = 0.8, SaveEvery = 20, SavedAt = 0, Stats = { Out = 0, Ken = 0, Hits = 0, Saved = 0 } }
function Dodge.SmartOn()
    return Config().DungeonSmartDodge and Dodge.InDungeon() or false
end
function Dodge.SmartLoad()
    local S = Dodge.Smart
    if S.Loaded then return end
    S.Loaded = true
    if not (readfile and isfile) then return end
    local Ok, Data = pcall(function() return isfile(S.File) and HttpService:JSONDecode(readfile(S.File)) end)
    if Ok and type(Data) == "table" then S.Data = Data end
end
function Dodge.SmartSave(Force)
    local S = Dodge.Smart
    if not (S.Dirty and writefile) or (not Force and os.clock() - S.SavedAt < S.SaveEvery) then return end
    S.Dirty, S.SavedAt = false, os.clock()
    pcall(function() writefile(S.File, HttpService:JSONEncode(S.Data)) end)
end
function Dodge.SmartEntry(Id)
    local S = Dodge.Smart
    local Entry = S.Data[Id]
    if not Entry then
        Entry = { P = 0, H = 0, D = 0, E = 0, K = 0, M = 0, T = 0, S = 0 }
        S.Data[Id] = Entry
    end
    return Entry
end
-- true = teleport out; "ken" = out does not save it (measured: most dungeon moves still land at 200 studs) and each
-- tick is big enough to be worth a Ken charge (1 charge a hit, any size); false = ignore and keep hitting
function Dodge.SmartDanger(Entry, Model)
    local S = Dodge.Smart
    -- hit rate only from plays we stayed for: a dodge that worked (no hit) must not make the move look harmless
    local Stayed, StayedHits = Entry.P - Entry.T, Entry.H - Entry.S
    if Entry.H > 0 and Entry.M < S.MinDmg and Entry.P >= S.Trust then return false end
    -- lands with the windup (Ashen Talon 74823993788351: 0.04 s, 17.8 % at 900 studs out) = no reaction is in time;
    -- SmartKenHold keeps Ken open while its mob lives instead
    if Entry.H >= 2 and Entry.D < S.Instant then return false end
    if Stayed >= S.Trust and StayedHits / Stayed < 0.2 then return false end
    if Entry.H > 0 then
        if Entry.T >= S.Trust and Entry.S / Entry.T >= 0.6 then
            return Entry.M / math.max(Entry.K or 1, 1) >= S.KenTick and "ken" or false
        end
        return true
    end
    if Entry.P >= S.Trust then return false end
    -- not learned yet: bosses hit hard (Heartbreaker 7 %, Firelord 5.9k) = out at once until we know
    return Model:GetAttribute("Boss") ~= nil
end
function Dodge.SmartName(Model)
    return (Model.Name:gsub("%s*%[.-%]%s*$", ""))
end
-- a living mob with a learned big instant move = keep Ken open while it is around (charges refill 1 / 10 s)
function Dodge.SmartKenHold()
    local S = Dodge.Smart
    local Folder = workspace:FindFirstChild("MOB")
    if not Folder then return false end
    local Alive = { }
    for _, Model in ipairs(Folder:GetChildren()) do
        local Humanoid = Model:FindFirstChildOfClass("Humanoid")
        if Humanoid and Humanoid.Health > 0 then Alive[Dodge.SmartName(Model)] = true end
    end
    for _, Entry in pairs(S.Data) do
        if Entry.N and Alive[Entry.N] and Entry.H >= 2 and Entry.D < S.Instant
            and Entry.M / math.max(Entry.K or 1, 1) >= S.KenTick then
            return true
        end
    end
    return false
end
function Dodge.SmartOut(Model, Duration)
    local Now = os.clock()
    local Fresh = not Dodge.Active()
    local Until = Now + Duration
    Dodge.Attackers[Model] = math.max(Dodge.Attackers[Model] or 0, Until)
    Dodge.Until = math.max(Dodge.Until, Until)
    Dodge.FarUntil = math.max(Dodge.FarUntil, Until)
    if Fresh then Dodge.Side = nil end
    pcall(Farm.Pin, 0)
end
function Dodge.SmartPlay(Model, Track)
    if not Dodge.SmartOn() or Dodge.IsMoveAnimation(Track) then return end
    Dodge.SmartLoad()
    local S = Dodge.Smart
    local Id = Track.Animation and Track.Animation.AnimationId:match("%d+$")
    if not Id then return end
    local Entry = Dodge.SmartEntry(Id)
    Entry.P = Entry.P + 1
    Entry.N = Dodge.SmartName(Model)
    S.Dirty = true
    local Play = { Id = Id, Model = Model, At = os.clock() }
    Dodge.SmartSettle()
    table.insert(S.Pending, Play)
    local Danger = Dodge.SmartDanger(Entry, Model)
    if not Danger then return end
    local Known = Entry.H >= 2
    local Start = Known and math.max(Entry.D - S.Lead, 0) or 0
    local Stop = Known and math.max(Entry.E or Entry.D, Entry.D) + S.Spread or S.Unknown
    if Danger == "ken" then
        S.Stats.Ken = S.Stats.Ken + 1
        Dodge.KenWarn(Stop + 0.2)
        pcall(Dodge.KenStep)
        return
    end
    local function Go()
        if not (Dodge.SmartOn() and Farm.Running and Game.MobRoot(Model)) then return end
        Play.Out = true
        Entry.T = Entry.T + 1
        S.Stats.Out = S.Stats.Out + 1
        Dodge.SmartOut(Model, Stop - Start)
    end
    if Start <= 0.02 then Go() else task.delay(Start, Go) end
end
-- user 2026-12-12: the last boss (floor 5) one-shots = every skill it casts is dodged, learned or not; nothing else
-- changes. Skill_Effect (Source, CFrame, Info) fires with the cast, Info.Mode = skill name; a charged skill keeps
-- Info.ChargeFolder under the boss until the server releases it, then flies SpeedValue.Value / Speed s (measured:
-- Craberno V lands 3.26 s after the cast, Chaos Crab Z 1.91 s, Dark B Awake 1.0-3.0 s after the release).
-- Out for the charge + After s past the landing, Ken open for the same window (many dungeon hits land at 200 studs).
Dodge.Final = { After = 2.5, Window = 3.5, ChargeMax = 10, Count = 0,
    Skip = { ["Hit FX"] = true, ["Invisible Dungeon Mob"] = true, ["UnInvisible Dungeon Mob"] = true } }
function Dodge.SmartFinal(Model, Info)
    local F = Dodge.Final
    local Mode = Info.Mode
    if type(Mode) ~= "string" or F.Skip[Mode] or not Dodge.SmartOn() then return end
    local Folder = workspace:FindFirstChild("MOB")
    if not (Folder and Model:IsDescendantOf(Folder)) or Model:GetAttribute("Boss") == nil then return end
    if (tonumber(ReplicatedStorage:GetAttribute("DungeonFloor")) or 0) < 5 then return end
    F.Count, F.Last = F.Count + 1, Mode
    local Start = os.clock()
    local function Travel()
        local Speed = Info.SpeedValue
        if typeof(Speed) == "Instance" and Speed:IsA("ValueBase") then return math.clamp(tonumber(Speed.Value) or 0, 0, 3) end
        return math.clamp(tonumber(Info.Speed) or 0, 0, 3)
    end
    local function Out(Duration)
        Dodge.KenWarn(Duration + 0.2)
        pcall(Dodge.KenStep)
        if Farm.Running and Game.MobRoot(Model) then Dodge.SmartOut(Model, Duration) end
    end
    local Charge = Info.ChargeFolder
    if typeof(Charge) == "Instance" and Charge:IsDescendantOf(Model) then
        task.spawn(function()
            while Charge:IsDescendantOf(Model) and os.clock() - Start < F.ChargeMax and Dodge.SmartOn() do
                Out(0.4)
                task.wait(0.1)
            end
            Out(Travel() + F.After)
        end)
        return
    end
    Out(Travel() + F.Window)
end
-- damage taken in the dungeon -> blame the play whose learned delay fits best, else the newest one
function Dodge.SmartHit(Damage)
    local S = Dodge.Smart
    local Now = os.clock()
    local Best, BestScore
    for Index = #S.Pending, 1, -1 do
        local Play = S.Pending[Index]
        local Age = Now - Play.At
        if Age <= S.Window then
            local Entry = S.Data[Play.Id]
            local Score
            if Entry and Entry.H >= 2 then
                local From, To = Entry.D - 0.15, math.max(Entry.E or Entry.D, Entry.D) + 0.15
                Score = Age < From and From - Age or Age > To and Age - To or 0
            else
                Score = 0.4 + Age * 0.2
            end
            -- a channel keeps ticking on the play it started on (Dark Warden 10088819464: 0.3 % every 0.12 s for 2-3 s)
            if Play.Hit and Now - Play.LastHit < 0.4 then Score = Score - 0.3 end
            if not BestScore or Score < BestScore then Best, BestScore = Play, Score end
        end
    end
    S.Stats.Hits = S.Stats.Hits + 1
    if not Best then return end
    local Age = Now - Best.At
    if not Best.Hit then
        local Entry = Dodge.SmartEntry(Best.Id)
        Best.Hit, Best.First = true, Age
        Entry.H = Entry.H + 1
        Entry.D = Entry.H == 1 and Age or Entry.D + (Age - Entry.D) * 0.3
        if Best.Out and Dodge.Active() then Entry.S = Entry.S + 1 end
    end
    Best.Dmg, Best.LastHit, Best.Ticks = (Best.Dmg or 0) + Damage, Now, (Best.Ticks or 0) + 1
    Best.Last = Age
    S.Dirty = true
end
-- a play past the window: its whole damage and its last tick go into the learned entry
function Dodge.SmartSettle()
    local S = Dodge.Smart
    local Now = os.clock()
    while S.Pending[1] and Now - S.Pending[1].At > S.Window do
        local Play = table.remove(S.Pending, 1)
        if Play.Hit then
            local Entry = Dodge.SmartEntry(Play.Id)
            Entry.M = Entry.M == 0 and Play.Dmg or Entry.M + (Play.Dmg - Entry.M) * 0.3
            Entry.E = (Entry.E or 0) == 0 and Play.Last or Entry.E + (Play.Last - Entry.E) * 0.3
            Entry.K = (Entry.K or 0) == 0 and Play.Ticks or Entry.K + (Play.Ticks - Entry.K) * 0.3
            S.Dirty = true
        end
    end
end
function Dodge.SmartWatch()
    local S = Dodge.Smart
    local Humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if Humanoid and S.Humanoid ~= Humanoid then
        S.Humanoid = Humanoid
        local Last = Humanoid.Health
        TrackConnection(Humanoid.HealthChanged:Connect(function(Health)
            local Drop = Last - Health
            Last = Health
            if Drop <= 0 or Health <= 0 or not Dodge.SmartOn() then return end
            pcall(Dodge.SmartHit, Drop / math.max(Humanoid.MaxHealth, 1) * 100)
        end))
    end
    Dodge.SmartSettle()
    Dodge.SmartSave()
end
Systems.SmartDodge = { Stop = function() Dodge.SmartSave(true) end }
-- ท่าที่ไม่ใช่ท่าตี (ยืน/เดิน/วิ่ง/ลอย) ข้าม
function Dodge.IsMoveAnimation(Track)
    local Animation = Track.Animation
    local Name = Animation and Animation.Name:lower() or ""
    return Track.Looped or Name:find("idle") or Name:find("walk") or Name:find("run") or Name:find("fall") or Name:find("jump")
end
function Dodge.HookMob(Model)
    if Dodge.Ken.Hooked[Model] then return end
    Dodge.Ken.Hooked[Model] = true
    task.spawn(function()
        local Humanoid = Model:FindFirstChildOfClass("Humanoid") or Model:WaitForChild("Humanoid", 5)
        local Animator = Humanoid and (Humanoid:FindFirstChildOfClass("Animator") or Humanoid:WaitForChild("Animator", 5))
        if not Animator then return end
        pcall(Dodge.HookSwing, Model)
        TrackConnection(Animator.AnimationPlayed:Connect(function(Track)
            pcall(Dodge.SmartPlay, Model, Track)
            if Model:GetAttribute("Boss") == nil or not Config().AutoDodge or Dodge.SmartOn() then return end
            if Dodge.IsMoveAnimation(Track) then return end
            Dodge.KenWarn()
            pcall(Dodge.KenStep)
        end))
    end)
end
function Dodge.WatchDungeon()
    local function Watch(Folder)
        if Dodge.Ken.Folder == Folder then return end
        Dodge.Ken.Folder = Folder
        for _, Model in ipairs(Folder:GetChildren()) do Dodge.HookMob(Model) end
        TrackConnection(Folder.ChildAdded:Connect(Dodge.HookMob))
    end
    local Folder = workspace:FindFirstChild("MOB")
    if Folder then Watch(Folder) end
    TrackConnection(workspace.ChildAdded:Connect(function(Child)
        if Child.Name == "MOB" then Watch(Child) end
    end))
    local Cast = Game.Remote("Events", "Skill_Effect")
    if Cast then TrackConnection(Cast.OnClientEvent:Connect(function(Source, _, Info)
        if typeof(Source) == "Instance" and type(Info) == "table" then pcall(Dodge.SmartFinal, Source, Info) end
    end)) end
    task.spawn(function()
        while Alive() do
            pcall(Dodge.KenStep)
            pcall(Dodge.SmartWatch)
            task.wait(0.15)
        end
    end)
end

-- user 2026-11-29: fireballs / anything flying at us = see where it comes from and step off its path.
-- Effects are client parts in workspace.Effects moved by CFrame (AssemblyLinearVelocity 0, measured) -> speed and
-- direction from the position change each frame. Born <15 studs from us = our own effect, skipped.
-- Coming toward us + passes within its size + Pad inside Horizon seconds = side-step Step studs off the line.
Dodge.Proj = { Parts = setmetatable({ }, { __mode = "k" }), Count = 0, Max = 80, Until = 0, Spot = nil,
    MinSpeed = 40, Horizon = 0.6, Pad = 12, Step = 35, Life = 3, Hold = 0.25 }
function Dodge.ProjAdd(Part)
    local P = Dodge.Proj
    if not (Part:IsA("BasePart") and P.Count < P.Max and Config().AutoDodge and Farm.Running and Farm.Target) then return end
    local _, Root = Game.Character()
    if not Root or (Part.Position - Root.Position).Magnitude < 15 then return end
    P.Count = P.Count + 1
    P.Parts[Part] = { Last = Part.Position, At = os.clock(), Born = os.clock() }
end
function Dodge.ProjStep()
    local P = Dodge.Proj
    if P.Count == 0 then return end
    local _, Root = Game.Character()
    local Now = os.clock()
    for Part, Info in pairs(P.Parts) do
        if not Part.Parent or Now - Info.Born > P.Life or not Root then
            P.Parts[Part], P.Count = nil, P.Count - 1
        else
            local Position = Part.Position
            local Dt = Now - Info.At
            if Dt > 0 then
                local Velocity = (Position - Info.Last) / Dt
                Info.Last, Info.At = Position, Now
                local Speed = Velocity.Magnitude
                if Speed >= P.MinSpeed and Speed < 5000 then
                    local Direction = Velocity / Speed
                    local Rel = Root.Position - Position
                    local Ahead = Rel:Dot(Direction)
                    local Off = Rel - Direction * Ahead
                    local Radius = Part.Size.Magnitude / 2 + P.Pad
                    if Ahead > 0 and Ahead / Speed <= P.Horizon and Off.Magnitude <= Radius
                        and not (Now < P.Until and P.Spot) then
                        local Side = Vector3.new(Off.X, 0, Off.Z)
                        if Side.Magnitude < 1 then Side = Vector3.new(-Direction.Z, 0, Direction.X) end
                        if Side.Magnitude < 0.01 then Side = Vector3.new(1, 0, 0) end
                        P.Spot = Root.Position + Side.Unit * (Radius + P.Step)
                        P.Until = Now + Ahead / Speed + P.Hold
                        P.Last = { Part = Part.Name, Speed = math.floor(Speed), At = Now }
                        pcall(Farm.Pin, 0)
                    end
                end
            end
        end
    end
end
function Dodge.ProjWatch()
    local function Watch(Folder)
        if Dodge.Proj.Folder == Folder then return end
        Dodge.Proj.Folder = Folder
        TrackConnection(Folder.DescendantAdded:Connect(Dodge.ProjAdd))
    end
    local Effects = workspace:FindFirstChild("Effects")
    if Effects then Watch(Effects) end
    TrackConnection(workspace.ChildAdded:Connect(function(Child)
        if Child.Name == "Effects" then Watch(Child) else Dodge.ProjAdd(Child) end
    end))
    TrackConnection(RunService.Heartbeat:Connect(function() pcall(Dodge.ProjStep) end))
end

function Dodge.Start()
    if Dodge.Connected then return end
    Dodge.Connected = true
    pcall(Dodge.WatchDungeon)
    pcall(Dodge.ProjWatch)
    local Animate = Game.Remote("Events", "EntityAnimate")
    if Animate then TrackConnection(Animate.OnClientEvent:Connect(function(Model, Action, Name)
        -- measured 2026-11-29: mob M1 = ("Play", "Attack1"), skills = ("PlayAnimationId", "rbxassetid://..")
        if type(Action) ~= "string" or Action:find("Stop") or type(Name) ~= "string" then return end
        local Lower = Name:lower()
        if Lower:find("idle") or Lower:find("walk") or Lower:find("run") or Lower:find("fall") or Lower:find("jump") then return end
        if Name:match("^Attack%d+$") then Dodge.Warn(Model, Dodge.Swing.Default) else Dodge.Warn(Model, Dodge.SkillTime, Dodge.SkillReach(), true) end
    end)) end
    -- mob skill cast (Source = the mob, Name = "Storage N", Data.Mode = "<weapon> <key>") - players fire it too, Near skips them
    local Cast = Game.Remote("Events", "Skill_Effect")
    if Cast then TrackConnection(Cast.OnClientEvent:Connect(function(Source)
        if typeof(Source) ~= "Instance" or not Source:IsA("Model") or Source == LocalPlayer.Character then return end
        Dodge.Warn(Source, Dodge.SkillTime, Dodge.SkillReach(), true)
    end)) end
    task.spawn(function()
        while Alive() and Dodge.Connected do
            if Farm.Running and Config().AutoDodge and Farm.Target then
                pcall(Dodge.HookSwing, Farm.Target)
                local _, Root = Game.Character()
                local Monster = workspace:FindFirstChild("Monster")
                local Mob = workspace:FindFirstChild("MOB")
                local Folders = { Mob }
                for _, Folder in ipairs(Monster and Monster:GetChildren() or { }) do table.insert(Folders, Folder) end
                for _, Folder in ipairs(Root and Folders or { }) do
                    for _, Model in ipairs(Folder:GetChildren()) do
                        if Model:IsA("Model") and not Dodge.Swing.Hooked[Model] then
                            local MobRoot = Game.MobRoot(Model)
                            if MobRoot and (Folder == Mob or (MobRoot.Position - Root.Position).Magnitude <= Dodge.SkillRange) then
                                pcall(Dodge.HookSwing, Model)
                            end
                        end
                    end
                end
            end
            task.wait(0.5)
        end
    end)
    local Effect = Game.Remote("Events", "NPCSkill_Effect")
    if Effect then TrackConnection(Effect.OnClientEvent:Connect(function(Source, _, _, Name)
        if type(Name) ~= "string" or Name == "ChestOpen" then return end
        if typeof(Source) == "Instance" then
            local Model = Source:IsA("Model") and Source or Source:FindFirstAncestorOfClass("Model")
            if Model and Dodge.InDungeon() and Model:GetAttribute("Boss") ~= nil and Config().AutoDodge and not Dodge.SmartOn() then
                Dodge.KenWarn(2.5)
                pcall(Dodge.KenStep)
            end
            Dodge.Warn(Model, Dodge.SkillTime, Dodge.SkillReach(), true)
        end
    end)) end
end

---- Combo dodge, like Haze Sea (user 2026-11-22: no toggle, every farm) ----
--
-- Combo over = float up, no M1 / skill, then back in. Haze guesses the end from a timer; here the server plays
-- Chest.Animation.<weapon>.AT1..AT4 on us, so the last one is the real end. Measured live (Longaevus): swings 0.45s
-- apart, the last hit lands 0.28s into its swing, the next swing is refused until 0.9-1.15s after it started
--   -> up from 0.35s to 1.2s = the dodge sits in time that could not hit anyway.
-- A weapon without such animations (some fruits / swords) = timer like Haze: Fallback seconds of M1, then up.
-- Height 90, not Haze's 25 (measured on the Blackreach Scout spin, 16 hits = 10.8k in 1.8s): +25 and +60 still take
-- every hit, +90 / +150 / +300 take only what lands in the first 0.25s.
-- Only a dodge: no health check, no waiting to heal (user 2026-11-22: dying is fine).
Farm.Combo = { Height = 90, Wait = 0.35, Time = 0.85, Fallback = 2.2, From = 0, Until = 0,
    Final = { }, Seen = { }, Hooked = setmetatable({ }, { __mode = "k" }) }

-- not on sea bosses (user 2026-11-29 "ThirdSeaDragon - ไม่ต้อง safe เลือด"): measured a +90 hop every ~4s mid-fight
function Farm.ComboLifted()
    if Farm.HeightOverride then return false end
    local Now = os.clock()
    return Now >= Farm.Combo.From and Now < Farm.Combo.Until
end

function Farm.ComboLift(Wait)
    local Combo = Farm.Combo
    Combo.From = os.clock() + Wait
    Combo.Until = Combo.From + Combo.Time
    Combo.Since = nil
end

-- last swing of every combo in the game (weapons borrow each other's) - 33k instances = 330 ms, so in slices
function Farm.ComboScan()
    local Combo = Farm.Combo
    if Combo.Scanned then return end
    local Assets = Chest:FindFirstChild("Animation")
    if not Assets then return end
    Combo.Scanned = true
    task.spawn(function()
        local Groups, Budget = { }, os.clock()
        for _, Folder in ipairs(Assets:GetChildren()) do
            for _, Each in ipairs(Folder:GetDescendants()) do
                if os.clock() - Budget > 0.004 then
                    task.wait()
                    if not Alive() then return end
                    Budget = os.clock()
                end
                if Each:IsA("Animation") then
                    local Set, Index = Each.Name:match("^(.-AT)(%d)$")
                    if not Set then Set, Index = Each.Name:match("^(.-CB)(%d)$") end
                    if not Set then Set, Index = Each.Name:match("^(.-Attack)(%d)$") end
                    if Set and Each.Parent then
                        local Sets = Groups[Each.Parent] or { }
                        Groups[Each.Parent] = Sets
                        Sets[Set] = Sets[Set] or { }
                        Sets[Set][tonumber(Index)] = tostring(Each.AnimationId):match("%d+")
                    end
                end
            end
        end
        local Middle = { }
        for _, Sets in pairs(Groups) do
            for _, Swings in pairs(Sets) do
                local Last, Count = 0, 0
                for Index in pairs(Swings) do Last, Count = math.max(Last, Index), Count + 1 end
                if Count >= 3 then
                    for Index, Id in pairs(Swings) do
                        if Index == Last then Combo.Final[Id] = true else Middle[Id] = true end
                    end
                end
            end
        end
        for Id in pairs(Middle) do Combo.Final[Id] = nil end
    end)
end

function Farm.ComboSwing(Track)
    if not (Alive() and Farm.Running and Farm.Target and Track.Animation) then return end
    local Id = tostring(Track.Animation.AnimationId):match("%d+")
    if not (Id and Farm.Combo.Final[Id]) then return end
    -- Fast Attack: the other weapons can still hit while this one rests -> no lift, rest only the weapon that
    -- just ended its combo (the anim arrives ~0.08s after its call, before the next swap at 0.2s)
    if Farm.FastActive() and Farm.Fast.On and Farm.Fast.Last then
        local Fast = Farm.Fast
        Fast.Ready[Fast.Last] = math.max(Fast.Ready[Fast.Last] or 0, os.clock() + Fast.ComboRest)
        return
    end
    local Name = Game.WeaponName()
    if Name then Farm.Combo.Seen[Name] = true end
    Farm.ComboLift(Farm.Combo.Wait)
end

-- before every farm M1 / true = the timer says the combo is over, skip this one
function Farm.ComboAttack(Character, Name)
    local Combo = Farm.Combo
    local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
    local Animator = Humanoid and Humanoid:FindFirstChildOfClass("Animator")
    if Animator and not Combo.Hooked[Animator] then
        Combo.Hooked[Animator] = true
        TrackConnection(Animator.AnimationPlayed:Connect(Farm.ComboSwing))
    end
    if Combo.Seen[Name] or Farm.HeightOverride or Farm.Fast.On then return false end
    local Now = os.clock()
    if not Combo.Since or Combo.Weapon ~= Name or Now - (Combo.LastAt or 0) > 2 then Combo.Since = Now end
    Combo.LastAt, Combo.Weapon = Now, Name
    if Now - Combo.Since < Combo.Fallback then return false end
    Farm.ComboLift(0)
    return true
end

function Farm.Start()
    if Farm.Running then return end
    Farm.Running = true
    Dodge.Start()
    pcall(Farm.ComboScan)
    Farm.Gen = (Farm.Gen or 0) + 1
    Farm.Beat, Farm.AttackBeat, Skill.Beat = os.clock(), os.clock(), os.clock()
    Skill.Casting = false
    local Gen = Farm.Gen
    -- hook พัง = ฟาร์มยังต้องวิ่ง (เดิม error ตรงนี้ = Running ค้าง true ไม่มีลูป)
    local HookOk, HookErr = pcall(Farm.HookRepeat)
    if not HookOk then warn("[ValkyrieHub] QuestRepeat hook: " .. tostring(HookErr)) end
    if Config().SilentAim then
        local AimOk, AimErr = pcall(Aim.Hook)
        if not AimOk then warn("[ValkyrieHub] Silent Aim hook: " .. tostring(AimErr)) end
    end

    Farm.Connection = TrackConnection(RunService.Heartbeat:Connect(function(Dt)
        if Farm.On() then pcall(Farm.Pin, Dt) else Farm.FooterHide() end
    end))

    task.spawn(function()
        while Farm.On() and Gen == Farm.Gen do
            Farm.Beat = os.clock()
            local Ok, Err = pcall(Farm.Step)
            if not Ok then warn("[ValkyrieHub] Farm: " .. tostring(Err)) end
            pcall(Game.SaveSpawns)
            task.wait(0.2)
        end
        if Gen == Farm.Gen then Farm.Stop() end
    end)

    task.spawn(function()
        while Farm.On() and Gen == Farm.Gen do
            Farm.AttackBeat = os.clock()
            -- new turn = pin onto the new mob now, then one frame so the position reaches the server before the swing
            -- (Heartbeat:Wait alone resumed before Farm.Pin ran: measured 2026-11-23, half the swings 190-250 studs off)
            local Ok, Switched = pcall(Farm.SwitchStep)
            if Ok and Switched then
                pcall(Farm.Pin, 0)
                RunService.Heartbeat:Wait()
            end
            pcall(Farm.Attack)
            task.wait(Farm.AttackWait())
        end
    end)

    task.spawn(function()
        while Farm.On() and Gen == Farm.Gen do
            Skill.Beat = os.clock()
            -- แผนที่ห้ามสู้ (ตกปลา: กดสกิล / สลับอาวุธ = เกมยกเลิกการตก) = ไม่กดสกิล
            if (Config().AutoSkill or Config().AutoTransform) and not Dodge.Active() and not Farm.ComboLifted()
                and not (Farm.Plan and Farm.Plan.NoCombat) then
                local Ok, Err = pcall(Skill.Step)
                if not Ok then
                    Skill.Casting = false
                    warn("[ValkyrieHub] Skill: " .. tostring(Err))
                end
            end
            task.wait(0.1)
        end
    end)
end

function Farm.Stop()
    if not Farm.Running then return end
    Farm.Running = false
    if Farm.Anchored then
        if Farm.LandHook then pcall(Farm.LandHook) end
        pcall(function() Farm.Anchored.Anchored = false end)
        Farm.Anchored = nil
    end
    Farm.Target, Farm.Hover = nil, nil
    if Farm.Connection then
        pcall(function() Farm.Connection:Disconnect() end)
        Farm.Connection = nil
    end
    Farm.FooterHide()
    Farm.UnhookRepeat()
    Aim.Point = nil
    if not Config().PlayerAim then Aim.Unhook() end
end

function Farm.Refresh()
    if Farm.On() then Farm.Start() else Farm.Stop() end
end

-- กันฟาร์มไม่เริ่ม: เดิมพึ่ง callback ของ toggle ตอนสร้าง UI อย่างเดียว - build บนเว็บ (obf) โหลดแล้วฟาร์มไม่เริ่ม
-- จนกว่าจะกด toggle ใหม่ (วัดสด 2026-11-15: ตัวนิ่งที่เดิม ทั้งที่ Auto Sea Event เปิด) -> ทุก 3 วิ ควรทำงานแต่ไม่วิ่ง
-- (ไม่ได้เริ่ม / ลูปตายค้าง Running = true) = เริ่มใหม่
-- "farms for a while, then stops hitting and stops using skills" (user 2026-11-21): the attack / skill loops call
-- game code that waits on SkillAction:InvokeServer - one reply that never comes parks that loop for good, and only
-- the Step loop had a heartbeat. Every loop has one now, plus a damage check (target in reach, HP not moving).
-- A restart drops the parked threads (Gen), clears a stuck Casting / TotalDoing and logs why to Farm.StallLog.
Farm.StallLog = "Valkyrie Hub/KL_stall.log"
Farm.DamageStall = 20

function Farm.StallState()
    local Character = Game.Character()
    local Target = Farm.Target
    local Root, Humanoid
    if Target then Root, Humanoid = Game.MobRoot(Target) end
    local _, Me = Game.Character()
    local Cooldowns = { }
    local Env = getrenv and getrenv()
    local G = Env and type(Env._G) == "table" and Env._G
    local List = G and rawget(G, "Cooldowns")
    local Meta = type(List) == "table" and getmetatable(List)
    if type(Meta) == "table" then
        for Key, Value in pairs(Meta) do
            if type(Key) == "string" and Key:sub(1, 2) ~= "__" and Value then table.insert(Cooldowns, Key) end
        end
    end
    local Tool = Character and Character:FindFirstChildOfClass("Tool")
    return ("target=%s hp=%s dist=%s casting=%s doing=%s cds=%s tool=%s weapon=%s quest=%s plan=%s dodge=%s")
        :format(Target and Target.Name or "-", Humanoid and math.floor(Humanoid.Health) or "-",
            Root and Me and math.floor((Root.Position - Me.Position).Magnitude) or "-", tostring(Skill.Casting),
            tostring(Character and Character:FindFirstChild("TotalDoing") ~= nil), table.concat(Cooldowns, ","),
            Tool and Tool.Name or "-", tostring(Game.WeaponName()), LocalPlayer.CurrentQuest.Value,
            tostring(Farm.Plan ~= nil), tostring(Dodge.Active()))
end

function Farm.Restart(Reason)
    local Line = ("[%s] %s | %s"):format(os.date("%H:%M:%S"), Reason, select(2, pcall(Farm.StallState)) or "?")
    warn("[ValkyrieHub] Farm restart: " .. Line)
    pcall(function()
        if not isfolder("Valkyrie Hub") then makefolder("Valkyrie Hub") end
        if appendfile and isfile(Farm.StallLog) then appendfile(Farm.StallLog, Line .. "\n")
        else writefile(Farm.StallLog, Line .. "\n") end
    end)
    local Character = Game.Character()
    if Character then
        for _, Each in ipairs(Character:GetChildren()) do
            if Each.Name == "TotalDoing" then pcall(Each.Destroy, Each) end
        end
    end
    Skill.Casting = false
    pcall(Farm.Stop)
end

function Farm.DamageCheck()
    -- lifted = out of reach on purpose: must not reset the no-damage timer every combo
    if Farm.ComboLifted() then return false end
    local Target = Farm.Target
    local Root, Humanoid
    if Target then Root, Humanoid = Game.MobRoot(Target) end
    local _, Me = Game.Character()
    local Near = Root and Humanoid and Me and (Root.Position - Me.Position).Magnitude <= (Farm.Reach or 40)
    if not Near or Target ~= Farm.CheckTarget or Humanoid.Health ~= Farm.CheckHealth then
        Farm.CheckTarget, Farm.CheckHealth, Farm.CheckSince = Target, Humanoid and Humanoid.Health, os.clock()
        return false
    end
    return os.clock() - Farm.CheckSince > Farm.DamageStall
end

task.spawn(function()
    task.wait(3)
    while Alive() do
        local Ok, Should = pcall(Farm.On)
        if Ok and Should then
            local Now = os.clock()
            if Farm.Running then
                if Now - (Farm.Beat or 0) > 10 then Farm.Restart("step loop stalled")
                elseif Now - (Farm.AttackBeat or Now) > 10 then Farm.Restart("attack loop stalled")
                elseif Now - (Skill.Beat or Now) > 30 then Farm.Restart("skill loop stalled")
                elseif select(2, pcall(Farm.DamageCheck)) == true then
                    Farm.CheckSince = Now
                    Farm.Restart("no damage for " .. Farm.DamageStall .. "s")
                end
            end
            if not Farm.Running then pcall(Farm.Start) end
        end
        task.wait(3)
    end
end)

local FarmSection = MainPage:Section({ Name = "Farm Level", Icon = "swords", Side = 1 })

FarmSection:Toggle({
    Name = "Auto Farm Level",
    Description = "Take the best quest for your level, kill the mobs and repeat it",
    Main = true,
    Flag = "KLAutoFarmLevel",
    Default = Config().AutoFarmLevel,
    Callback = function(Value)
        Config().AutoFarmLevel = Value
        SaveConfiguration()
        Farm.Refresh()
    end
})

FarmSection:Toggle({
    Name = "Stop At Level",
    Description = "Turn Auto Farm Level off when you reach the level below",
    Flag = "KLStopAtLevel",
    Default = Config().StopAtLevel,
    Callback = function(Value)
        Config().StopAtLevel = Value
        SaveConfiguration()
    end
})

FarmSection:Slider({
    Name = "Stop Level",
    Description = "Level where Stop At Level turns the farm off",
    Flag = "KLStopLevel",
    Min = 1,
    Max = 5450,
    Default = Config().StopLevel,
    Callback = function(Value)
        Config().StopLevel = Value
        SaveConfiguration()
    end
})

-- Auto Executor: hub ต้องรันใหม่ทุกครั้งที่ย้าย place (ย้าย Sea / ย้ายเซิร์ฟ) -> queue_on_teleport โค้ด loader
-- เดิม queue เฉพาะตอนมี getgenv().ValkyrieLoader (loader ไม่ได้ตั้ง = ไม่เคย queue) และเฉพาะตอนเปิด Auto Join
-- (ผู้ใช้ 2026-10-06: Auto Executor ไม่ทำงาน) -> ใช้ loader ของเว็บเสมอ (key อยู่ในไฟล์ MyKey หลังยืนยันครั้งแรก
-- ส่ง LicenseKey / Mode ที่ตั้งไว้ต่อให้ด้วย) / queue ตั้งแต่โหลด ไม่รอ OnTeleport: วาร์ปที่ server สั่ง
-- (กด Leave / หมดคิว) บาง executor ไม่ยิง OnTeleport ทัน
-- วัดสด: บาง executor เก็บ queue ได้อันเดียว อันหลังทับ (DexBridge queue ตัวเองตอน OnTeleport = ของเราหาย)
-- -> queue ซ้ำตอนเริ่มวาร์ปด้วย (หน่วง 0.3 วิ ให้เป็นอันหลังสุด) / เก็บได้หลายอัน = Hops.Wrap ให้รันแค่อันล่าสุดของเรา
do
local LoaderUrl = "https://www.valkyriehub.net/api/raw/loading"
local LoaderQueuedAt = nil
local LoaderWrapped = nil

local function LoaderSource()
    if type(getgenv().ValkyrieLoader) == "string" and getgenv().ValkyrieLoader ~= "" then
        return getgenv().ValkyrieLoader
    end
    local Lines = { }
    for _, Name in ipairs({ "LicenseKey", "License", "Key", "ValkyrieKey", "Mode", "ValkyrieProduct" }) do
        local Value = getgenv()[Name]
        if type(Value) == "string" and Value ~= "" then
            table.insert(Lines, ("getgenv().%s = %q"):format(Name, Value))
        end
    end
    table.insert(Lines, ("loadstring(game:HttpGet(%q))()"):format(LoaderUrl))
    return "if getgenv().ValkyrieBooted == game.JobId then return end getgenv().ValkyrieBooted = game.JobId\n" .. table.concat(Lines, "\n")
end

-- Hop For Sea Event: เดิมทุกเซิร์ฟที่ย้ายไปต้องโหลด loader + hub ทั้งก้อนก่อนจะรู้ว่าต้องย้ายต่อ (ผู้ใช้ 2026-11-15:
-- รอนานเกินไป) -> queue สคริปต์ย้ายตัวเล็กแทน: เข้าเซิร์ฟใหม่ = อ่านตัวนับ/บอสทะเลเอง ไม่ใช่ = ย้ายต่อทันที
-- (queue ตัวเองไปด้วย) / ใช่ / ไม่มีตัวนับ / ย้ายครบ 30 ครั้ง / ย้ายไม่ได้ = ค่อยรัน loader ปกติ
-- ใช้เฉพาะวาร์ปที่ hub สั่งภายใน 60 วิ (เลยจากนั้น เช่นย้ายทะเลทีหลัง = กลับไป queue loader ปกติ)
local SeaHopBody = [=====[
local SRC, N, WantText, Minutes, LOADER, Seen = ...
Seen = (Seen or "") .. "," .. game.JobId:sub(1, 8)
local genv = (getgenv and getgenv()) or _G
if genv.ValkyrieBooted == game.JobId then return end
if not game:IsLoaded() then game.Loaded:Wait() end
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Me = Players.LocalPlayer
while not Me do task.wait() Me = Players.LocalPlayer end
pcall(Core.Mark, game.JobId)
-- the place can send us on before this step decides anything: the entry place 4520749081 routes to the player's sea
-- ~2s after arrival (measured 2026-11-29, RequestedFromServer with an empty queue = chain gone, stood forever) ->
-- until Hop() queues the next step or Run() hands over to the hub, any teleport re-queues this same step
local Again = nil
do
    local Queue = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
    if Queue then
        local Q = "====="
        local Same = ("local SRC = [" .. Q .. "[%s]" .. Q .. "] loadstring(SRC)(SRC, %d, %q, %d, %q, %q)"):format(SRC, N, WantText, Minutes, LOADER, Seen:sub(-360))
        local Wrapped, Id = Core.Wrap(Same)
        Again = Me.OnTeleport:Connect(function(State)
            if State == Enum.TeleportState.Started or State == Enum.TeleportState.RequestedFromServer then
                Core.Queue(Queue, Wrapped, Id)
            end
        end)
    end
end
local function Drop()
    if Again then Again:Disconnect() Again = nil end
end
local Want = { }
for Name in WantText:gmatch("[^,]+") do Want[Name] = true end
local function Run()
    Drop()
    local F = loadstring(LOADER)
    if F then F() end
end
local function Secs(T)
    if type(T) ~= "string" then return nil end
    local H, M, S = T:match("(%d+):(%d+):(%d+)")
    if H then return tonumber(H) * 3600 + tonumber(M) * 60 + tonumber(S) end
    M, S = T:match("(%d+):(%d+)")
    return M and tonumber(M) * 60 + tonumber(S) or nil
end
local function Good()
    local SK, GS, T3 = RS:GetAttribute("SeaMonsterSpawnText"), RS:GetAttribute("GhostShipSpawnText"), RS:GetAttribute("ThirdSeaMonsterSpawnText")
    for _, Name in ipairs({ "SeaMonster", "GhostMonster" }) do
        local F = workspace:FindFirstChild(Name)
        if F then
            for _, M in ipairs(F:GetChildren()) do
                -- a killed one stays in the folder a while (measured: dead Eldritch Crab, timer already 28 min)
                local H = M:FindFirstChildOfClass("Humanoid")
                if Want[Name == "GhostMonster" and "Ghost Ship" or M.Name] and not (H and H.Health <= 0) then return true end
            end
        end
    end
    -- Third Sea: every boss has its own timer, the sea monster one also says which monster is next
    if T3 ~= nil then
        local Monster = workspace:FindFirstChild("Monster")
        for _, F in ipairs({ workspace:FindFirstChild("MOB") or false, Monster and Monster:FindFirstChild("Boss") or false }) do
            for _, M in ipairs(F and F:GetChildren() or { }) do
                local H = M:FindFirstChildOfClass("Humanoid")
                if Want[M.Name] and not (H and H.Health <= 0) then return true end
            end
        end
        return #Core.Soon(Want, Minutes) > 0 or (Core.HereBetter(Want, Minutes))
    end
    -- ไม่มีตัวนับ Sea King / Ghost Ship (Sea 1 / Sea 3) = ไม่รู้เวลาเกิด -> ย้ายต่อ (ผู้ใช้ 2026-11-21)
    if SK == nil and GS == nil then return false end
    local Hydra = RS:GetAttribute("Hydra") == true
    local King = (Hydra and Want.HydraSeaKing) or (not Hydra and Want.SeaKing)
    local A, B = Secs(SK), Secs(GS)
    local Dead = false
    local Island = workspace:FindFirstChild("Island")
    for _, Each in ipairs(Island and Island:GetChildren() or { }) do
        local Clock = (Each.Name:find("^Legacy Island") or Each.Name:find("^Hydra Island") or Each.Name == "Sea King Thunder")
            and Each:FindFirstChild("ClockTime")
        local Label = Clock and Clock:FindFirstChild("Countdown", true)
        if Label and Label:IsA("TextLabel") and Label.Text:match("%d+:%d+:%d+") and Label.Text ~= "00:05:00" then Dead = true end
    end
    if King and Dead and type(SK) == "string" and not A then King = false end
    if (King and type(SK) == "string" and not A) or (Want["Ghost Ship"] and type(GS) == "string" and not B) then return true end
    if King and A and A <= Minutes * 60 then return true end
    if Want["Ghost Ship"] and B and B <= Minutes * 60 then return true end
    return false
end
local function Hop()
    Drop()
    local Queue = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
    if not Queue then return false end
    local Q = "====="
    local Next = ("local SRC = [" .. Q .. "[%s]" .. Q .. "] loadstring(SRC)(SRC, %d, %q, %d, %q, %q)"):format(SRC, N + 1, WantText, Minutes, LOADER, Seen:sub(-360))
    local Id
    Next, Id = Core.Wrap(Next)
    -- queued again at Started for one-slot executors (last one wins) / same id = runs once where they pile up
    local Conn = Me.OnTeleport:Connect(function(State)
        if State == Enum.TeleportState.Started then task.delay(0.3, function() Core.Queue(Queue, Next, Id) end) end
    end)
    Core.Queue(Queue, Next, Id)
    -- same list / retry core as the hub (Boss.HopBody is pasted in front of this source)
    local Options = Core.AgeOptions(Want, Minutes) or { }
    Options.RetryWait = type(HopUi) == "table" and HopUi.Retry or nil
    Core.Run(Options)
    Conn:Disconnect()
    return false
end
local T = os.clock()
-- ตัวนับมากับ ReplicatedStorage ตอนโหลดเกม (รอสั้น ๆ พอ - ทะเลที่ไม่มีตัวนับไม่ต้องรอนาน)
while RS:GetAttribute("SeaMonsterSpawnText") == nil and RS:GetAttribute("GhostShipSpawnText") == nil
    and RS:GetAttribute("ThirdSeaMonsterSpawnText") == nil and os.clock() - T < 1.5 do task.wait(0.1) end
-- Third Sea: the marker can land a moment after the attribute, without it any monster would count as the wanted one
while RS:GetAttribute("ThirdSeaMonsterSpawnText") ~= nil and os.clock() - T < 3 do
    local Named = false
    for _, Each in ipairs(Core.Timers()) do Named = Named or (Each.Event and Each.Key ~= nil) end
    if Named then break end
    task.wait(0.1)
end
local Verdict = N >= 30 or Good() ~= false
do
    local Born = RS:GetAttribute("ServerCreatedAt")
    local Here = Core.HereLeft(Want)
    Core.Log(("arrive #%d age=%s here=%s stay=%s"):format(N, Born and tostring(os.time() - Born) or "?", tostring(Here), tostring(Verdict)))
end
if Verdict then return Run() end
-- Hop Delay popup here too (HopUi comes from Boss.QueueSeaHop): Turn Off Hop = hop keys off in the config file, then the hub
if type(HopUi) == "table" and (tonumber(HopUi.Delay) or 0) > 0 then
    Core.Log(("arrive #%d wait %ss"):format(N, tostring(HopUi.Delay)))
    if Core.Prompt(tonumber(HopUi.Delay), HopUi.Texts) == "off" then
        local Http = game:GetService("HttpService")
        for _, Path in ipairs({ HopUi.File, HopUi.File .. ".bak" }) do
            pcall(function()
                if not isfile(Path) then return end
                local Data = Http:JSONDecode(readfile(Path))
                for _, Key in ipairs(HopUi.Keys) do Data[Key] = false end
                writefile(Path, Http:JSONEncode(Data))
            end)
        end
        Core.Log("hop turned off from the popup")
        return Run()
    end
end
if not Hop() then Run() end
]=====]
local SeaHopQueue = nil

function Boss.QueueSeaHop(Want, Minutes)
    local Names = { }
    for Name, On in pairs(Want) do
        if On then table.insert(Names, Name) end
    end
    if #Names == 0 then SeaHopQueue = nil return end
    local Q = "====="
    SeaHopQueue = {
        At = os.clock(),
        Code = ("local SRC = [" .. Q .. "[%s]" .. Q .. "] loadstring(SRC)(SRC, 0, %q, %d, %q, %q)"):format(
            "local Core = (function()\n" .. Boss.HopBody .. "\nend)()\n"
                .. ("local HopUi = game:GetService(\"HttpService\"):JSONDecode(%q)\n"):format(HttpService:JSONEncode({
                    Delay = math.max(0, tonumber(Config().HopDelay) or 0), Retry = Config().HopRetryDelay, File = filenameConfiguration, Keys = Boss.HopKeys,
                    Texts = Boss.HopTexts("No sea event soon - hopping server") }))
                .. SeaHopBody,
            table.concat(Names, ","), math.floor(tonumber(Minutes) or 5), LoaderSource(), game.JobId:sub(1, 8)),
    }
end
-- Reset Settings: run the loader again in this server (the new hub cleans this one up and reads the saved config)
function ReloadHub()
    local Chunk = loadstring(LoaderSource())
    if not Chunk then return false end
    getgenv().ValkyrieBooted = nil
    task.spawn(Chunk)
    return true
end

-- player hunts (V3 fruit users / Auto Bounty) mark Boss.ForceQueueAt: they hop server after server, so the loader
-- is queued for those hops even with Auto Executor off (user 2026-12-07)
function Boss.ForceQueue() return os.clock() - (Boss.ForceQueueAt or -1e9) < 120 end
function QueueLoader()
    if not (getgenv().ConfigurationTable.AutoExecutor or Boss.ForceQueue()) then return end
    local Queue = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
    if type(Queue) ~= "function" then return end
    local Code = (SeaHopQueue and os.clock() - SeaHopQueue.At < 60 + (tonumber(Config().HopDelay) or 0)) and SeaHopQueue.Code or LoaderSource()
    -- same code = same id (the 0.3s requeue at teleport start must not move the id past the chunk that got delivered)
    if LoaderWrapped and LoaderWrapped.Code ~= Code then LoaderWrapped = nil end
    if not LoaderWrapped then
        local Wrapped, Id = Boss.Hops.Wrap(Code)
        LoaderWrapped = { Code = Code, Wrapped = Wrapped, Id = Id }
    end
    if Boss.Hops.Queue(Queue, LoaderWrapped.Wrapped, LoaderWrapped.Id) then LoaderQueuedAt = os.clock() end
end

getgenv().ValkyrieBooted = game.JobId -- รันอยู่แล้วในเซิร์ฟนี้ (executor ที่ getgenv ติดข้ามเซิร์ฟ: JobId ใหม่ = รันได้)
QueueLoader()
TrackConnection(LocalPlayer.OnTeleport:Connect(function(State)
    if State ~= Enum.TeleportState.Started and State ~= Enum.TeleportState.InProgress then return end
    if LoaderQueuedAt and os.clock() - LoaderQueuedAt < 5 then return end -- วาร์ปเดียวยิง OnTeleport หลายครั้ง
    LoaderQueuedAt = os.clock()
    task.delay(0.3, QueueLoader)
end))
end

---- Sea ----
--
-- ย้ายทะเล = ปุ่มหน้า Server Browser ของเกม: EtcFunction:InvokeServer("TeleportSea", { SeaName = "SecondSea" })
-- (คืนค่า truthy = กำลังวาร์ป / falsy = ไปไม่ได้ เช่นยังไม่ปลดล็อก) / PlaceId: 1st 4520749081, 2nd 6381829480,
-- 3rd 15759515082 / เลเวลที่เปิด Sea 2 = 2250, Sea 3 = 4000
Sea = {
    Places = { [4520749081] = 1, [6381829480] = 2, [15759515082] = 3 },
    Keys = { "FirstSea", "SecondSea", "ThirdSea" },
    Names = { "First Sea", "Second Sea", "Third Sea" },
    Failed = { },
}

function Sea.Current()
    if Sea.Places[game.PlaceId] then return Sea.Places[game.PlaceId] end
    local Ok, Text = pcall(function() return LocalPlayer.PlayerGui.MainGui.StarterFrame.VersionText.Text end)
    return Ok and tonumber(tostring(Text):match("Sea(%d)")) or 1
end

-- Quiet = ไม่เด้งแจ้งเตือนตอนไปไม่ได้ (Auto Sea ลองซ้ำเอง)
function Sea.Teleport(Index, Quiet)
    local Remote = Game.Remote("Functions", "EtcFunction")
    if not (Remote and Sea.Keys[Index]) then return false end
    pcall(QueueLoader)
    local Ok, Result = pcall(function()
        return Remote:InvokeServer("TeleportSea", { SeaName = Sea.Keys[Index] })
    end)
    if not (Ok and Result) then
        Sea.Failed[Index] = os.clock()
        if not Quiet then Library:Notify("Valkyrie Hub", "Can't travel to " .. Sea.Names[Index] .. " yet", 5) end
        return false
    end
    return true
end

---- Auto Sea 2 / Auto Sea 3 ----
--
-- คุยกับ NPC = Functions.CheckQuest:InvokeServer(<Part ใน AllNPC>) ตอนยืนห่าง <15 studs (Services.NPCTalk:
-- NPC ที่ไม่มีใน ChatDialogue -> server จัดการเอง: The Squid / Summon Tentacle / Elite Pirate)
-- วัตถุดิบ = EntityLoot.LootConfigs (วัดสด 2026-11-14) / Log = ตี M1 ใส่ต้นไม้ (tag "Tree") ~1 ชิ้นต่อ 6 ครั้ง
-- Sea 2: Seasoned Fishman ดรอป Map 100% ตอน SecondSeaProgression ยังเป็น "No" -> ถือ Map / "Yes" = ไปคุย
--        Elite Pirate / Traveler แล้วลอง TeleportSea
-- Sea 3: ยังไม่มี ThirdSea ใน Misc -> ฟาร์มวัตถุดิบ (ข้ามทะเลไปหาเองถ้าทะเลนี้ไม่มี) -> คราฟ Heart of Sea ที่ Jack Stones
--        -> คุย Summon Tentacle -> ตี Kraken Tentacle (เฉพาะคนเรียก, 6 นาที) -> TeleportSea ThirdSea / คุย The Squid
Sea.TalkAt, Sea.TryAt, Sea.TreeUsed, Sea.Skip = { }, { }, { }, { }
Sea.Recipe = { ["Log"] = 50, ["Fresh Fish"] = 50, ["Pile of Bones"] = 10, ["Sea King's Blood"] = 1, ["Angellic's Feather"] = 15, ["Undead's Ooze"] = 10 }
Sea.Sources = {
    ["Angellic's Feather"] = { [1] = { "Sky Soldier [Lv. 800]", "Ball Man [Lv. 850]", "Cloud Warrior [Lv. 900]", "Rumble Man [Lv. 950]" } },
    ["Fresh Fish"] = { [1] = { "Fishman [Lv. 2000]", "Combat Fishman [Lv. 2050]", "Sword Fishman [Lv. 2100]", "Soldier Fishman [Lv. 2150]", "True Karate Fishman [Lv. 1850]" } },
    ["Undead's Ooze"] = { [1] = { "Elite Zombie [Lv. 1550]", "Zombie [Lv. 1500]", "Revenant [Lv. 1600]" }, [2] = { "Sally [Lv. 3450]" } },
    ["Pile of Bones"] = { [2] = { "Elite Skeleton [Lv. 3100]", "Skull Pirate [Lv. 3050]" } },
}
Sea.BloodBosses = { ["SeaKing"] = true, ["Sea King"] = true, ["HydraSeaKing"] = true, ["SeaDragon"] = true }

-- แจ้งเฉพาะตอนขั้นตอนเปลี่ยน (ตัวเลขนับของไม่นับ)
function Sea.Say(Text)
    local Key = Text:gsub("%d+/%d+", "")
    if Sea.Said == Key or os.clock() - (Sea.SaidAt or -1e9) < 4 then return end
    Sea.Said, Sea.SaidAt = Key, os.clock()
    Library:Notify("Valkyrie Hub", Text, 5)
end

function Sea.Need()
    local List = Game.Module("MaterialList")
    local Entry = List and List["Heart of Sea"]
    local Need = type(Entry) == "table" and type(Entry.CraftList) == "table" and Entry.CraftList.MaterialNeed
    return type(Need) == "table" and Need or Sea.Recipe
end

function Sea.HasThirdSea()
    local Ok, Result = pcall(function() return getrenv()._G.CheckAwakeClient(LocalPlayer, "ThirdSea") end)
    return Ok and Result and true or false
end

-- auto travel (Sea.Auto, further down) holds a sea for the system ranked highest: others travel elsewhere only when
-- it has not decided for a few seconds (Items / Kaido / Skull farm used to drag us back and forth)
function Sea.AutoAllow(Index)
    local Hold = Sea.AutoHold
    return not Hold or os.clock() - Hold.At > 6 or Hold.Sea == Index
end

-- ย้ายทะเลจาก Auto Sea (ลองซ้ำได้ทุก Wait วิ)
function Sea.Go(Index, Wait)
    if os.clock() - (Sea.TryAt[Index] or -1e9) < (Wait or 60) then return false end
    Sea.TryAt[Index] = os.clock()
    return Sea.Teleport(Index, true)
end

-- ยืนข้าง NPC แล้วคุย (ถึงที่แล้วค่อยยิง, ยิงซ้ำได้ทุก Every วิ)
-- Accept = NPC ฝั่ง server (Summon Tentacle / The Squid): CheckQuest แล้ว server เปิด ScreenGui ชื่อ NPC มีปุ่ม Accept
-- (Script ฝั่ง server) -> ต้องคลิกจริง (Items.ClickAccept ผ่าน Sea.ClickAccept) แล้ว DelGui ปิด (วัดสด 2026-11-15:
-- เดิมยิงแค่ CheckQuest = กล่องถามค้าง ไม่เรียก Kraken)
function Sea.Talk(Name, Every, Accept)
    local AllNPC = workspace:FindFirstChild("AllNPC")
    local Part = AllNPC and AllNPC:FindFirstChild(Name)
    if not (Part and Part:IsA("BasePart")) then return nil end
    local _, Root = Game.Character()
    if Root and not Sea.Talking and (Root.Position - Part.Position).Magnitude < 12
        and os.clock() - (Sea.TalkAt[Name] or -1e9) > (Every or 8) then
        Sea.TalkAt[Name] = os.clock()
        local Remote = Game.Remote("Functions", "CheckQuest")
        if Remote and not Accept then
            task.spawn(pcall, Remote.InvokeServer, Remote, Part)
        elseif Remote then
            Sea.Talking = true
            task.spawn(function()
                pcall(function()
                    local Old = LocalPlayer.PlayerGui:FindFirstChild(Name)
                    if Old and Old:FindFirstChild("DelGui") then Old.DelGui:FireServer() task.wait(0.5) end
                    Remote:InvokeServer(Part)
                    local Gui = LocalPlayer.PlayerGui:WaitForChild(Name, 5)
                    if Gui and Sea.ClickAccept then
                        Sea.ClickAccept(Gui)
                        task.wait(3)
                    end
                    if Gui and Gui.Parent and Gui:FindFirstChild("DelGui") then Gui.DelGui:FireServer() end
                    getrenv()._G.NPCTalk = false
                end)
                Sea.TalkAt[Name] = os.clock()
                Sea.Talking = false
            end)
        end
    end
    return { Stand = Part.Position }
end

-- ต้นไม้ใกล้สุด (tag Tree) ยืนข้างโคนต้นแล้วตี / 10 วิ Log ไม่เพิ่ม = ต้นนี้หมด พัก 2 นาทีไปต้นอื่น
function Sea.ChopPlan()
    local _, Root = Game.Character()
    if not Root then return nil end
    local Logs = Boss.MaterialCount("Log")
    local Tree = Sea.Tree
    if Tree and Tree.Parent then
        if Logs > Sea.TreeLogs then Sea.TreeLogs, Sea.TreeGain = Logs, os.clock() end
        if os.clock() - Sea.TreeGain > 10 then
            Sea.TreeUsed[Tree] = os.clock()
            Tree = nil
        end
    else
        Tree = nil
    end
    if not Tree then
        local Best
        for _, Each in ipairs(game:GetService("CollectionService"):GetTagged("Tree")) do
            if (Each:IsA("Model") or Each:IsA("BasePart")) and os.clock() - (Sea.TreeUsed[Each] or -1e9) > 120 then
                local Distance = (Each:GetPivot().Position - Root.Position).Magnitude
                if not Best or Distance < Best then Tree, Best = Each, Distance end
            end
        end
        Sea.Tree, Sea.TreeLogs, Sea.TreeGain = Tree, Logs, os.clock()
    end
    if not Tree then return nil end
    local Center, Size
    if Tree:IsA("Model") then Center, Size = Tree:GetBoundingBox() else Center, Size = Tree.CFrame, Tree.Size end
    local Base = Center.Position - Vector3.new(0, Size.Y / 2 - 3, 0)
    return { Chop = CFrame.new(Base + Vector3.new(4, 0, 0), Base) }
end

-- บอสทะเลที่ดรอป Sea King's Blood (Sea King 10% / Sea Dragon 20%)
function Sea.BloodPlan()
    for _, Folder in ipairs(Boss.Folders()) do
        for _, Model in ipairs(Folder:GetChildren()) do
            if Sea.BloodBosses[Model.Name] and Game.MobRoot(Model) then return { Target = Model, Sea = true } end
        end
    end
    local Search = Boss.SeaSearchPoint()
    return Search and { Stand = Search } or nil
end

-- Kraken Tentacle ที่เราเรียก (วัดสด 2026-11-15): workspace.Monster.Boss "Tentacle" x7 ล้อมแท่นรัศมี ~333 studs สูง y~179
-- attr SoloDamage = ชื่อคนเรียก (ตีได้คนเดียว) / BossID = SecondSeaTentacle -> ของเรา = ตีก่อนทุกอย่าง
-- (เดิมดูแค่ตอนมี Heart / Auto Sea 3 เปิด -> เรียกแล้วไปฟาร์มมอนทิ้ง Tentacle)
function Sea.SoloTentacle()
    local _, Root = Game.Character()
    local Best, BestDistance
    for _, Folder in ipairs(Boss.Folders()) do
        for _, Model in ipairs(Folder:GetChildren()) do
            local Part = Model:GetAttribute("SoloDamage") == LocalPlayer.Name and Game.MobRoot(Model)
            if Part then
                local Distance = Root and (Part.Position - Root.Position).Magnitude or 0
                if not BestDistance or Distance < BestDistance then Best, BestDistance = Model, Distance end
            end
        end
    end
    return Best
end

-- เช็คทุก 1 วิ (Farm.On ถูกเรียกทุกเฟรม ห้ามวนหาเอง) / เจอ = เริ่มฟาร์มให้แม้ไม่ได้เปิดโหมดไหน
task.spawn(function()
    while Alive() do
        local Ok, Found = pcall(Sea.SoloTentacle)
        Sea.Solo = Ok and Found or nil
        if Sea.Solo and not Farm.Running then pcall(Farm.Start) end
        task.wait(1)
    end
end)

function Sea.TentaclePlan()
    local Solo = Sea.SoloTentacle()
    if Solo then return { Target = Solo, Sea = true } end
    local Altar = Game.NpcPosition("Summon Tentacle")
    if not Altar then return nil end
    local _, Root = Game.Character()
    local Best, BestDistance
    for _, Folder in ipairs(Boss.Folders()) do
        for _, Model in ipairs(Folder:GetChildren()) do
            local Part = Model.Name:find("Tentacle") and Game.MobRoot(Model)
            if Part and (Part.Position - Altar).Magnitude < 1500 then
                local Distance = Root and (Part.Position - Root.Position).Magnitude or 0
                if not BestDistance or Distance < BestDistance then Best, BestDistance = Model, Distance end
            end
        end
    end
    return Best and { Target = Best, Sea = true } or nil
end

-- คราฟ Heart of Sea: ยืนที่ Jack Stones -> เปิดหน้าคราฟ (SpecialShopGui CraftingUI2) -> CraftMaterial
function Sea.CraftPlan()
    local Plan = Sea.Talk("Jack Stones", 1e9)
    if not Plan then return nil end
    local _, Root = Game.Character()
    if Root and (Root.Position - Plan.Stand).Magnitude < 12 and os.clock() - (Sea.CraftAt or -1e9) > 15 then
        Sea.CraftAt = os.clock()
        task.spawn(function()
            local Etc, Craft = Game.Remote("Functions", "EtcFunction"), Game.Remote("Functions", "CraftMaterial")
            if not (Etc and Craft) then return end
            pcall(Etc.InvokeServer, Etc, "SpecialShopGui", { GuiName = "CraftingUI2", CraftWith = "Jack Stones" })
            task.wait(1)
            pcall(Craft.InvokeServer, Craft, "Heart of Sea", "CraftingUI2", 1)
            task.wait(0.5)
            local Gui = LocalPlayer.PlayerGui:FindFirstChild("CraftingUI2")
            if Gui then Gui:Destroy() end
        end)
    end
    return Plan
end

function Sea.Step2()
    if Sea.Go(2, 60) then
        Sea.Say("Auto Sea 2: traveling to Second Sea")
        return nil
    end
    if Boss.MaterialCount("Map") > 0 or Game.Stat("SecondSeaProgression") == "Yes" then
        for _, Name in ipairs({ "Elite Pirate", "Traveler" }) do
            if os.clock() - (Sea.TalkAt[Name] or -1e9) > 8 then
                local Plan = Sea.Talk(Name, 8)
                if Plan then
                    Sea.Say("Auto Sea 2: talking to " .. Name)
                    return Plan
                end
            end
        end
        return Sea.Talk("Elite Pirate", 8) or Sea.Talk("Traveler", 8)
    end
    Sea.Say("Auto Sea 2: killing Seasoned Fishman for the Map")
    local Mob = "Seasoned Fishman [Lv. 2200]"
    return { Mobs = { [Mob] = true }, Npc = Farm.NpcForMob(Mob) }
end

-- เรียก Kraken แล้ว Heart of Sea ถูกใช้ทันที (วัดสด 2026-11-15) -> เดิม Heart = 0 = คิดว่าต้องคราฟใหม่ ย้ายไป Sea 1
-- ฟาร์มทิ้ง Kraken -> จำเวลาที่ Heart หายตอนยืนอยู่แท่นเรียก (เก็บลงไฟล์ ข้ามรีจอย/ย้ายเซิร์ฟ) แล้วอยู่ Sea 2
-- ตี Tentacle / รอที่แท่นต่อ SummonHold วิ จนกว่าจะปลด Third Sea
Sea.SummonFile, Sea.SummonHold = "Valkyrie Hub/KL_Kraken.txt", 600
function Sea.SummonedAt()
    if Sea.Summoned == nil then
        local Ok, Text = pcall(readfile, Sea.SummonFile)
        Sea.Summoned = Ok and tonumber(Text) or 0
    end
    return Sea.Summoned
end
function Sea.MarkSummoned()
    Sea.Summoned = os.time()
    pcall(function()
        if isfolder and not isfolder("Valkyrie Hub") then makefolder("Valkyrie Hub") end
        writefile(Sea.SummonFile, tostring(Sea.Summoned))
    end)
end

-- คืน false = ทำต่อไม่ได้ในตอนนี้ (ยังไม่ปลด Sea 2) ให้ Auto Sea 2 ทำแทน
function Sea.Step3(Current)
    if Sea.HasThirdSea() then
        if Sea.Go(3, 20) then
            Sea.Say("Auto Sea 3: traveling to Third Sea")
            return nil
        end
        if Current == 2 then Sea.BusyAt = os.clock() end
        return Current == 2 and Sea.Talk("The Squid", 15, true) or nil
    end

    local Hearts = Boss.MaterialCount("Heart of Sea")
    -- Heart ลดลงตอนอยู่ติดแท่นเรียก = เรียกสำเร็จ
    local Altar = Game.NpcPosition("Summon Tentacle")
    local _, Me = Game.Character()
    if Sea.LastHearts and Hearts < Sea.LastHearts and Altar and Me and (Me.Position - Altar).Magnitude < 60 then
        Sea.MarkSummoned()
    end
    Sea.LastHearts = Hearts
    if Current == 2 and os.time() - Sea.SummonedAt() < Sea.SummonHold then
        Sea.BusyAt = os.clock()
        local Fight = Sea.TentaclePlan()
        if Fight then
            Sea.Say("Auto Sea 3: fighting Kraken Tentacle")
            return Fight
        end
        Sea.Say(("Auto Sea 3: Kraken summoned - waiting at the altar (%ds)"):format(Sea.SummonHold - (os.time() - Sea.SummonedAt())))
        return Altar and { Stand = Altar } or nil
    end

    if Hearts > 0 then
        if Current ~= 2 then
            if not Sea.Go(2, 60) and Current == 1 and Game.Stat("SecondSeaProgression") ~= "Yes" then return false end
            return nil
        end
        -- เรียก / ตี Tentacle อยู่ = ห้ามย้ายเซิร์ฟ (Hop For Sea Event / Items hop ดู Sea.BusyAt)
        Sea.BusyAt = os.clock()
        local Fight = Sea.TentaclePlan()
        if Fight then
            Sea.Say("Auto Sea 3: fighting Kraken Tentacle")
            return Fight
        end
        Sea.Say("Auto Sea 3: summoning Kraken Tentacle")
        return Sea.Talk("Summon Tentacle", 20, true)
    end

    local Missing, Have, Need = { }, { }, Sea.Need()
    for Name, Amount in pairs(Need) do
        Have[Name] = Boss.MaterialCount(Name)
        if Have[Name] < Amount then Missing[Name] = true end
    end
    local Progress = function(Name) return ("%s %d/%d"):format(Name, Have[Name], Need[Name]) end

    if next(Missing) == nil then
        if Current ~= 2 then
            Sea.Go(2, 60)
            return nil
        end
        Sea.Say("Auto Sea 3: crafting Heart of Sea")
        return Sea.CraftPlan()
    end

    if Missing["Sea King's Blood"] then
        local Plan = Sea.BloodPlan()
        if Plan then
            Sea.Say("Auto Sea 3: Sea King for " .. Progress("Sea King's Blood"))
            return Plan
        end
    end
    -- มอนไม่โผล่ 60 วิ (บอสอย่าง Sally รอเกิด) = ข้ามแหล่งนี้ 5 นาที ไปทำอย่างอื่น / ทะเลอื่นก่อน
    for Name in pairs(Missing) do
        local Mobs = Sea.Sources[Name] and Sea.Sources[Name][Current]
        local Key = Name .. Current
        if Mobs and os.clock() - (Sea.Skip[Key] or -1e9) > 300 then
            local Set = { }
            for _, Mob in ipairs(Mobs) do Set[Mob] = true end
            if Sea.Chasing ~= Key or (Farm.Target and Set[Farm.Target.Name]) then Sea.Chasing, Sea.SeenAt = Key, os.clock() end
            if os.clock() - Sea.SeenAt < 60 then
                Sea.Say("Auto Sea 3: farming " .. Progress(Name))
                return { Mobs = Set, Npc = Farm.NpcForMob(Mobs[1]) }
            end
            Sea.Skip[Key], Sea.Chasing = os.clock(), nil
        end
    end
    if Missing["Log"] then
        local Plan = Sea.ChopPlan()
        if Plan then
            Sea.Say("Auto Sea 3: chopping trees " .. Progress("Log"))
            return Plan
        end
    end

    -- ทะเลนี้ไม่มีแหล่งที่เหลือ -> ไปทะเลที่มี (Sea 1 <-> Sea 2)
    for Name in pairs(Missing) do
        for Index in pairs(Sea.Sources[Name] or { }) do
            if Index ~= Current and Index <= 2 then
                Sea.Say("Auto Sea 3: going to " .. Sea.Names[Index] .. " for " .. Progress(Name))
                if not Sea.Go(Index, 60) and Index == 2 and Game.Stat("SecondSeaProgression") ~= "Yes" then return false end
                return nil
            end
        end
    end
    -- Sea King / Sea Dragon เกิดเฉพาะทะเล 2 (ทะเลแรกไม่มีตัวนับ SeaMonsterSpawnText) -> ไปรอที่นั่น
    if Current ~= 2 then
        Sea.Say("Auto Sea 3: going to Second Sea for " .. Progress("Sea King's Blood"))
        Sea.Go(2, 60)
        return nil
    end
    Sea.WantBlood = os.clock()
    Sea.Say("Auto Sea 3: waiting for Sea King / Sea Dragon (" .. Progress("Sea King's Blood") .. ")")
    return nil
end

function Sea.Step()
    local Current, Level = Sea.Current(), Game.Level()
    if Config().AutoSea3 and Current < 3 and Level >= 4000 then
        local Plan = Sea.Step3(Current)
        if Plan ~= false then return Plan end
    end
    if Config().AutoSea2 and Current == 1 and Level >= 2250 then return Sea.Step2() end
    return nil
end

---- Items (หาของ: ดาบ / หมัด / เผ่า / ฮาคิ) ----
--
-- NPC ฝั่ง server (ไม่มีใน ChatDialogue) = CheckQuest(<Part ใน AllNPC>) ห่าง <15 studs -> server สร้าง ScreenGui
-- ชื่อเดียวกับ NPC ใน PlayerGui (LocalText = บทพูด+เงื่อนไขทั้งหมด, ปุ่ม Accept/Decline มี Script ฝั่ง server รอคลิก)
-- -> คลิก Accept ด้วย VirtualInputManager (คลิกจริงถึง server) แล้ว DelGui:FireServer() ปิด (วัดสด 2026-11-15)
-- สถานะเควส = _G.CheckQuestProgressClient(plr, Key) (PlayerStats.QuestProgression) / ธง = _G.CheckAwakeClient (Misc)
-- ของ = EntityLoot.LootConfigs[มอน] = { ItemName, Chance } -> ฟาร์มจากมอนที่มีเควสในทะเลนี้
-- เปิดได้ทีละหลายอัน ทำตามลำดับในรายการ / มีแล้ว = เปิดไม่ได้ + แจ้ง
local Items = { List = { }, ByKey = { }, TalkAt = { }, Said = { }, WantSea = { }, WantRare = { } }

-- Boss Spawn Within (Items tab, user 2026-12-01): Item Hop stays in a server whose boss spawns within this, otherwise
-- hops to one that does. Own setting, the Sea Event tab keeps its Spawn Within slider.
Items.WithinChoices = { "Under 5 min", "Under 10 min", "Under 20 min", "Under 30 min", "Under 1 hour" }
function Items.Within()
    local Text = tostring(Config().ItemSpawnWithin or "")
    local Number = tonumber(Text:match("(%d+)")) or 10
    return Text:find("hour") and Number * 60 or Number
end
function Items.TimeText(Left)
    Left = math.max(0, math.floor(Left))
    if Left >= 3600 then return ("%d:%02d:%02d"):format(Left // 3600, Left % 3600 // 60, Left % 60) end
    return ("%d:%02d"):format(Left // 60, Left % 60)
end

-- rare bosses on the server clock (Boss.RareClock, measured King Samurai / Ms. Mother)
function Items.RareClockOf(Name)
    for _, Clock in ipairs(Boss.RareClock) do
        if Clock.Name == Name then return Clock end
    end
    return nil
end

-- seconds until Name spawns in this server / nil = no clock known
function Items.BossIn(Name)
    local Clock = Items.RareClockOf(Name)
    local Born = tonumber(ReplicatedStorage:GetAttribute("ServerCreatedAt"))
    if Clock and Born and Clock.Sea == Game.SeaIndex() then return Boss.RareIn(Clock.Every, Born, os.time(), Clock.Offset) end
    return nil
end

-- rare bosses an item waits for right now (this sea)
function Items.RareWanted()
    local Out, Here = { }, Game.SeaIndex()
    for _, Clock in ipairs(Boss.RareClock) do
        local At = Items.WantRare[Clock.Name]
        if At and os.clock() - At < 10 and Clock.Sea == Here then table.insert(Out, Clock) end
    end
    return Out
end

-- hop picker: a server whose clock spawns one of them RareLead..Within away (the list carries CreatedAt)
function Items.RareOptions(Clocks, Minutes)
    if #Clocks == 0 then return nil end
    local Ahead = Minutes * 60
    return { Mode = "Age", By = "soon", Keep = function(Each)
        local Born, Best = tonumber(Each.born), nil
        if not Born then return false end
        for _, Clock in ipairs(Clocks) do
            local In = Boss.RareIn(Clock.Every, Born, os.time(), Clock.Offset)
            if In >= (Clock.Lead or Boss.RareLead) and In <= Ahead and (not Best or In < Best) then Best = In end
        end
        Each.soon = Best
        return Best ~= nil
    end }
end

function Items.G(Name, ...)
    local Ok, Result = pcall(function(...) return getrenv()._G[Name](LocalPlayer, ...) end, ...)
    return Ok and Result or nil
end
-- _G value that may be a plain flag (IsRaceV2Client / IsRaceV3Client are booleans, not functions)
function Items.Flag(Name)
    local Ok, Value = pcall(function() return getrenv()._G[Name] end)
    if not Ok then return nil end
    if type(Value) == "function" then return Items.G(Name) end
    return Value
end
function Items.Awake(Key) return Items.G("CheckAwakeClient", Key) and true or false end
function Items.Progress(Key) return tonumber(Items.G("CheckQuestProgressClient", Key)) end
function Items.Race()
    local Data = Items.G("RaceDecodeClient")
    return type(Data) == "table" and Data.Race or nil
end
function Items.Has(Name)
    local Inventory = LocalPlayer:FindFirstChild("Inventory")
    return Inventory and Inventory:FindFirstChild(Name) ~= nil or false
end
function Items.Stat(Name) return tonumber(Game.Stat(Name)) or 0 end

-- จดข้อความล่าสุดของแต่ละชิ้นไว้ก่อน (ทุกชิ้นถูกเช็คทุก 1 วิ) -> แจ้งเฉพาะชิ้นที่กำลังทำจริง ตอนข้อความเปลี่ยน
-- (ไม่นับตัวเลขนับของ 3/30) / แจ้งถี่สุดทุก 4 วิ
function Items.Say(Item, Text)
    Items.Said[Item.Key] = Text
end

-- web status (user 2026-12-07): what the item still lacks, rebuilt on every Item.Step -> Site.ItemNow
-- Row = { name, have, need } / Item.StepText = quest step "3/8" for quest chains
function Items.Need(Item, Name, Have, Need)
    if not (Item and Item.Rows) then return end
    for _, Row in ipairs(Item.Rows) do
        if Row.name == Name then Row.have, Row.need = Have, Need return end
    end
    table.insert(Item.Rows, { name = tostring(Name), have = math.floor(tonumber(Have) or 0), need = math.floor(tonumber(Need) or 0) })
end

function Items.Announce(Item)
    local Text = Item and Items.Said[Item.Key]
    if not Text then return end
    local Key = Item.Key .. "|" .. Text:gsub("%d+/%d+", "")
    if Items.Announced == Key or os.clock() - (Items.AnnouncedAt or -1e9) < 4 then return end
    Items.Announced, Items.AnnouncedAt = Key, os.clock()
    Library:Notify(Item.Name, Text, 5)
end

-- คุย NPC (ยืนข้าง -> CheckQuest -> รอปุ่ม -> กด Accept) คืนแผนยืนรอ / NPC ไม่อยู่ทะเลนี้ = nil
-- Accept ไม่มี remote ให้ยิง (spy ตอนกด = 0 remote) - Script ฝั่ง server ในปุ่มรับคลิกจากเอนจินเอง
-- -> กดด้วย VirtualInputManager ตรงกลางปุ่ม (ผู้ใช้ 2026-12-03: เลิกใช้ SelectedObject + Return)
--    มือถือ (Touch ไม่มีเมาส์) = SendTouchEvent ก่อน / PC = เมาส์ก่อน, ไม่ติดสลับอีกแบบ, เช็คว่าปุ่มยิงจริงแล้ว retry
-- Button = another button of the dialog (Fruit.Sort presses Collect / Drop - never Accept there, it eats the fruit)
Items.TouchId = 7301
function Items.ButtonPoint(Button, Inset)
    local Center = Button.AbsolutePosition + Button.AbsoluteSize / 2
    return Inset and Center + game:GetService("GuiService"):GetGuiInset() or Center
end

function Items.PressAt(Point, Touch)
    local VIM = game:GetService("VirtualInputManager")
    if Touch then
        Items.TouchId = Items.TouchId + 1
        local Id = Items.TouchId
        VIM:SendTouchEvent(Id, 0, Point.X, Point.Y)
        task.wait(0.05)
        VIM:SendTouchEvent(Id, 2, Point.X, Point.Y)
    else
        VIM:SendMouseMoveEvent(Point.X, Point.Y, game)
        task.wait(0.03)
        VIM:SendMouseButtonEvent(Point.X, Point.Y, 0, true, game, 0)
        task.wait(0.05)
        VIM:SendMouseButtonEvent(Point.X, Point.Y, 0, false, game, 0)
    end
end

-- UI ลอยของสคริปต์อื่นใน CoreGui (Dex / ปุ่ม executor บนมือถือ) ที่ทับปุ่ม = กินคลิก -> ปิดชั่วคราวตอนกด
-- (UI ของ Roblox เอง: ชื่อ Roblox*/ *App / *Overlay / *Prompt* ไม่แตะ) คืนรายการที่ปิดไว้ให้ Items.Restore
function Items.Uncover(Button)
    local Hidden, Seen = { }, { }
    local Center = Button.AbsolutePosition + Button.AbsoluteSize / 2
    local Roots = { game:GetService("CoreGui") }
    -- gethui() of some executors (Opiumware) is a Folder inside CoreGui: no GetGuiObjectsAtPosition, CoreGui covers it
    pcall(function()
        local Hui = gethui and gethui()
        if Hui and Hui ~= Roots[1] and Hui:IsA("BasePlayerGui") then table.insert(Roots, Hui) end
    end)
    for _, Root in ipairs(Roots) do
        local Ok, List = pcall(function() return Root:GetGuiObjectsAtPosition(Center.X, Center.Y) end)
        for _, Object in ipairs(Ok and List or { }) do
            local Screen = Object:FindFirstAncestorWhichIsA("LayerCollector")
            local Name = Screen and Screen.Name or ""
            local Blocks = Object.Visible and (Object.Active or Object:IsA("GuiButton"))
            if Screen and Blocks and not Seen[Screen] and Screen.Enabled and not Button:IsDescendantOf(Screen)
                and not (Name:find("^Roblox") or Name:find("App$") or Name:find("Overlay") or Name:find("Prompt")) then
                Seen[Screen] = true
                if pcall(function() Screen.Enabled = false end) then table.insert(Hidden, Screen) end
            end
        end
    end
    return Hidden
end

function Items.Restore(Hidden)
    for _, Screen in ipairs(Hidden) do pcall(function() Screen.Enabled = true end) end
end

function Items.ClickAccept(Gui, Button)
    local Accept = Button or (Gui and Gui:FindFirstChild("Dialogue") and Gui.Dialogue:FindFirstChild("Accept"))
    local Started = os.clock()
    while Accept and Accept.Parent and not (Accept.Visible and Accept.AbsoluteSize.Y > 5) and os.clock() - Started < 15 do task.wait(0.2) end
    if not (Accept and Accept.Parent and Accept.Visible) then return false end
    -- ปุ่มกับกรอบบทพูดมี tween ขยาย/เลื่อน (0.1-0.4 วิ) = รอตำแหน่งนิ่ง 0.25 วิ ก่อนคลิก
    local Last, StillSince, Waited = nil, os.clock(), os.clock()
    while os.clock() - Waited < 2 do
        local Now = Accept.AbsolutePosition + Accept.AbsoluteSize
        if Now ~= Last then Last, StillSince = Now, os.clock() end
        if os.clock() - StillSince >= 0.25 then break end
        task.wait(0.05)
    end
    local Fired = false
    local Connections = {
        Accept.Activated:Connect(function() Fired = true end),
        Accept.MouseButton1Click:Connect(function() Fired = true end),
    }
    local Menu = Library.MileniumWindow
    local Shown = LibraryMilenium and LibraryMilenium["items"] and LibraryMilenium["items"].Enabled
    if Shown and Menu then pcall(Menu.toggle_menu, false) task.wait(0.3) end
    local Hidden = Items.Uncover(Accept)
    if #Hidden > 0 then task.wait(0.1) end
    local UIS = game:GetService("UserInputService")
    local TouchFirst = UIS.TouchEnabled and not UIS.MouseEnabled
    -- วัดสด 2026-12-03: จุดคลิก VIM = AbsolutePosition + GuiInset เสมอ (IgnoreGuiInset true/false ก็ตาม)
    local Tries = { { TouchFirst, true }, { not TouchFirst, true }, { TouchFirst, false } }
    for _, Try in ipairs(Tries) do
        if Fired or not (Accept.Parent and Accept.Visible) then break end
        pcall(Items.PressAt, Items.ButtonPoint(Accept, Try[2]), Try[1])
        local Waited = os.clock()
        while not Fired and os.clock() - Waited < 0.5 do task.wait(0.05) end
    end
    for _, Connection in ipairs(Connections) do Connection:Disconnect() end
    Items.Restore(Hidden)
    if Shown and Menu then task.delay(0.5, function() pcall(Menu.toggle_menu, true) end) end
    return Fired
end
Sea.ClickAccept = Items.ClickAccept

function Items.Talk(Name, Accept, Every)
    local AllNPC = workspace:FindFirstChild("AllNPC")
    return Items.TalkPart(AllNPC and AllNPC:FindFirstChild(Name), Accept, Every)
end

-- คุย NPC ตัวที่ระบุ (ชื่อซ้ำกันได้ เช่น SwordShop 4 ร้าน) - GUI ที่ server เปิดชื่อเดียวกับ NPC
function Items.TalkPart(Part, Accept, Every)
    if not (Part and Part:IsA("BasePart")) then return nil end
    local Name = Part.Name
    local _, Root = Game.Character()
    if Root and not Items.Talking and (Root.Position - Part.Position).Magnitude < 12
        and os.clock() - (Items.TalkAt[Part] or -1e9) > (Every or 8) then
        Items.Talking, Items.TalkAt[Part] = true, os.clock()
        task.spawn(function()
            pcall(function()
                local Old = LocalPlayer.PlayerGui:FindFirstChild(Name)
                if Old and Old:FindFirstChild("DelGui") then Old.DelGui:FireServer() task.wait(0.5) end
                local Remote = Game.Remote("Functions", "CheckQuest")
                Remote:InvokeServer(Part)
                local Gui = LocalPlayer.PlayerGui:WaitForChild(Name, 5)
                if Gui then
                    if Accept then
                        Items.ClickAccept(Gui)
                        task.wait(3)
                    end
                    if Gui.Parent and Gui:FindFirstChild("DelGui") then Gui.DelGui:FireServer() end
                end
                getrenv()._G.NPCTalk = false
            end)
            Items.TalkAt[Part] = os.clock()
            Items.Talking = false
        end)
    end
    return { Stand = Part.Position }
end

-- ฟาร์มของจนครบ Need ชิ้น (Log = ตัดต้นไม้) / ทะเลนี้ไม่มีแหล่ง = nil
function Items.Gather(Item, Material, Need)
    local Have = Boss.MaterialCount(Material)
    Items.Need(Item, Material, Have, Need)
    if Have >= Need then return nil end
    if Material == "Log" then
        Items.Say(Item, ("Chopping trees: Log %d/%d"):format(Have, Need))
        return Sea.ChopPlan()
    end
    -- every source (quest mobs of the best island, bosses up now, chests, crafting); no sea travel here: the item's
    -- own Check keeps it in its sea (travelling for one material would bounce between seas)
    return Items.Obtain(Item, Material, ("%s %d/%d"):format(Material, Have, Need), false)
end

-- farming the summon item / walking to the altar is not the quest kill: the quest's weapon (Electro V2 = Melee,
-- ATK V2 = Sword) only for the boss itself (user 2026-12-06: Elite Skeleton for Dragon's Orb doesn't need Electro)
function Items.ForSummon(Plan)
    if type(Plan) == "table" then Plan.ForSummon = true end
    return Plan
end
-- Finish = hit with the usual (stronger) weapon and swap to Weapon only for the last FinishAt of the boss's HP
-- (user 2026-12-06: Electro V2 needn't use Electro the whole fight, swap when it is nearly dead)
function Items.BossWeapon(Plan, Weapon, Finish)
    if type(Plan) == "table" and not Plan.ForSummon then
        if Finish then Plan.FinishWeapon = Weapon else Plan.Weapon = Weapon end
    end
    return Plan
end

-- ฆ่าบอส/มอนตามชื่อ (รอที่จุดเกิด) / บอสเรียก (Boss.Summons) = เรียกเองถ้ามีไอเทม ไม่มี = ฟาร์มไอเทมเรียก
function Items.Kill(Item, Name, Label)
    if Game.FindMob({ [Name] = true }) then
        Items.Say(Item, "Fighting " .. (Label or Boss.Display(Name)))
        return { Mobs = { [Name] = true } }
    end
    -- bosses outside Monster.* (Skull King sits in workspace.SeaMonster, measured 2026-11-29) = FindMob misses them
    for _, Folder in ipairs(Boss.Folders()) do
        for _, Model in ipairs(Folder:GetChildren()) do
            if Boss.KeyOf(Model) == Name and Game.MobRoot(Model) then
                Items.Say(Item, "Fighting " .. (Label or Boss.Display(Name)))
                return { Target = Model }
            end
        end
    end
    local Info = Boss.Summons[Name]
    if Info then
        if Boss.MaterialCount(Info.Material) < 1 then return Items.ForSummon(Items.Gather(Item, Info.Material, 1)) end
        local Npc = Game.NpcPosition(Info.Npc)
        local Data = Game.QuestData(Info.Quest)
        if Npc and Data and os.clock() - (Boss.SummonAt[Name] or -1e9) > 60 then
            Boss.SummonAt[Name] = os.clock()
            Items.Say(Item, "Summoning " .. Boss.Display(Name))
            task.spawn(Boss.SummonNear, Npc, function(Remote)
                Remote:InvokeServer("QuestSpawnBoss", {
                    LevelNeed = tonumber(Data.Level) or 0, QuestName = Info.Quest, BossName = Name,
                    AI_Name = Info.Ai, MaterialNeed = Info.Material,
                })
            end)
        end
        return Npc and { Stand = Npc } or nil
    end
    -- Skull King = 200 Candy at SummonSkullKing (Second Sea): summon it instead of hopping servers forever
    -- (user 2026-11-29: Dreadbroom materials drop from it, Item Hop kept hopping "Item boss not here")
    if Name == "Skull King" then
        local Npc = Game.NpcPosition("SummonSkullKing")
        Boss.SkullNpc = Npc or Boss.SkullNpc
        -- just summoned = it is coming: stay put, never a Wait plan (Item Hop hopped before it spawned, user 2026-11-29)
        if Boss.Summoned(Name) then
            Items.Say(Item, "Waiting for the summoned Skull King")
            return Boss.SkullNpc and { Stand = Boss.SkullNpc } or { Hold = true }
        end
        if Npc and Boss.MaterialCount("Candy") >= Boss.SkullCandy then
            if os.clock() - (Boss.SummonAt[Name] or -1e9) > 60 then
                Boss.SummonAt[Name] = os.clock()
                Items.Say(Item, "Summoning Skull King (200 Candy)")
                task.spawn(Boss.SummonNear, Npc, function(Remote) Remote:InvokeServer("SpawnSkullKing") end)
                return { Stand = Npc }
            end
            -- summoned SummonGrace+ ago and still nothing = give up on this server (Item Hop moves on, user: 15s is enough)
            Items.Say(Item, "Summoned Skull King did not show up - moving on")
            return { Mobs = { [Name] = true }, Wait = true }
        end
    end
    -- any summonable boss (Boss.SummonFor: Dragon's Orb, Twilight's Orb, Candy < 200, Heart of Sea...) = farm + summon
    -- instead of waiting for a natural spawn (user 2026-12-06: Electro V2 sat on "Waiting for Dragon")
    if Boss.SummonFor and not Items.Summoning
        and os.clock() >= (Boss.SummonSkip[Name] or 0) then
        Items.Summoning = true
        local Ok, Plan = pcall(Boss.SummonFor, Name)
        Items.Summoning = nil
        if not Ok then warn("[ValkyrieHub] Item summon: " .. tostring(Plan)) end
        if Ok and Plan then
            Items.Say(Item, (Label or Boss.Display(Name)) .. ": " .. tostring(Items.Said[Boss.SummonItem.Key] or "summoning"))
            return Items.ForSummon(Plan)
        end
    end
    if Items.RareClockOf(Name) then Items.WantRare[Name] = os.clock() end
    local In = Items.BossIn(Name)
    Items.Say(Item, ("Waiting for %s%s"):format(Label or Boss.Display(Name), In and (" - spawns in " .. Items.TimeText(In)) or ""))
    return { Mobs = { [Name] = true }, Wait = true }
end

function Items.NeedBeli(Item, Amount)
    Items.Need(Item, "Beli", Items.Stat("beli"), Amount)
    if Items.Stat("beli") >= Amount then return true end
    Items.Say(Item, ("Need $%s (have $%s)"):format(Game.Format(Amount), Game.Format(Items.Stat("beli"))))
    return false
end
function Items.NeedGem(Item, Amount)
    Items.Need(Item, "Gems", Items.Stat("Gem"), Amount)
    if Items.Stat("Gem") >= Amount then return true end
    Items.Say(Item, ("Need %d Gems (have %d)"):format(Amount, Items.Stat("Gem")))
    return false
end

-- Item = { Key, Name, Group, Owned(), Check() -> nil | เหตุผลที่ทำไม่ได้ตอนนี้, Step(Item) -> แผน Farm หรือ nil }
function Items.Add(Item)
    table.insert(Items.List, Item)
    Items.ByKey[Item.Key] = Item
end

-- ของที่เลือก = Config().ItemPicks (เรียงลำดับ บนสุดทำก่อน) / สวิตช์รวม = Config().ItemAuto (หน้าต่าง Items)
function Items.Picks()
    local List = Config().ItemPicks
    if type(List) ~= "table" then
        List = { }
        Config().ItemPicks = List
    end
    return List
end
function Items.On(Item) return table.find(Items.Picks(), Item.Key) ~= nil end
function Items.AnyOn()
    return Config().ItemAuto == true and #Items.Picks() > 0
end

-- รอบแรก: ของที่ทำได้เลยในทะเลนี้ (บอสยังไม่เกิด = ข้ามไปชิ้นถัดไปก่อน) / รอบสอง: ของหาจากดรอปที่ต้องย้ายทะเล
function Items.Step()
    if not Config().ItemAuto then return nil end
    Items.StepAt = os.clock()
    Items.BuildFinder()
    local Waiting, WaitItem, First
    for Pass = 1, 2 do
        for _, Key in ipairs(table.clone(Items.Picks())) do
            local Item = Items.ByKey[Key]
            if not Item then
                -- ของจาก Finder (Sword:/Accessory:) ยังโหลดรายการไม่เสร็จ = อย่าลบที่เลือกไว้ทิ้ง
                if Items.FinderBuilt then Items.Set({ Key = Key }, false) end
            elseif Item.Owned() then
                Library:Notify("Valkyrie Hub", Item.Name .. ": done", 6)
                Items.Set(Item, false)
            elseif Pass == 1 or Item.Finder or Item.Check then
                First = First or Item
                local Blocked = Item.Check and Item.Check()
                if Blocked then
                    if Pass == 1 then Items.Say(Item, Blocked) end
                    -- อยู่ผิดทะเล = รอบสองย้ายไปทะเลของมัน (ไม่มีอย่างอื่นทำในทะเลนี้แล้ว)
                    local Target = Pass == 2 and Blocked:match("^Go to (.+) first$")
                    local Index = Target and table.find(Sea.Names, Target)
                    if Index then
                        Items.Travel(Item, Index)
                        Items.Announce(Item)
                        return nil
                    end
                elseif Pass == 1 or Item.Finder then
                    Item.Rows = { }
                    local Plan = Item.Step(Item, Pass == 2)
                    -- swap style only when this item acts now (a waiting item must not flip styles with the next pick)
                    if Plan and not Plan.Wait and Item.Style then Plan = Items.EquipStyle(Item, Item.Style) or Plan end
                    if Plan and not Plan.Wait then
                        Items.Announce(Item)
                        Items.Current = Item
                        Items.WaitSince = nil
                        return Plan
                    end
                    if Plan and not Waiting then Waiting, WaitItem = Plan, Item end
                end
            end
        end
        if Waiting then
            Items.Announce(WaitItem)
            Items.Current = WaitItem
            Items.WaitSince = Items.WaitSince or os.clock()
            return Waiting
        end
    end
    Items.Announce(First)
    Items.Current = First
    -- ไม่มีแผนเลยแต่มีแหล่งในทะเลนี้ที่ยังไม่เกิด (Hydra / Sea King ยังไม่โผล่) = นับว่ารอ
    if Items.WaitAt and os.clock() - Items.WaitAt < 2 then
        Items.WaitSince = Items.WaitSince or os.clock()
    else
        Items.WaitSince = nil
    end
    return nil
end

function Items.Set(Item, Value)
    local List = Items.Picks()
    local At = table.find(List, Item.Key)
    if Value and not At then table.insert(List, Item.Key) end
    if not Value and At then table.remove(List, At) end
    SaveConfiguration()
end

function Items.InSea(Index)
    if Sea.Current() ~= Index then return "Go to " .. Sea.Names[Index] .. " first" end
    return nil
end

-- เรือผี (หีบสมบัติเรือผี) / Sea King (Sea Beast) ที่โหลดอยู่ตอนนี้
function Items.SeaTarget(Keys)
    for _, Each in ipairs(Boss.Alive(Boss.ByKey.SeaEvent, true)) do
        if Keys[Each.Key] then return { Target = Each.Model, Sea = true } end
    end
    return nil
end

---- Sword ----
Items.Add({
    Key = "Muramasa", Name = "Muramasa", Group = "Sword",
    Desc = "Hunt King Samurai (rare boss, Second Sea) until it drops Muramasa (15%)",
    Owned = function() return Items.Has("Muramasa") end,
    Check = function() return Items.InSea(2) end,
    Step = function(Item) return Items.Kill(Item, "King Samurai [Lv. 3500]") end,
})
Items.Add({
    Key = "MuramasaV2", Name = "Muramasa V2", Group = "Sword",
    Desc = "Kill Sea Beasts 10 times per awake, then Surgit awakens Z and X (50 Gems each)",
    Owned = function() return Items.Awake("MuramasaZ") and Items.Awake("MuramasaX") end,
    Check = function()
        if not Items.Has("Muramasa") then return "Need Muramasa first (Auto Muramasa)" end
        return Items.InSea(2)
    end,
    Step = function(Item)
        -- kills only count with Muramasa as the primary sword: it used to stop at "Equip Muramasa first"
        Items.EquipSword("Muramasa")
        local Count = Items.Stat("MuramasaAwake")
        if Count < 10 then
            return Items.HuntSea(Item, { SeaKing = true, HydraSeaKing = true }, ("Kill Sea Kings / Hydras with Muramasa %d/10"):format(Count), "Sword")
        end
        if not Items.NeedGem(Item, 50) then return nil end
        Items.Say(Item, "Awakening at Surgit")
        return Items.Talk("Surgit", true)
    end,
})

---- Haki ----
-- ซื้อฮาคิ V1 ที่ First Sea (NPC ฝั่ง server: BusoShop $500K / KenShop $1.5M) / มีแล้ว = BusoShopValue / KenShopValue ไม่ใช่ "None"
for _, Each in ipairs({ { "BuyArmament", "Armament", "BusoShop", "BusoShopValue", 500000 }, { "BuyObservation", "Observation", "KenShop", "KenShopValue", 1500000 },
    { "BuySoru", "Soru", "SoruShop", "Soru", 50000 } }) do
    local Key, Name, Shop, Stat, Price = Each[1], Each[2], Each[3], Each[4], Each[5]
    Items.Add({
        Key = Key, Name = Name, Group = "Haki", Source = "Shop",
        Desc = ("Buy %s at %s for $%s (First Sea)"):format(Name, Shop, Game.Format(Price)),
        Owned = function()
            local Value = Game.Stat(Stat)
            return Value ~= nil and Value ~= "None" and Value ~= ""
        end,
        Check = function() return Items.InSea(1) end,
        Step = function(Item)
            if not Items.NeedBeli(Item, Price) then return nil end
            Items.Say(Item, "Buying " .. Name)
            return Items.Talk(Shop, true, 20)
        end,
    })
end

---- Other ----
-- Gear 4 (Snake Form): กิน Gum + Lv. 1000 -> BeautyGirl (CurrentQuest = BeautyGirl_FindBird) -> RedBirdTalk
-- (RedBird_WhiteMan) -> WhiteMan $1M / มีแล้ว = PlayerStats.GumGear4Th ไม่ใช่ "None" (First Sea, อ่านจาก LocalText 2026-11-15)
Items.Add({
    Key = "Gear4", Name = "Gear 4 (Snake Form)", Group = "Other", Source = "Quest",
    Desc = "Beauty Girl -> Red Bird -> White Man ($1M). Needs Gum fruit eaten and Lv. 1000, First Sea",
    Owned = function()
        local Value = Game.Stat("GumGear4Th")
        return Value ~= nil and Value ~= "None" and Value ~= ""
    end,
    Check = function()
        if Game.Stat("DFName") ~= "GumGum" then return "Eat the Gum fruit first" end
        if Items.Stat("lvl") < 1000 then return "Need Lv. 1000" end
        return Items.InSea(1)
    end,
    Step = function(Item)
        local Quest = LocalPlayer.CurrentQuest.Value
        if Quest == "RedBird_WhiteMan" then
            if not Items.NeedBeli(Item, 1000000) then return nil end
            Items.Say(Item, "Learning Snake Form at White Man")
            return Items.Talk("WhiteMan", true, 15)
        elseif Quest == "BeautyGirl_FindBird" then
            Items.Say(Item, "Talking to Red Bird")
            return Items.Talk("RedBirdTalk", true, 15)
        end
        Items.Say(Item, "Talking to Beauty Girl")
        return Items.Talk("BeautyGirl", true, 15)
    end,
})

Items.Add({
    Key = "ArmamentV2", Name = "Armament V2", Group = "Haki",
    Desc = "Lee -> Pung -> beat Dark Beard -> diamonds back to Lee ($35M). Lv. 3600, Second Sea",
    Owned = function() return Items.Awake("Armament") end,
    Check = function()
        if Items.Stat("lvl") < 3600 then return "Need Lv. 3600" end
        if Game.Stat("BusoShopValue") ~= "BusoHaki" then return "Buy Armament (Buso) first" end
        return Items.InSea(2)
    end,
    Step = function(Item)
        if not Items.Awake("Find Pung") then
            Items.Say(Item, "Talking to Lee")
            return Items.Talk("Lee", true)
        elseif not Items.Awake("Pung Proof") then
            Items.Say(Item, "Talking to Pung")
            return Items.Talk("Pung", true)
        elseif not Items.Awake("Pung Happy") then
            return Items.Kill(Item, "Dark Beard [Lv. 3475]")
        elseif not Items.Awake("Pung Diamond") then
            Items.Say(Item, "Getting the diamonds from Pung")
            return Items.Talk("Pung", true)
        end
        if not Items.NeedBeli(Item, 35000000) then return nil end
        Items.Say(Item, "Bringing the diamonds to Lee")
        return Items.Talk("Lee", true)
    end,
})
Items.Add({
    Key = "ObservationV2", Name = "Observation V2", Group = "Haki",
    Desc = "Stranger Uncle -> beat LeePung -> pay $45M. Needs Armament V2, Lv. 3600",
    Owned = function() return Items.Awake("Observation") end,
    Check = function()
        if Items.Stat("lvl") < 3600 then return "Need Lv. 3600" end
        if not Items.Awake("Armament") then return "Need Armament V2 first" end
        if Game.Stat("KenShopValue") ~= "KenHaki" then return "Buy Observation (Ken) first" end
        return Items.InSea(2)
    end,
    Step = function(Item)
        if not Items.Awake("Stranger Uncle Proof") then
            Items.Say(Item, "Talking to Stranger Uncle")
            return Items.Talk("Stranger Uncle", true)
        elseif not Items.Awake("Stranger Uncle Happy") then
            return Items.Kill(Item, "LeePung [Lv. 5000]")
        end
        if not Items.NeedBeli(Item, 45000000) then return nil end
        Items.Say(Item, "Paying Stranger Uncle")
        return Items.Talk("Stranger Uncle", true)
    end,
})

---- Race ----
Items.Add({
    Key = "HumanV2", Name = "Human V2", Group = "Race",
    Desc = "1000 Log + $2M -> Phoenix's Tear (Ms. Mother) -> Ghost Ship treasure chests. Human, Lv. 3000",
    Owned = function() return Items.Awake("HumanV2") or (Items.Progress("HumanV2") or 0) >= 8 end,
    Check = function()
        if Items.Race() ~= "Human" then return "Your race is not Human" end
        if Items.Stat("lvl") < 3000 then return "Need Lv. 3000" end
        return Items.InSea(2)
    end,
    Step = function(Item)
        local Stage = Items.Progress("HumanV2")
        if not Stage then
            local Plan = Items.Gather(Item, "Log", 1000)
            if Plan then return Plan end
            if not Items.NeedBeli(Item, 2000000) then return nil end
            Items.Say(Item, "Starting at Human Progression 1")
            return Items.Talk("Human Progression 1", true)
        elseif Stage == 1 then
            if Boss.MaterialCount("Phoenix's Tear") < 1 then return Items.Kill(Item, "Ms. Mother [Lv. 7500]") end
            Items.Say(Item, "Giving Phoenix's Tear")
            return Items.Talk("Human Progression 2", true)
        elseif Stage < 7 then
            Items.WantChest, Items.WantGhost = os.clock(), os.clock()
            Items.Say(Item, ("Opening Ghost Ship treasure %d/7"):format(Stage))
            return Items.SeaTarget({ ["Ghost Ship"] = true })
        end
        Items.Say(Item, "Claiming Human V2")
        return Items.Talk("Human Progression 2", true)
    end,
})

---- Melee ----
-- ซื้อหมัด V1 ที่ร้าน (NPC ฝั่ง server: คุย -> Accept = ซื้อ + ใส่เลย) / มีแล้ว = _G.CheckBoughtClient(plr, ชื่อ)
for _, Each in ipairs({ { "DarkLeg", "Dark Leg" }, { "Cyborg", "Cyborg" }, { "DragonClaw", "Dragon Claw" }, { "Electro", "Electro" }, { "WaterStyle", "Water Style" } }) do
    local Style, Name, Shop = Each[1], Each[2], Each[1] .. "Shop"
    Items.Add({
        Key = "Buy" .. Style, Name = Name, Group = "Melee",
        Desc = "Buy " .. Name .. " at its shop (Second Sea)",
        Owned = function() return Items.G("CheckBoughtClient", Style) and true or false end,
        Check = function()
            local AllNPC = workspace:FindFirstChild("AllNPC")
            if AllNPC and AllNPC:FindFirstChild(Shop) then return nil end
            return Items.InSea(2)
        end,
        Step = function(Item)
            Items.Say(Item, "Buying " .. Name)
            return Items.Talk(Shop, true, 20)
        end,
    })
end
Items.Add({
    Key = "DragonClawV2", Name = "Dragon Claw V2", Group = "Melee", Style = "DragonClaw",
    Desc = "30 Dragon Scale -> beat Pondere 25 times -> $25M. Needs Human V2 and Dragon Claw equipped",
    Owned = function() return Items.Awake("DragonClaw") or (Items.Progress("DragonClawV2") or 0) >= 28 end,
    Check = function()
        if not Items.Awake("HumanV2") then return "Need Human V2 first" end
        local Equip = Items.Equipped("Melee", "DragonClaw")
        if Equip then return Equip end
        return Items.InSea(2)
    end,
    Step = function(Item)
        local Stage = Items.Progress("DragonClawV2")
        if not Stage then
            if Boss.MaterialCount("Dragon Scale") < 30 then
                return Items.Kill(Item, "Dragon [Lv. 5000]", ("Dragon (Dragon Scale %d/30)"):format(Boss.MaterialCount("Dragon Scale")))
            end
            Items.Say(Item, "Starting at Dragon Claw Progression 1")
            return Items.Talk("Dragon Claw Progression 1", true)
        elseif Stage < 26 then
            return Items.Kill(Item, "Pondere [Lv. 3525]", ("Pondere %d/25"):format(Stage - 1))
        elseif Stage == 26 then
            return Items.Talk("Dragon Claw Progression 1", true)
        end
        if not Items.NeedBeli(Item, 25000000) then return nil end
        Items.Say(Item, "Evolving at Dragon Claw Progression 2")
        return Items.Talk("Dragon Claw Progression 2", true)
    end,
})

-- คุยจนกว่าสถานะจะเปลี่ยน (ใช้ซ้ำทุกสาย): ต้องมีของครบก่อนค่อยคุย
function Items.Deliver(Item, Npc, Needs, Beli, Label)
    for _, Need in ipairs(Needs or { }) do Items.Need(Item, Need[1], Boss.MaterialCount(Need[1]), Need[2]) end
    if Beli then Items.Need(Item, "Beli", Items.Stat("beli"), Beli) end
    for _, Need in ipairs(Needs or { }) do
        local Plan = Items.Gather(Item, Need[1], Need[2])
        if Plan then return Plan end
        if Boss.MaterialCount(Need[1]) < Need[2] then return nil end
    end
    if Beli and not Items.NeedBeli(Item, Beli) then return nil end
    Items.Say(Item, Label or ("Talking to " .. Npc))
    return Items.Talk(Npc, true)
end

Items.Display = { ["Phoenix Blade"] = "AethyaI Blade", DarkLeg = "Dark Leg", DragonClaw = "Dragon Claw", WaterStyle = "Water Style" }
function Items.Equipped(Kind, Name)
    local Stat = Kind == "Sword" and "SwordName" or "FightingStyle"
    if Game.Stat(Stat) == Name then return nil end
    -- an owned style is equipped for free at its shop (ElectroShop Accept = $0, measured 2026-12-07): Items.Step
    -- talks to it first (Items.EquipStyle). No shop in this sea (Cyborg in Third Sea) = every shop is in Second Sea
    if Kind == "Melee" and Items.G("CheckBoughtClient", Name) then
        local AllNPC = workspace:FindFirstChild("AllNPC")
        if AllNPC and AllNPC:FindFirstChild(Name .. "Shop") then return nil end
        local Away = Items.InSea(2)
        if Away then return Away end
    end
    return "Equip " .. (Items.Display[Name] or Name) .. " first"
end

-- Item.Style set + another style on = walk to that style's shop and Accept (re-equip, free) before the item's Step
function Items.EquipStyle(Item, Style)
    if Game.Stat("FightingStyle") == Style or not Items.G("CheckBoughtClient", Style) then return nil end
    local AllNPC = workspace:FindFirstChild("AllNPC")
    if not (AllNPC and AllNPC:FindFirstChild(Style .. "Shop")) then return nil end
    Items.Say(Item, "Equipping " .. (Items.Display[Style] or Style) .. " at its shop")
    return Items.Talk(Style .. "Shop", true, 6)
end

-- primary sword -> Name (EtcFunction EquipWeapon, same call as the Blacksmith upgrade); at most every 3s, no wait
function Items.EquipSword(Name)
    if Game.Stat("SwordName") == Name or os.clock() - (Items.EquipAt or -1e9) < 3 then return end
    Items.EquipAt = os.clock()
    local Remote = Game.Remote("Functions", "EtcFunction")
    if not Remote then return end
    task.spawn(pcall, Remote.InvokeServer, Remote, "EquipWeapon", { Type = "Primary", WeaponName = Name })
end

-- เรือ / บอสทะเลที่ต้องฆ่าด้วยอาวุธที่ถือ (Sea King / Hydra / Ghost Ship) + บินหา Sea King ตอน UNLEASHED
function Items.HuntSea(Item, Keys, Label, Weapon)
    for Key in pairs(Keys) do Items.WantSea[Key] = os.clock() end
    -- their chest too, before any hop (user 2026-11-23 "เก็บกล่องด้วยนะ"): Boss.ChestWanted was only on with
    -- Auto Sea Event, so Muramasa V2 alone killed the Sea King and left its chest behind
    Items.WantChest = os.clock()
    Items.Say(Item, Label)
    local Plan = Items.SeaTarget(Keys)
    if not Plan and (Keys.SeaKing or Keys.HydraSeaKing) then
        local Search = Boss.SeaSearchPoint()
        Plan = Search and { Stand = Search } or nil
    end
    if Plan then Plan.Weapon = Weapon end
    -- nothing alive / no lair yet = we are waiting for it: without WaitAt Items.Step reports "not waiting", so Item Hop
    -- never ran and Muramasa V2 stood still until the next Sea King (measured 2026-11-23: 2/10, 57 min idle)
    if not Plan then Items.WaitAt = os.clock() end
    return Plan
end

---- Sword (ต่อ) ----
Items.Add({
    Key = "Kioru", Name = "Kioru", Group = "Sword",
    Desc = "Kioru's 6 missions (Kappa, Anubis, Flame User, Sunken Vessel, Biscuit Man, Dough Master) then buy it for $25M. Lv. 3300",
    Owned = function() return Items.Has("Kioru") end,
    Check = function()
        if Items.Stat("lvl") < 3300 then return "Need Lv. 3300" end
        return Items.InSea(2)
    end,
    Step = function(Item)
        local Current = LocalPlayer.CurrentQuest.Value
        if Current:find("^Kioru Quest") then
            local Data = Game.QuestData(Current)
            if Data and Data.Mob then return Items.Kill(Item, Data.Mob, ("%s (%s)"):format(Boss.Display(Data.Mob), Current)) end
        end
        if Items.Awake("Kioru Quest 6") and not Items.NeedBeli(Item, 25000000) then return nil end
        Items.Say(Item, Items.Awake("Kioru Quest 6") and "Buying Kioru" or "Taking the next Kioru mission")
        return Items.Talk("QuestKioru", true)
    end,
})

-- บอสทะเล Third Sea (วัดสด 2026-11-15): ตัวนับ ReplicatedStorage attr ThirdSeaMonsterSpawnText ของแต่ละเซิร์ฟ (~1 ชม. 45 นาที)
-- ถึง 0 -> ข้อความเป็น "SET SAIL" + โมเดลโผล่ใน workspace.SeaMonster (เห็นได้ทั้งแมพ) ตายแล้วนับใหม่ / ไม่มีหีบดรอป
-- ฆ่าครั้งแรก = ได้ title (PlayerStats.TitleStore / _G.CheckTitleClient) - เช่น SeaDragon -> Tyrant Slayer
function Items.Title(Name) return Items.G("CheckTitleClient", Name) and true or false end
function Items.SeaBossTarget(Keys)
    -- บอส Sea 3 ตามตัวนับอยู่หมวด SeaEvent / Depth King-Serpent อยู่หมวด SeaBoss -> หาทั้งสองหมวด
    for _, Kind in ipairs({ Boss.ByKey.SeaEvent, Boss.ByKey.SeaBoss }) do
        for _, Each in ipairs(Boss.Alive(Kind, true)) do
            if Keys[Each.Key] then return { Target = Each.Model, Sea = true } end
        end
    end
    return nil
end
function Items.HuntSeaBoss(Item, Keys, Label)
    Items.WantSeaBoss = os.clock()
    local Plan = Items.SeaBossTarget(Keys)
    if Plan then
        Items.Say(Item, "Fighting " .. Boss.Display(Plan.Target.Name) .. " - " .. Label)
        return Plan
    end
    local Next = Boss.NextEvent()
    Items.Say(Item, ("%s - next: %s in %s"):format(Label, Next and Next.Key and Boss.Display(Next.Key) or "sea boss",
        tostring(ReplicatedStorage:GetAttribute("ThirdSeaMonsterSpawnText") or "?")))
    return { Wait = true }
end
-- อยู่ต่อเมื่อ: บอสที่ต้องการออกอยู่ / ตัวนับใกล้ถึง (ภายใน Spawn Within) / เพิ่ง SET SAIL (รอโมเดลโผล่ 20 วิ)
function Items.SeaBossStay(Keys)
    if Items.SeaBossTarget(Keys) then return true end
    return Boss.TimerStay(Keys, Items.Within())
end
Items.KioruTitles = {
    { Title = "Tyrant Slayer", Model = "SeaDragon", Name = "Abyssal Tyrant" },
    { Title = "Dragonbane", Model = "ThirdSeaDragon", Name = "Drakenfyr" },
    { Title = "Shellbreaker", Model = "ThirdSeaEldritch Crab", Name = "Deepsea Crusher" },
    { Title = "Krakenbane", Model = "FuryTentacle", Name = "Chaos Kraken" },
}
Items.KioruPrice = 55555555
-- ปุ่ม Buy ใน ChatDialogue ("Kioru V2 Quest" = NPC Mikaru): EtcFunction:InvokeServer("Buy Kioru V2", ButtonData)
-- เงื่อนไข (ChatDialogue): มี Kioru + title ครบ 4 อัน + ยังไม่มี Kioru V2
function Items.BuyKioruV2()
    local Part = workspace:FindFirstChild("AllNPC") and workspace.AllNPC:FindFirstChild("Kioru V2 Quest")
    if not (Part and Part:IsA("BasePart")) then return nil end
    local _, Root = Game.Character()
    if Root and (Root.Position - Part.Position).Magnitude < 12 and os.clock() - (Items.KioruBuyAt or -1e9) > 10 then
        Items.KioruBuyAt = os.clock()
        task.spawn(function()
            local Etc = Game.Remote("Functions", "EtcFunction")
            if Etc then
                pcall(Etc.InvokeServer, Etc, "Buy Kioru V2", {
                    Price = Items.KioruPrice,
                    TextSuccess = "<AnimateStyle=Rainbow>Successfully purchased a sword.",
                    TextNoMoney = "<AnimateStyle=Appear><Color=Red>Not enough Money $!",
                })
            end
        end)
    end
    return { Stand = Part.Position }
end
Items.Add({
    Key = "KioruV2", Name = "Kioru V2", Group = "Sword", Art = "Kioru V2",
    Desc = "Kill Abyssal Tyrant, Drakenfyr, Deepsea Crusher and Chaos Kraken once each (titles), then buy from Mikaru for $55,555,555",
    Owned = function() return Items.Has("Kioru V2") end,
    Check = function()
        if not Items.Has("Kioru") then return "Need Kioru first (Auto Kioru)" end
        return Items.InSea(3)
    end,
    Step = function(Item)
        local Missing, Keys = { }, { }
        for _, Each in ipairs(Items.KioruTitles) do
            if not Items.Title(Each.Title) then
                table.insert(Missing, Each.Name)
                Keys[Each.Model] = true
            end
        end
        if #Missing > 0 then
            Items.KioruKeys = Keys
            return Items.HuntSeaBoss(Item, Keys, "Titles left: " .. table.concat(Missing, ", "))
        end
        if not Items.NeedBeli(Item, Items.KioruPrice) then return nil end
        Items.Say(Item, "Buying Kioru V2 at Mikaru")
        return Items.BuyKioruV2()
    end,
})

---- Shop (ร้าน NPC วัดสด 2026-11-15) ----
-- First Sea: AllNPC "SwordShop" 4 ร้าน แต่ละร้านมี Setting.NameWeapon / Setting.Price
-- Second Sea: AllNPC "BubbleSeller" ขาย Bullitus (Accessory) $5,000,000 (ไม่มี Setting - ราคาอยู่ในข้อความ GUI)
-- ซื้อ = CheckQuest(NPC) -> GUI ชื่อเดียวกับ NPC -> กด Accept (Script ฝั่ง server) / มีอยู่แล้ว = กดแล้วไม่หักเงิน
Items.Shops = {
    { Name = "Katana", Kind = "Sword", Npc = "SwordShop", Sea = 1, Price = 5000 },
    { Name = "Pipe", Kind = "Sword", Npc = "SwordShop", Sea = 1, Price = 500000 },
    { Name = "Triple Katana", Kind = "Sword", Npc = "SwordShop", Sea = 1, Price = 2500000 },
    -- Key เดิม BuyMiniMace (เดิมเข้าใจว่าทุกร้านขาย Mini Mace - วัดแล้วแต่ละร้านขายคนละอย่าง) เก็บไว้ให้ค่าที่เลือกไว้ยังใช้ได้
    { Name = "Mini Mace", Kind = "Sword", Npc = "SwordShop", Sea = 1, Price = 3000000, Key = "BuyMiniMace" },
    { Name = "Bullitus", Kind = "Accessory", Npc = "BubbleSeller", Sea = 2, Price = 5000000 },
}
function Items.ShopNpc(Shop)
    local AllNPC = workspace:FindFirstChild("AllNPC")
    if not AllNPC then return nil end
    for _, Part in ipairs(AllNPC:GetChildren()) do
        if Part.Name == Shop.Npc and Part:IsA("BasePart") then
            local Setting = Part:FindFirstChild("Setting")
            local Weapon = Setting and Setting:FindFirstChild("NameWeapon")
            if not Weapon or Weapon.Value == Shop.Name then return Part end
        end
    end
    return nil
end
for _, Shop in ipairs(Items.Shops) do
    Items.Add({
        Key = Shop.Key or ("Shop:" .. Shop.Name), Name = Shop.Name, Group = Shop.Kind, Art = Shop.Name, Source = "Shop",
        Desc = ("Buy from %s (%s) for $%s"):format(Shop.Npc, Sea.Names[Shop.Sea], tostring(Shop.Price)),
        Owned = function() return Items.Owns(Shop.Kind, Shop.Name) end,
        Check = function() return Items.InSea(Shop.Sea) end,
        Step = function(Item)
            local Part = Items.ShopNpc(Shop)
            local Setting = Part and Part:FindFirstChild("Setting")
            local Price = Setting and Setting:FindFirstChild("Price") and tonumber(Setting.Price.Value) or Shop.Price
            if not Items.NeedBeli(Item, Price) then return nil end
            Items.Say(Item, ("Buying %s at %s"):format(Shop.Name, Shop.Npc))
            return Items.TalkPart(Part, true, 10)
        end,
    })
end

---- Minion chest (วัดสด Second Sea 2026-11-15) ----
-- แคมป์ = "Bandit Boss Tier N" + ลูกน้อง "Bandit Minion Tier N" ใน workspace.Monster.Mon (เกิด/หายทั้งกลุ่ม)
-- บอสตาย -> workspace.Chest (Model + RootPart + ChestAnim) ตรงจุดตาย -> เดินชน = PeodizEvent ChestOpen
-- ของในหีบไม่อยู่ใน LootConfigs (wiki: Avalon / Dragons Standard จากหีบ Minion)
-- wiki: หีบโผล่เมื่อลูกน้องตายหมด (ต้องทำดาเมจพอ) -> ฆ่าทั้งแคมป์ (Boss + Minion tier เดียวกัน) ใกล้สุดก่อน
function Items.MinionCamp()
    local _, Root = Game.Character()
    local Best, BestDistance
    for _, Folder in ipairs(Boss.Folders()) do
        for _, Model in ipairs(Folder:GetChildren()) do
            local Tier = Model.Name:match("^Bandit Boss Tier (%d+)$") or Model.Name:match("^Bandit Minion Tier (%d+)$")
            local MobRoot = Tier and Game.MobRoot(Model)
            if MobRoot then
                local Distance = Root and (Root.Position - MobRoot.Position).Magnitude or 0
                if not Best or Distance < BestDistance then Best, BestDistance = Tier, Distance end
            end
        end
    end
    return Best
end
for _, Name in ipairs({ "Avalon", "Dragons Standard" }) do
    Items.Add({
        Key = "Minion:" .. Name, Name = Name, Group = "Sword", Art = Name, Source = "Minion chest",
        Desc = "Kill Bandit Boss camps and open their chests until " .. Name .. " drops",
        Owned = function() return Items.Owns("Sword", Name) end,
        Step = function(Item)
            Items.WantChest = os.clock()
            local Tier = Items.MinionCamp()
            if Tier then
                Items.Say(Item, ("Clearing Bandit camp Tier %s for its chest"):format(Tier))
                return { Mobs = { ["Bandit Boss Tier " .. Tier] = true, ["Bandit Minion Tier " .. Tier] = true } }
            end
            Items.WaitAt = os.clock()
            Items.Say(Item, "Waiting for a Bandit Boss camp")
            return { Wait = true }
        end,
    })
end

---- Ghost Ship chest (Second Sea) ----
-- เรือผีจมแล้วทิ้งหีบ 3-6 ใบบนทะเล (workspace.ChestN) -> ระบบหีบบอสทะเลเดิมเปิดให้ / ของไม่อยู่ใน LootConfigs (wiki)
-- เรือผียังไม่เกิด = รอตามตัวนับ GhostShipSpawnText (Hop For Item ใช้กติกา Sea Event)
for _, Entry in ipairs({ { "Longaevus", "Sword" }, { "Dragon Necklace", "Accessory" }, { "Pirate Necklace", "Accessory" }, { "Eye Patch", "Accessory" } }) do
    local Name, Kind = Entry[1], Entry[2]
    Items.Add({
        Key = "Ghost:" .. Name, Name = Name, Group = Kind, Art = Name, Source = "Ghost Ship chest",
        Desc = "Sink the Ghost Ship (Second Sea) and open its chests until " .. Name .. " drops",
        Owned = function() return Items.Owns(Kind, Name) end,
        Check = function() return Items.InSea(2) end,
        Step = function(Item)
            Items.WantChest, Items.WantGhost = os.clock(), os.clock()
            local Plan = Items.HuntSea(Item, { ["Ghost Ship"] = true },
                ("Ghost Ship chests - next ship in %s"):format(tostring(ReplicatedStorage:GetAttribute("GhostShipSpawnText") or "?")))
            if Plan then return Plan end
            Items.WaitAt = os.clock()
            return { Wait = true }
        end,
    })
end
Items.Add({
    Key = "NightBladeV2", Name = "Night Blade V2", Group = "Sword",
    Desc = "Night Blade (gamepass) + the force of verdant -> Night Blade Master combines them",
    Owned = function() return Items.Awake("Night Blade") or Items.Awake("NightBladeZ") end,
    Check = function()
        if not Items.Has("Night Blade") then return "Need Night Blade (gamepass)" end
        if not Items.Awake("Night Blade Power") then return "Need the force of verdant (Night Blade Power) first" end
        return Items.InSea(2)
    end,
    Step = function(Item) return Items.Deliver(Item, "Night Blade Master", nil, nil, "Combining at Night Blade Master") end,
})
Items.Add({
    Key = "AethyaIBladeV2", Name = "AethyaI Blade V2", Group = "Sword",
    Desc = "Blaze: Gunpowder 150, Essence of Fire, Leather 350 -> beat Sea Kings then Hydras with the blade -> AethyaI's Tear, Gunpowder 2500, Sea's Wraith 3, Lost Ruby 7. Lv. 3900",
    Owned = function() return (Items.Progress("PhoenixBladeV2") or 0) >= 16 end,
    Check = function()
        if Items.Stat("lvl") < 3900 then return "Need Lv. 3900" end
        return Items.Equipped("Sword", "Phoenix Blade") or Items.InSea(2)
    end,
    Step = function(Item)
        local Stage = Items.Progress("PhoenixBladeV2")
        if not Stage then
            return Items.Deliver(Item, "Blaze", { { "Gunpowder", 150 }, { "Essence of Fire", 1 }, { "Leather", 350 } }, nil, "Giving Blaze the materials")
        elseif Stage < 10 then
            return Items.HuntSea(Item, { SeaKing = true }, ("Beat Sea Kings with the blade (%d/10)"):format(Stage), "Sword")
        elseif Stage < 15 then
            return Items.HuntSea(Item, { HydraSeaKing = true }, ("Beat Hydras with the blade (%d/15)"):format(Stage), "Sword")
        end
        return Items.Deliver(Item, "Blaze", { { "Phoenix's Tear", 1 }, { "Gunpowder", 2500 }, { "Sea's Wraith", 3 }, { "Lost Ruby", 7 } }, nil, "Unleashing at Blaze")
    end,
})
Items.Add({
    Key = "ATKV2", Name = "Authentic Triple Katana V2", Group = "Sword",
    Desc = "ATK Progression 1-5: boss kills with the sword, firepits (do by hand), Walter, then $30M + Hydra's Tail + 3 Sea King's Fin",
    Owned = function() return (Items.Progress("ATKV2") or 0) >= 11 end,
    Check = function()
        if Items.Stat("lvl") < 3000 then return "Need Lv. 3000" end
        return Items.Equipped("Sword", "Authentic Triple Katana") or Items.InSea(2)
    end,
    Step = function(Item)
        local Stage = Items.Progress("ATKV2") or 0
        if Stage == 0 then return Items.Deliver(Item, "ATK Progression 1", nil, nil, "Starting at ATK Progression 1") end
        if Stage == 1 then
            return Items.BossWeapon(Items.Kill(Item, "Prince Aria [Lv. 3700]", "Fiore boss with the sword"), "Sword")
        end
        if Stage == 10 then
            return Items.Deliver(Item, "ATK Progression 5", { { "Hydra's Tail", 1 }, { "Sea King's Fin", 3 } }, 30000000, "Awakening at ATK Progression 5")
        end
        Items.Say(Item, ("Step %d/11 needs firepits / Walter - do it by hand"):format(Stage))
        return nil
    end,
})

---- Haki / Melee V2 ----
Items.Add({
    Key = "DarkLegV2", Name = "Dark Leg V2", Group = "Melee", Style = "DarkLeg",
    Desc = "Master Of Dark Leg teaches V2 for $30M. Needs Dark Leg equipped and LeePung beaten (Observation V2 chain)",
    Owned = function() return Items.Awake("DarkLeg") end,
    Check = function()
        if not Items.Awake("Stranger Uncle Happy") then return "Beat LeePung first (Auto Observation V2)" end
        return Items.Equipped("Melee", "DarkLeg") or Items.InSea(2)
    end,
    Step = function(Item) return Items.Deliver(Item, "Master Of Dark Leg", nil, 30000000, "Learning at Master Of Dark Leg") end,
})
Items.Add({
    Key = "CyborgV2", Name = "Cyborg V2", Group = "Melee", Style = "Cyborg",
    Desc = "Larua (Iron Ingot 1500, Rusted Scrap 1500) -> Ferrum: beat Dragon -> Oculus (Iron Ingot 3000, Hydra's Tail 2, Lost Ruby 10, Sea King's Fin 3)",
    Owned = function() return (Items.Progress("CyborgV2") or 0) >= 4 end,
    Check = function()
        if Items.Stat("lvl") < 3000 then return "Need Lv. 3000" end
        return Items.Equipped("Melee", "Cyborg") or Items.InSea(2)
    end,
    Step = function(Item)
        local Stage = Items.Progress("CyborgV2")
        if not Stage then
            return Items.Deliver(Item, "Larua", { { "Iron Ingot", 1500 }, { "Rusted Scrap", 1500 } }, nil, "Fixing Larua's mask")
        elseif Stage == 1 then
            return Items.Deliver(Item, "Ferrum", nil, nil, "Talking to Ferrum")
        elseif Stage == 2 then
            return Items.Kill(Item, "Dragon [Lv. 5000]")
        elseif Stage == 3 then
            return Items.Deliver(Item, "Oculus", { { "Iron Ingot", 3000 }, { "Hydra's Tail", 2 }, { "Lost Ruby", 10 }, { "Sea King's Fin", 3 } }, nil, "Giving Oculus the tools")
        end
        return nil
    end,
})
Items.Add({
    Key = "WaterStyleV2", Name = "Water Style V2", Group = "Melee", Style = "WaterStyle",
    Desc = "Salmorn (Fresh Fish 1500, Hydra's Tail 2) -> Sukioka: beat Ravthus -> Karamba $30M. Fish race with Fish V2",
    Owned = function() return (Items.Progress("WaterStyleV2") or 0) >= 4 end,
    Check = function()
        if Items.Race() ~= "Fish" then return "Your race is not Fish" end
        if not Items.Awake("FishV2") then return "Need Fish V2 first" end
        return Items.Equipped("Melee", "WaterStyle") or Items.InSea(2)
    end,
    Step = function(Item)
        local Stage = Items.Progress("WaterStyleV2")
        if not Stage then
            return Items.Deliver(Item, "Salmorn", { { "Fresh Fish", 1500 }, { "Hydra's Tail", 2 } }, nil, "Giving Salmorn the fish")
        elseif Stage == 1 then
            return Items.Deliver(Item, "Sukioka", nil, nil, "Talking to Sukioka")
        elseif Stage == 2 then
            return Items.Kill(Item, "Ravthus [Lv. 10000]")
        end
        return Items.Deliver(Item, "Karamba", nil, 30000000, "Unleashing at Karamba")
    end,
})
-- Electro V2 (guide itemlevel.net + user 2026-12-06): after the Carrots, beat Duke, Bean, Meji, Petra, Joey in that order
-- with Electro (Electro level 5), then Dragon until level 10 (hub used to wait for Dragon from stage 1)
Items.ElectroBosses = { "Duke [Lv. 2550]", "Bean [Lv. 2800]", "Meji [Lv. 2850]", "Petra [Lv. 2900]", "Joey [Lv. 3000]" }
Items.Add({
    Key = "ElectroV2", Name = "Electro V2", Group = "Melee", Style = "Electro",
    Desc = "Carrot 300 -> Duke, Bean, Meji, Petra, Joey with Electro -> Dragons -> Erast $25M. Needs Mink V2 and Electro equipped",
    Owned = function() return (Items.Progress("ElectroV2") or 0) >= 13 end,
    Check = function()
        if not Items.Awake("MinkV2") then return "Need Mink V2 first" end
        return Items.Equipped("Melee", "Electro") or Items.InSea(2)
    end,
    Step = function(Item)
        local Stage = Items.Progress("ElectroV2")
        if not Stage then
            return Items.Deliver(Item, "Electro Progression 1", { { "Carrot", 300 } }, nil, "Starting at Electro Progression 1")
        elseif Stage <= #Items.ElectroBosses then
            local Name = Items.ElectroBosses[Stage]
            return Items.BossWeapon(Items.Kill(Item, Name, ("%s with Electro %d/%d"):format(Boss.Display(Name), Stage,
                #Items.ElectroBosses)), "Melee", true)
        elseif Stage < 11 then
            return Items.BossWeapon(Items.Kill(Item, "Dragon [Lv. 5000]", ("Dragon %d/10"):format(Stage)), "Melee", true)
        elseif Stage == 11 then
            return Items.Deliver(Item, "Electro Progression 1", nil, nil, "Talking to Electro Progression 1")
        end
        return Items.Deliver(Item, "Electro Progression 2", nil, 25000000, "Evolving at Electro Progression 2")
    end,
})

---- Race (ต่อ) ----
Items.Add({
    Key = "FishV2", Name = "Fish V2", Group = "Race",
    Desc = "$2M, Fresh Fish 100, Sea King's Blood 3, Sea King's Fin 1 -> hunt Sea Kings -> claim at Fish Progression 2. Fish race, Lv. 3000",
    Owned = function() return Items.Awake("FishV2") or (Items.Progress("FishV2") or 0) >= 8 end,
    Check = function()
        if Items.Race() ~= "Fish" then return "Your race is not Fish" end
        if Items.Stat("lvl") < 3000 then return "Need Lv. 3000" end
        return Items.InSea(2)
    end,
    Step = function(Item)
        local Stage = Items.Progress("FishV2")
        if not Stage then
            return Items.Deliver(Item, "Fish Progression 1", { { "Fresh Fish", 100 }, { "Sea King's Blood", 3 }, { "Sea King's Fin", 1 } }, 2000000, "Starting at Fish Progression 1")
        elseif Stage < 6 then
            return Items.HuntSea(Item, { SeaKing = true, HydraSeaKing = true }, ("Hunting Sea Beasts %d/6"):format(Stage))
        end
        return Items.Deliver(Item, "Fish Progression 2", nil, nil, "Claiming Fish V2")
    end,
})
Items.Add({
    Key = "SkyV2", Name = "Sky V2", Group = "Race",
    Desc = "$2M, Angellic's Feather 350, Lost Ruby 3 -> beat the One Who Above -> claim at Sky Progression 2. Sky race, Lv. 3000",
    Owned = function() return Items.Awake("SkyV2") or (Items.Progress("SkyV2") or 0) >= 8 end,
    Check = function()
        if Items.Race() ~= "Sky" then return "Your race is not Sky" end
        if Items.Stat("lvl") < 3000 then return "Need Lv. 3000" end
        return Items.InSea(2)
    end,
    Step = function(Item)
        local Stage = Items.Progress("SkyV2")
        if not Stage then
            return Items.Deliver(Item, "Sky Progression 1", { { "Angellic's Feather", 350 }, { "Lost Ruby", 3 } }, 2000000, "Starting at Sky Progression 1")
        elseif Stage < 6 then
            Items.Say(Item, ("Step %d/6: beat 'the One Who Above' - do it by hand"):format(Stage))
            return nil
        end
        return Items.Deliver(Item, "Sky Progression 2", nil, nil, "Claiming Sky V2")
    end,
})
Items.Add({
    Key = "MinkV2", Name = "Mink V2", Group = "Race",
    Desc = "$500K + Carrots to Mink Progression 1-10 (8 -> 4096, 8184 total), then Mink Progression 11. Mink race, Lv. 3000",
    Owned = function() return Items.Awake("MinkV2") end,
    Check = function()
        if Items.Race() ~= "Mink" then return "Your race is not Mink" end
        if Items.Stat("lvl") < 3000 then return "Need Lv. 3000" end
        return Items.InSea(2)
    end,
    Step = function(Item)
        local Stage = Items.Progress("MinkV2") or 0
        if Stage >= 10 then return Items.Deliver(Item, "Mink Progression 11", nil, nil, "Claiming Mink V2") end
        local Need = 2 ^ (Stage + 3)
        return Items.Deliver(Item, "Mink Progression " .. (Stage + 1), { { "Carrot", Need } }, Stage == 0 and 500000 or nil,
            ("Carrots to Mink Progression %d"):format(Stage + 1))
    end,
})

---- Melee V3 (Chest.Assets.Modules.QuestChains: EtcFunction "GetQuestDialogue" -> ขั้น, "NextQuest" = จ่ายปลดขั้น) ----
-- ขั้น Kill = ล่าบอส / Collect M1_Hit / Skill_Hit / Damage = ฟาร์มด้วยหมัดนี้ / ที่เหลือ (Training, Lava, Trial ...) ทำเอง
Items.V3Boss = { ["Depth King"] = "Depth King", ["Eldritch Crab"] = "ThirdSeaEldritch Crab", ["Dragon"] = "Dragon [Lv. 5000]",
    ["Abyssal Tyrant"] = "SeaDragon", ["Sea King"] = "SeaKing" }
-- unlock cost = materials named in the step's Request text ("75 Shark's Fins <Img=..> and 5 Void Cores <Img=..>"):
-- the real table is a server-only local in Unlock. Plural -> MaterialList key (Fins / Cores / Rubies)
function Items.V3Cost(Step)
    if Step.CostList then return Step.CostList end
    local List, Materials = { }, Game.Module("MaterialList") or { }
    local Request = Step.Dialogue and Step.Dialogue.Request
    for _, Line in ipairs(type(Request) == "table" and Request or { }) do
        for Count, Text in tostring(Line.Chat or ""):gmatch("([%d,]+) ([^<]-) <Img") do
            Text = Text:gsub("^%s+", ""):gsub("%s+$", "")
            local Key
            for _, Try in ipairs({ Text, (Text:gsub("s$", "")), (Text:gsub("ies$", "y")), (Text:gsub("es$", "")) }) do
                if Materials[Try] then Key = Try break end
            end
            if Key then table.insert(List, { Key, tonumber((Count:gsub(",", ""))) or 1 }) end
        end
    end
    Step.CostList = List
    return List
end

function Items.V3Step(Item, Chain, Style)
    local Etc = Game.Remote("Functions", "EtcFunction")
    local Chains = Game.Require(Chest.Assets.Modules:FindFirstChild("QuestChains"))
    if not (Etc and Chains and Chains[Chain]) then
        Items.Say(Item, "Waiting for the game's V3 quest data to load")
        return nil
    end
    if os.clock() - (Item.AskedAt or -1e9) > 5 then
        Item.AskedAt = os.clock()
        local Ok, Index, Phase = pcall(Etc.InvokeServer, Etc, "GetQuestDialogue", Chain)
        Item.Index = Ok and tonumber(Index) or Item.Index
        if Ok then Item.Phase = Phase end
    end
    local Step = Item.Index and Chains[Chain][Item.Index]
    if not Step then
        Items.Say(Item, "Talk to the " .. Style .. " V3 master once first")
        return nil
    end
    Item.StepText = ("%d/%d"):format(Item.Index, #Chains[Chain])
    if Step.Unlock and Item.Phase == "Request" then
        for _, Cost in ipairs(Items.V3Cost(Step)) do Items.Need(Item, Cost[1], Items.Count(Cost[1]), Cost[2]) end
    end
    -- "Request" = step offered but not accepted: hits / kills don't count until its Accept (NextQuest, works from
    -- anywhere). Measured 2026-12-06: Electro V3 step 2 farmed 1000 M1 in "Request" for nothing
    if Step.Unlock and Item.Phase == "Request" then
        -- materials first (Electro V3 step 3 kept "Unlocking" with 67/75 Shark's Fin, user 2026-12-06)
        local Short
        -- already in the dungeon for one of them = finish that run before farming anything else
        if Items.InDungeon and Items.InDungeon() then
            for _, Cost in ipairs(Items.V3Cost(Step)) do
                local Have = Items.Count(Cost[1])
                if Items.DungeonSea[Cost[1]] and Have < Cost[2] then
                    local Plan = Items.DungeonPlan(Item, Cost[1], ("Step %d: %s %d/%d"):format(Item.Index, Cost[1], Have, Cost[2]))
                    if Plan then return Plan end
                end
            end
        end
        for _, Cost in ipairs(Items.V3Cost(Step)) do
            local Have = Items.Count(Cost[1])
            if Have < Cost[2] then
                local Plan = Items.Obtain(Item, Cost[1], ("Step %d: %s %d/%d"):format(Item.Index, Cost[1], Have, Cost[2]), true)
                if Plan then return Plan end
                Short = Short or ("Step %d: need %s %d/%d (%s)"):format(Item.Index, Cost[1], Have, Cost[2],
                    tostring(Items.Said[Item.Key] or "not farmable here"))
            end
        end
        if Short then
            Items.Say(Item, Short)
            return nil
        end
    end
    if Step.Unlock or Item.Phase == "Request" then
        if os.clock() - (Item.PaidAt or -1e9) > 10 then
            Item.PaidAt, Item.AskedAt = os.clock(), nil
            Items.Say(Item, ((Step.Unlock and "Unlocking step %d") or "Accepting step %d"):format(Item.Index))
            task.spawn(pcall, Etc.InvokeServer, Etc, "NextQuest", Chain)
        end
        return nil
    end
    if Step.Kill then
        for Name in pairs(Step.Kill) do
            local Model = Items.V3Boss[Name]
            if Model then
                local Plan = (Model == "SeaKing" or Model == "SeaDragon") and Items.HuntSea(Item, { [Model] = true }, "Beat " .. Name, "Melee")
                    or Items.Kill(Item, Model, Name)
                return Items.BossWeapon(Plan, "Melee")
            end
        end
    end
    if Step.Collect and (Step.Collect.M1_Hit or Step.Collect.Skill_Hit or Step.Collect.Damage) then
        Items.Say(Item, ("Step %d: farming with %s"):format(Item.Index, Style))
        Game.WeaponKind, Game.WeaponKindUntil = "Melee", os.clock() + 3
        -- user 2026-12-06: Electro V3 sat on "Step 2: farming with Electro" doing nothing (no plan = nobody farmed):
        -- hit the mobs of our level (Auto Farm Level's pick) with the style
        local _, Root = Game.Character()
        local Want = Root and Farm.CurrentEntry(Root.Position)
        if Want and type(Want.Mob) == "string" then
            return { Mobs = { [Want.Mob] = true }, Npc = Want.Npc, Weapon = "Melee" }
        end
        return nil
    end
    -- "Defeat 5 different Rumble users" = bounty-style hunt in the First Sea, hop until enough (user 2026-12-07)
    if Step.Collect and Step.Collect.Defeat then
        local Plan = Items.V3Defeat(Item, Chain, Step)
        if Plan ~= false then return Plan end
    end
    if Step.Collect and Step.Collect.LightningStrike then return Items.LegacyLightning(Item, Step) end
    -- by hand (PvP, training, lava...): say what the game asks (its Progress / Request line) for the web
    Items.Say(Item, ("Step %d by hand: %s"):format(Item.Index, Items.V3Task(Step, Item.Phase) or "see the V3 master"))
    return nil
end

-- user 2026-12-08: Legacy Island = Depth King's island ("Gate of Behemoth" in workspace.Island, a new spot every server)
-- and the lightning is on the island, not at the king ("ไม่ต้องไปตี dept king สายฟ้ามันอยู่ในเกาะ"). Measured 2026-12-08
-- with the king up: every ~5s a Cloud (workspace Effects) forms over a random spot of the island; a Cloud MeshPart then
-- an Impact lands at the king / the players on him. Stand on the island and move under each new cloud over it
-- (NoCombat: never hit him); follow his timer otherwise (Items.WantDepth = Item Hop looks for a server where he spawns soon)
Items.StrikeNear, Items.StrikeHold = 30, 2.5
function Items.BehemothIsland()
    local Folder = workspace:FindFirstChild("Island")
    for _, Each in ipairs(Folder and Folder:GetChildren() or { }) do
        if Each.Name:find("^Gate of Behemoth") and Each:IsA("Model") then return Each end
    end
    return nil
end

function Items.GroundUnder(Island, Point)
    local Params = RaycastParams.new()
    Params.FilterType = Enum.RaycastFilterType.Include
    Params.FilterDescendantsInstances = { Island, workspace.Terrain }
    local Hit = workspace:Raycast(Vector3.new(Point.X, Point.Y + 400, Point.Z), Vector3.new(0, -1200, 0), Params)
    return Hit and Hit.Position
end

function Items.StrikeWatch()
    if Items.StrikeConn then return end
    Items.StrikeConn = TrackConnection(workspace.DescendantAdded:Connect(function(Part)
        if not Part:IsA("BasePart") or (Part.Name ~= "Cloud" and Part.Name ~= "Impact") then return end
        task.defer(function()
            if not Part.Parent then return end
            local _, Root = Game.Character()
            if Part.Name == "Impact" then
                if Root and (Root.Position - Part.Position).Magnitude <= Items.StrikeNear then Items.Strikes = (Items.Strikes or 0) + 1 end
                return
            end
            local Island = Items.BehemothIsland()
            if not Island then return end
            local Centre, Size = Island:GetBoundingBox()
            local Off = Part.Position - Centre.Position
            if math.abs(Off.X) > Size.X / 2 + 50 or math.abs(Off.Z) > Size.Z / 2 + 50 then return end
            local Ground = Items.GroundUnder(Island, Part.Position)
            if Ground then
                Items.Clouds = (Items.Clouds or 0) + 1
                Items.StrikeSpot = { Pos = Ground + Vector3.new(0, 3, 0), At = os.clock() }
            end
        end)
    end))
end

function Items.LegacyLightning(Item, Step)
    local Label = ("Step %d: Legacy Island lightning 10x"):format(Item.Index)
    Items.WantDepth = os.clock()
    local Area = workspace:FindFirstChild("Areas") and workspace.Areas:FindFirstChild("DepthKingLocation")
    local Text = Area and Area:GetAttribute("Text")
    local Left = Boss.TimerSeconds(Text)
    local Island = Items.BehemothIsland()
    if Island and not Items.DepthDead() and not (Left and Left > 120) then
        Items.StrikeWatch()
        local Note = ("%s - on the island (clouds %d, struck near us %d)"):format(Label, Items.Clouds or 0, Items.Strikes or 0)
        local Spot = Items.StrikeSpot
        if Spot and os.clock() - Spot.At < Items.StrikeHold then
            Items.Say(Item, Note)
            return { Stand = Spot.Pos, NoCombat = true }
        end
        if not (Item.Ground and Item.GroundOf == Island) then
            local Centre = Island:GetBoundingBox()
            Item.Ground, Item.GroundOf = Items.GroundUnder(Island, Centre.Position) or Centre.Position, Island
        end
        Items.Say(Item, Note)
        return { Stand = Item.Ground + Vector3.new(0, 3, 0), NoCombat = true }
    end
    -- island not streamed in yet: his model / marker shows where it is
    for _, Folder in ipairs(Boss.Folders()) do
        for _, Model in ipairs(Folder:GetChildren()) do
            local Root = Model.Name:find(Items.DepthName, 1, true) and Game.MobRoot(Model)
            if Root then
                Items.Say(Item, Label .. " - Depth King is up, going to his island")
                return { Stand = Root.Position + Vector3.new(0, 60, 0), NoCombat = true }
            end
        end
    end
    if Items.DepthDead() then
        Items.Say(Item, Label .. " - Depth King is dead in this server")
        return { Wait = true }
    end
    Items.Say(Item, ("%s - Depth King spawns in %s"):format(Label, tostring(Text or "?")))
    if Area and (not Left or Left <= 120) then return { Stand = Area.Position + Vector3.new(0, 60, 0), NoCombat = true } end
    return { Wait = true }
end

-- the step's own task line from QuestChains Dialogue (Progress while doing it, else the last Request line), no rich text
function Items.V3Task(Step, Phase)
    local Dialogue = type(Step.Dialogue) == "table" and Step.Dialogue
    if not Dialogue then return nil end
    local Lines = Dialogue[Phase == "Request" and "Request" or "Progress"] or Dialogue.Progress or Dialogue.Request
    if type(Lines) ~= "table" then return nil end
    local Line = Lines[1] and (Phase == "Request" and Lines[#Lines] or Lines[1])
    local Text = type(Line) == "table" and Line.Chat or Line
    if type(Text) ~= "string" then return nil end
    Text = Text:gsub("<[^>]->", ""):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
    return Text ~= "" and Text or nil
end
-- players beaten for a "Defeat N different <fruit> users" step, kept across hops: Valkyrie Hub/KL_V3Defeat.json
-- (the game sends no count to the client, so this is our own tally of kills we saw)
Items.DefeatFile = "Valkyrie Hub/KL_V3Defeat.json"
function Items.DefeatLog()
    if Items.Defeats then return Items.Defeats end
    Items.Defeats = { }
    pcall(function()
        if isfile and isfile(Items.DefeatFile) then
            local Data = HttpService:JSONDecode(readfile(Items.DefeatFile))
            if type(Data) == "table" then Items.Defeats = Data end
        end
    end)
    return Items.Defeats
end
function Items.DefeatSave()
    pcall(function() writefile(Items.DefeatFile, HttpService:JSONEncode(Items.DefeatLog())) end)
end

-- a fresh server = player data still streaming in (user 2026-12-07: hopped every ~11s before anything loaded):
-- no hop verdict before 15s in the server and every player's PlayerStats.DFName / PVP there (gives up waiting at 40s)
Items.LoadedAt = os.clock()
function Items.PlayersPending()
    local Age = os.clock() - Items.LoadedAt
    if Age < 15 then return ("loading players %ds"):format(math.ceil(15 - Age)) end
    if Age > 40 then return nil end
    for _, Player in ipairs(Players:GetPlayers()) do
        local Stats = Player ~= LocalPlayer and Player:FindFirstChild("PlayerStats")
        if Player ~= LocalPlayer and not (Stats and Stats:FindFirstChild("DFName") and Stats:FindFirstChild("PVP")) then
            return "waiting for " .. Player.Name .. "'s data"
        end
    end
    return nil
end

-- First Sea, PvP on, hit players whose PlayerStats.DFName is the fruit (Rumble = "RumbleRumble"), never the same one twice;
-- nobody left = hop (after combat ends). false = not a fruit-user step
function Items.V3Defeat(Item, Chain, Step)
    local Fruit = tostring(Items.V3Task(Step, "Progress") or ""):match("[Dd]efeat %d+ different (%a+) users")
    if not Fruit then return false end
    local Key, Need = Chain .. ":" .. Item.Index, tonumber(Step.Collect.Defeat) or 5
    local Log = Items.DefeatLog()
    Log[Key] = type(Log[Key]) == "table" and Log[Key] or { }
    local Done = Log[Key]
    Boss.ForceQueueAt = os.clock()
    Items.Need(Item, Fruit .. " users", #Done, Need)
    local Head = ("Step %d: %s users %d/%d"):format(Item.Index, Fruit, #Done, Need)
    if #Done >= Need then
        Items.Say(Item, Head .. " - waiting for the game to count it")
        return nil
    end
    if Sea.Current() ~= 1 then
        Item.Chase = nil
        Items.Say(Item, Head .. " - traveling to First Sea")
        Sea.Go(1, 60)
        return { }
    end
    local _, Root = Game.Character()
    if not Root then return { } end
    Pvp.EnsureOn()
    if Game.Stat("PVP") ~= true then
        Items.Say(Item, Head .. " - turning PvP on")
        return { }
    end
    local Want = Fruit .. Fruit
    local Chase = Item.Chase
    local Current = Chase and Chase.Player.Parent and Pvp.Info(Chase.Player, Root.Position)
    if Chase and not Current then
        Item.Chase = nil
    elseif Current and (not Current.Alive or Current.Health <= 0) and Chase.Hit and Chase.Was then
        if not table.find(Done, Current.Name) then table.insert(Done, Current.Name) end
        Items.DefeatSave()
        Library:Notify("Valkyrie Hub", ("%s V3: defeated %s (%d/%d)"):format(Item.Name, Current.Name, #Done, Need), 5)
        Item.Chase = nil
        return { }
    elseif Current and (not Current.Alive or Current.Health <= 0 or not Current.Pvp or Current.InDungeon) then
        Item.Chase = nil
    elseif Current and os.clock() - Chase.Since > (tonumber(Config().BountyGiveUp) or 60) then
        Pvp.Skip[Current.Name] = os.clock() + 900
        Item.Chase = nil
    end
    if not Item.Chase then
        local Me, C = Pvp.Me(), Pvp.Config()
        C.MinLevel, C.LevelGap, C.MinBounty, C.NoRewardGap, C.Limited = 0, nil, 0, nil, nil
        local List = { }
        for _, Info in ipairs(Pvp.Others(Root.Position)) do
            local Stats = Info.Player:FindFirstChild("PlayerStats")
            local Df = Stats and Stats:FindFirstChild("DFName")
            local Skipped = Pvp.Skip[Info.Name] and os.clock() < Pvp.Skip[Info.Name]
            if Df and Df.Value == Want and Info.Health > 0 and not table.find(Done, Info.Name) and not Skipped and Pvp.Eligible(Info, Me, C) then
                table.insert(List, Info)
            end
        end
        local Pick = Pvp.Sort(List, "Nearest")[1]
        if Pick then Item.Chase = { Player = Pick.Player, Since = os.clock() } end
    end
    if not Item.Chase then
        local Pending = Items.PlayersPending()
        if Pending then
            Items.Say(Item, ("%s - %s"):format(Head, Pending))
            return { }
        end
        local Combat = Pvp.CombatLeft()
        if Combat > 0 then
            Items.Say(Item, ("%s - no %s user here, hop after combat (%ds)"):format(Head, Fruit, math.ceil(Combat)))
            return { }
        end
        Items.Say(Item, ("%s - no %s user with PvP here, hopping"):format(Head, Fruit))
        if Boss.HopReady() then pcall(Boss.Hop, "No " .. Fruit .. " user here - hopping server", { Now = not Boss.AnyHopOn() }) end
        return { }
    end
    local Info = Pvp.Info(Item.Chase.Player, Root.Position)
    -- counts only a kill seen near us: alive with health when we got close, then dead (already-dead pick != kill)
    if Info.Distance < 60 then
        Item.Chase.Hit = true
        if Info.Health > 0 then Item.Chase.Was = true end
    end
    Items.Say(Item, ("%s - hitting %s [Lv. %d] %d%%"):format(Head, Info.Name, Info.Level, math.floor(Info.Health * 100)))
    return { Target = Info.Character, Weapon = "Melee" }
end
for _, Each in ipairs({ { "DarkLeg", "Dark Leg", "DarkLeg" }, { "Electro", "Electro", "Electro" }, { "Cyborg", "Cyborg", "Cyborg" }, { "DragonClaw", "Dragon Claw", "DragonClaw" } }) do
    local Chain, Name, Style = Each[1] .. "V3", Each[2], Each[3]
    Items.Add({
        Key = Chain, Name = Name .. " V3", Group = "Melee", Style = Style,
        Desc = "Pays each V3 step and does the boss / hit steps with " .. Name .. " (Third Sea masters). Training, lava and trial steps by hand",
        Owned = function() return Items.Awake(Style .. " V3") end,
        Check = function()
            if not Items.Awake(Style) then return "Need " .. Name .. " V2 first" end
            return Items.Equipped("Melee", Style)
        end,
        Step = function(Item) return Items.V3Step(Item, Chain, Name) end,
    })
end

---- ของที่ต้องมีก่อน (ผู้ใช้ 2026-11-15) ----
-- เลือกของที่ของก่อนหน้ายังไม่มี (เช่น V3 แต่ยังไม่มี V2 / V1) = หน้าต่าง Items ถามว่าจะไปทำให้เลยไหม
-- ตกลง = ใส่ของที่ขาดไว้ก่อนชิ้นนั้นในลำดับ (ลึกสุดก่อน) + เปิด Auto Items
-- รายการ = Key ของ Item / { Key, Name, Owned } = เช็คเฉพาะขั้นที่ต้องใช้ / ไม่มี Item ให้ hub ทำ = แจ้งว่าต้องทำเอง
Items.Needs = {
    MuramasaV2 = { "Muramasa" },
    ArmamentV2 = { "BuyArmament" },
    ObservationV2 = { "ArmamentV2", "BuyObservation" },
    DragonClawV2 = { "HumanV2", "BuyDragonClaw" },
    -- Dark Leg V2 ใช้แค่ขั้นชนะ LeePung ในสาย Observation V2 (Stranger Uncle Happy)
    DarkLegV2 = { { Key = "ObservationV2", Owned = function() return Items.Awake("Stranger Uncle Happy") end }, "BuyDarkLeg" },
    CyborgV2 = { "BuyCyborg" },
    WaterStyleV2 = { "FishV2", "BuyWaterStyle" },
    ElectroV2 = { "MinkV2", "BuyElectro" },
    DarkLegV3 = { "DarkLegV2" }, CyborgV3 = { "CyborgV2" }, DragonClawV3 = { "DragonClawV2" }, ElectroV3 = { "ElectroV2" },
    KioruV2 = { "Kioru" },
    NightBladeV2 = { { Name = "Night Blade (gamepass)", Owned = function() return Items.Has("Night Blade") end } },
    AethyaIBladeV2 = { { Key = "Sword:Phoenix Blade", Name = "AethyaI Blade", Owned = function() return Items.Has("Phoenix Blade") end } },
    ATKV2 = { { Key = "Sword:Authentic Triple Katana", Name = "Authentic Triple Katana", Owned = function() return Items.Has("Authentic Triple Katana") end } },
}

-- เรียกฟังก์ชันของเกม (_G.Check...) แล้วเธรดหลุดสิทธิ์ -> คืนสิทธิ์ (แก้ UI ต่อได้)
function Items.IsOwned(Fn)
    local Ok, Result = pcall(Fn)
    pcall(setthreadidentity, 8)
    return Ok and Result and true or false
end

-- ของที่ขาด เรียงลำดับที่ต้องทำ (ของก่อนหน้าของของก่อนหน้า มาก่อน) / { Key, Name, Item (nil = hub ทำให้ไม่ได้) }
function Items.Missing(Item, Out, Seen)
    Out, Seen = Out or { }, Seen or { }
    Items.BuildFinder()
    for _, Entry in ipairs(Items.Needs[Item.Key] or { }) do
        local Info = type(Entry) == "table" and Entry or { Key = Entry }
        local Need = Info.Key and Items.ByKey[Info.Key]
        local Owned = Info.Owned or (Need and Need.Owned)
        local Id = Info.Key or Info.Name
        if not Seen[Id] and not (Owned and Items.IsOwned(Owned)) then
            Seen[Id] = true
            if Need then Items.Missing(Need, Out, Seen) end
            table.insert(Out, { Key = Need and Need.Key, Name = Info.Name or (Need and Need.Name) or Id, Item = Need })
        end
    end
    return Out
end

-- ใส่ของที่ขาดไว้ก่อน Item ในลำดับ (ที่เลือกอยู่แล้วแต่อยู่หลัง = ย้ายขึ้นมาก่อน)
function Items.AddNeeds(Item, Missing)
    local Picks = Items.Picks()
    for _, Each in ipairs(Missing) do
        if Each.Key then
            local Old = table.find(Picks, Each.Key)
            if Old then table.remove(Picks, Old) end
            local At = table.find(Picks, Item.Key) or (#Picks + 1)
            table.insert(Picks, At, Each.Key)
        end
    end
    SaveConfiguration()
end

---- Third Sea quests (ChatDialogue 2026-11-20: ขั้น = _G.CheckQuestProgressClient(ชื่อ), ปุ่ม = EtcFunction("AddQuestProgress",
---- { QuestProgressName, QuestChapter }) คุยที่ NPC) ----
-- จ่ายเบลี / เพชร / ส่งของ = ต้องเปิดสวิตช์ยอมจ่ายในหน้า Items ก่อน (ค่าเริ่มต้นปิด)
-- ขั้นที่ hub ทำเองไม่ได้ (ปริศนา, ด่านทดสอบในดันเจียน, คืน Blood Moon) = บอกให้ทำเองตามข้อความเกม

Library:AddLanguage("th", {
    ["Pay Beli For Quests"] = "ยอมจ่ายเบลีให้เควส",
    ["Pay Gems For Quests"] = "ยอมจ่ายเพชรให้เควส",
    ["Hand In Materials"] = "ยอมส่งวัตถุดิบให้เควส",
    ["Quest steps that cost Beli / gems / materials wait until these are on"] = "ขั้นที่เสียเบลี / เพชร / วัตถุดิบ รอจนเปิดสวิตช์เหล่านี้",
})

function Items.QuestTalk(Item, Npc, Name, Chapter, Label)
    local Part = workspace:FindFirstChild("AllNPC") and workspace.AllNPC:FindFirstChild(Npc)
    if not (Part and Part:IsA("BasePart")) then
        Items.Say(Item, ("%s is not in this server"):format(Npc))
        return nil
    end
    Items.Say(Item, Label)
    local _, Root = Game.Character()
    if Root and (Root.Position - Part.Position).Magnitude < 12 and os.clock() - (Item.QuestAt or -1e9) > 8 then
        Item.QuestAt = os.clock()
        local Remote = Game.Remote("Functions", "EtcFunction")
        task.spawn(pcall, Remote.InvokeServer, Remote, "AddQuestProgress", { QuestProgressName = Name, QuestChapter = Chapter })
    end
    return { Stand = Part.Position + Vector3.new(0, 0, 5) }
end

-- เงื่อนไขจ่าย: false = ยังไม่ยอม / ของไม่พอ (บอกเหตุผลแล้ว)
function Items.QuestPay(Item, Beli, Gems, Materials)
    local C = Config()
    if (Beli or 0) > 0 and not C.QuestPayBeli then Items.Say(Item, "Turn on Pay Beli For Quests ($" .. Game.Format(Beli) .. ")") return false end
    if (Gems or 0) > 0 and not C.QuestPayGems then Items.Say(Item, ("Turn on Pay Gems For Quests (%d gems)"):format(Gems)) return false end
    if Materials and next(Materials) and not C.QuestHandIn then Items.Say(Item, "Turn on Hand In Materials") return false end
    if (Beli or 0) > 0 and not Items.NeedBeli(Item, Beli) then return false end
    if (Gems or 0) > 0 and not Items.NeedGem(Item, Gems) then return false end
    return true
end

-- ของที่ยังขาด -> แผนไปหา (ดรอป / คราฟ) / ครบ = nil
function Items.Collect(Item, Needs)
    for _, Need in ipairs(Needs) do
        local Have = Items.Count(Need[1])
        if Have < Need[2] then
            -- ไม่ย้ายทะเลเอง (เควสชุดนี้อยู่ทะเล 3 ทั้งหมด - dry run เคยพาไปทะเล 2 เพราะตาราง FuryTentacle = 2)
            return Items.Obtain(Item, Need[1], ("%s %d/%d"):format(Need[1], Have, Need[2]), false) or { }
        end
    end
    return nil
end

-- มอนที่ชื่อขึ้นต้นด้วยคำนี้ (ชื่อจริงมี [Lv. N] ต่อท้าย และไม่มีใน LootConfigs - เกิดเฉพาะตอนถือเควส)
function Items.KillLike(Item, Prefix, Label)
    for _, Folder in ipairs(Boss.Folders()) do
        for _, Model in ipairs(Folder:GetChildren()) do
            if Model.Name:sub(1, #Prefix) == Prefix and Game.MobRoot(Model) then return Items.Kill(Item, Model.Name, Label) end
        end
    end
    Items.Say(Item, Label .. " - waiting for them to spawn")
    return nil
end

local function NeedTable(Needs)
    local Out = { }
    for _, Need in ipairs(Needs) do Out[Need[1]] = Need[2] end
    return Out
end

Items.Add({
    Key = "Trickster", Name = "Trickster", Group = "Melee", Source = "Quest",
    Desc = "10 Trickshards (Chaos Kraken tentacles) to TricksterNPC, then $25,000,000 (Third Sea)",
    Owned = function() return Items.Awake("Trickster") end,
    Check = function() return Items.InSea(3) end,
    Step = function(Item)
        local Progress = Items.Progress("Trickster")
        if Progress == 1 then
            if not Items.QuestPay(Item, 25000000) then return nil end
            return Items.QuestTalk(Item, "TricksterNPC", "Trickster", 1, "Buying Trickster")
        end
        local Plan = Items.Collect(Item, { { "Trickshard", 10 } })
        if Plan then return Plan.Stand and Plan or nil end
        if not Items.QuestPay(Item, 0, 0, { Trickshard = 10 }) then return nil end
        return Items.QuestTalk(Item, "TricksterNPC", "Trickster", 1, "Handing in 10 Trickshards")
    end,
})

-- first living mob whose name starts with Prefix ("Windclaw" -> "Windclaw [Lv. N]"), for mobs we have no level for
function Items.FindLike(Prefix)
    for _, Each in ipairs(workspace:FindFirstChild("Monster") and workspace.Monster:GetDescendants() or { }) do
        if Each:IsA("Model") and Each.Name:sub(1, #Prefix) == Prefix then
            local Humanoid = Each:FindFirstChildOfClass("Humanoid")
            if Humanoid and Humanoid.Health > 0 then return Each.Name end
        end
    end
    return nil
end
Items.StrikerBosses = { "Fugitive [Lv. 4050]", "The deep one [Lv. 4200]", "Fishman King's Guard [Lv. 4250]", "Lord of Saber [Lv. 8500]" }
Items.Add({
    Key = "Striker", Name = "Striker", Group = "Melee", Source = "Quest",
    Desc = "Tiki Taka: beat Fugitive, The deep one, Fishman King's Guard, Lord of Saber, then Bomb Fruit, fish (Pebblefish 10, Lunafin 10, Solray 5, Longtooth 2, Sapphire Razer 1), then $20,202,020 + 20 gems",
    Owned = function() return Items.Awake("Striker") or (Items.Progress("Striker") or 0) >= 8 end,
    Check = function() return Items.InSea(3) end,
    Step = function(Item)
        local Progress = Items.Progress("Striker")
        if not Progress or Progress == 0 then return Items.QuestTalk(Item, "Tiki Taka", "Striker", 1, "Starting Striker") end
        -- progress 1-4 = the guideline's bosses in order (SwordList.Striker.Guideline, read live 2026-12-08), not the fruit
        if Progress < 5 then
            local Name = Items.StrikerBosses[Progress]
            return Items.Kill(Item, Name, ("%s (Striker %d/4)"):format(Boss.Display(Name), Progress))
        end
        if Progress == 5 then
            if not (LocalPlayer.Backpack:FindFirstChild("BombFruit") or (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("BombFruit"))) then
                local Ok, Store = pcall(function() return HttpService:JSONDecode(Game.Stat("FruitStore")) end)
                if not (Ok and (tonumber(Store.BombFruit) or 0) > 0) then Items.Say(Item, "Need a Bomb Fruit in your fruit storage") return nil end
                if not Config().QuestHandIn then Items.Say(Item, "Turn on Hand In Materials (gives a Bomb Fruit)") return nil end
                local Event = Game.Remote("Events", "CollectFruit")
                if os.clock() - (Item.FruitAt or -1e9) > 10 then Item.FruitAt = os.clock() pcall(Event.FireServer, Event, "BombFruit") end
                Items.FruitHeldAt = os.clock()
            end
            return Items.QuestTalk(Item, "Tiki Taka", "Striker", 5, "Bringing the Bomb Fruit to Tiki Taka")
        end
        if Progress == 6 then
            local Needs = { { "Pebblefish", 10 }, { "Lunafin", 10 }, { "Solray", 5 }, { "Longtooth", 2 }, { "Sapphire Razer", 1 } }
            for _, Need in ipairs(Needs) do Items.Need(Item, Need[1], Items.Count(Need[1]), Need[2]) end
            for _, Need in ipairs(Needs) do
                if Items.Count(Need[1]) < Need[2] then
                    local Plan = Items.FishStep and Items.FishStep(Item)
                    Items.Say(Item, ("Fishing for %s %d/%d - %s"):format(Need[1], Items.Count(Need[1]), Need[2], tostring(Items.Said[Item.Key] or "")))
                    return Plan
                end
            end
            if Items.FishDone then Items.FishDone() end
            if not Items.QuestPay(Item, 0, 0, NeedTable(Needs)) then return nil end
            return Items.QuestTalk(Item, "Tiki Taka", "Striker", 6, "Handing in the fish")
        end
        if Progress == 7 then
            if not Items.QuestPay(Item, 20202020, 20) then return nil end
            return Items.QuestTalk(Item, "Tiki Taka", "Striker", 7, "Buying Striker")
        end
        return nil
    end,
})

Items.Add({
    Key = "GaleFist", Name = "Gale Fist", Group = "Melee", Source = "Quest",
    Desc = "Thalric on Gale Island (Lv. 4500): Trial of the Wind, then $48,500,000 + 250 gems",
    Owned = function() return Items.Awake("Gale Fist") or (Items.Progress("Gale Fist Quest") or 0) >= 81 end,
    Check = function()
        if Game.Level() < 4500 then return "Need Lv. 4500" end
        return Items.InSea(3)
    end,
    Step = function(Item)
        local Progress = Items.Progress("Gale Fist Quest")
        -- Gale Island is not in every server ("sail through the open sea") = wait, Item Hop moves on
        local AllNPC = workspace:FindFirstChild("AllNPC")
        local Thalric = AllNPC and AllNPC:FindFirstChild("Thalric")
        if not Thalric then
            Items.Say(Item, "Gale Island is not in this server (turn on Item Hop)")
            return { Wait = true }
        end
        if not Progress or Progress == 0 then return Items.QuestTalk(Item, "Thalric", "Gale Fist Quest", 1, "Starting the Trial of the Wind") end
        -- Trial of the Wind (SwordList Guideline): Windclaw to 37.5 % (30/80), Gravestorm to 75 % (60), Vaelyric Edge to 100 %
        if Progress < 80 then
            local Prefix = Progress < 30 and "Windclaw" or Progress < 60 and "Gravestorm" or "Vaelyric Edge"
            local Label = ("Trial of the Wind %d%%: %s"):format(math.floor(Progress / 80 * 100), Prefix)
            local Name = Items.FindLike(Prefix)
            if Name then return Items.Kill(Item, Name, Label) end
            Items.Say(Item, Label .. " (waiting for it on Gale Island)")
            return { Stand = Thalric.Position + Vector3.new(0, 0, 5) }
        end
        if not Items.QuestPay(Item, 48500000, 250) then return nil end
        return Items.QuestTalk(Item, "Thalric", "Gale Fist Quest", 81, "Buying Gale Fist")
    end,
})

Items.Add({
    Key = "JusticeFist", Name = "Justice Fist", Group = "Melee", Source = "Quest",
    Desc = "JusticeFistNPC: beat the Abyssal Tyrant 3 times, 5 Orbs of Justice (runs the Easy dungeon), the Fragment of Juste, then $49,000,000",
    Owned = function() return Items.Awake("Justice Fist") end,
    Check = function() return Items.InSea(3) end,
    Step = function(Item)
        local Progress = Items.Progress("Justice Fist") or 0
        if Progress < 3 then
            return Items.HuntSea(Item, { SeaDragon = true }, ("Beat the Abyssal Tyrant (%d/3)"):format(Progress))
        end
        if Progress == 3 then return Items.QuestTalk(Item, "JusticeFistNPC", "Justice Fist", 3, "Taking the Orbs of Justice task") end
        -- orbs drop from the Easy dungeon's Magma / Dark Warden (SwordList Guideline tip) -> run it
        if Progress < 9 then return Items.DungeonRun(Item, 3, "Easy", ("Orbs of Justice %d/5"):format(Progress - 4)) end
        if Progress == 9 then return Items.QuestTalk(Item, "JusticeFistNPC", "Justice Fist", 9, "Starting the final trial") end
        if Progress == 10 then
            local Plan = Items.Kill(Item, "Fragment of Juste [Lv. 10000]", "Fragment of Juste (final trial)")
            if Plan and not Plan.Wait then return Plan end
            -- workspace.Island["Fragment of Juste [Lv. 10000]"] = the part it spawns on (measured 2026-12-08)
            local Island = workspace:FindFirstChild("Island")
            local Spot = Island and Island:FindFirstChild("Fragment of Juste [Lv. 10000]")
            if Spot and Spot:IsA("BasePart") then
                Items.Say(Item, "Waiting for the Fragment of Juste at its spot")
                return { Stand = Spot.Position + Vector3.new(0, 6, 0) }
            end
            return Plan
        end
        if not Items.QuestPay(Item, 49000000) then return nil end
        return Items.QuestTalk(Item, "JusticeFistNPC", "Justice Fist", 11, "Buying Justice Fist")
    end,
})

Items.Add({
    Key = "DemonV1", Name = "Demon Race", Group = "Race", Source = "Quest",
    Desc = "Human only: beat 10 Imprisoned Angels, then 100 Angellic's Feather + $5,000,000 at DemonRaceNPC",
    Owned = function() return Items.Awake("DemonV1") or Items.Race() == "Demon" end,
    Check = function()
        if Items.Race() ~= "Human" and not Items.Awake("DemonV1") then return "Human race only" end
        return Items.InSea(3)
    end,
    Step = function(Item)
        if Items.Awake("Demon V1") or Items.Awake("DemonV1") then
            return Items.QuestTalk(Item, "DemonRaceNPC", "Change Race to Demon", 11, "Changing race to Demon")
        end
        local Progress = Items.Progress("Demon V1") or 0
        if Progress == 0 then return Items.QuestTalk(Item, "DemonRaceNPC", "Demon V1", 1, "Starting Demon V1") end
        if Progress < 11 then return Items.KillLike(Item, "Imprisoned Angel", ("Imprisoned Angels %d/10"):format(Progress - 1)) end
        local Plan = Items.Collect(Item, { { "Angellic's Feather", 100 } })
        if Plan then return Plan.Stand and Plan or nil end
        if not Items.QuestPay(Item, 5000000, 0, { ["Angellic's Feather"] = 100 }) then return nil end
        return Items.QuestTalk(Item, "DemonRaceNPC", "Demon V1", 11, "Paying for the Demon race")
    end,
})

Items.Add({
    Key = "DemonV2", Name = "Demon V2", Group = "Race", Source = "Quest",
    Desc = "Demon: beat 10 Imprisoned Demons, then 150 Angellic's Feather + $7,000,000",
    Owned = function() return Items.Awake("DemonV2") end,
    Check = function()
        if Items.Race() ~= "Demon" then return "Demon race only" end
        return Items.InSea(3)
    end,
    Step = function(Item)
        local Progress = Items.Progress("Demon V2") or 0
        if Progress == 0 then return Items.QuestTalk(Item, "DemonRaceNPC", "Demon V2", 1, "Starting Demon V2") end
        if Progress < 11 then return Items.KillLike(Item, "Imprisoned Demon", ("Imprisoned Demons %d/10"):format(Progress - 1)) end
        local Plan = Items.Collect(Item, { { "Angellic's Feather", 150 } })
        if Plan then return Plan.Stand and Plan or nil end
        if not Items.QuestPay(Item, 7000000, 0, { ["Angellic's Feather"] = 150 }) then return nil end
        return Items.QuestTalk(Item, "DemonRaceNPC", "Demon V2", 11, "Paying for Demon V2")
    end,
})

Items.Add({
    Key = "SeaBeastV2", Name = "Sea Beast V2", Group = "Race", Source = "Quest",
    Desc = "Sea Beast: 50 Sea Artifact, 25 Coral, 10 Shark's Fin, 5 Pearl, 1 Aqua Gem at SeaBeastRaceNPC",
    Owned = function() return Items.Awake("Sea BeastV2") end,
    Check = function()
        if Items.Race() ~= "Sea Beast" then return "Sea Beast race only (puzzle at SeaBeastRaceNPC)" end
        return Items.InSea(3)
    end,
    Step = function(Item)
        local Steps = { { "Sea Artifact", 50 }, { "Coral", 25 }, { "Shark's Fin", 10 }, { "Pearl", 5 }, { "Aqua Gem", 1 } }
        local Progress = Items.Progress("Sea Beast V2") or 0
        local Need = Steps[Progress + 1]
        if not Need then return nil end
        local Plan = Items.Collect(Item, { Need })
        if Plan then return Plan.Stand and Plan or nil end
        if not Items.QuestPay(Item, 0, 0, { [Need[1]] = Need[2] }) then return nil end
        return Items.QuestTalk(Item, "SeaBeastRaceNPC", "Sea Beast V2", Progress + 1, ("Handing in %d %s"):format(Need[2], Need[1]))
    end,
})

-- Race V3 (Thalric บนเกาะ Gale, Lv. 4500, ต้องมี V2 ของเผ่าตัวเอง) - เริ่ม / รับพลังได้ ขั้นกลางทำเอง
Items.RaceV3 = {
    Human = { "Human V3", 1, 6, "Seek the five Heartroot Gems" },
    Fish = { "Fish V3", 1, 4, "Beat Morzareth" },
    Sky = { "Angel V3", 1, 2, "Beat Caltherion" },
    ["Sea Beast"] = { "Sea BeastV3", 1, 3, "Beat Ravthus in the dungeon" },
    Mink = { "MinkV3", 1, 3, "Hunt the beast, solve the puzzle, 10 Void Core" },
    Demon = { "Demon V3", 1, 2, "Endure the trial" },
}
Items.Add({
    Key = "RaceV3", Name = "Race V3", Group = "Race", Source = "Quest",
    Desc = "Thalric on Gale Island (Lv. 4500, race V2 first): starts your race's V3 and claims it at the end",
    Owned = function() return Items.Flag("IsRaceV3Client") and true or false end,
    Check = function()
        if Game.Level() < 4500 then return "Need Lv. 4500" end
        if not Items.RaceV3[Items.Race() or ""] then return "No V3 for this race" end
        return Items.InSea(3)
    end,
    Step = function(Item)
        local Info = Items.RaceV3[Items.Race()]
        local Progress = Items.Progress(Info[1]) or 0
        if Progress == 0 then return Items.QuestTalk(Item, "Thalric", Info[1], Info[2], "Starting " .. Info[1]) end
        if Progress >= Info[3] then return Items.QuestTalk(Item, "Thalric", Info[1], Info[3], "Claiming " .. Info[1]) end
        Items.Say(Item, ("%s step %d: %s"):format(Info[1], Progress, Info[4]))
        return nil
    end,
})

Items.Add({
    Key = "SaberV2", Name = "Saber V2", Group = "Sword", Source = "Quest",
    Desc = "SaberV2NPC (Unearthly Guardian): Kraken's Cache + 5 Aqua Gem",
    Owned = function() return Items.Awake("Saber V2") or Items.Awake("SaberV2") end,
    Check = function()
        if not Items.Has("Saber") then return "Need Saber first" end
        return Items.InSea(3)
    end,
    Step = function(Item)
        local Plan = Items.Collect(Item, { { "Kraken's Cache", 1 }, { "Aqua Gem", 5 } })
        if Plan then return Plan.Stand and Plan or nil end
        if not Items.QuestPay(Item, 0, 0, { ["Kraken's Cache"] = 1, ["Aqua Gem"] = 5 }) then return nil end
        return Items.Deliver(Item, "SaberV2NPC", nil, nil, "Handing Kraken's Cache + 5 Aqua Gem to SaberV2NPC")
    end,
})

Items.Add({
    Key = "BloodmoonTwins", Name = "Bloodmoon Twins", Group = "Sword", Source = "Quest",
    Desc = "Hell Sword + Ethereal: spirit / Medium tests and 100 Blood Moon monkeys, then $22,500,000 at the Medium",
    Owned = function() return Items.Has("Bloodmoon Twins") end,
    Check = function()
        if not (Items.Has("Hell Sword") and Items.Has("Ethereal")) then return "Need Hell Sword and Ethereal" end
        return Items.InSea(3)
    end,
    Step = function(Item)
        local Progress = Items.Progress("Bloodmoon Twins Quest") or 0
        if Progress == 0 then return Items.QuestTalk(Item, "BTQuest1", "Bloodmoon Twins Quest", 1, "Starting Bloodmoon Twins") end
        if Progress ~= 7 then
            Items.Say(Item, ("Bloodmoon Twins step %d - spirit / Medium tests and Blood Moon night by hand"):format(Progress))
            return nil
        end
        if not Items.QuestPay(Item, 22500000) then return nil end
        local Part = workspace:FindFirstChild("AllNPC") and workspace.AllNPC:FindFirstChild("BTQuest2")
        local _, Root = Game.Character()
        if Part and Root and (Root.Position - Part.Position).Magnitude < 12 and os.clock() - (Item.QuestAt or -1e9) > 8 then
            Item.QuestAt = os.clock()
            local Remote = Game.Remote("Functions", "EtcFunction")
            task.spawn(pcall, Remote.InvokeServer, Remote, "Buy Bloodmoon Twins", { Price = 22500000 })
        end
        Items.Say(Item, "Buying Bloodmoon Twins")
        return Part and { Stand = Part.Position + Vector3.new(0, 0, 5) } or nil
    end,
})

---- Item Finder: ดาบ / Accessory ทุกชิ้นที่เกมมีแหล่ง (SwordList / AccessoriesList + LootConfigs + CraftList) ----
--
-- แหล่ง = มอนเควส (ทะเลตามเลเวลเควส <2250 = 1, <4000 = 2, ที่เหลือ = 3) / บอส Rare-Summon (Second Sea) / บอสทะเล /
--         หีบ Sea King (SK_) - Hydra (HD_) / ที่เหลือ (บอสดันเจี้ยน T1-T5 ฯลฯ) = ตีเฉพาะตอนโผล่ในทะเลนี้
-- คราฟ = EtcFunction "SpecialShopGui" { GuiName = "CraftingUI2", CraftWith = NPC } แล้ว Functions.CraftSword /
--        CraftAccessory (ชื่อ, "CraftingUI2") (จาก LocalScript ของ CraftingUI2 วัดสด 2026-11-15)
-- ลำดับ: ของที่ได้ในทะเลนี้ก่อน (บอสยังไม่เกิด = ข้ามไปชิ้นอื่นก่อน) -> ไม่มีเลยค่อยย้ายทะเล
Items.SourceSea = {
    ["King Samurai [Lv. 3500]"] = 2, ["Expert Swordman [Lv. 3000]"] = 2, ["Ms. Mother [Lv. 7500]"] = 2, ["Dragon [Lv. 5000]"] = 2,
    ["Serpent_FirstSea"] = 1, ["Serpent_SecondSea"] = 2, ["Serpent_ThirdSea"] = 3,
    -- Abyssal Tyrant / Chaos Kraken = Third Sea events (ThirdSeaMonsterSpawnText, wiki), not Second Sea
    ["SeaDragon"] = 3, ["FuryTentacle"] = 3, ["Sea King"] = 2, ["Skull King_SecondSea"] = 2,
    ["Monster [Lv. 2500]"] = 1,
    ["ThirdSeaDragon"] = 3, ["Eldritch Crab"] = 3,
    -- Third Sea (วัดสด 2026-11-15): บอสโลก + หีบ Depth King ระดับ T1..T5 (True Muramasa 1/2/3/7.5/15%)
    ["Bushido Ape [Lv. 5000]"] = 3, ["Pteranodon [Lv. 12500]"] = 3, ["Chaos Crab [Lv. 10000]"] = 3,
    ["Ashen Talon [Lv. 10000]"] = 3, ["Craberno [Lv. 15000]"] = 3,
    T1 = 3, T2 = 3, T3 = 3, T4 = 3, T5 = 3,
    -- Halloween boss: its JackOLocation timer is a Third Sea marker (user 2026-12-10: Dreadbroom sat on "Withered Straw
    -- 0/1: drops from Jack o lantern (not here now)" in Sea 2 forever - no sea = no travel, no hop)
    ["Jack o lantern [Lv. 10000]"] = 3,
}
Items.SourceModel = {
    ["Serpent_FirstSea"] = "Serpent", ["Serpent_SecondSea"] = "Serpent", ["Serpent_ThirdSea"] = "Serpent",
    ["Sea King"] = "SeaKing", ["Skull King_SecondSea"] = "Skull King", ["Eldritch Crab"] = "ThirdSeaEldritch Crab",
}

function Items.Loot()
    return Game.Require(Chest:FindFirstChild("Assets") and Chest.Assets:FindFirstChild("Modules")
        and Chest.Assets.Modules:FindFirstChild("EntityLoot") and Chest.Assets.Modules.EntityLoot:FindFirstChild("LootConfigs")) or { }
end

function Items.QuestMobs()
    if Items.QuestMobCache then return Items.QuestMobCache end
    local Set = { }
    for _, Data in pairs(Game.Module("QuestManager") or { }) do
        if type(Data) == "table" and type(Data.Mob) == "string" and tonumber(Data.Level) and not Data.DailyQuest then
            Set[Data.Mob] = math.min(Set[Data.Mob] or math.huge, tonumber(Data.Level))
        end
    end
    Items.QuestMobCache = Set
    return Set
end

function Items.SeaOf(Mob)
    if Items.SourceSea[Mob] then return Items.SourceSea[Mob] end
    local Head = Mob:sub(1, 3)
    if Head == "HD_" or Head == "SK_" then return 2 end
    local Level = Items.QuestMobs()[Mob]
    if Level then return Level < 2250 and 1 or Level < 4000 and 2 or 3 end
    return nil
end

function Items.SourceLabel(Mob)
    local Head = Mob:sub(1, 3)
    if Head == "HD_" then return "Hydra chest" end
    if Head == "SK_" then return "Sea King chest" end
    if Mob:match("^T%d$") then return "Depth King chest " .. Mob end
    if Mob == "Monster [Lv. 2500]" then return "Orc Lord" end
    return Boss.Display(Items.SourceModel[Mob] or Mob)
end

-- มอน/บอสตัวนี้อยู่ในทะเลนี้ไหม (ทะเลไม่รู้ = ดูว่าโผล่อยู่ตอนนี้)
function Items.Present(Mob)
    local Model = Items.SourceModel[Mob] or Mob
    return Game.FindMob({ [Model] = true }) ~= nil or Boss.Exists(Model)
end

-- the game's loot tables never change while we play: one scan per item name (was 66 scans a second, up to 8ms each)
Items.SourceCache = { }
function Items.AllSources(Name)
    local Loot = Items.Loot()
    local Cached = Items.SourceCache[Name]
    if Cached and Cached.Loot == Loot then return table.clone(Cached.List) end
    local List = Items.AllSourcesScan(Name, Loot)
    Items.SourceCache[Name] = { Loot = Loot, List = List }
    return table.clone(List)
end

function Items.AllSourcesScan(Name, Loot)
    local List = { }
    for Mob, Drops in pairs(Loot or { }) do
        if type(Drops) == "table" then
            for _, Drop in pairs(Drops) do
                if type(Drop) == "table" and Drop.ItemName == Name then
                    table.insert(List, { Mob = Mob, Chance = tonumber(Drop.Chance) or 0, Sea = Items.SeaOf(Mob) })
                end
            end
        end
    end
    table.sort(List, function(A, B) return A.Chance > B.Chance end)
    return List
end

-- แผนตีแหล่งเดียว (ต้องอยู่ทะเลเดียวกันแล้ว) / Plan.Wait = เป้ายังไม่เกิด (รอได้ แต่หาอย่างอื่นทำก่อน)
-- Depth King (Third Sea): เกิดตามเวลาที่ workspace.Areas.DepthKingLocation (attr Text = ตัวนับของเซิร์ฟนี้)
-- ตายแล้วดรอปหีบ T1..T5 (tag ChestReward) -> ตีให้ตาย แล้วเก็บหีบ (Boss.IslandChest เดินชน)
Items.DepthName = "Depth King"
function Items.DepthKing(Item, Label)
    Items.WantChest, Items.WantDepth = os.clock(), os.clock()
    for _, Folder in ipairs(Boss.Folders()) do
        for _, Model in ipairs(Folder:GetChildren()) do
            if Model.Name:find(Items.DepthName, 1, true) and Game.MobRoot(Model) then
                Items.Say(Item, "Fighting Depth King - " .. Label)
                return { Target = Model, Sea = true }
            end
        end
    end
    if Items.DepthDead() then
        Items.Say(Item, Label .. " - Depth King is dead in this server")
        return { Wait = true }
    end
    local Area = workspace:FindFirstChild("Areas") and workspace.Areas:FindFirstChild("DepthKingLocation")
    local Text = Area and Area:GetAttribute("Text")
    Items.Say(Item, ("%s - Depth King spawns in %s"):format(Label, tostring(Text or "?")))
    local Left = Boss.TimerSeconds(Text)
    -- ใกล้เกิด (≤ 2 นาที) หรือขึ้นข้อความอื่น (ออกแล้ว) = ไปรอที่จุดเกิด / ยังนาน = รอแบบ Wait (ให้ Items ทำอย่างอื่น / ย้ายเซิร์ฟ)
    if Area and (not Left or Left <= 120) then return { Stand = Area.Position + Vector3.new(0, 60, 0) } end
    return { Wait = true }
end

-- Depth King dead = his chest Map.T1..T5 is in the cave (Boss.Hops.DepthDead). The cave board counts from the spawn,
-- not from the death (measured 2026-11-29: the hub left a just-spawned king because the board was counting)
function Items.DepthDead()
    return Boss.Hops.DepthDead()
end

function Items.DepthSoon()
    if Items.DepthDead() then return false end
    local Area = workspace:FindFirstChild("Areas") and workspace.Areas:FindFirstChild("DepthKingLocation")
    local Left = Area and Boss.TimerSeconds(Area:GetAttribute("Text"))
    return Area ~= nil and (not Left or Left <= Items.Within() * 60)
end

function Items.FromSource(Item, Source, Label)
    local Mob, Head = Source.Mob, Source.Mob:sub(1, 3)
    if Mob:match("^T%d$") then return Items.DepthKing(Item, Label) end
    if Head == "HD_" or Head == "SK_" then
        local Keys = Head == "HD_" and { HydraSeaKing = true } or { SeaKing = true }
        Items.WantChest = os.clock()
        local Plan = Items.HuntSea(Item, Keys, Label, nil)
        if Plan and not Plan.Target then Plan.Wait = true end
        return Plan
    end
    for _, Quest in ipairs(Game.QuestList()) do
        if Quest.Mob == Mob then
            Items.Say(Item, Label)
            return { Mobs = { [Mob] = true }, Npc = Quest.Npc }
        end
    end
    local Model = Items.SourceModel[Mob] or Mob
    if Model == "SeaKing" or Model == "HydraSeaKing" then
        local Plan = Items.HuntSea(Item, { [Model] = true }, Label, nil)
        if Plan and not Plan.Target then Plan.Wait = true end
        return Plan
    end
    local Present = Items.Present(Mob)
    -- Orc Lord (Monster [Lv. 2500]) = ใช้ Twilight's Orb (Shadow Master ดรอป) เรียกที่ NPC SummonOrcLord (First Sea)
    if Model == "Monster [Lv. 2500]" and not Present then
        if Items.Count("Twilight's Orb") < 1 then return Items.Obtain(Item, "Twilight's Orb", Label .. " - Twilight's Orb") end
        Items.Say(Item, "Summoning Orc Lord")
        return Items.Talk("SummonOrcLord", true, 30)
    end
    local Plan = Items.Kill(Item, Model, Label)
    if Plan and not Present and not Boss.Summons[Model] then Plan.Wait = true end
    return Plan
end

function Items.Travel(Item, Index)
    if Index == 3 and not Sea.HasThirdSea() then
        Items.Say(Item, "Needs Third Sea (Auto Sea 3)")
        return nil
    end
    Items.TravelSea, Items.TravelAt = Index, os.clock()
    if not Sea.AutoAllow(Index) then return nil end
    if Sea.Go(Index, 60) then Items.Say(Item, "Traveling to " .. Sea.Names[Index]) end
    return nil
end

-- ของ 1 ชิ้นจากดรอป: แหล่งในทะเลนี้ก่อน / Travel = ไม่มีในทะเลนี้ย้ายไปทะเลที่มี (คืน Far = ทะเลที่ต้องไป)
-- every mob of this sea that drops the item, fought as one rotation: kill what is alive, then warp to the spawn
-- fought longest ago (Farm.Chase -> Farm.RotateSpot). user 2026-12-07 "check every source, don't farm one spot"
-- (Shark's Fin: three droppers on one island); user 2026-12-09: across islands too (Samurai's Badage = Kappa /
-- Violet Samurai / Kitsune Samurai on three Japan islands + King Samurai, all 5%, used to farm Kappa alone).
-- Sources under half the best chance stay out (a 1% dropper would only slow the round down); bosses with a known
-- spawn ride along when there is at least one quest mob, a lone boss keeps its own wait / hop logic
Items.RotateRatio = 0.5
function Items.MobGroup(Sources, Here)
    local ByMob, List, Best = { }, { }, 0
    for _, Quest in ipairs(Game.QuestList()) do
        if type(Quest.Mob) == "string" then ByMob[Quest.Mob] = Quest end
    end
    for _, Source in ipairs(Sources) do
        local Mob = Source.Mob
        local Model = Items.SourceModel[Mob] or Mob
        local Quest = ByMob[Mob]
        local Special = Mob:match("^T%d$") or Mob:sub(1, 3) == "HD_" or Mob:sub(1, 3) == "SK_"
            or Model == "SeaKing" or Model == "HydraSeaKing" or Model == "Monster [Lv. 2500]"
        local Local = Source.Sea == Here or Items.Present(Mob)
        if Local and not Special and (Quest or Game.Spawns[Model]) then
            table.insert(List, { Source = Source, Model = Model, Quest = Quest })
            if Quest then Best = math.max(Best, Source.Chance) end
        end
    end
    if Best <= 0 then return nil end
    local Group = { Mobs = { }, Names = { }, Total = 0 }
    local Top = -1
    for _, Each in ipairs(List) do
        local Chance = Each.Source.Chance
        if Chance >= Best * Items.RotateRatio and not Group.Mobs[Each.Model] then
            Group.Mobs[Each.Model], Group.Total = true, Group.Total + Chance
            table.insert(Group.Names, ("%s %s%%"):format(Items.SourceLabel(Each.Source.Mob), tostring(Chance)))
            if Each.Quest and Chance > Top then Group.Npc, Top = Each.Quest.Npc, Chance end
        end
    end
    return Group
end

function Items.Obtain(Item, Name, Label, Travel)
    local Here, Far, Waiting, Local, Ahead, Roam = Sea.Current(), nil, nil, nil, nil, nil
    local Sources = Items.AllSources(Name)
    local Group = Items.MobGroup(Sources, Here)
    for _, Source in ipairs(Sources) do
        -- droppers here = one rotation over all of them (first one reached in chance order stands for them)
        if Group and Group.Mobs[Items.SourceModel[Source.Mob] or Source.Mob] then
            Items.Say(Item, ("%s: %s"):format(Label, table.concat(Group.Names, ", ")))
            return { Mobs = Group.Mobs, Npc = Group.Npc, Rotate = next(Group.Mobs, (next(Group.Mobs))) ~= nil }
        end
        -- บอสที่อยู่ในเซิร์ฟนี้ตอนนี้ = ตีได้เลย แม้ตารางทะเลจะบอกทะเลอื่น (Chaos Kraken / Abyssal Tyrant มีทั้งทะเล 2 และ 3)
        if Source.Sea == Here or Items.Present(Source.Mob) then
            local Text = ("%s: %s (%s%%)"):format(Label, Items.SourceLabel(Source.Mob), tostring(Source.Chance))
            local Plan = Items.FromSource(Item, Source, Text)
            if Plan and not Plan.Wait then return Plan end
            Waiting, Local = Waiting or Plan, Local or Source
            if Plan then
                Ahead = Ahead or { }
                table.insert(Ahead, ("%s %s%%"):format(Items.SourceLabel(Source.Mob), tostring(Source.Chance)))
                if Plan.Mobs and not (Plan.Stand or Plan.Target or Plan.Find) then
                    Roam = Roam or { }
                    for Mob in pairs(Plan.Mobs) do Roam[Mob] = true end
                end
            end
        elseif Source.Sea and not Far then
            Far = Source.Sea
        end
    end
    -- no drop source can be farmed right now (boss not up / other sea) = try crafting it before waiting or travelling
    local Data = (Game.Module("MaterialList") or { })[Name]
    local Recipe = type(Data) == "table" and Data.CraftList
    if type(Recipe) == "table" and Recipe.CraftWith and Name ~= Items.Crafting then
        Items.Crafting = Name
        local Ok, Plan = pcall(Items.Craft, Item, Name, Recipe, "Material", Travel and #Sources == 0)
        Items.Crafting = nil
        if Ok and Plan then return Plan end
        if Ok and #Sources == 0 then Items.Say(Item, ("%s: craft at %s (not in this sea)"):format(Label, Recipe.CraftWith)) return nil end
    end
    if Waiting then
        -- every source we wait on here, not only the first (whichever spawns first gets fought)
        if Ahead and #Ahead > 1 then Items.Say(Item, ("%s: waiting for %s"):format(Label, table.concat(Ahead, ", "))) end
        -- user 2026-12-07: several bosses drop it = after a kill, warp round all their spawns (Game.Spawns, the same
        -- points Auto Farm uses) instead of parking at the first one; bosses only spawn near a player, and
        -- Farm.Chase -> Farm.RotateSpot visits each spawn for Farm.SpotWait seconds, longest-unseen first
        if Roam and next(Roam, next(Roam)) and Waiting.Mobs and not (Waiting.Stand or Waiting.Target or Waiting.Find) then
            local Merged = { }
            for Key, Value in pairs(Waiting) do Merged[Key] = Value end
            Merged.Mobs = Roam
            return Merged
        end
        return Waiting
    end
    -- dungeon-only materials (Fragment / Obsidian / Void Core) = run that sea's dungeon (user 2026-12-06)
    local DungeonSea = #Sources == 0 and Items.DungeonSea[Name]
    if DungeonSea and Items.DungeonPlan and (Travel or DungeonSea == Here) then
        local Plan = Items.DungeonPlan(Item, Name, Label)
        if Plan then return Plan end
    end
    if Travel and Far then return Items.Travel(Item, Far) end
    if Local then
        Items.WaitAt = os.clock()
        Items.Say(Item, ("%s: waiting for %s"):format(Label, Items.SourceLabel(Local.Mob)))
    elseif #Sources == 0 then
        Items.Say(Item, Label .. ": no drop source")
    elseif Far then
        Items.Say(Item, ("%s: drops in %s"):format(Label, Sea.Names[Far]))
    else
        Items.Say(Item, ("%s: drops from %s (not here now)"):format(Label, Items.SourceLabel(Sources[1].Mob)))
    end
    return nil
end

-- MaterialList InfoTH: Fragment = ดันเจี้ยนโลกหนึ่ง / Obsidian = โลกสอง / Void Core = โลกสาม
Items.DungeonSea = { Fragment = 1, Obsidian = 2, ["Void Core"] = 3 }

function Items.Count(Name)
    local Count = Boss.MaterialCount(Name)
    if Count > 0 then return Count end
    return tonumber(Game.Stat(Name)) or 0
end

-- คราฟ: หาวัตถุดิบให้ครบ (ดรอป) แล้วไปคราฟที่ NPC / NPC ไม่อยู่ทะเลนี้ = nil
-- วัตถุดิบคราฟ (MaterialList[ชื่อ].CraftList เช่น Rotten Handle ที่ Undead Carpenter) = CraftMaterial(ชื่อ, "CraftingUI2", จำนวน)
Items.CraftRemote = { Accessory = "CraftAccessory", Material = "CraftMaterial" }
-- craft NPCs that are not in every sea (wiki: Broomhilda = Third Sea, Halloween Island)
Items.CraftSea = { Broomhilda = 3 }
function Items.Craft(Item, Name, Recipe, Kind, Travel)
    local AllNPC = workspace:FindFirstChild("AllNPC")
    local Part = AllNPC and AllNPC:FindFirstChild(Recipe.CraftWith or "")
    local Here = Part and Part:IsA("BasePart")
    -- user 2026-11-29: NPC in another sea = still farm the materials that drop here (Dreadbroom: Skull King in Sea 2)
    local Materials = { }
    for Material in pairs(Recipe.MaterialNeed or { }) do table.insert(Materials, Material) end
    table.sort(Materials)
    for _, Material in ipairs(Materials) do Items.Need(Item, Material, Items.Count(Material), Recipe.MaterialNeed[Material]) end
    local Missing = false
    for _, Material in ipairs(Materials) do
        local Need = Recipe.MaterialNeed[Material]
        local Have = Items.Count(Material)
        if Have < Need then
            Missing = true
            local Plan = Items.Obtain(Item, Material, ("%s %d/%d"):format(Material, Have, Need), Travel)
            if Plan or Here then return Plan end
        end
    end
    if not Here then
        if Missing then return nil end
        local Where = Items.CraftSea[Recipe.CraftWith]
        if Where and Travel then return Items.Travel(Item, Where) end
        Items.Say(Item, ("Materials ready - craft at %s%s"):format(tostring(Recipe.CraftWith),
            Where and (" (" .. Sea.Names[Where] .. ")") or " (not in this sea)"))
        return nil
    end
    Items.Say(Item, ("Crafting %s at %s"):format(Items.Display[Name] or Name, Recipe.CraftWith))
    local _, Root = Game.Character()
    if Root and (Root.Position - Part.Position).Magnitude < 12 and os.clock() - (Items.CraftAt or -1e9) > 15 then
        Items.CraftAt = os.clock()
        task.spawn(function()
            local Etc = Game.Remote("Functions", "EtcFunction")
            local Craft = Game.Remote("Functions", Items.CraftRemote[Kind] or "CraftSword")
            if not (Etc and Craft) then return end
            pcall(Etc.InvokeServer, Etc, "SpecialShopGui", { GuiName = "CraftingUI2", CraftWith = Recipe.CraftWith })
            task.wait(1)
            if Kind == "Material" then
                pcall(Craft.InvokeServer, Craft, Name, "CraftingUI2", 1)
            else
                pcall(Craft.InvokeServer, Craft, Name, "CraftingUI2")
            end
            task.wait(0.5)
            local Gui = LocalPlayer.PlayerGui:FindFirstChild("CraftingUI2")
            if Gui then Gui:Destroy() end
        end)
    end
    return { Stand = Part.Position }
end

-- รายการของที่หาได้ (มีดรอปหรือสูตรคราฟ) -> เพิ่มเป็น Item ให้เลือกในหน้าต่าง Items (Key = "Sword:<ชื่อ>")
-- ไม่รวมหมัด (SwordList มีหมัดปนอยู่ = มีช่อง FightingStyle) / ชื่อซ้ำกับสายเควส (Muramasa) = ใช้สายเควส
Items.Kinds = {
    Sword = { Module = "SwordList", Folder = "Inventory" },
    Accessory = { Module = "AccessoriesList", Folder = "Accessories" },
}
Items.Ranks = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythical = 6, Exotic = 7, Limited = 8 }

function Items.Owns(Kind, Name)
    local Folder = LocalPlayer:FindFirstChild(Items.Kinds[Kind].Folder)
    return Folder and Folder:FindFirstChild(Name) ~= nil or false
end

-- รูปของจากข้อมูลเกม (SwordList / AccessoriesList .Image)
function Items.ImageOf(Name)
    for _, Module in ipairs({ "SwordList", "AccessoriesList" }) do
        local Data = (Game.Module(Module) or { })[Name]
        if type(Data) == "table" and type(Data.Image) == "string" then return Data.Image end
    end
    return nil
end

function Items.TierOf(Name)
    for _, Module in ipairs({ "SwordList", "AccessoriesList" }) do
        local Data = (Game.Module(Module) or { })[Name]
        if type(Data) == "table" and type(Data.Tier) == "string" then return Data.Tier end
    end
    return nil
end

-- แหล่งที่โชว์บนการ์ด: คราฟ = NPC / ดรอป = แหล่งที่โอกาสสูงสุด
function Items.SourceText(Name, Recipe)
    if Recipe then return "Craft · " .. tostring(Recipe.CraftWith) end
    local Best = Items.AllSources(Name)[1]
    if not Best then return "" end
    return ("%s · %s%%"):format(Items.SourceLabel(Best.Mob), tostring(Best.Chance))
end

function Items.GetEntry(Item, Travel)
    local Plan = Item.Recipe and Items.Craft(Item, Item.Art, Item.Recipe, Item.Kind, Travel) or nil
    if Plan then return Plan end
    -- Craft already said what it waits for (material source / NPC sea)
    if Item.Recipe and #Items.AllSources(Item.Art) == 0 then return nil end
    return Items.Obtain(Item, Item.Art, Item.Name, Travel)
end

function Items.BuildFinder()
    if Items.FinderBuilt then return end
    local Loot = Items.Loot()
    local Dropped = { }
    for _, Drops in pairs(Loot) do
        if type(Drops) == "table" then
            for _, Drop in pairs(Drops) do
                if type(Drop) == "table" and type(Drop.ItemName) == "string" then Dropped[Drop.ItemName] = true end
            end
        end
    end
    if next(Dropped) == nil then return end
    local Taken = { }
    for _, Item in ipairs(Items.List) do Taken[Item.Name] = true end
    for Kind, Info in pairs(Items.Kinds) do
        for Name, Data in pairs(Game.Module(Info.Module) or { }) do
            if type(Data) == "table" and Data.Tier and Data.FightingStyle == nil and Name ~= "None" then
                local Recipe = type(Data.CraftList) == "table" and Data.CraftList or nil
                local Label = Items.Display[Name] or Name
                if (Recipe or Dropped[Name]) and not Taken[Label] then
                    Items.Add({
                        Key = Kind .. ":" .. Name, Name = Label, Group = Kind, Kind = Kind, Finder = true,
                        Art = Name, Tier = Data.Tier, Recipe = Recipe, Source = Items.SourceText(Name, Recipe),
                        Owned = function() return Items.Owns(Kind, Name) end,
                        Step = Items.GetEntry,
                    })
                end
            end
        end
    end
    Items.FinderBuilt = true

    -- ค่าเก่า (ปุ่มแยกแต่ละสาย / ช่องเลือก Finder) -> รายการเลือกใหม่
    local Old = Config()
    local Picks, Moved = Items.Picks(), false
    for Key, On in pairs(type(Old.ItemQuests) == "table" and Old.ItemQuests or { }) do
        if On == true and Items.ByKey[Key] and not table.find(Picks, Key) then table.insert(Picks, Key) Moved = true end
    end
    for Kind, Field in pairs({ Sword = "FindSword", Accessory = "FindAccessory" }) do
        for _, Label in ipairs(type(Old[Field]) == "table" and Old[Field] or { }) do
            for _, Item in ipairs(Items.List) do
                if Item.Kind == Kind and Item.Name == Label and not table.find(Picks, Item.Key) then table.insert(Picks, Item.Key) Moved = true end
            end
        end
    end
    if Old.ItemQuests or Old.FindSword or Old.FindAccessory then
        if Moved then Old.ItemAuto = true end
        Old.ItemQuests, Old.FindSword, Old.FindAccessory = nil, nil, nil
        SaveConfiguration()
    end
end

-- รูป/ระดับของสายเควส (ใช้รูปของชิ้นหลัก)
Items.ArtOf = {
    Muramasa = "Muramasa", MuramasaV2 = "Muramasa", Kioru = "Kioru", NightBladeV2 = "Night Blade",
    AethyaIBladeV2 = "Phoenix Blade", ATKV2 = "Authentic Triple Katana",
    BuyDarkLeg = "DarkLeg", BuyCyborg = "Cyborg", BuyDragonClaw = "DragonClaw", BuyElectro = "Electro", BuyWaterStyle = "WaterStyle",
    DarkLegV2 = "DarkLeg", CyborgV2 = "Cyborg", DragonClawV2 = "DragonClaw", ElectroV2 = "Electro", WaterStyleV2 = "WaterStyle",
    DarkLegV3 = "DarkLeg", CyborgV3 = "Cyborg", DragonClawV3 = "DragonClaw", ElectroV3 = "Electro",
}
for _, Item in ipairs(Items.List) do
    if not Item.Finder then
        Item.Art = Item.Art or Items.ArtOf[Item.Key]
        Item.Source = Item.Source or (Item.Key:sub(1, 3) == "Buy" and "Shop" or "Quest")
    end
end

---- Auto Dungeon ----
--
-- วัดสด 2026-11-15 (Sea 2 Lavahold Prison): ยืนบนแท่น workspace.Dungeon (BillboardGui "1/6 (ชื่อ) | 13s") -> นับถอยหลังจบ
-- = เข้าดัน (เซิร์ฟเดิม ห้องที่ ~19948, 15911, 19955) / มีคนเล่นอยู่ = "Dungeon in progress" รอจนจบ
-- ในดัน: Character attr InDungeon / มอน workspace.MOB / ReplicatedStorage attr DungeonFloor 1-5 -> 6 = จบ
-- (DungeonClearUI โชว์เวลา + รางวัล แล้วส่งกลับข้างแท่น) / ตาย = ออกจากดัน
-- ยืนรอบเป้า 8 studs (Orbit) โดน ~250 ดาเมจ/วิ / ลอยเหนือหัวเป้า 15-35 studs ไม่โดนเลย (มอนตีถึงแค่ใกล้ตัว)
-- Firelord (floor 4) ยิงไกลได้ >2,700 studs; Auto Dodge ถอยเมื่อสกิลเริ่ม
-- ตายที่ floor 5 (วัดสด 4/5 รอบ): ระลอกบอส (Volcanus / Lightbane / Darkbane + Gunner 5) ยิงไกล ~2k/วิ ->
-- ตัวที่ไม่ได้อยู่ใต้เราใช้สกิลไกล (Shadowbane DoT 598 ถี่ๆ / Lightbane ~5k/วิ) = ตีบอสก่อนเสมอ /
-- รอบที่รอด = เข้าระลอกบอสตอนเลือดเต็ม -> เหลือมอนตัวสุดท้าย (ระลอกถัดไปเกิดตอนมันตาย) = ลอยเหนือหัวพักจน
-- เลือด >= 90% (ไม่โดนตีระหว่างพัก ไม่งั้นฆ่าเลย)
-- ชื่อดันต่อทะเล (GateWorld / MapFrame ของเกม) / Sea 3 โหวตความยากตอนประตูนับถอยหลัง (ชื่อห้องตาม Spectrum)
-- จำนวนเคลียร์ต่อทะเล = MainGui ProfilePage 1stDungeon/2ndDungeon/3rdDungeon.DataText (ข้อมูลเกม)
-- Race V3 = SkillAction:InvokeServer("RC") (MobileMove.LocalScript ActivateRaceV3, คูลดาวน์ 60 วิ, มีเมื่อ _G.IsRaceV3Client)
local Dungeon = {
    Clears = 0, Runs = 0, Deaths = 0, Retreats = 0, RestMax = 40, HitWindow = 45, LowMin = 0.15, LowMax = 0.45, HurryPerFloor = 150, RestMinLeft = 300, SafeMax = 180,
    Names = { "Forgotten Prison", "Lavahold Prison", "The Warden's Domain" },
    Difficulties = { "Easy", "Normal", "Hard" },
    Rooms = { Easy = "The Warden's Domain", Normal = "Thunder Ruins", Hard = "Crustacean Cataclysm" },
    ProfileRows = { "1stDungeon", "2ndDungeon", "3rdDungeon" },
    BusyHopLeft = 120, RaceCooldown = 60, KiteRadius = 300, KiteHeight = 0, AboveMob = 20, AboveBoss = 35, SpinMob = { Radius = 20, Speed = 4, TiltRate = 0.37, TiltMax = math.rad(75) }, SpinBoss = { Radius = 32, Speed = 3, TiltRate = 0.37, TiltMax = math.rad(75) }, SideDistance = 30, KenEngage = 3, BigHit = 0.04, TradeMinDealt = 0.05, FinishMargin = 0.05,
    DodgeFor = 3, DodgeQuiet = 1.5, FightMin = 3, CriticalHp = 0.2, CriticalResume = 0.35,
}

-- user 2026-12-07: no Safe Mode sliders, thresholds are automatic. Measured with the old fixed 65% / 90%: 43 retreats
-- and up to 150 s rests per run, floor 4 alone took 394 s, the 15 min timer ran out on floor 5.
-- Low = twice the biggest single hit of the last 45 s (one more such hit must not kill us), 15-45%; the time left
-- per remaining floor under HurryPerFloor = fight harder (only one big hit of margin).
function Dungeon.BiggestHit()
    local Best, Now = 0, os.clock()
    for _, Hit in ipairs(Dungeon.HitLog or { }) do
        if Now - Hit[1] <= Dungeon.HitWindow then Best = math.max(Best, Hit[2]) end
    end
    return Best
end
function Dungeon.Hurry()
    local Left = Dungeon.TimeLeft()
    local Floor = math.clamp(tonumber(ReplicatedStorage:GetAttribute("DungeonFloor")) or 1, 1, 5)
    return Left ~= nil and Left / (6 - Floor) < Dungeon.HurryPerFloor
end
function Dungeon.LowHp()
    local Hit = Dungeon.BiggestHit()
    if Hit <= 0 then return Dungeon.LowMin end
    if Dungeon.Hurry() then return math.clamp(Hit * 1.2, 0.08, Dungeon.LowMax) end
    return math.clamp(Hit * 2 + 0.05, Dungeon.LowMin, Dungeon.LowMax)
end
function Dungeon.ResumeHp()
    return math.min(Dungeon.LowHp() + 0.3, 0.75)
end

-- จำนวนเคลียร์ของบัญชีต่อทะเล (หน้าโปรไฟล์ของเกม)
function Dungeon.ProfileClears(Index)
    local Ok, Value = pcall(function()
        local Row = LocalPlayer.PlayerGui.MainGui.StarterFrame.StatsFrame.ProfilePage.ScrollingFrame[Dungeon.ProfileRows[Index]]
        return Row.DataText.Text
    end)
    return Ok and tostring(Value) or "-"
end

function Dungeon.RaceV3Ready()
    local Env = getrenv and getrenv()._G
    if not (Env and Env.IsRaceV3Client) then return false end
    if Env.Cooldowns and Env.Cooldowns.RACEAWAKEN then return false end
    return os.clock() - (Dungeon.RaceAt or -1e9) >= Dungeon.RaceCooldown
end
function Dungeon.UseRaceV3()
    if not (Config().DungeonRaceV3 ~= false and Dungeon.RaceV3Ready()) then return false end
    local Remote = Game.Remote("Functions", "SkillAction")
    if not Remote then return false end
    Dungeon.RaceAt = os.clock()
    task.spawn(function() pcall(function() Remote:InvokeServer("RC") end) end)
    Library:Notify("Valkyrie Hub", "Auto Dungeon: low health - Race V3 awakened", 4)
    return true
end

function Dungeon.Pad()
    local Pad = workspace:FindFirstChild("Dungeon")
    return Pad and Pad:IsA("BasePart") and Pad:FindFirstChildOfClass("BillboardGui") and Pad or nil
end

function Dungeon.Inside()
    local Character = LocalPlayer.Character
    return Character and Character:GetAttribute("InDungeon") == true or false
end

function Dungeon.PadText()
    local Pad = Dungeon.Pad()
    local Gui = Pad and Pad:FindFirstChildOfClass("BillboardGui")
    local Label = Gui and Gui:FindFirstChild("TextLabel")
    local Time = Gui and Gui:FindFirstChild("Time")
    return Label and Label.Text or "", Time and Time.Text or ""
end

-- user 2026-11-29: มอนก่อน (ตัวใกล้สุด) บอส (attr Boss จาก CreateEnemy) ทีหลังเมื่อมอนหมด / นับตัวที่ยังไม่ตาย
function Dungeon.Target(From)
    local Folder = workspace:FindFirstChild("MOB")
    if not Folder then return nil, 0 end
    local Best, BestDistance, BestBoss, Count
    Count = 0
    for _, Model in ipairs(Folder:GetChildren()) do
        local Root = Game.MobRoot(Model)
        if Root then
            Count = Count + 1
            local Boss = Model:GetAttribute("Boss") ~= nil
            local Distance = (Root.Position - From).Magnitude
            if not Best or (not Boss and BestBoss) or (Boss == BestBoss and Distance < BestDistance) then
                Best, BestDistance, BestBoss = Model, Distance, Boss
            end
        end
    end
    -- Gather Mobs / Switch Target on dungeon waves too (bosses stay one target)
    if Best and not BestBoss and (Config().GatherMobs or Config().SwitchTarget) then
        local Names = { }
        for _, Model in ipairs(Folder:GetChildren()) do
            if Model:GetAttribute("Boss") == nil and Game.MobRoot(Model) then Names[Model.Name] = true end
        end
        local Pick = Farm.PickPack(Names, From, { Folder })
        if Pick then
            Dungeon.Picked = Pick
            return Pick, Count
        end
    end
    -- keep the current one until it dies (the dodge moves us 200 away = "nearest" flips every swing)
    -- own memory: Farm.Step clears Farm.Target before every Plan.Find
    local Current = Dungeon.Picked
    if Best and Current and Current ~= Best and Current.Parent == Folder and Game.MobRoot(Current)
        and (Current:GetAttribute("Boss") ~= nil) == BestBoss then
        return Current, Count
    end
    Dungeon.Picked = Best
    return Best, Count
end

-- เวลาที่เหลือ (วิ) จาก DungeonUI TIMER "mm:ss"
function Dungeon.TimeLeft()
    local Gui = LocalPlayer.PlayerGui:FindFirstChild("DungeonUI")
    local Frame = Gui and Gui:FindFirstChild("TimeFrame", true)
    local Label = Frame and Frame:FindFirstChild("TextLabel")
    local Minutes, Seconds = tostring(Label and Label.Text or ""):match("(%d+):(%d+)")
    return Minutes and tonumber(Minutes) * 60 + tonumber(Seconds) or nil
end

function Dungeon.Ready(Character, Humanoid)
    if Dungeon.Hurry() then return true end
    return Humanoid.Health / math.max(Humanoid.MaxHealth, 1) >= Dungeon.ResumeHp()
end

-- Plan.Find ของ Farm (ทุก 0.2 วิ): nil = ค้างตำแหน่ง (พัก / ห้องว่าง)
-- trade on the current boss while fighting: boss HP fraction dealt per own HP fraction lost (Dungeon.Trade)
function Dungeon.TrackTrade(Target, Humanoid)
    local Mob = Target and Target:FindFirstChildOfClass("Humanoid")
    local T = Dungeon.Trade
    if not (Mob and Humanoid and Target:GetAttribute("Boss") ~= nil) then return end
    if not T or T.Model ~= Target then
        T = { Model = Target, Dealt = 0, Lost = 0 }
        Dungeon.Trade = T
    end
    local BossNow, MeNow = Mob.Health / math.max(Mob.MaxHealth, 1), Humanoid.Health / math.max(Humanoid.MaxHealth, 1)
    if not Dungeon.Safing and T.Boss and T.Me then
        T.Dealt = T.Dealt + math.max(T.Boss - BossNow, 0)
        T.Lost = T.Lost + math.max(T.Me - MeNow, 0)
    end
    T.Boss, T.Me = BossNow, MeNow
end
function Dungeon.CanFinish(Target, Ratio)
    local T = Dungeon.Trade
    if not (T and T.Model == Target and T.Boss and T.Dealt >= Dungeon.TradeMinDealt) then return false end
    local Need = T.Boss * math.max(T.Lost, 0.01) / T.Dealt
    return Need <= Ratio - Dungeon.FinishMargin
end

function Dungeon.Find(From)
    local Target, Count = Dungeon.Target(From)
    local Floor = ReplicatedStorage:GetAttribute("DungeonFloor")
    -- ชั้นใหม่ / ระลอกใหม่ (floor 5 มีหลายระลอก) = พักได้อีกครั้ง
    if Dungeon.RestFloor ~= Floor or Count > 1 then
        Dungeon.RestFloor, Dungeon.RestSince, Dungeon.RestDone = Floor, nil, false
    end
    local Character = LocalPlayer.Character
    local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
    pcall(Dungeon.TrackTrade, Target, Humanoid)
    if Config().DungeonSafeMode and Humanoid and Humanoid.Health > 0 then
        local Ratio = Humanoid.Health / math.max(Humanoid.MaxHealth, 1)
        if Dungeon.SafeFloor ~= Floor then Dungeon.SafeFloor, Dungeon.SafeBlockedUntil = Floor, nil end
        -- ถอยอยู่ + เลือดถึงเกณฑ์กลับ = กลับไปสู้ (เดิมเช็คแค่ตอนไม่ได้ถอย = ไม่เคยกลับ ค้างจนครบ SafeMax)
        -- user 2026-12-06: don't dodge the whole time, hit whenever possible = short dodge (DodgeFor) then back to the
        -- fight once nothing hit us for DodgeQuiet s; only under CriticalHp wait for CriticalResume. Measured before:
        -- 60 s regen to 90% per 6 s of fighting = boss 3%/cycle, dungeon timer ran out
        local Now = os.clock()
        local Quiet = Now - (Dungeon.BigHitAt or -1e9) >= Dungeon.DodgeQuiet
        local Critical = Ratio < Dungeon.CriticalHp or (Dungeon.Critical and Ratio < Dungeon.CriticalResume)
        if Dungeon.Safing then Dungeon.Critical = Critical end
        -- quick return into a boss only with Ken charges to soak its big hits (Dungeon.KenEngage)
        local KenOpen, Charges = Dodge.KenState()
        local IsBoss = Target and Target:GetAttribute("Boss") ~= nil
        local KenReady = not IsBoss or (Charges or 8) >= Dungeon.KenEngage
        local Commit = Dungeon.CanFinish(Target, Ratio)
        if Dungeon.Safing and (Ratio >= Dungeon.ResumeHp() or Commit
            or (not Critical and Quiet and KenReady and Now - (Dungeon.SafeSince or Now) >= Dungeon.DodgeFor)) then
            -- open Ken BEFORE going back in (died 2026-12-06: 8 charges saved, Ken still closed, 19% hit on arrival)
            if IsBoss and KenOpen == false and (Charges or 0) > 0 and Now - (Dungeon.KenWaitSince or Now) < 2 then
                Dungeon.KenWaitSince = Dungeon.KenWaitSince or Now
                Dodge.KenWarn(3)
                pcall(Dodge.KenStep)
            else
                Dungeon.Safing, Dungeon.SafeSince, Dungeon.SafePosition, Dungeon.Critical = false, nil, nil, nil
                Dungeon.FightSince, Dungeon.KenWaitSince = Now, nil
                if Farm.Plan then Farm.Plan.SafePosition = nil end
                Farm.HoldAt = nil
            end
        end
        -- เลือดต่ำ + เพิ่งโดนตี (หลังตีไปแล้วอย่างน้อย FightMin วิ): Race V3 พร้อม = ปลุกแล้วสู้ต่อ / ไม่มี = หลบสั้นๆ
        local Low = not Dungeon.Safing and Ratio <= Dungeon.LowHp() and Now >= (Dungeon.SafeBlockedUntil or 0)
            and (Ratio < Dungeon.CriticalHp or (Now - (Dungeon.FightSince or -1e9) >= Dungeon.FightMin
                and Now - (Dungeon.HitAt or -1e9) < 0.6))
        if Low and Dungeon.UseRaceV3() then Low = false end
        -- enough HP left to finish this boss at the trade measured so far = no retreat (healing barely works vs
        -- Magma Warden: 149 s on the ring = +0.1%/s net)
        if Low and Commit then Low = false end
        if Dungeon.Safing or Low then
            local StartingSafe = not Dungeon.Safing
            if StartingSafe then Dungeon.Retreats = Dungeon.Retreats + 1 end
            Dungeon.Safing = true
            Dungeon.SafeSince = Dungeon.SafeSince or os.clock()
            local _, Root = Game.Character()
            -- user 2026-12-06: running far is useless (Bomb Warden / Gunner still hit at 9k studs, died twice on floor 2
            -- Third Sea) = keep moving around the fight instead: Farm.Move circles SafePosition (Plan.Kite) every frame
            -- ring centre follows the mob we fight (Spectrum: ring ~300 around the mobs, level with them)
            local Around = Target and Game.MobRoot(Target)
            if Around then
                Dungeon.SafePosition = Around.Position + Vector3.new(0, Dungeon.KiteHeight, 0)
            elseif StartingSafe and Root then
                Dungeon.SafePosition = Root.Position
            end
            if Farm.Plan then Farm.Plan.SafePosition, Farm.Plan.Kite = Dungeon.SafePosition, Dungeon.KiteRadius end
            Dungeon.Resting = false
            Dodge.Ken.Save = Dungeon.KenWaitSince == nil
            if os.clock() - Dungeon.SafeSince >= Dungeon.SafeMax then
                local Set = Library.SetFlags and Library.SetFlags["KLAutoDungeon"]
                if Set then pcall(Set, false) end
                Config().AutoDungeon = false
                SaveConfiguration()
                Dungeon.Safing = false
                Library:Notify("Valkyrie Hub", "Dungeon Safe Mode: health did not recover; Auto Dungeon stopped", 10)
            end
            return nil
        end
    end
    -- บอสตัวสุดท้ายตีเราอยู่ดี (พักไม่ได้) = ฆ่าเลย
    if Target and Count == 1 and Target:GetAttribute("Boss") == nil and not Dungeon.RestDone and Humanoid then
        local Left = Dungeon.TimeLeft()
        if Dungeon.Ready(Character, Humanoid) or (Left and Left < Dungeon.RestMinLeft)
            or (Dungeon.RestSince and os.clock() - Dungeon.RestSince > Dungeon.RestMax)
            or (Dungeon.RestSince and (Dungeon.HitAt or 0) > Dungeon.RestSince + 1) then
            Dungeon.RestDone, Dungeon.Resting = true, false
        else
            Dungeon.RestSince = Dungeon.RestSince or os.clock()
            Dungeon.Resting = true
            Dodge.Ken.Save = true
            return nil
        end
    end
    Dungeon.Resting = false
    Dodge.Ken.Save = false
    -- fight from straight above (Spectrum-style). Measured 2026-12-06 on Dummy Regen: M1 reaches ~40 (35 = 15k/s,
    -- 42+ = 0) and Skill.InReach stops at 60 -> bosses at 35, not Spectrum's 60 (there the hub dealt ~nothing)
    if Target then
        local IsBoss = Target:GetAttribute("Boss") ~= nil
        Farm.Above = IsBoss and Dungeon.AboveBoss or Dungeon.AboveMob
        Farm.Spin = IsBoss and Dungeon.SpinBoss or Dungeon.SpinMob
        if Farm.Plan then Farm.Plan.Above, Farm.Plan.Spin = Farm.Above, Farm.Spin end
    end
    return Target
end

-- เวลาโดนตีล่าสุด (พักแล้วโดนตี = เลิกพัก ฆ่าเลย)
function Dungeon.WatchHits(Humanoid)
    if Dungeon.Watched == Humanoid then return end
    Dungeon.Watched = Humanoid
    -- ตายในดัน = นับตาย / Stop On Death เปิด = ปิด Auto Dungeon (ตัวละครยังไม่แกร่งพอ ไม่วนเข้าไปตายซ้ำ)
    TrackConnection(Humanoid.Died:Connect(function()
        if not (Config().AutoDungeon and Dungeon.Inside()) then return end
        Dungeon.Deaths = Dungeon.Deaths + 1
        Dungeon.Safing, Dungeon.SafeSince, Dungeon.SafePosition = false, nil, nil
        if Config().DungeonStopOnDeath == false then
            Library:Notify("Valkyrie Hub", ("Auto Dungeon: died on floor %s - re-entering"):format(tostring(ReplicatedStorage:GetAttribute("DungeonFloor"))), 6)
            return
        end
        local Set = Library.SetFlags and Library.SetFlags["KLAutoDungeon"]
        if Set then pcall(Set, false) end
        Config().AutoDungeon = false
        SaveConfiguration()
        Library:Notify("Valkyrie Hub", ("Auto Dungeon: died on floor %s - turned off (character too weak for this dungeon)"):format(tostring(ReplicatedStorage:GetAttribute("DungeonFloor"))), 10)
    end))
    local Last = Humanoid.Health
    TrackConnection(Humanoid.HealthChanged:Connect(function(Value)
        if Value < Last - 50 then
            Dungeon.HitAt = os.clock()
            -- chip hits that reach the heal ring anyway (Gravity / Magma Warden 0.6-1%) must not keep us healing forever
            if Last - Value >= Humanoid.MaxHealth * Dungeon.BigHit then Dungeon.BigHitAt = Dungeon.HitAt end
            Dungeon.HitLog = Dungeon.HitLog or { }
            table.insert(Dungeon.HitLog, { Dungeon.HitAt, (Last - Value) / math.max(Humanoid.MaxHealth, 1) })
            if #Dungeon.HitLog > 40 then table.remove(Dungeon.HitLog, 1) end
            Dungeon.HitTimes = Dungeon.HitTimes or { }
            table.insert(Dungeon.HitTimes, Dungeon.HitAt)
            if #Dungeon.HitTimes > 20 then table.remove(Dungeon.HitTimes, 1) end
        end
        Last = Value
    end))
end

-- จบดัน: DungeonClearUI (Time: mm:ss) โผล่ครั้งเดียวต่อรอบ
function Dungeon.WatchClear()
    if Dungeon.ClearConnection then return end
    Dungeon.ClearConnection = TrackConnection(LocalPlayer.PlayerGui.ChildAdded:Connect(function(Gui)
        if Gui.Name ~= "DungeonClearUI" then return end
        Dungeon.WonAt = os.clock()
        if not Config().AutoDungeon then return end
        task.wait(1)
        local Time = Gui:FindFirstChild("TimeLabel", true)
        Dungeon.Clears = Dungeon.Clears + 1
        Library:Notify("Valkyrie Hub", ("Dungeon cleared (%s) - run #%d"):format(Time and Time.Text or "?", Dungeon.Clears), 6)
    end))
end

Dungeon.Options = {
    "First Sea - Forgotten Prison",
    "Second Sea - Lavahold Prison",
    "Third Sea - The Warden's Domain",
}
function Dungeon.OptionForSea(SeaName)
    return Dungeon.Options[table.find(Sea.Names, SeaName) or 2]
end
function Dungeon.SelectedSea()
    local Index = table.find(Dungeon.Options, Config().DungeonSea)
    if Index then return Index end -- config may already store the visible location name
    return table.find(Sea.Names, Config().DungeonSea) or 2 -- migrate previous sea-name setting
end

-- Items asked for a dungeon material (Items.DungeonPlan) = run that sea's dungeon even with Auto Dungeon off
function Dungeon.Forced()
    return Dungeon.ForceSea and os.clock() - (Dungeon.ForcedAt or -1e9) < 5 and Dungeon.ForceSea or nil
end

function Dungeon.Travel()
    local Wanted = Dungeon.Forced() or Dungeon.SelectedSea()
    if Sea.Current() == Wanted then return false end
    Sea.Say("Auto Dungeon: traveling to " .. Sea.Names[Wanted])
    if os.clock() - (Dungeon.TravelAt or -1e9) >= 30 then
        Dungeon.TravelAt = os.clock()
        Sea.Teleport(Wanted, true)
    end
    return true
end

function Dungeon.Fight(Character, Humanoid)
    pcall(Dungeon.WatchHits, Humanoid)
    local Floor = tonumber(ReplicatedStorage:GetAttribute("DungeonFloor")) or 0
    Sea.Say(Dungeon.Safing and ("Auto Dungeon: floor %d/5 - safe retreat, healing"):format(math.clamp(Floor, 1, 5))
        or Dungeon.Resting and ("Auto Dungeon: floor %d/5 - healing before the next wave"):format(math.clamp(Floor, 1, 5))
        or ("Auto Dungeon: floor %d/5"):format(math.clamp(Floor, 1, 5)))
    -- user 2026-12-06 (showed Spectrum): stand straight above (Dungeon.Find sets Farm.Above), heal on a 300 ring
    return { Find = Dungeon.Find, Hold = true, SafePosition = Dungeon.SafePosition, Kite = Dungeon.KiteRadius,
        SideDistance = Dungeon.SideDistance }
end

-- โหวตความยาก (วัดสด 2026-11-17): นับถอยหลังแท่นจบ -> server ใส่ ScreenGui "ChooseMap" (DUNGEON SELECTION 10 วิ,
-- ปุ่ม MapFrame.Easy/Normal/Hard - Sea 1/2 มีแค่ Easy) / กดปุ่ม = Functions.SelectDungeon:InvokeServer(<ชื่อปุ่ม>)
-- คืนตารางคะแนนโหวต / เรียกก่อน GUI โผล่ = ไม่มีผล
function Dungeon.WatchVote()
    if Dungeon.VoteConnection then return end
    Dungeon.VoteConnection = TrackConnection(LocalPlayer.PlayerGui.ChildAdded:Connect(function(Gui)
        if Gui.Name ~= "ChooseMap" or not (Config().AutoDungeon or Dungeon.Forced()) then return end
        task.spawn(function()
            local Want = (Dungeon.Forced() and Dungeon.ForceDifficulty) or Config().DungeonDifficulty or "Easy"
            local Frame = Gui:WaitForChild("ChooseMapFrame", 3)
            local Maps = Frame and Frame:WaitForChild("MapFrame", 3)
            task.wait(0.4)
            local Button = Maps and Maps:FindFirstChild(Want)
            if not (Button and Button:IsA("GuiButton") and Button.Visible) then Want = "Easy" end
            local Remote = Game.Remote("Functions", "SelectDungeon")
            for _ = 1, 3 do
                if not (Remote and Gui.Parent) then return end
                local Ok, Votes = pcall(function() return Remote:InvokeServer(Want) end)
                if Ok and Votes then
                    Dungeon.Voted = Want
                    return
                end
                task.wait(1)
            end
        end)
    end))
end

-- ห้องที่กำลังเล่น: เกมสร้าง workspace.Island["(Real) <Easy|Normal|Hard> Dungeon"] จาก PeodizEvent("Dungeon", {Difficulty})
function Dungeon.RunDifficulty()
    local Island = workspace:FindFirstChild("Island")
    for _, Model in ipairs(Island and Island:GetChildren() or { }) do
        local Key = Model.Name:match("^%(Real%) (%a+) Dungeon$")
        if Key then return Key end
    end
    return nil
end

-- แท่นตอนมีคนเล่น: TextLabel "Dungeon in progress..." / Time "Dungeon will end in mm:ss!" (วัดสด Sea 3 2026-11-17)
function Dungeon.BusyLeft()
    local Text, Time = Dungeon.PadText()
    if not Text:find("in progress") then return nil end
    local Minutes, Seconds = Time:match("(%d+):(%d+)")
    return Minutes and tonumber(Minutes) * 60 + tonumber(Seconds) or 0
end

function Dungeon.Join()
    local Pad = Dungeon.Pad()
    if not Pad then
        Sea.Say("Auto Dungeon: dungeon pad unavailable in " .. Sea.Names[Sea.Current()])
        return { }
    end
    local Text, Time = Dungeon.PadText()
    local Left = Dungeon.BusyLeft()
    if Left then
        -- Items run (Void Core...) = never sit 30 min at a busy pad (user 2026-12-06 "ไปเล่น dungeon หา Void Core เอง")
        -- just out of a run (floor change / death, measured 2026-12-06: hopped at floor 2) = the busy pad is our own run
        local Recent = os.clock() - (Dungeon.InsideAt or -1e9) < 60
        if (Config().DungeonHopBusy or Dungeon.Forced()) and Left > Dungeon.BusyHopLeft and not Recent then
            Sea.Say(("Auto Dungeon: run in progress (%s left) - hopping server"):format(Time:match("%d+:%d+") or "?"))
            -- forced (Items) = no countdown prompt: it cancels itself while no hop toggle is on (Boss.AnyHopOn)
            pcall(Boss.Hop, "Dungeon in use - hopping server", { Now = Dungeon.Forced() ~= nil })
        else
            Sea.Say(("Auto Dungeon: another run is in progress (%s) - waiting at the pad"):format(Time:match("%d+:%d+") or "?"))
        end
    else
        Sea.Say(("Auto Dungeon: standing on the pad %s"):format(Time))
    end
    -- แท่น CanCollide = false หนา 1: ต้องให้ขาซ้อนกับแท่น (Root สูงกว่ากลางแท่น ~3) ไม่งั้น server ไม่นับคนยืน
    return { Stand = Pad.Position }
end

-- ออกจากดันไปตีบอส: บอสที่เลือกในหมวดเหล่านี้เกิด = ปล่อยให้ Farm ไปตี (มอนในดันยังตีโดนทุกที่ กลับมาเองเมื่อบอสหมด)
Dungeon.LeaveKinds = { "Halloween", "SeaEvent", "SeaBoss", "Rare", "Galleon" }
function Dungeon.BossOut(From)
    if not Config().DungeonLeaveForBoss then return nil end
    for _, Key in ipairs(Dungeon.LeaveKinds) do
        local Kind = Boss.ByKey[Key]
        if Kind and Config()[Kind.Toggle] then
            local Model = Boss.PickKind(Kind, From)
            if Model then return Model end
        end
    end
    return nil
end

-- คืน false = ปล่อยให้ Farm ตีบอส (ไม่ตั้งแผนอื่น)
function Dungeon.Step(Force)
    if not (Config().AutoDungeon or Force) then
        pcall(Dungeon.GearRestore)
        return nil
    end
    pcall(Dungeon.WatchClear)
    pcall(Dungeon.WatchVote)
    local Character, Root = Game.Character()
    local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
    if not (Root and Humanoid and Humanoid.Health > 0) then return { } end

    local Inside = Dungeon.Inside()
    if Inside and not Dungeon.WasInside then
        Dungeon.Runs = Dungeon.Runs + 1
        Dungeon.RunStart = os.clock()
        Dungeon.ResetPending = false
    end
    -- user 2026-12-07: won run (DungeonClearUI, then sent back beside the pad) = reset the character for full health
    -- right away instead of starting the next run hurt / waiting on regen. A lost run already respawns full.
    if Dungeon.WasInside and not Inside and os.clock() - (Dungeon.WonAt or -1e9) < 120 then
        Dungeon.ResetPending = true
    end
    Dungeon.WasInside = Inside
    if Dungeon.ResetPending and not Inside then
        Dungeon.ResetPending = false
        if Humanoid.Health < Humanoid.MaxHealth * 0.99 then
            Sea.Say("Auto Dungeon: run won - resetting character for full health")
            Humanoid.Health = 0
            return { }
        end
    end
    if Inside then
        Dungeon.InsideAt = os.clock()
        pcall(Dungeon.GearStep)
    end

    local Out = Dungeon.BossOut(Root.Position)
    if Out then
        Sea.Say(("Auto Dungeon: %s spawned - fighting it first"):format(Boss.Display(Out.Name)))
        return false
    end
    if Inside then
        return Dungeon.Fight(Character, Humanoid)
    end
    if Dungeon.Travel() then return { } end
    return Dungeon.Join()
end

function Items.InDungeon() return Dungeon.Inside() end
function Items.DungeonPlan(Item, Name, Label)
    local Index = Items.DungeonSea[Name]
    if not Index then return nil end
    return Items.DungeonRun(Item, Index, nil, Label)
end
-- run a sea's dungeon for an item (Auto Dungeon off is fine); Difficulty = the Third Sea room to vote for
function Items.DungeonRun(Item, Index, Difficulty, Label)
    Dungeon.ForceSea, Dungeon.ForcedAt, Dungeon.ForceDifficulty = Index, os.clock(), Difficulty
    local Plan = Dungeon.Step(true)
    Items.Say(Item, ("%s: %s dungeon - %s"):format(Label, Sea.Names[Index], tostring(Sea.Said or "joining")))
    return Plan or nil
end

-- ลูปเดียวตั้งแผนให้ Farm: Auto Dungeon -> Auto Sea 2/3 -> Items
function Sea.Start()
    if Sea.Running then return end
    Sea.Running = true
    task.spawn(function()
        while Alive() and (Config().AutoDungeon or Config().AutoSea2 or Config().AutoSea3 or Items.AnyOn() or Config().AutoBounty
            or (Extra and Extra.AnyOn())) do
            local Ok, Plan = pcall(function()
                -- order comes from the Priority page (Systems.Priority, defined further down)
                local Prio = Systems.Priority
                if Prio and Prio.Plan then
                    local _, Root = Game.Character()
                    return Prio.Plan(Root and Root.Position)
                end
                local Run = Dungeon.Step()
                if Run == false then return nil end
                return Run or Sea.Step() or Items.Step() or (Pvp and Pvp.Step()) or (Extra and Extra.Step())
            end)
            if not Ok then
                warn("[ValkyrieHub] Auto Sea: " .. tostring(Plan))
                Plan = nil
            end
            Farm.Plan = Plan or nil
            if not Farm.Running then Farm.Chest = Boss.ChestTarget() end
            pcall(Farm.Refresh)
            task.wait(1)
        end
        Sea.Running = false
        Farm.Plan = nil
        pcall(Farm.Refresh)
    end)
end
Systems.Sea = { Stop = function() Farm.Plan = nil end }

local SeaSection = MainPage:Section({ Name = "Sea", Icon = "anchor", Side = 1 })

for _, Each in ipairs({
    { "Auto Sea 2", "AutoSea2", "Lv. 2250+ in First Sea: kill Seasoned Fishman for the Map, hand it in and travel to Second Sea" },
    { "Auto Sea 3", "AutoSea3", "Lv. 4000+: farm the materials, craft Heart of Sea, beat the Kraken Tentacles and travel to Third Sea" },
}) do
    SeaSection:Toggle({
        Main = true,
        Name = Each[1],
        Description = Each[3],
        Flag = "KL" .. Each[2],
        Default = Config()[Each[2]],
        Callback = function(Value)
            Config()[Each[2]] = Value
            SaveConfiguration()
            Sea.Said = nil
            if Value then Sea.Start() end
        end
    })
end

SeaSection:Dropdown({
    Name = "Select Sea",
    Flag = "KLSelectSea",
    Items = Sea.Names,
    KeepOrder = true,
    Default = Config().SelectSea,
    Callback = function(Value)
        if type(Value) ~= "string" or Value == "" then return end
        Config().SelectSea = Value
        SaveConfiguration()
    end
})

SeaSection:Button({
    Name = "Travel To Sea",
    Callback = function()
        local Index = table.find(Sea.Names, Config().SelectSea) or 1
        if Index == Sea.Current() then
            Library:Notify("Valkyrie Hub", "You are already in " .. Sea.Names[Index], 4)
            return
        end
        Sea.Teleport(Index)
    end
})

---- Dungeon ----

local DungeonSection = DungeonPage:Section({ Name = "Personal Dungeon Mode", Icon = "castle", Side = 1 })

-- สถานะ: ประตู / ชั้น / เวลา / เคลียร์ / รอบ / ตาย / ถอย + จำนวนเคลียร์ของบัญชีต่อทะเล (หน้าโปรไฟล์เกม)
local DungeonStatus = DungeonSection:Label("-", false)
local DungeonCounts = DungeonSection:Label("-", true)
function Dungeon.StatusText()
    local Tr = Library.Tr or function(Text) return Text end
    local Door
    if Dungeon.Inside() then
        Door = Tr("Inside the dungeon")
    elseif not Dungeon.Pad() then
        Door = Tr("No dungeon in this sea")
    else
        local Text, Time = Dungeon.PadText()
        local Left = Dungeon.BusyLeft()
        if Left then
            Door = ("%s %s"):format(Tr("Run in progress"), Time:match("%d+:%d+") or "")
        else
            Door = ("%s %s  %s %s"):format(Tr("Door open"), Time, Tr("Players"), Text:match("%d+/%d+") or "0/6")
        end
    end
    local Floor = tonumber(ReplicatedStorage:GetAttribute("DungeonFloor"))
    local Left = Dungeon.Inside() and Dungeon.TimeLeft()
    local Running = Dungeon.Inside() and Dungeon.RunDifficulty()
    local Room = Sea.Current() == 3 and Dungeon.Rooms[Running or Config().DungeonDifficulty or "Easy"] or Dungeon.Names[Sea.Current()] or "-"
    return ('<font color="#9aa0a6">%s</font>  %s\n%s %s   %s %s   %s %d   %s %d   %s %d   %s %d'):format(
        Room, Door,
        Tr("Floor"), Dungeon.Inside() and Floor and ("%d/5"):format(math.clamp(Floor, 1, 5)) or "-",
        Tr("Time"), Left and ("%d:%02d"):format(Left // 60, Left % 60) or "-",
        Tr("Clears"), Dungeon.Clears, Tr("Runs"), Dungeon.Runs, Tr("Deaths"), Dungeon.Deaths, Tr("Retreats"), Dungeon.Retreats)
end
function Dungeon.CountsText()
    local Tr = Library.Tr or function(Text) return Text end
    local Parts = { }
    for Index, Name in ipairs(Dungeon.Names) do
        table.insert(Parts, ("%s %s"):format(Name, Dungeon.ProfileClears(Index)))
    end
    return Tr("Total clears") .. ": " .. table.concat(Parts, "  ·  ")
end
task.spawn(function()
    while Alive() do
        pcall(function()
            DungeonStatus:SetRichText(Dungeon.StatusText())
            DungeonCounts:SetText(Dungeon.CountsText())
        end)
        task.wait(1)
    end
end)

DungeonSection:Toggle({
    Name = "Auto Dungeon",
    Description = "Stand on the dungeon pad, clear all 5 floors and the warden, then enter again",
    Main = true,
    Flag = "KLAutoDungeon",
    Default = Config().AutoDungeon,
    Callback = function(Value)
        Config().AutoDungeon = Value
        SaveConfiguration()
        Sea.Said = nil
        if Value then Sea.Start() end
        Farm.Refresh()
    end
})

for _, Each in ipairs({
    { "Leave Dungeon For Bosses", "DungeonLeaveForBoss", "When a picked Jack o lantern, sea event, sea boss, galleon or rare boss spawns: fight it, then come back" },
    { "Hop When Dungeon Busy", "DungeonHopBusy", "Another run is in progress with more than 2 minutes left: hop to a quieter server" },
    { "Stop On Death", "DungeonStopOnDeath", "Turn Auto Dungeon off after dying in the dungeon (off = count the death and enter again)" },
    { "Smart Dodge", "DungeonSmartDodge", "Learns which mob attacks hurt you and when they land, teleports out right before the hit and back after; attacks a dodge cannot escape open Observation Haki instead" },
}) do
    DungeonSection:Toggle({
        Name = Each[1],
        Description = Each[3],
        Flag = "KL" .. Each[2],
        Default = Config()[Each[2]],
        Callback = function(Value)
            Config()[Each[2]] = Value
            SaveConfiguration()
            Sea.Said = nil
        end
    })
end

DungeonSection:Dropdown({
    Name = "Dungeon Location",
    Description = "Travel to the selected sea and repeat its dungeon",
    Flag = "KLDungeonSea",
    Items = Dungeon.Options,
    KeepOrder = true,
    Default = Dungeon.OptionForSea(Config().DungeonSea),
    Callback = function(Value)
        local Index = table.find(Dungeon.Options, Value)
        if not Index then return end
        Config().DungeonSea = Sea.Names[Index]
        SaveConfiguration()
        Sea.Said = nil
    end
})

Dungeon.DifficultyOptions = { }

for _, Key in ipairs(Dungeon.Difficulties) do
    table.insert(Dungeon.DifficultyOptions, Key .. " - " .. Dungeon.Rooms[Key])
end

DungeonSection:Dropdown({
    Name = "Dungeon Difficulty",
    Description = "Third Sea only: the mode Auto Dungeon votes for while the door counts down",
    Flag = "KLDungeonDifficulty",
    Items = Dungeon.DifficultyOptions,
    KeepOrder = true,
    Default = Dungeon.DifficultyOptions[table.find(Dungeon.Difficulties, Config().DungeonDifficulty) or 1],
    Callback = function(Value)
        local Index = table.find(Dungeon.DifficultyOptions, Value)
        if not Index then return end
        Config().DungeonDifficulty = Dungeon.Difficulties[Index]
        SaveConfiguration()
    end
})

DungeonSection:Button({
    Name = "Travel To Door",
    Callback = function()
        local Wanted = Dungeon.SelectedSea()
        if Sea.Current() ~= Wanted then
            Library:Notify("Valkyrie Hub", "Traveling to " .. Sea.Names[Wanted], 4)
            Sea.Teleport(Wanted)
            return
        end
        local Pad = Dungeon.Pad()
        local _, Root = Game.Character()
        if not (Pad and Root) then
            Library:Notify("Valkyrie Hub", "Dungeon pad unavailable in " .. Sea.Names[Sea.Current()], 4)
            return
        end
        Root.CFrame = CFrame.new(Pad.Position + Vector3.new(0, 3, 0))
        Root.AssemblyLinearVelocity = Vector3.zero
    end
})

local DungeonHealthSection = DungeonPage:Section({ Name = "Dungeon Health", Icon = "heart", Side = 2 })

-- Dungeon accessory (measured 2026-12-06): Functions.AccessoryEq:InvokeServer(name) swaps even inside a run;
-- Depth King Armor = -38% damage from all sources +7,500 HP (54.6k -> 62.1k) vs the Sea-King-only Sea King Skull
Dungeon.GearAuto, Dungeon.GearOff = "Auto (Most Defense)", "Off"
function Dungeon.AccessoryScore(Name)
    local Data = (Game.Module("AccessoriesList") or { })[Name]
    -- stats live per upgrade level: Data.Upgrade[0..3].Buff (base = 0)
    local Level = type(Data) == "table" and type(Data.Upgrade) == "table" and (Data.Upgrade[0] or Data.Upgrade[1])
    local Buff = type(Data) == "table" and (Data.Buff or (type(Level) == "table" and Level.Buff))
    if type(Buff) ~= "table" then return 0 end
    local Score = 0
    if type(Buff.Defense) == "table" and Buff.Defense[2] == "All" then Score = Score + (tonumber(Buff.Defense[1]) or 0) * 100 end
    if type(Buff.Health) == "table" then
        local Amount = tonumber(Buff.Health[1]) or 0
        Score = Score + (Buff.Health[2] == "Extra" and Amount * 20 or Amount / 1000)
    end
    return Score
end
function Dungeon.OwnedAccessories()
    local Folder = LocalPlayer:FindFirstChild("Accessories")
    local Names = { }
    for _, Each in ipairs(Folder and Folder:GetChildren() or { }) do table.insert(Names, Each.Name) end
    table.sort(Names)
    return Names
end
function Dungeon.WantedAccessory()
    local Want = Config().DungeonAccessory or Dungeon.GearAuto
    if Want == Dungeon.GearOff then return nil end
    if Want ~= Dungeon.GearAuto then return Items.Owns("Accessory", Want) and Want or nil end
    local Best, BestScore = nil, 0
    for _, Name in ipairs(Dungeon.OwnedAccessories()) do
        local Score = Dungeon.AccessoryScore(Name)
        if Score > BestScore then Best, BestScore = Name, Score end
    end
    return Best
end
function Dungeon.WearAccessory(Name)
    if not Name or Game.Stat("Accessory") == Name or os.clock() < (Dungeon.GearAt or 0) then return end
    local Remote = Game.Remote("Functions", "AccessoryEq")
    if not Remote then return end
    Dungeon.GearAt = os.clock() + 5
    task.spawn(pcall, Remote.InvokeServer, Remote, Name)
end
function Dungeon.GearStep()
    local Want = Dungeon.WantedAccessory()
    local Now = Game.Stat("Accessory")
    if not Want or Now == Want then return end
    if Dungeon.GearBefore == nil then Dungeon.GearBefore = Now or false end
    Dungeon.WearAccessory(Want)
end
-- back to what the player wore once Auto Dungeon (and any forced run) is off
function Dungeon.GearRestore()
    local Before = Dungeon.GearBefore
    if Before == nil or Dungeon.Forced() then return end
    if not Before or Game.Stat("Accessory") == Before then
        Dungeon.GearBefore = nil
        return
    end
    Dungeon.WearAccessory(Before)
end

DungeonHealthSection:Toggle({
    Name = "Dungeon Safe Mode",
    Description = "Low health is set automatically from the biggest hit you took and the time left: awaken Race V3 if ready, otherwise dodge briefly and go back in (off = never retreat, fight on)",
    Flag = "KLDungeonSafeMode",
    Default = Config().DungeonSafeMode,
    Callback = function(Value)
        Config().DungeonSafeMode = Value
        if not Value then
            Dungeon.Safing, Dungeon.SafeSince, Dungeon.SafePosition = false, nil, nil
            if Farm.Plan then Farm.Plan.SafePosition = nil end
            Farm.HoldAt = nil
        end
        SaveConfiguration()
    end
})

DungeonHealthSection:Toggle({
    Name = "Race V3 At Low Health",
    Description = "Awaken Race V3 (60s cooldown) at Low Health instead of retreating, if your race has V3",
    Flag = "KLDungeonRaceV3",
    Default = Config().DungeonRaceV3,
    Callback = function(Value)
        Config().DungeonRaceV3 = Value
        SaveConfiguration()
    end
})

DungeonHealthSection:Dropdown({
    Name = "Dungeon Accessory",
    Description = "Worn inside the dungeon, swapped back after. Auto = the owned one with the most damage reduction (e.g. Depth King Armor -38%)",
    Flag = "KLDungeonAccessory",
    Items = (function()
        local List = { Dungeon.GearAuto, Dungeon.GearOff }
        for _, Name in ipairs(Dungeon.OwnedAccessories()) do table.insert(List, Name) end
        return List
    end)(),
    KeepOrder = true,
    Default = Config().DungeonAccessory or Dungeon.GearAuto,
    Callback = function(Value)
        Config().DungeonAccessory = Value
        SaveConfiguration()
    end
})

---- Farm Mob ----

local MobSection = MainPage:Section({ Name = "Farm Mob", Icon = "crosshair", Side = 2 })

MobSection:Toggle({
    Name = "Auto Farm Mob",
    Description = "Kill the selected mobs without taking quests (Auto Farm Level goes first)",
    Main = true,
    Flag = "KLAutoFarmMob",
    Default = Config().AutoFarmMob,
    Callback = function(Value)
        Config().AutoFarmMob = Value
        SaveConfiguration()
        Farm.Refresh()
    end
})

local MobDropdown = MobSection:Dropdown({
    Name = "Mobs",
    Description = "Mobs and bosses to farm (nearest first, no quest)",
    Flag = "KLFarmMobs",
    Items = Game.MobNames(),
    KeepOrder = true,
    Default = Config().FarmMobs,
    Multi = true,
    Callback = function(Value)
        Config().FarmMobs = Value
        SaveConfiguration()
    end
})

-- รายชื่อมอนอัปเดตเอง (บอสเกิดใหม่ / ตัวที่โหลดทีหลัง) - refresh เฉพาะตอนมีชื่อใหม่
task.spawn(function()
    local Count = #Game.MobNames()
    while Alive() do
        task.wait(10)
        local Names = Game.MobNames()
        if #Names ~= Count then
            Count = #Names
            pcall(function() MobDropdown:Refresh(Names, Config().FarmMobs) end)
        end
    end
end)

---- ============ หน้าต่างแยก (Popup แบบ AA: แถบข้าง + กล่องเนื้อหา) ============ ----

local DC = {
    Line = Color3.fromRGB(255, 255, 255),
    Text = Color3.fromRGB(244, 244, 245),
    Muted = Color3.fromRGB(161, 161, 170),
    Dim = Color3.fromRGB(113, 113, 122),
    Good = Color3.fromRGB(74, 222, 128),
    Font = Font.new("rbxassetid://12187365364", Enum.FontWeight.SemiBold),
    Bold = Font.new("rbxassetid://12187365364", Enum.FontWeight.Bold),
}

local RX = {
    Bg = Color3.fromRGB(12, 12, 14), Row = Color3.fromRGB(16, 16, 18), Raised = Color3.fromRGB(25, 25, 28), Hover = Color3.fromRGB(32, 32, 36),
    Lift = Color3.fromRGB(42, 42, 47), Text = Color3.fromRGB(235, 235, 235),
}

local Ui = { }

function Ui.Elevated(Fn)
    task.spawn(function()
        pcall(function() setthreadidentity(8) end)
        pcall(Fn)
    end)
end

function Ui.ThaiFont(Object)
    local Family = LibraryMilenium and LibraryMilenium.thai_font_family
    if not Family then return end
    local Own, Thai = Object.FontFace, Font.new(Family, Enum.FontWeight.SemiBold)
    local function Sync()
        local Face = string.find(Object.Text, "\224[\184\185]") and Thai or Own
        if Object.FontFace ~= Face then Object.FontFace = Face end
    end
    Sync()
    Object:GetPropertyChangedSignal("Text"):Connect(Sync)
end

function Ui.New(Class, Props, Children)
    local Object = Instance.new(Class)
    for Key, Value in pairs(Props or { }) do
        if Key ~= "Parent" then Object[Key] = Value end
    end
    if Object:IsA("TextLabel") or Object:IsA("TextButton") or Object:IsA("TextBox") then Ui.ThaiFont(Object) end
    for _, Child in ipairs(Children or { }) do Child.Parent = Object end
    if Props and Props.Parent then Object.Parent = Props.Parent end
    return Object
end

function Ui.Tween(Object, Goal, Time)
    game:GetService("TweenService"):Create(Object, TweenInfo.new(Time or 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), Goal):Play()
end

function Ui.Round(Radius) return Ui.New("UICorner", { CornerRadius = UDim.new(0, Radius or 8) }) end

function Ui.Border(Transparency)
    return Ui.New("UIStroke", { Color = DC.Line, Transparency = Transparency or 0.92, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

function Ui.Label(Props)
    Props.BackgroundTransparency = 1
    Props.FontFace = Props.FontFace or DC.Font
    Props.TextColor3 = Props.TextColor3 or DC.Text
    Props.TextSize = Props.TextSize or 13
    Props.Text = Library.Tr(Props.Text or "")
    Props.TextXAlignment = Props.TextXAlignment or Enum.TextXAlignment.Left
    return Ui.New("TextLabel", Props)
end

function Ui.PageHeader(Page, Description, Action, OnAction)
    Ui.Label({ Parent = Page, Text = Description, TextSize = 12, TextColor3 = DC.Muted, TextWrapped = true, Size = UDim2.new(1, -90, 0, 24) })
    if Action then
        local Button = Ui.New("TextButton", {
            Parent = Page, AutoButtonColor = false, Text = Library.Tr(Action), FontFace = DC.Font, TextSize = 12, TextColor3 = DC.Muted,
            BackgroundColor3 = RX.Hover, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 0), Size = UDim2.new(0, 72, 0, 24),
        }, { Ui.Round(6), Ui.Border() })
        Button.MouseEnter:Connect(function() Ui.Tween(Button, { BackgroundColor3 = RX.Lift, TextColor3 = DC.Text }) end)
        Button.MouseLeave:Connect(function() Ui.Tween(Button, { BackgroundColor3 = RX.Hover, TextColor3 = DC.Muted }) end)
        Button.MouseButton1Click:Connect(OnAction)
    end
end

function Ui.Scroller(Page, Layout, Top)
    Top = Top or 34
    return Ui.New("ScrollingFrame", {
        Parent = Page, BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, Top), Size = UDim2.new(1, 0, 1, -Top),
        ScrollBarThickness = 2, ScrollBarImageColor3 = DC.Dim, ScrollBarImageTransparency = 0.3,
        AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
    }, { Layout, Ui.New("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 1), PaddingTop = UDim.new(0, 1) }) })
end

-- แถวตั้งค่า (หัวข้อ + คำอธิบาย ซ้าย / ตัวควบคุมขวา)
function Ui.Rows(Page, Top)
    local List = Ui.New("Frame", { Parent = Page, BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, Top or 34), Size = UDim2.new(1, 0, 1, -(Top or 34)) },
        { Ui.New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
    return function(Order, Title, Description)
        local Frame = Ui.New("Frame", { Parent = List, LayoutOrder = Order, BackgroundColor3 = RX.Raised, Size = UDim2.new(1, -6, 0, 58) }, { Ui.Round(10), Ui.Border() })
        Ui.Label({ Parent = Frame, Text = Title, FontFace = DC.Bold, TextSize = 13, Position = UDim2.new(0, 14, 0, 10), Size = UDim2.new(1, -270, 0, 18) })
        Ui.Label({ Parent = Frame, Text = Description, TextSize = 11, TextColor3 = DC.Dim, TextWrapped = true, Position = UDim2.new(0, 14, 0, 29), Size = UDim2.new(1, -270, 0, 24) })
        return Frame
    end
end

-- OnSet(Value) = ตั้งค่าเอง (เช่นยิง toggle ใน hub ให้ตรงกัน) / ไม่ส่ง = เขียน config ตรง ๆ - คืน Render ไว้ซิงก์สด
function Ui.Switch(Frame, Key, OnSet)
    local Track = Ui.New("TextButton", { Parent = Frame, AutoButtonColor = false, Text = "", BackgroundColor3 = RX.Lift, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.new(0, 32, 0, 18) }, { Ui.Round(9999) })
    local Knob = Ui.New("Frame", { Parent = Track, BackgroundColor3 = RX.Text, AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.new(0, 14, 0, 14), Position = UDim2.new(0, 2, 0.5, 0) }, { Ui.Round(9999) })
    local function Render()
        local On = Config()[Key] and true or false
        Ui.Tween(Track, { BackgroundColor3 = On and RX.Text or RX.Lift })
        Ui.Tween(Knob, { BackgroundColor3 = On and RX.Bg or RX.Text, Position = On and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0) })
    end
    Track.MouseButton1Click:Connect(function()
        local Value = not Config()[Key]
        if OnSet then
            OnSet(Value)
        else
            Config()[Key] = Value
            SaveConfiguration()
        end
        Render()
    end)
    Render()
    return Track, Render
end

-- ปุ่มเลือกแบบแถบเลื่อน (เลือกได้ค่าเดียว) - Store = { Get, Set } ใช้ค่าในหน้าต่าง (ไม่เซฟ) แทน config
function Ui.Segment(Frame, Key, Options, Width, Store)
    local Get = Store and Store.Get or function() return Config()[Key] end
    local Count = #Options
    local Segment = Ui.New("Frame", { Parent = Frame, BackgroundColor3 = RX.Bg, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.new(0, Width or 240, 0, 30) }, { Ui.Round(8), Ui.Border() })
    local Knob = Ui.New("Frame", { Parent = Segment, BackgroundColor3 = RX.Text, Size = UDim2.new(1 / Count, -4, 1, -4), Position = UDim2.new(0, 2, 0, 2) }, { Ui.Round(6) })
    local Buttons = { }
    local function Render(Instant)
        local Current = table.find(Options, Get()) or 1
        local Goal = { Position = UDim2.new((Current - 1) / Count, 2, 0, 2) }
        if Instant then Knob.Position = Goal.Position else Ui.Tween(Knob, Goal, 0.2) end
        for Index, Button in ipairs(Buttons) do
            Ui.Tween(Button, { TextColor3 = Index == Current and RX.Bg or DC.Dim })
        end
    end
    for Index, Option in ipairs(Options) do
        local Button = Ui.New("TextButton", {
            Parent = Segment, AutoButtonColor = false, BackgroundTransparency = 1, ZIndex = 2, Text = Library.Tr(Option),
            FontFace = DC.Bold, TextSize = 12, TextColor3 = DC.Dim, Position = UDim2.new((Index - 1) / Count, 0, 0, 0), Size = UDim2.new(1 / Count, 0, 1, 0),
        })
        Buttons[Index] = Button
        Button.MouseButton1Click:Connect(function()
            if Store then
                Store.Set(Option)
            else
                Config()[Key] = Option
                SaveConfiguration()
            end
            Render()
        end)
    end
    Render(true)
    return Segment
end

local Popup = { }

function Popup.Sweep()
    local Roots = { game:GetService("CoreGui") }
    pcall(function() if gethui and gethui() ~= Roots[1] then table.insert(Roots, gethui()) end end)
    for _, Root in ipairs(Roots) do
        for _, Each in ipairs(Root:GetChildren()) do
            if Each:IsA("ScreenGui") and Each:GetAttribute("ValkyriePopup") then pcall(function() Each:Destroy() end) end
        end
    end
end
pcall(Popup.Sweep)

function Popup.Build(State)
    local Tabs = State.MakeTabs()
    if Tabs then Popup.BuildSide(State, Tabs) end
end

function Popup.BuildSide(State, Tabs)
    local New, Tween, Round, Label = Ui.New, Ui.Tween, Ui.Round, Ui.Label
    local Side = State.SideWidth or 170
    local Gui = New("ScreenGui", { Name = "\0", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = State.DisplayOrder or 50, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
    Gui:SetAttribute("ValkyriePopup", true)
    if not pcall(function() Gui.Parent = gethui and gethui() or game:GetService("CoreGui") end) or not Gui.Parent then
        Gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
    end
    State.Gui = Gui
    State.Language = LibraryMilenium.language
    local Shade = New("TextButton", { Parent = Gui, AutoButtonColor = false, Text = "", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0) })
    State.Shade = Shade
    local Root = New("TextButton", { Parent = Gui, AutoButtonColor = false, Text = "", BackgroundColor3 = RX.Bg, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, 760, 0, 460) },
        { Round(12), New("UIStroke", { Color = RX.Raised, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
    State.Root = Root
    Shade.MouseButton1Click:Connect(function()
        local Mouse = game:GetService("UserInputService"):GetMouseLocation()
        local Min, Max = Root.AbsolutePosition, Root.AbsolutePosition + Root.AbsoluteSize
        if Mouse.X >= Min.X and Mouse.X <= Max.X and Mouse.Y >= Min.Y and Mouse.Y <= Max.Y then return end
        Popup.Close(State)
    end)
    local Scale = New("UIScale", { Parent = Root })
    State.Scale = Scale
    -- ขนาดตามจอ: กว้าง 92% สูง 86% ของจอ (สูงสุด 1100 x 680) / จอเล็กกว่าขั้นต่ำ 560 x 320 = ย่อทั้งหน้าต่างแทน
    local function Fit()
        local View = workspace.CurrentCamera.ViewportSize
        local W = math.clamp(math.floor(View.X * 0.92), 560, 1100)
        local H = math.clamp(math.floor(View.Y * 0.86), 320, 680)
        Root.Size = UDim2.new(0, W, 0, H)
        State.Fit = math.min(1, View.X * 0.96 / W, View.Y * 0.92 / H)
        Scale.Scale = State.Fit
    end
    Fit()
    TrackConnection(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(Fit))

    ---- แถบข้าง ----
    local Sidebar = New("Frame", { Parent = Root, BackgroundColor3 = RX.Row, Size = UDim2.new(0, Side, 1, 0) }, { Round(12) })
    New("Frame", { Parent = Sidebar, BorderSizePixel = 0, BackgroundColor3 = RX.Row, Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 12, 1, 0) })
    New("Frame", { Parent = Sidebar, BorderSizePixel = 0, BackgroundColor3 = RX.Raised, Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 1, 1, 0) })
    local Head = New("Frame", { Parent = Sidebar, BackgroundTransparency = 1, Active = true, Size = UDim2.new(1, 0, 0, 58) })
    Label({ Parent = Head, Text = State.Title, FontFace = DC.Bold, TextSize = 18, TextColor3 = RX.Text, Position = UDim2.new(0, 14, 0, 14), Size = UDim2.new(1, -56, 0, 20) })
    Label({ Parent = Sidebar, Text = State.Subtitle, TextSize = 12, TextColor3 = RX.Text, TextTransparency = 0.5, TextTruncate = Enum.TextTruncate.AtEnd,
        TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.new(0, 14, 0, 35), Size = UDim2.new(1, -28, 0, 14) })
    local Close = New("TextButton", { Parent = Sidebar, AutoButtonColor = false, Text = "", BackgroundColor3 = RX.Row, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 11), Size = UDim2.new(0, 26, 0, 26), ZIndex = 2 }, { Round(7) })
    for _, Angle in ipairs({ 45, -45 }) do
        New("Frame", { Parent = Close, BorderSizePixel = 0, BackgroundColor3 = RX.Text, BackgroundTransparency = 0.3, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 11, 0, 2), Rotation = Angle, ZIndex = 2 }, { Round(9999) })
    end
    Close.MouseEnter:Connect(function() Tween(Close, { BackgroundColor3 = RX.Hover }) end)
    Close.MouseLeave:Connect(function() Tween(Close, { BackgroundColor3 = RX.Row }) end)
    Close.MouseButton1Click:Connect(function() Popup.Close(State) end)
    local Dragging, From, Start
    Head.InputBegan:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
            Dragging, From, Start = true, Input.Position, Root.Position
        end
    end)
    TrackConnection(game:GetService("UserInputService").InputChanged:Connect(function(Input)
        if Dragging and (Input.UserInputType == Enum.UserInputType.MouseMovement or Input.UserInputType == Enum.UserInputType.Touch) then
            local Delta = Input.Position - From
            Root.Position = Start + UDim2.new(0, Delta.X, 0, Delta.Y)
        end
    end))
    TrackConnection(game:GetService("UserInputService").InputEnded:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then Dragging = false end
    end))

    local List = New("ScrollingFrame", { Parent = Sidebar, BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.new(0, 10, 0, 66), Size = UDim2.new(1, -20, 1, -76),
        ScrollBarThickness = 0, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() },
        { New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })

    ---- กล่องเนื้อหา ----
    local Panel = New("Frame", { Parent = Root, BackgroundColor3 = RX.Row, Position = UDim2.new(0, Side + 10, 0, 10), Size = UDim2.new(1, -Side - 20, 1, -20) }, { Round(9) })
    local Body = New("Frame", { Parent = Panel, BackgroundTransparency = 1, Position = UDim2.new(0, 14, 0, 12), Size = UDim2.new(1, -22, 1, -24) })

    State.Pages, State.Tabs, State.TabTitles, State.TabIcons = { }, { }, { }, { }
    -- แท็บที่เปิดค้างไว้ครั้งก่อน (เซฟใน config ข้ามเซิร์ฟ / รีจอย)
    if not State.Tab then
        local Saved = Popup.View("Tab:" .. tostring(State.Title))
        for _, Each in ipairs(Tabs) do
            if Each[1] == Saved then State.Tab = Saved end
        end
    end
    State.Tab = State.Tab or Tabs[1][1]
    function State.PaintTab(Name, On)
        local Row, Title = State.Tabs[Name], State.TabTitles[Name]
        if not (Row and Title) then return end
        Tween(Row, { BackgroundTransparency = On and 0 or 1 })
        Tween(Title, { TextTransparency = On and 0 or 0.45 })
        if State.TabIcons[Name] then Tween(State.TabIcons[Name], { ImageTransparency = On and 0 or 0.45 }) end
    end
    -- แถบข้างบอกสถานะ (Each[3] = function -> เปิดอยู่?, จำนวนที่เกิด): จุดเขียว = หมวดเปิด / ตัวเลขขวา = บอสเกิดอยู่
    State.Statuses = { }
    function State.SideRender()
        for _, Info in ipairs(State.Statuses) do
            local Ok, On, Count = pcall(Info.Get)
            if Ok then
                Info.Dot.BackgroundColor3 = On and DC.Good or RX.Lift
                Info.Count.Text = (Count and Count > 0) and tostring(Count) or ""
            end
        end
    end
    -- 7 tabs (Item Config) at the 320 minimum height: 34 rows push the last tab below the edge
    local RowHeight = #Tabs > 6 and 30 or 34
    for Order, Each in ipairs(Tabs) do
        local Name, Build = Each[1], Each[2]
        local Row = New("TextButton", { Parent = List, LayoutOrder = Order, AutoButtonColor = false, Text = "", BackgroundColor3 = RX.Raised, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, RowHeight) }, { Round(8) })
        local Indent = Each[3] and 26 or 12
        -- Each[4] = ไอคอน (asset id) หน้าชื่อแท็บ
        if Each[4] then
            State.TabIcons[Name] = New("ImageLabel", { Parent = Row, BackgroundTransparency = 1, Image = "rbxassetid://" .. tostring(Each[4]), ImageColor3 = RX.Text, ImageTransparency = 0.45,
                AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, Indent, 0.5, 0), Size = UDim2.new(0, 16, 0, 16) })
            Indent = Indent + 24
        end
        local Title = Label({ Parent = Row, Text = Name, TextSize = 13, TextColor3 = RX.Text, TextTransparency = 0.45, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.new(0, Indent, 0, 0), Size = UDim2.new(1, -Indent - 34, 1, 0) })
        if Each[3] then
            local Dot = New("Frame", { Parent = Row, BackgroundColor3 = RX.Lift, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.new(0, 7, 0, 7) }, { Round(9999) })
            local Count = Label({ Parent = Row, Text = "", FontFace = DC.Bold, TextSize = 11, TextColor3 = DC.Good, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.new(0, 28, 1, 0) })
            table.insert(State.Statuses, { Get = Each[3], Dot = Dot, Count = Count })
        end
        Row.MouseEnter:Connect(function() if State.Tab ~= Name then Tween(Row, { BackgroundTransparency = 0.5 }) end end)
        Row.MouseLeave:Connect(function() if State.Tab ~= Name then Tween(Row, { BackgroundTransparency = 1 }) end end)
        Row.MouseButton1Click:Connect(function() Popup.Show(State, Name) end)
        local Page = New("Frame", { Parent = Body, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), Visible = false })
        State.Pages[Name] = { Page = Page, Build = Build, Built = false }
        State.Tabs[Name], State.TabTitles[Name] = Row, Title
    end
    State.SideRender()
    task.spawn(function()
        while Alive() and Gui.Parent do
            task.wait(1)
            if Gui.Enabled then State.SideRender() end
        end
    end)
end

-- ค่าหน้าต่างแยกที่ไม่ใช่การเลือก (แท็บที่เปิด / ตัวกรอง All-Alive-Picked) = Config().PopupView[Key]
function Popup.View(Key, Value)
    local View = Config().PopupView
    if type(View) ~= "table" then
        View = { }
        Config().PopupView = View
    end
    if Value == nil then return View[Key] end
    if View[Key] ~= Value then
        View[Key] = Value
        SaveConfiguration()
    end
    return Value
end

function Popup.Show(State, Name)
    if not (State.Pages and State.Pages[Name]) then return end
    State.Tab = Name
    Popup.View("Tab:" .. tostring(State.Title), Name)
    for Each, Info in pairs(State.Pages) do
        local On = Each == Name
        if On and not Info.Built then
            Info.Built = true
            local Ok, Err = pcall(Info.Build, Info.Page)
            if not Ok then warn("[" .. tostring(State.Title) .. " Config]", Err) end
        end
        Info.Page.Visible = On
        State.PaintTab(Each, On)
    end
end

function Popup.Open(State, Tab)
    if State.Gui and State.Language ~= LibraryMilenium.language then Popup.Destroy(State) end
    if not (State.Gui and State.Gui.Parent) then Popup.Build(State) end
    if not State.Gui then return end
    State.Gui.Enabled = true
    State.Shade.BackgroundTransparency = 1
    State.Scale.Scale = (State.Fit or 1) * 0.96
    Ui.Tween(State.Shade, { BackgroundTransparency = 0.45 }, 0.2)
    Ui.Tween(State.Scale, { Scale = State.Fit or 1 }, 0.2)
    if State.SideRender then State.SideRender() end
    Popup.Show(State, Tab or State.Tab)
end

function Popup.Close(State)
    if State.Gui then State.Gui.Enabled = false end
end

function Popup.Destroy(State)
    local Gui = State.Gui
    Popup.Close(State)
    State.Gui = nil
    if Gui then Ui.Elevated(function() Gui:Destroy() end) end
end

---- รูปบอสบนการ์ด ----
--
-- 1) หน้าบอสจริง: clone โมเดลตัวอย่างของเกม (Chest.Assets.Modules.EntityClient.Proxy) ใส่ ViewportFrame กล้องจับหน้า
-- 2) ไม่มีโมเดล = รูป asset ของเกม (เข็มทิศ Sea King / Ghost Ship / Serpent, ไอคอน Galleon, ไอคอนดรอปบอสทะเล)
-- 3) ไม่มีทั้งคู่ = ตัวย่อชื่อ
local BossArt = { }
BossArt.Images = {
    ["Sea King"] = 7788782004, ["Hydra"] = 11518150703, ["Ghost Ship"] = 8620146789, ["Serpent"] = 88523269369843,
    ["Abyssal Tyrant"] = 104776755060269, ["Chaos Kraken"] = 17583135281, ["Kraken Tentacle"] = 17583135281, ["Deepsea Crusher"] = 17583091055,
    ["Depth King"] = 126016485634121, ["Drakenfyr the Inferno King"] = 16741887011, ["Dragon"] = 16741887011,
    ["Jack o lantern"] = 7718456369, ["Skull King"] = 7795827196,
    ["Galleon"] = 113328809359129, ["Ghost Galleon"] = 128263505627024, ["Kraken Galleon"] = 83482344472092,
    ["Royal Galleon"] = 110180479021761, ["Shark Galleon"] = 97236799756912, ["Whale Galleon"] = 118219452269050,
}

function BossArt.Proxy(Name)
    local Ok, Model = pcall(function()
        return ReplicatedStorage.Chest.Assets.Modules.EntityClient.Proxy:FindFirstChild(Name)
    end)
    return Ok and Model and Model:IsA("Model") and Model or nil
end

function BossArt.Initials(Name)
    local Out = ""
    for Word in Boss.Display(Name):gmatch("%a+") do
        if #Out < 2 and Word ~= "The" then Out = Out .. Word:sub(1, 1):upper() end
    end
    return Out
end

-- วาดรูปลงใน Holder (Frame สี่เหลี่ยม) - คืน true ถ้ามีรูป
function BossArt.Draw(Holder, Name)
    local Source = BossArt.Proxy(Name)
    if Source then
        local Ok = pcall(function()
            local View = Ui.New("ViewportFrame", {
                Parent = Holder, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0),
                Ambient = Color3.fromRGB(190, 190, 195), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-0.6, -1, -0.8),
            }, { Ui.Round(8) })
            local Model = Source:Clone()
            for _, Each in ipairs(Model:GetDescendants()) do
                if Each:IsA("BaseScript") or Each:IsA("Sound") or Each:IsA("ParticleEmitter") then Each:Destroy() end
            end
            Model.Parent = View
            local Head = Model:FindFirstChild("Head")
            local Frame, Size = Model:GetBoundingBox()
            local Camera = Instance.new("Camera")
            Camera.FieldOfView = 30
            Camera.Parent = View
            View.CurrentCamera = Camera
            local Target, Facing, Distance
            if Head and Head:IsA("BasePart") then
                Target = Head.Position + Vector3.new(0, Head.Size.Y * 0.12, 0)
                Facing = Head.CFrame.LookVector
                Distance = math.max(Head.Size.Y, Head.Size.X, 1) * 2.15
            else
                Target, Facing, Distance = Frame.Position, Frame.LookVector, Size.Magnitude * 1.4
            end
            Camera.CFrame = CFrame.new(Target + Facing * Distance + Vector3.new(0, Distance * 0.08, 0), Target)
        end)
        if Ok then return true end
    end
    local Id = BossArt.Images[Boss.Display(Name)] or BossArt.Images[Name]
    if Id then
        Ui.New("ImageLabel", { Parent = Holder, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop, Image = "rbxassetid://" .. Id, Size = UDim2.new(1, 0, 1, 0) }, { Ui.Round(8) })
        return true
    end
    Ui.Label({ Parent = Holder, Text = BossArt.Initials(Name), FontFace = DC.Bold, TextSize = 15, TextColor3 = DC.Dim, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 1, 0) })
    return false
end

---- Boss / Sea Event / Halloween popups ----
--
-- 3 หน้าต่างแยกตามแท็บใน hub:
--   Boss      = Overview (เปิด/ปิด + ลำดับทุกหมวด) / Quest Boss / Rare Boss / Summon Boss / Rules
--   Sea Event = Sea Event / Sea Boss / Galleon
--   Halloween = Halloween (+ Candy / เรียก Skull King)
-- หน้าหมวด: สวิตช์เปิดหมวด (ยิง toggle ใน hub ให้ตรงกัน) / แถบ Priority = บอสที่เลือกเรียงลำดับ (‹ › เลื่อน, × เอาออก)
--   / ตัวกรอง All-Alive-Picked + ค้นหา / การ์ดบอส กด = เลือก/เอาออก / สถานะสดทุก 1 วิ ตอนหน้าต่างเปิด
local BossUi = { }
local BossConfig = { Title = "Boss", Subtitle = "Pick, order and rules" }
local SeaConfig = { Title = "Sea Event", Subtitle = "Sea bosses to fight" }
local HalloweenConfig = { Title = "Halloween", Subtitle = "Halloween bosses" }
Systems.BossConfig = { Stop = function()
    Popup.Destroy(BossConfig)
    Popup.Destroy(SeaConfig)
    Popup.Destroy(HalloweenConfig)
end }

-- ย้ายเซิร์ฟเมื่อหมวดที่เปิดไม่มีบอสสักตัว: เช็คแล้วไม่เจอ = ย้ายเลย (ยังมีหีบบอสให้เก็บ = เก็บก่อน)
BossUi.Hop = Loop("BossHop", "BossHop", 0.5, function()
    local _, Root = Game.Character()
    if not (Boss.AnyOn() and Root and Boss.HopReady()) or Boss.Pick(Root.Position) then return end
    if Farm.Chest or Boss.ChestTarget() or Boss.ChestHoldPoint() then return end
    if Boss.AnySummoned() then return end
    -- Boss Not Up = Farm & Summon: farming a summon item / summoning here = stay
    if Boss.SummonBusy and Boss.SummonBusy() then return end
    -- picked bosses with a timer (Sea Boss / Sea Event / Galleon, user 2026-12-09 "ทุกตัวที่มีเวลาเกิด"): one counting
    -- down within Spawn Within = stay, else hop to the server whose recorded timer (or Depth King / Serpent first
    -- spawn) is soonest
    local SeaKeys, Minutes = { }, Config().SeaEventHopMinutes
    for _, Id in ipairs({ "SeaBoss", "SeaEvent", "Galleon" }) do
        local Kind = Boss.ByKey[Id]
        if Kind and Config()[Kind.Toggle] then
            local List = Config()[Kind.List] or { }
            for _, Name in ipairs(#List > 0 and List or Kind.Names or { }) do SeaKeys[Name] = true end
        end
    end
    if next(SeaKeys) then
        local Window = (tonumber(Minutes) or 5) * 60
        if ReplicatedStorage:GetAttribute("ThirdSeaMonsterSpawnText") ~= nil then
            for _, Each in ipairs(Boss.Hops.Soon(SeaKeys, tonumber(Minutes) or 5)) do
                if Each.Left then return end
            end
        else
            for _, Each in ipairs(Boss.Hops.AllTimers()) do
                if SeaKeys[Each.Key] and Each.Left and Each.Left <= Window then return end
            end
        end
        if Boss.HereBetter(SeaKeys) then return end
    end
    local Age = Boss.Hops.AgeOptions(SeaKeys, Minutes)
    local Clocks = Boss.RareClocks(Game.SeaIndex())
    if #Clocks > 0 then
        local Born = tonumber(ReplicatedStorage:GetAttribute("ServerCreatedAt"))
        local Wait, In, Clock = false, nil, nil
        if Born then Wait, In, Clock = Boss.RareWaitHere(Clocks, Born, os.time()) end
        if Wait then
            -- one notice per spawn
            local Key = Clock.Name .. math.floor((os.time() + In) / 60)
            if Boss.RareNoted ~= Key then
                Boss.RareNoted = Key
                Library:Notify("Valkyrie Hub", ("%s spawns in %d:%02d - waiting here"):format((Clock.Name:gsub(" %[.*", "")), In // 60, In % 60), 5)
            end
            return
        end
        Boss.Hop("No boss here - hopping to a server where it spawns soon", {
            Mode = "Age", By = "playing",
            Keep = function(Each)
                local Sea = Age and Age.Keep(Each)
                return Sea or Boss.RareKeep(Clocks, tonumber(Each.born), os.time())
            end,
        })
        return
    end
    Boss.Hop(Age and "No boss here - hopping to a server where it spawns soon" or "No boss here - hopping server", Age)
end)
-- Hop For Sea Event: แต่ละเซิร์ฟนับเวลาเกิดเอง (ReplicatedStorage attr SeaMonsterSpawnText / GhostShipSpawnText
-- "hh:mm:ss", Hydra = true -> รอบหน้าเป็น Hydra) -> อีเวนต์ที่เลือกไม่อยู่ + จะเกิดช้ากว่า Spawn Within นาที = ย้ายเซิร์ฟ
-- Sea 3 = ดูตัวนับ ThirdSeaMonsterSpawnText (บอสทะเล) / ทะเลที่ไม่มีตัวนับเลย (Sea 1) = ย้ายเลย
-- Auto Sea 3 รอ Sea King's Blood = นับ Sea King (ไม่ใช่ Hydra) ด้วย
-- หีบหลังบอสทะเลตาย (workspace.Chest1..N: Model + RootPart + ChestAnim ไม่มี Prompt) -> ยืนทับ RootPart + touch
-- เปิดเมื่อ Auto Sea Event เปิด หรือ Auto Sea 3 ยังขาด Sea King's Blood / ลองหีบละ 6 วิ ไม่หาย = ข้าม
Boss.ChestTried = setmetatable({ }, { __mode = "k" })
-- ผลการเปิดหีบ (ผู้ใช้ 2026-11-20: เช็คให้ชัดว่าเปิดแล้ว / ยังไม่เปิด)
--   เปิดแล้ว = มีหลักฐาน: server ยืนยัน ChestOpen ถึงเรา / ของเข้ากระเป๋า (วัตถุดิบ ดาบ เครื่องประดับ เงิน เพชร
--             เพิ่มภายใน 4 วิหลังเราแตะ) / อนิเมชันเปิดเล่นตอนเราติดหีบและเพิ่งแตะ
--   ไม่มีหลักฐานครบเวลาลอง = ลองใหม่ (สูงสุด ChestMaxTries รอบ) แล้วบันทึกว่า "ยังไม่เปิด" (ไม่เดาว่าเปิดแล้ว)
Boss.ChestTouchAt = setmetatable({ }, { __mode = "k" })
Boss.ChestTries = setmetatable({ }, { __mode = "k" })
Boss.ChestFailed = setmetatable({ }, { __mode = "k" })
Boss.ChestSnap = setmetatable({ }, { __mode = "k" })
Boss.ChestLog, Boss.ChestMaxTries = { }, 3

function Boss.ChestName(Model)
    return tostring(Model:GetAttribute("Name") or Model.Name)
end

-- ผลรวมของที่มี (ไว้เทียบก่อน/หลังแตะหีบ)
function Boss.RewardSnapshot()
    local Snap = { }
    local Ok, Material = pcall(function() return HttpService:JSONDecode(Game.Stat("Material")) end)
    for Name, Count in pairs(Ok and type(Material) == "table" and Material or { }) do Snap["M:" .. Name] = tonumber(Count) or 0 end
    for _, Folder in ipairs({ LocalPlayer:FindFirstChild("Inventory"), LocalPlayer:FindFirstChild("Accessories") }) do
        for _, Item in ipairs(Folder and Folder:GetChildren() or { }) do Snap["I:" .. Item.Name] = (Snap["I:" .. Item.Name] or 0) + 1 end
    end
    Snap["Gem"], Snap["beli"] = tonumber(Game.Stat("Gem")) or 0, tonumber(Game.Stat("beli")) or 0
    return Snap
end

-- ของเพิ่มขึ้นสักอย่าง = ได้รางวัลจากหีบ (เงินจากฟาร์มอื่นที่วิ่งอยู่ไม่นับ: ระหว่างเปิดหีบฟาร์มหยุด)
function Boss.RewardGained(Before, After)
    if type(Before) ~= "table" or type(After) ~= "table" then return false end
    for Key, Value in pairs(After) do
        if Key ~= "beli" and Value > (Before[Key] or 0) then return true end
    end
    return false
end

function Boss.ChestResult(Model, Opened, Reason)
    if Opened then
        if Boss.ChestOpened[Model] then return end
        Boss.ChestOpened[Model] = true
        Boss.LastOpenAt = os.clock()
    else
        if Boss.ChestFailed[Model] then return end
        Boss.ChestFailed[Model] = true
    end
    local Line = ("%s %s %s (%s, try %d)"):format(os.date("%H:%M:%S"), Boss.ChestName(Model), Opened and "opened" or "NOT opened",
        Reason, Boss.ChestTries[Model] or 1)
    table.insert(Boss.ChestLog, Line)
    if #Boss.ChestLog > 20 then table.remove(Boss.ChestLog, 1) end
    pcall(function() appendfile(FolderSettings .. "/KL_Chests.txt", Line .. "\n") end)
    Library:Notify("Chest", (Opened and "Opened: " or "Not opened: ") .. Boss.ChestName(Model), 5)
    -- Opened (server ChestOpen / ChestAnim / reward) = remove the chest on our client once the animation had a
    -- moment to play, so nothing can pick it as a target again (user 2026-11-21). Local only - others still see it.
    if Opened then
        task.delay(1, function()
            if typeof(Model) == "Instance" and Model.Parent then pcall(Model.Destroy, Model) end
        end)
    end
end

-- เรียกทุกรอบที่ยังพยายามเปิดหีบนี้: ของเข้ากระเป๋า = เปิดแล้ว / ครบเวลา = ลองใหม่หรือยอมแพ้
-- คืน true = ยังเปิดต่อได้ / false = เลิก (เปิดแล้วหรือยอมแพ้)
function Boss.ChestAttempt(Model, Limit)
    if Boss.ChestOpened[Model] or Boss.ChestFailed[Model] then return false end
    -- opened = only its ChestAnim playing (Boss.WatchChest) - user 2026-11-23: animation = collected, none = not
    local Tried = Boss.ChestTried[Model]
    if not Tried then
        Boss.ChestTried[Model], Boss.ChestTries[Model] = os.clock(), 1
        Boss.ChestSnap[Model] = Boss.RewardSnapshot()
        return true
    end
    if os.clock() - Tried <= Limit then return true end
    if (Boss.ChestTries[Model] or 1) >= Boss.ChestMaxTries then
        Boss.ChestResult(Model, false, "no animation after " .. Boss.ChestMaxTries .. " tries")
        return false
    end
    Boss.ChestTries[Model] = (Boss.ChestTries[Model] or 1) + 1
    Boss.ChestTried[Model] = os.clock()
    Boss.ChestSnap[Model] = Boss.RewardSnapshot()
    return true
end
-- server ยืนยันเปิดแล้ว (NPCSkill_Effect ..., "ChestOpen" ส่งชื่อเรา + { Target = หีบ }) = ไปหีบถัดไปทันที ไม่รอหีบหาย
Boss.ChestOpened = setmetatable({ }, { __mode = "k" })
do
    local Event = Game.Remote("Events", "NPCSkill_Effect")
    if Event then
        TrackConnection(Event.OnClientEvent:Connect(function(Who, _, Data, Kind)
            if Kind ~= "ChestOpen" or type(Data) ~= "table" or typeof(Data.Target) ~= "Instance" then return end
            -- not proof by itself any more: the chest's animation decides (Boss.WatchChest)
            if Who == LocalPlayer or Who == LocalPlayer.Name then Boss.WatchChest(Data.Target) end
        end))
    end
end
-- always (user 2026-11-23 "ตีอะไรก็ตามถ้ามีหีบเก็บเสมอ"): any chest of a boss we damaged (Boss.Credit) is opened
-- before moving on, whatever system fought it - it used to need Auto Sea Event / Auto Sea 3 / an item asking
function Boss.ChestWanted()
    return true
end

-- เปิดได้เฉพาะหีบของบอสที่เราทำดาเมจ: server ติด IntValue ชื่อผู้เล่น (ค่า = ดาเมจรวม) ไว้ใต้ Humanoid ของมอน
-- (วัดสด 2026-11-15: Joey Humanoid.hondaumoi22 = 906 = 90000 - 89094) / บอสทะเลบางตัวไม่มี Humanoid = ดูใต้โมเดลด้วย
-- Boss.Hit[โมเดล] = ตำแหน่งล่าสุดตอนมีแท็กเรา -> โมเดลหาย/เลือดหมด = Boss.Credit { Pos, At } (บอสที่เราตีตาย)
-- หีบนับเป็นของเรา = โผล่ใน workspace ไม่เกิน CreditWindow วิ หลังบอสที่เราตีตาย และห่างจุดตายไม่เกิน CreditRange
-- หีบที่มีอยู่ก่อน hub โหลด / ของบอสที่เราไม่ได้ตี = ข้าม
Boss.Hit = setmetatable({ }, { __mode = "k" })
Boss.Credit = { }
Boss.ChestSeen = setmetatable({ }, { __mode = "k" })
Boss.CreditWindow, Boss.CreditRange = 90, 1000
-- เก็บประวัติบอสที่ตีตายไว้ 7 นาที: หีบบนเกาะ Sea King อยู่ได้ ~5.5 นาทีหลังบอสตาย (นับถอยหลัง 5 นาที + ~30 วิ)
Boss.CreditKeep = 420

function Boss.IsChest(Model)
    return Model:IsA("Model") and Model.Name:match("^Chest%d*$") ~= nil
end

function Boss.MyTag(Model)
    local Humanoid = Model:FindFirstChildOfClass("Humanoid")
    local Tag = (Humanoid and Humanoid:FindFirstChild(LocalPlayer.Name)) or Model:FindFirstChild(LocalPlayer.Name)
    return Tag and (Tag:IsA("IntValue") or Tag:IsA("NumberValue")) and Tag.Value > 0
end

-- นับเฉพาะบอสทะเล (Sea Event / Sea Boss / Galleon) - มอนธรรมดาที่ตีตายแถวนั้นไม่นับ
Boss.ChestKinds = { SeaEvent = true, SeaBoss = true, Galleon = true }
function Boss.DropsChest(Model)
    local Key = Boss.KeyOf(Model)
    -- Third Sea sea events (Kraken / dragons / Eldritch Crab) leave no chest (measured 2026-11-22/29): waiting 45s for one
    -- after a Kraken only delayed the hop
    if Boss.Hops and Boss.Hops.Events[Key] then return false end
    return Boss.ChestKinds[Boss.KindOf[Key]] or Key:find("Galleon") ~= nil or Key:match("^Bandit Boss Tier %d+$") ~= nil
end

Boss.CampWait = { }
function Boss.CampAlive(Tier)
    for _, Folder in ipairs(Boss.Folders()) do
        for _, Model in ipairs(Folder:GetChildren()) do
            if (Model.Name == "Bandit Boss Tier " .. Tier or Model.Name == "Bandit Minion Tier " .. Tier) and Game.MobRoot(Model) then
                return true
            end
        end
    end
    return false
end

Boss.HitLife, Boss.GoneAlive = setmetatable({ }, { __mode = "k" }), 0.25
function Boss.CreditStep()
    local Now = os.clock()
    for _, Model in ipairs(Boss.Models()) do
        local Root, Humanoid = nil, nil
        if Boss.DropsChest(Model) then Root, Humanoid = Game.MobRoot(Model) end
        if Root and Boss.MyTag(Model) then
            Boss.Hit[Model] = Root.Position
            if Humanoid then Boss.HitLife[Model] = Humanoid.Health / math.max(Humanoid.MaxHealth, 1) end
        end
    end
    -- แคมป์ Minion: หีบโผล่เมื่อทั้งแคมป์ตาย -> บอสตายแล้วรอลูกน้อง tier เดียวกันหมดก่อนค่อยนับ (ระหว่างนี้ไม่ลอยรอหีบ)
    for Tier, Info in pairs(Boss.CampWait) do
        if not Boss.CampAlive(Tier) or Now - Info.Since > 600 then
            Boss.CampWait[Tier] = nil
            table.insert(Boss.Credit, { Pos = Info.Pos, At = Now, Since = Info.Since })
        end
    end
    for Model, Pos in pairs(Boss.Hit) do
        local Humanoid = Model.Parent and Model:FindFirstChildOfClass("Humanoid")
        local Tier = Model.Name:match("^Bandit Boss Tier (%d+)$")
        if Tier and (not Model.Parent or (Humanoid and Humanoid.Health <= 0)) then
            Boss.Hit[Model] = nil
            Boss.CampWait[Tier] = { Pos = Pos, Since = Now }
        elseif not Model.Parent and (Boss.HitLife[Model] or 0) > Boss.GoneAlive then
            -- removed with plenty of health = not a kill: Depth King's first model leaves Monster.Boss at ~95% when he
            -- wakes up and a new model comes back ~20 s later 700 studs away; counting it as a kill held the hub 45 s
            -- at the old spot waiting for a chest while the king fought on (measured 2026-12-01, user: "รอตอนเลือดเต็ม")
            Boss.Hit[Model], Boss.HitLife[Model] = nil, nil
        elseif not Model.Parent or (Humanoid and Humanoid.Health <= 0) then
            Boss.Hit[Model], Boss.HitLife[Model] = nil, nil
            table.insert(Boss.Credit, { Pos = Pos, At = Now, Area = Boss.SeaArea(Model.Name), Key = Boss.KeyOf(Model) })
            -- อีเวนต์ที่รออยู่ตายแล้ว = ไม่ต้องอยู่รอ 5 นาทีต่อ (เปิดหีบเสร็จก็ย้ายเซิร์ฟได้เลย)
            if Boss.KindOf[Boss.KeyOf(Model)] == "SeaEvent" then Boss.SeaSoonAt = nil end
        end
    end
    for I = #Boss.Credit, 1, -1 do
        if Now - Boss.Credit[I].At > Boss.CreditKeep then table.remove(Boss.Credit, I) end
    end
end

function Boss.ChestMine(Model, Part)
    local Seen = Boss.ChestSeen[Model]
    if not Seen then return false end
    for _, Each in ipairs(Boss.Credit) do
        if Seen >= (Each.Since or Each.At) - 5 and Seen - Each.At <= Boss.CreditWindow
            and ((Part.Position - Each.Pos).Magnitude <= Boss.CreditRange
                or (Each.Area and (Part.Position - Each.Area).Magnitude <= 1500)) then
            return true
        end
    end
    return false
end

-- ตีบอสทะเลตายแล้ว = อย่าเพิ่งไปไหน (ไม่ไล่ตัวอื่น / ไม่ย้ายเซิร์ฟ) ลอยรอที่จุดตายจนหีบของเราเกิดแล้วเปิดครบ
-- รอได้ไม่เกิน ChestHold วิ / เปิดได้แล้ว (server ยืนยัน ChestOpen) และไม่เหลือหีบของเรา = เลิกรอ
Boss.ChestHold, Boss.LastOpenAt = 45, -1e9
function Boss.ChestHoldPoint()
    if not Boss.ChestWanted() then return nil end
    local Last = Boss.Credit[#Boss.Credit]
    if not Last or os.clock() - Last.At > Boss.ChestHold or Boss.LastOpenAt > Last.At then return nil end
    -- Hydra fights in forms: one form's model dies (HP <= 0) and the next comes up with full HP under the same name.
    -- Measured 2026-12-09: the hub stood 1092 studs off "Opening chest" (no chest anywhere) while Hydra's next form
    -- was down to 22% = the same boss alive again is no kill, fight on
    if Last.Key and Boss.AliveKey(Last.Key) then return nil end
    return Last.Pos
end

function Boss.AliveKey(Name)
    for _, Folder in ipairs(Boss.Folders()) do
        for _, Model in ipairs(Folder:GetChildren()) do
            if Boss.KeyOf(Model) == Name then
                local _, Humanoid = Game.MobRoot(Model)
                if Humanoid and Humanoid.Health > 0 then return true end
            end
        end
    end
    return false
end

TrackConnection(workspace.ChildAdded:Connect(function(Model)
    if Boss.IsChest(Model) then Boss.ChestSeen[Model] = os.clock() end
end))
task.spawn(function()
    while Alive() do
        pcall(Boss.CreditStep)
        task.wait(0.5)
    end
end)

-- หีบบนเกาะของ Sea King (วัดสด 2026-11-15): ไม่ได้เกิดเป็น workspace.ChestN แต่เป็น
-- workspace.Island["Legacy Island4"].ChestSpawner.EpicChest (tag ChestReward, attr Name = SK_EpicChest, มี RootPart)
-- ห่างจุดตาย ~420 studs / ป้าย ClockTime นับถอยหลัง 5 นาที แล้วเกาะหายหลังถึง 0 ~30 วิ / เปิดแล้วหีบไม่หาย
-- -> ของเรา = อยู่ในโซนของบอสที่เราตีตาย (Each.Area) หรือใกล้จุดตาย / ยืนทับ touch = ได้ของทันที (ผู้ใช้ยืนยันสด)
--    แต่ server ไม่ส่ง ChestOpen กลับมาสำหรับหีบเกาะ -> touch ครบ IslandTouch วิ = ถือว่าเปิดแล้ว ไปต่อ
-- เปิดได้ด้วยการ "เดินชน" เท่านั้น (วัดสด 2026-11-15: ยืนนิ่ง / วาร์ปทับ / firetouchinterest = ไม่เปิด, Humanoid:MoveTo
-- จากห่าง 10 studs = เปิด) / ยืนยันด้วย RemoteEvent PeodizEvent("ChestOpen", { Target = หีบ }) ตามด้วย ChestAnim,
-- OpeningAura, Coins จางเป็น 1 / ลองครบ IslandTouch วิแล้วไม่ยืนยัน = ถือว่าเปิดแล้ว ไปต่อ
Boss.IslandTouch, Boss.WalkChest, Boss.Walk = 25, setmetatable({ }, { __mode = "k" }), nil
do
    local function Hook(Remote)
        TrackConnection(Remote.OnClientEvent:Connect(function(Kind, Data)
            if Kind ~= "ChestOpen" or type(Data) ~= "table" or typeof(Data.Target) ~= "Instance" then return end
            local _, Root = Game.Character()
            local Part = Data.Target:FindFirstChild("RootPart")
            -- เอฟเฟกต์อาจยิงให้ทุกคนแถวนั้น -> นับเฉพาะตอนเราอยู่ติดหีบ
            local Recent = Boss.ChestTouchAt[Data.Target] and os.clock() - Boss.ChestTouchAt[Data.Target] <= 3
            if Root and Part and Recent and (Root.Position - Part.Position).Magnitude < 30 then Boss.WatchChest(Data.Target) end
        end))
    end
    for _, Each in ipairs(ReplicatedStorage:GetDescendants()) do
        if Each:IsA("RemoteEvent") and Each.Name == "PeodizEvent" then Hook(Each) end
    end
end

-- หีบเล่นอนิเมชันเปิด (ChestAnim - เกมเล่นตอนได้ ChestOpen) = นับว่าเปิดแล้วทันที (ผู้ใช้ 2026-11-15)
-- ผูกเฉพาะหีบที่เรากำลังเปิด (ตอนเลือกเป็นเป้า) / Animator ยังไม่มี = ลองผูกใหม่รอบหน้า
Boss.ChestWatched = setmetatable({ }, { __mode = "k" })
function Boss.WatchChest(Model)
    if Boss.ChestWatched[Model] then return end
    -- Sea King / Hydra / Ghost Ship chests: "ChestAnim" / Depth King chests T1..T5 (measured 2026-11-23, T4 in
    -- Island["Gate of Behemoth 3"].Map): "Open" + an "Idle" that loops all the time (never counted)
    -- Depth King chests play "Open" by themselves the moment they appear (measured 2026-11-29: logged "T2 opened
    -- (animation)" at the kill, no loot, hub hopped) -> for them only the loot counts: Material changes while we are at it
    if not Model:FindFirstChild("ChestAnim") and Model:FindFirstChild("Open") then
        local Material = LocalPlayer:FindFirstChild("PlayerStats") and LocalPlayer.PlayerStats:FindFirstChild("Material")
        if not Material then return end
        Boss.ChestWatched[Model] = true
        TrackConnection(Material.Changed:Connect(function()
            local At = Boss.ChestTouchAt[Model]
            if Model.Parent and At and os.clock() - At <= 5 then Boss.ChestResult(Model, true, "loot") end
        end))
        return
    end
    local Anim = Model:FindFirstChild("ChestAnim")
    local Controller = Model:FindFirstChildOfClass("AnimationController")
    local Animator = Controller and Controller:FindFirstChildOfClass("Animator")
    if not (Anim and Animator) then return end
    Boss.ChestWatched[Model] = true
    local function Check(Track)
        local Played = Track.Animation
        -- ChestAnim playing = collected, nothing else counts (user 2026-11-23, same as the 2026-11-15 rule)
        if Played and (Played == Anim or Played.AnimationId == Anim.AnimationId) then
            Boss.ChestResult(Model, true, "animation")
        end
    end
    for _, Track in ipairs(Animator:GetPlayingAnimationTracks()) do Check(Track) end
    TrackConnection(Animator.AnimationPlayed:Connect(Check))
end

-- เดินชนหีบเกาะ: ทุก 2.5 วิ วาร์ปไปข้างหีบ 10 studs (วนรอบ 4 ทิศ) แล้ว MoveTo เข้าหา / ระหว่างนี้ Farm.Pin ไม่ตรึงตัว
function Boss.IslandWalk(Character, Root, Part)
    if not Boss.WalkChest[Part] then return false end
    local Humanoid = Character:FindFirstChildOfClass("Humanoid")
    if not Humanoid then return false end
    local Walk = Boss.Walk
    if not Walk or Walk.Part ~= Part then
        Walk = { Part = Part, Phase = 0, At = 0 }
        Boss.Walk = Walk
    end
    if os.clock() - Walk.At > 2.5 then
        Walk.Phase, Walk.At = Walk.Phase + 1, os.clock()
        local Angle = Walk.Phase * math.pi / 2
        Root.CFrame = CFrame.new(Part.Position + Vector3.new(math.cos(Angle) * 10, 3, math.sin(Angle) * 10), Part.Position)
        Root.AssemblyLinearVelocity = Vector3.zero
    end
    for _, Name in ipairs({ "HumanoidRootPart", "UpperTorso", "LowerTorso", "Torso" }) do
        local Each = Character:FindFirstChild(Name)
        if Each and Each:IsA("BasePart") then Each.CanCollide = true end
    end
    Humanoid:MoveTo(Part.Position)
    if Part.Parent and (Root.Position - Part.Position).Magnitude <= 15 then Boss.ChestTouchAt[Part.Parent] = os.clock() end
    return true
end
function Boss.IslandChestMine(Part)
    local Now = os.clock()
    for _, Each in ipairs(Boss.Credit) do
        if Now - Each.At <= Boss.CreditKeep and ((Part.Position - Each.Pos).Magnitude <= Boss.CreditRange
            or (Each.Area and (Part.Position - Each.Area).Magnitude <= 1500)) then
            return true
        end
    end
    return false
end

function Boss.IslandChest()
    local Island = workspace:FindFirstChild("Island")
    if #Boss.Credit == 0 then return nil end
    for _, Model in ipairs(game:GetService("CollectionService"):GetTagged("ChestReward")) do
        -- Sea King: Island["Legacy IslandN"].ChestSpawner.EpicChest / Hydra: Island["Sea King Thunder"].SeaBeastChest
        -- หีบ Depth King (Name T1..T5) อาจไม่อยู่ใต้ Island -> รับ ChestReward ทุกที่ ยกเว้นหีบโชว์ของร้านกาชา
        if Model:IsA("Model") and not Boss.ChestOpened[Model] and Model:IsDescendantOf(workspace)
            and not (Island and Island:FindFirstChild("Gacha Background") and Model:IsDescendantOf(Island["Gacha Background"])) then
            local Part = Model:FindFirstChild("RootPart")
            if Part and not Boss.ChestFailed[Model] and Boss.IslandChestMine(Part) and Boss.ChestAttempt(Model, Boss.IslandTouch) then
                Boss.WalkChest[Part] = true
                Boss.WatchChest(Model)
                return Part
            end
        end
    end
    return nil
end

function Boss.ChestTarget()
    if not Boss.ChestWanted() then return nil end
    local Island = Boss.IslandChest()
    if Island then return Island end
    for _, Model in ipairs(workspace:GetChildren()) do
        if Boss.IsChest(Model) and Model:FindFirstChild("ChestAnim") then
            local Part = Model:FindFirstChild("RootPart")
            -- หีบ Minion (workspace.Chest ไม่มีเลข) = เดินชน (วัดสด 2026-11-15: MoveTo จากห่าง 6 studs -> ChestOpen)
            local Walk = Model.Name == "Chest"
            if Part and not Boss.ChestOpened[Model] and not Boss.ChestFailed[Model] and Boss.ChestMine(Model, Part)
                and Boss.ChestAttempt(Model, Walk and 15 or 6) then
                if Walk then Boss.WalkChest[Part] = true end
                Boss.WatchChest(Model)
                return Part
            end
        end
    end
    return nil
end

function Boss.OpenChest(Part)
    local _, Root = Game.Character()
    if Part.Parent and Root and (Root.Position - Part.Position).Magnitude <= 15 then Boss.ChestTouchAt[Part.Parent] = os.clock() end
    if not (Root and firetouchinterest) or (Root.Position - Part.Position).Magnitude > 12 then return end
    pcall(firetouchinterest, Root, Part, 0)
    task.delay(0.1, function() pcall(firetouchinterest, Root, Part, 1) end)
end

function Boss.TimerSeconds(Text)
    if type(Text) ~= "string" then return nil end
    local H, M, S = Text:match("(%d+):(%d+):(%d+)")
    if H then return tonumber(H) * 3600 + tonumber(M) * 60 + tonumber(S) end
    M, S = Text:match("(%d+):(%d+)")
    return M and tonumber(M) * 60 + tonumber(S) or nil
end

function Boss.SeaEventWanted()
    local Wanted = { }
    -- Hop For Sea Event เปิดเดี่ยว ๆ (Auto Sea Event ปิด) ก็หาตามที่เลือกไว้ - เดิม Wanted ว่าง = ไม่ย้ายเลย
    if Config().AutoSeaEvent or Config().SeaEventHop then
        local List = Config().SeaEventList or { }
        if #List == 0 then List = Boss.ByKey.SeaEvent.Names end
        for _, Name in ipairs(List) do Wanted[Name] = true end
    end
    if Config().AutoSea3 and Sea.WantBlood and os.clock() - Sea.WantBlood < 10 then Wanted.SeaKing = true end
    for Key, At in pairs(Items.WantSea) do
        if os.clock() - At < 10 then Wanted[Key] = true end
    end
    if Items.WantGhost and os.clock() - Items.WantGhost < 10 then Wanted["Ghost Ship"] = true end
    return Wanted
end

-- Third Sea มีตัวนับเดียว ThirdSeaMonsterSpawnText (ไม่มี Sea King / Ghost Ship - วัดสด 2026-11-21) = อีเวนต์ทะเลของ Sea 3
-- -> อีเวนต์ Sea 3 ที่เลือก (หมวด Sea Event) นับตามตัวนับนี้
-- 2026-11-22: the marker says which monster is next + Serpent / Depth King / Galleons have their own timers (Hops.Timers)
function Boss.ThirdWanted(Wanted)
    local Keys = { }
    for Name in pairs(Wanted) do
        if Boss.Hops.Events[Name] then Keys[Name] = true end
    end
    if not Config().SeaEventHop then return Keys end
    for _, Id in ipairs({ "SeaBoss", "Galleon" }) do
        local Kind = Boss.ByKey[Id]
        if Config()[Kind.Toggle] then
            local List = Config()[Kind.List] or { }
            if #List == 0 then List = Kind.Names end
            for _, Name in ipairs(List) do Keys[Name] = true end
        end
    end
    return Keys
end

-- a timer at 0 = out: the model shows up 1s later for the sea monster (measured) / no model after this long = not here
Boss.OutAt = { }
Boss.OutWait, Boss.OutWaitOwn = 20, 120
function Boss.TimerStay(Keys, Minutes)
    Minutes = tonumber(Minutes) or tonumber(Config().SeaEventHopMinutes) or 5
    local Stay, Out = false, { }
    for _, Each in ipairs(Boss.Hops.Soon(Keys, Minutes)) do
        if Each.Left then
            Stay = true
        else
            local Id = Each.Key or "SeaMonster"
            Out[Id] = Boss.OutAt[Id] or os.clock()
            if os.clock() - Out[Id] < (Each.Event and Boss.OutWait or Boss.OutWaitOwn) then Stay = true end
        end
    end
    Boss.OutAt = Out
    return Stay
end

function Boss.ThirdHopStep(Wanted, Minutes, Extra)
    Minutes = tonumber(Minutes) or tonumber(Config().SeaEventHopMinutes) or 5
    local Keys = Boss.ThirdWanted(Wanted)
    if next(Wanted) == nil and next(Keys) == nil then return end
    for _, Id in ipairs({ "SeaEvent", "SeaBoss", "Galleon" }) do
        for _, Each in ipairs(Boss.Alive(Boss.ByKey[Id], true)) do
            if Keys[Each.Key] then return end
        end
    end
    if Boss.ChestTarget() or Boss.ChestHoldPoint() then return end
    if Boss.TimerStay(Keys, Minutes) then return end
    if Boss.HereBetter(Keys, Minutes) then return end
    for Key in pairs(Keys) do Wanted[Key] = true end
    pcall(Boss.QueueSeaHop, Wanted, Minutes)
    local Age = Boss.MergeHop(Boss.Hops.AgeOptions(Keys, Minutes), Extra)
    Boss.Hop(Age and "No sea boss soon - hopping to a server where it spawns soon"
        or next(Keys) and "No sea boss soon - hopping server" or "No sea event timer in this sea - hopping server", Age)
end
-- Minutes / Extra: Items passes its own Boss Spawn Within + rare-clock hop options (Hop For Sea Event = nil = its slider)
function Boss.SeaEventHopStep(Minutes, Extra)
    if Sea.BusyAt and os.clock() - Sea.BusyAt < 15 then return end
    if not Boss.HopReady() then return end
    Minutes = tonumber(Minutes) or tonumber(Config().SeaEventHopMinutes) or 5
    local Wanted = Boss.SeaEventWanted()
    if ReplicatedStorage:GetAttribute("ThirdSeaMonsterSpawnText") ~= nil then return Boss.ThirdHopStep(Wanted, Minutes, Extra) end
    if next(Wanted) == nil then return end
    for _, Each in ipairs(Boss.Alive(Boss.ByKey.SeaEvent, true)) do
        if Wanted[Each.Key] then return end
    end
    if Boss.ChestTarget() or Boss.ChestHoldPoint() then return end

    local KingText, GhostText = ReplicatedStorage:GetAttribute("SeaMonsterSpawnText"), ReplicatedStorage:GetAttribute("GhostShipSpawnText")
    -- ทะเลนี้ไม่มีตัวนับเลย (Sea 1) = ไม่รู้ว่าจะเกิดตอนไหน -> ย้ายเลย (ผู้ใช้ 2026-11-21)
    if KingText == nil and GhostText == nil then
        pcall(Boss.QueueSeaHop, Wanted, Minutes)
        return Boss.Hop("No sea event timer in this sea - hopping server", Extra)
    end
    if next(Wanted) == nil then return end
    -- ตัวนับ SeaMonsterSpawnText ใช้ร่วม Sea King / Hydra (attr Hydra = รอบนี้เป็น Hydra) -> นับเฉพาะตัวที่เลือก
    -- ตัวที่ไม่ได้เลือกกำลังจะเกิด / ออกแล้ว = ไม่อยู่รอ ย้ายเลย (ผู้ใช้ 2026-11-15)
    local Hydra = ReplicatedStorage:GetAttribute("Hydra") == true
    local KingKey = Hydra and "HydraSeaKing" or "SeaKing"
    if Wanted[KingKey] and Boss.SeaSearchPoint() then return end
    local Monster = Boss.TimerSeconds(KingText)
    local Ghost = Boss.TimerSeconds(GhostText)
    if not (Monster or Ghost) then return end
    local Soon, SoonKey = nil, nil
    if Monster and Wanted[KingKey] then Soon, SoonKey = Monster, KingKey end
    if Ghost and Wanted["Ghost Ship"] and (not Soon or Ghost < Soon) then Soon, SoonKey = Ghost, "Ghost Ship" end
    -- ตัวนับถึง 0 แล้วรีเซ็ตเป็นรอบใหม่ก่อนตัวบอสโผล่ (วัดสด: hub ย้ายหนีตอนเหลือ 00:00:08) -> เคยใกล้เกิดภายใน
    -- 5 นาทีที่ผ่านมา = อยู่ต่อ / หีบที่ยังไม่ได้เปิด = อยู่ต่อ
    if Soon and Soon <= Minutes * 60 then
        Boss.SeaSoonAt, Boss.SeaSoonKey = os.clock(), SoonKey
        return
    end
    -- เคยใกล้เกิดภายใน 5 นาที = อยู่ต่อ เฉพาะตัวที่ยังเลือกอยู่ และรอบ Sea King / Hydra ยังเป็นตัวเดิม
    -- (นับถึง 0 แล้วรอบนี้กลายเป็น Hydra ที่ไม่ได้เลือก = ย้าย)
    if Boss.SeaSoonAt and os.clock() - Boss.SeaSoonAt < 300 then
        local Key = Boss.SeaSoonKey
        local King = Key == "SeaKing" or Key == "HydraSeaKing"
        -- ...and not dead: the timer keeps saying UNLEASHED after the kill, so this held us 5 min on a dead Sea King's
        -- island (user 2026-11-23 "sea king มันตายแล้ว")
        if Wanted[Key] and not (King and (Key ~= KingKey or Boss.SeaKingDead())) then return end
        Boss.SeaSoonAt = nil
    end
    if Boss.ChestTarget() or Boss.ChestHoldPoint() then return end
    -- user 2026-12-09: like Depth King - a server whose recorded timer is due soonest (Hops.Learn writes every server's
    -- timers down), else a server not seen yet; nothing better in the list = wait here
    if Boss.HereBetter(Wanted, Minutes) then return end
    pcall(Boss.QueueSeaHop, Wanted, Minutes)
    local Age = Boss.MergeHop(Boss.Hops.AgeOptions(Wanted, Minutes), Extra)
    Boss.Hop("No sea event soon - hopping server", Age)
end
BossUi.SeaHop = Loop("SeaEventHop", "SeaEventHop", 2, Boss.SeaEventHopStep)

-- Items: ของที่เลือกเหลือแต่ "รอ" (บอสยังไม่เกิด / Hydra / Sea King / เรือผี) -> ย้ายเซิร์ฟ
--   ทุกบอสที่รู้เวลาเกิด ใช้ Boss Spawn Within ของหน้า Items (Items.Within) แยกจาก Spawn Within ของ Sea Event:
--   อีเวนต์ทะเล (ตัวนับของเกม) / Depth King / บอสทะเล Sea 3 (marker) / บอสหายาก (นาฬิกาเซิร์ฟ ServerCreatedAt)
--   = เกิดภายในเวลาที่เลือก = อยู่ต่อ ไม่งั้นย้ายไปเซิร์ฟที่เกิดภายในเวลานั้น
--   (Bushido Ape = นาฬิกาเดียวกัน Offset 3013 = DAY 3 18:00) / บอสอื่น (ไม่รู้เวลาเกิด) = ย้ายเลย
function Items.HopStep()
    if not (Items.AnyOn() and Items.WaitSince and Items.StepAt and os.clock() - Items.StepAt < 5) then return end
    -- a boss we summoned in this server is still on its way = stay (user 2026-11-29: summoned, then hopped at once)
    if Boss.AnySummoned() then return end
    if Sea.BusyAt and os.clock() - Sea.BusyAt < 15 then return end
    if Boss.ChestTarget() or Boss.ChestHoldPoint() then return end
    local Minutes = Items.Within()
    -- rare bosses: this server's clock spawns one within the window (or just did) = stay
    local Clocks = Items.RareWanted()
    local Born = tonumber(ReplicatedStorage:GetAttribute("ServerCreatedAt"))
    if Born then
        for _, Clock in ipairs(Clocks) do
            local In = Boss.RareIn(Clock.Every, Born, os.time(), Clock.Offset)
            if In <= Minutes * 60 or Clock.Every - In <= Boss.RareGrace then
                local Key = Clock.Name .. math.floor((os.time() + In) / 60)
                if Items.RareNoted ~= Key then
                    Items.RareNoted = Key
                    Library:Notify("Valkyrie Hub", ("%s spawns in %s - waiting here"):format((Clock.Name:gsub(" %[.*", "")), Items.TimeText(In)), 5)
                end
                return
            end
        end
    end
    local Rare = Items.RareOptions(Clocks, Minutes)
    for _, At in pairs(Items.WantSea) do
        if os.clock() - At < 10 then return Boss.SeaEventHopStep(Minutes, Rare) end
    end
    -- รอ Depth King: เซิร์ฟนี้ใกล้เกิด (ภายใน Boss Spawn Within) / ออกแล้ว = อยู่ต่อ ไม่งั้นย้ายเลย
    if Items.WantDepth and os.clock() - Items.WantDepth < 10 then
        if Items.DepthSoon() or Boss.HereBetter({ ["Depth King"] = true }, Minutes) then return end
        return Boss.Hop("Depth King not soon - hopping server",
            Boss.MergeHop(Boss.Hops.AgeOptions({ ["Depth King"] = true }, Minutes), Rare))
    end
    if Items.WantSeaBoss and os.clock() - Items.WantSeaBoss < 10 then
        if Items.SeaBossStay(Items.KioruKeys or { }) or Boss.HereBetter(Items.KioruKeys or { }, Minutes) then return end
        return Boss.Hop("Sea boss not soon - hopping server",
            Boss.MergeHop(Boss.Hops.AgeOptions(Items.KioruKeys or { }, Minutes), Rare))
    end
    -- บอสอื่นไม่มีข้อมูลว่าจะเกิดตอนไหน = ย้ายเลย ไม่ต้องรอ (ผู้ใช้ 2026-11-21)
    if not Boss.HopReady() then return end
    Boss.Hop(Rare and "Item boss not soon - hopping to a server where it spawns soon" or "Item boss not here - hopping server", Rare)
end
Items.Hop = Loop("ItemHop", "ItemHop", 1, Items.HopStep)

BossUi.Summon = Loop("BossSummon", "AutoSummonBoss", 5, Boss.SummonStep)
BossUi.Skull = Loop("SkullSummon", "SummonSkullKing", 10, Boss.SkullStep)
BossUi.After = { AutoSummonBoss = BossUi.Summon.Start, SummonSkullKing = BossUi.Skull.Start, SkullFarmCandy = function() pcall(Sea.Start) end }

BossUi.Hints = {
    Quest = "Quest bosses respawn in 30-40s",
    Rare = "World bosses that show up rarely (First / Second / Third Sea)",
    Summon = "Summoned with their item at the quest NPC (Second Sea), then fought",
    SeaEvent = "Sea events with a game timer: Sea King, Hydra, Ghost Ship (Second Sea) / Third Sea monster",
    SeaBoss = "Serpent and Depth King have their own timers in the Third Sea / Kraken Tentacle is summoned at the altar",
    Galleon = "Galleons only sail in the Third Sea",
    Halloween = "Skull King = Second Sea (200 Candy) / Jack o lantern = Third Sea (spawns every hour)",
}

-- เปิด/ปิดจากหน้าต่าง = ยิง toggle ใน hub (ปุ่มขยับตาม + callback) แล้วกันพลาดด้วยการเขียน config เอง
function BossUi.SetToggle(Key, Value)
    Value = Value and true or false
    local Set = Library.SetFlags["KL" .. Key]
    if Set then pcall(Set, Value) end
    if Config()[Key] ~= Value then
        Config()[Key] = Value
        SaveConfiguration()
        Farm.Refresh()
    end
    if Value and BossUi.After[Key] then BossUi.After[Key]() end
    if Key == "AutoHalloweenBoss" and BossUi.Halloween then pcall(BossUi.Halloween.Sync) end
end

function BossUi.Status()
    local Status = { }
    for _, Folder in ipairs(Boss.Folders()) do
        for _, Model in ipairs(Folder:GetChildren()) do
            local Root, Humanoid = Game.MobRoot(Model)
            if Root then
                local Key = Boss.KeyOf(Model)
                local Percent = Humanoid and math.floor(Humanoid.Health / math.max(Humanoid.MaxHealth, 1) * 100 + 0.5) or 100
                Status[Key] = math.max(Status[Key] or 0, Percent)
            end
        end
    end
    return Status
end

function BossUi.SeaParts()
    local Monster, MonsterTime, GhostTime, ThirdTime = Boss.SeaTimers()
    return {
        { Monster, MonsterTime },
        { "Ghost Ship", GhostTime },
        { "Sea Monster", ThirdTime },
    }
end

function BossUi.TimerText(Left)
    if not Left then return Library.Tr("Out now") end
    if Left < 60 then return Library.Tr("%d sec"):format(Left) end
    local Minutes = math.ceil(Left / 60)
    if Minutes < 60 then return Library.Tr("%d min"):format(Minutes) end
    return Library.Tr("%d h %d min"):format(Minutes // 60, Minutes % 60)
end

function BossUi.TimerColor(Left)
    if not Left then return DC.Good end
    if Left <= (tonumber(Config().SeaEventHopMinutes) or 5) * 60 then return BossUi.SoonColor end
    return DC.Muted
end
BossUi.SoonColor = Color3.fromRGB(250, 204, 21)

---- Status strip: on top of the Sea Event / Auto Boss / Halloween pages ----
--
-- The same box as a section (its colours follow the theme): the header says what the hub is doing, under it one
-- column a boss = picture, name, time left or HP. Bright + coloured line = the hub will fight it, faded = it will not.
BossUi.StatusMax, BossUi.StatusCell = 6, 5
BossUi.StatusViews = {
    Sea = { Kinds = { "SeaEvent", "SeaBoss", "Galleon" } },
    Boss = { Kinds = { "Quest", "Rare", "Summon" }, ListPicks = true },
    Halloween = { Kinds = { "Halloween" } },
}

function BossUi.StatusPicked(Key, Kind)
    if not (Kind and Config()[Kind.Toggle]) then return false end
    local List = Config()[Kind.List] or { }
    if #List == 0 then return true end
    if Key then return table.find(List, Key) ~= nil end
    -- sea monster whose marker is not here yet
    for Name in pairs(Boss.Hops.Events) do
        if table.find(List, Name) then return true end
    end
    return false
end

-- every boss with a timer in this sea / { Key, Left = seconds, nil = out }
function BossUi.StatusTimers()
    local List = table.clone(Boss.Hops.Timers())
    if Game.SeaIndex() ~= 2 then return List end
    local Monster, MonsterTime, GhostTime = Boss.SeaTimers()
    for _, Each in ipairs({ { Monster == "Hydra" and "HydraSeaKing" or "SeaKing", MonsterTime }, { "Ghost Ship", GhostTime } }) do
        if Each[2] ~= nil then table.insert(List, { Key = Each[1], Left = Boss.Hops.Seconds(Each[2]) }) end
    end
    return List
end

-- one pass over the mob folders (Boss.Alive a category = 3 passes: 15ms a second in the obf build)
function BossUi.StatusAlive(InView)
    local ByName, Out = { }, { }
    for _, Kind in pairs(InView) do
        for _, Name in ipairs(Kind.Names or { }) do ByName[Name] = Kind end
    end
    for _, Folder in ipairs(Boss.Folders()) do
        local Where = Folder.Name
        local Quest = Where == "Boss" and InView.Quest
        local Crew = Where == "GhostMonster"
        for _, Model in ipairs(Folder:GetChildren()) do
            local Key = Crew and "Ghost Ship" or Model.Name
            local Kind = ByName[Key] or (Quest and not Boss.KindOf[Key] and not Key:find("^Dummy") and Quest)
            if Kind then
                local Root, Humanoid = Game.MobRoot(Model)
                if Root then table.insert(Out, { Key = Key, Kind = Kind, Humanoid = Humanoid }) end
            end
        end
    end
    return Out
end

function BossUi.StatusData(View)
    local ById, InView = { }, { }
    local On, EventUp = false, false
    local function Add(Key, Kind)
        local Id = Key or "SeaMonster"
        if not ById[Id] then ById[Id] = { Id = Id, Key = Key, Kind = Kind, Picked = BossUi.StatusPicked(Key, Kind) } end
        return ById[Id]
    end
    for _, Name in ipairs(View.Kinds) do
        local Kind = Boss.ByKey[Name]
        InView[Name] = Kind
        if Config()[Kind.Toggle] then
            On = true
            if View.ListPicks then
                for _, Key in ipairs(Config()[Kind.List] or { }) do Add(Key, Kind) end
            end
        end
    end
    for _, Each in ipairs(BossUi.StatusAlive(InView)) do
        local Item = Add(Each.Key, Each.Kind)
        local Health = Each.Humanoid and Each.Humanoid.Health / math.max(Each.Humanoid.MaxHealth, 1) or 1
        Item.Percent = math.max(Item.Percent or 0, math.clamp(math.ceil(Health * 100), 0, 100))
        if Boss.Hops.Events[Each.Key] then EventUp = true end
    end
    if View == BossUi.StatusViews.Halloween then
        if Config().SummonSkullKing or Config().SkullFarmCandy then On = true end
        if Game.SeaIndex() == 2 then Add("Skull King", InView.Halloween).Candy = Boss.MaterialCount("Candy") end
    end
    for _, Each in ipairs(BossUi.StatusTimers()) do
        local Kind = InView[Each.Key and Boss.KindOf[Each.Key] or "SeaEvent"]
        if Kind and (Each.Key or not EventUp) then
            local Item = Add(Each.Key, Kind)
            Item.Timed, Item.Left = true, Each.Left
        end
    end

    local List = { }
    for _, Item in pairs(ById) do
        Item.Out = Item.Percent ~= nil or (Item.Timed and not Item.Left) or false
        Item.Rank = Item.Out and -1 or (Item.Left or math.huge)
        Item.Name = Item.Key and Boss.Display(Item.Key) or "Sea Monster"
        Item.Level = View.ListPicks and Item.Key and Game.MobLevel(Item.Key) or 0
        table.insert(List, Item)
    end
    table.sort(List, function(A, B)
        if A.Rank ~= B.Rank then return A.Rank < B.Rank end
        if A.Picked ~= B.Picked then return A.Picked end
        -- many quest bosses up at once = the highest levels are the ones shown
        if A.Level ~= B.Level then return A.Level > B.Level end
        return A.Id < B.Id
    end)
    local First
    for _, Item in ipairs(List) do
        if Item.Picked and Item.Rank ~= math.huge then
            First = Item
            break
        end
    end
    -- no room = the latest one the hub will not fight goes first
    while #List > BossUi.StatusMax do
        local Drop = #List
        for Index = #List, 1, -1 do
            if not List[Index].Picked then
                Drop = Index
                break
            end
        end
        table.remove(List, Drop)
    end

    local Fighting
    local Target = Farm.Running and Farm.Target
    if Target and Target.Parent then
        for _, Kind in pairs(InView) do
            if Boss.Match(Kind, Target) then Fighting = Boss.KeyOf(Target) end
        end
    end
    return { List = List, First = First, On = On, Fighting = Fighting }
end

-- header text, its theme colour role / Color
function BossUi.StatusLine(View, Data)
    if Data.Fighting then return Library.Tr("Fighting %s"):format(Boss.Display(Data.Fighting)), DC.Good end
    if View == BossUi.StatusViews.Sea and Farm.Running and Farm.Chest then return Library.Tr("Opening chest"), DC.Good end
    if not Data.On then return Library.Tr("Off"), "text_info" end
    if Boss.Hops.Busy then return Library.Tr("Changing server"), "accent" end
    local First = Data.First
    if not First then return Library.Tr("No picked boss here"), "text_info" end
    local Name = Library.Tr(First.Name)
    if First.Out then return Name .. "  ·  " .. Library.Tr("Out now"), DC.Good end
    return Library.Tr("Waiting for %s"):format(Name) .. "  ·  " .. BossUi.TimerText(First.Left), "accent"
end

function BossUi.BuildStatus(Page, View)
    local New, Label = Ui.New, Ui.Label
    local Root = Page.Columns[1].items["column"].Parent.Parent
    -- written in the library's base colours (create turns them into the theme), Render repaints them: the library only
    -- holds them weakly, so its own repaint lost them on a theme change
    local function Box(Props, Radius)
        Props.Name, Props.BorderSizePixel = "\0", 0
        local Frame = LibraryMilenium:create("Frame", Props)
        if Radius then Ui.Round(Radius).Parent = Frame end
        return Frame
    end
    local Outline = Box({ Parent = Root, LayoutOrder = -1, BackgroundColor3 = Color3.fromRGB(25, 25, 29), Size = UDim2.new(1, 0, 0, 122) }, 10)
    New("UIFlexItem", { Parent = Outline, FlexMode = Enum.UIFlexMode.None })
    local Inline = Box({ Parent = Outline, BackgroundColor3 = Color3.fromRGB(22, 22, 24), Position = UDim2.new(0, 1, 0, 1), Size = UDim2.new(1, -2, 1, -2) }, 10)
    local Head = Box({ Parent = Inline, BackgroundColor3 = Color3.fromRGB(19, 19, 21), Size = UDim2.new(1, 0, 0, 28) }, 7)
    local Rule = Box({ Parent = Head, BackgroundColor3 = Color3.fromRGB(36, 36, 37), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 1) })

    local Title = Label({ Parent = Head, Text = "Status", TextSize = 12, Position = UDim2.new(0, 12, 0, 1), Size = UDim2.new(0.3, 0, 1, 0) })
    local Doing = Label({
        Parent = Head, Text = "", TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Right,
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 1), Size = UDim2.new(0.7, -16, 1, 0),
    })
    local Empty = Label({
        Parent = Inline, Text = "", TextSize = 12, Visible = false, TextXAlignment = Enum.TextXAlignment.Center,
        Position = UDim2.new(0, 0, 0, 29), Size = UDim2.new(1, 0, 0, 31),
    })
    local Row = New("Frame", { Parent = Inline, BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.new(0, 4, 0, 29), Size = UDim2.new(1, -8, 1, -29) }, {
        New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
    })

    local Cells = { }
    local function Cell(Item)
        local Frame = New("Frame", { Parent = Row, BackgroundTransparency = 1, BorderSizePixel = 0 })
        local Picture = New("Frame", {
            Parent = Frame, BackgroundColor3 = RX.Bg, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 0, 7), Size = UDim2.new(0, 42, 0, 42),
        }, { Ui.Round(8) })
        BossArt.Draw(Picture, Item.Key or "Sea Monster")
        local Each = { Frame = Frame, Picture = Picture, Art = { } }
        for _, Child in ipairs(Picture:GetChildren()) do
            if Child:IsA("ImageLabel") or Child:IsA("ViewportFrame") then table.insert(Each.Art, Child) end
        end
        Each.Name = Label({
            Parent = Frame, Text = "", TextSize = 11, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Center,
            Position = UDim2.new(0, 3, 0, 51), Size = UDim2.new(1, -6, 0, 14),
        })
        Each.Value = Label({
            Parent = Frame, Text = "", FontFace = DC.Bold, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Center,
            Position = UDim2.new(0, 3, 0, 66), Size = UDim2.new(1, -6, 0, 16),
        })
        Each.Track = New("Frame", {
            Parent = Frame, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3), Size = UDim2.new(0, 42, 0, 2),
        })
        Each.Fill = New("Frame", { Parent = Each.Track, BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0) })
        Cells[Item.Id] = Each
        return Each
    end

    local function Render()
        local _, Theme = LibraryMilenium:get_theme()
        local Data = BossUi.StatusData(View)
        local Text, Color = BossUi.StatusLine(View, Data)
        Outline.BackgroundColor3, Inline.BackgroundColor3 = Theme.section_outline, Theme.section
        Head.BackgroundColor3, Rule.BackgroundColor3 = Theme.section_header, Theme.separator
        Title.Text, Title.TextColor3 = Library.Tr("Status"), Theme.text
        Doing.Text = Text
        Doing.TextColor3 = type(Color) == "string" and Theme[Color] or Color

        local Count, Seen = #Data.List, { }
        Outline.Size = UDim2.new(1, 0, 0, Count > 0 and 122 or 62)
        Empty.Visible, Row.Visible = Count == 0, Count > 0
        Empty.Text, Empty.TextColor3 = Library.Tr("No boss right now"), Theme.text_info
        for Order, Item in ipairs(Data.List) do
            local Each = Cells[Item.Id] or Cell(Item)
            Seen[Item.Id] = true
            Each.Frame.Visible, Each.Frame.LayoutOrder = true, Order
            Each.Frame.Size = UDim2.new(1 / math.max(Count, BossUi.StatusCell), 0, 1, 0)

            local Value, Tint
            if Item.Percent then
                Value, Tint = Item.Percent .. "%", DC.Good
            elseif Item.Timed then
                Value, Tint = BossUi.TimerText(Item.Left), BossUi.TimerColor(Item.Left)
            elseif Item.Candy then
                Value = ("%d/%d"):format(Item.Candy, Boss.SkullCandy)
                Tint = Item.Candy >= Boss.SkullCandy and DC.Good or DC.Muted
            else
                Value, Tint = Library.Tr("Not spawned"), DC.Muted
            end
            if Tint == DC.Muted then Tint = Item.Picked and Theme.text or Theme.text_info end
            Each.Value.Text, Each.Value.TextColor3 = Value, Tint
            Each.Name.Text = Library.Tr(Item.Name)
            Each.Name.TextColor3 = Item.Picked and Theme.text or Theme.text_info

            local Fade = (Item.Picked or Item.Out) and 0 or 0.5
            for _, Art in ipairs(Each.Art) do Art.ImageTransparency = Fade end
            Each.Picture.BackgroundTransparency = Fade
            -- alive = HP / else the line only marks what will be fought
            Each.Track.BackgroundColor3 = Theme.separator
            Each.Track.BackgroundTransparency = Item.Percent and 0 or 1
            Each.Fill.Visible = Item.Percent ~= nil or Item.Picked
            Each.Fill.BackgroundColor3 = Item.Percent and DC.Good or Theme.accent
            Each.Fill.Size = UDim2.new((Item.Percent or 100) / 100, 0, 1, 0)
        end
        for Id, Each in pairs(Cells) do
            if not Seen[Id] then Each.Frame.Visible = false end
        end
    end

    local Last = -math.huge
    local function Redraw() Last = -math.huge end
    if type(LibraryMilenium.language_callbacks) == "table" then table.insert(LibraryMilenium.language_callbacks, Redraw) end
    if type(LibraryMilenium.theme_callbacks) == "table" then table.insert(LibraryMilenium.theme_callbacks, Redraw) end
    task.spawn(function()
        local WasShown = false
        while Alive() do
            local Gui = LibraryMilenium["items"]
            local Shown = typeof(Gui) == "Instance" and Gui.Enabled and Root:IsDescendantOf(Gui)
            -- only the open page works: right away when it opens, then once a second
            if Shown and (not WasShown or os.clock() - Last >= 1) then
                Last = os.clock()
                local Ok, Err = pcall(Render)
                if not Ok then
                    warn("[ValkyrieHub] Status: " .. tostring(Err))
                    task.wait(10)
                end
            end
            WasShown = Shown
            task.wait(0.15)
        end
    end)
end

function BossUi.SeaLine()
    local Next = Boss.NextEvent()
    if Next then
        return ("%s: %s  ·  %s"):format(Library.Tr("Next spawn"), Next.Key and Boss.Display(Next.Key) or Library.Tr("Sea Monster"),
            BossUi.TimerText(Next.Left))
    end
    local Parts = { }
    for _, Each in ipairs(BossUi.SeaParts()) do
        if Each[2] then table.insert(Parts, Library.Tr(Each[1]) .. " " .. tostring(Each[2])) end
    end
    if #Parts == 0 then return Library.Tr("No sea event timer in this sea") end
    return Library.Tr("Next spawn") .. ": " .. table.concat(Parts, "  ·  ")
end

function BossUi.Button(Parent, Text, Props)
    local Button = Ui.New("TextButton", {
        Parent = Parent, AutoButtonColor = false, Text = Library.Tr(Text), FontFace = DC.Font, TextSize = 12, TextColor3 = DC.Muted,
        BackgroundColor3 = RX.Hover, AnchorPoint = Props.AnchorPoint, Position = Props.Position, Size = Props.Size,
    }, { Ui.Round(7), Ui.Border() })
    Button.MouseEnter:Connect(function() Ui.Tween(Button, { BackgroundColor3 = RX.Lift, TextColor3 = DC.Text }) end)
    Button.MouseLeave:Connect(function() Ui.Tween(Button, { BackgroundColor3 = RX.Hover, TextColor3 = DC.Muted }) end)
    return Button
end

-- หัวหน้า: ชื่อ + คำอธิบาย ซ้าย / สวิตช์ (ถ้ามี) ขวา
function BossUi.Header(Page, Title, Hint, Toggle)
    local Label = Ui.Label
    local Room = Toggle and 150 or 6
    Label({ Parent = Page, Text = Title, FontFace = DC.Bold, TextSize = 17, Size = UDim2.new(1, -Room, 0, 22) })
    Label({ Parent = Page, Text = Hint or "", TextSize = 12, TextColor3 = DC.Muted, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.new(0, 0, 0, 24), Size = UDim2.new(1, -Room, 0, 16) })
    if not Toggle then return nil end
    local Box = Ui.New("Frame", { Parent = Page, BackgroundColor3 = RX.Raised, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 3), Size = UDim2.new(0, 136, 0, 34) }, { Ui.Round(8), Ui.Border() })
    Label({ Parent = Box, Text = "Enabled", TextSize = 12, Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(1, -60, 1, 0) })
    local _, Render = Ui.Switch(Box, Toggle, function(Value) BossUi.SetToggle(Toggle, Value) end)
    return Render
end

function BossUi.CandyText()
    return ("%s %d/%d"):format(Library.Tr("Candy"), Boss.MaterialCount("Candy"), Boss.SkullCandy)
end

-- แถบข้อมูลใต้หัว (เวลาอีเวนต์ทะเล / Candy + เรียก Skull King)
function BossUi.InfoBar(Page, Top, Kind)
    local New, Label = Ui.New, Ui.Label
    if Kind.Key ~= "SeaEvent" and Kind.Key ~= "Halloween" then return Top, nil end
    local Bar = New("Frame", { Parent = Page, BackgroundColor3 = RX.Raised, Position = UDim2.new(0, 0, 0, Top), Size = UDim2.new(1, -6, 0, 36) }, { Ui.Round(8), Ui.Border() })
    local Text = Label({ Parent = Bar, Text = "", TextSize = 12, TextColor3 = DC.Good, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(1, -24, 1, 0) })
    local Renders = { }
    if Kind.Key == "SeaEvent" then
        table.insert(Renders, function() Text.Text = BossUi.SeaLine() end)
    else
        Text.Size = UDim2.new(1, -240, 1, 0)
        Label({ Parent = Bar, Text = "Summon Skull King (200 Candy)", TextSize = 12, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -56, 0, 0), Size = UDim2.new(0, 190, 1, 0), TextXAlignment = Enum.TextXAlignment.Right })
        local _, RenderSkull = Ui.Switch(Bar, "SummonSkullKing", function(Value) BossUi.SetToggle("SummonSkullKing", Value) end)
        table.insert(Renders, RenderSkull)
        table.insert(Renders, function()
            Text.Text = Library.Tr("Candy") .. ": " .. tostring(Boss.MaterialCount("Candy"))
        end)
    end
    local function Render() for _, Each in ipairs(Renders) do pcall(Each) end end
    Render()
    return Top + 44, Render
end

function BossUi.BuildKind(State, Page, Kind)
    local New, Tween, Label = Ui.New, Ui.Tween, Ui.Label
    local Key = Kind.List
    local Names = Boss.KindNames(Kind)
    local FilterKey = "Filter:Boss:" .. Kind.Key
    local View = { Filter = Popup.View(FilterKey) or "All", Search = "" }
    local Cards = { }
    local function Picked() return Config()[Key] or { } end
    local function Save(List)
        Config()[Key] = List
        SaveConfiguration()
        if Key == "HalloweenList" and BossUi.Halloween then pcall(BossUi.Halloween.Sync) end
    end

    local Timed = { }
    local RenderSwitch = BossUi.Header(Page, Kind.Name, BossUi.Hints[Kind.Key], Kind.Toggle)
    local Top, RenderInfo = BossUi.InfoBar(Page, 48, Kind)

    ---- แถบ Priority: บอสที่เลือกตามลำดับ ----
    local Strip = New("Frame", { Parent = Page, BackgroundColor3 = RX.Raised, Position = UDim2.new(0, 0, 0, Top), Size = UDim2.new(1, -6, 0, 46) }, { Ui.Round(8), Ui.Border() })
    Label({ Parent = Strip, Text = "Priority", FontFace = DC.Bold, TextSize = 12, Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(0, 70, 1, 0) })
    local Chips = New("ScrollingFrame", {
        Parent = Strip, BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.new(0, 84, 0, 0), Size = UDim2.new(1, -90, 1, 0),
        ScrollBarThickness = 2, ScrollBarImageColor3 = DC.Dim, ScrollingDirection = Enum.ScrollingDirection.X,
        AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(),
    }, { New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }) })
    local Empty = Label({ Parent = Strip, Text = "Nothing picked = fight every boss in this category (tap a card to pick)", TextSize = 12, TextColor3 = DC.Dim, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.new(0, 84, 0, 0), Size = UDim2.new(1, -96, 1, 0) })
    Top = Top + 54

    ---- แถบเครื่องมือ: กรอง / ค้นหา / เลือกทั้งหมด / ล้าง ----
    local Bar = New("Frame", { Parent = Page, BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, Top), Size = UDim2.new(1, -6, 0, 30) })
    local FilterBox = New("Frame", { Parent = Bar, BackgroundTransparency = 1, Size = UDim2.new(0, 226, 1, 0) })
    local Search
    if #Names > 8 then
        Search = New("TextBox", {
            Parent = Bar, BackgroundColor3 = RX.Raised, ClearTextOnFocus = false, Text = "", PlaceholderText = Library.Tr("Search"),
            PlaceholderColor3 = DC.Dim, TextColor3 = DC.Text, FontFace = DC.Font, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
            Position = UDim2.new(0, 232, 0, 0), Size = UDim2.new(1, -232 - 164, 1, 0),
        }, { Ui.Round(8), Ui.Border(), New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })
    end
    local AllButton = BossUi.Button(Bar, "Select All", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -80, 0, 0), Size = UDim2.new(0, 76, 1, 0) })
    local ClearButton = BossUi.Button(Bar, "Clear", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 76, 1, 0) })
    Top = Top + 38

    ---- การ์ดบอส ----
    local Grid = New("UIGridLayout", { CellSize = UDim2.new(0, 132, 0, 84), CellPadding = UDim2.new(0, 8, 0, 8), SortOrder = Enum.SortOrder.LayoutOrder })
    local Scroll = Ui.Scroller(Page, Grid, Top)
    local NoMatch = Label({ Parent = Page, Text = "No boss matches", TextSize = 12, TextColor3 = DC.Dim, TextXAlignment = Enum.TextXAlignment.Center, Visible = false, Position = UDim2.new(0, 0, 0, Top + 20), Size = UDim2.new(1, -6, 0, 18) })
    local function Columns()
        local Width = Scroll.AbsoluteSize.X / math.max(State.Scale and State.Scale.Scale or 1, 0.01) - 9
        local Count = math.max(2, math.floor((Width + 8) / 208))
        Grid.CellSize = UDim2.new(1 / Count, -math.ceil(8 * (Count - 1) / Count), 0, 84)
    end
    Scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(Columns)
    -- canvas โตทีหลัง (AutomaticCanvasSize) -> ดึงกลับบนสุดหลังจัดวางเสร็จ / ตอนเปิดหน้านี้
    local function ToTop()
        Scroll.CanvasPosition = Vector2.zero
        task.delay(0.1, function() Scroll.CanvasPosition = Vector2.zero end)
    end
    task.defer(function()
        Columns()
        task.wait()
        ToTop()
    end)
    Page:GetPropertyChangedSignal("Visible"):Connect(function() if Page.Visible then ToTop() end end)

    local RenderChips, RenderCards
    local function Changed()
        RenderChips()
        RenderCards()
    end

    local function Move(Name, Step)
        local List = table.clone(Picked())
        local At = table.find(List, Name)
        local To = At and math.clamp(At + Step, 1, #List)
        if not At or To == At then return end
        List[At], List[To] = List[To], List[At]
        Save(List)
        Changed()
    end

    function RenderChips()
        for _, Child in ipairs(Chips:GetChildren()) do
            if Child:IsA("GuiObject") then Child:Destroy() end
        end
        local List = Picked()
        Empty.Visible = #List == 0
        for Index, Name in ipairs(List) do
            local Chip = New("Frame", { Parent = Chips, LayoutOrder = Index, BackgroundColor3 = RX.Bg, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 0, 32) }, {
                Ui.Round(8), Ui.Border(0.8),
                New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
                New("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5) }),
            })
            local Badge = New("Frame", { Parent = Chip, LayoutOrder = 1, BackgroundColor3 = RX.Text, Size = UDim2.new(0, 20, 0, 20) }, { Ui.Round(10) })
            Label({ Parent = Badge, Text = tostring(Index), FontFace = DC.Bold, TextSize = 11, TextColor3 = RX.Bg, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 1, 0) })
            Label({ Parent = Chip, LayoutOrder = 2, Text = Boss.Display(Name), TextSize = 12, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0) })
            for Order, Each in ipairs({ { "‹", -1 }, { "›", 1 }, { "×", 0 } }) do
                local Button = New("TextButton", { Parent = Chip, LayoutOrder = 2 + Order, AutoButtonColor = false, BackgroundColor3 = RX.Raised, Text = Each[1], FontFace = DC.Bold, TextSize = 14, TextColor3 = DC.Muted, Size = UDim2.new(0, 22, 0, 22) }, { Ui.Round(6) })
                Button.MouseEnter:Connect(function() Tween(Button, { BackgroundColor3 = RX.Lift, TextColor3 = RX.Text }) end)
                Button.MouseLeave:Connect(function() Tween(Button, { BackgroundColor3 = RX.Raised, TextColor3 = DC.Muted }) end)
                Button.MouseButton1Click:Connect(function()
                    if Each[2] ~= 0 then return Move(Name, Each[2]) end
                    local Copy = table.clone(Picked())
                    local At = table.find(Copy, Name)
                    if At then table.remove(Copy, At) end
                    Save(Copy)
                    Changed()
                end)
            end
        end
    end

    function RenderCards()
        table.clear(Timed)
        for _, Each in ipairs(Boss.Hops.Timers()) do
            if Each.Key then Timed[Each.Key] = Each end
        end
        local Live, Shown = BossUi.Live or { }, 0
        local Query = string.lower(View.Search)
        for _, Card in ipairs(Cards) do
            local At = table.find(Picked(), Card.Name)
            local Percent = Live[Card.Name]
            local Visible = (View.Filter == "All" or (View.Filter == "Alive" and Percent ~= nil) or (View.Filter == "Picked" and At ~= nil))
                and (Query == "" or string.find(string.lower(Boss.Display(Card.Name)), Query, 1, true) ~= nil)
            Card.Frame.Visible = Visible
            if Visible then Shown = Shown + 1 end
            Card.Render(At, Percent, Timed[Card.Name])
        end
        NoMatch.Visible = Shown == 0
    end

    for Index, Name in ipairs(Names) do
        local Summon = Boss.Summons[Name]
        local Card = New("TextButton", { Parent = Scroll, LayoutOrder = Index, AutoButtonColor = false, Text = "", BackgroundColor3 = RX.Raised }, { Ui.Round(10) })
        local Edge = Ui.Border()
        Edge.Parent = Card
        -- รูปบอสซ้าย (หน้าจริงจากโมเดล / รูปของเกม / ตัวย่อ) - ข้อความขวา
        local Portrait = New("Frame", { Parent = Card, BackgroundColor3 = RX.Bg, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.new(0, 64, 0, 64) }, { Ui.Round(8), Ui.Border(0.94) })
        BossArt.Draw(Portrait, Name)
        Label({ Parent = Card, Text = Boss.Display(Name), FontFace = DC.Bold, TextSize = 12, TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.new(0, 84, 0, 11), Size = UDim2.new(1, -116, 0, 30) })
        local Level = Game.MobLevel(Name)
        local Sub = Label({ Parent = Card, Text = Level > 0 and ("Lv. " .. Level) or Library.Tr(Kind.Name), TextSize = 11, TextColor3 = DC.Dim, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.new(0, 84, 0, 43), Size = UDim2.new(1, -94, 0, 14) })
        local Dot = New("Frame", { Parent = Card, BackgroundColor3 = DC.Dim, Position = UDim2.new(0, 84, 1, -18), Size = UDim2.new(0, 6, 0, 6) }, { Ui.Round(9999) })
        local State2 = Label({ Parent = Card, Text = "", TextSize = 11, TextColor3 = DC.Dim, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.new(0, 96, 1, -24), Size = UDim2.new(1, -104, 0, 18) })
        local Badge = New("Frame", { Parent = Card, BackgroundColor3 = RX.Text, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.new(0, 20, 0, 20), BackgroundTransparency = 1 }, { Ui.Round(10) })
        local Mark = Label({ Parent = Badge, Text = "", FontFace = DC.Bold, TextSize = 11, TextColor3 = RX.Bg, TextTransparency = 1, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 1, 0) })
        local Plus = Label({ Parent = Card, Text = "+", FontFace = DC.Bold, TextSize = 16, TextColor3 = DC.Dim, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.new(0, 20, 0, 20) })
        local Hovered = false
        local function Render(At, Percent, Timer)
            local On = At ~= nil
            Tween(Edge, { Transparency = On and 0.45 or 0.92 })
            Tween(Card, { BackgroundColor3 = On and RX.Hover or (Hovered and RX.Lift or RX.Raised) })
            Tween(Badge, { BackgroundTransparency = On and 0 or 1 })
            Tween(Mark, { TextTransparency = On and 0 or 1 })
            Plus.Visible = not On
            if At then Mark.Text = tostring(At) end
            Dot.BackgroundColor3 = Percent and DC.Good or DC.Dim
            State2.Text = Percent and (Library.Tr("Alive") .. " · " .. Percent .. "%") or Library.Tr("Not spawned")
            State2.TextColor3 = Percent and DC.Good or DC.Dim
            if Timer and not Percent then
                State2.Text = BossUi.TimerText(Timer.Left)
                State2.TextColor3 = BossUi.TimerColor(Timer.Left)
                Dot.BackgroundColor3 = State2.TextColor3
            end
            if Summon then Sub.Text = Summon.Material .. " x" .. Boss.MaterialCount(Summon.Material) end
            if Name == "Skull King" then Sub.Text = BossUi.CandyText() end
        end
        local function Refresh() Render(table.find(Picked(), Name), (BossUi.Live or { })[Name], Timed[Name]) end
        Card.MouseEnter:Connect(function() Hovered = true Refresh() end)
        Card.MouseLeave:Connect(function() Hovered = false Refresh() end)
        Card.MouseButton1Click:Connect(function()
            local Copy = table.clone(Picked())
            local At = table.find(Copy, Name)
            if At then table.remove(Copy, At) else table.insert(Copy, Name) end
            Save(Copy)
            Changed()
        end)
        table.insert(Cards, { Name = Name, Frame = Card, Render = Render })
    end

    Ui.Segment(FilterBox, nil, { "All", "Alive", "Picked" }, 216, {
        Get = function() return View.Filter end,
        Set = function(Value)
            View.Filter = Value
            Popup.View(FilterKey, Value)
            RenderCards()
            ToTop()
        end,
    })
    if Search then
        Search:GetPropertyChangedSignal("Text"):Connect(function()
            View.Search = Search.Text
            RenderCards()
        end)
    end
    AllButton.MouseButton1Click:Connect(function()
        local Copy = table.clone(Picked())
        for _, Name in ipairs(Names) do
            if not table.find(Copy, Name) then table.insert(Copy, Name) end
        end
        Save(Copy)
        Changed()
    end)
    ClearButton.MouseButton1Click:Connect(function()
        Save({ })
        Changed()
    end)

    BossUi.Live = BossUi.Status()
    Changed()
    task.spawn(function()
        while Alive() and Page.Parent do
            task.wait(1)
            if State.Gui and State.Gui.Enabled and Page.Visible then
                BossUi.Live = BossUi.Status()
                RenderCards()
                if RenderSwitch then RenderSwitch() end
                if RenderInfo then RenderInfo() end
            end
        end
    end)
end

-- Priority window: drag a row to reorder (mouse: anywhere on the row / touch: the number grip, so swiping the list still
-- scrolls). Near the top / bottom edge the list scrolls by itself, so the last row can go to the top in one drag.
function BossUi.BuildPriority(State, Page)
    local New, Tween, Label = Ui.New, Ui.Tween, Ui.Label
    local P = Systems.Priority
    local UIS = game:GetService("UserInputService")
    local Tr = Library.Tr
    Label({ Parent = Page, Text = "Priority", FontFace = DC.Bold, TextSize = 17, Size = UDim2.new(1, -6, 0, 22) })
    local Step = 52
    local Scroll = Ui.Scroller(Page, New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }), 30)
    local Holder = New("Frame", { Parent = Scroll, BackgroundTransparency = 1, Size = UDim2.new(1, -2, 0, #P.Units * Step) })
    local Rows, Order, Drag = { }, P.Keys(), nil
    -- drag colors: the held row glows green, the empty slot it will drop into shows red
    local Held, Drop = DC.Good, Color3.fromRGB(239, 68, 68)
    local HeldFill = RX.Raised:Lerp(Held, 0.22)
    local Slot = New("Frame", { Parent = Holder, Visible = false, ZIndex = 0, BackgroundColor3 = Drop, BackgroundTransparency = 0.82, Size = UDim2.new(1, -4, 0, Step - 6) }, { Ui.Round(10) })
    New("UIStroke", { Parent = Slot, Color = Drop, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })

    local function Detail(Unit)
        if not P.On(Unit) then return Tr("Off"), DC.Dim end
        if Unit.Key == P.NowKey() then return Tr("RUNNING"), DC.Good end
        if Unit.Boss then
            local Alive = #Boss.Alive(Unit.Boss)
            return Tr("On") .. "  ·  " .. Alive .. " " .. Tr("alive"), Alive > 0 and DC.Good or DC.Muted
        end
        if Unit.Farm then return Config().AutoFarmLevel and Tr("Farm Level") or Tr("Farm Mob"), DC.Muted end
        return Tr("On"), DC.Muted
    end

    local function Place(Instant)
        for Position, Key in ipairs(Order) do
            local Row = Rows[Key]
            if Row then
                Row.Number.Text = tostring(Position)
                if Drag and Drag.Key == Key then
                    local Goal = { Position = UDim2.new(0, 0, 0, (Position - 1) * Step) }
                    if Instant or not Slot.Visible then Slot.Position = Goal.Position else Tween(Slot, Goal, 0.12) end
                else
                    local Goal = { Position = UDim2.new(0, 0, 0, (Position - 1) * Step) }
                    if Instant then Row.Frame.Position = Goal.Position else Tween(Row.Frame, Goal, 0.12) end
                end
            end
        end
    end

    local function Render()
        if not Drag then Order = P.Keys() end
        Place()
        for _, Key in ipairs(Order) do
            local Row, Unit = Rows[Key], P.ByKey[Key]
            if Row and Unit then
                local Text, Color = Detail(Unit)
                Row.Sub.Text, Row.Sub.TextColor3 = Text, Color
                Row.Title.TextColor3 = P.On(Unit) and DC.Text or DC.Muted
                if not (Drag and Drag.Key == Key) then Row.Stroke.Color = Unit.Key == P.NowKey() and DC.Good or RX.Raised end
                if Row.Switch then Row.Switch() end
            end
        end
    end

    local function Begin(Key, Input, Grip)
        if Drag then return end
        local Row = Rows[Key]
        Drag = { Key = Key, Row = Row, Input = Input, From = Input.Position, Pointer = Input.Position,
            StartY = Row.Frame.Position.Y.Offset, Canvas = Scroll.CanvasPosition.Y,
            Abs = Grip.AbsolutePosition.Y + Grip.AbsoluteSize.Y / 2 }
        Scroll.ScrollingEnabled = false
        Row.Frame.ZIndex = 5
        Row.Stroke.Color, Row.Stroke.Thickness = Held, 2
        Tween(Row.Frame, { BackgroundColor3 = HeldFill }, 0.1)
        Place(true)
        Slot.Visible = true
    end

    local function Finish()
        if not Drag then return end
        local Row = Drag.Row
        Drag = nil
        Slot.Visible = false
        Scroll.ScrollingEnabled = true
        Row.Frame.ZIndex = 1
        Row.Stroke.Thickness = 1
        Tween(Row.Frame, { BackgroundColor3 = RX.Raised }, 0.1)
        P.Save(Order)
        Render()
    end

    for _, Unit in ipairs(P.Units) do
        local Frame = New("Frame", { Parent = Holder, Active = true, BackgroundColor3 = RX.Raised, Size = UDim2.new(1, -4, 0, Step - 6) }, { Ui.Round(10) })
        local Stroke = New("UIStroke", { Parent = Frame, Color = RX.Raised, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
        local Grip = New("TextButton", { Parent = Frame, AutoButtonColor = false, BackgroundColor3 = RX.Hover, Text = "", Size = UDim2.new(0, 44, 1, 0) }, { Ui.Round(10) })
        local Number = Label({ Parent = Grip, Text = "", FontFace = DC.Bold, TextSize = 15, TextColor3 = RX.Text, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, 0, 1, 0) })
        local Title = Label({ Parent = Frame, Text = Unit.Name, FontFace = DC.Bold, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.new(0, 56, 0, 7), Size = UDim2.new(1, -128, 0, 18) })
        local Sub = Label({ Parent = Frame, Text = "", TextSize = 11, TextColor3 = DC.Muted, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.new(0, 56, 0, 26), Size = UDim2.new(1, -128, 0, 14) })
        local Switch
        if #Unit.Toggles == 1 then
            local SwitchBox = New("Frame", { Parent = Frame, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.new(0, 46, 0, 30) })
            Switch = select(2, Ui.Switch(SwitchBox, Unit.Toggles[1], function(Value)
                P.SetToggle(Unit.Toggles[1], Value)
                Render()
            end))
        end
        Grip.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                Begin(Unit.Key, Input, Grip)
            end
        end)
        Frame.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 then Begin(Unit.Key, Input, Grip) end
        end)
        Rows[Unit.Key] = { Frame = Frame, Stroke = Stroke, Number = Number, Title = Title, Sub = Sub, Switch = Switch }
    end

    TrackConnection(UIS.InputChanged:Connect(function(Input)
        if not Drag then return end
        if Input.UserInputType == Enum.UserInputType.MouseMovement or Input == Drag.Input then Drag.Pointer = Input.Position end
    end))
    TrackConnection(UIS.InputEnded:Connect(function(Input)
        if not Drag then return end
        if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input == Drag.Input then Finish() end
    end))
    TrackConnection(RunService.Heartbeat:Connect(function(Dt)
        if not Drag then return end
        if not (State.Gui and State.Gui.Enabled and Page.Visible) then Finish() return end
        local Scale = (State.Scale and State.Scale.Scale) or 1
        local Moved = Drag.Pointer.Y - Drag.From.Y
        -- pointer near an edge of the list = scroll it (faster the closer to the edge)
        local Pointer = Drag.Abs + Moved
        local Top, Bottom, Edge = Scroll.AbsolutePosition.Y, Scroll.AbsolutePosition.Y + Scroll.AbsoluteSize.Y, 56 * Scale
        local Push = 0
        if Pointer < Top + Edge then Push = -(Top + Edge - Pointer) elseif Pointer > Bottom - Edge then Push = Pointer - (Bottom - Edge) end
        if Push ~= 0 then
            local Max = math.max(0, Holder.AbsoluteSize.Y / Scale - Scroll.AbsoluteSize.Y / Scale + 8)
            local Y = math.clamp(Scroll.CanvasPosition.Y + Push / Scale * Dt * 12, 0, Max)
            Scroll.CanvasPosition = Vector2.new(0, Y)
        end
        local Y = math.clamp(Drag.StartY + Moved / Scale + (Scroll.CanvasPosition.Y - Drag.Canvas), 0, (#Order - 1) * Step)
        Drag.Row.Frame.Position = UDim2.new(0, 0, 0, Y)
        local Target = math.clamp(math.floor(Y / Step + 0.5) + 1, 1, #Order)
        local At = table.find(Order, Drag.Key)
        if At and Target ~= At then
            table.remove(Order, At)
            table.insert(Order, Target, Drag.Key)
            Place()
        end
    end))

    Place(true)
    Render()
    task.spawn(function()
        while Alive() and Page.Parent do
            task.wait(1)
            if not Drag and State.Gui and State.Gui.Enabled and Page.Visible then pcall(Render) end
        end
    end)
end

function BossUi.BuildRules(State, Page)
    local New, Label = Ui.New, Ui.Label
    BossUi.Header(Page, "Rules", "How Auto Boss picks and when it may stop your other farms")
    local Scroll = Ui.Scroller(Page, New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }), 50)
    local function Row(Order, Title, Description)
        local Frame = New("Frame", { Parent = Scroll, LayoutOrder = Order, BackgroundColor3 = RX.Raised, Size = UDim2.new(1, -2, 0, 58) }, { Ui.Round(10), Ui.Border() })
        Label({ Parent = Frame, Text = Title, FontFace = DC.Bold, TextSize = 13, Position = UDim2.new(0, 14, 0, 10), Size = UDim2.new(1, -270, 0, 18) })
        Label({ Parent = Frame, Text = Description, TextSize = 11, TextColor3 = DC.Dim, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.new(0, 14, 0, 29), Size = UDim2.new(1, -270, 0, 24) })
        return Frame
    end
    Ui.Segment(Row(1, "When Equal", "Several bosses of the same pick are up - which one goes first"), "BossTieRule", { "Most HP", "Least HP", "Nearest" })
    -- category order + boss vs farm moved to the Priority page (Stop Farm For Boss = a category above Auto Farm there)
    Row(2, "Category Order", "Which category goes first, and whether bosses stop Auto Farm, is set on the Priority page (General)")
end

function BossUi.KindTab(State, Key)
    local Kind = Boss.ByKey[Key]
    return { Kind.Name, function(Page) BossUi.BuildKind(State, Page, Kind) end, function()
        return Config()[Kind.Toggle], #Boss.Alive(Kind, true)
    end }
end

function BossConfig.MakeTabs()
    BossConfig.Count = #Boss.Names()
    return {
        BossUi.KindTab(BossConfig, "Quest"),
        BossUi.KindTab(BossConfig, "Rare"),
        BossUi.KindTab(BossConfig, "Summon"),
        { "Rules", function(Page) BossUi.BuildRules(BossConfig, Page) end },
    }
end

function SeaConfig.MakeTabs()
    return { BossUi.KindTab(SeaConfig, "SeaEvent"), BossUi.KindTab(SeaConfig, "SeaBoss"), BossUi.KindTab(SeaConfig, "Galleon") }
end

function HalloweenConfig.MakeTabs()
    return { BossUi.KindTab(HalloweenConfig, "Halloween") }
end

-- บอสเควสที่รู้จักเพิ่ม (เกิดใหม่) = สร้างหน้าต่าง Boss ใหม่ตอนเปิดครั้งถัดไป
function BossUi.Open(State, Tab)
    if State == BossConfig and State.Gui and State.Count ~= #Boss.Names() then Popup.Destroy(State) end
    Popup.Open(State, Tab)
end

local function BossToggle(Section, Name, Key, Description, Main)
    Section:Toggle({
        Main = Main,
        Name = Name,
        Description = Description,
        Flag = "KL" .. Key,
        Default = Config()[Key],
        Callback = function(Value)
            Config()[Key] = Value
            SaveConfiguration()
            Farm.Refresh()
            if Value and BossUi.After[Key] then BossUi.After[Key]() end
            if Value and Config().BossNotUp == "Farm & Summon" then pcall(Sea.Start) end
        end
    })
end

---- ============ Auto Boss Tab ============ ----

local BossPage = Pages.Boss
BossUi.BuildStatus(BossPage, BossUi.StatusViews.Boss)

local BossSection = BossPage:Section({ Name = "Boss", Icon = "skull", Side = 1 })
BossToggle(BossSection, "Auto Quest Boss", "AutoBoss", "Fight the picked quest bosses when they spawn, other farms wait meanwhile")
BossToggle(BossSection, "Auto Rare Boss", "AutoRareBoss", "Fight rare world bosses (King Samurai, Expert Swordman, Ms. Mother, Dragon) when they show up")
BossToggle(BossSection, "Auto Summon Boss", "AutoSummonBoss", "Summon the picked bosses with their item at the quest NPC, then fight them (Second Sea)")
BossSection:Toggle({
    Name = "Auto Summon Kaido",
    Description = "Farms Dragon's Orb from Elite Skeleton, summons Kaido (Dragon) at Skull Island and fights it, again and again. Bosses above it on the Priority page (Sea King...) go first, then fruits are collected",
    Flag = "KLAutoKaido",
    Default = Config().AutoKaido,
    Callback = function(Value)
        Config().AutoKaido = Value
        SaveConfiguration()
        if Value then Sea.Start() end
    end
})
BossSection:Dropdown({
    Name = "When Boss Not Up",
    Description = "A picked boss that can be summoned is not up: hop server, or farm its summon item here, summon it and fight it",
    Flag = "KLBossNotUp",
    Items = { "Hop Server", "Farm & Summon" },
    KeepOrder = true,
    Default = Config().BossNotUp == "Farm & Summon" and "Farm & Summon" or "Hop Server",
    Callback = function(Value)
        if Config().BossNotUp ~= Value then
            Config().BossNotUp = Value
            SaveConfiguration()
        end
        if Value == "Farm & Summon" and Boss.AnyOn() then pcall(Sea.Start) end
        pcall(Farm.Refresh)
    end
})
BossSection:Button({
    Name = "Boss Config",
    Callback = function() BossUi.Open(BossConfig) end
})
BossSection:Label("Pick bosses and their order - category order is on the Priority page", false)

local HopSection = BossPage:Section({ Name = "Server Hop", Icon = "shuffle", Side = 2 })
HopSection:Toggle({
    Name = "Hop When No Boss",
    Description = "Change server right away when no boss of the enabled categories (Boss, Sea Event, Halloween) is alive in this one",
    Flag = "KLBossHop",
    Default = Config().BossHop,
    Callback = function(Value)
        Config().BossHop = Value
        SaveConfiguration()
        if Value then BossUi.Hop.Start() end
    end
})

---- ============ Sea Event Tab ============ ----

local SeaEventPage = Pages.SeaEvent

local SeaEventSection = SeaEventPage:Section({ Name = "Sea Event", Icon = "waves", Side = 1 })
BossToggle(SeaEventSection, "Auto Sea Event", "AutoSeaEvent", "Fight timed sea events: Sea King / Hydra / Ghost Ship, Abyssal Tyrant / Drakenfyr / Deepsea Crusher / Chaos Kraken")
BossToggle(SeaEventSection, "Auto Sea Boss", "AutoSeaBoss", "Fight Serpent, Kraken Tentacle and Depth King")
BossToggle(SeaEventSection, "Auto Galleon", "AutoGalleon", "Fight Galleon bosses (Third Sea)")
SeaEventSection:Button({
    Name = "Sea Config",
    Callback = function() BossUi.Open(SeaConfig) end
})
SeaEventSection:Label("Pick sea bosses and their order", false)

BossUi.BuildStatus(SeaEventPage, BossUi.StatusViews.Sea)

local SeaHopSection = SeaEventPage:Section({ Name = "Server Hop", Icon = "shuffle", Side = 2 })
SeaHopSection:Toggle({
    Name = "Hop For Sea Event",
    Description = "Change server until a picked boss is up or due soon (Third Sea: each boss has its own timer)",
    Flag = "KLSeaEventHop",
    Default = Config().SeaEventHop,
    Callback = function(Value)
        Config().SeaEventHop = Value
        SaveConfiguration()
        if Value then BossUi.SeaHop.Start() end
    end
})
SeaHopSection:Slider({
    Name = "Spawn Within",
    Description = "Stay when a picked boss spawns within this many minutes",
    Flag = "KLSeaEventHopMinutes",
    Min = 1,
    Max = 30,
    Default = Config().SeaEventHopMinutes,
    Suffix = "m",
    Callback = function(Value)
        Config().SeaEventHopMinutes = Value
        SaveConfiguration()
    end
})

local SeaSettingSection = SeaEventPage:Section({ Name = "Chest Log", Icon = "package", Side = 2 })

---- ============ Halloween Tab ============ ----

local HalloweenPage = Pages.Halloween
BossUi.BuildStatus(HalloweenPage, BossUi.StatusViews.Halloween)

local HalloweenSection = HalloweenPage:Section({ Name = "Halloween", Icon = "ghost", Side = 1 })
-- one switch per boss (user 2026-12-10 "Halloween มันมีทั้ง 2,3 แยกด้วยว่าจะตีอันไหน"): Skull King lives in the Second Sea,
-- Jack o lantern in the Third. Both write Auto Halloween Boss + the Halloween pick list, so the Halloween Config window
-- and the website stay in step; Sea.Auto then travels to the sea of what is on
BossUi.Halloween = { Flags = { ["Skull King"] = "KLHalloweenSkull", ["Jack o lantern [Lv. 10000]"] = "KLHalloweenJack" } }
function BossUi.Halloween.On(Name)
    if not Config().AutoHalloweenBoss then return false end
    local List = Config().HalloweenList or { }
    return #List == 0 or table.find(List, Name) ~= nil
end
function BossUi.Halloween.Set(Name, Value)
    if BossUi.Halloween.Busy or BossUi.Halloween.On(Name) == Value then return end
    local Saved = Config().HalloweenList or { }
    local List = { }
    if Config().AutoHalloweenBoss then List = table.clone(#Saved > 0 and Saved or Boss.ByKey.Halloween.Names) end
    local At = table.find(List, Name)
    if Value and not At then table.insert(List, Name) end
    if not Value and At then table.remove(List, At) end
    Config().HalloweenList = List
    SaveConfiguration()
    BossUi.SetToggle("AutoHalloweenBoss", #List > 0)
    pcall(Farm.Refresh)
    BossUi.Halloween.Sync()
end
function BossUi.Halloween.Sync()
    BossUi.Halloween.Busy = true
    for Name, Flag in pairs(BossUi.Halloween.Flags) do
        local Set = Library.SetFlags[Flag]
        if Set and Library.Flags[Flag] ~= BossUi.Halloween.On(Name) then pcall(Set, BossUi.Halloween.On(Name)) end
    end
    BossUi.Halloween.Busy = false
end
for _, Each in ipairs({
    { "Auto Skull King (Sea 2)", "Skull King", "Fight Skull King when it is up - goes to the Second Sea by itself" },
    { "Auto Jack o lantern (Sea 3)", "Jack o lantern [Lv. 10000]", "Fight Jack o lantern when it spawns - goes to the Third Sea by itself" },
}) do
    HalloweenSection:Toggle({
        Name = Each[1],
        Description = Each[3],
        Flag = BossUi.Halloween.Flags[Each[2]],
        Default = BossUi.Halloween.On(Each[2]),
        Callback = function(Value) BossUi.Halloween.Set(Each[2], Value) end
    })
end
BossToggle(HalloweenSection, "Summon Skull King", "SummonSkullKing", "Summon Skull King with 200 Candy whenever it is not up (Second Sea)")
BossToggle(HalloweenSection, "Farm Material", "SkullFarmCandy", "Under 200 Candy = farm Candy at every spot that drops it, then summon Skull King and fight it")
HalloweenSection:Button({
    Name = "Halloween Config",
    Callback = function() BossUi.Open(HalloweenConfig) end
})
HalloweenSection:Label("Pick Halloween bosses and their order", false)

---- ============ Items Tab ============ ----
--
-- หน้าต่าง Items (แบบ Boss Config): แท็บ ดาบ / หมัด / เครื่องประดับ / ฮาคิ / เผ่า - การ์ดมีรูป (SwordList / AccessoriesList
-- .Image) + ระดับ + แหล่ง / กดการ์ด = เลือก-เอาออก (มีแล้ว = เลือกไม่ได้ + แจ้ง) / แถบ Priority = ลำดับที่ทำ (ทุกแท็บรวมกัน)
-- สวิตช์ Enabled = Auto Get Items (จ่าย Gem / Beli / วัตถุดิบเอง)
local ItemUi = { }
local ItemConfig = { Title = "Items", Subtitle = "Pick what to get" }
Systems.ItemConfig = { Stop = function() Popup.Destroy(ItemConfig) end }
BossUi.After.ItemAuto = function() Sea.Start() end

-- Icon = Lucide (swords / flame / shirt / eye / users)
ItemUi.Groups = {
    { Key = "Sword", Name = "Sword", Icon = 10734975692, Hint = "Sword quests plus every sword that drops or can be crafted" },
    { Key = "Melee", Name = "Melee", Icon = 10723376114, Hint = "Buy fighting styles, then their V2 / V3 quests" },
    { Key = "Accessory", Name = "Accessory", Icon = 10734952036, Hint = "Accessories from drops, sea chests and crafting" },
    { Key = "Haki", Name = "Haki", Icon = 10723346959, Hint = "Haki upgrade quests (Second Sea)" },
    { Key = "Race", Name = "Race", Icon = 10747373426, Hint = "Race V2 quests for your race (Second Sea)" },
    { Key = "Other", Name = "Other", Icon = 10747376349, Hint = "Fruit skills like Gear 4" },
}

function ItemUi.List(Group)
    Items.BuildFinder()
    local Quests, Found = { }, { }
    for _, Item in ipairs(Items.List) do
        if Item.Group == Group then table.insert(Item.Finder and Found or Quests, Item) end
    end
    table.sort(Found, function(A, B)
        local RankA, RankB = Items.Ranks[A.Tier] or 0, Items.Ranks[B.Tier] or 0
        if RankA ~= RankB then return RankA > RankB end
        return A.Name < B.Name
    end)
    for _, Item in ipairs(Found) do table.insert(Quests, Item) end
    return Quests
end

function ItemUi.Draw(Holder, Item)
    local Image = Item.Image or (Item.Art and Items.ImageOf(Item.Art))
    if Image then
        Ui.New("ImageLabel", { Parent = Holder, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Image = Image,
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -8, 1, -8) })
        return
    end
    local Out = ""
    for Word in Item.Name:gmatch("%a+") do
        if #Out < 2 then Out = Out .. Word:sub(1, 1):upper() end
    end
    Ui.Label({ Parent = Holder, Text = Out, FontFace = DC.Bold, TextSize = 15, TextColor3 = DC.Dim, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 1, 0) })
end

-- เรียกฟังก์ชันของเกม (_G.CheckAwakeClient ฯลฯ) แล้วเธรดหลุดสิทธิ์ -> แก้ UI ใน CoreGui ไม่ได้ / คืนสิทธิ์หลังเรียก
function ItemUi.Safe(Fn, ...)
    if not Fn then return nil end
    local Ok, Result = pcall(Fn, ...)
    pcall(setthreadidentity, 8)
    return Ok and Result or nil
end

function ItemUi.TierColor(Tier)
    local Colors = Game.Module("TierColor")
    local Color = Colors and Colors[Tier]
    return typeof(Color) == "Color3" and Color or DC.Dim
end

function ItemUi.Pick(Item, State, Changed)
    if ItemUi.Safe(Item.Owned) then
        Library:Notify("Valkyrie Hub", Library.Tr("You already have") .. " " .. Item.Name, 5)
        return
    end
    local On = not Items.On(Item)
    Items.Set(Item, On)
    Items.Said[Item.Key] = nil
    if On then
        -- ของก่อนหน้ายังไม่มี = ถามว่าจะไปทำให้เลยไหม (ผู้ใช้ 2026-11-15)
        local Missing = Items.Missing(Item)
        if #Missing > 0 and State then return ItemUi.Ask(State, Item, Missing, Changed) end
        local Blocked = ItemUi.Safe(Item.Check)
        if Blocked then Library:Notify(Item.Name, Blocked, 6) end
        if Config().ItemAuto then Sea.Start() end
    end
end

-- หน้าต่างเตือนกลางหน้าต่าง Items: รายการของที่ขาด + [ไปทำให้เลย] / [เอาแค่ชิ้นนี้]
function ItemUi.Ask(State, Item, Missing, Changed)
    if not State.Root then return end
    if State.Ask then State.Ask:Destroy() end
    local New, Label, Tween = Ui.New, Ui.Label, Ui.Tween
    local Shade = New("TextButton", { Parent = State.Root, AutoButtonColor = false, Text = "", BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), ZIndex = 50 }, { Ui.Round(12) })
    State.Ask = Shade
    local Card = New("Frame", { Parent = Shade, BackgroundColor3 = RX.Bg, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(0, 400, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, {
        Ui.Round(12), New("UIStroke", { Color = RX.Lift, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
        New("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18), PaddingTop = UDim.new(0, 16), PaddingBottom = UDim.new(0, 16) }),
        New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
    })
    local Warn = Color3.fromRGB(250, 204, 21)
    local Order = 0
    local function Line(Text, Props)
        Order = Order + 1
        Props = Props or { }
        Props.Parent, Props.LayoutOrder, Props.Text = Card, Order, Text
        Props.TextWrapped, Props.AutomaticSize, Props.Size = true, Enum.AutomaticSize.Y, UDim2.new(1, 0, 0, 0)
        return Label(Props)
    end
    Line("⚠ " .. Library.Tr("Missing requirements"), { FontFace = DC.Bold, TextSize = 16, TextColor3 = Warn })
    Line(Item.Name .. " " .. Library.Tr("needs these first:"), { TextSize = 13, TextColor3 = DC.Muted })
    local Manual = false
    for Index, Each in ipairs(Missing) do
        local Text = ("%d. %s"):format(Index, Each.Name)
        if not Each.Item then
            Manual = true
            Text = Text .. "  (" .. Library.Tr("do it by hand") .. ")"
        end
        Line(Text, { TextSize = 13, TextColor3 = Each.Item and DC.Text or DC.Dim })
    end
    Line(Manual and "Hub does the rest in this order, then this item. Go now?" or "Hub does them in this order, then this item. Go now?",
        { TextSize = 12, TextColor3 = DC.Dim })
    Order = Order + 1
    local Row = New("Frame", { Parent = Card, LayoutOrder = Order, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32) })
    local Go = New("TextButton", { Parent = Row, AutoButtonColor = false, Text = Library.Tr("Go do it now"), FontFace = DC.Bold, TextSize = 13,
        TextColor3 = RX.Bg, BackgroundColor3 = RX.Text, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0.5, -4, 1, 0) }, { Ui.Round(8) })
    local Only = BossUi.Button(Row, "Only this item", { Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(0.5, -4, 1, 0) })
    Tween(Shade, { BackgroundTransparency = 0.35 }, 0.15)
    local function Done()
        if State.Ask == Shade then State.Ask = nil end
        Shade:Destroy()
        if Changed then Changed() end
    end
    Go.MouseButton1Click:Connect(function()
        Items.AddNeeds(Item, Missing)
        BossUi.SetToggle("ItemAuto", true)
        Sea.Start()
        Library:Notify(Item.Name, Library.Tr("Doing the missing items first"), 5)
        Done()
    end)
    Only.MouseButton1Click:Connect(function()
        local Blocked = ItemUi.Safe(Item.Check)
        if Blocked then Library:Notify(Item.Name, Blocked, 6) end
        if Config().ItemAuto then Sea.Start() end
        Done()
    end)
end

function ItemUi.BuildGroup(State, Page, Group)
    local New, Tween, Label = Ui.New, Ui.Tween, Ui.Label
    local List = ItemUi.List(Group.Key)
    local FilterKey = "Filter:Item:" .. tostring(Group.Key)
    local View = { Filter = Popup.View(FilterKey) or "All", Search = "" }
    local Cards = { }

    local RenderSwitch = BossUi.Header(Page, Group.Name, Group.Hint, "ItemAuto")
    local Top = 48

    ---- แถบ Priority: ของที่เลือกทุกแท็บ ตามลำดับที่ทำ ----
    local Strip = New("Frame", { Parent = Page, BackgroundColor3 = RX.Raised, Position = UDim2.new(0, 0, 0, Top), Size = UDim2.new(1, -6, 0, 46) }, { Ui.Round(8), Ui.Border() })
    Label({ Parent = Strip, Text = "Priority", FontFace = DC.Bold, TextSize = 12, Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(0, 70, 1, 0) })
    local Chips = New("ScrollingFrame", {
        Parent = Strip, BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.new(0, 84, 0, 0), Size = UDim2.new(1, -90, 1, 0),
        ScrollBarThickness = 2, ScrollBarImageColor3 = DC.Dim, ScrollingDirection = Enum.ScrollingDirection.X,
        AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(),
    }, { New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }) })
    local Empty = Label({ Parent = Strip, Text = "Nothing picked yet (tap a card to pick)", TextSize = 12, TextColor3 = DC.Dim, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.new(0, 84, 0, 0), Size = UDim2.new(1, -96, 1, 0) })
    Top = Top + 54

    ---- แถบเครื่องมือ: กรอง / ค้นหา / เลือกทั้งหมด / ล้าง ----
    local Bar = New("Frame", { Parent = Page, BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, Top), Size = UDim2.new(1, -6, 0, 30) })
    local FilterBox = New("Frame", { Parent = Bar, BackgroundTransparency = 1, Size = UDim2.new(0, 226, 1, 0) })
    local Search
    if #List > 8 then
        Search = New("TextBox", {
            Parent = Bar, BackgroundColor3 = RX.Raised, ClearTextOnFocus = false, Text = "", PlaceholderText = Library.Tr("Search"),
            PlaceholderColor3 = DC.Dim, TextColor3 = DC.Text, FontFace = DC.Font, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
            Position = UDim2.new(0, 232, 0, 0), Size = UDim2.new(1, -232 - 164, 1, 0),
        }, { Ui.Round(8), Ui.Border(), New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })
    end
    local AllButton = BossUi.Button(Bar, "Select All", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -80, 0, 0), Size = UDim2.new(0, 76, 1, 0) })
    local ClearButton = BossUi.Button(Bar, "Clear", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 76, 1, 0) })
    Top = Top + 38

    ---- การ์ด ----
    local Grid = New("UIGridLayout", { CellSize = UDim2.new(0, 132, 0, 84), CellPadding = UDim2.new(0, 8, 0, 8), SortOrder = Enum.SortOrder.LayoutOrder })
    local Scroll = Ui.Scroller(Page, Grid, Top)
    local NoMatch = Label({ Parent = Page, Text = "Nothing matches", TextSize = 12, TextColor3 = DC.Dim, TextXAlignment = Enum.TextXAlignment.Center, Visible = false, Position = UDim2.new(0, 0, 0, Top + 20), Size = UDim2.new(1, -6, 0, 18) })
    local function Columns()
        local Width = Scroll.AbsoluteSize.X / math.max(State.Scale and State.Scale.Scale or 1, 0.01) - 9
        local Count = math.max(2, math.floor((Width + 8) / 208))
        Grid.CellSize = UDim2.new(1 / Count, -math.ceil(8 * (Count - 1) / Count), 0, 84)
    end
    Scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(Columns)
    local function ToTop()
        Scroll.CanvasPosition = Vector2.zero
        task.delay(0.1, function() Scroll.CanvasPosition = Vector2.zero end)
    end
    task.defer(function()
        Columns()
        task.wait()
        ToTop()
    end)
    Page:GetPropertyChangedSignal("Visible"):Connect(function() if Page.Visible then ToTop() end end)

    local RenderChips, RenderCards
    local function Changed()
        RenderChips()
        RenderCards()
    end

    local function Move(Key, Step)
        local Picks = Items.Picks()
        local At = table.find(Picks, Key)
        local To = At and math.clamp(At + Step, 1, #Picks)
        if not At or To == At then return end
        Picks[At], Picks[To] = Picks[To], Picks[At]
        SaveConfiguration()
        Changed()
    end

    function RenderChips()
        for _, Child in ipairs(Chips:GetChildren()) do
            if Child:IsA("GuiObject") then Child:Destroy() end
        end
        local Picks = Items.Picks()
        Empty.Visible = #Picks == 0
        for Index, Key in ipairs(Picks) do
            local Item = Items.ByKey[Key]
            local Chip = New("Frame", { Parent = Chips, LayoutOrder = Index, BackgroundColor3 = RX.Bg, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 0, 32) }, {
                Ui.Round(8), Ui.Border(0.8),
                New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
                New("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5) }),
            })
            local Badge = New("Frame", { Parent = Chip, LayoutOrder = 1, BackgroundColor3 = RX.Text, Size = UDim2.new(0, 20, 0, 20) }, { Ui.Round(10) })
            Label({ Parent = Badge, Text = tostring(Index), FontFace = DC.Bold, TextSize = 11, TextColor3 = RX.Bg, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 1, 0) })
            Label({ Parent = Chip, LayoutOrder = 2, Text = Item and Item.Name or Key, TextSize = 12, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0) })
            for Order, Each in ipairs({ { "‹", -1 }, { "›", 1 }, { "×", 0 } }) do
                local Button = New("TextButton", { Parent = Chip, LayoutOrder = 2 + Order, AutoButtonColor = false, BackgroundColor3 = RX.Raised, Text = Each[1], FontFace = DC.Bold, TextSize = 14, TextColor3 = DC.Muted, Size = UDim2.new(0, 22, 0, 22) }, { Ui.Round(6) })
                Button.MouseEnter:Connect(function() Tween(Button, { BackgroundColor3 = RX.Lift, TextColor3 = RX.Text }) end)
                Button.MouseLeave:Connect(function() Tween(Button, { BackgroundColor3 = RX.Raised, TextColor3 = DC.Muted }) end)
                Button.MouseButton1Click:Connect(function()
                    if Each[2] ~= 0 then return Move(Key, Each[2]) end
                    Items.Set({ Key = Key }, false)
                    Changed()
                end)
            end
        end
    end

    function RenderCards()
        local Shown = 0
        local Query = string.lower(View.Search)
        for _, Card in ipairs(Cards) do
            local Owned = ItemUi.Safe(Card.Item.Owned)
            local At = table.find(Items.Picks(), Card.Item.Key)
            local Visible = (View.Filter == "All" or (View.Filter == "Missing" and not Owned) or (View.Filter == "Picked" and At ~= nil))
                and (Query == "" or string.find(string.lower(Card.Item.Name), Query, 1, true) ~= nil)
            Card.Frame.Visible = Visible
            if Visible then
                Shown = Shown + 1
                Card.Render(At, Owned)
            end
        end
        NoMatch.Visible = Shown == 0
    end

    for Index, Item in ipairs(List) do
        local Card = New("TextButton", { Parent = Scroll, LayoutOrder = Index, AutoButtonColor = false, Text = "", BackgroundColor3 = RX.Raised }, { Ui.Round(10) })
        local Edge = Ui.Border()
        Edge.Parent = Card
        local Portrait = New("Frame", { Parent = Card, BackgroundColor3 = RX.Bg, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.new(0, 64, 0, 64) }, { Ui.Round(8), Ui.Border(0.94) })
        ItemUi.Draw(Portrait, Item)
        Label({ Parent = Card, Text = Item.Name, FontFace = DC.Bold, TextSize = 12, TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.new(0, 84, 0, 11), Size = UDim2.new(1, -116, 0, 30) })
        local Tier = Item.Tier or (Item.Art and Items.TierOf(Item.Art))
        local SubText = (Tier and Item.Finder) and (Library.Tr(Tier) .. " · " .. tostring(Item.Source or "")) or Library.Tr(Item.Source or "Quest")
        Label({ Parent = Card, Text = SubText, TextSize = 11, TextColor3 = (Tier and Item.Finder) and ItemUi.TierColor(Tier) or DC.Dim, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.new(0, 84, 0, 43), Size = UDim2.new(1, -94, 0, 14) })
        local Dot = New("Frame", { Parent = Card, BackgroundColor3 = DC.Dim, Position = UDim2.new(0, 84, 1, -18), Size = UDim2.new(0, 6, 0, 6) }, { Ui.Round(9999) })
        local Status = Label({ Parent = Card, Text = "", TextSize = 11, TextColor3 = DC.Dim, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.new(0, 96, 1, -24), Size = UDim2.new(1, -104, 0, 18) })
        local Badge = New("Frame", { Parent = Card, BackgroundColor3 = RX.Text, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.new(0, 20, 0, 20), BackgroundTransparency = 1 }, { Ui.Round(10) })
        local Mark = Label({ Parent = Badge, Text = "", FontFace = DC.Bold, TextSize = 11, TextColor3 = RX.Bg, TextTransparency = 1, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 1, 0) })
        local Plus = Label({ Parent = Card, Text = "+", FontFace = DC.Bold, TextSize = 16, TextColor3 = DC.Dim, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.new(0, 20, 0, 20) })
        local Hovered = false
        local function Render(At, Owned)
            local On = At ~= nil
            Tween(Edge, { Transparency = On and 0.45 or 0.92 })
            Tween(Card, { BackgroundColor3 = On and RX.Hover or (Hovered and not Owned and RX.Lift or RX.Raised) })
            Tween(Badge, { BackgroundTransparency = On and 0 or 1 })
            Tween(Mark, { TextTransparency = On and 0 or 1 })
            Plus.Visible = not On and not Owned
            if At then Mark.Text = tostring(At) end
            local Blocked = not Owned and ItemUi.Safe(Item.Check) or nil
            if Owned then
                Status.Text, Status.TextColor3, Dot.BackgroundColor3 = "✓ " .. Library.Tr("Owned"), DC.Good, DC.Good
            elseif Blocked then
                Status.Text, Status.TextColor3, Dot.BackgroundColor3 = Library.Tr(Blocked), DC.Muted, DC.Muted
            else
                Status.Text, Status.TextColor3, Dot.BackgroundColor3 = Library.Tr(On and "Picked" or "Ready"), On and DC.Text or DC.Dim, On and DC.Text or DC.Dim
            end
        end
        local function Refresh() Render(table.find(Items.Picks(), Item.Key), ItemUi.Safe(Item.Owned)) end
        Card.MouseEnter:Connect(function() Hovered = true Refresh() end)
        Card.MouseLeave:Connect(function() Hovered = false Refresh() end)
        Card.MouseButton1Click:Connect(function()
            ItemUi.Pick(Item, State, Changed)
            Changed()
        end)
        table.insert(Cards, { Item = Item, Frame = Card, Render = Render })
    end

    Ui.Segment(FilterBox, nil, { "All", "Missing", "Picked" }, 216, {
        Get = function() return View.Filter end,
        Set = function(Value)
            View.Filter = Value
            Popup.View(FilterKey, Value)
            RenderCards()
            ToTop()
        end,
    })
    if Search then
        Search:GetPropertyChangedSignal("Text"):Connect(function()
            View.Search = Search.Text
            RenderCards()
        end)
    end
    AllButton.MouseButton1Click:Connect(function()
        for _, Card in ipairs(Cards) do
            if Card.Frame.Visible and not ItemUi.Safe(Card.Item.Owned) and not Items.On(Card.Item) then Items.Set(Card.Item, true) end
        end
        if Config().ItemAuto then Sea.Start() end
        Changed()
    end)
    ClearButton.MouseButton1Click:Connect(function()
        for _, Card in ipairs(Cards) do Items.Set(Card.Item, false) end
        Changed()
    end)

    Changed()
    task.spawn(function()
        while Alive() and Page.Parent do
            task.wait(1)
            if State.Gui and State.Gui.Enabled and Page.Visible then
                RenderChips()
                RenderCards()
                if RenderSwitch then RenderSwitch() end
            end
        end
    end)
end

function ItemConfig.MakeTabs()
    local Tabs = { }
    for _, Group in ipairs(ItemUi.Groups) do
        table.insert(Tabs, { Group.Name, function(Page) ItemUi.BuildGroup(ItemConfig, Page, Group) end, function()
            local Count = 0
            for _, Key in ipairs(Items.Picks()) do
                local Item = Items.ByKey[Key]
                if Item and Item.Group == Group.Key then Count = Count + 1 end
            end
            return Config().ItemAuto, Count
        end, Group.Icon })
    end
    -- Materials tab (built further down, next to Material Farm): its own switch, nothing to do with Auto Get Items
    if ItemUi.MaterialTab then table.insert(Tabs, ItemUi.MaterialTab(ItemConfig)) end
    return Tabs
end

local ItemsPage = Pages.Items
local ItemSection = ItemsPage:Section({ Name = "Items", Icon = "gem", Side = 1 })
ItemSection:Toggle({
    Name = "Auto Get Items",
    Description = "Gets the picked items in order - pays Gems, Beli and materials itself",
    Main = true,
    Flag = "KLItemAuto",
    Default = Config().ItemAuto,
    Callback = function(Value)
        if Config().ItemAuto ~= Value then
            Config().ItemAuto = Value
            SaveConfiguration()
        end
        if Value then
            Items.BuildFinder()
            if #Items.Picks() == 0 then Library:Notify("Valkyrie Hub", "Pick items in Item Config first", 5) end
            Sea.Start()
        end
    end
})
ItemSection:Toggle({ Name = "Pay Beli For Quests", Flag = "KLQuestPayBeli", Default = Config().QuestPayBeli,
    Callback = function(Value) Config().QuestPayBeli = Value SaveConfiguration() end })
ItemSection:Toggle({ Name = "Pay Gems For Quests", Flag = "KLQuestPayGems", Default = Config().QuestPayGems,
    Callback = function(Value) Config().QuestPayGems = Value SaveConfiguration() end })
ItemSection:Toggle({ Name = "Hand In Materials", Flag = "KLQuestHandIn", Default = Config().QuestHandIn,
    Callback = function(Value) Config().QuestHandIn = Value SaveConfiguration() end })
ItemSection:Button({
    Name = "Item Config",
    Callback = function() Popup.Open(ItemConfig) end
})
ItemSection:Label("Pick swords, melee, accessories, haki, race and materials", false)
ItemSection:Label("Quest steps that cost Beli / gems / materials wait until these are on", true)

local ItemHopSection = ItemsPage:Section({ Name = "Server Hop", Icon = "shuffle", Side = 2 })
ItemHopSection:Toggle({
    Name = "Hop Server",
    Description = "Change server when the picked items only wait for a boss that is not up - bosses with a known spawn time use Boss Spawn Within",
    Flag = "KLItemHop",
    Default = Config().ItemHop,
    Callback = function(Value)
        Config().ItemHop = Value
        SaveConfiguration()
        if Value then Items.Hop.Start() end
    end
})
ItemHopSection:Dropdown({
    Name = "Boss Spawn Within",
    Description = "Hop Server stays when the boss spawns within this time, else joins a server where it does (sea events, Depth King, Third Sea sea bosses, rare bosses, Bushido Ape). Separate from Sea Event",
    Flag = "KLItemSpawnWithin",
    Items = Items.WithinChoices,
    KeepOrder = true,
    Default = Config().ItemSpawnWithin,
    Callback = function(Value)
        if type(Value) ~= "string" or Value == "" then return end
        Config().ItemSpawnWithin = Value
        SaveConfiguration()
    end
})
-- user 2026-12-08: hop delay settable next to Hop Server too (same value as Server > Hop Delay, kept in sync)
ItemHopSection:Slider({ Name = "Hop Delay", Description = "Seconds the hop popup waits before changing server. 0 = hop at once",
    Flag = "KLItemHopDelay", Min = 0, Max = 60, Default = Config().HopDelay, Suffix = "s",
    Callback = function(Value) Boss.SetHopDelay(Value, "KLHopDelay") end })

---- ============ Farm Settings Tab ============ ----

local SettingsPage = Pages.Settings

-- จัดแบบ Anime Zero: Toggle ทั้งหมด -> Dropdown ทั้งหมด -> Slider ทั้งหมด (เส้นคั่นใต้ตัวสุดท้ายของแต่ละกลุ่ม)
local function Setting(Key)
    return function(Value)
        Config()[Key] = Value
        SaveConfiguration()
    end
end

local SkillSection = SettingsPage:Section({ Name = "Skill", Icon = "zap", Side = 1 })

-- Toggle
SkillSection:Toggle({
    Name = "Auto Skill",
    Description = "Use the selected skills of your farm weapon on the target whenever they are off cooldown",
    Flag = "KLAutoSkill",
    Default = Config().AutoSkill,
    Callback = Setting("AutoSkill")
})

SkillSection:Toggle({
    Name = "Auto Transform",
    Description = "Transform with your fruit (Dragon, Buddha, Leopard...) while fighting and stay transformed - Auto Skill never uses the transform key",
    Flag = "KLAutoTransform",
    Default = Config().AutoTransform,
    Callback = Setting("AutoTransform")
})

SkillSection:Toggle({
    Name = "Auto Dodge",
    Description = "Retreat when a boss finishes its combo or releases a skill; in the dungeon (hits land from any distance) open Observation Haki when a boss attacks or health is low",
    Flag = "KLAutoDodge",
    Default = Config().AutoDodge,
    Callback = Setting("AutoDodge")
})

SkillSection:Toggle({
    Name = "Silent Aim",
    Description = "Skills aim at the farm target (raycast hit point on the mob) instead of your mouse",
    Flag = "KLSilentAim",
    Default = Config().SilentAim,
    Callback = function(Value)
        Config().SilentAim = Value
        SaveConfiguration()
        if Value and Farm.Running then
            Aim.Hook()
        elseif not Value then
            if not Config().PlayerAim then Aim.Unhook() end
            Aim.Point = nil
        end
    end
})

-- Dropdown
SkillSection:Dropdown({
    Name = "Skills",
    Description = "Which skill keys Auto Skill presses (locked skills are skipped)",
    Flag = "KLSkillKeys",
    Items = Skill.Keys,
    KeepOrder = true,
    Multi = true,
    Default = Config().SkillKeys,
    Callback = Setting("SkillKeys")
})

-- Slider (one per key)
for Index, Key in ipairs(Skill.Keys) do
    SkillSection:Slider({
        Name = "Hold " .. Key,
        Flag = "KLSkillHold" .. Key,
        Min = 0,
        Max = 3,
        Decimals = 0.05,
        Default = Skill.HoldOf(Key),
        Suffix = "s",
        Callback = function(Value)
            local C = Config()
            if type(C.SkillHolds) ~= "table" then C.SkillHolds = { } end
            C.SkillHolds[Key] = Value
            SaveConfiguration()
        end
    })
end

---- Haki ----

local Buso = Loop("Buso", "AutoBuso", 2, function()
    local Character = Game.Character()
    local Services = Character and Character:FindFirstChild("Services")
    local Haki = Services and Services:FindFirstChild("Haki")
    if not Haki or Haki.Value ~= 0 then return end
    if Game.Stat("BusoShopValue") ~= "BusoHaki" then return end
    local Remote = Game.Remote("Events", "Armament")
    if Remote then Remote:FireServer() end
end)

local HakiSection = SettingsPage:Section({ Name = "Haki", Icon = "shield", Side = 1 })

HakiSection:Toggle({
    Name = "Auto Armament Haki",
    Description = "Keep Armament (Buso) Haki on",
    Flag = "KLAutoBuso",
    Default = Config().AutoBuso,
    Callback = function(Value)
        Config().AutoBuso = Value
        SaveConfiguration()
        if Value then Buso.Start() end
    end
})

HakiSection:Toggle({
    Name = "Auto Observation Haki",
    Description = "Keep Observation (Ken) Haki on (in the dungeon Auto Dodge controls it)",
    Flag = "KLAutoKen",
    Default = Config().AutoKen,
    Callback = function(Value)
        Config().AutoKen = Value
        SaveConfiguration()
        if Value and Systems.Ken then Systems.Ken.Start() end
    end
})

local AttackSection = SettingsPage:Section({ Name = "Attack", Icon = "swords", Side = 2 })

local function AttackSlider(Name, Key, Min, Max, Description, Suffix, Decimals)
    AttackSection:Slider({
        Name = Name,
        Description = Description,
        Flag = "KL" .. Key,
        Min = Min,
        Max = Max,
        Decimals = Decimals,
        Default = Config()[Key],
        Suffix = Suffix,
        Callback = Setting(Key)
    })
end

-- Dropdown
AttackSection:Toggle({
    Name = "Fast Attack",
    Description = "Swap between your weapons on every swing (each weapon has its own attack cooldown) - more hits per second",
    Flag = "KLFastSwap",
    Default = Config().FastSwap,
    Callback = Setting("FastSwap")
})

AttackSection:Toggle({
    Name = "Swift Skill",
    Description = "Auto Skill also uses your other weapons: when the farm weapon's skills are on cooldown, switch to a weapon with skills ready, cast them, then switch back",
    Flag = "KLSwiftSkill",
    Default = Config().SwiftSkill,
    Callback = Setting("SwiftSkill")
})

AttackSection:Toggle({
    Name = "Gather Mobs",
    Description = "Hit every mob once so they all chase you, then stand in the middle of the pack and hit them together",
    Flag = "KLGatherMobs",
    Default = Config().GatherMobs,
    Callback = Setting("GatherMobs")
})

AttackSection:Toggle({
    Name = "Switch Target",
    Description = "Hit the mobs one after another instead of staying on one until it dies (takes over Gather Mobs)",
    Flag = "KLSwitchTarget",
    Default = Config().SwitchTarget,
    Callback = Setting("SwitchTarget")
})

AttackSection:Dropdown({
    Name = "Weapon",
    Description = "Weapon used to attack (Auto = the type with your highest stat)",
    Flag = "KLFarmWeapon",
    Items = { "Auto", "Fruit", "Melee", "Sword" },
    KeepOrder = true,
    Default = Config().FarmWeapon,
    Callback = function(Value)
        if type(Value) ~= "string" or Value == "" then return end
        Config().FarmWeapon = Value
        SaveConfiguration()
    end
})

AttackSection:Dropdown({
    Name = "Attack Position",
    Description = "Above / Below = hover over or under the target, Orbit = circle above its head, Behind = stand at its back",
    Flag = "KLAttackPosition",
    Items = { "Above", "Below", "Orbit", "Behind" },
    KeepOrder = true,
    Default = Config().AttackPosition,
    Callback = function(Value)
        if type(Value) ~= "string" or Value == "" then return end
        Config().AttackPosition = Value
        SaveConfiguration()
    end
})


-- user 2026-11-29: here instead of Farm Level, for every mob farm (Farm Level / Farm Mob / Items / Material /
-- Auto Sea / Daily / Dungeon waves - all go through Farm.PickPack)

-- Slider
AttackSlider("Distance", "PositionHeight", 0, 20, "Studs between you and the target (above, below, behind, or orbit height)", " studs")
AttackSlider("Orbit Radius", "OrbitRadius", 2, 15, "How far from the target you circle (Orbit)", " studs")
AttackSlider("Orbit Speed", "OrbitSpeed", 1, 10, "How fast you circle the target (Orbit)", "")
AttackSlider("Attack Delay", "AttackDelay", 0.05, 1, "Seconds between attacks", "s", 0.05)
AttackSlider("Fast Attack Delay", "FastSwapDelay", 0.1, 0.5, "Seconds between weapon swaps (Fast Attack) - 0.2 hit the most in tests, faster drops hits", "s", 0.05)
AttackSlider("Switch Delay", "SwitchDelay", 0.05, 2, "Seconds on each mob before moving to the next (Switch Target)", "s", 0.05)


local StatsSection = Pages.Upgrade:Section({ Name = "Stats", Icon = "activity", Side = 2 })

StatsSection:Toggle({
    Name = "Auto Stats",
    Description = "Spend free stat points on the stats you pick below, filling each one to the max before the next",
    Flag = "KLAutoStats",
    Default = Config().AutoStats,
    Callback = function(Value)
        Config().AutoStats = Value
        SaveConfiguration()
        if Value and Systems.Stats then Systems.Stats.Start() end
    end
})

StatsSection:Dropdown({
    Name = "Upgrade Stats",
    Description = "Only these stats get points (none picked = nothing is upgraded)",
    Flag = "KLStatsOrder",
    Items = { "Fruit", "Sword", "Melee", "Defense" },
    KeepOrder = true,
    Multi = true,
    Default = Config().StatsOrder,
    Callback = function(Value)
        Config().StatsOrder = Value
        SaveConfiguration()
    end
})

---- ============ PvP / ESP / Stats ============ ----
--
-- วัดสด 2026-11-17:
-- PvP: PlayerStats.PVP (bool) / เปิด = MainGui.StarterFrame.Setting_Frame.LocalScript.Remote:InvokeServer("PVPON")
--      (เกมปิดให้เองเท่านั้น: AutoPvpOff = 40 นาทีหลังตาย) / ผู้เล่นอื่นอ่านได้หมด: PlayerStats.lvl / PVP / Crew / DF,
--      leaderstats.Bounty, Character attr InDungeon
-- ทีมงาน: กลุ่มเจ้าของเกม 5348890 - rank 1 Member/Adventurer, 2 Cool guys, 5 Companion, 10 Moderator Tester,
--      200 Contributor, 245+ Developers / Co-Owner / Owner -> rank >= 5 = ทีมงาน
-- สเตตัส: StatsFrame.RemoteEvent:FireServer("Melee"|"Defense"|"Sword"|"Fruit", จำนวน) / แต้มว่าง PlayerStats.Points /
--      ค่าปัจจุบัน Melee, Defense, sword, DF / เพดาน _G.LevelMaxClient (5450)
-- ผลไม้บนแมพ: workspace.AllspawnDF (เกิดเอง) + workspace.AllDroppedFruit (มีคนทิ้ง)

Pvp = { Skip = { }, Kills = 0, Earned = 0 }
Systems.Pvp = { Stop = function() Pvp.Target, Pvp.AimPoint, Pvp.AimPart = nil, nil, nil end }

Pvp.StaffGroup = 5348890
Pvp.StaffRank = 5

-- In combat = the Danger icon in the status bar bottom-left (user 2026-11-29 "เช็คจาก ui ซ้ายล่าง"):
-- MainGui.StarterFrame.StatusEffect.Danger visible, its TimeLabel = seconds left ("39s"). No status bar = the game's
-- own rule (ReplicatedFirst.Shared CheckInCombat): tick() - _G.LastUpdate <= _G.DangerTimeClient (45s).
function Pvp.CombatLeft()
    local Ok, Left = pcall(function()
        local Bar = LocalPlayer.PlayerGui.MainGui.StarterFrame:FindFirstChild("StatusEffect")
        local Icon = Bar and Bar:FindFirstChild("Danger")
        if Icon and Icon:IsA("GuiObject") then
            if not Icon.Visible then return 0 end
            local Label = Icon:FindFirstChild("TimeLabel", true)
            local Text = Label and Label.Text or ""
            local Min, Sec = Text:match("(%d+)%s*m%D*(%d*)")
            if Min then return tonumber(Min) * 60 + (tonumber(Sec) or 0) end
            return math.max(tonumber(Text:match("%d+")) or 1, 1)
        end
        local G = getrenv()._G
        local Last, Window = tonumber(G.LastUpdate), tonumber(G.DangerTimeClient) or 45
        if not Last or Last <= 0 then return 0 end
        return math.max(Window - (tick() - Last), 0)
    end)
    return Ok and Left or 0
end

function Pvp.IsStaff(Rank)
    return (tonumber(Rank) or 0) >= Pvp.StaffRank
end

-- Info = { Name, Level, Bounty, Pvp, Friend, Crew, Alive, Distance, InDungeon } / Me = { Level, Crew }
function Pvp.Eligible(Info, Me, C)
    if not Info.Alive then return false, "dead" end
    if not Info.Pvp then return false, "pvp off" end
    if Info.InDungeon then return false, "in dungeon" end
    if Info.Safe then return false, Info.Safe end
    if Info.Shield then return false, "spawn shield" end
    if C.NoRewardGap and math.abs(Info.Level - Me.Level) >= C.NoRewardGap then return false, "no bounty reward" end
    if C.Limited and C.Limited[Info.Name] then return false, "daily limit" end
    if C.SkipFriends ~= false and Info.Friend then return false, "friend" end
    if Info.Crew and Info.Crew ~= "" and Info.Crew == Me.Crew then return false, "crew" end
    if C.Ignore and C.Ignore[Info.Name] then return false, "ignored" end
    if Info.Level < (tonumber(C.MinLevel) or 0) then return false, "low level" end
    local Gap = tonumber(C.LevelGap)
    if Gap and Gap > 0 and Info.Level - Me.Level > Gap then return false, "too strong" end
    if Info.Bounty < (tonumber(C.MinBounty) or 0) then return false, "low bounty" end
    if C.Range and Info.Distance > C.Range then return false, "too far" end
    return true
end

-- เรียงเป้า: Highest Bounty / Nearest / Lowest Health (เท่ากัน = ใกล้กว่า)
function Pvp.Sort(List, Mode)
    table.sort(List, function(A, B)
        if Mode == "Nearest" then return A.Distance < B.Distance end
        if Mode == "Lowest Health" then
            if A.Health ~= B.Health then return A.Health < B.Health end
            return A.Distance < B.Distance
        end
        if A.Bounty ~= B.Bounty then return A.Bounty > B.Bounty end
        return A.Distance < B.Distance
    end)
    return List
end

-- เล็งดักหน้า: ตำแหน่ง + ความเร็ว x เวลา (แนวตั้งครึ่งเดียว กระโดดแล้วไม่เล็งทะลุฟ้า)
function Pvp.Predict(Position, Velocity, Lead)
    Lead = tonumber(Lead) or 0
    if Lead <= 0 or not Velocity then return Position end
    return Position + Vector3.new(Velocity.X * Lead, Velocity.Y * Lead * 0.5, Velocity.Z * Lead)
end

-- เลือกเป้าเล็ง: Candidates = { { Screen = Vector2, OnScreen, Distance, ... } }
-- Mode "Mouse" = ใกล้เมาส์สุดในวง FOV / "Character" = ใกล้ตัวสุด (ยังต้องอยู่ในวงถ้าเปิด Use FOV)
function Pvp.AimPick(Candidates, Opts)
    local Best, Score
    for _, Each in ipairs(Candidates) do
        local Within = Each.Distance <= (Opts.Range or math.huge)
        local Gap = Each.OnScreen and (Each.Screen - Opts.Center).Magnitude or math.huge
        if Opts.UseFov ~= false and Gap > (Opts.Fov or 0) then Within = false end
        if Within then
            local Value = Opts.Mode == "Character" and Each.Distance or Gap
            if not Score or Value < Score then Best, Score = Each, Value end
        end
    end
    return Best
end

function Pvp.Info(Player, From)
    local Stats = Player:FindFirstChild("PlayerStats")
    local Board = Player:FindFirstChild("leaderstats")
    local Character = Player.Character
    -- "Character and Game.MobRoot(...)" kept only the Root: Humanoid was always nil, every player read 100% health
    local Root, Humanoid
    if Character then Root, Humanoid = Game.MobRoot(Character) end
    local function Stat(Name)
        local Value = Stats and Stats:FindFirstChild(Name)
        return Value and Value.Value
    end
    local Bounty = Board and Board:FindFirstChild("Bounty")
    local Friend = Pvp.FriendOf(Player)
    return {
        Player = Player, Name = Player.Name, Character = Character, Root = Root,
        Level = tonumber(Stat("lvl")) or 0, Bounty = tonumber(Bounty and Bounty.Value) or 0,
        Pvp = Stat("PVP") == true, Crew = tostring(Stat("Crew") or ""), Friend = Friend,
        Alive = Root ~= nil, InDungeon = Character and Character:GetAttribute("InDungeon") == true or false,
        -- other players' characters can come with no Humanoid on our client (Rumble hunt 2026-12-07 read every target
        -- as 0%): no Humanoid = health unknown, count it as full while the character is there
        Health = Humanoid and Humanoid.Health / math.max(Humanoid.MaxHealth, 1) or (Root and 1 or 0),
        Distance = (Root and From) and (Root.Position - From).Magnitude or math.huge,
        Safe = Root and Pvp.SafeOf(Player, Root.Position) or nil,
        Shield = Character and Character:FindFirstChildOfClass("ForceField") ~= nil or false,
    }
end

-- Safe zones (game Client: IsInSafezone / IsInSuperSafezone): XZ inside any part of workspace.Safezone /
-- workspace.SuperSafeZone, height ignored. Safe Zone = no fighting unless already in combat, Super Safe Zone = never
-- (live 2026-12-09: Slwwekz in a Safezone part took no damage for 12s).
function Pvp.ZoneHit(Folder, Position)
    if not Folder then return false end
    for _, Part in ipairs(Folder:GetChildren()) do
        if Part:IsA("BasePart") then
            local Local = Part.CFrame:Inverse() * Position
            if math.abs(Local.X) <= math.abs(Part.Size.X / 2) and math.abs(Local.Z) <= math.abs(Part.Size.Z / 2) then
                return true
            end
        end
    end
    return false
end

-- Player.Danger.Time = server clock of their last combat hit, -100 = out of combat (death / super safe zone).
-- The server clock is not ours: a change to a value other than -100 = in combat for the next 45s on our clock.
Pvp.DangerSeen = { }
function Pvp.InCombat(Player)
    local Danger = Player:FindFirstChild("Danger")
    local Time = Danger and Danger:FindFirstChild("Time")
    local Value = Time and tonumber(Time.Value)
    if not Value then return false end
    local Seen = Pvp.DangerSeen[Player]
    if not Seen or Seen.Value ~= Value then
        -- first look: a value already there has an unknown age, count it as out of combat
        Pvp.DangerSeen[Player] = { Value = Value, At = Seen and os.clock() or -1e9 }
        Seen = Pvp.DangerSeen[Player]
    end
    return Value ~= -100 and os.clock() - Seen.At <= 45
end

-- nil = can be fought / "safe zone" / "super safe zone"
function Pvp.SafeOf(Player, Position)
    if Pvp.ZoneHit(workspace:FindFirstChild("SuperSafeZone"), Position) then return "super safe zone" end
    if Pvp.ZoneHit(workspace:FindFirstChild("Safezone"), Position) and not Pvp.InCombat(Player) then return "safe zone" end
    return nil
end

-- IsFriendsWith ถามเว็บครั้งแรก (yield) -> ถามเบื้องหลังครั้งเดียวต่อคน แล้วจำไว้ (ระหว่างรอ = ไม่ใช่เพื่อน)
Pvp.Friends = { }
function Pvp.FriendOf(Player)
    local Known = Pvp.Friends[Player.UserId]
    if Known == nil then
        Pvp.Friends[Player.UserId] = false
        task.spawn(function()
            local Ok, Value = pcall(function() return LocalPlayer:IsFriendsWith(Player.UserId) end)
            Pvp.Friends[Player.UserId] = Ok and Value == true
        end)
        return false
    end
    return Known
end

function Pvp.Me()
    return { Level = Game.Level(), Crew = tostring(Game.Stat("Crew") or "") }
end

function Pvp.Others(From)
    local List = { }
    for _, Player in ipairs(Players:GetPlayers()) do
        if Player ~= LocalPlayer then table.insert(List, Pvp.Info(Player, From)) end
    end
    return List
end

-- เปิด PvP ค้าง (ปุ่มเกมเปิดได้อย่างเดียว / server ตอบช้า -> ยิงซ้ำทุก 5 วิ)
function Pvp.EnsureOn()
    if Game.Stat("PVP") == true then return true end
    if os.clock() - (Pvp.OnAt or -1e9) < 5 then return false end
    Pvp.OnAt = os.clock()
    local Remote
    pcall(function() Remote = LocalPlayer.PlayerGui.MainGui.StarterFrame.Setting_Frame.LocalScript.Remote end)
    if Remote then task.spawn(function() pcall(function() Remote:InvokeServer("PVPON") end) end) end
    return false
end

local PvpLoop = Loop("PvpOn", "KeepPvp", 3, function() Pvp.EnsureOn() end)

-- ล่าค่าหัว: เป้าตามเงื่อนไข -> Farm ตีแบบมอน (Plan.Target) / ตีครบ Give Up วิยังไม่ตาย = ข้าม 15 นาที /
-- ไม่มีเป้านาน Hop Wait วิ = ย้ายเซิร์ฟ
function Pvp.Config()
    local C = Config()
    return {
        MinLevel = C.BountyMinLevel, LevelGap = C.BountyLevelGap, MinBounty = C.BountyMin,
        SkipFriends = C.BountySkipFriends, Ignore = Pvp.IgnoreSet(C.BountyIgnore),
        NoRewardGap = Pvp.Gap().Bad, Limited = Pvp.Limits(),
    }
end

-- Bounty reward per kill comes in ReplicatedStorage.Chest.Remotes.Events.PopupEvent:
--   ("BountyPopup", _, _, _, Amount, Player) / ("No Bounty Reward") = "Level Different too high" (rule is server-only).
-- Live 2026-12-09: Lv. 5450 killing Lv. 2900 / 3634 / 4227 gave 0 bounty. Learn the gap from each kill:
-- Bad = smallest level gap that paid nothing, Good = biggest gap that paid; skip players at Bad or more.
Pvp.GapFile = "Valkyrie Hub/KL_BountyGap.json"
function Pvp.Gap()
    if not Pvp.GapData then
        local Ok, Data = pcall(function() return isfile(Pvp.GapFile) and HttpService:JSONDecode(readfile(Pvp.GapFile)) end)
        Pvp.GapData = (Ok and type(Data) == "table") and Data or { }
    end
    return Pvp.GapData
end

function Pvp.GapLearn(Gap, Paid)
    Gap = math.abs(tonumber(Gap) or 0)
    local Data = Pvp.Gap()
    if Paid then
        Data.Good = math.max(tonumber(Data.Good) or 0, Gap)
        if Data.Bad and Data.Bad <= Data.Good then Data.Bad = Data.Good + 1 end
    elseif Gap > (tonumber(Data.Good) or -1) then
        Data.Bad = math.min(tonumber(Data.Bad) or math.huge, Gap)
    end
    pcall(function() writefile(Pvp.GapFile, HttpService:JSONEncode(Data)) end)
end

function Pvp.WatchRewards()
    if Pvp.RewardConnection then return end
    local Ok, Remote = pcall(function() return ReplicatedStorage.Chest.Remotes.Events.PopupEvent end)
    if not (Ok and Remote) then return end
    Pvp.RewardConnection = TrackConnection(Remote.OnClientEvent:Connect(function(Kind, _, _, _, Amount, From)
        local Named = typeof(From) == "Instance" and From:IsA("Player") and From or nil
        if Kind == "LostBountyPopup" then
            -- killed by this player: keep away from them for 15 minutes instead of flying straight back
            if Named then
                Pvp.Skip[Named.Name] = os.clock() + 900
                if Pvp.Target and Pvp.Target.Player == Named then Pvp.Target = nil end
                Sea.Say(("Auto Bounty: killed by %s - skipping them for 15 minutes"):format(Named.Name))
            end
            return
        end
        if Kind ~= "BountyPopup" and Kind ~= "No Bounty Reward" then return end
        -- the popup lands before our loop sees the death (live 2026-12-09): a kill noticed in the last 3s, else the target
        local Recent = Pvp.LastKill and os.clock() - Pvp.LastKill.At <= 3 and Pvp.LastKill.Player
        local Who = Named or Recent or (Pvp.Target and Pvp.Target.Player)
        local Stats = Who and Who:FindFirstChild("PlayerStats")
        local Level = Stats and Stats:FindFirstChild("lvl")
        if not Level then return end
        local Paid = Kind == "BountyPopup"
        local Value = tonumber((tostring(Amount or ""):gsub("[^%d]", ""))) or 0
        if Paid then Pvp.Earned = Pvp.Earned + Value end
        Pvp.GapLearn(tonumber(Level.Value) - Game.Level(), Paid)
        Pvp.LastReward = { Name = Who.Name, Paid = Paid, Amount = Value, At = os.clock() }
    end))
    -- daily cap per player: TextAlert ("BountyCooldown", { _, Player }) = "<name> Bounty is now limited per day!"
    local Alert = ReplicatedStorage.Chest.Remotes.Events:FindFirstChild("TextAlert")
    if Alert then
        TrackConnection(Alert.OnClientEvent:Connect(function(Kind, Args)
            if Kind ~= "BountyCooldown" or type(Args) ~= "table" then return end
            local Who = Args[2]
            if typeof(Who) == "Instance" and Who:IsA("Player") then Pvp.Limit(Who.Name, "game says limited per day") end
        end))
    end
end

-- Players at the daily bounty cap pay nothing (user 2026-12-09: never kill past the limit). Saved per UTC day so a
-- hop / rejoin keeps them out.
Pvp.LimitFile = "Valkyrie Hub/KL_BountyLimit.json"
function Pvp.Limits()
    local Day = os.date("!%Y-%m-%d")
    if not Pvp.LimitData then
        local Ok, Data = pcall(function() return isfile(Pvp.LimitFile) and HttpService:JSONDecode(readfile(Pvp.LimitFile)) end)
        Pvp.LimitData = (Ok and type(Data) == "table") and Data or { }
    end
    if Pvp.LimitData.Day ~= Day or type(Pvp.LimitData.Names) ~= "table" then Pvp.LimitData = { Day = Day, Names = { } } end
    return Pvp.LimitData.Names
end

function Pvp.Limit(Name, Why)
    local Names = Pvp.Limits()
    if Names[Name] then return end
    Names[Name] = true
    pcall(function() writefile(Pvp.LimitFile, HttpService:JSONEncode(Pvp.LimitData)) end)
    if Pvp.Target and Pvp.Target.Player.Name == Name then Pvp.Target = nil end
    Sea.Say(("Auto Bounty: %s is at the daily bounty limit (%s) - skipping until tomorrow"):format(Name, Why))
end

-- a kill with no reward popup within 5s paid nothing either (live 2026-12-09: second revals_090 kill, no popup)
function Pvp.LimitCheck()
    local Kill = Pvp.LastKill
    if not Kill or Kill.Checked or os.clock() - Kill.At < 5 then return end
    Kill.Checked = true
    local Reward = Pvp.LastReward
    if not (Reward and Reward.Name == Kill.Player.Name and Reward.At >= Kill.At - 5) then
        Pvp.Limit(Kill.Player.Name, "kill paid nothing")
    end
end

function Pvp.IgnoreSet(Text)
    local Set = { }
    for Name in tostring(Text or ""):gmatch("[^,%s]+") do Set[Name] = true end
    return Set
end

function Pvp.Pick(From)
    local Me, C = Pvp.Me(), Pvp.Config()
    local List = { }
    for _, Info in ipairs(Pvp.Others(From)) do
        local Skipped = Pvp.Skip[Info.Name] and os.clock() < Pvp.Skip[Info.Name]
        if not Skipped and Pvp.Eligible(Info, Me, C) then table.insert(List, Info) end
    end
    return Pvp.Sort(List, Config().BountyOrder)[1]
end

function Pvp.Step()
    if not Config().AutoBounty then
        Pvp.Target = nil
        return nil
    end
    local _, Root = Game.Character()
    Boss.ForceQueueAt = os.clock()
    if not Root then
        -- we died fighting someone still alive (live 2026-12-09: Lv. 5450 / 4.6M bounty, no LostBountyPopup came):
        -- skip them 15 minutes, don't fly straight back after the respawn
        local Target = Pvp.Target
        local Them = Target and Target.Player.Parent and Pvp.Info(Target.Player)
        if Them and Them.Alive and Them.Health > 0 then
            Pvp.Skip[Them.Name] = os.clock() + 900
            Sea.Say(("Auto Bounty: died fighting %s - skipping them for 15 minutes"):format(Them.Name))
        end
        Pvp.Target = nil
        return { }
    end
    Pvp.EnsureOn()
    Pvp.WatchRewards()
    Pvp.LimitCheck()
    if Game.Stat("PVP") ~= true then
        Sea.Say("Auto Bounty: turning PvP on")
        return { }
    end
    local Current = Pvp.Target and Pvp.Target.Player.Parent and Pvp.Info(Pvp.Target.Player, Root.Position)
    if Pvp.Target and not Current then
        Pvp.Target = nil
    elseif Current and (not Current.Alive or Current.Health <= 0) and Pvp.Target.Was then
        -- a kill = seen alive with health near us, then dead (game then turns their PvP off for 40 min)
        Pvp.Kills = Pvp.Kills + 1
        Pvp.LastKill = { Player = Current.Player, At = os.clock() }
        Library:Notify("Valkyrie Hub", ("Auto Bounty: defeated %s"):format(Current.Name), 4)
        Pvp.Target = nil
    elseif Current and (not Current.Alive or Current.Health <= 0 or not Current.Pvp or Current.InDungeon) then
        Pvp.Target = nil
    elseif Current and (Current.Safe or Current.Shield) then
        -- walked into a safe zone / respawn shield: hits do nothing there, pick someone else
        Sea.Say(("Auto Bounty: %s is in a %s - switching target"):format(Current.Name, Current.Safe or "spawn shield"))
        Pvp.Target = nil
    elseif Current and os.clock() - Pvp.Target.Since > (tonumber(Config().BountyGiveUp) or 60) then
        Pvp.Skip[Current.Name] = os.clock() + 900
        Sea.Say(("Auto Bounty: %s did not die in time - skipping for 15 minutes"):format(Current.Name))
        Pvp.Target = nil
    end
    if not Pvp.Target then
        local Pick = Pvp.Pick(Root.Position)
        if Pick then
            local Board = LocalPlayer:FindFirstChild("leaderstats")
            Pvp.Target = { Player = Pick.Player, Since = os.clock(),
                StartBounty = tonumber(Board and Board:FindFirstChild("Bounty") and Board.Bounty.Value) or 0 }
            Pvp.IdleSince = nil
        end
    end
    if not Pvp.Target then
        Pvp.IdleSince = Pvp.IdleSince or os.clock()
        -- ไม่มีเป้า = ย้ายเลย (ผู้ใช้ 2026-11-21: เช็คแล้วไม่เจอย้ายได้เลย)
        -- user 2026-11-29: wait for combat to end before hopping
        local Combat = Pvp.CombatLeft()
        if Config().BountyHop and Combat > 0 then
            Sea.Say(("Auto Bounty: no target - hop after combat ends (%ds)"):format(math.ceil(Combat)))
            return nil
        end
        if Config().BountyHop and Boss.HopReady() then
            pcall(Boss.Hop, "No bounty target here - hopping server")
        end
        Sea.Say(("Auto Bounty: no target (%ds)"):format(math.floor(os.clock() - Pvp.IdleSince)))
        return nil
    end
    local Info = Pvp.Info(Pvp.Target.Player, Root.Position)
    if Info.Distance < 60 and Info.Health > 0 then Pvp.Target.Was = true end
    Sea.Say(("Auto Bounty: %s [Lv. %d] bounty %d - %d%%"):format(Info.Name, Info.Level, Info.Bounty, math.floor(Info.Health * 100)))
    return { Target = Info.Character }
end

-- หลบผู้เล่น: มีคนอื่นอยู่ใกล้ (แนวราบ) ระหว่างฟาร์ม = ลอยสูงรอจนเขาไป (ไม่ใช้ตอนล่าค่าหัว / ในดัน)
function Pvp.Threat(From, Others, Radius, Me, C)
    for _, Info in ipairs(Others) do
        if Info.Alive and Info.Root then
            local Flat = Vector3.new(Info.Root.Position.X - From.X, 0, Info.Root.Position.Z - From.Z).Magnitude
            local Friendly = (C.SkipFriends ~= false and Info.Friend) or (Info.Crew ~= "" and Info.Crew == Me.Crew)
            if Flat <= Radius and not Friendly then return Info end
        end
    end
    return nil
end

function Pvp.AvoidPoint(From)
    if not Config().AvoidPlayers or Config().AutoBounty then return nil end
    local Character = LocalPlayer.Character
    if Character and Character:GetAttribute("InDungeon") then return nil end
    local Radius = tonumber(Config().AvoidRadius) or 150
    local Threat = Pvp.Threat(From, Pvp.Others(From), Radius, Pvp.Me(), Pvp.Config())
    if not Threat then
        Pvp.AvoidBase = nil
        return nil
    end
    Pvp.AvoidBase = Pvp.AvoidBase or From
    Sea.Say(("Avoid Players: %s is nearby - waiting in the sky"):format(Threat.Name))
    return Pvp.AvoidBase + Vector3.new(0, 250, 0)
end

-- ทีมงานเข้าเซิร์ฟ = ปิดฟาร์ม + ย้ายเซิร์ฟ (เช็คตอนเริ่ม + ทุกครั้งที่มีคนเข้า)
function Pvp.StaffCheck(Player)
    if not Config().StaffHop or Player == LocalPlayer then return end
    task.spawn(function()
        local Ok, Rank = pcall(function() return Player:GetRankInGroup(Pvp.StaffGroup) end)
        if not (Ok and Pvp.IsStaff(Rank)) then return end
        for _, Key in ipairs({ "AutoFarmLevel", "AutoFarmMob", "AutoDungeon", "AutoBounty" }) do
            local Set = Library.SetFlags and Library.SetFlags["KL" .. Key]
            if Config()[Key] and Set then pcall(Set, false) end
        end
        Library:Notify("Valkyrie Hub", ("Staff joined (%s, rank %d) - farms off, hopping server"):format(Player.Name, Rank), 8)
        Boss.HopAgainAt = 0
        pcall(Boss.Hop, "Staff in server - hopping", { Now = true })
    end)
end

function Pvp.WatchStaff()
    if Pvp.StaffConnection then return end
    Pvp.StaffConnection = TrackConnection(Players.PlayerAdded:Connect(Pvp.StaffCheck))
    for _, Player in ipairs(Players:GetPlayers()) do Pvp.StaffCheck(Player) end
end

---- Skill Aimbot (ผู้เล่น) ----
-- สกิลที่กดเองพุ่งไปหาผู้เล่นแทนเมาส์ (ใช้ hook เดียวกับ Silent Aim: _G.MouseHit + GetMouse / GetMTarget)

function Pvp.AimStep()
    local Camera = workspace.CurrentCamera
    local _, Root = Game.Character()
    if not (Camera and Root) then
        Pvp.AimPoint, Pvp.AimPart = nil, nil
        return
    end
    local Mouse = game:GetService("UserInputService"):GetMouseLocation()
    local Candidates = { }
    local Me, C = Pvp.Me(), Pvp.Config()
    C.MinLevel, C.LevelGap, C.MinBounty, C.NoRewardGap, C.Limited = 0, nil, 0, nil, nil
    for _, Info in ipairs(Pvp.Others(Root.Position)) do
        if Info.Root and Pvp.Eligible(Info, Me, C) then
            local Point, OnScreen = Camera:WorldToViewportPoint(Info.Root.Position)
            Info.Screen, Info.OnScreen = Vector2.new(Point.X, Point.Y), OnScreen and Point.Z > 0
            table.insert(Candidates, Info)
        end
    end
    local Pick = Pvp.AimPick(Candidates, {
        Center = Mouse, Fov = tonumber(Config().AimFov) or 160, UseFov = Config().AimUseFov,
        Range = tonumber(Config().AimRange) or 300, Mode = Config().AimMode,
    })
    if not Pick then
        Pvp.AimPoint, Pvp.AimPart, Pvp.AimName = nil, nil, nil
        return
    end
    local Position = Pvp.Predict(Pick.Root.Position, Pick.Root.AssemblyLinearVelocity, Config().AimLead)
    Pvp.AimPoint, Pvp.AimPart, Pvp.AimName = CFrame.new(Position), Pick.Root, Pick.Name
    if Config().AimFace then
        local Flat = Vector3.new(Position.X, Root.Position.Y, Position.Z)
        if (Flat - Root.Position).Magnitude > 1 then Root.CFrame = CFrame.lookAt(Root.Position, Flat) end
    end
end

function Pvp.AimCircle()
    if Pvp.Circle and Pvp.Circle.Parent then return Pvp.Circle end
    local Gui = Instance.new("ScreenGui")
    Gui.Name = "\0"
    Gui.IgnoreGuiInset = true
    Gui.ResetOnSpawn = false
    local Ring = Instance.new("Frame")
    Ring.AnchorPoint = Vector2.new(0.5, 0.5)
    Ring.BackgroundTransparency = 1
    Ring.Parent = Gui
    Instance.new("UICorner", Ring).CornerRadius = UDim.new(1, 0)
    local Stroke = Instance.new("UIStroke", Ring)
    Stroke.Color = Color3.fromRGB(150, 120, 255)
    Stroke.Thickness = 1.5
    Stroke.Transparency = 0.2
    if not pcall(function() Gui.Parent = gethui and gethui() or game:GetService("CoreGui") end) then return nil end
    table.insert(getgenv().ValkyrieGuis, Gui)
    Pvp.Circle, Pvp.Ring = Gui, Ring
    return Gui
end

function Pvp.AimStart()
    if Pvp.AimConnection then return end
    pcall(Aim.Hook)
    Pvp.AimConnection = TrackConnection(RunService.RenderStepped:Connect(function()
        if not Config().PlayerAim then return end
        pcall(Pvp.AimStep)
        local Show = Config().AimShowFov and Config().AimUseFov ~= false
        if Show and Pvp.AimCircle() then
            local Size = (tonumber(Config().AimFov) or 160) * 2
            local Mouse = game:GetService("UserInputService"):GetMouseLocation()
            Pvp.Ring.Size = UDim2.fromOffset(Size, Size)
            Pvp.Ring.Position = UDim2.fromOffset(Mouse.X, Mouse.Y)
            Pvp.Ring.UIStroke.Color = Pvp.AimPoint and Color3.fromRGB(110, 230, 140) or Color3.fromRGB(150, 120, 255)
        end
        if Pvp.Circle then Pvp.Circle.Enabled = Show and true or false end
    end))
end

function Pvp.AimStop()
    if Pvp.AimConnection then
        pcall(function() Pvp.AimConnection:Disconnect() end)
        Pvp.AimConnection = nil
    end
    Pvp.AimPoint, Pvp.AimPart = nil, nil
    if Pvp.Circle then Pvp.Circle.Enabled = false end
    if not (Config().SilentAim and Farm.Running) then Aim.Unhook() end
end

---- ESP ----

Esp = { Cards = { } }
Systems.Esp = { Stop = function() Esp.Clear() end }

Esp.Kinds = {
    { Key = "Players", Toggle = "EspPlayers", Color = Color3.fromRGB(255, 95, 95) },
    { Key = "Bosses", Toggle = "EspBosses", Color = Color3.fromRGB(255, 190, 70) },
    { Key = "Fruits", Toggle = "EspFruits", Color = Color3.fromRGB(120, 220, 255) },
    { Key = "Chests", Toggle = "EspChests", Color = Color3.fromRGB(255, 225, 120) },
    { Key = "Mobs", Toggle = "EspMobs", Color = Color3.fromRGB(255, 110, 90) },
    { Key = "NPCs", Toggle = "EspNpcs", Color = Color3.fromRGB(190, 150, 255) },
    { Key = "Islands", Toggle = "EspIslands", Color = Color3.fromRGB(255, 204, 170) },
    { Key = "Pearls", Toggle = "EspPearls", Color = Color3.fromRGB(235, 240, 255) },
}
Esp.Friendly = Color3.fromRGB(110, 230, 140)

function Esp.Meters(Distance)
    return ("%dm"):format(math.floor((Distance or 0) + 0.5))
end

function Esp.Text(Kind, Info)
    if Kind == "Players" then
        return ("%s [Lv. %d]\n%d%% · %s · %s"):format(Info.Name, Info.Level or 0, math.floor((Info.Health or 0) * 100 + 0.5),
            Esp.Short(Info.Bounty or 0), Esp.Meters(Info.Distance))
    elseif Kind == "Bosses" or Kind == "Mobs" then
        return ("%s\n%d%% · %s"):format(Info.Name, math.floor((Info.Health or 0) * 100 + 0.5), Esp.Meters(Info.Distance))
    end
    return ("%s\n%s"):format(Info.Name, Esp.Meters(Info.Distance))
end

function Esp.Short(Value)
    Value = tonumber(Value) or 0
    if Value >= 1e6 then return ("%.1fM"):format(Value / 1e6) end
    if Value >= 1e3 then return ("%.1fK"):format(Value / 1e3) end
    return tostring(math.floor(Value))
end

function Esp.Allowed(C, Kind, Distance)
    if not C[Kind.Toggle] then return false end
    return Distance <= (tonumber(C.EspRange) or 5000)
end

-- เป้าแต่ละประเภท: { Key, Part, Info } (Info.Distance คิดจากตัวเรา)
function Esp.Gather(KindKey, From)
    local List = { }
    local function Add(Key, Part, Info)
        if Part and Part:IsA("BasePart") then
            Info.Distance = (Part.Position - From).Magnitude
            table.insert(List, { Key = Key, Part = Part, Info = Info })
        end
    end
    if KindKey == "Players" then
        local Me = Pvp.Me()
        for _, Info in ipairs(Pvp.Others(From)) do
            if Info.Root then
                Info.Friendly = Info.Friend or (Info.Crew ~= "" and Info.Crew == Me.Crew)
                Add(Info.Player, Info.Root, Info)
            end
        end
    elseif KindKey == "Bosses" then
        local Folders = { }
        local Monster = workspace:FindFirstChild("Monster")
        if Monster and Monster:FindFirstChild("Boss") then table.insert(Folders, Monster.Boss) end
        for _, Name in ipairs({ "SeaMonster", "GhostMonster" }) do
            if workspace:FindFirstChild(Name) then table.insert(Folders, workspace[Name]) end
        end
        for _, Folder in ipairs(Folders) do
            for _, Model in ipairs(Folder:GetChildren()) do
                local Root, Humanoid = Game.MobRoot(Model)
                if Root then
                    Add(Model, Root, { Name = Boss.Display(Model.Name),
                        Health = Humanoid and Humanoid.Health / math.max(Humanoid.MaxHealth, 1) or 1 })
                end
            end
        end
    elseif KindKey == "Fruits" then
        for _, Name in ipairs({ "AllspawnDF", "AllDroppedFruit" }) do
            local Folder = workspace:FindFirstChild(Name)
            for _, Item in ipairs(Folder and Folder:GetChildren() or { }) do
                local Part = Item:IsA("BasePart") and Item or Item:FindFirstChild("Handle", true) or Item:FindFirstChildWhichIsA("BasePart", true)
                Add(Item, Part, { Name = Item.Name })
            end
        end
    elseif KindKey == "Mobs" then
        local Monster = workspace:FindFirstChild("Monster")
        local Folder = Monster and Monster:FindFirstChild("Mon")
        for _, Model in ipairs(Folder and Folder:GetChildren() or { }) do
            local Root, Humanoid = Game.MobRoot(Model)
            if Root and (Root.Position - From).Magnitude <= 1500 then
                Add(Model, Root, { Name = Model.Name, Health = Humanoid and Humanoid.Health / math.max(Humanoid.MaxHealth, 1) or 1 })
            end
        end
    elseif KindKey == "NPCs" then
        local Folder = workspace:FindFirstChild("AllNPC")
        for _, Part in ipairs(Folder and Folder:GetChildren() or { }) do
            if Part:IsA("BasePart") and Part.Name:sub(1, 5) ~= "Lore " then Add(Part, Part, { Name = Part.Name }) end
        end
    elseif KindKey == "Islands" then
        local Folder = workspace:FindFirstChild("Areas")
        for _, Part in ipairs(Folder and Folder:GetChildren() or { }) do
            if Part:IsA("BasePart") then Add(Part, Part, { Name = Part.Name }) end
        end
    elseif KindKey == "Pearls" then
        -- Third Sea ground pearls (wiki: a clam every 20 min near coral at Luma Grove / The Shallow / The Unearthly).
        -- Measured 2026-12-01: workspace.ClamFolder.Part (3 spots, attr Spawned) > Model "Clam" = RootPart + MeshPart
        -- "pearl" (white Glass) + ProximityPrompt "Interact" hold 1s. A dark pearl = Noir Pearl (guess, not seen yet).
        local Folder = workspace:FindFirstChild("ClamFolder")
        for _, Clam in ipairs(Folder and Folder:GetDescendants() or { }) do
            if Clam:IsA("Model") and Clam.Name == "Clam" then
                local Pearl = Clam:FindFirstChild("pearl")
                local Root = Clam:FindFirstChild("RootPart") or Pearl or Clam:FindFirstChildWhichIsA("BasePart", true)
                local Color = Pearl and Pearl:IsA("BasePart") and Pearl.Color
                local Noir = Color and (Color.R + Color.G + Color.B) < 1.2
                Add(Clam, Root, { Name = Noir and "Noir Pearl" or "Pearl" })
            end
        end
    elseif KindKey == "Chests" then
        local Seen = { }
        for _, Part in ipairs(game:GetService("CollectionService"):GetTagged("ChestReward")) do
            local Root = Part:IsA("BasePart") and Part or Part:FindFirstChild("RootPart") or Part:FindFirstChildWhichIsA("BasePart", true)
            if Root and not Seen[Root] then
                Seen[Root] = true
                Add(Part, Root, { Name = tostring(Part:GetAttribute("Name") or Part.Name) })
            end
        end
        for _, Model in ipairs(workspace:GetChildren()) do
            if Boss.IsChest(Model) then
                local Root = Model:FindFirstChild("RootPart") or Model:FindFirstChildWhichIsA("BasePart", true)
                if Root and not Seen[Root] then
                    Seen[Root] = true
                    Add(Model, Root, { Name = Model.Name })
                end
            end
        end
    end
    return List
end

function Esp.Holder()
    if Esp.Gui and Esp.Gui.Parent then return Esp.Gui end
    local Gui = Instance.new("Folder")
    Gui.Name = "\0"
    if not pcall(function() Gui.Parent = gethui and gethui() or game:GetService("CoreGui") end) then return nil end
    table.insert(getgenv().ValkyrieGuis, Gui)
    Esp.Gui = Gui
    return Gui
end

function Esp.Card(Key, Color)
    local Card = Esp.Cards[Key]
    if Card and Card.Gui.Parent then return Card end
    local Gui = Instance.new("BillboardGui")
    Gui.Name = "\0"
    Gui.AlwaysOnTop = true
    Gui.Size = UDim2.fromOffset(200, 44)
    Gui.StudsOffset = Vector3.new(0, 3, 0)
    Gui.LightInfluence = 0
    local Label = Instance.new("TextLabel")
    Label.BackgroundTransparency = 1
    Label.Size = UDim2.fromScale(1, 1)
    Label.Font = Enum.Font.GothamBold
    Label.TextSize = tonumber(Config().EspTextSize) or 13
    Label.TextStrokeTransparency = 0.4
    Label.TextColor3 = Color
    Label.Parent = Gui
    Gui.Parent = Esp.Holder()
    Card = { Gui = Gui, Label = Label }
    Esp.Cards[Key] = Card
    return Card
end

function Esp.Step()
    local _, Root = Game.Character()
    local Camera = workspace.CurrentCamera
    local From = (Root and Root.Position) or (Camera and Camera.CFrame.Position)
    if not From or not Esp.Holder() then return end
    local C, Used, First = Config(), { }, true
    for _, Kind in ipairs(Esp.Kinds) do
        if C[Kind.Toggle] then
            -- one kind per frame (Esp.Start runs this on its own thread): all kinds at once was a 1ms raw = 30ms+
            -- obfuscated frame four times a second
            if not First then task.wait() end
            First = false
            for _, Each in ipairs(Esp.Gather(Kind.Key, From)) do
                if Esp.Allowed(C, Kind, Each.Info.Distance) then
                    local Color = Each.Info.Friendly and Esp.Friendly or Kind.Color
                    local Card = Esp.Card(Each.Key, Color)
                    Card.Gui.Adornee = Each.Part
                    Card.Label.TextColor3 = Color
                    Card.Label.TextSize = tonumber(C.EspTextSize) or 13
                    Card.Label.Text = Esp.Text(Kind.Key, Each.Info)
                    Used[Each.Key] = true
                end
            end
        end
    end
    for Key, Card in pairs(Esp.Cards) do
        if not Used[Key] then
            pcall(function() Card.Gui:Destroy() end)
            Esp.Cards[Key] = nil
        end
    end
end

function Esp.Clear()
    for Key, Card in pairs(Esp.Cards) do
        pcall(function() Card.Gui:Destroy() end)
        Esp.Cards[Key] = nil
    end
end

function Esp.AnyOn()
    for _, Kind in ipairs(Esp.Kinds) do
        if Config()[Kind.Toggle] then return true end
    end
    return false
end

function Esp.Start()
    if Esp.Running then return end
    Esp.Running = true
    task.spawn(function()
        while Alive() and Esp.AnyOn() do
            local Ok, Err = pcall(Esp.Step)
            if not Ok then warn("[ValkyrieHub] ESP: " .. tostring(Err)) end
            task.wait(0.3)
        end
        Esp.Clear()
        Esp.Running = false
    end)
end

---- Auto Stats ----

Stats = { }
Stats.Names = { "Melee", "Defense", "Sword", "Fruit" }
Stats.Current = { Melee = "Melee", Defense = "Defense", Sword = "sword", Fruit = "DF" }

-- แต้มว่างลงตามลำดับ แต่ละช่องจนเต็มเพดานแล้วค่อยช่องถัดไป -> { { Stat, Amount } }
function Stats.Plan(Points, Current, Order, Cap)
    local Steps = { }
    Points = math.max(math.floor(tonumber(Points) or 0), 0)
    for _, Name in ipairs(Order) do
        if Points <= 0 then break end
        local Room = math.max(Cap - (Current[Name] or 0), 0)
        local Amount = math.min(Room, Points)
        if Amount > 0 then
            table.insert(Steps, { Name, Amount })
            Points = Points - Amount
        end
    end
    return Steps
end

function Stats.Read()
    local Current = { }
    for Name, Key in pairs(Stats.Current) do Current[Name] = tonumber(Game.Stat(Key)) or 0 end
    return Current
end

function Stats.Cap()
    local Env = getrenv and getrenv()._G
    return tonumber(Env and Env.LevelMaxClient) or 5450
end

local StatsLoop = Loop("Stats", "AutoStats", 3, function()
    local Points = tonumber(Game.Stat("Points")) or 0
    if Points <= 0 then return end
    local Current = Stats.Read()
    local Order = type(Config().StatsOrder) == "table" and Config().StatsOrder or { }
    if #Order == 0 then return end
    local Steps = Stats.Plan(Points, Current, Order, Stats.Cap())
    local Remote
    pcall(function() Remote = LocalPlayer.PlayerGui.MainGui.StarterFrame.StatsFrame.RemoteEvent end)
    if not Remote then return end
    for _, Step in ipairs(Steps) do
        Remote:FireServer(Step[1], Step[2])
        task.wait(0.3)
    end
end)

---- Observation Haki ----
-- Functions.KenEvent:InvokeServer() สลับเปิด/ปิด / Character.Services.KenOpen = สถานะ (ในดัน Auto Dodge คุมเอง)
local KenLoop = Loop("Ken", "AutoKen", 2, function()
    local Character = Game.Character()
    local Services = Character and Character:FindFirstChild("Services")
    local Open = Services and Services:FindFirstChild("KenOpen")
    if not Open or Open.Value == true then return end
    if Character:GetAttribute("InDungeon") and Config().AutoDodge then return end
    local Remote = Game.Remote("Functions", "KenEvent")
    if Remote then task.spawn(function() pcall(function() Remote:InvokeServer() end) end) end
end)

---- Stop At Level ----
function Farm.LevelReached(Level, C)
    return C.StopAtLevel == true and (tonumber(Level) or 0) >= (tonumber(C.StopLevel) or math.huge)
end

task.spawn(function()
    while Alive() do
        if Config().AutoFarmLevel and Farm.LevelReached(Game.Level(), Config()) then
            local Set = Library.SetFlags and Library.SetFlags["KLAutoFarmLevel"]
            if Set then pcall(Set, false) else Config().AutoFarmLevel = false end
            SaveConfiguration()
            Library:Notify("Valkyrie Hub", ("Reached level %d - Auto Farm Level off"):format(Game.Level()), 8)
        end
        task.wait(5)
    end
end)

---- ============ PvP Tab ============ ----

-- Priority = last page of General (user 2026-11-21) - its controls are added further down, once Systems.Priority exists
BossUi.PriorityPage = Pages.Priority


local PvpPage = Pages.Pvp

local AimSection = PvpPage:Section({ Name = "Skill Aimbot", Icon = "crosshair", Side = 1 })

AimSection:Toggle({
    Name = "Skill Aimbot",
    Description = "Skills you use yourself fly at the nearest player instead of your mouse (farm targets still use Silent Aim)",
    Main = true,
    Flag = "KLPlayerAim",
    Default = Config().PlayerAim,
    Callback = function(Value)
        Config().PlayerAim = Value
        SaveConfiguration()
        if Value then Pvp.AimStart() else Pvp.AimStop() end
    end
})

for _, Each in ipairs({
    { "Use FOV", "AimUseFov", "Only pick players inside the FOV circle around your mouse" },
    { "Show FOV", "AimShowFov", "Draw the FOV circle on your screen (only you see it)" },
    { "Face Target", "AimFace", "Turn your character toward the target so skills go the same way" },
}) do
    AimSection:Toggle({ Name = Each[1], Description = Each[3], Flag = "KL" .. Each[2], Default = Config()[Each[2]],
        Callback = Setting(Each[2]) })
end

AimSection:Dropdown({
    Name = "Aim Mode",
    Description = "Mouse = closest to your mouse, Character = closest to you",
    Flag = "KLAimMode",
    Items = { "Mouse", "Character" },
    KeepOrder = true,
    Default = Config().AimMode,
    Callback = function(Value)
        if type(Value) == "string" and Value ~= "" then Setting("AimMode")(Value) end
    end
})

AimSection:Slider({ Name = "FOV Size", Description = "Radius of the FOV circle", Flag = "KLAimFov", Min = 40, Max = 600,
    Default = Config().AimFov, Suffix = " px", Callback = Setting("AimFov") })
AimSection:Slider({ Name = "Aim Range", Description = "Players farther than this are never picked", Flag = "KLAimRange",
    Min = 50, Max = 1500, Default = Config().AimRange, Suffix = " studs", Callback = Setting("AimRange") })
AimSection:Slider({ Name = "Prediction", Description = "Lead moving targets by this many seconds", Flag = "KLAimLead",
    Min = 0, Max = 0.5, Decimals = 0.01, Default = Config().AimLead, Suffix = "s", Callback = Setting("AimLead") })

local BountySection = PvpPage:Section({ Name = "Bounty Hunt", Icon = "skull", Side = 2 })

BountySection:Toggle({
    Name = "Auto Bounty Hunt",
    Description = "Turn PvP on and hunt players with PvP on for their bounty (other players can report you)",
    Main = true,
    Flag = "KLAutoBounty",
    Default = Config().AutoBounty,
    Callback = function(Value)
        Config().AutoBounty = Value
        SaveConfiguration()
        Pvp.Target, Pvp.IdleSince = nil, nil
        Sea.Said = nil
        if Value then Sea.Start() end
        Farm.Refresh()
    end
})

for _, Each in ipairs({
    { "Hop When No Target", "BountyHop", "Change server after Hop Wait seconds with no target" },
    { "Skip Friends", "BountySkipFriends", "Never target your Roblox friends (crew members are always skipped)" },
    { "Keep PvP On", "KeepPvp", "Turn PvP back on whenever the game turns it off" },
}) do
    BountySection:Toggle({ Name = Each[1], Description = Each[3], Flag = "KL" .. Each[2], Default = Config()[Each[2]],
        Callback = function(Value)
            Config()[Each[2]] = Value
            SaveConfiguration()
            if Each[2] == "KeepPvp" and Value then PvpLoop.Start() end
        end })
end

BountySection:Dropdown({
    Name = "Target Order",
    Description = "Which player to hunt first",
    Flag = "KLBountyOrder",
    Items = { "Highest Bounty", "Nearest", "Lowest Health" },
    KeepOrder = true,
    Default = Config().BountyOrder,
    Callback = function(Value)
        if type(Value) == "string" and Value ~= "" then Setting("BountyOrder")(Value) end
    end
})

BountySection:Textbox({
    Name = "Ignore Players",
    Placeholder = "name1, name2",
    Default = Config().BountyIgnore,
    Flag = "KLBountyIgnore",
    Callback = Setting("BountyIgnore")
})

BountySection:Slider({ Name = "Min Bounty", Description = "Skip players with less bounty", Flag = "KLBountyMin",
    Min = 0, Max = 1000000, Decimals = 1000, Default = Config().BountyMin, Callback = Setting("BountyMin") })
BountySection:Slider({ Name = "Min Level", Description = "Skip players below this level", Flag = "KLBountyMinLevel",
    Min = 0, Max = 5450, Default = Config().BountyMinLevel, Callback = Setting("BountyMinLevel") })
BountySection:Slider({ Name = "Level Gap", Description = "Skip players this many levels above you (0 = no limit)", Flag = "KLBountyLevelGap",
    Min = 0, Max = 3000, Decimals = 50, Default = Config().BountyLevelGap, Callback = Setting("BountyLevelGap") })
BountySection:Slider({ Name = "Give Up After", Description = "Seconds of fighting one player before skipping them for 15 minutes", Flag = "KLBountyGiveUp",
    Min = 15, Max = 300, Default = Config().BountyGiveUp, Suffix = "s", Callback = Setting("BountyGiveUp") })

local SafetySection = PvpPage:Section({ Name = "Safety", Icon = "shield", Side = 1 })

SafetySection:Toggle({
    Name = "Avoid Players",
    Description = "While farming, wait in the sky when another player comes close (friends and crew ignored)",
    Flag = "KLAvoidPlayers",
    Default = Config().AvoidPlayers,
    Callback = Setting("AvoidPlayers")
})

SafetySection:Toggle({
    Name = "Hop On Staff",
    Description = "When King Legacy staff join the server: turn the farms off and hop",
    Flag = "KLStaffHop",
    Default = Config().StaffHop,
    Callback = function(Value)
        Config().StaffHop = Value
        SaveConfiguration()
        if Value then Pvp.WatchStaff() end
    end
})

SafetySection:Slider({ Name = "Avoid Distance", Description = "How close another player can get before you go up", Flag = "KLAvoidRadius",
    Min = 30, Max = 600, Default = Config().AvoidRadius, Suffix = " studs", Callback = Setting("AvoidRadius") })

---- ============ ESP Tab ============ ----

local EspPage = Pages.Esp
local EspSection = EspPage:Section({ Name = "ESP", Icon = "eye", Side = 1 })

for _, Each in ipairs({
    { "Player ESP", "EspPlayers", "Name, level, health, bounty and distance over every player (friends / crew in green)" },
    { "Boss ESP", "EspBosses", "Every boss, sea boss and sea event that is alive" },
    { "Fruit ESP", "EspFruits", "Devil fruits spawned or dropped on the map" },
    { "Chest ESP", "EspChests", "Boss, sea event and Legacy Island chests" },
    { "Mob ESP", "EspMobs", "Every mob near you" },
    { "NPC ESP", "EspNpcs", "Quest givers, shops and trainers" },
    { "Island ESP", "EspIslands", "Every island of this sea" },
    { "Pearl ESP", "EspPearls", "Pearl clams on the ground (Third Sea: Luma Grove, The Shallow, The Unearthly - a new one every 20 min)" },
}) do
    EspSection:Toggle({ Name = Each[1], Description = Each[3], Flag = "KL" .. Each[2], Default = Config()[Each[2]],
        Callback = function(Value)
            Config()[Each[2]] = Value
            SaveConfiguration()
            if Value then Esp.Start() end
        end })
end

EspSection:Slider({ Name = "ESP Range", Description = "Nothing farther than this gets a card", Flag = "KLEspRange",
    Min = 200, Max = 30000, Decimals = 100, Default = Config().EspRange, Suffix = " studs", Callback = Setting("EspRange") })
EspSection:Slider({ Name = "Text Size", Description = "Size of the ESP text", Flag = "KLEspTextSize",
    Min = 8, Max = 24, Default = Config().EspTextSize, Callback = Setting("EspTextSize") })


---- ============ Travel ============ ----
--
-- วาร์ปด้วย CFrame ได้ทั้งแมพ (วัดสด 2026-11-14 ไม่เด้งกลับ) / เกาะ = workspace.Island.* (Model) /
-- NPC = workspace.AllNPC.* (Part) / จุดลงเกาะ = ยิง ray ลงจากเหนือกลางเกาะ ชนเฉพาะเกาะนั้น

Travel = { }

-- ชื่อเรียง A-Z ไม่ซ้ำ ข้ามชื่อที่ขึ้นต้นด้วย "(" (โมเดลดันจำลอง) และชื่อว่าง
function Travel.Names(Children, Accept)
    local Seen, List = { }, { }
    for _, Child in ipairs(Children) do
        local Name = Child.Name
        if Name ~= "" and Name:sub(1, 1) ~= "(" and not Seen[Name] and (not Accept or Accept(Child)) then
            Seen[Name] = true
            table.insert(List, Name)
        end
    end
    table.sort(List, function(A, B) return A:lower() < B:lower() end)
    return List
end

function Travel.Islands()
    local Folder = workspace:FindFirstChild("Island")
    return Travel.Names(Folder and Folder:GetChildren() or { }, function(Child) return Child:IsA("Model") end)
end

function Travel.Npcs()
    local Folder = workspace:FindFirstChild("AllNPC")
    return Travel.Names(Folder and Folder:GetChildren() or { }, function(Child) return Child:IsA("BasePart") end)
end

function Travel.IslandPoint(Model)
    local Center, Size = Model:GetBoundingBox()
    local Top = Center.Position + Vector3.new(0, Size.Y / 2 + 50, 0)
    local Params = RaycastParams.new()
    Params.FilterType = Enum.RaycastFilterType.Include
    Params.FilterDescendantsInstances = { Model }
    local Hit = workspace:Raycast(Top, Vector3.new(0, -(Size.Y + 100), 0), Params)
    return (Hit and Hit.Position or Center.Position) + Vector3.new(0, 5, 0)
end

function Travel.To(Position)
    local Character, Root = Game.Character()
    if not Root then return false end
    -- ฟาร์มที่เปิดอยู่จะดึงตัวกลับ -> แจ้ง
    if Farm.Running then Library:Notify("Valkyrie Hub", "A farm is running and may pull you back", 4) end
    Root.CFrame = CFrame.new(Position)
    Root.AssemblyLinearVelocity = Vector3.zero
    return true
end

---- ============ Codes ============ ----
-- Functions.redeemcode:InvokeServer(โค้ด) -> (สำเร็จ, ข้อความ) / ที่ใช้แล้ว = PlayerStats.CodeUsed (JSON) /
-- เกมไม่มีรายชื่อโค้ดฝั่ง client -> รายชื่อจาก wiki (2026-11-17)

Codes = { }
Codes.List = {
    "DinoxLive", "Peodiz", "TRADE8SLOTS", "4BVISITS", "DragonColorRefund", "RainbowDragon", "<3LEEPUNGG",
    "WELCOMETOKINGLEGACY", "SKGames", "LEGACYISLAND", "FREESTATSRESET", "2MFAV", "HALLOWEENRESET", "UPDATE11PART1",
    "PITYSYSTEM", "MYTHICALDRAGON", "MOBILEFIXED",
}

-- โค้ดที่ยังไม่ใช้ (ไม่สนตัวพิมพ์เล็กใหญ่ ไม่ซ้ำ)
function Codes.Pending(List, Used)
    local Lower, Seen, Out = { }, { }, { }
    for Name in pairs(Used or { }) do Lower[tostring(Name):lower()] = true end
    for _, Code in ipairs(List) do
        local Key = Code:lower()
        if not Lower[Key] and not Seen[Key] then
            Seen[Key] = true
            table.insert(Out, Code)
        end
    end
    return Out
end

function Codes.Used()
    local Ok, Data = pcall(function() return HttpService:JSONDecode(Game.Stat("CodeUsed")) end)
    return Ok and type(Data) == "table" and Data or { }
end

function Codes.RedeemAll()
    if Codes.Busy then return end
    local Remote = Game.Remote("Functions", "redeemcode")
    if not Remote then return end
    Codes.Busy = true
    task.spawn(function()
        local Done = 0
        for _, Code in ipairs(Codes.Pending(Codes.List, Codes.Used())) do
            if not Alive() then break end
            local Ok, Success = pcall(function() return Remote:InvokeServer(Code) end)
            if Ok and Success then Done = Done + 1 end
            task.wait(1.5)
        end
        Codes.Busy = false
        Library:Notify("Valkyrie Hub", ("Codes: redeemed %d new"):format(Done), 6)
    end)
end

local TravelPage = Pages.Travel

local CodeSection = Pages.Rewards:Section({ Name = "Codes", Icon = "gift", Side = 2 })
CodeSection:Toggle({
    Name = "Auto Redeem Codes",
    Description = "Redeem every known code you have not used yet each time the hub loads",
    Flag = "KLAutoCodes",
    Default = Config().AutoCodes,
    Callback = function(Value)
        Config().AutoCodes = Value
        SaveConfiguration()
        if Value then Codes.RedeemAll() end
    end
})
CodeSection:Button({ Name = "Redeem All Codes", Callback = function() Codes.RedeemAll() end })


---- ============ Player / Rewards / Visuals / Server (Spectrum parity, วัดสด Third Sea 2026-11-20) ============ ----
--
-- source เกม decompile ไว้ที่ ~/Opiumware/workspace/kl_src (ทุก LocalScript / ModuleScript) + kl_npc3 (หน้าต่าง NPC ฝั่ง server)

Library:AddLanguage("th", {
    ["Player"] = "ผู้เล่น",
    ["Movement"] = "การเคลื่อนที่",
    ["Walk Speed"] = "ความเร็วเดิน",
    ["Use Walk Speed"] = "ใช้ความเร็วเดิน",
    ["Keep this walk speed (the game walks 16, runs 50). Stays off while the game freezes you"] = "เดินด้วยความเร็วนี้ (เกมเดิน 16 วิ่ง 50) ไม่แตะตอนเกมล็อกตัว",
    ["Use Jump Power"] = "ใช้แรงกระโดด",
    ["Jump Power"] = "แรงกระโดด",
    ["Jump height from the ground"] = "แรงกระโดดจากพื้น",
    ["Air Jump Power"] = "แรงกระโดดกลางอากาศ",
    ["Upward push of each air jump (Geppo). 0 = game value"] = "แรงดันขึ้นของการกระโดดกลางอากาศแต่ละครั้ง (Geppo) 0 = ค่าของเกม",
    ["Infinite Geppo"] = "Geppo ไม่จำกัด",
    ["Refills air jumps, pauses before the game counts it as spam"] = "เติมกระโดดกลางอากาศ พักก่อนเกมจับว่ากดรัว",
    ["No Stun"] = "ไม่สะเทือน",
    ["Hits do not freeze you"] = "โดนตีแล้วไม่หยุดชะงัก",
    ["Knockback Limit"] = "จำกัดแรงกระเด็น",
    ["Cancel knockback stronger than the limit below"] = "ยกเลิกแรงผลักที่เกินค่าด้านล่าง",
    ["Knockback Cap"] = "เพดานแรงกระเด็น",
    ["Studs per second"] = "สตั๊ดต่อวินาที",
    ["Dash During Skills"] = "แดชระหว่างใช้สกิล",
    ["Dash even while a skill is still playing"] = "แดชได้แม้สกิลยังเล่นไม่จบ",
    ["Dash Style"] = "ท่าแดช",
    ["Every dash uses this weapon's dash animation (None = your own)"] = "ทุกแดชใช้ท่าแดชของอาวุธนี้ (None = ของเดิม)",
    ["Rewards"] = "รางวัล",
    ["Auto Claim Gifts"] = "รับของขวัญอัตโนมัติ",
    ["Claim gifts other players sent you as soon as they arrive"] = "รับของขวัญที่ผู้เล่นอื่นส่งมาทันทีที่มาถึง",
    ["Claim Gifts"] = "รับของขวัญ",
    ["Auto Daily Reward"] = "รับรางวัลรายวันอัตโนมัติ",
    ["Claim the daily login reward when it is ready"] = "รับรางวัลล็อกอินรายวันเมื่อพร้อม",
    ["Auto Claim Battle Pass"] = "รับ Battle Pass อัตโนมัติ",
    ["Claim every Battle Pass tier you reached"] = "รับรางวัล Battle Pass ทุกขั้นที่ถึงแล้ว",
    ["Unlock Gold Pass With Gems"] = "ปลดล็อก Gold Pass ด้วยเพชร",
    ["Spends gems like the gem button in the game (asks once)"] = "ใช้เพชรเหมือนกดปุ่มเพชรในเกม",
    ["Auto Accept Ally"] = "รับพันธมิตรอัตโนมัติ",
    ["Accept every ally invite sent to you"] = "ยอมรับคำเชิญพันธมิตรทุกคำเชิญที่ส่งมาหาคุณ",
    ["Items"] = "ไอเทม",
    ["Auto x2 EXP"] = "ใช้ x2 EXP อัตโนมัติ",
    ["Use the shortest x2 EXP item whenever x2 EXP runs out"] = "ใช้ไอเทม x2 EXP ที่สั้นสุดเมื่อเวลา x2 EXP หมด",
    ["Auto Open Reward Items"] = "เปิดไอเทมรางวัลอัตโนมัติ",
    ["Opens money / gem packs and bundles. Never fruits, Refund Stats or rerolls"] = "เปิดแพ็กเงิน เพชร และบันเดิล ไม่แตะผลไม้ Refund Stats หรือของรีโรล",
    ["Reset Stats"] = "รีเซ็ตสเตตัส",
    ["Allow Paying Gems"] = "ยอมจ่ายเพชร",
    ["Reset with 25 gems when no free reset is left"] = "รีเซ็ตด้วย 25 เพชรถ้าไม่มีแบบฟรี",
    ["Look"] = "รูปลักษณ์",
    ["Title"] = "ฉายา",
    ["Titles you unlocked"] = "ฉายาที่คุณปลดล็อกแล้ว",
    ["Equip Title"] = "ใส่ฉายา",
    ["Title Color"] = "สีฉายา",
    ["Equip Title Color"] = "ใส่สีฉายา",
    ["Armament Color"] = "สีฮาคิเกราะ",
    ["Armament colors you own"] = "สีฮาคิเกราะที่คุณมี",
    ["Equip Armament Color"] = "ใส่สีฮาคิเกราะ",
    ["Allow Paying Gems For Shade"] = "ยอมจ่ายเพชรสุ่มสีฮาคิ",
    ["Roll Armament Shade"] = "สุ่มสีฮาคิเกราะ",
    ["Pays 5 gems at Shroom for a random armament shade"] = "จ่าย 5 เพชรที่ Shroom สุ่มสีฮาคิเกราะ",
    ["Visuals"] = "ภาพ",
    ["Full Bright"] = "สว่างเต็มที่",
    ["No Fog"] = "อากาศใส",
    ["Remove fog from the horizon"] = "ลบหมอกออกจากขอบฟ้า",
    ["No Shadows"] = "ไร้เงา",
    ["Freeze Time"] = "หยุดเวลา",
    ["Hour"] = "ชั่วโมง",
    ["Field Of View"] = "มุมกล้อง",
    ["Max Zoom"] = "ซูมไกล",
    ["Hide Combat Effects"] = "ซ่อนเอฟเฟกต์การต่อสู้",
    ["Uses the game's Hide All Effects setting"] = "ใช้การตั้งค่าซ่อนเอฟเฟกต์ทั้งหมดของเกม",
    ["RTX Graphics"] = "กราฟิกแบบ RTX",
    ["Warm sky, bloom and sharper colors (your screen only)"] = "ท้องฟ้าอุ่น แสงฟุ้ง สีคมขึ้น (เห็นแค่จอคุณ)",
    ["Performance"] = "ประสิทธิภาพ",
    ["AFK Screen"] = "หน้าจอ AFK",
    ["Stops 3D rendering and shows a dark screen (huge FPS / heat saving)"] = "หยุดเรนเดอร์ 3D แล้วขึ้นจอมืด (ประหยัดเครื่องมาก)",
    ["Background Saver"] = "ประหยัดตอนสลับจอ",
    ["Lowers FPS while the Roblox window is not focused"] = "ลด FPS ตอนไม่ได้อยู่หน้าจอ Roblox",
    ["Background FPS"] = "FPS ตอนสลับจอ",
    ["Hide Other Players"] = "ซ่อนผู้เล่นคนอื่น",
    ["Other characters become invisible on your screen"] = "ตัวละครคนอื่นหายจากจอคุณ",
    ["Privacy"] = "ความเป็นส่วนตัว",
    ["Incognito"] = "ไม่ระบุตัวตน",
    ["Replace your name and user ID on your screen"] = "แทนชื่อและ user ID ของคุณบนจอ",
    ["Alias"] = "ชื่อแฝง",
    ["Hide Game UI"] = "ซ่อน UI เกม",
    ["Server"] = "เซิร์ฟเวอร์",
    ["Rejoin"] = "เข้าเซิร์ฟเดิมใหม่",
    ["Hop Server"] = "ย้ายเซิร์ฟ",
    ["Hop To Smallest Server"] = "ย้ายไปเซิร์ฟคนน้อยสุด",
    ["Hop To Lowest Ping"] = "ย้ายไปเซิร์ฟปิงต่ำสุด",
    ["Auto Hop Every"] = "ย้ายเซิร์ฟอัตโนมัติทุก",
    ["Auto Hop"] = "ย้ายเซิร์ฟอัตโนมัติ",
    ["Hop to another server on a timer"] = "ย้ายเซิร์ฟตามเวลาที่ตั้ง",
    ["Copy Job ID"] = "คัดลอก Job ID",
    ["Job ID"] = "Job ID",
    ["Paste a Job ID from Copy Job ID"] = "วาง Job ID ที่ได้จากปุ่มคัดลอก",
    ["Join Job ID"] = "เข้าเซิร์ฟตาม ID",
    ["Unlock All Islands"] = "ปลดล็อกทุกเกาะ",
    ["Visits every island of this sea you have not unlocked"] = "บินไปทุกเกาะในทะเลนี้ที่ยังไม่ปลดล็อก",
    ["Boss"] = "บอส",
    ["Travel To Boss"] = "เดินทางไปหาบอส",
    ["Bosses alive in this server"] = "บอสที่เกิดอยู่ในเซิร์ฟนี้",
    ["Mob ESP"] = "ESP มอน",
    ["Every mob near you"] = "มอนทุกตัวใกล้คุณ",
    ["NPC ESP"] = "ESP NPC",
    ["Quest givers, shops and trainers"] = "NPC เควส ร้าน และครูฝึก",
    ["Island ESP"] = "ESP เกาะ",
    ["Every island of this sea"] = "ทุกเกาะในทะเลนี้",
    ["Pearl ESP"] = "ESP ไข่มุก",
    ["Pearl clams on the ground (Third Sea: Luma Grove, The Shallow, The Unearthly - a new one every 20 min)"] = "หอยมีไข่มุกบนพื้น (ทะเล 3: Luma Grove, The Shallow, The Unearthly เกิดใหม่ทุก 20 นาที)",
})

local Move = { MaxJump = nil, Presses = { } }
Systems.Move = { Stop = function() Move.Stop() end }

-- ค่าเดิมของเกมก่อนเราแตะ (คืนตอนปิด)
function Move.Apply(Humanoid, C)
    if C.WalkSpeedOn and Humanoid.WalkSpeed > 0 and Humanoid.WalkSpeed ~= C.WalkSpeed then
        Humanoid.WalkSpeed = tonumber(C.WalkSpeed) or 50
    end
    if C.JumpOn and (tonumber(C.JumpPower) or 0) > 0 then
        Humanoid.UseJumpPower = true
        if Humanoid.JumpPower ~= C.JumpPower then Humanoid.JumpPower = C.JumpPower end
    end
end

-- Geppo: เกมนับกดรัว (ห่างกัน <=0.75 วิ) เกิน MaxJump + 5 = ลบหัว -> หยุดเติมเมื่อกดรัวถึง MaxJump + 3
function Move.GeppoSafe(Presses, Now, Max)
    local Chain = 0
    for Index = #Presses, 1, -1 do
        local Gap = (Index == #Presses) and (Now - Presses[Index]) or (Presses[Index + 1] - Presses[Index])
        if Gap > 0.75 then break end
        Chain = Chain + 1
    end
    return Chain < (Max or 0) + 3
end

-- จำกัดแรงกระเด็น: mover ที่ไม่ใช่ของเกมเอง (Geppo / Dash) และแรงเกินเพดาน = ยกเลิก
Move.OwnMovers = { GeppoBV = true, DashBV = true }
function Move.IsKnockback(Mover, Cap)
    if Move.OwnMovers[Mover.Name] then return false end
    local Velocity
    if Mover:IsA("BodyVelocity") then Velocity = Mover.Velocity
    elseif Mover:IsA("LinearVelocity") then Velocity = Mover.VectorVelocity
    else return false end
    return Velocity.Magnitude > (tonumber(Cap) or 80)
end

function Move.Bind(Character)
    local C = Config()
    local Root = Character:WaitForChild("HumanoidRootPart", 10)
    if not Root then return end
    TrackConnection(Character.ChildAdded:Connect(function(Child)
        if Child.Name == "Stun" and Config().NoStun then task.defer(pcall, Child.Destroy, Child) end
    end))
    -- เกมตั้ง WalkSpeed / JumpPower ใหม่ถี่มาก (วัดสด: ตั้ง 80 แล้วกลับเป็น 16 ภายใน 0.5 วิ) -> ตั้งทับทันทีที่เกมเปลี่ยน
    local Humanoid = Character:WaitForChild("Humanoid", 10)
    if Humanoid then
        for _, Property in ipairs({ "WalkSpeed", "JumpPower" }) do
            TrackConnection(Humanoid:GetPropertyChangedSignal(Property):Connect(function()
                if Move.Running then task.defer(pcall, Move.Apply, Humanoid, Config()) end
            end))
        end
    end
    TrackConnection(Root.ChildAdded:Connect(function(Child)
        local Now = Config()
        if Child.Name == "GeppoBV" and (tonumber(Now.AirJumpPower) or 0) > 0 then
            task.defer(function()
                pcall(function()
                    local V = Child.Velocity
                    Child.Velocity = Vector3.new(V.X, Now.AirJumpPower, V.Z)
                end)
            end)
        elseif Now.KnockbackLimit and (Child:IsA("BodyVelocity") or Child:IsA("LinearVelocity")) then
            task.defer(function()
                if Child.Parent and Move.IsKnockback(Child, Now.KnockbackCap) then pcall(Child.Destroy, Child) end
            end)
        end
    end))
    local Services = Character:WaitForChild("Services", 10)
    local Client = Services and Services:WaitForChild("Client", 10)
    local Charges = Client and Client:WaitForChild("cds", 10)
    if Charges then
        local Last = Charges.Value
        TrackConnection(Charges.Changed:Connect(function(Value)
            local Now = os.clock()
            if Value < Last then
                table.insert(Move.Presses, Now)
                if #Move.Presses > 30 then table.remove(Move.Presses, 1) end
            end
            Last = Value
            if Config().InfiniteGeppo and Move.MaxJump and Value < Move.MaxJump
                and Move.GeppoSafe(Move.Presses, Now, Move.MaxJump) then
                task.delay(0.1, function()
                    if Charges.Parent and Charges.Value < Move.MaxJump then Charges.Value = Move.MaxJump end
                end)
            end
        end))
    end
    if Config().NoStun then
        local Stun = Character:FindFirstChild("Stun")
        if Stun then pcall(Stun.Destroy, Stun) end
    end
    if C.DashAnySkill then Character:SetAttribute("IgnoreDash", true) end
end

function Move.AnyOn()
    local C = Config()
    return C.WalkSpeedOn or C.JumpOn or C.InfiniteGeppo or C.NoStun or C.KnockbackLimit or (tonumber(C.AirJumpPower) or 0) > 0
        or C.DashAnySkill or (C.DashStyle and C.DashStyle ~= "None")
end

function Move.Start()
    if Move.Running then return end
    Move.Running = true
    if not Move.MaxJump then
        task.spawn(function()
            local Remote = Game.Remote("Functions", "GetMaxJump")
            local Ok, Value = pcall(function() return Remote:InvokeServer() end)
            Move.MaxJump = Ok and tonumber(Value) or 3
        end)
    end
    if LocalPlayer.Character then task.spawn(Move.Bind, LocalPlayer.Character) end
    Move.Added = LocalPlayer.CharacterAdded:Connect(function(Character) task.spawn(Move.Bind, Character) end)
    TrackConnection(Move.Added)
    task.spawn(function()
        while Alive() and Move.AnyOn() do
            local Character, _, Humanoid = Game.Character()
            if Humanoid then
                local C = Config()
                pcall(Move.Apply, Humanoid, C)
                Character:SetAttribute("IgnoreDash", C.DashAnySkill and true or nil)
                if C.DashStyle and C.DashStyle ~= "None" then
                    local Tool = Character:FindFirstChildOfClass("Tool")
                    if Tool and Tool:GetAttribute("CustomDash") ~= C.DashStyle then Tool:SetAttribute("CustomDash", C.DashStyle) end
                end
            end
            task.wait(0.2)
        end
        Move.Stop()
    end)
end

function Move.Stop()
    Move.Running = false
    if Move.Added then pcall(function() Move.Added:Disconnect() end) Move.Added = nil end
    local Character = LocalPlayer.Character
    if Character then pcall(function() Character:SetAttribute("IgnoreDash", nil) end) end
end

-- ท่าแดชที่เกมมี (CustomWeaponAnims.<ชื่อ>.Dash)
function Move.DashStyles()
    local List = { "None" }
    local Anim = Chest:FindFirstChild("Animation")
    local Custom = Anim and Anim:FindFirstChild("CustomWeaponAnims")
    for _, Folder in ipairs(Custom and Custom:GetChildren() or { }) do
        if Folder:FindFirstChild("Dash") then table.insert(List, Folder.Name) end
    end
    table.sort(List, function(A, B) if A == "None" then return true elseif B == "None" then return false end return A < B end)
    return List
end

---- Rewards ----
-- ของขวัญ: Functions.Transactions("GetTransactions") -> { { GiftID, GiftItem, Sender } } / nil = ไม่มี
--          ("ReceiveGift", { GiftID }) == "Success"
-- ล็อกอินรายวัน: Functions.Reward:InvokeServer() (PlayerStats.LoginRewards { CurrentDay, OsTime })
-- Battle Pass: Functions.ClaimAllBattlepass() / Gold = BuyBattlepass() (เพชร)
-- พันธมิตร: Functions.Ally({ Action = "Get" }) -> { [ชื่อที่เชิญเรา] = true } / ({ Action = "Accept", Target = ชื่อ })
local Reward = { }

-- เรียก remote แบบมีเวลาจำกัด (GetRewards ไม่มี args เคยค้างไม่คืน)
function Reward.Call(Timeout, Fn, ...)
    local Args, Result, Done = table.pack(...), nil, false
    task.spawn(function()
        local Out = table.pack(pcall(Fn, table.unpack(Args, 1, Args.n)))
        Result, Done = Out, true
    end)
    local Started = os.clock()
    while not Done and os.clock() - Started < Timeout do task.wait(0.1) end
    if not (Done and Result[1]) then return nil end
    return table.unpack(Result, 2, Result.n)
end

-- ของขวัญที่ยังไม่รับ (ข้ามรายการเสีย)
function Reward.GiftIds(List)
    local Out = { }
    for _, Gift in ipairs(type(List) == "table" and List or { }) do
        if type(Gift) == "table" and Gift.GiftID ~= nil then table.insert(Out, Gift.GiftID) end
    end
    return Out
end

function Reward.ClaimGifts()
    local Remote = Game.Remote("Functions", "Transactions")
    if not Remote then return 0 end
    local Done = 0
    for _, Id in ipairs(Reward.GiftIds(Reward.Call(8, Remote.InvokeServer, Remote, "GetTransactions"))) do
        if Reward.Call(8, Remote.InvokeServer, Remote, "ReceiveGift", { GiftID = Id }) == "Success" then Done = Done + 1 end
        task.wait(0.5)
    end
    if Done > 0 then Library:Notify("Valkyrie Hub", ("Claimed %d gift(s)"):format(Done), 5) end
    return Done
end

-- รายวันพร้อมรับ = ข้ามวัน UTC หรือครบ 24 ชม. จากครั้งล่าสุด (OsTime) - ไม่พร้อม server ตอบ false เอง
function Reward.DailyReady(Login, Now)
    if type(Login) ~= "table" then return true end
    local Last = tonumber(Login.OsTime) or 0
    return Now - Last >= 86400 or math.floor(Now / 86400) > math.floor(Last / 86400)
end

function Reward.Daily()
    local Ok, Login = pcall(function() return HttpService:JSONDecode(Game.Stat("LoginRewards")) end)
    if not Reward.DailyReady(Ok and Login or nil, os.time()) then return false end
    if os.clock() - (Reward.DailyAt or -1e9) < 600 then return false end
    Reward.DailyAt = os.clock()
    local Remote = Game.Remote("Functions", "Reward")
    local Claimed = Remote and Reward.Call(10, Remote.InvokeServer, Remote)
    if Claimed then Library:Notify("Valkyrie Hub", "Daily login reward claimed", 5) end
    return Claimed and true or false
end

-- ขั้นที่ยังไม่รับ: PlayerStats.Battlepass { FreeClaim = { ขั้น }, GoldClaim = { ขั้น } } / BattlepassLevel (สูงสุด 30)
-- รับทีละขั้น = Functions.ClaimBattlepass("Free" | "Gold", ขั้น) (ClaimAllBattlepass ต้องมี Gold Pass - วัดสดคืน nil)
function Reward.Unclaimed(Pass, Level, Track)
    local Claimed = { }
    for _, Tier in ipairs(type(Pass) == "table" and type(Pass[Track .. "Claim"]) == "table" and Pass[Track .. "Claim"] or { }) do
        Claimed[tonumber(Tier) or -1] = true
    end
    local Out = { }
    for Tier = 1, math.min(tonumber(Level) or 0, 30) do
        if not Claimed[Tier] then table.insert(Out, Tier) end
    end
    return Out
end

function Reward.BattlePass()
    if os.clock() - (Reward.PassAt or -1e9) < 120 then return end
    Reward.PassAt = os.clock()
    local Remote = Game.Remote("Functions", "ClaimBattlepass")
    if not Remote then return end
    local Ok, Pass = pcall(function() return HttpService:JSONDecode(Game.Stat("Battlepass")) end)
    if not Ok then return end
    Reward.GoldTried = Reward.GoldTried or { }
    local Done = 0
    for _, Track in ipairs({ "Free", "Gold" }) do
        for _, Tier in ipairs(Reward.Unclaimed(Pass, Game.Stat("BattlepassLevel"), Track)) do
            local Key = Track .. Tier
            -- ลองขั้นละครั้งต่อ session (ขั้นที่สายนี้ไม่มีของ server ตอบ nil ทุกครั้ง - วัดสด Free ขั้น 2/4/5/7/11)
            if not Reward.GoldTried[Key] then
                Reward.GoldTried[Key] = true
                if Reward.Call(8, Remote.InvokeServer, Remote, Track, Tier) then Done = Done + 1 end
                task.wait(0.4)
            end
        end
    end
    if Done > 0 then Library:Notify("Valkyrie Hub", ("Battle Pass: claimed %d tier(s)"):format(Done), 5) end
end

function Reward.BuyGold()
    local Remote = Game.Remote("Functions", "BuyBattlepass")
    local Ok = Remote and Reward.Call(10, Remote.InvokeServer, Remote)
    Library:Notify("Valkyrie Hub", Ok and "Gold Pass unlocked" or "Gold Pass not unlocked (gems / already owned)", 5)
end

function Reward.Allies()
    local Remote = Game.Remote("Functions", "Ally")
    local Pending = Remote and Reward.Call(8, Remote.InvokeServer, Remote, { Action = "Get" })
    for Name in pairs(type(Pending) == "table" and Pending or { }) do
        if Players:FindFirstChild(Name) then
            Reward.Call(8, Remote.InvokeServer, Remote, { Action = "Accept", Target = Name })
            task.wait(0.5)
        end
    end
end

---- Collectibles (PlayerStats.Collectible JSON { ชื่อ = จำนวน } / Events.UseCollectible:FireServer(ชื่อ)) ----
Reward.Exp = { "x2 EXP 15 MINS", "x2 EXP 1 HOUR", "x2 EXP 4 HOURS", "x2 EXP 12 HOURS", "x2 EXP 24 HOURS" }
-- เปิดได้: แพ็กเงิน / เพชร / บันเดิล (ไม่มีผลไม้ Refund Stats Race Rerolls ท่า หรือของปลดล็อกถาวร)
function Reward.IsPack(Name)
    return Name:match("^MoneyTier%d$") ~= nil or Name:match("^GemTier%d$") ~= nil
        or Name:match(" Bundle$") ~= nil or Name:match(" Pack$") ~= nil
end

function Reward.Owned()
    local Ok, Data = pcall(function() return HttpService:JSONDecode(Game.Stat("Collectible")) end)
    return Ok and type(Data) == "table" and Data or { }
end

-- x2 EXP ที่จะใช้: หมดเวลาแล้ว + มีของ = อันที่สั้นสุด
function Reward.NextExp(Owned, Left)
    if (tonumber(Left) or 0) > 0 then return nil end
    for _, Name in ipairs(Reward.Exp) do
        if (tonumber(Owned[Name]) or 0) > 0 then return Name end
    end
    return nil
end

function Reward.Collectibles()
    local C, Owned = Config(), Reward.Owned()
    local Remote = Game.Remote("Events", "UseCollectible")
    if not Remote then return end
    if C.AutoX2Exp then
        local Left = (tonumber(Game.Stat("X2ExpTime")) or 0) - os.time()
        local Name = Reward.NextExp(Owned, Left)
        if Name then pcall(Remote.FireServer, Remote, Name) task.wait(1) end
    end
    if C.AutoPacks then
        for Name, Count in pairs(Owned) do
            if Reward.IsPack(Name) and (tonumber(Count) or 0) > 0 then
                pcall(Remote.FireServer, Remote, Name)
                task.wait(1)
            end
        end
    end
end

function Reward.AnyOn()
    local C = Config()
    return C.AutoGifts or C.AutoDaily or C.AutoBattlePass or C.AutoAlly or C.AutoX2Exp or C.AutoPacks
end

function Reward.Start()
    if Reward.Running then return end
    Reward.Running = true
    task.spawn(function()
        while Alive() and Reward.AnyOn() do
            local C = Config()
            if C.AutoGifts and os.clock() - (Reward.GiftAt or -1e9) > 60 then Reward.GiftAt = os.clock() pcall(Reward.ClaimGifts) end
            if C.AutoDaily then pcall(Reward.Daily) end
            if C.AutoBattlePass then pcall(Reward.BattlePass) end
            if C.AutoAlly then pcall(Reward.Allies) end
            if C.AutoX2Exp or C.AutoPacks then pcall(Reward.Collectibles) end
            local Until = os.clock() + 10
            while Alive() and os.clock() < Until do task.wait(0.5) end
        end
        Reward.Running = false
    end)
end

---- Stats / Look ----
-- รีเซ็ต: EtcFunction "ResetStats" (ฟรีเมื่อ PlayerStats.RestatsStock > 0 / ไม่งั้นเกมหัก 25 เพชร)
-- ฉายา: PlayerStats.TitleStore (JSON) / Functions.EquipTitle(ชื่อ) / สี = EtcFunction "GetTitleColors" + "EquipTitleColor" { ColorName }
-- สีฮาคิ: PlayerStats.ColorTable (JSON) / Functions.ArmamentColorEquip(ชื่อ)
local Look = { }

function Look.ResetStats()
    local Free = (tonumber(Game.Stat("RestatsStock")) or 0) > 0
    if not Free and not Config().ResetPayGems then
        Library:Notify("Valkyrie Hub", "No free reset left - turn on Allow Paying Gems", 5)
        return
    end
    local Remote = Game.Remote("Functions", "EtcFunction")
    local Ok = Remote and Reward.Call(10, Remote.InvokeServer, Remote, "ResetStats")
    Library:Notify("Valkyrie Hub", Ok and "Stats reset" or "Stats not reset", 5)
end

-- รายชื่อจาก JSON: list ของชื่อ หรือ map ชื่อ -> true/จำนวน
function Look.Names(Json)
    local Ok, Data = pcall(function() return HttpService:JSONDecode(Json or "[]") end)
    local Out = { }
    if Ok and type(Data) == "table" then
        for Key, Value in pairs(Data) do
            if type(Key) == "number" and type(Value) == "string" then table.insert(Out, Value)
            elseif type(Key) == "string" and Value then table.insert(Out, Key) end
        end
    end
    table.sort(Out)
    return Out
end

function Look.Titles() return Look.Names(Game.Stat("TitleStore")) end
function Look.Armaments()
    local List = Look.Names(Game.Stat("ColorTable"))
    if not table.find(List, "White") then table.insert(List, 1, "White") end
    return List
end

-- สีฉายา: TitleModule.TitleColorModule { ชื่อ = { Obtain = จำนวนฉายาที่ต้องมี } } / EtcFunction "GetTitleColors" = จำนวนฉายาที่มี
function Look.ColorsFor(Module, Count)
    local Out = { }
    for Name, Data in pairs(type(Module) == "table" and Module or { }) do
        if type(Data) == "table" and (tonumber(Data.Obtain) or 0) <= (tonumber(Count) or 0) then table.insert(Out, Name) end
    end
    table.sort(Out)
    return Out
end

function Look.TitleColors()
    local Remote = Game.Remote("Functions", "EtcFunction")
    local Count = Remote and Reward.Call(8, Remote.InvokeServer, Remote, "GetTitleColors")
    local Titles = Chest.Modules:FindFirstChild("TitleModule")
    return Look.ColorsFor(Game.Require(Titles and Titles:FindFirstChild("TitleColorModule")), Count)
end

-- กดปุ่มที่ server รอคลิก = VirtualInputManager ตรงปุ่ม (Items.ClickAccept, มือถือใช้ touch)
function Look.Click(Button)
    return Items.ClickAccept(nil, Button)
end

-- NPC ฝั่ง server ที่ต้องคลิกปุ่มจริง (Accept / Gem): คุย -> รอหน้าต่าง -> กดปุ่มชื่อนี้
function Look.NpcButton(NpcName, ButtonName)
    local Part = workspace:FindFirstChild("AllNPC") and workspace.AllNPC:FindFirstChild(NpcName)
    local _, Root = Game.Character()
    if not (Part and Root) then
        Library:Notify("Valkyrie Hub", NpcName .. " is not in this sea", 5)
        return false
    end
    Root.CFrame = CFrame.new(Part.Position + Vector3.new(0, 3, 6))
    task.wait(0.5)
    local Remote = Game.Remote("Functions", "CheckQuest")
    task.spawn(pcall, Remote.InvokeServer, Remote, Part)
    local Gui
    local Started = os.clock()
    while not Gui and os.clock() - Started < 5 do
        task.wait(0.1)
        Gui = LocalPlayer.PlayerGui:FindFirstChild(NpcName)
    end
    if not Gui then return false end
    local Button = Gui:FindFirstChild(ButtonName, true)
    if not (Button and Button:IsA("GuiButton")) then return false end
    local Clicked = Look.Click(Button)
    task.wait(1)
    local Del = Gui:FindFirstChild("DelGui", true)
    if Del and Del:IsA("RemoteEvent") then pcall(Del.FireServer, Del) end
    return Clicked
end

function Look.RollShade()
    if not Config().ShadePayGems then
        Library:Notify("Valkyrie Hub", "Turn on Allow Paying Gems For Shade first", 5)
        return
    end
    if (tonumber(Game.Stat("Gem")) or 0) < 5 then
        Library:Notify("Valkyrie Hub", "Not enough gems (5)", 5)
        return
    end
    local Before = Game.Stat("ArmamentColor")
    Look.NpcButton("ARandomArmamentShade", "Gem")
    task.wait(2)
    Library:Notify("Valkyrie Hub", "Armament shade: " .. tostring(Game.Stat("ArmamentColor")) .. " (was " .. tostring(Before) .. ")", 6)
end

---- Visuals (เฉพาะจอเรา) ----
local Visual = { Saved = nil }
Systems.Visual = { Stop = function() Visual.Restore() end }

function Visual.Save()
    if Visual.Saved then return end
    local L = game:GetService("Lighting")
    Visual.Saved = { Brightness = L.Brightness, ClockTime = L.ClockTime, FogEnd = L.FogEnd, FogStart = L.FogStart,
        GlobalShadows = L.GlobalShadows, Ambient = L.Ambient, OutdoorAmbient = L.OutdoorAmbient,
        Fov = workspace.CurrentCamera and workspace.CurrentCamera.FieldOfView or 70,
        Zoom = LocalPlayer.CameraMaxZoomDistance }
end

function Visual.Restore()
    local S = Visual.Saved
    if not S then return end
    local L = game:GetService("Lighting")
    pcall(function()
        L.Brightness, L.ClockTime, L.FogEnd, L.FogStart, L.GlobalShadows = S.Brightness, S.ClockTime, S.FogEnd, S.FogStart, S.GlobalShadows
        L.Ambient, L.OutdoorAmbient = S.Ambient, S.OutdoorAmbient
        if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = S.Fov end
        LocalPlayer.CameraMaxZoomDistance = S.Zoom
    end)
    for _, Effect in ipairs(Visual.Effects or { }) do pcall(Effect.Destroy, Effect) end
    Visual.Effects, Visual.Saved = nil, nil
end

function Visual.AnyOn()
    local C = Config()
    return C.FullBright or C.NoFog or C.NoShadows or C.FreezeTime or C.CustomFov or C.MaxZoom or C.RtxGraphics
end

function Visual.Rtx(On)
    if not On then
        for _, Effect in ipairs(Visual.Effects or { }) do pcall(Effect.Destroy, Effect) end
        Visual.Effects = nil
        return
    end
    if Visual.Effects then return end
    local L = game:GetService("Lighting")
    local Bloom = Instance.new("BloomEffect") Bloom.Intensity, Bloom.Size, Bloom.Threshold = 0.6, 32, 1.4
    local Color = Instance.new("ColorCorrectionEffect") Color.Saturation, Color.Contrast, Color.TintColor = 0.18, 0.12, Color3.fromRGB(255, 244, 228)
    local Sun = Instance.new("SunRaysEffect") Sun.Intensity, Sun.Spread = 0.12, 0.8
    Visual.Effects = { Bloom, Color, Sun }
    for _, Effect in ipairs(Visual.Effects) do Effect.Name = "\0" Effect.Parent = L end
end

function Visual.Step()
    local C, L = Config(), game:GetService("Lighting")
    Visual.Save()
    local S = Visual.Saved
    if C.FullBright then
        if L.Brightness ~= 2 then L.Brightness, L.Ambient, L.OutdoorAmbient = 2, Color3.fromRGB(178, 178, 178), Color3.fromRGB(178, 178, 178) end
    elseif Visual.Bright then
        L.Brightness, L.Ambient, L.OutdoorAmbient = S.Brightness, S.Ambient, S.OutdoorAmbient
    end
    Visual.Bright = C.FullBright
    if C.NoFog and L.FogEnd ~= 1e6 then L.FogEnd, L.FogStart = 1e6, 1e6 - 1 end
    if C.NoShadows and L.GlobalShadows then L.GlobalShadows = false end
    local Hour = tonumber(C.FreezeHour) or 12
    if C.FreezeTime and L.ClockTime ~= Hour then L.ClockTime = Hour end
    local Camera = workspace.CurrentCamera
    if Camera then Camera.FieldOfView = C.CustomFov and (tonumber(C.Fov) or 90) or S.Fov end
    LocalPlayer.CameraMaxZoomDistance = C.MaxZoom and 2000 or S.Zoom
    Visual.Rtx(C.RtxGraphics)
end

-- เกมตั้งเวลา / หมอกเองทุกเฟรม (วงจรกลางวันกลางคืน + หมอกตามโซน) -> ตั้งทับทันทีที่เกมเปลี่ยน
function Visual.Watch()
    if Visual.Watching then return end
    Visual.Watching = true
    local L = game:GetService("Lighting")
    -- ClockTime changes every frame (day cycle): measured 2026-12-09 the full Visual.Step ran ~90 times a second.
    -- Each signal now puts back only its own property, and only when a setting owns it
    local Fix = {
        ClockTime = function(C)
            local Hour = tonumber(C.FreezeHour) or 12
            if C.FreezeTime and L.ClockTime ~= Hour then L.ClockTime = Hour end
        end,
        FogEnd = function(C) if C.NoFog and L.FogEnd ~= 1e6 then L.FogEnd, L.FogStart = 1e6, 1e6 - 1 end end,
        Brightness = function(C) if C.FullBright and L.Brightness ~= 2 then pcall(Visual.Step) end end,
        GlobalShadows = function(C) if C.NoShadows and L.GlobalShadows then L.GlobalShadows = false end end,
    }
    Fix.FogStart = Fix.FogEnd
    for Property, Put in pairs(Fix) do
        TrackConnection(L:GetPropertyChangedSignal(Property):Connect(function()
            if Visual.Running and not Visual.Setting then
                Visual.Setting = true
                pcall(Put, Config())
                Visual.Setting = false
            end
        end))
    end
end

function Visual.Start()
    if Visual.Running then return end
    Visual.Running = true
    Visual.Watch()
    task.spawn(function()
        while Alive() and Visual.AnyOn() do
            pcall(Visual.Step)
            task.wait(0.5)
        end
        Visual.Restore()
        Visual.Running = false
    end)
end

-- ตั้งค่าในเกมเอง (Setting_Frame: Remote:InvokeServer("Setting_<ชื่อ>_On/Off"))
function Visual.GameSetting(Name, On)
    local Frame = LocalPlayer.PlayerGui:FindFirstChild("MainGui")
    local Setting = Frame and Frame:FindFirstChild("Setting_Frame", true)
    local Script = Setting and Setting:FindFirstChild("LocalScript")
    local Remote = Script and Script:FindFirstChild("Remote")
    if Remote then pcall(Remote.InvokeServer, Remote, ("Setting_%s_%s"):format(Name, On and "On" or "Off")) end
end

---- Performance ----
local Perf = { }
Systems.Perf = { Stop = function() Perf.Screen(false) Perf.Others(false) end }

function Perf.Screen(On)
    pcall(function() game:GetService("RunService"):Set3dRenderingEnabled(not On) end)
    if On then
        if Perf.Gui and Perf.Gui.Parent then return end
        local Gui = Instance.new("ScreenGui")
        Gui.Name, Gui.IgnoreGuiInset, Gui.DisplayOrder = "\0", true, -1
        local Frame = Instance.new("Frame")
        Frame.Size, Frame.BackgroundColor3, Frame.BorderSizePixel = UDim2.fromScale(1, 1), Color3.fromRGB(10, 10, 12), 0
        Frame.Parent = Gui
        local Label = Instance.new("TextLabel")
        Label.Size, Label.BackgroundTransparency = UDim2.fromScale(1, 1), 1
        Label.Font, Label.TextSize, Label.TextColor3 = Enum.Font.GothamBold, 22, Color3.fromRGB(200, 200, 210)
        Label.Text = "Valkyrie Hub - AFK"
        Label.Parent = Frame
        pcall(function() Gui.Parent = gethui and gethui() or game:GetService("CoreGui") end)
        table.insert(getgenv().ValkyrieGuis, Gui)
        Perf.Gui = Gui
    elseif Perf.Gui then
        pcall(Perf.Gui.Destroy, Perf.Gui)
        Perf.Gui = nil
    end
end

function Perf.Others(On)
    for _, Player in ipairs(Players:GetPlayers()) do
        if Player ~= LocalPlayer and Player.Character then
            for _, Part in ipairs(Player.Character:GetDescendants()) do
                if Part:IsA("BasePart") or Part:IsA("Decal") then
                    pcall(function() Part.LocalTransparencyModifier = On and 1 or 0 end)
                end
            end
        end
    end
end

function Perf.Start()
    if Perf.Running then return end
    Perf.Running = true
    local UIS = game:GetService("UserInputService")
    TrackConnection(UIS.WindowFocused:Connect(function()
        if Config().BackgroundSaver and setfpscap then pcall(setfpscap, Config().LockFPS and Config().FPSValue or 0) end
    end))
    TrackConnection(UIS.WindowFocusReleased:Connect(function()
        if Config().BackgroundSaver and setfpscap then pcall(setfpscap, tonumber(Config().BackgroundFps) or 10) end
    end))
    task.spawn(function()
        while Alive() and (Config().HideOthers or Config().BackgroundSaver) do
            if Config().HideOthers then Perf.Others(true) end
            task.wait(1)
        end
        Perf.Others(false)
        Perf.Running = false
    end)
end

---- Privacy ----
local Privacy = { }
Systems.Privacy = { Stop = function() Privacy.Restore() end }
Privacy.Changed = { }

-- แทนชื่อ / display name / user id ในข้อความ (ตัวเลขยาวต้องตรงทั้งคำ)
function Privacy.Mask(Text, Names, Id, Alias)
    if type(Text) ~= "string" or Text == "" then return Text end
    local Out = Text
    for _, Name in ipairs(Names) do
        if Name ~= "" then
            local Escaped = Name:gsub("%p", "%%%0")
            Out = Out:gsub(Escaped, Alias)
        end
    end
    if Id and Id ~= "" then Out = Out:gsub("%f[%d]" .. Id .. "%f[%D]", "0") end
    return Out
end

function Privacy.Step()
    local Alias = tostring(Config().IncognitoAlias or "Hidden")
    local Names = { LocalPlayer.Name, LocalPlayer.DisplayName }
    local Id = tostring(LocalPlayer.UserId)
    local Roots = { LocalPlayer.PlayerGui, LocalPlayer.Character }
    for _, Root in ipairs(Roots) do
        for _, Label in ipairs(Root and Root:GetDescendants() or { }) do
            if Label:IsA("TextLabel") or Label:IsA("TextButton") then
                local Masked = Privacy.Mask(Label.Text, Names, Id, Alias)
                if Masked ~= Label.Text then
                    if not Privacy.Changed[Label] then Privacy.Changed[Label] = Label.Text end
                    Label.Text = Masked
                end
            end
        end
    end
end

function Privacy.Restore()
    for Label, Text in pairs(Privacy.Changed) do
        if Label.Parent then pcall(function() Label.Text = Text end) end
    end
    table.clear(Privacy.Changed)
    local Main = LocalPlayer.PlayerGui:FindFirstChild("MainGui")
    if Main and Privacy.HidUi then Main.Enabled = true end
    Privacy.HidUi = nil
end

function Privacy.Start()
    if Privacy.Running then return end
    Privacy.Running = true
    task.spawn(function()
        while Alive() and (Config().Incognito or Config().HideGameUi) do
            if Config().Incognito then pcall(Privacy.Step) end
            local Main = LocalPlayer.PlayerGui:FindFirstChild("MainGui")
            if Main then
                if Config().HideGameUi then Main.Enabled, Privacy.HidUi = false, true
                elseif Privacy.HidUi then Main.Enabled, Privacy.HidUi = true, nil end
            end
            task.wait(1)
        end
        Privacy.Restore()
        Privacy.Running = false
    end)
end

---- Server ----
local Server = { }

function Server.Join(JobId)
    if type(JobId) ~= "string" or JobId == "" then return end
    pcall(QueueLoader)
    pcall(function() game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, JobId, LocalPlayer) end)
end

-- Mode = nil (any) / "Players" (smallest) / "Ping" / "Age" + Keep
-- Now = the Hop buttons (the player asked for it: no Hop Delay popup)
function Server.Hop(Mode, Keep, Now)
    Boss.Hop("Hopping server", { Mode = Mode, Keep = Keep, Now = Now })
end

function Server.Rejoin()
    pcall(QueueLoader)
    local TeleportService = game:GetService("TeleportService")
    if #Players:GetPlayers() <= 1 then
        pcall(function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)
    else
        pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer) end)
    end
end

function Server.Start()
    if Server.Running then return end
    Server.Running = true
    Server.Since = os.clock()
    task.spawn(function()
        while Alive() and Config().AutoHopTimer do
            if os.clock() - Server.Since >= (tonumber(Config().AutoHopMinutes) or 30) * 60 then
                Server.Since = os.clock()
                Server.Hop()
            end
            task.wait(5)
        end
        Server.Running = false
    end)
end

-- ปลดล็อกเกาะ: เข้าโซน workspace.Areas.<ชื่อ> แล้ว Events.UnlockIsland:FireServer(ชื่อ) (Services.Client ยิงตอนเข้าโซน)
function Server.LockedIslands()
    local Unlocked = { }
    for _, Name in ipairs(Look.Names(Game.Stat("IslandUnlock"))) do Unlocked[Name] = true end
    local Out = { }
    local Areas = workspace:FindFirstChild("Areas")
    for _, Area in ipairs(Areas and Areas:GetChildren() or { }) do
        if Area:IsA("BasePart") and not Unlocked[Area.Name] and not table.find(Out, Area) then table.insert(Out, Area) end
    end
    return Out
end

function Server.UnlockIslands()
    if Server.Unlocking then return end
    Server.Unlocking = true
    task.spawn(function()
        local Remote = Game.Remote("Events", "UnlockIsland")
        local Done = 0
        for _, Area in ipairs(Server.LockedIslands()) do
            local _, Root = Game.Character()
            if not (Alive() and Root and Remote) then break end
            Root.CFrame = CFrame.new(Area.Position + Vector3.new(0, 20, 0))
            Root.AssemblyLinearVelocity = Vector3.zero
            task.wait(1.5)
            pcall(Remote.FireServer, Remote, Area.Name)
            task.wait(0.5)
            Done = Done + 1
        end
        Server.Unlocking = false
        Library:Notify("Valkyrie Hub", ("Visited %d island(s)"):format(Done), 5)
    end)
end

function Server.BossFolders()
    local List = { }
    local Monster = workspace:FindFirstChild("Monster")
    if Monster and Monster:FindFirstChild("Boss") then table.insert(List, Monster.Boss) end
    for _, Name in ipairs({ "SeaMonster", "GhostMonster" }) do
        if workspace:FindFirstChild(Name) then table.insert(List, workspace[Name]) end
    end
    return List
end

function Server.BossNames()
    local Out = { }
    for _, Folder in ipairs(Server.BossFolders()) do
        for _, Model in ipairs(Folder:GetChildren()) do
            if Game.MobRoot(Model) and not table.find(Out, Model.Name) then table.insert(Out, Model.Name) end
        end
    end
    table.sort(Out)
    return Out
end

function Server.TravelBoss(Name)
    for _, Folder in ipairs(Server.BossFolders()) do
        local Model = Folder:FindFirstChild(Name)
        local Root = Model and Game.MobRoot(Model)
        if Root then Travel.To(Root.Position + Vector3.new(0, 40, 0)) return end
    end
    Library:Notify("Valkyrie Hub", "That boss is gone", 4)
end


---- ============ Player Tab ============ ----

local PlayerPage = Pages.Player
local MoveSection = PlayerPage:Section({ Name = "Movement", Icon = "person-standing", Side = 1 })

local function MoveToggle(Section, Name, Key, Description, Main)
    return Section:Toggle({ Main = Main, Name = Name, Description = Description, Flag = "KL" .. Key, Default = Config()[Key],
        Callback = function(Value)
            Config()[Key] = Value
            SaveConfiguration()
            if Value then Move.Start() end
        end })
end

MoveToggle(MoveSection, "Use Walk Speed", "WalkSpeedOn", "Keep this walk speed (the game walks 16, runs 50). Stays off while the game freezes you")
MoveToggle(MoveSection, "Use Jump Power", "JumpOn", "Jump height from the ground")
MoveToggle(MoveSection, "Infinite Geppo", "InfiniteGeppo", "Refills air jumps, pauses before the game counts it as spam")
MoveToggle(MoveSection, "No Stun", "NoStun", "Hits do not freeze you")
MoveToggle(MoveSection, "Knockback Limit", "KnockbackLimit", "Cancel knockback stronger than the limit below")
MoveSection:Slider({ Name = "Walk Speed", Flag = "KLWalkSpeed", Min = 16, Max = 300, Default = Config().WalkSpeed, Callback = Setting("WalkSpeed") })
MoveSection:Slider({ Name = "Jump Power", Flag = "KLJumpPower", Min = 50, Max = 400, Default = Config().JumpPower, Callback = Setting("JumpPower") })
MoveSection:Slider({ Name = "Air Jump Power", Description = "Upward push of each air jump (Geppo). 0 = game value", Flag = "KLAirJumpPower",
    Min = 0, Max = 250, Default = Config().AirJumpPower, Callback = function(Value)
        Config().AirJumpPower = Value
        SaveConfiguration()
        if Value > 0 then Move.Start() end
    end })
MoveSection:Slider({ Name = "Knockback Cap", Description = "Studs per second", Flag = "KLKnockbackCap", Min = 20, Max = 300,
    Default = Config().KnockbackCap, Callback = Setting("KnockbackCap") })
local DashSection = PlayerPage:Section({ Name = "Dash", Icon = "fast-forward", Side = 1 })
MoveToggle(DashSection, "Dash During Skills", "DashAnySkill", "Dash even while a skill is still playing")
DashSection:Dropdown({ Name = "Dash Style", Description = "Every dash uses this weapon's dash animation (None = your own)", Flag = "KLDashStyle",
    Items = Move.DashStyles(), KeepOrder = true, Default = Config().DashStyle, Callback = function(Value)
        if type(Value) ~= "string" or Value == "" then return end
        Config().DashStyle = Value
        SaveConfiguration()
        if Value ~= "None" then Move.Start() end
    end })

local LookSection = PlayerPage:Section({ Name = "Look", Icon = "palette", Side = 2 })
LookSection:Toggle({ Name = "Allow Paying Gems For Shade", Flag = "KLShadePayGems", Default = Config().ShadePayGems, Callback = Setting("ShadePayGems") })
local TitleDropdown = LookSection:Dropdown({ Name = "Title", Description = "Titles you unlocked", Flag = "KLLookTitle",
    Items = Look.Titles(), Default = Game.Stat("Title"), Callback = function() end })
local TitleColorDropdown = LookSection:Dropdown({ Name = "Title Color", Flag = "KLLookTitleColor", Items = { }, Callback = function() end })
local ArmamentDropdown = LookSection:Dropdown({ Name = "Armament Color", Description = "Armament colors you own", Flag = "KLLookArmament",
    Items = Look.Armaments(), Default = Game.Stat("ArmamentColor"), Callback = function() end })
LookSection:Button({ Name = "Equip Title", Callback = function()
    local Name = Library.Flags["KLLookTitle"]
    local Remote = Game.Remote("Functions", "EquipTitle")
    if type(Name) == "string" and Remote then
        local Ok = Reward.Call(8, Remote.InvokeServer, Remote, Name)
        Library:Notify("Valkyrie Hub", Ok and ("Title: " .. Name) or "Title not equipped", 4)
    end
end })
LookSection:Button({ Name = "Equip Title Color", Callback = function()
    local Name = Library.Flags["KLLookTitleColor"]
    local Remote = Game.Remote("Functions", "EtcFunction")
    if type(Name) == "string" and Name ~= "" and Remote then
        local Ok = Reward.Call(8, Remote.InvokeServer, Remote, "EquipTitleColor", { ColorName = Name })
        Library:Notify("Valkyrie Hub", Ok and ("Title color: " .. Name) or "Color not equipped", 4)
    end
end })
LookSection:Button({ Name = "Equip Armament Color", Callback = function()
    local Name = Library.Flags["KLLookArmament"]
    local Remote = Game.Remote("Functions", "ArmamentColorEquip")
    if type(Name) == "string" and Remote then
        local Ok = Reward.Call(8, Remote.InvokeServer, Remote, Name)
        Library:Notify("Valkyrie Hub", Ok and ("Armament color: " .. Name) or "Color not equipped", 4)
    end
end })
LookSection:Button({ Name = "Roll Armament Shade", Callback = function() task.spawn(Look.RollShade) end })
LookSection:Button({ Name = "Refresh Lists", Callback = function()
    TitleDropdown:Refresh(Look.Titles(), Game.Stat("Title"))
    ArmamentDropdown:Refresh(Look.Armaments(), Game.Stat("ArmamentColor"))
    task.spawn(function() TitleColorDropdown:Refresh(Look.TitleColors(), Game.Stat("TitleColor")) end)
end })
task.spawn(function() pcall(function() TitleColorDropdown:Refresh(Look.TitleColors(), Game.Stat("TitleColor")) end) end)

local ResetSection = Pages.Upgrade:Section({ Name = "Reset Stats", Icon = "refresh-cw", Side = 2 })
ResetSection:Toggle({ Name = "Allow Paying Gems", Description = "Reset with 25 gems when no free reset is left", Flag = "KLResetPayGems",
    Default = Config().ResetPayGems, Callback = Setting("ResetPayGems") })
ResetSection:Button({ Name = "Reset Stats", Callback = function() task.spawn(Look.ResetStats) end })

---- ============ Rewards Tab ============ ----

local RewardPage = Pages.Rewards
local RewardSection = RewardPage:Section({ Name = "Rewards", Icon = "gift", Side = 1 })
local function RewardToggle(Section, Name, Key, Description)
    return Section:Toggle({ Name = Name, Description = Description, Flag = "KL" .. Key, Default = Config()[Key],
        Callback = function(Value)
            Config()[Key] = Value
            SaveConfiguration()
            if Value then Reward.Start() end
        end })
end
RewardToggle(RewardSection, "Auto Claim Gifts", "AutoGifts", "Claim gifts other players sent you as soon as they arrive")
RewardToggle(RewardSection, "Auto Daily Reward", "AutoDaily", "Claim the daily login reward when it is ready")
RewardToggle(RewardSection, "Auto Claim Battle Pass", "AutoBattlePass", "Claim every Battle Pass tier you reached")
RewardToggle(RewardSection, "Auto Accept Ally", "AutoAlly", "Accept every ally invite sent to you")
RewardSection:Button({ Name = "Claim Gifts", Callback = function()
    task.spawn(function()
        if Reward.ClaimGifts() == 0 then Library:Notify("Valkyrie Hub", "No gift waiting", 4) end
    end)
end })
RewardSection:Button({ Name = "Unlock Gold Pass With Gems", Callback = function() task.spawn(Reward.BuyGold) end })

local CollectSection = RewardPage:Section({ Name = "Items", Icon = "package", Side = 2 })
RewardToggle(CollectSection, "Auto x2 EXP", "AutoX2Exp", "Use the shortest x2 EXP item whenever x2 EXP runs out")
RewardToggle(CollectSection, "Auto Open Reward Items", "AutoPacks", "Opens money / gem packs and bundles. Never fruits, Refund Stats or rerolls")

---- ============ Visuals Tab ============ ----

local VisualPage = Pages.Visuals
local VisualSection = VisualPage:Section({ Name = "Visuals", Icon = "eye", Side = 1 })
local function VisualToggle(Section, Name, Key, Description)
    return Section:Toggle({ Name = Name, Description = Description, Flag = "KL" .. Key, Default = Config()[Key],
        Callback = function(Value)
            Config()[Key] = Value
            SaveConfiguration()
            if Value then Visual.Start() end
        end })
end
VisualToggle(VisualSection, "Full Bright", "FullBright")
VisualToggle(VisualSection, "No Fog", "NoFog", "Remove fog from the horizon")
VisualToggle(VisualSection, "No Shadows", "NoShadows")
VisualToggle(VisualSection, "Freeze Time", "FreezeTime")
VisualToggle(VisualSection, "Field Of View", "CustomFov")
VisualToggle(VisualSection, "Max Zoom", "MaxZoom")
VisualToggle(VisualSection, "RTX Graphics", "RtxGraphics", "Warm sky, bloom and sharper colors (your screen only)")
VisualSection:Toggle({ Name = "Hide Combat Effects", Description = "Uses the game's Hide All Effects setting", Flag = "KLHideEffects",
    Default = Config().HideEffects, Callback = function(Value)
        Config().HideEffects = Value
        SaveConfiguration()
        task.spawn(Visual.GameSetting, "HideAllEffects", Value)
    end })
VisualSection:Slider({ Name = "Hour", Flag = "KLFreezeHour", Min = 0, Max = 23, Default = Config().FreezeHour, Callback = Setting("FreezeHour") })
VisualSection:Slider({ Name = "Field Of View", Flag = "KLFov", Min = 40, Max = 120, Default = Config().Fov, Callback = Setting("Fov") })

local PerfSection = VisualPage:Section({ Name = "Performance", Icon = "gauge", Side = 2 })
PerfSection:Toggle({ Name = "AFK Screen", Description = "Stops 3D rendering and shows a dark screen (huge FPS / heat saving)", Flag = "KLAfkScreen",
    Default = Config().AfkScreen, Callback = function(Value)
        Config().AfkScreen = Value
        SaveConfiguration()
        Perf.Screen(Value)
    end })
PerfSection:Toggle({ Name = "Background Saver", Description = "Lowers FPS while the Roblox window is not focused", Flag = "KLBackgroundSaver",
    Default = Config().BackgroundSaver, Callback = function(Value)
        Config().BackgroundSaver = Value
        SaveConfiguration()
        if Value then Perf.Start() end
    end })
PerfSection:Toggle({ Name = "Hide Other Players", Description = "Other characters become invisible on your screen", Flag = "KLHideOthers",
    Default = Config().HideOthers, Callback = function(Value)
        Config().HideOthers = Value
        SaveConfiguration()
        if Value then Perf.Start() else Perf.Others(false) end
    end })
PerfSection:Slider({ Name = "Background FPS", Flag = "KLBackgroundFps", Min = 1, Max = 60, Default = Config().BackgroundFps, Callback = Setting("BackgroundFps") })

local PrivacySection = VisualPage:Section({ Name = "Privacy", Icon = "eye-off", Side = 2 })
PrivacySection:Toggle({ Name = "Incognito", Description = "Replace your name and user ID on your screen", Flag = "KLIncognito",
    Default = Config().Incognito, Callback = function(Value)
        Config().Incognito = Value
        SaveConfiguration()
        if Value then Privacy.Start() else Privacy.Restore() end
    end })
PrivacySection:Toggle({ Name = "Hide Game UI", Flag = "KLHideGameUi", Default = Config().HideGameUi, Callback = function(Value)
    Config().HideGameUi = Value
    SaveConfiguration()
    if Value then Privacy.Start() else Privacy.Restore() end
end })
PrivacySection:Textbox({ Name = "Alias", Default = Config().IncognitoAlias, Placeholder = "Hidden", Flag = "KLIncognitoAlias",
    Callback = function(Text)
        Config().IncognitoAlias = (Text ~= "" and Text) or "Hidden"
        SaveConfiguration()
        Privacy.Restore()
    end })

---- ============ Server Tab ============ ----

Library:AddLanguage("th", {
    ["Joining"] = "กำลังเข้าเซิร์ฟ",
    ["Server full - trying another"] = "เซิร์ฟเต็ม - ลองอันอื่น",
    ["Join failed - trying another"] = "เข้าไม่ได้ - ลองอันอื่น",
    ["Waiting for a server you haven't been to"] = "รอเซิร์ฟที่ยังไม่เคยไป",
    ["Goes straight to a server of that age"] = "ย้ายตรงไปเซิร์ฟที่อายุตรง",
    ["Turn Off Hop"] = "ปิดย้ายเซิร์ฟ",
    ["Hop Now"] = "ย้ายเลย",
    ["Hopping server in %ds"] = "จะย้ายเซิร์ฟใน %d วิ",
    ["Server hop turned off"] = "ปิดย้ายเซิร์ฟแล้ว",
    ["Hop Delay"] = "เวลารอก่อนย้ายเซิร์ฟ",
    ["Seconds the hop popup waits before changing server. 0 = hop at once"] = "จำนวนวินาทีที่ป็อปอัพรอก่อนย้ายเซิร์ฟ / 0 = ย้ายทันที",
    ["Every automatic hop waits Hop Delay with a popup on the right edge: Turn Off Hop stops it, Hop Now skips the wait. 0 = hop at once"] = "ย้ายเซิร์ฟอัตโนมัติทุกครั้งจะรอตามเวลารอก่อนย้าย พร้อมป็อปอัพที่ขอบขวา: ปิดย้ายเซิร์ฟ = หยุดย้าย, ย้ายเลย = ไม่ต้องรอ / 0 = ย้ายทันที",
    ["Join Retry Delay"] = "เวลารอก่อนลองเข้าเซิร์ฟใหม่",
    ["Join Retry Delay: wait between join tries when a server is full or the join fails (joining full servers back to back jams Roblox's error screen)"] = "เวลารอก่อนลองเข้าเซิร์ฟใหม่: เว้นระยะเมื่อเซิร์ฟเต็มหรือเข้าไม่ได้ (เข้าเซิร์ฟเต็มรัวๆ ทำให้หน้าจอ error ของ Roblox ค้าง)",
})

local ServerPage = Pages.Server
local ServerSection = ServerPage:Section({ Name = "Server", Icon = "server", Side = 1 })
ServerSection:Toggle({ Name = "Auto Hop", Description = "Hop to another server on a timer", Flag = "KLAutoHopTimer", Default = Config().AutoHopTimer,
    Callback = function(Value)
        Config().AutoHopTimer = Value
        SaveConfiguration()
        if Value then Server.Start() end
    end })
ServerSection:Slider({ Name = "Auto Hop Every", Flag = "KLAutoHopMinutes", Min = 5, Max = 180, Default = Config().AutoHopMinutes, Suffix = "m",
    Callback = Setting("AutoHopMinutes") })
ServerSection:Slider({ Name = "Hop Delay", Flag = "KLHopDelay", Min = 0, Max = 60, Default = Config().HopDelay, Suffix = "s",
    Callback = function(Value) Boss.SetHopDelay(Value, "KLItemHopDelay") end })
ServerSection:Slider({ Name = "Join Retry Delay", Flag = "KLHopRetryDelay", Min = 1, Max = 15, Default = Config().HopRetryDelay, Suffix = "s",
    Callback = Setting("HopRetryDelay") })
ServerSection:Button({ Name = "Rejoin", Callback = Server.Rejoin })
ServerSection:Button({ Name = "Hop Server", Callback = function() task.spawn(Server.Hop, nil, nil, true) end })
ServerSection:Button({ Name = "Hop To Smallest Server", Callback = function() task.spawn(Server.Hop, "Players", nil, true) end })
ServerSection:Button({ Name = "Hop To Lowest Ping", Callback = function() task.spawn(Server.Hop, "Ping", nil, true) end })
ServerSection:Label("Every automatic hop waits Hop Delay with a popup on the right edge: Turn Off Hop stops it, Hop Now skips the wait. 0 = hop at once", true)
ServerSection:Label("Join Retry Delay: wait between join tries when a server is full or the join fails (joining full servers back to back jams Roblox's error screen)", true)

local JobSection = ServerPage:Section({ Name = "Job ID", Icon = "server", Side = 2 })
JobSection:Textbox({ Name = "Job ID", Placeholder = "Paste a Job ID from Copy Job ID", Flag = "KLJoinJobId", Callback = function() end })
JobSection:Button({ Name = "Copy Job ID", Callback = function()
    if setclipboard then pcall(setclipboard, game.JobId) end
    Library:Notify("Valkyrie Hub", game.JobId, 5)
end })
JobSection:Button({ Name = "Join Job ID", Callback = function()
    local Id = Library.Flags["KLJoinJobId"]
    Server.Join(type(Id) == "string" and Id:gsub("%s", "") or "")
end })

-- Sea Event tab: ผลเปิดหีบล่าสุด (เปิดแล้ว / ยังไม่เปิด + เหตุผล) - บันทึกลงไฟล์ Valkyrie Hub/KingLegacy/KL_Chests.txt ด้วย
Library:AddLanguage("th", { ["Chests: none yet"] = "หีบ: ยังไม่มี" })
Library:AddLanguage("th", {
    ["Fighting %s"] = "กำลังตี %s",
    ["Waiting for %s"] = "รอ %s",
    ["Changing server"] = "กำลังย้ายเซิร์ฟ",
    ["No picked boss here"] = "ไม่มีตัวที่เลือก",
    ["No boss right now"] = "ตอนนี้ไม่มีบอส",
    ["Out now"] = "เกิดแล้ว",
    ["%d sec"] = "%d วิ",
    ["%d min"] = "%d นาที",
    ["%d h %d min"] = "%d ชม. %d นาที",
    ["Change server until a picked boss is up or due soon (Third Sea: each boss has its own timer)"] = "ย้ายจนเจอบอสที่เลือกเกิดอยู่ / ใกล้เกิด (ทะเล 3 ดูเวลาแยกทีละตัว)",
    ["Serpent and Depth King have their own timers in the Third Sea / Kraken Tentacle is summoned at the altar"] = "Serpent / Depth King มีเวลาของตัวเองในทะเล 3 · Kraken Tentacle เรียกที่แท่น",
    ["Stay when a picked boss spawns within this many minutes"] = "อยู่รอเมื่อบอสที่เลือกจะเกิดภายในกี่นาที",
})
local ChestLogLabel = SeaSettingSection:Label("Chests: none yet")
task.spawn(function()
    local Shown = 0
    while Alive() do
        local Log = Boss.ChestLog
        if #Log ~= Shown then
            Shown = #Log
            ChestLogLabel:SetText(table.concat(Log, "\n", math.max(1, #Log - 4), #Log))
        end
        task.wait(2)
    end
end)

-- Travel tab: เกาะ + บอส
local TravelSection = TravelPage:Section({ Name = "Travel", Icon = "map", Side = 1 })
local IslandDropdown = TravelSection:Dropdown({
    Name = "Island",
    Description = "Islands of this sea",
    Flag = "KLTravelIsland",
    Items = Travel.Islands(),
    KeepOrder = true,
    Callback = function() end
})
local NpcDropdown = TravelSection:Dropdown({
    Name = "NPC",
    Description = "Quest givers, shops and trainers of this sea",
    Flag = "KLTravelNpc",
    Items = Travel.Npcs(),
    KeepOrder = true,
    Callback = function() end
})
local TravelBossDropdown = TravelSection:Dropdown({ Name = "Boss", Description = "Bosses alive in this server", Flag = "KLTravelBoss",
    Items = Server.BossNames(), Callback = function() end })
TravelSection:Button({
    Name = "Travel To Island",
    Callback = function()
        local Name = Library.Flags["KLTravelIsland"]
        local Model = type(Name) == "string" and workspace:FindFirstChild("Island") and workspace.Island:FindFirstChild(Name)
        if Model then Travel.To(Travel.IslandPoint(Model)) end
    end
})
TravelSection:Button({
    Name = "Travel To NPC",
    Callback = function()
        local Name = Library.Flags["KLTravelNpc"]
        local Part = type(Name) == "string" and workspace:FindFirstChild("AllNPC") and workspace.AllNPC:FindFirstChild(Name)
        if Part then Travel.To(Part.Position + Vector3.new(0, 4, 6)) end
    end
})
TravelSection:Button({ Name = "Travel To Boss", Callback = function()
    local Name = Library.Flags["KLTravelBoss"]
    if type(Name) == "string" and Name ~= "" then Server.TravelBoss(Name) end
    TravelBossDropdown:Refresh(Server.BossNames(), Library.Flags["KLTravelBoss"])
end })
TravelSection:Button({
    Name = "Refresh Lists",
    Callback = function()
        IslandDropdown:Refresh(Travel.Islands(), Library.Flags["KLTravelIsland"])
        NpcDropdown:Refresh(Travel.Npcs(), Library.Flags["KLTravelNpc"])
    end
})
TravelSection:Button({ Name = "Unlock All Islands", Callback = Server.UnlockIslands })


---- ============ Fishing / Shop / Upgrade (วัดสด Third Sea 2026-11-20) ============ ----
--
-- ตกปลา: เบ็ด = ดาบ (SwordList["Basic Rod"], คราฟที่ Mystic Bookkeeper Log 30 + Rusted Scrap 10)
--   เหวี่ยง = SkillAction("SW_<เบ็ด>_M1", { Charge = 0-100, MouseHit = CFrame จุดน้ำ }) -> Character attr BeginFishing / Fishing
--   server เรียก Functions.Response.OnClientInvoke("ThrowHook", ...) แล้ว ("Fishing", { Fish, BarSize, RodPower })
--   -> client คืน true = ได้ปลา (มินิเกมของเกมคืน true เมื่อแถบเต็ม 100) / ปลา = วัตถุดิบ (MaterialList[ชื่อ].Fish)
--   ขาย = EtcFunction("Fisher Frank", { SellType = "Sell Inventory Fish", Tier = ระดับ }) (ปุ่ม Confirm ในบทสนทนา)
--   น้ำวน = workspace.Effects.SerpentWhirlpool (ตกตรงนั้นได้ WhirlpoolBeast = เรียก Serpent) / ติดตามน้ำวน = EtcFunction("Whirlseer")
--   อัปเกรดเบ็ด = Functions.Upgrade() กับดาบหลักที่ถืออยู่ (SwordList[เบ็ด].Upgrade[แรงก์].MaterialNeed = ปลา)

Library:AddLanguage("th", {
    ["Fishing"] = "ตกปลา",
    ["Auto Fishing"] = "ตกปลาอัตโนมัติ",
    ["Holds your best rod, casts into the water and wins the catch every time"] = "ถือเบ็ดที่ดีที่สุด เหวี่ยงลงน้ำ แล้วชนะมินิเกมทุกครั้ง",
    ["Crafts a Basic Rod at Mystic Bookkeeper first when you have none"] = "ไม่มีเบ็ด = คราฟ Basic Rod ที่ Mystic Bookkeeper ก่อน",
    ["Use Saved Spot"] = "ใช้จุดที่บันทึกไว้",
    ["Go to the saved spot before casting"] = "ไปจุดที่บันทึกไว้ก่อนเหวี่ยงเบ็ด",
    ["Save This Spot"] = "บันทึกจุดนี้",
    ["Fish At Whirlpool"] = "ตกที่น้ำวน",
    ["Hover over the Serpent Whirlpool and fish there to call the Serpent"] = "ลอยเหนือ Serpent Whirlpool แล้วตกปลา เพื่อเรียก Serpent",
    ["Hover Height"] = "ความสูงที่ลอย",
    ["Buy Whirlpool Tracking"] = "รับการติดตามน้ำวน",
    ["Trade Serpent Fin x7 + Serpent Heart x1 at Whirlseer for whirlpool marks on the map"] = "แลก Serpent Fin 7 + Serpent Heart 1 กับ Whirlseer รับมาร์กน้ำวนบนแมพ",
    ["Auto Sell Fish"] = "ขายปลาอัตโนมัติ",
    ["Sell the picked tiers to Fisher Frank on a timer"] = "ขายปลาระดับที่เลือกให้ Fisher Frank ตามรอบเวลา",
    ["Tiers To Sell"] = "ระดับที่จะขาย",
    ["Sell Every"] = "ขายทุก",
    ["Sell Fish Now"] = "ขายปลาตอนนี้",
    ["Auto Upgrade Rod"] = "อัปเกรดเบ็ดอัตโนมัติ",
    ["Upgrade your rod at the Blacksmith when you have the fish"] = "อัปเกรดเบ็ดที่ Blacksmith เมื่อปลาครบ",
    ["Shop"] = "ร้านค้า",
    ["Material Dealer"] = "พ่อค้าวัตถุดิบ",
    ["Materials To Buy"] = "วัตถุดิบที่จะซื้อ",
    ["The dealer changes stock every few hours"] = "ร้านเปลี่ยนของทุกไม่กี่ชั่วโมง",
    ["Pay Beli (Common / Uncommon)"] = "จ่ายเบลี (Common / Uncommon)",
    ["Pay Gems (Rare / Epic / Legendary)"] = "จ่ายเพชร (Rare / Epic / Legendary)",
    ["Auto Buy Materials"] = "ซื้อวัตถุดิบอัตโนมัติ",
    ["Buys the picked materials while the dealer has them, from anywhere"] = "ซื้อวัตถุดิบที่เลือกตอนร้านมี จากทุกที่ในแมพ",
    ["Keys"] = "กุญแจ",
    ["Keys To Buy"] = "กุญแจที่จะซื้อ",
    ["Copper 25,000 Beli, Iron 3 gems, Gold 15 gems"] = "Copper 25,000 เบลี, Iron 3 เพชร, Gold 15 เพชร",
    ["Auto Buy Keys"] = "ซื้อกุญแจอัตโนมัติ",
    ["Keys To Open"] = "กุญแจที่จะเปิด",
    ["Auto Open Keys"] = "เปิดกุญแจอัตโนมัติ",
    ["Opens ten at a time when there is room, otherwise one"] = "เปิดทีละสิบถ้ามีที่ ไม่งั้นทีละดอก",
    ["Fruit Shop"] = "ร้านผลไม้",
    ["Fruits To Buy"] = "ผลที่จะซื้อ",
    ["Auto Buy Fruit"] = "ซื้อผลอัตโนมัติ",
    ["Buys a picked fruit as soon as the shop stocks it"] = "ซื้อผลที่เลือกทันทีที่ร้านมีของ",
    ["Show Stock"] = "แสดงของในร้าน",
    ["Trainers"] = "ครูฝึก",
    ["Abilities To Buy"] = "ความสามารถที่จะซื้อ",
    ["Auto Buy Abilities"] = "ซื้อความสามารถอัตโนมัติ",
    ["Goes to the trainer and buys the missing ones when you have the Beli"] = "ไปซื้อที่ครูฝึกเมื่อเบลีพอ",
    ["Swords To Buy"] = "ดาบที่จะซื้อ",
    ["Auto Buy Swords"] = "ซื้อดาบอัตโนมัติ",
    ["Fighting Styles To Buy"] = "สไตล์ที่จะซื้อ",
    ["Auto Buy Fighting Styles"] = "ซื้อสไตล์การต่อสู้อัตโนมัติ",
    ["Upgrade"] = "อัปเกรด",
    ["Auto Upgrade Sword"] = "อัปเกรดดาบอัตโนมัติ",
    ["Ranks up the sword you hold at the Blacksmith when the materials are there"] = "อัปแรงก์ดาบที่ถืออยู่ที่ Blacksmith เมื่อวัตถุดิบครบ",
    ["Auto Upgrade Accessory"] = "อัปเกรดเครื่องประดับอัตโนมัติ",
    ["Ranks up the accessory you wear when the materials are there"] = "อัปแรงก์เครื่องประดับที่ใส่อยู่เมื่อวัตถุดิบครบ",
    ["Stop At Rank"] = "หยุดที่แรงก์",
})

local Upgrade, Shop
local Fish = { Item = { Key = "Fishing", Name = "Fishing" } }
function Items.FishStep(Item)
    local Plan = Fish.Step(true)
    if Item then Items.Said[Item.Key] = Items.Said[Fish.Item.Key] end
    return Plan
end
-- island ground near a point (ring search like WaterPoint): where to put the body before it is let go over the sea
function Fish.LandPoint(From)
    local Island = workspace:FindFirstChild("Island")
    if not Island then return nil end
    local Params = RaycastParams.new()
    Params.FilterType = Enum.RaycastFilterType.Include
    Params.FilterDescendantsInstances = { Island }
    for _, Radius in ipairs({ 0, 25, 50, 90, 150, 250, 400, 600, 900, 1300 }) do
        for Step = 0, Radius == 0 and 0 or 15 do
            local Angle = Step / 16 * math.pi * 2
            local Point = Vector3.new(From.X + math.cos(Angle) * Radius, 0, From.Z + math.sin(Angle) * Radius)
            local Hit = workspace:Raycast(Point + Vector3.new(0, 400, 0), Vector3.new(0, -400, 0), Params)
            if Hit and Hit.Position.Y > 0 then return Hit.Position end
        end
    end
    return nil
end
-- let go of a body hanging over the sea = it drops in and a fruit user drowns: put it on land first
function Fish.Land()
    local _, Root = Game.Character()
    if not (Root and Root.Anchored) then return end
    local Land = Fish.LandPoint(Root.Position)
    if Land then Root.CFrame = CFrame.new(Land + Vector3.new(0, 4, 0)) end
    Root.Anchored = false
    Root.AssemblyLinearVelocity = Vector3.zero
end
Systems.Fish = { Stop = function() Fish.Land() Fish.Unhook() Fish.RestoreSecondary() end }
Farm.LandHook = Fish.Land
function Items.FishDone()
    if Fish.Forced and not Config().AutoFish then Fish.Active, Fish.Anchor, Fish.Water = false, nil, nil Systems.Fish.Stop() end
end

function Fish.Rods()
    local Out = { }
    local Inventory = LocalPlayer:FindFirstChild("Inventory")
    for _, Item in ipairs(Inventory and Inventory:GetChildren() or { }) do
        if Item.Name:match("Rod$") then table.insert(Out, Item.Name) end
    end
    return Out
end

-- เบ็ดที่ดีที่สุด = แรงก์ความหายากสูงสุด (SwordList[ชื่อ].Tier)
function Fish.BestRod(Names, List)
    local Best, Rank = nil, -1
    for _, Name in ipairs(Names) do
        local Data = List and List[Name]
        local Value = Items.Ranks[Data and Data.Tier or ""] or 0
        if Value > Rank then Best, Rank = Name, Value end
    end
    return Best
end

-- ปลาที่จะขายตามระดับที่เลือก { ชื่อ = จำนวน } -> { ระดับ = จำนวนรวม }
function Fish.SellTiers(Material, List, Tiers)
    local Out = { }
    for Name, Count in pairs(Material or { }) do
        local Data = List and List[Name]
        if type(Data) == "table" and Data.Fish and table.find(Tiers, Data.Tier) and (tonumber(Count) or 0) > 0 then
            Out[Data.Tier] = (Out[Data.Tier] or 0) + Count
        end
    end
    return Out
end

-- จุดน้ำใกล้ ๆ: ยิง ray ลงจากเหนือจุดรอบตัว ไม่โดนเกาะ (workspace.Island) = น้ำ (ThrowHook นับว่าลงน้ำเมื่อ Y < -3.35 และไม่มีเกาะใต้)
function Fish.WaterPoint(From)
    local Island = workspace:FindFirstChild("Island")
    local Params = RaycastParams.new()
    Params.FilterType = Enum.RaycastFilterType.Include
    Params.FilterDescendantsInstances = { Island }
    for _, Radius in ipairs({ 25, 40, 60, 90, 150, 250, 400, 600, 900, 1300, 1800, 2400, 3000 }) do
        for Step = 0, 15 do
            local Angle = Step / 16 * math.pi * 2
            local Point = Vector3.new(From.X + math.cos(Angle) * Radius, 0, From.Z + math.sin(Angle) * Radius)
            -- เกมเช็คแค่ 5 studs ใต้เบ็ดที่ Y < -3.35 (ก้นทะเลลึกกว่านั้นไม่นับ) -> ยิงจาก Y 300 ลงถึง -8.5 เท่านั้น
            if not (Island and workspace:Raycast(Point + Vector3.new(0, 300, 0), Vector3.new(0, -308.5, 0), Params)) then
                return Point
            end
        end
    end
    return nil
end

function Fish.Hook()
    if Fish.Hooked then return end
    local Remote = Game.Remote("Functions", "Response")
    if not (Remote and getcallbackvalue) then return end
    local Ok, Original = pcall(getcallbackvalue, Remote, "OnClientInvoke")
    if not (Ok and type(Original) == "function") then return end
    Fish.Original, Fish.Hooked = Original, true
    Remote.OnClientInvoke = function(Kind, Data)
        if Kind == "Fishing" and Fish.Active and Alive() then
            -- รอเหมือนคนดึงจริง (มินิเกมของเกมเร็วสุด ~2 วิ) แล้วคืน true = ได้ปลา
            task.wait(2.2 + math.random() * 1.5)
            Fish.Caught = (Fish.Caught or 0) + 1
            Fish.LastFish = type(Data) == "table" and tostring(Data.Fish) or "?"
            return true
        end
        return Original(Kind, Data)
    end
end

function Fish.Unhook()
    local Remote = Game.Remote("Functions", "Response")
    if Fish.Hooked and Remote and Fish.Original then Remote.OnClientInvoke = Fish.Original end
    Fish.Hooked, Fish.Active = false, false
end

function Fish.Secondary()
    local Ok, Data = pcall(function() return HttpService:JSONDecode(Game.Stat("EtcData")) end)
    return Ok and type(Data) == "table" and Data.SecondaryWeapon or nil
end

function Fish.EquipSecondary(Name)
    local Remote = Game.Remote("Functions", "EtcFunction")
    if Remote then return Reward.Call(8, Remote.InvokeServer, Remote, "EquipWeapon", { Type = "Secondary", WeaponName = Name }) end
end

-- อาวุธรองเดิมจำไว้ใน config (inject ใหม่ / รีจอยกลางทางก็คืนได้)
function Fish.RestoreSecondary()
    local Stats = LocalPlayer:FindFirstChild("PlayerStats")
    local Held = Stats and Stats:FindFirstChild("SwordName")
    if Held and tostring(Held.Value):match("Rod$") then
        local Remote = Game.Remote("Functions", "EtcFunction")
        if Remote then task.spawn(pcall, Remote.InvokeServer, Remote, "SwapWeapon") end
    end
    Fish.Forced = nil
    local Old = Config().FishOldSecondary
    if type(Old) == "string" and Old ~= "" and Fish.Secondary() ~= Old then task.spawn(Fish.EquipSecondary, Old) end
    Config().FishOldSecondary = ""
    SaveConfiguration()
end

-- ขายตามรอบ: ไปยืนที่ Fisher Frank แล้วยิงขายทีละระดับ
function Fish.SellStep(Now)
    local C = Config()
    local Due = Now or (os.clock() - (Fish.SoldAt or -1e9) >= (tonumber(C.FishSellMinutes) or 5) * 60)
    if not Due then return nil end
    local Ok, Material = pcall(function() return HttpService:JSONDecode(Game.Stat("Material")) end)
    local Tiers = Fish.SellTiers(Ok and Material or { }, Game.Module("MaterialList"), C.FishSellTiers or { })
    if next(Tiers) == nil then Fish.SoldAt = os.clock() return nil end
    local Part = workspace:FindFirstChild("AllNPC") and workspace.AllNPC:FindFirstChild("Fisher Frank")
    if not Part then Fish.SoldAt = os.clock() return nil end
    local _, Root = Game.Character()
    if Root and (Root.Position - Part.Position).Magnitude < 15 then
        Fish.SoldAt = os.clock()
        local Remote = Game.Remote("Functions", "EtcFunction")
        task.spawn(function()
            for Tier, Count in pairs(Tiers) do
                Reward.Call(8, Remote.InvokeServer, Remote, "Fisher Frank", { SellType = "Sell Inventory Fish", Tier = Tier })
                Library:Notify("Fishing", ("Sold %d %s fish"):format(Count, Tier), 4)
                task.wait(0.6)
            end
        end)
        return nil
    end
    Items.Say(Fish.Item, "Going to Fisher Frank to sell")
    return { Stand = Part.Position + Vector3.new(0, 0, 4) }
end

-- อัปเกรดเบ็ด / ดาบ: Functions.Upgrade() อัปดาบหลักที่ถือ (UpgradeData { ชื่อ = แรงก์ })
function Fish.Rank(Name)
    local Ok, Data = pcall(function() return HttpService:JSONDecode(Game.Stat("UpgradeData")) end)
    return Ok and type(Data) == "table" and tonumber(Data[Name]) or 0
end

function Fish.MissingFor(Need, Material)
    for Name, Count in pairs(Need or { }) do
        if (tonumber((Material or { })[Name]) or 0) < Count then return Name end
    end
    return nil
end

-- Force = an item needs fish (Striker's list): fish without Auto Fishing on and never sell what we catch
function Fish.Step(Force)
    local C = Config()
    if not (C.AutoFish or Force) then Fish.Active = false return nil end
    local Character, Root = Game.Character()
    if not Character then return nil end
    local Swords = Game.Module("SwordList") or { }
    local Rod = Fish.BestRod(Fish.Rods(), Swords)
    if not Rod then
        local Recipe = Swords["Basic Rod"] and Swords["Basic Rod"].CraftList
        if not Recipe then Items.Say(Fish.Item, "No rod and no recipe") return nil end
        return Items.Craft(Fish.Item, "Basic Rod", Recipe, "Sword", true)
    end
    local Sell = C.AutoSellFish and not Force and Fish.SellStep(false)
    if Sell then Fish.Active = false return Sell end

    -- เบ็ดไว้ช่องอาวุธรอง (ไม่แตะดาบหลักที่ใช้ฟาร์ม) แล้วถือไว้
    local Tool = Character:FindFirstChild(Rod)
    if not Tool then
        if Fish.Secondary() ~= Rod and os.clock() - (Fish.EquipAt or -1e9) > 5 then
            Fish.EquipAt = os.clock()
            local Old = Fish.Secondary()
            if (Config().FishOldSecondary or "") == "" and Old and not tostring(Old):match("Rod$") then
                Config().FishOldSecondary = Old
                SaveConfiguration()
            end
            task.spawn(Fish.EquipSecondary, Rod)
        end
        -- only one sword slot is a Tool at a time: SwapWeapon brings the secondary (rod) out
        local Bag = LocalPlayer:FindFirstChild("Backpack")
        if Fish.Secondary() == Rod and not (Bag and Bag:FindFirstChild(Rod)) and os.clock() - (Fish.SwapAt or -1e9) > 4 then
            Fish.SwapAt = os.clock()
            local Remote = Game.Remote("Functions", "EtcFunction")
            if Remote then task.spawn(pcall, Remote.InvokeServer, Remote, "SwapWeapon") end
        end
        Game.Equip(Rod)
    end
    Fish.Hook()
    Fish.Active = true

    local Whirl = C.FishWhirlpool and workspace:FindFirstChild("Effects") and workspace.Effects:FindFirstChild("SerpentWhirlpool")
    local Stand, Water
    if Whirl then
        local Center = Whirl:GetPivot().Position
        Water = Vector3.new(Center.X, 0, Center.Z)
        Stand = Water + Vector3.new(-12, tonumber(C.FishHoverHeight) or 6, 0)
    else
        -- จุดที่บันทึก = ยืนตรงนั้น ตกลงน้ำใกล้สุด / ไม่มี = หาน้ำใกล้ตัวที่สุด (สูงสุด 3000 studs: เกาะ The Shallow กว้าง ~2000) แล้วลอยเหนือน้ำ
        -- (เหมือนโหมดน้ำวน: เหวี่ยงจากกลางอากาศได้)
        local Spot = not Force and C.FishUseSpot and type(C.FishSpot) == "table" and tonumber(C.FishSpot[1]) and Vector3.new(C.FishSpot[1], C.FishSpot[2], C.FishSpot[3])
        if Spot then
            if Fish.Anchor ~= Spot then Fish.Anchor, Fish.Water = Spot, nil end
            Fish.Water = Fish.Water or Fish.WaterPoint(Spot)
            Stand = Spot
        else
            if Force and Fish.Anchor and not Fish.Forced then Fish.Anchor, Fish.Water = nil, nil end
            Fish.Forced = Force
            if not Fish.Water then Fish.Water = Fish.WaterPoint(Root.Position) end
            Fish.Anchor = Fish.Anchor or Root.Position
            -- ลอยห่างจุดเหวี่ยง 12 studs (วัดสด: ลอยตรงเหนือจุดเหวี่ยง 23 studs = เบ็ดไม่ถึงน้ำ หมดเวลา 10 วิ /
            -- ลอยสูง 6 ห่าง 15 = ได้ปลา)
            Stand = Fish.Water and Fish.Water + Vector3.new(-12, tonumber(C.FishHoverHeight) or 6, 0) or Fish.Anchor
        end
        Water = Fish.Water
    end
    if not Water then Items.Say(Fish.Item, "No water near here - stand on a shore or save a spot") return { Stand = Stand } end

    local Busy = Character:GetAttribute("Fishing") or Character:GetAttribute("BeginFishing")
    if not Busy and (Root.Position - Stand).Magnitude < 12 and os.clock() - (Fish.CastAt or -1e9) > 3 and Character:FindFirstChild(Rod) then
        Fish.CastAt = os.clock()
        local Remote = Game.Remote("Functions", "SkillAction")
        task.spawn(pcall, Remote.InvokeServer, Remote, "SW_" .. Rod .. "_M1",
            { Charge = math.random(45, 70), MouseHit = CFrame.new(Water) })
    end
    Items.Say(Fish.Item, ("Fishing with %s - caught %d"):format(Rod, Fish.Caught or 0))
    return { Stand = Stand, NoCombat = true, Still = true, Face = Water }
end

function Fish.UpgradeRod()
    local Swords = Game.Module("SwordList") or { }
    local Rod = Fish.BestRod(Fish.Rods(), Swords)
    local Data = Rod and Swords[Rod]
    local Next = Data and Data.Upgrade and Data.Upgrade[Fish.Rank(Rod) + 1]
    if not Next then return nil end
    local Ok, Material = pcall(function() return HttpService:JSONDecode(Game.Stat("Material")) end)
    if Fish.MissingFor(Next.MaterialNeed, Ok and Material or { }) then return nil end
    return Upgrade.At("Sword", Rod)
end

function Fish.WhirlTracking()
    local Part = workspace:FindFirstChild("AllNPC") and workspace.AllNPC:FindFirstChild("Whirlseer")
    if not Part then Library:Notify("Fishing", "Whirlseer is not in this sea", 4) return end
    if Items.Awake("WhirlpoolTracking") then Library:Notify("Fishing", "You already have Whirlpool Tracking", 4) return end
    local _, Root = Game.Character()
    if Root then Root.CFrame = CFrame.new(Part.Position + Vector3.new(0, 3, 5)) end
    task.wait(0.6)
    local Remote = Game.Remote("Functions", "EtcFunction")
    Reward.Call(8, Remote.InvokeServer, Remote, "Whirlseer")
    task.wait(1)
    Library:Notify("Fishing", Items.Awake("WhirlpoolTracking") and "Whirlpool Tracking unlocked" or "Not unlocked (need Serpent Fin x7 + Serpent Heart x1)", 6)
end

---- Upgrade (Blacksmith: Functions.Upgrade() = ดาบหลักที่ถือ / UpgradeAccessory() = เครื่องประดับที่ใส่) ----
Upgrade = { }

-- อัปที่ Blacksmith: เปลี่ยนดาบหลักเป็นตัวที่จะอัปก่อน (EquipWeapon Primary) แล้วค่อยคืน
function Upgrade.At(Kind, Name)
    local Part = workspace:FindFirstChild("AllNPC") and workspace.AllNPC:FindFirstChild("Blacksmith")
    if not Part then return nil end
    local _, Root = Game.Character()
    if Root and (Root.Position - Part.Position).Magnitude < 15 then
        if os.clock() - (Upgrade.At_ or -1e9) > 4 then
            Upgrade.At_ = os.clock()
            task.spawn(function()
                local Etc = Game.Remote("Functions", "EtcFunction")
                if Kind == "Sword" and Game.Stat("SwordName") ~= Name then
                    Reward.Call(8, Etc.InvokeServer, Etc, "EquipWeapon", { Type = "Primary", WeaponName = Name })
                    task.wait(0.6)
                end
                local Remote = Game.Remote("Functions", Kind == "Sword" and "Upgrade" or "UpgradeAccessory")
                local Before = Fish.Rank(Name)
                Reward.Call(10, Remote.InvokeServer, Remote)
                task.wait(0.5)
                Library:Notify("Upgrade", ("%s rank %d -> %d"):format(Name, Before, Fish.Rank(Name)), 5)
            end)
        end
        return nil
    end
    return { Stand = Part.Position + Vector3.new(0, 0, 4) }
end

-- ของที่ถืออยู่พร้อมอัปแรงก์ถัดไป (วัตถุดิบครบ + ยังไม่ถึงแรงก์ที่ตั้งหยุด)
function Upgrade.Ready(Kind, Name, Stop)
    local List = Game.Module(Kind == "Sword" and "SwordList" or "AccessoriesList") or { }
    local Data = Name and List[Name]
    local Rank = Fish.Rank(Name)
    if not (Data and Data.Upgrade) or Rank >= (tonumber(Stop) or 10) then return false end
    local Next = Data.Upgrade[Rank + 1]
    if not Next then return false end
    local Ok, Material = pcall(function() return HttpService:JSONDecode(Game.Stat("Material")) end)
    return Fish.MissingFor(Next.MaterialNeed, Ok and Material or { }) == nil
end

-- next rank's MaterialNeed (nil = no next rank / already at Stop At Rank)
function Upgrade.Need(Kind, Name, Stop)
    local List = Game.Module(Kind == "Sword" and "SwordList" or "AccessoriesList") or { }
    local Data = Name and List[Name]
    local Rank = Fish.Rank(Name)
    if not (Data and Data.Upgrade) or Rank >= (tonumber(Stop) or 10) then return nil end
    local Next = Data.Upgrade[Rank + 1]
    return Next and Next.MaterialNeed or nil, Rank
end

-- Farm Missing Materials: every missing material that can be farmed in this sea first (drops, crafting, dungeon),
-- then travel for the first one that can't (user 2026-12-09: farm what is missing until the sword ranks up)
Upgrade.Item = { Key = "Upgrade", Name = "Blacksmith" }
function Upgrade.Farm(Kind, Name, Need, Rank)
    local Materials = { }
    for Material, Count in pairs(Need) do
        if Items.Count(Material) < Count then table.insert(Materials, Material) end
    end
    if #Materials == 0 then return nil end
    table.sort(Materials)
    local Head = ("%s rank %d -> %d"):format(Name, Rank, Rank + 1)
    local Waiting
    for Pass = 1, 2 do
        for _, Material in ipairs(Materials) do
            local Have = Items.Count(Material)
            Items.Need(Upgrade.Item, Material, Have, Need[Material])
            local Plan = Items.Obtain(Upgrade.Item, Material, ("%s: %s %d/%d"):format(Head, Material, Have, Need[Material]), Pass == 2)
            if Plan and not Plan.Wait then
                Sea.Say("Blacksmith: " .. tostring(Items.Said.Upgrade or Head))
                return Plan
            end
            Waiting = Waiting or Plan
        end
        if Waiting then break end
    end
    Sea.Say("Blacksmith: " .. tostring(Items.Said.Upgrade or (Head .. " - no source for " .. table.concat(Materials, ", "))))
    return Waiting
end

function Upgrade.Step()
    local C = Config()
    if C.AutoFish and C.FishUpgradeRod then
        local Plan = Fish.UpgradeRod()
        if Plan then return Plan end
    end
    local Material = Shop.Material()
    for _, Each in ipairs({ { "Sword", "AutoUpgradeSword", "SwordName" }, { "Accessory", "AutoUpgradeAccessory", "Accessory" } }) do
        if C[Each[2]] then
            local Name = Game.Stat(Each[3])
            local Need, Rank = Upgrade.Need(Each[1], Name, C.UpgradeStopRank)
            if Need then
                if Fish.MissingFor(Need, Material) == nil then return Upgrade.At(Each[1], Name) end
                if C.UpgradeFarm then
                    local Plan = Upgrade.Farm(Each[1], Name, Need, Rank)
                    if Plan then return Plan end
                end
            end
        end
    end
    return nil
end

---- Shop ----
-- พ่อค้าวัตถุดิบ: Functions.MaterialDealer("Get") -> { CurrentTime, Stocks = { ชื่อ = กองที่เหลือ } }
--   ("Buy", { MaterialName, Stacks }) / ราคา = DealerData.Prices[ระดับ] { Value, Type = Beli | Gem } ต่อกอง (ซื้อได้จากทุกที่)
-- กุญแจ: Functions.BuyKey(ชื่อ, จำนวน) (Copper 25,000 เบลี / Iron 3 เพชร / Gold 15 เพชร, Copper จำกัดตาม KeyStocks)
--   เปิด = Functions.UseKey(ชื่อ, "Open10" | "Open1") / กุญแจที่มีอยู่ใน Material / ช่องผลไม้ = 100
-- ร้านผลไม้: Functions.GetDFShop() -> { ผล = true } / BuyFruitStock(ผล) (จ่ายเบลี)
Shop = { }
Shop.KeyPrices = { ["Copper Key"] = { 25000, "beli" }, ["Iron Key"] = { 3, "Gem" }, ["Gold Key"] = { 15, "Gem" } }
Shop.KeyNames = { "Copper Key", "Iron Key", "Gold Key", "Platinum Key", "Iridium Key", "Diamond Key" }

function Shop.Material()
    local Ok, Data = pcall(function() return HttpService:JSONDecode(Game.Stat("Material")) end)
    return Ok and type(Data) == "table" and Data or { }
end

-- กองที่ซื้อได้: มีในร้าน + จ่ายสกุลที่ยอมจ่าย + เงินพอ
function Shop.DealerStacks(Stock, Price, Allow, Money)
    if (tonumber(Stock) or 0) <= 0 or type(Price) ~= "table" then return 0 end
    if not Allow[Price.Type] then return 0 end
    local Each = tonumber(Price.Value) or math.huge
    return math.max(0, math.min(tonumber(Stock) or 0, math.floor((tonumber(Money[Price.Type]) or 0) / Each)))
end

function Shop.Dealer()
    local C = Config()
    local Remote = Game.Remote("Functions", "MaterialDealer")
    local Data = Remote and Reward.Call(8, Remote.InvokeServer, Remote, "Get")
    if type(Data) ~= "table" or type(Data.Stocks) ~= "table" then return end
    local Dealer, List = Game.Module("DealerData") or { }, Game.Module("MaterialList") or { }
    local Allow = { Beli = C.DealerPayBeli, Gem = C.DealerPayGems }
    for _, Name in ipairs(C.DealerList or { }) do
        local Info = List[Name]
        local Price = Info and Dealer.Prices and Dealer.Prices[Info.Tier]
        local Money = { Beli = tonumber(Game.Stat("beli")) or 0, Gem = tonumber(Game.Stat("Gem")) or 0 }
        local Stacks = Shop.DealerStacks(Data.Stocks[Name], Price, Allow, Money)
        if Stacks > 0 then
            local Ok = Reward.Call(8, Remote.InvokeServer, Remote, "Buy", { MaterialName = Name, Stacks = Stacks })
            if Ok then Library:Notify("Shop", ("Bought %d x %s"):format(Stacks, Name), 4) end
            task.wait(0.6)
        end
    end
end

function Shop.KeyStock(Name)
    local Ok, Data = pcall(function() return HttpService:JSONDecode(Game.Stat("KeyStocks")) end)
    local Stocks = Ok and type(Data) == "table" and Data.Stocks or { }
    if Name == "Copper Key" then return tonumber(Stocks[Name]) or 0 end
    return 99
end

function Shop.BuyKeys()
    local Remote = Game.Remote("Functions", "BuyKey")
    if not Remote then return end
    for _, Name in ipairs(Config().KeyBuyList or { }) do
        local Price = Shop.KeyPrices[Name]
        if Price then
            local Money = tonumber(Game.Stat(Price[2])) or 0
            local Count = math.min(Shop.KeyStock(Name), 10, math.floor(Money / Price[1]))
            if Count > 0 and Reward.Call(8, Remote.InvokeServer, Remote, Name, Count) then
                Library:Notify("Shop", ("Bought %d x %s"):format(Count, Name), 4)
            end
            task.wait(0.6)
        end
    end
end

-- ช่องผลไม้ในคลังที่ว่าง (จำกัด 100)
function Shop.FruitRoom()
    local Ok, Data = pcall(function() return HttpService:JSONDecode(Game.Stat("FruitStore")) end)
    local Count = 0
    for _, Amount in pairs(Ok and type(Data) == "table" and Data or { }) do Count = Count + (tonumber(Amount) or 0) end
    return 100 - Count
end

function Shop.OpenKeys()
    local Remote = Game.Remote("Functions", "UseKey")
    if not Remote then return end
    local Have = Shop.Material()
    for _, Name in ipairs(Config().KeyOpenList or { }) do
        local Count = tonumber(Have[Name]) or 0
        if Count > 0 then
            local Mode = (Count >= 10 and Shop.FruitRoom() >= 10) and "Open10" or "Open1"
            if Shop.FruitRoom() >= (Mode == "Open10" and 10 or 1) then
                Reward.Call(10, Remote.InvokeServer, Remote, Name, Mode)
                task.wait(1.5)
            end
        end
    end
end

function Shop.FruitStock()
    local Remote = Game.Remote("Functions", "GetDFShop")
    local Data = Remote and Reward.Call(8, Remote.InvokeServer, Remote)
    local Out = { }
    for Name, On in pairs(type(Data) == "table" and Data or { }) do
        if On then table.insert(Out, Name) end
    end
    table.sort(Out)
    return Out
end

function Shop.BuyFruits()
    local Remote = Game.Remote("Functions", "BuyFruitStock")
    local Stock = Shop.FruitStock()
    for _, Name in ipairs(Config().FruitBuyList or { }) do
        if table.find(Stock, Name) and Reward.Call(8, Remote.InvokeServer, Remote, Name) then
            Library:Notify("Shop", "Bought fruit " .. Name, 5)
            task.wait(1)
        end
    end
end

-- ร้าน NPC (ความสามารถ / ดาบ / สไตล์) ใช้ Item เดิมของหน้าต่าง Items -> เลือกตัวแรกที่ยังไม่มี
Shop.Abilities = { Soru = "BuySoru", Buso = "BuyArmament", Ken = "BuyObservation" }
Shop.Swords = { Katana = "Shop:Katana", Pipe = "Shop:Pipe", ["Triple Katana"] = "Shop:Triple Katana", ["Mini Mace"] = "BuyMiniMace", Bullitus = "Shop:Bullitus" }
Shop.Styles = { ["Dark Leg"] = "BuyDarkLeg", Cyborg = "BuyCyborg", ["Dragon Claw"] = "BuyDragonClaw", ["Water Style"] = "BuyWaterStyle", Electro = "BuyElectro" }

function Shop.NpcStep()
    local C = Config()
    for _, Group in ipairs({ { C.AutoBuyAbilities, C.AbilityBuyList, Shop.Abilities }, { C.AutoBuySwords, C.SwordBuyList, Shop.Swords },
        { C.AutoBuyStyles, C.StyleBuyList, Shop.Styles } }) do
        if Group[1] then
            Items.BuildFinder()
            for _, Name in ipairs(Group[2] or { }) do
                local Item = Items.ByKey[Group[3][Name] or ""]
                if Item and not Items.IsOwned(Item.Owned or function() return false end) then
                    local Why = Item.Check and Item.Check()
                    if Why == nil then
                        local Plan = Item.Step(Item)
                        if Plan then return Plan end
                    end
                end
            end
        end
    end
    return nil
end

function Shop.AnyOn()
    local C = Config()
    return C.AutoBuyMaterials or C.AutoBuyKeys or C.AutoOpenKeys or C.AutoBuyFruit
end

function Shop.Start()
    if Shop.Running then return end
    Shop.Running = true
    task.spawn(function()
        while Alive() and Shop.AnyOn() do
            local C = Config()
            if C.AutoBuyMaterials then pcall(Shop.Dealer) end
            if C.AutoBuyKeys then pcall(Shop.BuyKeys) end
            if C.AutoOpenKeys then pcall(Shop.OpenKeys) end
            if C.AutoBuyFruit then pcall(Shop.BuyFruits) end
            local Until = os.clock() + 30
            while Alive() and Shop.AnyOn() and os.clock() < Until do task.wait(0.5) end
        end
        Shop.Running = false
    end)
end

---- แผนเสริมให้ Farm (ต่อท้ายลูป Sea.Start: Dungeon -> Sea -> Items -> PvP -> Extra) ----
Extra = { Providers = { } }
function Extra.AnyOn()
    local C = Config()
    return C.AutoFish or C.AutoUpgradeSword or C.AutoUpgradeAccessory or C.AutoBuyAbilities or C.AutoBuySwords or C.AutoBuyStyles
        or (Extra.More and Extra.More()) or (C.BossNotUp == "Farm & Summon" and Boss.AnyOn()) or false
end
function Extra.Step()
    for _, Provider in ipairs(Extra.Providers) do
        local Ok, Plan = pcall(Provider)
        if not Ok then warn("[ValkyrieHub] Extra: " .. tostring(Plan)) end
        if Ok and Plan then return Plan end
    end
    return nil
end
table.insert(Extra.Providers, Upgrade.Step)
table.insert(Extra.Providers, Shop.NpcStep)
table.insert(Extra.Providers, Fish.Step)


---- เควสรายวัน: NPC "Daily Quest..." ใน workspace.AllNPC (ต้องยืนใกล้ <~10 studs ไม่งั้น CheckQuest = "Cancel NPCTalk")
---- รับแล้ว = LocalPlayer.CurrentQuest เป็นชื่อเควส (QuestManager[ชื่อ].DailyQuest) / ทำได้เฉพาะแบบฆ่ามอน "ชื่อ [Lv. N]"
local Daily = { Tried = { }, Bad = { }, Gave = { } }
Daily.Retry = 600
function Daily.IsKill(Data)
    return type(Data) == "table" and type(Data.Mob) == "string" and Data.Mob:match("%[Lv%. %d+%]$") ~= nil
end
function Daily.Npcs()
    local AllNPC = workspace:FindFirstChild("AllNPC")
    local List = { }
    for _, Part in ipairs(AllNPC and AllNPC:GetChildren() or { }) do
        if Part:IsA("BasePart") and Part.Name:sub(1, 11) == "Daily Quest" then table.insert(List, Part) end
    end
    table.sort(List, function(A, B) return A.Name < B.Name end)
    return List
end
function Daily.Completed()
    local Ok, Data = pcall(function() return HttpService:JSONDecode(Game.Stat("DailyQuest")) end)
    local Set = { }
    if Ok and type(Data) == "table" then
        for Key, Value in pairs(Data) do
            if type(Key) == "string" then Set[Key] = true end
            if type(Value) == "string" then Set[Value] = true end
        end
    end
    return Set
end
function Daily.Skipped(Name)
    for _, Each in ipairs(Config().DailySkip or { }) do
        if Each == Name then return true end
    end
    return false
end
function Daily.MobCenter(Mob)
    for _, Quest in ipairs(Game.QuestList()) do
        if Quest.Mob == Mob then return Quest.Npc end
    end
    return nil
end
function Daily.Step()
    if not Config().AutoDaily then return nil end
    local Current = LocalPlayer.CurrentQuest.Value
    local Data = Current ~= "" and Game.QuestData(Current)
    if Data and Data.DailyQuest then
        if Daily.IsKill(Data) and not Daily.Skipped(Current) then
            Daily.Gave[Daily.Last or ""] = Current
            Sea.Say(("Daily: %s %d/%d"):format(Current, LocalPlayer.QuestProgress.Value, tonumber(Data.Ammount) or 1))
            return { Mobs = { [Data.Mob] = true }, Npc = Daily.MobCenter(Data.Mob) or (Daily.Last and Game.NpcPosition(Daily.Last)) }
        end
        if Daily.Last then Daily.Bad[Daily.Last] = Current end
        Farm.CancelQuest()
        return { }
    end
    local _, Root = Game.Character()
    if not Root then return nil end
    local Level = tonumber(Game.Stat("lvl")) or 0
    for _, Part in ipairs(Daily.Npcs()) do
        local Need = tonumber(Part.Name:match("Lvl(%d+)")) or 0
        if Level >= Need and not Daily.Bad[Part.Name] and os.clock() - (Daily.Tried[Part.Name] or -1e9) > Daily.Retry then
            if Items.Talking then return { Stand = Part.Position } end
            local Near = (Root.Position - Part.Position).Magnitude < 12
            if Near and Daily.Last == Part.Name and Daily.TalkedAt and os.clock() - Daily.TalkedAt > 6 then
                Daily.Tried[Part.Name], Daily.Last, Daily.TalkedAt = os.clock(), nil, nil
            else
                if Near and Daily.Last ~= Part.Name then
                    Daily.Last, Daily.TalkedAt = Part.Name, os.clock()
                    if LocalPlayer.CurrentQuest.Value ~= "" then Farm.CancelQuest() end
                end
                Sea.Say("Daily: taking quest from " .. Part.Name)
                return Items.TalkPart(Part, true, 30)
            end
        end
    end
    return nil
end
table.insert(Extra.Providers, 1, Daily.Step)
Extra.MoreKeys = { "AutoDaily" }
function Extra.More()
    local C = Config()
    for _, Key in ipairs(Extra.MoreKeys) do
        if C[Key] then return true end
    end
    return false
end


---- Pity: EtcFunction "GetEntityPityProgress"(ชื่อมอน) = สตริง I2 ต่อไอเทมตามลำดับ LootConfigs[มอน] / เพดาน = EntityLoot:GetPity(Chance)
local Pity = { }
function Pity.Unpack(Raw)
    if type(Raw) ~= "string" or #Raw < 2 then return { } end
    local Values = { string.unpack(string.rep("I2", #Raw // 2), Raw) }
    Values[#Values] = nil
    return Values
end
function Pity.Max(Chance)
    local Value = math.max(tonumber((tostring(Chance or 0):gsub("[%%%s,]", ""))) or 0, 1e-9)
    local Multiplier = Value <= 1 and math.log10(Value) + 1.5 or math.log10(Value) / 1.3979400086720377 + 1.5
    local Pity = 100 / Value * math.max(1, Multiplier)
    if Value > 25 then Pity = math.max(2, 2 + (Pity - 2) * (1 - (Value - 25) / 25)) end
    if Pity < 20 then return math.floor(Pity + 0.5) end
    return math.floor(Pity / 5 + 0.5) * 5
end
function Pity.Rows(Loot, Values)
    local Rows = { }
    for Index, Drop in ipairs(type(Loot) == "table" and Loot or { }) do
        if type(Drop) == "table" and Drop.ItemName then
            table.insert(Rows, { Item = Drop.ItemName, Chance = Drop.Chance, Have = Values[Index] or 0, Max = Pity.Max(Drop.Chance) })
        end
    end
    return Rows
end
function Pity.Get(Mob)
    local Remote = Game.Remote("Functions", "EtcFunction")
    local Loot = Items.Loot()[Mob]
    if not (Remote and Loot) then return nil end
    local Ok, Raw = pcall(Remote.InvokeServer, Remote, "GetEntityPityProgress", Mob)
    if not Ok then return nil end
    return Pity.Rows(Loot, Pity.Unpack(Raw))
end
function Pity.Text(Mob, Rows)
    if not Rows then return Mob .. ": no pity data" end
    local Parts = { }
    for _, Row in ipairs(Rows) do table.insert(Parts, ("%s %d/%d"):format(Row.Item, Row.Have, Row.Max)) end
    return Boss.Display(Mob) .. ": " .. (#Parts > 0 and table.concat(Parts, ", ") or "no drops")
end
function Pity.Mobs()
    local List, Here = { }, Sea.Current()
    for Mob in pairs(Items.Loot()) do
        if Items.SeaOf(Mob) == Here then table.insert(List, Mob) end
    end
    table.sort(List)
    return List
end

---- Kill Aura: ตีมอนที่อยู่ในระยะโดยไม่ขยับตัว (หันหน้าเข้าหาตัวใกล้สุด + M1 ของอาวุธที่ถือ) / Farm กำลังตีเป้าอยู่ = ไม่ยุ่ง
local Aura = { }
function Aura.Nearest(From, Range)
    local Best, Distance
    for _, Folder in ipairs(Game.MobFolders()) do
        for _, Model in ipairs(Folder:GetChildren()) do
            local Root = Game.MobRoot(Model)
            local Gap = Root and (Root.Position - From).Magnitude
            if Gap and Gap <= Range and (not Distance or Gap < Distance) then Best, Distance = Model, Gap end
        end
    end
    return Best, Distance
end
function Aura.Step()
    if Farm.Running and Farm.Target then return end
    local _, Root = Game.Character()
    if not Root then return end
    local Target = Aura.Nearest(Root.Position, tonumber(Config().KillAuraRange) or 25)
    local TargetRoot = Target and Game.MobRoot(Target)
    if not TargetRoot then return end
    local Name = Game.WeaponName()
    if not (Name and Game.Equip(Name)) or Skill.Casting then return end
    local Module = Game.SkillModule(Name)
    if not (Module and type(Module.M1) == "function") then return end
    local Look = Vector3.new(TargetRoot.Position.X, Root.Position.Y, TargetRoot.Position.Z)
    if (Look - Root.Position).Magnitude > 0.5 then Root.CFrame = CFrame.lookAt(Root.Position, Look) end
    Game.Call(Module.M1)
end
Loop("KillAura", "KillAura", 0.15, Aura.Step)

---- ฟาร์มวัตถุดิบ: เลือกชื่อของ -> ตีแหล่งดรอปในทะเลนี้ (ใช้ระบบ Item Finder) จนครบจำนวน (0 = ไม่หยุด)
local MaterialFarm = { Item = { Key = "MaterialFarm", Name = "Material Farm" } }
function MaterialFarm.Names()
    local Materials = Game.Module("MaterialList") or { }
    local Set, List = { }, { }
    for _, Drops in pairs(Items.Loot()) do
        for _, Drop in pairs(type(Drops) == "table" and Drops or { }) do
            local Name = type(Drop) == "table" and Drop.ItemName
            if Name and Materials[Name] and not Set[Name] then Set[Name] = true table.insert(List, Name) end
        end
    end
    table.sort(List)
    return List
end
function MaterialFarm.Step()
    local C = Config()
    if not C.AutoMaterialFarm then return nil end
    local Goal = tonumber(C.MaterialFarmGoal) or 0
    local Waiting
    for _, Name in ipairs(C.MaterialFarmList or { }) do
        local Have = Items.Count(Name)
        if Goal <= 0 or Have < Goal then
            local Label = Goal > 0 and ("%s %d/%d"):format(Name, Have, Goal) or ("%s (%d)"):format(Name, Have)
            local Plan = Items.Obtain(MaterialFarm.Item, Name, Label, false)
            if Plan and not Plan.Wait then
                Sea.Say("Material Farm: " .. tostring(Items.Said.MaterialFarm or Label))
                return Plan
            end
            Waiting = Waiting or Plan
        end
    end
    if Waiting then Sea.Say("Material Farm: " .. tostring(Items.Said.MaterialFarm)) end
    return Waiting
end

---- ผลไม้บนแมพ: workspace.AllspawnDF (เกิดเอง) / AllDroppedFruit (มีคนทิ้ง) = Tool มี Handle -> แตะ Handle = หยิบ
---- (เข้าคลัง FruitStore เองถ้ายังไม่เต็ม FruitStorage ต่อชนิด) / ดึงออกจากคลังแล้วยัดคืนไม่ได้ (ไม่มี remote)
local Fruit = { SeenAt = os.clock() }
function Fruit.OnMap()
    local List = { }
    for _, Name in ipairs({ "AllspawnDF", "AllDroppedFruit" }) do
        local Folder = workspace:FindFirstChild(Name)
        for _, Item in ipairs(Folder and Folder:GetChildren() or { }) do
            local Handle = Item:IsA("Tool") and Item:FindFirstChild("Handle")
            if Handle and Handle:IsA("BasePart") then table.insert(List, { Tool = Item, Handle = Handle }) end
        end
    end
    return List
end
function Fruit.Display(Name)
    Name = tostring(Name)
    local Base = Name:match("^(%u%l+)Fruit$") or Name:match("^(%u%l+)%1$")
    return Base and (Base .. " Fruit") or Name
end
-- Auto Store Fruit (user 2026-12-01 "อันที่มีก็โยนทิ้ง อันที่ไม่มีก็เก็บ", ที่มีแล้ว = คลังชนิดนั้นเต็ม):
-- ถือผล (Tool attr LegacyFruit) แล้วคลิก = server เปิด ScreenGui "EatFruitBecky" ปุ่ม Accept (กิน) / Drop / Collect / Decline
-- (Script EatFruitManage ฝั่ง server = ต้องกดจริง: VIM คลิกตรงปุ่มแบบ Items.ClickAccept) วัดสด 2026-12-01:
-- Collect = เข้าคลัง (SmokeFruit 1 -> 2, Tool หาย) / คลังเต็ม = "Your slots are full." / ผลที่ดึงจากคลังทิ้งไม่ได้
-- ("You cannot drop fruit that comes from the fruit bag") / ห้ามกด Accept = กินผล
function Fruit.Key(Name)
    Name = tostring(Name)
    if Name:find("Fruit$") then return Name end
    local Base = Name:match("^(%u%l+)%1$")
    return Base and (Base .. "Fruit") or Name
end
function Fruit.Room(Name)
    local Ok, Store = pcall(function() return HttpService:JSONDecode(Game.Stat("FruitStore")) end)
    local Cap = tonumber(Game.Stat("FruitStorage")) or 1
    return ((Ok and type(Store) == "table" and tonumber(Store[Fruit.Key(Name)])) or 0) < Cap
end
Fruit.Skip = setmetatable({ }, { __mode = "k" })
function Fruit.Held()
    local List = { }
    for _, Holder in ipairs({ LocalPlayer.Character, LocalPlayer:FindFirstChild("Backpack") }) do
        for _, Tool in ipairs(Holder and Holder:GetChildren() or { }) do
            -- a fruit Auto Get Items took out of storage (Striker: Bomb Fruit for Tiki Taka) stays in hand
            local Busy = Tool.Name == "BombFruit" and os.clock() - (Items.FruitHeldAt or -1e9) < 120
            if Tool:IsA("Tool") and Tool:GetAttribute("LegacyFruit") and not Fruit.Skip[Tool] and not Busy then table.insert(List, Tool) end
        end
    end
    return List
end
-- one held fruit: Collect while its storage has room, else Drop / still held after that = skip it (fruit-bag fruit)
function Fruit.Sort(Tool)
    if Fruit.Sorting then return end
    Fruit.Sorting = true
    task.spawn(function()
        pcall(function()
            local Character = LocalPlayer.Character
            local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
            if not Humanoid then return end
            local Old = LocalPlayer.PlayerGui:FindFirstChild("EatFruitBecky")
            if Old then Old:Destroy() end
            if Tool.Parent ~= Character then Humanoid:EquipTool(Tool) task.wait(0.6) end
            if Tool.Parent ~= Character then return end
            local Room = Fruit.Room(Tool.Name)
            Tool:Activate()
            local Gui = LocalPlayer.PlayerGui:WaitForChild("EatFruitBecky", 4)
            local Dialogue = Gui and Gui:FindFirstChild("Dialogue")
            local Button = Dialogue and Dialogue:FindFirstChild(Room and "Collect" or "Drop")
            if Button then
                local From = os.clock()
                while os.clock() - From < 2 and not (Button.Visible and Button.AbsoluteSize.Y > 4) do task.wait(0.1) end
                Items.ClickAccept(Gui, Button)
                task.wait(1.5)
            end
            if Tool.Parent == Character or Tool.Parent == LocalPlayer:FindFirstChild("Backpack") then Fruit.Skip[Tool] = true end
            if Gui and Gui.Parent then Gui:Destroy() end
            pcall(function() Humanoid:UnequipTools() end)
        end)
        Fruit.Sorting = false
    end)
end
function Fruit.Step()
    local C = Config()
    if not (C.AutoCollectFruit or C.AutoSortFruit) then return nil end
    local _, Root = Game.Character()
    if not Root then return nil end
    if C.AutoSortFruit then
        if Fruit.Sorting then return { Hold = true, NoCombat = true } end
        local Tool = Fruit.Held()[1]
        if Tool then
            Sea.Say((Fruit.Room(Tool.Name) and "Storing " or "Dropping ") .. Fruit.Display(Tool.Name))
            Fruit.Sort(Tool)
            return { Hold = true, NoCombat = true }
        end
    end
    local Best, Gap
    for _, Each in ipairs(Fruit.OnMap()) do
        -- Auto Store Fruit: a fruit whose storage is full is not worth picking up (it would only be dropped again)
        if not C.AutoSortFruit or Fruit.Room(Each.Tool.Name) then
            local Distance = (Each.Handle.Position - Root.Position).Magnitude
            if not Gap or Distance < Gap then Best, Gap = Each, Distance end
        end
    end
    if not Best then return nil end
    Fruit.SeenAt = os.clock()
    Sea.Say("Collecting " .. Fruit.Display(Best.Tool.Name))
    if Gap < 12 and firetouchinterest then
        pcall(firetouchinterest, Root, Best.Handle, 0)
        task.delay(0.1, function() pcall(firetouchinterest, Root, Best.Handle, 1) end)
    end
    return { Stand = Best.Handle.Position, NoCombat = true }
end
function Fruit.HopStep()
    local C = Config()
    if not C.FruitFinderHop then return end
    if #Fruit.OnMap() > 0 then Fruit.SeenAt = os.clock() return end
    -- ไม่มีผลบนแมพ = ย้ายเลย / เพิ่งเก็บผลไป 2 วิ = รอให้เก็บเสร็จก่อน
    if Boss.HopReady() and os.clock() - Fruit.SeenAt >= 2 then
        Server.Hop()
    end
end
Loop("FruitHop", "FruitFinderHop", 0.5, Fruit.HopStep)
function Fruit.Permanent()
    local Folder = LocalPlayer:FindFirstChild("fruitsbought")
    local List = { }
    for _, Each in ipairs(Folder and Folder:GetChildren() or { }) do table.insert(List, Each.Name) end
    table.sort(List)
    return List
end

---- Auto Summon Kaido (user 2026-12-01): Kaido = boss "Dragon [Lv. 5000]" (Second Sea, Skull Island) ----
-- Summon = Dragon's Orb at AllNPC "SummonDragon" (-5997, 462, 7297, server dialog + Accept like SummonOrcLord). Orb only
-- drops from Elite Skeleton [Lv. 3100] (LootConfigs 2%, quest "Kill 1 Elite Skeleton" at Skull Island Quest).
-- Loop: no orb = farm Elite Skeleton -> summon -> fight. A Priority unit placed under the boss categories, so a picked
-- boss that spawns (Sea King...) is fought first and Auto Collect / Store Fruit run before it comes back here.
local Kaido = { Item = { Key = "Kaido", Name = "Kaido" }, Name = "Dragon [Lv. 5000]", Orb = "Dragon's Orb", Npc = "SummonDragon",
    Wait = 25 }
function Kaido.Model()
    for _, Folder in ipairs(Boss.Folders()) do
        for _, Model in ipairs(Folder:GetChildren()) do
            if Model.Name == Kaido.Name and Game.MobRoot(Model) then return Model end
        end
    end
    return nil
end
function Kaido.Say(Text)
    Items.Say(Kaido.Item, Text)
    Sea.Say("Kaido: " .. Text)
end
function Kaido.Step()
    if not Config().AutoKaido then return nil end
    if Sea.Current() ~= 2 then
        if Sea.AutoAllow(2) and Sea.Go(2, 60) then Kaido.Say("traveling to the Second Sea") end
        return nil
    end
    return Kaido.Plan()
end
-- farm orb -> summon -> fight, in the Second Sea (also Boss Not Up = Farm & Summon for a picked Dragon)
function Kaido.Plan()
    if Kaido.Model() then
        Kaido.SummonAt = nil
        Kaido.Say("fighting Kaido")
        return Items.Kill(Kaido.Item, Kaido.Name, "Kaido")
    end
    local Altar = workspace:FindFirstChild("AllNPC") and workspace.AllNPC:FindFirstChild(Kaido.Npc)
    if Kaido.SummonAt and os.clock() - Kaido.SummonAt < Kaido.Wait and Altar then
        Kaido.Say("waiting for Kaido to spawn")
        return { Stand = Altar.Position }
    end
    local Orbs = Items.Count(Kaido.Orb)
    if Orbs >= 1 and Altar then
        Kaido.Say(("summoning Kaido (%d Dragon's Orb)"):format(Orbs))
        local Was = Items.Talking
        local Plan = Items.Talk(Kaido.Npc, true, 15)
        if Items.Talking and not Was then Kaido.SummonAt = os.clock() end
        return Plan
    end
    local Plan = Items.Obtain(Kaido.Item, Kaido.Orb, "Dragon's Orb")
    Sea.Say("Kaido: " .. tostring(Items.Said.Kaido or "farming Dragon's Orb"))
    return Plan
end

-- Farm Material under Summon Skull King (user 2026-12-10): under 200 Candy = farm Candy round every dropper of the
-- sea (Items.Obtain rotation, like Material Farm), 200+ = summon Skull King and fight it, then again
local SkullFarm = { Item = { Key = "SkullFarm", Name = "Skull King" } }
function SkullFarm.Step()
    if not Config().SkullFarmCandy then return nil end
    if Sea.Current() ~= 2 then
        if Sea.AutoAllow(2) and Sea.Go(2, 60) then Sea.Say("Skull King: traveling to the Second Sea") end
        return nil
    end
    local Plan = Items.Kill(SkullFarm.Item, "Skull King", "Skull King")
    local Said = tostring(Items.Said.SkullFarm or "farming Candy"):gsub("^Skull King: Skull King %- ", ""):gsub("^Skull King: ", "")
    Sea.Say("Skull King: " .. Said)
    return Plan
end

---- Boss Not Up (user 2026-12-06): a picked boss of an enabled category is not up but can be summoned ----
-- "Farm & Summon" = farm its summon item here, summon it, fight it / "Hop Server" = the old way (Hop When No Boss moves on)
-- Summonable: Summon Boss (Ice King / Crimson Demon / Dark Beard / Lucidus - their crystal or totem, Second Sea),
-- Rare Dragon = Kaido (Dragon's Orb, Second Sea), Rare Orc Lord = Monster [Lv. 2500] (Twilight's Orb, First Sea),
-- Halloween Skull King (200 Candy, Second Sea). Only in the sea that has the altar / NPC; nothing doable here = hop as before
Boss.SummonItem = { Key = "BossSummon", Name = "Boss Summon" }
Boss.SummonModes = { "Hop Server", "Farm & Summon" }
Boss.SummonSkip, Boss.SummonTry = { }, { }
Boss.SummonGiveUp = 60
function Boss.FarmSummonOn() return Config().BossNotUp == "Farm & Summon" end

local function Usable(Plan) return Plan and not Plan.Wait and Plan or nil end

-- talked to the altar with the item and still no boss after SummonGiveUp = skip it for 5 min (level too low, server refused)
local function SummonTalk(Name, Npc, Label)
    Boss.SummonTry[Name] = Boss.SummonTry[Name] or os.clock()
    if os.clock() - Boss.SummonTry[Name] > Boss.SummonGiveUp then
        Boss.SummonTry[Name], Boss.SummonSkip[Name] = nil, os.clock() + 300
        return nil
    end
    Items.Say(Boss.SummonItem, "Summoning " .. Label)
    return Items.Talk(Npc, true, 30)
end

function Boss.SummonFor(Name)
    local Item, Label = Boss.SummonItem, Boss.Display(Name)
    local Info = Boss.Summons[Name]
    if Info then
        local Data, Npc = Game.QuestData(Info.Quest), Game.NpcPosition(Info.Npc)
        if not (Data and Npc) or Game.Level() < (tonumber(Data.Level) or 0) then return nil end
        if Boss.Summoned(Name) then
            Items.Say(Item, "Waiting for the summoned " .. Label)
            return { Stand = Npc }
        end
        if Boss.MaterialCount(Info.Material) < 1 then
            return Usable(Items.Obtain(Item, Info.Material, Label .. " - " .. Info.Material))
        end
        return Usable(Items.Kill(Item, Name, Label))
    end
    if Name == "Skull King" then
        if not Game.NpcPosition("SummonSkullKing") then return nil end
        local Candy = Boss.MaterialCount("Candy")
        if Candy < Boss.SkullCandy and not Boss.Summoned(Name) then
            return Usable(Items.Obtain(Item, "Candy", ("Skull King - Candy %d/%d"):format(Candy, Boss.SkullCandy)))
        end
        return Usable(Items.Kill(Item, Name, Label))
    end
    if Name == Kaido.Name then
        if Sea.Current() ~= 2 then return nil end
        local Plan = Usable(Kaido.Plan())
        if Plan then Items.Said[Item.Key] = Items.Said.Kaido end
        return Plan
    end
    if Name == "Monster [Lv. 2500]" then
        if not Game.NpcPosition("SummonOrcLord") then return nil end
        if Items.Count("Twilight's Orb") < 1 then
            Boss.SummonTry[Name] = nil
            return Usable(Items.Obtain(Item, "Twilight's Orb", "Orc Lord - Twilight's Orb"))
        end
        return SummonTalk(Name, "SummonOrcLord", "Orc Lord")
    end
    -- Kraken Tentacle = Heart of Sea at "Summon Tentacle" (Second Sea), only the summoner can hit it, the Heart is used
    -- up at once -> remember that moment and wait at the altar instead of crafting the next Heart right away
    if Name == "Tentacle" then
        local Altar = Game.NpcPosition("Summon Tentacle")
        if Sea.Current() ~= 2 or not Altar then return nil end
        local Fight = Sea.TentaclePlan()
        if Fight then
            Boss.SummonTry[Name] = nil
            Items.Say(Item, "Fighting Kraken Tentacle")
            return Fight
        end
        local Hearts, _, Root = Boss.MaterialCount("Heart of Sea"), Game.Character()
        if Boss.TentacleHearts and Hearts < Boss.TentacleHearts and Root and (Root.Position - Altar).Magnitude < 60 then
            Boss.TentacleAt = os.clock()
        end
        Boss.TentacleHearts = Hearts
        if os.clock() - (Boss.TentacleAt or -1e9) < 45 then
            Boss.SummonTry[Name] = nil
            Items.Say(Item, "Waiting for the summoned Kraken Tentacle")
            return { Stand = Altar }
        end
        if Hearts < 1 then
            Boss.SummonTry[Name] = nil
            return Usable(Items.Obtain(Item, "Heart of Sea", "Kraken Tentacle - Heart of Sea"))
        end
        return SummonTalk(Name, "Summon Tentacle", "Kraken Tentacle")
    end
    return nil
end

-- plan for one category whose picked bosses are all down (nothing picked = every boss of it)
function Boss.SummonPlan(Kind)
    if not (Boss.FarmSummonOn() and Config()[Kind.Toggle]) or not Kind.Names then return nil end
    local List = Config()[Kind.List] or { }
    for _, Name in ipairs(#List > 0 and List or Kind.Names) do
        if Boss.Exists(Name) then Boss.SummonTry[Name] = nil end
        if os.clock() >= (Boss.SummonSkip[Name] or 0) then
            local Ok, Plan = pcall(Boss.SummonFor, Name)
            if not Ok then warn("[ValkyrieHub] Boss summon: " .. tostring(Plan)) end
            if Ok and Plan then
                Boss.SummonBusyAt = os.clock()
                Sea.Say("Boss: " .. tostring(Items.Said[Boss.SummonItem.Key] or ("summoning " .. Boss.Display(Name))))
                return Plan
            end
        end
    end
    return nil
end
function Boss.SummonBusy() return Boss.FarmSummonOn() and os.clock() - (Boss.SummonBusyAt or -1e9) < 5 end

---- อายุเซิร์ฟ: ReplicatedStorage attr ServerCreatedAt (= CreatedAt ใน Server Browser)
-- not workspace.DistributedGameTime: on the client it is not the server's age (measured 84 min on a 42 hour server)
local ServerAge = { }
function ServerAge.Minutes()
    local Born = tonumber(ReplicatedStorage:GetAttribute("ServerCreatedAt"))
    if Born then return math.max(0, math.floor((workspace:GetServerTimeNow() - Born) / 60)) end
    return math.floor(workspace.DistributedGameTime / 60)
end
function ServerAge.Text(Minutes)
    return Minutes >= 60 and ("%dh %dm"):format(Minutes // 60, Minutes % 60) or ("%dm"):format(Minutes)
end
function ServerAge.Wrong(Minutes, C)
    if C.ServerAgeMode == "Younger Than" then return Minutes > (tonumber(C.ServerAgeLimit) or 60) end
    if C.ServerAgeMode == "Older Than" then return Minutes < (tonumber(C.ServerAgeLimit) or 60) end
    return false
end
function ServerAge.Step()
    if os.clock() < 15 + (ServerAge.LoadedAt or 0) then return end
    if ServerAge.Wrong(ServerAge.Minutes(), Config()) then Server.Hop("Age", ServerAge.Keep) end
end
-- the Server Browser tells every server's age: go straight to one that matches
function ServerAge.Keep(Each)
    return Each.born ~= nil and not ServerAge.Wrong(math.floor((workspace:GetServerTimeNow() - Each.born) / 60), Config())
end
ServerAge.LoadedAt = os.clock()
Loop("ServerAge", "ServerAgeHop", 10, ServerAge.Step)

---- Discord Webhook (ไม่ส่งชื่อผู้เล่น)
local Webhook = { SentAt = { } }
function Webhook.Payload(Title, Text, Color)
    return HttpService:JSONEncode({ username = "Valkyrie Hub", embeds = { {
        title = Title, description = Text, color = Color or 0x7c5cff,
        footer = { text = ("King Legacy - %s - Lv. %s"):format(Sea.Names[Sea.Current()] or "?", tostring(Game.Stat("lvl"))) },
        timestamp = DateTime.now():ToIsoDate(),
    } } })
end
function Webhook.Valid(Url)
    Url = tostring(Url or "")
    for _, Host in ipairs({ "discord.com", "discordapp.com", "ptb.discord.com", "canary.discord.com" }) do
        if Url:sub(1, #Host + 22) == "https://" .. Host .. "/api/webhooks/" and #Url > #Host + 24 then return true end
    end
    return false
end
function Webhook.Send(Key, Title, Text, Color, Force)
    local C = Config()
    local Url = tostring(C.WebhookUrl or "")
    if not (Force or C["Webhook" .. Key]) then return false end
    if not Webhook.Valid(Url) then return false end
    local Request = request or http_request or (syn and syn.request) or (http and http.request)
    if not Request then return false end
    task.spawn(pcall, Request, { Url = Url, Method = "POST", Headers = { ["Content-Type"] = "application/json" },
        Body = Webhook.Payload(Title, Text, Color) })
    return true
end
function Webhook.Watch()
    for _, Name in ipairs({ "AllspawnDF", "AllDroppedFruit" }) do
        local Folder = workspace:FindFirstChild(Name)
        if Folder then
            Folder.ChildAdded:Connect(function(Item)
                if not (Alive() and Item:IsA("Tool")) then return end
                if Config().NotifyFruit then Library:Notify("Fruit", Fruit.Display(Item.Name) .. " spawned", 8) end
                Webhook.Send("Fruit", "Fruit spawned", Fruit.Display(Item.Name), 0x5bd75b)
            end)
        end
    end
    for _, Folder in ipairs(Server.BossFolders()) do
        Folder.ChildAdded:Connect(function(Model)
            if not Alive() then return end
            local Name = Boss.Display(Model.Name)
            if os.clock() - (Webhook.SentAt[Name] or -1e9) < 60 then return end
            Webhook.SentAt[Name] = os.clock()
            if Config().NotifyBoss then Library:Notify("Boss", Name .. " spawned", 8) end
            Webhook.Send("Boss", "Boss spawned", Name, 0xe0533d)
        end)
    end
    local Stats = LocalPlayer:FindFirstChild("PlayerStats")
    local Level = Stats and Stats:FindFirstChild("lvl")
    if Level then
        Level.Changed:Connect(function(Value)
            if Alive() and os.clock() - (Webhook.SentAt.Level or -1e9) > 60 then
                Webhook.SentAt.Level = os.clock()
                Webhook.Send("Level", "Level up", "Level " .. tostring(Value))
            end
        end)
    end
    local Done = Stats and Stats:FindFirstChild("DailyQuest")
    if Done then
        local Before = Daily.Completed()
        Done.Changed:Connect(function()
            local Now = Daily.Completed()
            for Name in pairs(Now) do
                if not Before[Name] and Alive() then Webhook.Send("Daily", "Daily quest done", Name, 0xf0b429) end
            end
            Before = Now
        end)
    end
    local OldResult = Boss.ChestResult
    Boss.ChestResult = function(Model, Opened, Reason)
        local Already = Opened and Boss.ChestOpened[Model] or (not Opened and Boss.ChestFailed[Model])
        OldResult(Model, Opened, Reason)
        if not Already then
            Webhook.Send("Chest", Opened and "Chest opened" or "Chest NOT opened",
                ("%s (%s)"):format(Boss.ChestName(Model), tostring(Reason)), Opened and 0x5bd75b or 0xe0533d)
        end
    end
end
pcall(Webhook.Watch)

table.insert(Extra.Providers, 2, Fruit.Step)
table.insert(Extra.Providers, MaterialFarm.Step)
table.insert(Extra.MoreKeys, "AutoCollectFruit")
table.insert(Extra.MoreKeys, "AutoSortFruit")
table.insert(Extra.MoreKeys, "AutoKaido")
table.insert(Extra.MoreKeys, "SkullFarmCandy")
table.insert(Extra.MoreKeys, "AutoMaterialFarm")


---- Godly Tree (NPC PassiveTree เกิดกลางคืนสุ่มที่) -> ยืนใกล้ แล้ว EtcFunction("Blessing Passive", {}) = ปลดล็อก/ได้พาสซีฟ (ต้นไม้หายทันที)
local Godly = { Blessed = setmetatable({ }, { __mode = "k" }) }
function Godly.Find()
    local AllNPC = workspace:FindFirstChild("AllNPC")
    local Tree = AllNPC and AllNPC:FindFirstChild("PassiveTree")
    if not Tree and os.clock() - (Godly.SearchedAt or -1e9) > 10 then
        Godly.SearchedAt = os.clock()
        Godly.Cached = workspace:FindFirstChild("PassiveTree", true)
    end
    Tree = Tree or (Godly.Cached and Godly.Cached.Parent and Godly.Cached)
    if not Tree then return nil end
    local Part = Tree:IsA("BasePart") and Tree or Tree:IsA("Model") and (Tree.PrimaryPart or Tree:FindFirstChildWhichIsA("BasePart", true))
    return Part and Tree, Part
end
function Godly.Step()
    if not Config().AutoGodlyTree then return nil end
    local Tree, Part = Godly.Find()
    if not Tree or Godly.Blessed[Tree] then return nil end
    local _, Root = Game.Character()
    if not Root then return nil end
    Sea.Say("Godly Tree: getting the blessing")
    if (Root.Position - Part.Position).Magnitude < 12 and os.clock() - (Godly.TriedAt or -1e9) > 5 then
        Godly.TriedAt = os.clock()
        task.spawn(function()
            local Remote = Game.Remote("Functions", "EtcFunction")
            local Ok = Remote and pcall(Remote.InvokeServer, Remote, "Blessing Passive", { })
            task.wait(1.5)
            if Ok and not (Tree.Parent and Godly.Find() == Tree) then
                Godly.Blessed[Tree] = true
                Library:Notify("Godly Tree", "Blessing received", 6)
            end
        end)
    end
    return { Stand = Part.Position, NoCombat = true }
end

---- สุ่มเผ่า: NPC RaceRerollsGem (Hector) 35 เพชร / ครั้ง (Human, Mink, Fish, Sky - สุ่มไม่ซ้ำเผ่าเดิม) -> หยุดเมื่อได้เผ่าที่เลือก
local RaceRoll = { Cost = 35, Names = { "Human", "Mink", "Fish", "Sky" } }
function RaceRoll.Current()
    local Ok, Data = pcall(function() return HttpService:JSONDecode(Game.Stat("RaceTbl")) end)
    return Ok and type(Data) == "table" and Data.Race or nil
end
function RaceRoll.Done(Race, Want)
    for _, Each in ipairs(Want or { }) do
        if Each == Race then return true end
    end
    return false
end
function RaceRoll.Step()
    local C = Config()
    if not C.AutoRaceReroll then return nil end
    local Race = RaceRoll.Current()
    if not Race or #(C.RaceWant or { }) == 0 then return nil end
    if RaceRoll.Done(Race, C.RaceWant) then
        C.AutoRaceReroll = false
        SaveConfiguration()
        pcall(function() Library.SetFlags["KLAutoRaceReroll"](false) end)
        Library:Notify("Race Reroll", "Got " .. Race, 8)
        return nil
    end
    if not C.RaceRerollPayGems or Items.Stat("Gem") < RaceRoll.Cost then return nil end
    local AllNPC = workspace:FindFirstChild("AllNPC")
    local Npc = AllNPC and AllNPC:FindFirstChild("RaceRerollsGem")
    if not Npc then return nil end
    Sea.Say(("Race Reroll: %s -> %s"):format(Race, table.concat(C.RaceWant, "/")))
    return Items.TalkPart(Npc, true, 10)
end

---- สุ่มพาสซีฟ: Functions.Enchant:InvokeServer(ชื่อหนังสือ) -> (สำเร็จ, { { PassiveName } }, ...) ใช้หนังสือ 1 เล่ม / ครั้ง
---- (ต้องปลดล็อกพาสซีฟจาก Godly Tree ก่อน) หยุดเมื่อได้ตัวที่เลือก หรือหนังสือหมด
local PassiveRoll = { }
function PassiveRoll.Books()
    local List = { }
    for Name in pairs(Game.Module("CharacterPassiveRates") or { }) do table.insert(List, Name) end
    table.sort(List)
    return List
end
function PassiveRoll.Names()
    local List = { }
    for Name, Data in pairs(Game.Module("PassiveList") or { }) do
        if type(Data) == "table" then table.insert(List, Name) end
    end
    table.sort(List)
    return List
end
function PassiveRoll.Hit(Result, Want)
    for _, Each in pairs(type(Result) == "table" and Result or { }) do
        local Name = type(Each) == "table" and Each.PassiveName or Each
        for _, Target in ipairs(Want or { }) do
            if Name == Target then return Name end
        end
    end
    return nil
end
function PassiveRoll.Stop(Text)
    Config().AutoPassiveReroll = false
    SaveConfiguration()
    pcall(function() Library.SetFlags["KLAutoPassiveReroll"](false) end)
    Library:Notify("Passive Reroll", Text, 8)
end
function PassiveRoll.Step()
    local C = Config()
    local Book = C.PassiveBook
    if type(Book) ~= "string" or Book == "" or #(C.PassiveWant or { }) == 0 then return PassiveRoll.Stop("Pick a book and the passives you want") end
    if Boss.MaterialCount(Book) < 1 then return PassiveRoll.Stop("Out of " .. Book) end
    local Remote = Game.Remote("Functions", "Enchant")
    if not Remote then return end
    local Ok, Success, Result = pcall(Remote.InvokeServer, Remote, Book)
    if not (Ok and Success) then return PassiveRoll.Stop("The game refused the roll (passives not unlocked yet?)") end
    local Hit = PassiveRoll.Hit(Result, C.PassiveWant)
    if Hit then PassiveRoll.Stop("Got " .. Hit) end
end
Loop("PassiveRoll", "AutoPassiveReroll", 3, PassiveRoll.Step)

table.insert(Extra.Providers, 2, Godly.Step)
table.insert(Extra.Providers, RaceRoll.Step)
table.insert(Extra.MoreKeys, "AutoGodlyTree")
table.insert(Extra.MoreKeys, "AutoRaceReroll")

---- Priority (user 2026-11-21): one ordered list over every system in the hub ----
-- Everything can be on at once. Top of the list wins: the first system that has work right now runs, the rest wait.
--   plan systems (Dungeon, Auto Sea, Items, Bounty, Daily, Godly, Fruit, Upgrade, Shop, Fish, Material, Race) give
--     Farm.Plan from the Sea.Start loop (1 s)
--   boss categories win while one of their bosses is alive (Farm.Step, every 0.2 s)
--   Auto Farm Level / Mob always has work, so while it is on nothing below it runs
-- Fixed above the list (they finish in seconds and can't wait): avoid players, our own Tentacle, opening chests.
-- Replaces the boss-only category order (Boss Config > Overview) and the "Stop Farm For Boss" rule.
Systems.Priority = { PlanKey = nil, DungeonOutAt = -1e9 }
do
    local P = Systems.Priority
    local function DungeonPlan()
        local Run = Dungeon.Step()
        if Run == false then
            P.DungeonOutAt = os.clock()
            return nil
        end
        return Run
    end
    P.Units = {
        { Key = "Dungeon", Name = "Auto Dungeon", Page = "Personal Dungeon", Toggles = { "AutoDungeon" }, Plan = DungeonPlan,
            Info = "Stands on the dungeon pad and clears every floor" },
        { Key = "Sea", Name = "Auto Sea 2 / 3", Page = "Auto Farm", Toggles = { "AutoSea2", "AutoSea3" }, Plan = Sea.Step,
            Info = "Unlocks and travels to the next sea once your level allows it" },
        { Key = "Items", Name = "Auto Get Items", Page = "Items", Toggles = { "ItemAuto" }, Plan = Items.Step,
            Info = "Gets the items picked in Item Config (swords, styles, race, haki...)" },
        { Key = "Bounty", Name = "Auto Bounty", Page = "PvP", Toggles = { "AutoBounty" }, Plan = function() return Pvp and Pvp.Step() end,
            Info = "Hunts other players for bounty" },
        { Key = "Daily", Name = "Auto Daily Quests", Page = "Quests", Toggles = { "AutoDaily" }, Plan = Daily.Step,
            Info = "Takes the daily kill quests and finishes them" },
        { Key = "Godly", Name = "Auto Godly Tree", Page = "Quests", Toggles = { "AutoGodlyTree" }, Plan = Godly.Step,
            Info = "Collects the Godly Tree blessing" },
        { Key = "Fruit", Name = "Auto Collect Fruit", Page = "Fruits", Toggles = { "AutoCollectFruit", "AutoSortFruit" }, Plan = Fruit.Step,
            Info = "Flies to spawned and dropped fruits and picks them up" },
        { Key = "Upgrade", Name = "Auto Upgrade", Page = "Upgrade", Toggles = { "AutoUpgradeSword", "AutoUpgradeAccessory" },
            Plan = Upgrade.Step, Info = "Upgrades your sword and accessories at the NPC" },
        { Key = "Shop", Name = "Auto Buy", Page = "Shop", Toggles = { "AutoBuyAbilities", "AutoBuySwords", "AutoBuyStyles" },
            Plan = Shop.NpcStep, Info = "Buys the picked abilities, swords and fighting styles" },
        { Key = "Fish", Name = "Auto Fish", Page = "Fishing", Toggles = { "AutoFish" }, Plan = Fish.Step,
            Info = "Goes fishing at the picked spot" },
        { Key = "Material", Name = "Auto Material Farm", Page = "Auto Farm", Toggles = { "AutoMaterialFarm" }, Plan = MaterialFarm.Step,
            Info = "Farms the mobs and bosses that drop the picked materials" },
        { Key = "RaceRoll", Name = "Auto Race Reroll", Page = "Upgrade", Toggles = { "AutoRaceReroll" }, Plan = RaceRoll.Step,
            Info = "Rerolls your race until you get a picked one" },
        { Key = "Kaido", Name = "Auto Summon Kaido", Page = "Auto Boss", Toggles = { "AutoKaido" }, Plan = Kaido.Step, AfterBoss = true,
            Info = "Farms Dragon's Orb, summons Kaido (Dragon) and fights it - bosses above it go first" },
        { Key = "SkullFarm", Name = "Farm Candy (Skull King)", Page = "Halloween", Toggles = { "SkullFarmCandy" }, Plan = SkullFarm.Step, AfterBoss = true,
            Info = "Farms Candy, summons Skull King with 200 and fights it - bosses above it go first" },
    }
    for _, Kind in ipairs(Boss.Kinds) do
        table.insert(P.Units, { Key = "Boss:" .. Kind.Key, Name = Kind.Name, Page = "Auto Boss", Toggles = { Kind.Toggle }, Boss = Kind,
            Info = Kind.Sea and "Fights the picked sea bosses while one is up" or "Fights the picked bosses while one is up" })
    end
    table.insert(P.Units, { Key = "Farm", Name = "Auto Farm Level / Mob", Page = "Auto Farm", Toggles = { "AutoFarmLevel", "AutoFarmMob" },
        Farm = true, Info = "Always has work - nothing below it runs while it is on" })
    P.ByKey = { }
    for _, Unit in ipairs(P.Units) do P.ByKey[Unit.Key] = Unit end
    -- unit names double as Run First dropdown options, so they must stay unique

    -- default = how the hub ran before: plan systems, then bosses (old category order), then farming
    function P.Default()
        local List = { }
        for _, Unit in ipairs(P.Units) do
            if not Unit.Boss and not Unit.Farm and not Unit.AfterBoss then table.insert(List, Unit.Key) end
        end
        local Seen = { }
        for _, Key in ipairs(Config().BossKindOrder or { }) do
            if Boss.ByKey[Key] and not Seen[Key] then Seen[Key] = true table.insert(List, "Boss:" .. Key) end
        end
        for _, Kind in ipairs(Boss.Kinds) do
            if not Seen[Kind.Key] then table.insert(List, "Boss:" .. Kind.Key) end
        end
        for _, Unit in ipairs(P.Units) do
            if Unit.AfterBoss then table.insert(List, Unit.Key) end
        end
        table.insert(List, "Farm")
        return List
    end

    -- saved order (dragged in the Priority window) cleaned up: unknown keys dropped, systems it lacks go in
    -- before Auto Farm (or at the end)
    function P.Keys()
        local Saved = Config().PriorityOrder
        if type(Saved) ~= "table" or #Saved == 0 then return P.Default() end
        local List, Seen = { }, { }
        for _, Key in ipairs(Saved) do
            if P.ByKey[Key] and not Seen[Key] then Seen[Key] = true table.insert(List, Key) end
        end
        for _, Key in ipairs(P.Default()) do
            if not Seen[Key] then
                table.insert(List, table.find(List, "Farm") or #List + 1, Key)
                Seen[Key] = true
            end
        end
        return List
    end

    function P.Save(List)
        Config().PriorityOrder = table.clone(List)
        SaveConfiguration()
    end

    function P.Order()
        local List = { }
        for _, Key in ipairs(P.Keys()) do table.insert(List, P.ByKey[Key]) end
        return List
    end

    function P.Rank(Key)
        return table.find(P.Keys(), Key) or math.huge
    end

    function P.Reset()
        Config().PriorityOrder = { }
        SaveConfiguration()
    end

    function P.On(Unit)
        for _, Key in ipairs(Unit.Toggles) do
            if Config()[Key] then return true end
        end
        return false
    end

    -- Sea.Start loop: plan of the first plan system with work, unless a boss / farm ranked above it has work
    function P.Plan(From)
        From = From or Vector3.zero
        P.PlanKey = nil
        for _, Unit in ipairs(P.Order()) do
            if Unit.Boss then
                if Config()[Unit.Boss.Toggle] and Boss.PickKind(Unit.Boss, From) then return nil end
                local Summon = Boss.SummonPlan(Unit.Boss)
                if Summon then
                    P.PlanKey = Unit.Key
                    return Summon
                end
                -- Sea King is UNLEASHED but only spawns near a player: let Farm.Step fly to its zone (SeaPoint) before
                -- any plan ranked below (Auto Summon Kaido kept farming and the Sea King never came, 2026-12-01)
                if Unit.Boss.Key == "SeaEvent" and Config().AutoSeaEvent then
                    local KingKey = ReplicatedStorage:GetAttribute("Hydra") == true and "HydraSeaKing" or "SeaKing"
                    if Boss.SeaEventWanted()[KingKey] and Boss.SeaSearchPoint() then return nil end
                end
            elseif Unit.Farm then
                if P.On(Unit) then return nil end
            elseif Unit.Plan then
                local Ok, Plan = pcall(Unit.Plan)
                if not Ok then
                    warn("[ValkyrieHub] " .. Unit.Name .. ": " .. tostring(Plan))
                elseif Plan then
                    P.PlanKey = Unit.Key
                    return Plan
                elseif os.clock() - P.DungeonOutAt < 2 and Unit.Key == "Dungeon" then
                    -- Auto Dungeon left the run for a boss (Leave For Boss) - let Farm.Step fight it
                    return nil
                end
            end
        end
        return nil
    end

    -- Farm.Step: boss of the highest ranked category that has one up - stops at Auto Farm while that is on
    -- (Auto Dungeon's Leave For Boss lets bosses past the farm for a moment)
    function P.Boss(From)
        local Leaving = os.clock() - P.DungeonOutAt < 3
        for _, Unit in ipairs(P.Order()) do
            if Unit.Boss then
                if Config()[Unit.Boss.Toggle] then
                    local Model = Boss.PickKind(Unit.Boss, From)
                    if Model then
                        Boss.Current = Unit.Boss
                        return Model
                    end
                end
            elseif Unit.Farm and P.On(Unit) and not Leaving then
                break
            end
        end
        Boss.Current = nil
        return nil
    end

    function P.SetToggle(Key, Value)
        BossUi.SetToggle(Key, Value)
        if Value then pcall(Sea.Start) end
        pcall(Farm.Refresh)
    end

    -- what runs right now (for the Priority page)
    function P.NowKey()
        if not Farm.Running then return nil end
        if Farm.Chest or (Boss.ChestHoldPoint and Boss.ChestHoldPoint()) then return "Chest" end
        if Farm.Plan and P.PlanKey then return P.PlanKey end
        if Boss.Current and Farm.Target then return "Boss:" .. Boss.Current.Key end
        if Config().AutoFarmLevel or Config().AutoFarmMob then return "Farm" end
        return nil
    end

    ---- Priority page (last page of General): button to the drag-and-drop window + the live order ----
    BossUi.PriorityConfig = { Title = "Priority", Subtitle = "Drag to reorder", SideWidth = 150 }
    function BossUi.PriorityConfig.MakeTabs()
        return { { "Order", function(Page) BossUi.BuildPriority(BossUi.PriorityConfig, Page) end } }
    end
    local Page = BossUi.PriorityPage
    local Main = Page:Section({ Name = "Priority", Icon = "list-ordered", Side = 1 })
    Main:Button({ Name = "Open Priority", Callback = function() Popup.Open(BossUi.PriorityConfig) end })
    Main:Button({ Name = "Reset Order", Callback = function()
        P.Reset()
        Library:Notify("Priority", "Order reset to default", 4)
    end })

    local Live = Page:Section({ Name = "Order", Icon = "list", Side = 2 })
    P.NowLabel = Live:Label("Running now: -", false)
    P.ListLabel = Live:Label("-", true)
    task.spawn(function()
        while Alive() do
            pcall(function()
                local Tr = Library.Tr
                local Now = P.NowKey()
                local NowUnit = Now and P.ByKey[Now]
                local NowText = Now == "Chest" and Tr("Opening chest") or (NowUnit and Tr(NowUnit.Name)) or Tr("nothing")
                P.NowLabel:SetText(Tr("Running now") .. ": " .. NowText)
                local Lines = { }
                for Index, Unit in ipairs(P.Order()) do
                    local Mark = Unit.Key == Now and "▶" or (P.On(Unit) and "●" or "○")
                    table.insert(Lines, ("%d. %s %s"):format(Index, Mark, Tr(Unit.Name)))
                end
                P.ListLabel:SetText(table.concat(Lines, "\n"))
            end)
            task.wait(2)
        end
    end)
end

---- Auto travel (user 2026-12-10: "เปิดอะไรแล้วไม่ได้อยู่โลกนั้นก็ย้ายให้เองแบบอัตโนมัติ") ----
-- Walks the Priority order: the first system that is on and tied to a sea decides. It can work in this sea = stay
-- (and hold this sea), else travel to the lowest sea it can work in. A plan system working right now above it keeps
-- us here too, and Auto Farm on stops the walk (nothing below it runs anyway).
Sea.Auto = { Any = { } }
Sea.BossSea = {
    ["Skull King"] = 2, ["SeaKing"] = 2, ["HydraSeaKing"] = 2, ["Ghost Ship"] = 2, ["Tentacle"] = 2,
    ["SeaDragon"] = 3, ["ThirdSeaDragon"] = 3, ["ThirdSeaEldritch Crab"] = 3, ["FuryTentacle"] = 3, ["Depth King"] = 3,
    ["Samurai Soul [Lv. 7500]"] = 3,
}
function Sea.Auto.BossSea(Kind, Name)
    if Kind.Key == "Summon" or Boss.Summons[Name] then return 2 end
    if Kind.Key == "Galleon" then return 3 end
    local Clock = Items.RareClockOf(Name)
    return Sea.BossSea[Name] or Items.SourceSea[Name] or (Clock and Clock.Sea) or nil
end

-- seas one Priority unit can work in: nil = off / not tied to a sea, Sea.Auto.Any = works anywhere
function Sea.Auto.Seas(Unit)
    local P = Systems.Priority
    local Kind = Unit.Boss
    if Kind then
        local Set = { }
        if Kind.Key == "Halloween" and Config().SummonSkullKing then Set[2] = true end
        if Config()[Kind.Toggle] then
            if Kind.Key == "Quest" then return Sea.Auto.Any end
            local List = Config()[Kind.List] or { }
            for _, Name in ipairs(#List > 0 and List or Kind.Names or { }) do
                local Index = Sea.Auto.BossSea(Kind, Name)
                if not Index then return Sea.Auto.Any end
                Set[Index] = true
            end
        end
        return next(Set) and Set or nil
    end
    if Unit.Key == "Kaido" then return Config().AutoKaido and { [2] = true } or nil end
    if Unit.Key == "SkullFarm" then return Config().SkullFarmCandy and { [2] = true } or nil end
    if Unit.Key == "Items" and Config().ItemAuto and Items.TravelSea and os.clock() - (Items.TravelAt or -1e9) < 15 then
        return { [Items.TravelSea] = true }
    end
    if Unit.Plan and Unit.Key ~= "Sea" and P.PlanKey == Unit.Key and Farm.Plan then return Sea.Auto.Any end
    return nil
end

function Sea.Auto.Can(Index)
    if Index == 3 and not Sea.HasThirdSea() then return false end
    return os.clock() - (Sea.Failed[Index] or -1e9) > 300
end

-- sea to travel to + the unit that wants it / nil = stay
function Sea.Auto.Target()
    local P = Systems.Priority
    if not (P and P.Order) or Dungeon.Inside() then return nil end
    local Here = Sea.Current()
    for _, Unit in ipairs(P.Order()) do
        if Unit.Farm then
            if P.On(Unit) then return nil end
        else
            local Seas = Sea.Auto.Seas(Unit)
            if Seas == Sea.Auto.Any or (Seas and Seas[Here]) then
                if Seas ~= Sea.Auto.Any then Sea.AutoHold = { Sea = Here, At = os.clock() } end
                return nil
            end
            if Seas then
                for Index = 1, 3 do
                    if Seas[Index] and Sea.Auto.Can(Index) then
                        Sea.AutoHold = { Sea = Index, At = os.clock() }
                        return Index, Unit
                    end
                end
            end
        end
    end
    return nil
end

task.spawn(function()
    while Alive() do
        local Ok, Index, Unit = pcall(Sea.Auto.Target)
        if not Ok then
            warn("[ValkyrieHub] Auto travel: " .. tostring(Index))
        elseif Index and Sea.Go(Index, 60) then
            Sea.Say(("Traveling to %s for %s"):format(Sea.Names[Index], Library.Tr(Unit.Name)))
        end
        task.wait(3)
    end
end)


---- ============ Fishing Tab ============ ----

local FishPage = Pages.Fishing
local FishSection = FishPage:Section({ Name = "Fishing", Icon = "waves", Side = 1 })
local function PlanToggle(Section, Name, Key, Description, Main)
    return Section:Toggle({ Main = Main, Name = Name, Description = Description, Flag = "KL" .. Key, Default = Config()[Key],
        Callback = function(Value)
            Config()[Key] = Value
            SaveConfiguration()
            if Value then Sea.Start() end
            if Key == "AutoFish" and not Value then
                Fish.Active, Fish.Anchor, Fish.Water = false, nil, nil
                Fish.Unhook()
                Fish.RestoreSecondary()
            end
        end })
end
PlanToggle(FishSection, "Auto Fishing", "AutoFish", "Holds your best rod, casts into the water and wins the catch every time", true)
FishSection:Toggle({ Name = "Use Saved Spot", Description = "Go to the saved spot before casting", Flag = "KLFishUseSpot",
    Default = Config().FishUseSpot, Callback = function(Value)
        Config().FishUseSpot = Value
        SaveConfiguration()
        Fish.Anchor, Fish.Water = nil, nil
    end })
FishSection:Toggle({ Name = "Fish At Whirlpool", Description = "Hover over the Serpent Whirlpool and fish there to call the Serpent",
    Flag = "KLFishWhirlpool", Default = Config().FishWhirlpool, Callback = Setting("FishWhirlpool") })
FishSection:Toggle({ Name = "Auto Upgrade Rod", Description = "Upgrade your rod at the Blacksmith when you have the fish", Flag = "KLFishUpgradeRod",
    Default = Config().FishUpgradeRod, Callback = Setting("FishUpgradeRod") })
FishSection:Slider({ Name = "Hover Height", Flag = "KLFishHoverHeight", Min = 3, Max = 30, Default = Config().FishHoverHeight,
    Callback = Setting("FishHoverHeight") })
FishSection:Button({ Name = "Save This Spot", Callback = function()
    local _, Root = Game.Character()
    if not Root then return end
    local P = Root.Position
    Config().FishSpot = { math.floor(P.X), math.floor(P.Y), math.floor(P.Z) }
    SaveConfiguration()
    Fish.Anchor, Fish.Water = nil, nil
    Library:Notify("Fishing", ("Saved spot %d, %d, %d"):format(P.X, P.Y, P.Z), 4)
end })
FishSection:Button({ Name = "Buy Whirlpool Tracking", Callback = function() task.spawn(Fish.WhirlTracking) end })
FishSection:Label("Crafts a Basic Rod at Mystic Bookkeeper first when you have none", true)

local SellSection = FishPage:Section({ Name = "Auto Sell Fish", Icon = "coins", Side = 2 })
SellSection:Toggle({ Main = true, Name = "Auto Sell Fish", Description = "Sell the picked tiers to Fisher Frank on a timer", Flag = "KLAutoSellFish",
    Default = Config().AutoSellFish, Callback = Setting("AutoSellFish") })
SellSection:Dropdown({ Name = "Tiers To Sell", Flag = "KLFishSellTiers", Multi = true, KeepOrder = true,
    Items = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythical" }, Default = Config().FishSellTiers,
    Callback = function(Value) Config().FishSellTiers = Value SaveConfiguration() end })
SellSection:Slider({ Name = "Sell Every", Flag = "KLFishSellMinutes", Min = 1, Max = 60, Default = Config().FishSellMinutes, Suffix = "m",
    Callback = Setting("FishSellMinutes") })
SellSection:Button({ Name = "Sell Fish Now", Callback = function() Fish.SoldAt = nil Config().AutoSellFish = true Library:Notify("Fishing", "Selling on the next fishing step", 3) end })

---- ============ Shop Tab ============ ----

local ShopPage = Pages.Shop
local DealerSection = ShopPage:Section({ Name = "Material Dealer", Icon = "shopping-cart", Side = 1 })
local function ShopToggle(Section, Name, Key, Description, Main)
    return Section:Toggle({ Main = Main, Name = Name, Description = Description, Flag = "KL" .. Key, Default = Config()[Key],
        Callback = function(Value)
            Config()[Key] = Value
            SaveConfiguration()
            if Value then Shop.Start() end
        end })
end
local function ListSetting(Key) return function(Value) Config()[Key] = Value SaveConfiguration() end end
local function DealerNames()
    local Out = { }
    for Name, Data in pairs(Game.Module("MaterialList") or { }) do
        if type(Data) == "table" and not Data.Fish and Data.Tier then table.insert(Out, Name) end
    end
    table.sort(Out)
    return Out
end
ShopToggle(DealerSection, "Auto Buy Materials", "AutoBuyMaterials", "Buys the picked materials while the dealer has them, from anywhere", true)
DealerSection:Toggle({ Name = "Pay Beli (Common / Uncommon)", Flag = "KLDealerPayBeli", Default = Config().DealerPayBeli, Callback = Setting("DealerPayBeli") })
DealerSection:Toggle({ Name = "Pay Gems (Rare / Epic / Legendary)", Flag = "KLDealerPayGems", Default = Config().DealerPayGems, Callback = Setting("DealerPayGems") })
DealerSection:Dropdown({ Name = "Materials To Buy", Description = "The dealer changes stock every few hours", Flag = "KLDealerList", Multi = true,
    Items = DealerNames(), Default = Config().DealerList, Callback = ListSetting("DealerList") })

local KeySection = ShopPage:Section({ Name = "Keys", Icon = "key", Side = 1 })
ShopToggle(KeySection, "Auto Buy Keys", "AutoBuyKeys")
ShopToggle(KeySection, "Auto Open Keys", "AutoOpenKeys", "Opens ten at a time when there is room, otherwise one")
KeySection:Dropdown({ Name = "Keys To Buy", Description = "Copper 25,000 Beli, Iron 3 gems, Gold 15 gems", Flag = "KLKeyBuyList", Multi = true,
    KeepOrder = true, Items = { "Copper Key", "Iron Key", "Gold Key" }, Default = Config().KeyBuyList, Callback = ListSetting("KeyBuyList") })
KeySection:Dropdown({ Name = "Keys To Open", Flag = "KLKeyOpenList", Multi = true, KeepOrder = true, Items = Shop.KeyNames,
    Default = Config().KeyOpenList, Callback = ListSetting("KeyOpenList") })

local FruitShopSection = ShopPage:Section({ Name = "Fruit Shop", Icon = "apple", Side = 2 })
local FruitNames = { }
for Name in pairs(Game.Module("CollectibleList") or { }) do
    if Name:match("^(%u%l+)%1$") then table.insert(FruitNames, Name) end
end
table.sort(FruitNames)
ShopToggle(FruitShopSection, "Auto Buy Fruit", "AutoBuyFruit", "Buys a picked fruit as soon as the shop stocks it")
FruitShopSection:Dropdown({ Name = "Fruits To Buy", Flag = "KLFruitBuyList", Multi = true, Items = FruitNames, Default = Config().FruitBuyList,
    Callback = ListSetting("FruitBuyList") })
FruitShopSection:Button({ Name = "Show Stock", Callback = function()
    task.spawn(function() Library:Notify("Fruit Shop", table.concat(Shop.FruitStock(), ", "), 10) end)
end })

local TrainerSection = ShopPage:Section({ Name = "Trainers", Icon = "swords", Side = 2 })
PlanToggle(TrainerSection, "Auto Buy Abilities", "AutoBuyAbilities", "Goes to the trainer and buys the missing ones when you have the Beli")
PlanToggle(TrainerSection, "Auto Buy Swords", "AutoBuySwords")
PlanToggle(TrainerSection, "Auto Buy Fighting Styles", "AutoBuyStyles")
TrainerSection:Dropdown({ Name = "Abilities To Buy", Flag = "KLAbilityBuyList", Multi = true, KeepOrder = true, Items = { "Soru", "Buso", "Ken" },
    Default = Config().AbilityBuyList, Callback = ListSetting("AbilityBuyList") })
TrainerSection:Dropdown({ Name = "Swords To Buy", Flag = "KLSwordBuyList", Multi = true, KeepOrder = true,
    Items = { "Katana", "Pipe", "Triple Katana", "Mini Mace", "Bullitus" }, Default = Config().SwordBuyList, Callback = ListSetting("SwordBuyList") })
TrainerSection:Dropdown({ Name = "Fighting Styles To Buy", Flag = "KLStyleBuyList", Multi = true, KeepOrder = true,
    Items = { "Dark Leg", "Cyborg", "Dragon Claw", "Water Style", "Electro" }, Default = Config().StyleBuyList, Callback = ListSetting("StyleBuyList") })

local UpgradeSection = Pages.Upgrade:Section({ Name = "Blacksmith", Icon = "hammer", Side = 1 })
PlanToggle(UpgradeSection, "Auto Upgrade Sword", "AutoUpgradeSword", "Ranks up the sword you hold at the Blacksmith", true)
PlanToggle(UpgradeSection, "Auto Upgrade Accessory", "AutoUpgradeAccessory", "Ranks up the accessory you wear at the Blacksmith", true)
UpgradeSection:Toggle({ Name = "Farm Missing Materials", Description = "Farms the materials the next rank still needs (drops, crafting, dungeon, other seas) until it can rank up",
    Flag = "KLUpgradeFarm", Default = Config().UpgradeFarm, Callback = Setting("UpgradeFarm") })
UpgradeSection:Slider({ Name = "Stop At Rank", Flag = "KLUpgradeStopRank", Min = 1, Max = 10, Default = Config().UpgradeStopRank,
    Callback = Setting("UpgradeStopRank") })

-- dev inject (getgenv().ValkyrieDev = true) เท่านั้น: เปิดตารางระบบให้ dex_exec อ่าน/เทส
if getgenv().ValkyrieDev then
    getgenv().ValkyrieKLDebug = { Move = Move, Reward = Reward, Look = Look, Visual = Visual, Perf = Perf, Privacy = Privacy,
        Server = Server, Esp = Esp, Pvp = Pvp, Items = Items, Boss = Boss, Farm = Farm, Game = Game, Sea = Sea, Library = Library,
        Fish = Fish, Shop = Shop, Upgrade = Upgrade, Extra = Extra, Daily = Daily, Config = Config, Pity = Pity, Aura = Aura, MaterialFarm = MaterialFarm, Fruit = Fruit, SkullFarm = SkullFarm,
            ServerAge = ServerAge, Webhook = Webhook, Systems = Systems, Godly = Godly, RaceRoll = RaceRoll,
            PassiveRoll = PassiveRoll, Dodge = Dodge, Skill = Skill, Dungeon = Dungeon, QueueLoader = QueueLoader }
end

---- ============ Quests / Fruits / Webhook Tabs ============ ----

local B4 = { }
local function B4Toggle(Section, Name, Key, Description, Start, Main)
    return Section:Toggle({ Main = Main, Name = Name, Description = Description, Flag = "KL" .. Key, Default = Config()[Key],
        Callback = function(Value)
            Config()[Key] = Value
            SaveConfiguration()
            if Value and Start then Start() end
        end })
end
local function B4List(Key) return function(Value) Config()[Key] = Value SaveConfiguration() end end

B4.QuestPage = Pages.Quests
B4.Daily = B4.QuestPage:Section({ Name = "Daily Quests", Icon = "calendar", Side = 1 })
B4Toggle(B4.Daily, "Auto Daily Quests", "AutoDaily", "Takes the daily quests from the Daily Quest NPCs in this sea and kills the targets", Sea.Start, true)
B4.DailyNames = { }
for Name, Data in pairs(Game.Module("QuestManager") or { }) do
    if type(Data) == "table" and Data.DailyQuest and Daily.IsKill(Data) then table.insert(B4.DailyNames, Name) end
end
table.sort(B4.DailyNames)
B4.Daily:Dropdown({ Name = "Skip Quests", Flag = "KLDailySkip", Multi = true, Items = B4.DailyNames, Default = Config().DailySkip,
    Callback = B4List("DailySkip") })
B4.Daily:Label("Only kill quests run. Puzzle, delivery and search quests are cancelled and skipped", true)
B4.DailyStatus = B4.Daily:Label("Done today: -", false)

-- Material Farm = one config, two places (user 2026-11-21): a tab of its own inside Item Config (user 2026-11-22: same
-- window, only for farming a material by itself - Auto Get Items gathers what its items need without it) + the Quests
-- page controls. MatSyncing = a handle is being updated from code, so its callback must not write back: the dropdown
-- hands its list back re-sorted and that would lose the farm order
Library:AddLanguage("th", {
    ["Material Farm"] = "ฟาร์มวัตถุดิบ",
    ["Materials"] = "วัตถุดิบ",
    ["Tap to farm separately"] = "แตะรูปเพื่อฟาร์มแยก",
    ["Pick materials in Item Config first"] = "เลือกวัตถุดิบก่อน",
    ["Stop At"] = "หยุดที่",
    ["0 = never stop"] = "0 = ไม่หยุด",
    ["Never stop"] = "ไม่หยุด",
    ["Queue"] = "คิว",
    ["Here"] = "ทะเลนี้",
    ["Have"] = "มี",
    ["Full"] = "ครบแล้ว",
    ["Not in this sea"] = "ไม่มีในทะเลนี้",
})

B4.MatHandles = { List = { }, Goal = { }, On = { } }
function B4.MatSync(Kind, Value, From)
    if B4.MatSyncing then return end
    B4.MatSyncing = true
    for _, Handle in ipairs(B4.MatHandles[Kind]) do
        if Handle ~= From and Handle.setValue then pcall(Handle.setValue, Handle, Value) end
    end
    B4.MatSyncing = false
end

function B4.MatSet(Kind, Key, Value, From)
    Config()[Key] = Value
    SaveConfiguration()
    B4.MatSync(Kind, Value, From)
end

function B4.MatPicks() return Config().MaterialFarmList or { } end

-- a dropdown has no order of its own: keep the order already set, new picks go last
function B4.MatMerge(Value)
    local Out = { }
    for _, Name in ipairs(B4.MatPicks()) do
        if table.find(Value, Name) then table.insert(Out, Name) end
    end
    for _, Name in ipairs(Value) do
        if not table.find(Out, Name) then table.insert(Out, Name) end
    end
    return Out
end

function B4.MatToggle(Section, Flag, Description)
    local Handle
    Handle = Section:Toggle({ Main = true, Name = "Auto Material Farm", Description = Description, Flag = Flag,
        Default = Config().AutoMaterialFarm, Callback = function(Value)
            if B4.MatSyncing then return end
            B4.MatSet("On", "AutoMaterialFarm", Value, Handle)
            if Value then
                if #B4.MatPicks() == 0 then Library:Notify("Valkyrie Hub", "Pick materials in Item Config first", 5) end
                Sea.Start()
            end
        end })
    table.insert(B4.MatHandles.On, Handle)
end

function B4.MatQuestUi(Section)
    local List, Goal
    B4.MatToggle(Section, "KLAutoMaterialFarm", "Candy, Rotten Handle and every other drop work here")
    List = Section:Dropdown({ Name = "Materials", Description = "Farms the mobs and bosses that drop them in this sea",
        Flag = "KLMaterialFarmList", Multi = true, KeepOrder = true, Items = MaterialFarm.Names(),
        Default = Config().MaterialFarmList, Callback = function(Value)
            if B4.MatSyncing then return end
            B4.MatSet("List", "MaterialFarmList", B4.MatMerge(Value), List)
        end })
    Goal = Section:Slider({ Name = "Stop At", Description = "0 = never stop", Flag = "KLMaterialFarmGoal",
        Min = 0, Max = B4.MatMax, Default = Config().MaterialFarmGoal, Callback = function(Value)
            if B4.MatSyncing then return end
            B4.MatSet("Goal", "MaterialFarmGoal", Value, Goal)
        end })
    table.insert(B4.MatHandles.List, List)
    table.insert(B4.MatHandles.Goal, Goal)
end

---- Materials tab of Item Config ----

B4.MatMax = 2000
B4.MatWarn = Color3.fromRGB(250, 204, 21)

-- every living mob name / boss key in one scan (Items.Present rescans per source: 111 ms for the whole list)
function B4.MatLive()
    local Live = { }
    for _, Folder in ipairs(Boss.Folders()) do
        for _, Model in ipairs(Folder:GetChildren()) do
            if Game.MobRoot(Model) then
                Live[Boss.KeyOf(Model)] = true
            end
        end
    end
    return Live
end

-- Here = Items.Obtain can farm it in this server (same sea, or the mob is up right now)
function B4.MatWhere(Sources, Live)
    local Current, Far = Sea.Current(), nil
    for _, Source in ipairs(Sources) do
        if Source.Sea == Current or Live[Items.SourceModel[Source.Mob] or Source.Mob] then
            return { Here = true, Text = ("%s · %s%%"):format(Items.SourceLabel(Source.Mob), tostring(Source.Chance)) }
        end
        Far = Far or Source.Sea
    end
    return { Here = false, Text = Far and Sea.Names[Far] or "Not in this sea" }
end

-- game modules are read here in one go, through ItemUi.Safe (they drop the thread identity CoreGui needs)
function B4.MatEntries()
    local Data, List, Live = Game.Module("MaterialList") or { }, { }, B4.MatLive()
    for _, Name in ipairs(MaterialFarm.Names()) do
        local Info = type(Data[Name]) == "table" and Data[Name] or { }
        local Sources = Items.AllSources(Name)
        table.insert(List, { Name = Name, Image = type(Info.Image) == "string" and Info.Image or nil, Tier = Info.Tier,
            Color = ItemUi.TierColor(Info.Tier), Sources = Sources, Where = B4.MatWhere(Sources, Live) })
    end
    table.sort(List, function(A, B)
        if A.Where.Here ~= B.Where.Here then return A.Where.Here end
        local RankA, RankB = Items.Ranks[A.Tier] or 0, Items.Ranks[B.Tier] or 0
        if RankA ~= RankB then return RankA > RankB end
        return A.Name < B.Name
    end)
    return List
end

function B4.BuildMaterials(State, Page)
    local New, Label, Tr = Ui.New, Ui.Label, Library.Tr
    local List = ItemUi.Safe(B4.MatEntries) or { }
    local FilterKey = "Filter:Material"
    local View = { Filter = Popup.View(FilterKey) or "All", Search = "" }
    local Cards, ByName = { }, { }
    for _, Entry in ipairs(List) do ByName[Entry.Name] = Entry end

    local RenderSwitch = BossUi.Header(Page, "Materials", nil, "AutoMaterialFarm")

    ---- stop at: next to the switch, empty = never stop ----
    local GoalFrame = New("Frame", { Parent = Page, BackgroundColor3 = RX.Raised, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -148, 0, 3), Size = UDim2.new(0, 116, 0, 34) }, { Ui.Round(8), Ui.Border() })
    Label({ Parent = GoalFrame, Text = "Stop At", TextSize = 12, Position = UDim2.new(0, 10, 0, 0), Size = UDim2.new(0, 46, 1, 0) })
    local GoalBox = New("TextBox", {
        Parent = GoalFrame, BackgroundColor3 = RX.Bg, ClearTextOnFocus = false, Text = "", PlaceholderText = Tr("Never stop"),
        PlaceholderColor3 = DC.Muted, TextColor3 = DC.Good, FontFace = DC.Bold, TextSize = 12,
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.new(0, 56, 0, 26),
    }, { Ui.Round(6) })
    local function RenderGoal()
        if GoalBox:IsFocused() then return end
        local Goal = tonumber(Config().MaterialFarmGoal) or 0
        GoalBox.Text = Goal > 0 and tostring(Goal) or ""
    end

    ---- queue: the picks in farm order ----
    local Strip = New("Frame", { Parent = Page, BackgroundColor3 = RX.Raised, Position = UDim2.new(0, 0, 0, 48), Size = UDim2.new(1, -6, 0, 46) }, { Ui.Round(8), Ui.Border() })
    Label({ Parent = Strip, Text = "Queue", FontFace = DC.Bold, TextSize = 12, Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(0, 52, 1, 0) })
    local Chips = New("ScrollingFrame", {
        Parent = Strip, BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.new(0, 66, 0, 0), Size = UDim2.new(1, -72, 1, 0),
        ScrollBarThickness = 2, ScrollBarImageColor3 = DC.Dim, ScrollingDirection = Enum.ScrollingDirection.X,
        AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(),
    }, { New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }) })
    local Empty = Label({ Parent = Strip, Text = "Tap to farm separately", TextSize = 12, TextColor3 = DC.Dim, Position = UDim2.new(0, 66, 0, 0), Size = UDim2.new(1, -78, 1, 0) })

    ---- filter / search / clear ----
    local Bar = New("Frame", { Parent = Page, BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, 102), Size = UDim2.new(1, -6, 0, 30) })
    local FilterBox = New("Frame", { Parent = Bar, BackgroundTransparency = 1, Size = UDim2.new(0, 226, 1, 0) })
    local Search = New("TextBox", {
        Parent = Bar, BackgroundColor3 = RX.Raised, ClearTextOnFocus = false, Text = "", PlaceholderText = Tr("Search"),
        PlaceholderColor3 = DC.Dim, TextColor3 = DC.Text, FontFace = DC.Font, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.new(0, 232, 0, 0), Size = UDim2.new(1, -232 - 84, 1, 0),
    }, { Ui.Round(8), Ui.Border(), New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })
    local Clear = BossUi.Button(Bar, "Clear", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 76, 1, 0) })

    ---- cards ----
    local Top = 140
    local Grid = New("UIGridLayout", { CellSize = UDim2.new(0, 132, 0, 84), CellPadding = UDim2.new(0, 8, 0, 8), SortOrder = Enum.SortOrder.LayoutOrder })
    local Scroll = Ui.Scroller(Page, Grid, Top)
    local NoMatch = Label({ Parent = Page, Text = "Nothing matches", TextSize = 12, TextColor3 = DC.Dim, TextXAlignment = Enum.TextXAlignment.Center, Visible = false, Position = UDim2.new(0, 0, 0, Top + 20), Size = UDim2.new(1, -6, 0, 18) })
    local function Columns()
        local Width = Scroll.AbsoluteSize.X / math.max(State.Scale and State.Scale.Scale or 1, 0.01) - 9
        local Count = math.max(2, math.floor((Width + 8) / 208))
        Grid.CellSize = UDim2.new(1 / Count, -math.ceil(8 * (Count - 1) / Count), 0, 84)
    end
    Scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(Columns)
    local function ToTop()
        Scroll.CanvasPosition = Vector2.zero
        task.delay(0.1, function() Scroll.CanvasPosition = Vector2.zero end)
    end
    task.defer(function()
        Columns()
        ToTop()
    end)

    local Changed, Drawn

    local function Save(Picks)
        B4.MatSet("List", "MaterialFarmList", Picks)
        Changed()
    end

    local function Flip(Name)
        local Picks = table.clone(B4.MatPicks())
        local At = table.find(Picks, Name)
        if At then table.remove(Picks, At) else table.insert(Picks, Name) end
        Save(Picks)
    end

    local function Move(Name, Step)
        local Picks = table.clone(B4.MatPicks())
        local At = table.find(Picks, Name)
        local To = At and math.clamp(At + Step, 1, #Picks)
        if not At or To == At then return end
        Picks[At], Picks[To] = Picks[To], Picks[At]
        Save(Picks)
    end

    -- redrawn only when the picks change, so a chip is never destroyed under the finger by the 1s refresh
    local function RenderChips()
        local Picks = B4.MatPicks()
        local Sign = table.concat(Picks, "|")
        if Drawn == Sign then return end
        Drawn = Sign
        for _, Child in ipairs(Chips:GetChildren()) do
            if Child:IsA("GuiObject") then Child:Destroy() end
        end
        Empty.Visible = #Picks == 0
        for Index, Name in ipairs(Picks) do
            local Chip = New("Frame", { Parent = Chips, LayoutOrder = Index, BackgroundColor3 = RX.Bg, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 0, 32) }, {
                Ui.Round(8), Ui.Border(0.8),
                New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
                New("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5) }),
            })
            local Badge = New("Frame", { Parent = Chip, LayoutOrder = 1, BackgroundColor3 = RX.Text, Size = UDim2.new(0, 20, 0, 20) }, { Ui.Round(10) })
            Label({ Parent = Badge, Text = tostring(Index), FontFace = DC.Bold, TextSize = 11, TextColor3 = RX.Bg, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 1, 0) })
            if ByName[Name] and ByName[Name].Image then
                New("ImageLabel", { Parent = Chip, LayoutOrder = 2, BackgroundTransparency = 1, Image = ByName[Name].Image, ScaleType = Enum.ScaleType.Fit, Size = UDim2.new(0, 24, 0, 24) })
            end
            Label({ Parent = Chip, LayoutOrder = 3, Text = Name, TextSize = 12, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0) })
            for Order, Each in ipairs({ { "‹", -1 }, { "›", 1 }, { "×", 0 } }) do
                local Button = New("TextButton", { Parent = Chip, LayoutOrder = 3 + Order, AutoButtonColor = false, BackgroundColor3 = RX.Raised, Text = Each[1], FontFace = DC.Bold, TextSize = 14, TextColor3 = DC.Muted, Size = UDim2.new(0, 22, 0, 22) }, { Ui.Round(6) })
                Button.MouseEnter:Connect(function() Ui.Tween(Button, { BackgroundColor3 = RX.Lift, TextColor3 = RX.Text }) end)
                Button.MouseLeave:Connect(function() Ui.Tween(Button, { BackgroundColor3 = RX.Raised, TextColor3 = DC.Muted }) end)
                Button.MouseButton1Click:Connect(function()
                    if Each[2] == 0 then Flip(Name) else Move(Name, Each[2]) end
                end)
            end
        end
    end

    local function RenderCards()
        local Have, Picks = Shop.Material(), B4.MatPicks()
        local Goal = tonumber(Config().MaterialFarmGoal) or 0
        local Query, Shown = string.lower(View.Search), 0
        for _, Card in ipairs(Cards) do
            local Entry = Card.Entry
            local At = table.find(Picks, Entry.Name)
            local Visible = (View.Filter == "All" or (View.Filter == "Here" and Entry.Where.Here) or (View.Filter == "Picked" and At ~= nil))
                and (Query == "" or string.find(string.lower(Entry.Name), Query, 1, true) ~= nil)
            Card.Frame.Visible = Visible
            if Visible then
                Shown = Shown + 1
                -- same count as Items.Count, without decoding the stat once per card
                local Count = tonumber(Have[Entry.Name]) or 0
                if Count <= 0 then Count = tonumber(Game.Stat(Entry.Name)) or 0 end
                Card.Render(At, Count, Goal)
            end
        end
        NoMatch.Visible = Shown == 0
    end

    function Changed()
        RenderChips()
        RenderCards()
        RenderGoal()
        if State.SideRender then State.SideRender() end
    end

    GoalBox.FocusLost:Connect(function()
        local Value = GoalBox.Text:match("^%s*$") and 0 or tonumber(GoalBox.Text)
        -- NaN is the only number that is not equal to itself
        if Value and Value == Value then B4.MatSet("Goal", "MaterialFarmGoal", math.clamp(math.floor(Value), 0, B4.MatMax)) end
        Changed()
    end)

    for Index, Entry in ipairs(List) do
        local Card = New("TextButton", { Parent = Scroll, LayoutOrder = Index, AutoButtonColor = false, Text = "", BackgroundColor3 = RX.Raised }, { Ui.Round(10) })
        local Edge = Ui.Border()
        Edge.Parent = Card
        local Portrait = New("Frame", { Parent = Card, BackgroundColor3 = RX.Bg, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.new(0, 64, 0, 64) }, { Ui.Round(8) })
        New("UIStroke", { Parent = Portrait, Color = Entry.Color, Transparency = 0.55, Thickness = 1 })
        ItemUi.Draw(Portrait, Entry)
        Label({ Parent = Card, Text = Entry.Name, FontFace = DC.Bold, TextSize = 12, TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.new(0, 84, 0, 11), Size = UDim2.new(1, -116, 0, 30) })
        local Place = Label({ Parent = Card, Text = "", TextSize = 11, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.new(0, 84, 0, 43), Size = UDim2.new(1, -94, 0, 14) })
        local Status = Label({ Parent = Card, Text = "", TextSize = 11, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.new(0, 84, 1, -24), Size = UDim2.new(1, -94, 0, 18) })
        local Badge = New("Frame", { Parent = Card, BackgroundColor3 = DC.Good, Visible = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.new(0, 20, 0, 20) }, { Ui.Round(10) })
        local Mark = Label({ Parent = Badge, Text = "", FontFace = DC.Bold, TextSize = 11, TextColor3 = RX.Bg, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 1, 0) })
        local Plus = Label({ Parent = Card, Text = "+", FontFace = DC.Bold, TextSize = 16, TextColor3 = DC.Dim, TextXAlignment = Enum.TextXAlignment.Center, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.new(0, 20, 0, 20) })

        -- green edge + number = picked / yellow place = picked but it cannot be farmed in this sea
        local function Render(At, Count, Goal)
            local On, Where = At ~= nil, Entry.Where
            Edge.Color, Edge.Transparency = On and DC.Good or DC.Line, On and 0.25 or 0.92
            Card.BackgroundColor3 = On and RX.Hover or RX.Raised
            Badge.Visible, Plus.Visible = On, not On
            Mark.Text = On and tostring(At) or ""
            Place.Text = Where.Here and Where.Text or Tr(Where.Text)
            Place.TextColor3 = Where.Here and DC.Muted or (On and B4.MatWarn or DC.Dim)
            local Text = Tr("Have") .. " " .. Count
            if On and Goal > 0 then Text = Text .. " / " .. Goal end
            local Full = On and Goal > 0 and Count >= Goal
            Status.Text = Full and ("✓ " .. Tr("Full") .. " · " .. Count) or Text
            Status.TextColor3 = Full and DC.Good or (On and DC.Text or DC.Dim)
        end
        Card.MouseButton1Click:Connect(function() Flip(Entry.Name) end)
        table.insert(Cards, { Entry = Entry, Frame = Card, Render = Render })
    end

    Ui.Segment(FilterBox, nil, { "All", "Here", "Picked" }, 216, {
        Get = function() return View.Filter end,
        Set = function(Value)
            View.Filter = Value
            Popup.View(FilterKey, Value)
            RenderCards()
            ToTop()
        end,
    })
    Search:GetPropertyChangedSignal("Text"):Connect(function()
        View.Search = Search.Text
        RenderCards()
    end)
    Clear.MouseButton1Click:Connect(function() Save({ }) end)
    Page:GetPropertyChangedSignal("Visible"):Connect(function()
        if not Page.Visible then return end
        ToTop()
        Changed()
    end)

    Changed()
    task.spawn(function()
        local Tick = 0
        while Alive() and Page.Parent do
            task.wait(1)
            if State.Gui and State.Gui.Enabled and Page.Visible then
                Tick = Tick + 1
                -- a boss coming up makes its drops farmable here
                if Tick % 10 == 0 then
                    local Live = ItemUi.Safe(B4.MatLive) or { }
                    for _, Entry in ipairs(List) do Entry.Where = ItemUi.Safe(B4.MatWhere, Entry.Sources, Live) or Entry.Where end
                end
                RenderChips()
                RenderCards()
                RenderGoal()
                if RenderSwitch then RenderSwitch() end
            end
        end
    end)
end

-- package icon / dot = its own switch / number = picked
function ItemUi.MaterialTab(State)
    return { "Materials", function(Page) B4.BuildMaterials(State, Page) end,
        function() return Config().AutoMaterialFarm, #B4.MatPicks() end, 10734909540 }
end

B4.Material = Pages.Farm:Section({ Name = "Material Farm", Icon = "package", Side = 2 })
B4.MatQuestUi(B4.Material)

B4.Aura = Pages.Farm:Section({ Name = "Kill Aura", Icon = "target", Side = 2 })
B4Toggle(B4.Aura, "Kill Aura", "KillAura", "Hits the nearest mob in range with your weapon without moving you",
    function() if Systems.KillAura then Systems.KillAura.Start() end end, true)
B4.Aura:Slider({ Name = "Range", Flag = "KLKillAuraRange", Min = 5, Max = 60, Default = Config().KillAuraRange, Suffix = " studs",
    Callback = Setting("KillAuraRange") })

B4.Pity = Pages.Items:Section({ Name = "Pity", Icon = "trophy", Side = 2 })
B4.PityLabel = B4.Pity:Label("Pity: fight something to see it", false)
B4.Pity:Dropdown({ Name = "Check Mob", Flag = "KLPityMob", Items = Pity.Mobs(), Default = Config().PityMob, Callback = Setting("PityMob") })
B4.Pity:Button({ Name = "Show Pity", Callback = function()
    task.spawn(function()
        local Mob = Config().PityMob
        if type(Mob) ~= "string" or Mob == "" then return end
        local Text = Pity.Text(Mob, Pity.Get(Mob))
        B4.PityLabel:SetText(Text)
        Library:Notify("Pity", Text, 10)
    end)
end })
task.spawn(function()
    local Last
    while Alive() do
        local Target = Farm.Target
        local Name = Target and Target.Parent and Target.Name
        if Name and Items.Loot()[Name] and (Name ~= Last or os.clock() - (B4.PityAt or 0) > 15) then
            Last, B4.PityAt = Name, os.clock()
            local Rows = Pity.Get(Name)
            if Rows then B4.PityLabel:SetText(Pity.Text(Name, Rows)) end
        end
        local Done = { }
        for Name in pairs(Daily.Completed()) do table.insert(Done, Name) end
        table.sort(Done)
        B4.DailyStatus:SetText("Done today: " .. (#Done > 0 and table.concat(Done, ", ") or "none"))
        task.wait(3)
    end
end)

B4.FruitPage = Pages.Fruits
B4.Collect = B4.FruitPage:Section({ Name = "Map Fruits", Icon = "apple", Side = 1 })
B4Toggle(B4.Collect, "Auto Collect Fruit", "AutoCollectFruit", "Flies to spawned and dropped fruits and picks them up. They go to storage while it has room", Sea.Start)
B4Toggle(B4.Collect, "Auto Store Fruit", "AutoSortFruit", "Picks up map fruits that still fit in your storage and stores the fruits you hold; a held fruit whose storage is full is dropped (fruits taken out of storage can't be dropped)", Sea.Start)
B4.Collect:Toggle({ Name = "Notify Fruit Spawn", Flag = "KLNotifyFruit", Default = Config().NotifyFruit, Callback = Setting("NotifyFruit") })
B4Toggle(B4.Collect, "Fruit Finder Hop", "FruitFinderHop", "Hops to another server when no fruit is on the map",
    function() if Systems.FruitHop then Systems.FruitHop.Start() end end)

B4.Switch = B4.FruitPage:Section({ Name = "Permanent Fruit", Icon = "refresh-cw", Side = 2 })
B4.Switch:Dropdown({ Name = "Permanent Fruit", Flag = "KLPermanentFruit", Items = Fruit.Permanent(), Default = Config().PermanentFruit,
    Callback = Setting("PermanentFruit") })
B4.Switch:Button({ Name = "Switch To Permanent Fruit", Callback = function()
    local Name = Config().PermanentFruit
    local Remote = Game.Remote("Functions", "dfswitch")
    if type(Name) ~= "string" or Name == "" or not Remote then return end
    if not table.find(Fruit.Permanent(), Name) then Library:Notify("Fruits", "You do not own " .. Name .. " permanently", 5) return end
    task.spawn(function()
        pcall(Remote.InvokeServer, Remote, Name)
        task.wait(1)
        Library:Notify("Fruits", "Fruit: " .. tostring(Game.Stat("DFName")), 5)
    end)
end })
B4.Switch:Label("Your fruit right now: " .. tostring(Game.Stat("DFName")), false)

B4.Godly = B4.QuestPage:Section({ Name = "Godly Tree", Icon = "tree-pine", Side = 2 })
B4Toggle(B4.Godly, "Auto Godly Tree", "AutoGodlyTree", "When the tree spawns at night, flies to it and takes the blessing (unlocks passives)", Sea.Start)

B4.Race = Pages.Upgrade:Section({ Name = "Race Reroll", Icon = "refresh-cw", Side = 1 })
B4Toggle(B4.Race, "Auto Race Reroll", "AutoRaceReroll", "Rerolls at Hector until you get a picked race", Sea.Start, true)
B4.Race:Toggle({ Name = "Pay Gems (35 each)", Flag = "KLRaceRerollPayGems", Default = Config().RaceRerollPayGems, Callback = Setting("RaceRerollPayGems") })
B4.Race:Dropdown({ Name = "Stop At Race", Flag = "KLRaceWant", Multi = true, Items = RaceRoll.Names, Default = Config().RaceWant,
    Callback = B4List("RaceWant") })
B4.RaceLabel = B4.Race:Label("Race: " .. tostring(RaceRoll.Current()), false)

B4.Passive = Pages.Upgrade:Section({ Name = "Passive Reroll", Icon = "gem", Side = 1 })
B4Toggle(B4.Passive, "Auto Passive Reroll", "AutoPassiveReroll", "Uses one book per roll until a picked passive shows up",
    function() if Systems.PassiveRoll then Systems.PassiveRoll.Start() end end, true)
B4.Passive:Dropdown({ Name = "Book", Flag = "KLPassiveBook", Items = PassiveRoll.Books(), Default = Config().PassiveBook, Callback = Setting("PassiveBook") })
B4.Passive:Dropdown({ Name = "Stop At Passive", Flag = "KLPassiveWant", Multi = true, Items = PassiveRoll.Names(), Default = Config().PassiveWant,
    Callback = B4List("PassiveWant") })
task.spawn(function()
    while Alive() do
        B4.RaceLabel:SetText("Race: " .. tostring(RaceRoll.Current()))
        task.wait(5)
    end
end)

B4.HookPage = Pages.Webhook
B4.Hook = B4.HookPage:Section({ Name = "Discord Webhook", Icon = "bell", Side = 1 })
B4.Hook:Textbox({ Name = "Webhook URL", Placeholder = "https://discord.com/api/webhooks/...", Default = Config().WebhookUrl,
    Flag = "KLWebhookUrl", Callback = Setting("WebhookUrl") })
B4.Hook:Button({ Name = "Send Test", Callback = function()
    if not Webhook.Valid(Config().WebhookUrl) then Library:Notify("Webhook", "Paste a Discord webhook URL first", 5) return end
    Webhook.Send("Test", "Valkyrie Hub", "Webhook works", nil, true)
    Library:Notify("Webhook", "Test sent", 3)
end })
B4.Events = B4.HookPage:Section({ Name = "Send When", Icon = "bell", Side = 2 })
for _, Each in ipairs({
    { "Fruit Spawns", "WebhookFruit" }, { "Boss Spawns", "WebhookBoss" }, { "Chest Opened / Not Opened", "WebhookChest" },
    { "Daily Quest Done", "WebhookDaily" }, { "Level Up", "WebhookLevel" },
}) do
    B4.Events:Toggle({ Name = Each[1], Flag = "KL" .. Each[2], Default = Config()[Each[2]], Callback = Setting(Each[2]) })
end
B4.Events:Toggle({ Name = "In-Game Boss Spawn Alert", Description = "Pops a notice when any boss, sea event or Halloween boss spawns",
    Flag = "KLNotifyBoss", Default = Config().NotifyBoss, Callback = Setting("NotifyBoss") })

B4.Age = ServerPage:Section({ Name = "Server Age", Icon = "clock", Side = 2 })
B4.AgeLabel = B4.Age:Label("This server: " .. ServerAge.Text(ServerAge.Minutes()), false)
B4Toggle(B4.Age, "Hop Until Age Matches", "ServerAgeHop", "Goes straight to a server of that age",
    function() if Systems.ServerAge then Systems.ServerAge.Start() end end)
B4.Age:Dropdown({ Name = "Want Server", Flag = "KLServerAgeMode", Items = { "Younger Than", "Older Than" }, KeepOrder = true,
    Default = Config().ServerAgeMode, Callback = Setting("ServerAgeMode") })
B4.Age:Slider({ Name = "Age", Flag = "KLServerAgeLimit", Min = 5, Max = 720, Default = Config().ServerAgeLimit, Suffix = "m",
    Callback = Setting("ServerAgeLimit") })
task.spawn(function()
    while Alive() do
        B4.AgeLabel:SetText("This server: " .. ServerAge.Text(ServerAge.Minutes()))
        task.wait(30)
    end
end)

---- ============ Website ============ ----
-- valkyriehub.net dashboard (same flow as Anime Adventures): POST /api/kaitan/report every 15 s with state.Legacy
-- (what runs now, the priority queue, balances, loot per day, the whole bag) + ControlsJson = every toggle / slider /
-- dropdown / button of the hub, changed from the web through /api/kaitan/control commands.
-- Loot per day = positive diffs of the bag between two snapshots (swords, accessories, fruits, materials,
-- collectibles) + Beli / Gems / levels / bounty earned, kept 7 days in Valkyrie Hub/KingLegacy/Web_<name>.json.
do
local WebsitePage = Pages.Website
local Site = {
    Url = "https://www.valkyriehub.net/api/kaitan/report",
    Page = "https://www.valkyriehub.net/account/kaitan?mode=manual&game=king-legacy",
    Control = "https://www.valkyriehub.net/api/kaitan/control",
    Http = request or http_request or (syn and syn.request) or (http and http.request),
    File = FolderSettings .. "/Web_" .. LocalPlayer.Name .. ".json",
    StartedAt = os.clock(), PostAt = 0, Quiet = 0, Text = "Waiting...",
    Done = { }, Acks = { }, FastUntil = 0, PollAt = 0, FlagAt = { }, StaticFor = 10,
}

function Site.Key()
    if Site.CachedKey then return Site.CachedKey end
    for _, Name in ipairs({ "ValkyrieKey", "LicenseKey", "License", "Key" }) do
        local Value = getgenv()[Name]
        if type(Value) == "string" and Value ~= "" then
            Site.CachedKey = Value:gsub("%s", "")
            return Site.CachedKey
        end
    end
    local Ok, Value = pcall(function() return isfile("Valkyrie Hub/MyKey/key.txt") and readfile("Valkyrie Hub/MyKey/key.txt") end)
    if Ok and type(Value) == "string" and Value ~= "" then
        Site.CachedKey = Value:gsub("%s", "")
        return Site.CachedKey
    end
end

function Site.Executor()
    local Ok, Name, Version = pcall(function() return identifyexecutor() end)
    if not Ok or type(Name) ~= "string" then return "unknown" end
    return type(Version) == "string" and Version ~= "" and (Name .. " " .. Version) or Name
end

function Site.Json(Name)
    local Ok, Data = pcall(function() return HttpService:JSONDecode(tostring(Game.Stat(Name) or "")) end)
    return Ok and type(Data) == "table" and Data or { }
end

function Site.Stats()
    local Leader = LocalPlayer:FindFirstChild("leaderstats")
    local Bounty = Leader and Leader:FindFirstChild("Bounty")
    return {
        Beli = tonumber(Game.Stat("beli")) or 0, Gems = tonumber(Game.Stat("Gem")) or 0,
        Level = tonumber(Game.Stat("lvl")) or 0, Exp = tonumber(Game.Stat("exp")) or 0, Need = tonumber(Game.Stat("expneed")) or 0,
        Bounty = Bounty and tonumber(Bounty.Value) or 0,
    }
end

-- whole bag: rows for the page + counts by "Category|id" for the loot diff
function Site.Bag()
    local Rows, Counts = { }, { }
    local function Info(List, Id)
        local Entry = List and List[Id]
        return type(Entry) == "table" and Entry or { }
    end
    local function Add(Category, Id, Name, Count, Tier, Extra)
        Count = tonumber(Count) or 0
        if Count <= 0 then return end
        local Key = Category .. "|" .. Id
        if Counts[Key] then
            Counts[Key] = Counts[Key] + Count
            for _, Row in ipairs(Rows) do
                if Row.cat == Category and Row.id == Id then Row.count = Row.count + Count break end
            end
            return
        end
        Counts[Key] = Count
        local Row = { cat = Category, id = Id, name = Name or Id, count = Count, tier = Tier and tostring(Tier) or nil }
        for K, V in pairs(Extra or { }) do Row[K] = V end
        table.insert(Rows, Row)
    end
    local Swords, Accessories = Game.Module("SwordList"), Game.Module("AccessoriesList")
    local Materials, Collectibles = Game.Module("MaterialList"), Game.Module("CollectibleList")
    local Upgrades, Enchants = Site.Json("UpgradeData"), Site.Json("EnchantWeapon")
    local SwordName, Accessory = tostring(Game.Stat("SwordName") or ""), tostring(Game.Stat("Accessory") or "")
    for _, Value in ipairs((LocalPlayer:FindFirstChild("Inventory") or Instance.new("Folder")):GetChildren()) do
        Add("Sword", Value.Name, Value.Name, 1, Info(Swords, Value.Name).Tier, {
            equipped = Value.Name == SwordName or nil, upgrade = tonumber(Upgrades[Value.Name]),
            enchant = type(Enchants[Value.Name]) == "string" and Enchants[Value.Name] or nil,
        })
    end
    for _, Value in ipairs((LocalPlayer:FindFirstChild("Accessories") or Instance.new("Folder")):GetChildren()) do
        Add("Accessory", Value.Name, Value.Name, 1, Info(Accessories, Value.Name).Tier, { equipped = Value.Name == Accessory or nil })
    end
    local Tiers = { }
    for Tier, List in pairs(Game.Module("DFTier") or { }) do
        for _, Name in ipairs(type(List) == "table" and List or { }) do Tiers[Name] = Tier end
    end
    local Eaten = Fruit.Key(Game.Stat("DFName") or "")
    for Id, Count in pairs(Site.Json("FruitStore")) do Add("Fruit", tostring(Id), Fruit.Display(Id), Count, Tiers[Id], { stored = true }) end
    local Character = LocalPlayer.Character
    for _, Holder in ipairs({ LocalPlayer:FindFirstChild("Backpack"), Character }) do
        for _, Tool in ipairs(Holder and Holder:GetChildren() or { }) do
            if Tool:IsA("Tool") and Tool.Name:find("Fruit$") then Add("Fruit", Tool.Name, Fruit.Display(Tool.Name), 1, Tiers[Tool.Name]) end
        end
    end
    for Id, Count in pairs(Site.Json("Material")) do
        local Entry = Info(Materials, Id)
        Add(Entry.Fish and "Fish" or "Material", tostring(Id), tostring(Id), Count, Entry.Tier)
    end
    for Id, Count in pairs(Site.Json("Collectible")) do
        local Entry = Info(Collectibles, Id)
        Add("Collectible", tostring(Id), type(Entry.Name) == "string" and Entry.Name or tostring(Id), Count, Entry.Tier)
    end
    return Rows, Counts, Eaten ~= "" and Eaten ~= "None" and Eaten or nil
end

---- session file: base balances + loot per day ----
function Site.Today() return os.date("%Y-%m-%d") end

function Site.LoadSession()
    local Ok, Data = pcall(function() return HttpService:JSONDecode(readfile(Site.File)) end)
    Data = Ok and type(Data) == "table" and Data or { }
    if type(Data.Days) ~= "table" then Data.Days = { } end
    -- the last bag survives a hop / rejoin only if it is fresh, or play without the hub would count as loot
    if not (tonumber(Data.Seen) and os.time() - Data.Seen < 600) then Data.Last, Data.LastStats = nil, nil end
    if not (tonumber(Data.Seen) and os.time() - Data.Seen < 86400 and type(Data.Base) == "table") then
        Data.Start, Data.Base = os.time(), nil
    end
    Site.Session = Data
end

function Site.SaveSession()
    Site.Session.Seen = os.time()
    pcall(function()
        if makefolder and not isfolder(FolderSettings) then makefolder(FolderSettings) end
        writefile(Site.File, HttpService:JSONEncode(Site.Session))
    end)
end

function Site.Day()
    local Days, Key = Site.Session.Days, Site.Today()
    if type(Days[Key]) ~= "table" then
        Days[Key] = { items = { }, beli = 0, gems = 0, levels = 0, bounty = 0, chests = 0 }
        local Keys = { }
        for Name in pairs(Days) do table.insert(Keys, Name) end
        table.sort(Keys)
        for Index = 1, #Keys - 7 do Days[Keys[Index]] = nil end
    end
    return Days[Key]
end

function Site.Track(Counts, Stats)
    local Session = Site.Session
    if Stats.Level <= 0 then return end
    if type(Session.Base) ~= "table" then Session.Base = Stats end
    local Last, Before = Session.Last, Session.LastStats
    Session.Last, Session.LastStats = Counts, Stats
    if type(Last) ~= "table" or type(Before) ~= "table" then return end
    local Day = Site.Day()
    for Key, Count in pairs(Counts) do
        local Gain = Count - (tonumber(Last[Key]) or 0)
        if Gain > 0 then Day.items[Key] = (Day.items[Key] or 0) + Gain end
    end
    Day.beli = Day.beli + math.max(Stats.Beli - (tonumber(Before.Beli) or Stats.Beli), 0)
    Day.gems = Day.gems + math.max(Stats.Gems - (tonumber(Before.Gems) or Stats.Gems), 0)
    Day.levels = Day.levels + math.max(Stats.Level - (tonumber(Before.Level) or Stats.Level), 0)
    Day.bounty = Day.bounty + math.max(Stats.Bounty - (tonumber(Before.Bounty) or Stats.Bounty), 0)
end

do
    local Old = Boss.ChestResult
    Boss.ChestResult = function(Model, Opened, Reason)
        local Already = Opened and Boss.ChestOpened[Model]
        Old(Model, Opened, Reason)
        if Opened and not Already and Site.Session then
            local Day = Site.Day()
            Day.chests = (Day.chests or 0) + 1
        end
    end
end

---- what the hub does right now ----
-- Auto Get Items on the web (user 2026-12-07): the item itself (not "Auto Get Items"), its line, what it still lacks
-- (parts have/need from Items.Need, quest step x/y, items it needs first) and the other picks waiting behind it
function Site.ItemNow()
    local Item = Items.Current
    if not (Item and Config().ItemAuto and Items.On(Item)) then return nil end
    local Rows = { }
    for Index, Row in ipairs(Item.Rows or { }) do
        if Index > 12 then break end
        table.insert(Rows, { name = Row.name, have = Row.have, need = Row.need })
    end
    local Status = Items.Said[Item.Key]
    -- steps that only say "Name 3/10" in their text (no Items.Need call) still get a row
    if #Rows == 0 and type(Status) == "string" then
        for Name, Have, Need in Status:gmatch("([%a][%w%s'%.%-]-)%s+(%d+)/(%d+)") do
            if #Rows < 12 then table.insert(Rows, { name = (Name:gsub("^.*: ", "")), have = tonumber(Have), need = tonumber(Need) }) end
        end
    end
    local Missing = { }
    local Ok, List = pcall(Items.Missing, Item)
    for _, Each in ipairs(Ok and List or { }) do
        if #Missing < 8 then table.insert(Missing, { name = tostring(Each.Name), auto = Each.Item ~= nil }) end
    end
    local Next = { }
    for _, Key in ipairs(Items.Picks()) do
        local Other = Items.ByKey[Key]
        if Other and Other ~= Item and #Next < 8 then table.insert(Next, Other.Name) end
    end
    local Out = {
        name = Item.Name, group = Item.Group, status = Status, step = Item.StepText,
        needs = Rows, missing = Missing, next = Next,
    }
    if Item.Finder and (Item.Kind == "Sword" or Item.Kind == "Accessory") then
        Out.art = { cat = Item.Kind, id = Item.Key:match("^%a+:(.+)$") }
    end
    return Out
end

function Site.Now()
    local P = Systems.Priority
    local Key = P and P.NowKey and P.NowKey()
    local Unit = Key and P.ByKey[Key]
    local Out = {
        key = Key, running = Farm.Running == true,
        name = Key == "Chest" and "Opening chest" or (Unit and Unit.Name) or (Farm.Running and "Waiting" or "Nothing on"),
        info = Unit and Unit.Info or nil, page = Unit and Unit.Page or nil,
    }
    if Key == "Items" or (Key == nil and Items.AnyOn()) then
        local Ok, Item = pcall(Site.ItemNow)
        if Ok and Item then
            Item.idle = Key == nil or nil
            Out.item, Out.name, Out.info = Item, Item.name, nil
        elseif not Ok then
            warn("[ValkyrieHub] Site item: " .. tostring(Item))
        end
    end
    local Target = Farm.Target
    if typeof(Target) == "Instance" and Target.Parent then
        Out.target = Boss.Display(Target.Name)
        local Humanoid = Target:FindFirstChildOfClass("Humanoid")
        if Humanoid and Humanoid.MaxHealth > 0 then Out.hp = math.floor(Humanoid.Health / Humanoid.MaxHealth * 100) end
    end
    local Quest = LocalPlayer:FindFirstChild("CurrentQuest")
    if Quest and Quest.Value ~= "" then
        local Entry = (Game.Module("QuestManager") or { })[Quest.Value]
        local Progress = LocalPlayer:FindFirstChild("QuestProgress")
        Out.quest = Quest.Value
        Out.questDone = Progress and tonumber(Progress.Value) or 0
        Out.questNeed = type(Entry) == "table" and tonumber(Entry.Ammount) or 0
        Out.questMob = type(Entry) == "table" and Entry.Mob and tostring(Entry.Mob) or nil
    end
    local Queue = { }
    if P and P.Order then
        for _, Each in ipairs(P.Order()) do
            local On = P.On(Each)
            if On or Each.Key == Key then table.insert(Queue, { name = Each.Name, on = On, now = Each.Key == Key or nil }) end
        end
    end
    Out.queue = Queue
    return Out
end

function Site.Player(Stats, Eaten)
    local Race = Site.Json("RaceTbl")
    local Leveling = LocalPlayer:FindFirstChild("Leveling")
    local function Flag(Name)
        local Value = Leveling and Leveling:FindFirstChild(Name)
        return Value and Value.Value == true or false
    end
    return {
        level = Stats.Level, exp = Stats.Exp, need = Stats.Need, sea = Sea.Current(), seaName = Sea.Names[Sea.Current()],
        race = Race.Race and (tostring(Race.Race) .. (Items.Flag("IsRaceV3Client") and " V3" or Items.Flag("IsRaceV2Client") and " V2" or " V1")) or nil, fruit = Eaten and Fruit.Display(Eaten) or nil, fruitId = Eaten,
        style = tostring(Game.Stat("FightingStyle") or ""), sword = tostring(Game.Stat("SwordName") or ""),
        accessory = tostring(Game.Stat("Accessory") or ""), title = tostring(Game.Stat("Title") or ""),
        crew = Config().Incognito and "" or tostring(Game.Stat("Crew") or ""),
        stats = { melee = tonumber(Game.Stat("Melee")) or 0, defense = tonumber(Game.Stat("Defense")) or 0,
            sword = tonumber(Game.Stat("sword")) or 0, fruit = tonumber(Game.Stat("DF")) or 0, points = tonumber(Game.Stat("Points")) or 0 },
        pvp = Game.Stat("PVP") == true, armament = Flag("Armament"), conqueror = Flag("Conqueror"),
    }
end

function Site.Payload()
    local Stats = Site.Stats()
    local Bag, Counts, Eaten = Site.Bag()
    Site.Track(Counts, Stats)
    local Session = Site.Session
    local Base = type(Session.Base) == "table" and Session.Base or Stats
    local Currencies = { }
    for _, Each in ipairs({ { "Beli", "Beli" }, { "Gems", "Gems" }, { "Bounty", "Bounty" }, { "Level", "Level" } }) do
        table.insert(Currencies, { icon = Each[1], label = Each[2], value = Stats[Each[1]], delta = Stats[Each[1]] - (tonumber(Base[Each[1]]) or Stats[Each[1]]) })
    end
    local Names = { }
    for _, Row in ipairs(Bag) do Names[Row.cat .. "|" .. Row.id] = Row end
    local Days = { }
    for Date, Day in pairs(Session.Days) do
        local Items = { }
        for Key, Count in pairs(Day.items or { }) do
            local Category, Id = Key:match("^(%w+)|(.+)$")
            local Row = Names[Key]
            if Category then table.insert(Items, { cat = Category, id = Id, name = Row and Row.name or Id, tier = Row and Row.tier or nil, count = Count }) end
        end
        table.sort(Items, function(A, B) return A.count > B.count end)
        while #Items > 80 do table.remove(Items) end
        table.insert(Days, { date = Date, items = Items, beli = Day.beli or 0, gems = Day.gems or 0, levels = Day.levels or 0, bounty = Day.bounty or 0, chests = Day.chests or 0 })
    end
    table.sort(Days, function(A, B) return A.date > B.date end)
    local Now = Site.Now()
    local Player = Site.Player(Stats, Eaten)
    local Comma = function(Value) return tostring(math.floor(Value)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "") end
    local Hidden = Config().Incognito and "Valkyrie Hub" or nil
    local Action = Now.name .. (Now.target and (" - " .. Now.target) or "")
    return {
        mode = "manual",
        userId = LocalPlayer.UserId,
        name = Hidden or LocalPlayer.Name,
        displayName = Hidden or LocalPlayer.DisplayName,
        hideName = Config().Incognito or nil,
        placeId = game.PlaceId,
        jobId = game.JobId,
        players = #Players:GetPlayers(),
        uptime = math.floor(os.clock() - Site.StartedAt),
        phase = Player.seaName or "King Legacy",
        action = Action,
        executor = Site.Executor(),
        progress = 0,
        parts = { },
        state = {
            Game = "King Legacy",
            Stats = {
                { label = "Level", value = Comma(Stats.Level), hint = Player.seaName },
                { label = "Beli", value = Comma(Stats.Beli), hint = Comma(Stats.Gems) .. " gems", icon = "Beli" },
                { label = "Now", value = Now.name, hint = Now.target },
                { label = "Bounty", value = Comma(Stats.Bounty), hint = "" },
            },
            Legacy = {
                now = Now, player = Player, currencies = Currencies, days = Days, bag = Bag,
                session = { runtime = math.max(os.time() - (tonumber(Session.Start) or os.time()), 0) },
            },
        },
    }
end

---- web controls (same as Anime Adventures) ----
function Site.ControlRow(Item)
    local Value = Library.Flags[Item.Flag]
    if Item.Get then Value = Item.Get() end
    local Out = { flag = Item.Flag, kind = Item.Kind, name = Library.Tr(Item.Name), desc = Item.Description and Library.Tr(Item.Description) or nil,
        details = Item.Details, ordered = Item.Ordered or nil, keep = Item.Keep or nil }
    if Item.Kind == "toggle" then
        Out.value = Value == true
    elseif Item.Kind == "slider" then
        Out.value, Out.min, Out.max, Out.step, Out.suffix = tonumber(Value) or Item.Min, Item.Min, Item.Max, Item.Step, Item.Suffix
    elseif Item.Kind == "dropdown" then
        Out.options, Out.multi = { }, Item.Multi
        for _, Option in ipairs(Item.Options or { }) do table.insert(Out.options, tostring(Option)) end
        if Item.Multi then
            Out.value = { }
            for _, Option in ipairs(type(Value) == "table" and Value or { }) do table.insert(Out.value, tostring(Option)) end
        else
            Out.value = Value ~= nil and tostring(Value) or ""
        end
    elseif Item.Kind == "textbox" then
        Out.value, Out.placeholder, Out.maxLength = tostring(Value or ""), Item.Placeholder, Item.MaxLength
    elseif Item.Kind == "button" then
        Out.popup = Site.PopupButtons[Item.Name]
    end
    return Out
end

---- the hub's separate windows on the web: Boss / Sea Event / Halloween / Items (+ Materials) / Priority ----
-- each window = tabs -> sections -> the same control rows; picks are ordered lists (dropdown Multi + Ordered, the order
-- of the value is the order the hub works in), Priority keeps every unit (Keep). Values go through Site.Extras.
Site.Extras = { }
Site.PopupButtons = { ["Boss Config"] = "boss", ["Sea Config"] = "sea", ["Halloween Config"] = "halloween", ["Item Config"] = "items", ["Open Priority"] = "priority" }

-- a window open in game is rebuilt so it shows what the web changed
function Site.Reopen(State)
    if not State then return end
    local Shown, Tab = State.Gui and State.Gui.Enabled, State.Tab
    if State.Gui then Popup.Destroy(State) end
    if Shown then Popup.Open(State, Tab) end
end

function Site.Extra(Item)
    Site.Extras[Item.Flag] = Item
    return Item
end

function Site.Box(Name, List)
    local Rows = { }
    for _, Item in pairs(List) do
        if type(Item) == "table" then table.insert(Rows, Site.ControlRow(Item)) end
    end
    return { name = Library.Tr(Name), side = 1, items = Rows }
end

function Site.BossTab(State, Key)
    local Kind = Boss.ByKey[Key]
    if not Kind then return nil end
    local Names, Live, Details = Boss.KindNames(Kind), BossUi.Status(), { }
    for _, Name in ipairs(Names) do
        local Level, Summon = Game.MobLevel(Name), Boss.Summons[Name]
        local Sub = Live[Name] and ("Alive " .. Live[Name] .. "%")
            or (Summon and (Summon.Material .. " x" .. Boss.MaterialCount(Summon.Material)))
            or (Name == "Skull King" and BossUi.CandyText())
            or (Level > 0 and ("Lv. " .. Level)) or nil
        Details[Name] = { name = Boss.Display(Name), sub = Sub }
    end
    local Pick = Site.Extra({ Flag = "KLWinBoss" .. Key, Kind = "dropdown", Multi = true, Ordered = true, Name = "Bosses (in order)",
        Description = "Nothing picked = fight every boss in this category", Options = Names, Details = Details,
        Get = function() return table.clone(Config()[Kind.List] or { }) end,
        Set = function(Value)
            Config()[Kind.List] = Value
            SaveConfiguration()
            if Kind.Key == "Halloween" and BossUi.Halloween then pcall(BossUi.Halloween.Sync) end
            pcall(Farm.Refresh)
            Site.Reopen(State)
        end })
    local Controls = { Library.ControlIndex["KL" .. Kind.Toggle], Pick }
    if Kind.Key == "Halloween" then Controls = { Library.ControlIndex.KLHalloweenSkull, Library.ControlIndex.KLHalloweenJack, Pick } end
    return { name = Library.Tr(Kind.Name), sections = { Site.Box(Kind.Name, Controls) } }
end

function Site.BossRules()
    local Tie = Site.Extra({ Flag = "KLWinBossTie", Kind = "dropdown", Name = "When Equal",
        Description = "Several bosses of the same pick are up - which one goes first", Options = { "Most HP", "Least HP", "Nearest" },
        Get = function() return Config().BossTieRule or "Most HP" end,
        Set = function(Value)
            Config().BossTieRule = Value
            SaveConfiguration()
            Site.Reopen(BossConfig)
        end })
    return { name = Library.Tr("Rules"), sections = { Site.Box("Rules", { Tie }) } }
end

function Site.ItemTab(Group)
    local Options, Details, InGroup = { }, { }, { }
    for _, Item in ipairs(ItemUi.List(Group.Key)) do
        table.insert(Options, Item.Key)
        InGroup[Item.Key] = true
        local Tier = Item.Tier or (Item.Art and Items.TierOf(Item.Art))
        local Art = (Group.Key == "Sword" or Group.Key == "Accessory") and (Group.Key .. "|" .. tostring(Item.Art or Item.Name)) or nil
        Details[Item.Key] = { name = Item.Name, rarity = Tier and tostring(Tier) or nil,
            sub = ItemUi.Safe(Item.Owned) and "Owned" or tostring(Item.Source or "Quest"), art = Art }
    end
    local Pick = Site.Extra({ Flag = "KLWinItems" .. Group.Key, Kind = "dropdown", Multi = true, Ordered = true, Name = "Get (in order)",
        Description = Group.Hint, Options = Options, Details = Details,
        Get = function()
            local Out = { }
            for _, Key in ipairs(Items.Picks()) do
                if InGroup[Key] then table.insert(Out, Key) end
            end
            return Out
        end,
        -- picks of the other tabs keep their places; this tab's slots take the new order, new picks go last
        Set = function(Value)
            local Picks = Items.Picks()
            for Index = #Picks, 1, -1 do
                if InGroup[Picks[Index]] and not table.find(Value, Picks[Index]) then table.remove(Picks, Index) end
            end
            local Slots, Kept = { }, { }
            for Index, Key in ipairs(Picks) do
                if InGroup[Key] then table.insert(Slots, Index) end
            end
            for _, Key in ipairs(Value) do
                if table.find(Picks, Key) then table.insert(Kept, Key) end
            end
            for Number, Index in ipairs(Slots) do Picks[Index] = Kept[Number] end
            for _, Key in ipairs(Value) do
                local Item = Items.ByKey[Key]
                if Item and not table.find(Picks, Key) and not ItemUi.Safe(Item.Owned) then
                    table.insert(Picks, Key)
                    Items.Said[Key] = nil
                end
            end
            SaveConfiguration()
            if Config().ItemAuto then pcall(Sea.Start) end
            Site.Reopen(ItemConfig)
        end })
    return { name = Library.Tr(Group.Name), sections = { Site.Box(Group.Name, { Library.ControlIndex.KLItemAuto, Pick }) } }
end

function Site.MaterialTab()
    local Options, Details = { }, { }
    for _, Entry in ipairs(ItemUi.Safe(B4.MatEntries) or { }) do
        table.insert(Options, Entry.Name)
        Details[Entry.Name] = { name = Entry.Name, rarity = Entry.Tier and tostring(Entry.Tier) or nil, art = "Material|" .. Entry.Name,
            sub = ("x%d · %s"):format(Boss.MaterialCount(Entry.Name), tostring(Entry.Where and Entry.Where.Text or "")) }
    end
    local Pick = Site.Extra({ Flag = "KLWinMaterials", Kind = "dropdown", Multi = true, Ordered = true, Name = "Farm (in order)",
        Description = "Farms the mobs and bosses that drop them", Options = Options, Details = Details,
        Get = function() return table.clone(B4.MatPicks()) end,
        Set = function(Value)
            B4.MatSet("List", "MaterialFarmList", Value, nil)
            Site.Reopen(ItemConfig)
        end })
    local Index = Library.ControlIndex
    return { name = Library.Tr("Materials"), sections = { Site.Box("Materials", { Index.KLAutoMaterialFarm, Index.KLMaterialFarmGoal, Pick }) } }
end

function Site.PriorityTab()
    local P = Systems.Priority
    local Now, Details = P.NowKey(), { }
    for _, Key in ipairs(P.Keys()) do
        local Unit = P.ByKey[Key]
        local Sub = not P.On(Unit) and "Off" or Key == Now and "RUNNING"
            or (Unit.Boss and (#Boss.Alive(Unit.Boss) .. " alive")) or "On"
        Details[Key] = { name = Unit.Name, sub = Sub }
    end
    local Order = Site.Extra({ Flag = "KLWinPriority", Kind = "dropdown", Multi = true, Ordered = true, Keep = true, Name = "Order",
        Description = "Top of the list wins: the first system that has work runs, the rest wait", Options = P.Keys(), Details = Details,
        Get = function() return P.Keys() end,
        Set = function(Value)
            if #Value ~= #P.Keys() then return end
            P.Save(Value)
            Site.Reopen(BossUi.PriorityConfig)
        end })
    return { name = Library.Tr("Order"), sections = { Site.Box("Priority", { Order }) } }
end

function Site.Windows()
    local Out = { }
    local function Add(Key, Title, Subtitle, Build)
        task.wait() -- one window per frame (Site.Report runs on its own thread)
        local Ok, Tabs = pcall(Build)
        if not Ok then warn("[ValkyrieHub] web window " .. Key .. ": " .. tostring(Tabs)) return end
        local List = { }
        for _, Tab in pairs(Tabs) do
            if type(Tab) == "table" then table.insert(List, Tab) end
        end
        if #List > 0 then Out[Key] = { title = Library.Tr(Title), subtitle = Library.Tr(Subtitle), tabs = List } end
    end
    Add("boss", "Boss", "Pick, order and rules", function()
        return { Site.BossTab(BossConfig, "Quest"), Site.BossTab(BossConfig, "Rare"), Site.BossTab(BossConfig, "Summon"), Site.BossRules() }
    end)
    Add("sea", "Sea Event", "Sea bosses to fight", function()
        return { Site.BossTab(SeaConfig, "SeaEvent"), Site.BossTab(SeaConfig, "SeaBoss"), Site.BossTab(SeaConfig, "Galleon") }
    end)
    Add("halloween", "Halloween", "Halloween bosses", function() return { Site.BossTab(HalloweenConfig, "Halloween") } end)
    Add("items", "Items", "Pick what to get", function()
        Items.BuildFinder()
        local Tabs = { }
        for _, Group in ipairs(ItemUi.Groups) do table.insert(Tabs, Site.ItemTab(Group)) end
        table.insert(Tabs, Site.MaterialTab())
        return Tabs
    end)
    Add("priority", "Priority", "Drag to reorder", function() return { Site.PriorityTab() } end)
    return Out
end

function Site.Controls()
    local Pages = { }
    for _, Page in ipairs(Library.Controls) do
        local Out = { name = Library.Tr(Page.Name), icon = Page.Icon, category = Page.Category and Library.Tr(Page.Category) or nil, sections = { } }
        for _, Section in ipairs(Page.Sections) do
            local Box = { name = Library.Tr(Section.Name), icon = Section.Icon, side = Section.Side, items = { } }
            for _, Item in ipairs(Section.Items) do
                if Item.Flag ~= "KLWebsiteReport" then table.insert(Box.items, Site.ControlRow(Item)) end
            end
            if #Box.items > 0 then table.insert(Out.sections, Box) end
        end
        if #Out.sections > 0 then table.insert(Pages, Out) end
    end
    return Pages
end

function Site.Accept(Item, Value)
    if Item.Kind == "toggle" then
        if type(Value) == "boolean" then return Value end
        return nil
    elseif Item.Kind == "slider" then
        local Number = tonumber(Value)
        if not Number or Number ~= Number then return nil end
        local Step = (tonumber(Item.Step) or 1) > 0 and tonumber(Item.Step) or 1
        Number = math.floor((Number - Item.Min) / Step + 0.5) * Step + Item.Min
        return math.clamp(Number, Item.Min, Item.Max)
    elseif Item.Kind == "dropdown" then
        local Has = { }
        for _, Option in ipairs(Item.Options or { }) do Has[tostring(Option)] = Option end
        if Item.Multi then
            if type(Value) ~= "table" then return nil end
            local List = { }
            for _, Option in ipairs(Value) do
                if Has[tostring(Option)] == nil then return nil end
                if not table.find(List, Has[tostring(Option)]) then table.insert(List, Has[tostring(Option)]) end
            end
            return List
        end
        return Has[tostring(Value)]
    elseif Item.Kind == "textbox" then
        return type(Value) == "string" and #Value <= (Item.MaxLength or 500) and Value or nil
    end
    return nil
end

function Site.Same(A, B)
    if type(A) == "table" and type(B) == "table" then
        if #A ~= #B then return false end
        for _, Value in ipairs(A) do
            if not table.find(B, Value) then return false end
        end
        return true
    end
    if type(A) == "number" and type(B) == "number" then return math.abs(A - B) < 1e-6 end
    return A == B
end

function Site.Apply(Reply)
    if type(Reply) ~= "table" then return end
    if Reply.fast then Site.FastUntil = os.clock() + 20 end
    if Reply.live then Site.LiveUntil = os.clock() + 5 end
    local Applied = false
    for _, Command in ipairs(type(Reply.commands) == "table" and Reply.commands or { }) do
        local Id = type(Command) == "table" and type(Command.id) == "string" and Command.id
        if Id and not table.find(Site.Acks, Id) then table.insert(Site.Acks, Id) end
        if Id and not Site.Done[Id] then
            Site.Done[Id] = true
            local Item = Library.ControlIndex[tostring(Command.flag)] or Site.Extras[tostring(Command.flag)]
            if Item and Item.Flag ~= "KLWebsiteReport" then
                if Item.Kind == "button" then
                    Applied = true
                    task.spawn(Item.Callback)
                elseif (tonumber(Command.at) or 0) >= (Site.FlagAt[Item.Flag] or 0) then
                    Site.FlagAt[Item.Flag] = tonumber(Command.at) or 0
                    local Value = Site.Accept(Item, Command.value)
                    local Set = Item.Set or Library.SetFlags[Item.Flag]
                    if Value ~= nil and Set then
                        Applied = true
                        if Item.Set or not Site.Same(Library.Flags[Item.Flag], Value) then
                            local Ok, Err = pcall(Set, Value)
                            if not Ok then warn("[ValkyrieHub] web set " .. Item.Flag .. ": " .. tostring(Err)) end
                        end
                    end
                end
            end
        end
    end
    if Applied then task.delay(0.6, function() pcall(Site.Report, true) end) end
end

function Site.Decode(Response)
    local Body = type(Response) == "table" and Response.Body
    local Ok, Data = pcall(function() return HttpService:JSONDecode(Body) end)
    return Ok and type(Data) == "table" and Data or nil
end

function Site.Poll()
    local Key = Site.Key()
    if not (Key and Site.Http) then return end
    local Acks = Site.Acks
    Site.Acks = { }
    local Ok, Response = pcall(Site.Http, {
        Url = Site.Control, Method = "POST",
        Headers = { ["Content-Type"] = "application/json", ["x-valkyrie-key"] = Key },
        Body = HttpService:JSONEncode({ userId = LocalPlayer.UserId, acks = Acks }),
    })
    local Code = Ok and type(Response) == "table" and tonumber(Response.StatusCode or Response.Status)
    if not (Code and Code >= 200 and Code < 300) then
        for _, Id in ipairs(Acks) do table.insert(Site.Acks, Id) end
        return
    end
    Site.Apply(Site.Decode(Response))
end

-- PlayerStats arrive a moment after join: level 0 = not loaded yet
function Site.Loading()
    return Site.Stats().Level <= 0
end

function Site.Report(Force)
    if not Config().WebsiteReport or not Site.Http or Site.Loading() then return end
    local Now = os.clock()
    if not Force and Now < Site.Quiet then return end
    local Key = Site.Key()
    if not Key then
        Site.Text = "No license key found - run the hub through the loader"
        return
    end
    -- user 2026-12-09 "หน่ง farm กระตุก": with the page open (live = a report every second) building every control and
    -- window again took 10-17ms in the raw build = 100-400ms frames in the obfuscated one. They hardly change: rebuilt
    -- every Site.StaticFor seconds or on a web command (Force), each step on its own frame
    if Force or not Site.Static or Now - Site.Static.At >= Site.StaticFor then
        task.wait()
        local ControlsOk, ControlsJson = pcall(HttpService.JSONEncode, HttpService, Site.Controls())
        task.wait()
        local PopupsOk, PopupsJson = pcall(function() return HttpService:JSONEncode({ windows = Site.Windows() }) end)
        task.wait()
        Site.Static = { At = os.clock(), Controls = ControlsOk and ControlsJson or nil, Popups = PopupsOk and PopupsJson or nil }
    end
    local Payload = Site.Payload()
    Payload.state.ControlsJson = Site.Static.Controls
    Payload.state.PopupsJson = Site.Static.Popups
    local Acks = Site.Acks
    Payload.acks = Acks
    -- the bag is hundreds of rows: one JSON string, nested keys pass the host's 1000-key limit (same as ControlsJson)
    local Report = Payload.state.Legacy
    Payload.state.Legacy = nil
    local Uptime, Runtime = Payload.uptime, Report.session.runtime
    Payload.uptime, Report.session.runtime = 0, 0
    local QuietOk, QuietJson = pcall(HttpService.JSONEncode, HttpService, Report)
    Payload.state.LegacyJson = QuietOk and QuietJson or nil
    local Printed, Print = pcall(HttpService.JSONEncode, HttpService, Payload)
    Payload.uptime, Report.session.runtime = Uptime, Runtime
    local LegacyOk, LegacyJson = pcall(HttpService.JSONEncode, HttpService, Report)
    Payload.state.LegacyJson = LegacyOk and LegacyJson or nil
    local Made, Body = pcall(HttpService.JSONEncode, HttpService, Payload)
    if not (Made and Printed) then return end
    if not Force and #Acks == 0 and Print == Site.Print and Now - Site.PostAt < 60 then return end
    Site.Acks = { }
    local Ok, Response = pcall(Site.Http, {
        Url = Site.Url, Method = "POST",
        Headers = { ["Content-Type"] = "application/json", ["x-valkyrie-key"] = Key },
        Body = Body,
    })
    local Code = Ok and type(Response) == "table" and tonumber(Response.StatusCode or Response.Status)
    if Code and Code >= 200 and Code < 300 then
        Site.Print, Site.PostAt, Site.Quiet = Print, Now, 0
        Site.Text = "Sent at " .. os.date("%H:%M:%S")
        Site.Apply(Site.Decode(Response))
    else
        for _, Id in ipairs(Acks) do table.insert(Site.Acks, Id) end
        Site.Quiet = Now + 60
        local Reason = Code == 401 and "license key was not accepted" or Code == 429 and "account limit reached" or tostring(Code or "no response")
        Site.Text = "Failed (" .. Reason .. ") - retrying in 60s"
    end
end

Site.LoadSession()
getgenv().ValkyrieSite = Site

local SiteSection = WebsitePage:Section({ Name = "Website", Icon = "globe", Side = 1 })
SiteSection:Toggle({
    Name = "Show on Website",
    Description = "Sends this account's status, loot and bag to your dashboard on valkyriehub.net, and lets you change the hub from there",
    Flag = "KLWebsiteReport",
    Default = Config().WebsiteReport,
    Callback = function(Value)
        Config().WebsiteReport = Value
        SaveConfiguration()
        if Value then task.spawn(Site.Report, true) else Site.Text = "Off" end
    end
})
local StatusLabel = SiteSection:Label("Status: -")
SiteSection:Button({
    Name = "Copy Dashboard Link",
    Callback = function()
        local Ok = pcall(setclipboard, Site.Page)
        Library:Notify("Valkyrie Hub", Ok and "Dashboard link copied" or "Copy is not supported on this executor", 4)
    end
})
SiteSection:Button({ Name = "Send Now", Callback = function() task.spawn(Site.Report, true) end })

local HelpSection = WebsitePage:Section({ Name = "How to view", Icon = "info", Side = 2 })
HelpSection:Guide("How to view", {
    "Turn on Show on Website",
    "Open valkyriehub.net and log in with the same Discord as your key",
    "Account > Script Data > King Legacy (or press Copy Dashboard Link)",
    "Shows what the hub is doing, loot per day and the whole bag",
    "Scripts Control on the page changes the hub settings",
})

task.spawn(function()
    local Tick = 0
    task.wait(3)
    if Config().WebsiteReport then pcall(Site.Report) end
    while Alive() do
        repeat
            task.wait(1)
            Tick = Tick + 1
            if Config().WebsiteReport and os.clock() >= (Site.LiveUntil or 0) and os.clock() < Site.FastUntil and os.clock() - Site.PollAt >= 2 then
                Site.PollAt = os.clock()
                pcall(Site.Poll)
            end
        until Tick % 15 == 0 or os.clock() < (Site.LiveUntil or 0) or not Alive()
        if not Alive() then break end
        if Config().WebsiteReport then
            local Posted = Site.PostAt
            pcall(Site.Report)
            if Site.PostAt == Posted then pcall(Site.Poll) end
        end
        local Text = Config().WebsiteReport and Site.Text or "Off"
        pcall(function() StatusLabel:SetText(Library.Tr("Status") .. ": " .. Library.Tr(Text)) end)
        if Tick % 15 == 0 then Site.SaveSession() end
    end
end)
end

---- ============ Configuration Tab ============ ----

task.wait()

local ConfigPage = Pages.Config

local InterfaceSection = ConfigPage:Section({
    Name = "Interface",
    Description = "Window and executor options",
    Icon = "93142176757189",
    Side = 1
})

-- ธีมของ Milenium (Milenium, Midnight, Sakura ...) เปลี่ยนแล้วเห็นผลทันที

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
    Flag = "KLAntiAFK",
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

local AutoRejoinConnection, AutoRejoinPrompt, AutoRejoinAt = nil, nil, nil

InterfaceSection:Toggle({
    Name = "Auto Rejoin",
    Flag = "KLAutoRejoin",
    Default = getgenv().ConfigurationTable.AutoRejoin,
    Callback = function(Value)
        getgenv().ConfigurationTable.AutoRejoin = Value
        SaveConfiguration()

        if Value then
            if AutoRejoinConnection then return end

            -- a failed hop (GameFull / Flooded ...) shows the same ErrorPrompt as a disconnect: rejoining on it sent us
            -- to a random server mid-hop (measured 2026-11-29, Depth King hop landed in a 204h server). Only a real
            -- disconnect rejoins: not while a hop runs, not on a teleport error code (ConnectionError 768-775 TeleportErrors..TeleportIsTeleporting)
            -- the prompt is made once and reused: ErrorMessageChanged covers every error after the first
            local Gui = game:GetService("GuiService")
            local function Teleporting()
                return Boss.HopStarting or Boss.Hops.Busy or (Boss.Hops.TryAt and os.clock() - Boss.Hops.TryAt < 20)
            end
            local function OnError(Message)
                -- read at once: the hop clears the error right after a failed try
                local Ok, Code = pcall(function() return Gui:GetErrorCode() end)
                local Value = Ok and typeof(Code) == "EnumItem" and Code.Value or 0
                if Value == 0 or (Value >= 768 and Value <= 775) then return end
                if tostring(Message or ""):lower():find("teleport") or Teleporting() then return end
                task.wait(1)
                local Still, Now = pcall(function() return Gui:GetErrorCode() end)
                if Teleporting() or (Still and typeof(Now) == "EnumItem" and Now.Value == 0) then return end
                if AutoRejoinAt and os.clock() - AutoRejoinAt < 10 then return end
                AutoRejoinAt = os.clock()
                pcall(QueueLoader)
                game:GetService("TeleportService"):Teleport(game.PlaceId, LocalPlayer)
            end
            AutoRejoinConnection = TrackConnection(Gui.ErrorMessageChanged:Connect(function(Message)
                task.spawn(OnError, Message)
            end))
            AutoRejoinPrompt = TrackConnection(game:GetService("CoreGui").RobloxPromptGui.promptOverlay.ChildAdded:Connect(function(child)
                if child.Name ~= "ErrorPrompt" then return end
                local Text = ""
                for _, Each in ipairs(child:GetDescendants()) do
                    if Each:IsA("TextLabel") then Text = Text .. " " .. Each.Text end
                end
                OnError(Text)
            end))
        elseif AutoRejoinConnection then
            AutoRejoinConnection:Disconnect()
            AutoRejoinConnection = nil
            if AutoRejoinPrompt then AutoRejoinPrompt:Disconnect() AutoRejoinPrompt = nil end
        end
    end
})

InterfaceSection:Toggle({
    Name = "Auto Executor",
    Flag = "KLAutoExecutor",
    Default = getgenv().ConfigurationTable.AutoExecutor,
    Callback = function(Value)
        getgenv().ConfigurationTable.AutoExecutor = Value
        SaveConfiguration()
    end
})

InterfaceSection:Dropdown({
    Name = "Theme",
    Flag = "KLTheme",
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
local function KeyFromName(Name)
    local Ok, Key = pcall(function()
        return Enum.KeyCode[Name]
    end)

    return (Ok and Key) or Enum.KeyCode.End
end

InterfaceSection:Keybind({
    Name = "Minimize Bind",
    Flag = "KLMinimizeBind",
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

---- ============ Reset Settings ============ ----
-- user 2026-12-03: every setting back to the defaults, saved, then the hub reloads so the UI shows them
-- (press twice within 5 s - one press only warns)
do
    local ResetSection = ConfigPage:Section({
        Name = "Reset",
        Description = "Back to default settings",
        Icon = "refresh-cw",
        Side = 1
    })
    local ArmedAt = nil
    ResetSection:Button({
        Name = "Reset Settings",
        Callback = function()
            if not ArmedAt or os.clock() - ArmedAt > 5 then
                ArmedAt = os.clock()
                Library:Notify("Reset Settings", "Press again within 5 seconds to reset every setting to default", 5)
                return
            end
            ArmedAt = nil
            -- stop what runs now: toggles that are on and default off (their callbacks stop the systems)
            for Flag, Value in pairs(Library.Flags) do
                local Set = Library.SetFlags[Flag]
                if Value == true and Set and DefaultConfiguration[Flag:sub(3)] ~= true then pcall(Set, false) end
            end
            getgenv().ConfigurationTable = MergeConfiguration({ }, DefaultConfiguration)
            SaveConfiguration()
            Library:Notify("Reset Settings", "Settings reset to default - reloading the hub", 5)
            task.delay(1, function()
                local Reloading = ReloadHub()
                if Reloading then task.wait(20) end
                if Alive() then
                    Library:Notify("Reset Settings", "Saved - execute the script again to see the default settings", 8)
                end
            end)
        end
    })
    ResetSection:Label("Turns every option off and back to its default value", false)
end

---- ============ FPS ============ ----

local FPSSection = ConfigPage:Section({
    Name = "FPS",
    Description = "Framerate and screen",
    Icon = "110273524101447",
    Side = 2
})

FPSSection:Toggle({
    Name = "FPS Lock",
    Flag = "KLFPSLock",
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

FPSSection:Slider({
    Name = "FPS Value",
    Flag = "KLFPSValue",
    Min = 1,
    Max = 240,
    Default = getgenv().ConfigurationTable.FPSValue,
    Callback = function(Value)
        getgenv().ConfigurationTable.FPSValue = Value
        SaveConfiguration()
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
    Flag = "KLLanguage",
    Items = { "English (US)", "Thai" },
    Default = getgenv().ConfigurationTable.Language,
    Multi = false,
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

-- ทุกแท็บสร้างครบแล้วตรงนี้ (ลำดับสุดท้ายของสคริปต์) - บังคับกลับไปแท็บแรกเสมอ (Main) กันเผลอ
-- ค้างอยู่แท็บ Configuration ที่เพิ่งสร้างเสร็จ (tab index นับรวมทุกกลุ่ม ตัวแรกที่สร้าง = index 1)
pcall(function() Library.Window:selectTab(1) end)

---- ============ เริ่มระบบที่เซฟว่าเปิดไว้ ============ ----
--
-- ทุก toggle เซฟค่าลง config (Default = ค่าที่เซฟ) แต่ตอนสร้าง wrapper ไม่ยิง callback (Gate) = ปุ่มโชว์เปิด
-- แต่ระบบที่ต้องสั่งเริ่ม (Anti-AFK, Auto Rejoin, Lock FPS ฯลฯ) ไม่เริ่มจริง -> ยิง setter ของตัวที่ยังเปิดอยู่ทีละตัว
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

    -- ลูปทุกตัวเช็ค Alive() แล้วหยุดเอง - ของที่ค้างในโลก ระบบล้างเองใน Stop
    for _, System in pairs(Systems) do
        if type(System) == "table" and type(System.Stop) == "function" then pcall(System.Stop) end
    end

    for _, Connection in ipairs(SessionConnections) do
        pcall(function() Connection:Disconnect() end)
    end
    table.clear(SessionConnections)

    pcall(function()
        Library:Unload()
    end)

    getgenv().ValkyrieCleanup = nil
end