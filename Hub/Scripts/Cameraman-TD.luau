getgenv().ConfigurationTable = {}

local FolderConfiguration = "Valkyrie Hub"
local FolderSettings = "Valkyrie Hub/CameramanTD"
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

local function TrackConnection(Connection)
    if Connection then
        table.insert(SessionConnections, Connection)
    end
    return Connection
end

local function Alive()
    return getgenv().ValkyrieSession == SessionToken
end

local filenameConfiguration = FolderConfiguration .. "/" .. "Setting_CTD_" .. LocalPlayer.Name .. ".json"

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
    ["AutoExecutor"] = false,
    ["MinimizeBind"] = "End",
    ["Theme"] = "Valkyrie",
    ["Language"] = "English (US)",
    ["FPSValue"] = 144,
    ["LockFPS"] = false,
    ["BlackScreen"] = false,
    ["BlackoutColor"] = "Black",

    -- Lobby
    ["AutoJoin"] = false,
    ["JoinMap"] = "Toilet City",
    ["JoinModifiers"] = { },
    ["JoinDelay"] = 0,
    ["AutoClaim"] = false,
    ["AutoBoost"] = false,
    ["SummonCrate"] = "Basic Crate",
    ["SummonAmount"] = "10",
    ["AutoSummon"] = false,
    ["SummonReserve"] = 0,
    ["ShopCrate"] = "",
    ["ShopAmount"] = "1",
    ["AutoBuyCrate"] = false,
    ["AutoOpenCrate"] = false,

    -- Match
    ["AutoVote"] = false,
    ["VoteMode"] = "Easy",
    ["AutoSkip"] = false,
    ["AutoSpeed"] = false,
    ["GameSpeed"] = 1,
    ["AfterMatch"] = "None",

    -- Macro / Placement / Auto Play
    ["MacroName"] = "",
    ["MacroRecord"] = false,
    ["MacroPlay"] = false,
    ["MacroWave"] = true,
    ["AutoPlacement"] = false,
    ["SpotSlot"] = 1,
    ["SpotKey"] = "P",
    ["ShowSpots"] = true,
    ["SpotUpgrade"] = true,
    ["SpotMaxLevel"] = 10,
    ["QuickAutoPlay"] = false,
    ["AutoFocusFarm"] = true,
    ["HoloAutoPlay"] = false,
    ["HoloShow"] = false,
    ["HoloAttackPath"] = 10,
    ["HoloAttackSize"] = 15,
    ["HoloFarmPath"] = 95,
    ["HoloFarmSize"] = 12,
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
        return "CTDAuto" .. AutoFlag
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
            gameInfo = "Cameraman Tower Defense",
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

-- คำแปลไทยของ UI - Milenium จำข้อความอังกฤษเดิมแล้วสลับตามภาษาที่เลือก
Library:AddLanguage("th", {
    ["Lobby"] = "ล็อบบี้",
    ["Auto Join"] = "เข้าเกมอัตโนมัติ",
    ["Elevator"] = "ลิฟต์",
    ["Walks into a free elevator of the map below, sets the modifiers and starts it right away"] = "เดินเข้าลิฟต์ว่างของแมพที่เลือก ตั้ง Modifier แล้วกดเริ่มเลย",
    ["Map"] = "แมพ",
    ["Modifiers"] = "ตัวปรับความยาก",
    ["More rewards, harder enemies"] = "รางวัลเยอะขึ้น ศัตรูโหดขึ้น",
    ["Join Delay"] = "หน่วงก่อนเข้า",
    ["Match"] = "ในแมตช์",
    ["Game"] = "เกม",
    ["Auto Vote"] = "โหวตอัตโนมัติ",
    ["Votes the difficulty below as soon as the match loads"] = "โหวตระดับความยากที่เลือกทันทีที่เข้าแมตช์",
    ["Difficulty"] = "ระดับความยาก",
    ["Auto Skip Wave"] = "ข้ามเวฟอัตโนมัติ",
    ["Skips the wave whenever the game allows it"] = "กดข้ามเวฟทุกครั้งที่เกมให้ข้าม",
    ["Auto Game Speed"] = "ปรับความเร็วเกมอัตโนมัติ",
    ["Sets the game speed below (x1.5 and x2 need the game pass)"] = "ตั้งความเร็วเกมตามที่เลือก (x1.5 กับ x2 ต้องมีเกมพาส)",
    ["Game Speed"] = "ความเร็วเกม",
    ["After Match"] = "หลังจบแมตช์",
    ["Play Again"] = "เล่นอีกรอบ",
    ["None"] = "ไม่ทำอะไร",
    ["Macro"] = "มาโคร",
    ["New Macro"] = "สร้างมาโครใหม่",
    ["Macro name"] = "ชื่อมาโคร",
    ["Record Macro"] = "อัดมาโคร",
    ["Records every tower you place, upgrade, retarget or sell (overwrites the selected macro). Stops when the match ends"] = "อัดทุกการวาง อัป เปลี่ยนเป้า หรือขายยูนิต (ทับมาโครที่เลือก) จบแมตช์แล้วหยุดเอง",
    ["Play Macro"] = "เล่นมาโคร",
    ["Plays the selected macro every match. Quick Auto Play and Auto Placement wait while it plays"] = "เล่นมาโครที่เลือกทุกแมตช์ ระหว่างเล่น Quick Auto Play กับ Auto Placement จะรอ",
    ["Follow Recorded Wave"] = "ทำตามเวฟที่อัดไว้",
    ["Waits for the wave each step was recorded on. Off = as soon as you have the money"] = "รอให้ถึงเวฟที่อัดไว้ก่อนทำแต่ละขั้น ปิด = ทำทันทีที่เงินพอ",
    ["Delete Macro"] = "ลบมาโคร",
    ["Refresh List"] = "รีเฟรชรายการ",
    ["Placement"] = "จุดวาง",
    ["Spots"] = "จุดวาง",
    ["Auto Placement"] = "วางตามจุดอัตโนมัติ",
    ["Places the slot of every saved spot on this map, in order, as soon as you have the money"] = "วางยูนิตตามช่องของทุกจุดที่บันทึกไว้ในแมพนี้ ตามลำดับ ทันทีที่เงินพอ",
    ["Slot"] = "ช่อง",
    ["Slot the next spot is for"] = "ช่องยูนิตของจุดถัดไป",
    ["Add Spot At Character"] = "เพิ่มจุดตรงตัวละคร",
    ["Add Spot Key"] = "ปุ่มเพิ่มจุด",
    ["Point the mouse at the ground and press this key to add a spot"] = "ชี้เมาส์ที่พื้นแล้วกดปุ่มนี้เพื่อเพิ่มจุด",
    ["Remove Last Spot"] = "ลบจุดล่าสุด",
    ["Clear Spots"] = "ล้างจุดทั้งหมด",
    ["Show Spots"] = "แสดงจุด",
    ["Upgrade After Placing"] = "อัปหลังวางครบ",
    ["When every spot is placed, upgrades money units first then the cheapest upgrade"] = "วางครบทุกจุดแล้ว อัปตัวเงินก่อน แล้วอัปตัวที่ถูกสุด",
    ["Max Upgrade"] = "อัปสูงสุดถึงเลเวล",
    ["Stand where a tower should go and press Add Spot At Character, or point the mouse and press the Add Spot Key. Spots are saved per map"] = "ยืนตรงที่จะวางแล้วกด เพิ่มจุดตรงตัวละคร หรือชี้เมาส์แล้วกดปุ่มเพิ่มจุด จุดวางบันทึกแยกตามแมพ",
    ["Auto Play"] = "เล่นอัตโนมัติ",
    ["Quick Auto Play"] = "เล่นอัตโนมัติด่วน",
    ["Plays the whole match by itself: places money units first, then attackers just ahead of the leading enemy, then upgrades. Never sells"] = "เล่นเองทั้งแมตช์: วางตัวเงินก่อน แล้ววางตัวตีดักหน้ามอนตัวหน้าสุด แล้วอัป ไม่ขายยูนิต",
    ["Focus Farming"] = "เน้นฟาร์ม",
    ["Upgrades money units first until they are maxed, then attackers. Off is cheapest upgrade first"] = "อัปตัวเงินจนสุดก่อน แล้วค่อยอัปตัวตี ปิด = อัปตัวที่ถูกสุดก่อน",
    ["Hologram Auto Play"] = "เล่นอัตโนมัติแบบวง",
    ["Plays the whole match by itself, placing attackers inside the Attack circle and money units inside the Farm circle, then upgrades. Money units first"] = "เล่นเองทั้งแมตช์ วางตัวตีในวง Attack ตัวเงินในวง Farm แล้วอัป วางตัวเงินก่อน",
    ["Show Hologram"] = "แสดงวง",
    ["Draws both circles on the map"] = "วาดวงทั้งสองบนแมพ",
    ["Circles"] = "วง",
    ["Attack Path"] = "ตำแหน่งวง Attack",
    ["Attack Size"] = "ขนาดวง Attack",
    ["Farm Path"] = "ตำแหน่งวง Farm",
    ["Farm Size"] = "ขนาดวง Farm",
    ["1% is the enemy spawn, 100% is your base"] = "1% คือ จุดเกิดมอน 100% คือ ฐานเรา",
    ["State"] = "สถานะ",
    ["Status"] = "สถานะ",
    ["Anti-AFK"] = "กัน AFK",
    ["Auto Executor"] = "รันอัตโนมัติ (Auto Execute)",
    ["Auto Rejoin"] = "เข้าเซิร์ฟใหม่อัตโนมัติ",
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
    ["1% is enemy spawn, 100% is your base"] = "1% คือ จุดเกิดมอน 100% คือ ฐานเรา",
    ["All"] = "ทั้งหมด",
    ["All maps"] = "ทุกแมพ",
    ["Area"] = "ระยะ",
    ["Auto Upgrade"] = "อัปอัตโนมัติ",
    ["Auto: one spot per slot, units fill around it. Manual: add spots with + in the map editor, it places exactly that many"] = "Auto: ตั้งจุดเดียวต่อช่อง ระบบวางรอบๆ ให้ / Manual: เพิ่มจุดด้วยปุ่ม + ในหน้าต่างแมพ ตั้งกี่จุดก็วางเท่านั้น",
    ["Circle Size"] = "ขนาดวง",
    ["Clear all"] = "ล้างทั้งหมด",
    ["Click again to clear"] = "กดอีกครั้งเพื่อล้าง",
    ["Click the map to put every unit on one spot"] = "คลิกบนแมพเพื่อวางทุกตัวไว้จุดเดียวกัน",
    ["Code Config"] = "โค้ดตั้งค่า",
    ["Config"] = "ตั้งค่า",
    ["Copied"] = "คัดลอกแล้ว",
    ["Copied code"] = "คัดลอกโค้ดแล้ว",
    ["Copy a code in Open Map Editor > Code Config (this map or every map you set). Importing replaces the spots of those maps, locked slots stay"] = "คัดลอกโค้ดได้ที่ Open Map Editor > โค้ดตั้งค่า มุมซ้ายบนของแมพ (แมพนี้ หรือทุกแมพที่ตั้งไว้) นำเข้าแล้วจะแทนจุดของแมพในโค้ด slot ที่ล็อกไว้ไม่เปลี่ยน",
    ["Done"] = "เสร็จ",
    ["Drag to move the circle · Scroll to zoom · Right-drag to pan"] = "ลากเพื่อเลื่อนวง · เลื่อนลูกกลิ้งเพื่อซูม · คลิกขวาลากเพื่อเลื่อนแมพ",
    ["Empty slot"] = "ช่องว่าง",
    ["Export failed"] = "ส่งออกไม่สำเร็จ",
    ["Finished"] = "เล่นครบแล้ว",
    ["Hologram Config"] = "ตั้งค่าวง Hologram",
    ["Idle"] = "ว่าง",
    ["Import"] = "นำเข้า",
    ["Imported"] = "นำเข้าแล้ว",
    ["Lower goes first. Auto keeps the usual order. Units take turns, one copy each round"] = "เลขน้อยวางก่อน Auto คือลำดับปกติ ยูนิตผลัดกันวางรอบละตัว",
    ["Manual"] = "ตั้งเอง",
    ["Mode"] = "โหมด",
    ["Money"] = "เงิน",
    ["Money units. 100% keeps them by your base"] = "ตัวทำเงิน 100% คือ วางติดฐานเรา",
    ["No map"] = "ไม่มีแมพ",
    ["No map image"] = "ยังไม่มีภาพแมพนี้",
    ["No map image for this map yet"] = "แมพนี้ยังไม่มีภาพ",
    ["No spots set yet"] = "ยังไม่ได้ตั้งจุด",
    ["Normal"] = "ปกติ",
    ["Not a placement code"] = "ไม่ใช่โค้ดจุดวาง",
    ["Not set"] = "ยังไม่ได้ตั้ง",
    ["Open Map Editor"] = "เปิดแผนที่",
    ["Paste a placement code here"] = "วางโค้ดจุดวางตรงนี้",
    ["Path Position"] = "ตำแหน่งบนทาง",
    ["Pick a map in the map editor"] = "เลือกแมพในหน้าต่างแก้แมพ",
    ["Place From Wave"] = "วางตั้งแต่เวฟ",
    ["Place Order"] = "ลำดับการวาง",
    ["Play Macro places each unit on this map's slot spots instead of where it was recorded"] = "ตอนเล่นมาโคร วางแต่ละตัวที่จุดของ slot บนแมพนี้ แทนจุดที่อัดไว้",
    ["Play this map once to load its path"] = "เล่นแมพนี้ 1 ครั้งก่อน ระบบจะจำทางเดินมอนไว้",
    ["Radius of the circle"] = "รัศมีของวง",
    ["Reset"] = "รีเซ็ต",
    ["Rules for each team slot"] = "กฎแยกของแต่ละช่องในทีม",
    ["Search maps"] = "ค้นหาแมพ",
    ["Select all"] = "เลือกทั้งหมด",
    ["Target"] = "เป้าหมาย",
    ["This map"] = "แมพนี้",
    ["Tools"] = "เครื่องมือ",
    ["Turn off Auto Placement first"] = "ปิด Auto Placement ก่อน",
    ["Unit Config"] = "ตั้งค่ายูนิต",
    ["Units"] = "ยูนิต",
    ["Units in this circle"] = "ยูนิตในวงนี้",
    ["Upgrade From Wave"] = "อัปเกรดตั้งแต่เวฟ",
    ["Upgrades placed units with spare money"] = "อัปยูนิตที่วางไว้ด้วยเงินที่เหลือ",
    ["Upgrading"] = "กำลังอัป",
    ["Use Slots in Macro"] = "มาโครใช้จุดของช่อง",
    ["Used by Auto Placement, Quick Auto Play and Hologram Auto Play"] = "ใช้กับ Auto Placement, Quick Auto Play และ Hologram Auto Play",
    ["Waiting for the match"] = "รอเข้าแมตช์",
    ["Waits until this wave before placing this unit"] = "รอถึงเวฟนี้ก่อนค่อยวางตัวนี้",
    ["Waits until this wave before upgrading this unit"] = "รอถึงเวฟนี้ก่อนค่อยอัปเกรดตัวนี้",
    ["Wave"] = "เวฟ",
    ["Your team units that go here"] = "ยูนิตในทีมที่จะไปวางวงนี้",
    ["items"] = "ไอเทม",
    ["locked slots kept"] = "slot ที่ล็อกไม่เปลี่ยน",
    ["map"] = "แมพ",
    ["maps"] = "แมพ",
    ["spots"] = "จุด",
    ["Max Placed"] = "วางสูงสุด",
    ["Stops upgrading this unit at this level. Auto upgrades to max"] = "หยุดอัปตัวนี้ที่เลเวลนี้ Auto = อัปจนสุด",
    ["How many of this unit to place. Auto uses the unit limit"] = "จำนวนที่จะวางตัวนี้ Auto = ตามลิมิตของยูนิต",
    ["Attackers. Placed nearest the circle center first, then outward to the edge"] = "ตัวตี วางใกล้กลางวงก่อน แล้วไล่ออกไปถึงขอบวง",
    ["Two circles along the enemy path"] = "วงสองวงตามทางเดินมอน",
    ["Shows each slot spot in the match with its number"] = "แสดงจุดของแต่ละช่องในแมตช์พร้อมหมายเลข",
    ["Set the spots once in Open Map Editor (slot 1-5 is your hotbar order) and one macro works on every map"] = "ตั้งจุดครั้งเดียวใน Open Map Editor (ช่อง 1-5 คือลำดับในแถบยูนิต) มาโครเดียวใช้ได้ทุกแมพ",
    ["Places each slot's unit on its spots up to the unit limit, without a macro (paused while Play Macro is on). Money units first"] = "วางยูนิตของแต่ละช่องตามจุดจนครบลิมิต ไม่ต้องใช้มาโคร (หยุดระหว่างเล่นมาโคร) วางตัวเงินก่อน",
    ["Auto Upgrade levels money units first until they are maxed, then attackers. Off is cheapest upgrade first"] = "Auto Upgrade อัปตัวเงินจนสุดก่อน แล้วค่อยอัปตัวตี ปิด = อัปตัวที่ถูกสุดก่อน",
    ["Places all units first, then upgrades. Auto Placement and Play Macro take over when they are on"] = "วางยูนิตให้ครบก่อนแล้วค่อยอัป ถ้าเปิด Auto Placement หรือเล่นมาโคร ระบบนั้นจะทำแทน",
    ["Plays the whole match by itself, placing each unit inside its own circle (Attack, Farm), then upgrades. Money units first"] = "เล่นเองทั้งแมตช์ วางยูนิตในวงของมัน (Attack, Farm) แล้วอัป วางตัวเงินก่อน",
    ["Draws both circles on the map so you can see where each kind of unit goes"] = "วาดวงทั้งสองบนแมพ จะได้เห็นว่ายูนิตแต่ละแบบไปอยู่ตรงไหน",
    ["Farm is money units, Attack is everything else. Overrides Quick Auto Play placement when both are on"] = "Farm คือ ตัวทำเงิน Attack คือ ตัวที่เหลือ ถ้าเปิดคู่กับ Quick Auto Play จะวางตามวงนี้แทน",
    ["slots set"] = "ช่องที่ตั้งแล้ว",
    ["Attack"] = "โจมตี",
    ["Farm"] = "ฟาร์ม",
    ["Code"] = "โค้ด",
    ["Rewards"] = "รางวัล",
    ["Summon"] = "สุ่มยูนิต",
    ["Banner"] = "ตู้สุ่ม",
    ["Amount"] = "จำนวน",
    ["Currency Reserve"] = "เก็บเงินสำรอง",
    ["Coins kept aside, summoning stops below this"] = "เงินที่เก็บไว้ ถ้าเหลือต่ำกว่านี้จะหยุดสุ่ม",
    ["Auto Summon"] = "สุ่มอัตโนมัติ",
    ["Keeps summoning the banner above while you have the coins"] = "สุ่มตู้ด้านบนไปเรื่อยๆ ตราบที่ยังมีเงิน",
    ["Auto Sell"] = "ขายอัตโนมัติ",
    ["Rarities the game sells right after a summon"] = "ความหายากที่เกมจะขายทันทีหลังสุ่ม",
    ["Crates"] = "กล่อง",
    ["Shop Crate"] = "กล่องในร้าน",
    ["Crates bought with Gems / Candy"] = "กล่องที่ซื้อด้วย Gems / Candy",
    ["Buy Amount"] = "จำนวนที่ซื้อ",
    ["Auto Buy Crate"] = "ซื้อกล่องอัตโนมัติ",
    ["Auto Open Crates"] = "เปิดกล่องอัตโนมัติ",
    ["Opens every crate in your inventory"] = "เปิดกล่องทุกกล่องในกระเป๋า",
    ["Claim"] = "รับรางวัล",
    ["Auto Claim"] = "รับรางวัลอัตโนมัติ",
    ["Daily / weekly quests, battlepass quests and tiers, rank rewards"] = "เควสรายวัน / รายสัปดาห์ เควสและขั้น Battlepass รางวัลแรงค์",
    ["Claim All"] = "รับทั้งหมด",
    ["Auto Use Boosts"] = "ใช้บูสต์อัตโนมัติ",
    ["Uses stored Coins / Lucky boosts"] = "ใช้บูสต์ Coins / Lucky ที่เก็บไว้",
    ["Codes"] = "โค้ด",
    ["Redeem All Codes"] = "ใช้โค้ดทั้งหมด",
    ["Type a code"] = "พิมพ์โค้ด",
    ["Redeem Code"] = "ใช้โค้ด",
    ["Join AFK"] = "เข้าโหมด AFK",
    ["Blackout"] = "ปิดภาพเกม",
    ["Stops drawing the game for AFK farming. Shows a clock and how long the hub has been running"] = "หยุดวาดภาพเกมตอน AFK ฟาร์ม แสดงนาฬิกาและเวลาที่ hub ทำงานมา",
    ["Blackout Color"] = "สีจอ Blackout",
    ["Black"] = "ดำ",
    ["White"] = "ขาว",
    ["Ping"] = "ปิง",
    ["Memory"] = "แรม",
    ["Coins"] = "เหรียญ",
    ["Gems"] = "เพชร",
    ["Wins"] = "ชนะ",
    ["The menu still works while the screen is off"] = "เมนูยังใช้งานได้ตอนปิดภาพ",
})

ApplyLanguage(getgenv().ConfigurationTable.Language)

local Window = Library:Window({
    Name = "VALKYRIE HUB",
    Logo = IconValkyrie
})

Library:Notify("Valkyrie Hub", "Loaded - have fun", 5)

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

---- ============ Game Data (Cameraman Tower Defense - lobby 132929771812494 / match 114068177100380, measured via Dex 2026-11-06) ============ ----
--
-- Remotes: ReplicatedStorage.ModuleLoader.Shared.Network.<RemoteEvent|RemoteFunction>.<Name>
--   Lobby: ElevatorEnter(name) / ElevatorStart(name) / ElevatorSetModifiers(name, {ids}) (character must stand in Elevator.Area)
--   Match: ModeVote("Easy"|"Normal"|"Hard"|"Insane"|"Nightmare"|"HalloweenEasy"|"HalloweenHard"), WaveSkip(), PlayAgain(), OnLeave(),
--          TowerAdd({Name, UnitId, Pos, CFrame}), TowerUpgrade/TowerSell/TowerTarget({Id}), ChangeSpeed(number) (RemoteFunction)
-- Data: getrenv().shared.Modules.GameReplicator.Data.Towers[id] = {Id, Name, Level, Pos, OwnerUserId, TargetMode}
--   Player attrs Slot1..5 (tower name) / Slot1Id..5 (uuid), leaderstats.Money, PlacedTowers (cap 15)
--   workspace attrs GameState (Voting/InWave/...), Wave, Map, Mode, CanSkip, GameSpeed / GameUI.FinalUI = match over
--   Valid spot = top-down raycast hits workspace.Game.TowerArea first + tower hitbox box free of other towers

local Systems = { }
local Macro, Hologram, Event, Codec
local IsLobby = workspace:FindFirstChild("Elevators") ~= nil

local Net = { }
function Net.Folder()
    local Loader = ReplicatedStorage:FindFirstChild("ModuleLoader")
    return Loader and Loader:FindFirstChild("Shared") and Loader.Shared:FindFirstChild("Network")
end

function Net.Get(Name)
    local Folder = Net.Folder()
    if not Folder then return nil end
    for _, Each in ipairs(Folder:GetChildren()) do
        local Remote = Each:FindFirstChild(Name)
        if Remote then return Remote end
    end
    return nil
end

function Net.Fire(Name, ...)
    local Remote = Net.Get(Name)
    if not (Remote and Remote:IsA("RemoteEvent")) then return false end
    return pcall(Remote.FireServer, Remote, ...)
end

function Net.Invoke(Name, ...)
    local Remote = Net.Get(Name)
    if not (Remote and Remote:IsA("RemoteFunction")) then return nil end
    local Args, Result = table.pack(...), nil
    task.spawn(function()
        Result = table.pack(pcall(Remote.InvokeServer, Remote, table.unpack(Args, 1, Args.n)))
    end)
    local Start = os.clock()
    while not Result and os.clock() - Start < 8 do task.wait(0.05) end
    if not (Result and Result[1]) then return nil end
    return Result[2]
end

local Game = { MaxPlaced = 15 }
Game.Maps = { "Toilet City", "Desert", "Cameraman HQ", "Toilet HQ", "Halloween Town" }
Game.Modes = { "Easy", "Normal", "Hard", "Insane", "Nightmare" }

function Game.Config()
    if Game.ConfigCache then return Game.ConfigCache end
    local Ok, Data = pcall(function() return require(ReplicatedStorage.ModuleLoader.Configs.Config) end)
    if Ok and type(Data) == "table" then Game.ConfigCache = Data end
    return Game.ConfigCache
end

function Game.Tower(Name)
    local Config = Game.Config()
    return Config and Config.Towers and Config.Towers[Name]
end

function Game.Upgrade(Name, Level)
    local Info = Game.Tower(Name)
    return Info and type(Info.Upgrades) == "table" and Info.Upgrades[Level]
end

function Game.Price(Name, Level)
    local Step = Game.Upgrade(Name, Level)
    return Step and tonumber(Step.Price) or nil
end

function Game.MaxLevel(Name)
    local Info = Game.Tower(Name)
    return Info and type(Info.Upgrades) == "table" and #Info.Upgrades or 1
end

function Game.Range(Name, Level)
    local Step = Game.Upgrade(Name, Level or 1)
    return Step and tonumber(Step.Range) or 10
end

function Game.IsFarm(Name)
    local Info = Game.Tower(Name)
    if not Info then return false end
    if type(Info.Tags) == "table" and Info.Tags.Farm ~= nil then return true end
    return Game.Upgrade(Name, 1) and Game.Upgrade(Name, 1).CashPerWave ~= nil or false
end

function Game.Limit(Name)
    local Info = Game.Tower(Name)
    return Info and tonumber(Info.PlacementLimit) or Game.MaxPlaced
end

function Game.Slots()
    local List = { }
    for Index = 1, 5 do
        local Name, Uuid = LocalPlayer:GetAttribute("Slot" .. Index), LocalPlayer:GetAttribute("Slot" .. Index .. "Id")
        if type(Name) == "string" and Name ~= "" and type(Uuid) == "string" and Uuid ~= "" and Game.Tower(Name) then
            table.insert(List, { Slot = Index, Name = Name, Uuid = Uuid })
        end
    end
    if #List == 0 then
        pcall(function()
            local Towers = getrenv().shared.Modules.Replication.GetCurrentReplica().Data.Towers
            for Uuid, Info in pairs(Towers or { }) do
                local Slot = type(Info) == "table" and tonumber(Info.Equipped)
                if Slot and Slot >= 1 and Slot <= 5 and Game.Tower(Info.Name) then
                    table.insert(List, { Slot = Slot, Name = Info.Name, Uuid = tostring(Uuid) })
                end
            end
            table.sort(List, function(A, B) return A.Slot < B.Slot end)
        end)
    end
    return List
end

function Game.SlotOf(Name)
    for _, Each in ipairs(Game.Slots()) do
        if Each.Name == Name then return Each end
    end
    return nil
end

function Game.Money()
    local Stats = LocalPlayer:FindFirstChild("leaderstats")
    local Money = Stats and Stats:FindFirstChild("Money")
    return Money and tonumber(Money.Value) or 0
end

function Game.Placed()
    local Value = LocalPlayer:FindFirstChild("PlacedTowers")
    return Value and tonumber(Value.Value) or 0
end

function Game.Replicator()
    local Ok, Module = pcall(function() return getrenv().shared.Modules.GameReplicator end)
    return Ok and type(Module) == "table" and Module or nil
end

function Game.MyTowers()
    local List = { }
    local Rep = Game.Replicator()
    local Data = Rep and Rep.Data and Rep.Data.Towers
    for Id, Info in pairs(type(Data) == "table" and Data or { }) do
        if type(Info) == "table" and Info.OwnerUserId == LocalPlayer.UserId then
            table.insert(List, {
                Id = tostring(Info.Id or Id), Name = Info.Name, Level = tonumber(Info.Level) or 1,
                Pos = typeof(Info.Pos) == "Vector3" and Info.Pos or nil, TargetMode = Info.TargetMode,
            })
        end
    end
    return List
end

function Game.TowerById(Id)
    for _, Each in ipairs(Game.MyTowers()) do
        if Each.Id == Id then return Each end
    end
    return nil
end

function Game.Wave() return tonumber(workspace:GetAttribute("Wave")) or 0 end
function Game.State() return tostring(workspace:GetAttribute("GameState") or "") end
function Game.Map() return tostring(workspace:GetAttribute("Map") or "") end

function Game.Folder(Name)
    local Root = workspace:FindFirstChild("Game")
    return Root and Root:FindFirstChild(Name)
end

function Game.Finished()
    local Ok, Visible = pcall(function() return LocalPlayer.PlayerGui.GameUI.FinalUI.Visible end)
    return Ok and Visible == true
end

function Game.Playing()
    return not IsLobby and Game.Folder("TowerArea") ~= nil and Game.State() ~= "Voting" and not Game.Finished()
end

local function LaneNodes(Folder)
    local Nodes = { }
    for _, Part in ipairs(Folder:GetChildren()) do
        if Part:IsA("BasePart") and tonumber(Part.Name) then table.insert(Nodes, { tonumber(Part.Name), Part.Position }) end
    end
    table.sort(Nodes, function(A, B) return A[1] < B[1] end)
    local Out = { }
    for _, Each in ipairs(Nodes) do table.insert(Out, Each[2]) end
    return Out
end

function Game.Lanes()
    local Folder = Game.Folder("Waypoints")
    if not Folder then return { } end
    local Lanes, Subs = { }, { }
    for _, Child in ipairs(Folder:GetChildren()) do
        if not Child:IsA("BasePart") and tonumber(Child.Name) then table.insert(Subs, Child) end
    end
    table.sort(Subs, function(A, B) return tonumber(A.Name) < tonumber(B.Name) end)
    for _, Sub in ipairs(Subs) do
        local Nodes = LaneNodes(Sub)
        if #Nodes >= 2 then table.insert(Lanes, Nodes) end
    end
    if #Lanes == 0 then
        local Nodes = LaneNodes(Folder)
        if #Nodes >= 2 then table.insert(Lanes, Nodes) end
    end
    return Lanes
end

function Game.Path()
    return Game.Lanes()[1] or { }
end

function Game.PathLength(Nodes)
    local Total = 0
    for Step = 1, #Nodes - 1 do Total = Total + (Nodes[Step + 1] - Nodes[Step]).Magnitude end
    return Total
end

function Game.PathPoint(Nodes, Pct)
    if #Nodes == 0 then return nil end
    local Want = Game.PathLength(Nodes) * math.clamp(Pct, 0, 100) / 100
    for Step = 1, #Nodes - 1 do
        local Length = (Nodes[Step + 1] - Nodes[Step]).Magnitude
        if Want <= Length then return Nodes[Step]:Lerp(Nodes[Step + 1], Length > 0 and Want / Length or 0) end
        Want = Want - Length
    end
    return Nodes[#Nodes]
end

function Game.PathAt(Nodes, X, Z)
    local Walked, Near, At = 0, math.huge, 0
    for Step = 1, #Nodes - 1 do
        local A, B = Nodes[Step], Nodes[Step + 1]
        local Flat = Vector2.new(B.X - A.X, B.Z - A.Z)
        local Along = Flat.Magnitude > 0 and math.clamp(((X - A.X) * Flat.X + (Z - A.Z) * Flat.Y) / (Flat.Magnitude ^ 2), 0, 1) or 0
        local Point = A:Lerp(B, Along)
        local Gap = Vector2.new(Point.X - X, Point.Z - Z).Magnitude
        local Length = (B - A).Magnitude
        if Gap < Near then Near, At = Gap, Walked + Length * Along end
        Walked = Walked + Length
    end
    return At, Near
end

function Game.Enemies()
    local List = { }
    local Folder = Game.Folder("Enemies")
    for _, Model in ipairs(Folder and Folder:GetChildren() or { }) do
        local Root = Model:IsA("Model") and (Model.PrimaryPart or Model:FindFirstChild("HumanoidRootPart") or Model:FindFirstChildWhichIsA("BasePart"))
        if Root then table.insert(List, Root.Position) end
    end
    return List
end

function Game.LeadPoint(Ahead)
    local Lanes, Enemies = Game.Lanes(), Game.Enemies()
    if #Lanes == 0 or #Enemies == 0 then return nil end
    local BestPct, BestLane, BestWalked = -1, nil, 0
    for _, At in ipairs(Enemies) do
        local Lane, Walked, Near = nil, 0, math.huge
        for _, Nodes in ipairs(Lanes) do
            local W, G = Game.PathAt(Nodes, At.X, At.Z)
            if G < Near then Lane, Walked, Near = Nodes, W, G end
        end
        local Pct = Lane and Walked / math.max(Game.PathLength(Lane), 1) or -1
        if Pct > BestPct then BestPct, BestLane, BestWalked = Pct, Lane, Walked end
    end
    if not BestLane then return nil end
    local Total = Game.PathLength(BestLane)
    return Game.PathPoint(BestLane, math.min(BestWalked + Ahead, Total) / math.max(Total, 1) * 100)
end

---- ============ Placement engine ============ ----
local Place = { Offsets = { }, Boxes = { } }

function Place.Params()
    local Params = RaycastParams.new()
    Params.FilterType = Enum.RaycastFilterType.Exclude
    local List = { }
    for _, Name in ipairs({ "Towers", "Enemies", "Units", "PlacingTowers", "RangeCircles", "Modifiers" }) do
        local Folder = Game.Folder(Name)
        if Folder then table.insert(List, Folder) end
    end
    for _, Player in ipairs(Players:GetPlayers()) do
        if Player.Character then table.insert(List, Player.Character) end
    end
    if Place.Visual then table.insert(List, Place.Visual) end
    Params.FilterDescendantsInstances = List
    return Params
end

function Place.Offset(Name)
    if Place.Offsets[Name] then return Place.Offsets[Name] end
    local Info = Game.Tower(Name)
    local Model = Info and Info.Model
    local Offset = 0
    if typeof(Model) == "Instance" and Model:IsA("Model") then
        local Ok, Value = pcall(function()
            local Box, Size = Model:GetBoundingBox()
            return Model:GetPivot().Position.Y - (Box.Position.Y - Size.Y / 2)
        end)
        Offset = Ok and math.max(Value, 0) or 0
    end
    Place.Offsets[Name] = Offset
    return Offset
end

function Place.Box(Name)
    if Place.Boxes[Name] then return Place.Boxes[Name] end
    local Info = Game.Tower(Name)
    local Size = Info and typeof(Info.HitboxSize) == "Vector3" and Info.HitboxSize
    if not Size then
        local Model = Info and Info.Model
        local Ok, Value = pcall(function() return Model:GetExtentsSize() end)
        Size = Ok and Value or Vector3.new(4, 4, 4)
    end
    Place.Boxes[Name] = Size
    return Size
end

function Place.Check(Name, X, Z, Params)
    local Area = Game.Folder("TowerArea")
    if not Area then return nil end
    local Top = (Area:GetChildren()[1] and Area:GetChildren()[1].Position.Y or 0) + 120
    local Hit = workspace:Raycast(Vector3.new(X, Top, Z), Vector3.new(0, -400, 0), Params or Place.Params())
    if not (Hit and Hit.Instance and Hit.Instance:IsDescendantOf(Area)) then return nil end
    local Pos = Hit.Position + Vector3.new(0, Place.Offset(Name), 0)
    local Towers = Game.Folder("Towers")
    if Towers then
        local Overlap = OverlapParams.new()
        Overlap.FilterType = Enum.RaycastFilterType.Include
        Overlap.FilterDescendantsInstances = { Towers }
        local Size = Place.Box(Name)
        local Parts = workspace:GetPartBoundsInBox(CFrame.new(Pos), Size, Overlap)
        if #Parts > 0 then return nil end
    end
    return Pos
end

function Place.Near(Name, Anchor, Radius)
    if typeof(Anchor) ~= "Vector3" then return nil end
    local Params, Budget = Place.Params(), os.clock()
    local Exact = Place.Check(Name, Anchor.X, Anchor.Z, Params)
    if Exact then return Exact end
    local Ring = 1.5
    while Ring <= Radius do
        local Count = math.max(8, math.ceil(math.pi * 2 * Ring / 1.5))
        for Index = 1, Count do
            local Angle = Index / Count * math.pi * 2
            local Pos = Place.Check(Name, Anchor.X + math.cos(Angle) * Ring, Anchor.Z + math.sin(Angle) * Ring, Params)
            if Pos then return Pos end
            if os.clock() - Budget > 0.01 then task.wait() Budget = os.clock() end
        end
        Ring = Ring + 1.5
    end
    return nil
end

function Place.Spawn(Slot, Pos)
    local Before = { }
    for _, Each in ipairs(Game.MyTowers()) do Before[Each.Id] = true end
    Net.Fire("TowerAdd", { Name = Slot.Name, UnitId = Slot.Uuid, Pos = Pos, CFrame = CFrame.new(Pos) })
    local Start = os.clock()
    while os.clock() - Start < 2.5 do
        for _, Each in ipairs(Game.MyTowers()) do
            if not Before[Each.Id] and Each.Name == Slot.Name then return Each.Id end
        end
        task.wait(0.1)
    end
    return nil
end

function Place.Upgrade(Id)
    local Tower = Game.TowerById(Id)
    if not Tower then return false end
    Net.Fire("TowerUpgrade", { Id = Id })
    local Start = os.clock()
    while os.clock() - Start < 1.5 do
        local Now = Game.TowerById(Id)
        if Now and Now.Level > Tower.Level then return true end
        task.wait(0.1)
    end
    return false
end

function Place.Sell(Id)
    Net.Fire("TowerSell", { Id = Id })
end

function Place.SetTarget(Id, Mode)
    for _ = 1, 8 do
        local Tower = Game.TowerById(Id)
        if not Tower or Tower.TargetMode == Mode then return true end
        Net.Fire("TowerTarget", { Id = Id })
        task.wait(0.35)
    end
    return false
end

function Place.Counts()
    local Counts = { }
    for _, Each in ipairs(Game.MyTowers()) do Counts[Each.Name] = (Counts[Each.Name] or 0) + 1 end
    return Counts
end

function Place.UpgradeStep(FarmFirst, Cap)
    local Best
    local Wave = Game.Wave()
    for _, Each in ipairs(Game.MyTowers()) do
        local Slot = Game.SlotOf(Each.Name)
        local Key = Slot and tostring(Slot.Slot)
        local Max = math.min(Hologram.MaxLevel(Key, Each.Name), Cap or math.huge)
        if Each.Level < Max and (not Key or Hologram.WaveOk(Key, "UpgradeWave", Wave)) then
            local Price = Game.Price(Each.Name, Each.Level + 1)
            if Price then
                local Farm = FarmFirst and Game.IsFarm(Each.Name)
                if not Best or (Farm and not Best.Farm) or (Farm == Best.Farm and Price < Best.Price) then
                    Best = { Id = Each.Id, Price = Price, Farm = Farm }
                end
            end
        end
    end
    if not Best then return false end
    if Game.Money() >= Best.Price then Place.Upgrade(Best.Id) end
    return true
end

---- ============ Visual (circles / saved spots in the world) ============ ----
function Place.Folder()
    if Place.Visual and Place.Visual.Parent then return Place.Visual end
    local Folder = Instance.new("Folder")
    Folder.Name = "ValkyrieTD"
    Folder.Parent = workspace
    Place.Visual = Folder
    return Folder
end

function Place.Disc(Name, Pos, Radius, Color, Transparency)
    local Folder = Place.Folder()
    local Part = Folder:FindFirstChild(Name)
    if not Part then
        Part = Instance.new("Part")
        Part.Name = Name
        Part.Shape = Enum.PartType.Cylinder
        Part.Anchored, Part.CanCollide, Part.CanQuery, Part.CanTouch, Part.CastShadow = true, false, false, false, false
        Part.Material = Enum.Material.ForceField
        Part.Parent = Folder
    end
    Part.Color, Part.Transparency = Color, Transparency or 0.2
    Part.Size = Vector3.new(0.1, Radius * 2, Radius * 2)
    Part.CFrame = CFrame.new(Pos + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90))
    return Part
end

function Place.ClearVisual(Prefix)
    if not Place.Visual then return end
    for _, Each in ipairs(Place.Visual:GetChildren()) do
        if not Prefix or Each.Name:sub(1, #Prefix) == Prefix then Each:Destroy() end
    end
end

---- ============ Quick Auto Play (money units first, attackers stacked on the kill zone with the most path in range, upgrade vs place by dps per cash) ============ ----
local Auto = { Wait = { }, Fails = { }, Cache = { } }
Systems.Auto = Auto

function Auto.On() return Config().QuickAutoPlay or Config().HoloAutoPlay end

function Auto.Dps(Name, Level)
    local Step = Game.Upgrade(Name, Level)
    if not Step then return 0 end
    local Damage, Cooldown = tonumber(Step.Damage) or 0, tonumber(Step.Cooldown) or 1
    return Cooldown > 0 and Damage / Cooldown or Damage
end

function Auto.TopLevel(Name)
    local Slot = Game.SlotOf(Name)
    return math.min(Hologram.MaxLevel(Slot and tostring(Slot.Slot), Name), Game.MaxLevel(Name))
end

function Auto.Samples()
    local Lanes = Game.Lanes()
    local Key = Game.Map() .. "#" .. #Lanes
    local Cached = Auto.Cache[Key]
    if Cached then return Cached end
    local List = { }
    for _, Nodes in ipairs(Lanes) do
        for Step = 1, #Nodes - 1 do
            local A, B = Nodes[Step], Nodes[Step + 1]
            local Length = Vector2.new(B.X - A.X, B.Z - A.Z).Magnitude
            local Count = math.max(1, math.floor(Length))
            for Index = 0, Count - 1 do
                local At = A:Lerp(B, Index / Count)
                table.insert(List, Vector2.new(At.X, At.Z))
            end
        end
        local Last = Nodes[#Nodes]
        table.insert(List, Vector2.new(Last.X, Last.Z))
    end
    if #List > 0 then Auto.Cache[Key] = List end
    return List
end

function Auto.Cover(X, Z, Range)
    local Count, At, Sq = 0, Vector2.new(X, Z), Range * Range
    for _, Point in ipairs(Auto.Samples()) do
        local Gap = Point - At
        if Gap.X * Gap.X + Gap.Y * Gap.Y <= Sq then Count = Count + 1 end
    end
    return Count
end

function Auto.Spots(Name)
    local Near, Far = Game.Range(Name, 1), Game.Range(Name, Auto.TopLevel(Name))
    local Key = Game.Map() .. "|" .. Near .. "|" .. Far
    if Auto.Cache[Key] then return Auto.Cache[Key] end
    local Samples = Auto.Samples()
    if #Samples == 0 then return { } end
    local Grid, Seen, Budget = 1.5, { }, os.clock()
    local Cells = { }
    local Reach = math.max(Near - 0.5, 1.5)
    for Index = 1, #Samples, 2 do
        local Point = Samples[Index]
        for GX = math.floor((Point.X - Reach) / Grid), math.ceil((Point.X + Reach) / Grid) do
            for GZ = math.floor((Point.Y - Reach) / Grid), math.ceil((Point.Y + Reach) / Grid) do
                local Id = GX .. ":" .. GZ
                if not Seen[Id] then
                    Seen[Id] = true
                    table.insert(Cells, Vector2.new(GX * Grid, GZ * Grid))
                end
            end
        end
    end
    local Scored = { }
    local NearSq, FarSq = Reach * Reach, Far * Far
    for Index, Cell in ipairs(Cells) do
        local Closest, Count = math.huge, 0
        for _, Point in ipairs(Samples) do
            local Gap = Point - Cell
            local Sq = Gap.X * Gap.X + Gap.Y * Gap.Y
            if Sq < Closest then Closest = Sq end
            if Sq <= FarSq then Count = Count + 1 end
        end
        if Closest >= 2.25 and Closest <= NearSq and Count > 0 then table.insert(Scored, { Cell.X, Cell.Y, Count }) end
        if Index % 60 == 0 and os.clock() - Budget > 0.01 then task.wait() Budget = os.clock() end
    end
    table.sort(Scored, function(A, B) return A[3] > B[3] end)
    Auto.Cache[Key] = Scored
    return Scored
end

function Auto.BestSpot(Name)
    local Params, Budget = Place.Params(), os.clock()
    for Index, Spot in ipairs(Auto.Spots(Name)) do
        local Pos = Place.Check(Name, Spot[1], Spot[2], Params)
        if Pos then return Pos, Spot[3] end
        if Index % 25 == 0 and os.clock() - Budget > 0.01 then task.wait() Budget = os.clock() end
    end
    return nil, 0
end

function Auto.Anchor(Name, Range)
    local Nodes = Game.Path()
    if #Nodes < 2 then return nil, 0 end
    local S = Config()
    if S.HoloAutoPlay then
        local Zone = Game.IsFarm(Name) and "Farm" or "Attack"
        return Game.PathPoint(Nodes, tonumber(S["Holo" .. Zone .. "Path"]) or (Zone == "Farm" and 95 or 10)), tonumber(S["Holo" .. Zone .. "Size"]) or 15
    end
    if Game.IsFarm(Name) then return Nodes[#Nodes], 40 end
    return Game.LeadPoint(0.8) or Nodes[1], Range + 6
end

function Auto.Next(FarmOnly)
    local Counts, Placed = Place.Counts(), Game.Placed()
    if Placed >= Game.MaxPlaced then return nil end
    local Next
    local Wave = Game.Wave()
    for _, Slot in ipairs(Game.Slots()) do
        local Count = Counts[Slot.Name] or 0
        local Price = Game.Price(Slot.Name, 1)
        local Key = tostring(Slot.Slot)
        local Farm = Game.IsFarm(Slot.Name)
        if Price and (Farm or not FarmOnly) and Count < Hologram.MaxPlaced(Slot) and Hologram.WaveOk(Key, "PlaceWave", Wave) and (Auto.Wait[Slot.Name] or 0) <= os.clock() then
            local Rank = tonumber(Hologram.Rule(Key).Order) or 10 + Slot.Slot
            local Better = not Next or (Farm and not Next.Farm) or (Farm == Next.Farm and (Count < Next.Count or (Count == Next.Count and (Rank < Next.Rank or (Rank == Next.Rank and Price < Next.Price)))))
            if Better then Next = { Slot = Slot, Count = Count, Price = Price, Farm = Farm, Rank = Rank } end
        end
    end
    return Next
end

function Auto.Spawn(Next, Pos)
    local Id = Pos and Place.Spawn(Next.Slot, Pos)
    if Id then
        Auto.Fails[Next.Slot.Name] = 0
        return "Placed " .. Next.Slot.Name
    end
    local Fails = (Auto.Fails[Next.Slot.Name] or 0) + 1
    Auto.Fails[Next.Slot.Name] = Fails
    Auto.Wait[Next.Slot.Name] = os.clock() + (Fails >= 3 and 15 or 2)
    return "No spot for " .. Next.Slot.Name
end

function Auto.HoloStep()
    local Next = Auto.Next()
    if Next then
        if Game.Money() < Next.Price then return "Saving for " .. Next.Slot.Name end
        local Anchor, Radius = Auto.Anchor(Next.Slot.Name, Game.Range(Next.Slot.Name, 1))
        return Auto.Spawn(Next, Anchor and Place.Near(Next.Slot.Name, Anchor, Radius))
    end
    if Place.UpgradeStep(Config().AutoFocusFarm ~= false) then return "Upgrading" end
    return "All maxed"
end

function Auto.Options()
    local Options, Counts, Wave = { }, Place.Counts(), Game.Wave()
    local Room = Game.Placed() < Game.MaxPlaced
    for _, Slot in ipairs(Game.Slots()) do
        local Key = tostring(Slot.Slot)
        local Price = Game.Price(Slot.Name, 1)
        if Room and Price and not Game.IsFarm(Slot.Name) and (Counts[Slot.Name] or 0) < Hologram.MaxPlaced(Slot)
            and Hologram.WaveOk(Key, "PlaceWave", Wave) and (Auto.Wait[Slot.Name] or 0) <= os.clock() then
            local Pos = Auto.BestSpot(Slot.Name)
            if Pos then
                local Cover = Auto.Cover(Pos.X, Pos.Z, Game.Range(Slot.Name, 1))
                table.insert(Options, { Kind = "Place", Slot = Slot, Pos = Pos, Price = Price, Value = Auto.Dps(Slot.Name, 1) * math.max(Cover, 1) / Price })
            end
        end
    end
    local FarmFirst = Config().AutoFocusFarm ~= false
    for _, Each in ipairs(Game.MyTowers()) do
        local Slot = Game.SlotOf(Each.Name)
        local Key = Slot and tostring(Slot.Slot)
        local Price = Game.Price(Each.Name, Each.Level + 1)
        if Price and Each.Level < Auto.TopLevel(Each.Name) and (not Key or Hologram.WaveOk(Key, "UpgradeWave", Wave)) then
            local Value
            if Game.IsFarm(Each.Name) then
                Value = FarmFirst and math.huge or 0
            elseif Each.Pos then
                local Now = Auto.Dps(Each.Name, Each.Level) * Auto.Cover(Each.Pos.X, Each.Pos.Z, Game.Range(Each.Name, Each.Level))
                local After = Auto.Dps(Each.Name, Each.Level + 1) * Auto.Cover(Each.Pos.X, Each.Pos.Z, Game.Range(Each.Name, Each.Level + 1))
                Value = math.max(After - Now, 0) / Price
            end
            if Value then table.insert(Options, { Kind = "Upgrade", Id = Each.Id, Name = Each.Name, Price = Price, Value = Value }) end
        end
    end
    table.sort(Options, function(A, B) return A.Value > B.Value or (A.Value == B.Value and A.Price < B.Price) end)
    return Options
end

function Auto.Step()
    if not Game.Playing() or Macro.Playing() or Config().PlacementAuto then return "Waiting" end
    if Config().HoloAutoPlay then return Auto.HoloStep() end
    local Farm = Auto.Next(true)
    if Farm and Farm.Count == 0 then
        if Game.Money() < Farm.Price then return "Saving for " .. Farm.Slot.Name end
        return Auto.Spawn(Farm, Place.Near(Farm.Slot.Name, Game.Path()[#Game.Path()], 40))
    end
    local Mine = 0
    for _, Each in ipairs(Game.MyTowers()) do
        if not Game.IsFarm(Each.Name) then Mine = Mine + 1 end
    end
    local Options = Auto.Options()
    local Best = Options[1]
    if Mine == 0 then
        for _, Option in ipairs(Options) do
            if Option.Kind == "Place" then Best = Option break end
        end
    end
    if not Best then
        if Farm then
            if Game.Money() < Farm.Price then return "Saving for " .. Farm.Slot.Name end
            return Auto.Spawn(Farm, Place.Near(Farm.Slot.Name, Game.Path()[#Game.Path()], 40))
        end
        return "All maxed"
    end
    if Game.Money() < Best.Price then return "Saving for " .. (Best.Kind == "Place" and Best.Slot.Name or ("upgrade " .. Best.Name)) end
    if Best.Kind == "Upgrade" then
        Place.Upgrade(Best.Id)
        return "Upgrading " .. Best.Name
    end
    return Auto.Spawn(Best, Auto.BestSpot(Best.Slot.Name) or Best.Pos)
end

function Auto.Refresh()
    if IsLobby or Auto.Thread or not Auto.On() then return end
    Auto.Thread = task.spawn(function()
        while Alive() and Auto.On() do
            local Ok, Text = pcall(Auto.Step)
            if Auto.Status then pcall(Auto.Status.Set, Auto.Status, "State", Ok and Text or ("Error: " .. tostring(Text))) end
            task.wait(0.4)
        end
        Auto.Thread = nil
    end)
end

function Auto.Stop() Auto.Thread = nil end

---- ============ Hologram (zones drawn on the path) ============ ----
local Holo = { }
Systems.Holo = Holo

function Holo.Draw()
    if IsLobby then return end
    local S = Config()
    if not S.HoloShow then Place.ClearVisual("Zone") return end
    local Nodes = Game.Path()
    if #Nodes < 2 then return end
    for _, Zone in ipairs({ { "Attack", Color3.fromRGB(255, 80, 80), 10, 15 }, { "Farm", Color3.fromRGB(250, 210, 70), 95, 12 } }) do
        local Center = Game.PathPoint(Nodes, tonumber(S["Holo" .. Zone[1] .. "Path"]) or Zone[3])
        if Center then Place.Disc("Zone" .. Zone[1], Center, tonumber(S["Holo" .. Zone[1] .. "Size"]) or Zone[4], Zone[2], 0.15) end
    end
end

function Holo.Refresh()
    Holo.Draw()
    if IsLobby or Holo.Thread or not Config().HoloShow then return end
    Holo.Thread = task.spawn(function()
        while Alive() and Config().HoloShow do
            pcall(Holo.Draw)
            task.wait(1)
        end
        pcall(Holo.Draw)
        Holo.Thread = nil
    end)
end

function Holo.Stop() Place.ClearVisual("Zone") end

---- ============ Macro (record by watching your towers, play back by wave + money) ============ ----
Macro = { Folder = FolderSettings .. "/Macros" }
Systems.Macro = Macro

function Macro.Path(Name) return Macro.Folder .. "/" .. tostring(Name) .. ".json" end

function Macro.List()
    local Out = { }
    pcall(function()
        if not isfolder(Macro.Folder) then makefolder(Macro.Folder) end
        for _, File in ipairs(listfiles(Macro.Folder)) do
            local Name = tostring(File):match("([^/\\]+)%.json$")
            if Name then table.insert(Out, Name) end
        end
    end)
    table.sort(Out)
    return Out
end

function Macro.Load(Name)
    local Ok, Data = pcall(function() return HttpService:JSONDecode(readfile(Macro.Path(Name))) end)
    return Ok and type(Data) == "table" and Data or nil
end

function Macro.Save(Name, Data)
    pcall(function()
        if not isfolder(Macro.Folder) then makefolder(Macro.Folder) end
        writefile(Macro.Path(Name), HttpService:JSONEncode(Data))
    end)
end

function Macro.Playing() return Config().MacroPlay and Macro.Data ~= nil and not Macro.Done end

function Macro.Record()
    if IsLobby or Macro.RecordThread then return end
    local Name = Config().MacroName
    if type(Name) ~= "string" or Name == "" then return end
    local Rec = { Map = Game.Map(), Steps = { } }
    local Known, Count = { }, 0
    for _, Each in ipairs(Game.MyTowers()) do Known[Each.Id] = { Tag = 0, Level = Each.Level, Target = Each.TargetMode } end
    Macro.Recording = Rec
    Macro.RecordThread = task.spawn(function()
        while Alive() and Config().MacroRecord and not Game.Finished() do
            local Wave, Now = Game.Wave(), { }
            for _, Each in ipairs(Game.MyTowers()) do
                Now[Each.Id] = true
                local Info = Known[Each.Id]
                if not Info then
                    Count = Count + 1
                    Info = { Tag = Count, Level = 1, Target = Each.TargetMode }
                    Known[Each.Id] = Info
                    local Pos = Each.Pos or Vector3.zero
                    table.insert(Rec.Steps, { Type = "Place", Tag = Count, Name = Each.Name, Wave = Wave, X = Pos.X, Y = Pos.Y, Z = Pos.Z })
                end
                if Info.Tag > 0 then
                    while Info.Level < Each.Level do
                        Info.Level = Info.Level + 1
                        table.insert(Rec.Steps, { Type = "Upgrade", Tag = Info.Tag, Wave = Wave })
                    end
                    if Each.TargetMode ~= Info.Target then
                        Info.Target = Each.TargetMode
                        table.insert(Rec.Steps, { Type = "Target", Tag = Info.Tag, Mode = Each.TargetMode, Wave = Wave })
                    end
                end
            end
            for Id, Info in pairs(Known) do
                if not Now[Id] then
                    if Info.Tag > 0 then table.insert(Rec.Steps, { Type = "Sell", Tag = Info.Tag, Wave = Wave }) end
                    Known[Id] = nil
                end
            end
            if Macro.Status then pcall(Macro.Status.Set, Macro.Status, "State", "Recording: " .. #Rec.Steps .. " steps") end
            task.wait(0.15)
        end
        if #Rec.Steps > 0 then Macro.Save(Name, Rec) end
        if Macro.Status then pcall(Macro.Status.Set, Macro.Status, "State", "Saved " .. #Rec.Steps .. " steps") end
        Macro.Recording, Macro.RecordThread = nil, nil
        if Config().MacroRecord and Game.Finished() then
            Config().MacroRecord = false
            SaveConfiguration()
            local Set = Library.SetFlags["CTDMacroRecord"]
            if Set then pcall(Set, false) end
        end
    end)
end

function Macro.Cost(Step, Tags)
    if Step.Type == "Place" then return Game.Price(Step.Name, 1) or 0 end
    if Step.Type == "Upgrade" then
        local Tower = Tags[Step.Tag] and Game.TowerById(Tags[Step.Tag])
        return Tower and Game.Price(Tower.Name, Tower.Level + 1) or 0
    end
    return 0
end

function Macro.Run(Step, Tags)
    if Step.Type == "Place" then
        local Slot = Game.SlotOf(Step.Name)
        if not Slot then return "skip", "Not equipped: " .. tostring(Step.Name) end
        local Anchor = Config().PlacementUseSlots and Hologram.SpotFor(Step.Name) or Vector3.new(Step.X, Step.Y, Step.Z)
        local Pos = Place.Near(Step.Name, Anchor, Config().PlacementUseSlots and 14 or 3)
        local Id = Pos and Place.Spawn(Slot, Pos)
        if Id then Tags[Step.Tag] = Id return true end
        return false, "Retry place " .. Step.Name
    end
    local Id = Tags[Step.Tag]
    if not (Id and Game.TowerById(Id)) then return "skip", "Tower gone" end
    if Step.Type == "Upgrade" then return Place.Upgrade(Id), "Upgrade" end
    if Step.Type == "Target" then return Place.SetTarget(Id, Step.Mode) or "skip", "Target" end
    if Step.Type == "Sell" then Place.Sell(Id) Tags[Step.Tag] = nil return true end
    return "skip"
end

function Macro.PlayLoop()
    if IsLobby or Macro.PlayThread or not Config().MacroPlay then return end
    Macro.PlayThread = task.spawn(function()
        while Alive() and Config().MacroPlay do
            if not Game.Playing() then
                if Macro.Status then pcall(Macro.Status.Set, Macro.Status, "State", Game.Finished() and "Finished" or "Waiting for the match") end
                task.wait(0.5)
                continue
            end
            if not Macro.Data then
                Macro.Data = Macro.Load(Config().MacroName)
                Macro.Index, Macro.Tags, Macro.Done = 1, { }, false
                if not Macro.Data then
                    if Macro.Status then pcall(Macro.Status.Set, Macro.Status, "State", "Macro not found") end
                    task.wait(2)
                    continue
                end
            end
            local Steps = Macro.Data.Steps or { }
            local Step = Steps[Macro.Index]
            if not Step then
                Macro.Done = true
                if Macro.Status then pcall(Macro.Status.Set, Macro.Status, "State", "Done (" .. #Steps .. " steps)") end
                task.wait(1)
                continue
            end
            local Label = Macro.Index .. "/" .. #Steps .. " " .. Step.Type
            if Config().MacroWave and Game.Wave() < (tonumber(Step.Wave) or 0) then
                if Macro.Status then pcall(Macro.Status.Set, Macro.Status, "State", Label .. " - wave " .. tostring(Step.Wave)) end
                task.wait(0.3)
                continue
            end
            local Cost = Macro.Cost(Step, Macro.Tags)
            if Game.Money() < Cost then
                if Macro.Status then pcall(Macro.Status.Set, Macro.Status, "State", Label .. " - $" .. Cost) end
                task.wait(0.2)
                continue
            end
            local Ok, Result = pcall(Macro.Run, Step, Macro.Tags)
            if Ok and Result then Macro.Index = Macro.Index + 1 end
            if Macro.Status then pcall(Macro.Status.Set, Macro.Status, "State", Label) end
            task.wait(0.25)
        end
        Macro.PlayThread = nil
    end)
end

function Macro.Stop() Macro.PlayThread = nil end

---- ============ Match (vote / skip / speed / after match) ============ ----
local Match = { }
Systems.Match = Match

function Match.Voter(Key)
    local Raw = workspace:GetAttribute(Key)
    if type(Raw) ~= "string" then return false end
    local Ok, List = pcall(HttpService.JSONDecode, HttpService, Raw)
    if not Ok or type(List) ~= "table" then return Raw:find(tostring(LocalPlayer.UserId), 1, true) ~= nil end
    for _, Id in ipairs(List) do
        if tonumber(Id) == LocalPlayer.UserId then return true end
    end
    return false
end

function Match.Step()
    local S = Config()
    if Game.State() == "Voting" and S.AutoVote then
        local Mode = S.VoteMode or "Easy"
        if Game.Map() == "Halloween Town" then Mode = "Halloween" .. ((Mode == "Easy" or Mode == "Normal") and "Easy" or "Hard") end
        if not Match.Voter(Mode .. "Voters") and (Match.VoteAt or 0) <= os.clock() then
            Match.VoteAt = os.clock() + 2
            Net.Fire("ModeVote", Mode)
        end
    end
    if S.AutoSkip and workspace:GetAttribute("CanSkip") == true and (Match.SkipAt or 0) <= os.clock() then
        Match.SkipAt = os.clock() + 1
        Net.Fire("WaveSkip")
    end
    local Speed = tonumber(S.GameSpeed) or 1
    if S.AutoSpeed and Speed ~= tonumber(workspace:GetAttribute("GameSpeed")) and (Match.SpeedAt or 0) <= os.clock() then
        Match.SpeedAt = os.clock() + 10
        Net.Invoke("ChangeSpeed", Speed)
    end
    if Game.Finished() and S.AfterMatch ~= "None" and (Match.FinishAt or 0) <= os.clock() then
        Match.FinishAt = os.clock() + 3
        if Macro.Data then Macro.Data, Macro.Done = nil, false end
        Hologram.Assigned = { }
        if S.AfterMatch == "Lobby" then
            Net.Fire("OnLeave")
        elseif not Match.Voter("PlayAgainVoters") then
            Net.Fire("PlayAgain")
        end
    end
end

function Match.On()
    local S = Config()
    return S.AutoVote or S.AutoSkip or S.AutoSpeed or S.AfterMatch ~= "None"
end

function Match.Refresh()
    if IsLobby or Match.Thread or not Match.On() then return end
    Match.Thread = task.spawn(function()
        while Alive() and Match.On() do
            pcall(Match.Step)
            task.wait(0.5)
        end
        Match.Thread = nil
    end)
end

---- ============ Auto Join (lobby elevators) ============ ----
local Join = { }
Systems.Join = Join

function Join.Mine()
    for _, Elevator in ipairs(workspace:FindFirstChild("Elevators") and workspace.Elevators:GetChildren() or { }) do
        if Elevator:GetAttribute("Host") == LocalPlayer.UserId then return Elevator end
    end
    return nil
end

function Join.Step()
    local S = Config()
    local Mine = Join.Mine()
    if Mine then
        if (Join.ModAt or 0) <= os.clock() then
            Join.ModAt = os.clock() + 30
            local Mods = { }
            for _, Id in ipairs(type(S.JoinModifiers) == "table" and S.JoinModifiers or { }) do table.insert(Mods, Join.ModifierIds[Id] or Id) end
            Net.Invoke("ElevatorSetModifiers", Mine.Name, Mods)
        end
        if (Join.StartAt or 0) <= os.clock() then
            Join.StartAt = os.clock() + 3.5
            Net.Invoke("ElevatorStart", Mine.Name)
        end
        return "Starting " .. tostring(Mine:GetAttribute("Map"))
    end
    if (Join.TryAt or 0) > os.clock() then return "Waiting" end
    Join.TryAt = os.clock() + math.max(tonumber(S.JoinDelay) or 0, 3)
    local Root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not Root then return "No character" end
    for _, Elevator in ipairs(workspace.Elevators:GetChildren()) do
        local Area = Elevator:FindFirstChild("Area") or Elevator:FindFirstChildWhichIsA("BasePart")
        if Area and Elevator:GetAttribute("Map") == S.JoinMap and (tonumber(Elevator:GetAttribute("Players")) or 0) == 0 then
            Root.CFrame = Area.CFrame
            task.wait(0.6)
            Net.Invoke("ElevatorEnter", Elevator.Name)
            Join.ModAt, Join.StartAt = 0, os.clock() + 1.5
            return "Entered " .. Elevator.Name
        end
    end
    return "No free elevator for " .. tostring(S.JoinMap)
end

function Join.Refresh()
    if not IsLobby or Join.Thread or not Config().AutoJoin then return end
    Join.Thread = task.spawn(function()
        while Alive() and Config().AutoJoin do
            local Ok, Text = pcall(Join.Step)
            if Join.Status then pcall(Join.Status.Set, Join.Status, "State", Ok and Text or ("Error: " .. tostring(Text))) end
            task.wait(0.5)
        end
        Join.Thread = nil
    end)
end

Join.ModifierIds = { }
Join.ModifierNames = { }
pcall(function()
    for Id, Info in pairs(Game.Config().GameSettings.Modifiers or { }) do
        local Name = type(Info) == "table" and Info.Name or Id
        Join.ModifierIds[Name] = Id
        table.insert(Join.ModifierNames, Name)
    end
    table.sort(Join.ModifierNames)
end)


---- ============ Hologram (map images + slot spots per map, same model as AA) ============ ----
Hologram = {
    SlotCount = 5,
    Maps = {
        ["Toilet City"] = { Name = "Toilet City", Image = 134874534984478, X = -16.05, Z = 446.345, Size = 161.919 },
        ["Desert"] = { Name = "Desert", Image = 96990906501079, X = 451.373, Z = 351.373, Size = 188.378 },
        ["Cameraman HQ"] = { Name = "Cameraman HQ", Image = 128419826851541, X = -89.859, Z = 388.097, Size = 118.108 },
        ["Toilet HQ"] = { Name = "Toilet HQ", Image = 74638658205922, X = 343.143, Z = -40.826, Size = 288.887 },
        ["Halloween Town"] = { Name = "Halloween Town", Image = 91036111193955, X = -70.907, Z = 684.750, Size = 183.974 },
    },
    Colors = {
        Color3.fromRGB(255, 70, 70), Color3.fromRGB(255, 160, 60), Color3.fromRGB(250, 210, 70),
        Color3.fromRGB(80, 145, 255), Color3.fromRGB(80, 210, 120), Color3.fromRGB(180, 110, 255),
    },
    Conns = { },
}

getgenv().ValkyrieHologram = Hologram

function Hologram.ToUV(Map, X, Z) return (X - Map.X) / Map.Size + 0.5, (Z - Map.Z) / Map.Size + 0.5 end
function Hologram.FromUV(Map, U, V) return Map.X + (U - 0.5) * Map.Size, Map.Z + (V - 0.5) * Map.Size end

function Hologram.HereWorld()
    if IsLobby then return nil end
    local Map = Game.Map()
    return Hologram.Maps[Map] and Map or nil
end

function Hologram.EditWorld()
    local Here = Hologram.HereWorld()
    if Here then return Here end
    local Pick = Config().PlacementMap
    if type(Pick) == "string" and Hologram.Maps[Pick] then return Pick end
    return nil
end

function Hologram.FirstMap()
    for _, Name in ipairs(Game.Maps) do
        if Hologram.Maps[Name] and Hologram.Maps[Name].Image then return Name end
    end
    return nil
end

function Hologram.Team()
    local Team = { }
    for _, Slot in ipairs(Game.Slots()) do Team[tostring(Slot.Slot)] = { Id = Slot.Name, Uuid = Slot.Uuid, Slot = Slot } end
    return Team
end

function Hologram.Slots(World, Create)
    local All = Config().PlacementSlots
    if type(All) ~= "table" then
        All = { }
        Config().PlacementSlots = All
    end
    if Create and World and type(All[World]) ~= "table" then All[World] = { } end
    return World and All[World] or { }
end

function Hologram.Manual() return Config().PlacementMode == "Manual" end

function Hologram.Extra(World, Create)
    local All = Config().PlacementExtra
    if type(All) ~= "table" then
        All = { }
        Config().PlacementExtra = All
    end
    if Create and World and type(All[World]) ~= "table" then All[World] = { } end
    return World and All[World] or { }
end

function Hologram.Spots(World, Key)
    local First = Hologram.Slots(World)[Key]
    if type(First) ~= "table" then return { } end
    local List = { First }
    for _, Each in ipairs(Hologram.Extra(World)[Key] or { }) do
        if type(Each) == "table" then table.insert(List, Each) end
    end
    return List
end

function Hologram.SetSpots(World, Key, List)
    Hologram.Slots(World, true)[Key] = List[1]
    local Rest = { }
    for Index = 2, #List do table.insert(Rest, List[Index]) end
    Hologram.Extra(World, true)[Key] = #Rest > 0 and Rest or nil
end

Hologram.RuleDefaults = { PlaceWave = 1, UpgradeWave = 1 }
function Hologram.Rule(Slot)
    Slot = tostring(Slot)
    local Rules = Config().UnitRules
    if type(Rules) ~= "table" then
        Rules = { }
        Config().UnitRules = Rules
    end
    local Rule = Rules[Slot]
    if type(Rule) ~= "table" then
        Rule = { }
        Rules[Slot] = Rule
    end
    for Key, Value in pairs(Hologram.RuleDefaults) do
        if Rule[Key] == nil then Rule[Key] = Value end
    end
    return Rule
end

function Hologram.WaveOk(Slot, Field, Wave)
    local From = tonumber(Hologram.Rule(Slot)[Field]) or 1
    return From <= 1 or (Wave or Game.Wave()) >= From
end

function Hologram.MaxPlaced(Slot)
    local Rule = Hologram.Rule(Slot.Slot)
    return math.min(Game.Limit(Slot.Name), tonumber(Rule.MaxPlaced) or math.huge)
end

function Hologram.MaxLevel(SlotIndex, Name)
    local Rule = SlotIndex and Hologram.Rule(SlotIndex)
    return math.min(Game.MaxLevel(Name), Rule and tonumber(Rule.MaxLevel) or math.huge)
end

function Hologram.Describe()
    local World = Hologram.EditWorld()
    if not World then return Library.Tr("Pick a map in the map editor") end
    local Set = 0
    for Slot = 1, Hologram.SlotCount do
        if #Hologram.Spots(World, tostring(Slot)) > 0 then Set = Set + 1 end
    end
    return Library.Tr("Map") .. ": " .. World .. "  ·  " .. Set .. "/" .. Hologram.SlotCount .. " " .. Library.Tr("slots set")
end

---- Code Config (export / import spots, AA format VKP1-) ----
function Hologram.ExportCode(Worlds)
    local function Point(Each)
        return type(Each) == "table" and tonumber(Each[1]) and tonumber(Each[2])
            and { math.floor(Each[1] * 100 + 0.5) / 100, math.floor(Each[2] * 100 + 0.5) / 100 } or nil
    end
    local Data, Count = { }, 0
    for World, Slots in pairs(type(Config().PlacementSlots) == "table" and Config().PlacementSlots or { }) do
        if (not Worlds or table.find(Worlds, World)) and type(Slots) == "table" then
            local Entry = { S = { }, E = { } }
            for Key, First in pairs(Slots) do Entry.S[tostring(Key)] = Point(First) end
            for Key, List in pairs(Hologram.Extra(World)) do
                local Rest = { }
                for _, Each in ipairs(type(List) == "table" and List or { }) do table.insert(Rest, Point(Each)) end
                if #Rest > 0 then Entry.E[tostring(Key)] = Rest end
            end
            if next(Entry.S) then
                if not next(Entry.E) then Entry.E = nil end
                Data[World], Count = Entry, Count + 1
            end
        end
    end
    if Count == 0 then return nil, 0 end
    return Codec.Wrap("VKP1-", Codec.Pack(HttpService:JSONEncode(Data))), Count
end

function Hologram.ImportCode(Text)
    Text = tostring(Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local Bytes = Codec.Unwrap("VKP1-", Text)
    if not Bytes then return nil end
    local Ok, Data = pcall(function() return HttpService:JSONDecode(Codec.Unpack(Bytes)) end)
    if not (Ok and type(Data) == "table") then return nil end
    local function Point(Each) return type(Each) == "table" and tonumber(Each[1]) and tonumber(Each[2]) and { tonumber(Each[1]), tonumber(Each[2]) } or nil end
    local Locks = type(Config().PlacementLocks) == "table" and Config().PlacementLocks or { }
    local Maps, Skipped = 0, 0
    for World, Entry in pairs(Data) do
        if Hologram.Maps[World] and type(Entry) == "table" and type(Entry.S) == "table" then
            Maps = Maps + 1
            for Slot = 1, Hologram.SlotCount do
                local Key = tostring(Slot)
                if Locks[World .. "|" .. Key] then
                    Skipped = Skipped + 1
                else
                    local List = { }
                    local First = Point(Entry.S[Key])
                    if First then
                        table.insert(List, First)
                        for _, Each in ipairs(type(Entry.E) == "table" and type(Entry.E[Key]) == "table" and Entry.E[Key] or { }) do
                            table.insert(List, Point(Each))
                        end
                    end
                    Hologram.SetSpots(World, Key, List)
                end
            end
        end
    end
    if Maps == 0 then return nil end
    SaveConfiguration()
    pcall(Hologram.Render)
    if Macro.UpdatePlacementInfo then pcall(Macro.UpdatePlacementInfo) end
    return Maps, Skipped
end


---- AA Event shim: what the Hologram Config window reads ----
Event = { QuickWait = Auto.Wait }
Event.Zones = {
    { Name = "Attack", Color = Color3.fromRGB(255, 80, 80), Path = 10, Size = 15 },
    { Name = "Farm", Color = Color3.fromRGB(250, 210, 70), Path = 95, Size = 12 },
}
function Event.ZoneConfig(Name)
    for _, Zone in ipairs(Event.Zones) do
        if Zone.Name == Name then
            return tonumber(Config()["Holo" .. Name .. "Path"]) or Zone.Path, tonumber(Config()["Holo" .. Name .. "Size"]) or Zone.Size, Zone
        end
    end
end
function Event.ZoneKind(Name) return Game.IsFarm(Name) and "Farm" or "Attack" end
function Event.PathPoint(Nodes, Pct) return Game.PathPoint(Nodes, Pct) end
function Event.PathPercent(Nodes, X, Z)
    local Total = Game.PathLength(Nodes)
    return Total > 0 and Game.PathAt(Nodes, X, Z) / Total * 100 or 0
end
function Event.DrawZones() pcall(Holo.Draw) end
function Event.CachedLanes(World)
    local Saved = type(Config().HoloPaths) == "table" and Config().HoloPaths[World]
    if type(Saved) ~= "table" then return nil end
    if type(Saved[1]) == "table" and type(Saved[1][1]) == "number" then Saved = { Saved } end
    local Lanes = { }
    for _, Lane in ipairs(Saved) do
        local Nodes = { }
        for _, At in ipairs(type(Lane) == "table" and Lane or { }) do
            if type(At) == "table" and #At >= 3 then table.insert(Nodes, Vector3.new(At[1], At[2], At[3])) end
        end
        if #Nodes >= 2 then table.insert(Lanes, Nodes) end
    end
    return #Lanes > 0 and Lanes or nil
end
function Event.CachePath()
    if IsLobby then return end
    local World, Lanes = Game.Map(), Game.Lanes()
    if World == "" or #Lanes == 0 then return end
    local Out = { }
    for _, Nodes in ipairs(Lanes) do
        local List = { }
        for _, At in ipairs(Nodes) do
            table.insert(List, { math.floor(At.X * 10 + 0.5) / 10, math.floor(At.Y * 10 + 0.5) / 10, math.floor(At.Z * 10 + 0.5) / 10 })
        end
        table.insert(Out, List)
    end
    if type(Config().HoloPaths) ~= "table" then Config().HoloPaths = { } end
    Config().HoloPaths[World] = Out
    SaveConfiguration()
end

---- In-world spots (numbered discs of each slot) ----
function Hologram.Render()
    Place.ClearVisual("Spot")
    if IsLobby or not Config().MacroHologram then return end
    local World = Hologram.HereWorld()
    if not World then return end
    local Folder = Place.Folder()
    for Slot = 1, Hologram.SlotCount do
        for Index, Point in ipairs(Hologram.Spots(World, tostring(Slot))) do
            local Params = Place.Params()
            local Hit = workspace:Raycast(Vector3.new(Point[1], 2000, Point[2]), Vector3.new(0, -4000, 0), Params)
            local At = Hit and Hit.Position or Vector3.new(Point[1], 0, Point[2])
            local Disc = Place.Disc("Spot" .. Slot .. "_" .. Index, At, 1.6, Hologram.Colors[Slot], 0)
            local Board = Instance.new("BillboardGui")
            Board.AlwaysOnTop, Board.LightInfluence, Board.Size = true, 0, UDim2.fromOffset(40, 20)
            Board.StudsOffset = Vector3.new(0, 2, 0)
            Board.Parent = Disc
            local Text = Instance.new("TextLabel")
            Text.BackgroundTransparency, Text.Size = 1, UDim2.new(1, 0, 1, 0)
            Text.Font, Text.TextSize, Text.TextColor3 = Enum.Font.GothamBlack, 16, Hologram.Colors[Slot]
            Text.Text = tostring(Slot) .. (Hologram.Manual() and ("·" .. Index) or "")
            Text.TextStrokeTransparency = 0.3
            Text.Parent = Board
        end
    end
    local _ = Folder
end

---- Auto Placement by slot spots (Auto = one spot per slot, units fill around it / Manual = one unit per spot) ----
Hologram.Assigned = { }
function Hologram.AutoStep()
    if not Game.Playing() or Macro.Playing() then return "Waiting" end
    local World = Hologram.HereWorld()
    if not World then return "No map" end
    local Wave, Manual = Game.Wave(), Hologram.Manual()
    local Mine = { }
    for _, Each in ipairs(Game.MyTowers()) do Mine[Each.Id] = Each end
    local Counts = Place.Counts()
    local Jobs = { }
    for _, Slot in ipairs(Game.Slots()) do
        local Key = tostring(Slot.Slot)
        local Spots = Hologram.Spots(World, Key)
        if #Spots > 0 and Hologram.WaveOk(Key, "PlaceWave", Wave) then
            local Rank = tonumber(Hologram.Rule(Key).Order) or 10 + Slot.Slot
            local Farm = Game.IsFarm(Slot.Name)
            if Manual then
                for Index, Point in ipairs(Spots) do
                    local Tag = World .. "|" .. Key .. "|" .. Index
                    local Id = Hologram.Assigned[Tag]
                    if not (Id and Mine[Id]) then
                        Hologram.Assigned[Tag] = nil
                        table.insert(Jobs, { Slot = Slot, Point = Point, Tag = Tag, Radius = 2, Rank = Rank, Farm = Farm, Count = Index })
                    end
                end
            elseif (Counts[Slot.Name] or 0) < Hologram.MaxPlaced(Slot) then
                table.insert(Jobs, { Slot = Slot, Point = Spots[1], Radius = 14, Rank = Rank, Farm = Farm, Count = Counts[Slot.Name] or 0 })
            end
        end
    end
    table.sort(Jobs, function(A, B)
        if A.Farm ~= B.Farm then return A.Farm end
        if A.Count ~= B.Count then return A.Count < B.Count end
        return A.Rank < B.Rank
    end)
    for _, Job in ipairs(Jobs) do
        if Game.Placed() >= Game.MaxPlaced then break end
        if (Auto.Wait[Job.Slot.Name] or 0) <= os.clock() then
            local Price = Game.Price(Job.Slot.Name, 1) or math.huge
            if Game.Money() < Price then return "Saving for " .. Job.Slot.Name end
            local Pos = Place.Near(Job.Slot.Name, Vector3.new(Job.Point[1], 0, Job.Point[2]), Job.Radius)
            local Id = Pos and Place.Spawn(Job.Slot, Pos)
            if Id then
                if Job.Tag then Hologram.Assigned[Job.Tag] = Id end
                return "Placed " .. Job.Slot.Name
            end
            Auto.Wait[Job.Slot.Name] = os.clock() + 5
            return "No spot for " .. Job.Slot.Name
        end
    end
    if Config().PlacementUpgrade then
        local Best
        for _, Each in ipairs(Game.MyTowers()) do
            local Slot = Game.SlotOf(Each.Name)
            local Key = Slot and tostring(Slot.Slot)
            if Key and Hologram.WaveOk(Key, "UpgradeWave", Wave) and Each.Level < Hologram.MaxLevel(Key, Each.Name) then
                local Price = Game.Price(Each.Name, Each.Level + 1)
                local Farm = Config().PlacementFocusFarm ~= false and Game.IsFarm(Each.Name)
                if Price and (not Best or (Farm and not Best.Farm) or (Farm == Best.Farm and Price < Best.Price)) then
                    Best = { Id = Each.Id, Price = Price, Farm = Farm }
                end
            end
        end
        if Best then
            if Game.Money() >= Best.Price then Place.Upgrade(Best.Id) end
            return "Upgrading"
        end
    end
    return "Done"
end

function Hologram.AutoLoop()
    if IsLobby or Hologram.Thread or not Config().PlacementAuto then return end
    Hologram.Thread = task.spawn(function()
        while Alive() and Config().PlacementAuto do
            local Ok, Text = pcall(Hologram.AutoStep)
            if Hologram.Status then pcall(Hologram.Status.Set, Hologram.Status, "State", Ok and Text or ("Error: " .. tostring(Text))) end
            task.wait(0.4)
        end
        Hologram.Thread = nil
    end)
end

function Hologram.SpotFor(Name)
    local World = Hologram.HereWorld()
    local Slot = Game.SlotOf(Name)
    if not (World and Slot) then return nil end
    local Point = Hologram.Spots(World, tostring(Slot.Slot))[1]
    return Point and Vector3.new(Point[1], 0, Point[2]) or nil
end

local DC = {
    Bg = Color3.fromRGB(7, 10, 18),
    Surface = Color3.fromRGB(13, 16, 25),
    Raised = Color3.fromRGB(20, 24, 34),
    Hover = Color3.fromRGB(27, 32, 44),
    Line = Color3.fromRGB(255, 255, 255),
    Text = Color3.fromRGB(244, 244, 245),
    Muted = Color3.fromRGB(161, 161, 170),
    Dim = Color3.fromRGB(113, 113, 122),
    Deep = Color3.fromRGB(65, 95, 170),
    Brand = Color3.fromRGB(35, 175, 220),
    Soft = Color3.fromRGB(110, 200, 210),
    Danger = Color3.fromRGB(239, 68, 68),
    Font = Font.new("rbxassetid://12187365364", Enum.FontWeight.SemiBold),
    Bold = Font.new("rbxassetid://12187365364", Enum.FontWeight.Bold),
}
DC.Gradient = ColorSequence.new({
    ColorSequenceKeypoint.new(0, DC.Deep), ColorSequenceKeypoint.new(0.55, DC.Brand), ColorSequenceKeypoint.new(1, DC.Soft),
})

local RX = {
    Bg = Color3.fromRGB(12, 12, 14), Row = Color3.fromRGB(16, 16, 18), Raised = Color3.fromRGB(25, 25, 28), Hover = Color3.fromRGB(32, 32, 36),
    Lift = Color3.fromRGB(42, 42, 47), Text = Color3.fromRGB(235, 235, 235), X = Color3.fromRGB(100, 165, 255), Z = Color3.fromRGB(255, 70, 70),
}

local function Elevated(Fn)
    task.spawn(function()
        pcall(function() setthreadidentity(8) end)
        pcall(Fn)
    end)
end

local function ThaiFont(Object)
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

local function New(Class, Props, Children)
    local Object = Instance.new(Class)
    for Key, Value in pairs(Props or { }) do
        if Key ~= "Parent" then Object[Key] = Value end
    end
    if Object:IsA("TextLabel") or Object:IsA("TextButton") or Object:IsA("TextBox") then ThaiFont(Object) end
    for _, Child in ipairs(Children or { }) do Child.Parent = Object end
    if Props and Props.Parent then Object.Parent = Props.Parent end
    return Object
end

local function Tween(Object, Goal, Time)
    game:GetService("TweenService"):Create(Object, TweenInfo.new(Time or 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), Goal):Play()
end

local function Round(Radius) return New("UICorner", { CornerRadius = UDim.new(0, Radius or 8) }) end
local function Border(Transparency)
    return New("UIStroke", { Color = DC.Line, Transparency = Transparency or 0.92, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

local function Label(Props)
    Props.BackgroundTransparency = 1
    Props.FontFace = Props.FontFace or DC.Font
    Props.TextColor3 = Props.TextColor3 or DC.Text
    Props.TextSize = Props.TextSize or 13
    Props.Text = Library.Tr(Props.Text or "")
    Props.TextXAlignment = Props.TextXAlignment or Enum.TextXAlignment.Left
    return New("TextLabel", Props)
end
local function PageHeader(Page, Description, Action, OnAction, Colors)
    local Rest, Over = Colors and Colors[1] or DC.Raised, Colors and Colors[2] or DC.Hover
    Label({ Parent = Page, Text = Description, TextSize = 12, TextColor3 = DC.Muted, Size = UDim2.new(1, -90, 0, 24) })
    if Action then
        local Button = New("TextButton", {
            Parent = Page, AutoButtonColor = false, Text = Library.Tr(Action), FontFace = DC.Font, TextSize = 12, TextColor3 = DC.Muted,
            BackgroundColor3 = Rest, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 0), Size = UDim2.new(0, 72, 0, 24),
        }, { Round(6), Border() })
        Button.MouseEnter:Connect(function() Tween(Button, { BackgroundColor3 = Over, TextColor3 = DC.Text }) end)
        Button.MouseLeave:Connect(function() Tween(Button, { BackgroundColor3 = Rest, TextColor3 = DC.Muted }) end)
        Button.MouseButton1Click:Connect(OnAction)
    end
end

local function Scroller(Page, Layout, Top)
    Top = Top or 34
    local Scroll = New("ScrollingFrame", {
        Parent = Page, BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, Top), Size = UDim2.new(1, 0, 1, -Top),
        ScrollBarThickness = 2, ScrollBarImageColor3 = DC.Dim, ScrollBarImageTransparency = 0.3,
        AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
    }, { Layout, New("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 1), PaddingTop = UDim.new(0, 1) }) })
    return Scroll
end

---- ตัวหน้าต่าง (ใช้ร่วมกัน: Dungeon Config / Units Config / Macro Map Configs / Steps) ----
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
    local W, H, Side = 880, 460, State.SideWidth or 170
    local Gui = New("ScreenGui", { Name = "\0", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 50, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
    Gui:SetAttribute("ValkyriePopup", true)
    if not pcall(function() Gui.Parent = gethui and gethui() or game:GetService("CoreGui") end) or not Gui.Parent then
        Gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
    end
    State.Gui = Gui
    State.Language = LibraryMilenium.language
    local Shade = New("TextButton", { Parent = Gui, AutoButtonColor = false, Text = "", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0) })
    State.Shade = Shade
    local Root = New("TextButton", { Parent = Gui, AutoButtonColor = false, Text = "", BackgroundColor3 = RX.Bg, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, W, 0, H) },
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
    local function Fit()
        local View = workspace.CurrentCamera.ViewportSize
        State.Fit = math.min(1, View.X * 0.94 / W, View.Y * 0.88 / H)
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
    local Single = #Tabs == 1
    Label({ Parent = Sidebar, Text = State.Subtitle, TextSize = 12, TextColor3 = RX.Text, TextTransparency = 0.5, TextWrapped = Single, TextTruncate = Single and Enum.TextTruncate.None or Enum.TextTruncate.AtEnd,
        TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.new(0, 14, 0, 35), Size = UDim2.new(1, -28, 0, Single and 64 or 14) })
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

    local Top = Single and (State.SideTop or 110) or 66
    local List = New("ScrollingFrame", { Parent = Sidebar, BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.new(0, 10, 0, Top), Size = UDim2.new(1, -20, 1, -Top - 10),
        ScrollBarThickness = 0, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() },
        { New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })
    State.Side = Single and List or nil

    ---- กล่องเนื้อหา ----
    local Panel = New("Frame", { Parent = Root, BackgroundColor3 = RX.Row, Position = UDim2.new(0, Side + 10, 0, 10), Size = UDim2.new(1, -Side - 20, 1, -20) }, { Round(9) })
    local Body = New("Frame", { Parent = Panel, BackgroundTransparency = 1, Position = UDim2.new(0, 14, 0, 12), Size = UDim2.new(1, -22, 1, -24) })

    State.Pages, State.Tabs, State.TabTitles = { }, { }, { }
    State.Tab = State.Tab or Tabs[1][1]
    function State.PaintTab(Name, On)
        local Row, Title = State.Tabs[Name], State.TabTitles[Name]
        if not (Row and Title) then return end
        Tween(Row, { BackgroundTransparency = On and 0 or 1 })
        Tween(Title, { TextTransparency = On and 0 or 0.45 })
    end
    for Order, Each in ipairs(Tabs) do
        local Name, Build = Each[1], Each[2]
        local Row = New("TextButton", { Parent = List, LayoutOrder = Order, AutoButtonColor = false, Text = "", BackgroundColor3 = RX.Raised, BackgroundTransparency = 1, Visible = not Single, Size = UDim2.new(1, 0, 0, 34) }, { Round(8) })
        local Title = Label({ Parent = Row, Text = Name, TextSize = 13, TextColor3 = RX.Text, TextTransparency = 0.45, Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(1, -24, 1, 0) })
        Row.MouseEnter:Connect(function() if State.Tab ~= Name then Tween(Row, { BackgroundTransparency = 0.5 }) end end)
        Row.MouseLeave:Connect(function() if State.Tab ~= Name then Tween(Row, { BackgroundTransparency = 1 }) end end)
        Row.MouseButton1Click:Connect(function() Popup.Show(State, Name) end)
        local Page = New("Frame", { Parent = Body, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), Visible = false })
        State.Pages[Name] = { Page = Page, Build = Build, Built = false }
        State.Tabs[Name], State.TabTitles[Name] = Row, Title
    end
end

function Popup.Show(State, Name, Instant)
    if not (State.Pages and State.Pages[Name]) then return end
    State.Tab = Name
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
    if State.OnShow then State.OnShow(Name) end
end

function Popup.Open(State, Tab)
    if State.Gui and State.Language ~= LibraryMilenium.language then Popup.Destroy(State) end
    if not (State.Gui and State.Gui.Parent) then Popup.Build(State) end
    if not State.Gui then return end
    State.Gui.Enabled = true
    State.Shade.BackgroundTransparency = 1
    State.Scale.Scale = (State.Fit or 1) * 0.96
    Tween(State.Shade, { BackgroundTransparency = 0.45 }, 0.2)
    Tween(State.Scale, { Scale = State.Fit or 1 }, 0.2)
    Popup.Show(State, Tab or State.Tab, true)
end

function Popup.Close(State)
    if State.Gui then State.Gui.Enabled = false end
    if State.OnClose then State.OnClose() end
end

function Popup.Destroy(State)
    local Gui = State.Gui
    Popup.Close(State)
    State.Gui = nil
    if Gui then Elevated(function() Gui:Destroy() end) end
end

Codec = { Alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_", Index = { } }
for I = 1, 64 do Codec.Index[Codec.Alphabet:byte(I)] = I - 1 end

function Codec.ToBase64(Bytes)
    local Out = { }
    for I = 1, #Bytes, 3 do
        local A, B, C = Bytes:byte(I, I + 2)
        local N = A * 65536 + (B or 0) * 256 + (C or 0)
        for J = 1, 2 + (B and 1 or 0) + (C and 1 or 0) do
            local At = math.floor(N / 64 ^ (4 - J)) % 64 + 1
            table.insert(Out, Codec.Alphabet:sub(At, At))
        end
    end
    return table.concat(Out)
end

function Codec.FromBase64(Text)
    local Out = { }
    for I = 1, #Text, 4 do
        local Chunk = Text:sub(I, I + 3)
        assert(#Chunk >= 2, "short")
        local N = 0
        for J = 1, 4 do
            local Value = J <= #Chunk and Codec.Index[Chunk:byte(J)] or 0
            assert(Value, "bad char")
            N = N * 64 + Value
        end
        local Bytes = { math.floor(N / 65536) % 256, math.floor(N / 256) % 256, N % 256 }
        for J = 1, #Chunk - 1 do table.insert(Out, string.char(Bytes[J])) end
    end
    return table.concat(Out)
end

function Codec.Wrap(Prefix, Bytes)
    local Sum = 0
    for I = 1, #Bytes do Sum = (Sum + Bytes:byte(I)) % 256 end
    return Prefix .. Codec.ToBase64(Bytes .. string.char(Sum))
end

function Codec.Unwrap(Prefix, Code)
    Code = tostring(Code):gsub("%s", "")
    if Code:sub(1, #Prefix) ~= Prefix or not Code:sub(#Prefix + 1):match("^[%w%-_]+$") then return nil end
    local Ok, Bytes = pcall(Codec.FromBase64, Code:sub(#Prefix + 1))
    if not Ok or #Bytes < 2 then return nil end
    local Sum = 0
    for I = 1, #Bytes - 1 do Sum = (Sum + Bytes:byte(I)) % 256 end
    if Bytes:byte(#Bytes) ~= Sum then return nil end
    return Bytes:sub(1, -2)
end

function Codec.Pack(Text)
    local Out, Literal, Last = { }, { }, { }
    local function Int(N)
        repeat
            local Byte = N % 128
            N = (N - Byte) / 128
            table.insert(Out, string.char(N > 0 and Byte + 128 or Byte))
        until N == 0
    end
    local function Flush()
        Int(#Literal)
        table.insert(Out, table.concat(Literal))
        table.clear(Literal)
    end
    local I, Size = 1, #Text
    while I <= Size do
        local Key = Text:sub(I, I + 2)
        local At = #Key == 3 and Last[Key]
        Last[Key] = I
        local Length = 0
        if At then
            while I + Length <= Size and Text:byte(At + Length) == Text:byte(I + Length) do Length = Length + 1 end
        end
        if Length >= 4 then
            Flush()
            Int(I - At)
            Int(Length)
            for J = I + 1, I + Length - 1 do Last[Text:sub(J, J + 2)] = J end
            I = I + Length
        else
            table.insert(Literal, Text:sub(I, I))
            I = I + 1
        end
    end
    Flush()
    Int(0)
    return table.concat(Out)
end

function Codec.Unpack(Bytes)
    local Pos, Out = 1, { }
    local function Int()
        local N, Scale, Byte = 0, 1, nil
        repeat
            Byte = Bytes:byte(Pos)
            assert(Byte, "short")
            Pos = Pos + 1
            N = N + (Byte % 128) * Scale
            Scale = Scale * 128
        until Byte < 128
        return N
    end
    while true do
        local Count = Int()
        assert(Pos + Count - 1 <= #Bytes, "short")
        for J = Pos, Pos + Count - 1 do table.insert(Out, Bytes:sub(J, J)) end
        Pos = Pos + Count
        local Offset = Int()
        if Offset == 0 then break end
        assert(Offset <= #Out, "offset")
        for _ = 1, Int() do table.insert(Out, Out[#Out - Offset + 1]) end
    end
    return table.concat(Out)
end

function Hologram.ToolsHeight(Count)
    return 30 + math.ceil(Count / 2) * 40 + 10
end

function Hologram.Close()
    pcall(function() setthreadidentity(8) end)
    for _, Connection in ipairs(Hologram.Conns) do pcall(function() Connection:Disconnect() end) end
    table.clear(Hologram.Conns)
    if Hologram.Gui then pcall(function() Hologram.Gui:Destroy() end) end
    Hologram.Gui, Hologram.Repaint = nil, nil
end

function Hologram.Range(Id)
    return Game.Range(Id, 1)
end

function Hologram.Open(Force)
    pcall(function() setthreadidentity(8) end)
    Hologram.Close()
    local World = type(Force) == "string" and Force or Hologram.EditWorld() or Hologram.FirstMap()
    local Map = World and Hologram.Maps[World]
    if not (Map and Map.Image) then
        Library:Notify("Placement", Library.Tr("No map image for this map yet"), nil, 4)
        return
    end
    local UIS, GuiService = game:GetService("UserInputService"), game:GetService("GuiService")
    local Points, Team = Hologram.Slots(World, true), Hologram.Team()
    local Locks = Config().PlacementLocks
    if type(Locks) ~= "table" then
        Locks = { }
        Config().PlacementLocks = Locks
    end
    local function Hex(Color) return ("rgb(%d, %d, %d)"):format(Color.R * 255 + 0.5, Color.G * 255 + 0.5, Color.B * 255 + 0.5) end
    local function Text(Props)
        Props.BackgroundTransparency = 1
        Props.FontFace = Props.FontFace or DC.Font
        Props.TextColor3 = Props.TextColor3 or RX.Text
        Props.TextXAlignment = Props.TextXAlignment or Enum.TextXAlignment.Left
        return New("TextLabel", Props)
    end
    local function Hover(Button, Normal, Over)
        Button.MouseEnter:Connect(function() Tween(Button, { BackgroundColor3 = Over }) end)
        Button.MouseLeave:Connect(function() Tween(Button, { BackgroundColor3 = Normal }) end)
    end

    local W, H, Side = 760, 544, 230
    local MapW, MapH = W - Side - 20, H - 20

    local Gui = New("ScreenGui", { Name = "\0", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
    if not pcall(function() Gui.Parent = gethui and gethui() or game:GetService("CoreGui") end) or not Gui.Parent then
        Gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
    end
    Hologram.Gui = Gui
    local Shade = New("TextButton", { Parent = Gui, AutoButtonColor = false, Text = "", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.4, Size = UDim2.new(1, 0, 1, 0) })
    local Win = New("Frame", { Parent = Gui, Active = true, BackgroundColor3 = RX.Bg, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, W, 0, H) },
        { Round(12), New("UIStroke", { Color = RX.Raised, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
    local Scale = New("UIScale", { Parent = Win })
    local function Fit()
        local View = workspace.CurrentCamera.ViewportSize
        Scale.Scale = math.min(1, View.X * 0.94 / W, View.Y * 0.9 / H)
    end
    Fit()
    table.insert(Hologram.Conns, workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(Fit))

    ---- แถบข้าง ----
    local Sidebar = New("Frame", { Parent = Win, BackgroundColor3 = RX.Row, Size = UDim2.new(0, Side, 1, 0) }, { Round(12) })
    New("Frame", { Parent = Sidebar, BorderSizePixel = 0, BackgroundColor3 = RX.Row, Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 12, 1, 0) })
    New("Frame", { Parent = Sidebar, BorderSizePixel = 0, BackgroundColor3 = RX.Raised, Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 1, 1, 0) })

    Text({ Parent = Sidebar, Text = "Hologram", FontFace = DC.Bold, TextSize = 18, Position = UDim2.new(0, 14, 0, 14), Size = UDim2.new(1, -56, 0, 20) })
    local Manual = Hologram.Manual()
    local Modes = New("Frame", { Parent = Sidebar, BackgroundColor3 = RX.Bg, Position = UDim2.new(0, 10, 0, 84), Size = UDim2.new(1, -20, 0, 28) }, { Round(7) })
    New("Frame", { Parent = Modes, BackgroundColor3 = RX.Hover, Position = Manual and UDim2.new(0.5, 1, 0, 2) or UDim2.new(0, 2, 0, 2), Size = UDim2.new(0.5, -3, 1, -4) }, { Round(5) })
    for Order, Mode in ipairs({ "Auto", "Manual" }) do
        local On = (Mode == "Manual") == Manual
        local Button = New("TextButton", { Parent = Modes, AutoButtonColor = false, Text = Library.Tr(Mode), FontFace = On and DC.Bold or DC.Font, TextSize = 12, TextColor3 = RX.Text, TextTransparency = On and 0 or 0.5,
            BackgroundTransparency = 1, Position = UDim2.new((Order - 1) / 2, 0, 0, 0), Size = UDim2.new(0.5, 0, 1, 0), ZIndex = 2 })
        Button.MouseButton1Click:Connect(function()
            if On then return end
            Config().PlacementMode = Mode
            SaveConfiguration()
            if Hologram.ModeDropdown then pcall(Hologram.ModeDropdown.setValue, Hologram.ModeDropdown, Mode) end
            pcall(Hologram.Render)
            Hologram.Open(World)
        end)
    end

    local Menu = New("TextButton", { Parent = Sidebar, AutoButtonColor = false, Text = "", BackgroundColor3 = RX.Raised, Position = UDim2.new(0, 10, 0, 46), Size = UDim2.new(1, -20, 0, 30) }, { Round(7) })
    Text({ Parent = Menu, Text = Map.Name, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.new(0, 10, 0, 0), Size = UDim2.new(1, -36, 1, 0) })
    for _, Each in ipairs({ { -2.5, 45 }, { 2.5, -45 } }) do
        New("Frame", { Parent = Menu, BorderSizePixel = 0, BackgroundColor3 = RX.Text, BackgroundTransparency = 0.4, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -16 + Each[1], 0.5, 0), Size = UDim2.new(0, 7, 0, 2), Rotation = Each[2] }, { Round(9999) })
    end
    Hover(Menu, RX.Raised, RX.Hover)

    local List = New("ScrollingFrame", {
        Parent = Sidebar, BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.new(0, 10, 0, 150), Size = UDim2.new(1, -20, 1, -150 - Hologram.ToolsHeight(3)),
        ScrollBarThickness = 0, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
    }, { New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })

    ---- แมพ ----
    local Frame = New("Frame", { Parent = Win, BackgroundColor3 = RX.Row, Position = UDim2.new(0, Side + 10, 0, 10), Size = UDim2.new(0, MapW, 0, MapH) }, { Round(9) })
    local Clip = New("Frame", { Parent = Frame, BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.new(1, 0, 1, 0) })
    local Base = math.min(MapW, MapH)
    local Content = New("ImageButton", { Parent = Clip, AutoButtonColor = false, BackgroundTransparency = 1, Image = "rbxassetid://" .. Map.Image, ScaleType = Enum.ScaleType.Stretch })
    local Zoom, Goal, Anchor, Pan = 1, 1, Vector2.new(MapW / 2, MapH / 2), Vector2.new((MapW - Base) / 2, (MapH - Base) / 2)
    local ZoomLabel
    local function Apply()
        local Size = Base * Zoom
        local function Axis(Value, Room) return Room >= Size and (Room - Size) / 2 or math.clamp(Value, Room - Size, 0) end
        Pan = Vector2.new(Axis(Pan.X, MapW), Axis(Pan.Y, MapH))
        Content.Size = UDim2.new(0, Size, 0, Size)
        Content.Position = UDim2.new(0, Pan.X, 0, Pan.Y)
        if ZoomLabel then ZoomLabel.Text = math.floor(Zoom * 100 + 0.5) .. "%" end
    end

    local function Mouse() return UIS:GetMouseLocation() - GuiService:GetGuiInset() end
    local function Ratio() return Frame.AbsoluteSize.X / MapW end
    local function ToUV()
        local At = (Mouse() - Content.AbsolutePosition) / Content.AbsoluteSize
        return math.clamp(At.X, 0, 1), math.clamp(At.Y, 0, 1)
    end
    local function Inside()
        local At, Min = Mouse(), Frame.AbsolutePosition
        local Max = Min + Frame.AbsoluteSize
        return At.X >= Min.X and At.X <= Max.X and At.Y >= Min.Y and At.Y <= Max.Y
    end
    local function ZoomTo(Value, Around)
        Around = Around or (Frame.AbsolutePosition + Frame.AbsoluteSize / 2)
        Anchor = (Around - Frame.AbsolutePosition) / Ratio()
        Goal = math.clamp(Value, 1, 4)
    end
    table.insert(Hologram.Conns, RunService.RenderStepped:Connect(function(Delta)
        if math.abs(Goal - Zoom) < 0.0005 then return end
        local Old = (Anchor - Pan) / (Base * Zoom)
        Zoom = math.abs(Goal - Zoom) < 0.002 and Goal or Zoom + (Goal - Zoom) * (1 - math.exp(-Delta * 14))
        Pan = Anchor - Old * Base * Zoom
        Apply()
    end))

    local function Float(Props, Children)
        Props.BackgroundColor3 = RX.Bg
        Props.BackgroundTransparency = 0.15
        Props.ZIndex = 80
        table.insert(Children, Round(8))
        table.insert(Children, New("UIStroke", { Color = RX.Raised, Thickness = 1 }))
        return New("Frame", Props, Children)
    end

    local Zoomer = Float({ Parent = Frame, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -10), Size = UDim2.new(0, 0, 0, 30), AutomaticSize = Enum.AutomaticSize.X },
        { New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
          New("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 3) }) })
    for Order, Each in ipairs({ { "−", 18, 1 / 1.25 }, { "%", 0, 0 }, { "+", 18, 1.25 }, { "1:1", 11, 1 } }) do
        if Each[1] == "%" then
            ZoomLabel = Text({ Parent = Zoomer, LayoutOrder = Order, Text = "100%", TextSize = 11, TextTransparency = 0.3, ZIndex = 81, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(0, 40, 1, 0) })
        else
            local Button = New("TextButton", { Parent = Zoomer, LayoutOrder = Order, AutoButtonColor = false, Text = Each[1], FontFace = DC.Bold, TextSize = Each[2], TextColor3 = RX.Text, BackgroundColor3 = RX.Hover, BackgroundTransparency = 1, ZIndex = 81, Size = UDim2.new(0, 26, 0, 24) }, { Round(6) })
            Button.MouseEnter:Connect(function() Tween(Button, { BackgroundTransparency = 0 }) end)
            Button.MouseLeave:Connect(function() Tween(Button, { BackgroundTransparency = 1 }) end)
            Button.MouseButton1Click:Connect(function() ZoomTo(Order == 4 and 1 or Goal * Each[3]) end)
        end
    end

    local Coder = Float({ Parent = Frame, Position = UDim2.new(0, 10, 0, 10), Size = UDim2.new(0, 0, 0, 30), AutomaticSize = Enum.AutomaticSize.X },
        { New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
          New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 3) }) })
    Text({ Parent = Coder, LayoutOrder = 1, Text = Library.Tr("Code Config"), TextSize = 11, TextTransparency = 0.45, ZIndex = 81, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0) })
    New("Frame", { Parent = Coder, LayoutOrder = 2, BorderSizePixel = 0, BackgroundColor3 = RX.Text, BackgroundTransparency = 0.85, ZIndex = 81, Size = UDim2.new(0, 1, 0, 12) })
    local CodeButtons = { }
    local function CodeLabels()
        local _, Count = Hologram.ExportCode()
        CodeButtons[1].Text = Library.Tr("This map")
        CodeButtons[2].Text = Library.Tr("All maps") .. " (" .. Count .. ")"
    end
    for Order, Worlds in ipairs({ { World }, false }) do
        local Button = New("TextButton", { Parent = Coder, LayoutOrder = 2 + Order, AutoButtonColor = false, Text = "", FontFace = DC.Font, TextSize = 12, TextColor3 = RX.Text,
            BackgroundColor3 = RX.Hover, BackgroundTransparency = 1, ZIndex = 81, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 0, 24) },
            { Round(6), New("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }) })
        CodeButtons[Order] = Button
        Button.MouseEnter:Connect(function() Tween(Button, { BackgroundTransparency = 0 }) end)
        Button.MouseLeave:Connect(function() Tween(Button, { BackgroundTransparency = 1 }) end)
        Button.MouseButton1Click:Connect(function()
            local Code, Count = Hologram.ExportCode(Worlds or nil)
            if not Code then
                Library:Notify("Placement", Library.Tr("No spots set yet"), nil, 4)
            elseif pcall(function() (setclipboard or toclipboard)(Code) end) then
                Button.Text = Library.Tr("Copied")
                task.delay(1.5, function() if Button.Parent then CodeLabels() end end)
                Library:Notify("Placement", Library.Tr("Copied code") .. " · " .. Count .. " " .. Library.Tr(Count == 1 and "map" or "maps"), nil, 4)
            else
                Library:Notify("Placement", Library.Tr("Export failed"), nil, 4)
            end
        end)
    end
    CodeLabels()
    Hologram.CodeLabels = CodeLabels

    local Close = New("TextButton", { Parent = Sidebar, AutoButtonColor = false, Text = "", BackgroundColor3 = RX.Row, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 11), Size = UDim2.new(0, 26, 0, 26) }, { Round(7) })
    for _, Angle in ipairs({ 45, -45 }) do
        New("Frame", { Parent = Close, BorderSizePixel = 0, BackgroundColor3 = RX.Text, BackgroundTransparency = 0.3, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 11, 0, 2), Rotation = Angle }, { Round(9999) })
    end
    Hover(Close, RX.Row, RX.Hover)
    Close.MouseButton1Click:Connect(Hologram.Close)

    local Markers, Rows, Ranges, Selected, Index, Dragging, Panning, Moved, Pulse = { }, { }, { }, "1", 1, nil, nil, false, nil
    local Area = Config().PlacementArea ~= false

    local Switch, Knob, Paint
    local function Changed()
        SaveConfiguration()
        if Hologram.CodeLabels then pcall(Hologram.CodeLabels) end
        Paint()
        Hologram.Render()
        if Macro.UpdatePlacementInfo then pcall(Macro.UpdatePlacementInfo) end
    end

    local function SetAll(U, V)
        local X, Z = Hologram.FromUV(Map, U, V)
        local Any = false
        for Slot = 1, Hologram.SlotCount do if Team[tostring(Slot)] then Any = true break end end
        for Slot = 1, Hologram.SlotCount do
            local Key = tostring(Slot)
            if (Team[Key] or not Any) and not Locks[World .. "|" .. Key] then
                local Spots = Hologram.Spots(World, Key)
                Spots[1] = { math.floor(X * 100 + 0.5) / 100, math.floor(Z * 100 + 0.5) / 100 }
                Hologram.SetSpots(World, Key, Spots)
            end
        end
        Changed()
    end

    local function Set(Key, I, U, V)
        if Locks[World .. "|" .. Key] then return end
        local X, Z = Hologram.FromUV(Map, U, V)
        local Spots = Hologram.Spots(World, Key)
        Spots[math.min(I, #Spots + 1)] = { math.floor(X * 100 + 0.5) / 100, math.floor(Z * 100 + 0.5) / 100 }
        Hologram.SetSpots(World, Key, Spots)
        Changed()
    end

    local function RemoveSpot(Key, I)
        if Locks[World .. "|" .. Key] then return end
        local Spots = Hologram.Spots(World, Key)
        table.remove(Spots, I)
        Hologram.SetSpots(World, Key, Spots)
        if Key == Selected then Index = math.max(1, math.min(Index, #Spots)) end
        Changed()
    end

    local function Remove(Keys)
        for _, Key in ipairs(Keys) do
            if not Locks[World .. "|" .. Key] then
                Points[Key] = nil
                Hologram.Extra(World)[Key] = nil
            end
        end
        Changed()
    end

    local function MakeMarker(Key, I)
        local Color = Hologram.Colors[tonumber(Key)]
        local AreaCircle = New("Frame", { Parent = Content, BackgroundColor3 = Color, BackgroundTransparency = 0.88, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 60, Visible = false },
            { Round(9999), New("UIStroke", { Color = Color, Thickness = 1, Transparency = 0.5 }) })
        local Button = New("TextButton", { Parent = Content, AutoButtonColor = false, Text = "", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 40, 0, 40), ZIndex = 66, Visible = false })
        local Halo = New("Frame", { Parent = Button, BackgroundColor3 = Color, BackgroundTransparency = 0.88, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 38, 0, 38), ZIndex = 64 }, { Round(9999) })
        local Ring = New("Frame", { Parent = Button, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 26, 0, 26), ZIndex = 65, Visible = false }, { Round(9999) })
        local RingStroke = New("UIStroke", { Parent = Ring, Color = Color, Thickness = 2, Transparency = 1 })
        local Orbit = New("Frame", { Parent = Button, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 30, 0, 30), ZIndex = 66 },
            { Round(9999), New("UIStroke", { Color = Color, Thickness = 1.5, Transparency = 0.45 }) })
        local Dot = New("Frame", { Parent = Button, BackgroundColor3 = RX.Bg, BackgroundTransparency = 0.08, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 21, 0, 21), ZIndex = 67 }, { Round(9999) })
        local DotStroke = New("UIStroke", { Parent = Dot, Color = Color, Thickness = 2 })
        local MarkLabel = Text({ Parent = Dot, Text = Key, FontFace = DC.Bold, TextSize = 12, TextColor3 = Color, ZIndex = 68, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 1, 0) })
        local Sub = New("Frame", { Parent = Dot, BackgroundColor3 = Color, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -1, 1, -1), Size = UDim2.new(0, 12, 0, 12), ZIndex = 69, Visible = false },
            { Round(9999), New("UIStroke", { Color = RX.Bg, Thickness = 1.5 }) })
        Text({ Parent = Sub, Text = tostring(I), FontFace = DC.Bold, TextSize = 9, TextColor3 = RX.Bg, ZIndex = 70, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 1, 0) })
        local Marker = { Button = Button, Halo = Halo, Ring = Ring, RingStroke = RingStroke, Orbit = Orbit, Dot = Dot, Stroke = DotStroke, Label = MarkLabel, Sub = Sub, Area = AreaCircle }
        Button.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                if Selected ~= "All" then Selected, Index = Key, I end
                if Selected == "All" or not Locks[World .. "|" .. Key] then Dragging = { Key, I } end
                Paint()
            elseif Input.UserInputType == Enum.UserInputType.MouseButton2 and Manual then
                RemoveSpot(Key, I)
            end
        end)
        Markers[Key][I] = Marker
        return Marker
    end

    task.spawn(function()
        while Gui.Parent do
            local Marker = Pulse
            if Marker and Marker.Ring.Visible then
                Marker.Ring.Size, Marker.RingStroke.Transparency = UDim2.new(0, 26, 0, 26), 0.2
                game:GetService("TweenService"):Create(Marker.Ring, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(0, 56, 0, 56) }):Play()
                game:GetService("TweenService"):Create(Marker.RingStroke, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1 }):Play()
            end
            task.wait(1.2)
        end
    end)

    function Paint()
        Pulse = nil
        for Slot = 1, Hologram.SlotCount do
            local Key = tostring(Slot)
            local Spots = Hologram.Spots(World, Key)
            local Shown = Manual and #Spots or math.min(#Spots, 1)
            for I = 1, math.max(Shown, #Markers[Key]) do
                local Marker = Markers[Key][I] or MakeMarker(Key, I)
                local Point = I <= Shown and Spots[I] or nil
                local On = (Key == Selected and I == Index) or (Selected == "All" and I == 1)
                Marker.Button.Visible = Point ~= nil
                if Point then Marker.Button.Position = UDim2.fromScale(Hologram.ToUV(Map, Point[1], Point[2])) end
                Tween(Marker.Dot, { Size = On and UDim2.new(0, 26, 0, 26) or UDim2.new(0, 21, 0, 21) })
                Tween(Marker.Orbit, { Size = On and UDim2.new(0, 37, 0, 37) or UDim2.new(0, 30, 0, 30) })
                Marker.Stroke.Thickness = On and 2.5 or 2
                Marker.Label.TextSize = On and 14 or 12
                Marker.Halo.BackgroundTransparency = On and 0.75 or 0.88
                Marker.Button.ZIndex = On and 70 or 66
                Marker.Ring.Visible = On
                Marker.Sub.Visible = Manual and Shown > 1
                if On and Point then Pulse = Marker end
                local Reach = Ranges[Key]
                Marker.Area.Visible = Area and Reach ~= nil and Point ~= nil
                if Reach and Point then
                    local U, V = Hologram.ToUV(Map, Point[1], Point[2])
                    local U1, V1 = Hologram.ToUV(Map, Point[1], Point[2] + Reach)
                    local U2, V2 = Hologram.ToUV(Map, Point[1] + Reach, Point[2])
                    Marker.Area.Size = UDim2.fromScale(2 * math.max(math.abs(U1 - U), math.abs(U2 - U)), 2 * math.max(math.abs(V1 - V), math.abs(V2 - V)))
                    Marker.Area.Position = Marker.Button.Position
                end
            end
        end
        if Hologram.AllButton then
            local All = Selected == "All"
            Tween(Hologram.AllButton, { BackgroundColor3 = All and RX.Text or RX.Raised, TextColor3 = All and RX.Bg or RX.Text })
        end
        for Key, Row in pairs(Rows) do
            local On, Spots = Key == Selected or (Selected == "All" and Team[Key] ~= nil), Hologram.Spots(World, Key)
            local Point = Spots[1]
            Tween(Row.Frame, { BackgroundTransparency = On and 0 or 1 })
            Tween(Row.Stroke, { Transparency = On and 0.35 or 1 })
            if Manual then
                Row.Coords.Text = #Spots > 0 and ('<font color="%s">%d</font> %s'):format(Hex(Row.Color), #Spots, Library.Tr("spots"))
                    or ('<font color="rgb(110, 110, 118)">%s</font>'):format(Library.Tr("Not set"))
            else
                Row.Coords.Text = type(Point) == "table"
                    and ('<font color="%s">X</font> %d  <font color="%s">Z</font> %d'):format(Hex(RX.X), Point[1], Hex(RX.Z), Point[2])
                    or ('<font color="rgb(110, 110, 118)">%s</font>'):format(Library.Tr("Not set"))
            end
            local Locked = Locks[World .. "|" .. Key] == true
            Row.Lock.Image = Locked and "rbxassetid://10723434711" or "rbxassetid://10747366027"
            Row.Lock.ImageColor3 = Locked and Row.Color or RX.Text
            Row.Lock.ImageTransparency = Locked and 0 or 0.6
            Row.Delete.Visible = type(Point) == "table" and not Locked
            Row.Plus.Visible = Manual and not Locked
        end
        if Switch then
            Tween(Switch, { BackgroundColor3 = Area and RX.Text or RX.Hover })
            Tween(Knob, { Position = Area and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0), BackgroundColor3 = Area and RX.Bg or RX.Text })
        end
    end

    Text({ Parent = Sidebar, Text = string.upper(Library.Tr("Units")), FontFace = DC.Bold, TextSize = 10, TextTransparency = 0.55, Position = UDim2.new(0, 14, 0, 122), Size = UDim2.new(0.5, 0, 0, 22) })
    local AllButton = New("TextButton", { Parent = Sidebar, AutoButtonColor = false, Text = Library.Tr("Select all"), FontFace = DC.Bold, TextSize = 11, TextColor3 = RX.Text,
        BackgroundColor3 = RX.Raised, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 122), Size = UDim2.new(0, 0, 0, 22), AutomaticSize = Enum.AutomaticSize.X },
        { Round(9999), New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })
    AllButton.MouseEnter:Connect(function() if Selected ~= "All" then Tween(AllButton, { BackgroundColor3 = RX.Hover }) end end)
    AllButton.MouseLeave:Connect(function() if Selected ~= "All" then Tween(AllButton, { BackgroundColor3 = RX.Raised }) end end)
    Hologram.AllButton = AllButton
    AllButton.MouseButton1Click:Connect(function()
        if Selected == "All" then Selected, Index = "1", 1 else Selected, Index = "All", 1 end
        Paint()
        if Selected == "All" then Library:Notify("Placement", Library.Tr("Click the map to put every unit on one spot"), nil, 3) end
    end)

    for Slot = 1, Hologram.SlotCount do
        local Key, Color = tostring(Slot), Hologram.Colors[Slot]
        local Unit = Team[Key]
        Markers[Key] = { }
        Ranges[Key] = Unit and Hologram.Range(Unit.Id)

        local Row = New("TextButton", { Parent = List, LayoutOrder = Slot, AutoButtonColor = false, Text = "", BackgroundColor3 = RX.Raised, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 42) }, { Round(8) })
        local RowStroke = New("UIStroke", { Parent = Row, Color = Color, Thickness = 1, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
        local Number = New("Frame", { Parent = Row, BackgroundColor3 = RX.Bg, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 9, 0.5, 0), Size = UDim2.new(0, 24, 0, 24) },
            { Round(9999), New("UIStroke", { Color = Color, Thickness = 2 }) })
        Text({ Parent = Number, Text = Key, FontFace = DC.Bold, TextSize = 13, TextColor3 = Color, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 1, 0) })
        local Room = Manual and -122 or -98
        Text({ Parent = Row, Text = Unit and Unit.Id or (Library.Tr("Slot") .. " " .. Key), TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.new(0, 42, 0, 6), Size = UDim2.new(1, Room, 0, 15) })
        local Coords = Text({ Parent = Row, Text = "", RichText = true, TextSize = 11, TextColor3 = Color3.fromRGB(215, 215, 220), Position = UDim2.new(0, 42, 0, 23), Size = UDim2.new(1, Room, 0, 13) })
        local Plus = New("TextButton", { Parent = Row, AutoButtonColor = false, Text = "", BackgroundColor3 = RX.Hover, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -57, 0.5, 0), Size = UDim2.new(0, 24, 0, 24), Visible = false }, { Round(6) })
        local PlusLines = { }
        for _, Angle in ipairs({ 0, 90 }) do
            table.insert(PlusLines, New("Frame", { Parent = Plus, BorderSizePixel = 0, BackgroundColor3 = RX.Text, BackgroundTransparency = 0.4, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 10, 0, 1.5), Rotation = Angle }, { Round(9999) }))
        end
        Plus.MouseEnter:Connect(function()
            Tween(Plus, { BackgroundTransparency = 0 })
            for _, Line in ipairs(PlusLines) do Tween(Line, { BackgroundColor3 = Color, BackgroundTransparency = 0 }) end
        end)
        Plus.MouseLeave:Connect(function()
            Tween(Plus, { BackgroundTransparency = 1 })
            for _, Line in ipairs(PlusLines) do Tween(Line, { BackgroundColor3 = RX.Text, BackgroundTransparency = 0.4 }) end
        end)
        Plus.MouseButton1Click:Connect(function()
            if Locks[World .. "|" .. Key] then return end
            local Spots = Hologram.Spots(World, Key)
            local Last = Spots[#Spots]
            local U, V
            if Last then
                U, V = Hologram.ToUV(Map, Last[1], Last[2])
                U = math.clamp(U + 26 / Content.AbsoluteSize.X, 0, 1)
            else
                local Middle = (Frame.AbsolutePosition + Frame.AbsoluteSize / 2 - Content.AbsolutePosition) / Content.AbsoluteSize
                U, V = math.clamp(Middle.X, 0, 1), math.clamp(Middle.Y, 0, 1)
            end
            Selected, Index = Key, #Spots + 1
            Set(Key, Index, U, V)
        end)
        local Lock = New("TextButton", { Parent = Row, AutoButtonColor = false, Text = "", BackgroundColor3 = RX.Hover, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -5, 0.5, 0), Size = UDim2.new(0, 24, 0, 24) }, { Round(6) })
        local LockIcon = New("ImageLabel", { Parent = Lock, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 15, 0, 15) })
        Lock.MouseEnter:Connect(function() Tween(Lock, { BackgroundTransparency = 0 }) end)
        Lock.MouseLeave:Connect(function() Tween(Lock, { BackgroundTransparency = 1 }) end)
        Lock.MouseButton1Click:Connect(function()
            local Id = World .. "|" .. Key
            Locks[Id] = not Locks[Id] or nil
            SaveConfiguration()
            Paint()
        end)
        local Delete = New("TextButton", { Parent = Row, AutoButtonColor = false, Text = "", BackgroundColor3 = RX.Hover, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -31, 0.5, 0), Size = UDim2.new(0, 24, 0, 24), Visible = false }, { Round(6) })
        local Cross = { }
        for _, Angle in ipairs({ 45, -45 }) do
            table.insert(Cross, New("Frame", { Parent = Delete, BorderSizePixel = 0, BackgroundColor3 = RX.Text, BackgroundTransparency = 0.4, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 10, 0, 1.5), Rotation = Angle }, { Round(9999) }))
        end
        Delete.MouseEnter:Connect(function()
            Tween(Delete, { BackgroundTransparency = 0 })
            for _, Line in ipairs(Cross) do Tween(Line, { BackgroundColor3 = DC.Danger, BackgroundTransparency = 0 }) end
        end)
        Delete.MouseLeave:Connect(function()
            Tween(Delete, { BackgroundTransparency = 1 })
            for _, Line in ipairs(Cross) do Tween(Line, { BackgroundColor3 = RX.Text, BackgroundTransparency = 0.4 }) end
        end)
        Delete.MouseButton1Click:Connect(function() Remove({ Key }) end)
        Rows[Key] = { Frame = Row, Stroke = RowStroke, Coords = Coords, Lock = LockIcon, Delete = Delete, Plus = Plus, Color = Color }
        local function Lit() return Key == Selected or (Selected == "All" and Team[Key] ~= nil) end
        Row.MouseEnter:Connect(function() if not Lit() then Tween(Row, { BackgroundTransparency = 0.5 }) end end)
        Row.MouseLeave:Connect(function() if not Lit() then Tween(Row, { BackgroundTransparency = 1 }) end end)
        Row.MouseButton1Click:Connect(function()
            Selected, Index = Key, 1
            Paint()
        end)
    end

    local Tools = New("Frame", { Parent = Sidebar, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -10), Size = UDim2.new(1, -20, 0, Hologram.ToolsHeight(3) - 10) })
    New("Frame", { Parent = Tools, BorderSizePixel = 0, BackgroundColor3 = RX.Raised, Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, 0, 0, 1) })
    Text({ Parent = Tools, Text = string.upper(Library.Tr("Tools")), FontFace = DC.Bold, TextSize = 10, TextTransparency = 0.55, Position = UDim2.new(0, 4, 0, 8), Size = UDim2.new(1, 0, 0, 16) })
    local ToolGrid = New("Frame", { Parent = Tools, BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, 30), Size = UDim2.new(1, 0, 1, -30) })
    local ClearButton = New("TextButton", { Parent = ToolGrid, AutoButtonColor = false, Text = Library.Tr("Clear all"), FontFace = DC.Font, TextSize = 12, TextColor3 = DC.Danger,
        TextWrapped = true, BackgroundColor3 = RX.Raised, Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(0.5, -4, 0, 32) }, { Round(7) })
    Hover(ClearButton, RX.Raised, RX.Hover)
    local Armed = 0
    ClearButton.MouseButton1Click:Connect(function()
        if os.clock() - Armed > 2.5 then
            Armed = os.clock()
            ClearButton.Text = Library.Tr("Click again to clear")
            task.delay(2.5, function()
                if os.clock() - Armed >= 2.5 and ClearButton.Parent then ClearButton.Text = Library.Tr("Clear all") end
            end)
            return
        end
        Armed = 0
        ClearButton.Text = Library.Tr("Clear all")
        Remove({ "1", "2", "3", "4", "5" })
    end)
    local AreaButton = New("TextButton", { Parent = ToolGrid, AutoButtonColor = false, Text = "", BackgroundColor3 = RX.Raised, Position = UDim2.new(0.5, 4, 0, 0), Size = UDim2.new(0.5, -4, 0, 32) }, { Round(7) })
    local RulesButton = New("TextButton", { Parent = ToolGrid, AutoButtonColor = false, Text = Library.Tr("Unit Config"), FontFace = DC.Font, TextSize = 12, TextColor3 = RX.Text, BackgroundColor3 = RX.Raised,
        Position = UDim2.new(0, 0, 0, 40), Size = UDim2.new(1, 0, 0, 32) }, { Round(7) })
    Hover(RulesButton, RX.Raised, RX.Hover)
    RulesButton.MouseButton1Click:Connect(function()
        Hologram.Close()
        Popup.Open(Hologram.UnitConfig)
    end)
    Text({ Parent = AreaButton, Text = Library.Tr("Area"), TextSize = 12, Position = UDim2.new(0, 10, 0, 0), Size = UDim2.new(1, -50, 1, 0) })
    Switch = New("Frame", { Parent = AreaButton, BackgroundColor3 = Area and RX.Text or RX.Hover, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0), Size = UDim2.new(0, 32, 0, 18) }, { Round(9999) })
    Knob = New("Frame", { Parent = Switch, BackgroundColor3 = Area and RX.Bg or RX.Text, AnchorPoint = Vector2.new(0, 0.5), Position = Area and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0), Size = UDim2.new(0, 14, 0, 14) }, { Round(9999) })
    Hover(AreaButton, RX.Raised, RX.Hover)
    AreaButton.MouseButton1Click:Connect(function()
        Area = not Area
        Config().PlacementArea = Area
        SaveConfiguration()
        Paint()
    end)

    Menu.MouseButton1Click:Connect(function()
        local Old = Win:FindFirstChild("\1")
        if Old then Old:Destroy() return end
        local Holder = New("Frame", { Parent = Win, Name = "\1", BackgroundColor3 = RX.Bg, ZIndex = 90, Position = UDim2.new(0, 10, 0, 80), Size = UDim2.new(0, Side - 20, 0, 300) },
            { Round(8), New("UIStroke", { Color = RX.Raised, Thickness = 1 }) })
        local Search = New("TextBox", { Parent = Holder, Text = "", PlaceholderText = Library.Tr("Search maps"), ClearTextOnFocus = false, FontFace = DC.Font, TextSize = 13, TextColor3 = RX.Text, PlaceholderColor3 = RX.Text,
            TextXAlignment = Enum.TextXAlignment.Left, BackgroundColor3 = RX.Raised, ZIndex = 91, Position = UDim2.new(0, 4, 0, 4), Size = UDim2.new(1, -8, 0, 26) },
            { Round(6), New("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }) })
        local Drop = New("ScrollingFrame", {
            Parent = Holder, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 90, Position = UDim2.new(0, 0, 0, 32), Size = UDim2.new(1, 0, 1, -32),
            ScrollBarThickness = 2, ScrollBarImageColor3 = RX.Raised, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
        }, { New("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }), New("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }) })
        local Names, Picks = { }, { }
        for Id, Each in pairs(Hologram.Maps) do if Each.Image then table.insert(Names, { Id, Each.Name }) end end
        table.sort(Names, function(A, B) return A[2] < B[2] end)
        Search:GetPropertyChangedSignal("Text"):Connect(function()
            local Find = Search.Text:lower()
            for _, Pick in ipairs(Picks) do Pick[1].Visible = Find == "" or Pick[2]:lower():find(Find, 1, true) ~= nil end
            Drop.CanvasPosition = Vector2.zero
        end)
        task.defer(function() if Search.Parent then Search:CaptureFocus() end end)
        for Order, Each in ipairs(Names) do
            local Pick = New("TextButton", { Parent = Drop, LayoutOrder = Order, AutoButtonColor = false, Text = "  " .. Each[2], FontFace = DC.Font, TextSize = 13, TextColor3 = Each[1] == World and RX.X or RX.Text, TextXAlignment = Enum.TextXAlignment.Left, BackgroundColor3 = RX.Raised, BackgroundTransparency = 1, ZIndex = 91, Size = UDim2.new(1, 0, 0, 26) }, { Round(5) })
            table.insert(Picks, { Pick, Each[2] })
            Pick.MouseEnter:Connect(function() Tween(Pick, { BackgroundTransparency = 0 }) end)
            Pick.MouseLeave:Connect(function() Tween(Pick, { BackgroundTransparency = 1 }) end)
            Pick.MouseButton1Click:Connect(function()
                Config().PlacementMap = Each[1]
                SaveConfiguration()
                if Macro.UpdatePlacementInfo then pcall(Macro.UpdatePlacementInfo) end
                Hologram.Open(Each[1])
            end)
        end
    end)

    Shade.MouseButton1Click:Connect(function()
        local At, Min = Mouse(), Win.AbsolutePosition
        local Max = Min + Win.AbsoluteSize
        if At.X >= Min.X and At.X <= Max.X and At.Y >= Min.Y and At.Y <= Max.Y then return end
        Hologram.Close()
    end)
    Content.InputBegan:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
            Panning, Moved = Mouse(), false
        end
    end)
    table.insert(Hologram.Conns, UIS.InputChanged:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseMovement or Input.UserInputType == Enum.UserInputType.Touch then
            if Dragging then
                local Marker = Markers[Dragging[1]][Dragging[2]]
                Marker.Button.Position = UDim2.fromScale(ToUV())
                Marker.Area.Position = Marker.Button.Position
            elseif Panning then
                local Now = Mouse()
                if (Now - Panning).Magnitude > 2 or Moved then
                    Moved = true
                    Pan = Pan + (Now - Panning) / Ratio()
                    Panning = Now
                    Apply()
                end
            end
        elseif Input.UserInputType == Enum.UserInputType.MouseWheel and Inside() then
            ZoomTo(Goal * (Input.Position.Z > 0 and 1.2 or 1 / 1.2), Mouse())
        end
    end))
    table.insert(Hologram.Conns, UIS.InputEnded:Connect(function(Input)
        if not (Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch) then return end
        if Dragging then
            local Each = Dragging
            Dragging = nil
            if Selected == "All" then SetAll(ToUV()) else Set(Each[1], Each[2], ToUV()) end
        elseif Panning and not Moved and Inside() then
            if Selected == "All" then SetAll(ToUV()) else Set(Selected, Manual and Index or 1, ToUV()) end
        end
        Panning = nil
    end))
    local Grab
    Win.InputBegan:Connect(function(Input)
        local At = Mouse() - Win.AbsolutePosition
        if Input.UserInputType == Enum.UserInputType.MouseButton1 and At.Y < 42 * Scale.Scale and At.X < (Side - 44) * Scale.Scale then
            Grab = { Mouse(), Win.Position }
        end
    end)
    table.insert(Hologram.Conns, UIS.InputChanged:Connect(function(Input)
        if Grab and Input.UserInputType == Enum.UserInputType.MouseMovement then
            local Delta = Mouse() - Grab[1]
            Win.Position = Grab[2] + UDim2.new(0, Delta.X, 0, Delta.Y)
        end
    end))
    table.insert(Hologram.Conns, UIS.InputEnded:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseButton1 then Grab = nil end
    end))

    Hologram.Repaint = function(Changed) if Changed == World then Paint() end end

    for Slot = 1, Hologram.SlotCount do
        if type(Points[tostring(Slot)]) == "table" then Selected = tostring(Slot) break end
    end
    Apply()
    Paint()
end

---- Hologram Config (ผู้ใช้ 2026-11-05: ตั้งวงในหน้าต่าง config แยกแบบ Card Config / ไม่มี Status ในหน้า Hologram Auto Play) ----
local HoloConfig = { Title = "Hologram", Subtitle = "Two circles along the enemy path", Renders = { } }
do
    local Input = game:GetService("UserInputService")
    local Notes = {
        Attack = "Attackers. Placed nearest the circle center first, then outward to the edge",
        Farm = "Money units. 100% keeps them by your base",
    }
    local function Pressed(Each) return Each.UserInputType == Enum.UserInputType.MouseButton1 or Each.UserInputType == Enum.UserInputType.Touch end
    local function Moved(Each) return Each.UserInputType == Enum.UserInputType.MouseMovement or Each.UserInputType == Enum.UserInputType.Touch end
    local function Drag(Hit, Bar, OnValue)
        local Dragging = false
        local function Apply(X) OnValue(math.clamp((X - Bar.AbsolutePosition.X) / math.max(Bar.AbsoluteSize.X, 1), 0, 1)) end
        Hit.InputBegan:Connect(function(Each) if Pressed(Each) then Dragging = true Apply(Each.Position.X) end end)
        TrackConnection(Input.InputChanged:Connect(function(Each) if Dragging and Moved(Each) then Apply(Each.Position.X) end end))
        TrackConnection(Input.InputEnded:Connect(function(Each) if Pressed(Each) then Dragging = false end end))
    end
    local function Set(Name, Field, Value)
        local Key = "Holo" .. Name .. Field
        if Config()[Key] == Value then return end
        Config()[Key] = Value
        SaveConfiguration()
        table.clear(Event.QuickWait)
        pcall(Event.DrawZones)
        for _, Render in pairs(HoloConfig.Renders) do pcall(Render) end
    end
    local MapSize, Column = 380, 392
    local function Row(Parent, Y, Height, Title, Description)
        local Frame = New("Frame", { Parent = Parent, BackgroundColor3 = RX.Raised, Position = UDim2.new(0, Column, 0, Y), Size = UDim2.new(1, -Column - 6, 0, Height) }, { Round(10), Border() })
        Label({ Parent = Frame, Text = Title, FontFace = DC.Bold, TextSize = 13, Position = UDim2.new(0, 14, 0, 10), Size = UDim2.new(1, -90, 0, 18) })
        Label({ Parent = Frame, Text = Description, TextSize = 11, TextColor3 = DC.Dim, TextWrapped = true, Position = UDim2.new(0, 14, 0, 28), Size = UDim2.new(1, -28, 0, 16) })
        return Frame
    end
    local function Slider(Frame, Zone, Field, Min, Max, Suffix)
        local Value = Label({ Parent = Frame, FontFace = DC.Bold, TextSize = 13, TextColor3 = RX.Text, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 10), Size = UDim2.new(0, 80, 0, 18) })
        local Hit = New("TextButton", { Parent = Frame, AutoButtonColor = false, Text = "", BackgroundTransparency = 1, Position = UDim2.new(0, 14, 1, -28), Size = UDim2.new(1, -28, 0, 20) })
        local Bar = New("Frame", { Parent = Hit, BackgroundColor3 = RX.Lift, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.new(1, 0, 0, 6) }, { Round(9999) })
        local Fill = New("Frame", { Parent = Bar, BackgroundColor3 = RX.Text, Size = UDim2.new(0, 0, 1, 0) }, { Round(9999) })
        local Knob = New("Frame", { Parent = Bar, BackgroundColor3 = RX.Text, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.new(0, 14, 0, 14), ZIndex = 2 },
            { Round(9999), New("UIStroke", { Color = RX.Bg, Thickness = 2 }) })
        Drag(Hit, Bar, function(Alpha) Set(Zone.Name, Field, math.floor(Min + Alpha * (Max - Min) + 0.5)) end)
        return function()
            local Current = math.clamp(select(Field == "Path" and 1 or 2, Event.ZoneConfig(Zone.Name)), Min, Max)
            local Alpha = (Current - Min) / (Max - Min)
            Tween(Fill, { Size = UDim2.new(Alpha, 0, 1, 0) }, 0.08)
            Tween(Knob, { Position = UDim2.new(Alpha, 0, 0.5, 0) }, 0.08)
            Value.Text = tostring(Current) .. Library.Tr(Suffix)
        end
    end
    local function MapList()
        local List = { }
        for World, Map in pairs(Hologram.Maps) do
            if Map.Image then table.insert(List, World) end
        end
        table.sort(List, function(A, B)
            local HasA, HasB = Event.CachedLanes(A) ~= nil, Event.CachedLanes(B) ~= nil
            if HasA ~= HasB then return HasA end
            return Hologram.Maps[A].Name < Hologram.Maps[B].Name
        end)
        return List
    end
    local function MapView(Page, Zone)
        local Card = New("Frame", { Parent = Page, BackgroundColor3 = RX.Bg, Position = UDim2.new(0, 0, 0, 34), Size = UDim2.new(0, MapSize, 0, MapSize), ClipsDescendants = true }, { Round(10), Border() })
        local Image = New("ImageButton", { Parent = Card, AutoButtonColor = false, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Stretch, Size = UDim2.fromOffset(MapSize, MapSize) })
        local Zoom, Goal, Pan, ShownWorld, Draw = 1, 1, Vector2.zero, nil, nil
        local Anchor = Vector2.new(MapSize / 2, MapSize / 2)
        local Layer = New("Frame", { Parent = Image, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0) })
        local Empty = Label({ Parent = Card, Text = "", TextSize = 12, TextColor3 = DC.Dim, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.new(0, 30, 0, 0), Size = UDim2.new(1, -60, 1, 0), ZIndex = 3 })
        local Bar = New("Frame", { Parent = Card, BackgroundColor3 = RX.Bg, BackgroundTransparency = 0.1, Position = UDim2.new(0, 8, 0, 8), Size = UDim2.new(1, -16, 0, 28), ZIndex = 5 }, { Round(8), Border() })
        local Name = Label({ Parent = Bar, FontFace = DC.Bold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Center, Position = UDim2.new(0, 32, 0, 0), Size = UDim2.new(1, -64, 1, 0), ZIndex = 6, TextTruncate = Enum.TextTruncate.AtEnd })
        local Hint = Label({ Parent = Card, Text = "Drag to move the circle · Scroll to zoom · Right-drag to pan", TextSize = 10, TextColor3 = RX.Text, TextTransparency = 0.25, TextXAlignment = Enum.TextXAlignment.Center,
            TextTruncate = Enum.TextTruncate.AtEnd, BackgroundTransparency = 0.25, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), Size = UDim2.new(1, -128, 0, 26), ZIndex = 5 })
        local Zoomer = New("Frame", { Parent = Card, BackgroundColor3 = RX.Bg, BackgroundTransparency = 0.1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -8), Size = UDim2.new(0, 0, 0, 26), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 5 },
            { Round(8), Border(), New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }),
              New("UIPadding", { PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 2) }) })
        local ZoomLabel
        local function Place()
            local Size = MapSize * Zoom
            Pan = Vector2.new(math.clamp(Pan.X, MapSize - Size, 0), math.clamp(Pan.Y, MapSize - Size, 0))
            Image.Size = UDim2.fromOffset(Size, Size)
            Image.Position = UDim2.fromOffset(Pan.X, Pan.Y)
            if ZoomLabel then ZoomLabel.Text = math.floor(Zoom * 100 + 0.5) .. "%" end
        end
        local function ZoomAt(Value, Local)
            Goal = math.clamp(Value, 1, 4)
            Anchor = Local
        end
        TrackConnection(game:GetService("RunService").RenderStepped:Connect(function(Delta)
            if math.abs(Goal - Zoom) < 0.0005 then return end
            local Point = (Anchor - Pan) / Zoom
            Zoom = math.abs(Goal - Zoom) < 0.002 and Goal or Zoom + (Goal - Zoom) * (1 - math.exp(-Delta * 14))
            Pan = Anchor - Point * Zoom
            Place()
        end))
        local function Ratio() return Card.AbsoluteSize.X / MapSize end
        local function FocusPoint()
            local World = HoloConfig.World
            local Map, Lanes = World and Hologram.Maps[World], World and Event.CachedLanes(World)
            local Center = Map and Lanes and Event.PathPoint(Lanes[1], (Event.ZoneConfig(Zone.Name)))
            if not Center then return Vector2.new(MapSize / 2, MapSize / 2) end
            local U, V = Hologram.ToUV(Map, Center.X, Center.Z)
            return Pan + Vector2.new(U, V) * MapSize * Zoom
        end
        for Order, Each in ipairs({ { "−", 1 / 1.25 }, { "%", 0 }, { "+", 1.25 } }) do
            if Each[1] == "%" then
                ZoomLabel = Label({ Parent = Zoomer, LayoutOrder = Order, Text = "100%", TextSize = 11, TextColor3 = RX.Text, TextTransparency = 0.3, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(0, 40, 1, 0), ZIndex = 6 })
            else
                local Button = New("TextButton", { Parent = Zoomer, LayoutOrder = Order, AutoButtonColor = false, Text = Each[1], FontFace = DC.Bold, TextSize = 16, TextColor3 = RX.Text, BackgroundColor3 = RX.Hover, BackgroundTransparency = 1, Size = UDim2.new(0, 24, 0, 22), ZIndex = 6 }, { Round(6) })
                Button.MouseEnter:Connect(function() Tween(Button, { BackgroundTransparency = 0 }) end)
                Button.MouseLeave:Connect(function() Tween(Button, { BackgroundTransparency = 1 }) end)
                Button.MouseButton1Click:Connect(function() ZoomAt(Goal * Each[2], FocusPoint()) end)
            end
        end
        Hint.BackgroundColor3, Hint.BackgroundTransparency = RX.Bg, 0.25
        Round(6).Parent = Hint
        for Index, Each in ipairs({ { "‹", 0, -1 }, { "›", 1, 1 } }) do
            local Button = New("TextButton", { Parent = Bar, AutoButtonColor = false, BackgroundTransparency = 1, Text = Each[1], FontFace = DC.Bold, TextSize = 18, TextColor3 = DC.Muted,
                AnchorPoint = Vector2.new(Each[2], 0), Position = UDim2.new(Each[2], 0, 0, 0), Size = UDim2.new(0, 32, 1, 0), ZIndex = 6 })
            Button.MouseEnter:Connect(function() Tween(Button, { TextColor3 = RX.Text }) end)
            Button.MouseLeave:Connect(function() Tween(Button, { TextColor3 = DC.Muted }) end)
            Button.MouseButton1Click:Connect(function()
                local List = MapList()
                if #List == 0 then return end
                local At = table.find(List, HoloConfig.World) or 0
                HoloConfig.World = List[(At - 1 + Each[3]) % #List + 1]
                for _, Render in pairs(HoloConfig.Renders) do pcall(Render) end
            end)
        end
        local function Line(From, To, Color, Transparency, Thick)
            local Gap = To - From
            New("Frame", { Parent = Layer, BorderSizePixel = 0, BackgroundColor3 = Color, BackgroundTransparency = Transparency, AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale((From.X + To.X) / 2, (From.Y + To.Y) / 2), Size = UDim2.new(Gap.Magnitude, Thick, 0, Thick), Rotation = math.deg(math.atan2(Gap.Y, Gap.X)) }, { Round(9999) })
        end
        local function Current()
            local World = HoloConfig.World
            local Map = World and Hologram.Maps[World]
            local Lanes = World and Event.CachedLanes(World)
            return Map, Lanes
        end
        local Dragging = false
        local function Apply()
            local Map, Lanes = Current()
            if not (Map and Map.Image and Lanes) then return end
            local Rel = (Input:GetMouseLocation() - Image.AbsolutePosition) / Image.AbsoluteSize
            local X, Z = Hologram.FromUV(Map, math.clamp(Rel.X, 0, 1), math.clamp(Rel.Y, 0, 1))
            Set(Zone.Name, "Path", math.clamp(math.floor(Event.PathPercent(Lanes[1], X, Z) + 0.5), 1, 100))
        end
        local Panning
        local function Shown()
            local Object = Card
            while Object and Object:IsA("GuiObject") do
                if not Object.Visible then return false end
                Object = Object.Parent
            end
            return Card.AbsoluteSize.X > 0
        end
        local function Over()
            local At, Min = Input:GetMouseLocation(), Card.AbsolutePosition
            local Max = Min + Card.AbsoluteSize
            return At.X >= Min.X and At.X <= Max.X and At.Y >= Min.Y and At.Y <= Max.Y
        end
        local function LocalMouse() return (Input:GetMouseLocation() - Card.AbsolutePosition) / Ratio() end
        Image.InputBegan:Connect(function(Each)
            if Pressed(Each) then Dragging = true Apply() end
            if Each.UserInputType == Enum.UserInputType.MouseButton2 then Panning = Input:GetMouseLocation() end
        end)
        TrackConnection(Input.InputChanged:Connect(function(Each)
            if Dragging and Moved(Each) then Apply() end
            if Panning and Each.UserInputType == Enum.UserInputType.MouseMovement then
                local Now = Input:GetMouseLocation()
                Pan = Pan + (Now - Panning) / Ratio()
                Panning = Now
                Place()
            end
            if Each.UserInputType == Enum.UserInputType.MouseWheel and Shown() and Over() then
                ZoomAt(Goal * (Each.Position.Z > 0 and 1.2 or 1 / 1.2), LocalMouse())
            end
        end))
        TrackConnection(Input.InputEnded:Connect(function(Each)
            if Pressed(Each) then Dragging = false end
            if Each.UserInputType == Enum.UserInputType.MouseButton2 then Panning = nil end
        end))
        Draw = function()
            Layer:ClearAllChildren()
            local Map, Lanes = Current()
            if ShownWorld ~= HoloConfig.World then
                ShownWorld, Zoom, Goal, Pan = HoloConfig.World, 1, 1, Vector2.zero
                Place()
            end
            Name.Text = Map and Map.Name or Library.Tr("No map")
            Image.Image = Map and Map.Image and ("rbxassetid://" .. Map.Image) or ""
            local Ready = Map and Map.Image and Lanes
            Empty.Visible, Hint.Visible = not Ready, Ready and true or false
            Empty.Text = Library.Tr(not (Map and Map.Image) and "No map image" or "Play this map once to load its path")
            Image.ImageTransparency = Ready and 0 or 0.7
            if not Ready then return end
            local function UV(At)
                local U, V = Hologram.ToUV(Map, At.X, At.Z)
                return Vector2.new(U, V)
            end
            for _, Lane in ipairs(Lanes) do
                for Step = 1, #Lane - 1 do Line(UV(Lane[Step]), UV(Lane[Step + 1]), RX.Bg, 0.35, 7) end
                for Step = 1, #Lane - 1 do Line(UV(Lane[Step]), UV(Lane[Step + 1]), RX.Text, 0.15, 3) end
                local Start, Finish = UV(Lane[1]), UV(Lane[#Lane])
                New("Frame", { Parent = Layer, BackgroundColor3 = RX.Z, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(Start.X, Start.Y), Size = UDim2.fromOffset(12, 12), ZIndex = 2 },
                    { Round(9999), New("UIStroke", { Color = RX.Bg, Thickness = 2 }) })
                New("Frame", { Parent = Layer, BackgroundColor3 = RX.Text, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(Finish.X, Finish.Y), Size = UDim2.fromOffset(12, 12), Rotation = 45, ZIndex = 2 },
                    { Round(3), New("UIStroke", { Color = RX.Bg, Thickness = 2 }) })
            end
            for _, Other in ipairs(Event.Zones) do
                local Own = Other.Name == Zone.Name
                local Pct, Radius = Event.ZoneConfig(Other.Name)
                local Center = Event.PathPoint(Lanes[1], Pct)
                if Center then
                    local At = UV(Center)
                    local Size = (UV(Center + Vector3.new(Radius, 0, 0)) - At).Magnitude * 2
                    local Color = Other.Color
                    New("Frame", { Parent = Layer, BackgroundColor3 = Color, BackgroundTransparency = Own and 0.82 or 0.92, AnchorPoint = Vector2.new(0.5, 0.5),
                        Position = UDim2.fromScale(At.X, At.Y), Size = UDim2.fromScale(Size, Size), ZIndex = Own and 4 or 3 },
                        { Round(9999), New("UIStroke", { Color = Color, Thickness = 1, Transparency = Own and 0.2 or 0.6 }) })
                    local Scale = Own and 1 or 0.8
                    local Mark = New("Frame", { Parent = Layer, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(At.X, At.Y), Size = UDim2.fromOffset(40, 40), ZIndex = Own and 8 or 5 },
                        { New("UIScale", { Scale = Scale }) })
                    New("Frame", { Parent = Mark, BackgroundColor3 = Color, BackgroundTransparency = Own and 0.75 or 0.88, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(38, 38), ZIndex = Own and 8 or 5 }, { Round(9999) })
                    New("Frame", { Parent = Mark, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(30, 30), ZIndex = Own and 9 or 6 },
                        { Round(9999), New("UIStroke", { Color = Color, Thickness = 1.5, Transparency = Own and 0.45 or 0.7 }) })
                    if Own then
                        local Ring = New("Frame", { Parent = Mark, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(26, 26), ZIndex = 9 }, { Round(9999) })
                        local Stroke = New("UIStroke", { Parent = Ring, Color = Color, Thickness = 2, Transparency = 0.2 })
                        local Pulse = TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1)
                        game:GetService("TweenService"):Create(Ring, Pulse, { Size = UDim2.fromOffset(60, 60) }):Play()
                        game:GetService("TweenService"):Create(Stroke, Pulse, { Transparency = 1 }):Play()
                    end
                    local Dot = New("Frame", { Parent = Mark, BackgroundColor3 = RX.Bg, BackgroundTransparency = 0.08, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(21, 21), ZIndex = Own and 10 or 7 },
                        { Round(9999), New("UIStroke", { Color = Color, Thickness = 2, Transparency = Own and 0 or 0.3 }) })
                    New("TextLabel", { Parent = Dot, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), Text = string.sub(Other.Name, 1, 1), FontFace = DC.Bold, TextSize = 12, TextColor3 = Color, TextTransparency = Own and 0 or 0.3, ZIndex = Own and 11 or 8 })
                end
            end
        end
        return Draw
    end
    local function BuildZone(Page, Zone)
        PageHeader(Page, Notes[Zone.Name], "Reset", function()
            Set(Zone.Name, "Path", Zone.Path)
            Set(Zone.Name, "Size", Zone.Size)
        end, { RX.Hover, RX.Lift })
        local Renders = { MapView(Page, Zone) }
        table.insert(Renders, Slider(Row(Page, 34, 76, "Path Position", "1% is enemy spawn, 100% is your base"), Zone, "Path", 1, 100, "%"))
        table.insert(Renders, Slider(Row(Page, 118, 76, "Circle Size", "Radius of the circle"), Zone, "Size", 4, 40, " studs"))
        local Units = Row(Page, 202, 166, "Units in this circle", "Your team units that go here")
        local Rules = New("TextButton", { Parent = Page, AutoButtonColor = false, Text = Library.Tr("Unit Config"), FontFace = DC.Font, TextSize = 12, TextColor3 = RX.Text, BackgroundColor3 = RX.Raised,
            Position = UDim2.new(0, Column, 0, 376), Size = UDim2.new(1, -Column - 6, 0, 38) }, { Round(10), Border() })
        Rules.MouseEnter:Connect(function() Tween(Rules, { BackgroundColor3 = RX.Hover }) end)
        Rules.MouseLeave:Connect(function() Tween(Rules, { BackgroundColor3 = RX.Raised }) end)
        Rules.MouseButton1Click:Connect(function()
            Popup.Close(HoloConfig)
            task.defer(Popup.Open, Hologram.UnitConfig)
        end)
        local Names = Label({ Parent = Units, FontFace = DC.Bold, TextSize = 12, TextColor3 = RX.Text, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
            Position = UDim2.new(0, 14, 0, 52), Size = UDim2.new(1, -28, 1, -62) })
        table.insert(Renders, function()
            local List = { }
            for _, Unit in pairs(Hologram.Team()) do
                if Event.ZoneKind(Unit.Id) == Zone.Name then table.insert(List, Unit.Id) end
            end
            table.sort(List)
            Names.Text = #List > 0 and table.concat(List, "\n") or Library.Tr("None")
        end)
        HoloConfig.Renders[Zone.Name] = function() for _, Render in ipairs(Renders) do Render() end end
        HoloConfig.Renders[Zone.Name]()
    end
    function HoloConfig.MakeTabs()
        if not (HoloConfig.World and Hologram.Maps[HoloConfig.World]) then
            local Here = Hologram.HereWorld()
            HoloConfig.World = Here and Hologram.Maps[Here] and Here or MapList()[1]
        end
        local Tabs = { }
        for _, Zone in ipairs(Event.Zones) do table.insert(Tabs, { Zone.Name, function(Page) BuildZone(Page, Zone) end }) end
        return Tabs
    end
    function HoloConfig.OnShow(Name)
        if HoloConfig.Renders[Name] then pcall(HoloConfig.Renders[Name]) end
    end
    function HoloConfig.OnClose() table.clear(HoloConfig.Renders) end
end

---- Unit Config popup ----
Hologram.UnitConfig = { Title = "Unit Config", Subtitle = "Rules for each team slot", SideWidth = 190 }
do
    local State = Hologram.UnitConfig
    local Renders = { }
    local Gap, CardH = 8, 76
    local function Set(Slot, Key, Value)
        Hologram.Rule(Slot)[Key] = Value
        SaveConfiguration()
        table.clear(Event.QuickWait)
        if Renders[Slot] then pcall(Renders[Slot]) end
    end
    local function Card(Page, Column, Index, Title, Description)
        local Frame = New("Frame", { Parent = Page, BackgroundColor3 = RX.Raised,
            Position = UDim2.new((Column - 1) * 0.5, Column == 1 and 0 or Gap / 2, 0, 34 + (Index - 1) * (CardH + Gap)), Size = UDim2.new(0.5, -Gap / 2 - (Column == 2 and 6 or 0), 0, CardH) }, { Round(10), Border() })
        Label({ Parent = Frame, Text = Title, FontFace = DC.Bold, TextSize = 13, Position = UDim2.new(0, 14, 0, 10), Size = UDim2.new(1, -150, 0, 18) })
        local Note = Label({ Parent = Frame, Text = Description, TextSize = 11, TextColor3 = DC.Dim, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.new(0, 14, 0, 30), Size = UDim2.new(1, -150, 0, 40) })
        return Frame, Note
    end
    local function Stepper(Frame, Get, Put, Min, Max, Zero)
        local Box = New("Frame", { Parent = Frame, BackgroundColor3 = RX.Bg, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.new(0, 120, 0, 30) }, { Round(8), Border() })
        local Value = New("TextBox", { Parent = Box, BackgroundTransparency = 1, Text = "", ClearTextOnFocus = true, FontFace = DC.Bold, TextSize = 13, TextColor3 = RX.Text,
            Position = UDim2.new(0, 30, 0, 0), Size = UDim2.new(1, -60, 1, 0) })
        local function Step(By)
            local Now = Get()
            local Next
            if Now == nil then Next = By > 0 and Min or nil
            else
                Next = Now + By
                if Next < Min then Next = Zero and nil or Min end
            end
            if Next then Next = math.clamp(Next, Min, Max) end
            Put(Next)
        end
        for Index, Each in ipairs({ { "−", -1, 0 }, { "+", 1, 1 } }) do
            local Button = New("TextButton", { Parent = Box, AutoButtonColor = false, Text = Each[1], FontFace = DC.Bold, TextSize = 16, TextColor3 = RX.Text, BackgroundColor3 = RX.Hover, BackgroundTransparency = 1,
                AnchorPoint = Vector2.new(Each[3], 0.5), Position = UDim2.new(Each[3], Each[3] == 0 and 3 or -3, 0.5, 0), Size = UDim2.new(0, 24, 0, 24) }, { Round(6) })
            Button.MouseEnter:Connect(function() Tween(Button, { BackgroundTransparency = 0 }) end)
            Button.MouseLeave:Connect(function() Tween(Button, { BackgroundTransparency = 1 }) end)
            Button.MouseButton1Click:Connect(function() Step(Each[2]) end)
        end
        Value.FocusLost:Connect(function()
            local Number = tonumber((Value.Text:gsub("[^%d]", "")))
            if Number then Put(math.clamp(math.floor(Number), Min, Max)) elseif Zero then Put(nil) end
            Value.Text = Get() and tostring(Get()) or Library.Tr(Zero or "")
        end)
        return function(Dim)
            local Now = Get()
            Value.Text = Now and tostring(Now) or Library.Tr(Zero or "")
            Box.BackgroundTransparency = Dim and 0.6 or 0
            Value.TextTransparency = Dim and 0.6 or 0
        end
    end
    local function Segment(Frame, Options, Get, Put)
        local Box = New("Frame", { Parent = Frame, BackgroundColor3 = RX.Bg, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.new(0, 120, 0, 30) }, { Round(8), Border() })
        local Knob = New("Frame", { Parent = Box, BackgroundColor3 = RX.Lift, Size = UDim2.new(1 / #Options, -4, 1, -6), Position = UDim2.new(0, 2, 0, 3) }, { Round(6) })
        local Buttons = { }
        for Index, Option in ipairs(Options) do
            Buttons[Index] = New("TextButton", { Parent = Box, AutoButtonColor = false, BackgroundTransparency = 1, Text = Library.Tr(Option[2]), FontFace = DC.Bold, TextSize = 11, TextColor3 = RX.Text,
                Position = UDim2.new((Index - 1) / #Options, 0, 0, 0), Size = UDim2.new(1 / #Options, 0, 1, 0), ZIndex = 2 })
            Buttons[Index].MouseButton1Click:Connect(function() Put(Option[1]) end)
        end
        return function()
            local At = 1
            for Index, Option in ipairs(Options) do if Option[1] == Get() then At = Index end end
            Tween(Knob, { Position = UDim2.new((At - 1) / #Options, 2, 0, 3) }, 0.15)
            for Index, Button in ipairs(Buttons) do Button.TextTransparency = Index == At and 0 or 0.5 end
        end
    end
    local function Build(Page, Slot, Unit)
        local Name = Unit and Unit.Id or (Library.Tr("Slot") .. " " .. Slot)
        PageHeader(Page, Name .. "  ·  " .. Library.Tr("Used by Auto Placement, Quick Auto Play and Hologram Auto Play"), "Reset", function()
            local Rules = Config().UnitRules
            if type(Rules) == "table" then Rules[Slot] = nil end
            Set(Slot, "Order", nil)
        end, { RX.Hover, RX.Lift })
        local Paints = { }
        local function Field(Key) return function() return tonumber(Hologram.Rule(Slot)[Key]) end end
        local function Store(Key) return function(Value) Set(Slot, Key, Value) end end
        local Order = Card(Page, 1, 1, "Place Order", "Lower goes first. Auto keeps the usual order. Units take turns, one copy each round")
        table.insert(Paints, Stepper(Order, Field("Order"), Store("Order"), 1, 5, "Auto"))
        local Place = Card(Page, 1, 2, "Place From Wave", "Waits until this wave before placing this unit")
        table.insert(Paints, Stepper(Place, Field("PlaceWave"), Store("PlaceWave"), 1, 999))
        local Upgrade = Card(Page, 1, 3, "Upgrade From Wave", "Waits until this wave before upgrading this unit")
        table.insert(Paints, Stepper(Upgrade, Field("UpgradeWave"), Store("UpgradeWave"), 1, 999))
        local Max = Card(Page, 2, 1, "Max Upgrade", "Stops upgrading this unit at this level. Auto upgrades to max")
        table.insert(Paints, Stepper(Max, Field("MaxLevel"), Store("MaxLevel"), 1, 20, "Auto"))
        local Limit = Card(Page, 2, 2, "Max Placed", "How many of this unit to place. Auto uses the unit limit")
        table.insert(Paints, Stepper(Limit, Field("MaxPlaced"), Store("MaxPlaced"), 1, 15, "Auto"))
        Renders[Slot] = function() for _, Paint in ipairs(Paints) do Paint() end end
        Renders[Slot]()
    end
    function State.MakeTabs()
        local Team, Tabs = Hologram.Team(), { }
        for Slot = 1, Hologram.SlotCount do
            local Key = tostring(Slot)
            local Unit = Team[Key]
            table.insert(Tabs, { Slot .. "   " .. (Unit and Unit.Id or Library.Tr("Empty slot")), function(Page) Build(Page, Key, Unit) end })
        end
        State.Tab = Tabs[1][1]
        return Tabs
    end
    function State.OnShow() end
    function State.OnClose()
        table.clear(Renders)
        if State.Gui then task.defer(function() Popup.Destroy(State) end) end
    end
end

---- ============ Rewards / Units (lobby) ============ ----
local Lobby = { Codes = { "LStriderSpeaker", "Battlepass", "UTCM", "UpgradedTitanSpeakerman", "NewMaps", "Engineer" } }
Systems.Lobby = Lobby
Lobby.Rarities = { "Basic", "Uncommon", "Rare", "Epic", "Legendary" }

function Lobby.Data()
    local Ok, Data = pcall(function() return getrenv().shared.Modules.Replication.GetCurrentReplica().Data end)
    return Ok and type(Data) == "table" and Data or nil
end

function Lobby.Settings()
    local Root = Game.Config()
    return Root and Root.GameSettings or { }
end

function Lobby.Done(Quest)
    return type(Quest) == "table" and not Quest.RewardClaimed and (Quest.Completed == true or Quest.State == "Completed")
end

function Lobby.ClaimAll()
    local Data = Lobby.Data()
    if not Data then return 0 end
    local Count = 0
    for Category, Info in pairs(type(Data.ActiveQuests) == "table" and Data.ActiveQuests or { }) do
        for _, Quest in pairs(type(Info) == "table" and type(Info.Quests) == "table" and Info.Quests or { }) do
            if Lobby.Done(Quest) then
                Net.Invoke("CollectQuest", Quest.Id, Quest.QuestType or Category)
                Count = Count + 1
                task.wait(0.3)
            end
        end
    end
    local Pass = Data.Battlepass
    if type(Pass) == "table" then
        local Quests = type(Pass.PassQuests) == "table" and Pass.PassQuests.Quests
        for _, Quest in pairs(type(Quests) == "table" and Quests or { }) do
            if Lobby.Done(Quest) then
                Net.Invoke("CollectPassQuest", Quest.Id)
                Count = Count + 1
                task.wait(0.3)
            end
        end
        local Root = Game.Config()
        local Tiers = Root and type(Root.Battlepass) == "table" and Root.Battlepass.Tiers or { }
        for _ = 1, 40 do
            Pass = Lobby.Data() and Lobby.Data().Battlepass or Pass
            local Tier = tonumber(Pass.NextTier) or ((tonumber(Pass.CurrentTier) or 0) + 1)
            local Info = Tiers[Tier]
            local Claimed = type(Pass.ClaimedTiers) == "table" and type(Pass.ClaimedTiers.Default) == "table" and Pass.ClaimedTiers.Default or { }
            if not Info or Claimed[Tier] or (tonumber(Pass.EXP) or 0) < (tonumber(Info.TierEXP) or math.huge) then break end
            Net.Invoke("ClaimTier", Tier, false)
            task.wait(0.5)
            local After = Lobby.Data() and Lobby.Data().Battlepass
            if not After or (tonumber(After.NextTier) or 0) == Tier and not (type(After.ClaimedTiers) == "table" and type(After.ClaimedTiers.Default) == "table" and After.ClaimedTiers.Default[Tier]) then break end
            Count = Count + 1
        end
        if Pass.Premium == true then
            local Claimed = type(Pass.ClaimedTiers) == "table" and type(Pass.ClaimedTiers.Premium) == "table" and Pass.ClaimedTiers.Premium or { }
            for Tier = 1, tonumber(Pass.CurrentTier) or 0 do
                if not Claimed[Tier] then
                    Net.Invoke("ClaimTier", Tier, true)
                    Count = Count + 1
                    task.wait(0.3)
                end
            end
        end
    end
    local Ranks = Data.Ranks
    if type(Ranks) == "table" and type(Ranks.OwnedRanks) == "table" then
        local Claimed = type(Ranks.ClaimedRanks) == "table" and Ranks.ClaimedRanks or { }
        local Honor = Lobby.Settings().PathHonor or { }
        for Name, Owned in pairs(Ranks.OwnedRanks) do
            local Info = Honor[Name]
            if Owned == true and not Claimed[Name] and type(Info) == "table" and type(Info.Rewards) == "table" and next(Info.Rewards) then
                Net.Fire("ClaimRankReward", Name)
                Count = Count + 1
                task.wait(0.3)
            end
        end
    end
    return Count
end

function Lobby.UseBoosts()
    local Data = Lobby.Data()
    local Stored = Data and Data.StoredBoosts
    if type(Stored) ~= "table" then return end
    local Active = type(Data.Boosts) == "table" and Data.Boosts or { }
    for _, Kind in ipairs({ "Coins", "Lucky" }) do
        if (tonumber(Stored[Kind]) or 0) > 0 and not Active[Kind] then Net.Fire("UseBoost", Kind) end
    end
end

function Lobby.RedeemCodes(List)
    local Data = Lobby.Data()
    local Used = type(Data and Data.RedeemedCodes) == "table" and Data.RedeemedCodes or { }
    local Seen = { }
    for Key, Value in pairs(Used) do Seen[tostring(Key):lower()] = true Seen[tostring(Value):lower()] = true end
    local Tried = 0
    for _, Code in ipairs(List or Lobby.Codes) do
        if not Seen[Code:lower()] then
            Net.Fire("RedeemCode", Code)
            Tried = Tried + 1
            task.wait(1.2)
        end
    end
    return Tried
end

function Lobby.SummonCrates()
    local Out = { }
    for _, Crate in ipairs(Lobby.Settings().SummonCrates or { }) do
        if type(Crate) == "table" and Crate.Name then table.insert(Out, Crate.Name) end
    end
    return #Out > 0 and Out or { "Basic Crate", "Mythic Crate" }
end

function Lobby.ShopCrates()
    local Out = { }
    for _, Crate in ipairs(Lobby.Settings().ShopCrates or { }) do
        if type(Crate) == "table" and Crate.Name and not Crate.IsRobux and type(Crate.Price) == "table" then table.insert(Out, Crate.Name) end
    end
    return Out
end

function Lobby.Crate(List, Name)
    for _, Crate in ipairs(List or { }) do
        if type(Crate) == "table" and Crate.Name == Name then return Crate end
    end
    return nil
end

function Lobby.Count(Map)
    local Count = 0
    for _ in pairs(type(Map) == "table" and Map or { }) do Count = Count + 1 end
    return Count
end

function Lobby.Summon()
    local Data = Lobby.Data()
    local Crate = Lobby.Crate(Lobby.Settings().SummonCrates, Config().SummonCrate)
    if not (Data and Crate) then return "No data" end
    if Lobby.Count(Data.Towers) >= (tonumber(Data.InventorySpace) or math.huge) then return "Inventory full" end
    local Amount = tonumber(Config().SummonAmount) or 1
    local Cost = (tonumber(Crate.SummonPrice) or 0) * Amount
    local Money = tonumber(Data.Money) or 0
    if Money - Cost < (tonumber(Config().SummonReserve) or 0) then return "Saving (" .. Money .. " / " .. Cost .. ")" end
    local Got = Net.Invoke("SummonTowers", Crate.Name, Amount)
    return Got and ("Summoned x" .. Amount) or "Summon failed"
end

function Lobby.BuyCrate()
    local Data = Lobby.Data()
    local Crate = Lobby.Crate(Lobby.Settings().ShopCrates, Config().ShopCrate)
    if not (Data and Crate and type(Crate.Price) == "table") then return "Pick a crate" end
    local Amount = tonumber(Config().ShopAmount) or 1
    local Have = tonumber(Data[Crate.Price.Type]) or 0
    if Have < (tonumber(Crate.Price.Amount) or 0) * Amount then return "Need " .. Crate.Price.Amount * Amount .. " " .. tostring(Crate.Price.Type) end
    Net.Fire("BuyCrate", Crate.Name, Amount)
    return "Bought " .. Crate.Name .. " x" .. Amount
end

function Lobby.OpenCrates()
    local Data = Lobby.Data()
    local Opened = 0
    for Id, Item in pairs(type(Data and Data.Items) == "table" and Data.Items or { }) do
        if type(Item) == "table" and Item.Type == "Crate" then
            Net.Invoke("OpenCrate", Id, 1)
            Opened = Opened + 1
            task.wait(0.4)
        end
    end
    return Opened
end

function Lobby.SetAutosell(Wanted)
    local Data = Lobby.Data()
    local Current = type(Data and Data.Autosell) == "table" and Data.Autosell or { }
    local Want = { }
    for _, Name in ipairs(type(Wanted) == "table" and Wanted or { }) do Want[Name] = true end
    for _, Rarity in ipairs(Lobby.Rarities) do
        if (Current[Rarity] == true) ~= (Want[Rarity] == true) then
            Net.Fire("AutosellEnable", Rarity)
            task.wait(0.3)
        end
    end
end

function Lobby.Autosold()
    local Data = Lobby.Data()
    local Out = { }
    for _, Rarity in ipairs(Lobby.Rarities) do
        if type(Data and Data.Autosell) == "table" and Data.Autosell[Rarity] == true then table.insert(Out, Rarity) end
    end
    return Out
end

function Lobby.Step()
    local S = Config()
    if S.AutoClaim then pcall(Lobby.ClaimAll) end
    if S.AutoBoost then pcall(Lobby.UseBoosts) end
    if S.AutoOpenCrate then pcall(Lobby.OpenCrates) end
    if S.AutoBuyCrate then
        local Ok, Text = pcall(Lobby.BuyCrate)
        if Lobby.ShopStatus then pcall(Lobby.ShopStatus.Set, Lobby.ShopStatus, "State", Ok and Text or tostring(Text)) end
    end
    if S.AutoSummon then
        local Ok, Text = pcall(Lobby.Summon)
        if Lobby.SummonStatus then pcall(Lobby.SummonStatus.Set, Lobby.SummonStatus, "State", Ok and Text or tostring(Text)) end
    end
end

function Lobby.On()
    local S = Config()
    return S.AutoClaim or S.AutoBoost or S.AutoOpenCrate or S.AutoBuyCrate or S.AutoSummon
end

function Lobby.Refresh()
    if not IsLobby or Lobby.Thread or not Lobby.On() then return end
    Lobby.Thread = task.spawn(function()
        while Alive() and Lobby.On() do
            Lobby.Step()
            task.wait(Config().AutoSummon and 1.5 or 10)
        end
        Lobby.Thread = nil
    end)
end

---- ============ UI ============ ----
local function SaveFlag(Key, Value)
    Config()[Key] = Value
    SaveConfiguration()
end

if IsLobby then
    Window:Category("Lobby")
    local JoinPage = Window:Page({ Name = "Auto Join", Icon = "log-in", Columns = 2 })
    local JoinSection = JoinPage:Section({ Name = "Elevator", Icon = "log-in", Side = 1 })
    JoinSection:Toggle({
        Name = "Auto Join",
        Flag = "CTDAutoJoin",
        Description = "Walks into a free elevator of the map below, sets the modifiers and starts it right away",
        Default = Config().AutoJoin,
        Callback = function(Value) SaveFlag("AutoJoin", Value) Join.Refresh() end
    })
    JoinSection:Dropdown({
        Name = "Map",
        Flag = "CTDJoinMap",
        Items = Game.Maps,
        KeepOrder = true,
        Default = Config().JoinMap,
        Callback = function(Value) if type(Value) == "string" and Value ~= "" then SaveFlag("JoinMap", Value) end end
    })
    JoinSection:Dropdown({
        Name = "Modifiers",
        Flag = "CTDJoinModifiers",
        Description = "More rewards, harder enemies",
        Items = Join.ModifierNames,
        Multi = true,
        Default = Config().JoinModifiers,
        Callback = function(Value) SaveFlag("JoinModifiers", Value) end
    })
    JoinSection:Slider({
        Name = "Join Delay",
        Flag = "CTDJoinDelay",
        Min = 0, Max = 30, Suffix = "s",
        Default = Config().JoinDelay,
        Callback = function(Value) SaveFlag("JoinDelay", Value) end
    })
    local StatusSection = JoinPage:Section({ Name = "Status", Icon = "activity", Side = 2 })
    Join.Status = StatusSection:Status({ Name = "Auto Join", Rows = { "State" } })
    Join.Refresh()

    local UnitsPage = Window:Page({ Name = "Units", Icon = "users", Columns = 2 })
    local SummonSection = UnitsPage:Section({ Name = "Summon", Icon = "users", Side = 1 })
    SummonSection:Dropdown({
        Name = "Banner",
        Flag = "CTDSummonCrate",
        Items = Lobby.SummonCrates(),
        KeepOrder = true,
        Seperator = false,
        Default = Config().SummonCrate,
        Callback = function(Value) if type(Value) == "string" and Value ~= "" then SaveFlag("SummonCrate", Value) end end
    })
    SummonSection:Dropdown({
        Name = "Amount",
        Flag = "CTDSummonAmount",
        Items = { "1", "10" },
        KeepOrder = true,
        Seperator = true,
        Default = tostring(Config().SummonAmount),
        Callback = function(Value) if tonumber(Value) then SaveFlag("SummonAmount", Value) end end
    })
    SummonSection:Slider({
        Name = "Currency Reserve",
        Flag = "CTDSummonReserve",
        Description = "Coins kept aside, summoning stops below this",
        Min = 0, Max = 10000, Decimals = 50,
        Default = Config().SummonReserve,
        Callback = function(Value) SaveFlag("SummonReserve", Value) end
    })
    SummonSection:Toggle({
        Name = "Auto Summon",
        Flag = "CTDAutoSummon",
        Description = "Keeps summoning the banner above while you have the coins",
        Default = Config().AutoSummon,
        Seperator = true,
        Callback = function(Value) SaveFlag("AutoSummon", Value) Lobby.Refresh() end
    })
    SummonSection:Dropdown({
        Name = "Auto Sell",
        Flag = "CTDAutoSell",
        Description = "Rarities the game sells right after a summon",
        Items = Lobby.Rarities,
        KeepOrder = true,
        Multi = true,
        Default = Lobby.Autosold(),
        Callback = function(Value) task.spawn(Lobby.SetAutosell, Value) end
    })
    Lobby.SummonStatus = SummonSection:Status({ Name = "Summon", Rows = { "State" } })

    local CrateSection = UnitsPage:Section({ Name = "Crates", Icon = "puzzle", Side = 2 })
    local ShopNames = Lobby.ShopCrates()
    CrateSection:Dropdown({
        Name = "Shop Crate",
        Flag = "CTDShopCrate",
        Description = "Crates bought with Gems / Candy",
        Items = ShopNames,
        KeepOrder = true,
        Seperator = false,
        Default = Config().ShopCrate ~= "" and Config().ShopCrate or ShopNames[1],
        Callback = function(Value) if type(Value) == "string" and Value ~= "" then SaveFlag("ShopCrate", Value) end end
    })
    CrateSection:Dropdown({
        Name = "Buy Amount",
        Flag = "CTDShopAmount",
        Items = { "1", "3", "10" },
        KeepOrder = true,
        Seperator = true,
        Default = tostring(Config().ShopAmount),
        Callback = function(Value) if tonumber(Value) then SaveFlag("ShopAmount", Value) end end
    })
    CrateSection:Toggle({
        Name = "Auto Buy Crate",
        Flag = "CTDAutoBuyCrate",
        Default = Config().AutoBuyCrate,
        Seperator = false,
        Callback = function(Value) SaveFlag("AutoBuyCrate", Value) Lobby.Refresh() end
    })
    CrateSection:Toggle({
        Name = "Auto Open Crates",
        Flag = "CTDAutoOpenCrate",
        Description = "Opens every crate in your inventory",
        Default = Config().AutoOpenCrate,
        Seperator = true,
        Callback = function(Value) SaveFlag("AutoOpenCrate", Value) Lobby.Refresh() end
    })
    Lobby.ShopStatus = CrateSection:Status({ Name = "Crates", Rows = { "State" } })

    local RewardsPage = Window:Page({ Name = "Rewards", Icon = "gift", Columns = 2 })
    local ClaimSection = RewardsPage:Section({ Name = "Claim", Icon = "coins", Side = 1 })
    ClaimSection:Toggle({
        Name = "Auto Claim",
        Flag = "CTDAutoClaim",
        Description = "Daily / weekly quests, battlepass quests and tiers, rank rewards",
        Default = Config().AutoClaim,
        Seperator = false,
        Callback = function(Value) SaveFlag("AutoClaim", Value) Lobby.Refresh() end
    })
    ClaimSection:Toggle({
        Name = "Auto Use Boosts",
        Flag = "CTDAutoBoost",
        Description = "Uses stored Coins / Lucky boosts",
        Default = Config().AutoBoost,
        Seperator = true,
        Callback = function(Value) SaveFlag("AutoBoost", Value) Lobby.Refresh() end
    })
    ClaimSection:Button({
        Name = "Claim All",
        Callback = function()
            task.spawn(function()
                local Count = Lobby.ClaimAll()
                Library:Notify("Rewards", Count == 0 and "Nothing to claim" or ("Claimed " .. Count), 5)
            end)
        end
    })

    local CodeSection = RewardsPage:Section({ Name = "Codes", Icon = "info", Side = 2 })
    CodeSection:Textbox({
        Name = "Code",
        Flag = "CTDCode",
        Placeholder = "Type a code",
        Callback = function(Value) Lobby.Typed = type(Value) == "string" and (Value:gsub("%s", "")) or "" end
    })
    CodeSection:Divider()
    CodeSection:Button({
        Name = "Redeem Code",
        Callback = function()
            if (Lobby.Typed or "") ~= "" then
                Net.Fire("RedeemCode", Lobby.Typed)
                Library:Notify("Codes", "Sent " .. Lobby.Typed, 4)
            end
        end
    })
    CodeSection:Button({
        Name = "Redeem All Codes",
        Callback = function()
            task.spawn(function()
                local Tried = Lobby.RedeemCodes()
                Library:Notify("Codes", Tried == 0 and "Every code is already used" or ("Sent " .. Tried .. " codes"), 5)
            end)
        end
    })
    CodeSection:Button({ Name = "Join AFK", Callback = function() Net.Fire("JoinAFK") end })
    Lobby.Refresh()
end

Window:Category("Match")
do
    local MatchPage = Window:Page({ Name = "Match", Icon = "swords", Columns = 2 })
    local VoteSection = MatchPage:Section({ Name = "Game", Icon = "swords", Side = 1 })
    local function Toggle(Name, Key, Description)
        VoteSection:Toggle({
            Name = Name, Flag = "CTD" .. Key, Description = Description, Default = Config()[Key],
            Callback = function(Value) SaveFlag(Key, Value) Match.Refresh() end
        })
    end
    Toggle("Auto Vote", "AutoVote", "Votes the difficulty below as soon as the match loads")
    VoteSection:Dropdown({
        Name = "Difficulty",
        Flag = "CTDVoteMode",
        Items = Game.Modes,
        KeepOrder = true,
        Default = Config().VoteMode,
        Callback = function(Value) if type(Value) == "string" and Value ~= "" then SaveFlag("VoteMode", Value) end end
    })
    Toggle("Auto Skip Wave", "AutoSkip", "Skips the wave whenever the game allows it")
    Toggle("Auto Game Speed", "AutoSpeed", "Sets the game speed below (x1.5 and x2 need the game pass)")
    VoteSection:Dropdown({
        Name = "Game Speed",
        Flag = "CTDGameSpeed",
        Items = { "1", "1.5", "2" },
        KeepOrder = true,
        Default = tostring(Config().GameSpeed),
        Callback = function(Value) if tonumber(Value) then SaveFlag("GameSpeed", tonumber(Value)) end end
    })
    VoteSection:Dropdown({
        Name = "After Match",
        Flag = "CTDAfterMatch",
        Items = { "Play Again", "Lobby", "None" },
        KeepOrder = true,
        Default = Config().AfterMatch,
        Callback = function(Value) if type(Value) == "string" and Value ~= "" then SaveFlag("AfterMatch", Value) Match.Refresh() end end
    })
    Match.Refresh()
end

do
    local MacroPage = Window:Page({ Name = "Macro", Icon = "list-ordered", Columns = 2 })
    local MacroSection = MacroPage:Section({ Name = "Macro", Icon = "list-ordered", Side = 1 })
    local Picker
    Picker = MacroSection:Dropdown({
        Name = "Macro",
        Flag = "CTDMacroName",
        Items = Macro.List(),
        Default = Config().MacroName,
        Callback = function(Value) if type(Value) == "string" and Value ~= "" then SaveFlag("MacroName", Value) Macro.Data = nil end end
    })
    MacroSection:Textbox({
        Name = "New Macro",
        Placeholder = "Macro name",
        Callback = function(Text)
            Text = tostring(Text):gsub("[^%w%s%-_]", ""):gsub("^%s+", ""):gsub("%s+$", "")
            if Text == "" then return end
            if not Macro.Load(Text) then Macro.Save(Text, { Map = "", Steps = { } }) end
            SaveFlag("MacroName", Text)
            pcall(function() Picker:Refresh(Macro.List(), Text) end)
        end
    })
    MacroSection:Toggle({
        Name = "Record Macro",
        Flag = "CTDMacroRecord",
        Description = "Records every tower you place, upgrade, retarget or sell (overwrites the selected macro). Stops when the match ends",
        Default = false,
        Callback = function(Value) SaveFlag("MacroRecord", Value) if Value then Macro.Record() end end
    })
    MacroSection:Toggle({
        Name = "Play Macro",
        Flag = "CTDMacroPlay",
        Description = "Plays the selected macro every match. Quick Auto Play and Auto Placement wait while it plays",
        Default = Config().MacroPlay,
        Callback = function(Value) SaveFlag("MacroPlay", Value) Macro.Data = nil Macro.PlayLoop() end
    })
    MacroSection:Toggle({
        Name = "Follow Recorded Wave",
        Flag = "CTDMacroWave",
        Description = "Waits for the wave each step was recorded on. Off = as soon as you have the money",
        Default = Config().MacroWave ~= false,
        Callback = function(Value) SaveFlag("MacroWave", Value) end
    })
    MacroSection:Button({
        Name = "Delete Macro",
        Callback = function()
            local Name = Config().MacroName
            if type(Name) == "string" and Name ~= "" then pcall(delfile, Macro.Path(Name)) end
            pcall(function() Picker:Refresh(Macro.List(), "") end)
        end
    })
    MacroSection:Button({ Name = "Refresh List", Callback = function() pcall(function() Picker:Refresh(Macro.List(), Config().MacroName) end) end })
    local StatusSection = MacroPage:Section({ Name = "Status", Icon = "activity", Side = 2 })
    Macro.Status = StatusSection:Status({ Name = "Macro", Rows = { "State" } })
    Macro.PlayLoop()
end
do
    local PlacementPage = Window:Page({ Name = "Placement", Icon = "map-pin", Columns = 2 })
    local function Toggle(Section, Name, Key, Description, Default, After)
        return Section:Toggle({
            Name = Name,
            Flag = "CTD" .. Key,
            Description = Description,
            Default = Config()[Key] == nil and Default or Config()[Key],
            Callback = function(Value)
                Config()[Key] = Value
                SaveConfiguration()
                if After then After() end
            end
        })
    end

    local MapSection = PlacementPage:Section({ Name = "Map", Icon = "map-pin", Side = 1 })
    local Info = MapSection:Label(Hologram.Describe(), true)
    function Macro.UpdatePlacementInfo() pcall(Info.SetText, Info, Hologram.Describe()) end
    MapSection:Button({ Name = "Open Map Editor", Callback = function() Elevated(function() Hologram.Open() end) end })

    local ConfigSection = PlacementPage:Section({ Name = "Config", Icon = "settings", Side = 1 })
    local CodeText = ""
    ConfigSection:Textbox({
        Name = "Code",
        Placeholder = "Paste a placement code here",
        Callback = function(Text) CodeText = Text end
    })
    ConfigSection:Button({
        Name = "Import",
        Callback = function()
            local Maps, Skipped = Hologram.ImportCode(CodeText)
            if not Maps then
                Library:Notify("Placement", Library.Tr("Not a placement code"), nil, 4)
                return
            end
            local Text = Library.Tr("Imported") .. " " .. Maps .. " " .. Library.Tr(Maps == 1 and "map" or "maps")
            if Skipped > 0 then Text = Text .. " · " .. Skipped .. " " .. Library.Tr("locked slots kept") end
            Library:Notify("Placement", Text, nil, 5)
        end
    })
    ConfigSection:Label("Copy a code in Open Map Editor > Code Config (this map or every map you set). Importing replaces the spots of those maps, locked slots stay", false)

    local MacroSection = PlacementPage:Section({ Name = "Macro", Icon = "list-ordered", Side = 2 })
    local UseSlots
    UseSlots = MacroSection:Toggle({
        Name = "Use Slots in Macro",
        Flag = "CTDPlacementUseSlots",
        Description = "Play Macro places each unit on this map's slot spots instead of where it was recorded",
        Default = Config().PlacementUseSlots == true,
        Callback = function(Value)
            if Value and Config().PlacementAuto then
                Library:Notify("Placement", Library.Tr("Turn off Auto Placement first"), nil, 4)
                task.defer(function() pcall(UseSlots.setValue, UseSlots, false) end)
                Value = false
            end
            Config().PlacementUseSlots = Value
            SaveConfiguration()
        end
    })
    MacroSection:Label("Set the spots once in Open Map Editor (slot 1-5 is your hotbar order) and one macro works on every map", true)

    local PlaceSection = PlacementPage:Section({ Name = "Auto Placement", Icon = "target", Side = 2 })
    Hologram.ModeDropdown = PlaceSection:Dropdown({
        Name = "Mode",
        Flag = "CTDPlacementMode",
        Description = "Auto: one spot per slot, units fill around it. Manual: add spots with + in the map editor, it places exactly that many",
        Items = { "Auto", "Manual" },
        KeepOrder = true,
        Seperator = false,
        Default = Hologram.Manual() and "Manual" or "Auto",
        Callback = function(Value)
            if Value ~= "Auto" and Value ~= "Manual" then return end
            Config().PlacementMode = Value
            SaveConfiguration()
            pcall(Hologram.Render)
            if Macro.UpdatePlacementInfo then pcall(Macro.UpdatePlacementInfo) end
        end
    })
    Toggle(PlaceSection, "Auto Placement", "PlacementAuto", "Places each slot's unit on its spots up to the unit limit, without a macro (paused while Play Macro is on). Money units first", false, function()
        if Config().PlacementAuto and Config().PlacementUseSlots then
            Config().PlacementUseSlots = false
            SaveConfiguration()
            pcall(UseSlots.setValue, UseSlots, false)
        end
        Hologram.AutoLoop()
    end)
    Toggle(PlaceSection, "Auto Upgrade", "PlacementUpgrade", "Upgrades placed units with spare money", true, Hologram.AutoLoop)
    Toggle(PlaceSection, "Focus Farming", "PlacementFocusFarm", "Auto Upgrade levels money units first until they are maxed, then attackers. Off is cheapest upgrade first", true, Hologram.AutoLoop)
    local StatusSection = PlacementPage:Section({ Name = "Status", Icon = "activity", Side = 1 })
    Hologram.Status = StatusSection:Status({ Name = "Auto Placement", Rows = { "State" } })

    local HologramSection = PlacementPage:Section({ Name = "Hologram", Icon = "eye", Side = 2 })
    Toggle(HologramSection, "Show Hologram", "MacroHologram", "Shows each slot spot in the match with its number", false, Hologram.Render)

    Hologram.AutoLoop()
    pcall(Hologram.Render)
    if not IsLobby then
        task.delay(6, function() pcall(Event.CachePath) pcall(Hologram.Render) end)
    end
end

Window:Category("Auto Play")
do
    local AutoPage = Window:Page({ Name = "Quick Auto Play", Icon = "zap", Columns = 2 })
    local PlaySection = AutoPage:Section({ Name = "Quick Auto Play", Icon = "zap", Side = 1 })
    PlaySection:Toggle({
        Name = "Quick Auto Play",
        Flag = "CTDQuickAutoPlay",
        Description = "Plays the whole match by itself: money units first, then attackers stacked where their range covers the most path, upgrading whenever that gives more damage per coin. Never sells",
        Default = Config().QuickAutoPlay,
        Callback = function(Value) SaveFlag("QuickAutoPlay", Value) Auto.Refresh() end
    })
    PlaySection:Toggle({
        Name = "Focus Farming",
        Flag = "CTDAutoFocusFarm",
        Description = "Upgrades money units first until they are maxed, then attackers. Off is cheapest upgrade first",
        Default = Config().AutoFocusFarm ~= false,
        Callback = function(Value) SaveFlag("AutoFocusFarm", Value) end
    })
    PlaySection:Button({ Name = "Unit Config", Seperator = false, Callback = function() Popup.Open(Hologram.UnitConfig) end })
    PlaySection:Label("Places all units first, then upgrades. Auto Placement and Play Macro take over when they are on", true)
    local StatusSection = AutoPage:Section({ Name = "Status", Icon = "activity", Side = 2 })
    Auto.Status = StatusSection:Status({ Name = "Auto Play", Rows = { "State" } })
    Auto.Refresh()
end

do
    local HoloPage = Window:Page({ Name = "Hologram Auto Play", Icon = "target", Columns = 2 })
    local PlaySection = HoloPage:Section({ Name = "Hologram Auto Play", Icon = "target", Side = 1 })
    PlaySection:Toggle({
        Name = "Hologram Auto Play",
        Flag = "CTDHoloAutoPlay",
        Description = "Plays the whole match by itself, placing each unit inside its own circle (Attack, Farm), then upgrades. Money units first",
        Default = Config().HoloAutoPlay,
        Callback = function(Value) SaveFlag("HoloAutoPlay", Value) Auto.Refresh() end
    })
    local ZoneSection = HoloPage:Section({ Name = "Circles", Icon = "circle-dot", Side = 2 })
    ZoneSection:Toggle({
        Name = "Show Hologram",
        Flag = "CTDHoloShow",
        Description = "Draws both circles on the map so you can see where each kind of unit goes",
        Default = Config().HoloShow,
        Callback = function(Value) SaveFlag("HoloShow", Value) Holo.Refresh() end
    })
    ZoneSection:Button({ Name = "Hologram Config", Seperator = false, Callback = function() Popup.Open(HoloConfig) end })
    ZoneSection:Label("Farm is money units, Attack is everything else. Overrides Quick Auto Play placement when both are on", true)
    Holo.Refresh()
end

---- ============ Auto Executor (queue the hub for the next server) ============ ----
do
    local LoaderUrl = "https://www.valkyriehub.net/api/raw/loading"
    local QueuedAt
    local function Source()
        if type(getgenv().ValkyrieLoader) == "string" and getgenv().ValkyrieLoader ~= "" then return getgenv().ValkyrieLoader end
        local Lines = { }
        for _, Name in ipairs({ "LicenseKey", "License", "Key", "ValkyrieKey", "Mode", "ValkyrieProduct" }) do
            local Value = getgenv()[Name]
            if type(Value) == "string" and Value ~= "" then table.insert(Lines, ("getgenv().%s = %q"):format(Name, Value)) end
        end
        table.insert(Lines, ("loadstring(game:HttpGet(%q))()"):format(LoaderUrl))
        return "if getgenv().ValkyrieBooted == game.JobId then return end getgenv().ValkyrieBooted = game.JobId\n"
            .. "if not game:IsLoaded() then game.Loaded:Wait() end\n" .. table.concat(Lines, "\n")
    end
    local function Queue()
        if not Config().AutoExecutor then return end
        local Fn = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
        if type(Fn) ~= "function" then return end
        if pcall(Fn, Source()) then QueuedAt = os.clock() end
    end
    getgenv().ValkyrieBooted = game.JobId
    Queue()
    TrackConnection(LocalPlayer.OnTeleport:Connect(function(State)
        if State ~= Enum.TeleportState.Started and State ~= Enum.TeleportState.InProgress then return end
        if QueuedAt and os.clock() - QueuedAt < 5 then return end
        QueuedAt = os.clock()
        task.delay(0.3, Queue)
    end))
end

---- ============ Configuration Tab ============ ----

task.wait()

Window:Category("Settings")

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
    Flag = "CTDTheme",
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
    Flag = "CTDAntiAFK",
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
    Flag = "CTDAutoRejoin",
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
    Flag = "CTDAutoExecutor",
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
    Flag = "CTDMinimizeBind",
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
    Flag = "CTDFPSValue",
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
    Flag = "CTDFPSLock",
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

---- ============ Blackout ============ ----
local Blackout = { Started = os.clock() }
Systems.Blackout = Blackout

function Blackout.Readings(Frames)
    local function Number(Value)
        Value = tonumber(Value) or 0
        local Text = tostring(math.floor(Value))
        local Count
        repeat Text, Count = Text:gsub("^(-?%d+)(%d%d%d)", "%1,%2") until Count == 0
        return Text
    end
    local Ping = "-"
    pcall(function() Ping = math.floor(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()) .. " ms" end)
    local Data = Lobby.Data()
    return {
        FPS = tostring(Frames), Ping = Ping,
        Memory = Number(game:GetService("Stats"):GetTotalMemoryUsageMb()) .. " MB",
        Coins = Data and Number(Data.Money) or "-", Gems = Data and Number(Data.Gems) or "-", Wins = Data and Number(Data.Wins) or "-",
        Location = IsLobby and Library.Tr("Lobby") or (Game.Map() ~= "" and Game.Map() or "-"),
        Wave = IsLobby and "-" or tostring(Game.Wave()),
    }
end

function Blackout.Set(On)
    pcall(function() RunService:Set3dRenderingEnabled(not On) end)
    if Blackout.Gui then Blackout.Gui:Destroy() Blackout.Gui = nil end
    if Blackout.FrameConn then Blackout.FrameConn:Disconnect() Blackout.FrameConn = nil end
    if not On then return end
    local White = getgenv().ConfigurationTable.BlackoutColor == "White"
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
    for Order, Name in ipairs({ "FPS", "Ping", "Memory", "Coins", "Gems", "Wins" }) do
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
    local Dot = New("Frame", { Parent = Where, LayoutOrder = 1, BorderSizePixel = 0, BackgroundColor3 = DC.Brand, Size = UDim2.new(0, 6, 0, 6) }, { Round(3) })
    local Spot = New("TextLabel", { Parent = Where, LayoutOrder = 2, BackgroundTransparency = 1, FontFace = DC.Font, TextSize = 13, TextColor3 = Ink, TextTransparency = 0.25, Text = "-", AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 0, 16) })
    New("TextLabel", { Parent = Column, LayoutOrder = 11, BackgroundTransparency = 1, FontFace = DC.Font, TextSize = 12, TextColor3 = Ink, TextTransparency = 0.6, Text = "Cameraman Tower Defense  ·  " .. Library.Tr("The menu still works while the screen is off"), Size = UDim2.new(1, 0, 0, 16) })

    if not pcall(function() Gui.Parent = gethui and gethui() or game:GetService("CoreGui") end) or not Gui.Parent then
        Gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
    end
    table.insert(getgenv().ValkyrieGuis, Gui)
    Blackout.Gui = Gui

    local Frames = 0
    Blackout.FrameConn = TrackConnection(RunService.Heartbeat:Connect(function() Frames = Frames + 1 end))
    task.spawn(function()
        while Blackout.Gui == Gui and Gui.Parent do
            local Seconds = math.floor(os.clock() - Blackout.Started)
            Clock.Text = string.format("%02d:%02d:%02d", Seconds // 3600, Seconds % 3600 // 60, Seconds % 60)
            Date.Text = os.date("%A, %d %B %Y")
            local Shown = Frames
            Frames = 0
            local Ok, Readings = pcall(Blackout.Readings, Shown)
            for Name, Label in pairs(Ok and Readings and Values or { }) do Label.Text = Readings[Name] or "-" end
            if Ok and Readings then
                local InMatch = Readings.Wave ~= "-"
                Spot.Text = tostring(Readings.Location or "-") .. (InMatch and ("   ·   " .. Library.Tr("Wave") .. " " .. Readings.Wave) or "")
                Dot.BackgroundColor3 = InMatch and Color3.fromRGB(80, 210, 120) or DC.Brand
            end
            task.wait(1)
        end
    end)
end

function Blackout.Stop() Blackout.Set(false) end

FPSSection:Toggle({
    Name = "Blackout",
    Flag = "CTDBlackScreen",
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
    Flag = "CTDBlackoutColor",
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
    Flag = "CTDLanguage",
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
