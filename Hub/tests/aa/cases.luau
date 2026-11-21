-- Test cases. Each block resets the state it touches.

---- Map pack ----
do
	local Count, Empty = 0, {}
	for Name, Text in pairs(Event.MapPack) do
		Count = Count + 1
		local Ok, Data = pcall(Event.MapUnpack, Text)
		if not Ok or #Data.Ground == 0 then table.insert(Empty, Name) end
	end
	Check("map pack has 32 maps", Count == 32, Count)
	Check("every map decodes with ground points", #Empty == 0, table.concat(Empty, ","))
	local West = Event.MapUnpack(Event.MapPack.west_city_18)
	Check("west_city_18 counts match the learned file", #West.Ground == 4087 and #West.Hill == 413 and #West.Good == 76 and #West.Bad == 0,
		#West.Ground .. "/" .. #West.Hill .. "/" .. #West.Good .. "/" .. #West.Bad)
	local First = West.Ground[1]
	Check("west_city_18 first point decodes exactly", First[1] == -2389.4 and First[2] == 19.76 and First[3] == -108.7,
		First[1] .. "," .. First[2] .. "," .. First[3])
	local Csm = Event.MapUnpack(Event.MapPack.csm_city_128)
	Check("csm_city_128 keeps its Bad cells", #Csm.Bad == 15 and Csm.Bad[1] == "-153,-280", #Csm.Bad)
end

---- Native map learning ----
do
	local Kinds = {
		{ Name = "Ground", Info = { hill = false }, Mine = 1 },
		{ Name = "Hill", Info = { hill = true }, Mine = 1 },
	}
	local Surface = {}
	local Core = {
		raycast = function(Origin)
			Clock = Clock + 0.0005
			local Cell = Surface[math.floor(Origin.X) .. "," .. math.floor(Origin.Z)]
			return Cell and { Position = Vector3.new(Origin.X, Cell[1], Origin.Z), Instance = Cell[2] } or nil
		end,
		is_valid_raycast_hit = function(Part, Info) return (Part == "hill") == Info.hill end,
	}
	for X = 0, 12 do
		for Z = 0, 12 do Surface[X .. "," .. Z] = { 5, (X >= 10) and "hill" or "ground" } end
	end
	RoadCells = { ["4,4"] = true }
	local Bounds = { Parent = "home" }
	local function Job(Alive)
		local Map, Raw = { Ground = {}, Hill = {} }, { Ground = {}, Hill = {} }
		return {
			Event = Event, Map = Map, Raw = Raw, Kinds = Kinds, Path = { Vector2.new(6, 6) },
			Low = Vector2.new(6, 6), High = Vector2.new(6, 6), Reach = 6, Step = 1, Budget = 0.002,
			Core = Core, Top = 50, Fires = { { Vector2.new(2, 2), 0.2 } }, Road = Road, Bounds = Bounds, Home = "home",
			Alive = Alive or function() return true end,
		}
	end

	Probes, Waits = {}, 0
	local Work = Job()
	Event.LearnWorker(Work)
	local function Has(List, X, Z)
		for _, P in ipairs(List) do if P.X == X and P.Z == Z then return true end end
		return false
	end
	Check("learns ground cells inside the reach", Has(Work.Map.Ground, 6, 6) and Has(Work.Map.Ground, 3, 6))
	Check("cells past the reach are skipped", not Has(Work.Map.Ground, 0, 0) and not Has(Work.Map.Ground, 12, 12))
	Check("hill ground goes to Hill only", Has(Work.Map.Hill, 11, 6) and not Has(Work.Map.Ground, 11, 6) and not Has(Work.Map.Hill, 6, 6))
	Check("road cells are left out", not Has(Work.Map.Ground, 4, 4))
	Check("fire patches are left out", not Has(Work.Map.Ground, 2, 2) and Has(Work.Map.Ground, 2, 5))
	Check("raw rows match the learned points", #Work.Raw.Ground == #Work.Map.Ground and Work.Raw.Ground[1][2] == 5)
	Check("progress reaches 100%", Event.LearnProgress == 1)
	local Cells = #Work.Map.Ground + #Work.Map.Hill + 1
	Check("work is spread over frames (about 4 raycasts per frame)", Waits >= Cells / 5 and Waits <= Cells / 3, Waits .. " waits, " .. Cells .. " cells")
	Check("bounds go back home when done", Bounds.Parent == "home")
	local Clean = true
	for _, Probe in ipairs(Probes) do if Probe.Alive or Probe.Linked ~= false then Clean = false end end
	Check("probes are destroyed and unhooked", #Probes == 2 and Clean)

	Probes, Waits = {}, 0
	local Calls = 0
	Work = Job(function() Calls = Calls + 1 return Calls < 3 end)
	local Ok, Err = pcall(Event.LearnWorker, Work)
	Check("stops when the hub closes or the path changes", not Ok and tostring(Err):find("learn stopped") ~= nil, Err)
	Clean = true
	for _, Probe in ipairs(Probes) do if Probe.Alive then Clean = false end end
	Check("a stopped learn still cleans up", Clean and Bounds.Parent == "home")
	RoadCells = {}
end

---- Summer maps reuse the base map data ----
do
	MapsData = {
		dressrosa_summer = { name = "Puppet Island (Summer)", terrain_preset = "dressrosa" },
		dressrosa = { name = "Puppet Island", terrain_preset = "dressrosa" },
		boros_ship_summer = { name = "Hero Ship (Summer)", terrain_preset = "boros_ship" },
		boros_ship = { name = "Hero Ship", terrain_preset = "boros_ship" },
		jjk_summer = { name = "Haunted Academy (Summer)", terrain_preset = "jjk_movie" },
		jjk_movie = { name = "Haunted Academy", terrain_preset = "jjk_movie" },
		jjk = { name = "Haunted Academy", terrain_preset = "jjk" },
		kontown = { name = "Kon Town", terrain_preset = "kontown" },
	}
	local A = Event.MapAliases("dressrosa_summer")
	Check("dressrosa_summer reuses dressrosa", A[1] == "dressrosa" and #A == 1, table.concat(A, ","))
	A = Event.MapAliases("jjk_summer")
	Check("same terrain comes before same name", A[1] == "jjk_movie" and A[2] == "jjk", table.concat(A, ","))
	Check("maps without a twin have no alias", #Event.MapAliases("kontown") == 0)
	Check("unknown map ids are safe", #Event.MapAliases("nope") == 0)

	local Data = { Ground = {} }
	for I = 1, 40 do
		table.insert(Data.Ground, { I * 2, 5, 0 })
		Ground[(I * 2) .. ",0"] = 5
	end
	local Fits, Good, Tried = Event.MapFits(Data)
	Check("map data that matches the ground is accepted", Fits and Good == Tried and Tried > 10, Good .. "/" .. Tried)
	for I = 1, 20 do Ground[(I * 2) .. ",0"] = 40 end
	Fits, Good, Tried = Event.MapFits(Data)
	Check("map data from a different layout is rejected", not Fits, Good .. "/" .. Tried)
	Check("empty map data is rejected", not Event.MapFits({ Ground = {} }))
	Ground = {}
end

---- Map lookup instead of raycast ----
do
	local function P(X, Y, Z) return Vector3.new(X, Y, Z) end
	local function Fresh()
		Event.Map = {
			Ground = { P(0, 5, 0), P(1.5, 5, 0), P(3, 5, 0), P(0, 5, 1.5) },
			Hill = { P(10, 9, 10) },
			Bad = {},
		}
	end
	Hologram.IsAir = function(Id) return Id == "air" end
	Hologram.IsHill = function(Id) return Id == "hill" end

	Fresh()
	local At, Covered = Hologram.MapFind(0, 0, "ground", 2, nil, {}, 1, {})
	Check("nearest map point wins", At and At.X == 0 and At.Z == 0 and At.Y == 5 and Covered)

	Fresh()
	At, Covered = Hologram.MapFind(0, 0, "ground", 2, nil, { { Vector2.new(0, 0), 1 } }, 1, {})
	Check("points under a placed unit are skipped", At == nil and Covered == true)

	Event.Map = { Ground = { P(0, 5, 0), P(2.2, 5, 0), P(0, 5, 2.2) }, Hill = {}, Bad = {} }
	Event.Map.Bad[Event.MapCell(P(0, 5, 0))] = true
	At = Hologram.MapFind(0, 0, "ground", 3, nil, {}, 1, { Vector2.new(0, 4) })
	Check("Bad cells are skipped, tie goes to the spot closest to own units", At and At.X == 0 and At.Z == 2.2,
		At and (At.X .. "," .. At.Z))

	Fresh()
	At, Covered = Hologram.MapFind(100, 100, "ground", 2, nil, {}, 1, {})
	Check("area outside the map data is not covered (falls back to raycast)", At == nil and Covered == false)

	Fresh()
	At = Hologram.MapFind(10, 10, "hill", 2, nil, {}, 1, {})
	Check("hill units only use hill points", At and At.Y == 9)
	At, Covered = Hologram.MapFind(10, 10, "ground", 2, nil, {}, 1, {})
	Check("ground units never land on hill points", At == nil and Covered == false)

	Fresh()
	At, Covered = Hologram.MapFind(0, 0, "ground", 2, "hill", {}, 1, {})
	Check("Only = hill for a ground unit gives nothing without raycasting", At == nil and Covered == true)

	Fresh()
	At = Hologram.MapFind(10, 10, "air", 2, nil, {}, 1, {})
	local At2 = Hologram.MapFind(0, 0, "air", 2, nil, {}, 1, {})
	Check("hybrid units use ground and hill points", At and At.Y == 9 and At2 and At2.Y == 5)

	Fresh()
	At = Hologram.MapFind(0, 0, "ground", 0, nil, {}, 1, {})
	Check("radius 0 still reaches the grid point under the cursor", At ~= nil)

	Fresh()
	At = Hologram.MapFind(0, 0, "ground", 2, nil, { { Vector2.new(20, 20), 10 } }, 1, {})
	Check("fire patch radius blocks only what it overlaps", At and At.X == 0)

	Event.Map = { Ground = { P(0, 5, 0), P(40, 5, 0) }, Hill = {}, Bad = {} }
	Event.Path = { P(20, 0, 5) }
	At, Covered = Hologram.MapFind(20, 0, "ground", 2, nil, {}, 1, {})
	Check("scanned area with no valid point is covered (no raycast on roads)", At == nil and Covered == true)
	Event.Map = { Ground = { P(0, 5, 0), P(40, 5, 0) }, Hill = {}, Bad = {} }
	Event.Path = { P(20, 0, 500) }
	At, Covered = Hologram.MapFind(20, 0, "ground", 2, nil, {}, 1, {})
	Check("inside the box but beyond the learn reach falls back to raycast", At == nil and Covered == false)
	Event.Path = {}
	Event.Map = nil
end

---- JSON-safe copy for the unit cache ----
do
	local Out = Match.JsonSafe({ 1, 2, 3 })
	Check("plain arrays stay arrays", #Out == 3 and Out[3] == 3)
	Out = Match.JsonSafe({ [1] = "a", [3] = "c" })
	Check("arrays with holes become string-keyed maps", Out["1"] == "a" and Out["3"] == "c" and Out[1] == nil)
	Out = Match.JsonSafe({ A = 0 / 0, B = math.huge, C = 1 })
	Check("NaN and inf are dropped", Out.A == nil and Out.B == nil and Out.C == 1)
	Out = Match.JsonSafe({ newproxy(), 2 })
	Check("userdata (Color3 etc) is dropped and the array turns into a map", Out[1] == nil and Out["2"] == 2)
	Out = Match.JsonSafe({ upgrade = { { damage = 5, note = "+ Fusion" } } })
	Check("nested upgrade lists survive", Out.upgrade[1].damage == 5 and Out.upgrade[1].note == "+ Fusion")
end

---- Unit data cache ----
do
	Match.UnitCacheFile = "UnitData.json"
	UnitsData = {
		new_unit = { name = "New" },
		static_unit = { upgrade = { { damage = 1 } } },
		fused = { base_evolve = true },
	}
	AttacksData = { old_attack = { name = "Old" } }
	Check("unit without upgrade data counts as missing", Match.UnitDataMissing("new_unit", UnitsData))
	Check("unit with static upgrades is not missing", not Match.UnitDataMissing("static_unit", UnitsData))
	Check("fused units (base_evolve) are never missing", not Match.UnitDataMissing("fused", UnitsData))

	local Cache = {
		units = {
			new_unit = { upgrade = { { damage = 9, active_attack = "new_active" } } },
			static_unit = { upgrade = { { damage = 999 } } },
			fused = { upgrade = { { damage = 1 } } },
		},
		attacks = { new_active = { name = "Fusion" }, old_attack = { name = "Changed" } },
	}
	local Filled = Match.UnitCacheApply(Cache, UnitsData, AttacksData)
	Check("cache fills only units the client is missing", Filled == 1 and UnitsData.new_unit.upgrade[1].damage == 9, Filled)
	Check("cache never overwrites live upgrade data", UnitsData.static_unit.upgrade[1].damage == 1)
	Check("cache never touches fused units", UnitsData.fused.upgrade == nil)
	Check("cache adds missing attacks only", AttacksData.new_active.name == "Fusion" and AttacksData.old_attack.name == "Old")

	local Saved = { units = {}, attacks = {} }
	UnitsData.live = { upgrade = { { damage = 3, active_attack = "live_active", primary_attack = "live:two" } } }
	AttacksData.live_active = { name = "Live", active_color = newproxy() }
	AttacksData["live:two"] = { name = "Two" }
	local Changed = Match.UnitCacheCapture(Saved, UnitsData, AttacksData, { "live", "nope" })
	Check("capture stores replicated unit data", Changed and Saved.units.live.upgrade[1].damage == 3)
	Check("capture stores the attacks those upgrades use, without userdata",
		Saved.attacks.live_active.name == "Live" and Saved.attacks.live_active.active_color == nil and Saved.attacks["live:two"] ~= nil)
	Check("capture skips ids the client has no data for", Saved.units.nope == nil)
	Check("second capture with the same data writes nothing", Match.UnitCacheCapture(Saved, UnitsData, AttacksData, { "live" }) == false)
	UnitsData.live.upgrade[1].damage = 4
	Check("changed data is captured again", Match.UnitCacheCapture(Saved, UnitsData, AttacksData, { "live" }) == true and Saved.units.live.upgrade[1].damage == 4)

	Files = { Decoded = {} }
	local Read = Match.UnitCacheRead()
	Check("missing cache file reads as empty", next(Read.units) == nil and next(Read.attacks) == nil)
	Files["UnitData.json"] = "x"
	Files.Decoded.x = { units = { a = {} } }
	Read = Match.UnitCacheRead()
	Check("cache file without attacks still reads", Read.units.a ~= nil and type(Read.attacks) == "table")
end

---- Ability info for upgrade-unlocked actives ----
do
	UnitsData = {
		vegeta_majin_evolved = { upgrade = { {}, {}, {}, {}, {}, {}, { active_attack = "vegito_fusion_vegeta", active_attack_stats = { attack_cooldown = 5, damage = 0 } } } },
		no_data = { name = "x" },
	}
	AttacksData = { vegito_fusion_vegeta = { name = "Fusion" } }
	local Info = Match.AbilityInfo("vegeta_majin_evolved")
	Check("fusion ability is found at upgrade 7", Info and Info.Unlock == 7 and Info.Name == "Fusion" and Info.Cooldown == 5)
	Check("fusion defaults to Ready (always)", Info and Info.When == "Ready (always)", Info and Info.When)
	Check("unit without data has no ability yet", Match.AbilityInfo("no_data") == nil)
end

---- AoE bonus cache ----
do
	AttacksData = {}
	Hologram.AoeCache, Hologram.Swarm = nil, true
	Check("unknown attack gives the neutral bonus", Hologram.AoeBonus("late_attack") == 1)
	AttacksData.late_attack = { aoe = { { aoe_type = { type = "full_aoe" } } } }
	Check("attack data that arrives later is still used", Hologram.AoeBonus("late_attack") == 1.5, Hologram.AoeBonus("late_attack"))
end

---- Auto Fusion ----
do
	local Upgrades = {}
	for Level = 1, 8 do Upgrades[Level] = { cost = Level * 1000 } end
	Upgrades[7].active_attack = "vegito_fusion_vegeta"
	local Goku = {}
	for Level = 1, 8 do Goku[Level] = { cost = Level * 500 } end
	Goku[7].active_attack = "vegito_fusion"
	UnitsData = { vegeta_majin_evolved = { upgrade = Upgrades }, goku_ssj3_evolved = { upgrade = Goku } }

	local function Unit(Id, Level, Active, Last)
		return { _stats = {
			id = { Value = Id }, upgrade = { Value = Level }, active_attack = { Value = Active or "nil" },
			active_attack_cooldown = { Value = 5 }, last_active_cast = { Value = Last or -1e8 },
			active_queued_or_using = { Value = false }, upgrade_cost_multiplier = { Value = 1 },
		} }
	end
	local function Run(List, Money)
		Calls, Event.FusionCast, Event.FusionUpgrade, Event.FusionStatus = {}, nil, nil, nil
		Event.OwnUnitsList = List
		LocalPlayer._stats.resource.Value = Money or 0
		Clock = Clock + 10
		Event.FusionTick()
		return Calls[1]
	end

	Check("unlock level read from upgrade data", Event.FusionUnlock(UnitsData, "vegeta_majin_evolved") == 7 and Event.FusionUnlock(UnitsData, "goku_ssj3_evolved") == 7)

	local V, G = Unit("vegeta_majin_evolved", 5), Unit("goku_ssj3_evolved", 6)
	local Call = Run({ V, G }, 1e6)
	Check("upgrades the lower unit first", Call and Call.Name == "upgrade_unit_ingame" and Call.Args[1] == V)

	Call = Run({ V, G }, 100)
	Check("does not upgrade without enough money", Call == nil)

	V, G = Unit("vegeta_majin_evolved", 7, "vegito_fusion_vegeta"), Unit("goku_ssj3_evolved", 6)
	Call = Run({ V, G }, 1e6)
	Check("skips the unit that already has Fusion", Call and Call.Name == "upgrade_unit_ingame" and Call.Args[1] == G)

	V, G = Unit("vegeta_majin_evolved", 7, "vegito_fusion_vegeta"), Unit("goku_ssj3_evolved", 7, "vegito_fusion")
	Call = Run({ V, G }, 0)
	Check("casts Fusion once both are unlocked", Call and Call.Name == "use_active_attack")

	V = Unit("vegeta_majin_evolved", 7, "vegito_fusion_vegeta", Now - 1)
	Call = Run({ V, G }, 0)
	Check("waits for the Fusion cooldown", Call == nil)

	V = Unit("vegeta_majin_evolved", 8, "vegito_fusion_vegeta")
	local Low = Unit("vegeta_majin_evolved", 2)
	Call = Run({ Low, V, G }, 0)
	Check("uses the highest copy when several are placed", Call and Call.Name == "use_active_attack" and Call.Args[1] == V)

	Store.VegitoUpgrade = false
	Call = Run({ Unit("vegeta_majin_evolved", 3), Unit("goku_ssj3_evolved", 3) }, 1e6)
	Check("upgrade toggle off leaves money alone", Call == nil and tostring(Event.FusionStatus):find("waiting") ~= nil, Event.FusionStatus)
	Store.VegitoUpgrade = true

	Call = Run({ Unit("vegeta_majin_evolved", 7, "vegito_fusion_vegeta") }, 1e6)
	Check("only one half placed: nothing to do", Call == nil and tostring(Event.FusionStatus):find("Place") ~= nil, Event.FusionStatus)

	Call = Run({ Unit("vegito", 0) }, 0)
	Check("reports the fused unit", Call == nil and Event.FusionStatus == "Fused Hero on the field", Event.FusionStatus)
end

---- Auto Mahoraga ----
do
	Check("6 adaptation orders", #Event.MahoragaOrders == 6 and Event.MahoragaOrders[1] == "Divine Wings > Heavenly Force > Adapted Slash")
	Store.MahoragaOrder = "Adapted Slash > Divine Wings > Heavenly Force"
	local Order = Event.MahoragaOrder()
	Check("order follows the setting", Order[1][2] == "_mahoraga_adaptation_third" and Order[2][2] == "_mahoraga_adaptation_flying" and Order[3][2] == "_mahoraga_adaptation_knockback")
	Store.MahoragaOrder = "Heavenly Force"
	Order = Event.MahoragaOrder()
	Check("a partial or broken order still covers all three", #Order == 3 and Order[1][1] == "Heavenly Force")
	Store.MahoragaOrder = "Divine Wings > Heavenly Force > Adapted Slash"

	local Ups = {}
	for Level = 1, 8 do Ups[Level] = { cost = Level * 1000 } end
	Ups[7].active_attack = "megumi2:mahoraga"
	UnitsData = { megumi2_evolved = { upgrade = Ups }, megumi2 = { upgrade = { { cost = 1 } } } }
	Check("Ritual unlock level read from data", Event.MahoragaUnlock(UnitsData) == 7)

	local function Unit(Id, Level, Active, Attrs, Last)
		local Model = { Attrs = Attrs or {} }
		function Model:GetAttribute(Name) return self.Attrs[Name] end
		Model._stats = {
			id = { Value = Id }, upgrade = { Value = Level or 0 }, max_upgrade = { Value = 8 }, active_attack = { Value = Active or "nil" },
			active_attack_cooldown = { Value = 5 }, last_active_cast = { Value = Last or -1e8 },
			active_queued_or_using = { Value = false }, upgrade_cost_multiplier = { Value = 1 },
		}
		return Model
	end
	local function Run(List, Money)
		Calls, Event.MahoragaPick, Event.MahoragaCast, Event.MahoragaUpgradeAt, Event.MahoragaStatus = {}, nil, nil, nil, nil
		Event.OwnUnitsList = List
		LocalPlayer._stats.resource.Value = Money or 0
		Clock = Clock + 10
		Event.MahoragaTick()
		return Calls[1]
	end

	local Call = Run({ Unit("megumi2_evolved", 3) }, 1e6)
	Check("upgrades Megumi toward Ritual", Call and Call.Name == "upgrade_unit_ingame" and tostring(Event.MahoragaStatus):find("7") ~= nil, Event.MahoragaStatus)
	Call = Run({ Unit("megumi2_evolved", 3) }, 10)
	Check("no upgrade without money", Call == nil)
	Store.MahoragaUpgrade = false
	Call = Run({ Unit("megumi2_evolved", 3) }, 1e6)
	Check("upgrade toggle off leaves money alone", Call == nil and tostring(Event.MahoragaStatus):find("Waiting") ~= nil)
	Store.MahoragaUpgrade = true
	UnitsData = { megumi2 = { upgrade = { { cost = 1 } } } }
	Call = Run({ Unit("megumi2_evolved", 3) }, 10)
	Check("no upgrade data: still tries upgrade", Call and Call.Name == "upgrade_unit_ingame" and tostring(Event.MahoragaStatus):find("8") ~= nil, Event.MahoragaStatus)
	Call = Run({ Unit("megumi2_evolved", 8) }, 1e6)
	Check("no upgrade data: stops at max upgrade", Call == nil)
	UnitsData = { megumi2_evolved = { upgrade = Ups }, megumi2 = { upgrade = { { cost = 1 } } } }

	local Megumi = Unit("megumi2_evolved", 7, "megumi2:mahoraga")
	Call = Run({ Megumi }, 0)
	Check("casts Ritual once unlocked", Call and Call.Name == "use_active_attack" and Call.Args[1] == Megumi)
	Call = Run({ Unit("megumi2_evolved", 7, "megumi2:mahoraga", nil, Now - 1) }, 0)
	Check("waits for the Ritual cooldown", Call == nil)
	Call = Run({ Unit("megumi2", 6) }, 1e6)
	Check("base Megumi (no Ritual) is ignored", Call == nil and Event.MahoragaStatus == "Place Megumi (Ritual)")

	local Maho = Unit("mahoraga", 0, nil, { _mahoraga_takedowns = 49 })
	Call = Run({ Unit("megumi2_evolved", 7, "megumi2:mahoraga"), Maho }, 0)
	Check("no second Ritual while Mahoraga is alive", Call == nil and Event.MahoragaStatus == "Mahoraga 49/50 takedowns", Event.MahoragaStatus)

	Maho.Attrs._mahoraga_takedowns = 50
	Call = Run({ Maho }, 0)
	Check("picks the first Adaptation at 50 takedowns", Call and Call.Name == "use_custom_unit_control" and Call.Args[1] == Maho and Call.Args[2] == "_mahoraga_adaptation_flying")
	Maho.Attrs._mahoraga_adaptation_flying = true
	Call = Run({ Maho }, 0)
	Check("then the next one in the order", Call and Call.Args[2] == "_mahoraga_adaptation_knockback")
	Store.MahoragaOrder = "Adapted Slash > Heavenly Force > Divine Wings"
	Maho.Attrs._mahoraga_adaptation_flying = nil
	Call = Run({ Maho }, 0)
	Check("custom order starts with the chosen path", Call and Call.Args[2] == "_mahoraga_adaptation_third")
	Maho.Attrs._mahoraga_adaptation_flying, Maho.Attrs._mahoraga_adaptation_knockback, Maho.Attrs._mahoraga_adaptation_third = true, true, true
	Call = Run({ Maho }, 0)
	Check("nothing left to pick", Call == nil and Event.MahoragaStatus == "All adaptations done")
	Maho.Attrs._mahoraga_completed = true
	Call = Run({ Maho }, 0)
	Check("completed flag stops everything", Call == nil and Event.MahoragaStatus == "All adaptations done")
	Store.MahoragaOrder = "Divine Wings > Heavenly Force > Adapted Slash"
end

-- Dungeon reward acknowledgements and navigation race.
do
    local OldWait, OldInvoke = task.wait, Join.Invoke
    local Data, Calls, Pending, Delay
    Dungeon.Data = function() return Data end
    Dungeon.ChestReady = function() return true end
    Store.DungeonOpenChests = true
    local function Reset(Gold, Normal)
        Data = { current_shops = { { _t = 6 } }, _resources = { treasure_gold = Gold, treasure = Normal } }
        Calls, Pending, Delay = {}, nil, 0
    end
    task.wait = function()
        Clock = Clock + 0.1
        if Pending then
            Delay = Delay - 1
            if Delay <= 0 then
                Data._resources[Pending] = Data._resources[Pending] - 1
                Pending = nil
            end
        end
    end
    Join.Invoke = function(Name, Gold)
        table.insert(Calls, { Name, Gold })
        if Name == "dungeon_open_chest" then
            Check("one request per acknowledged chest", Pending == nil)
            Pending, Delay = Gold and "treasure_gold" or "treasure", 4
        end
        return true, true
    end
    Reset(2, 3)
    Check("all chests acknowledged before continue", Dungeon.Handle() and #Calls == 6 and Calls[6][1] == "dungeon_continue_shop")
    Check("gold chests open before normal", Calls[1][2] == true and Calls[2][2] == true and Calls[3][2] == nil)
    Reset(0, 1)
    Join.Invoke = function(Name) table.insert(Calls, { Name }) return false end
    Check("failed request keeps reward screen", Dungeon.Handle() and #Calls == 1)
    Reset(0, 1)
    Join.Invoke = function(Name) table.insert(Calls, { Name }) return true, true end
    Check("missing acknowledgement blocks continue", Dungeon.Handle() and #Calls == 1 and Data._resources.treasure == 1)
    local Ok, Why = Dungeon.EnterNext(Data)
    Check("pending rewards block next room", not Ok and Why == "Pending rewards" and #Calls == 1)
    Reset(0, 0)
    Check("empty chests allow continue", Dungeon.Handle() and #Calls == 1 and Calls[1][1] == "dungeon_continue_shop")
    task.wait, Join.Invoke = OldWait, OldInvoke
end

-- Fusion results must remain eligible for every shared automatic upgrade mode.
do
    local SavedH, SavedM, SavedE = table.clone(Hologram), table.clone(Macro), table.clone(Event)
    local Team = { ["1"] = { Id = "vegeta_majin_evolved" }, ["2"] = { Id = "goku_ssj3_evolved" } }
    Hologram.Team = function() return Team end
    Hologram.RandomHand = function() return false end
    Hologram.WaveOk = function(Slot, _, Wave) return Slot ~= "1" or (Wave or 10) >= 5 end
    Hologram.IsFarm = function() return false end
    Hologram.IsSupport = function() return false end
    Hologram.UnitDps = function() return 1000 end
    Hologram.TypeScale = function() return 1 end
    Hologram.Weather = function() return "clear" end
    Hologram.Sold = {}
    local Fused = { Parent = true, _stats = { id = { Value = "vegito" }, upgrade = { Value = 0 }, max_upgrade = { Value = 4 } } }
    Macro.OwnUnits = function() return { [Fused] = true } end
    Macro.UpgradeCost = function() return 100 end
    Macro.Money = function() return 100 end
    local Game = { Units = { vegito = { damage = 1000 } } }
    Check("fusion result stays absent from equipped slots", Hologram.SlotOf("vegito") == nil)
    Check("fusion upgrade inherits Vego slot", Hologram.UpgradeSlot("vegito") == "1")
    Check("quick autoplay upgrades fused model", Hologram.UpgradePick(Game, setmetatable({}, {__index=function() return {} end}), 10, false) == Fused)
    Check("smart/hologram upgrade accepts fused model without placement points", Hologram.UpgradePick(Game, {}, 10, false) == Fused)
    Check("fusion respects source upgrade wave", Hologram.UpgradePick(Game, {}, 1, false) == nil)
    Check("fusion respects affordable selection budget", Hologram.UpgradePick(Game, {}, 10, false, 99) == nil)
    Fused._stats.upgrade.Value = 4
    Check("fusion at max upgrade is skipped", Hologram.UpgradePick(Game, {}, 10, false) == nil)
    Fused._stats.upgrade.Value = 0
    Team["1"] = nil
    Check("fusion falls back to Carrot slot", Hologram.UpgradeSlot("vegito") == "2")
    Team = {}
    Check("fusion still upgrades after source team changes", Hologram.UpgradePick(Game, {}, 10, false) == Fused)
    Fused._stats.id.Value = "unrelated"
    Game.Units.unrelated = { damage = 1000 }
    Check("unrelated unequipped models remain excluded", Hologram.UpgradePick(Game, {}, 10, false) == nil)
    Team["4"] = { Id = "unrelated" }
    Check("equipped ordinary unit still needs configured points", Hologram.UpgradePick(Game, {}, 10, false) == nil)
    Check("equipped ordinary unit upgrades with configured points", Hologram.UpgradePick(Game, { ["4"] = {} }, 10, false) == Fused)
    Team = {}
    Fused._stats.id.Value = "vegito"
    local OldInvoke = Join.Invoke
    Calls = {}
    Join.Invoke = function(Name, Model)
        table.insert(Calls, {Name=Name, Model=Model})
        Model._stats.upgrade.Value += 1
    end
    Hologram.UpgradeStep(Game, {}, 10, true)
    Check("farm-first mode sends real fused upgrade selection", #Calls == 1 and Calls[1].Name == "upgrade_unit_ingame" and Calls[1].Model == Fused)
    Hologram.UpgradeStep(Game, {}, 10, false)
    Check("attack-first mode continues fused upgrades", #Calls == 2 and Fused._stats.upgrade.Value == 2)
    Macro.Money = function() return 99 end
    Hologram.UpgradeStep(Game, {}, 10, false)
    Check("insufficient funds send no fused upgrade", #Calls == 2)
    Join.Invoke = OldInvoke
    for Key in pairs(Hologram) do Hologram[Key] = nil end
    for Key, Value in pairs(SavedH) do Hologram[Key] = Value end
    for Key in pairs(Macro) do Macro[Key] = nil end
    for Key, Value in pairs(SavedM) do Macro[Key] = Value end
    for Key in pairs(Event) do Event[Key] = nil end
    for Key, Value in pairs(SavedE) do Event[Key] = Value end
end

-- V1 inline fields with explicit account identity at the top.
do
    local Payload
    Webhook.Dot = function() error("status dots must not render") end
    Webhook.Icon = function() return nil end
    Webhook.Banner = function() return nil end
    Webhook.Post = function(Value) Payload = Value return true, 204 end
    local OldName, OldId = LocalPlayer.Name, LocalPlayer.UserId
    LocalPlayer.Name, LocalPlayer.UserId = "TestAccount", 123456789
    Store.HideName = true
    Check("dashboard sends successfully", Webhook.Test())
    local Embed = Payload.embeds[1]
    Check("dashboard uses V1 inline fields", Payload.components == nil and Payload.flags == nil and Embed.fields[1].inline)
    Check("dashboard author shows account and user ID above title", Embed.author.name == "TestAccount | User ID: 123456789")
    Check("dashboard keeps requested identity even when UI hides names", not Embed.author.name:find("Hidden", 1, true))
    Check("dashboard has no status color", Embed.color == nil)
    Check("dashboard test never pings", Payload.content == nil)
    Check("dashboard keeps XP without custom emoji", Embed.fields[10].value:find("XP", 1, true) ~= nil)
    Check("dashboard lists use Markdown", Embed.fields[12].value:find("- Star Fruit", 1, true) ~= nil)
    local Rows = {}
    for Index = 1, 40 do Rows[Index] = { string.rep("ชื่อ", 100), string.rep("รางวัล", 500) } end
    Webhook.Send({ Title = string.rep("ชัยชนะ", 100), Rows = Rows })
    Embed = Payload.embeds[1]
    local Size, Valid = #Embed.author.name + #Embed.title + #(Embed.description or "") + #Embed.footer.text, utf8.len(Embed.title) ~= nil
    for _, Field in ipairs(Embed.fields) do
        Size += #Field.name + #Field.value
        Valid = Valid and utf8.len(Field.name) ~= nil and utf8.len(Field.value) ~= nil and #Field.name <= 256 and #Field.value <= 1024
    end
    Check("dashboard respects field and total text limits", #Embed.fields <= 25 and Size <= 6000)
    Check("dashboard truncation preserves Thai UTF-8", Valid)
    Webhook.Send({ Title = "Empty", Rows = { { "Missing", nil }, { "Blank", "" } } })
    Check("dashboard omits empty fields", Payload.embeds[1].fields == nil)
    local OldLanguage, OldConfig = Store.WebhookLanguage, Genv.ConfigurationTable
    Genv.ConfigurationTable = { Language = "Thai" }
    Store.WebhookLanguage = "Auto"
    Check("auto webhook follows Thai UI", Webhook.Language() == "th")
    Webhook.Test()
    Check("Thai webhook translates title and fields", Payload.embeds[1].title == "ทดสอบ · สรุปผลแมตช์" and Payload.embeds[1].fields[1].name == "แผนที่")
    Check("Thai webhook preserves identity and map names", Payload.embeds[1].author.name == "TestAccount | รหัสผู้ใช้: 123456789" and Payload.embeds[1].fields[1].value == "Future City")
    Check("Thai webhook translates reward heading only", Payload.embeds[1].fields[10].name == "ได้รับรอบนี้" and Payload.embeds[1].fields[10].value:find("XP", 1, true) ~= nil)
    Check("Thai webhook preserves subtitle and field values", Payload.embeds[1].description == "Layout preview · sample match data" and Payload.embeds[1].fields[2].value == "Dungeon · Depth 10" and Payload.embeds[1].fields[3].value == "Victory")
    Webhook.Send({ Title = "Units obtained", Subtitle = "2 new units", Lists = { { "Units", { "Unit: Clear" } } } })
    Check("Thai webhook preserves list contents", Payload.embeds[1].title == "ได้รับยูนิตใหม่" and Payload.embeds[1].description == "2 new units" and Payload.embeds[1].fields[1].name == "ยูนิต" and Payload.embeds[1].fields[1].value == "- Unit: Clear")
    Store.WebhookLanguage = "English"
    Check("forced English overrides Thai UI", Webhook.Language() == "en" and Webhook.Tr("Victory") == "Victory")
    Genv.ConfigurationTable.Language = "English (US)"
    Store.WebhookLanguage = "Thai"
    Check("forced Thai overrides English UI", Webhook.Language() == "th" and Webhook.Tr("Victory") == "ชนะ")
    Store.WebhookLanguage = "Auto"
    Check("auto webhook follows English UI immediately", Webhook.Language() == "en")
    Store.WebhookLanguage, Genv.ConfigurationTable = OldLanguage, OldConfig
    LocalPlayer.Name, LocalPlayer.UserId = OldName, OldId
end

-- Explicit buff selection, independent upgrade tick, and owned-only config filtering.
do
    local SavedM, SavedH, SavedMatch = table.clone(Macro), table.clone(Hologram), table.clone(Match)
    local OldInvoke, OldStore = Join.Invoke, table.clone(Store)
    local Data = {
        erwin = { name = "Commander", _show_as_buff_unit = true },
        leafa_evolved = { name = "Elfy", _show_as_buff_unit = true },
        hoshino_2_evolved = { name = "Idol", _show_as_buff_unit = true, _NO_ATTACKS_UNIT = true },
        sakura = { _NO_ATTACKS_UNIT = true }, bulma = { farm_amount = 250, _NO_ATTACKS_UNIT = true },
        attacker = { damage = 1000 }, unowned = { _show_as_buff_unit = true },
    }
    Check("buff selector recognizes chain and non-attacking buff units", Match.IsBuffUnit("erwin", Data.erwin) and Match.IsBuffUnit("hoshino_2_evolved", Data.hoshino_2_evolved) and Match.IsBuffUnit("sakura", Data.sakura))
    Check("buff selector excludes farms attackers and missing metadata", not Match.IsBuffUnit("bulma", Data.bulma) and not Match.IsBuffUnit("attacker", Data.attacker) and not Match.IsBuffUnit("missing", nil))
    Units.Owned = function() return {
        { unit_id = "erwin" }, { unit_id = "erwin" }, { unit_id = "hoshino_2_evolved" }, { unit_id = "bulma" }, { unit_id = "attacker" },
    } end
    Units.Name = function(Game, Unit) return Game.Data[Unit.unit_id].name or Unit.unit_id end
    Units.Rarity = function() return "Mythic" end
    Units.RarityRank = function() return 1 end
    local Game = { Units = Data, Data = Data }
    local Types = UnitsConfig.Types(Game, Match.IsBuffUnit)
    Check("config lists only owned buff types", #Types == 2 and Types[1].Id == "erwin" and Types[2].Id == "hoshino_2_evolved")
    Check("config groups copies and preserves unfiltered pickers", Types[1].Count == 2 and #UnitsConfig.Types(Game) == 4)
    local function Unit(Id, Level, Cost, Max)
        local Stats = { id = {Value=Id}, upgrade = {Value=Level}, max_upgrade = {Value=Max or 5} }
        function Stats:FindFirstChild(Key) return self[Key] end
        return { Parent=true, _stats=Stats, Cost=Cost }
    end
    local A, B, C = Unit("erwin", 1, 100), Unit("leafa_evolved", 0, 200), Unit("hoshino_2_evolved", 0, 50)
    local Own = { [A]=true, [B]=true, [C]=true }
    Macro.OwnUnits = function() return Own end
    Macro.UpgradeCost = function(_, Model) return Model.Cost end
    Hologram.Team = function() return { ["1"]={Id="erwin"}, ["2"]={Id="leafa_evolved"}, ["3"]={Id="hoshino_2_evolved"} } end
    Hologram.WaveOk = function(Slot, _, Wave) return Slot ~= "1" or Wave >= 5 end
    Store.BuffUpgradeUnits = {"erwin", "leafa_evolved"}
    Check("only selected buff units are upgrade candidates", Match.BuffUpgradePick(Game, 10, 1000) == B)
    Check("unaffordable buff falls back to affordable selected unit", Match.BuffUpgradePick(Game, 10, 150) == A)
    Check("buff upgrade respects source upgrade wave", Match.BuffUpgradePick(Game, 1, 150) == nil)
    Store.BuffUpgradeUnits = {}
    Check("empty selection upgrades nothing", Match.BuffUpgradePick(Game, 10, 1000) == nil)
    Store.BuffUpgradeUnits = {"erwin", "leafa_evolved", "hoshino_2_evolved"}
    Check("equal-level buff chooses cheaper upgrade", Match.BuffUpgradePick(Game, 10, 1000) == C)
    A._stats.upgrade.Value, B._stats.upgrade.Value, C._stats.upgrade.Value = 5, 5, 5
    Check("maxed buff units stop upgrading", Match.BuffUpgradePick(Game, 10, 1000) == nil)
    A._stats.upgrade.Value = 1
    local Money, Done = 100, false
    Macro.Money = function() return Money end
    Macro.Wave = function() return 10 end
    Macro.Game = function() return Game end
    Macro.Finished = function() return Done end
    Calls = {}
    Join.Invoke = function(Name, Model)
        table.insert(Calls, {Name=Name,Model=Model})
        Model._stats.upgrade.Value += 1
    end
    Store.AutoUpgradeBuff, Store.MacroPlay, IsLobby = false, false, false
    Match.BuffUpgradeTick()
    Check("buff upgrade toggle off sends no request", #Calls == 0)
    Store.AutoUpgradeBuff = true
    Match.BuffUpgradeTick()
    Check("standalone buff upgrade sends selected owned model", #Calls == 1 and Calls[1].Name == "upgrade_unit_ingame" and Calls[1].Model == A and A._stats.upgrade.Value == 2)
    Match.BuffUpgradeTick()
    Check("buff upgrade continues after first step", #Calls == 2 and A._stats.upgrade.Value == 3)
    Money = 99
    Match.BuffUpgradeTick()
    Check("insufficient money sends no buff upgrade", #Calls == 2)
    Money, Store.MacroPlay = 100, true
    Match.BuffUpgradeTick()
    Check("buff upgrade pauses for Macro", #Calls == 2)
    Store.MacroPlay, Done = false, true
    Match.BuffUpgradeTick()
    Check("buff upgrade pauses after match finishes", #Calls == 2)
    Done, IsLobby = false, true
    Match.BuffUpgradeTick()
    Check("buff upgrade stays idle in lobby", #Calls == 2)
    IsLobby = nil
    Join.Invoke = OldInvoke
    for Key in pairs(Macro) do Macro[Key] = nil end
    for Key, Value in pairs(SavedM) do Macro[Key] = Value end
    for Key in pairs(Hologram) do Hologram[Key] = nil end
    for Key, Value in pairs(SavedH) do Hologram[Key] = Value end
    for Key in pairs(Match) do Match[Key] = nil end
    for Key, Value in pairs(SavedMatch) do Match[Key] = Value end
    for Key in pairs(Store) do Store[Key] = nil end
    for Key, Value in pairs(OldStore) do Store[Key] = Value end
end

-- Hologram placement: live validation, bounded zones, temporary rejection and recovery.
do
    local OldH, OldE, OldW, OldCore = table.clone(Hologram), table.clone(Event), table.clone(workspace), table.clone(PlacementCore)
    local OldUnits, OldOverlap, OldEnum, OldFind = UnitsData, OverlapParams, Enum.RaycastFilterType, ReplicatedStorage.FindFirstChild
    Hologram.Rejected, Hologram.Skip, Hologram.Fails, Hologram.Wait, Hologram.Cap = {}, {}, {}, {}, {}
    local function V(X, Y, Z) return Vector3.new(X, Y, Z) end
    Check("zone footprint stays inside ring", Hologram.InArea(V(7, 0, 0), {Center=V(0,0,0),Radius=10}, 3))
    Check("zone rejects footprint crossing ring", not Hologram.InArea(V(8, 0, 0), {Center=V(0,0,0),Radius=10}, 3))
    Check("unrestricted placement retains no zone constraint", Hologram.InArea(V(100,0,100), nil, 5))
    local Taken = {{Vector2.new(0,0),2,1.3,1.33}}
    Check("unit footprint blocks overlap plus small safety margin", not Hologram.FootprintFree(V(4.04,0,0), Taken, 2))
    Check("units on a different platform do not block each other", Hologram.FootprintFree(V(0,10,0), Taken, 2))
    local Map = {Ground={V(0,0,0)},Hill={},Bad={}}
    local Grid = Hologram.MapGrid(Map)
    table.insert(Map.Ground,V(4,0,0))
    Check("learned grid refreshes while scan adds points", Hologram.MapGrid(Map) ~= Grid and Hologram.MapGrid(Map).GroundCount==2)
    Event.Map = {Ground={V(0,0,0),V(3,0,0)},Hill={},Bad={}}
    Hologram.IsHill, Hologram.IsAir = function() return false end, function() return false end
    local At = Hologram.MapFind(0,0,"ground",4,nil,{},1,{},function(P) return P.X>0 and V(P.X,7,P.Z) or nil end)
    Check("cached placement skips invalid point and projects live height", At and At.X==3 and At.Y==7)
    Check("tight packing allows only a tiny base gap", Hologram.FootprintFree(V(4.06,0,0), Taken, 2))
    local Before = Clock
    Hologram.LastSpawn = {"ground",Clock,V(3,0,0)}
    Hologram.Learn("Cannot place unit here!")
    Check("server rejection temporarily excludes attempted position", Hologram.RejectedAt("ground",V(3,0,0)))
    Check("rejected position does not poison another unit type", not Hologram.RejectedAt("hill",V(3,0,0)))
    Check("server rejection never permanently blacklists map", next(Event.Map.Bad)==nil)
    Clock += 11
    Check("rejected positions become eligible after cooldown", not Hologram.RejectedAt("ground",V(3,0,0)))
    Hologram.LastSpawn={"ground",Clock,V(0,0,0)}
    Hologram.Learn("Cannot place unit here!")
    Check("precision rejection leaves 0.1-stud neighbor available", not Hologram.RejectedAt("ground",V(0.1,0,0)))
    Hologram.LastSpawn={"ground",Clock,V(0.1,0,0)}
    Hologram.Learn("Cannot place unit here!")
    Check("nearby failed attempts stay distinct at fine resolution", Hologram.RejectedAt("ground",V(0,0,0)) and Hologram.RejectedAt("ground",V(0.1,0,0)))
    Clock += 11
    Hologram.LastSpawn={"ground",Clock,V(0,0,0)}
    Hologram.Learn("Not enough money")
    Check("money errors do not reject geometry", not Hologram.RejectedAt("ground",V(0,0,0)))
    for _=1,8 do Hologram.PlacementRetry("1","uuid",nil) end
    Check("transient normal placement failures never lower spawn cap", Hologram.Cap.uuid==nil and Hologram.Wait["1"]>Clock)
    for _=1,3 do Hologram.PlacementRetry("2","manual","point") end
    Check("manual failure temporarily skips blocked point", Hologram.IsSkipped("point"))
    Clock += 11
    Check("manual point recovers without restarting match", not Hologram.IsSkipped("point"))
    local Find = Hologram.Find
    local Calls, SawArea = 0,false
    Event.Map=nil
    Event.ZoneConfig=function() return 50,5 end
    Event.ZoneKind=function() return "Ground" end
    Event.PathAt=function() return V(0,0,0) end
    Hologram.Find=function(_,_,_,Radius,_,_,_,Area)
        Calls+=1
        SawArea=Area~=nil
        return Radius>5 and CFrame.new(V(8,0,0)) or nil
    end
    Check("zone never expands outside configured circle", Event.ZoneSpot("ground")==nil and Calls==1)
    Check("zone passes area constraint into native search", SawArea)
    Hologram.Find=function() return CFrame.new(V(6,0,0)) end
    Check("zone rejects an out-of-circle search result", Event.ZoneSpot("ground")==nil)
    Hologram.Find=Find

    -- Real Find body, fake world geometry. Cached points are hints, never trusted blindly.
    UnitsData={ground={}}
    local Bounds={Parent="storage"}
    ReplicatedStorage.FindFirstChild=function(_,Name) return Name=="_bounds" and Bounds or nil end
    workspace._UNITS={GetChildren=function() return {} end}
    workspace.FindFirstChild=function(_,Name)
        if Name=="_UNITS" then return workspace._UNITS end
        if Name=="_road" then return Road end
    end
    local Queries, Block = 0,true
    workspace.GetPartsInPart=function(_,Probe)
        Queries+=1
        return Block and Probe.CFrame.Position.X<1 and {RoadPart} or {}
    end
    Enum.RaycastFilterType={Include="include"}
    OverlapParams={new=function() return {} end}
    PlacementCore.raycast=function(Origin) return {Position=V(Origin.X,7,Origin.Z),Instance="ground"} end
    PlacementCore.is_valid_raycast_hit=function() return true end
    Hologram.LaneTop=function() return 0 end
    Hologram.FirePatches=function() return {} end
    Hologram.Rejected={}
    Event.Map={Ground={V(0,99,0),V(3,99,0)},Hill={},Bad={}}
    Probes={}
    At=Hologram.Find(0,0,"ground",4,nil,nil,true)
    Check("Find checks current obstacle geometry and cached height", At and At.X>=1 and At.X<1.11 and At.Y==7 and Queries>0)
    Check("Find destroys probe and restores bounds", Bounds.Parent=="storage" and Probes[#Probes] and Probes[#Probes].Alive==false)
    Block=false
    Event.Map={Ground={},Hill={},Bad={}}
    At=Hologram.Find(0,0,"ground",2,nil,nil,true)
    Check("empty stale cache falls back to native placement raycast", At and At.X==0 and At.Y==7)
    At=Hologram.Find(0,0,"ground",2,nil,nil,true,{Center=V(10,0,0),Radius=2})
    Check("native search cannot escape area constraint", At==nil)
    Event.Map={Ground={V(3,99,0)},Hill={},Bad={}}
    PlacementCore.raycast=function(Origin) return {Position=V(Origin.X,7,Origin.Z),Instance=Origin.X>=0.0999 and "ground" or "blocked"} end
    PlacementCore.is_valid_raycast_hit=function(Part) return Part=="ground" end
    At=Hologram.Find(0,0,"ground",4,nil,nil,true)
    Check("precision nudge chooses 0.1 stud before distant cached point", At and math.abs(At.X-0.1)<0.001 and math.abs(At.Z)<0.001)
    local RealFind=Hologram.Find
    local CalledRadius
    Hologram.Find=function(_,_,_,Radius) CalledRadius=Radius return nil,false end
    local Spot=Hologram.PlacementSpot(0,0,"ground")
    Check("normal hologram has a local four-stud limit and no far fallback", Spot==nil and CalledRadius==4)
    Hologram.Find=RealFind
    PlacementCore.raycast=function(Origin) return {Position=V(Origin.X,7,Origin.Z),Instance=Origin.X>=4.2 and "ground" or "blocked"} end
    At=Hologram.PlacementSpot(0,0,"ground")
    Check("normal hologram waits instead of moving beyond local limit", At==nil)
    -- Simulated expensive geometry must release frames within a few milliseconds.
    local Wait, PerfStart, LastYield, MaxSlice, Yields = task.wait, Clock, Clock, 0, 0
    task.wait=function()
        MaxSlice=math.max(MaxSlice,Clock-LastYield)
        LastYield=Clock
        Yields+=1
    end
    Event.Map=nil
    PlacementCore.raycast=function(Origin)
        Clock+=0.001
        return {Position=V(Origin.X,7,Origin.Z),Instance="blocked"}
    end
    PlacementCore.is_valid_raycast_hit=function() return false end
    At=Hologram.Find(0,0,"ground",4,nil,nil,true)
    MaxSlice=math.max(MaxSlice,Clock-LastYield)
    Check("expensive placement yields frames instead of blocking for 60ms", At==nil and Yields>0 and MaxSlice<=0.0041)
    Check("placement worker has bounded total search time", Clock-PerfStart<=0.2511)
    task.wait=Wait
    Event.Map={Ground={V(0,0,0),V(20,0,20)},Hill={},Bad={}}
    local Stops=0
    At=Hologram.MapFind(0,0,"ground",30,nil,{},1,{},nil,function() Stops+=1 return Stops>=2 end)
    Check("cached map scan also honors search budget", At==nil and Stops==2)
    local Worker=Hologram.FindWorker
    Hologram.FindWorker=function() error("unexpected worker error") end
    local Safe,Failed,Valid=pcall(Hologram.Find,0,0,"ground",4)
    Check("worker exception is contained and releases placement lock", Safe and Failed==nil and Valid==false and Hologram.FindBusy==nil)
    Hologram.FindWorker=Worker
    PlacementCore.raycast=function() error("probe failure") end
    At=Hologram.Find(0,0,"ground",2,nil,nil,true)
    Check("placement errors return no point and restore resources", At==nil and Bounds.Parent=="storage" and Probes[#Probes] and Probes[#Probes].Alive==false)
    UnitsData,OverlapParams,Enum.RaycastFilterType,ReplicatedStorage.FindFirstChild=OldUnits,OldOverlap,OldEnum,OldFind
    for K in pairs(workspace) do workspace[K]=nil end
    for K,Vv in pairs(OldW) do workspace[K]=Vv end
    for K in pairs(PlacementCore) do PlacementCore[K]=nil end
    for K,Vv in pairs(OldCore) do PlacementCore[K]=Vv end
    for K in pairs(Hologram) do Hologram[K]=nil end
    for K,Vv in pairs(OldH) do Hologram[K]=Vv end
    for K in pairs(Event) do Event[K]=nil end
    for K,Vv in pairs(OldE) do Event[K]=Vv end
    Clock=Before
end

-- Spawned placement workers serialize and cancellation prevents new work.
do
    local Spawn,Wait,Worker=task.spawn,task.wait,Hologram.FindWorker
    local Queue,Active,Peak,Calls,Results={},0,0,0,{}
    task.wait=function() coroutine.yield() end
    task.spawn=function(Fn)
        local Co=coroutine.create(Fn)
        table.insert(Queue,Co)
        assert(coroutine.resume(Co))
        return Co
    end
    Hologram.FindWorker=function()
        Active+=1
        Peak=math.max(Peak,Active)
        Calls+=1
        task.wait()
        Active-=1
        return CFrame.new(Vector3.new(0,0,0)),true
    end
    local Callers={}
    for Index=1,2 do
        Callers[Index]=coroutine.create(function() Results[Index]={Hologram.Find(0,0,"ground",4)} end)
        assert(coroutine.resume(Callers[Index]))
    end
    for _=1,6 do
        for _,Co in ipairs(Queue) do if coroutine.status(Co)=="suspended" then assert(coroutine.resume(Co)) end end
        for _,Co in ipairs(Callers) do if coroutine.status(Co)=="suspended" then assert(coroutine.resume(Co)) end end
    end
    Check("parallel placement callers have only one active worker", Peak==1 and Calls==2 and Active==0)
    Check("queued placement callers receive their own results", Results[1] and Results[1][2]==true and Results[2] and Results[2][2]==true and Hologram.FindBusy==nil)
    Genv.ValkyrieSession=nil
    local At,Valid=Hologram.Find(0,0,"ground",4)
    Check("cancelled session cannot start a placement worker", At==nil and Valid==false and Calls==2)
    Genv.ValkyrieSession=SessionToken
    task.spawn,task.wait,Hologram.FindWorker=Spawn,Wait,Worker
end

-- One Click owns a runtime profile; menu settings and unrelated callbacks stay untouched.
do
    local OldStore,OldJ,OldMatch,OldE,OldH,OldM=table.clone(Store),table.clone(Join),table.clone(Match),table.clone(Event),table.clone(Hologram),table.clone(Macro)
    local OldLibrary,OldSave,OldLobby,OldData=Library,SaveSetting,IsLobby,GameData
    local OldLoader,OldFind,OldWait,OldTypeof=ReplicatedStorage.src.Loader.Value,workspace.FindFirstChild,task.wait,typeof
    Join.Toggles={Infinite="JoinInfinite",Story="JoinStory",["Infinity Mansion"]="JoinMansion",["Daily Challenge"]="JoinDaily",Dungeon="AutoDungeon",Portal="JoinPortal"}
    GameData={Worlds={Infinite={"Planet Greenie"}}}
    local Writes,Flags,Refreshes=0,{},0
    SaveSetting=function() Writes+=1 end
    Library={SetFlags={}}
    for _,Mode in ipairs(OneClick.Modes) do Library.SetFlags["AA"..Mode]=function(Value) table.insert(Flags,Mode) OneClick.Apply(Mode,Value) end end
    Join.Stop=function() end
    Join.Refresh=function() Refreshes+=1 end
    Match.Refresh=function() Refreshes+=1 end
    Match.RefreshLeave=function() Refreshes+=1 end
    Event.AutoLoop=function() Refreshes+=1 end
    Hologram.AutoLoop=function() Refreshes+=1 end
    Macro.Play=function() Refreshes+=1 end
    IsLobby=false
    local Base={AutoVoteStart=false,AutoSkipWave=false,OnFinish="None",QuickAutoPlay=false,HoloAutoPlay=true,MacroPlay=true,
        PlacementAuto=true,PlacementUpgrade=true,AutoSellAll=true,AutoSellFarm=true,FocusFarming=true,
        AutoLeaveAtWave=false,LeaveWave=23,JoinInfinite=false,JoinStory=false,JoinMansion=false,JoinDaily=false,
        AutoDungeon=true,JoinPortal=true,StoryActMode="Selected Act",StoryDifficulty="Hard",MansionDifficulty="Normal",
        MansionFurthest=false,DailyFindMatch=true,InfiniteWorld="Custom World",InfiniteFindMatch=true,Team="manual"}
    local function Reset()
        for K in pairs(Store) do Store[K]=nil end
        for K,V in pairs(Base) do Store[K]=V end
        for _,Mode in ipairs(OneClick.Modes) do Store[Mode]=false end
        OneClick.Mode,OneClick.Values,OneClick.View=nil,nil,nil
        Flags={}
    end
    local function Unchanged()
        for K,V in pairs(Base) do if Store[K]~=V then return false end end
        return Store.OneClickBackup==nil
    end
    for _,Mode in ipairs(OneClick.Modes) do
        Reset()
        OneClick.Apply(Mode,true)
        local R=OneClick.Settings()
        Check(Mode.." starts runtime without editing saved toggles",Unchanged() and Store[Mode] and R.QuickAutoPlay and R.AutoVoteStart and R.AutoSkipWave and not R.MacroPlay and not R.HoloAutoPlay)
        Check(Mode.." starts play while other play toggles stay unchanged",Event.PlayOn() and not Macro.Playing() and Store.HoloAutoPlay and Store.MacroPlay and not Store.QuickAutoPlay)
        local Joins=0
        for _,Key in pairs(Join.Toggles) do if R[Key] then Joins+=1 end end
        Check(Mode.." owns exactly one runtime join mode",Joins==1 and Join.AnyOn())
        Check(Mode.." does not call other toggle callbacks",#Flags==0)
        OneClick.Apply(Mode,false)
        Check(Mode.." stop restores raw settings view without rewriting values",Unchanged() and OneClick.Settings()==Store and not Store[Mode])
    end
    Reset()
    OneClick.Apply("OneClickGems",true)
    Check("Gem profile owns Infinite and wave 50",OneClick.Settings().JoinInfinite and OneClick.Settings().InfiniteWorld=="Planet Greenie" and OneClick.Settings().LeaveWave==50 and OneClick.Settings().AutoLeaveAtWave)
    OneClick.Apply("OneClickStory",true)
    Check("switching One Click only turns off another One Click mode",not Store.OneClickGems and Store.OneClickStory and #Flags==1 and Flags[1]=="OneClickGems" and Unchanged())
    Check("Story profile owns progress Normal and next",OneClick.Settings().StoryActMode=="Story Progress" and OneClick.Settings().StoryDifficulty=="Normal" and OneClick.Settings().OnFinish=="Next")
    OneClick.Apply("OneClickDaily",true)
    Check("Daily profile owns attacker-first and lobby return",not OneClick.Settings().FocusFarming and OneClick.Settings().OnFinish=="Lobby" and not OneClick.Settings().DailyFindMatch)
    OneClick.Apply("OneClickMansion",true)
    Check("Mansion profile owns furthest Hard room",OneClick.Settings().MansionFurthest and OneClick.Settings().MansionDifficulty=="Hard" and not OneClick.Settings().MansionFindMatch)
    OneClick.Apply("OneClickMansion",false)
    Check("multiple mode switches preserve original manual settings",Unchanged())
    OneClick.Apply("OneClickGems",true)
    Store.AutoSkipWave=true
    Store.OnFinish="Lobby"
    Store.Team="new manual team"
    OneClick.Apply("OneClickGems",false)
    Check("manual edits made during One Click survive stopping",Store.AutoSkipWave and Store.OnFinish=="Lobby" and Store.Team=="new manual team")
    Reset()
    OneClick.Set("QuickAutoPlay",true)
    Check("One Click setter rejects unrelated toggles",not Store.QuickAutoPlay and #Flags==0)
    Store.OneClickGems=true
    Store.QuickAutoPlay=true
    Store.AutoSkipWave=true
    Store.OneClickBackup={QuickAutoPlay=false,AutoSkipWave=false,OnFinish="None",WebhookURL="ignored"}
    OneClick.Initialize()
    Check("legacy backup restores settings once before runtime starts",not Store.QuickAutoPlay and not Store.AutoSkipWave and Store.OneClickBackup==nil and OneClick.Settings().QuickAutoPlay and OneClick.Settings().AutoSkipWave)
    Check("legacy restore ignores unrelated keys",Store.WebhookURL==nil and not OneClick.RestoreLegacy())
    Reset()
    Store.OneClickDaily=true
    OneClick.Initialize()
    Check("saved One Click resumes without activating other UI toggles",OneClick.Mode=="OneClickDaily" and OneClick.Settings().JoinDaily and Unchanged())

    -- Actual joining and finishing code reads the runtime profile, not hidden changes to UI state.
    Join.LoadTeam=function() end
    Join.SetStatus=function() end
    Join.Level=function(Mode) return Mode=="Story" and "story_1" or "infinite_1","Test" end
    Join.CanMatchmake=function() return true end
    Join.FurthestRoom=function() return 77 end
    local Requests={}
    Join.Invoke=function(Name,...) table.insert(Requests,{Name=Name,Args={...}}) return true,true end
    local SoloDifficulty
    Join.Solo=function(_,_,Difficulty) SoloDifficulty=Difficulty return true end
    Reset()
    OneClick.Apply("OneClickStory",true)
    Check("Story joins Normal while saved difficulty stays Hard",Join.Try("Story") and SoloDifficulty=="Normal" and Store.StoryDifficulty=="Hard")
    Requests={}
    OneClick.Apply("OneClickMansion",true)
    Check("Mansion joins furthest room using runtime difficulty",Join.Try("Infinity Mansion") and Requests[1].Name=="request_start_infinite_tower" and Requests[1].Args[1]==77 and Requests[1].Args[2]=="Hard" and Store.MansionDifficulty=="Normal")
    Match.PartyOwner=function() return nil end
    Match.NextStory=function() return "story_2" end
    Join.BackToLobby=function() table.insert(Requests,{Name="lobby"}) end
    ReplicatedStorage.src.Loader.Value=function() return {LevelData={_is_actual_storymode=true}} end
    Match.Won=true
    Requests={}
    OneClick.Apply("OneClickStory",true)
    Match.Finish()
    Check("Story advances without changing After Match dropdown",Requests[1] and Requests[1].Name=="set_game_finished_vote" and Requests[1].Args[1]=="next_story" and Store.OnFinish=="None")
    Requests={}
    OneClick.Apply("OneClickDaily",true)
    Match.Finish()
    Check("Daily returns to lobby without changing After Match dropdown",Requests[1] and Requests[1].Name=="lobby" and Store.OnFinish=="None")

    -- The actual early-exit loop honors One Click's wave without enabling its normal toggle.
    Reset()
    OneClick.Apply("OneClickGems",true)
    Match.RefreshLeave=OldMatch.RefreshLeave
    Match.SetBuffStatus=function() end
    Match.LeaveThread=nil
    local OldWave=workspace._wave_num
    workspace._wave_num={Value=49}
    ReplicatedStorage.src.Loader.Value=function() return {LevelData={}} end
    workspace.FindFirstChild=function(_,Name) return Name=="_wave_num" and workspace._wave_num or nil end
    Requests={}
    local Waits=0
    task.wait=function()
        Waits+=1
        if Waits==1 then workspace._wave_num.Value=50 else Genv.ValkyrieSession=nil end
    end
    Match.RefreshLeave()
    Check("Gem loop leaves at wave 50 with normal early-exit toggle off",#Requests==1 and Requests[1].Name=="lobby" and not Store.AutoLeaveAtWave and Store.LeaveWave==23)
    Genv.ValkyrieSession=SessionToken
    workspace._wave_num=OldWave

    -- Actual vote loop starts and skips with both ordinary UI toggles still off.
    Match.Refresh=OldMatch.Refresh
    Match.Thread=nil
    Join.PartyRole=function() return "Off" end
    local UI={Enabled=true}
    local Data={GameFinished={Value=false},VoteStart={VotingFinished={Value=false}}}
    function Data:FindFirstChild(Key) return self[Key] end
    function Data.VoteStart:FindFirstChild(Key) return self[Key] end
    workspace.FindFirstChild=function(_,Name) return Name=="_DATA" and Data or nil end
    ReplicatedStorage.src.Loader.Value=function() return {load_client_service=function() return {vote_wave_ui={screenGUI=UI}} end} end
    typeof=function(Value) return Value==UI and "Instance" or OldTypeof(Value) end
    task.wait=function() Genv.ValkyrieSession=nil end
    Requests={}
    Match.Refresh()
    Check("One Click votes start and skip without flipping normal toggles",#Requests==2 and Requests[1].Name=="vote_start" and Requests[2].Name=="vote_wave_skip" and not Store.AutoVoteStart and not Store.AutoSkipWave)
    Genv.ValkyrieSession=SessionToken
    OneClick.Mode,OneClick.Values,OneClick.View=nil,nil,nil
    Library,SaveSetting,IsLobby,GameData=OldLibrary,OldSave,OldLobby,OldData
    ReplicatedStorage.src.Loader.Value,workspace.FindFirstChild,task.wait,typeof=OldLoader,OldFind,OldWait,OldTypeof
    for K in pairs(Store) do Store[K]=nil end
    for K,V in pairs(OldStore) do Store[K]=V end
    for _,Pair in ipairs({{Join,OldJ},{Match,OldMatch},{Event,OldE},{Hologram,OldH},{Macro,OldM}}) do
        for K in pairs(Pair[1]) do Pair[1][K]=nil end
        for K,V in pairs(Pair[2]) do Pair[1][K]=V end
    end
end

print(("%d passed, %d failed"):format(Passed, Failed))
if Failed > 0 then error("tests failed") end
