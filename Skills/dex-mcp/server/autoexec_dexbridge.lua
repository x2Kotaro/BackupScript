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

	if getgenv().DexBridgeStop or getgenv().DexBridgeLoading then return end
	getgenv().DexBridgeLoading = true

	local Request = request or http_request or (syn and syn.request) or (http and http.request)
	local Source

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
