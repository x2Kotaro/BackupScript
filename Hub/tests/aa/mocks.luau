-- Minimal stand-ins for the Roblox types and hub globals the extracted AA.luau functions touch.

local Vector2Meta = {}
Vector2Meta.__index = function(self, Key)
	if Key == "Magnitude" then return math.sqrt(self.X * self.X + self.Y * self.Y) end
end
Vector2Meta.__sub = function(A, B) return Vector2.new(A.X - B.X, A.Y - B.Y) end
Vector2 = { new = function(X, Y) return setmetatable({ X = X or 0, Y = Y or 0 }, Vector2Meta) end }

local Vector3Meta = {}
Vector3Meta.__add = function(A, B) return Vector3.new(A.X + B.X, A.Y + B.Y, A.Z + B.Z) end
Vector3 = { new = function(X, Y, Z) return setmetatable({ X = X or 0, Y = Y or 0, Z = Z or 0 }, Vector3Meta) end }

local CFrameMeta = {}
CFrameMeta.__mul = function(A) return A end
CFrame = {
	new = function(At) return setmetatable({ Position = At, X = At.X, Y = At.Y, Z = At.Z }, CFrameMeta) end,
	Angles = function() return setmetatable({}, CFrameMeta) end,
}
Enum = { PartType = { Cylinder = "Cylinder" } }

RoadCells, RoadPart = {}, { IsDescendantOf = function(_, Folder) return Folder == Road end }
Road = { GetDescendants = function() return {} end }
Probes = {}
Instance = {
	new = function()
		local Probe = { Alive = true }
		Probe.Touched = { Connect = function() return { Disconnect = function() Probe.Linked = false end } end }
		function Probe:GetTouchingParts()
			local At = self.CFrame.Position
			return RoadCells[math.floor(At.X) .. "," .. math.floor(At.Z)] and { RoadPart } or {}
		end
		function Probe:Destroy() self.Alive = false end
		table.insert(Probes, Probe)
		return Probe
	end,
}

local function Encode(Value)
	local Kind = type(Value)
	if Kind == "table" then
		local Keys = {}
		for Key in pairs(Value) do table.insert(Keys, tostring(Key)) end
		table.sort(Keys)
		local Out = {}
		for _, Key in ipairs(Keys) do
			local Raw = Value[Key]
			if Raw == nil then Raw = Value[tonumber(Key)] end
			table.insert(Out, Key .. "=" .. Encode(Raw))
		end
		return "{" .. table.concat(Out, ",") .. "}"
	end
	return Kind .. ":" .. tostring(Value)
end

Files = {}
HttpService = {
	JSONEncode = function(_, Value) return Encode(Value) end,
	JSONDecode = function(_, Text) return Files.Decoded[Text] end,
}
function isfile(Path) return Files[Path] ~= nil end
function readfile(Path) return Files[Path] end

UnitsData, AttacksData, MapsData = {}, {}, {}
Ground = {}
PlacementCore = {
	raycast = function(Origin)
		local Y = Ground[math.floor(Origin.X) .. "," .. math.floor(Origin.Z)]
		return Y and { Position = Vector3.new(Origin.X, Y, Origin.Z) } or nil
	end,
}
local Paths = {
	Units = { Value = function() return UnitsData end },
	Attacks = { Value = function() return AttacksData end },
	Maps = { Value = function() return MapsData end },
	Loader = {
		Value = function()
			return {
				load_data = function(_, Name) return Name == "Units" and UnitsData or AttacksData end,
				load_core_service = function() return PlacementCore end,
			}
		end,
	},
}
ReplicatedStorage = { src = { Data = { Units = Paths.Units, Attacks = Paths.Attacks, Maps = Paths.Maps }, Loader = Paths.Loader } }
function require(Module) return Module.Value() end

Calls = {}
Join = { Invoke = function(Name, ...) table.insert(Calls, { Name = Name, Args = { ... } }) end }
Waits = 0
task = { spawn = function(Fn, ...) Fn(...) end, wait = function() Waits = Waits + 1 end }
SessionToken = {}
Genv = { ValkyrieSession = SessionToken }
function getgenv() return Genv end
Clock = 100
os = setmetatable({ clock = function() return Clock end }, { __index = os })
Now = 1000
function tick() return Now end
workspace = { FindFirstChild = function() return nil end }

Store = { VegitoFusion = true, VegitoUpgrade = true }
function Settings() return Store end

Event = { OwnUnitsList = {}, Path = {}, MapReach = 30 }
function Event.OwnUnits() return Event.OwnUnitsList end
function Event.PathSamples() return Event.Path end
Hologram = {}
Match = { BuffIds = {} }
Macro = { UnitName = function(Id) return Id end }
LocalPlayer = { _stats = { resource = { Value = 0 } } }

Passed, Failed = 0, 0
function Check(Name, Ok, Detail)
	if Ok then
		Passed = Passed + 1
	else
		Failed = Failed + 1
		print("FAIL " .. Name .. (Detail and ("  (" .. tostring(Detail) .. ")") or ""))
	end
end
