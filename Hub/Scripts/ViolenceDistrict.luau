pcall(function()
    game.Players.LocalPlayer.DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Invisicam
end)

getgenv().ConfigurationTable = {}

local FolderConfiguration = "Valkyrie Hub"
local FolderSettings = "Valkyrie Hub/ViolenceDistrict"
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    task.wait()
    LocalPlayer = Players.LocalPlayer
end

local IconValkyrie = "132608178920124"
-- UI = Milenium (UI-Library/Milenium/main.luau) - ตัวเดียวกับ Anime Zero / BSE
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

local filenameConfiguration = FolderConfiguration .. "/" .. "Setting_VD_" .. LocalPlayer.Name .. ".json"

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

    -- Main
    ["AutoSkillCheck"] = false,
    ["ShowHitbox"] = false,
    ["AimAssist"] = false,
    ["AimAssistRange"] = 12,
    ["GrabGift"] = false,
    ["KillerAlert"] = false,
    ["KillerAlertDistance"] = 50,
    ["AutoMedalQuest"] = true,

    -- Visual
    ["SurvivorESP"] = false,
    ["KillerESP"] = false,
    ["GeneratorESP"] = false,
    ["PalletESP"] = false,
    ["ESPName"] = true,
    ["ESPDistance"] = true,
    ["FullBright"] = false,
    ["Crosshair"] = false,
    ["CrosshairColor"] = { 255, 255, 255 },
    ["CrosshairSize"] = 15,
    ["CrosshairThickness"] = 2,
    ["CrosshairTransparency"] = 0.5,

    -- Character
    ["SpeedBoost"] = false,
    ["SpeedBoostValue"] = 1.1,
    ["KillerSpeed"] = false,
    ["KillerSpeedValue"] = 1.1,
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
        return "VDAuto" .. AutoFlag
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
            gameInfo = "Violence District",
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
    ["General"] = "ทั่วไป",
    ["Main"] = "หน้าหลัก",
    ["Generator"] = "เครื่องปั่นไฟ",
    ["Auto Skill Check"] = "ตรวจเช็กสกิลอัตโนมัติ",
    ["Hit every generator / healing skill check in the Great zone"] = "กดสกิลเช็กตอนปั่นไฟ / รักษาให้โดนช่อง Great ทุกครั้ง",
    ["Teleport to Generator"] = "วาร์ปไปเครื่องปั่นไฟ",
    ["Nearest generator that is not finished"] = "เครื่องปั่นไฟที่ใกล้สุดที่ยังซ่อมไม่เสร็จ",
    ["Hitbox"] = "ระยะการตี",
    ["Show Hitbox"] = "แสดง Hitbox",
    ["Highlight other players' hitbox"] = "ไฮไลต์ Hitbox ของผู้เล่นคนอื่น",
    ["Aim Assist"] = "ช่วยเล็ง",
    ["Killer - turn to face the nearest survivor in range so attacks land"] = "ฆาตกร - หันตัวเข้าหาผู้รอดที่ใกล้สุดในระยะ ให้ตีโดนง่ายขึ้น",
    ["Aim Assist Range"] = "ระยะช่วยเล็ง",
    ["Killer Speed Boost"] = "เพิ่มความเร็วฆาตกร",
    ["Killer only - raises your speed multiplier, never lowers a game boost"] = "เฉพาะฆาตกร - เพิ่มตัวคูณความเร็ว ไม่ลดบัฟความเร็วของเกม",
    ["Killer Speed Value"] = "ระดับความเร็วฆาตกร",
    ["Event"] = "อีเว้นท์",
    ["Grab All Gifts"] = "เก็บกล่องของขวัญทั้งหมด",
    ["Christmas event - pick up gifts and deliver them to the tree"] = "อีเว้นท์คริสต์มาส - เก็บของขวัญแล้วไปส่งที่ต้นคริสต์มาส",
    ["Visual"] = "ภาพและแสง",
    ["ESP"] = "มองทะลุ (ESP)",
    ["Survivor ESP"] = "มองทะลุผู้รอดชีวิต",
    ["Killer ESP"] = "มองทะลุฆาตกร",
    ["Generator ESP"] = "มองทะลุเครื่องปั่นไฟ",
    ["Unfinished generators only - shows repair %"] = "เฉพาะเครื่องที่ยังซ่อมไม่เสร็จ - บอก % ที่ซ่อมไปแล้ว",
    ["Alerts"] = "แจ้งเตือน",
    ["Killer Alert"] = "แจ้งเตือนฆาตกรเข้าใกล้",
    ["Notify when the killer comes within the alert distance (survivors only)"] = "แจ้งเตือนเมื่อฆาตกรเข้ามาในระยะที่ตั้งไว้ (เฉพาะผู้รอดชีวิต)",
    ["Alert Distance"] = "ระยะแจ้งเตือน",
    ["Killer Nearby"] = "ฆาตกรอยู่ใกล้",
    ["Rewards"] = "รางวัล",
    ["Auto Claim Medal Quest"] = "รับรางวัลเควสเหรียญอัตโนมัติ",
    ["Claim the medal quest reward once both tasks are done"] = "รับรางวัลเควสเหรียญเมื่อทำครบทั้ง 2 งาน",
    ["Medal Quest"] = "เควสเหรียญ",
    ["Medal quest reward claimed"] = "รับรางวัลเควสเหรียญแล้ว",
    ["Pallet ESP"] = "มองทะลุพาเลต",
    ["Show Name"] = "แสดงชื่อ",
    ["Show Distance"] = "แสดงระยะทาง",
    ["Lighting"] = "แสงสว่าง",
    ["Full Bright"] = "เปิดความสว่างสูงสุด",
    ["Crosshair"] = "เป้าเล็ง",
    ["Enable Crosshair"] = "เปิดใช้งานเป้าเล็ง",
    ["Crosshair Color"] = "สีเป้าเล็ง",
    ["Crosshair Size"] = "ขนาดเป้าเล็ง",
    ["Crosshair Thickness"] = "ความหนาเป้าเล็ง",
    ["Crosshair Transparency"] = "ความโปร่งใสเป้าเล็ง",
    ["Character"] = "ตัวละคร",
    ["Speed"] = "ความเร็ว",
    ["Speed Boost"] = "เพิ่มความเร็ว",
    ["Survivors only - put back a few seconds after the game changes it"] = "เฉพาะผู้รอดชีวิต - เกมเปลี่ยนค่าแล้วจะตั้งกลับให้ภายในไม่กี่วินาที",
    ["Speed Value"] = "ระดับความเร็ว",
    ["Default 1.1 - maximum 2"] = "ค่าเริ่มต้น 1.1 - สูงสุด 2",
    ["No unfinished generator found"] = "ไม่เจอเครื่องปั่นไฟที่ยังซ่อมไม่เสร็จ",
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
})

ApplyLanguage(getgenv().ConfigurationTable.Language)

local Window = Library:Window({
    Name = "Valkyrie Hub",
    Logo = IconValkyrie
})

Library:Notify("Valkyrie Hub", "Loaded - have fun", 5)

--// ปุ่มลอยเปิด/ปิดเมนู (ผู้ใช้ 2026-10-02): โลโก้ Valkyrie มุมโค้ง พื้นโปร่งแสง ลากย้ายได้ (จำตำแหน่ง) แตะ = เปิด/ปิด
-- แทนปุ่มลอยตัวเดิมของ Milenium (ตัวอักษร V) - ตั้งค่า "Mobile Button" ของไลบรารีคุมปุ่มนี้แทน
-- อยู่ใน ScreenGui "mobile" ของไลบรารี (ไม่หายตอนซ่อนเมนู / inject ซ้ำไลบรารีลบทิ้งให้เอง)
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
        Button.Size = UDim2.fromOffset(54, 54)
        local Saved = Config.ToggleButtonPos
        Button.Position = type(Saved) == "table" and #Saved == 4 and UDim2.new(Saved[1], Saved[2], Saved[3], Saved[4])
            or UDim2.new(0, 24, 0.35, 0)
        Button.BackgroundColor3 = Color3.fromRGB(12, 12, 18)
        Button.BackgroundTransparency = 0.5
        Button.ZIndex = 50
        Button.Parent = Holder

        local Corner = Instance.new("UICorner")
        Corner.CornerRadius = UDim.new(0, 18)
        Corner.Parent = Button
        local Stroke = Instance.new("UIStroke")
        Stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        Stroke.Color = Color3.fromRGB(255, 255, 255)
        Stroke.Transparency = 0.78
        Stroke.Thickness = 1.5
        Stroke.Parent = Button
        local Scale = Instance.new("UIScale")
        Scale.Parent = Button

        local Logo = Instance.new("ImageLabel")
        Logo.Name = "\0"
        Logo.BackgroundTransparency = 1
        Logo.AnchorPoint = Vector2.new(0.5, 0.5)
        Logo.Position = UDim2.fromScale(0.5, 0.5)
        Logo.Size = UDim2.fromScale(0.72, 0.72)
        Logo.Image = "rbxassetid://" .. IconValkyrie
        Logo.ScaleType = Enum.ScaleType.Fit
        Logo.ZIndex = 51
        Logo.Parent = Button

        local function Tween(Object, Time, Goal)
            TweenService:Create(Object, TweenInfo.new(Time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), Goal):Play()
        end
        local function Hover(On)
            Tween(Button, 0.15, { BackgroundTransparency = On and 0.3 or 0.5 })
            Tween(Stroke, 0.15, { Transparency = On and 0.55 or 0.78 })
        end
        Button.MouseEnter:Connect(function() Hover(true) end)
        Button.MouseLeave:Connect(function() Hover(false) end)

        local function IsPress(Input)
            return Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch
        end
        local Start, StartPos, Moved = nil, nil, false
        Button.InputBegan:Connect(function(Input)
            if not IsPress(Input) then return end
            Start, StartPos, Moved = Input.Position, Button.Position, false
            Tween(Scale, 0.08, { Scale = 0.9 })
        end)
        TrackConnection(UserInput.InputChanged:Connect(function(Input)
            if not Start then return end
            if Input.UserInputType ~= Enum.UserInputType.MouseMovement and Input.UserInputType ~= Enum.UserInputType.Touch then return end
            local Delta = Input.Position - Start
            if Delta.Magnitude > 6 then Moved = true end
            if Moved then
                Tween(Button, 0.08, { Position = UDim2.new(StartPos.X.Scale, StartPos.X.Offset + Delta.X, StartPos.Y.Scale, StartPos.Y.Offset + Delta.Y) })
            end
        end))
        TrackConnection(UserInput.InputEnded:Connect(function(Input)
            if not (Start and IsPress(Input)) then return end
            Start = nil
            Tween(Scale, 0.12, { Scale = 1 })
            if Moved then
                task.delay(0.1, function()
                    local P = Button.Position
                    Config.ToggleButtonPos = { P.X.Scale, P.X.Offset, P.Y.Scale, P.Y.Offset }
                    SaveConfiguration()
                end)
            else
                pcall(Menu.toggle_menu, not LibraryMilenium["items"].Enabled)
            end
        end))

        -- ตั้งค่า "Mobile Button" ในหน้า Settings ของไลบรารี = ซ่อน/โชว์ปุ่มนี้
        Menu.set_mobile_button = function(Bool) Button.Visible = Bool == true end
    end
end

---- ============ Game Data (วัดสดผ่าน roblox-executor-mcp 2026-10-18, place 93978595733734) ============ ----
--
-- ทีม: game.Teams Survivors / Killer / Spectator (LocalPlayer.Team)
-- แมพรอบ: workspace.Map - เครื่องปั่นไฟ = Model "Generator" ใน Map.Generators (attr RepairProgress 0-100, ลูก HitBox,
--   GeneratorPoint1-4) / พาเลต = Model ชื่อมีคำว่า pallet (เช่น "Palletwrong") มี HumanoidRootPart
-- ตัวละคร: attr speedboost (ความเร็วคูณ ของเกมตั้ง 1) / ลูก CheckInterractable attr isRepairing
-- Skill check: PlayerGui.SkillCheckPromptGui.Check (Line / Goal = ImageLabel หมุนตาม Rotation)
--   สคริปต์ในตัวละคร Skillcheck-gen / Skillcheck-player: กด Space ระหว่าง Check.Visible -> เทียบ Line.Rotation กับ
--   Goal.Rotation: Goal+102..116 = success (Great) / ..159 = neutral / อื่น = fail -> SkillCheckResultEvent
-- อีเว้นท์: ReplicatedStorage.Remotes.Events.Christmas.gift (ถือ Gift ไปส่ง ChristmasTree) - ไม่มีของในแมพนอกช่วงอีเว้นท์

local VirtualInputManager = game:GetService("VirtualInputManager")
local Lighting = game:GetService("Lighting")
local GuiService = game:GetService("GuiService")

local function GetCharacter()
    return LocalPlayer.Character
end

local function GetRoot()
    local Character = GetCharacter()
    return Character and Character:FindFirstChild("HumanoidRootPart")
end

local function TeamName(Player)
    return Player.Team and Player.Team.Name or ""
end

local function IsSurvivor()
    return TeamName(LocalPlayer) == "Survivors"
end

local function GetMap()
    return workspace:FindFirstChild("Map")
end

-- รายการเครื่องปั่นไฟ / พาเลตในแมพ - ไล่ descendant ทั้งแมพหนัก (แมพละหลายพันชิ้น) -> จำไว้ 3 วิ
local MapCache = { At = -math.huge, Map = nil, Generators = { }, Pallets = { } }

local function ScanMap()
    local Map = GetMap()
    if Map == MapCache.Map and os.clock() - MapCache.At < 3 then return MapCache end

    local Generators, Pallets = { }, { }
    if Map then
        for _, Object in ipairs(Map:GetDescendants()) do
            if Object:IsA("Model") then
                if Object.Name == "Generator" then
                    table.insert(Generators, Object)
                elseif Object.Name:lower():find("pallet") and Object:FindFirstChild("HumanoidRootPart") then
                    table.insert(Pallets, Object)
                end
            end
        end
    end

    MapCache = { At = os.clock(), Map = Map, Generators = Generators, Pallets = Pallets }
    return MapCache
end

local function GeneratorDone(Generator)
    return (tonumber(Generator:GetAttribute("RepairProgress")) or 0) >= 100
end

local function GeneratorPart(Generator)
    return Generator:FindFirstChild("HitBox") or Generator.PrimaryPart or Generator:FindFirstChildWhichIsA("BasePart")
end

---- ============ Main ============ ----

Window:Category("General")

local MainPage = Window:Page({ Name = "Main", Icon = "activity", Columns = 2 })

-- Auto Skill Check: ระหว่างหน้าต่างเช็คโชว์ ย้าย Goal ให้ Line อยู่กลางช่อง Great (Goal+109) ทุกเฟรม แล้วกด Space ครั้งเดียว
-- (เกมอ่าน Rotation ตอนรับปุ่ม = ยังอยู่ในช่องแม้ Line หมุนต่อระหว่างนั้น) / โหมด King Scourge ของฆาตกรต้องกดหลายครั้ง
-- = ยังโชว์อยู่เกิน 0.3 วิหลังกด -> กดซ้ำ
-- ของเดิม: กด Space ทุกเฟรมตลอดที่หน้าต่างโชว์ + ไล่ descendant ทั้งแมพทุกเฟรมเพื่อหาเครื่องที่ใกล้สุด (ไม่ได้ใช้ผล)
local SkillCheck = { Running = false, PressedAt = nil }

function SkillCheck.Press()
    if LocalPlayer:GetAttribute("platform") == "Mobile" then
        -- มือถือ: ปุ่ม action ของเกม (Survivor-mob.Controls.action) เลือกผ่าน GuiService แล้วกด Return
        local Gui = LocalPlayer.PlayerGui:FindFirstChild("Survivor-mob")
        local Button = Gui and Gui:FindFirstChild("Controls") and Gui.Controls:FindFirstChild("action")
        if Button then
            GuiService.SelectedObject = Button
            VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Return, false, game)
            task.wait()
            VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Return, false, game)
            GuiService.SelectedObject = nil
            return
        end
    end
    VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
    task.wait()
    VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
end

function SkillCheck.Start()
    if SkillCheck.Running then return end
    SkillCheck.Running = true
    task.spawn(function()
        while Alive() and Config().AutoSkillCheck do
            local Gui = LocalPlayer.PlayerGui:FindFirstChild("SkillCheckPromptGui")
            local Check = Gui and Gui:FindFirstChild("Check")
            if Check and Check.Visible then
                local Line, Goal = Check:FindFirstChild("Line"), Check:FindFirstChild("Goal")
                if Line and Goal then
                    Goal.Rotation = Line.Rotation - 109
                    if not SkillCheck.PressedAt or os.clock() - SkillCheck.PressedAt > 0.3 then
                        SkillCheck.PressedAt = os.clock()
                        pcall(SkillCheck.Press)
                    end
                end
            else
                SkillCheck.PressedAt = nil
            end
            RunService.RenderStepped:Wait()
        end
        SkillCheck.Running = false
    end)
end

local GeneratorSection = MainPage:Section({ Name = "Generator", Icon = "activity", Side = 1 })

GeneratorSection:Toggle({
    Name = "Auto Skill Check",
    Description = "Hit every generator / healing skill check in the Great zone",
    Flag = "VDAutoSkillCheck",
    Default = Config().AutoSkillCheck,
    Callback = function(Value)
        Config().AutoSkillCheck = Value
        SaveConfiguration()
        if Value then SkillCheck.Start() end
    end
})

-- ของเดิมวาร์ปไล่ทุกเครื่องที่ยังไม่เสร็จในลูปเดียว = ไปจบที่เครื่องสุดท้ายในลิสต์ -> ไปเครื่องที่ใกล้สุดเครื่องเดียว
GeneratorSection:Button({
    Name = "Teleport to Generator",
    Callback = function()
        local Root = GetRoot()
        if not Root then return end
        local Best, BestDistance = nil, math.huge
        for _, Generator in ipairs(ScanMap().Generators) do
            local Part = GeneratorPart(Generator)
            if Part and not GeneratorDone(Generator) then
                local Distance = (Part.Position - Root.Position).Magnitude
                if Distance < BestDistance then Best, BestDistance = Part, Distance end
            end
        end
        if not Best then
            Library:Notify("Generator", "No unfinished generator found", 4)
            return
        end
        Root.CFrame = Best.CFrame * CFrame.new(-5, 0, 0)
    end
})

-- Hitbox: ไฮไลต์ HumanoidRootPart ของคนอื่น (ลูปเดียว - ของเดิมต่อ CharacterAdded / PlayerAdded ใหม่ทุกครั้งที่กดเปิด)
-- Expand Hitbox เอาออกแล้ว (2026-10-18): เกมตัดสินการโดนตีฝั่ง server ทั้งหมด - Attacks.BasicAttack / Lunge ยิงไปไม่มีเป้า
-- (KillerActionController) แล้ว server ตอบ LungeDetect เอง = ขยาย part ฝั่ง client ไม่มีผลกับ server -> ใช้ Aim Assist แทน
local Hitbox = { Running = false }

function Hitbox.Apply(Root, Show)
    local Mark = Root:FindFirstChild("Valkyrie_Hitbox")
    if Show and not Mark then
        Mark = Instance.new("Highlight")
        Mark.Name = "Valkyrie_Hitbox"
        Mark.FillColor = Color3.fromRGB(255, 170, 0)
        Mark.FillTransparency = 0.5
        Mark.OutlineTransparency = 1
        Mark.Parent = Root
        Root.Transparency = 0.8
    elseif not Show and Mark then
        Mark:Destroy()
        Root.Transparency = 1
    end
end

function Hitbox.Step()
    local Show = Config().ShowHitbox
    for _, Player in ipairs(Players:GetPlayers()) do
        local Root = Player ~= LocalPlayer and Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
        if Root then pcall(Hitbox.Apply, Root, Show) end
    end
end

function Hitbox.Start()
    if Hitbox.Running then return end
    Hitbox.Running = true
    task.spawn(function()
        while Alive() and Config().ShowHitbox do
            Hitbox.Step()
            task.wait(0.5)
        end
        Hitbox.Step() -- ปิดแล้ว = ล้างไฮไลต์
        Hitbox.Running = false
    end)
end

-- Aim Assist (ฆาตกร): ผู้รอดที่ใกล้สุดอยู่ในระยะ = หมุนตัวเราเข้าหาทุกเฟรม (แนวราบ ไม่วาป) - server ตัดสินท่าตี
-- จากตำแหน่ง/ทิศของตัวเรา หันตรงเป้า = ตีโดนง่ายขึ้น / ข้ามคนที่ล้มอยู่ (Knocked) กับคนที่ถูกอุ้ม/แขวน
local AimAssist = { Running = false }

function AimAssist.Target(Root)
    local Range = math.clamp(tonumber(Config().AimAssistRange) or 12, 4, 30)
    local Best, BestDistance = nil, Range
    for _, Player in ipairs(Players:GetPlayers()) do
        local Character = Player ~= LocalPlayer and TeamName(Player) == "Survivors" and Player.Character
        local Other = Character and Character:FindFirstChild("HumanoidRootPart")
        if Other and not Character:GetAttribute("Knocked") and (tonumber(Character:GetAttribute("HookedProgress")) or 100) >= 100 then
            local Distance = (Other.Position - Root.Position).Magnitude
            if Distance < BestDistance then Best, BestDistance = Other, Distance end
        end
    end
    return Best
end

function AimAssist.Start()
    if AimAssist.Running then return end
    AimAssist.Running = true
    task.spawn(function()
        while Alive() and Config().AimAssist do
            local Root = GetRoot()
            if Root and TeamName(LocalPlayer) == "Killer" and not GetCharacter():GetAttribute("IsCarrying") then
                local Target = AimAssist.Target(Root)
                if Target then
                    local Flat = Vector3.new(Target.Position.X, Root.Position.Y, Target.Position.Z)
                    if (Flat - Root.Position).Magnitude > 0.5 then
                        Root.CFrame = CFrame.lookAt(Root.Position, Flat)
                    end
                end
            end
            RunService.RenderStepped:Wait()
        end
        AimAssist.Running = false
    end)
end

local HitboxSection = MainPage:Section({ Name = "Hitbox", Icon = "target", Side = 2 })

HitboxSection:Toggle({
    Name = "Show Hitbox",
    Description = "Highlight other players' hitbox",
    Flag = "VDShowHitbox",
    Default = Config().ShowHitbox,
    Callback = function(Value)
        Config().ShowHitbox = Value
        SaveConfiguration()
        Hitbox.Start()
    end
})

HitboxSection:Toggle({
    Name = "Aim Assist",
    Description = "Killer - turn to face the nearest survivor in range so attacks land",
    Flag = "VDAimAssist",
    Default = Config().AimAssist,
    Callback = function(Value)
        Config().AimAssist = Value
        SaveConfiguration()
        if Value then AimAssist.Start() end
    end
})

HitboxSection:Slider({
    Name = "Aim Assist Range",
    Flag = "VDAimAssistRange",
    Min = 4,
    Max = 30,
    Default = Config().AimAssistRange,
    Suffix = " studs",
    Callback = function(Value)
        Config().AimAssistRange = Value
        SaveConfiguration()
    end
})

-- อีเว้นท์คริสต์มาส: ถือ Gift อยู่ = ไปยืนบนต้นคริสต์มาสจนส่งเสร็จ / ไม่ถือ = ไปที่ Gift ในแมพแล้วยิง remote gift
local Gift = { Running = false }

function Gift.Find(Pattern, Exact)
    local Map = GetMap()
    if not Map then return nil end
    for _, Object in ipairs(Map:GetDescendants()) do
        if (Exact and Object.Name == Pattern) or (not Exact and Object.Name:lower():find(Pattern)) then
            return Object
        end
    end
    return nil
end

function Gift.Step()
    local Character, Root = GetCharacter(), GetRoot()
    if not (Character and Root) then return end
    local Remote = ReplicatedStorage:FindFirstChild("Remotes")
    Remote = Remote and Remote:FindFirstChild("Events")
    Remote = Remote and Remote:FindFirstChild("Christmas")
    Remote = Remote and Remote:FindFirstChild("gift")
    if not Remote then return end

    if Character:FindFirstChild("Gift") then
        local Tree = Gift.Find("christmastree", false)
        if not Tree then return end
        Root.CFrame = Tree:GetPivot() * CFrame.new(0, 5, 0)
        local Deadline = os.clock() + 10
        repeat task.wait(0.1) until not Character:FindFirstChild("Gift") or os.clock() > Deadline or not Alive()
        return
    end

    local Item = Gift.Find("Gift", true)
    if Item and Item:FindFirstChild("GiftHandle") then
        Root.CFrame = Item:GetPivot() * CFrame.new(0, 5, 0)
        task.wait(0.5)
        Remote:FireServer(Item.GiftHandle)
    end
end

function Gift.Start()
    if Gift.Running then return end
    Gift.Running = true
    task.spawn(function()
        while Alive() and Config().GrabGift do
            pcall(Gift.Step)
            task.wait(1)
        end
        Gift.Running = false
    end)
end

-- Killer Alert: อ่านตำแหน่งอย่างเดียว (ไม่ยิง remote) - ฆาตกรเข้ามาในระยะ = แจ้งเตือนครั้งเดียว
-- ออกไปไกลกว่าระยะ + 10 ค่อยพร้อมเตือนรอบใหม่ (กันเด้งซ้ำตอนยืนอยู่ตรงขอบระยะ)
local KillerAlert = { Running = false, Warned = false }

function KillerAlert.Step()
    local Root = GetRoot()
    if not (Root and IsSurvivor()) then
        KillerAlert.Warned = false
        return
    end
    local Range = math.clamp(tonumber(Config().KillerAlertDistance) or 50, 10, 200)
    local Nearest = math.huge
    for _, Player in ipairs(Players:GetPlayers()) do
        local Other = Player ~= LocalPlayer and TeamName(Player) == "Killer" and Player.Character
        local OtherRoot = Other and Other:FindFirstChild("HumanoidRootPart")
        if OtherRoot then Nearest = math.min(Nearest, (OtherRoot.Position - Root.Position).Magnitude) end
    end
    if Nearest <= Range and not KillerAlert.Warned then
        KillerAlert.Warned = true
        Library:Notify("Killer Nearby", string.format("%d m", math.floor(Nearest)), 3)
    elseif Nearest > Range + 10 then
        KillerAlert.Warned = false
    end
end

function KillerAlert.Start()
    if KillerAlert.Running then return end
    KillerAlert.Running = true
    task.spawn(function()
        while Alive() and Config().KillerAlert do
            pcall(KillerAlert.Step)
            task.wait(0.25)
        end
        KillerAlert.Running = false
    end)
end

local AlertSection = MainPage:Section({ Name = "Alerts", Icon = "shield", Side = 1 })

AlertSection:Toggle({
    Name = "Killer Alert",
    Description = "Notify when the killer comes within the alert distance (survivors only)",
    Flag = "VDKillerAlert",
    Default = Config().KillerAlert,
    Callback = function(Value)
        Config().KillerAlert = Value
        SaveConfiguration()
        if Value then KillerAlert.Start() end
    end
})

AlertSection:Slider({
    Name = "Alert Distance",
    Flag = "VDKillerAlertDistance",
    Min = 10,
    Max = 200,
    Default = Config().KillerAlertDistance,
    Suffix = " studs",
    Callback = function(Value)
        Config().KillerAlertDistance = Value
        SaveConfiguration()
    end
})

-- Medal Quest (หน้า medalpage ของเกม): Remotes.Events.Medal.MedalQuestStatus:InvokeServer() ->
-- { task1, task2, claimed, ownsRewards, noMedal } / ครบ 2 งานและยังไม่รับ = MedalQuestClaim:InvokeServer() -> { success }
-- เช็คทุก 60 วิ (เกมเองเช็คตอนเปิดหน้า) / รับแล้ว = หยุดถามจนกว่าจะรันสคริปต์ใหม่
local Medal = { Running = false, Done = false }

function Medal.Remote(Name)
    local Folder = ReplicatedStorage:FindFirstChild("Remotes")
    Folder = Folder and Folder:FindFirstChild("Events")
    Folder = Folder and Folder:FindFirstChild("Medal")
    return Folder and Folder:FindFirstChild(Name)
end

function Medal.Step()
    local Status, Claim = Medal.Remote("MedalQuestStatus"), Medal.Remote("MedalQuestClaim")
    if not (Status and Claim) then return end
    local Ok, State = pcall(Status.InvokeServer, Status)
    if not (Ok and type(State) == "table") then return end
    if State.claimed == true or State.ownsRewards == true then
        Medal.Done = true
        return
    end
    if State.task1 == true and State.task2 == true then
        local Ok2, Result = pcall(Claim.InvokeServer, Claim)
        if Ok2 and type(Result) == "table" and Result.success then
            Medal.Done = true
            Library:Notify("Medal Quest", "Medal quest reward claimed", 5)
        end
    end
end

function Medal.Start()
    if Medal.Running then return end
    Medal.Running = true
    task.spawn(function()
        while Alive() and Config().AutoMedalQuest and not Medal.Done do
            Medal.Step()
            for _ = 1, 60 do
                if not (Alive() and Config().AutoMedalQuest) then break end
                task.wait(1)
            end
        end
        Medal.Running = false
    end)
end

local RewardSection = MainPage:Section({ Name = "Rewards", Icon = "coins", Side = 2 })

RewardSection:Toggle({
    Name = "Auto Claim Medal Quest",
    Description = "Claim the medal quest reward once both tasks are done",
    Flag = "VDAutoMedalQuest",
    Default = Config().AutoMedalQuest,
    Callback = function(Value)
        Config().AutoMedalQuest = Value
        SaveConfiguration()
        if Value then Medal.Start() end
    end
})

local EventSection = MainPage:Section({ Name = "Event", Icon = "puzzle", Side = 2 })

EventSection:Toggle({
    Name = "Grab All Gifts",
    Description = "Christmas event - pick up gifts and deliver them to the tree",
    Flag = "VDGrabGift",
    Default = Config().GrabGift,
    Callback = function(Value)
        Config().GrabGift = Value
        SaveConfiguration()
        if Value then Gift.Start() end
    end
})

---- ============ Visual ============ ----

local VisualPage = Window:Page({ Name = "Visual", Icon = "eye", Columns = 2 })

-- ESP: ลูปเดียวทุก 0.25 วิ (ของเดิมวนทุกเฟรม + ผู้รอด/ฆาตกรใช้ชื่อเดียวกัน = ปิดอันหนึ่งลบของอีกอันด้วย /
-- พาเลตใช้ชื่อ highlight เดียวกับเครื่องปั่นไฟ = ปิดพาเลตแล้วเครื่องปั่นไฟหายด้วย) -> ชื่อแยกต่อประเภท
local Esp = { Running = false }
local EspNames = { Player = "Valkyrie_ESP", Tag = "Valkyrie_ESPTag", Generator = "Valkyrie_GenESP", Pallet = "Valkyrie_PalletESP" }

function Esp.Highlight(Parent, Name, Color)
    local Mark = Parent:FindFirstChild(Name)
    if not Mark then
        Mark = Instance.new("Highlight")
        Mark.Name = Name
        Mark.FillColor = Color
        Mark.FillTransparency = 0.5
        Mark.OutlineColor = Color3.fromRGB(255, 255, 255)
        Mark.OutlineTransparency = 1
        Mark.Parent = Parent
    end
    return Mark
end

function Esp.Remove(Parent, Name)
    local Mark = Parent and Parent:FindFirstChild(Name)
    if Mark then Mark:Destroy() end
end

function Esp.Tag(Head, Text)
    local Tag = Head:FindFirstChild(EspNames.Tag)
    if not Tag then
        Tag = Instance.new("BillboardGui")
        Tag.Name = EspNames.Tag
        Tag.AlwaysOnTop = true
        Tag.Size = UDim2.new(0, 200, 0, 50)
        Tag.StudsOffset = Vector3.new(0, 2.5, 0)
        local Label = Instance.new("TextLabel")
        Label.Name = "Text"
        Label.BackgroundTransparency = 1
        Label.Size = UDim2.new(1, 0, 1, 0)
        Label.FontFace = Font.new("rbxasset://fonts/families/Inconsolata.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)
        Label.TextColor3 = Color3.fromRGB(255, 255, 255)
        Label.TextStrokeTransparency = 0.5
        Label.TextSize = 14
        Label.TextWrapped = true
        Label.Parent = Tag
        Tag.Parent = Head
    end
    Tag.Text.Text = Text
    Tag.Enabled = Text ~= ""
end

function Esp.Step()
    local C = Config()
    local MyRoot = GetRoot()

    for _, Player in ipairs(Players:GetPlayers()) do
        local Character = Player ~= LocalPlayer and Player.Character
        if Character then
            local Team = TeamName(Player)
            local Want = (Team == "Survivors" and C.SurvivorESP) or (Team == "Killer" and C.KillerESP)
            local Head = Character:FindFirstChild("Head")
            if Want and Head then
                Esp.Highlight(Character, EspNames.Player, Team == "Killer" and Color3.fromRGB(255, 0, 0) or Color3.fromRGB(85, 255, 0))
                local Root = Character:FindFirstChild("HumanoidRootPart")
                local Text = C.ESPName and Player.Name or ""
                if C.ESPDistance and Root and MyRoot then
                    Text = Text .. string.format(" [ %dm ]", math.floor((Root.Position - MyRoot.Position).Magnitude))
                end
                Esp.Tag(Head, Text)
            else
                Esp.Remove(Character, EspNames.Player)
                Esp.Remove(Head, EspNames.Tag)
            end
        end
    end

    local Scan = ScanMap()
    -- เครื่องปั่นไฟ: ไฮไลต์ + ป้าย % ที่ซ่อมไปแล้ว (attr RepairProgress) เหนือ HitBox
    for _, Generator in ipairs(Scan.Generators) do
        local Part = GeneratorPart(Generator)
        if C.GeneratorESP and not GeneratorDone(Generator) then
            Esp.Highlight(Generator, EspNames.Generator, Color3.fromRGB(0, 150, 255))
            if Part then
                local Progress = math.floor(tonumber(Generator:GetAttribute("RepairProgress")) or 0)
                local Text = string.format("%d%%", Progress)
                if C.ESPDistance and MyRoot then
                    Text = Text .. string.format(" [ %dm ]", math.floor((Part.Position - MyRoot.Position).Magnitude))
                end
                Esp.Tag(Part, Text)
            end
        else
            Esp.Remove(Generator, EspNames.Generator)
            Esp.Remove(Part, EspNames.Tag)
        end
    end
    for _, Pallet in ipairs(Scan.Pallets) do
        if C.PalletESP then
            Esp.Highlight(Pallet, EspNames.Pallet, Color3.fromRGB(255, 234, 0))
        else
            Esp.Remove(Pallet, EspNames.Pallet)
        end
    end
end

function Esp.Clear()
    for _, Player in ipairs(Players:GetPlayers()) do
        local Character = Player.Character
        if Character then
            Esp.Remove(Character, EspNames.Player)
            Esp.Remove(Character:FindFirstChild("Head"), EspNames.Tag)
        end
    end
    for _, Generator in ipairs(MapCache.Generators) do
        Esp.Remove(Generator, EspNames.Generator)
        Esp.Remove(GeneratorPart(Generator), EspNames.Tag)
    end
    for _, Pallet in ipairs(MapCache.Pallets) do Esp.Remove(Pallet, EspNames.Pallet) end
end

function Esp.Enabled()
    local C = Config()
    return C.SurvivorESP or C.KillerESP or C.GeneratorESP or C.PalletESP
end

function Esp.Start()
    if Esp.Running then return end
    Esp.Running = true
    task.spawn(function()
        while Alive() and Esp.Enabled() do
            pcall(Esp.Step)
            task.wait(0.25)
        end
        pcall(Esp.Step) -- ประเภทที่เพิ่งปิด = ลบทิ้ง
        Esp.Running = false
    end)
end

local EspSection = VisualPage:Section({ Name = "ESP", Icon = "eye", Side = 1 })

local function EspToggle(Name, Key, Description)
    EspSection:Toggle({
        Name = Name,
        Description = Description,
        Flag = "VD" .. Key,
        Default = Config()[Key],
        Callback = function(Value)
            Config()[Key] = Value
            SaveConfiguration()
            Esp.Start()
        end
    })
end

EspToggle("Survivor ESP", "SurvivorESP")
EspToggle("Killer ESP", "KillerESP")
EspToggle("Generator ESP", "GeneratorESP", "Unfinished generators only - shows repair %")
EspToggle("Pallet ESP", "PalletESP")

EspSection:Toggle({
    Name = "Show Name",
    Flag = "VDESPName",
    Default = Config().ESPName,
    Callback = function(Value)
        Config().ESPName = Value
        SaveConfiguration()
    end
})

EspSection:Toggle({
    Name = "Show Distance",
    Flag = "VDESPDistance",
    Default = Config().ESPDistance,
    Callback = function(Value)
        Config().ESPDistance = Value
        SaveConfiguration()
    end
})

-- Full Bright: จำค่าแสงตอนเปิด แล้วคืนตอนปิด (ของเดิมเซฟใน Settings.Lighting ที่เป็น list = ค่าไม่เคยถูกจำ)
local Bright = { Running = false, Saved = nil }

function Bright.Start()
    if Bright.Running then return end
    Bright.Running = true
    Bright.Saved = { Ambient = Lighting.Ambient, Brightness = Lighting.Brightness, OutdoorAmbient = Lighting.OutdoorAmbient }
    task.spawn(function()
        while Alive() and Config().FullBright do
            Lighting.Ambient = Color3.fromRGB(255, 255, 255)
            Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
            Lighting.Brightness = 4
            task.wait(0.5)
        end
        for Key, Value in pairs(Bright.Saved or { }) do pcall(function() Lighting[Key] = Value end) end
        Bright.Running = false
    end)
end

local LightingSection = VisualPage:Section({ Name = "Lighting", Icon = "wand-2", Side = 1 })

LightingSection:Toggle({
    Name = "Full Bright",
    Flag = "VDFullBright",
    Default = Config().FullBright,
    Callback = function(Value)
        Config().FullBright = Value
        SaveConfiguration()
        if Value then Bright.Start() end
    end
})

-- Crosshair: เส้นบน/ล่าง/ซ้าย/ขวา กลางจอ (ของเดิมตั้งค่าเริ่มต้นเปิด แต่สร้างตอนกด toggle เท่านั้น = โหลดมาไม่ขึ้น)
local Crosshair = { Gui = nil, Lines = { } }

function Crosshair.Color()
    local Color = Config().CrosshairColor
    if type(Color) ~= "table" then return Color3.new(1, 1, 1) end
    return Color3.fromRGB(tonumber(Color[1]) or 255, tonumber(Color[2]) or 255, tonumber(Color[3]) or 255)
end

function Crosshair.Update()
    local C = Config()
    local Size, Thickness = tonumber(C.CrosshairSize) or 15, tonumber(C.CrosshairThickness) or 2
    for Name, Line in pairs(Crosshair.Lines) do
        Line.BackgroundColor3 = Crosshair.Color()
        Line.BackgroundTransparency = tonumber(C.CrosshairTransparency) or 0.5
        if Name == "Top" or Name == "Bottom" then
            Line.Size = UDim2.new(0, Thickness, 0, Size)
        else
            Line.Size = UDim2.new(0, Size, 0, Thickness)
        end
    end
end

function Crosshair.Destroy()
    if Crosshair.Gui then pcall(function() Crosshair.Gui:Destroy() end) end
    Crosshair.Gui, Crosshair.Lines = nil, { }
end

function Crosshair.Create()
    Crosshair.Destroy()
    local Gui = Instance.new("ScreenGui")
    Gui.Name = "\0"
    Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    Gui.ResetOnSpawn = false
    Gui.IgnoreGuiInset = true
    local Ok, Parent = pcall(function() return gethui and gethui() or game:GetService("CoreGui") end)
    Gui.Parent = Ok and Parent or LocalPlayer.PlayerGui
    table.insert(getgenv().ValkyrieGuis, Gui)

    local Anchors = { Top = Vector2.new(0.5, 1), Bottom = Vector2.new(0.5, 0), Left = Vector2.new(1, 0.5), Right = Vector2.new(0, 0.5) }
    for Name, Anchor in pairs(Anchors) do
        local Line = Instance.new("Frame")
        Line.Name = Name
        Line.AnchorPoint = Anchor
        Line.Position = UDim2.fromScale(0.5, 0.5)
        Line.BorderSizePixel = 0
        local Stroke = Instance.new("UIStroke")
        Stroke.Color = Color3.new(0, 0, 0)
        Stroke.Thickness = 1
        Stroke.Parent = Line
        Line.Parent = Gui
        Crosshair.Lines[Name] = Line
    end
    Crosshair.Gui = Gui
    Crosshair.Update()
end

local CrosshairSection = VisualPage:Section({ Name = "Crosshair", Icon = "target", Side = 2 })

CrosshairSection:Toggle({
    Name = "Enable Crosshair",
    Flag = "VDCrosshair",
    Default = Config().Crosshair,
    Callback = function(Value)
        Config().Crosshair = Value
        SaveConfiguration()
        if Value then Crosshair.Create() else Crosshair.Destroy() end
    end
})

CrosshairSection:Colorpicker({
    Name = "Crosshair Color",
    Flag = "VDCrosshairColor",
    Default = Crosshair.Color(),
    Callback = function(Color)
        if typeof(Color) ~= "Color3" then return end
        Config().CrosshairColor = { math.floor(Color.R * 255), math.floor(Color.G * 255), math.floor(Color.B * 255) }
        SaveConfiguration()
        Crosshair.Update()
    end
})

local function CrosshairSlider(Name, Key, Min, Max, Decimals)
    CrosshairSection:Slider({
        Name = Name,
        Flag = "VD" .. Key,
        Min = Min,
        Max = Max,
        Decimals = Decimals,
        Default = Config()[Key],
        Callback = function(Value)
            Config()[Key] = Value
            SaveConfiguration()
            Crosshair.Update()
        end
    })
end

CrosshairSlider("Crosshair Size", "CrosshairSize", 5, 50, 1)
CrosshairSlider("Crosshair Thickness", "CrosshairThickness", 1, 5, 1)
CrosshairSlider("Crosshair Transparency", "CrosshairTransparency", 0, 1, 0.1)

---- ============ Character ============ ----

local CharacterPage = Window:Page({ Name = "Character", Icon = "users", Columns = 2 })

-- Speed Boost: attr speedboost ของตัวละคร (เกมตั้ง 1 / เปลี่ยนเองตอนโดนตี / วิ่ง)
-- ผู้รอด: เกมเปลี่ยนค่าแล้วรอ 3-4 วิค่อยตั้งกลับ (ห่างกันอย่างน้อย 5 วิ) เหมือนของเดิม / กำลังซ่อมเครื่อง = ไม่แตะ
-- ฆาตกร (ผู้ใช้ 2026-10-18): KillerActionController ตั้ง WalkSpeed = attr Speed x speedboost ทุก 0.2 วิ -> ตั้ง speedboost
--   เหมือนกัน แต่เพิ่มอย่างเดียว (บัฟของเกม เช่น bloodlust สูงกว่าค่าเรา = ไม่ไปลด)
local Speed = { Running = false, Applied = false, PendingAt = nil, LastSet = 0 }

-- คืน (เปิดอยู่ไหม, ค่าเป้า, เพิ่มอย่างเดียวไหม) ตามทีมตอนนี้
function Speed.Mode()
    local C, Team = Config(), TeamName(LocalPlayer)
    if Team == "Survivors" then
        return C.SpeedBoost, math.clamp(tonumber(C.SpeedBoostValue) or 1.1, 1, 2), false
    elseif Team == "Killer" then
        return C.KillerSpeed, math.clamp(tonumber(C.KillerSpeedValue) or 1.1, 1, 2), true
    end
    return false, 1, false
end

function Speed.Repairing(Character)
    local Check = Character:FindFirstChild("CheckInterractable")
    return (tonumber(Character:GetAttribute("repairing")) or 0) > 0 or (Check and Check:GetAttribute("isRepairing") == true)
end

function Speed.Set(Character, Value)
    Character:SetAttribute("speedboost", tonumber(string.format("%.2f", Value)))
    Speed.LastSet = os.clock()
end

-- ปิด / เปลี่ยนทีม: คืน 1 เฉพาะตอนค่ายังเป็นค่าที่เราตั้ง (เกมเปลี่ยนเป็นค่าอื่นแล้ว = ไม่แตะ)
function Speed.Restore(Target)
    local Character = GetCharacter()
    if Speed.Applied and Character then
        local Current = tonumber(Character:GetAttribute("speedboost")) or 1
        if math.abs(Current - Target) <= 0.01 then pcall(Speed.Set, Character, 1) end
    end
    Speed.Applied, Speed.PendingAt = false, nil
end

function Speed.Step()
    local Character = GetCharacter()
    if not (Character and Character.Parent) then return end
    local Enabled, Target, RaiseOnly = Speed.Mode()
    if not Enabled then
        Speed.Restore(Speed.LastTarget or Target)
        return
    end
    Speed.LastTarget = Target
    if not RaiseOnly and Speed.Repairing(Character) then
        Speed.PendingAt = nil
        return
    end

    local Current = tonumber(Character:GetAttribute("speedboost")) or 1
    local Needed = RaiseOnly and Current < Target - 0.01 or (not RaiseOnly and math.abs(Current - Target) > 0.01)
    if not Needed then
        Speed.PendingAt = nil
        return
    end

    -- เปิดครั้งแรก / ตัวละครใหม่ = ตั้งทันที
    if not Speed.Applied then
        Speed.Set(Character, Target)
        Speed.Applied = true
        return
    end

    Speed.PendingAt = Speed.PendingAt or (os.clock() + 3 + math.random())
    if os.clock() >= Speed.PendingAt and os.clock() - Speed.LastSet >= 5 then
        Speed.Set(Character, Target)
        Speed.PendingAt = nil
    end
end

function Speed.Start()
    if Speed.Running then return end
    Speed.Running = true
    task.spawn(function()
        while Alive() and (Config().SpeedBoost or Config().KillerSpeed) do
            pcall(Speed.Step)
            task.wait(0.5)
        end
        Speed.Restore(Speed.LastTarget or 1)
        Speed.Running = false
    end)
end

TrackConnection(LocalPlayer.CharacterAdded:Connect(function()
    Speed.Applied, Speed.PendingAt = false, nil
end))
TrackConnection(LocalPlayer:GetPropertyChangedSignal("Team"):Connect(function()
    Speed.Applied, Speed.PendingAt = false, nil
end))

-- เลื่อนค่าแล้วตั้งให้ทันที (ถ้าทีมตรงกับ slider นั้นและเราเคยตั้งไว้แล้ว)
local function ApplySpeedNow(Team)
    local Character = GetCharacter()
    local Enabled, Target = Speed.Mode()
    if Enabled and Speed.Applied and Character and TeamName(LocalPlayer) == Team then
        pcall(Speed.Set, Character, Target)
        Speed.LastTarget = Target
    end
end

local SpeedSection = CharacterPage:Section({ Name = "Speed", Icon = "wind", Side = 1 })

SpeedSection:Toggle({
    Name = "Speed Boost",
    Description = "Survivors only - put back a few seconds after the game changes it",
    Flag = "VDSpeedBoost",
    Default = Config().SpeedBoost,
    Callback = function(Value)
        Config().SpeedBoost = Value
        SaveConfiguration()
        Speed.Start()
    end
})

SpeedSection:Slider({
    Name = "Speed Value",
    Description = "Default 1.1 - maximum 2",
    Flag = "VDSpeedBoostValue",
    Min = 1,
    Max = 2,
    Decimals = 0.05,
    Default = Config().SpeedBoostValue,
    Suffix = "x",
    Callback = function(Value)
        Config().SpeedBoostValue = Value
        SaveConfiguration()
        ApplySpeedNow("Survivors")
    end
})

SpeedSection:Toggle({
    Name = "Killer Speed Boost",
    Description = "Killer only - raises your speed multiplier, never lowers a game boost",
    Flag = "VDKillerSpeed",
    Default = Config().KillerSpeed,
    Callback = function(Value)
        Config().KillerSpeed = Value
        SaveConfiguration()
        Speed.Start()
    end
})

SpeedSection:Slider({
    Name = "Killer Speed Value",
    Description = "Default 1.1 - maximum 2",
    Flag = "VDKillerSpeedValue",
    Min = 1,
    Max = 2,
    Decimals = 0.05,
    Default = Config().KillerSpeedValue,
    Suffix = "x",
    Callback = function(Value)
        Config().KillerSpeedValue = Value
        SaveConfiguration()
        ApplySpeedNow("Killer")
    end
})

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
    Flag = "VDTheme",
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
    Flag = "VDAntiAFK",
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
    Flag = "VDAutoRejoin",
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
    Flag = "VDAutoExecutor",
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
    Flag = "VDMinimizeBind",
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
    Flag = "VDFPSValue",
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
    Flag = "VDFPSLock",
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

---- ============ Language ============ ----

local LanguageSection = ConfigPage:Section({
    Name = "Language",
    Icon = "90816903776498",
    Side = 2
})

LanguageSection:Dropdown({
    Name = "Select Language",
    Flag = "VDLanguage",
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

    -- ลูปทุกตัวเช็ค Alive() แล้วหยุดเอง - ของที่ทิ้งไว้ในโลกต้องล้างตรงนี้
    pcall(Esp.Clear)
    pcall(Crosshair.Destroy)
    pcall(function()
        for _, Player in ipairs(Players:GetPlayers()) do
            local Root = Player ~= LocalPlayer and Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")
            if Root then Hitbox.Apply(Root, false) end
        end
    end)
    pcall(function()
        for Key, Value in pairs(Bright.Running and Bright.Saved or { }) do Lighting[Key] = Value end
    end)

    for _, Connection in ipairs(SessionConnections) do
        pcall(function() Connection:Disconnect() end)
    end
    table.clear(SessionConnections)

    pcall(function()
        Library:Unload()
    end)

    getgenv().ValkyrieCleanup = nil
end
