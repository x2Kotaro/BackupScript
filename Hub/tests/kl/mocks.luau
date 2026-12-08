-- Minimal stand-ins for the Roblox types and hub tables the extracted KingLegacy.lua functions touch.

local Vector2Meta = {}
Vector2Meta.__index = function(self, Key)
	if Key == "Magnitude" then return math.sqrt(self.X * self.X + self.Y * self.Y) end
end
Vector2Meta.__sub = function(A, B) return Vector2.new(A.X - B.X, A.Y - B.Y) end
Vector2 = { new = function(X, Y) return setmetatable({ X = X or 0, Y = Y or 0 }, Vector2Meta) end }

local Vector3Meta = {}
Vector3Meta.__index = function(self, Key)
	if Key == "Magnitude" then return math.sqrt(self.X * self.X + self.Y * self.Y + self.Z * self.Z) end
end
Vector3Meta.__add = function(A, B) return Vector3.new(A.X + B.X, A.Y + B.Y, A.Z + B.Z) end
Vector3Meta.__sub = function(A, B) return Vector3.new(A.X - B.X, A.Y - B.Y, A.Z - B.Z) end
Vector3Meta.__eq = function(A, B) return A.X == B.X and A.Y == B.Y and A.Z == B.Z end
Vector3 = { new = function(X, Y, Z) return setmetatable({ X = X or 0, Y = Y or 0, Z = Z or 0 }, Vector3Meta) end }

Pvp, Esp, Stats, Farm, Dungeon, Travel, Codes = {}, {}, {}, {}, {}, {}, {}
Move, Reward, Look, Privacy, Server, Boss, Fish, Shop, Items = {}, {}, {}, {}, {}, {}, {}, {}, {}
Daily, Pity, Fruit, ServerAge, Webhook, RaceRoll, PassiveRoll = {}, {}, {}, {}, {}, {}, {}

CurrentConfig = {}
function Config() return CurrentConfig end

-- Dungeon.PadText / TimeLeft / RunDifficulty read these
PadLabel, PadTime = "", ""
function Dungeon.PadText() return PadLabel, PadTime end
Dungeon.HitWindow, Dungeon.LowMin, Dungeon.LowMax, Dungeon.HurryPerFloor = 45, 0.15, 0.45, 150
TimerText = nil
local function Child(Name, Children)
	local Node = { Name = Name, Children = Children or {} }
	function Node:FindFirstChild(Want, Deep)
		for _, Each in ipairs(self.Children) do
			if Each.Name == Want then return Each end
			if Deep then
				local Found = Each:FindFirstChild(Want, true)
				if Found then return Found end
			end
		end
		return nil
	end
	function Node:GetChildren() return self.Children end
	return Node
end
MakeChild = Child
LocalPlayer = { PlayerGui = Child("PlayerGui") }
workspace = Child("Workspace")

local Passed, Failed = 0, 0
function Check(Name, Ok, Detail)
	if Ok then
		Passed = Passed + 1
	else
		Failed = Failed + 1
		print("FAIL " .. Name .. (Detail ~= nil and (" (" .. tostring(Detail) .. ")") or ""))
	end
end
function Summary()
	print(("%d passed, %d failed"):format(Passed, Failed))
end
