getgenv().MileniumSource = [==[--[[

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

return library]==]
pcall(function()
    game.Players.LocalPlayer.DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Invisicam
end)

getgenv().ConfigurationTable = {}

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
    ["FarmWeapon"] = "Auto",
    ["AutoSkill"] = false,
    ["AutoTransform"] = false,
    ["SilentAim"] = true,
    ["SkillKeys"] = { "Z", "X", "C", "V" },
    ["SkillHold"] = 0.1,
    ["AttackPosition"] = "Above",
    ["PositionHeight"] = 8,
    ["OrbitRadius"] = 6,
    ["OrbitSpeed"] = 5,
    ["AttackDelay"] = 0.15,
    ["AutoFarmMob"] = false,
    ["FarmMobs"] = { },
    ["AutoBuso"] = false,
    ["AutoDodge"] = true,
    ["AutoSea2"] = false,
    ["AutoSea3"] = false,
    ["AutoDungeon"] = false,
    ["DungeonSafeMode"] = true,
    ["DungeonSea"] = "Second Sea",
    ["AutoBoss"] = false,
    ["AutoRareBoss"] = false,
    ["AutoSummonBoss"] = false,
    ["AutoSeaEvent"] = false,
    ["AutoSeaBoss"] = false,
    ["AutoGalleon"] = false,
    ["AutoHalloweenBoss"] = false,
    ["SummonSkullKing"] = false,
    ["RareBossList"] = { },
    ["SummonBossList"] = { },
    ["SeaEventList"] = { },
    ["SeaBossList"] = { },
    ["GalleonList"] = { },
    ["HalloweenList"] = { },
    ["SeaBossHeight"] = 25,
    ["BossKindOrder"] = { "Halloween", "Rare", "SeaBoss", "SeaEvent", "Galleon", "Summon", "Quest" },
    ["BossList"] = { },
    ["BossHop"] = false,
    ["BossHopWait"] = 60,
    ["SeaEventHop"] = false,
    ["SeaEventHopMinutes"] = 5,
    ["ItemHop"] = false,
    ["ItemHopMinutes"] = 3,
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

function LoadConfiguration()
getgenv().ConfigurationTable.AutoDungeon = true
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
    ["Farm Level"] = "ฟาร์มเลเวล",
    ["Auto Boss"] = "ตีบอสอัตโนมัติ",
    ["Hop When No Boss"] = "ย้ายเซิร์ฟเมื่อไม่มีบอส",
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
    ["Fight Sea King / Hydra / Ghost Ship when the sea event spawns"] = "ตี Sea King / Hydra / Ghost Ship เมื่ออีเวนต์ทะเลเกิด",
    ["Auto Sea Boss"] = "ตีบอสทะเลอัตโนมัติ",
    ["Fight Serpent, Abyssal Tyrant, Chaos Kraken, Drakenfyr, Deepsea Crusher and Depth King"] = "ตี Serpent, Abyssal Tyrant, Chaos Kraken, Drakenfyr, Deepsea Crusher และ Depth King",
    ["Auto Galleon"] = "ตี Galleon อัตโนมัติ",
    ["Fight Galleon bosses (Third Sea)"] = "ตีบอส Galleon (ทะเลที่สาม)",
    ["Halloween"] = "ฮาโลวีน",
    ["Auto Halloween Boss"] = "ตีบอสฮาโลวีนอัตโนมัติ",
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
    ["Sea Boss Height"] = "ความสูงตอนตีบอสทะเล",
    ["Studs above Sea Event / Sea Boss / Galleon targets while attacking"] = "ลอยเหนืออีเวนต์ทะเล / บอสทะเล / Galleon กี่สตั๊ดตอนตี",
    ["Category Order"] = "ลำดับหมวด",
    ["When bosses from several categories are up, the top one goes first"] = "เมื่อหลายหมวดมีบอสพร้อมกัน หมวดบนสุดตีก่อน",
    ["Boss Config"] = "ตั้งค่าบอส",
    ["Pick, order and rules"] = "เลือก จัดลำดับ และกติกา",
    ["Sea bosses to fight"] = "บอสทะเลที่จะตี",
    ["Halloween bosses"] = "บอสฮาโลวีน",
    ["Quest bosses respawn in 30-40s"] = "บอสเควสเกิดใหม่ทุก 30-40 วิ",
    ["World bosses that show up rarely"] = "บอสโลกที่นาน ๆ โผล่",
    ["Summoned with their item at the quest NPC (Second Sea), then fought"] = "เรียกด้วยไอเทมที่ NPC เควส (ทะเลที่สอง) แล้วตีให้",
    ["Timed sea events (Second / Third Sea)"] = "อีเวนต์ทะเลตามเวลา (ทะเลที่สอง / สาม)",
    ["Serpent shows up in every sea, the others in the Third Sea"] = "Serpent เกิดได้ทุกทะเล ตัวอื่นอยู่ทะเลที่สาม",
    ["Galleons only sail in the Third Sea"] = "Galleon แล่นแค่ในทะเลที่สาม",
    ["Skull King can be summoned with 200 Candy (Second Sea)"] = "Skull King เรียกได้ด้วย 200 Candy (ทะเลที่สอง)",
    ["Enabled"] = "เปิดใช้งาน",
    ["Summon Skull King (200 Candy)"] = "เรียก Skull King (200 Candy)",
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
    ["Kioru's 6 missions (Kappa, Anubis, Flame User, Sunken Vessel, Biscuit Man, Dough Master) then buy it for $25M. Lv. 3300"] = "ทำ 6 เควสของ Kioru (Kappa, Anubis, Flame User, Sunken Vessel, Biscuit Man, Dough Master) แล้วซื้อ $25M Lv. 3300",
    ["Night Blade (gamepass) + the force of verdant -> Night Blade Master combines them"] = "Night Blade (เกมพาส) + พลังแห่งพงไพร -> ให้ Night Blade Master รวมให้",
    ["Blaze: Gunpowder 150, Essence of Fire, Leather 350 -> beat Sea Kings then Hydras with the blade -> AethyaI's Tear, Gunpowder 2500, Sea's Wraith 3, Lost Ruby 7. Lv. 3900"] = "Blaze: Gunpowder 150, Essence of Fire, Leather 350 -> ถือดาบตี Sea King แล้วตี Hydra -> AethyaI's Tear, Gunpowder 2500, Sea's Wraith 3, Lost Ruby 7 Lv. 3900",
    ["ATK Progression 1-5: boss kills with the sword, firepits (do by hand), Walter, then $30M + Hydra's Tail + 3 Sea King's Fin"] = "ATK Progression 1-5: ถือดาบตีบอส, จุดไฟ (ทำเอง), Walter แล้วจ่าย $30M + Hydra's Tail + Sea King's Fin 3",
    ["Master Of Dark Leg teaches V2 for $30M. Needs Dark Leg equipped and LeePung beaten (Observation V2 chain)"] = "Master Of Dark Leg สอน V2 ราคา $30M ต้องใส่ Dark Leg และชนะ LeePung แล้ว (สาย Observation V2)",
    ["Larua (Iron Ingot 1500, Rusted Scrap 1500) -> Ferrum: beat Dragon -> Oculus (Iron Ingot 3000, Hydra's Tail 2, Lost Ruby 10, Sea King's Fin 3)"] = "Larua (Iron Ingot 1500, Rusted Scrap 1500) -> Ferrum: ตี Dragon -> Oculus (Iron Ingot 3000, Hydra's Tail 2, Lost Ruby 10, Sea King's Fin 3)",
    ["Salmorn (Fresh Fish 1500, Hydra's Tail 2) -> Sukioka: beat Ravthus -> Karamba $30M. Fish race with Fish V2"] = "Salmorn (Fresh Fish 1500, Hydra's Tail 2) -> Sukioka: ตี Ravthus -> Karamba $30M เผ่า Fish ที่มี Fish V2",
    ["Carrot 300 -> beat Dragons -> Erast $25M. Needs Mink V2 and Electro equipped"] = "Carrot 300 -> ตี Dragon -> Erast $25M ต้องมี Mink V2 และใส่ Electro",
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
    ["Pick swords, melee, accessories, haki and race"] = "เลือกดาบ หมัด เครื่องประดับ ฮาคิ และเผ่า",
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
    ["Stay when the sea event spawns within this many minutes"] = "อยู่ต่อถ้าอีเวนต์จะเกิดภายในกี่นาที",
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
    ["Retreat below 35% health, resume at 80%, stop Auto Dungeon if health does not recover in 90 seconds"] = "ถอยเมื่อเลือดต่ำกว่า 35% กลับสู้เมื่อถึง 80% และหยุด Auto Dungeon หากเลือดไม่ฟื้นใน 90 วินาที",
    ["First Sea - Dungeon Island"] = "ทะเลแรก - Dungeon Island",
    ["Second Sea - Dugeon Island"] = "ทะเลสอง - Dugeon Island",
    ["Third Sea - Land of Detention"] = "ทะเลสาม - Land of Detention",
    ["Auto Dungeon"] = "ลงดันอัตโนมัติ",
    ["Dungeon Sea"] = "เลือกทะเลของดันเจี้ยน",
    ["Travel to the selected sea and repeat its dungeon"] = "เดินทางไปทะเลที่เลือกแล้วลงดันเจี้ยนซ้ำ",
    ["Auto Dodge"] = "หลบอัตโนมัติ",
    ["Retreat when a boss finishes its combo or releases a skill, then resume attacking"] = "ถอยหลบเมื่อบอสจบคอมโบหรือปล่อยสกิล แล้วกลับไปโจมตีต่อ",
    ["Stand on the dungeon pad, clear all 5 floors and dodge boss combos and skills"] = "ยืนบนแท่นดัน เคลียร์ครบ 5 ชั้น และหลบคอมโบกับสกิลบอส",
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
    ["Hold Time"] = "เวลากดค้าง",
    ["Seconds each skill key is held before release (charge skills)"] = "กดค้างแต่ละสกิลกี่วินาทีก่อนปล่อย (สกิลชาร์จ)",
    ["Attack"] = "การโจมตี",
    ["Attack Position"] = "ตำแหน่งโจมตี",
    ["Above / Below = hover over or under the target, Orbit = circle above its head"] = "ด้านบน / ด้านล่าง = ลอยเหนือหรือใต้เป้า, วนรอบ = หมุนเป็นวงเหนือหัวเป้า",
    ["Above"] = "ด้านบน",
    ["Below"] = "ด้านล่าง",
    ["Orbit"] = "วนรอบ",
    ["Height Offset"] = "ระยะสูง/ต่ำ",
    ["Studs above / below the target (Above, Below, Orbit)"] = "ห่างเหนือ / ใต้เป้ากี่ studs (ด้านบน, ด้านล่าง, วนรอบ)",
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
local Dodge

local Game = { }
local Chest = ReplicatedStorage:WaitForChild("Chest")

function Game.Remote(Kind, Name)
    local Remotes = Chest:FindFirstChild("Remotes")
    local Folder = Remotes and Remotes:FindFirstChild(Kind)
    return Folder and Folder:FindFirstChild(Name)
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
function Game.Require(Module)
    if not Module then return nil end
    if Game.Cache[Module] ~= nil then return Game.Cache[Module] end
    local Ok, Result = pcall(require, Module)
    if Ok and type(Result) == "table" then
        Game.Cache[Module] = Result
        return Result
    end
    return nil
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

-- เควสฆ่ามอนของทะเลนี้ (NPC ผู้ให้อยู่ใน workspace.AllNPC) เรียงเลเวลมากไปน้อย - สร้างครั้งเดียว
function Game.QuestList()
    if Game.List then return Game.List end
    local Manager, Dialogue = Game.Module("QuestManager"), Game.Module("ChatDialogue")
    local AllNPC = workspace:FindFirstChild("AllNPC")
    if not (Manager and Dialogue and AllNPC) then return { } end

    local List, Seen, Visited = { }, { }, { }
    local function Walk(Node, Npc, Depth)
        if Depth > 12 or Visited[Node] then return end
        Visited[Node] = true
        for Key, Value in pairs(Node) do
            if Key == "QuestName" and type(Value) == "string" then
                local Data = Manager[Value]
                if not Seen[Value] and type(Data) == "table" and type(Data.Mob) == "string" and tonumber(Data.Level)
                    and not Data.DailyQuest and Value:sub(1, 5) == "Kill " then
                    Seen[Value] = true
                    local Amount = tonumber(Data.Ammount) or 1
                    table.insert(List, {
                        Name = Value, Npc = Npc, Mob = Data.Mob, Level = tonumber(Data.Level),
                        Amount = Amount, Boss = Amount == 1,
                    })
                end
            elseif type(Value) == "table" then
                Walk(Value, Npc, Depth + 1)
            end
        end
    end

    for Npc, Node in pairs(Dialogue) do
        if type(Node) == "table" and AllNPC:FindFirstChild(tostring(Npc)) then
            Walk(Node, tostring(Npc), 0)
        end
    end

    table.sort(List, function(A, B)
        if A.Level ~= B.Level then return A.Level > B.Level end
        return A.Amount < B.Amount
    end)
    if #List > 0 then Game.List = List end
    return List
end

function Game.QuestData(Name)
    local Manager = Game.Module("QuestManager")
    local Data = Manager and Manager[Name]
    return type(Data) == "table" and Data or nil
end

function Game.NpcPosition(Name)
    local AllNPC = workspace:FindFirstChild("AllNPC")
    local Npc = AllNPC and Name and AllNPC:FindFirstChild(Name)
    if not Npc then return nil end
    if Npc:IsA("BasePart") then return Npc.Position end
    if Npc:IsA("Model") then return Npc:GetPivot().Position end
    return nil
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
-- เควส ~800) -> ต้องรู้จุดเกิดก่อน: ชุดที่วัดไว้ (Second Sea) + ที่เห็นเองจำลงไฟล์ (Valkyrie Hub/KL_Spawns.json)
Game.Spawns = { }
Game.SpawnFile = "Valkyrie Hub/KL_Spawns.json"
Game.SeedSpawns = {
    ["Anubis [Lv. 3150]"] = Vector3.new(2108, 14, 958),
    ["Azlan [Lv. 3300]"] = Vector3.new(-666, 57, -2735),
    ["Bandit Beast Pirate [Lv. 2400]"] = Vector3.new(-4397, 136, -1077),
    ["Bandit Boss Tier 4"] = Vector3.new(-5804, 87, 886),
    ["Bandit Boss Tier 5"] = Vector3.new(-4484, 59, 1901),
    ["Bandit Boss Tier 7"] = Vector3.new(9657, 72, -4652),
    ["Bandit Minion Tier 4"] = Vector3.new(-5790, 87, 926),
    ["Bandit Minion Tier 5"] = Vector3.new(-4503, 57, 1936),
    ["Bandit Minion Tier 7"] = Vector3.new(9675, 72, -4618),
    ["Bean [Lv. 2800]"] = Vector3.new(-4098, 29, 1069),
    ["Bear Man [Lv. 2750]"] = Vector3.new(-4411, 29, 919),
    ["Beast Pirate [Lv. 2250]"] = Vector3.new(-4083, 57, 62),
    ["Beast Swordman [Lv. 2300]"] = Vector3.new(-4071, 99, -363),
    ["Biscuit Man [Lv. 3250]"] = Vector3.new(-1533, 189, 8865),
    ["Dark Beard Servant [Lv. 3400]"] = Vector3.new(-9254, 59, -4596),
    ["Dark Beard [Lv. 3475]"] = Vector3.new(-10274, 99, -4990),
    ["Dead Troupe Captain [Lv. 3850]"] = Vector3.new(10279, 72, -4082),
    ["Dead Troupe [Lv. 3800]"] = Vector3.new(9575, 72, -4334),
    ["Desert Thief [Lv. 3125]"] = Vector3.new(1375, 15, 1398),
    ["Devastate [Lv. 3725]"] = Vector3.new(7425, 82, -2543),
    ["Dough Master [Lv. 3275]"] = Vector3.new(30326, 25, 93404),
    ["Duke [Lv. 2550]"] = Vector3.new(-5517, 100, -270),
    ["Elite Beast Pirate [Lv. 2700]"] = Vector3.new(-4539, 29, 1125),
    ["Elite Skeleton [Lv. 3100]"] = Vector3.new(-5893, 98, 7245),
    ["Fiore Fighter [Lv. 3625]"] = Vector3.new(5285, 72, -2491),
    ["Fiore Gladiator [Lv. 3600]"] = Vector3.new(5296, 72, -2929),
    ["Fiore Pirate [Lv. 3650]"] = Vector3.new(6123, 72, -3175),
    ["Fishman Boss Tier 1"] = Vector3.new(-5271, 100, 132),
    ["Fishman Boss Tier 2"] = Vector3.new(-4418, 99, -405),
    ["Fishman Boss Tier 3"] = Vector3.new(118, 57, -2424),
    ["Fishman Minion Tier 1"] = Vector3.new(-5273, 100, 138),
    ["Fishman Minion Tier 2"] = Vector3.new(-4370, 99, -415),
    ["Fishman Minion Tier 3"] = Vector3.new(155, 57, -2454),
    ["Flame User [Lv. 3200]"] = Vector3.new(2032, 14, 1345),
    ["Floffy [Lv. 3775]"] = Vector3.new(7898, 453, -2400),
    ["Gazelle Man [Lv. 2350]"] = Vector3.new(-4360, 57, 348),
    ["Hefty [Lv. 3550]"] = Vector3.new(-10794, 83, 968),
    ["Joey [Lv. 3000]"] = Vector3.new(-5189, 57, 2047),
    ["Kappa [Lv. 2950]"] = Vector3.new(-4846, 57, 2001),
    ["King Samurai [Lv. 3500]"] = Vector3.new(-5808, 362, 76),
    ["Kitsune Samurai [Lv. 2650]"] = Vector3.new(-5502, 100, 39),
    ["Lomeo [Lv. 3675]"] = Vector3.new(6623, 73, -2154),
    ["Magician [Lv. 2600]"] = Vector3.new(-4922, 57, -135),
    ["Meji [Lv. 2850]"] = Vector3.new(-5365, 57, 1087),
    ["Petra [Lv. 2900]"] = Vector3.new(-5739, 57, 1242),
    ["Pharaoh [Lv. 3175]"] = Vector3.new(1891, 49, 1709),
    ["Physicus [Lv. 3750]"] = Vector3.new(8017, 178, -4311),
    ["Pondere [Lv. 3525]"] = Vector3.new(-10077, 38, 1410),
    ["Powerful Beast Pirate [Lv. 2450]"] = Vector3.new(-4719, 136, -743),
    ["Prince Aria [Lv. 3700]"] = Vector3.new(6860, 150, -3715),
    ["Ryu [Lv. 3975]"] = Vector3.new(9953, 72, -4683),
    ["Sally [Lv. 3450]"] = Vector3.new(-9589, 59, -5270),
    ["Sunken Vessel [Lv. 3225]"] = Vector3.new(-1080, 51, 8227),
    ["Supreme Swordman [Lv. 3425]"] = Vector3.new(-9677, 59, -4555),
    ["The Volcano [Lv. 3325]"] = Vector3.new(-55, 130, -3684),
    ["Vice Admiral [Lv. 3500]"] = Vector3.new(-10070, 38, 217),
    ["Violet Samurai [Lv. 2500]"] = Vector3.new(-5120, 86, -954),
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
function Game.FindMob(Names, From)
    local Best, BestDistance = nil, nil
    for _, Folder in ipairs(Game.MobFolders()) do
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

Window:Category("General")

local MainPage = Window:Page({ Name = "Auto Farm", Icon = "activity", Columns = 2 })
local DungeonPage = Window:Page({ Name = "Personal Dungeon", Icon = "castle", Columns = 2 })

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
Skill = { Casting = false }

function Skill.Cooldown(Key)
    local Env = getrenv and getrenv()
    local G = Env and Env._G
    local Cooldowns = type(G) == "table" and rawget(G, "Cooldowns")
    return type(Cooldowns) == "table" and Cooldowns[Key] ~= nil
end

-- M1 ตั้งสถานะ Doing ค้างไว้ช่วงหนึ่ง (สกิลเช็ค _G.CheckDoingClient แล้วไม่ทำงาน) -> หยุด M1 แล้วรอหลุดก่อนกด
function Skill.WaitIdle()
    local Env = getrenv and getrenv()
    local G = Env and Env._G
    local Check = type(G) == "table" and rawget(G, "CheckDoingClient")
    if type(Check) ~= "function" then return end
    local Until = os.clock() + 1.5
    while os.clock() < Until do
        local Ok, Doing = pcall(Check, LocalPlayer)
        if not (Ok and Doing) then return end
        task.wait(0.05)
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
                local Module = Game.SkillModule(Fruit)
                if Module and type(Module[Info.Key]) == "function" and Game.Equip(Fruit) then
                    task.spawn(Skill.Cast, Module, Info.Key, 0.1)
                end
            end
            return true
        end
    end
    return false
end

-- กดสกิลหนึ่งปุ่ม (กด -> ค้าง Hold วิ -> ปล่อย)
function Skill.Cast(Module, Key, Hold)
    Skill.Casting = true
    Skill.WaitIdle()
    task.spawn(pcall, Module[Key])
    task.wait(Hold)
    if type(Module.Deactive) == "function" then pcall(Module.Deactive, Key) end
    task.wait(0.35)
    Skill.Casting = false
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
            Skill.Cast(Module, Info.Key, 0.1)
            return
        end
    end
end

function Skill.Step()
    pcall(Skill.TransformStep)
    if not Config().AutoSkill then return end
    local Name = Game.WeaponName()
    if not Name then return end
    local Module, Each = Game.SkillModule(Name)
    if not Module then return end
    local Data = Game.SkillData(Name, Each)
    local Stat = tonumber(Game.Stat(Each[4])) or 0
    local Hold = math.clamp(tonumber(Config().SkillHold) or 0.1, 0, 3)
    local Transform = Skill.Transforms[Name]

    for _, Key in ipairs(Config().SkillKeys or { }) do
        if Transform and Key == Transform.Key then continue end
        local TargetRoot = Farm.Target and Game.MobRoot(Farm.Target)
        local _, Root = Game.Character()
        if not (Farm.On() and Config().AutoSkill and TargetRoot and Root) then break end
        if (TargetRoot.Position - Root.Position).Magnitude > (Farm.Reach or 40) + 20 then break end
        local Need = Data and tonumber(Data[Key .. "Require"])
        if type(Module[Key]) == "function" and Stat >= (Need or 0) and not Skill.Cooldown(Each[2] .. Key)
            and Game.Equip(Name) then
            -- Dragon E charges while Module.Deactive("E") stays held; default 0.1s releases before wind-up.
            local CastHold = Name == "DragonDragon" and Key == "E" and math.max(Hold, 1.25) or Hold
            Skill.Cast(Module, Key, CastHold)
        end
    end
end

-- Auto Boss (แบบ Spectrum) แยก 7 หมวด - ชื่อโมเดลจาก Chest.Modules.RaidBossList (วัดสด Second Sea 2026-11-14)
--   Quest     = บอสเควสใน workspace.Monster.Boss (ตายแล้วโมเดลหาย เกิดใหม่ 30-40 วิ)
--   Rare      = บอสโลกนาน ๆ โผล่ (เกมประกาศผ่าน Events.RaidSummon: King Samurai / Expert Swordman / Ms Mother / Dragon)
--   Summon    = เรียกด้วยไอเทมที่ NPC เควส: EtcFunction:InvokeServer("QuestSpawnBoss", QuestData) (ChatDialogue)
--   SeaEvent  = Sea King (SeaKing) / Hydra (HydraSeaKing) / Ghost Ship (+ลูกเรือใน workspace.GhostMonster)
--               เกิดตามเวลา: ReplicatedStorage attr SeaMonsterSpawnText / GhostShipSpawnText / Hydra
--   SeaBoss   = Serpent, Abyssal Tyrant (SeaDragon), Chaos Kraken (FuryTentacle / Tentacle), Drakenfyr, Deepsea Crusher, Depth King
--   Galleon   = "<ชื่อ> Galleon Boss" (Third Sea)
--   Halloween = Skull King (เรียก 200 Candy ที่ NPC SummonSkullKing: EtcFunction:InvokeServer("SpawnSkullKing")) / Jack o lantern
-- โมเดลอยู่ใน Monster.Boss / Monster.Mon / workspace.SeaMonster / GhostMonster / MOB - หลายหมวดเปิดพร้อมกัน = ตามลำดับหมวด (Rules)
Boss = { Known = { }, NoneSince = nil, SummonAt = { } }

Boss.Kinds = {
    { Key = "Quest", Name = "Quest Boss", Toggle = "AutoBoss", List = "BossList" },
    { Key = "Rare", Name = "Rare Boss", Toggle = "AutoRareBoss", List = "RareBossList",
        Names = { "King Samurai [Lv. 3500]", "Expert Swordman [Lv. 3000]", "Ms. Mother [Lv. 7500]", "Dragon [Lv. 5000]" } },
    { Key = "Summon", Name = "Summon Boss", Toggle = "AutoSummonBoss", List = "SummonBossList",
        Names = { "The Ice King [Lv. 3350]", "The Crimson Demon [Lv. 3375]", "Dark Beard [Lv. 3475]", "Lucidus [Lv. 3575]" } },
    { Key = "SeaEvent", Name = "Sea Event", Toggle = "AutoSeaEvent", List = "SeaEventList", Sea = true,
        Names = { "SeaKing", "HydraSeaKing", "Ghost Ship" } },
    { Key = "SeaBoss", Name = "Sea Boss", Toggle = "AutoSeaBoss", List = "SeaBossList", Sea = true,
        Names = { "Serpent", "SeaDragon", "FuryTentacle", "Tentacle", "ThirdSeaDragon", "ThirdSeaEldritch Crab", "Depth King" } },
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
    for _, Folder in ipairs(Boss.Folders()) do
        for _, Model in ipairs(Folder:GetChildren()) do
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

function Boss.Best(List, From)
    local Best
    for _, Each in ipairs(List) do
        if not Best or Boss.Better(Each, Best, From) then Best = Each end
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

-- ไม่มีบอสเกิด: ลอยรอที่จุดเกิดของบอสที่เลือก (ตามลำดับหมวด) ที่เคยเห็น
function Boss.WaitPoint()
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
    if (tonumber(Game.Stat("Candy")) or 0) < Boss.SkullCandy then return end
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
        if Each.Name:find("^Legacy Island") or Each.Name:find("^Hydra Island") then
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

-- ย้ายเซิร์ฟ: สุ่มจากเซิร์ฟสาธารณะคนน้อยสุด 100 อัน (แย่งบอสน้อย, ไม่เอาเซิร์ฟเดิม) ผ่าน games.roblox.com
-- วาร์ปไม่ผ่าน (เซิร์ฟเต็ม / ปิด) = ลองเซิร์ฟอื่นทันที ไม่ต้องรอ 30 วิ / ขอรายชื่อเซิร์ฟไม่ได้ = ลองใหม่รอบหน้า
Boss.HoppedAt, Boss.HopFailed, Boss.HopMessage = 0, { }, nil
TrackConnection(game:GetService("TeleportService").TeleportInitFailed:Connect(function(Player)
    if Player ~= LocalPlayer or os.clock() - Boss.HoppedAt > 60 then return end
    if Boss.HopTarget then Boss.HopFailed[Boss.HopTarget] = true end
    Boss.HoppedAt = 0
    task.delay(2, function() if Alive() then Boss.Hop(Boss.HopMessage) end end)
end))
function Boss.Hop(Message)
    if os.clock() - Boss.HoppedAt < 15 then return end
    Boss.HoppedAt, Boss.HopMessage = os.clock(), Message
    local Request = request or http_request or (syn and syn.request) or (http and http.request)
    if not Request then return end
    local Ok, Response = pcall(Request, {
        Url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&excludeFullGames=true&limit=100"):format(game.PlaceId),
        Method = "GET",
    })
    if not (Ok and type(Response) == "table" and Response.Body) then Boss.HoppedAt = 0 return end
    local Fine, Data = pcall(function() return HttpService:JSONDecode(Response.Body) end)
    if not (Fine and type(Data) == "table" and type(Data.data) == "table") then Boss.HoppedAt = 0 return end
    local List = { }
    for _, Server in ipairs(Data.data) do
        local Playing, Cap = tonumber(Server.playing), tonumber(Server.maxPlayers)
        if type(Server.id) == "string" and Server.id ~= game.JobId and not Boss.HopFailed[Server.id]
            and Playing and Cap and Playing < Cap - 1 then
            table.insert(List, Server.id)
        end
    end
    if #List == 0 then Boss.HoppedAt = 0 return end
    Boss.HopTarget = List[math.random(#List)]
    pcall(QueueLoader)
    Library:Notify("Valkyrie Hub", Message or "No boss here - hopping server", 4)
    pcall(function()
        game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, Boss.HopTarget, LocalPlayer)
    end)
end

function Farm.On()
    return Alive() and (Config().AutoFarmLevel or Config().AutoFarmMob or Boss.AnyOn() or Farm.Plan ~= nil or Farm.Chest ~= nil
        or (Boss.ChestHoldPoint and Boss.ChestHoldPoint() ~= nil)
        or (Sea and Sea.Solo ~= nil and Sea.Solo.Parent ~= nil)) and true or false
end

-- เควสที่มอนไม่เกิดในเซิร์ฟนี้ (ยืนรอที่จุดเกิด 15 วิไม่เจอสักตัว) = ข้าม 5 นาที ไปเควสถัดลงมา
-- วัดสด 2026-11-14: Kill 4 Dead Troupe Captain (3850) ไม่มีมอนเกิดเลยแม้ยืนที่ NPC -> ฟาร์มค้างไม่ตี
Farm.Missing = { }
Farm.MissingFor = 300

function Farm.IsMissing(Name)
    local At = Farm.Missing[Name]
    return At ~= nil and os.clock() - At < Farm.MissingFor
end

function Farm.Pick(From)
    local Level = Game.Level()
    for _, Quest in ipairs(Game.QuestList()) do
        if Quest.Level <= Level and not Farm.IsMissing(Quest.Name) then
            if not Quest.Boss then return Quest end
            if Game.FindMob({ [Quest.Mob] = true }, From) then return Quest end
        end
    end
    return nil
end

function Farm.Cancel()
    local Remote = Game.Remote("Functions", "EtcFunction")
    if Remote then pcall(function() Remote:InvokeServer("CancelQuest", { }) end) end
end

function Farm.Take(Name)
    if os.clock() - Farm.LastTake < 1 then return end
    Farm.LastTake = os.clock()
    local Remote = Game.Remote("Functions", "Quest")
    if Remote then pcall(function() Remote:InvokeServer("take", Name) end) end
end

-- NPC ที่ให้เควสนี้ (ไว้ลอยรอใกล้ ๆ ตอนมอนยังไม่เกิด)
function Farm.GiverOf(Name)
    for _, Quest in ipairs(Game.QuestList()) do
        if Quest.Name == Name then return Quest.Npc end
    end
    return nil
end

-- คืนชื่อมอนของเควสที่ทำอยู่ + ตำแหน่งสำรอง (NPC) ไว้ลอยรอ
-- ถือเควสเดิมอยู่ก็ต้องคืน NPC ด้วย: มอนเกิดเฉพาะใกล้ผู้เล่น (วัดสด: Dead Troupe Captain ไม่มีในแมพเลย
-- ตอนยืนห่าง 14k studs) - ไม่มีจุดรอ = ยืนนิ่งไม่ตี
function Farm.QuestStep(From)
    local Want = Farm.Pick(From)
    local Current = LocalPlayer.CurrentQuest.Value
    if Current ~= "" then
        local Data = Game.QuestData(Current)
        local Mob = Data and type(Data.Mob) == "string" and Data.Mob
        if Mob and Current:sub(1, 5) == "Kill " then
            local Level = tonumber(Data.Level) or 0
            local BossGone = (tonumber(Data.Ammount) or 1) == 1 and not Data.DailyQuest
                and not Game.FindMob({ [Mob] = true }, From)
            local Started = LocalPlayer.QuestProgress.Value > 0
            if not Farm.IsMissing(Current) and (Data.DailyQuest or (not BossGone and (not Want or Started or Level >= Want.Level))) then
                Farm.Quest = Current
                return Mob, Current, Farm.GiverOf(Current)
            end
        end
        if not Want then return nil end
        Farm.Cancel()
        task.wait(0.3)
    end
    if not Want then return nil end
    Farm.Take(Want.Name)
    Farm.Quest = Want.Name
    return Want.Mob, Want.Name, Want.Npc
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

function Farm.Step()
    local Character, Root = Game.Character()
    if not Character then
        Farm.Target, Farm.Hover = nil, nil
        return
    end

    -- Auto Boss: บอสที่เลือกเกิด = ตีก่อน (Stop Farm For Boss ปิด = รอจนไม่มีฟาร์มอื่นเปิดอยู่)
    -- บอสทะเล (Sea Event / Sea Boss / Galleon) ลอยสูงตาม Sea Boss Height + ระยะตีไกลขึ้น
    Farm.HeightOverride, Farm.Reach, Farm.Above = nil, 40, nil
    if Boss.Summoning then
        Farm.Target, Farm.Hover = nil, nil
        return
    end

    -- Tentacle ที่เราเรียก (SoloDamage = เรา) อยู่ได้จำกัดเวลา -> ตีก่อนทุกอย่าง (ก่อนหีบ / รอหีบ: ฆ่า Tentacle ตัวแรกแล้วเดิมลอยรอหีบ 45 วิ)
    local Solo = Sea and Sea.SoloTentacle and Sea.SoloTentacle()
    if Solo then
        Sea.BusyAt = os.clock()
        Farm.HeightOverride = tonumber(Config().SeaBossHeight) or 25
        Farm.Reach = Farm.HeightOverride + 160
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
    local Hold = Boss.ChestHoldPoint()
    if Hold then
        Farm.Target, Farm.Hover = nil, Hold
        return
    end

    -- Auto Sea 2 / 3 (Sea.Step ตั้ง Farm.Plan) มาก่อนบอส/ฟาร์ม: Target = ตีตัวนี้ / Mobs = ไล่มอน /
    -- Stand / Chop = Farm.Pin ยืนเอง (Chop ตี M1 ใส่ต้นไม้)
    local Plan = Farm.Plan
    if Plan then
        Farm.Target, Farm.Hover = nil, nil
        if Plan.Weapon then Game.WeaponKind, Game.WeaponKindUntil = Plan.Weapon, os.clock() + 1 end
        Farm.Above = Plan.Above
        if Plan.Sea then
            Farm.HeightOverride = tonumber(Config().SeaBossHeight) or 25
            Farm.Reach = Farm.HeightOverride + 160
        end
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
        elseif Plan.Mobs then
            Farm.Chase(Plan.Mobs, Plan.Npc, Root.Position, nil)
        end
        return
    end

    local Busy = Config().AutoFarmLevel or Config().AutoFarmMob
    local BossTarget = Boss.AnyOn() and (Config().BossInterrupt or not Busy) and Boss.Pick(Root.Position)
    if BossTarget then
        if Boss.Current and Boss.Current.Sea then
            Farm.HeightOverride = tonumber(Config().SeaBossHeight) or 25
            Farm.Reach = Farm.HeightOverride + 160
        end
        Farm.Target, Farm.Hover = BossTarget, nil
        return
    end

    local Names, Npc = { }, nil
    if Config().AutoFarmLevel then
        local Mob, _, Giver = Farm.QuestStep(Root.Position)
        if Mob then Names[Mob] = true end
        Npc = Giver
    elseif Config().AutoFarmMob then
        for _, Name in ipairs(Config().FarmMobs or { }) do Names[Name] = true end
    end

    -- Sea King ออกแล้ว (UNLEASHED) แต่ยังไม่มีโมเดล = ไปหาที่โซนของมันก่อนฟาร์ม (Stop Farm For Boss ปิด = รอจนไม่มีฟาร์ม)
    local SeaKingKey = ReplicatedStorage:GetAttribute("Hydra") == true and "HydraSeaKing" or "SeaKing"
    local SeaPoint = Config().AutoSeaEvent and (Config().BossInterrupt or not Busy)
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

-- ไล่มอนตามชื่อ: เจอ = ตี / ไม่เจอ = ลอยรอที่จุดเกิดที่รู้ -> ถามเกม (GetEntityLocation) -> บินวนหารอบ NPC เควส
-- Npc = ชื่อ NPC ใน AllNPC หรือ Vector3 / Quest = เควสที่ข้ามได้ถ้าหาครบทุกวงไม่เจอ
function Farm.Chase(Names, Npc, From, Quest)
    local Target = Game.FindMob(Names, From)
    Farm.Target = Target
    if Target then
        Farm.Hover = nil
        Farm.SearchKey = nil
        return
    end

    Farm.Hover = nil
    for Name in pairs(Names) do
        if Game.Spawns[Name] then Farm.Hover = Game.Spawns[Name] break end
    end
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
    if Quest then Farm.Missing[Quest] = os.clock() end
    Farm.SearchKey = nil
    Farm.Hover = Center
end

-- NPC ที่ให้เควสฆ่ามอนตัวนี้ (ไว้เป็นจุดค้นหา)
function Farm.NpcForMob(Name)
    for _, Quest in ipairs(Game.QuestList()) do
        if Quest.Mob == Name then return Quest.Npc end
    end
    return nil
end

-- ตำแหน่งรอบเป้า (แบบ Anime Zero): Above / Below = ลอยบน/ใต้เป้าตาม Height Offset, Orbit = วนเป็นวงเหนือหัวเป้า
Farm.Angle = 0
function Farm.StandPoint(Position, Dt)
    local C = Config()
    if Farm.Above then return Position + Vector3.new(0, Farm.Above, 0) end
    local Height = Farm.HeightOverride or tonumber(C.PositionHeight) or 8
    if C.AttackPosition == "Below" and not Farm.HeightOverride then
        return Position - Vector3.new(0, Height, 0)
    elseif C.AttackPosition == "Orbit" then
        local Radius = tonumber(C.OrbitRadius) or 6
        Farm.Angle = (Farm.Angle + Dt * (tonumber(C.OrbitSpeed) or 5) * 0.6) % (math.pi * 2)
        return Position + Vector3.new(math.cos(Farm.Angle) * Radius, Height, math.sin(Farm.Angle) * Radius)
    end
    return Position + Vector3.new(0, Height, 0)
end

-- ตรึงตัวละครที่จุดรอบเป้า หันเข้าหาเป้า + ทะลุกำแพง ทุกเฟรม / ไม่มีเป้า = ลอยสูงรอที่จุดเกิด
function Farm.Pin(Dt)
    local Character, Root = Game.Character()
    if not Root then return end
    local Goal
    local TargetRoot = Farm.Target and Game.MobRoot(Farm.Target)
    if Boss.Summoning then
        TargetRoot = nil
        Goal = CFrame.new(Boss.Summoning + Vector3.new(0, 4, 0))
    elseif Farm.Chest and Farm.Chest.Parent then
        TargetRoot = nil
        if Boss.IslandWalk(Character, Root, Farm.Chest) then
            Aim.Point = nil
            return
        end
        Goal = Farm.Chest.CFrame
    elseif TargetRoot and Dodge and Dodge.Active() then
        Goal = CFrame.lookAt(Dodge.Point(Root, TargetRoot), TargetRoot.Position)
    elseif TargetRoot then
        local Position = TargetRoot.Position
        Goal = CFrame.new(Farm.StandPoint(Position, Dt), Position)
    elseif Farm.Plan and Farm.Plan.SafePosition then
        Goal = CFrame.new(Farm.Plan.SafePosition)
    elseif Farm.Plan and Farm.Plan.Stand then
        Goal = CFrame.new(Farm.Plan.Stand + Vector3.new(0, 3, 0))
    elseif Farm.Plan and Farm.Plan.Hold and Farm.HoldAt then
        -- เกมวาร์ปไปห้องถัดไป (ขยับไกลในเฟรมเดียว) = ค้างที่ใหม่แทน
        if (Root.Position - Farm.HoldAt).Magnitude > 50 then Farm.HoldAt = Root.Position end
        Goal = CFrame.new(Farm.HoldAt)
    elseif Farm.Plan and Farm.Plan.Chop then
        Goal = Farm.Plan.Chop
    elseif Farm.Hover then
        Goal = CFrame.new(Farm.Hover + Vector3.new(0, (tonumber(Config().PositionHeight) or 8) + 15, 0))
    end
    if not Goal then
        Aim.Point = nil
        return
    end
    Root.CFrame = Goal
    Root.AssemblyLinearVelocity = Vector3.zero
    Root.AssemblyAngularVelocity = Vector3.zero
    for _, Part in ipairs(Character:GetChildren()) do
        if Part:IsA("BasePart") and Part.CanCollide then Part.CanCollide = false end
    end
    Aim.Update(Root, TargetRoot)
end

function Farm.Attack()
    local Module = Farm.AttackModule()
    if Module then pcall(Module.M1) end
end

-- พร้อมตีไหม (มีเป้าในระยะ / ถืออาวุธ / ไม่ได้กดสกิลอยู่) -> คืนโมดูลสกิลของอาวุธ
function Farm.AttackModule()
    if Dodge and Dodge.Active() then return nil end
    local TargetRoot = Farm.Target and Game.MobRoot(Farm.Target)
    local _, Root = Game.Character()
    local Chop = not TargetRoot and Farm.Plan and Farm.Plan.Chop
    if not (Root and (TargetRoot or Chop)) then return end
    if TargetRoot and (TargetRoot.Position - Root.Position).Magnitude > (Farm.Reach or 40) then return end
    local Name = Game.WeaponName()
    if not (Name and Game.Equip(Name)) then return end
    if Skill.Casting then return end
    local Module = Game.SkillModule(Name)
    if not (Module and type(Module.M1) == "function") then return nil end
    return Module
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
            local Want = Farm.Pick(Root and Root.Position)
            if Want and Want.Name == Farm.Quest then return "Repeat" end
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

-- Boss attacks arrive through EntityAnimate; skills arrive through NPCSkill_Effect.
-- Retreat during their hit window, then resume the same farm target.
Dodge = { Until = 0, Target = nil, Distance = 90 }
function Dodge.LastCombo(Model)
    local Animations = ReplicatedStorage.Chest.Assets.Modules.EntityClient.Animations
    local Set = Animations:FindFirstChild(Model.Name) or Animations:FindFirstChild("Default")
    local Last = 0
    for _, Animation in ipairs(Set and Set:GetChildren() or { }) do
        local Index = tonumber(Animation.Name:match("^Attack(%d+)$"))
        if Index then Last = math.max(Last, Index) end
    end
    return Last
end
function Dodge.IsBoss(Model)
    if not Model then return false end
    if Model:GetAttribute("Boss") ~= nil then return true end
    local Parent = Model.Parent
    return Parent and (Parent.Name == "Boss" or Parent.Name == "SeaMonster" or Parent.Name == "GhostMonster") or false
end
function Dodge.Warn(Model, Duration)
    if not (Alive() and Config().AutoDodge and Farm.Running and Farm.Target == Model and Dodge.IsBoss(Model)) then return end
    Dodge.Target = Model
    Dodge.Until = math.max(Dodge.Until, os.clock() + Duration)
end
function Dodge.Active()
    return Config().AutoDodge and Dodge.Target == Farm.Target and Dodge.IsBoss(Farm.Target)
        and os.clock() < Dodge.Until and Game.MobRoot(Farm.Target) ~= nil
end
function Dodge.Point(Root, TargetRoot)
    local Away = Root.Position - TargetRoot.Position
    Away = Vector3.new(Away.X, 0, Away.Z)
    if Away.Magnitude < 1 then Away = Vector3.new(TargetRoot.CFrame.LookVector.Z, 0, -TargetRoot.CFrame.LookVector.X) end
    return TargetRoot.Position + Away.Unit * Dodge.Distance + Vector3.new(0, math.max(20, tonumber(Config().PositionHeight) or 8), 0)
end
function Dodge.Start()
    if Dodge.Connected then return end
    Dodge.Connected = true
    local Animate = Game.Remote("Events", "EntityAnimate")
    if Animate then TrackConnection(Animate.OnClientEvent:Connect(function(Model, Action, Name)
        if Action ~= "PlayAnimation" and Action ~= "PlayAnimationId" then return end
        if type(Name) ~= "string" then return end
        local Attack = tonumber(Name:match("^Attack(%d+)$"))
        if Attack then
            if typeof(Model) == "Instance" and Dodge.LastCombo(Model) > 0 and Attack >= Dodge.LastCombo(Model) then Dodge.Warn(Model, 1.4) end
        elseif Name ~= "Idle" and Name ~= "Walk" and Name ~= "Walking" then Dodge.Warn(Model, 2) end
    end)) end
    local Effect = Game.Remote("Events", "NPCSkill_Effect")
    if Effect then TrackConnection(Effect.OnClientEvent:Connect(function(Source, _, _, Name)
        if type(Name) ~= "string" or Name == "ChestOpen" then return end
        if typeof(Source) == "Instance" then
            local Model = Source:IsA("Model") and Source or Source:FindFirstAncestorOfClass("Model")
            Dodge.Warn(Model, 2.5)
        end
    end)) end
end

function Farm.Start()
    if Farm.Running then return end
    Farm.Running = true
    Dodge.Start()
    Farm.Gen = (Farm.Gen or 0) + 1
    Farm.Beat = os.clock()
    local Gen = Farm.Gen
    -- hook พัง = ฟาร์มยังต้องวิ่ง (เดิม error ตรงนี้ = Running ค้าง true ไม่มีลูป)
    local HookOk, HookErr = pcall(Farm.HookRepeat)
    if not HookOk then warn("[ValkyrieHub] QuestRepeat hook: " .. tostring(HookErr)) end
    if Config().SilentAim then
        local AimOk, AimErr = pcall(Aim.Hook)
        if not AimOk then warn("[ValkyrieHub] Silent Aim hook: " .. tostring(AimErr)) end
    end

    Farm.Connection = TrackConnection(RunService.Heartbeat:Connect(function(Dt)
        if Farm.On() then pcall(Farm.Pin, Dt) end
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
            pcall(Farm.Attack)
            task.wait(math.clamp(tonumber(Config().AttackDelay) or 0.15, 0.05, 2))
        end
    end)

    task.spawn(function()
        while Farm.On() and Gen == Farm.Gen do
            if (Config().AutoSkill or Config().AutoTransform) and not Dodge.Active() then
                local Ok, Err = pcall(Skill.Step)
                if not Ok then
                    Skill.Casting = false
                    warn("[ValkyrieHub] Skill: " .. tostring(Err))
                end
            end
            task.wait(0.3)
        end
    end)
end

function Farm.Stop()
    if not Farm.Running then return end
    Farm.Running = false
    Farm.Target, Farm.Hover = nil, nil
    if Farm.Connection then
        pcall(function() Farm.Connection:Disconnect() end)
        Farm.Connection = nil
    end
    Farm.UnhookRepeat()
    Aim.Point = nil
    Aim.Unhook()
end

function Farm.Refresh()
    if Farm.On() then Farm.Start() else Farm.Stop() end
end

-- กันฟาร์มไม่เริ่ม: เดิมพึ่ง callback ของ toggle ตอนสร้าง UI อย่างเดียว - build บนเว็บ (obf) โหลดแล้วฟาร์มไม่เริ่ม
-- จนกว่าจะกด toggle ใหม่ (วัดสด 2026-11-15: ตัวนิ่งที่เดิม ทั้งที่ Auto Sea Event เปิด) -> ทุก 3 วิ ควรทำงานแต่ไม่วิ่ง
-- (ไม่ได้เริ่ม / ลูปตายค้าง Running = true) = เริ่มใหม่
task.spawn(function()
    task.wait(3)
    while Alive() do
        local Ok, Should = pcall(Farm.On)
        if Ok and Should then
            if Farm.Running and os.clock() - (Farm.Beat or 0) > 10 then pcall(Farm.Stop) end
            if not Farm.Running then pcall(Farm.Start) end
        end
        task.wait(3)
    end
end)

local FarmSection = MainPage:Section({ Name = "Farm Level", Icon = "swords", Side = 1 })

FarmSection:Toggle({
    Name = "Auto Farm Level",
    Description = "Take the best quest for your level, kill the mobs and repeat it",
    Flag = "KLAutoFarmLevel",
    Default = Config().AutoFarmLevel,
    Callback = function(Value)
        Config().AutoFarmLevel = Value
        SaveConfiguration()
        Farm.Refresh()
    end
})

-- Auto Executor: hub ต้องรันใหม่ทุกครั้งที่ย้าย place (ย้าย Sea / ย้ายเซิร์ฟ) -> queue_on_teleport โค้ด loader
-- เดิม queue เฉพาะตอนมี getgenv().ValkyrieLoader (loader ไม่ได้ตั้ง = ไม่เคย queue) และเฉพาะตอนเปิด Auto Join
-- (ผู้ใช้ 2026-10-06: Auto Executor ไม่ทำงาน) -> ใช้ loader ของเว็บเสมอ (key อยู่ในไฟล์ MyKey หลังยืนยันครั้งแรก
-- ส่ง LicenseKey / Mode ที่ตั้งไว้ต่อให้ด้วย) / queue ตั้งแต่โหลด ไม่รอ OnTeleport: วาร์ปที่ server สั่ง
-- (กด Leave / หมดคิว) บาง executor ไม่ยิง OnTeleport ทัน
-- วัดสด: executor เก็บ queue ได้อันเดียว อันหลังทับ (DexBridge queue ตัวเองตอน OnTeleport = ของเราหาย)
-- -> queue ซ้ำตอนเริ่มวาร์ปด้วย (หน่วง 0.3 วิ ให้เป็นอันหลังสุด) / executor ที่เก็บได้หลายอัน = โค้ดกันรันซ้ำเอง
do
local LoaderUrl = "https://www.valkyriehub.net/api/raw/loading"
local LoaderQueuedAt = nil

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
local TS = game:GetService("TeleportService")
local HS = game:GetService("HttpService")
local Me = Players.LocalPlayer
while not Me do task.wait() Me = Players.LocalPlayer end
local Want = { }
for Name in WantText:gmatch("[^,]+") do Want[Name] = true end
local function Run()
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
    local SK, GS = RS:GetAttribute("SeaMonsterSpawnText"), RS:GetAttribute("GhostShipSpawnText")
    if SK == nil and GS == nil then return nil end
    for _, Name in ipairs({ "SeaMonster", "GhostMonster" }) do
        local F = workspace:FindFirstChild(Name)
        if F then
            for _, M in ipairs(F:GetChildren()) do
                if Want[Name == "GhostMonster" and "Ghost Ship" or M.Name] then return true end
            end
        end
    end
    local Hydra = RS:GetAttribute("Hydra") == true
    local King = (Hydra and Want.HydraSeaKing) or (not Hydra and Want.SeaKing)
    local A, B = Secs(SK), Secs(GS)
    local Dead = false
    local Island = workspace:FindFirstChild("Island")
    for _, Each in ipairs(Island and Island:GetChildren() or { }) do
        local Clock = (Each.Name:find("^Legacy Island") or Each.Name:find("^Hydra Island")) and Each:FindFirstChild("ClockTime")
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
    local Request = request or http_request or (syn and syn.request) or (http and http.request)
    local Queue = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
    if not (Request and Queue) then return false end
    local Ok, Res = pcall(Request, {
        Url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&excludeFullGames=true&limit=100"):format(game.PlaceId),
        Method = "GET",
    })
    if not (Ok and type(Res) == "table" and Res.Body) then return false end
    local Fine, Data = pcall(function() return HS:JSONDecode(Res.Body) end)
    if not (Fine and type(Data) == "table" and type(Data.data) == "table") then return false end
    local List = { }
    for _, S in ipairs(Data.data) do
        local P, C = tonumber(S.playing), tonumber(S.maxPlayers)
        if type(S.id) == "string" and S.id ~= game.JobId and not Seen:find(S.id:sub(1, 8), 1, true)
            and P and C and P < C - 1 then table.insert(List, S.id) end
    end
    local Q = "====="
    local Next = ("local SRC = [" .. Q .. "[%s]" .. Q .. "] loadstring(SRC)(SRC, %d, %q, %d, %q, %q)"):format(SRC, N + 1, WantText, Minutes, LOADER, Seen:sub(-360))
    local Failed = false
    local Conns = {
        TS.TeleportInitFailed:Connect(function(P) if P == Me then Failed = true end end),
        Me.OnTeleport:Connect(function(State)
            if State == Enum.TeleportState.Started then task.delay(0.3, function() pcall(Queue, Next) end) end
        end),
    }
    for _ = 1, 5 do
        if #List == 0 then break end
        local Id = table.remove(List, math.random(#List))
        Failed = false
        pcall(Queue, Next)
        pcall(function() TS:TeleportToPlaceInstance(game.PlaceId, Id, Me) end)
        local T = os.clock()
        while os.clock() - T < 8 and not Failed do task.wait(0.1) end
    end
    for _, C in ipairs(Conns) do C:Disconnect() end
    return false
end
local T = os.clock()
while RS:GetAttribute("SeaMonsterSpawnText") == nil and RS:GetAttribute("GhostShipSpawnText") == nil and os.clock() - T < 4 do task.wait(0.1) end
if N >= 30 or Good() ~= false then return Run() end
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
            SeaHopBody, table.concat(Names, ","), math.floor(tonumber(Minutes) or 5), LoaderSource(), game.JobId:sub(1, 8)),
    }
end
function QueueLoader()
    if not getgenv().ConfigurationTable.AutoExecutor then return end
    local Queue = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
    if type(Queue) ~= "function" then return end
    local Code = (SeaHopQueue and os.clock() - SeaHopQueue.At < 60) and SeaHopQueue.Code or LoaderSource()
    if pcall(Queue, Code) then LoaderQueuedAt = os.clock() end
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
local Items = { List = { }, ByKey = { }, TalkAt = { }, Said = { }, WantSea = { } }

function Items.G(Name, ...)
    local Ok, Result = pcall(function(...) return getrenv()._G[Name](LocalPlayer, ...) end, ...)
    return Ok and Result or nil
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
-- -> กดด้วย GuiService.SelectedObject = Accept + ปุ่ม Return (ผู้ใช้ 2026-11-15, วัดสด: ยิง MouseButton1Click +
--    Activated เหมือนคลิกจริง ไม่ต้องรู้ตำแหน่งบนจอ) / ไม่ยิง = ถอยไปคลิกเมาส์ตรงปุ่มแบบเดิม
function Items.ClickAccept(Gui)
    local Accept = Gui:FindFirstChild("Dialogue") and Gui.Dialogue:FindFirstChild("Accept")
    local Started = os.clock()
    while Accept and Accept.Parent and not (Accept.Visible and Accept.AbsoluteSize.Y > 5) and os.clock() - Started < 15 do task.wait(0.2) end
    if not (Accept and Accept.Parent and Accept.Visible) then return false end
    local VIM = game:GetService("VirtualInputManager")
    local GuiService = game:GetService("GuiService")
    local Fired = false
    local Connection = Accept.Activated:Connect(function() Fired = true end)
    local Previous = GuiService.SelectedObject
    pcall(function()
        Accept.Selectable = true
        GuiService.SelectedObject = Accept
        task.wait(0.1)
        VIM:SendKeyEvent(true, Enum.KeyCode.Return, false, game)
        task.wait(0.05)
        VIM:SendKeyEvent(false, Enum.KeyCode.Return, false, game)
    end)
    local Waited = os.clock()
    while not Fired and os.clock() - Waited < 0.6 do task.wait(0.05) end
    pcall(function() if GuiService.SelectedObject == Accept then GuiService.SelectedObject = Previous end end)
    Connection:Disconnect()
    if Fired then return true end
    local Menu = Library.MileniumWindow
    local Shown = LibraryMilenium and LibraryMilenium["items"] and LibraryMilenium["items"].Enabled
    if Shown and Menu then pcall(Menu.toggle_menu, false) task.wait(0.3) end
    local Point = Accept.AbsolutePosition + Accept.AbsoluteSize / 2 + GuiService:GetGuiInset()
    pcall(function()
        VIM:SendMouseButtonEvent(Point.X, Point.Y, 0, true, game, 0)
        task.wait(0.05)
        VIM:SendMouseButtonEvent(Point.X, Point.Y, 0, false, game, 0)
    end)
    if Shown and Menu then task.delay(0.5, function() pcall(Menu.toggle_menu, true) end) end
    return true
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

-- ของ -> มอนที่ดรอป (ทะเลนี้ = มีเควสฆ่ามอนตัวนั้น) เรียงโอกาสดรอปมากก่อน
function Items.Sources(Item)
    local Configs = Game.Require(Chest:FindFirstChild("Assets") and Chest.Assets:FindFirstChild("Modules")
        and Chest.Assets.Modules:FindFirstChild("EntityLoot") and Chest.Assets.Modules.EntityLoot:FindFirstChild("LootConfigs"))
    if not Configs then return { } end
    local Here = { }
    for _, Quest in ipairs(Game.QuestList()) do Here[Quest.Mob] = Quest end
    local List = { }
    for Mob, Drops in pairs(Configs) do
        if Here[Mob] and type(Drops) == "table" then
            for _, Drop in pairs(Drops) do
                if type(Drop) == "table" and Drop.ItemName == Item then
                    table.insert(List, { Mob = Mob, Chance = tonumber(Drop.Chance) or 0, Npc = Here[Mob].Npc })
                end
            end
        end
    end
    table.sort(List, function(A, B) return A.Chance > B.Chance end)
    return List
end

-- ฟาร์มของจนครบ Need ชิ้น (Log = ตัดต้นไม้) / ทะเลนี้ไม่มีแหล่ง = nil
function Items.Gather(Item, Material, Need)
    local Have = Boss.MaterialCount(Material)
    if Have >= Need then return nil end
    if Material == "Log" then
        Items.Say(Item, ("Chopping trees: Log %d/%d"):format(Have, Need))
        return Sea.ChopPlan()
    end
    local Sources = Items.Sources(Material)
    if #Sources == 0 then
        Items.Say(Item, ("Need %s %d/%d (no source in this sea)"):format(Material, Have, Need))
        return nil
    end
    local Set = { }
    for _, Source in ipairs(Sources) do Set[Source.Mob] = true end
    Items.Say(Item, ("Farming %s %d/%d"):format(Material, Have, Need))
    return { Mobs = Set, Npc = Sources[1].Npc }
end

-- ฆ่าบอส/มอนตามชื่อ (รอที่จุดเกิด) / บอสเรียก (Boss.Summons) = เรียกเองถ้ามีไอเทม ไม่มี = ฟาร์มไอเทมเรียก
function Items.Kill(Item, Name, Label)
    if Game.FindMob({ [Name] = true }) then
        Items.Say(Item, "Fighting " .. (Label or Boss.Display(Name)))
        return { Mobs = { [Name] = true } }
    end
    local Info = Boss.Summons[Name]
    if Info then
        if Boss.MaterialCount(Info.Material) < 1 then return Items.Gather(Item, Info.Material, 1) end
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
    Items.Say(Item, "Waiting for " .. (Label or Boss.Display(Name)))
    return { Mobs = { [Name] = true }, Wait = true }
end

function Items.NeedBeli(Item, Amount)
    if Items.Stat("beli") >= Amount then return true end
    Items.Say(Item, ("Need $%s (have $%s)"):format(Game.Format(Amount), Game.Format(Items.Stat("beli"))))
    return false
end
function Items.NeedGem(Item, Amount)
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
                Items.Set({ Key = Key }, false)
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
                    local Plan = Item.Step(Item, Pass == 2)
                    if Plan and not Plan.Wait then
                        Items.Announce(Item)
                        Items.WaitSince = nil
                        return Plan
                    end
                    if Plan and not Waiting then Waiting, WaitItem = Plan, Item end
                end
            end
        end
        if Waiting then
            Items.Announce(WaitItem)
            Items.WaitSince = Items.WaitSince or os.clock()
            return Waiting
        end
    end
    Items.Announce(First)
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
        return Items.Equipped("Sword", "Muramasa") or Items.InSea(2)
    end,
    Step = function(Item)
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
for _, Each in ipairs({ { "BuyArmament", "Armament", "BusoShop", "BusoShopValue", 500000 }, { "BuyObservation", "Observation", "KenShop", "KenShopValue", 1500000 } }) do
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
    Key = "DragonClawV2", Name = "Dragon Claw V2", Group = "Melee",
    Desc = "30 Dragon Scale -> beat Pondere 25 times -> $25M. Needs Human V2 and Dragon Claw equipped",
    Owned = function() return Items.Awake("DragonClaw") or (Items.Progress("DragonClawV2") or 0) >= 28 end,
    Check = function()
        if not Items.Awake("HumanV2") then return "Need Human V2 first" end
        if Game.Stat("FightingStyle") ~= "DragonClaw" then return "Equip Dragon Claw first" end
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
    return "Equip " .. (Items.Display[Name] or Name) .. " first"
end

-- เรือ / บอสทะเลที่ต้องฆ่าด้วยอาวุธที่ถือ (Sea King / Hydra / Ghost Ship) + บินหา Sea King ตอน UNLEASHED
function Items.HuntSea(Item, Keys, Label, Weapon)
    for Key in pairs(Keys) do Items.WantSea[Key] = os.clock() end
    Items.Say(Item, Label)
    local Plan = Items.SeaTarget(Keys)
    if not Plan and (Keys.SeaKing or Keys.HydraSeaKing) then
        local Search = Boss.SeaSearchPoint()
        Plan = Search and { Stand = Search } or nil
    end
    if Plan then Plan.Weapon = Weapon end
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
    for _, Each in ipairs(Boss.Alive(Boss.ByKey.SeaBoss, true)) do
        if Keys[Each.Key] then return { Target = Each.Model, Sea = true } end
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
    Items.Say(Item, ("%s - next sea boss in %s"):format(Label, tostring(ReplicatedStorage:GetAttribute("ThirdSeaMonsterSpawnText") or "?")))
    return { Wait = true }
end
-- อยู่ต่อเมื่อ: บอสที่ต้องการออกอยู่ / ตัวนับใกล้ถึง (ภายใน Spawn Within) / เพิ่ง SET SAIL (รอโมเดลโผล่ 20 วิ)
function Items.SeaBossStay(Keys)
    if Items.SeaBossTarget(Keys) then return true end
    local Text = ReplicatedStorage:GetAttribute("ThirdSeaMonsterSpawnText")
    local Left = Boss.TimerSeconds(Text)
    if Left then
        Items.SeaBossSailAt = nil
        return Left <= (tonumber(Config().SeaEventHopMinutes) or 5) * 60
    end
    if Text == nil then return false end
    -- ออกแล้วแต่เป็นตัวที่ไม่ได้ต้องการ / ไม่มีโมเดล = ย้าย (รอโมเดลโผล่ก่อน 20 วิ)
    Items.SeaBossSailAt = Items.SeaBossSailAt or os.clock()
    return os.clock() - Items.SeaBossSailAt < 20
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
            local Plan = Items.Kill(Item, "Prince Aria [Lv. 3700]", "Fiore boss with the sword")
            if Plan then Plan.Weapon = "Sword" end
            return Plan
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
    Key = "DarkLegV2", Name = "Dark Leg V2", Group = "Melee",
    Desc = "Master Of Dark Leg teaches V2 for $30M. Needs Dark Leg equipped and LeePung beaten (Observation V2 chain)",
    Owned = function() return Items.Awake("DarkLeg") end,
    Check = function()
        if not Items.Awake("Stranger Uncle Happy") then return "Beat LeePung first (Auto Observation V2)" end
        return Items.Equipped("Melee", "DarkLeg") or Items.InSea(2)
    end,
    Step = function(Item) return Items.Deliver(Item, "Master Of Dark Leg", nil, 30000000, "Learning at Master Of Dark Leg") end,
})
Items.Add({
    Key = "CyborgV2", Name = "Cyborg V2", Group = "Melee",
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
    Key = "WaterStyleV2", Name = "Water Style V2", Group = "Melee",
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
Items.Add({
    Key = "ElectroV2", Name = "Electro V2", Group = "Melee",
    Desc = "Carrot 300 -> beat Dragons -> Erast $25M. Needs Mink V2 and Electro equipped",
    Owned = function() return (Items.Progress("ElectroV2") or 0) >= 13 end,
    Check = function()
        if not Items.Awake("MinkV2") then return "Need Mink V2 first" end
        return Items.Equipped("Melee", "Electro") or Items.InSea(2)
    end,
    Step = function(Item)
        local Stage = Items.Progress("ElectroV2")
        if not Stage then
            return Items.Deliver(Item, "Electro Progression 1", { { "Carrot", 300 } }, nil, "Starting at Electro Progression 1")
        elseif Stage < 11 then
            local Plan = Items.Kill(Item, "Dragon [Lv. 5000]", ("Dragon %d/10"):format(Stage))
            if Plan then Plan.Weapon = "Melee" end
            return Plan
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
function Items.V3Step(Item, Chain, Style)
    local Etc = Game.Remote("Functions", "EtcFunction")
    local Chains = Game.Require(Chest.Assets.Modules:FindFirstChild("QuestChains"))
    if not (Etc and Chains and Chains[Chain]) then return nil end
    if os.clock() - (Item.AskedAt or -1e9) > 5 then
        Item.AskedAt = os.clock()
        local Ok, Index = pcall(Etc.InvokeServer, Etc, "GetQuestDialogue", Chain)
        Item.Index = Ok and tonumber(Index) or Item.Index
    end
    local Step = Item.Index and Chains[Chain][Item.Index]
    if not Step then
        Items.Say(Item, "Talk to the " .. Style .. " V3 master once first")
        return nil
    end
    if Step.Unlock then
        if os.clock() - (Item.PaidAt or -1e9) > 10 then
            Item.PaidAt, Item.AskedAt = os.clock(), nil
            Items.Say(Item, ("Unlocking step %d"):format(Item.Index))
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
                if Plan then Plan.Weapon = "Melee" end
                return Plan
            end
        end
    end
    if Step.Collect and (Step.Collect.M1_Hit or Step.Collect.Skill_Hit or Step.Collect.Damage) then
        Items.Say(Item, ("Step %d: farming with %s"):format(Item.Index, Style))
        Game.WeaponKind, Game.WeaponKindUntil = "Melee", os.clock() + 3
        return nil
    end
    Items.Say(Item, ("Step %d needs to be done by hand"):format(Item.Index))
    return nil
end
for _, Each in ipairs({ { "DarkLeg", "Dark Leg", "DarkLeg" }, { "Electro", "Electro", "Electro" }, { "Cyborg", "Cyborg", "Cyborg" }, { "DragonClaw", "Dragon Claw", "DragonClaw" } }) do
    local Chain, Name, Style = Each[1] .. "V3", Each[2], Each[3]
    Items.Add({
        Key = Chain, Name = Name .. " V3", Group = "Melee",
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
    ["SeaDragon"] = 2, ["FuryTentacle"] = 2, ["Sea King"] = 2, ["Skull King_SecondSea"] = 2,
    ["Monster [Lv. 2500]"] = 1,
    ["ThirdSeaDragon"] = 3, ["Eldritch Crab"] = 3,
    -- Third Sea (วัดสด 2026-11-15): บอสโลก + หีบ Depth King ระดับ T1..T5 (True Muramasa 1/2/3/7.5/15%)
    ["Bushido Ape [Lv. 5000]"] = 3, ["Pteranodon [Lv. 12500]"] = 3, ["Chaos Crab [Lv. 10000]"] = 3,
    ["Ashen Talon [Lv. 10000]"] = 3, ["Craberno [Lv. 15000]"] = 3,
    T1 = 3, T2 = 3, T3 = 3, T4 = 3, T5 = 3,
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

function Items.AllSources(Name)
    local List = { }
    for Mob, Drops in pairs(Items.Loot()) do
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
    local Area = workspace:FindFirstChild("Areas") and workspace.Areas:FindFirstChild("DepthKingLocation")
    local Text = Area and Area:GetAttribute("Text")
    Items.Say(Item, ("%s - Depth King spawns in %s"):format(Label, tostring(Text or "?")))
    local Left = Boss.TimerSeconds(Text)
    -- ใกล้เกิด (≤ 2 นาที) หรือขึ้นข้อความอื่น (ออกแล้ว) = ไปรอที่จุดเกิด / ยังนาน = รอแบบ Wait (ให้ Items ทำอย่างอื่น / ย้ายเซิร์ฟ)
    if Area and (not Left or Left <= 120) then return { Stand = Area.Position + Vector3.new(0, 60, 0) } end
    return { Wait = true }
end

function Items.DepthSoon()
    local Area = workspace:FindFirstChild("Areas") and workspace.Areas:FindFirstChild("DepthKingLocation")
    local Left = Area and Boss.TimerSeconds(Area:GetAttribute("Text"))
    return Area ~= nil and (not Left or Left <= (tonumber(Config().SeaEventHopMinutes) or 5) * 60)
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
    if Sea.Go(Index, 60) then Items.Say(Item, "Traveling to " .. Sea.Names[Index]) end
    return nil
end

-- ของ 1 ชิ้นจากดรอป: แหล่งในทะเลนี้ก่อน / Travel = ไม่มีในทะเลนี้ย้ายไปทะเลที่มี (คืน Far = ทะเลที่ต้องไป)
function Items.Obtain(Item, Name, Label, Travel)
    local Here, Far, Waiting, Local = Sea.Current(), nil, nil, nil
    local Sources = Items.AllSources(Name)
    for _, Source in ipairs(Sources) do
        if Source.Sea == Here or (Source.Sea == nil and Items.Present(Source.Mob)) then
            local Text = ("%s: %s (%s%%)"):format(Label, Items.SourceLabel(Source.Mob), tostring(Source.Chance))
            local Plan = Items.FromSource(Item, Source, Text)
            if Plan and not Plan.Wait then return Plan end
            Waiting, Local = Waiting or Plan, Local or Source
        elseif Source.Sea and not Far then
            Far = Source.Sea
        end
    end
    if Waiting then return Waiting end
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

function Items.Count(Name)
    local Count = Boss.MaterialCount(Name)
    if Count > 0 then return Count end
    return tonumber(Game.Stat(Name)) or 0
end

-- คราฟ: หาวัตถุดิบให้ครบ (ดรอป) แล้วไปคราฟที่ NPC / NPC ไม่อยู่ทะเลนี้ = nil
function Items.Craft(Item, Name, Recipe, Kind, Travel)
    local AllNPC = workspace:FindFirstChild("AllNPC")
    local Part = AllNPC and AllNPC:FindFirstChild(Recipe.CraftWith or "")
    if not (Part and Part:IsA("BasePart")) then return nil end
    for Material, Need in pairs(Recipe.MaterialNeed or { }) do
        local Have = Items.Count(Material)
        if Have < Need then
            return Items.Obtain(Item, Material, ("%s %d/%d"):format(Material, Have, Need), Travel)
        end
    end
    Items.Say(Item, ("Crafting %s at %s"):format(Items.Display[Name] or Name, Recipe.CraftWith))
    local _, Root = Game.Character()
    if Root and (Root.Position - Part.Position).Magnitude < 12 and os.clock() - (Items.CraftAt or -1e9) > 15 then
        Items.CraftAt = os.clock()
        task.spawn(function()
            local Etc = Game.Remote("Functions", "EtcFunction")
            local Craft = Game.Remote("Functions", Kind == "Accessory" and "CraftAccessory" or "CraftSword")
            if not (Etc and Craft) then return end
            pcall(Etc.InvokeServer, Etc, "SpecialShopGui", { GuiName = "CraftingUI2", CraftWith = Recipe.CraftWith })
            task.wait(1)
            pcall(Craft.InvokeServer, Craft, Name, "CraftingUI2")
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
    if Item.Recipe and #Items.AllSources(Item.Art) == 0 then
        Items.Say(Item, ("Craft at %s (not in this sea)"):format(tostring(Item.Recipe.CraftWith)))
        return nil
    end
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
local Dungeon = {
    Height = 20, Clears = 0, RestHp = 0.9, RestMax = 150, RestMinLeft = 300,
    SafeStartHp = 0.65, SafeResumeHp = 0.9, SafeMax = 180,
}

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

-- บอส (attr Boss จาก CreateEnemy) ก่อน แล้วค่อยตัวใกล้สุด / นับตัวที่ยังไม่ตาย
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
            if not Best or (Boss and not BestBoss) or (Boss == BestBoss and Distance < BestDistance) then
                Best, BestDistance, BestBoss = Model, Distance, Boss
            end
        end
    end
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
    if Humanoid.Health / math.max(Humanoid.MaxHealth, 1) < Dungeon.RestHp then return false end
    return true
end

-- Plan.Find ของ Farm (ทุก 0.2 วิ): nil = ค้างตำแหน่ง (พัก / ห้องว่าง)
function Dungeon.Find(From)
    local Target, Count = Dungeon.Target(From)
    local Floor = ReplicatedStorage:GetAttribute("DungeonFloor")
    -- ชั้นใหม่ / ระลอกใหม่ (floor 5 มีหลายระลอก) = พักได้อีกครั้ง
    if Dungeon.RestFloor ~= Floor or Count > 1 then
        Dungeon.RestFloor, Dungeon.RestSince, Dungeon.RestDone = Floor, nil, false
    end
    local Character = LocalPlayer.Character
    local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
    if Config().DungeonSafeMode and Humanoid and Humanoid.Health > 0 then
        local Ratio = Humanoid.Health / math.max(Humanoid.MaxHealth, 1)
        if Dungeon.Safing or Ratio <= Dungeon.SafeStartHp then
            local StartingSafe = not Dungeon.Safing
            Dungeon.Safing = true
            Dungeon.SafeSince = Dungeon.SafeSince or os.clock()
            local _, Root = Game.Character()
            if StartingSafe and Root then
                local Direction = Target and Game.MobRoot(Target)
                -- Dungeon bosses can hit from 2,700+ studs; retreat well above their range.
                local Offset = Vector3.new(0, 4800, 0)
                if Direction then
                    local Delta = Root.Position - Direction.Position
                    Delta = Vector3.new(Delta.X, 0, Delta.Z)
                    if Delta.Magnitude <= 1 then
                        local Right = Direction.CFrame.RightVector
                        Delta = Vector3.new(Right.X, 0, Right.Z)
                    end
                    if Delta.Magnitude <= 1 then Delta = Vector3.new(1, 0, 0) end
                    Offset += Delta.Unit * 8000
                end
                Dungeon.SafePosition = Root.Position + Offset
            end
            if Farm.Plan then Farm.Plan.SafePosition = Dungeon.SafePosition end
            Dungeon.Resting = false
            if os.clock() - Dungeon.SafeSince >= Dungeon.SafeMax then
                local Set = Library.SetFlags and Library.SetFlags["KLAutoDungeon"]
                if Set then pcall(Set, false) end
                Config().AutoDungeon = false
                SaveConfiguration()
                Dungeon.Safing = false
                Library:Notify("Valkyrie Hub", "Dungeon Safe Mode: health did not recover; Auto Dungeon stopped", 10)
            end
            return nil
        elseif Ratio >= Dungeon.SafeResumeHp then
            Dungeon.Safing, Dungeon.SafeSince, Dungeon.SafePosition = false, nil, nil
            if Farm.Plan then Farm.Plan.SafePosition = nil end
            Farm.HoldAt = nil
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
            return nil
        end
    end
    Dungeon.Resting = false
    return Target
end

-- เวลาโดนตีล่าสุด (พักแล้วโดนตี = เลิกพัก ฆ่าเลย)
function Dungeon.WatchHits(Humanoid)
    if Dungeon.Watched == Humanoid then return end
    Dungeon.Watched = Humanoid
    -- ตายในดัน = ปิด Auto Dungeon (ตัวละครยังไม่แกร่งพอ ไม่วนเข้าไปตายซ้ำ)
    TrackConnection(Humanoid.Died:Connect(function()
        if not (Config().AutoDungeon and Dungeon.Inside()) then return end
        local Set = Library.SetFlags and Library.SetFlags["KLAutoDungeon"]
        if Set then pcall(Set, false) end
        Config().AutoDungeon = false
        SaveConfiguration()
        Library:Notify("Valkyrie Hub", ("Auto Dungeon: died on floor %s - turned off (character too weak for this dungeon)"):format(tostring(ReplicatedStorage:GetAttribute("DungeonFloor"))), 10)
    end))
    local Last = Humanoid.Health
    TrackConnection(Humanoid.HealthChanged:Connect(function(Value)
        if Value < Last - 50 then Dungeon.HitAt = os.clock() end
        Last = Value
    end))
end

-- จบดัน: DungeonClearUI (Time: mm:ss) โผล่ครั้งเดียวต่อรอบ
function Dungeon.WatchClear()
    if Dungeon.ClearConnection then return end
    Dungeon.ClearConnection = TrackConnection(LocalPlayer.PlayerGui.ChildAdded:Connect(function(Gui)
        if Gui.Name ~= "DungeonClearUI" or not Config().AutoDungeon then return end
        task.wait(1)
        local Time = Gui:FindFirstChild("TimeLabel", true)
        Dungeon.Clears = Dungeon.Clears + 1
        Library:Notify("Valkyrie Hub", ("Dungeon cleared (%s) - run #%d"):format(Time and Time.Text or "?", Dungeon.Clears), 6)
    end))
end

Dungeon.Options = {
    "First Sea - Dungeon Island",
    "Second Sea - Dugeon Island",
    "Third Sea - Land of Detention",
}
function Dungeon.OptionForSea(SeaName)
    return Dungeon.Options[table.find(Sea.Names, SeaName) or 2]
end
function Dungeon.SelectedSea()
    local Index = table.find(Dungeon.Options, Config().DungeonSea)
    if Index then return Index end -- config may already store the visible location name
    return table.find(Sea.Names, Config().DungeonSea) or 2 -- migrate previous sea-name setting
end

function Dungeon.Travel()
    local Wanted = Dungeon.SelectedSea()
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
    return { Find = Dungeon.Find, Above = Dungeon.Height, Hold = true, SafePosition = Dungeon.SafePosition }
end

function Dungeon.Join()
    local Pad = Dungeon.Pad()
    if not Pad then
        Sea.Say("Auto Dungeon: dungeon pad unavailable in " .. Sea.Names[Sea.Current()])
        return { }
    end
    local Text, Time = Dungeon.PadText()
    if Text:find("in progress") then
        Sea.Say("Auto Dungeon: another run is in progress - waiting at the pad")
    else
        Sea.Say(("Auto Dungeon: standing on the pad %s"):format(Time))
    end
    return { Stand = Pad.Position }
end

function Dungeon.Step()
    if not Config().AutoDungeon then return nil end
    pcall(Dungeon.WatchClear)
    local Character, Root = Game.Character()
    local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
    if not (Root and Humanoid and Humanoid.Health > 0) then return { } end

    if Dungeon.Inside() then
        return Dungeon.Fight(Character, Humanoid)
    end
    if Dungeon.Travel() then return { } end
    return Dungeon.Join()
end

-- ลูปเดียวตั้งแผนให้ Farm: Auto Dungeon -> Auto Sea 2/3 -> Items
function Sea.Start()
    if Sea.Running then return end
    Sea.Running = true
    task.spawn(function()
        while Alive() and (Config().AutoDungeon or Config().AutoSea2 or Config().AutoSea3 or Items.AnyOn()) do
            local Ok, Plan = pcall(function() return Dungeon.Step() or Sea.Step() or Items.Step() end)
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
        Name = Each[1],
        Description = Each[3],
        Flag = "KL" .. Each[2],
        Default = Config()[Each[2]],
        Seperator = Each[2] == "AutoSea3",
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
    Seperator = false,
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

DungeonSection:Toggle({
    Name = "Dungeon Safe Mode",
    Description = "Retreat below 65% health, resume at 90%, stop Auto Dungeon if health does not recover in 180 seconds",
    Flag = "KLDungeonSafeMode",
    Default = Config().DungeonSafeMode,
    Seperator = true,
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

DungeonSection:Toggle({
    Name = "Auto Dungeon",
    Description = "Stand on the dungeon pad, clear all 5 floors and dodge boss combos and skills",
    Flag = "KLAutoDungeon",
    Default = Config().AutoDungeon,
    Seperator = false,
    Callback = function(Value)
        Config().AutoDungeon = Value
        SaveConfiguration()
        Sea.Said = nil
        if Value then Sea.Start() end
        Farm.Refresh()
    end
})

---- Farm Mob ----

local MobSection = MainPage:Section({ Name = "Farm Mob", Icon = "crosshair", Side = 2 })

MobSection:Toggle({
    Name = "Auto Farm Mob",
    Description = "Kill the selected mobs without taking quests (Auto Farm Level goes first)",
    Flag = "KLAutoFarmMob",
    Default = Config().AutoFarmMob,
    Seperator = true,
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
    for Order, Each in ipairs(Tabs) do
        local Name, Build = Each[1], Each[2]
        local Row = New("TextButton", { Parent = List, LayoutOrder = Order, AutoButtonColor = false, Text = "", BackgroundColor3 = RX.Raised, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34) }, { Round(8) })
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

function Popup.Show(State, Name)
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

-- ย้ายเซิร์ฟเมื่อหมวดที่เปิดไม่มีบอสสักตัว (ครบ Hop Wait)
BossUi.Hop = Loop("BossHop", "BossHop", 5, function()
    local _, Root = Game.Character()
    if not (Boss.AnyOn() and Root) or Boss.Pick(Root.Position) then
        Boss.NoneSince = nil
        return
    end
    Boss.NoneSince = Boss.NoneSince or os.clock()
    if os.clock() - Boss.NoneSince >= (tonumber(Config().BossHopWait) or 60) then
        Boss.NoneSince = nil
        Boss.Hop()
    end
end)
-- Hop For Sea Event: แต่ละเซิร์ฟนับเวลาเกิดเอง (ReplicatedStorage attr SeaMonsterSpawnText / GhostShipSpawnText
-- "hh:mm:ss", Hydra = true -> รอบหน้าเป็น Hydra) -> อีเวนต์ที่เลือกไม่อยู่ + จะเกิดช้ากว่า Spawn Within นาที = ย้ายเซิร์ฟ
-- ทะเลที่ไม่มีตัวนับ (ทะเลแรก) = ไม่ย้าย / Auto Sea 3 รอ Sea King's Blood = นับ Sea King (ไม่ใช่ Hydra) ด้วย
-- หีบหลังบอสทะเลตาย (workspace.Chest1..N: Model + RootPart + ChestAnim ไม่มี Prompt) -> ยืนทับ RootPart + touch
-- เปิดเมื่อ Auto Sea Event เปิด หรือ Auto Sea 3 ยังขาด Sea King's Blood / ลองหีบละ 6 วิ ไม่หาย = ข้าม
Boss.ChestTried = setmetatable({ }, { __mode = "k" })
-- server ยืนยันเปิดแล้ว (NPCSkill_Effect ..., "ChestOpen" ส่งชื่อเรา + { Target = หีบ }) = ไปหีบถัดไปทันที ไม่รอหีบหาย
Boss.ChestOpened = setmetatable({ }, { __mode = "k" })
do
    local Event = Game.Remote("Events", "NPCSkill_Effect")
    if Event then
        TrackConnection(Event.OnClientEvent:Connect(function(Who, _, Data, Kind)
            if Kind ~= "ChestOpen" or type(Data) ~= "table" or typeof(Data.Target) ~= "Instance" then return end
            if Who == LocalPlayer or Who == LocalPlayer.Name then
                Boss.ChestOpened[Data.Target] = true
                Boss.LastOpenAt = os.clock()
            end
        end))
    end
end
function Boss.ChestWanted()
    return Config().AutoSeaEvent or (Config().AutoSea3 and Boss.MaterialCount("Sea King's Blood") < 1)
        or (Items.WantChest and os.clock() - Items.WantChest < 10)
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

function Boss.CreditStep()
    local Now = os.clock()
    for _, Folder in ipairs(Boss.Folders()) do
        for _, Model in ipairs(Folder:GetChildren()) do
            local Root = Boss.DropsChest(Model) and Game.MobRoot(Model)
            if Root and Boss.MyTag(Model) then Boss.Hit[Model] = Root.Position end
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
        elseif not Model.Parent or (Humanoid and Humanoid.Health <= 0) then
            Boss.Hit[Model] = nil
            table.insert(Boss.Credit, { Pos = Pos, At = Now, Area = Boss.SeaArea(Model.Name) })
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
    return Last.Pos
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
            if Root and Part and (Root.Position - Part.Position).Magnitude < 30 then
                Boss.ChestOpened[Data.Target] = true
                Boss.LastOpenAt = os.clock()
            end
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
    local Anim = Model:FindFirstChild("ChestAnim")
    local Controller = Model:FindFirstChildOfClass("AnimationController")
    local Animator = Controller and Controller:FindFirstChildOfClass("Animator")
    if not (Anim and Animator) then return end
    Boss.ChestWatched[Model] = true
    local function Check(Track)
        local Played = Track.Animation
        if Played and (Played == Anim or Played.AnimationId == Anim.AnimationId) then
            Boss.ChestOpened[Model] = true
            Boss.LastOpenAt = os.clock()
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
            local Tried = Boss.ChestTried[Model]
            if Tried and os.clock() - Tried > Boss.IslandTouch then
                -- touch ครบแล้ว = เปิดแล้ว (เลิกรอที่จุดตายด้วย ไม่งั้นค้างอีก ChestHold วิ)
                Boss.ChestOpened[Model] = true
                Boss.LastOpenAt = os.clock()
            elseif Part and Boss.IslandChestMine(Part) then
                Boss.ChestTried[Model] = Tried or os.clock()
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
            local Tried = Boss.ChestTried[Model]
            -- หีบ Minion (workspace.Chest ไม่มีเลข) = เดินชน (วัดสด 2026-11-15: MoveTo จากห่าง 6 studs -> ChestOpen)
            local Walk = Model.Name == "Chest"
            if Part and not Boss.ChestOpened[Model] and not (Tried and os.clock() - Tried > (Walk and 15 or 6))
                and Boss.ChestMine(Model, Part) then
                Boss.ChestTried[Model] = Tried or os.clock()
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

function Boss.SeaEventHopStep()
    if Sea.BusyAt and os.clock() - Sea.BusyAt < 15 then return end
    local Wanted = Boss.SeaEventWanted()
    if next(Wanted) == nil then return end
    for _, Each in ipairs(Boss.Alive(Boss.ByKey.SeaEvent, true)) do
        if Wanted[Each.Key] then return end
    end
    -- ตัวนับ SeaMonsterSpawnText ใช้ร่วม Sea King / Hydra (attr Hydra = รอบนี้เป็น Hydra) -> นับเฉพาะตัวที่เลือก
    -- ตัวที่ไม่ได้เลือกกำลังจะเกิด / ออกแล้ว = ไม่อยู่รอ ย้ายเลย (ผู้ใช้ 2026-11-15)
    local Hydra = ReplicatedStorage:GetAttribute("Hydra") == true
    local KingKey = Hydra and "HydraSeaKing" or "SeaKing"
    if Wanted[KingKey] and Boss.SeaSearchPoint() then return end
    local Monster = Boss.TimerSeconds(ReplicatedStorage:GetAttribute("SeaMonsterSpawnText"))
    local Ghost = Boss.TimerSeconds(ReplicatedStorage:GetAttribute("GhostShipSpawnText"))
    if not (Monster or Ghost) then return end
    local Soon, SoonKey = nil, nil
    if Monster and Wanted[KingKey] then Soon, SoonKey = Monster, KingKey end
    if Ghost and Wanted["Ghost Ship"] and (not Soon or Ghost < Soon) then Soon, SoonKey = Ghost, "Ghost Ship" end
    -- ตัวนับถึง 0 แล้วรีเซ็ตเป็นรอบใหม่ก่อนตัวบอสโผล่ (วัดสด: hub ย้ายหนีตอนเหลือ 00:00:08) -> เคยใกล้เกิดภายใน
    -- 5 นาทีที่ผ่านมา = อยู่ต่อ / หีบที่ยังไม่ได้เปิด = อยู่ต่อ
    if Soon and Soon <= (tonumber(Config().SeaEventHopMinutes) or 5) * 60 then
        Boss.SeaSoonAt, Boss.SeaSoonKey = os.clock(), SoonKey
        return
    end
    -- เคยใกล้เกิดภายใน 5 นาที = อยู่ต่อ เฉพาะตัวที่ยังเลือกอยู่ และรอบ Sea King / Hydra ยังเป็นตัวเดิม
    -- (นับถึง 0 แล้วรอบนี้กลายเป็น Hydra ที่ไม่ได้เลือก = ย้าย)
    if Boss.SeaSoonAt and os.clock() - Boss.SeaSoonAt < 300 then
        local Key = Boss.SeaSoonKey
        local King = Key == "SeaKing" or Key == "HydraSeaKing"
        if Wanted[Key] and not (King and Key ~= KingKey) then return end
        Boss.SeaSoonAt = nil
    end
    if Boss.ChestTarget() or Boss.ChestHoldPoint() then return end
    pcall(Boss.QueueSeaHop, Wanted, Config().SeaEventHopMinutes)
    Boss.Hop("No sea event soon - hopping server")
end
BossUi.SeaHop = Loop("SeaEventHop", "SeaEventHop", 2, Boss.SeaEventHopStep)

-- Items: ของที่เลือกเหลือแต่ "รอ" (บอสยังไม่เกิด / Hydra / Sea King / เรือผี) -> ย้ายเซิร์ฟ
--   รออีเวนต์ทะเล = ใช้กติกาเดียวกับ Hop For Sea Event (ตัวนับใกล้เกิด / หีบยังไม่เปิด = อยู่ต่อ)
--   รอบอสอื่น = รอครบ ItemHopMinutes นาทีแล้วย้าย
function Items.HopStep()
    if not (Items.AnyOn() and Items.WaitSince and Items.StepAt and os.clock() - Items.StepAt < 5) then return end
    if Sea.BusyAt and os.clock() - Sea.BusyAt < 15 then return end
    if Boss.ChestTarget() or Boss.ChestHoldPoint() then return end
    for _, At in pairs(Items.WantSea) do
        if os.clock() - At < 10 then return Boss.SeaEventHopStep() end
    end
    -- รอ Depth King: เซิร์ฟนี้ใกล้เกิด (ภายใน Spawn Within) / ออกแล้ว = อยู่ต่อ ไม่งั้นย้ายเลยไม่ต้องรอครบ ItemHopMinutes
    if Items.WantDepth and os.clock() - Items.WantDepth < 10 then
        if Items.DepthSoon() then return end
        return Boss.Hop("Depth King not soon - hopping server")
    end
    if Items.WantSeaBoss and os.clock() - Items.WantSeaBoss < 10 then
        if Items.SeaBossStay(Items.KioruKeys or { }) then return end
        return Boss.Hop("Sea boss not soon - hopping server")
    end
    if os.clock() - Items.WaitSince < (tonumber(Config().ItemHopMinutes) or 3) * 60 then return end
    Boss.Hop("Item boss not here - hopping server")
end
Items.Hop = Loop("ItemHop", "ItemHop", 10, Items.HopStep)

BossUi.Summon = Loop("BossSummon", "AutoSummonBoss", 5, Boss.SummonStep)
BossUi.Skull = Loop("SkullSummon", "SummonSkullKing", 10, Boss.SkullStep)
BossUi.After = { AutoSummonBoss = BossUi.Summon.Start, SummonSkullKing = BossUi.Skull.Start }

BossUi.Hints = {
    Quest = "Quest bosses respawn in 30-40s",
    Rare = "World bosses that show up rarely",
    Summon = "Summoned with their item at the quest NPC (Second Sea), then fought",
    SeaEvent = "Timed sea events (Second / Third Sea)",
    SeaBoss = "Serpent shows up in every sea, the others in the Third Sea",
    Galleon = "Galleons only sail in the Third Sea",
    Halloween = "Skull King can be summoned with 200 Candy (Second Sea)",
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

function BossUi.SeaLine()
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
            Text.Text = Library.Tr("Candy") .. ": " .. tostring(tonumber(Game.Stat("Candy")) or 0)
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
    local View = { Filter = "All", Search = "" }
    local Cards = { }
    local function Picked() return Config()[Key] or { } end
    local function Save(List)
        Config()[Key] = List
        SaveConfiguration()
    end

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
        local Live, Shown = BossUi.Live or { }, 0
        local Query = string.lower(View.Search)
        for _, Card in ipairs(Cards) do
            local At = table.find(Picked(), Card.Name)
            local Percent = Live[Card.Name]
            local Visible = (View.Filter == "All" or (View.Filter == "Alive" and Percent ~= nil) or (View.Filter == "Picked" and At ~= nil))
                and (Query == "" or string.find(string.lower(Boss.Display(Card.Name)), Query, 1, true) ~= nil)
            Card.Frame.Visible = Visible
            if Visible then Shown = Shown + 1 end
            Card.Render(At, Percent)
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
        local function Render(At, Percent)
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
            if Summon then Sub.Text = Summon.Material .. " x" .. Boss.MaterialCount(Summon.Material) end
        end
        local function Refresh() Render(table.find(Picked(), Name), (BossUi.Live or { })[Name]) end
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

-- Overview: ทุกหมวดในหน้าเดียว - เปิด/ปิด + ลำดับ (บนสุดตีก่อน) + เลือกกี่ตัว / เกิดอยู่กี่ตัว
function BossUi.BuildOverview(State, Page)
    local New, Tween, Label = Ui.New, Ui.Tween, Ui.Label
    BossUi.Header(Page, "Overview", "Turn categories on and set which goes first when several have a boss up")
    local Step = 60
    local Scroll = Ui.Scroller(Page, New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }), 50)
    local Holder = New("Frame", { Parent = Scroll, BackgroundTransparency = 1, Size = UDim2.new(1, -2, 0, #Boss.Kinds * Step) })
    local Items = { }
    local function Normalize()
        local Keys = { }
        for _, Kind in ipairs(Boss.Order()) do table.insert(Keys, Kind.Key) end
        Config().BossKindOrder = Keys
    end
    local function Render(Instant)
        Normalize()
        local Live = BossUi.Status()
        for Position, Key in ipairs(Config().BossKindOrder) do
            local Item = Items[Key]
            if Item then
                local Kind = Boss.ByKey[Key]
                local Goal = { Position = UDim2.new(0, 0, 0, (Position - 1) * Step) }
                if Instant then Item.Frame.Position = Goal.Position else Tween(Item.Frame, Goal, 0.18) end
                Item.Number.Text = tostring(Position)
                local On = Config()[Kind.Toggle]
                Item.Title.TextColor3 = On and DC.Text or DC.Muted
                local Count = 0
                for _, Name in ipairs(Boss.KindNames(Kind)) do
                    if Live[Name] then Count = Count + 1 end
                end
                local PickCount = #(Config()[Kind.List] or { })
                local Pick = PickCount > 0 and (PickCount .. " " .. Library.Tr("picked")) or Library.Tr("All bosses")
                Item.Sub.Text = Pick .. "  ·  " .. Count .. " " .. Library.Tr("alive")
                Item.Sub.TextColor3 = Count > 0 and DC.Good or DC.Dim
                Item.Switch()
            end
        end
    end
    local function Move(Key, Delta)
        Normalize()
        local List = Config().BossKindOrder
        local At = table.find(List, Key)
        local To = At and math.clamp(At + Delta, 1, #List)
        if not At or To == At then return end
        List[At], List[To] = List[To], List[At]
        SaveConfiguration()
        Render()
    end
    for _, Kind in ipairs(Boss.Kinds) do
        local Frame = New("Frame", { Parent = Holder, BackgroundColor3 = RX.Raised, Size = UDim2.new(1, -4, 0, Step - 8) }, { Ui.Round(10), Ui.Border() })
        local Number = Label({ Parent = Frame, Text = "", FontFace = DC.Bold, TextSize = 14, TextColor3 = DC.Muted, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(0, 40, 1, 0) })
        local Title = Label({ Parent = Frame, Text = Kind.Name, FontFace = DC.Bold, TextSize = 13, Position = UDim2.new(0, 40, 0, 8), Size = UDim2.new(1, -170, 0, 18) })
        local Sub = Label({ Parent = Frame, Text = "", TextSize = 11, TextColor3 = DC.Dim, Position = UDim2.new(0, 40, 0, 27), Size = UDim2.new(1, -170, 0, 16) })
        for Index, Each in ipairs({ { "▲", -1 }, { "▼", 1 } }) do
            local Button = New("TextButton", { Parent = Frame, AutoButtonColor = false, BackgroundColor3 = RX.Hover, Text = Each[1], FontFace = DC.Bold, TextSize = 11, TextColor3 = DC.Muted,
                AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10 - (2 - Index) * 34, 0.5, 0), Size = UDim2.new(0, 30, 0, 26) }, { Ui.Round(6) })
            Button.MouseEnter:Connect(function() Tween(Button, { BackgroundColor3 = RX.Lift, TextColor3 = RX.Text }) end)
            Button.MouseLeave:Connect(function() Tween(Button, { BackgroundColor3 = RX.Hover, TextColor3 = DC.Muted }) end)
            Button.MouseButton1Click:Connect(function() Move(Kind.Key, Each[2]) end)
        end
        local SwitchBox = New("Frame", { Parent = Frame, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -82, 0.5, 0), Size = UDim2.new(0, 46, 0, 30) })
        local _, Switch = Ui.Switch(SwitchBox, Kind.Toggle, function(Value)
            BossUi.SetToggle(Kind.Toggle, Value)
            Render()
        end)
        Items[Kind.Key] = { Frame = Frame, Number = Number, Title = Title, Sub = Sub, Switch = Switch }
    end
    Render(true)
    task.spawn(function()
        while Alive() and Page.Parent do
            task.wait(1)
            if State.Gui and State.Gui.Enabled and Page.Visible then Render() end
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
    Ui.Switch(Row(2, "Stop Farm For Boss", "Bosses interrupt Auto Farm Level / Mob - off = Auto Boss waits until those are off"), "BossInterrupt")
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
        { "Overview", function(Page) BossUi.BuildOverview(BossConfig, Page) end },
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

local function BossToggle(Section, Name, Key, Description, Seperator)
    Section:Toggle({
        Name = Name,
        Description = Description,
        Flag = "KL" .. Key,
        Default = Config()[Key],
        Seperator = Seperator,
        Callback = function(Value)
            Config()[Key] = Value
            SaveConfiguration()
            Farm.Refresh()
            if Value and BossUi.After[Key] then BossUi.After[Key]() end
        end
    })
end

---- ============ Auto Boss Tab ============ ----

local BossPage = Window:Page({ Name = "Auto Boss", Icon = "skull", Columns = 2 })

local BossSection = BossPage:Section({ Name = "Boss", Icon = "skull", Side = 1 })
BossToggle(BossSection, "Auto Quest Boss", "AutoBoss", "Fight the picked quest bosses when they spawn, other farms wait meanwhile")
BossToggle(BossSection, "Auto Rare Boss", "AutoRareBoss", "Fight rare world bosses (King Samurai, Expert Swordman, Ms. Mother, Dragon) when they show up")
BossToggle(BossSection, "Auto Summon Boss", "AutoSummonBoss", "Summon the picked bosses with their item at the quest NPC, then fight them (Second Sea)", true)
BossSection:Button({
    Name = "Boss Config",
    Callback = function() BossUi.Open(BossConfig) end
})
BossSection:Label("Pick bosses, their order and the category order", false)

local HopSection = BossPage:Section({ Name = "Server Hop", Icon = "shuffle", Side = 2 })
HopSection:Toggle({
    Name = "Hop When No Boss",
    Description = "Change server when no boss of the enabled categories (Boss, Sea Event, Halloween) is alive in this one",
    Flag = "KLBossHop",
    Default = Config().BossHop,
    Seperator = true,
    Callback = function(Value)
        Config().BossHop = Value
        SaveConfiguration()
        if Value then BossUi.Hop.Start() end
    end
})
HopSection:Slider({
    Name = "Hop Wait",
    Description = "Seconds to wait for a boss before changing server",
    Flag = "KLBossHopWait",
    Min = 10,
    Max = 300,
    Default = Config().BossHopWait,
    Suffix = "s",
    Seperator = false,
    Callback = function(Value)
        Config().BossHopWait = Value
        SaveConfiguration()
    end
})

---- ============ Sea Event Tab ============ ----

local SeaEventPage = Window:Page({ Name = "Sea Event", Icon = "waves", Columns = 2 })

local SeaEventSection = SeaEventPage:Section({ Name = "Sea Event", Icon = "waves", Side = 1 })
BossToggle(SeaEventSection, "Auto Sea Event", "AutoSeaEvent", "Fight Sea King / Hydra / Ghost Ship when the sea event spawns")
BossToggle(SeaEventSection, "Auto Sea Boss", "AutoSeaBoss", "Fight Serpent, Abyssal Tyrant, Chaos Kraken, Drakenfyr, Deepsea Crusher and Depth King")
BossToggle(SeaEventSection, "Auto Galleon", "AutoGalleon", "Fight Galleon bosses (Third Sea)", true)
SeaEventSection:Button({
    Name = "Sea Config",
    Callback = function() BossUi.Open(SeaConfig) end
})
SeaEventSection:Label("Pick sea bosses and their order", false)

local SeaHopSection = SeaEventPage:Section({ Name = "Server Hop", Icon = "shuffle", Side = 2 })
SeaHopSection:Toggle({
    Name = "Hop For Sea Event",
    Description = "Change server until one has the picked sea event up or spawning soon (also Sea King for Auto Sea 3)",
    Flag = "KLSeaEventHop",
    Default = Config().SeaEventHop,
    Seperator = true,
    Callback = function(Value)
        Config().SeaEventHop = Value
        SaveConfiguration()
        if Value then BossUi.SeaHop.Start() end
    end
})
SeaHopSection:Slider({
    Name = "Spawn Within",
    Description = "Stay when the sea event spawns within this many minutes",
    Flag = "KLSeaEventHopMinutes",
    Min = 1,
    Max = 30,
    Default = Config().SeaEventHopMinutes,
    Suffix = "m",
    Seperator = false,
    Callback = function(Value)
        Config().SeaEventHopMinutes = Value
        SaveConfiguration()
    end
})

local SeaSettingSection = SeaEventPage:Section({ Name = "Settings", Icon = "sliders-horizontal", Side = 2 })
SeaSettingSection:Slider({
    Name = "Sea Boss Height",
    Description = "Studs above Sea Event / Sea Boss / Galleon targets while attacking",
    Flag = "KLSeaBossHeight",
    Min = 5,
    Max = 80,
    Default = Config().SeaBossHeight,
    Seperator = false,
    Callback = function(Value)
        Config().SeaBossHeight = Value
        SaveConfiguration()
    end
})

---- ============ Halloween Tab ============ ----

local HalloweenPage = Window:Page({ Name = "Halloween", Icon = "ghost", Columns = 2 })

local HalloweenSection = HalloweenPage:Section({ Name = "Halloween", Icon = "ghost", Side = 1 })
BossToggle(HalloweenSection, "Auto Halloween Boss", "AutoHalloweenBoss", "Fight Skull King and Jack o lantern when they are up")
BossToggle(HalloweenSection, "Summon Skull King", "SummonSkullKing", "Summon Skull King with 200 Candy whenever it is not up (Second Sea)", true)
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
    local View = { Filter = "All", Search = "" }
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
    return Tabs
end

local ItemsPage = Window:Page({ Name = "Items", Icon = "gem", Columns = 2 })
local ItemSection = ItemsPage:Section({ Name = "Items", Icon = "gem", Side = 1 })
ItemSection:Toggle({
    Name = "Auto Get Items",
    Description = "Gets the picked items in order - pays Gems, Beli and materials itself",
    Flag = "KLItemAuto",
    Default = Config().ItemAuto,
    Seperator = true,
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
ItemSection:Toggle({
    Name = "Hop Server",
    Description = "Change server when the picked items only wait for a boss (Hydra, Sea King, Ghost Ship, rare bosses)",
    Flag = "KLItemHop",
    Default = Config().ItemHop,
    Callback = function(Value)
        Config().ItemHop = Value
        SaveConfiguration()
        if Value then Items.Hop.Start() end
    end
})
ItemSection:Slider({
    Name = "Hop Wait",
    Description = "Minutes to wait for a rare boss before hopping (sea events use Spawn Within)",
    Flag = "KLItemHopMinutes",
    Min = 1,
    Max = 15,
    Default = Config().ItemHopMinutes,
    Suffix = "m",
    Seperator = true,
    Callback = function(Value)
        Config().ItemHopMinutes = Value
        SaveConfiguration()
    end
})
ItemSection:Button({
    Name = "Item Config",
    Callback = function() Popup.Open(ItemConfig) end
})
ItemSection:Label("Pick swords, melee, accessories, haki and race", false)

---- ============ Farm Settings Tab ============ ----

local SettingsPage = Window:Page({ Name = "Farm Settings", Icon = "sliders-horizontal", Columns = 2 })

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
    Description = "Retreat when a boss finishes its combo or releases a skill, then resume attacking",
    Flag = "KLAutoDodge",
    Default = Config().AutoDodge,
    Callback = Setting("AutoDodge")
})

SkillSection:Toggle({
    Name = "Silent Aim",
    Description = "Skills aim at the farm target (raycast hit point on the mob) instead of your mouse",
    Flag = "KLSilentAim",
    Default = Config().SilentAim,
    Seperator = true,
    Callback = function(Value)
        Config().SilentAim = Value
        SaveConfiguration()
        if Value and Farm.Running then
            Aim.Hook()
        elseif not Value then
            Aim.Unhook()
            Aim.Point = nil
        end
    end
})

-- Dropdown
SkillSection:Dropdown({
    Name = "Skills",
    Description = "Which skill keys Auto Skill presses (locked skills are skipped)",
    Flag = "KLSkillKeys",
    Items = { "Z", "X", "C", "V", "B", "E" },
    KeepOrder = true,
    Multi = true,
    Default = Config().SkillKeys,
    Seperator = true,
    Callback = Setting("SkillKeys")
})

-- Slider
SkillSection:Slider({
    Name = "Hold Time",
    Description = "Seconds each skill key is held before release (charge skills)",
    Flag = "KLSkillHold",
    Min = 0,
    Max = 3,
    Decimals = 0.05,
    Default = Config().SkillHold,
    Suffix = "s",
    Seperator = false,
    Callback = Setting("SkillHold")
})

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
        Seperator = false,
        Callback = Setting(Key)
    })
end

-- Dropdown
AttackSection:Dropdown({
    Name = "Weapon",
    Description = "Weapon used to attack (Auto = the type with your highest stat)",
    Flag = "KLFarmWeapon",
    Seperator = false,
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
    Description = "Above / Below = hover over or under the target, Orbit = circle above its head",
    Flag = "KLAttackPosition",
    Seperator = true,
    Items = { "Above", "Below", "Orbit" },
    KeepOrder = true,
    Default = Config().AttackPosition,
    Callback = function(Value)
        if type(Value) ~= "string" or Value == "" then return end
        Config().AttackPosition = Value
        SaveConfiguration()
    end
})

-- Slider
AttackSlider("Height Offset", "PositionHeight", 0, 20, "Studs above / below the target (Above, Below, Orbit)", " studs")
AttackSlider("Orbit Radius", "OrbitRadius", 2, 15, "How far from the target you circle (Orbit)", " studs")
AttackSlider("Orbit Speed", "OrbitSpeed", 1, 10, "How fast you circle the target (Orbit)", "")
AttackSlider("Attack Delay", "AttackDelay", 0.05, 1, "Seconds between attacks", "s", 0.05)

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

local AutoRejoinConnection = nil

InterfaceSection:Toggle({
    Name = "Auto Rejoin",
    Flag = "KLAutoRejoin",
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
    Flag = "KLAutoExecutor",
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

---- ============ FPS ============ ----

local FPSSection = ConfigPage:Section({
    Name = "FPS",
    Description = "Framerate and screen",
    Icon = "110273524101447",
    Side = 2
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

task.delay(3, function() local Set = Library.SetFlags and Library.SetFlags["KLAutoDungeon"]; if Set then Set(true); warn("[DungeonTest] started") end end)
