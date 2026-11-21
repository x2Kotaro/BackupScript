--[[
	autoexec_dexbridge.lua

	วางไฟล์นี้ในโฟลเดอร์ autoexec ของ executor (ตัวติดตั้งก็อปให้เอง):
	  Mac     : bash Dex_Mcp/macos/install.sh        -> ~/Opiumware/autoexec (+ executor อื่นที่เจอ)
	  Windows : Dex_Mcp/windows/install-autoexec.cmd -> <executor>/autoexec

	executor รันทุกไฟล์ใน autoexec ทุกครั้งที่ inject = bridge กลับมาเองหลังเกมเด้ง / เปิดเกมใหม่ /
	inject ซ้ำ (กรณีที่ queue_on_teleport ใน DexBridge.lua ช่วยไม่ได้ เพราะยังไม่มี Lua ของเรารันอยู่)
	และเป็นตัวสำรองตอน teleport ถ้าสคริปต์ hub เรียก queue_on_teleport ทีหลังแล้วทับคิวของ bridge

	โหลดซอร์ส bridge จาก daemon ของ Dex_Mcp (GET /bridge.lua = ไฟล์ใน repo) แก้ DexBridge.lua
	แล้วมีผลเลยไม่ต้องก็อปอะไร / daemon ไม่ตอบ = ใช้ DexBridge.lua ใน workspace ของ executor แทน
]]

local BridgeUrl = "http://127.0.0.1:8790/bridge.lua"
local BridgeFile = "DexBridge.lua"

task.spawn(function()
	if not game:IsLoaded() then
		game.Loaded:Wait()
	end

	local Players = game:GetService("Players")

	while not Players.LocalPlayer do
		task.wait()
	end

	-- คิว teleport อาจเปิด bridge ไปแล้ว: ตัวแรกที่มาถึงได้สิทธิ์ ตัวหลังไม่โหลดซ้ำ (กัน Dex ขึ้น 2 หน้าต่าง)
	if getgenv().DexBridgeStop or getgenv().DexBridgeLoading then return end
	getgenv().DexBridgeLoading = true

	-- ใช้ request() ของ executor: บาง executor ไม่ให้ HttpGet ไปที่ 127.0.0.1
	local Request = request or http_request or (syn and syn.request) or (http and http.request)
	local Source

	-- เพิ่งเปิดเครื่อง daemon อาจยังไม่ขึ้น: ลองซ้ำ ~60 วิ ก่อนไปใช้ไฟล์ใน workspace
	for _ = 1, 20 do
		if Request then
			local Ok, Res = pcall(Request, { Url = BridgeUrl, Method = "GET" })

			if Ok and Res and (Res.StatusCode or 0) == 200 and type(Res.Body) == "string" and #Res.Body > 0 then
				Source = Res.Body
				break
			end
		end

		task.wait(3)
	end

	if type(Source) ~= "string" and isfile and isfile(BridgeFile) then
		local Ok, Body = pcall(readfile, BridgeFile)

		if Ok then Source = Body end
	end

	if type(Source) ~= "string" or #Source == 0 then
		getgenv().DexBridgeLoading = nil
		warn("[DexBridge autoexec] daemon ไม่ตอบที่ " .. BridgeUrl .. " และไม่มี " .. BridgeFile .. " ใน workspace")

		return
	end

	local Chunk, Err = loadstring(Source, "=DexBridge")

	if not Chunk then
		getgenv().DexBridgeLoading = nil
		warn("[DexBridge autoexec] คอมไพล์ bridge ไม่ผ่าน: " .. tostring(Err))

		return
	end

	Chunk()
end)
