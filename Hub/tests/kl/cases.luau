-- Test cases. Each block resets the state it touches.

local function Player(Over)
	local Info = { Name = "Target", Level = 4000, Bounty = 100000, Pvp = true, Friend = false, Crew = "",
		Alive = true, Distance = 100, InDungeon = false, Health = 1 }
	for Key, Value in pairs(Over or {}) do Info[Key] = Value end
	return Info
end
local Me = { Level = 4300, Crew = "Ghosts" }

---- Staff ----
do
	Check("staff group is the game owner group", Pvp.StaffGroup == 5348890)
	Check("members / adventurers / cool guys are not staff", not Pvp.IsStaff(0) and not Pvp.IsStaff(1) and not Pvp.IsStaff(2))
	Check("companion and up are staff", Pvp.IsStaff(5) and Pvp.IsStaff(10) and Pvp.IsStaff(245) and Pvp.IsStaff(255))
	Check("rank from a failed call counts as not staff", not Pvp.IsStaff(nil))
end

---- Bounty target filter ----
do
	local C = { SkipFriends = true, Ignore = Pvp.IgnoreSet("Bob, alice"), MinLevel = 3000, LevelGap = 500, MinBounty = 50000 }
	Check("normal pvp player is a target", Pvp.Eligible(Player(), Me, C))
	local function Why(Over) return select(2, Pvp.Eligible(Player(Over), Me, C)) end
	Check("dead player skipped", Why({ Alive = false }) == "dead")
	Check("pvp off skipped", Why({ Pvp = false }) == "pvp off")
	Check("player in dungeon skipped", Why({ InDungeon = true }) == "in dungeon")
	Check("friend skipped", Why({ Friend = true }) == "friend")
	Check("same crew skipped", Why({ Crew = "Ghosts" }) == "crew")
	Check("empty crew is not my crew", Pvp.Eligible(Player({ Crew = "" }), { Level = 4300, Crew = "" }, C))
	Check("ignore list skipped", Why({ Name = "Bob" }) == "ignored" and Why({ Name = "alice" }) == "ignored")
	Check("low level skipped", Why({ Level = 2999 }) == "low level")
	Check("too strong skipped", Why({ Level = 4801 }) == "too strong")
	Check("level gap edge allowed", Pvp.Eligible(Player({ Level = 4800 }), Me, C))
	Check("low bounty skipped", Why({ Bounty = 49999 }) == "low bounty")
	local NoGap = { SkipFriends = true, Ignore = {}, MinLevel = 0, LevelGap = 0, MinBounty = 0 }
	Check("gap 0 = no limit", Pvp.Eligible(Player({ Level = 5450 }), Me, NoGap))
	Check("friends allowed when Skip Friends off", Pvp.Eligible(Player({ Friend = true }), Me, { SkipFriends = false }))
	Check("range limit", select(2, Pvp.Eligible(Player({ Distance = 301 }), Me, { Range = 300 })) == "too far")
	local Set = Pvp.IgnoreSet("  a,b  c,,")
	Check("ignore list splits on commas and spaces", Set.a and Set.b and Set.c and not Set[""])
end

---- Bounty target order ----
do
	local function List()
		return {
			Player({ Name = "Rich", Bounty = 900000, Distance = 800, Health = 1 }),
			Player({ Name = "Close", Bounty = 10000, Distance = 50, Health = 0.9 }),
			Player({ Name = "Weak", Bounty = 50000, Distance = 400, Health = 0.2 }),
			Player({ Name = "RichNear", Bounty = 900000, Distance = 100, Health = 1 }),
		}
	end
	Check("highest bounty first, nearer on tie", Pvp.Sort(List(), "Highest Bounty")[1].Name == "RichNear")
	Check("unknown order falls back to bounty", Pvp.Sort(List(), nil)[1].Name == "RichNear")
	Check("nearest", Pvp.Sort(List(), "Nearest")[1].Name == "Close")
	Check("lowest health", Pvp.Sort(List(), "Lowest Health")[1].Name == "Weak")
end

---- Aim ----
do
	local P = Pvp.Predict(Vector3.new(10, 5, 0), Vector3.new(20, 40, -10), 0.5)
	Check("prediction leads horizontally, half vertically", P.X == 20 and P.Y == 15 and P.Z == -5, P.X .. "," .. P.Y .. "," .. P.Z)
	Check("no lead = same point", Pvp.Predict(Vector3.new(1, 2, 3), Vector3.new(9, 9, 9), 0) == Vector3.new(1, 2, 3))
	Check("missing velocity = same point", Pvp.Predict(Vector3.new(1, 2, 3), nil, 0.2) == Vector3.new(1, 2, 3))

	local Center = Vector2.new(500, 300)
	local Candidates = {
		{ Name = "OnMouse", Screen = Vector2.new(510, 300), OnScreen = true, Distance = 250 },
		{ Name = "Near", Screen = Vector2.new(640, 300), OnScreen = true, Distance = 40 },
		{ Name = "Behind", Screen = Vector2.new(500, 300), OnScreen = false, Distance = 10 },
		{ Name = "Far", Screen = Vector2.new(500, 301), OnScreen = true, Distance = 900 },
	}
	local Pick = Pvp.AimPick(Candidates, { Center = Center, Fov = 160, UseFov = true, Range = 300, Mode = "Mouse" })
	Check("mouse mode picks closest to mouse inside range", Pick and Pick.Name == "OnMouse", Pick and Pick.Name)
	Pick = Pvp.AimPick(Candidates, { Center = Center, Fov = 160, UseFov = true, Range = 300, Mode = "Character" })
	Check("character mode picks nearest inside the circle", Pick and Pick.Name == "Near", Pick and Pick.Name)
	Pick = Pvp.AimPick(Candidates, { Center = Center, Fov = 100, UseFov = true, Range = 300, Mode = "Character" })
	Check("players outside the FOV are skipped", Pick and Pick.Name == "OnMouse", Pick and Pick.Name)
	Pick = Pvp.AimPick(Candidates, { Center = Center, Fov = 100, UseFov = false, Range = 300, Mode = "Character" })
	Check("FOV off allows off-screen players", Pick and Pick.Name == "Behind", Pick and Pick.Name)
	Check("nothing in range = nil", Pvp.AimPick(Candidates, { Center = Center, Fov = 5, UseFov = true, Range = 300 }) == nil)
	Check("empty list = nil", Pvp.AimPick({}, { Center = Center, Fov = 160 }) == nil)
end

---- Avoid players ----
do
	local Root = function(X, Y, Z) return { Position = Vector3.new(X, Y, Z) } end
	local From = Vector3.new(0, 300, 0)
	local Others = {
		Player({ Name = "Friend", Friend = true, Root = Root(10, 0, 0) }),
		Player({ Name = "Crew", Crew = "Ghosts", Root = Root(0, 0, 10) }),
		Player({ Name = "Below", Root = Root(100, 0, 0) }),
	}
	local C = { SkipFriends = true }
	local Threat = Pvp.Threat(From, Others, 150, Me, C)
	Check("threat measured flat (250 studs up still counts)", Threat and Threat.Name == "Below", Threat and Threat.Name)
	Check("outside the radius = no threat", Pvp.Threat(From, Others, 99, Me, C) == nil)
	Check("friends count when Skip Friends off", Pvp.Threat(From, Others, 50, Me, { SkipFriends = false }).Name == "Friend")
	Check("dead players ignored", Pvp.Threat(From, { Player({ Alive = false, Root = Root(1, 0, 1) }) }, 150, Me, C) == nil)
end

---- ESP text ----
do
	Check("meters round", Esp.Meters(12.4) == "12m" and Esp.Meters(12.5) == "13m" and Esp.Meters(nil) == "0m")
	Check("short numbers", Esp.Short(999) == "999" and Esp.Short(65852) == "65.9K" and Esp.Short(1260000) == "1.3M")
	local Text = Esp.Text("Players", { Name = "phongh", Level = 5450, Health = 0.456, Bounty = 856877, Distance = 1204.6 })
	Check("player card", Text == "phongh [Lv. 5450]\n46% · 856.9K · 1205m", Text)
	Text = Esp.Text("Bosses", { Name = "Ravthus", Health = 0.28, Distance = 30 })
	Check("boss card", Text == "Ravthus\n28% · 30m", Text)
	Text = Esp.Text("Fruits", { Name = "Spike Fruit", Distance = 1518 })
	Check("fruit card", Text == "Spike Fruit\n1518m", Text)
	local Kind = { Toggle = "EspPlayers" }
	Check("kind off = hidden", not Esp.Allowed({ EspPlayers = false, EspRange = 9999 }, Kind, 1))
	Check("inside range shown", Esp.Allowed({ EspPlayers = true, EspRange = 500 }, Kind, 500))
	Check("outside range hidden", not Esp.Allowed({ EspPlayers = true, EspRange = 500 }, Kind, 501))
	Check("default range 5000", Esp.Allowed({ EspPlayers = true }, Kind, 4999) and not Esp.Allowed({ EspPlayers = true }, Kind, 5001))
end

---- Auto Stats ----
do
	Check("only picked stats get points", #Stats.Plan(500, { Melee = 0, Sword = 0 }, { "Sword" }, 5450) == 1
		and Stats.Plan(500, { Melee = 0, Sword = 0 }, { "Sword" }, 5450)[1][1] == "Sword")
	Check("nothing picked = nothing", #Stats.Plan(500, {}, {}, 5450) == 0)

	-- measured account: Defense 5450, DF 5450, 2171 free points
	local Steps = Stats.Plan(2171, { Melee = 0, Defense = 5450, Sword = 0, Fruit = 5450 }, { "Fruit", "Defense", "Melee", "Sword" }, 5450)
	Check("full stats skipped, points go to the next one", #Steps == 1 and Steps[1][1] == "Melee" and Steps[1][2] == 2171,
		#Steps > 0 and (Steps[1][1] .. " " .. Steps[1][2]) or "none")
	Steps = Stats.Plan(100, { Fruit = 5400, Defense = 0 }, { "Fruit", "Defense" }, 5450)
	Check("fills each stat to the cap before the next", #Steps == 2 and Steps[1][2] == 50 and Steps[2][1] == "Defense" and Steps[2][2] == 50)
	Check("no points = nothing", #Stats.Plan(0, {}, { "Fruit" }, 5450) == 0)
	Check("everything full = nothing", #Stats.Plan(10, { Fruit = 5450 }, { "Fruit" }, 5450) == 0)
	Check("fractional / bad points ignored", #Stats.Plan("abc", {}, { "Fruit" }, 5450) == 0 and Stats.Plan(3.9, {}, { "Fruit" }, 5450)[1][2] == 3)
	Check("stat names match the game buttons", table.concat(Stats.Names, ",") == "Melee,Defense,Sword,Fruit")
end

---- Stop At Level ----
do
	Check("off never stops", not Farm.LevelReached(5450, { StopAtLevel = false, StopLevel = 1 }))
	Check("stops at the level", Farm.LevelReached(4000, { StopAtLevel = true, StopLevel = 4000 }))
	Check("below the level keeps farming", not Farm.LevelReached(3999, { StopAtLevel = true, StopLevel = 4000 }))
	Check("no level set never stops", not Farm.LevelReached(5450, { StopAtLevel = true }))
end

---- Dungeon health thresholds (automatic) ----
do
	local Hurry, Clock = Dungeon.Hurry, os.clock()
	Dungeon.Hurry = function() return false end
	Dungeon.HitLog = {}
	Check("no hits = minimum low health", Dungeon.LowHp() == Dungeon.LowMin)
	Dungeon.HitLog = { { Clock, 0.1 } }
	Check("low = 2x biggest hit + 5%", math.abs(Dungeon.LowHp() - 0.25) < 1e-9)
	Check("resume = low + 30%", math.abs(Dungeon.ResumeHp() - 0.55) < 1e-9)
	Dungeon.HitLog = { { Clock, 0.4 } }
	Check("low capped", Dungeon.LowHp() == Dungeon.LowMax)
	Check("resume capped at 75%", Dungeon.ResumeHp() == 0.75)
	Dungeon.HitLog = { { Clock - 100, 0.4 } }
	Check("old hits forgotten", Dungeon.LowHp() == Dungeon.LowMin)
	Dungeon.Hurry = function() return true end
	Dungeon.HitLog = { { Clock, 0.1 } }
	Check("hurry = one hit of margin", math.abs(Dungeon.LowHp() - 0.12) < 1e-9)
	Dungeon.Hurry, Dungeon.HitLog = Hurry, nil
end

---- Dungeon pad / timer / map ----
do
	PadLabel, PadTime = "Dungeon in progress. Access temporarily restricted.", "Dungeon will end in 14:51!"
	Check("busy pad time left", Dungeon.BusyLeft() == 891, Dungeon.BusyLeft())
	PadTime = ""
	Check("busy pad without timer = 0", Dungeon.BusyLeft() == 0)
	PadLabel, PadTime = "1/6 (rayan_ft)", "17s"
	Check("open pad = not busy", Dungeon.BusyLeft() == nil)

	local Label = MakeChild("TextLabel") Label.Text = "13:47"
	LocalPlayer.PlayerGui = MakeChild("PlayerGui", { MakeChild("DungeonUI", { MakeChild("DungeonFrame", { MakeChild("TimeFrame", { Label }) }) }) })
	Check("dungeon timer read", Dungeon.TimeLeft() == 827, Dungeon.TimeLeft())
	LocalPlayer.PlayerGui = MakeChild("PlayerGui")
	Check("no dungeon UI = nil", Dungeon.TimeLeft() == nil)

	workspace = MakeChild("Workspace", { MakeChild("Island", { MakeChild("(Fake) Hard Dungeon"), MakeChild("(Real) Normal Dungeon") }) })
	Check("running map from the real model", Dungeon.RunDifficulty() == "Normal", Dungeon.RunDifficulty())
	workspace = MakeChild("Workspace", { MakeChild("Island", { MakeChild("(Fake) Easy Dungeon") }) })
	Check("only the fake model = none", Dungeon.RunDifficulty() == nil)
end

---- Travel lists ----
do
	local function Item(Name, Kind) return { Name = Name, Kind = Kind or "Model" } end
	local Names = Travel.Names({ Item("Zeta"), Item("alpha"), Item("(Fake) Easy Dungeon"), Item(""), Item("Zeta"), Item("Beta", "Part") },
		function(Child) return Child.Kind == "Model" end)
	Check("islands sorted A-Z, no fakes / blanks / dupes / other classes", table.concat(Names, ",") == "alpha,Zeta", table.concat(Names, ","))
	Check("no filter keeps every class", #Travel.Names({ Item("A"), Item("B", "Part") }) == 2)
end

---- Codes ----
do
	Check("code list from the wiki", #Codes.List == 17 and Codes.List[1] == "DinoxLive")
	local Pending = Codes.Pending({ "Peodiz", "PEODIZ", "SKGames", "New1" }, { peodiz = true, ["SKGAMES"] = true })
	Check("used codes skipped ignoring case, no duplicates", table.concat(Pending, ",") == "New1", table.concat(Pending, ","))
	Check("nothing used = everything", #Codes.Pending(Codes.List, nil) == 17)
end

---- Player / Rewards / Privacy / Server (2026-11-20) ----
do
	Check("geppo: short chain keeps refilling", Move.GeppoSafe({ 1, 1.1 }, 1.2, 3))
	Check("geppo: chain at max+3 stops refilling", not Move.GeppoSafe({ 1, 1.1, 1.2, 1.3, 1.4, 1.5 }, 1.6, 3))
	Check("geppo: a pause resets the chain", Move.GeppoSafe({ 1, 1.1, 1.2, 1.3, 1.4, 3.0 }, 3.1, 3))
	local function Mover(Class, Name, V) return { Name = Name, Velocity = V, VectorVelocity = V, IsA = function(_, C) return C == Class end } end
	Check("knockback over the cap is cancelled", Move.IsKnockback(Mover("BodyVelocity", "KB", Vector3.new(200, 0, 0)), 80))
	Check("knockback under the cap stays", not Move.IsKnockback(Mover("BodyVelocity", "KB", Vector3.new(50, 0, 0)), 80))
	Check("game geppo / dash movers never cancelled", not Move.IsKnockback(Mover("BodyVelocity", "GeppoBV", Vector3.new(0, 500, 0)), 80)
		and not Move.IsKnockback(Mover("BodyVelocity", "DashBV", Vector3.new(500, 0, 0)), 80))
	Check("linear velocity counted too", Move.IsKnockback(Mover("LinearVelocity", "X", Vector3.new(0, 0, 300)), 80))

	local Ids = Reward.GiftIds({ { GiftID = 7 }, { Sender = "x" }, "bad", { GiftID = "a" } })
	Check("gift ids skip broken entries", #Ids == 2 and Ids[1] == 7 and Ids[2] == "a")
	Check("no gift list = nothing", #Reward.GiftIds(nil) == 0)
	Check("daily: same UTC day not ready", not Reward.DailyReady({ OsTime = 1795190594 }, 1795193915))
	Check("daily: next UTC day ready", Reward.DailyReady({ OsTime = 1795190594 }, 1795190594 + 86400))
	Check("daily: never claimed ready", Reward.DailyReady(nil, 100))
	local Free = Reward.Unclaimed({ FreeClaim = { 1, 3, 6 } }, 7, "Free")
	Check("battle pass unclaimed tiers", table.concat(Free, ",") == "2,4,5,7", table.concat(Free, ","))
	Check("battle pass caps at 30", #Reward.Unclaimed({}, 99, "Gold") == 30)
	Check("packs open, keeps fruits / refunds / rerolls", Reward.IsPack("MoneyTier3") and Reward.IsPack("GemTier1") and Reward.IsPack("Cursed Bundle")
		and Reward.IsPack("Primal Pack") and not Reward.IsPack("Refund Stats") and not Reward.IsPack("Race Rerolls") and not Reward.IsPack("DragonDragon"))
	Check("x2 exp shortest first", Reward.NextExp({ ["x2 EXP 4 HOURS"] = 1, ["x2 EXP 1 HOUR"] = 2 }, 0) == "x2 EXP 1 HOUR")
	Check("x2 exp waits while active", Reward.NextExp({ ["x2 EXP 1 HOUR"] = 2 }, 30) == nil)
	Check("x2 exp none owned", Reward.NextExp({}, 0) == nil)

	local Colors = Look.ColorsFor({ A = { Obtain = 3 }, B = {}, C = { Obtain = 20 }, D = 5 }, 15)
	Check("title colors by title count", table.concat(Colors, ",") == "A,B", table.concat(Colors, ","))

	Check("incognito masks name, display name and id", Privacy.Mask("For4za511 (Phoenix) #2460722856", { "For4za511", "Phoenix" }, "2460722856", "Hidden")
		== "Hidden (Hidden) #0")
	Check("incognito leaves other numbers", Privacy.Mask("lvl 24607228560", { "x" }, "2460722856", "H") == "lvl 24607228560")
	Check("incognito escapes pattern characters", Privacy.Mask("a.b-c", { "a.b-c" }, nil, "Z") == "Z")

end

---- Chest open evidence ----
do
	local Before = { ["M:Pearl"] = 2, ["I:Katana"] = 1, Gem = 10, beli = 100 }
	Check("material gained = opened", Boss.RewardGained(Before, { ["M:Pearl"] = 3, ["I:Katana"] = 1, Gem = 10, beli = 100 }))
	Check("new item = opened", Boss.RewardGained(Before, { ["M:Pearl"] = 2, ["I:Katana"] = 1, ["I:Avalon"] = 1, Gem = 10, beli = 100 }))
	Check("gems gained = opened", Boss.RewardGained(Before, { ["M:Pearl"] = 2, ["I:Katana"] = 1, Gem = 11, beli = 100 }))
	Check("only beli changed (farm money) = not proof", not Boss.RewardGained(Before, { ["M:Pearl"] = 2, ["I:Katana"] = 1, Gem = 10, beli = 900 }))
	Check("nothing changed = not opened", not Boss.RewardGained(Before, Before))
	Check("spending is not a reward", not Boss.RewardGained(Before, { ["M:Pearl"] = 1, ["I:Katana"] = 1, Gem = 5, beli = 100 }))
	Check("missing snapshot = not opened", not Boss.RewardGained(nil, Before))
end

---- Fishing / Shop ----
do
	local Swords = { ["Basic Rod"] = { Tier = "Common" }, ["Gold Rod"] = { Tier = "Epic" }, ["Odd Rod"] = {} }
	Check("best rod by tier", Fish.BestRod({ "Basic Rod", "Gold Rod", "Odd Rod" }, Swords) == "Gold Rod")
	Check("no rods = nil", Fish.BestRod({}, Swords) == nil)
	local List = { Pebblefish = { Fish = true, Tier = "Common" }, Lunafin = { Fish = true, Tier = "Common" }, Solray = { Fish = true, Tier = "Uncommon" },
		Log = { Tier = "Common" } }
	local Tiers = Fish.SellTiers({ Pebblefish = 3, Lunafin = 2, Solray = 4, Log = 50 }, List, { "Common" })
	Check("sell only picked fish tiers, never materials", Tiers.Common == 5 and Tiers.Uncommon == nil, Tiers.Common)
	Check("nothing picked = nothing sold", next(Fish.SellTiers({ Pebblefish = 3 }, List, {})) == nil)
	Check("upgrade blocked by first missing fish", Fish.MissingFor({ Pebblefish = 15 }, { Pebblefish = 3 }) == "Pebblefish")
	Check("upgrade ready when all there", Fish.MissingFor({ Pebblefish = 15, Solray = 5 }, { Pebblefish = 15, Solray = 9 }) == nil)
	local Price = { Value = 10000, Type = "Beli" }
	Check("dealer buys every stack it can afford", Shop.DealerStacks(15, Price, { Beli = true }, { Beli = 1000000 }) == 15)
	Check("dealer limited by money", Shop.DealerStacks(15, Price, { Beli = true }, { Beli = 35000 }) == 3)
	Check("dealer never pays a currency not allowed", Shop.DealerStacks(5, { Value = 5, Type = "Gem" }, { Beli = true, Gem = false }, { Gem = 999 }) == 0)
	Check("sold out = 0", Shop.DealerStacks(0, Price, { Beli = true }, { Beli = 1e9 }) == 0)
end

---- Daily quests ----
do
	Check("kill daily = mob with level tag", Daily.IsKill({ Mob = "Joey [Lv. 3000]", DailyQuest = true }))
	Check("puzzle daily is not a kill quest", not Daily.IsKill({ Mob = "Solve Sea's Puzzle", DailyQuest = true }))
	Check("search daily is not a kill quest", not Daily.IsKill({ Mob = "Find the lost bone" }))
	Check("missing quest data", not Daily.IsKill(nil) and not Daily.IsKill({}))
	CurrentConfig = { DailySkip = { "Believer" } }
	Check("skip list honoured", Daily.Skipped("Believer") and not Daily.Skipped("One More Time"))
	CurrentConfig = {}
	Check("empty skip list", not Daily.Skipped("Believer"))
end

---- Pity (game formula: EntityLoot:GetPity, measured live: Hefty 12.5% = 18, 10% = 20, 2% = 85; Joey 30% = 7) ----
do
	Check("pity max 12.5%", Pity.Max(12.5) == 18, Pity.Max(12.5))
	Check("pity max 10%", Pity.Max(10) == 20, Pity.Max(10))
	Check("pity max 2%", Pity.Max(2) == 85, Pity.Max(2))
	Check("pity max 30%", Pity.Max(30) == 7, Pity.Max(30))
	Check("pity max 5%", Pity.Max(5) == 40, Pity.Max(5))
	Check("pity max takes '5%' strings", Pity.Max("5%") == 40)
	local Raw = string.pack("I2I2I2", 0, 4, 2)
	local Values = Pity.Unpack(Raw)
	Check("unpack three counters", #Values == 3 and Values[1] == 0 and Values[2] == 4 and Values[3] == 2)
	Check("unpack nil / empty", #Pity.Unpack(nil) == 0 and #Pity.Unpack("") == 0)
	local Rows = Pity.Rows({ { ItemName = "Totem", Chance = 12.5 }, { ItemName = "Coat", Chance = 2 } }, { 3 })
	Check("rows follow loot order, missing counter = 0", Rows[1].Item == "Totem" and Rows[1].Have == 3 and Rows[1].Max == 18
		and Rows[2].Item == "Coat" and Rows[2].Have == 0 and Rows[2].Max == 85)
end

---- Fruits / server age / webhook / rerolls ----
do
	Check("fruit name from storage key", Fruit.Display("BombFruit") == "Bomb Fruit")
	Check("fruit name from power key", Fruit.Display("DragonDragon") == "Dragon Fruit")
	Check("unknown fruit name kept", Fruit.Display("Mystery") == "Mystery")
	Check("server age text", ServerAge.Text(45) == "45m" and ServerAge.Text(125) == "2h 5m")
	Check("younger than: old server is wrong", ServerAge.Wrong(90, { ServerAgeMode = "Younger Than", ServerAgeLimit = 60 }))
	Check("younger than: new server ok", not ServerAge.Wrong(30, { ServerAgeMode = "Younger Than", ServerAgeLimit = 60 }))
	Check("older than: new server is wrong", ServerAge.Wrong(30, { ServerAgeMode = "Older Than", ServerAgeLimit = 60 }))
	Check("no mode never hops", not ServerAge.Wrong(9999, {}))
	Check("discord webhook accepted", Webhook.Valid("https://discord.com/api/webhooks/1234567890/abcdefghijklmnop"))
	Check("discordapp webhook accepted", Webhook.Valid("https://discordapp.com/api/webhooks/1234567890/abcdefghijk"))
	Check("other host refused", not Webhook.Valid("https://evil.com/api/webhooks/1234567890/abcdefghijklmnop"))
	Check("look-alike host refused", not Webhook.Valid("https://discord.com.evil.io/api/webhooks/1234567890/abc"))
	Check("http refused", not Webhook.Valid("http://discord.com/api/webhooks/1234567890/abcdefghijklmnop"))
	Check("empty / nil refused", not Webhook.Valid("") and not Webhook.Valid(nil))
	Check("race reroll stops at a wanted race", RaceRoll.Done("Mink", { "Fish", "Mink" }) and not RaceRoll.Done("Human", { "Mink" }))
	Check("race reroll with nothing picked never done", not RaceRoll.Done("Human", {}))
	Check("passive hit from roll result", PassiveRoll.Hit({ { PassiveName = "Wisdom" }, { PassiveName = "Chance" } }, { "Chance" }) == "Chance")
	Check("passive miss", PassiveRoll.Hit({ { PassiveName = "Wisdom" } }, { "Chance" }) == nil)
	Check("passive bad result", PassiveRoll.Hit(nil, { "Chance" }) == nil)
end

---- Switch Target ----
do
	local A, B, C = { Name = "A" }, { Name = "B" }, { Name = "C" }
	Check("switch: first seen order", Farm.SwitchNext({ A, B, C }, A) == B and Farm.SwitchNext({ A, B, C }, B) == C)
	Check("switch: wraps round", Farm.SwitchNext({ A, B, C }, C) == A)
	Check("switch: list order does not matter", Farm.SwitchNext({ C, A, B }, A) == B)
	Check("switch: current died = next in line", Farm.SwitchNext({ A, C }, B) == A)
	local D = { Name = "D" }
	Check("switch: new spawn goes last", Farm.SwitchNext({ D, A, B, C }, C) == D and Farm.SwitchNext({ D, A }, D) == A)
	Check("switch: lone mob stays", Farm.SwitchNext({ A }, A) == A)
	Check("switch: empty = nil", Farm.SwitchNext({}, A) == nil)
end

---- Rare boss clock ----
do
	local Born = 1795316350
	local KS, MM = { Name = "King Samurai", Every = 3600 }, { Name = "Ms. Mother", Every = 7200 }
	Check("rare: spawn second = 0", Boss.RareIn(3600, Born, Born + 86400) == 0)
	Check("rare: 3m07s before the 24h spawn", Boss.RareIn(3600, Born, Born + 86400 - 187) == 187)
	Check("rare: just after spawn = a full period", Boss.RareIn(3600, Born, Born + 86401) == 3599)
	local In, Clock = Boss.RareNext({ KS, MM }, Born, Born + 3600 + 1800)
	Check("rare: soonest clock wins", In == 1800 and Clock == KS)
	Check("rare: wait when it spawns within RareAhead", Boss.RareWaitHere({ KS }, Born, Born + 3600 - 200))
	Check("rare: wait just after spawn (grace)", Boss.RareWaitHere({ KS }, Born, Born + 3600 + 10))
	Check("rare: hop when far away", not Boss.RareWaitHere({ KS }, Born, Born + 3600 + 600))
	Check("rare: keep server spawning in 2 min", Boss.RareKeep({ KS }, Born, Born + 3600 - 120))
	Check("rare: skip server spawning in 10s (cannot arrive)", not Boss.RareKeep({ KS }, Born, Born + 3600 - 10))
	Check("rare: skip server spawning in 10 min", not Boss.RareKeep({ KS }, Born, Born + 3600 - 600))
	Check("rare: no CreatedAt = skip", not Boss.RareKeep({ KS }, nil, Born))
end

Summary()
