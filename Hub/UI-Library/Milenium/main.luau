--[[

    Milenium Library
    -> Made by @finobe 
    -> Kind of got bored idk what to do with life
    -> Idk who or why this got leaked, ui was VERY popular and high in demand with customers
]]

-- Variables 
    local uis = game:GetService("UserInputService") 
    local players = game:GetService("Players") 
    local ws = game:GetService("Workspace")
    local rs = game:GetService("ReplicatedStorage")
    local http_service = game:GetService("HttpService")
    local gui_service = game:GetService("GuiService")
    local lighting = game:GetService("Lighting")
    local run = game:GetService("RunService")
    local stats = game:GetService("Stats")
    local coregui = game:GetService("CoreGui")
    local debris = game:GetService("Debris")
    local tween_service = game:GetService("TweenService")
    local sound_service = game:GetService("SoundService")

    local vec2 = Vector2.new
    local vec3 = Vector3.new
    local dim2 = UDim2.new
    local dim = UDim.new 
    local rect = Rect.new
    local cfr = CFrame.new
    local empty_cfr = cfr()
    local point_object_space = empty_cfr.PointToObjectSpace
    local angle = CFrame.Angles
    local dim_offset = UDim2.fromOffset

    local color = Color3.new
    local rgb = Color3.fromRGB
    local hex = Color3.fromHex
    local hsv = Color3.fromHSV
    local rgbseq = ColorSequence.new
    local rgbkey = ColorSequenceKeypoint.new
    local numseq = NumberSequence.new
    local numkey = NumberSequenceKeypoint.new

    local camera = ws.CurrentCamera
    local lp = players.LocalPlayer 
    local mouse = lp:GetMouse() 
    local gui_offset = gui_service:GetGuiInset().Y

    local max = math.max 
    local floor = math.floor 
    local min = math.min 
    local abs = math.abs 
    local noise = math.noise
    local rad = math.rad 
    local random = math.random 
    local pow = math.pow 
    local sin = math.sin 
    local pi = math.pi 
    local tan = math.tan 
    local atan2 = math.atan2 
    local clamp = math.clamp 

    local insert = table.insert 
    local find = table.find 
    local remove = table.remove
    local concat = table.concat
-- 

-- Library init
    getgenv().library = {
        directory = "milenium",
        folders = {
            "/fonts",
            "/configs",
        },
        flags = {},
        config_flags = {},
        connections = {},   
        notifications = {notifs = {}},
        current_open; 
    }

    -- Palette roles. Every element is built with the original Milenium colors (base palette below);
    -- library:create / library:tween translate those literals to the active theme, and
    -- library:set_theme repaints everything already on screen by mapping old theme color -> role -> new color.
    -- (black borders and pure white are left alone - white is used as the base for gradients/images)
    local palette_roles = {
        "accent", "background", "stroke", "divider", "info_bar", "tab_button", "section_outline", "section",
        "section_header", "separator", "scrollbar", "element", "toggle_off", "toggle_off_inner", "checkbox_off",
        "knob_off", "knob_on", "text", "text_dim", "text_dim2", "text_tab", "text_sub", "text_info",
        "text_info2", "text_hover",
    }

    local theme_presets = {
        -- Valkyrie: the website's account / Kaitan look - page #070a12, panels a few steps up, hairlines
        -- #141a2a, accent #23afdc, hover #6ec8d2. Default theme. knob_on is not pure white so set_theme
        -- can still repaint it.
        ["Valkyrie"] = {
            accent = rgb(35, 175, 220), background = rgb(7, 10, 18), stroke = rgb(21, 27, 43),
            divider = rgb(17, 22, 35), info_bar = rgb(11, 14, 23), tab_button = rgb(24, 31, 48),
            section_outline = rgb(20, 26, 42), section = rgb(12, 15, 23), section_header = rgb(10, 13, 21),
            separator = rgb(27, 34, 52), scrollbar = rgb(45, 56, 82), element = rgb(22, 28, 42),
            toggle_off = rgb(44, 53, 75), toggle_off_inner = rgb(38, 46, 66), checkbox_off = rgb(52, 62, 86),
            knob_off = rgb(92, 104, 130), knob_on = rgb(250, 252, 255), text = rgb(240, 244, 250),
            text_dim = rgb(78, 88, 108), text_dim2 = rgb(79, 89, 109), text_tab = rgb(70, 80, 100),
            text_sub = rgb(96, 107, 128), text_info = rgb(136, 146, 164), text_info2 = rgb(150, 160, 177),
            text_hover = rgb(110, 200, 210),
        },
        ["Milenium"] = {
            accent = rgb(155, 150, 219), background = rgb(14, 14, 16), stroke = rgb(23, 23, 29),
            divider = rgb(21, 21, 23), info_bar = rgb(23, 23, 25), tab_button = rgb(29, 29, 29),
            section_outline = rgb(25, 25, 29), section = rgb(22, 22, 24), section_header = rgb(19, 19, 21),
            separator = rgb(36, 36, 37), scrollbar = rgb(44, 44, 46), element = rgb(33, 33, 35),
            toggle_off = rgb(58, 58, 62), toggle_off_inner = rgb(50, 50, 50), checkbox_off = rgb(67, 67, 68),
            knob_off = rgb(86, 86, 88), knob_on = rgb(244, 244, 244), text = rgb(245, 245, 245),
            text_dim = rgb(72, 72, 73), text_dim2 = rgb(72, 72, 72), text_tab = rgb(62, 62, 63),
            text_sub = rgb(86, 86, 87), text_info = rgb(130, 130, 130), text_info2 = rgb(145, 145, 145),
            text_hover = rgb(140, 140, 140),
        },
        ["Midnight"] = {
            accent = rgb(110, 150, 255), background = rgb(11, 13, 20), stroke = rgb(24, 28, 42),
            divider = rgb(20, 23, 34), info_bar = rgb(17, 20, 30), tab_button = rgb(24, 29, 45),
            section_outline = rgb(26, 30, 46), section = rgb(16, 19, 29), section_header = rgb(14, 17, 26),
            separator = rgb(32, 37, 54), scrollbar = rgb(48, 56, 82), element = rgb(29, 34, 51),
            toggle_off = rgb(52, 58, 80), toggle_off_inner = rgb(44, 50, 70), checkbox_off = rgb(60, 67, 92),
            knob_off = rgb(92, 100, 130), knob_on = rgb(242, 245, 255), text = rgb(236, 240, 252),
            text_dim = rgb(96, 106, 138), text_dim2 = rgb(97, 107, 139), text_tab = rgb(86, 95, 125),
            text_sub = rgb(112, 122, 155), text_info = rgb(128, 138, 168), text_info2 = rgb(142, 151, 180),
            text_hover = rgb(160, 170, 200),
        },
        ["Sakura"] = {
            accent = rgb(255, 128, 170), background = rgb(18, 12, 16), stroke = rgb(40, 24, 33),
            divider = rgb(32, 20, 27), info_bar = rgb(26, 17, 22), tab_button = rgb(42, 25, 34),
            section_outline = rgb(44, 27, 36), section = rgb(24, 16, 21), section_header = rgb(21, 14, 18),
            separator = rgb(50, 33, 42), scrollbar = rgb(78, 50, 64), element = rgb(45, 29, 38),
            toggle_off = rgb(74, 50, 62), toggle_off_inner = rgb(64, 42, 54), checkbox_off = rgb(84, 58, 71),
            knob_off = rgb(128, 96, 111), knob_on = rgb(255, 244, 248), text = rgb(252, 238, 244),
            text_dim = rgb(138, 104, 120), text_dim2 = rgb(139, 105, 121), text_tab = rgb(124, 92, 107),
            text_sub = rgb(150, 116, 131), text_info = rgb(168, 136, 150), text_info2 = rgb(180, 150, 163),
            text_hover = rgb(198, 168, 181),
        },
        ["Emerald"] = {
            accent = rgb(72, 214, 150), background = rgb(10, 16, 14), stroke = rgb(22, 36, 31),
            divider = rgb(18, 29, 25), info_bar = rgb(15, 24, 21), tab_button = rgb(22, 38, 32),
            section_outline = rgb(24, 40, 34), section = rgb(14, 22, 19), section_header = rgb(12, 19, 16),
            separator = rgb(30, 48, 41), scrollbar = rgb(44, 72, 61), element = rgb(26, 42, 36),
            toggle_off = rgb(46, 68, 59), toggle_off_inner = rgb(38, 58, 50), checkbox_off = rgb(54, 78, 68),
            knob_off = rgb(88, 118, 105), knob_on = rgb(240, 255, 248), text = rgb(234, 250, 243),
            text_dim = rgb(92, 128, 113), text_dim2 = rgb(93, 129, 114), text_tab = rgb(80, 114, 100),
            text_sub = rgb(106, 142, 127), text_info = rgb(124, 158, 143), text_info2 = rgb(138, 170, 156),
            text_hover = rgb(156, 188, 174),
        },
        ["Amber"] = {
            accent = rgb(255, 176, 72), background = rgb(17, 14, 10), stroke = rgb(38, 30, 21),
            divider = rgb(30, 24, 17), info_bar = rgb(25, 20, 14), tab_button = rgb(40, 31, 21),
            section_outline = rgb(42, 33, 23), section = rgb(23, 19, 13), section_header = rgb(20, 16, 11),
            separator = rgb(50, 40, 28), scrollbar = rgb(78, 62, 42), element = rgb(44, 35, 24),
            toggle_off = rgb(72, 59, 43), toggle_off_inner = rgb(62, 50, 36), checkbox_off = rgb(82, 67, 49),
            knob_off = rgb(126, 108, 84), knob_on = rgb(255, 250, 240), text = rgb(252, 245, 234),
            text_dim = rgb(136, 116, 90), text_dim2 = rgb(137, 117, 91), text_tab = rgb(122, 103, 79),
            text_sub = rgb(150, 130, 104), text_info = rgb(166, 148, 124), text_info2 = rgb(178, 161, 138),
            text_hover = rgb(196, 180, 158),
        },
        ["Crimson"] = {
            accent = rgb(235, 72, 88), background = rgb(15, 11, 12), stroke = rgb(34, 22, 24),
            divider = rgb(27, 18, 20), info_bar = rgb(22, 15, 17), tab_button = rgb(37, 23, 26),
            section_outline = rgb(39, 25, 28), section = rgb(21, 15, 16), section_header = rgb(18, 13, 14),
            separator = rgb(46, 31, 34), scrollbar = rgb(72, 48, 53), element = rgb(40, 27, 30),
            toggle_off = rgb(66, 48, 52), toggle_off_inner = rgb(57, 41, 45), checkbox_off = rgb(76, 56, 60),
            knob_off = rgb(118, 94, 99), knob_on = rgb(255, 244, 245), text = rgb(248, 236, 238),
            text_dim = rgb(126, 100, 105), text_dim2 = rgb(127, 101, 106), text_tab = rgb(112, 88, 93),
            text_sub = rgb(140, 114, 119), text_info = rgb(158, 134, 139), text_info2 = rgb(170, 148, 152),
            text_hover = rgb(190, 168, 172),
        },
        ["Mono"] = {
            accent = rgb(185, 185, 196), background = rgb(12, 12, 12), stroke = rgb(30, 30, 30),
            divider = rgb(24, 24, 24), info_bar = rgb(20, 20, 20), tab_button = rgb(34, 34, 34),
            section_outline = rgb(35, 35, 35), section = rgb(19, 19, 19), section_header = rgb(16, 16, 16),
            separator = rgb(42, 42, 42), scrollbar = rgb(66, 66, 66), element = rgb(38, 38, 38),
            toggle_off = rgb(62, 62, 62), toggle_off_inner = rgb(54, 54, 54), checkbox_off = rgb(70, 70, 70),
            knob_off = rgb(108, 108, 110), knob_on = rgb(24, 24, 26), text = rgb(240, 240, 240),
            text_dim = rgb(110, 110, 110), text_dim2 = rgb(111, 111, 111), text_tab = rgb(98, 98, 98),
            text_sub = rgb(124, 124, 124), text_info = rgb(142, 142, 142), text_info2 = rgb(154, 154, 154),
            text_hover = rgb(176, 176, 176),
        },
    }
    local theme_order = { "Valkyrie", "Milenium", "Midnight", "Sakura", "Emerald", "Amber", "Crimson", "Mono" }

    local themes = {
        preset = {},
        -- base = the colors the element code is written in (Milenium); preset = what is on screen
        base = theme_presets["Milenium"],
        current_name = "Valkyrie",

        utility = {
            accent = {
                BackgroundColor3 = {},
                TextColor3 = {},
                ImageColor3 = {},
                ScrollBarImageColor3 = {}
            },
        }
    }
    for role, value in theme_presets["Valkyrie"] do themes.preset[role] = value end

    library.themes = theme_presets
    -- Milenium TextSize -> Hirimi TextSize. Hirimi draws text at 10 / 8 and scales the window up
    -- (fit 75% of the screen, max 1.35). Milenium's layout was built for bigger text, so text is
    -- drawn at Hirimi x 1.2 and the window scale is Hirimi's fit / 1.2 -> same size on screen.
    local text_size_map = { [16] = 10, [14] = 8, [26] = 14, [22] = 12 }
    library.text_scale = 1.2
    library.theme_order = theme_order

    -- sidebar tab icons = Lucide line icons from the WindUI spritesheets (96px cells, crisp at any scale).
    -- tab({ lucide = "settings" }) or icon = a Lucide name; old rbxassetid icons the hubs pass are mapped
    -- back to their Lucide name through lucide_alias. Unknown icon -> no icon (text only).
    local lucide_sprites = {
        ["log-in"] = { 120008128000515, 768, 480 },
        ["shopping-bag"] = { 96078708260290, 672, 192 },
        ["code-xml"] = { 90615959421366, 768, 96 },
        ["grab"] = { 133344323912973, 384, 0 },
        ["activity"] = { 128927283736760, 384, 0 },
        ["anchor"] = { 128927283736760, 384, 384 },
        ["anvil"] = { 128927283736760, 768, 384 },
        ["apple"] = { 128927283736760, 192, 480 },
        ["bell"] = { 81353574172342, 576, 480 },
        ["bitcoin"] = { 81353574172342, 672, 576 },
        ["bot"] = { 96693783610596, 96, 96 },
        ["box"] = { 96693783610596, 192, 96 },
        ["castle"] = { 96693783610596, 672, 672 },
        ["cat"] = { 96693783610596, 768, 672 },
        ["check"] = { 71810268943113, 384, 0 },
        ["circle-dot"] = { 71810268943113, 480, 384 },
        ["circuit-board"] = { 71810268943113, 768, 576 },
        ["clock"] = { 71810268943113, 672, 864 },
        ["cloud-rain"] = { 90615959421366, 864, 0 },
        ["code-xml"] = { 90615959421366, 768, 96 },
        ["cog"] = { 90615959421366, 288, 192 },
        ["coins"] = { 90615959421366, 384, 192 },
        ["compass"] = { 90615959421366, 0, 288 },
        ["cookie"] = { 90615959421366, 0, 384 },
        ["crosshair"] = { 90615959421366, 384, 576 },
        ["crown"] = { 90615959421366, 480, 576 },
        ["diamond-plus"] = { 90615959421366, 864, 672 },
        ["dollar-sign"] = { 90615959421366, 768, 864 },
        ["door-closed"] = { 139368732685813, 0, 0 },
        ["door-open"] = { 139368732685813, 96, 0 },
        ["egg"] = { 139368732685813, 96, 192 },
        ["eye"] = { 139368732685813, 384, 288 },
        ["eye-off"] = { 139368732685813, 288, 288 },
        ["fast-forward"] = { 139368732685813, 768, 288 },
        ["fish"] = { 93333318277178, 0, 96 },
        ["flag"] = { 93333318277178, 384, 96 },
        ["flame"] = { 93333318277178, 576, 96 },
        ["flask-conical"] = { 93333318277178, 0, 192 },
        ["flower"] = { 93333318277178, 672, 192 },
        ["folder"] = { 93333318277178, 0, 576 },
        ["folder-heart"] = { 93333318277178, 96, 384 },
        ["footprints"] = { 93333318277178, 192, 576 },
        ["gamepad"] = { 93333318277178, 576, 672 },
        ["ghost"] = { 93333318277178, 0, 768 },
        ["gift"] = { 93333318277178, 96, 768 },
        ["globe"] = { 133344323912973, 192, 0 },
        ["hammer"] = { 133344323912973, 768, 96 },
        ["hand"] = { 133344323912973, 384, 192 },
        ["handshake"] = { 133344323912973, 480, 192 },
        ["heart"] = { 133344323912973, 672, 384 },
        ["house"] = { 133344323912973, 864, 480 },
        ["info"] = { 133344323912973, 768, 672 },
        ["languages"] = { 120008128000515, 96, 0 },
        ["layers"] = { 120008128000515, 0, 96 },
        ["layout-grid"] = { 120008128000515, 192, 96 },
        ["layout-template"] = { 120008128000515, 576, 96 },
        ["leaf"] = { 120008128000515, 672, 96 },
        ["list-ordered"] = { 120008128000515, 864, 288 },
        ["map"] = { 120008128000515, 672, 768 },
        ["map-pin"] = { 120008128000515, 480, 768 },
        ["medal"] = { 120008128000515, 96, 864 },
        ["mountain-snow"] = { 104497483720372, 288, 480 },
        ["package"] = { 80140990251496, 0, 96 },
        ["palette"] = { 80140990251496, 480, 96 },
        ["person-standing"] = { 80140990251496, 192, 480 },
        ["pickaxe"] = { 80140990251496, 288, 576 },
        ["play"] = { 80140990251496, 864, 672 },
        ["power"] = { 80140990251496, 288, 864 },
        ["puzzle"] = { 80140990251496, 864, 864 },
        ["radiation"] = { 97131814650534, 480, 0 },
        ["refresh-cw"] = { 97131814650534, 384, 288 },
        ["rocket"] = { 97131814650534, 672, 384 },
        ["scroll-text"] = { 97131814650534, 864, 768 },
        ["send"] = { 97131814650534, 864, 864 },
        ["server"] = { 96078708260290, 480, 0 },
        ["settings"] = { 96078708260290, 672, 0 },
        ["settings-2"] = { 96078708260290, 576, 0 },
        ["shell"] = { 96078708260290, 192, 96 },
        ["shield"] = { 96078708260290, 288, 192 },
        ["ship"] = { 96078708260290, 480, 192 },
        ["shirt"] = { 96078708260290, 576, 192 },
        ["shopping-basket"] = { 96078708260290, 768, 192 },
        ["shopping-cart"] = { 96078708260290, 864, 192 },
        ["shovel"] = { 96078708260290, 0, 288 },
        ["shuffle"] = { 96078708260290, 384, 288 },
        ["skull"] = { 96078708260290, 672, 384 },
        ["sliders-horizontal"] = { 96078708260290, 96, 480 },
        ["snowflake"] = { 96078708260290, 864, 480 },
        ["sparkles"] = { 96078708260290, 480, 576 },
        ["sprout"] = { 96078708260290, 288, 672 },
        ["star"] = { 70903950566651, 864, 288 },
        ["store"] = { 70903950566651, 480, 384 },
        ["sword"] = { 70903950566651, 96, 576 },
        ["swords"] = { 70903950566651, 192, 576 },
        ["target"] = { 70903950566651, 288, 768 },
        ["tree-palm"] = { 114026896479912, 288, 288 },
        ["trending-up"] = { 114026896479912, 864, 288 },
        ["user"] = { 114026896479912, 288, 768 },
        ["users"] = { 114026896479912, 480, 768 },
        ["utensils"] = { 114026896479912, 672, 768 },
        ["utensils-crossed"] = { 114026896479912, 576, 768 },
        ["vault"] = { 114026896479912, 0, 864 },
        ["wand"] = { 83367138989408, 192, 96 },
        ["wand-sparkles"] = { 83367138989408, 96, 96 },
        ["waves"] = { 83367138989408, 672, 96 },
        ["webhook"] = { 83367138989408, 96, 192 },
        ["wind"] = { 83367138989408, 192, 288 },
        ["wrench"] = { 83367138989408, 768, 288 },
        ["zap"] = { 83367138989408, 192, 384 }
    }
    local lucide_alias = {
        ["10709752035"] = "activity",
        ["10709761530"] = "anchor",
        ["10709775704"] = "bell",
        ["10709811110"] = "coins",
        ["10709811445"] = "compass",
        ["10723346959"] = "eye",
        ["10723415903"] = "info",
        ["10723427199"] = "list-ordered",
        ["10734883986"] = "flask-conical",
        ["10734886004"] = "map-pin",
        ["10734897665"] = "mountain-snow",
        ["10734930886"] = "puzzle",
        ["10734943902"] = "send",
        ["10734950309"] = "settings",
        ["10734951847"] = "shield",
        ["10734952036"] = "shirt",
        ["10734962068"] = "skull",
        ["10734975692"] = "swords",
        ["10734977012"] = "target",
        ["10747363465"] = "trending-up",
        ["10747373426"] = "users",
        ["10747376349"] = "wand-sparkles",
        ["10747382750"] = "wind",
        ["109855212076373"] = "gift",
        ["117851493400222"] = "egg",
        ["129380150574313"] = "palette",
        ["139628202576511"] = "folder",
        ["6022668898"] = "layout-grid",
        ["6034767608"] = "layout-grid",
        ["80758916183665"] = "activity",
        ["81819858538839"] = "trending-up",
        ["88536886295174"] = "globe",
        ["95937619060532"] = "swords",
        ["wand-2"] = "wand-sparkles",
        ["home"] = "house",
        ["code-2"] = "code-xml",
        ["hand-grab"] = "grab"
    }

    local function lucide_of(...)
        for _, icon in { ... } do
            if type(icon) == "string" or type(icon) == "number" then
                icon = tostring(icon)
                local id = icon:match("(%d+)%s*$")
                local name = lucide_alias[icon] or (id and lucide_alias[id]) or icon
                if lucide_sprites[name] then return lucide_sprites[name] end
            end
        end
    end
    library.lucide_of = lucide_of

    -- color -> role lookup for a palette (keyed by rounded RGB so float noise does not matter)
    local function color_key(c)
        return floor(c.R * 255 + 0.5) * 65536 + floor(c.G * 255 + 0.5) * 256 + floor(c.B * 255 + 0.5)
    end

    local function build_lookup(palette)
        local lookup = {}
        for _, role in palette_roles do
            local c = palette[role]
            if c and lookup[color_key(c)] == nil then lookup[color_key(c)] = role end
        end
        return lookup
    end

    local base_lookup = build_lookup(themes.base)
    local color_props = { "BackgroundColor3", "TextColor3", "ImageColor3", "ScrollBarImageColor3", "PlaceholderColor3" }

    -- base literal (or current accent) -> active theme color
    local function theme_color(c)
        if typeof(c) ~= "Color3" then return c end
        local role = base_lookup[color_key(c)]
        if role then return themes.preset[role] end
        return c
    end

    -- Language. Text of TextLabel/TextButton made through library:create is remembered by its
    -- original (English) string; library:set_language swaps every remembered label in place.
    -- Scripts add their own words with library:add_translations("th", { ["Auto Farm"] = "ฟาร์มอัตโนมัติ" }).
    local i18n_registry = setmetatable({}, { __mode = "k" })
    local all_objects = setmetatable({}, { __mode = "k" })
    local languages = {
        en = {},
        th = {
            ["Settings"] = "ตั้งค่า", ["Configs"] = "คอนฟิก", ["Main"] = "หลัก", ["Misc."] = "อื่นๆ",
            ["Config name:"] = "ชื่อคอนฟิก:", ["Save"] = "บันทึก", ["Load"] = "โหลด", ["Delete"] = "ลบ",
            ["Menu Accent"] = "สีหลักเมนู", ["Menu Bind"] = "ปุ่มเปิด/ปิดเมนู", ["Theme"] = "ธีม",
            ["Language"] = "ภาษา", ["Interface"] = "หน้าตา", ["UI Scale"] = "ขนาด UI",
            ["Search..."] = "ค้นหา...", ["No results"] = "ไม่พบรายการ", ["Toggle"] = "สลับ",
            ["Hold"] = "กดค้าง", ["Always"] = "ตลอด", ["Saved config to:"] = "บันทึกคอนฟิกไว้ที่:",
            ["Loaded config:"] = "โหลดคอนฟิก:", ["Deleted config:"] = "ลบคอนฟิก:",
            ["Mobile Button"] = "ปุ่มลอย (มือถือ)", ["Refresh"] = "รีเฟรช",
        },
    }
    library.languages = languages
    library.language = "en"

    local function translate(text)
        if type(text) ~= "string" then return text end
        local dict = languages[library.language]
        return dict and dict[text] or text
    end
    library.translate = function(_, text) return translate(text) end

    -- What Roblox's own auto-translation (the game's LocalizationTable, player locale) shows for
    -- a string. Our GUIs turn AutoLocalize off, but values saved while it was on (a Thai player's
    -- dropdown pick saved as "ถัดไป" for "Next") still have to map back to the option.
    local roblox_translator = nil
    local function roblox_translate(text)
        if type(text) ~= "string" then return text end
        local ok, out = pcall(function()
            roblox_translator = roblox_translator or game:GetService("LocalizationService")
                :GetTranslatorForPlayer(game:GetService("Players").LocalPlayer)
            return roblox_translator:Translate(game, text)
        end)
        return ok and type(out) == "string" and out or text
    end

    -- every translation the game's LocalizationTables hold for a string, any language
    -- (the translator above only knows the player's current locale)
    local roblox_names_index = nil
    local function roblox_names(text)
        if not roblox_names_index then
            roblox_names_index = {}
            pcall(function()
                local tables = {}
                for _, holder in { game, game:GetService("LocalizationService") } do
                    for _, child in holder:GetChildren() do
                        if child:IsA("LocalizationTable") then table.insert(tables, child) end
                    end
                end
                for _, tbl in tables do
                    for _, entry in tbl:GetEntries() do
                        if type(entry.Source) == "string" and type(entry.Values) == "table" then
                            local set = roblox_names_index[entry.Source] or {}
                            for _, value in entry.Values do set[value] = true end
                            roblox_names_index[entry.Source] = set
                        end
                    end
                end
            end)
        end
        return roblox_names_index[text]
    end
    library.roblox_names = function(_, text) return roblox_names(text) end

    -- last resort for a value Roblox translated word by word ("Boss Only" -> "บอส Only", "Skill 1" ->
    -- "สกิล 1"): same word count, every untranslated (ASCII) word in place, and only one option fits
    local function guess_option(names, value)
        if type(value) ~= "string" or not value:find("[\128-\255]") then return nil end
        local words = {}
        for word in value:gmatch("%S+") do table.insert(words, word) end
        local pick, count = nil, 0
        for _, name in names do
            if type(name) == "string" then
                local parts = {}
                for word in name:gmatch("%S+") do table.insert(parts, word) end
                local fits = #parts == #words
                if fits then
                    for index, word in words do
                        if not word:find("[\128-\255]") and word ~= parts[index] then fits = false break end
                    end
                end
                if fits then pick, count = name, count + 1 end
            end
        end
        return count == 1 and pick or nil
    end
    library.guess_option = function(_, names, value) return guess_option(names, value) end

    local keys = {
        [Enum.KeyCode.LeftShift] = "LS",
        [Enum.KeyCode.RightShift] = "RS",
        [Enum.KeyCode.LeftControl] = "LC",
        [Enum.KeyCode.RightControl] = "RC",
        [Enum.KeyCode.Insert] = "INS",
        [Enum.KeyCode.Backspace] = "BS",
        [Enum.KeyCode.Return] = "Ent",
        [Enum.KeyCode.LeftAlt] = "LA",
        [Enum.KeyCode.RightAlt] = "RA",
        [Enum.KeyCode.CapsLock] = "CAPS",
        [Enum.KeyCode.One] = "1",
        [Enum.KeyCode.Two] = "2",
        [Enum.KeyCode.Three] = "3",
        [Enum.KeyCode.Four] = "4",
        [Enum.KeyCode.Five] = "5",
        [Enum.KeyCode.Six] = "6",
        [Enum.KeyCode.Seven] = "7",
        [Enum.KeyCode.Eight] = "8",
        [Enum.KeyCode.Nine] = "9",
        [Enum.KeyCode.Zero] = "0",
        [Enum.KeyCode.KeypadOne] = "Num1",
        [Enum.KeyCode.KeypadTwo] = "Num2",
        [Enum.KeyCode.KeypadThree] = "Num3",
        [Enum.KeyCode.KeypadFour] = "Num4",
        [Enum.KeyCode.KeypadFive] = "Num5",
        [Enum.KeyCode.KeypadSix] = "Num6",
        [Enum.KeyCode.KeypadSeven] = "Num7",
        [Enum.KeyCode.KeypadEight] = "Num8",
        [Enum.KeyCode.KeypadNine] = "Num9",
        [Enum.KeyCode.KeypadZero] = "Num0",
        [Enum.KeyCode.Minus] = "-",
        [Enum.KeyCode.Equals] = "=",
        [Enum.KeyCode.Tilde] = "~",
        [Enum.KeyCode.LeftBracket] = "[",
        [Enum.KeyCode.RightBracket] = "]",
        [Enum.KeyCode.RightParenthesis] = ")",
        [Enum.KeyCode.LeftParenthesis] = "(",
        [Enum.KeyCode.Semicolon] = ",",
        [Enum.KeyCode.Quote] = "'",
        [Enum.KeyCode.BackSlash] = "\\",
        [Enum.KeyCode.Comma] = ",",
        [Enum.KeyCode.Period] = ".",
        [Enum.KeyCode.Slash] = "/",
        [Enum.KeyCode.Asterisk] = "*",
        [Enum.KeyCode.Plus] = "+",
        [Enum.KeyCode.Period] = ".",
        [Enum.KeyCode.Backquote] = "`",
        [Enum.UserInputType.MouseButton1] = "MB1",
        [Enum.UserInputType.MouseButton2] = "MB2",
        [Enum.UserInputType.MouseButton3] = "MB3",
        [Enum.KeyCode.Escape] = "ESC",
        [Enum.KeyCode.Space] = "SPC",
    }
        
    library.__index = library

    for _, path in next, library.folders do 
        makefolder(library.directory .. path)
    end

    local flags = library.flags 
    local config_flags = library.config_flags
    local notifications = library.notifications 

    -- Typeface: Inter (Roblox cloud font, no download), SemiBold for every text like ReaperX. The keys
    -- small / font / bold stay so the element code keeps reading fonts.<x>.
    local ui_font = "rbxassetid://12187365364"
    library.font_family = ui_font

    local fonts = {
        small = Font.new(ui_font, Enum.FontWeight.SemiBold, Enum.FontStyle.Normal);
        font = Font.new(ui_font, Enum.FontWeight.SemiBold, Enum.FontStyle.Normal);
        bold = Font.new(ui_font, Enum.FontWeight.SemiBold, Enum.FontStyle.Normal);
    }

    -- Thai: Inter has no Thai glyphs, so any text containing Thai switches to Bai Jamjuree SemiBold
    -- (Google Fonts, OFL - Thai + Latin). Not a Roblox cloud font: the TTF is downloaded once into the
    -- executor workspace (ValkyrieHub/fonts) and loaded through a font-family json + getcustomasset.
    -- jsDelivr first (GitHub raw timed out in testing), GitHub as backup. Any failure -> nil and Thai
    -- text stays on Inter (Roblox's own Thai fallback), so the menu never breaks over a font.
    local function bai_jamjuree()
        if type(getcustomasset) ~= "function" or type(writefile) ~= "function" or type(isfile) ~= "function"
            or type(readfile) ~= "function" then
            return nil
        end
        local ok, family = pcall(function()
            local folder = "ValkyrieHub/fonts"
            if type(isfolder) == "function" and type(makefolder) == "function" then
                if not isfolder("ValkyrieHub") then makefolder("ValkyrieHub") end
                if not isfolder(folder) then makefolder(folder) end
            end
            local file = "BaiJamjuree-SemiBold.ttf"
            local path = folder .. "/" .. file
            -- a real face is ~80KB; anything tiny is an error page from an earlier failed download
            if not isfile(path) or #readfile(path) < 10000 then
                local data
                for _, base in {
                    "https://cdn.jsdelivr.net/gh/google/fonts@main/ofl/baijamjuree/",
                    "https://raw.githubusercontent.com/google/fonts/main/ofl/baijamjuree/",
                } do
                    local got, body = pcall(game.HttpGet, game, base .. file, true)
                    if got and type(body) == "string" and #body > 10000 then data = body break end
                end
                if not data then error("download failed: " .. file) end
                writefile(path, data)
            end
            local json_path = folder .. "/BaiJamjuree.json"
            writefile(json_path, string.format(
                '{"name":"Bai Jamjuree","faces":[{"name":"SemiBold","weight":600,"style":"normal","assetId":"%s"}]}',
                getcustomasset(path)))
            return getcustomasset(json_path)
        end)
        return ok and family or nil
    end
    local thai_family = bai_jamjuree()
    library.thai_font_family = thai_family
    local thai_face = thai_family and Font.new(thai_family, Enum.FontWeight.SemiBold, Enum.FontStyle.Normal)

    -- U+0E00-U+0E7F in UTF-8 = E0 B8 xx / E0 B9 xx
    local function has_thai(text)
        return string.find(text, "\224[\184\185]") ~= nil
    end

    -- keeps a text object on Bai Jamjuree while its Text has Thai, back on its own face otherwise;
    -- re-checked on every Text change (set_language, dropdown picks, textbox input)
    local function thai_font_watch(ins)
        if not thai_face then return end
        local own_face = ins.FontFace
        local function sync()
            local face = has_thai(ins.Text) and thai_face or own_face
            if ins.FontFace ~= face then ins.FontFace = face end
        end
        sync()
        ins:GetPropertyChangedSignal("Text"):Connect(sync)
    end
--

-- Library functions 
    -- Misc functions
        function library:tween(obj, properties, easing_style, time) 
            -- hardcoded base colors in element code -> active theme
            for prop, value in properties do
                if typeof(value) == "Color3" then properties[prop] = theme_color(value) end
            end

            local tween = tween_service:Create(obj, TweenInfo.new(time or 0.25, easing_style or Enum.EasingStyle.Quint, Enum.EasingDirection.InOut, 0, false, 0), properties)
            tween:Play()
                
            return tween
        end

        -- mouse or touch (mobile executors) - drag/slider/resize all accept both
        local function is_press(input)
            return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
        end
        local function is_move(input)
            return input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch
        end
        library.is_press = is_press
        library.is_move = is_move

        -- position (offset inside library.items) just below an element - popups (dropdown, keybind mode,
        -- colorpicker, settings) used magic numbers (+45/+60/+80/+90) that only matched one topbar inset
        function library:below(element, gap)
            local root = library[ "items" ]
            local origin = root and root.AbsolutePosition or vec2(0, 0)
            local pos = element.AbsolutePosition - origin
            return dim_offset(pos.X, pos.Y + element.AbsoluteSize.Y + (gap or 4))
        end

        function library:resizify(frame) 
            local Frame = Instance.new("TextButton")
            Frame.Position = dim2(1, -10, 1, -10)
            Frame.BorderColor3 = rgb(0, 0, 0)
            Frame.Size = dim2(0, 10, 0, 10)
            Frame.BorderSizePixel = 0
            Frame.BackgroundColor3 = rgb(255, 255, 255)
            Frame.Parent = frame
            Frame.BackgroundTransparency = 1 
            Frame.Text = ""

            local resizing = false 
            local start_size 
            local start 
            -- smallest size = 520x380 (or the start size if that is already smaller)
            local og_size = dim2(0, min(frame.Size.X.Offset, 520), 0, min(frame.Size.Y.Offset, 380))

            Frame.InputBegan:Connect(function(input)
                if is_press(input) then
                    resizing = true
                    start = input.Position
                    start_size = frame.Size
                end
            end)

            Frame.InputEnded:Connect(function(input)
                if is_press(input) then
                    resizing = false
                end
            end)

            library:connection(uis.InputChanged, function(input, game_event) 
                if resizing and is_move(input) then
                    local viewport_x = camera.ViewportSize.X
                    local viewport_y = camera.ViewportSize.Y

                    local current_size = dim2(
                        start_size.X.Scale,
                        math.clamp(
                            start_size.X.Offset + (input.Position.X - start.X),
                            og_size.X.Offset,
                            viewport_x
                        ),
                        start_size.Y.Scale,
                        math.clamp(
                            start_size.Y.Offset + (input.Position.Y - start.Y),
                            og_size.Y.Offset,
                            viewport_y
                        )
                    )

                    library:tween(frame, {Size = current_size}, Enum.EasingStyle.Linear, 0.05)
                end
            end)
        end 

        function fag(tbl)
            local Size = 0
            
            for _ in tbl do
                Size = Size + 1
            end
        
            return Size
        end
        
        function library:next_flag()
            local index = fag(library.flags) + 1;
            local str = string.format("flagnumber%s", index)
            
            return str;
        end 

        function library:mouse_in_frame(uiobject)
            local y_cond = uiobject.AbsolutePosition.Y <= mouse.Y and mouse.Y <= uiobject.AbsolutePosition.Y + uiobject.AbsoluteSize.Y
            local x_cond = uiobject.AbsolutePosition.X <= mouse.X and mouse.X <= uiobject.AbsolutePosition.X + uiobject.AbsoluteSize.X

            return (y_cond and x_cond)
        end

        function library:draggify(frame)
            local dragging = false 
            local start_size = frame.Position
            local start 

            frame.InputBegan:Connect(function(input)
                if is_press(input) then
                    dragging = true
                    start = input.Position
                    start_size = frame.Position
                end
            end)

            frame.InputEnded:Connect(function(input)
                if is_press(input) then
                    dragging = false
                end
            end)

            library:connection(uis.InputChanged, function(input, game_event) 
                if dragging and is_move(input) then
                    local viewport_x = camera.ViewportSize.X
                    local viewport_y = camera.ViewportSize.Y

                    local current_position = dim2(
                        0,
                        clamp(
                            start_size.X.Offset + (input.Position.X - start.X),
                            0,
                            max(0, viewport_x - frame.AbsoluteSize.X)
                        ),
                        0,
                        math.clamp(
                            start_size.Y.Offset + (input.Position.Y - start.Y),
                            0,
                            max(0, viewport_y - frame.AbsoluteSize.Y)
                        )
                    )

                    library:tween(frame, {Position = current_position}, Enum.EasingStyle.Linear, 0.05)
                    library:close_element()
                end
            end)
        end 

        function library:convert(str)
            local values = {}

            for value in string.gmatch(str, "[^,]+") do
                insert(values, tonumber(value))
            end
            
            if #values == 4 then              
                return unpack(values)
            else 
                return
            end
        end
        
        function library:convert_enum(enum)
            local enum_parts = {}
        
            for part in string.gmatch(enum, "[%w_]+") do
                insert(enum_parts, part)
            end
        
            local enum_table = Enum
            for i = 2, #enum_parts do
                local enum_item = enum_table[enum_parts[i]]
        
                enum_table = enum_item
            end
        
            return enum_table
        end

        local config_holder;
        function library:update_config_list() 
            if not config_holder then 
                return 
            end
            
            local list = {}
            
            for idx, file in listfiles(library.directory .. "/configs") do
                local name = file:gsub(library.directory .. "/configs\\", ""):gsub(".cfg", ""):gsub(library.directory .. "\\configs\\", "")
                list[#list + 1] = name
            end

            config_holder.refresh_options(list)
        end 

        function library:get_config()
            local Config = {}
            
            for _, v in next, flags do
                if type(v) == "table" and v.key then
                    Config[_] = {active = v.active, mode = v.mode, key = tostring(v.key)}
                elseif type(v) == "table" and v["Transparency"] and v["Color"] then
                    Config[_] = {Transparency = v["Transparency"], Color = v["Color"]:ToHex()}
                else
                    Config[_] = v
                end
            end 
            
            return http_service:JSONEncode(Config)
        end

        function library:load_config(config_json) 
            local config = http_service:JSONDecode(config_json)
            
            for _, v in config do 
                local function_set = library.config_flags[_]
                
                if _ == "config_name_list" then 
                    continue 
                end

                if function_set then 
                    if type(v) == "table" and v["Transparency"] and v["Color"] then
                        function_set(hex(v["Color"]), v["Transparency"])
                    elseif type(v) == "table" and v["active"] then 
                        function_set(v)
                    else
                        function_set(v)
                    end
                end 
            end 
        end 
        
        function library:round(number, float) 
            local multiplier = 1 / (float or 1)

            return floor(number * multiplier + 0.5) / multiplier
        end 

        function library:apply_theme(instance, theme, property) 
            insert(themes.utility[theme][property], instance)
        end

        -- every object the library created (weak registry filled by library:create) - walking the gui
        -- missed tabs that are not open: their pages sit unparented (library.cache = nil) until selected,
        -- so an ON toggle on another tab kept the old accent after a theme switch
        local function each_object(callback)
            for object in all_objects do
                callback(object)
            end
        end

        -- repaint from one palette to another: color that belongs to a role in the old palette
        -- becomes that role's color in the new palette (works for any state - on/off/hovered)
        local function repaint(old, new)
            local lookup = build_lookup(old)
            each_object(function(object)
                if object:IsA("UIStroke") then
                    local role = lookup[color_key(object.Color)]
                    if role and new[role] then object.Color = new[role] end
                    return
                end
                if not object:IsA("GuiObject") then return end
                for _, prop in color_props do
                    local ok, value = pcall(function() return object[prop] end)
                    if ok and typeof(value) == "Color3" then
                        local role = lookup[color_key(value)]
                        if role and new[role] then object[prop] = new[role] end
                    end
                end
            end)
        end

        function library:update_theme(theme, color)
            local old = {}
            for role, value in themes.preset do old[role] = value end

            themes.preset[theme] = color
            repaint({ [theme] = old[theme] }, { [theme] = color })
        end

        function library:set_theme(name)
            local preset = theme_presets[name]
            if not preset then return end

            local old = {}
            for role, value in themes.preset do old[role] = value end
            for role, value in preset do themes.preset[role] = value end
            themes.current_name = name

            repaint(old, themes.preset)
            for _, callback in library.theme_callbacks do pcall(callback, name) end
        end
        library.theme_callbacks = {}

        function library:get_theme()
            return themes.current_name, themes.preset
        end

        function library:add_translations(lang, dict)
            languages[lang] = languages[lang] or {}
            for key, value in dict do languages[lang][key] = value end
            if library.language == lang then library:set_language(lang) end
        end

        function library:set_language(lang)
            if not languages[lang] then return end
            local previous = library.language
            local previous_dict = languages[previous] or {}
            library.language = lang
            for object, original in i18n_registry do
                -- only labels still showing their caption; code that rewrote Text (values, key
                -- names, "..." while binding) owns that label now - drop it from the registry
                local shown = previous_dict[original] or original
                if object.Text == shown or object.Text == original then
                    object.Text = translate(original)
                else
                    i18n_registry[object] = nil
                end
            end
            for _, callback in library.language_callbacks do pcall(callback, lang) end
        end
        library.language_callbacks = {}

        -- search index for the sidebar search box: every element registers its caption + where it lives
        -- (section -> column -> page), settings popups (sanity) are skipped
        library.search_index = {}
        function library:searchable(section, text, root)
            if type(text) ~= "string" or text == "" or type(section) ~= "table" or section.sanity then return end
            insert(library.search_index, { text = text, section = section, root = root })
        end

        -- text that must not be translated (values, option names, key names)
        function library:no_translate(object)
            i18n_registry[object] = nil
            return object
        end 

        function library:connection(signal, callback)
            local connection = signal:Connect(callback)
            
            insert(library.connections, connection)

            return connection 
        end

        function library:close_element(new_path) 
            local open_element = library.current_open

            if open_element and new_path ~= open_element then
                open_element.set_visible(false)
                open_element.open = false;
            end 

            if new_path ~= open_element then 
                library.current_open = new_path or nil;
            end
        end 

        function library:create(instance, options)
            local ins = Instance.new(instance) 
            local parent = options.Parent
            
            for prop, value in options do 
                if prop ~= "Parent" then
                    if typeof(value) == "Color3" and (prop ~= "BorderColor3") then value = theme_color(value) end
                    -- Milenium sizes -> Hirimi sizes (16 -> 10 title, 14 -> 8 small) x text_scale
                    if prop == "TextSize" and type(value) == "number" then
                        value = max(6, floor((text_size_map[value] or value * 0.625) * (library.text_scale or 1) + 0.5))
                    end
                    ins[prop] = value
                end
            end

            -- Roblox auto-translation rewrites Text in place (Thai player: "Next" -> "ถัดไป"), and
            -- dropdowns read their picks back from Text - keep it off; the menu has its own languages
            if ins:IsA("GuiBase2d") then ins.AutoLocalize = false end

            -- label / button captions follow library:set_language (TextBox input is never translated)
            if (instance == "TextLabel" or instance == "TextButton") and type(options.Text) == "string"
                and options.Text ~= "" and not options.RichText then
                i18n_registry[ins] = options.Text
                ins.Text = translate(options.Text)
            end

            if instance == "TextLabel" or instance == "TextButton" or instance == "TextBox" then
                thai_font_watch(ins)
            end

            if parent then ins.Parent = parent end
            if ins:IsA("GuiObject") or ins:IsA("UIStroke") then all_objects[ins] = true end
            
            return ins 
        end

        function library:unload_menu() 
            if library[ "items" ] then 
                library[ "items" ]:Destroy()
            end

            if library[ "other" ] then 
                library[ "other" ]:Destroy()
            end 

            if library[ "mobile" ] then 
                library[ "mobile" ]:Destroy()
            end 
            
            for index, connection in library.connections do
                connection:Disconnect()
                connection = nil
            end

            -- world holograms live under the camera, not in the gui
            for _, hologram in table.clone(library.holograms or {}) do
                pcall(hologram.destroy)
            end

            library = nil
        end 
    --
    
    -- Library element functions
        function library:window(properties)
            local cfg = { 
                suffix = properties.suffix or properties.Suffix or "tech";
                name = properties.name or properties.Name or "nebula";
                game_name = properties.gameInfo or properties.game_info or properties.GameInfo or "Milenium for Counter-Strike: Global Offensive";
                -- same on-screen size as Hirimi's window (640x400, sidebar 150): the window is drawn at
                -- Hirimi size x text_scale (1.2) and UIScale = Hirimi's fit / 1.2
                size = properties.size or properties.Size or dim2(0, 768, 0, 480);
                side_width = properties.side_width or properties.SideWidth or 180;
                auto_scale = properties.auto_scale ~= false and properties.AutoScale ~= false;
                text_scale = properties.text_scale or properties.TextScale;
                -- bottom-left profile card like Hirimi: { avatar = "rbxthumb://...", name = "...", desc = "..." }
                profile = properties.profile or properties.Profile;
                -- sidebar search box (searches every element on every tab) - search = false hides it
                search = properties.search ~= false;
                search_placeholder = properties.search_placeholder or "Search...";
                selected_tab;
                items = {};

                tween;
            }
            
            if cfg.text_scale then library.text_scale = cfg.text_scale end

            library[ "items" ] = library:create( "ScreenGui" , {
                Parent = coregui;
                Name = "\0";
                Enabled = true;
                ZIndexBehavior = Enum.ZIndexBehavior.Global;
                IgnoreGuiInset = true;
            });
            
            library[ "other" ] = library:create( "ScreenGui" , {
                Parent = coregui;
                Name = "\0";
                Enabled = false;
                ZIndexBehavior = Enum.ZIndexBehavior.Sibling;
                IgnoreGuiInset = true;
            }); 

            -- separate gui for the floating open/close button (stays visible while the menu is hidden)
            library[ "mobile" ] = library:create( "ScreenGui" , {
                Parent = coregui;
                Name = "\0";
                Enabled = true;
                ZIndexBehavior = Enum.ZIndexBehavior.Global;
                IgnoreGuiInset = true;
                DisplayOrder = 10;
            });

            local items = cfg.items; do
                items[ "main" ] = library:create( "Frame" , {
                    Parent = library[ "items" ];
                    Size = cfg.size;
                    Name = "\0";
                    Position = dim2(0.5, -cfg.size.X.Offset / 2, 0.5, -cfg.size.Y.Offset / 2);
                    BorderColor3 = rgb(0, 0, 0);
                    BorderSizePixel = 0;
                    BackgroundColor3 = rgb(14, 14, 16)
                }); items[ "main" ].Position = dim2(0, items[ "main" ].AbsolutePosition.X, 0, items[ "main" ].AbsolutePosition.Y)
                
                library:create( "UICorner" , {
                    Parent = items[ "main" ];
                    CornerRadius = dim(0, 10)
                });
                
                library:create( "UIStroke" , {
                    Color = rgb(23, 23, 29);
                    Parent = items[ "main" ];
                    ApplyStrokeMode = Enum.ApplyStrokeMode.Border
                });
                
                items[ "side_frame" ] = library:create( "Frame" , {
                    Parent = items[ "main" ];
                    BackgroundTransparency = 1;
                    Name = "\0";
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(0, cfg.side_width, 1, -25);
                    BorderSizePixel = 0;
                    BackgroundColor3 = rgb(14, 14, 16)
                });
                
                library:create( "Frame" , {
                    AnchorPoint = vec2(1, 0);
                    Parent = items[ "side_frame" ];
                    Position = dim2(1, 0, 0, 0);
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(0, 1, 1, 0);
                    BorderSizePixel = 0;
                    BackgroundColor3 = rgb(21, 21, 23)
                });
                
                -- sidebar scrolls when there are more tabs than fit
                items[ "button_holder" ] = library:create( "ScrollingFrame" , {
                    Parent = items[ "side_frame" ];
                    Name = "\0";
                    Active = true;
                    BackgroundTransparency = 1;
                    Position = dim2(0, 0, 0, cfg.search and 82 or 46);
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(1, 0, 1, -((cfg.search and 82 or 46) + (cfg.profile and 52 or 0)));
                    BorderSizePixel = 0;
                    ClipsDescendants = true;
                    CanvasSize = dim2(0, 0, 0, 0);
                    AutomaticCanvasSize = Enum.AutomaticSize.Y;
                    ScrollingDirection = Enum.ScrollingDirection.Y;
                    ScrollBarThickness = 2;
                    ScrollBarImageColor3 = rgb(44, 44, 46);
                    BackgroundColor3 = rgb(255, 255, 255)
                }); cfg.button_holder = items[ "button_holder" ];
                
                library:create( "UIListLayout" , {
                    Parent = items[ "button_holder" ];
                    Padding = dim(0, 5);
                    SortOrder = Enum.SortOrder.LayoutOrder
                });
                
                library:create( "UIPadding" , {
                    PaddingTop = dim(0, 6);
                    PaddingBottom = dim(0, 8);
                    Parent = items[ "button_holder" ];
                    PaddingRight = dim(0, 11);
                    PaddingLeft = dim(0, 10)
                });

                -- active tab highlight like the website's account nav: one shared pill (accent 12% + 2px accent edge)
                -- that slides to the clicked tab. Lives in a Folder so the list layout leaves it alone but it still
                -- scrolls with the canvas; nav_anchor marks canvas (0, 0) for converting screen -> canvas offsets.
                items[ "nav_fx" ] = library:create( "Folder" , { Parent = items[ "button_holder" ]; Name = "\0" });
                items[ "nav_anchor" ] = library:create( "Frame" , {
                    Parent = items[ "nav_fx" ];
                    Name = "\0";
                    BackgroundTransparency = 1;
                    Size = dim2(0, 0, 0, 0);
                    Position = dim2(0, 0, 0, 0)
                });
                -- website nav (rounded-md + inset 2px accent shadow): accent rounded rect underneath, opaque
                -- fill (background blended 12% toward accent) shifted 2px right on top -> the accent edge
                -- curves around both left corners instead of being a straight bar
                items[ "nav_highlight" ] = library:create( "Frame" , {
                    Parent = items[ "nav_fx" ];
                    Name = "\0";
                    Visible = false;
                    ZIndex = 1;
                    BorderSizePixel = 0;
                    BackgroundTransparency = 1
                });
                items[ "nav_edge" ] = library:create( "Frame" , {
                    Parent = items[ "nav_highlight" ];
                    Name = "\0";
                    ZIndex = 1;
                    BorderSizePixel = 0;
                    Size = dim2(1, -10, 1, 0);
                    BackgroundColor3 = themes.preset.accent
                }); library:apply_theme(items[ "nav_edge" ], "accent", "BackgroundColor3");
                library:create( "UICorner" , { Parent = items[ "nav_edge" ]; CornerRadius = dim(0, 6) });
                items[ "nav_fill" ] = library:create( "Frame" , {
                    Parent = items[ "nav_highlight" ];
                    Name = "\0";
                    ZIndex = 1;
                    BorderSizePixel = 0;
                    Position = dim2(0, 2, 0, 0);
                    Size = dim2(1, -2, 1, 0)
                });
                library:create( "UICorner" , { Parent = items[ "nav_fill" ]; CornerRadius = dim(0, 6) });
                local function paint_nav()
                    items[ "nav_fill" ].BackgroundColor3 = themes.preset.background:Lerp(themes.preset.accent, 0.12)
                end
                paint_nav()
                insert(library.theme_callbacks, paint_nav)
                items[ "nav_edge" ]:GetPropertyChangedSignal("BackgroundColor3"):Connect(paint_nav)

                function cfg.move_highlight(button, instant)
                    local highlight, anchor = items[ "nav_highlight" ], items[ "nav_anchor" ]
                    if not (button and button.Parent and button.Visible) then highlight.Visible = false return end
                    local scale = button.AbsoluteSize.Y / math.max(button.Size.Y.Offset, 1)
                    if scale <= 0 then return end
                    local at = (button.AbsolutePosition - anchor.AbsolutePosition) / scale
                    local goal = { Position = dim2(0, at.X, 0, at.Y), Size = dim2(0, button.AbsoluteSize.X / scale, 0, button.Size.Y.Offset) }
                    if instant or not highlight.Visible then
                        highlight.Position, highlight.Size = goal.Position, goal.Size
                        highlight.Visible = true
                    else
                        library:tween(highlight, goal, Enum.EasingStyle.Quint, 0.32)
                    end
                end
                items[ "button_holder" ]:FindFirstChildOfClass("UIListLayout"):GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                    if cfg.selected_tab then task.defer(cfg.move_highlight, cfg.selected_tab[ 1 ], true) end
                end)
                items[ "button_holder" ]:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
                    if cfg.selected_tab then task.defer(cfg.move_highlight, cfg.selected_tab[ 1 ], true) end
                end)

                -- header (top-left): logo tile + name / game name on two lines, no underline
                -- logo = asset id (number or "rbxassetid://...") - no logo = first letter of the name in the tile
                local logo = properties.logo or properties.Logo
                if logo ~= nil and tonumber(logo) then logo = "rbxassetid://" .. tostring(logo) end

                items[ "brand" ] = library:create( "Frame" , {
                    Parent = items[ "side_frame" ];
                    Name = "\0";
                    BackgroundTransparency = 1;
                    BorderSizePixel = 0;
                    Size = dim2(1, 0, 0, 46);
                });

                items[ "logo_tile" ] = library:create( "Frame" , {
                    Parent = items[ "brand" ];
                    Name = "\0";
                    AnchorPoint = vec2(0, 0.5);
                    Position = dim2(0, 12, 0.5, 1);
                    Size = dim2(0, 30, 0, 30);
                    BorderSizePixel = 0;
                    -- image logo = no tile behind it / letter fallback keeps a dark tile
                    BackgroundTransparency = (type(logo) == "string" and logo ~= "") and 1 or 0;
                    BackgroundColor3 = rgb(22, 22, 24);
                });
                library:create( "UICorner" , { Parent = items[ "logo_tile" ]; CornerRadius = dim(0, 8) });

                if type(logo) == "string" and logo ~= "" then
                    items[ "logo" ] = library:create( "ImageLabel" , {
                        Parent = items[ "logo_tile" ];
                        Name = "\0";
                        Image = logo;
                        ScaleType = Enum.ScaleType.Fit;
                        BackgroundTransparency = 1;
                        BorderSizePixel = 0;
                        Size = dim2(1, 0, 1, 0);
                    });
                    library:create( "UICorner" , { Parent = items[ "logo" ]; CornerRadius = dim(0, 8) });
                else
                    items[ "logo" ] = library:create( "TextLabel" , {
                        Parent = items[ "logo_tile" ];
                        Name = "\0";
                        FontFace = fonts.bold;
                        RichText = true;
                        Text = string.upper(string.sub(cfg.name, 1, 1));
                        TextColor3 = themes.preset.accent;
                        TextSize = 24;
                        BackgroundTransparency = 1;
                        BorderSizePixel = 0;
                        Size = dim2(1, 0, 1, 0);
                    }); library:apply_theme(items[ "logo" ], "accent", "TextColor3");
                end

                items[ "title" ] = library:create( "TextLabel" , {
                    Parent = items[ "brand" ];
                    Name = "\0";
                    FontFace = fonts.bold;
                    RichText = true;
                    Text = string.format('%s<font color = "rgb(255, 255, 255)">%s</font>', cfg.name, cfg.suffix);
                    TextColor3 = themes.preset.accent;
                    TextSize = 23;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    TextYAlignment = Enum.TextYAlignment.Bottom;
                    TextTruncate = Enum.TextTruncate.AtEnd;
                    BackgroundTransparency = 1;
                    BorderSizePixel = 0;
                    Position = dim2(0, 50, 0, 0);
                    Size = dim2(1, -60, 0.5, 2);
                }); library:apply_theme(items[ "title" ], "accent", "TextColor3");

                items[ "subtitle" ] = library:create( "TextLabel" , {
                    Parent = items[ "brand" ];
                    Name = "\0";
                    FontFace = fonts.small;
                    RichText = true;
                    Text = cfg.game_name;
                    TextColor3 = rgb(120, 120, 126);
                    TextSize = 16;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    TextYAlignment = Enum.TextYAlignment.Top;
                    TextTruncate = Enum.TextTruncate.AtEnd;
                    BackgroundTransparency = 1;
                    BorderSizePixel = 0;
                    Position = dim2(0, 50, 0.5, 3);
                    Size = dim2(1, -60, 0.5, -3);
                });

                -- search box (Hirimi style) - typing swaps the tab list for a list of matching elements
                if cfg.search then
                    items[ "search" ] = library:create( "TextBox" , {
                        Parent = items[ "side_frame" ];
                        Name = "\0";
                        FontFace = fonts.small;
                        Text = "";
                        PlaceholderText = translate(cfg.search_placeholder);
                        PlaceholderColor3 = rgb(86, 86, 87);
                        TextColor3 = rgb(245, 245, 245);
                        TextSize = 14;
                        TextXAlignment = Enum.TextXAlignment.Left;
                        TextTruncate = Enum.TextTruncate.AtEnd;
                        ClearTextOnFocus = false;
                        Position = dim2(0, 10, 0, 48);
                        Size = dim2(1, -21, 0, 28);
                        BorderSizePixel = 0;
                        BackgroundColor3 = rgb(22, 22, 24);
                    });

                    library:create( "UICorner" , { Parent = items[ "search" ]; CornerRadius = dim(0, 6) });
                    library:create( "UIStroke" , { Parent = items[ "search" ]; Color = rgb(23, 23, 29); ApplyStrokeMode = Enum.ApplyStrokeMode.Border });
                    library:create( "UIPadding" , { Parent = items[ "search" ]; PaddingLeft = dim(0, 28); PaddingRight = dim(0, 8) });

                    library:create( "ImageLabel" , {
                        Parent = items[ "search" ];
                        Name = "\0";
                        Image = "rbxassetid://6031154871";
                        ImageColor3 = rgb(86, 86, 87);
                        BackgroundTransparency = 1;
                        AnchorPoint = vec2(0, 0.5);
                        Position = dim2(0, -20, 0.5, 0);
                        Size = dim2(0, 13, 0, 13);
                    });

                    items[ "search_results" ] = library:create( "ScrollingFrame" , {
                        Parent = items[ "side_frame" ];
                        Name = "\0";
                        Visible = false;
                        Active = true;
                        BackgroundTransparency = 1;
                        BorderSizePixel = 0;
                        ClipsDescendants = true;
                        Position = items[ "button_holder" ].Position;
                        Size = items[ "button_holder" ].Size;
                        CanvasSize = dim2(0, 0, 0, 0);
                        AutomaticCanvasSize = Enum.AutomaticSize.Y;
                        ScrollingDirection = Enum.ScrollingDirection.Y;
                        ScrollBarThickness = 2;
                        ScrollBarImageColor3 = rgb(44, 44, 46);
                    });

                    library:create( "UIListLayout" , {
                        Parent = items[ "search_results" ];
                        Padding = dim(0, 4);
                        SortOrder = Enum.SortOrder.LayoutOrder
                    });

                    library:create( "UIPadding" , {
                        Parent = items[ "search_results" ];
                        PaddingTop = dim(0, 6);
                        PaddingBottom = dim(0, 8);
                        PaddingRight = dim(0, 11);
                        PaddingLeft = dim(0, 10)
                    });
                end

                -- profile card at the bottom of the sidebar (Hirimi's userProfile)
                if cfg.profile then
                    items[ "profile" ] = library:create( "Frame" , {
                        Parent = items[ "side_frame" ];
                        Name = "\0";
                        BackgroundTransparency = 1;
                        BorderSizePixel = 0;
                        AnchorPoint = vec2(0, 1);
                        Position = dim2(0, 0, 1, 0);
                        Size = dim2(1, -1, 0, 52);
                    });

                    library:create( "Frame" , {
                        Parent = items[ "profile" ];
                        Name = "\0";
                        BorderSizePixel = 0;
                        Position = dim2(0, 10, 0, 0);
                        Size = dim2(1, -20, 0, 1);
                        BackgroundColor3 = rgb(21, 21, 23)
                    });

                    items[ "avatar" ] = library:create( "ImageLabel" , {
                        Parent = items[ "profile" ];
                        Name = "\0";
                        Image = cfg.profile.avatar or "";
                        BackgroundColor3 = rgb(33, 33, 35);
                        BorderSizePixel = 0;
                        AnchorPoint = vec2(0, 0.5);
                        Position = dim2(0, 12, 0.5, 0);
                        Size = dim2(0, 30, 0, 30);
                    });
                    library:create( "UICorner" , { Parent = items[ "avatar" ]; CornerRadius = dim(1, 0) });
                    library:create( "UIStroke" , { Parent = items[ "avatar" ]; Color = themes.preset.accent; Thickness = 1; Transparency = 0.4 });

                    items[ "profile_name" ] = library:no_translate(library:create( "TextLabel" , {
                        Parent = items[ "profile" ];
                        Name = "\0";
                        FontFace = fonts.bold;
                        Text = cfg.profile.name or lp.DisplayName;
                        TextColor3 = rgb(245, 245, 245);
                        TextSize = 16;
                        TextXAlignment = Enum.TextXAlignment.Left;
                        TextTruncate = Enum.TextTruncate.AtEnd;
                        BackgroundTransparency = 1;
                        Position = dim2(0, 50, 0.5, -13);
                        Size = dim2(1, -58, 0, 14);
                    }));

                    items[ "profile_desc" ] = library:no_translate(library:create( "TextLabel" , {
                        Parent = items[ "profile" ];
                        Name = "\0";
                        FontFace = fonts.small;
                        Text = cfg.profile.desc or ("@" .. lp.Name);
                        TextColor3 = rgb(130, 130, 130);
                        TextSize = 14;
                        TextXAlignment = Enum.TextXAlignment.Left;
                        TextTruncate = Enum.TextTruncate.AtEnd;
                        BackgroundTransparency = 1;
                        Position = dim2(0, 50, 0.5, 2);
                        Size = dim2(1, -58, 0, 12);
                    }));
                end
                
                items[ "multi_holder" ] = library:create( "Frame" , {
                    Parent = items[ "main" ];
                    Name = "\0";
                    BackgroundTransparency = 1;
                    Position = dim2(0, cfg.side_width, 0, 0);
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(1, -cfg.side_width, 0, 40);
                    BorderSizePixel = 0;
                    BackgroundColor3 = rgb(255, 255, 255)
                }); cfg.multi_holder = items[ "multi_holder" ];
                
                library:create( "Frame" , {
                    AnchorPoint = vec2(0, 1);
                    Parent = items[ "multi_holder" ];
                    Position = dim2(0, 0, 1, 0);
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(1, 0, 0, 1);
                    BorderSizePixel = 0;
                    BackgroundColor3 = rgb(21, 21, 23)
                });
                
                items[ "shadow" ] = library:create( "ImageLabel" , {
                    ImageColor3 = rgb(0, 0, 0);
                    ScaleType = Enum.ScaleType.Slice;
                    Parent = items[ "main" ];
                    BorderColor3 = rgb(0, 0, 0);
                    Name = "\0";
                    BackgroundColor3 = rgb(255, 255, 255);
                    Size = dim2(1, 75, 1, 75);
                    AnchorPoint = vec2(0.5, 0.5);
                    Image = "rbxassetid://112971167999062";
                    BackgroundTransparency = 1;
                    Position = dim2(0.5, 0, 0.5, 0);
                    SliceScale = 0.75;
                    ZIndex = -100;
                    BorderSizePixel = 0;
                    SliceCenter = rect(vec2(112, 112), vec2(147, 147))
                });
                
                items[ "global_fade" ] = library:create( "Frame" , {
                    Parent = items[ "main" ];
                    Name = "\0";
                    BackgroundTransparency = 1;
                    Position = dim2(0, cfg.side_width, 0, 40);
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(1, -cfg.side_width, 1, -65);
                    BorderSizePixel = 0;
                    BackgroundColor3 = rgb(14, 14, 16);
                    ZIndex = 2;
                });                

                library:create( "UICorner" , {
                    Parent = items[ "shadow" ];
                    CornerRadius = dim(0, 5)
                });
                
                items[ "info" ] = library:create( "Frame" , {
                    AnchorPoint = vec2(0, 1);
                    Parent = items[ "main" ];
                    Name = "\0";
                    Position = dim2(0, 0, 1, 0);
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(1, 0, 0, 25);
                    BorderSizePixel = 0;
                    BackgroundColor3 = rgb(23, 23, 25)
                });
                
                library:create( "UICorner" , {
                    Parent = items[ "info" ];
                    CornerRadius = dim(0, 10)
                });
                
                items[ "grey_fill" ] = library:create( "Frame" , {
                    Name = "\0";
                    Parent = items[ "info" ];
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(1, 0, 0, 6);
                    BorderSizePixel = 0;
                    BackgroundColor3 = rgb(23, 23, 25)
                });
                
                items[ "game" ] = library:create( "TextLabel" , {
                    FontFace = fonts.small;
                    Parent = items[ "info" ];
                    TextColor3 = rgb(72, 72, 73);
                    BorderColor3 = rgb(0, 0, 0);
                    Text = cfg.game_name;
                    Name = "\0";
                    Size = dim2(1, 0, 0, 0);
                    AnchorPoint = vec2(0, 0.5);
                    Position = dim2(0, 10, 0.5, -1);
                    BackgroundTransparency = 1;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    BorderSizePixel = 0;
                    AutomaticSize = Enum.AutomaticSize.XY;
                    TextSize = 14;
                    BackgroundColor3 = rgb(255, 255, 255)
                }); 
                
                items[ "other_info" ] = library:create( "TextLabel" , {
                    Parent = items[ "info" ];
                    RichText = true;
                    Name = "\0";
                    TextColor3 = themes.preset.accent;
                    BorderColor3 = rgb(0, 0, 0);
                    Text = properties.info_text or properties.InfoText or (cfg.name .. cfg.suffix);
                    Size = dim2(1, 0, 0, 0);
                    Position = dim2(0, -10, 0.5, -1);
                    AnchorPoint = vec2(0, 0.5);
                    BorderSizePixel = 0;
                    BackgroundTransparency = 1;
                    TextXAlignment = Enum.TextXAlignment.Right;
                    AutomaticSize = Enum.AutomaticSize.XY;
                    FontFace = fonts.small;
                    TextSize = 14;
                    BackgroundColor3 = rgb(255, 255, 255)
                }); library:apply_theme(items[ "other_info" ], "accent", "TextColor3");        
            end 

            do -- Other
                library:draggify(items[ "main" ])
                library:resizify(items[ "main" ])

                -- fit to screen: scale the whole window down when the viewport is smaller than it
                items[ "scale" ] = library:create( "UIScale" , {
                    Parent = items[ "main" ];
                    Scale = 1;
                })
                cfg.user_scale = 1

                function cfg.update_scale()
                    local viewport = camera.ViewportSize
                    local fit = 1
                    if cfg.auto_scale then
                        -- Hirimi's rule (640x400 base, 75% of the screen, max 1.35) / text_scale, then
                        -- never bigger than the screen itself
                        local hirimi_fit = min(viewport.X * 0.75 / 640, viewport.Y * 0.75 / 400, 1.35)
                        fit = hirimi_fit / (library.text_scale or 1)
                        fit = min(fit, (viewport.X - 40) / cfg.size.X.Offset, (viewport.Y - 40) / cfg.size.Y.Offset)
                    end
                    local scale = clamp(fit * cfg.user_scale, 0.45, 1.5)
                    items[ "scale" ].Scale = scale
                    library.current_scale = scale

                    -- keep the window on screen after a resize / rescale
                    local main = items[ "main" ]
                    local width, height = main.AbsoluteSize.X, main.AbsoluteSize.Y
                    main.Position = dim_offset(
                        clamp(main.Position.X.Offset, 0, max(0, viewport.X - width)),
                        clamp(main.Position.Y.Offset, 0, max(0, viewport.Y - height))
                    )
                end

                function cfg.set_scale(value)
                    cfg.user_scale = value
                    cfg.update_scale()
                end

                library:connection(camera:GetPropertyChangedSignal("ViewportSize"), cfg.update_scale)
                cfg.update_scale()

                -- center after scaling (position was computed for the unscaled size)
                local viewport = camera.ViewportSize
                items[ "main" ].Position = dim_offset(
                    floor((viewport.X - items[ "main" ].AbsoluteSize.X) / 2),
                    floor((viewport.Y - items[ "main" ].AbsoluteSize.Y) / 2)
                )

                -- floating button to open/close the menu (touch devices have no keybind)
                items[ "mobile_button" ] = library:create( "TextButton" , {
                    Parent = library[ "mobile" ];
                    Name = "\0";
                    Text = "";
                    AutoButtonColor = false;
                    Size = dim2(0, 46, 0, 46);
                    Position = dim2(0, 20, 0.5, -23);
                    BackgroundColor3 = rgb(14, 14, 16);
                    BorderSizePixel = 0;
                    Visible = properties.mobile_button == true or (properties.mobile_button == nil and uis.TouchEnabled and not uis.KeyboardEnabled);
                })
                library:create( "UICorner" , { Parent = items[ "mobile_button" ]; CornerRadius = dim(0, 12) })
                library:create( "UIStroke" , { Parent = items[ "mobile_button" ]; Color = themes.preset.accent; Thickness = 1.5; ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
                library:create( "TextLabel" , {
                    Parent = items[ "mobile_button" ];
                    Name = "\0";
                    Size = dim2(1, 0, 1, 0);
                    BackgroundTransparency = 1;
                    FontFace = fonts.font;
                    RichText = true;
                    Text = string.sub(cfg.name, 1, 1);
                    TextSize = 22;
                    TextColor3 = themes.preset.accent;
                })

                do
                    local moved, start, start_pos = false, nil, nil
                    items[ "mobile_button" ].InputBegan:Connect(function(input)
                        if is_press(input) then
                            moved, start, start_pos = false, input.Position, items[ "mobile_button" ].Position
                        end
                    end)
                    library:connection(uis.InputChanged, function(input)
                        if start and is_move(input) then
                            local delta = input.Position - start
                            if delta.Magnitude > 6 then moved = true end
                            if moved then
                                items[ "mobile_button" ].Position = dim2(
                                    start_pos.X.Scale, start_pos.X.Offset + delta.X,
                                    start_pos.Y.Scale, start_pos.Y.Offset + delta.Y
                                )
                            end
                        end
                    end)
                    library:connection(uis.InputEnded, function(input)
                        if start and is_press(input) then
                            start = nil
                            if not moved then cfg.toggle_menu(not library[ "items" ].Enabled) end
                        end
                    end)
                end

                function cfg.set_mobile_button(bool)
                    items[ "mobile_button" ].Visible = bool
                end
            end 

            -- sidebar search: results replace the tab list while the box has text, click = open that
            -- tab, scroll the section to the element and flash its caption in the accent color
            if cfg.search then
                local result_buttons = {}

                local function clear_results()
                    for _, object in result_buttons do object:Destroy() end
                    table.clear(result_buttons)
                end

                local function go_to(entry)
                    local section = entry.section
                    local page = section.column and section.column.page
                    items[ "search" ].Text = ""
                    items[ "search" ]:ReleaseFocus()
                    if page and page.open_tab then page.open_tab() end

                    task.delay(0.1, function()
                        local root = entry.root
                        local scrolling = section.items and section.items[ "scrolling" ]
                        local elements = section.items and section.items[ "elements" ]
                        if not (root and root.Parent) then return end

                        if scrolling and scrolling:IsA("ScrollingFrame") and elements then
                            local offset = root.AbsolutePosition.Y - elements.AbsolutePosition.Y
                            scrolling.CanvasPosition = vec2(0, max(0, offset - 10))
                        end

                        local caption = root:IsA("TextLabel") and root or root:FindFirstChildWhichIsA("TextLabel", true)
                        if caption then
                            local original = caption.TextColor3
                            caption.TextColor3 = themes.preset.accent
                            task.delay(0.9, function()
                                if caption.Parent then library:tween(caption, {TextColor3 = original}, Enum.EasingStyle.Quad, 0.4) end
                            end)
                        end
                    end)
                end

                local function result_button(entry, order)
                    local section = entry.section
                    local page = section.column and section.column.page
                    local where = (page and page.tab_name and translate(page.tab_name) or "?") .. "  ›  " .. translate(section.name or "")

                    local button = library:create( "TextButton" , {
                        Parent = items[ "search_results" ];
                        Name = "\0";
                        Text = "";
                        AutoButtonColor = false;
                        LayoutOrder = order;
                        Size = dim2(1, 0, 0, 34);
                        BackgroundTransparency = 1;
                        BorderSizePixel = 0;
                        BackgroundColor3 = rgb(29, 29, 29);
                    })
                    library:create( "UICorner" , { Parent = button; CornerRadius = dim(0, 7) })
                    library:create( "UIPadding" , { Parent = button; PaddingLeft = dim(0, 8); PaddingRight = dim(0, 6) })

                    library:no_translate(library:create( "TextLabel" , {
                        Parent = button;
                        Name = "\0";
                        FontFace = fonts.font;
                        Text = translate(entry.text);
                        TextColor3 = rgb(245, 245, 245);
                        TextSize = 16;
                        TextXAlignment = Enum.TextXAlignment.Left;
                        TextTruncate = Enum.TextTruncate.AtEnd;
                        BackgroundTransparency = 1;
                        Position = dim2(0, 0, 0, 4);
                        Size = dim2(1, 0, 0, 14);
                    }))

                    library:no_translate(library:create( "TextLabel" , {
                        Parent = button;
                        Name = "\0";
                        FontFace = fonts.small;
                        Text = where;
                        TextColor3 = rgb(130, 130, 130);
                        TextSize = 14;
                        TextXAlignment = Enum.TextXAlignment.Left;
                        TextTruncate = Enum.TextTruncate.AtEnd;
                        BackgroundTransparency = 1;
                        Position = dim2(0, 0, 0, 19);
                        Size = dim2(1, 0, 0, 12);
                    }))

                    button.MouseEnter:Connect(function() library:tween(button, {BackgroundTransparency = 0}, Enum.EasingStyle.Quad, 0.15) end)
                    button.MouseLeave:Connect(function() library:tween(button, {BackgroundTransparency = 1}, Enum.EasingStyle.Quad, 0.15) end)
                    button.MouseButton1Click:Connect(function() go_to(entry) end)

                    insert(result_buttons, button)
                end

                local function run_search()
                    clear_results()
                    local query = string.lower(items[ "search" ].Text)

                    if query == "" then
                        items[ "search_results" ].Visible = false
                        items[ "button_holder" ].Visible = true
                        return
                    end

                    items[ "search_results" ].Visible = true
                    items[ "button_holder" ].Visible = false
                    items[ "search_results" ].CanvasPosition = vec2(0, 0)

                    local shown = 0
                    for _, entry in library.search_index do
                        local root = entry.root
                        if root and root.Parent then
                            local caption = string.lower(translate(entry.text))
                            if string.find(caption, query, 1, true) or string.find(string.lower(entry.text), query, 1, true) then
                                shown += 1
                                result_button(entry, shown)
                                if shown >= 50 then break end
                            end
                        end
                    end

                    if shown == 0 then
                        insert(result_buttons, library:create( "TextLabel" , {
                            Parent = items[ "search_results" ];
                            Name = "\0";
                            FontFace = fonts.small;
                            Text = "No results";
                            TextColor3 = rgb(72, 72, 73);
                            TextSize = 14;
                            TextXAlignment = Enum.TextXAlignment.Left;
                            BackgroundTransparency = 1;
                            Size = dim2(1, 0, 0, 20);
                        }))
                    end
                end

                items[ "search" ]:GetPropertyChangedSignal("Text"):Connect(run_search)
                library.language_callbacks[#library.language_callbacks + 1] = function()
                    items[ "search" ].PlaceholderText = translate(cfg.search_placeholder)
                end
            end

            function cfg.toggle_menu(bool) 
                -- WIP 
                -- if cfg.tween then 
                --     cfg.tween:Cancel()
                -- end 

                -- items[ "main" ].Size = dim2(items[ "main" ].Size.Scale.X, items[ "main" ].Size.Offset.X - 20, items[ "main" ].Size.Scale.Y, items[ "main" ].Size.Offset.Y - 20)
                -- library:tween(items[ "tab_holder" ], {Size = dim2(1, -196, 1, -81)}, Enum.EasingStyle.Quad, 0.4)
                -- cfg.tween = 
                
                library[ "items" ].Enabled = bool
            end 
                
            return setmetatable(cfg, library)
        end 

        function library:tab(properties)
            local cfg = {
                name = properties.name or properties.Name or "visuals"; 
                icon = properties.icon or properties.Icon or "http://www.roblox.com/asset/?id=6034767608";
                
                -- extra pages: tabs = {"Main", "Misc."} -> "Misc." becomes its own sidebar entry
                -- (header "Farm  ›  Misc.") - the top sub-tab bar was removed to match Hirimi
                tabs = properties.tabs or properties.Tabs or {"Main"};
                lucide = properties.lucide or properties.Lucide;
                parent_name = properties.parent_name;
                header = properties.header;
                pages = {}; -- data store for multi sections
                current_multi; 
                
                items = {};
            } 

            local items = cfg.items; do 
                items[ "tab_holder" ] = library:create( "Frame" , {
                    Parent = library.cache;
                    Name = "\0";
                    Visible = false;
                    BackgroundTransparency = 1;
                    Position = dim2(0, self.side_width, 0, 40);
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(1, -self.side_width - 20, 1, -85);
                    BorderSizePixel = 0;
                    BackgroundColor3 = rgb(255, 255, 255)
                });
                
                -- Tab buttons 
                    items[ "button" ] = library:create( "TextButton" , {
                        FontFace = fonts.font;
                        TextColor3 = rgb(255, 255, 255);
                        BorderColor3 = rgb(0, 0, 0);
                        Text = "";
                        Parent = self.items[ "button_holder" ];
                        AutoButtonColor = false;
                        BackgroundTransparency = 1;
                        Name = "\0";
                        Size = dim2(1, 0, 0, 28);
                        BorderSizePixel = 0;
                        TextSize = 16;
                        BackgroundColor3 = rgb(29, 29, 29)
                    });
                    
                    local sprite = lucide_of(cfg.lucide, cfg.icon)
                    items[ "icon" ] = library:create( "ImageLabel" , {
                        ImageColor3 = rgb(161, 161, 170);
                        BorderColor3 = rgb(0, 0, 0);
                        Parent = items[ "button" ];
                        AnchorPoint = vec2(0, 0.5);
                        Image = sprite and ("rbxassetid://" .. sprite[ 1 ]) or "";
                        ImageRectOffset = sprite and vec2(sprite[ 2 ], sprite[ 3 ]) or vec2(0, 0);
                        ImageRectSize = sprite and vec2(96, 96) or vec2(0, 0);
                        BackgroundTransparency = 1;
                        Position = dim2(0, 12, 0.5, 0);
                        Name = "\0";
                        Size = dim2(0, 16, 0, 16);
                        Visible = sprite ~= nil;
                        BorderSizePixel = 0;
                        BackgroundColor3 = rgb(255, 255, 255)
                    });

                    items[ "name" ] = library:create( "TextLabel" , {
                        FontFace = fonts.small;
                        TextColor3 = rgb(161, 161, 170);
                        BorderColor3 = rgb(0, 0, 0);
                        Text = cfg.name;
                        Parent = items[ "button" ];
                        Name = "\0";
                        Size = dim2(0, 0, 1, 0);
                        Position = dim2(0, sprite and 38 or 12, 0, 0);
                        BackgroundTransparency = 1;
                        TextXAlignment = Enum.TextXAlignment.Left;
                        BorderSizePixel = 0;
                        AutomaticSize = Enum.AutomaticSize.X;
                        TextSize = 16;
                        BackgroundColor3 = rgb(255, 255, 255)
                    });
                    
                    library:create( "UIPadding" , {
                        Parent = items[ "name" ];
                        PaddingRight = dim(0, 5);
                        PaddingLeft = dim(0, 5)
                    });
                    
                    library:create( "UICorner" , {
                        Parent = items[ "button" ];
                        CornerRadius = dim(0, 7)
                    });
                    
                    library:create( "UIStroke" , {
                        Color = rgb(23, 23, 29);
                        Parent = items[ "button" ];
                        Enabled = false;
                        ApplyStrokeMode = Enum.ApplyStrokeMode.Border
                    });
                -- 

                -- Header (same as Hirimi): no sub-tab buttons - the top bar just shows where you are
                -- ("Farm", or "Farm  ›  Misc." for extra pages, see the end of this function)
                    items[ "multi_section_button_holder" ] = library:create( "Frame" , {
                        Parent = library.cache;
                        BackgroundTransparency = 1;
                        Name = "\0";
                        Visible = false;
                        BorderColor3 = rgb(0, 0, 0);
                        Size = dim2(1, 0, 1, 0);
                        BorderSizePixel = 0;
                        BackgroundColor3 = rgb(255, 255, 255)
                    });
                    
                    library:create( "UIListLayout" , {
                        Parent = items[ "multi_section_button_holder" ];
                        Padding = dim(0, 6);
                        SortOrder = Enum.SortOrder.LayoutOrder;
                        FillDirection = Enum.FillDirection.Horizontal;
                        VerticalAlignment = Enum.VerticalAlignment.Center
                    });
                    
                    library:create( "UIPadding" , {
                        Parent = items[ "multi_section_button_holder" ];
                        PaddingRight = dim(0, 16);
                        PaddingLeft = dim(0, 16)
                    });

                    local function header_label(text, order, dim_text)
                        return library:create( "TextLabel" , {
                            FontFace = fonts.bold;
                            TextColor3 = dim_text and rgb(72, 72, 73) or rgb(255, 255, 255);
                            BorderColor3 = rgb(0, 0, 0);
                            Text = text;
                            Parent = items[ "multi_section_button_holder" ];
                            Name = "\0";
                            LayoutOrder = order;
                            Size = dim2(0, 0, 1, 0);
                            BackgroundTransparency = 1;
                            TextXAlignment = Enum.TextXAlignment.Left;
                            BorderSizePixel = 0;
                            AutomaticSize = Enum.AutomaticSize.X;
                            TextSize = 16;
                            BackgroundColor3 = rgb(255, 255, 255)
                        });
                    end

                    if cfg.parent_name then
                        items[ "header_parent" ] = header_label(cfg.parent_name, 1, true)
                        library:no_translate(header_label("›", 2, true))
                    end
                    items[ "header_title" ] = header_label(cfg.header or cfg.name, 3, false)

                    -- the one page of this tab
                    local data = {items = {}}
                    data.page = library:create( "Frame" , {
                        Parent = library.cache;
                        BackgroundTransparency = 1;
                        Name = "\0";
                        BorderColor3 = rgb(0, 0, 0);
                        Size = dim2(1, 0, 1, 0);
                        BorderSizePixel = 0;
                        Visible = false;
                        BackgroundColor3 = rgb(255, 255, 255)
                    });
                    data.items[ "tab" ] = data.page

                    library:create( "UIListLayout" , {
                        FillDirection = Enum.FillDirection.Vertical;
                        HorizontalFlex = Enum.UIFlexAlignment.Fill;
                        Parent = data.page;
                        Padding = dim(0, 7);
                        SortOrder = Enum.SortOrder.LayoutOrder;
                        VerticalFlex = Enum.UIFlexAlignment.Fill
                    });
                    
                    library:create( "UIPadding" , {
                        PaddingTop = dim(0, 7);
                        PaddingBottom = dim(0, 7);
                        Parent = data.page;
                        PaddingRight = dim(0, 7);
                        PaddingLeft = dim(0, 7)
                    });

                    data.parent = setmetatable(data, library):sub_tab({}).items[ "tab_parent" ]
                    data.tab_name = cfg.name

                    function data.open_page()
                        data.page.Visible = true
                        data.page.Parent = items[ "tab_holder" ]
                        cfg.current_multi = data
                    end

                    cfg.pages[1] = setmetatable(data, library)
                    data.open_page()
                --
            end 

            function cfg.open_tab() 
                local selected_tab = self.selected_tab
                
                if selected_tab then 
                    if selected_tab[ 4 ] ~= items[ "tab_holder" ] then 
                        self.items[ "global_fade" ].BackgroundTransparency = 0
                        
                        library:tween(self.items[ "global_fade" ], {BackgroundTransparency = 1}, Enum.EasingStyle.Quad, 0.4)
                        selected_tab[ 4 ].Size = dim2(1, -self.side_width - 20, 1, -85)
                    end

                    library:tween(selected_tab[ 1 ], {BackgroundTransparency = 1})
                    library:tween(selected_tab[ 2 ], {ImageColor3 = rgb(161, 161, 170)})
                    library:tween(selected_tab[ 3 ], {TextColor3 = rgb(161, 161, 170)})

                    selected_tab[ 4 ].Visible = false
                    selected_tab[ 4 ].Parent = library[ "cache" ]
                    selected_tab[ 5 ].Visible = false
                    selected_tab[ 5 ].Parent = library[ "cache" ]
                end

                library:tween(items[ "button" ], {BackgroundTransparency = 1})
                library:tween(items[ "icon" ], {ImageColor3 = rgb(255, 255, 255)})
                library:tween(items[ "name" ], {TextColor3 = rgb(255, 255, 255)})
                local window = self
                task.defer(function() if window.move_highlight then window.move_highlight(items[ "button" ]) end end)
                library:tween(items[ "tab_holder" ], {Size = dim2(1, -self.side_width, 1, -65)}, Enum.EasingStyle.Quad, 0.4)
                
                items[ "tab_holder" ].Visible = true 
                items[ "tab_holder" ].Parent = self.items[ "main" ]
                items[ "multi_section_button_holder" ].Visible = true 
                items[ "multi_section_button_holder" ].Parent = self.items[ "multi_holder" ]

                self.selected_tab = {
                    items[ "button" ];
                    items[ "icon" ];
                    items[ "name" ];
                    items[ "tab_holder" ];
                    items[ "multi_section_button_holder" ];
                }

                library:close_element()
            end

            items[ "button" ].MouseButton1Down:Connect(function()
                cfg.open_tab()
            end)
            items[ "button" ].MouseEnter:Connect(function()
                if self.selected_tab and self.selected_tab[ 1 ] == items[ "button" ] then return end
                items[ "button" ].BackgroundColor3 = themes.preset.accent
                library:tween(items[ "button" ], {BackgroundTransparency = 0.94})
                library:tween(items[ "name" ], {TextColor3 = rgb(255, 255, 255)})
                library:tween(items[ "icon" ], {ImageColor3 = rgb(255, 255, 255)})
            end)
            items[ "button" ].MouseLeave:Connect(function()
                if self.selected_tab and self.selected_tab[ 1 ] == items[ "button" ] then return end
                library:tween(items[ "button" ], {BackgroundTransparency = 1})
                library:tween(items[ "name" ], {TextColor3 = rgb(161, 161, 170)})
                library:tween(items[ "icon" ], {ImageColor3 = rgb(161, 161, 170)})
            end)

            -- page:open_tab() selects this tab from code
            cfg.pages[1].open_tab = cfg.open_tab
            
            if not self.selected_tab then 
                cfg.open_tab(true) 
            end

            -- extra pages -> their own sidebar tabs, created after this one so order/selection stay right
            if #cfg.tabs > 1 then
                for index = 2, #cfg.tabs do
                    local extra = self:tab({
                        name = cfg.tabs[index],
                        icon = cfg.icon,
                        parent_name = cfg.name,
                        tabs = { cfg.tabs[index] },
                    })
                    cfg.pages[index] = extra
                end
            end

            return unpack(cfg.pages)
        end

        function library:seperator(properties)
            local cfg = {items = {}, name = properties.Name or properties.name or "General"}

            local items = cfg.items do 
                -- category row: "Lobby ───" - caption + a hairline that fades out to the right
                items[ "row" ] = library:create( "Frame" , {
                    Parent = self.items[ "button_holder" ];
                    Name = "\0";
                    BackgroundTransparency = 1;
                    BorderSizePixel = 0;
                    Size = dim2(1, 0, 0, 0);
                    AutomaticSize = Enum.AutomaticSize.Y;
                });
                library:create( "UIPadding" , {
                    Parent = items[ "row" ];
                    PaddingLeft = dim(0, 12);
                    PaddingRight = dim(0, 8);
                    PaddingTop = dim(0, 10);
                    PaddingBottom = dim(0, 4)
                });
                library:create( "UIListLayout" , {
                    Parent = items[ "row" ];
                    FillDirection = Enum.FillDirection.Horizontal;
                    VerticalAlignment = Enum.VerticalAlignment.Center;
                    SortOrder = Enum.SortOrder.LayoutOrder;
                    Padding = dim(0, 8)
                });

                items[ "name" ] = library:create( "TextLabel" , {
                    FontFace = fonts.bold;
                    TextColor3 = rgb(72, 72, 73);
                    BorderColor3 = rgb(0, 0, 0);
                    Text = cfg.name;
                    Parent = items[ "row" ];
                    Name = "\0";
                    LayoutOrder = 1;
                    Size = dim2(0, 0, 0, 0);
                    BackgroundTransparency = 1;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    BorderSizePixel = 0; 
                    AutomaticSize = Enum.AutomaticSize.XY;
                    TextSize = 14;
                    BackgroundColor3 = rgb(255, 255, 255)
                });

                items[ "line" ] = library:create( "Frame" , {
                    Parent = items[ "row" ];
                    Name = "\0";
                    LayoutOrder = 2;
                    BorderSizePixel = 0;
                    Size = dim2(0, 0, 0, 1);
                    BackgroundColor3 = rgb(36, 36, 37)
                });
                library:create( "UIFlexItem" , { Parent = items[ "line" ]; FlexMode = Enum.UIFlexMode.Fill });
                library:create( "UIGradient" , {
                    Parent = items[ "line" ];
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 0),
                        NumberSequenceKeypoint.new(1, 1)
                    })
                });
            end;    

            return setmetatable(cfg, library)
        end 

        -- Miscellaneous 
            -- column({ scroll = true }) = scrolling column for auto-height sections (section({ auto = true }))
            function library:column(properties) 
                local cfg = {items = {}, size = properties.size or 1, scroll = properties.scroll or false, page = self}

                local items = cfg.items; do     
                    if cfg.scroll then
                        items[ "column" ] = library:create( "ScrollingFrame" , {
                            Parent = self[ "parent" ] or self.items["tab_parent"];
                            BackgroundTransparency = 1;
                            Name = "\0";
                            Active = true;
                            BorderSizePixel = 0;
                            Size = dim2(0, 0, cfg.size, 0);
                            CanvasSize = dim2(0, 0, 0, 0);
                            AutomaticCanvasSize = Enum.AutomaticSize.Y;
                            ScrollingDirection = Enum.ScrollingDirection.Y;
                            ScrollBarThickness = 2;
                            ScrollBarImageColor3 = rgb(44, 44, 46);
                            BackgroundColor3 = rgb(255, 255, 255)
                        });
                    else
                    items[ "column" ] = library:create( "Frame" , {
                        Parent = self[ "parent" ] or self.items["tab_parent"];
                        BackgroundTransparency = 1;
                        Name = "\0";
                        BorderColor3 = rgb(0, 0, 0);
                        Size = dim2(0, 0, cfg.size, 0);
                        BorderSizePixel = 0;
                        BackgroundColor3 = rgb(255, 255, 255)
                    });
                    end
                    
                    library:create( "UIPadding" , {
                        PaddingBottom = dim(0, 10);
                        Parent = items[ "column" ]
                    });
                    
                    library:create( "UIListLayout" , {
                        Parent = items[ "column" ];
                        HorizontalFlex = Enum.UIFlexAlignment.Fill;
                        Padding = dim(0, 10);
                        FillDirection = Enum.FillDirection.Vertical;
                        SortOrder = Enum.SortOrder.LayoutOrder
                    });
                end 

                return setmetatable(cfg, library)
            end 

            function library:sub_tab(properties) 
                local cfg = {items = {}, order = properties.order or 0; size = properties.size or 1}

                local items = cfg.items; do 
                    items[ "tab_parent" ] = library:create( "Frame" , {
                        Parent = self.items[ "tab" ];
                        BackgroundTransparency = 1;
                        Name = "\0";
                        Size = dim2(0,0,cfg.size,0);
                        BorderColor3 = rgb(0, 0, 0);
                        BorderSizePixel = 0;
                        Visible = true;
                        BackgroundColor3 = rgb(255, 255, 255)
                    });
                    
                    library:create( "UIListLayout" , {
                        FillDirection = Enum.FillDirection.Horizontal;
                        HorizontalFlex = Enum.UIFlexAlignment.Fill;
                        VerticalFlex = Enum.UIFlexAlignment.Fill;
                        Parent = items[ "tab_parent" ];
                        Padding = dim(0, 7);
                        SortOrder = Enum.SortOrder.LayoutOrder;
                    });
                end

                return setmetatable(cfg, library)
            end 
        --

        function library:section(properties)
            local cfg = {
                name = properties.name or properties.Name or "section"; 
                side = properties.side or properties.Side or "left";
                default = properties.default or properties.Default or false;
                size = properties.size or properties.Size or self.size or 0.5; 
                icon = properties.icon or properties.Icon or "http://www.roblox.com/asset/?id=6022668898";
                fading_toggle = properties.fading or properties.Fading or false;
                -- auto = box grows with its elements (no inner scroll) - put it in a column({ scroll = true })
                auto = properties.auto or properties.Auto or false;
                column = self;
                items = {};
            };
            
            local items = cfg.items; do 
                items[ "outline" ] = library:create( "Frame" , {
                    Name = "\0";
                    Parent = self.items[ "column" ];
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(0, 0, cfg.size, -3);
                    BorderSizePixel = 0;
                    BackgroundColor3 = rgb(25, 25, 29)
                });

                library:create( "UICorner" , {
                    Parent = items[ "outline" ];
                    CornerRadius = dim(0, 10)
                });
                
                items[ "inline" ] = library:create( "Frame" , {
                    Parent = items[ "outline" ];
                    Name = "\0";
                    Position = dim2(0, 1, 0, 1);
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(1, -2, 1, -2);
                    BorderSizePixel = 0;
                    BackgroundColor3 = rgb(22, 22, 24)
                });
                
                library:create( "UICorner" , {
                    Parent = items[ "inline" ];
                    CornerRadius = dim(0, 10)
                });
                
                items[ "scrolling" ] = library:create( "ScrollingFrame" , {
                    ScrollBarImageColor3 = rgb(44, 44, 46);
                    Active = true;
                    AutomaticCanvasSize = Enum.AutomaticSize.Y;
                    ScrollBarThickness = 2;
                    Parent = items[ "inline" ];
                    Name = "\0";
                    Size = dim2(1, 0, 1, -33);
                    BackgroundTransparency = 1;
                    Position = dim2(0, 0, 0, 28);
                    BackgroundColor3 = rgb(255, 255, 255);
                    BorderColor3 = rgb(0, 0, 0);
                    BorderSizePixel = 0;
                    CanvasSize = dim2(0, 0, 0, 0)
                });
                -- the box only scrolls when its content really is taller than the box; otherwise the
                -- wheel goes to the column/page (sections sized to fit never wobble a few pixels)
                local function scroll_when_needed()
                    local scrolling = items[ "scrolling" ]
                    scrolling.ScrollingEnabled = scrolling.AbsoluteCanvasSize.Y > scrolling.AbsoluteWindowSize.Y + 1
                end
                items[ "scrolling" ]:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(scroll_when_needed)
                items[ "scrolling" ]:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(scroll_when_needed)
                task.defer(scroll_when_needed)
                
                items[ "elements" ] = library:create( "Frame" , {
                    BorderColor3 = rgb(0, 0, 0);
                    Parent = items[ "scrolling" ];
                    Name = "\0";
                    BackgroundTransparency = 1;
                    Position = dim2(0, 10, 0, 10);
                    Size = dim2(1, -20, 0, 0);
                    BorderSizePixel = 0;
                    AutomaticSize = Enum.AutomaticSize.Y;
                    BackgroundColor3 = rgb(255, 255, 255)
                });
                
                library:create( "UIListLayout" , {
                    Parent = items[ "elements" ];
                    Padding = dim(0, 10);
                    SortOrder = Enum.SortOrder.LayoutOrder
                });
                
                library:create( "UIPadding" , {
                    PaddingBottom = dim(0, 15);
                    Parent = items[ "elements" ]
                });
                
                items[ "button" ] = library:create( "TextButton" , {
                    FontFace = fonts.font;
                    TextColor3 = rgb(255, 255, 255);
                    BorderColor3 = rgb(0, 0, 0);
                    Text = "";
                    AutoButtonColor = false;
                    Parent = items[ "outline" ];
                    Name = "\0";
                    Position = dim2(0, 1, 0, 1);
                    Size = dim2(1, -2, 0, 28);
                    BorderSizePixel = 0;
                    TextSize = 16;
                    BackgroundTransparency = 1;
                    BackgroundColor3 = rgb(19, 19, 21)
                });
                
                library:create( "UIStroke" , {
                    Color = rgb(23, 23, 29);
                    Parent = items[ "button" ];
                    Enabled = false;
                    ApplyStrokeMode = Enum.ApplyStrokeMode.Border
                });
                
                library:create( "UICorner" , {
                    Parent = items[ "button" ];
                    CornerRadius = dim(0, 7)
                });
                
                items[ "Icon" ] = library:create( "ImageLabel" , {
                    ImageColor3 = themes.preset.accent;
                    BorderColor3 = rgb(0, 0, 0);
                    Parent = items[ "button" ];
                    AnchorPoint = vec2(0, 0.5);
                    Image = cfg.icon;
                    BackgroundTransparency = 1;
                    Position = dim2(0, 9, 0.5, 0);
                    Name = "\0";
                    Size = dim2(0, 16, 0, 16);
                    Visible = false;
                    BorderSizePixel = 0;
                    BackgroundColor3 = rgb(255, 255, 255)
                }); library:apply_theme(items[ "Icon" ], "accent", "ImageColor3");
                
                items[ "section_title" ] = library:create( "TextLabel" , {
                    FontFace = fonts.bold;
                    TextColor3 = rgb(255, 255, 255);
                    BorderColor3 = rgb(0, 0, 0);
                    Text = cfg.name;
                    Parent = items[ "button" ];
                    Name = "\0";
                    Size = dim2(0, 0, 1, 0);
                    Position = dim2(0, 12, 0, 2);
                    BackgroundTransparency = 1;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    BorderSizePixel = 0;
                    AutomaticSize = Enum.AutomaticSize.X;
                    TextSize = 16;
                    BackgroundColor3 = rgb(255, 255, 255)
                });
                
                library:create( "Frame" , {
                    AnchorPoint = vec2(0, 1);
                    Parent = items[ "button" ];
                    Position = dim2(0, 0, 1, 0);
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(1, 0, 0, 1);
                    BorderSizePixel = 0;
                    BackgroundTransparency = 1;
                    BackgroundColor3 = rgb(36, 36, 37)
                });
                
                if cfg.fading_toggle then 
                    items[ "toggle" ] = library:create( "TextButton" , {
                        FontFace = fonts.small;
                        TextColor3 = rgb(0, 0, 0);
                        BorderColor3 = rgb(0, 0, 0);
                        AutoButtonColor = false;
                        Text = "";
                        AnchorPoint = vec2(1, 0.5);
                        Parent = items[ "button" ];
                        Name = "\0";
                        Position = dim2(1, -9, 0.5, 0);
                        Size = dim2(0, 36, 0, 18);
                        BorderSizePixel = 0;
                        TextSize = 14;
                        BackgroundColor3 = rgb(58, 58, 62)
                    });  library:apply_theme(items[ "toggle" ], "accent", "BackgroundColor3");
                    
                    library:create( "UICorner" , {
                        Parent = items[ "toggle" ];
                        CornerRadius = dim(0, 999)
                    });
                    
                    items[ "toggle_outline" ] = library:create( "Frame" , {
                        Parent = items[ "toggle" ];
                        Size = dim2(1, -2, 1, -2);
                        Name = "\0";
                        BorderMode = Enum.BorderMode.Inset;
                        BorderColor3 = rgb(0, 0, 0);
                        Position = dim2(0, 1, 0, 1);
                        BorderSizePixel = 0;
                        BackgroundColor3 = rgb(50, 50, 50)
                    });  library:apply_theme(items[ "toggle_outline" ], "accent", "BackgroundColor3");
                    
                    library:create( "UICorner" , {
                        Parent = items[ "toggle_outline" ];
                        CornerRadius = dim(0, 999)
                    });
                    
                    library:create( "UIGradient" , {
                        Color = rgbseq{rgbkey(0, rgb(211, 211, 211)), rgbkey(1, rgb(211, 211, 211))};
                        Parent = items[ "toggle_outline" ]
                    });
                    
                    items[ "toggle_circle" ] = library:create( "Frame" , {
                        Parent = items[ "toggle_outline" ];
                        Name = "\0";
                        Position = dim2(0, 2, 0, 2);
                        BorderColor3 = rgb(0, 0, 0);
                        Size = dim2(0, 12, 0, 12);
                        BorderSizePixel = 0;
                        BackgroundColor3 = rgb(86, 86, 88)
                    });
                    
                    library:create( "UICorner" , {
                        Parent = items[ "toggle_circle" ];
                        CornerRadius = dim(0, 999)
                    });
                    
                    library:create( "UICorner" , {
                        Parent = items[ "outline" ];
                        CornerRadius = dim(0, 7)
                    });
                
                    items[ "fade" ] = library:create( "Frame" , {
                        Parent = items[ "outline" ];
                        BackgroundTransparency = 0.800000011920929;
                        Name = "\0";
                        BorderColor3 = rgb(0, 0, 0);
                        Size = dim2(1, 0, 1, 0);
                        BorderSizePixel = 0;
                        BackgroundColor3 = rgb(0, 0, 0)
                    });
                    
                    library:create( "UICorner" , {
                        Parent = items[ "fade" ];
                        CornerRadius = dim(0, 7)
                    });
                end 
            end;

            if cfg.auto then
                items[ "outline" ].Size = dim2(1, 0, 0, 0)
                items[ "outline" ].AutomaticSize = Enum.AutomaticSize.Y
                items[ "inline" ].Size = dim2(1, -2, 0, 0)
                items[ "inline" ].AutomaticSize = Enum.AutomaticSize.Y

                library:create( "UIPadding" , {
                    Parent = items[ "outline" ];
                    PaddingBottom = dim(0, 1)
                });

                -- plain auto-sized holder instead of the fixed-height ScrollingFrame
                local holder = library:create( "Frame" , {
                    Parent = items[ "inline" ];
                    Name = "\0";
                    BackgroundTransparency = 1;
                    BorderSizePixel = 0;
                    Position = dim2(0, 0, 0, 28);
                    Size = dim2(1, 0, 0, 0);
                    AutomaticSize = Enum.AutomaticSize.Y;
                });
                items[ "elements" ].Parent = holder
                items[ "scrolling" ]:Destroy()
                items[ "scrolling" ] = holder
            end

            if cfg.fading_toggle then
                items[ "button" ].MouseButton1Click:Connect(function()
                    cfg.default = not cfg.default 
                    cfg.toggle_section(cfg.default) 
                end)

                function cfg.toggle_section(bool)
                    library:tween(items[ "toggle" ], {BackgroundColor3 = bool and themes.preset.accent or rgb(58, 58, 62)}, Enum.EasingStyle.Quad)
                    library:tween(items[ "toggle_outline" ], {BackgroundColor3 = bool and themes.preset.accent or rgb(50, 50, 50)}, Enum.EasingStyle.Quad)
                    library:tween(items[ "toggle_circle" ], {BackgroundColor3 = bool and rgb(255, 255, 255) or rgb(86, 86, 88), Position = bool and dim2(1, -14, 0, 2) or dim2(0, 2, 0, 2)}, Enum.EasingStyle.Quad)
                    library:tween(items[ "fade" ], {BackgroundTransparency = bool and 1 or 0.8}, Enum.EasingStyle.Quad)
                end 
            end 

            return setmetatable(cfg, library)
        end  

        function library:toggle(options) 
            local cfg = {
                enabled = options.enabled or nil,
                name = options.name or "Toggle",
                info = options.info or nil,
                flag = options.flag or library:next_flag(),
                
                -- "toggle" / "checkbox" (original picked one at random when not given)
                type = options.type and string.lower(options.type) or library.default_toggle_type or "toggle";

                default = options.default or false,
                folding = options.folding or false, 
                callback = options.callback or function() end,

                items = {};
                seperator = options.seperator or options.Seperator or false;
            }

            flags[cfg.flag] = cfg.default

            local items = cfg.items; do
                items[ "toggle" ] = library:create( "TextButton" , {
                    FontFace = fonts.small;
                    TextColor3 = rgb(0, 0, 0);
                    BorderColor3 = rgb(0, 0, 0);
                    Text = "";
                    Parent = self.items[ "elements" ];
                    Name = "\0";
                    BackgroundTransparency = 1;
                    Size = dim2(1, 0, 0, 0);
                    BorderSizePixel = 0;
                    AutomaticSize = Enum.AutomaticSize.Y;
                    TextSize = 14;
                    BackgroundColor3 = rgb(255, 255, 255)
                });
                
                items[ "name" ] = library:create( "TextLabel" , {
                    FontFace = fonts.font;
                    TextColor3 = rgb(245, 245, 245);
                    BorderColor3 = rgb(0, 0, 0);
                    Text = cfg.name;
                    Parent = items[ "toggle" ];
                    Name = "\0";
                    Size = dim2(1, 0, 0, 0);
                    BackgroundTransparency = 1;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    BorderSizePixel = 0;
                    AutomaticSize = Enum.AutomaticSize.XY;
                    TextSize = 16;
                    BackgroundColor3 = rgb(255, 255, 255)
                });

                if cfg.info then 
                    items[ "info" ] = library:create( "TextLabel" , {
                        FontFace = fonts.small;
                        TextColor3 = rgb(130, 130, 130);
                        BorderColor3 = rgb(0, 0, 0);
                        TextWrapped = true;
                        Text = cfg.info;
                        Parent = items[ "toggle" ];
                        Name = "\0";
                        Position = dim2(0, 5, 0, 22);
                        LineHeight = 1.15;
                        Size = dim2(1, -10, 0, 0);
                        BackgroundTransparency = 1;
                        TextXAlignment = Enum.TextXAlignment.Left;
                        BorderSizePixel = 0;
                        AutomaticSize = Enum.AutomaticSize.XY;
                        TextSize = 16;
                        BackgroundColor3 = rgb(255, 255, 255)
                    });
                end 
                
                library:create( "UIPadding" , {
                    Parent = items[ "name" ];
                    PaddingRight = dim(0, 5);
                    PaddingLeft = dim(0, 5)
                });
                
                items[ "right_components" ] = library:create( "Frame" , {
                    Parent = items[ "toggle" ];
                    Name = "\0";
                    Position = dim2(1, 0, 0, 0);
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(0, 0, 1, 0);
                    BorderSizePixel = 0;
                    BackgroundColor3 = rgb(255, 255, 255)
                });
                
                library:create( "UIListLayout" , {
                    FillDirection = Enum.FillDirection.Horizontal;
                    HorizontalAlignment = Enum.HorizontalAlignment.Right;
                    Parent = items[ "right_components" ];
                    Padding = dim(0, 9);
                    SortOrder = Enum.SortOrder.LayoutOrder
                });
                
                -- Toggle
                    if cfg.type == "checkbox" then 
                        items[ "toggle_button" ] = library:create( "TextButton" , {
                            FontFace = fonts.small;
                            TextColor3 = rgb(0, 0, 0);
                            BorderColor3 = rgb(0, 0, 0);
                            Text = "";
                            LayoutOrder = 2;
                            AutoButtonColor = false;
                            AnchorPoint = vec2(1, 0);
                            Parent = items[ "right_components" ];
                            Name = "\0";
                            Position = dim2(1, 0, 0, 0);
                            Size = dim2(0, 16, 0, 16);
                            BorderSizePixel = 0;
                            TextSize = 14;
                            BackgroundColor3 = rgb(67, 67, 68)
                        }); library:apply_theme(items[ "toggle_button" ], "accent", "BackgroundColor3");
                        
                        library:create( "UICorner" , {
                            Parent = items[ "toggle_button" ];
                            CornerRadius = dim(0, 4)
                        });
                        
                        items[ "outline" ] = library:create( "Frame" , {
                            Parent = items[ "toggle_button" ];
                            Size = dim2(1, -2, 1, -2);
                            Name = "\0";
                            BorderMode = Enum.BorderMode.Inset;
                            BorderColor3 = rgb(0, 0, 0);
                            Position = dim2(0, 1, 0, 1);
                            BorderSizePixel = 0;
                            BackgroundColor3 = rgb(22, 22, 24)
                        }); library:apply_theme(items[ "outline" ], "accent", "BackgroundColor3");
                        
                        items[ "tick" ] = library:create( "ImageLabel" , {
                            ImageTransparency = 1;
                            BorderColor3 = rgb(0, 0, 0);
                            Image = "rbxassetid://111862698467575";
                            BackgroundTransparency = 1;
                            Position = dim2(0, -1, 0, 0);
                            Parent = items[ "outline" ];
                            Size = dim2(1, 2, 1, 2);
                            BorderSizePixel = 0;
                            BackgroundColor3 = rgb(255, 255, 255);
                            ZIndex = 1;
                        });

                        library:create( "UICorner" , {
                            Parent = items[ "outline" ];
                            CornerRadius = dim(0, 4)
                        });
                        
                        library:create( "UIGradient" , {
                            Enabled = false;
                            Parent = items[ "outline" ];
                            Color = rgbseq{rgbkey(0, rgb(211, 211, 211)), rgbkey(1, rgb(211, 211, 211))}
                        });  
                    else 
                        items[ "toggle_button" ] = library:create( "TextButton" , {
                            FontFace = fonts.font;
                            TextColor3 = rgb(0, 0, 0);
                            BorderColor3 = rgb(0, 0, 0);
                            Text = "";
                            LayoutOrder = 2;
                            AnchorPoint = vec2(1, 0.5);
                            Parent = items[ "right_components" ];
                            Name = "\0";
                            Position = dim2(1, -9, 0.5, 0);
                            Size = dim2(0, 36, 0, 18);
                            BorderSizePixel = 0;
                            TextSize = 14;
                            BackgroundColor3 = themes.preset.accent
                        }); library:apply_theme(items[ "toggle_button" ], "accent", "BackgroundColor3");
                        
                        library:create( "UICorner" , {
                            Parent = items[ "toggle_button" ];
                            CornerRadius = dim(0, 999)
                        });
                        
                        items[ "inline" ] = library:create( "Frame" , {
                            Parent = items[ "toggle_button" ];
                            Size = dim2(1, -2, 1, -2);
                            Name = "\0";
                            BorderMode = Enum.BorderMode.Inset;
                            BorderColor3 = rgb(0, 0, 0);
                            Position = dim2(0, 1, 0, 1);
                            BorderSizePixel = 0;
                            BackgroundColor3 = themes.preset.accent
                        }); library:apply_theme(items[ "inline" ], "accent", "BackgroundColor3");
                        
                        library:create( "UICorner" , {
                            Parent = items[ "inline" ];
                            CornerRadius = dim(0, 999)
                        });
                        
                        library:create( "UIGradient" , {
                            Color = rgbseq{rgbkey(0, rgb(211, 211, 211)), rgbkey(1, rgb(211, 211, 211))};
                            Parent = items[ "inline" ]
                        });
                        
                        items[ "circle" ] = library:create( "Frame" , {
                            Parent = items[ "inline" ];
                            Name = "\0";
                            Position = dim2(1, -14, 0, 2);
                            BorderColor3 = rgb(0, 0, 0);
                            Size = dim2(0, 12, 0, 12);
                            BorderSizePixel = 0;
                            BackgroundColor3 = rgb(255, 255, 255)
                        });
                        
                        library:create( "UICorner" , {
                            Parent = items[ "circle" ];
                            CornerRadius = dim(0, 999)
                        });                        
                    end 
                --                
            end;
            
            function cfg.set(bool)
                if cfg.type == "checkbox" then 
                    library:tween(items[ "tick" ], {Rotation = bool and 0 or 45, ImageTransparency = bool and 0 or 1})
                    library:tween(items[ "toggle_button" ], {BackgroundColor3 = bool and themes.preset.accent or rgb(67, 67, 68)})
                    library:tween(items[ "outline" ], {BackgroundColor3 = bool and themes.preset.accent or rgb(22, 22, 24)})
                else
                    library:tween(items[ "toggle_button" ], {BackgroundColor3 = bool and themes.preset.accent or rgb(58, 58, 62)}, Enum.EasingStyle.Quad)
                    library:tween(items[ "inline" ], {BackgroundColor3 = bool and themes.preset.accent or rgb(50, 50, 50)}, Enum.EasingStyle.Quad)
                    library:tween(items[ "circle" ], {BackgroundColor3 = bool and rgb(255, 255, 255) or rgb(86, 86, 88), Position = bool and dim2(1, -14, 0, 2) or dim2(0, 2, 0, 2)}, Enum.EasingStyle.Quad)
                end

                cfg.callback(bool)

                if cfg.folding then 
                    elements.Visible = bool
                end

                flags[cfg.flag] = bool
            end 
            
            items[ "toggle" ].MouseButton1Click:Connect(function()
                cfg.enabled = not cfg.enabled 
                cfg.set(cfg.enabled)
            end)

            items[ "toggle_button" ].MouseButton1Click:Connect(function()
                cfg.enabled = not cfg.enabled 
                cfg.set(cfg.enabled)
            end)
            
            if cfg.seperator then -- ok bro my lua either sucks or this was a pain in the ass to make (simple if statement aswell 💔)
                library:create( "Frame" , {
                    AnchorPoint = vec2(0, 1);
                    Parent = self.items[ "elements" ];
                    Position = dim2(0, 0, 1, 0);
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(1, 1, 0, 1);
                    BorderSizePixel = 0;
                    BackgroundColor3 = rgb(36, 36, 37)
                });
            end

            -- clicking flips cfg.enabled - start it at the default (was nil, first click on a
            -- default-on toggle did nothing)
            cfg.enabled = cfg.default and true or false
            cfg.set(cfg.default)

            config_flags[cfg.flag] = function(value)
                cfg.enabled = value and true or false
                cfg.set(cfg.enabled)
            end

            library:searchable(self, cfg.name, items[ "toggle" ])
            return setmetatable(cfg, library)
        end 
        
        function library:slider(options) 
            local cfg = {
                name = options.name or nil,
                suffix = options.suffix or "",
                flag = options.flag or library:next_flag(),
                callback = options.callback or function() end, 
                info = options.info or nil; 

                -- value settings
                min = options.min or options.minimum or 0,
                max = options.max or options.maximum or 100,
                intervals = options.interval or options.decimal or 1,
                default = options.default or 10,
                value = options.default or 10, 
                seperator = (function() local v = options.seperator; if v == nil then v = options.Seperator end; if v == nil then v = true end; return v end)();

                dragging = false,
                items = {}
            } 

            flags[cfg.flag] = cfg.default

            local items = cfg.items; do
                items[ "slider_object" ] = library:create( "TextButton" , {
                    FontFace = fonts.small;
                    TextColor3 = rgb(0, 0, 0);
                    BorderColor3 = rgb(0, 0, 0);
                    Text = "";
                    Parent = self.items[ "elements" ];
                    Name = "\0";
                    BackgroundTransparency = 1;
                    Size = dim2(1, 0, 0, 0);
                    BorderSizePixel = 0;
                    AutomaticSize = Enum.AutomaticSize.Y;
                    TextSize = 14;
                    BackgroundColor3 = rgb(255, 255, 255)
                });
                
                items[ "name" ] = library:create( "TextLabel" , {
                    FontFace = fonts.font;
                    TextColor3 = rgb(245, 245, 245);
                    BorderColor3 = rgb(0, 0, 0);
                    Text = cfg.name;
                    Parent = items[ "slider_object" ];
                    Name = "\0";
                    Size = dim2(1, 0, 0, 0);
                    BackgroundTransparency = 1;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    BorderSizePixel = 0;
                    AutomaticSize = Enum.AutomaticSize.XY;
                    TextSize = 16;
                    BackgroundColor3 = rgb(255, 255, 255)
                });
                
                if cfg.info then 
                    items[ "info" ] = library:create( "TextLabel" , {
                        FontFace = fonts.small;
                        TextColor3 = rgb(130, 130, 130);
                        BorderColor3 = rgb(0, 0, 0);
                        TextWrapped = true;
                        Text = cfg.info;
                        Parent = items[ "slider_object" ];
                        Name = "\0";
                        Position = dim2(0, 5, 0, 42);
                        LineHeight = 1.15;
                        Size = dim2(1, -10, 0, 0);
                        BackgroundTransparency = 1;
                        TextXAlignment = Enum.TextXAlignment.Left;
                        BorderSizePixel = 0;
                        AutomaticSize = Enum.AutomaticSize.XY;
                        TextSize = 16;
                        BackgroundColor3 = rgb(255, 255, 255)
                    });
                end 

                library:create( "UIPadding" , {
                    Parent = items[ "name" ];
                    PaddingRight = dim(0, 5);
                    PaddingLeft = dim(0, 5)
                });
                
                items[ "right_components" ] = library:create( "Frame" , {
                    Parent = items[ "slider_object" ];
                    Name = "\0";
                    BackgroundTransparency = 1;
                    Position = dim2(0, 4, 0, 23);
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(1, 0, 0, 12);
                    BorderSizePixel = 0;
                    BackgroundColor3 = rgb(255, 255, 255)
                });
                
                library:create( "UIListLayout" , {
                    Parent = items[ "right_components" ];
                    Padding = dim(0, 7);
                    SortOrder = Enum.SortOrder.LayoutOrder;
                    FillDirection = Enum.FillDirection.Horizontal
                });
                
                items[ "slider" ] = library:create( "TextButton" , {
                    FontFace = fonts.small;
                    TextColor3 = rgb(0, 0, 0);
                    BorderColor3 = rgb(0, 0, 0);
                    Text = "";
                    AutoButtonColor = false;
                    AnchorPoint = vec2(1, 0);
                    Parent = items[ "right_components" ];
                    Name = "\0";
                    Position = dim2(1, 0, 0, 0);
                    Size = dim2(1, -4, 0, 4);
                    BorderSizePixel = 0;
                    TextSize = 14;
                    BackgroundColor3 = rgb(33, 33, 35)
                });
                
                library:create( "UICorner" , {
                    Parent = items[ "slider" ];
                    CornerRadius = dim(0, 999)
                });
                
                items[ "fill" ] = library:create( "Frame" , {
                    Name = "\0";
                    Parent = items[ "slider" ];
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(0.5, 0, 0, 4);
                    BorderSizePixel = 0;
                    BackgroundColor3 = themes.preset.accent
                });  library:apply_theme(items[ "fill" ], "accent", "BackgroundColor3");
                
                library:create( "UICorner" , {
                    Parent = items[ "fill" ];
                    CornerRadius = dim(0, 999)
                });
                
                items[ "circle" ] = library:create( "Frame" , {
                    AnchorPoint = vec2(0.5, 0.5);
                    Parent = items[ "fill" ];
                    Name = "\0";
                    Position = dim2(1, 0, 0.5, 0);
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(0, 12, 0, 12);
                    BorderSizePixel = 0;
                    BackgroundColor3 = rgb(244, 244, 244)
                });
                
                library:create( "UICorner" , {
                    Parent = items[ "circle" ];
                    CornerRadius = dim(0, 999)
                });
                
                library:create( "UIPadding" , {
                    Parent = items[ "right_components" ];
                    PaddingTop = dim(0, 4)
                });
                
                -- value is a TextBox: click it and type a number (the suffix is hidden while typing)
                items[ "value" ] = library:create( "TextBox" , {
                    FontFace = fonts.font;
                    TextColor3 = rgb(72, 72, 73);
                    BorderColor3 = rgb(0, 0, 0);
                    Text = "";
                    PlaceholderText = "";
                    ClearTextOnFocus = false;
                    Parent = items[ "slider_object" ];
                    Name = "\0";
                    AnchorPoint = vec2(1, 0);
                    Size = dim2(0, 0, 0, 0);
                    Position = dim2(1, 6, 0, 0);
                    BackgroundTransparency = 1;
                    TextXAlignment = Enum.TextXAlignment.Right;
                    BorderSizePixel = 0;
                    AutomaticSize = Enum.AutomaticSize.XY;
                    TextSize = 16;
                    BackgroundColor3 = rgb(255, 255, 255)
                });
                
                library:create( "UIPadding" , {
                    Parent = items[ "value" ];
                    PaddingRight = dim(0, 5);
                    PaddingLeft = dim(0, 5)
                });                
            end 

            function cfg.set(value)
                cfg.value = clamp(library:round(value, cfg.intervals), cfg.min, cfg.max)

                library:tween(items[ "fill" ], {Size = dim2((cfg.value - cfg.min) / (cfg.max - cfg.min), cfg.value == cfg.min and 0 or -4, 0, 2)}, Enum.EasingStyle.Linear, 0.05)
                -- while the box is being typed in, leave the text alone (no suffix, no overwrite)
                if not items[ "value" ]:IsFocused() then
                    items[ "value" ].Text = tostring(cfg.value) .. cfg.suffix
                end

                flags[cfg.flag] = cfg.value
                cfg.callback(flags[cfg.flag])
            end

            local function set_from_x(x)
                local size_x = clamp((x - items[ "slider" ].AbsolutePosition.X) / items[ "slider" ].AbsoluteSize.X, 0, 1)
                cfg.set(((cfg.max - cfg.min) * size_x) + cfg.min)
            end

            -- the 4px track is hard to hit (worse on touch) - grab from the whole row under the title
            items[ "right_components" ].Active = true
            items[ "right_components" ].InputBegan:Connect(function(input)
                if is_press(input) then
                    cfg.dragging = true
                    set_from_x(input.Position.X)
                    library:tween(items[ "value" ], {TextColor3 = rgb(255, 255, 255)}, Enum.EasingStyle.Quad, 0.2)
                end
            end)

            items[ "slider" ].MouseButton1Down:Connect(function(x)
                cfg.dragging = true
                set_from_x(x)
                library:tween(items[ "value" ], {TextColor3 = rgb(255, 255, 255)}, Enum.EasingStyle.Quad, 0.2)
            end)

            library:connection(uis.InputChanged, function(input)
                if cfg.dragging and is_move(input) then 
                    set_from_x(input.Position.X)
                end
            end)

            -- typed value: show the bare number while editing, Enter / click away = apply (clamped +
            -- rounded to the interval by cfg.set), anything that is not a number = keep the old value
            items[ "value" ].Focused:Connect(function()
                items[ "value" ].Text = tostring(cfg.value)
                items[ "value" ].CursorPosition = #items[ "value" ].Text + 1
                items[ "value" ].SelectionStart = 1
                library:tween(items[ "value" ], {TextColor3 = rgb(255, 255, 255)}, Enum.EasingStyle.Quad, 0.2)
            end)

            items[ "value" ].FocusLost:Connect(function()
                local number = tonumber((items[ "value" ].Text:gsub(",", "."):match("%-?%d+%.?%d*")))
                library:tween(items[ "value" ], {TextColor3 = rgb(72, 72, 73)}, Enum.EasingStyle.Quad, 0.2)
                if number then
                    cfg.set(number)
                else
                    items[ "value" ].Text = tostring(cfg.value) .. cfg.suffix
                end
            end)

            library:connection(uis.InputEnded, function(input)
                if cfg.dragging and is_press(input) then
                    cfg.dragging = false
                    library:tween(items[ "value" ], {TextColor3 = rgb(72, 72, 73)}, Enum.EasingStyle.Quad, 0.2) 
                end 
            end)

            if cfg.seperator then 
                library:create( "Frame" , {
                    AnchorPoint = vec2(0, 1);
                    Parent = self.items[ "elements" ];
                    Position = dim2(0, 0, 1, 0);
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(1, 1, 0, 1);
                    BorderSizePixel = 0;
                    BackgroundColor3 = rgb(36, 36, 37)
                });
            end 

            cfg.set(cfg.default)
            config_flags[cfg.flag] = cfg.set

            library:searchable(self, cfg.name, items[ "slider_object" ])
            return setmetatable(cfg, library)
        end 

        function library:dropdown(options)
            local cfg = {
                name = options.name or nil;
                info = options.info or nil;
                flag = options.flag or library:next_flag();
                options = options.items or options.options or {""};
                callback = options.callback or function() end;
                multi = options.multi or false;
                scrolling = options.scrolling or false;
                -- search box on top of the list (options.search = false hides it)
                search = options.search ~= false;
                max_height = options.max_height or 170;

                width = options.width or 130;

                -- Ignore these
                open = false;
                option_instances = {};
                multi_items = {};
                ignore = options.ignore or false;
                items = {};
                seperator = (function() local v = options.seperator; if v == nil then v = options.Seperator end; if v == nil then v = true end; return v end)();
            }

            local option_height = 18
            local option_gap = 2
            local search_height = cfg.search and 24 or 0

            if options.default ~= nil then
                cfg.default = options.default
            elseif cfg.multi then
                cfg.default = {}
            else
                cfg.default = cfg.options[1]
            end
            flags[cfg.flag] = cfg.default

            local items = cfg.items; do
                -- Element
                    items[ "dropdown_object" ] = library:create( "TextButton" , {
                        FontFace = fonts.small;
                        TextColor3 = rgb(0, 0, 0);
                        BorderColor3 = rgb(0, 0, 0);
                        Text = "";
                        Parent = self.items[ "elements" ];
                        Name = "\0";
                        BackgroundTransparency = 1;
                        Size = dim2(1, 0, 0, 0);
                        BorderSizePixel = 0;
                        AutomaticSize = Enum.AutomaticSize.Y;
                        TextSize = 14;
                        BackgroundColor3 = rgb(255, 255, 255)
                    });

                    items[ "name" ] = library:create( "TextLabel" , {
                        FontFace = fonts.font;
                        TextColor3 = rgb(245, 245, 245);
                        BorderColor3 = rgb(0, 0, 0);
                        Text = cfg.name or "Dropdown";
                        Parent = items[ "dropdown_object" ];
                        Name = "\0";
                        Size = dim2(1, -(cfg.width + 8), 0, 0);
                        BackgroundTransparency = 1;
                        TextXAlignment = Enum.TextXAlignment.Left;
                        TextTruncate = Enum.TextTruncate.AtEnd;
                        BorderSizePixel = 0;
                        AutomaticSize = Enum.AutomaticSize.Y;
                        TextSize = 16;
                        BackgroundColor3 = rgb(255, 255, 255)
                    });

                    if cfg.info then
                        items[ "info" ] = library:create( "TextLabel" , {
                            FontFace = fonts.small;
                            TextColor3 = rgb(130, 130, 130);
                            BorderColor3 = rgb(0, 0, 0);
                            TextWrapped = true;
                            Text = cfg.info;
                            Parent = items[ "dropdown_object" ];
                            Name = "\0";
                            Position = dim2(0, 5, 0, 22);
                            LineHeight = 1.15;
                            Size = dim2(1, -10, 0, 0);
                            BackgroundTransparency = 1;
                            TextXAlignment = Enum.TextXAlignment.Left;
                            BorderSizePixel = 0;
                            AutomaticSize = Enum.AutomaticSize.XY;
                            TextSize = 16;
                            BackgroundColor3 = rgb(255, 255, 255)
                        });
                    end

                    library:create( "UIPadding" , {
                        Parent = items[ "name" ];
                        PaddingRight = dim(0, 5);
                        PaddingLeft = dim(0, 5)
                    });

                    items[ "right_components" ] = library:create( "Frame" , {
                        Parent = items[ "dropdown_object" ];
                        Name = "\0";
                        Position = dim2(1, 0, 0, 0);
                        BorderColor3 = rgb(0, 0, 0);
                        Size = dim2(0, 0, 1, 0);
                        BorderSizePixel = 0;
                        BackgroundColor3 = rgb(255, 255, 255)
                    });

                    library:create( "UIListLayout" , {
                        FillDirection = Enum.FillDirection.Horizontal;
                        HorizontalAlignment = Enum.HorizontalAlignment.Right;
                        Parent = items[ "right_components" ];
                        Padding = dim(0, 7);
                        SortOrder = Enum.SortOrder.LayoutOrder
                    });

                    items[ "dropdown" ] = library:create( "TextButton" , {
                        FontFace = fonts.small;
                        TextColor3 = rgb(0, 0, 0);
                        BorderColor3 = rgb(0, 0, 0);
                        Text = "";
                        AutoButtonColor = false;
                        AnchorPoint = vec2(1, 0);
                        Parent = items[ "right_components" ];
                        Name = "\0";
                        Position = dim2(1, 0, 0, 0);
                        Size = dim2(0, cfg.width, 0, 18);
                        BorderSizePixel = 0;
                        TextSize = 14;
                        BackgroundColor3 = rgb(33, 33, 35)
                    });

                    library:create( "UICorner" , {
                        Parent = items[ "dropdown" ];
                        CornerRadius = dim(0, 4)
                    });

                    items[ "dropdown_stroke" ] = library:create( "UIStroke" , {
                        Parent = items[ "dropdown" ];
                        Color = themes.preset.accent;
                        Transparency = 1;
                        ApplyStrokeMode = Enum.ApplyStrokeMode.Border
                    });

                    items[ "sub_text" ] = library:no_translate(library:create( "TextLabel" , {
                        FontFace = fonts.small;
                        TextColor3 = rgb(86, 86, 87);
                        BorderColor3 = rgb(0, 0, 0);
                        Text = "";
                        Parent = items[ "dropdown" ];
                        Name = "\0";
                        Size = dim2(1, -16, 1, 0);
                        BorderSizePixel = 0;
                        BackgroundTransparency = 1;
                        TextXAlignment = Enum.TextXAlignment.Left;
                        TextTruncate = Enum.TextTruncate.AtEnd;
                        TextSize = 14;
                        BackgroundColor3 = rgb(255, 255, 255)
                    }));

                    library:create( "UIPadding" , {
                        Parent = items[ "sub_text" ];
                        PaddingRight = dim(0, 5);
                        PaddingLeft = dim(0, 5)
                    });

                    items[ "indicator" ] = library:create( "ImageLabel" , {
                        ImageColor3 = rgb(86, 86, 87);
                        BorderColor3 = rgb(0, 0, 0);
                        Parent = items[ "dropdown" ];
                        AnchorPoint = vec2(1, 0.5);
                        Image = "rbxassetid://101025591575185";
                        BackgroundTransparency = 1;
                        Position = dim2(1, -5, 0.5, 0);
                        Name = "\0";
                        Size = dim2(0, 12, 0, 12);
                        BorderSizePixel = 0;
                        BackgroundColor3 = rgb(255, 255, 255)
                    });
                --

                -- Element Holder (popup, lives in the root gui so the section's clipping does not cut it)
                    items[ "dropdown_holder" ] = library:create( "Frame" , {
                        BorderColor3 = rgb(0, 0, 0);
                        Parent = library[ "items" ];
                        Name = "\0";
                        Visible = false;
                        BackgroundTransparency = 1;
                        Size = dim2(0, 0, 0, 0);
                        BorderSizePixel = 0;
                        BackgroundColor3 = rgb(0, 0, 0);
                        ZIndex = 10;
                    });

                    items[ "holder_scale" ] = library:create( "UIScale" , {
                        Parent = items[ "dropdown_holder" ];
                        Scale = 1;
                    });

                    items[ "outline" ] = library:create( "Frame" , {
                        Parent = items[ "dropdown_holder" ];
                        Size = dim2(1, 0, 1, 0);
                        ClipsDescendants = true;
                        BorderColor3 = rgb(0, 0, 0);
                        BorderSizePixel = 0;
                        BackgroundColor3 = rgb(33, 33, 35);
                        ZIndex = 10;
                    });

                    library:create( "UICorner" , {
                        Parent = items[ "outline" ];
                        CornerRadius = dim(0, 4)
                    });

                    library:create( "UIStroke" , {
                        Parent = items[ "outline" ];
                        Color = rgb(23, 23, 29);
                        ApplyStrokeMode = Enum.ApplyStrokeMode.Border
                    });

                    if cfg.search then
                        items[ "search" ] = library:create( "TextBox" , {
                            Parent = items[ "outline" ];
                            Name = "\0";
                            FontFace = fonts.small;
                            Text = "";
                            PlaceholderText = translate("Search...");
                            PlaceholderColor3 = rgb(86, 86, 87);
                            TextColor3 = rgb(245, 245, 245);
                            TextSize = 14;
                            TextXAlignment = Enum.TextXAlignment.Left;
                            TextTruncate = Enum.TextTruncate.AtEnd;
                            ClearTextOnFocus = false;
                            Position = dim2(0, 4, 0, 4);
                            Size = dim2(1, -8, 0, search_height - 6);
                            BorderSizePixel = 0;
                            BackgroundColor3 = rgb(22, 22, 24);
                            ZIndex = 11;
                        });

                        library:create( "UICorner" , {
                            Parent = items[ "search" ];
                            CornerRadius = dim(0, 3)
                        });

                        library:create( "UIPadding" , {
                            Parent = items[ "search" ];
                            PaddingLeft = dim(0, 22);
                            PaddingRight = dim(0, 5)
                        });

                        library:create( "ImageLabel" , {
                            Parent = items[ "search" ];
                            Name = "\0";
                            Image = "rbxassetid://6031154871";
                            ImageColor3 = rgb(86, 86, 87);
                            BackgroundTransparency = 1;
                            AnchorPoint = vec2(0, 0.5);
                            Position = dim2(0, -17, 0.5, 0);
                            Size = dim2(0, 12, 0, 12);
                            ZIndex = 11;
                        });
                    end

                    items[ "list" ] = library:create( "ScrollingFrame" , {
                        Parent = items[ "outline" ];
                        Name = "\0";
                        Active = true;
                        BackgroundTransparency = 1;
                        BorderSizePixel = 0;
                        Position = dim2(0, 0, 0, search_height);
                        Size = dim2(1, 0, 1, -search_height);
                        CanvasSize = dim2(0, 0, 0, 0);
                        AutomaticCanvasSize = Enum.AutomaticSize.Y;
                        ScrollBarThickness = 2;
                        ScrollBarImageColor3 = rgb(44, 44, 46);
                        ScrollingDirection = Enum.ScrollingDirection.Y;
                        ZIndex = 10;
                    });

                    library:create( "UIPadding" , {
                        PaddingBottom = dim(0, 4);
                        PaddingTop = dim(0, 3);
                        PaddingLeft = dim(0, 3);
                        PaddingRight = dim(0, 4);
                        Parent = items[ "list" ]
                    });

                    library:create( "UIListLayout" , {
                        Parent = items[ "list" ];
                        Padding = dim(0, option_gap);
                        SortOrder = Enum.SortOrder.LayoutOrder
                    });

                    items[ "empty" ] = library:create( "TextLabel" , {
                        Parent = items[ "list" ];
                        Name = "\0";
                        FontFace = fonts.small;
                        Text = "No results";
                        TextColor3 = rgb(72, 72, 73);
                        TextSize = 14;
                        TextXAlignment = Enum.TextXAlignment.Left;
                        BackgroundTransparency = 1;
                        Size = dim2(1, 0, 0, option_height);
                        LayoutOrder = 1e6;
                        Visible = false;
                        ZIndex = 10;
                    });

                    library:create( "UIPadding" , {
                        Parent = items[ "empty" ];
                        PaddingLeft = dim(0, 5)
                    });
                --
            end

            -- option value per button: picks/flags/callbacks use the value, never the shown Text
            local option_value = setmetatable({}, { __mode = "k" })
            local function value_of(button)
                local value = option_value[button]
                if value == nil then return button.Text end
                return value
            end
            -- a saved/passed value matches an option as-is or as Roblox once translated it
            local function same(option, value)
                if option == value then return true end
                if type(option) ~= "string" or type(value) ~= "string" then return false end
                local names = roblox_names(option)
                return (names ~= nil and names[value] == true) or roblox_translate(option) == value
            end

            function cfg.render_option(text)
                local button = library:no_translate(library:create( "TextButton" , {
                    FontFace = fonts.small;
                    TextColor3 = rgb(72, 72, 73);
                    BorderColor3 = rgb(0, 0, 0);
                    Text = tostring(text);
                    Parent = items[ "list" ];
                    Name = "\0";
                    AutoButtonColor = false;
                    Size = dim2(1, 0, 0, option_height);
                    BackgroundTransparency = 1;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    TextTruncate = Enum.TextTruncate.AtEnd;
                    BorderSizePixel = 0;
                    TextSize = 14;
                    BackgroundColor3 = rgb(22, 22, 24);
                    ZIndex = 10;
                })); library:apply_theme(button, "accent", "TextColor3");

                library:create( "UICorner" , {
                    Parent = button;
                    CornerRadius = dim(0, 3)
                });

                library:create( "UIPadding" , {
                    Parent = button;
                    PaddingRight = dim(0, 5);
                    PaddingLeft = dim(0, 5)
                });

                button.MouseEnter:Connect(function()
                    library:tween(button, {BackgroundTransparency = 0}, Enum.EasingStyle.Quad, 0.15)
                end)
                button.MouseLeave:Connect(function()
                    library:tween(button, {BackgroundTransparency = 1}, Enum.EasingStyle.Quad, 0.15)
                end)

                option_value[button] = tostring(text)
                return button
            end

            -- selected = accent, rest dim (no callback - used after refresh / by set)
            local function is_selected(text)
                local value = flags[cfg.flag]
                if type(value) == "table" then return find(value, text) ~= nil end
                return value == text
            end

            local function paint()
                for _, option in cfg.option_instances do
                    option.TextColor3 = is_selected(value_of(option)) and themes.preset.accent or theme_color(rgb(72, 72, 73))
                end
            end

            -- filter by the search text, then size the popup to the visible rows (capped at max_height)
            local function content_height()
                local query = items[ "search" ] and string.lower(items[ "search" ].Text) or ""
                local shown = 0

                for _, option in cfg.option_instances do
                    local visible = query == "" or string.find(string.lower(option.Text), query, 1, true) ~= nil
                    option.Visible = visible
                    if visible then shown += 1 end
                end

                items[ "empty" ].Visible = shown == 0
                local rows = max(shown, 1)
                return search_height + min(rows * (option_height + option_gap) + 7, cfg.max_height)
            end

            local follow = nil

            local function place()
                local window_scale = library.current_scale or 1
                items[ "holder_scale" ].Scale = window_scale
                items[ "dropdown_holder" ].Position = library:below(items[ "dropdown" ], 3)
            end

            function cfg.set_visible(bool)
                if follow then follow:Disconnect() follow = nil end

                if bool then
                    if items[ "search" ] then
                        items[ "search" ].Text = ""
                        items[ "search" ].PlaceholderText = translate("Search...")
                    end
                    place()

                    local window_scale = library.current_scale or 1
                    local width = max(items[ "dropdown" ].AbsoluteSize.X / window_scale, 120)
                    items[ "dropdown_holder" ].Visible = true
                    items[ "dropdown_holder" ].Size = dim_offset(width, 0)
                    library:tween(items[ "dropdown_holder" ], {Size = dim_offset(width, content_height())}, Enum.EasingStyle.Quad, 0.2)
                    library:tween(items[ "dropdown_stroke" ], {Transparency = 0.4}, Enum.EasingStyle.Quad, 0.2)
                    library:tween(items[ "indicator" ], {Rotation = 180}, Enum.EasingStyle.Quad, 0.2)

                    -- follow the element while open (section scrolling / window dragging)
                    follow = run.RenderStepped:Connect(function()
                        if not items[ "dropdown" ].Parent then return end
                        place()
                    end)
                else
                    library:tween(items[ "dropdown_holder" ], {Size = dim_offset(items[ "dropdown_holder" ].Size.X.Offset, 0)}, Enum.EasingStyle.Quad, 0.15)
                    library:tween(items[ "dropdown_stroke" ], {Transparency = 1}, Enum.EasingStyle.Quad, 0.2)
                    library:tween(items[ "indicator" ], {Rotation = 0}, Enum.EasingStyle.Quad, 0.2)
                    task.delay(0.16, function()
                        if not cfg.open then items[ "dropdown_holder" ].Visible = false end
                    end)
                    if items[ "search" ] and items[ "search" ]:IsFocused() then items[ "search" ]:ReleaseFocus() end
                end

                -- opening closes whatever popup was open; closing just clears ourselves
                -- (close_element(nil) here would call back into set_visible(false) forever)
                if bool then
                    if not (self.sanity and library.current_open == self) then
                        library:close_element(cfg)
                    end
                elseif library.current_open == cfg then
                    library.current_open = nil
                end
            end

            function cfg.set(value)
                local selected = {}
                local isTable = type(value) == "table"

                local names = {}
                for _, option in cfg.option_instances do insert(names, value_of(option)) end
                for _, wanted in (isTable and value or { value }) do
                    local hit = nil
                    for _, option_name in names do
                        if same(option_name, wanted) then hit = option_name break end
                    end
                    if hit == nil then hit = guess_option(names, wanted) end
                    if hit ~= nil and not find(selected, hit) then insert(selected, hit) end
                end
                -- option order, like the list
                table.sort(selected, function(a, b) return (find(names, a) or 0) < (find(names, b) or 0) end)

                if cfg.multi then cfg.multi_items = selected end

                -- nothing picked -> "..." (empty box looked broken)
                local shown = isTable and concat(selected, ", ") or selected[1] or ""
                items[ "sub_text" ].Text = shown ~= "" and shown or "..."
                flags[cfg.flag] = isTable and selected or selected[1]
                paint()

                cfg.callback(flags[cfg.flag])
            end

            function cfg.get()
                return flags[cfg.flag]
            end

            -- refresh_options(list [, value]) - keeps the current selection when it is still in the list
            function cfg.refresh_options(list, value)
                for _, option in cfg.option_instances do
                    option:Destroy()
                end

                cfg.option_instances = {}
                cfg.options = list

                for index, option in list do
                    local button = cfg.render_option(option)
                    button.LayoutOrder = index
                    insert(cfg.option_instances, button)

                    button.MouseButton1Click:Connect(function()
                        if cfg.multi then
                            local current = type(flags[cfg.flag]) == "table" and table.clone(flags[cfg.flag]) or {}
                            local selected_index = find(current, value_of(button))

                            if selected_index then
                                remove(current, selected_index)
                            else
                                insert(current, value_of(button))
                            end

                            cfg.set(current)
                        else
                            cfg.open = false
                            cfg.set_visible(false)

                            cfg.set(value_of(button))
                        end
                    end)
                end

                if value ~= nil then
                    cfg.set(value)
                else
                    paint()
                    if cfg.open then
                        items[ "dropdown_holder" ].Size = dim_offset(items[ "dropdown_holder" ].Size.X.Offset, content_height())
                    end
                end
            end
            cfg.refresh = cfg.refresh_options

            if items[ "search" ] then
                items[ "search" ]:GetPropertyChangedSignal("Text"):Connect(function()
                    if not cfg.open then return end
                    items[ "dropdown_holder" ].Size = dim_offset(items[ "dropdown_holder" ].Size.X.Offset, content_height())
                    items[ "list" ].CanvasPosition = vec2(0, 0)
                end)

                -- Enter = pick the first match (single select)
                items[ "search" ].FocusLost:Connect(function(enter)
                    if not (enter and cfg.open and not cfg.multi) then return end
                    for _, option in cfg.option_instances do
                        if option.Visible then
                            cfg.open = false
                            cfg.set_visible(false)
                            cfg.set(value_of(option))
                            return
                        end
                    end
                end)
            end

            items[ "dropdown" ].MouseButton1Click:Connect(function()
                cfg.open = not cfg.open

                cfg.set_visible(cfg.open)
            end)

            items[ "dropdown" ].MouseEnter:Connect(function()
                if not cfg.open then library:tween(items[ "dropdown_stroke" ], {Transparency = 0.75}, Enum.EasingStyle.Quad, 0.15) end
            end)
            items[ "dropdown" ].MouseLeave:Connect(function()
                if not cfg.open then library:tween(items[ "dropdown_stroke" ], {Transparency = 1}, Enum.EasingStyle.Quad, 0.15) end
            end)

            if cfg.seperator then
                library:create( "Frame" , {
                    AnchorPoint = vec2(0, 1);
                    Parent = self.items[ "elements" ];
                    Position = dim2(0, 0, 1, 0);
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(1, 1, 0, 1);
                    BorderSizePixel = 0;
                    BackgroundColor3 = rgb(36, 36, 37)
                });
            end

            config_flags[cfg.flag] = cfg.set

            cfg.refresh_options(cfg.options)
            cfg.set(cfg.default)

            library:searchable(self, cfg.name, items[ "dropdown_object" ])
            return setmetatable(cfg, library)
        end

        -- paragraph({ title, desc, color }) - card with a colored bar on the left, title + wrapped text
        -- (status cards / how-to guides). set_title / set_desc / set_color / set_visible
        function library:paragraph(options)
            local cfg = {
                title = options.title or options.name or "Paragraph";
                desc = options.desc or options.info or "";
                items = {};
            }

            local items = cfg.items; do
                items[ "holder" ] = library:create( "Frame" , {
                    Parent = self.items[ "elements" ];
                    Name = "\0";
                    BorderSizePixel = 0;
                    Size = dim2(1, 0, 0, 0);
                    AutomaticSize = Enum.AutomaticSize.Y;
                    BackgroundColor3 = rgb(33, 33, 35)
                });

                library:create( "UICorner" , {
                    Parent = items[ "holder" ];
                    CornerRadius = dim(0, 5)
                });

                items[ "bar" ] = library:create( "Frame" , {
                    Parent = items[ "holder" ];
                    Name = "\0";
                    BorderSizePixel = 0;
                    Position = dim2(0, 5, 0, 6);
                    Size = dim2(0, 3, 1, -12);
                    BackgroundColor3 = options.color or themes.preset.accent
                });

                library:create( "UICorner" , {
                    Parent = items[ "bar" ];
                    CornerRadius = dim(0, 999)
                });

                items[ "content" ] = library:create( "Frame" , {
                    Parent = items[ "holder" ];
                    Name = "\0";
                    BackgroundTransparency = 1;
                    BorderSizePixel = 0;
                    Size = dim2(1, 0, 0, 0);
                    AutomaticSize = Enum.AutomaticSize.Y;
                });

                library:create( "UIListLayout" , {
                    Parent = items[ "content" ];
                    Padding = dim(0, 3);
                    SortOrder = Enum.SortOrder.LayoutOrder
                });

                library:create( "UIPadding" , {
                    Parent = items[ "content" ];
                    PaddingTop = dim(0, 6);
                    PaddingBottom = dim(0, 7);
                    PaddingLeft = dim(0, 15);
                    PaddingRight = dim(0, 8)
                });

                items[ "title" ] = library:create( "TextLabel" , {
                    Parent = items[ "content" ];
                    Name = "\0";
                    FontFace = fonts.font;
                    Text = cfg.title;
                    TextColor3 = rgb(245, 245, 245);
                    TextSize = 16;
                    TextWrapped = true;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    BackgroundTransparency = 1;
                    Size = dim2(1, 0, 0, 0);
                    AutomaticSize = Enum.AutomaticSize.Y;
                    LayoutOrder = 1;
                });

                items[ "desc" ] = library:create( "TextLabel" , {
                    Parent = items[ "content" ];
                    Name = "\0";
                    FontFace = fonts.small;
                    Text = cfg.desc;
                    TextColor3 = rgb(130, 130, 130);
                    TextSize = 14;
                    TextWrapped = true;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    TextYAlignment = Enum.TextYAlignment.Top;
                    BackgroundTransparency = 1;
                    Size = dim2(1, 0, 0, 0);
                    AutomaticSize = Enum.AutomaticSize.Y;
                    LayoutOrder = 2;
                });
            end

            function cfg.set_title(text)
                items[ "title" ].Text = tostring(text)
            end

            function cfg.set_desc(text)
                items[ "desc" ].Text = tostring(text)
                items[ "desc" ].Visible = tostring(text) ~= ""
            end

            function cfg.set_color(color)
                items[ "bar" ].BackgroundColor3 = color
            end

            function cfg.set_visible(bool)
                items[ "holder" ].Visible = bool and true or false
            end

            cfg.set_desc(cfg.desc)

            library:searchable(self, cfg.title, items[ "holder" ])
            return setmetatable(cfg, library)
        end

        -- copy of a model/part that is safe to show anywhere: no scripts / sounds, anchored, no collision
        local function preview_clone(source)
            if typeof(source) ~= "Instance" then return nil end
            local archivable = source.Archivable
            source.Archivable = true
            local ok, copy = pcall(source.Clone, source)
            source.Archivable = archivable
            if not ok or not copy then return nil end
            if copy:IsA("BasePart") then
                local holder = Instance.new("Model")
                copy.Parent = holder
                holder.PrimaryPart = copy
                copy = holder
            end
            for _, object in copy:GetDescendants() do
                if object:IsA("LuaSourceContainer") or object:IsA("Sound") or object:IsA("ParticleEmitter")
                    or object:IsA("BillboardGui") or object:IsA("ProximityPrompt") or object:IsA("ClickDetector") then
                    object:Destroy()
                elseif object:IsA("BasePart") then
                    object.Anchored = true
                    object.CanCollide = false
                    object.CanQuery = false
                    object.CanTouch = false
                    object.CastShadow = false
                elseif object:IsA("Humanoid") then
                    object.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
                end
            end
            return copy
        end

        -- paint every part of a preview in one color (hologram look) - textures off so the tint shows
        local function hologram_paint(model, tint, transparency, material)
            for _, object in model:GetDescendants() do
                if object:IsA("BasePart") then
                    object.Color = tint
                    object.Material = material or Enum.Material.Neon
                    object.Transparency = max(object.Transparency, transparency)
                    if object:IsA("MeshPart") then object.TextureID = "" end
                elseif object:IsA("SpecialMesh") then
                    object.TextureId = ""
                elseif object:IsA("Decal") or object:IsA("Texture") or object:IsA("SurfaceAppearance") then
                    object:Destroy()
                end
            end
        end

        -- viewport({ name, model, height, spin, hologram, zoom, fov }) - 3D preview card inside a section:
        -- the model turns slowly, drag (mouse / touch) to rotate, mouse wheel to zoom. hologram = true paints
        -- it in the accent color with a scan line (tower / unit previews for tower defense games).
        -- set_model(model) / set_hologram(bool) / set_spin(deg per s) / set_caption(text) / reset_view() / set_visible(bool)
        function library:viewport(options)
            local cfg = {
                name = options.name or options.title or "";
                model = options.model;
                height = options.height or 150;
                spin = options.spin or 25; -- degrees per second, 0 = still
                hologram = options.hologram == true;
                zoom = options.zoom or 1;
                fov = options.fov or 40;
                yaw = math.rad(options.yaw or 35);
                pitch = math.rad(options.pitch or 12);
                items = {};
            }

            local items = cfg.items; do
                items[ "holder" ] = library:create( "Frame" , {
                    Parent = self.items[ "elements" ];
                    Name = "\0";
                    BorderSizePixel = 0;
                    Active = true;
                    ClipsDescendants = true;
                    Size = dim2(1, 0, 0, cfg.height);
                    BackgroundColor3 = rgb(22, 22, 24)
                });

                library:create( "UICorner" , { Parent = items[ "holder" ]; CornerRadius = dim(0, 5) });
                library:create( "UIGradient" , {
                    Parent = items[ "holder" ];
                    Rotation = 90;
                    Color = rgbseq{ rgbkey(0, rgb(255, 255, 255)), rgbkey(1, rgb(150, 150, 150)) };
                });

                items[ "view" ] = library:create( "ViewportFrame" , {
                    Parent = items[ "holder" ];
                    Name = "\0";
                    BackgroundTransparency = 1;
                    BorderSizePixel = 0;
                    Size = dim2(1, 0, 1, 0);
                    Ambient = rgb(160, 160, 170);
                    LightColor = rgb(255, 255, 255);
                    LightDirection = vec3(-1, -1.5, -1);
                });

                items[ "world" ] = Instance.new("WorldModel")
                items[ "world" ].Parent = items[ "view" ]

                items[ "camera" ] = Instance.new("Camera")
                items[ "camera" ].FieldOfView = cfg.fov
                items[ "camera" ].Parent = items[ "view" ]
                items[ "view" ].CurrentCamera = items[ "camera" ]

                -- hologram scan line (moves top -> bottom)
                items[ "scan" ] = library:create( "Frame" , {
                    Parent = items[ "holder" ];
                    Name = "\0";
                    BorderSizePixel = 0;
                    Visible = false;
                    BackgroundTransparency = 0.55;
                    Size = dim2(1, 0, 0, 2);
                    BackgroundColor3 = themes.preset.accent
                }); library:apply_theme(items[ "scan" ], "accent", "BackgroundColor3");
                library:create( "UIGradient" , {
                    Parent = items[ "scan" ];
                    Transparency = numseq{ numkey(0, 1), numkey(0.5, 0), numkey(1, 1) };
                });

                items[ "caption" ] = library:create( "TextLabel" , {
                    Parent = items[ "holder" ];
                    Name = "\0";
                    FontFace = fonts.font;
                    Text = cfg.name;
                    TextColor3 = rgb(245, 245, 245);
                    TextSize = 16;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    TextYAlignment = Enum.TextYAlignment.Top;
                    BackgroundTransparency = 1;
                    Position = dim2(0, 9, 0, 7);
                    Size = dim2(1, -18, 0, 16);
                    ZIndex = 2;
                });

                items[ "hint" ] = library:create( "TextLabel" , {
                    Parent = items[ "holder" ];
                    Name = "\0";
                    FontFace = fonts.small;
                    Text = "Drag to rotate";
                    TextColor3 = rgb(86, 86, 87);
                    TextSize = 14;
                    TextXAlignment = Enum.TextXAlignment.Right;
                    BackgroundTransparency = 1;
                    AnchorPoint = vec2(1, 1);
                    Position = dim2(1, -8, 1, -5);
                    Size = dim2(1, -16, 0, 12);
                    ZIndex = 2;
                });
            end

            local center, radius = vec3(), 4
            local dragging, last, resume = false, nil, 0

            local function place_camera()
                local distance = radius / math.sin(math.rad(cfg.fov / 2)) * 1.05 / cfg.zoom
                local offset = (angle(0, cfg.yaw, 0) * angle(-cfg.pitch, 0, 0)).LookVector * -distance
                items[ "camera" ].CFrame = cfr(center + offset, center)
            end

            function cfg.set_model(model)
                items[ "world" ]:ClearAllChildren()
                cfg.model = model
                local copy = preview_clone(model)
                if not copy then return end
                if cfg.hologram then hologram_paint(copy, themes.preset.accent, 0.35) end
                copy.Parent = items[ "world" ]
                local ok, box, size = pcall(copy.GetBoundingBox, copy)
                if ok then center, radius = box.Position, max(size.Magnitude / 2, 0.5) end
                place_camera()
            end

            function cfg.set_hologram(bool)
                cfg.hologram = bool and true or false
                items[ "scan" ].Visible = cfg.hologram
                items[ "view" ].Ambient = cfg.hologram and rgb(255, 255, 255) or rgb(160, 160, 170)
                cfg.set_model(cfg.model)
            end

            function cfg.set_spin(degrees) cfg.spin = tonumber(degrees) or 0 end
            function cfg.set_caption(text) items[ "caption" ].Text = tostring(text) end
            function cfg.set_visible(bool) items[ "holder" ].Visible = bool and true or false end
            function cfg.reset_view()
                cfg.yaw, cfg.pitch, cfg.zoom = math.rad(options.yaw or 35), math.rad(options.pitch or 12), options.zoom or 1
                place_camera()
            end

            items[ "holder" ].InputBegan:Connect(function(input)
                if is_press(input) then
                    dragging, last = true, input.Position
                elseif input.UserInputType == Enum.UserInputType.MouseWheel then
                    cfg.zoom = math.clamp(cfg.zoom * (input.Position.Z > 0 and 1.12 or 1 / 1.12), 0.4, 3)
                    place_camera()
                end
            end)

            library:connection(uis.InputChanged, function(input)
                if dragging and is_move(input) and last then
                    local delta = input.Position - last
                    last = input.Position
                    cfg.yaw = cfg.yaw - delta.X * 0.012
                    cfg.pitch = math.clamp(cfg.pitch + delta.Y * 0.012, -1.3, 1.3)
                    place_camera()
                end
            end)

            library:connection(uis.InputEnded, function(input)
                if dragging and is_press(input) then
                    dragging, last, resume = false, nil, os.clock() + 1.5
                end
            end)

            -- spin + scan line only while the card is on screen (closed tabs are unparented from the gui)
            library:connection(run.RenderStepped, function(dt)
                local holder = items[ "holder" ]
                if not (holder.Visible and library[ "items" ] and holder:IsDescendantOf(library[ "items" ])) then return end
                if not dragging and cfg.spin ~= 0 and os.clock() >= resume then
                    cfg.yaw = cfg.yaw + math.rad(cfg.spin) * dt
                    place_camera()
                end
                if cfg.hologram then
                    items[ "scan" ].Position = dim2(0, 0, (os.clock() * 0.45) % 1, 0)
                end
            end)

            cfg.set_hologram(cfg.hologram)

            library:searchable(self, cfg.name, items[ "holder" ])
            return setmetatable(cfg, library)
        end

        -- ==== shared by map_picker / hologram_window: top-down copy of the map in a ViewportFrame ====

        -- visible parts around `focus` (biggest first when over max_parts), nothing that belongs to a
        -- character / NPC (has a Humanoid) or to the camera. Copies land in `world` (a WorldModel) in
        -- chunks so big maps do not freeze the game. alive() false = stop (a newer load started).
        local function map_copy(world, focus, radius, max_parts, on_progress, alive, keep_children)
            local keep = {}
            for _, object in ws:GetDescendants() do
                if object:IsA("BasePart") and object.Transparency < 0.95 and not object:IsA("Terrain") then
                    local model = object:FindFirstAncestorOfClass("Model")
                    local skip = object:IsDescendantOf(ws.CurrentCamera)
                        or (model and (model:FindFirstChildOfClass("Humanoid") or players:GetPlayerFromCharacter(model)))
                    if not skip then
                        local reach = radius + object.Size.Magnitude / 2
                        local offset = object.Position - focus
                        if offset.X * offset.X + offset.Z * offset.Z <= reach * reach then insert(keep, object) end
                    end
                end
            end
            if #keep > max_parts then
                table.sort(keep, function(a, b) return a.Size.X * a.Size.Y * a.Size.Z > b.Size.X * b.Size.Y * b.Size.Z end)
            end
            for _, child in world:GetChildren() do
                if not (keep_children and keep_children[child]) then child:Destroy() end
            end
            local count = math.min(#keep, max_parts)
            for index = 1, count do
                if not alive() then return false end
                local source = keep[index]
                if source.Parent then
                    local archivable = source.Archivable
                    source.Archivable = true
                    local ok, copy = pcall(source.Clone, source)
                    source.Archivable = archivable
                    if ok and copy then
                        for _, child in copy:GetChildren() do
                            if not (child:IsA("Decal") or child:IsA("Texture") or child:IsA("SpecialMesh") or child:IsA("SurfaceAppearance")) then
                                child:Destroy()
                            end
                        end
                        copy.Anchored, copy.CanCollide, copy.CanTouch, copy.CastShadow = true, false, false, false
                        copy.CanQuery = true -- picking raycasts the copy
                        copy.Parent = world
                    end
                end
                if index % 250 == 0 then
                    if on_progress then on_progress(index / count) end
                    task.wait()
                end
            end
            return true
        end

        -- input -> absolute gui pixel (same space as AbsolutePosition in an IgnoreGuiInset gui). Read live:
        -- gui_offset is taken once at load and is 0 when the hub loads before the top bar exists (autoexec)
        -- -> clicks landed 58 px off. Mouse = GetMouseLocation, touch = Position + the current inset (X too)
        local function gui_point(input)
            if input.UserInputType == Enum.UserInputType.Touch then
                local inset = gui_service:GetGuiInset()
                return vec2(input.Position.X + inset.X, input.Position.Y + inset.Y)
            end
            return uis:GetMouseLocation()
        end

        -- camera straight down at `focus` showing `extent` studs (half height of the view)
        local function map_camera(focus, extent, fov)
            local height = extent / math.tan(math.rad(fov / 2))
            return CFrame.lookAt(focus + vec3(0, height, 0), focus, vec3(0, 0, -1))
        end

        -- absolute gui point on `frame` -> world point on the copied map (nil = nothing there)
        local function map_ray(frame, view, fov, world, point, exclude)
            local size = frame.AbsoluteSize
            if size.X <= 0 or size.Y <= 0 then return nil end
            local rel = (point - frame.AbsolutePosition) / size
            local tan_half = math.tan(math.rad(fov / 2))
            local direction = view:VectorToWorldSpace(vec3((rel.X * 2 - 1) * tan_half * size.X / size.Y, -(rel.Y * 2 - 1) * tan_half, -1)).Unit
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = exclude or {}
            local result = world:Raycast(view.Position, direction * 5000, params)
            return result and result.Position
        end

        -- world point -> offset (pixels) inside `frame`, nil when behind / outside
        local function map_project(frame, view, fov, position)
            local size = frame.AbsoluteSize
            local local_point = view:PointToObjectSpace(position)
            if local_point.Z >= -0.01 then return nil end
            local tan_half = math.tan(math.rad(fov / 2))
            local x = local_point.X / -local_point.Z / (tan_half * size.X / size.Y)
            local y = -local_point.Y / -local_point.Z / tan_half
            if abs(x) > 1.05 or abs(y) > 1.05 then return nil end
            return vec2((x + 1) / 2 * size.X, (y + 1) / 2 * size.Y)
        end

        -- map_picker({ name, height, radius, focus, max_parts, flag, default, marker_size, world_marker, callback })
        -- top-down map preview inside a section: the map around `focus` (default = our character) is copied
        -- into a ViewportFrame and shown from a high camera. Click = pick that spot (x, y, z from the copied
        -- geometry, same coordinates as the real map) -> ring in the preview + a ring / light pillar in the
        -- world ("will place here"). Drag = pan, mouse wheel = zoom, buttons = center on me / reload map.
        -- Our character shows as a white dot. Terrain does not render in a ViewportFrame (parts only).
        -- get() / set(position) / center(position) / refresh() / add_marker(position, color) / clear_markers() /
        -- set_world_marker(bool) / pick_at(screen point) / set_visible(bool) / destroy()
        function library:map_picker(options)
            options = options or {}
            local cfg = {
                name = options.name or "Map";
                height = options.height or 230;
                radius = options.radius or 300; -- studs around the focus that get copied
                max_parts = options.max_parts or 3000;
                marker_size = options.marker_size or 4;
                world_marker = options.world_marker ~= false;
                flag = options.flag;
                callback = options.callback or function() end;
                position = nil;
                focus = nil; -- point the camera looks down at
                extent = options.zoom or 80; -- half of the visible area (studs)
                fov = 30;
                markers = {};
                items = {};
            }

            local items = cfg.items; do
                items[ "holder" ] = library:create( "Frame" , {
                    Parent = self.items[ "elements" ];
                    Name = "\0";
                    BorderSizePixel = 0;
                    Active = true;
                    ClipsDescendants = true;
                    Size = dim2(1, 0, 0, cfg.height);
                    BackgroundColor3 = rgb(18, 18, 20)
                });
                library:create( "UICorner" , { Parent = items[ "holder" ]; CornerRadius = dim(0, 5) });

                items[ "view" ] = library:create( "ViewportFrame" , {
                    Parent = items[ "holder" ];
                    Name = "\0";
                    BackgroundTransparency = 1;
                    BorderSizePixel = 0;
                    Size = dim2(1, 0, 1, 0);
                    Ambient = rgb(200, 200, 205);
                    LightColor = rgb(255, 255, 255);
                    LightDirection = vec3(-0.4, -1, -0.3);
                });
                items[ "world" ] = Instance.new("WorldModel")
                items[ "world" ].Parent = items[ "view" ]
                items[ "camera" ] = Instance.new("Camera")
                items[ "camera" ].FieldOfView = cfg.fov
                items[ "camera" ].Parent = items[ "view" ]
                items[ "view" ].CurrentCamera = items[ "camera" ]

                items[ "caption" ] = library:create( "TextLabel" , {
                    Parent = items[ "holder" ];
                    Name = "\0";
                    FontFace = fonts.font;
                    Text = cfg.name;
                    TextColor3 = rgb(245, 245, 245);
                    TextSize = 16;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    BackgroundTransparency = 1;
                    Position = dim2(0, 9, 0, 6);
                    Size = dim2(1, -80, 0, 16);
                    ZIndex = 3;
                });

                -- bottom bar: coordinates + status
                items[ "bar" ] = library:create( "Frame" , {
                    Parent = items[ "holder" ];
                    Name = "\0";
                    BorderSizePixel = 0;
                    AnchorPoint = vec2(0, 1);
                    Position = dim2(0, 0, 1, 0);
                    Size = dim2(1, 0, 0, 22);
                    BackgroundTransparency = 0.25;
                    BackgroundColor3 = rgb(14, 14, 16);
                    ZIndex = 3;
                });
                items[ "coords" ] = library:no_translate(library:create( "TextLabel" , {
                    Parent = items[ "bar" ];
                    Name = "\0";
                    FontFace = fonts.small;
                    RichText = true;
                    Text = "Click the map to pick a spot";
                    TextColor3 = rgb(150, 150, 155);
                    TextSize = 14;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    BackgroundTransparency = 1;
                    Position = dim2(0, 9, 0, 0);
                    Size = dim2(1, -18, 1, 0);
                    ZIndex = 4;
                }));

                -- top-right round buttons
                local function round_button(icon_text, x)
                    local button = library:create( "TextButton" , {
                        Parent = items[ "holder" ];
                        Name = "\0";
                        AutoButtonColor = false;
                        FontFace = fonts.bold;
                        RichText = true;
                        Text = icon_text;
                        TextColor3 = rgb(220, 220, 225);
                        TextSize = 16;
                        AnchorPoint = vec2(1, 0);
                        Position = dim2(1, x, 0, 6);
                        Size = dim2(0, 22, 0, 22);
                        BackgroundTransparency = 0.2;
                        BackgroundColor3 = rgb(22, 22, 24);
                        ZIndex = 4;
                    })
                    library:create( "UICorner" , { Parent = button; CornerRadius = dim(1, 0) })
                    return button
                end
                items[ "me" ] = round_button("◎", -6)
                items[ "reload" ] = round_button("↻", -32)
            end

            local accent = themes.preset.accent

            local function neon(shape, tint, transparency)
                local part = Instance.new("Part")
                part.Name = "\0"
                part.Shape = shape
                part.Material = Enum.Material.Neon
                part.Color = tint
                part.Transparency = transparency
                part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
                return part
            end

            -- markers inside the preview (sizes follow the zoom so they stay readable)
            items[ "pick" ] = neon(Enum.PartType.Cylinder, accent, 0.15)
            items[ "me_dot" ] = neon(Enum.PartType.Ball, rgb(255, 255, 255), 0)

            -- marker in the real world: ring on the ground + light pillar
            items[ "ring" ] = neon(Enum.PartType.Cylinder, accent, 0.3)
            items[ "pillar" ] = neon(Enum.PartType.Cylinder, accent, 0.65)

            local function my_root()
                local character = lp.Character
                return character and character:FindFirstChild("HumanoidRootPart")
            end

            local function place_camera()
                if not cfg.focus then return end
                items[ "camera" ].CFrame = map_camera(cfg.focus, cfg.extent, cfg.fov)
                local scale = cfg.extent * 0.07
                items[ "pick" ].Size = vec3(0.4, scale, scale)
                items[ "me_dot" ].Size = vec3(1, 1, 1) * scale * 0.45
                for _, marker in cfg.markers do marker.Size = vec3(0.4, scale * 0.7, scale * 0.7) end
            end

            local function show_world_marker()
                local position = cfg.position
                if not (position and cfg.world_marker) then
                    items[ "ring" ].Parent, items[ "pillar" ].Parent = nil, nil
                    return
                end
                local parent = ws.CurrentCamera or camera
                local size = cfg.marker_size
                items[ "ring" ].Size = vec3(0.2, size, size)
                items[ "ring" ].CFrame = cfr(position + vec3(0, 0.1, 0)) * angle(0, 0, math.pi / 2)
                items[ "pillar" ].Size = vec3(40, 0.35, 0.35)
                items[ "pillar" ].CFrame = cfr(position + vec3(0, 20, 0)) * angle(0, 0, math.pi / 2)
                items[ "ring" ].Parent, items[ "pillar" ].Parent = parent, parent
            end

            function cfg.get() return cfg.position end

            function cfg.set(position, silent)
                if typeof(position) ~= "Vector3" then return end
                cfg.position = position
                items[ "pick" ].CFrame = cfr(position + vec3(0, 0.3, 0)) * angle(0, 0, math.pi / 2)
                items[ "pick" ].Parent = items[ "world" ]
                items[ "coords" ].Text = string.format('<font color="rgb(255,255,255)">X</font> %.1f   <font color="rgb(255,255,255)">Y</font> %.1f   <font color="rgb(255,255,255)">Z</font> %.1f', position.X, position.Y, position.Z)
                show_world_marker()
                if cfg.flag then flags[cfg.flag] = { X = position.X, Y = position.Y, Z = position.Z } end
                if not silent then task.spawn(cfg.callback, position) end
            end

            function cfg.center(position)
                local root = my_root()
                cfg.focus = typeof(position) == "Vector3" and position or (root and root.Position) or cfg.focus or vec3()
                place_camera()
            end

            function cfg.add_marker(position, tint)
                local marker = neon(Enum.PartType.Cylinder, tint or rgb(255, 200, 80), 0.2)
                marker.CFrame = cfr(position + vec3(0, 0.25, 0)) * angle(0, 0, math.pi / 2)
                marker.Parent = items[ "world" ]
                insert(cfg.markers, marker)
                place_camera()
                return marker
            end

            function cfg.clear_markers()
                for _, marker in cfg.markers do marker:Destroy() end
                table.clear(cfg.markers)
            end

            function cfg.set_world_marker(bool)
                cfg.world_marker = bool and true or false
                show_world_marker()
            end

            function cfg.set_visible(bool) items[ "holder" ].Visible = bool and true or false end

            local loading = 0
            function cfg.refresh()
                loading = loading + 1
                local token = loading
                if not cfg.focus then cfg.center() end
                items[ "coords" ].Text = "Loading map..."
                task.spawn(function()
                    local keep = { [items[ "pick" ]] = true, [items[ "me_dot" ]] = true }
                    for _, marker in cfg.markers do keep[marker] = true end
                    local done = map_copy(items[ "world" ], cfg.focus or vec3(), cfg.radius, cfg.max_parts, function(progress)
                        items[ "coords" ].Text = string.format("Loading map... %d%%", floor(progress * 100))
                    end, function() return token == loading end, keep)
                    if not done or token ~= loading then return end
                    if cfg.position then cfg.set(cfg.position, true) else items[ "coords" ].Text = "Click the map to pick a spot" end
                end)
            end

            -- screen point (absolute gui pixels) -> world point on the copied map
            function cfg.pick_at(point)
                local exclude = { items[ "pick" ], items[ "me_dot" ] }
                for _, marker in cfg.markers do insert(exclude, marker) end
                local position = map_ray(items[ "holder" ], items[ "camera" ].CFrame, cfg.fov, items[ "world" ], point, exclude)
                if position then cfg.set(position) end
                return position
            end

            -- input: press + release without moving = pick / drag = pan / wheel = zoom
            local press, last, moved = nil, nil, false
            local screen_point = gui_point

            items[ "holder" ].InputBegan:Connect(function(input)
                if is_press(input) then
                    press, last, moved = screen_point(input), screen_point(input), false
                elseif input.UserInputType == Enum.UserInputType.MouseWheel then
                    cfg.extent = math.clamp(cfg.extent * (input.Position.Z > 0 and 0.85 or 1 / 0.85), 10, cfg.radius)
                    place_camera()
                end
            end)

            library:connection(uis.InputChanged, function(input)
                if press and is_move(input) then
                    local point = screen_point(input)
                    if (point - press).Magnitude > 6 then moved = true end
                    if moved and cfg.focus then
                        local delta = point - last
                        local per_pixel = cfg.extent * 2 / max(items[ "holder" ].AbsoluteSize.Y, 1)
                        cfg.focus = cfg.focus - vec3(delta.X * per_pixel, 0, delta.Y * per_pixel)
                        place_camera()
                    end
                    last = point
                end
            end)

            library:connection(uis.InputEnded, function(input)
                if press and is_press(input) then
                    if not moved then cfg.pick_at(press) end
                    press = nil
                end
            end)

            items[ "me" ].MouseButton1Click:Connect(function() cfg.center() end)
            items[ "reload" ].MouseButton1Click:Connect(function() cfg.center() cfg.refresh() end)

            -- our dot + pulsing world marker (preview work only while the card is on screen)
            library:connection(run.RenderStepped, function()
                if cfg.position and cfg.world_marker and items[ "ring" ].Parent then
                    items[ "ring" ].Transparency = 0.3 + math.sin(os.clock() * 4) * 0.15
                end
                local holder = items[ "holder" ]
                if not (holder.Visible and library[ "items" ] and holder:IsDescendantOf(library[ "items" ])) then return end
                local root = my_root()
                if root then
                    items[ "me_dot" ].CFrame = cfr(root.Position)
                    items[ "me_dot" ].Parent = items[ "world" ]
                end
            end)

            function cfg.destroy()
                loading = loading + 1
                items[ "ring" ]:Destroy()
                items[ "pillar" ]:Destroy()
                items[ "holder" ]:Destroy()
                local index = table.find(library.holograms, cfg)
                if index then table.remove(library.holograms, index) end
            end
            library.holograms = library.holograms or {}
            insert(library.holograms, cfg) -- unload_menu removes the world marker too

            if cfg.flag then
                config_flags[cfg.flag] = function(value)
                    if type(value) == "table" and tonumber(value.X) then cfg.set(vec3(value.X, value.Y, value.Z)) end
                end
            end

            cfg.center()
            cfg.refresh()
            if typeof(options.default) == "Vector3" then cfg.set(options.default, true) end

            library:searchable(self, cfg.name, items[ "holder" ])
            return setmetatable(cfg, library)
        end

        -- world markers of map pickers (unload_menu destroys them - they live under the camera)
        library.holograms = library.holograms or {}

        -- hologram_window({ title, slots = 6, slot_names, maps = { "Planet Namak", ... }, map, radius, zoom,
        --   max_parts, flag, open, world_markers, callback(slot, position), on_map(name), on_lock(slot, locked) })
        -- floating window for tower defense placement: top-down map in the middle, slot list on the left
        -- (number, name, lock, X / Z), map list on the right. Pick a slot, click the map = that slot's spot
        -- (corner-bracket marker with the slot number, ring + pillar in the world in the slot color).
        -- Locked slots ignore map clicks. Drag the map = pan, wheel = zoom, title bar = move.
        -- open() / close() / toggle() / select(slot) / set_slot(slot, position) / get_slot(slot) / get_slots() /
        -- set_locked(slot, bool) / set_maps(list) / set_map(name) / add_tag(position, text, color) / clear_tags() /
        -- center(position) / refresh() / destroy()
        local slot_colors = {
            rgb(235, 64, 52), rgb(70, 200, 80), rgb(70, 205, 185), rgb(60, 115, 235), rgb(240, 210, 40), rgb(155, 60, 225),
        }
        function library:hologram_window(options)
            options = options or {}
            local cfg = {
                title = options.title or "Hologram";
                count = options.slots or 6;
                slot_names = options.slot_names or {};
                maps = options.maps or {};
                map = options.map;
                radius = options.radius or 350;
                extent = options.zoom or 110;
                max_parts = options.max_parts or 4000;
                world_markers = options.world_markers ~= false;
                flag = options.flag;
                callback = options.callback or function() end;
                on_map = options.on_map or function() end;
                on_lock = options.on_lock or function() end;
                fov = 30;
                focus = nil;
                selected = 1;
                slots = {};
                tags = {};
                items = {};
            }
            local items = cfg.items

            local gui = library:create( "ScreenGui" , {
                Parent = coregui;
                Name = "\0";
                Enabled = options.open ~= false;
                ZIndexBehavior = Enum.ZIndexBehavior.Sibling;
                IgnoreGuiInset = true;
                DisplayOrder = 5;
            })
            items[ "gui" ] = gui
            library.extra_guis = library.extra_guis or {}
            insert(library.extra_guis, gui)

            local has_maps = #cfg.maps > 0
            local width = 190 + 10 + 790 + (has_maps and (10 + 230) or 0)
            items[ "root" ] = library:create( "Frame" , {
                Parent = gui;
                Name = "\0";
                BackgroundTransparency = 1;
                AnchorPoint = vec2(0.5, 0.5);
                Position = dim2(0.5, 0, 0.5, 0);
                Size = dim2(0, width, 0, 620);
            })
            items[ "scale" ] = library:create( "UIScale" , { Parent = items[ "root" ] })
            local function fit()
                local view = (ws.CurrentCamera or camera).ViewportSize
                items[ "scale" ].Scale = math.min(1, view.X * 0.96 / width, view.Y * 0.88 / 620)
            end
            fit()
            library:connection((ws.CurrentCamera or camera):GetPropertyChangedSignal("ViewportSize"), fit)

            local function panel(position, size)
                local frame = library:create( "Frame" , {
                    Parent = items[ "root" ];
                    Name = "\0";
                    BorderSizePixel = 0;
                    Position = position;
                    Size = size;
                    BackgroundColor3 = rgb(14, 14, 16);
                })
                library:create( "UICorner" , { Parent = frame; CornerRadius = dim(0, 8) })
                library:create( "UIStroke" , { Parent = frame; Color = rgb(23, 23, 29); ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
                return frame
            end

            -- ===== center window: title bar + map =====
            items[ "window" ] = panel(dim2(0, 200, 0, 0), dim2(0, 790, 1, 0))
            items[ "titlebar" ] = library:create( "Frame" , {
                Parent = items[ "window" ];
                Name = "\0";
                Active = true;
                BackgroundTransparency = 1;
                Size = dim2(1, 0, 0, 34);
            })
            library:create( "TextLabel" , {
                Parent = items[ "titlebar" ];
                Name = "\0";
                FontFace = Font.new(fonts.bold.Family, Enum.FontWeight.SemiBold, Enum.FontStyle.Italic);
                Text = cfg.title;
                TextColor3 = rgb(245, 245, 245);
                TextSize = 26;
                TextXAlignment = Enum.TextXAlignment.Left;
                BackgroundTransparency = 1;
                Position = dim2(0, 12, 0, 0);
                Size = dim2(1, -120, 1, 0);
            })
            local function title_button(text, x)
                local button = library:create( "TextButton" , {
                    Parent = items[ "titlebar" ];
                    Name = "\0";
                    AutoButtonColor = false;
                    FontFace = fonts.font;
                    Text = text;
                    TextColor3 = rgb(160, 160, 165);
                    TextSize = 22;
                    BackgroundTransparency = 1;
                    AnchorPoint = vec2(1, 0.5);
                    Position = dim2(1, x, 0.5, 0);
                    Size = dim2(0, 26, 0, 26);
                })
                button.MouseEnter:Connect(function() library:tween(button, {TextColor3 = rgb(255, 255, 255)}) end)
                button.MouseLeave:Connect(function() library:tween(button, {TextColor3 = rgb(160, 160, 165)}) end)
                return button
            end
            items[ "close" ] = title_button("×", -8)
            items[ "maximize" ] = title_button("□", -36)
            items[ "minimize" ] = title_button("–", -64)

            items[ "map" ] = library:create( "Frame" , {
                Parent = items[ "window" ];
                Name = "\0";
                Active = true;
                ClipsDescendants = true;
                BorderSizePixel = 0;
                Position = dim2(0, 6, 0, 34);
                Size = dim2(1, -12, 1, -40);
                BackgroundColor3 = rgb(20, 20, 23);
            })
            library:create( "UICorner" , { Parent = items[ "map" ]; CornerRadius = dim(0, 6) })
            items[ "view" ] = library:create( "ViewportFrame" , {
                Parent = items[ "map" ];
                Name = "\0";
                BackgroundTransparency = 1;
                Size = dim2(1, 0, 1, 0);
                Ambient = rgb(200, 200, 205);
                LightColor = rgb(255, 255, 255);
                LightDirection = vec3(-0.4, -1, -0.3);
            })
            items[ "world" ] = Instance.new("WorldModel")
            items[ "world" ].Parent = items[ "view" ]
            items[ "camera" ] = Instance.new("Camera")
            items[ "camera" ].FieldOfView = cfg.fov
            items[ "camera" ].Parent = items[ "view" ]
            items[ "view" ].CurrentCamera = items[ "camera" ]

            -- 2D overlay (markers / tags / status) above the 3D view
            items[ "overlay" ] = library:create( "Frame" , {
                Parent = items[ "map" ];
                Name = "\0";
                BackgroundTransparency = 1;
                Size = dim2(1, 0, 1, 0);
                ZIndex = 2;
            })
            items[ "status" ] = library:no_translate(library:create( "TextLabel" , {
                Parent = items[ "map" ];
                Name = "\0";
                FontFace = fonts.small;
                Text = "";
                TextColor3 = rgb(200, 200, 205);
                TextSize = 16;
                BackgroundTransparency = 1;
                AnchorPoint = vec2(0.5, 0.5);
                Position = dim2(0.5, 0, 0.5, 0);
                Size = dim2(1, 0, 0, 20);
                ZIndex = 4;
            }))
            local function map_button(text, x)
                local button = library:create( "TextButton" , {
                    Parent = items[ "map" ];
                    Name = "\0";
                    AutoButtonColor = false;
                    FontFace = fonts.bold;
                    Text = text;
                    TextColor3 = rgb(220, 220, 225);
                    TextSize = 18;
                    AnchorPoint = vec2(1, 1);
                    Position = dim2(1, x, 1, -8);
                    Size = dim2(0, 26, 0, 26);
                    BackgroundTransparency = 0.15;
                    BackgroundColor3 = rgb(14, 14, 16);
                    ZIndex = 4;
                })
                library:create( "UICorner" , { Parent = button; CornerRadius = dim(1, 0) })
                return button
            end
            items[ "me" ] = map_button("◎", -8)
            items[ "reload" ] = map_button("↻", -40)

            -- ===== left: slot list =====
            items[ "slots" ] = panel(dim2(0, 0, 0, 0), dim2(0, 190, 1, 0))
            items[ "slot_list" ] = library:create( "ScrollingFrame" , {
                Parent = items[ "slots" ];
                Name = "\0";
                Active = true;
                BackgroundTransparency = 1;
                BorderSizePixel = 0;
                Size = dim2(1, 0, 1, 0);
                CanvasSize = dim2(0, 0, 0, 0);
                AutomaticCanvasSize = Enum.AutomaticSize.Y;
                ScrollBarThickness = 2;
                ScrollBarImageColor3 = rgb(44, 44, 46);
            })
            library:create( "UIListLayout" , { Parent = items[ "slot_list" ]; Padding = dim(0, 6); SortOrder = Enum.SortOrder.LayoutOrder })
            library:create( "UIPadding" , {
                Parent = items[ "slot_list" ];
                PaddingTop = dim(0, 8); PaddingBottom = dim(0, 8); PaddingLeft = dim(0, 8); PaddingRight = dim(0, 8);
            })

            -- lock drawn from frames (shackle = rounded stroke, body = rounded block) so it takes the slot color
            local function lock_icon(parent, tint)
                local holder = library:create( "Frame" , {
                    Parent = parent; Name = "\0"; BackgroundTransparency = 1;
                    AnchorPoint = vec2(1, 0.5); Position = dim2(1, -10, 0, 22); Size = dim2(0, 18, 0, 22);
                })
                local shackle = library:create( "Frame" , {
                    Parent = holder; Name = "\0"; BackgroundTransparency = 1;
                    AnchorPoint = vec2(0.5, 0); Position = dim2(0.5, 0, 0, 0); Size = dim2(0, 11, 0, 14);
                })
                library:create( "UICorner" , { Parent = shackle; CornerRadius = dim(1, 0) })
                local stroke = library:create( "UIStroke" , { Parent = shackle; Color = tint; Thickness = 2.5 })
                local body = library:create( "Frame" , {
                    Parent = holder; Name = "\0"; BorderSizePixel = 0;
                    AnchorPoint = vec2(0.5, 1); Position = dim2(0.5, 0, 1, 0); Size = dim2(0, 18, 0, 13);
                    BackgroundColor3 = tint;
                })
                library:create( "UICorner" , { Parent = body; CornerRadius = dim(0, 3) })
                local hole = library:create( "Frame" , {
                    Parent = body; Name = "\0"; BorderSizePixel = 0;
                    AnchorPoint = vec2(0.5, 0.5); Position = dim2(0.5, 0, 0.5, 0); Size = dim2(0, 3, 0, 5);
                    BackgroundColor3 = rgb(14, 14, 16);
                })
                library:create( "UICorner" , { Parent = hole; CornerRadius = dim(1, 0) })
                return function(locked)
                    -- open = shackle lifted to the left
                    shackle.Position = locked and dim2(0.5, 0, 0, 0) or dim2(0.5, -5, 0, -4)
                    body.BackgroundTransparency = locked and 0 or 0.15
                end
            end

            -- corner brackets + number = one slot marker on the map
            local function bracket_marker(tint, number)
                local frame = library:create( "Frame" , {
                    Parent = items[ "overlay" ]; Name = "\0"; BackgroundTransparency = 1; Visible = false;
                    AnchorPoint = vec2(0.5, 0.5); Size = dim2(0, 30, 0, 30); ZIndex = 3;
                })
                for _, corner in { {0, 0}, {1, 0}, {0, 1}, {1, 1} } do
                    local x, y = corner[1], corner[2]
                    library:create( "Frame" , {
                        Parent = frame; Name = "\0"; BorderSizePixel = 0; BackgroundColor3 = tint; ZIndex = 3;
                        AnchorPoint = vec2(x, y); Position = dim2(x, 0, y, 0); Size = dim2(0, 10, 0, 3);
                    })
                    library:create( "Frame" , {
                        Parent = frame; Name = "\0"; BorderSizePixel = 0; BackgroundColor3 = tint; ZIndex = 3;
                        AnchorPoint = vec2(x, y); Position = dim2(x, 0, y, 0); Size = dim2(0, 3, 0, 10);
                    })
                end
                library:no_translate(library:create( "TextLabel" , {
                    Parent = frame; Name = "\0"; BackgroundTransparency = 1; ZIndex = 3;
                    FontFace = fonts.bold; Text = tostring(number); TextColor3 = tint; TextSize = 18;
                    TextStrokeTransparency = 0.4; Size = dim2(1, 0, 1, 0);
                }))
                return frame
            end

            local function world_marker(tint)
                local function neon(size)
                    local part = Instance.new("Part")
                    part.Name = "\0"
                    part.Shape = Enum.PartType.Cylinder
                    part.Material = Enum.Material.Neon
                    part.Color = tint
                    part.Size = size
                    part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
                    return part
                end
                return neon(vec3(0.2, 4, 4)), neon(vec3(30, 0.3, 0.3))
            end

            local function coords_text(position)
                if not position then return '<font color="rgb(110,110,115)">Not set</font>' end
                return string.format('<font color="rgb(90,130,255)">X %d</font>, <font color="rgb(240,70,70)">Z %d</font>',
                    floor(position.X + 0.5), floor(position.Z + 0.5))
            end

            local function save_flag()
                if not cfg.flag then return end
                local data = {}
                for index, slot in cfg.slots do
                    data[tostring(index)] = {
                        X = slot.position and slot.position.X, Y = slot.position and slot.position.Y,
                        Z = slot.position and slot.position.Z, Locked = slot.locked,
                    }
                end
                flags[cfg.flag] = data
            end

            local function paint_selection()
                for index, slot in cfg.slots do
                    local on = index == cfg.selected
                    library:tween(slot.card, {BackgroundColor3 = on and rgb(30, 30, 34) or rgb(20, 20, 23)})
                    slot.stroke.Transparency = on and 0.2 or 1
                    slot.marker.Size = on and dim2(0, 36, 0, 36) or dim2(0, 30, 0, 30)
                end
            end

            local function show_world(slot)
                local parent = ws.CurrentCamera or camera
                if slot.position and cfg.world_markers then
                    slot.ring.CFrame = cfr(slot.position + vec3(0, 0.1, 0)) * angle(0, 0, math.pi / 2)
                    slot.pillar.CFrame = cfr(slot.position + vec3(0, 15, 0)) * angle(0, 0, math.pi / 2)
                    slot.ring.Parent, slot.pillar.Parent = parent, parent
                else
                    slot.ring.Parent, slot.pillar.Parent = nil, nil
                end
            end

            for index = 1, cfg.count do
                local tint = slot_colors[(index - 1) % #slot_colors + 1]
                local slot = { index = index, tint = tint, locked = false, position = nil }
                slot.card = library:create( "TextButton" , {
                    Parent = items[ "slot_list" ];
                    Name = "\0";
                    AutoButtonColor = false;
                    Text = "";
                    LayoutOrder = index;
                    BorderSizePixel = 0;
                    Size = dim2(1, 0, 0, 62);
                    BackgroundColor3 = rgb(20, 20, 23);
                })
                library:create( "UICorner" , { Parent = slot.card; CornerRadius = dim(0, 6) })
                slot.stroke = library:create( "UIStroke" , { Parent = slot.card; Color = tint; Transparency = 1; ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
                local badge = library:create( "Frame" , {
                    Parent = slot.card; Name = "\0"; BorderSizePixel = 0;
                    Position = dim2(0, 8, 0, 9); Size = dim2(0, 26, 0, 26); BackgroundColor3 = rgb(36, 36, 40);
                })
                library:create( "UICorner" , { Parent = badge; CornerRadius = dim(0, 6) })
                library:no_translate(library:create( "TextLabel" , {
                    Parent = badge; Name = "\0"; BackgroundTransparency = 1; FontFace = fonts.bold;
                    Text = tostring(index); TextColor3 = rgb(255, 255, 255); TextSize = 22; Size = dim2(1, 0, 1, 0);
                }))
                library:create( "TextLabel" , {
                    Parent = slot.card; Name = "\0"; BackgroundTransparency = 1; FontFace = fonts.bold;
                    Text = cfg.slot_names[index] or ("Slot " .. index); TextColor3 = rgb(245, 245, 245); TextSize = 22;
                    TextXAlignment = Enum.TextXAlignment.Left; TextTruncate = Enum.TextTruncate.AtEnd;
                    Position = dim2(0, 42, 0, 9); Size = dim2(1, -76, 0, 26);
                })
                slot.coords = library:no_translate(library:create( "TextLabel" , {
                    Parent = slot.card; Name = "\0"; BackgroundTransparency = 1; FontFace = fonts.small; RichText = true;
                    Text = coords_text(nil); TextSize = 16; TextXAlignment = Enum.TextXAlignment.Left;
                    Position = dim2(0, 42, 0, 38); Size = dim2(1, -50, 0, 16);
                }))
                slot.paint_lock = lock_icon(slot.card, tint)
                slot.paint_lock(false)
                slot.lock_button = library:create( "TextButton" , {
                    Parent = slot.card; Name = "\0"; BackgroundTransparency = 1; Text = "";
                    AnchorPoint = vec2(1, 0); Position = dim2(1, 0, 0, 0); Size = dim2(0, 38, 0, 44); ZIndex = 2;
                })
                slot.marker = bracket_marker(tint, index)
                slot.ring, slot.pillar = world_marker(tint)

                slot.card.MouseButton1Click:Connect(function() cfg.select(index) end)
                slot.lock_button.MouseButton1Click:Connect(function() cfg.set_locked(index, not slot.locked) end)
                cfg.slots[index] = slot
            end

            -- ===== right: map list =====
            if has_maps then
                items[ "maps" ] = panel(dim2(0, 1000, 0, 60), dim2(0, 230, 1, -120))
                items[ "map_list" ] = library:create( "ScrollingFrame" , {
                    Parent = items[ "maps" ];
                    Name = "\0";
                    Active = true;
                    BackgroundTransparency = 1;
                    BorderSizePixel = 0;
                    Size = dim2(1, 0, 1, 0);
                    CanvasSize = dim2(0, 0, 0, 0);
                    AutomaticCanvasSize = Enum.AutomaticSize.Y;
                    ScrollBarThickness = 2;
                    ScrollBarImageColor3 = rgb(44, 44, 46);
                })
                library:create( "UIListLayout" , { Parent = items[ "map_list" ]; Padding = dim(0, 5); SortOrder = Enum.SortOrder.LayoutOrder })
                library:create( "UIPadding" , {
                    Parent = items[ "map_list" ];
                    PaddingTop = dim(0, 8); PaddingBottom = dim(0, 8); PaddingLeft = dim(0, 8); PaddingRight = dim(0, 8);
                })
            end
            cfg.map_buttons = {}

            function cfg.set_map(name, silent)
                cfg.map = name
                for map_name, button in cfg.map_buttons do
                    local on = map_name == name
                    library:tween(button, {BackgroundColor3 = on and themes.preset.accent or rgb(24, 24, 27), TextColor3 = on and rgb(255, 255, 255) or rgb(210, 210, 215)})
                end
                if not silent then task.spawn(cfg.on_map, name) end
            end

            function cfg.set_maps(list)
                if not items[ "map_list" ] then return end
                for _, button in cfg.map_buttons do button:Destroy() end
                cfg.map_buttons = {}
                for order, name in list do
                    local button = library:no_translate(library:create( "TextButton" , {
                        Parent = items[ "map_list" ];
                        Name = "\0";
                        AutoButtonColor = false;
                        FontFace = fonts.font;
                        Text = name;
                        TextColor3 = rgb(210, 210, 215);
                        TextSize = 20;
                        TextTruncate = Enum.TextTruncate.AtEnd;
                        LayoutOrder = order;
                        BorderSizePixel = 0;
                        Size = dim2(1, 0, 0, 40);
                        BackgroundColor3 = rgb(24, 24, 27);
                    }))
                    library:create( "UICorner" , { Parent = button; CornerRadius = dim(0, 5) })
                    button.MouseButton1Click:Connect(function() cfg.set_map(name) end)
                    cfg.map_buttons[name] = button
                end
                if cfg.map then cfg.set_map(cfg.map, true) end
            end

            -- ===== behaviour =====
            local function my_root()
                local character = lp.Character
                return character and character:FindFirstChild("HumanoidRootPart")
            end

            local function place_camera()
                if cfg.focus then items[ "camera" ].CFrame = map_camera(cfg.focus, cfg.extent, cfg.fov) end
            end

            function cfg.center(position)
                local root = my_root()
                cfg.focus = typeof(position) == "Vector3" and position or (root and root.Position) or cfg.focus or vec3()
                place_camera()
            end

            function cfg.select(index)
                if not cfg.slots[index] then return end
                cfg.selected = index
                paint_selection()
            end

            function cfg.set_slot(index, position, silent)
                local slot = cfg.slots[index]
                if not slot then return end
                slot.position = typeof(position) == "Vector3" and position or nil
                slot.coords.Text = coords_text(slot.position)
                show_world(slot)
                save_flag()
                if not silent then task.spawn(cfg.callback, index, slot.position) end
            end

            function cfg.get_slot(index)
                local slot = cfg.slots[index]
                return slot and { position = slot.position, locked = slot.locked } or nil
            end

            function cfg.get_slots()
                local list = {}
                for index, slot in cfg.slots do list[index] = { position = slot.position, locked = slot.locked } end
                return list
            end

            function cfg.set_locked(index, bool, silent)
                local slot = cfg.slots[index]
                if not slot then return end
                slot.locked = bool and true or false
                slot.paint_lock(slot.locked)
                save_flag()
                if not silent then task.spawn(cfg.on_lock, index, slot.locked) end
            end

            function cfg.add_tag(position, text, tint)
                local label = library:no_translate(library:create( "TextLabel" , {
                    Parent = items[ "overlay" ]; Name = "\0"; BackgroundTransparency = 1; ZIndex = 3; Visible = false;
                    FontFace = fonts.bold; Text = text; TextColor3 = tint or rgb(255, 255, 255); TextSize = 14;
                    TextStrokeTransparency = 0.3; AnchorPoint = vec2(0.5, 1); Size = dim2(0, 120, 0, 14);
                }))
                insert(cfg.tags, { position = position, label = label })
                return label
            end

            function cfg.clear_tags()
                for _, tag in cfg.tags do tag.label:Destroy() end
                table.clear(cfg.tags)
            end

            local loading = 0
            function cfg.refresh()
                loading = loading + 1
                local token = loading
                if not cfg.focus then cfg.center() end
                items[ "status" ].Text = "Loading map..."
                task.spawn(function()
                    local done = map_copy(items[ "world" ], cfg.focus or vec3(), cfg.radius, cfg.max_parts, function(progress)
                        items[ "status" ].Text = string.format("Loading map... %d%%", floor(progress * 100))
                    end, function() return token == loading end)
                    if done and token == loading then items[ "status" ].Text = "" end
                end)
            end

            function cfg.open() gui.Enabled = true end
            function cfg.close() gui.Enabled = false end
            function cfg.toggle() gui.Enabled = not gui.Enabled end

            -- title bar: drag to move / minimize = title bar only / maximize = fill the screen
            do
                local dragging, start, origin = false, nil, nil
                items[ "titlebar" ].InputBegan:Connect(function(input)
                    if is_press(input) then dragging, start, origin = true, input.Position, items[ "root" ].Position end
                end)
                library:connection(uis.InputChanged, function(input)
                    if dragging and is_move(input) then
                        local delta = input.Position - start
                        items[ "root" ].Position = dim2(origin.X.Scale, origin.X.Offset + delta.X, origin.Y.Scale, origin.Y.Offset + delta.Y)
                    end
                end)
                library:connection(uis.InputEnded, function(input)
                    if is_press(input) then dragging = false end
                end)
            end
            local minimized, maximized = false, false
            items[ "minimize" ].MouseButton1Click:Connect(function()
                minimized = not minimized
                items[ "map" ].Visible = not minimized
                items[ "slots" ].Visible = not minimized
                if items[ "maps" ] then items[ "maps" ].Visible = not minimized end
                items[ "window" ].Size = minimized and dim2(0, 790, 0, 34) or dim2(0, 790, 1, 0)
            end)
            items[ "maximize" ].MouseButton1Click:Connect(function()
                maximized = not maximized
                if maximized then
                    items[ "root" ].Position = dim2(0.5, 0, 0.5, 0)
                    items[ "scale" ].Scale = math.min((ws.CurrentCamera or camera).ViewportSize.X * 0.98 / width, (ws.CurrentCamera or camera).ViewportSize.Y * 0.96 / 620)
                else
                    fit()
                end
            end)
            items[ "close" ].MouseButton1Click:Connect(cfg.close)
            items[ "me" ].MouseButton1Click:Connect(function() cfg.center() end)
            items[ "reload" ].MouseButton1Click:Connect(function() cfg.center() cfg.refresh() end)

            -- map: click = set the selected slot (unless locked) / drag = pan / wheel = zoom
            do
                local press, last, moved = nil, nil, false
                local screen_point = gui_point
                items[ "map" ].InputBegan:Connect(function(input)
                    if is_press(input) then
                        press, last, moved = screen_point(input), screen_point(input), false
                    elseif input.UserInputType == Enum.UserInputType.MouseWheel then
                        cfg.extent = math.clamp(cfg.extent * (input.Position.Z > 0 and 0.85 or 1 / 0.85), 15, cfg.radius)
                        place_camera()
                    end
                end)
                library:connection(uis.InputChanged, function(input)
                    if press and is_move(input) then
                        local point = screen_point(input)
                        if (point - press).Magnitude > 6 then moved = true end
                        if moved and cfg.focus then
                            local delta = point - last
                            local per_pixel = cfg.extent * 2 / max(items[ "map" ].AbsoluteSize.Y, 1)
                            cfg.focus = cfg.focus - vec3(delta.X * per_pixel, 0, delta.Y * per_pixel)
                            place_camera()
                        end
                        last = point
                    end
                end)
                library:connection(uis.InputEnded, function(input)
                    if press and is_press(input) then
                        if not moved then cfg.pick_at(press) end
                        press = nil
                    end
                end)
            end

            function cfg.pick_at(point)
                local slot = cfg.slots[cfg.selected]
                if not slot or slot.locked then return nil end
                local position = map_ray(items[ "map" ], items[ "camera" ].CFrame, cfg.fov, items[ "world" ], point)
                if position then cfg.set_slot(cfg.selected, position) end
                return position
            end

            -- markers / tags follow the camera; world rings pulse
            library:connection(run.RenderStepped, function()
                if not gui.Enabled then return end
                local view = items[ "camera" ].CFrame
                local scale = max(items[ "scale" ].Scale, 0.01) -- overlay offsets are pre-UIScale pixels
                local pulse = 0.25 + math.sin(os.clock() * 4) * 0.15
                for _, slot in cfg.slots do
                    local point = slot.position and map_project(items[ "map" ], view, cfg.fov, slot.position)
                    slot.marker.Visible = point ~= nil and items[ "map" ].Visible
                    if point then slot.marker.Position = dim2(0, point.X / scale, 0, point.Y / scale) end
                    if slot.ring.Parent then slot.ring.Transparency = pulse end
                end
                for _, tag in cfg.tags do
                    local point = map_project(items[ "map" ], view, cfg.fov, tag.position)
                    tag.label.Visible = point ~= nil and items[ "map" ].Visible
                    if point then tag.label.Position = dim2(0, point.X / scale, 0, point.Y / scale - 4) end
                end
            end)

            function cfg.destroy()
                loading = loading + 1
                for _, slot in cfg.slots do slot.ring:Destroy() slot.pillar:Destroy() end
                gui:Destroy()
                local index = table.find(library.holograms, cfg)
                if index then table.remove(library.holograms, index) end
            end
            insert(library.holograms, cfg)

            if cfg.flag then
                config_flags[cfg.flag] = function(data)
                    if type(data) ~= "table" then return end
                    for key, value in data do
                        local index = tonumber(key)
                        if index and type(value) == "table" then
                            if tonumber(value.X) and tonumber(value.Z) then
                                cfg.set_slot(index, vec3(value.X, tonumber(value.Y) or 0, value.Z), true)
                            end
                            cfg.set_locked(index, value.Locked == true, true)
                        end
                    end
                end
            end

            cfg.set_maps(cfg.maps)
            paint_selection()
            cfg.center(options.focus)
            cfg.refresh()

            return setmetatable(cfg, library)
        end

        function library:label(options)
            local cfg = {
                enabled = options.enabled or nil,
                name = options.name or "Toggle",
                seperator = options.seperator or options.Seperator or false;
                info = options.info or nil; 

                items = {};
            }

            local items = cfg.items; do 
                items[ "label" ] = library:create( "TextButton" , {
                    FontFace = fonts.small;
                    TextColor3 = rgb(0, 0, 0);
                    BorderColor3 = rgb(0, 0, 0);
                    Text = "";
                    Parent = self.items[ "elements" ];
                    Name = "\0";
                    BackgroundTransparency = 1;
                    Size = dim2(1, 0, 0, 0);
                    BorderSizePixel = 0;
                    AutomaticSize = Enum.AutomaticSize.Y;
                    TextSize = 14;
                    BackgroundColor3 = rgb(255, 255, 255)
                });
                
                items[ "name" ] = library:create( "TextLabel" , {
                    FontFace = fonts.font;
                    TextColor3 = rgb(245, 245, 245);
                    BorderColor3 = rgb(0, 0, 0);
                    Text = cfg.name;
                    Parent = items[ "label" ];
                    Name = "\0";
                    Size = dim2(1, 0, 0, 0);
                    BackgroundTransparency = 1;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    BorderSizePixel = 0;
                    AutomaticSize = Enum.AutomaticSize.XY;
                    TextSize = 16;
                    BackgroundColor3 = rgb(255, 255, 255)
                });

                if cfg.info then 
                    items[ "info" ] = library:create( "TextLabel" , {
                        FontFace = fonts.small;
                        TextColor3 = rgb(130, 130, 130);
                        BorderColor3 = rgb(0, 0, 0);
                        TextWrapped = true;
                        Text = cfg.info;
                        Parent = items[ "label" ];
                        Name = "\0";
                        Position = dim2(0, 5, 0, 22);
                        LineHeight = 1.15;
                        Size = dim2(1, -10, 0, 0);
                        BackgroundTransparency = 1;
                        TextXAlignment = Enum.TextXAlignment.Left;
                        BorderSizePixel = 0;
                        AutomaticSize = Enum.AutomaticSize.XY;
                        TextSize = 16;
                        BackgroundColor3 = rgb(255, 255, 255)
                    });
                end 
                
                library:create( "UIPadding" , {
                    Parent = items[ "name" ];
                    PaddingRight = dim(0, 5);
                    PaddingLeft = dim(0, 5)
                });
                
                items[ "right_components" ] = library:create( "Frame" , {
                    Parent = items[ "label" ];
                    Name = "\0";
                    Position = dim2(1, 0, 0, 0);
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(0, 0, 1, 0);
                    BorderSizePixel = 0;
                    BackgroundColor3 = rgb(255, 255, 255)
                });
                
                library:create( "UIListLayout" , {
                    FillDirection = Enum.FillDirection.Horizontal;
                    HorizontalAlignment = Enum.HorizontalAlignment.Right;
                    Parent = items[ "right_components" ];
                    Padding = dim(0, 9);
                    SortOrder = Enum.SortOrder.LayoutOrder
                });                
            end 

            if cfg.seperator then 
                library:create( "Frame" , {
                    AnchorPoint = vec2(0, 1);
                    Parent = self.items[ "elements" ];
                    Position = dim2(0, 0, 1, 0);
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(1, 1, 0, 1);
                    BorderSizePixel = 0;
                    BackgroundColor3 = rgb(36, 36, 37)
                });
            end 

            library:searchable(self, cfg.name, items[ "label" ])
            return setmetatable(cfg, library)
        end 
        
        function library:colorpicker(options) 
            local cfg = {
                name = options.name or "Color", 
                flag = options.flag or library:next_flag(),

                color = options.color or color(1, 1, 1), -- Default to white color if not provided
                alpha = options.alpha and 1 - options.alpha or 0,
                
                open = false, 
                callback = options.callback or function() end,
                items = {};

                seperator = options.seperator or options.Seperator or false;
            }

            local dragging_sat = false 
            local dragging_hue = false 
            local dragging_alpha = false 

            local h, s, v = cfg.color:ToHSV() 
            local a = cfg.alpha 

            flags[cfg.flag] = {Color = cfg.color, Transparency = cfg.alpha}

            local label; 
            if not self.items.right_components then 
                label = self:label({name = cfg.name, seperator = cfg.seperator})
            end

            local items = cfg.items; do 
                -- Component
                    items[ "colorpicker" ] = library:create( "TextButton" , {
                        FontFace = fonts.small;
                        TextColor3 = rgb(0, 0, 0);
                        BorderColor3 = rgb(0, 0, 0);
                        Text = "";
                        AutoButtonColor = false;
                        AnchorPoint = vec2(1, 0);
                        Parent = label and label.items.right_components or self.items[ "right_components" ];
                        Name = "\0";
                        Position = dim2(1, 0, 0, 0);
                        Size = dim2(0, 16, 0, 16);
                        BorderSizePixel = 0;
                        TextSize = 14;
                        BackgroundColor3 = rgb(54, 31, 184)
                    });
                    
                    library:create( "UICorner" , {
                        Parent = items[ "colorpicker" ];
                        CornerRadius = dim(0, 4)
                    });
                    
                    items[ "colorpicker_inline" ] = library:create( "Frame" , {
                        Parent = items[ "colorpicker" ];
                        Size = dim2(1, -2, 1, -2);
                        Name = "\0";
                        BorderMode = Enum.BorderMode.Inset;
                        BorderColor3 = rgb(0, 0, 0);
                        Position = dim2(0, 1, 0, 1);
                        BorderSizePixel = 0;
                        BackgroundColor3 = rgb(54, 31, 184)
                    });
                    
                    library:create( "UICorner" , {
                        Parent = items[ "colorpicker_inline" ];
                        CornerRadius = dim(0, 4)
                    });
                    
                    library:create( "UIGradient" , {
                        Color = rgbseq{rgbkey(0, rgb(211, 211, 211)), rgbkey(1, rgb(211, 211, 211))};
                        Parent = items[ "colorpicker_inline" ]
                    });         
                --
                
                -- Colorpicker
                    items[ "colorpicker_holder" ] = library:create( "Frame" , {
                        Parent = library[ "other" ];
                        Name = "\0";
                        Position = dim2(0.20000000298023224, 20, 0.296999990940094, 0);
                        BorderColor3 = rgb(0, 0, 0);
                        Size = dim2(0, 166, 0, 197);
                        BorderSizePixel = 0;
                        Visible = true;
                        BackgroundColor3 = rgb(25, 25, 29)
                    });

                    items[ "colorpicker_fade" ] = library:create( "Frame" , {
                        Parent = items[ "colorpicker_holder" ];
                        Name = "\0";
                        BackgroundTransparency = 0;
                        Position = dim2(0, 0, 0, 0);
                        BorderColor3 = rgb(0, 0, 0);
                        Size = dim2(1, 0, 1, 0);
                        BorderSizePixel = 0;
                        ZIndex = 100;
                        BackgroundColor3 = rgb(25, 25, 29)
                    });
                    
                    items[ "colorpicker_components" ] = library:create( "Frame" , {
                        Parent = items[ "colorpicker_holder" ];
                        Name = "\0";
                        Position = dim2(0, 1, 0, 1);
                        BorderColor3 = rgb(0, 0, 0);
                        Size = dim2(1, -2, 1, -2);
                        BorderSizePixel = 0;
                        BackgroundColor3 = rgb(22, 22, 24)
                    });
                    
                    library:create( "UICorner" , {
                        Parent = items[ "colorpicker_components" ];
                        CornerRadius = dim(0, 6)
                    });
                    
                    items[ "saturation_holder" ] = library:create( "Frame" , {
                        Parent = items[ "colorpicker_components" ];
                        Name = "\0";
                        Position = dim2(0, 7, 0, 7);
                        BorderColor3 = rgb(0, 0, 0);
                        Size = dim2(1, -14, 1, -80);
                        BorderSizePixel = 0;
                        BackgroundColor3 = rgb(255, 39, 39)
                    });
                    
                    items[ "sat" ] = library:create( "TextButton" , {
                        Parent = items[ "saturation_holder" ];
                        Name = "\0";
                        Size = dim2(1, 0, 1, 0);
                        Text = "";
                        AutoButtonColor = false;
                        BorderColor3 = rgb(0, 0, 0);
                        ZIndex = 2;
                        BorderSizePixel = 0;
                        BackgroundColor3 = rgb(255, 255, 255)
                    });
                    
                    library:create( "UICorner" , {
                        Parent = items[ "sat" ];
                        CornerRadius = dim(0, 4)
                    });
                    
                    library:create( "UIGradient" , {
                        Rotation = 270;
                        Transparency = numseq{numkey(0, 0), numkey(1, 1)};
                        Parent = items[ "sat" ];
                        Color = rgbseq{rgbkey(0, rgb(0, 0, 0)), rgbkey(1, rgb(0, 0, 0))}
                    });
                    
                    items[ "val" ] = library:create( "Frame" , {
                        Name = "\0";
                        Parent = items[ "saturation_holder" ];
                        BorderColor3 = rgb(0, 0, 0);
                        Size = dim2(1, 0, 1, 0);
                        BorderSizePixel = 0;
                        BackgroundColor3 = rgb(255, 255, 255)
                    });
                    
                    library:create( "UIGradient" , {
                        Parent = items[ "val" ];
                        Transparency = numseq{numkey(0, 0), numkey(1, 1)}
                    });
                    
                    library:create( "UICorner" , {
                        Parent = items[ "val" ];
                        CornerRadius = dim(0, 4)
                    });
                    
                    library:create( "UICorner" , {
                        Parent = items[ "saturation_holder" ];
                        CornerRadius = dim(0, 4)
                    });
                    
                    items[ "satvalpicker" ] = library:create( "TextButton" , {
                        BorderColor3 = rgb(0, 0, 0);
                        AutoButtonColor = false;
                        Text = "";
                        AnchorPoint = vec2(0, 1);
                        Parent = items[ "saturation_holder" ];
                        Name = "\0";
                        Position = dim2(0, 0, 4, 0);
                        Size = dim2(0, 8, 0, 8);
                        ZIndex = 5;
                        BorderSizePixel = 0;
                        BackgroundColor3 = rgb(255, 0, 0)
                    });
                    
                    library:create( "UICorner" , {
                        Parent = items[ "satvalpicker" ];
                        CornerRadius = dim(0, 9999)
                    });
                    
                    library:create( "UIStroke" , {
                        Color = rgb(255, 255, 255);
                        Parent = items[ "satvalpicker" ];
                        ApplyStrokeMode = Enum.ApplyStrokeMode.Border;
                    });
                    
                    items[ "hue_gradient" ] = library:create( "TextButton" , {
                        Parent = items[ "colorpicker_components" ];
                        Name = "\0";
                        Position = dim2(0, 10, 1, -64);
                        BorderColor3 = rgb(0, 0, 0);
                        Size = dim2(1, -20, 0, 8);
                        BorderSizePixel = 0;
                        BackgroundColor3 = rgb(255, 255, 255);
                        AutoButtonColor = false;
                        Text = "";
                    });
                    
                    library:create( "UIGradient" , {
                        Color = rgbseq{rgbkey(0, rgb(255, 0, 0)), rgbkey(0.17, rgb(255, 255, 0)), rgbkey(0.33, rgb(0, 255, 0)), rgbkey(0.5, rgb(0, 255, 255)), rgbkey(0.67, rgb(0, 0, 255)), rgbkey(0.83, rgb(255, 0, 255)), rgbkey(1, rgb(255, 0, 0))};
                        Parent = items[ "hue_gradient" ]
                    });
                    
                    library:create( "UICorner" , {
                        Parent = items[ "hue_gradient" ];
                        CornerRadius = dim(0, 6)
                    });
                    
                    items[ "hue_picker" ] = library:create( "TextButton" , {
                        BorderColor3 = rgb(0, 0, 0);
                        AutoButtonColor = false;
                        Text = "";
                        AnchorPoint = vec2(0, 0.5);
                        Parent = items[ "hue_gradient" ];
                        Name = "\0";
                        Position = dim2(0, 0, 0.5, 0);
                        Size = dim2(0, 8, 0, 8);
                        ZIndex = 5;
                        BorderSizePixel = 0;
                        BackgroundColor3 = rgb(255, 0, 0)
                    });
                    
                    library:create( "UICorner" , {
                        Parent = items[ "hue_picker" ];
                        CornerRadius = dim(0, 9999)
                    });
                    
                    library:create( "UIStroke" , {
                        Color = rgb(255, 255, 255);
                        Parent = items[ "hue_picker" ];
                        ApplyStrokeMode = Enum.ApplyStrokeMode.Border;
                    });
                    
                    items[ "alpha_gradient" ] = library:create( "TextButton" , {
                        Parent = items[ "colorpicker_components" ];
                        Name = "\0";
                        Position = dim2(0, 10, 1, -46);
                        BorderColor3 = rgb(0, 0, 0);
                        Size = dim2(1, -20, 0, 8);
                        BorderSizePixel = 0;
                        BackgroundColor3 = rgb(25, 25, 29);
                        AutoButtonColor = false;
                        Text = "";
                    });
                    
                    library:create( "UICorner" , {
                        Parent = items[ "alpha_gradient" ];
                        CornerRadius = dim(0, 6)
                    });
                    
                    items[ "alpha_picker" ] = library:create( "TextButton" , {
                        BorderColor3 = rgb(0, 0, 0);
                        AutoButtonColor = false;
                        Text = "";
                        AnchorPoint = vec2(0, 0.5);
                        Parent = items[ "alpha_gradient" ];
                        Name = "\0";
                        Position = dim2(1, 0, 0.5, 0);
                        Size = dim2(0, 8, 0, 8);
                        ZIndex = 5;
                        BorderSizePixel = 0;
                        BackgroundColor3 = rgb(255, 0, 0)
                    });
                    
                    library:create( "UICorner" , {
                        Parent = items[ "alpha_picker" ];
                        CornerRadius = dim(0, 9999)
                    });
                    
                    library:create( "UIStroke" , {
                        Color = rgb(255, 255, 255);
                        ApplyStrokeMode = Enum.ApplyStrokeMode.Border;
                        Parent = items[ "alpha_picker" ]
                    });
                    
                    library:create( "UIGradient" , {
                        Color = rgbseq{rgbkey(0, rgb(0, 0, 0)), rgbkey(1, rgb(255, 255, 255))};
                        Parent = items[ "alpha_gradient" ]
                    });
                    
                    items[ "alpha_indicator" ] = library:create( "ImageLabel" , {
                        ScaleType = Enum.ScaleType.Tile;
                        BorderColor3 = rgb(0, 0, 0);
                        Parent = items[ "alpha_gradient" ];
                        Image = "rbxassetid://18274452449";
                        BackgroundTransparency = 1;
                        Name = "\0";
                        Size = dim2(1, 0, 1, 0);
                        TileSize = dim2(0, 6, 0, 6);
                        BorderSizePixel = 0;
                        BackgroundColor3 = rgb(0, 0, 0)
                    });
                    
                    library:create( "UIGradient" , {
                        Color = rgbseq{rgbkey(0, rgb(112, 112, 112)), rgbkey(1, rgb(255, 0, 0))};
                        Transparency = numseq{numkey(0, 0.8062499761581421), numkey(1, 0)};
                        Parent = items[ "alpha_indicator" ]
                    });
                    
                    library:create( "UICorner" , {
                        Parent = items[ "alpha_indicator" ];
                        CornerRadius = dim(0, 6)
                    });
                    
                    library:create( "UIGradient" , {
                        Rotation = 90;
                        Parent = items[ "colorpicker_components" ];
                        Color = rgbseq{rgbkey(0, rgb(255, 255, 255)), rgbkey(1, rgb(66, 66, 66))}
                    });

                    items[ "input" ] = library:create( "TextBox" , {
                        FontFace = fonts.small;
                        AnchorPoint = vec2(1, 1);
                        Text = "";
                        Parent = items[ "colorpicker_components" ];
                        Name = "\0";
                        TextTruncate = Enum.TextTruncate.AtEnd;
                        BorderSizePixel = 0;
                        PlaceholderColor3 = rgb(255, 255, 255);
                        CursorPosition = -1;
                        ClearTextOnFocus = false;
                        TextSize = 14;
                        BackgroundColor3 = rgb(255, 255, 255);
                        TextColor3 = rgb(72, 72, 72);
                        BorderColor3 = rgb(0, 0, 0);
                        Position = dim2(1, -8, 1, -11);
                        Size = dim2(1, -16, 0, 18);
                        BackgroundColor3 = rgb(33, 33, 35)
                    }); 
                    
                    library:create( "UICorner" , {
                        Parent = items[ "input" ];
                        CornerRadius = dim(0, 3)
                    });
                    
                    items[ "UICorenr" ] = library:create( "UICorner" , { -- fire misstypo (im not fixing this RAWR)
                        Parent = items[ "colorpicker_holder" ];
                        Name = "\0";
                        CornerRadius = dim(0, 4)
                    });
                --                  
            end;

            function cfg.set_visible(bool)
                items[ "colorpicker_fade" ].BackgroundTransparency = 0
                items[ "colorpicker_holder" ].Parent = bool and library[ "items" ] or library[ "other" ]
                items[ "colorpicker_holder" ].Position = library:below(items[ "colorpicker" ], -14)

                library:tween(items[ "colorpicker_fade" ], {BackgroundTransparency = 1}, Enum.EasingStyle.Quad, 0.4)
                library:tween(items[ "colorpicker_holder" ], {Position = library:below(items[ "colorpicker" ], 6)})
                
                if not (self.sanity and library.current_open == self and self.open) then 
                    library:close_element(cfg)
                end
            end

            function cfg.set(color, alpha)
                if type(color) == "boolean" then 
                    return
                end 

                if color then 
                    h, s, v = color:ToHSV()
                end
                
                if alpha then 
                    a = alpha
                end 
                
                local Color = hsv(h, s, v)

                -- Ok so quick story, should I cache any of this? no...?? anyways I know this code is very bad but its your fault for buying a ui with animations (on a serious note im too lazy to make this look nice)
                -- Also further note, yeah I kind of did this scale_factor * size-valuesize.plane because then I would have to do tomfoolery to make it clip properly.
                library:tween(items[ "hue_picker" ], {Position = dim2(0, (items[ "hue_gradient" ].AbsoluteSize.X - items[ "hue_picker" ].AbsoluteSize.X) * h, 0.5, 0)}, Enum.EasingStyle.Linear, 0.05)
                library:tween(items[ "alpha_picker" ], {Position = dim2(0, (items[ "alpha_gradient" ].AbsoluteSize.X - items[ "alpha_picker" ].AbsoluteSize.X) * (1 - a), 0.5, 0)}, Enum.EasingStyle.Linear, 0.05)
                library:tween(items[ "satvalpicker" ], {Position = dim2(0, s * (items[ "saturation_holder" ].AbsoluteSize.X - items[ "satvalpicker" ].AbsoluteSize.X), 1, 1 - v * (items[ "saturation_holder" ].AbsoluteSize.Y - items[ "satvalpicker" ].AbsoluteSize.Y))}, Enum.EasingStyle.Linear, 0.05)

                items[ "alpha_indicator" ]:FindFirstChildOfClass("UIGradient").Color = rgbseq{rgbkey(0, rgb(112, 112, 112)), rgbkey(1, hsv(h, 1, 1))}; -- shit code
                
                items[ "colorpicker" ].BackgroundColor3 = Color
                items[ "colorpicker_inline" ].BackgroundColor3 = Color
                items[ "saturation_holder" ].BackgroundColor3 = hsv(h, 1, 1)

                items[ "hue_picker" ].BackgroundColor3 = hsv(h, 1, 1)
                items[ "alpha_picker" ].BackgroundColor3 = hsv(h, 1, 1 - a)
                items[ "satvalpicker" ].BackgroundColor3 = hsv(h, s, v)

                flags[cfg.flag] = {
                    Color = Color;
                    Transparency = a 
                }
                
                local color = items[ "colorpicker" ].BackgroundColor3
                items[ "input" ].Text = string.format("%s, %s, %s, ", library:round(color.R * 255), library:round(color.G * 255), library:round(color.B * 255))
                items[ "input" ].Text ..= library:round(1 - a, 0.01)
                
                cfg.callback(Color, a)
            end
            
            function cfg.update_color() 
                local mouse = uis:GetMouseLocation() 
                local offset = vec2(mouse.X, mouse.Y - gui_offset) 

                if dragging_sat then	
                    s = math.clamp((offset - items["sat"].AbsolutePosition).X / items["sat"].AbsoluteSize.X, 0, 1)
                    v = 1 - math.clamp((offset - items["sat"].AbsolutePosition).Y / items["sat"].AbsoluteSize.Y, 0, 1)
                elseif dragging_hue then
                    h = math.clamp((offset - items[ "hue_gradient" ].AbsolutePosition).X / items[ "hue_gradient" ].AbsoluteSize.X, 0, 1)
                elseif dragging_alpha then
                    a = 1 - math.clamp((offset - items[ "alpha_gradient" ].AbsolutePosition).X / items[ "alpha_gradient" ].AbsoluteSize.X, 0, 1)
                end

                cfg.set()
            end

            items[ "colorpicker" ].MouseButton1Click:Connect(function()
                cfg.open = not cfg.open 

                cfg.set_visible(cfg.open)            
            end)

            library:connection(uis.InputChanged, function(input)
                if (dragging_sat or dragging_hue or dragging_alpha) and is_move(input) then
                    cfg.update_color() 
                end
            end)

            library:connection(uis.InputEnded, function(input)
                if is_press(input) then
                    dragging_sat = false
                    dragging_hue = false
                    dragging_alpha = false
                end
            end)    

            items[ "alpha_gradient" ].MouseButton1Down:Connect(function()
                dragging_alpha = true 
            end)
            
            items[ "hue_gradient" ].MouseButton1Down:Connect(function()
                dragging_hue = true 
            end)
            
            items[ "sat" ].MouseButton1Down:Connect(function()
                dragging_sat = true  
            end)

            items[ "input" ].FocusLost:Connect(function()
                local text = items[ "input" ].Text
                local r, g, b, a = library:convert(text)
                
                if r and g and b and a then 
                    cfg.set(rgb(r, g, b), 1 - a)
                end 
            end)

            items[ "input" ].Focused:Connect(function()
                library:tween(items[ "input" ], {TextColor3 = rgb(245, 245, 245)})
            end)

            items[ "input" ].FocusLost:Connect(function()
                library:tween(items[ "input" ], {TextColor3 = rgb(72, 72, 72)})
            end)
            
            cfg.set(cfg.color, cfg.alpha)
            config_flags[cfg.flag] = cfg.set

            return setmetatable(cfg, library)
        end 

        function library:textbox(options) 
            local cfg = {
                name = options.name or "TextBox",
                placeholder = options.placeholder or options.placeholdertext or options.holder or options.holdertext or "type here...",
                default = options.default or "",
                flag = options.flag or library:next_flag(),
                callback = options.callback or function() end,
                visible = options.visible or true,
                items = {};
            }

            flags[cfg.flag] = cfg.default

            local items = cfg.items; do 
                items[ "textbox" ] = library:create( "TextButton" , {
                    LayoutOrder = -1;
                    FontFace = fonts.font;
                    TextColor3 = rgb(0, 0, 0);
                    BorderColor3 = rgb(0, 0, 0);
                    Text = "";
                    Parent = self.items[ "elements" ];
                    Name = "\0";
                    BackgroundTransparency = 1;
                    Size = dim2(1, 0, 0, 0);
                    BorderSizePixel = 0;
                    AutomaticSize = Enum.AutomaticSize.Y;
                    TextSize = 14;
                    BackgroundColor3 = rgb(255, 255, 255)
                });
                
                items[ "name" ] = library:create( "TextLabel" , {
                    FontFace = fonts.font;
                    TextColor3 = rgb(245, 245, 245);
                    BorderColor3 = rgb(0, 0, 0);
                    Text = cfg.name;
                    Parent = items[ "textbox" ];
                    Name = "\0";
                    Size = dim2(1, 0, 0, 0);
                    BackgroundTransparency = 1;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    BorderSizePixel = 0;
                    AutomaticSize = Enum.AutomaticSize.XY;
                    TextSize = 16;
                    BackgroundColor3 = rgb(255, 255, 255)
                });
                
                library:create( "UIPadding" , {
                    Parent = items[ "name" ];
                    PaddingRight = dim(0, 5);
                    PaddingLeft = dim(0, 5)
                });
                
                items[ "right_components" ] = library:create( "Frame" , {
                    Parent = items[ "textbox" ];
                    Name = "\0";
                    BackgroundTransparency = 1;
                    Position = dim2(0, 4, 0, 19);
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(1, 0, 0, 12);
                    BorderSizePixel = 0;
                    BackgroundColor3 = rgb(255, 255, 255)
                });
                
                library:create( "UIListLayout" , {
                    Parent = items[ "right_components" ];
                    Padding = dim(0, 7);
                    SortOrder = Enum.SortOrder.LayoutOrder;
                    FillDirection = Enum.FillDirection.Horizontal
                });
                
                items[ "input" ] = library:create( "TextBox" , {
                    FontFace = fonts.small;
                    Text = "";
                    PlaceholderText = cfg.placeholder;
                    Parent = items[ "right_components" ];
                    Name = "\0";
                    TextTruncate = Enum.TextTruncate.AtEnd;
                    BorderSizePixel = 0;
                    PlaceholderColor3 = rgb(100, 100, 104);
                    CursorPosition = -1;
                    ClearTextOnFocus = false;
                    TextSize = 14;
                    BackgroundColor3 = rgb(255, 255, 255);
                    TextColor3 = rgb(72, 72, 72);
                    BorderColor3 = rgb(0, 0, 0);
                    Position = dim2(1, 0, 0, 0);
                    Size = dim2(1, -4, 0, 30);
                    BackgroundColor3 = rgb(33, 33, 35)
                }); 

                library:create( "UICorner" , {
                    Parent = items[ "input" ];
                    CornerRadius = dim(0, 3)
                });                
                
                library:create( "UIPadding" , {
                    Parent = items[ "right_components" ];
                    PaddingTop = dim(0, 4);
                    PaddingRight = dim(0, 4)
                });
            end 
            
            function cfg.set(text) 
                flags[cfg.flag] = text

                items[ "input" ].Text = text

                cfg.callback(text)
            end 
            
            items[ "input" ]:GetPropertyChangedSignal("Text"):Connect(function()
                cfg.set(items[ "input" ].Text) 
            end)

            items[ "input" ].Focused:Connect(function()
                library:tween(items[ "input" ], {TextColor3 = rgb(245, 245, 245)})
            end)

            items[ "input" ].FocusLost:Connect(function()
                library:tween(items[ "input" ], {TextColor3 = rgb(72, 72, 72)})
            end)
                
            if cfg.default then 
                cfg.set(cfg.default) 
            end

            config_flags[cfg.flag] = cfg.set

            library:searchable(self, cfg.name, items[ "textbox" ])
            return setmetatable(cfg, library)
        end

        function library:keybind(options) 
            local cfg = {
                flag = options.flag or library:next_flag(),
                callback = options.callback or function() end,
                name = options.name or nil, 
                ignore_key = options.ignore or false, 

                key = options.key or nil, 
                mode = options.mode or "Toggle",
                active = options.default or false, 

                open = false,
                binding = nil, 

                hold_instances = {},
                items = {};
            }

            flags[cfg.flag] = {
                mode = cfg.mode,
                key = cfg.key, 
                active = cfg.active
            }

            local items = cfg.items; do 
                -- Component
                    items[ "keybind_element" ] = library:create( "TextButton" , {
                        FontFace = fonts.font;
                        TextColor3 = rgb(0, 0, 0);
                        BorderColor3 = rgb(0, 0, 0);
                        Text = "";
                        Parent = self.items[ "elements" ];
                        Name = "\0";
                        BackgroundTransparency = 1;
                        Size = dim2(1, 0, 0, 0);
                        BorderSizePixel = 0;
                        AutomaticSize = Enum.AutomaticSize.Y;
                        TextSize = 14;
                        BackgroundColor3 = rgb(255, 255, 255)
                    });
                    
                    items[ "name" ] = library:create( "TextLabel" , {
                        FontFace = fonts.font;
                        TextColor3 = rgb(245, 245, 245);
                        BorderColor3 = rgb(0, 0, 0);
                        Text = cfg.name;
                        Parent = items[ "keybind_element" ];
                        Name = "\0";
                        Size = dim2(1, 0, 0, 0);
                        BackgroundTransparency = 1;
                        TextXAlignment = Enum.TextXAlignment.Left;
                        BorderSizePixel = 0;
                        AutomaticSize = Enum.AutomaticSize.XY;
                        TextSize = 16;
                        BackgroundColor3 = rgb(255, 255, 255)
                    });
                    
                    library:create( "UIPadding" , {
                        Parent = items[ "name" ];
                        PaddingRight = dim(0, 5);
                        PaddingLeft = dim(0, 5)
                    });
                    
                    items[ "right_components" ] = library:create( "Frame" , {
                        Parent = items[ "keybind_element" ];
                        Name = "\0";
                        Position = dim2(1, 0, 0, 0);
                        BorderColor3 = rgb(0, 0, 0);
                        Size = dim2(0, 0, 1, 0);
                        BorderSizePixel = 0;
                        BackgroundColor3 = rgb(255, 255, 255)
                    });
                    
                    library:create( "UIListLayout" , {
                        FillDirection = Enum.FillDirection.Horizontal;
                        HorizontalAlignment = Enum.HorizontalAlignment.Right;
                        Parent = items[ "right_components" ];
                        Padding = dim(0, 7);
                        SortOrder = Enum.SortOrder.LayoutOrder
                    });
                    
                    items[ "keybind_holder" ] = library:create( "TextButton" , {
                        FontFace = fonts.font;
                        TextColor3 = rgb(0, 0, 0);
                        BorderColor3 = rgb(0, 0, 0);
                        Text = "";
                        Parent = items[ "right_components" ];
                        AutoButtonColor = false;
                        AnchorPoint = vec2(1, 0);
                        Size = dim2(0, 0, 0, 16);
                        Name = "\0";
                        Position = dim2(1, 0, 0, 0);
                        BorderSizePixel = 0;
                        AutomaticSize = Enum.AutomaticSize.X;
                        TextSize = 14;
                        BackgroundColor3 = rgb(33, 33, 35)
                    });
                    
                    library:create( "UICorner" , {
                        Parent = items[ "keybind_holder" ];
                        CornerRadius = dim(0, 4)
                    });
                    
                    items[ "key" ] = library:create( "TextLabel" , {
                        FontFace = fonts.small;
                        TextColor3 = rgb(86, 86, 87);
                        BorderColor3 = rgb(0, 0, 0);
                        Text = "NONE";
                        Parent = items[ "keybind_holder" ];
                        Name = "\0";
                        Size = dim2(1, -12, 0, 0);
                        BackgroundTransparency = 1;
                        TextXAlignment = Enum.TextXAlignment.Left;
                        BorderSizePixel = 0;
                        AutomaticSize = Enum.AutomaticSize.XY;
                        TextSize = 14;
                        BackgroundColor3 = rgb(255, 255, 255)
                    });
                    
                    library:create( "UIPadding" , {
                        Parent = items[ "key" ];
                        PaddingTop = dim(0, 1);
                        PaddingRight = dim(0, 5);
                        PaddingLeft = dim(0, 5)
                    });                                  
                -- 
                
                -- Mode Holder
                    items[ "dropdown" ] = library:create( "Frame" , {
                        BorderColor3 = rgb(0, 0, 0);
                        Parent = library.items;
                        Name = "\0";
                        BackgroundTransparency = 1;
                        Position = dim2(0, 0, 0, 0);
                        Size = dim2(0, 0, 0, 0);
                        BorderSizePixel = 0;
                        AutomaticSize = Enum.AutomaticSize.X;
                        BackgroundColor3 = rgb(0, 0, 0)
                    });
                    
                    items[ "inline" ] = library:create( "Frame" , {
                        Parent = items[ "dropdown" ];
                        Size = dim2(1, 0, 1, 0);
                        Name = "\0";
                        ClipsDescendants = true;
                        BorderColor3 = rgb(0, 0, 0);
                        BorderSizePixel = 0;
                        BackgroundColor3 = rgb(22, 22, 24)
                    });
                    
                    library:create( "UIPadding" , {
                        PaddingBottom = dim(0, 6);
                        PaddingTop = dim(0, 3);
                        PaddingLeft = dim(0, 3);
                        Parent = items[ "inline" ]
                    });
                    
                    library:create( "UIListLayout" , {
                        Parent = items[ "inline" ];
                        Padding = dim(0, 5);
                        SortOrder = Enum.SortOrder.LayoutOrder
                    });
                    
                    library:create( "UICorner" , {
                        Parent = items[ "inline" ];
                        CornerRadius = dim(0, 4)
                    });
                    
                    local options = {"Hold", "Toggle", "Always"}
                    
                    cfg.y_size = 20
                    for _, option in options do                        
                        local name = library:create( "TextButton" , {
                            FontFace = fonts.small;
                            TextColor3 = rgb(72, 72, 73);
                            BorderColor3 = rgb(0, 0, 0);
                            Text = option;
                            Parent = items[ "inline" ];
                            Name = "\0";
                            Size = dim2(0, 0, 0, 0);
                            BackgroundTransparency = 1;
                            TextXAlignment = Enum.TextXAlignment.Left;
                            BorderSizePixel = 0;
                            AutomaticSize = Enum.AutomaticSize.XY;
                            TextSize = 14;
                            BackgroundColor3 = rgb(255, 255, 255)
                        }); cfg.hold_instances[option] = name
                        library:apply_theme(name, "accent", "TextColor3")
                        
                        cfg.y_size += name.AbsoluteSize.Y

                        library:create( "UIPadding" , {
                            Parent = name;
                            PaddingTop = dim(0, 1);
                            PaddingRight = dim(0, 5);
                            PaddingLeft = dim(0, 5)
                        });

                        name.MouseButton1Click:Connect(function()
                            cfg.set(option)

                            cfg.set_visible(false)

                            cfg.open = false
                        end)
                    end
                -- 
            end 
            
            function cfg.modify_mode_color(path) -- ts so frikin tuff 💀
                for _, v in cfg.hold_instances do 
                    v.TextColor3 = rgb(72, 72, 72)
                end 

                cfg.hold_instances[path].TextColor3 = themes.preset.accent
            end

            function cfg.set_mode(mode) 
                cfg.mode = mode 

                if mode == "Always" then
                    cfg.set(true)
                elseif mode == "Hold" then
                    cfg.set(false)
                end

                flags[cfg.flag]["mode"] = mode
                cfg.modify_mode_color(mode)
            end 

            function cfg.set(input)
                if type(input) == "boolean" then 
                    cfg.active = input

                    if cfg.mode == "Always" then 
                        cfg.active = true
                    end
                elseif tostring(input):find("Enum") then 
                    input = input.Name == "Escape" and "NONE" or input
                    
                    cfg.key = input or "NONE"	
                elseif find({"Toggle", "Hold", "Always"}, input) then 
                    if input == "Always" then 
                        cfg.active = true 
                    end 

                    cfg.mode = input
                    cfg.set_mode(cfg.mode) 
                elseif type(input) == "table" then 
                    input.key = type(input.key) == "string" and input.key ~= "NONE" and library:convert_enum(input.key) or input.key
                    input.key = input.key == Enum.KeyCode.Escape and "NONE" or input.key

                    cfg.key = input.key or "NONE"
                    cfg.mode = input.mode or "Toggle"

                    if input.active then
                        cfg.active = input.active
                    end

                    cfg.set_mode(cfg.mode) 
                end 

                cfg.callback(cfg.active)

                local text = tostring(cfg.key) ~= "Enums" and (keys[cfg.key] or tostring(cfg.key):gsub("Enum.", "")) or nil
                local __text = text and (tostring(text):gsub("KeyCode.", ""):gsub("UserInputType.", ""))
                
                items[ "key" ].Text = __text

                flags[cfg.flag] = {
                    mode = cfg.mode,
                    key = cfg.key, 
                    active = cfg.active
                }
            end

            function cfg.set_visible(bool)
                local size = bool and cfg.y_size or 0
                library:tween(items[ "dropdown" ], {Size = dim_offset(items[ "keybind_holder" ].AbsoluteSize.X, size)})

                items[ "dropdown" ].Position = library:below(items[ "keybind_holder" ], 3)
            end
        
            items[ "keybind_holder" ].MouseButton1Down:Connect(function()
                task.wait()
                items[ "key" ].Text = "..."	

                cfg.binding = library:connection(uis.InputBegan, function(keycode, game_event)  
                    cfg.set(keycode.KeyCode ~= Enum.KeyCode.Unknown and keycode.KeyCode or keycode.UserInputType)
                    
                    cfg.binding:Disconnect() 
                    cfg.binding = nil
                end)
            end)

            items[ "keybind_holder" ].MouseButton2Down:Connect(function()
                cfg.open = not cfg.open 

                cfg.set_visible(cfg.open)
            end)

            library:connection(uis.InputBegan, function(input, game_event) 
                if not game_event then
                    local selected_key = input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode or input.UserInputType

                    if selected_key == cfg.key then 
                        if cfg.mode == "Toggle" then 
                            cfg.active = not cfg.active
                            cfg.set(cfg.active)
                        elseif cfg.mode == "Hold" then 
                            cfg.set(true)
                        end
                    end
                end
            end)    

            library:connection(uis.InputEnded, function(input, game_event) 
                if game_event then 
                    return 
                end 

                local selected_key = input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode or input.UserInputType
    
                if selected_key == cfg.key then
                    if cfg.mode == "Hold" then 
                        cfg.set(false)
                    end
                end
            end)
            
            cfg.set({mode = cfg.mode, active = cfg.active, key = cfg.key})           
            config_flags[cfg.flag] = cfg.set

            library:searchable(self, cfg.name, items[ "keybind_element" ])
            return setmetatable(cfg, library)
        end

        function library:button(options) 
            local cfg = {
                name = options.name or "TextBox",
                callback = options.callback or function() end,
                items = {};
            }
            
            local items = cfg.items; do 
                items[ "button_element" ] = library:create( "Frame" , {
                    Parent = self.items[ "elements" ];
                    Name = "\0";
                    BackgroundTransparency = 1;
                    Size = dim2(1, 0, 0, 0);
                    BorderColor3 = rgb(0, 0, 0);
                    BorderSizePixel = 0;
                    AutomaticSize = Enum.AutomaticSize.Y;
                    BackgroundColor3 = rgb(255, 255, 255)
                });
                
                items[ "button" ] = library:create( "TextButton" , {
                    FontFace = fonts.font;
                    TextColor3 = rgb(0, 0, 0);
                    BorderColor3 = rgb(0, 0, 0);
                    Text = "";
                    AutoButtonColor = false;
                    AnchorPoint = vec2(1, 0);
                    Parent = items[ "button_element" ];
                    Name = "\0";
                    Position = dim2(1, -4, 0, 0);
                    Size = dim2(1, -8, 0, 30);
                    BorderSizePixel = 0;
                    TextSize = 14;
                    BackgroundColor3 = rgb(33, 33, 35)
                });
                
                library:create( "UICorner" , {
                    Parent = items[ "button" ];
                    CornerRadius = dim(0, 3)
                });
                
                items[ "name" ] = library:create( "TextLabel" , {
                    FontFace = fonts.font;
                    TextColor3 = rgb(245, 245, 245);
                    BorderColor3 = rgb(0, 0, 0);
                    Text = cfg.name;
                    Parent = items[ "button" ];
                    Name = "\0";
                    BackgroundTransparency = 1;
                    Size = dim2(1, 0, 1, 0);
                    BorderSizePixel = 0;
                    AutomaticSize = Enum.AutomaticSize.XY;
                    TextSize = 14;
                    BackgroundColor3 = rgb(255, 255, 255)
                }); library:apply_theme(items[ "name" ], "accent", "BackgroundColor3");                            
            end 

            items[ "button" ].MouseButton1Click:Connect(function()
                cfg.callback()

                items[ "name" ].TextColor3 = themes.preset.accent 
                library:tween(items[ "name" ], {TextColor3 = rgb(245, 245, 245)})
            end)
            
            library:searchable(self, cfg.name, items[ "button_element" ])
            return setmetatable(cfg, library)
        end 

        function library:settings(options)  
            local cfg = {
                open = false; 
                items = {}; 
                sanity = true; -- made this for my own sanity.
            }

            local items = cfg.items; do 
                items[ "outline" ] = library:create( "Frame" , {
                    Name = "\0";
                    Visible = true;
                    Parent = library[ "items" ];
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(0, 0, 0, 0);
                    ClipsDescendants = true;
                    BorderSizePixel = 0;
                    AutomaticSize = Enum.AutomaticSize.Y;
                    BackgroundColor3 = rgb(25, 25, 29)
                });
                
                items[ "inline" ] = library:create( "Frame" , {
                    Parent = items[ "outline" ];
                    Name = "\0";
                    Position = dim2(0, 1, 0, 1);
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(1, -2, 1, -2);
                    BorderSizePixel = 0;
                    BackgroundColor3 = rgb(22, 22, 24)
                });
                
                library:create( "UICorner" , {
                    Parent = items[ "inline" ];
                    CornerRadius = dim(0, 7)
                });
                
                items[ "elements" ] = library:create( "Frame" , {
                    BorderColor3 = rgb(0, 0, 0);
                    Parent = items[ "inline" ];
                    Name = "\0";
                    BackgroundTransparency = 1;
                    Position = dim2(0, 10, 0, 10);
                    Size = dim2(1, -20, 0, 0);
                    BorderSizePixel = 0;
                    AutomaticSize = Enum.AutomaticSize.Y;
                    BackgroundColor3 = rgb(255, 255, 255)
                });
                
                library:create( "UIListLayout" , {
                    Parent = items[ "elements" ];
                    Padding = dim(0, 10);
                    SortOrder = Enum.SortOrder.LayoutOrder
                });
                
                library:create( "UIPadding" , {
                    PaddingBottom = dim(0, 15);
                    Parent = items[ "elements" ]
                });
                
                library:create( "UICorner" , {
                    Parent = items[ "outline" ];
                    CornerRadius = dim(0, 7)
                });
                
                library:create( "UICorner" , {
                    Parent = items[ "fade" ];
                    CornerRadius = dim(0, 7)
                });
                
                items[ "tick" ] = library:create( "ImageButton" , {
                    Image = "rbxassetid://128797200442698";
                    Name = "\0";
                    AutoButtonColor = false;
                    Parent = self.items[ "right_components" ];
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(0, 16, 0, 16);
                    BorderSizePixel = 0;
                    BackgroundColor3 = rgb(255, 255, 255)
                });                
            end 

            function cfg.set_visible(bool)                 
                library:tween(items[ "outline" ], {Size = dim_offset(bool and 240 or 0, 0)})
                items[ "outline" ].Position = library:below(items[ "tick" ], 4)
                library:close_element(cfg)
            end
            
            items[ "tick" ].MouseButton1Click:Connect(function()
                cfg.open = not cfg.open

                cfg.set_visible(cfg.open)
            end)

            return setmetatable(cfg, library)
        end 

        function library:list(properties) 
            local cfg = {
                items = {};
                options = properties.options or {"1", "2", "3"};
                flag = properties.flag or library:next_flag();    
                callback = properties.callback or function() end;
                data_store = {};        
                current_element;
            }

            local items = cfg.items; do
                items[ "list" ] = library:create( "Frame" , {
                    Parent = self.items[ "elements" ];
                    BackgroundTransparency = 1;
                    Name = "\0";
                    Size = dim2(1, 0, 0, 0);
                    BorderColor3 = rgb(0, 0, 0);
                    BorderSizePixel = 0;
                    AutomaticSize = Enum.AutomaticSize.XY;
                    BackgroundColor3 = rgb(255, 255, 255)
                });
                
                library:create( "UIListLayout" , {
                    Parent = items[ "list" ];
                    Padding = dim(0, 10);
                    SortOrder = Enum.SortOrder.LayoutOrder
                });
                
                library:create( "UIPadding" , {
                    Parent = items[ "list" ];
                    PaddingRight = dim(0, 4);
                    PaddingLeft = dim(0, 4)
                });
            end 

            function cfg.refresh_options(options_to_refresh) -- ignore goofy parameter
                for _,option in cfg.data_store do 
                    option:Destroy()
                end

                for _, option_data in options_to_refresh do -- haha u skids no next >_<
                    local button = library:create( "TextButton" , {
                        FontFace = fonts.small;
                        TextColor3 = rgb(0, 0, 0);
                        BorderColor3 = rgb(0, 0, 0);
                        Text = "";
                        AutoButtonColor = false;
                        AnchorPoint = vec2(1, 0);
                        Parent = items[ "list" ];
                        Name = "\0";
                        Position = dim2(1, 0, 0, 0);
                        Size = dim2(1, 0, 0, 30);
                        BorderSizePixel = 0;
                        TextSize = 14;
                        BackgroundColor3 = rgb(33, 33, 35)
                    }); cfg.data_store[#cfg.data_store + 1] = button;

                    local name = library:create( "TextLabel" , {
                        FontFace = fonts.small;
                        TextColor3 = rgb(72, 72, 73);
                        BorderColor3 = rgb(0, 0, 0);
                        Text = option_data;
                        Parent = button;
                        Name = "\0";
                        BackgroundTransparency = 1;
                        Size = dim2(1, 0, 1, 0);
                        BorderSizePixel = 0;
                        AutomaticSize = Enum.AutomaticSize.XY;
                        TextSize = 14;
                        BackgroundColor3 = rgb(255, 255, 255)
                    });
                    
                    library:create( "UICorner" , {
                        Parent = button;
                        CornerRadius = dim(0, 3)
                    });     

                    button.MouseButton1Click:Connect(function()
                        local current = cfg.current_element 
                        if current and current ~= name then 
                            library:tween(current, {TextColor3 = rgb(72, 72, 72)})
                        end

                        flags[cfg.flag] = option_data
                        cfg.callback(option_data)
                        library:tween(name, {TextColor3 = rgb(245, 245, 245)})
                        cfg.current_element = name
                    end)

                    name.MouseEnter:Connect(function()
                        if cfg.current_element == name then 
                            return 
                        end 

                        library:tween(name, {TextColor3 = rgb(140, 140, 140)})
                    end)

                    name.MouseLeave:Connect(function()
                        if cfg.current_element == name then 
                            return 
                        end 

                        library:tween(name, {TextColor3 = rgb(72, 72, 72)})
                    end)
                end
            end

            cfg.refresh_options(cfg.options)

            return setmetatable(cfg, library)
        end 

        -- interface prefs (theme / language / scale / mobile button) survive re-executes
        local interface_file = library.directory .. "/interface.json"

        function library:load_interface()
            local ok, data = pcall(function() return http_service:JSONDecode(readfile(interface_file)) end)
            return ok and type(data) == "table" and data or {}
        end

        function library:save_interface(data)
            pcall(writefile, interface_file, http_service:JSONEncode(data))
        end

        function library:init_config(window) 
            local prefs = library:load_interface()
            local function remember(key, value)
                prefs[key] = value
                library:save_interface(prefs)
            end

            -- apply saved look before building the settings page (so its own elements come out themed)
            if prefs.theme and theme_presets[prefs.theme] then library:set_theme(prefs.theme) end
            if prefs.language and languages[prefs.language] then library:set_language(prefs.language) end
            if type(prefs.scale) == "number" and window.set_scale then window.set_scale(prefs.scale) end
            if type(prefs.mobile_button) == "boolean" and window.set_mobile_button then window.set_mobile_button(prefs.mobile_button) end

            window:seperator({name = "Settings"})
            local main = window:tab({name = "Configs", tabs = {"Main"}, icon = "rbxassetid://139628202576511"})
            
            local column = main:column({})
            local section = column:section({name = "Configs", size = 1, default = true, icon = "rbxassetid://139628202576511"})
            config_holder = section:list({options = {}, callback = function(option) end, flag = "config_name_list"}); library:update_config_list()

            local function config_name()
                local typed = flags["config_name_text"]
                if type(typed) == "string" and typed ~= "" then return typed end
                return flags["config_name_list"]
            end

            local function config_path(name)
                return library.directory .. "/configs/" .. tostring(name) .. ".cfg"
            end
            
            local column = main:column({})
            local section = column:section({name = "Settings", side = "right", size = 1, default = true, icon = "rbxassetid://129380150574313"})
            section:textbox({name = "Config name:", flag = "config_name_text"})
            section:button({name = "Save", callback = function()
                local name = config_name()
                if not name then return end
                writefile(config_path(name), library:get_config())
                library:update_config_list()
                notifications:create_notification({name = translate("Configs"), info = translate("Saved config to:") .. "\n" .. name})
            end}) 
            section:button({name = "Load", callback = function()
                local name = flags["config_name_list"]
                if not (name and isfile(config_path(name))) then return end
                library:load_config(readfile(config_path(name)))
                library:update_config_list()
                notifications:create_notification({name = translate("Configs"), info = translate("Loaded config:") .. "\n" .. name})
            end})
            section:button({name = "Delete", callback = function()
                local name = flags["config_name_list"]
                if not (name and isfile(config_path(name))) then return end
                delfile(config_path(name))
                library:update_config_list()
                notifications:create_notification({name = translate("Configs"), info = translate("Deleted config:") .. "\n" .. name})
            end})
            section:button({name = "Refresh", callback = function() library:update_config_list() end})

            -- Interface
            local ui = window:tab({name = "Interface", tabs = {"Main"}, icon = "rbxassetid://129380150574313"})
            local column = ui:column({})
            local section = column:section({name = "Interface", size = 1, default = true, icon = "rbxassetid://129380150574313"})

            section:dropdown({name = "Theme", flag = "ui_theme", items = theme_order, default = themes.current_name, search = false, callback = function(name)
                if type(name) ~= "string" or name == themes.current_name then return end
                library:set_theme(name)
                remember("theme", name)
            end})

            local language_names = { en = "English", th = "ภาษาไทย" }
            local language_items, language_by_name = {}, {}
            for code in languages do
                local label = language_names[code] or code
                insert(language_items, label)
                language_by_name[label] = code
            end
            table.sort(language_items)

            section:dropdown({name = "Language", flag = "ui_language", items = language_items, default = language_names[library.language] or library.language, search = false, callback = function(label)
                local code = language_by_name[label]
                if not code or code == library.language then return end
                library:set_language(code)
                remember("language", code)
            end})

            section:slider({name = "UI Scale", flag = "ui_scale", min = 50, max = 150, default = floor((prefs.scale or 1) * 100), interval = 5, suffix = "%", callback = function(value)
                if window.set_scale then window.set_scale(value / 100) end
                if value / 100 ~= prefs.scale then remember("scale", value / 100) end
            end})

            section:toggle({name = "Mobile Button", flag = "ui_mobile_button", default = window.items and window.items[ "mobile_button" ] and window.items[ "mobile_button" ].Visible or false, callback = function(bool)
                if window.set_mobile_button then window.set_mobile_button(bool) end
                if prefs.mobile_button ~= bool then remember("mobile_button", bool) end
            end})

            section:colorpicker({name = "Menu Accent", callback = function(color, alpha) library:update_theme("accent", color) end, color = themes.preset.accent})
            section:keybind({name = "Menu Bind", key = Enum.KeyCode.RightShift, callback = function(bool) window.toggle_menu(bool) end, default = true})
        end
    --

    -- Notification Library
        function notifications:refresh_notifs() 
            local offset = 50

            for i, v in notifications.notifs do
                local Position = vec2(20, offset)
                library:tween(v, {Position = dim_offset(Position.X, Position.Y)}, Enum.EasingStyle.Quad, 0.4)
                offset += (v.AbsoluteSize.Y + 10)
            end

            return offset
        end
        
        function notifications:fade(path, is_fading)
            local fading = is_fading and 1 or 0 
            
            library:tween(path, {BackgroundTransparency = fading}, Enum.EasingStyle.Quad, 1)

            for _, instance in path:GetDescendants() do 
                if not instance:IsA("GuiObject") then 
                    if instance:IsA("UIStroke") then
                        library:tween(instance, {Transparency = fading}, Enum.EasingStyle.Quad, 1)
                    end
        
                    continue
                end 
        
                if instance:IsA("TextLabel") then
                    library:tween(instance, {TextTransparency = fading})
                elseif instance:IsA("Frame") then
                    library:tween(instance, {BackgroundTransparency = instance.Transparency and 0.6 and is_fading and 1 or 0.6}, Enum.EasingStyle.Quad, 1)
                end
            end
        end 
        
        function notifications:create_notification(options)
            local cfg = {
                name = options.name or "This is a title!";
                info = options.info or "This is extra info!";
                lifetime = options.lifetime or 3;
                items = {};
                outline;
            }

            local items = cfg.items; do 
                items[ "notification" ] = library:create( "Frame" , {
                    Parent = library[ "items" ];
                    Size = dim2(0, 210, 0, 53);
                    Name = "\0";
                    BorderColor3 = rgb(0, 0, 0);
                    BorderSizePixel = 0;
                    BackgroundTransparency = 1;
                    AnchorPoint = vec2(1, 0);
                    AutomaticSize = Enum.AutomaticSize.Y;
                    BackgroundColor3 = rgb(14, 14, 16)
                });
                
                library:create( "UIStroke" , {
                    Color = rgb(23, 23, 29);
                    Parent = items[ "notification" ];
                    Transparency = 1;
                    ApplyStrokeMode = Enum.ApplyStrokeMode.Border
                });
                
                items[ "title" ] = library:create( "TextLabel" , {
                    FontFace = fonts.bold;
                    TextColor3 = rgb(255, 255, 255);
                    BorderColor3 = rgb(0, 0, 0);
                    Text = cfg.name;
                    Parent = items[ "notification" ];
                    Name = "\0";
                    BackgroundTransparency = 1;
                    Position = dim2(0, 7, 0, 6);
                    BorderSizePixel = 0;
                    AutomaticSize = Enum.AutomaticSize.XY;
                    TextSize = 14;
                    BackgroundColor3 = rgb(255, 255, 255)
                });
                
                library:create( "UICorner" , {
                    Parent = items[ "notification" ];
                    CornerRadius = dim(0, 3)
                });
                
                items[ "info" ] = library:create( "TextLabel" , {
                    FontFace = fonts.small;
                    TextColor3 = rgb(145, 145, 145);
                    BorderColor3 = rgb(0, 0, 0);
                    Text = cfg.info;
                    Parent = items[ "notification" ];
                    Name = "\0";
                    Position = dim2(0, 9, 0, 22);
                    BorderSizePixel = 0;
                    BackgroundTransparency = 1;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    TextWrapped = true;
                    AutomaticSize = Enum.AutomaticSize.XY;
                    TextSize = 14;
                    BackgroundColor3 = rgb(255, 255, 255)
                });
                
                library:create( "UIPadding" , {
                    PaddingBottom = dim(0, 17);
                    PaddingRight = dim(0, 8);
                    Parent = items[ "info" ]
                });
                
                items[ "bar" ] = library:create( "Frame" , {
                    AnchorPoint = vec2(0, 1);
                    Parent = items[ "notification" ];
                    Name = "\0";
                    Position = dim2(0, 8, 1, -6);
                    BorderColor3 = rgb(0, 0, 0);
                    Size = dim2(0, 0, 0, 5);
                    BackgroundTransparency = 1;
                    BorderSizePixel = 0;
                    BackgroundColor3 = themes.preset.accent
                });
                
                library:create( "UICorner" , {
                    Parent = items[ "bar" ];
                    CornerRadius = dim(0, 999)
                });
                
                library:create( "UIPadding" , {
                    PaddingRight = dim(0, 8);
                    Parent = items[ "notification" ]
                });
            end
            
            local index = #notifications.notifs + 1
            notifications.notifs[index] = items[ "notification" ]

            notifications:fade(items[ "notification" ], false)
            
            local offset = notifications:refresh_notifs()

            items[ "notification" ].Position = dim_offset(20, offset)

            library:tween(items[ "notification" ], {AnchorPoint = vec2(0, 0)}, Enum.EasingStyle.Quad, 1)
            library:tween(items[ "bar" ], {Size = dim2(1, -8, 0, 5)}, Enum.EasingStyle.Quad, cfg.lifetime)

            task.spawn(function()
                task.wait(cfg.lifetime)
                
                notifications.notifs[index] = nil
                
                notifications:fade(items[ "notification" ], true)
                
                library:tween(items[ "notification" ], {AnchorPoint = vec2(1, 0)}, Enum.EasingStyle.Quad, 1)

                task.wait(1)
        
                items[ "notification" ]:Destroy() 
            end)
        end
    --
-- 

return library