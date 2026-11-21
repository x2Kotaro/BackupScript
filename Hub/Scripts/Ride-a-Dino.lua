pcall(function()
    game.Players.LocalPlayer.DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Invisicam
end)

getgenv().ConfigurationTable = {}

local FolderConfiguration = "Valkyrie Hub"
local FolderSettings = "Valkyrie Hub/RideADino"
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

local filenameConfiguration = FolderConfiguration .. "/" .. "Setting_RAD_" .. LocalPlayer.Name .. ".json"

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
    ["NoCrash"] = true,
    ["FarmTeleport"] = true,
    ["AutoDeposit"] = true,
    ["EndRideAt"] = 5,
    ["MaxRideMinutes"] = 5,
    ["ScanRange"] = 1000,
    ["TargetRarity"] = { },
    ["TargetDinos"] = { },
    ["TargetMutation"] = { },

    -- Game
    ["AutoClaimIndex"] = true,
    ["AutoClaimOffline"] = true,
    ["AutoUpgradePen"] = false,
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
        return "RADAuto" .. AutoFlag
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
            gameInfo = "Ride a Dino",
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
    ["General"] = "ทั่วไป",
    ["Main"] = "หน้าหลัก",
    ["Rewards"] = "รางวัล",
    ["Farm"] = "ฟาร์ม",
    ["Auto Farm"] = "ฟาร์มอัตโนมัติ",
    ["Ride the canyon, tame the best new dinos in range (mutation > rarity > size), then drop them in your pen"] = "ขี่ลงแคนยอน จับไดโนพันธุ์ใหม่ที่ดีที่สุดในระยะ (กลายพันธุ์ > ความหายาก > ขนาด) แล้วพาไปฝากคอก",
    ["Rarity"] = "ความหายาก",
    ["Only tame these rarities (none selected = all)"] = "จับเฉพาะความหายากที่เลือก (ไม่เลือก = ทั้งหมด)",
    ["Dinos"] = "ไดโน",
    ["Only tame these species (none selected = all)"] = "จับเฉพาะพันธุ์ที่เลือก (ไม่เลือก = ทั้งหมด)",
    ["Mutation"] = "กลายพันธุ์",
    ["Only tame these mutations (none selected = all)"] = "จับเฉพาะกลายพันธุ์ที่เลือก (ไม่เลือก = ทั้งหมด)",
    ["No Crash"] = "ไม่ชน",
    ["Herd, rocks and walls no longer end the ride and mounts stay calm (falling off a cliff still ends it)"] = "ชนฝูง หิน หรือกำแพงแล้วรอบไม่จบ และตัวที่ขี่ไม่โกรธ (ตกหน้าผายังจบรอบ)",
    ["Teleport"] = "วาร์ป",
    ["Teleport to the cliff (and to your pen if needed) once per ride instead of walking"] = "วาร์ปไปหน้าผา (และไปคอกถ้าจำเป็น) รอบละครั้งแทนการเดิน",
    ["Auto Deposit"] = "ฝากคอกอัตโนมัติ",
    ["End the ride at your pen and put the new dinos in (only while the pen has space)"] = "จบรอบที่คอกแล้วฝากไดโนใหม่เข้าไป (เฉพาะตอนคอกยังมีที่)",
    ["End Ride After"] = "จบรอบเมื่อได้",
    ["New dinos kept before heading back to the pen"] = "จำนวนไดโนใหม่ที่เก็บได้ก่อนกลับไปคอก",
    ["Max Ride Time"] = "เวลาขี่สูงสุด",
    ["Head back to the pen after this long even if the target count was not reached"] = "กลับคอกเมื่อครบเวลานี้ แม้ยังจับไม่ครบจำนวน",
    ["Scan Range"] = "ระยะค้นหา",
    ["How far ahead in the herd to look for targets"] = "มองหาเป้าหมายในฝูงไปข้างหน้าไกลแค่ไหน",
    ["Phase"] = "ขั้นตอน",
    ["Last"] = "ล่าสุด",
    ["Caught"] = "จับได้",
    ["Deposited"] = "ฝากแล้ว",
    ["Held"] = "ถืออยู่",
    ["Auto Claim Index"] = "รับรางวัลสมุดไดโนอัตโนมัติ",
    ["Claim every ready Dino Index reward (Claim All)"] = "รับรางวัลสมุดไดโนที่พร้อมทั้งหมด (Claim All)",
    ["Auto Claim Offline Rewards"] = "รับรางวัลออฟไลน์อัตโนมัติ",
    ["Claim the cash earned while you were away"] = "รับเงินที่ได้ตอนออฟไลน์",
    ["Pen"] = "คอก",
    ["Auto Upgrade Pen"] = "อัปเกรดคอกอัตโนมัติ",
    ["Upgrade your pen whenever you have enough dollars (more slots and income)"] = "อัปเกรดคอกทุกครั้งที่เงินพอ (ช่องและรายได้เพิ่ม)",
    ["Status"] = "สถานะ",
    ["Account"] = "บัญชี",
    ["Dollars"] = "เงิน",
    ["Grip"] = "Grip",
    ["Income"] = "รายได้",
    ["Next Upgrade"] = "อัปเกรดถัดไป",
    ["Best Run"] = "วิ่งไกลสุด",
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

---- ============ Game Data (Ride a Dino, place 93523763376122 - วิเคราะห์ผ่าน roblox-executor-mcp 2026-10-18) ============ ----
--
-- remote ตัวเดียว: ReplicatedStorage.RideADinoNet:FireServer(ชื่อช่อง, ข้อมูล) (RideADino.Shared.Net, จำกัด 12 ครั้ง/วิ)
-- ฝั่ง client ห่อไว้ใน PlayerScripts.RideADinoClient.Modules.NetBridge - require ได้ instance เดียวกับเกม:
--   NetBridge.state = { stats {dollars, grip, bestRunStuds}, pen {items, income, capacity}, held {list}, gift,
--   offline {amount}, chest, revive, cycle {spawns}, ride {riding, attempt} } + ฟังก์ชันส่งคำสั่ง (indexClaim, offlineClaim,
--   penUpgrade, penDeposit, rideStart, tameStart, capture, sellShop ...)
-- ฐาน: workspace.Pens.Plot<n> attr Owner (= UserId) / Plot / Level / Price (อัปเกรดถัดไป) / Capacity / Count / Income
-- ทดสอบสด (Dex 2026-10-18): indexClaim("all") = ok (+700 dollars +60 grip) / giftClaim() = { ok = false, reason = "closed" }
--   แม้ยืนในวงหีบ (Config.Gift.Chest, radius 8) + ไม่ได้อยู่กลุ่ม 808420400 -> ยังไม่ทำ Auto Free Gift

-- ระบบที่หยุดตอน cleanup (แต่ละระบบใส่ฟังก์ชัน Stop ไว้ที่นี่)
local Systems = { }

local Game = { }

function Game.Modules()
    local Scripts = LocalPlayer:FindFirstChild("PlayerScripts")
    local Client = Scripts and Scripts:FindFirstChild("RideADinoClient")
    return Client and Client:FindFirstChild("Modules")
end

-- require ModuleScript ของเกม (จำผล / ยังโหลดไม่เสร็จ = nil แล้วลองใหม่รอบหน้า)
Game.Cache = { }
function Game.Require(Name)
    if Game.Cache[Name] then return Game.Cache[Name] end
    local Modules = Game.Modules()
    local Module = Modules and Modules:FindFirstChild(Name)
    if not Module then return nil end
    local Ok, Result = pcall(require, Module)
    if Ok and type(Result) == "table" then
        Game.Cache[Name] = Result
        return Result
    end
    return nil
end

function Game.Bridge()
    return Game.Require("NetBridge")
end

function Game.State(Key)
    local Bridge = Game.Bridge()
    return Bridge and type(Bridge.state) == "table" and Bridge.state[Key] or nil
end

function Game.Dollars()
    local Stats = Game.State("stats")
    return Stats and tonumber(Stats.dollars) or 0
end

function Game.MyPlot()
    local Pens = workspace:FindFirstChild("Pens")
    if not Pens then return nil end
    for _, Plot in ipairs(Pens:GetChildren()) do
        if Plot:GetAttribute("Owner") == LocalPlayer.UserId then return Plot end
    end
    return nil
end

-- Config / Shared ของเกม (ReplicatedStorage.RideADino.<Folder>.<Name>) - ตาราง instance เดียวกับเกม
function Game.Shared(Folder, Name)
    local Key = Folder .. "." .. Name
    if Game.Cache[Key] then return Game.Cache[Key] end
    local Root = ReplicatedStorage:FindFirstChild("RideADino")
    local Module = Root and Root:FindFirstChild(Folder) and Root[Folder]:FindFirstChild(Name)
    if not Module then return nil end
    local Ok, Result = pcall(require, Module)
    if Ok and type(Result) == "table" then
        Game.Cache[Key] = Result
        return Result
    end
    return nil
end

function Game.Format(Number)
    Number = tonumber(Number) or 0
    local Units = { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }
    for _, Unit in ipairs(Units) do
        if math.abs(Number) >= Unit[1] then return string.format("%.2f%s", Number / Unit[1], Unit[2]) end
    end
    return tostring(math.floor(Number))
end

-- ลูปพื้นฐาน: Key = ชื่อ config ที่เปิด/ปิด, Step = ทำหนึ่งรอบ, Delay = วิระหว่างรอบ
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

Window:Category("General")

local MainPage = Window:Page({ Name = "Main", Icon = "activity", Columns = 2 })

---- Farm (ride -> tame -> pen) ----
--
-- วงจรที่ทดสอบสดแล้ว (Dex 2026-10-18):
--   1) เริ่มรอบ: server รับ RideStart เฉพาะตอนวิ่งตกขอบ launch pad (Config.Gear.LaunchPad, ขอบ Z = centre.Z + size.Z/2)
--      CliffGate ของเกมยิงเอง -> เดินไปหน้าผาแล้ว Humanoid:Move(+Z) เหมือนกด W (ยิง rideStart() จาก hub = server เงียบ)
--   2) จับ: CanyonClaim(slot) -> TameStart(slot, spec, size, mut) -> รอ TameTime ตาม rarity -> Capture(slot) -> TameResult
--      server เช็คแค่เวลาตั้งแต่ TameStart (ส่งก่อนครบ = ok=false armed=true ส่งซ้ำได้) ไม่เช็คระยะ = ไม่ต้องกระโดดขึ้นหลังจริง
--      armed=false = server ไม่รับตัวนี้แล้ว (เลิกเลย) / พันธุ์ที่มีแล้ว Capture ได้ทันที (kept=owned ไม่เข้ากระเป๋า)
--      ทุกการ tame ได้เงินแม้ไม่เก็บตัว (TuningGuide: Backpack maxHeld 300)
--   3) จบรอบ: RideEnd("plot") -> server วาร์ปไปหน้าคอกเรา (RideState.plotReturn)
--   4) ฝาก: InventoryAction("select", uid) -> Character.CarriedDino (attr Uid / CarryToken) -> PenDeposit(plot, token)
--      ต้องยืนใกล้คอก (Floor + Tutorial.Settings.Lesson.penReach) ไม่งั้น reason=far
-- ทุกขั้นอยู่ในเธรดเดียว (Farm.Step) ทำทีละอย่าง = ไม่มีลูปชนกัน / ลูปอื่น (Index, Offline, Pen) แค่ยิง remote ไม่ขยับตัวละคร
local Farm = {
    Running = false,
    Phase = "Idle",
    Note = "-",
    Caught = 0,      -- จับสำเร็จทั้งหมดในเซสชันนี้
    Kept = 0,        -- ตัวที่เข้ากระเป๋า (kept=hand) ในรอบขี่นี้ - ใช้ตัดสินจบรอบ
    Deposited = 0,
    Results = { },   -- slot -> TameResult ล่าสุด
    Refused = { },   -- slot -> true เมื่อ server ไม่รับ tame ตัวนี้แล้ว (armed=false)
    Done = { },      -- slot ที่ลองแล้วในรอบขี่นี้ (ไม่ claim ซ้ำ)
    Attempt = nil,
    RideSince = 0,
    DepositBlockUntil = 0,
}
Systems.Farm = Farm

-- ลำดับตาม Config.Tame.sizeGate (Grip ที่ต้องใช้: Tiny < Normal < Big < Giant < Huge)
Farm.SizeRank = { Tiny = 1, Normal = 2, Big = 3, Giant = 4, Huge = 5 }
Farm.IdleRestart = 8

-- ค่าของไดโน (ใช้เลือกเป้า + ลำดับฝากคอก): กลายพันธุ์ > rank ใน Config.Dinos.Roster > ขนาด
function Farm.Value(Id, Size, Mutation)
    if not Farm.Ranks then
        local Dinos = Game.Shared("Config", "Dinos")
        if not (Dinos and type(Dinos.Roster) == "table") then return 0 end
        Farm.Ranks = { }
        for _, Entry in pairs(Dinos.Roster) do
            if type(Entry) == "table" and Entry.id then Farm.Ranks[Entry.id] = tonumber(Entry.rank) or 0 end
        end
    end
    local Mutated = (Mutation or "None") ~= "None" and 1 or 0
    return Mutated * 1e5 + (Farm.Ranks[Id] or 0) * 1000 + (Farm.SizeRank[Size or "Normal"] or 2) * 10
end
Farm.HubPoint = Vector3.new(36, 27.5, -255)

function Farm.On()
    return Alive() and Config().AutoFarm == true
end

function Farm.Body()
    local Character = LocalPlayer.Character
    local Root = Character and Character:FindFirstChild("HumanoidRootPart")
    local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
    if Root and Humanoid and Humanoid.Health > 0 then return Character, Root, Humanoid end
    return nil
end

function Farm.Riding()
    local Ride = Game.State("ride")
    return Ride ~= nil and Ride.riding == true
end

function Farm.Held()
    local Held = Game.State("held")
    return Held and type(Held.list) == "table" and Held.list or { }
end

function Farm.SetPhase(Phase, Note)
    Farm.Phase = Phase
    if Note then Farm.Note = Note end
end

-- รอจน Check() จริง / ฟาร์มถูกปิด / หมดเวลา
function Farm.WaitFor(Check, Timeout)
    local Until = os.clock() + Timeout
    while Farm.On() and os.clock() < Until do
        if Check() then return true end
        task.wait(0.05)
    end
    return Check() and true or false
end

-- ฟังผล TameResult / PenDepositResult จาก remote ตัวเดียวของเกม
function Farm.Listen()
    if Farm.Connection then return end
    local Remote = ReplicatedStorage:FindFirstChild("RideADinoNet")
    if not Remote then return end
    Farm.Connection = TrackConnection(Remote.OnClientEvent:Connect(function(Channel, Payload)
        if type(Payload) ~= "table" then return end
        if Channel == "TameResult" then
            local Slot = tonumber(Payload.slot)
            if Slot then
                Farm.Results[Slot] = Payload
                if Payload.armed == false and Payload.ok ~= true then Farm.Refused[Slot] = true end
            end
        elseif Channel == "PenDepositResult" then
            Farm.LastDeposit = Payload
        end
    end))
end

-- กันรอบจบ: Config.Ride.Crash.godMode = ตัวเลือก Studio ของเกม ("Prevent run ending") - client ไม่ชนฝูง/หิน/กำแพง
-- และตัวที่ขี่ไม่โกรธ (ตกหน้าผา / void ยังจบรอบ) - server ปล่อยให้ client เป็นคนส่ง RideEnd เอง
function Farm.SetNoCrash(On)
    local Ride = Game.Shared("Config", "Ride")
    local Crash = Ride and Ride.Crash
    if type(Crash) ~= "table" then return end
    if On then
        if Farm.GodSaved == nil then Farm.GodSaved = Crash.godMode == true end
        Crash.godMode = true
    elseif Farm.GodSaved ~= nil then
        Crash.godMode = Farm.GodSaved
        Farm.GodSaved = nil
    end
end

-- วาร์ปครั้งเดียว (ทดสอบสด 2026-10-18: คอก -> หน้าผา ~165 studs ไม่โดนดึงกลับ / server ยังรับ RideStart)
-- ใช้แค่รอบละครั้งตอนไปหน้าผา (+ ตอนกลับคอกถ้า server ไม่ได้วาร์ปให้) - ไม่วาร์ปถี่
function Farm.Teleport(Position)
    local _, Root = Farm.Body()
    if not Root then return false end
    Root.AssemblyLinearVelocity = Vector3.zero
    Root.CFrame = CFrame.lookAt(Position, Position + Vector3.new(0, 0, 1))
    task.wait(0.3)
    return true
end

-- เดินจริง (Humanoid:MoveTo) ไม่วาร์ป - สั่งซ้ำทุก 2 วิ เพราะ MoveTo หมดอายุเองที่ 8 วิ
function Farm.WalkTo(Position, Timeout)
    local Until = os.clock() + (Timeout or 10)
    local Issued = 0
    while Farm.On() and os.clock() < Until do
        local _, Root, Humanoid = Farm.Body()
        if not Root then return false end
        local Flat = Vector3.new(Position.X - Root.Position.X, 0, Position.Z - Root.Position.Z)
        if Flat.Magnitude < 4 then return true end
        if os.clock() - Issued > 2 then
            Humanoid:MoveTo(Position)
            Issued = os.clock()
        end
        task.wait(0.1)
    end
    return false
end

function Farm.Launch()
    local Gear = Game.Shared("Config", "Gear")
    local Pad = Gear and Gear.LaunchPad
    if not Pad then
        Farm.SetPhase("Waiting", "Launch pad not loaded")
        return task.wait(1)
    end
    local Lip = Pad.centre.Z + Pad.size.Z / 2
    local Approach = Vector3.new(Pad.centre.X, Pad.surfaceY + 3, Lip - 22)
    local _, Root = Farm.Body()
    if not Root then return task.wait(1) end

    if Config().FarmTeleport then
        Farm.SetPhase("Launching", "Teleporting to the cliff")
        if (Root.Position - Approach).Magnitude > 6 and not Farm.Teleport(Approach) then return end
    else
        Farm.SetPhase("Launching", "Walking to the cliff")
        -- จากคอก/ที่อื่นเดินผ่าน hub ก่อน (ทางตรงคอก -> hub โล่ง ทดสอบแล้ว)
        if (Root.Position - Approach).Magnitude > 60 then
            local Ride = Game.State("ride")
            local Hub = Ride and typeof(Ride.hubReturn) == "CFrame" and Ride.hubReturn.Position or Farm.HubPoint
            Farm.WalkTo(Hub, 10)
        end
        if not Farm.WalkTo(Approach, 8) then return end
    end

    -- ดันไปข้างหน้า (+Z) จนตกขอบ -> CliffGate ของเกมยิง RideStart เอง
    -- (RenderStepped = หลัง ControlModule ตั้งค่าเดินของเฟรม ไม่โดนทับเป็นศูนย์)
    local _, _, Humanoid = Farm.Body()
    if not Humanoid then return end
    local Push = RunService.RenderStepped:Connect(function()
        Humanoid:Move(Vector3.new(0, 0, 1), false)
    end)
    local Started = Farm.WaitFor(Farm.Riding, 4)
    Push:Disconnect()
    if Started then
        Farm.SetPhase("Riding", "Ride started")
    else
        Farm.Note = "Ride did not start - retrying"
        task.wait(1)
    end
end

function Farm.Owned(Spec)
    local Bridge = Game.Bridge()
    if not (Bridge and Bridge.ownsVariant) then return false end
    local Ok, Owned = pcall(Bridge.ownsVariant, Spec.id, Spec.size or "Normal", Spec.mutation or "None")
    return Ok and Owned == true
end

-- Grip พอไหม (Config.Tame.canTame แบบเดียวกับ Tame.beginMount: stage จากตำแหน่ง Z ในแคนยอน)
function Farm.CanTame(Spec, Z)
    local Tame, Track = Game.Shared("Config", "Tame"), Game.Shared("Config", "Track")
    if not (Tame and Track and Tame.canTame) then return true end
    local Stats = Game.State("stats")
    local Grip = Stats and tonumber(Stats.grip) or 0
    local Ok, Can = pcall(function()
        local Stage = Track.stageIndexAt(Track.wrapZ(Z))
        return Tame.canTame(Grip, Spec.rarity or "common", Stage, Tame.mult(Spec), Spec.id, Spec.size or "Normal")
    end)
    return not Ok or Can == true
end

function Farm.TameTime(Spec)
    local Tame = Game.Shared("Config", "Tame")
    local Ok, Time = pcall(function() return Tame.tameTime(Spec.rarity or "common") end)
    return Ok and tonumber(Time) or 5
end

-- ตัวกรองจาก dropdown (ว่าง = เอาทั้งหมด) - เทียบแบบไม่สนตัวพิมพ์ ("Legendary" = rarity "legendary")
function Farm.InList(List, Value)
    if type(List) ~= "table" or #List == 0 then return true end
    local Want = string.lower(tostring(Value))
    for _, Item in ipairs(List) do
        if string.lower(tostring(Item)) == Want then return true end
    end
    return false
end

function Farm.Wanted(Spec)
    return Farm.InList(Config().TargetRarity, Spec.rarity or "common")
        and Farm.InList(Config().TargetDinos, Spec.id)
        and Farm.InList(Config().TargetMutation, Spec.mutation or "None")
end

-- เลือกตัวที่ดีที่สุดในระยะ (Stampede.forEachNear = ฝูงที่ client เห็น ตัวที่คนอื่น claim อยู่ถูกกรองให้แล้ว)
-- server ไม่เช็คระยะ = ระยะค้นหาไกลได้เต็มที่ / ต้องผ่านตัวกรอง dropdown + Grip พอ
-- ข้ามพันธุ์ที่มีแล้ว: ทดสอบสด 2 รอบ kept=owned = ไม่เก็บตัว + เงิน/Grip ไม่เพิ่ม (Config.Tame.COINS ไม่ได้จ่ายจริง)
-- ลำดับ: กลายพันธุ์ > rank (rarity) > ขนาด > ใกล้กว่า
function Farm.Pick()
    local Stampede = Game.Require("Stampede")
    local _, Root = Farm.Body()
    if not (Stampede and Stampede.forEachNear and Root) then return nil end
    local Z = Root.Position.Z
    local Range = math.clamp(tonumber(Config().ScanRange) or 1000, 50, 1500)
    local Best, BestScore
    pcall(Stampede.forEachNear, Z, 60, Range, function(Slot, _, _, SlotZ, _, Spec)
        local Index = type(Slot) == "table" and Slot.index
        if not Index or type(Spec) ~= "table" or not Spec.id or (Farm.Done[Index] or 0) >= 2 then return end
        if not Farm.Wanted(Spec) or not Farm.CanTame(Spec, SlotZ) then return end
        if Farm.Owned(Spec) then return end
        local Score = Farm.Value(Spec.id, Spec.size, Spec.mutation) - math.abs(SlotZ - Z) / 1e4
        if not BestScore or Score > BestScore then
            Best, BestScore = { Index = Index, Spec = Spec }, Score
        end
    end)
    return Best
end

-- TameStart เร็วกว่า ~0.3 วิหลังจับตัวก่อน = server ปฏิเสธ (TameResult armed=false) - เว้นให้พ้นก่อนเริ่มตัวใหม่
Farm.TameGap = 0.5
Farm.LastTame = 0

-- claim -> TameStart -> รอเวลา -> Capture (ส่งซ้ำจนผ่าน) - คืน true เมื่อจับได้
-- Farm.Done[slot] = จำนวนครั้งที่ลอง (ถูกปฏิเสธลองใหม่ได้อีก 1 ครั้ง / จับได้หรือ claim ไม่ได้ = ไม่ยุ่งอีก)
function Farm.Catch(Target)
    local Bridge, Canyon = Game.Bridge(), Game.Require("Canyon")
    if not (Bridge and Canyon and Canyon.request) then return false end
    local Index, Spec = Target.Index, Target.Spec
    local Name = (Spec.size or "Normal") .. " " .. tostring(Spec.id)
    Farm.Done[Index] = (Farm.Done[Index] or 0) + 1

    local Granted
    local Ok = pcall(Canyon.request, Index, Spec, function(Result) Granted = Result == true end)
    if not Ok or not Farm.WaitFor(function() return Granted ~= nil end, 5) or not Granted then
        Farm.Done[Index] = 99
        return false
    end

    local Gap = Farm.LastTame + Farm.TameGap - os.clock()
    if Gap > 0 then task.wait(Gap) end

    Farm.SetPhase("Taming", Name)
    Farm.Results[Index] = nil
    Farm.Refused[Index] = nil
    Bridge.tameStart(Index, Spec.id, Spec.size or "Normal", Spec.mutation or "None")

    local TameTime = Farm.TameTime(Spec)
    local Started = os.clock()
    local Full = Started + TameTime + 0.2
    local Ready = Full
    -- เลยเวลาแล้ว Capture ยังไม่ผ่าน = tame ถูกทับ (เกมยิง TameStart ตัวที่ขี่) -> เลิกเร็ว ลองใหม่ได้อีกรอบ (Done < 2)
    local Deadline = Full + 1.5
    -- Refused แยกจาก Results: ผลปฏิเสธ TameStart อาจมาก่อน แล้วโดนผล Capture ทับ
    while Farm.On() and Farm.Riding() and os.clock() < Deadline and not Farm.Refused[Index] do
        local Result = Farm.Results[Index]
        if Result and Result.ok == true then break end
        if os.clock() >= Ready then
            Farm.Results[Index] = nil
            Bridge.capture(Index)
            Farm.WaitFor(function() return Farm.Results[Index] ~= nil or Farm.Refused[Index] == true end, 0.8)
            local Reply = Farm.Results[Index]
            if Reply and Reply.ok == true then break end
            Ready = os.clock() + 0.4
        else
            task.wait(0.05)
        end
    end
    Farm.LastTame = os.clock()

    local Final = Farm.Results[Index]
    if Final and Final.ok == true then
        Farm.Done[Index] = 99
        Farm.Caught += 1
        if Final.kept == "hand" then Farm.Kept += 1 end
        Farm.Note = "Caught " .. Name .. " (" .. tostring(Final.kept or "?") .. ")"
        return true
    end
    return false
end

function Farm.EndRide()
    local Bridge = Game.Bridge()
    if not Bridge then return end
    Farm.SetPhase("Returning", "Ending ride at your pen")
    Bridge.rideEnd("plot")
    if Farm.WaitFor(function() return not Farm.Riding() end, 3) then
        task.wait(0.3) -- server วาร์ปตัวละครไปหน้าคอกหลัง RideState
        return
    end
    -- ตัวขี่หลุดจากไดโน (ride.mounted=false วิ่งเท้าเปล่า) = server เมิน RideEnd ทุกเหตุผล (ทดสอบสด plot/crash/void/home)
    -- -> รีเซ็ตตัวละคร: server จบรอบเอง (reason=death) ไดโนในกระเป๋าไม่หาย
    Farm.Note = "Ride stuck (unmounted) - resetting character"
    local _, _, Humanoid = Farm.Body()
    if Humanoid then Humanoid.Health = 0 end
    Farm.WaitFor(function() return not Farm.Riding() end, 5)
    Farm.WaitFor(function() return Farm.Body() ~= nil end, 10)
    task.wait(0.5)
end

function Farm.RideStep()
    local Ride = Game.State("ride")
    if Ride and Ride.attempt ~= Farm.Attempt then
        Farm.Attempt = Ride.attempt
        Farm.Kept = 0
        Farm.RideSince = os.clock()
        table.clear(Farm.Done)
        table.clear(Farm.Results)
        table.clear(Farm.Refused)
    end
    Farm.SetNoCrash(Config().NoCrash)

    -- กลับไปฝากเฉพาะตอนคอกมีที่ (คอกเต็ม = ขี่ต่อ จับต่อ ได้เหรียญ + ของเข้ากระเป๋า) / ที่ว่างน้อยกว่าเป้า = กลับเมื่อพอเติมเต็ม
    local Free = Farm.PenFree()
    if Config().AutoDeposit and Free > 0 then
        local EndAt = math.min(math.max(1, tonumber(Config().EndRideAt) or 5), Free)
        local MaxTime = math.max(1, tonumber(Config().MaxRideMinutes) or 5) * 60
        if Farm.Kept >= EndAt or os.clock() - Farm.RideSince >= MaxTime then
            return Farm.EndRide()
        end
    end

    -- ลงหน้าผาแล้วไม่ได้ขึ้นหลังตัวไหน (Ride.state.onFoot = วิ่งเท้าเปล่า) -> กด Leap ของเกม (Ride.pressLeap)
    -- ทดสอบสด: กด 3 ครั้ง (~1.2 วิ) phase เปลี่ยนเป็น riding
    local RideModule = Game.Require("Ride")
    local RideState = RideModule and type(RideModule.state) == "table" and RideModule.state
    if RideState and RideState.onFoot and RideModule.pressLeap and os.clock() - (Farm.LeapAt or 0) > 0.4 then
        Farm.LeapAt = os.clock()
        pcall(RideModule.pressLeap)
    end
    -- ตอนลงหลังไดโน เกมยิง TameStart ของตัวมันเอง (ตัวที่ขี่) ทับ tame ที่เราทำอยู่ (tame ได้ทีละตัว)
    -- -> ต้นรอบรอให้ขึ้นหลังเสร็จก่อน (phase = riding) ค่อยเริ่มจับ (ไม่เกิน 8 วิ เผื่อเกมเปลี่ยนชื่อ phase)
    if RideState and (RideState.onFoot or RideState.phase ~= "riding") and os.clock() - Farm.RideSince < 8 then
        Farm.SetPhase("Riding", "Mounting")
        return task.wait(0.1)
    end

    local Target = Farm.Pick()
    if not Target then
        -- ยิ่งวิ่งลึก (stage สูง) Grip ที่ต้องใช้ยิ่งสูง (ทดสอบสด z~5300: ต้อง 8000-26600) = ไม่มีตัวให้จับนานเกิน -> เริ่มรอบใหม่
        if os.clock() - math.max(Farm.RideSince, Farm.LastTame) > Farm.IdleRestart then
            Farm.Note = "Nothing tameable here - restarting the ride"
            return Farm.EndRide()
        end
        Farm.SetPhase("Riding", "Looking for dinos")
        return task.wait(0.3)
    end
    Farm.Catch(Target)
end

function Farm.Pen()
    local Plot = Game.MyPlot()
    return Plot, Plot and Plot:FindFirstChild("Floor")
end

function Farm.PenFree()
    local Plot = Game.MyPlot()
    if not Plot then return 0 end
    return (tonumber(Plot:GetAttribute("Capacity")) or 0) - (tonumber(Plot:GetAttribute("Count")) or 0)
end

-- เหมือน nearOwnPen ของเกม (HUD.Deposit): ระยะแนวนอนจากขอบ Floor <= Tutorial.Settings.Lesson.penReach
function Farm.NearPen()
    local _, Floor = Farm.Pen()
    local _, Root = Farm.Body()
    if not (Floor and Root) then return false end
    local Local = Floor.CFrame:PointToObjectSpace(Root.Position)
    local DX = math.max(0, math.abs(Local.X) - Floor.Size.X / 2)
    local DZ = math.max(0, math.abs(Local.Z) - Floor.Size.Z / 2)
    local Tutorial = Game.Shared("Config", "Tutorial")
    local Lesson = Tutorial and Tutorial.Settings and Tutorial.Settings.Lesson
    local Reach = Lesson and tonumber(Lesson.penReach) or 8
    return DX * DX + DZ * DZ <= (Reach - 1) ^ 2
end

function Farm.Carried(Uid)
    local Character = LocalPlayer.Character
    local Tool = Character and Character:FindFirstChild("CarriedDino")
    if Tool and Tool:GetAttribute("Uid") == Uid and type(Tool:GetAttribute("CarryToken")) == "string" then return Tool end
    return nil
end

function Farm.Deposit()
    local Bridge = Game.Bridge()
    local Plot, Floor = Farm.Pen()
    if not (Bridge and Plot and Floor) then return task.wait(1) end

    if not Farm.NearPen() then
        Farm.SetPhase("Depositing", "Walking to your pen")
        local Ride = Game.State("ride")
        local Spot = Ride and typeof(Ride.plotReturn) == "CFrame" and Ride.plotReturn.Position or Floor.Position
        if Config().FarmTeleport then Farm.Teleport(Spot) else Farm.WalkTo(Spot, 12) end
        if not Farm.NearPen() then
            Farm.Note = "Could not reach the pen"
            Farm.DepositBlockUntil = os.clock() + 30
            return
        end
    end

    Farm.SetPhase("Depositing", "Putting dinos in the pen")
    local PlotId = Plot:GetAttribute("Plot")
    local Tried, Placed = { }, 0
    while Farm.On() and Farm.PenFree() > 0 do
        -- อ่านกระเป๋าใหม่ทุกตัว (เกมอาจฝากตัวที่ถืออยู่ให้เองตอนถึงคอก) / ตัวค่าสูงสุดก่อน (ที่ในคอกมีจำกัด)
        local Item, ItemValue
        for _, Entry in ipairs(Farm.Held()) do
            if type(Entry) == "table" and Entry.u ~= nil and not Tried[Entry.u] then
                local Value = Farm.Value(Entry.id, Entry.s, Entry.m)
                if not ItemValue or Value > ItemValue then Item, ItemValue = Entry, Value end
            end
        end
        if not Item then break end
        Tried[Item.u] = true

        Bridge.inventoryAction("select", Item.u)
        local Tool
        Farm.WaitFor(function() Tool = Farm.Carried(Item.u) return Tool ~= nil end, 3)
        if Tool then
            Farm.LastDeposit = nil
            Bridge.penDeposit(PlotId, Tool:GetAttribute("CarryToken"), nil)
            Farm.WaitFor(function() return Farm.LastDeposit ~= nil end, 2)
            local Reply = Farm.LastDeposit
            if Reply and Reply.ok then
                Placed += 1
                Farm.Deposited += 1
            elseif Reply then
                Farm.Note = "Deposit refused: " .. tostring(Reply.reason)
                break
            end
        end
    end
    -- ไม่คืบหน้าเลย (คอกเต็ม / ถูกปฏิเสธ) = พักการฝาก 60 วิ กันวนฝากซ้ำไม่จบ
    if Placed == 0 then Farm.DepositBlockUntil = os.clock() + 60 end
end

function Farm.Step()
    if not Farm.Body() then
        Farm.SetPhase("Waiting", "Waiting for character")
        return task.wait(1)
    end
    if Farm.Riding() then return Farm.RideStep() end

    if Config().AutoDeposit and #Farm.Held() > 0 and Farm.PenFree() > 0 and os.clock() >= Farm.DepositBlockUntil then
        return Farm.Deposit()
    end
    Farm.Launch()
end

function Farm.Start()
    if Farm.Running then return end
    Farm.Running = true
    Farm.Listen()
    task.spawn(function()
        while Farm.On() do
            local Ok, Err = pcall(Farm.Step)
            if not Ok then
                warn("[ValkyrieHub] Farm: " .. tostring(Err))
                task.wait(1)
            end
            task.wait(0.05)
        end
        Farm.SetNoCrash(false)
        Farm.SetPhase("Idle", "-")
        Farm.Running = false
    end)
end

function Farm.Stop()
    Farm.SetNoCrash(false)
end

local FarmSection = MainPage:Section({ Name = "Farm", Icon = "swords", Side = 1 })

FarmSection:Toggle({
    Name = "Auto Farm",
    Description = "Ride the canyon, tame the best new dinos in range (mutation > rarity > size), then drop them in your pen",
    Flag = "RADAutoFarm",
    Default = Config().AutoFarm,
    Callback = function(Value)
        Config().AutoFarm = Value
        SaveConfiguration()
        if Value then Farm.Start() else Farm.SetNoCrash(false) end
    end
})

-- รายการตัวเลือกจาก config ของเกม (Config.Dinos.Roster: id / rarity / rank) - เรียงตาม rank แล้วชื่อ
Farm.RarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Cosmic", "Secret", "Eternal" }
Farm.MutationOrder = { "None", "Silver", "Golden", "Rainbow", "Magma" }

function Farm.DinoList()
    local Dinos = Game.Shared("Config", "Dinos")
    local List = { }
    if not (Dinos and type(Dinos.Roster) == "table") then return List end
    for _, Entry in pairs(Dinos.Roster) do
        if type(Entry) == "table" and type(Entry.id) == "string" then table.insert(List, Entry) end
    end
    table.sort(List, function(A, B)
        local RankA, RankB = tonumber(A.rank) or 0, tonumber(B.rank) or 0
        if RankA ~= RankB then return RankA < RankB end
        return A.id < B.id
    end)
    local Names = { }
    for _, Entry in ipairs(List) do table.insert(Names, Entry.id) end
    return Names
end

FarmSection:Dropdown({
    Name = "Rarity",
    Description = "Only tame these rarities (none selected = all)",
    Flag = "RADTargetRarity",
    Items = Farm.RarityOrder,
    KeepOrder = true,
    Multi = true,
    Default = Config().TargetRarity,
    Callback = function(Value)
        Config().TargetRarity = Value
        SaveConfiguration()
    end
})

FarmSection:Dropdown({
    Name = "Dinos",
    Description = "Only tame these species (none selected = all)",
    Flag = "RADTargetDinos",
    Items = Farm.DinoList(),
    KeepOrder = true,
    Multi = true,
    Default = Config().TargetDinos,
    Callback = function(Value)
        Config().TargetDinos = Value
        SaveConfiguration()
    end
})

FarmSection:Dropdown({
    Name = "Mutation",
    Description = "Only tame these mutations (none selected = all)",
    Flag = "RADTargetMutation",
    Items = Farm.MutationOrder,
    KeepOrder = true,
    Multi = true,
    Default = Config().TargetMutation,
    Callback = function(Value)
        Config().TargetMutation = Value
        SaveConfiguration()
    end
})

FarmSection:Toggle({
    Name = "No Crash",
    Description = "Herd, rocks and walls no longer end the ride and mounts stay calm (falling off a cliff still ends it)",
    Flag = "RADNoCrash",
    Default = Config().NoCrash,
    Callback = function(Value)
        Config().NoCrash = Value
        SaveConfiguration()
        if not Value then Farm.SetNoCrash(false) end
    end
})

FarmSection:Toggle({
    Name = "Teleport",
    Description = "Teleport to the cliff (and to your pen if needed) once per ride instead of walking",
    Flag = "RADFarmTeleport",
    Default = Config().FarmTeleport,
    Callback = function(Value)
        Config().FarmTeleport = Value
        SaveConfiguration()
    end
})

FarmSection:Toggle({
    Name = "Auto Deposit",
    Description = "End the ride at your pen and put the new dinos in (only while the pen has space)",
    Flag = "RADAutoDeposit",
    Default = Config().AutoDeposit,
    Callback = function(Value)
        Config().AutoDeposit = Value
        SaveConfiguration()
    end
})

FarmSection:Slider({
    Name = "End Ride After",
    Description = "New dinos kept before heading back to the pen",
    Flag = "RADEndRideAt",
    Min = 1,
    Max = 30,
    Default = Config().EndRideAt,
    Suffix = " dinos",
    Callback = function(Value)
        Config().EndRideAt = Value
        SaveConfiguration()
    end
})

FarmSection:Slider({
    Name = "Max Ride Time",
    Description = "Head back to the pen after this long even if the target count was not reached",
    Flag = "RADMaxRideMinutes",
    Min = 1,
    Max = 15,
    Default = Config().MaxRideMinutes,
    Suffix = " min",
    Callback = function(Value)
        Config().MaxRideMinutes = Value
        SaveConfiguration()
    end
})

FarmSection:Slider({
    Name = "Scan Range",
    Description = "How far ahead in the herd to look for targets",
    Flag = "RADScanRange",
    Min = 100,
    Max = 1500,
    Default = Config().ScanRange,
    Suffix = " studs",
    Callback = function(Value)
        Config().ScanRange = Value
        SaveConfiguration()
    end
})

---- Rewards ----

-- Index: Index.pending() = รางวัลสมุดไดโนที่รับได้ -> indexClaim("all") เหมือนปุ่ม Claim All ของเกม
local IndexClaim = Loop("Index", "AutoClaimIndex", 15, function()
    local Index, Bridge = Game.Require("Index"), Game.Bridge()
    if not (Index and Bridge and Index.pending) then return end
    local Ok, Pending = pcall(Index.pending)
    if Ok and (tonumber(Pending) or 0) > 0 then Bridge.indexClaim("all") end
end)

-- Offline: state.offline.amount > 0 = เงินตอนออฟไลน์รอรับ -> offlineClaim() (ปุ่ม Claim ของหน้า Offline Rewards)
local OfflineClaim = Loop("Offline", "AutoClaimOffline", 15, function()
    local Offline, Bridge = Game.State("offline"), Game.Bridge()
    if Bridge and Offline and (tonumber(Offline.amount) or 0) > 0 then Bridge.offlineClaim() end
end)

local RewardSection = MainPage:Section({ Name = "Rewards", Icon = "coins", Side = 1 })

RewardSection:Toggle({
    Name = "Auto Claim Index",
    Description = "Claim every ready Dino Index reward (Claim All)",
    Flag = "RADAutoClaimIndex",
    Default = Config().AutoClaimIndex,
    Callback = function(Value)
        Config().AutoClaimIndex = Value
        SaveConfiguration()
        if Value then IndexClaim.Start() end
    end
})

RewardSection:Toggle({
    Name = "Auto Claim Offline Rewards",
    Description = "Claim the cash earned while you were away",
    Flag = "RADAutoClaimOffline",
    Default = Config().AutoClaimOffline,
    Callback = function(Value)
        Config().AutoClaimOffline = Value
        SaveConfiguration()
        if Value then OfflineClaim.Start() end
    end
})

---- Pen ----

-- อัปเกรดคอก (ปุ่มบนป้ายของเกม Pens.lua): dollars >= attr Price ของฐานเรา -> penUpgrade(Plot, Level, false)
local PenUpgrade = Loop("PenUpgrade", "AutoUpgradePen", 5, function()
    local Plot, Bridge = Game.MyPlot(), Game.Bridge()
    if not (Plot and Bridge) then return end
    local Price = tonumber(Plot:GetAttribute("Price")) or -1
    if Price >= 0 and Game.Dollars() >= Price then
        Bridge.penUpgrade(Plot:GetAttribute("Plot"), Plot:GetAttribute("Level") or 1, false)
    end
end)

local PenSection = MainPage:Section({ Name = "Pen", Icon = "shield", Side = 1 })

PenSection:Toggle({
    Name = "Auto Upgrade Pen",
    Description = "Upgrade your pen whenever you have enough dollars (more slots and income)",
    Flag = "RADAutoUpgradePen",
    Default = Config().AutoUpgradePen,
    Callback = function(Value)
        Config().AutoUpgradePen = Value
        SaveConfiguration()
        if Value then PenUpgrade.Start() end
    end
})

---- Status ----

local StatusSection = MainPage:Section({ Name = "Status", Icon = "info", Side = 2 })
local FarmStatus = StatusSection:Status({ Name = "Farm", Rows = { "Phase", "Last", "Caught", "Deposited", "Held" } })
local Status = StatusSection:Status({ Name = "Account", Rows = { "Dollars", "Grip", "Pen", "Income", "Next Upgrade", "Best Run" } })

task.spawn(function()
    while Alive() do
        pcall(function()
            FarmStatus:Set("Phase", Farm.Phase)
            FarmStatus:Set("Last", Farm.Note)
            FarmStatus:Set("Caught", tostring(Farm.Caught))
            FarmStatus:Set("Deposited", tostring(Farm.Deposited))
            FarmStatus:Set("Held", tostring(#Farm.Held()))
        end)
        pcall(function()
            local Stats, Plot = Game.State("stats") or { }, Game.MyPlot()
            Status:Set("Dollars", Game.Format(Stats.dollars))
            Status:Set("Grip", Game.Format(Stats.grip))
            Status:Set("Best Run", Stats.bestRunStuds and (Game.Format(Stats.bestRunStuds) .. " studs") or "-")
            if Plot then
                Status:Set("Pen", string.format("Lv %s - %s/%s", tostring(Plot:GetAttribute("Level")),
                    tostring(Plot:GetAttribute("Count")), tostring(Plot:GetAttribute("Capacity"))))
                Status:Set("Income", Game.Format(Plot:GetAttribute("Income")) .. "/s")
                Status:Set("Next Upgrade", Game.Format(Plot:GetAttribute("Price")))
            end
        end)
        task.wait(1)
    end
end)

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
    Flag = "RADTheme",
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
    Flag = "RADAntiAFK",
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
    Flag = "RADAutoRejoin",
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
    Flag = "RADAutoExecutor",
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
    Flag = "RADMinimizeBind",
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
    Flag = "RADFPSValue",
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
    Flag = "RADFPSLock",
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
    Flag = "RADLanguage",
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
